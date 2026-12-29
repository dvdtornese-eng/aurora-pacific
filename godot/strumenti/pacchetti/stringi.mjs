// Le risorse che Godot comprime (modelli e maglie: «RSCC», Zstandard a blocchi da 4 KB, livello 3) ripacchettate in un blocco solo al
// livello 19: stesso contenuto byte per byte, dal 20 al 50% in meno da scaricare e da tenere in memoria, e si aprono con un colpo solo.
// Lo fa confeziona.mjs sulla cartella dell'esportazione, prima di tagliarla in pacchetti (formato: FileAccessCompressed di Godot).
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import zlib from 'node:zlib';
import crypto from 'node:crypto';
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';

const ZSTD = 2, MAGIA = Buffer.from('RSCC');
const stringe = (d) => zlib.zstdCompressSync(d, { params: { [zlib.constants.ZSTD_c_compressionLevel]: 19 } });

/** il contenuto di un file RSCC; null se non è uno di quelli che sappiamo aprire */
export function contenuto(f) {
  if (f.length < 16 || !f.subarray(0, 4).equals(MAGIA) || f.readUInt32LE(4) !== ZSTD) return null;
  const blocco = f.readUInt32LE(8), totale = f.readUInt32LE(12), quanti = Math.floor(totale / blocco) + 1;
  const fuori = [];
  let qui = 16 + quanti * 4, resta = totale;
  for (let i = 0; i < quanti; i++) {
    const suo = f.readUInt32LE(16 + i * 4);
    if (resta > 0) fuori.push(zlib.zstdDecompressSync(f.subarray(qui, qui + suo)).subarray(0, Math.min(blocco, resta)));
    qui += suo;
    resta -= blocco;
  }
  return Buffer.concat(fuori);
}

/** lo stesso contenuto in un blocco solo, più lungo di un byte del contenuto: così il blocco è uno anche per chi legge */
export function impacca(dati) {
  const z = stringe(dati), capo = Buffer.alloc(20);
  MAGIA.copy(capo);
  [ZSTD, dati.length + 1, dati.length, z.length].forEach((n, i) => capo.writeUInt32LE(n, 4 + 4 * i));
  return Buffer.concat([capo, z, MAGIA]);
}

// Due esportazioni degli stessi file davano file diversi, e dopo ogni aggiornamento il telefono riscaricava anche ciò che non era cambiato
// (25/12). Di diverso c'erano solo i numeri che Godot tira a sorte per i nodi di ogni modello («node_ids») e l'ordine di uid_cache.bin.
// Qui diventano sempre gli stessi: i numeri escono dal nome del file, la lista si mette in ordine di percorso.
const NODI = Buffer.from('\x05\0\0\0\x09\0\0\0node_ids\0', 'latin1'), INTERI = 32;   // una scritta, poi il tipo «lista di interi»

/** riscrive sul posto i numeri dei nodi di una scena binaria di Godot; rende quanti ne ha toccati */
export function fissaNodi(dati, nome) {
  let quanti = 0, n = crypto.createHash('sha256').update(nome).digest().readUInt32LE(0);
  for (let i = dati.indexOf(NODI); i >= 0; i = dati.indexOf(NODI, i + 1)) {
    let qui = i + NODI.length;
    if (dati.readUInt32LE(qui) !== INTERI) continue;
    for (let k = dati.readUInt32LE(qui + 4); k > 0; k--, quanti++) dati.writeUInt32LE(n++ % 0x7ffffffe + 1, qui + 4 + 4 * k);
  }
  return quanti;
}

/** .godot/uid_cache.bin: quante voci, poi per ognuna numero (8 byte), lunghezza e percorso */
export function ordinaUid(dati) {
  const voci = [];
  for (let i = dati.readUInt32LE(0), qui = 4; i > 0; i--) {
    const fine = qui + 12 + dati.readUInt32LE(qui + 8), voce = Buffer.from(dati.subarray(qui, fine));
    // alle traduzioni nate dalle tabelle Godot dà un numero a sorte a ogni importazione: si ricava dal percorso (il gioco le apre per percorso)
    const via = voce.subarray(12);
    if (via.toString().endsWith('.translation')) voce.writeBigUInt64LE(crypto.createHash('sha256').update(via).digest().readBigUInt64LE(0) >> 1n, 0);
    voci.push(voce);
    qui = fine;
  }
  voci.sort((a, b) => Buffer.compare(a.subarray(12), b.subarray(12)) || Buffer.compare(a.subarray(0, 8), b.subarray(0, 8)));
  const tutto = Buffer.concat([dati.subarray(0, 4), ...voci]);
  if (tutto.length !== dati.length) throw new Error('uid_cache.bin: formato cambiato');
  return tutto;
}

// il livello 19 è il grosso del tempo di tutta questa fase: si fa su più fili. Stessi byte di un filo solo (la compressione «asincrona» di
// Node no: non scrive la misura del contenuto, e ogni modello risulterebbe cambiato)
if (!isMainThread && workerData === 'stringi') parentPort.on('message', ([i, d]) => parentPort.postMessage([i, impacca(Buffer.from(d.buffer, d.byteOffset, d.byteLength))]));
function impaccaTutti(lista) {
  const esiti = new Array(lista.length);
  let prossimo = 0, fatti = 0;
  return new Promise((si, no) => {
    if (!lista.length) si(esiti);
    for (let f = Math.min(os.availableParallelism(), lista.length); f > 0; f--) {
      const filo = new Worker(new URL(import.meta.url), { workerData: 'stringi' });
      const dai = () => { if (prossimo < lista.length) filo.postMessage([prossimo, lista[prossimo++]]); else filo.terminate(); };
      filo.on('message', ([i, z]) => { esiti[i] = Buffer.from(z.buffer, z.byteOffset, z.byteLength); if (++fatti === lista.length) si(esiti); dai(); });
      filo.on('error', no);
      dai();
    }
  });
}

/** stringe tutti i file RSCC di una cartella; ognuno viene riaperto e confrontato prima di sostituire l'originale */
export async function stringiCartella(cartella) {
  let quanti = 0, prima = 0, dopo = 0, fissi = 0;
  const lista = [];
  for (const nome of fs.readdirSync(cartella, { recursive: true })) {
    const via = path.join(cartella, String(nome));
    if (!/\.(scn|res|mesh)$/.test(via)) continue;
    const f = fs.readFileSync(via), dentro = contenuto(f);
    const toccati = fissaNodi(dentro || f, String(nome).replaceAll('\\', '/'));
    fissi += toccati;
    if (dentro) lista.push({ via, f, dentro, toccati });
    else if (toccati) fs.writeFileSync(via, f);
  }
  const nuovi = await impaccaTutti(lista.map((x) => x.dentro));
  for (const [i, { via, f, dentro, toccati }] of lista.entries()) {
    const nuovo = nuovi[i];
    // una scena coi nodi riscritti si salva comunque, anche quando ripacchettarla non fa guadagnare niente
    if (nuovo.length >= f.length && !toccati) continue;
    if (!contenuto(nuovo).equals(dentro)) throw new Error(`${via}: ripacchettato è diverso`);
    fs.writeFileSync(via, nuovo);
    quanti++; prima += f.length; dopo += nuovo.length;
  }
  const uid = path.join(cartella, '.godot/uid_cache.bin');
  if (fs.existsSync(uid)) fs.writeFileSync(uid, ordinaUid(fs.readFileSync(uid)));
  return { quanti, prima, dopo, fissi };
}

// Lettura e scrittura di PNG a 8 bit senza dipendenze (solo node:zlib).
// Letti: grigio, grigio+alfa, RGB, RGBA, palette (con tRNS), tutti i filtri, non interlacciati.
// In memoria l'immagine è sempre { larghezza, altezza, dati: Uint8Array RGBA }.
import { readFileSync, writeFileSync } from 'node:fs';
import { inflateSync, deflateSync, crc32 } from 'node:zlib';

const FIRMA = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
const CANALI = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 };
const PIXEL_MASSIMI = 1 << 26; // oltre i 67 milioni di punti è un file sbagliato

export function leggi(origine) {
  const nome = Buffer.isBuffer(origine) ? 'dati in memoria' : String(origine);
  const f = Buffer.isBuffer(origine) ? origine : readFileSync(origine);
  const rotto = (perche) => new Error(`PNG non leggibile (${nome}): ${perche}`);
  if (f.length < 8 || !f.subarray(0, 8).equals(FIRMA)) throw rotto('non è un PNG');

  let testa = null, palette = null, trasparenza = null, finito = false;
  const pezzi = [];
  for (let p = 8; p < f.length && !finito;) {
    if (p + 12 > f.length) throw rotto('file troncato');
    const lungo = f.readUInt32BE(p);
    const tipo = f.toString('latin1', p + 4, p + 8);
    if (p + 12 + lungo > f.length) throw rotto(`file troncato nel blocco ${tipo}`);
    const corpo = f.subarray(p + 8, p + 8 + lungo);
    if (crc32(f.subarray(p + 4, p + 8 + lungo)) !== f.readUInt32BE(p + 8 + lungo))
      throw rotto(`controllo CRC sbagliato nel blocco ${tipo}`);
    if (tipo === 'IHDR') {
      if (lungo !== 13) throw rotto('intestazione IHDR sbagliata');
      testa = {
        l: corpo.readUInt32BE(0), a: corpo.readUInt32BE(4), bit: corpo[8], colore: corpo[9],
        compressione: corpo[10], filtro: corpo[11], interlacciato: corpo[12],
      };
    } else if (tipo === 'PLTE') palette = corpo;
    else if (tipo === 'tRNS') trasparenza = corpo;
    else if (tipo === 'IDAT') pezzi.push(corpo);
    else if (tipo === 'IEND') finito = true;
    p += 12 + lungo;
  }
  if (!testa) throw rotto('manca l’intestazione IHDR');
  if (!finito) throw rotto('file troncato: manca la fine (IEND)');
  const { l, a, bit, colore } = testa;
  if (!l || !a || l * a > PIXEL_MASSIMI) throw rotto(`dimensioni impossibili ${l}x${a}`);
  if (!(colore in CANALI)) throw rotto(`tipo di colore ${colore} sconosciuto`);
  if (bit !== 8) throw rotto(`profondità di ${bit} bit non gestita (solo 8)`);
  if (testa.interlacciato) throw rotto('PNG interlacciato non gestito');
  if (testa.compressione || testa.filtro) throw rotto('compressione o filtro non standard');
  if (colore === 3 && !palette) throw rotto('manca la palette');
  if (!pezzi.length) throw rotto('mancano i dati dell’immagine');

  const canali = CANALI[colore];
  const riga = l * canali;
  const attesi = (riga + 1) * a;
  let grezzo;
  try {
    grezzo = inflateSync(Buffer.concat(pezzi), { maxOutputLength: attesi });
  } catch (e) {
    throw rotto(`dati compressi rovinati (${e.message})`);
  }
  if (grezzo.length !== attesi) throw rotto('dati dell’immagine incompleti');

  const righe = togliFiltri(grezzo, riga, a, canali, rotto);
  return { larghezza: l, altezza: a, dati: inRgba(righe, l * a, colore, palette, trasparenza, rotto) };
}

function paeth(a, b, c) {
  const pa = Math.abs(b - c), pb = Math.abs(a - c), pc = Math.abs(a + b - 2 * c);
  return pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
}

function togliFiltri(grezzo, riga, altezza, bpp, rotto) {
  const out = new Uint8Array(riga * altezza);
  for (let y = 0; y < altezza; y++) {
    const filtro = grezzo[y * (riga + 1)];
    const da = y * (riga + 1) + 1;
    const qui = y * riga;
    const su = qui - riga;
    if (filtro > 4) throw rotto(`filtro ${filtro} sconosciuto`);
    out.set(grezzo.subarray(da, da + riga), qui);
    if (filtro === 1) {
      for (let x = bpp; x < riga; x++) out[qui + x] += out[qui + x - bpp];
    } else if (filtro === 2) {
      if (y) for (let x = 0; x < riga; x++) out[qui + x] += out[su + x];
    } else if (filtro === 3) {
      for (let x = 0; x < riga; x++)
        out[qui + x] += ((x >= bpp ? out[qui + x - bpp] : 0) + (y ? out[su + x] : 0)) >> 1;
    } else if (filtro === 4) {
      for (let x = 0; x < riga; x++) {
        const s = x >= bpp ? out[qui + x - bpp] : 0;
        const u = y ? out[su + x] : 0;
        const d = y && x >= bpp ? out[su + x - bpp] : 0;
        out[qui + x] += paeth(s, u, d);
      }
    }
  }
  return out;
}

function inRgba(c, n, colore, palette, trasparenza, rotto) {
  const d = new Uint8Array(n * 4);
  if (colore === 6) { d.set(c); return d; }
  for (let i = 0; i < n; i++) {
    const q = i * 4;
    let r, g, b, alfa = 255;
    if (colore === 0) {
      r = g = b = c[i];
      if (trasparenza && trasparenza.readUInt16BE(0) === r) alfa = 0;
    } else if (colore === 4) {
      r = g = b = c[i * 2]; alfa = c[i * 2 + 1];
    } else if (colore === 2) {
      r = c[i * 3]; g = c[i * 3 + 1]; b = c[i * 3 + 2];
      if (trasparenza && trasparenza.readUInt16BE(0) === r && trasparenza.readUInt16BE(2) === g &&
          trasparenza.readUInt16BE(4) === b) alfa = 0;
    } else {
      const k = c[i];
      if (k * 3 + 2 >= palette.length) throw rotto('colore fuori dalla palette');
      r = palette[k * 3]; g = palette[k * 3 + 1]; b = palette[k * 3 + 2];
      if (trasparenza && k < trasparenza.length) alfa = trasparenza[k];
    }
    d[q] = r; d[q + 1] = g; d[q + 2] = b; d[q + 3] = alfa;
  }
  return d;
}

function blocco(tipo, corpo) {
  const b = Buffer.alloc(12 + corpo.length);
  b.writeUInt32BE(corpo.length, 0);
  b.write(tipo, 4, 'latin1');
  corpo.copy(b, 8);
  b.writeUInt32BE(crc32(b.subarray(4, 8 + corpo.length)), 8 + corpo.length);
  return b;
}

// Opzioni (servono soprattutto alle prove):
//   tipo: 'rgb' | 'rgba' | 'grigio' | 'grigio-alfa' | 'palette' (predefinito: rgb se è tutto opaco)
//   filtro: 0..4 per tutte le righe, oppure 'misti' (predefinito 2, "sopra": veloce e compatto)
export function codifica(immagine, opzioni = {}) {
  const { larghezza: l, altezza: a, dati } = immagine;
  if (dati.length !== l * a * 4) throw new Error('Immagine incoerente: i dati non corrispondono alle dimensioni');
  let tipo = opzioni.tipo;
  if (!tipo) {
    tipo = 'rgb';
    for (let i = 3; i < dati.length; i += 4) if (dati[i] !== 255) { tipo = 'rgba'; break; }
  }
  const colore = { grigio: 0, rgb: 2, palette: 3, 'grigio-alfa': 4, rgba: 6 }[tipo];
  if (colore === undefined) throw new Error(`Tipo di PNG sconosciuto: ${tipo}`);
  const canali = CANALI[colore];
  const punti = Buffer.alloc(l * a * canali);
  const palette = new Map();
  for (let i = 0; i < l * a; i++) {
    const q = i * 4, p = i * canali;
    if (colore === 0 || colore === 4) {
      punti[p] = dati[q];
      if (colore === 4) punti[p + 1] = dati[q + 3];
    } else if (colore === 3) {
      const chiave = dati[q] * 65536 + dati[q + 1] * 256 + dati[q + 2];
      let k = palette.get(chiave);
      if (k === undefined) {
        if (palette.size === 256) throw new Error('Più di 256 colori: non entra in una palette');
        k = palette.size;
        palette.set(chiave, k);
      }
      punti[p] = k;
    } else {
      punti[p] = dati[q]; punti[p + 1] = dati[q + 1]; punti[p + 2] = dati[q + 2];
      if (colore === 6) punti[p + 3] = dati[q + 3];
    }
  }

  const riga = l * canali;
  const grezzo = Buffer.alloc((riga + 1) * a);
  for (let y = 0; y < a; y++) {
    const filtro = opzioni.filtro === 'misti' ? y % 5 : opzioni.filtro ?? 2;
    let w = y * (riga + 1);
    grezzo[w++] = filtro;
    const qui = y * riga;
    for (let x = 0; x < riga; x++) {
      const s = x >= canali ? punti[qui + x - canali] : 0;
      const u = y ? punti[qui + x - riga] : 0;
      const d = y && x >= canali ? punti[qui + x - riga - canali] : 0;
      const previsto = filtro === 1 ? s : filtro === 2 ? u : filtro === 3 ? (s + u) >> 1 : filtro === 4 ? paeth(s, u, d) : 0;
      grezzo[w++] = (punti[qui + x] - previsto) & 255;
    }
  }

  const testa = Buffer.alloc(13);
  testa.writeUInt32BE(l, 0);
  testa.writeUInt32BE(a, 4);
  testa[8] = 8;
  testa[9] = colore;
  const blocchi = [FIRMA, blocco('IHDR', testa)];
  if (colore === 3) {
    const tavola = Buffer.alloc(palette.size * 3);
    for (const [chiave, k] of palette) tavola.writeUIntBE(chiave, k * 3, 3);
    blocchi.push(blocco('PLTE', tavola));
  }
  blocchi.push(blocco('IDAT', deflateSync(grezzo, { level: 3 })), blocco('IEND', Buffer.alloc(0)));
  return Buffer.concat(blocchi);
}

export function scrivi(percorso, immagine, opzioni) {
  writeFileSync(percorso, codifica(immagine, opzioni));
}

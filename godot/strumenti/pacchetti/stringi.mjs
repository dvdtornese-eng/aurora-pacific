// Le risorse che Godot comprime (modelli e maglie: «RSCC», Zstandard a blocchi da 4 KB, livello 3) ripacchettate in un blocco solo al
// livello 19: stesso contenuto byte per byte, dal 20 al 50% in meno da scaricare e da tenere in memoria, e si aprono con un colpo solo.
// Lo fa confeziona.mjs sulla cartella dell'esportazione, prima di tagliarla in pacchetti (formato: FileAccessCompressed di Godot).
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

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

/** stringe tutti i file RSCC di una cartella; ognuno viene riaperto e confrontato prima di sostituire l'originale */
export function stringiCartella(cartella) {
  let quanti = 0, prima = 0, dopo = 0;
  for (const nome of fs.readdirSync(cartella, { recursive: true })) {
    const via = path.join(cartella, String(nome));
    if (!/\.(scn|res|mesh)$/.test(via)) continue;
    const f = fs.readFileSync(via), dentro = contenuto(f);
    if (!dentro) continue;
    const nuovo = impacca(dentro);
    if (nuovo.length >= f.length) continue;
    if (!contenuto(nuovo).equals(dentro)) throw new Error(`${via}: ripacchettato è diverso`);
    fs.writeFileSync(via, nuovo);
    quanti++; prima += f.length; dopo += nuovo.length;
  }
  return { quanti, prima, dopo };
}

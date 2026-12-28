// Le immagini dei mezzi in due misure, per il browser. Ai telefoni, per tutto tranne il proprio aereo, va la misura ridotta: la stessa
// texture già compressa senza il suo primo livello (metà lato), che Godot legge così com'è. Niente si ricomprime e niente si converte,
// e per i computer e i tablet non cambia un byte. Lo fa confeziona.mjs sulla cartella dell'esportazione, prima di tagliarla: di ogni
// «<nome>_telefono.webp» di un mezzo scrive un gemello «<nome>_ridotte.webp» (il rimando .import e il suo .ctex).
import fs from 'node:fs';
import path from 'node:path';

export const CON_IMMAGINI = ['aerei', 'navi', 'edifici', 'terra'];   // come Taglio.CON_IMMAGINI
const TESTA = 52;                                                    // byte di un .ctex («GST2») prima dei pixel
// byte per blocco di 4×4 punti dei formati che Godot usa qui (Image.Format): ETC2 R11/RG11/RGB8/RGBA8/RGB8A1/RA_AS_RG, DXT5_RA_AS_RG, ASTC 4×4
const BLOCCO = { 26: 8, 27: 8, 28: 16, 29: 16, 30: 8, 31: 16, 32: 8, 33: 16, 34: 16, 35: 16 };
/** sotto questa misura non si toglie niente: il gemello è una copia (ponti e dettagli piccoli, che pesano poco) */
const ALMENO = 1024;

const quanto = (w, h, b) => Math.ceil(w / 4) * Math.ceil(h / 4) * b;

/** il .ctex senza il primo livello; lo stesso se è piccolo. Si ferma se non è il formato che conosciamo: meglio rosso che un'immagine storta */
export function meta(f, chi = 'texture') {
  if (f.length < TESTA || f.toString('latin1', 0, 4) !== 'GST2' || f.readUInt32LE(36) !== 0) throw new Error(`${chi}: non è un .ctex a pixel compressi`);
  const w = f.readUInt16LE(40), h = f.readUInt16LE(42), livelli = f.readUInt32LE(44), formato = f.readUInt32LE(48), b = BLOCCO[formato];
  if (!b) throw new Error(`${chi}: formato ${formato} mai visto`);
  let tutto = 0;
  for (let i = 0; i <= livelli; i++) tutto += quanto(Math.max(1, w >> i), Math.max(1, h >> i), b);
  if (tutto !== f.length - TESTA) throw new Error(`${chi}: ${f.length - TESTA} byte di pixel, attesi ${tutto}`);
  if (livelli < 1 || Math.max(w, h) < ALMENO) return f;
  const nuovo = Buffer.concat([f.subarray(0, TESTA), f.subarray(TESTA + quanto(w, h, b))]);
  nuovo.writeUInt32LE(Math.max(1, w >> 1), 8);
  nuovo.writeUInt32LE(Math.max(1, h >> 1), 12);
  nuovo.writeUInt16LE(Math.max(1, w >> 1), 40);
  nuovo.writeUInt16LE(Math.max(1, h >> 1), 42);
  nuovo.writeUInt32LE(livelli - 1, 44);
  return nuovo;
}

/** scrive i gemelli ridotti nella cartella dell'esportazione (aperta). Restituisce quanti e quanti byte di pixel in meno */
export function ridotteCartella(cartella) {
  let quanti = 0, piene = 0, ridotte = 0;
  for (const categoria of CON_IMMAGINI) {
    const radice = path.join(cartella, 'mezzi', categoria);
    if (!fs.existsSync(radice)) continue;
    for (const relativo of fs.readdirSync(radice, { recursive: true })) {
      const via = path.join(radice, String(relativo));
      if (!via.endsWith('_telefono.webp.import')) continue;
      let testo = fs.readFileSync(via, 'utf8').replace(/^uid=.*\n/m, '');
      const rimandi = [...testo.matchAll(/^path(?:\.\w+)?="res:\/\/([^"]+\.ctex)"$/gm)].map((r) => r[1]);
      if (!rimandi.length) throw new Error(`${via}: nessun .ctex nel rimando`);
      for (const r of rimandi) {
        const suo = r.replace('_telefono.webp-', '_ridotte.webp-');
        if (suo === r) throw new Error(`${via}: nome di .ctex inatteso, ${r}`);
        const pieno = fs.readFileSync(path.join(cartella, r)), mezzo = meta(pieno, r);
        fs.writeFileSync(path.join(cartella, suo), mezzo);
        testo = testo.replaceAll(r, suo);
        piene += pieno.length;
        ridotte += mezzo.length;
      }
      fs.writeFileSync(via.replace('_telefono.webp.import', '_ridotte.webp.import'), testo);
      quanti++;
    }
  }
  return { quanti, piene, ridotte };
}

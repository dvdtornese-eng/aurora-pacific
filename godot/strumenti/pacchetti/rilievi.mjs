#!/usr/bin/env node
// Nel browser e sul telefono rilievo (_normali) e materiali (_orm) dei mezzi pesano il doppio del colore e si notano molto meno:
// qui si mette il loro tetto nel file .import (process/size_limit), senza toccare le immagini.
//   node strumenti/pacchetti/rilievi.mjs            controlla (lo fa anche prova.sh, con controlla-struttura.mjs)
//   node strumenti/pacchetti/rilievi.mjs --scrivi   corregge i .import; poi: godot --headless --path . --import
import fs from 'node:fs';
import path from 'node:path';

const TETTO = { aerei: 1024, navi: 1024, edifici: 512, terra: 512, ordigni: 512 };
const GRANDI = { 'edifici/corazzata_in_porto': 1024 };   // lunga 185 m: è una nave
// le rovine hanno un rilievo solo, per tutti: stesso tetto
const PESANTI = /(_normali_telefono|_orm_telefono|_rovina_normali)\.webp$/;

/** i .import con un tetto che manca o è sbagliato: [file, tetto giusto] */
export function fuoriTetto(radice) {
  const fuori = [];
  for (const cat of Object.keys(TETTO)) {
    const c = path.join(radice, 'mezzi', cat);
    if (!fs.existsSync(c)) continue;
    for (const id of fs.readdirSync(c)) {
      if (!fs.statSync(path.join(c, id)).isDirectory()) continue;
      for (const f of fs.readdirSync(path.join(c, id)).filter((f) => PESANTI.test(f))) {
        const imp = path.join(c, id, `${f}.import`);
        if (!fs.existsSync(imp)) continue;
        const tetto = GRANDI[`${cat}/${id}`] || TETTO[cat];
        const ha = Number(/^process\/size_limit=(\d+)$/m.exec(fs.readFileSync(imp, 'utf8'))?.[1] || 0);
        if (ha === 0 || ha > tetto) fuori.push([imp, tetto]);
      }
    }
  }
  return fuori;
}

if (process.argv[1] && path.resolve(process.argv[1]) === import.meta.filename) {
  const radice = path.join(import.meta.dirname, '../..');
  const fuori = fuoriTetto(radice);
  if (process.argv.includes('--scrivi')) {
    for (const [f, t] of fuori) fs.writeFileSync(f, fs.readFileSync(f, 'utf8').replace(/^process\/size_limit=\d+$/m, `process/size_limit=${t}`));
    console.log(`rilievi per il browser: ${fuori.length} tetti scritti`);
  } else {
    for (const [f, t] of fuori) console.log(`${path.relative(radice, f)}: tetto ${t}`);
    console.log(fuori.length ? `FAIL ${fuori.length} rilievi oltre il tetto` : 'ok     rilievi e materiali dei mezzi entro il tetto del browser');
    process.exitCode = fuori.length ? 1 : 0;
  }
}

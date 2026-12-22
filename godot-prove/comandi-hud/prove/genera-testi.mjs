// Scrive testi.json: le sole frasi usate dall'HUD di prova, prese dai dizionari VERI del gioco (PAC/src/lingua).
// Uso: node prove/genera-testi.mjs CARTELLA_PAC testi.json
import { writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import path from 'node:path';
const [pac, uscita] = process.argv.slice(2);
const CHIAVI = ['ZEROS', 'GROUND', 'TIME', 'GUNS', 'LOAD', 'FUEL', 'AMMO', 'SERVICE', 'FIRE', 'BOOST', 'BRAKE', 'EVADE', 'GEAR', 'VIEW', 'LOOK BACK',
  'BOMB', 'CLUSTER', 'ROCKETS', 'COVER', 'ATTACK', 'FORM UP',
  'Guns up, Leader!', 'Leader, turn your phone sideways for a wider view.', 'Zeros diving out of the sun! Break left!',
  'More bandits closing from the east.', 'Red Two on your wing, Leader.', 'Watch your ammo, Leader, you\'re running low!',
  'Red Leader, you\'re on reserve fuel. Land at Midway or on the carrier to refuel.'];
const { DIZIONARI } = await import(pathToFileURL(path.join(pac, 'src/lingua/dizionari.js')).href);
const tutto = { en: Object.fromEntries(CHIAVI.map(k => [k, k])) };
let mancanti = 0;
for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) {
  const d = Object.assign({}, ...DIZIONARI[l]);
  tutto[l] = {};
  for (const k of CHIAVI) { if (typeof d[k] !== 'string') { console.error(`manca in ${l}: ${k}`); mancanti++; continue; } tutto[l][k] = d[k]; }
}
writeFileSync(uscita, JSON.stringify(tutto, null, 1) + '\n');
process.exit(mancanti ? 1 : 0);

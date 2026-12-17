// Aurora Squadron: Pacific 1942 — porta i modelli degli aerei del giocatore alla loro FORMA (17/12, Atlante).
// Legge `forma: { x, z }` di ogni scheda (src/forma-aerei.js spiega perché) e riscrive nel file giocatore-<id>.glb la scala del
// nodo (x e z) e, in carrello-<id>.glb, le posizioni x e z dei tre perni delle gambe. Ripetibile: ogni file porta nei suoi
// `extras.forma` quella già applicata e si muove solo della differenza. Tocca solo il blocco JSON del .glb (byte per byte il resto).
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/forma-aereo.mjs [--prova]     (--prova: dice cosa farebbe)
// La build NON lo lancia: la build controlla il risultato (strumenti/controlla-forma.mjs).
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { AEREI_GIOCO } from '../src/aerei/index.js';

const prova = process.argv.includes('--prova');
const cartella = fileURLToPath(new URL('../src/modelli/', import.meta.url));

function leggi(file) {
  const b = readFileSync(file);
  const lj = b.readUInt32LE(12);
  return { b, json: JSON.parse(b.toString('utf8', 20, 20 + lj)), fineJson: 20 + lj };
}
function scrivi(file, { b, json, fineJson }) {
  let s = Buffer.from(JSON.stringify(json), 'utf8');
  s = Buffer.concat([s, Buffer.alloc((4 - (s.length % 4)) % 4, 0x20)]);
  const testa = Buffer.alloc(20); b.copy(testa, 0, 0, 20);
  const resto = b.subarray(fineJson);
  testa.writeUInt32LE(s.length, 12);
  testa.writeUInt32LE(20 + s.length + resto.length, 8);
  writeFileSync(file, Buffer.concat([testa, s, resto]));
}
const giaFatta = n => (n.extras && n.extras.forma) || { x: 1, z: 1 };

for (const s of AEREI_GIOCO) {
  if (!s.forma) continue;
  const f = { x: s.forma.x || 1, z: s.forma.z || 1 };
  // il corpo: un nodo solo con la scala uniforme del file preparato
  const fc = cartella + `giocatore-${s.id}.glb`;
  const c = leggi(fc), n = c.json.nodes.find(x => x.mesh !== undefined);
  const fatta = giaFatta(n), rx = f.x / fatta.x, rz = f.z / fatta.z;
  if (Math.abs(rx - 1) > 1e-9 || Math.abs(rz - 1) > 1e-9) {
    const u = n.scale ? n.scale[1] : 1;   // y resta quella del file: la scala uniforme di prima
    n.scale = [(n.scale ? n.scale[0] : 1) * rx, u, (n.scale ? n.scale[2] : 1) * rz];
    n.extras = { ...(n.extras || {}), forma: f };
    console.log(`${s.id}: corpo scala ${n.scale.map(v => v.toFixed(3))}`);
    if (!prova) scrivi(fc, c);
  } else console.log(`${s.id}: corpo già a posto`);
  // il carrello: i perni delle gambe (nodi senza mesh, figli diretti della scena)
  const fk = cartella + `carrello-${s.id}.glb`;
  const k = leggi(fk), perni = k.json.nodes.filter(x => x.mesh === undefined && x.translation);
  const g0 = giaFatta(perni[0] || {}), kx = f.x / g0.x, kz = f.z / g0.z;
  if (perni.length && (Math.abs(kx - 1) > 1e-9 || Math.abs(kz - 1) > 1e-9)) {
    for (const p of perni) { p.translation = [p.translation[0] * kx, p.translation[1], p.translation[2] * kz]; p.extras = { ...(p.extras || {}), forma: f }; }
    console.log(`${s.id}: ${perni.length} perni del carrello spostati`);
    if (!prova) scrivi(fk, k);
  } else console.log(`${s.id}: carrello già a posto`);
}

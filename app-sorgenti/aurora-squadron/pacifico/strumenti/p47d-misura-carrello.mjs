// Aurora Squadron: Pacific 1942 — P-47D RAZORBACK (18/12, Icaro): i numeri del carrello di p47d per sim/pista.js e aerei-dati.js,
// senza toccare la lista AEREI_CARRELLO di carrello-controllo.mjs (che la integra poi aggiungendoci 'p47d').
//   node strumenti/p47d-misura-carrello.mjs
import { misuraGambe, derivati, altezzaTerza } from './carrello-controllo.mjs';
const r = n => +n.toFixed(3);
const g = await misuraGambe('p47d');
for (const [k, v] of Object.entries(g)) console.log(k, 'x', r(v.x), 'y', r(v.y), 'z', r(v.z), 'min', v.min.map(r).join(','), 'max', v.max.map(r).join(','));
const d = derivati(g);
console.log(`ruote ${r(d.ruote)}  RUOTE_GEO { asse: ${r(d.asse)}, largo: ${r(d.largo)} }  riposo ${r(d.riposo)} rad (${(d.riposo * 180 / Math.PI).toFixed(1)}°)  terza (${r(d.terza.x)}, ${r(d.terza.y)}, ${r(d.terza.z)})  dy ${r(d.dy)} dz ${r(d.dz)}`);
for (const fi of [0, 0.1, d.riposo]) console.log('terza sopra la pista con assetto', r(fi), '=', r(altezzaTerza(d, fi)), 'm');

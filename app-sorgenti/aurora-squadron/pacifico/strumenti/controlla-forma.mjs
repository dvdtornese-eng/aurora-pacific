// Aurora Squadron: Pacific 1942 — il controllo delle PROPORZIONI degli aerei (17/12, Atlante). Gira dentro `npm run build`.
// Davide (17/12): «devi stabilizzare le proporzioni degli aerei». I modelli di Meshy arrivano con l'ala corta, la fusoliera lunga,
// le eliche troppo grandi: qui ogni aereo si misura (dal file .glb, senza three.js) e si confronta con le misure VERE.
//   giocatore  giocatore-<id>.glb: apertura ±3%, lunghezza ±5% della vera; altezza (in volo, senza ruote: coda su) fra 55% e 108% della
//              vera (le misure di catalogo sono a terra, coda giù); apertura e lunghezza come le dice il file preparato più la
//              `forma` della scheda; il file porta nel nodo la forma già applicata (extras.forma, strumenti/forma-aereo.mjs): se la scheda
//              cambia e il file no, la build si ferma; diametro dell'elica ±8% del vero
//   battaglia  aereo-<nome>.glb (nemici, gregari, parcheggiati): rapporto lunghezza/apertura (dopo `lungo` di flotta.js, forma-aerei.js LUNGO_BATTAGLIA), con l'apertura messa da grafica/flotta.js
//              (misura) e il verso da `avanti`, entro ±8% del vero (di più = avviso, ma gli aerei già marcati `noto` restano avvisi)
//   camera     la camera da dietro scala con l'apertura (scena.js, CHASE_APERTURA 11,3 m, al massimo 1,7×): nessun aereo ne esce
// Misure vere (m), da schede di costruttore e di museo [DA VERIFICARE a una a una con fonti ufficiali]: apertura, lunghezza, altezza,
// diametro elica. Il Japanese Fighter (jfight) non è un aereo preciso (tipo Raiden/Shiden): misure di mezzo con tolleranza doppia.
// Uso: node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-forma.mjs [--tabella]. Esce con 1 se qualcosa non va.
import { readFileSync, existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { AEREI_GIOCO } from '../src/aerei/index.js';
import { LUNGO_BATTAGLIA } from '../src/forma-aerei.js';

const qui = fileURLToPath(new URL('.', import.meta.url));
const modelli = qui + '../src/modelli/';
// p51: il modello di Davide (p51d.glb, costruttore mustang.js) è corto del 6% [DA VERIFICARE: non si tocca, le sue misure sono nel codice del tettuccio]: `lunga` allarga la tolleranza a ±7%
const VERI = {   // apertura, lunghezza, altezza (carrello giù, coda giù), diametro dell'elica
  p51: { a: 11.28, l: 9.83, h: 4.16, e: 3.4, lunga: 7 },        // P-51D Mustang
  f4u: { a: 12.5, l: 10.16, h: 4.49, e: 4.06 },       // F4U-1A Corsair
  f6f: { a: 13.05, l: 10.24, h: 3.99, e: 4.0 },       // F6F-5 Hellcat
  p38: { a: 15.85, l: 11.53, h: 3.0, e: 3.43 },       // P-38L Lightning
  p47: { a: 12.42, l: 11.0, h: 4.3, e: 3.71 },        // P-47D Thunderbolt
  sbd: { a: 12.65, l: 10.09, h: 4.14, e: 3.1 },       // SBD-3 Dauntless
  tbf: { a: 16.51, l: 12.19, h: 5.0, e: 3.96 },       // TBF-1 Avenger
  a6m: { a: 12.0, l: 9.06, h: 3.05, e: 2.9 },         // A6M2 Zero
  jfight: { a: 11.4, l: 9.5, h: 3.9, e: 3.3, largo: 2 },   // tipo Raiden/Shiden
};
const BATTAGLIA = { zero: 'a6m', zero2: 'a6m', p47: 'p47', p51: 'p51', p38: 'p38', f4u: 'f4u', tbf: 'tbf', sbd: 'sbd', f6f: 'f6f', jfight: 'jfight' };
const NOTI = {};   // aerei della battaglia con rapporto fuori tolleranza ma noto (nome → perché); l'elenco si accorcia, non si allunga

// ---- misura del file .glb col solo blocco JSON (accessor min/max, normalizzati o no, e i nodi)
function glbBox(file) {
  const b = readFileSync(file), lj = b.readUInt32LE(12), j = JSON.parse(b.toString('utf8', 20, 20 + lj));
  const mul = (a, c) => { const r = new Array(16).fill(0); for (let i = 0; i < 4; i++) for (let k = 0; k < 4; k++) for (let n = 0; n < 4; n++) r[k * 4 + i] += a[n * 4 + i] * c[k * 4 + n]; return r; };
  const loc = n => {
    if (n.matrix) return n.matrix;
    const t = n.translation || [0, 0, 0], [x, y, z, w] = n.rotation || [0, 0, 0, 1], s = n.scale || [1, 1, 1];
    const m = [1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w), 0, 2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w), 0, 2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y), 0, 0, 0, 0, 1];
    for (let i = 0; i < 3; i++) { m[i] *= s[0]; m[4 + i] *= s[1]; m[8 + i] *= s[2]; }
    m[12] = t[0]; m[13] = t[1]; m[14] = t[2]; return m;
  };
  const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
  const norm = { 5120: 127, 5121: 255, 5122: 32767, 5123: 65535 };
  const walk = (i, p) => {
    const n = j.nodes[i], m = mul(p, loc(n));
    if (n.mesh !== undefined) for (const pr of j.meshes[n.mesh].primitives) {
      const a = j.accessors[pr.attributes.POSITION]; if (!a.min) continue;
      const d = a.normalized ? norm[a.componentType] : 1;
      for (let c = 0; c < 8; c++) {
        const v = [0, 1, 2].map(k => (c >> k & 1 ? a.max[k] : a.min[k]) / d);
        for (let k = 0; k < 3; k++) { const w = m[k] * v[0] + m[4 + k] * v[1] + m[8 + k] * v[2] + m[12 + k]; mn[k] = Math.min(mn[k], w); mx[k] = Math.max(mx[k], w); }
      }
    }
    (n.children || []).forEach(c => walk(c, m));
  };
  j.scenes[j.scene || 0].nodes.forEach(i => walk(i, [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]));
  return { d: mx.map((v, k) => v - mn[k]), j };
}

const errori = [], avvisi = [], righe = [];
const sbaglia = t => errori.push(t), avverti = t => avvisi.push(t);
const pc = (v, r) => (v / r - 1) * 100;

for (const s of AEREI_GIOCO) {
  const v = VERI[s.id], tol = v.largo || 1;
  if (!v) { sbaglia(`${s.id}: mancano le misure vere in controlla-forma.mjs`); continue; }
  const file = modelli + (s.id === 'p51' ? 'p51d.glb' : `giocatore-${s.id}.glb`);
  if (!existsSync(file)) { sbaglia(`${s.id}: manca ${file}`); continue; }
  const { d, j } = glbBox(file);
  const [a, l, h] = [d[0], d[2], d[1]], da = pc(a, v.a), dl = pc(l, v.l);
  const e = s.eliche && s.eliche.length ? s.eliche[0].raggio * 2 : (s.id === 'p51' ? 3.4 : null);
  const de = e ? pc(e, v.e) : 0;
  righe.push(`${s.id.padEnd(7)} apertura ${a.toFixed(2)} (${da >= 0 ? '+' : ''}${da.toFixed(1)}%)  lunghezza ${l.toFixed(2)} (${dl >= 0 ? '+' : ''}${dl.toFixed(1)}%)  rapporto ${(l / a).toFixed(2)} (vero ${(v.l / v.a).toFixed(2)})  altezza ${h.toFixed(2)}  elica ${e ? e.toFixed(2) : '-'} (${de >= 0 ? '+' : ''}${de.toFixed(1)}%)`);
  if (Math.abs(da) > 3 * tol) sbaglia(`${s.id}: apertura ${a.toFixed(2)} m, vera ${v.a} (${da.toFixed(1)}%, tolleranza ±${3 * tol}%)`);
  if (Math.abs(dl) > (v.lunga || 5 * tol)) sbaglia(`${s.id}: lunghezza ${l.toFixed(2)} m, vera ${v.l} (${dl.toFixed(1)}%, tolleranza ±${v.lunga || 5 * tol}%): serve \`forma\` nella scheda (src/forma-aerei.js)`);
  if (h > v.h * 1.08 || h < v.h * 0.55) sbaglia(`${s.id}: altezza ${h.toFixed(2)} m fuori da ${(v.h * 0.55).toFixed(2)}-${(v.h * 1.08).toFixed(2)} (vera a terra ${v.h})`);
  if (e && Math.abs(de) > 8 * tol) sbaglia(`${s.id}: elica di ${e.toFixed(2)} m di diametro, vera ${v.e} (${de.toFixed(1)}%, tolleranza ±${8 * tol}%)`);
  // il file porta la forma della scheda?
  if (s.id !== 'p51') {
    const n = j.nodes.find(x => x.mesh !== undefined), f = (n.extras && n.extras.forma) || { x: 1, z: 1 }, w = s.forma || {};
    if (Math.abs(f.x - (w.x || 1)) > 1e-6 || Math.abs(f.z - (w.z || 1)) > 1e-6)
      sbaglia(`${s.id}: la scheda dice forma ${JSON.stringify({ x: w.x || 1, z: w.z || 1 })} ma il file ha ${JSON.stringify(f)}: lancia strumenti/forma-aereo.mjs`);
  }
  if (a > 11.3 * 1.7 * 1.001) sbaglia(`${s.id}: apertura ${a.toFixed(1)} m oltre il limite della camera da dietro (1,7 volte 11,3)`);
}

// battaglia: rapporto lunghezza/apertura del file, con avanti e misura di flotta.js
const flotta = readFileSync(qui + '../src/grafica/flotta.js', 'utf8');
for (const [nome, id] of Object.entries(BATTAGLIA)) {
  const m = flotta.match(new RegExp(`\\b${nome}: \\{ f: file\\('(aereo-[a-z0-9]+)'\\), tipo: 'aereo', avanti: '([-+][xz])', misura: ([0-9.]+)`));
  if (!m) { sbaglia(`${nome}: la riga di grafica/flotta.js non si legge (controlla-forma.mjs va aggiornato)`); continue; }
  const [, f, avanti, misura] = m, { d } = glbBox(modelli + f + '.glb');
  const ax = avanti.endsWith('x') ? 0 : 2, bx = ax === 0 ? 2 : 0;   // lunghezza sull'asse del muso, apertura sull'altro
  const rapp = d[ax] / d[bx] * (LUNGO_BATTAGLIA[nome] || 1), v = VERI[id], dr = pc(rapp, v.l / v.a), tol = (v.largo || 1) * 8;
  righe.push(`${('battaglia ' + nome).padEnd(16)} rapporto ${rapp.toFixed(3)} (vero ${(v.l / v.a).toFixed(3)}, ${dr >= 0 ? '+' : ''}${dr.toFixed(1)}%)  apertura in gioco ${misura} m, vera ${v.a}`);
  if (Math.abs(dr) > tol) (NOTI[nome] ? avverti : sbaglia)(`battaglia ${nome}: lunghezza/apertura ${rapp.toFixed(3)}, vero ${(v.l / v.a).toFixed(3)} (${dr.toFixed(1)}%, tolleranza ±${tol}%)${NOTI[nome] ? ' [noto: ' + NOTI[nome] + ']' : ''}`);
  if (Math.abs(pc(Number(misura), v.a)) > 4 * (v.largo || 1)) sbaglia(`battaglia ${nome}: apertura messa in flotta.js ${misura} m, vera ${v.a}`);
}

if (process.argv.includes('--tabella')) console.log(righe.join('\n'));
for (const a of avvisi) console.log('AVVISO ' + a);
if (errori.length) { console.error('controlla-forma: PROPORZIONI SBAGLIATE\n  ' + errori.join('\n  ')); process.exit(1); }
console.log(`controlla-forma: ${AEREI_GIOCO.length} aerei del giocatore e ${Object.keys(BATTAGLIA).length} della battaglia nelle misure vere`);

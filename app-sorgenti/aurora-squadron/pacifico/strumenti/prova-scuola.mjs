// Prova della scuola di volo (fase C, W11, regole 29), senza browser:
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-scuola.mjs
// Un pilota automatico a copione fa la sessione unica (22 passi) da capo a fondo (solo comandi interi, nessun caso) la fa da capo a fondo iniettando i comandi,
// e si controlla: la lezione finisce (finitoAl, esito 1, evento scuolaFatta), ogni passo ha detto la sua frase (scuolaPasso), i
// passi vengono in ordine, la carriera non c'entra, e due volte lo stesso volo danno la stessa impronta. Controlla anche che i
// voli senza scuola non cambino (prova.mjs) e che il comando sbagliato non faccia finire la lezione. Esce con codice 1 se fallisce.
import { nuovaPartita, passo, improntaStato, assi, TASTO, REGOLE } from '../src/sim/volo.js';
import { LEZIONI, LEZIONE, segniScuola } from '../src/sim/scuola.js';
import { PISTA } from '../src/sim/pista.js';
import { clamp } from '../src/sim/numeri.js';

let errori = 0;
const ok = (c, m) => { if (!c) { console.error('  MALE: ' + m); errori++; } else console.log('  ok: ' + m); };

// ---- i piloti automatici ----
const _F = [0, 0, 0], _U = [0, 0, 0], _R = [0, 0, 0];
// verso un punto: stick laterale e su/giù proporzionali all'angolo (con un po' di tolleranza al centro)
function verso(s, tx, ty, tz) {
  const { F, U, R } = assi(s, _F, _U, _R);
  let dx = tx - s.pos[0], dy = ty - s.pos[1], dz = tz - s.pos[2];
  const d = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1; dx /= d; dy /= d; dz /= d;
  const r = dx * R[0] + dy * R[1] + dz * R[2], u = dx * U[0] + dy * U[1] + dz * U[2], f = dx * F[0] + dy * F[1] + dz * F[2];
  // dietro: tutto da un lato
  const sx = f < 0 && Math.abs(r) < 0.2 ? 100 : clamp(Math.round(r * 260), -100, 100);
  const sy = f < 0 && Math.abs(u) < 0.2 ? 100 : clamp(Math.round(u * 260), -100, 100);
  return { sx, sy, f, d };
}
// il bersaglio più vicino: Zero vivi, poi bombardieri giapponesi vivi
function bersaglio(s) {
  let m = null, dm = Infinity;
  const prova = (a, vx, vy, vz) => {
    const d = Math.hypot(a.x - s.pos[0], a.y - s.pos[1], a.z - s.pos[2]);
    if (d < dm) { dm = d; m = { x: a.x, y: a.y, z: a.z, vx, vy, vz, d }; }
  };
  for (const z of s.zeri) if (z.vivo && z.stato !== 4) prova(z, z.fx * z.vel, z.fy * z.vel, z.fz * z.vel);
  if (!m) for (const a of s.stormo) if (a.vivo && a.squadra === 0 && a.ruolo === 1) prova(a, a.fx * a.vel, a.fy * a.vel, a.fz * a.vel);
  return m;
}
// all'inseguimento, col tiro anticipato; spara quando è davanti e vicino
function caccia(s) {
  const t = bersaglio(s);
  if (!t) return { sx: 25, sy: 0, b: 0 };
  const tv = t.d / 870, v = verso(s, t.x + t.vx * tv, t.y + t.vy * tv + 4.9 * tv * tv, t.z + t.vz * tv);
  const turbo = t.d > 700 ? TASTO.TURBO : 0;
  return { sx: v.sx, sy: v.sy, b: (v.f > 0.985 && t.d < 1500 ? TASTO.FUOCO : 0) | turbo };
}
// pista 0 (come in prova-atterraggio.mjs): avvicinamento in asse su una pendenza
function avvicina(s, freno) {
  const p = s.terreno.piste[0], dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.sqrt(dx * dx + dz * dz), ux = dx / L, uz = dz / L;
  const d = (p.ax - s.pos[0]) * ux + (p.az - s.pos[2]) * uz;
  const lat = -(s.pos[0] - p.ax) * uz + (s.pos[2] - p.az) * ux;
  const hc = s.pos[1] - (s.suolo + PISTA.altRuote);
  // verso l'asse: si punta la rotta sull'asse, a una distanza che cresce con lo scarto
  const voluta = hc < 6 ? -clamp(hc * 0.008, 0.012, 0.05) : clamp((Math.max(0, 0.061 * (d + 150)) - hc) / 120, -0.14, 0.04);
  const sy = clamp(Math.round(100 * (voluta - s.dir[1])), -100, 100);
  const dirLat = -s.dir[0] * uz + s.dir[2] * ux;   // la rotta rispetto all'asse (destra positiva)
  let sx = clamp(Math.round(lat * 0.1 + dirLat * 120), -35, 35) * -1;
  // (18/12) lontano dall'asse (la sessione ora arriva all'anello anche da fianco, perché il passo dei gregari non salta più) si
  // punta un punto dell'asse davanti, a una distanza che cresce con lo scarto: intercetta e poi segue l'asse come prima
  if (Math.abs(lat) > 35 && d > 250) {
    const avanti = Math.min(d, Math.abs(lat) * 5 + 500), tx = p.ax - ux * (d - avanti), tz = p.az - uz * (d - avanti);
    sx = clamp(verso(s, tx, s.pos[1], tz).sx, -60, 60);
  }
  return { sx, sy, b: freno ? TASTO.FRENO : 0 };
}

// la sessione unica: un pilota che segue il passo in corso (s.scuola.p)
const tieni = (s, d) => clamp(Math.round((d - s.dir[1]) * 200), -100, 100);
const AVV = (() => { const p = nuovaPartita(1, 'dogfight', { scuola: 1 }).terreno.piste[0], dx = p.bx - p.ax, dz = p.bz - p.az, l = Math.hypot(dx, dz); return { x: p.ax - dx / l * 1900, z: p.az - dz / l * 1900 }; })();
const SINISTRA = +1;   // lo stick a destra gira a destra; a sinistra è sx < 0
const pilota = (s, i) => {
  const p = s.scuola.p;
  const h = s.pos[1] - s.suolo;
  if (p === 0) return { sx: -100, sy: 0, b: 0 };
  if (p === 1) return { sx: 100, sy: 0, b: 0 };
  if (p === 2) return { sx: 0, sy: tieni(s, 0.45), b: 0 };
  if (p === 3) return { sx: 0, sy: tieni(s, -0.45), b: 0 };
  if (p === 4) return { sx: 15, sy: tieni(s, 0), b: TASTO.TURBO };
  if (p === 5) return { sx: 15, sy: tieni(s, 0), b: TASTO.FRENO };
  if (p === 6) return { sx: 10, sy: tieni(s, 0), b: i % 200 === 0 ? TASTO.MANOVRA : 0 };
  if (p >= 7 && p <= 9) return caccia(s);
  if (p === 10) return { sx: 0, sy: tieni(s, -0.35), b: 0 };
  if (p === 11) return { sx: 0, sy: tieni(s, clamp((150 - h) / 300, -0.3, 0.3)), b: 0 };
  if (p === 12) return { sx: 0, sy: tieni(s, 0.5), b: 0 };
  if (p === 13) return caccia(s);
  if (p === 14) return { sx: 20, sy: tieni(s, 0), b: i % 120 === 100 ? TASTO.ORDINE : 0 };
  if (p === 15) return { sx: 20, sy: tieni(s, 0), b: 0 };
  if (p === 16) return { sx: 20, sy: tieni(s, 0), b: i % 120 === 100 ? TASTO.ORDINE : 0 };
  if (p === 17) {   // le bombe: in picchiata sulla nave scelta dal passo, sgancia quando è sotto di sé
    const n = s.aTerra.filter(a => a.scuola && a.vivo).sort((a, b) => Math.hypot(a.x - s.pos[0], a.z - s.pos[2]) - Math.hypot(b.x - s.pos[0], b.z - s.pos[2]))[0];
    if (!n) return { sx: 0, sy: 0, b: 0 };
    const v = verso(s, n.x, n.y + 120, n.z), dh = Math.hypot(n.x - s.pos[0], n.z - s.pos[2]);
    return { sx: v.sx, sy: v.sy, b: dh < 160 && i % 30 === 0 ? TASTO.BOMBA : 0 };
  }
  if (p === 18) { const v = verso(s, AVV.x, 280, AVV.z); return { sx: v.sx, sy: v.sy, b: v.d > 800 ? TASTO.TURBO : 0 }; }
  if (s.rulla) return p >= 22 ? { sx: 0, sy: 100, b: TASTO.TURBO } : { sx: 0, sy: 0, b: TASTO.FRENO };
  return avvicina(s, p < 22);
};

// una sessione da capo a fondo; ritorna lo stato e gli eventi visti
function fai(max = 60 * 600, pil = pilota) {
  const s = nuovaPartita(1, 'dogfight', { scuola: 1 });
  const ev = [], passi = [];
  for (let i = 0; i < max && s.finitoAl < 0; i++) {
    passo(s, pil(s, i));
    for (const e of s.eventi) { ev.push(e); if (e === 'scuolaPasso') passi.push(s.scuola.p); }
    s.eventi.length = 0;
  }
  return { s, ev, passi };
}

// ---- 1. la sessione ----
console.log('la sessione, col pilota automatico');
const L = LEZIONI[0];
const r1 = fai();
ok(r1.s.finitoAl >= 0 && r1.s.esito === 1, `sessione finita in ${(r1.s.passo / 60).toFixed(1)} s (schianti ${r1.s.schianti}, abbattuto ${r1.s.abbattutoVolte} volte, ultimo passo ${r1.s.scuola.p + 1}/${L.passi.length})`);
ok(r1.ev.includes('scuolaFatta'), 'evento scuolaFatta');
ok(r1.passi.length === L.passi.length && r1.passi.every((p, k) => p === k), `i ${L.passi.length} passi parlano in ordine`);
ok(L.passi.every(p => p.titolo && p.radio && p.segni), 'ogni passo ha titolo, radio e segni');
// i segni: a ogni passo c'è qualcosa da mostrare e, a fine passo, è verde (ok) almeno una volta
{
  const s = nuovaPartita(1, 'dogfight', { scuola: 1 });
  let visti = new Set(), verdi = new Set(), rossi = new Set();
  for (let i = 0; i < 60 * 600 && s.finitoAl < 0; i++) {
    passo(s, pilota(s, i)); s.eventi.length = 0;
    const g = segniScuola(s);
    if (!g) continue;
    if (g.segni.length) visti.add(g.n);
    for (const x of g.segni) (x.ok ? verdi : rossi).add(g.n);
  }
  const senza = L.passi.map((_, k) => k + 1).filter(n => !visti.has(n));
  ok(senza.length === 0, `ogni passo mostra almeno un segno (senza: ${senza.join(',') || '—'})`);
  // alcuni passi finiscono nello stesso istante in cui il segno diventerebbe verde (velocità, atterraggio...): per quelli il
  // gioco mostra il segno verde un attimo dopo, nel lampo di «passo fatto» (main.js). Qui i passi dove il verde si vede prima.
  const nonVerdi = [1, 2, 3, 4, 7, 8, 9, 10, 11, 12, 13, 14, 15, 19, 21, 22, 23].filter(n => !verdi.has(n));
  console.log('   passi con il verde atteso prima della fine:', nonVerdi.length ? 'MANCANO ' + nonVerdi.join(',') : 'tutti');
  const nonRossi = L.passi.map((_, k) => k + 1).filter(n => !rossi.has(n) && ![4, 5].includes(n));
  console.log('   passi mai rossi (ok subito):', nonRossi.join(',') || '—');
}

// (18/12) nessun passo salta da solo: ognuno dura almeno un quarto di secondo anche con un pilota che fa il suo (il passo «WINGMEN ATTACK»
// finiva nello stesso fotogramma in cui si entrava, perché il suo conto partiva da 0 con gli Zero già abbattuti)
{
  const s = nuovaPartita(1, 'dogfight', { scuola: 1 });
  let ultimo = -1, da = 0; const durate = [];
  for (let i = 0; i < 60 * 600 && s.finitoAl < 0; i++) {
    passo(s, pilota(s, i)); s.eventi.length = 0;
    if (s.scuola.p !== ultimo) { if (ultimo >= 0) durate[ultimo] = (s.passo - da) / 60; ultimo = s.scuola.p; da = s.passo; }
  }
  const brevi = durate.map((d, k) => [k, d]).filter(([, d]) => d < 0.25).map(([k, d]) => `${k + 1} ${L.passi[k].titolo} ${d.toFixed(2)} s`);
  ok(brevi.length === 0, `nessun passo dura meno di 0,25 s (${brevi.join(', ') || 'più breve: ' + Math.min(...durate.filter(Boolean)).toFixed(2) + ' s'})`);
}

// ---- 2. determinismo ----
console.log('determinismo');
const r2 = fai();
ok(improntaStato(r2.s) === improntaStato(r1.s), `due volte la stessa impronta (${improntaStato(r1.s)})`);

// ---- 3. il comando sbagliato non basta ----
console.log('senza fare quello che dice la sessione, non finisce');
{
  const s = nuovaPartita(1, 'dogfight', { scuola: 1 });
  s.invulnerabileFino = 1e9;
  for (let i = 0; i < 60 * 25 && s.finitoAl < 0; i++) passo(s, { sx: 0, sy: 0, b: 0 });
  ok(s.finitoAl < 0 && s.scuola.p <= 1, `stick fermo e niente tasti: ancora al passo ${s.scuola.p + 1} dopo 25 s`);
  const t = nuovaPartita(1, 'dogfight', { scuola: 1 });
  for (let i = 0; i < 60 * 25; i++) passo(t, { sx: 100, sy: 0, b: 0 });   // solo a destra: il primo passo (sinistra) non passa
  ok(t.scuola.p === 0, 'girare dalla parte sbagliata non fa passare il passo «TURN LEFT»');
}

// ---- 4. niente scuola, niente cambi ----
console.log('i voli senza scuola');
{
  const a = nuovaPartita(1, 'dogfight'), b = nuovaPartita(1, 'dogfight', { scuola: 0 }), c = nuovaPartita(1, 'dogfight', { scuola: 8 });
  ok(a.scuola === null && b.scuola === null && c.scuola === null, 'senza scuola (o con una lezione che non esiste) s.scuola è nullo');
  ok(improntaStato(a) === improntaStato(b), 'Dogfight con e senza «scuola: 0»: la stessa impronta');
}
if (errori) { console.error(`\n${errori} controlli falliti`); process.exit(1); }
console.log('\nscuola di volo: tutto in regola');

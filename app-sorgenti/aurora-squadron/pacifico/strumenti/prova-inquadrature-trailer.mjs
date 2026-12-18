// Aurora Squadron: Pacific 1942 — il trailer d'apertura: mani ferme e spari (18/12). Controllo in Node, senza browser.
//
// Davide (18/12): «il video di presentazione iniziale deve essere fatto con F4U che spara contro aereo giapponese, il pilota non muove le mani
// o le dita e soprattutto gli spari devono essere più fighi». Due regole, ciascuna col suo controllo:
//   1. MANI FERME. Nel trailer (copione.maniFerme) nessun pilota muove le mani né le dita: né i gesti (saluto, segnale, forza), né la destra
//      che segue lo stick, né la sinistra che segue la manetta, né le dita che si stringono sotto i g o tremano. Prova vera su creaPilota
//      (pilota-vivo.js) con uno scheletro finto: con `fermo` la mano e le dita stanno nello STESSO punto qualunque cosa faccia l'aereo
//      (rollio, beccheggio, manetta, g, un gesto richiesto); senza `fermo` si muovono (controprova: se no la prova non misura niente).
//      La regia passa `fermo` a ogni pilota e a quello della cabina, aerei-vivi.js e siediPilota lo girano a muovi().
//   2. SPARI CHE SI VEDONO. Il trailer gira a vuoto (la regia vera, senza scena né audio) e si contano: i colpi sparati in ogni inquadratura,
//      quelli che arrivano a segno e fanno il loro effetto sul bersaglio (lampo `colpoAereo` sul corpo dello Zero, non nel vuoto), quanto i
//      colpi mirati passano vicino allo Zero (il tiro porta davanti al bersaglio, come un pilota vero), l'inquadratura «cannoni» fuori
//      dalla cabina con lo Zero e i cannoni nel quadro su cinque schermi. Il disegno (lampi di bocca grandi, traccianti luminosi, bossoli,
//      scintille sullo Zero) sta in scena.js ed effetti.js: qui se ne controlla che ci sia, la prova a occhio sono le foto.
// Uso: node strumenti/prova-inquadrature-trailer.mjs [--verbose]   (esce con 1 se un controllo non passa). La build lo esegue attraverso
// strumenti/prova-regressioni.mjs.
import fs from 'node:fs';
import path from 'node:path';
import * as THREE from 'three';
import { PAC } from './comune.mjs';

const leggi = f => fs.readFileSync(path.join(PAC, f), 'utf8');
const SCHERMI = [['16:9', 1280, 720], ['iPhone di lato', 844, 390], ['iPhone dritto', 390, 844], ['iPad di lato', 1024, 768], ['iPad dritto', 768, 1024]];
// le finestre del copione dove si spara (devono coincidere con TRAILER: «mirino», «cannoni», «colpito»)
export const FINESTRE = { mirino: [16, 18.06], cannoni: [18.06, 19.56], colpito: [19.56, 21] };
export const MINIMI = { sparimirino: 20, sparicannoni: 20, sparicolpito: 12, lampicannoni: 4, lampimirino: 3 };
export const MISS_P90 = 5;       // m: il 90% dei colpi mirati passa entro 5 m dal centro dello Zero (l'ala è larga 12 m)
export const LAMPO_VICINO = 8;   // m: un lampo sul bersaglio sta entro 8 m dal centro dello Zero

// ---------------------------------------------------------------- 1. mani ferme: creaPilota con uno scheletro finto
// uno scheletro seduto con il braccio piegato (la mano ben dentro la portata: il busto che ondeggia non la tira)
function datiFinti(THREE_) {
  const V = (x, y, z) => new THREE_.Vector3(x, y, z), posti = { Bacino: V(0, 0.9, 0.2), Colonna: V(0, 1.05, 0.2), Petto: V(0, 1.25, 0.2), Collo: V(0, 1.45, 0.2), Testa: V(0, 1.55, 0.2) };
  for (const [l, s] of [['Sx', -1], ['Dx', 1]]) {
    posti['Spalla' + l] = V(0.12 * s, 1.4, 0.2); posti['Braccio' + l] = V(0.22 * s, 1.38, 0.2); posti['Avambraccio' + l] = V(0.27 * s, 1.12, 0.15); posti['Mano' + l] = V(0.22 * s, 1.0, -0.02);
    posti['DitaA' + l] = V(0.22 * s, 0.95, -0.06); posti['DitaB' + l] = V(0.22 * s, 0.92, -0.1); posti['DitaC' + l] = V(0.22 * s, 0.89, -0.13); posti['Pollice' + l] = V(0.2 * s, 0.98, -0.04);
  }
  const geometria = new THREE_.BoxGeometry(0.4, 1.6, 0.3); geometria.computeBoundingSphere();
  const forma = { punta: V(0, 0, -1), mano: 0.05, braccio: 0.05, avambraccio: 0.045 };
  return { posti, geometria, materiale: new THREE_.MeshBasicMaterial(), asse: { Sx: V(1, 0, 0), Dx: V(-1, 0, 0) }, forme: { Sx: forma, Dx: forma } };
}
const OSSA_MANI = ['Sx', 'Dx'].flatMap(l => ['Mano', 'DitaA', 'DitaB', 'DitaC', 'Pollice'].map(n => n + l));

// la posizione (nel mondo) di ogni osso delle mani dopo una sequenza di ordini; `base` aggiunge le opzioni (fermo, gesto)
async function posizioniMani(base) {
  const { creaPilota } = await import('../src/grafica/pilota-vivo.js');
  const p = creaPilota(datiFinti(THREE), 0.3);
  const ordini = [[0, 0, 0.6, 1], [1, 0.6, 1, 3], [-1, -0.8, 0, 5], [0.7, 1.2, 0.2, 2], [-0.4, -1, 1, 6], [0, 0, 0.6, 1]];
  const out = [], v = new THREE.Vector3();
  let t = 0;
  for (const [rol, bec, gas, g] of ordini) {
    for (let i = 0; i < 40; i++) { t += 1 / 60; p.muovi(1 / 60, { t, rol, bec, gas, g, parla: i > 20, ...(base || {}), ...(base && base.gesto ? { gesto: { nome: base.gesto, u: t % 3 } } : {}) }); }
    out.push(OSSA_MANI.map(n => { p.ossa[n].getWorldPosition(v); return [v.x, v.y, v.z]; }));
  }
  return out;
}
const spostamento = (a, b) => Math.max(...a.map((p, i) => Math.hypot(p[0] - b[i][0], p[1] - b[i][1], p[2] - b[i][2])));

export async function controllaMani() {
  const difetti = [], misure = {};
  const { TRAILER } = await import('../src/apertura/copione.js');
  if (TRAILER.maniFerme !== true) difetti.push('il copione del trailer non ha maniFerme: true');
  // controprova: senza `fermo` le mani seguono stick, manetta e g (se no questa prova non misurerebbe niente)
  const libere = await posizioniMani({});
  misure.libere = Math.max(...libere.slice(1).map(o => spostamento(o, libere[0])));
  if (!(misure.libere > 0.01)) difetti.push(`senza «fermo» le mani non si muovono (${misure.libere.toFixed(4)} m): la prova non misura niente`);
  // con `fermo`: stesso punto qualunque cosa faccia l'aereo, anche chiedendo un gesto
  for (const gesto of [null, 'forza', 'saluto', 'segnale']) {
    const f = await posizioniMani({ fermo: true, ...(gesto ? { gesto } : {}) });
    const m = Math.max(...f.slice(1).map(o => spostamento(o, f[0])));
    misure['fermo' + (gesto ? '-' + gesto : '')] = m;
    if (!(m < 0.003)) difetti.push(`con «fermo»${gesto ? ' e il gesto «' + gesto + '»' : ''} le mani o le dita si muovono di ${(m * 1000).toFixed(1)} mm (massimo 3)`);
  }
  // la strada fino a muovi(): regia → pilota di ogni aereo e della cabina → aerei-vivi.js e siediPilota
  const rg = leggi('src/apertura/regia.js'), av = leggi('src/grafica/aerei-vivi.js'), pv = leggi('src/grafica/pilota-vivo.js');
  if (!/const fermo = !!copione\.maniFerme;/.test(rg) || !/parla: !!\(o && o\.parla\), fermo \}/.test(rg)) difetti.push('regia.js non passa `fermo` a ogni pilota del trailer');
  if (!/fermo: !!\(o && o\.fermo\)/.test(av)) difetti.push('aerei-vivi.js non passa `fermo` a muovi() dei piloti dei nemici e dei gregari');
  if (!/fermo: !!\(s\.pilota && s\.pilota\.fermo\)/.test(pv)) difetti.push('siediPilota (pilota-vivo.js) non passa `fermo` al pilota della cabina');
  return { difetti, misure };
}

// ---------------------------------------------------------------- 2. spari: la regia del trailer a vuoto
const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
export async function percorsoSpari({ W, H, seme = 1 }) {
  const { creaRegia } = await import('../src/apertura/regia.js');
  const { TRAILER } = await import('../src/apertura/copione.js');
  const { nuovaPartita } = await import('../src/sim/volo.js');
  const partita = Object.create(nuovaPartita(seme, 'dogfight'), { aereo: { value: 'f4u' } });
  let ultima = null, T = 0, spari = [], lampi = [], regia = null;
  const finta = { renderer: { domElement: { clientWidth: W, clientHeight: H } }, sole: () => new THREE.Vector3(0.5, 0.4, 0.2).normalize(),
    cinepresa: c => { ultima = c; }, inCinepresa: () => false, sparo() { spari.push(T); }, cinema() {},
    lampi(l) { for (const x of l) { const zeri = regia.attori().filter(a => a.d.ruolo === 'zero'); lampi.push({ t: T, tipo: x.tipo, d: zeri.length ? Math.min(...zeri.map(a => dist([x.x, x.y, x.z], a.pr))) : Infinity }); } } };
  regia = creaRegia({ scena: finta, suoni: null, fonica: null, copione: TRAILER });
  const set = regia.avvia(partita);
  const colpi = new Map(), storia = {}, inq = [], mani = { attori: 0, senza: 0, gesti: 0, eroe: null };
  const quadro = [];
  const cam = new THREE.PerspectiveCamera(40, W / H, 0.1, 5000), v = new THREE.Vector3();
  for (let k = 0; T <= 21.2; k++) {
    // grosso fino all'attacco, fine (1/60) mentre si spara: i colpi vanno a 600+ m/s, un passo largo non li vede
    const dt = T < FINESTRE.mirino[0] - 0.5 ? 1 / 15 : 1 / 60;
    T = k ? T + dt : 0; regia.passo(T, k ? dt : 0);
    const d = regia.copione(); if (!d || !ultima) continue;
    // lo Zero nel tempo (per sapere dov'era quando un colpo è arrivato)
    for (const a of regia.attori()) {
      (storia[a.nome] ||= []).push([T, a.pr[0], a.pr[1], a.pr[2]]);
      mani.attori++; if (!a.ogg.pilota) mani.senza++; else if (!a.ogg.pilota.fermo || a.ogg.pilota.gesto) mani.gesti++;
    }
    if (set.pilota && !set.pilota.fermo) mani.eroe = 'nel set il pilota della cabina non è fermo';
    for (const c of set.colpi) if (c.bersaglio && !colpi.has(c)) colpi.set(c, { x0: c.x0, y0: c.y0, z0: c.z0, vx: c.vx, vy: c.vy, vz: c.vz, nato: c.nato, tPresa: c.tPresa, colpisce: c.colpisce, bers: c.bersaglio });
    inq.push({ t: T, nome: d.nome, cabina: regia.cabina() });
    // lo Zero nel quadro (camera del trailer su questo schermo)
    const z = regia.attori().find(a => a.d.ruolo === 'zero'), eroe = regia.attori().find(a => a.nome === 'eroe');
    if (z && FINESTRE.mirino[0] <= T && T <= FINESTRE.colpito[1]) {
      cam.fov = ultima.fov; cam.aspect = W / H; cam.position.set(...ultima.pos); cam.up.set(...ultima.su); cam.lookAt(...ultima.mira); cam.updateMatrixWorld(true); cam.updateProjectionMatrix();
      v.set(z.pr[0], z.pr[1], z.pr[2]).project(cam);
      const dz = dist(ultima.pos, z.pr), dista = eroe ? dist(ultima.pos, eroe.pr) : Infinity;
      quadro.push({ t: T, nome: d.nome, x: v.x, y: v.y, davanti: v.z < 1, dz, dista, grande: 12 / dz / (2 * Math.tan(cam.fov * Math.PI / 360)) });
    }
  }
  regia.ferma();
  // quanto ogni colpo mirato passa lontano dal centro dello Zero, nell'istante in cui lo raggiunge
  const miss = [];
  for (const c of colpi.values()) {
    const s = storia[c.bers.d ? c.bers.nome : ''] || Object.values(storia).find(h => h.length && Math.abs(h[0][1] - c.bers.pr[0]) < 1e9), tt = c.nato + c.tPresa;
    if (!s) continue;
    let i = s.findIndex(p => p[0] >= tt); if (i < 1) continue;
    const a = s[i - 1], b = s[i], u = (tt - a[0]) / ((b[0] - a[0]) || 1), P = [a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u];
    miss.push(dist([c.x0 + c.vx * c.tPresa, c.y0 + c.vy * c.tPresa, c.z0 + c.vz * c.tPresa], P));
  }
  miss.sort((a, b) => a - b);
  return { spari, lampi, miss, mani, inq, quadro, aSegno: [...colpi.values()].filter(c => c.colpisce).length, mirati: colpi.size };
}

const nella = (ts, [a, b]) => ts.filter(t => t >= a && t < b).length;
const p = (lista, q) => lista.length ? lista[Math.min(lista.length - 1, Math.floor(lista.length * q))] : Infinity;

export async function controllaSpari({ schermi = SCHERMI } = {}) {
  const difetti = [], misure = {};
  // i colpi, i lampi e la mira non dipendono dallo schermo: una volta sul primo, poi il quadro su ogni schermo
  for (const [nome, W, H] of schermi) {
    const r = await percorsoSpari({ W, H });
    if (nome === schermi[0][0]) {
      for (const k of ['mirino', 'cannoni', 'colpito']) {
        const n = nella(r.spari, FINESTRE[k]); misure['spari ' + k] = n;
        if (n < MINIMI['spari' + k]) difetti.push(`«${k}»: ${n} colpi sparati, almeno ${MINIMI['spari' + k]}`);
      }
      const colpoAereo = (a, b) => r.lampi.filter(l => l.tipo === 'colpoAereo' && l.t >= a && l.t < b);
      for (const k of ['mirino', 'cannoni']) {
        const l = colpoAereo(...FINESTRE[k]); misure['colpi a segno ' + k] = l.length;
        if (l.length < MINIMI['lampi' + k]) difetti.push(`«${k}»: ${l.length} colpi a segno sullo Zero, almeno ${MINIMI['lampi' + k]}`);
      }
      const lontani = r.lampi.filter(l => l.tipo === 'colpoAereo' && l.d > LAMPO_VICINO);
      misure['lampi lontani dallo Zero'] = lontani.length;
      if (lontani.length) difetti.push(`${lontani.length} colpi a segno compaiono a più di ${LAMPO_VICINO} m dallo Zero (il più lontano ${Math.max(...lontani.map(l => l.d)).toFixed(1)} m)`);
      misure['colpi mirati'] = r.mirati; misure['mira p50'] = +p(r.miss, 0.5).toFixed(2); misure['mira p90'] = +p(r.miss, 0.9).toFixed(2);
      if (r.mirati < 40) difetti.push(`solo ${r.mirati} colpi mirati allo Zero (il tiro «verso» non è attivo?)`);
      if (!(p(r.miss, 0.9) <= MISS_P90)) difetti.push(`il tiro mirato non porta davanti allo Zero: il 90% dei colpi passa a ${p(r.miss, 0.9).toFixed(1)} m (massimo ${MISS_P90})`);
      // mani ferme anche in regia: ogni pilota ha il suo ordine `fermo`, nessun gesto
      if (r.mani.senza || r.mani.gesti || r.mani.eroe) difetti.push(`piloti del trailer non fermi: ${r.mani.senza} senza ordine, ${r.mani.gesti} con gesti o mani libere${r.mani.eroe ? ', ' + r.mani.eroe : ''}`);
      // l'ordine delle inquadrature e la camera esterna sui cannoni
      const ord = []; for (const x of r.inq) if (ord[ord.length - 1] !== x.nome) ord.push(x.nome);
      const i = ord.indexOf('mirino');
      if (i < 0 || ord[i + 1] !== 'cannoni' || ord[i + 2] !== 'colpito') difetti.push(`l'ordine delle inquadrature non è mirino → cannoni → colpito (${ord.slice(Math.max(0, i), i + 3).join(' → ')})`);
      const dentro = r.inq.filter(x => x.nome === 'cannoni' && x.cabina).length;
      if (dentro) difetti.push(`«cannoni» è in cabina per ${dentro} fotogrammi: deve stare fuori, dietro l'ala, per far vedere i cannoni`);
    }
    // lo Zero sta nel quadro durante gli spari, ben riconoscibile; nei «cannoni» c'è anche il Corsair vicino (ala e cannoni)
    const q = r.quadro.filter(x => x.nome === 'cannoni' || x.nome === 'mirino' || x.nome === 'colpito');
    const fuori = q.filter(x => !x.davanti || Math.abs(x.x) > 0.95 || Math.abs(x.y) > 0.95);
    misure['fuori quadro ' + nome] = fuori.length;
    if (fuori.length > q.length * 0.04) difetti.push(`${nome}: lo Zero esce dal quadro in ${fuori.length} fotogrammi su ${q.length} (primo a ${fuori[0].t.toFixed(2)} s, «${fuori[0].nome}»)`);
    const piccolo = q.filter(x => x.grande < 0.03);
    if (piccolo.length > q.length * 0.1) difetti.push(`${nome}: lo Zero è piccolo (meno del 3% del quadro) in ${piccolo.length} fotogrammi su ${q.length}`);
    const canno = q.filter(x => x.nome === 'cannoni');
    const lontano = canno.filter(x => x.dista > 25);
    if (lontano.length) difetti.push(`${nome}: nei «cannoni» la camera sta a più di 25 m dal Corsair (${lontano.length} fotogrammi): non si vedrebbero i cannoni`);
  }
  // il disegno degli spari (la prova a occhio sono le foto): lampi di bocca, traccianti, bossoli e scintille sullo Zero nel cinema
  const sc = leggi('src/scena.js'), ef = leggi('src/grafica/effetti.js');
  if (!/kCinema/.test(sc) || !/cinemaF \? 0\.9 :/.test(sc) && !/cinemaF[^;\n]*0\.9/.test(sc)) difetti.push('scena.js: i lampi di bocca del trailer non sono grandi e quasi sempre accesi (kCinema, probabilità 0,9)');
  if (!/cinemaF && !cine\.attiva\) \{[^}]{0,200}effetti\.bossolo\(/.test(sc)) difetti.push('scena.js: nel trailer i colpi non lasciano bossoli (effetti.bossolo)');
  if (!/cinemaF \? \{ \.\.\.arma0/.test(sc)) difetti.push('scena.js: i traccianti del trailer non sono più grossi e luminosi di quelli del gioco');
  if (!/function colpoCinema/.test(ef) || !/api\.cinema && !nave\) return colpoCinema/.test(ef)) difetti.push('effetti.js: i colpi a segno sugli aerei nel trailer non hanno il loro effetto (colpoCinema)');
  if (!/bossolo\(x, y, z, vx, vy, vz\)/.test(ef)) difetti.push('effetti.js: manca il bossolo');
  return { difetti, misure };
}

if (import.meta.url === new URL(process.argv[1], 'file://').href) {
  const verbose = process.argv.includes('--verbose');
  const m = await controllaMani(), s = await controllaSpari();
  if (verbose) { console.log('mani', JSON.stringify(m.misure)); console.log('spari', JSON.stringify(s.misure, null, 1)); }
  const tutti = [...m.difetti, ...s.difetti];
  for (const d of tutti) console.log('NO  ' + d);
  console.log(tutti.length ? `${tutti.length} difetti` : 'ok: mani ferme e spari del trailer');
  process.exit(tutti.length ? 1 : 0);
}

// Aurora Pacific — l'inquadratura da dietro tiene INTERO l'aereo del giocatore nel rettangolo sicuro dello schermo (18/12).
// Davide: «sull'iPhone in piedi va ancora, in orizzontale lo schermo si riempie del culo dell'aereo». Prima la camera regolava
// solo l'apertura alare: B-25, G4M e C-47 (fusoliere di 19-20 m, la coda a pochi metri dalla camera) coprivano il 58-71% della
// larghezza e fino all'85% dell'altezza, sopra pulsanti, mappina e strumenti (il C-47 usciva anche dal bordo alto).
// Nella build (npm run build), senza browser, in pochi secondi:
//   1. per OGNI aereo del giocatore (i vertici veri del suo .glb) e per ogni schermo di lato (iPhone 844×390, iPhone SE 667×375,
//      iPad 1180×820, iPad 1024×768, Mac 1440×900 e 1920×1080, più i telefoni e i tablet piccoli), in Dogfight (arena) e nel volo libero, fermo e a tutte le
//      velocità: l'aereo sta dentro il rettangolo sicuro (SICURO in src/inquadratura.js: larghezza, altezza, bordo alto e basso);
//   2. i caccia non si toccano: dove già stavano dentro (ora tutti, a velocità di crociera) la camera resta com'era (k = 1);
//   3. la camera non scappa: mai oltre 50 m dall'aereo e senza salti bruschi al variare della velocità;
//   4. la prova sa fallire: senza la regola i bombardieri escono dal rettangolo (mutazione), e scena.js usa davvero la regola;
//   5. col telefono dritto non cambia niente (lì vale la regola dell'apertura, CHASE_LARGO).
// Il controllo sul browser (proietta i vertici veri dell'aereo sullo schermo, su iPhone di lato e in piedi, iPad, Mac) sta in
// prova-dispositivi-browser.mjs: `PROVA_AEREO=c47 npm run prova-dispositivi` lo fa con un bombardiere (misuraAereoSchermo in comune.mjs).
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { PAC } from './comune.mjs';
const I = await import(path.join(PAC, 'src/inquadratura.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
const { regoleDi, REGOLE } = await import(path.join(PAC, 'src/sim/volo.js'));

let errori = 0;
const ok = (nome, si, d = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${d ? '  ' + d : ''}`); if (!si) errori++; };

// i vertici del corpo di un aereo, nel riferimento del gioco (come grafica/mustang.js, inMetri: la matrice del nodo applicata)
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
export async function verticiCorpo(file) {
  const doc = await io.read(file);
  const nodi = []; doc.getRoot().listScenes()[0].traverse(n => { if (n.getMesh()) nodi.push(n); });
  const nodo = nodi[0], pos = nodo.getMesh().listPrimitives()[0].getAttribute('POSITION'), m = nodo.getWorldMatrix();
  const out = new Float32Array(pos.getCount() * 3), e = [0, 0, 0];
  for (let i = 0; i < pos.getCount(); i++) {
    pos.getElement(i, e);
    out[i * 3] = m[0] * e[0] + m[4] * e[1] + m[8] * e[2] + m[12];
    out[i * 3 + 1] = m[1] * e[0] + m[5] * e[1] + m[9] * e[2] + m[13];
    out[i * 3 + 2] = m[2] * e[0] + m[6] * e[1] + m[10] * e[2] + m[14];
  }
  return { posizioni: out, mesh: nodi.length };
}

// gli schermi di lato (CSS px) e il campo verticale: arena = fov di CHASE_ARENA, volo libero = quello della vista CHASE (60°)
// principali: lì i caccia non si devono muovere; piccoli: la HUD pesa di più e un caccia largo (P-38, TBF) può arretrare un poco
const SCHERMI = [['iPhone 844×390', 844, 390, 1], ['iPhone Pro Max 932×430', 932, 430, 1], ['iPad 1180×820', 1180, 820, 1], ['iPad Pro 1366×1024', 1366, 1024, 1], ['Mac 1440×900', 1440, 900, 1], ['Mac 1920×1080', 1920, 1080, 1],
  ['iPhone SE 667×375', 667, 375, 0], ['iPad 1024×768', 1024, 768, 0]];
const CAMPI = [['arena', I.CHASE_ARENA, I.CHASE_ARENA.fov], ['libero', I.CHASE_LIBERO, 60]];
const kPer = (punti, vicina, fov, W, H, vel, velRif, fermo = false) => {
  const mezzoCampo = Math.tan(fov * Math.PI / 360), aspetto = W / H, lontana0 = I.lontanaChase(vicina, vel, velRif, fermo);
  return { k: I.kDietro({ lontana0, su0: vicina.su, mira: vicina.mira, altezza: vicina.altezza, mezzoCampo, aspetto, larghezzaPx: W, altezzaPx: H, punti }), lontana0, mezzoCampo, aspetto };
};
const dopo = (punti, vicina, q) => I.inquadraDietro({ lontana: q.lontana0 * q.k, su: vicina.su * q.k, mira: vicina.mira, altezza: vicina.altezza, mezzoCampo: q.mezzoCampo, aspetto: q.aspetto, punti });

const tutti = [], fuori = [], saltati = [], tropppoLontani = [], toccati = [];
let provati = 0, mutati = 0;
const CACCIA_APERTURA_MAX = 16.5;   // m: i caccia e il TBF (apertura fino al P-38, 15,85 m); i bombardieri (B-25, G4M, C-47) sono oltre
for (const sc of AEREI_GIOCO) {
  const file = fileURLToPath(sc.modello.file);
  if (!fs.existsSync(file)) { ok(`${sc.id}: il modello c'è`, false, file); continue; }
  const { posizioni, mesh } = await verticiCorpo(file);
  const punti = I.profiloAereo(posizioni), R = regoleDi(sc.id);
  const apertura = Math.max(...Array.from({ length: posizioni.length / 3 }, (_, i) => posizioni[i * 3])) - Math.min(...Array.from({ length: posizioni.length / 3 }, (_, i) => posizioni[i * 3]));
  tutti.push(sc.id);
  if (mesh !== 1) ok(`${sc.id}: il corpo è una mesh sola (la camera lo legge come «Corpo»)`, false, `${mesh} mesh`);
  const velocita = [0, R.velFreno, R.velCrociera, R.velMax];
  for (const [nome, W, H, principale] of SCHERMI) for (const [campo, vicina, fov] of CAMPI) {
    let kPrec = null;
    for (const vel of [...velocita, 'fermo']) {
      const fermo = vel === 'fermo', v = fermo ? R.velCrociera : vel;   // `fermo`: l'aereo in volo ma tenuto fermo ai primi passi (scena.js, fermoFino): camera senza il ritardo della molla
      const q = kPer(punti, vicina, fov, W, H, v, REGOLE.velCrociera, fermo), d = dopo(punti, vicina, q);
      provati++;
      const tetto = { larg: I.larghezzaSicura(W, H) };
      if (!I.staDentro(d, tetto)) fuori.push(`${sc.id} ${nome} ${campo} v${fermo ? 'fermo' : vel.toFixed(0)}: larg ${d && d.larg.toFixed(2)}/${tetto.larg.toFixed(2)} alto ${d && d.alto.toFixed(2)}/${I.SICURO.alto} sopra ${d && d.sopra.toFixed(2)} sotto ${d && d.sotto.toFixed(2)}`);
      if (q.lontana0 * q.k > 50) tropppoLontani.push(`${sc.id} ${nome} ${campo} v${fermo ? 'fermo' : vel.toFixed(0)}: ${(q.lontana0 * q.k).toFixed(0)} m`);
      // senza la regola: quanti casi uscirebbero dal rettangolo (la mutazione: la prova deve poter fallire)
      if (!I.staDentro(I.inquadraDietro({ lontana: q.lontana0, su: vicina.su, mira: vicina.mira, altezza: vicina.altezza, mezzoCampo: q.mezzoCampo, aspetto: q.aspetto, punti }), tetto)) mutati++;
      // a velocità di crociera i caccia (apertura ≤ 16,5 m) restano dove stavano
      if (vel === R.velCrociera && apertura <= CACCIA_APERTURA_MAX && q.k > (principale ? 1 + 1e-9 : 1.35)) toccati.push(`${sc.id} ${nome} ${campo}: k ${q.k.toFixed(3)}`);
      // niente salti: k varia piano fra una velocità e la prossima
      if (!fermo && kPrec !== null && Math.abs(q.k - kPrec) > 0.6 * Math.max(1, kPrec)) saltati.push(`${sc.id} ${nome} ${campo} v${vel.toFixed(0)}: k ${kPrec.toFixed(2)} → ${q.k.toFixed(2)}`);
      kPrec = q.k;
    }
    // continuità fine: ogni m/s fra fermo e velocità massima, un passo di k non supera il 4%
    let kk = null;
    for (let v = 0; v <= R.velMax; v += 1) { const k = kPer(punti, vicina, fov, W, H, v, REGOLE.velCrociera).k; if (kk !== null && Math.abs(k - kk) > 0.04 * kk) saltati.push(`${sc.id} ${nome} ${campo} v${v}: k ${kk.toFixed(3)} → ${k.toFixed(3)}`); kk = k; }
  }
}
ok(`inquadratura: ${tutti.length} aerei del giocatore letti dai loro file (${tutti.join(' ')})`, tutti.length === AEREI_GIOCO.length && tutti.length >= 15);
ok(`ogni aereo sta nel rettangolo sicuro su ${SCHERMI.length} schermi di lato, in arena e nel volo libero, a velocità 0, di frenata, di crociera e massima e a partita ferma (${provati} casi)`, fuori.length === 0, fuori.slice(0, 4).join(' | '));
ok('i caccia restano dove stavano a velocità di crociera sugli schermi principali (la camera non si muove: k = 1); sui piccoli arretrano al più del 35%', toccati.length === 0, toccati.slice(0, 4).join(' | '));
ok('la camera non va oltre 50 m dall\'aereo', tropppoLontani.length === 0, tropppoLontani.slice(0, 3).join(' | '));
ok('niente salti di inquadratura al variare della velocità (k cambia al più del 4% per ogni m/s)', saltati.length === 0, saltati.slice(0, 3).join(' | '));
ok('la prova sa fallire: senza la regola B-25, G4M e C-47 uscirebbero dal rettangolo sicuro', mutati >= 20, `${mutati} casi su ${provati}`);

// Valori ASSOLUTI, scritti qui e non letti da SICURO: allentare il rettangolo (o la regola) per far passare le prove li fa fallire. Se si
// cambia il rettangolo apposta si cambia questa tabella nello stesso commit (e si guardano le foto su iPhone, iPad e Mac).
const S = I.SICURO;
ok('il rettangolo sicuro ha i numeri decisi il 18/12 (larghezza 1,1 altezze, HUD 190 px per lato, altezza 0,46, bordi 0,10 e 0,72)',
  S.largAltezze === 1.1 && S.largMax === 0.8 && S.telefono === 500 && S.lati === 190 && S.margine === 1.1 && S.largMin === 0.46 && S.alto === 0.46 && S.sopra === 0.1 && S.sotto === 0.72, JSON.stringify(S));
ok('larghezza sicura: 0,51 su iPhone 844×390, 0,76 su iPad 1180×820, 0,69 su Mac 1440×900', Math.abs(I.larghezzaSicura(844, 390) - 0.5) < 0.012 && Math.abs(I.larghezzaSicura(1180, 820) - 0.764) < 0.01 && Math.abs(I.larghezzaSicura(1440, 900) - 0.6875) < 0.01,
  [I.larghezzaSicura(844, 390), I.larghezzaSicura(1180, 820), I.larghezzaSicura(1440, 900)].map(x => x.toFixed(3)).join(' '));
const ISOLATI = { b25: null, g3m: null, c47: null };
for (const id of Object.keys(ISOLATI)) {
  const sc = AEREI_GIOCO.find(a => a.id === id); if (!sc) { ok(`${id}: c'è tra gli aerei del giocatore`, false); continue; }
  const punti = I.profiloAereo((await verticiCorpo(fileURLToPath(sc.modello.file))).posizioni), V = I.CHASE_ARENA, vc = regoleDi(id).velCrociera;
  const q = kPer(punti, V, V.fov, 844, 390, vc, REGOLE.velCrociera), d = dopo(punti, V, q);
  const senza = I.inquadraDietro({ lontana: q.lontana0, su: V.su, mira: V.mira, altezza: V.altezza, mezzoCampo: q.mezzoCampo, aspetto: q.aspetto, punti });
  ok(`${id} su iPhone 844×390 (arena, crociera): prima della regola riempiva lo schermo (largo > 0,6 o alto > 0,6), ora largo ≤ 0,51, alto ≤ 0,46 e bordo alto ≥ 0,10`,
    senza && (senza.larg > 0.6 || senza.alto > 0.6 || senza.sopra < 0) && d && d.larg <= 0.51 && d.alto <= 0.46 && d.sopra >= 0.10,
    `prima ${senza && senza.larg.toFixed(2)}×${senza && senza.alto.toFixed(2)}, ora ${d && d.larg.toFixed(2)}×${d && d.alto.toFixed(2)} sopra ${d && d.sopra.toFixed(2)} (k ${q.k.toFixed(2)})`);
}

// col telefono dritto la regola nuova non fa niente (vale CHASE_LARGO)
const p0 = I.profiloAereo(new Float32Array([-5, 0, -4, 5, 1, 4, 0, 2, 0]));
ok('col telefono dritto (aspetto < 1) kDietro vale 1: lì conta la regola dell\'apertura', I.kDietro({ lontana0: 3, su0: 3, mira: 30, altezza: 0.39, mezzoCampo: 0.6, aspetto: 0.46, larghezzaPx: 390, altezzaPx: 844, punti: p0 }) === 1);
ok('senza sagoma (aereo ancora in caricamento) kDietro vale 1', I.kDietro({ lontana0: 3, su0: 3, mira: 30, altezza: 0.39, mezzoCampo: 0.6, aspetto: 2, larghezzaPx: 844, altezzaPx: 390, punti: null }) === 1);

// scena.js usa la regola davvero: sagoma dal Corpo, kDietro nel calcolo di k, costanti della camera da inquadratura.js
const sc = fs.readFileSync(path.join(PAC, 'src/scena.js'), 'utf8');
ok('scena.js: la sagoma si prende dal Corpo dell\'aereo montato (profiloAereo)', /profiloAereo\(\s*\w+\.geometry\.attributes\.position\.array\s*\)/.test(sc) && /getObjectByName\('Corpo'\)/.test(sc));
ok('scena.js: k della camera da dietro include kDietro (aereo intero nello schermo)', /const k = Math\.max\(1,[^;]*kDietro\(\{[^}]*punti: profiloAereoOra/s.test(sc));
ok('scena.js: la camera da dietro sta a lontana0 × k e sopra di vicina.su × k, e guarda come sguardoDietro (la geometria che il controllo prova)',
  /const dietro = dietro0 \+ lontana0 \* \(k - 1\), su = vicina\.su \* k;/.test(sc) && /const lontana = lontana0 \* k;/.test(sc) && /const \{ bassa \} = sguardoDietro\(\{ lontana, su, mira: vicina\.mira, altezza: vicina\.altezza, mezzoCampo \}\)/.test(sc));
ok('scena.js: CHASE_ARENA, CHASE_LIBERO e la distanza vengono da inquadratura.js (una sola copia, la legge anche questo controllo)', /import \{[^}]*CHASE_ARENA[^}]*lontanaChase[^}]*\} from '\.\/inquadratura\.js'/.test(sc) && !/const CHASE_ARENA\s*=/.test(sc) && /lontana0 = lontanaChase\(/.test(sc));

console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);

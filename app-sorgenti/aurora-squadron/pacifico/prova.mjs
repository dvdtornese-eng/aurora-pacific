// Prova del determinismo della simulazione di Pacific 1942, senza browser: `node app-sorgenti/aurora-squadron/pacifico/prova.mjs`
// Gioca due volte lo stesso volo (comandi fissi) e controlla che l'impronta finale sia identica; controlla anche che
// dentro src/sim/ non ci siano le funzioni di Math che danno risultati diversi da un motore all'altro.
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { nuovaPartita, passo, improntaStato, TASTO, POTENZIAMENTI } from './src/sim/volo.js';

const cartella = join(import.meta.dirname, 'src', 'sim');
let errori = 0;
for (const f of readdirSync(cartella)) {
  const righe = readFileSync(join(cartella, f), 'utf8').split('\n');
  righe.forEach((r, i) => {
    const codice = r.replace(/\/\/.*$/, '');
    if (/Math\.(sin|cos|tan|atan2?|pow|exp|log|random|hypot|cbrt)\b|performance\.now|Date\.now/.test(codice)) { console.error(`${f}:${i + 1} vietato: ${r.trim()}`); errori++; }
  });
}

function vola() {
  const s = nuovaPartita(1);
  for (let i = 0; i < 9000; i++) {
    // comandi interi qualunque ma fissi: virate, cabrate, turbo e fuoco a tratti
    const sx = ((i * 37) % 201) - 100 > 60 ? 80 : (i % 700 < 200 ? -60 : 10);
    const sy = (i % 500 < 120) ? 70 : (i % 900 < 150 ? -50 : 0);
    // ogni 400 passi si preme il pulsante delle acrobazie (vale un passo solo)
    passo(s, { sx, sy, b: 8 | 16 | (i % 300 < 80 ? 2 : 0) | (i % 50 < 10 ? 1 : 0) | (i % 400 === 5 ? 32 : 0) });
    s.eventi.length = 0;
  }
  return { impronta: improntaStato(s), centrati: s.centrati, schianti: s.schianti, spari: s.spari, abbattuti: s.abbattuti, aTerra: s.distruttiTerra, contraerea: s.distruttaContraerea, abbattutoVolte: s.abbattutoVolte, manovre: s.manovre, ondata: s.ondata, zeriInAria: s.zeri.length, colpiNemici: s.colpiNemici.length };
}
const a = vola(), b = vola();
console.log('volo 1', a); console.log('volo 2', b);
if (a.impronta !== b.impronta) { console.error('le due partite NON coincidono'); errori++; }
// le rotte delle flottiglie devono stare in acqua profonda (almeno 15 m) per tutto il giro
import { FLOTTIGLIE, flottiglia, TIPI_NAVE, postoNave, RAGGIO_MINIMO } from './src/sim/navi.js';
import { SCENARI, TEATRI } from './src/sim/mondo.js';
import { quotaSuolo } from './src/sim/mondo.js';
{
  // in ogni scenario
  for (let seme = 1; seme <= SCENARI.length * TEATRI.length; seme++) {
  const m = nuovaPartita(seme).terreno;
  for (const i of FLOTTIGLIE.keys()) {
    if (FLOTTIGLIE[i].solo) continue;   // la squadra della SURVIVAL esiste solo nell'arena: la sua rotta è controllata più sotto (dogfight)
    const f = flottiglia(m, i);
    let peggio = -Infinity;
    // ogni nave al suo posto nella formazione, per un giro intero del centro sulla rotta (postoNave, come muoviNavi)
    for (const [tipo, avanti, destra] of f.navi) for (let k = 0; k < 360; k++) {
      const p = postoNave(f, avanti, destra, k / 360 * 2 * Math.PI);
      for (const e of [-0.5, 0, 0.5]) {
        const L = TIPI_NAVE[tipo].lungo * e;
        peggio = Math.max(peggio, quotaSuolo(m, p.x + p.fx * L, p.z + p.fz * L));
      }
    }
    if (peggio > -15) { console.error(`scenario ${seme}, flottiglia ${i}: la rotta passa su un fondale di ${peggio.toFixed(1)} m`); errori++; }
  }
  // e la partenza sul mare
  if (quotaSuolo(m, m.partenza.x, m.partenza.z) > -1) { console.error(`scenario ${seme}: la partenza non è sul mare`); errori++; }
  }
}
// (6/12, Davide: «alcune navi si muovono di lato») ogni nave va avanti di prua: tra due passi il moto vero e la prua
// fanno meno di 1°, nel volo libero, nel Dogfight e in una missione; e nessuna gira attorno a sé stessa nel centro
// della rotta (il lato interno resta a RAGGIO_MINIMO dal centro)
for (const f of FLOTTIGLIE) for (const g of [f, f.arena ? { ...f, ...f.arena } : null]) {
  if (!g) continue;
  for (const [, , destra] of g.navi) if (g.r - g.verso * destra < RAGGIO_MINIMO) { console.error(`flottiglia a (${g.cx}, ${g.cz}): una nave gira a ${g.r - g.verso * destra} m dal centro della rotta`); errori++; }
}
for (const [modo, opz] of [['esplora', {}], ['dogfight', {}], ['esplora', { missione: Object.keys(MISSIONE)[0] }]]) {
  const s = nuovaPartita(2, modo, opz);
  let peggio = 0, ferme = 0;
  for (let k = 0; k < 1800; k++) {
    passo(s, { sx: 0, sy: 0, b: 8 | 16 });
    if (k % 60) continue;
    for (const n of s.navi) {
      if (!n.vivo || n.kMuove) continue;   // (98) chi si stringe attorno alla portaerei va dove guarda, ma con la prua che segue piano
      const vx = n.x - n.ox, vz = n.z - n.oz, v = Math.hypot(vx, vz);
      if (v * 60 < 1) { ferme++; continue; }
      peggio = Math.max(peggio, Math.abs(Math.atan2(n.fx * vz - n.fz * vx, n.fx * vx + n.fz * vz)) * 180 / Math.PI);
    }
  }
  if (peggio > 1 || ferme) { console.error(`${modo}${opz.missione ? ' (missione)' : ''}: navi che scivolano di lato fino a ${peggio.toFixed(1)}°, ferme ${ferme}`); errori++; }
  else console.log(`${modo}${opz.missione ? ' (missione)' : ''}: le navi vanno di prua (scarto massimo ${peggio.toFixed(2)}°)`);
}

// livello facile: un giocatore che vola in tondo senza difendersi per 6 minuti non viene mai abbattuto
// e la salute non scende sotto il 40%; nel difficile la partita resta deterministica
function inTondo(b, passi) {
  const s = nuovaPartita(1);
  let minimo = 100; const fasi = new Set();
  for (let i = 0; i < passi; i++) { passo(s, { sx: 25, sy: (i % 600 < 60) ? 30 : 0, b }); s.eventi.length = 0; minimo = Math.min(minimo, s.salute); fasi.add(s.fase); }
  return { impronta: improntaStato(s), minimo, abbattuto: s.abbattutoVolte, fasi: [...fasi].join(','), schianti: s.schianti };
}
const facile = inTondo(8, 21600);
console.log('facile, in tondo 6 min', facile);
if (facile.abbattuto || facile.minimo < 40) { console.error('nel livello facile il giocatore viene abbattuto o scende sotto il 40%'); errori++; }
const d1 = inTondo(8 | 64, 7200), d2 = inTondo(8 | 64, 7200);
console.log('difficile, in tondo 2 min', d1);
if (d1.impronta !== d2.impronta) { console.error('difficile: le due partite NON coincidono'); errori++; }

if (a.manovre < 15) { console.error('le acrobazie non partono quando si preme il pulsante'); errori++; }

// (2/12) gli Zero virano da aerei veri: le ali girano al massimo di 1,5 rad/s (2,2 vicino al suolo), niente piroette
// (Davide: «il nemico non deve fare quelle piroette rapide che sono irreali»)
{
  const s = nuovaPartita(3, 'dogfight'), ultimo = new Map();
  let peggio = 0;
  const avv = x => x - 2 * Math.PI * Math.floor((x + Math.PI) / (2 * Math.PI));
  for (let i = 0; i < 14400; i++) {
    passo(s, { sx: 25, sy: 0, b: 8 | 64 }); s.eventi.length = 0; s.lampi.length = 0;
    for (const z of s.zeri) {
      if (!z.vivo) { ultimo.delete(z.id); continue; }
      const b = z.bancata * 1.25;
      if (ultimo.has(z.id)) peggio = Math.max(peggio, Math.abs(avv(b - ultimo.get(z.id))) * 60);
      ultimo.set(z.id, b);
    }
  }
  console.log('Zero, rollio più rapido (rad/s)', +peggio.toFixed(2));
  if (peggio > 2.2 + 1e-6) { console.error(`gli Zero girano le ali a ${peggio.toFixed(2)} rad/s: piroette`); errori++; }
}

// (2/12) i mitraglieri dei G3M sparano a chi si mette loro in coda (Davide: «hanno le mitragliatrici per farlo quindi lo
// devono fare»); nel facile comunque non si scende sotto il 40%
for (const b of [8, 8 | 64]) {
  const s = nuovaPartita(1);
  for (let i = 0; i < 4000; i++) { passo(s, { sx: 0, sy: 0, b }); s.eventi.length = 0; s.lampi.length = 0; }
  const g = s.stormo.find(x => x.incursione && x.ruolo === 1 && x.vivo);
  let colpi = 0, minimo = 100;
  for (let k = 0; g && k < 900; k++) {
    s.zeri.length = 0;   // solo i bombardieri: i colpi nuovi sono dei loro mitraglieri
    s.pos[0] = g.x - g.fx * 250; s.pos[1] = g.y - g.fy * 250 + 20; s.pos[2] = g.z - g.fz * 250;
    s.dir[0] = g.fx; s.dir[1] = g.fy; s.dir[2] = g.fz; s.vel = g.vel;
    const prima = s.colpiNemici.length;
    passo(s, { sx: 0, sy: 0, b }); s.eventi.length = 0; s.lampi.length = 0;
    if (s.colpiNemici.length > prima) colpi++;
    minimo = Math.min(minimo, s.salute);
  }
  console.log(`mitraglieri dei G3M, ${b & 64 ? 'difficile' : 'facile'}`, { colpi, minimo });
  if (!g || colpi < 20) { console.error('i mitraglieri dei bombardieri non sparano al giocatore che li segue'); errori++; }
  if (!(b & 64) && minimo < 40) { console.error('facile: i mitraglieri portano la salute sotto il 40%'); errori++; }
}
// potenziamenti delle armi: con 12 e 24 abbattuti i colpi nuovi sono più forti, poi più fitti
{
  const p = nuovaPartita(1), cmd = { sx: 0, sy: 0, b: TASTO.FUOCO };
  passo(p, cmd);
  const primo = p.colpi[p.colpi.length - 1];
  p.abbattuti = 12; for (let i = 0; i < 6; i++) passo(p, cmd);
  const secondo = p.colpi[p.colpi.length - 1];
  p.abbattutiBattaglia = 12; for (let i = 0; i < 6; i++) passo(p, cmd);
  if (p.armi !== 2 || primo.danno !== POTENZIAMENTI[0].danno || secondo.danno !== POTENZIAMENTI[1].danno) {
    console.error('i potenziamenti delle armi non scattano col punteggio', p.armi, primo.danno, secondo.danno); errori++;
  }
}

// ---- volo libero (Davide, 24/11): solo i comandi cambiano la direzione ----
{
  const { assiVolo } = await import('./src/sim/volo.js');
  const F = s => { const a = assiVolo(s).F; return [a[0], a[1], a[2]]; };
  const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
  const ang = (a, b) => Math.acos(Math.max(-1, Math.min(1, dot(a, b))));
  for (const b of [8 | 16, 8 | 16 | 64, 8 | 16 | 128, 16]) {   // facile, difficile, mouse, senza facile
    // 1) stick fermo per 20 s, anche con uno Zero proprio davanti al mirino: la direzione non cambia
    const s = nuovaPartita(1);
    for (let i = 0; i < 40; i++) passo(s, { sx: 0, sy: 0, b });
    const f0 = F(s);
    let peggio = 0;
    for (let i = 0; i < 1200; i++) {
      const z = s.zeri.find(z => z.vivo);
      if (z && i % 30 === 0) { z.x = s.pos[0] + f0[0] * 400 + 25; z.y = s.pos[1] + f0[1] * 400 + 15; z.z = s.pos[2] + f0[2] * 400; }
      passo(s, { sx: 0, sy: 0, b }); s.eventi.length = 0;
      if (s.passo > s.fermoFino) peggio = Math.max(peggio, ang(f0, F(s)));
    }
    if (peggio > 1e-6) { console.error(`volo (b=${b}): con lo stick fermo la direzione è cambiata di ${(peggio * 180 / Math.PI).toFixed(3)}°`); errori++; }
    // 2) stick tutto a destra per 30 s: l'aereo gira sempre, senza fermarsi (più di 5 giri, e alla fine gira come all'inizio)
    const v = nuovaPartita(1); v.pos[1] = 1200;
    let giro = 0, prima = F(v), inizio = 0, fine = 0;
    for (let i = 0; i < 1800; i++) {
      passo(v, { sx: 100, sy: 0, b }); v.eventi.length = 0;
      const f = F(v), d = ang(prima, f); giro += d; prima = f;
      if (i > 60 && i < 120) inizio += d; if (i >= 1740) fine += d;
    }
    if (giro < 5 * 2 * Math.PI || fine < inizio * 0.95) { console.error(`volo (b=${b}): la virata si ferma (${(giro / 2 / Math.PI).toFixed(2)} giri, ritmo ${inizio.toFixed(3)} → ${fine.toFixed(3)})`); errori++; }
    // 3) stick tutto su: giro della morte completo, passando per la verticale e a testa in giù, e si torna sulla rotta
    const l = nuovaPartita(1); l.pos[1] = 1200;
    for (let i = 0; i < 40; i++) passo(l, { sx: 0, sy: 0, b });
    const g0 = F(l); let su = -1, sotto = 1, tot = 0, pr = g0, k = 0;
    while (tot < 2 * Math.PI && k < 900) { passo(l, { sx: 0, sy: 100, b }); l.eventi.length = 0; const f = F(l); tot += ang(pr, f); pr = f; su = Math.max(su, f[1]); sotto = Math.min(sotto, assiVolo(l).U[1]); k++; }
    if (tot < 2 * Math.PI || su < 0.99 || sotto > -0.99 || ang(g0, F(l)) > 0.05) { console.error(`volo (b=${b}): il giro della morte non si chiude (${(tot * 180 / Math.PI).toFixed(0)}°, muso su ${su.toFixed(2)}, sopra ${sotto.toFixed(2)})`); errori++; }
    // 4) in verticale anche destra/sinistra gira ancora (prima la virata si spegneva)
    let vert = 0; pr = F(l);
    for (let i = 0; i < 60 && F(l)[1] < 0.97; i++) passo(l, { sx: 0, sy: 100, b });
    pr = F(l);
    for (let i = 0; i < 60; i++) { passo(l, { sx: 100, sy: 0, b }); const f = F(l); vert += ang(pr, f); pr = f; }
    if (vert < 0.8) { console.error(`volo (b=${b}): in verticale la virata non risponde (${vert.toFixed(2)} rad in 1 s)`); errori++; }
  }
}

// ---- Dogfight (2/12, Davide): arena chiusa sopra la laguna, pochi Zero, niente bombardieri né contraerea ----
{
  const { ARENA } = await import('./src/sim/mondo.js');
  const fuori = s => Math.hypot(s.pos[0] - ARENA.cx, s.pos[2] - ARENA.cz) - ARENA.raggio;
  // 1) deterministico, e tutto quello che non è il duello è spento
  function duello(seme, b, passi, comando) {
    const s = nuovaPartita(seme, 'dogfight');
    let piuFuori = -Infinity, zeroFuori = -Infinity, vicino = Infinity, primoVicino = -1, minimo = 100, flak = 0;
    for (let i = 0; i < passi; i++) {
      passo(s, comando ? comando(i, s) : { sx: 0, sy: 0, b }); s.eventi.length = 0; s.lampi.length = 0;
      piuFuori = Math.max(piuFuori, fuori(s));
      minimo = Math.min(minimo, s.salute);
      for (const c of s.colpiNemici) if (c.tipo === 1) flak++;
      if (s.granate.length) flak++;
      for (const z of s.zeri) {
        if (!z.vivo) continue;
        zeroFuori = Math.max(zeroFuori, Math.hypot(z.x - ARENA.cx, z.z - ARENA.cz) - ARENA.raggio);
        const d = Math.hypot(z.x - s.pos[0], z.y - s.pos[1], z.z - s.pos[2]);
        if (d < vicino) vicino = d;
        if (d < 1000 && primoVicino < 0) primoVicino = i;
      }
    }
    return { s, impronta: improntaStato(s), piuFuori, zeroFuori, vicino, primoVicino, minimo, flak };
  }
  for (let seme = 1; seme <= SCENARI.length * TEATRI.length; seme++) {
    const a1 = duello(seme, 8 | 16, 3600), a2 = duello(seme, 8 | 16, 3600);
    const s = a1.s;
    if (a1.impronta !== a2.impronta) { console.error(`dogfight ${seme}: le due partite NON coincidono`); errori++; }
    if (s.stormo.some(a => !a.sorvolo && !a.gregario) || s.incursioni || s.contrattacchi) { console.error(`dogfight ${seme}: ci sono la battaglia di sfondo o i bombardieri`); errori++; }
    if (a1.flak) { console.error(`dogfight ${seme}: la contraerea spara (${a1.flak})`); errori++; }
    if (s.terraTotale !== 0 || s.zeriTotali > 12) { console.error(`dogfight ${seme}: bersagli sbagliati (terra ${s.terraTotale}, Zero ${s.zeriTotali})`); errori++; }
    // 2) lo stick fermo porta l'aereo fuori dall'arena: il rientro lo riporta dentro prima del muro
    if (a1.piuFuori > ARENA.rientro + 50 || a1.piuFuori < 0) { console.error(`dogfight ${seme}: a stick fermo l'aereo esce di ${a1.piuFuori.toFixed(0)} m (rientro a ${ARENA.rientro})`); errori++; }
    if (fuori(s) > 0) { console.error(`dogfight ${seme}: dopo un minuto l'aereo è ancora fuori di ${fuori(s).toFixed(0)} m`); errori++; }
    // 3) gli Zero arrivano presto (entro 20 s sono a meno di un km) e restano nell'arena
    if (a1.primoVicino < 0 || a1.primoVicino > 1200) { console.error(`dogfight ${seme}: gli Zero non arrivano (primo sotto il km al passo ${a1.primoVicino}, minimo ${a1.vicino.toFixed(0)} m)`); errori++; }
    if (a1.zeroFuori > ARENA.muro) { console.error(`dogfight ${seme}: uno Zero esce dall'arena di ${a1.zeroFuori.toFixed(0)} m`); errori++; }
    if (seme === 1) console.log('dogfight, stick fermo 1 min', { impronta: a1.impronta, piuFuori: Math.round(a1.piuFuori), zeroFuori: Math.round(a1.zeroFuori), primoVicino: a1.primoVicino, zeri: s.zeriTotali });
  }
  // 3b) (3/12) la pattuglia americana nel dogfight gira dentro l'arena, nella laguna: per un giro intero ogni nave (prua,
  // centro e poppa) resta lontana dal bordo e mai sopra un'isola o la sua piattaforma di sabbia (le teste di corallo
  // della laguna arrivano a −1,8 m: oltre è spiaggia). E in partita le navi ci sono davvero
  for (let seme = 1; seme <= 8; seme++) {
    const m = nuovaPartita(seme).terreno;
    for (const i of FLOTTIGLIE.keys()) {
      const f = flottiglia(m, i, true);
      if (!FLOTTIGLIE[i].arena) continue;
      let peggio = -Infinity, lontano = 0;
      for (const [tipo, avanti, destra] of f.navi) for (let k = 0; k < 360; k++) {
        const p = postoNave(f, avanti, destra, k / 360 * 2 * Math.PI);
        for (const e of [-0.5, 0, 0.5]) {
          const L = TIPI_NAVE[tipo].lungo * e;
          peggio = Math.max(peggio, quotaSuolo(m, p.x + p.fx * L, p.z + p.fz * L));
          lontano = Math.max(lontano, Math.hypot(p.x + p.fx * L - ARENA.cx, p.z + p.fz * L - ARENA.cz));
        }
      }
      if (peggio > -1.7) { console.error(`dogfight, scenario ${seme}: la pattuglia ${i} passa su un fondale di ${peggio.toFixed(1)} m`); errori++; }
      if (lontano > ARENA.raggio - 300) { console.error(`dogfight: la pattuglia ${i} arriva a ${lontano.toFixed(0)} m dal centro dell'arena`); errori++; }
    }
  }
  {
    const s = nuovaPartita(3, 'dogfight');
    for (let k = 0; k < 600; k++) passo(s, { sx: 0, sy: 0, b: 8 | 16 });
    const amiche = s.navi.filter(n => FLOTTIGLIE[n.flottiglia].arena);
    const dentro = amiche.filter(n => Math.hypot(n.x - ARENA.cx, n.z - ARENA.cz) < ARENA.raggio).length;
    if (!amiche.length || dentro !== amiche.length) { console.error(`dogfight: navi amiche nell'arena ${dentro} su ${amiche.length}`); errori++; }
    const libero = nuovaPartita(3).navi.filter(n => FLOTTIGLIE[n.flottiglia].arena);
    if (libero.some(n => Math.hypot(n.x - ARENA.cx, n.z - ARENA.cz) < ARENA.raggio + ARENA.muro)) { console.error('volo libero: la pattuglia non è più al suo posto'); errori++; }
    console.log('dogfight, navi amiche', amiche.map(n => `${Math.round(Math.hypot(n.x - ARENA.cx, n.z - ARENA.cz))} m dal centro`).join(', '));
  }
  // 4) anche tenendo lo stick dritto verso fuori a testa in giù il rientro funziona (mezzo giro, poi dritti)
  {
    const t = duello(2, 8 | 16, 3600, i => (i < 40 ? { sx: 0, sy: 100, b: 8 | 16 } : { sx: 0, sy: 0, b: 8 | 16 }));
    if (t.piuFuori > ARENA.muro + 1) { console.error(`dogfight: dopo il mezzo giro l'aereo passa il muro (${t.piuFuori.toFixed(0)} m)`); errori++; }
  }
  // 5) facile: 6 minuti in tondo senza difendersi, mai abbattuti e mai sotto il 40%
  {
    const t = duello(1, 8, 21600, i => ({ sx: 25, sy: (i % 600 < 60) ? 30 : 0, b: 8 }));
    console.log('dogfight facile, in tondo 6 min', { minimo: t.minimo, abbattuto: t.s.abbattutoVolte, ondata: t.s.ondata, schianti: t.s.schianti });
    if (t.s.abbattutoVolte || t.minimo < 40) { console.error('dogfight facile: il giocatore viene abbattuto o scende sotto il 40%'); errori++; }
  }
  // 6) difficile: chi viene abbattuto riparte dentro l'arena
  {
    const t = duello(3, 8 | 64, 14400, i => ({ sx: 25, sy: 0, b: 8 | 64 }));
    const s = t.s;
    if (s.abbattutoVolte && fuori(s) > ARENA.rientro) { console.error('dogfight difficile: dopo l\'abbattimento si riparte fuori dall\'arena'); errori++; }
    console.log('dogfight difficile, in tondo 4 min', { minimo: t.minimo, abbattuto: s.abbattutoVolte, ondata: s.ondata });
  }
  // 7) la missione finisce quando sono giù tutti gli Zero delle ondate (niente bersagli a terra da cercare)
  {
    const s = nuovaPartita(1, 'dogfight');
    let k = 0;
    for (; k < 30000 && s.finitoAl < 0; k++) {
      // un pilota che non sbaglia: ogni Zero in aria viene colpito dal primo colpo che passa (prova del contatore)
      for (const z of s.zeri) if (z.vivo && s.passo % 30 === 0) { z.scudo = 0; z.salute = 1; }
      const z = s.zeri.find(z => z.vivo);
      if (z) { s.colpi.push({ x: z.x - 10, y: z.y, z: z.z, vx: 870, vy: 0, vz: 0, fine: s.passo + 5, danno: 10 }); }
      passo(s, { sx: 10, sy: 0, b: 8 }); s.eventi.length = 0;
    }
    if (s.finitoAl < 0 || s.abbattuti !== s.zeriTotali) { console.error(`dogfight: la missione non finisce (${s.abbattuti} di ${s.zeriTotali} Zero dopo ${k} passi)`); errori++; }
    else console.log('dogfight: fine missione', { passi: k, abbattuti: s.abbattuti, ondate: s.ondata });
  }
}

// (6/12) le missioni della campagna (missioni.js): ognuna, giocata due volte con gli stessi comandi, dà la stessa
// impronta; senza nessuno che spari quelle coi bombardieri e le scorte devono fallire da sole, e con un "cecchino" che
// abbatte un nemico ogni secondo e mezzo devono riuscire (vuol dire che gli obiettivi si possono fare e finiscono)
import { MISSIONI, MISSIONE, stelleMissione } from './src/sim/missioni.js';
{
  const gioca = (id, cecchino, aereo = 'p51') => {
    const s = nuovaPartita(2, 'dogfight', { missione: id, aereo });
    for (let i = 0; i < 16000 && s.finitoAl < 0; i++) {
      passo(s, { sx: 30, sy: 5, b: 8 | (i % 60 < 12 ? 1 : 0) });
      s.eventi.length = 0; s.lampi.length = 0;
      if (cecchino && s.passo % 90 === 0) {
        const t = s.zeri.find(z => z.vivo) || s.stormo.find(a => a.vivo && a.squadra === 0 && (a.ruolo === 1 || !a.incursione));
        if (t) s.colpi.push({ x: t.x, y: t.y, z: t.z, vx: 0.01, vy: 0, vz: 0, fine: s.passo + 3, danno: 1e6 });
      }
    }
    return { esito: s.esito, secondi: Math.round(s.passo / 60), stelle: s.esito ? stelleMissione(s).join('') : '-', impronta: improntaStato(s) };
  };
  // le missioni d'attacco (D1) hanno bisogno di bombe e razzi: le prova strumenti/prova-armi.mjs
  for (const m of MISSIONI.filter(m => !m.attacco)) {
    const a = gioca(m.id, true), b = gioca(m.id, true), solo = gioca(m.id, false);
    if (a.impronta !== b.impronta) { console.error(`missione ${m.id}: le due partite NON coincidono`); errori++; }
    if (a.esito !== 1) { console.error(`missione ${m.id}: col cecchino non riesce`, a); errori++; }
    const daSola = m.obiettivi.some(o => o.tipo !== 'zeri' && o.tipo !== 'flotta');   // (42) difendere la flotta: senza giocatore la nave può anche cavarsela
    if (daSola && solo.esito !== -1) { console.error(`missione ${m.id}: senza giocatore non fallisce`, solo); errori++; }
    console.log(`missione ${m.id}: cecchino ${a.secondi} s ${a.stelle}, da sola ${solo.esito === -1 ? 'fallita a ' + solo.secondi + ' s' : 'aperta'}`);
  }
  // (6/12 pom.) ogni missione nella sua zona: si parte dentro la sua arena, centri tutti diversi, il Dogfight resta
  // nella laguna; ogni incursione punta un obiettivo dentro l'arena della missione
  {
    const centri = new Set();
    for (const m of MISSIONI) for (const seme of [1, 2, 3, 4, 5]) {
      const s = nuovaPartita(seme, 'dogfight', { missione: m.id }), A = s.arena;
      if (A.cx !== m.zona.cx || A.cz !== m.zona.cz) { console.error(`missione ${m.id}: arena fuori zona`); errori++; }
      const d = Math.hypot(s.pos[0] - A.cx, s.pos[2] - A.cz);
      if (d > A.raggio || s.pos[1] !== A.quota) { console.error(`missione ${m.id}: partenza fuori arena`, d, s.pos[1]); errori++; }
      centri.add(`${A.cx},${A.cz}`);
    }
    // (regole 42) le missioni di difesa della flotta stanno tutte nella laguna, accanto alla portaerei amica: zona uguale voluta
    const aria = MISSIONI.filter(m => !m.attacco && !m.eventi.some(e => e.tipo === 'flotta'));
    const distinte = new Set(aria.map(m => `${m.zona.cx},${m.zona.cz}`)).size;
    if (distinte !== aria.length) { console.error('missioni: due zone uguali'); errori++; }
    const libero = nuovaPartita(2, 'dogfight');
    if (libero.arena.cx !== -2000 || libero.arena.cz !== -700) { console.error('dogfight: arena spostata'); errori++; }
    console.log(`missioni: ${centri.size} zone diverse, partenze dentro la loro arena`);
  }
  // gli altri aerei: stesse regole, numeri diversi
  for (const aereo of ['f4u', 'p38', 'p47']) if (gioca('scramble', true, aereo).esito !== 1) { console.error(`aereo ${aereo}: la missione non riesce`); errori++; }
}

if (errori) process.exit(1);
console.log('ok: simulazione deterministica');

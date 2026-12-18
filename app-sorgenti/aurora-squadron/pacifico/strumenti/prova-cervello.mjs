// Il cervello degli aerei del computer (18/12, regole 121): sim/cervello.js. Davide: «gli avversari giocano coi carrelli
// abbassati: devi prevedere un cervello che capisca da solo queste cose». Solo la simulazione, niente browser (qualche secondo).
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-cervello.mjs
// Controlla:
//   1  le decisioni pure (carrello, flap, manetta) e che i numeri del cervello siano quelli della pista del giocatore
//   2  le piste: ogni verso usato ha la finale e la salita libere dal terreno (un colle sulla linea di discesa → si usa l'altro verso);
//      il decollo da ogni pista di ogni scenario: stacca prima della fine, sale, alza il carrello, non tocca il terreno
//   3  l'atterraggio di un aereo danneggiato da ogni parte e a quote diverse: arriva sempre, si ferma dentro la pista
//   4  nelle battaglie (libera, dogfight, una missione) nessun aereo del computer vola col carrello giù, né sta a terra fuori pista
//   5  determinismo (due partite uguali → stesso stato) e un posto per ogni modello in volo (grafica/carrelli.js)
import fs from 'node:fs';
import crypto from 'node:crypto';
import { nuovaPartita, passo } from '../src/sim/volo.js';
import { passoBattaglia, nuovoAereo, MODELLI_BATTAGLIA } from '../src/sim/battaglia.js';
import { CERVELLO, INTENTO, NOMI_INTENTO, carrelloVoluto, flapVoluti, manettaVoluta, carrelloDi, intentoZero, sogliaFuga, pisteDi, decolla, margineFinale, margineSalita } from '../src/sim/cervello.js';
import { PISTA } from '../src/sim/pista.js';
import { quotaSuolo, SCENARI, TEATRI } from '../src/sim/mondo.js';
import { CARRELLI } from '../src/grafica/carrelli.js';

const GIAPPONE = 0, USA = 1, C = CERVELLO, I = INTENTO;
let errori = 0;
const ok = (nome, si, d) => { if (!si) { console.error(`NO  ${nome}${d ? '  ' + d : ''}`); errori++; } else if (process.env.VERBOSE) console.log(`ok  ${nome}${d ? '  ' + d : ''}`); };
const SEMI = SCENARI.length * TEATRI.length;   // un seme per ogni scenario di ogni teatro

// ---------------------------------------------------------------- 1. le decisioni pure
ok('1 il cervello usa le quote della pista del giocatore', C.carrelloGiu === PISTA.quotaEsce && C.carrelloSu === PISTA.quotaRientra && C.avvicinamento === PISTA.avvicinamento, `${C.carrelloGiu}/${PISTA.quotaEsce} ${C.carrelloSu}/${PISTA.quotaRientra}`);
for (const [intento, nomeI] of [[I.CROCIERA, 'crociera'], [I.ATTACCO, 'attacco'], [I.DIFESA, 'difesa'], [I.FUGA, 'fuga'], [I.RIENTRO, 'rientro']]) {
  ok(`1 ${nomeI}: carrello su a ogni quota e velocità`, [0, 5, 60, 150, 600, 3000].every(agl => [40, 70, 120, 260].every(v => carrelloVoluto(intento, 0, agl, v, 50, 0) === 0 && carrelloVoluto(intento, 0, agl, v, 50, 1) === 0)));
}
ok('1 a terra il carrello è giù', [I.CROCIERA, I.DECOLLO, I.ATTERRAGGIO].every(i => carrelloVoluto(i, 1, 0, 30, 0, 0) === 1));
ok('1 finale: giù sotto la quota del giocatore e vicino alla pista', carrelloVoluto(I.ATTERRAGGIO, 0, C.carrelloGiu - 5, 66, 1200, 0) === 1);
ok('1 finale: ancora su se è alto', carrelloVoluto(I.ATTERRAGGIO, 0, C.carrelloGiu + 300, 66, 1200, 0) === 0);
ok('1 finale: ancora su se è lontano dalla pista', carrelloVoluto(I.ATTERRAGGIO, 0, 40, 66, C.avvicinamento + 3000, 0) === 0);
ok('1 finale: su se va troppo forte (le ruote non reggono)', carrelloVoluto(I.ATTERRAGGIO, 0, 40, C.velGiuMax + 25, 800, 0) === 0);
ok('1 finale: l\'isteresi non fa ballare il carrello', carrelloVoluto(I.ATTERRAGGIO, 0, C.carrelloGiu + 4, 66, 1200, 1) === 1 && carrelloVoluto(I.ATTERRAGGIO, 0, C.carrelloGiu + 4, 66, 1200, 0) === 0);
ok('1 decollo: giù finché è basso o lento, su dopo', carrelloVoluto(I.DECOLLO, 0, 20, 70, 0, 0) === 1 && carrelloVoluto(I.DECOLLO, 0, C.carrelloSu + 90, 90, 0, 1) === 0 && carrelloVoluto(I.DECOLLO, 0, 300, C.velSu - 5, 0, 0) === 1);
ok('1 flap: mai col carrello su, più in finale che in avvicinamento', flapVoluti(I.CROCIERA, 0, 20) === 0 && flapVoluti(I.ATTERRAGGIO, 1, 30) > flapVoluti(I.ATTERRAGGIO, 1, 500) && flapVoluti(I.ATTERRAGGIO, 1, 500) > 0);
ok('1 manetta: piena al decollo, minima in rullaggio, mai oltre 0..1', manettaVoluta(1, 0, 0, 60) === 1 && manettaVoluta(1, 1, 20, 0) < 0.1 && [0, 40, 80, 150].every(v => { const m = manettaVoluta(0, 0, v, 70); return m >= 0.2 && m <= 1; }));
ok('1 chi è coraggioso fugge più tardi', sogliaFuga(1) < sogliaFuga(0.4));
ok('1 uno Zero (nemici.js) o un gregario: sempre carrello su', carrelloDi({}) === 0 && carrelloDi({ cv: { car: 0 } }) === 0 && intentoZero(0) !== I.ATTERRAGGIO && intentoZero(1) === I.ATTACCO && intentoZero(2) === I.DIFESA && intentoZero(3) === I.FUGA);

// ---------------------------------------------------------------- scenari a mano
function pulita(seme) {
  const s = nuovaPartita(seme, 'esplora');
  s.zeri = []; s.stormo = []; s.rinforzi = []; s.prossimaIncursione = s.prossimoContrattacco = s.prossimoSorvolo = 1e9;
  return s;
}
// dove sta l'aereo rispetto alla pista (t lungo la pista dalla soglia, e laterale)
const sulla = (g, a) => ({ t: (a.x - g.tx) * g.ux + (a.z - g.tz) * g.uz, e: -(a.x - g.tx) * g.uz + (a.z - g.tz) * g.ux });
// le regole del carrello valgono in ogni passo: giù solo basso e lento
function carrelloGiusto(a) {
  const cv = a.cv;
  if (cv.terra) return true;
  return cv.car < 0.5 || (cv.agl <= C.carrelloGiu + C.isteresi + 6 && a.vel <= C.velGiuMax + C.isteresi + 8);
}

// ---------------------------------------------------------------- 2. le piste e il decollo da ognuna
{
  let senzaPistaGiappone = 0;
  for (let seme = 1; seme <= SEMI; seme++) {
    const s = pulita(seme), P = pisteDi(s);
    // ogni verso usato ha la linea di discesa (3,5°, da 4,5 km) e la salita sopra il terreno: gli aerei del computer non attraversano le colline
    for (const i of [...P.amiche, ...P.nemiche]) ok(`2 seme ${seme} pista ${i}: finale libera dal terreno`, P.geo[i].mFin >= 0 && margineFinale(s.terreno, P.geo[i]) >= 0, `margine ${P.geo[i].mFin.toFixed(0)} m`);
    for (const i of [...P.partenzeAmiche, ...P.partenzeNemiche]) ok(`2 seme ${seme} pista ${i}: salita libera dal terreno`, P.dec[i].mSal >= 0 && margineSalita(s.terreno, P.dec[i]) >= 0, `margine ${P.dec[i].mSal.toFixed(0)} m`);
    ok(`2 seme ${seme}: Midway ha almeno due piste per atterrare e decollare`, P.amiche.length >= 2 && P.partenzeAmiche.length >= 2);
    ok(`2 seme ${seme}: la base nemica ha una pista per decollare`, P.partenzeNemiche.length >= 1);
    if (!P.nemiche.length) senzaPistaGiappone++;
  }
  ok('2 pochi scenari senza pista d\'atterraggio per i giapponesi (il terreno la chiude: nascono in volo e non atterrano, come prima)', senzaPistaGiappone <= 2, String(senzaPistaGiappone));

  let n = 0, peggioStacco = 0;
  for (let seme = 1; seme <= SEMI; seme++) for (const squadra of [GIAPPONE, USA]) {
    const s = pulita(seme), P = pisteDi(s), piste = squadra === GIAPPONE ? P.partenzeNemiche : P.partenzeAmiche;
    const aerei = piste.map(() => { const a = nuovoAereo(s, squadra, squadra === GIAPPONE ? 0 : 3, 0, 0, 0, 0, 1, 0); a.salute = a.saluteMax = 1e6; s.stormo.push(a); return a; });
    const messo = aerei.map(a => decolla(s, a, s.stormo.filter(b => b !== a)));
    ok(`2 seme ${seme} squadra ${squadra}: un posto per ogni pista (${piste.length})`, messo.every(Boolean), String(messo));
    const pi = aerei.map(a => a.cv.pista);   // la pista di ognuno (poi, in aria, il cervello la lascia andare)
    const prima = aerei.map(() => ({ staccato: false, t: 0 }));
    let storto = null;
    for (let k = 0; k < 60 * 70 && !storto; k++) {
      s.passo++; passoBattaglia(s);
      aerei.forEach((a, j) => {
        const cv = a.cv, g = P.dec[pi[j]], r = sulla(g, a);
        if (!carrelloGiusto(a)) storto = storto || `seme ${seme} aereo ${j}: carrello ${cv.car.toFixed(2)} a ${cv.agl.toFixed(0)} m, ${a.vel.toFixed(0)} m/s`;
        if (!a.vivo || a.via) { storto = storto || `seme ${seme} aereo ${j}: ${a.vivo ? 'sparito' : 'morto'} a ${(k / 60).toFixed(0)} s`; return; }
        if (cv.terra) { if (Math.abs(r.e) > g.largo / 2 + 6 || r.t > g.L + 30) storto = storto || `seme ${seme} aereo ${j}: a terra fuori pista (t ${r.t.toFixed(0)}, e ${r.e.toFixed(0)}, L ${g.L.toFixed(0)})`; }
        else {
          if (!prima[j].staccato) { prima[j].staccato = true; prima[j].t = r.t; }
          if (a.y < quotaSuolo(s.terreno, a.x, a.z) + 1) storto = storto || `seme ${seme} aereo ${j}: tocca il terreno a ${(k / 60).toFixed(0)} s`;
        }
      });
    }
    ok(`2 seme ${seme} squadra ${squadra}: decolla`, !storto, storto || '');
    aerei.forEach((a, j) => {
      const g = P.dec[pi[j]];
      ok(`2 seme ${seme} squadra ${squadra} pista ${pi[j]}: stacca prima della fine (t ${prima[j].t.toFixed(0)} di ${g.L.toFixed(0)})`, prima[j].staccato && prima[j].t < g.L - 20);
      ok(`2 seme ${seme} squadra ${squadra} pista ${pi[j]}: in aria col carrello su`, a.cv.car === 0 && a.cv.agl > C.quotaSalita - 60, `car ${a.cv.car} agl ${a.cv.agl.toFixed(0)}`);
      peggioStacco = Math.max(peggioStacco, prima[j].t / g.L); n++;
    });
  }
  ok('2 decolli provati', n >= SEMI * 2, String(n));
  if (process.env.VERBOSE) console.log(`   decolli: ${n}, stacco al massimo a ${(peggioStacco * 100).toFixed(0)}% della pista`);
}

// ---------------------------------------------------------------- 3. l'atterraggio di un aereo danneggiato
// un aereo con poca salute che arriva da ogni parte e a quote diverse: deve vedersi in fuga, rientro e atterraggio, fermarsi sulla pista
function atterra(seme, squadra, m, ruolo, dx, dz, quota, rumore) {
  const s = pulita(seme), P = pisteDi(s), g = P.geo[(squadra === GIAPPONE ? P.nemiche : P.amiche)[0]];
  if (!g) return null;   // quella squadra non ha una pista d'atterraggio in questo scenario
  const a = nuovoAereo(s, squadra, m, ruolo, g.tx - g.ux * 3500 + dx, quota, g.tz - g.uz * 3500 + dz, rumore[0], rumore[1]);
  a.salute = 3; a.vel = 80; s.stormo.push(a);
  const visti = new Set(); let carMax = 0, storto = null, esito = 'no', usata = -1;
  for (let k = 0; k < 60 * 700; k++) {
    s.passo++; passoBattaglia(s); if (k === 1) a.salute = a.scudo = 1e6;   // ferito all'inizio, poi nessuno lo abbatte (la prova è sul volo)
    if (a.cv) {
      visti.add(a.cv.int); carMax = Math.max(carMax, a.cv.car); if (a.cv.pista >= 0) usata = a.cv.pista;
      if (!carrelloGiusto(a)) storto = storto || `carrello ${a.cv.car.toFixed(2)} a ${a.cv.agl.toFixed(0)} m, ${a.vel.toFixed(0)} m/s`;
      if (!a.cv.terra && a.vivo && !a.via && a.y < quotaSuolo(s.terreno, a.x, a.z) + 0.9) storto = storto || `sotto il suolo a ${(k / 60).toFixed(0)} s`;
    }
    if (a.via || !a.vivo) { esito = !a.vivo ? 'abbattuto' : a.cv.rientrato ? 'atterrato' : 'sparito'; break; }
  }
  const gu = P.geo[usata] || g, r = sulla(gu, a);   // la pista su cui ha davvero atterrato (Midway ne ha tre)
  return { esito, visti, carMax, storto, r, L: gu.L, giri: a.cv ? a.cv.giri : 0 };
}
{
  const PARTENZE = [[0, 0, 700, [1, 0.3]], [900, 300, 1200, [-1, 0]], [-600, -900, 500, [0, 1]], [200, -1500, 1500, [-0.5, -1]], [2500, 0, 300, [1, 0]], [-1500, 1200, 900, [0.3, -1]], [3000, 300, 1100, [-1, 0.5]], [0, 2000, 600, [0, -1]]];
  let n = 0, rotti = 0;
  for (const seme of [1, 4, 6, 7, 8]) for (const squadra of [GIAPPONE, USA]) for (const [dx, dz, q, rum] of PARTENZE) {
    const m = squadra === GIAPPONE ? [0, 1, 5, 6][n % 4] : [2, 3, 4, 7, 8, 9, 10, 11][n % 8], ruolo = [1, 5, 6, 7, 9, 10].includes(m) ? 1 : 0;
    const r = atterra(seme, squadra, m, ruolo, dx, dz, q, rum); n++;
    if (!r) continue;
    const chi = `seme ${seme} squadra ${squadra} ${MODELLI_BATTAGLIA[m]} da (${dx},${dz}) a ${q} m`;
    ok(`3 ${chi}: atterra`, r.esito === 'atterrato', `${r.esito} dopo ${r.giri} riattaccate`);
    ok(`3 ${chi}: fuga o rientro, poi atterraggio`, r.visti.has(I.ATTERRAGGIO) && (r.visti.has(I.FUGA) || r.visti.has(I.RIENTRO)), [...r.visti].map(i => NOMI_INTENTO[i]).join(','));
    ok(`3 ${chi}: ruote giù per atterrare e mai fuori regola`, r.carMax === 1 && !r.storto, r.storto || '');
    ok(`3 ${chi}: si ferma dentro la pista`, r.esito !== 'atterrato' || (r.r.t > 0 && r.r.t < r.L + 30 && Math.abs(r.r.e) < 60), `t ${r.r.t.toFixed(0)} di ${r.L.toFixed(0)}, e ${r.r.e.toFixed(0)}`);
    if (r.esito !== 'atterrato') rotti++;
  }
  ok('3 atterraggi provati', n === 80 && rotti === 0, `${n} provati, ${rotti} non riusciti`);
}

// ---------------------------------------------------------------- 4. nelle battaglie nessuno vola col carrello giù
function battaglia(seme, modalita, opz, minuti) {
  const s = nuovaPartita(seme, modalita, opz); s.invulnerabileFino = 1e9;
  const r = { passiGiu: 0, terraFuori: 0, sottoSuolo: 0, atterrati: 0, decollati: 0, maxTerra: 0, cv: 0, primo: null };
  const eraTerra = new Set();
  for (let i = 0; i < minuti * 3600; i++) {
    passo(s, { sx: 25, sy: 0, b: 0 }); s.eventi.length = 0;
    let terra = 0;
    for (const a of s.stormo) {
      if (!a.cv) continue;
      r.cv++;
      if (a.cv.terra) { terra++; if (!eraTerra.has(a.id)) { eraTerra.add(a.id); } }
      if (a.vivo && !carrelloGiusto(a)) { r.passiGiu++; r.primo = r.primo || `${MODELLI_BATTAGLIA[a.m]} ${a.id}: carrello ${a.cv.car.toFixed(2)} a ${a.cv.agl.toFixed(0)} m, ${a.vel.toFixed(0)} m/s, intento ${NOMI_INTENTO[a.cv.int]}, passo ${i}`; }
      if (a.cv.terra && a.cv.pista >= 0) {
        const P = pisteDi(s), g = a.cv.int === I.DECOLLO && !a.cv.riat ? P.dec[a.cv.pista] : P.geo[a.cv.pista], q = sulla(g, a);
        if (Math.abs(q.e) > g.largo / 2 + 8 || q.t < -40 || q.t > g.L + 40) r.terraFuori++;
      }
      if (a.vivo && !a.cv.terra && a.cv.guida && a.y < quotaSuolo(s.terreno, a.x, a.z) + 0.9) r.sottoSuolo++;
      if (a.cv.rientrato) r.atterrati++;
    }
    r.maxTerra = Math.max(r.maxTerra, terra);
  }
  r.decollati = eraTerra.size;
  return r;
}
for (const [seme, modalita, opz, minuti, nome] of [[1, 'esplora', {}, 5, 'volo libero, scenario 1'], [6, 'esplora', {}, 4, 'volo libero, giungla (base chiusa al verso preferito)'], [5, 'esplora', {}, 4, 'volo libero, scenario 5 (la base nemica non atterra)'], [7, 'esplora', {}, 4, 'volo libero, giungla 3'], [2, 'dogfight', {}, 4, 'dogfight'], [3, 'dogfight', {}, 4, 'dogfight, scenario 3']]) {
  const r = battaglia(seme, modalita, opz, minuti);
  ok(`4 ${nome}: nessun aereo vola col carrello giù`, r.passiGiu === 0, `${r.passiGiu} passi, il primo: ${r.primo}`);
  ok(`4 ${nome}: nessun aereo a terra fuori pista`, r.terraFuori === 0, String(r.terraFuori));
  ok(`4 ${nome}: nessun aereo guidato sotto il suolo`, r.sottoSuolo === 0, String(r.sottoSuolo));
  ok(`4 ${nome}: il cervello è all'opera (aerei con cervello ${r.cv} passi)`, r.cv > 0);
  if (process.env.VERBOSE) console.log(`   ${nome}: decollati ${r.decollati}, atterrati ${r.atterrati}, a terra insieme al massimo ${r.maxTerra}`);
}

// ---------------------------------------------------------------- 5. determinismo e modelli
{
  const stato = () => {
    const s = nuovaPartita(4, 'dogfight'); s.invulnerabileFino = 1e9;
    for (let i = 0; i < 60 * 150; i++) { passo(s, { sx: 25, sy: 0, b: 0 }); s.eventi.length = 0; }
    return JSON.stringify(s.stormo.map(a => [a.id, a.x, a.y, a.z, a.vel, a.cv ? [a.cv.int, a.cv.car, a.cv.flap, a.cv.carb, a.cv.mun, a.cv.terra, a.cv.giri] : 0]));
  };
  const uno = stato(), due = stato();
  ok('5 due partite uguali hanno lo stesso stato, cervello compreso', uno === due && uno.length > 50);
  // ogni modello che vola come nemico o gregario ha le sue scatole del carrello (grafica/carrelli.js): senza, in volo resterebbero le ruote.
  // Fanno eccezione quelli che il carrello non l'hanno nel modello (Davide li ha fatti con ruote chiuse o fisse, controllati a vista con
  // strumenti/foto-volo-carrello.mjs il 18/12): zero2, shinden (niente di sotto), d3a (carrello fisso vero), sbd e jfight (ruote a parte nel menu)
  // Chi non ha scatole è legato al suo file (le prime 12 cifre dello sha256): se Davide ne mette un altro, la prova si ferma e il modello
  // nuovo va riguardato a vista (foto-volo-carrello.mjs) prima di fidarsene.
  // (18/12, caccia Meshy) p47d, a6m46 e rustwing: i tre modelli leggeri della battaglia (aereo-<id>.glb) sono di Meshy con il carrello già chiuso
  // (foto di fianco, di fronte e da sotto con PRIMA=1 foto-volo-carrello.mjs: solo i vani chiusi, nessuna ruota né gamba fuori)
  const SENZA = { zero2: '22df32f55c17', shinden: '953045c64e7e', b5n: '4f91d0387815', d3a: '01b1b7995f2f', sbd: '8eb684fa71e1', jfight: 'dc4ff1677f5b', p47d: 'b9486511b0a5', a6m46: 'fa77640e21fa', rustwing: '4a4a87b09a4b' };
  const modelli = [...new Set([...MODELLI_BATTAGLIA, 'p47', 'b25', 'zero2', 'shinden'])].filter(n => n !== 'f4f');   // f4f: la battaglia lo chiama così, in volo veste il p47
  for (const n of modelli) {
    const scatole = CARRELLI[n] && CARRELLI[n].length > 0;
    let sha = '';
    if (!scatole && SENZA[n]) sha = crypto.createHash('sha256').update(fs.readFileSync(new URL(`../src/modelli/aereo-${n}.glb`, import.meta.url))).digest('hex').slice(0, 12);
    ok(`5 ${n}: in volo il carrello si toglie (scatole in CARRELLI) o il modello non l'ha (controllato a vista)`, scatole || (SENZA[n] && sha === SENZA[n]), scatole ? '' : SENZA[n] ? `il file è cambiato (${sha}): riguardalo con foto-volo-carrello.mjs e aggiorna qui` : 'manca CARRELLI.' + n);
  }
}

console.log(errori ? `\nprova-cervello: ${errori} controlli falliti` : '\nok: il cervello degli aerei del computer (decollo, atterraggio, carrello in battaglia, determinismo)');
process.exit(errori ? 1 : 0);

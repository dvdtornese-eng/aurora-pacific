// Aurora Squadron: Pacific 1942 — le basi da zona di guerra: tutto quello che rende un aeroporto del 1942 un posto
// vivo e in guerra, intorno alle piste di Eastern Island (americana) e della base nemica.
//
// Davide (22/11 sera): «più hangar, più strade, più alberi, più persone, più caserme, più antenne, più torri di
// controllo, tende intorno alle zone contraeree … deve essere una zona di guerra, si deve capire».
//
// Solo grafica: niente di questo entra nella partita (non si urta). Gli edifici grandi si distruggono a colpi, ma solo a vista (vedi terra.js e scena.js). Gli edifici grandi (hangar,
// caserme, torri, serbatoi, tralicci) vanno nelle tre chiamate di disegno di grafica/terra.js (creaEdifici con il
// parametro `aggiungi`); i pezzi piccoli e ripetuti (tende, sacchetti di sabbia, fusti, casse, antenne,
// cannoni finti) sono InstancedMesh, una chiamata di disegno per tipo; le strade sono una maglia sola.
//
// Come si piazza: la pianta si calcola una volta, con numeri casuali fissi (sempre uguale a ogni avvio). I pezzi
// grandi della base nemica sono scritti nel riferimento della sua pista (lungo / di lato), così se la pista si sposta
// (scenari diversi) la base la segue. Tutto il resto si sparge a caso dentro l'isola, scartando i punti in acqua,
// sulle piste, sui pendii del vulcano e troppo vicini a qualcosa che c'è già.
// [DA VERIFICARE] Disposizioni inventate per la prova, non prese da carte del 1942.

import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { quotaSuolo } from '../sim/mondo.js';
import { vicinoPista } from './terra.js';
import { GIAPPONE, USA } from '../squadre.js';
import { caricaFlotta, materialeModello } from './flotta.js';
import { VENTO } from './foglie.js';

function casuale(seme) {
  let a = seme >>> 0;
  return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

// colori dei teli delle tende: americani e giapponesi
const TELO = { [USA]: ['#7d7550', '#6f6c4a', '#8a8060'], [GIAPPONE]: ['#6c6b45', '#7a7148', '#5f6140'] };

// la pianta delle basi (una volta per mondo)
let pianta = null, piantaDi = null;
export function piantaBasi(mondo, partita) {
  if (piantaDi === mondo) return pianta;
  const caso = casuale(19420604 + mondo.seme * 7919);   // ogni scenario una pianta un po' diversa
  const casoNuovo = casuale(1612 + mondo.seme);   // un caso a parte per i dettagli di 16/12: la pianta di prima non si sposta
  const P = { hangar: [], baracche: [], torri: [], serbatoi: [], tralicci: [], antenne: [], tende: [], sacchetti: [], cannoni: [],
    persone: [], fusti: [], casse: [], bunker: [], strade: [], piazzole: [], maniche: [], pali: [], recinti: [], ripari: [], fari: [], reti: [], bunkerC: [], trincee: [] };
  const occupati = [];   // [x, z, raggio]
  const terra = (x, z) => quotaSuolo(mondo, x, z);
  // un punto va bene se è sulla terra, in piano, lontano dalle piste e da quello che c'è già
  function libero(x, z, r, { pista = 12, quotaMax = 14 } = {}) {
    const y = terra(x, z);
    if (y < 1.5 || y > quotaMax) return false;
    if (vicinoPista(mondo, x, z, r + pista)) return false;
    // anche gli angoli del suo ingombro devono stare sulla terra (niente case a metà sulla spiaggia)
    for (const [dx, dz] of [[r, 0], [-r, 0], [0, r], [0, -r]]) if (terra(x + dx, z + dz) < 1.2) return false;
    for (const [ox, oz, or] of occupati) if ((x - ox) ** 2 + (z - oz) ** 2 < (r + or) ** 2) return false;
    // niente edifici sulle strade dove girano camion e jeep
    for (const st of mondo.strade) for (let i = 0; i < st.length; i++) {
      const [ax, az] = st[i], [bx, bz] = st[(i + 1) % st.length], ex = bx - ax, ez = bz - az;
      const u = Math.max(0, Math.min(1, ((x - ax) * ex + (z - az) * ez) / (ex * ex + ez * ez)));
      if ((x - ax - ex * u) ** 2 + (z - az - ez * u) ** 2 < (r + 6) ** 2) return false;
    }
    return true;
  }
  const prendi = (x, z, r) => occupati.push([x, z, r]);
  // per i pezzi piccoli: basta la terra e niente pista sotto
  const terraFerma = (x, z, quotaMax = 14) => { const y = terra(x, z); return y > 1.5 && y < quotaMax && !vicinoPista(mondo, x, z, 4); };

  // quello che occupa già il gioco: aerei parcheggiati, mezzi fermi, contraerea, strade dei mezzi
  for (const a of partita.aTerra) prendi(a.x, a.z, 14);
  for (const m of partita.mezzi) if (m.fermo) prendi(m.x, m.z, 6);     // camion e jeep parcheggiati sul bordo strada
  for (const c of partita.contraerea) prendi(c.x, c.z, 16);
  // gli edifici di Eastern Island già messi a mano in grafica/terra.js
  for (const [x, z, r] of [[130, -40, 26], [260, 60, 24], [380, -120, 8], [-320, 40, 22], [0, 125, 75]]) prendi(x, z, r);
  for (let k = 0; k < 8; k++) prendi(-500 + k * 120, 330 + k * 8, 13);

  const isolaUsa = mondo.isole.find(i => i.nome === 'Eastern Island');
  const isolaNemica = mondo.isole.find(i => i.nemica);
  const basi = [];
  if (isolaNemica) basi.push({ isola: isolaNemica, squadra: GIAPPONE, pista: mondo.piste[3], strada: mondo.strade[0] });
  if (isolaUsa) basi.push({ isola: isolaUsa, squadra: USA, pista: mondo.piste[0], strada: mondo.strade[1] });

  for (const b of basi) {
    const sq = b.squadra, p = b.pista;
    // riferimento della pista: centro, asse lungo (u) e di lato (v)
    const cx = (p.ax + p.bx) / 2, cz = (p.az + p.bz) / 2, L = Math.hypot(p.bx - p.ax, p.bz - p.az);
    const ux = (p.bx - p.ax) / L, uz = (p.bz - p.az) / L, vx = -uz, vz = ux;
    const rot = -Math.atan2(uz, ux);                       // gli edifici allineati alla pista
    const qui = (lungo, lato) => [cx + ux * lungo + vx * lato, cz + uz * lungo + vz * lato];
    const nemica = sq === GIAPPONE;
    const tetto = nemica ? '#8f8d72' : '#c9cdc8', muro = nemica ? '#b0a888' : '#c8c3b2';

    // ---- edifici grandi, file lungo la pista, ai due lati; quelli che non entrano si scartano da soli ----
    const prova = (lungo, lato, r, f) => { const [x, z] = qui(lungo, lato); if (!libero(x, z, r)) return false; prendi(x, z, r); f(x, z); return true; };
    // hangar: una fila sul lato lontano dal mare, porte verso la pista
    for (const lato of [-1, 1]) for (let k = -3; k <= 3; k++) {
      prova(k * 105 + (lato > 0 ? 50 : 0), lato * (p.largo / 2 + 135), 24, (x, z) => {
        P.hangar.push({ x, z, w: 30, d: 34, rot, sq, lato });
        P.piazzole.push({ x: x - vx * lato * 36, z: z - vz * lato * 36, rot, w: 44, d: 46, sq });   // (16/12) la piazzola di cemento davanti alla porta
      });
    }
    // torre di controllo e due torrette di guardia
    let torre = false;
    for (const lato of [-1, 1]) for (const lungo of [0.18, -0.2, 0.32]) if (!torre) torre = prova(lungo * L, lato * (p.largo / 2 + 50), 9, (x, z) => P.torri.push({ x, z, rot, alta: 13, sq }));
    for (const lungo of [-0.55, 0.55]) prova(lungo * L, -(p.largo / 2 + 40), 5, (x, z) => P.torri.push({ x, z, rot, alta: 8, sq }));
    // caserme e baracche: file parallele, più indietro
    for (const lato of [-1, 1]) for (const fila of [0, 1]) for (let k = -5; k <= 5; k++) {
      prova(k * 42 + fila * 20, lato * (p.largo / 2 + 175 + fila * 45), 16, (x, z) => P.baracche.push({ x, z, w: 28, d: 9, rot, muro, tetto, sq }));
    }
    // serbatoi di carburante a gruppi di tre, lontani dagli hangar
    for (const [lungo, lato] of [[0.45, 1], [-0.45, -1], [0.1, 1.2]]) {
      const [x, z] = qui(lungo * L, lato * (p.largo / 2 + 240));
      if (libero(x, z, 22)) { prendi(x, z, 22); P.recinti.push({ x, z, w: 40, d: 30, rot }); for (let k = 0; k < 3; k++) P.serbatoi.push({ x: x + (k - 1) * 13, z: z + (k % 2) * 10, r: 5 + caso() * 1.5, h: 5 + caso() * 2, hex: nemica ? '#9c9a86' : '#ffffff' }); }
    }
    // radio: tralicci alti e antenne a stilo, con la baracca della radio
    let radio = 0;
    for (let t = 0; t < 120 && radio < 3; t++) {
      const b0 = b.isola.box, x = b0.x0 + caso() * (b0.x1 - b0.x0), z = b0.z0 + caso() * (b0.z1 - b0.z0);
      if (!libero(x, z, 18, { pista: 60 })) continue;
      prendi(x, z, 18); radio++;
      P.tralicci.push({ x, z, h: 34 + caso() * 16 });
      for (let k = 0; k < 2; k++) P.antenne.push({ x: x + 9 + k * 6, z: z - 6 + k * 9, h: 18 + caso() * 8 });
      P.baracche.push({ x: x - 10, z: z + 8, w: 8, d: 6, rot: caso() * 3, muro, tetto, sq });
    }

    // ---- (16/12) i dettagli di una base vera: maniche a vento alle testate, ripari di terra per gli aerei, pali del telefono ----
    for (const lungo of [-0.46, 0.46]) for (const lato of [-1, 1]) {
      const [x, z] = qui(lungo * L, lato * (p.largo / 2 + 20));
      if (terraFerma(x, z)) P.maniche.push({ x, z, sq });
    }
    for (const a of partita.aTerra.filter(a => a.squadra === sq)) {
      const dl = (cx - a.x) * vx + (cz - a.z) * vz > 0 ? 1 : -1;      // da che parte sta la pista
      P.ripari.push({ x: a.x - vx * dl * 1.5, z: a.z - vz * dl * 1.5, rot: dl > 0 ? rot : rot + Math.PI, sq });
    }
    // ---- contraerea: anello di sacchetti, tende intorno, casse di munizioni e gli addetti ----
    const posti = partita.contraerea.filter(c => c.squadra === sq).map(c => [c.x, c.z, false]);
    // la base americana non ha contraerea nel gioco: postazioni finte (non sparano), con il cannone e i serventi
    if (!nemica) for (let t = 0; t < 400 && posti.length < 6; t++) {
      const b0 = b.isola.box, x = b0.x0 + caso() * (b0.x1 - b0.x0), z = b0.z0 + caso() * (b0.z1 - b0.z0);
      if (!libero(x, z, 16, { pista: 30 })) continue;
      prendi(x, z, 16); posti.push([x, z, true]);
    }
    for (const [x, z, finto] of posti) {
      P.sacchetti.push({ x, z, a: caso() * 6.28, sq });
      if (casoNuovo() < 0.5) { const a = casoNuovo() * 6.28; if (terraFerma(x + Math.cos(a) * 14, z + Math.sin(a) * 14)) P.fari.push({ x: x + Math.cos(a) * 14, z: z + Math.sin(a) * 14, a: casoNuovo() * 6.28, sq }); }
      if (finto) P.cannoni.push({ x, z, a: caso() * 6.28 });
      for (let k = 0; k < 3 + Math.floor(caso() * 3); k++) {          // serventi dentro l'anello
        const a = caso() * 6.28, r = 2 + caso() * 3.5;
        P.persone.push({ x: x + Math.cos(a) * r, z: z + Math.sin(a) * r, a: caso() * 6.28, sq });
      }
      for (let k = 0; k < 3 + Math.floor(caso() * 3); k++) {          // tende intorno
        for (let t = 0; t < 12; t++) {
          const a = caso() * 6.28, r = 16 + caso() * 22, tx = x + Math.cos(a) * r, tz = z + Math.sin(a) * r;
          if (!libero(tx, tz, 3.2, { pista: 6 })) continue;
          prendi(tx, tz, 3.2); P.tende.push({ x: tx, z: tz, a: a + 1.57, sq }); break;
        }
      }
      for (let k = 0; k < 4; k++) { const a = caso() * 6.28, r = 9 + caso() * 4; P.casse.push({ x: x + Math.cos(a) * r, z: z + Math.sin(a) * r, a: caso() * 3 }); }
    }

    // ---- accampamenti: gruppi di tende in file, sparsi sull'isola ----
    for (let gruppi = 0, t = 0; gruppi < 5 && t < 300; t++) {
      const b0 = b.isola.box, x = b0.x0 + caso() * (b0.x1 - b0.x0), z = b0.z0 + caso() * (b0.z1 - b0.z0);
      if (!libero(x, z, 30, { pista: 25 })) continue;
      prendi(x, z, 30); gruppi++;
      for (let i = -2; i <= 2; i++) for (let j = -1; j <= 1; j++) {
        const tx = x + ux * i * 8 + vx * j * 9, tz = z + uz * i * 8 + vz * j * 9;
        if (terraFerma(tx, tz)) P.tende.push({ x: tx, z: tz, a: rot, sq });
      }
      for (let k = 0; k < 6; k++) { const a = caso() * 6.28, r = caso() * 26; if (terraFerma(x + Math.cos(a) * r, z + Math.sin(a) * r)) P.persone.push({ x: x + Math.cos(a) * r, z: z + Math.sin(a) * r, a: caso() * 6.28, sq }); }
    }
    // ---- rifugi interrati (bunker) e depositi ----
    for (let n = 0, t = 0; n < 5 && t < 200; t++) {
      const b0 = b.isola.box, x = b0.x0 + caso() * (b0.x1 - b0.x0), z = b0.z0 + caso() * (b0.z1 - b0.z0);
      if (!libero(x, z, 10, { pista: 20 })) continue;
      prendi(x, z, 10); n++; P.bunker.push({ x, z, a: caso() * 3 });
    }

    // ---- gente al lavoro: davanti agli hangar, intorno agli aerei, davanti alle caserme ----
    for (const h of P.hangar.filter(h => h.sq === sq)) {
      for (let k = 0; k < 6 + Math.floor(caso() * 5); k++) {
        const lungo = (caso() - 0.5) * 30, avanti = 20 + caso() * 14;
        // davanti = verso la pista
        const dl = (cx - h.x) * vx + (cz - h.z) * vz > 0 ? 1 : -1;
        const x = h.x + ux * lungo + vx * avanti * dl, z = h.z + uz * lungo + vz * avanti * dl;
        if (terraFerma(x, z)) P.persone.push({ x, z, a: caso() * 6.28, sq });
      }
      // fusti di carburante a mucchietti di fianco all'hangar (fuori dalla sua sagoma)
      const fx = h.x + ux * 22 * (caso() < 0.5 ? 1 : -1), fz = h.z + uz * 22 * (caso() < 0.5 ? 1 : -1);
      for (let k = 0; k < 7; k++) { const x = fx + (caso() - 0.5) * 5, z = fz + (caso() - 0.5) * 5; if (terraFerma(x, z)) P.fusti.push({ x, z }); }
    }
    for (const a of partita.aTerra.filter(a => a.squadra === sq)) {
      for (let k = 0; k < 2 + Math.floor(caso() * 3); k++) { const r = 5 + caso() * 6, an = caso() * 6.28; P.persone.push({ x: a.x + Math.cos(an) * r, z: a.z + Math.sin(an) * r, a: caso() * 6.28, sq }); }
      for (let k = 0; k < 3; k++) P.fusti.push({ x: a.x + 8 + caso() * 3, z: a.z + (caso() - 0.5) * 6 });
    }
    for (const c of P.baracche.filter(c => c.sq === sq && c.w > 20)) {
      if (caso() < 0.5) continue;
      for (let k = 0; k < 2 + Math.floor(caso() * 4); k++) { const x = c.x + (caso() - 0.5) * 30, z = c.z + (caso() - 0.5) * 22; if (terraFerma(x, z)) P.persone.push({ x, z, a: caso() * 6.28, sq }); }
    }

    // ---- (16/12) le difese: reti mimetiche, bunker di cemento e tronchi di cocco, trincee. Sono edifici veri (edificiBasi):
    // si colpiscono e crollano come gli hangar. Un caso a parte (casoNuovo), così la pianta di prima non si sposta ----
    for (const [x, z] of posti) {
      for (let t = 0; t < 12; t++) {            // una rete mimetica tesa su quattro pali, accanto alla postazione (sulle tende e le casse)
        const a = casoNuovo() * 6.28, r = 13 + casoNuovo() * 8, nx = x + Math.cos(a) * r, nz = z + Math.sin(a) * r;
        if (!libero(nx, nz, 6, { pista: 6 })) continue;
        prendi(nx, nz, 6); P.reti.push({ x: nx, z: nz, rot: casoNuovo() * 3.1, w: 9, d: 7, sq }); break;
      }
    }
    for (let n = 0, t = 0; n < 3 && t < 300; t++) {   // bunker in cemento col tetto di tronchi e terra
      const b0 = b.isola.box, x = b0.x0 + casoNuovo() * (b0.x1 - b0.x0), z = b0.z0 + casoNuovo() * (b0.z1 - b0.z0);
      if (!libero(x, z, 8, { pista: 25 })) continue;
      prendi(x, z, 8); n++; P.bunkerC.push({ x, z, rot: casoNuovo() * 3.1, sq });
    }
    for (const [x, z] of posti.slice(0, 3)) {    // una trincea a zig-zag a ogni postazione, 24-30 m dal centro
      for (let t = 0; t < 10; t++) {
        const a0 = casoNuovo() * 6.28, r = 24 + casoNuovo() * 6, pts = [];
        let px = x + Math.cos(a0) * r, pz = z + Math.sin(a0) * r, dir = a0 + 1.57, buono = true;
        for (let k = 0; k < 5 && buono; k++) {
          if (!libero(px, pz, 2.5, { pista: 8 })) buono = false;
          pts.push([px, pz]); dir += (k % 2 ? -1 : 1) * 0.6; px += Math.cos(dir) * 6.5; pz += Math.sin(dir) * 6.5;
        }
        if (!buono) continue;
        prendi(pts[2][0], pts[2][1], 14); P.trincee.push({ pts, sq }); break;
      }
    }

    // ---- strade: l'anello dei mezzi, più un raccordo da ogni gruppo di edifici al punto più vicino dell'anello ----
    if (b.strada) {
      const anello = [...b.strada, b.strada[0]];
      P.strade.push({ punti: anello, largo: 7, sq });
      // (16/12) pali del telefono lungo l'anello, ogni 48 m, 6 m fuori dalla strada; i fili li unisce creaBasi
      let linea = [], da = 0;
      for (let i = 0; i < anello.length - 1; i++) {
        const [ax, az] = anello[i], [bx, bz] = anello[i + 1], Ls = Math.hypot(bx - ax, bz - az);
        if (Ls < 1) continue;
        const dx = (bx - ax) / Ls, dz = (bz - az) / Ls;
        for (let d = da; d < Ls; d += 48) {
          const x = ax + dx * d - dz * 6.5, z = az + dz * d + dx * 6.5;
          if (terraFerma(x, z) && !vicinoPista(mondo, x, z, 8)) linea.push([x, z]);
          else if (linea.length > 1) { P.pali.push(linea); linea = []; } else linea = [];
        }
        da = (da + Math.ceil((Ls - da) / 48) * 48) - Ls;
      }
      if (linea.length > 1) P.pali.push(linea);
      const vicinoAnello = (x, z) => {
        let best = null, d = Infinity;
        for (let i = 0; i < anello.length - 1; i++) {
          const [ax, az] = anello[i], [bx, bz] = anello[i + 1], ex = bx - ax, ez = bz - az;
          const t = Math.max(0, Math.min(1, ((x - ax) * ex + (z - az) * ez) / (ex * ex + ez * ez)));
          const px = ax + ex * t, pz = az + ez * t, dd = (x - px) ** 2 + (z - pz) ** 2;
          if (dd < d) { d = dd; best = [px, pz]; }
        }
        return best;
      };
      for (const e of [...P.hangar, ...P.baracche, ...P.torri].filter(e => e.sq === sq)) {
        if (caso() < 0.35) continue;
        const v = vicinoAnello(e.x, e.z);
        if (v && Math.hypot(v[0] - e.x, v[1] - e.z) < 450) P.strade.push({ punti: [[e.x, e.z], v], largo: 5, sq });
      }
    }
  }
  pianta = P; piantaDi = mondo;
  return P;
}

// gli edifici grandi delle basi, dentro creaEdifici (grafica/terra.js)
export function edificiBasi(mondo, partita) {
  // ogni edificio si apre con `edificio` (raggio, altezza, colpi che regge): così si può distruggere (vedi terra.js)
  return ({ scatola, hangar, baracca, serbatoio, traliccio, edificio, fine, sostituibile }) => {
    const P = piantaBasi(mondo, partita);
    for (const h of P.hangar) {
      edificio(h.x, h.z, Math.max(h.w, h.d) * 0.55, 14, 600);
      // (6/12) il modello vero (grafica/flotta.js, `hangar`) ha la porta aperta su +z: la si gira verso la pista
      const verso = h.lato > 0 ? Math.PI : 0;
      if (h.sq === GIAPPONE) hangar(h.x, h.z, h.w, h.d, h.rot, '#a9a486', '#9a9880', { verso, tinta: '#c4bb94' });   // mimetizzati, lamiera scura
      else hangar(h.x, h.z, h.w, h.d, h.rot, undefined, undefined, { verso });
    }
    for (const c of P.baracche) { edificio(c.x, c.z, Math.max(c.w, c.d) * 0.5, 7, c.w > 20 ? 220 : 100); baracca(c.x, c.z, c.w, c.d, 3.4, c.rot, c.muro, c.tetto); }
    for (const t of P.torri) {
      edificio(t.x, t.z, 4, t.alta, t.alta > 10 ? 250 : 120);
      // torre: il fusto e in cima la cabina vetrata più larga, col tetto sporgente
      const torre = () => {
        const fusto = t.alta - 3.2;
        scatola(t.x, t.z, 3.2, 3.2, fusto, t.rot, t.sq === GIAPPONE ? '#8b8468' : '#d4cebd', '#9b9a8f');
        scatola(t.x, t.z, 6.5, 6.5, 0.9, t.rot, t.sq === GIAPPONE ? '#7c7660' : '#c9c2ae', '#8c8f88', fusto);
        scatola(t.x, t.z, 6.2, 6.2, 1.7, t.rot, '#2f3a40', '#2f3a40', fusto + 0.9);   // i vetri della cabina, scuri
        scatola(t.x, t.z, 7.6, 7.6, 0.35, t.rot, '#6f6e66', '#77786f', fusto + 2.6);
      };
      // (6/12) la torre di controllo (la più alta) col modello vero; le torrette di guardia restano in codice
      if (t.alta > 10) sostituibile('torre', t.x, t.z, t.rot, { alto: t.alta + 2, tinta: t.sq === GIAPPONE ? '#cfc6a4' : null }, torre);
      else torre();
    }
    for (const s of P.serbatoi) { edificio(s.x, s.z, s.r, s.h, 120); serbatoio(s.x, s.z, s.r, s.h, s.hex); }
    for (const t of P.tralicci) { edificio(t.x, t.z, 3, t.h, 160); traliccio(t.x, t.z, t.h); }
    // (16/12) le difese. In locale: x lungo l'asse della scatola, z di traverso; la rotazione è quella di three.js (rotateY)
    const fuori = (x, z, rot, u, v) => [x + u * Math.cos(rot) + v * Math.sin(rot), z - u * Math.sin(rot) + v * Math.cos(rot)];
    for (const r of P.reti) {
      edificio(r.x, r.z, 5, 3, 70);
      for (const [u, v] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) { const [x, z] = fuori(r.x, r.z, r.rot, u * r.w * 0.45, v * r.d * 0.45); scatola(x, z, 0.25, 0.25, 2.5, 0, '#5a4630', '#5a4630'); }
      scatola(r.x, r.z, r.w, r.d, 0.16, r.rot, r.sq === GIAPPONE ? '#566040' : '#4f5a3a', r.sq === GIAPPONE ? '#626d47' : '#5a6640', 2.5);   // la rete
    }
    for (const b of P.bunkerC) {
      edificio(b.x, b.z, 6, 3.4, 320);
      scatola(b.x, b.z, 8, 5, 2.4, b.rot, '#9d9b8e', '#8f8d80');                        // il cemento
      scatola(b.x, b.z, 8.8, 5.8, 0.45, b.rot, '#6b5238', '#5a4632', 2.4);              // i tronchi di cocco
      scatola(b.x, b.z, 9.4, 6.4, 0.4, b.rot, '#7d7a52', '#858257', 2.85);              // la terra sopra
      const [ex, ez] = fuori(b.x, b.z, b.rot, 0, 2.55); scatola(ex, ez, 2.2, 0.3, 1.7, b.rot, '#26262a', '#26262a');   // la porta
    }
    for (const tr of P.trincee) {
      const m = tr.pts[2]; edificio(m[0], m[1], 15, 1.1, 160);
      for (let i = 0; i < tr.pts.length - 1; i++) {
        const [ax, az] = tr.pts[i], [bx, bz] = tr.pts[i + 1], L = Math.hypot(bx - ax, bz - az) + 1, mx = (ax + bx) / 2, mz = (az + bz) / 2, rot = -Math.atan2(bz - az, bx - ax);
        scatola(mx, mz, L, 1.7, 0.06, rot, '#3a342a', '#3a342a');                                   // il fondo scuro
        for (const lato of [-1.35, 1.35]) { const [x, z] = fuori(mx, mz, rot, 0, lato); scatola(x, z, L, 0.9, 0.95, rot, '#a89a74', '#b3a57c'); }   // i parapetti di sacchi
      }
    }
    fine();
  };
}

// ---- forme dei pezzi piccoli (una volta), con i colori dei vertici per le parti più scure ----
function colora(g, hex, scuro = 1) {
  const c = new THREE.Color(hex).multiplyScalar(scuro), n = g.attributes.position.count, a = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b; }
  g.setAttribute('color', new THREE.BufferAttribute(a, 3));
  g.deleteAttribute('uv');
  return g.index ? g.toNonIndexed() : g;
}
const unisci = parti => mergeGeometries(parti);
function formaTenda() {
  // tenda a casetta: colmo lungo x, 4,2 × 3,2 m, alta 2,1 m; il telo del tetto e le due testate
  const L = 2.1, W = 1.6, H = 2.1;
  const v = [
    -L, 0, -W, L, 0, -W, L, H, 0, -L, 0, -W, L, H, 0, -L, H, 0,       // falda nord
    -L, 0, W, -L, H, 0, L, H, 0, -L, 0, W, L, H, 0, L, 0, W,          // falda sud
    -L, 0, -W, -L, H, 0, -L, 0, W, L, 0, -W, L, 0, W, L, H, 0,        // testate
  ];
  // i triangoli sopra sono scritti in senso orario: si girano (terzo e secondo vertice) perché guardino fuori
  for (let i = 0; i < v.length; i += 9) for (let k = 0; k < 3; k++) { const a = v[i + 3 + k]; v[i + 3 + k] = v[i + 6 + k]; v[i + 6 + k] = a; }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.computeVertexNormals();
  const c = new Float32Array(v.length); for (let i = 0; i < c.length; i++) c[i] = i >= 36 * 1 ? 0.82 : 1;   // testate un po' più scure
  g.setAttribute('color', new THREE.BufferAttribute(c, 3));
  return g;
}

// riflessi: la mappa d'ambiente (grafica/ambiente.js) per la luce del cielo sul modello vero della M71, o null
export function creaBasi(mondo, partita, q, riflessi = null) {
  const P = piantaBasi(mondo, partita);
  const caso = casuale(7);
  const gruppo = new THREE.Group();
  const mat = new THREE.MeshLambertMaterial({ vertexColors: true });
  const m4 = new THREE.Matrix4(), qq = new THREE.Quaternion(), sc = new THREE.Vector3(1, 1, 1), pos = new THREE.Vector3(), su = new THREE.Vector3(0, 1, 0), col = new THREE.Color();
  // la quantità di gente e di oggetti piccoli segue la qualità (sui telefoni deboli meno)
  const quanti = q.piante >= 2000 ? 1 : q.piante >= 1000 ? 0.75 : 0.45;
  function istanze(geo, lista, posa, nome) {
    const n = lista.length;
    if (!n) return null;
    const im = new THREE.InstancedMesh(geo, mat, n);
    im.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(n * 3).fill(1), 3);
    lista.forEach((e, i) => { posa(e, i); im.setMatrixAt(i, m4); im.setColorAt(i, col); });
    im.name = nome;
    gruppo.add(im);
    return im;
  }
  const a_terra = (x, z, a, s = 1, alzo = 0) => {
    m4.compose(pos.set(x, quotaSuolo(mondo, x, z) + alzo, z), qq.setFromAxisAngle(su, a), sc.set(s, s, s));
  };

  // persone: tolte (Davide, 2/12: «non serve che metti gli umani»; erano 24 mila triangoli). Si consumano gli stessi
  // numeri casuali di prima, così tende, sacchetti e il resto restano esattamente dove erano.
  const persone = P.persone.filter(() => caso() < quanti);
  for (let i = 0; i < persone.length * 3; i++) caso();

  istanze(formaTenda(), P.tende, e => { a_terra(e.x, e.z, e.a, 0.9 + caso() * 0.3, -0.05); const t = TELO[e.sq]; col.set(t[Math.floor(caso() * t.length)]); }, 'tende');

  // sacchetti di sabbia: un anello basso con un'apertura per entrare
  const anello = colora(new THREE.TorusGeometry(6.2, 0.8, 4, 22, Math.PI * 2 * 0.88).rotateX(Math.PI / 2).scale(1, 0.85, 1).translate(0, 0.5, 0), '#ffffff');
  istanze(anello, P.sacchetti, e => { a_terra(e.x, e.z, e.a); col.set(e.sq === GIAPPONE ? '#8f845f' : '#a89a74').offsetHSL(0, 0, (caso() - 0.5) * 0.06); }, 'sacchetti');

  // cannoni antiaerei finti della base americana: affusto e canna puntata al cielo
  const cannone = unisci([
    colora(new THREE.CylinderGeometry(0.9, 1.1, 0.8, 8).translate(0, 0.4, 0), '#ffffff', 0.8),
    colora(new THREE.BoxGeometry(1.2, 1.0, 1.0).translate(0, 1.2, 0), '#ffffff', 1),
    colora(new THREE.CylinderGeometry(0.09, 0.12, 3.6, 6).rotateX(-0.8).translate(0, 2.4, -1.2), '#ffffff', 0.7),
  ]);
  const cannoni = istanze(cannone, P.cannoni, e => { a_terra(e.x, e.z, e.a); col.set('#5d6450'); }, 'cannoni');
  // (25/11) appena arriva il modello vero, al posto del cannone fatto in codice la mitragliera quadrupla M71; solo con
  // la qualità alta (sono sei e stanno sempre in vista sopra Midway: sul telefono sarebbero 50.000 triangoli in più)
  if (cannoni && q.piante >= 2000) caricaFlotta().then(f => {
    const g = f.m71;
    if (!g) return;
    cannoni.geometry = g;
    cannoni.material = materialeModello(g, q.modelli, riflessi);   // lo stesso degli altri modelli veri (grafica/flotta.js)
    for (let i = 0; i < cannoni.count; i++) cannoni.setColorAt(i, col.set('#ffffff'));
    cannoni.instanceColor.needsUpdate = true;
    cannoni.computeBoundingSphere();
  });

  const fusti = P.fusti.filter(() => caso() < quanti);
  istanze(colora(new THREE.CylinderGeometry(0.3, 0.3, 0.9, 7).translate(0, 0.45, 0), '#ffffff'), fusti,
    e => { a_terra(e.x, e.z, 0); col.set(['#5a5f4a', '#6b4a32', '#4d5a62', '#7a6a3a'][Math.floor(caso() * 4)]); }, 'fusti');
  istanze(colora(new THREE.BoxGeometry(1.2, 0.75, 0.85).translate(0, 0.375, 0), '#ffffff'), P.casse,
    e => { a_terra(e.x, e.z, e.a); col.set('#7a6a48').offsetHSL(0, 0, (caso() - 0.5) * 0.1); }, 'casse');

  // antenne a stilo: un'asta sottile con due traverse
  const antenna = unisci([
    colora(new THREE.CylinderGeometry(0.07, 0.14, 1, 5).translate(0, 0.5, 0), '#ffffff'),
    colora(new THREE.BoxGeometry(0.12, 0.012, 0.012).scale(20, 1, 1).translate(0, 0.86, 0), '#ffffff'),
    colora(new THREE.BoxGeometry(0.12, 0.012, 0.012).scale(14, 1, 1).translate(0, 0.7, 0).rotateY(1.57), '#ffffff'),
  ]);
  istanze(antenna, P.antenne, e => { m4.compose(pos.set(e.x, quotaSuolo(mondo, e.x, e.z), e.z), qq.identity(), sc.set(1, e.h, 1)); col.set('#6e6f69'); }, 'antenne');

  // rifugi interrati: cumuli di terra e sabbia coperti d'erba, con la porta
  const bunker = unisci([
    colora(new THREE.SphereGeometry(1, 10, 5, 0, Math.PI * 2, 0, Math.PI / 2).scale(9, 3, 6), '#ffffff'),
    colora(new THREE.BoxGeometry(2.2, 2, 1).translate(0, 1, 5.6), '#ffffff', 0.35),
  ]);
  istanze(bunker, P.bunker, e => { a_terra(e.x, e.z, e.a, 1, -0.4); col.set('#7d7a52'); }, 'bunker');

  // ---- (16/12) i dettagli di una base vera: piazzole, ripari di terra, maniche a vento, pali, recinti, fari ----
  const scatolaC = (w, h, d, x, y, z, hex, scuro = 1) => colora(new THREE.BoxGeometry(w, h, d).translate(x, y, z), hex, scuro);
  // piazzola di cemento davanti agli hangar: una lastra di 0,5 m (metà sotto terra), scalata alla misura della piazzola
  istanze(scatolaC(1, 0.5, 1, 0, 0, 0, '#ffffff'), P.piazzole, e => {
    m4.compose(pos.set(e.x, quotaSuolo(mondo, e.x, e.z) + 0.02, e.z), qq.setFromAxisAngle(su, e.rot), sc.set(e.w, 1, e.d));
    col.set(e.sq === GIAPPONE ? '#8d897a' : '#bdb9aa').offsetHSL(0, 0, (caso() - 0.5) * 0.04);
  }, 'piazzole');
  // ---- (16/12) il terreno attorno alle basi: sentieri battuti, vecchi crateri coperti d'erba, file di sacchi lungo le piste.
  // Pezzi minuti e fermi (vedi MINUTI): finiscono nella mesh unita dei minuti, nessuna chiamata di disegno in più. Un caso a parte ----
  {
    const casoD = casuale(2612 + mondo.seme), terraD = (x, z) => { const y = quotaSuolo(mondo, x, z); return y > 1.6 && y < 14 && !vicinoPista(mondo, x, z, 3); };
    const chiazza = colora(new THREE.CircleGeometry(1, 9).rotateX(-Math.PI / 2), '#ffffff');
    const sentieri = [], crateri = [], sacchi = [];
    for (const sq of [...new Set(P.baracche.map(b => b.sq))]) {
      const dest = [...P.hangar, ...P.torri, ...P.serbatoi].filter(d => d.sq === sq || d.sq === undefined && sq === GIAPPONE);
      for (const b of P.baracche.filter(b => b.sq === sq && b.w > 20).slice(0, 5)) {
        let m = null, dm = 1e9; for (const d of dest) { const k = Math.hypot(d.x - b.x, d.z - b.z); if (k < dm && k > 20) { dm = k; m = d; } }
        if (!m || dm > 260) continue;
        const n = Math.floor(dm / 4.5), vx = (m.x - b.x) / dm, vz = (m.z - b.z) / dm;
        for (let i = 2; i < n - 2; i++) {
          const t = i * 4.5, x = b.x + vx * t + Math.sin(t * 0.07 + b.x) * 3 - vz * (casoD() - 0.5) * 1.4, z = b.z + vz * t + Math.sin(t * 0.07 + b.x) * 3 * 0 + vx * (casoD() - 0.5) * 1.4;
          if (terraD(x, z)) sentieri.push({ x, z, r: 1.4 + casoD() * 0.9, a: casoD() * 6.28, sq });
        }
      }
    }
    for (const p of mondo.piste.slice(0, 4)) {
      const ex = p.bx - p.ax, ez = p.bz - p.az, L = Math.hypot(ex, ez), ux = ex / L, uz = ez / L, rot = Math.atan2(-uz, ux);
      for (let t = 40; t < L - 20; t += 70 + casoD() * 40) for (const lato of [-1, 1]) {
        if (casoD() < 0.35) continue;
        const o = lato * (p.largo / 2 + 5 + casoD() * 3), x = p.ax + ux * t - uz * o, z = p.az + uz * t + ux * o;
        if (terraD(x, z)) sacchi.push({ x, z, a: rot, sq: p.ax > 2000 ? GIAPPONE : 0 });
      }
      for (let k = 0; k < 4; k++) {   // i crateri vecchi, a distanza dalla pista
        const t = casoD() * L, lato = casoD() < 0.5 ? -1 : 1, o = lato * (p.largo / 2 + 25 + casoD() * 90), x = p.ax + ux * t - uz * o, z = p.az + uz * t + ux * o;
        if (terraD(x, z)) crateri.push({ x, z, r: 4 + casoD() * 5 });
      }
    }
    const vecchio = unisci([   // un cratere coperto d'erba: terra scura al centro, anello verde, bordo chiaro; basso e piatto
      colora(new THREE.CircleGeometry(0.55, 12).rotateX(-Math.PI / 2).translate(0, 0.06, 0), '#3d3426'),
      colora(new THREE.RingGeometry(0.55, 0.85, 12).rotateX(-Math.PI / 2).translate(0, 0.05, 0), '#5f7335'),
      colora(new THREE.RingGeometry(0.85, 1.1, 12).rotateX(-Math.PI / 2).translate(0, 0.04, 0), '#8c8260'),
    ]);
    const filaSacchi = unisci([scatolaC(3.4, 0.5, 0.9, 0, 0.25, 0, '#ffffff'), scatolaC(2.6, 0.45, 0.8, 0, 0.72, 0, '#ffffff', 0.94)]);
    gruppo.userData.dettagli = { sentieri, crateri, sacchi };   // per le foto
    const tanti = (l) => l.filter(() => casoD() < quanti);
    istanze(chiazza, tanti(sentieri), e => { a_terra(e.x, e.z, e.a, e.r, 0.09); col.set(e.sq === GIAPPONE ? '#8a7b57' : '#b0a07a').offsetHSL(0, 0, (casoD() - 0.5) * 0.05); }, 'sentieri');
    istanze(vecchio, tanti(crateri), e => { a_terra(e.x, e.z, casoD() * 6.28, e.r, 0.12); col.set('#ffffff'); }, 'cratericoperti');
    istanze(filaSacchi, sacchi, e => { a_terra(e.x, e.z, e.a, 1, 0); col.set(e.sq === GIAPPONE ? '#8f845f' : '#a89a74').offsetHSL(0, 0, (casoD() - 0.5) * 0.06); }, 'sacchipista');
  }
  // riparo a U per un aereo parcheggiato: terra e sacchi, 1,8 m, aperto verso la pista (come le rimesse scavate del 1942)
  const riparo = unisci([
    scatolaC(18, 1.8, 1.8, 0, 0.9, -8, '#ffffff', 1), scatolaC(1.8, 1.8, 10, -9, 0.9, -3.5, '#ffffff', 0.92), scatolaC(1.8, 1.8, 10, 9, 0.9, -3.5, '#ffffff', 0.92),
    scatolaC(18.2, 0.35, 2.2, 0, 1.9, -8, '#ffffff', 1.12),   // il bordo di sacchi più chiaro sopra il muro
  ]);
  istanze(riparo, P.ripari, e => { a_terra(e.x, e.z, e.rot + (caso() - 0.5) * 0.1, 1, -0.1); col.set(e.sq === GIAPPONE ? '#8d7f58' : '#a2946c'); }, 'ripari');
  // manica a vento: palo e manica a strisce arancio e bianche che guarda dove va il vento (VENTO.dir, grafica/foglie.js)
  const striscia = (x0, x1, r0, r1, hex) => colora(new THREE.CylinderGeometry(r1, r0, x1 - x0, 8, 1, true).rotateZ(-Math.PI / 2).translate((x0 + x1) / 2, 0, 0), hex);
  const manica = unisci([
    colora(new THREE.CylinderGeometry(0.07, 0.1, 7, 5).translate(0, 3.5, 0), '#b9b6ac'),
    ...[['#e8641e', 0.2, 0.75, 0.52, 0.46], ['#f1eee3', 0.75, 1.3, 0.46, 0.40], ['#e8641e', 1.3, 1.85, 0.40, 0.34], ['#f1eee3', 1.85, 2.4, 0.34, 0.28]]
      .map(([h, a, b, r0, r1], i) => striscia(a, b, r0, r1, h).translate(0, 6.7 - i * 0.07, 0)),
  ]);
  const giroManica = -Math.atan2(VENTO.dir.value.y, VENTO.dir.value.x);
  istanze(manica, P.maniche, e => { a_terra(e.x, e.z, giroManica + (caso() - 0.5) * 0.3); col.set('#ffffff'); }, 'maniche');
  // faro antiaereo: base, tamburo inclinato verso il cielo e la lente chiara
  const inclina = g => g.rotateX(-0.9).translate(0, 1.0, 0);
  const faro = unisci([
    scatolaC(1.6, 0.6, 1.6, 0, 0.3, 0, '#ffffff', 0.6),
    inclina(colora(new THREE.CylinderGeometry(0.75, 0.75, 1.5, 10).translate(0, 0.75, 0), '#ffffff', 0.9)),
    inclina(colora(new THREE.CylinderGeometry(0.62, 0.62, 0.08, 10).translate(0, 1.54, 0), '#e9e2b4')),
  ]);
  istanze(faro, P.fari, e => { a_terra(e.x, e.z, e.a); col.set(e.sq === GIAPPONE ? '#5a5f48' : '#5d6450'); }, 'fari');
  // pali del telefono: palo e traversa; i fili sono un'unica linea (due fili, con la curva che prendono tra un palo e l'altro)
  const pali = P.pali.flat();
  const palo = unisci([colora(new THREE.CylinderGeometry(0.1, 0.14, 8, 5).translate(0, 4, 0), '#ffffff', 0.7), scatolaC(2.2, 0.12, 0.12, 0, 7.5, 0, '#ffffff', 0.6)]);
  istanze(palo, pali.map(([x, z]) => ({ x, z })), e => { a_terra(e.x, e.z, 0); col.set('#5e4a34'); }, 'pali');
  const fili = [];
  for (const linea of P.pali) for (let i = 0; i < linea.length - 1; i++) {
    const [ax, az] = linea[i], [bx, bz] = linea[i + 1], ya = quotaSuolo(mondo, ax, az) + 7.5, yb = quotaSuolo(mondo, bx, bz) + 7.5;
    const lx = bz - az, lz = -(bx - ax), ll = Math.hypot(lx, lz) || 1;
    for (const lato of [-0.9, 0.9]) {
      let p0 = null;
      for (let k = 0; k <= 4; k++) {
        const t = k / 4, X = ax + (bx - ax) * t + lx / ll * lato, Z = az + (bz - az) * t + lz / ll * lato;
        const Y = ya + (yb - ya) * t - 0.7 * 4 * t * (1 - t);   // il filo scende a metà campata
        if (p0) fili.push(...p0, X, Y, Z);
        p0 = [X, Y, Z];
      }
    }
  }
  // recinti: pali bassi ogni 5 m e tre fili di ferro (sempre attorno ai depositi di carburante)
  const pioli = [];
  for (const r of P.recinti) {
    const c = Math.cos(r.rot), si = -Math.sin(r.rot);
    const angoli = [[-r.w / 2, -r.d / 2], [r.w / 2, -r.d / 2], [r.w / 2, r.d / 2], [-r.w / 2, r.d / 2]].map(([u, v]) => [r.x + u * c - v * si, r.z + u * si + v * c]);
    for (let i = 0; i < 4; i++) {
      const [ax, az] = angoli[i], [bx, bz] = angoli[(i + 1) % 4], n = Math.ceil(Math.hypot(bx - ax, bz - az) / 5);
      let precedente = null;
      for (let k = 0; k <= n; k++) {
        const x = ax + (bx - ax) * k / n, z = az + (bz - az) * k / n, y = quotaSuolo(mondo, x, z);
        if (y < 1.2) { precedente = null; continue; }
        if (k < n) pioli.push({ x, z });
        if (precedente) for (const h of [0.55, 1.05, 1.5]) fili.push(precedente[0], precedente[1] + h, precedente[2], x, y + h, z);
        precedente = [x, y, z];
      }
    }
  }
  istanze(colora(new THREE.CylinderGeometry(0.05, 0.07, 1.6, 4).translate(0, 0.8, 0), '#ffffff', 0.8), pioli, e => { a_terra(e.x, e.z, 0); col.set('#6a5a44'); }, 'pioli');
  if (fili.length) {
    const gl = new THREE.BufferGeometry(); gl.setAttribute('position', new THREE.Float32BufferAttribute(fili, 3));
    const linee = new THREE.LineSegments(gl, new THREE.LineBasicMaterial({ color: '#2b2824' }));
    linee.name = 'fili'; linee.userData.senzaOmbra = true;
    gruppo.add(linee);
  }

  // ---- strade: nastri di terra battuta (giapponesi, roccia vulcanica) e di corallo pressato (americane) ----
  // (2/12) Come le strade dei giochi grandi: un nastro unico per ogni strada (le curve si raccordano, prima ogni tratto
  // era un rettangolo a sé, con buchi e sovrapposizioni negli angoli), i bordi che sfumano nel terreno (una fascia
  // trasparente di 2 m per lato, niente più spigolo netto) e una texture con i solchi delle ruote e la polvere.
  const v = [], c = [], uv = [], ind = [];
  const tinta = new THREE.Color();
  const quota = (x, z) => quotaSuolo(mondo, x, z) + 0.25;
  for (const s of P.strade) {
    tinta.set(s.sq === GIAPPONE ? '#7e6d52' : '#cdc3a6');
    // i punti della strada ogni 6 m al massimo, con la quota e se lì la strada c'è (non sulle piste, non in acqua)
    const tutti = [];
    for (let i = 0; i < s.punti.length - 1; i++) {
      const [ax, az] = s.punti[i], [bx, bz] = s.punti[i + 1], L = Math.hypot(bx - ax, bz - az);
      if (L < 1) continue;
      const passi = Math.max(1, Math.ceil(L / 6));
      for (let k = 0; k < passi; k++) tutti.push([ax + (bx - ax) * k / passi, az + (bz - az) * k / passi, k === 0]);
    }
    const ultimo = s.punti[s.punti.length - 1];
    tutti.push([ultimo[0], ultimo[1], true]);
    if (tutti.length < 2) continue;
    for (const t of tutti) { t[3] = quota(t[0], t[1]); t[4] = !vicinoPista(mondo, t[0], t[1], 2) && t[3] > 1.3; }
    // (2/12) sul piano bastano meno punti: si salta avanti fino a 24 m finché la strada resta dritta (i punti
    // nuovi cadono solo sugli angoli), il terreno si scosta meno di 12 cm dalla retta e la strada non si
    // interrompe. Su Midway i triangoli delle strade passano da circa 11 000 a un terzo.
    const pp = [tutti[0]];
    for (let a = 0; a < tutti.length - 1;) {
      let j = a + 1;
      while (j + 1 < tutti.length && j + 1 - a <= 4 && !tutti[j][2] && tutti[j + 1][4] === tutti[a][4]) {
        const b = j + 1;
        let piatto = true;
        for (let m = a + 1; m < b && piatto; m++) piatto = Math.abs(tutti[m][3] - (tutti[a][3] + (tutti[b][3] - tutti[a][3]) * (m - a) / (b - a))) < 0.12 && tutti[m][4] === tutti[a][4];
        if (!piatto) break;
        j = b;
      }
      pp.push(tutti[j]); a = j;
    }
    const mezzo = s.largo / 2, spalla = 2.2;
    let lungo = 0, aperta = false;
    for (let i = 0; i < pp.length; i++) {
      const [x, z] = pp[i];
      // direzione: media dei due tratti vicini (raccordo nelle curve)
      const [px, pz] = pp[Math.max(0, i - 1)], [nx, nz] = pp[Math.min(pp.length - 1, i + 1)];
      let dx = nx - px, dz = nz - pz; const l = Math.hypot(dx, dz) || 1; dx /= l; dz /= l;
      const lx = -dz, lz = dx;
      if (i > 0) lungo += Math.hypot(x - pp[i - 1][0], z - pp[i - 1][1]);
      // niente strada sull'asfalto delle piste né in acqua: lì il nastro si interrompe
      if (!pp[i][4]) { aperta = false; continue; }
      const base = v.length / 3;
      const k2 = 0.93 + h2(Math.round(x), Math.round(z), 5) * 0.1;
      // 4 vertici di traverso: fuori sinistra (trasparente), bordo sinistro, bordo destro, fuori destra
      for (const [off, u, alfa] of [[-mezzo - spalla, -0.3, 0], [-mezzo, 0, 1], [mezzo, 1, 1], [mezzo + spalla, 1.3, 0]]) {
        const X = x + lx * off, Z = z + lz * off;
        v.push(X, quota(X, Z), Z);
        c.push(tinta.r * k2, tinta.g * k2, tinta.b * k2, alfa);
        uv.push(u, lungo / 9);
      }
      if (aperta) for (let q = 0; q < 3; q++) {
        const a = base - 4 + q, b = base + q;
        ind.push(a, b, a + 1, a + 1, b, b + 1);   // in senso antiorario visto dall'alto
      }
      aperta = true;
    }
  }
  if (ind.length) {
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3));
    g.setAttribute('color', new THREE.Float32BufferAttribute(c, 4));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.setIndex(ind);
    g.computeVertexNormals();
    const strade = new THREE.Mesh(g, new THREE.MeshLambertMaterial({ vertexColors: true, map: textureStrada(), transparent: true, depthWrite: false,
      polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 }));
    strade.receiveShadow = true; strade.userData.senzaOmbra = true; strade.name = 'strade';
    strade.renderOrder = -1;   // prima delle altre cose trasparenti (fumo, nuvole)
    gruppo.add(strade);
  }
  fondiMinuti(gruppo, mat);
  for (const o of gruppo.children) if (o.isInstancedMesh) { o.receiveShadow = true; o.computeBoundingSphere(); }
  return gruppo;
}

// (16/12, fluidità) i pezzi minuti e fermi (sacchetti, casse, pali…) erano un InstancedMesh per tipo, cioè una chiamata di disegno per
// tipo (e un'altra per l'ombra). Qui diventano una mesh sola: posizione e colore di ogni copia cotti nei vertici. Stessi triangoli.
// Restano a copie le tende (tante) e i cannoni (la contraerea li legge per indice).
const MINUTI = new Set(['sacchetti', 'casse', 'pioli', 'pali', 'fusti', 'antenne', 'bunker', 'piazzole', 'ripari', 'maniche', 'fari', 'sentieri', 'cratericoperti', 'sacchipista']);
function fondiMinuti(gruppo, mat) {
  const m4 = new THREE.Matrix4(), c = new THREE.Color(), celle = new Map(), vecchi = [], CELLA_M = 1500;   // una mesh per cella: le celle fuori vista non si disegnano
  for (const im of gruppo.children) {
    if (!im.isInstancedMesh || !MINUTI.has(im.name)) continue;
    const base = im.geometry.index ? im.geometry.toNonIndexed() : im.geometry;
    for (let i = 0; i < im.count; i++) {
      const g = new THREE.BufferGeometry();
      for (const k of ['position', 'normal', 'color']) g.setAttribute(k, base.attributes[k].clone());
      im.getMatrixAt(i, m4); g.applyMatrix4(m4);
      if (im.instanceColor) { im.getColorAt(i, c); const col = g.attributes.color; for (let j = 0; j < col.count; j++) col.setXYZ(j, col.getX(j) * c.r, col.getY(j) * c.g, col.getZ(j) * c.b); }
      const k = Math.floor(m4.elements[12] / CELLA_M) + ',' + Math.floor(m4.elements[14] / CELLA_M);
      if (!celle.has(k)) celle.set(k, []);
      celle.get(k).push(g);
    }
    vecchi.push(im);
  }
  for (const im of vecchi) { gruppo.remove(im); im.dispose(); }
  for (const pezzi of celle.values()) {
    const m = new THREE.Mesh(mergeGeometries(pezzi), mat);
    m.name = 'minuti'; m.receiveShadow = true;
    gruppo.add(m);
  }
}

// numeri ripetibili da due interi (per le piccole variazioni di colore delle strade)
function h2(i, j, s) {
  let h = Math.imul(i, 374761393) + Math.imul(j, 668265263) + Math.imul(s, 2246822519);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}

// la texture delle strade (64 × 256, si ripete ogni 9 m): terra battuta chiara, due solchi più scuri dove passano le
// ruote, sassi e chiazze; ai bordi più polvere. Si moltiplica al colore della strada (corallo o terra vulcanica).
function textureStrada() {
  const W = 64, H = 256, cv = document.createElement('canvas'); cv.width = W; cv.height = H;
  const g = cv.getContext('2d'), img = g.createImageData(W, H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const u = x / (W - 1);
    const solco = Math.exp(-((u - 0.3) ** 2) / 0.004) + Math.exp(-((u - 0.7) ** 2) / 0.004);
    const grana = h2(x, y, 3) * 0.5 + h2(x >> 2, y >> 2, 4) * 0.5;
    const bordo = Math.min(u, 1 - u) < 0.12 ? 0.06 : 0;
    const v = 0.95 - solco * 0.16 + (grana - 0.5) * 0.16 + bordo;
    const j = (y * W + x) * 4;
    img.data[j] = img.data[j + 1] = img.data[j + 2] = Math.max(0, Math.min(255, v * 255)); img.data[j + 3] = 255;
  }
  g.putImageData(img, 0, 0);
  const t = new THREE.CanvasTexture(cv);
  t.wrapT = THREE.RepeatWrapping; t.wrapS = THREE.ClampToEdgeWrapping; t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4;
  return t;
}

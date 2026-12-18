// Aurora Squadron: Pacific 1942 — il traffico attorno alla portaerei (16/12, regole 65; reintrodotto il 18/12, «PO», ottava parte): solo
// grafica, nessun effetto sulla simulazione, tutto dall'orologio del disegno e dalla posa della nave. Sono aerei VERI (il modello
// del caccia, F4U o Zero, scelto da nemici3d.js): qui si decidono solo posizione, rotta e carrello (`cv`, lo stesso `car`/`agl` che
// la sim/cervello.js dà agli aerei della partita: ruote giù sul ponte, in catapulta e in finale, su in volo). Tre caccia fanno lo stesso giro, sfasati di un terzo:
//   1. decollo dalla catapulta (0 → 45 m/s in 2,2 s; sulla portaerei giapponese, senza catapulta, una corsa libera di 11 s) e corsa del ponte;
//   2. salita dritta davanti alla prua per 500 m, poi virata a sinistra di 180° (raggio 800 m) che porta sul lato di sinistra;
//   3. sottovento: rotta opposta a quella della nave, 1,6 km a sinistra, in discesa;
//   4. seconda virata a sinistra di 180° che rimette in linea con la pista, 1500 m a poppa del punto di tocco, e avvicinamento a 3,5°;
//   5. tocco al cavo 3, frenata in 1,6 s e fermo; dopo 5 s rulla in avanti fino a uno degli ascensori dipinti sul ponte (nell'americana il
//      secondo quadrato, davanti all'isola) e scende (non c'è più niente che lo faccia sparire in mezzo al ponte); poi risale, rulla
//      indietro fino alla catapulta, si gira col muso verso prua e riparte.
// Niente comparse a distanza: il giro è un percorso unico, chi decolla si lega al circuito e chi atterra ne esce. (16/12) Se chi gioca è in finale o sul ponte chi sta per scendere aspetta in volo (cerchio a destra a 300 m, un gradino di quota per aereo) e chi è sul ponte aspetta sotto coperta; mai sparizioni in aria. Tutto è nelle coordinate della nave (X a dritta, Z verso poppa) e si porta in quelle del mondo a ogni fotogramma.
import { PORTAEREI, naveInMondo, naveLocale } from '../sim/mondo.js';
import { USA, GIAPPONE } from '../squadre.js';
import { PISTA } from '../sim/pista.js';

// DECK_ALT: la quota del centro dell'aereo sul ponte a ruote posate, quella della sim (PISTA.altRuote): nemici3d.js, col carrello giù,
// ci aggiunge da solo la differenza col modello (giuBase) finché `cv.agl` è bassa, così le ruote stanno sul ponte vero
const R = 800, VA = 68, LF = 1500, LC = 500, G = 9.81, DECK_ALT = PISTA.altRuote, RUOTE_SU = 130;
const mk = (id, squadra) => ({ id, vivo: 1, squadra, x: 0, y: 0, z: 0, ox: 0, oy: 0, oz: 0, fx: 0, fy: 0, fz: -1, bancata: 0, v: 0, visibile: false, suPonte: false, cv: { car: 0, agl: 0 } });
const lisc = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

export function creaTraffico({ giap = false } = {}) {
  const [aX, aZ] = PORTAEREI.pista.a, [bX, bZ] = PORTAEREI.pista.b, L = Math.hypot(bX - aX, bZ - aZ), uX = (bX - aX) / L, uZ = (bZ - aZ) / L;
  const lX = uZ, lZ = -uX;                                   // a sinistra (in carta, con Z verso il basso)
  const T = [aX + uX * 66, aZ + uZ * 66];                    // il punto del tocco (cavo 3)
  const B = [aX + uX * L, aZ + uZ * L];                      // la prua della pista
  const P1 = [B[0] + uX * LC, B[1] + uZ * LC];
  const P2 = [P1[0] + 2 * R * lX, P1[1] + 2 * R * lZ];
  const D3 = (L - 66) + LC + LF;                             // sottovento: dalla quota d = (L−66)+LC fino a d = −LF
  const P3 = [P2[0] - uX * D3, P2[1] - uZ * D3];
  const s1 = LC, s2 = Math.PI * R, s3 = D3, s4 = Math.PI * R, s5 = LF, LARIA = s1 + s2 + s3 + s4 + s5;
  // quota sul ponte lungo il percorso (nodi: ℓ, quota)
  const NODI = [[0, DECK_ALT], [s1, 60], [s1 + s2, 380], [s1 + s2 + s3, 300], [s1 + s2 + s3 + s4, LF * 0.0612 + DECK_ALT], [LARIA, DECK_ALT]];
  const quotaSu = l => { for (let i = 1; i < NODI.length; i++) if (l <= NODI[i][0]) { const a = NODI[i - 1], b = NODI[i]; return [a[1] + (b[1] - a[1]) * (l - a[0]) / (b[0] - a[0]), (b[1] - a[1]) / (b[0] - a[0])]; } return [DECK_ALT, 0]; };
  const banc = -Math.atan(VA * VA / (R * G)) / 1.25;        // bancata della virata a regime: a sinistra è negativa
  const lungoPista = d => [aX + uX * d, aZ + uZ * d];
  // il tempo sul ponte dopo il tocco (td, secondi): la corsa d'arresto fino a T0 (fermo sul cavo), la rullata fino all'ascensore (T1),
  // la discesa (TG s) e 5 s sotto coperta (T2: qui chi deve aspettare aspetta), la risalita, la rullata indietro fino alla catapulta (T4),
  // il giro sul posto col muso verso prua (T5) e un secondo di pausa: poi la partenza (TL)
  const dFermo = 66 + 0.5 * VA * 1.62;                       // dove si ferma dopo il cavo 3 (frenata in 1,62 s)
  const SF = lungoPista(dFermo), C0 = lungoPista(10);        // il punto d'arresto e l'inizio della corsa di catapulta
  // l'ascensore: sull'americana il secondo dei quattro quadrati dipinti sul ponte (X 7,5, Z −27: davanti all'isola, il primo ha già il
  // pozzo vero di vita-ponte.js); sulla giapponese, senza quadrati dipinti, un punto sulla linea 45 m più avanti
  const EL = giap ? lungoPista(dFermo + 45) : [7.5, -27], PASSO = giap ? null : lungoPista(dFermo + 12);
  const USCITA = giap ? [SF, EL] : [SF, PASSO, EL], INGRESSO = giap ? [EL, C0] : [EL, PASSO, C0];
  const lungo = pts => { const c = [0]; for (let i = 1; i < pts.length; i++) c.push(c[i - 1] + Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1])); return c; };
  const cU = lungo(USCITA), cI = lungo(INGRESSO), LU = cU[cU.length - 1], LI = cI[cI.length - 1];
  const AC = 45 / 2.2, FINE = L - 10 - 0.5 * AC * 2.2 * 2.2, TFINE = (-45 + Math.sqrt(45 * 45 + 8 * FINE)) / 4;
  const RUN = giap ? Math.sqrt((L - 10) / 1.5) : 2.2 + TFINE;   // la partenza dura fino a che l'aereo lascia la prua
  const TG = 3, T0 = 5, T1 = T0 + LU / 5, T2 = T1 + TG + 5, T3 = T2 + TG, T4 = T3 + LI / 7, T5 = T4 + 2.5, TL = T5 + 1;
  const TPONTE = TL + RUN, TARIA = LARIA / VA, TLAP = TARIA + TPONTE;
  const H = s1 + s2 + s3;                                    // fine del sottovento: qui chi non può scendere aspetta
  const aerei = [0, 1, 2].map(k => mk(7000 + k, giap ? GIAPPONE : USA));   // sulla portaerei giapponese sono Zero, con la tinta della squadra giapponese
  // lo stato di ogni aereo (modo 'a' = in volo sul giro, 'o' = in attesa, 'p' = sul ponte), avanza ogni fotogramma
  let stato = null, ultimo = 0;
  const inizia = tempo => { stato = aerei.map((_, k) => { const lap = (tempo + k * TLAP / 3) % TLAP; return lap < TARIA ? { m: 'a', l: lap * VA, f: 0, td: 0 } : { m: 'p', l: 0, f: 0, td: lap - TARIA }; }); ultimo = tempo; };

  const metti = (a, x, y, z, fx, fy, fz, bancata) => { a.x = a.ox = x; a.y = a.oy = y; a.z = a.oz = z; a.fx = fx; a.fy = fy; a.fz = fz; a.bancata = bancata; a.visibile = true; };
  // il carrello di questo fotogramma (`gia`: ruote giù o su): la stessa coppia che la sim dà agli aerei della partita (carrelloDi, agl
  // = quota dal suolo per la sfumatura delle ruote): nemici3d.js ne ricava la copia col carrello e la alza di quanto serve
  const ruote = (a, gia, h) => { a.cv.car = gia ? 1 : 0; a.cv.agl = Math.max(DECK_ALT, h); };
  // una posa nella nave: (X, Z) locali, quota sul ponte, direzione locale (hx, hz), pendenza. Il mare mosso (regole 130) alza,
  // abbassa e inclina il ponte (beccheggio e rollio): chi è sul ponte o appena sopra lo segue, e la sfumatura si spegne entro 40 m
  // di quota, perché a un chilometro dalla nave l'inclinazione del ponte non c'entra più
  function posa(a, X, Z, h, hx, hz, pen, bancata, gia = false) {
    const [x, z] = naveInMondo(X, Z), c = Math.cos(PORTAEREI.psi), s = Math.sin(PORTAEREI.psi), n = Math.hypot(1, pen);
    const segue = 1 - lisc(0, 40, h), inclina = segue * (-Math.max(-140, Math.min(140, Z)) * Math.sin(PORTAEREI.beccheggio) + Math.max(-40, Math.min(40, X)) * Math.sin(PORTAEREI.rollio));
    metti(a, x, PORTAEREI.quota + PORTAEREI.alza + inclina + h, z, (hx * c + hz * s) / n, pen / n, (-hx * s + hz * c) / n, bancata);
    ruote(a, gia, h);
  }
  // la pendenza del ponte lungo la pista con mare mosso (stessa formula di quotaPonte, derivata lungo la rotta u)
  const pendePonte = () => -uZ * Math.sin(PORTAEREI.beccheggio) + uX * Math.sin(PORTAEREI.rollio);
  // un punto a `s` metri lungo la poligonale `pts` (cumulate `c`) e il verso di marcia: tra due punti a ±6 m, così nelle svolte il muso
  // gira piano invece di scattare
  const sulPercorso = (pts, c, s) => {
    const punto = x => {
      x = Math.max(0, Math.min(c[c.length - 1], x));
      let i = 1; while (i < c.length - 1 && x > c[i]) i++;
      const f = (x - c[i - 1]) / ((c[i] - c[i - 1]) || 1);
      return [pts[i - 1][0] + (pts[i][0] - pts[i - 1][0]) * f, pts[i - 1][1] + (pts[i][1] - pts[i - 1][1]) * f];
    };
    const p0 = punto(s - 6), p1 = punto(s + 6), q = punto(s), d = Math.hypot(p1[0] - p0[0], p1[1] - p0[1]) || 1;
    return [q[0], q[1], (p1[0] - p0[0]) / d, (p1[1] - p0[1]) / d];
  };
  function ponte(a, td) {
    if (td < T0) {   // la corsa d'arresto e il fermo sul cavo
      const t = Math.min(td, 1.62), d = 66 + VA * t - 0.5 * (VA / 1.62) * t * t, [X, Z] = lungoPista(d);
      posa(a, X, Z, DECK_ALT, uX, uZ, pendePonte(), 0, true);
    } else if (td < T1) {   // rulla in avanti fino all'ascensore
      const [X, Z, hx, hz] = sulPercorso(USCITA, cU, LU * lisc(T0, T1, td));
      posa(a, X, Z, DECK_ALT, hx, hz, pendePonte(), 0, true);
    } else if (td < T2) {   // scende con l'ascensore (sotto il ponte non si vede più)
      const g = lisc(T1, T1 + TG, td);
      if (g < 1) { const [X, Z, hx, hz] = sulPercorso(USCITA, cU, LU); posa(a, X, Z, DECK_ALT - 9 * g, hx, hz, pendePonte(), 0, true); }
    } else if (td < T3) {   // risale (qui, a T2, chi deve aspettare aspetta: vedi aggiorna)
      const g = lisc(T2, T3, td);
      if (g > 0) { const [X, Z, hx, hz] = sulPercorso(INGRESSO, cI, 0); posa(a, X, Z, DECK_ALT - 9 * (1 - g), hx, hz, pendePonte(), 0, true); }
    } else if (td < T4) {   // rulla indietro (muso a poppa) fino alla catapulta
      const [X, Z, hx, hz] = sulPercorso(INGRESSO, cI, LI * lisc(T3, T4, td));
      posa(a, X, Z, DECK_ALT, hx, hz, pendePonte(), 0, true);
    } else if (td < TL) {   // gira sul posto fino ad avere il muso verso prua, poi aspetta il via
      const [X, Z, hx, hz] = sulPercorso(INGRESSO, cI, LI), f = lisc(T4, T5, td), c = Math.cos(Math.PI * f), s = Math.sin(Math.PI * f);
      posa(a, X, Z, DECK_ALT, hx * c + lX * s, hz * c + lZ * s, pendePonte(), 0, true);   // dal verso di marcia (poppa) a −quello (prua), per il lato sinistro
    } else {   // la catapulta (o la corsa libera sul ponte giapponese)
      const t = td - TL;
      let d = 10;
      if (giap) d = 10 + 1.5 * t * t;
      else { const tc = Math.min(t, 2.2), dopo = Math.max(0, t - 2.2); d = 10 + 0.5 * AC * tc * tc + 45 * dopo + 2 * dopo * dopo; }
      const [X, Z] = lungoPista(Math.min(L, d));
      posa(a, X, Z, DECK_ALT, uX, uZ, pendePonte(), 0, true);
    }
  }
  // l'attesa: un cerchio a destra (lontano dalla nave) sul punto in cui finisce il sottovento, a 300 m più un gradino per aereo
  function orbita(a, f, k) {
    const sn = Math.sin(f), cs = Math.cos(f), fine = Math.min(lisc(0, 0.8, f), lisc(2 * Math.PI, 2 * Math.PI - 0.8, f));
    posa(a, P3[0] + R * (-uX * sn + lX * (1 - cs)), P3[1] + R * (-uZ * sn + lZ * (1 - cs)), quotaSu(H)[0] + 35 * k * fine,
      -uX * cs + lX * sn, -uZ * cs + lZ * sn, 0, -banc * Math.min(1, f / 0.4, (2 * Math.PI - f) / 0.4));
  }
  // carrello: giù nel primo tratto dopo la prua (appena staccati, anche dopo un riattacco) e dalla metà della seconda virata fino al tocco
  const ruoteGiu = l => l < RUOTE_SU || l > LARIA - LF - s4 / 2;
  function aria(a, l, ex = 0) {
    let [h, pen] = quotaSu(l);
    const gia = ruoteGiu(l);
    if (ex && l < s1) { h += ex * (1 - l / s1); pen -= ex / s1; }   // dopo il riattacco: la quota in più si scioglie lungo la salita
    if (l < s1) { posa(a, B[0] + uX * l, B[1] + uZ * l, h, uX, uZ, pen, 0, gia); return; }
    let r = l - s1;
    if (r < s2) {   // virata a sinistra attorno alla prua: da P1 con rotta u
      const f = r / R, sn = Math.sin(f), cs = Math.cos(f), hx = uX * cs + lX * sn, hz = uZ * cs + lZ * sn;
      posa(a, P1[0] + R * (uX * sn + lX * (1 - cs)), P1[1] + R * (uZ * sn + lZ * (1 - cs)), h, hx, hz, pen, banc * Math.min(1, f / 0.4, (Math.PI - f) / 0.4), gia); return;
    }
    r -= s2;
    if (r < s3) { posa(a, P2[0] - uX * r, P2[1] - uZ * r, h, -uX, -uZ, pen, 0, gia); return; }
    r -= s3;
    if (r < s4) {   // seconda virata a sinistra: da P3 con rotta −u, ci si rimette sulla linea della pista
      const f = r / R, sn = Math.sin(f), cs = Math.cos(f), hx = -uX * cs - lX * sn, hz = -uZ * cs - lZ * sn;
      posa(a, P3[0] + R * (-uX * sn - lX * (1 - cs)), P3[1] + R * (-uZ * sn - lZ * (1 - cs)), h, hx, hz, pen, banc * Math.min(1, f / 0.4, (Math.PI - f) / 0.4), gia); return;
    }
    r -= s4;
    const P0 = [T[0] - uX * LF, T[1] - uZ * LF];
    posa(a, P0[0] + uX * r, P0[1] + uZ * r, h, uX, uZ, pen, 0, gia);
  }
  return {
    giap,
    // `s` la partita, `tempo` secondi del disegno, `v` l'indice del modello: ritorna gli aerei da disegnare
    aggiorna(s, tempo, vModello) {
      const p = s.pos, [X, Z] = naveLocale(p[0], p[2]);
      for (const a of aerei) { a.visibile = false; a.v = vModello; }
      if (!stato || tempo < ultimo || tempo - ultimo > 5) inizia(tempo);
      if (Math.hypot(p[0] - PORTAEREI.x, p[2] - PORTAEREI.z) > 14000) { ultimo = tempo; return []; }
      // chi gioca è in finale (a poppa, entro 4,2 km) o sul ponte, o è vicino alla nave: nessun aereo parte, e chi arriva aspetta in volo
      const dietro = (X - aX) * uX + (Z - aZ) * uZ, lato = -(X - aX) * uZ + (Z - aZ) * uX, alto = p[1] - (PORTAEREI.quota + PORTAEREI.alza);
      const occupato = (Math.abs(lato) < 450 && dietro > -4200 && dietro < 330 && alto < 450) || (dietro > -50 && dietro < L + 50 && Math.abs(lato) < 60 && alto < 60);
      const sulLinea = Math.abs(lato) < 250 && alto < 450 && dietro > -2500 && dietro < 150;
      const vicino = Math.hypot(p[0] - PORTAEREI.x, p[2] - PORTAEREI.z) < 700 && alto < 300;
      const arrivo = Math.abs(lato) < 900 && dietro > -7500 && dietro < 330 && alto < 600;   // più largo: chi arriva deve avere il tempo di scendere prima
      // chi sta sulla discesa, a meno di 1400 m dopo la fine del sottovento, ha davanti un aereo: chi segue aspetta
      const davanti = () => stato.some(q => q.m === 'a' && q.l > H && q.l < H + 1400);
      const dt = tempo - ultimo; ultimo = tempo;
      for (let n = Math.ceil(dt / 0.25), i = 0; i < n; i++) {
        const h = dt / n;
        stato.forEach(q => {
          if (q.m === 'r') {   // riattacco: dritto sopra il ponte, in salita, poi si rimette nel giro alla prua
            q.d += VA * h;
            if (q.d >= L) { q.m = 'a'; q.l = 0; q.ex = q.h1 - quotaSu(0)[0]; }
          } else if (q.m === 'a') {
            const vecchio = q.l; q.l += VA * h;
            // chi è in finale e ha chi gioca dietro a meno di 1,5 km, in linea con la pista, vola via: wave off
            if (q.l > LARIA - LF && q.l < LARIA - 60 && sulLinea) {
              const d = 66 - (LARIA - q.l);
              if (d > dietro && d - dietro < 1500) { q.m = 'r'; q.d = d; q.h0 = quotaSu(q.l)[0]; q.h1 = 70; q.ex = 0; }
            }
            if (q.m !== 'a') return;
            if (vecchio < H && q.l >= H && (arrivo || davanti())) { q.m = 'o'; q.f = 0; q.l = H; }
            else if (q.l >= LARIA) { q.m = 'p'; q.td = 0; q.l = 0; }
          } else if (q.m === 'o') {
            q.f += VA / R * h;
            if (q.f >= 2 * Math.PI) { if (!arrivo && !davanti()) { q.m = 'a'; q.l = H; q.f = 0; } else q.f -= 2 * Math.PI; }
          } else {
            q.td += h;
            // sotto coperta aspetta finché il ponte è libero: chi gioca non è in finale o sul ponte, nessun aereo del giro sta per scendere (a
            // meno di 50 s dal tocco: la rullata dalla catapulta alla partenza ne dura meno) o è sulla corsia (appena fermato dal cavo, in
            // rullata verso l'ascensore, già risalito) e nessun altro sta risalendo prima di lui
            if (q.td >= T2 && q.td < T2 + 1 && (occupato || vicino || stato.some(x => x !== q && ((x.m === 'a' && x.l > LARIA - 50 * VA) || (x.m === 'p' && (x.td < T1 + TG || x.td > T2)))))) q.td = T2;
            if (q.td >= TPONTE) { q.m = 'a'; q.l = 0; }
          }
        });
      }
      stato.forEach((q, k) => {
        const a = aerei[k]; a.suPonte = q.m === 'p';   // (per le prove: sul ponte, a terra)
        if (q.m === 'a') aria(a, q.l, q.ex); else if (q.m === 'r') { const f = Math.min(1, Math.max(0, (q.d - (66 - 600)) / (L - 66 + 600))), hh = q.h0 + (q.h1 - q.h0) * f * f * (3 - 2 * f), [X, Z] = lungoPista(q.d); posa(a, X, Z, hh, uX, uZ, (q.h1 - q.h0) / (L - 66 + 600) * 1.5, 0, true); } else if (q.m === 'o') orbita(a, q.f, k); else ponte(a, q.td);
      });
      return aerei.filter(a => a.visibile);
    },
    giro: TLAP, lunghezzaAria: LARIA,
  };
}

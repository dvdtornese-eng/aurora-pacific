// Aurora Squadron: Pacific 1942 — il traffico attorno alla portaerei (16/12, regole 65): solo grafica, nessun effetto sulla
// simulazione, tutto dall'orologio del disegno e dalla posa della nave. Tre caccia fanno lo stesso giro, sfasati di un terzo:
//   1. decollo dalla catapulta (0 → 45 m/s in 2,2 s; sulla portaerei giapponese, senza catapulta, una corsa libera di 11 s) e corsa del ponte;
//   2. salita dritta davanti alla prua per 500 m, poi virata a sinistra di 180° (raggio 800 m) che porta sul lato di sinistra;
//   3. sottovento: rotta opposta a quella della nave, 1,6 km a sinistra, in discesa;
//   4. seconda virata a sinistra di 180° che rimette in linea con la pista, 1500 m a poppa del punto di tocco, e avvicinamento a 3,5°;
//   5. tocco al cavo 3, frenata in 1,6 s e fermo; dopo 5 s l'aereo sparisce (va sotto), ricompare 4 s dopo alla catapulta e riparte.
// Niente comparse a distanza: il giro è un percorso unico, chi decolla si lega al circuito e chi atterra ne esce. (16/12) Se chi gioca è in finale o sul ponte chi sta per scendere aspetta in volo (cerchio a destra a 300 m, un gradino di quota per aereo) e chi è sul ponte aspetta sotto coperta; mai sparizioni in aria. Tutto è nelle coordinate della nave (X a dritta, Z verso poppa) e si porta in quelle del mondo a ogni fotogramma.
import { PORTAEREI, naveInMondo, naveLocale } from '../sim/mondo.js';
import { USA } from '../squadre.js';

const R = 800, VA = 68, LF = 1500, LC = 500, G = 9.81, DECK_ALT = 2.44;
const mk = id => ({ id, vivo: 1, squadra: USA, x: 0, y: 0, z: 0, ox: 0, oy: 0, oz: 0, fx: 0, fy: 0, fz: -1, bancata: 0, v: 0, visibile: false });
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
  // il tempo sul ponte dopo il tocco: fermo visibile fino a 5 s, nascosto fino a 9, alla catapulta fino a 12, poi la partenza
  const AC = 45 / 2.2, FINE = L - 10 - 0.5 * AC * 2.2 * 2.2, TFINE = (-45 + Math.sqrt(45 * 45 + 8 * FINE)) / 4;
  const RUN = giap ? Math.sqrt((L - 10) / 1.5) : 2.2 + TFINE;   // la partenza dura fino a che l'aereo lascia la prua
  const TPONTE = 12 + RUN, TARIA = LARIA / VA, TLAP = TARIA + TPONTE;
  const H = s1 + s2 + s3;                                    // fine del sottovento: qui chi non può scendere aspetta
  const aerei = [0, 1, 2].map(k => mk(7000 + k));
  // lo stato di ogni aereo (modo 'a' = in volo sul giro, 'o' = in attesa, 'p' = sul ponte), avanza ogni fotogramma
  let stato = null, ultimo = 0;
  const inizia = tempo => { stato = aerei.map((_, k) => { const lap = (tempo + k * TLAP / 3) % TLAP; return lap < TARIA ? { m: 'a', l: lap * VA, f: 0, td: 0 } : { m: 'p', l: 0, f: 0, td: lap - TARIA }; }); ultimo = tempo; };

  const metti = (a, x, y, z, fx, fy, fz, bancata) => { a.x = a.ox = x; a.y = a.oy = y; a.z = a.oz = z; a.fx = fx; a.fy = fy; a.fz = fz; a.bancata = bancata; a.visibile = true; };
  // una posa nella nave: (X, Z) locali, quota sul ponte, direzione locale (hx, hz), pendenza
  function posa(a, X, Z, h, hx, hz, pen, bancata) {
    const [x, z] = naveInMondo(X, Z), c = Math.cos(PORTAEREI.psi), s = Math.sin(PORTAEREI.psi), n = Math.hypot(1, pen);
    metti(a, x, PORTAEREI.quota + PORTAEREI.alza + h, z, (hx * c + hz * s) / n, pen / n, (-hx * s + hz * c) / n, bancata);
  }
  const lungoPista = d => [aX + uX * d, aZ + uZ * d];
  function ponte(a, td) {
    if (td < 5) {
      const t = Math.min(td, 1.62), d = 66 + VA * t - 0.5 * (VA / 1.62) * t * t, [X, Z] = lungoPista(d);
      posa(a, X, Z, DECK_ALT, uX, uZ, 0, 0);
    } else if (td < 8) {   // fermo sul cavo, poi scende con l'ascensore: niente sparizioni
      const [X, Z] = lungoPista(66 + 0.5 * VA * 1.62);
      posa(a, X, Z, DECK_ALT - 9 * lisc(5, 8, td), uX, uZ, 0, 0);
    } else if (td >= 9) {
      const t = td - 12;
      let d = 10;
      if (t >= 0) {
        if (giap) d = 10 + 1.5 * t * t;
        else { const tc = Math.min(t, 2.2), dopo = Math.max(0, t - 2.2); d = 10 + 0.5 * AC * tc * tc + 45 * dopo + 2 * dopo * dopo; }
      }
      const [X, Z] = lungoPista(Math.min(L, d));
      posa(a, X, Z, DECK_ALT - 9 * (1 - lisc(9, 11, td)), uX, uZ, 0, 0);   // sale dall'ascensore alla catapulta
    }
  }
  // l'attesa: un cerchio a destra (lontano dalla nave) sul punto in cui finisce il sottovento, a 300 m più un gradino per aereo
  function orbita(a, f, k) {
    const sn = Math.sin(f), cs = Math.cos(f), fine = Math.min(lisc(0, 0.8, f), lisc(2 * Math.PI, 2 * Math.PI - 0.8, f));
    posa(a, P3[0] + R * (-uX * sn + lX * (1 - cs)), P3[1] + R * (-uZ * sn + lZ * (1 - cs)), quotaSu(H)[0] + 35 * k * fine,
      -uX * cs + lX * sn, -uZ * cs + lZ * sn, 0, -banc * Math.min(1, f / 0.4, (2 * Math.PI - f) / 0.4));
  }
  function aria(a, l, ex = 0) {
    let [h, pen] = quotaSu(l);
    if (ex && l < s1) { h += ex * (1 - l / s1); pen -= ex / s1; }   // dopo il riattacco: la quota in più si scioglie lungo la salita
    if (l < s1) { posa(a, B[0] + uX * l, B[1] + uZ * l, h, uX, uZ, pen, 0); return; }
    let r = l - s1;
    if (r < s2) {   // virata a sinistra attorno alla prua: da P1 con rotta u
      const f = r / R, sn = Math.sin(f), cs = Math.cos(f), hx = uX * cs + lX * sn, hz = uZ * cs + lZ * sn;
      posa(a, P1[0] + R * (uX * sn + lX * (1 - cs)), P1[1] + R * (uZ * sn + lZ * (1 - cs)), h, hx, hz, pen, banc * Math.min(1, f / 0.4, (Math.PI - f) / 0.4)); return;
    }
    r -= s2;
    if (r < s3) { posa(a, P2[0] - uX * r, P2[1] - uZ * r, h, -uX, -uZ, pen, 0); return; }
    r -= s3;
    if (r < s4) {   // seconda virata a sinistra: da P3 con rotta −u, ci si rimette sulla linea della pista
      const f = r / R, sn = Math.sin(f), cs = Math.cos(f), hx = -uX * cs - lX * sn, hz = -uZ * cs - lZ * sn;
      posa(a, P3[0] + R * (-uX * sn - lX * (1 - cs)), P3[1] + R * (-uZ * sn - lZ * (1 - cs)), h, hx, hz, pen, banc * Math.min(1, f / 0.4, (Math.PI - f) / 0.4)); return;
    }
    r -= s4;
    const P0 = [T[0] - uX * LF, T[1] - uZ * LF];
    posa(a, P0[0] + uX * r, P0[1] + uZ * r, h, uX, uZ, pen, 0);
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
            if (q.td >= 8 && q.td < 9 && (occupato || vicino)) q.td = 8;   // aspetta sotto coperta finché il ponte è libero
            if (q.td >= TPONTE) { q.m = 'a'; q.l = 0; }
          }
        });
      }
      stato.forEach((q, k) => {
        const a = aerei[k];
        if (q.m === 'a') aria(a, q.l, q.ex); else if (q.m === 'r') { const f = Math.min(1, Math.max(0, (q.d - (66 - 600)) / (L - 66 + 600))), hh = q.h0 + (q.h1 - q.h0) * f * f * (3 - 2 * f), [X, Z] = lungoPista(q.d); posa(a, X, Z, hh, uX, uZ, (q.h1 - q.h0) / (L - 66 + 600) * 1.5, 0); } else if (q.m === 'o') orbita(a, q.f, k); else ponte(a, q.td);
      });
      return aerei.filter(a => a.visibile);
    },
    giro: TLAP, lunghezzaAria: LARIA,
  };
}

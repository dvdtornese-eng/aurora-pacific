// Aurora Squadron: Pacific 1942 — il traffico attorno alla portaerei amica (16/12, regole 65): solo grafica, nessun effetto sulla
// simulazione, tutto dall'orologio del disegno e dalla posa della nave. Quattro cose:
//   · il circuito d'attesa: tre caccia della squadriglia che girano a sinistra attorno alla nave (raggio 1600 m, 75 m/s, quote
//     450, 530 e 610 m, a 120° uno dall'altro);
//   · a ogni giro di 100 s un caccia fa l'avvicinamento (3,5°, 60 m/s sul ponte da 2,7 km a poppa), tocca al cavo 3 e si ferma;
//   · subito dopo un altro parte dalla catapulta (0 → 45 m/s in 2,2 s), corre il ponte e sale dritto davanti alla prua;
//   · se chi gioca è in finale o sta sul ponte, l'avvicinamento e la partenza si fermano (non devono incrociare il suo): resta
//     solo il circuito.
// Gli aerei sono oggetti come quelli del `stormo` della simulazione (x, y, z, ox, oy, oz, fx, fy, fz, bancata, id, vivo, squadra):
// nemici3d.js li mette in coda col modello `v` che gli si dà
import { PORTAEREI, naveInMondo, naveLocale } from '../sim/mondo.js';
import { USA } from '../squadre.js';

const R = 1600, VEL = 75, QUOTE = [450, 530, 610], CICLO = 100, TOCCO = 45, PARTE = 55;
const OMEGA = VEL / R;
const mk = id => ({ id, vivo: 1, squadra: USA, x: 0, y: 0, z: 0, ox: 0, oy: 0, oz: 0, fx: 0, fy: 0, fz: -1, bancata: 0, v: 0, visibile: false });

export function creaTraffico(indici) {
  const circuito = [0, 1, 2].map(k => mk(7000 + k)), arrivo = mk(7010), partenza = mk(7011), tutti = [...circuito, arrivo, partenza];
  const metti = (a, x, y, z, fx, fy, fz, bancata) => { a.x = a.ox = x; a.y = a.oy = y; a.z = a.oz = z; a.fx = fx; a.fy = fy; a.fz = fz; a.bancata = bancata; a.visibile = true; };
  // direzione e punti della pista nelle coordinate della nave
  const [aX, aZ] = PORTAEREI.pista.a, [bX, bZ] = PORTAEREI.pista.b, L = Math.hypot(bX - aX, bZ - aZ), uX = (bX - aX) / L, uZ = (bZ - aZ) / L;
  const dirMondo = () => { const c = Math.cos(PORTAEREI.psi), s = Math.sin(PORTAEREI.psi); return [uX * c + uZ * s, -uX * s + uZ * c]; };
  // una posa sulla pista: `d` metri da a lungo la pista (negativi = prima di a), `h` metri sul ponte, pendenza `pen` (salita +)
  function suPista(a, d, h, pen, bancata = 0) {
    const [x, z] = naveInMondo(aX + uX * d, aZ + uZ * d), [dx, dz] = dirMondo(), n = Math.hypot(1, pen);
    metti(a, x, PORTAEREI.quota + PORTAEREI.alza + h, z, dx / n, pen / n, dz / n, bancata);
  }
  return {
    // `s` la partita, `tempo` secondi del disegno, `v` l'indice del modello: ritorna gli aerei da disegnare
    aggiorna(s, tempo, vModello) {
      const p = s.pos, [X, Z] = naveLocale(p[0], p[2]);
      const lontano = Math.hypot(p[0] - PORTAEREI.x, p[2] - PORTAEREI.z) > 12000;
      for (const a of tutti) { a.visibile = false; a.v = vModello; }
      if (lontano) return [];
      // il circuito: gira a sinistra (antiorario visto dall'alto) attorno alla nave; bancata della virata a regime
      const banc = -Math.atan(VEL * VEL / (R * 9.81)) / 1.25;
      circuito.forEach((a, k) => {
        const th = -OMEGA * tempo + k * 2 * Math.PI / 3, c = Math.cos(th), sn = Math.sin(th);
        metti(a, PORTAEREI.x + R * c, PORTAEREI.quota + QUOTE[k] - 25, PORTAEREI.z + R * sn, sn, 0, -c, banc);   // la velocità è (sin th, −cos th): antioraria sulla carta
      });
      // chi gioca è in finale (a poppa, entro 4,2 km) o sul ponte: niente avvicinamento né partenza (dietro: metri lungo la pista da poppa)
      const dietro = (X - aX) * uX + (Z - aZ) * uZ, lato = -(X - aX) * uZ + (Z - aZ) * uX, alto = p[1] - (PORTAEREI.quota + PORTAEREI.alza);
      const libero = !(Math.abs(lato) < 450 && dietro > -4200 && dietro < 330 && alto < 450) && !(dietro > -50 && dietro < L + 50 && Math.abs(lato) < 60 && alto < 60);   // dietro < 0: a poppa
      if (libero) {
        const c = tempo % CICLO;
        if (c < TOCCO + 7) {
          const dc = c - TOCCO;   // < 0: in avvicinamento; ≥ 0: sul ponte
          if (dc < 0) { const m = -dc * 60; suPista(arrivo, 66 - m, 2.4 + 0.0612 * m, -0.0612); }
          else {
            // frenata costante da 60 m/s in 55 m (1,83 s), poi fermo fino a 5 s
            const t = Math.min(dc, 1.83), d = 60 * t - 0.5 * (60 / 1.83) * t * t;
            if (dc < 5) suPista(arrivo, 66 + d, 2.44, 0);
          }
        }
        if (c >= PARTE - 3 && c < CICLO) {
          const t = c - PARTE;   // < 0: fermo alla catapulta
          const aC = 45 / 2.2;
          if (t < 0) suPista(partenza, 10, 2.44, 0);
          else {
            // catapulta, poi sul ponte a 45 → 62 m/s fino alla prua, poi salita a 8° davanti alla nave (nel mondo, non più sulla nave)
            const tc = Math.min(t, 2.2), dCata = 0.5 * aC * tc * tc, dopo = Math.max(0, t - 2.2), fine = L - 10 - 49;
            const dPonte = Math.min(fine, 45 * dopo + 2 * dopo * dopo);
            const tFine = (-45 + Math.sqrt(45 * 45 + 8 * fine)) / 4;   // quando arriva alla prua
            if (t < 2.2 + tFine) suPista(partenza, 10 + dCata + dPonte, 2.44, 0);
            else {
              const ta = t - 2.2 - tFine, [dx, dz] = dirMondo(), sal = Math.min(0.14, 0.05 + 0.02 * ta), n = Math.hypot(1, sal);
              const [x0, z0] = naveInMondo(aX + uX * (10 + dCata + dPonte), aZ + uZ * (10 + dCata + dPonte));
              // dalla prua, a velocità propria (62 m/s, +1,5 m/s ogni secondo): la strada fatta nel mondo, la nave nel frattempo è andata avanti
              const s0 = 62 * ta + 0.75 * ta * ta;
              metti(partenza, x0 + dx * s0 / n, PORTAEREI.quota + PORTAEREI.alza + 2.44 + s0 * sal / n, z0 + dz * s0 / n, dx / n, sal / n, dz / n, 0);
            }
          }
        }
      }
      return tutti.filter(a => a.visibile);
    },
  };
}

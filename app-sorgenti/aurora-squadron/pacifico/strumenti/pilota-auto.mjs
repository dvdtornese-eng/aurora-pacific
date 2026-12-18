// Un pilota automatico da caccia per le prove (non fa parte del gioco): sceglie un bersaglio, lo insegue con anticipo e spara
// quando è nel mirino. Serve a tarare la SOPRAVVIVENZA (tara-sopravvivenza.mjs): `abilita` dice quanto è bravo.
//   abilita: { ogni: passi tra una decisione e l'altra, guadagno: quanto forte tira lo stick, errore: rumore sulla mira (rad),
//             schiva: 1 = usa il pulsante delle manovre quando viene colpito, turbo: 1 = usa il turbo in inseguimento,
//             navi: 1 = va a caccia delle navi (rischioso: i loro cannoni sparano), 0 = le lascia stare }
// Deterministico: il rumore viene da un contatore, non da Math.random.
import { assi, TASTO } from '../src/sim/volo.js';
import { GIAPPONE } from '../src/squadre.js';

export const ABILITA = {
  principiante: { ogni: 20, guadagno: 0.9, errore: 0.10, cono: 0.09, schiva: 0, turbo: 0, turboD: 250, turboY: 0.7, navi: 0 },
  discreto:     { ogni: 4, guadagno: 2.5, errore: 0.03, cono: 0.06, schiva: 1, turbo: 1, turboD: 250, turboY: 0.7, navi: 0 },
  bravo:        { ogni: 2, guadagno: 3, errore: 0.012, cono: 0.045, schiva: 1, turbo: 1, turboD: 150, turboY: 1, navi: 1 },
};
const clamp = (x, a, b) => Math.max(a, Math.min(b, x));

export function creaPilota(ab, segno = 1) {
  const st = { cmd: { sx: 0, sy: 0, b: 0 }, n: 1234567 + segno * 7919, salutePrima: 100, manovraDopo: 0, bers: null };
  const rumore = () => { st.n = (Math.imul(st.n, 1664525) + 1013904223) >>> 0; return st.n / 4294967296 * 2 - 1; };
  // il bersaglio: siluranti > bombardieri > Zero > scorta > navi (quelle solo se non c'è altro nell'aria); il più vicino della classe
  function scegli(s) {
    const classi = [[], [], [], [], []];
    const d2 = o => (o.x - s.pos[0]) ** 2 + (o.y - s.pos[1]) ** 2 + (o.z - s.pos[2]) ** 2;
    for (const a of s.stormo) if (a.vivo && a.squadra === GIAPPONE && a.missione) {
      const A = s.arena, dx = a.x - A.cx, dz = a.z - A.cz;
      if (dx * dx + dz * dz > (A.raggio + A.rientro) ** 2) continue;
      classi[a.siluro ? 0 : a.ruolo === 1 ? 1 : 3].push(a);
    }
    for (const z of s.zeri) if (z.vivo && z.stato !== 3 && z.stato !== 4) classi[2].push(z);
    if (ab.navi) for (const n of s.navi) if (n.vivo && n.squadra === GIAPPONE) classi[4].push(n);
    for (const c of classi) if (c.length) { let m = c[0], dm = d2(m); for (const o of c) { const d = d2(o); if (d < dm) { dm = d; m = o; } } return m; }
    return null;
  }
  return function comando(s) {
    if (s.passo % ab.ogni === 0 || !st.bers || !st.bers.vivo) {
      st.bers = scegli(s);
      const t = st.bers, { F, U, R } = assi(s);
      let sx = 0, sy = 0, fuoco = 0, turbo = 0;
      if (t) {
        const vx = (t.fx || 0) * (t.vel || 0), vy = (t.fy || 0) * (t.vel || 0), vz = (t.fz || 0) * (t.vel || 0);
        let dx = t.x - s.pos[0], dy = (t.y ?? 8) - s.pos[1], dz = t.z - s.pos[2];
        const d = Math.sqrt(dx * dx + dy * dy + dz * dz), tv = d / (s.P.velColpo + s.vel);
        dx += vx * tv; dy += vy * tv; dz += vz * tv;
        const f = dx * F[0] + dy * F[1] + dz * F[2], r = dx * R[0] + dy * R[1] + dz * R[2], u = dx * U[0] + dy * U[1] + dz * U[2];
        let yaw = Math.atan2(r, f), pitch = Math.atan2(u, Math.hypot(f, r));
        // col bersaglio nel mirino si affina sul punto d'anticipo del gioco (s.mira)
        if (s.miraD > 0) {
          const mx = s.mira[0] - s.pos[0], my = s.mira[1] - s.pos[1], mz = s.mira[2] - s.pos[2];
          const mf = mx * F[0] + my * F[1] + mz * F[2], mr = mx * R[0] + my * R[1] + mz * R[2], mu = mx * U[0] + my * U[1] + mz * U[2];
          yaw = Math.atan2(mr, mf); pitch = Math.atan2(mu, Math.hypot(mf, mr));
        }
        yaw += rumore() * ab.errore; pitch += rumore() * ab.errore;
        sx = clamp(Math.round(ab.guadagno * 100 * yaw), -100, 100);
        sy = clamp(Math.round(ab.guadagno * 100 * pitch), -100, 100);
        if (s.miraD > 0 && Math.abs(yaw) < ab.cono && Math.abs(pitch) < ab.cono) fuoco = 1;
        if (ab.turbo && d > ab.turboD && Math.abs(yaw) < ab.turboY && s.carb > 0.3) turbo = 1;
      } else sx = 25;   // niente da inseguire: si gira piano sopra la laguna
      // quota: mai sotto i 350 m (45 contro i siluranti) né sopra i 1700
      const piano = t && t.siluro ? 45 : 350;   // i siluranti volano a pelo d'acqua: ci si scende
      if (s.pos[1] < piano && F[1] < 0.3) sy = clamp(sy + 60, -100, 100);
      // il mare: chi lo vede arrivare (quota fra due secondi sotto i 35 m) tira a fondo; sotto gli 80 m non si picchia
      if (s.pos[1] + F[1] * s.vel * 2 < 35 || s.pos[1] < 22) sy = 100;
      else if (s.pos[1] < 80 && sy < 0) sy = 0;
      if (s.pos[1] > 1700 && F[1] > -0.1) sy = clamp(sy - 60, -100, 100);
      let b = TASTO.FACILE | (fuoco ? TASTO.FUOCO : 0) | (turbo ? TASTO.TURBO : 0);
      if (ab.schiva && s.salute < st.salutePrima - 4 && s.passo >= st.manovraDopo) { b |= TASTO.MANOVRA; st.manovraDopo = s.passo + 200; }
      st.salutePrima = s.salute;
      st.cmd = { sx, sy, b };
    } else st.cmd = { ...st.cmd, b: st.cmd.b & ~TASTO.MANOVRA };   // il pulsante conta solo sul fronte
    return st.cmd;
  };
}

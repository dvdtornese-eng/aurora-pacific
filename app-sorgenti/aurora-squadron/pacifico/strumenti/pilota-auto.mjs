// Un pilota automatico da caccia per le prove (non fa parte del gioco): sceglie un bersaglio, lo insegue con anticipo e spara
// quando è nel mirino. Serve a tarare la SOPRAVVIVENZA (tara-sopravvivenza.mjs): `abilita` dice quanto è bravo.
//   abilita: { ogni: passi tra una decisione e l'altra, guadagno: quanto forte tira lo stick, errore: rumore sulla mira (rad),
//             schiva: 1 = usa il pulsante delle manovre quando viene colpito, turbo: 1 = usa il turbo in inseguimento,
//             navi: 1 = va a caccia delle navi (rischioso: i loro cannoni sparano), 0 = le lascia stare,
//             evita: raggio (m) entro cui tiene lontano l'aereo dalle navi nemiche sveglie (la contraerea pesante arriva a 3400 m):
//             sceglie prima i bersagli fuori da quel raggio e, se ci sta dentro senza un nemico a tiro, vira per allontanarsi }
// Deterministico: il rumore viene da un contatore, non da Math.random.
import { assi, TASTO } from '../src/sim/volo.js';
import { GIAPPONE } from '../src/squadre.js';
import { quotaSolida } from '../src/sim/mondo.js';

export const ABILITA = {
  // terreno (look-ahead m, franco m) e bombe (tolleranza di caduta m, quota di picchiata m) servono solo con le opzioni di creaPilota
  principiante: { ogni: 20, guadagno: 0.9, errore: 0.10, cono: 0.09, schiva: 0, turbo: 0, turboD: 250, turboY: 0.7, navi: 0, vede: 400, franco: 80, tolleranza: 70, picchia: 500, portata: 500, frena: 150, sagoma: 14 },
  discreto:     { ogni: 4, guadagno: 2.5, errore: 0.03, cono: 0.06, schiva: 1, turbo: 1, turboD: 250, turboY: 0.7, navi: 0, vede: 700, franco: 110, tolleranza: 30, picchia: 450, portata: 600, frena: 180, sagoma: 11 },
  bravo:        { ogni: 2, guadagno: 3, errore: 0.012, cono: 0.045, schiva: 1, turbo: 1, turboD: 150, turboY: 1, navi: 0, evita: 3300, vede: 900, franco: 90, tolleranza: 14, picchia: 400, portata: 700, frena: 220, sagoma: 9 },
};
// con l'opzione `caccia` (combattimento aereo vero) i piloti sono più pronti: stick letto più spesso, più forte, meno rumore.
// Misurato con duello.mjs su HORNETS' NEST (8 voli, 150 s, abbattuti): principiante ~1, discreto ~6, bravo ~10.
const CACCIA = { principiante: { ogni: 8, guadagno: 2, errore: 0.06 }, discreto: { ogni: 3, guadagno: 5, errore: 0.02 }, bravo: { ogni: 1, guadagno: 10, errore: 0.005 } };
export const abilita = (nome, caccia = true) => ({ ...ABILITA[nome], ...(caccia ? CACCIA[nome] : {}) });
const clamp = (x, a, b) => Math.max(a, Math.min(b, x));

// opzioni (tutte spente di base, così le tarature fatte prima non cambiano):
//   terreno: true  → guarda avanti e tira su prima di toccare il rilievo (ab.vede metri avanti, ab.franco metri di scarto)
//   terra:  true  → se ci sono batterie costiere vive (s.batterieCosta, sbarco) e nessuno Zero a meno di 1800 m, le attacca con
//                   passaggi in picchiata: avvicina a ab.picchia m sul bersaglio, picchia, sgancia la bomba quando il punto di caduta
//                   calcolato è entro ab.tolleranza (poi i razzi, poi il grappolo), esce verso il mare
export function creaPilota(ab, segno = 1, op = {}) {
  if (op.ab) ab = { ...ab, ...op.ab };   // ritocchi alla bravura (per le prove)
  const st = { terra: null, fuga: -1, sparo: 0, fase: 0, cmd: { sx: 0, sy: 0, b: 0 }, n: 1234567 + segno * 7919, salutePrima: 100, manovraDopo: 0, bers: null };
  const rumore = () => { st.n = (Math.imul(st.n, 1664525) + 1013904223) >>> 0; return st.n / 4294967296 * 2 - 1; };
  // il bersaglio: siluranti > bombardieri > Zero > scorta > navi (quelle solo se non c'è altro nell'aria); il più vicino della classe
  function scegli(s) {
    const classi = [[], [], [], [], []];
    const d2 = o => (o.x - s.pos[0]) ** 2 + (o.y - s.pos[1]) ** 2 + (o.z - s.pos[2]) ** 2;
    for (const a of s.stormo) if (a.vivo && a.squadra === GIAPPONE && a.missione) {
      const A = s.arena, dx = a.x - A.cx, dz = a.z - A.cz;
      if (!op.caccia && dx * dx + dz * dz > (A.raggio + A.rientro) ** 2) continue;   // caccia: si va incontro agli attaccanti anche fuori dall'arena
      classi[a.siluro ? 0 : a.ruolo === 1 ? 1 : 3].push(a);
    }
    for (const z of s.zeri) if (z.vivo && z.stato !== 3 && z.stato !== 4) classi[2].push(z);
    if (ab.navi) for (const n of s.navi) if (n.vivo && n.squadra === GIAPPONE) classi[4].push(n);
    // chi sta lontano dalle navi sveglie si sceglie per primo; se non c'è altro, anche gli altri
    const sveglie = ab.evita ? s.navi.filter(n => n.vivo && n.squadra === GIAPPONE) : [];
    const fuori = o => !sveglie.some(n => (n.x - o.x) ** 2 + (n.z - o.z) ** 2 < ab.evita * ab.evita);
    if (sveglie.length) { const lontani = classi.map(c => c.filter(fuori)); if (lontani.some((c, i) => i < 4 && c.length)) for (let i = 0; i < 4; i++) classi[i] = lontani[i]; }
    for (const c of classi) if (c.length) { let m = c[0], dm = d2(m); for (const o of c) { const d = d2(o); if (d < dm) { dm = d; m = o; } } return m; }
    return null;
  }
  // il bersaglio a terra o in mare più vicino che la missione chiede (batterie costiere, aerei e mezzi a terra, cannoni, navi),
  // se non ci sono Zero a meno di 1800 m
  function scegliTerra(s) {
    for (const z of s.zeri) if (z.vivo && z.stato !== 3 && z.stato !== 4 && (z.x - s.pos[0]) ** 2 + (z.z - s.pos[2]) ** 2 < 1800 * 1800) return null;
    const ob = s.mis ? s.mis.def.obiettivi.map(o => o.tipo) : [];
    const c = [];
    if (s.batterieCosta) for (const b of s.batterieCosta) if (b.vivo) c.push(b);
    if (ob.includes('terra') || ob.includes('aerei')) { for (const a of s.aTerra) if (a.vivo && a.squadra === GIAPPONE) c.push(a); if (ob.includes('terra')) for (const m of s.mezzi) if (m.vivo && m.squadra === GIAPPONE) c.push(m); }
    if (ob.includes('cannoni')) for (const g of s.contraerea) if (g.vivo) c.push(g);
    if (ob.includes('navi')) for (const n of s.navi) if (n.vivo && n.squadra === GIAPPONE) c.push(n);
    if (ob.includes('portaerei')) for (const n of s.navi) if (n.vivo && n.squadra === GIAPPONE && n.tipo === 0) c.push(n);
    let m = null, dm = Infinity;
    for (const b of c) { const d = (b.x - s.pos[0]) ** 2 + (b.z - s.pos[2]) ** 2; if (d < dm) { dm = d; m = b; } }
    return m;
  }
  // dove puntare: lontano, un punto alto sopra il bersaglio; vicino, il bersaglio; dopo il passaggio (o con la fuga attiva), via verso il mare
  function puntoTerra(s, b, F) {
    const dx = s.pos[0] - b.x, dz = s.pos[2] - b.z, D = Math.hypot(dx, dz) || 1;
    // caccia: dopo un passaggio ci si allontana finché non si è a 2600 m, così il prossimo è una picchiata in linea e non un giro stretto sopra il bersaglio
    if (op.caccia) { if (s.passo < st.fuga || D < 350) st.salida = true; else if (D > (op.salida || 600)) st.salida = false; if (st.salida) return { x: b.x + dx / D * 4000, y: Math.max(s.pos[1], (b.y ?? 8) + 700), z: b.z + dz / D * 4000 }; }
    if (s.passo < st.fuga || D < 350) { if (D < 350 && s.passo >= st.fuga) st.fuga = s.passo + 360; return { x: b.x + dx / D * 4000, y: Math.max(s.pos[1], (b.y ?? 8) + 700), z: b.z + dz / D * 4000 }; }
    if (D > 2300) return { x: b.x, y: (b.y ?? 8) + ab.picchia + 200, z: b.z };
    return { x: b.x, y: b.y ?? 8, z: b.z };
  }
  // guarda avanti lungo il muso: se il rilievo sale sopra la traiettoria (con un franco) tira su, tanto più forte quanto è vicino
  function evitaTerreno(s, F) {
    const fx = F[0], fz = F[2], fy = F[1];
    const h = Math.hypot(fx, fz) || 1;
    for (let d = 60; d <= ab.vede; d += 60) {
      const g = quotaSolida(s.terreno, s.pos[0] + fx / h * d * h, s.pos[2] + fz / h * d * h);
      if (s.pos[1] + fy * d < g + ab.franco) return d < ab.vede * 0.5 ? 100 : 70;
    }
    const sotto = s.pos[1] - quotaSolida(s.terreno, s.pos[0], s.pos[2]);
    return sotto < ab.franco && fy < 0.2 ? 100 : 0;
  }
  // il punto in cui cadrebbe la bomba (o il razzo) lasciata adesso, contro la batteria: se è abbastanza vicino, si preme il tasto
  function rilascio(s) {
    const b = st.terra; if (!b || !s.ord || s.carrello || s.passo < s.ordPronto) return;
    const { F } = assi(s);
    const caduta = (x0, y0, z0, vx, vy, vz, g) => {   // quando arriva alla quota del bersaglio: punto (x, z)
      const a = 0.5 * g, c = y0 - (b.y ?? 8), disc = vy * vy + 4 * a * c; if (disc < 0) return null;
      const tt = (vy + Math.sqrt(disc)) / (2 * a), mx = (b.x - (b.ox ?? b.x)) * 60, mz = (b.z - (b.oz ?? b.z)) * 60;   // il bersaglio che si muove: dove sarà
      return [x0 + vx * tt - mx * tt, z0 + vz * tt - mz * tt];
    };
    const D = Math.hypot(b.x - s.pos[0], b.z - s.pos[2]);
    const tol = ab.tolleranza + (op.caccia && s.navi.includes(b) ? 30 : 0);   // una nave è lunga: ci si accontenta di cadere sullo scafo
    if (s.ord.b > 0 || s.ord.g > 0) {
      const p = caduta(s.pos[0], s.pos[1] - 2.5, s.pos[2], s.dir[0] * s.vel, s.dir[1] * s.vel, s.dir[2] * s.vel, 9.8);
      if (p && Math.hypot(p[0] - b.x, p[1] - b.z) < tol && D < 1500 && s.pos[1] - (b.y ?? 8) > 90 && s.pos[1] - (b.y ?? 8) < 800) { st.sparo = s.ord.b > 0 ? TASTO.BOMBA : TASTO.GRAPPOLO; st.fuga = s.passo + 300; return; }
    }
    if (s.ord.r >= 2 && D > 300 && D < (op.caccia ? 1200 : 900) && s.pos[1] - (b.y ?? 8) < (op.caccia ? 600 : 450)) {
      const v = 380 + s.vel, p = caduta(s.pos[0], s.pos[1] - 0.6, s.pos[2], F[0] * v, F[1] * v, F[2] * v, 3.5);
      if (p && Math.hypot(p[0] - b.x, p[1] - b.z) < tol * (op.caccia ? 1.2 : 0.5)) { st.sparo = TASTO.RAZZI; st.fuga = s.passo + 240; }
    }
  }
  return function comando(s) {
    if (s.passo % ab.ogni === 0 || !st.bers || !st.bers.vivo) {
      st.bers = scegli(s);
      st.terra = op.terra ? scegliTerra(s) : null;
      const t = st.terra || st.bers, { F, U, R } = assi(s);
      let sx = 0, sy = 0, fuoco = 0, turbo = 0, freno = 0;
      if (t) {
        const vx = (t.fx || 0) * (t.vel || 0), vy = (t.fy || 0) * (t.vel || 0), vz = (t.fz || 0) * (t.vel || 0);
        const P = st.terra ? puntoTerra(s, t, F) : t;
        let dx = P.x - s.pos[0], dy = (P.y ?? 8) - s.pos[1], dz = P.z - s.pos[2];
        const d = Math.sqrt(dx * dx + dy * dy + dz * dz), tv = d / (s.P.velColpo + s.vel);
        dx += vx * tv; dy += vy * tv; dz += vz * tv;
        const f = dx * F[0] + dy * F[1] + dz * F[2], r = dx * R[0] + dy * R[1] + dz * R[2], u = dx * U[0] + dy * U[1] + dz * U[2];
        let yaw = Math.atan2(r, f), pitch = Math.atan2(u, Math.hypot(f, r));
        // col bersaglio nel mirino si affina sul punto d'anticipo del gioco (s.mira)
        if (s.miraD > 0 && !st.terra) {
          const mx = s.mira[0] - s.pos[0], my = s.mira[1] - s.pos[1], mz = s.mira[2] - s.pos[2];
          const mf = mx * F[0] + my * F[1] + mz * F[2], mr = mx * R[0] + my * R[1] + mz * R[2], mu = mx * U[0] + my * U[1] + mz * U[2];
          yaw = Math.atan2(mr, mf); pitch = Math.atan2(mu, Math.hypot(mf, mr));
        }
        yaw += rumore() * ab.errore; pitch += rumore() * ab.errore;
        const gu = st.terra ? Math.min(ab.guadagno, 4) : ab.guadagno;   // in picchiata sul bersaglio a terra il guadagno alto fa oscillare la mira
        sx = clamp(Math.round(gu * 100 * yaw), -100, 100);
        sy = clamp(Math.round(gu * 100 * pitch), -100, 100);
        if (!op.caccia && !st.terra && s.miraD > 0 && Math.abs(yaw) < ab.cono && Math.abs(pitch) < ab.cono) fuoco = 1;   // (caccia: solo la regola della sagoma, qui sotto: le cartucce sono 480)
        // caccia: spara se l'errore di mira in metri (angolo × distanza) sta dentro la sagoma, anche senza il mirino del gioco
        if (op.caccia && !st.terra && st.bers && d < ab.portata && Math.hypot(yaw, pitch) * d < ab.sagoma) fuoco = 1;
        if (ab.turbo && d > ab.turboD && Math.abs(yaw) < ab.turboY && (s.carb > 0.3 || (s.carb < 0 && (op.terreno || op.terra)))) turbo = 1;   // carb -1: il carburante è spento nel volo (c'è sempre turbo)
        // caccia: troppo vicino e quasi in coda al bersaglio → freno (non lo supera e gira più stretto)
        if (op.caccia && !st.terra && d < ab.frena && Math.abs(yaw) < 0.5 && (t.vel || 0) > 0 && s.vel > t.vel * 0.9) freno = 1;
      } else sx = 25;   // niente da inseguire: si gira piano sopra la laguna
      // (bravo) dentro il raggio della contraerea delle navi, senza un nemico a tiro: si vira via da loro, in alto
      if (ab.evita && !(op.terra && st.terra)) {   // (con un bersaglio a terra da bombardare si va, non si gira al largo)
        let m = null, dm = Infinity;
        for (const n of s.navi) if (n.vivo && n.squadra === GIAPPONE) { const d = Math.hypot(n.x - s.pos[0], n.z - s.pos[2]); if (d < dm) { dm = d; m = n; } }
        const dT = t ? Math.hypot(t.x - s.pos[0], t.z - s.pos[2]) : 1e9;
        if (m && dm < ab.evita && dT > 700) {
          const ax = s.pos[0] - m.x, az = s.pos[2] - m.z, af = ax * F[0] + az * F[2], ar = ax * R[0] + az * R[2];
          sx = clamp(Math.round(ab.guadagno * 100 * Math.atan2(ar, af)), -100, 100); fuoco = 0;
          if (s.pos[1] < 700 && F[1] < 0.3) sy = clamp(sy + 40, -100, 100);
        }
      }
      // quota: mai sotto i 350 m (45 contro i siluranti) né sopra i 1700
      const piano = t && t.siluro ? 45 : 350;   // i siluranti volano a pelo d'acqua: ci si scende
      if (s.pos[1] < piano && F[1] < 0.3) sy = clamp(sy + 60, -100, 100);
      // il mare: chi lo vede arrivare (quota fra due secondi sotto i 35 m) tira a fondo; sotto gli 80 m non si picchia
      if (s.pos[1] + F[1] * s.vel * 2 < 35 || s.pos[1] < 22) sy = 100;
      else if (s.pos[1] < 80 && sy < 0) sy = 0;
      if (s.pos[1] > 1700 && F[1] > -0.1) sy = clamp(sy - 60, -100, 100);
      if (op.terreno) { const r = evitaTerreno(s, F); if (r) { sy = clamp(sy + r, -100, 100); if (r >= 100) st.fuga = Math.max(st.fuga, s.passo + 240); } }
      let b = TASTO.FACILE | (fuoco ? TASTO.FUOCO : 0) | (turbo ? TASTO.TURBO : 0) | (freno && !turbo ? TASTO.FRENO : 0);
      if (ab.schiva && s.salute < st.salutePrima - 4 && s.passo >= st.manovraDopo) { b |= TASTO.MANOVRA; st.manovraDopo = s.passo + 200; }
      st.salutePrima = s.salute;
      st.cmd = { sx, sy, b };
    } else st.cmd = { ...st.cmd, b: st.cmd.b & ~TASTO.MANOVRA };   // il pulsante conta solo sul fronte
    if (st.terra && s.passo >= st.fuga) rilascio(s);
    if (st.sparo) { const c = { ...st.cmd, b: st.cmd.b | st.sparo }; st.sparo = 0; return c; }
    return st.cmd;
  };
}

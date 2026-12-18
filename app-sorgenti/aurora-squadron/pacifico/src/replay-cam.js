// Aurora Squadron: Pacific 1942 — i comandi del replay (16/12): velocità (½×, 1×, 2×, 4×) e telecamera libera che gira
// attorno al proprio aereo (trascinando; rotella o pizzico per avvicinare). Solo grafica e tempo: la simulazione fa gli
// stessi passi di sempre, quindi il confronto dell'impronta a fine replay resta valido.
const VEL = [0.5, 1, 2, 4];

export function creaReplayCam({ scena, barra, finestra = window, tieni = () => {} }) {
  // cam: 'segui' (la camera del volo), 'libera' (a mano) o 'cinema' (inquadrature che cambiano da sole)
  const st = { vel: 1, libera: false, cam: 'segui', yaw: 0.6, pitch: 0.25, dist: 28 };
  const bVel = [...barra.querySelectorAll('[data-vel]')], bCam = barra.querySelector('[data-cam]');
  const pos = [0, 0, 0], mira = [0, 0, 0];
  const cin = { t: 1e9, n: -1, p0: [0, 0, 0], lato: 1 };   // il cinema: tempo nell'inquadratura, quale, dov'era l'aereo all'inizio
  let acceso = false, trascina = null;

  function disegnaBarra() {
    bVel.forEach(b => b.classList.toggle('on', +b.dataset.vel === st.vel));
    bCam.classList.toggle('on', st.cam !== 'segui');
    bCam.textContent = st.cam === 'libera' ? 'FREE CAM' : st.cam === 'cinema' ? 'CINEMA' : 'FOLLOW CAM';
  }
  bVel.forEach(b => b.addEventListener('click', () => { st.vel = +b.dataset.vel; disegnaBarra(); }));
  bCam.addEventListener('click', () => {
    st.cam = st.cam === 'segui' ? 'libera' : st.cam === 'libera' ? 'cinema' : 'segui';
    st.libera = st.cam === 'libera'; cin.t = 1e9;   // la prima inquadratura del cinema parte subito
    if (st.cam === 'segui') scena.cinepresa(null);
    disegnaBarra();
  });
  barra.querySelector('[data-tieni]').addEventListener('click', e => { const b = e.currentTarget; b.textContent = tieni(); setTimeout(() => { b.textContent = '★ SAVE'; }, 2200); });
  // i tocchi sulla barra non devono arrivare al gioco (saltano la kill cam, muovono lo stick)
  barra.addEventListener('pointerdown', e => e.stopPropagation());

  // trascinare sul gioco gira la camera libera; due dita o rotella la avvicinano
  const punti = new Map(); let pizzico = 0;
  finestra.addEventListener('pointerdown', e => {
    if (!acceso || !st.libera || e.target.closest?.('#replay-barra, #foto-barra, #foto-anteprima')) return;
    punti.set(e.pointerId, [e.clientX, e.clientY]); trascina = e.pointerId;
    if (punti.size === 2) { const [a, b] = [...punti.values()]; pizzico = Math.hypot(a[0] - b[0], a[1] - b[1]); }
  }, true);
  finestra.addEventListener('pointermove', e => {
    const q = punti.get(e.pointerId); if (!q) return;
    if (punti.size === 2) {
      punti.set(e.pointerId, [e.clientX, e.clientY]);
      const [a, b] = [...punti.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]);
      if (pizzico > 0) st.dist = Math.min(120, Math.max(8, st.dist * pizzico / Math.max(1, d)));
      pizzico = d; return;
    }
    // col puntatore bloccato clientX non si muove: si usa lo spostamento del mouse
    const bloccato = !!document.pointerLockElement, dx = bloccato ? e.movementX : e.clientX - q[0], dy = bloccato ? e.movementY : e.clientY - q[1];
    st.yaw -= dx * 0.006;
    st.pitch = Math.min(1.4, Math.max(-0.5, st.pitch + dy * 0.005));
    punti.set(e.pointerId, [e.clientX, e.clientY]);
  }, true);
  const fine = e => { punti.delete(e.pointerId); pizzico = 0; };
  finestra.addEventListener('pointerup', fine, true); finestra.addEventListener('pointercancel', fine, true);
  // (18/12) il pizzico del touchpad arriva come rotella con Ctrl e valori piccoli: conta dieci volte di più
  finestra.addEventListener('wheel', e => { if (acceso && st.libera) st.dist = Math.min(120, Math.max(8, st.dist * Math.exp(e.deltaY * (e.ctrlKey ? 0.012 : 0.001)))); }, { passive: true });

  // la regia automatica: quattro inquadrature a rotazione, ognuna 3,5-5 s: giro largo, di fianco da vicino, passaggio (camera
  // ferma davanti all'aereo, lo guarda arrivare) e duello (l'aereo e lo Zero più vicino insieme, se ce n'è uno entro 1,5 km)
  const DURATA = [4.5, 3.5, 4, 4.5];
  function cinema(p, { f, nemico, dt }) {
    cin.t += dt;
    if (cin.t >= DURATA[Math.max(0, cin.n) % 4]) {
      cin.n = (cin.n + 1) % 4; cin.t = 0; cin.p0[0] = p[0]; cin.p0[1] = p[1]; cin.p0[2] = p[2]; cin.lato = -cin.lato;
      if (cin.n === 3 && !nemico) cin.n = 0;   // niente duello senza un nemico vicino
    }
    const fl = Math.hypot(f[0], f[2]) || 1, fx = f[0] / fl, fz = f[2] / fl, rx = -fz, rz = fx;   // avanti e destra sul piano orizzontale
    let fov = 55, scossa = 0, mano = 0.6;
    if (cin.n === 0) {          // giro largo, lento
      const a = cin.t * 0.45 + 0.8 * cin.lato;
      pos[0] = p[0] + Math.sin(a) * 34; pos[1] = p[1] + 9; pos[2] = p[2] + Math.cos(a) * 34;
      mira[0] = p[0]; mira[1] = p[1]; mira[2] = p[2];
    } else if (cin.n === 1) {   // di fianco, vicino, un po' sotto il muso
      pos[0] = p[0] + rx * 17 * cin.lato - fx * 6; pos[1] = p[1] + 3; pos[2] = p[2] + rz * 17 * cin.lato - fz * 6;
      mira[0] = p[0] + fx * 12; mira[1] = p[1]; mira[2] = p[2] + fz * 12; fov = 48;
    } else if (cin.n === 2) {   // passaggio: camera ferma davanti, lo guarda arrivare e passare
      pos[0] = cin.p0[0] + fx * 150 + rx * 28 * cin.lato; pos[1] = cin.p0[1] + 6; pos[2] = cin.p0[2] + fz * 150 + rz * 28 * cin.lato;
      mira[0] = p[0]; mira[1] = p[1]; mira[2] = p[2]; fov = 36;
    } else {                    // duello: dietro e di lato, guarda a metà tra l'aereo e il nemico
      pos[0] = p[0] - fx * 26 + rx * 14 * cin.lato; pos[1] = p[1] + 8; pos[2] = p[2] - fz * 26 + rz * 14 * cin.lato;
      const n = nemico || p;   // il nemico può cadere a metà inquadratura: allora si guarda l'aereo
      mira[0] = (p[0] + n[0]) / 2; mira[1] = (p[1] + n[1]) / 2; mira[2] = (p[2] + n[2]) / 2; fov = 52;
    }
    pos[1] = Math.max(5, pos[1]);
    scena.cinepresa({ pos, mira, fov, scossa, mano, vento: 0 });
  }

  return {
    st, cin,
    // la camera da fuori (il montaggio dei momenti migliori usa il cinema)
    imposta(c) { st.cam = c; st.libera = c === 'libera'; cin.t = 1e9; if (c === 'segui') scena.cinepresa(null); disegnaBarra(); },
    // (il mouse si sblocca: serve per la barra e per girare la camera)
    // la camera libera senza la barra del replay (modalità foto)
    manuale(si) { acceso = !!si; st.libera = !!si; if (si && document.pointerLockElement) document.exitPointerLock?.(); if (!si) { scena.cinepresa(null); punti.clear(); } },
    mostra(si) { acceso = !!si; barra.hidden = !si; if (si && document.pointerLockElement) document.exitPointerLock?.(); if (!si) { scena.cinepresa(null); punti.clear(); } else disegnaBarra(); },
    // (18/12) i tasti della modalità foto: gira (radianti) e avvicina (fattore sulla distanza), con gli stessi limiti del mouse
    orbita(dyaw, dpitch) { st.yaw -= dyaw; st.pitch = Math.min(1.4, Math.max(-0.5, st.pitch + dpitch)); },
    zoom(k) { st.dist = Math.min(120, Math.max(8, st.dist * k)); },
    // (18/12) la distanza della camera dal proprio aereo, in metri: è il piano di messa a fuoco della foto (foto-fuoco.js); 0 se la camera libera non è ancora partita
    fuoco: () => Math.hypot(pos[0] - mira[0], pos[1] - mira[1], pos[2] - mira[2]),
    velocita: () => (acceso ? st.vel : 1),
    // da chiamare prima di disegnare: p = posizione dell'aereo (già interpolata); non tocca la camera se la kill cam comanda
    camera(p, killcamAttiva, ctx) {
      if (acceso && st.cam === 'cinema' && !killcamAttiva && ctx) return cinema(p, ctx);
      if (!acceso || !st.libera || killcamAttiva) return;
      const c = Math.cos(st.pitch);
      pos[0] = p[0] + Math.sin(st.yaw) * c * st.dist; pos[1] = Math.max(4, p[1] + Math.sin(st.pitch) * st.dist); pos[2] = p[2] + Math.cos(st.yaw) * c * st.dist;
      mira[0] = p[0]; mira[1] = p[1]; mira[2] = p[2];
      scena.cinepresa({ pos, mira, fov: 55, scossa: 0, mano: 0, vento: 0 });
    },
  };
}

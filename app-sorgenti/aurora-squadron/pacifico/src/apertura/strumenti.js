// Aurora Squadron: Pacific 1942 — gli strumenti vivi della cabina del trailer (16/12). Solo grafica, niente src/sim.
//
// La cabina del P-51D è una fotografia (grafica/cabine/p51d.webp) e nel trailer sta sopra la scena. In quella fotografia le
// lancette sono state tolte (strumenti/cabine/aghi.py): qui si disegnano di nuove, in SVG, sopra gli stessi quadranti, e si
// muovono con l'aereo del capo: velocità, quota, salita, giri, pressione, la virata e l'orizzonte artificiale che si inclina
// con le ali. Ogni lancetta ha una piccola molla (non segue il valore di colpo) e un tremito del motore che sale con i giri.
// Costo: un SVG di una trentina di nodi e una dozzina di attributi cambiati a fotogramma, niente WebGL, niente oggetti nuovi
// nel ciclo caldo (regola 7). Le coordinate sono in pixel della fotografia (2477 × 2084): l'SVG ha le sue dimensioni e la sua
// posizione (apertura.js lo sposta insieme alla foto).

const NS = 'http://www.w3.org/2000/svg';
const GRADI = Math.PI / 180;
const MPH = 2.237, PIEDI = 3.281;

// i numeri di strumenti/cabine/aghi.py: perno [x, y], angolo della lancetta dipinta (non serve più), lunghezza della punta e
// della coda, larghezza in pixel della foto
const QUADRANTI = {
  vel: { c: [1103.8, 1232.1], agh: [{ punta: 33, coda: 6, w: 3.6 }] },
  man: { c: [1499.5, 1229.9], agh: [{ punta: 24, coda: 5, w: 2.8 }] },
  alt: { c: [1103.6, 1358.8], agh: [{ punta: 39, coda: 5, w: 3.0 }, { punta: 20, coda: 4, w: 4.6 }, { punta: 24, coda: 4, w: 3.4 }] },
  virata: { c: [1238, 1361.7], agh: [{ punta: 34, coda: 1, w: 3.6 }] },
  salita: { c: [1374.1, 1356.8], agh: [{ punta: 34, coda: 6, w: 2.8 }] },
  giri: { c: [1499.3, 1356.6], agh: [{ punta: 30, coda: 6, w: 2.6 }] },
};
// l'orizzonte artificiale: il centro e il raggio del vetro
const ORIZZ = { c: [1374, 1229], r: 49 };
// la pallina della virata: nel tubo curvo sotto la lancetta
const PALLINA = { c: [1238, 1367.5], corda: 21, freccia: 3.2 };

const el = (nome, att, padre) => {
  const e = document.createElementNS(NS, nome);
  for (const k in att) e.setAttribute(k, att[k]);
  if (padre) padre.appendChild(e);
  return e;
};

// la forma di una lancetta con la punta in alto: un fuso sottile con la coda
function forma(g, { punta, coda, w }, colore) {
  const d = `M${-w / 2} ${coda} L${-w / 2} ${-punta * 0.82} L0 ${-punta} L${w / 2} ${-punta * 0.82} L${w / 2} ${coda} Z`;
  el('path', { d, fill: colore, stroke: 'rgba(0,0,0,.45)', 'stroke-width': 0.8 }, g);
}

// una molla smorzata (angoli in gradi): va verso il bersaglio senza oscillare troppo
function molla(s, bersaglio, dt, k = 38, z = 0.82) {
  const c = 2 * z * Math.sqrt(k);
  s.v += (k * (bersaglio - s.x) - c * s.v) * dt;
  s.x += s.v * dt;
}

export function creaStrumenti(padre) {
  const svg = el('svg', { viewBox: '0 0 2477 2084', width: 2477, height: 2084, 'aria-hidden': 'true' }, padre);
  svg.setAttribute('class', 'ap-strumenti');
  const aghi = [];   // { g, c, s: {x, v}, mappa(v) → gradi, tremito }
  const aggiungi = (nome, i, tremito, colore = '#efe9d6') => {
    const q = QUADRANTI[nome];
    const g = el('g', {}, svg);
    forma(g, q.agh[i], colore);
    const a = { g, c: q.c, s: { x: 0, v: 0 }, trem: tremito, vivo: false, base: nome };
    aghi.push(a);
    return a;
  };
  const vel = aggiungi('vel', 0, 0.35);
  const man = aggiungi('man', 0, 0.9);
  const centesimi = aggiungi('alt', 0, 0.12, '#f2ecd8');
  const migliaia = aggiungi('alt', 1, 0.1);
  const decine = aggiungi('alt', 2, 0.1);
  const virata = aggiungi('virata', 0, 0.5);
  const salita = aggiungi('salita', 0, 0.55);
  const giri = aggiungi('giri', 0, 0.8);
  // i perni: un disco scuro con l'anello, sopra le lancette (copre anche i resti del vecchio perno nella foto)
  for (const q of Object.values(QUADRANTI)) {
    el('circle', { cx: q.c[0], cy: q.c[1], r: 4.4, fill: '#1c1c1e', stroke: '#6b6a64', 'stroke-width': 1 }, svg);
  }

  // ---- l'orizzonte: cielo e terra dentro un vetro tondo, che ruotano con le ali e scorrono col muso
  const gOrizz = el('g', {}, svg);
  const id = 'ap-orizz-' + Math.floor(Math.random() * 1e6);
  const clip = el('clipPath', { id }, gOrizz);
  el('circle', { cx: ORIZZ.c[0], cy: ORIZZ.c[1], r: ORIZZ.r }, clip);
  const dentro = el('g', { 'clip-path': `url(#${id})` }, gOrizz);
  const sfondo = el('g', { transform: `translate(${ORIZZ.c[0]} ${ORIZZ.c[1]})` }, dentro);   // ruota
  const mondo = el('g', {}, sfondo);                                                          // scorre
  el('rect', { x: -140, y: -240, width: 280, height: 240, fill: '#1e3866' }, mondo);   // cielo
  el('rect', { x: -140, y: 0, width: 280, height: 240, fill: '#15151a' }, mondo);       // terra
  el('rect', { x: -140, y: -2.6, width: 280, height: 5.2, fill: '#e8e6dc' }, mondo);   // la riga dell'orizzonte
  for (const p of [-20, -10, 10, 20]) el('rect', { x: -(p % 20 === 0 ? 11 : 7), y: -p * 1.55 - 0.9, width: (p % 20 === 0 ? 22 : 14), height: 1.8, fill: 'rgba(230,228,216,.7)' }, mondo);
  // le tacche della virata (fisse sul vetro, in alto) e l'aereino giallo (fisso)
  const fisso = el('g', { transform: `translate(${ORIZZ.c[0]} ${ORIZZ.c[1]})` }, gOrizz);
  for (const a of [-60, -30, -20, -10, 0, 10, 20, 30, 60]) {
    el('line', { x1: 0, y1: -(ORIZZ.r - 2), x2: 0, y2: -(ORIZZ.r - (a % 30 === 0 ? 11 : 7)), stroke: '#e9e5d4', 'stroke-width': a % 30 === 0 ? 2.4 : 1.6, transform: `rotate(${a})` }, fisso);
  }
  el('path', { d: 'M0 -34 L-5 -27 L5 -27 Z', fill: '#e1c53a' }, fisso);
  el('rect', { x: -26, y: -1.8, width: 17, height: 3.6, fill: '#e1c53a' }, fisso);
  el('rect', { x: 9, y: -1.8, width: 17, height: 3.6, fill: '#e1c53a' }, fisso);
  el('circle', { cx: 0, cy: 0, r: 3.2, fill: '#e1c53a' }, fisso);
  const puntaBank = el('path', { d: 'M0 -48 L-3.6 -42 L3.6 -42 Z', fill: '#f4efde' }, sfondo);   // la freccia sul bordo, ruota col mondo
  // il bordo di vetro: un riflesso morbido che scivola (il sole sul vetro)
  const riflesso = el('rect', { x: ORIZZ.c[0] - 60, y: ORIZZ.c[1] - 60, width: 120, height: 120, fill: 'rgba(255,255,255,.05)', 'clip-path': `url(#${id})` }, gOrizz);
  riflesso.setAttribute('transform', 'rotate(-28 1374 1229)');
  // il vetro del quadrante: ombra ai bordi, per fondere il cerchio con la foto
  const ombra = el('radialGradient', { id: id + 'o' }, svg);
  el('stop', { offset: '78%', 'stop-color': '#000', 'stop-opacity': 0 }, ombra);
  el('stop', { offset: '100%', 'stop-color': '#000', 'stop-opacity': 0.55 }, ombra);
  el('circle', { cx: ORIZZ.c[0], cy: ORIZZ.c[1], r: ORIZZ.r, fill: `url(#${id}o)` }, gOrizz);

  // ---- la pallina della virata, dentro il tubo
  const pallina = el('circle', { cx: PALLINA.c[0], cy: PALLINA.c[1], r: 3.1, fill: '#f1ede0', stroke: 'rgba(0,0,0,.5)', 'stroke-width': 0.7 }, svg);

  const stato = { primo: true, orizz: { x: 0, v: 0 }, pitch: { x: 0, v: 0 }, prua: 0, giro: 0, palla: 0, t: 0 };
  const sx = (e, n) => ((e % n) + n) % n;

  // at: l'attore del capo (regia.js: pr, Fr, bancoR, V); dt: il fotogramma (0 = fermo); T: l'istante del trailer
  function aggiorna(at, dt, T) {
    if (!at) return;
    const primo = stato.primo; stato.primo = false;
    const V = at.V || 0, Y = at.pr[1];
    const F = at.Fr, prua = Math.atan2(F[0], -F[2]);
    // la velocità di virata: quanto gira la prua, liscia
    let rate = 0;
    if (!primo && dt > 0) {
      let d = prua - stato.prua; d = Math.atan2(Math.sin(d), Math.cos(d));
      rate = d / dt / GRADI;
    }
    stato.prua = prua;
    stato.giro += (rate - stato.giro) * Math.min(1, dt * 6);
    const salitaFpm = V * F[1] * 60 * PIEDI;     // piedi al minuto
    const mph = V * MPH, piedi = Y * PIEDI;
    // gli strumenti sono letti come su un aereo vero: gli angoli dei quadranti sono quelli dipinti sul vetro
    // (la lancetta della velocità sta a 147° su 400 mph, quella dei giri a 30° su 2700 giri, ...)
    const carico = Math.min(1, Math.max(0, 0.5 + salitaFpm / 9000));            // più si sale, più motore
    const pressione = 33 + 14 * carico;                                          // pollici di mercurio
    const giriM = 2450 + 330 * carico + 25 * Math.sin(T * 1.9);
    const bersaglio = [
      [vel, 33 + (mph - 100) * 0.38],
      [man, -139 + (pressione - 10) * 4.4],
      [centesimi, sx(piedi, 1000) / 1000 * 360],
      [migliaia, sx(piedi, 10000) / 10000 * 360],
      [decine, sx(piedi, 100000) / 100000 * 360],
      [virata, Math.max(-42, Math.min(42, stato.giro / 3 * 28))],
      [salita, 270 + 29 * Math.max(-7, Math.min(7, salitaFpm / 1000))],
      [giri, -130 + (giriM / 100) * 5.8],
    ];
    for (const [a, valore] of bersaglio) {
      // un giro dell'altimetro (359° → 1°) non deve far girare la lancetta all'indietro
      if (primo || dt === 0) { a.s.x = valore; a.s.v = 0; }
      else { let e = valore - a.s.x; e = ((e + 540) % 360) - 180; molla(a.s, a.s.x + e, Math.min(dt, 0.05)); }
      const tr = a.trem * (Math.sin(T * 41 + a.c[0]) * 0.6 + Math.sin(T * 67.3 + a.c[1]) * 0.4);
      a.g.setAttribute('transform', `translate(${a.c[0]} ${a.c[1]}) rotate(${(a.s.x + tr).toFixed(2)})`);
    }
    // l'orizzonte: il rollio del capo (le ali a destra → il mondo gira a sinistra) e il muso
    const rol = -at.bancoR / GRADI, bec = Math.asin(Math.max(-1, Math.min(1, F[1]))) / GRADI;
    if (primo || dt === 0) { stato.orizz.x = rol; stato.orizz.v = 0; stato.pitch.x = bec; stato.pitch.v = 0; }
    else { molla(stato.orizz, rol, Math.min(dt, 0.05), 60, 0.9); molla(stato.pitch, bec, Math.min(dt, 0.05), 40, 0.9); }
    const r = stato.orizz.x, p = Math.max(-28, Math.min(28, stato.pitch.x));
    sfondo.setAttribute('transform', `translate(${ORIZZ.c[0]} ${ORIZZ.c[1]}) rotate(${r.toFixed(2)})`);
    mondo.setAttribute('transform', `translate(0 ${(p * 1.55).toFixed(2)})`);
    // la pallina scivola dalla parte dove spinge la virata (derapata), con un po' di inerzia
    const lato = Math.max(-1, Math.min(1, -Math.sin(at.bancoR) * 0.6 + stato.giro * 0.02));
    stato.palla += (lato - stato.palla) * Math.min(1, dt * 5);
    const px = stato.palla * PALLINA.corda / 2, py = PALLINA.freccia * (px / (PALLINA.corda / 2)) ** 2;
    pallina.setAttribute('cx', (PALLINA.c[0] + px).toFixed(2));
    pallina.setAttribute('cy', (PALLINA.c[1] - 1.4 + py).toFixed(2));
    // il riflesso del vetro scorre piano
    riflesso.setAttribute('transform', `translate(${(Math.sin(T * 0.7) * 14).toFixed(1)} 0) rotate(-28 1374 1229)`);
  }
  function azzera() { stato.primo = true; }
  return { svg, aggiorna, azzera };
}

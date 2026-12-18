// Aurora Squadron: Pacific 1942 — gli strumenti vivi della cabina del trailer (16/12). Solo grafica, niente src/sim.
//
// La cabina è una fotografia (P-51D: grafica/cabine/p51d.webp; Corsair: apertura/cabina-f4u.webp, che è f4u.webp senza le lancette
// dipinte) e nel trailer sta sopra la scena. In quella fotografia le lancette sono state tolte (strumenti/cabine/aghi.py,
// f4u-trailer.py): qui si disegnano di nuove, in SVG, sopra gli stessi quadranti, e si
// muovono con l'aereo del capo: velocità, quota, salita, giri, pressione, la virata e l'orizzonte artificiale che si inclina
// con le ali. Ogni lancetta ha una piccola molla (non segue il valore di colpo) e un tremito del motore che sale con i giri.
// Costo: un SVG di una trentina di nodi e una dozzina di attributi cambiati a fotogramma, niente WebGL, niente oggetti nuovi
// nel ciclo caldo (regola 7). Le coordinate sono in pixel della fotografia (2477 × 2084): l'SVG ha le sue dimensioni e la sua
// posizione (apertura.js lo sposta insieme alla foto).

const NS = 'http://www.w3.org/2000/svg';
const GRADI = Math.PI / 180;
const MPH = 2.237, PIEDI = 3.281;

// i numeri di strumenti/cabine/aghi.py (P-51D) e strumenti/cabine/f4u-trailer.py (Corsair): perno [x, y], lunghezza della punta
// e della coda, larghezza in pixel della foto di ogni lancetta; l'orizzonte artificiale (centro e raggio del vetro) e la pallina
// della virata (nel tubo curvo sotto la lancetta). Ogni cabina del trailer ha la sua tabella: il Corsair dal 18/12 (prima
// la sua foto aveva le lancette dipinte, ferme, e il trailer nascondeva gli strumenti vivi)
const CABINE = {
  p51: {
    quadranti: {
      vel: { c: [1103.8, 1232.1], agh: [{ punta: 33, coda: 6, w: 3.6 }] },
      man: { c: [1499.5, 1229.9], agh: [{ punta: 24, coda: 5, w: 2.8 }] },
      alt: { c: [1103.6, 1358.8], agh: [{ punta: 39, coda: 5, w: 3.0 }, { punta: 20, coda: 4, w: 4.6 }, { punta: 24, coda: 4, w: 3.4 }] },
      virata: { c: [1238, 1361.7], agh: [{ punta: 34, coda: 1, w: 3.6 }] },
      salita: { c: [1374.1, 1356.8], agh: [{ punta: 34, coda: 6, w: 2.8 }] },
      giri: { c: [1499.3, 1356.6], agh: [{ punta: 30, coda: 6, w: 2.6 }] },
    },
    orizz: { c: [1374, 1229], r: 49 },
    pallina: { c: [1238, 1367.5], corda: 21, freccia: 3.2 },
    // gli angoli dei quadranti (gradi dall'alto, in senso orario): come sono dipinte le scale sul vetro di questa foto
    ang: { vel: mph => 33 + (mph - 100) * 0.38, man: p => -139 + (p - 10) * 4.4, giri: g => -130 + g * 5.8, salita: k => 270 + 29 * Math.max(-7, Math.min(7, k)) },
  },
  f4u: {
    quadranti: {
      vel: { c: [1116, 1246.7], agh: [{ punta: 32.5, coda: 10, w: 3.4 }] },
      man: { c: [1482.2, 1246.8], agh: [{ punta: 33.5, coda: 6.5, w: 3.0 }] },
      alt: { c: [993.5, 1246.4], agh: [{ punta: 42.5, coda: 8.5, w: 2.8 }, { punta: 23.5, coda: 6, w: 4.2 }, { punta: 17, coda: 3.5, w: 3.4 }] },
      virata: { c: [1116.3, 1373.3], agh: [{ punta: 29.5, coda: 9, w: 3.6 }] },
      salita: { c: [1239.3, 1372.4], agh: [{ punta: 35, coda: 7, w: 3.0 }] },
      giri: { c: [1482, 1373.2], agh: [{ punta: 33, coda: 6.5, w: 3.0 }] },
    },
    orizz: { c: [1361.7, 1246], r: 46 },
    pallina: { c: [1116.3, 1379.2], corda: 38, freccia: 3 },
    // letti sulla foto: velocità 0 in alto e 48° ogni 100 mph; pressione 10 a 222,5° e 4,29° per pollice; giri 0 a 213,5° e
    // 6,57° ogni 100; salita 0 a sinistra (270°) e 28,5° ogni 1000 piedi al minuto, fino a ±6
    ang: { vel: mph => mph * 0.48, man: p => 222.5 + (p - 10) * 4.29, giri: g => 213.5 + g * 6.57, salita: k => 270 + 28.5 * Math.max(-6, Math.min(6, k)) },
  },
};
// la foto di cabina pulita (senza lancette dipinte) di chi non usa quella del gioco: il Corsair, la sua f4u.webp ritoccata da
// f4u-trailer.py (la targhetta «F4U-1D CORSAIR» resta: è la sua). Il P-51D usa la sua del gioco, già pulita
export const CABINA_TRAILER = { f4u: new URL('./cabina-f4u.webp', import.meta.url).href };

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

export function creaStrumenti(padre, quale = 'p51') {
  const svg = el('svg', { viewBox: '0 0 2477 2084', width: 2477, height: 2084, 'aria-hidden': 'true' }, padre);
  svg.setAttribute('class', 'ap-strumenti');
  const cabina = CABINE[quale];
  // una cabina senza tabella (aereo non ancora misurato) non ha lancette vive: niente da disegnare
  if (!cabina) { svg.style.display = 'none'; return { svg, aggiorna() {}, azzera() {} }; }
  const { quadranti: QUADRANTI, orizz: ORIZZ, pallina: PALLINA, ang: ANG } = cabina;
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
  riflesso.setAttribute('transform', `rotate(-28 ${ORIZZ.c[0]} ${ORIZZ.c[1]})`);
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
    // gli strumenti sono letti come su un aereo vero: gli angoli dei quadranti sono quelli dipinti sul vetro (ANG, per cabina)
    const carico = Math.min(1, Math.max(0, 0.5 + salitaFpm / 9000));            // più si sale, più motore
    const pressione = 33 + 14 * carico;                                          // pollici di mercurio
    const giriM = 2450 + 330 * carico + 25 * Math.sin(T * 1.9);
    const bersaglio = [
      [vel, ANG.vel(mph)],
      [man, ANG.man(pressione)],
      [centesimi, sx(piedi, 1000) / 1000 * 360],
      [migliaia, sx(piedi, 10000) / 10000 * 360],
      [decine, sx(piedi, 100000) / 100000 * 360],
      [virata, Math.max(-42, Math.min(42, stato.giro / 3 * 28))],
      [salita, ANG.salita(salitaFpm / 1000)],
      [giri, ANG.giri(giriM / 100)],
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
    riflesso.setAttribute('transform', `translate(${(Math.sin(T * 0.7) * 14).toFixed(1)} 0) rotate(-28 ${ORIZZ.c[0]} ${ORIZZ.c[1]})`);
  }
  function azzera() { stato.primo = true; }
  return { svg, aggiorna, azzera };
}

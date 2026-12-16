// Aurora Squadron: Pacific 1942 — le gocce di pioggia sul vetro. Solo grafica: qui si usa Math liberamente.
//
// Davide (27/11): «gocce realistiche sul vetro, fatte bene, non un'animazione pazza», «in TUTTE e due le visuali
// (cabina e da dietro)». I vetri sono due: il tettuccio quando si è in cabina, la lente della camera in tutte le altre
// visuali (lì le gocce sono meno e più piccole).
//
// Una piccola simulazione sulla CPU, poche decine di volte al secondo (non a ogni fotogramma):
//   da fermi    le gocce arrivano, crescono quando si toccano (due gocce diventano una con lo stesso volume:
//               r = ∛(r1³ + r2³)) e le più grandi scivolano piano in giù
//   in corsa    sopra i 60 m/s circa l'aria le spinge con forza (v/140)²: prima le grandi, poi anche le piccole.
//               In cabina vanno dal basso al centro verso l'alto e verso i lati, sulla lente via dal centro e un po'
//               in su. Mentre corrono lasciano dietro goccioline che si asciugano (le scie)
//   asciuga     smesso di piovere non ne arrivano più e quelle rimaste si asciugano piano; quando non ce n'è più
//               nessuna la simulazione si ferma
// Le gocce si scrivono in una texture piccola (mappa): ogni texel coperto (fino a poco fuori dal bordo) sa dov'è il
// centro della sua goccia (rosso e verde, in texel dal centro del texel) e quanto è grande (blu, il raggio); alfa dice
// se c'è una goccia. La post-produzione (grafica/schermo.js, effetto «gocce») ridisegna così a ogni pixel il cerchio
// esatto, nitido anche se la mappa è piccola, e rifrange l'immagine dentro ogni goccia, capovolta come in una lente
// vera. Senza post-produzione (qualità bassa, o telefono in affanno) le disegna meteo.js su un canvas 2D con uno
// sprite solo, leggendo le stesse gocce.
//
// Le misure sono in texel di una mappa larga 256 (k = lato / 256 le porta alla mappa vera). La y va in su, come le
// coordinate della texture e dello schermo nello shader.
//
// In cabina (dal 6/12 l'aereo non si disegna: in basso solo l'immagine del mirino) il vetro è tutto lo schermo: il
// parabrezza davanti agli occhi.

import * as THREE from 'three';

// raggio (texel su 256) oltre il quale una goccia non rifrange di più; una goccia non cresce oltre una volta e mezza
// (l'acqua in più scivola via): così centro e raggio stanno negli 8 bit della mappa
export const RMAX = 8;
// (2/12) quanto strisciano le gocce in volo (texel su 256 al secondo, a velocità di crociera, prima di presa e raggio)
const SCIVOLA = 7;
const RGRANDE = RMAX * 1.5;
// il texel vuoto (niente goccia), scritto come un numero solo: si svuota tutta la mappa con fill
const VUOTO = new Uint32Array(new Uint8Array([128, 128, 0, 0]).buffer)[0];

// opzioni: lato (texel del lato lungo della mappa), max (gocce insieme, scie comprese), hz (passi al secondo),
// mappa (true: scrive la texture per la post-produzione)
export function creaVetro({ lato = 160, max = 90, hz = 15, mappa: conMappa = false } = {}) {
  const k = lato / 256;
  // texel che valgono 1 negli 8 bit della mappa (centro ±scala dal texel, raggio fino a scala): la goccia più grande
  // e un texel di margine
  const scala = RGRANDE * k + 2;
  let W = lato, H = Math.round(lato * 9 / 16);
  // le gocce, una struttura di array (niente oggetti nuovi durante il volo): posizione e raggio in texel; vita > 0 per
  // le goccioline di scia (secondi che restano), strada fatta dall'ultima gocciolina lasciata, presa sul vetro (le
  // gocce vere corrono a scatti: cambia a ogni gocciolina)
  const X = new Float32Array(max), Y = new Float32Array(max), R = new Float32Array(max);
  const VITA = new Float32Array(max), STRADA = new Float32Array(max), PRESA = new Float32Array(max);
  const gocce = { X, Y, R, VITA, n: 0, W, H };   // per il disegno 2D di meteo.js
  let n = 0, attesa = 0, lente = false, scrittaGpu = false;
  let alt = null, dati = null, u32 = null, tex = null;

  function alloca() {
    alt = new Float32Array(W * H);
    if (!conMappa) return;
    dati = new Uint8Array(W * H * 4);
    u32 = new Uint32Array(dati.buffer);
    u32.fill(VUOTO);
    if (tex) tex.dispose();
    tex = new THREE.DataTexture(dati, W, H, THREE.RGBAFormat, THREE.UnsignedByteType);
    // niente media tra texel: due texel vicini possono essere di gocce diverse (il cerchio lo rifà lo shader)
    tex.minFilter = THREE.NearestFilter; tex.magFilter = THREE.NearestFilter;
    tex.generateMipmaps = false; tex.colorSpace = THREE.NoColorSpace;
    tex.needsUpdate = true;
  }
  alloca();

  // la mappa ha la forma dello schermo (texel quadrati): il lato lungo è `lato`
  function misura(aspetto) {
    const w = aspetto >= 1 ? lato : Math.max(8, Math.round(lato * aspetto));
    const h = aspetto >= 1 ? Math.max(8, Math.round(lato / aspetto)) : lato;
    if (w === W && h === H) return false;
    for (let i = 0; i < n; i++) { X[i] *= w / W; Y[i] *= h / H; }
    W = w; H = h; gocce.W = W; gocce.H = H;
    alloca();
    scrittaGpu = false;
    return true;
  }

  function togli(i) {
    n--;
    X[i] = X[n]; Y[i] = Y[n]; R[i] = R[n]; VITA[i] = VITA[n]; STRADA[i] = STRADA[n]; PRESA[i] = PRESA[n];
  }
  function aggiungi(x, y, r, vita) {
    if (n >= max) return;
    X[n] = x; Y[n] = y; R[n] = r; VITA[n] = vita; STRADA[n] = 0; PRESA[n] = 0.6 + Math.random() * 0.8;
    n++;
  }

  // da dove spinge l'aria sul vetro, in (fx, fy) unitario
  let fx = 0, fy = 1;
  function flusso(x, y) {
    if (lente) {
      // lente: via dal centro (un po' sotto la metà, dove sta l'aereo) e un po' in su
      let dx = x - W * 0.5, dy = y - H * 0.55;
      const l = Math.hypot(dx, dy) || 1;
      dx /= l; dy = dy / l + 0.6;
      const m = Math.hypot(dx, dy) || 1;
      fx = dx / m; fy = dy / m;
    } else {
      // tettuccio: in su, e verso i lati quanto più si è lontani dal centro
      const dx = (x - W * 0.5) / W * 1.6, m = Math.hypot(dx, 1);
      fx = dx / m; fy = 1 / m;
    }
  }

  // un passo della simulazione: h secondi, pioggia 0..1, vel m/s della camera
  function passo(h, pioggia, vel) {
    const spinta = (vel / 140) * (vel / 140);
    const piove = pioggia > 0.02;
    // nuove gocce: più ne cadono più piove, e più si va forte più ne prende il vetro
    if (piove) {
      let nuove = (lente ? 2.5 + vel * 0.045 : 9 + vel * 0.2) * pioggia * h;
      while (nuove > 0 && n < max) {
        if (nuove < 1 && Math.random() > nuove) break;
        nuove--;
        const r = (lente ? 1.1 + Math.random() * Math.random() * 1.4 : 0.9 + Math.random() * Math.random() * 2.1) * k;
        aggiungi(Math.random() * W, Math.random() * H, r, 0);
      }
    }
    for (let i = n - 1; i >= 0; i--) {
      if (VITA[i] > 0) {
        // gocciolina di scia: ferma, si asciuga
        VITA[i] -= h; R[i] -= h * 0.22 * k;
        if (VITA[i] <= 0 || R[i] < 0.5 * k) togli(i);
        continue;
      }
      if (!piove) R[i] -= h * 0.35 * k;   // smesso di piovere: si asciugano
      const r = R[i] / k;
      // l'aria la spinge quando vince la presa sul vetro (le grandi prima); il peso fa scivolare giù le più grandi
      const corsa = Math.max(0, spinta * r - 0.75) * 60 * PRESA[i];
      const peso = Math.max(0, r - 4.5) * 6 * PRESA[i];
      // (2/12) Davide: «le gocce quando piove si devono un po' muovere piano piano per far capire del movimento». Sotto
      // la soglia della corsa le piccole restavano ferme: ora in volo ogni goccia striscia piano nel verso dell'aria
      // (qualche texel al secondo, più svelta col vento e con la goccia più grossa), a scatti: la presa sul vetro
      // cambia ogni tanto, come quando l'acqua si stacca e si riattacca
      const striscia = SCIVOLA * Math.min(1, vel / 90) * PRESA[i] * (0.6 + 0.12 * r);
      if (striscia > 0 && Math.random() < h * 0.7) PRESA[i] = 0.3 + Math.random() * 1.1;
      let vx = 0, vy = -peso;
      if (corsa > 0 || striscia > 0) { flusso(X[i], Y[i]); vx += fx * (corsa + striscia); vy += fy * (corsa + striscia); }
      if (vx || vy) {
        const dx = vx * h * k, dy = vy * h * k, m = Math.hypot(dx, dy);
        X[i] += dx; Y[i] += dy; STRADA[i] += m;
        // ogni tanto lascia dietro una gocciolina (e perde quel poco di acqua): solo quando corre davvero
        if (corsa > 0 && STRADA[i] > Math.max(1.2 * k, R[i] * 0.9) && R[i] > 1.4 * k && n < max) {
          const rt = Math.max(0.7 * k, R[i] * (0.18 + Math.random() * 0.14));
          const dietro = R[i] + rt * 1.15, gx = X[i] - dx / m * dietro, gy = Y[i] - dy / m * dietro;
          aggiungi(gx, gy, rt, 1.2 + Math.random() * 1.6);
          R[i] = Math.cbrt(Math.max(0, R[i] ** 3 - rt ** 3));
          STRADA[i] = 0; PRESA[i] = 0.6 + Math.random() * 0.8;
        }
      }
      if (R[i] < 0.5 * k || X[i] < -R[i] || X[i] > W + R[i] || Y[i] > H + R[i] || Y[i] < -R[i]) togli(i);
    }
    // gocce che si toccano diventano una sola (le goccioline di scia non si uniscono tra loro)
    for (let i = 0; i < n; i++) {
      for (let j = i + 1; j < n; j++) {
        if (VITA[i] > 0 && VITA[j] > 0) continue;
        const dx = X[j] - X[i], dy = Y[j] - Y[i], s = (R[i] + R[j]) * 0.85;
        if (dx * dx + dy * dy > s * s) continue;
        const a = R[i] ** 3, b = R[j] ** 3, t = b / (a + b);
        X[i] += dx * t; Y[i] += dy * t; R[i] = Math.min(RGRANDE * k, Math.cbrt(a + b));
        VITA[i] = 0; PRESA[i] = Math.min(PRESA[i], PRESA[j]);
        togli(j); j = i;   // la goccia è cambiata: si ricontrolla con tutte
      }
    }
    gocce.n = n;
  }

  // scrive una goccia nella mappa: i texel in cui può cadere un pixel della goccia (centro del texel entro r + 0,75)
  // ricevono il suo centro e il suo raggio. Dove due gocce si contendono un texel vince quella in cui è più dentro
  function timbro(x, y, r) {
    const f = 127 / scala, rr = Math.round(r / scala * 255), m = r + 1;
    const x0 = Math.max(0, Math.floor(x - m)), x1 = Math.min(W - 1, Math.ceil(x + m));
    const y0 = Math.max(0, Math.floor(y - m)), y1 = Math.min(H - 1, Math.ceil(y + m));
    for (let j = y0; j <= y1; j++) {
      const dy = y - (j + 0.5), riga = j * W;
      for (let i = x0; i <= x1; i++) {
        const dx = x - (i + 0.5), dentro = r - Math.sqrt(dx * dx + dy * dy), p = riga + i;
        if (dentro < -0.75 || dentro <= alt[p]) continue;
        alt[p] = dentro;
        const b = p * 4;
        dati[b] = 128.5 + dx * f; dati[b + 1] = 128.5 + dy * f; dati[b + 2] = rr; dati[b + 3] = 255;
      }
    }
  }
  function scrivi() {
    u32.fill(VUOTO); alt.fill(-9);
    for (let i = 0; i < n; i++) timbro(X[i], Y[i], R[i]);
    tex.needsUpdate = true;
  }

  // dt: secondi dall'ultimo fotogramma; pioggia 0..1; suLente: vetro della lente (fuori) o tettuccio (cabina);
  // vel: m/s della camera; gpu: la post-produzione è accesa e legge la mappa. Vero se le gocce sono cambiate.
  function aggiorna(dt, pioggia, suLente, vel, gpu) {
    if (suLente !== lente) { lente = suLente; svuota(); }
    let cambiate = false;
    if (n > 0 || pioggia > 0.02) {
      attesa -= dt;
      if (attesa <= 0) {
        const h = Math.min(0.25, 1 / hz - attesa);
        attesa = 1 / hz;
        passo(h, pioggia, vel);
        cambiate = true;
      }
    }
    // la mappa si riscrive solo se è cambiata, o se la post-produzione si è appena riaccesa
    if (conMappa && gpu && (cambiate || !scrittaGpu)) { scrivi(); scrittaGpu = true; }
    if (!gpu) scrittaGpu = false;
    return cambiate;
  }

  // via tutte le gocce (cambio di visuale, volo nuovo)
  function svuota() {
    n = 0; gocce.n = 0; attesa = 0;
    scrittaGpu = false;
  }

  return { aggiorna, svuota, misura, quante: () => n, mappa: () => tex, gocce, k, scala };
}

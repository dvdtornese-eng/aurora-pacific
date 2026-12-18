// Aurora Squadron: Pacific 1942 — gli strumenti a schermo, sempre visibili (da dietro e in cabina), stile anni '40:
// quadranti neri con la cornice d'ottone e i numeri color crema, come sul cruscotto di un Wildcat, niente righe verdi
// da caccia a reazione. Davide 23/11: «deve vedere una mappa a sinistra, la velocità, l'altezza, la HDG».
//
//   collimatore (1/12, Davide: «il segnale di tiro sembra di un alieno, fanne uno tipico della seconda guerra mondiale»):
//     un riflettore come quelli dei caccia del '42, anello e punto al centro. L'anello è fisso; il punto sta dove vanno
//     i colpi alla distanza del bersaglio. Crema di base; ambra quando il bersaglio principale è sotto i 600 m; rosso che
//     pulsa quando la mira è giusta (vedi grafica/segni.js). Una tacca su un anello più largo dice quanto e da che parte
//     è tirata la cloche («sì a una tacchetta sul mirino che mi faccia vedere quanto tiro la cloche»).
//   minimappa (in basso a sinistra, Davide 27/11: «fatta meglio, molto più dettagliata»): una carta nautica tonda col
//     muso sempre in su. La carta si cuoce una volta per mondo (fondali, isole, coste, curve di livello, barriera,
//     piste, strade, edifici, muri invisibili tratteggiati) quando il mondo si prepara, non al primo disegno; sopra,
//     navi e aerei con la loro sagoma girata dove vanno (rossi i nemici, blu gli amici), contraerea, aerei a terra e
//     mezzi, le incursioni con la freccia verso Midway, il bersaglio principale e la scia dell'aereo.
//   in basso al centro: anemometro (km/h), bussola con la prua (HDG) e altimetro (metri, due lancette)
//
// I segni sopra i bersagli (e le loro barre della vita) non stanno più qui: li disegna la scena in 3D
// (grafica/segni.js), così non finiscono mai davanti al proprio aereo.
// Tutto in un solo <canvas> 2D, ridisegnato a ogni fotogramma: costa poco anche sul telefono (nessun elemento HTML
// da spostare). La mappa si ricompone 20 volte al secondo in una tela a parte e a ogni fotogramma si gira soltanto.
// Solo grafica: legge la partita e non la cambia.

import { quotaSuolo, AREA } from './sim/mondo.js';
import { RILIEVI } from './sim/rilievi.js';
import { TIPI_NAVE } from './sim/navi.js';
import { MIDWAY, MODELLI_BATTAGLIA } from './sim/battaglia.js';
import { STATO } from './sim/nemici.js';
import { amica } from './squadre.js';
import { piantaBasi } from './grafica/basi.js';
import { CABINA } from './grafica/cabine.js';
import { PRIMO } from './aerei/index.js';
import { t as trad, ROSA } from './lingua.js';

const OTTONE = '#b8925a', OTTONE_SCURO = '#6e5430', CREMA = '#efe4c4', QUADRANTE = '#15130f', LANCETTA = '#ff9a2e';
const FONT = 'Georgia, "Times New Roman", serif';
// colori: ogni nemico rosso, gli amici blu (come i segni in 3D); l'ambra per il bersaglio preso
const VERDE = '#5ee87a', ROSSO = '#ff3b30', BLU = '#5aa0ff', AMBRA = '#ffb53d', SCURO = 'rgba(8,10,12,.62)';
// la luce del collimatore a riflessione in cabina (vedi riflettore): arancione, giallo col bersaglio vicino
const ARANCIO = '#ffa040', GIALLO = '#ffd860';
// le misure del collimatore della cabina: il raggio minimo dell'anello in px (il valore va con la focale, vedi
// raggioCabina) e la lastra di vetro disegnata in raggi (mezza larghezza, sopra, sotto), che serve solo senza l'immagine
// della cabina: in cabina vetro e cornice sono quelli dell'immagine (grafica/cabine.js, cabinaSotto)
const RIFL = { min: 30, largo: 1.75, sopra: 1.55, sotto: 1.5 };
// la carta: terra, costa, terra nemica
const TERRA = [196, 180, 132], TERRA_NEMICA = '#a8735a', COSTA = '#4a3b24';
// fondale: dal blu dell'oceano al turchese della laguna (quota in metri → colore)
const FONDALE = [[-260, [17, 40, 50]], [-60, [27, 60, 72]], [-14, [38, 92, 104]], [-2.5, [58, 128, 134]], [0, [74, 146, 146]]];
// rilievi: colore per quota (sabbia, verde, bruno, roccia)
const QUOTE = [[0, [196, 180, 132]], [60, [150, 158, 102]], [250, [118, 126, 84]], [520, [128, 104, 76]], [900, [152, 144, 134]]];

const telefono = typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches;
const LATO = 25000;                       // la carta cotta: 25 km di lato intorno al centro dell'area
const RIS = telefono ? 512 : 1024;        // pixel di lato della carta cotta (circa 25 m per pixel sul computer)
const CAMPIONI = 128;                     // campioni del fondale per lato (uno ogni 195 m, poi sfumati)
const VISTA = 5000;                       // raggio della mappa in metri
const RIF = 100;                          // raggio della mappa (px) per cui si scelgono gli spessori della carta cotta
const X0 = AREA.cx - LATO / 2, Z0 = AREA.cz - LATO / 2;
const B17 = MODELLI_BATTAGLIA.indexOf('b17');
// lunghezza minima di una nave sulla mappa (px a raggio 100): portaerei, incrociatore, cacciatorpediniere, trasporto
const NAVE_MIN = [9, 7.5, 5, 6];
const SCIA = 48, SCIA_OGNI = 0.4;         // la scia dell'aereo: 48 punti, uno ogni 0,4 s (circa 19 s)
const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
const SCHIERE = [false, true];             // prima i nemici, poi gli amici (amica(squadra))
const NEMICHE_PRIMA = [true, false];       // i nomi delle isole: prima quello nemico, poi gli amici (che gli fanno posto)

// colore da una scala a gradini [[quota, [r, g, b]], ...], sfumato tra un gradino e l'altro
function scala(gradini, q, out) {
  if (q <= gradini[0][0]) { const c = gradini[0][1]; out[0] = c[0]; out[1] = c[1]; out[2] = c[2]; return out; }
  for (let i = 1; i < gradini.length; i++) {
    const [q1, c1] = gradini[i];
    if (q <= q1) {
      const [q0, c0] = gradini[i - 1], t = (q - q0) / (q1 - q0);
      out[0] = c0[0] + (c1[0] - c0[0]) * t; out[1] = c0[1] + (c1[1] - c0[1]) * t; out[2] = c0[2] + (c1[2] - c0[2]) * t;
      return out;
    }
  }
  const c = gradini[gradini.length - 1][1]; out[0] = c[0]; out[1] = c[1]; out[2] = c[2];
  return out;
}

// quadrati che marciano: i tratti della curva di livello `liv` su una griglia di (n+1)×(n+1) quote H, aggiunti al
// percorso corrente. (ax, az) è il nodo (0, 0) in pixel, (sx, sz) i pixel per cella
const TRATTI = [null, [3, 0], [0, 1], [3, 1], [1, 2], [3, 0, 1, 2], [0, 2], [3, 2], [2, 3], [0, 2], [0, 1, 2, 3], [1, 2], [1, 3], [0, 1], [0, 3], null];
function curveDiLivello(cg, H, n, liv, ax, az, sx, sz) {
  const px = [0, 0, 0, 0], pz = [0, 0, 0, 0];
  for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) {
    const k = j * (n + 1) + i;
    const a = H[k] - liv, b = H[k + 1] - liv, c = H[k + n + 2] - liv, d = H[k + n + 1] - liv;
    const t = TRATTI[(a > 0 ? 1 : 0) | (b > 0 ? 2 : 0) | (c > 0 ? 4 : 0) | (d > 0 ? 8 : 0)];
    if (!t) continue;
    // i punti sui quattro lati: alto (a-b), destra (b-c), basso (d-c), sinistra (a-d)
    px[0] = i + a / (a - b); pz[0] = j;
    px[1] = i + 1; pz[1] = j + b / (b - c);
    px[2] = i + d / (d - c); pz[2] = j + 1;
    px[3] = i; pz[3] = j + a / (a - d);
    for (let s = 0; s < t.length; s += 2) {
      cg.moveTo(ax + px[t[s]] * sx, az + pz[t[s]] * sz);
      cg.lineTo(ax + px[t[s + 1]] * sx, az + pz[t[s + 1]] * sz);
    }
  }
}

// ---- la carta del mondo, cotta una volta: fondale, isole, rilievi, barriera, piste, strade, edifici, confini ----
// partita: serve solo per la pianta delle basi (gli edifici stanno dove non ci sono aerei e contraerea)
function cuoci(partita) {
  const m = partita.terreno;
  const c = document.createElement('canvas'); c.width = c.height = RIS;
  const cg = c.getContext('2d');
  const kb = RIS / LATO;                  // pixel della carta per metro
  const u = kb * VISTA / RIF;             // un pixel della mappa (a raggio 100) in pixel della carta
  const X = x => (x - X0) * kb, Z = z => (z - Z0) * kb;
  const col = [0, 0, 0];

  // fondale: pochi campioni del suolo vero, poi sfumati (la terra qui sotto fa da bassofondo intorno alle coste)
  const fondo = document.createElement('canvas'); fondo.width = fondo.height = CAMPIONI;
  const fg = fondo.getContext('2d'), img = fg.createImageData(CAMPIONI, CAMPIONI);
  for (let j = 0; j < CAMPIONI; j++) for (let i = 0; i < CAMPIONI; i++) {
    const q = quotaSuolo(m, X0 + (i + 0.5) * LATO / CAMPIONI, Z0 + (j + 0.5) * LATO / CAMPIONI);
    scala(FONDALE, q, col);
    const o = (j * CAMPIONI + i) * 4;
    img.data[o] = col[0]; img.data[o + 1] = col[1]; img.data[o + 2] = col[2]; img.data[o + 3] = 255;
  }
  fg.putImageData(img, 0, 0);
  cg.imageSmoothingEnabled = true; cg.imageSmoothingQuality = 'high';
  cg.drawImage(fondo, 0, 0, RIS, RIS);
  cg.lineCap = 'round'; cg.lineJoin = 'round';

  // la barriera corallina dell'atollo: un anello puntinato
  cg.setLineDash([1.5 * u, 2.5 * u]); cg.strokeStyle = 'rgba(214,240,232,.55)'; cg.lineWidth = 1.1 * u;
  if (!m.atollo.assente) { cg.beginPath(); cg.arc(X(m.atollo.cx), Z(m.atollo.cz), m.atollo.r * kb, 0, Math.PI * 2); cg.stroke(); }
  cg.setLineDash([]);

  // i rilievi veri: colore per quota dalla loro griglia, poi la costa e una curva ogni 200 m
  for (const r of RILIEVI) {
    const d = r.d, n = d.n, H = new Float32Array((n + 1) * (n + 1));
    const tinta = document.createElement('canvas'); tinta.width = tinta.height = n + 1;
    const tg = tinta.getContext('2d'), ti = tg.createImageData(n + 1, n + 1);
    let alto = 0;
    for (let iz = 0; iz <= n; iz++) for (let ix = 0; ix <= n; ix++) {
      const k = iz * (n + 1) + ix;
      let y = (d.dm[k] / 10 - r.giu) * r.scala;
      const bordo = Math.min(ix, n - ix, iz, n - iz) / n;   // come quotaRilievi: verso il bordo il fondo scende
      if (bordo < 0.1) y -= (1 - bordo * 10) * 150;
      H[k] = y; if (y > alto) alto = y;
      scala(QUOTE, y, col);
      ti.data[k * 4] = col[0]; ti.data[k * 4 + 1] = col[1]; ti.data[k * 4 + 2] = col[2]; ti.data[k * 4 + 3] = y > 0 ? 255 : 0;
    }
    tg.putImageData(ti, 0, 0);
    const ax = X(r.x + d.x0 * r.scala), az = Z(r.z + d.z0 * r.scala), sx = r.dx * r.scala * kb, sz = r.dz * r.scala * kb;
    cg.drawImage(tinta, ax - sx / 2, az - sz / 2, (n + 1) * sx, (n + 1) * sz);
    cg.beginPath();
    for (let liv = 200; liv < alto; liv += 200) curveDiLivello(cg, H, n, liv, ax, az, sx, sz);
    cg.strokeStyle = 'rgba(70,52,30,.5)'; cg.lineWidth = 0.6 * u; cg.stroke();
    cg.beginPath(); curveDiLivello(cg, H, n, 0, ax, az, sx, sz);
    cg.strokeStyle = 'rgba(222,242,236,.35)'; cg.lineWidth = 2.6 * u; cg.stroke();   // la risacca
    cg.strokeStyle = COSTA; cg.lineWidth = 0.9 * u; cg.stroke();
  }

  // le isole di Midway e la base nemica: poligoni veri, risacca intorno, la nemica tinta di rosso bruno
  const etichette = [];
  for (const i of m.isole) {
    const p = i.p, forma = new Path2D();
    forma.moveTo(X(p[0]), Z(p[1]));
    for (let k = 2; k < p.length; k += 2) forma.lineTo(X(p[k]), Z(p[k + 1]));
    forma.closePath();
    cg.strokeStyle = 'rgba(222,242,236,.4)'; cg.lineWidth = 2.8 * u; cg.stroke(forma);
    cg.fillStyle = i.nemica ? TERRA_NEMICA : `rgb(${TERRA[0]},${TERRA[1]},${TERRA[2]})`; cg.fill(forma);
    if (i.monte) {
      // il cono del vulcano: un anello ogni 30 m di quota, ricavato dalla forma del cono (vedi quotaSuolo)
      const mo = i.monte, f = dm => (1 - dm) * (1 - dm) * (1 + dm * 0.6);
      cg.save(); cg.clip(forma);
      for (let liv = 30; liv < mo.h; liv += 30) {
        let lo = 0, hi = 1;
        for (let it = 0; it < 18; it++) { const mid = (lo + hi) / 2; if (f(mid) * mo.h > liv) lo = mid; else hi = mid; }
        cg.beginPath(); cg.arc(X(mo.x), Z(mo.z), lo * mo.r * kb, 0, Math.PI * 2);
        cg.fillStyle = 'rgba(70,40,24,.13)'; cg.fill();
        cg.strokeStyle = 'rgba(64,38,22,.5)'; cg.lineWidth = 0.6 * u; cg.stroke();
      }
      cg.restore();
    }
    cg.strokeStyle = COSTA; cg.lineWidth = 0.9 * u; cg.stroke(forma);
    // il nome va sotto l'isola, non sopra: serve il centro e quanto è larga (dal poligono)
    let x0 = Infinity, x1 = -Infinity, z0 = Infinity, z1 = -Infinity;
    for (let k = 0; k < p.length; k += 2) { x0 = Math.min(x0, p[k]); x1 = Math.max(x1, p[k]); z0 = Math.min(z0, p[k + 1]); z1 = Math.max(z1, p[k + 1]); }
    const raggio = Math.max(x1 - x0, z1 - z0) * 0.4;
    // la base nemica si chiama così e basta: il nome dello scenario («EAST») si confondeva con EASTERN I.
    if (i.nemica) etichette.push({ x: m.base.cx, z: m.base.cz, raggio, testo: trad('ENEMY BASE'), nemica: true });
    else if (i.nome === 'Eastern Island' || i.nome === 'Sand Island') {
      etichette.push({ x: (x0 + x1) / 2, z: (z0 + z1) / 2, raggio, testo: trad(i.etichetta || (i.nome === 'Eastern Island' ? 'EASTERN I.' : 'SAND I.')), nemica: false });
    }
  }

  // strade dei mezzi (anelli chiusi) e strade delle basi, poi gli edifici: piccoli e scuri, come su una carta
  cg.strokeStyle = '#857659'; cg.lineWidth = Math.max(0.7 * u, 7 * kb);
  cg.beginPath();
  for (const st of m.strade) { cg.moveTo(X(st[0][0]), Z(st[0][1])); for (let k = 1; k < st.length; k++) cg.lineTo(X(st[k][0]), Z(st[k][1])); cg.closePath(); }
  let P = null;
  try { P = piantaBasi(m, partita); } catch { P = null; }   // la pianta è un di più: senza, la carta resta valida
  if (P) for (const st of P.strade) { const q = st.punti; cg.moveTo(X(q[0][0]), Z(q[0][1])); for (let k = 1; k < q.length; k++) cg.lineTo(X(q[k][0]), Z(q[k][1])); }
  cg.stroke();
  // le piste, larghe quanto sono, col cuore chiaro
  for (const p of m.piste) {
    cg.beginPath(); cg.moveTo(X(p.ax), Z(p.az)); cg.lineTo(X(p.bx), Z(p.bz));
    cg.lineCap = 'butt';
    cg.strokeStyle = '#4f4d47'; cg.lineWidth = Math.max(1.3 * u, p.largo * kb); cg.stroke();
    cg.strokeStyle = '#ddd5bf'; cg.lineWidth = Math.max(0.45 * u, p.largo * kb * 0.3); cg.stroke();
    cg.lineCap = 'round';
  }
  if (P) {
    cg.fillStyle = '#3f3528';
    for (const e of P.hangar) { const l = Math.max(1.1 * u, Math.max(e.w, e.d) * kb); cg.fillRect(X(e.x) - l / 2, Z(e.z) - l / 2, l, l); }
    for (const e of P.baracche) { const l = Math.max(0.8 * u, Math.max(e.w, e.d) * kb); cg.fillRect(X(e.x) - l / 2, Z(e.z) - l / 2, l, l); }
    cg.beginPath();
    for (const e of [...P.serbatoi, ...P.bunker, ...P.torri]) { cg.moveTo(X(e.x) + 0.55 * u, Z(e.z)); cg.arc(X(e.x), Z(e.z), 0.55 * u, 0, Math.PI * 2); }
    cg.fill();
  }

  // muri invisibili intorno ai rilievi: tratteggio rosso, sopra non si vola
  const trama = document.createElement('canvas'); trama.width = trama.height = Math.max(4, Math.round(3.5 * u));
  const tr = trama.getContext('2d'), L = trama.width;
  tr.strokeStyle = 'rgba(255,70,50,.55)'; tr.lineWidth = Math.max(1, 0.45 * u);
  tr.beginPath(); tr.moveTo(-1, L + 1); tr.lineTo(L + 1, -1); tr.moveTo(-1, 1); tr.lineTo(1, -1); tr.moveTo(L - 1, L + 1); tr.lineTo(L + 1, L - 1); tr.stroke();
  const motivo = cg.createPattern(trama, 'repeat');
  for (const r of RILIEVI) {
    if (!r.vieto) continue;
    cg.beginPath(); cg.arc(X(r.x), Z(r.z), r.vieto * kb, 0, Math.PI * 2);
    cg.fillStyle = motivo; cg.globalAlpha = 0.75; cg.fill(); cg.globalAlpha = 1;
    cg.strokeStyle = 'rgba(255,80,60,.75)'; cg.lineWidth = 0.8 * u; cg.stroke();
  }
  // il confine dell'area: fuori più scuro, sul bordo il tratteggio rosso di sempre
  cg.beginPath(); cg.rect(0, 0, RIS, RIS); cg.arc(X(AREA.cx), Z(AREA.cz), AREA.muro * kb, 0, Math.PI * 2, true);
  cg.fillStyle = 'rgba(4,8,12,.34)'; cg.fill();
  cg.setLineDash([5 * u, 4 * u]); cg.strokeStyle = 'rgba(255,90,61,.85)'; cg.lineWidth = 1.5 * u;
  cg.beginPath(); cg.arc(X(AREA.cx), Z(AREA.cz), AREA.muro * kb, 0, Math.PI * 2); cg.stroke();
  cg.setLineDash([]);

  return { tela: c, etichette };
}

export function creaHud(canvas, scena) {
  const g = canvas.getContext('2d');
  let w = 0, h = 0, dpr = 1;
  // segnali della radio (24/11): dove succede quello che dice la radio. Lampeggiano sulla mappa e sullo schermo
  // (fuori schermo, una freccia sul bordo che indica da che parte girare) per `durata` secondi
  // Sullo schermo l'anello lo disegnano i segni (grafica/segni.js, così non copre mai il proprio aereo): qui si decide
  // quali (anello = true) e si scrivono nome e distanza
  const segnali = [];
  if (scena.segnali) scena.segnali(segnali);
  function segnala(x, y, z, amico, testo, durata = 10) {
    for (let i = segnali.length - 1; i >= 0; i--) if (Math.hypot(segnali[i].x - x, segnali[i].z - z) < 600) segnali.splice(i, 1);
    segnali.push({ x, y, z, amico, testo, fino: performance.now() / 1000 + durata, anello: false });
    while (segnali.length > 4) segnali.shift();
  }
  const acceso = () => (performance.now() / 1000 * 2.4) % 1 < 0.62;   // lampeggio, due volte e mezzo al secondo
  // i nomi scritti sulla minimappa in questo giro (x0, y0, x1, y1): per non scriverne due uno sopra l'altro
  const scritti = [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]];
  let nScritti = 0;
  // l'ultimo centro del collimatore (px), o null, e il suo raggio d'ingombro: i segnali radio non si scrivono lì sopra
  let mirX = null, mirY = null, mirR = 56;
  // (16/12) comandi a schermo: per i mancini (opzione LEFT-HANDED) i pulsanti stanno a sinistra, quindi la minimappa e la chat della radio
  // passano a destra; kT è la grandezza dei pulsanti (opzione BUTTON SIZE), che sposta in alto la chat dove serve
  let mancino = false, kT = 1;

  // Dove va una freccia fuori schermo (quella del bersaglio, vedi main.js, e quelle dei segnali radio) che punta
  // nella direzione ang (radianti, in pixel: 0 = destra, PI/2 = giù). Corre su un ovale che lascia liberi la minimappa,
  // gli strumenti, i pulsanti del telefono a destra, la chat della radio in basso a sinistra e, nella metà bassa, il
  // riquadro del proprio aereo visto da dietro.
  // Restituisce { x, y, su }: su = true nella metà bassa (la distanza va scritta sopra la freccia, non sotto).
  // memoria: un oggetto { lato } per ricordare da che parte scansare l'aereo (niente salti con un bersaglio dritto dietro)

  // la minimappa in basso a sinistra (vedi disegna): grande uguale sul telefono, un po' più grande sugli schermi grandi.
  // r = raggio, (mx, my) = centro, in px
  // (18/12) telefono IN PIEDI: i tre quadranti stanno in fila a sinistra di BOOST (raggio QV, il primo a 14 px dal bordo: 3 × 2 × QV + margini ≤ 190 px,
  // BOOST comincia a ~200 px) e la minimappa sale sopra di loro; prima i quadranti stavano al centro, sotto la minimappa e dietro BOOST e FIRE
  const QV = 27;
  const verticale = (w, h) => telefono && h > w && Math.min(w, h) < 500;
  const passoQV = 2 * QV + 4;
  // (18/12, rientro della carta tattica) un tocco breve sulla minimappa, o il tasto N, la ingrandisce con la legenda (chi è chi); di nuovo e torna piccola.
  // In orizzontale la carta grande resta in basso a sinistra; in verticale sale sotto i contatori (in basso starebbe sopra i quadranti e i pulsanti).
  // `piccola` chiede la misura piccola anche a carta grande: la chat della radio sta sempre appoggiata sopra la carta piccola
  let grande = false;
  function posMappa(w, h, piccola) {
    const piccolo = Math.min(w, h) < 500;
    let r = piccolo ? 64 : Math.round(Math.min(124, Math.max(100, Math.min(w, h) * 0.14)));
    if (grande && !piccola) {
      const alto = h > w;
      r = alto ? Math.min(150, Math.round(w * 0.36)) : Math.round(Math.min(h * 0.27, w * 0.2));
      return { piccolo, r, mx: mancino ? w - 16 - r - 4 : 16 + r + 4, my: alto ? 92 + r : h - r - 30, grande: true };
    }
    if (verticale(w, h)) return { piccolo, r, mx: mancino ? w - 16 - r - 4 : 16 + r + 4, my: h - QV * 2 - 12 - 8 - r };
    return { piccolo, r, mx: mancino ? w - 16 - r - 4 : 16 + r + 4, my: h - r - 4 - (piccolo ? 12 : 18) };
  }
  function commutaMappa() { grande = !grande; misura(); return grande; }
  // il cerchio da toccare per ingrandire o rimpicciolire la mappa (px dello schermo): centro e raggio
  function riquadroMappa() { const m = posMappa(w, h); return { x: m.mx, y: m.my, r: m.r, grande }; }
  // (12/12, piano W3) la chat della radio (#radio in stile.css, righe da radio.js): a sinistra, appoggiata sopra la
  // minimappa (e sopra la scritta dei 3 km che sporge dalla carta). Larga 34 caratteri sul telefono e 42 sugli schermi grandi (Courier Prime: ogni carattere è 0,6 del
  // corpo), mai più del 62% dello schermo; alta quanto tre frasi di due righe. Le frecce (posFreccia) la scansano anche
  // quando la radio tace, così non saltano quando arriva una frase. misura() scrive fondo, larghezza e corpo sul #hud.
  // Restituisce dx (il bordo destro), cima e fondo (px dall'alto), larga e corpo (px)
  function zonaChat(w, h) {
    const m = posMappa(w, h, true), corpo = m.piccolo ? 12.5 : 14, sx = 16;   // sempre la carta piccola: a carta grande la chat (in orizzontale) si nasconde, in verticale sta già in alto
    const larga = Math.round(Math.min((m.piccolo ? 34 : 42) * 0.6 * corpo, w * 0.62 - sx));
    let fondo = m.my - m.r - (m.piccolo ? 14 : 24);
    // sul telefono stretto, in verticale, la chat finirebbe dietro i pulsanti a destra (#pulsanti in stile.css: a
    // 16 px dal bordo, larghi 220 px con VIEW, alti 230 px con LOOK BACK, più il margine sicuro dell'iPhone, 34 px):
    // allora sale sopra di loro
    if (telefono && sx + larga + 8 > w - 252 * kT) fondo = Math.min(fondo, h - 272 * kT);
    const alta = Math.ceil(3 * 2 * corpo * 1.3 + 2 * 5);
    return { dx: sx + larga, cima: fondo - alta, fondo, larga, corpo };
  }
  // l'altezza dello schermo (0..1) a cui la camera tiene il proprio aereo visto da dietro (scena.js, altezzaAereo)
  const altezzaAereo = () => (scena.altezzaAereo ? scena.altezzaAereo() : 0.5);
  // quanto è grande l'aereo rispetto alle misure qui sotto (prese il 3/12 con la camera a 24 m; dal 5/12 sta più vicina)
  const scalaAereo = () => (scena.scalaAereo ? scena.scalaAereo() : 1);
  // per i mancini si calcola tutto come per i destri e si specchia: l'ovale è simmetrico e la chat «a sinistra» diventa quella a destra
  function posFreccia(w, h, ang, memoria) {
    if (!mancino) return posFrecciaBase(w, h, ang, memoria);
    const r = posFrecciaBase(w, h, Math.PI - ang, memoria);
    return { ...r, x: w - r.x };
  }
  function posFrecciaBase(w, h, ang, memoria) {
    const piccolo = Math.min(w, h) < 500, q = piccolo ? 34 : 46;
    const cima = h - (piccolo ? 12 : 18) - q * 2.08;   // il bordo d'ottone in cima ai tre quadranti (vedi disegna)
    const c = Math.cos(ang), sn = Math.sin(ang), cy = 0.40 * h;
    // sul telefono a destra ci sono i pulsanti (210 px): l'ovale si stringe; sul computer arriva quasi al bordo
    let rx = telefono ? Math.max(80, w / 2 - 212) : w / 2 - 44, ry = sn < 0 ? cy - 76 : cima - 28 - cy;
    let t = 1 / Math.hypot(c / rx, sn / ry);
    let x = w / 2 + c * t, y = cy + sn * t;
    // (12/12) la chat della radio in basso a sinistra (zonaChat), con 26 px di margine. Se finisce prima del centro
    // dello schermo, a sinistra l'ovale si stringe fin dove la chat finisce, ma solo all'altezza della chat (si passa
    // dolcemente da un ovale all'altro nei 50 px sopra, niente salti). Se arriva oltre il centro (telefono in
    // verticale), tutta la metà bassa dell'ovale resta sopra la chat: la freccia si ferma dove la sua direzione
    // incontra la riga del margine.
    const zc = zonaChat(w, h), bordo = zc.dx + 26, tetto = zc.cima - 26;
    if (bordo < w / 2) {
      if (c < 0 && y > tetto - 80) {
        const k = Math.min(1, (y - tetto + 80) / 50), liscio = k * k * (3 - 2 * k);
        rx += (w / 2 - bordo - rx) * liscio;
        t = 1 / Math.hypot(c / rx, sn / ry); x = w / 2 + c * t; y = cy + sn * t;
      }
    } else if (sn > 0 && y > tetto && tetto > cy) {
      t = (tetto - cy) / sn; x = w / 2 + c * t; y = tetto;
    }
    // nella metà bassa mai sopra il proprio aereo (da dietro sta tra w/2 ± 0,23 h e, in altezza, da 0,06 h sopra a
    // 0,16 h sotto l'origine del modello, che la camera tiene a `ca`, vedi altezzaAereo in scena.js; misure per la camera
    // del 3/12, scalate con l'aereo): si sposta di lato
    const sa = scalaAereo(), lato = 0.23 * sa * h + 31, ca = altezzaAereo();
    if (sn > 0 && Math.abs(x - w / 2) < lato && y + 24 > (ca - 0.06 * sa) * h && y - 38 < (ca + 0.16 * sa) * h) {
      let verso = c < 0 ? -1 : 1;
      if (memoria) {
        // si cambia lato solo quando il bersaglio è passato bene dall'altra parte
        if (memoria.lato && Math.abs(c) < 0.05) verso = memoria.lato;
        memoria.lato = verso;
      }
      x = w / 2 + verso * lato;
    }
    // (12/12) scansando l'aereo può finire sulla chat della radio: allora si ferma sopra la chat
    if (x < bordo && y > tetto) y = tetto;
    return { x, y, su: sn > 0 };
  }

  function misura() {
    dpr = Math.min(2, window.devicePixelRatio || 1);
    w = window.innerWidth; h = window.innerHeight;
    canvas.width = Math.round(w * dpr); canvas.height = Math.round(h * dpr);
    canvas.style.width = w + 'px'; canvas.style.height = h + 'px';
    compostaAl = -1;
    // (12/12) il posto della chat della radio, per #radio in stile.css
    const zc = zonaChat(w, h), hud = canvas.parentElement;
    if (hud) {
      hud.style.setProperty('--chat-fondo', `${h - zc.fondo}px`);
      hud.style.setProperty('--chat-larga', `${zc.larga}px`);
      hud.style.setProperty('--chat-corpo', `${zc.corpo}px`);
    }
  }

  // ---- le carte cotte, una per mondo (al massimo le ultime due: quella in volo e la prossima) ----
  const carte = new Map();
  function prepara(partita) {
    const seme = partita && partita.terreno && partita.terreno.seme;
    if (seme === undefined || carte.has(seme)) return;
    carte.set(seme, cuoci(partita));
    while (carte.size > 2) carte.delete(carte.keys().next().value);
  }
  // la carta cotta di questo mondo con la sua posizione, per il menu (miniature dei campi e radar): niente di nuovo
  // da cuocere, è la stessa della minimappa
  function carta(partita) {
    prepara(partita);
    const c = partita && partita.terreno && carte.get(partita.terreno.seme);
    return c ? { tela: c.tela, x0: X0, z0: Z0, lato: LATO } : null;
  }

  // ---- quadrante tondo d'epoca: cornice d'ottone, fondo nero, tacche e numeri ----
  function quadrante(cx, cy, r, titolo) {
    const grad = g.createRadialGradient(cx - r * 0.3, cy - r * 0.3, r * 0.2, cx, cy, r * 1.08);
    grad.addColorStop(0, '#e2c58f'); grad.addColorStop(1, OTTONE_SCURO);
    g.beginPath(); g.arc(cx, cy, r * 1.08, 0, Math.PI * 2); g.fillStyle = grad; g.fill();
    g.beginPath(); g.arc(cx, cy, r, 0, Math.PI * 2); g.fillStyle = QUADRANTE; g.fill();
    g.fillStyle = 'rgba(239,228,196,.55)'; g.font = `${Math.round(r * 0.17)}px ${FONT}`; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.fillText(titolo, cx, cy - r * 0.42);
  }
  // tacche su un arco da a0 a a1 (radianti, 0 = in alto, senso orario), n intervalli, numeri ogni `ogni`
  function tacche(cx, cy, r, a0, a1, n, ogni, etichetta) {
    g.strokeStyle = CREMA; g.fillStyle = CREMA;
    g.font = `bold ${Math.round(r * 0.2)}px ${FONT}`;
    for (let i = 0; i <= n; i++) {
      const a = a0 + (a1 - a0) * i / n, grande = i % ogni === 0;
      const s = Math.sin(a), c = -Math.cos(a);
      g.lineWidth = grande ? 2 : 1;
      g.beginPath(); g.moveTo(cx + s * r * (grande ? 0.78 : 0.86), cy + c * r * (grande ? 0.78 : 0.86)); g.lineTo(cx + s * r * 0.95, cy + c * r * 0.95); g.stroke();
      if (grande && etichetta) { const t = etichetta(i); if (t !== '') g.fillText(t, cx + s * r * 0.6, cy + c * r * 0.6); }
    }
  }
  function lancetta(cx, cy, r, a, lunga, larga, colore = LANCETTA) {
    const s = Math.sin(a), c = -Math.cos(a);
    g.strokeStyle = colore; g.lineWidth = larga; g.lineCap = 'round';
    g.beginPath(); g.moveTo(cx - s * r * 0.12, cy - c * r * 0.12); g.lineTo(cx + s * r * lunga, cy + c * r * lunga); g.stroke();
  }
  function perno(cx, cy, r) { g.beginPath(); g.arc(cx, cy, r * 0.08, 0, Math.PI * 2); g.fillStyle = OTTONE; g.fill(); }
  // il numero in una finestrella sotto il perno (più in alto dei numeri del quadrante, che non deve coprire)
  function cifra(cx, cy, r, testo) {
    g.font = `bold ${Math.round(r * 0.19)}px ${FONT}`; g.textAlign = 'center'; g.textBaseline = 'middle';
    const w = g.measureText(testo).width + r * 0.14, h = r * 0.24, y = cy + r * 0.3;
    g.fillStyle = 'rgba(4,6,6,.92)'; g.fillRect(cx - w / 2, y - h / 2, w, h);
    g.strokeStyle = OTTONE_SCURO; g.lineWidth = 1; g.strokeRect(cx - w / 2, y - h / 2, w, h);
    g.fillStyle = CREMA; g.fillText(testo, cx, y + 0.5);
  }

  // anemometro: 0..700 km/h su tre quarti di giro
  function velocita(cx, cy, r, kmh) {
    quadrante(cx, cy, r, 'KM/H');
    const a0 = -Math.PI * 0.75, a1 = Math.PI * 0.75;
    tacche(cx, cy, r, a0, a1, 14, 2, i => (i % 4 === 0 ? String(i * 50) : ''));
    lancetta(cx, cy, r, a0 + (a1 - a0) * Math.min(1, kmh / 700), 0.8, Math.max(2, r * 0.06));
    perno(cx, cy, r); cifra(cx, cy, r, String(Math.round(kmh)));
  }
  // altimetro: lancetta lunga = centinaia di metri (un giro = 1000 m), corta = migliaia
  function altimetro(cx, cy, r, m) {
    quadrante(cx, cy, r, 'ALT');
    tacche(cx, cy, r, 0, Math.PI * 2 * 0.9, 9, 1, i => String(i));
    lancetta(cx, cy, r, (m / 10000) * Math.PI * 2, 0.5, Math.max(3, r * 0.09), CREMA);
    lancetta(cx, cy, r, ((m % 1000) / 1000) * Math.PI * 2, 0.82, Math.max(2, r * 0.05));
    perno(cx, cy, r); cifra(cx, cy, r, `${Math.round(m)} M`);
  }
  // bussola: la rosa gira, in alto la prua; sotto la prua in gradi
  function bussola(cx, cy, r, prua) {
    quadrante(cx, cy, r, '');
    const rosa = -prua * Math.PI / 180;
    g.save(); g.translate(cx, cy); g.rotate(rosa);
    g.strokeStyle = CREMA; g.fillStyle = CREMA; g.textAlign = 'center'; g.textBaseline = 'middle';
    for (let i = 0; i < 36; i++) {
      const a = i * Math.PI / 18, grande = i % 9 === 0, s = Math.sin(a), c = -Math.cos(a);
      g.lineWidth = grande ? 2 : 1;
      g.beginPath(); g.moveTo(s * r * (i % 3 === 0 ? 0.8 : 0.88), c * r * (i % 3 === 0 ? 0.8 : 0.88)); g.lineTo(s * r * 0.95, c * r * 0.95); g.stroke();
      if (grande) {
        g.save(); g.translate(s * r * 0.62, c * r * 0.62); g.rotate(a);
        g.font = `bold ${Math.round(r * 0.24)}px ${FONT}`; g.fillStyle = i === 0 ? LANCETTA : CREMA;
        g.fillText(ROSA[i / 9], 0, 0); g.restore();
      }
    }
    g.restore();
    // la linea di fede (la prua) in alto e l'aereo al centro
    g.fillStyle = LANCETTA;
    g.beginPath(); g.moveTo(cx, cy - r * 0.98); g.lineTo(cx - r * 0.09, cy - r * 0.8); g.lineTo(cx + r * 0.09, cy - r * 0.8); g.fill();
    aereo(g, cx, cy - r * 0.06, r * 0.22, 0, CREMA);
    cifra(cx, cy, r, `HDG ${String(Math.round(prua) % 360).padStart(3, '0')}`);
  }

  // ---- minimappa ----
  // la tela dove si compone la mappa (20 volte al secondo) e, a ogni fotogramma, la si gira dell'angolo in più
  const tela = document.createElement('canvas'), mg = tela.getContext('2d');
  let compostaAl = -1, angComposta = 0, cartaComposta = null;
  // la scia dell'aereo: un anello di punti (x, z)
  const scia = new Float32Array(SCIA * 2);
  let sciaN = 0, sciaI = 0, sciaAl = -1, sciaPasso = -1;
  function aggiornaScia(s, ora) {
    if (s.passo < sciaPasso) sciaN = 0;   // partita nuova
    sciaPasso = s.passo;
    if (ora - sciaAl < SCIA_OGNI) return;
    sciaAl = ora;
    const ul = (sciaI + SCIA - 1) % SCIA;
    // un salto (l'aereo che riparte dopo essere caduto): la scia ricomincia
    if (sciaN && Math.hypot(scia[ul * 2] - s.pos[0], scia[ul * 2 + 1] - s.pos[2]) > 500) sciaN = 0;
    scia[sciaI * 2] = s.pos[0]; scia[sciaI * 2 + 1] = s.pos[2];
    sciaI = (sciaI + 1) % SCIA; if (sciaN < SCIA) sciaN++;
  }

  // una nave vista dall'alto: prua a punta verso (fx, fz), lunga l, aggiunta al percorso corrente
  function scafo(cg, x, y, l, fx, fz) {
    const n = Math.hypot(fx, fz) || 1, ax = fx / n * l, az = fz / n * l, bx = -az * 0.2, bz = ax * 0.2;
    cg.moveTo(x + ax * 0.5, y + az * 0.5);
    cg.lineTo(x + ax * 0.22 + bx, y + az * 0.22 + bz);
    cg.lineTo(x - ax * 0.5 + bx * 0.85, y - az * 0.5 + bz * 0.85);
    cg.lineTo(x - ax * 0.5 - bx * 0.85, y - az * 0.5 - bz * 0.85);
    cg.lineTo(x + ax * 0.22 - bx, y + az * 0.22 - bz);
    cg.closePath();
  }

  // compone la mappa nella tela a parte: carta, nomi delle isole, scia, incursioni, navi, bersagli a terra, aerei, segnali
  function componi(s, r, ang, carta) {
    const S = Math.ceil((2 * r + 2) * dpr);
    if (tela.width !== S) { tela.width = tela.height = S; }
    mg.setTransform(1, 0, 0, 1, 0, 0); mg.clearRect(0, 0, S, S);
    mg.setTransform(dpr, 0, 0, dpr, S / 2, S / 2);
    const k = r / VISTA, px = s.pos[0], pz = s.pos[2], sc = clamp(r / RIF, 0.72, 1.25);
    const ca = Math.cos(ang), sa = Math.sin(ang);
    mg.save();
    mg.beginPath(); mg.arc(0, 0, r, 0, Math.PI * 2); mg.clip();
    mg.fillStyle = 'rgb(17,40,50)'; mg.fillRect(-r, -r, 2 * r, 2 * r);
    mg.rotate(ang);
    mg.lineCap = 'round'; mg.lineJoin = 'round';

    // la carta: solo il pezzo intorno all'aereo (ritagliato dentro la carta cotta)
    const kb = RIS / LATO, mezzo = VISTA * 1.45;
    const sx0 = clamp((px - mezzo - X0) * kb, 0, RIS), sx1 = clamp((px + mezzo - X0) * kb, 0, RIS);
    const sz0 = clamp((pz - mezzo - Z0) * kb, 0, RIS), sz1 = clamp((pz + mezzo - Z0) * kb, 0, RIS);
    if (sx1 - sx0 > 1 && sz1 - sz0 > 1) {
      mg.imageSmoothingEnabled = true; mg.imageSmoothingQuality = 'high';
      mg.drawImage(carta.tela, sx0, sz0, sx1 - sx0, sz1 - sz0,
        (X0 + sx0 / kb - px) * k, (Z0 + sz0 / kb - pz) * k, (sx1 - sx0) / kb * k, (sz1 - sz0) / kb * k);
    }
    const X = x => (x - px) * k, Z = z => (z - pz) * k;
    const fuori = (x, z) => { const dx = (x - px) * k, dz = (z - pz) * k; return dx * dx + dz * dz > (r + 8) * (r + 8); };

    // i nomi delle isole, sempre dritti e appena sotto l'isola (sul telefono solo la base nemica). Vanno prima di
    // navi e aerei: come su una carta, i contatti ci passano sopra
    mg.rotate(-ang);
    mg.textAlign = 'center'; mg.textBaseline = 'top'; mg.lineWidth = 3; mg.strokeStyle = 'rgba(6,10,12,.75)';
    const fe = Math.round(7 + sc * 1.5), ai = r * 0.11 + 4;   // corpo del testo; mezza sagoma del giocatore (vedi mappa)
    mg.font = `bold ${fe}px ${FONT}`;
    nScritti = 0;
    for (const nem of NEMICHE_PRIMA) for (const e of carta.etichette) {
      if (e.nemica !== nem || (telefono && !e.nemica)) continue;
      const dx = (e.x - px) * k, dz = (e.z - pz) * k;
      const x = dx * ca - dz * sa;
      let y = dx * sa + dz * ca + e.raggio * k + 3;
      // sopra il giocatore (al centro) il nome passa sopra l'isola
      if (e.fe !== fe) { e.fe = fe; e.largo = mg.measureText(e.testo).width; }   // misurata una volta per corpo
      if (Math.abs(x) < e.largo / 2 + ai && y < ai && y + fe > -ai) y -= 2 * e.raggio * k + 6 + fe;
      // un nome che finirebbe sopra uno già scritto (l'amico sotto quello nemico) scende di una riga
      for (let b = 0; b < nScritti; b++) {
        const o = scritti[b];
        if (x - e.largo / 2 < o[2] && x + e.largo / 2 > o[0] && y < o[3] && y + fe > o[1]) y = o[3] + 2;
      }
      if (x * x + y * y > (r - 10) * (r - 10)) continue;
      mg.strokeText(e.testo, x, y); mg.fillStyle = e.nemica ? 'rgba(255,122,110,.92)' : 'rgba(239,228,196,.85)'; mg.fillText(e.testo, x, y);
      if (nScritti < scritti.length) { const o = scritti[nScritti++]; o[0] = x - e.largo / 2; o[1] = y; o[2] = x + e.largo / 2; o[3] = y + fe; }
    }
    mg.rotate(ang);

    // la scia dell'aereo
    if (sciaN > 1) {
      mg.beginPath();
      for (let i = 0; i < sciaN; i++) {
        const j = (sciaI - sciaN + i + SCIA) % SCIA;
        if (i === 0) mg.moveTo(X(scia[j * 2]), Z(scia[j * 2 + 1])); else mg.lineTo(X(scia[j * 2]), Z(scia[j * 2 + 1]));
      }
      mg.lineTo(0, 0);
      mg.strokeStyle = 'rgba(239,228,196,.5)'; mg.lineWidth = 1.4; mg.setLineDash([3, 2.5]); mg.stroke(); mg.setLineDash([]);
    }

    // Dogfight: il bordo dell'arena, un cerchio tratteggiato ambra (oltre, l'aereo vira da solo verso il centro)
    if (s.arena) {
      mg.beginPath(); mg.arc(X(s.arena.cx), Z(s.arena.cz), s.arena.raggio * k, 0, Math.PI * 2);
      mg.strokeStyle = 'rgba(255,181,61,.85)'; mg.lineWidth = 1.6; mg.setLineDash([6, 4]); mg.stroke(); mg.setLineDash([]);
    }

    // incursioni: i bombardieri diretti a Midway, una linea tratteggiata dal loro centro all'atollo e una freccia
    let ix = 0, iz = 0, ifx = 0, ifz = 0, in_ = 0;
    if (s.stormo) for (const a of s.stormo) if (a.vivo && a.incursione && a.ruolo === 1 && !a.aCasa) { ix += a.x; iz += a.z; ifx += a.fx; ifz += a.fz; in_++; }
    if (in_) {
      ix /= in_; iz /= in_;
      mg.setLineDash([4, 3]); mg.strokeStyle = 'rgba(255,59,48,.85)'; mg.lineWidth = 1.4;
      mg.beginPath(); mg.moveTo(X(ix), Z(iz)); mg.lineTo(X(MIDWAY.x), Z(MIDWAY.z)); mg.stroke(); mg.setLineDash([]);
      const n = Math.hypot(ifx, ifz) || 1, ax = ifx / n, az = ifz / n, l = 9 * sc, cx = X(ix) + ax * l * 0.6, cz = Z(iz) + az * l * 0.6;
      mg.beginPath(); mg.moveTo(cx + ax * l * 0.6, cz + az * l * 0.6); mg.lineTo(cx - ax * l * 0.4 - az * l * 0.45, cz - az * l * 0.4 + ax * l * 0.45);
      mg.lineTo(cx - ax * l * 0.15, cz - az * l * 0.15); mg.lineTo(cx - ax * l * 0.4 + az * l * 0.45, cz - az * l * 0.4 - ax * l * 0.45); mg.closePath();
      mg.fillStyle = ROSSO; mg.strokeStyle = SCURO; mg.lineWidth = 1.5; mg.stroke(); mg.fill();
    }

    // navi: lo scafo girato dove va, lungo quanto la nave (con un minimo per tipo)
    for (const amici of SCHIERE) {
      mg.beginPath();
      for (const n of s.navi) {
        if (!n.vivo || amica(n.squadra) !== amici || fuori(n.x, n.z)) continue;
        scafo(mg, X(n.x), Z(n.z), Math.max(NAVE_MIN[n.tipo] * sc, TIPI_NAVE[n.tipo].lungo * k), n.fx, n.fz);
      }
      mg.strokeStyle = SCURO; mg.lineWidth = 1.6; mg.stroke();
      mg.fillStyle = amici ? BLU : ROSSO; mg.fill();
    }

    // bersagli nemici a terra: contraerea ad anello, aerei parcheggiati a rombo, mezzi a quadretto
    mg.beginPath();
    const rg = 2.4 * sc;
    for (const t of s.aTerra) if (t.vivo && !amica(t.squadra) && !fuori(t.x, t.z)) { const x = X(t.x), z = Z(t.z); mg.moveTo(x, z - rg); mg.lineTo(x + rg, z); mg.lineTo(x, z + rg); mg.lineTo(x - rg, z); mg.closePath(); }
    for (const m of s.mezzi) if (m.vivo && !amica(m.squadra) && !fuori(m.x, m.z)) mg.rect(X(m.x) - rg * 0.8, Z(m.z) - rg * 0.8, rg * 1.6, rg * 1.6);
    mg.strokeStyle = SCURO; mg.lineWidth = 1.5; mg.stroke(); mg.fillStyle = ROSSO; mg.fill();
    // la contraerea sta a grappoli: anelli piccoli e sottili, se no la base diventa una macchia rossa
    mg.beginPath();
    const rq = 1.7 * sc;
    for (const q of s.contraerea) if (q.vivo && !amica(q.squadra) && !fuori(q.x, q.z)) { mg.moveTo(X(q.x) + rq, Z(q.z)); mg.arc(X(q.x), Z(q.z), rq, 0, Math.PI * 2); }
    mg.strokeStyle = SCURO; mg.lineWidth = 2.4; mg.stroke(); mg.strokeStyle = ROSSO; mg.lineWidth = 1.1; mg.stroke();

    // aerei della battaglia: sagome girate dove vanno; blu gli amici (anche i B-17), rossi i nemici
    for (const amici of SCHIERE) {
      mg.beginPath();
      if (s.stormo) for (const a of s.stormo) {
        if (!a.vivo || amica(a.squadra) !== amici || fuori(a.x, a.z)) continue;
        sagoma(mg, X(a.x), Z(a.z), (a.m === B17 ? 5.4 : a.ruolo ? 4.5 : 3.6) * sc, Math.atan2(a.fx, -a.fz));
      }
      // gli Zero che inseguono il giocatore: anche fuori vista, schiacciati sul bordo; più grandi quelli all'attacco
      if (!amici) for (const z of s.zeri) {
        if (!z.vivo || amica(z.squadra || 0)) continue;
        let x = X(z.x), y = Z(z.z);
        const d = Math.hypot(x, y);
        if (d > r - 5) { x *= (r - 5) / d; y *= (r - 5) / d; }
        sagoma(mg, x, y, (z.stato === STATO.INSEGUE ? 5.2 : 4.2) * sc, Math.atan2(z.fx, -z.fz));
      }
      mg.strokeStyle = SCURO; mg.lineWidth = 1.6; mg.stroke();
      mg.fillStyle = amici ? BLU : ROSSO; mg.fill();
    }

    // il bersaglio principale: un anello intorno (rosso se la mira è giusta)
    const B = scena.bersaglio ? scena.bersaglio() : null;
    if (B && !fuori(B.x, B.z)) {
      mg.beginPath(); mg.arc(X(B.x), Z(B.z), 6.5 * sc, 0, Math.PI * 2);
      mg.strokeStyle = SCURO; mg.lineWidth = 3.2; mg.stroke();
      mg.strokeStyle = B.dentro ? ROSSO : AMBRA; mg.lineWidth = 1.6; mg.stroke();
    }

    // i segnali della radio: un anello che lampeggia (sul bordo se è lontano)
    if (acceso()) for (const q of segnali) {
      let x = X(q.x), y = Z(q.z);
      const d = Math.hypot(x, y);
      if (d > r - 8) { x *= (r - 8) / d; y *= (r - 8) / d; }
      mg.strokeStyle = q.amico ? BLU : ROSSO; mg.lineWidth = 2.5;
      mg.beginPath(); mg.arc(x, y, 7, 0, Math.PI * 2); mg.stroke();
      mg.beginPath(); mg.arc(x, y, 2.5, 0, Math.PI * 2); mg.fillStyle = mg.strokeStyle; mg.fill();
    }
    mg.rotate(-ang);

    // anello dei 2,5 km (la scritta solo sulla mappa grande: su quella piccola del telefono finisce sopra i nomi)
    mg.setLineDash([2, 3]); mg.strokeStyle = 'rgba(239,228,196,.28)'; mg.lineWidth = 1;
    mg.beginPath(); mg.arc(0, 0, r * 2500 / VISTA, 0, Math.PI * 2); mg.stroke(); mg.setLineDash([]);
    if (r >= 80) {
      // in fondo all'anello, dietro al giocatore: lì passano pochi nomi (e se ce n'è uno, la scritta salta)
      mg.textAlign = 'center'; mg.textBaseline = 'middle'; mg.lineWidth = 3; mg.strokeStyle = 'rgba(6,10,12,.8)';
      const f25 = Math.round(8 + sc * 1.5), y25 = r * 2500 / VISTA + 2;
      mg.font = `${f25}px ${FONT}`;
      let libero = true;
      for (let b = 0; b < nScritti; b++) {
        const o = scritti[b];
        if (-f25 < o[2] && f25 > o[0] && y25 - f25 / 2 < o[3] && y25 + f25 / 2 > o[1]) libero = false;
      }
      if (libero) { mg.strokeText('2.5', 0, y25); mg.fillStyle = 'rgba(239,228,196,.75)'; mg.fillText('2.5', 0, y25); }
    }
    mg.restore();
  }

  // ---- minimappa: carta tonda, il muso in su, raggio di vista VISTA metri ----
  function mappa(s, cx, cy, r, F) {
    let carta = carte.get(s.terreno.seme);
    if (!carta) { prepara(s); carta = carte.get(s.terreno.seme); }
    const ang = -Math.atan2(F[0], -F[2]);   // rotazione che porta la prua verso l'alto dello schermo
    const ora = performance.now() / 1000;
    aggiornaScia(s, ora);
    if (ora - compostaAl > 0.05 || cartaComposta !== carta || compostaAl < 0) {
      componi(s, r, ang, carta);
      compostaAl = ora; angComposta = ang; cartaComposta = carta;
    }
    // cornice d'ottone, poi la mappa composta girata di quel poco che l'aereo ha virato da allora
    g.beginPath(); g.arc(cx, cy, r + 4, 0, Math.PI * 2); g.fillStyle = OTTONE; g.fill();
    g.beginPath(); g.arc(cx, cy, r + 0.5, 0, Math.PI * 2); g.fillStyle = OTTONE_SCURO; g.fill();
    const lato = tela.width / dpr;
    g.save(); g.translate(cx, cy); g.rotate(ang - angComposta);
    g.imageSmoothingEnabled = true;
    g.drawImage(tela, -lato / 2, -lato / 2, lato, lato);
    g.restore();
    // il nord, dentro il bordo, sempre dritto
    const nr = r - r * 0.13, nx = cx + Math.sin(ang) * nr, ny = cy - Math.cos(ang) * nr;
    g.font = `bold ${Math.round(r * 0.17)}px ${FONT}`; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.lineWidth = 3; g.strokeStyle = 'rgba(6,10,12,.8)'; g.strokeText('N', nx, ny);
    g.fillStyle = CREMA; g.fillText('N', nx, ny);
    // il giocatore al centro, muso in su
    g.beginPath(); sagoma(g, cx, cy, Math.max(6, r * 0.11), 0);
    g.strokeStyle = SCURO; g.lineWidth = 2; g.lineJoin = 'round'; g.stroke();
    g.fillStyle = '#ffffff'; g.fill();
    // la scala
    g.font = `${Math.round(r * 0.13)}px ${FONT}`; g.textAlign = 'center';
    g.lineWidth = 3; g.strokeStyle = 'rgba(6,10,12,.6)'; g.strokeText('5 KM', cx, cy - r - 4 - r * 0.12);
    g.fillStyle = 'rgba(239,228,196,.85)'; g.fillText('5 KM', cx, cy - r - 4 - r * 0.12);
  }

  // la carta tattica grande: la freccia del vento nell'angolo in alto a destra (verso dove soffia, come la carta: ruotata come la mappa)
  // e la legenda sotto la carta (rosso nemici, blu amici, tratteggio zona della missione)
  function legendaMappa(s, cx, cy, r, F) {
    const ang = -Math.atan2(F[0], -F[2]);
    if (s.vento && (s.vento.vx || s.vento.vz)) {
      const a = Math.atan2(s.vento.vz, s.vento.vx) + ang, kmh = Math.round(Math.hypot(s.vento.vx, s.vento.vz) * 3.6);
      const ax = cx + r * 0.42, ay = cy - r * 0.6, L = r * 0.16, testo = trad(`WIND ${kmh} KM/H`);
      g.save(); g.translate(ax, ay); g.rotate(a);
      g.beginPath(); g.moveTo(-L, 0); g.lineTo(L, 0); g.moveTo(L * 0.4, -L * 0.45); g.lineTo(L, 0); g.lineTo(L * 0.4, L * 0.45);
      g.lineWidth = 3; g.strokeStyle = 'rgba(6,10,12,.85)'; g.stroke(); g.lineWidth = 1.6; g.strokeStyle = CREMA; g.stroke(); g.restore();
      g.font = `bold ${Math.round(r * 0.11)}px ${FONT}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineWidth = 3;
      g.strokeStyle = 'rgba(6,10,12,.85)'; g.fillStyle = CREMA;
      g.strokeText(testo, ax, ay + L + 7); g.fillText(testo, ax, ay + L + 7);
    }
    const y = cy + r + 14, f = Math.round(Math.max(10, r * 0.1));
    g.font = `bold ${f}px ${FONT}`; g.textAlign = 'left'; g.textBaseline = 'middle'; g.lineWidth = 3;
    const voci = [[ROSSO, trad('ENEMY')], [BLU, trad('FRIEND')], [CREMA, trad('ZONE')]];
    let x = cx - r * 0.8;
    for (const [col, t] of voci) {
      g.beginPath(); g.arc(x, y, f * 0.4, 0, Math.PI * 2); g.fillStyle = col; g.fill();
      g.strokeStyle = 'rgba(6,10,12,.85)'; g.strokeText(t, x + f * 0.7, y); g.fillStyle = CREMA; g.fillText(t, x + f * 0.7, y);
      x += f * 0.7 + g.measureText(t).width + f * 1.1;
    }
  }

  // Una sola specie di freccia fuori schermo (1/12, Davide: via la freccia «da PowerPoint», tutto triangoli rossi, e
  // sempre la distanza): un triangolo sull'ovale di posFreccia, col muso verso il bersaglio, e la distanza accanto.
  // Lo usano la freccia del bersaglio più vicino (disegna) e i segnali della radio (segnaliSchermo).
  const memFreccia = { lato: 0 };   // da che parte la freccia del bersaglio scansa il proprio aereo
  const distTesto = d => d < 1000 ? `${Math.max(10, Math.round(d / 10) * 10)} M` : `${(d / 1000).toFixed(1)} KM`;
  // (16/12, rientra 18/12) sul telefono la freccia è più grande (×1,3) e, se si sa che cos'è, porta il tipo del bersaglio (ZERO, BOMBER,
  // GROUND, TRUCK, FLAK, BASE, BATTLESHIP, SCOUT: chiave inglese, tradotta qui) davanti alla distanza, sulla stessa riga: il colore resta il rosso dei nemici
  // (Davide, 27/11) e il verde dell'amico, il tipo lo dice la scritta. Le scritte non escono mai dallo schermo: il centro si tiene a
  // mezza scritta (misurata, non stimata) dal bordo. Restituisce dove si è disegnata (disegna() lo tiene in `ultimaFreccia`, per le prove).
  let ultimaFreccia = null;
  const VERTICI_FRECCIA = [[18, 0], [-6, -12], [-2, 0], [-6, 12]];   // il muso a destra; si ruota e si scala
  function triangolo(a, dist, col, memoria, tipo = '') {
    const P0 = posFreccia(w, h, a, memoria), k = telefono || Math.min(w, h) < 500 ? 1.3 : 1;
    // l'ovale di posFreccia scansa l'aereo e i pulsanti ma, sul telefono in piedi, può finire a 14 px dal bordo: il triangolo (muso a 18 × k px, più il
    // contorno) non deve uscire dallo schermo, quindi il centro si tiene a quanto serve dai quattro bordi, vertice per vertice
    const co = Math.cos(a), si = Math.sin(a), V = VERTICI_FRECCIA.map(([vx, vy]) => [(vx * co - vy * si) * k, (vx * si + vy * co) * k]);
    const ex = [Math.min(...V.map(v => v[0])) - 2, Math.max(...V.map(v => v[0])) + 2], ey = [Math.min(...V.map(v => v[1])) - 2, Math.max(...V.map(v => v[1])) + 2];
    const P = { ...P0, x: Math.min(w - ex[1], Math.max(-ex[0], P0.x)), y: Math.min(h - ey[1], Math.max(-ey[0], P0.y)) };
    g.save(); g.translate(P.x, P.y); g.rotate(a); g.scale(k, k);
    g.beginPath(); VERTICI_FRECCIA.forEach(([vx, vy], i) => (i ? g.lineTo(vx, vy) : g.moveTo(vx, vy))); g.closePath();
    g.lineJoin = 'round'; g.lineWidth = 2; g.strokeStyle = 'rgba(6,10,12,.8)'; g.stroke();
    g.fillStyle = col; g.fill();
    g.restore();
    const testo = distTesto(dist), nome = tipo ? trad(tipo) : '', c1 = Math.round(11 * k), c2 = Math.round(9 * k), vuoto = Math.round(5 * k);
    g.lineWidth = 3; g.textBaseline = 'middle'; g.strokeStyle = 'rgba(6,10,12,.8)'; g.fillStyle = col;
    g.font = `bold ${c2}px ${FONT}`; const wNome = nome ? g.measureText(nome).width : 0;
    g.font = `bold ${c1}px ${FONT}`; const wTesto = g.measureText(testo).width;
    // UNA riga sola, «TIPO 4.4 KM» (il tipo più piccolo e un po' più chiaro): con due righe la scritta sporgeva di 13 px verso i contatori
    // quando la freccia sta nella metà bassa e la scritta sopra (telefono di lato: finiva sotto GUNS)
    const wTot = wTesto + (nome ? wNome + vuoto : 0);
    // la distanza sopra la freccia nella metà bassa, sotto nell'altra; il centro si tiene a mezza riga dal bordo dello schermo
    const mez = wTot / 2 + 6, ty = P.y + (P.su ? -28 * k : 26 * k);
    let tx = Math.min(w - mez, Math.max(mez, P.x));
    // (18/12) la scritta non finisce sulla chat della radio: ora che la radio dice anche i consigli e gli avvisi la chat c'è più spesso, e il centro della
    // freccia sta a 26 px dal bordo della chat mentre la scritta è larga quasi il doppio. Se la scritta tocca la chat (come zonaChat, specchiata per i
    // mancini) si sposta di lato fino a stare a 8 px dal suo bordo, poi di nuovo dentro lo schermo
    const zc = zonaChat(w, h), c0 = mancino ? w - zc.dx : 16, c1x = mancino ? w - 16 : zc.dx;
    if (ty + c1 / 2 > zc.cima - 4 && ty - c1 / 2 < zc.fondo + 4 && tx + wTot / 2 > c0 - 8 && tx - wTot / 2 < c1x + 8) {
      tx = mancino ? c0 - 8 - wTot / 2 : c1x + 8 + wTot / 2;
      tx = Math.min(w - mez, Math.max(mez, tx));
    }
    const x0 = tx - wTot / 2;
    g.textAlign = 'left';
    if (nome) {
      g.font = `bold ${c2}px ${FONT}`; g.globalAlpha = 0.85;
      g.strokeText(nome, x0, ty); g.fillText(nome, x0, ty); g.globalAlpha = 1;
    }
    g.font = `bold ${c1}px ${FONT}`;
    const xd = x0 + (nome ? wNome + vuoto : 0);
    g.strokeText(testo, xd, ty); g.fillText(testo, xd, ty);
    const caselle = [{ x0, x1: x0 + wTot, y0: ty - c1 / 2, y1: ty + c1 / 2 }];
    g.textAlign = 'center';   // com'era: le altre scritte del disegno lo danno per buono
    return { x: P.x, y: P.y, ang: a, tipo, nome, testo, caselle, tri: { x0: P.x + ex[0], x1: P.x + ex[1], y0: P.y + ey[0], y1: P.y + ey[1] } };
  }

  // i segnali della radio sullo schermo. Davanti: un anello rosso (amico blu) che lampeggia, disegnato dai segni, con
  // la sola distanza sotto (il nome lo dice la radio); solo oltre 2 km (più vicino il bersaglio ha già il suo segno) e mai sopra il
  // collimatore.
  // Fuori schermo: lo stesso triangolo di quello del bersaglio, con la sola distanza (il nome lo dice la
  // radio); se punta quasi dove punta già quella del bersaglio (meno di 25°) non si disegna.
  // freccia: { ang, dist } della freccia del bersaglio (la disegna disegna()), o null se non c'è
  function segnaliSchermo(s, freccia) {
    const ora = performance.now() / 1000;
    for (let i = segnali.length - 1; i >= 0; i--) if (ora > segnali[i].fino) segnali.splice(i, 1);
    for (const q of segnali) q.anello = false;
    if (!segnali.length || !acceso()) return;
    const dietro = scena.visuale ? scena.visuale() === 'dietro' : false;
    for (const q of segnali) {
      const col = q.amico ? BLU : ROSSO;
      const dist = Math.hypot(q.x - s.pos[0], q.y - s.pos[1], q.z - s.pos[2]);
      const p = scena.proietta(q.x, q.y, q.z);
      const dentro = p.davanti && p.x > 0.04 && p.x < 0.96 && p.y > 0.08 && p.y < 0.92;
      g.lineWidth = 3; g.strokeStyle = 'rgba(6,10,12,.8)'; g.fillStyle = col;
      g.textAlign = 'center'; g.textBaseline = 'middle';
      if (dentro) {
        const x = p.x * w, y = p.y * h;
        if (dist < 2000) continue;
        // il collimatore è largo circa 72 × 54 px (in cabina di più, mirR): l'anello (28 px) non ci va sopra
        if (mirX !== null && Math.hypot(x - mirX, y - mirY) < mirR) continue;
        q.anello = true;
        // la distanza sotto l'anello (il nome lo dice la radio, 18/12: niente scritte a schermo oltre ai numeri), ma non sopra il
        // proprio aereo visto da dietro (dall'elica, 0,02 h sopra l'origine del modello, alla coda, 0,16 h sotto)
        const ty = y + 14 + 12, ca = altezzaAereo(), sa = scalaAereo();
        if (dietro && Math.abs(x - w / 2) < 0.23 * sa * h + 40 && ty + 8 > (ca - 0.02 * sa) * h && ty < (ca + 0.16 * sa) * h) continue;
        g.font = `bold 13px ${FONT}`;
        const testo = distTesto(dist);
        // né sopra il collimatore
        if (mirX !== null && Math.abs(x - mirX) < g.measureText(testo).width / 2 + mirR - 16 && Math.abs(ty - mirY) < mirR - 18) continue;
        g.strokeText(testo, x, ty); g.fillText(testo, x, ty);
      } else {
        // direzione sullo schermo, in pixel come la freccia del bersaglio (dietro le spalle la proiezione si capovolge)
        let dx = (p.x - 0.5) * w, dy = (p.y - 0.5) * h;
        if (!p.davanti) { dx = -dx; dy = -dy; if (Math.abs(dx) + Math.abs(dy) < 1e-3) dy = 1; }
        const a = Math.atan2(dy, dx);
        if (freccia) {
          let diff = Math.abs(a - freccia.ang) % (Math.PI * 2);
          if (diff > Math.PI) diff = Math.PI * 2 - diff;
          if (diff < 25 * Math.PI / 180) continue;
        }
        triangolo(a, dist, col, null);
      }
    }
  }

  // ---- il collimatore (riflettore): dove vanno i colpi, a distanza di bersaglio ----
  // Il centro sta sulla linea del muso (posizione e muso interpolati, come l'aereo disegnato) alla distanza del bersaglio
  // principale (lo stesso del rombo dell'anticipo, fino a 1,5 km), o a 300 m se non c'è niente; la distanza scorre
  // morbida. (3/12) Prima la distanza era quella del fuoco automatico, al massimo 750 m: col rombo dell'anticipo più
  // lontano, la camera che segue con un attimo di ritardo li vedeva a profondità diverse e in virata il punto e il rombo
  // si allineavano qualche pixel fuori dalla mira vera. Ogni tratto si disegna due volte: prima scuro e largo, poi
  // colorato e sottile, così si legge sul cielo chiaro come sul mare.
  let distMira = 300, oraMira = 0;
  const ANELLO_MIRA = 24;   // raggio dell'anello del riflettore, in pixel

  // ---- in cabina: la lastra del collimatore e, sotto, l'immagine del collimatore dell'aereo (6/12) ----
  // La lastra sta ferma dove guarda il muso (un punto lontanissimo sulla sua linea): il centro sui pixel veri dello
  // schermo, o null se quel punto non è davanti. Il raggio dell'anello va col lato corto dello schermo
  const lastraPos = { x: 0, y: 0 };
  function lastraCabina(v) {
    const lon = scena.proietta(v.p.x + v.F.x * 1e4, v.p.y + v.F.y * 1e4, v.p.z + v.F.z * 1e4);
    if (!lon.davanti) return null;
    lastraPos.x = Math.round(lon.x * w * dpr) / dpr; lastraPos.y = Math.round(lon.y * h * dpr) / dpr;
    return lastraPos;
  }
  // il raggio dell'anello in cabina: 0,0794 della focale (l'angolo della vecchia cabina 3D), mai sotto i 30 px. (7/12)
  // Niente più tetto a 66 px: le immagini della cabina sono fotografate alla scala vera degli angoli e si disegnano a
  // questa stessa scala, così il loro vetro del collimatore resta attorno all'anello su ogni schermo. v.perPixel: metri
  // per pixel a un metro, quindi 1/perPixel è la focale in px
  const raggioCabina = v => Math.max(RIFL.min, Math.round(0.0794 / (v && v.perPixel ? v.perPixel : 0.0016)));
  // l'immagine dell'aereo (grafica/cabine.js) si carica la prima volta che serve; finché non è pronta niente
  const immCabine = new Map();
  function immagineCabina(id) {
    const src = CABINA.url[id] || CABINA.url[PRIMO];
    let im = immCabine.get(src);
    if (!im) { im = new Image(); im.decoding = 'async'; im.src = src; immCabine.set(src, im); }
    return im.complete && im.naturalWidth > 0 ? im : null;
  }
  // (6/12) dove l'immagine sta sullo schermo nell'ultimo fotogramma (cabinaSotto) e quanto copre: i riflessi del sole
  // (grafica/lente.js) misurano il sole nell'immagine della scena, dove la cabina 2D non c'è. coperturaCabina(x, y),
  // x e y da 0 a 1 dall'angolo in alto a sinistra: la trasparenza dell'immagine in quel punto (0 vetro o cielo, 1 metallo).
  // La trasparenza si legge una volta per aereo, da una copia ridotta a un ottavo (circa 310×260, 80 kB)
  const cabinaOra = { attiva: false, x: 0, y: 0, k: 1, id: null }, RIDUCI_ALFA = 8;
  const alfaCabine = new Map();
  function mappaAlfa(im) {
    const lw = Math.ceil(CABINA.largo / RIDUCI_ALFA), lh = Math.ceil(CABINA.alto / RIDUCI_ALFA);
    const t = document.createElement('canvas'); t.width = lw; t.height = lh;
    const c = t.getContext('2d', { willReadFrequently: true });
    c.drawImage(im, 0, 0, lw, lh);
    const px = c.getImageData(0, 0, lw, lh).data, a = new Uint8Array(lw * lh);
    for (let i = 0; i < a.length; i++) a[i] = px[i * 4 + 3];
    return { a, lw, lh };
  }
  function coperturaCabina(nx, ny) {
    if (!cabinaOra.attiva || !(scena.cabina2d && scena.cabina2d())) return 0;
    const im = immagineCabina(cabinaOra.id);
    if (!im) return 0;
    let alfa = alfaCabine.get(im.src);
    if (!alfa) { try { alfa = mappaAlfa(im); } catch (e) { alfa = { a: null }; } alfaCabine.set(im.src, alfa); }
    if (!alfa.a) return 0;
    // fuori dall'immagine valgono il suo bordo, come in cabinaSotto (che lo tira fino ai bordi dello schermo)
    const u = clamp((nx * w - cabinaOra.x) / cabinaOra.k, 0, CABINA.largo - 1);
    const v = Math.max(0, (ny * h - cabinaOra.y) / cabinaOra.k);
    if (v >= CABINA.alto) return 0;
    const { a, lw, lh } = alfa;
    return a[Math.min(lh - 1, Math.floor(v / RIDUCI_ALFA)) * lw + Math.min(lw - 1, Math.floor(u / RIDUCI_ALFA))] / 255;
  }
  // (7/12) l'immagine è grande (2477×2084, per restare nitida anche sui Mac): ridurla a ogni fotogramma costerebbe.
  // Si riduce una volta sola in una tela grande quanto lo schermo più un margine, già ai pixel veri del dispositivo, e
  // a ogni fotogramma la tela si copia pixel per pixel, spostata di quanto si è spostato il muso (le scosse della
  // contraerea). Si rifà solo quando cambia l'aereo, la misura dello schermo o il muso esce dal margine.
  // Se lo schermo è più largo dei 54° dell'immagine (schermi lunghissimi) la sua prima e ultima colonna si allungano
  // fino ai bordi, e in alto la prima riga sale fino al bordo dello schermo (i montanti continuano)
  const telaCab = { tela: null, src: '', k: 0, dpr: 0, w: 0, h: 0, m: 0, lx: 0, ly: 0 };
  function rifaiTelaCabina(im, L, k) {
    const m = Math.ceil(Math.min(w, h) * 0.06), T = telaCab;
    const tw = w + 2 * m, th = h + 2 * m;
    if (!T.tela) T.tela = document.createElement('canvas');
    const tela = T.tela;
    if (tela.width !== Math.round(tw * dpr) || tela.height !== Math.round(th * dpr)) {
      tela.width = Math.round(tw * dpr); tela.height = Math.round(th * dpr);
    }
    const c = tela.getContext('2d');
    c.setTransform(1, 0, 0, 1, 0, 0); c.clearRect(0, 0, tela.width, tela.height);
    c.setTransform(dpr, 0, 0, dpr, m * dpr, m * dpr);   // origine: l'angolo dello schermo, m px dentro la tela
    c.imageSmoothingEnabled = true; c.imageSmoothingQuality = 'high';
    const x = L.x - CABINA.cx * k, y = L.y - CABINA.cy * k, lw = CABINA.largo * k, lh = CABINA.alto * k;
    c.drawImage(im, x, y, lw, lh);
    // i bordi: sopra la prima riga, ai lati la prima e l'ultima colonna, se l'immagine non arriva al bordo della tela
    const su = y + m, sx = x + m, dx = w + m - (x + lw);
    if (su > 0) c.drawImage(im, 0, 0, CABINA.largo, 2, x, -m, lw, su + 1);
    if (sx > 0) c.drawImage(im, 0, 0, 2, CABINA.alto, -m, y, sx + 1, lh);
    if (dx > 0) c.drawImage(im, CABINA.largo - 2, 0, 2, CABINA.alto, x + lw - 1, y, dx + 1, lh);
    if (su > 0 && sx > 0) c.drawImage(im, 0, 0, 2, 2, -m, -m, sx + 1, su + 1);
    if (su > 0 && dx > 0) c.drawImage(im, CABINA.largo - 2, 0, 2, 2, x + lw - 1, -m, dx + 1, su + 1);
    Object.assign(T, { src: im.src, k, dpr, w, h, m, lx: L.x, ly: L.y });
  }
  // la cabina sotto il mirino: montanti, collimatore, cruscotto e muso dell'aereo che si pilota, il punto dove guarda il
  // muso nell'immagine (cx, cy) sul punto dove guarda il muso sullo schermo, alla scala vera degli angoli. Si disegna per
  // prima, sul foglio vuoto
  function cabinaSotto(s) {
    cabinaOra.attiva = false;
    if (s.passo < s.fermoFino) return;
    const id = scena.cabina2d ? scena.cabina2d() : null;
    if (!id) {
      // fuori dalla cabina la tela non serve: si libera la sua memoria (fino a 30 MB su uno schermo Retina) e si rifà
      // quando si torna in cabina
      if (telaCab.tela && telaCab.tela.width) { telaCab.tela.width = telaCab.tela.height = 0; telaCab.src = ''; }
      return;
    }
    const im = immagineCabina(id), v = im && scena.vista ? scena.vista() : null;
    const L = v ? lastraCabina(v) : null;
    if (!L) return;
    const k = raggioCabina(v) / CABINA.raggio;   // pixel dello schermo per pixel dell'immagine
    const T = telaCab;
    if (T.src !== im.src || T.k !== k || T.dpr !== dpr || T.w !== w || T.h !== h ||
        Math.abs(L.x - T.lx) > T.m || Math.abs(L.y - T.ly) > T.m) rifaiTelaCabina(im, L, k);
    cabinaOra.attiva = true; cabinaOra.id = id; cabinaOra.k = k;
    cabinaOra.x = L.x - CABINA.cx * k; cabinaOra.y = L.y - CABINA.cy * k;
    // la tela è già ai pixel del dispositivo e lo spostamento è a pixel interi (lastraCabina arrotonda): una copia esatta
    g.drawImage(T.tela, L.x - T.lx - T.m, L.y - T.ly - T.m, T.w + 2 * T.m, T.h + 2 * T.m);
  }
  // (N3, 15/12) La guida di virata: da uno a tre «>» appena fuori dall'anello, nella direzione in cui si deve portare il
  // muso perché i colpi incontrino il rombo dell'anticipo (B.L). Solo al livello di aiuto Facile (D9) e solo finché la mira non è giusta; più il rombo è lontano dall'anello, più «>» ci sono e più
  // sono marcati. Stanno oltre la tacca della cloche (che sta a 40 px), così non si coprono. cx, cy: il centro
  // dell'anello; r0: dove comincia il primo «>» (in pixel dal centro); col: il colore dell'anello
  const GUIDA_MAX = 3;
  function guidaVirata(B, cx, cy, r0, col, R) {
    // solo al livello Facile (D9) e solo se il rombo dell'anticipo si vede (B.segno: sfuma oltre 1,3 km)
    if (!B || B.dentro || !(B.segno > 0.05) || !scena.vista || scena.vista().aiuto !== 'facile') return;
    const L = scena.proietta(B.L.x, B.L.y, B.L.z);
    let dx = L.x * w - cx, dy = L.y * h - cy;
    // dietro le spalle la proiezione si capovolge (come per le frecce fuori schermo)
    if (!L.davanti) { dx = -dx; dy = -dy; }
    const d = Math.hypot(dx, dy);
    // vicino all'anello non serve: la mira è quasi giusta e il rombo si vede da sé
    if (d < R + 14) return;
    const n = d < 140 ? 1 : d < 320 ? 2 : GUIDA_MAX;
    const dentro = Math.min(1, (d - R - 14) / 30) * Math.min(1, B.segno);   // compare piano, non di colpo
    const ca = dx / d, sa = dy / d;
    g.save(); g.translate(cx, cy); g.rotate(Math.atan2(sa, ca));
    g.lineCap = 'round'; g.lineJoin = 'round';
    for (let k = 0; k < n; k++) {
      const r = r0 + k * 9;
      g.globalAlpha = dentro * (0.95 - 0.22 * k);
      g.beginPath(); g.moveTo(r - 3.5, -5); g.lineTo(r + 2.5, 0); g.lineTo(r - 3.5, 5);
      g.strokeStyle = SCURO; g.lineWidth = 3.8; g.stroke();
      g.strokeStyle = col; g.lineWidth = 1.8; g.stroke();
    }
    g.restore();
  }
  // (126) il mirino del mitragliere: la camera guarda dove punta la canna, quindi il centro dello schermo è dove vanno i colpi.
  // Un anello grande, uno piccolo e quattro tacche, come i mirini ad anello delle torrette; rosso che pulsa se un nemico è entro ~10°
  function mirinoPosto(s) {
    const cx = Math.round(w / 2 * dpr) / dpr, cy = Math.round(h / 2 * dpr) / dpr;
    mirX = cx; mirY = cy; mirR = 56;
    const rosso = s.mitrBers > 0, col = rosso ? ROSSO : CREMA;
    g.save(); g.translate(cx, cy); g.lineCap = 'round';
    g.globalAlpha = rosso ? 0.72 + 0.28 * Math.sin(performance.now() / 1000 * 14) : 1;
    for (const [r, lw] of [[46, 1.4], [15, 1.2]]) {
      g.beginPath(); g.arc(0, 0, r, 0, Math.PI * 2);
      g.strokeStyle = SCURO; g.lineWidth = lw + 1.8; g.stroke(); g.strokeStyle = col; g.lineWidth = lw; g.stroke();
    }
    g.beginPath();
    for (const [x, y] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { g.moveTo(x * 46, y * 46); g.lineTo(x * 62, y * 62); }
    g.strokeStyle = SCURO; g.lineWidth = 3.8; g.stroke(); g.strokeStyle = col; g.lineWidth = 2; g.stroke();
    g.beginPath(); g.arc(0, 0, 2.9, 0, Math.PI * 2); g.fillStyle = SCURO; g.fill();
    g.beginPath(); g.arc(0, 0, 1.7, 0, Math.PI * 2); g.fillStyle = col; g.fill();
    g.restore();
  }
  function collimatore(s, cloche) {
    mirX = mirY = null; mirR = 56;
    if (s.passo < s.fermoFino) return;   // aereo giù: niente mirino
    const info = scena.vistaInfo ? scena.vistaInfo() : null;
    if (info && info.mirino === false) return;
    if (info && info.nome === 'mitragliere' && s.posto > 0) { mirinoPosto(s); return; }   // (126) seduti a un posto
    const v = scena.vista ? scena.vista() : null;
    if (!v) return;
    const ora = performance.now() / 1000, dt = Math.min(0.1, Math.max(0, ora - oraMira)); oraMira = ora;
    const B = scena.bersaglio ? scena.bersaglio() : null;
    const voluta = clamp(B ? B.dist : s.miraD > 0 ? s.miraD : 300, 100, 1500);
    distMira += (voluta - distMira) * (1 - Math.exp(-dt * 6));
    const p = scena.proietta(v.p.x + v.F.x * distMira, v.p.y + v.F.y * distMira, v.p.z + v.F.z * distMira);
    if (!p.davanti) return;
    // il centro sui pixel veri dello schermo: le linee restano nitide
    const cx = Math.round(p.x * w * dpr) / dpr, cy = Math.round(p.y * h * dpr) / dpr;
    mirX = cx; mirY = cy;
    let col = CREMA;
    if (B && B.dist < 600) col = AMBRA;
    if (B && B.dentro) col = ROSSO;
    const pulsa = col === ROSSO ? 0.72 + 0.28 * Math.sin(ora * 14) : 1;
    if (info && info.nome === 'cabina') {
      const luce = col === CREMA ? ARANCIO : col === AMBRA ? GIALLO : col;
      // l'anello dove vanno i colpi; il vetro e la sua cornice sono quelli dell'immagine della cabina (cabinaSotto)
      riflettore(cx, cy, cx, cy, luce, pulsa, cloche, raggioCabina(v), false);
      guidaVirata(B, cx, cy, raggioCabina(v) + 34, luce, raggioCabina(v));
      return;
    }
    g.save(); g.translate(cx, cy);
    g.lineCap = 'round'; g.lineJoin = 'round';
    // l'anello e il punto, come sui riflettori dei caccia: un anello sottile, con il contorno scuro sotto per leggerlo
    // sul cielo chiaro e sul mare; il punto al centro è il dove-mirare
    g.beginPath(); g.arc(0, 0, ANELLO_MIRA, 0, Math.PI * 2);
    g.strokeStyle = SCURO; g.lineWidth = 2.6; g.stroke();
    g.globalAlpha = pulsa; g.strokeStyle = col; g.lineWidth = 1.2; g.stroke();
    g.globalAlpha = 1;
    g.beginPath(); g.arc(0, 0, 2.9, 0, Math.PI * 2); g.fillStyle = SCURO; g.fill();
    g.beginPath(); g.arc(0, 0, 1.7, 0, Math.PI * 2); g.globalAlpha = pulsa; g.fillStyle = col; g.fill(); g.globalAlpha = 1;
    // la cloche: una tacca sull'anello di 40 px, dalla parte dove è piegata, lunga e piena quanto è piegata
    if (cloche) {
      const f = Math.min(1, Math.hypot(cloche.sx, cloche.sy));
      if (f >= 0.05) {
        const a = Math.atan2(-cloche.sy, cloche.sx), ca = Math.cos(a), sa = Math.sin(a), l = 4 + 8 * f;
        g.globalAlpha = 0.4 + 0.6 * f;
        g.beginPath(); g.arc(0, 0, 40, a - 0.3, a + 0.3);
        g.strokeStyle = SCURO; g.lineWidth = 2.4; g.stroke(); g.strokeStyle = 'rgba(239,228,196,.45)'; g.lineWidth = 1; g.stroke();
        g.beginPath(); g.moveTo(ca * 40, sa * 40); g.lineTo(ca * (40 + l), sa * (40 + l));
        g.strokeStyle = SCURO; g.lineWidth = 4; g.stroke(); g.strokeStyle = col; g.lineWidth = 2.2; g.stroke();
        g.globalAlpha = 1;
      }
    }
    g.restore();
    guidaVirata(B, cx, cy, 58, col, ANELLO_MIRA);
  }

  // ---- il mirino della cabina: l'anello del collimatore a riflessione (6/12) ----
  // Davide, con quattro immagini di esempio: «meglio come quella in alto a destra», poi «l'immagine del cockpit e poi il
  // mirino HUD», «l'immagine del cockpit cambia in base all'aereo» e infine «ancora più semplice, una simil foto 2D solo
  // fino al supporto dello HUD e al cruscotto che lo regge», poi «fai solo così» con lo screenshot. Sotto, l'immagine
  // della cabina col suo vetro (cabinaSotto); qui l'anello arancione con la croce e il punto, luminoso come la luce di
  // un riflettore, uguale per tutti, e (lastra) una lastra di vetro disegnata, che oggi non si usa più. Misure in raggi
  // dell'anello R.
  // Colori: arancione di base, giallo col bersaglio sotto i 600 m, rosso che pulsa quando la mira è giusta (come il
  // collimatore di fuori: crema, ambra, rosso).
  // lx, ly: il centro della lastra (fermo sullo schermo) · cx, cy: il centro dell'anello (dove vanno i colpi)
  function riflettore(lx, ly, cx, cy, col, pulsa, cloche, R, lastra) {
    mirR = R * 1.5 + 22;
    g.save();
    if (lastra) {
      lx = Math.round(lx * dpr) / dpr; ly = Math.round(ly * dpr) / dpr;
      const mezza = R * RIFL.largo, cima = ly - R * RIFL.sopra, fondo = ly + R * RIFL.sotto, ang = R * 0.32;
      // il vetro: appena azzurro in alto, che sparisce in basso, e un riflesso di traverso
      const vetro = g.createLinearGradient(0, cima, 0, fondo);
      vetro.addColorStop(0, 'rgba(196,222,236,.13)'); vetro.addColorStop(0.55, 'rgba(196,222,236,.05)'); vetro.addColorStop(1, 'rgba(196,222,236,0)');
      g.beginPath();
      g.moveTo(lx - mezza, fondo); g.lineTo(lx - mezza, cima + ang); g.quadraticCurveTo(lx - mezza, cima, lx - mezza + ang, cima);
      g.lineTo(lx + mezza - ang, cima); g.quadraticCurveTo(lx + mezza, cima, lx + mezza, cima + ang); g.lineTo(lx + mezza, fondo);
      g.fillStyle = vetro; g.fill();
      g.save(); g.clip();
      const riflesso = g.createLinearGradient(lx - mezza, cima, lx + mezza * 0.2, fondo);
      riflesso.addColorStop(0.18, 'rgba(255,255,255,0)'); riflesso.addColorStop(0.3, 'rgba(255,255,255,.08)'); riflesso.addColorStop(0.42, 'rgba(255,255,255,0)');
      g.fillStyle = riflesso; g.fillRect(lx - mezza, cima, mezza * 2, fondo - cima);
      g.restore();
      // la cornice: scura fuori, un filo chiaro di metallo dentro; sfuma verso il basso
      const fade = (a, b) => { const c = g.createLinearGradient(0, cima, 0, fondo); c.addColorStop(0, a); c.addColorStop(0.62, a); c.addColorStop(1, b); return c; };
      g.lineJoin = 'round'; g.lineCap = 'round';
      g.strokeStyle = fade('rgba(16,19,22,.62)', 'rgba(16,19,22,0)'); g.lineWidth = 3.4; g.stroke();
      g.strokeStyle = fade('rgba(214,222,228,.62)', 'rgba(214,222,228,0)'); g.lineWidth = 1.1; g.stroke();
    }
    // l'anello, la croce e il punto: prima un alone scuro (si legge sul cielo chiaro), poi la luce col suo bagliore
    g.translate(Math.round(cx * dpr) / dpr, Math.round(cy * dpr) / dpr);
    const croce = () => {
      g.beginPath(); g.arc(0, 0, R, 0, Math.PI * 2);
      for (const [x, y] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { g.moveTo(x * R * 0.3, y * R * 0.3); g.lineTo(x * R * 1.42, y * R * 1.42); }
    };
    croce(); g.strokeStyle = 'rgba(8,10,12,.34)'; g.lineWidth = 3.6; g.stroke();
    g.globalAlpha = pulsa;
    g.shadowColor = col; g.shadowBlur = 7 * dpr;
    croce(); g.strokeStyle = col; g.lineWidth = 1.7; g.stroke();
    g.beginPath(); g.arc(0, 0, 2.3, 0, Math.PI * 2); g.fillStyle = col; g.fill();
    g.shadowBlur = 0; g.globalAlpha = 1;
    // la cloche: la stessa tacca del collimatore di fuori, su un arco appena fuori dall'anello
    if (cloche) {
      const f = Math.min(1, Math.hypot(cloche.sx, cloche.sy)), ra = R + 12;
      if (f >= 0.05) {
        const a = Math.atan2(-cloche.sy, cloche.sx), ca = Math.cos(a), sa = Math.sin(a), l = 4 + 8 * f;
        g.globalAlpha = 0.4 + 0.6 * f;
        g.beginPath(); g.arc(0, 0, ra, a - 0.24, a + 0.24);
        g.strokeStyle = SCURO; g.lineWidth = 2.4; g.stroke(); g.strokeStyle = 'rgba(255,190,120,.45)'; g.lineWidth = 1; g.stroke();
        g.beginPath(); g.moveTo(ca * ra, sa * ra); g.lineTo(ca * (ra + l), sa * (ra + l));
        g.strokeStyle = SCURO; g.lineWidth = 4; g.stroke(); g.strokeStyle = col; g.lineWidth = 2.2; g.stroke();
        g.globalAlpha = 1;
      }
    }
    g.restore();
  }

  // (16/12) gli strumenti con l'aereo colpito: sotto il 60% di salute le lancette tremano, sotto il 35% sbagliano di molto e a
  // tratti impazziscono (velocità a fondo scala o a zero, bussola che gira, altimetro che si blocca). Solo grafica: il volo non cambia.
  // Niente casualità: i guasti seguono il tempo, così sono gli stessi a ogni fotogramma di uno stesso istante.
  let altBlocco = 0, altFermo = 0;
  function guastoStrumenti(salute, ora, quotaVera) {
    const g0 = Math.max(0, Math.min(1, (60 - salute) / 60));
    if (g0 <= 0) { altBlocco = 0; return { vel: 0, prua: 0, quota: quotaVera }; }
    const tr = (f, ph) => Math.sin(ora * f + ph) * Math.sin(ora * f * 2.3 + ph * 1.7);   // tremito irregolare, −1..1
    let vel = tr(23, 0) * (6 + 60 * g0), prua = tr(17, 1) * (3 + 26 * g0), quota = tr(11, 2) * (15 + 260 * g0) + Math.sin(ora * 0.4) * 200 * g0 * g0;
    if (g0 > 0.4) {
      const a = (ora % 9) / 9, b = ((ora + 4) % 13) / 13, c = ((ora + 7) % 11) / 11;
      if (a < 0.14) vel = a < 0.07 ? -9999 : 9999;              // la velocità cade a zero o si pianta a fondo scala
      if (b < 0.1) prua += (b / 0.1) * 540;                      // la bussola gira
      if (c < 0.17) { if (!altBlocco) { altBlocco = 1; altFermo = quotaVera + quota; } quota = altFermo - quotaVera; } else altBlocco = 0;   // l'altimetro si blocca
    } else altBlocco = 0;
    return { vel, prua, quota: quotaVera + quota };
  }

  // s: la partita; F: il muso (per la prua); quota: metri dal suolo; conSegnali: i segnali della radio sullo schermo;
  // cloche: { sx, sy } da −1 a 1 (sy positivo = muso su), quanto è piegata la cloche, o null; freccia: { ang, dist }
  // (angolo in pixel e distanza in metri) del bersaglio fuori schermo, o null quando non c'è (vedi posFreccia)
  function disegna(s, F, quota, conSegnali, cloche, freccia = null) {
    g.setTransform(dpr, 0, 0, dpr, 0, 0);
    g.clearRect(0, 0, w, h);
    cabinaSotto(s);   // in cabina l'immagine del collimatore, sotto a tutto
    if (conSegnali) segnaliSchermo(s, freccia);
    else for (const q of segnali) q.anello = false;
    ultimaFreccia = freccia ? triangolo(freccia.ang, freccia.dist, freccia.amica ? VERDE : ROSSO, memFreccia, freccia.tipo) : null;
    const piccolo = Math.min(w, h) < 500;
    // la prua in gradi (0 = nord = −z, in senso orario verso est = +x)
    let prua = Math.atan2(F[0], -F[2]) * 180 / Math.PI; if (prua < 0) prua += 360;
    // la mappa in basso a sinistra (posMappa)
    const { r, mx, my } = posMappa(w, h);
    mappa(s, mx, my, r, F);
    if (grande) legendaMappa(s, mx, my, r, F);
    // gli strumenti in basso al centro
    if (verticale(w, h)) {   // (18/12) in piedi: in fila a sinistra di BOOST (a destra per i mancini), mai dietro i pulsanti
      const by = h - QV - 12, x0 = mancino ? w - 14 - QV - 2 * passoQV : 14 + QV;
      const gs = guastoStrumenti(s.salute, s.passo / 60, quota);
      velocita(x0, by, QV, Math.min(760, Math.max(0, s.vel * 3.6 + gs.vel)));
      bussola(x0 + passoQV, by, QV, ((prua + gs.prua) % 360 + 360) % 360);
      altimetro(x0 + 2 * passoQV, by, QV, Math.max(0, gs.quota));
    } else {
      const q = piccolo ? 34 : 46, gap = q * 2 + (piccolo ? 12 : 18), by = h - q - (piccolo ? 12 : 18);
      const gs = guastoStrumenti(s.salute, s.passo / 60, quota);
      velocita(w / 2 - gap, by, q, Math.min(760, Math.max(0, s.vel * 3.6 + gs.vel)));
      bussola(w / 2, by, q, ((prua + gs.prua) % 360 + 360) % 360);
      altimetro(w / 2 + gap, by, q, Math.max(0, gs.quota));
    }
    // il collimatore per ultimo: sopra a tutto
    collimatore(s, cloche);
  }

  misura();
  window.addEventListener('resize', misura);
  // mancini e grandezza dei pulsanti (main.js): la mappa e la chat si spostano, e si rifà la misura
  function comandi(m, k) { if (m === mancino && k === kT) return; mancino = m; kT = k; compostaAl = -1; misura(); }
  return { disegna, misura, comandi, commutaMappa, riquadroMappa, segnala, prepara, carta, posFreccia, frecciaUltima: () => ultimaFreccia, coperturaCabina, svuotaSegnali: () => { segnali.length = 0; } };
}

// la sagoma di un aereo visto dall'alto, col muso verso `a` (0 = in alto), aggiunta al percorso corrente: così tanti
// aerei dello stesso colore si riempiono con una sola chiamata
const SAGOMA = [0, -1, 0.16, -0.3, 1, 0.05, 1, 0.25, 0.14, 0.15, 0.12, 0.7, 0.42, 0.9, 0.42, 1, -0.42, 1, -0.42, 0.9,
  -0.12, 0.7, -0.14, 0.15, -1, 0.25, -1, 0.05, -0.16, -0.3];
function sagoma(cg, x, y, s, a) {
  const c = Math.cos(a) * s, n = Math.sin(a) * s;
  for (let i = 0; i < SAGOMA.length; i += 2) {
    const u = SAGOMA[i], v = SAGOMA[i + 1], X = x + u * c - v * n, Y = y + u * n + v * c;
    if (i === 0) cg.moveTo(X, Y); else cg.lineTo(X, Y);
  }
  cg.closePath();
}
// la sagoma piena (per la bussola)
function aereo(cg, x, y, s, a, colore) { cg.beginPath(); sagoma(cg, x, y, s, a); cg.fillStyle = colore; cg.fill(); }

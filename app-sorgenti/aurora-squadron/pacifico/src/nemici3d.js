// Aurora Squadron: Pacific 1942 — la grafica dei nemici: Zero in volo, aerei parcheggiati, postazioni di contraerea,
// traccianti nemici, scoppi neri della contraerea pesante e fumo. Legge lo stato della simulazione (sim/nemici.js) e
// lo disegna; non decide niente del gioco, quindi qui si usa Math liberamente.
//
// I modelli veri (navi, aerei, carro armato, contraerea) arrivano da grafica/flotta.js qualche istante dopo l'avvio,
// uno alla volta (prima gli aerei); fino ad allora si vedono quelli fatti in codice qui sotto (lo Zero alle misure vere,
// le navi a scatole), che restano anche se un file non si carica. Da lontano, e quando gli aerei vicini sono tanti, si
// usa la copia leggera di ogni modello (`lod`, vedi strumenti/aggiungi-lod.mjs): dall'1/12 le sagome in codice non si
// vedono più quando i file sono arrivati. Muso verso −z, come il Wildcat.

import { altezzaOnda, ONDA } from './grafica/onda.js';
import { posaNave, sbanda, sbandata } from './grafica/posa-nave.js';
import { creaTraffico } from './grafica/traffico-ponte.js';
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { STATO } from './sim/nemici.js';
import { SQUADRE, USA, GIAPPONE } from './squadre.js';
import { giapponese } from './lato.js';
import { TIPI_NAVE } from './sim/navi.js';
import { ogniModello, materialeModello, vesti, copiaVestito, CIELO_INTENSITA, NAVI_APERTURA, AEREI_APERTURA } from './grafica/flotta.js';
import { MODELLI_BATTAGLIA } from './sim/battaglia.js';
import { quotaSuolo, PORTAEREI, naveInMondo } from './sim/mondo.js';
import { geometriaScia as geometriaTracciante, materialeScia as materialeTracciante, stendiScia } from './grafica/traccianti.js';
import { creaSegni } from './grafica/segni.js';
import { creaRitaglio, distanzaLeggera } from './grafica/ritaglio.js';
import { nascosta } from './grafica/occlusione.js';
import { senzaCarrello, perVolo, puntoElica, ELICHE } from './grafica/carrelli.js';
import { creaAereiVivi } from './grafica/aerei-vivi.js';
import { creaPortaereiEroe } from './grafica/portaerei-eroe.js';
import { creaVitaPonte } from './grafica/vita-ponte.js';
import { uomoGeometria, materialeUomini } from './grafica/uomo.js';
import { creaMaterialeElicheIstanze, GIRO_FANTASMI } from './grafica/elica.js';

const AMEIRO = '#bdb99c', CAPPOTTATURA = '#1d201f', ROSSO = '#b3252b', VETRO = '#2a3a44';

// colora una geometria tutta di un colore (per fonderla con le altre in una sola mesh)
function tinta(g, hex) {
  g = g.index ? g.toNonIndexed() : g;
  const c = new THREE.Color(hex), n = g.attributes.position.count, a = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b; }
  g.setAttribute('color', new THREE.BufferAttribute(a, 3));
  g.deleteAttribute('uv');
  return g;
}

// ---- lo Zero: una sola geometria a colori (una chiamata di disegno) più l'elica ----
// livree: lo Zero giapponese e una versione americana (grigio-azzurro, stella bianca su disco blu) per gli aerei
// parcheggiati a Midway. [DA VERIFICARE] è la stessa forma dello Zero: un modello americano vero arriverà con la bibbia.
const LIVREA_ZERO = { corpo: AMEIRO, muso: CAPPOTTATURA, segno: ROSSO, centro: ROSSO };
const LIVREA_USA = { corpo: '#7d8c99', muso: '#4b5661', segno: '#1f3a6b', centro: '#e9e9e4' };
function geometriaZero(L = LIVREA_ZERO) {
  const AMEIRO = L.corpo, CAPPOTTATURA = L.muso, ROSSO = L.segno;
  const p = [];
  // fusoliera: profilo girato attorno all'asse, dal muso (z −4,5) alla coda (z +4,5)
  const profilo = [[0.0, -4.0], [0.62, -3.95], [0.66, -3.4], [0.68, -2.6], [0.66, -1.4], [0.6, -0.2], [0.5, 1.2], [0.36, 2.6], [0.2, 3.9], [0.0, 4.55]]
    .map(([r, z]) => new THREE.Vector2(r, z));
  const fus = new THREE.LatheGeometry(profilo, 16); fus.rotateX(Math.PI / 2); fus.scale(0.92, 1.05, 1);
  p.push(tinta(fus, AMEIRO));
  // cappottatura nera del motore
  p.push(tinta(new THREE.CylinderGeometry(0.69, 0.66, 1.25, 16, 1, true).rotateX(Math.PI / 2).translate(0, 0, -3.55), CAPPOTTATURA));
  p.push(tinta(new THREE.CircleGeometry(0.6, 16).translate(0, 0, 4.18).rotateY(Math.PI), CAPPOTTATURA));
  // ali basse, a punta arrotondata, con un filo di diedro
  const ala = new THREE.Shape();
  ala.moveTo(0, -1.2); ala.lineTo(5.3, -0.55); ala.quadraticCurveTo(6.02, -0.45, 5.95, 0.05); ala.quadraticCurveTo(5.8, 0.42, 5.1, 0.45); ala.lineTo(0, 1.05); ala.lineTo(0, -1.2);
  for (const lato of [1, -1]) {
    const g = new THREE.ExtrudeGeometry(ala, { depth: 0.16, bevelEnabled: false });
    g.rotateX(Math.PI / 2); g.translate(0, 0.08, 0);
    if (lato < 0) g.scale(-1, 1, 1);
    g.rotateZ(lato * 0.09); g.translate(lato * 0.4, -0.42, -1.0);
    p.push(tinta(g, AMEIRO));
    // hinomaru sopra e sotto l'ala
    for (const su of [1, -1]) {
      const d = new THREE.CircleGeometry(0.62, 18).rotateX(-su * Math.PI / 2);
      d.translate(lato * 4.25, -0.42 + 0.35 + su * 0.1, -1.08);   // sulla superficie dell'ala, alzata dal diedro
      p.push(tinta(d, ROSSO));
      if (L.centro !== L.segno) {   // il centro bianco della coccarda americana
        const c = new THREE.CircleGeometry(0.28, 14).rotateX(-su * Math.PI / 2);
        c.translate(lato * 4.25, -0.42 + 0.35 + su * 0.115, -1.08);
        p.push(tinta(c, L.centro));
      }
    }
  }
  // coda
  const piano = new THREE.BoxGeometry(4.5, 0.08, 1.0).translate(0, 0.12, 3.85);
  p.push(tinta(piano, AMEIRO));
  const deriva = new THREE.Shape(); deriva.moveTo(-0.1, 0); deriva.lineTo(1.25, 0); deriva.lineTo(1.0, 1.45); deriva.quadraticCurveTo(0.6, 1.62, 0.3, 1.35); deriva.lineTo(-0.1, 0);
  const derG = new THREE.ExtrudeGeometry(deriva, { depth: 0.1, bevelEnabled: false }); derG.rotateY(-Math.PI / 2); derG.translate(0.05, 0.25, 3.45);
  p.push(tinta(derG, AMEIRO));
  // tettuccio lungo e basso, e hinomaru sui fianchi
  const tett = new THREE.SphereGeometry(0.46, 12, 6, 0, Math.PI * 2, 0, Math.PI / 2); tett.scale(0.85, 0.75, 3.0); tett.translate(0, 0.55, -0.2);
  p.push(tinta(tett, VETRO));
  for (const lato of [1, -1]) p.push(tinta(new THREE.CircleGeometry(0.42, 16).rotateY(lato * Math.PI / 2).translate(lato * 0.44, 0.08, 2.0), ROSSO));
  return mergeGeometries(p);
}

// un bimotore semplice per i bombardieri lontani (24/11): poche centinaia di triangoli, da lontano basta la sagoma.
// Da vicino si vede il modello vero (G3M, grafica/flotta.js). Apertura 21,6 m, muso verso −z.
// usa (25/11): la stessa forma in verde oliva con la stella bianca, più grande, per i B-17 visti da lontano
function geometriaBombardiere(usa = false) {
  const VERDE = usa ? '#5c5d40' : '#4c5a3c', SCURO = '#2c2f2a', ROSSO = usa ? '#e9e9e4' : '#b8261c';
  const p = [];
  const profilo = [[0, -8.6], [0.75, -8.1], [1.05, -6.5], [1.1, -2], [0.95, 2.5], [0.55, 6.2], [0.18, 8.4], [0, 8.6]].map(([r, z]) => new THREE.Vector2(r, z));
  p.push(tinta(new THREE.LatheGeometry(profilo, 8).rotateX(Math.PI / 2), VERDE));
  p.push(tinta(new THREE.BoxGeometry(21.6, 0.3, 2.6).translate(0, 0.1, -1.2), VERDE));
  for (const lato of [1, -1]) {
    p.push(tinta(new THREE.CylinderGeometry(0.7, 0.55, 5, 8).rotateX(Math.PI / 2).translate(lato * 3.6, -0.2, -2.6), SCURO));
    p.push(tinta(new THREE.CircleGeometry(0.75, 10).rotateX(-Math.PI / 2).translate(lato * 7.5, 0.27, -1.2), ROSSO));
  }
  p.push(tinta(new THREE.BoxGeometry(7, 0.2, 1.6).translate(0, 0.4, 7.6), VERDE));
  p.push(tinta(new THREE.BoxGeometry(0.2, 2.6, 1.8).translate(0, 1.6, 7.8), VERDE));
  const g = mergeGeometries(p.map(g => g.index ? g.toNonIndexed() : g));
  return usa ? g.scale(1.45, 1.45, 1.45) : g;
}

// materiali condivisi (uno per tutti gli Zero fatti in codice, vicini e lontani). Come i modelli veri prendono anche la
// luce del cielo (la mappa d'ambiente, vedi creaNemici3d) e il cielo che cambia col meteo (vesti, grafica/flotta.js):
// così al cambio tra modello vero e forma lontana l'aereo non cambia di luce. I modelli veri hanno il loro materiale,
// uno per modello (materialeModello in grafica/flotta.js: Standard in alta, Lambert in media e bassa)
let _zeroG = null, _bombG = null, _bombUsaG = null, _usaG = null, _naviG = null;
const matZero = vesti(new THREE.MeshLambertMaterial({ vertexColors: true }));
// (9/12) le eliche: il disco che gira del giocatore (grafica/elica.js), a istanze; il grigio fermo di prima non girava
const matElica = creaMaterialeElicheIstanze();


// ---- a terra: tutto disegnato a istanze (una chiamata di disegno per tipo di oggetto, non una per oggetto) ----
// Le geometrie hanno i colori nei vertici; il colore di istanza li moltiplica: bianco = intatto, scuro = bruciato.
const BIANCO = new THREE.Color(1, 1, 1), SCURO = new THREE.Color(0.32, 0.3, 0.28);   // i relitti a terra: bruciati, non neri
// (anche le navi a scatole lontane: stessa luce del cielo delle navi vere, vedi matZero)
const matTerra = vesti(new THREE.MeshLambertMaterial({ vertexColors: true }));

// postazione di contraerea: anello di sacchi e affusto in un pezzo; la torretta con le canne a parte (si gira)
function geometriaPostazione(tipo) {
  const R = tipo ? 4.4 : 3.2;
  return mergeGeometries([
    tinta(new THREE.TorusGeometry(R, 0.9, 5, 14).rotateX(Math.PI / 2).translate(0, 0.2, 0), '#8f8467'),
    tinta(new THREE.CylinderGeometry(0.7, 0.9, 1.4, 8).translate(0, 0.9, 0), '#3d4038'),
  ]);
}
// canne lungo +z (l'istanza si orienta con lookAt verso dove mira la simulazione)
function geometriaTorretta(tipo) {
  const canne = tipo ? [[0, 0.2, 5.5]] : [[-0.25, 0.09, 3.2], [0.25, 0.09, 3.2]];
  const p = [tinta(new THREE.BoxGeometry(1.1, 0.7, 1.2), '#3d4038')];
  for (const [x, r, l] of canne) p.push(tinta(new THREE.CylinderGeometry(r * 1.3, r, l, 6).rotateX(Math.PI / 2).translate(x, 0, l / 2), '#33362f'));
  return mergeGeometries(p);
}
// camion militare (tipo Isuzu, provvisorio): cabina, cassone con telone, ruote. Muso verso +z.
function geometriaCamion() {
  const p = [];
  p.push(tinta(new THREE.BoxGeometry(2.3, 0.5, 6.4).translate(0, 0.85, 0), '#2c2e24'));           // telaio
  p.push(tinta(new THREE.BoxGeometry(2.2, 1.5, 1.7).translate(0, 1.75, 2.15), '#5b5d3f'));         // cabina
  p.push(tinta(new THREE.BoxGeometry(1.9, 0.6, 0.06).translate(0, 2.05, 3.02), '#26343b'));         // parabrezza
  p.push(tinta(new THREE.BoxGeometry(2.1, 0.9, 1.0).translate(0, 1.25, 3.3), '#4d4f35'));          // cofano
  p.push(tinta(new THREE.BoxGeometry(2.4, 0.7, 3.9).translate(0, 1.45, -1.0), '#5b5d3f'));         // cassone
  p.push(tinta(new THREE.BoxGeometry(2.35, 1.1, 3.8).translate(0, 2.35, -1.0), '#7a7255'));        // telone
  for (const [x, z] of [[-1.15, 2.4], [1.15, 2.4], [-1.15, -0.4], [1.15, -0.4], [-1.15, -2.1], [1.15, -2.1]])
    p.push(tinta(new THREE.CylinderGeometry(0.5, 0.5, 0.35, 10).rotateZ(Math.PI / 2).translate(x, 0.5, z), '#151515'));
  return mergeGeometries(p);
}
// jeep (tipo Kurogane, provvisoria): scocca bassa, parabrezza, quattro ruote
function geometriaJeep() {
  const p = [];
  p.push(tinta(new THREE.BoxGeometry(1.5, 0.7, 3.4).translate(0, 0.85, 0), '#6a6646'));
  p.push(tinta(new THREE.BoxGeometry(1.4, 0.5, 0.06).translate(0, 1.45, 0.4), '#2b3a40'));
  p.push(tinta(new THREE.BoxGeometry(1.3, 0.25, 0.9).translate(0, 1.3, -0.6), '#4a4733'));          // sedili
  for (const [x, z] of [[-0.8, 1.1], [0.8, 1.1], [-0.8, -1.1], [0.8, -1.1]])
    p.push(tinta(new THREE.CylinderGeometry(0.38, 0.38, 0.3, 10).rotateZ(Math.PI / 2).translate(x, 0.38, z), '#151515'));
  return mergeGeometries(p);
}

// un gruppo di istanze di una geometria, con colore per istanza
// Il mare si disegna per primo e non usa la profondità (vedi grafica/mare.js): tutto quello che sta sotto quota zero gli
// finisce sopra. Per questo le navi affondate si vedevano ancora intere, come se l'acqua fosse trasparente (Davide 26/11).
// Le navi si tagliano a quota zero, come i rilievi: si vede solo la parte fuori dall'acqua, e affondando spariscono davvero.
const PELO_ACQUA = new THREE.Plane(new THREE.Vector3(0, 1, 0), 0);   // (16/12) il taglio scende con le onde: 0,5 m a mare calmo, fino a 2,4 m col temporale (l'acqua vera copre il resto dello scafo)
// (27/11) la copia tagliata si fa una volta per materiale e si riusa: prima ogni volo nuovo ne faceva 5–11 e non le
// buttava mai. Non si buttano nemmeno ora, di proposito: sono al massimo otto (una per modello di nave e una per le
// scatole) e buttarle a ogni volo libererebbe anche il loro programma, da ricompilare al fotogramma dopo (uno scatto)
const tagliati = new WeakMap();
function sottoMare(mat) {
  const taglia = m => {
    let c = tagliati.get(m);
    if (!c) { c = copiaVestito(m); c.clippingPlanes = [PELO_ACQUA]; tagliati.set(m, c); }
    return c;
  };
  return Array.isArray(mat) ? mat.map(taglia) : taglia(mat);
}
function istanze(scena, geo, n, mat = matTerra) {
  const im = new THREE.InstancedMesh(geo, mat, Math.max(1, n));
  im.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(Math.max(1, n) * 3).fill(1), 3);
  im.count = n; im.frustumCulled = false;
  scena.add(im);
  return im;
}

// ---- navi: scafo a punta di prua, ponte e sovrastrutture; grigio neutro, la tinta di squadra arriva dall'istanza ----
// Misure in metri, prua verso −z, linea di galleggiamento a y = 0 (lo scafo affonda di 3 m).
const SCAFO = '#a7abae', PONTE = '#7a766d', SOVRA = '#bcbfc1', SCURO_N = '#3c3f42', LEGNO = '#6f5c44';
function scafo(largo, lungo, alto) {
  const h = lungo / 2, w = largo / 2;
  const f = new THREE.Shape();
  f.moveTo(0, h); f.quadraticCurveTo(w, h * 0.55, w, h * 0.2); f.lineTo(w, -h * 0.8);
  f.quadraticCurveTo(w, -h, w * 0.55, -h); f.lineTo(-w * 0.55, -h); f.quadraticCurveTo(-w, -h, -w, -h * 0.8);
  f.lineTo(-w, h * 0.2); f.quadraticCurveTo(-w, h * 0.55, 0, h);
  const g = new THREE.ExtrudeGeometry(f, { depth: alto, bevelEnabled: false, curveSegments: 5 });
  g.rotateX(-Math.PI / 2); g.translate(0, -3, 0);   // la forma «su» diventa prua (−z), lo spessore diventa altezza
  return g;
}
const scatola = (x, y, z, px, py, pz, col) => tinta(new THREE.BoxGeometry(x, y, z).translate(px, py, pz), col);
const fumaiolo = (r, h, px, py, pz) => tinta(new THREE.CylinderGeometry(r * 0.9, r, h, 10).translate(px, py + h / 2, pz), SCURO_N);
function geometriaNave(tipo) {
  const p = [];
  if (tipo === 0) {          // portaerei: ponte di volo lungo e piatto, isola sul lato destro
    p.push(tinta(scafo(26, 238, 15), SCAFO));
    p.push(scatola(30, 1.2, 250, 0, 12.6, 0, LEGNO));
    for (let k = -1; k <= 1; k++) p.push(scatola(0.6, 0.05, 30, 0, 13.25, k * 70, '#e3dfd2'));   // strisce sul ponte
    p.push(scatola(5, 10, 22, 13, 18, -10, SOVRA));
    p.push(fumaiolo(2.2, 6, 13, 23, -2));
  } else if (tipo === 1) {   // incrociatore: torri a prua e a poppa, ponte di comando, due fumaioli
    p.push(tinta(scafo(19, 190, 10), SCAFO));
    p.push(scatola(14, 0.4, 150, 0, 7.2, 5, PONTE));
    p.push(scatola(10, 9, 22, 0, 11.5, -25, SOVRA));
    p.push(scatola(5, 6, 6, 0, 18.5, -28, SOVRA));
    p.push(fumaiolo(2, 8, 0, 9, 0)); p.push(fumaiolo(2, 8, 0, 9, 14));
    for (const z of [-62, -46, 46, 62]) {
      p.push(scatola(7, 3, 8, 0, 9, z, SOVRA));
      p.push(scatola(0.6, 0.6, 9, -1.4, 9.5, z - 7 * Math.sign(-z || 1), SCURO_N));
      p.push(scatola(0.6, 0.6, 9, 1.4, 9.5, z - 7 * Math.sign(-z || 1), SCURO_N));
    }
  } else if (tipo === 2) {   // cacciatorpediniere: basso e stretto, un fumaiolo, due torrette
    p.push(tinta(scafo(10.5, 115, 7), SCAFO));
    p.push(scatola(7, 0.3, 90, 0, 4.2, 5, PONTE));
    p.push(scatola(6, 5, 12, 0, 6.5, -22, SOVRA));
    p.push(fumaiolo(1.6, 6, 0, 4, -4));
    for (const z of [-38, 38]) p.push(scatola(4, 2.2, 5, 0, 5.4, z, SOVRA));
  } else {                   // trasporto: cassero a poppa, stive e alberi di carico
    p.push(tinta(scafo(17, 130, 11), SCAFO));
    p.push(scatola(13, 0.3, 100, 0, 8.2, -5, PONTE));
    p.push(scatola(12, 8, 22, 0, 12, 38, SOVRA));
    p.push(fumaiolo(2, 7, 0, 16, 40));
    for (const z of [-40, -18, 12]) p.push(scatola(8, 1.5, 12, 0, 8.9, z, '#4f5153'));
    for (const z of [-28, 0]) p.push(tinta(new THREE.CylinderGeometry(0.35, 0.45, 18, 6).translate(0, 17, z), SCURO_N));
  }
  return mergeGeometries(p);
}
// tinta dello scafo per squadra: grigio scuro giapponese, grigio-azzurro americano, le altre schiarite dal segnalino
const TINTA_NAVE = SQUADRE.map((q, i) => i === 0 ? new THREE.Color('#e6e3da') : i === 1 ? new THREE.Color('#c9d8ea') : new THREE.Color(q.tinta));
// scia: una striscia bianca sfumata dietro la poppa (una texture disegnata una volta)
function textureScia() {
  const c = document.createElement('canvas'); c.width = 32; c.height = 128;
  const g = c.getContext('2d'), gr = g.createLinearGradient(0, 0, 0, 128);
  gr.addColorStop(0, 'rgba(255,255,255,0.85)'); gr.addColorStop(0.35, 'rgba(255,255,255,0.4)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = gr; g.fillRect(0, 0, 32, 128);
  const gx = g.createLinearGradient(0, 0, 32, 0);
  gx.addColorStop(0, 'rgba(0,0,0,1)'); gx.addColorStop(0.3, 'rgba(0,0,0,0)'); gx.addColorStop(0.7, 'rgba(0,0,0,0)'); gx.addColorStop(1, 'rgba(0,0,0,1)');
  g.globalCompositeOperation = 'destination-out'; g.fillStyle = gx; g.fillRect(0, 0, 32, 128);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
  // (4/12) la scia sta stesa sul mare e si guarda di taglio: col filtro anisotropico resta netta anche lontano
  // (nasce dopo il passaggio di nitide() in scena.js, quindi glielo si dà qui)
  t.anisotropy = 4;
  return t;
}

// (2/12, Davide: «le navi non poggiano nell'acqua, sembrano sospese») la schiuma dove lo scafo taglia l'acqua: un
// anello bianco sfumato attorno alla linea di galleggiamento, più forte a prua e a poppa (l'onda di prua sta in
// geometriaOndaPrua). Una sola geometria in misure «unitarie» (larghezza 1 lungo x, lunghezza 1 lungo z, prua a −0,5):
// ogni nave la scala alla sua linea di galleggiamento (userData.scafo, grafica/scafi.js).
// Il bianco e la trasparenza stanno nei vertici (colore a 4 componenti), la grana nella texture
function geometriaSchiuma() {
  const pos = [], col = [], uv = [], ind = [];
  const v = (x, z, a) => { pos.push(x, 0, z); col.push(1, 1, 1, a); uv.push(x * 2.2, z * 9); return pos.length / 3 - 1; };
  const quad = (a, b, c, d) => ind.push(a, b, c, a, c, d);
  // mezza larghezza dello scafo lungo la nave: prua a punta, fianchi dritti, poppa un po' stretta
  const mezza = z => z < -0.3 ? 0.5 * Math.sqrt(Math.max(0, 1 - ((-0.3 - z) / 0.2) ** 2)) : z > 0.36 ? 0.5 - 0.15 * ((z - 0.36) / 0.14) ** 2 : 0.5;
  // forza della schiuma lungo lo scafo: a prua spinge l'acqua, a poppa la rimescola l'elica
  const forza = z => z < -0.25 ? 1 : z > 0.3 ? 0.8 : 0.6;
  const N = 40, largo = 0.26;
  for (const lato of [-1, 1]) {
    let prima = null;
    for (let i = 0; i <= N; i++) {
      const z = -0.5 + i / N, w = mezza(z);
      const dentro = v(lato * w * 0.9, z, forza(z)), fuori = v(lato * (w + largo), z, 0);
      if (prima) lato < 0 ? quad(prima[0], prima[1], fuori, dentro) : quad(prima[0], dentro, fuori, prima[1]);
      prima = [dentro, fuori];
    }
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  geo.setAttribute('color', new THREE.Float32BufferAttribute(col, 4));
  geo.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  geo.setIndex(ind);
  return geo;
}
// (2/12, Davide: «vai avanti» sull'onda di prua da rinforzare) l'onda di prua. Prima era una V dentro la geometria
// della schiuma, scalata diversamente in larghezza e in lunghezza: i bracci, quasi paralleli alla nave, venivano larghi
// un metro scarso e da lontano sparivano. Ora ha una geometria sua, in «larghezze della nave» (B) e scalata uguale nei
// due versi, con la punta della prua nell'origine e la poppa verso +z, così l'angolo resta quello vero per ogni nave:
//   collare   davanti alla punta l'acqua che la prua spinge e rompe, un ventaglio bianco pieno
//   bracci    le due creste dell'onda: lasciano la prua larghe (circa 40°, l'acqua che lo scafo spinge di lato
//             allargandosi), così si vedono subito fuori dal fianco e non restano sotto lo scafo, poi si raddrizzano
//             sui 19,5° per parte (l'angolo di Kelvin, uguale per ogni nave e ogni velocità); lunghe 5 B, bianche
//             alla punta, più larghe e più deboli allontanandosi; la cresta sta sul bordo esterno, dietro la cresta la
//             schiuma sfuma verso la nave
// Gli spruzzi che la prua alza (particelle) li lancia effetti.prua(), vedi il giro delle navi qui sotto
function geometriaOndaPrua() {
  const pos = [], col = [], uv = [], ind = [];
  const v = (x, z, a) => { pos.push(x, 0, z); col.push(1, 1, 1, a); uv.push(x * 1.4, z * 1.4); return pos.length / 3 - 1; };
  const quad = (a, b, c, d) => ind.push(a, b, c, a, c, d);
  const ANG = THREE.MathUtils.degToRad(19.5), sa = Math.sin(ANG), ca = Math.cos(ANG), LUNGO = 5, N = 32;
  // distanza della cresta dall'asse della nave dopo s (in B) dalla punta, e quanto cresce: la parte in più (0,32 B,
  // presa quasi tutta nel primo B) è l'apertura larga alla prua, poi resta solo la pendenza di Kelvin
  const lat = s => 0.06 + sa * s + 0.32 * (1 - Math.exp(-s / 0.55));
  const pendenza = s => sa + 0.32 / 0.55 * Math.exp(-s / 0.55);
  for (const lato of [-1, 1]) {
    let prima = null;
    for (let i = 0; i <= N; i++) {
      // punti più fitti vicino alla prua, dove la cresta curva
      const t = i / N, s = LUNGO * t ** 1.4, cx = lato * lat(s), cz = 0.05 + ca * s;
      // fuori: la normale alla cresta verso l'esterno (lontano dalla nave e un po' in avanti)
      const l = Math.hypot(ca, pendenza(s)), fx = lato * ca / l, fz = -pendenza(s) / l;
      // w: larghezza del braccio; a: quanto è bianco. Da fuori verso la nave: il bordo sfuma in poco (0,12 w), poi la
      // cresta piena per un terzo della larghezza, poi la schiuma che si dirada verso lo scafo
      const u = s / LUNGO, w = 0.35 + 0.4 * u, a = Math.min(1, 1.5 * (1 - u) ** 1.3);
      const g = [v(cx + fx * w * 0.12, cz + fz * w * 0.12, 0), v(cx, cz, a), v(cx - fx * w * 0.3, cz - fz * w * 0.3, a),
        v(cx - fx * w * 0.65, cz - fz * w * 0.65, a * 0.45), v(cx - fx * w, cz - fz * w, 0)];
      if (prima) for (let k = 0; k < 4; k++) quad(prima[k], prima[k + 1], g[k + 1], g[k]);
      prima = g;
    }
  }
  // il collare: un ventaglio da −110° a +110° attorno alla punta (0° = avanti, cioè −z): bianco pieno fino a metà
  // raggio, poi sfuma. Il centro sta un filo dietro la punta, così il bianco tocca lo scafo anche sotto la svasatura
  const C = 0.06, R = 0.6, PASSI = 16, centro = v(0, C, 1);
  let prima = null;
  for (let i = 0; i <= PASSI; i++) {
    const f = THREE.MathUtils.degToRad(-110 + 220 * i / PASSI), r = R * (0.7 + 0.3 * Math.cos(f)), sf = Math.sin(f), cf = Math.cos(f);
    const anello = [v(sf * r * 0.5, C - cf * r * 0.5, 0.9), v(sf * r, C - cf * r, 0)];
    if (prima) { ind.push(centro, prima[0], anello[0]); quad(prima[0], prima[1], anello[1], anello[0]); }
    prima = anello;
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  geo.setAttribute('color', new THREE.Float32BufferAttribute(col, 4));
  geo.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  geo.setIndex(ind);
  return geo;
}
// (16/12) la chiazza d'olio: un disco scuro, pieno al centro e sfumato sul bordo, con un po' di macchie
function textureChiazza() {
  const c = document.createElement('canvas'); c.width = c.height = 128;
  const g = c.getContext('2d'), gr = g.createRadialGradient(64, 64, 6, 64, 64, 62);
  gr.addColorStop(0, 'rgba(14,12,10,0.95)'); gr.addColorStop(0.55, 'rgba(18,16,14,0.7)'); gr.addColorStop(1, 'rgba(18,16,14,0)');
  g.fillStyle = gr; g.fillRect(0, 0, 128, 128);
  let semi = 11; const caso = () => (semi = (semi * 16807) % 2147483647) / 2147483647;
  for (let i = 0; i < 18; i++) {   // sbavature sul bordo, e un riflesso arcobaleno appena accennato
    const a = caso() * 6.283, r = 30 + caso() * 28, rr = 5 + caso() * 12;
    g.fillStyle = `rgba(16,14,12,${0.25 + caso() * 0.3})`; g.beginPath(); g.arc(64 + Math.cos(a) * r, 64 + Math.sin(a) * r, rr, 0, 6.283); g.fill();
  }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}
// la grana della schiuma: macchie bianche sparse su fondo semitrasparente (disegnata una volta, si ripete)
// fondo: quanto è coperto il fondo (0,6 la schiuma attorno agli scafi; l'onda di prua più piena, vedi sotto)
function textureSchiuma(fondo = 0.6) {
  const c = document.createElement('canvas'); c.width = c.height = 64;
  const g = c.getContext('2d');
  g.fillStyle = `rgba(255,255,255,${fondo})`; g.fillRect(0, 0, 64, 64);
  let semi = 7;
  const caso = () => (semi = (semi * 16807) % 2147483647) / 2147483647;
  for (let i = 0; i < 90; i++) {
    const x = caso() * 64, y = caso() * 64, r = 1 + caso() * 3.5;
    for (const [dx, dy] of [[0, 0], [64, 0], [-64, 0], [0, 64], [0, -64]]) {   // ripetuta senza cuciture
      g.fillStyle = `rgba(255,255,255,${0.5 + caso() * 0.5})`;
      g.beginPath(); g.arc(x + dx, y + dy, r, 0, Math.PI * 2); g.fill();
    }
  }
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 4;   // (4/12) come la scia: stesa sul mare, vista di taglio
  return t;
}
// la linea di galleggiamento delle navi a scatole (e dei modelli senza misura): lunghezza e larghezza per tipo
const LARGO_NAVE = [30, 20, 11, 17];

// tinta della livrea per squadra (vedi squadre.js). I segni sopra i bersagli stanno in grafica/segni.js.
const COL_TINTA = SQUADRE.map(q => new THREE.Color(q.tinta));
// la livrea dell'asso (16/12): un colore per ogni asso (missioni-dati.js), moltiplicato sul modello dello Zero
const LIVREE = new Map();
// (16/12) l'abilità si vede: il novellino è giallo-sabbia (moltiplicatori oltre 1: il verde del modello da solo darebbe solo oliva), il veterano più scuro e rosso
const TINTA_ABIL = [new THREE.Color(3, 2.3, 0.6), null, new THREE.Color('#d5604a')];
const tintaAsso = hex => { let c = LIVREE.get(hex); if (!c) LIVREE.set(hex, c = new THREE.Color(hex)); return c; };
// (16/12) una bruciatura a bordo irregolare: un disco il cui raggio ondeggia (da 0,6 a 1,0), in 14 punti, più un anello esterno
// più chiaro-trasparente (il colore dei vertici fa da alfa: l'orlo sfuma)
function geometriaBruciatura() {
  // al centro il foro annerito (colore scuro, pieno), intorno un anello di lamiera piegata e lucida (grigio chiaro, irregolare,
  // con l'orlo che sfuma): il bordo chiaro si legge anche su uno scafo scuro
  const N = 14, pos = [0, 0, 0], col = [0.03, 0.025, 0.02, 1], ind = [];
  let semi = 5; const rnd = () => (semi = (semi * 16807) % 2147483647) / 2147483647;
  for (let i = 0; i < N; i++) { const a = i / N * 6.283, r = 0.38 + rnd() * 0.18; pos.push(Math.cos(a) * r, Math.sin(a) * r, 0); col.push(0.04, 0.03, 0.025, 1); }
  for (let i = 0; i < N; i++) { const a = (i + 0.4) / N * 6.283, r = 0.8 + rnd() * 0.45; pos.push(Math.cos(a) * r, Math.sin(a) * r, 0); col.push(0.62, 0.58, 0.52, 0.15); }
  for (let i = 0; i < N; i++) {
    const a = 1 + i, b = 1 + (i + 1) % N, c = 1 + N + i, d = 1 + N + (i + 1) % N;
    ind.push(0, a, b, a, c, b, b, c, d);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(col, 4)); g.setIndex(ind);
  return g;
}
const smussa = t => { t = Math.min(1, Math.max(0, t)); return t * t * (3 - 2 * t); };
// (16/12) quanto si inclina una nave che affonda: [rollio, beccheggio] in radianti. Metà vanno giù di poppa (la prua si
// alza), le altre di prua; ognuna si corica su un lato. Il rollio accelera: i primi 10 s piano, poi si corica in fretta
// (p = dove sono arrivati i colpi sullo scafo, -1 poppa … +1 prua; sopra ±0,25 decide lui: colpita a prua affonda di prua, a poppa di poppa)
const puntoColpi = n => n.colpiPeso > 0 ? n.colpiLungo / n.colpiPeso : 0;
const latoGiu = k => k % 2 ? -1 : 1;   // il fianco (x locale) che va sotto quando la nave si corica: inclina() ruota di lato·rollio attorno all'asse lungo
function inclina(k, giu, p = 0) {
  const lato = k % 2 ? 1 : -1, alza = p > 0.25 ? -1 : p < -0.25 ? 1 : k % 3 === 0 ? -1 : 1, grande = k % 5 === 0 ? 0.8 : 1;
  return [lato * 1.05 * grande * smussa(giu / 38) * (0.4 + 0.6 * smussa(giu / 14)), alza * 0.42 * grande * smussa((giu - 3) / 30)];
}
// (16/12) un bersaglio a terra che salta (aereo parcheggiato, mezzo, contraerea): la prima volta scoppio con detriti, poi un
// nastro di fumo nero continuo per 45 s, con qualche vampata. o: l'oggetto (tiene il suo nastro in o.chiFumo)
function distruggi(eff, o, tempo, g, fumaOra) {
  if (!o.mortoT) { o.mortoT = tempo; o.chiFumo = {}; eff.esplodi(o.x, o.y + 1, o.z, g, true); eff.rogo(o.x, o.y, o.z, 1.2); }
  const et = tempo - o.mortoT;
  if (fumaOra && et < 45) { eff.fumata(o.x, o.y + 2 + et * 0.15, o.z, o.chiFumo, 1.1 + 0.8 * (1 - et / 45), 1); if (Math.random() < 0.25) eff.rogo(o.x, o.y, o.z, 0.8); }
}
// (16/12) un bersaglio a terra ferito ma ancora vivo (cannone, mezzo, batteria): sopra il 30% di danno un nastro di fumo
// che ingrossa e si scurisce, a 35% e 65% un pezzo salta via (scoppietto con detriti), l'annerimento sale a gradini.
// Ritorna il gradino di annerimento 0..4 (chi lo disegna cambia colore solo quando cambia)
function ferito(eff, o, tempo, fumaOra, quota = 1.5) {
  const f = o.saluteMax > 0 ? 1 - Math.max(0, o.salute) / o.saluteMax : 0;
  if (f <= 0.02) return 0;
  const V = o.vfxF || (o.vfxF = { chi: {}, st: 0 });
  if (f > 0.35 && V.st < 1) { V.st = 1; eff.esplodi(o.x, o.y + 1, o.z, 0.3, true); }
  if (f > 0.65 && V.st < 2) { V.st = 2; eff.esplodi(o.x, o.y + 1, o.z, 0.45, true); eff.rogo(o.x, o.y + 1, o.z, 0.7); }
  // un bersaglio fermo non trascina il nastro: il punto d'emissione sale (9 m/s) e ogni 5 s ricomincia; due nastri sfalsati
  // di 2,5 s, così una colonna c'è sempre. Un mezzo in marcia trascina il suo nastro da solo
  if (f > 0.3 && fumaOra) {
    const forza = 0.9 + 1.6 * f, scuro = 0.3 + 0.7 * f;
    for (let k = 0; k < 2; k++) {
      const ph = ((tempo + k * 2.5) % 5);
      const nastro = V.chi2 || (V.chi2 = [{}, {}]);
      if (ph < (V['ph' + k] ?? 9)) nastro[k] = {};
      V['ph' + k] = ph;
      eff.fumata(o.x, o.y + quota + (o.vel > 2 ? 0 : ph * 9), o.z, nastro[k], forza, scuro);
    }
  }
  return Math.min(4, Math.ceil(f * 4));
}
const AFFONDA = 75;   // secondi per andare sotto (Davide 24/11: «piano piano»)
const NERO = new THREE.Color(0x0b0a09), nero = new THREE.Color();
// fin dove si vede il modello vero di una nave, per tipo (portaerei, incrociatore, cacciatorpediniere, trasporto)
const VICINO_NAVE = [5000, 4500, 2600, 3500];

// ---- tutto insieme ----
// lume: quanto più del bianco brillano i traccianti (vedi splendore() in grafica/schermo.js)
// riflessi: la mappa d'ambiente (grafica/ambiente.js), la luce del cielo sui modelli; null = senza
// compila: (gruppo) → promessa, prepara i programmi di un gruppo prima di disegnarlo (scena.js)
export function creaNemici3d(scena, partita, eff, q, lume = 1, riflessi = null, compila = null) {
  // il materiale di un modello vero (uno per modello, vedi grafica/flotta.js)
  const matDi = g => materialeModello(g, q.modelli, riflessi);
  // la luce del cielo anche sui modelli fatti in codice (aerei lontani, navi a scatole, mezzi e postazioni), con la
  // stessa forza dei modelli veri in Lambert: al cambio vicino/lontano non si vede uno scalino
  for (const m of [matZero, matTerra]) if (m.envMap !== riflessi) { m.envMap = riflessi; m.envMapIntensity = CIELO_INTENSITA.lambert; m.needsUpdate = true; }
  // fumo e fuoco: da grafica/effetti.js. `sbuffo` è la forma corta per uno sbuffo che sale dritto
  const tinte = new Map();
  const tinta3 = h => { let c = tinte.get(h); if (!c) tinte.set(h, c = new THREE.Color(h)); return c; };
  const sbuffo = (x, y, z, da, a, r0, r1, vita, sale = 4, op = 0.9) => eff.fumo.lancia(x, y, z, 0, sale, 0, r0, r1, vita, tinta3(da), tinta3(a), op);

  // i modelli veri: finché non arrivano, `flotta` è vuota e si usano quelli fatti in codice
  let flotta = {};
  let attesaEroe = null, trailerVoluto = false;   // la portaerei del trailer: la sua promessa, e se il trailer partirà (cinema)
  const modello = (nome, riserva) => flotta[nome] || riserva;

  // aerei in volo: un gruppo di istanze per modello. Gli Zero che attaccano il giocatore (lo Zero e, uno su tre, lo
  // Shinden) e quelli della battaglia su Midway (sim/battaglia.js: Zero e B5N giapponesi, Wildcat (vestito da P-47), Corsair e Mustang
  // americani). Finché i modelli veri non arrivano, lo Zero fatto in codice (americano per i blu). Eliche a parte.
  const geoZero = _zeroG || (_zeroG = geometriaZero());
  const geoUsa = _usaG || (_usaG = geometriaZero(LIVREA_USA));
  const MAXZ = 32;
  const geoBomb = _bombG || (_bombG = geometriaBombardiere());
  const geoBombUsa = _bombUsaG || (_bombUsaG = geometriaBombardiere(true));
  // (6/12) 'zero2': il secondo Zero di Davide (grigio, A6M2 delle portaerei): solo grafica, la simulazione non lo sa.
  // VESTE: il modello che veste un aereo della battaglia quando il suo non c'è più. Il Wildcat di Sketchfab era non
  // commerciale (App Store): la battaglia lo chiama ancora 'f4f' (sim/battaglia.js, non si tocca), qui vola il P-47
  const VESTE = { f4f: 'p47' };
  // (51) in coda il B-25: i G3M visti da chi gioca per il Giappone (i nemici bimotori) sono americani
  const VOLO = ['zero', 'shinden', 'zero2', ...MODELLI_BATTAGLIA.filter(n => n !== 'zero' && n !== 'f6f').map(n => VESTE[n] || n), 'b25', 'f6f'];   // 'f6f' (17/12) in coda: gli indici dei modelli già presenti non cambiano
  const IDX = Object.fromEntries(VOLO.map((n, i) => [n, i]));
  const AMERICANI = new Set(['p47', 'f4u', 'p51', 'p38', 'tbf', 'sbd', 'b25', 'f6f']), BIMOTORI = new Set(['b25', 'g3m']), BOMBARDIERI = new Set(['b25', 'g3m', 'b5n', 'd3a']);
  // la forma fatta in codice per ogni modello, da vicino (finché il modello vero non arriva) e da lontano
  const forma = (n, lontano) => n === 'b17' ? geoBombUsa : AMERICANI.has(n) ? geoUsa : (lontano ? BOMBARDIERI : BIMOTORI).has(n) ? geoBomb : geoZero;
  const zeriIm = VOLO.map(n => { const im = istanze(scena, forma(n, false), MAXZ, matZero); im.count = 0; if (q.ombre) im.castShadow = true; return im; });
  // (24/11) lontano (oltre VICINO metri, o oltre i posti "veri" per modello) ogni aereo si disegna con la forma leggera:
  // così cinquanta bimotori e la loro scorta stanno nel conto dei triangoli di un telefono. Dall'1/12 la forma leggera è
  // la copia `lod` del modello vero (un migliaio di triangoli, stessa livrea); la sagoma in codice solo finché non arriva
  // (6/12) il tetto non è più un numero fisso di modelli per tipo (4 G3M, 6 B5N…): in una formazione di bombardieri il
  // quinto G3M a 150 m restava la copia leggera, «a cubetti». Ora un tetto di triangoli per tutti gli aerei in volo, speso
  // dal più vicino (vedi aggiorna): telefono (media) 90k, alta 150k, bassa 50k. Il fotogramma del telefono resta sotto ~250k
  const MAXF = 110, VICINO = 900, TETTO_AEREI = q.ombre >= 2048 ? 150000 : q.ombre ? 90000 : 50000;
  const lontaniIm = VOLO.map(n => { const im = istanze(scena, forma(n, true), MAXF, matZero); im.count = 0; return im; });
  // (13/12, W5a) i più vicini si disegnano col pilota vivo sotto un tettuccio di vetro (grafica/aerei-vivi.js)
  // (15/12) dei vivi solo i programmi, non le texture (vedi aerei-vivi.js, modello)
  const vivi = creaAereiVivi(scena, q, compila && (g => compila(g, false)));
  const coda = [];   // gli aerei in volo di questo fotogramma, da mettere in fila per distanza (vedi aggiorna)
  const SENZA_DISCO = new Set(['shinden', 'b25', 'g3m', 'b17']);   // elica dietro, o più motori: niente disco sul muso
  // (9/12) il disco va anche sulle copie leggere fino a LONTANO_ELICA metri: le pale ferme sono tagliate anche da quelle.
  // Il colore di istanza porta fase, pale e punte (vedi creaMaterialeElicheIstanze): il ritaglio lo sposta con la matrice
  const MAXEL = 192, LONTANO_ELICA = 1600;
  const elicheIm = new THREE.InstancedMesh(new THREE.CircleGeometry(1, 28), matElica, MAXEL);
  elicheIm.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(MAXEL * 3), 3);
  elicheIm.count = 0; elicheIm.frustumCulled = false; scena.add(elicheIm);
  // (2/12) a ogni fotogramma si disegnano solo le copie dentro l'inquadratura e fanno ombra solo quelle dentro il
  // riquadro dell'ombra (grafica/ritaglio.js): aerei, navi e mezzi lontani o alle spalle non costano più niente
  const ritaglio = creaRitaglio(scena, nascosta);
  for (const im of [...zeriIm, ...lontaniIm, elicheIm]) ritaglio.segui(im);
  // (16/12) danni progressivi degli aerei in volo: più vita persa, più fori sulla lamiera (un solo gruppo di istanze, scuri,
  // appoggiati alla superficie del modello vicino), più fumo (vola) e, a tre soglie, un pezzo che si stacca (rottami.js).
  // Solo grafica: legge salute e scudo, non scrive niente nella simulazione.
  const MAXFORI = q.ombre >= 2048 ? 120 : q.ombre ? 60 : 30, FORI_PER_AEREO = 8;
  const foriIm = new THREE.InstancedMesh(new THREE.CircleGeometry(1, 7),
    new THREE.MeshBasicMaterial({ color: 0x0b0908, side: THREE.DoubleSide, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }), MAXFORI);
  foriIm.count = 0; foriIm.frustumCulled = false; foriIm.renderOrder = 2; scena.add(foriIm);
  // dove stanno i fori, per modello: punti scelti a caso (sempre gli stessi, seme fisso) sulle facce che guardano in su o di
  // lato, con la normale. Si calcolano la prima volta che il modello si vede da vicino
  const puntiFori = new Map();
  function foriDi(v) {
    let l = puntiFori.get(v);
    if (l) return l;
    l = [];
    const geo = zeriIm[v].geometry, pos = geo.attributes.position, nor = geo.attributes.normal, ind = geo.index;
    if (!geo.boundingSphere) geo.computeBoundingSphere();
    const nt = (ind ? ind.count : pos.count) / 3, rag = geo.boundingSphere.radius;
    let seme = 12345 + v * 977;
    const rnd = () => ((seme = (seme * 1103515245 + 12345) >>> 0) / 4294967296);
    for (let prova = 0; prova < 400 && l.length < 16 && nor && nt > 0; prova++) {
      const t = Math.floor(rnd() * nt), i0 = ind ? ind.getX(t * 3) : t * 3, i1 = ind ? ind.getX(t * 3 + 1) : t * 3 + 1, i2 = ind ? ind.getX(t * 3 + 2) : t * 3 + 2;
      let a = rnd(), b = rnd(); if (a + b > 1) { a = 1 - a; b = 1 - b; }
      const c = 1 - a - b, P = new THREE.Vector3(), N = new THREE.Vector3();
      P.set(pos.getX(i0) * a + pos.getX(i1) * b + pos.getX(i2) * c, pos.getY(i0) * a + pos.getY(i1) * b + pos.getY(i2) * c, pos.getZ(i0) * a + pos.getZ(i1) * b + pos.getZ(i2) * c);
      N.set(nor.getX(i0) * a + nor.getX(i1) * b + nor.getX(i2) * c, nor.getY(i0) * a + nor.getY(i1) * b + nor.getY(i2) * c, nor.getZ(i0) * a + nor.getZ(i1) * b + nor.getZ(i2) * c);
      if (N.lengthSq() < 0.5) continue;
      N.normalize();
      if (N.y < 0.4 && Math.abs(N.x) < 0.7) continue;   // niente pancia né muso: fori sul dorso e sui fianchi
      // appena fuori dalla lamiera (0,4% del raggio), così il disco non ci affonda dentro
      l.push({ p: P.addScaledVector(N, rag * 0.004), n: N, r: rag * (0.035 + rnd() * 0.04) });
    }
    puntiFori.set(v, l);
    return l;
  }
  // quanto danno ha preso un aereo (0-1): vita e scudo persi, sul totale. Senza i massimi (un aereo del giocatore): 0
  const dannoDi = a => {
    const tot = (a.saluteMax || 0) + (a.scudoMax || 0);
    return tot > 0 ? Math.min(1, Math.max(0, 1 - ((a.salute || 0) + (a.scudo || 0)) / tot)) : 0;
  };
  const Z_ASSE = new THREE.Vector3(0, 0, 1);   // il disco è nel piano XY: la sua faccia guarda +Z
  const mForo = new THREE.Matrix4(), qForo = new THREE.Quaternion(), pForo = new THREE.Vector3(), sForo = new THREE.Vector3();
  let nFori = 0;
  const dz = new THREE.Object3D(), mElica = new THREE.Matrix4(), mSposta = new THREE.Matrix4();
  // gli Zero che attaccano: uno su tre Shinden (come prima), gli altri a metà fra lo Zero verde e quello grigio
  const varianteVolo = z => [IDX.zero, IDX.zero2, IDX.shinden][z.id % 3];
  // (51, regole 51) dalla parte del Giappone (lato.js) la simulazione è la stessa, ma ogni aereo si veste dall'altra parte:
  // i caccia nemici sono americani (Corsair, Mustang, P-47, P-38), i bombardieri nemici TBF, SBD e B-25; gli amici della
  // battaglia sono Zero e Shinden e i G3M al posto dei B-17. I gregari restano del tipo del giocatore (modello 0 = Zero).
  let giap = false;
  const CACCIA_USA = ['f4u', 'p51', 'p47', 'p38'], CACCIA_GIAP = ['zero', 'zero2', 'shinden'];
  const NEMICO_USA = { zero: null, b5n: 'tbf', d3a: 'sbd', g3m: 'b25' };
  function indiceVolo(a) {
    const nome = a.m !== undefined ? MODELLI_BATTAGLIA[a.m] : null;
    const proprio = () => nome ? (nome === 'zero' && a.id % 2 ? IDX.zero2 : IDX[VESTE[nome] || nome]) : varianteVolo(a);
    if (!giap || a.gregario) return proprio();
    if (!nome) return IDX[CACCIA_USA[a.id % 4]];                        // gli Zero che attaccano il giocatore
    if (a.squadra === GIAPPONE) return IDX[(nome === 'g3m' && a.id % 2 === 0 ? 'b17' : NEMICO_USA[nome]) || CACCIA_USA[a.id % 4]];   // (regole 66) i G3M nemici: B-17 e B-25 a metà
    return nome === 'b17' ? IDX.g3m : IDX[CACCIA_GIAP[a.id % 3]];       // gli americani della battaglia, visti dal Giappone
  }
  const americano = sq => (sq === USA) !== giap;   // come si vede una squadra: gli aerei e le navi americani dall'altra parte
  // dove sta il disco dell'elica e quanto è grande: per i modelli veri l'asse e il raggio misurati (ELICHE in
  // grafica/carrelli.js, dal muso del modello); per la forma fatta in codice il muso di prima. Lo Shinden ha l'elica dietro
  const DISCHI = VOLO.map(n => ({ x: 0, y: 0, z: -4.25, r: 1.45, pale: n === 'zero' || n === 'zero2' ? 3 : 4, rossa: AMERICANI.has(n) ? 0 : 1 }));
  const misuraDisco = i => {
    const g = zeriIm[i].geometry, e = ELICHE[VOLO[i]], d = DISCHI[i];
    if (g.userData.muso === undefined) return;
    if (e) { [d.x, d.y, d.z] = puntoElica(VOLO[i], g.userData.muso); d.r = e.raggio; d.pale = e.pale; }
    else d.z = g.userData.muso - 0.15;
  };

  // aerei a terra, contraerea e mezzi: istanze create una volta per partita
  const geoPost = [geometriaPostazione(0), geometriaPostazione(1)], geoTorr = [geometriaTorretta(0), geometriaTorretta(1)];
  const geoMezzo = [geometriaCamion(), geometriaJeep()];
  const geoNave = _naviG || (_naviG = [0, 1, 2, 3].map(geometriaNave));
  // scie delle navi: un quadrato steso sull'acqua dietro ogni poppa, tutte in una chiamata di disegno
  const MAXN = 48;
  const posaBase = new THREE.Matrix4(), posaMat = new THREE.Matrix4();   // (regole 38) per muovere la portaerei
  const bracciPorta = [{}, {}];   // (regole 65) i due fili della prua della portaerei
  const corpoPorta = [{}, {}, {}, {}, {}];   // (16/12) la scia di poppa (1 centrale + 2 agli spigoli) e i fili lungo le due fiancate
  const bracciNave = new WeakMap();   // (43) per ogni nave i due fili della prua (chiavi dei nastri)
  const scie = new THREE.InstancedMesh(new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2).translate(0, 0, 0.5),
    new THREE.MeshBasicMaterial({ map: textureScia(), transparent: true, depthWrite: false, opacity: 0.75 }), MAXN);
  scie.count = 0; scie.frustumCulled = false; scie.renderOrder = 1; scena.add(scie);
  // la schiuma attorno agli scafi e l'onda di prua (vedi geometriaSchiuma), anche questa in una chiamata
  const schiume = new THREE.InstancedMesh(geometriaSchiuma(),
    new THREE.MeshBasicMaterial({ map: textureSchiuma(), vertexColors: true, transparent: true, depthWrite: false }), MAXN);
  schiume.count = 0; schiume.frustumCulled = false; schiume.renderOrder = 1; scena.add(schiume);
  // l'onda di prua (vedi geometriaOndaPrua): stessa grana ma più piena (la cresta deve leggersi bianca anche da lontano),
  // a due facce (è stesa piatta, la si vede da sopra e radente). (2/12) In una passata sola: three.js disegna le cose
  // trasparenti a due facce due volte (prima il retro, poi il davanti), ma un foglio piatto da sopra mostra una faccia
  // sola, e la seconda passata costava 15 mila triangoli a fotogramma per niente
  const onde = new THREE.InstancedMesh(geometriaOndaPrua(),
    new THREE.MeshBasicMaterial({ map: textureSchiuma(0.85), vertexColors: true, transparent: true, depthWrite: false, side: THREE.DoubleSide, forceSinglePass: true }), MAXN);
  onde.count = 0; onde.frustumCulled = false; onde.renderOrder = 1; scena.add(onde);
  // (2/12) scie, schiuma e onde di prua solo delle navi in inquadratura (erano sempre tutte e 28, anche alle spalle o a
  // decine di chilometri: 36 mila triangoli a fotogramma)
  for (const im of [scie, schiume, onde]) ritaglio.segui(im);
  // (16/12) le chiazze d'olio e nafta che restano sull'acqua dove è andata giù una nave: dischi scuri che si allargano piano
  const chiazze = new THREE.InstancedMesh(new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2),
    new THREE.MeshBasicMaterial({ map: textureChiazza(), transparent: true, depthWrite: false, opacity: 0.8 }), 24);
  chiazze.count = 0; chiazze.frustumCulled = false; chiazze.renderOrder = 1; scena.add(chiazze); ritaglio.segui(chiazze);
  // (16/12) naufraghi e scialuppe dopo un affondamento (solo navi grandi): scatolette che dondolano sull'acqua e vanno alla deriva.
  // Una chiamata di disegno sola; scialuppe arancio, marinai scuri
  const MAXNAUF = 120;
  const naufraghi = new THREE.InstancedMesh(new THREE.BoxGeometry(1, 1, 1), new THREE.MeshBasicMaterial({ color: 0xffffff }), MAXNAUF);
  naufraghi.count = 0; naufraghi.frustumCulled = false; scena.add(naufraghi); ritaglio.segui(naufraghi);
  // (16/12) i marinai in acqua sono uomini veri (grafica/uomo.js, leggeri): dalle spalle in su fuori dall'acqua, un braccio alzato che
  // agita (moto 2 dello shader). Le zattere e i pezzi di nave restano scatole. Una chiamata di disegno
  const MAXUMANI = 60, matUmani = materialeUomini();
  const umani = new THREE.InstancedMesh(uomoGeometria({ tinta: 1, leggero: true }), matUmani, MAXUMANI);
  const motoUmani = new THREE.InstancedBufferAttribute(new Float32Array(MAXUMANI * 2), 2); umani.geometry.setAttribute('moto', motoUmani);
  umani.count = 0; umani.frustumCulled = false; umani.castShadow = false; umani.setColorAt(0, new THREE.Color(1, 1, 1)); scena.add(umani); ritaglio.segui(umani);
  // la barca di soccorso (solo grafica): dopo 25 s da un affondamento arriva da lontano, raccoglie i marinai vicini uno dopo l'altro e riparte
  let barca = null, ultimoPasso = -1, ultimoNu = -1;
  // (16/12) i fori anneriti sullo scafo e sul ponte: un disco scuro per ogni colpo preso (fino a 10 a nave), fermo sulla nave
  // (segue la sua posa). Si disegnano solo quelle vive e vicine; una chiamata di disegno sola
  const MAXFN = 120;
  const foriNave = new THREE.InstancedMesh(geometriaBruciatura(),
    new THREE.MeshBasicMaterial({ color: 0xffffff, vertexColors: true, transparent: true, opacity: 1, depthWrite: false, side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }), MAXFN);
  foriNave.count = 0; foriNave.frustumCulled = false; foriNave.renderOrder = 2; scena.add(foriNave); ritaglio.segui(foriNave);
  // dove cade un colpo sullo scafo: un raggio contro il modello della nave (una volta sola per foro, poi si ricorda). Il foro
  // sta ATTACCATO alla lamiera, con la sua normale; se il raggio non trova niente (nessun modello vero) il foro non si disegna
  const raggio = new THREE.Raycaster(), matRaggio = new THREE.MeshBasicMaterial({ side: THREE.DoubleSide }), ricordaFori = new Map(), puntaR = new THREE.Vector3(), dirR = new THREE.Vector3();
  const quotaPonte = new Map();   // per modello: la quota del ponte scoperto (il piano orizzontale più basso lungo la mezzeria)
  const trovaPonte = (nm, malla, T) => {
    if (quotaPonte.has(nm)) return quotaPonte.get(nm);
    const q = [];
    for (let i = 0; i < 16; i++) {
      raggio.set(puntaR.set(((i % 3) - 1) * 1.2, 80, (i / 15 - 0.5) * 0.8 * T.lungo), dirR.set(0, -1, 0));
      const h = raggio.intersectObject(malla, false)[0];
      if (h && h.face && h.face.normal.y > 0.85) q.push(h.point.y);
    }
    q.sort((a, b) => a - b);
    const y = q.length ? q[Math.floor(q.length * 0.3)] : null;   // il 30º percentile: sotto cannoni, torri e sovrastrutture
    quotaPonte.set(nm, y);
    return y;
  };
  // Il foro si cerca fino a 8 volte: sul fianco vale solo una lamiera quasi verticale (non un cannone), sul ponte solo un piano
  // orizzontale alla quota del ponte (non il tetto di una sovrastruttura)
  const postoForo = (nm, geo, k, j, T, W) => {
    const chiave = nm + ':' + k + ':' + j;
    if (ricordaFori.has(chiave)) return ricordaFori.get(chiave);
    const malla = new THREE.Mesh(geo, matRaggio), flanco = j % 2 === 0, ponte = flanco ? null : trovaPonte(nm, malla, T);
    let r = null;
    for (let t = 0; t < 8 && !r; t++) {
      const lato = caso01(k + 3, j + t * 7) < 0.5 ? -1 : 1, u = (caso01(k + t, j) - 0.5) * 0.7 * T.lungo;
      if (flanco) { puntaR.set(lato * (W + 40), 2.5 + caso01(k + 7, j + t) * 5, u); dirR.set(-lato, 0, 0); }
      else if (ponte === null) break;
      else { puntaR.set((caso01(k + 5, j + t) - 0.5) * W * 0.9, 80, u); dirR.set(0, -1, 0); }
      raggio.set(puntaR, dirR);
      const c = raggio.intersectObject(malla, false)[0];
      if (!c || !c.face) continue;
      const nn = c.face.normal.clone();
      if (nn.dot(dirR) > 0) nn.negate();
      if (flanco ? (Math.abs(nn.x) < 0.6 || Math.abs(nn.y) > 0.65) : (nn.y < 0.85 || Math.abs(c.point.y - ponte) > 1.2)) continue;
      r = { p: c.point.clone().addScaledVector(nn, 0.1), n: nn };
    }
    ricordaFori.set(chiave, r);
    return r;
  };
  // il bagliore di brace nei fori freschi (gli ultimi due colpi, per 30 s): un disco arancio additivo che pulsa
  const bragia = new THREE.InstancedMesh(new THREE.CircleGeometry(0.55, 10),
    new THREE.MeshBasicMaterial({ color: 0xff7a1a, transparent: true, opacity: 0.9, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: -3, polygonOffsetUnits: -3 }), 40);
  bragia.count = 0; bragia.frustumCulled = false; bragia.renderOrder = 3; scena.add(bragia); ritaglio.segui(bragia);
  const mLoc = new THREE.Object3D(), qLoc = new THREE.Quaternion(), zLoc = new THREE.Vector3(0, 0, 1), mFor = new THREE.Matrix4(), PONTE = [22, 10, 7, 8];   // quota del ponte per tipo di nave
  const caso01 = (a, b) => { const q = Math.sin(a * 12.9898 + b * 78.233) * 43758.5453; return q - Math.floor(q); };
  const gente = [];   // { x, z, vx, vz, da (passo), raft, fase }
  // (16/12) la portaerei nemica colpita, come a Midway: l'hangar brucia, scoppiano i depositi (a soglie di danno), il ponte si
  // piega verso l'alto e gli aerei in fiamme scivolano in mare dal bordo. Solo grafica. extra: pezzi da disegnare in questo fotogramma
  // (con la stessa scatola dei naufraghi), caduti: aerei che cadono
  const extra = [], caduti = [];
  const clampU = u => u < -0.45 ? -0.45 : u > 0.45 ? 0.45 : u;
  const COL_LAMIERA = new THREE.Color(0xb4b0a4), COL_ARRUGGINITO = new THREE.Color(0xb5612b), COL_AEREO_BRUCIATO = new THREE.Color(0xd8d4c4);
  const mExtra = new THREE.Matrix4();
  // (16/12) gli aerei che scivolano in mare sono i modelli veri degli aerei parcheggiati (stessa geometria già caricata in `flotta`,
  // un gruppo di istanze per modello, 14 al massimo); se il file non è ancora arrivato restano le scatole
  const cadIm = new Map(), CAD_MAX = 14;
  const nomeCaduto = (n, k) => americano(n.squadra) ? ['sbd', 'f4u', 'tbf'][k % 3] : ['zero', 'b5n', 'zero'][k % 3];
  function cadPool(nome) {
    let im = cadIm.get(nome);
    if (!im && flotta[nome]) { im = istanze(scena, flotta[nome], CAD_MAX, matDi(flotta[nome])); im.count = 0; im.castShadow = false; im.userData.caduti = true; cadIm.set(nome, im); }
    return im;
  }
  function portaereiColpita(n, k, T, W, dm, dt, tempo, fumaOra, quotaP) {
    if (!n.vfxC) n.vfxC = { soglia: 0, prossimo: 0, prossimoH: 0, chiH: [{}, {}], chiP: [{}, {}, {}, {}] };
    const V = n.vfxC, nave = d.matrix;   // la posa della nave (d è già aggiornato)
    const mondo = (lx, ly, lz) => v.set(lx, ly, lz).applyMatrix4(nave);
    // scoppi alle soglie: 35%, 60%, 85% di danno: il deposito dell'hangar, poi quello dei siluri, poi i serbatoi
    const soglie = [0.35, 0.6, 0.85];
    while (V.soglia < 3 && dm > soglie[V.soglia]) {
      const u = (V.soglia - 1) * 0.28 * T.lungo, g = 1.8 + V.soglia * 0.5;
      mondo((Math.random() - 0.5) * W * 0.5, quotaP + 2, u);
      eff.esplodi(v.x, v.y, v.z, g, false); eff.colonna(v.x + (Math.random() - 0.5) * 30, v.z + (Math.random() - 0.5) * 30, 0.6);
      for (let j = 0; j < 5; j++) eff.rogo(v.x + (Math.random() - 0.5) * 12, v.y, v.z + (Math.random() - 0.5) * 12, 2);
      V.soglia++;
    }
    // l'hangar: due nastri di fumo nero larghi sul ponte, a metà nave, con vampate
    if (dm > 0.2 && fumaOra) for (let j = 0; j < 2; j++) {
      mondo((j - 0.5) * W * 0.4, quotaP + 1, (j ? 0.1 : -0.15) * T.lungo);
      eff.fumata(v.x, v.y + 6, v.z, V.chiH[j], 2.2 + 2 * dm, 1);
      if (Math.random() < 0.4) eff.rogo(v.x, v.y, v.z, 1.6 + dm, true);
    }
    // il ponte piegato: due lamiere strappate che si alzano a rampa (più danno, più alte), una arruginita e una scura
    if (dm > 0.3) {
      const al = Math.min(1, (dm - 0.3) / 0.5);
      for (const [i, lz, tilt, larg, col] of [[0, -0.18, 0.5, 0.7, COL_LAMIERA], [1, 0.12, -0.4, 0.55, COL_ARRUGGINITO]]) {
        mLoc.position.set((i - 0.5) * W * 0.25, quotaP + 1.5 + al * 4, lz * T.lungo); mLoc.rotation.set(tilt * al * 1.3, (i - 0.5) * 0.25, (i - 0.5) * 0.15);
        mLoc.scale.set(W * larg * 1.2, 1.3, 22 + 10 * al); mLoc.updateMatrix();
        extra.push({ m: new THREE.Matrix4().multiplyMatrices(nave, mLoc.matrix), c: col });
      }
    }
    // incendi sul ponte di volo: più danno, più fuochi, e si addensano dove sono arrivati i colpi (prua o poppa)
    if (dm > 0.1) {
      const p = puntoColpi(n), quanti = Math.min(9, 2 + Math.floor(dm * 10));
      for (let j = 0; j < quanti; j++) {
        const u = clampU(p * 0.32 + (caso01(k + 31, j) - 0.5) * (0.5 + dm * 0.4)), lat = (caso01(k + 37, j) - 0.5) * W * 0.8;
        mondo(lat, quotaP + 1.2, u * T.lungo);
        if (Math.random() < 0.6) eff.rogo(v.x, v.y + Math.random() * 2, v.z, 0.9 + dm * 1.4, true);
        if (j < 4 && fumaOra) eff.fumata(v.x, v.y + 3, v.z, V.chiP[j], 1.2 + 1.6 * dm, 1);
      }
    }
    // il carburante nell'hangar: dal 40% di danno, ogni 3-7 s un lampo di benzina che esplode dentro lo scafo (scoppio basso e vampata dai fianchi)
    if (dm > 0.4 && tempo >= V.prossimoH) {
      V.prossimoH = tempo + 3 + Math.random() * 4 * (1.2 - dm);
      const lat = (Math.random() < 0.5 ? -1 : 1) * W * 0.45, u = -0.12 + (Math.random() - 0.5) * 0.3;
      mondo(lat, quotaP - 4, u * T.lungo);
      eff.esplodi(v.x, v.y, v.z, 0.9 + dm, false);
      for (let j = 0; j < 4; j++) eff.rogo(v.x + (Math.random() - 0.5) * 8, v.y + 2 + j, v.z + (Math.random() - 0.5) * 8, 1.8, true);
    }
    // aerei in fiamme che scivolano in mare: dal danno 25%, ogni 3-8 s (più spesso con più danno), dal bordo del fianco che va sotto
    if (dm > 0.25 && tempo >= V.prossimo && caduti.length < 8) {
      V.prossimo = tempo + (3 + Math.random() * 5) * (1.3 - dm);
      const lato = latoGiu(k);
      mondo(lato * W * 0.48, quotaP + 1.5, (Math.random() - 0.5) * 0.5 * T.lungo);
      const lx = v.x, ly = v.y, lz = v.z; v.set(lato, 0, 0).transformDirection(nave);
      caduti.push({ x: lx, y: ly, z: lz, vx: v.x * 5, vy: 0, vz: v.z * 5, rot: Math.atan2(v.x, v.z), chi: {}, t: 0, nome: nomeCaduto(n, caduti.length + k) });
    }
  }

  // la portaerei che affonda: man mano che si corica gli aerei del ponte scivolano in mare dal fianco che va giù, uno dopo l'altro,
  // sempre più in fretta (poi la nave li segue). La posa è quella già composta in d (con rollio e beccheggio)
  function aereiScivolano(n, k, T, W, giu, quotaP) {
    if (!n.vfxC) n.vfxC = { soglia: 3, prossimo: 0, prossimoH: 0, chiH: [{}, {}], chiP: [{}, {}, {}, {}] };
    const V = n.vfxC;
    if (giu < 1.5 || giu > 34 || giu < V.prossimo || caduti.length >= 14) return;
    V.prossimo = giu + 0.5 + Math.random() * 1.1;
    const lato = latoGiu(k), nave = d.matrix;
    v.set(lato * W * 0.46, quotaP + 1.5, (Math.random() - 0.5) * 0.8 * T.lungo).applyMatrix4(nave);
    const px = v.x, py = v.y, pz = v.z; v.set(lato, 0, 0).transformDirection(nave);
    const f = 3 + Math.min(9, giu * 0.5);
    caduti.push({ x: px, y: Math.max(py, 2), z: pz, vx: v.x * f, vy: 0, vz: v.z * f, rot: Math.atan2(v.x, v.z), chi: {}, t: 0, nome: nomeCaduto(n, caduti.length + k) });
  }

  const COL_ZATTERA = new THREE.Color(0xe8741c), COL_MARINAIO = new THREE.Color(0x1d1a17), COL_GIUBBOTTO = new THREE.Color(0xf2d24a);
  const COL_MARINAIO_VERO = new THREE.Color(0x3a4150), COL_BARCA = new THREE.Color(0x6d7478), COL_ZATTERA_BIANCA = new THREE.Color(0xe6e4da);
  // ---- (16/12, regole 66) i sommergibili: scafo, torretta, periscopio con la sua scia, immersione e affondamento ----
  const sommGr = new THREE.Group(); scena.add(sommGr);
  const sommMat = new THREE.MeshStandardMaterial({ color: 0x5a666a, roughness: 0.8, metalness: 0.15 });
  const sommMatPer = new THREE.MeshStandardMaterial({ color: 0x15191b, roughness: 0.5, metalness: 0.5 });
  let sommDi = null; const sommV = [];
  function costruisciSomm(lista) {
    while (sommGr.children.length) sommGr.remove(sommGr.children[0]);
    sommV.length = 0; sommDi = lista;
    for (const m of lista) {
      const g = new THREE.Group(), S = 78;
      const scafo = new THREE.Mesh(new THREE.CylinderGeometry(3.3, 3.3, S - 14, 14, 1).rotateX(Math.PI / 2), sommMat); g.add(scafo);
      const prua = new THREE.Mesh(new THREE.SphereGeometry(3.3, 14, 8), sommMat); prua.scale.set(1, 1, 2.1); prua.position.z = (S - 14) / 2; g.add(prua);
      const poppa = new THREE.Mesh(new THREE.SphereGeometry(3.3, 14, 8), sommMat); poppa.scale.set(0.9, 0.9, 1.9); poppa.position.z = -(S - 14) / 2; g.add(poppa);
      const torre = new THREE.Mesh(new THREE.BoxGeometry(2.6, 4.6, 11), sommMat); torre.position.set(0, 4.4, 4); g.add(torre);
      const ponte = new THREE.Mesh(new THREE.BoxGeometry(5.2, 0.5, 60), sommMat); ponte.position.set(0, 2.9, -2); g.add(ponte);
      const cannone = new THREE.Mesh(new THREE.CylinderGeometry(0.28, 0.28, 5, 6).rotateX(Math.PI / 2), sommMatPer); cannone.position.set(0, 3.7, 22); g.add(cannone);
      g.visible = false; sommGr.add(g);
      const per = new THREE.Group();
      per.add(new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.16, 4, 6), sommMatPer));
      const testa = new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.4, 0.9), sommMatPer); testa.position.set(0, 1.9, 0.3); per.add(testa);
      per.visible = false; sommGr.add(per);
      sommV.push({ g, per, chi: {}, chiPoppa: {}, chiFumo: {}, olio: 0, spruzzo: 0, vistoVivo: true });
    }
  }
  function aggiornaSomm(s, dt) {
    const L = s.sommergibili || [];
    if (L !== sommDi) costruisciSomm(L);
    for (let k = 0; k < L.length; k++) {
      const m = L[k], V = sommV[k];
      const dx = m.x - pos[0], dz = m.z - pos[2], lont2 = dx * dx + dz * dz;
      const el = m.vivo ? 0 : (s.passo - m.affondataAl) / 60;
      if (!m.vivo && el > 16) { V.g.visible = false; V.per.visible = false; continue; }
      if (lont2 > 9000 * 9000) { V.g.visible = false; V.per.visible = false; continue; }
      const ang = Math.atan2(m.fx, m.fz);
      let giu = m.prof * 9, beccheggio = 0;
      if (!m.vivo) {   // affonda di poppa con la prua in alto, 14 s
        const u = Math.min(1, el / 14); giu = 9 * smussa(u) + m.prof * 9 + 2; beccheggio = -0.45 * smussa(Math.min(1, el / 6));
      }
      V.g.position.set(m.x, -0.9 - giu + (m.vivo ? Math.sin(oraT * 0.9 + k) * 0.12 * (1 - m.prof) : 0), m.z);
      V.g.rotation.set(beccheggio, ang, m.vivo ? Math.sin(oraT * 0.7 + k * 2) * 0.03 * (1 - m.prof) : 0.5 * smussa(Math.min(1, el / 8)), 'YXZ');
      V.g.visible = true;
      // il periscopio: su quando è sotto (e vivo), con la sua scia a nastro
      const sott = m.vivo && m.prof > 0.45;
      V.per.visible = sott;
      if (sott) {
        const px = m.x + m.fx * 6, pz = m.z + m.fz * 6;
        V.per.position.set(px, 0.15 + (1 - Math.min(1, m.prof)) * 0.6, pz); V.per.rotation.y = ang;
        eff.nastro(V.chi, px, 0.28, pz, 'scia', 0.9, 0.55);
        if (Math.random() < 0.25 && lont2 < 2500 * 2500) eff.schiuma(px, pz, 0.12);
      } else if (m.vivo) {
        // in superficie: la scia dello scafo a poppa
        eff.nastro(V.chiPoppa, m.x - m.fx * 36, 0.3, m.z - m.fz * 36, 'scia', 0.9, 2.2);
        if (m.prof > 0.02 && m.prof < 0.45 && Math.random() < 0.5 && lont2 < 3000 * 3000) eff.schiuma(m.x + m.fx * 20, m.z + m.fz * 20, 0.7);   // l'immersione
      }
      if (!m.vivo) {
        // fumo di nafta e bolle, poi l'olio
        if (el < 10 && Math.random() < 0.5) { eff.fumata(m.x - m.fx * 20, 3, m.z - m.fz * 20, V.chiFumo, 2, 1); }
        if (el < 12 && Math.random() < 0.4) eff.schiuma(m.x + (Math.random() - 0.5) * 30, m.z + (Math.random() - 0.5) * 30, 1.2);
        if (!V.olio && el > 3) { V.olio = 1; if (olio.length < 24) olio.push({ x: m.x, z: m.z, da: m.affondataAl, r: 55 }); }
      }
    }
  }
  // ---- (regole 72) lo sbarco anfibio: mezzi da sbarco con la scia, batterie costiere, cortina di fumo dei cacciatorpediniere ----
  const sbGr = new THREE.Group(); scena.add(sbGr);
  const sbMatScafo = new THREE.MeshStandardMaterial({ color: 0x5b6240, roughness: 0.85, metalness: 0.1 });
  const sbMatScuro = new THREE.MeshStandardMaterial({ color: 0x2a2f1f, roughness: 0.9 });
  const sbMatSacchi = new THREE.MeshStandardMaterial({ color: 0x8a7a58, roughness: 1 });
  const sbMatCanna = new THREE.MeshStandardMaterial({ color: 0x3a3d3a, roughness: 0.6, metalness: 0.4 });
  const sbMatBruciato = new THREE.MeshStandardMaterial({ color: 0x1b1a18, roughness: 1 });
  let sbMezziDi = null, sbBattDi = null; const sbMezzi = [], sbBatt = [], sbNavi = [{}, {}, {}];
  // (regole 72) lo sbarco sulla sabbia, solo grafica e a numero chiuso (telefono): fino a 80 soldati (una sola istanza), 4 carri (due istanze)
  const SB_MAX_S = 80, SB_MAX_C = 4;
  const sbSoldIm = new THREE.InstancedMesh(new THREE.BoxGeometry(0.55, 1.7, 0.45), new THREE.MeshStandardMaterial({ color: 0x3f4630, roughness: 1 }), SB_MAX_S);
  const sbCarroScafo = new THREE.InstancedMesh(new THREE.BoxGeometry(3, 1.3, 5.6), sbMatScafo, SB_MAX_C);
  const sbCarroTorre = new THREE.InstancedMesh(new THREE.BoxGeometry(1.9, 0.9, 2.2), sbMatScafo, SB_MAX_C);
  for (const im of [sbSoldIm, sbCarroScafo, sbCarroTorre]) { im.count = 0; im.frustumCulled = false; scena.add(im); }
  const sbSold = [], sbCarri = [], sbD = new THREE.Object3D();
  let sbSoldDi = null, sbEspl = 0, sbPrimoSbarco = -1;
  const sbRnd = (a, b) => a + Math.random() * (b - a);
  function costruisciSbarco(s) {
    while (sbGr.children.length) sbGr.remove(sbGr.children[0]);
    sbMezzi.length = 0; sbBatt.length = 0; sbMezziDi = s.sbarchi; sbBattDi = s.batterieCosta;
    for (const m of s.sbarchi) {
      const g = new THREE.Group();
      const scafo = new THREE.Mesh(new THREE.BoxGeometry(5.2, 1.7, 11), sbMatScafo); scafo.position.y = 0.4; g.add(scafo);
      const prua = new THREE.Mesh(new THREE.BoxGeometry(4.6, 1.7, 2.4), sbMatScafo); prua.position.set(0, 0.2, 6.3); prua.rotation.x = 0.35; g.add(prua);
      const rampa = new THREE.Mesh(new THREE.BoxGeometry(4.4, 0.2, 2.4), sbMatScuro); rampa.position.set(0, 0.6, 7.6); rampa.rotation.x = -0.15; g.add(rampa);
      const cabina = new THREE.Mesh(new THREE.BoxGeometry(2.6, 2, 2.4), sbMatScafo); cabina.position.set(1.0, 1.9, -4); g.add(cabina);
      for (let k = 0; k < 8; k++) { const u = new THREE.Mesh(new THREE.BoxGeometry(0.6, 0.9, 0.6), sbMatScuro); u.position.set(-1.5 + (k % 3) * 1.2, 1.7, 1 + Math.floor(k / 3) * 1.4); g.add(u); }
      g.visible = false; sbGr.add(g);
      sbMezzi.push({ g, rampa, chi: {}, chiFumo: {}, ru: 0 });
    }
    for (const b of s.batterieCosta) {
      const g = new THREE.Group();
      const sacchi = new THREE.Mesh(new THREE.CylinderGeometry(5.2, 5.8, 1.6, 12), sbMatSacchi); sacchi.position.y = 0.5; g.add(sacchi);
      const perno = new THREE.Mesh(new THREE.CylinderGeometry(1.3, 1.6, 2.2, 8), sbMatCanna); perno.position.y = 2; g.add(perno);
      const brandeggio = new THREE.Group(); brandeggio.position.y = 3;
      const canna = new THREE.Mesh(new THREE.BoxGeometry(0.55, 0.55, 8), sbMatCanna); canna.position.set(0, 0.3, 4.2); canna.rotation.x = -0.18; brandeggio.add(canna);
      const scudo = new THREE.Mesh(new THREE.BoxGeometry(2.6, 1.8, 0.3), sbMatCanna); scudo.position.set(0, 0.4, 0.9); brandeggio.add(scudo);
      g.add(brandeggio); g.position.set(b.x, b.y - 0.3, b.z); g.visible = false; sbGr.add(g);
      sbBatt.push({ g, brandeggio, sacchi, perno, chi: {}, vistoVivo: true });
    }
  }
  function aggiornaSbarco(s, dt) {
    if (s.sbarchi !== sbMezziDi || s.batterieCosta !== sbBattDi) costruisciSbarco(s);
    if (!s.sbarco) return;
    for (let k = 0; k < s.sbarchi.length; k++) {
      const m = s.sbarchi[k], V = sbMezzi[k], dx = m.x - pos[0], dz = m.z - pos[2], lont2 = dx * dx + dz * dz;
      const el = m.vivo ? 0 : (s.passo - m.affondataAl) / 60;
      if (lont2 > 9000 * 9000 || (!m.vivo && el > 14)) { V.g.visible = false; continue; }
      V.g.visible = true;
      const onda = m.vivo && !m.sbarcato ? Math.sin(oraT * 1.7 + k) * 0.08 : 0;
      V.g.position.set(m.x, 0.15 + onda - (m.vivo ? 0 : 2.2 * smussa(el / 6)), m.z);
      V.g.rotation.set(m.vivo ? Math.sin(oraT * 1.3 + k * 1.7) * 0.025 : 0.25 * smussa(el / 6), Math.atan2(m.fx, m.fz), m.vivo ? Math.sin(oraT * 1.1 + k) * 0.03 : 0.4 * smussa(el / 6), 'YXZ');
      V.ru = m.sbarcato ? Math.min(1, V.ru + dt * 0.8) : 0; V.rampa.rotation.x = -0.15 + 0.9 * V.ru;
      if (m.vivo && !m.sbarcato) {
        eff.nastro(V.chi, m.x - m.fx * 6, 0.35, m.z - m.fz * 6, 'scieNave', 0.8, 0.45);
        if (lont2 < 1500 * 1500 && Math.random() < 0.3) eff.schiuma(m.x + m.fx * 6, m.z + m.fz * 6, 0.35);
      }
      if (!m.vivo && el < 9) eff.fumata(m.x, 2.5, m.z, V.chiFumo, 2, 1);
      else if (m.vivo && m.salute < m.saluteMax * 0.5) eff.fumata(m.x - m.fx * 3, 3, m.z - m.fz * 3, V.chiFumo, 1, 0.6);
    }
    for (let k = 0; k < s.batterieCosta.length; k++) {
      const b = s.batterieCosta[k], V = sbBatt[k], dx = b.x - pos[0], dz = b.z - pos[2], lont2 = dx * dx + dz * dz;
      V.g.visible = lont2 < 9000 * 9000;
      if (!V.g.visible) continue;
      if (b.vivo) {
        V.brandeggio.rotation.y = b.mira;
        const f = 1 - Math.max(0, b.salute) / b.saluteMax;
        if (f > 0.3) {
          if (!V.t0 || (s.passo / 60) - V.t0 > 5) { V.t0 = (s.passo / 60); V.chi = {}; }
          eff.nastro(V.chi, b.x, b.y + 2 + ((s.passo / 60) - V.t0) * 9, b.z, 'fumataScura', Math.min(1, f + 0.2), 0.6 + f);
        }
        if (f > 0.35 && !V.st1) { V.st1 = 1; eff.esplodi(b.x, b.y + 1, b.z, 0.35, true); }
        if (f > 0.65 && !V.st2) { V.st2 = 1; eff.esplodi(b.x, b.y + 1, b.z, 0.5, true); eff.rogo(b.x, b.y + 1, b.z, 0.7); V.sacchi.material = sbMatBruciato; }
      } else {
        if (V.vistoVivo) { V.vistoVivo = false; V.sacchi.material = sbMatBruciato; V.brandeggio.rotation.z = 0.5; V.brandeggio.rotation.x = 0.25; V.perno.material = sbMatBruciato; }
        const e = (s.passo - b.distruttaAl) / 60;
        if (b.distruttaAl >= 0 && e < 45) eff.nastro(V.chi, b.x, b.y + 2, b.z, 'fumataScura', 1, 1.2);
      }
    }
    // la cortina: i cacciatorpediniere (non l'incrociatore) stendono un nastro largo e bianco dietro di sé
    s.sbarco.navi.forEach((n, i) => { if (n.fumo && n.vivo) eff.nastro(sbNavi[i], n.x - n.fx * 55, 4, n.z - n.fz * 55, 'cortina', 1, 1); });
    sulSbarco(s, dt);
  }
  // soldati che scendono dalle rampe, carri che avanzano, scoppi di sabbia: finché il fuoco dura (90 s dopo il primo mezzo a terra)
  function sulSbarco(s, dt) {
    if (sbSoldDi !== s.sbarchi) { sbSoldDi = s.sbarchi; sbSold.length = 0; sbCarri.length = 0; sbPrimoSbarco = -1; for (const V of sbMezzi) V.fatti = 0; }
    for (let k = 0; k < s.sbarchi.length; k++) {
      const m = s.sbarchi[k], V = sbMezzi[k];
      if (!m.sbarcato || V.fatti || (s.passo - m.sbarcatoAl) < 70) continue;
      V.fatti = 1; if (sbPrimoSbarco < 0) sbPrimoSbarco = s.passo;
      const dx = m.x - pos[0], dz = m.z - pos[2];
      if (dx * dx + dz * dz > 6000 * 6000) continue;
      for (let q = 0; q < 8 && sbSold.length < SB_MAX_S; q++) {
        const lat = (q - 3.5) * 1.1, sx = m.x + m.fx * 8 - m.fz * lat, sz = m.z + m.fz * 8 + m.fx * lat, d = sbRnd(45, 130), a = sbRnd(-0.35, 0.35);
        const fx = m.fx * Math.cos(a) - m.fz * Math.sin(a), fz = m.fz * Math.cos(a) + m.fx * Math.sin(a);
        sbSold.push({ x: sx, z: sz, fx, fz, resta: d, v: sbRnd(2.2, 3.4), rit: q * 0.35 + sbRnd(0, 0.4), fase: sbRnd(0, 6) });
      }
      if (k % 2 === 0 && sbCarri.length < SB_MAX_C) sbCarri.push({ x: m.x + m.fx * 9, z: m.z + m.fz * 9, fx: m.fx, fz: m.fz, resta: sbRnd(110, 170), rit: 3 + sbCarri.length * 1.5 });
    }
    // i soldati
    let n = 0, vivi = 0;
    for (const o of sbSold) {
      if (o.rit > 0) { o.rit -= dt; continue; }
      let giu = o.resta <= 0;
      if (!giu) { const p = o.v * dt; o.x += o.fx * p; o.z += o.fz * p; o.resta -= p; vivi++; }
      const h = quotaSuolo(s.terreno, o.x, o.z);
      if (h < -0.2 && !giu) { o.resta = 0; }   // in acqua: si ferma
      const y = Math.max(h, 0) + (giu ? 0.3 : 0.85 + Math.abs(Math.sin(oraT * 6 + o.fase)) * 0.12);
      sbD.position.set(o.x, y, o.z); sbD.rotation.set(giu ? 1.45 : 0.15, Math.atan2(o.fx, o.fz), 0); sbD.scale.set(1, 1, 1); sbD.updateMatrix();
      sbSoldIm.setMatrixAt(n++, sbD.matrix);
    }
    sbSoldIm.count = n; sbSoldIm.visible = n > 0; sbSoldIm.instanceMatrix.needsUpdate = true;
    // i carri
    let c = 0;
    for (const o of sbCarri) {
      if (o.rit > 0) { o.rit -= dt; continue; }
      if (o.resta > 0) { const p = 1.7 * dt; o.x += o.fx * p; o.z += o.fz * p; o.resta -= p; }
      const h = Math.max(quotaSuolo(s.terreno, o.x, o.z), 0), ang = Math.atan2(o.fx, o.fz);
      sbD.position.set(o.x, h + 0.9, o.z); sbD.rotation.set(0, ang, 0); sbD.updateMatrix(); sbCarroScafo.setMatrixAt(c, sbD.matrix);
      sbD.position.set(o.x, h + 2.0, o.z); sbD.updateMatrix(); sbCarroTorre.setMatrixAt(c, sbD.matrix);
      if (o.resta > 0) eff.nastro(o, o.x - o.fx * 3, h + 1.2, o.z - o.fz * 3, 'gomma', 0.8, 1.5);
      c++;
    }
    sbCarroScafo.count = sbCarroTorre.count = c; sbCarroScafo.visible = sbCarroTorre.visible = c > 0;
    sbCarroScafo.instanceMatrix.needsUpdate = sbCarroTorre.instanceMatrix.needsUpdate = true;
    // gli scoppi sulla sabbia: colpi sul bagnasciuga attorno ai soldati che avanzano, finché la battaglia dura
    if (vivi > 0 && sbPrimoSbarco >= 0 && (s.passo - sbPrimoSbarco) / 60 < 90) {
      sbEspl -= dt;
      if (sbEspl <= 0) {
        sbEspl = sbRnd(0.5, 1.1);
        const o = sbSold[Math.floor(Math.random() * sbSold.length)];
        if (o && (o.x - pos[0]) ** 2 + (o.z - pos[2]) ** 2 < 3500 * 3500) {
          const x = o.x + sbRnd(-14, 14), z = o.z + sbRnd(-14, 14), y = Math.max(quotaSuolo(s.terreno, x, z), 0);
          if (Math.random() < 0.4) eff.esplodi(x, y, z, 0.5, true, true); else eff.colpo(x, y, z, 'suolo');
        }
      }
    }
  }
  const olio = [];   // { x, z, da (passo), r (raggio finale m) }
  const VITA_OLIO = 150;
  // la regia dell'affondamento di una nave, ogni fotogramma finché va giù. giu: secondi dall'affondamento
  function affondamento(n, k, T, x, z, giu, fumaOra) {
    const grande = n.tipo === 0, g = grande ? 2.2 : n.tipo === 1 ? 1.6 : 1.2;
    if (!n.vfx) n.vfx = { scoppio: 0, secondo: 0, chi: [{}, {}, {}], olio: 0 };
    const V = n.vfx, lungo = T.lungo;
    // il deposito munizioni: un primo scoppio a centro nave e, se grande, un secondo più forte a distanza di qualche secondo
    if (!V.scoppio && giu > 0.4) {
      V.scoppio = 1;
      const u0 = puntoColpi(n) * lungo * 0.3, ux = x + n.fx * u0, uz = z + n.fz * u0;   // dal lato dove sono arrivati i colpi
      eff.esplodi(ux, 8, uz, g, false); eff.colonna(ux, uz, g * 0.7);
      for (let j = 0; j < 5; j++) eff.rogo(x + n.fx * (Math.random() - 0.5) * lungo * 0.6, 8, z + n.fz * (Math.random() - 0.5) * lungo * 0.6, 1.8, true);
    }
    if (!V.secondo && giu > (grande ? 3.2 : 2.4)) {
      V.secondo = 1;
      const o = (Math.random() < 0.5 ? -1 : 1) * lungo * 0.22;
      eff.esplodi(x + n.fx * o, 10, z + n.fz * o, g * 1.25, false); eff.colonna(x + n.fx * o, z + n.fz * o, g * 0.9);
    }
    // incendi a bordo: man mano che si inclina il fuoco corre lungo lo scafo e i fili di fumo nero salgono (nastri continui)
    if (fumaOra && giu < 55) {
      const forza = (1 - giu / 55) * (grande ? 1.6 : 1.2);
      for (let j = 0; j < 3; j++) {
        const u = (j - 1) * 0.3 + 0.1 * Math.sin(giu * 0.7 + j), lat = Math.sin(giu * 0.3 + k) * 4;
        const px = x + n.fx * lungo * u - n.fz * lat, pz = z + n.fz * lungo * u + n.fx * lat, py = Math.max(2, (grande ? 14 : 8) - giu * 0.1);
        eff.fumata(px, py + 4 + giu * 0.4, pz, V.chi[j], 1.2 + 1.4 * forza, 1);
        if (Math.random() < 0.5) eff.rogo(px, py, pz, 0.8 + forza, true);
      }
    }
    // il gorgo: quando la nave sta per sparire l'acqua gira in cerchio e ribolle dove era la poppa
    if (fumaOra && giu > AFFONDA * 0.55 && giu < AFFONDA + 2) {
      const a = giu * 2.2 + k, r = (4 + (giu - AFFONDA * 0.55) * 0.8) * (grande ? 1.6 : 1), cx = x + n.fx * lungo * 0.3, cz = z + n.fz * lungo * 0.3;
      for (let j = 0; j < 3; j++) eff.schiuma(cx + Math.cos(a + j * 2.1) * r, cz + Math.sin(a + j * 2.1) * r, 0.8);
    }
    // esplosioni secondarie: mentre brucia, ogni tanto qualcosa scoppia lungo lo scafo (munizioni, caldaie), sempre più rade
    if (giu > 4 && giu < 40 && giu >= (V.prossimo || 0)) {
      V.prossimo = giu + 1.2 + (giu - 4) * 0.12 + Math.random() * 1.5;
      const u = (Math.random() - 0.5) * 0.8, px = x + n.fx * lungo * u, pz = z + n.fz * lungo * u;
      eff.esplodi(px, 5 + Math.random() * 7, pz, 0.5 + 0.5 * g * Math.random(), false);
      if (Math.random() < 0.5) eff.colonna(px + (Math.random() - 0.5) * 20, pz + (Math.random() - 0.5) * 20, 0.35);
    }
    // marinai e scialuppe in acqua (navi grandi): nascono sui fianchi dopo qualche secondo
    if (!V.gente && giu > 6) {
      V.gente = 1;
      const nz = grande ? 5 : n.tipo === 2 ? 1 : 3, nm = grande ? 24 : n.tipo === 2 ? 5 : 12;
      for (let j = 0; j < nz + nm && gente.length < MAXNAUF; j++) {
        const lat = (Math.random() < 0.5 ? -1 : 1) * (14 + Math.random() * 26), lu = (Math.random() - 0.5) * lungo * 0.8, raft = j < nz;
        gente.push({ x: x + n.fx * lu - n.fz * lat, z: z + n.fz * lu + n.fx * lat, vx: -n.fz * Math.sign(lat) * (0.3 + Math.random() * 0.4) + (Math.random() - 0.5) * 0.4, vz: n.fx * Math.sign(lat) * (0.3 + Math.random() * 0.4) + (Math.random() - 0.5) * 0.4,
          da: n.affondataAl + Math.round(giu * 60), raft, fase: Math.random() * 6.28, gil: Math.random() < 0.4 });
      }
    }
    // la chiazza d'olio resta
    if (!V.olio && giu > 4) { V.olio = 1; if (olio.length < 24) olio.push({ x: x + n.fx * lungo * 0.1, z: z + n.fz * lungo * 0.1, da: n.affondataAl, r: lungo * (grande ? 0.9 : 0.7) }); }
  }
  // (13/12, W5b) nel trailer la prima portaerei giapponese è la versione da vicino, con gli aerei sul ponte e i danni
  const taglia = mat => sottoMare(mat);
  taglia.materiale = geo => matDi(geo);
  const eroe = creaPortaereiEroe(scena, q, riflessi, taglia, compila);
  let nelTrailer = false;
  let terra = null, ultima = partita;
  const d = new THREE.Object3D();

  // quale modello per ogni cosa a terra e in mare (il nome in FLOTTA, o null = quello fatto in codice)
  // aerei parcheggiati: a Midway un po' di tutto (anche di altre epoche: è un gioco), alla base nemica Zero e B5N
  // (6/12) i parcheggiati americani oggi sono tre: i nuovi di Davide (Meshy) davanti, se no non si vedono mai. Il P-38 al
  // secondo posto, il B-25 al terzo (prende il posto del B-26 di Sketchfab, non commerciale, che era nono e non si vedeva);
  // il Corsair vola comunque nella battaglia. Il P-47 (che veste il Wildcat, anche lui non commerciale) vola e basta
  const PARCHEGGIO_USA = ['sbd', 'p38', 'b25', 'f4u', 'p51', 't28', 'p47', 'sbd', 'f4u'];
  const nomeParcheggiato = (t, k) => americano(t.squadra) ? PARCHEGGIO_USA[k % PARCHEGGIO_USA.length] : t.tipo === 1 ? 'b5n' : 'zero';
  // (25/11) gli incrociatori americani: una corazzata in testa alla formazione, la Indianapolis in coda.
  // (6/12) portaerei e corazzata americane di Davide (Meshy). (10/12) La portaerei giapponese (portaereiGiap) e i
  // cacciatorpediniere giapponesi (fubuki) sono le navi del 1942 fatte con Meshy sul Mac di Davide; i cacciatorpediniere
  // americani restano i Fletcher
  // (51, 52) le navi si vestono secondo il lato del giocatore (la portaerei amica ha il suo ponte misurato: sim/mondo.js vestiPortaerei). Quelle americane: corazzata, Indianapolis, Chungmu; giapponesi: Trento, Fubuki, Aki
  const nomeNave = n => n.tipo === 0 ? (americano(n.squadra) ? 'portaerei' : 'portaereiGiap')
    : n.tipo === 1 && americano(n.squadra) ? (n.avanti > 0 ? 'corazzata' : 'indianapolis')
    : n.tipo === 2 && !americano(n.squadra) ? 'fubuki' : ['', 'trento', 'fletcher', 'aki'][n.tipo];
  const TORRETTA = ['flak', 'pantsir'], MEZZO = ['tiger', null];

  // raggruppa una lista per modello: un gruppo di istanze per modello, e per ogni elemento [gruppo, indice]
  function gruppi(lista, nome, riserva) {
    const per = new Map(), dove = [];
    lista.forEach((x, i) => {
      const voluto = nome(x, i), chiave = flotta[voluto] ? voluto : 'riserva:' + riserva(x);
      if (!per.has(chiave)) per.set(chiave, { n: 0, geo: flotta[chiave] || riserva(x, true), vero: !!flotta[chiave] });
      dove.push([chiave, per.get(chiave).n++]);
    });
    const im = new Map();
    for (const [chiave, g] of per) { im.set(chiave, istanze(scena, g.geo, g.n, g.vero ? matDi(g.geo) : matTerra)); im.get(chiave).userData.vero = g.vero; }
    return { im, dove: dove.map(([c, j]) => [im.get(c), j]) };
  }

  // gli aerei sul ponte di prua (coordinate della nave: X a dritta, Z verso poppa, a destra della pista angolata), da misurare a occhio
  const SUL_PONTE = [['tbf', 15, -36], ['sbd', 18, -60], ['f4u', 16, -82], ['tbf', 12, -106]];
  let vitaPonte = null, scortaNavi = [];
  // (52) il ponte giapponese è piano e stretto: gli aerei fermi stanno sul bordo sinistro, a poppa dell'isola, fuori dalla pista (X 2 ± 6)
  const SUL_PONTE_GIAP = [['zero', -12.5, 52], ['zero2', -12.5, 76], ['zero', -12.5, 100]];
  // (16/12) la scorta in formazione attorno alla portaerei: [tipo, X a dritta, Z verso poppa] nelle coordinate della portaerei, 'C' =
  // incrociatore, 'D' = cacciatorpediniere. Due incrociatori vicino ai fianchi, quattro cacciatorpediniere su un anello più largo; nessuno
  // sulla linea dell'avvicinamento (a poppa, X ≈ 0) né sulla rotta di decollo (a prua)
  const SCORTA = [['C', 950, -250], ['C', -1000, 350], ['D', 1700, 700], ['D', -1800, -500], ['D', 1000, -1500], ['D', -1000, 1300]];
  const VEL_SCORTA = { C: 17, D: 22 };
  // la guida di una nave di scorta: va verso il suo posto (nelle coordinate della portaerei) alla velocità del posto più una correzione,
  // con velocità massima propria; la prua segue la rotta, e il mare grosso la fa beccheggiare e rollare un poco
  const deScorta = new THREE.Object3D(); deScorta.rotation.order = 'YXZ';
  function muoviScorta(sc, tempo, mare) {
    const [sx, sz] = naveInMondo(sc.X, sc.Z);
    if (sc.t === undefined || Math.abs(tempo - sc.t) > 3 || Math.hypot(sc.x - sx, sc.z - sz) > 2500) {
      Object.assign(sc, { x: sx, z: sz, psi: PORTAEREI.psi, vx: -9 * Math.sin(PORTAEREI.psi), vz: -9 * Math.cos(PORTAEREI.psi), sx, sz, svx: 0, svz: 0, t: tempo });
    }
    const h = Math.min(0.1, Math.max(0, tempo - sc.t)); sc.t = tempo;
    if (h > 0.001) { sc.svx += ((sx - sc.sx) / h - sc.svx) * Math.min(1, h * 2); sc.svz += ((sz - sc.sz) / h - sc.svz) * Math.min(1, h * 2); sc.sx = sx; sc.sz = sz; }
    let dvx = sc.svx + 0.05 * (sx - sc.x), dvz = sc.svz + 0.05 * (sz - sc.z);
    const vm = VEL_SCORTA[sc.tp], mod = Math.hypot(dvx, dvz); if (mod > vm) { dvx *= vm / mod; dvz *= vm / mod; }
    sc.vx += (dvx - sc.vx) * Math.min(1, h * 0.6); sc.vz += (dvz - sc.vz) * Math.min(1, h * 0.6);
    sc.x += sc.vx * h; sc.z += sc.vz * h;
    const rotta = Math.hypot(sc.vx, sc.vz) > 2 ? Math.atan2(-sc.vx, -sc.vz) : PORTAEREI.psi;
    let dif = rotta - sc.psi; dif = Math.atan2(Math.sin(dif), Math.cos(dif));
    sc.psi += Math.max(-0.05 * h, Math.min(0.05 * h, dif));
    deScorta.position.set(sc.x, altezzaOnda(sc.x, sc.z), sc.z);
    deScorta.rotation.set(0.012 * mare * Math.sin(tempo / 6 + sc.k * 2), sc.psi, 0.02 * mare * Math.sin(tempo / 8.5 + sc.k)); deScorta.updateMatrix();
    sc.im.setMatrixAt(0, deScorta.matrix); sc.im.instanceMatrix.needsUpdate = true;
  }
  function creaPortaereiFerma() {
    vitaPonte = null;
    const nave = flotta[giap ? 'portaereiGiap' : 'portaerei'], tutte = [];
    if (!nave) return tutte;
    const P = PORTAEREI, base = new THREE.Matrix4().makeRotationY(P.psi).setPosition(P.x, 0, P.z);
    // (regole 38) la nave naviga: ogni istanza ricorda la sua matrice nelle coordinate della nave (`locali`) e a ogni fotogramma
    // si rimette dietro la nave (posaPonte, in `aggiorna`)
    const im = istanze(scena, nave, 1, sottoMare(matDi(nave)));
    im.castShadow = false; im.userData.locali = [new THREE.Matrix4()]; im.setMatrixAt(0, base); im.instanceMatrix.needsUpdate = true;
    tutte.push(im);
    // ogni aereo: l'istanza del suo modello (una per modello, tante copie quanti ne servono)
    const per = new Map();
    for (const [nm, X, Z] of giap ? SUL_PONTE_GIAP : SUL_PONTE) if (flotta[nm]) { if (!per.has(nm)) per.set(nm, []); per.get(nm).push([X, Z]); }
    const ob = new THREE.Object3D();
    for (const [nm, posti] of per) {
      const g = flotta[nm], a = istanze(scena, g, posti.length, matDi(g));
      a.userData.locali = [];
      posti.forEach(([X, Z], k) => {
        ob.position.set(X, P.quota + g.userData.basso - 1.2, Z); ob.rotation.set(0.04, 0, 0); ob.scale.setScalar(1); ob.updateMatrix();
        a.userData.locali.push(ob.matrix.clone());
        a.setMatrixAt(k, new THREE.Matrix4().multiplyMatrices(base, ob.matrix));
      });
      a.instanceMatrix.needsUpdate = true;
      tutte.push(a);
    }
    // (16/12) la scorta: un incrociatore e due cacciatorpediniere americani in formazione, rigidi con la portaerei (stanno tutti
    // dal lato interno della virata, lontano dalla terra). Solo grafica: non si colpiscono e non cambiano la simulazione
    scortaNavi = [];
    // (52) per chi gioca per il Giappone la scorta è giapponese: l'incrociatore Trento e due cacciatorpediniere Fubuki
    // (16/12) ognuna è una nave a sé: tiene il suo posto nella formazione con una piccola guida (vedi `muoviScorta`), così quando la
    // portaerei vira la formazione si piega e le navi più lontane restano indietro invece di scivolare di lato come rigide
    for (const [tp, X, Z] of SCORTA) {
      const nm = tp === 'C' ? (giap ? 'trento' : 'indianapolis') : (giap ? 'fubuki' : 'fletcher');
      if (!flotta[nm]) continue;
      const si = istanze(scena, flotta[nm], 1, sottoMare(matDi(flotta[nm])));
      si.castShadow = false; si.setMatrixAt(0, new THREE.Matrix4().multiplyMatrices(base, new THREE.Matrix4().makeTranslation(X, 0, Z))); si.instanceMatrix.needsUpdate = true;
      tutte.push(si); scortaNavi.push({ nm, tp, X, Z, im: si, br: [{}, {}, {}], k: scortaNavi.length });
    }
    // (regole 38) il personale di coperta e l'ascensore (grafica/vita-ponte.js)
    // (60) il personale di coperta e l'ascensore hanno la versione giapponese (uniformi cachi, ascensore a dritta, avanti)
    vitaPonte = creaVitaPonte(scena, flotta, istanze, matDi, giap);
    if (vitaPonte) tutte.push(...vitaPonte.tutte);
    return tutte;
  }

  function costruisciTerra(s) {
    ultima = s; giap = giapponese(s.aereo);
    if (terra) for (const im of terra.tutte) { ritaglio.lascia(im); scena.remove(im); im.dispose(); }
    const per = (lista, tipo) => lista.filter(x => x.tipo === tipo);
    const ka = [0, 0];
    const aerei = gruppi(s.aTerra, t => nomeParcheggiato(t, ka[americano(t.squadra) ? 1 : 0]++),
      (t, geo) => geo ? (americano(t.squadra) ? geoUsa : geoZero) : (americano(t.squadra) ? 'usa' : 'zero'));
    // navi (24/11): da vicino il modello vero, da lontano quello a scatole fatto in codice (sono 28: i modelli veri di
    // tutte insieme passerebbero i triangoli di un telefono). Le istanze si riempiono a ogni fotogramma (vedi aggiorna).
    const quanteVere = new Map(), quanteScatole = [0, 0, 0, 0];
    for (const n of s.navi) { const nm = nomeNave(n); if (flotta[nm]) quanteVere.set(nm, (quanteVere.get(nm) || 0) + 1); quanteScatole[n.tipo]++; }
    // (1/12) e da lontano la copia leggera del modello vero (`lod`), non più le scatole: quelle restano solo per le navi
    // il cui file non è (ancora) arrivato
    const navi = {
      vere: new Map([...quanteVere].map(([nm, c]) => [nm, istanze(scena, flotta[nm], c, sottoMare(matDi(flotta[nm])))])),
      // la copia da lontano ha il suo materiale: quello del modello porta i dettagli cotti per la forma vicina
      lontane: new Map([...quanteVere].filter(([nm]) => flotta[nm].userData.lod)
        .map(([nm, c]) => [nm, istanze(scena, flotta[nm].userData.lod, c, sottoMare(matDi(flotta[nm].userData.lod)))])),
      scatole: quanteScatole.map((c, tipo) => istanze(scena, geoNave[tipo], c, sottoMare(matTerra))),
    };
    terra = {
      aerei, navi,
      post: [0, 1].map(t => istanze(scena, geoPost[t], per(s.contraerea, t).length)),
      torr: [0, 1].map(t => istanze(scena, modello(TORRETTA[t], geoTorr[t]), per(s.contraerea, t).length, flotta[TORRETTA[t]] ? matDi(flotta[TORRETTA[t]]) : matTerra)),
      mezzi: [0, 1].map(t => istanze(scena, modello(MEZZO[t], geoMezzo[t]), per(s.mezzi, t).length, flotta[MEZZO[t]] ? matDi(flotta[MEZZO[t]]) : matTerra)),
      morti: new Set(),
      scuri: [new Set(), new Set()],   // (9/12) i posti dei mezzi anneriti, per tornare bianchi (vedi i mezzi in aggiorna)
    };
    // (regole 36) la portaerei americana ferma nella laguna (la base di sim/mondo.js: PORTAEREI), col modello di Davide e qualche aereo
    // parcheggiato sul ponte di prua; il giocatore ci atterra e ci decolla (cavi, palla e segnalatore: grafica/lso.js)
    terra.ferma = creaPortaereiFerma();
    terra.tutte = [...aerei.im.values(), ...navi.vere.values(), ...navi.lontane.values(), ...navi.scatole, ...terra.post, ...terra.torr, ...terra.mezzi, ...terra.ferma];
    if (q.ombre) for (const im of terra.tutte) im.castShadow = true;
    for (const im of terra.ferma) im.castShadow = false;   // la portaerei è lunga 250 m: l'ombra costa e non si vede
    // aerei parcheggiati: fermi, si posano una volta (i modelli veri con le ruote sul terreno e alle misure vere)
    s.aTerra.forEach((t, i) => {
      const [im, j] = aerei.dove[i];
      if (im.userData.vero) { d.position.set(t.x, t.y - 1.8 + im.geometry.userData.basso, t.z); d.rotation.set(0.08, 0, 0); d.scale.setScalar(1); }
      else { d.position.set(t.x, t.y - 0.5, t.z); d.rotation.set(0.16, 0, 0); d.scale.setScalar(t.tipo === 1 ? 1.2 : 1); }
      d.updateMatrix();
      im.setMatrixAt(j, d.matrix);
    });
    for (const im of aerei.im.values()) im.instanceMatrix.needsUpdate = true;
    // navi lunghe 250 m: l'ombra costa e non si vede
    for (const im of [...navi.vere.values(), ...navi.lontane.values(), ...navi.scatole]) { im.castShadow = false; im.count = 0; }
    // postazioni: ferme anche loro (si muove solo la torretta)
    const k = [0, 0];
    for (const g of s.contraerea) {
      d.position.set(g.x, g.y - 1.5, g.z); d.rotation.set(0, 0, 0); d.scale.setScalar(1); d.updateMatrix();
      terra.post[g.tipo].setMatrixAt(k[g.tipo]++, d.matrix);
    }
    for (const im of terra.post) im.instanceMatrix.needsUpdate = true;
    // (2/12) aerei parcheggiati, contraerea e mezzi: da piccoli sullo schermo la loro copia leggera (grafica/ritaglio.js).
    // Le navi no: scelgono da sole tra modello e copia leggera a ogni fotogramma (vedi aggiorna)
    const conLeggera = new Set([...[...aerei.im.values()].filter(im => im.userData.vero), ...terra.torr, ...terra.mezzi]);
    for (const im of terra.tutte) {
      const l = conLeggera.has(im) ? im.geometry.userData.lod : null;
      ritaglio.segui(im, l ? { geometria: l, materiale: matDi(l) } : null);
    }
  }
  costruisciTerra(partita);

  // quando arriva un modello vero (uno alla volta, vedi ogniModello in grafica/flotta.js): gli aerei in volo cambiano
  // forma subito, vicini (il modello) e lontani (la sua copia leggera); ciò che sta a terra e in mare si rifà al
  // prossimo fotogramma, una volta sola anche se ne arrivano tanti insieme (chi era già distrutto si annerisce di nuovo
  // da solo al fotogramma dopo, vedi `morti`)
  let rifareTerra = false;
  ogniModello((nome, g) => {
    flotta = { ...flotta, [nome]: g };
    if (nome === 'portaereiGiap' && trailerVoluto) eroe.scalda();
    const i = IDX[nome];
    if (i !== undefined) {
      // (5/12) in volo il carrello è chiuso: la copia senza ruote, gambe e portelli (grafica/carrelli.js), stesso
      // materiale del modello intero. `flotta` tiene il modello intero per gli aerei parcheggiati e i relitti
      // (9/12) e senza le pale ferme dell'elica: al loro posto il disco che gira (perVolo)
      zeriIm[i].geometry = perVolo(g, nome); zeriIm[i].material = matDi(g);
      if (g.userData.lod) { lontaniIm[i].geometry = perVolo(g.userData.lod, nome); lontaniIm[i].material = matDi(g.userData.lod); }
      misuraDisco(i);
      vivi.modello(nome, zeriIm[i].geometry, zeriIm[i].material);
    }
    rifareTerra = true;
  });

  // i segni sopra i bersagli: una sola chiamata di disegno (grafica/segni.js)
  const segni = creaSegni(scena);

  // traccianti nemici: arancio quelli degli Zero, giallo pallido quelli della contraerea, quasi bianchi gli americani.
  // (27/11) come quelli del giocatore (grafica/traccianti.js, stesso materiale): un fuso largo pochi pixel steso lungo
  // la traiettoria, non più una sbarra di 11 m tre volte più chiara del bianco che da lontano faceva un alone
  const MAXC = 420;
  const colpi = new THREE.InstancedMesh(geometriaTracciante(), materialeTracciante(lume), MAXC);
  colpi.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(MAXC * 3), 3);
  colpi.count = 0; colpi.frustumCulled = false; colpi.renderOrder = 4;
  scena.add(colpi);
  // (5/12) i colpi degli Zero erano arancioni (#ff8f4d): Davide li vuole gialli. Restano un po' più caldi dei suoi
  const COL_COLPO = [new THREE.Color('#ffd970'), new THREE.Color('#ffe796'), new THREE.Color('#fff1b8')];
  // larghezza sullo schermo (pixel), larghezza minima da vicino (m) e lunghezza piena della scia (m):
  // 0 Zero, 1 contraerea, 2 traccianti della battaglia
  const TRACCIANTE = [{ pixel: 2.5, minimo: 0.03, lungo: 35 }, { pixel: 2.5, minimo: 0.03, lungo: 45 }, { pixel: 2.5, minimo: 0.03, lungo: 45 }];
  // il passo in cui si è visto ogni colpo nemico la prima volta: la scia cresce dalla bocca fino alla lunghezza piena
  // (la simulazione non dice da quanto vola; tiene gli stessi oggetti finché il colpo vive, vedi sim/nemici.js)
  const nati = new WeakMap();
  const mC = new THREE.Matrix4();
  // traccianti della battaglia: non stanno nella simulazione (vedi sim/battaglia.js), si muovono qui
  const raffiche = [];
  // incendi a terra (bombe, relitti): fumano per un po'
  const incendi = [];

  const v = new THREE.Vector3(), w = new THREE.Vector3(), su = new THREE.Vector3(0, 1, 0), m = new THREE.Matrix4(), r = new THREE.Vector3(), u = new THREE.Vector3(), f = new THREE.Vector3();
  let ultimoFumo = 0, oraT = 0, pos = [0, 0, 0];

  // orienta un gruppo dal vettore avanti e dall'inclinazione (bancata × 1,25 = angolo, positiva = ala destra giù; ±π/1,25 rovesciato)
  function orienta(g, fx, fy, fz, bancata) {
    f.set(fx, fy, fz);
    r.crossVectors(f, su); if (r.lengthSq() < 1e-6) r.set(1, 0, 0); r.normalize();
    u.crossVectors(r, f);
    m.makeBasis(r, u, w.copy(f).negate());
    g.quaternion.setFromRotationMatrix(m);
    g.rotateZ(-bancata * 1.25);
  }

  // (16/12, Davide: «virate strette: la scia bianca dalle ali») la condensa alle estremità delle ali. Dalla simulazione si
  // legge solo dove guarda e dove sta l'aereo: da lì, ogni 0,1 s, quanto ha girato la rotta e a che velocità → i «g» di
  // virata (grafica, non entra nella simulazione). Sopra circa 3 g il filo bianco compare, più fitto più la virata è stretta
  const virata = new WeakMap(), tipAla = new THREE.Vector3();
  const fumoMio = {};   // chi lascia il fumo del giocatore danneggiato (un nastro dal motore)
  const fumoAla = [{}, {}];
  const fumoFuoco = {};   // il fumo nero del motore in fiamme   // e uno per ogni ala molto colpita (16/12)
  const geoAla = [];
  // (16/12) scie di condensa ad alta quota: i bombardieri sopra QUOTA_SCIA metri lasciano un nastro bianco lungo da ogni estremità d'ala
  const QUOTA_SCIA = 1150, alta = new WeakMap();
  function condensaAlta(a, v) {
    const g = dz.position, forza = Math.min(1, Math.max(0, (g.y - QUOTA_SCIA) / 350));
    let st = alta.get(a);
    if (forza < 0.03) { if (st && st.viva) { st.kl = {}; st.kr = {}; st.viva = false; } return; }
    if (!st) { st = { kl: {}, kr: {}, viva: true }; alta.set(a, st); }
    st.viva = true;
    let ala = geoAla[v];
    if (!ala) {
      const geo = zeriIm[v].geometry; if (!geo.boundingBox) geo.computeBoundingBox();
      const b = geo.boundingBox;
      ala = geoAla[v] = { x: Math.max(Math.abs(b.min.x), b.max.x) * 0.97, y: (b.min.y + b.max.y) / 2, z: (b.min.z + b.max.z) / 2 };
    }
    eff.condensaAlta(...tipAla.set(-ala.x, ala.y, ala.z).applyMatrix4(dz.matrix).toArray(), st.kl, forza);
    eff.condensaAlta(...tipAla.set(ala.x, ala.y, ala.z).applyMatrix4(dz.matrix).toArray(), st.kr, forza);
  }
  function condensaAli(a, v) {
    const g = dz.position;
    let st = virata.get(a);
    if (!st) { st = { t: oraT, fx: a.fx, fy: a.fy, fz: a.fz, x: g.x, y: g.y, z: g.z, g: 0, kl: {}, kr: {} }; virata.set(a, st); }
    const dt2 = oraT - st.t;
    if (dt2 >= 0.1 || dt2 < 0) {
      const dist = Math.hypot(g.x - st.x, g.y - st.y, g.z - st.z);
      if (dt2 > 0 && dist < 120) {
        const ang = Math.acos(Math.max(-1, Math.min(1, a.fx * st.fx + a.fy * st.fy + a.fz * st.fz)));
        st.g += ((dist / dt2) * (ang / dt2) / 9.81 - st.g) * 0.4;
      } else st.g = 0;
      st.t = oraT; st.fx = a.fx; st.fy = a.fy; st.fz = a.fz; st.x = g.x; st.y = g.y; st.z = g.z;
    }
    const forza = Math.min(1, Math.max(0, (st.g - 5) / 3));
    if (forza < 0.03) { if (st.vivaCondensa) { st.kl = {}; st.kr = {}; st.vivaCondensa = false; } return; }
    st.vivaCondensa = true;
    let ala = geoAla[v];
    if (!ala) {
      const geo = zeriIm[v].geometry; if (!geo.boundingBox) geo.computeBoundingBox();
      const b = geo.boundingBox;
      ala = geoAla[v] = { x: Math.max(Math.abs(b.min.x), b.max.x) * 0.97, y: (b.min.y + b.max.y) / 2, z: (b.min.z + b.max.z) / 2 };
    }
    eff.condensa(...tipAla.set(-ala.x, ala.y, ala.z).applyMatrix4(dz.matrix).toArray(), st.kl, forza);
    eff.condensa(...tipAla.set(ala.x, ala.y, ala.z).applyMatrix4(dz.matrix).toArray(), st.kr, forza);
  }

  // vista: { camera, pos (della camera), perPixel, p e F dell'aereo, sole } costruita da scena.disegna a ogni
  // fotogramma (serve ai segni sopra i bersagli, ai traccianti e al ritaglio delle copie)
  let traffico = null;
  const debugT = typeof location !== 'undefined' && location.search.includes('debug');
  function aggiorna(s, a, dt, tempo, vista) {
    PELO_ACQUA.constant = 0.5 + 1.9 * ONDA.tempesta;
    // prima di scrivere: le copie tornano intere come le ha lasciate il fotogramma prima (vedi grafica/ritaglio.js)
    ritaglio.rimetti();
    if (rifareTerra) { rifareTerra = false; costruisciTerra(ultima); }
    const a2 = a;
    // (9/12) con la cinepresa del trailer (vista.rif) le distanze si misurano dalla camera, non dal proprio aereo
    oraT = tempo; pos = vista && vista.rif ? vista.rif : s.pos;
    // ---- aerei in volo: gli Zero del giocatore e la battaglia ----
    const nz = VOLO.map(() => 0), nf = VOLO.map(() => 0);
    // (2/12) fino a dove un aereo in volo è il modello: finché sullo schermo è largo almeno PX_LEGGERA pixel (grafica/
    // ritaglio.js), al massimo i 900 m di prima. Un caccia sul telefono passa alla copia leggera verso i 150 m, un G3M
    // verso i 300; prima restavano modello fino a 900 m, larghi 5 pixel
    const vicino2 = zeriIm.map(im => {
      const g = im.geometry; if (!g.boundingSphere) g.computeBoundingSphere();
      const v = vista ? distanzaLeggera(g.boundingSphere.radius, vista.perPixel) : VICINO;
      return v * v;
    });
    let ne = 0, spesa = 0;
    const triZ = zeriIm.map(im => (im.geometry.index ? im.geometry.index.count : im.geometry.attributes.position.count) / 3);
    const fumaZ = tempo - ultimoFumo > 0.045;
    nFori = 0;
    const vola = (a, v, grande) => {
      const x = a.ox + (a.x - a.ox) * a2, y = a.oy + (a.y - a.oy) * a2, z = a.oz + (a.z - a.oz) * a2;
      const dx = x - pos[0], dy = y - pos[1], dz2 = z - pos[2];
      const vero = dx * dx + dy * dy + dz2 * dz2 < vicino2[v] && nz[v] < MAXZ && spesa + triZ[v] <= TETTO_AEREI;
      if (vero) spesa += triZ[v];
      if (!vero && nf[v] >= MAXF) return;
      dz.position.set(x, y, z);
      orienta(dz, a.fx, a.fy, a.fz, a.bancata);   // (2/12) la bancata è quella vera di sim/nemici.js gira: anche rovesciati
      dz.updateMatrix();
      const tinta = a.asso && s.mis && s.mis.def.asso ? tintaAsso(s.mis.def.asso.tinta) : (a.abilita !== undefined && TINTA_ABIL[a.abilita]) || COL_TINTA[a.squadra || 0];     // chi cade resta del suo colore: brucia, non diventa nero
      if (!vivi.disegna(a, dz.matrix, tinta, dt, s)) {
        const im = vero ? zeriIm[v] : lontaniIm[v], k = vero ? nz[v]++ : nf[v]++;
        im.setMatrixAt(k, dz.matrix);
        im.setColorAt(k, tinta);
      }
      if (ne < MAXEL && !SENZA_DISCO.has(VOLO[v]) && (vero || dx * dx + dy * dy + dz2 * dz2 < LONTANO_ELICA * LONTANO_ELICA)) {
        const d = DISCHI[v];
        elicheIm.setMatrixAt(ne, mElica.multiplyMatrices(dz.matrix, mSposta.makeScale(d.r, d.r, d.r).setPosition(d.x, d.y, d.z)));
        elicheIm.instanceColor.setXYZ(ne++, ((a.id || 0) * 0.618 + v * 0.37) % 1, d.pale / 8, d.rossa);
      }
      const dn = a.vivo ? dannoDi(a) : 0;
      if (vero && dn > 0.08) {   // i fori: da 1 a 8 per aereo, sempre gli stessi punti (a.id decide da dove si parte)
        const l = foriDi(v), n = Math.min(l.length, FORI_PER_AEREO, Math.ceil(dn * (FORI_PER_AEREO + 1)));
        for (let k = 0; k < n && nFori < MAXFORI; k++) {
          const h = l[(k + (a.id || 0) * 3) % l.length];
          qForo.setFromUnitVectors(Z_ASSE, h.n);
          sForo.setScalar(h.r);
          mForo.compose(pForo.copy(h.p), qForo, sForo).premultiply(dz.matrix);
          foriIm.setMatrixAt(nFori++, mForo);
        }
      }
      if (a.vivo && (vero || dx * dx + dy * dy + dz2 * dz2 < 1500 * 1500)) condensaAli(a, v);
      if (grande > 1 && a.vivo && dz.position.y > QUOTA_SCIA && dx * dx + dy * dy + dz2 * dz2 < 6000 * 6000) condensaAlta(a, v);
      if (!fumaZ) return;
      const g = dz.position;
      // chi cade: fiamme e fumo nero dietro; danneggiato: fumo che cresce con la vita persa (da grigio chiaro e sottile a nero e fitto)
      // (5/12) `a` tiene il segno di dove era l'ultima volta: la scia nasce lungo il tratto fatto, continua
      if (!a.vivo) eff.scia(g.x - a.fx * 3, g.y - a.fy * 3, g.z - a.fz * 3, grande, a);
      else if (dn > 0.3) eff.fumata(g.x - a.fx * 3, g.y - a.fy * 3, g.z - a.fz * 3, a, 0.7 + 0.9 * dn, dn);     // (5/12) un filo grigio continuo, non perline
    };
    // (6/12, Davide: «alcuni aerei sono ancora scandalosi fatti a cubetti») i posti per il modello vero andavano ai primi
    // della lista, non ai più vicini: con tanti aerei dello stesso tipo uno a 80 m poteva restare la copia leggera (un
    // migliaio di triangoli, fatta per i 28 pixel) mentre uno a 600 m prendeva il modello. Ora gli aerei si mettono in fila
    // dal più vicino e il tetto di triangoli (TETTO_AEREI) si spende su chi si vede grande
    let nCoda = 0;
    const inCoda = (a, v, grande) => {
      const e = coda[nCoda] || (coda[nCoda] = {});
      const x = a.ox + (a.x - a.ox) * a2 - pos[0], y = a.oy + (a.y - a.oy) * a2 - pos[1], z = a.oz + (a.z - a.oz) * a2 - pos[2];
      e.a = a; e.v = v; e.grande = grande; e.d2 = x * x + y * y + z * z;
      nCoda++;
    };
    giap = giapponese(s.aereo);
    for (const z of s.zeri) inCoda(z, indiceVolo(z), 1);
    // (regole 65) il traffico attorno alla portaerei amica: circuito d'attesa, avvicinamento e partenza dalla catapulta (solo grafica)
    if (!s.scuola && !s.lezione && s.terreno.piste.some(q => q.ponte) && !vista?.senzaTraffico) {
      if (!traffico || traffico.giap !== giap) traffico = creaTraffico({ giap });
      const vT = IDX[giap ? 'zero' : 'f4u'];
      if (vT !== undefined) { const tt = traffico.aggiorna(s, tempo, vT); for (const t of tt) inCoda(t, t.v, 1); if (debugT) window.__traffico = tt.map(t => [t.id, Math.round(t.x), Math.round(t.y), Math.round(t.z)]); }   // (?debug) le posizioni, per le foto di strumenti/prova-portaerei-browser.mjs
    }
    if (s.stormo) for (const b of s.stormo) {
      inCoda(b, indiceVolo(b), b.ruolo ? 1.3 : 1);
    }
    const fila = coda.slice(0, nCoda).sort((p, q) => p.d2 - q.d2);
    vivi.scegli(fila, VOLO, vista ? vista.perPixel : 0.0016, !!(vista && vista.rif), dt);
    for (const e of fila) vola(e.a, e.v, e.grande);
    zeriIm.forEach((im, v) => { im.count = nz[v]; im.visible = nz[v] > 0; im.instanceMatrix.needsUpdate = true; if (im.instanceColor) im.instanceColor.needsUpdate = true; });
    lontaniIm.forEach((im, v) => { im.count = nf[v]; im.visible = nf[v] > 0; im.instanceMatrix.needsUpdate = true; if (im.instanceColor) im.instanceColor.needsUpdate = true; });
    foriIm.count = nFori; foriIm.visible = nFori > 0; foriIm.instanceMatrix.needsUpdate = true;
    elicheIm.count = ne; elicheIm.visible = ne > 0; elicheIm.instanceMatrix.needsUpdate = true; elicheIm.instanceColor.needsUpdate = true;
    matElica.uniforms.uTempo.value = tempo % 1000;

    // ---- aerei a terra: bruciati quando distrutti, con una colonna di fumo nero ----
    const fumaOra = tempo - ultimoFumo > 0.05;
    s.aTerra.forEach((t, i) => {
      if (!t.vivo && !terra.morti.has(t)) {
        terra.morti.add(t);
        const [im, j] = terra.aerei.dove[i];
        im.setColorAt(j, SCURO);
        if (im.userData.vero) { d.position.set(t.x, t.y - 2.2 + im.geometry.userData.basso, t.z); d.rotation.set(0.05, 0, 0.12); d.scale.setScalar(0.92); }
        else { d.position.set(t.x, t.y - 0.9, t.z); d.rotation.set(0.1, 0, 0.12); d.scale.setScalar((t.tipo === 1 ? 1.2 : 1) * 0.92); }
        d.updateMatrix();
        im.setMatrixAt(j, d.matrix);
        im.instanceMatrix.needsUpdate = true; im.instanceColor.needsUpdate = true;
      }
      if (!t.vivo) distruggi(eff, t, tempo, t.tipo === 1 ? 1.5 : 1.1, fumaOra);
      if (!t.vivo && fumaOra && Math.random() < 0.3) eff.rogo(t.x, t.y - 1, t.z, 0.8);
    });

    // ---- contraerea: la torretta punta dove mira la simulazione; distrutta, si piega e annerisce ----
    const kk = [0, 0];
    for (const g of s.contraerea) {
      const i = kk[g.tipo]++;
      const vera = !!flotta[TORRETTA[g.tipo]];
      // il modello vero (cannone quadruplo o semovente) si gira tutto verso il bersaglio ma non si inclina
      d.position.set(g.x, vera ? g.y - 1.5 : g.y + 0.2, g.z); d.scale.setScalar(1);
      if (g.vivo) {
        d.lookAt(v.set(d.position.x + g.mx, d.position.y + (vera ? 0 : g.my), d.position.z + g.mz));
        const liv = ferito(eff, g, tempo, fumaOra);
        if (liv !== (g.livAnn || 0)) {
          g.livAnn = liv; nero.copy(BIANCO).lerp(SCURO, liv / 5);
          terra.torr[g.tipo].setColorAt(i, nero); terra.post[g.tipo].setColorAt(i, nero);
          terra.torr[g.tipo].instanceColor.needsUpdate = true; terra.post[g.tipo].instanceColor.needsUpdate = true;
        }
      } else {
        d.rotation.set(vera ? 0.15 : 0.5, 0, 0);
        if (!terra.morti.has(g)) { terra.morti.add(g); terra.torr[g.tipo].setColorAt(i, SCURO); terra.post[g.tipo].setColorAt(i, SCURO); terra.torr[g.tipo].instanceColor.needsUpdate = true; terra.post[g.tipo].instanceColor.needsUpdate = true; }
        distruggi(eff, g, tempo, 1.0, fumaOra);
        if (fumaOra && Math.random() < 0.15) sbuffo(g.x, g.y + 1, g.z, '#5a5652', '#8f8f8b', 1.5, 6, 3.5, 6);
      }
      d.updateMatrix();
      terra.torr[g.tipo].setMatrixAt(i, d.matrix);
    }
    for (const im of terra.torr) im.instanceMatrix.needsUpdate = true;

    // ---- camion e jeep: si muovono lungo le strade (interpolati tra due passi) ----
    const km = [0, 0];
    for (const m of s.mezzi) {
      const i = km[m.tipo]++;
      // (9/12) il trailer brucia le copie dei mezzi (apertura/regia.js): finito il trailer lo stesso posto torna a un
      // mezzo vivo, che deve tornare bianco (intatto)
      if (m.vivo && terra.scuri[m.tipo].has(i)) { terra.scuri[m.tipo].delete(i); terra.mezzi[m.tipo].setColorAt(i, BIANCO); terra.mezzi[m.tipo].instanceColor.needsUpdate = true; }
      d.position.set(m.ox + (m.x - m.ox) * a, m.oy + (m.y - m.oy) * a - 1.2, m.oz + (m.z - m.oz) * a);
      d.scale.setScalar(1);
      if (m.vivo) {
        d.lookAt(v.set(d.position.x + m.fx, d.position.y, d.position.z + m.fz));
        const liv = ferito(eff, m, tempo, fumaOra, 2);
        if (liv !== (m.livAnn || 0)) {
          m.livAnn = liv; terra.mezzi[m.tipo].setColorAt(i, nero.copy(BIANCO).lerp(SCURO, liv / 5)); terra.mezzi[m.tipo].instanceColor.needsUpdate = true;
        }
      } else {
        if (!terra.morti.has(m) || !terra.scuri[m.tipo].has(i)) { terra.morti.add(m); terra.scuri[m.tipo].add(i); terra.mezzi[m.tipo].setColorAt(i, SCURO); terra.mezzi[m.tipo].instanceColor.needsUpdate = true; }
        d.lookAt(v.set(d.position.x + m.fx, d.position.y, d.position.z + m.fz)); d.rotateZ(0.25);
        distruggi(eff, m, tempo, 1.2, fumaOra);
        if (fumaOra && Math.random() < 0.3) eff.rogo(m.x, m.y - 0.5, m.z, 0.6);
      }
      d.updateMatrix();
      terra.mezzi[m.tipo].setMatrixAt(i, d.matrix);
      // i mezzi in corsa sollevano polvere
      if (m.vivo && fumaOra && m.vel > 12 && Math.random() < 0.5) sbuffo(m.x - m.fx * 3, m.y - 0.5, m.z - m.fz * 3, '#b8a986', '#d8cdb2', 1.2, 4, 1.8, 0.8, 0.5);
    }
    for (const im of terra.mezzi) im.instanceMatrix.needsUpdate = true;

    // ---- navi: avanzano lungo la rotta (interpolate tra due passi) e lasciano la scia ----
    let nscie = 0, nschiume = 0, nolio = 0, nfori = 0, nbragia = 0;   // (nscie: solo la portaerei ferma, vedi sotto)
    const usate = new Map(), usateL = new Map(), usateS = [0, 0, 0, 0];
    s.navi.forEach((n, k) => {
      const T = TIPI_NAVE[n.tipo];
      if (n.fumo && n.vivo) eff.nastro(n.chiCortina || (n.chiCortina = {}), n.x - n.fx * 55, 4, n.z - n.fz * 55, 'cortina', 1, 1);   // (91) la cortina dei cacciatorpediniere
      const x = n.ox + (n.x - n.ox) * a, z = n.oz + (n.z - n.oz) * a;
      // affondata (Davide 24/11): resta dov'è, DRITTA, diventa nera come bruciata, intorno ribolle tanta schiuma e scende
      // piano piano sotto la superficie in 75 s; poi sparisce. Non la si colpisce più (la simulazione la salta: n.vivo = 0)
      const giu = n.vivo ? 0 : (s.passo - n.affondataAl) / 60;
      if (giu > AFFONDA + 3) return;
      // vicina: il modello vero (se è arrivato); lontana: la sua copia leggera, o quello a scatole se il file non c'è
      const dxn = x - pos[0], dzn = z - pos[2], nm = nomeNave(n), vera = terra.navi.vere.get(nm), lontana = terra.navi.lontane.get(nm), lim = VICINO_NAVE[n.tipo];
      let im, i;
      const daVicino = nelTrailer && nm === 'portaereiGiap' && eroe.pronta() && k === s.navi.findIndex(x => nomeNave(x) === nm);
      if (daVicino) im = null;
      else if (vera && dxn * dxn + dzn * dzn < lim * lim) { i = usate.get(nm) || 0; usate.set(nm, i + 1); im = vera; }
      else if (lontana) { i = usateL.get(nm) || 0; usateL.set(nm, i + 1); im = lontana; }
      else { im = terra.navi.scatole[n.tipo]; i = usateS[n.tipo]++; }
      // affondata: il colore va verso il nero nei primi 8 s (l'istanza è tinta: il modello resta lo stesso).
      // (27/11) la tinta di squadra solo sulle navi a scatole: quelle vere hanno già la loro livrea (bianco = com'è)
      const base = im === vera || im === lontana ? BIANCO : (TINTA_NAVE[n.squadra] || BIANCO);
      if (im) im.setColorAt(i, n.vivo ? base : nero.copy(base).lerp(NERO, Math.min(1, giu / 8)));
      if (!n.vivo) {
        // (16/12) la regia dell'affondamento: scoppio del deposito, incendi a bordo, gorgo di poppa (solo grafica)
        affondamento(n, k, T, x, z, giu, fumaOra);
        // schiuma lungo tutto lo scafo, tanta all'inizio e meno mentre va giù
        if (fumaOra) {
          const forza = n.tipo === 0 ? 1.4 : 1, quante = giu < AFFONDA ? (giu < 20 ? 4 : 2) : 0;
          for (let j = 0; j < quante; j++) {
            const lungo = (Math.random() - 0.5) * T.lungo * 0.95, lato = (Math.random() - 0.5) * (n.tipo === 0 ? 40 : 22);
            eff.schiuma(x + n.fx * lungo - n.fz * lato, z + n.fz * lungo + n.fx * lato, forza);
          }
        }
      }
      if (!daVicino && (n.danni || !n.vivo) && fumaOra && Math.random() < (n.vivo ? Math.min(0.9, 0.15 + n.danni * 0.03) : Math.max(0, 0.7 - giu / 60))) {
        const lungo = (Math.random() - 0.5) * T.lungo * 0.7;
        eff.rogo(x + n.fx * lungo, Math.max(2, (n.tipo === 0 ? 14 : 8) - giu * 0.4), z + n.fz * lungo, n.vivo ? Math.min(1.6, 0.6 + n.danni * 0.03) : 1.6, true);
      }
      // scende a velocità quasi costante (un filo più lenta all'inizio), fino a 70 m: le navi più alte spariscono tutte
      const t = Math.min(1, giu / AFFONDA);
      const yg = -70 * t * (0.35 + 0.65 * t);
      // (2/12) la nave galleggia: sale e scende di qualche decina di centimetri, rolla e beccheggia piano, ognuna col suo
      // ritmo; le piccole si muovono di più. Solo grafica (la simulazione non lo sa); affondando il moto si spegne
      const onda = (n.vivo ? 1 : Math.max(0, 1 - giu / 10)) * Math.min(1, 115 / T.lungo), fase = k * 2.399;
      d.position.set(x, yg + 0.3 * onda * Math.sin(tempo * 0.88 + fase) + altezzaOnda(x, z) * (n.vivo ? 1 : Math.max(0, 1 - giu / 10)), z); d.scale.setScalar(1);   // (16/12) sale e scende con l'onda vera del mare
      // il punto guardato sta alla STESSA quota della nave: se no, mentre scende, lo scafo si alzerebbe di prua
      d.lookAt(v.set(x - n.fx, d.position.y, z - n.fz));   // lookAt punta +z: guardando dietro, la prua (−z) va avanti
      d.rotateZ(0.011 * onda * Math.sin(tempo * 0.74 + fase * 1.7));   // rollio (circa 8 s), poco più di mezzo grado
      d.rotateX(0.004 * onda * Math.sin(tempo * 1.0 + fase * 0.6));    // beccheggio
      // (16/12) sbandamento: si piega sul fianco sempre più in fretta e una delle due estremità si alza (prua o poppa,
      // a seconda della nave) mentre scende
      if (!n.vivo) { const [rol, bec] = inclina(k, giu, puntoColpi(n)); d.rotateZ(rol); d.rotateX(bec); }
      else if (n.danni > 2) {   // (16/12) la nave danneggiata si piega piano da un lato (fino a ~8°) e appoppa un poco
        const dm = 1 - Math.max(0, (n.salute + n.scudo) / ((n.saluteMax + n.scudoMax) || 1));
        d.rotateZ((k % 2 ? 1 : -1) * 0.14 * smussa((dm - 0.2) / 0.8)); d.rotateX(0.03 * smussa((dm - 0.3) / 0.7));
      }
      if (n.vivo && n.silurata) d.rotateZ(sbandata(oraT - n.silurata.t, n.silurata.lato));
      d.updateMatrix();
      if (im) im.setMatrixAt(i, d.matrix); else eroe.disegna(d.matrix, dt, eff, fumaOra);
      if (!n.vivo && n.tipo === 0 && im) aereiScivolano(n, k, T, LARGO_NAVE[0] / 2, giu, vera && vera.geometry ? (trovaPonte(nm, new THREE.Mesh(vera.geometry, matRaggio), T) ?? PONTE[0]) : PONTE[0]);
      // (16/12) danni progressivi: un foro annerito per ogni colpo (a turno sul fianco e sul ponte) e, dal secondo colpo, incendi
      // fissi sul ponte con un nastro di fumo continuo ciascuno; più si è danneggiata, più fuma e scura
      if (n.danni !== n._dv) { n._dv = n.danni; n._tD = tempo; }   // quando è arrivato l'ultimo colpo (per la brace)
      if (n.vivo && n.danni > 0 && im && dxn * dxn + dzn * dzn < 2500 * 2500) {
        const dm = 1 - Math.max(0, (n.salute + n.scudo) / ((n.saluteMax + n.scudoMax) || 1)), W = LARGO_NAVE[n.tipo] / 2;
        for (let j = 0; j < Math.min(10, n.danni) && nfori < MAXFN; j++) {
          const P = vera && vera.geometry ? postoForo(nm, vera.geometry, k, j, T, W) : null;
          if (!P) continue;
          const r = 1.6 + caso01(k, j + 9) * 2.2 + n.danni * 0.07;
          qLoc.setFromUnitVectors(zLoc, P.n);   // il disco giace sulla lamiera (la sua faccia guarda la normale)
          mLoc.position.copy(P.p); mLoc.quaternion.copy(qLoc); mLoc.rotateZ(caso01(k + 17, j) * 6.28);
          mLoc.scale.set(r * (0.8 + caso01(k, j + 21) * 0.6), r, r); mLoc.updateMatrix();
          foriNave.setMatrixAt(nfori++, mFor.multiplyMatrices(d.matrix, mLoc.matrix));
          // brace: solo i due colpi più recenti, finché hanno meno di 30 s; pulsa e si spegne piano
          if (j >= n.danni - 2 && nbragia < 40 && tempo - n._tD < 30) {
            const spegni = 1 - (tempo - n._tD) / 30, pulsa = 0.75 + 0.25 * Math.sin(tempo * 7 + j * 2 + k);
            mLoc.position.addScaledVector(P.n, 0.08); mLoc.scale.setScalar(r * 0.6 * spegni * pulsa + 0.2);
            mLoc.updateMatrix(); bragia.setMatrixAt(nbragia++, mFor.multiplyMatrices(d.matrix, mLoc.matrix));
          }
        }
        if (n.tipo === 0) portaereiColpita(n, k, T, W, dm, dt, tempo, fumaOra, vera ? (trovaPonte(nm, new THREE.Mesh(vera.geometry, matRaggio), T) ?? PONTE[0]) : PONTE[0]);
        const nf = Math.min(3, Math.ceil(n.danni / 3));
        if (!n.fuochiD) n.fuochiD = [{}, {}, {}];
        if (n.danni >= 2 && fumaOra) for (let j = 0; j < nf; j++) {
          v.set((caso01(k + 11, j) - 0.5) * W, PONTE[n.tipo] + 1, (caso01(k + 13, j) - 0.5) * 0.6 * T.lungo).applyMatrix4(d.matrix);
          eff.fumata(v.x, v.y + 3, v.z, n.fuochiD[j], 0.8 + 0.5 * dm * 2, dm > 0.55 ? 1 : 0.3);
          if (Math.random() < 0.35) eff.rogo(v.x, v.y, v.z, 0.7 + dm, true);
        }
      }
      // la schiuma resta sull'acqua (non dondola): centrata sulla linea di galleggiamento del modello
      if (nschiume < MAXN && n.vivo) {
        const ls = vera ? flotta[nm].userData.scafo : null;
        const lungo = ls ? ls.poppa - ls.prua : T.lungo * 0.97, largo = ls ? ls.largo : LARGO_NAVE[n.tipo], c = ls ? (ls.prua + ls.poppa) / 2 : 0;
        d.position.set(x - n.fx * c, 0.12, z - n.fz * c);
        d.rotation.set(0, Math.atan2(-n.fx, -n.fz), 0);   // come lookAt qui sopra: +z locale verso la poppa
        d.scale.set(largo, 1, lungo); d.updateMatrix();
        schiume.setMatrixAt(nschiume, d.matrix);
        // l'onda di prua parte dalla punta (−z locale = avanti) e si scala con la larghezza, uguale nei due versi
        const prua = ls ? ls.prua : -lungo / 2;
        d.position.set(x - n.fx * prua, 0.15, z - n.fz * prua);
        d.scale.setScalar(largo); d.updateMatrix();
        onde.setMatrixAt(nschiume++, d.matrix);
        // gli spruzzi alzati dalla prua, solo sulle navi vicine (da lontano non si vedono e costano particelle)
        if (fumaOra && dxn * dxn + dzn * dzn < 1000 * 1000 && Math.random() < 0.6) {
          eff.prua(x - n.fx * prua, z - n.fz * prua, n.fx, n.fz, Math.min(2.2, Math.max(0.8, largo / 12)));
        }
      }
      // (43, Davide: scia di prua e di poppa «a nastro continuo») un nastro piatto dalla poppa e due fili dagli spigoli
      // della prua: seguono la rotta vera, quindi nelle manovre evasive la scia si piega a S. Solo le navi vicine
      if (n.vivo && dxn * dxn + dzn * dzn < 3600 * 3600) {
        const largo = n.tipo === 0 ? 2.4 : n.tipo === 2 ? 1.1 : 1.7, mezza = (n.tipo === 0 ? 17 : n.tipo === 2 ? 6.5 : 10);
        eff.nastro(n, x - n.fx * T.lungo * 0.48, 0.35, z - n.fz * T.lungo * 0.48, 'scieNave', 1, largo);
        if (dxn * dxn + dzn * dzn < 2000 * 2000) {
          const br = bracciNave.get(n) || (() => { const o = [{}, {}]; bracciNave.set(n, o); return o; })();
          const px = x + n.fx * T.lungo * 0.42, pz = z + n.fz * T.lungo * 0.42;
          for (let j = 0; j < 2; j++) { const lato = j ? 1 : -1; eff.nastro(br[j], px - n.fz * mezza * lato, 0.4, pz + n.fx * mezza * lato, 'scieProra', 1, largo * 0.8); }
        }
      }
    });
    // (regole 38) la portaerei in moto: la nave e gli aerei sul ponte seguono la sua posa; la scia lunga dietro di lei
    if (terra.ferma.length) {
      posaNave(posaBase);
      // (16/12) gli aerei fermi sul ponte (5-9k triangoli l'uno) oltre 3 km dalla portaerei non si disegnano (telefono, triangoli)
      const vicina = !s || !s.pos || (s.pos[0] - posaBase.elements[12]) ** 2 + (s.pos[2] - posaBase.elements[14]) ** 2 < 3000 * 3000;
      for (const im of terra.ferma) {
        im.visible = vicina;
        const L = im.userData.locali; if (!L || !vicina) continue;
        for (let k = 0; k < L.length; k++) im.setMatrixAt(k, posaMat.multiplyMatrices(posaBase, L[k]));
        im.instanceMatrix.needsUpdate = true;
      }
      if (vitaPonte) vitaPonte.aggiorna(s, tempo);
      // (regole 65) la prua della portaerei che fende il mare: due fili a nastro dagli spigoli della prua e gli spruzzi alzati a particelle, più forti col
      // mare grosso (s.rotta.mare, lo stesso che la fa beccheggiare); quando la prua scende e picchia sull'onda lo spruzzo è un getto doppio
      {
        const dxn = PORTAEREI.x - pos[0], dzn = PORTAEREI.z - pos[2], d2n = dxn * dxn + dzn * dzn;
        if (d2n < 3000 * 3000) {
          const ls = (flotta[giap ? 'portaereiGiap' : 'portaerei'] || {}).userData?.scafo, pr = ls ? ls.prua : -124;
          const fx = -Math.sin(PORTAEREI.psi), fz = -Math.cos(PORTAEREI.psi), mare = s.rotta ? s.rotta.mare : 0.3;
          const [bx, bz] = naveInMondo(0, pr), mezza = 11;
          for (let j = 0; j < 2; j++) { const lato = j ? 1 : -1; eff.nastro(bracciPorta[j], bx - fz * mezza * lato - fx * 18, 0.45, bz + fx * mezza * lato - fz * 18, 'scieProra', 0.55 + 0.45 * mare, 1.5 + 1.4 * mare); }
          if (fumaOra && d2n < 1500 * 1500) {
            const picchia = PORTAEREI.beccheggio < 0 && PORTAEREI.vBecc < 0 && mare > 0.3;
            const q = 0.45 + 0.5 * mare + (picchia ? 0.4 : 0);
            if (Math.random() < q) eff.prua(bx, bz, fx, fz, 1.1 + 1.6 * mare + (picchia ? 0.9 : 0));
            if (picchia && Math.random() < 0.7) eff.prua(bx + fz * 8, bz - fx * 8, fx, fz, 1.6 + mare);
          }
        }
      }
      // (16/12) la scia di poppa più ricca (un nastro largo al centro e due agli spigoli di poppa, che si allargano e svaniscono) e le onde
      // lungo le fiancate (due fili che nascono dalle spalle della prua e scorrono lungo lo scafo); più forti col mare grosso
      {
        const dxn = PORTAEREI.x - pos[0], dzn = PORTAEREI.z - pos[2], d2n = dxn * dxn + dzn * dzn;
        if (d2n < 6000 * 6000) {
          const ls = (flotta[giap ? 'portaereiGiap' : 'portaerei'] || {}).userData?.scafo, poppa = ls ? ls.poppa : 124, pr = ls ? ls.prua : -124, semi = (ls ? ls.largo : 34) / 2, mare = s.rotta ? s.rotta.mare : 0.3;
          let [wx, wz] = naveInMondo(0, poppa * 0.9);
          eff.nastro(corpoPorta[0], wx, 0.4, wz, 'scieNave', 1, 3.4 + 1.6 * mare);
          for (let j = 0; j < 2; j++) {
            const lato = j ? 1 : -1;
            [wx, wz] = naveInMondo(lato * semi * 0.75, poppa * 0.86); eff.nastro(corpoPorta[1 + j], wx, 0.42, wz, 'scieNave', 0.9, 1.5 + 0.9 * mare);
            if (d2n < 3000 * 3000) { [wx, wz] = naveInMondo(lato * semi * 0.97, pr * 0.5); eff.nastro(corpoPorta[3 + j], wx, 0.45, wz, 'scieProra', 0.55 + 0.4 * mare, 1.1 + 0.9 * mare); }
          }
        }
      }
      if (nscie < MAXN) {
        const ls = (flotta[giap ? 'portaereiGiap' : 'portaerei'] || {}).userData?.scafo, poppa = ls ? ls.poppa : 124, fx = -Math.sin(PORTAEREI.psi), fz = -Math.cos(PORTAEREI.psi);
        d.rotation.set(0, PORTAEREI.psi, 0);
        d.position.set(PORTAEREI.x - fx * (poppa * 0.8), 0.4, PORTAEREI.z - fz * (poppa * 0.8));
        d.scale.set(34, 1, 380); d.updateMatrix();
        scie.setMatrixAt(nscie++, d.matrix);
      }
    }
    // (16/12) la scorta: ogni nave segue il suo posto in formazione; schiuma, onda di prua, scia lunga e fili d'acqua come per le navi in moto
    for (const sc of terra.ferma.length ? scortaNavi : []) {
      muoviScorta(sc, tempo, s.rotta ? s.rotta.mare : 0.3);
      const dxs = sc.x - pos[0], dzs = sc.z - pos[2], vicina = dxs * dxs + dzs * dzs < 9000 * 9000;
      sc.im.visible = vicina;
      if (!vicina || nschiume >= MAXN) continue;
      const fx = -Math.sin(sc.psi), fz = -Math.cos(sc.psi), ls = flotta[sc.nm].userData.scafo;
      const lungo = ls ? ls.poppa - ls.prua : 110, largo = ls ? ls.largo : 14, c = ls ? (ls.prua + ls.poppa) / 2 : 0, prua = ls ? ls.prua : -lungo / 2;
      d.rotation.set(0, sc.psi, 0);
      d.position.set(sc.x - fx * c, 0.12, sc.z - fz * c); d.scale.set(largo, 1, lungo); d.updateMatrix(); schiume.setMatrixAt(nschiume, d.matrix);
      d.position.set(sc.x - fx * prua, 0.15, sc.z - fz * prua); d.scale.setScalar(largo); d.updateMatrix(); onde.setMatrixAt(nschiume++, d.matrix);
      if (nscie < MAXN) { d.position.set(sc.x - fx * lungo * 0.45, 0.4, sc.z - fz * lungo * 0.45); d.scale.set(largo * 0.9, 1, lungo * 1.8); d.updateMatrix(); scie.setMatrixAt(nscie++, d.matrix); }
      if (dxs * dxs + dzs * dzs < 4000 * 4000) {
        const mare = s.rotta ? s.rotta.mare : 0.3, semi = largo / 2;
        eff.nastro(sc.br[0], sc.x - fx * lungo * 0.46, 0.35, sc.z - fz * lungo * 0.46, 'scieNave', 1, sc.tp === 'C' ? 1.5 : 1.1);
        for (let j = 0; j < 2; j++) { const lato = j ? 1 : -1; eff.nastro(sc.br[1 + j], sc.x + fx * lungo * 0.3 - fz * semi * lato, 0.4, sc.z + fz * lungo * 0.3 + fx * semi * lato, 'scieProra', 0.6 + 0.3 * mare, 0.9 + 0.5 * mare); }
      }
    }
    // (42) la portaerei amica colpita fuma dall'isola, sempre più nera (due nastri sotto il 35%): un filo continuo che segue la nave
    if (s.nave && s.nave.salute < 70 && terra.ferma.length) {
      const [fx, fz] = naveInMondo(giap ? -16 : 26, giap ? 6 : 25), fumo = s.nave.salute < 35 ? 'fumataScura' : 'fumata';
      eff.nastro(PORTAEREI, fx, PORTAEREI.quota + 22, fz, fumo, 1, 2.2);
      if (s.nave.salute < 35) { const [gx, gz] = naveInMondo(-8, -40); eff.nastro(s.nave, gx, PORTAEREI.quota + 4, gz, 'scia', 1, 0.8); }
    }
    // (regole 36) la portaerei: la schiuma al pelo dell'acqua e l'onda di prua, come per le navi in moto
    if (terra.ferma.length && nschiume < MAXN) {
      const P = PORTAEREI, ls = (flotta[giap ? 'portaereiGiap' : 'portaerei'] || {}).userData?.scafo, fx = -Math.sin(P.psi), fz = -Math.cos(P.psi);
      const lungo = ls ? ls.poppa - ls.prua : 240, largo = ls ? ls.largo : 34, c = ls ? (ls.prua + ls.poppa) / 2 : 0;
      d.position.set(P.x - fx * c, 0.12, P.z - fz * c); d.rotation.set(0, P.psi, 0); d.scale.set(largo, 1, lungo); d.updateMatrix();
      schiume.setMatrixAt(nschiume, d.matrix);
      const prua = ls ? ls.prua : -lungo / 2;
      d.position.set(P.x - fx * prua, 0.15, P.z - fz * prua); d.scale.setScalar(largo * 0.6); d.updateMatrix();
      onde.setMatrixAt(nschiume++, d.matrix);
    }
    for (const [nm, im] of terra.navi.vere) { im.count = usate.get(nm) || 0; im.visible = im.count > 0; im.instanceMatrix.needsUpdate = true; im.instanceColor.needsUpdate = true; }
    for (const [nm, im] of terra.navi.lontane) { im.count = usateL.get(nm) || 0; im.visible = im.count > 0; im.instanceMatrix.needsUpdate = true; im.instanceColor.needsUpdate = true; }
    terra.navi.scatole.forEach((im, tipo) => { im.count = usateS[tipo]; im.visible = im.count > 0; im.instanceMatrix.needsUpdate = true; im.instanceColor.needsUpdate = true; });
    // le chiazze d'olio: si allargano in 60 s, restano, e negli ultimi 15 s si ritirano
    for (let q = olio.length - 1; q >= 0; q--) {
      const o = olio[q], et = (s.passo - o.da) / 60;
      if (et < 0 || et > VITA_OLIO) { olio.splice(q, 1); continue; }
      const sc = o.r * (0.35 + 0.65 * smussa(et / 60)) * (et > VITA_OLIO - 15 ? (VITA_OLIO - et) / 15 : 1) * 2;
      d.position.set(o.x, 0.2, o.z); d.rotation.set(0, q, 0); d.scale.set(sc, 1, sc * 0.8); d.updateMatrix();
      chiazze.setMatrixAt(nolio++, d.matrix);
    }
    aggiornaSomm(s, dt);
    aggiornaSbarco(s, dt);
    // naufraghi: alla deriva e dondolano; spariscono dopo 220 s
    let ng = 0;
    const nCad = new Map();
    for (let q = caduti.length - 1; q >= 0; q--) {
      const a = caduti[q]; a.t += dt; a.vy -= 9.8 * dt; a.x += a.vx * dt; a.y += a.vy * dt; a.z += a.vz * dt; a.vx *= 1 + 0.5 * dt; a.vz *= 1 + 0.5 * dt;
      if (fumaOra) { eff.fumata(a.x, a.y + 1, a.z, a.chi, 1.6, 1); if (Math.random() < 0.5) eff.rogo(a.x, a.y, a.z, 0.8); }
      if (a.y <= 0.3) { eff.tuffo(a.x, a.z, 1.2, a.vx, a.vz); caduti.splice(q, 1); continue; }
      const imc = cadPool(a.nome), j = imc ? (nCad.get(imc) || 0) : 0;
      if (imc && j < CAD_MAX) {
        // il modello vero, bruciato (scuro come i relitti), che cade girando su se stesso
        d.position.set(a.x, a.y, a.z); d.rotation.set(a.t * 0.8, a.rot, a.t * 0.5); d.scale.setScalar(1); d.updateMatrix();
        imc.setMatrixAt(j, d.matrix); imc.setColorAt(j, SCURO); nCad.set(imc, j + 1);
      } else {
        d.position.set(a.x, a.y, a.z); d.rotation.set(a.t * 0.8, a.rot, a.t * 0.5); d.scale.set(14, 2.2, 11); d.updateMatrix();
        extra.push({ m: d.matrix.clone(), c: COL_AEREO_BRUCIATO });
      }
      for (let f = 0; f < 3; f++) eff.rogo(a.x + (Math.random() - 0.5) * 8, a.y + 1, a.z + (Math.random() - 0.5) * 8, 1.5);   // l'aereo brucia tutto
    }
    let nu = 0; ultimoPasso = s.passo;
    // la barca: il marinaio più vicino a lei (o al giocatore, se non c'è ancora) non ancora raccolto, dopo 25 s dall'affondamento
    {
      let bers = null, bd = 1e12;
      for (const o of gente) {
        const et = (s.passo - o.da) / 60;
        if (o.raft || o.preso || et < 25 || et > 200) continue;
        const x = o.x + o.vx * et, z = o.z + o.vz * et, dd = barca ? (x - barca.x) ** 2 + (z - barca.z) ** 2 : (x - pos[0]) ** 2 + (z - pos[2]) ** 2;
        if (dd < bd) { bd = dd; bers = { o, x, z }; }
      }
      if (bers && !barca && bd < 6000 * 6000) { const a0 = Math.random() * 6.283; barca = { x: bers.x + Math.cos(a0) * 450, z: bers.z + Math.sin(a0) * 450, rot: 0, via: 0 }; }
      if (barca) {
        if (bers && Math.hypot(bers.x - barca.x, bers.z - barca.z) < 700) {
          const dx = bers.x - barca.x, dz = bers.z - barca.z, dist = Math.hypot(dx, dz), v = Math.min(13, dist * 1.5 + 2);
          barca.rot = Math.atan2(dx, dz); barca.x += dx / dist * v * dt; barca.z += dz / dist * v * dt;
          if (dist < 9) bers.o.preso = true;
        } else { barca.via += dt; barca.x += Math.sin(barca.rot) * 13 * dt; barca.z += Math.cos(barca.rot) * 13 * dt; if (barca.via > 25) barca = null; }
      }
      if (barca) {
        const sr = Math.sin(barca.rot), cr = Math.cos(barca.rot), bob = 0.15 * Math.sin(tempo * 1.7);
        d.position.set(barca.x, 0.6 + bob, barca.z); d.rotation.set(0, barca.rot, 0); d.scale.set(2.8, 1.3, 9); d.updateMatrix(); extra.push({ m: d.matrix.clone(), c: COL_BARCA });
        d.position.set(barca.x - sr * 0.8, 1.9 + bob, barca.z - cr * 0.8); d.scale.set(2.2, 1.4, 3.2); d.updateMatrix(); extra.push({ m: d.matrix.clone(), c: COL_ZATTERA_BIANCA });
      }
    }
    for (let q = gente.length - 1; q >= 0; q--) {
      const o = gente[q], et = (s.passo - o.da) / 60;
      if (et < 0 || et > 220) { gente.splice(q, 1); continue; }
      if (o.preso) continue;
      if (!o.raft) {   // un marinaio vero: spalle e testa fuori dall'acqua, un braccio che agita
        if (nu < MAXUMANI) {
          const ing = Math.min(4, Math.max(1, Math.hypot(o.x - pos[0], o.z - pos[2]) / 160)), bob = 0.12 * Math.sin(tempo * 1.3 + o.fase);
          d.position.set(o.x + o.vx * et, -0.95 * ing + bob, o.z + o.vz * et); d.rotation.set(0, o.fase, 0); d.scale.setScalar(ing); d.updateMatrix();
          umani.setMatrixAt(nu, d.matrix); umani.setColorAt(nu, o.gil ? COL_GIUBBOTTO : COL_MARINAIO_VERO); motoUmani.setXY(nu, 2, o.fase * 3); nu++;
        }
        continue;
      }
      const ing = Math.min(4, Math.max(1, Math.hypot(o.x - pos[0], o.z - pos[2]) / 160)), dim = (o.raft ? 4 : 1.1) * ing, y = 0.1 + 0.25 * Math.sin(tempo * 1.3 + o.fase) + dim * 0.2;
      d.position.set(o.x + o.vx * et, y, o.z + o.vz * et); d.rotation.set(0.12 * Math.sin(tempo + o.fase), o.fase, 0.12 * Math.cos(tempo * 0.8 + o.fase));
      d.scale.set(dim, o.raft ? 1.1 : 0.6, o.raft ? 2.4 : dim); d.updateMatrix();
      naufraghi.setMatrixAt(ng, d.matrix); naufraghi.setColorAt(ng++, o.raft ? COL_ZATTERA : o.gil ? COL_GIUBBOTTO : COL_MARINAIO);
    }
    for (const e of extra) { if (ng >= MAXNAUF) break; naufraghi.setMatrixAt(ng, e.m); naufraghi.setColorAt(ng++, e.c); }
    extra.length = 0;
    for (const im of cadIm.values()) { const c = nCad.get(im) || 0; im.count = c; im.visible = c > 0; if (c) { im.instanceMatrix.needsUpdate = true; im.instanceColor.needsUpdate = true; } }
    ultimoNu = nu; umani.count = nu; umani.visible = nu > 0; matUmani.userData.tempo.value = tempo;
    if (nu) { umani.instanceMatrix.needsUpdate = true; umani.instanceColor.needsUpdate = true; motoUmani.needsUpdate = true; }
    naufraghi.count = ng; naufraghi.instanceMatrix.needsUpdate = true; if (naufraghi.instanceColor) naufraghi.instanceColor.needsUpdate = true;
    bragia.count = nbragia; bragia.visible = nbragia > 0; bragia.instanceMatrix.needsUpdate = true;
    foriNave.count = nfori; foriNave.visible = nfori > 0; foriNave.instanceMatrix.needsUpdate = true;
    chiazze.count = nolio; chiazze.visible = nolio > 0; chiazze.instanceMatrix.needsUpdate = true;
    scie.count = nscie; scie.visible = nscie > 0; scie.instanceMatrix.needsUpdate = true;
    schiume.count = nschiume; schiume.visible = nschiume > 0; schiume.instanceMatrix.needsUpdate = true;
    onde.count = nschiume; onde.visible = nschiume > 0; onde.instanceMatrix.needsUpdate = true;

    // ---- i segni sopra i bersagli (solo i vicini e quelli davanti al muso, vedi grafica/segni.js) ----
    segni.aggiorna(s, a, tempo, vista);

    // ---- il giocatore danneggiato fuma ----
    if (fumaOra && s.salute < 72 && s.passo >= s.fermoFino) {
      // (16/12) un nastro di fumo continuo (grafica/nastri.js), non più sbuffi. Cresce con il danno: sotto il 72% un filo
      // chiaro e sottile, verso il 45% grigio e più largo, sotto il 28% nero e fitto. In più un nastro dall'ala che ha preso
      // più colpi (sopra metà ala rotta)
      const dan = (72 - s.salute) / 72;
      // (16/12) il guasto decide il colore: glicole (1) vapore bianco che ingrossa, olio (2) fumo scuro fin dall'inizio
      const colore = s.motore === 1 ? (dan > 0.85 ? 0.25 : 0) : s.motore === 2 ? (dan > 0.3 ? 1 : 0.6) : dan > 0.6 ? 1 : dan > 0.35 ? 0.3 : 0;
      eff.fumata(s.pos[0], s.pos[1], s.pos[2], fumoMio, (0.3 + dan * 1.3) * (s.motore === 1 ? 1.7 : 1), colore);
      if (s.ala) for (let l = 0; l < 2; l++) {
        if (s.ala[l] < 0.45) continue;
        const dx = (l ? 1 : -1) * 4.6, w = s.q[0], x = s.q[1], y = s.q[2], z = s.q[3];
        // il punto sull'ala, a 4,6 m dal centro, girato come l'aereo (dx lungo l'asse destro)
        eff.fumata(s.pos[0] + dx * (1 - 2 * (y * y + z * z)), s.pos[1] + dx * 2 * (x * y + w * z), s.pos[2] + dx * 2 * (x * z - w * y), fumoAla[l], 0.25 + s.ala[l] * 0.8, s.ala[l] > 0.8 ? 1 : 0);
      }
    }
    // (16/12) fuoco al motore: fiamme e fumo nero dal muso, finché non si spegne picchiando (sim/emergenza.js)
    if (fumaOra && s.fuoco && s.passo >= s.fermoFino) {
      const w = s.q[0], x = s.q[1], y = s.q[2], z = s.q[3], dn = 3.4;
      const nx = s.pos[0] - dn * 2 * (x * z + w * y), ny = s.pos[1] - dn * 2 * (y * z - w * x), nz = s.pos[2] - dn * (1 - 2 * (x * x + y * y));
      eff.rogo(nx, ny, nz, 0.5);
      eff.fumata(nx, ny, nz, fumoFuoco, 1.5, 1);
    }
    if (fumaOra) ultimoFumo = tempo;

    // ---- traccianti nemici: la punta è il proiettile, la scia dietro lungo la velocità di adesso (cadono un filo) ----
    let n = 0;
    const cam = vista ? vista.pos : v.set(pos[0], pos[1], pos[2]), pp = vista ? vista.perPixel : 0.0016;
    // (2/12) disegnati dove sono in questo istante (tra due passi, come gli aerei), non al passo dopo
    const indietro = (1 - a) / 60;
    for (const c of s.colpiNemici) {
      if (n >= MAXC) break;
      let nato = nati.get(c);
      if (nato === undefined) { nato = s.passo; nati.set(c, nato); }
      const T = TRACCIANTE[c.tipo] || TRACCIANTE[0];
      const lungo = Math.min(T.lungo, (s.passo - nato + 1) * Math.hypot(c.vx, c.vy, c.vz) / 60);
      stendiScia(mC, c.x - c.vx * indietro, c.y - c.vy * indietro, c.z - c.vz * indietro, c.vx, c.vy, c.vz, cam, pp, T.pixel, T.minimo, lungo);
      colpi.setMatrixAt(n, mC); colpi.setColorAt(n, COL_COLPO[c.tipo]);
      n++;
    }
    const TB = TRACCIANTE[2];
    for (let i = raffiche.length - 1; i >= 0; i--) {
      const c = raffiche[i];
      c.t += dt;
      if (c.t > c.vita) { raffiche.splice(i, 1); continue; }
      c.x += c.vx * dt; c.y += c.vy * dt; c.z += c.vz * dt;
      if (n >= MAXC || c.t < 0) continue;   // t < 0: non ancora sparato (i tre colpi di una raffica escono uno dopo l'altro)
      stendiScia(mC, c.x, c.y, c.z, c.vx, c.vy, c.vz, cam, pp, TB.pixel, TB.minimo, Math.min(TB.lungo, Math.max(1, c.t * 760)));
      colpi.setMatrixAt(n, mC); colpi.setColorAt(n, COL_COLPO[c.col]);
      n++;
    }
    colpi.count = n; colpi.visible = n > 0;   // niente chiamata di disegno a vuoto
    colpi.instanceMatrix.needsUpdate = true;
    if (colpi.instanceColor) colpi.instanceColor.needsUpdate = true;

    // incendi a terra: fumo nero che sale per un po'
    for (let i = incendi.length - 1; i >= 0; i--) {
      const f = incendi[i];
      if (tempo > f.fino) { incendi.splice(i, 1); continue; }
      if (fumaOra && Math.random() < 0.45 && !(f.acqua && f.fino - tempo > 3.5)) eff.rogo(f.x, f.y, f.z, f.forza * Math.min(1, (f.fino - tempo) / 8 + 0.3));   // la benzina sull'acqua prima arde, solo dopo fuma
      if (f.acqua && fumaOra) eff.fuocoAcqua(f.x, f.z, Math.min(1, (f.fino - tempo) / 4 + 0.2));   // (16/12) benzina che arde sull'acqua
    }

    // ultimo: tutte le copie sono scritte, ora si tengono solo quelle che si vedono (e, a parte, quelle che fanno ombra)
    if (vista) ritaglio.ritaglia(vista.camera, vista.sole, vista.perPixel);
  }

  // lampi della simulazione: scoppi della contraerea, esplosioni, colpi a segno, raffiche e bombe della battaglia
  const lontano = (l, d) => { const dx = l.x - pos[0], dy = l.y - pos[1], dz2 = l.z - pos[2]; return dx * dx + dy * dy + dz2 * dz2 > d * d; };
  // (27/11) le esplosioni già fatte in questa chiamata (x, y, z): un'altra a meno di 25 m non si rifà. Una bomba su
  // Midway fa crollare gli edifici intorno e ognuno porta la sua esplosione (scena.lampi): una sull'altra sembravano
  // un'esplosione sola, enorme
  const MAXE = 24, fatte = new Float32Array(MAXE * 3);
  let nFatte = 0;
  function giaFatta(l) {
    for (let i = 0; i < nFatte; i++) {
      const dx = fatte[i * 3] - l.x, dy = fatte[i * 3 + 1] - l.y, dz2 = fatte[i * 3 + 2] - l.z;
      if (dx * dx + dy * dy + dz2 * dz2 < 25 * 25) return true;
    }
    return false;
  }
  function segnaFatta(l) {
    if (nFatte >= MAXE) return;
    fatte[nFatte * 3] = l.x; fatte[nFatte * 3 + 1] = l.y; fatte[nFatte * 3 + 2] = l.z; nFatte++;
  }
  function lampi(lista) {
    let impatti = 0;
    nFatte = 0;
    for (const l of lista) {
      const sulPonte = nelTrailer && eroe.lampo(l);
      if (l.tipo === 'flak') {
        // scoppio della contraerea pesante: un lampo corto e una nuvola nera che resta qualche secondo (23/11: più
        // grande da vicino, poche particelle da lontano; 27/11: la nuvola porta la grandezza, non il lampo).
        // (5/12) la ricetta sta in grafica/effetti.js (flak): palla nera strappata a fotogrammi e pochi sbuffi
        eff.flak(l.x, l.y, l.z);
      } else if (l.tipo === 'esplosione') {
        // (27/11) vicino a un'altra appena fatta: è la stessa (vedi giaFatta)
        if (giaFatta(l)) continue;
        segnaFatta(l);
        // bassa sull'acqua (un aereo caduto in mare, una nave che salta): niente polvere né incendio, una colonna d'acqua
        const basso = l.y < 40, mare = basso && quotaSuolo(ultima.terreno, l.x, l.z) < 0.3;
        if (!lontano(l, 6000)) {
          // (2/12) un aereo che tocca il mare non scoppia: acqua (vedi effetti.tuffo). Le navi che saltano sì
          if (mare && l.aereo) eff.tuffo(l.x, l.z, l.aereo, l.fx || 0, l.fz || 0);
          else {
            eff.esplodi(l.x, l.y, l.z, l.g || 1.3, basso && !mare);
            if (mare) eff.colonna(l.x, l.z, 0.5);
          }
        }
        if (basso && !mare && incendi.length < 16) incendi.push({ x: l.x, y: l.y, z: l.z, fino: oraT + 25, forza: 1 });
        // (16/12) lo schianto di un aereo: il carburante si sparge lungo la rotta e brucia (a terra una striscia di fuochi
        // con il cratere in fiamme, in mare una chiazza di benzina che arde per qualche secondo sull'acqua)
        if (l.aereo && !lontano(l, 3500)) {
          const lf = Math.hypot(l.fx || 0, l.fz || 0) || 1, ux = (l.fx || 0) / lf, uz = (l.fz || 0) / lf, g = l.aereo;
          eff.schianto(l.x, l.y, l.z, g, ux, uz, mare);
          for (let k = 1; k <= 3 && incendi.length < 16; k++) incendi.push({ x: l.x + ux * k * 14 * g, y: mare ? 0.4 : l.y, z: l.z + uz * k * 14 * g, fino: oraT + (mare ? 9 : 30), forza: mare ? 0.8 : 1, acqua: mare });
        }
      } else if (l.tipo === 'zeroColpito') {
        if (!lontano(l, 4000)) eff.esplodi(l.x, l.y, l.z, 0.75, false, true);       // colpito in aria: vampata color sabbia, poi scoppia e comincia a cadere in fiamme
      } else if (l.tipo === 'scintille') {
        eff.colpo(l.x, l.y, l.z, l.nave ? 'nave' : 'aereo');
      } else if (l.tipo === 'colpoAereo') {
        if (!lontano(l, 2500)) eff.colpo(l.x, l.y, l.z, 'aereo');
      } else if (l.tipo === 'impatto') {
        if (impatti++ < 6 && !lontano(l, 1500)) eff.colpo(l.x, l.y, l.z, l.mare ? 'mare' : 'suolo');
      } else if (l.tipo === 'bombaMare') {
        if (!lontano(l, 6000)) eff.colonna(l.x, l.z, 1.6);      // una bomba dei B-17 in mare
      } else if (l.tipo === 'vapore') {
        if (!lontano(l, 1500)) eff.vapore(l.x, l.y, l.z, l.g || 1);   // (16/12) la catapulta dei filmati
      } else if (l.tipo === 'colonnaMare') {
        if (!lontano(l, 5000)) eff.colonna(l.x, l.z, l.g || 1);   // (43) un colpo dei cannoni di bordo caduto in mare
      } else if (l.tipo === 'bocca') {
        if (!lontano(l, 3500)) eff.esplodi(l.x, l.y, l.z, 0.35, false);   // (43) la bocca del pezzo grosso di una nave
      } else if (l.tipo === 'sommergibileAffondato') {
        // (regole 66) lo scoppio, la colonna d'acqua e un secondo scoppio dopo un attimo
        if (!lontano(l, 7000)) { eff.esplodi(l.x, 2, l.z, 1.7, false); eff.colonna(l.x, l.z, 1.8); eff.colonna(l.x + l.fx * 25, l.z + l.fz * 25, 1.2); }
      } else if (l.tipo === 'bombaNave' && l.y === 4) {
        // un siluro nella fiancata (solo i siluri colpiscono a 4 m): di una nave nemica (il Mk 13 del TBF) o, se lì non ce
        // n'è, della portaerei amica. Colonna d'acqua fuori dallo scafo e la nave che sbanda (solo grafica)
        const n = (ultima.navi || []).find(n => Math.hypot(l.x - n.x, l.z - n.z) < TIPI_NAVE[n.tipo].lungo / 2 + 5);
        const P = PORTAEREI, rx = n ? -n.fz : Math.cos(P.psi), rz = n ? n.fx : -Math.sin(P.psi);   // il lato destro
        const lato = Math.sign((l.x - (n || P).x) * rx + (l.z - (n || P).z) * rz) || 1;
        if (n) { n.silurata = { t: oraT, lato }; eff.esplodi(l.x + rx * lato * 3, 5, l.z + rz * lato * 3, 1.8, false); }   // per la portaerei lo scoppio è il lampo 'esplosione' che arriva insieme
        else sbanda(lato);
        eff.siluro(l.x + rx * lato * 6, l.z + rz * lato * 6);
      } else if (l.tipo === 'bombaNave') {
        if (!lontano(l, 6000)) { eff.esplodi(l.x, l.y, l.z, 1.6, true); if (!sulPonte) eff.colonna(l.x, l.z, 0.8); }   // presa: sul ponte
      } else if (l.tipo === 'bomba') {
        segnaFatta(l);
        if (!lontano(l, 6000)) eff.esplodi(l.x, l.y + 2, l.z, 1.8, true);
        if (incendi.length < 16) incendi.push({ x: l.x, y: l.y, z: l.z, fino: oraT + 40, forza: 1.4 });
      } else if (l.tipo === 'raffica') {
        // tre traccianti per raffica, un po' sparpagliati (solo grafica)
        if (lontano(l, 4000)) continue;
        if (l.bocca && !lontano(l, 1500)) eff.bocca(l.x, l.y, l.z);
        for (let k = 0; k < 3 && raffiche.length < 150; k++) {
          const e = 0.02, vx = l.fx + (Math.random() - 0.5) * e, vy = l.fy + (Math.random() - 0.5) * e, vz = l.fz + (Math.random() - 0.5) * e, vel = 760;
          raffiche.push({ x: l.x - vx * k * 25, y: l.y - vy * k * 25, z: l.z - vz * k * 25, vx: vx * vel, vy: vy * vel, vz: vz * vel, t: -k * 0.05, vita: l.terra ? 1.6 : 0.8, col: l.sq === USA ? 2 : 0 });
        }
      }
    }
  }

  function reimposta(s) {
    for (const im of zeriIm) im.count = 0;
    for (const im of lontaniIm) im.count = 0;
    elicheIm.count = 0;
    eff.svuota(); raffiche.length = 0; incendi.length = 0;
    costruisciTerra(s);
  }

  // per le frecce e i contatori dell'interfaccia; bersaglio: il bersaglio principale (per il collimatore e la mappa)
  // copie: per le prove, quante copie di aerei, navi e mezzi ci sono, quante si disegnano e quante fanno ombra
  // (ritaglio: per le prove che confrontano il fotogramma ritagliato con quello intero)
  // cinema (9/12): nel trailer le eliche si vedono di più e gli spicchi girano più svelti (apertura/regia.js)
  function cinema(f) {
    if (nelTrailer !== f > 0) { nelTrailer = f > 0; eroe.riparti(nelTrailer); attesaEroe = nelTrailer ? eroe.carica(flotta) : null; }
    const u = matElica.uniforms;
    u.uForza.value = 1 + 1.6 * f; u.uFantasmi.value = 1 + 1.1 * f; u.uGiro.value = (GIRO_FANTASMI.base + GIRO_FANTASMI.giri * 0.6) * (1 + 2.5 * f);
  }

  // (10/12) il modello di un aereo che cade, per il suo relitto con la fisica di Jolt (grafica/rottami.js): la stessa
  // geometria e lo stesso materiale del modello in volo, il colore della sua squadra
  function relitto(a) {
    const v = indiceVolo(a);
    if (v === undefined || !zeriIm[v]) return null;
    return { chiave: VOLO[v], geometria: zeriIm[v].geometry, materiale: zeriIm[v].material, tinta: COL_TINTA[a.squadra || 0] };
  }

  // (regole 78) il nome vero del tipo con cui si vede un aereo nemico (per la freccia dell'HUD): dal lato giapponese CORSAIR, MUSTANG, B-17...
  const NOMI_TIPO = { f6f: 'HELLCAT', f4u: 'CORSAIR', p51: 'MUSTANG', p47: 'THUNDERBOLT', p38: 'LIGHTNING', tbf: 'AVENGER', sbd: 'DAUNTLESS', b25: 'B-25', b17: 'B-17', g3m: 'BETTY', b5n: 'KATE', d3a: 'VAL', zero: 'ZERO', zero2: 'ZERO', shinden: 'SHINDEN' };
  const tipoNemico = a => NOMI_TIPO[VOLO[indiceVolo(a)]] || '';
  return { aggiorna, lampi, reimposta, cinema, tipoNemico, sbuffi: () => eff.quanti(), segni: on => segni.mostra(on), bersaglio: () => segni.bersaglio(),
    // (16/12) per le prove: otto marinai (e una zattera) in acqua attorno al punto di vista, affondati 26 s fa, così la barca di soccorso parte subito
    naufraghiVisti: () => [umani.count, ultimoNu, pos.map(Math.round), gente.length, ultimoPasso, barca ? [Math.round(barca.x), Math.round(barca.z)] : null],
    naufraghiProva: (passo, px, pz) => { for (let i = 0; i < 9; i++) gente.push({ x: px + 12 + (i % 3) * 14, z: pz + 10 + Math.floor(i / 3) * 14, vx: 0.2, vz: 0.1, da: passo - 26 * 60, raft: i === 8, gil: i % 2 === 0, fase: i * 1.7 }); },
    naufraghiAttorno: (passo, r) => { for (let i = 0; i < 24; i++) { const a = i / 24 * 6.283; gente.push({ x: pos[0] + Math.cos(a) * r, z: pos[2] + Math.sin(a) * r, vx: 0.2, vz: 0.1, da: passo - 26 * 60, raft: i % 8 === 7, gil: i % 2 === 0, fase: i * 1.7 }); } },
    segnali: elenco => segni.segnali(elenco), copie: () => ritaglio.conta(), ritaglio, relitto, eroe,
    // (15/12) il trailer: attesaEroe() la promessa della sua portaerei (o null), scaldaEroe() il trailer partirà: i file della
    // portaerei si scaricano appena c'è la portaerei del gioco (ne prende la forma del ponte, vedi portaerei-eroe.js)
    attesaEroe: () => attesaEroe,
    // (15/12) gli oggetti nascosti che il trailer mostrerà: le sue navi e i suoi aerei, da vicino e da lontano, i loro
    // aerei vivi, e gli aerei parcheggiati (tutti: l'inquadratura dal sole vede le piste). Per scena.preparaTrailer
    perTrailer: () => [
      ...AEREI_APERTURA.flatMap(n => IDX[n] === undefined ? [] : [zeriIm[IDX[n]], lontaniIm[IDX[n]]]),
      ...vivi.gruppi(AEREI_APERTURA),
      ...(terra ? NAVI_APERTURA.flatMap(n => [terra.navi.vere.get(n), terra.navi.lontane.get(n)]) : []),
      ...(terra ? terra.aerei.im.values() : []),
    ].filter(Boolean),
    scaldaEroe: () => { trailerVoluto = true; if (flotta.portaereiGiap) eroe.scalda(); } };
}

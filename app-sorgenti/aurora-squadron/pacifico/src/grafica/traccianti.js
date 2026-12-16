// Aurora Squadron: Pacific 1942 — i traccianti, quelli del giocatore (scena.js) e quelli dei nemici, della contraerea e
// della battaglia (nemici3d.js). Solo grafica: qui si usa Math liberamente.
//
// Come il proiettile tracciante vero: una punta luminosa sottile con una lunga scia che sfuma dietro e disegna la
// traiettoria. Ogni colpo è un fuso stretto (appuntito davanti, che si assottiglia fino alla coda) steso lungo la
// traiettoria e girato attorno al proprio asse verso la camera: da qualsiasi lato resta una linea, mai una scatola.
// La larghezza si misura in pixel dello schermo: vicino resta sottile, lontano non sparisce.
// Fusione normale, non additiva: nel cielo chiaro di giorno una scia additiva diventa bianca, così resta del suo colore.
// Il materiale è uno solo per tutti (vedi materialeScia): la luce si cambia in un posto (luceScia).
// (4/12 tardi) I colpi del giocatore sono tornati come il 1/12 (Davide: «facciamo uno sparo carino come era 3-4
// versioni fa»): per ogni colpo due o tre scie gialle sottili e parallele, senza testa né proiettile a parte. Dove
// partono lo decide scena.js (dalle fiammate in fondo alle ali).

import * as THREE from 'three';

// un fuso lungo z, largo 1 e lungo 1 (le misure vere arrivano dalla matrice): punta in −z, la parte più larga subito
// dietro la punta, poi si stringe fino alla coda in +z
export function geometriaScia() {
  const g = new THREE.BufferGeometry();
  //                punta            spalla sinistra     spalla destra       coda
  const pos = [0, 0, -0.5,   -0.5, 0, -0.47,   0.5, 0, -0.47,   0, 0, 0.5];
  const uv = [0.5, 1,   0, 0.97,   1, 0.97,   0.5, 0];
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex([0, 1, 2, 1, 3, 2]);
  return g;
}

// la scia: la tinta la mette il colore di ogni colpo (instanceColor); punta piena, coda che sfuma.
// (5/12, Davide: «gli spari sono diventati un po' troppo arancioni… rendilo più giallino come prima») la coda era calda
// (fino a 200,180,160): moltiplicata per un giallo pieno diventava ambra, arancione senza post-produzione. Ora la coda
// sfuma solo in trasparenza e il colore resta quello del colpo dalla punta alla fine.
// (16/12) contro il cielo chiaro il filo arancio sui bordi è un po' più saturo e scuro (alone caldo attorno al nucleo bianco): si legge anche di giorno.
// (15/12, giro 3: «traccianti più luminosi, nucleo bianco e bordo arancio») In larghezza tre fasce: il nucleo bianco al
// centro (40-60%), poi giallo chiaro, e un filo arancio chiaro sui bordi; le tinte dei colpi sono più bianche (vedi ARMI
// in scena.js). Il nucleo bianco può brillare di più senza che il bagliore lo faccia arancio (vedi LUME_SCIA): l'arancio
// resta un alone sottile ai lati, il colpo si legge giallo-bianco come prima
export function textureScia() {
  const cv = document.createElement('canvas'); cv.width = 32; cv.height = 128;
  const g = cv.getContext('2d');
  const colore = g.createLinearGradient(0, 0, 32, 0);
  for (const [t, c] of [[0, '232,128,48'], [0.24, '244,158,66'], [0.34, '255,222,140'], [0.42, '255,252,236'], [0.58, '255,252,236'], [0.66, '255,222,140'], [0.76, '244,158,66'], [1, '232,128,48']]) colore.addColorStop(t, `rgb(${c})`);
  g.fillStyle = colore; g.fillRect(0, 0, 32, 128);
  g.globalCompositeOperation = 'destination-in';
  const lungo = g.createLinearGradient(0, 0, 0, 128);
  lungo.addColorStop(0, 'rgba(0,0,0,1)'); lungo.addColorStop(0.05, 'rgba(0,0,0,1)'); lungo.addColorStop(0.25, 'rgba(0,0,0,0.95)'); lungo.addColorStop(0.6, 'rgba(0,0,0,0.7)'); lungo.addColorStop(0.88, 'rgba(0,0,0,0.3)'); lungo.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = lungo; g.fillRect(0, 0, 32, 128);
  const largo = g.createLinearGradient(0, 0, 32, 0);
  largo.addColorStop(0, 'rgba(0,0,0,0)'); largo.addColorStop(0.2, 'rgba(0,0,0,0.65)'); largo.addColorStop(0.36, 'rgba(0,0,0,1)'); largo.addColorStop(0.64, 'rgba(0,0,0,1)'); largo.addColorStop(0.8, 'rgba(0,0,0,0.65)'); largo.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = largo; g.fillRect(0, 0, 32, 128);
  const t = new THREE.CanvasTexture(cv); t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

// il materiale di tutti i traccianti (uno solo: stessa texture, stesso programma). lume: quanto più del bianco
// brillano (vedi splendore() in grafica/schermo.js), ma mai oltre LUME_SCIA. (5/12) Con lume 3 un giallo pieno si
// tagliava a giallo limone e il bagliore, che legge la luce prima del taglio (rosso 3, verde 1,9, blu 0), veniva
// arancione; senza post-produzione lo stesso giallo restava ambra. Con un giallo chiaro e il tetto a 2 il colpo è giallo
// chiaro nei due casi e il suo alone giallo, non arancio. Lo stesso tetto vale per il lampo alla bocca (scena.js).
// (15/12, giro 3) 2,6: il nucleo ora è bianco (rosso, verde e blu insieme), e il bianco sopra il bianco fa un alone
// bianco; l'arancio è solo nel filo dei bordi
export const LUME_SCIA = 2.6;
export const lumeScia = lume => Math.min(lume, LUME_SCIA);
let materiale = null;
export function materialeScia(lume = 1) {
  if (!materiale) {
    materiale = new THREE.MeshBasicMaterial({ map: textureScia(), color: '#ffffff', transparent: true, depthWrite: false,
      side: THREE.DoubleSide, fog: false, toneMapped: false });
    materiale.color.setScalar(lumeScia(lume) * (1 + 0.7 * notte));
  }
  return materiale;
}
// risparmio 3 (niente post-produzione): si torna alla luce normale, se no le scie si tagliano al bianco
let lumeUltima = 1, notte = 0;
export function luceScia(lume) {
  lumeUltima = lume;
  if (materiale) materiale.color.setScalar(lumeScia(lume) * (1 + 0.7 * notte));
}
// (16/12) di notte i traccianti brillano di più (b: 0 giorno … 1 notte, da grafica/meteo.js): si ritocca solo se cambia
export function scieDiNotte(b) {
  if (Math.abs(b - notte) < 0.02) return;
  notte = b;
  if (materiale) materiale.color.setScalar(lumeScia(lumeUltima) * (1 + 0.7 * notte));
}

// dopo ogni stendiScia: l'asse del colpo (verso dove va) e il lato rivolto alla camera, versori, per chi disegna più
// scie parallele (vedi scena.js). Si riscrivono alla chiamata dopo: niente vettori nuovi per ogni colpo
export const scia = { asse: new THREE.Vector3(), lato: new THREE.Vector3() };
const verso = new THREE.Vector3(), faccia = new THREE.Vector3(), sx = new THREE.Vector3(), sz = new THREE.Vector3();

// scrive in m la matrice di un tracciante con la punta in (x, y, z) che va verso (vx, vy, vz).
// cam: posizione della camera; perPixel: metri per pixel a un metro dalla camera (2·tan(fov/2) / altezza in pixel);
// pixel: larghezza voluta sullo schermo; minimo: larghezza minima in metri (da vicino); lungo: lunghezza della scia (m).
// Restituisce la larghezza in metri.
export function stendiScia(m, x, y, z, vx, vy, vz, cam, perPixel, pixel, minimo, lungo) {
  const A = scia.asse.set(vx, vy, vz).normalize(), L = scia.lato;
  verso.set(x - cam.x, y - cam.y, z - cam.z);
  L.crossVectors(A, verso); if (L.lengthSq() < 1e-6) L.set(1, 0, 0); L.normalize();
  faccia.crossVectors(L, A);   // la faccia della scia, verso la camera
  const largo = Math.max(minimo, verso.length() * perPixel * pixel);
  // la geometria ha la testa in −z: l'asse z della matrice va all'indietro lungo la traiettoria
  m.makeBasis(sx.copy(L).multiplyScalar(largo), faccia, sz.copy(A).multiplyScalar(-lungo));
  m.setPosition(x - A.x * lungo / 2, y - A.y * lungo / 2, z - A.z * lungo / 2);
  return largo;
}

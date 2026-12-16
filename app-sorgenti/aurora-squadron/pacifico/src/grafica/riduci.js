// Aurora Squadron: Pacific 1942 — le texture dei modelli più piccole sui telefoni (16/12, memoria della scheda).
// Un modello arriva dal file con l'atlante a 1024 px (l'aereo del giocatore a 2048): con mipmap sono 5 e 21 MB di
// scheda ciascuno, e il gioco ne tiene una ventina insieme. Sul telefono (qualità media e bassa) lo schermo è piccolo
// e i modelli veri si vedono per lo più da lontano: la texture si riduce una volta, prima di arrivare alla scheda
// (il disegno si fa con canvas, alta qualità; l'originale non è mai stato caricato, quindi non costa niente).
// Qualità alta (PC, tablet): nessuna riduzione. `?riduci=0` la spegne anche sul telefono (per confrontare).
import * as THREE from 'three';

// lato massimo in px per tipo di texture, per modo dei modelli: 'lambert' = telefoni
//   colore e normali: i modelli comuni · eroe, eroeNormali: l'aereo del giocatore · nave: le portaerei grandi
const LIMITI = {
  lambert: { colore: 512, normali: 256, eroe: 1024, eroeNormali: 512, nave: 1024 },
};
let limiti = null;
const fatte = new WeakMap();

// da chiamare una volta, con q.modelli (scena.js): prima non si riduce niente
export function riduciPerQualita(modo) {
  const spenta = typeof location !== 'undefined' && new URLSearchParams(location.search).get('riduci') === '0';
  limiti = spenta ? null : (LIMITI[modo] || null);
}

// una texture di colore o di normali: se è più grande del limite di quel tipo ne dà una copia ridotta (la stessa se già piccola)
export function ridotta(tex, tipo) {
  const max = limiti && limiti[tipo];
  const im = tex && tex.image;
  if (!max || !im || !im.width || Math.max(im.width, im.height) <= max) return tex;
  if (fatte.has(tex)) return fatte.get(tex);
  const k = max / Math.max(im.width, im.height);
  const c = document.createElement('canvas');
  c.width = Math.max(1, Math.round(im.width * k)); c.height = Math.max(1, Math.round(im.height * k));
  const x = c.getContext('2d');
  x.imageSmoothingEnabled = true; x.imageSmoothingQuality = 'high';
  x.drawImage(im, 0, 0, c.width, c.height);
  const t = new THREE.CanvasTexture(c);
  // tutto ciò che il file aveva stabilito (GLTFLoader: flipY falso, spazio colore, ripetizione, canale UV)
  t.flipY = tex.flipY; t.colorSpace = tex.colorSpace; t.wrapS = tex.wrapS; t.wrapT = tex.wrapT; t.channel = tex.channel;
  t.anisotropy = tex.anisotropy; t.name = tex.name; t.offset.copy(tex.offset); t.repeat.copy(tex.repeat);
  t.userData = tex.userData;
  fatte.set(tex, t);
  return t;
}

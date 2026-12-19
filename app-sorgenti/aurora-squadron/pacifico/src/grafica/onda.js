// (16/12) l'altezza dell'onda in un punto, la STESSA dello shader del mare (grafica/mare.js, vertexShader): serve a chi galleggia
// (le navi) per salire e scendere con l'acqua. Solo grafica. mare.js riempie ONDA a ogni disegno (tempo, tempesta, camera).
// Non conosce i bassi fondali (là lo shader tiene piatto il mare): chi sta in laguna ha comunque onde piccole (0,25 m).
export const ONDA = { ora: 0, tempesta: 0, cx: 0, cz: 0 };
const sm = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
export function altezzaOnda(x, z) {
  const d = Math.hypot(x - ONDA.cx, z - ONDA.cz), k = ONDA.tempesta;
  const a1 = (0.25 + 1.7 * k) * (1 - sm(400, 1000, d)), a2 = (0.1 + 0.7 * k) * (1 - sm(100, 350, d));
  return a1 * Math.sin((-0.6 * x + 0.8 * z) * 0.0475 - ONDA.ora * 0.68) + a2 * Math.sin((-0.83 * x + 0.56 * z) * 0.071 - ONDA.ora * 0.83);
}

// (18/12) uno scafo LUNGO non galleggia su un punto solo: una portaerei è lunga quasi due volte l'onda grande (132 m) e, tenuta alla quota del
// centro, a tratti restava sospesa sull'acqua (col temporale si vedeva la carena rossa fuori dal mare). Quota e beccheggio sono la retta
// dei minimi quadrati che segue l'acqua in 5 punti lungo lo scafo (da -0,45 a +0,45 della lunghezza, gli estremi sono affusolati): quota =
// media, beccheggio = pendenza da poppa a prua (positivo = prua su, come `rotateX` in nemici3d.js). Scrive in `USCITA` e lo restituisce:
// niente oggetti nuovi a ogni fotogramma. Col temporale sulla portaerei l'errore massimo fra scafo e acqua scende da 5,2 a 3,3 m (prova-onda.mjs).
// In più la nave pesante sta più bassa dell'acqua media di `AFFONDO_TEMPESTA` per `ONDA.tempesta` (0,6 m col temporale): dove l'acqua si alza il
// fianco sparisce sotto la cresta e non si vede, dove si abbassa si vedrebbe la carena rossa; da 0,6 m il tratto di scafo scoperto oltre mezzo metro
// passa dal 30% al 15% della lunghezza. A mare calmo niente (onde di 35 cm).
export const AFFONDO_TEMPESTA = 0.6;
const USCITA = { h: 0, bec: 0 };
const PASSI_SCAFO = [-0.45, -0.225, 0, 0.225, 0.45];
const SOMMA_TT = PASSI_SCAFO.reduce((a, t) => a + t * t, 0);
export function ondaScafo(x, z, fx, fz, lungo) {
  let sh = 0, sth = 0;
  for (let i = 0; i < PASSI_SCAFO.length; i++) { const t = PASSI_SCAFO[i] * lungo, h = altezzaOnda(x + fx * t, z + fz * t); sh += h; sth += PASSI_SCAFO[i] * h; }
  USCITA.h = sh / PASSI_SCAFO.length - AFFONDO_TEMPESTA * ONDA.tempesta;
  USCITA.bec = Math.atan(sth / SOMMA_TT / lungo);
  return USCITA;
}

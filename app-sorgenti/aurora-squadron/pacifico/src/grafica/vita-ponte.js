// Aurora Squadron: Pacific 1942 — la vita sul ponte della portaerei (16/12, regole 38). Solo grafica, niente fisica:
//   · il personale di coperta con le maglie colorate dell'epoca (gialle: i direttori, rosse: le armi, verdi: cavi e catapulta,
//     blu: chi muove gli aerei, viola: la benzina, marroni: i capi aereo): alcuni fermi vicino agli aerei parcheggiati, alcuni
//     che vanno avanti e indietro sul ponte;
//   · quando l'aereo del giocatore si ferma sul ponte (riarmo) quattro uomini gli corrono incontro: benzina, armi e il capo aereo;
//   · l'ascensore di dritta, dietro l'isola: una piattaforma che scende nel pozzo con un aereo (verso l'hangar), sta vuota,
//     e risale con un altro. 30 secondi per ciclo, ogni ciclo un aereo diverso.
// Tutto sta nelle coordinate della nave (X a dritta, Z verso poppa) e segue la nave a ogni fotogramma; le istanze sono create
// da nemici3d.js (`istanze`, `matDi`) così hanno gli stessi materiali, le stesse luci e il taglio per distanza delle altre.
import * as THREE from 'three';
import { uomoGeometria, materialeUomini } from './uomo.js';
import { PORTAEREI, naveInMondo } from '../sim/mondo.js';
import { posaNave } from './posa-nave.js';

const GIALLO = 0xf2c316, ROSSO = 0xd02a1f, VERDE = 0x2fa84f, BLU = 0x2b5fd0, VIOLA = 0x8a45c0, MARRONE = 0x8a5a2c, BIANCO = 0xe8e8e8;
// (18/12, regole 119) il ponte è quello del modello di Meshy (sim/mondo.js PORTAEREI): dritto, largo ±17 m (si stringe a prua e a poppa), pista
// di appontaggio e catapulta lungo X = −6 (corsia da −16 a 4), isola a dritta (X 3..13, Z −11..32), quattro quadrati bianchi degli ascensori dipinti sul ponte
// (15 × 11 m, X 0..15, centri a Z −77, −27, 31, 86; il terzo è mezzo sotto l'isola). Il personale sta ai bordi, fuori dalla corsia e dall'isola; prova-mondo3d.mjs controlla che ogni uomo,
// l'ascensore e gli aerei parcheggiati stiano sul ponte (con il ponte angolato vecchio gli uomini a X 24..30 restavano sospesi sul mare)
// il personale fisso o che cammina: [X, Z, maglia, ampiezza della passeggiata lungo Z (0 = fermo), fase]
export const PERSONE = [
  [15, -34, GIALLO, 0, 0], [-15, -36, MARRONE, 0, 1], [15, -58, ROSSO, 0, 2], [-15, -60, ROSSO, 0, 3],
  [15, -78, BLU, 0, 4], [-15, -84, BLU, 0, 5], [12, -105, VERDE, 0, 6], [-13, -106, MARRONE, 0, 7],
  [10, -98, GIALLO, 0, 8], [-12, -108, VERDE, 8, 9], [-15, 90, VERDE, 0, 10], [10, 106, GIALLO, 0, 11],
  [-15, 30, BIANCO, 24, 12], [15, -44, VIOLA, 18, 13], [-15, -70, BLU, 22, 14], [-15, 64, ROSSO, 18, 15],
];
// l'ascensore di dritta, davanti all'isola: il primo dei quattro quadrati dipinti sul ponte (misurato sulla texture, 18/12: centro X 7,5 Z −76,6,
// linee bianche 14 × 9,8 m); il pozzo sta dentro le linee. controlla-dettagli-navi.mjs lo confronta col modello
export const ASC = { x: 7.6, z: -76.7, largo: 13, lungo: 9, giu: 9 };
// gli aerei parcheggiati a dritta, a poppa dell'isola: [modello, X, Z] nelle coordinate della nave (X a dritta, Z verso poppa), fra i quadrati
// degli ascensori di poppa (Z 31 e 86)
export const SUL_PONTE = [['f4u', 12, 52], ['sbd', 12, 72], ['f4u', 12, 106]];
// (regole 129) il ponte GIAPPONESE (sim/mondo.js GEOM_GIAP: largo ±16, isola a sinistra X −20..−12 Z −6..18, corsia d'appontaggio X 2 ± 10): tre Zero
// fermi sul bordo sinistro a poppa dell'isola, con la punta dell'ala sul mare come sulle portaerei d'epoca. Il personale e l'ascensore ci sono solo sul ponte americano
export const SUL_PONTE_GIAP = [['zero', -12.5, 52], ['zero2', -12.5, 76], ['zero', -12.5, 100]];
const N_SERVIZIO = 4;
const CICLO = 30;
// (16/12) da lontano le persone si ingrandiscono come i naufraghi (nemici3d.js): da meno di 120 m sono vere, a 600 m e oltre cinque volte
const ingrandisci = (x, z, s) => Math.min(5, Math.max(1, Math.hypot(x - s.pos[0], z - s.pos[2]) / 120));
const liscio = t => { t = Math.min(1, Math.max(0, t)); return t * t * (3 - 2 * t); };

// (16/12) l'uomo di coperta vero (grafica/uomo.js): 1,76 m, elmo di stoffa e occhialoni, maglia del colore dell'istanza
const omino = () => uomoGeometria({ tinta: 1, occhialoni: true, pantaloni: [0.3, 0.3, 0.24] });

export function creaVitaPonte(scena, flotta, istanze, matDi) {
  const tutte = [];
  const Q = () => PORTAEREI.quota;
  const base = new THREE.Matrix4(), m = new THREE.Matrix4(), ob = new THREE.Object3D();
  // ---- il personale ----
  const mat = materialeUomini();
  const n = PERSONE.length + N_SERVIZIO;
  const gente = istanze(scena, omino(), n, mat); gente.castShadow = false;
  const colore = new THREE.Color();
  // (16/12) chi cammina muove gambe e braccia, i direttori (maglia gialla) fermi alzano un braccio e salutano: lo fa lo shader (uomo.js)
  const moto = new THREE.InstancedBufferAttribute(new Float32Array(n * 2), 2); gente.geometry.setAttribute('moto', moto);
  PERSONE.forEach(([, , c, amp, fase], i) => moto.setXY(i, amp ? 1 : c === GIALLO ? 2 : 0, fase * 1.7));
  PERSONE.forEach(([, , c], i) => gente.setColorAt(i, colore.setHex(c)));
  [VIOLA, ROSSO, ROSSO, MARRONE].forEach((c, k) => gente.setColorAt(PERSONE.length + k, colore.setHex(c)));
  gente.instanceColor.needsUpdate = true;
  tutte.push(gente);
  // ---- l'ascensore: il pozzo scuro, il bordo giallo, la piattaforma e gli aerei che porta (uno per modello) ----
  const pozzo = istanze(scena, new THREE.PlaneGeometry(ASC.largo, ASC.lungo).rotateX(-Math.PI / 2),
    1, new THREE.MeshBasicMaterial({ color: 0x0c0d0e, polygonOffset: true, polygonOffsetFactor: -3, polygonOffsetUnits: -3 }));
  pozzo.castShadow = false; tutte.push(pozzo);
  const bordo = istanze(scena, new THREE.BoxGeometry(1, 0.06, 1), 4,
    new THREE.MeshBasicMaterial({ color: 0xe6b800, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 }));
  bordo.castShadow = false; tutte.push(bordo);
  const piatta = istanze(scena, new THREE.BoxGeometry(ASC.largo - 0.8, 0.5, ASC.lungo - 0.8), 1, new THREE.MeshLambertMaterial({ color: 0x5b6166 }));
  piatta.castShadow = false; tutte.push(piatta);
  const tipi = ['f4u', 'tbf', 'sbd'].filter(nm => flotta[nm]);
  const aerei = tipi.map(nm => { const a = istanze(scena, flotta[nm], 1, matDi(flotta[nm])); a.castShadow = false; tutte.push(a); return a; });
  // il bordo giallo (le quattro strisce attorno al pozzo) non cambia: si posa a ogni fotogramma insieme alla nave
  const lati = [[0, -ASC.lungo / 2, ASC.largo, 0.35], [0, ASC.lungo / 2, ASC.largo, 0.35], [-ASC.largo / 2, 0, 0.35, ASC.lungo], [ASC.largo / 2, 0, 0.35, ASC.lungo]];
  let tPrima = 0, arrivo = 0;
  const _w = new THREE.Vector3();

  const metti = (im, i, x, y, z, ry, sx = 1, sy = 1, sz = 1) => {
    ob.position.set(x, y, z); ob.rotation.set(0, ry, 0); ob.scale.set(sx, sy, sz); ob.updateMatrix();
    im.setMatrixAt(i, m.multiplyMatrices(base, ob.matrix));
  };
  return {
    tutte,
    aggiorna(s, tempo) {
      mat.userData.tempo.value = tempo;
      const q = Q(), dt = Math.min(0.1, Math.max(0, tempo - tPrima)); tPrima = tempo;
      posaNave(base);   // (regole 130) col beccheggio e l'alzata del ponte
      // il personale
      PERSONE.forEach(([X, Z, , amp, fase], i) => {
        let z = Z, ry = fase * 0.9, su = 0;
        if (amp) { const w = 0.33 + 0.02 * fase; z = Z + amp * Math.sin(tempo * w + fase); ry = Math.cos(tempo * w + fase) >= 0 ? Math.PI : 0; su = 0.05 * Math.abs(Math.sin(tempo * 5 + fase)); }
        else su = 0.015 * Math.sin(tempo * 1.7 + fase);
        const [wx, wz] = naveInMondo(X, z), k = s ? ingrandisci(wx, wz, s) : 1;
        metti(gente, i, X, q + su, z, ry, k, k, k);
      });
      // i quattro che corrono dall'aereo del giocatore fermo sul ponte
      const ferma = s && s.rulla && s.terreno.piste[s.pistaTerra] && s.terreno.piste[s.pistaTerra].ponte && s.vel < 1.5;
      arrivo = ferma ? Math.min(1, arrivo + dt / 2.5) : 0;
      for (let k = 0; k < N_SERVIZIO; k++) {
        const i = PERSONE.length + k;
        moto.setXY(i, arrivo > 0 && arrivo < 1 ? 1 : 0, k * 1.3);
        if (!arrivo) { ob.position.set(0, -50, 0); ob.scale.setScalar(0.001); ob.updateMatrix(); gente.setMatrixAt(i, ob.matrix); continue; }
        const fx = s.dir[0], fz = s.dir[2], rx = -fz, rz = fx;             // avanti e a destra (nel piano del ponte)
        const [lungo, lato] = [[-1, 7.5], [1.5, -6.5], [-2.5, -6.5], [10, 0]][k];   // benzina a dritta, armi a sinistra, il capo davanti al muso
        const e = 1 - liscio(arrivo), fuori = (lato >= 0 ? 1 : -1) * 22 * e * (k === 3 ? 0 : 1);
        const x = s.pos[0] + fx * lungo + rx * (lato + fuori) + (k === 3 ? fx * 18 * e : 0), z = s.pos[2] + fz * lungo + rz * (lato + fuori) + (k === 3 ? fz * 18 * e : 0);
        ob.position.set(x, q + 0.05 * Math.abs(Math.sin(tempo * 9 + k)) * (e > 0.02 ? 1 : 0), z); ob.rotation.set(0, Math.atan2(-rx * (lato >= 0 ? 1 : -1), -rz * (lato >= 0 ? 1 : -1)), 0); ob.scale.setScalar(ingrandisci(x, z, s)); ob.updateMatrix();
        gente.setMatrixAt(i, ob.matrix);
      }
      moto.needsUpdate = true; gente.instanceMatrix.needsUpdate = true;
      // l'ascensore
      const t = tempo % CICLO, ciclo = Math.floor(tempo / CICLO);
      let h = 0.12;                                                       // quota della piattaforma sul ponte
      if (t >= 10 && t < 14) h = 0.12 - (ASC.giu + 0.12) * liscio((t - 10) / 4);
      else if (t >= 14 && t < 18) h = -ASC.giu;
      else if (t >= 18 && t < 22) h = -ASC.giu + (ASC.giu + 0.12) * liscio((t - 18) / 4);
      const su = h > -0.6, quale = tipi.length ? (t < 18 ? ciclo : ciclo + 1) % tipi.length : -1;
      metti(pozzo, 0, ASC.x, q + 0.07, ASC.z, 0); pozzo.instanceMatrix.needsUpdate = true;
      lati.forEach(([dx, dz, sx, sz], i) => metti(bordo, i, ASC.x + dx, q + 0.1, ASC.z + dz, 0, sx, 1, sz));
      bordo.instanceMatrix.needsUpdate = true;
      metti(piatta, 0, ASC.x, q + h - 0.25, ASC.z, 0); piatta.instanceMatrix.needsUpdate = true;
      aerei.forEach((a, i) => {
        if (i !== quale || h < -ASC.giu - 0.01 && false) { ob.position.set(0, -80, 0); ob.scale.setScalar(0.001); ob.updateMatrix(); a.setMatrixAt(0, ob.matrix); }
        else { const g = flotta[tipi[i]]; metti(a, 0, ASC.x, q + h + g.userData.basso - 1.2 + 0.25, ASC.z, 0); }
        a.instanceMatrix.needsUpdate = true;
      });
    },
  };
}

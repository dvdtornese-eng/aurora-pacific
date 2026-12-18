// Aurora Squadron: Pacific 1942 — i modelli 3D veri di navi, aerei, carri e contraerea (scaricati da Sketchfab,
// crediti e licenze in CREDITS.md e nel menu). Ogni file è già alleggerito con strumenti/alleggerisci-modello.mjs:
// una sola maglia, le texture in un'unica immagine (i modelli più vecchi: solo i colori nei vertici), poche migliaia
// di triangoli. Qui si caricano tutti una volta, in parallelo,
// e si raddrizzano alle convenzioni del gioco:
//   aerei   muso verso −z, ali lungo x, apertura alare vera in metri, centro del modello in (0, 0, 0)
//   navi    prua verso −z, lunghezza della simulazione (sim/navi.js), linea di galleggiamento a y = 0
//   a terra (carri, contraerea) davanti verso +z come i mezzi fatti in codice, appoggiati a y = 0
//   edifici come a terra (davanti verso +z, a y = 0); la misura è la profondità, o l'altezza con `asse: 'y'`
// Finché i file non arrivano il gioco usa i modelli fatti in codice: caricaFlotta() non blocca niente.
// (1/12, Davide: «con poca banda vedo i modelli a cubi») prima si aspettavano TUTTI i file insieme (circa 7 MB) e un
// file che non arrivava restava fuori per tutta la partita. Ora: prima gli aerei, pochi file alla volta, ognuno entra
// in gioco appena arriva (ogniModello), chi non arriva si richiede, e il menu aspetta gli aerei (vedi main.js).
// Ogni aereo e nave ha anche la sua copia leggera «da lontano» (`lod`, vedi strumenti/aggiungi-lod.mjs): prende il
// posto delle sagome in codice da lontano e quando gli aerei vicini sono tanti.
//
// Il gioco non è una ricostruzione storica: ci sono anche aerei e mezzi di altre epoche, se rendono più divertente.
//
// (27/11, Davide: «tutti i modelli da vicino sono neri o molto scuri») tre cause, tre rimedi, senza toccare i file:
//   normali   rifatte qui sui vertici saldati, in metà dei vertici di alcuni modelli si annullavano (spigoli vivi e
//             fogli girati al contrario): quelli con `pieghe` si rifanno con gli spigoli (toCreasedNormals, 40°)
//   colori    alcuni atlanti e colori dei vertici sono scurissimi: `luce` li schiarisce nello shader (vedi vesti())
//   cielo     i modelli prendono anche la luce del cielo dalla mappa d'ambiente (grafica/ambiente.js), come il P-51D del giocatore
// strumenti/controlla-modelli.mjs ricontrolla tutto a ogni build: un modello nuovo troppo scuro ferma la pubblicazione.

import * as THREE from 'three';
import { nuovoLoader } from './gltf.js';
import { toCreasedNormals } from 'three/addons/utils/BufferGeometryUtils.js';
import { misuraScafo, tappoScafo, lineaScafo } from './scafi.js';
import { conPonte, texturePonte } from './ponte.js';
import { conDettagli, tintaDiNave } from './dettagli-navi.js';
import { ripitturata } from './pittura-navi.js';
import { ridotta } from './riduci.js';
import { LUNGO_BATTAGLIA } from '../forma-aerei.js';

const file = nome => new URL(`../modelli/${nome}.glb`, import.meta.url).href;
const DEBUG = typeof location !== 'undefined' && new URLSearchParams(location.search).has('debug');

// avanti: da che parte guarda il muso nel file (trovato guardando il modello dall'alto e di lato)
// misura: apertura alare (aerei) o lunghezza (navi e mezzi), in metri; pescaggio: quanto sta sott'acqua una nave
// pieghe: normali con gli spigoli (i modelli in cui quelle lisce si annullano su più del 5% dei vertici)
// luce: correzione del colore (texture × colori dei vertici, lineare) nello shader, vedi vesti():
//   colore = k × (fondo + (1 − fondo) × colore)^gamma
//   k schiarisce tutto allo stesso modo (resta il contrasto della livrea); gamma < 1 alza gli scuri più dei chiari
//   (gli atlanti quasi neri, senza bruciare i segni bianchi); fondo è il colore dove l'atlante è nero del tutto
//   (la B5N ha mezzo atlante a 0: senza fondo nessun k la schiarisce). Valori misurati con controlla-modelli.mjs.
export const FLOTTA = {
  // navi
  // 2/12: Indianapolis, Aki e Fletcher (già Chungmu; e la M71; allora anche Akagi, Yorktown e Iowa) rifatte con strumenti/rifai-modello.mjs: forma
  // senza brandelli, texture cotta con le ombre negli angoli e la fascia scura al pelo dell'acqua, già schiarita (la `k`
  // vecchia è dentro l'immagine: qui resta solo il ritocco per il minimo di controlla-modelli.mjs)
  // 6/12 (App Store: via i modelli con licenza non commerciale) la portaerei americana è quella di Davide fatta con Meshy
  // («08 On Deck», ponte angolato moderno: un compromesso finché non ne fa una della guerra); l'Akagi di Sketchfab è
  // tolta: quella giapponese è la stessa col ponte di legno (sotto) finché Davide non ne fa una.
  // Pescaggio: la fascia rossa della carena di Meshy, misurata di fianco (8 m su 250)
  portaerei: { dett: 'portaerei-usa', f: file('nave-portaerei-1942'), tipo: 'nave', avanti: '-x', misura: 249.03, pescaggio: 11.2, pieghe: true, luce: { k: 2.25, usura: 1 }, specchia: true,
    // (17/12, Davide: «alcune portaerei non sono della seconda guerra mondiale, sono moderne, ci atterra un F-35»): il modello di
    // Meshy «08 On Deck» (supercarrier con ponte angolato) è tolto. La portaerei americana è lo stesso scafo anni '40 di quella
    // giapponese, SPECCHIATO (isola a dritta come Enterprise, Hornet e Yorktown) col ponte di legno tinto di grigio-blu e il numero 6
    ponte: { quote: [18.3, 20.3], stile: 'usa' } },
  // (13/12, W5b) la portaerei giapponese rifatta: modello nuovo di Meshy rifinito in Blender sul Mac di Davide
  // (strumenti/prepara-portaerei.py: scafo, gallerie e fumaiolo di Meshy; ponte, isola, alberi e armi rifatti), tipo
  // Hiryu: isola a sinistra, fumaiolo a dritta piegato in giù. Davide (12/12): quella di prima «come modello 3D è
  // pessima». Il ponte sta a 30,5 m dal fondo, quindi 19,3 m sopra l'acqua come prima (copione.js, PONTE).
  // Nel trailer la prima portaerei è la versione da vicino dello stesso modello (grafica/portaerei-eroe.js)
  portaereiGiap: { dett: 'portaerei-giap', f: file('nave-portaerei-1942'), tipo: 'nave', avanti: '-x', misura: 249.03, pescaggio: 11.2, pieghe: true, luce: { k: 2.25, usura: 1 },
    // (9/12) il ponte di volo ridisegnato dritto al caricamento (grafica/ponte.js): i triangoli in su a ±1 m dal ponte
    ponte: { quote: [18.3, 20.3], stile: 'giap' } },
  // (2/12) il Trento è un modello «al galleggiamento» (fondo piatto all'altezza dell'acqua): con 6,5 m di pescaggio
  // navigava con tutto lo scafo sott'acqua (Davide: «alcune navigano da sotto»). Ora affonda solo di 60 cm
  trento: { dett: 'incrociatore-giap', f: file('nave-trento'), tipo: 'nave', avanti: '+z', misura: 190, pescaggio: 0.6, luce: { k: 1.9, usura: 1 }, pittura: 'kure' },
  // (17/12) il cacciatorpediniere americano è un Fletcher del 1942 (due fumaioli, cinque pezzi da 127 mm): pittura Measure 22 a tinta unica
  // al posto della mimetica a pixel del file originale; il nome «Chungmu» (marina sudcoreana) non esiste più nel gioco
  fletcher: { dett: 'caccia-usa', f: file('nave-fletcher'), tipo: 'nave', avanti: '+z', misura: 115, pescaggio: 4, pieghe: true, luce: { k: 1.15, usura: 1 }, pittura: 'measure22' },
  // (10/12) il cacciatorpediniere giapponese: un Fubuki fatto con Meshy sul Mac di Davide (tre torri binate, due fumaioli,
  // lanciasiluri a centro nave), ridotto come la portaerei. Carena rossa fino a 3,9-4,4 m, poi la fascia scura: a 4,2 m
  // resta fuori dall'acqua solo la fascia scura. Il Fletcher (Measure 22) fa i cacciatorpediniere americani
  fubuki: { dett: 'caccia-giap', f: file('nave-fubuki'), tipo: 'nave', avanti: '-x', misura: 118, pescaggio: 4.2, pieghe: true, luce: { k: 1.1, usura: 1 } },
  aki: { dett: 'trasporto-giap', f: file('nave-aki'), tipo: 'nave', avanti: '+z', misura: 130, pescaggio: 5, pieghe: true, luce: { k: 1.15, usura: 1 } },
  // 25/11, i modelli trovati da Davide: gli incrociatori americani. 6/12: la nave di testa (era la Iowa di Sketchfab, non
  // commerciale) è la corazzata di Davide fatta con Meshy («Dreadnought Dawn»); sotto la linea d'acqua Meshy l'ha
  // dipinta nera: 2,4 m su 215, misurati di fianco
  corazzata: { dett: 'corazzata-usa', f: file('nave-corazzata'), tipo: 'nave', avanti: '-x', misura: 215, pescaggio: 2.4, pieghe: true, luce: { k: 2.3, usura: 1 } },
  indianapolis: { dett: 'incrociatore-usa', f: file('nave-indianapolis'), tipo: 'nave', avanti: '+z', misura: 186, pescaggio: 6.5, pieghe: true, luce: { k: 1.15, usura: 1 } },
  // aerei
  // 1/12: Zero, P-51 e bimotore giapponese rifatti da Davide con Meshy e ridotti con alleggerisci-modello.mjs
  zero: { f: file('aereo-zero'), tipo: 'aereo', avanti: '-x', misura: 12, lungo: LUNGO_BATTAGLIA.zero, luce: { k: 1.7 } },
  // 6/12: un secondo Zero di Davide (Meshy), grigio chiaro come gli A6M2 delle portaerei a Midway, carrello già chiuso
  zero2: { f: file('aereo-zero2'), tipo: 'aereo', avanti: '-x', misura: 12, lungo: LUNGO_BATTAGLIA.zero2 },
  shinden: { f: file('aereo-shinden'), tipo: 'aereo', avanti: '+z', misura: 11.1 },
  b5n: { f: file('aereo-b5n'), tipo: 'aereo', avanti: '+x', misura: 15.5, luce: { k: 1.6, gamma: 0.6, fondo: '#2f3b2a' } },
  sbd: { f: file('aereo-sbd'), tipo: 'aereo', avanti: '+z', misura: 12.7, luce: { k: 1.4, gamma: 0.5 } },
  // 6/12: il P-47 Thunderbolt di Davide (Meshy) al posto del Wildcat di Sketchfab, che era non commerciale: la battaglia
  // lo chiama ancora 'f4f' (sim/battaglia.js), nemici3d.js lo veste col P-47 (VESTE). Livrea con le strisce del 1944
  p47: { f: file('aereo-p47'), tipo: 'aereo', avanti: '-x', misura: 12.4 },
  // 16/12: il TBF Avenger di Davide (Meshy), l'aereo pilotabile e anche gregario/nemico; apertura vera 16,5 m
  tbf: { f: file('aereo-tbf'), tipo: 'aereo', avanti: '-x', misura: 16.5, lungo: LUNGO_BATTAGLIA.tbf },
  // 6/12: Corsair e P-38 nuovi, fatti da Davide con Meshy (prima: modelli di Sketchfab, il Corsair non commerciale)
  f4u: { f: file('aereo-f4u'), tipo: 'aereo', avanti: '-x', misura: 12.5, luce: { k: 1.3 } },
  // 17/12: l'Hellcat costruito in codice (strumenti/crea-f6f.mjs), apertura vera 13,05 m, muso già verso −z
  f6f: { f: file('aereo-f6f'), tipo: 'aereo', avanti: '-z', misura: 13.05 },
  p51: { f: file('aereo-p51'), tipo: 'aereo', avanti: '-x', misura: 11.3 },
  p38: { f: file('aereo-p38'), tipo: 'aereo', avanti: '-x', misura: 15.9, luce: { k: 1.8 } },
  // 16/12 (regole 51): il Japanese Fighter come gregario del giocatore giapponese, ridotto da giocatore-jfight.glb (alleggerisci-modello.mjs, 6000 triangoli)
  jfight: { f: file('aereo-jfight'), tipo: 'aereo', avanti: '-z', misura: 11, luce: { k: 2.5 } },
  t28: { f: file('aereo-t28'), tipo: 'aereo', avanti: '+z', misura: 12.2 },
  // 6/12: il B-25 Mitchell di Davide (Meshy) al posto del B-26 di Sketchfab (non commerciale): solo parcheggiato a Midway
  b25: { f: file('aereo-b25'), tipo: 'aereo', avanti: '-x', misura: 20.6, luce: { k: 1.4, gamma: 0.75 } },
  // 25/11: bombardieri veri della battaglia di Midway (G3M e D3A giapponesi, B-17 americani)
  b17: { f: file('aereo-b17'), tipo: 'aereo', avanti: '+x', misura: 31.6, pieghe: true, luce: { k: 1.15 } },
  // dall'1/12 il file del G3M è l'«Emerald Warbird» di Meshy, che sembra un G4M «Betty» [DA VERIFICARE]: stessa apertura
  // (25 m); il nome g3m resta perché lo usa la battaglia
  g3m: { f: file('aereo-g3m'), tipo: 'aereo', avanti: '-x', misura: 25, luce: { k: 1.7 } },
  d3a: { f: file('aereo-d3a'), tipo: 'aereo', avanti: '-x', misura: 14.4, pieghe: true, luce: { k: 1.35 } },
  // a terra
  tiger: { f: file('terra-tiger'), tipo: 'terra', avanti: '+z', misura: 9.5, pieghe: true, luce: { k: 3.7 } },
  flak: { f: file('terra-flak'), tipo: 'terra', avanti: '+x', misura: 6, luce: { k: 1.7, gamma: 0.45 } },
  pantsir: { f: file('terra-pantsir'), tipo: 'terra', avanti: '-z', misura: 9, pieghe: true, luce: { k: 2.2 } },
  // 25/11: la mitragliera quadrinata M71 al posto dei cannoni finti attorno alle piste di Midway
  m71: { f: file('terra-m71'), tipo: 'terra', avanti: '+z', misura: 3.3, pieghe: true, luce: { k: 1.05 } },
  // edifici (6/12, Meshy di Davide): prendono il posto di quelli fatti in codice in grafica/terra.js (creaEdifici,
  // `sostituibile`), restano distruttibili. Davanti (le porte) verso +z, poggiati a y = 0; misura: profondità (z) degli
  // hangar, altezza (asse y) della torre. Al loro posto si allungano sulla pianta dell'edificio in codice
  // (l'altro hangar di Davide, ridotto a 2.500–5.000 triangoli, veniva accartocciato: tutti usano questo, quelli
  // giapponesi tinti più scuri)
  hangar: { f: file('edificio-hangar'), tipo: 'edificio', avanti: '+z', misura: 34, pieghe: true },
  torre: { f: file('edificio-torre'), tipo: 'edificio', avanti: '+z', misura: 18, asse: 'y', pieghe: true },
};

// il chiaro minimo dei modelli (colore × texture, lineare, pesato sull'area, dopo la correzione `luce`): lo controlla
// strumenti/controlla-modelli.mjs a ogni build. Le navi vere si disegnano senza la tinta di squadra (la loro livrea
// basta), quindi il minimo vale così com'è. [DA VERIFICARE] valori scelti il 27/11, Davide può ritoccarli
export const CHIARO_MINIMO = { nave: 0.25, aereo: 0.18, terra: 0.18, edificio: 0.18, altro: 0.18 };

// angolo (attorno alla verticale) di una direzione scritta come '+x', '-z'…
const ANGOLO = { '+z': 0, '+x': Math.PI / 2, '-z': Math.PI, '-x': -Math.PI / 2 };
// sopra questo angolo tra due facce lo spigolo resta vivo (le normali non si mediano)
const PIEGA = THREE.MathUtils.degToRad(40);

// copia un attributo in numeri a virgola mobile (nei file sono interi compressi: scalarli li rovinerebbe)
function sciolto(a, comp = a.itemSize) {
  const out = new Float32Array(a.count * comp);
  for (let i = 0; i < a.count; i++) for (let k = 0; k < comp; k++) out[i * comp + k] = a.getComponent(i, k);
  return new THREE.BufferAttribute(out, comp);
}

// tempo speso a rifare le normali con gli spigoli (si scrive in console con ?debug)
let msPieghe = 0;

// una maglia del file come geometria a sé (posizioni, colori, UV e indici sciolti), già al suo posto nel modello
function sciogli(maglia) {
  const sorgente = maglia.geometry;
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', sciolto(sorgente.attributes.position));
  // i modelli rifatti da strumenti/rifai-modello.mjs hanno tutto il colore nella texture e niente colori dei vertici
  // (meno byte da scaricare): il materiale li usa sempre, quindi qui diventano bianchi
  if (sorgente.attributes.color) g.setAttribute('color', sciolto(sorgente.attributes.color, 3));
  else g.setAttribute('color', new THREE.BufferAttribute(new Float32Array(sorgente.attributes.position.count * 3).fill(1), 3));
  // le texture vere (atlante unico del modello, vedi strumenti/alleggerisci-modello.mjs): colori dei vertici × texture.
  // Il materiale si fa dopo, con la qualità scelta (vedi materialeModello)
  const mappa = maglia.material && maglia.material.map;
  if (mappa && sorgente.attributes.uv) {
    g.setAttribute('uv', sciolto(sorgente.attributes.uv, 2));
    mappa.anisotropy = 4;
    g.userData.mappa = mappa;
    // (2/12) i dettagli cotti dal modello pesante (strumenti/cuoci-dettagli.mjs): una texture di normali sulla stessa UV.
    // La scala viene da GLTFLoader (y = −1: senza tangenti three le ricava dalle UV e il verde va girato, come in glTF).
    // Solo il modello vicino ce l'ha: la copia da lontano ha un'altra forma e nel file un materiale senza
    const normali = maglia.material.normalMap;
    if (normali) {
      normali.anisotropy = 4;
      g.userData.mappaNormali = normali;
      g.userData.scalaNormali = maglia.material.normalScale.clone();
    }
  }
  if (sorgente.index) g.setIndex(sorgente.index.clone());
  g.applyMatrix4(maglia.matrixWorld);
  return g;
}

// (17/12) specchio sull'asse x (destra ↔ sinistra): i triangoli girano il verso, così normali e «rivolto in su» restano giusti
function specchiaX(g) {
  const P = g.attributes.position;
  for (let i = 0; i < P.count; i++) P.setX(i, -P.getX(i));
  if (g.index) {
    const I = g.index.array;
    for (let i = 0; i + 2 < I.length; i += 3) { const t = I[i + 1]; I[i + 1] = I[i + 2]; I[i + 2] = t; }
    g.index.needsUpdate = true;
  } else {
    for (const att of Object.values(g.attributes)) {
      const k = att.itemSize, A = att.array;
      for (let v = 0; v + 2 < att.count; v += 3) for (let j = 0; j < k; j++) { const a = A[(v + 1) * k + j]; A[(v + 1) * k + j] = A[(v + 2) * k + j]; A[(v + 2) * k + j] = a; }
    }
  }
  P.needsUpdate = true;
}

// le normali: con gli spigoli per i modelli con `pieghe`, lisce per gli altri
function normali(g, c) {
  if (!c.pieghe) { g.computeVertexNormals(); return g; }
  // normali con gli spigoli, in metri veri (l'hash dei vertici arrotonda al centimetro). La geometria torna senza
  // indice (un vertice per angolo di triangolo) e senza userData: la mappa si rimette a mano.
  // Le facce girate al contrario restano a due facce (DoubleSide): three gira la normale dove serve
  const t0 = performance.now(), ud = g.userData;
  g = toCreasedNormals(g, PIEGA);
  g.userData = ud;
  msPieghe += performance.now() - t0;
  return g;
}

// (2/12, Davide: «le navi si vedono bucate») dentro lo scafo un tappo scuro, misurato sul modello (vedi grafica/scafi.js):
// dai buchi dei fianchi si vede l'interno in ombra, non più il mare. Il tappo entra nella stessa geometria (nessuna
// chiamata di disegno in più): ha il colore e il punto della texture del fianco a metà nave, scuriti di SCURO_TAPPO.
// passo: la lunghezza dei tratti misurati (m), più lunghi per la copia da lontano
const SCURO_TAPPO = 0.38;
function riempiScafo(g, passo) {
  const vecchi = g.attributes.position.count, P = g.attributes.position.array;
  const m = misuraScafo(P, g.index ? g.index.array : null, passo);
  const t = tappoScafo(m), n = t.pos.length / 3;
  g.userData.scafo = lineaScafo(m);
  if (!n) return g;
  // il vertice del modello più vicino al fianco sinistro, a metà nave e tre metri sopra l'acqua
  let mezzo = m.sx.length >> 1;
  while (mezzo < m.sx.length - 1 && m.sx[mezzo] !== m.sx[mezzo]) mezzo++;
  const qx = (m.sx[mezzo] || 0) - 0.3, qz = m.z0 + (mezzo + 0.5) * m.passo;
  let vicino = 0, meglio = Infinity;
  for (let i = 0; i < vecchi; i++) {
    const ddx = P[i * 3] - qx, ddy = P[i * 3 + 1] - 3, ddz = P[i * 3 + 2] - qz, d2 = ddx * ddx + ddy * ddy + ddz * ddz;
    if (d2 < meglio) { meglio = d2; vicino = i; }
  }
  const nuova = new THREE.BufferGeometry();
  for (const [nome, a] of Object.entries(g.attributes)) {
    const k = a.itemSize, arr = new Float32Array((vecchi + n) * k);
    for (let i = 0; i < vecchi * k; i++) arr[i] = a.getComponent(Math.floor(i / k), i % k);
    for (let i = 0; i < n; i++) for (let j = 0; j < k; j++) {
      arr[(vecchi + i) * k + j] = nome === 'position' ? t.pos[i * 3 + j] : nome === 'normal' ? t.nor[i * 3 + j]
        : nome === 'color' ? a.getComponent(vicino, j) * SCURO_TAPPO : a.getComponent(vicino, j);
    }
    nuova.setAttribute(nome, new THREE.BufferAttribute(arr, k));
  }
  if (g.index) {
    const vi = g.index.array, ni = new Uint32Array(vi.length + n);
    ni.set(vi); for (let i = 0; i < n; i++) ni[vi.length + i] = vecchi + i;
    nuova.setIndex(new THREE.BufferAttribute(ni, 1));
  }
  nuova.userData = g.userData;
  // senza colori nei vertici il tappo prenderebbe il colore pieno del fianco: si aggiungono (bianco = com'era)
  if (!g.attributes.color) {
    const col = new Float32Array((vecchi + n) * 3).fill(1);
    col.fill(SCURO_TAPPO, vecchi * 3);
    nuova.setAttribute('color', new THREE.BufferAttribute(col, 3));
  }
  return nuova;
}

// dal file a una geometria pronta per il gioco. Il modello è la prima maglia del file; la copia leggera, se c'è, è
// la maglia di nome `lod` (strumenti/aggiungi-lod.mjs): si gira, si scala e si sposta ESATTAMENTE come il modello
// (le misure si prendono dal modello), e finisce in g.userData.lod con la stessa texture
export function prepara(gltf, c) {
  const radice = gltf.scene;
  radice.updateMatrixWorld(true);
  let maglia = null, magliaLod = null;
  radice.traverse(o => {
    if (!o.isMesh) return;
    if (o.name === 'lod') { if (!magliaLod) magliaLod = o; } else if (!maglia) maglia = o;
  });
  let g = sciogli(maglia);
  const gl = magliaLod ? sciogli(magliaLod) : null;
  const tutte = gl ? [g, gl] : [g];
  // il muso: dove vuole il gioco (−z per aerei e navi, +z per i mezzi a terra)
  const verso = c.tipo === 'terra' || c.tipo === 'edificio' ? 0 : Math.PI;
  for (const x of tutte) x.rotateY(verso - ANGOLO[c.avanti]);
  if (c.specchia) for (const x of tutte) specchiaX(x);   // (17/12) la stessa nave con l'isola dall'altra parte
  // misura vera: apertura alare (x) per gli aerei, lunghezza (z) per il resto; la contraerea a ingombro massimo
  g.computeBoundingBox();
  let b = g.boundingBox, dim = b.getSize(new THREE.Vector3());
  const lato = c.asse ? dim[c.asse] : c.tipo === 'aereo' ? dim.x : c === FLOTTA.flak || c === FLOTTA.m71 ? Math.max(dim.x, dim.z) : dim.z;
  // (17/12) `lungo`: la fusoliera si accorcia (z, dopo che il muso guarda −z) fino al rapporto vero lunghezza/apertura (forma-aerei.js)
  const lungo = c.lungo || 1;
  for (const x of tutte) x.scale(c.misura / lato, c.misura / lato, c.misura / lato * lungo);
  g.computeBoundingBox(); b = g.boundingBox;
  const cx = (b.min.x + b.max.x) / 2, cz = (b.min.z + b.max.z) / 2;
  const y = c.tipo === 'aereo' ? -(b.min.y + b.max.y) / 2 : c.tipo === 'nave' ? -c.pescaggio - b.min.y : -b.min.y;
  for (const x of tutte) x.translate(-cx, y, -cz);
  // gli stessi tre passi in una matrice, dal file (già al suo posto nel modello) al gioco: serve agli strumenti che
  // portano qui un altro modello dello stesso file (strumenti/cuoci-dettagli.mjs, il modello pesante)
  const s = c.misura / lato, posa = new THREE.Matrix4().makeRotationY(verso - ANGOLO[c.avanti])
    .premultiply(new THREE.Matrix4().makeScale(s, s, s * lungo)).premultiply(new THREE.Matrix4().makeTranslation(-cx, y, -cz));
  g = normali(g, c);
  if (c.tipo === 'nave') g = riempiScafo(g, 2);
  g.computeBoundingBox(); g.computeBoundingSphere();
  // (17/12) i dettagli delle navi (grafica/dettagli-navi.js): mitragliere, gabbie, radar, scialuppe, idrovolanti; stessa geometria e stessa texture
  let tinta = null;
  if (c.dett) { tinta = tintaDiNave(g); g = conDettagli(g, c.dett, 1, tinta); }
  // per chi lo usa: quanto sta il centro sopra le ruote (aerei parcheggiati) e dove sta il muso (disco dell'elica)
  g.userData.basso = -g.boundingBox.min.y;
  g.userData.muso = g.boundingBox.min.z;
  g.userData.luce = c.luce || null;
  g.userData.tipo = c.tipo;
  g.userData.pittura = c.pittura || null;
  g.userData.posa = posa;
  if (gl) {
    let l = normali(gl, c);
    if (c.tipo === 'nave') l = riempiScafo(l, 4);
    l.computeBoundingBox(); l.computeBoundingSphere();
    if (c.dett) l = conDettagli(l, c.dett, 0, tinta);
    Object.assign(l.userData, { basso: g.userData.basso, muso: g.userData.muso, luce: g.userData.luce });
    g.userData.lod = l;
  }
  return g;
}

// ---- il caricamento ----
// Gli aerei per primi (quelli di Davide, i più visti, in testa), poi le navi, poi i mezzi a terra. Pochi file alla
// volta: con la banda divisa fra tutti i 31 file insieme arriverebbero tutti tardi, così i primi arrivano presto.
const PRIMI = ['zero', 'g3m', 'p51'];
// (6/12) gli edifici subito dopo gli aerei: si vedono dal primo istante, sulla pista di partenza
// (9/12) prima ancora degli edifici le navi del gruppo di portaerei giapponese: il trailer d'apertura (apertura/copione.js)
// le riprende da vicino e parte solo quando ci sono (NAVI_APERTURA)
export const NAVI_APERTURA = ['portaereiGiap', 'trento', 'fubuki'];
// (15/12) e gli aerei che riprende da vicino: i P-51 e gli Zero del copione, i B5N e i D3A della battaglia (gli
// americani della battaglia restano lontani, i G3M e i B-17 arrivano dopo il primo minuto). Le loro texture salgono alla
// scheda video al via del trailer (scena.preparaTrailer), quelle degli altri aerei no: il trailer non li mostra mai
// (misura del 15/12)
export const AEREI_APERTURA = ['p51', 'zero', 'b5n', 'd3a'];
const ORDINE_TIPO = { aereo: 0, edificio: 1, nave: 2, terra: 3 };
const ordine = n => (NAVI_APERTURA.includes(n) ? 0.5 : ORDINE_TIPO[FLOTTA[n].tipo]);
const CODA = Object.keys(FLOTTA).sort((a, b) =>
  (ordine(a) - ordine(b)) || ((PRIMI.includes(a) ? PRIMI.indexOf(a) : 9) - (PRIMI.includes(b) ? PRIMI.indexOf(b) : 9)));
const INSIEME = 3;
// un file fermo (nessun byte) per tanto si lascia e si richiede; tra un tentativo e l'altro si aspetta sempre di più
const FERMO_MS = 20000, ATTESE_MS = [1500, 4000, 10000, 20000, 30000];

// lo stato, per la barra del menu: byte arrivati e attesi (stimati finché il server non dice la misura), modelli pronti
const stato = { pronti: new Set(), falliti: 0, byte: {}, totale: {} };
const STIMA = 300000;
const aerei = CODA.filter(n => FLOTTA[n].tipo === 'aereo');
const ascoltatori = new Set(), pronti = {};

// scarica un file seguendo i byte (per la barra) e lasciandolo se resta fermo: col telefono una richiesta può restare
// appesa per minuti senza errore
async function scarica(nome, url) {
  const ctrl = new AbortController();
  let fermo = setTimeout(() => ctrl.abort(), FERMO_MS);
  const muovi = () => { clearTimeout(fermo); fermo = setTimeout(() => ctrl.abort(), FERMO_MS); };
  try {
    const r = await fetch(url, { signal: ctrl.signal, credentials: 'same-origin' });
    if (!r.ok) throw new Error(`HTTP ${r.status}`);
    // (5/12) il server ora comprime i modelli: Content-Length sparisce (o è la misura compressa), mentre qui si contano
    // i byte già decompressi. X-Lunghezza (server/gate.php) è la misura vera del file
    const lungo = Number(r.headers.get('X-Lunghezza')) || (r.headers.get('Content-Encoding') ? 0 : Number(r.headers.get('Content-Length'))) || 0;
    if (lungo) stato.totale[nome] = lungo;
    if (!r.body || !r.body.getReader) { const b = await r.arrayBuffer(); stato.byte[nome] = b.byteLength; return b; }
    const lettore = r.body.getReader(), pezzi = [];
    let n = 0;
    for (;;) {
      const { done, value } = await lettore.read();
      if (done) break;
      pezzi.push(value); n += value.byteLength; stato.byte[nome] = n; muovi();
      avvisa();
    }
    const tutto = new Uint8Array(n);
    let k = 0;
    for (const p of pezzi) { tutto.set(p, k); k += p.byteLength; }
    return tutto.buffer;
  } finally { clearTimeout(fermo); }
}

const attendi = ms => new Promise(r => setTimeout(r, ms));
// un modello: si scarica, si legge e si prepara; se qualcosa va storto si riprova (anche all'infinito: la pagina può
// restare aperta, e appena la rete torna il modello arriva). `online` fa ripartire subito chi sta aspettando
const inAttesa = new Set();
if (typeof window !== 'undefined') window.addEventListener('online', () => { for (const f of inAttesa) f(); inAttesa.clear(); });
async function caricaUno(loader, nome) {
  const c = FLOTTA[nome];
  for (let tentativo = 0; ; tentativo++) {
    try {
      const dati = await scarica(nome, c.f);
      const gltf = await loader.parseAsync(dati, '');
      const g = prepara(gltf, c);
      return c.ponte ? conPonte(g, c.ponte) : g;
    } catch (e) {
      stato.byte[nome] = 0;
      if (tentativo === 0) stato.falliti++;
      console.warn(`modello ${nome} non arrivato (tentativo ${tentativo + 1}), riprovo:`, e && e.message ? e.message : e);
      avvisa();
      // un file rotto (o la pagina d'accesso al posto del file, se la sessione è scaduta) non si aggiusta riprovando:
      // dopo 3 letture sbagliate si lascia stare e resta il modello in codice
      const rotto = e instanceof SyntaxError || /glTF|JSON|Unexpected/i.test(String(e && e.message));
      if (rotto && tentativo >= 2) return null;
      let sveglia;
      await Promise.race([attendi(ATTESE_MS[Math.min(tentativo, ATTESE_MS.length - 1)]), new Promise(r => { sveglia = r; inAttesa.add(r); })]);
      inAttesa.delete(sveglia);
    }
  }
}

function avvisa() { for (const f of ascoltatori) f(statoFlotta()); }

// quanto manca: aerei (quelli che servono prima di partire) e tutti i modelli
export function statoFlotta() {
  const conta = lista => {
    let fatti = 0, attesi = 0, pronti = 0;
    for (const n of lista) {
      const tot = stato.totale[n] || STIMA;
      attesi += tot; fatti += stato.pronti.has(n) ? tot : Math.min(tot, stato.byte[n] || 0);
      if (stato.pronti.has(n)) pronti++;
    }
    return { pronti, quanti: lista.length, quota: attesi ? fatti / attesi : 1 };
  };
  return { aerei: conta(aerei), apertura: conta([...aerei, ...NAVI_APERTURA]), tutti: conta(CODA), riprovati: stato.falliti };
}
// (9/12) si compie quando i modelli nominati sono arrivati (o lasciati perché rotti: resta quello in codice)
// quanto manca ai modelli nominati (da 0 a 1, in byte come la barra del menu)
export function quotaDi(nomi) {
  let fatti = 0, attesi = 0;
  for (const n of nomi) { const tot = stato.totale[n] || STIMA; attesi += tot; fatti += stato.pronti.has(n) ? tot : Math.min(tot, stato.byte[n] || 0); }
  return attesi ? fatti / attesi : 1;
}
export const sonoPronti = nomi => nomi.every(n => stato.pronti.has(n));
export function modelliPronti(nomi) {
  caricaFlotta();
  if (nomi.every(n => stato.pronti.has(n))) return Promise.resolve();
  return new Promise(r => { const f = () => { if (nomi.every(n => stato.pronti.has(n))) { ascoltatori.delete(f); r(); } }; ascoltatori.add(f); });
}
// avvisa a ogni passo del caricamento (byte arrivati, modello pronto); torna la funzione per smettere
export function seguiFlotta(f) { ascoltatori.add(f); f(statoFlotta()); return () => ascoltatori.delete(f); }

// chi vuole i modelli uno per uno, appena arrivano (nemici3d.js, basi.js): f(nome, geometria). Chi arriva tardi
// riceve subito quelli già pronti
const perModello = new Set();
export function ogniModello(f) {
  perModello.add(f);
  for (const [n, g] of Object.entries(pronti)) f(n, g);
  caricaFlotta();
  return () => perModello.delete(f);
}

let promessaAerei = null;
let promessa = null;
let daFare = null;
// (16/12) gli aerei che servono subito in volo (i nemici di ogni missione, i P-51 amici, i bombardieri del primo minuto): FLY aspetta
// solo questi e quello del pilota; gli altri (B-17, B-25, Corsair, P-38…) arrivano mentre si gioca e entrano in scena appena pronti
export const ESSENZIALI = ['zero', 'zero2', 'shinden', 'g3m', 'p51', 'b5n', 'd3a'];
// porta in testa alla coda (prima di tutti gli altri) i modelli nominati
export function anticipa(nomi) {
  if (!daFare) return;
  const primi = nomi.filter(n => daFare.includes(n));
  daFare = daFare.filter(n => !primi.includes(n)); daFare.unshift(...primi);
}
// (16/12, caricamento) i modelli della flotta partono dopo le cose da vedere subito (il proprio aereo, le piante, le nuvole):
// così il menu si accende prima. main.js dice via con flottaPuoPartire(); senza, partono comunque dopo 6 secondi
let via;
const attesaVia = new Promise(r => { via = r; });
export const flottaPuoPartire = () => via();
// piante e rilievi (2,4 MB) aspettano che siano arrivati gli aerei che servono per partire (o 20 s dopo il via): chi preme FLY
// presto non li trova in coda davanti. Poi arrivano subito, durante il volo se serve
export const dopoEssenziali = () => attesaVia.then(() => Promise.race([modelliPronti(ESSENZIALI), attendi(20000)]));
// carica tutti i modelli; risponde con { nome: geometria } quando sono arrivati tutti (un file rotto resta fuori: si usa
// quello in codice). Per averli uno alla volta, appena arrivano: ogniModello()
export function caricaFlotta() {
  if (!promessa) {
    const loader = nuovoLoader(), t0 = performance.now();
    let fineAerei;
    promessaAerei = new Promise(r => { fineAerei = r; });
    daFare = CODA.slice(); anticipa(ESSENZIALI);
    const lavora = async () => {
      await Promise.race([attesaVia, attendi(6000)]);
      while (daFare.length) {
        const nome = daFare.shift();
        const g = await caricaUno(loader, nome);
        stato.pronti.add(nome);
        if (g) { pronti[nome] = g; for (const f of perModello) { try { f(nome, g); } catch (e) { console.error(e); } } }
        if (aerei.every(n => stato.pronti.has(n))) fineAerei();
        avvisa();
      }
    };
    promessa = Promise.all(Array.from({ length: INSIEME }, lavora)).then(() => {
      if (DEBUG) console.info(`modelli: ${Object.keys(pronti).length} in ${(performance.now() - t0).toFixed(0)} ms, di cui normali con gli spigoli ${msPieghe.toFixed(0)} ms`);
      return { ...pronti };
    });
  }
  return promessa;
}
// quando tutti gli aerei sono arrivati (il menu aspetta questo prima di far partire, vedi main.js)
export function aereiPronti() { caricaFlotta(); return promessaAerei; }

// ---- la luce dei modelli ----
// Quanto cielo (la mappa d'ambiente) arriva sui modelli: 1 col sereno, meno col brutto. Lo aggiorna grafica/meteo.js a
// ogni fotogramma: la mappa è un cielo azzurro fisso, col temporale non deve più fare luce azzurra.
export const CIELO_MODELLI = { value: 1 };
// quanto pesa la mappa d'ambiente: 'pbr' (MeshStandardMaterial, qualità alta) e 'lambert' (media e bassa, i telefoni:
// lì la mappa fa solo da luce del cielo, niente riflessi)
export const CIELO_INTENSITA = { pbr: 0.5, lambert: 0.6 };

// i pezzi di shader in più (uguali per tutti i materiali: three li compila una volta per variante e li condivide).
// La tinta dell'istanza (squadra, bruciato, affondato) resta fuori dalla correzione: si moltiplica dopo.
// Le righe di three dove si attaccano (strumenti/controlla-modelli.mjs controlla che ci siano ancora, e che
// color_vertex sia ancora COLOR_VERTEX_R187: se three cambia, la compilazione si ferma invece di dare modelli neri)
export const MARCA_VERTICE = '#include <color_vertex>', MARCA_COLORE = '#include <color_fragment>', MARCA_CIELO = '#include <lights_fragment_maps>';
// color_vertex di three r187, così com'è: COLORE_VERTICE qui sotto è questo senza la riga dell'istanza
export const COLOR_VERTEX_R187 = `#if defined( USE_COLOR ) || defined( USE_COLOR_ALPHA ) || defined( USE_INSTANCING_COLOR ) || defined( USE_BATCHING_COLOR )
	vColor = vec4( 1.0 );
#endif
#ifdef USE_COLOR_ALPHA
	vColor *= color;
#elif defined( USE_COLOR )
	vColor.rgb *= color;
#endif
#ifdef USE_INSTANCING_COLOR
	vColor.rgb *= instanceColor.rgb;
#endif
#ifdef USE_BATCHING_COLOR
	vColor *= getBatchingColor( getIndirectIndex( gl_DrawID ) );
#endif`;
const COLORE_VERTICE = `
#if defined( USE_COLOR ) || defined( USE_COLOR_ALPHA ) || defined( USE_INSTANCING_COLOR ) || defined( USE_BATCHING_COLOR )
	vColor = vec4( 1.0 );
#endif
#ifdef USE_COLOR_ALPHA
	vColor *= color;
#elif defined( USE_COLOR )
	vColor.rgb *= color;
#endif
#ifdef USE_BATCHING_COLOR
	vColor *= getBatchingColor( getIndirectIndex( gl_DrawID ) );
#endif
vTinta = vec3( 1.0 );
#ifdef USE_INSTANCING_COLOR
	vTinta = instanceColor.rgb;
#endif
vUsura = vec4( position.y, abs( normal.y ), position.x, position.z );`;
const COLORE_FRAMMENTO = `#include <color_fragment>
diffuseColor.rgb = luceK * pow( max( luceFondo + ( 1.0 - luceFondo ) * diffuseColor.rgb, vec3( 1e-5 ) ), vec3( luceGamma ) ) * vTinta;
if ( usuraNave > 0.5 ) {
	// (17/12) usura delle navi: la fascia rosso scuro alla linea d'acqua, lo scafo sporco subito sopra, le righe di ruggine
	// che colano dalle murate. Solo sulle facce in piedi (le coperte restano come sono); quota 0 = galleggiamento
	float p = 1.0 - smoothstep( 0.35, 0.75, vUsura.y );
	float fascia = ( 1.0 - smoothstep( 0.25, 0.85, vUsura.x ) ) * p;
	float sporco = ( 1.0 - smoothstep( 0.7, 3.4, vUsura.x ) ) * p;
	float riga = fract( sin( dot( vec2( floor( ( vUsura.z + vUsura.w ) * 1.7 ), 3.0 ), vec2( 12.9898, 78.233 ) ) ) * 43758.5453 );
	float cola = step( 0.82, riga ) * p * smoothstep( 0.9, 2.0, vUsura.x ) * ( 1.0 - smoothstep( 4.0, 9.0, vUsura.x ) );
	diffuseColor.rgb *= mix( vec3( 1.0 ), vec3( 0.66, 0.56, 0.5 ), sporco * 0.75 );
	diffuseColor.rgb = mix( diffuseColor.rgb, vec3( 0.34, 0.2, 0.15 ) * luceK, cola * 0.4 );
	diffuseColor.rgb = mix( diffuseColor.rgb, vec3( 0.2, 0.07, 0.06 ) * luceK, fascia * 0.9 );
}`;
const CIELO_FRAMMENTO = `#include <lights_fragment_maps>
#if defined( RE_IndirectDiffuse )
	iblIrradiance *= luceCielo;
#endif
#if defined( RE_IndirectSpecular )
	radiance *= luceCielo;
#endif`;
// tutto o niente: se a three manca una delle righe dove attaccarsi, lo shader resta quello di three (modelli più
// scuri ma con la tinta dell'istanza) e lo si dice una volta. Mai a metà: il vertice senza il frammento perde la
// tinta, il frammento senza il vertice legge vTinta mai scritta e disegna nero
let cuciDetto = false;
function cuci(shader) {
  const manca = [[shader.vertexShader, MARCA_VERTICE], [shader.fragmentShader, MARCA_COLORE], [shader.fragmentShader, MARCA_CIELO]]
    .filter(([testo, marca]) => !testo.includes(marca)).map(([, marca]) => marca);
  if (manca.length) {
    if (!cuciDetto) { cuciDetto = true; console.error(`[pacifico] three senza ${manca.join(', ')}: correzione della luce dei modelli spenta (vedi cuci in grafica/flotta.js)`); }
    return;
  }
  Object.assign(shader.uniforms, this.userData.uniformiLuce, { luceCielo: CIELO_MODELLI });
  shader.vertexShader = 'varying vec3 vTinta;\nvarying vec4 vUsura;\n' + shader.vertexShader.replace(MARCA_VERTICE, COLORE_VERTICE);
  shader.fragmentShader = 'uniform float luceK, luceGamma, luceCielo, usuraNave;\nuniform vec3 luceFondo;\nvarying vec3 vTinta;\nvarying vec4 vUsura;\n'
    + shader.fragmentShader.replace(MARCA_COLORE, COLORE_FRAMMENTO).replace(MARCA_CIELO, CIELO_FRAMMENTO);
}
const chiaveLuce = () => 'aurora-luce-modelli-2';

// prepara un materiale (Lambert o Standard, con colori nei vertici) alla luce dei modelli: correzione del colore
// (vedi `luce` in FLOTTA; senza: nessuna) e cielo che segue il meteo. Valori in uniform: un programma per tutti.
export function vesti(mat, luce = null) {
  const { k = 1, gamma = 1, fondo = '#000000', usura = 0 } = luce || {};
  mat.userData.luce = luce;
  mat.userData.uniformiLuce = { luceK: { value: k }, luceGamma: { value: gamma }, luceFondo: { value: new THREE.Color(fondo) }, usuraNave: { value: usura } };
  mat.onBeforeCompile = cuci;
  mat.customProgramCacheKey = chiaveLuce;
  return mat;
}
// una copia del materiale (clone() di three non copia onBeforeCompile né le uniform)
export function copiaVestito(mat) {
  const c = mat.clone();
  if (mat.onBeforeCompile === cuci) vesti(c, mat.userData.luce);
  return c;
}

// il materiale di un modello vero, fatto una volta per modello: 'pbr' Standard (ruvido, non metallico, con i riflessi
// del cielo) in qualità alta, 'lambert' in media e bassa (sui telefoni lo Standard costa troppo). riflessi: la mappa
// d'ambiente (grafica/ambiente.js), o null. Sempre a due facce: nei file molte superfici sottili sono un foglio solo
const vestiti = new WeakMap();
export function materialeModello(g, modo = 'lambert', riflessi = null) {
  let m = vestiti.get(g);
  if (m) return m;
  // (16/12) sui telefoni le texture si riducono prima di arrivare alla scheda (grafica/riduci.js); le navi grandi a 1024
  const tipoColore = g.userData.tipo === 'nave' ? 'nave' : 'colore';
  const base = { vertexColors: true, map: g.userData.mappa ? ridotta(ripitturata(g.userData.mappa, g.userData.pittura), tipoColore) : null, side: THREE.DoubleSide, envMap: riflessi || null };
  if (g.userData.mappaNormali) Object.assign(base, { normalMap: ridotta(g.userData.mappaNormali, 'normali'), normalScale: g.userData.scalaNormali });
  m = modo === 'pbr'
    ? new THREE.MeshStandardMaterial({ ...base, roughness: 0.85, metalness: 0, envMapIntensity: CIELO_INTENSITA.pbr })
    : new THREE.MeshLambertMaterial({ ...base, envMapIntensity: CIELO_INTENSITA.lambert });
  vesti(m, g.userData.luce);
  // (9/12) la portaerei col ponte a parte (grafica/ponte.js): il secondo gruppo ha l'immagine del ponte, senza la
  // correzione della luce dell'atlante (l'immagine è già nei suoi colori)
  if (g.userData.ponte && g.groups.length > 1 && typeof document !== 'undefined') {
    const p = m.clone();
    p.map = texturePonte(g.userData.ponte);
    p.normalMap = null;                      // (13/12) le normali del file sono sulle coordinate dell'atlante, non su queste
    vesti(p, null);
    m = [m, p];
  }
  vestiti.set(g, m);
  return m;
}

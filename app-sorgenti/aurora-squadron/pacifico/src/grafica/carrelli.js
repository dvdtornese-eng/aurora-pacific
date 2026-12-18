// Aurora Squadron: Pacific 1942 — il carrello degli aerei in volo. Solo grafica: qui si usa Math liberamente.
//
// (5/12, Davide: «gli aerei nemici hanno i carrelli aperti mentre volano in dog fighting, non è realistico, rimuovi i
// carrelli») I modelli veri (grafica/flotta.js) sono gusci unici, fatti per stare anche a terra: Zero, Corsair, Mustang,
// bimotore G3M e B-17 hanno ruote, gambe e portelli giù. Gli stessi modelli servono agli aerei parcheggiati (lì le ruote ci
// vogliono: si posano sul terreno con userData.basso), quindi il file non si tocca. Per gli aerei IN VOLO (nemici3d.js)
// si fa una copia della geometria senza i triangoli del carrello: un solo passaggio sui triangoli quando il modello
// arriva, poi niente più.
//
// I pezzi si trovano per POSIZIONE, come in strumenti/prepara-p51.mjs (Meshy non dà pezzi con un nome), con scatole
// misurate sulla geometria già girata e scalata da prepara(): metri, muso verso −z, ali lungo x, y in alto, centro del
// modello in (0, 0, 0). Ogni scatola vale per i due lati (|x|). Dentro la scatola:
//   sotto    si tolgono tutti i triangoli col centro più in basso di così (ruote, gambe, portelli)
//   gambe    fino a questa quota si tolgono solo le facce quasi verticali (|normale y| < VERTICALE): le gambe e i
//            portelli salgono fino alla pelle dell'ala, che invece guarda in giù e resta
//   pelle    (13/12) il sotto dell'ala come un piano inclinato, [y, x, pendenza in x, z, pendenza in z]: si toglie tutto
//            quello che sta più di 6 cm sotto (i monconi delle gambe e dei portelli che restavano attaccati all'ala)
// Il D3A (Val) aveva davvero il carrello fisso con le carenature: resta com'è. Lo Shinden non ha niente di sotto,
// lo Zero grigio (zero2) ha già il carrello chiuso.
// Se un modello cambia, le scatole vanno rimisurate (prova a vista: le tre viste di fianco, di fronte e da sotto).

import * as THREE from 'three';
import { AEREI_GIOCO } from '../aerei/index.js';

// lo stesso caccia del giocatore nella battaglia (grafica/flotta.js), descritto nella sua scheda
const BATTAGLIA = AEREI_GIOCO.map(s => s.battaglia).filter(b => b && b.modello);
const VERTICALE = 0.55;
export const CARRELLI = {
  zero: [
    { x: [0.75, 2.9], z: [-3.8, -1.6], sotto: -0.58, gambe: -0.3, pelle: [-0.18, 1.5, 0.13, -2.4, -0.33] },     // gambe, ruote e portelli sotto le ali
    { x: [0, 0.75], z: [-3.1, -1.7], sotto: -1.2, pelle: [-0.35, 0.3, 0.1, -2.4, -0.3] },     // i portelli interni, sotto la pancia
    { x: [0, 0.35], z: [3.8, 5.1], sotto: -1.22 },                    // ruotino di coda
  ],
  g3m: [
    { x: [2.5, 4.1], z: [-4.1, -2.5], sotto: -2.0, gambe: -1.32 },     // sotto le gondole dei motori, portelli compresi
    { x: [0, 0.4], z: [4.9, 6.5], sotto: -1.72 },
  ],
  b17: [
    { x: [3.3, 4.6], z: [-7.0, -5.6], sotto: -2.15, gambe: -1.9 },     // sotto i motori interni
    { x: [0, 0.5], z: [4.6, 6.0], sotto: -1.95 },
  ],
  // (18/12, Davide: «gli avversari volano coi carrelli abbassati») P-38 e B-25 arrivavano in volo con le ruote giù: nessuna scatola.
  // Misure sul modello della battaglia (strumenti/foto-volo-carrello.mjs lo mostra com'è in volo): P-38 ruote principali sotto le
  // gondole dei motori e ruotino sotto il muso (triciclo), B-25 ruote nelle gondole e ruotino davanti
  p38: [
    { x: [1.5, 3.4], z: [-2.3, 1.0], sotto: -1.0, gambe: -0.45 },
    { x: [0, 0.6], z: [-5.4, -3.6], sotto: -0.95, gambe: -0.45 },
  ],
  b25: [
    { x: [2.2, 3.8], z: [-2.5, 1.5], sotto: -1.0, gambe: -0.5 },
    { x: [0, 0.8], z: [-7.0, -5.0], sotto: -0.95 },
  ],
  // i caccia del giocatore che volano anche nella battaglia (Corsair, P-47 che fa il Wildcat, P-51D): le loro scatole
  // stanno nella loro scheda (src/aerei/<id>.js, battaglia.carrello; 12/12 W1)
  ...Object.fromEntries(BATTAGLIA.filter(b => b.carrello.length).map(b => [b.modello, b.carrello])),
};

const a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3(), u = new THREE.Vector3(), v = new THREE.Vector3();

// da togliere? centro (x, y, z) del triangolo e ny, la y della sua normale (versore)
function via(scatole, x, y, z, ny) {
  const ax = Math.abs(x);
  for (const s of scatole) {
    if (ax < s.x[0] || ax > s.x[1] || z < s.z[0] || z > s.z[1]) continue;
    if (y < s.sotto) return true;
    if (s.pelle && y < s.pelle[0] + (ax - s.pelle[1]) * s.pelle[2] + (z - s.pelle[3]) * s.pelle[4] - 0.06) return true;
    if (s.gambe !== undefined && y < s.gambe && Math.abs(ny) < VERTICALE) return true;
  }
  return false;
}

// ---------------------------------------------------------------- le pale ferme (9/12 sera, giro 2)
//
// Davide (9/12, sul trailer): «quasi tutte le eliche di tutti gli aerei … avevano le eliche bloccate». I modelli Meshy
// hanno le pale scolpite nel guscio, ferme; sopra c'era un disco grigio fisso (MeshBasic, 22%), messo per di più al
// centro del modello (0, 0) e non sull'asse vero dell'elica (lo Zero l'ha 0,9 m più in alto). In volo le pale si
// tolgono come il carrello (resta l'ogiva) e il disco che gira (grafica/elica.js, materialeEliche) va sull'asse vero.
// Misure prese sul modello preparato (strumenti: il profilo dei raggi a fette di 5 cm dal muso), in metri:
//   asse    [x, y] del mozzo · z: dal muso (userData.muso) dove stanno le pale · tagli: [[da, a, r], …] si tolgono i
//   triangoli col centro fra da e a (metri dal muso) e più lontano di r dall'asse (l'ogiva e il bordo della cappottatura
//   restano) · raggio: del disco · pale: quante
// Il D3A di Meshy non ha pale scolpite (solo il disco); Shinden, B-25, G3M e B-17 non hanno disco (SENZA_DISCO).
export const ELICHE = {
  zero:  { asse: [-0.016, 0.916], z: 0.42, raggio: 1.8, pale: 3, tagli: [[0.12, 0.68, 0.42]] },
  zero2: { asse: [-0.004, -0.13], z: 0.72, raggio: 1.5, pale: 3, tagli: [[0.5, 0.84, 0.38], [0.84, 0.885, 0.72]] },
  b5n:   { asse: [0.019, 0.14], z: 0.3, raggio: 1.6, pale: 3, tagli: [[0.13, 0.49, 0.25]] },
  d3a:   { asse: [-0.05, -0.18], z: 0.5, raggio: 1.6, pale: 3, tagli: [] },
  // i caccia del giocatore (P-51D, P-47, Corsair): nella loro scheda (src/aerei/<id>.js, battaglia.elica; 12/12 W1)
  ...Object.fromEntries(BATTAGLIA.filter(b => b.elica).map(b => [b.modello, b.elica])),
};

// ---------------------------------------------------------------- l'assetto in volo (13/12, W5)
//
// I modelli fatti da Meshy con il ruotino di coda (Zero verde, Corsair, P-47, P-51D) sono nella posa a terra: il muso alto
// di 8-12 gradi. Parcheggiati va bene; in volo però gli aerei della battaglia volavano «seduti», col muso in su rispetto
// alla rotta (visto di fianco nel trailer). La copia per il volo si raddrizza attorno all'asse delle ali. Gradi misurati
// di fianco: l'asse dell'elica e il bordo della cabina orizzontali (per i caccia del giocatore lo stesso numero della
// loro preparazione). Zero grigio, B5N, D3A, Shinden, G3M, B-25 e B-17 sono già dritti
export const ASSETTO = { zero: 10.6, f4u: 12.4, p47: 11.3, p51: 8.2, f6f: 9.7 };
const raddrizza = nome => new THREE.Matrix4().makeRotationX(-(ASSETTO[nome] || 0) * Math.PI / 180);
// dove sta il disco dell'elica sulla copia per il volo: [x, y, z], dal muso del modello com'è nel file
export function puntoElica(nome, muso) {
  const e = ELICHE[nome], p = new THREE.Vector3(e.asse[0], e.asse[1], muso + e.z);
  return p.applyMatrix4(raddrizza(nome)).toArray();
}

// da togliere perché pala? centro (x, y, z) del triangolo, muso: la z del muso del modello
function pala(e, muso, x, y, z) {
  const dz = z - muso, r = Math.hypot(x - e.asse[0], y - e.asse[1]);
  for (const [da, a, rr] of e.tagli) if (dz >= da && dz < a && r > rr) return true;
  return false;
}

// la copia per il volo: senza carrello e senza pale ferme (vedi sopra). userData resta lo stesso
// (18/12) `conCarrello`: la copia per chi decolla o atterra (cervello dei nemici, sim/cervello.js): stesso taglio delle pale e
// stessa raddrizzatura, ma ruote, gambe e portelli restano. Si usa solo per il carrello giù (carrelloDi ≥ 0,5)
export function perVolo(g, nome, conCarrello = false) {
  const e = ELICHE[nome];
  if (!g) return g;
  const n = !e || !e.tagli.length || g.userData.muso === undefined ? senzaCarrello(g, nome, null, conCarrello)
    : senzaCarrello(g, nome, (x, y, z) => pala(e, g.userData.muso, x, y, z), conCarrello);
  if (!ASSETTO[nome]) return n;
  // raddrizzata (ASSETTO): posizioni e normali nuove, il resto condiviso col modello intero
  const d = new THREE.BufferGeometry();
  for (const [k, att] of Object.entries(n.attributes)) d.setAttribute(k, k === 'position' || k === 'normal' ? att.clone() : att);
  if (n.index) d.setIndex(n.index);
  d.userData = g.userData;
  return d.applyMatrix4(raddrizza(nome));
}

// (13/12, W5) tolto il carrello restavano appese nel vuoto le sue briciole (pezzi di portello e di gamba, pochi triangoli
// staccati da tutto): visti da sotto e da vicino si notavano. Dopo il taglio si tolgono i pezzi staccati piccoli
// (BRICIOLA triangoli al massimo) sotto le ali, attorno alle scatole. `tenuti` si accorcia sul posto
const BRICIOLA = 60, ATTORNO = 0.7;
function briciole(p, tenuti, scatole) {
  if (!scatole.length) return;
  // i vertici nello stesso punto (il file li raddoppia dove cambia la texture) sono uno solo
  const punti = new Map(), di = new Int32Array(p.count).fill(-1), padre = [];
  for (const i of tenuti) if (di[i] < 0) {
    const k = Math.round(p.getX(i) * 500) + ',' + Math.round(p.getY(i) * 500) + ',' + Math.round(p.getZ(i) * 500);
    let j = punti.get(k); if (j === undefined) { j = padre.length; punti.set(k, j); padre.push(j); }
    di[i] = j;
  }
  const radice = i => { while (padre[i] !== i) { padre[i] = padre[padre[i]]; i = padre[i]; } return i; };
  for (let t = 0; t < tenuti.length; t += 3) { const r = radice(di[tenuti[t]]); padre[radice(di[tenuti[t + 1]])] = r; padre[radice(di[tenuti[t + 2]])] = r; }
  const pezzi = new Map();
  for (let t = 0; t < tenuti.length; t += 3) {
    const r = radice(di[tenuti[t]]); let o = pezzi.get(r); if (!o) pezzi.set(r, o = { n: 0, x: 0, y: 0, z: 0 });
    for (let k = 0; k < 3; k++) { o.x += Math.abs(p.getX(tenuti[t + k])); o.y += p.getY(tenuti[t + k]); o.z += p.getZ(tenuti[t + k]); }
    o.n++;
  }
  for (const o of pezzi.values()) {
    const m = 3 * o.n, x = o.x / m, y = o.y / m, z = o.z / m;
    o.via = o.n <= BRICIOLA && scatole.some(q => x > q.x[0] - ATTORNO && x < q.x[1] + ATTORNO && z > q.z[0] - ATTORNO && z < q.z[1] + ATTORNO && y < (q.gambe ?? q.sotto) + 0.15);
  }
  let n = 0;
  for (let t = 0; t < tenuti.length; t += 3) if (!pezzi.get(radice(di[tenuti[t]])).via) { tenuti[n] = tenuti[t]; tenuti[n + 1] = tenuti[t + 1]; tenuti[n + 2] = tenuti[t + 2]; n += 3; }
  tenuti.length = n;
}

// una copia di g (stessi attributi, condivisi) con un indice nuovo senza i triangoli del carrello. Senza scatole per quel
// modello, o se non c'è niente da togliere, torna g com'è. userData (texture, muso, luce…) resta lo stesso. Il B-17
// arriva senza indice (un vertice per angolo di triangolo): l'indice nuovo punta agli stessi vertici
export function senzaCarrello(g, nome, ancheVia = null, tieniCarrello = false) {
  const scatole = tieniCarrello ? [] : CARRELLI[nome] || [];
  if (!g || (!scatole.length && !ancheVia)) return g;
  const p = g.attributes.position, tenuti = [];
  const idx = g.index ? g.index.array : Uint32Array.from({ length: p.count - (p.count % 3) }, (_, i) => i);
  for (let t = 0; t < idx.length; t += 3) {
    a.fromBufferAttribute(p, idx[t]); b.fromBufferAttribute(p, idx[t + 1]); c.fromBufferAttribute(p, idx[t + 2]);
    u.subVectors(b, a); v.subVectors(c, a); u.cross(v);
    const l = u.length() || 1;
    const cx = (a.x + b.x + c.x) / 3, cy = (a.y + b.y + c.y) / 3, cz = (a.z + b.z + c.z) / 3;
    if (via(scatole, cx, cy, cz, u.y / l) || (ancheVia && ancheVia(cx, cy, cz))) continue;
    tenuti.push(idx[t], idx[t + 1], idx[t + 2]);
  }
  if (tenuti.length === idx.length) return g;
  briciole(p, tenuti, scatole);
  const n = new THREE.BufferGeometry();
  for (const [k, att] of Object.entries(g.attributes)) n.setAttribute(k, att);
  n.setIndex(p.count > 65535 ? new THREE.Uint32BufferAttribute(tenuti, 1) : new THREE.Uint16BufferAttribute(tenuti, 1));
  n.userData = g.userData;
  n.computeBoundingBox(); n.computeBoundingSphere();
  return n;
}

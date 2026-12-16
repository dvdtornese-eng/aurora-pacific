// Aurora Squadron: Pacific 1942 — elenca i pezzi staccati di un modello (le «isole»: strumenti/isole.mjs) e, se glielo
// si chiede, toglie quelli piccoli. È l'ultimo passo dopo strumenti/prepara-caccia.mjs e cuoci-dettagli.mjs: a un aereo
// di Meshy carrello, serbatoi e pale ferme si tolgono per posizione, e può restare un pezzetto che non tocca più niente.
//
// Davide (7/12): «il P-47 ha un pezzo di solido nero bloccato vicino all'elica». Era il fondo di una pala ferma (47
// triangoli, 34 cm) rimasto fuori dalla cappottatura, più una lastrina sotto la coda (il resto del ruotino, 23 cm) e
// qualche briciola sotto le ali (i resti del carrello). In tutto 95 triangoli su 19 984.
//
// Si toglie solo ciò che è staccato dal corpo E più corto di --sotto (mezzo metro se non si dice): un pezzo vero che
// Meshy ha lasciato separato (un'antenna, un serbatoio) va guardato nell'elenco prima di decidere. Le pezze (pelle
// nuova appoggiata sul corpo, fatta da strumenti/togli-moncone.mjs: isole.mjs, eUnaPezza) restano sempre.
//
// 8/12, P-51D (dopo togli-moncone): via 2 schegge di 15 cm dentro il muso (coperte dall'ogiva) e 5 briciole di 3-4 cm
// sotto la pancia. Il resto del file
// non cambia: stessi numeri compressi (KHR_mesh_quantization), stesse immagini, stesso materiale.
//
// Non fa parte della build: si usa a mano, con le librerie di alleggerisci-modello.mjs. Dalla cartella pacifico/:
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/togli-isole.mjs src/modelli/giocatore-p47.glb            (elenca)
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/togli-isole.mjs src/modelli/giocatore-p47.glb --togli    (toglie)
//   … --togli --sotto 0.3                                                          (solo i pezzi sotto i 30 cm)
// Il file si riscrive al suo posto. La build poi lo controlla da sola (strumenti/controlla-modelli.mjs, «staccati»).

import { createRequire } from 'node:module';
import { join as unisci } from 'node:path';
import { trovaIsole, descriviIsola, eUnaPezza } from './isole.mjs';

const richiedi = createRequire(unisci(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { compactPrimitive } = richiedi('@gltf-transform/functions');

const argomenti = process.argv.slice(2);
const file = argomenti.find(a => !a.startsWith('--') && argomenti[argomenti.indexOf(a) - 1] !== '--sotto');
const TOGLI = argomenti.includes('--togli');
const SOTTO = argomenti.includes('--sotto') ? Number(argomenti[argomenti.indexOf('--sotto') + 1]) : 0.5;
if (!file || !(SOTTO > 0)) { console.error('uso: node togli-isole.mjs modello.glb [--togli] [--sotto METRI]'); process.exit(1); }

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(file);
let tolti = 0, restano = 0;
for (const nodo of doc.getRoot().listNodes()) {
  const maglia = nodo.getMesh();
  if (!maglia) continue;
  const m = nodo.getWorldMatrix();
  maglia.listPrimitives().forEach((p, quale) => {
    // posizioni in metri nel riferimento del gioco (la matrice del nodo applicata), indici dei triangoli
    const P = p.getAttribute('POSITION'), nv = P.getCount(), v = [0, 0, 0];
    const pos = new Float64Array(nv * 3);
    for (let i = 0; i < nv; i++) {
      P.getElement(i, v);
      pos[i * 3] = m[0] * v[0] + m[4] * v[1] + m[8] * v[2] + m[12];
      pos[i * 3 + 1] = m[1] * v[0] + m[5] * v[1] + m[9] * v[2] + m[13];
      pos[i * 3 + 2] = m[2] * v[0] + m[6] * v[1] + m[10] * v[2] + m[14];
    }
    const I = p.getIndices();
    if (!I) { console.log(`${nodo.getName() || 'nodo'}: maglia senza indici, non la tocco`); return; }
    const ind = I.getArray();
    const isole = trovaIsole(pos, ind);
    const nome = `${nodo.getName() || 'nodo'}${maglia.listPrimitives().length > 1 ? ' #' + quale : ''}`;
    console.log(`${nome}: ${ind.length / 3} triangoli, ${isole.length === 1 ? 'un pezzo solo' : isole.length + ' pezzi'}`);
    if (isole.length === 1) return;
    console.log(`  corpo     ${descriviIsola(isole[0])}`);
    const via = new Uint8Array(ind.length / 3);
    let quanti = 0;
    for (const i of isole.slice(1).sort((a, b) => b.diagonale - a.diagonale)) {
      // una pezza (pelle rifatta sopra un buco da strumenti/togli-moncone.mjs) è staccata ma appoggiata: resta
      if (eUnaPezza(i, isole[0], pos, ind)) { console.log(`  pezza     ${descriviIsola(i)}  (appoggiata sul corpo: resta)`); continue; }
      const piccolo = i.diagonale < SOTTO;
      console.log(`  ${piccolo ? (TOGLI ? 'tolto    ' : 'da toglie') : 'RESTA    '} ${descriviIsola(i)}${piccolo ? '' : `  (più lungo di ${SOTTO} m: guardarlo)`}`);
      if (!piccolo) { restano++; continue; }
      for (const t of i.triangoli) via[t] = 1;
      quanti += i.triangoli.length;
    }
    if (!TOGLI || !quanti) { tolti += TOGLI ? 0 : quanti; return; }
    // gli indici senza i triangoli tolti (stesso tipo di numeri), poi via i vertici rimasti senza triangoli
    const nuovi = new ind.constructor(ind.length - quanti * 3);
    let k = 0;
    for (let t = 0; t < via.length; t++) if (!via[t]) { nuovi[k++] = ind[t * 3]; nuovi[k++] = ind[t * 3 + 1]; nuovi[k++] = ind[t * 3 + 2]; }
    I.setArray(nuovi);
    compactPrimitive(p);
    tolti += quanti;
    console.log(`  ${nome}: ${quanti} triangoli tolti, ne restano ${nuovi.length / 3} (${nv} → ${p.getAttribute('POSITION').getCount()} vertici)`);
  });
}
if (TOGLI && tolti) { await io.write(file, doc); console.log(`scritto ${file} (${tolti} triangoli in meno)`); }
else if (TOGLI) console.log('niente da togliere: il file non cambia');
else if (tolti) console.log(`${tolti} triangoli da togliere: ripetere con --togli`);
if (restano) console.log(`${restano} pezzi staccati più lunghi di ${SOTTO} m restano: se sono resti, ripetere con --sotto più alto`);

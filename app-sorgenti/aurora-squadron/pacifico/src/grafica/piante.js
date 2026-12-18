// Piante vere (6/12, Davide: «non posso continuare a vedere quegli alberi fatti di quattro sfere»): palme, alberi,
// cespugli e rocce dai modelli Meshy low poly di Davide, preparati una volta da strumenti/prepara-piante.mjs in
// modelli/piante.glb. Per ogni specie due forme (la «vicina», qualche centinaio di triangoli, e la «media», un quarto),
// una texture 512 e il colore medio (fa da fondo alle sagome lontane, vedi sagome.js).
// Il file arriva dopo l'avvio, mentre si sta nel menu: fino ad allora restano le forme in codice di terra.js, e il via
// aspetta le piante come aspetta gli aerei (vedi main.js). Se il file non arriva si gioca con le forme in codice.
//
// (15/12) Alberi, cespugli e palme nuovi (pacifico/ALBERI.md, scelti da Davide dopo la prova delle foto): l'albero e il
// cespuglio di «Island Tree 01» di Poly Haven, la palma fatta da noi, tutti a ciuffi su cartoncini con la trasparenza a
// maschera, vento e luce passante (foglie.js); li fa strumenti/prepara-alberi.mjs misto. La roccia resta quella di Meshy.
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { cachePulita } from './cache-vecchia.js';   // (18/12) i modelli aspettano che la memoria vecchia del browser sia pulita
import { materialeFoglie, materialeOmbra } from './foglie.js';

const URL_PIANTE = new URL('../modelli/piante.glb', import.meta.url).href;
export const SPECIE_VERE = ['cesp', 'albero', 'palma', 'roccia'];
// tra un tentativo e l'altro si aspetta sempre di più; dopo l'ultimo restano le piante in codice
const ATTESE_MS = [1500, 4000, 10000, 20000];
const attendi = ms => new Promise(r => setTimeout(r, ms));

let promessa = null;
// risponde con { cesp: { vicina, media, mappa, colore, mat, alfa, ombraMat }, albero, palma, roccia } oppure null.
// alfa: la specie è a ciuffi (materiale a maschera); ombraMat: allora il materiale per l'ombra delle copie
export function caricaPiante() {
  if (!promessa) promessa = (async () => {
    await cachePulita;
    for (let t = 0; ; t++) {
      try {
        const r = await fetch(URL_PIANTE, { credentials: 'same-origin' });
        if (!r.ok) throw new Error(`HTTP ${r.status}`);
        const gltf = await new GLTFLoader().parseAsync(await r.arrayBuffer(), '');
        const forme = leggi(gltf);
        if (!forme) throw new SyntaxError('piante.glb senza tutte le specie');
        return forme;
      } catch (e) {
        console.warn(`piante vere non arrivate (tentativo ${t + 1}):`, e && e.message ? e.message : e);
        // un file rotto non si aggiusta riprovando
        if (t >= ATTESE_MS.length || e instanceof SyntaxError) return null;
        await attendi(ATTESE_MS[t]);
      }
    }
  })();
  return promessa;
}

function leggi(gltf) {
  const maglie = {};
  gltf.scene.traverse(o => { if (o.isMesh) maglie[o.name] = o; });
  const forme = {};
  for (const n of SPECIE_VERE) {
    const v = maglie[n], m = maglie[n + '-media'];
    if (!v || !v.material.map) return null;
    const mappa = v.material.map;
    mappa.anisotropy = 4;
    // a ciuffi (dal 15/12 albero, cespuglio e palma): il GLB dice alphaMode MASK, GLTFLoader ne fa un alphaTest
    const alfa = v.material.alphaTest > 0;
    // le palme hanno le fronde a foglio (si vedono da sotto e da sopra); cespugli e chiome dell'albero hanno qualche buco
    // dopo la riduzione: doppia faccia anche lì. Le rocce sono chiuse
    const mat = alfa ? materialeFoglie(mappa, !!v.geometry.attributes.color)
      : new THREE.MeshLambertMaterial({ map: mappa, side: n === 'roccia' ? THREE.FrontSide : THREE.DoubleSide });
    const colore = new THREE.Color();
    if (Array.isArray(v.userData.colore)) colore.fromArray(v.userData.colore); else colore.set('#4a5a30');
    for (const g of [v.geometry, m && m.geometry]) if (g) { g.computeBoundingBox(); g.computeBoundingSphere(); }
    forme[n] = { vicina: v.geometry, media: m ? m.geometry : null, mappa, colore, mat, alfa, ombraMat: alfa ? materialeOmbra(mappa) : null };
  }
  return forme;
}

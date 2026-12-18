// Aurora Squadron: Pacific 1942 — A6M ZERO TSU-46: toglie dal file grezzo di Meshy le pale ferme dell'elica (brune) PER COLORE e non per
// posizione, prima di prepara-caccia.mjs. Il modello ha il bordo della cappottatura che arriva fra le pale (a z −4,85 le pale partono da
// r 0,6 e la cappottatura arriva a r 0,55-0,7): una finestra per posizione (`preparazione.pale`) mangia anche il labbro nero della cappottatura.
// Le pale sono l'unica cosa bruna del muso: si toglie ogni triangolo i cui tre vertici hanno il colore della texture bruno (r > g + 18 e
// r > b + 25) e che sta nel muso (x del file < −0,69, cioè z del gioco < −4,36). Il resto del file non cambia (stessi vertici e texture): le
// misure della posa (apertura, centro del riquadro) restano quelle di prima, perché l'estensione in z la danno spinner e coda.
// Uso (dalla cartella pacifico/, librerie come prepara-caccia.mjs):
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/a6m46-togli-pale.mjs /tmp/grezzi/zero-top-down.glb /tmp/a6m46/senza-pale.glb
import { createRequire } from 'node:module';
import { join } from 'node:path';
const richiedi = createRequire(join(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { prune } = richiedi('@gltf-transform/functions');
const sharp = richiedi('sharp');

const [entrata, uscita] = process.argv.slice(2);
if (!entrata || !uscita) { console.error('uso: node a6m46-togli-pale.mjs grezzo.glb senza-pale.glb'); process.exit(1); }
const XMUSO = -0.69;   // file grezzo: muso verso −x; x·scala (6,32) = −4,36 m nel gioco
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(entrata);
const prim = doc.getRoot().listMeshes()[0].listPrimitives()[0];
const P = prim.getAttribute('POSITION'), UV = prim.getAttribute('TEXCOORD_0'), I = prim.getIndices().getArray();
const tx = prim.getMaterial().getBaseColorTexture();
const tex = await sharp(Buffer.from(tx.getImage()), { limitInputPixels: false }).removeAlpha().raw().toBuffer({ resolveWithObject: true });
const { width: w, height: h } = tex.info;
const bruno = i => {
  const u = UV.getElement(i, [0, 0]);
  const x = Math.min(w - 1, Math.max(0, Math.floor((u[0] - Math.floor(u[0])) * w))), y = Math.min(h - 1, Math.max(0, Math.floor((u[1] - Math.floor(u[1])) * h)));
  const o = (y * w + x) * 3, r = tex.data[o], g = tex.data[o + 1], b = tex.data[o + 2];
  return r > g + 18 && r > b + 25;
};
const nuovi = [];
let tolti = 0;
for (let t = 0; t < I.length; t += 3) {
  const a = I[t], b = I[t + 1], c = I[t + 2];
  const xm = (P.getElement(a, [0, 0, 0])[0] + P.getElement(b, [0, 0, 0])[0] + P.getElement(c, [0, 0, 0])[0]) / 3;
  if (xm < XMUSO && bruno(a) && bruno(b) && bruno(c)) { tolti++; continue; }
  nuovi.push(a, b, c);
}
prim.getIndices().setArray(new Uint32Array(nuovi));
await doc.transform(prune());
await io.write(uscita, doc);
console.log(`pale tolte per colore: ${tolti} triangoli su ${I.length / 3}; scritto ${uscita}`);

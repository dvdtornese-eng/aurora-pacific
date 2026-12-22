// Prepara per Godot un .glb del gioco web:  node converti-glb.mjs <cartella-gltf-transform> <entra.glb> <esce.glb>
// Godot 4.8 non legge KHR_mesh_quantization (si toglie con dequantize) e non calcola da sé le normali che mancano.
// La mesh «lod» (la copia da lontano che il gioco web porta nello stesso file) si toglie: l'hangar guarda da vicino.
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const [gt, entra, esce] = process.argv.slice(2);
if (!esce) { console.error('uso: converti-glb.mjs <cartella-gltf-transform> <entra.glb> <esce.glb>'); process.exit(2); }
const modulo = n => import(pathToFileURL(path.join(gt, 'node_modules/@gltf-transform', n, 'dist/index.js')));
const { NodeIO } = await modulo('core');
const { ALL_EXTENSIONS } = await modulo('extensions');
const { dequantize, normals, prune } = await modulo('functions');

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(entra);
for (const n of doc.getRoot().listNodes()) if (n.getName() === 'lod') n.dispose();
const passi = [prune(), dequantize()];
if (doc.getRoot().listMeshes().some(m => m.listPrimitives().some(p => !p.getAttribute('NORMAL')))) passi.push(normals());
await doc.transform(...passi);
await io.write(esce, doc);

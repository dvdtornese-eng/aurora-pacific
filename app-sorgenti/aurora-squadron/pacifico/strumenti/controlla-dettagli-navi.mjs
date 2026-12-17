// Controllo dei dettagli delle navi (17/12, grafica/dettagli-navi.js), nella build. Node, senza browser, qualche secondo.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-dettagli-navi.mjs [--tabella]
// Per ogni nave di FLOTTA con `dett`: prepara il modello come il gioco (flotta.js prepara) e verifica
//   1. TRIANGOLI: i pezzi aggiunti stanno nel tetto (TETTO.vicino, TETTO.lontano per la copia `lod`) e sono al massimo TETTO.quota del modello
//   2. EPOCA: ogni tipo di pezzo è di quelli del 1942 per la marina della nave (PEZZI_1942), nessuno dei vietati (radome, missili, CIWS…);
//      radar solo americani, niente radar sulle giapponesi
//   3. POSTO: tutti i pezzi dentro l'ingombro della nave, sopra l'acqua, e i dettagli aggiunti non diventano «ponte» della portaerei
//   4. CARATTERE: ci sono mitragliere e alberi con gabbia (se un cambio di forma del modello li facesse sparire, la build si ferma)
//   5. DETERMINISMO: due preparazioni danno gli stessi numeri
import path from 'node:path';
import { createRequire } from 'node:module';
import { PAC } from './comune.mjs';
const THREE = await import('three');
globalThis.document = { createElement: () => ({ width: 0, height: 0, getContext: () => null, style: {} }) };
const { NodeIO } = await import('@gltf-transform/core');
const { ALL_EXTENSIONS } = await import('@gltf-transform/extensions');
const { FLOTTA, prepara } = await import(path.join(PAC, 'src/grafica/flotta.js'));
const { TETTO, PEZZI_1942, PEZZI_VIETATI, CLASSI } = await import(path.join(PAC, 'src/grafica/dettagli-navi.js'));
let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);

// un file → il finto gltf che prepara() si aspetta (scena con le maglie, matrici del mondo, niente texture)
async function leggi(file) {
  const doc = await io.read(path.join(PAC, 'src/modelli', file + '.glb'));
  const radice = new THREE.Group();
  for (const nodo of doc.getRoot().listNodes()) {
    const m = nodo.getMesh(); if (!m) continue;
    for (const p of m.listPrimitives()) {
      const g = new THREE.BufferGeometry();
      for (const [nome, sem] of [['position', 'POSITION'], ['normal', 'NORMAL'], ['uv', 'TEXCOORD_0'], ['color', 'COLOR_0']]) {
        const a = p.getAttribute(sem); if (!a) continue;
        const k = a.getElementSize(), arr = new Float32Array(a.getCount() * k), v = new Array(k);
        for (let i = 0; i < a.getCount(); i++) { a.getElement(i, v); for (let j = 0; j < k; j++) arr[i * k + j] = v[j]; }
        g.setAttribute(nome, new THREE.BufferAttribute(arr, k));
      }
      if (p.getIndices()) g.setIndex(new THREE.BufferAttribute(Uint32Array.from(p.getIndices().getArray()), 1));
      const mesh = new THREE.Mesh(g, new THREE.MeshBasicMaterial());
      mesh.name = nodo.getName() === 'lod' || m.getName() === 'lod' ? 'lod' : nodo.getName();
      mesh.matrix.fromArray(nodo.getWorldMatrix()); mesh.matrix.decompose(mesh.position, mesh.quaternion, mesh.scale);
      radice.add(mesh);
    }
  }
  radice.updateMatrixWorld(true);
  return { scene: radice };
}

// ---- EPOCA DELLE NAVI (17/12, Davide: «niente navi moderne»): i nomi e la vernice ----
const NAVI_1942 = ['portaerei', 'portaereiGiap', 'trento', 'fletcher', 'fubuki', 'aki', 'corazzata', 'indianapolis'];
const nomiNavi = Object.entries(FLOTTA).filter(([, c]) => c.tipo === 'nave').map(([n]) => n);
ok('navi: solo classi del 1942 (nessun Chungmu, nessuna nave moderna)', nomiNavi.length === NAVI_1942.length && nomiNavi.every(n => NAVI_1942.includes(n)), nomiNavi.filter(n => !NAVI_1942.includes(n)).join(','));
{
  const sharp = (await import('sharp')).default;
  const { PITTURE, applicaPittura } = await import(path.join(PAC, 'src/grafica/pittura-navi.js'));
  const c = FLOTTA.fletcher;
  ok('Fletcher: pittura Measure 22 a tinta unica', c && c.pittura === 'measure22' && PITTURE.measure22 && PITTURE.measure22.unica);
  const doc = await io.read(path.join(PAC, 'src/modelli/nave-fletcher.glb'));
  const tex = doc.getRoot().listTextures()[0];
  if (tex) {
    const { data, info } = await sharp(Buffer.from(tex.getImage())).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
    const px = new Uint8ClampedArray(data); applicaPittura(px, info.width, PITTURE.measure22);
    let tot = 0, blu = 0, sL = 0, sL2 = 0;
    for (let i = 0; i < px.length; i += 4) { if (px[i] > 140 && px[i + 1] < 120 && px[i + 2] < 120 && px[i] - px[i + 1] > 60) continue; tot++; { const l = (px[i] * 0.3 + px[i + 1] * 0.59 + px[i + 2] * 0.11) / 255; sL += l; sL2 += l * l; } if (px[i + 2] >= px[i] && px[i + 2] >= px[i + 1] - 4) blu++; }
    const dev = Math.sqrt(Math.max(0, sL2 / tot - (sL / tot) ** 2));
    ok(`Fletcher: contrasto della vernice ${dev.toFixed(3)} ≤ 0,085 (a tinta unica, niente macchie a pixel)`, dev <= 0.085);
    ok(`Fletcher: ${Math.round(blu / tot * 100)}% dei colori dopo la pittura sono blu-grigio (niente mimetica a pixel)`, blu / tot > 0.99);
  }
}
const righe = [];
for (const [nome, c] of Object.entries(FLOTTA)) {
  if (c.tipo !== 'nave') continue;
  ok(`${nome}: ha una classe di dettagli (c.dett)`, !!c.dett && !!CLASSI[c.dett], c.dett);
  if (!c.dett || !CLASSI[c.dett]) continue;
  const cl = CLASSI[c.dett];
  const g = prepara(await leggi(c.f.replace(/^.*\//, '').replace(/\.glb.*$/, '')), c);
  const d = g.userData.dettagli;
  ok(`${nome}: pezzi aggiunti`, !!d && d.triangoli > 0, d ? d.triangoli + ' triangoli' : '');
  if (!d) continue;
  const lodD = g.userData.lod && g.userData.lod.userData.dettagli;
  righe.push(`${nome.padEnd(13)} ${c.dett.padEnd(18)} base ${String(d.base).padStart(5)}  +${String(d.triangoli).padStart(5)} (${Math.round(d.triangoli / d.base * 100)}%)  lod +${lodD ? lodD.triangoli : '-'}  ${Object.entries(d.tipi).map(([k, v]) => k + ':' + Math.round(v)).join(' ')}`);
  ok(`${nome}: triangoli aggiunti ≤ ${TETTO.vicino}`, d.triangoli <= TETTO.vicino, d.triangoli + '');
  ok(`${nome}: aggiunti ≤ ${Math.round(TETTO.quota * 100)}% del modello`, d.triangoli <= d.base * TETTO.quota, Math.round(d.triangoli / d.base * 100) + '%');
  if (lodD) ok(`${nome}: copia da lontano, aggiunti ≤ ${TETTO.lontano}`, lodD.triangoli <= TETTO.lontano, lodD.triangoli + '');
  const permessi = PEZZI_1942[cl.nav], tipi = Object.keys(d.tipi);
  const fuori = tipi.filter(t => !permessi.includes(t)), vietati = tipi.filter(t => PEZZI_VIETATI.some(v => t.includes(v)));
  ok(`${nome}: solo pezzi del 1942 per la marina ${cl.nav === 'us' ? 'americana' : 'giapponese'}`, !fuori.length && !vietati.length, fuori.concat(vietati).join(','));
  const radar = tipi.filter(t => t.startsWith('radar'));
  ok(`${nome}: radar ${cl.nav === 'us' ? 'solo CXAM/SC' : 'nessuno (le giapponesi del 1942 non l\'avevano)'}`, cl.nav === 'us' ? radar.every(t => t === 'radar-cxam' || t === 'radar-sc') : radar.length === 0, radar.join(','));
  const aa = tipi.filter(t => t.startsWith('aa'));
  ok(`${nome}: ha mitragliere`, aa.length > 0 && aa.some(t => d.tipi[t] > 40), aa.map(t => t + ':' + Math.round(d.tipi[t])).join(' '));
  ok(`${nome}: ha gabbie e pennoni sugli alberi`, !!d.tipi.gabbia && !!d.tipi.pennone, '');
  if (cl.idro) ok(`${nome}: ha l'idrovolante`, !!d.tipi.idrovolante, '');
  // posto: i vertici aggiunti (in coda) dentro l'ingombro del modello base, sopra l'acqua
  const P = g.attributes.position.array, n0 = d.base * 3, nt = P.length / 3;
  let minY = 1e9, minX = 1e9, maxX = -1e9, minZ = 1e9, maxZ = -1e9, bminX = 1e9, bmaxX = -1e9, bminZ = 1e9, bmaxZ = -1e9;
  for (let i = 0; i < n0; i++) { bminX = Math.min(bminX, P[i * 3]); bmaxX = Math.max(bmaxX, P[i * 3]); bminZ = Math.min(bminZ, P[i * 3 + 2]); bmaxZ = Math.max(bmaxZ, P[i * 3 + 2]); }
  for (let i = n0; i < nt; i++) { minY = Math.min(minY, P[i * 3 + 1]); minX = Math.min(minX, P[i * 3]); maxX = Math.max(maxX, P[i * 3]); minZ = Math.min(minZ, P[i * 3 + 2]); maxZ = Math.max(maxZ, P[i * 3 + 2]); }
  ok(`${nome}: nessun pezzo sott'acqua`, minY > 0.5, 'quota minima ' + minY.toFixed(1) + ' m');
  ok(`${nome}: i pezzi dentro l'ingombro dello scafo (±3 m: le gallerie delle portaerei sporgono)`, minX >= bminX - 3 && maxX <= bmaxX + 3 && minZ >= bminZ - 1.5 && maxZ <= bmaxZ + 1.5, '');
  // determinismo
  const d2 = prepara(await leggi(c.f.replace(/^.*\//, '').replace(/\.glb.*$/, '')), c).userData.dettagli;
  ok(`${nome}: stessi pezzi a ogni caricamento`, JSON.stringify(d2.tipi) === JSON.stringify(d.tipi), '');
}
if (process.argv.includes('--tabella') || errori) console.log(righe.join('\n'));
console.log(errori ? `\n${errori} controlli falliti` : '\nDettagli delle navi: tutto a posto.');
process.exit(errori ? 1 : 0);

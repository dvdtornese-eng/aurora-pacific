// Le sagome dall'alto degli aerei pilotabili (12/12, piano del grande aggiornamento, W2): servono alla fila
// «SELECT YOUR AIRCRAFT» sopra FLY. Si disegnano dai modelli veri del gioco (vista dall'alto, ortografica, muso in su),
// in bianco su trasparente, e si scrivono in src/menu/sagome.css come maschere (mask-image) dentro il foglio di stile:
// nessuna richiesta in più, e prendono il colore del pulsante come le icone di crea-icone.mjs.
//   node strumenti/crea-sagome.mjs        (serve Playwright col suo Chromium; scrive src/menu/sagome.css)
// Si rifà quando cambia il modello di un aereo pilotabile o se ne aggiunge uno (la lista viene dal registro, src/aerei/).
import { writeFileSync } from 'node:fs';
import { dirname, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';
import { createServer } from 'vite';
import { lanciaBrowser } from './comune.mjs';
import sharp from 'sharp';
import { AEREI_GIOCO } from '../src/aerei/index.js';

const qui = dirname(fileURLToPath(import.meta.url));
const gioco = resolve(qui, '..');
const require = createRequire(import.meta.url);

// gli aerei pilotabili, dal registro (src/aerei/, 12/12 W1): il modello del giocatore e il giro per avere il muso in su
// nella foto dall'alto (gradi, in senso orario, sagoma.giro nella scheda; GIRO_<ID>=… lo prova senza toccarla: si
// controlla guardando il file scritto)
const AEREI = Object.fromEntries(AEREI_GIOCO.map(s => [s.id, {
  file: relative(gioco, fileURLToPath(s.modello.file)),
  giro: Number(process.env['GIRO_' + s.id.toUpperCase()] ?? s.sagoma.giro),
}]));
const LATO = 160;   // pixel della foto; la maschera si rimpicciolisce nel CSS

const server = await createServer({ root: gioco, configFile: false, logLevel: 'error', server: { port: 0, host: '127.0.0.1' } });
await server.listen();
const base = server.resolvedUrls.local[0];
const browser = await lanciaBrowser({ args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const pagina = await browser.newPage({ viewport: { width: LATO, height: LATO } });
await pagina.goto(`${base}index.html`, { waitUntil: 'commit' });
await pagina.setContent('<!doctype html><body></body>');
const tre = '/@fs' + require.resolve('three').replace(/\/build\/three\.cjs$/, '');
const foto = {};
for (const [id, a] of Object.entries(AEREI)) {
  foto[id] = await pagina.evaluate(async ({ url, tre, lato }) => {
    const THREE = await import(`${tre}/build/three.module.js`);
    const { GLTFLoader } = await import(`${tre}/examples/jsm/loaders/GLTFLoader.js`);
    const { MeshoptDecoder } = await import(`${tre}/examples/jsm/libs/meshopt_decoder.module.js`);
    const l = new GLTFLoader(); l.setMeshoptDecoder(MeshoptDecoder);
    const g = await l.loadAsync(url);
    const scena = new THREE.Scene(), bianco = new THREE.MeshBasicMaterial({ color: 0xffffff, side: THREE.DoubleSide });
    g.scene.traverse(o => { if (o.isMesh) o.material = bianco; });
    scena.add(g.scene);
    g.scene.updateMatrixWorld(true);
    const box = new THREE.Box3().setFromObject(g.scene), c = box.getCenter(new THREE.Vector3()), d = box.getSize(new THREE.Vector3());
    const m = Math.max(d.x, d.z) * 0.52;
    const cam = new THREE.OrthographicCamera(-m, m, m, -m, 0.1, d.y * 4 + 10);
    cam.position.set(c.x, box.max.y + 5, c.z); cam.up.set(0, 0, -1); cam.lookAt(c.x, c.y, c.z);
    const r = new THREE.WebGLRenderer({ alpha: true, antialias: true, preserveDrawingBuffer: true });
    r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x000000, 0);
    r.render(scena, cam);
    const url2 = r.domElement.toDataURL('image/png');
    r.dispose();
    return { png: url2, misure: [d.x, d.y, d.z].map(v => +v.toFixed(2)) };
  }, { url: `${base}${a.file}`, tre, lato: LATO });
}
await browser.close();
await server.close();

let css = '/* Generato da strumenti/crea-sagome.mjs: non si modifica a mano. Le sagome dall\'alto degli aerei pilotabili. */\n';
for (const [id, f] of Object.entries(foto)) {
  let img = sharp(Buffer.from(f.png.split(',')[1], 'base64'));
  if (AEREI[id].giro) img = sharp(await img.rotate(AEREI[id].giro).png().toBuffer());
  // solo l'alfa conta (maschera): webp senza perdite, piccolo
  const buf = await img.resize(96, 96, { fit: 'contain', background: { r: 0, g: 0, b: 0, alpha: 0 } }).webp({ lossless: true, effort: 6 }).toBuffer();
  if (process.env.FOTO) writeFileSync(`${process.env.FOTO}/sagoma-${id}.webp`, buf);
  css += `:root{--sagoma-${id}:url("data:image/webp;base64,${buf.toString('base64')}")}\n`;
  css += `[data-sagoma="${id}"]{--sagoma:var(--sagoma-${id})}\n`;
  console.log(id, 'misure', f.misure.join(' × '), 'm,', buf.length, 'byte');
}
writeFileSync(resolve(gioco, 'src/menu/sagome.css'), css);
console.log('scritto src/menu/sagome.css');

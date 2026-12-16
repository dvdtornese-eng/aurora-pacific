// Aurora Squadron: Pacific 1942 — la parte di strumenti/prepara-alberi.mjs che gira nel browser (Chromium senza schermo,
// three.js della scheda video finta). Fa tre lavori che a Node mancano:
//   - rami(): la struttura di un albero o di un cespuglio da EZ-Tree (libreria MIT di Daniel Greenheck): i rami come
//     maglia di tubi e, al posto delle foglie, il punto e la direzione di ogni foglia (le foglie vere le fa prepara-alberi
//     con i ciuffi su cartoncino);
//   - atlante(): l'immagine di una specie, 1024 × 1024 con la trasparenza: i ciuffi di foglie (fotografati dalle foglie
//     Poly Haven, o disegnati qui: aghi di Casuarina, rosette di naupaka, fronde di palma) e la corteccia;
//   - i pixel escono crudi (RGBA, non premoltiplicati): il colore sotto il trasparente lo allarga prepara-alberi.
// Si carica con import() dalla pagina vuota che apre prepara-alberi.mjs.
import * as THREE from 'three';
import { materialeFoglie } from '../src/grafica/foglie.js';

// numeri a caso ripetibili (mulberry32)
function casuale(seme) {
  let a = seme >>> 0;
  return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

// ---------------------------------------------------------------- EZ-Tree
// opzioni: il JSON delle opzioni di EZ-Tree (come i suoi preset). url: dove sta src/lib/tree.js di EZ-Tree
export async function rami(url, opzioni) {
  const { Tree } = await import(/* @vite-ignore */ url);
  const albero = new Tree();
  const foglie = [], livelli = [];
  // le foglie non servono come quadrati: basta dove nascono e verso dove vanno
  albero.generateLeaf = (o, e) => {
    const d = new THREE.Vector3(0, 1, 0).applyEuler(new THREE.Euler(e.x, e.y, e.z, e.order));
    foglie.push(o.x, o.y, o.z, d.x, d.y, d.z);
  };
  // il livello di ogni vertice dei rami (0 il tronco): la forma media tiene solo i rami grossi
  const genera = albero.generateBranch.bind(albero);
  albero.generateBranch = b => {
    const prima = albero.branches.verts.length / 3;
    genera(b);
    for (let i = prima; i < albero.branches.verts.length / 3; i++) livelli[i] = b.level;
  };
  albero.loadFromJson(opzioni);
  const R = albero.branches;
  // il raggio di ogni vertice: distanza dal centro del suo anello (i vertici di un anello sono consecutivi)
  return { pos: R.verts, nor: R.normals, idx: R.indices, liv: livelli, foglie };
}

// ---------------------------------------------------------------- foglie Poly Haven
let PH = null;
// d: { bin, diff, alfa, pos: {offset, count}, uv: {offset}, nor: {offset}, idx: {offset, count, tipo} } (accessori glTF)
async function caricaPH(d) {
  if (PH) return PH;
  const bin = await (await fetch(d.bin)).arrayBuffer();
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(bin, d.pos.offset, d.pos.count * 3), 3));
  g.setAttribute('normal', new THREE.BufferAttribute(new Float32Array(bin, d.nor.offset, d.pos.count * 3), 3));
  g.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(bin, d.uv.offset, d.pos.count * 2), 2));
  const I = d.idx.tipo === 5125 ? Uint32Array : Uint16Array;
  g.setIndex(new THREE.BufferAttribute(new I(bin, d.idx.offset, d.idx.count), 1));
  const carica = async u => {
    const t = await new THREE.TextureLoader().loadAsync(u);
    t.flipY = false; t.colorSpace = THREE.NoColorSpace; t.anisotropy = 8;
    return t;
  };
  const [diff, alfa] = await Promise.all([carica(d.diff), carica(d.alfa)]);
  PH = { g, diff, alfa };
  return PH;
}

// un renderer solo, 512 × 512, che scrive i colori così come sono (niente conversioni) e l'alfa vera
let R3 = null;
function renderer() {
  if (R3) return R3;
  const tela = document.createElement('canvas');
  tela.width = tela.height = 512;
  R3 = new THREE.WebGLRenderer({ canvas: tela, antialias: true, alpha: true, premultipliedAlpha: false, preserveDrawingBuffer: true });
  R3.outputColorSpace = THREE.LinearSRGBColorSpace;
  R3.setClearColor(0x000000, 0);
  return R3;
}

// un ciuffo di foglie Poly Haven: tutte le foglie dentro la sfera (centro, raggio) fotografate dalla direzione `vista`.
// Le foglie dietro e quelle verso il centro un po' più scure (l'ombra dentro la chioma)
function ciuffoPH(ph, centro, raggio, vista, su) {
  const r = renderer();
  const C = new THREE.Vector3(...centro), D = new THREE.Vector3(...vista).normalize();
  const mat = new THREE.ShaderMaterial({
    side: THREE.DoubleSide,
    uniforms: { mappa: { value: ph.diff }, alfa: { value: ph.alfa }, centro: { value: C }, raggio: { value: raggio }, verso: { value: D } },
    vertexShader: /* glsl */`
      varying vec2 vUv; varying vec3 vP; varying vec3 vN;
      void main() { vUv = uv; vP = position; vN = normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`,
    fragmentShader: /* glsl */`
      uniform sampler2D mappa, alfa; uniform vec3 centro, verso; uniform float raggio;
      varying vec2 vUv; varying vec3 vP; varying vec3 vN;
      void main() {
        if (texture2D(alfa, vUv).r < 0.5) discard;
        vec3 q = (vP - centro) / raggio;
        float d = length(q);
        if (d > 1.0) discard;
        float davanti = dot(q, verso);   // -1 dietro, +1 davanti
        float ao = mix(0.5, 1.0, clamp(0.55 + 0.45 * davanti + 0.25 * d, 0.0, 1.0));
        float luce = 0.78 + 0.22 * abs(dot(normalize(vN), verso));
        gl_FragColor = vec4(texture2D(mappa, vUv).rgb * ao * luce, 1.0);
      }`,
  });
  const scena = new THREE.Scene(), maglia = new THREE.Mesh(ph.g, mat);
  maglia.frustumCulled = false;
  scena.add(maglia);
  const cam = new THREE.OrthographicCamera(-raggio, raggio, raggio, -raggio, raggio, raggio * 3);
  cam.position.copy(C).addScaledVector(D, raggio * 2);
  cam.up.set(...(su || [0, 1, 0]));
  cam.lookAt(C);
  r.setRenderTarget(null);
  r.clear();
  r.render(scena, cam);
  mat.dispose();
  return r.domElement;
}

// ---------------------------------------------------------------- disegni
const hsl = (h, s, l, a = 1) => `hsla(${h}, ${s}%, ${l}%, ${a})`;

// Casuarina: rametti grigio-verdi sottili come aghi che pendono a ciuffi da un rametto più scuro
function ciuffoCasuarina(ctx, x, y, w, h, caso) {
  ctx.save(); ctx.translate(x, y); ctx.lineCap = 'round';
  const cx = w / 2, cy = h * 0.3, steli = 7 + Math.floor(caso() * 4);
  // dietro prima, più scuri; davanti dopo, più chiari
  for (let s = 0; s < steli; s++) {
    const fondo = s / steli;
    const a = -Math.PI * (0.05 + 0.9 * caso()), lung = w * (0.22 + caso() * 0.18);
    const x0 = cx + (caso() - 0.5) * w * 0.25, y0 = cy + (caso() - 0.5) * h * 0.2;
    const x1 = x0 + Math.cos(a) * lung * 1.1, y1 = y0 - Math.sin(a) * lung * 0.35 + lung * 0.25;
    ctx.strokeStyle = hsl(28, 14, 26 + fondo * 10); ctx.lineWidth = 1.1;
    ctx.beginPath(); ctx.moveTo(x0, y0); ctx.quadraticCurveTo((x0 + x1) / 2, Math.min(y0, y1) - lung * 0.1, x1, y1); ctx.stroke();
    const aghi = 22 + Math.floor(caso() * 16);
    for (let i = 0; i < aghi; i++) {
      const t = i / aghi, px = x0 + (x1 - x0) * t, py = y0 + (y1 - y0) * t - Math.sin(t * Math.PI) * lung * 0.1;
      const l = h * (0.14 + caso() * 0.3) * (0.6 + 0.4 * Math.sin(t * Math.PI));
      const piega = (caso() - 0.5) * l * 0.5 + (x1 > x0 ? 1 : -1) * l * 0.15;
      const luce = 26 + fondo * 14 + caso() * 10;
      ctx.strokeStyle = hsl(84 + caso() * 26, 14 + caso() * 14, luce, 0.95);
      ctx.lineWidth = 0.7 + caso() * 0.6;
      ctx.beginPath(); ctx.moveTo(px, py);
      ctx.quadraticCurveTo(px + piega * 0.3, py + l * 0.5, px + piega, py + l);
      ctx.stroke();
    }
  }
  ctx.restore();
}

// naupaka (Scaevola taccada): rosette di foglie a spatola, carnose, verde chiaro lucido, in cima ai rametti
function ciuffoNaupaka(ctx, x, y, w, h, caso) {
  ctx.save(); ctx.translate(x, y);
  const rosette = 6 + Math.floor(caso() * 3);
  for (let r = 0; r < rosette; r++) {
    const fondo = r / rosette;
    const ang = caso() * Math.PI * 2, dist = Math.sqrt(caso()) * w * 0.27;
    const cx = w / 2 + Math.cos(ang) * dist, cy = h / 2 + Math.sin(ang) * dist * 0.9;
    const n = 9 + Math.floor(caso() * 5), giro = caso() * Math.PI * 2;
    for (let i = 0; i < n; i++) {
      const a = giro + (i / n) * Math.PI * 2 + (caso() - 0.5) * 0.4;
      const L = w * (0.1 + caso() * 0.07), W = L * (0.36 + caso() * 0.1);
      ctx.save(); ctx.translate(cx, cy); ctx.rotate(a);
      // la spatola: stretta alla base, larga e tonda in cima
      ctx.beginPath(); ctx.moveTo(0, 0);
      ctx.bezierCurveTo(L * 0.4, W * 0.15, L * 0.55, W * 0.55, L * 0.85, W * 0.5);
      ctx.bezierCurveTo(L * 1.08, W * 0.42, L * 1.08, -W * 0.42, L * 0.85, -W * 0.5);
      ctx.bezierCurveTo(L * 0.55, -W * 0.55, L * 0.4, -W * 0.15, 0, 0);
      const luce = 30 + fondo * 12 + caso() * 8;
      const gr = ctx.createLinearGradient(0, 0, L, 0);
      gr.addColorStop(0, hsl(72, 45, luce + 10)); gr.addColorStop(1, hsl(92 + caso() * 10, 48, luce));
      ctx.fillStyle = gr; ctx.fill();
      // nervatura e lucido
      ctx.strokeStyle = hsl(70, 40, luce + 18, 0.6); ctx.lineWidth = 0.8;
      ctx.beginPath(); ctx.moveTo(L * 0.05, 0); ctx.lineTo(L * 0.85, 0); ctx.stroke();
      ctx.fillStyle = 'rgba(255,255,240,0.12)';
      ctx.beginPath(); ctx.ellipse(L * 0.62, -W * 0.18, L * 0.18, W * 0.12, 0, 0, Math.PI * 2); ctx.fill();
      ctx.restore();
    }
  }
  ctx.restore();
}

// mezza fronda di palma da cocco: la nervatura (rachide) lungo il bordo alto, le foglioline che scendono inclinate
// verso la punta, lunghe in mezzo e corte alla base e in cima. secca: marrone grigio
function frondaPalma(ctx, x, y, w, h, caso, secca) {
  ctx.save(); ctx.translate(x, y); ctx.lineCap = 'round';
  const rach = h * 0.06;
  const passo = 7.5;
  for (let px = w * 0.04; px < w * 0.985; px += passo * (0.8 + caso() * 0.5)) {
    const t = px / w;
    if (caso() < 0.06) continue;   // qualche buco: le fronde vere sono strappate dal vento
    const L = h * 0.9 * Math.pow(Math.sin(Math.PI * Math.min(1, t * 1.05)), 0.55) * (0.85 + caso() * 0.15);
    if (L < 4) continue;
    const a = (52 + caso() * 14) * Math.PI / 180;   // dalla nervatura verso la punta
    const ex = px + Math.cos(a) * L * 0.85, ey = rach + Math.sin(a) * L;
    const luce = secca ? 30 + caso() * 14 : 24 + caso() * 14 + t * 6;
    ctx.fillStyle = secca ? hsl(32 + caso() * 8, 26, luce) : hsl(78 + caso() * 16, 42 + caso() * 12, luce);
    // fogliolina: lancia stretta un po' curva
    const lg = 2.6 + caso() * 1.2;
    ctx.beginPath(); ctx.moveTo(px - lg, rach);
    ctx.quadraticCurveTo(px + (ex - px) * 0.45 - lg, rach + (ey - rach) * 0.55, ex, ey);
    ctx.quadraticCurveTo(px + (ex - px) * 0.55 + lg, rach + (ey - rach) * 0.45, px + lg, rach);
    ctx.closePath(); ctx.fill();
    if (!secca && caso() < 0.35) {   // punte ingiallite
      ctx.strokeStyle = hsl(52, 45, 42, 0.5); ctx.lineWidth = 1.2;
      ctx.beginPath(); ctx.moveTo(px + (ex - px) * 0.85, rach + (ey - rach) * 0.85); ctx.lineTo(ex, ey); ctx.stroke();
    }
  }
  // la rachide sopra le foglioline
  ctx.strokeStyle = secca ? hsl(34, 20, 32) : hsl(50, 26, 30);
  ctx.lineWidth = 3;
  ctx.beginPath(); ctx.moveTo(0, rach); ctx.lineTo(w, rach); ctx.stroke();
  ctx.restore();
}

// il tronco della palma da cocco: grigio bruno, con gli anelli lasciati dalle fronde cadute (lungo la x = l'altezza)
function troncoPalma(ctx, x, y, w, h, caso) {
  ctx.save(); ctx.translate(x, y);
  const gr = ctx.createLinearGradient(0, 0, w, 0);
  // (15/12, scelta del misto) più chiaro: col sole alto il tronco in piedi prende poca luce e in gioco veniva quasi nero.
  // Un grigio-bruno chiaro, come i tronchi veri delle palme da cocco
  gr.addColorStop(0, hsl(32, 14, 62)); gr.addColorStop(0.7, hsl(34, 12, 72)); gr.addColorStop(1, hsl(36, 15, 66));
  ctx.fillStyle = gr; ctx.fillRect(0, 0, w, h);
  for (let i = 0; i < 2600; i++) {   // grana
    ctx.fillStyle = hsl(30, 10, 50 + caso() * 32, 0.25);
    ctx.fillRect(caso() * w, caso() * h, 1 + caso() * 3, 1);
  }
  for (let px = 4; px < w; px += 11 + caso() * 6) {   // anelli
    ctx.strokeStyle = hsl(28, 14, 42 + caso() * 8, 0.7); ctx.lineWidth = 1.5 + caso() * 1.5;
    ctx.beginPath(); ctx.moveTo(px, 0);
    for (let py = 0; py <= h; py += 16) ctx.lineTo(px + (caso() - 0.5) * 3, py);
    ctx.stroke();
  }
  ctx.restore();
}

async function immagine(url) {
  const i = new Image();
  i.src = url;
  await i.decode();
  return i;
}

// ---------------------------------------------------------------- l'atlante di una specie
// spec: { lato, seme, ph?: (accessori, vedi caricaPH), pezzi: [{ x, y, w, h, tipo, ... }] }
//   tipo 'ph': { centro, raggio, vista, su } · 'casuarina' · 'naupaka' · 'fronda' { secca } · 'tronco' ·
//   'corteccia': { url, tinta: [r,g,b] (moltiplica) } · 'tinta': { colore }
// risponde { rgba: base64 dei pixel crudi, foglie: [indici dei pezzi di foglie] }
export async function atlante(spec) {
  const lato = spec.lato;
  const tela = document.createElement('canvas');
  tela.width = tela.height = lato;
  const ctx = tela.getContext('2d', { willReadFrequently: true });
  ctx.clearRect(0, 0, lato, lato);
  const caso = casuale(spec.seme || 1);
  const ph = spec.ph ? await caricaPH(spec.ph) : null;
  for (const p of spec.pezzi) {
    // ogni pezzo nel suo riquadro, con un margine di 6 px (le immagini rimpicciolite non pescano dal vicino)
    ctx.save();
    ctx.beginPath(); ctx.rect(p.x + 6, p.y + 6, p.w - 12, p.h - 12); ctx.clip();
    if (p.tipo === 'ph') ctx.drawImage(ciuffoPH(ph, p.centro, p.raggio, p.vista, p.su), p.x + 6, p.y + 6, p.w - 12, p.h - 12);
    else if (p.tipo === 'casuarina') ciuffoCasuarina(ctx, p.x + 6, p.y + 6, p.w - 12, p.h - 12, caso);
    else if (p.tipo === 'naupaka') ciuffoNaupaka(ctx, p.x + 6, p.y + 6, p.w - 12, p.h - 12, caso);
    else if (p.tipo === 'fronda') frondaPalma(ctx, p.x + 6, p.y + 6, p.w - 12, p.h - 12, caso, p.secca);
    else if (p.tipo === 'tronco') troncoPalma(ctx, p.x, p.y, p.w, p.h, caso);
    else if (p.tipo === 'corteccia') {
      const img = await immagine(p.url);
      ctx.drawImage(img, 0, 0, img.width, img.width * p.h / p.w, p.x, p.y, p.w, p.h);
      ctx.globalCompositeOperation = 'multiply';
      ctx.fillStyle = `rgb(${p.tinta.map(c => Math.round(c * 255)).join(',')})`;
      ctx.fillRect(p.x, p.y, p.w, p.h);
    } else if (p.tipo === 'tinta') { ctx.fillStyle = p.colore; ctx.fillRect(p.x, p.y, p.w, p.h); }
    ctx.restore();
  }
  const dati = ctx.getImageData(0, 0, lato, lato).data;
  let s = '';
  for (let i = 0; i < dati.length; i += 0x8000) s += String.fromCharCode.apply(null, dati.subarray(i, i + 0x8000));
  return { rgba: btoa(s) };
}

// ---------------------------------------------------------------- anteprima (solo per chi prepara)
// una specie da tre lati (vicina in piedi, vicina dall'alto, media), luce di mezzogiorno e cielo, come in gioco a grandi
// linee: Lambert, alfa al 50 %, colori dei vertici
export async function anteprima({ vicina, media, png }) {
  const r = renderer();
  r.outputColorSpace = THREE.SRGBColorSpace;
  r.setClearColor(0x9cc4e4, 1);
  const tex = await new THREE.TextureLoader().loadAsync('data:image/png;base64,' + png);
  tex.flipY = false; tex.colorSpace = THREE.SRGBColorSpace; tex.anisotropy = 8;
  const geo = g => {
    const b = new THREE.BufferGeometry();
    b.setAttribute('position', new THREE.Float32BufferAttribute(g.pos, 3));
    b.setAttribute('normal', new THREE.Float32BufferAttribute(g.nor, 3));
    b.setAttribute('uv', new THREE.Float32BufferAttribute(g.uv, 2));
    b.setAttribute('color', new THREE.Float32BufferAttribute(g.col, 3));
    b.setAttribute('_vento', new THREE.Float32BufferAttribute(g.ven, 2));
    b.setIndex(g.idx);
    b.computeBoundingSphere();
    return b;
  };
  const mat = materialeFoglie(tex, true);   // lo stesso materiale del gioco (vento fermo)
  const tela = document.createElement('canvas');
  tela.width = 1536; tela.height = 512;
  const ctx = tela.getContext('2d');
  const viste = [[vicina, 8], [vicina, 50], [media, 8]];
  for (const [k, [g, alza]] of viste.entries()) {
    const scena = new THREE.Scene();
    scena.add(new THREE.HemisphereLight(0xbfd8ff, 0x6b6040, 1.1));
    const sole = new THREE.DirectionalLight(0xfff2dd, 2.4);
    sole.position.set(30, 60, 25);
    scena.add(sole);
    const b = geo(g), m = new THREE.Mesh(b, mat);
    scena.add(m);
    const s = b.boundingSphere, cam = new THREE.PerspectiveCamera(30, 1, 0.1, 500), a = alza * Math.PI / 180;
    const d = s.radius / Math.sin(15 * Math.PI / 180) * 1.05;
    cam.position.set(s.center.x + Math.cos(a) * d * 0.7, s.center.y + Math.sin(a) * d, s.center.z + Math.cos(a) * d * 0.7);
    cam.lookAt(s.center);
    r.render(scena, cam);
    ctx.drawImage(r.domElement, k * 512, 0, 512, 512);
    b.dispose();
  }
  mat.dispose(); tex.dispose();
  r.outputColorSpace = THREE.LinearSRGBColorSpace;
  r.setClearColor(0x000000, 0);
  return tela.toDataURL('image/jpeg', 0.9).split(',')[1];
}

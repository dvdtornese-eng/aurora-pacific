// Aurora Squadron: Pacific 1942 — la terra: isole, piste, edifici e piante.
//
// Niente immagini scaricate: le texture si calcolano all'avvio (rumore ripetibile), così non ci sono licenze da
// rispettare e il peso della pagina non cresce.
// - Isole: il colore di fondo viene dai vertici (spiaggia, sabbia bagnata, prato secco, macchia di naupaka, giungla,
//   roccia vulcanica per la base nemica), sopra si stende un «dettaglio» letto a due scale (granelli e increspature
//   della sabbia, ciuffi d'erba, foglie della macchia, crepe della roccia), che toglie l'effetto plastica.
// - Piste: corallo pressato con rattoppi, giunti, macchie d'olio e segni di gomme, su una texture più grande.
// - Edifici: pareti a doghe di legno con finestre, tetti in lamiera ondulata, serbatoi con colature; tre materiali,
//   tre chiamate di disegno.
// - Piante: cespugli a più palle e alberi (pini australiani, Casuarina, i più comuni a Midway nel 1942) con tronco
//   e chioma a ciuffi, colori variati.
// [DA VERIFICARE] La disposizione degli edifici è inventata per la prova: quella vera del 1942 va presa dalle carte.

import { applicaOmbra } from './ombra-nuvole.js';
import * as THREE from 'three';
import { puntiCosta } from './risacca.js';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { quotaSuolo } from '../sim/mondo.js';
import { QUADRO, FOGLI, formaConSpecie, materialeSagome, materialeCartoncini, materialeCartelli, sfumaMaglia } from './sagome.js';
import { rivestiFoglie } from './foglie.js';
import { STRATO_OMBRE } from './ritaglio.js';
import { segnaTerra } from './mare.js';

// ---- numeri casuali e rumore solo per la grafica (non entrano nella partita) ----
function casuale(seme) {
  let a = seme >>> 0;
  return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
function h2(i, j, s) {
  let h = Math.imul(i, 374761393) + Math.imul(j, 668265263) + Math.imul(s, 2246822519);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}
// rumore a valori; con `per` (periodo intero) si ripete senza cuciture
function valore(x, y, s, per = 0) {
  const i = Math.floor(x), j = Math.floor(y), fx = x - i, fy = y - j;
  const w = per ? (k => ((k % per) + per) % per) : (k => k);
  const a = h2(w(i), w(j), s), b = h2(w(i + 1), w(j), s), c = h2(w(i), w(j + 1), s), d = h2(w(i + 1), w(j + 1), s);
  const sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
  return a + (b - a) * sx + (c - a) * sy + (a - b - c + d) * sx * sy;
}
function fbm(x, y, s, ottave, per = 0) {
  let t = 0, amp = 0.5, f = 1, somma = 0;
  for (let o = 0; o < ottave; o++) { t += valore(x * f, y * f, s + o * 17, per ? per * f : 0) * amp; somma += amp; amp *= 0.5; f *= 2; }
  return t / somma;
}
// rumore per i colori grandi delle isole (in metri)
const macro = (x, z, s) => fbm(x / 260, z / 260, s, 4);

// ---- il dettaglio del suolo: 4 canali, 4 terreni, ripetibile ----
function cuociDettaglio(n) {
  const dati = new Uint8Array(n * n * 4), P = 8;   // periodo del rumore: 8 celle per lato
  const rnd = casuale(55);
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const u = x / n * P, v = y / n * P, j = (y * n + x) * 4;
    // sabbia corallina: grana fine, increspature del vento (seguono il rumore), qualche frammento di conchiglia
    const grana = fbm(u * 8, v * 8, 3, 2, P * 8);
    const incresp = 0.5 + 0.5 * Math.sin((u * 2 + fbm(u, v, 4, 2, P) * 3) * Math.PI * 2);
    let sabbia = 0.5 + (grana - 0.5) * 0.6 + (incresp - 0.5) * 0.07;
    // erba secca: ciuffi (macchie scure e chiare) con fili allungati
    const ciuffi = fbm(u * 3, v * 3, 7, 3, P * 3), fili = fbm(u * 24, v * 6, 8, 2, P * 24);
    let erba = 0.5 + (ciuffi - 0.5) * 0.9 + (fili - 0.5) * 0.35;
    // macchia: foglie a palle, ombre profonde tra una e l'altra
    const foglie = fbm(u * 6, v * 6, 11, 3, P * 6);
    let macchia = Math.pow(foglie, 1.6) * 1.3;
    // roccia: crepe (dove il rumore cambia di colpo) e grana
    const r1 = fbm(u * 2, v * 2, 13, 4, P * 2);
    const crepa = Math.min(1, Math.abs(r1 - 0.5) * 9);
    let roccia = 0.35 + crepa * 0.4 + (fbm(u * 10, v * 10, 14, 2, P * 10) - 0.5) * 0.4;
    // punti sparsi (conchiglie sulla sabbia, sassi nell'erba)
    if (rnd() < 0.004) sabbia += 0.35;
    if (rnd() < 0.002) erba -= 0.3;
    dati[j] = Math.round(Math.max(0, Math.min(1, sabbia)) * 255);
    dati[j + 1] = Math.round(Math.max(0, Math.min(1, erba)) * 255);
    dati[j + 2] = Math.round(Math.max(0, Math.min(1, macchia)) * 255);
    dati[j + 3] = Math.round(Math.max(0, Math.min(1, roccia)) * 255);
  }
  const t = new THREE.DataTexture(dati, n, n, THREE.RGBAFormat, THREE.UnsignedByteType);
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true; t.anisotropy = 4;
  t.needsUpdate = true;
  // il colore medio di ogni canale: da lontano il dettaglio sfuma verso questo (come l'ultima mipmap, ma senza
  // le righe che lasciano le ripetizioni viste di sbieco)
  const media = [0, 0, 0, 0];
  for (let j = 0; j < n * n; j++) for (let c = 0; c < 4; c++) media[c] += dati[j * 4 + c];
  t.userData.media = new THREE.Vector4(...media.map(v => v / (n * n * 255)));
  return t;
}

// materiale del suolo: il Lambert di three.js (la stessa luce di tutto il resto) più il dettaglio steso sopra
function materialeSuolo(dettaglio) {
  // segnaTerra: dove il suolo si vede il mare non si disegna (la riva la decide la quota zero qui sotto, vedi mare.js)
  const mat = segnaTerra(new THREE.MeshLambertMaterial({ vertexColors: true }));
  mat.onBeforeCompile = s => {
    applicaOmbra(s, 'vPos');   // (16/12) l'ombra dei cumuli (ombra-nuvole.js)
    s.uniforms.dettaglio = { value: dettaglio };
    s.uniforms.media = { value: dettaglio.userData.media };
    s.vertexShader = s.vertexShader
      .replace('#include <common>', '#include <common>\nattribute vec4 tipo; attribute vec4 monte; varying vec4 vTipo, vMonte; varying vec3 vPos;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvTipo = tipo; vMonte = monte; vPos = position;');
    s.fragmentShader = s.fragmentShader
      .replace('#include <common>', `#include <common>\nuniform sampler2D dettaglio; uniform vec4 media; varying vec4 vTipo, vMonte; varying vec3 vPos;
        float hashM(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
        vec2 hashC(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
        // chiome del bosco: celle sfalsate (distanza dal centro più vicino), 0 al centro della chioma, 1 tra una chioma e l'altra
        vec3 chiome(vec2 p) {
          vec2 i = floor(p), f = fract(p); float d1 = 9.0; float id = 0.0;
          for (int a = -1; a <= 1; a++) for (int b = -1; b <= 1; b++) {
            vec2 g = vec2(float(a), float(b)), o = hashC(i + g);
            float d = length(g + o - f);
            if (d < d1) { d1 = d; id = hashM(i + g); }
          }
          return vec3(d1, id, 0.0);
        }
        float rumoreM(vec2 p) {
          vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
          return mix(mix(hashM(i), hashM(i + vec2(1.0, 0.0)), f.x), mix(hashM(i + vec2(0.0, 1.0)), hashM(i + vec2(1.0, 1.0)), f.x), f.y);
        }`)
      .replace('#include <color_fragment>', `#include <color_fragment>
        // sotto il pelo dell'acqua il suolo non si disegna: il fondo lo mostra il mare. Così la costa è tagliata
        // esattamente a quota zero, senza scalini, anche dove la profondità dello schermo è poco precisa (telefoni)
        if (vPos.y < -0.02) discard;
        vec2 xz = vPos.xz;
        // Dettaglio a strati secondo la distanza (come nei giochi: «detail texture» vicino, «macro texture» lontano):
        // la grana fine (11 m) solo entro qualche centinaio di metri, poi resta quella media (53 m); da lontano
        // contano le grandi chiazze (1,7 e 4,1 km) che rompono l'uniformità di prati e macchia.
        float dCam = length(cameraPosition - vPos);
        float fine = 1.0 - smoothstep(250.0, 900.0, dCam);
        // Anti-ripetizione («texture bombing» semplice): la scala media si legge due volte, ruotata e spostata in
        // modo diverso, e una maschera di rumore a bassa frequenza (230 m) decide quale delle due si vede. Così il
        // disegno non torna mai uguale a passo fisso e da quota non si vede la griglia delle ripetizioni.
        vec4 dA = texture2D(dettaglio, mat2(0.8, -0.6, 0.6, 0.8) * xz / 53.0 + 0.31);
        vec4 dB = texture2D(dettaglio, mat2(-0.28, 0.96, -0.96, -0.28) * xz / 41.0 + 0.67);
        float maschera = smoothstep(0.38, 0.62, texture2D(dettaglio, xz / 230.0 + 0.19).g);
        vec4 d2 = mix(dA, dB, maschera);
        // dove le due si mescolano a metà il contrasto cala: si riallarga attorno alla media
        d2 = media + (d2 - media) * (1.0 + 0.6 * maschera * (1.0 - maschera) * 4.0);
        vec4 d1 = fine > 0.0 ? texture2D(dettaglio, xz / 11.0) : d2;
        vec4 d = mix(d2, d1 * 0.6 + d2 * 0.4, fine);
        // sfumatura con la distanza: oltre 1,2 km il dettaglio si spegne piano e a 3 km resta il colore medio
        // (conta solo la variazione grande delle chiazze qui sotto)
        d = mix(d, media, smoothstep(1200.0, 3000.0, dCam));
        vec4 m1 = texture2D(dettaglio, xz / 1700.0 + 0.13), m2 = texture2D(dettaglio, mat2(0.6, 0.8, -0.8, 0.6) * xz / 4100.0 + 0.57);
        float chiazza = (m1.g + m2.r) - 1.0;                    // -1..1: zone più chiare e secche, zone più scure e verdi
        diffuseColor.rgb *= 1.0 + chiazza * 0.22;
        diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * vec3(0.86, 1.04, 0.82), smoothstep(0.1, 0.5, m2.b - m1.r + 0.3) * (1.0 - vTipo.r));
        float peso = max(dot(vTipo, vec4(1.0)), 0.001);
        float l = dot(vTipo, d) / peso;
        diffuseColor.rgb *= 0.35 + l * 1.3;   // (22/11) dettaglio più marcato, stessa luminosità media
        // l'erba alta più gialla, quella bassa più verde; la macchia più scura nelle ombre tra le foglie
        diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * vec3(1.15, 1.06, 0.72), vTipo.g / peso * smoothstep(0.4, 0.8, d2.g));
        diffuseColor.rgb *= 1.0 - vTipo.b / peso * (1.0 - smoothstep(0.15, 0.5, d1.b)) * 0.35;
        // (17/12, Davide: «voglio la grafica di quel livello») il bosco fitto (giungla, macchia densa) ha le chiome: grumi di verde
        // più chiaro al centro e ombre scure tra l'una e l'altra, di due grandezze, con tinte diverse da chioma a chioma. Dal vivo
        // sono pochi alberi veri; il resto lo dà il colore (zero triangoli). Sotto un pixel per chioma svanisce nella media
        {
          float fittoB = smoothstep(0.5, 0.85, vTipo.b / peso);
          float sulMonte = vMonte.z > 0.0 ? (1.0 - smoothstep(90.0, 150.0, vPos.y)) * smoothstep(2.5, 7.0, vPos.y) : 0.0;   // le isole col monte: tutto il fianco è bosco, sopra la roccia
          float bosco = max(fittoB, sulMonte) * (1.0 - clamp(vTipo.a / peso * 2.0, 0.0, 1.0));
          if (bosco > 0.01 && dCam < 4200.0) {
            float pixC = length(fwidth(xz));
            vec3 cA = chiome(xz / 11.0), cB = chiome(xz / 4.3 + 7.7);
            float vedoA = smoothstep(0.55, 0.15, pixC / 11.0), vedoB = smoothstep(0.55, 0.15, pixC / 4.3);
            float chA = 1.0 - smoothstep(0.18, 0.62, cA.x), chB = 1.0 - smoothstep(0.15, 0.55, cB.x);
            float luce = 1.0 + (chA - 0.5) * 0.95 * vedoA + (chB - 0.5) * 0.45 * vedoB;
            vec3 tinta = mix(vec3(0.9, 1.0, 0.82), vec3(1.12, 1.05, 0.8), cA.y);
            diffuseColor.rgb *= mix(vec3(1.0), luce * mix(vec3(1.0), tinta, vedoA), bosco);
          }
        }
        // (17/12) pendenza: dove il suolo è ripido (la normale dalle derivate, niente texture in più) affiora la roccia a strati,
        // più chiara sugli spigoli; da vicino (entro 160 m) un granello fine di sassi e terra rompe la grana liscia dei prati
        {
          vec3 nn = normalize(cross(dFdx(vPos), dFdy(vPos)));
          float pend = 1.0 - abs(nn.y);
          float vivo = smoothstep(3.0, 9.0, vPos.y) * (1.0 - clamp(vTipo.r / peso * 0.9, 0.0, 1.0));
          float roc2 = smoothstep(0.26, 0.46, pend + (rumoreM(xz / 17.0) - 0.5) * 0.14) * vivo;
          float strato = rumoreM(vec2(vPos.y * 0.55, (xz.x + xz.y) * 0.04)) * 0.6 + rumoreM(xz / 3.0) * 0.4;
          vec3 rocciaC = mix(vec3(0.30, 0.26, 0.21), vec3(0.52, 0.46, 0.38), strato) * (0.75 + d2.r * 0.6);
          diffuseColor.rgb = mix(diffuseColor.rgb, rocciaC, roc2 * 0.85);
          float vicino = 1.0 - smoothstep(40.0, 160.0, dCam);
          if (vicino > 0.0) {
            vec4 g1 = texture2D(dettaglio, xz / 1.9 + 0.43), g2 = texture2D(dettaglio, xz / 0.7 + 0.11);
            diffuseColor.rgb *= 1.0 + ((g1.g - 0.5) * 0.4 + (g2.r - 0.5) * 0.25) * vicino;
          }
        }
        // (17/12, Davide: «il monte è un blob grigio») i fianchi del monte hanno canaloni a raggiera dalla cima, serpeggianti, creste
        // più chiare e fondi scuri (la stessa idea dei rilievi veri, grafica/rilievi.js: nel colore, non nei triangoli), e a quote
        // diverse fasce di roccia, cenere e terra. Sotto qualche pixel di larghezza svaniscono (niente sfarfallio da lontano)
        if (vMonte.z > 0.0) {
          vec2 rel = xz - vMonte.xy;
          float r = max(length(rel), 1.0), rr = r / vMonte.z;
          float roc = clamp(vTipo.a / peso * 1.4, 0.0, 1.0);
          float zona = smoothstep(0.05, 0.22, rr) * (1.0 - smoothstep(0.8, 1.05, rr)) * (0.35 + 0.65 * roc);
          float pix = length(fwidth(xz));
          float ang = atan(rel.y, rel.x) + (rumoreM(xz / 240.0) - 0.5) * 0.28 + (rumoreM(xz / 70.0 + 3.1) - 0.5) * 0.08;
          float rad = 0.0, cresta = 0.0;
          for (int i = 0; i < 2; i++) {
            float N = i == 0 ? 22.0 : 61.0;
            float largo = 6.2832 * r / N;
            float vedo = smoothstep(0.45, 0.14, pix / largo) * (i == 0 ? 1.0 : 0.65);
            float t = abs(fract(ang * N / 6.2832 + float(i) * 0.37) - 0.5) * 2.0;     // 0 nel fondo, 1 sulla cresta
            rad = max(rad, (1.0 - t) * (1.0 - t) * vedo);
            cresta = max(cresta, t * t * t * vedo);
          }
          // fasce: lava scura in alto, cenere calda al centro, terra rossastra giù
          float fascia = rumoreM(vec2(vPos.y * 0.09, ang * 3.0)) * 0.5 + rumoreM(xz / 35.0) * 0.5;
          diffuseColor.rgb *= 1.0 - rad * zona * 0.5;
          diffuseColor.rgb *= 1.0 + cresta * zona * 0.2;
          diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * vec3(1.14, 1.0, 0.84), zona * smoothstep(0.45, 0.8, fascia) * 0.55);
          diffuseColor.rgb *= 1.0 - zona * smoothstep(0.55, 0.8, 1.0 - fascia) * 0.18;
        }`);
  };
  mat.customProgramCacheKey = () => 'suolo-pacifico';
  return mat;
}

// ---------------------------------------------------------------- isole

export const C = {
  // (22/11) più contrasto tra le zone: sabbia più chiara, erba secca più gialla, macchia e giungla più scure, terra nuda
  spiaggia: new THREE.Color('#efe6cf'), bagnato: new THREE.Color('#bba985'), erbaSecca: new THREE.Color('#b8a960'),
  erbaVerde: new THREE.Color('#6f8a3c'), macchia: new THREE.Color('#47612f'), giungla: new THREE.Color('#2f4a26'),
  terra: new THREE.Color('#8f7652'),
  corallo: new THREE.Color('#d6cfba'), roccia: new THREE.Color('#5a524a'), cenere: new THREE.Color('#7a6f62'),
  // (3/12, Davide: «il terreno di Midway color sabbia di corallo») le isole di Midway sono un anello di sabbia di corallo
  // con qualche macchia di naupaka: l'interno è sabbia chiara (poco più calda e scura della spiaggia, che resta quasi
  // bianca) e l'erba è secca e rada, color paglia. L'erba verde e giallo-oliva restano ai rilievi e alla base nemica.
  sabbiaCorallo: new THREE.Color('#e0d4b4'), pagliaCorallo: new THREE.Color('#c9bc8c'), cespuglio: new THREE.Color('#7f8b4e'),
};

export function vicinoPista(mondo, x, z, oltre) {
  for (const p of mondo.piste) {
    const ex = p.bx - p.ax, ez = p.bz - p.az, wx = x - p.ax, wz = z - p.az;
    const t = Math.max(0, Math.min(1, (wx * ex + wz * ez) / (ex * ex + ez * ez)));
    if (Math.hypot(wx - ex * t, wz - ez * t) < p.largo / 2 + oltre) return true;
  }
  return false;
}

// Ogni isola ha due maglie: quella fitta (q.passoIsole) e una con i lati 2,5 volte più lunghi (circa 6 volte meno
// triangoli). Da vicino si vede la fitta; oltre q.lodIsole metri dal bordo dell'isola la rada, che lì basta (i
// dettagli piccoli sono già più corti di un pixel). La partita non usa la maglia: le collisioni leggono quotaSuolo().
// il dettaglio del suolo si cuoce una volta sola: lo usano le isole fatte in codice e i rilievi (grafica/rilievi.js)
let dettaglioCotto = null;
export function dettaglioSuolo(q) {
  if (!dettaglioCotto) {
    dettaglioCotto = cuociDettaglio(q.dettaglio || 512);
    dettaglioCotto.anisotropy = q.anisotropia || 4;     // three.js lo limita da sé al massimo della scheda
  }
  return dettaglioCotto;
}

export function creaIsole(mondo, q) {
  const gruppo = new THREE.Group();
  const dettaglio = dettaglioSuolo(q);
  const mat = materialeSuolo(dettaglio);
  const coppie = [];
  for (const isola of mondo.isole) {
    const [fitta, rada] = magliaIsola(mondo, isola, q.passoIsole, mat);
    rada.visible = false;
    gruppo.add(fitta, rada);
    coppie.push({ box: isola.box, fitta, rada });
  }
  const raggio = q.lodIsole || 1800;
  // da chiamare a ogni disegno con la posizione della camera
  gruppo.userData.aggiorna = cam => {
    for (const c of coppie) {
      const dx = Math.max(c.box.x0 - cam.x, 0, cam.x - c.box.x1), dz = Math.max(c.box.z0 - cam.z, 0, cam.z - c.box.z1);
      const vicino = Math.hypot(dx, dz, Math.max(0, cam.y - 150)) < raggio;
      c.fitta.visible = vicino; c.rada.visible = !vicino;
    }
  };
  return gruppo;
}

function magliaIsola(mondo, isola, passo, mat) {
  const verde = (isola.nemica && !isola.corallo) || isola.giungla;   // (16/12, teatri) vulcano e giungla
  const c = new THREE.Color();
  {
    // (2/12) la griglia è fatta di riquadri quadrati di LATO celle (serve alla maglia adattiva qui sotto): il passo
    // si allarga o si stringe un poco (al massimo +10%) perché i riquadri coprano l'isola senza sprechi
    const b = isola.box, margine = 60, W = b.x1 - b.x0 + 2 * margine, D = b.z1 - b.z0 + 2 * margine;
    const rx = Math.max(1, Math.ceil(W / (LATO * passo * 1.1))), rz = Math.max(1, Math.ceil(D / (LATO * passo * 1.1)));
    passo = Math.max(W / (rx * LATO), D / (rz * LATO));
    const nx = rx * LATO + 1, nz = rz * LATO + 1;
    const x0 = (b.x0 + b.x1) / 2 - rx * LATO * passo / 2, z0 = (b.z0 + b.z1) / 2 - rz * LATO * passo / 2;
    const base = new Float32Array(nx * nz * 3);   // il colore prima delle variazioni fini: decide dove servono triangoli
    const pos = new Float32Array(nx * nz * 3), col = new Float32Array(nx * nz * 3), tipo = new Float32Array(nx * nz * 4), h = new Float32Array(nx * nz);
    for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) {
      const x = x0 + i * passo, z = z0 + j * passo, k = j * nx + i;
      const y = quotaSuolo(mondo, x, z);
      h[k] = y;
      pos[k * 3] = x; pos[k * 3 + 1] = y; pos[k * 3 + 2] = z;
    }
    for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) {
      const k = j * nx + i, x = pos[k * 3], z = pos[k * 3 + 2], y = h[k];
      if (y < -1) {
        col[k * 3] = base[k * 3] = C.bagnato.r; col[k * 3 + 1] = base[k * 3 + 1] = C.bagnato.g; col[k * 3 + 2] = base[k * 3 + 2] = C.bagnato.b;
        tipo[k * 4] = 1;
        continue;
      }
      // pendenza (per la roccia sui fianchi del vulcano)
      const hx = h[j * nx + Math.min(nx - 1, i + 1)] - h[j * nx + Math.max(0, i - 1)], hz = h[Math.min(nz - 1, j + 1) * nx + i] - h[Math.max(0, j - 1) * nx + i];
      const ripido = Math.hypot(hx, hz) / (2 * passo);
      const m1 = macro(x, z, 1), m2 = macro(x * 2.3, z * 2.3, 2), m3 = macro(x * 0.5, z * 0.5, 3);
      let ts = 0, te = 0, tm = 0, tr = 0;
      if (y < 0.35) { c.copy(C.bagnato); ts = 1; }
      else if (y < 1.15) { c.copy(C.spiaggia).lerp(C.bagnato, (1 - (y - 0.35) / 0.8) * 0.35); ts = 1; }
      else {
        // dalla spiaggia al prato: il prato secco a chiazze più o meno verdi
        // (3/12) Midway (non la base nemica): sabbia di corallo con erba rada, paglia e qualche cespuglio, non un prato
        // (16/12, teatri) la giungla vulcanica (isole amiche con `giungla`) veste come la base nemica; l'atollo di corallo (base nemica con
        // `corallo`) come Midway; i motu (isolotti della barriera) sono sabbia di corallo con più macchia
        const midway = !verde;
        const prato = Math.min(1, (y - 1.15) * 1.3) * (0.45 + m1 * 0.7) * (midway ? 0.5 : 1);
        if (midway) {
          c.copy(C.spiaggia).lerp(C.sabbiaCorallo, Math.min(1, (y - 0.35) * 1.5));
          c.lerp(C.pagliaCorallo, Math.min(1, prato));
          c.lerp(C.cespuglio, Math.max(0, m3 - 0.55) * 1.1);
        } else {
          c.copy(C.spiaggia).lerp(C.erbaSecca, Math.min(1, prato));
          c.lerp(C.erbaVerde, Math.max(0, m3 - 0.45) * 1.6);
        }
        ts = 1 - Math.min(1, prato); te = Math.min(1, prato);
        // macchia di naupaka a chiazze, più fitta verso le coste
        const mac = Math.max(0, Math.min(1, (m2 - (midway ? 0.58 : 0.52)) * 5));   // a Midway la macchia è più rada
        c.lerp(C.macchia, mac * (midway ? 0.7 : 0.85)); tm = mac; te *= 1 - mac;
        if (isola.nome === 'Sand Island' && m1 > 0.6) { const gi = Math.min(1, (m1 - 0.6) * 5) * 0.6; c.lerp(C.giungla, gi); tm = Math.max(tm, gi); }
        if (verde) {
          // base nemica: giungla in basso, roccia e cenere vulcanica in alto e dove è ripido
          const gi = Math.min(1, (y - 2) / 6) * (1 - Math.min(1, Math.max(0, (y - 60) / 40)));
          c.lerp(C.giungla, gi * 0.9); tm = Math.max(tm, gi);
          const ro = Math.min(1, Math.max(0, (y - 55) / 50) + Math.max(0, (ripido - 0.55) * 2.5));
          c.lerp(m2 > 0.5 ? C.roccia : C.cenere, ro); tr = ro; te *= 1 - ro; tm *= 1 - ro;
        }
      }
      // chiazze di terra nuda e sentieri nel prato (rompono il verde uniforme)
      if (y > 1.4 && !verde) {
        const nuda = Math.max(0, Math.min(1, (macro(x * 3.1, z * 3.1, 21) - 0.68) * 6)) * (1 - tm);
        c.lerp(C.terra, nuda * 0.5); ts = Math.max(ts, nuda * 0.6);   // (3/12) su sabbia di corallo la terra nuda è più rada
      }
      if (Math.abs(y - 2.2) < 0.02 && vicinoPista(mondo, x, z, 22)) { c.copy(C.corallo); ts = 1; te = tm = tr = 0; }   // bordi delle piste
      base[k * 3] = c.r; base[k * 3 + 1] = c.g; base[k * 3 + 2] = c.b;
      // occlusione ambientale cotta (come i giochi a blocchi): le conche più scure, i dossi più chiari
      let intorno = 0, nn = 0;
      for (const [di, dj] of [[-2, 0], [2, 0], [0, -2], [0, 2], [-1, -1], [1, 1], [-1, 1], [1, -1]]) {
        const ii = Math.min(nx - 1, Math.max(0, i + di)), jj = Math.min(nz - 1, Math.max(0, j + dj));
        intorno += h[jj * nx + ii]; nn++;
      }
      const conca = (y - intorno / nn) / passo;                 // >0 dosso, <0 conca
      const ao = Math.max(0.72, Math.min(1.12, 1 + conca * 2.2));
      // piccola variazione di luminosità ovunque
      const v = (0.9 + macro(x * 6, z * 6, 9) * 0.2) * (y > 0.35 ? ao : 1);
      col[k * 3] = c.r * v; col[k * 3 + 1] = c.g * v; col[k * 3 + 2] = c.b * v;
      tipo[k * 4] = ts; tipo[k * 4 + 1] = te; tipo[k * 4 + 2] = tm; tipo[k * 4 + 3] = tr;
    }
    // (2/12) maglia adattiva (RTIN, «right-triangulated irregular network»: la tecnica di Martini di Mapbox e di
    // tanti motori di terreni). Ogni riquadro è un albero di triangoli rettangoli: si parte da due triangoli e si
    // divide a metà solo dove il terreno o il colore non sono più una retta, cioè sulle rive, sui pendii, ai bordi
    // delle chiazze. Sul prato piatto restano triangoli grandi. Prima la griglia era tutta fitta: Sand Island da
    // sola faceva più di 80 000 triangoli. L'errore di ogni punto vale per tutti i riquadri che lo toccano, così due
    // riquadri vicini si dividono allo stesso modo sul bordo e tra loro non si aprono fessure.
    const hc = h.map(v => Math.max(v, -3));   // sotto i 3 m d'acqua la forma del fondo non conta
    const scarto = (m, a, b) => {
      const dh = Math.abs(hc[m] - (hc[a] + hc[b]) / 2) / (hc[m] < 2 ? 0.12 : 0.3);
      let dc = 0, dt = 0;
      for (let k = 0; k < 3; k++) dc = Math.max(dc, Math.abs(base[m * 3 + k] - (base[a * 3 + k] + base[b * 3 + k]) / 2));
      for (let k = 0; k < 4; k++) dt = Math.max(dt, Math.abs(tipo[m * 4 + k] - (tipo[a * 4 + k] + tipo[b * 4 + k]) / 2));
      return Math.max(dh, dc / 0.04, dt / 0.15);
    };
    const { nTri, nPadri, coords } = alberoRtin(LATO), err = new Float32Array(nx * nz);
    for (let giro = 0; giro < 6; giro++) {
      // si ripete finché nessun errore cresce: un punto sul bordo riceve gli errori dei due riquadri e li deve
      // passare ai triangoli più grandi di entrambi
      let cresciuto = false;
      for (let tz = 0; tz < rz; tz++) for (let tx = 0; tx < rx; tx++) {
        const ox = tx * LATO, oz = tz * LATO;
        for (let t = nTri - 1; t >= 0; t--) {
          const k = t * 4, ax = coords[k] + ox, ay = coords[k + 1] + oz, bx = coords[k + 2] + ox, by = coords[k + 3] + oz;
          const mx = (ax + bx) >> 1, my = (ay + by) >> 1, cx = mx + my - ay, cy = my + ax - mx, m = my * nx + mx;
          let e = scarto(m, ay * nx + ax, by * nx + bx);
          if (t < nPadri) e = Math.max(e, err[((ay + cy) >> 1) * nx + ((ax + cx) >> 1)], err[((by + cy) >> 1) * nx + ((bx + cx) >> 1)]);
          if (e > err[m]) { err[m] = e; cresciuto = true; }
        }
      }
      if (!cresciuto) break;
    }
    // le maglie: la vicina con le tolleranze sopra, la lontana con tolleranze 4 volte più larghe
    const maglia = soglia => {
      const nuovo = new Int32Array(nx * nz).fill(-1), usati = [], indici = [];
      const usa = g => { if (nuovo[g] < 0) { nuovo[g] = usati.length; usati.push(g); } return nuovo[g]; };
      const metti = (a, b2, c2) => {
        // sotto l'acqua ci pensa il mare; i triangoli della riva restano interi (il mare li taglia)
        if (Math.max(h[a], h[b2], h[c2]) < -2.5) return;
        // in senso antiorario visto dall'alto (i triangoli dell'albero girano un po' in un verso e un po' nell'altro)
        const ax = a % nx, ay = (a - ax) / nx, bx = b2 % nx, by = (b2 - bx) / nx, cx = c2 % nx, cy = (c2 - cx) / nx;
        if ((by - ay) * (cx - ax) - (bx - ax) * (cy - ay) > 0) indici.push(usa(a), usa(b2), usa(c2));
        else indici.push(usa(a), usa(c2), usa(b2));
      };
      // le celle più piccole (un quadrato della griglia, tagliato in due) dove tutte e due le metà sono foglie: lì la
      // diagonale si può girare senza toccare i lati, e si sceglie quella con meno dislivello come nella griglia di
      // prima, se no la riva viene a denti di sega dove la costa è obliqua
      const celle = new Map();
      const scendi = (ax, ay, bx, by, cx, cy) => {
        const mx = (ax + bx) >> 1, my = (ay + by) >> 1, minima = Math.abs(ax - cx) + Math.abs(ay - cy) === 1;
        if (!minima && err[my * nx + mx] > soglia) {
          scendi(cx, cy, ax, ay, mx, my); scendi(bx, by, cx, cy, mx, my);
          return;
        }
        if (!minima) { metti(ay * nx + ax, by * nx + bx, cy * nx + cx); return; }
        const k = Math.min(ay, by) * nx + Math.min(ax, bx);
        if (!celle.has(k)) { celle.set(k, [ay * nx + ax, by * nx + bx, cy * nx + cx]); return; }
        celle.set(k, null);
        const a = k, b2 = k + 1, d = k + nx, e = d + 1;
        if (Math.abs(h[a] - h[e]) <= Math.abs(h[b2] - h[d])) { metti(a, d, e); metti(a, e, b2); }
        else { metti(a, d, b2); metti(b2, d, e); }
      };
      for (let tz = 0; tz < rz; tz++) for (let tx = 0; tx < rx; tx++) {
        const ox = tx * LATO, oz = tz * LATO, L = LATO;
        scendi(ox, oz, ox + L, oz + L, ox + L, oz);
        scendi(ox + L, oz + L, ox, oz, ox, oz + L);
      }
      for (const t of celle.values()) if (t) metti(...t);   // le mezze celle rimaste sole
      const n = usati.length, P = new Float32Array(n * 3), Cc = new Float32Array(n * 3), T = new Float32Array(n * 4), MO = new Float32Array(n * 4);
      if (isola.monte) for (let i = 0; i < n; i++) { MO[i * 4] = isola.monte.x; MO[i * 4 + 1] = isola.monte.z; MO[i * 4 + 2] = isola.monte.r; MO[i * 4 + 3] = isola.monte.h; }
      usati.forEach((g, i) => {
        for (let k = 0; k < 3; k++) { P[i * 3 + k] = pos[g * 3 + k]; Cc[i * 3 + k] = col[g * 3 + k]; }
        for (let k = 0; k < 4; k++) T[i * 4 + k] = tipo[g * 4 + k];
      });
      const g = new THREE.BufferGeometry();
      g.setAttribute('position', new THREE.BufferAttribute(P, 3));
      g.setAttribute('color', new THREE.BufferAttribute(Cc, 3));
      g.setAttribute('tipo', new THREE.BufferAttribute(T, 4));
      g.setAttribute('monte', new THREE.BufferAttribute(MO, 4));   // (17/12) centro, raggio e altezza del monte, per i canaloni
      g.setIndex(indici);
      g.computeVertexNormals();
      const mesh = new THREE.Mesh(g, mat);
      mesh.receiveShadow = true;
      return mesh;
    };
    return [maglia(1), maglia(4)];
  }
}

// lato in celle dei riquadri della maglia adattiva (una potenza di 2): 32 celle sono circa 420 m
const LATO = 32;
// i triangoli possibili di un riquadro, come un albero binario: il triangolo i ha i figli 2i+2 e 2i+3 (Martini, Mapbox).
// Per ognuno si tengono i due vertici dell'ipotenusa; il terzo si ricava.
const ALBERI = new Map();
function alberoRtin(lato) {
  if (ALBERI.has(lato)) return ALBERI.get(lato);
  const nTri = lato * lato * 2 - 2, nPadri = nTri - lato * lato, coords = new Uint16Array(nTri * 4);
  for (let i = 0; i < nTri; i++) {
    let id = i + 2, ax = 0, ay = 0, bx = 0, by = 0, cx = 0, cy = 0;
    if (id & 1) { bx = by = cx = lato; } else { ax = ay = cy = lato; }
    while ((id >>= 1) > 1) {
      const mx = (ax + bx) >> 1, my = (ay + by) >> 1;
      if (id & 1) { bx = ax; by = ay; ax = cx; ay = cy; } else { ax = bx; ay = by; bx = cx; by = cy; }
      cx = mx; cy = my;
    }
    coords[i * 4] = ax; coords[i * 4 + 1] = ay; coords[i * 4 + 2] = bx; coords[i * 4 + 3] = by;
  }
  const albero = { nTri, nPadri, coords };
  ALBERI.set(lato, albero);
  return albero;
}

// ---------------------------------------------------------------- piste

// corallo pressato e asfalto, disegnati su canvas: 128 × 1024 per un tratto lungo 4 volte la larghezza
function texturePista() {
  const W = 128, H = 1024;
  const cv = document.createElement('canvas'); cv.width = W; cv.height = H;
  const g = cv.getContext('2d');
  const caso = casuale(77);
  // fondo: grana del corallo pressato, chiaro e polveroso
  const img = g.createImageData(W, H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const n = fbm(x / 16, y / 16, 21, 4, 0) * 0.6 + valore(x / 2, y / 2, 22) * 0.4;
    // lungo i bordi più chiaro (polvere di corallo), al centro più scuro (passaggi)
    const centro = 1 - Math.abs(x / W - 0.5) * 2;
    const v = 150 + (n - 0.5) * 70 - centro * 14;
    const j = (y * W + x) * 4;
    img.data[j] = v + 6; img.data[j + 1] = v + 2; img.data[j + 2] = v - 10; img.data[j + 3] = 255;
  }
  g.putImageData(img, 0, 0);
  // rattoppi di asfalto più scuri, a rettangoli
  for (let i = 0; i < 14; i++) {
    const w = 14 + caso() * 40, h = 30 + caso() * 120, x = 8 + caso() * (W - 16 - w), y = caso() * (H - h);
    const v = 96 + caso() * 22; g.fillStyle = `rgba(${v},${v - 3},${v - 9},${0.14 + caso() * 0.16})`; g.fillRect(x, y, w, h);
  }
  // giunti trasversali e crepe sottili
  g.strokeStyle = 'rgba(55,52,46,0.35)'; g.lineWidth = 1;
  for (let y = 0; y < H; y += 64) { g.beginPath(); g.moveTo(0, y + caso() * 2); g.lineTo(W, y + caso() * 2); g.stroke(); }
  for (let i = 0; i < 40; i++) {
    let x = caso() * W, y = caso() * H; g.beginPath(); g.moveTo(x, y);
    for (let k = 0; k < 6; k++) { x += (caso() - 0.5) * 14; y += caso() * 12; g.lineTo(x, y); }
    g.stroke();
  }
  // macchie d'olio e segni di gomme nella zona centrale
  for (let i = 0; i < 30; i++) {
    const x = W * 0.3 + caso() * W * 0.4, y = caso() * H, r = 3 + caso() * 10;
    const gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, 'rgba(30,28,24,0.35)'); gr.addColorStop(1, 'rgba(30,28,24,0)');
    g.fillStyle = gr; g.fillRect(x - r, y - r, 2 * r, 2 * r);
  }
  g.fillStyle = 'rgba(35,33,30,0.16)'; for (let i = 0; i < 50; i++) g.fillRect(W * 0.28 + caso() * W * 0.44, caso() * H, 2 + caso() * 2, 60 + caso() * 200);
  // bordi chiari consumati e la linea centrale tratteggiata, sbiadita
  g.fillStyle = 'rgba(232,228,214,0.45)'; g.fillRect(3, 0, 3, H); g.fillRect(W - 6, 0, 3, H);
  for (let y = 0; y < H; y += 256) { g.fillStyle = `rgba(236,233,222,${0.35 + caso() * 0.2})`; g.fillRect(W / 2 - 2, y + 20, 4, 128); }
  const t = new THREE.CanvasTexture(cv);
  t.wrapT = THREE.RepeatWrapping; t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8;
  return t;
}

// (16/12) piste di terra battuta con i segni delle ruote: le piste dopo le tre di Eastern Island (la base nemica, la striscia
// di Spit Island della scuola) non sono asfalto. 128 × 512, si ripete ogni 4 larghezze come l'asfalto
function texturePistaTerra() {
  const W = 128, H = 512, cv = document.createElement('canvas'); cv.width = W; cv.height = H;
  const g = cv.getContext('2d'), img = g.createImageData(W, H), caso = casuale(3207);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const u = x / (W - 1), grana = (Math.sin(x * 1.7 + y * 0.31) + Math.sin(x * 0.43 - y * 1.1) + (caso() - 0.5) * 2.2) * 5;
    const bordo = Math.min(u, 1 - u) < 0.08 ? -14 : 0;      // i bordi sono più scuri: la terra si mescola all'erba
    const v = 150 + grana + bordo;
    const j = (y * W + x) * 4; img.data[j] = v + 14; img.data[j + 1] = v - 4; img.data[j + 2] = v - 38; img.data[j + 3] = 255;
  }
  g.putImageData(img, 0, 0);
  // le due carreggiate delle ruote: strisce scure e lisce, con un filo più chiaro in mezzo (sabbia smossa), poco regolari
  for (const u0 of [0.3, 0.7]) for (let y = 0; y < H; y += 4) {
    const u = u0 + Math.sin(y * 0.021 + u0 * 9) * 0.012, w = 0.06 + Math.sin(y * 0.05 + u0) * 0.012;
    g.fillStyle = 'rgba(70,52,34,0.34)'; g.fillRect((u - w) * W, y, 2 * w * W, 4.5);
    g.fillStyle = 'rgba(40,30,20,0.28)'; g.fillRect((u - 0.012) * W, y, 0.024 * W, 4.5);
  }
  // segni di frenata e di sterzo: archi sottili che attraversano la pista, e qualche pozzanghera asciutta
  g.lineWidth = 1.6;
  for (let i = 0; i < 26; i++) {
    const y = caso() * H, x = W * (0.2 + caso() * 0.6), r = 14 + caso() * 60;
    g.strokeStyle = `rgba(60,45,30,${0.1 + caso() * 0.18})`; g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo(x + r * (caso() < 0.5 ? 1 : -1), y + r * 0.6, x + (caso() - 0.5) * 12, y + r * 1.6); g.stroke();
  }
  for (let i = 0; i < 8; i++) {
    const x = W * (0.25 + caso() * 0.5), y = caso() * H, r = 4 + caso() * 9, gr = g.createRadialGradient(x, y, 0, x, y, r);
    gr.addColorStop(0, 'rgba(60,46,30,0.38)'); gr.addColorStop(1, 'rgba(60,46,30,0)'); g.fillStyle = gr; g.fillRect(x - r, y - r, 2 * r, 2 * r);
  }
  const t = new THREE.CanvasTexture(cv);
  t.wrapT = THREE.RepeatWrapping; t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8;
  return t;
}

export function creaPiste(mondo) {
  const gruppo = new THREE.Group();
  const matSoglia = matSogliaFn();
  const tex = texturePista();
  let terraBattuta = null;
  // (16/12, fluidità) tutte le piste d'asfalto sono una mesh sola, quelle di terra battuta una, le strisce delle soglie una: tre
  // chiamate di disegno invece di dieci. La ripetizione della texture (prima per pista, in texture.repeat) ora sta nelle UV
  const asfalto = [], terra = [], soglie = [];
  const metti = (geo, rotY, x, y, z, ripeti) => {
    if (ripeti) { const uv = geo.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setY(i, uv.getY(i) * ripeti); }
    geo.rotateY(rotY); geo.translate(x, y, z); return geo;
  };
  for (const [indice, p] of mondo.piste.entries()) {
    if (p.ponte) continue;   // (regole 36) il ponte della portaerei ha il suo, nel modello della nave
    const lung = Math.hypot(p.bx - p.ax, p.bz - p.az) + 30;
    const dura = indice >= 3;                 // terra battuta
    if (dura && !terraBattuta) terraBattuta = texturePistaTerra();
    const rot = Math.atan2(p.bx - p.ax, p.bz - p.az), cx = (p.ax + p.bx) / 2, cz = (p.az + p.bz) / 2;
    (dura ? terra : asfalto).push(metti(new THREE.PlaneGeometry(p.largo, lung).rotateX(-Math.PI / 2), rot, cx, 2.22, cz, lung / (p.largo * 4)));
    if (dura) continue;                       // la terra battuta non ha le strisce della soglia
    // (26/11) testate della pista: le strisce bianche della soglia, un po' consumate, a 10 m da ogni capo. Prima la
    // pista finiva di colpo e dall'alto non si capiva da che parte atterrare
    for (const v of [-1, 1]) {
      const k = (lung / 2 - 24) * v, ux = (p.bx - p.ax) / (lung - 30), uz = (p.bz - p.az) / (lung - 30);
      soglie.push(metti(new THREE.PlaneGeometry(p.largo * 0.86, 22).rotateX(-Math.PI / 2), rot, cx + ux * k, 2.23, cz + uz * k, 0));
    }
  }
  const unisci = (lista, mat) => {
    if (!lista.length) return;
    const m = new THREE.Mesh(mergeGeometries(lista), mat);
    m.receiveShadow = true; gruppo.add(m);
    lista.forEach(g => g.dispose());
  };
  const matPista = t => { t.repeat.set(1, 1); return new THREE.MeshLambertMaterial({ map: t, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }); };
  unisci(asfalto, matPista(tex)); unisci(terra, terraBattuta && matPista(terraBattuta)); unisci(soglie, matSoglia);
  return gruppo;
}
// la soglia: strisce longitudinali su fondo trasparente (si vede la pista sotto), con la grana del corallo che le sporca
function textureSoglia() {
  const W = 128, H = 64, cv = document.createElement('canvas'); cv.width = W; cv.height = H;
  const g = cv.getContext('2d'), caso = casuale(91);
  for (let k = 0; k < 8; k++) { g.fillStyle = 'rgba(236,233,222,0.78)'; g.fillRect(4 + k * 15.5, 2, 8, H - 4); }
  g.globalCompositeOperation = 'destination-out';
  for (let i = 0; i < 260; i++) { g.fillStyle = `rgba(0,0,0,${0.2 + caso() * 0.5})`; g.fillRect(caso() * W, caso() * H, 1 + caso() * 3, 1 + caso() * 3); }
  const t = new THREE.CanvasTexture(cv); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8;
  return t;
}
let _matSoglia = null;
const matSogliaFn = () => _matSoglia || (_matSoglia = new THREE.MeshLambertMaterial({ map: textureSoglia(), transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 }));

// ---------------------------------------------------------------- edifici

// pareti: doghe di legno dipinte (bianco sporco e grigio della Marina), una fila di finestre; un pezzo = 8 × 4 m
function texturePareti() {
  const W = 256, H = 128;
  const cv = document.createElement('canvas'); cv.width = W; cv.height = H;
  const g = cv.getContext('2d'), caso = casuale(91);
  g.fillStyle = '#d7d2c4'; g.fillRect(0, 0, W, H);
  for (let y = 0; y < H; y += 6) {   // doghe orizzontali con l'ombra sotto
    g.fillStyle = `rgba(${200 + caso() * 30},${195 + caso() * 28},${180 + caso() * 25},0.6)`; g.fillRect(0, y, W, 5);
    g.fillStyle = 'rgba(80,76,66,0.35)'; g.fillRect(0, y + 5, W, 1);
  }
  // colature e sporco dal basso (sabbia e salsedine)
  for (let i = 0; i < 60; i++) { g.fillStyle = `rgba(120,110,90,${caso() * 0.12})`; g.fillRect(caso() * W, H * 0.5 + caso() * H * 0.5, 2 + caso() * 10, H); }
  const gr = g.createLinearGradient(0, H * 0.6, 0, H); gr.addColorStop(0, 'rgba(150,135,105,0)'); gr.addColorStop(1, 'rgba(150,135,105,0.45)');
  g.fillStyle = gr; g.fillRect(0, 0, W, H);
  // finestre: due per pezzo, telaio scuro e vetro che riflette il cielo
  for (const x of [48, 176]) {
    g.fillStyle = '#4a4a44'; g.fillRect(x - 18, 36, 36, 34);
    const v = g.createLinearGradient(0, 38, 0, 68); v.addColorStop(0, '#9fb6c4'); v.addColorStop(1, '#3d4a52');
    g.fillStyle = v; g.fillRect(x - 15, 39, 30, 28);
    g.fillStyle = '#4a4a44'; g.fillRect(x - 1, 39, 2, 28); g.fillRect(x - 15, 52, 30, 2);
  }
  const t = new THREE.CanvasTexture(cv);
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4;
  return t;
}

// tetti: lamiera ondulata zincata, con ruggine a chiazze; un pezzo = 4 × 4 m
function textureLamiera() {
  const W = 128, H = 128;
  const cv = document.createElement('canvas'); cv.width = W; cv.height = H;
  const g = cv.getContext('2d'), caso = casuale(93);
  for (let x = 0; x < W; x++) {   // onde della lamiera: luce e ombra che si alternano
    const s = 0.5 + 0.5 * Math.sin(x / W * Math.PI * 2 * 16);
    const v = 120 + s * 70;
    g.fillStyle = `rgb(${v},${v + 3},${v + 2})`; g.fillRect(x, 0, 1, H);
  }
  for (let i = 0; i < 40; i++) {   // ruggine e sporco
    const x = caso() * W, y = caso() * H, r = 4 + caso() * 16;
    const gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, `rgba(120,70,40,${0.15 + caso() * 0.25})`); gr.addColorStop(1, 'rgba(120,70,40,0)');
    g.fillStyle = gr; g.fillRect(x - r, y - r, 2 * r, 2 * r);
  }
  g.fillStyle = 'rgba(40,40,40,0.35)'; for (let y = 0; y < H; y += 64) g.fillRect(0, y, W, 1);   // giunti tra i fogli
  const t = new THREE.CanvasTexture(cv);
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4;
  return t;
}

// metallo dipinto (serbatoi, torri): grigio chiaro con colature di ruggine verso il basso; un pezzo = 6 × 6 m
function textureMetallo() {
  const W = 128, H = 128;
  const cv = document.createElement('canvas'); cv.width = W; cv.height = H;
  const g = cv.getContext('2d'), caso = casuale(97);
  g.fillStyle = '#c4c1b6'; g.fillRect(0, 0, W, H);
  for (let y = 0; y < H; y += 32) { g.fillStyle = 'rgba(70,70,64,0.3)'; g.fillRect(0, y, W, 1); }   // giunti delle lamiere
  for (let i = 0; i < 26; i++) { const x = caso() * W, y = caso() * H; g.fillStyle = `rgba(130,80,45,${0.1 + caso() * 0.2})`; g.fillRect(x, y, 1 + caso() * 2, 10 + caso() * 50); }
  const t = new THREE.CanvasTexture(cv);
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

// aggiungi: funzione facoltativa che riceve gli attrezzi (scatola, hangar, serbatoio, traliccio) e mette altri edifici
// nelle stesse tre chiamate di disegno (la usano le basi da zona di guerra, grafica/basi.js)
//
// Gli edifici si distruggono a colpi (Davide 23/11): `edificio(x, z, raggio, alto, vita)` apre un edificio e tutti i
// pezzi messi dopo (fino al prossimo) gli appartengono. Dopo l'unione si sa quali vertici sono suoi: quando cade, i
// suoi vertici si schiacciano a terra e si anneriscono (macerie bruciate), senza chiamate di disegno in più.
// Solo grafica: non entra nella simulazione (vedi scena.js, colpiEdifici).
export function creaEdifici(mondo, aggiungi = null) {
  const pareti = [], tetti = [], metalli = [];
  const elenchi = [pareti, tetti, metalli], edifici = [];
  let attuale = null;
  const edificio = (x, z, r, h, vita) => {
    attuale = { x, z, r, h, vita, y: quotaSuolo(mondo, x, z), parti: [], giu: false };
    edifici.push(attuale);
  };
  const fine = () => { attuale = null; };
  // (6/12) edifici col modello vero (hangar e torre di controllo fatti da Davide con Meshy: FLOTTA in grafica/flotta.js).
  // `sostituibile(nome, x, z, rot, misure, f)`: i pezzi in codice fatti dentro f restano finché il modello non arriva
  // (vestiModello, più sotto); poi spariscono e al loro posto c'è una copia del modello, allungata sulla stessa pianta
  // (misure: { w, d } in metri, o { alto }; verso: giro in più per le porte; tinta: colore che moltiplica la livrea).
  // L'edificio resta lo stesso: si colpisce e crolla come prima
  const posti = [];
  let posto = null;
  const sostituibile = (nome, x, z, rot, misure, f) => {
    posto = { nome, x, z, y: quotaSuolo(mondo, x, z), rot, verso: 0, tinta: null, ...misure, e: attuale, parti: [], copia: null };
    f();
    posti.push(posto);
    posto = null;
  };
  // ogni geometria riceve le coordinate di texture in metri (divise per la misura del pezzo di texture) e un colore
  const tinta = (g, hex) => {
    const c = new THREE.Color(hex), n = g.attributes.position.count, a = new Float32Array(n * 3);
    for (let i = 0; i < n; i++) { a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b; }
    g.setAttribute('color', new THREE.BufferAttribute(a, 3));
    return g;
  };
  const posa = (lista, g, x, z, rot, alzo = 0) => {
    g.rotateY(rot);
    g.translate(x, quotaSuolo(mondo, x, z) + alzo, z);
    const q = g.index ? g.toNonIndexed() : g;
    if (attuale) attuale.parti.push([elenchi.indexOf(lista), lista.length, q.attributes.position.count]);
    if (posto) posto.parti.push([elenchi.indexOf(lista), lista.length, q.attributes.position.count]);
    lista.push(q);
  };
  // scatola: pareti con le finestre (8 × 4 m a pezzo) e tetto piatto in lamiera (4 × 4 m a pezzo)
  const scatola = (x, z, w, d, h, rot, hex, tettoHex = '#c9cdc8', alzo = 0) => {
    const b = new THREE.BoxGeometry(w, h, d).translate(0, h / 2, 0);
    const uv = b.attributes.uv, n = b.attributes.normal, p = b.attributes.position;
    for (let i = 0; i < uv.count; i++) {
      const ny = Math.abs(n.getY(i)), nx = Math.abs(n.getX(i));
      if (ny > 0.5) uv.setXY(i, p.getX(i) / 4, p.getZ(i) / 4);
      else uv.setXY(i, (nx > 0.5 ? p.getZ(i) : p.getX(i)) / 8, p.getY(i) / 4);
    }
    // le facce in alto vanno nel gruppo dei tetti, le altre nelle pareti
    const g = b.toNonIndexed(), tetto = [], muri = [];
    const pos = g.attributes.position, nor = g.attributes.normal, u = g.attributes.uv;
    for (let t = 0; t < pos.count; t += 3) (nor.getY(t) > 0.5 ? tetto : muri).push(t);
    const prendi = (lista) => {
      const q = new THREE.BufferGeometry(), N = lista.length * 3;
      const pp = new Float32Array(N * 3), nn = new Float32Array(N * 3), uu = new Float32Array(N * 2);
      lista.forEach((t, k) => { for (let v = 0; v < 3; v++) { const s = t + v, d2 = k * 3 + v;
        pp.set([pos.getX(s), pos.getY(s), pos.getZ(s)], d2 * 3); nn.set([nor.getX(s), nor.getY(s), nor.getZ(s)], d2 * 3); uu.set([u.getX(s), u.getY(s)], d2 * 2); } });
      q.setAttribute('position', new THREE.BufferAttribute(pp, 3)); q.setAttribute('normal', new THREE.BufferAttribute(nn, 3)); q.setAttribute('uv', new THREE.BufferAttribute(uu, 2));
      return q;
    };
    posa(pareti, tinta(prendi(muri), hex), x, z, rot, alzo);
    posa(tetti, tinta(prendi(tetto), tettoHex), x, z, rot, alzo);
  };
  // un punto spostato di (lx lungo w, lz lungo d) nel riferimento ruotato di un edificio
  const sposta = (x, z, rot, lx, lz) => [x + lx * Math.cos(rot) + lz * Math.sin(rot), z - lx * Math.sin(rot) + lz * Math.cos(rot)];
  // opz (6/12): { verso, tinta } per il modello vero (vedi sostituibile); le porte ora le mette l'hangar stesso
  const hangar = (x, z, w, d, rot, hex = '#b9bab0', tettoHex = '#dfe3de', opz = {}) => {
    // (2/12) piazzali di cemento davanti alle due porte e sotto l'hangar: l'edificio poggia su qualcosa
    for (const v of [1, -1]) { const [px, pz] = sposta(x, z, rot, 0, v * (d / 2 + 9)); posa(metalli, tinta(new THREE.BoxGeometry(w * 1.1, 0.3, 18).translate(0, 0.05, 0), '#b4b1a6'), px, pz, rot); }
    posa(metalli, tinta(new THREE.BoxGeometry(w + 3, 0.35, d + 1).translate(0, 0.05, 0), '#a5a397'), x, z, rot);
    sostituibile('hangar', x, z, rot, { w, d, ...opz }, () => hangarInCodice(x, z, w, d, rot, hex, tettoHex));
  };
  const hangarInCodice = (x, z, w, d, rot, hex, tettoHex) => {
    // tettoie basse lungo i fianchi (officine, magazzini): rompono la scatola e danno la scala
    for (const v of [1, -1]) {
      const [px, pz] = sposta(x, z, rot, v * (w / 2 + 2.4), 0);
      scatola(px, pz, 4.8, d * 0.62, 3.6, rot, v > 0 ? '#a9a99e' : '#b3b1a4', '#8e8c80');
    }
    scatola(x, z, w, d, 6, rot, hex);
    // tetto a botte in lamiera: le onde della lamiera girano lungo l'arco
    const tetto = new THREE.CylinderGeometry(w / 2, w / 2, d, 16, 1, true, Math.PI / 2, Math.PI);
    tetto.rotateX(Math.PI / 2); tetto.scale(1, 0.45, 1); tetto.translate(0, 6, 0);
    const uv = tetto.attributes.uv;
    for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * Math.PI * w / 2 / 4, uv.getY(i) * d / 4);
    posa(tetti, tinta(tetto, tettoHex), x, z, rot);
    // sfiatatoi sul colmo
    for (const t of [-0.3, 0, 0.3]) { const [px, pz] = sposta(x, z, rot, 0, t * d); scatola(px, pz, 1.6, 2.2, 1.1, rot, '#8b8d86', '#77786f', 6 + w / 2 * 0.45 - 0.2); }
    porte(x, z, w, d, rot);
  };
  // baracca (26/11): pareti come la scatola, sopra un tetto a due falde in lamiera che sporge un poco, e il comignolo.
  // Prima le baracche erano scatole a tetto piatto: da vicino sembravano blocchi.
  const baracca = (x, z, w, d, h, rot, hex, tettoHex = '#8f8a7c') => {
    // (2/12) zoccolo di cemento e gradini all'ingresso: prima le baracche sembravano posate sull'erba
    posa(metalli, tinta(new THREE.BoxGeometry(w + 0.8, 0.7, d + 0.8).translate(0, 0.2, 0), '#8f8c82'), x, z, rot);
    { const [px, pz] = sposta(x, z, rot, w * 0.2, d / 2 + 0.9); posa(metalli, tinta(new THREE.BoxGeometry(2.2, 0.45, 1.4).translate(0, 0.1, 0), '#9a978c'), px, pz, rot); }
    scatola(x, z, w, d, h, rot, hex, tettoHex, 0.45);
    const sw = w / 2 + 0.6, sd = d / 2 + 0.6, colmo = h + Math.min(3, d * 0.32);
    // il colmo corre lungo w (il lato lungo); due falde + due timpani, uv in metri / 4
    const P = [
      [-sw, h, -sd], [sw, h, -sd], [sw, colmo, 0], [-sw, h, -sd], [sw, colmo, 0], [-sw, colmo, 0],
      [sw, h, sd], [-sw, h, sd], [-sw, colmo, 0], [sw, h, sd], [-sw, colmo, 0], [sw, colmo, 0],
      [-w / 2, h, d / 2], [-w / 2, h, -d / 2], [-w / 2, colmo - 0.3, 0],
      [w / 2, h, -d / 2], [w / 2, h, d / 2], [w / 2, colmo - 0.3, 0],
    ];
    const g = new THREE.BufferGeometry(), pos = [], uv = [];
    for (const [a, b, c] of P) { pos.push(a, b, c); uv.push(a / 4, (b + Math.abs(c)) / 4); }
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.computeVertexNormals();
    posa(tetti, tinta(g, tettoHex), x, z, rot, 0.45);
    // comignolo
    const cx = w * 0.3, cosr = Math.cos(rot), sinr = Math.sin(rot);
    scatola(x + cx * cosr, z - cx * sinr, 0.7, 0.7, 1.6, rot, '#6d625a', '#4b4540', colmo - 0.45);
  };
  // porte del hangar alle due testate: grandi pannelli scuri a doghe, un filo fuori dal muro
  const porte = (x, z, w, d, rot) => {
    for (const v of [1, -1]) {
      const ox = Math.sin(rot) * (d / 2 + 0.15) * v, oz = Math.cos(rot) * (d / 2 + 0.15) * v;
      scatola(x + ox, z + oz, w * 0.82, 0.3, 5.4, rot, '#56584f', '#56584f');
    }
  };
  const serbatoio = (x, z, r, h, hex = '#ffffff') => {
    if (attuale) attuale.carburante = true;   // (16/12) crollando scoppia in grande (scena.js → effetti.deposito)
    const s = new THREE.CylinderGeometry(r, r, h, 18).translate(0, h / 2, 0);
    const uv = s.attributes.uv;
    for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * Math.PI * 2 * r / 6, uv.getY(i) * h / 6);
    posa(metalli, tinta(s, hex), x, z, 0);
    // (2/12) tetto a cono basso e argine di terra tutto intorno (i depositi di carburante veri ce l'hanno)
    posa(metalli, tinta(new THREE.ConeGeometry(r * 1.02, r * 0.22, 18).translate(0, h + r * 0.11, 0), hex), x, z, 0);
    if (r >= 5) posa(metalli, tinta(new THREE.CylinderGeometry(r + 2.2, r + 5.5, 2.2, 20, 1, true).translate(0, 0.9, 0), '#9c8b68'), x, z, 0);
  };
  // traliccio (2/12): quattro gambe che si stringono verso l'alto e traversi ogni 8 m, al posto della piramide piena
  const traliccio = (x, z, h) => {
    const b = Math.max(1.4, h * 0.06), t = 0.35;
    for (const [sx, sz] of [[1, 1], [1, -1], [-1, 1], [-1, -1]]) {
      const g = new THREE.CylinderGeometry(0.12, 0.2, h, 4).translate(0, h / 2, 0);
      const p = g.attributes.position;
      for (let i = 0; i < p.count; i++) { const k = p.getY(i) / h, r = b + (t - b) * k; p.setX(i, p.getX(i) + sx * r); p.setZ(i, p.getZ(i) + sz * r); }
      posa(metalli, tinta(g, '#6e6f69'), x, z, 0);
    }
    for (let y = 6; y < h - 2; y += 8) {
      const r = b + (t - b) * y / h;
      for (const [w, d] of [[2 * r, 0.12], [0.12, 2 * r]]) for (const v of [1, -1]) {
        const ox = d > w ? v * r : 0, oz = w > d ? v * r : 0;
        posa(metalli, tinta(new THREE.BoxGeometry(w, 0.12, d).translate(ox, y, oz), '#6e6f69'), x, z, 0);
      }
    }
    posa(metalli, tinta(new THREE.CylinderGeometry(0.05, 0.05, 4, 3).translate(0, h + 2, 0), '#5a5b56'), x, z, 0);
  };
  // capanna Quonset (2/12): mezzo cilindro di lamiera ondulata con le testate di legno, la baracca simbolo delle
  // basi americane della guerra nel Pacifico
  const quonset = (x, z, lungo, rot, hex = '#9fa197') => {
    const r = 3.1;
    const g = new THREE.CylinderGeometry(r, r, lungo, 10, 1, true, Math.PI / 2, Math.PI);
    // con l'arco da π/2 a 3π/2 e la rotazione su X il mezzo cilindro guarda in alto (come il tetto dell'hangar)
    g.rotateX(Math.PI / 2); g.translate(0, 0.3, 0);
    const uv = g.attributes.uv;
    for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * Math.PI * r / 4, uv.getY(i) * lungo / 4);
    posa(tetti, tinta(g, hex), x, z, rot);
    for (const v of [1, -1]) {
      const t = new THREE.CircleGeometry(r, 10, 0, Math.PI).translate(0, 0.3, 0);
      if (v < 0) t.rotateY(Math.PI);
      t.translate(0, 0, v * lungo / 2);
      const tu = t.attributes.uv; for (let i = 0; i < tu.count; i++) tu.setXY(i, tu.getX(i) * 0.75, tu.getY(i) * 0.75);
      posa(pareti, tinta(t, '#cfc6ad'), x, z, rot);
    }
    posa(metalli, tinta(new THREE.BoxGeometry(2 * r + 0.8, 0.4, lungo + 0.8).translate(0, 0.1, 0), '#8f8c82'), x, z, rot);
  };
  // serbatoio dell'acqua su quattro gambe
  const torreAcqua = (x, z, h) => {
    for (const [sx, sz] of [[1, 1], [1, -1], [-1, 1], [-1, -1]]) posa(metalli, tinta(new THREE.BoxGeometry(0.35, h, 0.35).translate(sx * 2.4, h / 2, sz * 2.4), '#6c6a62'), x, z, 0);
    for (const y of [h * 0.35, h * 0.7]) for (const [w, d] of [[5.2, 0.15], [0.15, 5.2]]) for (const v of [1, -1])
      posa(metalli, tinta(new THREE.BoxGeometry(w, 0.15, d).translate(d > w ? v * 2.4 : 0, y, w > d ? v * 2.4 : 0), '#6c6a62'), x, z, 0);
    serbatoio(x, z, 3.4, 4.5, '#c8c6bc');
    // il serbatoio sta in cima: si sposta l'ultimo pezzo posato (cilindro e cono) all'altezza delle gambe
    for (const g of metalli.slice(-2)) g.translate(0, h, 0);
  };
  // un posto libero: sulla terra, lontano dalle piste
  const libero = (x, z, r) => quotaSuolo(mondo, x, z) > 1.6 && !vicinoPista(mondo, x, z, r);

  // Eastern Island: dentro il triangolo delle piste
  edificio(130, -40, 22, 14, 600); hangar(130, -40, 28, 40, 0.38, undefined, undefined, { verso: Math.PI });
  edificio(260, 60, 19, 12, 600); hangar(260, 60, 24, 34, 0.38, undefined, undefined, { verso: Math.PI });
  // torre di controllo: fusto, base, cabina a vetri scuri con il tetto che sporge, antenna (o il modello vero, 20 m)
  edificio(380, -120, 6, 20, 250);
  sostituibile('torre', 380, -120, 0.38, { alto: 20 }, () => {
    scatola(380, -120, 6, 6, 14, 0.38, '#d4cebd'); scatola(380, -120, 9, 9, 3, 0.38, '#a9a698');
    scatola(380, -120, 7.6, 7.6, 2.4, 0.38, '#2f3a40', '#2f3a40', 14); scatola(380, -120, 8.8, 8.8, 0.45, 0.38, '#bdb8a8', '#9d998c', 16.4);
    traliccio(380, -120, 22);
  });
  for (let k = 0; k < 6; k++) { edificio(-60 + k * 26, 120 + (k % 2) * 14, 9, 6, 200); baracca(-60 + k * 26, 120 + (k % 2) * 14, 18, 8, 3.2, 0.38, k % 2 ? '#c8c3b2' : '#d9d3c1'); }
  for (const [x, z, r] of [[-320, 40, 7], [-300, 62, 7], [-342, 64, 5]]) { edificio(x, z, r, 7, 120); serbatoio(x, z, r, r === 7 ? 6 : 5); }
  // (2/12) una fila di capanne Quonset dietro le baracche e il serbatoio dell'acqua
  for (let k = 0; k < 7; k++) {
    const x = -70 + k * 24, z = 168 + (k % 2) * 6;
    if (!libero(x, z, 14)) continue;
    edificio(x, z, 8, 4, 120); quonset(x, z, 14, 0.38, k % 3 ? '#9fa197' : '#a8a89c');
  }
  if (libero(430, -60, 10)) { edificio(430, -60, 5, 18, 200); torreAcqua(430, -60, 13); }
  fine();
  // ripari per gli aerei a ferro di cavallo, lungo le piste (sacchi di sabbia e terra)
  for (let k = 0; k < 8; k++) {
    const x = -500 + k * 120, z = 330 + k * 8;
    for (const [dx, dz, w, d] of [[-9, 0, 2, 16], [9, 0, 2, 16], [0, 7, 20, 2]]) scatola(x + dx, z + dz, w, d, 2.4, 0.1, '#a8987a', '#9c8d70');
  }

  // Sand Island: hangar degli idrovolanti sulla costa est, baracche, serbatoi e torri della radio
  edificio(-3020, -420, 30, 16, 700); hangar(-3020, -420, 36, 54, -0.2);
  edificio(-3050, -210, 30, 16, 700); hangar(-3050, -210, 36, 54, -0.2);
  fine();
  scatola(-2930, -300, 60, 14, 0.6, -0.2, '#a7a395', '#a7a395');   // scivolo per gli idrovolanti
  for (let k = 0; k < 10; k++) { const x = -3400 - (k % 5) * 70, z = -520 + Math.floor(k / 5) * 90; edificio(x, z, 17, 7, 220); baracca(x, z, 34, 12, 4, -0.2, k % 3 ? '#cfc9b6' : '#ddd5bf'); }
  for (const [x, z, r, h] of [[-3700, 250, 8, 7], [-3730, 275, 8, 7], [-3660, 280, 6, 6]]) { edificio(x, z, r, h, 120); serbatoio(x, z, r, h); }
  for (const [x, z] of [[-4900, -300], [-5050, -150]]) { edificio(x, z, 3, 60, 160); traliccio(x, z, 60); }
  // (2/12) capanne Quonset a schiera e un serbatoio dell'acqua vicino alle baracche
  for (let k = 0; k < 10; k++) {
    const x = -3380 - (k % 5) * 64, z = -330 + Math.floor(k / 5) * 26;
    if (!libero(x, z, 10)) continue;
    edificio(x, z, 8, 4, 120); quonset(x, z, 16, -0.2, k % 2 ? '#9fa197' : '#a7a89a');
  }
  if (libero(-3560, 120, 10)) { edificio(-3560, 120, 5, 18, 200); torreAcqua(-3560, 120, 14); }
  fine();

  if (aggiungi) aggiungi({ scatola, hangar, baracca, porte, serbatoio, traliccio, quonset, torreAcqua, libero, edificio, fine, sostituibile });
  fine();

  // (2/12, punto 5 delle tecniche da grande studio) i pezzi si uniscono per zona, in quadrati di CELLA metri, e non più
  // in una maglia sola per tutto il mondo: three.js scarta da solo le zone fuori inquadratura e fuori dal riquadro
  // delle ombre (prima i 15 mila triangoli di tutte le basi si disegnavano sempre, due volte con l'ombra, anche con le
  // basi alle spalle o a chilometri). Una chiamata di disegno per zona e per materiale
  const CELLA = 2000;
  const gruppo = new THREE.Group();
  const dove = [];   // per ogni lista, per ogni pezzo: [la maglia della sua zona, il suo primo vertice lì dentro]
  for (const [lista, map] of [[pareti, texturePareti()], [tetti, textureLamiera()], [metalli, textureMetallo()]]) {
    const mat = new THREE.MeshLambertMaterial({ vertexColors: true, map });
    const zone = new Map(), qui = [];
    lista.forEach((g, k) => {
      // la zona del pezzo: quella del suo centro
      const p = g.attributes.position; let sx = 0, sz = 0;
      for (let i = 0; i < p.count; i++) { sx += p.getX(i); sz += p.getZ(i); }
      const chiave = Math.floor(sx / p.count / CELLA) + ',' + Math.floor(sz / p.count / CELLA);
      if (!zone.has(chiave)) zone.set(chiave, []);
      zone.get(chiave).push(k);
    });
    for (const pezzi of zone.values()) {
      const m = new THREE.Mesh(mergeGeometries(pezzi.map(k => lista[k])), mat);
      // i vertici si mettono in fila nello stesso ordine dei pezzi
      let n = 0;
      for (const k of pezzi) { qui[k] = [m, n]; n += lista[k].attributes.position.count; }
      m.receiveShadow = true;
      gruppo.add(m);
    }
    dove.push(qui);
  }
  // un edificio crolla: i suoi vertici scendono a un quinto dell'altezza (macerie) e diventano color fuliggine
  function crolla(e) {
    if (e.giu) return;
    e.giu = true;
    const toccate = new Set();
    for (const [l, k, quanti] of e.parti) {
      const [m, da] = dove[l][k], p = m.geometry.attributes.position, c = m.geometry.attributes.color;
      // si tiene com'era, per rimetterlo in piedi al volo dopo (vedi ripristina)
      e.prima = e.prima || [];
      e.prima.push([m, da, p.array.slice(da * 3, (da + quanti) * 3), c.array.slice(da * 3, (da + quanti) * 3)]);
      for (let i = da; i < da + quanti; i++) {
        const y = p.getY(i);
        // un po' storto, come un tetto crollato da una parte
        p.setY(i, e.y + (y - e.y) * 0.18 + ((p.getX(i) - e.x) * 0.05));
        // (16/12) macerie annerite e bruciate: carbone caldo con un filo di brace, non il blu scuro di prima (la luce del cielo
        // è azzurra: su un nero puro il blu vinceva). Un po' di variazione da un vertice all'altro, come legno carbonizzato.
        const br = 0.5 + 0.5 * Math.sin(i * 12.9898), lum = (c.getX(i) + c.getY(i) + c.getZ(i)) / 3;
        c.setXYZ(i, 0.075 + lum * 0.14 + br * 0.03, 0.05 + lum * 0.10 + br * 0.015, 0.038 + lum * 0.07);
      }
      toccate.add(m);
    }
    for (const m of toccate) { m.geometry.attributes.position.needsUpdate = true; m.geometry.attributes.color.needsUpdate = true; }
    for (const r of posti) if (r.e === e && r.copia) copiaGiu(r, true);
  }
  // un volo nuovo sullo stesso mondo: tutto torna in piedi
  function ripristina() {
    const toccate = new Set();
    for (const e of edifici) {
      e.danno = 0;
      if (!e.giu) continue;
      for (const [m, da, pp, cc] of e.prima) { m.geometry.attributes.position.array.set(pp, da * 3); m.geometry.attributes.color.array.set(cc, da * 3); toccate.add(m); }
      e.prima = null; e.giu = false;
    }
    for (const m of toccate) { m.geometry.attributes.position.needsUpdate = true; m.geometry.attributes.color.needsUpdate = true; }
    // e.prima può tenere i pezzi in codice com'erano prima che arrivasse il modello: si richiudono
    for (const r of posti) if (r.copia) { nascondi(r); copiaGiu(r, false); }
  }

  // ---- (6/12) i modelli veri al posto dei pezzi in codice (vedi sostituibile) ----
  // i pezzi in codice di un posto si chiudono in un punto sotto terra: triangoli vuoti, né disegno né ombra
  function nascondi(r) {
    const toccate = new Set();
    for (const [l, k, quanti] of r.parti) {
      const [m, da] = dove[l][k], p = m.geometry.attributes.position;
      for (let i = da; i < da + quanti; i++) p.setXYZ(i, r.x, r.y - 30, r.z);
      toccate.add(m);
    }
    for (const m of toccate) m.geometry.attributes.position.needsUpdate = true;
  }
  const mm = new THREE.Matrix4(), mq = new THREE.Quaternion(), ms = new THREE.Vector3(), mp = new THREE.Vector3(), me = new THREE.Euler();
  const BIANCO = new THREE.Color(1, 1, 1), cc = new THREE.Color();
  // la copia di un posto in piedi o crollata (schiacciata a un quarto, un po' storta, color fuliggine), vicina e lontana
  function copiaGiu(r, giu) {
    const { vicino, lontano, i, s } = r.copia;
    me.set(giu ? 0.04 : 0, r.rot + r.verso, giu ? 0.06 : 0, 'YXZ');
    mq.setFromEuler(me);
    mp.set(r.x - vicino.parent.position.x, r.y - (giu ? 0.3 : 0), r.z - vicino.parent.position.z);
    ms.set(s[0], s[1] * (giu ? 0.25 : 1), s[2]);
    mm.compose(mp, mq, ms);
    cc.copy(r.tinta ? new THREE.Color(r.tinta) : BIANCO);
    if (giu) { const lum = (cc.r + cc.g + cc.b) / 3; cc.setRGB(0.075 + lum * 0.14, 0.05 + lum * 0.10, 0.038 + lum * 0.07); }
    for (const im of [vicino, lontano]) {
      if (!im) continue;
      im.setMatrixAt(i, mm); im.setColorAt(i, cc);
      im.instanceMatrix.needsUpdate = true; im.instanceColor.needsUpdate = true;
    }
  }
  // arriva il modello `nome` (geometria preparata da grafica/flotta.js e i suoi materiali): una copia per ogni posto, in
  // gruppi di copie per zona di ZONA_M metri. Ogni zona è un THREE.LOD: da vicino il modello, oltre LONTANO_M la sua
  // copia leggera (`lod`, un decimo dei triangoli); three.js scarta da solo le zone fuori inquadratura
  const ZONA_M = 900, LONTANO_M = 450, vestiti = new Set();
  function vestiModello(nome, g, mat, matLontano, ombre) {
    if (vestiti.has(nome)) return;
    const miei = posti.filter(r => r.nome === nome);
    if (!miei.length) return;
    vestiti.add(nome);
    if (!g.boundingBox) g.computeBoundingBox();
    const dim = g.boundingBox.getSize(new THREE.Vector3());
    const zone = new Map();
    for (const r of miei) {
      const k = Math.floor(r.x / ZONA_M) + ',' + Math.floor(r.z / ZONA_M);
      if (!zone.has(k)) zone.set(k, []);
      zone.get(k).push(r);
    }
    for (const lista of zone.values()) {
      const lod = new THREE.LOD();
      lod.position.set(lista.reduce((a, r) => a + r.x, 0) / lista.length, 0, lista.reduce((a, r) => a + r.z, 0) / lista.length);
      const fai = (geo, m) => {
        const im = new THREE.InstancedMesh(geo, m, lista.length);
        im.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(lista.length * 3).fill(1), 3);
        im.castShadow = !!ombre; im.receiveShadow = true;
        im.userData.condiviso = true;   // geometria e materiale sono del modello: chi butta il mondo non li tocca
        return im;
      };
      const vicino = fai(g, mat), lontano = g.userData.lod ? fai(g.userData.lod, matLontano || mat) : null;
      lod.addLevel(vicino, 0);
      if (lontano) lod.addLevel(lontano, LONTANO_M);
      gruppo.add(lod);
      lod.updateMatrixWorld(true);
      lista.forEach((r, i) => {
        // la scala: pianta (w × d) per gli hangar, altezza per la torre; l'altezza dell'hangar segue la pianta
        const s = r.alto ? [r.alto / dim.y, r.alto / dim.y, r.alto / dim.y]
          : [r.w / dim.x, Math.sqrt((r.w / dim.x) * (r.d / dim.z)), r.d / dim.z];
        r.copia = { vicino, lontano, i, s };
        nascondi(r);
        copiaGiu(r, !!(r.e && r.e.giu));
      });
      for (const im of [vicino, lontano]) if (im) { im.computeBoundingBox(); im.computeBoundingSphere(); }
    }
  }
  gruppo.userData.edifici = edifici;
  gruppo.userData.crolla = crolla;
  gruppo.userData.ripristina = ripristina;
  gruppo.userData.vestiModello = vestiModello;
  return gruppo;
}

// ---------------------------------------------------------------- piante

// una forma fatta di palle (icosaedri), con i colori dei vertici più scuri in basso e dentro (ombra della chioma)
function aPalle(palle, colore, seme) {
  const caso = casuale(seme), parti = [], c = new THREE.Color(colore), tmp = new THREE.Color();
  for (const [x, y, z, r] of palle) {
    // icosaedro semplice (20 triangoli: le piante sono migliaia) con le normali di una sfera, così non sembra sfaccettato
    const g = new THREE.IcosahedronGeometry(r, 0);
    const p = g.attributes.position, nor = g.attributes.normal, col = new Float32Array(p.count * 3);
    for (let i = 0; i < p.count; i++) {
      nor.setXYZ(i, p.getX(i) / r, p.getY(i) / r, p.getZ(i) / r);
      // un po' bitorzoluta (ogni vertice è ripetuto in più triangoli: si sposta con un rumore della posizione)
      const k = 1 + (h2(Math.round(p.getX(i) * 100), Math.round(p.getY(i) * 100 + p.getZ(i) * 37), seme) - 0.5) * 0.3;
      p.setXYZ(i, p.getX(i) * k, p.getY(i) * k, p.getZ(i) * k);
      const luce = 0.62 + 0.38 * (p.getY(i) / r * 0.5 + 0.5);
      tmp.copy(c).multiplyScalar(luce * (0.92 + caso() * 0.16));
      col[i * 3] = tmp.r; col[i * 3 + 1] = tmp.g; col[i * 3 + 2] = tmp.b;
    }
    g.setAttribute('color', new THREE.BufferAttribute(col, 3));
    g.translate(x, y, z);
    g.deleteAttribute('uv');
    parti.push(g);
  }
  return mergeGeometries(parti);
}

// la forma da lontano: un ottaedro (8 triangoli) con le normali di una sfera e i colori più scuri in basso
function aOttaedro(x, y, z, rx, ry, colore) {
  const g = new THREE.OctahedronGeometry(1, 0), p = g.attributes.position, nor = g.attributes.normal;
  const col = new Float32Array(p.count * 3), c = new THREE.Color(colore);
  for (let i = 0; i < p.count; i++) {
    nor.setXYZ(i, p.getX(i), p.getY(i), p.getZ(i));
    const luce = 0.62 + 0.38 * (p.getY(i) * 0.5 + 0.5);
    col[i * 3] = c.r * luce; col[i * 3 + 1] = c.g * luce; col[i * 3 + 2] = c.b * luce;
    p.setXYZ(i, x + p.getX(i) * rx, y + p.getY(i) * ry, z + p.getZ(i) * rx);
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.deleteAttribute('uv');
  return g;
}

// (2/12) le piante da lontano costano meno: del cespuglio basta la metà di sopra dell'ottaedro (4 triangoli, la metà di
// sotto sta sotto terra), il tronco è un cono a 3 facce (3 triangoli invece degli 8 di un ottaedro sottile)
function soloSopra(g) {
  const p = g.attributes.position, tieni = [];
  for (let f = 0; f < p.count; f += 3) if (Math.min(p.getY(f), p.getY(f + 1), p.getY(f + 2)) >= -1e-4) tieni.push(f, f + 1, f + 2);
  const n = new THREE.BufferGeometry();
  for (const nome of Object.keys(g.attributes)) {
    const a = g.attributes[nome], arr = new Float32Array(tieni.length * a.itemSize);
    tieni.forEach((v, i) => { for (let c = 0; c < a.itemSize; c++) arr[i * a.itemSize + c] = a.array[v * a.itemSize + c]; });
    n.setAttribute(nome, new THREE.BufferAttribute(arr, a.itemSize));
  }
  return n;
}
function aFusto(h, r, colore, piega = 0) {
  const g = new THREE.ConeGeometry(r, h, 3, 1, true).translate(0, h / 2, 0).toNonIndexed();
  const p = g.attributes.position, col = new Float32Array(p.count * 3), c = new THREE.Color(colore);
  for (let i = 0; i < p.count; i++) {
    const luce = 0.7 + 0.3 * p.getY(i) / h;
    col[i * 3] = c.r * luce; col[i * 3 + 1] = c.g * luce; col[i * 3 + 2] = c.b * luce;
    p.setX(i, p.getX(i) + piega * p.getY(i) / h);
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.deleteAttribute('uv');
  return g;
}

// palma da cocco (26/11, Davide: «gli alberi sono primordiali»): tronco curvo ad anelli, chioma di fronde arcuate
// piegate a V. Circa 150 triangoli (prima prova 270, troppi per il telefono): qualche centinaio e solo lungo le rive basse.
function formaPalma() {
  const parti = [], tmp = new THREE.Color();
  const H = 9, piega = 1.6;                  // altezza e quanto si piega il tronco (verso +x)
  const curva = y => piega * (y / H) * (y / H);
  // tronco: 5 lati, 4 anelli, più scuro ogni anello (le cicatrici delle foglie cadute)
  const tr = new THREE.CylinderGeometry(0.17, 0.3, H, 5, 4, true).translate(0, H / 2, 0);
  const tp = tr.attributes.position, tcol = new Float32Array(tp.count * 3);
  for (let i = 0; i < tp.count; i++) {
    const y = tp.getY(i);
    tp.setX(i, tp.getX(i) + curva(y));
    const anello = (Math.round(y / H * 4) % 2) ? 0.86 : 1;
    tmp.set('#7d6a52').multiplyScalar(anello * (0.75 + 0.25 * y / H));
    tcol[i * 3] = tmp.r; tcol[i * 3 + 1] = tmp.g; tcol[i * 3 + 2] = tmp.b;
  }
  tr.setAttribute('color', new THREE.BufferAttribute(tcol, 3)); tr.deleteAttribute('uv'); tr.computeVertexNormals();
  parti.push(tr.toNonIndexed());
  const cima = new THREE.Vector3(curva(H), H, 0);
  // fronde: 9 strisce di 3 tratti (7 fino al 2/12: la chioma sembrava rada), ognuna sale un poco e poi ricade
  // (parabola), larga al centro e a punta in fondo
  const N = 9, T = 3, L = 4.6;
  for (let f = 0; f < N; f++) {
    const a = f / N * Math.PI * 2 + (f % 2) * 0.25, dx = Math.cos(a), dz = Math.sin(a), lx = -dz, lz = dx;
    const alza = 0.9 - (f % 3) * 0.35;      // non tutte uguali: qualcuna più alta, qualcuna più cadente
    const pos = [], col = [];
    const punto = (t, lato) => {
      const r = t * L, w = 0.75 * Math.sin(Math.PI * Math.min(1, t * 1.15)) * lato;
      const y = cima.y + alza * t * 2.2 - 3.4 * t * t - Math.abs(w) * 0.35;   // piegata a V lungo la nervatura
      return [cima.x + dx * r + lx * w, y, dz * r + lz * w];
    };
    for (let k = 0; k < T; k++) {
      const t0 = k / T, t1 = (k + 1) / T;
      const c0 = punto(t0, 0), c1 = punto(t1, 0);
      for (const lato of [-1, 1]) {
        const e0 = punto(t0, lato), e1 = punto(t1, lato);
        pos.push(...c0, ...e0, ...c1, ...e0, ...e1, ...c1);
      }
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    const n = pos.length / 3, cc = new Float32Array(n * 3), nn = new Float32Array(n * 3);
    for (let i = 0; i < n; i++) {
      // più chiare in punta e sopra; normali verso l'alto: con la doppia faccia la fronda è illuminata dal sole da sotto e sopra
      const t = Math.hypot(pos[i * 3] - cima.x, pos[i * 3 + 2]) / L;
      tmp.set(f % 2 ? '#4f6e2f' : '#5d7a35').multiplyScalar(0.8 + 0.3 * t);
      cc[i * 3] = tmp.r; cc[i * 3 + 1] = tmp.g; cc[i * 3 + 2] = tmp.b;
      nn[i * 3] = dx * 0.3; nn[i * 3 + 1] = 0.95; nn[i * 3 + 2] = dz * 0.3;
    }
    g.setAttribute('color', new THREE.BufferAttribute(cc, 3)); g.setAttribute('normal', new THREE.BufferAttribute(nn, 3));
    parti.push(g);
  }
  return mergeGeometries(parti);
}

// le forme delle tre specie, fatte una volta sola (servono alle piante e alle loro sagome, vedi grafica/sagome.js)
let _forme = null;
export function formePiante() {
  if (_forme) return _forme;
  const cesp = aPalle([[0, 0.5, 0, 1.1], [0.85, 0.35, -0.2, 0.85]], '#5c7338', 5);
  // albero: tronco sottile e chioma a ciuffi, alta e un po' cadente
  const chioma = aPalle([[0, 9, 0, 2.6], [1.6, 7.6, 0.6, 2.0], [-1.4, 8, -0.8, 2.1], [0.2, 10.8, 0.3, 1.8]], '#3f5a2c', 6);
  const tronco = new THREE.CylinderGeometry(0.18, 0.32, 7, 5).translate(0, 3.5, 0);
  const tc = new Float32Array(tronco.attributes.position.count * 3).fill(0.3); for (let i = 0; i < tc.length; i += 3) { tc[i] = 0.36; tc[i + 1] = 0.3; tc[i + 2] = 0.24; }
  tronco.setAttribute('color', new THREE.BufferAttribute(tc, 3)); tronco.deleteAttribute('uv');
  const albero = mergeGeometries([tronco.toNonIndexed(), chioma.index ? chioma.toNonIndexed() : chioma]);
  // le forme da lontano di prima: restano se le sagome non si possono cuocere
  const cespLontano = soloSopra(aOttaedro(0.4, 0, -0.1, 1.5, 1.45, '#5c7338'));
  const alberoLontano = mergeGeometries([aFusto(7, 0.4, '#5c4d3d'), aOttaedro(0, 9, 0, 3.4, 2.6, '#3f5a2c')]);
  const palma = formaPalma();
  const palmaLontano = mergeGeometries([aFusto(9, 0.32, '#6f5e48', 1.6), aOttaedro(1.6, 9.2, 0, 4, 1.1, '#4f6e2f')]);
  _forme = { cesp, albero, palma, cespLontano, alberoLontano, palmaLontano };
  return _forme;
}

// cespugli (naupaka e macchia bassa) ovunque, alberi (Casuarina) a boschetti su Sand Island e sulla base nemica, palme
// sulle rive basse e (6/12) rocce sul vulcano della base nemica e sulle sue rive.
// Le forme: quelle vere dei modelli Meshy di Davide (grafica/piante.js, argomento `vere`) oppure, finché non arrivano o se
// il file manca, quelle in codice qui sopra (formePiante: cespuglio 40 triangoli, albero 90, palma 150).
// (7/12, Davide: «billboarding, octahedral impostors, foliage cards e LOD») Cinque livelli di dettaglio, come nei giochi
// grandi; le distanze sono parti di q.lodVicino (V) e cambiano con la qualità:
//   1. la forma VICINA (qualche centinaio di triangoli) fino a FASCE.vicina × V;
//   2. la forma MEDIA (un quarto dei triangoli) fino a FASCE.media × V; le forme in codice non ce l'hanno, e tengono la
//      vicina fin qui;
//   3. i CARTONCINI (4 fogli incrociati con la foto della pianta, 8 triangoli) fino a FASCE.cartoncini × V; non per le
//      palme (tronco piegato: sui fogli si sdoppiava), che passano subito alla sagoma;
//   4. la SAGOMA (2 triangoli con la foto presa dalla direzione giusta, tra 64) fino a FASCE.sagome × V;
//   5. il CARTELLO (2 triangoli sempre girati verso la camera, foto piccola) fino a q.lodLontano; oltre niente, la
//      foschia le ha già quasi coperte.
// Cartoncini, sagome e cartelli stanno in grafica/sagome.js e si disegnano con una chiamata sola per livello, tutte le
// specie insieme. Dalla forma media in poi tra un livello e l'altro non c'è scatto: nell'ultimo tratto di ogni fascia
// (SFUMA) le due forme si disegnano tutte e due e si spartiscono i pixel a puntini. Vicina e media invece si scambiano
// di netto: sono la stessa pianta con più o meno triangoli, e a quella distanza i puntini si vedrebbero più dello scambio.
const FASCE = { vicina: 0.45, media: 0.7, cartoncini: 2.2, sagome: 6 };
const SFUMA = { media: 0.12, cartoncini: 0.12, sagome: 0.12, cartelli: 0.1 };
// (2/12) Le piante stanno in celle di CELLA metri, e le copie da disegnare si scelgono dalle celle.
// (7/12) Due giri di liste. Quello VICINO (forme vere e cartoncini): solo le celle dentro l'inquadratura, rifatto ogni
// PASSO_V metri di camera o quando cambiano le celle viste. Quello LONTANO (sagome e cartelli, 2 triangoli l'una):
// tutte le celle fino a q.lodLontano, anche alle spalle, rifatto solo ogni PASSO_L metri. Prima c'era un giro solo, e
// girando la visuale tutte le copie di tutte le piante tornavano sulla scheda video quasi a ogni fotogramma; ora ci
// tornano solo le poche vicine, e i triangoli lontani fuori dallo schermo li scarta la scheda video senza disegnarli.
// Le liste prendono le piante un passo più in là della loro fascia: fino al prossimo giro nessuna resta senza forma.
const CELLA = 200, PASSO_V = 12, PASSO_L = 80;
// di una specie vera: le forme, il materiale e (le specie a ciuffi della prova del 15/12, foglie.js) il materiale dell'ombra
const vera = v => ({ vicina: v.vicina, media: v.media, mat: v.mat, alfa: !!v.alfa, ombraMat: v.ombraMat || null });

// lontane: le foto cotte in scena.js con cuociLontane (dalle forme vere se ci sono) o null; vere: caricaPiante() o null
export function creaPiante(mondo, quante, q = {}, lontane = null, vere = null) {
  const f = formePiante();
  const mat = new THREE.MeshLambertMaterial({ vertexColors: true });
  const matPalma = new THREE.MeshLambertMaterial({ vertexColors: true, side: THREE.DoubleSide });
  // (2/12, Davide: «più alberi») alberi da un terzo a metà dei cespugli, palme da un ottavo a un quinto; rocce un decimo
  const specie = vere ? [
    { n: 'cesp', ...vera(vere.cesp), max: quante },
    { n: 'albero', ...vera(vere.albero), max: Math.floor(quante / 2), ombra: true },
    { n: 'palma', ...vera(vere.palma), max: Math.floor(quante / 4), ombra: true, senzaCartoncini: true },
    { n: 'roccia', ...vera(vere.roccia), max: Math.floor(quante / 10), ombra: true },
  ] : [
    { n: 'cesp', vicina: f.cesp, media: null, mat, max: quante, lontana: f.cespLontano },
    { n: 'albero', vicina: f.albero, media: null, mat, max: Math.floor(quante / 2), lontana: f.alberoLontano, ombra: true },
    { n: 'palma', vicina: f.palma, media: null, mat: matPalma, max: Math.floor(quante / 4), lontana: f.palmaLontano, ombra: true, senzaCartoncini: true },
  ];
  for (const s of specie) { s.M = new Float32Array(s.max * 16); s.C = new Float32Array(s.max * 3); s.k = 0; }
  const [sC, sA, sP, sR] = specie;
  const caso = casuale(4242);
  const m = new THREE.Matrix4(), qq = new THREE.Quaternion(), sc = new THREE.Vector3(), p = new THREE.Vector3(), asse = new THREE.Vector3(0, 1, 0), c = new THREE.Color();
  const metti = (s, x, y, z, gx, gy, gz) => {
    m.compose(p.set(x, y, z), qq, sc.set(gx, gy, gz));
    m.toArray(s.M, s.k * 16); c.toArray(s.C, s.k * 3); s.k++;
  };
  // la tinta di ogni pianta si moltiplica al suo colore. Sulle forme in codice (colori dei vertici) una tinta giallo-verde;
  // sulle piante vere la texture ha già i suoi colori: si varia solo un poco la luce e il giallo (valori lineari; le chiome
  // di Meshy sono scure, si schiariscono anche sopra 1)
  const tintaVera = (luce, giallo) => { const v = luce[0] + caso() * luce[1], gl = 1 + (caso() - 0.5) * giallo; return c.setRGB(v * gl, v, v * (2 - gl) * 0.95); };
  // le isole pesano secondo la superficie
  const pesi = mondo.isole.map(i => (i.box.x1 - i.box.x0) * (i.box.z1 - i.box.z0));
  const totale = pesi.reduce((a, b) => a + b, 0);
  const scegli = () => { let r = caso() * totale; for (let i = 0; i < pesi.length; i++) { r -= pesi[i]; if (r <= 0) return mondo.isole[i]; } return mondo.isole[0]; };
  const finito = () => specie.every(s => s.k >= s.max);
  // (16/12) palme di riva: a gruppi lungo la costa, tra 4 e 24 m dentro la sabbia, fino a metà del tetto delle palme (il resto
  // le sparge il sorteggio qui sotto). Viste da bassa quota la riva con le palme in fila è quello che dà l'isola tropicale
  for (const k0 of puntiCosta(mondo)) {
    if (sP.k >= sP.max * 0.55) break;
    if (caso() > 0.22 * (macro(k0.x * 1.3, k0.z * 1.3, 9) > 0.45 ? 1 : 0.2)) continue;
    const d = 4 + caso() * 20, x = k0.x - k0.nx * d, z = k0.z - k0.nz * d, y = quotaSuolo(mondo, x, z);
    if (y < 1.3 || y > 5 || vicinoPista(mondo, x, z, 30)) continue;
    qq.setFromAxisAngle(asse, caso() * 6.28);
    const g = 0.8 + caso() * 0.5;
    if (vere) tintaVera([0.82, 0.2], 0.12); else c.setHSL(0.18 + caso() * 0.06, 0.25, 0.8 + caso() * 0.18);
    metti(sP, x, y - 0.2, z, g, g * (0.85 + caso() * 0.35), g);
  }
  let tentativi = 0;
  while (!finito() && tentativi++ < quante * 10) {
    const isola = scegli(), b = isola.box;
    const x = b.x0 + caso() * (b.x1 - b.x0), z = b.z0 + caso() * (b.z1 - b.z0);
    const y = quotaSuolo(mondo, x, z);
    if (y < 1.3 || vicinoPista(mondo, x, z, 30)) continue;
    qq.setFromAxisAngle(asse, caso() * 6.28);
    // (6/12) le rocce di Davide: sul vulcano della base nemica (sopra i 70 m solo roccia) e qualcuna sulle sue rive. Midway
    // è un atollo di sabbia e corallo: lì niente rocce
    const verde = (isola.nemica && !isola.corallo) || isola.giungla;   // (16/12, teatri) vulcano e giungla: roccia in alto, bosco fitto
    if (sR && verde && (y > 70 || (y < 6 && caso() < 0.18))) {
      if (sR.k < sR.max && caso() < 0.5) {
        // sul vulcano speroni di 10-25 m (piccole, su un monte di 165 m da lontano erano puntini), sulle rive massi
        const g = y > 70 ? 1.5 + caso() * 2.2 : 0.4 + caso() * 0.6;
        const v = 0.85 + caso() * 0.3;   // la texture è già pietra lavica (strumenti/prepara-piante.mjs): poca variazione
        c.setRGB(v, v, v);
        metti(sR, x, y - 0.3 * g, z, g, g * (0.6 + caso() * 0.6), g);
      }
      continue;
    }
    if (verde && y > 70) continue;          // sul vulcano, sopra, solo roccia
    const boschi = isola.nome !== 'Spit Island';   // 22/11 sera: alberi anche su Eastern Island, intorno alla base
    // palme: a gruppi, solo dove la terra è bassa (le rive), piegate in direzioni diverse
    if (y < 4.5 && macro(x * 1.7, z * 1.7, 7) > (isola.motu ? 0.38 : 0.55) && sP.k < sP.max) {
      const g = 0.8 + caso() * 0.45;
      if (vere) tintaVera([0.82, 0.2], 0.12); else c.setHSL(0.18 + caso() * 0.06, 0.25, 0.8 + caso() * 0.18);
      metti(sP, x, y - 0.2, z, g, g * (0.85 + caso() * 0.35), g);
      continue;
    }
    if (boschi && macro(x, z, 1) > (isola.giungla ? 0.36 : isola.motu ? 0.5 : isola.nome === 'Sand Island' ? 0.58 : 0.52) && sA.k < sA.max) {
      const g = 0.8 + caso() * 0.6;
      // tinta che si moltiplica ai colori dei vertici (o alla texture)
      if (vere) tintaVera([1.0, 0.3], 0.2); else c.setHSL(0.2 + caso() * 0.08, 0.3, 0.78 + caso() * 0.2);
      metti(sA, x, y - 0.3, z, g, g * (0.8 + caso() * 0.5), g);
    } else if (sC.k < sC.max) {
      const g = 0.6 + caso() * 1.3;
      if (vere) tintaVera([1.2, 0.4], 0.3); else c.setHSL(0.13 + caso() * 0.12, 0.35, 0.75 + caso() * 0.22);
      metti(sC, x, y - 0.25, z, g, g * (0.6 + caso() * 0.6), g);
    }
  }
  const V = q.lodVicino || 180, L = q.lodLontano || 5000;
  // celle: le piante di una specie si riordinano per cella, così una cella è un pezzo contiguo delle copie
  const celle = new Map();
  const cellaDi = (x, z) => Math.floor(x / CELLA) * 100003 + Math.floor(z / CELLA);
  let tutte = 0;
  specie.forEach((s, k) => {
    const n = s.k, M = s.M, C = s.C;
    const ordine = [...Array(n).keys()].sort((a, b) => cellaDi(M[a * 16 + 12], M[a * 16 + 14]) - cellaDi(M[b * 16 + 12], M[b * 16 + 14]));
    const matrici = new Float32Array(n * 16), colori = new Float32Array(n * 3);
    ordine.forEach((i, j) => { matrici.set(M.subarray(i * 16, i * 16 + 16), j * 16); colori.set(C.subarray(i * 3, i * 3 + 3), j * 3); });
    // ogni cella: da dove a dove nelle copie di questa specie, e il riquadro (con l'altezza delle piante)
    for (let j = 0; j < n; j++) {
      const x = matrici[j * 16 + 12], y = matrici[j * 16 + 13], z = matrici[j * 16 + 14], id = cellaDi(x, z);
      let ce = celle.get(id);
      if (!ce) celle.set(id, ce = { box: new THREE.Box3(), pezzi: specie.map(() => null), vista: false, lontana: false });
      ce.box.expandByPoint(p.set(x, y - 2, z)); ce.box.expandByPoint(p.set(x, y + 16, z));
      if (!ce.pezzi[k]) ce.pezzi[k] = [j, j];
      ce.pezzi[k][1] = j + 1;
    }
    s.matrici = matrici; s.colori = colori; s.tante = n; tutte += n;
  });

  // ---- i livelli: ognuno una maglia di copie con la sua lista, rifatta dal suo giro (0 vicino, 1 lontano)
  const gr = new THREE.Group();
  gr.userData.ombre = [];   // le maglie che fanno ombra in qualità alta (scena.js): alberi, palme, rocce; i cespugli no
  const giri = [specie.map(() => []), specie.map(() => [])], livelli = [];
  // condivisa: geometria e materiale (o la sua texture) servono ad altri mondi, chi butta questo non li deve buttare;
  // proprio: il materiale però è una copia fatta qui, e va buttato (vedi butta in scena.js)
  const maglia = (geo, materiale, capienza, condivisa, proprio) => {
    const im = new THREE.InstancedMesh(geo, materiale, Math.max(1, capienza));
    im.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(Math.max(1, capienza) * 3), 3);
    im.instanceMatrix.setUsage(THREE.DynamicDrawUsage); im.instanceColor.setUsage(THREE.DynamicDrawUsage);
    im.frustumCulled = false; im.count = 0;
    if (condivisa) im.userData.condiviso = true;
    if (proprio) im.userData.materialeProprio = true;
    gr.add(im);
    return im;
  };
  // di: i numeri delle specie che il livello prende; numeri: per le maglie di più specie, il numero di ognuna nelle foto
  const livello = (im, giro, di, numeri = null) => {
    const S = numeri ? im.geometry.attributes.specie : null;
    if (S) S.setUsage(THREE.DynamicDrawUsage);
    const l = { im, giro, numeri, M: im.instanceMatrix.array, C: im.instanceColor.array, S: S ? S.array : null,
      dati: [im.instanceMatrix, im.instanceColor, ...(S ? [S] : [])], n: 0, da2: -1, a2: 0 };
    for (const k of di) giri[giro][k].push(l);
    livelli.push(l);
    return l;
  };
  // le specie a ciuffi fanno ombra con la maschera dei ciuffi e il vento (foglie.js), non con il cartoncino intero
  const ombraFoglie = s => {
    if (!s.ombraMat) return;
    for (const l of [s.vicine, s.medie, s.gemelle]) if (l) l.im.customDepthMaterial = s.ombraMat;
  };
  // le foto cotte servono solo se ci sono tutte le specie di queste piante (se la cottura delle piante vere non è
  // riuscita restano quelle delle forme in codice, senza le rocce): altrimenti i tre livelli di prima, senza sfumare
  const numeri = lontane ? specie.map(s => lontane.nomi.indexOf(s.n)) : null;
  const sfumate = !!numeri && numeri.every(k => k >= 0);
  const fasce = {}, tutteLeSpecie = specie.map((s, k) => k);
  let piatte = null, portata = [V + PASSO_V, L + PASSO_L];
  if (sfumate) {
    for (const n of ['media', 'cartoncini', 'sagome', 'cartelli']) fasce[n] = new THREE.Vector4();
    // l'ultima forma vera prima dei cartoncini esce sfumando. Per le piante vere è la media: il materiale è del modello
    // (serve a tutti i mondi), qui se ne fa una copia con la sfumatura. Le forme in codice non hanno la media: esce la
    // vicina, con i materiali fatti qui sopra
    if (!vere) { sfumaMaglia(mat, fasce.media); sfumaMaglia(matPalma, fasce.media); }
    for (const [k, s] of specie.entries()) {
      s.vicine = livello(maglia(s.vicina, s.mat, s.tante, !!vere), 0, [k]);
      // la copia del materiale perde le aggiunte delle foglie (clone() non le copia): si rimettono prima della sfumatura
      if (s.media) s.medie = livello(maglia(s.media, sfumaMaglia(s.alfa ? rivestiFoglie(s.mat.clone()) : s.mat.clone(), fasce.media), s.tante, true, true), 0, [k]);
      if (s.ombra) gr.userData.ombre.push(s.vicine.im, ...(s.medie ? [s.medie.im] : []));
      // in qualità alta la forma media faceva ombra fino a V: dove ora ci sono i cartoncini (che non ne fanno) l'ombra
      // la fa una gemella della forma media che vede solo la luce (lo strato delle ombre), non la camera
      if (s.ombra && s.media && q.ombre >= 2048 && V > V * FASCE.media + PASSO_V) {
        const im = maglia(s.media, s.mat, s.tante, true, false);
        im.layers.set(STRATO_OMBRE);
        s.gemelle = livello(im, 0, [k]);
        gr.userData.ombre.push(im);
      }
      ombraFoglie(s);
    }
    // (7/12) le palme saltano i cartoncini: il tronco è piegato, e ognuno dei tre fogli lo mostra piegato verso il suo lato
    // (la foto di un foglio è la palma vista di fronte a lui): da sbieco si vedevano due o tre tronchi a ventaglio. La
    // sagoma invece prende la foto dalla direzione da cui la si guarda, e il tronco è uno. Per loro le sagome entrano
    // dove finisce la forma media, in una maglia a parte (una chiamata in più, 2 triangoli invece di 8 a palma)
    const conFogli = tutteLeSpecie.filter(k => !specie[k].senzaCartoncini), senzaFogli = tutteLeSpecie.filter(k => specie[k].senzaCartoncini);
    piatte = {
      cartoncini: livello(maglia(formaConSpecie(FOGLI, tutte), materialeCartoncini(lontane, fasce.cartoncini), tutte), 0, conFogli, numeri),
      sagome: livello(maglia(formaConSpecie(QUADRO, tutte), materialeSagome(lontane, fasce.sagome), tutte), 1, conFogli, numeri),
      cartelli: livello(maglia(formaConSpecie(QUADRO, tutte), materialeCartelli(lontane, fasce.cartelli), tutte), 1, tutteLeSpecie, numeri),
    };
    if (senzaFogli.length) {
      fasce.sagomeSubito = new THREE.Vector4();
      const quante = senzaFogli.reduce((a, k) => a + specie[k].tante, 0);
      piatte.sagomeSubito = livello(maglia(formaConSpecie(QUADRO, quante), materialeSagome(lontane, fasce.sagomeSubito), quante), 1, senzaFogli, numeri);
    }
  } else {
    for (const [k, s] of specie.entries()) {
      s.vicine = livello(maglia(s.vicina, s.mat, s.tante, !!vere), 0, [k]);
      if (s.media) s.medie = livello(maglia(s.media, s.mat, s.tante, true), 0, [k]);
      // da lontano la forma in codice di 4-11 triangoli, o la media delle piante vere
      s.lontane = livello(maglia(s.lontana || s.media || s.vicina, s.lontana ? mat : s.mat, s.tante, !s.lontana), 1, [k]);
      if (s.ombra) gr.userData.ombre.push(s.vicine.im, ...(s.medie ? [s.medie.im] : []));
      ombraFoglie(s);
    }
  }
  gr.userData.alberi = sA.vicine.im;   // (compatibilità) il primo che fa ombra
  gr.userData.piatte = piatte && Object.fromEntries(Object.entries(piatte).map(([n, l]) => [n, l.im]));   // per le prove
  gr.userData.specie = specie.map(s => ({ n: s.n, matrici: s.matrici, tante: s.tante }));   // per le prove (foto-alberi.mjs)

  // Le distanze dei livelli. d: { vicina, media, cartoncini, sagome } in metri (dove finisce ognuno). Si possono
  // cambiare a gioco acceso (le prove le spostano per confrontare): le sfumature e le liste le seguono
  const ultima = [new THREE.Vector3(1e9, 0, 0), new THREE.Vector3(1e9, 0, 0)];
  const tra = (l, da, a) => { l.da2 = da > 0 ? da * da : -1; l.a2 = a * a; };
  gr.userData.regola = d => {
    gr.userData.distanze = d;
    if (sfumate) {
      // ogni passaggio occupa l'ultimo tratto prima del confine: [confine × (1 - SFUMA), confine]
      const prima = n => (n === 'cartelli' ? L : d[n]) * (1 - SFUMA[n]), fine = n => n === 'cartelli' ? L : d[n];
      fasce.media.set(-2, -1, prima('media'), fine('media'));   // (-2, -1: è entrata da sempre)
      fasce.cartoncini.set(prima('media'), fine('media'), prima('cartoncini'), fine('cartoncini'));
      fasce.sagome.set(prima('cartoncini'), fine('cartoncini'), prima('sagome'), fine('sagome'));
      fasce.cartelli.set(prima('sagome'), fine('sagome'), prima('cartelli'), fine('cartelli'));
      if (fasce.sagomeSubito) fasce.sagomeSubito.set(prima('media'), fine('media'), prima('sagome'), fine('sagome'));
      for (const s of specie) {
        if (s.medie) { tra(s.vicine, 0, d.vicina); tra(s.medie, d.vicina, d.media + PASSO_V); }
        else tra(s.vicine, 0, d.media + PASSO_V);
        // le gemelle dell'ombra: da dove la lista della media finisce fino a V, come prima
        if (s.gemelle) tra(s.gemelle, d.media + PASSO_V, Math.max(V, d.media + PASSO_V));
      }
      tra(piatte.cartoncini, prima('media') - PASSO_V, d.cartoncini + PASSO_V);
      tra(piatte.sagome, prima('cartoncini') - PASSO_L, d.sagome + PASSO_L);
      if (piatte.sagomeSubito) tra(piatte.sagomeSubito, prima('media') - PASSO_L, d.sagome + PASSO_L);
      tra(piatte.cartelli, prima('sagome') - PASSO_L, L + PASSO_L);
      portata = [Math.max(d.cartoncini, V) + PASSO_V, L + PASSO_L];
    } else {
      for (const s of specie) {
        if (s.medie) { tra(s.vicine, 0, d.vicina); tra(s.medie, d.vicina, V); } else tra(s.vicine, 0, V);
        tra(s.lontane, V, L);
      }
      portata = [V, L];
    }
    ultima[0].setScalar(1e9); ultima[1].setScalar(1e9);
  };
  gr.userData.regola({ vicina: V * FASCE.vicina, media: V * FASCE.media, cartoncini: V * FASCE.cartoncini, sagome: Math.min(V * FASCE.sagome, L * 0.6) });

  const elencoCelle = [...celle.values()];
  // le celle si allargano un poco: un albero appena fuori dal bordo dello schermo fa ancora ombra dentro
  for (const ce of elencoCelle) ce.box.expandByScalar(20);
  const frustum = new THREE.Frustum(), pv = new THREE.Matrix4();
  // rifà le liste di un giro: ogni pianta delle celle buone va nei livelli che la vogliono a quella distanza (nelle
  // strisce di passaggio in due). Le copie si scrivono un numero alla volta: niente oggetti nuovi da buttare
  function rifai(giro, cam) {
    for (const l of livelli) if (l.giro === giro) l.n = 0;
    for (const ce of elencoCelle) {
      if (!(giro ? ce.lontana : ce.vista)) continue;
      for (let k = 0; k < specie.length; k++) {
        const pz = ce.pezzi[k], suoi = giri[giro][k];
        if (!pz || !suoi.length) continue;
        const M = specie[k].matrici, C = specie[k].colori;
        for (let i = pz[0]; i < pz[1]; i++) {
          const o = i * 16, dx = M[o + 12] - cam.x, dy = M[o + 13] - cam.y, dz = M[o + 14] - cam.z, d2 = dx * dx + dy * dy + dz * dz;
          for (let j = 0; j < suoi.length; j++) {
            const l = suoi[j];
            if (d2 < l.da2 || d2 >= l.a2) continue;
            const t = l.n++, mo = t * 16, co = t * 3, ci = i * 3;
            for (let e = 0; e < 16; e++) l.M[mo + e] = M[o + e];
            l.C[co] = C[ci]; l.C[co + 1] = C[ci + 1]; l.C[co + 2] = C[ci + 2];
            if (l.S) l.S[t] = l.numeri[k];
          }
        }
      }
    }
    for (const l of livelli) {
      if (l.giro !== giro) continue;
      l.im.count = l.n; l.im.visible = l.n > 0;   // una lista vuota non costa una chiamata di disegno
      // una lista vuota non si manda: un tratto lungo zero, per la scheda video, vuol dire «tutto»
      if (l.n) for (const a of l.dati) { a.clearUpdateRanges(); a.addUpdateRange(0, l.n * a.itemSize); a.needsUpdate = true; }
    }
  }
  // libera le copie sulla scheda video (le geometrie condivise restano): la chiama chi butta il mondo
  gr.userData.libera = () => { for (const o of gr.children) if (o.isInstancedMesh) o.dispose(); };
  // camera: la camera vera (per l'inquadratura); va bene anche un punto solo (Vector3: niente scarto dell'inquadratura)
  gr.userData.aggiorna = camera => {
    const cam = camera.isCamera ? camera.position : camera;
    let vicino = cam.distanceToSquared(ultima[0]) >= PASSO_V * PASSO_V, lontano = cam.distanceToSquared(ultima[1]) >= PASSO_L * PASSO_L;
    if (camera.isCamera) {
      camera.updateMatrixWorld();
      frustum.setFromProjectionMatrix(pv.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse));
    }
    // quali celle servono al giro vicino: quelle a portata e dentro l'inquadratura. Se sono cambiate, il giro si rifà
    for (const ce of elencoCelle) {
      const dist = ce.box.distanceToPoint(cam);
      const v = dist < portata[0] && (!camera.isCamera || frustum.intersectsBox(ce.box));
      if (v !== ce.vista) { ce.vista = v; vicino = true; }
      if (lontano) ce.lontana = dist < portata[1];
    }
    // senza sfumatura i livelli si toccano senza sovrapporsi: i due giri vanno rifatti insieme
    if (!sfumate && (vicino || lontano)) {
      if (!lontano) for (const ce of elencoCelle) ce.lontana = ce.box.distanceToPoint(cam) < portata[1];
      vicino = lontano = true;
    }
    if (vicino) { ultima[0].copy(cam); rifai(0, cam); }
    if (lontano) { ultima[1].copy(cam); rifai(1, cam); }
  };
  return gr;
}

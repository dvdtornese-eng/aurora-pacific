// Aurora Squadron: Pacific 1942 — l'ora del giorno e il tempo che cambiano durante la partita. Solo grafica.
//
// Davide (22/11): «che cambi il tempo mentre si gioca, si passa dalla mattina al pomeriggio, niente notte, e il cambio
// tra nuvoloso, pioggia, non pioggia, fulmini». (16/12) Ora ci sono anche alba, tramonto e notte con la luna, ma solo nelle
// missioni che li chiedono (`cielo` in sim/missioni-dati.js: ora fissa, livello e foschia): il volo libero resta di giorno.
//
// Il tempo di una partita si ricava da un seme (main.js lo sceglie a ogni volo e lo salva nel registro, così il replay
// rivede lo stesso cielo) e dal tempo della partita (passi / 60): niente stato nascosto, due chiamate con lo stesso
// istante danno lo stesso cielo. Non tocca la simulazione: la pioggia non cambia il volo né i colpi.
//
//   ora      dalle 7–12 di partenza scorre di un'ora ogni 75 s fino alle 17:30 e lì si ferma (niente tramonto)
//   livello  0 sereno, 1 nuvoloso, 2 pioggia, 3 temporale: quasi sempre sereno, ogni tanto passa una nuvolaglia o uno
//            scroscio che va via dopo un minuto (vedi programma), con 25 s di passaggio morbido
//
// Cosa muove: il sole (direzione, colore, forza: lo stesso vettore lo leggono cielo, mare, nuvole e ombre), la luce del
// cielo, i colori di cielo, mare, foschia e nuvole, la foschia più fitta con la pioggia; poi la pioggia vicino alla
// camera (una chiamata di disegno, le gocce si muovono nello shader), le gocce sul vetro (grafica/vetro.js: sul
// tettuccio in cabina, sulla lente della camera nelle altre visuali; le disegna la post-produzione, o senza di lei un
// canvas 2D sopra la scena) e i fulmini (lampo di luce, la saetta lontana e il tuono che arriva dopo, a 340 m/s).

import * as THREE from 'three';
import { rng } from '../sim/numeri.js';
import { programma, cielo, buio, liscio, direzioneSoleVett } from '../sim/sole.js';
import { CIELO_MODELLI } from './flotta.js';
import { creaVetro, RMAX } from './vetro.js';
import { creaLuceAria } from './luce-aria.js';
import { OMBRA } from './ombra-nuvole.js';

export const LIVELLI = ['sereno', 'nuvoloso', 'pioggia', 'temporale'];

// colori del cielo sereno lungo il giorno (ora → colori e forza del sole)
const GIORNO = [
  { ora: 4.5,  zenit: '#050a1c', cielo: '#0d1838', foschia: '#16213f', sole: '#a9bdf5', forza: 0.6 },
  { ora: 5.5,  zenit: '#2b3f6e', cielo: '#d28a72', foschia: '#f0b98c', sole: '#ffa763', forza: 1.2 },
  { ora: 6.5,  zenit: '#55809f', cielo: '#a3bccb', foschia: '#dccdb8', sole: '#ffd2a0', forza: 2.1 },
  { ora: 8.5,  zenit: '#5f93c2', cielo: '#9cc3dd', foschia: '#c9dbe3', sole: '#fff1d8', forza: 2.6 },
  { ora: 12,   zenit: '#4f8bc4', cielo: '#94c0de', foschia: '#c6dbe6', sole: '#fffaf0', forza: 2.9 },
  { ora: 15.5, zenit: '#5a8fc0', cielo: '#9cc2da', foschia: '#cfdbdf', sole: '#fff0d4', forza: 2.6 },
  { ora: 17.5, zenit: '#58799a', cielo: '#a9b9c2', foschia: '#e2cfb2', sole: '#ffcb8e', forza: 2.1 },
  { ora: 18.2, zenit: '#3d5183', cielo: '#e1926b', foschia: '#f2b07c', sole: '#ff9448', forza: 1.5 },
  { ora: 19.3, zenit: '#1a2450', cielo: '#5d4a73', foschia: '#8b5a63', sole: '#d8789a', forza: 0.9 },
  { ora: 20.5, zenit: '#050a1c', cielo: '#0d1838', foschia: '#16213f', sole: '#a9bdf5', forza: 0.6 },
].map(k => ({ ...k, zenit: new THREE.Color(k.zenit), cielo: new THREE.Color(k.cielo), foschia: new THREE.Color(k.foschia), sole: new THREE.Color(k.sole) }));

// i quattro tempi: colori del cielo coperto (null = quelli del giorno), quanto passa il sole, foschia, nuvole
const TEMPI = [
  { cielo: null, sole: 1, cielo2: 1, foschia: 1, chiaro: '#ffffff', ombra: '#9eabb7', mare: '#123e5c' },
  { zenit: '#6d8191', cielo: '#9eacb5', orizzonte: '#bcc5ca', sole: 0.45, cielo2: 0.85, foschia: 1.25, chiaro: '#e3e8ec', ombra: '#7f8b95', mare: '#173f57' },
  { zenit: '#55626c', cielo: '#7f8a92', orizzonte: '#9ba3a8', sole: 0.2, cielo2: 0.72, foschia: 1.9, chiaro: '#b9c0c5', ombra: '#5f6971', mare: '#1b3a4b' },
  { zenit: '#3b444c', cielo: '#5c656c', orizzonte: '#7a8288', sole: 0.1, cielo2: 0.6, foschia: 2.35, chiaro: '#9aa2a8', ombra: '#4a5259', mare: '#1c3240' },
].map(t => ({ ...t, zenit: t.zenit && new THREE.Color(t.zenit), cielo: t.zenit ? new THREE.Color(t.cielo) : null,
  orizzonte: t.orizzonte && new THREE.Color(t.orizzonte), chiaro: new THREE.Color(t.chiaro), ombra: new THREE.Color(t.ombra), mare: new THREE.Color(t.mare) }));


// (16/12) programma(), cielo(), buio() e la direzione del sole stanno in sim/sole.js: la simulazione ci legge l'ora e il
// sole dei nemici che attaccano dal sole, la grafica lo stesso cielo.
export { VELATO, programma, cielo, buio } from '../sim/sole.js';
export function direzioneSole(ora, v) { const d = direzioneSoleVett(ora); return v.set(d[0], d[1], d[2]); }

function giorno(ora, k, chi) {
  let i = 0;
  while (i < GIORNO.length - 2 && ora > GIORNO[i + 1].ora) i++;
  const a = GIORNO[i], b = GIORNO[i + 1];
  const f = liscio(a.ora, b.ora, ora);
  return k.copy(a[chi]).lerp(b[chi], f);
}

// ---------------------------------------------------------------- pioggia vicino alla camera

// Davide (27/11): «la pioggia sembra andare verso l'alto»; e il 30/11: «deve cadere giù». Ogni goccia è un segmento
// dentro una scatola di LATO metri intorno alla camera (un po' spostata in avanti, dove si guarda). La scatola è ferma
// nel mondo: le gocce cadono a CADUTA m/s e l'aereo le attraversa; quando una esce da un lato rientra dall'altro (fract
// nello shader), così la scatola segue la camera senza spostare nulla dalla CPU. Il conto che lega la scatola al mondo
// (ancora) si fa in JavaScript, in doppia precisione: nello shader, a 20 km dall'origine, fract perderebbe i decimali.
// La scia di ogni goccia è il tratto fatto rispetto alla camera in un attimo (SCIA secondi, come l'otturatore):
// da ferma una lineetta che cade, in volo una riga che arriva da davanti. Il punto da cui le righe sembrano uscire
// sta tanto più in alto quanto più le gocce cadono veloci rispetto all'aereo: a 14 m/s era circa 9° sopra la rotta, quindi
// nel terzo alto dello schermo le gocce salivano; a 40 m/s (pioggia battente vista a velocità di crociera, non quella
// vera di una goccia) sale a circa 26°, sopra quasi tutta la visuale. Le poche righe che sullo schermo salgono ancora
// si vedono appena (lo shader confronta testa e coda già proiettate). Sottili: chiare e trasparenti, più tenui
// lontano; spariscono vicino alla camera (vicino, metri per visuale: in cabina non entrano nel tettuccio).
const LATO = 70, CADUTA = 40, SCIA = 0.02;
function creaPioggia(quante) {
  const pos = new Float32Array(quante * 6), seme = new Float32Array(quante * 8);
  const caso = rng(77);
  for (let i = 0; i < quante; i++) {
    const x = caso(), y = caso(), z = caso(), n = i / quante;
    for (let k = 0; k < 2; k++) {
      seme.set([x, y, z, n], (i * 2 + k) * 4);
      pos[(i * 2 + k) * 3 + 1] = k;   // 0 la goccia, 1 la coda
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  g.setAttribute('seme', new THREE.BufferAttribute(seme, 4));
  const mat = new THREE.ShaderMaterial({
    uniforms: { davanti: { value: new THREE.Vector3() }, ancora: { value: new THREE.Vector3() }, scia: { value: new THREE.Vector3() },
      forza: { value: 0 }, vicino: { value: 0.3 }, colore: { value: new THREE.Color('#d3dbe0') } },
    vertexShader: `
      attribute vec4 seme; uniform vec3 davanti, ancora, scia; uniform float forza, vicino; varying float vA;
      void main() {
        vec3 o = fract(seme.xyz - ancora) - 0.5;              // dove sta nella scatola, fermo nel mondo
        vec3 rH = davanti + o * ${LATO.toFixed(1)};            // la testa, rispetto alla camera
        vec3 rT = rH + scia;                                   // la coda: dov'era un attimo fa
        float d = length(rH);
        vec4 pH = projectionMatrix * vec4(mat3(viewMatrix) * rH, 1.0);
        vec4 pT = projectionMatrix * vec4(mat3(viewMatrix) * rT, 1.0);
        // una riga che sullo schermo sale (testa più in alto della coda) si vede appena: la pioggia scende.
        // Testa e coda fanno lo stesso conto, quindi la riga intera ha la stessa trasparenza
        float sale = pH.w > 0.0 && pT.w > 0.0 ? step(pT.y / pT.w, pH.y / pH.w) : 0.0;
        vA = step(seme.w, forza) * (1.0 - position.y) * smoothstep(0.5, 0.32, length(o))
          * smoothstep(vicino, vicino * 2.5, d) * mix(1.0, 0.55, smoothstep(8.0, 40.0, d)) * mix(1.0, 0.25, sale);
        gl_Position = position.y > 0.5 ? pT : pH;
      }`,
    fragmentShader: `uniform vec3 colore; varying float vA; void main() { if (vA < 0.01) discard; gl_FragColor = vec4(colore, vA * 0.45); }`,
    transparent: true, depthWrite: false, fog: false,
  });
  const m = new THREE.LineSegments(g, mat);
  m.frustumCulled = false; m.renderOrder = 3; m.visible = false;
  return m;
}
const modulo = (x, l) => ((x % l) + l) % l;

// ---------------------------------------------------------------- le tende di pioggia sotto le nuvole scure

// (16/12, tempeste) Davide vuole il temporale «da film»: sotto le nuvole nere pendono grandi tende di pioggia, lontane,
// che si vedono cadere e passano col vento. Un solo disegno: fino a 8 teli verticali (ognuno un nastro largo da 1,3 a 2 km
// e alto ALTEZZA m) sempre rivolti alla camera, con righe di pioggia che scorrono verso il basso nello shader, un velo
// morbido tra le righe e i bordi che sfumano. Niente puntini. I teli sono fermi nel mondo (portati piano dal vento);
// quando uno resta a più di 6 km dalla camera salta dall'altra parte e riappare già sfumato (distanza), senza che si veda.
// Se la missione ha le celle di temporale della simulazione (regole 62) i primi tre teli stanno sopra quelle.
const TENDE = 8, ALTEZZA = 1100, GIRO = 12000;
function creaTende() {
  const pos = new Float32Array(TENDE * 4 * 3), idx = [];
  for (let i = 0; i < TENDE; i++) {
    pos.set([-1, 0, i, 1, 0, i, -1, 1, i, 1, 1, i], i * 12);
    idx.push(i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 1, i * 4 + 3, i * 4 + 2);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  g.setIndex(idx);
  const base = Array.from({ length: TENDE }, () => new THREE.Vector4());
  const mat = new THREE.ShaderMaterial({
    uniforms: { base: { value: base }, tempo: { value: 0 }, colore: { value: new THREE.Color('#7d8991') }, lampo: { value: 0 } },
    vertexShader: `
      uniform vec4 base[${TENDE}]; varying vec3 vQ; varying float vD;
      void main() {
        vec4 b = base[int(position.z)];
        vec2 verso = b.xy - cameraPosition.xz; float d = max(length(verso), 1.0);
        vec2 lato = vec2(-verso.y, verso.x) / d;
        vec3 w = vec3(b.x + lato.x * position.x * b.z, position.y * ${ALTEZZA.toFixed(1)}, b.y + lato.y * position.x * b.z);
        vQ = vec3(position.x, position.y, position.z + b.w * 0.0 + fract(b.x * 0.0013 + b.y * 0.0007));   // z: un numero a testa per le righe
        vD = d * (b.w > 0.0 ? 1.0 : 1e5);   // b.w 0 = telo spento: lontanissimo, sfuma via
        gl_Position = projectionMatrix * viewMatrix * vec4(w, 1.0);
      }`,
    fragmentShader: `
      uniform float tempo, lampo; uniform vec3 colore; varying vec3 vQ; varying float vD;
      float caso(float x) { return fract(sin(x * 12.9898) * 43758.5453); }
      void main() {
        float u = vQ.x, v = vQ.y, seme = vQ.z;
        float dist = smoothstep(500.0, 1500.0, vD) * (1.0 - smoothstep(4300.0, 5800.0, vD));
        if (dist < 0.01) discard;
        // il telo si inclina un poco col vento e si restringe in alto, dove si perde nella nuvola
        float x = u * 0.5 + 0.5 + v * 0.07;
        float cx = x * 240.0, colonna = floor(cx), h = caso(colonna + seme * 31.0);
        // righe di pioggia che cadono (v cresce verso l'alto: la fase sale col tempo, quindi il disegno scende)
        float filo = smoothstep(0.0, 0.3, fract(cx)) * smoothstep(1.0, 0.7, fract(cx));   // un filo sottile per colonna
        float riga = filo * smoothstep(0.35, 0.95, fract(v * (0.8 + h * 1.4) + tempo * (0.25 + h * 0.35) + h * 9.0)) * (0.3 + 0.7 * h);
        // il velo: una massa morbida, più densa in basso e a chiazze, che scorre piano
        float chiazza = 0.5 + 0.5 * sin(x * 9.0 + seme * 5.0 + tempo * 0.15) * sin(v * 3.5 - tempo * 0.35 + seme);
        float corpo = (0.42 + 0.45 * chiazza) * (1.0 - 0.45 * v);
        float bordo = smoothstep(1.0, 0.45, abs(u)) * smoothstep(0.0, 0.07, v) * (1.0 - smoothstep(0.78, 1.0, v));
        float a = (corpo * 0.8 + riga * 0.7) * bordo * dist;
        vec3 c = colore * (0.75 + 0.35 * riga) + vec3(0.75, 0.82, 1.0) * lampo;
        gl_FragColor = vec4(c, clamp(a * 0.95, 0.0, 0.85));
      }`,
    transparent: true, depthWrite: false, fog: false, side: THREE.DoubleSide,
  });
  const m = new THREE.Mesh(g, mat);
  m.frustumCulled = false; m.renderOrder = 2; m.visible = false;
  m.userData.base = base;
  return m;
}

// ---------------------------------------------------------------- la saetta

// (16/12) la saetta: un nucleo sottile a zigzag dalla base delle nuvole al mare, un alone largo e tenue attorno, tre rami che si staccano
// a metà altezza. Tutto in un solo disegno (strisce con il colore su ogni vertice, somma di luce); la larghezza cresce con la distanza,
// così da vicino è un filo e da lontano resta una riga visibile.
function creaSaetta() {
  const PUNTI = 18, STRISCE = 5;   // 0 alone, 1 nucleo, 2-4 rami
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(STRISCE * PUNTI * 2 * 3), 3));
  g.setAttribute('color', new THREE.BufferAttribute(new Float32Array(STRISCE * PUNTI * 2 * 3), 3));
  const idx = [];
  for (let k = 0; k < STRISCE; k++) for (let i = 0; i < PUNTI - 1; i++) { const a = (k * PUNTI + i) * 2; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); }
  g.setIndex(idx);
  const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ color: '#ffffff', vertexColors: true, transparent: true, blending: THREE.AdditiveBlending,
    depthWrite: false, side: THREE.DoubleSide, fog: false, toneMapped: false }));
  m.frustumCulled = false; m.visible = false; m.renderOrder = 1;
  const p = [], lato = new THREE.Vector3(), verso = new THREE.Vector3();
  const ALONE = [0.2, 0.28, 0.5], NUCLEO = [1, 1, 1], RAMO = [0.62, 0.7, 0.95];
  // una striscia: punti (x,y,z) in p, larghezza metà `l` in m (con affusolamento verso la fine), colore c
  function striscia(k, pts, l, c, fine) {
    const a = g.attributes.position.array, col = g.attributes.color.array;
    for (let i = 0; i < PUNTI; i++) {
      const w = l * (fine ? 1 - 0.95 * i / (PUNTI - 1) : (i === PUNTI - 1 ? 0.4 : 1));
      const o = (k * PUNTI + i) * 6, q = i * 3;
      a[o] = pts[q] - lato.x * w; a[o + 1] = pts[q + 1]; a[o + 2] = pts[q + 2] - lato.z * w;
      a[o + 3] = pts[q] + lato.x * w; a[o + 4] = pts[q + 1]; a[o + 5] = pts[q + 2] + lato.z * w;
      for (let t = 0; t < 2; t++) { col[o + t * 3] = c[0]; col[o + t * 3 + 1] = c[1]; col[o + t * 3 + 2] = c[2]; }
    }
  }
  m.userData.disegna = (x, z, camera) => {
    p.length = 0;
    let px = x, pz = z;
    for (let i = 0; i < PUNTI; i++) {
      const y = 750 * (1 - i / (PUNTI - 1));
      p.push(px, y, pz);
      px += (Math.random() - 0.5) * 90; pz += (Math.random() - 0.5) * 90;
    }
    verso.set(camera.position.x - x, 0, camera.position.z - z);
    const d = Math.max(150, verso.length()); verso.normalize();
    lato.set(-verso.z, 0, verso.x);
    const nucleo = 0.5 + d * 0.0011;   // metà larghezza: ~1 m a 400 m, ~5 m a 4 km
    striscia(0, p, nucleo * 7, ALONE, false);
    striscia(1, p, nucleo, NUCLEO, false);
    for (let r = 0; r < 3; r++) {
      const da = 3 + Math.floor(Math.random() * 7), ramo = [];
      let bx = p[da * 3], bz = p[da * 3 + 2];
      const ang = Math.random() * 6.283, dx = Math.cos(ang) * 55, dz = Math.sin(ang) * 55;
      for (let i = 0; i < PUNTI; i++) {
        const y = p[da * 3 + 1] * (1 - i / (PUNTI - 1) * 0.75);
        ramo.push(bx, y, bz);
        bx += dx * 0.5 + (Math.random() - 0.5) * 60; bz += dz * 0.5 + (Math.random() - 0.5) * 60;
      }
      striscia(2 + r, ramo, nucleo * 0.45, RAMO, true);
    }
    g.attributes.position.needsUpdate = true; g.attributes.color.needsUpdate = true;
  };
  return m;
}

// ---------------------------------------------------------------- gocce sul vetro senza post-produzione

// Qualità bassa (o telefono in affanno, risparmio 3): le gocce di grafica/vetro.js disegnate su un canvas 2D sopra la
// scena, a mezza risoluzione e solo quando si muovono. Una goccia è sempre lo stesso sprite, fatto una volta sola e
// ridimensionato (drawImage), non una sfumatura nuova per goccia: velo chiaro, bordo scuro, un puntino di luce.
function creaTela(tela) {
  if (!tela) return { disegna() {} };
  const g = tela.getContext('2d');
  const sprite = document.createElement('canvas');
  sprite.width = sprite.height = 64;
  const s = sprite.getContext('2d');
  // il corpo: chiaro in basso (dentro una goccia il cielo sta sotto, capovolto), scuro verso il bordo
  let gr = s.createRadialGradient(32, 40, 2, 32, 32, 31);
  gr.addColorStop(0, 'rgba(236,242,247,0.34)'); gr.addColorStop(0.62, 'rgba(206,216,224,0.16)');
  gr.addColorStop(0.86, 'rgba(28,38,46,0.42)'); gr.addColorStop(1, 'rgba(28,38,46,0)');
  s.fillStyle = gr; s.beginPath(); s.arc(32, 32, 31, 0, 6.283); s.fill();
  gr = s.createRadialGradient(24, 21, 0, 24, 21, 8);
  gr.addColorStop(0, 'rgba(255,255,255,0.9)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
  s.fillStyle = gr; s.fillRect(14, 11, 20, 20);
  let accesa = false;
  // mostra: false = tela spenta (piove la post-produzione, o non ci sono gocce); cambiate: le gocce si sono mosse
  function disegna(gocce, mostra, cambiate, lente) {
    if (!mostra || !gocce.n) {
      if (accesa) { tela.style.opacity = '0'; g.clearRect(0, 0, tela.width, tela.height); accesa = false; }
      return;
    }
    if (accesa && !cambiate) return;
    const w = Math.max(1, Math.round(window.innerWidth / 2)), h = Math.max(1, Math.round(window.innerHeight / 2));
    if (tela.width !== w || tela.height !== h) { tela.width = w; tela.height = h; }
    if (!accesa) { tela.style.opacity = '1'; accesa = true; }
    g.clearRect(0, 0, w, h);
    const sx = w / gocce.W, sy = h / gocce.H;
    for (let i = 0; i < gocce.n; i++) {
      const r = gocce.R[i] * sx * 1.1;
      g.globalAlpha = (lente ? 0.7 : 1) * (gocce.VITA[i] > 0 ? 0.75 : 1);
      g.drawImage(sprite, gocce.X[i] * sx - r, (gocce.H - gocce.Y[i]) * sy - r, r * 2, r * 2);
    }
    g.globalAlpha = 1;
  }
  return { disegna };
}

// ---------------------------------------------------------------- il regista del cielo

// pezzi: { scena, camera, sole, luceCielo, cieloMat, mareMat, nuvoleMat: [], foschia, comuni, soleDir, macchia, q, vetro }
export function creaMeteo(pezzi) {
  const { scena, sole, luceCielo, cieloMat, mareMat, nuvoleMat, foschia, comuni, soleDir, q } = pezzi;
  const gocceTot = q.ombre >= 2048 ? 3200 : q.ombre ? 2000 : 1000;
  const pioggia = creaPioggia(gocceTot);
  const saetta = creaSaetta();
  const tende = creaTende();
  const luce = creaLuceAria(scena);   // (16/12) nebbia bassa, arcobaleno, raggi di sole (grafica/luce-aria.js)
  scena.add(pioggia, saetta, tende);
  const ancore = (() => { const c = rng(91); return Array.from({ length: TENDE }, () => [c() * GIRO, c() * GIRO, 650 + c() * 450]); })();
  let celle = null, tendeMax = TENDE;   // celle di temporale della simulazione (null = nessuna); tendeMax: meno teli sul telefono in affanno
  let caduta = 0;   // metri di pioggia caduti (modulo LATO)
  // le gocce sul vetro: la simulazione (grafica/vetro.js) e, senza post-produzione, il canvas 2D. Con la
  // post-produzione (collegaVetro) la simulazione scrive la mappa che legge l'effetto delle gocce
  let vetro = creaVetro(), schermo = null, aspetto = 16 / 9, ultimaVista = null;
  const tela = creaTela(pezzi.vetro);
  const lampoDom = pezzi.lampo;
  const nebbiaBase = comuni.nebbiaDens.value;
  const DENS_FOSCHIA = 0.78;   // (17/12) scena sbiadita a 1200–1500 m: 22% di nebbia in meno, la distanza resta ma i colori reggono

  // colori di lavoro (niente oggetti nuovi a ogni fotogramma)
  const k = { zenit: new THREE.Color(), cielo: new THREE.Color(), foschia: new THREE.Color(), sole: new THREE.Color(), a: new THREE.Color(), b: new THREE.Color() };
  const sabbia = mareMat.uniforms.colSabbia.value.clone(), sabbiaGrigia = new THREE.Color('#7f8279');
  const luceNotte = new THREE.Color('#6f86d6');
  const bianco = new THREE.Color('#e9eeff'), cieloLuce = new THREE.Color('#dcecf7'), cieloGrigio = new THREE.Color('#aeb6bc');

  let prog = programma(1), forzaProva = {};
  let lampo = 0, prossimoLampo = 8, tuoni = [], tempoUltimo = -1, rifai = -1, lampoX = 0, lampoZ = 0;   // dove è caduto l'ultimo fulmine (le nuvole vicine si accendono dentro)
  let mareSim = 0;   // 0..1, dalla simulazione (impostaMare)
  const stato = { ora: 8, livello: 0, pioggia: 0, temporale: 0, buio: 0, furia: 0 };   // furia 0..1: quanto è tempesta (mare, vento, audio)

  function reimposta(seme, forza = forzaProva) {
    forzaProva = forza;
    prog = programma(seme, forza);
    lampo = 0; prossimoLampo = 6 + Math.random() * 6; tuoni = []; tempoUltimo = -1; rifai = -1; celle = null; luce.reimposta();
    vetro.svuota();
  }

  // il colore di un livello intero: 0 i colori del giorno, gli altri il grigio di quel tempo con un filo del giorno
  function tinta(liv, chi, giornoCol, out) {
    const t = TEMPI[liv];
    if (!t.zenit) return out.copy(giornoCol);
    return out.copy(t[chi]).lerp(giornoCol, 0.18);
  }
  function mescola(livello, chi, giornoCol, out) {
    const i = Math.min(2, Math.floor(livello)), f = livello - i;
    tinta(i, chi, giornoCol, out);
    return out.lerp(tinta(i + 1, chi, giornoCol, k.b), f);
  }
  const misto = (livello, chi) => { const i = Math.min(2, Math.floor(livello)), f = livello - i; return TEMPI[i][chi] + (TEMPI[i + 1][chi] - TEMPI[i][chi]) * f; };

  // i teli di pioggia: quanti (di più col temporale), dove (fermi nel mondo, portati dal vento; i primi tre sopra le celle
  // della simulazione se ci sono), di che colore (il grigio del cielo del momento), lampo (la luce del fulmine dentro)
  function aggiornaTende(t, camera, guizzo) {
    const quanti = Math.min(tendeMax, Math.round(stato.pioggia * (2 + 6 * stato.temporale)) + (celle && stato.pioggia > 0.05 ? 3 : 0));
    tende.visible = quanti > 0;
    if (!tende.visible) return;
    const b = tende.userData.base, cp = camera.position;
    for (let i = 0; i < TENDE; i++) {
      if (celle && i < celle.length) { b[i].set(celle[i].x, celle[i].z, celle[i].r * 1.5, i < quanti ? 1 : 0); continue; }
      const a = ancore[i];
      const x = a[0] + t * 5, z = a[1] + t * 1.5;   // il vento le porta piano (da ovest)
      b[i].set(x + GIRO * Math.round((cp.x - x) / GIRO), z + GIRO * Math.round((cp.z - z) / GIRO), a[2] * 1.5, i < quanti ? 1 : 0);
    }
    const u = tende.material.uniforms;
    u.tempo.value = t % 1000; u.lampo.value = guizzo * 0.7;
    u.colore.value.copy(scena.fog.color).multiplyScalar(0.5 * (1 - 0.65 * stato.buio));
    tende.geometry.setDrawRange(0, TENDE * 6);
  }

  // gocce: { uniformi, opzioni, acceso() } da grafica/schermo.js (null senza post-produzione)
  function collegaVetro(gocce) {
    schermo = gocce || null;
    if (!schermo) return;
    vetro = creaVetro({ ...schermo.opzioni, mappa: true });
    misura(aspetto);
  }
  function misura(a) {
    aspetto = a;
    vetro.misura(a);
    if (!schermo) return;
    const u = schermo.uniformi, { W, H } = vetro.gocce;
    u.mappa.value = vetro.mappa();
    u.dimensione.value.set(W, H); u.scala.value = vetro.scala;
  }

  // t: secondi di partita; dt: secondi veri dall'ultimo disegno; vista: la visuale (scena.js, VISTA: lente, pioggia);
  // vel e (vx, vy, vz): velocità della camera (m/s; 0 quando sta ferma nel mondo)
  function aggiorna(t, dt, camera, vista, vel, vx, vy, vz) {
    const c = cielo(prog, t);
    const L = Math.max(0, Math.min(3, c.livello));
    stato.ora = c.ora; stato.livello = L;
    stato.pioggia = liscio(1.35, 2.0, L);
    stato.temporale = liscio(2.4, 2.9, L);
    const B = stato.buio = buio(c.ora);   // 0 giorno, 1 notte: scurisce luci, mare e nuvole e accende le stelle
    const lum = 1 - 0.78 * B;

    // il sole
    direzioneSole(c.ora, soleDir);
    giorno(c.ora, k.zenit, 'zenit'); giorno(c.ora, k.cielo, 'cielo'); giorno(c.ora, k.foschia, 'foschia'); giorno(c.ora, k.sole, 'sole');
    const passa = misto(L, 'sole');
    let j = 0;
    while (j < GIORNO.length - 2 && c.ora > GIORNO[j + 1].ora) j++;
    const fs = GIORNO[j].forza + (GIORNO[j + 1].forza - GIORNO[j].forza) * liscio(GIORNO[j].ora, GIORNO[j + 1].ora, c.ora);
    sole.intensity = fs * passa;
    sole.color.copy(k.sole).lerp(cieloGrigio, 1 - passa);

    // il lampo del fulmine: due guizzi in un terzo di secondo
    if (t !== tempoUltimo) {
      if (t < tempoUltimo) { prossimoLampo = t + 6; tuoni = []; }
      tempoUltimo = t;
      // (16/12) il fulmine si ripete: con un caso su tre un secondo guizzo sulla stessa saetta dopo mezzo secondo
      if (stato.temporale > 0.3 && (t >= prossimoLampo || (rifai > 0 && t >= rifai))) {
        const secondo = rifai > 0 && t >= rifai;
        if (!secondo) prossimoLampo = t + 4 + Math.random() * (14 - stato.temporale * 8);
        rifai = !secondo && Math.random() < 0.34 ? t + 0.3 + Math.random() * 0.35 : -1;
        lampo = 1;
        // la saetta: lontana, da 1,5 a 5 km, di solito davanti (entro 60° da dove si guarda), così si vede; se la
        // missione ha le celle di temporale cade dentro una di loro (anche vicina: la turbolenza è lì)
        let sx, sz, d;
        if (celle && Math.random() < 0.7) {
          const c = celle[Math.floor(Math.random() * celle.length)];
          sx = c.x + (Math.random() - 0.5) * c.r * 1.2; sz = c.z + (Math.random() - 0.5) * c.r * 1.2;
          d = Math.max(400, Math.hypot(sx - camera.position.x, sz - camera.position.z));
        } else {
          const e = camera.matrixWorld.elements;
          const ang = Math.atan2(-e[10], -e[8]) + (Math.random() - 0.5) * (Math.random() < 0.75 ? 2.1 : 6.283);
          d = 1500 + Math.random() * 3500; sx = camera.position.x + Math.cos(ang) * d; sz = camera.position.z + Math.sin(ang) * d;
        }
        saetta.userData.disegna(sx, sz, camera); lampoX = sx; lampoZ = sz;
        if (!secondo) tuoni.push({ quando: t + d / 340, forza: Math.min(1, 1.6 - d / 4000) });
        // (16/12) per l'audio: ogni fulmine è un evento della finestra, `aurora:fulmine` (detail: distanza in m, ritardo del
        // tuono in s, forza 0..1, secondo = 1 se è il guizzo di ripetizione, intensita = pioggia 0..1)
        if (typeof window !== 'undefined') window.dispatchEvent(new CustomEvent('aurora:fulmine', { detail: { distanza: d, ritardo: d / 340, forza: Math.max(0, Math.min(1, 1.6 - d / 4000)), secondo: secondo ? 1 : 0, intensita: stato.pioggia } }));
      }
    }
    lampo = Math.max(0, lampo - Math.min(dt, 0.05) * 2.2);   // anche a pochi fotogrammi al secondo il lampo si vede
    const guizzo = lampo > 0 ? lampo * (lampo > 0.55 ? 1 : 0.45 + 0.55 * Math.abs(Math.sin(lampo * 40))) : 0;
    saetta.visible = guizzo > 0.25;
    saetta.material.opacity = Math.min(1, guizzo * 1.3);
    if (lampoDom) { const o = guizzo > 0.02 ? (guizzo * 0.14).toFixed(2) : '0'; if (lampoDom.style.opacity !== o) lampoDom.style.opacity = o; }

    // luce del cielo: più grigia e un po' più debole col brutto, il lampo la accende
    luceCielo.intensity = 1.25 * misto(L, 'cielo2') * (1 - 0.7 * B) + guizzo * 2.5;
    luceCielo.color.copy(cieloLuce).lerp(cieloGrigio, liscio(0, 3, L) * 0.8).lerp(luceNotte, B * 0.85);
    // (27/11) la luce del cielo azzurro sui modelli veri (la mappa d'ambiente, vedi CIELO_MODELLI in grafica/flotta.js):
    // segue la luce del cielo e quanto passa il sole, così col temporale (circa un quarto) non resta l'azzurro del sereno
    CIELO_MODELLI.value = misto(L, 'cielo2') * (0.4 + 0.6 * passa) * (1 - 0.7 * B);

    // colori di cielo, foschia, mare, nuvole
    mescola(L, 'zenit', k.zenit, k.a); if (guizzo) k.a.lerp(bianco, guizzo * 0.3); cieloMat.uniforms.zenit.value.copy(k.a); mareMat.uniforms.zenit.value.copy(k.a);
    mescola(L, 'cielo', k.cielo, k.a); if (guizzo) k.a.lerp(bianco, guizzo * 0.3); cieloMat.uniforms.cielo.value.copy(k.a); mareMat.uniforms.cielo.value.copy(k.a);
    mescola(L, 'orizzonte', k.foschia, k.a); if (guizzo) k.a.lerp(bianco, guizzo * 0.2);
    cieloMat.uniforms.orizzonte.value.copy(k.a); mareMat.uniforms.orizzonte.value.copy(k.a);
    foschia.copy(k.a); scena.fog.color.copy(k.a);
    if (scena.background && scena.background.isColor) scena.background.copy(k.a);
    // le stelle: ci sono di notte e le nuvole le coprono
    if (cieloMat.uniforms.notte) cieloMat.uniforms.notte.value = B * (1 - liscio(0.2, 1.6, L));
    // il bagliore del sole in cielo e sul mare si spegne quando è coperto
    k.a.copy(k.sole).multiplyScalar(Math.max(0.05, passa));
    cieloMat.uniforms.soleCol.value.copy(k.a); mareMat.uniforms.soleCol.value.copy(k.a);
    const i = Math.min(2, Math.floor(L)), f = L - i;
    mareMat.uniforms.colProfondo.value.copy(TEMPI[i].mare).lerp(TEMPI[i + 1].mare, f).multiplyScalar(1 - 0.75 * B);
    // anche la laguna si spegne sotto il cielo grigio
    mareMat.uniforms.colSabbia.value.copy(sabbia).lerp(sabbiaGrigia, liscio(0, 3, L) * 0.7).multiplyScalar(lum);
    const dens = nebbiaBase * DENS_FOSCHIA * misto(L, 'foschia') * (prog.foschia || 1);
    comuni.nebbiaDens.value = dens; scena.fog.density = dens;
    for (const m of nuvoleMat) {
      if (m.uniforms.lampi) m.uniforms.lampi.value.set(lampoX, 700, lampoZ, guizzo);   // il bagliore interno delle nuvole vicine al fulmine
      // col sole basso le cime delle nuvole prendono un filo del suo colore
      m.uniforms.chiaro.value.copy(TEMPI[i].chiaro).lerp(TEMPI[i + 1].chiaro, f).lerp(k.sole, 0.18 * passa);
      m.uniforms.ombra.value.copy(TEMPI[i].ombra).lerp(TEMPI[i + 1].ombra, f);
      m.uniforms.chiaro.value.multiplyScalar(0.12 + 0.88 * lum); m.uniforms.ombra.value.multiplyScalar(0.12 + 0.88 * lum);
      if (guizzo) { m.uniforms.chiaro.value.lerp(bianco, guizzo * 0.12); m.uniforms.ombra.value.lerp(bianco, guizzo * 0.05); }
    }
    if (pezzi.macchia) pezzi.macchia.userData.forza = (0.35 + 0.65 * passa) * lum;

    // (16/12) il temporale vero: mare più mosso e con le creste bianche, meno vista, le tende di pioggia sotto le nuvole
    const furia = Math.min(1, stato.temporale * 0.85 + stato.pioggia * 0.3);
    stato.furia = furia;
    // (regole 65) un solo livello di mare per grafica e simulazione: il mare della simulazione (vento e cielo, s.rotta.mare, quello che
    // fa beccheggiare la portaerei) conta metà in tinta; col temporale vince la furia
    if (mareMat.uniforms.tempesta) mareMat.uniforms.tempesta.value = Math.max(furia, mareSim * 0.85);
    scena.fog.density = comuni.nebbiaDens.value *= 1 + 0.45 * stato.temporale;
    aggiornaTende(t, camera, guizzo);
    OMBRA.soleOmbra.value.copy(soleDir); OMBRA.forzaOmbra.value = liscio(0.15, 0.7, k.sole.g) * (1 - B);   // ombra dei cumuli sul suolo (come sul mare)
    luce.aggiorna({ camera, t, dt, ora: c.ora, L, pioggia: stato.pioggia, buio: B, soleDir, soleCol: k.sole, passa, foschiaCol: foschia, foschiaProg: prog.foschia || 1, prova: prog.fx });

    // la pioggia
    pioggia.visible = stato.pioggia > 0.01;
    if (pioggia.visible) {
      const u = pioggia.material.uniforms;
      u.forza.value = stato.pioggia;
      u.vicino.value = vista.pioggia;
      // il centro della scatola: un quarto di lato davanti alla camera (dove si guarda: −z della camera)
      const e = camera.matrixWorld.elements, a = LATO * 0.25;
      u.davanti.value.set(-e[8] * a, -e[9] * a, -e[10] * a);
      caduta = (caduta + dt * CADUTA) % LATO;
      const p = camera.position, d = u.davanti.value;
      u.ancora.value.set(modulo(p.x + d.x, LATO) / LATO, modulo(p.y + d.y + caduta, LATO) / LATO, modulo(p.z + d.z, LATO) / LATO);
      // la scia: velocità della goccia rispetto alla camera (cade, e la camera le va incontro), per SCIA secondi,
      // all'indietro (testa − velocità × tempo); tra 0,3 e 4 metri
      const sv = u.scia.value.set(vx || 0, (vy || 0) + CADUTA, vz || 0).multiplyScalar(SCIA), l = sv.length();
      if (l > 4) sv.multiplyScalar(4 / l); else if (l < 0.3) sv.multiplyScalar(0.3 / Math.max(l, 1e-3));
    }
    // le gocce sul vetro: sulla mappa della post-produzione se è accesa, altrimenti sul canvas 2D
    if (vista !== ultimaVista) { ultimaVista = vista; vetro.svuota(); }
    const gpu = !!(schermo && schermo.acceso());
    const cambiate = vetro.aggiorna(dt, stato.pioggia, vista.lente, vel || 0, gpu);
    if (schermo) {
      const u = schermo.uniformi;
      u.forza.value = gpu && vetro.quante() ? 1 : 0;
      // (16/12) i rivoli sul tettuccio (solo in cabina: lì non c'è la lente), più forti con la pioggia vera
      u.rivoli.value.set(gpu && !vista.lente ? liscio(0.25, 0.9, stato.pioggia) : 0, Math.min(1, (vel || 0) / 120), t % 600);
      // lente: spostamento (volte il raggio), bordo, luce, raggio oltre il quale non sposta di più (texel). Sulla lente
      // (fuori) le gocce sono sfocate: rifrangono meno, bordo e luce più tenui, contorno sfumato (morbido)
      const k = vetro.k * RMAX;
      if (vista.lente) { u.lente.value.set(2, 0.32, 0.4, k); u.morbido.value = 0.5; }
      else { u.lente.value.set(3, 0.4, 0.7, k); u.morbido.value = 0.8; }
    }
    tela.disegna(vetro.gocce, !gpu, cambiate, vista.lente);
    return stato;
  }

  // il tuono che deve suonare ora (o null): main.js lo passa ai suoni
  function tuono(t) {
    for (let j = 0; j < tuoni.length; j++) if (t >= tuoni[j].quando) return tuoni.splice(j, 1)[0].forza;
    return null;
  }

  // per le prove: il prossimo fulmine subito (se c'è temporale)
  const fulmineOra = () => { prossimoLampo = tempoUltimo; };
  // telefono in affanno (vedi scena.risparmia): meno gocce intorno alla camera. Le prime della lista sono quelle che
  // si vedono già con la pioggia leggera, quindi tagliare la coda toglie solo un po' di fitto
  function risparmia(n) { luce.risparmia(n); tendeMax = [8, 5, 5, 3][n]; pioggia.geometry.setDrawRange(0, Math.round(gocceTot * [1, 0.6, 0.6, 0.35][n]) * 2); }
  return { luce: luce.stato, reimposta, aggiorna, tuono, impostaMare: m => { mareSim = m || 0; }, impostaCelle: c => { celle = c && c.length ? c : null; }, stato: () => stato, fulmineOra, risparmia, collegaVetro, misura, gocce: () => vetro.quante() };
}

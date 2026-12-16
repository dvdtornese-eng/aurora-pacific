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
import { CIELO_MODELLI } from './flotta.js';
import { creaVetro, RMAX } from './vetro.js';

export const LIVELLI = ['sereno', 'nuvoloso', 'pioggia', 'temporale'];
const ORA_MIN = 7, ORA_MAX = 17.5, SECONDI_ORA = 75, PASSAGGIO = 25;
// la luna: sempre nello stesso punto del cielo (est-sudest, alta 38°); la direzione del «sole» ci va quando fa buio
const LUNA = new THREE.Vector3(0.62, 0.62, 0.48).normalize();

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

const liscio = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

// il programma di una partita: ora di partenza e i tratti di tempo, tutto dal seme.
// (2/12) Davide: «piove sempre ... la pioggia arriva e va via dopo poco ... ci deve essere quasi sempre il sole». Prima il
// tempo saliva o scendeva di un gradino ogni 60-130 s (una passeggiata a caso: metà del volo sotto le nuvole o la
// pioggia). Ora il sereno è la regola e dura 2-4 minuti; poi passa qualcosa e se ne va:
//   velato     qualche nuvola (livello 0,7: il sole passa ancora) per 40-70 s                       metà delle volte
//   scroscio   nuvoloso 35-45 s, pioggia 30-45 s, nuvoloso 30 s: piove sì e no un minuto             un terzo
//   temporale  come lo scroscio, col temporale in mezzo                                              il resto
// e si torna al sereno. Il cambio sfuma negli ultimi PASSAGGIO secondi di ogni tratto (vedi cielo). Si parte col
// sereno quattro volte su cinque, altrimenti velato. Nel livello difficile, quando il tempo cambia, compaiono anche le
// nuvole in mezzo, alla quota dove si combatte (vedi NUVOLE_MEZZO in scena.js).
export const VELATO = 0.7;
export function programma(seme, forza = {}) {
  const caso = rng((seme ^ 0x2c1b3c6d) >>> 0);
  const ora0 = forza.ora ?? (ORA_MIN + caso() * 5);
  const tratti = [];
  let t = 0;
  const tratto = (liv, lungo) => { tratti.push({ da: t, a: t + lungo, liv }); t += lungo; };
  if (forza.livello != null) {
    tratto(forza.livello, 1e9);   // tempo fissato dalla prova (?meteo=): resta quello
    return { ora0, tratti, fisso: forza.ora != null, foschia: forza.foschia };
  }
  if (caso() < 0.2) tratto(VELATO, 40 + caso() * 30);
  while (t < 4 * 3600) {
    tratto(0, 120 + caso() * 120);                       // il sereno
    const r = caso();
    if (r < 0.5) tratto(VELATO, 40 + caso() * 30);       // qualche nuvola
    else {
      tratto(1, 35 + caso() * 10);                       // si copre
      tratto(r < 0.85 ? 2 : 3, 30 + caso() * 15);        // piove (o il temporale)
      tratto(1, 30);                                     // smette
    }
  }
  return { ora0, tratti, fisso: forza.ora != null, foschia: forza.foschia };
}

// livello (0..3, con le sfumature) e ora all'istante t (secondi di partita)
export function cielo(prog, t) {
  const ora = prog.fisso ? prog.ora0 : Math.min(ORA_MAX, prog.ora0 + t / SECONDI_ORA);
  const tr = prog.tratti;
  let i = 0;
  while (i < tr.length - 1 && t >= tr[i].a) i++;
  let livello = tr[i].liv;
  // negli ultimi PASSAGGIO secondi di un tratto si sfuma verso il prossimo
  const prossimo = tr[i + 1];
  if (prossimo) livello += (prossimo.liv - tr[i].liv) * liscio(tr[i].a - PASSAGGIO, tr[i].a, t);
  return { ora, livello };
}

// direzione del sole all'ora data: sorge a est-nordest (+x è est, −z nord), a mezzogiorno è alto verso sud,
// tramonta a ovest-nordovest. Midway sta a 28° nord: a giugno a mezzogiorno il sole è quasi a picco; lo teniamo a 72°
// perché le ombre si leggano. Mai sotto i 16°: l'ombra dell'aereo resta vicina all'aereo.
export function direzioneSole(ora, v) {
  const o = Math.min(18, Math.max(6, ora));
  const a = Math.PI * (o - 6) / 12;   // 0 all'alba, π al tramonto
  // fino alle 17:30 e dalle 7 il minimo è 16° come prima; all'alba e al tramonto scende a 9° (più basso allungherebbe
  // troppo le ombre, vedi scena.js)
  const minimo = 9 + 7 * Math.min(liscio(6, 7, o), 1 - liscio(17.5, 18, o));
  const alto = Math.max(minimo, 72 * Math.sin(a)) * Math.PI / 180;
  const c = Math.cos(alto);
  v.set(Math.cos(a) * c, Math.sin(alto), (-0.35 * Math.abs(Math.cos(a)) + 0.25 * Math.sin(a)) * c);
  v.normalize();
  // quanto è buio (0 giorno, 1 notte piena) e la luna che prende il posto del sole
  const b = buio(ora);
  if (b > 0) v.lerp(LUNA, liscio(0, 1, b)).normalize();
  return v;
}
// 0 di giorno, 1 di notte: il sole tramonta tra le 18:00 e le 19:30 e sorge tra le 4:45 e le 6
export function buio(ora) { return ora >= 12 ? liscio(18.0, 19.5, ora) : 1 - liscio(4.75, 6.0, ora); }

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

// ---------------------------------------------------------------- la saetta

// una striscia a zigzag dalla base delle nuvole al mare, larga qualche metro e rivolta alla camera, accesa per un attimo
function creaSaetta() {
  const PUNTI = 18;
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(PUNTI * 2 * 3), 3));
  const idx = [];
  for (let i = 0; i < PUNTI - 1; i++) { const a = i * 2; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); }
  g.setIndex(idx);
  const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ color: '#eef3ff', transparent: true, blending: THREE.AdditiveBlending,
    depthWrite: false, side: THREE.DoubleSide, fog: false, toneMapped: false }));
  m.frustumCulled = false; m.visible = false; m.renderOrder = 1;
  const p = [], lato = new THREE.Vector3(), verso = new THREE.Vector3();
  m.userData.disegna = (x, z, camera) => {
    p.length = 0;
    let px = x, pz = z;
    for (let i = 0; i < PUNTI; i++) {
      const y = 750 * (1 - i / (PUNTI - 1));
      p.push(px, y, pz);
      px += (Math.random() - 0.5) * 90; pz += (Math.random() - 0.5) * 90;
    }
    verso.set(camera.position.x - x, 0, camera.position.z - z).normalize();
    lato.set(-verso.z, 0, verso.x).multiplyScalar(7);   // 14 m: a 3–4 km resta una riga ben visibile
    const a = g.attributes.position.array;
    for (let i = 0; i < PUNTI; i++) {
      const w = i === PUNTI - 1 ? 0.4 : 1;
      a.set([p[i * 3] - lato.x * w, p[i * 3 + 1], p[i * 3 + 2] - lato.z * w, p[i * 3] + lato.x * w, p[i * 3 + 1], p[i * 3 + 2] + lato.z * w], i * 6);
    }
    g.attributes.position.needsUpdate = true;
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
  scena.add(pioggia, saetta);
  let caduta = 0;   // metri di pioggia caduti (modulo LATO)
  // le gocce sul vetro: la simulazione (grafica/vetro.js) e, senza post-produzione, il canvas 2D. Con la
  // post-produzione (collegaVetro) la simulazione scrive la mappa che legge l'effetto delle gocce
  let vetro = creaVetro(), schermo = null, aspetto = 16 / 9, ultimaVista = null;
  const tela = creaTela(pezzi.vetro);
  const lampoDom = pezzi.lampo;
  const nebbiaBase = comuni.nebbiaDens.value;

  // colori di lavoro (niente oggetti nuovi a ogni fotogramma)
  const k = { zenit: new THREE.Color(), cielo: new THREE.Color(), foschia: new THREE.Color(), sole: new THREE.Color(), a: new THREE.Color(), b: new THREE.Color() };
  const sabbia = mareMat.uniforms.colSabbia.value.clone(), sabbiaGrigia = new THREE.Color('#7f8279');
  const luceNotte = new THREE.Color('#6f86d6');
  const bianco = new THREE.Color('#e9eeff'), cieloLuce = new THREE.Color('#dcecf7'), cieloGrigio = new THREE.Color('#aeb6bc');

  let prog = programma(1), forzaProva = {};
  let lampo = 0, prossimoLampo = 8, tuoni = [], tempoUltimo = -1;
  const stato = { ora: 8, livello: 0, pioggia: 0, temporale: 0, buio: 0 };

  function reimposta(seme, forza = forzaProva) {
    forzaProva = forza;
    prog = programma(seme, forza);
    lampo = 0; prossimoLampo = 6 + Math.random() * 6; tuoni = []; tempoUltimo = -1;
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
      if (stato.temporale > 0.3 && t >= prossimoLampo) {
        prossimoLampo = t + 5 + Math.random() * (16 - stato.temporale * 8);
        lampo = 1;
        // la saetta: lontana, da 1,5 a 5 km, di solito davanti (entro 60° da dove si guarda), così si vede
        const e = camera.matrixWorld.elements;
        const ang = Math.atan2(-e[10], -e[8]) + (Math.random() - 0.5) * (Math.random() < 0.75 ? 2.1 : 6.283), d = 1500 + Math.random() * 3500;
        saetta.userData.disegna(camera.position.x + Math.cos(ang) * d, camera.position.z + Math.sin(ang) * d, camera);
        tuoni.push({ quando: t + d / 340, forza: Math.min(1, 1.6 - d / 4000) });
      }
    }
    lampo = Math.max(0, lampo - Math.min(dt, 0.05) * 2.2);   // anche a pochi fotogrammi al secondo il lampo si vede
    const guizzo = lampo > 0 ? lampo * (lampo > 0.55 ? 1 : 0.45 + 0.55 * Math.abs(Math.sin(lampo * 40))) : 0;
    saetta.visible = guizzo > 0.25;
    saetta.material.opacity = Math.min(1, guizzo * 1.3);
    if (lampoDom) { const o = guizzo > 0.02 ? (guizzo * 0.35).toFixed(2) : '0'; if (lampoDom.style.opacity !== o) lampoDom.style.opacity = o; }

    // luce del cielo: più grigia e un po' più debole col brutto, il lampo la accende
    luceCielo.intensity = 1.25 * misto(L, 'cielo2') * (1 - 0.7 * B) + guizzo * 2.5;
    luceCielo.color.copy(cieloLuce).lerp(cieloGrigio, liscio(0, 3, L) * 0.8).lerp(luceNotte, B * 0.85);
    // (27/11) la luce del cielo azzurro sui modelli veri (la mappa d'ambiente, vedi CIELO_MODELLI in grafica/flotta.js):
    // segue la luce del cielo e quanto passa il sole, così col temporale (circa un quarto) non resta l'azzurro del sereno
    CIELO_MODELLI.value = misto(L, 'cielo2') * (0.4 + 0.6 * passa) * (1 - 0.7 * B);

    // colori di cielo, foschia, mare, nuvole
    mescola(L, 'zenit', k.zenit, k.a); if (guizzo) k.a.lerp(bianco, guizzo * 0.6); cieloMat.uniforms.zenit.value.copy(k.a); mareMat.uniforms.zenit.value.copy(k.a);
    mescola(L, 'cielo', k.cielo, k.a); if (guizzo) k.a.lerp(bianco, guizzo * 0.6); cieloMat.uniforms.cielo.value.copy(k.a); mareMat.uniforms.cielo.value.copy(k.a);
    mescola(L, 'orizzonte', k.foschia, k.a); if (guizzo) k.a.lerp(bianco, guizzo * 0.4);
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
    const dens = nebbiaBase * misto(L, 'foschia') * (prog.foschia || 1);
    comuni.nebbiaDens.value = dens; scena.fog.density = dens;
    for (const m of nuvoleMat) {
      // col sole basso le cime delle nuvole prendono un filo del suo colore
      m.uniforms.chiaro.value.copy(TEMPI[i].chiaro).lerp(TEMPI[i + 1].chiaro, f).lerp(k.sole, 0.18 * passa);
      m.uniforms.ombra.value.copy(TEMPI[i].ombra).lerp(TEMPI[i + 1].ombra, f);
      m.uniforms.chiaro.value.multiplyScalar(0.12 + 0.88 * lum); m.uniforms.ombra.value.multiplyScalar(0.12 + 0.88 * lum);
      if (guizzo) { m.uniforms.chiaro.value.lerp(bianco, guizzo * 0.5); m.uniforms.ombra.value.lerp(bianco, guizzo * 0.3); }
    }
    if (pezzi.macchia) pezzi.macchia.userData.forza = (0.35 + 0.65 * passa) * lum;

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
  function risparmia(n) { pioggia.geometry.setDrawRange(0, Math.round(gocceTot * [1, 0.6, 0.6, 0.35][n]) * 2); }
  return { reimposta, aggiorna, tuono, stato: () => stato, fulmineOra, risparmia, collegaVetro, misura, gocce: () => vetro.quante() };
}

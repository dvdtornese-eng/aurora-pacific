// Aurora Squadron: Pacific 1942 — Effekseer vero nel gioco (12/12, piano grande W4a). Davide (D1): «Effekseer vero,
// con il suo editor». Gli effetti si disegnano nell'editor di Effekseer (sul Mac, W4b) o si generano dalle ricette
// (strumenti/effekseer/), si convertono in .efk e qui li suona il motore di Effekseer per il web (EffekseerForWebGL
// 1.80.8, WebAssembly, licenza MIT, file in vendor/). Solo grafica: la simulazione (src/sim) non ne sa niente.
//
// Come si incastra con three.js:
//  · lo stesso contesto WebGL del gioco (init(gl)): niente seconda tela, niente copia dell'immagine;
//  · si disegna DENTRO il disegno della scena, al posto di un oggetto finto (gancio, renderOrder 6) che three mette in
//    coda tra le cose trasparenti: dopo nuvole, fiamme.js, traccianti e lampi alla bocca (≤ 5), prima delle righe del
//    vento (9) e dei segni sui bersagli (10). Così Effekseer trova attaccato il buffer giusto (anche quello a campioni
//    multipli dell'alta) e la profondità della scena ancora piena: uno scoppio dietro un'isola resta nascosto;
//  · Effekseer non rimette a posto lo stato di WebGL (setRestorationOfStatesFlag(false), il modo veloce): subito dopo il
//    suo disegno three dimentica quello che sapeva (resetState) e si ricollega al buffer dove stava disegnando, come fa
//    lui stesso col passaggio della trasparenza (WebGLRenderer.renderTransmissionPass);
//  · i colori: la scena si disegna in luce lineare (HalfFloat) e la curva di tono viene dopo. Effekseer scrive i suoi
//    valori così come sono: per questo i colori degli effetti si convertono in lineare quando si cuociono
//    (strumenti/effekseer/cuoci.mjs), e il fuoco può passare il bianco (bagliore) con EmissiveScaling;
//  · solo con la post-produzione accesa (media e alta). In bassa, o in risparmio 3, o oltre LONTANO metri, o prima che
//    il motore sia arrivato, gli effetti li fa fiamme.js come prima (vedi catalogo.js ed effetti.js).
//
// Si scarica a richiesta (carica(): main.js lo chiede mentre si carica il gioco, in parallelo): ~0,2 MB di script e
// 1,4 MB di WebAssembly (compresso dal server: ~0,4 MB), una volta, poi restano in cache un anno. Se il WebAssembly non
// parte (CSP, memoria, rete) lo stato è 'no', un avviso nella console e il gioco resta com'era.
// ?fx=0 nell'indirizzo: Effekseer non si carica (per i confronti).

import * as THREE from 'three';
import urlMotore from './vendor/effekseer-1.80.8/effekseer.min.js?url';
import urlWasm from './vendor/effekseer-1.80.8/effekseer.wasm?url';
import { CATALOGO, TETTI } from './catalogo.js';

// i file degli effetti (.efk) e le loro texture (.png), con il nome col codice (cache di un anno, vedi server/gate.php)
const FILE = import.meta.glob('./effetti/**/*.{efk,png}', { query: '?url', import: 'default', eager: true });
const perNome = new Map(Object.entries(FILE).map(([p, u]) => [p.slice(p.lastIndexOf('/') + 1), u]));

const SPENTO = typeof location !== 'undefined' && new URLSearchParams(location.search).get('fx') === '0';
// un telefono (non un tablet): schermo stretto e dito
const TELEFONO = typeof matchMedia !== 'undefined' && matchMedia('(pointer: coarse)').matches && Math.min(screen.width, screen.height) < 600;
// oltre questa distanza dalla camera (m) gli effetti li fa fiamme.js; nell'ultimo 30% sfumano
const LONTANO = TELEFONO ? 1000 : 1500;
// se il WebAssembly non risponde entro questo tempo (ms) si rinuncia
const ATTESA = 20000;
const PASSO = 1 / 60;   // Effekseer conta in fotogrammi da 1/60 di secondo

// renderer, scena, camera: quelli del gioco. livello: 'bassa' | 'media' | 'alta'. acceso(): la post-produzione è accesa
export function creaFx(renderer, scena, camera, livello, acceso) {
  // in bassa il tetto è null: Effekseer non si carica nemmeno (niente post-produzione, ci pensa fiamme.js)
  const tetto = livello in TETTI ? TETTI[livello] : TETTI.media;
  let stato = SPENTO ? 'spento' : tetto ? 'fermo' : 'spento';   // fermo → carica → pronto (o 'no')
  let motivo = SPENTO ? '?fx=0' : tetto ? '' : 'livello ' + livello;
  let ctx = null;
  const effetti = new Map();   // nome del catalogo → EffekseerEffect caricato
  const vivi = [];             // le maniglie suonate e ancora vive (per il tetto e per svuota)
  const costo = new WeakMap();  // maniglia → chiamate di disegno che costa (catalogo.js)
  let chiamateFx = 0;           // le chiamate di Effekseer degli effetti vivi (stima per eccesso: tutti gli strati)
  let chiamateThree = 0;        // quelle di three nell'ultimo fotogramma intero (scena.js, prima di azzerare renderer.info)
  const misure = { avvio: 0, aggiorna: 0, disegno: 0, disegni: 0, suonati: 0, rifiutati: 0, maxVivi: 0, passi: 0 };
  let resto = 0, seme = 1;
  let caricamento = null;

  // ---- il motore si carica a richiesta ----
  function carica() {
    if (caricamento) return caricamento;
    if (stato !== 'fermo') return (caricamento = Promise.resolve(false));
    stato = 'carica';
    const t0 = performance.now();
    caricamento = provaWasm()
      .then(() => script(urlMotore))
      .then(() => avviaRuntime())
      .then(() => {
        ctx = window.effekseer.createContext();
        if (!ctx) throw new Error('createContext');
        const gl = renderer.getContext();
        ctx.init(gl, { instanceMaxCount: tetto.istanze, squareMaxCount: tetto.quadrati, enableExtensionsByDefault: true });
        ctx.setRestorationOfStatesFlag(false);
        ctx.setResourceLoader(caricaRisorsa);
        renderer.resetState();   // init ha toccato lo stato di WebGL (buffer, programmi)
        return Promise.all(Object.keys(CATALOGO).map(caricaEffetto));
      })
      .then(() => {
        renderer.resetState();   // le texture degli effetti sono salite sulla scheda
        stato = 'pronto';
        misure.avvio = Math.round(performance.now() - t0);
        return true;
      })
      .catch(e => {
        stato = 'no'; motivo = String(e && e.message || e);
        console.warn('effekseer: non è partito, gli effetti li fa fiamme.js', e);
        try { renderer.resetState(); } catch { /* niente */ }
        return false;
      });
    return caricamento;
  }
  // con la CSP senza 'wasm-unsafe-eval' il WebAssembly non si compila: lo si sa subito con un modulo vuoto (8 byte),
  // invece di aspettare che il motore si fermi a metà (lì non chiama né onload né onerror)
  function provaWasm() {
    return new Promise((ok, no) => {
      try { new WebAssembly.Module(new Uint8Array([0, 0x61, 0x73, 0x6d, 1, 0, 0, 0])); ok(); } catch (e) { no(e); }
    });
  }
  function script(url) {
    if (window.effekseer) return Promise.resolve();
    return new Promise((ok, no) => {
      const s = document.createElement('script');
      s.src = url; s.async = true;
      s.onload = () => (window.effekseer ? ok() : no(new Error('effekseer.min.js senza effekseer')));
      s.onerror = () => no(new Error('effekseer.min.js non arrivato'));
      document.head.appendChild(s);
    });
  }
  function avviaRuntime() {
    return new Promise((ok, no) => {
      const t = setTimeout(() => no(new Error('WebAssembly di Effekseer: nessuna risposta in ' + ATTESA / 1000 + ' s')), ATTESA);
      window.effekseer.initRuntime(urlWasm, () => { clearTimeout(t); ok(); }, () => { clearTimeout(t); no(new Error('effekseer.wasm non arrivato')); });
    });
  }
  // le texture e gli altri file che un effetto chiede (percorsi come li ha salvati l'editor, es. "tex/fuoco.png"):
  // si cercano per nome tra i file del gioco
  function caricaRisorsa(percorso, ok, no) {
    const nome = percorso.slice(percorso.lastIndexOf('/') + 1).split('?')[0];
    const url = perNome.get(nome);
    if (!url) { if (no) no('not found', percorso); return; }
    if (/\.(png|jpg)$/i.test(nome)) {
      const img = new Image();
      img.onload = () => ok(img);
      img.onerror = () => no && no('not found', percorso);
      img.src = url;
    } else {
      fetch(url).then(r => (r.ok ? r.arrayBuffer() : Promise.reject(new Error(r.status)))).then(ok, () => no && no('not found', percorso));
    }
  }
  function caricaEffetto(nome) {
    const voce = CATALOGO[nome];
    const url = perNome.get(voce.file);
    if (!url) return Promise.reject(new Error('manca ' + voce.file));
    return fetch(url)
      .then(r => (r.ok ? r.arrayBuffer() : Promise.reject(new Error(voce.file + ': ' + r.status))))
      .then(buf => new Promise((ok, no) => {
        const ef = ctx.loadEffect(buf, 1, () => { effetti.set(nome, ef); ok(); }, (m, u) => no(new Error(voce.file + ': ' + m + ' ' + u)));
      }));
  }

  // ---- suonare un effetto ----
  // può farlo Effekseer, qui e adesso? d: metri dalla camera. Se no il chiamante usa fiamme.js
  const pronto = () => stato === 'pronto' && acceso();
  const vicino = d => pronto() && d <= LONTANO;
  // nome: una voce del catalogo. opzioni: scala (1 = la misura dell'effetto), ruota (radianti attorno all'alto),
  // seme (per le foto: sempre lo stesso effetto), d (distanza dalla camera, se già nota), velocita (1 = il tempo
  // dell'editor; gli scoppi grandi vanno più piano)
  function suona(nome, x, y, z, { scala = 1, ruota = 0, seme: s = null, d = null, velocita = 1 } = {}) {
    if (!pronto()) return null;
    const ef = effetti.get(nome);
    if (!ef) return null;
    const voce = CATALOGO[nome];
    if (d === null) d = Math.hypot(x - camera.position.x, y - camera.position.y, z - camera.position.z);
    if (d > LONTANO) return null;
    // il tetto: quante maniglie insieme e quante istanze libere lascia Effekseer (un effetto pieno ne vuole voce.istanze)
    pulisci();
    const spesa = voce.chiamate || 8;
    if (vivi.length >= tetto.effetti || ctx.getRestInstancesCount() < (voce.istanze || 100) ||
        chiamateThree + chiamateFx + spesa > tetto.chiamate) { misure.rifiutati++; return null; }
    const h = ctx.play(ef, x, y, z);
    if (!h) { misure.rifiutati++; return null; }
    h.setRandomSeed(s === null ? seme++ : s);
    if (scala !== 1) h.setScale(scala, scala, scala);
    if (ruota) h.setRotation(0, ruota, 0);
    if (velocita !== 1) h.setSpeed(velocita);
    // vicino al limite sfuma (fiamme.js, oltre, fa la stessa cosa più leggera); la foschia della scena, se c'è
    const bordo = THREE.MathUtils.smoothstep(d, LONTANO * 0.7, LONTANO);
    const dens = scena.fog && scena.fog.density ? scena.fog.density * d : 0;
    const a = (1 - bordo) * Math.exp(-dens * dens);
    if (a < 0.999) h.setAllColor(255, 255, 255, Math.round(255 * a));
    vivi.push(h);
    costo.set(h, spesa); chiamateFx += spesa;
    misure.suonati++;
    if (vivi.length > misure.maxVivi) misure.maxVivi = vivi.length;
    return h;
  }
  function pulisci() {
    for (let i = vivi.length - 1; i >= 0; i--) if (!vivi[i].exists) { chiamateFx -= costo.get(vivi[i]) || 0; vivi.splice(i, 1); }
  }
  // scena.js, all'inizio di ogni fotogramma: le chiamate di three del fotogramma appena finito
  function fotogramma(chiamate) { chiamateThree = chiamate; }

  // ---- il tempo: passi interi da 1/60 di secondo (al massimo 4 per fotogramma), sempre gli stessi a parità di tempo ----
  function aggiorna(dt) {
    if (stato !== 'pronto') return;
    resto = Math.min(resto + Math.max(0, dt || 0), 4 * PASSO);
    const passi = Math.floor(resto / PASSO + 1e-6);
    if (!passi) return;
    resto -= passi * PASSO;
    misure.passi += passi;   // il tempo di Effekseer in fotogrammi (per le foto delle prove)
    if (!vivi.length) return;   // niente da muovere (Effekseer non ha altro: tutto parte da suona)
    ctx.update(passi);
    misure.aggiorna = ctx.getUpdateTime();
    // gli effetti finiti escono subito: senza effetti vivi il disegno non chiama né Effekseer né resetState
    pulisci();
  }

  // ---- il disegno: l'oggetto finto che three mette in coda con le cose trasparenti ----
  // Niente posizioni (three non lo disegna: senza vertici renderBufferDirect si ferma subito), una sfera grandissima
  // per l'ordinamento, sempre «visibile». Il materiale è il più semplice che c'è (lo stesso programma di tante altre cose).
  // Attenzione: three applica lo stato del materiale (setMaterial) PRIMA di accorgersi che non c'è niente da disegnare, ed
  // Effekseer non tocca la maschera dei colori: con colorWrite false i suoi effetti non scrivono un pixel (12/12, provato).
  // Il gancio non disegna comunque nulla, quindi colori e profondità accesi non cambiano l'immagine
  const geo = new THREE.BufferGeometry();
  geo.boundingSphere = new THREE.Sphere(new THREE.Vector3(), 1e7);
  const gancio = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ transparent: true, depthWrite: false, depthTest: true, colorWrite: true }));
  gancio.name = 'effekseer';
  gancio.frustumCulled = false;
  gancio.renderOrder = 6;
  gancio.matrixAutoUpdate = false;
  gancio.onAfterRender = (r, s, cam) => {
    if (cam !== camera || stato !== 'pronto' || !vivi.length || !acceso()) return;
    const rt = r.getRenderTarget(), faccia = r.getActiveCubeFace(), mip = r.getActiveMipmapLevel();
    ctx.setProjectionMatrix(cam.projectionMatrix.elements);
    ctx.setCameraMatrix(cam.matrixWorldInverse.elements);
    ctx.draw();
    misure.disegno = ctx.getDrawTime();
    misure.disegni++;
    // three dimentica lo stato che credeva di avere e si riattacca al buffer della scena
    r.resetState();
    r.setRenderTarget(rt, faccia, mip);
  };
  scena.add(gancio);

  function svuota() {
    if (ctx) ctx.stopAll();
    vivi.length = 0;
    chiamateFx = 0;
    resto = 0;
  }
  // per le foto: da qui in poi i semi ripartono da n (gli stessi effetti uguali a ogni prova)
  function semi(n = 1) { seme = n; }
  function info() {
    pulisci();
    return {
      stato, motivo, livello, lontano: LONTANO, telefono: TELEFONO, effetti: [...effetti.keys()], vivi: vivi.length,
      istanze: ctx ? tetto.istanze - ctx.getRestInstancesCount() : 0, tetto: { ...tetto },
      // tempi di Effekseer (microsecondi, misurati da lui: CPU) e quanti disegni ha fatto
      aggiornaUs: misure.aggiorna, disegnoUs: misure.disegno, disegni: misure.disegni,
      suonati: misure.suonati, rifiutati: misure.rifiutati, maxVivi: misure.maxVivi, avvioMs: misure.avvio, passi: misure.passi,
      chiamate: { three: chiamateThree, effekseer: chiamateFx, tetto: tetto ? tetto.chiamate : 0 },
    };
  }

  return { carica, pronto, vicino, suona, aggiorna, fotogramma, svuota, semi, info, LONTANO, stato: () => stato };
}

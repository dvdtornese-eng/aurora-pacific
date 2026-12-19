// Aurora Squadron: Pacific 1942 — la post-produzione: cosa succede all'immagine dopo che la scena è disegnata.
// Solo grafica: qui si usa Math liberamente.
//
// Davide (26/11): «portare Aurora a un livello di giochi 3D professionali». È il passo che cambia di più l'aspetto a
// parità di modelli: la scena si disegna in un'immagine a colori estesi (sopra il bianco, «HDR») e poi passa da qui:
//   bagliore    quello che è più luminoso del bianco (sole, fuoco, lampi delle armi, traccianti, scintille, schegge
//               della flak) si allarga in un alone morbido, come sulla pellicola. Le nuvole e il mare restano sotto la
//               soglia: non brillano. Con un tetto (TETTO): il fuoco sommato non fa mai un alone da sole.
//   tono        la stessa curva di prima (Neutral), ora applicata qui alla fine
//   colore 1942 un filo meno saturo e un filo più contrastato, come le foto a colori della US Navy
//   vignetta    i bordi appena più scuri, per tenere l'occhio al centro
//   grana       grana di pellicola leggerissima, solo in qualità alta
//   bordi lisci in alta l'antialias vero (multisample), in media SMAA (vedi BORDI)
//   gocce       le gocce di pioggia sul vetro (grafica/vetro.js) rifrangono l'immagine, nello stesso passaggio
//   riflessi    (6/12) i riflessi del sole nell'obiettivo, sopra l'immagine finita, se il sole si vede (grafica/lente.js)
//   film        (9/12) solo nel trailer d'apertura: scia della velocità e pellicola (vedi effettiFilm), spenti nel gioco
//
// In qualità bassa la post-produzione non c'è: si disegna come prima, direttamente sullo schermo. Se il telefono fatica
// (risparmio 3, vedi scena.risparmia) si spegne anche in media e si torna al disegno diretto.
//
// (5/12) Più leggera a parità di immagine. Davide: «il gioco è troppo pesante, devi trovare la tecnica per alleggerirlo»,
// «non deve fare perdere qualità». Misurato (Chrome sul Mac, tela da telefono 1688×780, media): la post-produzione era
// l'82% del lavoro della scheda grafica, la scena il 18%. Il costo non sta nei calcoli ma nella memoria: ogni passaggio
// a piena risoluzione scrive e rilegge 10 MB, e i telefoni (memoria a tasselli) pagano proprio quello, in calore e
// batteria. Prima, a ogni fotogramma: scena, copia della profondità, soglia del bagliore, 11 passaggi piccoli del
// bagliore, effetti, bordi SMAA (2), mescola SMAA = 7 passaggi a piena risoluzione, circa 135 MB letti e scritti.
// Ora: scena, bordi SMAA (2), soglia, 11 piccoli, un passaggio unico (mescola SMAA + gocce + bagliore + colore) che
// scrive direttamente sullo schermo = 5 passaggi pieni, circa 90 MB. Come:
//   - la copia della profondità non serviva a niente: la chiedeva l'SMAA solo per un modo che qui non si usa
//     (EffectAttribute.DEPTH tolto); la profondità della scena si butta appena disegnata (invalidateFramebuffer)
//   - la mescola SMAA entra nel passaggio degli effetti: lavora sull'immagine a colori estesi tagliata al bianco (come
//     faceva il taglio prima di lei) e la curva di tono, quasi dritta sotto lo 0.76, viene dopo. Stessi bordi
//   - la soglia del bagliore si scrive a 8 bit invece che a 16 (divisa per TETTO, moltiplicata di nuovo alla fine):
//     l'errore è un cinquantesimo del bianco prima di una sfocatura larga, invisibile
//   - le gocce non spostano più il punto di lettura di tutto il passaggio (mainUv, incompatibile con la mescola SMAA):
//     dentro la goccia rileggono la scena loro stesse
// Confronto a foto con lo stesso seme e gli stessi fotogrammi, prima e dopo: le differenze stanno sotto il rumore tra
// due giri uguali della build vecchia (vedi /mnt/project-files/aurora-pacifico/leggero-0512/).
//
// Libreria: postprocessing di pmndrs (MIT, in node_modules, niente CDN).

import * as THREE from 'three';
import {
  EffectComposer, RenderPass, EffectPass, BloomEffect, ToneMappingEffect, ToneMappingMode, VignetteEffect,
  HueSaturationEffect, BrightnessContrastEffect, NoiseEffect, FXAAEffect, SMAAEffect, SMAAPreset, EdgeDetectionMode,
  BlendFunction, Effect, EffectAttribute,
} from 'postprocessing';
import { creaLente } from './lente.js';

// per qualità: null = niente post-produzione. bordi: come si tolgono le scalette dai bordi (vedi BORDI)
export const SCHERMO = {
  alta:  { bordi: 'msaa', bagliore: 1.3, livelli: 8, grana: 0.06 },
  media: { bordi: 'smaa', bagliore: 1.1, livelli: 6, grana: 0 },
  bassa: null,
};
// (4/12) I bordi lisci. Davide: «negli altri giochi non c'è nessun pixellamento». Le scelte, dalla più leggera:
//   fxaa  un passaggio solo: cerca i contrasti e li sfuma. Leggero, ma sfuma anche le texture (il mare, le isole
//         diventano più morbidi) e sui bordi quasi orizzontali (le ali viste da dietro) le scalette restano a metà
//   smaa  tre passaggi corti: trova i bordi, riconosce la forma della scaletta (una tabella già pronta, dentro la
//         libreria) e mescola solo lungo il bordo. Le texture restano nitide e le ali dritte (confronto a foto, 4/12).
//         Costa più di FXAA (tre passaggi invece di uno, 2 chiamate in più) ma molto meno di MSAA; la tabella pesa
//         circa 59 KB compressi nel file del gioco
//   msaa  il campionamento multiplo vero (4 campioni per pixel sui bordi dei triangoli): il migliore sui bordi, ma
//         l'immagine in memoria diventa 4 volte più grande. Sul computer
// ?aa=fxaa|smaa|msaa lo cambia per provarlo sul proprio telefono (con ?debug si vedono i fotogrammi al secondo).
export const BORDI = ['fxaa', 'smaa', 'msaa'];
// gocce sul vetro (grafica/vetro.js): lato lungo della mappa in texel, quante gocce al massimo (scie comprese), quante
// volte al secondo si muovono. In media meno, più piccola e più lenta: è il telefono
SCHERMO.alta.gocce = { lato: 256, max: 160, hz: 30 };
SCHERMO.media.gocce = { lato: 192, max: 110, hz: 20 };

// quanto più del bianco sono le cose che devono brillare (fuoco, lampi, traccianti): con la post-produzione accesa
// superano la soglia del bagliore; senza, restano come prima
export function splendore(livello) { return SCHERMO[livello] ? 3 : 1; }

// (27/11) il tetto del bagliore: quello che il bagliore legge non va mai oltre TETTO per canale. Il fuoco è fatto di
// sbuffi che si sommano (grafica/effetti.js): dieci uno sull'altro facevano 25-30 volte il bianco e l'alone di uno
// scoppio diventava un sole («sembrano esplosioni nucleari», Davide). Il disco del sole arriva a 6: con 5 il suo alone
// quasi non cambia. Un numero non valido (NaN) non entra nel bagliore: si allargherebbe in un disco.
// Si cambia lo shader della libreria (postprocessing 6.39): se la riga cercata non c'è più, lo dice nella console (e
// strumenti/controlla-modelli.mjs ferma la compilazione: controlla che RIGA_BAGLIORE ci sia ancora).
const TETTO = 5;
export const RIGA_BAGLIORE = 'vec4 texel=texture2D(inputBuffer,vUv);';
// (5/12) l'uscita della soglia si divide per TETTO: così sta tra 0 e 1 e si scrive in un'immagine a 8 bit, metà memoria
// di una a 16. Il bagliore è lineare fino in fondo (medie pesate): basta moltiplicare l'intensità per TETTO (vedi sotto)
export const RIGA_SOGLIA = 'gl_FragColor=texel*mask;';
function tettoBagliore(bagliore) {
  const m = bagliore.luminanceMaterial, da = RIGA_BAGLIORE;
  if (!m.fragmentShader.includes(da) || !m.fragmentShader.includes(RIGA_SOGLIA)) {
    console.warn('bagliore: tetto non applicato (shader della libreria cambiato)'); return false;
  }
  m.fragmentShader = m.fragmentShader.replace(da,
    'vec4 texel=min(texture2D(inputBuffer,vUv),vec4(TETTO));if(!(texel.r>=0.0&&texel.g>=0.0&&texel.b>=0.0))texel=vec4(0.0);')
    .replace(RIGA_SOGLIA, 'gl_FragColor=texel*(mask/TETTO);');
  m.defines.TETTO = TETTO.toFixed(1);
  m.needsUpdate = true;
  return true;
}

// (5/12) l'SMAA dentro il passaggio degli effetti. Legge l'immagine della scena a colori estesi: i bordi si cercano e
// si mescolano sui colori tagliati al bianco, come prima (allora il taglio veniva prima di lui). Le righe cambiate:
// strumenti/controlla-modelli.mjs ferma la compilazione se una libreria nuova le perde
export const RIGHE_SMAA = ['texture2D(inputBuffer,blendingCoord.xy)', 'texture2D(inputBuffer,blendingCoord.zw)'];
export const LETTURA_BORDI = /texture2D\(inputBuffer,(vUv\d?)\)/g;
function smaaInsieme() {
  const smaa = new SMAAEffect({ preset: SMAAPreset.HIGH, edgeDetectionMode: EdgeDetectionMode.COLOR });
  const fs = smaa.getFragmentShader(), m = smaa.edgeDetectionMaterial;
  if (!RIGHE_SMAA.every(r => fs.includes(r)) || !LETTURA_BORDI.test(m.fragmentShader)) {
    console.warn('SMAA: righe della libreria cambiate, resta in un passaggio suo');
    smaa.dispose(); return null;
  }
  LETTURA_BORDI.lastIndex = 0;
  smaa.setFragmentShader(RIGHE_SMAA.reduce((t, r) => t.replace(r, `min(${r},vec4(1.0))`), fs));
  m.fragmentShader = m.fragmentShader.replace(LETTURA_BORDI, 'min(texture2D(inputBuffer,$1),vec4(1.0))');
  m.needsUpdate = true;
  // la profondità la vuole solo il modo «predicazione» (spento): con l'attributo il compositore copiava a ogni
  // fotogramma tutta la profondità della scena in un'altra immagine, a piena risoluzione, per niente
  smaa.setAttributes(EffectAttribute.CONVOLUTION);
  return smaa;
}

// sole (6/12): { dir, col }, la direzione del sole e il colore del sole del cielo (gli stessi oggetti che meteo.js
// aggiorna), per i riflessi nell'obiettivo; senza, niente riflessi
export function creaSchermo(renderer, scena, camera, livello, scelta, sole = null) {
  const o = SCHERMO[livello];
  if (!o) return null;
  let bordi = BORDI.includes(scelta) ? scelta : o.bordi;
  const campioni = bordi === 'msaa' ? Math.min(4, renderer.capabilities.maxSamples || 0) : 0;
  if (bordi === 'msaa' && !campioni) bordi = 'fxaa';   // la scheda non sa fare il campionamento multiplo
  // stencil: il proprio aereo ci scrive 1 e i segni sopra i bersagli lo rispettano (vedi grafica/segni.js); il
  // passaggio della scena lo deve anche pulire a ogni fotogramma, se no si accumula
  const composer = new EffectComposer(renderer, { frameBufferType: THREE.HalfFloatType, multisampling: campioni, stencilBuffer: true });
  const passoScena = new RenderPass(scena, camera);
  passoScena.clearPass.setClearFlags(true, true, true);
  composer.addPass(passoScena);
  // (5/12) la profondità e lo stencil servono solo dentro il disegno della scena: dopo si buttano. Sui telefoni la
  // scheda tiene l'immagine in piccoli tasselli e a fine passaggio li ricopia in memoria: così salta 5 MB a fotogramma.
  // Col campionamento multiplo (alta) ci pensa già three quando risolve i campioni
  const gl = renderer.getContext();
  if (!campioni && typeof gl.invalidateFramebuffer === 'function') {
    const disegnaScena = passoScena.render.bind(passoScena);
    passoScena.render = (r, entrata, uscita, dt, stencil) => {
      disegnaScena(r, entrata, uscita, dt, stencil);
      if (passoScena.renderToScreen) return;
      r.setRenderTarget(entrata);
      gl.invalidateFramebuffer(gl.FRAMEBUFFER, [gl.DEPTH_STENCIL_ATTACHMENT]);
    };
  }

  // soglia 1.0: solo ciò che è sopra il bianco. Il cielo e le nuvole arrivano al massimo a 1, il disco del sole a 6
  const bagliore = new BloomEffect({
    mipmapBlur: true, luminanceThreshold: 1.0, luminanceSmoothing: 0.25, intensity: o.bagliore, radius: 0.72, levels: o.livelli,
  });
  const soglia8 = tettoBagliore(bagliore);
  if (soglia8) bagliore.intensity = o.bagliore * TETTO;   // la soglia è scritta divisa per TETTO (vedi RIGA_SOGLIA)
  // taglio: l'immagine si taglia al bianco PRIMA del bagliore e della curva di tono, come faceva lo schermo a 8 bit.
  // Senza, il fuoco (tanti sbuffi sommati a colori estesi) resta tutto rosso invece che giallo-bianco. Il bagliore
  // legge l'immagine non tagliata (fino a TETTO, vedi tettoBagliore): per questo l'alone c'è lo stesso.
  const taglio = new Effect('taglio', 'void mainImage(const in vec4 c, const in vec2 uv, out vec4 o) { o = vec4(min(c.rgb, vec3(1.0)), c.a); }');
  const tono = new ToneMappingEffect({ mode: ToneMappingMode.NEUTRAL });
  const colore = new HueSaturationEffect({ saturation: 0.05 });
  const contrasto = new BrightnessContrastEffect({ contrast: 0.06 });
  const vignetta = new VignetteEffect({ offset: 0.32, darkness: 0.42 });
  const effetti = [taglio, bagliore, tono, colore, contrasto, vignetta];
  // le gocce sul vetro, subito dopo il taglio: dentro la goccia si rilegge la scena spostata (vedi GLSL_GOCCE)
  const gocce = o.gocce ? effettoGocce() : null;
  if (gocce) effetti.splice(effetti.indexOf(taglio) + 1, 0, gocce.effetto);
  // (5/12) l'SMAA nello stesso passaggio, per primo (la libreria mette davanti gli effetti che leggono i vicini). Se
  // una libreria nuova non ha più le righe da cambiare resta in un passaggio suo, dopo, come prima
  const smaa = bordi === 'smaa' ? smaaInsieme() : null;
  if (smaa) effetti.unshift(smaa);
  // (9/12, giro 2) il trailer d'apertura (cinema): la scia della velocità subito dopo il taglio (rilegge la scena come
  // le gocce), la pellicola dopo la vignetta. Sempre nella catena, spenti con le uniformi (vedi effettiFilm)
  const film = effettiFilm();
  // (16/12) l'aria che trema sopra i fuochi: rilegge la scena come le gocce e la scia (spenta con `n` = 0)
  const calore = effettoCalore();
  effetti.splice(effetti.indexOf(taglio) + 1, 0, calore.effetto);
  effetti.splice(effetti.indexOf(taglio) + 1, 0, film.mossa);
  effetti.splice(effetti.indexOf(vignetta) + 1, 0, film.pellicola);
  if (o.grana) {
    const grana = new NoiseEffect({ premultiply: true, blendFunction: BlendFunction.ADD });
    grana.blendMode.opacity.value = o.grana;
    effetti.push(grana);
  }
  // FXAA e SMAA vanno dopo il tono: lavorano sui colori finali (in un passaggio a parte: leggono i pixel vicini). Il
  // bagliore e il tono stanno nello stesso passaggio (uno shader solo)
  const passaggi = [new EffectPass(camera, ...effetti)];
  if (bordi === 'fxaa') passaggi.push(new EffectPass(camera, new FXAAEffect()));
  if (bordi === 'smaa' && !smaa) passaggi.push(new EffectPass(camera, new SMAAEffect({ preset: SMAAPreset.HIGH, edgeDetectionMode: EdgeDetectionMode.COLOR })));
  for (const p of passaggi) composer.addPass(p);
  // la soglia del bagliore a 8 bit (dopo addPass: lì la libreria le dà il tipo del compositore, 16 bit)
  if (soglia8) {
    const t = bagliore.luminancePass.renderTarget;
    t.texture.type = THREE.UnsignedByteType;
    t.dispose();
  }

  let acceso = true, scenaOra = scena;   // (18/12) scenaOra: l'hangar 3D è una scena a parte (scena.js, hangar)
  const lente = sole ? creaLente(renderer) : null;
  return {
    // w, h in pixel CSS: il composer legge la densità dal renderer
    misura(w, h) { composer.setSize(w, h, false); calore.u.asp.value = w / Math.max(1, h); },
    // l'aria che trema: lista di { x, y, r, f } in schermo 0..1 (y verso l'alto), al massimo 4
    calore(lista) {
      const u = calore.u, k = Math.min(4, lista.length);
      u.n.value = k;
      for (let i = 0; i < k; i++) u.fonti.value[i].set(lista[i].x, lista[i].y, lista[i].r, lista[i].f);
    },
    disegna(dt) {
      if (!acceso) { renderer.render(scenaOra, camera); return; }
      if (film.u.forza.value > 0) film.u.tempo.value = (film.u.tempo.value + (dt || 0.016)) % 100;
      if (calore.u.n.value > 0) calore.u.tempo.value = (calore.u.tempo.value + (dt || 0.016)) % 100;
      composer.render(dt);
      // i riflessi del sole: misurano la scena ancora a colori estesi (inputBuffer, dove la disegna il primo passaggio)
      if (lente && scenaOra === scena) lente.disegna(camera, composer.inputBuffer.texture, sole.dir, sole.col, dt, sole.copertura);   // nell'hangar niente riflessi del sole
    },
    // (18/12) quale scena si disegna: il mondo o l'hangar 3D (stesse passate, stesso colore, stessi bordi)
    cambiaScena(nuova) { scenaOra = nuova || scena; composer.setMainScene(scenaOra); if (lente) lente.azzera(); },
    // risparmio 3: si torna al disegno diretto (la curva di tono la fa allora il renderer, come prima)
    accendi(si) { acceso = !!si; if (lente) lente.azzera(); },
    acceso: () => acceso,
    bordi,
    // per meteo.js: le uniformi delle gocce, le opzioni della qualità e se la post-produzione è accesa
    gocce: gocce && { uniformi: gocce.uniformi, opzioni: o.gocce, acceso: () => acceso },
    // per le prove: i riflessi del sole (lente.leggi)
    lente,
    // il trailer: la pellicola (0..1) e la scia della velocità (0..1, scena.js la lega al vento della camera)
    cinema(f) { film.u.forza.value = f || 0; if (!f) film.u.scia.value = 0; },
    scia(v) { film.u.scia.value = film.u.forza.value > 0 ? Math.max(0, Math.min(1, v || 0)) : 0; },
  };
}

// ---------------------------------------------------------------- il trailer: pellicola e scia della velocità

// Davide (9/12 sera): «magari aggiungici qualche effetto post produzione», solo per il video d'apertura: il gioco non
// deve diventare più pesante. Due effetti che restano sempre nella catena e si accendono con le uniformi (aggiungerli
// e toglierli ricompilerebbe lo shader, sul telefono un fermo): a forza 0 costano un confronto per pixel.
//   mossa      la scia della velocità: verso i bordi l'immagine si allunga verso il centro (6 letture lungo il raggio),
//              come l'otturatore aperto di una cinepresa che corre con l'aereo. Al centro niente: l'aereo resta nitido
//   pellicola  il colore da film (ombre un filo verso il verde-azzurro, luci verso l'ambra, un po' più di contrasto),
//              la vignetta più stretta e la grana che cambia a ogni fotogramma
const GLSL_MOSSA = `
uniform float scia;
void mainImage(const in vec4 c, const in vec2 uv, out vec4 o) {
  o = c;
  if (scia > 0.0) {
    vec2 d = uv - 0.5;
    float k = smoothstep(0.14, 0.72, length(d * vec2(1.5, 1.0))) * scia * 0.016;
    if (k > 0.0005) {
      vec3 s = c.rgb;
      for (int i = 1; i < 6; i++) s += min(texture2D(inputBuffer, uv - d * (k * float(i))).rgb, vec3(1.0));
      o.rgb = s / 6.0;
    }
  }
}`;
const GLSL_PELLICOLA = `
uniform float forza; uniform float tempo;
void mainImage(const in vec4 c, const in vec2 uv, out vec4 o) {
  o = c;
  if (forza > 0.0) {
    vec3 col = c.rgb;
    float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
    col += forza * mix(vec3(-0.016, 0.004, 0.018), vec3(0.03, 0.012, -0.02), smoothstep(0.15, 0.85, l));
    col = mix(vec3(l), col, 1.0 + 0.06 * forza);
    col = (col - 0.5) * (1.0 + 0.08 * forza) + 0.5;
    vec2 d = (uv - 0.5) * vec2(1.25, 1.0);
    col *= 1.0 - 0.36 * forza * smoothstep(0.3, 0.8, length(d));
    vec2 g = floor(uv * vec2(907.0, 613.0)) + floor(fract(tempo * 3.71) * 97.0);
    float n = fract(sin(dot(g, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    col += n * 0.045 * forza * (1.0 - 0.5 * l);
    o.rgb = clamp(col, 0.0, 1.0);
  }
}`;
function effettiFilm() {
  const u = { forza: new THREE.Uniform(0), tempo: new THREE.Uniform(0), scia: new THREE.Uniform(0) };
  const mossa = new Effect('mossa', GLSL_MOSSA, { uniforms: new Map([['scia', u.scia]]) });
  const pellicola = new Effect('pellicola', GLSL_PELLICOLA, { uniforms: new Map([['forza', u.forza], ['tempo', u.tempo]]) });
  return { mossa, pellicola, u };
}

// ---------------------------------------------------------------- aria che trema

// (16/12) l'aria che trema sopra i fuochi: fino a 4 punti caldi (x, y in schermo 0..1, raggio in altezza di schermo, forza),
// l'immagine sopra ognuno si sposta di poco con un'onda che sale. Rilegge la scena spostata, come le gocce (spostare le
// coordinate di tutto il passaggio non può stare con la mescola SMAA). n = 0: niente
const GLSL_CALORE = `
uniform vec4 fonti[4]; uniform float n; uniform float tempo; uniform float asp;
void mainImage(const in vec4 c, const in vec2 uv, out vec4 esce) {
  esce = c;
  if (n < 0.5) return;
  vec2 o = vec2(0.0);
  for (int i = 0; i < 4; i++) {
    if (float(i) >= n) break;
    vec4 f = fonti[i];
    vec2 d = vec2((uv.x - f.x) * asp / (f.z * 0.7), (uv.y - f.y - f.z * 0.9) / (f.z * 1.5));
    float w = 1.0 - clamp(length(d), 0.0, 1.0);
    w = w * w * f.w;
    float fase = uv.y * 70.0 - tempo * 7.0 + f.x * 31.0;
    o += vec2(sin(fase) + 0.5 * sin(fase * 2.3 + 1.7), 0.35 * cos(fase * 1.3)) * w * 0.0045;
  }
  if (dot(o, o) > 1e-8) esce = vec4(min(texture2D(inputBuffer, uv + o).rgb, vec3(1.0)), c.a);
}`;
function effettoCalore() {
  const u = { fonti: new THREE.Uniform(Array.from({ length: 4 }, () => new THREE.Vector4())), n: new THREE.Uniform(0), tempo: new THREE.Uniform(0), asp: new THREE.Uniform(1.78) };
  return { effetto: new Effect('calore', GLSL_CALORE, { uniforms: new Map(Object.entries(u)) }), u };
}

// ---------------------------------------------------------------- gocce sul vetro

// Ogni goccia d'acqua sul vetro è una lentina: dentro si vede il mondo capovolto e rimpicciolito. La mappa delle gocce
// (grafica/vetro.js) dà per ogni texel il centro della sua goccia (rg, in texel dal centro del texel, ±scala) e il
// raggio (b, fino a scala); a: c'è una goccia. Qui il cerchio si rifà esatto a ogni pixel (n: dal centro al pixel, 1
// sul bordo): il punto da cui si legge l'immagine si sposta contro n, di più nelle gocce grandi (lente.x volte il
// raggio, fino a lente.w texel), al bordo l'acqua si scurisce (lente.y) e in alto un puntino di luce, il cielo
// riflesso (lente.z). Sulla lente della camera le gocce sono sfocate: meno spostamento, meno bordo, meno luce e il
// contorno sfumato (morbido: da dove, in d², comincia a sfumare; lo decide meteo.js). forza 0 = nessuna goccia:
// niente letture della mappa. Si spegne con l'uniforme, mai cambiando l'effetto (il telefono ricompilerebbe lo
// shader a metà volo).
const GLSL_GOCCE = `
uniform sampler2D mappa; uniform float forza; uniform float scala; uniform float morbido; uniform vec2 dimensione;
uniform vec4 lente;
uniform vec3 rivoli;   // (16/12) sul tettuccio in cabina sotto la pioggia: x quanto, y quanto corre l'aria (0..1), z il tempo
void mainImage(const in vec4 c, const in vec2 uv, out vec4 o) {
  o = c;
  // i rivoli: fili d'acqua che salgono e si spostano di lato sul tettuccio (l'aria li spinge), ognuno con la sua partenza,
  // la sua curva e la sua testa che avanza; dietro la testa resta un filo che si asciuga. Rifrangono un poco l'immagine
  if (rivoli.x > 0.0) {
    float asp = dimensione.x / dimensione.y, taglio = 0.0; vec2 sp = vec2(0.0);
    for (int i = 0; i < 5; i++) {
      float f = float(i), h = fract(sin(f * 12.9898 + 4.1) * 43758.5453), h2 = fract(sin(f * 78.233 + 1.7) * 12345.6789);
      float giro = fract(rivoli.z * (0.05 + 0.1 * rivoli.y) * (0.6 + h2) + h);            // 0..1: dov'è la testa lungo il filo
      float y = uv.y - 0.08, testa = giro * 1.15, lungo = 0.3 + 0.3 * h2;
      float x = (0.08 + 0.84 * h) + (h2 - 0.5) * 0.35 * y + 0.018 * sin(y * 11.0 + f * 2.3 + rivoli.z * 0.3);
      float d = abs(uv.x - x) * asp;
      float m = (1.0 - smoothstep(0.0012, 0.0045, d)) * smoothstep(testa - lungo, testa - lungo * 0.2, y) * (1.0 - smoothstep(testa - 0.01, testa, y)) * step(0.0, y);
      taglio = max(taglio, m); sp += vec2((h - 0.5) * 2.0, 0.0) * m;
    }
    if (taglio > 0.0) {
      vec3 dentro = min(texture2D(inputBuffer, uv + sp * 0.006 + vec2(0.0, -0.003 * taglio)).rgb, vec3(1.0));
      o.rgb = mix(o.rgb, dentro, taglio * rivoli.x * 0.7) + 0.045 * taglio * rivoli.x;   // trasparenti: solo un riflesso chiaro, niente scuro
    }
  }
  if (forza > 0.0) {
    vec4 t = texture2D(mappa, uv);
    if (t.a > 0.5) {
      vec2 p = uv * dimensione;
      float r = t.b * scala;
      vec2 n = (p - floor(p) - 0.5 - (t.rg * 255.0 - 128.0) / 127.0 * scala) / max(r, 0.01);
      float m = (1.0 - smoothstep(morbido, 1.0, dot(n, n))) * forza;
      if (m > 0.0) {
        // (5/12) dentro la goccia si rilegge la scena spostata, tagliata al bianco come il resto. Prima si spostava il
        // punto di lettura di tutto il passaggio, che però non può stare con la mescola SMAA. In questo testo GLSL non
        // va mai scritto il nome della funzione che sposta le coordinate: la libreria lo cerca e rifiuta l'effetto
        vec2 q = uv - n * (min(r, lente.w) * lente.x * m) / dimensione;
        vec3 dentro = min(texture2D(inputBuffer, q).rgb, vec3(1.0));
        float bordo = smoothstep(0.35, 1.0, dot(n, n)) * m * lente.y;
        vec2 l = n - vec2(-0.3, 0.4);
        float luce = (1.0 - smoothstep(0.0, 0.05, dot(l, l))) * m * (0.4 + 0.6 * min(1.0, r / lente.w)) * lente.z;
        o.rgb = dentro * (1.0 - bordo) + luce;
      }
    }
  }
}`;

function effettoGocce() {
  const uniformi = {
    mappa: new THREE.Uniform(null), forza: new THREE.Uniform(0), scala: new THREE.Uniform(14), morbido: new THREE.Uniform(0.8),
    dimensione: new THREE.Uniform(new THREE.Vector2(256, 144)), rivoli: new THREE.Uniform(new THREE.Vector3()), lente: new THREE.Uniform(new THREE.Vector4(3, 0.45, 0.7, 8)),
  };
  const effetto = new Effect('gocce', GLSL_GOCCE, { uniforms: new Map(Object.entries(uniformi)) });
  return { effetto, uniformi };
}

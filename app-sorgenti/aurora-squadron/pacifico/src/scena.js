// Aurora Squadron: Pacific 1942 — la grafica della prova: legge lo stato della simulazione e lo disegna. Non decide
// niente del gioco: qui si può usare Math liberamente, un fotogramma diverso tra due telefoni non cambia la partita.
//
// Direzione visiva (bibbia approvata il 21/11/2026): realismo da foto della US Navy del 1942. Cielo chiaro con foschia
// all'orizzonte, oceano profondo blu scuro, laguna turchese sopra la sabbia di corallo, cumuli bassi, isole piatte.
// Pezzi: cielo (shader), mare (shader con onde e fondale cotto in una texture), isole (mesh dalla stessa funzione di
// quota della simulazione), piste, edifici, cespugli e alberi, nuvole a ciuffi, l'aereo del giocatore (il P-51D di
// grafica/mustang.js o uno dei caccia di grafica/caccia.js; solo se non arriva, un Wildcat fatto in codice), traccianti
// (grafica/traccianti.js), fumo e scoppi a sprite (grafica/effetti.js), vento e nuvole da attraversare. I nemici (Zero,
// contraerea, aerei a terra) li disegna nemici3d.js.

import * as THREE from 'three';
import { quotaSuolo, quotaSolida, ATOLLO, AREA, PORTAEREI, naveInMondo, quotaPonte } from './sim/mondo.js';
import { REGOLE } from './sim/volo.js';
import { POSTI } from './sim/mitraglieri.js';   // (126) dove sta la camera del mitragliere
import { rng } from './sim/numeri.js';
import { LIVREA } from './onori.js';
import { livreaVista } from './apertura/livrea-trailer.js';   // (18/12) nel trailer e nei filmati l'aereo ha la vernice d'epoca, mai la tinta della livrea scelta
import { creaBacheca } from './grafica/bacheca.js';
import { leggiHangar } from './hangar.js';
import { caricaMustang, ombraLeggera, ATTACCHI } from './grafica/mustang.js';
import { caricaCaccia } from './grafica/caccia.js';
import { SCHEDA, PRIMO } from './aerei/index.js';
import { ambienteRiflessi } from './grafica/ambiente.js';
import { creaHangar3d, posaParcheggiato, posaCamera, HANGAR } from './grafica/hangar3d.js';   // (18/12) l'hangar come scena 3D vera
import { AEREI } from './sim/aerei-dati.js';
import { creaNemici3d } from './nemici3d.js';
import { riduciPerQualita } from './grafica/riduci.js';
import { caricaFlotta, CIELO_MODELLI, ogniModello, materialeModello, FLOTTA } from './grafica/flotta.js';
import { creaMare, ORDINE_CIELO, STENCIL_MARE } from './grafica/mare.js';
import { creaIsole, creaPiste, creaEdifici, creaPiante, formePiante } from './grafica/terra.js';
import { caricaPiante, SPECIE_VERE } from './grafica/piante.js';
import { creaSottobosco } from './grafica/sottobosco.js';
import { senzaNave } from './grafica/senza-nave.js';
import { caricaNuvole, creaNuvoleVere } from './grafica/nuvole.js';
import { cuociLontane } from './grafica/sagome.js';
import { VENTO } from './grafica/foglie.js';
import { STRATO_OMBRE } from './grafica/ritaglio.js';
import { creaEffetti, VENTO_ARIA } from './grafica/effetti.js';
import { creaOrdigni } from './grafica/ordigni.js';
import { creaRullaggio } from './grafica/rullaggio.js';
import { creaLso } from './grafica/lso.js';
import { creaForiAereo, creaOlio } from './grafica/danni-aereo.js';
import { creaRottami } from './grafica/rottami.js';
import { creaFx } from './grafica/fx/effekseer.js';
import { insegui, kEsatta } from './insegui.js';
import { kDietro, profiloAereo, CHASE_ARENA, CHASE_LIBERO, SEGUE, dietroChase, lontanaChase, sguardoDietro } from './inquadratura.js';   // (18/12) la camera da dietro tiene l'aereo intero nel rettangolo sicuro dello schermo
import { geometriaScia, materialeScia, luceScia, scieDiNotte, lumeScia, stendiScia, scia } from './grafica/traccianti.js';
import { creaBasi, edificiBasi } from './grafica/basi.js';
import { creaRisacca } from './grafica/risacca.js';
import { creaTraffico } from './grafica/traffico-basi.js';
import { creaSegniGuerra } from './grafica/segni-guerra.js';
import { creaRilievi, cima } from './grafica/rilievi.js';
import { RILIEVI } from './sim/rilievi.js';
import { creaMeteo } from './grafica/meteo.js';
import { OMBRA } from './grafica/ombra-nuvole.js';
import { creaFari } from './grafica/fari.js';
import { creaSchermo, splendore, SCHERMO } from './grafica/schermo.js';
import { creaSegni } from './scuola-segni.js';
import { creaMaterialeElica, creaGeometriaElica, RAGGIO_DISCO, GIRO_FANTASMI } from './grafica/elica.js';
import { installaAtmosfera, aggiornaAtmosfera, glslAria, UNIFORMI_ATM, ALONE_SOLE, TETTO_ALONE } from './grafica/atmosfera.js';

// tavolozza della bibbia visiva
const COL = {
  cielo: '#9CC3DD', zenit: '#4c85c0', foschia: '#C9DBE3', oceano: '#123E5C', laguna: '#3FB3B5', sabbia: '#E6DCC3',
  giungla: '#3D5A2E', macchia: '#66733f', bluGrigio: '#64788A', grigioChiaro: '#C4C8CA', sole: '#fff1d8',
};
// verso il sole: si parte col sole del mattino, basso a est-nordest (l'attacco a Midway cominciò poco dopo l'alba);
// poi lo muove grafica/meteo.js lungo il giorno. Cielo, mare, nuvole e ombre leggono questo stesso vettore.
const SOLE = new THREE.Vector3(0.72, 0.42, -0.36).normalize();

// dpr: la risoluzione di partenza (pixel disegnati per punto dello schermo, mai più dello schermo); dprMax: fin dove può
// salire da sola se il dispositivo ce la fa (main.js, la scala dei gradini). (5/12) In media si parte da 2, non più da 1,5:
// su un iPhone (3 punti per pixel) 1,5 è metà risoluzione per lato, e il gioco partiva pixellato; se il telefono non
// regge, la scala scende da sola dopo due finestre lente (5 s). erroreRilievi in media da 1 a 1,33: si misura in pixel
// disegnati a dpr pieno (scena: perPixel / dprPieno), e così le isole restano con gli stessi triangoli di prima
// lod*: i livelli di dettaglio, in metri dalla camera (vedi grafica/terra.js); erroreRilievi: quanti pixel può sbagliare
// sullo schermo la maglia delle isole vere (grafica/rilievi.js); anisotropia: quanto restano nitide
// le texture viste di sbieco (il suolo e il mare visti da un aereo lo sono quasi sempre); modelli: il materiale dei
// modelli veri (grafica/flotta.js): 'pbr' Standard con i riflessi del cielo, 'lambert' più leggero (i telefoni stanno
// in media: lo Standard su uno scafo che riempie lo schermo costa troppo), con il cielo solo come luce
export const QUALITA = {
  alta:  { dpr: 2,   dprMax: 2,   ombre: 2048, antialias: true,  passoIsole: 9,  fondale: 1024, piante: 2400, nuvole: 90, nebbia: 0.000085, lodIsole: 2400, lodVicino: 260,  lodLontano: 6500, sagoma: 96, anisotropia: 8, modelli: 'pbr', erroreRilievi: 0.75 },
  media: { dpr: 2,   dprMax: 2,   ombre: 1024, antialias: true,  passoIsole: 13, fondale: 768,  piante: 1400, nuvole: 60, nebbia: 0.000095, lodIsole: 1800, lodVicino: 180,  lodLontano: 5000, sagoma: 64, anisotropia: 4, modelli: 'lambert', erroreRilievi: 1.33 },
  bassa: { dpr: 1,   dprMax: 1.5, ombre: 0,    antialias: false, passoIsole: 20, fondale: 512,  piante: 600,  nuvole: 34, nebbia: 0.00011,  lodIsole: 1200, lodVicino: 130,  lodLontano: 3200, sagoma: 48, anisotropia: 2, modelli: 'lambert', erroreRilievi: 1.5 },
};

// Le visuali. Davide (27/11): «un pulsante per cambiare visuale: dentro la cabina, fuori, e magari bloccata sull'ala o
// sulla fusoliera guardando avanti; fai qualche altra visuale bella». Si passano in quest'ordine (main.js: V e il
// pulsante VIEW avanti, Shift+V indietro). Solo grafica: non entrano nella simulazione né nel replay.
//   attacco   dove sta la camera, nel riferimento dell'aereo (aereo.occhi, aereo.attacchi): la camera segue l'aereo
//             come la cabina. Senza attacco 'dietro' insegue con la molla, 'passaggio' sta ferma in un punto del mondo
//   giu       quanto guarda in basso (radianti) · vicino: il piano vicino (m) · fov: campo visivo verticale (gradi)
//   scossa    quanto si sposta la camera ai colpi (m per trauma²) · giro: quanto beccheggia (rad): poco dove è attaccata
//   aereo     cosa si vede dell'aereo (aereo.vista; disco: quanto si vede il disco dell'elica)
//   senzaAereo  il proprio aereo non si disegna (cabina: l'immagine 2D del mirino e l'HUD, hud.js)
//   bocca     grandezza del lampo delle armi di sinistra (ala: è lì vicino)
//   pioggia   entro quanti metri le gocce intorno spariscono (in cabina non devono entrare nel tettuccio)
//   mirino    false: niente mirino (il passaggio è una ripresa, non si mira) · vento: le righe del vento
//   lente     le gocce stanno sulla lente della camera (fuori), non sul tettuccio (cabina)
// (i segni sopra i bersagli non coprono mai il proprio aereo in nessuna visuale: lui scrive 1 nello stencil, vedi
// marcaStencil, e grafica/segni.js disegna solo dove lo stencil non è 1)
//   titolo    il nome scritto sullo schermo quando si cambia
// Gli attacchi sono stati provati a occhio con ?debug (window.__attacchi). Quando l'aereo è giù (fermo) si guarda
// sempre da dietro.
export const VISTE = ['dietro', 'cabina', 'dorso', 'ala', 'muso', 'coda', 'passaggio'];
const FUORI = { elica: true, disco: 1 };
export const VISTA = {
  // (4/12) vicino 1 invece di 0,5: la camera sta 12 m dietro l'aereo (16 in vetrina), nulla si avvicina a meno di un
  // metro. La precisione della profondità lontano raddoppia (a 3 km da ~1 m a ~0,5 m): meno sfarfallio dove scie,
  // schiuma, strade e coste toccano il mare o il terreno
  dietro:    { titolo: 'CHASE', vicino: 1, fov: 60, scossa: 0.55, giro: 0.006, pioggia: 0.3 },
  // cabina (6/12, Davide: «la cabina falla ancora più semplice davvero, mettici una simil foto 2D, ma solo fino al
  // supporto dello HUD e al cruscotto che lo regge, il resto manco fallo vedere, lascia spazio alla scena, al gioco»):
  // dagli occhi del pilota il proprio aereo non si disegna. hud.js mette sotto a tutto l'immagine della cabina dell'aereo
  // (7/12: una fotografia per aereo, col suo cruscotto, il suo collimatore, i montanti e il muso, grafica/cabine.js), e
  // sopra l'anello del mirino, uguale per tutti. Lo sguardo scende appena (0,06 rad): l'anello sta un po' sopra il centro.
  // (4/12-6/12 c'era la cabina del P-51D fatta in codice, grafica/cabina.js: è nella storia di git)
  cabina:    { titolo: 'COCKPIT', attacco: 'occhi', giu: 0.06, vicino: 0.5, fov: 60, scossa: 0.07, giro: 0.012, pioggia: 1.8, senzaAereo: true },
  dorso:     { titolo: 'FUSELAGE', attacco: 'dorso', giu: 0.07, vicino: 0.12, fov: 66, scossa: 0.1, giro: 0.008, pioggia: 0.3 },
  ala:       { titolo: 'WING', attacco: 'ala', giu: 0.03, vicino: 0.1, fov: 70, scossa: 0.08, giro: 0.008, pioggia: 0.6, bocca: 0.35 },
  muso:      { titolo: 'NOSE', attacco: 'muso', giu: 0.05, vicino: 0.08, fov: 70, scossa: 0.06, giro: 0.008, pioggia: 0.6, aereo: { ...FUORI, elica: false, disco: 0.35 } },
  coda:      { titolo: 'TAIL', attacco: 'coda', giu: 0.07, vicino: 0.2, fov: 62, scossa: 0.2, giro: 0.006, pioggia: 0.3 },
  passaggio: { titolo: 'FLY-BY', vicino: 1, fov: 60, scossa: 0, giro: 0, pioggia: 0.3, mirino: false, vento: false },
  // guardare dietro (4/12, Davide: «un pulsante, finché lo premo, soprattutto al computer, posso vedere la mia coda per
  // capire chi mi sta sparando alle spalle»): non è tra le VISTE che si passano, vale solo finché si tiene premuto B,
  // il tasto centrale del mouse, B del gamepad o LOOK BACK sul telefono (main.js, guardaDietro). La camera sta davanti
  // e sopra il muso e guarda oltre la coda (INDIETRO): l'aereo intero in basso, dietro il cielo di chi lo insegue.
  // Niente mirino: si guarda, non si mira
  indietro:  { titolo: 'LOOK BACK', vicino: 0.5, fov: 62, scossa: 0.3, giro: 0.006, pioggia: 0.3, mirino: false },
  // (18/12, Davide: «nei bombardieri per sparare prevedi la possibilità di cambiare visuale ed essere uno dei mitraglieri») seduti
  // a un posto (main.js, il pulsante VIEW; sim/mitraglieri.js): la camera sta alla canna del posto e guarda dove punta la mira
  // (partita.mitrAim, nel riferimento dell'aereo), col «sopra» dell'aereo. Non è tra le VISTE che si passano: ci si entra dal posto
  mitragliere: { titolo: 'GUNNER', vicino: 0.15, fov: 58, scossa: 0.14, giro: 0, pioggia: 0.3 },
};
// dove sta la camera che guarda dietro, nel riferimento dell'aereo (m): avanti dal muso, su lungo il «sopra» del volo;
// guarda un punto `lontano` metri dietro l'aereo e `alto` metri sopra: in volo dritto l'aereo sta a circa due terzi
// dell'altezza dello schermo e chi è dietro alla stessa quota appena sopra il centro, libero dalla coda
// (`largo`: metà del campo orizzontale, come tangente, sotto cui la camera si allontana; `lontanoMax` il massimo)
const INDIETRO = { avanti: 9, su: 2.6, lontano: 60, alto: 1, largo: 0.75, lontanoMax: 1.8 };
for (const nome of Object.keys(VISTA)) {
  const v = VISTA[nome];
  Object.assign(v, { nome, aereo: v.aereo || FUORI, mirino: v.mirino ?? true, vento: v.vento ?? true, lente: nome !== 'cabina', bocca: v.bocca ?? 1 });
  // quello che serve fuori da qui (main.js, hud.js, nemici3d.js): sempre lo stesso oggetto, niente di nuovo a ogni chiamata
  v.info = Object.freeze({ nome, titolo: v.titolo, mirino: v.mirino, lente: v.lente });
}

// pezzi di shader comuni: la foschia degli shader fatti qui (mare, nuvole), la stessa prospettiva aerea dei materiali
// di three (grafica/atmosfera.js): atmFoschia(colore, dalla camera al punto, 1 = l'aria si dirada salendo)
const GLSL_NEBBIA = `
uniform vec3 nebbiaCol; uniform float nebbiaDens;
${glslAria('nebbiaCol', 'nebbiaDens')}`;

export function creaScena(canvas, partita, livello, aereoIniziale = 'p51') {
  const q = QUALITA[livello] || QUALITA.media;
  riduciPerQualita(q.modelli);   // texture dei modelli più piccole sui telefoni (grafica/riduci.js)
  // (5/12) la prospettiva aerea al posto della nebbia di un colore: prima che si compili qualunque materiale
  installaAtmosfera();
  // con la post-produzione (grafica/schermo.js) l'antialias lo fa lei: quello della tela sarebbe memoria sprecata
  const conSchermo = !!SCHERMO[livello];
  // stencil: il proprio aereo ci scrive 1, e i segni sopra i bersagli non si disegnano lì (vedi marcaStencil)
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: q.antialias && !conSchermo, powerPreference: 'high-performance', stencil: true });
  // le chiamate e i triangoli (?debug) si contano su tutto il fotogramma, non solo sull'ultimo passaggio
  renderer.info.autoReset = false;
  // quanto più del bianco brillano fuoco, lampi e traccianti (sopra 1 accendono il bagliore della post-produzione)
  const lume = splendore(livello);
  // la risoluzione piena del livello (main.js la può abbassare se il telefono fatica, vedi pixel())
  const dprPieno = Math.min(window.devicePixelRatio || 1, q.dpr);
  renderer.setPixelRatio(dprPieno);
  renderer.toneMapping = THREE.NeutralToneMapping;
  renderer.toneMappingExposure = 1.0;
  renderer.shadowMap.enabled = !!q.ombre;
  renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.localClippingEnabled = true;   // le navi nemiche si tagliano al pelo dell'acqua (nemici3d.js, PELO_ACQUA)

  const scena = new THREE.Scene();
  const foschia = new THREE.Color(COL.foschia);
  scena.background = foschia.clone();
  scena.fog = new THREE.FogExp2(foschia, q.nebbia);
  const comuni = { nebbiaCol: { value: foschia }, nebbiaDens: { value: q.nebbia }, tempo: { value: 0 }, ...UNIFORMI_ATM };

  const camera = new THREE.PerspectiveCamera(60, 1, 0.5, 26000);

  // luci: sole del mattino e luce diffusa del cielo
  const BAGLIORE = new THREE.Color('#ff9a45'), LATTE = new THREE.Color('#b9c1c9'), LATTE_DENS = 0.0022, LATTE_MESCOLA = 0.55;   // (17/12) la nebbia dentro le nuvole: il 16/12 erano 0.004 e 0.8 e a 1200 m, a livello delle cime, tutto il mondo diventava bianco
  const luceCielo = new THREE.HemisphereLight('#dcecf7', '#8a8a6a', 1.25);
  scena.add(luceCielo);
  const sole = new THREE.DirectionalLight(COL.sole, 2.6);
  sole.position.copy(SOLE).multiplyScalar(400);
  scena.add(sole, sole.target);
  if (q.ombre) {
    sole.castShadow = true;
    // ombre (Davide 22/11: «siamo vicino al terreno, si vedono le ombre»): una mappa sola, centrata dove cade l'ombra
    // dell'aereo e grande quanto serve alla quota (vedi aggiornaOmbra): bassi e vicini è fitta e nitida, alti si allarga
    sole.shadow.mapSize.set(q.ombre, q.ombre);
    const c = sole.shadow.camera; c.near = 1; c.far = 2400;
    sole.shadow.bias = -0.0004; sole.shadow.normalBias = 0.6;
    // (2/12) la luce vede anche lo strato delle ombre: lì stanno i gemelli che fanno l'ombra di aerei e mezzi nemici,
    // con le sole copie vicine (grafica/ritaglio.js); la camera del giocatore non li vede
    c.layers.enable(STRATO_OMBRE);
  }
  // la mappa d'ambiente (il cielo cotto una volta, grafica/ambiente.js): riflessi sul metallo del P-51D e luce del
  // cielo sui modelli veri di navi, aerei e mezzi. Si fa subito: basi e nemici la ricevono già alla creazione.
  // Non va in scena.environment: illuminerebbe anche isole, terreno e basi (tutti Lambert)
  const riflessi = ambienteRiflessi(renderer, { zenit: COL.zenit, cielo: COL.cielo, foschia: COL.foschia, mare: COL.oceano, sole: COL.sole, soleDir: SOLE });
  // qualità bassa: niente mappa delle ombre, solo una macchia scura sotto l'aereo dove cadrebbe l'ombra
  // Davide (24/11): «l'ombra dell'aereo si deve vedere anche sul mare». Il mare non riceve la mappa delle ombre (ha un
  // suo shader), quindi sopra l'acqua la macchia serve anche con le ombre accese
  const macchia = creaMacchia();
  scena.add(macchia);
  let latoOmbra = 0;
  let mustang = null;   // il P-51D quando è arrivato: chi fa la sua ombra lo decide aggiornaOmbra
  const piede = new THREE.Vector3(), puntoCaldo = new THREE.Vector3();
  const ALISEI = { x: -3.2, z: 2.2 };   // gli alisei da nord-est, m/s (x e z del mondo): senza vento di partita portano il fumo
  // (16/12) i depositi di carburante saltati: per 40 s fiamme e colonna di fumo nero (effetti.rogo)
  const depositiBrucia = [];
  function bruciaDepositi() {
    for (let i = depositiBrucia.length - 1; i >= 0; i--) {
      const e = depositiBrucia[i], et = (performance.now() - e.fuoco0) / 1000;
      if (et > 40) { depositiBrucia.splice(i, 1); continue; }
      if (Math.random() < 0.3) effetti.rogo(e.x + (Math.random() - 0.5) * e.r, e.y, e.z + (Math.random() - 0.5) * e.r, 1.4);
    }
  }
  function aggiornaOmbra(p, fermo) {
    // dove cade l'ombra dell'aereo: dal punto p lungo la luce fino al suolo (due passi bastano, il suolo è quasi piatto)
    let y = quotaSolida(partita.terreno, p.x, p.z);
    for (let k = 0; k < 2; k++) {
      const giu = Math.max(0, p.y - y) / Math.max(SOLE.y, 0.25);   // sole basso (alba, tramonto): l'ombra non vola via
      piede.set(p.x - SOLE.x * giu, 0, p.z - SOLE.z * giu);
      y = quotaSolida(partita.terreno, piede.x, piede.z);
    }
    piede.y = y;
    const quota = Math.max(0, p.y - y);
    const sulMare = y < 0.6;
    if (!q.ombre || sulMare) {
      // più si sale più è grande e chiara; sopra i 250 m sparisce
      macchia.visible = !fermo && quota < 250;
      if (macchia.visible) {
        // un po' sopra il suolo vero: la maglia delle isole in qualità bassa è rada e può stare più in alto
        macchia.position.set(piede.x, y + 0.9, piede.z);
        macchia.rotation.y = Math.atan2(-tmp.F.x, -tmp.F.z);   // allineata alla rotta
        macchia.scale.setScalar((sulMare ? 1.3 : 1) + quota / 120);
        macchia.material.opacity = (sulMare ? 0.55 : 0.42) * (1 - quota / 250) * (macchia.userData.forza ?? 1);   // col cielo coperto si sbiadisce
      }
      if (!q.ombre) { sole.position.copy(SOLE).multiplyScalar(400); return; }   // senza ombre conta solo la direzione, che il meteo muove
    } else macchia.visible = false;
    // il riquadro delle ombre: da 70 m di lato (aereo basso: l'ombra dell'aereo nitida) a 520 m (alto: edifici,
    // alberi e mezzi intorno); il centro un po' avanti, verso dove si guarda, per avere ombre sul terreno che arriva
    const lato = Math.round(Math.min(260, 35 + quota * 0.55) / 10) * 10;
    if (lato !== latoOmbra) {
      const c = sole.shadow.camera; c.left = -lato; c.right = lato; c.top = lato; c.bottom = -lato; c.updateProjectionMatrix();
      latoOmbra = lato;
    }
    const avanti = tmp.w.set(camera.matrixWorld.elements[8], 0, camera.matrixWorld.elements[10]);
    if (avanti.lengthSq() > 1e-6) avanti.normalize().multiplyScalar(-lato * 0.45);
    // il centro si sposta a passi grandi un texel: le ombre non tremolano mentre l'aereo avanza
    const texel = (lato * 2) / sole.shadow.mapSize.x;
    // (2/12) appena un punto della mappa supera i 10 cm l'ombra dell'aereo la fa la sua sagoma leggera (grafica/mustang.js):
    // 3.500 triangoli invece di 20.000 a ogni fotogramma, e a quella grana le due ombre sono uguali
    if (mustang) ombraLeggera(mustang, texel >= 0.1);
    const cx = Math.round((piede.x + avanti.x) / texel) * texel, cz = Math.round((piede.z + avanti.z) / texel) * texel;
    sole.target.position.set(cx, y, cz);
    sole.position.set(cx, y, cz).addScaledVector(SOLE, 1200);
  }

  const cieloSfera = creaCielo();
  scena.add(cieloSfera);
  aggiornaAtmosfera(cieloSfera.material);   // la foschia prende colore del cielo e sole dallo sfondo (poi a ogni fotogramma)
  const mare = creaMare(partita.terreno, q, comuni,
    { zenit: COL.zenit, cielo: COL.cielo, foschia: COL.foschia, oceano: COL.oceano, sabbia: '#bfb08c', sole: COL.sole }, SOLE, GLSL_NEBBIA);
  scena.add(mare);
  // tutto quello che dipende dal mondo (isole, piste, edifici, piante, basi) sta in un gruppo: con un altro scenario
  // (vedi sim/mondo.js) si butta e si rifà, insieme al fondale del mare
  let terra = null, isole = null, piante = null, sottobosco = null, edifici = null, basi = null, guerra = null, risacca = null, traffico = null, semeTerra = null, terrenoInUso = null;
  // (3/12) le cose piccole delle basi (tende, sacchetti, fusti, casse, antenne, bunker) sono InstancedMesh che coprono tutta
  // l'isola (e la base nemica): per three.js sono un solo blocco grande, così ogni fotogramma le disegnava tutte, anche
  // quelle alle spalle o a chilometri, e le rifaceva nella mappa delle ombre (misurato: il 16% dei triangoli del telefono
  // a Eastern Island). Le segue il ritaglio dei nemici (grafica/ritaglio.js): restano solo le copie dentro l'inquadratura
  // e dentro il riquadro dell'ombra. L'immagine non cambia. Il ritaglio nasce dopo i nemici: prima è null
  let ritaglioBasi = null;
  const copieDi = g => { const l = []; if (g) g.traverse(o => { if (o.isInstancedMesh) l.push(o); }); return l; };
  // (2/12) le foto delle piante lontane (grafica/sagome.js): ogni specie fotografata una volta sola qui all'avvio (pochi
  // millisecondi). (7/12) Tre immagini con tutte le specie: le sagome (64 direzioni), i cartoncini (4 fogli) e i cartelli.
  // Se la scheda video non ce la fa, le piante lontane restano le forme di prima
  let lontane = null;
  try {
    const f = formePiante();
    lontane = cuociLontane(renderer, ['cesp', 'albero', 'palma'].map(n => ({ n, geo: f[n] })), { px: q.sagoma || 64 });
  } catch (e) { console.warn('foto delle piante non cotte', e); lontane = null; }
  // (6/12) le piante vere di Davide (modelli Meshy, grafica/piante.js): finché non arrivano null, e restano quelle in codice
  let vere = null;
  // (6/12) hangar e torri di controllo veri (Meshy di Davide, tipo 'edificio' in grafica/flotta.js): arrivano mentre si
  // gioca; prendono il posto di quelli in codice nel mondo in uso e in quello già pronto (vedi vestiModello in terra.js)
  const edificiVeri = {};
  const vestiEdificio = (ed, nome, g) => {
    const l = g.userData.lod;
    ed.userData.vestiModello(nome, g, materialeModello(g, q.modelli, riflessi), l ? materialeModello(l, q.modelli, riflessi) : null, !!q.ombre);
  };
  // monta il gruppo di un mondo senza metterlo in scena: è la parte lenta (centinaia di millisecondi sul telefono)
  function montaTerra(p) { return senzaNave(() => montaTerra0(p)); }   // (17/12) niente alberi ed erba sul ponte della portaerei
  function montaTerra0(p) {
    const gruppo = new THREE.Group();
    const is = creaIsole(p.terreno, q), pi = creaPiante(p.terreno, q.piante, q, lontane, vere);
    const edifici = creaEdifici(p.terreno, edificiBasi(p.terreno, p));
    for (const [nome, g] of Object.entries(edificiVeri)) vestiEdificio(edifici, nome, g);
    // le basi da zona di guerra (strade, tende, sacchetti, antenne, persone…), vedi grafica/basi.js
    const basi = creaBasi(p.terreno, p, q, riflessi);
    const sotto = creaSottobosco(p.terreno, q, livello);   // (16/12) ciuffi e macchia bassa tra gli alberi
    // (16/12) la risacca sulle rive e i segni della guerra (crateri, incendi): vedi grafica/risacca.js e segni-guerra.js
    const risacca = creaRisacca(p.terreno), guerra = creaSegniGuerra(p.terreno, { rogo: (...a) => effetti.rogo(...a) });
    const traffico = creaTraffico(p.terreno, p, q);   // soldati e mezzi che si muovono (fuori da `basi`: il ritaglio non li tocca)
    gruppo.add(is, creaPiste(p.terreno), edifici, pi, sotto, basi, risacca, guerra, traffico);
    if (q.ombre) {
      for (const g of [edifici, basi]) g.traverse(o => { if (o.isMesh && !o.userData.senzaOmbra) o.castShadow = true; });
      ombrePiante(pi);
    }
    return { seme: p.terreno.seme, terreno: p.terreno, terra: gruppo, isole: is, piante: pi, sottobosco: sotto, edifici, basi, guerra, risacca, traffico, fondale: null };
  }
  // alberi, palme e rocce fanno ombra solo in alta (sono tanti); i cespugli mai, sono bassi
  function ombrePiante(pi) { if (q.ombre >= 2048) for (const m of pi.userData.ombre) m.castShadow = true; }
  function butta(g) {
    g.traverse(o => {
      if (o.isInstancedMesh) o.dispose();   // le copie (posizioni e tinte) sulla scheda video; geometria e materiale qui sotto
      // le copie dei modelli veri: geometria e texture servono ancora; il materiale solo se non è una copia fatta apposta
      if (o.userData.condiviso) { if (o.userData.materialeProprio) o.material.dispose(); return; }
      if (o.geometry) o.geometry.dispose();
      for (const m of [].concat(o.material || [])) { if (m.map) m.map.dispose(); m.dispose(); }
    });
  }
  // il prossimo scenario, già pronto mentre si è nel menu, in pausa o a fine volo (vedi prepara() più sotto):
  // quando si parte basta scambiarlo con quello in uso, senza il fermo di prima
  let pronta = null;
  function costruisciTerra(p) {
    let nuova = pronta && pronta.seme === p.terreno.seme ? pronta : null;
    if (!nuova && pronta) { butta(pronta.terra); if (pronta.fondale) pronta.fondale.texture.dispose(); }
    pronta = null;
    if (!nuova) nuova = montaTerra(p);
    if (terra) {
      if (ritaglioBasi) for (const im of copieDi(basi)) ritaglioBasi.lascia(im);
      scena.remove(terra);
      butta(terra);
      mare.userData.usa(nuova.fondale || mare.userData.prepara(p.terreno));
    }
    ({ terra, isole, piante, sottobosco, edifici, basi, guerra, risacca, traffico } = nuova);
    terrenoInUso = nuova.terreno;
    if (ritaglioBasi) for (const im of copieDi(basi)) ritaglioBasi.segui(im);
    scena.add(terra);
    semeTerra = nuova.seme;
  }
  costruisciTerra(partita);
  // (6/12) quando arrivano le piante vere: foto nuove (prese dalle forme vere, con la loro texture) e piante rifatte
  // nel mondo in uso e in quello già pronto. Il via le aspetta (piantePronte, vedi main.js): di solito succede nel menu
  function rifaiPiante(w) {
    if (!w || !w.piante) return;
    const nuove = senzaNave(() => creaPiante(w.terreno, q.piante, q, lontane, vere));
    if (q.ombre) ombrePiante(nuove);
    w.terra.remove(w.piante); butta(w.piante);
    w.terra.add(nuove);
    w.piante = nuove;
  }
  const piantePronte = caricaPiante().then(forme => {
    if (!forme) return false;
    try {
      const nuove = cuociLontane(renderer, SPECIE_VERE.map(n => ({ n, geo: forme[n].vicina, mappa: forme[n].mappa, medio: forme[n].colore, alfa: forme[n].alfa })), { px: q.sagoma || 64 });
      // le foto vecchie: le loro immagini sulla scheda video non servono più (i materiali li butta rifaiPiante)
      if (lontane) lontane.libera();
      lontane = nuove;
    } catch (e) { console.warn('foto delle piante vere non cotte', e); }
    vere = forme;
    const inUso = { terra, piante, terreno: terrenoInUso };
    rifaiPiante(inUso);
    piante = inUso.piante;
    rifaiPiante(pronta);
    compila();   // i programmi delle piante vere, ora e non al primo fotogramma in cui si vedono
    return true;
  }).catch(e => { console.warn('piante vere:', e); return false; });
  ogniModello((nome, g) => {
    if (!FLOTTA[nome] || FLOTTA[nome].tipo !== 'edificio') return;
    edificiVeri[nome] = g;
    for (const ed of [edifici, pronta && pronta.edifici]) if (ed) vestiEdificio(ed, nome, g);
  });
  // nuvole: i cumuli grandi lontani, e quelle piccole e basse in mezzo alla battaglia, da attraversare
  const ciuffi = [];
  const nuvole = [creaNuvole(q.nuvole, comuni, NUVOLE_GRANDI, ciuffi)];
  const ciuffiGrandi = ciuffi.length / 4;   // in ciuffi prima i cumuli grandi, poi le nuvole piccole, poi quelle in mezzo
  nuvole.push(creaNuvole(Math.round(q.nuvole / 3), comuni, NUVOLE_PICCOLE, ciuffi));
  const ciuffiPiccoli = ciuffi.length / 4;
  // (2/12) Davide: «se cambia clima prevedi anche qualche nuvola nel mezzo in modo che il giocatore ha più difficoltà
  // (nel livello più difficile)». Una terza famiglia alla quota dove si combatte: spenta col sereno e nel livello facile,
  // compare piano quando il tempo cambia (vedi presenzaMezzo in disegna)
  const mezzo = creaNuvole(Math.round(q.nuvole / 2), comuni, NUVOLE_MEZZO, ciuffi);
  mezzo.visible = false;
  nuvole.push(mezzo);
  let presenzaMezzo = 0;
  scena.add(...nuvole);
  // (6/12) i materiali delle nuvole che il meteo colora: quelli dei ciuffi, finché non arrivano le nuvole vere
  const nuvoleMat = nuvole.map(n => n.material);
  // ora del giorno e tempo che cambiano (grafica/meteo.js): muove sole, luci, colori, pioggia e fulmini
  const meteo = creaMeteo({ scena, sole, luceCielo, cieloMat: cieloSfera.material, mareMat: mare.material, nuvoleMat,
    foschia, comuni, soleDir: SOLE, macchia, q, vetro: document.getElementById('gocce'), lampo: document.getElementById('lampo') });
  const fari = creaFari(scena, q);   // di notte i fari della contraerea (grafica/fari.js)
  const nube = document.getElementById('nube');
  // (6/12, Davide: «stessa cosa per le nuvole») i cumuli veri, forme 3D dai modelli Meshy (grafica/nuvole.js): quando
  // arrivano prendono il posto dei ciuffi, che si buttano. Il via li aspetta come le piante (vedi main.js)
  let nuvoleVere = null;
  const nuvolePronte = caricaNuvole().then(forme => {
    if (!forme) return false;
    nuvoleVere = creaNuvoleVere(forme, { comuni, soleDir: SOLE, centro: AREA, q });
    nuvoleVere.risparmia(risparmio);
    scena.add(nuvoleVere.gruppo);
    { const om = nuvoleVere.ombreSulMare(); mare.userData.ombre(om); OMBRA.ombraNuv.value = om.texture; OMBRA.riqOmbra.value.set(om.x, om.z, om.lato); }   // (16/12) la stessa mappa per il suolo (ombra-nuvole.js)
    for (const n of nuvole) {
      scena.remove(n);
      n.geometry.dispose(); n.material.uniforms.mappa.value.dispose(); n.material.dispose();
    }
    nuvoleMat.length = 0; nuvoleMat.push(nuvoleVere.materiale);
    nuvoleVere.aggiorna(camera, presenzaMezzo);
    compila();   // i programmi delle nuvole vere, ora e non al primo fotogramma in cui si vedono
    return true;
  }).catch(e => { console.warn('nuvole vere:', e); return false; });
  // isole vere e vulcano (dai modelli CC BY, vedi CREDITS.md, cotti in mappe regolari: grafica/rilievi.js)
  const rilievi = creaRilievi(scena, q, t => renderer.initTexture(t));   // (7/12) texture alla scheda subito, non a metà volo
  const vulcano = RILIEVI.find(r => r.nome === 'vulcano');
  const bocca = vulcano ? cima(vulcano) : null;
  let fumataTra = 0;
  // camera nella scena: le serve per portarsi dietro le righe del vento
  scena.add(camera);
  const vento = creaVento(camera);

  const aereo = creaAereo();
  scena.add(aereo.gruppo);
  if (q.ombre) aereo.gruppo.traverse(o => { if (o.isMesh) o.castShadow = true; });
  // l'aereo scelto nell'hangar (carriera.js, aereoScelto): il P-51D di Davide (grafica/mustang.js) o uno dei caccia di
  // grafica/caccia.js (F4U, P-38, P-47). Arriva dopo qualche istante: fino ad allora non si vede niente (il via aspetta
  // anche lui, vedi aereoPronto). Se un caccia non si carica si vola col P-51D; se non si carica nemmeno quello resta il
  // Wildcat fatto in codice, perché il gioco non si blocchi
  const vernici = [];   // i materiali che riflettono il cielo: col brutto tempo riflettono meno (CIELO_MODELLI)
  // (16/12, carriera) la livrea: una tinta che moltiplica i colori delle parti dipinte (con la loro texture) del proprio aereo.
  // Si fanno copie dei materiali, una volta per livrea e per parte; lo standard rimette gli originali. Cambia solo l'aspetto
  let livreaId = (() => { try { return leggiHangar().livrea; } catch { return 'std'; } })(), aereoOra = null;
  function vestiLivrea(m) {
    const id = livreaVista(livreaId, cinemaF);   // (18/12) nelle riprese (trailer, filmati) sempre 'std': i colori d'epoca del Corsair di Meshy
    const tinta = LIVREA[id] && LIVREA[id].tinta;
    m.traverse(o => {
      if (!o.isMesh) return;
      const base = o.userData.matBase || (o.userData.matBase = o.material);
      const copie = o.userData.matLivree || (o.userData.matLivree = new Map());
      const vesti = mt => {
        if (!tinta || !mt || !mt.map || mt.transparent || !mt.color) return mt;
        const k = `${id}`;
        let cp = copie.get(mt)?.[k];
        if (!cp) {
          cp = mt.clone(); cp.color.multiply(new THREE.Color(tinta)); cp.userData.livrea = true;
          if (!copie.has(mt)) copie.set(mt, {});
          copie.get(mt)[k] = cp;
          if (cp.isMeshStandardMaterial) vernici.push(cp);
        }
        return cp;
      };
      o.material = Array.isArray(base) ? base.map(vesti) : vesti(base);
    });
  }
  // (16/12, carriera) la bacheca delle medaglie nell'hangar: sta al posto dell'aereo (che si nasconde) e guarda la camera.
  // dati = [{ metallo, nastro, croce, cuore, stella, preso }] o null per toglierla
  let bacheca = null;
  function mostraBacheca(dati) {
    if (bacheca) { scena.remove(bacheca); bacheca.traverse(o => { o.geometry?.dispose(); for (const m of [].concat(o.material || [])) { m.map?.dispose(); m.dispose(); } }); bacheca = null; }
    if (dati) { bacheca = creaBacheca(dati, riflessi); (hangar.on ? hangar.h.scena : scena).add(bacheca); }
  }
  function impostaLivrea(id) {
    livreaId = LIVREA[id] ? id : 'std';
    if (aereoOra) vestiLivrea(aereoOra);
  }
  function montaAereo(m) {
    m.traverse(o => {
      if (!o.isMesh) return;
      if (q.ombre) o.castShadow = true;
      // solo i materiali fisici: su Lambert e Basic (i pezzi semplici) la mappa farebbe da tinta azzurra
      if (o.material.isMeshStandardMaterial && o.material.envMap !== riflessi) { o.material.envMap = riflessi; o.material.needsUpdate = true; }
      if (o.material.isMeshStandardMaterial && !vernici.includes(o.material)) vernici.push(o.material);
    });
    nitide(m);
    aereoOra = m; vestiLivrea(m);
    mustang = q.ombre ? m : null;
    aperturaAereo = m.userData.apertura || CHASE_APERTURA;
    // (18/12) quanto è lungo (l'hangar mette la pedana e l'ombra, e tiene l'aereo intero nell'inquadratura)
    { const sc = new THREE.Box3().setFromObject(m).getSize(hangar.v); hangar.lung = Math.max(4, sc.z); }
    if (hangar.on) for (const mt of vernici) if (mt.envMap === riflessi) mt.envMap = hangar.h.ambiente;   // dentro l'hangar si riflette l'hangar
    // (18/12) la sagoma grossolana del corpo (nel riferimento dell'aereo: muso −z): la camera da dietro la tiene intera nello
    // schermo (inquadratura.js). I pezzi tolti dal modello (eliche, carico) non contano: sono dentro o appena fuori dall'ala
    const corpoSagoma = m.getObjectByName('Corpo');
    profiloAereoOra = corpoSagoma && corpoSagoma.geometry ? profiloAereo(corpoSagoma.geometry.attributes.position.array) : null;
    aereo.usaModello(m);
    marcaStencil(m);
    // le bocche delle armi (i lampi e la partenza dei colpi): le canne vere del modello, due per ala
    // (5/12, misurate sul file: grafica/mustang.js, BOCCHE; 6/12 gli altri caccia: grafica/caccia.js). Prima (4/12 sera)
    // stavano a 3,9 m, verso la punta dell'ala
    bocche.forEach((b, i) => { const c = m.userData.bocche[i & 1]; b.position.set((i < 2 ? -1 : 1) * c.x, c.y, c.z); });
  }
  // cambiaAereo(id): mette nella scena l'aereo id. Vince sempre l'ultima richiesta: se nel frattempo se n'è chiesto un
  // altro (due tocchi veloci nell'hangar), il modello che arriva tardi non si monta
  // (18/12) l'hangar come scena 3D vera (grafica/hangar3d.js, vedi disegnaHangar): `on` finché è aperto; `fase` il cambio d'aereo
  // (0 fermo, 1 l'aereo di prima esce di lato, 2 aspetta il nuovo, 3 il nuovo entra), `off` quanto è spostato di lato (m), `dopo` il montaggio del nuovo
  const hangar = { on: false, h: null, fuori: 20, fase: 0, t: 0, verso: 1, off: 0, off0: 0, dopo: null, lung: 10, pos: new THREE.Vector3(), qq: new THREE.Quaternion(), v: new THREE.Vector3(), r: new THREE.Vector3(), dx: 0, dz: 1,
    sH: { carrello: true, subito: true, rulla: true, hR: 0, vel: 0, rol: 0, wR: 0, wP: 0, wY: 0, q: null, terreno: null, gas: 0, passo: 0, pos: [0, 0, 0] } };
  let richiesta = 0, voluto = null, attuale = null, inAttesa = false, inCorso = Promise.resolve();
  function cambiaAereo(id, verso = 1) {
    id = SCHEDA[id] ? id : PRIMO;
    if (id === voluto && (attuale === id || inAttesa)) return inCorso;
    if (hangar.on && attuale) hangarEsce(verso);   // l'aereo di prima esce di lato, quello nuovo entra (disegnaHangar)
    voluto = id; inAttesa = true;
    const mio = ++richiesta;
    // chi monta il modello lo dice la scheda (src/aerei/<id>.js, modello.costruttore): 'mustang' o 'caccia'
    const prova = quale => (SCHEDA[quale].modello.costruttore === 'mustang' ? caricaMustang() : caricaCaccia(quale)).then(m => {
      if (mio !== richiesta) return;
      hangarMonta(() => {
        attuale = quale;
        montaAereo(m);
        ordigni.montaCarico(SCHEDA[quale].carico);   // (16/12) bombe e razzi appesi sotto le ali, poi spariscono allo sgancio
      });
    });
    inCorso = prova(id)
      .catch(e => {
        if (mio !== richiesta || id === PRIMO) throw e;
        console.warn(`${id} 3D non caricato, si vola col P-51D:`, e);
        return prova(PRIMO);
      })
      .catch(e => { if (mio === richiesta) { console.warn('P-51D 3D non caricato, resta il Wildcat fatto in codice:', e); aereo.mostraProvvisorio(); } })
      .finally(() => { if (mio === richiesta) inAttesa = false; });
    return inCorso;
  }
  const aereoPronto = cambiaAereo(aereoIniziale);

  // texture: mipmap (da lontano la media, non un punto a caso che sfarfalla) e filtro anisotropico, il massimo che la
  // scheda permette fino al valore della qualità scelta
  const aniso = Math.min(renderer.capabilities.getMaxAnisotropy(), q.anisotropia);
  function nitide(radice) {
    radice.traverse(o => {
      for (const m of [].concat(o.material || [])) {
        const texture = ['map', 'normalMap', 'roughnessMap', 'metalnessMap', 'aoMap'].map(k => m[k]);
        if (m.uniforms) for (const u of Object.values(m.uniforms)) texture.push(u.value);   // il mare e gli shader fatti a mano
        for (const t of texture) if (t && t.isTexture && t.generateMipmaps && t.anisotropy !== aniso) { t.anisotropy = aniso; t.needsUpdate = true; }
      }
    });
  }
  nitide(scena);

  // traccianti: un fuso sottile steso lungo la traiettoria, largo pochi pixel dello schermo (vedi ARMI e
  // grafica/traccianti.js, gli stessi dei nemici). Un solo disegno per tutti.
  const MAXT = 64 * 3;
  const colpi = new THREE.InstancedMesh(geometriaScia(), materialeScia(lume), MAXT);
  colpi.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(MAXT * 3).fill(1), 3);
  colpi.count = 0; colpi.frustumCulled = false; colpi.renderOrder = 4;
  const colArma = new THREE.Color();
  scena.add(colpi);
  // le quattro bocche delle armi in questo fotogramma, nel mondo (dove si accende il lampo): da lì parte la scia dei colpi
  // appena sparati. Ordine: ala sinistra interna, sinistra esterna, destra interna, destra esterna (indice = lato × 2 + canna)
  const boccaMondo = [0, 1, 2, 3].map(() => new THREE.Vector3());
  // la prossima canna di ogni ala: i colpi di un'ala escono a turno dalla canna interna e da quella esterna
  const cannaDopo = [0, 0];
  // per ogni colpo del giocatore, la prima volta che si vede: da che ala è uscito (per la convergenza) e quanto esce
  // storto. La simulazione tiene gli stessi oggetti finché il colpo vive (sim/volo.js, muoviColpi): una WeakMap li
  // segue senza toccarli, e quando il colpo finisce sparisce da sola
  const tracce = new WeakMap();
  // lampo alla bocca delle armi: un bagliore tondo e una fiammata allungata davanti alle ali, accesi per un attimo.
  // Additivo: la luce si somma a quella della scena (LAMPO × lume, col tetto dei traccianti, vedi accendiLume).
  // (5/12) giallo chiaro come i colpi: prima era #ffcf70 su un bagliore che sfumava in arancio
  const LAMPO = new THREE.Color('#ffe7a0');
  const lampoMat = new THREE.MeshBasicMaterial({ map: textureLampo(), color: LAMPO.clone().multiplyScalar(lumeScia(lume)), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide, fog: false, toneMapped: false });
  // (15/12, giro 3: «lampi alle canne in tre varianti») la fiammata vista di lato non è più un bagliore tondo allungato:
  // tre forme in una texture sola (textureFiammate: cono lungo, fiore a tre lingue corto, lingua doppia), con il nucleo
  // bianco alla bocca, il corpo giallo e le punte arancio chiaro. A ogni lampo ogni canna ne prende una a caso. Il
  // bagliore visto davanti resta tondo (niente stelline)
  const fiammaMat = lampoMat.clone(); fiammaMat.map = textureFiammate();
  // (5/12) quattro, una per canna: il lampo si accende sulla canna da cui esce il colpo. Le geometrie sono le stesse per tutte.
  // Finché il P-51D non arriva (o se non si carica: il Wildcat di ripiego) stanno nelle ali a BOCCHE_RIPIEGO
  const lampoRaggi = [0, 1, 2].map(v => {
    const g = new THREE.PlaneGeometry(1.6, 3.2), uv = g.attributes.uv;
    for (let k = 0; k < uv.count; k++) uv.setX(k, (v + uv.getX(k)) / 3);   // la colonna v della texture
    return g.rotateX(-Math.PI / 2).translate(0, 0, -1.2);
  });
  const lampoFronte = new THREE.PlaneGeometry(1.7, 1.7);
  const bocche = [0, 1, 2, 3].map(i => {
    const g = new THREE.Group();
    for (const r of [0, Math.PI / 2]) { const m = new THREE.Mesh(lampoRaggi[0], fiammaMat); m.rotation.z = r; g.add(m); }
    g.add(new THREE.Mesh(lampoFronte, lampoMat));
    g.position.set((i < 2 ? -1 : 1) * BOCCHE_RIPIEGO[i & 1], -0.25, -2.7); g.visible = false; g.renderOrder = 5;
    aereo.gruppo.add(g);
    return g;
  });
  // lampoCanna: la canna del colpo appena uscito (il suo lampo è sempre acceso finché dura lo sparo)
  let lampoFino = 0, lampoCanna = 0, lampoFisso = false;   // lampoFisso: solo per le prove (foto a lampo sempre acceso)
  marcaStencil(aereo.gruppo);   // il provvisorio; il modello vero si marca quando arriva
  // scossa della camera: «trauma» che sale con i colpi e cala da solo; lo spostamento è trauma² (piccoli colpi
  // appena accennati, quelli grossi si sentono) con un rumore morbido, non a scatti
  let trauma = 0;
  const scossa = new THREE.Vector3();
  // (5/12, Davide: «l'aereo utente vibra con la contraerea ma deve vibrare solo la telecamera (morbidamente). Rimuovi l'aereo
  // che vibra») Via il sobbalzo del modello (dal 2/12 uno scoppio vicino o un colpo preso gli davano un colpo di rollio fino a
  // 7° con un tremito a 47 al secondo sopra): l'aereo non si muove più di un pixel per gli scoppi, in nessuna visuale. Trema
  // solo la camera: da dietro ondeggia attorno all'aereo (vibraAereo, qui sotto), dalle viste attaccate la scossa (scuoti)
  // la vibrazione dell'aereo (4/12, Davide: «l'aereo deve rimanere sempre fermo, fisso, però si deve vedere la camera che si
  // muove: quel movimento che simula la vibrazione deve essere minimo, non deve scocciare il giocatore»). Visto da dietro
  // l'aereo non si sposta di un pixel: a tremare è la camera, che gira tutta insieme attorno all'aereo (come fosse
  // attaccata a lui con un'asta), così lui resta nello stesso punto dello schermo e a muoversi è il mondo dietro, di
  // pochi pixel. Le misure sono frazioni dell'altezza dello schermo (si vedono uguali su telefono e su PC).
  // (5/12, Davide: «anche quando l'aereo vola normalmente è presente un costante tremolio della telecamera: rendi la
  // telecamera ferma, deve vibrare giusto un po', senza essere troppo brusca, solo quando c'è la contraerea oppure quando
  // l'aereo viene colpito») Via il ronzio del motore (sempre acceso, cresceva con la manetta) e quello degli spari: erano
  // onde a 19-48 al secondo, che a 30-60 fotogrammi diventano uno sfarfallio a scatti. Resta solo lo scoppio qui sotto.
  // (4/12 sera) gli scoppi della contraerea scuotono lo SCHERMO (Davide: «quando ci sono le esplosioni della contraerea devi
  // fare vibrare lo schermo, non l'aereo e basta»). Visto da dietro è la stessa rotazione della camera attorno all'aereo
  // (l'aereo resta fermo al suo posto, trema tutto il resto), ma più ampia e più lenta del ronzio del motore: un colpo sordo
  // che si smorza. `scoppio` va da 0 a 1: sale a ogni scoppio vicino (scossaScoppio, da main.js) e cala da solo in 1/cala
  // secondi. L'ampiezza è SCOPPIO.schermo × scoppio^1,5 dell'altezza dello schermo (all'inizio il 4%: una quindicina di pixel su un
  // telefono in orizzontale), con più rollio del ronzio (lo schermo che "balla" si sente di più). Dalle altre viste (cabina,
  // ala…) resta la scossa di prima (scuoti)
  // (4/12 notte, Davide: «la vibrazione della schermata, anche quando è in modalità piena, deve essere leggera, giusto per far
  // capire che stanno esplodendo i colpi vicino… prima l'avevi fatta bene, devi solo riprendere quel livello lì») Il 4% era
  // troppo: ora al massimo lo 0,6% dell'altezza dello schermo (un paio di pixel sul telefono, pochi di più sul PC), quanto si
  // muoveva lo schermo con la scossa di prima (la camera spostata di 0,1 m e girata di 0,3° al più)
  // (5/12) e non brusco: lo scoppio non salta più di colpo al massimo ma ci arriva in qualche centesimo di secondo
  // (attacco: 1/attacco s, `mira` è il valore che sale coi colpi e cala da solo, `scoppio` lo insegue), e le onde sono
  // più lente (3-10 al secondo invece di 8-21): un ondeggiare che si smorza in mezzo secondo, non un tremito
  // (5/12, Davide: «deve vibrare solo la telecamera (morbidamente)») Niente più rollio: girando attorno all'asse della vista
  // la camera faceva ruotare sullo schermo anche l'aereo, che pareva dondolare. Restano beccheggio e imbardata attorno
  // all'aereo: lui sta fermo, immagine compresa, e a ondeggiare è il mondo dietro. Ancora più morbido: onde da 1,6 a 4,4 al
  // secondo (l'accelerazione sullo schermo, quella che si sente come scatto, cala di circa 4 volte), salita in un ottavo di
  // secondo (attacco 8) e coda più lunga (cala 1,2: uno scoppio pieno si spegne in poco meno di un secondo)
  const SCOPPIO = { schermo: 0.006, cala: 1.2, attacco: 8, imbardata: 0.85 };
  let vibK = 1, scoppio = 0, scoppioMira = 0;
  const qVib = new THREE.Quaternion(), qVibCam = new THREE.Quaternion(), eVib = new THREE.Euler(), pVib = new THREE.Vector3();
  const menoMoto = typeof matchMedia === 'function' ? matchMedia('(prefers-reduced-motion: reduce)') : { matches: false };
  // gira camera.position e camera.quaternion di un angolo piccolo attorno al punto p (l'aereo): il punto resta dov'è
  // nell'inquadratura. Gli assi sono quelli della camera (x beccheggio, y imbardata, z rollio)
  function vibraAereo(p, dt, tempo) {
    scoppioMira = Math.max(0, scoppioMira - dt * SCOPPIO.cala);
    scoppio += (scoppioMira - scoppio) * (1 - Math.exp(-dt * SCOPPIO.attacco));
    if (scoppio < 1e-4) scoppio = 0;
    const k = menoMoto.matches ? 0 : vibK;
    if (!(k > 0)) return;
    // quanto è larga l'inquadratura: una frazione dell'altezza dello schermo diventa un angolo (piccolo) in radianti
    const perAltezza = 2 * Math.tan(camera.fov * Math.PI / 360);
    const S = k * SCOPPIO.schermo * scoppio * Math.sqrt(scoppio) * perAltezza;
    if (S < 1e-7) return;
    const f = tempo * 6.2831853;
    // lo scoppio: tre onde lente per asse, a frequenze che non si ripetono mai uguali: un colpo che fa ondeggiare
    const cx = Math.sin(f * 1.7 + 0.7) * 0.55 + Math.sin(f * 2.9 + 1.9) * 0.3 + Math.sin(f * 4.3) * 0.15;
    const cy = Math.sin(f * 1.6 + 2.3) * 0.55 + Math.sin(f * 2.7 + 0.2) * 0.3 + Math.sin(f * 4.4 + 1.1) * 0.15;
    qVib.setFromEuler(eVib.set(S * cx, S * SCOPPIO.imbardata * cy, 0));
    qVibCam.copy(camera.quaternion);
    // pos' = p + Q (qVib (Q⁻¹ (pos − p))),  Q' = Q qVib: il punto p ha le stesse coordinate nella camera di prima
    pVib.copy(camera.position).sub(p).applyQuaternion(qVibCam.invert()).applyQuaternion(qVib).applyQuaternion(camera.quaternion).add(p);
    camera.position.copy(pVib);
    camera.quaternion.multiply(qVib);
  }

  // la camera agli effetti: misurano la distanza per alleggerire gli scoppi lontani
  const effetti = creaEffetti(scena, q, SOLE, lume, camera);
  const ordigni = creaOrdigni(scena, effetti, camera, aereo.gruppo);   // (16/12) bombe, grappoli e razzi del giocatore (grafica/ordigni.js)
  // (16/12) la condensa dalle ali anche per l'aereo del giocatore (come per gli Zero, vedi nemici3d.js condensaAli): i g
  // di virata si stimano ogni 0,1 s da quanto gira la rotta e da quanto va veloce; semiala in metri per aereo
  const SEMIALA = { a6m: 6.0, p51: 5.6, p47: 6.2, p38: 7.9, f4u: 6.2, jfight: 5.5, sbd: 5.6, tbf: 8.2, f6f: 6.5, b25: 10.3, g3m: 12.5, c47: 14.6, p47d: 6.2, a6m46: 6.0, rustwing: 5.35 };   // (18/12) semiapertura dei tre nuovi (apertura 12,42 · 12,0 · 10,7 m)
  const cond = { t: 0, fx: 0, fy: 0, fz: -1, x: 0, y: 0, z: 0, g: 0, kl: {}, kr: {}, viva: false, f: new THREE.Vector3(), tip: new THREE.Vector3() };
  // (16/12) vicino al tetto (da 1900 m: più in basso, vista da dietro, la scia era un cuneo bianco davanti agli occhi) anche l'aereo
  // del giocatore lascia le scie di condensa lunghe, dalle estremità delle ali
  const alta = { kl: {}, kr: {}, viva: false };
  function condensaAltaGiocatore(fermo) {
    const gp = aereo.gruppo, forza = fermo || vetrinaStato.attiva || cine.attiva ? 0 : Math.min(1, Math.max(0, (gp.position.y - 1900) / 150));
    if (forza < 0.03) { if (alta.viva) { alta.kl = {}; alta.kr = {}; alta.viva = false; } return; }
    alta.viva = true;
    const b = SEMIALA[attuale] || 6;
    for (const [k, lato] of [[alta.kl, -1], [alta.kr, 1]]) {
      cond.tip.set(lato * b, 0, 0.3).applyQuaternion(gp.quaternion).add(gp.position);
      effetti.condensaAlta(cond.tip.x, cond.tip.y, cond.tip.z, k, forza);
    }
  }
  function condensaGiocatore(tempo, fermo) {
    condensaAltaGiocatore(fermo);
    const gp = aereo.gruppo, c = cond;
    if (fermo || vetrinaStato.attiva || cine.attiva) { c.g = 0; c.t = tempo; return; }
    c.f.set(0, 0, -1).applyQuaternion(gp.quaternion);
    const dt2 = tempo - c.t;
    if (dt2 >= 0.1 || dt2 < 0) {
      const dist = Math.hypot(gp.position.x - c.x, gp.position.y - c.y, gp.position.z - c.z);
      if (dt2 > 0 && dist < 150) {
        const ang = Math.acos(Math.max(-1, Math.min(1, c.f.x * c.fx + c.f.y * c.fy + c.f.z * c.fz)));
        c.g += ((dist / dt2) * (ang / dt2) / 9.81 - c.g) * 0.4;
      } else c.g = 0;
      c.t = tempo; c.fx = c.f.x; c.fy = c.f.y; c.fz = c.f.z; c.x = gp.position.x; c.y = gp.position.y; c.z = gp.position.z;
    }
    const forza = Math.min(1, Math.max(0, (c.g - 5) / 3));   // (17/12) da 5 g: a 3 g il filo bianco compariva in ogni virata
    if (forza < 0.03) { if (c.viva) { c.kl = {}; c.kr = {}; c.viva = false; } return; }
    c.viva = true;
    const b = SEMIALA[attuale] || 6;
    for (const [k, lato] of [[c.kl, -1], [c.kr, 1]]) {
      c.tip.set(lato * b, 0, 0.3).applyQuaternion(gp.quaternion).add(gp.position);
      effetti.condensa(c.tip.x, c.tip.y, c.tip.z, k, forza);
    }
  }
  // (16/12) i fori sulla lamiera del proprio aereo e l'olio sul parabrezza (grafica/danni-aereo.js)
  const foriMiei = creaForiAereo(aereo.gruppo);
  const olioTela = document.getElementById('olio'), olio = olioTela ? creaOlio(olioTela) : null;
  const rullaggio = creaRullaggio(effetti, scena);   // (16/12, regole 32) l'aereo a terra: assetto, fumo e segni delle gomme
  const lso = creaLso(scena, partita.terreno);       // (16/12, regole 36) i cavi, la palla e il segnalatore del ponte della portaerei
  const nemici = creaNemici3d(scena, partita, effetti, q, lume, riflessi, (gruppo, texture = true) => {
    if (texture) gruppo.traverse(o => { for (const m of [].concat(o.material || [])) for (const t of [m.map, m.normalMap]) if (t) renderer.initTexture(t); });
    return compila();
  });
  // (10/12) i rottami con la fisica di Jolt: pezzi di aerei, relitti, macerie (solo grafica, grafica/rottami.js)
  const rottami = creaRottami(scena, q, effetti, { terreno: () => partita.terreno, relitto: a => nemici.relitto(a) });
  let rottamiAccesi = false;   // vero solo nei fotogrammi del volo (vedi disegna)
  ritaglioBasi = nemici.ritaglio;
  for (const im of copieDi(basi)) ritaglioBasi.segui(im);
  // (6/12) col sole: i riflessi nell'obiettivo (grafica/lente.js) leggono la direzione e il colore del sole del cielo;
  // copertura la mette main.js (coperturaSole): la cabina 2D della HUD, che l'immagine della scena non vede
  const soleLente = { dir: SOLE, col: cieloSfera.material.uniforms.soleCol.value, copertura: null };
  const schermo = creaSchermo(renderer, scena, camera, livello, new URLSearchParams(location.search).get('aa'), soleLente);
  // (12/12, W4a) Effekseer vero: lampi, palle di fuoco e scintille vicine (grafica/fx/). Solo con la post-produzione
  // accesa; il motore lo scarica caricaFx() (main.js, mentre si carica il gioco). Fino ad allora tutto fiamme.js
  const fx = creaFx(renderer, scena, camera, livello, () => !!schermo && schermo.acceso());
  effetti.fx = fx;
  // quando arrivano i modelli veri (dopo che nemici3d e basi li hanno messi in scena, vedi caricaFlotta) i loro
  // programmi si compilano subito, tutti insieme e in parallelo se la scheda lo permette: se no si compilerebbero uno
  // alla volta la prima volta che una nave o un aereo entra in vista, a metà volo (uno scatto ciascuno)
  caricaFlotta().then(() => compila());
  // quanto brillano fuoco, traccianti e lampo alla bocca: `lume` con la post-produzione, 1 senza (risparmio 3)
  function accendiLume(l) {
    effetti.lume(l);
    luceScia(l);
    lampoMat.color.copy(LAMPO).multiplyScalar(lumeScia(l));
    fiammaMat.color.copy(lampoMat.color);
  }
  // quello che serve a chi disegna di sapere della camera e dell'aereo, rifatto a ogni fotogramma (un oggetto solo):
  // camera, pos (= camera.position), perPixel (metri per pixel a un metro dalla camera: una cosa larga d × perPixel × N
  // a distanza d è larga N pixel), p e F (posizione e muso dell'aereo, interpolati), mirino (false nelle visuali senza
  // mirino, il passaggio: lì niente angoli né anticipo sui bersagli, vedi grafica/segni.js), aiuto (il livello di aiuto alla
  // mira scelto: 'facile' | 'medio' | 'difficile')
  const vista = { camera, pos: camera.position, perPixel: 0, p: new THREE.Vector3(), F: new THREE.Vector3(0, 0, -1), mirino: true, nome: 'dietro', aiuto: 'medio', sole };

  // camera: una delle VISTE (in cima al file). Le gocce sul vetro della post-produzione le muove meteo.js
  meteo.collegaVetro(schermo && schermo.gocce);
  let visuale = 'dietro', vv = VISTA.dietro;
  let sguardo = false;   // si sta guardando dietro (guardaDietro): vv è VISTA.indietro, visuale resta quella scelta
  // (10/12) prec / suPrec: dove erano il punto voluto e il «sopra» al fotogramma prima (insegui.js); fot: l'ultimo
  // fotogramma in cui li ha aggiornati la camera dietro (se ci si arriva da un'altra visuale si riparte da fermi)
  const cam = { pos: new THREE.Vector3(), su: new THREE.Vector3(0, 1, 0), pronta: false, prec: new THREE.Vector3(), suPrec: new THREE.Vector3(0, 1, 0), fot: -2, scia: new THREE.Vector3() };
  let fotogramma = 0;
  // il passaggio: il punto del mondo dove aspetta la camera, e il campo visivo che si stringe quando l'aereo è lontano
  const mitr = { posto: 0, fot: -9, d: new THREE.Vector3(0, 0, 1) };   // (126) la mira lisciata del posto di mitragliere
  const passa = { punto: new THREE.Vector3(), pronto: false, fov: 40 };
  const tmp = { F: new THREE.Vector3(), U: new THREE.Vector3(), q: new THREE.Quaternion(), q0: new THREE.Quaternion(), p: new THREE.Vector3(), m: new THREE.Matrix4(), v: new THREE.Vector3(), w: new THREE.Vector3(), mira: new THREE.Vector3(), U2: new THREE.Vector3(), qv: new THREE.Quaternion(), qvP: new THREE.Quaternion() };
  // per le prove con ?debug: gli attacchi della camera e il meteo (si mandano avanti le gocce sul vetro)
  if (location.search.includes('debug')) { window.__attacchi = aereo.attacchi; window.__meteo = meteo; window.__scena = { ombra: OMBRA, fissaLampo: on => { lampoFisso = !!on; }, nave: () => ({ x: PORTAEREI.x, z: PORTAEREI.z, psi: PORTAEREI.psi, q: PORTAEREI.quota }), lampi: l => lampi(l), fori: foriMiei.mesh, sottobosco: () => sottobosco, scena, camera, renderer, rilievi, nemici, aereo: aereo.gruppo, colpi, scoppio: (f, t) => scossaScoppio(f, t, 0, 0), effetti, schermo: () => schermo, nuvole: () => nuvoleVere, cambiaAereo: id => cambiaAereo(id),
    // (10/12) per le foto dei rottami: la cinepresa ferma, i rottami, gli edifici (x, y, z, r, h)
    cinepresa: c => cinepresa(c), inCinepresa: () => cine.attiva, traffico: () => traffico, rottami, edifici: () => edifici && edifici.userData.edifici, fx,
    // (15/12) per le foto degli alberi (strumenti/foto-alberi.mjs): il gruppo delle piante in uso
    piante: () => piante }; }

  // il campo visivo della visuale: col telefono dritto almeno 76°, se no si vede troppo poco ai lati.
  // Dogfight (2/12, Davide: «io vedo l'aereo mio un po' più grande, l'aereo avversario un po' più vicino»): da dietro
  // la camera sta più vicina all'aereo (CHASE_ARENA) e il campo si stringe un poco, così tutto si vede più grande.
  // Davide (2/12 sera): «la telecamera è troppo alta rispetto all'asse mediano del timone, abbassala un po'»: da 3,9 m
  // (4,6 nel volo libero) sopra l'asse dell'aereo a 2,5 (3): l'aereo si vede più da dietro che da sopra, la fusoliera
  // punta dritta al collimatore e l'anello resta appena sopra il disco dell'elica (poi ancora più in basso, vedi sotto).
  // Davide (3/12): «l'aereo nella posizione di default della telecamera risulta troppo in basso, deve stare più al
  // centro dell'inquadratura» (e «te lo avevo già detto»). Prima la camera guardava un punto 30 m davanti al muso, quasi
  // in orizzontale: con la camera bassa il muso stava 3° sotto il centro dello schermo e la massa di ali e coda ancora
  // più giù (il centro dell'aereo a circa 0,60 dell'altezza, misurato a 82 m/s).
  // Così la camera guarda più in basso, verso l'aereo: l'asse ottico sta sotto la direzione camera → aereo, e l'origine del
  // modello (sull'asse dell'elica) sta sopra il centro dello schermo. `altezza` è dove la si vuole, in frazione
  // dell'altezza dello schermo dall'alto (0,5 = al centro): l'angolo lo ricava disegna() dal campo visivo di quel momento,
  // così il telefono dritto (campo 76°) e quello per traverso (56°) hanno l'aereo alla stessa altezza.
  // `mira`: il punto guardato sta tanti metri davanti al muso, poi abbassato quanto serve (vedi disegna).
  // Davide (3/12, due volte): «il p51 risulta ancora sotto, deve essere un po' più centrale alla telecamera, vedo troppa
  // ala dall'alto». Misurato a 82 m/s (la camera sta circa 24 m dietro, vedi SEGUE), con 2,5 m di altezza la si vedeva
  // 6° da sopra: le ali si mostravano per intero, e l'aereo stava a 0,48 dell'altezza (0,44 l'origine; dritto 0,49 e 0,46).
  // Ora la camera sta più in basso, a 1,2 m (2,9° da sopra: le ali si vedono di taglio, l'elica sta dentro l'anello del
  // collimatore) e l'origine sta a 0,39 dell'altezza: il centro dell'aereo a 0,42, cioè al centro dello spazio libero tra
  // la barra in alto e gli strumenti in basso.
  // Davide (4/12 notte): «se ti rendi conto che siamo scesi troppo bassi con la telecamera, alzala leggermente in modo che
  // almeno si devono vedere i proiettili». A 1,2 m il collimatore stava sul disco dell'elica: i colpi andavano a finire
  // proprio dietro il muso e l'elica e non si vedevano.
  // Davide (4/12 notte, di nuovo): «lo sparo finisce all'altezza dell'elica, quindi l'utente vede l'elica ma non vede lo sparo
  // dove sta andando: lo sparo deve finire più in alto dell'elica». Il punto dove la raffica va a finire (la linea di volo,
  // lontano) sta sopra il centro dell'elica di un angolo che dipende solo da quanto la camera è alta rispetto a quanto è
  // dietro (su / distanza); l'elica è larga 1,7 m di raggio. A 2,2 m quel punto stava appena sopra la punta delle pale; a 3 m
  // (7° da sopra) sta sopra l'elica di quasi un altro raggio. L'aereo resta alla stessa altezza dello schermo (altezza 0,39)
  // Davide (5/12): «prevedi l'aereo più vicino alla vista utente, mi sembra troppo lontano». La camera stava circa 24 m dietro
  // (12 voluti più i quasi 12 della molla, vel / SEGUE a 82 m/s): l'aereo era largo un quinto dello schermo del telefono in
  // orizzontale. Ora sta a circa 16 m (8 voluti più 7,8 della molla), l'aereo si vede una volta e mezza più grande. Molla e
  // distanza scendono insieme (SEGUE da 7 a 10,5), così in virata l'aereo scivola nell'inquadratura dello stesso angolo di
  // prima e il turbo allontana la camera nella stessa misura (0,035 m per m/s invece di 0,05).
  // L'altezza scende di poco, da 3 a 2,8 m: la raffica deve finire sopra l'elica e quel punto sta sopra il centro dell'elica
  // di su / distanza, da confrontare con il raggio dell'elica (1,7 m) visto alla stessa distanza: con la camera più vicina
  // basta un po' meno altezza per lo stesso margine (circa mezzo raggio sopra la punta delle pale). Si vede un po' più da
  // sopra (10° invece di 7°): è il prezzo dell'aereo più grande senza perdere i colpi dietro l'elica.
  // Col telefono dritto il campo orizzontale è stretto: lì la camera si ferma dove l'aereo (CHASE_APERTURA m d'apertura
  // alare) riempirebbe CHASE_LARGO della larghezza dello schermo, e alza l'altezza in proporzione (stesso angolo)
  // CHASE_ARENA, CHASE_LIBERO e SEGUE (quanto in fretta la camera raggiunge il suo punto dietro l'aereo, 1/s) stanno in
  // inquadratura.js (18/12): li legge anche il controllo della build, strumenti/prova-inquadratura.mjs
  // (10/12) la molla esatta (insegui.js) con lo stesso ritardo della vecchia lerp a 60 al secondo: a 60 Hz l'inquadratura
  // è identica a prima, con i fotogrammi lunghi non balza più avanti e indietro. Idem per il «sopra» della camera (6/s)
  const SEGUE_ESATTA = kEsatta(SEGUE), SU_ESATTA = kEsatta(6);
  // (6/12) CHASE_APERTURA è il P-51D; gli altri caccia hanno la loro apertura (userData.apertura, grafica/caccia.js): il
  // P-38 è largo 15,85 m e col telefono dritto la camera va un po' più indietro per lui
  const CHASE_APERTURA = 11.3, CHASE_LARGO = 0.75;
  let aperturaAereo = CHASE_APERTURA;
  let profiloAereoOra = null;   // la sagoma a fette del corpo dell'aereo in uso (montaAereo), per l'inquadratura da dietro
  // per la HUD: quanto è grande l'aereo visto da dietro rispetto a quando le sue zone furono misurate (3/12: camera a 23,7 m,
  // campo 56°), cioè (23,7 × tan 28°) / (distanza × tan(campo / 2)). La aggiorna disegna() a ogni fotogramma
  const CHASE_RIF = 23.7 * Math.tan(28 * Math.PI / 180);
  let scalaChase = 1;
  if (location.search.includes('debug')) window.__chase = { arena: CHASE_ARENA, libero: CHASE_LIBERO };

  // ---- la vetrina del menu (2/12) ----
  // Davide: un menu «immersivo», con l'aereo dal vivo dietro. Nel menu, in pausa e a fine volo la camera gira piano
  // attorno al P-51D fermo nel cielo (l'elica gira, il mare si muove): niente da disegnare in più di prima, la scena
  // del menu si disegnava già. x, y: di quanto si spostano a destra e in alto il centro dell'immagine (frazioni di
  // larghezza e altezza), così l'aereo sta nello spazio libero accanto al fascicolo del menu (lo misura main.js).
  // Col «movimento ridotto» del sistema la camera resta ferma di tre quarti.
  // (10/12, giro 4) Davide: «un movimento veramente surreale, forse è meglio se lo tieni fermo». La camera non gira più
  // attorno all'aereo (prima 0,09 rad/s, un giro ogni 70 s): sta di tre quarti davanti a destra e fa una panoramica
  // lentissima avanti e indietro, ±pan radianti in `periodo` secondi (al massimo 0,4°/s); l'aereo nel menu sta fermo nel
  // cielo (apertura/copione.js, MENU)
  const VETRINA = { fov: 30, angolo: 0.75, pan: 0.07, periodo: 64, raggio: 6.5, alto: 0.11 };
  // (16/12) il giro dell'hangar: il piatto girevole. L'aereo gira piano da solo (vel rad/s, spento col «movimento ridotto»); un dito
  // che trascina lo gira a mano e il giro da solo riprende dopo `pausa` secondi
  const GIRO = { vel: 0.42, pausa: 2.4 };
  const giro = { on: false, extra: 0, ferma: 0 };
  const vetrinaStato = { attiva: false, x: 0, y: 0, lw: 1, lh: 1, angolo: VETRINA.angolo, t: 0, ferma: matchMedia('(prefers-reduced-motion: reduce)').matches, w: 1, h: 1 };
  const fovBase = () => (vv === VISTA.dietro && partita.arena ? CHASE_ARENA.fov : vv.fov);
  // in cabina conta la larghezza: col telefono in verticale si deve vedere abbastanza ai lati per seguire chi vira. Il
  // campo verticale cresce finché quello orizzontale arriva a CABINA_LARGO gradi (al massimo CABINA_MAX); sugli schermi
  // larghi resta quello della vista
  const CABINA_LARGO = 54, CABINA_MAX = 96;
  const fovCabina = () => Math.min(CABINA_MAX, Math.max(vv.fov, 2 * Math.atan(Math.tan(CABINA_LARGO * Math.PI / 360) / camera.aspect) * 180 / Math.PI));
  const fovVista = () => (vetrinaStato.attiva ? (camera.aspect < 1 ? 48 : VETRINA.fov) : vv === VISTA.cabina ? fovCabina() : camera.aspect < 1 ? Math.max(76, fovBase()) : fovBase());
  // il centro dell'immagine spostato (setViewOffset rimette anche aspect = w / h)
  function spostaVista() {
    const { w, h } = vetrinaStato;
    if (vetrinaStato.attiva && (vetrinaStato.x || vetrinaStato.y)) camera.setViewOffset(w, h, -vetrinaStato.x * w, vetrinaStato.y * h, w, h);
    else camera.clearViewOffset();
  }
  // (9/12) la cinepresa del trailer d'apertura e delle riprese (apertura/regia.js): una camera libera nel mondo, che non
  // segue il proprio aereo. Comanda lei finché è accesa, sopra la vetrina e le visuali del volo; l'aereo si vede da fuori
  // e i segni sopra i bersagli spariscono (è una ripresa, non si mira). pos e mira: dove sta e dove guarda; su: il
  // «sopra» della camera (inclinato fa ruotare l'orizzonte); fov verticale in gradi, già adattato allo schermo da chi
  // chiama; scossa: quanto trema (0..1) per gli scoppi vicini; rif: la camera per chi misura le distanze (nemici3d.js).
  // (10/12, giro 3) Due camere attaccate al proprio aereo, messe qui con la posa esatta del fotogramma (calcolata da
  // regia.js fuori di qui, la camera tremerebbe rispetto all'aereo): cabina = dagli occhi del pilota come la visuale
  // COCKPIT (il proprio aereo non si disegna; l'immagine della cabina la mette sopra apertura.js), locale = { da, a } due
  // punti nel riferimento dell'aereo (x destra, y su, −z il muso): dove sta la camera e dove guarda (i primi piani
  // dell'elica e del pilota). vicino: il piano vicino (m) per le camere a un metro dal vetro
  const cine = { attiva: false, pos: new THREE.Vector3(), mira: new THREE.Vector3(), su: new THREE.Vector3(0, 1, 0), fov: 40, scossa: 0, vento: 0, mano: 0, rif: [0, 0, 0],
    cabina: false, locale: null, da: new THREE.Vector3(), a: new THREE.Vector3(), vicino: 1 };
  function cinepresa(c) {
    if (!c) {
      if (!cine.attiva) return;
      cine.attiva = false;
      aereo.vista((vetrinaStato.attiva ? VISTA.dietro : vv).aereo); camera.near = (vetrinaStato.attiva ? VISTA.dietro : vv).vicino;
      if (!vetrinaStato.attiva) nemici.segni(true);
      cam.pronta = false; passa.pronto = false;
      spostaVista();
      camera.fov = fovVista(); camera.updateProjectionMatrix();
      return;
    }
    if (!cine.attiva) {
      cine.attiva = true;
      aereo.vista(VISTA.dietro.aereo); camera.near = VISTA.dietro.vicino; nemici.segni(false);
      camera.clearViewOffset();
    }
    cine.pos.set(c.pos[0], c.pos[1], c.pos[2]);
    cine.mira.set(c.mira[0], c.mira[1], c.mira[2]);
    if (c.su) cine.su.set(c.su[0], c.su[1], c.su[2]).normalize(); else cine.su.set(0, 1, 0);
    cine.fov = c.fov || 40; cine.scossa = c.scossa || 0; cine.vento = c.vento || 0; cine.mano = c.mano || 0;
    cine.cabina = !!c.cabina;
    cine.locale = c.locale || null;
    if (c.locale) { cine.da.fromArray(c.locale.da); cine.a.fromArray(c.locale.a); }
    const vicino = c.vicino || (c.cabina ? VISTA.cabina.vicino : VISTA.dietro.vicino);
    if (camera.near !== vicino) { camera.near = vicino; camera.updateProjectionMatrix(); }
  }
  // (9/12 sera, giro 2) i ritocchi da film del trailer, accesi solo mentre gira (f 0..1, apertura/regia.js): la
  // post-produzione «da pellicola» (grafica/schermo.js, cinema), i dischi delle eliche più leggibili (le pale che girano
  // si devono vedere nei primi piani), scoppi e spruzzi più ricchi (grafica/effetti.js, cinema). Il gioco non li usa:
  // spenti costano quanto prima (uniformi a zero, nessun programma nuovo)
  let cinemaF = 0;
  function cinema(f) {
    const vestita = livreaVista(livreaId, cinemaF);
    cinemaF = f || 0;
    if (aereoOra && livreaVista(livreaId, cinemaF) !== vestita) vestiLivrea(aereoOra);   // entra o esce dalle riprese: la vernice cambia con lei
    if (schermo && schermo.cinema) schermo.cinema(cinemaF);
    if (nemici.cinema) nemici.cinema(cinemaF);
    if (effetti) effetti.cinema = cinemaF;
    if (window.__apertura) {   // per le foto e per prova-dispositivi (apertura.js, ?intro=prova)
      window.__apertura.portaerei = () => nemici.eroe.pronta();
      // la vernice dell'aereo del giocatore ORA: quale livrea (nelle riprese sempre 'std'), quante parti hanno la tinta, quale aereo è in scena
      window.__apertura.vernice = () => { let tinte = 0; if (aereoOra) aereoOra.traverse(o => { if (o.isMesh && [].concat(o.material).some(x => x && x.userData && x.userData.livrea)) tinte++; }); return { livrea: livreaVista(livreaId, cinemaF), tinte, aereo: attuale }; };
      window.__apertura.vestiLivrea = id => impostaLivrea(id);
    }
    if (cinemaF && fx) fx.semi(1);   // il trailer: gli stessi scoppi di Effekseer a ogni visione
    aereo.cinema(cinemaF);
  }
  // vetrina(x, y) la accende (o la sposta), vetrina(null) la spegne e torna alla visuale del volo
  // lw, lh: larghezza e altezza del posto libero (frazioni dello schermo; 4/12, il menu le misura): l'aereo ci sta dentro
  function vetrina(x, y = 0, lw, lh) {
    const accesa = x !== null && x !== undefined;
    if (accesa) {
      vetrinaStato.x = x; vetrinaStato.y = y;
      vetrinaStato.lw = lw > 0 ? lw : Math.max(0.3, 1 - 2 * x); vetrinaStato.lh = lh > 0 ? lh : 1;
      // in vetrina niente segni sopra i bersagli: è una ripresa, non si mira
      if (!vetrinaStato.attiva) { vetrinaStato.attiva = true; aereo.vista(VISTA.dietro.aereo); camera.near = VISTA.dietro.vicino; nemici.segni(false); }
    } else {
      if (!vetrinaStato.attiva) return;
      vetrinaStato.attiva = false;
      if (!cine.attiva) { aereo.vista(vv.aereo); camera.near = vv.vicino; nemici.segni(true); }
      cam.pronta = false; passa.pronto = false;
    }
    if (cine.attiva) return;   // la cinepresa tiene la camera: la vetrina si rimette quando si spegne
    spostaVista();
    camera.fov = fovVista();
    camera.updateProjectionMatrix();
  }
  // vetrinaGiro(true) accende il piatto girevole (hangar), (false) torna alla panoramica; vetrinaOrbita(d) gira a mano di d radianti
  function vetrinaGiro(on) { if (giro.on !== !!on) { giro.on = !!on; giro.ferma = 0; if (!on) giro.extra = 0; } }
  function vetrinaOrbita(d) { giro.extra += d; giro.ferma = GIRO.pausa; }

  // ---- (18/12) l'hangar come scena 3D vera (grafica/hangar3d.js) ----
  // Davide: «l'hangar è un hangar 3D, switchi partita, entri in una scena 3D in cui c'è l'hangar con l'aereo che cambia quando lo cambi».
  // hangarAcceso(true): l'aereo del giocatore va nella scena dell'hangar (il gruppo cambia padre, tutto ciò che ha addosso lo segue),
  // a terra, col carrello giù e le pale ferme; il mondo non si disegna più. hangarAcceso(false): torna com'era. Dentro, la camera
  // gira attorno all'aereo (gli stessi giro e vetrinaOrbita della vetrina: il dito, il giro da solo), sempre dentro la sala.
  const HANGAR_ANGOLO = 0.7, HANGAR_DIREZIONE = Math.PI + 0.35;   // da dove si guarda l'aereo a prima vista (3/4 davanti) e dove punta il muso (verso il portone)
  function hangarAcceso(si) {
    si = !!si;
    if (si === hangar.on) return;
    if (si) {
      hangar.h = hangar.h || creaHangar3d({ renderer, q, riflessi });
      hangar.on = true;
      hangar.h.scena.add(aereo.gruppo);
      aereo.parcheggia(true);
      for (const m of vernici) if (m.envMap === riflessi) m.envMap = hangar.h.ambiente;
      schermo?.cambiaScena(hangar.h.scena);
      if (bacheca) hangar.h.scena.add(bacheca);
      giro.extra = 0; giro.ferma = 0;
      hangarEntra(1);   // l'aereo entra nell'hangar rotolando da un lato
      cam.pronta = false;
    } else {
      hangar.on = false; hangar.fase = 0; hangar.off = 0; hangar.dopo = null;
      scena.add(aereo.gruppo);
      aereo.parcheggia(false);
      for (const m of vernici) if (m.envMap === hangar.h.ambiente) { m.envMap = riflessi; m.envMapIntensity = CIELO_MODELLI.value; }
      schermo?.cambiaScena(null);
      if (bacheca) scena.add(bacheca);
      camera.far = 26000; camera.near = vetrinaStato.attiva ? VISTA.dietro.vicino : vv.vicino;
      camera.fov = fovVista(); camera.updateProjectionMatrix();
      cam.pronta = false; passa.pronto = false;
    }
  }
  // il cambio d'aereo: l'aereo di prima esce di lato (fase 1), quello nuovo arriva (montaggio in hangarMonta) ed entra dall'altro lato (fase 3)
  function hangarEsce(verso) {
    if (hangar.fase === 1) return;
    hangar.fase = 1; hangar.t = 0; hangar.verso = verso < 0 ? -1 : 1; hangar.off0 = hangar.off;
  }
  function hangarEntra(verso = hangar.verso) {
    hangar.fase = 3; hangar.t = 0; hangar.verso = verso < 0 ? -1 : 1; hangar.off0 = hangar.verso * hangar.fuori;
    hangar.off = hangar.off0;
  }
  // monta il modello arrivato: subito, o appena l'aereo di prima è uscito
  function hangarMonta(monta) {
    if (hangar.on && hangar.fase === 1) { hangar.dopo = monta; return; }
    monta();
    if (hangar.on) hangarEntra();
  }
  // un fotogramma dell'hangar: s = lo stato del volo (non conta: l'aereo è fermo), dt in secondi
  function disegnaHangar(s, dt, tempo) {
    const H = hangar.h, id = attuale || PRIMO;
    // l'aereo parcheggiato: ruote sul pavimento, tre punti, il muso verso il portone
    posaParcheggiato(id, HANGAR_DIREZIONE, 0, 0, hangar.pos, hangar.qq);
    const F = hangar.v.set(-Math.sin(HANGAR_DIREZIONE), 0, -Math.cos(HANGAR_DIREZIONE));
    if (giro.on) { if (giro.ferma > 0) giro.ferma -= dt; else giro.extra += HANGAR.giro * dt; }
    const ang = HANGAR_ANGOLO + giro.extra, c = Math.cos(ang), sn = Math.sin(ang);
    const dx = F.x * c - F.z * sn, dz = F.z * c + F.x * sn;
    vetrinaStato.angolo = VETRINA.angolo + giro.extra;   // main.js lo legge (vetrinaAngolo)
    const yc = hangar.pos.y + 0.3, ap = aperturaAereo;
    // la camera: la distanza voluta decide la grandezza della sala (hangar3d: scalaPer), poi la camera sta dentro
    const voluta = posaCamera(camera, H, { dx, dz, apertura: ap, lunghezza: hangar.lung, lw: vetrinaStato.lw, lh: vetrinaStato.lh, aspetto: camera.aspect, y: yc });
    H.imposta(ap, voluta);
    camera.updateProjectionMatrix();
    // di lato (a destra della camera: (dz, 0, −dx)) esce l'aereo di prima e entra il nuovo: più lontano di mezza larghezza dello schermo
    hangar.fuori = 1.2 * (H.stato.dist * Math.tan(camera.fov * Math.PI / 360) * camera.aspect + Math.max(ap, hangar.lung) * 0.5);
    if (hangar.fase === 1) {
      hangar.t += dt;
      const u = Math.min(1, hangar.t / HANGAR.esce);
      hangar.off = hangar.off0 + (-hangar.verso * hangar.fuori - hangar.off0) * u * u * u;
      if (u >= 1) { if (hangar.dopo) { const f = hangar.dopo; hangar.dopo = null; f(); hangarEntra(); } else hangar.fase = 2; }
    } else if (hangar.fase === 2) {
      if (!inAttesa) hangarEntra();   // nessun modello in arrivo (non si è caricato): l'aereo che c'è torna
    } else if (hangar.fase === 3) {
      hangar.t += dt;
      const u = Math.min(1, hangar.t / HANGAR.entra);
      hangar.off = hangar.off0 * Math.pow(1 - u, 3);
      if (u >= 1) { hangar.off = 0; hangar.fase = 0; }
    }
    const r = hangar.r.set(dz, 0, -dx);
    aereo.gruppo.visible = !bacheca && hangar.fase !== 2;
    aereo.gruppo.position.copy(hangar.pos).addScaledVector(r, hangar.off);
    aereo.gruppo.quaternion.copy(hangar.qq);
    const sH = hangar.sH; sH.aereo = id;
    aereo.anima(dt, 0, sH, 0);
    for (const m of vernici) m.envMapIntensity = 0.6;
    ordigni.aggiorna(s, dt, 0, true);
    H.posaSegni(aereo.gruppo.position.x, aereo.gruppo.position.z, ap, hangar.lung, HANGAR_DIREZIONE);
    H.aggiorna(dt, camera, aereo.gruppo.position, vetrinaStato.ferma);
    if (bacheca) { bacheca.position.set(0, yc + 0.6, 0); bacheca.rotation.y = Math.atan2(camera.position.x, camera.position.z); }
    if (schermo) schermo.disegna(dt); else renderer.render(H.scena, camera);
  }
  function misura(w, h) {
    vetrinaStato.w = w; vetrinaStato.h = h;
    renderer.setSize(w, h, false);
    if (schermo) schermo.misura(w, h);
    meteo.misura(w / h);
    camera.aspect = w / h;
    if (cine.attiva) camera.clearViewOffset(); else spostaVista();
    camera.fov = fovVista();
    camera.updateProjectionMatrix();
  }

  // guardaDietro(true) finché si tiene premuto il tasto per guardare dietro, guardaDietro(false) quando si lascia: torna
  // la visuale scelta, com'era (main.js la chiama a ogni fotogramma; cambia qualcosa solo quando lo stato cambia)
  function guardaDietro(on) {
    on = !!on;
    if (on === sguardo) return;
    sguardo = on;
    vv = on ? VISTA.indietro : VISTA[visuale];
    if (!vetrinaStato.attiva) { aereo.vista(vv.aereo); camera.near = vv.vicino; }
    camera.fov = fovVista();
    camera.updateProjectionMatrix();
    // la camera di dietro riparte dal suo posto dietro l'aereo, senza volare via da davanti al muso
    cam.pronta = false;
  }

  function cambiaVisuale(v) {
    if (!VISTA[v]) v = 'dietro';
    visuale = v; vv = sguardo ? VISTA.indietro : VISTA[v];
    if (!vetrinaStato.attiva) { aereo.vista(vv.aereo); camera.near = vv.vicino; }   // in vetrina si torna qui all'uscita
    camera.fov = fovVista();
    camera.updateProjectionMatrix();
    cam.pronta = false; passa.pronto = false;
  }


  // il passaggio: un punto qualche secondo davanti all'aereo, di lato e un po' sotto (mai sotto il suolo); la camera
  // aspetta lì e lo guarda arrivare e allontanarsi, poi se ne prende un altro
  function puntoPassaggio(p, F, vel) {
    let fx = F.x, fz = F.z;
    const l = Math.hypot(fx, fz) || 1; fx /= l; fz /= l;
    const avanti = Math.max(220, vel * 3.4), lato = (Math.random() < 0.5 ? -1 : 1) * (18 + Math.random() * 14);
    const x = p.x + fx * avanti - fz * lato, z = p.z + fz * avanti + fx * lato;
    const su = Math.random() < 0.3 ? 4 + Math.random() * 4 : -5 - Math.random() * 7;
    passa.punto.set(x, Math.max(quotaSolida(partita.terreno, x, z) + 3, p.y + F.y * avanti + su), z);
    passa.pronto = true;
  }

  // disegna: `prima` e lo stato `s` sono due passi consecutivi, `a` dice quanto siamo tra i due (0..1)
  let ultimoTempo = 0, nebbiaNube = 0, ultimaNube = '';
  let vapCata = -1;
  function disegna(s, prima, a, dt, tempo) {
    fotogramma++;
    ultimoTempo = tempo;
    fx.fotogramma(renderer.info.render.calls);   // il tetto delle chiamate di Effekseer (grafica/fx/catalogo.js)
    renderer.info.reset();
    if (hangar.on) { disegnaHangar(s, dt, tempo); return; }   // (18/12) l'hangar è una scena a parte: il mondo non si disegna
    comuni.tempo.value = tempo % 1000;
    const p = tmp.p.set(
      prima.pos[0] + (s.pos[0] - prima.pos[0]) * a,
      prima.pos[1] + (s.pos[1] - prima.pos[1]) * a,
      prima.pos[2] + (s.pos[2] - prima.pos[2]) * a);
    const q0 = tmp.q0.set(prima.q[1], prima.q[2], prima.q[3], prima.q[0]);
    q0.slerp(tmp.q.set(s.q[1], s.q[2], s.q[3], s.q[0]), a);
    const fermo = s.passo < s.fermoFino;
    // in cabina il proprio aereo non si disegna (l'immagine 2D del mirino la mette hud.js), ma nella vetrina del menu sì
    aereo.gruppo.visible = !fermo && !bacheca && (cine.attiva ? !cine.cabina : !vv.senzaAereo || vetrinaStato.attiva);
    aereo.gruppo.position.copy(p);
    aereo.gruppo.quaternion.copy(q0);
    rullaggio.posa(aereo.gruppo, s, p, q0, dt);
    lso.aggiorna(s, camera, tempo, meteo.stato().buio);
    // (16/12) catapulta: il vapore esce dalla guida dietro la navetta, ogni 0,05 s (solo grafica)
    const cat = lso.catapulta && lso.catapulta(s);
    if (cat && tempo - vapCata > 0.05) {
      vapCata = tempo;
      const y = quotaPonte(cat[1]) + 0.35, dx = cat[2], dz = cat[3], lenta = s.vel < 8;   // (regole 130) il vapore sta sul ponte che beccheggia
      for (const [d, l, g] of lenta ? [[-2, 0.9, 1.5], [-2, -0.9, 1.5], [-7, 0.9, 1.5], [-7, -0.9, 1.5]] : [[-6, 0.7, 1], [-6, -0.7, 1], [-16, 0.5, 1.2]]) {
        const [x, z] = naveInMondo(cat[0] + dx * d + dz * l, cat[1] + dz * d - dx * l);
        effetti.vapore(x, y, z, g);
      }
    }
    const giri = 0.55 + (s.vel - REGOLE.velMin) / (REGOLE.velMax - REGOLE.velMin) * 0.45;
    // (5/12) quanti pixel dello schermo fa un metro dell'aereo (camera e vista del fotogramma prima): sul telefono, da
    // dietro, sono circa 15 e alettoni, equilibratori e timone si piegano di più, se no non si vedono (grafica/superfici.js)
    const pxm = vista.perPixel > 0 ? 1 / (vista.perPixel * Math.max(0.5, camera.position.distanceTo(p))) : 0;
    aereo.anima(dt, giri, s, pxm);
    for (const m of vernici) m.envMapIntensity = CIELO_MODELLI.value;   // col temporale il metallo non riflette il sereno

    const F = tmp.F.set(0, 0, -1).applyQuaternion(q0);
    const U = tmp.U.set(0, 1, 0).applyQuaternion(q0);
    // (7/12, Davide: «la visuale che insegue l'aereo scattava in ogni condizione, con ogni risoluzione») Il «sopra» del
    // volo e la velocità, a metà fra un passo di simulazione e l'altro come posizione e assetto. Prima la camera di
    // dietro li leggeva dall'ultimo passo: bastava un fotogramma con 0 o 2 passi invece di 1 (succede più di una volta
    // su due anche a 60 fotogrammi al secondo, perché l'orologio del browser non è preciso; sempre su uno schermo a
    // 120 Hz) e il punto guardato saltava di un passo intero, con tutta l'inquadratura. Misurato con
    // strumenti/cadenza.mjs: il sobbalzo della camera era 6 volte quello di un volo a passi regolari.
    const vel = prima.vel === undefined ? s.vel : prima.vel + (s.vel - prima.vel) * a;
    let Uvolo = U;
    if (s.qv) {
      const qv = tmp.qv.set(s.qv[1], s.qv[2], s.qv[3], s.qv[0]);
      if (prima.qv) qv.copy(tmp.qvP.set(prima.qv[1], prima.qv[2], prima.qv[3], prima.qv[0]).slerp(qv, a));
      Uvolo = tmp.U2.set(0, 1, 0).applyQuaternion(qv);
    }

    if (cine.attiva) {
      // la cinepresa: dove dice la regia, con un tremito che cala da solo (gli scoppi lo alzano, vedi regia.js)
      if (cine.cabina && !fermo) {
        // dagli occhi del pilota, come la visuale COCKPIT
        camera.position.copy(aereo.occhi).applyQuaternion(q0).add(p);
        camera.quaternion.copy(q0);
        camera.rotateX(-VISTA.cabina.giu);
        cine.su.copy(U);
      } else if (cine.locale && !fermo) {
        // un punto del proprio aereo che guarda un altro punto del proprio aereo: l'aereo resta fermo nell'inquadratura
        camera.position.copy(cine.da).applyQuaternion(q0).add(p);
        camera.up.copy(U);
        camera.lookAt(tmp.mira.copy(cine.a).applyQuaternion(q0).add(p));
        cine.su.copy(U);
      } else {
        camera.position.copy(cine.pos);
        camera.up.copy(cine.su);
        camera.lookAt(cine.mira);
      }
      if (cine.scossa > 0.001 && !menoMoto.matches) {
        const f = tempo * 29, k = cine.scossa * cine.scossa;
        camera.rotateX((Math.sin(f * 1.31) + Math.sin(f * 2.77 + 1.3) * 0.5) * 0.012 * k);
        camera.rotateY((Math.sin(f * 1.07 + 2.1) + Math.sin(f * 3.13) * 0.5) * 0.012 * k);
        camera.rotateZ(Math.sin(f * 0.93 + 0.4) * 0.01 * k);
      }
      // la camera a mano: un ondeggiare lento e piccolo (non un tremito), come un operatore su un altro aereo o su una barca
      if (cine.mano > 0.001 && !menoMoto.matches) {
        const f = tempo, k = cine.mano;
        camera.rotateX((Math.sin(f * 1.7) * 0.6 + Math.sin(f * 4.1 + 0.7) * 0.25) * 0.004 * k);
        camera.rotateY((Math.sin(f * 1.3 + 1.9) * 0.6 + Math.sin(f * 3.3 + 0.2) * 0.25) * 0.004 * k);
        camera.rotateZ(Math.sin(f * 0.9 + 2.6) * 0.003 * k);
      }
      if (Math.abs(camera.fov - cine.fov) > 1e-3) { camera.fov = cine.fov; camera.updateProjectionMatrix(); }
      cam.pos.copy(camera.position); cam.su.copy(cine.su);
      cine.rif[0] = camera.position.x; cine.rif[1] = camera.position.y; cine.rif[2] = camera.position.z;
    } else if (vetrinaStato.attiva) {
      // la vetrina del menu: la camera di tre quarti davanti all'aereo (panoramica lentissima), alla sua altezza e un poco
      // sopra, con l'orizzonte dritto.
      // La distanza fa stare l'aereo (raggio 6,5 m) nel posto libero lasciato dal menu: più piccolo, più lontano
      if (!vetrinaStato.ferma) {
        vetrinaStato.t += dt;
        if (giro.on) {
          if (giro.ferma > 0) giro.ferma -= dt; else giro.extra += GIRO.vel * dt;
          vetrinaStato.angolo = VETRINA.angolo + giro.extra;
        } else vetrinaStato.angolo = VETRINA.angolo + VETRINA.pan * Math.sin(vetrinaStato.t * 2 * Math.PI / VETRINA.periodo);
      } else if (giro.on) vetrinaStato.angolo = VETRINA.angolo + giro.extra;
      const f = tmp.w.set(F.x, 0, F.z);
      if (f.lengthSq() < 1e-6) f.set(0, 0, -1);
      f.normalize();
      const mezzo = Math.tan(camera.fov * Math.PI / 360) * Math.min(camera.aspect * vetrinaStato.lw, 1.25 * vetrinaStato.lh);
      // (6/12) gli altri caccia hanno la loro apertura: il P-38 (15,85 m) va un poco più lontano, così ci sta tutto
      const raggio = VETRINA.raggio * Math.max(1, aperturaAereo / CHASE_APERTURA);
      const d = Math.min(56, Math.max(16, raggio / (mezzo * 0.72)));
      const c = Math.cos(vetrinaStato.angolo), sn = Math.sin(vetrinaStato.angolo);
      // davanti (f) e destra (−f.z, 0, f.x) dell'aereo, sul piano orizzontale
      camera.position.set(p.x + (f.x * c - f.z * sn) * d, p.y + d * VETRINA.alto, p.z + (f.z * c + f.x * sn) * d);
      const sotto = quotaSolida(s.terreno, camera.position.x, camera.position.z) + 2;
      if (camera.position.y < sotto) camera.position.y = sotto;
      camera.up.set(0, 1, 0);
      camera.lookAt(p);
      cam.pos.copy(camera.position); cam.su.set(0, 1, 0);
      if (bacheca) { bacheca.position.copy(p); bacheca.rotation.y = Math.atan2(camera.position.x - p.x, camera.position.z - p.z); }
    } else if (vv === VISTA.indietro && !fermo) {
      // guardando dietro: attaccata all'aereo davanti al muso (INDIETRO), col «sopra» del volo come la camera di dietro
      // (in virata l'orizzonte resta dritto e si vede l'aereo inclinarsi), lo sguardo oltre la coda
      const Uv = Uvolo;
      // sullo schermo stretto (telefono in verticale) il campo orizzontale è poco e l'aereo vicino lo riempirebbe:
      // la camera si allontana in proporzione, fino a 1,8 volte (in orizzontale e su PC resta dov'è)
      const k = Math.min(INDIETRO.lontanoMax, Math.max(1, INDIETRO.largo / (Math.tan(camera.fov * Math.PI / 360) * camera.aspect)));
      camera.position.copy(p).addScaledVector(F, INDIETRO.avanti * k).addScaledVector(Uv, INDIETRO.su * k);
      const sotto = quotaSolida(s.terreno, camera.position.x, camera.position.z) + 2;
      if (camera.position.y < sotto) camera.position.y = sotto;
      camera.up.copy(Uv);
      camera.lookAt(tmp.mira.copy(p).addScaledVector(F, -INDIETRO.lontano).addScaledVector(Uv, INDIETRO.alto));
      cam.pos.copy(camera.position); cam.su.copy(Uv);
    } else if (vv === VISTA.mitragliere && !fermo && s.posto > 0 && s.mitrAim && POSTI[s.aereo]) {
      // (126) alla canna del posto: il punto girato con l'aereo, lo sguardo lungo la mira (che il simulatore muove a 60 Hz: qui si
      // liscia, così a 120 Hz non va a scatti), il «sopra» dell'aereo con la sua inclinazione
      const P = POSTI[s.aereo][s.posto - 1], A = s.mitrAim;
      if (mitr.posto !== s.posto || mitr.fot !== fotogramma - 1) mitr.d.set(A[0], A[1], A[2]);
      else mitr.d.lerp(tmp.v.set(A[0], A[1], A[2]), 1 - Math.exp(-Math.min(dt, 0.1) * 45));
      mitr.d.normalize(); mitr.posto = s.posto; mitr.fot = fotogramma;
      camera.position.set(P.pos[0], P.pos[1], P.pos[2]).applyQuaternion(aereo.gruppo.quaternion).add(p);
      camera.up.set(0, 1, 0).applyQuaternion(aereo.gruppo.quaternion);
      camera.lookAt(tmp.mira.copy(mitr.d).applyQuaternion(aereo.gruppo.quaternion).add(camera.position));
      cam.pos.copy(camera.position); cam.su.copy(camera.up); cam.pronta = true;
    } else if (vv.attacco && !fermo) {
      // attaccata all'aereo (cabina, dorso, ala, muso, coda): il punto girato con l'aereo, e lo sguardo dell'aereo un po'
      // in basso
      camera.position.copy(vv.attacco === 'occhi' ? aereo.occhi : aereo.attacchi[vv.attacco]).applyQuaternion(aereo.gruppo.quaternion).add(p);
      camera.quaternion.copy(q0);
      if (vv.giu) camera.rotateX(-vv.giu);
      cam.pos.copy(camera.position); cam.su.copy(U); cam.pronta = true;
    } else if (visuale === 'passaggio' && !fermo) {
      // ferma nel mondo: aspetta l'aereo, lo segue con lo sguardo; passato (o troppo lontano) si sposta più avanti
      const pp = passa.punto;
      if (!passa.pronto || (p.x - pp.x) * F.x + (p.y - pp.y) * F.y + (p.z - pp.z) * F.z > 120 || p.distanceToSquared(pp) > 650 * 650) puntoPassaggio(p, F, s.vel);
      camera.position.copy(pp);
      camera.up.set(0, 1, 0);
      camera.lookAt(p);
      // l'aereo resta grande più o meno uguale: lontano il campo si stringe (teleobiettivo), vicino si allarga
      const d = Math.sqrt(p.distanceToSquared(pp));
      const fov = Math.min(60, Math.max(18, 2 * Math.atan(14 / Math.max(1, d)) * 180 / Math.PI)) * (camera.aspect < 1 ? 1.3 : 1);
      passa.fov += (fov - passa.fov) * (1 - Math.exp(-dt * 4));
      camera.fov = passa.fov;
      camera.updateProjectionMatrix();
      cam.pos.copy(camera.position); cam.su.set(0, 1, 0); cam.pronta = true;
    } else {
      // camera dietro l'aereo: segue con un attimo di ritardo, in virata si inclina meno dell'aereo
      const vicina = s.arena ? CHASE_ARENA : CHASE_LIBERO;
      // la distanza vera: quella voluta più quanto la molla resta indietro (vel / SEGUE, vedi sotto); col telefono dritto
      // non meno di quella che lascia l'aereo largo CHASE_LARGO dello schermo: allora la camera va più indietro (k > 1),
      // e più in alto nella stessa misura
      const dietro0 = dietroChase(vicina, vel, REGOLE.velCrociera);
      const mezzoCampo = Math.tan(camera.fov * Math.PI / 360);
      const lontana0 = lontanaChase(vicina, vel, REGOLE.velCrociera, fermo);
      // (18/12) e in orizzontale (telefono di lato, iPad, schermi larghi) conta anche l'aereo intero: larghezza, altezza e posto
      // sullo schermo (inquadratura.js). Per i caccia, già dentro, non cambia niente; B-25, G4M e C-47 vanno più indietro
      const k = Math.max(1, aperturaAereo / (CHASE_LARGO * 2 * mezzoCampo * camera.aspect * lontana0),
        kDietro({ lontana0, su0: vicina.su, mira: vicina.mira, altezza: vicina.altezza, mezzoCampo, aspetto: camera.aspect, larghezzaPx: vetrinaStato.w, altezzaPx: vetrinaStato.h, punti: profiloAereoOra }));
      const dietro = dietro0 + lontana0 * (k - 1), su = vicina.su * k;
      // (6/12) un aereo più grande del P-51D occupa più schermo: le zone della HUD intorno all'aereo crescono con lui
      scalaChase = CHASE_RIF / (lontana0 * k * mezzoCampo) * (aperturaAereo / CHASE_APERTURA);
      // (24/11) la camera segue il "sopra" del VOLO (senza l'inclinazione grafica della virata): nei giri della morte e
      // a testa in giù gira con l'aereo, così su resta su e destra resta destra sullo schermo; in virata l'orizzonte
      // resta dritto e si vede l'aereo inclinarsi
      const Uv = Uvolo;
      const voluta = tmp.v.copy(p).addScaledVector(F, -dietro).addScaledVector(Uv, su);
      // dopo un salto (partenza, rinascita, cambio di visuale) la camera parte già dove starebbe in volo dritto, indietro
      // di vel / SEGUE_ESATTA lungo il muso: prima partiva sul punto e nel primo mezzo secondo l'aereo «scappava» in avanti
      if (!cam.pronta) { cam.pos.copy(voluta).addScaledVector(F, fermo ? 0 : -vel / SEGUE_ESATTA); cam.su.copy(Uv); cam.pronta = true; cam.fot = -2; }
      // si riparte da fermi anche quando il punto voluto salta più di 60 m in un fotogramma (un aereo va al massimo a ~20 m
      // per fotogramma da 0,1 s): un salto non è una velocità, e la molla esatta lo prenderebbe per una. (18/12) Si riparte
      // da fermi davvero: anche la POSIZIONE (e il «sopra») va dove starebbe in volo dritto, come nel ramo `!cam.pronta`;
      // prima restava dov'era e la molla la trascinava sul mare fino al nuovo punto (rinascita in Survival, dopo la kill
      // cam): per una ventina di fotogrammi l'aereo era fuori quadro o enorme
      if (cam.fot !== fotogramma - 1 || cam.prec.distanceToSquared(voluta) > 3600) { cam.pos.copy(voluta).addScaledVector(F, fermo ? 0 : -vel / SEGUE_ESATTA); cam.su.copy(Uv); cam.prec.copy(voluta); cam.suPrec.copy(Uv); }
      cam.fot = fotogramma;
      if (!fermo) insegui(cam.pos, cam.prec, voluta, SEGUE_ESATTA, dt, cam.scia);
      else cam.prec.copy(voluta);
      const sotto = quotaSolida(s.terreno, cam.pos.x, cam.pos.z) + 2;   // mai sotto il mare o dentro un'isola
      if (cam.pos.y < sotto) cam.pos.y = sotto;
      camera.position.copy(cam.pos);
      insegui(cam.su, cam.suPrec, Uv, SU_ESATTA, dt, cam.scia).normalize();
      camera.up.copy(cam.su);
      // lo sguardo: come prima, il punto `mira` metri davanti al muso, ma abbassato (lungo il "sopra" del volo) di quanto
      // serve perché l'asse ottico stia sotto il muso dell'angolo con cui la camera vede l'aereo più `abbassa` (qui sotto): così
      // in volo dritto l'aereo sta all'altezza voluta dello schermo (CHASE_ARENA e CHASE_LIBERO, qui sopra). La camera che segue
      // con la molla resta indietro di vel / SEGUE metri (a 82 m/s quasi 8 m in più degli 8 voluti): la distanza vera è
      // quella, e l'angolo si calcola con quella. In cabrata e in picchiata l'aereo si sposta nell'inquadratura più o
      // meno come prima (il punto guardato resta legato al muso e all'aereo, non solo al muso)
      const lontana = lontana0 * k;
      // l'angolo sotto la direzione camera → aereo che porta l'origine del modello all'altezza voluta (tan(fov / 2) è la
      // mezza altezza dello schermo a distanza 1)
      const { bassa } = sguardoDietro({ lontana, su, mira: vicina.mira, altezza: vicina.altezza, mezzoCampo });   // (18/12) la stessa funzione che usa il controllo dell'inquadratura
      camera.lookAt(tmp.mira.copy(p).addScaledVector(F, vicina.mira).addScaledVector(Uv, -bassa));
    }

    // scossa: ai colpi subiti e agli scoppi vicini uno scossone che cala. (5/12) Niente più tremolio mentre si spara,
    // in nessuna visuale: la camera trema solo per la contraerea e i colpi presi (Davide). Visto da dietro anche quelli
    // non spostano la camera in mezzo al mondo: la girano attorno all'aereo fermo (vibraAereo, scossaScoppio)
    trauma = Math.max(0, trauma - dt * 1.4);
    const t2 = trauma;
    if (t2 > 0.001 && !fermo && vv.scossa && !cine.attiva) {
      const amp = vv.scossa * t2 * t2, f = tempo * 31;
      scossa.set(Math.sin(f * 1.13) + Math.sin(f * 2.71) * 0.5, Math.sin(f * 1.37 + 1.7) + Math.sin(f * 3.1) * 0.5, Math.sin(f * 0.91 + 3.1) * 0.6);
      camera.position.addScaledVector(scossa, amp);
      camera.rotateZ(Math.sin(f * 1.7) * 0.025 * t2 * t2);
      camera.rotateX(Math.sin(f * 2.3 + 0.4) * vv.giro * t2 * t2);
    }
    // (regole 136) turbolenza: nelle celle di temporale la camera sobbalza e rolla piano, più forte con l'aereo vicino al centro
    if (s.turb > 0.02 && !fermo && vv.scossa && !cine.attiva && !menoMoto.matches) {
      const f = tempo * 7.3, amp = Math.min(0.25, vv.scossa * 0.4) * s.turb;
      camera.position.y += (Math.sin(f) + 0.6 * Math.sin(f * 2.3 + 1)) * amp;
      camera.position.x += Math.sin(f * 1.7 + 2) * amp * 0.5;
      camera.rotateZ(Math.sin(f * 0.9 + 0.5) * 0.02 * s.turb);
    }
    if (vv === VISTA.dietro && !fermo && !vetrinaStato.attiva && !cine.attiva) vibraAereo(p, dt, tempo);
    else { scoppio = 0; scoppioMira = 0; }
    // lampo alle bocche delle armi: sempre su quella del colpo appena uscito, a tratti sulle altre tre (in media un lampo e
    // tre quarti per fotogramma, come i due di prima con l'altra ala accesa metà delle volte). Nella vista dall'ala sinistra
    // i lampi di quell'ala sono vicinissimi alla camera: più piccoli (vv.bocca)
    const acceso = (lampoFisso || tempo < lampoFino) && !fermo;
    // (18/12) nel trailer la fiammata cresce con la distanza della camera (da 8 m una canna è un lampo di un paio di metri, da 30 m
    // grande abbastanza da vedersi); il disco tondo che si vede da dietro resta più piccolo (da vicino era una palla gialla davanti all'ala)
    const kCinema = i => Math.min(2.2, Math.max(0.5, camera.position.distanceTo(boccaMondo[i]) / 14)) * 1.3;
    for (const b of bocche) b.children[2].scale.setScalar(cinemaF ? 0.5 : 1);
    for (let i = 0; i < 4; i++) {
      const b = bocche[i];
      b.visible = acceso && (i === lampoCanna || Math.random() < (cinemaF ? 0.9 : 0.25));   // (18/12) nel trailer quasi tutte le canne ad ogni fotogramma
      if (b.visible) {
        b.rotation.z = Math.random() * Math.PI; b.scale.setScalar((cinemaF ? kCinema(i) : 1) * (0.9 + Math.random() * 0.7) * (i < 2 ? vv.bocca : Math.min(1, vv.bocca * 1.7)) * (1 + 0.5 * Math.min(1, Math.max(0, lampoFisso ? 0.6 : (lampoFino - tempo) / 0.07))));   // (17/12) più grande, e al primo fotogramma ancora di più: il lampo vero si gonfia e si spegne
        const forma = lampoRaggi[Math.floor(Math.random() * 3)];   // una delle tre fiammate, la stessa per i due piani
        b.children[0].geometry = b.children[1].geometry = forma;
      }
    }

    // il mare segue la camera (a scatti di 40 m, quanto la maglia fitta delle onde vere), il sole e la sua ombra l'aereo
    mare.position.set(Math.round(camera.position.x / 40) * 40, 0, Math.round(camera.position.z / 40) * 40);
    // il cielo all'istante della partita (i passi, non il tempo vero: il replay rivede lo stesso cielo)
    // la velocità della camera (per la pioggia e le gocce sul vetro): quella dell'aereo, lungo la direzione del volo;
    // zero quando la camera sta ferma (aereo giù, passaggio)
    const ripresa = vetrinaStato.attiva || cine.attiva;
    const v = fermo || vv === VISTA.passaggio || ripresa ? 0 : s.vel, dir = s.dir || [F.x, F.y, F.z];
    meteo.impostaMare(s.rotta ? s.rotta.mare : 0);
    meteo.aggiorna(s.passo / 60, dt, camera, fermo || ripresa ? VISTA.dietro : vv, v, dir[0] * v, dir[1] * v, dir[2] * v);
    // (16/12) il bagliore degli scoppi vicini: luce arancio breve su cielo e sole (di notte si nota di più)
    if (effetti.bagliore > 0.01) {
      const b = effetti.bagliore * (1 + 1.6 * meteo.stato().buio);
      luceCielo.intensity += b * 0.9; luceCielo.color.lerp(BAGLIORE, Math.min(1, effetti.bagliore * 0.8));
      sole.intensity += b * 0.5; sole.color.lerp(BAGLIORE, Math.min(1, effetti.bagliore * 0.6));
    }
    aggiornaAtmosfera(cieloSfera.material);
    fari.aggiorna(meteo.stato().buio, s.passo / 60, camera);
    scieDiNotte(meteo.stato().buio);
    // le nuvole in mezzo (solo nel difficile): ci sono già col cielo velato (livello 0,7), piene da 0,9 in su; il tempo
    // sfuma in 25 s, qui si sfuma ancora un po' perché cambiando livello tra una partita e l'altra non compaiano di colpo
    const voluta = s.difficile ? THREE.MathUtils.smoothstep(meteo.stato().livello, 0.3, 0.9) : 0;
    presenzaMezzo += (voluta - presenzaMezzo) * (1 - Math.exp(-dt * 0.5));
    if (Math.abs(voluta - presenzaMezzo) < 0.002) presenzaMezzo = voluta;
    if (nuvoleVere) nuvoleVere.aggiorna(camera, presenzaMezzo);
    else {
      mezzo.visible = presenzaMezzo > 0.01;
      mezzo.material.uniforms.presenza.value = presenzaMezzo;
    }
    aggiornaOmbra(p, fermo); bruciaDepositi();

    // metri per pixel a un metro dalla camera: la larghezza di una scia a distanza d è d × questo × pixel voluti
    // la vista di questo fotogramma, per gli effetti, i traccianti, i segni sopra i bersagli e il collimatore
    vista.perPixel = 2 * Math.tan(camera.fov * Math.PI / 360) / Math.max(1, renderer.domElement.clientHeight || window.innerHeight);
    vista.p.copy(p); vista.F.copy(F); vista.mirino = vv.mirino; vista.nome = vv.nome;
    // con la cinepresa la camera può stare lontana dal proprio aereo: modelli e scoppi si scelgono dalla camera
    vista.rif = cine.attiva ? cine.rif : null;
    // i rottami nascono solo in volo (non nel trailer né nel menu dal vivo, che girano su una copia della partita):
    // lì quelli che ci sono finiscono la loro corsa e basta
    rottamiAccesi = s === partita && !cinemaF && !cine.attiva;
    nemici.aggiorna(s, a, dt, tempo, vista);
    // (18/12, Davide) nella vetrina (menu, hangar, briefing, debriefing, pausa) l'aereo è sempre pulito: niente bombe, razzi o siluri appesi
    ordigni.aggiorna(s, dt, vista.perPixel, vetrinaStato.attiva);
    colpiEdifici(s);
    guerra.userData.aggiorna(tempo, dt, camera);
    traffico.userData.aggiorna(tempo);
    rottami.aggiorna(rottamiAccesi ? s : null, dt, camera, risparmio);
    isole.userData.aggiorna(camera.position);
    // con la camera intera: si disegnano solo le piante dentro l'inquadratura
    piante.userData.aggiorna(camera);
    sottobosco.userData.aggiorna(camera);
    // il vento delle piante a ciuffi (foglie.js: alberi, cespugli e palme)
    VENTO.tempo.value = tempo;
    // la maglia delle isole vere segue l'errore visto sullo schermo: le servono i pixel veri e la foschia
    rilievi.userData.aggiorna(camera.position, vista.perPixel / dprPieno, scena.fog ? scena.fog.density : 0);

    // i traccianti seguono il potenziamento raggiunto nella simulazione (vedi ARMI e POTENZIAMENTI in sim/volo.js).
    // (4/12 notte, Davide: «facciamo uno sparo carino come era 3-4 versioni fa… torniamo a non far caso alla fisica») Come
    // l'1/12: per ogni colpo due (poi tre) scie gialle sottili e lunghe, una accanto all'altra. In più: ogni scia parte dalla
    // bocca dell'arma, dove si accende il lampo (Davide: «lo sparo esce a metà, ma la fiamma di volata è ai bordi dell'ala»).
    // Il colpo si vede la prima volta già 15-30 m avanti (va a 870 m/s, la simulazione a passi di 1/60 s) e la camera dietro
    // lo vedeva di scorcio verso il centro, a metà ala. Ora la coda della scia non sta mai dietro le bocche: finché il colpo
    // è vicino la scia va dalla bocca (lì, in questo istante) fino al colpo.
    // (4/12 notte, Davide: «il fuoco che parte da sinistra è deviato verso destra e poi torna dritto») Prima il disegno
    // spostava il colpo dalla bocca verso il centro solo per i primi 250 m, poi lo lasciava andare dritto: una linea
    // spezzata, e ogni scia restava parallela al muso mentre la raffica andava di sbieco (a denti di sega). Ora ogni colpo
    // corre su UNA retta: dalla bocca al punto del collimatore (sulla linea del muso, alla distanza del bersaglio come il
    // collimatore, 300 m se non c'è niente), e oltre continua dritto. Lo spostamento rispetto alla simulazione cresce in
    // modo lineare con la strada fatta (una retta più una retta è una retta) e la scia è stesa lungo quella stessa retta.
    // La simulazione decide i colpi andati a segno come sempre: dove il collimatore guarda la differenza è di 2,6 m al più.
    // (5/12, Davide: «devono partire da dove sono esattamente i cannoncini») La bocca è la canna vera del modello: due per
    // ala, i colpi di un'ala escono a turno dall'una e dall'altra (cannaDopo), ognuno con la sua retta fino al collimatore
    // Disegnati dove sono in questo istante, non al passo dopo: l'aereo si disegna tra due passi (`a`)
    // (regole 35) il nastro scelto nell'hangar: «no tracers» non disegna scie (restano lampo e colpi a segno), «all tracers»
    // le fa più larghe e lunghe, l'incendiario le tinge d'arancio
    const nastro = s.nastro || 'std';
    const base = ARMI[Math.min(ARMI.length - 1, s.armi || 0)];
    const arma0 = nastro === 'tracer' ? { ...base, pixel: base.pixel * 1.35, lungo: base.lungo * 1.4, scie: base.scie + 1 }
      : nastro === 'api' ? { ...base, colori: ['#ffc27a', '#ffb066'] } : base;
    // (18/12, Davide: «gli spari devono essere più fighi») nel trailer ogni colpo lascia tre scie, più larghe e più lunghe
    const arma = cinemaF ? { ...arma0, pixel: arma0.pixel * 1.5, lungo: arma0.lungo * 1.35, scie: Math.max(3, arma0.scie) } : arma0;
    const cp = camera.position;
    for (let i = 0; i < 4; i++) boccaMondo[i].copy(bocche[i].position).applyQuaternion(aereo.gruppo.quaternion).add(p);
    let n = 0, mira = 0, lampiMitr = 0;
    for (const c of s.colpi) {
      if (nastro === 'stealth') break;
      if (n + arma.scie > MAXT) break;
      const indietro = (1 - a) / 60;
      const volo = Math.max(0, (s.passo - (c.fine - REGOLE.vitaColpo) + a) / 60);   // secondi da quando è partito
      const vel = Math.hypot(c.vx, c.vy, c.vz), corsa = vel * volo;
      // dove sta il colpo della simulazione in questo istante
      const hx = c.x - c.vx * indietro, hy = c.y - c.vy * indietro, hz = c.z - c.vz * indietro;
      let t = tracce.get(c);
      // (126) il colpo di un mitragliere (`c.mitr`: il posto, sim/mitraglieri.js): parte dalla torretta, dalla coda o dal finestrino e va dritto
      // sulla sua retta, senza le bocche delle ali né il punto del collimatore. Un lampo alla canna ogni due colpi
      const mit = c.mitr > 0;
      if (!t && mit) {
        t = { ox: 0, oy: 0, oz: 0, kx: 0, ky: 0, kz: 0, bocca: -1 }; tracce.set(c, t);
        if (!cine.attiva && vv !== VISTA.mitragliere && (++lampiMitr & 1)) effetti.bocca(hx, hy, hz);
      }
      if (!t) {
        // la prima volta che si vede (di solito al passo dello sparo): quanto è fuori dalla linea del muso il colpo della
        // simulazione (Ls, l'ala da cui è partito) e quanto la bocca disegnata (Mb). La retta disegnata parte da Mb e
        // arriva sulla linea del muso a `mira` metri: spostamento = (Mb − Ls) − Mb × corsa / mira
        if (!mira) {
          const bers = nemici.bersaglio();
          mira = THREE.MathUtils.clamp(bers ? bers.dist : s.miraD > 0 ? s.miraD : 300, MIRA_MIN, 1500);
        }
        const wx = hx - p.x, wy = hy - p.y, wz = hz - p.z, wf = wx * F.x + wy * F.y + wz * F.z;
        const lsx = wx - F.x * wf, lsy = wy - F.y * wf, lsz = wz - F.z * wf;
        // (5/12) l'ala dal lato del colpo della simulazione, poi a turno la canna interna o quella esterna di quell'ala
        const R = tmp.w.set(1, 0, 0).applyQuaternion(q0);
        const lato = (lsx * R.x + lsy * R.y + lsz * R.z) > 0 ? 1 : 0;
        const bocca = lato * 2 + cannaDopo[lato];
        cannaDopo[lato] ^= 1;
        const M = boccaMondo[bocca];
        const mx = M.x - p.x, my = M.y - p.y, mz = M.z - p.z, mf = mx * F.x + my * F.y + mz * F.z;
        const mbx = mx - F.x * mf, mby = my - F.y * mf, mbz = mz - F.z * mf;
        t = { ox: mbx - lsx, oy: mby - lsy, oz: mbz - lsz, kx: -mbx / mira, ky: -mby / mira, kz: -mbz / mira, bocca };
        tracce.set(c, t);
        // (17/12) un soffio di fumo chiaro alla bocca, fermo nell'aria (la scia di polvere da sparo): uno ogni tre colpi circa
        if (Math.random() < 0.34 && !cine.attiva) effetti.fumo.lancia(M.x, M.y, M.z, (Math.random() - 0.5) * 0.8, 0.5 + Math.random() * 0.5, (Math.random() - 0.5) * 0.8, 0.25, 1.3, 0.7 + Math.random() * 0.4, effetti.COL.fumoChiaro, effetti.COL.bianco, 0.32, 0, 1.2);
        // (18/12) nel trailer anche i bossoli: ottone che esce sotto l'ala, resta indietro nell'aria e cade
        if (cinemaF && !cine.attiva) {
          const v = (s.vel || 100) * 0.5, lat = lato ? 1 : -1;
          effetti.bossolo(M.x, M.y - 0.3, M.z, F.x * v + R.x * lat * (1 + Math.random() * 3), F.y * v - 1 - Math.random() * 2.5, F.z * v + R.z * lat * (1 + Math.random() * 3));
        }
        lampoCanna = bocca;   // il lampo sicuro sulla canna da cui è appena uscito il colpo (sparo() cambia ala e basta)
      }
      // la testa: sulla retta disegnata
      const x = hx + t.ox + t.kx * corsa, y = hy + t.oy + t.ky * corsa, z = hz + t.oz + t.kz * corsa;
      // la coda: arma.lungo metri dietro la testa sulla stessa retta, ma se cadrebbe dietro la bocca dell'arma (colpo
      // appena sparato) è la bocca
      const B = mit ? null : boccaMondo[t.bocca];
      if (!mit && (x - B.x) * F.x + (y - B.y) * F.y + (z - B.z) * F.z < 0.5) continue;   // la testa non è ancora uscita dalla bocca
      let ax = c.vx / vel + t.kx, ay = c.vy / vel + t.ky, az = c.vz / vel + t.kz;
      const al = Math.hypot(ax, ay, az); ax /= al; ay /= al; az /= al;
      const lunga = mit ? Math.min(arma.lungo, corsa) : arma.lungo;   // (126) un colpo appena nato non ha una scia dietro la torretta
      let qx = x - ax * lunga, qy = y - ay * lunga, qz = z - az * lunga;
      if (!mit && (qx - B.x) * F.x + (qy - B.y) * F.y + (qz - B.z) * F.z < 0) { qx = B.x; qy = B.y; qz = B.z; }
      const dx = x - qx, dy = y - qy, dz = z - qz, lungo = Math.hypot(dx, dy, dz);
      if (lungo < 0.5) continue;
      const largo = stendiScia(tmp.m, x, y, z, dx, dy, dz, cp, vista.perPixel, arma.pixel, arma.minimo, lungo);
      // le scie parallele (due o tre per colpo) si spostano di lato, verso la camera
      const A = scia.asse, L = scia.lato;
      for (let k = 0; k < arma.scie; k++) {
        const off = (k - (arma.scie - 1) / 2) * Math.max(0.5, largo * 1.2);
        tmp.m.setPosition(x - A.x * lungo / 2 + L.x * off, y - A.y * lungo / 2 + L.y * off, z - A.z * lungo / 2 + L.z * off);
        // il colore gira con il colpo (fine è diverso per ogni colpo) e con la scia della coppia
        const tinta = arma.colori[(Math.floor(c.fine / 5) + k) % arma.colori.length];
        colpi.setMatrixAt(n, tmp.m); colpi.setColorAt(n, colArma.set(tinta)); n++;
      }
    }
    colpi.count = n; colpi.visible = n > 0;   // niente chiamata di disegno a vuoto
    colpi.instanceMatrix.needsUpdate = true;
    if (colpi.instanceColor) colpi.instanceColor.needsUpdate = true;

    // il vulcano fuma sempre: un pennacchio piegato dal vento degli alisei (da nord-est verso sud-ovest: x meno, z più).
    // (2/12) Prima gli sbuffi salivano di 90 m allargandosi fino a 140 m di raggio: una palla grigia sulla cima. Ora
    // partono già spinti sottovento, rallentano piano e restano stretti (raggio 30-150 m): in 22 s il pennacchio sale
    // di 270 m e si allunga per 400 m. Stesse particelle vive di prima (4 al secondo per 22 s, prima 5 per 18): non
    // ruba fumo alle esplosioni.
    if (bocca) {
      fumataTra -= dt;
      if (fumataTra <= 0) {
        fumataTra = 0.25;
        const spinta = 20 + Math.random() * 4;
        effetti.fumo.lancia(bocca.x + (Math.random() - 0.5) * 30, bocca.y, bocca.z + (Math.random() - 0.5) * 30,
          -0.6 * spinta + (Math.random() - 0.5) * 3, 13 + Math.random() * 3, 0.8 * spinta + (Math.random() - 0.5) * 3, 30, 150, 22,
          effetti.COL.fumoGrigio, effetti.COL.fumoChiaro, 0.65, -0.1, 0.02);
      }
    }
    condensaGiocatore(tempo, fermo);
    // (16/12) danni del proprio aereo: fori (solo dove l'aereo si vede), olio sul parabrezza (solo dalla cabina)
    if (s.ala) { foriMiei.aggiorna(s, attuale, aereo.gruppo.visible); if (olio) olio.aggiorna(fermo || vetrinaStato.attiva || cine.attiva ? 100 : s.salute, tempo, vv.senzaAereo ? 0.95 : 0, s.colpiPresi || 0); }   // l'olio è sul parabrezza: solo dalla cabina
    // (regole 56) il vento sull'aria: quello della partita se c'è, se no gli alisei da nord-est (la direzione del pennacchio del
    // vulcano). Nel trailer e nei filmati resta fermo: il loro fumo si piega già per conto suo (effetti.rogoCinema)
    if (s.vento) { VENTO_ARIA.x = s.vento.vx; VENTO_ARIA.z = s.vento.vz; }
    else if (cinemaF) { VENTO_ARIA.x = 0; VENTO_ARIA.z = 0; }
    else { VENTO_ARIA.x = ALISEI.x; VENTO_ARIA.z = ALISEI.z; }
    effetti.aggiorna(dt, vista);
    fx.aggiorna(dt);
    // (10/12) in vetrina niente righe del vento: l'aereo del menu sta fermo nel cielo, le righe che passano sembravano graffi
    vento.aggiorna(dt, cine.attiva ? cine.vento : fermo || vetrinaStato.attiva || !vv.vento ? 0 : s.vel, tempo);
    // il trailer: la scia della velocità segue il vento della camera (0 nelle camere ferme; spenta fuori dal trailer)
    if (cinemaF && schermo && schermo.scia) schermo.scia(cine.attiva ? cine.vento * 0.85 : 0);

    // dentro una nuvola piccola: il vetro si fa bianco per un attimo
    if (nube) {
      let dentro = 0;
      const cx = camera.position.x, cy = camera.position.y, cz = camera.position.z;
      const visibili = nuvole[0].geometry.instanceCount;   // i cumuli grandi tolti per risparmio non si attraversano
      const fine = presenzaMezzo > 0.5 ? ciuffi.length : ciuffiPiccoli * 4;   // quelle in mezzo solo quando ci sono
      if (nuvoleVere) dentro = nuvoleVere.dentro(cx, cy, cz);
      else if (cy < 1400) for (let i = 0; i < fine; i += 4) {
        if (i / 4 >= visibili && i / 4 < ciuffiGrandi) continue;
        const dx = ciuffi[i] - cx, dy = ciuffi[i + 1] - cy, dz = ciuffi[i + 2] - cz, r = ciuffi[i + 3];
        const d2 = dx * dx + dy * dy + dz * dz;
        if (d2 < r * r) { const f = 1 - Math.sqrt(d2) / r; if (f > dentro) dentro = f; }
      }
      nebbiaNube += (Math.min(0.85, dentro * 1.6) - nebbiaNube) * (1 - Math.exp(-dt * 6));
      const o = nebbiaNube < 0.01 ? '0' : nebbiaNube.toFixed(2);
      if (o !== ultimaNube) { nube.style.opacity = o; ultimaNube = o; }
      // (16/12) dentro la nuvola anche il mondo si fa latte: la nebbia si infittisce e vira al bianco-grigio (il meteo la
      // riscrive a ogni fotogramma, quindi si somma qui e non si accumula). Il mare e le isole sotto spariscono nel bianco
      if (nebbiaNube > 0.02) {
        scena.fog.density = comuni.nebbiaDens.value = scena.fog.density + nebbiaNube * LATTE_DENS;
        scena.fog.color.lerp(LATTE, nebbiaNube * LATTE_MESCOLA); foschia.lerp(LATTE, nebbiaNube * LATTE_MESCOLA);
      }
    }

    // in risparmio l'ombra si ridisegna a fotogrammi alterni (ogni tre al livello più basso)
    if (q.ombre && risparmio) renderer.shadowMap.needsUpdate = contaOmbra++ % (risparmio >= 3 ? 3 : 2) === 0;
    // (16/12 sera, 18/12) i segni 3D della scuola di volo stanno nella scena, davanti al muso e oltre l'aereo in profondità
    // (scuola-segni.js): si mettono PRIMA di disegnare; lo stencil dell'aereo li tiene sotto di lui
    if (datiSegni) {
      segni3d = segni3d || creaSegni(scena, camera);
      const cv = renderer.domElement;
      segni3d.aggiorna(datiSegni, { aereo: aereo.gruppo, visibile: aereo.gruppo.visible }, cv.clientWidth || innerWidth, cv.clientHeight || innerHeight, tempo, dt, lampoSegni);
    } else if (segni3d) segni3d.nascondi();
    if (schermo && schermo.calore) {   // l'aria che trema sopra fuochi e scoppi vicini (max 4, i più vicini davanti alla camera)
      const lista = [];
      if (!cine.attiva) for (const c of effetti.caldi) {
        if (lista.length >= 4) break;
        puntoCaldo.set(c.x, c.y, c.z).sub(camera.position);
        const dist = puntoCaldo.length();
        if (dist > 450 || dist < 5) continue;
        puntoCaldo.set(c.x, c.y, c.z).project(camera);
        if (puntoCaldo.z > 1 || Math.abs(puntoCaldo.x) > 1.3 || Math.abs(puntoCaldo.y) > 1.3) continue;
        const r = Math.min(0.5, c.r / (dist * Math.tan(camera.fov * Math.PI / 360) * 2));
        lista.push({ x: puntoCaldo.x * 0.5 + 0.5, y: puntoCaldo.y * 0.5 + 0.5, r, f: Math.min(1, 1.2 - c.t / c.vita) * Math.min(1, 150 / dist) });
      }
      schermo.calore(lista);
    }
    if (schermo) schermo.disegna(dt); else renderer.render(scena, camera);
  }
  // i segni della scuola (sim/scuola.js: segniScuola) da disegnare in questo fotogramma, o null; `lampo`: il passo è appena finito
  let datiSegni = null, lampoSegni = false, segni3d = null;
  function segniScuola(dati, lampo = false) { datiSegni = dati; lampoSegni = lampo; }

  // punto dello schermo (0..1) di un punto del mondo, per il mirino e le frecce
  function proietta(x, y, z) {
    const v = tmp.v.set(x, y, z).project(camera);
    const davanti = tmp.mira.set(x, y, z).sub(camera.position).dot(camera.getWorldDirection(tmp.w)) > 0;
    return { x: (v.x + 1) / 2, y: (1 - v.y) / 2, davanti };
  }

  // l'immagine 2D della visuale COCKPIT (grafica/cabine.js): il nome dell'aereo che si pilota, o null fuori dalla cabina
  // e nella vetrina del menu. hud.js la disegna in basso, sotto la lastra del mirino. Col Wildcat di ripiego (nessun
  // modello caricato) quella del primo aereo (il P-51D)
  function cabina2d() {
    if (vv !== VISTA.cabina || vetrinaStato.attiva || cine.attiva) return null;
    return attuale || PRIMO;
  }

  // lo schianto del giocatore: a terra scoppia, in mare (2/12) acqua e niente fuoco, spinta nel verso in cui andava
  function schianto(pos) {
    const inMare = quotaSuolo(partita.terreno, pos[0], pos[2]) < 0.3;
    rottami.schianto(pos, partita.dir, partita.vel, inMare);
    if (inMare) { const d = partita.dir || [0, 0, -1]; effetti.tuffo(pos[0], pos[2], 1.2, d[0], d[2]); return; }
    effetti.esplodi(pos[0], Math.max(pos[1], 1), pos[2], 2, true);
  }
  function info() { return { chiamate: renderer.info.render.calls, triangoli: renderer.info.render.triangles, sbuffi: nemici.sbuffi(), gocce: meteo.gocce(), segniScuola: segni3d ? segni3d.misura() : null }; }
  function pixel(dpr) { renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, dpr)); }
  // semeMeteo: il cielo di questo volo; prova: { livello, ora } fissati da ?meteo= e ?ora= (vedi main.js)
  function reimposta(nuova, semeMeteo = 1, prova) {
    partita = nuova;
    rottami.svuota(nuova.terreno.seme !== semeTerra);
    fx.svuota();
    if (nuova.terreno.seme !== semeTerra) { costruisciTerra(nuova); nitide(terra); nitide(mare); }
    else { edifici.userData.ripristina(); guerra.userData.svuota(); }
    meteo.reimposta(semeMeteo, prova);
    meteo.impostaCelle(nuova.tempesta);   // (regole 136) le celle di temporale della missione, se ne ha
    fari.reimposta(nuova);
    nemici.reimposta(nuova);
    ordigni.svuota();
    cam.pronta = false; passa.pronto = false;
    camera.fov = fovVista(); camera.updateProjectionMatrix();   // il Dogfight ha un campo un po' più stretto
  }

  // Risparmio (0–3), deciso da main.js quando il telefono non tiene i 30 fotogrammi al secondo: toglie prima quello che
  // si nota meno. 1: ombre ridisegnate a fotogrammi alterni, meno gocce · 2: ombre a metà risoluzione, meno cumuli
  // lontani (sono tanti quadrati trasparenti uno sull'altro) · 3: ombre ogni tre fotogrammi, ancora meno gocce e nuvole.
  let risparmio = 0, contaOmbra = 0;
  const cumuliTot = nuvole.map(n => n.geometry.instanceCount);
  function risparmia(n) {
    risparmio = Math.max(0, Math.min(3, n | 0));
    meteo.risparmia(risparmio);
    if (schermo) {
      schermo.accendi(risparmio < 3);   // all'ultimo gradino niente post-produzione
      // e senza post-produzione niente luce sopra il bianco: fuoco e traccianti si taglierebbero al bianco
      accendiLume(risparmio < 3 ? lume : 1);
    }
    if (nuvoleVere) nuvoleVere.risparmia(risparmio);
    else {
      nuvole[0].geometry.instanceCount = Math.round(cumuliTot[0] * [1, 1, 0.6, 0.45][risparmio]);
      nuvole[1].geometry.instanceCount = Math.round(cumuliTot[1] * [1, 1, 1, 0.7][risparmio]);
      nuvole[2].geometry.instanceCount = Math.round(cumuliTot[2] * [1, 1, 0.8, 0.6][risparmio]);
    }
    if (q.ombre) {
      const lato = risparmio >= 2 ? q.ombre / 2 : q.ombre;
      if (sole.shadow.mapSize.x !== lato) {
        sole.shadow.mapSize.set(lato, lato);
        if (sole.shadow.map) { sole.shadow.map.dispose(); sole.shadow.map = null; }
        latoOmbra = -1;   // il riquadro si rifà con i texel nuovi
      }
      renderer.shadowMap.autoUpdate = risparmio === 0;
      renderer.shadowMap.needsUpdate = true;
    }
  }

  // costruisce in anticipo il mondo di un'altra partita (isole, basi, piante, fondale) e lo manda alla scheda video
  // (shader e texture), così al via lo scambio è immediato. Tiene un solo mondo pronto alla volta.
  function prepara(p) {
    const seme = p.terreno.seme;
    if (seme === semeTerra || (pronta && pronta.seme === seme)) return;
    if (pronta) { butta(pronta.terra); if (pronta.fondale) pronta.fondale.texture.dispose(); }
    pronta = montaTerra(p);
    pronta.fondale = mare.userData.prepara(p.terreno);
    nitide(pronta.terra);
    renderer.initTexture(pronta.fondale.texture);
    pronta.terra.traverse(o => { for (const m of [].concat(o.material || [])) if (m.map) renderer.initTexture(m.map); });
    // gli shader: compilati ora con le luci della scena vera (il gruppo resta fuori scena e non si vede)
    scena.add(pronta.terra);
    try { compila(); } finally { scena.remove(pronta.terra); }
  }

  // compila i programmi di tutto quello che sta in scena, anche le cose nascoste, con lo stesso stato del disegno vero.
  // (27/11) Con la post-produzione accesa la scena si disegna in un'immagine intermedia (senza curva di tono, colori
  // lineari) e three le dà programmi diversi da quelli per lo schermo: compilando verso lo schermo si preparavano quelli
  // sbagliati. Si compila quindi verso un'immagine finta 1×1 dello stesso tipo. In parallelo dove la scheda lo permette
  let finta = null;
  function compila() {
    const prima = renderer.getRenderTarget();
    if (schermo && schermo.acceso()) renderer.setRenderTarget(finta || (finta = new THREE.WebGLRenderTarget(1, 1, { type: THREE.HalfFloatType })));
    try { return renderer.compileAsync(scena, camera).catch(e => console.warn('compilazione:', e)); } finally { renderer.setRenderTarget(prima); }
  }

  // (15/12) il via del trailer (apertura.js, mentre resta ferma la sua prima immagine): le texture che il trailer userà
  // salgono alla scheda video e i programmi si compilano. Prima salivano quando un oggetto si vedeva la prima volta: col
  // primo fotogramma (~150 MB e 5 programmi, lo scatto al via) e con la prima vista dall'alto a 12 s (~110 MB).
  // Non tutte quelle della scena: tutte insieme erano ~50 MB in più di memoria per aerei che il trailer non mostra mai
  // (misura del 15/12, oltre il +15% di REGOLE-GRAFICA). Salgono quelle degli oggetti visibili (anche se ora fuori
  // inquadratura) e quelle degli oggetti nascosti che il trailer mostrerà (nemici.perTrailer: le sue navi e i suoi aerei).
  // Prima si aspetta la portaerei del trailer se sta arrivando, al più ATTESA_EROE (dopo arriva da sola, come prima),
  // e due fotogrammi, perché le navi e gli aerei visibili siano già quelli del trailer e non quelli del menu
  const ATTESA_EROE = 1200;
  function preparaTrailer() {
    const eroe = nemici.attesaEroe();
    const pronti = Promise.all([
      eroe ? Promise.race([eroe, new Promise(r => setTimeout(r, ATTESA_EROE))]).catch(() => {}) : null,
      new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))),
    ]);
    return Promise.all([compila(), pronti.then(() => {
      const viste = new Set();
      const su = t => {
        if (!t || !t.isTexture || viste.has(t) || t.isRenderTargetTexture || !(t.version > 0)) return;
        viste.add(t); renderer.initTexture(t);
      };
      const vesti = o => {
        for (const m of [].concat(o.material || [])) {
          for (const k in m) su(m[k]);
          if (m.uniforms) for (const k in m.uniforms) su(m.uniforms[k] && m.uniforms[k].value);
        }
      };
      scena.traverseVisible(vesti);
      for (const o of nemici.perTrailer()) o.traverse(vesti);
      return compila();   // quel che è arrivato intanto (la portaerei del trailer)
    })]);
  }

  // ---- edifici colpiti dai colpi del giocatore (Davide 23/11: «se sparo sugli edifici devono poter essere distrutti») ----
  // Solo grafica, come gli edifici: si guarda il tratto fatto da ogni colpo dall'ultimo fotogramma e si conta il danno
  // all'edificio che attraversa. Il colpo nella simulazione va avanti (lì gli edifici non ci sono): niente cambia
  // nella partita né nel replay. Abbattuto, l'edificio crolla in macerie nere, esplode e brucia.
  const visti = new WeakMap();
  function colpiEdifici(s) {
    const lista = edifici && edifici.userData.edifici;
    if (!lista || !s.colpi.length) return;
    for (const c of s.colpi) {
      let da = visti.get(c);
      if (da === 0) continue;                                   // ha già colpito un edificio
      if (!da) da = [c.x - c.vx / 60, c.y - c.vy / 60, c.z - c.vz / 60];
      const ex = c.x - da[0], ey = c.y - da[1], ez = c.z - da[2], ll = ex * ex + ez * ez || 1;
      let preso = null;
      if (Math.min(da[1], c.y) < 70) for (const e of lista) {
        if (e.giu) continue;
        const ox = e.x - da[0], oz = e.z - da[2];
        if (Math.abs(ox) > 120 || Math.abs(oz) > 120) continue;
        const u = Math.max(0, Math.min(1, (ox * ex + oz * ez) / ll));
        const qx = ox - ex * u, qz = oz - ez * u;
        if (qx * qx + qz * qz > e.r * e.r) continue;
        const y = da[1] + ey * u;
        if (y < e.y - 1 || y > e.y + e.h + 1) continue;
        preso = e; break;
      }
      if (!preso) { visti.set(c, [c.x, c.y, c.z]); continue; }
      visti.set(c, 0);
      preso.danno = (preso.danno || 0) + c.danno;
      effetti.colpo(c.x, Math.max(preso.y + 1, Math.min(c.y, preso.y + preso.h)), c.z, 'suolo');
      s.eventi.push('centro');
      if (preso.danno >= preso.vita) {
        edifici.userData.crolla(preso);
        guerra.userData.bruciato(preso);
        if (rottamiAccesi) rottami.crollo(preso);
        nemici.lampi([{ tipo: 'esplosione', x: preso.x, y: preso.y + 2, z: preso.z }]);
        if (preso.carburante) { preso.fuoco0 = performance.now(); depositiBrucia.push(preso); effetti.deposito(preso.x, preso.y, preso.z, Math.max(1, preso.r / 6)); }
        if (preso.r > 12) nemici.lampi([{ tipo: 'esplosione', x: preso.x + preso.r * 0.4, y: preso.y + 4, z: preso.z - preso.r * 0.3 }]);
        s.eventi.push('distrutto');
      }
    }
  }

  // le bombe dei bombardieri (24/11): gli edifici entro 30 m dallo scoppio crollano, con la loro esplosione
  function lampi(lista) {
    const tutti = edifici && edifici.userData.edifici;
    if (tutti) for (const l of lista) {
      if (l.tipo !== 'bomba') continue;
      for (const e of tutti) {
        if (e.giu || Math.abs(e.x - l.x) > 30 + e.r || Math.abs(e.z - l.z) > 30 + e.r) continue;
        edifici.userData.crolla(e);
        guerra.userData.bruciato(e);
        if (rottamiAccesi) rottami.crollo(e);
        lista.push({ tipo: 'esplosione', x: e.x, y: e.y + 3, z: e.z });
        if (e.carburante) effetti.deposito(e.x, e.y, e.z, Math.max(1, e.r / 6));
      }
    }
    for (const l of lista) if (l.tipo === 'bomba') guerra.userData.cratere(l.x, l.z);
    ordigni.lampi(lista);
    nemici.lampi(lista);
  }

  // effetti chiesti da main.js (k = forza scelta nelle opzioni, 0 = spenta)
  // (5/12) solo il lampo: sparare non fa più tremare la camera (Davide: solo contraerea e colpi presi)
  function sparo() {
    lampoFino = ultimoTempo + 0.07; lampoCanna ^= 2;   // (17/12) 70 ms: a 60 fps sono quattro fotogrammi, non due
  }
  // quanto trema lo schermo visto da dietro agli scoppi: 1 piena, 0 spenta (la scelta nelle opzioni, scossa piena, ridotta o spenta)
  function vibrazione(k) { vibK = Math.max(0, k); }
  // l'aiuto alla mira scelto nelle impostazioni (D9, 15/12): 'facile' linee guida, 'medio' solo il rombo, 'difficile' niente
  // (lo leggono i segni sopra i bersagli, grafica/segni.js)
  function aiuto(livello) { vista.aiuto = livello; }
  // scuoti(f, tetto): aggiunge f al trauma senza portarlo oltre tetto (uno scossone già più forte non si abbassa)
  function scuoti(f, tetto = 1) { trauma = Math.max(trauma, Math.min(tetto, trauma + f)); }
  // scossaScoppio(f, tetto, fAltre, tettoAltre): uno scoppio vicino. Visto da dietro scuote lo schermo attorno all'aereo fermo
  // (scoppio, vedi vibraAereo); dalle altre viste, attaccate all'aereo, la scossa di sempre (scuoti, con fAltre e tettoAltre)
  function scossaScoppio(f, tetto = 1, fAltre = 0, tettoAltre = 1) {
    if (vv === VISTA.dietro) scoppioMira = Math.max(scoppioMira, Math.min(tetto, scoppioMira + f));
    else scuoti(fAltre, tettoAltre);
  }
  // vistaInfo(nome): { nome, titolo, mirino, lente } della visuale (di quella in uso senza nome)
  return { misura, disegna, proietta, segniScuola, cabina2d, schianto, info, pixel, reimposta, prepara, risparmia, risparmio: () => risparmio, cambiaVisuale,
    bordi: () => (schermo ? (schermo.acceso() ? schermo.bordi : 'spento') : (q.antialias ? 'msaa' : 'nessuno')), visuale: () => visuale,
    guardaDietro, guardaIndietro: () => sguardo,
    // la vetrina del menu: vetrina(x, y) la accende, vetrina(null) la spegne (vedi sopra)
    vetrina, vetrinaGiro, vetrinaOrbita, vetrinaAngolo: () => vetrinaStato.angolo - VETRINA.angolo,
    // (18/12) l'hangar come scena 3D vera: hangar(true) ci mette dentro l'aereo scelto, hangar(false) torna al mondo; dentro() dice se è aperto
    hangar: hangarAcceso, hangarDentro: () => hangar.on, hangarScena: () => hangar.h && hangar.h.scena,
    // (18/12) il carico scelto nell'hangar delle armi, appeso mentre si sceglie ({b, g, r}); null = aereo pulito
    vetrinaCarico: o => ordigni.anteprimaCarico(o),
    // (9/12) la cinepresa delle riprese (apertura/regia.js): cinepresa({ pos, mira, su, fov, scossa, vento }) la accende o la
    // sposta, cinepresa(null) la spegne; effetti: le particelle (scie di vapore, fumo) per chi gira le scene; sole: la
    // direzione del sole adesso (il meteo la muove con l'ora)
    cinepresa, inCinepresa: () => cine.attiva, effetti: () => effetti, sole: () => SOLE, cinema,
    // (15/12) il trailer partirà: scaldaTrailer() scarica già i file della sua portaerei; preparaTrailer() al suo via
    scaldaTrailer: () => nemici.scaldaEroe(), preparaTrailer,
    // (10/12) i rottami di Jolt: caricaRottami() scarica la fisica (main.js, dopo il trailer o al primo volo)
    caricaRottami: () => rottami.carica(), rottami: () => rottami,
    // (12/12) Effekseer: caricaFx() scarica il motore e gli effetti (main.js, in parallelo al caricamento del gioco)
    caricaFx: () => fx.carica(), fx: () => fx,
    // (6/12) ciò che sta sopra la scena e copre il sole per i riflessi (grafica/lente.js, copertura): f(x, y) o null
    coperturaSole: f => { soleLente.copertura = f; },
    // si compie quando il P-51D del giocatore è in scena (o quando, non arrivato, c'è il ripiego): il via lo aspetta
    aereoPronto,
    piantePronte,
    nuvolePronte,
    cambiaAereo, impostaLivrea, mostraBacheca,
    // quale aereo è in scena adesso ('f4u', 'p51'...) o null se nessun modello è arrivato (resta il Wildcat di ripiego): il trailer parte solo col Corsair
    aereoAttuale: () => attuale,
    viste: VISTE, vistaInfo: nome => (VISTA[nome] || vv).info, renderer, grafo: scena, camera, lampi, sparo, scuoti, scossaScoppio, vibrazione, aiuto,
    // il bersaglio principale ({ dist, L, dentro, tipo, x, y, z } o null) e la vista dell'ultimo fotogramma (vedi disegna)
    bersaglio: () => nemici.bersaglio(), tipoNemico: a => nemici.tipoNemico(a), vista: () => vista,
    // a che altezza dello schermo (0 in alto, 1 in basso) sta l'origine del proprio aereo visto da dietro in volo dritto:
    // la camera lo tiene lì (vedi CHASE_ARENA), la HUD ci tiene le frecce e i nomi lontani
    altezzaAereo: () => (partita.arena ? CHASE_ARENA : CHASE_LIBERO).altezza,
    // quanto è grande il proprio aereo visto da dietro rispetto alle zone che la HUD gli lascia libere (1 = come il 3/12)
    scalaAereo: () => scalaChase,
    // l'elenco dei segnali della radio (hud.js): gli anelli sullo schermo li disegnano i segni, sotto lo stencil
    segnali: elenco => nemici.segnali(elenco),
    nascondiLso: si => lso.nascondi && lso.nascondi(si),
    navettaLso: (a, d, k) => lso.navetta && lso.navetta(a, d, k),
    meteo: () => meteo.stato(), tuono: () => meteo.tuono(partita.passo / 60), impostaMeteo: (seme, prova) => meteo.reimposta(seme, prova), fulmineOra: meteo.fulmineOra };
}

// ---------------------------------------------------------------- cielo

function creaCielo() {
  const mat = new THREE.ShaderMaterial({
    uniforms: {
      zenit: { value: new THREE.Color(COL.zenit) }, cielo: { value: new THREE.Color(COL.cielo) },
      orizzonte: { value: new THREE.Color(COL.foschia) }, soleDir: { value: SOLE }, soleCol: { value: new THREE.Color(COL.sole) },
      notte: { value: 0 },   // 0 di giorno, 1 di notte: le stelle (grafica/meteo.js)
    },
    vertexShader: `varying vec3 vDir; void main() { vDir = position; vec4 p = projectionMatrix * modelViewMatrix * vec4(position, 1.0); gl_Position = p.xyww; }`,
    fragmentShader: `
      uniform vec3 zenit, cielo, orizzonte, soleDir, soleCol; uniform float notte; varying vec3 vDir;
      float caso3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
      void main() {
        vec3 d = normalize(vDir);
        float h = max(d.y, 0.0);
        vec3 c = mix(orizzonte, cielo, smoothstep(0.0, 0.18, h));
        c = mix(c, zenit, smoothstep(0.15, 0.9, h));
        float s = max(dot(d, soleDir), 0.0);
        c += soleCol * (pow(s, 6.0) * ${ALONE_SOLE.largo.toFixed(2)} + pow(s, 90.0) * ${ALONE_SOLE.stretto.toFixed(2)});
        c = min(c, vec3(${TETTO_ALONE}));   // sotto il bianco: il bagliore parte solo dal disco
        c += soleCol * pow(s, 1800.0) * 6.0;
        c += soleCol * smoothstep(0.99975, 0.99985, s) * notte * 2.5;   // il disco della luna
        if (notte > 0.01 && d.y > 0.02) {
          // stelle: una per cella di cielo, quelle poche più luminose; sfumano verso l'orizzonte
          vec3 q = d * 140.0, f = floor(q);
          float h = caso3(f), r = length(fract(q) - 0.5 - (vec3(caso3(f + 7.1), caso3(f + 3.7), caso3(f + 1.3)) - 0.5) * 0.5);
          c += vec3(0.85, 0.9, 1.0) * step(0.975, h) * smoothstep(0.16, 0.0, r) * (0.35 + 0.65 * (h - 0.975) * 40.0) * notte * smoothstep(0.02, 0.3, d.y);
        }
        gl_FragColor = vec4(c, 1.0);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }`,
    side: THREE.BackSide, depthWrite: false, fog: false,
    // (5/12) il cielo si disegna DOPO tutto il resto di solido e dopo il mare, come lo «skybox» dei motori: è sul piano
    // più lontano (xyww), quindi dove c'è già qualcosa la profondità lo scarta prima dello shader; dove c'è il mare lo
    // scarta lo stencil (il mare segna STENCIL_MARE, vedi grafica/mare.js). Prima si colorava tutto lo schermo e poi
    // mare e isole ci passavano sopra: sopra il mare aperto l'84% dei pixel del cielo era lavoro buttato (audit 5/12)
    stencilWrite: true, stencilWriteMask: 0, stencilRef: 0, stencilFuncMask: STENCIL_MARE, stencilFunc: THREE.EqualStencilFunc,
    stencilFail: THREE.KeepStencilOp, stencilZFail: THREE.KeepStencilOp, stencilZPass: THREE.KeepStencilOp,
  });
  const m = new THREE.Mesh(new THREE.SphereGeometry(20000, 32, 16), mat);
  m.renderOrder = ORDINE_CIELO; m.frustumCulled = false;
  m.onBeforeRender = (r, s, cam) => m.position.copy(cam.position);
  return m;
}

// ---------------------------------------------------------------- mare: in grafica/mare.js

// ---------------------------------------------------------------- isole, piste, edifici e piante: in grafica/terra.js

// ---------------------------------------------------------------- nuvole

// cumuli bassi fatti di ciuffi: ogni ciuffo è un quadrato sempre rivolto alla camera, con una texture morbida disegnata
// al volo. Base piatta tra 600 e 900 m, come i cumuli degli alisei.
function textureCiuffo() {
  const cv = document.createElement('canvas'); cv.width = cv.height = 128;
  const g = cv.getContext('2d');
  const caso = rng(31);
  for (let i = 0; i < 14; i++) {
    const x = 64 + (caso() - 0.5) * 50, y = 64 + (caso() - 0.5) * 40, r = 22 + caso() * 26;
    const gr = g.createRadialGradient(x, y, 0, x, y, r);
    gr.addColorStop(0, 'rgba(255,255,255,0.55)'); gr.addColorStop(0.6, 'rgba(255,255,255,0.25)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = gr; g.fillRect(0, 0, 128, 128);
  }
  const t = new THREE.CanvasTexture(cv);
  return t;
}

// due famiglie di nuvole: i cumuli grandi tutt'intorno (sfondo) e quelle piccole e basse dentro la zona della battaglia,
// che si attraversano (vicino: a quanti metri dalla camera i ciuffi cominciano a svanire)
const NUVOLE_GRANDI = { seme: 9001, dMin: 1500, dMax: 11000, base: [620, 280], largo: [160, 260], alto: [90, 220], ciuffi: [8, 10], r: [55, 85], vicino: [15, 140] };
const NUVOLE_PICCOLE = { seme: 4242, dMin: 0, dMax: 5500, base: [250, 400], largo: [40, 70], alto: [20, 50], ciuffi: [5, 6], r: [25, 30], vicino: [4, 30] };
// la terza, solo nel livello difficile quando il tempo cambia: banchi più grossi tra 450 e 950 m, dove volano gli Zero
// (l'arena del dogfight sta a 700 m, a 2 km dal centro), dentro cui ci si perde di vista. Sono 2 triangoli a ciuffo
const NUVOLE_MEZZO = { seme: 5151, dMin: 0, dMax: 5200, base: [450, 380], largo: [90, 110], alto: [50, 100], ciuffi: [7, 4], r: [45, 35], vicino: [8, 60] };

// elenco: qui si aggiungono i ciuffi (x, y, z, raggio) per sapere quando la camera ci entra
function creaNuvole(quante, comuni, o, elenco) {
  const caso = rng(o.seme);
  const centri = [], misure = [];
  for (let i = 0; i < quante; i++) {
    const ang = caso() * 6.283, d = o.dMin + Math.sqrt(caso()) * (o.dMax - o.dMin);
    const cx = AREA.cx + Math.cos(ang) * d, cz = AREA.cz + Math.sin(ang) * d, base = o.base[0] + caso() * o.base[1];
    const largo = o.largo[0] + caso() * o.largo[1], alto = o.alto[0] + caso() * o.alto[1], ciuffi = o.ciuffi[0] + Math.floor(caso() * o.ciuffi[1]);
    for (let k = 0; k < ciuffi; k++) {
      const u = caso() - 0.5, w = caso() - 0.5, sopra = Math.pow(caso(), 1.4);
      const r = o.r[0] + caso() * o.r[1] * (1 - sopra * 0.4);
      // (3/12) il centro del ciuffo più in basso (0,22 r sopra la base, prima 0,45): il piano della base ne taglia metà e restano cupole
      const x = cx + u * largo * 2, y = base + r * 0.22 + sopra * alto, z = cz + w * largo * 1.6;
      centri.push(x, y, z);
      misure.push(r, sopra, base);
      elenco.push(x, y, z, r * 0.75);
    }
  }
  const quad = new THREE.PlaneGeometry(2, 2);
  const g = new THREE.InstancedBufferGeometry();
  g.setIndex(quad.index); g.setAttribute('position', quad.attributes.position); g.setAttribute('uv', quad.attributes.uv);
  g.setAttribute('centro', new THREE.InstancedBufferAttribute(new Float32Array(centri), 3));
  g.setAttribute('misura', new THREE.InstancedBufferAttribute(new Float32Array(misure), 3));   // raggio, quanto in alto nella nuvola, quota della base
  g.instanceCount = centri.length / 3;
  const mat = new THREE.ShaderMaterial({
    uniforms: { ...comuni, mappa: { value: textureCiuffo() }, soleDir: { value: SOLE },
      chiaro: { value: new THREE.Color('#ffffff') }, ombra: { value: new THREE.Color('#9eabb7') }, presenza: { value: 1 } },
    vertexShader: `
      attribute vec3 centro; attribute vec3 misura;
      varying vec2 vUv; varying float vLuce, vDist, vVicino, vSuBase, vRaggio; varying vec3 vFoschia, vFoschiaCol;
      ${GLSL_NEBBIA}
      void main() {
        vec3 dx = vec3(viewMatrix[0][0], viewMatrix[1][0], viewMatrix[2][0]);
        vec3 dy = vec3(viewMatrix[0][1], viewMatrix[1][1], viewMatrix[2][1]);
        vec3 w = centro + (dx * position.x + dy * position.y) * misura.x;
        vUv = uv;
        // (3/12, Davide: «nuvole con la base piatta») quanto sta sopra la base della sua nuvola: la base è un piano
        // orizzontale e il fragment shader taglia lì, come i cumuli degli alisei
        vSuBase = w.y - misura.z; vRaggio = misura.x;
        // in alto e verso il sole più chiari, alla base grigi
        vLuce = clamp(0.25 + misura.y * 0.75 + (w.y - centro.y) / misura.x * 0.25, 0.0, 1.0);
        vec4 mv = viewMatrix * vec4(w, 1.0);
        vDist = -mv.z;
        // foschia come prima (0,8 della distanza, niente aria più rada salendo: le nuvole hanno la loro misura), col
        // colore del cielo che hanno dietro; ai vertici: su un ciuffo non cambia
        vec3 rel = w - cameraPosition;
        vFoschia = atmQuanta(rel * 0.8, 0.0); vFoschiaCol = atmColore(rel / max(length(rel), 0.001));
        vVicino = smoothstep(${o.vicino[0].toFixed(1)}, ${o.vicino[1].toFixed(1)}, vDist);   // da dentro la nuvola i ciuffi svaniscono invece di coprire tutto
        gl_Position = projectionMatrix * mv;
      }`,
    fragmentShader: `
      uniform sampler2D mappa; uniform vec3 chiaro, ombra; uniform float presenza;
      varying vec2 vUv; varying float vLuce, vDist, vVicino, vSuBase, vRaggio; varying vec3 vFoschia, vFoschiaCol;
      void main() {
        float a = texture2D(mappa, vUv).a * vVicino * presenza;   // presenza: le nuvole in mezzo che compaiono piano
        // la base piatta: sotto il piano della base il ciuffo non c'è, e il taglio è netto (pochi metri di sfumatura)
        a *= smoothstep(0.0, 0.05 * vRaggio + 2.0, vSuBase);
        if (a < 0.01) discard;
        // il fondo grigio-azzurro: più scuro e freddo vicino alla base, schiarisce nel primo terzo di nuvola
        float dalFondo = smoothstep(0.0, 1.3 * vRaggio, vSuBase);
        vec3 c = mix(ombra * 0.82, mix(ombra, chiaro, vLuce), 0.3 + 0.7 * dalFondo);
        gl_FragColor = vec4(mix(c, vFoschiaCol, vFoschia), a);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }`,
    transparent: true, depthWrite: false,
  });
  const m = new THREE.Mesh(g, mat);
  m.frustumCulled = false;
  m.renderOrder = 2;
  return m;
}

// ---------------------------------------------------------------- l'aereo del giocatore

// il proprio aereo scrive 1 nello stencil: i segni sopra i bersagli (grafica/segni.js) non si disegnano dove c'è
// l'aereo, così un rombo dietro l'aereo non gli finisce davanti. Solo le parti piene: i vetri, il disco dell'elica e i
// lampi alle bocche (trasparenti o additivi) lasciano vedere i segni dietro, come si vede il cielo
function marcaStencil(radice) {
  radice.traverse(o => {
    if (!o.isMesh) return;
    for (const m of [].concat(o.material || [])) {
      if (m.transparent || m.blending !== THREE.NormalBlending) continue;
      m.stencilWrite = true; m.stencilRef = 1; m.stencilWriteMask = 0xff; m.stencilFunc = THREE.AlwaysStencilFunc;
      m.stencilFail = THREE.KeepStencilOp; m.stencilZFail = THREE.KeepStencilOp; m.stencilZPass = THREE.ReplaceStencilOp;
    }
  });
}

// L'aereo del giocatore: il gruppo che si muove con la simulazione, con dentro il disco
// dell'elica e, quando arriva, il P-51D di grafica/mustang.js (usaModello). Muso verso −z, ali lungo x.
// Finché il P-51D non arriva non si vede niente (il via lo aspetta). Se non arriva affatto (rete che cade) si mostra un
// ripiego fatto in codice, un Grumman F4F-4 Wildcat alle misure vere (8,76 m di lunghezza, 11,58 m di apertura; sopra
// blu-grigio, sotto grigio chiaro, la mimetica della US Navy del 1942, e la stella bianca nel disco blu), così si gioca lo
// stesso: mostraProvvisorio.
function creaAereo() {
  const gruppo = new THREE.Group();
  const sopra = new THREE.Color(COL.bluGrigio), sotto = new THREE.Color(COL.grigioChiaro);
  const vernice = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.72, metalness: 0.15 });
  const scuro = new THREE.MeshStandardMaterial({ color: '#2b2f31', roughness: 0.6, metalness: 0.4 });
  const vetro = new THREE.MeshStandardMaterial({ color: '#1c2a33', roughness: 0.08, metalness: 0.6, transparent: true, opacity: 0.55 });

  // colora ogni vertice secondo dove guarda: verso l'alto blu-grigio, verso il basso grigio chiaro, sfumato sui fianchi
  function mimetica(g) {
    g.computeVertexNormals();
    const n = g.attributes.normal, a = new Float32Array(n.count * 3), c = new THREE.Color();
    for (let i = 0; i < n.count; i++) {
      c.copy(sotto).lerp(sopra, THREE.MathUtils.smoothstep(n.getY(i), -0.35, 0.15));
      a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b;
    }
    g.setAttribute('color', new THREE.BufferAttribute(a, 3));
    return g;
  }
  const pezzo = (g, mat = vernice) => { const m = new THREE.Mesh(g, mat); gruppo.add(m); return m; };

  // fusoliera a botte: profilo girato attorno all'asse (raggio, posizione lungo l'aereo dal muso alla coda)
  const profilo = [[0.0, -4.12], [0.5, -4.1], [0.63, -3.95], [0.67, -3.55], [0.68, -3.0], [0.74, -2.3], [0.76, -1.4], [0.72, -0.4],
    [0.62, 0.8], [0.48, 2.0], [0.32, 3.2], [0.18, 4.2], [0.0, 4.64]].map(([r, z]) => new THREE.Vector2(r, z));
  const fus = new THREE.LatheGeometry(profilo, 20);
  fus.rotateX(Math.PI / 2);                              // l'asse del tornio (y) diventa l'asse dell'aereo (z)
  fus.scale(0.86, 1.08, 1);
  pezzo(mimetica(fus));

  // muso: anello scuro della cappottatura, motore a stella dentro, ogiva
  const anello = new THREE.Mesh(new THREE.TorusGeometry(0.58, 0.07, 6, 24), scuro); anello.position.z = -4.07; gruppo.add(anello);
  const motore = new THREE.Mesh(new THREE.CylinderGeometry(0.52, 0.52, 0.1, 18).rotateX(Math.PI / 2), scuro); motore.position.z = -4.02; gruppo.add(motore);
  const elica = new THREE.Group(); elica.position.z = -4.3; gruppo.add(elica);
  const ogiva = new THREE.Mesh(new THREE.ConeGeometry(0.2, 0.45, 12).rotateX(-Math.PI / 2), scuro); elica.add(ogiva);
  const pala = new THREE.BoxGeometry(0.17, 1.5, 0.04).translate(0, 0.78, 0);
  const pale = new THREE.Group(); elica.add(pale);
  for (let k = 0; k < 3; k++) { const p = new THREE.Mesh(pala, scuro); p.rotation.z = k * 2.094; pale.add(p); }
  // (6/12) il disco dell'elica che gira: velatura, punte gialle e pale fantasma (grafica/elica.js); le pale si nascondono
  const disco = new THREE.Mesh(creaGeometriaElica(), creaMaterialeElica());
  disco.material.uniforms.uPale.value = 3; disco.scale.setScalar(1.55 / RAGGIO_DISCO);
  elica.add(disco);
  // il secondo disco, per gli aerei a due eliche (il P-38): stesso disegno e stesso materiale, acceso solo per loro
  const elica2 = new THREE.Group(); elica2.add(new THREE.Mesh(disco.geometry, disco.material)); elica2.visible = false; gruppo.add(elica2);

  // ali a metà fusoliera, estremità squadrate, un filo di diedro
  const ala = new THREE.Shape();
  ala.moveTo(0, -1.05); ala.lineTo(4.95, -0.72); ala.quadraticCurveTo(5.79, -0.68, 5.79, -0.2); ala.lineTo(5.72, 0.55);
  ala.quadraticCurveTo(5.6, 0.82, 5.1, 0.82); ala.lineTo(0, 1.35); ala.lineTo(0, -1.05);
  const alaG = new THREE.ExtrudeGeometry(ala, { depth: 0.2, bevelEnabled: true, bevelThickness: 0.05, bevelSize: 0.05, bevelSegments: 1 });
  alaG.rotateX(Math.PI / 2); alaG.translate(0, 0.1, 0);
  const alaD = pezzo(mimetica(alaG.clone())); alaD.position.set(0.45, -0.32, -1.3); alaD.rotation.z = 0.06;
  const alaS = pezzo(mimetica(alaG.clone().scale(-1, 1, 1))); alaS.position.set(-0.45, -0.32, -1.3); alaS.rotation.z = -0.06;
  // mitragliatrici: tre per ala sul bordo d'attacco
  for (const lato of [-1, 1]) for (let k = 0; k < 3; k++) {
    const c = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.03, 0.6, 5).rotateX(Math.PI / 2), scuro);
    c.position.set(lato * (2.35 + k * 0.28), -0.25, -2.45 + k * 0.02); gruppo.add(c);
  }
  // alettoni: si muovono con l'inclinazione (solo effetto)
  const alet = new THREE.BoxGeometry(1.8, 0.06, 0.38).translate(0, 0, 0.19);
  const aD = pezzo(mimetica(alet.clone())); aD.position.set(4.3, -0.1, -0.42);
  const aS = pezzo(mimetica(alet.clone())); aS.position.set(-4.3, -0.1, -0.42);

  // coda: piani orizzontali e deriva arrotondata
  const piano = new THREE.Shape(); piano.moveTo(0, -0.55); piano.lineTo(1.6, -0.25); piano.quadraticCurveTo(2.1, -0.15, 2.05, 0.25); piano.lineTo(1.9, 0.5); piano.lineTo(0, 0.62); piano.lineTo(0, -0.55);
  const pianoG = new THREE.ExtrudeGeometry(piano, { depth: 0.09, bevelEnabled: false }); pianoG.rotateX(Math.PI / 2);
  const pD = pezzo(mimetica(pianoG.clone())); pD.position.set(0.15, 0.12, 3.75);
  const pS = pezzo(mimetica(pianoG.clone().scale(-1, 1, 1))); pS.position.set(-0.15, 0.12, 3.75);
  const deriva = new THREE.Shape(); deriva.moveTo(-0.2, 0); deriva.lineTo(1.25, 0); deriva.lineTo(1.05, 1.5); deriva.quadraticCurveTo(0.7, 1.75, 0.35, 1.55); deriva.lineTo(-0.2, 0);
  const derG = new THREE.ExtrudeGeometry(deriva, { depth: 0.1, bevelEnabled: false }); derG.rotateY(-Math.PI / 2); derG.translate(0.05, 0, 0);
  const der = pezzo(mimetica(derG)); der.position.set(0, 0.35, 3.35);

  // cabina: tettuccio di vetro con il pilota, e la carenatura dietro
  const tett = new THREE.Mesh(new THREE.SphereGeometry(0.5, 16, 8, 0, Math.PI * 2, 0, Math.PI / 2), vetro);
  tett.scale.set(0.82, 0.78, 2.1); tett.position.set(0, 0.62, -0.45); gruppo.add(tett);
  const testa = new THREE.Mesh(new THREE.SphereGeometry(0.17, 10, 8), new THREE.MeshStandardMaterial({ color: '#4a3b2a', roughness: 0.9 }));
  testa.position.set(0, 0.9, -0.2); gruppo.add(testa);
  const dorso = new THREE.Mesh(mimetica(new THREE.CylinderGeometry(0.3, 0.42, 1.8, 10, 1, false, Math.PI / 2, Math.PI).rotateX(Math.PI / 2)), vernice);
  dorso.position.set(0, 0.6, 0.9); dorso.scale.set(1, 0.7, 1); gruppo.add(dorso);

  // insegne: stella bianca su disco blu (dal maggio 1942 senza il punto rosso al centro)
  const stella = new THREE.Shape();
  for (let k = 0; k < 10; k++) { const r = k % 2 ? 0.38 : 1, a = Math.PI / 2 + k * Math.PI / 5; const x = Math.cos(a) * r, y = Math.sin(a) * r; if (k) stella.lineTo(x, y); else stella.moveTo(x, y); }
  const blu = new THREE.MeshLambertMaterial({ color: '#1f3566', side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: -1 });
  const bianco = new THREE.MeshLambertMaterial({ color: '#e8e8e2', side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: -2 });
  function insegna(padre, x, y, z, rx, ry, r) {
    const g = new THREE.Group();
    g.add(new THREE.Mesh(new THREE.CircleGeometry(1, 24), blu));
    const s = new THREE.Mesh(new THREE.ShapeGeometry(stella), bianco); s.scale.setScalar(0.94); s.position.z = 0.002; g.add(s);
    g.scale.setScalar(r); g.position.set(x, y, z); g.rotation.set(rx, ry, 0, 'YXZ');
    padre.add(g);
  }
  // sulle ali le insegne sono figlie dell'ala, così seguono il diedro
  insegna(alaS, -3.4, 0.17, 0.05, -Math.PI / 2, 0, 0.55);     // sopra l'ala sinistra
  insegna(alaD, 3.4, -0.17, 0.05, Math.PI / 2, 0, 0.55);     // sotto l'ala destra
  insegna(gruppo, 0.5, 0.15, 1.6, 0, Math.PI / 2, 0.38);     // fianchi
  insegna(gruppo, -0.5, 0.15, 1.6, 0, -Math.PI / 2, 0.38);

  const occhi = new THREE.Vector3(0, 1.1, -0.15);     // occhi del pilota, nel riferimento dell'aereo
  // dove si attacca la camera nelle visuali da fuori (VISTE): gli stessi punti del modello vero (grafica/mustang.js)
  const attacchi = Object.fromEntries(Object.entries(ATTACCHI).map(([k, v]) => [k, v.clone()]));

  // il ripiego resta nascosto finché non serve (mostraProvvisorio); anche il disco aspetta l'elica vera
  const finti = gruppo.children.filter(c => c !== elica && c !== elica2);
  for (const c of finti) c.visible = false;
  ogiva.visible = false; pale.visible = false; elica.visible = false;
  let angolo = 0, fase = 0, versoDisco = 1, mostra = { elica: true, disco: 1 }, vero = null, provvisorio = false, cinemaDisco = 0;
  // (18/12) parcheggiato nell'hangar: motore spento, le pale vere si vedono e stanno ferme, niente disco né velo dell'elica
  let parcheggiato = false;
  // le eliche e le pale del modello vero, sempre come elenco: il P-51D ne ha una, il P-38 due (grafica/caccia.js)
  let eliche = [], paleVere = [];
  // s: lo stato del volo (sim/volo.js). Sul P-51D alettoni, flap, equilibratori e timone seguono i comandi
  // (grafica/superfici.js, muovi); sul Wildcat di ripiego solo gli alettoni, con l'inclinazione
  function anima(dt, giri, s, pxm) {
    if (parcheggiato) {
      disco.material.uniforms.uForza.value = 0;
      if (vero) { const u = vero.userData; if (u.muovi) u.muovi(dt, s, pxm); }
      return;
    }
    angolo += dt * (40 + giri * 50);
    // (6/12) il disco (grafica/elica.js): gli spicchi scuri girano piano (più giri, un po' più veloci e più tenui)
    const u0 = disco.material.uniforms;
    fase = (fase - versoDisco * dt * (GIRO_FANTASMI.base + giri * GIRO_FANTASMI.giri) * (1 + 2.5 * cinemaDisco)) % (Math.PI * 2);   // come le pale
    u0.uFase.value = fase; u0.uForza.value = mostra.disco; u0.uFantasmi.value = 1.15 - giri * 0.45;
    // (giro 2) nel trailer il disco si legge: più velatura e le pale fantasma marcate, che girano (Davide: «deve esserci
    // l'animazione dell'elica in movimento»). Nel gioco resta quasi invisibile (Davide 6/12)
    if (cinemaDisco) {
      u0.uForza.value = mostra.disco * (1 + 1.8 * cinemaDisco);
      u0.uFantasmi.value = 1.15 + 1.1 * cinemaDisco;
    }
    if (vero) {
      const u = vero.userData;
      // verso: sul P-38 le due eliche girano in senso opposto
      for (const e of eliche) e.rotation.z = -angolo * (e.userData.verso || 1);
      if (u.muovi) u.muovi(dt, s, pxm);
      return;
    }
    pale.rotation.z = angolo;
    aD.rotation.x = s.bancata * 0.45; aS.rotation.x = -s.bancata * 0.45;
  }
  // cosa si vede dell'aereo nella visuale (VISTA.aereo): dal muso pale nascoste e disco più tenue (è a un metro,
  // coprirebbe mezzo schermo), da fuori tutto. In cabina l'aereo non si disegna affatto (VISTA.cabina.senzaAereo)
  function vista(m) {
    mostra = m;
    // (6/12) le pale non si vedono mai: in volo l'elica gira sempre (almeno 40 radianti al secondo) e resta solo il
    // disco (grafica/elica.js). m.elica dice ancora se il disco c'è da questa visuale (vedi VISTA, disco)
    if (vero) { for (const p of paleVere) p.visible = parcheggiato; return; }
    if (provvisorio) pale.visible = false;
  }
  // parcheggia(true): l'aereo fermo nell'hangar (le pale vere, a un angolo fisso); parcheggia(false): di nuovo in volo
  function parcheggia(si) {
    parcheggiato = !!si;
    if (vero && parcheggiato) { const u = vero.userData; for (const e of [].concat(u.eliche || u.elica || [])) if (e) e.rotation.z = 0.55; }
    vista(mostra);
  }
  // arriva il P-51D: si attacca al gruppo, e occhi, camere e disco dell'elica vanno dove stanno sul modello vero
  // (6/12) si può cambiare aereo dall'hangar: il modello di prima esce dal gruppo. Geometrie e materiali restano in
  // memoria, condivisi col caricamento (mustang.js e caccia.js li tengono per il prossimo volo)
  function usaModello(m) {
    if (vero && vero !== m) gruppo.remove(vero);
    gruppo.add(m);
    vero = m;
    occhi.copy(m.userData.occhi);
    for (const k in m.userData.attacchi) if (attacchi[k]) attacchi[k].copy(m.userData.attacchi[k]);
    if (window.__mustang) window.__occhiCabina = occhi;   // per le prove (?debug)
    // il disco dell'elica sul piano delle pale vere, grande quanto loro
    gruppo.updateMatrixWorld(true);
    const u = m.userData;
    eliche = [].concat(u.eliche || u.elica || []).filter(Boolean);
    paleVere = [].concat(u.pale || []).filter(Boolean);
    const v = new THREE.Vector3();
    [elica, elica2].forEach((e, k) => {
      const p = paleVere[k];
      e.visible = !!p || k === 0;
      if (p) { p.getWorldPosition(v); gruppo.worldToLocal(v); e.position.copy(v); }
    });
    // il disco grande quanto le pale (il ripiego, ogiva e pale finte, sta nello stesso gruppo e non si tocca), con le
    // pale di questo aereo; il secondo disco del P-38 specchiato se la sua elica gira al contrario (verso)
    disco.material.uniforms.uPale.value = paleVere[0] ? paleVere[0].children.length || 4 : 4;
    versoDisco = Math.sign((eliche[0] && eliche[0].userData.verso) || 1);
    [disco, elica2.children[0]].forEach((d, k) => {
      d.scale.setScalar((u.raggioElica || 1.55) / RAGGIO_DISCO);
      const verso = eliche[k] && eliche[k].userData.verso, primo = eliche[0] && eliche[0].userData.verso;
      if (k && verso && primo && Math.sign(verso) !== Math.sign(primo)) d.scale.x *= -1;
    });
    vista(mostra);
  }
  // il P-51D non è arrivato: si vola col Wildcat fatto in codice
  function mostraProvvisorio() {
    if (vero || provvisorio) return;
    provvisorio = true;
    for (const c of finti) c.visible = true;
    ogiva.visible = true; elica.visible = true;
    vista(mostra);
  }
  return { gruppo, anima, vista, parcheggia, usaModello, mostraProvvisorio, occhi, attacchi, cinema: f => { cinemaDisco = f; } };
}

// ---------------------------------------------------------------- traccianti e lampi delle armi

// Le armi del giocatore: come cambiano i traccianti con il punteggio (aerei abbattuti), un livello per ogni
// potenziamento di sim/volo.js (POTENZIAMENTI, stesse soglie): più spessi, più lunghi, poi tre scie. Solo grafica.
//   da: Zero abbattuti per averla · scie: linee per colpo · pixel: larghezza massima sullo schermo, vicino alla punta
//   (il nucleo pieno è circa un terzo, il resto è il bagliore) · minimo: larghezza minima in metri, da vicino
//   · lungo: lunghezza piena della scia (m) · colori: tinte che si alternano tra un colpo e l'altro
// Davide (22/11): sottili e appuntiti come un proiettile, con la traiettoria che si vede andare lontano.
// Davide (22/11 pomeriggio): doppi, più lunghi, colori misti: chi esce giallo, chi giallo-rosso, chi rosso (a turno).
// Davide (22/11 sera): tutti gialli, lunghi un terzo (i colpi più veloci li fanno correre lontano lo stesso).
// Davide (4/12 notte): dopo i traccianti "veri" del 2/12 e le prove del 4/12, di nuovo quelli dell'1/12 (gli stessi numeri):
// «probabilmente nel voler fare lo sparo più fisico, più realista, abbiamo perso di vista la giocabilità»
// Davide (5/12): «troppo arancioni… rendilo più giallino come prima». Gialli più chiari (c'è dentro un po' di blu): con
// la post-produzione si tagliano a giallo chiaro, senza restano giallo chiaro (vedi LUME_SCIA in grafica/traccianti.js)
// Davide (6/12): «la scia tracciante dei tuoi spari è un po' troppo lunga». Scie più corte di circa due quinti
// (66/72/80 → 40/44/48 m), stesso aspetto. Non sotto ~35 m: a 30 fotogrammi al secondo il colpo fa circa 34 m tra un
// fotogramma e l'altro e una scia più corta lascerebbe buchi (sembrerebbe lampeggiare).
export const ARMI = [
  // (15/12, giro 3) tinte più bianche (prima #fff07a/#ffe766 e #fff38a/#ffea70): il giallo e l'arancio dei bordi li
  // mette la texture (grafica/traccianti.js), al centro resta il nucleo bianco
  { da: 0, scie: 2, pixel: 3, minimo: 0.03, lungo: 40, colori: ['#fff6c4', '#fff2b4'] },
  { da: 12, scie: 2, pixel: 3.5, minimo: 0.035, lungo: 44, colori: ['#fff8cc', '#fff3ba'] },
  { da: 24, scie: 3, pixel: 3.5, minimo: 0.035, lungo: 48, colori: ['#fff8cc', '#fff3ba'] },
];
// MIRA_MIN: i colpi disegnati delle due ali si incontrano sulla linea del muso alla distanza del bersaglio (come il
// collimatore), mai più vicino di così: da 200 m in giù la retta che si incrocia sarebbe troppo di sbieco (a 200 m le due
// raffiche passano ancora entro 2 m dal centro di uno Zero largo 11 m).
const MIRA_MIN = 200;
// Da dove partono i colpi nel disegno: dalle canne vere del P-51D (5/12, grafica/mustang.js, BOCCHE: 2,08 e 2,31 m dal
// centro, sotto il bordo d'attacco). Il colpo parte da lì (dove c'è il lampo) e corre dritto fino al punto del collimatore.
// Prima (4/12 sera) partiva da 3,9 m (ALA_VISTA), più in fuori delle canne, per separare le due raffiche; Davide: «gli spari
// partono ancora dalle ali ma devono partire da dove sono esattamente i cannoncini». Anche dalle canne vere le raffiche
// restano fuori dal disco dell'elica (raggio 1,7 m).
// BOCCHE_RIPIEGO: x delle due canne di ogni ala finché il P-51D non è arrivato (e nel Wildcat di ripiego)
const BOCCHE_RIPIEGO = [2.6, 2.85];

// il fuso dei traccianti e la sua texture: in grafica/traccianti.js (li usano anche i nemici)
// il lampo alla bocca: un bagliore tondo sfumato (senza raggi: niente stelline). (5/12) sfuma in giallo chiaro, non più
// in arancio (255,120,30)
function textureLampo() {
  const cv = document.createElement('canvas'); cv.width = cv.height = 64;
  const g = cv.getContext('2d');
  const gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  gr.addColorStop(0, 'rgba(255,255,245,1)'); gr.addColorStop(0.25, 'rgba(255,240,180,0.85)'); gr.addColorStop(1, 'rgba(255,220,120,0)');
  g.fillStyle = gr; g.fillRect(0, 0, 64, 64);
  const t = new THREE.CanvasTexture(cv); t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

// (15/12, giro 3) le tre fiammate alla bocca viste di lato, una per colonna (64 × 128 ciascuna). In ogni colonna il basso
// è dietro la bocca e l'alto è la punta, davanti: la bocca sta a un ottavo dal basso (il piano sporge 0,4 m dietro).
// Disegnate sommando luce (lighter): nucleo bianco caldo alla bocca, corpo giallo, punte arancio chiaro che sfumano.
//  0 cono: una lingua lunga e stretta · 1 fiore: corta e larga, con due lingue di lato · 2 doppia: due lingue sottili a V
function textureFiammate() {
  const cv = document.createElement('canvas'); cv.width = 192; cv.height = 128;
  const g = cv.getContext('2d');
  g.globalCompositeOperation = 'lighter';
  // una lingua: un'ellisse sfumata da (x, yb) verso l'alto, lunga l, larga w, inclinata di a radianti
  const lingua = (x, yb, l, w, a, forza) => {
    g.save(); g.translate(x, yb); g.rotate(a); g.scale(w / l, 1);
    const gr = g.createRadialGradient(0, -l * 0.35, 0, 0, -l * 0.35, l * 0.65);
    gr.addColorStop(0, `rgba(255,236,170,${forza})`); gr.addColorStop(0.45, `rgba(255,206,120,${forza * 0.7})`); gr.addColorStop(0.8, `rgba(255,170,90,${forza * 0.3})`); gr.addColorStop(1, 'rgba(255,150,70,0)');
    g.fillStyle = gr; g.beginPath(); g.arc(0, -l * 0.35, l * 0.65, 0, 6.283); g.fill(); g.restore();
  };
  const nucleo = (x, y, r) => {
    const gr = g.createRadialGradient(x, y, 0, x, y, r);
    gr.addColorStop(0, 'rgba(255,255,248,1)'); gr.addColorStop(0.35, 'rgba(255,244,200,0.8)'); gr.addColorStop(1, 'rgba(255,220,140,0)');
    g.fillStyle = gr; g.fillRect(x - r, y - r, 2 * r, 2 * r);
  };
  const bocca = 128 - 16;   // y della bocca (un ottavo dal basso)
  // 0 cono
  lingua(32, bocca + 4, 104, 16, 0, 0.95); lingua(32, bocca + 2, 60, 26, 0, 0.6); nucleo(32, bocca - 6, 18);
  // 1 fiore
  lingua(96, bocca + 2, 62, 24, 0, 0.9); lingua(96, bocca, 46, 14, -0.55, 0.65); lingua(96, bocca, 46, 14, 0.55, 0.65); nucleo(96, bocca - 6, 22);
  // 2 doppia
  lingua(160, bocca + 2, 88, 11, -0.16, 0.85); lingua(160, bocca + 2, 88, 11, 0.16, 0.85); lingua(160, bocca, 40, 20, 0, 0.55); nucleo(160, bocca - 5, 16);
  const t = new THREE.CanvasTexture(cv); t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

// ---------------------------------------------------------------- vento

// righe del vento: quando si va forte (o a raffiche, ogni tanto) sottili strisce chiare sfrecciano accanto alla camera.
// Stanno attaccate alla camera (nel suo riferimento: −z è avanti) e corrono verso di lei; appena la passano rinascono
// lontane davanti, a un raggio a caso, fuori dal centro dello schermo per non coprire il mirino.
function creaVento(camera) {
  const N = 40;
  const pos = new Float32Array(N * 4 * 3), col = new Float32Array(N * 4 * 3), idx = [];
  for (let i = 0; i < N; i++) { const b = i * 4; idx.push(b, b + 1, b + 2, b, b + 2, b + 3); }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.setIndex(idx);
  const mat = new THREE.MeshBasicMaterial({ vertexColors: true, transparent: true, depthWrite: false, depthTest: false, fog: false,
    blending: THREE.AdditiveBlending, side: THREE.DoubleSide });
  const m = new THREE.Mesh(g, mat);
  m.frustumCulled = false; m.renderOrder = 9;
  camera.add(m);
  const righe = [];
  const nuova = (r, lontano) => {
    const a = Math.random() * 6.283, raggio = 6 + Math.random() * 10;
    r.ax = Math.cos(a); r.ay = Math.sin(a); r.raggio = raggio;
    r.z = lontano ? -50 - Math.random() * 45 : -6 - Math.random() * 84;
    r.lungo = 3 + Math.random() * 5; r.luce = 0.4 + Math.random() * 0.6;
    return r;
  };
  for (let i = 0; i < N; i++) righe.push(nuova({}, false));
  let raffica = 0, prossima = 6 + Math.random() * 6, forza = 0;

  // vel: m/s dell'aereo. Sopra i 90 m/s le righe cominciano a vedersi, a 125 sono piene
  function aggiorna(dt, vel, tempo) {
    prossima -= dt;
    if (prossima <= 0) { raffica = 1.2; prossima = 6 + Math.random() * 6; }
    raffica = Math.max(0, raffica - dt);
    const voluta = Math.max(Math.min(1, Math.max(0, (vel - 90) / 35)), vel > 30 ? Math.min(1, raffica) * 0.45 : 0);
    forza += (voluta - forza) * (1 - Math.exp(-dt * 3));
    m.visible = forza > 0.02;
    if (!m.visible) return;
    const corsa = (vel + 40) * dt;
    for (let i = 0; i < N; i++) {
      const r = righe[i];
      r.z += corsa;
      if (r.z > -6) nuova(r, true);   // non arrivano mai addosso: da vicino diventerebbero bastoni
      // la riga corre lungo z; la sua larghezza è di traverso rispetto al raggio, così vista dalla camera resta sottile
      const x = r.ax * r.raggio, y = r.ay * r.raggio * 0.75, wx = -r.ay * 0.018, wy = r.ax * 0.018;
      const z1 = r.z, z0 = r.z - r.lungo, b = i * 12;
      pos.set([x - wx, y - wy, z0, x + wx, y + wy, z0, x + wx, y + wy, z1, x - wx, y - wy, z1], b);
      // sfuma entrando e uscendo; in coda è più scura (additivo: il nero non si vede)
      const vicino = Math.min(1, (r.z + 80) / 30) * Math.min(1, (-6 - r.z) / 10);
      const l = Math.max(0, r.luce * forza * vicino * 0.3);
      col.set([0, 0, 0, 0, 0, 0, l, l, l, l, l, l], b);
    }
    g.attributes.position.needsUpdate = true;
    g.attributes.color.needsUpdate = true;
  }
  return { aggiorna };
}

// la macchia d'ombra della qualità bassa: un disco con il bordo sfumato, schiacciato come l'ombra di un'ala
function creaMacchia() {
  const c = document.createElement('canvas'); c.width = c.height = 64;
  const g = c.getContext('2d'), r = g.createRadialGradient(32, 32, 4, 32, 32, 31);
  r.addColorStop(0, 'rgba(0,0,0,1)'); r.addColorStop(0.6, 'rgba(0,0,0,0.6)'); r.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = r; g.fillRect(0, 0, 64, 64);
  const tex = new THREE.CanvasTexture(c);
  const m = new THREE.Mesh(new THREE.PlaneGeometry(13, 7).rotateX(-Math.PI / 2),
    new THREE.MeshBasicMaterial({ map: tex, color: '#10161a', transparent: true, depthWrite: false, opacity: 0.4, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 }));
  m.renderOrder = 1;
  return m;
}

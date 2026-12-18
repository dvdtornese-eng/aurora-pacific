// Aurora Squadron: Pacific 1942 — l'hangar come scena 3D vera (18/12). Davide: «l'hangar non è un menu di Windows, l'hangar è un
// hangar 3D: switchi partita, entri in una scena 3D in cui c'è l'hangar con l'aereo che cambia quando lo cambi, e fai personalizzare
// l'aereo». Prima l'aereo girava sul mare con un foglio 2D sopra (la «vetrina» di scena.js); ora il menu dell'hangar si disegna qui:
//   · l'edificio è il Meshy di Davide (edificio-hangar.glb, quello delle basi: dentro ha capriate, scaffali, un ufficio), mai fatto in
//     codice; è senza pavimento e col fronte (+z) aperto, quindi qui stanno solo le SUPERFICI e gli effetti (ammessi): il pavimento di
//     cemento (CanvasTexture), la pedana dipinta, l'ombra morbida, la luce delle lampade, il pulviscolo, il cielo fuori dal portone;
//   · una scena a parte (`scena`), con le sue luci e la sua mappa d'ambiente: il mondo non si disegna finché l'hangar è aperto;
//   · l'aereo (il gruppo di scena.js) ci viene messo dentro a terra, col carrello giù, nell'assetto a tre ruote della simulazione
//     (sim/pista.js, ASSETTO e RUOTE_GEO), con la livrea e il carico scelti;
//   · l'edificio si scala sull'aereo (`scalaPer`): un C-47 da 29 m non sta nello stesso capannone di un caccia da 12 m.
// Chi la usa: scena.js (`hangar`, vedi disegnaHangar). Solo grafica: la simulazione non la vede.
import * as THREE from 'three';
import { ogniModello, materialeModello, copiaVestito } from './flotta.js';
import { AEREI } from '../sim/aerei-dati.js';
import { ASSETTO, ASSETTO_RISERVA, RUOTE_GEO, RUOTE_GEO_RISERVA } from '../sim/pista.js';

// ---- i numeri da regolare ----
export const HANGAR = {
  // il capannone ha 31,4 × 34 × 9,4 m: ingrandito quanto serve a tenere l'aereo con spazio attorno (apertura × 0,075, mai sotto 1,6)
  scalaMin: 1.6, scalaPerApertura: 0.075,
  // dove sta l'aereo: un po' verso il fondo, così dietro a lui c'è la parete e davanti il portone (frazione della profondità, + = verso il portone)
  fondo: -0.06,
  // la camera: campo verticale (in piedi, di lato), altezza sul pavimento, quanto in alto guarda, margine dalle pareti (frazione della sala)
  fov: { largo: 44, stretto: 58 }, altezzaCamera: 1.8, salitaCamera: 0.09, margine: 0.55,
  // quanto fa un giro la camera quando gira da sola (rad/s) e quanto si ferma dopo un tocco (s)
  giro: 0.16, pausa: 2.6,
  // il cambio d'aereo: durata dell'uscita e dell'entrata (s)
  esce: 0.34, entra: 0.6,
  lampade: { intensita: 190, angolo: 0.62, penombra: 0.85 },
};

const COLORI = { aria: '#c4d0d6', cielo: '#6f9bc7', cemento: '#808486', giallo: '#e0b21e' };

// ---- il pavimento: cemento con le giunture delle lastre, macchie d'olio e granulosità ----
function texturaCemento() {
  const N = 512, c = document.createElement('canvas'); c.width = c.height = N;
  const g = c.getContext('2d');
  g.fillStyle = COLORI.cemento; g.fillRect(0, 0, N, N);
  // un caso fisso: la stessa texture a ogni visita (la sim non c'entra, ma le foto devono ripetersi)
  let seme = 7; const caso = () => (seme = (seme * 16807) % 2147483647) / 2147483647;
  for (let i = 0; i < 9000; i++) { const v = 118 + Math.floor(caso() * 52); g.fillStyle = `rgba(${v - 6},${v - 2},${v},${0.05 + caso() * 0.12})`; g.fillRect(caso() * N, caso() * N, 1 + caso() * 2.4, 1 + caso() * 2.4); }
  for (let i = 0; i < 7; i++) {   // poche macchie d'olio e di ruggine, larghe e morbide (di più si vede che la lastra si ripete)
    const x = caso() * N, y = caso() * N, r = 14 + caso() * 46, a = g.createRadialGradient(x, y, 0, x, y, r);
    a.addColorStop(0, i % 3 ? 'rgba(36,38,40,.20)' : 'rgba(80,66,52,.14)'); a.addColorStop(1, 'rgba(40,36,30,0)');
    g.fillStyle = a; g.fillRect(x - r, y - r, r * 2, r * 2);
  }
  g.strokeStyle = 'rgba(30,28,24,.55)'; g.lineWidth = 3; g.strokeRect(1, 1, N - 2, N - 2);   // la giuntura tra una lastra e l'altra
  g.strokeStyle = 'rgba(30,28,24,.18)'; g.lineWidth = 1; g.beginPath(); g.moveTo(N / 2, 0); g.lineTo(N / 2, N); g.moveTo(0, N / 2); g.lineTo(N, N / 2); g.stroke();
  const t = new THREE.CanvasTexture(c);
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4;
  return t;
}

// ---- la pedana dipinta sotto l'aereo: un anello giallo e nero tratteggiato, con quattro tacche ----
function texturaPedana() {
  const N = 512, c = document.createElement('canvas'); c.width = c.height = N;
  const g = c.getContext('2d'), m = N / 2;
  g.translate(m, m);
  g.lineCap = 'butt';
  for (const [r, w, col, tratteggio] of [[m * 0.93, 11, COLORI.giallo, [34, 22]], [m * 0.8, 4, '#d9d6cc', []], [m * 0.99, 3, COLORI.giallo, []]]) {
    g.strokeStyle = col; g.lineWidth = w; g.setLineDash(tratteggio); g.beginPath(); g.arc(0, 0, r, 0, Math.PI * 2); g.stroke();
  }
  g.setLineDash([]); g.fillStyle = COLORI.giallo;
  for (let k = 0; k < 4; k++) { g.save(); g.rotate(k * Math.PI / 2); g.fillRect(m * 0.66, -5, m * 0.3, 10); g.restore(); }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4;
  return t;
}

// ---- l'ombra morbida sotto l'aereo (un disco sfumato: sul telefono niente mappa d'ombra) ----
function texturaOmbra() {
  const N = 128, c = document.createElement('canvas'); c.width = c.height = N;
  const g = c.getContext('2d'), a = g.createRadialGradient(N / 2, N / 2, 0, N / 2, N / 2, N / 2);
  a.addColorStop(0, 'rgba(0,0,0,.78)'); a.addColorStop(0.45, 'rgba(0,0,0,.42)'); a.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = a; g.fillRect(0, 0, N, N);
  return new THREE.CanvasTexture(c);
}

// ---- un granello di polvere nella luce ----
function texturaGranello() {
  const N = 32, c = document.createElement('canvas'); c.width = c.height = N;
  const g = c.getContext('2d'), a = g.createRadialGradient(N / 2, N / 2, 0, N / 2, N / 2, N / 2);
  a.addColorStop(0, 'rgba(255,244,222,1)'); a.addColorStop(1, 'rgba(255,244,222,0)');
  g.fillStyle = a; g.fillRect(0, 0, N, N);
  return new THREE.CanvasTexture(c);
}

// ---- il cielo fuori dal portone: un gradiente dall'orizzonte velato allo zenit, che segue la camera ----
function cielo() {
  const m = new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false, fog: false,
    uniforms: { zenit: { value: new THREE.Color('#5d8fc2') }, alto: { value: new THREE.Color('#9ec0dd') }, orizzonte: { value: new THREE.Color(COLORI.aria) } },
    vertexShader: 'varying vec3 vD; void main() { vD = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: `uniform vec3 zenit, alto, orizzonte; varying vec3 vD;
      void main() { float h = normalize(vD).y;
        vec3 c = mix(orizzonte, alto, smoothstep(0.0, 0.28, h)); c = mix(c, zenit, smoothstep(0.25, 0.95, h));
        c = mix(c, orizzonte * 0.9, smoothstep(0.0, -0.35, h));
        gl_FragColor = vec4(c * 0.62, 1.0); }`,   // più scuro del cielo vero: se è chiaro quanto l'aereo, il bagliore (bloom) lo lava quando la camera guarda il portone
  });
  const s = new THREE.Mesh(new THREE.SphereGeometry(900, 24, 12), m);
  s.renderOrder = -10; s.frustumCulled = false;
  return s;
}

// ---- l'ambiente che si riflette sull'aereo, cotto una volta: soffitto caldo scuro, lampade, portone luminoso, pavimento grigio ----
function ambiente(renderer) {
  const m = new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false,
    vertexShader: 'varying vec3 vD; void main() { vD = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: `varying vec3 vD;
      void main() { vec3 d = normalize(vD);
        vec3 c = d.y > 0.0 ? mix(vec3(0.34, 0.33, 0.31), vec3(0.16, 0.16, 0.17), smoothstep(0.0, 0.8, d.y)) : mix(vec3(0.30, 0.29, 0.27), vec3(0.15, 0.15, 0.14), smoothstep(0.0, -0.8, d.y));
        // il portone: un rettangolo chiaro verso +z; le lampade: macchie calde sopra
        float porta = smoothstep(0.35, 0.55, d.z) * smoothstep(0.62, 0.3, abs(d.x)) * smoothstep(0.75, 0.05, d.y) * smoothstep(-0.25, 0.0, d.y);
        c += vec3(1.05, 1.1, 1.15) * porta * 0.22;   // debole: le ali d'argento lo specchiano di taglio e, se è forte, diventano bianche quando la camera guarda il portone
        float lampada = pow(max(d.y, 0.0), 14.0) * (0.55 + 0.45 * sin(d.x * 9.0) * sin(d.z * 9.0));
        c += vec3(1.0, 0.9, 0.72) * lampada * 1.3;
        gl_FragColor = vec4(c, 1.0); }`,
  });
  const sc = new THREE.Scene();
  sc.add(new THREE.Mesh(new THREE.SphereGeometry(10, 32, 16), m));
  const pmrem = new THREE.PMREMGenerator(renderer);
  const t = pmrem.fromScene(sc, 0, 0.1, 100).texture;
  pmrem.dispose(); m.dispose();
  return t;
}

// ---- le colonne di luce sotto le lampade: coni sfumati, additivi, quasi trasparenti ----
function coloLuce(altezza, raggio) {
  const g = new THREE.CylinderGeometry(raggio * 0.12, raggio, altezza, 20, 1, true);
  g.translate(0, -altezza / 2, 0);
  const m = new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, fog: false,
    uniforms: { forza: { value: 0.1 }, colore: { value: new THREE.Color('#ffe9c4') } },
    vertexShader: 'varying vec2 vU; varying vec3 vN; varying vec3 vV; void main() { vU = uv; vN = normalize(normalMatrix * normal); vec4 p = modelViewMatrix * vec4(position, 1.0); vV = normalize(-p.xyz); gl_Position = projectionMatrix * p; }',
    fragmentShader: `uniform float forza; uniform vec3 colore; varying vec2 vU; varying vec3 vN; varying vec3 vV;
      void main() { float lato = pow(abs(dot(normalize(vN), normalize(vV))), 1.6); float giu = smoothstep(1.0, 0.0, vU.y) * smoothstep(0.0, 0.08, vU.y);
        gl_FragColor = vec4(colore, forza * lato * giu); }`,
  });
  const mesh = new THREE.Mesh(g, m); mesh.renderOrder = 5; mesh.frustumCulled = false;
  return mesh;
}

// ---- dov'è l'aereo quando è parcheggiato: ruote sul pavimento, assetto a tre punti ----
// Stesse formule di grafica/rullaggio.js (posa): a terra l'aereo ruota di `riposo` attorno all'asse delle ruote principali, che restano sul pavimento.
// id: l'aereo; fuori: quaternione e posizione scritti qui (l'aereo guarda verso `dir`, angolo attorno alla verticale, 0 = muso verso −z)
const qA = new THREE.Quaternion(), qB = new THREE.Quaternion(), qFi = new THREE.Quaternion(), vA = new THREE.Vector3(), vB = new THREE.Vector3(), asseX = new THREE.Vector3(1, 0, 0), asseY = new THREE.Vector3(0, 1, 0);
export function posaParcheggiato(id, dir, x, z, fuoriPos, fuoriQ) {
  const h = (AEREI[id] && AEREI[id].ruote) || 1.5, g = RUOTE_GEO[id] || RUOTE_GEO_RISERVA, fi = (ASSETTO[id] || ASSETTO_RISERVA).riposo;
  qA.setFromAxisAngle(asseY, dir);
  qB.copy(qA).multiply(qFi.setFromAxisAngle(asseX, fi));
  vA.set(0, -h, g.asse).applyQuaternion(qA);        // dove sono le ruote, senza assetto
  vB.set(0, -h, g.asse).applyQuaternion(qB);        // dove andrebbero con l'assetto
  fuoriPos.set(x + vA.x - vB.x, h + vA.y - vB.y, z + vA.z - vB.z);
  fuoriQ.copy(qB);
}

// la scala del capannone per un aereo di questa apertura (m) e per una camera a distanza d (m): la camera deve stare dentro, nel margine
export const scalaPer = (apertura, d = 0) => Math.max(HANGAR.scalaMin, (apertura || 12) * HANGAR.scalaPerApertura, d / (HANGAR.margine * 0.5 * 31.4));

// ---- la camera: gira attorno all'aereo, sempre dentro la sala ----
// o: { dx, dz (direzione orizzontale dall'aereo alla camera, unitaria), apertura, lunghezza (m), lw, lh (il posto libero, frazioni dello schermo), aspetto, y (quota del centro dell'aereo) }
// h: l'hangar (creaHangar3d). Torna la distanza voluta (la scala del capannone si regola su quella: h.imposta). Se la parete è più vicina la camera si ferma lì e allarga il campo
const vC = new THREE.Vector3();
export function posaCamera(camera, h, o) {
  const largo = o.aspetto >= 1;
  const fov = largo ? HANGAR.fov.largo : HANGAR.fov.stretto;
  const raggio = Math.max(o.apertura, o.lunghezza) * 0.53;
  const mezzo = Math.tan(fov * Math.PI / 360) * Math.min(o.aspetto * (o.lw || 1), 1.25 * (o.lh || 1));
  const voluta = Math.max(9, raggio / (mezzo * 0.8));
  // fin dove arriva la sala lungo questa direzione (l'aereo sta nell'origine; il capannone ha il centro a z = -stato.z)
  const k = h.stato.scala, mx = 0.5 * h.dimensioni.x * k * HANGAR.margine, mz = 0.5 * h.dimensioni.z * k * HANGAR.margine, zc = -h.stato.z;
  const sx = o.dx, cz = o.dz;
  const tx = Math.abs(sx) > 1e-4 ? mx / Math.abs(sx) : Infinity;
  const tz = Math.abs(cz) > 1e-4 ? (cz > 0 ? zc + mz : mz - zc) / Math.abs(cz) : Infinity;
  const d = Math.max(4, Math.min(voluta, tx, tz));
  h.stato.dist = d;
  camera.fov = Math.min(80, 2 * Math.atan(Math.tan(fov * Math.PI / 360) * voluta / d) * 180 / Math.PI);
  camera.near = 0.3; camera.far = 3000;
  camera.position.set(sx * d, HANGAR.altezzaCamera + HANGAR.salitaCamera * d, cz * d);
  camera.up.set(0, 1, 0);
  camera.lookAt(vC.set(0, o.y, 0));
  return voluta;
}

export function creaHangar3d({ renderer, q, riflessi = null }) {
  const scena = new THREE.Scene();
  scena.background = new THREE.Color(COLORI.aria);
  scena.fog = new THREE.FogExp2(new THREE.Color(COLORI.aria), 0.004);
  const pbr = q.modelli === 'pbr';
  const radice = new THREE.Group();   // tutto ciò che si ingrandisce con l'aereo: capannone, lampade, colonne di luce
  scena.add(radice);
  const ambienteHangar = ambiente(renderer);
  const dome = cielo(); scena.add(dome);

  // il capannone vero (Meshy): arriva quando il file è scaricato (ogniModello); fino ad allora la sala è vuota ma il pavimento c'è
  let edificio = null;
  const dimensioni = new THREE.Vector3(31.4, 9.4, 34);   // larghezza (x), altezza (y), profondità (z) a scala 1; si rimisurano dal modello
  const pronto = { v: false };
  const smetti = ogniModello((nome, g) => {
    if (nome !== 'hangar' || edificio) return;
    // una copia del materiale del capannone delle basi (lo stesso Meshy, la stessa texture), tutta nostra: la luce qui è un'altra
    const base = materialeModello(g, q.modelli, null);
    const mat = Array.isArray(base) ? base.map(copiaVestito) : copiaVestito(base);
    for (const x of [].concat(mat)) { x.envMap = null; if (x.color) x.color.setScalar(1.12); }
    edificio = new THREE.Mesh(g, mat);
    edificio.name = 'Capannone';
    g.computeBoundingBox(); g.boundingBox.getSize(dimensioni);
    edificio.frustumCulled = false;
    radice.add(edificio);
    pronto.v = true;
  });

  // il pavimento (tutto attorno, fino lontano: fuori dal portone c'è il piazzale)
  const cemento = texturaCemento(); cemento.repeat.set(500, 500);
  const matPav = pbr
    ? new THREE.MeshStandardMaterial({ map: cemento, roughness: 0.62, metalness: 0, envMap: ambienteHangar, envMapIntensity: 0.5 })
    : new THREE.MeshLambertMaterial({ map: cemento });
  const pavimento = new THREE.Mesh(new THREE.PlaneGeometry(4000, 4000).rotateX(-Math.PI / 2), matPav);
  pavimento.receiveShadow = !!q.ombre; scena.add(pavimento);

  // la pedana dipinta e l'ombra morbida
  const pedana = new THREE.Mesh(new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ map: texturaPedana(), transparent: true, opacity: 0.9, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2, fog: false }));
  pedana.position.y = 0.02; pedana.renderOrder = 1; scena.add(pedana);
  const ombra = new THREE.Mesh(new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ map: texturaOmbra(), transparent: true, opacity: 0.8, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3, polygonOffsetUnits: -3, fog: false }));
  ombra.position.y = 0.03; ombra.renderOrder = 2; scena.add(ombra);

  // le luci: il cielo del capannone (caldo sopra, grigio sotto), tre lampade sopra l'aereo, il chiarore del portone da davanti
  const emisfero = new THREE.HemisphereLight('#e9eef2', '#6f7274', 0.95); scena.add(emisfero);
  const lampade = [];
  for (const [x, z, k] of [[0, 0, 1], [-0.28, -0.22, 0.7], [0.28, 0.2, 0.7]]) {
    const l = new THREE.SpotLight('#ffecd0', HANGAR.lampade.intensita * k, 0, HANGAR.lampade.angolo, HANGAR.lampade.penombra, 2);
    l.userData = { x, z, base: HANGAR.lampade.intensita * k };
    radice.add(l, l.target);
    lampade.push(l);
  }
  if (q.ombre) {
    const l = lampade[0]; l.castShadow = true;
    l.shadow.mapSize.set(q.ombre, q.ombre); l.shadow.camera.near = 3; l.shadow.camera.far = 60; l.shadow.bias = -0.0004; l.shadow.normalBias = 0.05;
  }
  ombra.visible = !q.ombre;
  const portone = new THREE.DirectionalLight('#dfe9f2', 0.55); portone.position.set(0.25, 1.6, 0.8);   // alta: se è bassa le ali la specchiano verso la camera e diventano bianche scena.add(portone, portone.target);
  const retro = new THREE.DirectionalLight('#ffe3c0', 0.45); retro.position.set(-0.6, 0.4, -1); scena.add(retro, retro.target);
  const colonne = lampade.map(l => { const c = coloLuce(1, 1); c.userData.l = l; radice.add(c); return c; });

  // il pulviscolo che brilla nella luce: poche decine di punti che salgono piano
  const NP = 70, pos = new Float32Array(NP * 3), vel = new Float32Array(NP);
  let seme = 3; const caso = () => (seme = (seme * 16807) % 2147483647) / 2147483647;
  for (let i = 0; i < NP; i++) { pos[i * 3] = (caso() - 0.5) * 24; pos[i * 3 + 1] = caso() * 9; pos[i * 3 + 2] = (caso() - 0.5) * 24; vel[i] = 0.04 + caso() * 0.08; }
  const gp = new THREE.BufferGeometry(); gp.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  const polvere = new THREE.Points(gp, new THREE.PointsMaterial({ map: texturaGranello(), size: 0.16, transparent: true, opacity: 0.5, depthWrite: false, blending: THREE.AdditiveBlending, sizeAttenuation: true, fog: false }));
  polvere.frustumCulled = false; scena.add(polvere);

  // ---- lo stato: la scala attuale (si avvicina a quella voluta) e dove sta l'aereo ----
  const stato = { scala: HANGAR.scalaMin, voluta: HANGAR.scalaMin, apertura: 12, x: 0, z: 0 };
  function imposta(apertura, d = 0, subito = false) {
    stato.apertura = apertura || 12;
    stato.voluta = scalaPer(stato.apertura, d);
    if (subito) stato.scala = stato.voluta;
  }
  function dispone() {
    const k = stato.scala;
    radice.scale.setScalar(k);
    stato.z = HANGAR.fondo * dimensioni.z * k;   // l'aereo sta qui (z del mondo); il capannone si sposta di conseguenza, l'aereo resta nell'origine
    radice.position.set(0, 0, -stato.z);
    // le lampade: sopra l'aereo, sotto le capriate (nel riferimento del capannone, che è scalato)
    const alt = dimensioni.y * 0.84;
    for (const l of lampade) {
      l.position.set(l.userData.x * dimensioni.x, alt, l.userData.z * dimensioni.z + stato.z / k);
      l.target.position.set(l.userData.x * dimensioni.x * 0.4, 0, l.userData.z * dimensioni.z * 0.4 + stato.z / k);
      l.intensity = l.userData.base * k * k;
    }
    for (const c of colonne) { const l = c.userData.l; c.position.copy(l.position); c.scale.set(1, alt, 1); c.scale.x = c.scale.z = alt * Math.tan(HANGAR.lampade.angolo) * 0.95; }
  }
  dispone();

  // ---- a ogni fotogramma: la scala si assesta, il pulviscolo sale, il cielo segue la camera ----
  function aggiorna(dt, camera, p, ferma) {
    if (Math.abs(stato.voluta - stato.scala) > 1e-3) { stato.scala += (stato.voluta - stato.scala) * (1 - Math.exp(-dt * 6)); dispone(); }
    dome.position.copy(camera.position);
    if (!ferma) {
      for (let i = 0; i < NP; i++) { pos[i * 3 + 1] += vel[i] * dt; if (pos[i * 3 + 1] > 9.4 * stato.scala) pos[i * 3 + 1] = 0; }
      gp.attributes.position.needsUpdate = true;
    }
    polvere.position.set(p.x, 0, p.z); polvere.scale.setScalar(Math.max(1, stato.scala * 0.8));
  }

  // la pedana e l'ombra seguono l'aereo (centro in x, z, grande come la sua apertura)
  function posaSegni(x, z, apertura, lunghezza, dir = 0, ox = 0, oz = 0) {
    const r = Math.max(apertura, lunghezza) * 1.08;
    pedana.position.set(ox, 0.02, oz); pedana.scale.set(r, 1, r);
    ombra.position.set(x, 0.03, z); ombra.scale.set(apertura * 1.15, 1, lunghezza * 1.15); ombra.rotation.y = dir;
  }

  // le luci e le superfici lette dalla scena principale: la mappa d'ambiente va sui materiali dell'aereo mentre l'hangar è aperto
  function libera() {
    smetti();
    scena.traverse(o => {
      if (o === edificio) return;   // la geometria del capannone è quella condivisa con le basi: non si butta
      o.geometry?.dispose();
      for (const m of [].concat(o.material || [])) { m.map?.dispose(); m.dispose(); }
    });
    ambienteHangar.dispose();
  }

  return { scena, radice, stato, imposta, dispone, aggiorna, posaSegni, libera, ambiente: ambienteHangar, pronto: () => pronto.v, dimensioni, lampade, polvere, pedana, ombra, pavimento, portone, retro, emisfero };
}

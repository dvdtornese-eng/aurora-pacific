// Aurora Squadron: Pacific 1942 — i segni 3D della scuola di volo (16/12 sera, Davide: «segnali a schermo chiarissimi, oggetti
// 3D come in tutti i giochi, da rosso a verde quando l'utente lo fa»).
//
// (18/12, Davide: «le frecce e gli indicatori devono stare di fronte all'aereo, non dietro, tra aereo e telecamera: altrimenti
// non vedo nulla») Prima erano una scena a parte disegnata sopra l'immagine finita, a un palmo dalla camera e grandi un terzo
// dello schermo: coprivano l'ala e il muso. Ora i segni stanno DENTRO la scena, nel mondo, DAVANTI al muso in profondità:
//   - il punto di riferimento è 250 m davanti al muso (DAVANTI_MUSO), dove guarda anche il mirino; frecce e anelli stanno alla
//     sua profondità o più lontano, mai meno di OLTRE_AEREO (40 m) più lontano dell'aereo dalla camera (da dietro, in cabina,
//     di lato: ogni visuale);
//   - sono più piccoli di prima (circa un sesto dell'altezza dello schermo) e si dispongono attorno al mirino, nella fascia di
//     cielo e di mare sopra l'aereo; non stanno mai tra la camera e l'aereo;
//   - come i rombi sopra i bersagli (grafica/segni.js) si disegnano sopra a tutto (niente profondità) ma MAI sopra il proprio
//     aereo: lui scrive 1 nello stencil (marcaStencil in scena.js) e i segni si disegnano solo dove lo stencil non è 1. Chi vola
//     con l'aereo in mezzo ai segni lo vede intero, davanti a loro.
// Cosa si vede:
//   - frecce 3D a sinistra / a destra / in alto / in basso del mirino, ognuna rossa finché il giocatore non fa quella cosa e
//     verde mentre la fa (sim/scuola.js: `ok` di ogni segno);
//   - un anello 3D sul bersaglio (o sulla pista), rosso finché il muso non ci punta, verde quando è allineato; se il
//     bersaglio è fuori dallo schermo l'anello sta sul bordo e una freccia dice da che parte girare.
// I tasti (BOOST, BRAKE, EVADE, FIRE, GEAR, ORDER) e il titolo del passo stanno nell'HTML (#scuola-segno, main.js).
// Solo grafica: non legge né scrive la simulazione. Si disegna solo nella scuola. Colori fino a 1: il bagliore della
// post-produzione non li accende. La prova `strumenti/controlla-segni-scuola.mjs` (nella build) misura le distanze.
import * as THREE from 'three';

const ROSSO = new THREE.Color(0xff3b30), VERDE = new THREE.Color(0x30d158), BIANCO = new THREE.Color(0xffffff);
// il punto attorno a cui si dispongono i segni: tanti metri davanti al muso, lungo la rotta (dove guarda il mirino)
export const DAVANTI_MUSO = 250;
// quanto, al meno, i segni stanno più lontano dell'aereo dalla camera (metri): oltre l'aereo, mai nel tratto camera-aereo
export const OLTRE_AEREO = 40;

// una freccia piatta che punta in su (+Y), con un po' di spessore e il bordo smussato
function geometriaFreccia() {
  const f = new THREE.Shape();
  f.moveTo(0, 1); f.lineTo(0.92, 0.1); f.lineTo(0.38, 0.1); f.lineTo(0.38, -1); f.lineTo(-0.38, -1); f.lineTo(-0.38, 0.1); f.lineTo(-0.92, 0.1); f.closePath();
  const g = new THREE.ExtrudeGeometry(f, { depth: 0.32, bevelEnabled: true, bevelThickness: 0.07, bevelSize: 0.06, bevelSegments: 2 });
  g.translate(0, 0, -0.16);
  return ombreggia(g);
}
// l'ombra si cuoce nei vertici (nella scena del gioco la luce cambia con l'ora e di notte sarebbero nere): la faccia davanti
// è piena, i fianchi e lo smusso un po' più scuri, come una luce che viene da in alto a sinistra
function ombreggia(g) {
  g.computeVertexNormals();
  const n = g.attributes.normal, c = new Float32Array(n.count * 3), L = new THREE.Vector3(-0.35, 0.55, 0.75).normalize(), pieno = L.z;
  for (let i = 0; i < n.count; i++) {
    const d = Math.max(0, (n.getX(i) * L.x + n.getY(i) * L.y + n.getZ(i) * L.z) / pieno);
    const k = 0.5 + 0.5 * Math.min(1, d);
    c[i * 3] = c[i * 3 + 1] = c[i * 3 + 2] = k;
  }
  g.setAttribute('color', new THREE.BufferAttribute(c, 3));
  return g;
}
// sopra a tutto ma non sopra il proprio aereo (lo stencil: vedi grafica/segni.js e marcaStencil in scena.js)
function materiale() {
  return new THREE.MeshBasicMaterial({
    color: ROSSO.clone(), vertexColors: true, transparent: true, depthTest: false, depthWrite: false, fog: false, toneMapped: false,
    stencilWrite: true, stencilWriteMask: 0, stencilFunc: THREE.NotEqualStencilFunc, stencilRef: 1, stencilFuncMask: 0xff,
    stencilFail: THREE.KeepStencilOp, stencilZFail: THREE.KeepStencilOp, stencilZPass: THREE.KeepStencilOp,
  });
}

// scena: la scena del gioco (i segni ci stanno dentro, in un gruppo); camera: la camera del gioco
export function creaSegni(scena, camera) {
  const gruppo = new THREE.Group(); gruppo.name = 'segni-scuola'; gruppo.visible = false;
  scena.add(gruppo);
  const freccia = geometriaFreccia();
  const anello = ombreggia(new THREE.TorusGeometry(1, 0.11, 14, 48));

  // le «caselle»: tre frecce e due anelli (+ la freccia che dice da che parte), riusati a ogni fotogramma
  const mk = (geo, n) => Array.from({ length: n }, () => {
    const m = new THREE.Mesh(geo, materiale()); m.visible = false; m.userData.col = 0; m.frustumCulled = false; m.renderOrder = 12; gruppo.add(m); return m;
  });
  const frecce = mk(freccia, 3), anelli = mk(anello, 2), anelli2 = mk(anello, 2), punte = mk(freccia, 2);
  const tutte = [...frecce, ...anelli, ...anelli2, ...punte];
  const dir = new THREE.Vector3(), A = new THREE.Vector3(), rel = new THREE.Vector3(), nd = new THREE.Vector3(), cp = new THREE.Vector3(), F = new THREE.Vector3();
  const qLoc = new THREE.Quaternion(), eu = new THREE.Euler();
  let ultima = null;   // le misure dell'ultimo fotogramma, per le prove (misura)
  // dove finisce il cartello col titolo del passo (#scuola-segno, main.js): i segni non vanno sotto di lui. Si rilegge ogni mezzo secondo
  let cartelloFino = 0, cartelloBasso = 0;
  function sottoCartello(tempo) {
    if (typeof document === 'undefined') return 0;
    if (tempo - cartelloFino > 0.5 || tempo < cartelloFino) {
      cartelloFino = tempo;
      const e = document.getElementById('scuola-segno');
      cartelloBasso = e && !e.hidden ? Math.max(0, e.getBoundingClientRect().bottom) : 0;
    }
    return cartelloBasso;
  }

  // colora una casella: ok = 1 verde, 0 rosso, con un passaggio morbido
  function colora(m, ok, dt, lampo) {
    m.userData.col += ((ok ? 1 : 0) - m.userData.col) * (1 - Math.exp(-dt * 14));
    const c = m.material.color.copy(ROSSO).lerp(VERDE, m.userData.col);
    if (lampo) c.lerp(BIANCO, 0.25);
  }
  const ROT = { sx: Math.PI / 2, dx: -Math.PI / 2, su: 0, giu: Math.PI };

  // dati: { segni: [...] } come da segniScuola(s); vista: { aereo: l'Object3D dell'aereo, visibile: si vede? } ; w, h: la tela in
  // pixel; fatto: lampo «passo finito». Va chiamata PRIMA di disegnare la scena (i segni sono nella scena).
  function aggiorna(dati, vista, w, h, tempo, dt, fatto) {
    for (const m of tutte) m.visible = false;
    if (!dati) { gruppo.visible = false; ultima = null; return; }
    gruppo.visible = true;
    camera.updateMatrixWorld();
    camera.getWorldDirection(dir);
    const tanMezzo = Math.tan(THREE.MathUtils.degToRad(camera.fov / 2));
    const aereoPos = vista.aereo.position;
    // quanto sta lontano l'aereo dalla camera (0 se non si vede: cabina)
    const dAereo = vista.visibile ? camera.position.distanceTo(aereoPos) : 0;
    // il punto davanti al muso, e quanto è lontano lungo l'asse della camera
    F.set(0, 0, -1).applyQuaternion(vista.aereo.quaternion);
    A.copy(aereoPos).addScaledVector(F, DAVANTI_MUSO);
    const profAnc = rel.copy(A).sub(camera.position).dot(dir);
    // la profondità dei segni: quella del punto davanti al muso, e sempre almeno OLTRE_AEREO oltre l'aereo
    const Zs = Math.max(profAnc, dAereo + OLTRE_AEREO);
    let ax = 0.5, ay = 0.3;
    if (profAnc > 1) { nd.copy(A).project(camera); ax = (nd.x + 1) / 2; ay = (1 - nd.y) / 2; }
    ax = Math.min(0.9, Math.max(0.1, ax)); ay = Math.min(0.6, Math.max(0.16, ay));

    // le misure in pixel: l'altezza di una freccia e il raggio di un anello (un sesto dell'altezza, mai più larga di un terzo)
    const s = Math.min(0.17 * h, 0.3 * w, 210), r0 = Math.min(0.085 * h, 0.15 * w, 66);
    const alto = sottoCartello(tempo);   // pixel dall'alto: sotto il cartello del titolo
    const mis = { dAereo, Zs, w, h, s, r0, alto, segni: [] };
    // mette una casella a (px, py) pixel dall'angolo in alto a sinistra, a profondità z lungo l'asse della camera, grande
    // `mezza` pixel (mezza altezza della freccia, o raggio dell'anello), girata come la camera più una rotazione propria
    const metti = (m, px, py, z, mezza, rx, ry, rz) => {
      const mH = z * tanMezzo, mW = mH * camera.aspect;
      cp.set((px / w * 2 - 1) * mW, (1 - py / h * 2) * mH, -z);
      m.position.copy(camera.localToWorld(cp));
      m.quaternion.copy(camera.quaternion).multiply(qLoc.setFromEuler(eu.set(rx, ry, rz)));
      m.scale.setScalar(mezza * (2 * mH / h));
      m.visible = true;
      mis.segni.push({ x: px, y: py, z, mezza, dist: m.position.distanceTo(camera.position) });
    };
    let fi = 0, ai = 0;
    const pulsa = 1 + 0.07 * Math.sin(tempo * 7);
    for (const g of dati.segni) {
      const ok = fatto || g.ok;
      if (g.t in ROT && fi < frecce.length) {
        const m = frecce[fi++];
        const d = g.t === 'sx' ? [-1, 0] : g.t === 'dx' ? [1, 0] : g.t === 'su' ? [0, -1] : [0, 1];   // in pixel: y verso il basso
        // sta accanto al mirino dalla parte che dice (su e giù: sopra il mirino), e «spinge» piano in quella direzione
        const spinta = ok ? 0 : Math.sin(tempo * 6) * 0.09 * s;
        const lato = d[0] !== 0 ? 0.85 * s : 0.1 * s;
        let px = ax * w + d[0] * (lato + spinta), py = ay * h + d[1] * (lato + spinta);
        // tutta la freccia dentro lo schermo (con un po' di margine per il dondolio) e sotto il cartello del titolo
        px = Math.min(w - 0.65 * s, Math.max(0.65 * s, px)); py = Math.min(h - 0.65 * s, Math.max(Math.max(0.65 * s, alto + 0.65 * s), py));
        metti(m, px, py, Zs, s * 0.5 * (ok ? 1.12 : pulsa), 0.25 * Math.sin(tempo * 1.7), 0.5 * Math.sin(tempo * 1.3), ROT[g.t]);
        colora(m, ok, dt, fatto);
        mis.segni[mis.segni.length - 1].t = g.t;
      } else if ((g.t === 'bersaglio' || g.t === 'meta') && ai < anelli.length) {
        // l'anello sta sul bersaglio (sullo schermo dov'è), alla sua profondità ma mai prima di OLTRE_AEREO oltre l'aereo e mai
        // oltre quella dei segni
        rel.set(g.x, g.y, g.z).sub(camera.position);
        const prof = rel.dot(dir);
        nd.set(g.x, g.y, g.z).project(camera);
        let sx = (nd.x + 1) / 2, sy = (1 - nd.y) / 2;
        if (prof <= 1) { sx = 1 - sx; sy = 1 - sy; }   // dietro la camera: dalla parte opposta
        // fuori dallo schermo (o dietro): l'anello sta sul bordo e una freccia dice da che parte girare
        let fuori = prof <= 1 || sx < 0 || sx > 1 || sy < 0 || sy > 1;
        const raggio = r0 * (g.t === 'meta' ? 1.25 : 1) * (ok ? 1.1 : 1 + 0.12 * Math.sin(tempo * 6));
        // tutto l'anello dentro lo schermo (e sotto il cartello): se il bersaglio è fuori, l'anello sta sul bordo
        const m = raggio * 1.25 + 2;
        const px = Math.min(w - m, Math.max(m, sx * w)), py = Math.min(Math.min(h - m, 0.86 * h), Math.max(Math.max(m, alto + m, 0.14 * h), sy * h));
        const z = fuori ? Zs : Math.min(Zs, Math.max(prof, dAereo + OLTRE_AEREO));
        const r = anelli[ai], r2 = anelli2[ai]; ai++;
        metti(r, px, py, z, raggio, 0, 0, 0);
        metti(r2, px, py, z, raggio * 0.58, 0, 0, tempo * 1.2);
        mis.segni[mis.segni.length - 2].t = mis.segni[mis.segni.length - 1].t = g.t;
        colora(r, ok, dt, fatto); colora(r2, ok, dt, fatto);
        if (fuori && !ok) {
          // la freccia sul bordo: punta dal centro dello schermo verso l'anello
          const pm = punte[ai - 1];
          const ang = Math.atan2(-(py - h / 2), px - w / 2);   // y verso l'alto
          metti(pm, px - Math.cos(ang) * raggio * 1.7, py + Math.sin(ang) * raggio * 1.7, z, raggio * 0.6, 0, 0, ang - Math.PI / 2);
          mis.segni[mis.segni.length - 1].t = 'punta';
          colora(pm, false, dt, false);
        }
      }
    }
    ultima = mis;
  }

  function nascondi() { gruppo.visible = false; for (const m of tutte) m.visible = false; ultima = null; }
  // per le prove: dove stanno i segni rispetto alla camera e all'aereo (m lungo l'asse della camera, pixel dello schermo)
  const misura = () => ultima && JSON.parse(JSON.stringify(ultima));
  return { aggiorna, nascondi, misura, gruppo, materiali: () => tutte.map(m => m.material) };
}

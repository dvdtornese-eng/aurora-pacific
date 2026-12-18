// Pacific 1942 — i danni dell'aereo del GIOCATORE che si vedono e si sentono (16/12). Solo grafica: qui si usa Math liberamente
// e non si scrive nella simulazione (legge salute e ali, che ferisci() in sim/nemici.js tiene aggiornate).
//   · fori sulla lamiera: dischi scuri appoggiati al modello (un solo InstancedMesh figlio del gruppo dell'aereo), trovati con
//     raggi dall'alto sul modello vero; più danno, più fori, e vanno più sull'ala colpita
//   · olio sul parabrezza: un canvas 2D piccolo sopra il mondo (sotto l'HUD), macchie che si allargano con le colate
//   · tosse del motore: gli istanti li decide `creaTosse` (il suono e lo scossone li fanno main.js e audio/gioco.js)
import * as THREE from 'three';

const MAXFORI = 24;
const lim = (x, a, b) => (x < a ? a : x > b ? b : x);

// fori: gruppo = il gruppo dell'aereo; chiave cambia con il modello (si ricalcola l'ingombro e si tolgono i fori)
export function creaForiAereo(gruppo, max = MAXFORI) {
  const im = new THREE.InstancedMesh(new THREE.CircleGeometry(1, 7),
    new THREE.MeshBasicMaterial({ color: 0x0c0a08, side: THREE.DoubleSide, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }), max);
  im.count = 0; im.visible = false; im.frustumCulled = false; im.renderOrder = 2; im.raycast = () => {};
  gruppo.add(im);
  const raggio = new THREE.Raycaster(), box = new THREE.Box3(), dim = new THREE.Vector3(), cen = new THREE.Vector3();
  const o = new THREE.Vector3(), d = new THREE.Vector3(), n = new THREE.Vector3(), qI = new THREE.Quaternion(), qF = new THREE.Quaternion();
  const Z = new THREE.Vector3(0, 0, 1), M = new THREE.Matrix4(), P = new THREE.Vector3(), S = new THREE.Vector3(), UNO = new THREE.Vector3(1, 1, 1);
  let chiave = null, pronto = false;
  function misura() {
    // l'ingombro del modello nel suo riferimento (gruppo fermo all'origine, senza i fori)
    const p0 = gruppo.position.clone(), q0 = gruppo.quaternion.clone(), vis = im.visible;
    gruppo.position.set(0, 0, 0); gruppo.quaternion.identity(); im.visible = false; gruppo.updateMatrixWorld(true);
    box.setFromObject(gruppo); box.getSize(dim); box.getCenter(cen);
    gruppo.position.copy(p0); gruppo.quaternion.copy(q0); im.visible = vis; gruppo.updateMatrixWorld(true);
    pronto = dim.x > 2 && dim.z > 2;
  }
  function azzera() { im.count = 0; im.visible = false; }
  // un foro in più: sull'ala `lato` (0 sinistra, 1 destra) con probabilità pari al suo danno, se no sulla fusoliera
  function aggiungi(ala) {
    if (!pronto || im.count >= max) return false;
    const tot = ala[0] + ala[1];
    const sulAla = Math.random() < 0.35 + 0.5 * Math.min(1, tot);
    const lato = tot > 0 ? (Math.random() * tot < ala[1] ? 1 : -1) : (Math.random() < 0.5 ? 1 : -1);
    for (let prova = 0; prova < 10; prova++) {
      const x = cen.x + (sulAla ? lato * (0.18 + 0.72 * Math.random()) * dim.x / 2 : (Math.random() - 0.5) * dim.x * 0.12);
      const z = cen.z + (Math.random() - 0.5) * dim.z * (sulAla ? 0.35 : 0.8);
      o.set(x, box.max.y + 1, z); gruppo.localToWorld(o);
      d.set(0, -1, 0).applyQuaternion(gruppo.quaternion);
      raggio.set(o, d);
      const colpi = raggio.intersectObject(gruppo, true);
      const c = colpi.find(h => h.face && h.object.visible !== false);
      if (!c) continue;
      n.copy(c.face.normal).transformDirection(c.object.matrixWorld);
      if (n.dot(d) > 0) n.negate();
      qI.copy(gruppo.quaternion).invert();
      n.applyQuaternion(qI).normalize();
      P.copy(c.point); gruppo.worldToLocal(P); P.addScaledVector(n, dim.x * 0.0015);
      qF.setFromUnitVectors(Z, n);
      const r = dim.x * (sulAla ? 0.008 + 0.01 * Math.random() : 0.006 + 0.008 * Math.random());
      S.set(r, r * (0.8 + 0.4 * Math.random()), r);
      M.compose(P, qF, S); im.setMatrixAt(im.count++, M); im.visible = true; im.instanceMatrix.needsUpdate = true;
      return true;
    }
    return false;
  }
  // salute 0-100 e ali: i fori che dovrebbero esserci. Uno per fotogramma al massimo
  function aggiorna(s, modello, visibile) {
    if (modello !== chiave) { chiave = modello; pronto = false; azzera(); }
    const voluti = s.salute >= 96 ? 0 : Math.min(max, Math.round((100 - s.salute) / 100 * 22 + (s.ala[0] + s.ala[1]) * 3));
    // i fori si tolgono solo a aereo riparato (la salute risale piano da sola: non si ricomincia ogni volta che cala il numero)
    if (voluti === 0) { if (im.count) azzera(); return; }
    if (im.count < voluti && visibile) {
      if (!pronto) misura();
      gruppo.updateMatrixWorld(true);
      aggiungi(s.ala);
    }
  }
  return { aggiorna, azzera, mesh: im };
}

// olio sul parabrezza: macchie scure che si allargano, con una colata che sale verso il bordo (l'aria le spinge indietro e
// in alto). Un canvas piccolo (320×180) allargato dal CSS: i bordi morbidi sono quelli giusti per l'olio
export function creaOlio(tela) {
  const W = 320, H = 180;
  tela.width = W; tela.height = H;
  const g = tela.getContext('2d');
  let macchie = [], crepe = [], sporco = false, ultima = 0, colpiVisti = 0;
  const quante = salute => (salute >= 72 ? 0 : Math.min(10, 1 + Math.floor((72 - salute) / 7)));
  function disegna(tempo) {
    g.clearRect(0, 0, W, H);
    let cresce = false;
    // le crepe del vetro: una stella di raggi sottili con una scheggiatura bianca al centro (una per colpo preso)
    for (const c of crepe) {
      const e = lim((tempo - c.nato) / 0.25, 0, 1);
      if (e < 1) cresce = true;
      g.lineCap = 'round';
      for (const r of c.raggi) {
        const l = r.l * e;
        g.strokeStyle = 'rgba(235,245,250,0.55)'; g.lineWidth = 1.1;
        g.beginPath(); g.moveTo(c.x, c.y); g.lineTo(c.x + Math.cos(r.a) * l * 0.5 + r.k, c.y + Math.sin(r.a) * l * 0.5); g.lineTo(c.x + Math.cos(r.a + r.s) * l, c.y + Math.sin(r.a + r.s) * l); g.stroke();
        g.strokeStyle = 'rgba(20,30,34,0.35)'; g.lineWidth = 0.6;
        g.beginPath(); g.moveTo(c.x + 0.8, c.y + 0.8); g.lineTo(c.x + Math.cos(r.a + r.s) * l + 0.8, c.y + Math.sin(r.a + r.s) * l + 0.8); g.stroke();
      }
      // un cerchio spezzato intorno al punto d'urto
      g.strokeStyle = 'rgba(235,245,250,0.4)'; g.lineWidth = 0.9; g.beginPath(); g.arc(c.x, c.y, c.r0 * e, 0.3, 4.4); g.stroke();
      g.fillStyle = 'rgba(255,255,255,0.7)'; g.beginPath(); g.arc(c.x, c.y, 1.6, 0, 6.2832); g.fill();
    }
    for (const m of macchie) {
      const e = lim((tempo - m.nato) / m.durata, 0, 1), k = 1 - (1 - e) * (1 - e);   // si allarga piano, poi si ferma
      if (e < 1) cresce = true;
      const r = m.r * (0.35 + 0.65 * k);
      // la colata: una curva dal centro della macchia verso l'alto e fuori, sottile, che si allunga con k
      g.lineCap = 'round';
      g.strokeStyle = 'rgba(34,22,8,0.42)';
      g.lineWidth = Math.max(1.5, r * 0.3);
      g.beginPath(); g.moveTo(m.x, m.y);
      g.quadraticCurveTo(m.x + m.dx * 0.5 * k + m.curva * k * 14, m.y - m.dy * 0.45 * k, m.x + m.dx * k, m.y - m.dy * k);
      g.stroke();
      // il corpo: scuro e denso al centro, ambra trasparente ai bordi (l'olio contro luce)
      const gr = g.createRadialGradient(m.x, m.y, 0, m.x, m.y, r);
      gr.addColorStop(0, 'rgba(20,13,5,0.82)'); gr.addColorStop(0.62, 'rgba(46,29,10,0.68)'); gr.addColorStop(0.9, 'rgba(96,62,20,0.38)'); gr.addColorStop(1, 'rgba(96,62,20,0)');
      g.fillStyle = gr; g.beginPath(); g.arc(m.x, m.y, r, 0, 6.2832); g.fill();
      // un riflesso piccolo, come una goccia grassa
      g.fillStyle = 'rgba(255,236,190,0.16)'; g.beginPath(); g.arc(m.x - r * 0.3, m.y - r * 0.3, r * 0.22, 0, 6.2832); g.fill();
    }
    sporco = cresce;
  }
  // salute 0-100; visibileInCabina: con quanta forza si vede (1 in cabina, meno con la lente della camera)
  // colpi: quanti colpi ha preso l'aereo (s.colpiPresi); a ogni colpo nuovo una crepa e, se la salute è bassa, una spruzzata d'olio
  function aggiorna(salute, tempo, forza, colpi = 0) {
    const n = quante(salute);
    if (colpi < colpiVisti || salute >= 96) { if (crepe.length) { crepe = []; sporco = true; } }
    while (colpiVisti < colpi) {
      colpiVisti++;
      if (crepe.length >= 6) crepe.shift();
      const x = W * (0.3 + Math.random() * 0.42), y = H * (0.12 + Math.random() * 0.45), nr = 5 + Math.floor(Math.random() * 4);
      const raggi = []; for (let k = 0; k < nr; k++) raggi.push({ a: k / nr * 6.2832 + Math.random() * 0.5, l: H * (0.1 + Math.random() * 0.22), s: (Math.random() - 0.5) * 0.5, k: (Math.random() - 0.5) * 6 });
      crepe.push({ x, y, nato: tempo, raggi, r0: H * (0.03 + Math.random() * 0.03) });
      sporco = true;
      if (salute < 85 && macchie.length < 12) macchie.push({ x: x + (Math.random() - 0.5) * 30, y: y + (Math.random() - 0.5) * 20, r: H * (0.04 + Math.random() * 0.05), nato: tempo, durata: 0.5 + Math.random() * 1.2, dx: (Math.random() - 0.5) * 40, dy: 8 + Math.random() * 22, curva: Math.random() - 0.5 });
    }
    if (colpi < colpiVisti) colpiVisti = colpi;
    if (n === 0 && macchie.length) { macchie = []; sporco = true; }
    while (macchie.length < n) {
      // dentro la parte di vetro che si vede (la cornice del tettuccio copre i lati e il fondo); la colata va verso l'alto e al lato più vicino
      const x = W * (0.3 + Math.random() * 0.42), y = H * (0.12 + Math.random() * 0.45);
      const lato = x < W / 2 ? -1 : 1;
      macchie.push({ x, y, r: H * (0.05 + Math.random() * 0.06), nato: tempo, durata: 1.2 + Math.random() * 2.5,
        dx: lato * (6 + Math.random() * 22), dy: 8 + Math.random() * 26, curva: lato * (Math.random() - 0.3) });
      sporco = true;
    }
    if (sporco && tempo - ultima > 0.05) { disegna(tempo); ultima = tempo; }
    const o = macchie.length || crepe.length ? forza : 0;
    if (+tela.style.opacity !== o) tela.style.opacity = o;
  }
  return { aggiorna };
}

// la tosse del motore: ogni tanto, più spesso più è malconcio. aggiorna(salute, tempo, voloAcceso) torna true nell'istante della
// tosse. Sopra il 62% di salute il motore è sano
export function creaTosse() {
  let prossima = 0;
  return function aggiorna(salute, tempo, acceso) {
    if (!acceso || salute >= 62) { prossima = 0; return false; }
    const gravita = lim((62 - salute) / 62, 0, 1);
    if (!prossima) { prossima = tempo + 2 + Math.random() * 3; return false; }
    if (tempo < prossima) return false;
    prossima = tempo + (7 - 5.2 * gravita) * (0.6 + 0.8 * Math.random());
    return true;
  };
}

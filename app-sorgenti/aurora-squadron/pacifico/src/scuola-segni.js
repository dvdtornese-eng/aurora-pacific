// Aurora Squadron: Pacific 1942 — i segni 3D della scuola di volo (16/12 sera, Davide: «segnali a schermo chiarissimi, oggetti
// 3D come in tutti i giochi, da rosso a verde quando l'utente lo fa»).
//
// Una piccola scena three a parte, con la sua camera, disegnata sopra l'immagine finale (dopo gli effetti, vedi scena.js):
//   - frecce 3D grosse a sinistra / a destra / in alto / in basso, ognuna rossa finché il giocatore non fa quella cosa e
//     verde mentre la fa (sim/scuola.js: `ok` di ogni segno);
//   - un anello 3D sul bersaglio (o sulla pista), rosso finché il muso non ci punta, verde quando è allineato; se il
//     bersaglio è fuori dallo schermo l'anello sta sul bordo e una freccia dice da che parte girare.
// I tasti (BOOST, BRAKE, EVADE, FIRE, GEAR, ORDER) e il titolo del passo stanno nell'HTML (#scuola-segno, main.js).
// Solo grafica: non legge né scrive la simulazione. Si disegna solo nella scuola.
import * as THREE from 'three';

const ROSSO = new THREE.Color(0xff3b30), VERDE = new THREE.Color(0x30d158), BIANCO = new THREE.Color(0xffffff);
// (17/12) gli ordini ai gregari NON si vestono come la scuola: ambra → azzurro, anelli sottili, nessuna freccia grande
const AMBRA = new THREE.Color(0xffb020), AZZURRO = new THREE.Color(0x39c5ff);
let palette = [ROSSO, VERDE];
const D = 6;   // distanza dei segni dalla camera dei segni (unità arbitrarie: conta solo il rapporto con l'altezza)

// una freccia piatta che punta in su (+Y), con un po' di spessore e il bordo smussato
function geometriaFreccia() {
  const f = new THREE.Shape();
  f.moveTo(0, 1); f.lineTo(0.92, 0.1); f.lineTo(0.38, 0.1); f.lineTo(0.38, -1); f.lineTo(-0.38, -1); f.lineTo(-0.38, 0.1); f.lineTo(-0.92, 0.1); f.closePath();
  const g = new THREE.ExtrudeGeometry(f, { depth: 0.32, bevelEnabled: true, bevelThickness: 0.07, bevelSize: 0.06, bevelSegments: 2 });
  g.translate(0, 0, -0.16);
  return g;
}
function materiale() {
  return new THREE.MeshStandardMaterial({ color: ROSSO.clone(), emissive: ROSSO.clone(), emissiveIntensity: 0.55, roughness: 0.4, metalness: 0.1, toneMapped: false });
}

export function creaSegni(renderer) {
  const sc = new THREE.Scene();
  const cam = new THREE.PerspectiveCamera(40, 1, 0.1, 50);
  sc.add(new THREE.AmbientLight(0xffffff, 1.4));
  const luce = new THREE.DirectionalLight(0xffffff, 2.2); luce.position.set(-2, 3, 4); sc.add(luce);
  const freccia = geometriaFreccia();
  const anello = new THREE.TorusGeometry(1, 0.11, 14, 48), anelloFino = new THREE.TorusGeometry(1, 0.045, 10, 48);

  // le «caselle»: tre frecce e due anelli (+ la freccia che dice da che parte), riusati a ogni fotogramma
  const mk = (geo, n) => Array.from({ length: n }, () => { const m = new THREE.Mesh(geo, materiale()); m.visible = false; m.userData.col = 0; sc.add(m); return m; });
  const frecce = mk(freccia, 3), anelli = mk(anello, 6), anelli2 = mk(anello, 6), punte = mk(freccia, 6), segna = mk(freccia, 4);
  let t0 = 0;

  // colora una casella: ok = 1 verde, 0 rosso, con un passaggio morbido
  function colora(m, ok, dt, lampo) {
    m.userData.col += ((ok ? 1 : 0) - m.userData.col) * (1 - Math.exp(-dt * 14));
    const c = m.material.color.copy(palette[0]).lerp(palette[1], m.userData.col);
    m.material.emissive.copy(c);
    m.material.emissiveIntensity = 0.5 + 0.5 * m.userData.col + (lampo ? 0.6 : 0);
    if (lampo) c.lerp(BIANCO, 0.25);
  }
  const ROT = { sx: Math.PI / 2, dx: -Math.PI / 2, su: 0, giu: Math.PI };

  // dati: { segni: [...] } come da segniScuola(s); proietta(x,y,z) → { x, y (0..1), davanti }; fatto: lampo «passo finito»
  // (17/12, Davide: «le frecce non devono comparire in primo piano e nascondere l'aereo, devono essere proiettate in profondità
  // di fronte all'aereo») i segni stanno nel mondo: ogni freccia è un punto davanti all'aereo (dati.ref: posizione e muso), proiettato
  // con la camera vera, e piccola come un oggetto lontano 300 m; gli anelli sui bersagli crescono e calano con la distanza.
  const FOV = Math.tan(THREE.MathUtils.degToRad(65 / 2));
  function aggiorna(dati, proietta, w, h, tempo, dt, fatto) {
    cam.aspect = w / h; cam.updateProjectionMatrix();
    const mezzaH = D * Math.tan(THREE.MathUtils.degToRad(cam.fov / 2)), mezzaW = mezzaH * cam.aspect;
    const grande = Math.min(mezzaH * 0.34, mezzaW * 0.34);   // un po' più di un terzo dell'altezza, anche in verticale
    for (const m of [...frecce, ...anelli, ...anelli2, ...punte, ...segna]) m.visible = false;
    if (!dati) return;
    palette = dati.ordini ? [AMBRA, AZZURRO] : [ROSSO, VERDE];
    let fi = 0, ai = 0, si = 0;
    const R = dati.ref, scala = (raggio, d) => Math.min(mezzaH * 0.3, Math.max(mezzaH * 0.035, raggio / (Math.max(d, 30) * FOV) * mezzaH));
    const dist = (x, y, z) => R ? Math.hypot(x - R.x, y - R.y, z - R.z) : 400;
    // un punto del mondo → posizione sulla scena dei segni (null se è dietro la camera e non serve il bordo)
    const sulloSchermo = (x, y, z) => { const p = proietta(x, y, z); if (!p.davanti) return null; return { x: (p.x - 0.5) * 2 * mezzaW, y: -(p.y - 0.5) * 2 * mezzaH }; };
    const pulsa = 1 + 0.07 * Math.sin(tempo * 7);
    for (const g of dati.segni) {
      const ok = fatto || g.ok;
      if (g.t in ROT && fi < frecce.length) {
        const m = frecce[fi++];
        const dir = g.t === 'sx' ? [-1, 0] : g.t === 'dx' ? [1, 0] : g.t === 'su' ? [0, 1] : [0, -1];
        // il punto nel mondo: 320 m avanti al muso, a lato o in alto/in basso, e «spinge» piano nella sua direzione
        const spinta = ok ? 0 : (0.5 + 0.5 * Math.sin(tempo * 6)) * 14;
        let pos = null;
        if (R) {
          const l = Math.hypot(R.fx, R.fz) || 1, rx = -R.fz / l, rz = R.fx / l;
          const sx = dir[0] * (150 + spinta), sy = dir[1] * (95 + spinta);
          pos = sulloSchermo(R.x + R.fx * 320 + rx * sx, R.y + R.fy * 320 + sy, R.z + R.fz * 320 + rz * sx);
        }
        if (!pos) pos = { x: dir[0] * mezzaW * 0.45, y: dir[1] * mezzaH * 0.4 };
        m.visible = true;
        m.position.set(pos.x, pos.y, -D); m.rotation.set(0.25 * Math.sin(tempo * 1.7), 0.5 * Math.sin(tempo * 1.3), ROT[g.t]);
        m.scale.setScalar(scala(26, 320) * (ok ? 1.12 : pulsa));
        colora(m, ok, dt, fatto);
      } else if ((g.t === 'bersaglio' || g.t === 'meta' || g.t === 'ordine') && ai < anelli.length) {
        const p = proietta(g.x, g.y, g.z);
        let sx = p.x, sy = p.y, fuori = !p.davanti;
        if (fuori) { sx = 1 - sx; sy = 1 - sy; }
        const cx = Math.min(0.9, Math.max(0.1, sx)), cy = Math.min(0.86, Math.max(0.14, sy));
        fuori = fuori || cx !== sx || cy !== sy;
        const x = (cx - 0.5) * 2 * mezzaW, y = -(cy - 0.5) * 2 * mezzaH;
        const r = anelli[ai], r2 = anelli2[ai]; ai++;
        const fino = dati.ordini; r.geometry = fino ? anelloFino : anello; r2.visible = !fino;
        for (const q of fino ? [r] : [r, r2]) { q.visible = true; q.position.set(x, y, -D); q.rotation.set(0, 0, 0); }
        const raggio = scala(g.t === 'meta' ? 130 : g.t === 'ordine' ? 70 : 45, dist(g.x, g.y, g.z)) * (ok ? 1.1 : 1 + 0.12 * Math.sin(tempo * 6));
        r.scale.setScalar(raggio); r2.scale.setScalar(raggio * 0.58);
        r2.rotation.z = tempo * 1.2;
        colora(r, ok, dt, fatto); colora(r2, ok, dt, fatto);
        if (fuori && !ok) {
          // la freccia sul bordo: punta dal centro dello schermo verso l'anello
          const pm = punte[ai - 1]; pm.visible = true;
          const ang = Math.atan2(y, x);
          pm.position.set(x - Math.cos(ang) * raggio * 1.7, y - Math.sin(ang) * raggio * 1.7, -D);
          pm.rotation.set(0, 0, ang - Math.PI / 2);
          pm.scale.setScalar(raggio * 0.6);
          colora(pm, false, dt, false);
        }
      } else if (g.t === 'compagno' && si < segna.length) {
        // un segno piccolo sopra il gregario che ha ricevuto l'ordine: punta in giù verso di lui
        const q = sulloSchermo(g.x, g.y + 22, g.z);
        if (!q) continue;
        const m = segna[si++]; m.visible = true;
        m.position.set(q.x, q.y + Math.sin(tempo * 5) * 0.03 * mezzaH, -D); m.rotation.set(0, tempo * 1.5, Math.PI);
        m.scale.setScalar(scala(3.2, dist(g.x, g.y, g.z)));
        colora(m, ok, dt, fatto);
      }
    }
  }

  // sopra l'immagine finita: si pulisce solo la profondità
  function disegna() {
    let qualcosa = false;
    for (const m of sc.children) if (m.isMesh && m.visible) { qualcosa = true; break; }
    if (!qualcosa) return;
    const ac = renderer.autoClear;
    renderer.setRenderTarget(null);
    renderer.autoClear = false;
    renderer.clearDepth();
    renderer.render(sc, cam);
    renderer.autoClear = ac;
  }
  return { aggiorna, disegna };
}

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
  const anello = new THREE.TorusGeometry(1, 0.11, 14, 48);

  // le «caselle»: tre frecce e due anelli (+ la freccia che dice da che parte), riusati a ogni fotogramma
  const mk = (geo, n) => Array.from({ length: n }, () => { const m = new THREE.Mesh(geo, materiale()); m.visible = false; m.userData.col = 0; sc.add(m); return m; });
  const frecce = mk(freccia, 3), anelli = mk(anello, 2), anelli2 = mk(anello, 2), punte = mk(freccia, 2);
  let t0 = 0;

  // colora una casella: ok = 1 verde, 0 rosso, con un passaggio morbido
  function colora(m, ok, dt, lampo) {
    m.userData.col += ((ok ? 1 : 0) - m.userData.col) * (1 - Math.exp(-dt * 14));
    const c = m.material.color.copy(ROSSO).lerp(VERDE, m.userData.col);
    m.material.emissive.copy(c);
    m.material.emissiveIntensity = 0.5 + 0.5 * m.userData.col + (lampo ? 0.6 : 0);
    if (lampo) c.lerp(BIANCO, 0.25);
  }
  const ROT = { sx: Math.PI / 2, dx: -Math.PI / 2, su: 0, giu: Math.PI };

  // dati: { segni: [...] } come da segniScuola(s); proietta(x,y,z) → { x, y (0..1), davanti }; fatto: lampo «passo finito»
  function aggiorna(dati, proietta, w, h, tempo, dt, fatto) {
    cam.aspect = w / h; cam.updateProjectionMatrix();
    const mezzaH = D * Math.tan(THREE.MathUtils.degToRad(cam.fov / 2)), mezzaW = mezzaH * cam.aspect;
    const largo = cam.aspect > 1.6;   // (18/12) telefono di lato: frecce più piccole e nei punti liberi (non sulla chat in basso a sinistra, né sugli strumenti)
    const grande = Math.min(mezzaH * (largo ? 0.2 : 0.34), mezzaW * 0.34);   // un po' più di un terzo dell'altezza, anche in verticale
    for (const m of [...frecce, ...anelli, ...anelli2, ...punte]) m.visible = false;
    if (!dati) return;
    let fi = 0, ai = 0;
    const pulsa = 1 + 0.07 * Math.sin(tempo * 7);
    for (const g of dati.segni) {
      const ok = fatto || g.ok;
      if (g.t in ROT && fi < frecce.length) {
        const m = frecce[fi++]; m.visible = true;
        const dir = g.t === 'sx' ? [-1, 0] : g.t === 'dx' ? [1, 0] : g.t === 'su' ? [0, 1] : [0, -1];
        // sta verso il bordo dalla parte che dice, e «spinge» piano in quella direzione
        const spinta = ok ? 0 : Math.sin(tempo * 6) * 0.18 * grande;
        const px = dir[0] * (mezzaW * 0.62 - grande * 0.4) + dir[0] * spinta;
        const py = (dir[1] === 0 ? mezzaH * (largo ? 0.3 : 0.14) : 0) + dir[1] * (mezzaH * (largo ? (dir[1] > 0 ? 0.42 : 0.3) : (dir[1] > 0 ? 0.52 : 0.55)) - grande * 0.3) + dir[1] * spinta;
        m.position.set(px, py, -D); m.rotation.set(0.25 * Math.sin(tempo * 1.7), 0.5 * Math.sin(tempo * 1.3), ROT[g.t]);
        m.scale.setScalar(grande * 0.9 * (ok ? 1.12 : pulsa));
        colora(m, ok, dt, fatto);
      } else if ((g.t === 'bersaglio' || g.t === 'meta') && ai < anelli.length) {
        const p = proietta(g.x, g.y, g.z);
        let sx = p.x, sy = p.y, fuori = !p.davanti;
        if (fuori) { sx = 1 - sx; sy = 1 - sy; }
        const cx = Math.min(0.9, Math.max(0.1, sx)), cy = Math.min(0.86, Math.max(0.14, sy));
        fuori = fuori || cx !== sx || cy !== sy;
        const x = (cx - 0.5) * 2 * mezzaW, y = -(cy - 0.5) * 2 * mezzaH;
        const r = anelli[ai], r2 = anelli2[ai]; ai++;
        for (const q of [r, r2]) { q.visible = true; q.position.set(x, y, -D); q.rotation.set(0, 0, 0); }
        const raggio = grande * (g.t === 'meta' ? 0.62 : 0.5) * (ok ? 1.1 : 1 + 0.12 * Math.sin(tempo * 6));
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

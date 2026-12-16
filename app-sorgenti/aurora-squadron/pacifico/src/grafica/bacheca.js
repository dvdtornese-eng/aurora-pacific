// Aurora Squadron: Pacific 1942 — la bacheca delle medaglie nell'hangar (16/12, carriera). Una cornice di legno con il fondo di
// feltro blu e le dodici medaglie appese col nastro: quelle vinte in rilievo e lucenti, le altre solo il posto vuoto. Solo grafica.
// Sta nella scena dell'hangar al posto dell'aereo (scena.js, bacheca): la scena la gira verso la camera.
import * as THREE from 'three';

const METALLI = { oro: 0xe3b84a, argento: 0xcfd6da, bronzo: 0xb3743a, viola: 0x6a2a8a };
const COLONNE = 4, PASSO_X = 2.05, PASSO_Y = 2.25;

// il nastro come texture a fasce verticali (le stesse del nastrino nel libretto, somma 24)
function texNastro(fasce) {
  const c = document.createElement('canvas'); c.width = 96; c.height = 8;
  const x = c.getContext('2d'); let p = 0;
  for (const [col, w] of fasce) { x.fillStyle = col; x.fillRect(Math.round(p * 4), 0, Math.ceil(w * 4), 8); p += w; }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.magFilter = THREE.NearestFilter;
  return t;
}
function forma(tipo) {
  const s = new THREE.Shape();
  if (tipo === 'croce') { const a = 0.17, b = 0.46; s.moveTo(-a, b); s.lineTo(a, b); s.lineTo(a, a); s.lineTo(b, a); s.lineTo(b, -a); s.lineTo(a, -a); s.lineTo(a, -b); s.lineTo(-a, -b); s.lineTo(-a, -a); s.lineTo(-b, -a); s.lineTo(-b, a); s.lineTo(-a, a); s.closePath(); }
  else if (tipo === 'cuore') { s.moveTo(0, -0.42); s.bezierCurveTo(-0.7, 0.05, -0.35, 0.5, 0, 0.2); s.bezierCurveTo(0.35, 0.5, 0.7, 0.05, 0, -0.42); }
  else { for (let i = 0; i < 10; i++) { const a = Math.PI / 2 + i * Math.PI / 5, k = i % 2 ? 0.2 : 0.5; (i ? s.lineTo : s.moveTo).call(s, Math.cos(a) * k, Math.sin(a) * k); } s.closePath(); }
  return s;
}

// dati: [{ metallo, nastro, croce, cuore, stella, preso }]; riflessi: la mappa del cielo per il metallo (o null)
export function creaBacheca(dati, riflessi = null) {
  const g = new THREE.Group(); g.name = 'Bacheca';
  const righe = Math.ceil(dati.length / COLONNE), L = COLONNE * PASSO_X + 0.9, A = righe * PASSO_Y + 1.5;
  const legno = new THREE.MeshStandardMaterial({ color: 0x3d2b1d, roughness: 0.7, metalness: 0.05 });
  const feltro = new THREE.MeshStandardMaterial({ color: 0x16253a, roughness: 1, metalness: 0 });
  const cornice = new THREE.Mesh(new THREE.BoxGeometry(L, A, 0.5), legno); g.add(cornice);
  const fondo = new THREE.Mesh(new THREE.PlaneGeometry(L - 0.8, A - 0.8), feltro); fondo.position.z = 0.26; g.add(fondo);
  // il filo d'ottone che corre dentro la cornice
  const filo = new THREE.Mesh(new THREE.PlaneGeometry(L - 0.6, A - 0.6), new THREE.MeshBasicMaterial({ color: 0xb08d3a, wireframe: false, transparent: true, opacity: 0 }));
  filo.position.z = 0.262; g.add(filo);
  dati.forEach((d, i) => {
    const col = i % COLONNE, riga = Math.floor(i / COLONNE);
    const x = (col - (COLONNE - 1) / 2) * PASSO_X, y = ((righe - 1) / 2 - riga) * PASSO_Y - 0.15;
    const m = new THREE.Group(); m.position.set(x, y, 0.27); m.scale.setScalar(1.2); g.add(m);
    if (!d.preso) {   // il posto vuoto: una targhetta incavata, scura
      const v = new THREE.Mesh(new THREE.CircleGeometry(0.55, 28), new THREE.MeshStandardMaterial({ color: 0x0c1626, roughness: 1 }));
      const a = new THREE.Mesh(new THREE.RingGeometry(0.55, 0.62, 28), new THREE.MeshStandardMaterial({ color: 0x2a3a52, roughness: 0.9 }));
      m.add(v, a); return;
    }
    const metallo = new THREE.MeshStandardMaterial({ color: METALLI[d.metallo] || METALLI.bronzo, metalness: 0.85, roughness: 0.32, envMap: riflessi, envMapIntensity: 1 });
    const bordo = new THREE.Mesh(new THREE.CylinderGeometry(0.58, 0.58, 0.07, 32).rotateX(Math.PI / 2), metallo); bordo.position.z = 0.04;
    const specchio = new THREE.Mesh(new THREE.CylinderGeometry(0.46, 0.46, 0.02, 32).rotateX(Math.PI / 2), new THREE.MeshStandardMaterial({ color: new THREE.Color(METALLI[d.metallo] || METALLI.bronzo).multiplyScalar(0.8), metalness: 0.7, roughness: 0.5, envMap: riflessi }));
    specchio.position.z = 0.085;
    const emblema = new THREE.Mesh(new THREE.ExtrudeGeometry(forma(d.croce ? 'croce' : d.cuore ? 'cuore' : 'stella'), { depth: 0.05, bevelEnabled: false }), metallo);
    emblema.position.z = 0.095;
    m.add(bordo, specchio, emblema);
    // il nastro: due strisce che scendono ad angolo e si uniscono sopra il disco
    const tex = texNastro(d.nastro);
    for (const l of [-1, 1]) {
      const n = new THREE.Mesh(new THREE.PlaneGeometry(0.34, 0.7), new THREE.MeshStandardMaterial({ map: tex, roughness: 0.9, side: THREE.DoubleSide }));
      n.position.set(l * 0.19, 0.82, 0.02); n.rotation.z = -l * 0.2; m.add(n);
    }
    const pernio = new THREE.Mesh(new THREE.SphereGeometry(0.09, 10, 8), metallo); pernio.position.set(0, 1.18, 0.05); m.add(pernio);
  });
  // le sue luci: il fondo dell'hangar è di controluce, la bacheca ha un faro davanti e un po' di luce diffusa
  g.add(new THREE.HemisphereLight(0xdfe8f2, 0x3a2f24, 1.1));
  const faro = new THREE.DirectionalLight(0xfff1d6, 2.2); faro.position.set(-3, 4, 8); faro.target.position.set(0, 0, 0); g.add(faro, faro.target);
  g.userData.larghezza = L;
  return g;
}

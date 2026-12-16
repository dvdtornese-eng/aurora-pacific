// Pacific 1942 — il pilota che si lancia (16/12). Solo grafica: qui si usa Math liberamente. Un gruppo piccolo (calotta a spicchi
// alternati, le funi e un pilota di forme semplici) che segue s.salto di sim/emergenza.js: in caduta libera il pilota solo, all'apertura la
// calotta si gonfia in mezzo secondo, a terra o in mare si affloscia. ~400 triangoli, un solo gruppo, nascosto quando non serve.
// (16/12) Sotto la calotta c'è il pilota vero del gioco (lo stesso di Meshy, seduto: le gambe penzolano dall'imbracatura); finché il
// file non è arrivato resta l'omino di forme semplici.
import * as THREE from 'three';
import { caricaPilota, creaPilota } from './pilota-vivo.js';

const R = 3.4;   // raggio della calotta (m)
export function creaParacadute(scena) {
  const gruppo = new THREE.Group(); gruppo.visible = false; scena.add(gruppo);
  // la calotta: mezza sfera, spicchi (gore) alternati color seta e verde militare; colore per triangolo
  const geo = new THREE.SphereGeometry(R, 24, 8, 0, Math.PI * 2, 0, Math.PI * 0.46).toNonIndexed();
  const pos = geo.attributes.position, col = new Float32Array(pos.count * 3), c = new THREE.Color();
  for (let i = 0; i < pos.count; i += 3) {
    const a = Math.atan2((pos.getZ(i) + pos.getZ(i + 1) + pos.getZ(i + 2)) / 3, (pos.getX(i) + pos.getX(i + 1) + pos.getX(i + 2)) / 3);
    c.set(Math.floor((a + Math.PI) / (Math.PI * 2 / 12)) % 2 ? 0xe9e4d2 : 0x6f7a4a);
    for (let k = 0; k < 3; k++) { col[(i + k) * 3] = c.r; col[(i + k) * 3 + 1] = c.g; col[(i + k) * 3 + 2] = c.b; }
  }
  geo.setAttribute('color', new THREE.BufferAttribute(col, 3));
  const calotta = new THREE.Mesh(geo, new THREE.MeshLambertMaterial({ vertexColors: true, side: THREE.DoubleSide }));
  calotta.position.y = 6.2;
  // le funi: dodici dal bordo della calotta al pilota
  const punti = [];
  const bordoY = R * Math.cos(Math.PI * 0.46), bordoR = R * Math.sin(Math.PI * 0.46);
  for (let k = 0; k < 12; k++) { const a = k / 12 * Math.PI * 2; punti.push(Math.cos(a) * bordoR, 6.2 + bordoY, Math.sin(a) * bordoR, 0, 1.1, 0); }
  const funi = new THREE.LineSegments(new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute(punti, 3)), new THREE.LineBasicMaterial({ color: 0xd8d4c4 }));
  // il pilota: busto, testa col casco, due gambe, due braccia alzate alle funi
  const kaki = new THREE.MeshLambertMaterial({ color: 0x7d6f4c }), pelle = new THREE.MeshLambertMaterial({ color: 0xc89a7a }), casco = new THREE.MeshLambertMaterial({ color: 0x4a4a3c });
  const pilota = new THREE.Group();
  const pezzo = (g, m, x, y, z, rx = 0, rz = 0) => { const o = new THREE.Mesh(g, m); o.position.set(x, y, z); o.rotation.set(rx, 0, rz); pilota.add(o); return o; };
  pezzo(new THREE.CapsuleGeometry(0.26, 0.5, 3, 8), kaki, 0, 0.45, 0);
  pezzo(new THREE.SphereGeometry(0.19, 10, 8), pelle, 0, 1.0, 0);
  pezzo(new THREE.SphereGeometry(0.21, 10, 8, 0, Math.PI * 2, 0, Math.PI * 0.55), casco, 0, 1.04, 0);
  pezzo(new THREE.CapsuleGeometry(0.1, 0.55, 2, 6), kaki, -0.13, -0.3, 0);
  pezzo(new THREE.CapsuleGeometry(0.1, 0.55, 2, 6), kaki, 0.13, -0.3, 0);
  pezzo(new THREE.CapsuleGeometry(0.07, 0.5, 2, 6), kaki, -0.3, 0.85, 0, 0, -0.35);
  pezzo(new THREE.CapsuleGeometry(0.07, 0.5, 2, 6), kaki, 0.3, 0.85, 0, 0, 0.35);
  pilota.position.y = 0;
  gruppo.add(calotta, funi, pilota);
  // il pilota vero: la maglia è centrata sulla testa; le forme semplici si spengono quando arriva. Tutti e due i piloti americani sono uguali
  const semplici = [...pilota.children];
  let vero = null, tv = 0, braccia = null, alzate = 0;
  // le braccia alle funi: il braccio e l'avambraccio si girano verso l'alto (le ossa del file hanno la posa di riposo dritta, quindi
  // il riferimento locale coincide con quello del mondo); i numeri sono le direzioni di riposo spalla→gomito e gomito→polso
  const alza = dati => {
    const V = (a, b) => dati.posti[b].clone().sub(dati.posti[a]).normalize();
    return ['Sx', 'Dx'].map(l => {
      const lato = l === 'Dx' ? 1 : -1;
      const d1 = V('Braccio' + l, 'Avambraccio' + l), d2 = V('Avambraccio' + l, 'Mano' + l);
      const t1 = new THREE.Vector3(lato * 0.55, 0.8, -0.12).normalize(), t2 = new THREE.Vector3(lato * 0.18, 1, 0.02).normalize();
      const q1 = new THREE.Quaternion().setFromUnitVectors(d1, t1);
      const q2 = q1.clone().invert().multiply(new THREE.Quaternion().setFromUnitVectors(d2, t2));
      return { l, q1, q2 };
    });
  };
  caricaPilota('usa').then(dati => {
    if (!dati || vero) return;
    vero = creaPilota(dati, 0.52);
    vero.maglia.position.set(0, 1.18, 0);   // la testa sopra le funi che si raccolgono a y = 1,1: le spalle all'altezza dei moschettoni
    vero.maglia.frustumCulled = false; braccia = alza(dati);
    pilota.add(vero.maglia);
    for (const o of semplici) o.visible = false;
  }).catch(() => {});
  let aperta = 0;   // 0 chiusa .. 1 gonfia
  // z: s.salto; passo: s.passo; attivo: si disegna solo se il giocatore è in «fermo» col salto in corso
  function aggiorna(z, passo, attivo, dt) {
    const vedi = !!(z && attivo);
    gruppo.visible = vedi;
    if (!vedi) { aperta = 0; return; }
    gruppo.position.set(z.x, z.y, z.z);
    // la calotta: si gonfia in ~0,6 s dall'apertura, si affloscia a terra
    const voluta = z.fine ? 0.18 : z.aperto ? 1 : 0;
    aperta += (voluta - aperta) * Math.min(1, dt * (voluta > aperta ? 5 : 2.5));
    const k = Math.max(0.001, aperta);
    calotta.visible = funi.visible = aperta > 0.02;
    calotta.scale.set(0.5 + 0.5 * k, k, 0.5 + 0.5 * k);
    funi.scale.set(0.5 + 0.5 * k, k, 0.5 + 0.5 * k);
    calotta.position.y = funi.position.y = z.fine ? 0.4 : 6.2 * k + (1 - k) * 1.2;
    // dondolio: piano, più largo a calotta aperta
    const t = passo / 60, d = z.aperto && !z.fine ? 0.09 : 0.03;
    gruppo.rotation.set(Math.sin(t * 1.3) * d, 0, Math.cos(t * 1.1) * d);
    // in caduta libera il pilota sta orizzontale (a pancia in giù), poi si raddrizza appeso
    const giu = z.aperto ? 0 : 1.25;
    pilota.rotation.x += (giu - pilota.rotation.x) * Math.min(1, dt * 4);
    if (vero) {
      tv += dt;
      // a calotta aperta guarda in giro; in caduta libera tiene la testa dritta. Le mani restano sulle funi (come sui comandi)
      vero.muovi(dt, { t: tv, rol: 0, bec: 0, g: 1, gas: 0.3, guarda: null });
      // a calotta aperta le mani afferrano le funi; in caduta libera le braccia restano come sono
      alzate += ((z.aperto ? 1 : 0) - alzate) * Math.min(1, dt * 3);
      if (alzate > 0.01) for (const b of braccia) {
        const o = vero.ossa['Braccio' + b.l], a = vero.ossa['Avambraccio' + b.l];
        o.quaternion.slerp(b.q1, alzate); a.quaternion.slerp(b.q2, alzate);
        o.updateMatrixWorld(true);
      }
    }
  }
  return { aggiorna, gruppo };
}

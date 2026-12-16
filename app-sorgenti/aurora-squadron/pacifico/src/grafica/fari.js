// Aurora Squadron: Pacific 1942 — i fari della contraerea, di notte. Solo grafica (la simulazione non li vede).
//
// Un faro è un lungo cono di luce che parte da una postazione di contraerea e va su nel cielo: un solo pezzo (un cono
// aperto, additivo, che sfuma lungo il raggio e ai bordi), non una nuvola di punti. I fari spazzano il cielo piano; se
// l'aereo del giocatore passa vicino al raggio uno lo aggancia e lo segue, poi lo molla se si allontana troppo.
// Pochi (3 sul telefono, 4 a media, 6 ad alta) e spenti di giorno: di giorno la scena non li disegna affatto.
//
//   fari.reimposta(partita)       dove stanno: le postazioni di contraerea della partita, distanziate tra loro
//   fari.aggiorna(buio, t, camera) a ogni fotogramma: buio 0..1 (grafica/meteo.js), t secondi di partita

import * as THREE from 'three';

const LUNGO = 4200, RAGGIO = 90;       // metri: lunghezza del raggio e larghezza alla fine
const DISTANZA = 400;                   // tra due fari
const AGGANCIO = 1500;                  // un faro vede l'aereo se passa entro tanti metri dal suo raggio
const MOLLA = 2600;                     // e lo molla oltre

function creaCono() {
  const g = new THREE.CylinderGeometry(RAGGIO, 3, LUNGO, 14, 1, true);
  g.translate(0, LUNGO / 2, 0);   // stretto a terra (y = 0), largo in cima; il quaternione del faro lo gira dove punta
  const mat = new THREE.ShaderMaterial({
    uniforms: { forza: { value: 0 }, colore: { value: new THREE.Color('#bcd8ff') } },
    vertexShader: `
      varying float vLungo; varying float vFianco;
      void main() {
        vLungo = position.y / ${LUNGO.toFixed(1)};
        vec4 mv = modelViewMatrix * vec4(position, 1.0);
        vec3 n = normalize(normalMatrix * normal);
        vFianco = abs(dot(n, normalize(-mv.xyz)));   // 1 al centro del raggio, 0 sui bordi: niente contorno duro
        gl_Position = projectionMatrix * mv;
      }`,
    fragmentShader: `
      uniform float forza; uniform vec3 colore; varying float vLungo; varying float vFianco;
      void main() {
        float a = pow(vFianco, 1.6) * (1.0 - smoothstep(0.35, 1.0, vLungo)) * (0.35 + 0.65 * smoothstep(0.0, 0.08, vLungo));
        gl_FragColor = vec4(colore * 1.4, a * 0.5 * forza);
      }`,
    transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, fog: false, toneMapped: false,
  });
  return { g, mat };
}

export function creaFari(scena, q) {
  const quanti = q.ombre >= 2048 ? 6 : q.ombre ? 4 : 3;
  const { g, mat } = creaCono();
  const gruppo = new THREE.Group();
  gruppo.visible = false;
  scena.add(gruppo);
  const fari = [];   // { mesh, x, y, z, az, el, vaz, agganciato }
  const verso = new THREE.Vector3(), asse = new THREE.Vector3(0, 1, 0), vet = new THREE.Vector3(), resto = new THREE.Vector3();

  function reimposta(partita) {
    for (const f of fari) gruppo.remove(f.mesh);
    fari.length = 0;
    const lista = [...(partita.contraerea || [])].sort((a, b) => (a.squadra === 0 ? 0 : 1) - (b.squadra === 0 ? 0 : 1));
    let k = 0;
    for (const p of lista) {
      if (fari.length >= quanti) break;
      if (fari.some(f => Math.hypot(f.x - p.x, f.z - p.z) < DISTANZA)) continue;
      const mesh = new THREE.Mesh(g, mat);
      mesh.frustumCulled = false; mesh.renderOrder = 4;
      gruppo.add(mesh);
      fari.push({ mesh, x: p.x, y: p.y ?? 0, z: p.z, az: k * 2.1, el: 1.15 + 0.2 * Math.sin(k), vaz: (k % 2 ? 1 : -1) * (0.12 + 0.03 * k), agganciato: false });
      k++;
    }
  }

  // buio: 0 giorno … 1 notte; t: tempo di partita (secondi); camera: dove sta l'aereo del giocatore
  let ultimo = 0;
  function aggiorna(buio, t, camera) {
    const acceso = buio > 0.55 && fari.length > 0;
    gruppo.visible = acceso;
    if (!acceso) return;
    const dt = Math.min(0.1, Math.max(0, t - ultimo)); ultimo = t;
    mat.uniforms.forza.value = Math.min(1, (buio - 0.55) / 0.3);
    for (const f of fari) {
      // dove sta l'aereo rispetto alla base del faro, e quanto dista dal suo raggio
      verso.set(Math.cos(f.az) * Math.cos(f.el), Math.sin(f.el), Math.sin(f.az) * Math.cos(f.el));
      vet.set(camera.position.x - f.x, camera.position.y - f.y, camera.position.z - f.z);
      const lungo = Math.max(0, vet.dot(verso));
      const dist = resto.copy(vet).addScaledVector(verso, -lungo).length();
      if (!f.agganciato && lungo < LUNGO && dist < AGGANCIO) f.agganciato = true;
      else if (f.agganciato && (lungo > LUNGO * 1.1 || dist > MOLLA)) f.agganciato = false;
      if (f.agganciato) {
        // si gira piano verso l'aereo (azimut e altezza)
        const az = Math.atan2(vet.z, vet.x), el = Math.atan2(vet.y, Math.hypot(vet.x, vet.z));
        let da = az - f.az; da = Math.atan2(Math.sin(da), Math.cos(da));
        f.az += da * Math.min(1, dt * 1.6);
        f.el += (Math.max(0.35, Math.min(1.5, el)) - f.el) * Math.min(1, dt * 1.6);
      } else {
        f.az += f.vaz * dt;
        f.el += (1.15 + 0.3 * Math.sin(t * 0.17 + f.x) - f.el) * Math.min(1, dt * 0.5);
      }
      verso.set(Math.cos(f.az) * Math.cos(f.el), Math.sin(f.el), Math.sin(f.az) * Math.cos(f.el));
      f.mesh.position.set(f.x, f.y, f.z);
      f.mesh.quaternion.setFromUnitVectors(asse, verso);
    }
  }
  return { reimposta, aggiorna, quanti: () => fari.length };
}

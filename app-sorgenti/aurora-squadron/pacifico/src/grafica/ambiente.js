// Aurora Squadron: Pacific 1942 — l'ambiente che si riflette sulle superfici lucide (la vernice dell'aereo, i vetri):
// una sfera con il cielo di giorno, la foschia all'orizzonte, il mare scuro sotto e una macchia chiara dove sta il
// sole, cotta una volta sola in una mappa d'ambiente (PMREM). Non aggiunge luce alla scena: la usano solo i
// materiali a cui la si assegna.

import * as THREE from 'three';

let cotta = null;

export function ambienteRiflessi(renderer, colori) {
  if (cotta) return cotta;
  const { zenit, cielo, foschia, mare, sole, soleDir } = colori;
  const mat = new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false,
    uniforms: {
      zenit: { value: new THREE.Color(zenit) }, cielo: { value: new THREE.Color(cielo) }, foschia: { value: new THREE.Color(foschia) },
      mare: { value: new THREE.Color(mare) }, sole: { value: new THREE.Color(sole) }, soleDir: { value: soleDir.clone().normalize() },
    },
    vertexShader: 'varying vec3 vDir; void main() { vDir = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: `
      uniform vec3 zenit, cielo, foschia, mare, sole, soleDir; varying vec3 vDir;
      void main() {
        vec3 d = normalize(vDir);
        vec3 su = mix(foschia, cielo, smoothstep(0.0, 0.2, d.y));
        su = mix(su, zenit, smoothstep(0.2, 0.9, d.y));
        vec3 giu = mix(foschia, mare, smoothstep(0.0, -0.25, d.y));
        vec3 c = d.y >= 0.0 ? su : giu;
        c += sole * pow(max(dot(d, soleDir), 0.0), 40.0) * 2.5;
        gl_FragColor = vec4(c, 1.0);
      }`,
  });
  const scena = new THREE.Scene();
  scena.add(new THREE.Mesh(new THREE.SphereGeometry(10, 32, 16), mat));
  const pmrem = new THREE.PMREMGenerator(renderer);
  cotta = pmrem.fromScene(scena, 0, 0.1, 100).texture;
  pmrem.dispose(); mat.dispose();
  return cotta;
}

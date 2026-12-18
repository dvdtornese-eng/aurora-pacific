// Aurora Squadron: Pacific 1942 — la portaerei del trailer, da vicino (13/12, W5b). Solo grafica.
//
// Davide (12/12): «c'è la portaerei sulla quale si spara, che praticamente come modello 3D è pessima, fa pena, e quindi
// quella va assolutamente sistemata … quello è il biglietto di visita». La nave del gioco (nave-portaerei-1942.glb) è la
// stessa, ma leggera: qui c'è la sua versione piena (PC 56.000 triangoli e texture da 4096, telefono 12.000 e 2048), che si
// scarica solo quando il trailer parte davvero e prende il posto della prima portaerei finché il trailer gira. Sopra ci sono:
//   aerei     Zero e D3A parcheggiati in due file a poppavia, col muso a prua, pronti a partire
//   danni     dove arrivano le bombe e i colpi (nemici3d.js, lampi) restano le bruciature e gli squarci nel legno, gli aerei
//             colpiti prendono fuoco e si anneriscono, i fuochi restano accesi e fumano, la nave si inclina piano
// Niente persone sul ponte (regola del progetto). I file si preparano con strumenti/prepara-portaerei.py e prepara-eroe.mjs.
// Nave: prua −z, dritta +x, il ponte a PONTE metri sull'acqua; gli stessi assi della versione leggera.

import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { cachePulita } from './cache-vecchia.js';   // (18/12) i modelli aspettano che la memoria vecchia del browser sia pulita
import { vesti, CIELO_INTENSITA } from './flotta.js';
import { texturePonte } from './ponte.js';

const FILE = { pc: new URL('../modelli/trailer-portaerei.glb', import.meta.url).href, tel: new URL('../modelli/trailer-portaerei-tel.glb', import.meta.url).href,
  ponte: new URL('../modelli/trailer-ponte.webp', import.meta.url).href };
const PONTE = 19.3, MEZZA = 14.5, LUNGA = 122;       // il ponte: quota, mezza larghezza e mezza lunghezza utili (m)
// gli aerei parcheggiati: [modello, x, z, quanto è storto (gradi)]
const PARCHEGGIO = [['zero', -5.6, 34, 2], ['zero', 5.8, 41, -3], ['zero', -5.9, 51, -2], ['zero', 5.6, 58, 2], ['zero', -5.7, 68, 3], ['zero', 5.9, 75, -1],
  ['d3a', -5.2, 87, 2], ['d3a', 5.6, 95, -3], ['d3a', -4.8, 106, -1]];
const ASSETTO = { zero: 0, d3a: 10 };                 // gradi di muso in su: lo Zero è già seduto sul ruotino, il D3A no
const SEGNI = 40, FUOCHI = 10, INCLINA_MAX = 5.5 * Math.PI / 180;

const NERO = new THREE.Color(0x15110e), BIANCO = new THREE.Color(1, 1, 1);

// la bruciatura: un buco strappato nero, il legno carbonizzato attorno e le strisce dello scoppio. Disegnata una volta
function textureBruciatura() {
  const c = document.createElement('canvas'); c.width = c.height = 256;
  const g = c.getContext('2d');
  let s = 11; const caso = () => (s = (s * 16807) % 2147483647) / 2147483647;
  const alone = g.createRadialGradient(128, 128, 20, 128, 128, 124);
  alone.addColorStop(0, 'rgba(12,9,7,0.95)'); alone.addColorStop(0.42, 'rgba(22,16,12,0.78)'); alone.addColorStop(0.75, 'rgba(38,28,20,0.3)'); alone.addColorStop(1, 'rgba(40,30,22,0)');
  g.fillStyle = alone; g.fillRect(0, 0, 256, 256);
  for (let k = 0; k < 70; k++) {          // le strisce
    const a = caso() * 6.283, r0 = 34 + caso() * 20, r1 = 70 + caso() * 52;
    g.strokeStyle = `rgba(14,10,8,${0.15 + caso() * 0.35})`; g.lineWidth = 1 + caso() * 5;
    g.beginPath(); g.moveTo(128 + Math.cos(a) * r0, 128 + Math.sin(a) * r0); g.lineTo(128 + Math.cos(a) * r1, 128 + Math.sin(a) * r1); g.stroke();
  }
  const bordo = r => { g.beginPath(); for (let k = 0; k <= 26; k++) { const a = k / 26 * 6.283, q = r * (0.72 + caso() * 0.5); g.lineTo(128 + Math.cos(a) * q, 128 + Math.sin(a) * q); } g.closePath(); };
  g.fillStyle = 'rgba(96,74,52,0.9)'; bordo(48); g.fill();     // le tavole spezzate, chiare
  g.fillStyle = 'rgba(3,3,3,1)'; bordo(37); g.fill();            // il buco
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4;
  return t;
}

// taglia: la funzione che taglia un materiale al pelo dell'acqua (nemici3d.js, sottoMare); compila: vedi creaNemici3d
export function creaPortaereiEroe(scena, q, riflessi, taglia, compila = null) {
  const pc = q.ombre >= 2048;
  const gruppo = new THREE.Group(); gruppo.matrixAutoUpdate = false; gruppo.visible = false;
  let stato = null, aerei = [], segni = null, nSegni = 0, fuochi = [], dopo = [], lista = 0, voluta = 0, orologio = 0;
  const m = new THREE.Matrix4(), mI = new THREE.Matrix4(), v = new THREE.Vector3(), d = new THREE.Object3D(), w = new THREE.Vector3();

  // scarica e prepara (una volta). flotta: i modelli del gioco già arrivati (la forma del ponte, gli aerei parcheggiati)
  function carica(flotta) {
    if (stato) return stato;
    const info = flotta.portaereiGiap && flotta.portaereiGiap.userData.ponte;
    if (!info) return (stato = null);
    stato = Promise.all([cachePulita.then(() => new GLTFLoader().loadAsync(pc ? FILE.pc : FILE.tel)), pc ? new THREE.TextureLoader().loadAsync(FILE.ponte) : null]).then(([gltf, legno]) => {
      gltf.scene.updateMatrixWorld(true);
      const nave = gltf.scene.getObjectByName('nave'), ponte = gltf.scene.getObjectByName('ponte');
      const base = { side: THREE.DoubleSide, envMap: riflessi || null };
      const mat = (altro, luce) => taglia(vesti(q.modelli === 'pbr'
        ? new THREE.MeshStandardMaterial({ ...base, roughness: 0.78, metalness: 0.05, envMapIntensity: CIELO_INTENSITA.pbr, ...altro })
        : new THREE.MeshLambertMaterial({ ...base, envMapIntensity: CIELO_INTENSITA.lambert, ...altro }), luce));
      const f = nave.material;
      for (const t of [f.map, f.normalMap]) if (t) t.anisotropy = pc ? 8 : 4;
      const corpo = new THREE.Mesh(nave.geometry, mat({ map: f.map, normalMap: f.normalMap, normalScale: f.normalScale }, { k: 2.2 }));
      corpo.applyMatrix4(nave.matrixWorld);
      // il ponte: la stessa immagine della versione leggera (sul PC quella da 4096, fatta prima), in pianta
      const g = ponte.geometry, P = g.attributes.position, uv = new Float32Array(P.count * 2);
      for (let i = 0; i < P.count; i++) {
        v.fromBufferAttribute(P, i).applyMatrix4(ponte.matrixWorld);
        uv[i * 2] = (v.z - info.zmin) / (info.zmax - info.zmin); uv[i * 2 + 1] = (v.x - info.xmin) / (info.xmax - info.xmin);
      }
      g.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
      if (legno) { legno.colorSpace = THREE.SRGBColorSpace; legno.flipY = false; legno.anisotropy = 8; }
      const tavole = new THREE.Mesh(g, mat({ map: legno || texturePonte(info) }, null));
      tavole.applyMatrix4(ponte.matrixWorld);
      gruppo.add(corpo, tavole);
      // gli aerei parcheggiati: un gruppo di istanze per modello, la copia leggera sul telefono
      for (const nome of new Set(PARCHEGGIO.map(p => p[0]))) {
        const intero = flotta[nome]; if (!intero) continue;
        const geo = pc ? intero : intero.userData.lod || intero, posti = PARCHEGGIO.filter(p => p[0] === nome);
        const im = new THREE.InstancedMesh(geo, taglia.materiale(geo), posti.length);
        im.castShadow = false; im.frustumCulled = false;
        posti.forEach(([, x, z, storto], i) => {
          const a = { im, i, x, z, storto, basso: intero.userData.basso, alza: ASSETTO[nome] * Math.PI / 180, brucia: 0 };
          aerei.push(a); posa(a); im.setColorAt(i, BIANCO);
        });
        gruppo.add(im);
      }
      // i segni delle bombe e dei colpi: riquadri stesi sul legno, tutti in una chiamata
      segni = new THREE.InstancedMesh(new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ map: textureBruciatura(), transparent: true, depthWrite: false,
        polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }), SEGNI);
      segni.count = 0; segni.visible = false; segni.frustumCulled = false; segni.renderOrder = 1;
      gruppo.add(segni);
      scena.add(gruppo);
      // i programmi e le immagini pronti prima di mostrarla: nessuno scatto quando entra in campo
      return compila ? Promise.race([compila(gruppo), new Promise(r => setTimeout(r, 4000))]).then(() => true) : true;
    }).catch(e => { console.warn('[portaerei del trailer] resta quella del gioco', e); return false; });
    // il trailer può finire (saltato) mentre il file arriva: allora si libera subito
    stato.then(si => { pronta = si; if (si && !acceso) libera(); });
    return stato;
  }
  let pronta = false, acceso = false, scaldato = false;

  // (15/12) il trailer partirà (apertura.js): i file si scaricano già durante il caricamento del gioco, solo nella cache del
  // browser (niente memoria tenuta qui). Al via del trailer carica() li trova lì e la nave è pronta mentre resta ferma la
  // prima immagine; prima arrivavano dalla rete a trailer avviato e la loro salita alla scheda video (~130 MB sul PC)
  // cadeva nei primi secondi, quando capitava (uno scatto)
  function scalda() {
    if (scaldato || stato) return;
    scaldato = true;
    for (const u of pc ? [FILE.pc, FILE.ponte] : [FILE.tel]) fetch(u).then(r => r.blob()).catch(() => {});
  }

  // un aereo al suo posto; bruciato si accascia su un'ala
  function posa(a) {
    d.position.set(a.x, PONTE + a.basso - 0.06 - (a.brucia ? 0.75 : 0), a.z);
    d.rotation.set(a.alza, a.storto * Math.PI / 180, a.brucia ? 0.14 * (a.i % 2 ? 1 : -1) : 0); d.scale.setScalar(1); d.updateMatrix();
    a.im.setMatrixAt(a.i, d.matrix); a.im.instanceMatrix.needsUpdate = true;
  }
  function accendi(x, y, z, forza) { if (fuochi.length < FUOCHI) fuochi.push({ x, y, z, forza }); }
  function incendia(a, ritardo) {
    if (a.brucia) return;
    a.brucia = 1;
    dopo.push({ t: orologio + ritardo, fai: eff => {
      a.im.setColorAt(a.i, NERO); a.im.instanceColor.needsUpdate = true; posa(a);
      aMondo(a.x, PONTE + 1.5, a.z, w); eff.esplodi(w.x, w.y, w.z, 0.85, false);
      segna(a.x, a.z, 9); accendi(a.x, PONTE + 1.2, a.z, 0.8);
    } });
  }
  function segna(x, z, lato) {
    if (!segni) return;
    const i = nSegni++ % SEGNI;
    d.position.set(x, PONTE + 0.03 + (i % 8) * 0.004, z); d.rotation.set(0, i * 2.4, 0); d.scale.set(lato, 1, lato); d.updateMatrix();
    segni.setMatrixAt(i, d.matrix); segni.instanceMatrix.needsUpdate = true; segni.count = Math.min(SEGNI, nSegni); segni.visible = true;
  }
  const aMondo = (x, y, z, o) => o.set(x, y, z).applyMatrix4(gruppo.matrix);
  // un punto del mondo sul ponte? nel riferimento della nave, o null
  function sulPonte(l) {
    if (!gruppo.visible) return null;
    v.set(l.x, l.y, l.z).applyMatrix4(mI);
    return Math.abs(v.x) < MEZZA + 3 && Math.abs(v.z) < LUNGA && v.y > 4 && v.y < 48 ? v : null;
  }

  // i lampi della regia (nemici3d.js, lampi); vero se cade sulla nave. Bombe e scoppi lasciano lo squarcio e il fuoco, i colpi una fila di segni
  function lampo(l) {
    const p = sulPonte(l); if (!p) return false;
    const x = THREE.MathUtils.clamp(p.x, -MEZZA + 2, MEZZA - 2), z = p.z;
    if (l.tipo === 'bombaNave' || l.tipo === 'esplosione') {
      const forza = l.tipo === 'bombaNave' ? 1.3 : 0.9;
      segna(x, z, 13 * forza); accendi(x, PONTE + 0.5, z, forza);
      voluta = Math.min(INCLINA_MAX, voluta + 0.018 * forza);
      for (const a of aerei) { const r = Math.hypot(a.x - x, a.z - z); if (r < 15 * forza) incendia(a, 0.12 + r * 0.03); }
    } else if (l.tipo === 'scintille' && l.nave) {
      segna(x, z, 1.5); segna(x + 0.9, z - 2.2, 1.2);
      for (const a of aerei) if (Math.hypot(a.x - x, a.z - z) < 6.5) incendia(a, 0.06 + (a.i % 3) * 0.07);
    }
    return true;
  }

  // a ogni fotogramma in cui il trailer gira: matrice della nave (nemici3d.js), eff: gli effetti. Torna vero se la disegna lei
  function disegna(matrice, dt, eff, fumaOra) {
    if (!pronta) return false;
    orologio += dt;
    lista += (voluta - lista) * Math.min(1, dt * 0.35);
    gruppo.matrix.copy(matrice).multiply(m.makeRotationZ(-lista));
    gruppo.matrixWorldNeedsUpdate = true; mI.copy(gruppo.matrix).invert(); gruppo.visible = true;
    for (let i = dopo.length - 1; i >= 0; i--) if (orologio >= dopo[i].t) { const f = dopo[i]; dopo.splice(i, 1); f.fai(eff); }
    // i fuochi: due a caso per volta, così il costo non cresce con quanti sono
    if (fumaOra) for (let k = 0; k < Math.min(2, fuochi.length); k++) {
      const f = fuochi[Math.floor(Math.random() * fuochi.length)];
      aMondo(f.x, f.y, f.z, w); eff.rogo(w.x, w.y, w.z, f.forza);
    }
    return true;
  }
  // la nave torna intera (il trailer comincia, o finisce: allora si nasconde)
  function riparti(si) {
    acceso = si;
    gruppo.visible = false; nSegni = 0; if (segni) { segni.count = 0; segni.visible = false; }
    fuochi = []; dopo = []; lista = voluta = 0; orologio = 0;
    for (const a of aerei) { a.brucia = 0; posa(a); a.im.setColorAt(a.i, BIANCO); a.im.instanceColor.needsUpdate = true; }
    if (!si && pronta) libera();
  }
  // finito il trailer la memoria si libera: si vede solo lì
  function libera() {
    scena.remove(gruppo);
    gruppo.traverse(o => {
      if (!o.isMesh) return;
      if (o.isInstancedMesh) { o.dispose(); if (o !== segni) return; }       // gli aerei usano i modelli del gioco
      o.geometry.dispose(); o.material.map?.dispose(); o.material.normalMap?.dispose(); o.material.dispose();
    });
    gruppo.clear(); aerei = []; segni = null; pronta = false; stato = null;
  }
  return { carica, scalda, disegna, lampo, riparti, pronta: () => pronta, gruppo };
}

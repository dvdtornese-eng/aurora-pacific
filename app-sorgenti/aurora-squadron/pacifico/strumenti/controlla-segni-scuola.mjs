// Controllo (nella build): i segni della scuola di volo stanno DAVANTI all'aereo, mai tra la camera e l'aereo (18/12, Davide:
// «nella scuola di volo le frecce e gli indicatori devono stare di fronte all'aereo, non dietro tra aereo e telecamera del
// giocatore: altrimenti non vedo nulla»). Prima i segni erano una scena a parte, disegnata sopra l'immagine finita a un palmo dalla
// camera: coprivano l'ala e il muso. Questo controllo misura, con la vera matematica di three.js (camera, quaternioni, proiezione):
//   1. ogni freccia e ogni anello sta più lontano dalla camera dell'aereo di almeno OLTRE_AEREO metri (lungo l'asse della
//      camera e in linea d'aria), in ogni visuale (da dietro, cabina, dorso, ala, muso, passaggio), con l'aereo dritto e in
//      virata/cabrata, su tutti gli schermi (iPhone e iPad in piedi e di lato, Mac), con ogni segno possibile;
//   2. stanno dentro lo schermo e non sono più grandi di un quarto dell'altezza (prima quasi un terzo: coprivano la vista);
//   3. da dietro, frecce e anelli sul mirino stanno SOPRA l'aereo sullo schermo (davanti al muso), non sopra di lui;
//   4. i materiali non hanno profondità e rispettano lo stencil del proprio aereo (così lui resta intero e davanti a loro);
//   5. scena.js li mette nella scena PRIMA di disegnarla e non li ridisegna più sopra l'immagine finita (il vecchio modo).
// Esce con 1 se qualcosa non va. Nessun browser: si esegue in un attimo.
import fs from 'node:fs'; import path from 'node:path';
import * as THREE from 'three';
import { PAC } from './comune.mjs';
const { creaSegni, OLTRE_AEREO, DAVANTI_MUSO } = await import(path.join(PAC, 'src/scuola-segni.js'));

let errori = 0, prove = 0;
const male = [];
const ok = (cosa, si, d) => { prove++; if (!si) { errori++; if (male.length < 25) male.push(`NO  ${cosa}${d ? '  ' + d : ''}`); } };

const SCHERMI = [['iphone in piedi', 390, 844], ['iphone di lato', 844, 390], ['ipad in piedi', 820, 1180], ['ipad di lato', 1180, 820], ['mac', 1440, 900]];
const ASSETTI = { dritto: [0, 0, 0], virata: [0.0, 0.7, 0.9], cabrata: [0.45, 0, 0], picchiata: [-0.5, -0.4, 0.3] };   // beccheggio, imbardata, rollio (rad)
const FOV = 60;

// la camera di ogni visuale, rispetto all'aereo (come in scena.js: dietro con CHASE_ARENA, le altre attaccate all'aereo)
function camera(vista, W, H, q) {
  const cam = new THREE.PerspectiveCamera(FOV, W / H, 1, 60000);
  const F = new THREE.Vector3(0, 0, -1).applyQuaternion(q), U = new THREE.Vector3(0, 1, 0).applyQuaternion(q), R = new THREE.Vector3(1, 0, 0).applyQuaternion(q);
  const p = new THREE.Vector3(0, 800, 0);
  const attacca = (da, dav, su, giu = 0) => { cam.position.copy(p).addScaledVector(R, da).addScaledVector(U, su).addScaledVector(F, dav); cam.quaternion.copy(q); cam.rotateX(-giu); };
  let visibile = true;
  if (vista === 'dietro' || vista === 'dietro-lontana') {
    // come CHASE_ARENA: 8 m dietro e 2,8 sopra, più la molla (vel / SEGUE ≈ 8 m); lontana: telefono dritto (k > 1) o molla lunga
    const lontana = vista === 'dietro' ? 20 : 45, su = vista === 'dietro' ? 5 : 11;
    cam.position.copy(p).addScaledVector(F, -lontana).addScaledVector(U, su); cam.up.copy(U);
    const giu = Math.atan2(su, lontana) + Math.atan((1 - 2 * 0.39) * Math.tan(FOV * Math.PI / 360));
    const bassa = Math.tan(giu) * (lontana + 30) - su;
    cam.lookAt(p.clone().addScaledVector(F, 30).addScaledVector(U, -bassa));
  } else if (vista === 'cabina') { attacca(0, -0.6, 1.2, 0.06); visibile = false; }
  else if (vista === 'dorso') attacca(0, 1.5, 2.2, 0.07);
  else if (vista === 'ala') attacca(5.5, -0.5, 1.2, 0.03);
  else if (vista === 'muso') attacca(0, -3.5, 0.6, 0.05);
  else if (vista === 'passaggio') { cam.position.copy(p).add(new THREE.Vector3(260, 40, -140)); cam.up.set(0, 1, 0); cam.lookAt(p); }
  cam.updateMatrixWorld();
  return { cam, p, visibile };
}
const VISTE = ['dietro', 'dietro-lontana', 'cabina', 'dorso', 'ala', 'muso', 'passaggio'];

// i segni possibili: frecce, anello sul bersaglio (lontano, vicino, dietro, di lato), pista
const segniDi = (p, F) => ({
  sx: [{ t: 'sx', ok: false }], dx: [{ t: 'dx', ok: false }], su: [{ t: 'su', ok: false }], giu: [{ t: 'giu', ok: false }],
  'sx ok': [{ t: 'sx', ok: true }],
  'anello lontano': [{ t: 'bersaglio', x: p.x + F.x * 600, y: p.y + F.y * 600, z: p.z + F.z * 600, ok: false }],
  'anello vicino': [{ t: 'bersaglio', x: p.x + F.x * 45, y: p.y + F.y * 45, z: p.z + F.z * 45, ok: false }],
  'anello dietro': [{ t: 'bersaglio', x: p.x - F.x * 600, y: p.y - F.y * 600, z: p.z - F.z * 600, ok: false }],
  'anello di lato': [{ t: 'bersaglio', x: p.x + 900, y: p.y, z: p.z, ok: false }],
  pista: [{ t: 'meta', x: p.x - 2300, y: 40, z: p.z + 700, ok: false }],
  'freccia e tasto': [{ t: 'sx', ok: false }, { t: 'tasto', k: 'boost', ok: false }],
});

let provati = 0;
for (const [sn, W, H] of SCHERMI) {
  for (const [an, [be, im, ro]] of Object.entries(ASSETTI)) {
    const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(be, im, ro, 'YXZ'));
    for (const vista of VISTE) {
      const { cam, p, visibile } = camera(vista, W, H, q);
      const scena = new THREE.Scene(), aereo = new THREE.Object3D(); aereo.position.copy(p); aereo.quaternion.copy(q); scena.add(aereo);
      const segni = creaSegni(scena, cam);
      const F = new THREE.Vector3(0, 0, -1).applyQuaternion(q);
      const dAereo = visibile ? cam.position.distanceTo(p) : 0;
      const dir = cam.getWorldDirection(new THREE.Vector3());
      for (const [nome, lista] of Object.entries(segniDi(p, F))) {
        const et = `${sn} · ${vista} · ${an} · ${nome}`;
        segni.aggiorna({ segni: lista }, { aereo, visibile }, W, H, 1.3, 0.016, false);
        const mesh = segni.gruppo.children.filter(m => m.visible);
        provati++;
        const attesi = lista.filter(g => g.t !== 'tasto').length;
        ok(`${et}: i segni ci sono`, segni.gruppo.visible && mesh.length >= attesi);
        const prof = m => m.position.clone().sub(cam.position).dot(dir);
        const lontani = mesh.filter(m => prof(m) < dAereo + OLTRE_AEREO - 0.01 || m.position.distanceTo(cam.position) < dAereo + OLTRE_AEREO - 0.01);
        ok(`${et}: oltre l'aereo (camera-aereo ${dAereo.toFixed(1)} m, minimo ${OLTRE_AEREO} m più lontano)`, !lontani.length,
          lontani.map(m => `${prof(m).toFixed(1)} m`).join(', '));
        // sullo schermo: il centro e la grandezza (geometria: frecce alte 2, anelli di raggio 1; la scala è la mezza misura in metri)
        const tanM = Math.tan(FOV * Math.PI / 360);
        for (const m of mesh) {
          const n = m.position.clone().project(cam), px = (n.x + 1) / 2 * W, py = (1 - n.y) / 2 * H, mezza = m.scale.x / (2 * prof(m) * tanM) * H;
          ok(`${et}: dentro lo schermo (${px.toFixed(0)},${py.toFixed(0)} r${mezza.toFixed(0)})`, px - mezza > -1 && px + mezza < W + 1 && py - mezza > -1 && py + mezza < H + 1);
          ok(`${et}: non troppo grande (r${mezza.toFixed(0)} px su ${H})`, mezza <= 0.125 * H);
        }
        // da dietro: le frecce e l'anello sul mirino stanno sopra l'aereo sullo schermo (davanti al muso), non su di lui
        if ((vista === 'dietro' || vista === 'dietro-lontana') && an === 'dritto' && ['sx', 'dx', 'su', 'anello lontano'].includes(nome)) {
          const a = p.clone().project(cam), ay = (1 - a.y) / 2 * H;
          const alti = mesh.filter(m => (1 - m.position.clone().project(cam).y) / 2 * H > ay);
          ok(`${et}: sopra l'aereo sullo schermo (aereo a ${ay.toFixed(0)} px dall'alto)`, !alti.length, alti.map(m => ((1 - m.position.clone().project(cam).y) / 2 * H).toFixed(0)).join(', '));
        }
        // la profondità è davanti al muso: i segni stanno in avanti rispetto all'aereo, lungo la sua rotta (non dietro di lui)
        if ((vista === 'dietro' || vista === 'dietro-lontana') && ['sx', 'dx', 'su', 'giu'].includes(nome)) {
          const dietro = mesh.filter(m => m.position.clone().sub(p).dot(F) < 0);
          ok(`${et}: davanti al muso (non dietro l'aereo)`, !dietro.length);
        }
      }
      // i materiali: sopra a tutto tranne il proprio aereo (lo stencil che scrive marcaStencil in scena.js)
      for (const mat of segni.materiali()) {
        ok('materiali: niente profondità', mat.depthTest === false && mat.depthWrite === false);
        ok('materiali: rispettano lo stencil del proprio aereo', mat.stencilWrite === true && mat.stencilFunc === THREE.NotEqualStencilFunc && mat.stencilRef === 1 && mat.stencilWriteMask === 0);
        ok('materiali: niente nebbia né tono', mat.fog === false && mat.toneMapped === false);
      }
      segni.nascondi();
      ok('nascondi() toglie tutto', !segni.gruppo.visible && segni.gruppo.children.every(m => !m.visible));
    }
  }
}

// scena.js: i segni si mettono nella scena prima del disegno e non si ridisegnano sopra l'immagine finita
const sc = fs.readFileSync(path.join(PAC, 'src/scena.js'), 'utf8');
const iAgg = sc.indexOf('segni3d.aggiorna('), iDis = sc.indexOf('if (schermo) schermo.disegna(dt)', iAgg);
ok('scena.js: i segni si aggiornano prima di disegnare la scena', iAgg > 0 && iDis > iAgg);
ok('scena.js: i segni stanno nella scena (creaSegni(scena, camera))', /creaSegni\(scena, camera\)/.test(sc));
ok('scena.js: niente disegno dei segni sopra l\'immagine finita', !/segni3d\.disegna\(/.test(sc) && !/creaSegni\(renderer\)/.test(sc));
ok('scena.js: l\'aereo scrive 1 nello stencil (marcaStencil)', /marcaStencil\(aereo\.gruppo\)/.test(sc));
ok('i segni stanno davanti al muso (DAVANTI_MUSO ≥ 100 m, OLTRE_AEREO ≥ 30 m)', DAVANTI_MUSO >= 100 && OLTRE_AEREO >= 30);

for (const m of male) console.error(m);
if (errori) { console.error(`\ncontrolla-segni-scuola: ${errori} controlli falliti su ${prove}`); process.exit(1); }
console.log(`controlla-segni-scuola: ok (${prove} controlli su ${provati} disposizioni: 5 schermi × 4 assetti × ${VISTE.length} visuali × 11 segni)`);

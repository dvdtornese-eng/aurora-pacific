// Aurora Squadron: Pacific 1942 — la grafica delle armi d'attacco del giocatore: bombe, bombe a grappolo, bombette e
// razzi (16/12, fase D1). La simulazione (sim/armi.js) tiene l'elenco `partita.ordigni` ({t, x, y, z, vx, vy, vz};
// t: 0 bomba, 1 grappolo, 2 bombetta, 3 razzo); qui lo si legge ogni fotogramma e lo si disegna.
//
// Regole di grafica (REGOLE-GRAFICA.md): niente mesh né materiali nuovi per fotogramma. Quattro InstancedMesh a pool
// fisso (bombe, grappoli, bombette, razzi) più uno per il punto luminoso dei razzi: ogni fotogramma si riscrivono solo
// le matrici. Nessun oggetto o vettore nuovo nel ciclo. Il fumo del razzo e gli scoppi usano le particelle già
// presenti (grafica/effetti.js), niente sistemi in più.
// Solo grafica: qui si può usare Math liberamente.

import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';

const MAX = { bomba: 24, grappolo: 12, bombetta: 160, razzo: 16, siluro: 12 };
const TIPO = { BOMBA: 0, GRAPPOLO: 1, BOMBETTA: 2, RAZZO: 3, SILURO: 4 };
// misure in metri: lunghezza e larghezza del corpo (la geometria è alta 1 e larga 1, la matrice la scala)
// (16/12, proporzioni d'epoca) sotto l'ala sono grandi come in volo: bomba da 500 lb (circa 1,5 m, 0,36 m di diametro, un po'
// ingrandita per vedersi), razzo HVAR da 5 pollici (1,8 m, accorciato a 1,25 per stare nella corda dell'ala; 0,13 m): prima erano il doppio e coprivano l'ala
const MISURE = {
  bomba: { lungo: 1.7, largo: 0.42 }, grappolo: { lungo: 1.9, largo: 0.5 },
  bombetta: { lungo: 0.7, largo: 0.2 }, razzo: { lungo: 1.25, largo: 0.13 },
  mk13: { lungo: 4.1, largo: 0.57 },   // (regole 135) il Mk 13 del TBF: 13,5 piedi (4,1 m) per 22,4 pollici (0,57 m); stessa forma del siluro dei B5N, che per ora fa le sue veci
  siluro: { lungo: 5.3, largo: 0.55 },   // (42) il siluro dei B5N (Type 91), in acqua verso la portaerei amica
};
// la forma non deve sparire da lontano: sullo schermo mai meno di tanti pixel di larghezza
const PIXEL_MINIMI = 3.2;

// un corpo di rivoluzione con la punta in −z (lo stesso verso dei traccianti), lungo 1 e largo 1.
// profilo: [posizione 0 (punta) … 1 (coda), raggio 0…0,5]. banda: tratto [da, a] dipinto chiaro (colore a vertice)
function corpo(profilo, scuro, chiaro, banda = null, lati = 8) {
  const pts = profilo.map(([u, r]) => new THREE.Vector2(r, 0.5 - u));       // la Lathe gira attorno a Y, punta in +y
  const g = new THREE.LatheGeometry(pts, lati);
  g.rotateX(-Math.PI / 2);                                                  // +y → −z
  const pos = g.attributes.position, col = new Float32Array(pos.count * 3);
  const cs = new THREE.Color(scuro), cc = new THREE.Color(chiaro);
  for (let i = 0; i < pos.count; i++) {
    const u = pos.getZ(i) + 0.5;                                            // 0 punta … 1 coda
    const c = banda && u >= banda[0] && u <= banda[1] ? cc : cs;
    col[i * 3] = c.r; col[i * 3 + 1] = c.g; col[i * 3 + 2] = c.b;
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  return g;
}

// (16/12) quattro pinne piane a croce (lastre sottili) dal tratto [da, a] del corpo, sporgenti fino a `raggio` (in unità del
// corpo: il raggio del corpo è 0,5). Si fonde con la geometria del corpo: un solo oggetto, nessuna chiamata di disegno in più.
function pinneCroce(corpoGeo, { da, a, raggio, colore }) {
  const pezzi = [corpoGeo.index ? corpoGeo.toNonIndexed() : corpoGeo];
  pezzi[0].deleteAttribute('uv');
  const c = new THREE.Color(colore);
  for (const giro of [0, Math.PI / 2]) {
    const b = new THREE.BoxGeometry(0.04, raggio * 2, a - da);
    b.translate(0, 0, (da + a) / 2 - 0.5);                // la punta del corpo sta a z −0,5, la coda a +0,5
    b.rotateZ(giro);
    const g = b.toNonIndexed(); g.deleteAttribute('uv');
    const col = new Float32Array(g.attributes.position.count * 3);
    for (let i = 0; i < col.length; i += 3) { col[i] = c.r; col[i + 1] = c.g; col[i + 2] = c.b; }
    g.setAttribute('color', new THREE.BufferAttribute(col, 3));
    pezzi.push(g);                                         // due lastre incrociate = quattro pinne
  }
  return mergeGeometries(pezzi);
}
const senzaUv = g => { const n = g.index ? g.toNonIndexed() : g.clone(); n.deleteAttribute('uv'); return n; };
// il carico appeso porta con sé il suo piloncino (o le due slitte del razzo): sopra il corpo, alto `alto` metri, lungo `lungo`
function conPilone(geo, mis, alto, lungo, larghezza = 0.07) {
  const g = geo.index ? geo.toNonIndexed() : geo.clone();
  if (g.attributes.uv) g.deleteAttribute('uv');
  const h = alto / mis.largo, w = larghezza / mis.largo, l = lungo / mis.lungo;
  const p = new THREE.BoxGeometry(w, h * 1.2, l).toNonIndexed(); p.deleteAttribute('uv');
  p.translate(0, 0.5 + h * 0.5, 0.04);                    // dal dorso del corpo (un filo dentro) fino al ventre dell'ala
  const col = new Float32Array(p.attributes.position.count * 3);
  for (let i = 0; i < col.length; i += 3) { col[i] = 0.2; col[i + 1] = 0.21; col[i + 2] = 0.2; }
  p.setAttribute('color', new THREE.BufferAttribute(col, 3));
  return mergeGeometries([g, p]);
}

export function creaOrdigni(scena, effetti, camera, aereoGruppo = null) {
  // (16/12) bomba d'epoca (tipo AN-M64): naso a ogiva con la spoletta, corpo pieno, coda che si stringe, quattro pinne a croce
  // fra la coda e il bordo, una fascia gialla dietro l'ogiva. Pinne comprese, tutto in una geometria sola.
  const gBomba = pinneCroce(corpo([[0, 0], [0.012, 0.09], [0.05, 0.2], [0.13, 0.38], [0.24, 0.48], [0.38, 0.5], [0.58, 0.5], [0.74, 0.42], [0.86, 0.3], [0.9, 0.26]], '#4b5036', '#c8b24c', [0.15, 0.2], 10),
    { da: 0.72, a: 1, raggio: 0.64, colore: '#3d422d' });
  // grappolo: più tozzo, con una fascia chiara a metà (la riconosci subito in volo), pinne più piccole
  const gGrappolo = pinneCroce(corpo([[0, 0], [0.012, 0.1], [0.06, 0.24], [0.16, 0.42], [0.28, 0.5], [0.55, 0.5], [0.75, 0.43], [0.88, 0.32], [0.92, 0.28]], '#4d5239', '#e0d6a8', [0.34, 0.52], 10),
    { da: 0.76, a: 1, raggio: 0.6, colore: '#3d422d' });
  const gBombetta = corpo([[0, 0], [0.12, 0.35], [0.4, 0.5], [0.8, 0.3], [1, 0.4]], '#272a24', '#272a24', null, 6);
  // razzo HVAR: tubo sottile con ogiva, una fascia chiara dietro l'ogiva; le pinne sono a parte (gPinne)
  const gRazzo = corpo([[0, 0], [0.04, 0.2], [0.12, 0.42], [0.22, 0.5], [0.95, 0.5], [1, 0.4]], '#6f7658', '#c9c3a0', [0.2, 0.26], 8);
  const matCorpo = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.55, metalness: 0.35 });
  // il punto luminoso in fondo al razzo: additivo, non dipende dalla luce
  const gLume = new THREE.IcosahedronGeometry(0.5, 1);
  const matLume = new THREE.MeshBasicMaterial({ color: '#ffd9a0', transparent: true, opacity: 0.95, blending: THREE.AdditiveBlending, depthWrite: false, fog: false, toneMapped: false });
  matLume.color.setScalar(2);

  const fare = (g, m, max) => {
    const im = new THREE.InstancedMesh(g, m, max);
    im.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
    im.frustumCulled = false; im.count = 0; im.visible = false; im.castShadow = false; im.receiveShadow = false;
    scena.add(im);
    return im;
  };
  const imBomba = fare(gBomba, matCorpo, MAX.bomba);
  const imGrappolo = fare(gGrappolo, matCorpo, MAX.grappolo);
  const imBombetta = fare(gBombetta, matCorpo, MAX.bombetta);
  const imRazzo = fare(gRazzo, matCorpo, MAX.razzo);
  // (42) il siluro: ogiva tonda, corpo lungo, coda sottile; grigio scuro con la testa chiara. Corre a pelo d'acqua
  const gSiluro = corpo([[0, 0], [0.05, 0.3], [0.14, 0.46], [0.5, 0.5], [0.85, 0.4], [1, 0.28]], '#3a3f3a', '#c9b88a', [0, 0.14]);
  const imSiluro = fare(gSiluro, matCorpo, MAX.siluro);
  const imLume = fare(gLume, matLume, MAX.razzo);
  // le pinne del razzo: due piastre in croce, una sola geometria condivisa col corpo non c'è, quindi un quinto pool
  const gPinne = new THREE.BufferGeometry();
  {
    // quattro triangoli sottili alla coda (z da 0,28 a 0,5): due piani in croce, doppia faccia
    const p = [], r = 0.5;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.push(dx * 1.1 * r * 2, dy * 1.1 * r * 2, 0.5, dx * 0.1, dy * 0.1, 0.24, dx * 0.1, dy * 0.1, 0.5);   // (16/12) sporgono più del corpo, come le pinne HVAR
    gPinne.setAttribute('position', new THREE.Float32BufferAttribute(p, 3));
    const c = new Float32Array(p.length); for (let i = 0; i < c.length; i += 3) { c[i] = 0.35; c[i + 1] = 0.36; c[i + 2] = 0.33; }
    gPinne.setAttribute('color', new THREE.BufferAttribute(c, 3));
    gPinne.computeVertexNormals();
  }
  const matPinne = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.6, metalness: 0.3, side: THREE.DoubleSide });
  const imPinne = fare(gPinne, matPinne, MAX.razzo);
  // le stesse forme per il carico appeso, ognuna col suo piloncino (il razzo con le pinne e due slitte)
  const PILONE = { bomba: 0.1, grappolo: 0.1, razzo: 0.05 };
  const gBombaApp = conPilone(gBomba, MISURE.bomba, PILONE.bomba, 0.6, 0.07);
  const gGrappoloApp = conPilone(gGrappolo, MISURE.grappolo, PILONE.grappolo, 0.66, 0.07);
  const gRazzoApp = conPilone(mergeGeometries([senzaUv(gRazzo), gPinne]), MISURE.razzo, PILONE.razzo, 0.9, 0.04);

  // ---- (16/12) il carico appeso sotto le ali dell'aereo del giocatore ----
  // Le stesse forme delle bombe e dei razzi in volo (stesse geometrie), ma come oggetti fissi figli del gruppo dell'aereo:
  // 14 pezzi (4 bombe, 2 grappoli, 8 razzi) che si accendono e si spengono secondo `partita.ord` (niente di nuovo per
  // fotogramma, solo `visible`). Dove stanno lo dice la scheda dell'aereo (src/aerei/<id>.js, `carico`): `ala` è la linea
  // del ventre dell'ala [[x, y]…] (metri, lato destro), `z` dove sta il carico lungo l'aereo, `stazioni` le x di ogni pezzo.
  // Ordine di sparizione: bombe sinistra-destra, dentro prima; razzi a coppie (come la salva), da dentro a fuori.
  const carico = { bombe: null, grappoli: null, razzi: null, pinne: null, siluro: null, mat: null, gruppo: null };
  // un po' di luce propria: appesi sotto l'ala stanno sempre in ombra e vedrebbero neri
  const matAppeso = matCorpo.clone(); matAppeso.emissive = new THREE.Color('#2a2f24'); matAppeso.envMapIntensity = 0.6; matAppeso.side = THREE.DoubleSide;   // doppia faccia: ci sono le pinne sottili
  const ventre = (ala, x) => {   // la quota del ventre dell'ala a x metri dal centro (interpolata, ferma agli estremi)
    if (x <= ala[0][0]) return ala[0][1];
    for (let i = 1; i < ala.length; i++) if (x <= ala[i][0]) { const a = ala[i - 1], b = ala[i]; return a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0]); }
    return ala[ala.length - 1][1];
  };
  function montaCarico(scheda) {
    if (!aereoGruppo) return;
    if (carico.gruppo) { aereoGruppo.remove(carico.gruppo); carico.gruppo = null; }
    carico.bombe = carico.grappoli = carico.razzi = carico.pinne = carico.siluro = carico.mat = null;
    if (!scheda) return;
    const G = carico.gruppo = new THREE.Group(); G.userData.carico = true;
    // (16/12, fluidità) ogni specie di carico è una InstancedMesh sola: i pezzi spariscono nell'ordine dello sgancio, quindi
    // basta il conto (`count`) di quelli ancora appesi. Prima erano 42 mesh, una chiamata di disegno l'una.
    // (16/12) ogni pezzo sta a (x, quota, z) dalla scheda: x della stazione, quota = ventre misurato dell'ala in quel punto meno
    // l'altezza del piloncino meno mezzo corpo, z uguale per tutti (assi paralleli alla fusoliera, ala sinistra specchio della destra)
    const pezzo = (lista, mis, x, lato, ala, z, pilone) => {
      lista.push(new THREE.Matrix4().compose(new THREE.Vector3(lato * x, ventre(ala, x) - pilone - mis.largo * 0.5, z), new THREE.Quaternion(), new THREE.Vector3(mis.largo, mis.largo, mis.lungo)));
    };
    const st = scheda.stazioni, ala = scheda.ala, z = scheda.z;
    const mB = [], mG = [], mR = [];
    for (const x of st.bombe) for (const lato of [-1, 1]) pezzo(mB, MISURE.bomba, x, lato, ala, z, PILONE.bomba);
    for (const x of st.grappolo) for (const lato of [-1, 1]) pezzo(mG, MISURE.grappolo, x, lato, ala, z, PILONE.grappolo);
    for (const x of st.razzi) for (const lato of [-1, 1]) pezzo(mR, MISURE.razzo, x, lato, ala, scheda.zr ?? z, PILONE.razzo);
    const fai = (geo, mat, mats) => {
      if (!mats.length) return null;
      const im = new THREE.InstancedMesh(geo, mat, mats.length);
      mats.forEach((mm, i) => im.setMatrixAt(i, mm));
      im.userData.carico = true; im.castShadow = false; im.receiveShadow = false; im.frustumCulled = false; im.visible = false; im.count = 0;
      G.add(im); return im;
    };
    carico.bombe = fai(gBombaApp, matAppeso, mB); carico.grappoli = fai(gGrappoloApp, matAppeso, mG);
    carico.razzi = fai(gRazzoApp, matAppeso, mR);
    // (regole 135) il Mk 13 sta sull'asse, sotto il ventre della fusoliera (`scheda.siluro`: y e z del centro): solo gli aerei che
    // lo portano (il TBF) hanno la voce. Stessa forma del siluro in volo e in acqua, nessuna geometria in più
    const mS = scheda.siluro ? [new THREE.Matrix4().compose(new THREE.Vector3(0, scheda.siluro.y, scheda.siluro.z), new THREE.Quaternion(), new THREE.Vector3(MISURE.mk13.largo, MISURE.mk13.largo, MISURE.mk13.lungo))] : [];
    carico.siluro = fai(gSiluro, matAppeso, mS);
    carico.mat = { b: mB, g: mG, r: mR, s: mS };   // dove sta ogni pezzo appeso (sul gruppo dell'aereo): da lì parte l'ordigno sganciato
    aereoGruppo.add(G);
  }
  // quanti pezzi si vedono: tutti dove c'è un carico (`ord`), nessuno altrove (trailer, menu, Dogfight, missioni di caccia)
  function mostraCarico(s) {
    if (!carico.gruppo) return;
    const o = s && s.ord;
    // col siluro (`siluroCarico`) sotto le ali non ci sono bombe: l'unico pezzo «b» è il Mk 13 sotto la fusoliera
    const mk = !!(s && s.siluroCarico && carico.siluro);
    if (carico.siluro) { carico.siluro.count = mk && o && o.b > 0 ? 1 : 0; carico.siluro.visible = carico.siluro.count > 0; }
    for (const [im, n] of [[carico.bombe, o && !mk ? o.b : 0], [carico.grappoli, o ? o.g : 0], [carico.razzi, o ? o.r : 0]]) {
      if (!im) continue;
      im.count = Math.max(0, Math.min(im.instanceMatrix.count, n | 0)); im.visible = im.count > 0;
    }
  }

  // niente vettori nuovi nel ciclo
  const m = new THREE.Matrix4(), A = new THREE.Vector3(), L = new THREE.Vector3(), U = new THREE.Vector3(), B = new THREE.Vector3(), S = new THREE.Vector3();
  const SU = new THREE.Vector3(0, 1, 0);
  let perPixel = 0.001;
  // le bombe dell'ultimo fotogramma: servono a riconoscere uno scoppio di bomba (vedi lampi)
  const ultime = new Float32Array(MAX.bomba * 3); let nUltime = 0;

  // scrive in m la matrice di un corpo con la punta verso (vx, vy, vz), lungo `lungo` e largo `largo` (ingranditi se da
  // lontano sarebbero più sottili di PIXEL_MINIMI), centrato in (x, y, z)
  function stendi(x, y, z, vx, vy, vz, mis, bec = 0) {
    A.set(vx, vy, vz); if (A.lengthSq() < 1e-6) A.set(0, -1, 0); A.normalize();
    L.crossVectors(A, SU); if (L.lengthSq() < 1e-4) L.set(1, 0, 0); L.normalize();   // lato
    U.crossVectors(L, A);                                                              // «su» del corpo
    if (bec) {   // (regole 135, sgancio) il muso si alza o si abbassa di `bec` radianti attorno all'asse laterale
      const c = Math.cos(bec), sn = Math.sin(bec), ax = A.x, ay = A.y, az = A.z;
      A.set(ax * c + U.x * sn, ay * c + U.y * sn, az * c + U.z * sn);
      U.set(U.x * c - ax * sn, U.y * c - ay * sn, U.z * c - az * sn);
    }
    const d = Math.hypot(x - camera.position.x, y - camera.position.y, z - camera.position.z);
    const k = Math.max(1, d * perPixel * PIXEL_MINIMI / mis.largo);
    // la geometria ha la punta in −z: l'asse z della matrice va all'indietro
    m.makeBasis(S.copy(L).multiplyScalar(mis.largo * k), B.copy(U).multiplyScalar(mis.largo * k), A.multiplyScalar(-mis.lungo * Math.min(k, 3)));
    m.setPosition(x, y, z);
    return d;
  }

  // (regole 135, sgancio) ogni ordigno con `pz` (indice del pezzo appeso) parte dal suo pilone, non dal centro dell'aereo: la
  // differenza fra il punto del pezzo appeso e quello della simulazione si tiene e si scioglie in due secondi e mezzo. La bomba
  // (e il siluro) si stacca col muso che beccheggia (piccola oscillazione che si smorza), il razzo si accende con una vampata.
  const partenze = new WeakMap(), PW = new THREE.Vector3(), XW = new THREE.Vector3();
  function partenza(o) {
    let p = partenze.get(o);
    if (p) return p;
    p = { ox: 0, oy: 0, oz: 0, t: 0, nuovo: true };
    partenze.set(o, p);
    const lista = carico.gruppo && carico.mat && (o.t === TIPO.BOMBA ? carico.mat.b : o.t === TIPO.GRAPPOLO ? carico.mat.g : o.t === TIPO.RAZZO ? carico.mat.r : o.t === TIPO.SILURO ? carico.mat.s : null);
    if (o.pz === undefined || !lista) return p;
    let k = o.pz;
    if (o.t === TIPO.RAZZO) {   // il lato: se l'asse x dell'aereo guarda a sinistra della salva, i due razzi si scambiano
      aereoGruppo.updateMatrixWorld(true);
      XW.setFromMatrixColumn(aereoGruppo.matrixWorld, 0);
      const vx = o.vx, vz = o.vz, l = Math.hypot(vx, vz) || 1;
      if (XW.x * (-vz / l) + XW.z * (vx / l) < 0) k ^= 1;
    }
    const mm = lista[k];
    if (!mm) return p;
    aereoGruppo.updateMatrixWorld(true);
    PW.setFromMatrixPosition(mm).applyMatrix4(aereoGruppo.matrixWorld);
    p.ox = PW.x - o.x; p.oy = PW.y - o.y; p.oz = PW.z - o.z;
    return p;
  }
  const dolce = t => { const f = Math.max(0, 1 - t / 2.5); return f * f * (3 - 2 * f); };
  const beccheggio = t => (t < 2.5 ? 0.17 * Math.exp(-t * 2.2) * Math.cos(t * 6.5) : 0);

  // chiamata ogni fotogramma con la partita da disegnare (o con una senza ordigni: il trailer, il menu)
  // `pulito`: la vetrina del menu (18/12): l'aereo si mostra SENZA carico appeso, qualunque cosa dica la partita (la copia del menu
  // dal vivo eredita `ord` dalla partita: con OPEN BATTLE le bombe comparivano sull'aereo scelto nell'hangar). Unica eccezione,
  // `anteprima`: mentre si sceglie il carico nell'hangar delle armi (Davide: «come il garage di Need for Speed») si vede appeso
  // quello scelto, {b, g, r}; chiusa la scelta l'aereo torna pulito.
  let anteprima = null;
  function anteprimaCarico(o) { anteprima = o ? { b: o.b | 0, g: o.g | 0, r: o.r | 0 } : null; }
  function aggiorna(s, dt, pPx, pulito = false) {
    perPixel = pPx || perPixel;
    mostraCarico(pulito ? (anteprima && { ord: anteprima }) : s);
    const L2 = s && s.ordigni;
    let nb = 0, ng = 0, nbt = 0, nr = 0, ns = 0;
    nUltime = 0;
    if (L2) for (let i = 0; i < L2.length; i++) {
      const o = L2[i];
      if (o.t === TIPO.BOMBA) {
        if (nb >= MAX.bomba) continue;
        const p = partenza(o), f = dolce(p.t); p.t += dt;
        stendi(o.x + p.ox * f, o.y + p.oy * f, o.z + p.oz * f, o.vx, o.vy, o.vz, MISURE.bomba, beccheggio(p.t)); imBomba.setMatrixAt(nb++, m);
        ultime[nUltime * 3] = o.x; ultime[nUltime * 3 + 1] = o.y; ultime[nUltime * 3 + 2] = o.z; nUltime++;
      } else if (o.t === TIPO.GRAPPOLO) {
        if (ng >= MAX.grappolo) continue;
        const p = partenza(o), f = dolce(p.t); p.t += dt;
        stendi(o.x + p.ox * f, o.y + p.oy * f, o.z + p.oz * f, o.vx, o.vy, o.vz, MISURE.grappolo, beccheggio(p.t)); imGrappolo.setMatrixAt(ng++, m);
      } else if (o.t === TIPO.SILURO) {   // (regole 135) il Mk 13 che cade dal TBF
        if (ns >= MAX.siluro) continue;
        const p = partenza(o), f = dolce(p.t); p.t += dt;
        stendi(o.x + p.ox * f, o.y + p.oy * f, o.z + p.oz * f, o.vx, o.vy, o.vz, MISURE.mk13, beccheggio(p.t)); imSiluro.setMatrixAt(ns++, m);
      } else if (o.t === TIPO.BOMBETTA) {
        if (nbt >= MAX.bombetta) continue;
        stendi(o.x, o.y, o.z, o.vx, o.vy, o.vz, MISURE.bombetta); imBombetta.setMatrixAt(nbt++, m);
      } else if (o.t === TIPO.RAZZO) {
        if (nr >= MAX.razzo) continue;
        const p = partenza(o), f = dolce(p.t), qx = o.x + p.ox * f, qy = o.y + p.oy * f, qz = o.z + p.oz * f;
        p.t += dt;
        stendi(qx, qy, qz, o.vx, o.vy, o.vz, MISURE.razzo);
        imRazzo.setMatrixAt(nr, m); imPinne.setMatrixAt(nr, m);
        // il punto luminoso: dietro la coda, sempre più grande di quanto sia largo il corpo; nei primi 0,4 s è la vampata dell'accensione
        const d = Math.hypot(qx - camera.position.x, qy - camera.position.y, qz - camera.position.z);
        const v = Math.hypot(o.vx, o.vy, o.vz) || 1, vamp = 1 + 3 * Math.max(0, 1 - p.t / 0.4);
        const r = Math.max(0.45, d * perPixel * 3.5) * vamp;
        m.makeScale(r, r, r);
        m.setPosition(qx - o.vx / v * MISURE.razzo.lungo * 0.55, qy - o.vy / v * MISURE.razzo.lungo * 0.55, qz - o.vz / v * MISURE.razzo.lungo * 0.55);
        if (p.nuovo && dt > 0) { p.nuovo = false; effetti.rogo(qx - o.vx / v * 2, qy, qz - o.vz / v * 2, 0.3); effetti.colpo(qx, qy, qz, 'aereo'); }
        imLume.setMatrixAt(nr, m);
        nr++;
      }
    }
    // (42) i siluri della flotta (partita.siluri: {x, z, vx, vz}): corpo a 0,3 m dal pelo dell'acqua e la sua scia
    const SI = s && s.siluri;
    if (SI) for (let i = 0; i < SI.length && ns < MAX.siluro; i++) {
      const q = SI[i];
      stendi(q.x, 0.35, q.z, q.vx, 0, q.vz, MISURE.siluro); imSiluro.setMatrixAt(ns++, m);
      if (dt > 0) effetti.nastro(q, q.x - q.vx * 0.2, 0.2, q.z - q.vz * 0.2, 'siluro');
    }
    // (regole 135) i siluri del giocatore già in acqua (partita.mk13): stesso corpo e stessa scia
    const MK = s && s.mk13;
    if (MK) for (let i = 0; i < MK.length && ns < MAX.siluro; i++) {
      const q = MK[i];
      stendi(q.x, 0.35, q.z, q.vx, 0, q.vz, MISURE.mk13); imSiluro.setMatrixAt(ns++, m);
      if (dt > 0) effetti.nastro(q, q.x - q.vx * 0.2, 0.2, q.z - q.vz * 0.2, 'siluro');
    }
    imSiluro.count = ns; if (ns) imSiluro.instanceMatrix.needsUpdate = true;
    imBomba.count = nb; imGrappolo.count = ng; imBombetta.count = nbt; imRazzo.count = nr; imPinne.count = nr; imLume.count = nr;
    for (const im of [imBomba, imGrappolo, imBombetta, imRazzo, imPinne, imLume, imSiluro]) im.visible = im.count > 0;   // niente chiamata a vuoto
    if (nb) imBomba.instanceMatrix.needsUpdate = true;
    if (ng) imGrappolo.instanceMatrix.needsUpdate = true;
    if (nbt) imBombetta.instanceMatrix.needsUpdate = true;
    if (nr) { imRazzo.instanceMatrix.needsUpdate = true; imPinne.instanceMatrix.needsUpdate = true; imLume.instanceMatrix.needsUpdate = true; }

    // (16/12) la scia di fumo dei razzi: un nastro chiaro continuo che resta nell'aria (grafica/nastri.js), non più sbuffi
    if (nr && dt > 0) for (let i = 0; i < L2.length; i++) {
      const o = L2[i];
      if (o.t !== TIPO.RAZZO) continue;
      const v = Math.hypot(o.vx, o.vy, o.vz) || 1, e = MISURE.razzo.lungo;
      const p = partenze.get(o), f = p ? dolce(p.t) : 0;
      effetti.nastro(o, o.x + (p ? p.ox * f : 0) - o.vx / v * e, o.y + (p ? p.oy * f : 0) - o.vy / v * e, o.z + (p ? p.oz * f : 0) - o.vz / v * e, 'razzo');
    }
  }

  // i lampi della simulazione che qui servono (main.js → scena.lampi):
  //  'grappolo': il grappolo si apre in aria — un piccolo scoppio con scintille.
  //  una bomba che scoppia: la sim manda gli stessi lampi di un aereo che cade ('esplosione' g 1,3, 'impatto') o la sola
  //  colonna d'acqua; una bomba deve farsi vedere più grossa di un colpo di mitragliatrice, quindi se a pochi metri dal
  //  lampo c'era una bomba in volo (ultime) si aggiunge lo scoppio grande da terra
  function lampi(lista) {
    for (let i = 0; i < lista.length; i++) {
      const l = lista[i];
      if (l.tipo === 'grappolo') {
        effetti.esplodi(l.x, l.y, l.z, 0.5, false);
        effetti.colpo(l.x, l.y, l.z, 'aereo');
      } else if ((l.tipo === 'esplosione' || (l.tipo === 'impatto' && !l.mare)) && bombaVicina(l.x, l.y, l.z)) {
        effetti.esplodi(l.x, l.y + 1, l.z, 2.1, true);
      } else if (l.tipo === 'bombaNave' && bombaVicina(l.x, l.y, l.z, 400)) {
        effetti.esplodi(l.x, l.y, l.z, 2.2, true);
      }
    }
  }
  function bombaVicina(x, y, z, quota = 60) {
    for (let i = 0; i < nUltime; i++) {
      if (Math.abs(ultime[i * 3] - x) < 45 && Math.abs(ultime[i * 3 + 2] - z) < 45 && Math.abs(ultime[i * 3 + 1] - y) < quota) return true;
    }
    return false;
  }

  function svuota() {
    imBomba.count = imGrappolo.count = imBombetta.count = imRazzo.count = imPinne.count = imLume.count = imSiluro.count = 0; nUltime = 0;
    for (const im of [imBomba, imGrappolo, imBombetta, imRazzo, imPinne, imLume, imSiluro]) im.visible = false;
  }
  return { aggiorna, lampi, svuota, montaCarico, anteprimaCarico };
}

// Aurora Squadron: Pacific 1942 — il ponte di volo della portaerei: i cavi d'arresto, la palla dell'avvicinamento e il segnalatore
// (LSO, Landing Signal Officer) (16/12, regole 36). Solo grafica: la nave la disegna nemici3d.js col modello di Davide; la
// simulazione (sim/volo.js, passoCavi e passoLso) decide cavi, tocco e richiami. Qui si leggono lo stato e la camera e basta.
//   · quattro cavi neri di traverso sul ponte angolato, ai metri di PORTAEREI.cavi dal bordo di poppa;
//   · la palla (lo specchio d'avvicinamento): una fila di luci verdi fisse a metà (la linea giusta) e una palla ambra che sale se si è
//     alti e scende, rossa, se si è bassi; due colonne rosse lampeggiano nel «wave off». Le luci sono sprite additivi che da lontano
//     restano grandi almeno una decina di pixel (sono pochi metri a 1 km: senza non si vedrebbero);
//   · il segnalatore: un uomo con la giacca gialla sulla piattaforma di sinistra, con due palette: braccia dritte se si è sulla linea,
//     un po' giù se si è alti, un po' su se si è bassi, sopra la testa e agitate nel «wave off».
// Niente luci vere, niente ombre, un solo gruppo: una ventina di mesh in tutto.
import { posaNave } from './posa-nave.js';
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { uomoGeometria, bracciaUomo, materialeUomini } from './uomo.js';
import { PORTAEREI, naveLocale } from '../sim/mondo.js';
import { PISTA, erroreLso, lungoPista } from '../sim/pista.js';

const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);

// un disco morbido per le luci (una volta sola)
function disco() {
  const c = document.createElement('canvas'); c.width = c.height = 64;
  const g = c.getContext('2d'), r = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(0.35, 'rgba(255,255,255,0.85)'); r.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = r; g.fillRect(0, 0, 64, 64);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

// (16/12) l'unico materiale dei due segnalatori: di notte prende una luce propria (emissive, vedi aggiorna), così le figure si leggono
const matLum = materialeUomini();
export function creaLso(scena, terreno) {
  const pista = terreno.piste.find(p => p.ponte);
  if (!pista) return { aggiorna() {} };
  const g = new THREE.Group(); g.name = 'ponteDiVolo';
  const Q = PORTAEREI.quota;
  // (regole 38) la nave si muove: tutto si costruisce nelle coordinate della nave (X a dritta, Z verso poppa) e il gruppo
  // intero segue la nave a ogni fotogramma (vedi `aggiorna`)
  const [aX, aZ] = PORTAEREI.pista.a, [bX, bZ] = PORTAEREI.pista.b;
  const px = bX - aX, pz = bZ - aZ, L = Math.hypot(px, pz), ux = px / L, uz = pz / L;
  g.matrixAutoUpdate = false;
  const seguiNave = () => { posaNave(g.matrix); g.matrixWorldNeedsUpdate = true; };
  seguiNave();

  // ---- i cavi d'arresto ----
  const cavo = new THREE.MeshBasicMaterial({ color: 0x1b1b1b, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 });
  // (16/12, fluidità) i quattro cavi sono una mesh sola: una chiamata di disegno invece di quattro
  const geoCavi = pista.cavi.map(c => new THREE.BoxGeometry(pista.largo + 3, 0.05, 0.22)
    .rotateY(Math.atan2(ux, uz)).translate(aX + ux * c, Q + 0.12, aZ + uz * c));
  g.add(new THREE.Mesh(mergeGeometries(geoCavi), cavo));
  geoCavi.forEach(x => x.dispose());

  // ---- la palla e il segnalatore, sul bordo sinistro in fondo, a poppa del punto di tocco ----
  // coordinate della nave (X a dritta, Z verso poppa): a sinistra della pista e un po' a poppa del cavo 3
  const lungoZ = aZ - pista.cavi[2] * Math.abs(uz);   // Z del cavo 3
  const lente = new THREE.Group(); lente.position.set(-Math.min(24.5, PORTAEREI.scafo.semi - 2), Q, lungoZ);   // (17/12) sul bordo sinistro: col ponte stretto di 32 m sta a −14
  // guarda indietro, lungo l'asse della pista verso poppa (−u)
  lente.rotation.y = Math.atan2(-ux, -uz);
  g.add(lente);
  const scuro = new THREE.MeshLambertMaterial({ color: 0x2c2f31 });
  // la piattaforma, la cassa delle luci e le gambe del segnalatore (ferme, scure) sono una mesh sola
  const fermi = mergeGeometries([new THREE.BoxGeometry(5, 0.8, 4).translate(0, -0.2, 0), new THREE.BoxGeometry(3.6, 5.2, 0.5).translate(0, 3.5, 0)]);
  lente.add(new THREE.Mesh(fermi, scuro));
  const tex = disco();
  const sprite = (colore, x, y, z, dim) => {
    const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, color: colore, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true }));
    s.position.set(x, y, z); s.userData.dim = dim; lente.add(s); return s;
  };
  // (16/12, fluidità) la linea giusta: sette luci verdi fisse = un solo Points (una chiamata invece di sette). Il lato in metri come
  // quello degli sprite: three non conta il campo visivo nella grandezza dei punti, la correzione sta in aggiorna()
  const DIM_VERDI = 0.5;
  const geoVerdi = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute([-1.5, -1, -0.5, 0, 0.5, 1, 1.5].flatMap(x => [x, 3.5, 0.4]), 3));
  const verdi = new THREE.Points(geoVerdi, new THREE.PointsMaterial({ color: 0x38ff6a, size: DIM_VERDI, sizeAttenuation: true, map: tex, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true }));
  verdi.frustumCulled = false; lente.add(verdi);
  const palla = sprite(0xffb020, 0, 3.5, 0.45, 0.95);                                              // la palla
  const rosse = [1.6, 1.2, 0.8, 0.4].flatMap(y => [-1.65, 1.65].map(x => sprite(0xff2a1a, x, 3.5 + y * 1.1 + (y > 0 ? 0.5 : 0), 0.4, 0.55)));
  for (const r of rosse) r.visible = false;
  // il segnalatore: torso, testa e due braccia con la paletta, in giacca gialla; sta accanto alla piattaforma
  const paletta = new THREE.MeshLambertMaterial({ color: 0xe8541c });
  const uomo = new THREE.Group(); uomo.position.set(-4.2, 0.2, 0); lente.add(uomo);
  // (16/12) un uomo vero (grafica/uomo.js) in giacca gialla e elmo giallo, senza le braccia: quelle sono due perni alla spalla che
  // girano con rotation.z (0 = orizzontali), ognuna con la sua paletta in mano
  uomo.add(new THREE.Mesh(uomoGeometria({ maglia: [0.95, 0.78, 0.09], pantaloni: [0.17, 0.18, 0.2], elmo: [0.95, 0.78, 0.09], braccia: [false, false] }), matLum));
  // il faro della piattaforma: un grande alone caldo dietro la figura (di notte)
  const alonePiatt = new THREE.Sprite(new THREE.SpriteMaterial({ map: disco(), color: 0xffd9a0, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true })); alonePiatt.position.set(-4.2, 1.5, -0.6); alonePiatt.scale.set(5.5, 5.5, 1); alonePiatt.visible = false; lente.add(alonePiatt);
  const aloniPalette = [];
  const braccia = [-1, 1].map(lato => {
    const perno = new THREE.Group(); perno.position.set(lato * 0.26, 1.385, 0);
    perno.add(new THREE.Mesh(bracciaUomo([0.95, 0.78, 0.09], lato), matLum));
    const p = new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.34, 0.04), paletta); p.position.set(lato * 0.78, 0, -0.06); perno.add(p);
    // (16/12) di notte le palette sono luminose (il segnalatore le tiene accese: arancio acceso e un alone), spente di giorno
    const al = new THREE.Sprite(new THREE.SpriteMaterial({ map: disco(), color: 0xff8a30, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true })); al.position.set(lato * 0.78, 0, -0.1); al.scale.set(1.4, 1.4, 1); al.visible = false; perno.add(al); aloniPalette.push(al);
    uomo.add(perno); return perno;
  });
  // ---- (16/12) le luci del ponte per gli appontaggi di notte: la linea di mezzo verde, i bordi della pista, i cavi in giallo,
  // i fanali rossi di poppa, il contorno dello scafo azzurro e le luci rosse e bianche dell'isola. Due Points: uno in metri (da vicino
  // sono grandi come lampade) e uno in pixel (da lontano restano puntini di 6 px: un ponte di 250 m si vede da 5 km). Accesi col buio
  const pt = [], co = [], Y = Q + 0.35, perpX = -uz, perpZ = ux;
  const luce = (X, Z, y, c) => { pt.push(X, y, Z); co.push(((c >> 16) & 255) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255); };
  for (let d = 4; d < L; d += 9) {
    luce(aX + ux * d, aZ + uz * d, Y, 0x44ff88);
    luce(aX + ux * d + perpX * 10.5, aZ + uz * d + perpZ * 10.5, Y, 0xdfeaff);
    luce(aX + ux * d - perpX * 10.5, aZ + uz * d - perpZ * 10.5, Y, 0xdfeaff);
  }
  for (const c of pista.cavi) for (const l of [-10.5, 10.5]) luce(aX + ux * c + perpX * l, aZ + uz * c + perpZ * l, Y, 0xffcc33);
  // (52) fanali di poppa e luci dell'isola secondo la nave (l'isola americana sta a dritta, la giapponese a sinistra)
  const S = PORTAEREI.scafo, I = PORTAEREI.isola, iX = (I.x0 + I.x1) / 2, alta = I.alta + 16;
  const [fS, fD] = S.semi < 20 ? [-S.semi + 2, S.semi - 2] : [-14, 17];
  luce(fS, S.poppa, Y + 0.3, 0xff2a1a); luce(fD, S.poppa, Y + 0.3, 0xff2a1a);
  for (const [z, a, b] of PORTAEREI.profilo) { luce(a, z, Y - 0.2, 0x7fa8ff); luce(b, z, Y - 0.2, 0x7fa8ff); }
  luce(iX, (I.z0 + I.z1) / 2, Q + alta, 0xff2a1a); luce(iX, I.z0 + 3, Q + I.alta, 0xffffff); luce(iX, I.z1 - 4, Q + I.alta, 0xffffff);
  const geoLuci = new THREE.BufferGeometry();
  geoLuci.setAttribute('position', new THREE.Float32BufferAttribute(pt, 3));
  geoLuci.setAttribute('color', new THREE.Float32BufferAttribute(co, 3));
  const mapLuci = disco();
  const matLuci = (size, att) => new THREE.PointsMaterial({ size, sizeAttenuation: att, map: mapLuci, vertexColors: true, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true });
  const luciVicine = new THREE.Points(geoLuci, matLuci(1.1, true)), luciLontane = new THREE.Points(geoLuci, matLuci(6, false));
  for (const l of [luciVicine, luciLontane]) { l.visible = false; l.frustumCulled = false; l.renderOrder = 2; g.add(l); }
  // (regole 65) la barricata: una rete tesa di traverso al ponte tra due montanti, a PISTA.barricata metri da poppa. Si alza solo
  // quando l'aereo ha un guasto (gancio o carrello), si abbassa quando non serve
  const barricata = new THREE.Group(); barricata.visible = false; g.add(barricata);
  {
    const d = PISTA.barricata, cx = aX + ux * d, cz = aZ + uz * d, m = pista.largo / 2 + 1.5, alt = 4.6, pts = [];
    const P = (k, y) => [cx + perpX * k, Q + y, cz + perpZ * k];
    pts.push(...P(-m, 0), ...P(-m, alt), ...P(m, 0), ...P(m, alt), ...P(-m, alt), ...P(m, alt));
    for (let k = -m; k <= m + 0.01; k += 1.2) pts.push(...P(k, 0.3), ...P(k, alt));
    for (let y = 0.8; y < alt; y += 0.9) pts.push(...P(-m, y), ...P(m, y));
    const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.Float32BufferAttribute(pts, 3));
    barricata.add(new THREE.LineSegments(geo, new THREE.LineBasicMaterial({ color: 0xf2e6c8 })));
    // la rete vera e propria (un velo chiaro) e i due montanti: si vede anche da lontano
    const rete = new THREE.Mesh(new THREE.PlaneGeometry(2 * m, alt), new THREE.MeshBasicMaterial({ color: 0xf2e6c8, transparent: true, opacity: 0.32, side: THREE.DoubleSide, depthWrite: false }));
    rete.position.set(0, 0, 0); rete.geometry.translate(0, alt / 2, 0); rete.rotation.y = Math.atan2(ux, uz) + Math.PI / 2; rete.position.set(cx, Q, cz);
    barricata.add(rete);
    for (const k of [-m, m]) { const mo = new THREE.Mesh(new THREE.BoxGeometry(0.5, alt + 0.6, 0.5), new THREE.MeshBasicMaterial({ color: 0xd9a21b })); mo.position.set(cx + perpX * k, Q + alt / 2, cz + perpZ * k); barricata.add(mo); }
  }
  // (regole 56) la manica a vento sull'isola: un palo e quattro tronchi di cono arancio e bianchi. Punta dove va il vento (nelle
  // coordinate della nave) e si abbassa col vento debole: orizzontale da 12 m/s, floscia a vento zero
  const manica = new THREE.Group(); manica.position.set(31, Q + 36, 4); g.add(manica);
  const palo = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.06, 4, 5), new THREE.MeshLambertMaterial({ color: 0x555555 }));
  palo.position.y = -2; manica.add(palo);
  const sacca = new THREE.Group(); manica.add(sacca);
  for (let k = 0; k < 4; k++) {
    const r0 = 0.55 - k * 0.1, r1 = r0 - 0.1;
    const tr = new THREE.Mesh(new THREE.CylinderGeometry(r1, r0, 1.1, 8, 1, true), new THREE.MeshLambertMaterial({ color: k % 2 ? 0xf4f4f0 : 0xe8541c, side: THREE.DoubleSide }));
    tr.rotation.z = Math.PI / 2; tr.position.x = 0.6 + k * 1.1; sacca.add(tr);
  }
  const posaManica = vento => {
    const c = Math.cos(PORTAEREI.psi), s = Math.sin(PORTAEREI.psi), vx = vento ? vento.vx : 0, vz = vento ? vento.vz : 0;
    const lx = vx * c - vz * s, lz = vx * s + vz * c, f = vento ? vento.forza : 0;
    if (f > 0.2) manica.rotation.y = Math.atan2(-lz, lx);
    sacca.rotation.z = -(1 - Math.min(1, f / 12)) * Math.PI / 2;
  };
  posaManica(null);
  scena.add(g);

  // (16/12) la navetta e la guida della catapulta, solo nei filmati d'operazione (filmati.js): fuori dal gruppo `g`, che nei
  // filmati si nasconde. La guida va da (X −10, 5 m davanti al centro) a (X −18, 124 m), come la corsa del decollo
  // il segnalatore del lancio (catapult officer): giacca gialla, un braccio. posa(0..1): 0 = braccio alto (pronto), 1 = accovacciato
  // e braccio puntato verso prua (via!). Guarda verso -Z del suo gruppo; chi lo usa lo gira lungo la corsa
  function creaSegnalatoreLancio() {
    const gr = new THREE.Group(), corpo = new THREE.Group(); gr.add(corpo); gr.visible = false;
    corpo.add(new THREE.Mesh(uomoGeometria({ maglia: [0.95, 0.78, 0.09], pantaloni: [0.17, 0.18, 0.2], elmo: [0.95, 0.78, 0.09], occhialoni: true, braccia: [true, false] }), matLum));
    const perno = new THREE.Group(); perno.position.set(0.26, 1.385, 0); corpo.add(perno);
    perno.add(new THREE.Mesh(bracciaUomo([0.95, 0.78, 0.09]), matLum));
    // (16/12) di notte: la bacchetta luminosa in mano (un tubo giallo acceso e il suo alone), spenta di giorno
    const bacchetta = new THREE.Mesh(new THREE.CylinderGeometry(0.025, 0.025, 0.5, 6), new THREE.MeshBasicMaterial({ color: 0xffe060 })); bacchetta.position.set(0, -0.78, 0); perno.add(bacchetta);
    const alone = new THREE.Sprite(new THREE.SpriteMaterial({ map: disco(), color: 0xffd040, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true })); alone.position.set(0, -0.95, 0); alone.scale.set(1.1, 1.1, 1); perno.add(alone);
    bacchetta.visible = alone.visible = false;
    return { gruppo: gr, lume(f) { bacchetta.visible = alone.visible = f > 0; alone.material.opacity = f; }, posa(k) {
      perno.rotation.x = Math.PI - k * Math.PI / 2;   // alto → avanti
      corpo.rotation.x = -0.7 * k; corpo.position.y = -0.25 * k;
    } };
  }
  const gn = new THREE.Group(); gn.matrixAutoUpdate = false; gn.visible = false;
  const guida = new THREE.Mesh(new THREE.BoxGeometry(0.7, 0.03, 119.5).rotateY(Math.atan2(-8, -119)).translate(-14, Q + 0.03, -64.5), new THREE.MeshLambertMaterial({ color: 0x1d1f20 }));
  const navetta = new THREE.Mesh(new THREE.BoxGeometry(1.3, 0.4, 2.4), new THREE.MeshLambertMaterial({ color: 0xe8541c }));
  const sigN = creaSegnalatoreLancio(); gn.add(guida, navetta, sigN.gruppo); scena.add(gn);

  // (16/12) la catapulta nel gioco vero: la guida lungo la pista dal punto dove l'aereo è partito, e la navetta sotto il suo
  // carrello finché la catapulta spinge (s.cata). Solo grafica: la simulazione non la conosce
  const gc = new THREE.Group(); gc.matrixAutoUpdate = false; gc.visible = false;
  const guidaC = new THREE.Mesh(new THREE.BoxGeometry(0.7, 0.03, 100), new THREE.MeshLambertMaterial({ color: 0x1d1f20 }));
  const navettaC = new THREE.Mesh(new THREE.BoxGeometry(1.3, 0.4, 2.4), new THREE.MeshLambertMaterial({ color: 0xe8541c }));
  const sigC = creaSegnalatoreLancio(); gc.add(guidaC, navettaC, sigC.gruppo); scena.add(gc);
  let cataX = 0, cataZ = 0, cataOn = false;

  const v = new THREE.Vector3();
  let lampo = 0, nascosto = false;   // (16/12) nascosto: i filmati d'operazione riprendono il ponte da vicino senza la palla e il segnalatore
  // a ogni fotogramma: la camera (per la grandezza delle luci) e il giocatore (palla e braccia)
  return {
    gruppo: g,
    // navetta(avanti, destra): la navetta a quel punto del ponte (metri dal centro verso prua, a destra); senza argomenti spegne tutto
    navetta(avanti, destra, k = 1) {
      gn.visible = avanti != null;
      if (!gn.visible) return;
      // il segnalatore sta a destra, davanti al muso: k 0 = braccio alto, 1 = via
      sigN.gruppo.visible = true; sigN.posa(k);
      sigN.gruppo.position.set(destra + 8, Q, -avanti - 8); sigN.gruppo.rotation.y = Math.atan2(8 / 119, 1);
      gn.matrix.makeRotationY(PORTAEREI.psi).setPosition(PORTAEREI.x, 0, PORTAEREI.z); gn.matrixWorldNeedsUpdate = true;
      navetta.position.set(destra, Q + 0.17, -avanti);
    },
    // catapulta(s): la navetta in coordinate nave [X, Z, dx, dz] mentre la catapulta spinge, altrimenti null
    catapulta(s) {
      if (PORTAEREI.senzaCata) { cataOn = false; gc.visible = false; return null; }   // ponte giapponese: corsa libera, niente catapulta
      const pronto = !!(s && !s.cata && s.rulla && s.terreno.piste[s.pistaTerra] && s.terreno.piste[s.pistaTerra].ponte && s.vel < 4 && !nascosto);
      const on = !!(s && s.cata && !nascosto);
      if (!on && !pronto) { cataOn = false; gc.visible = false; return null; }
      if (pronto) {   // fermo sul ponte: il segnalatore col braccio alto, accanto al muso, pronto a dare il via
        const [X, Z] = naveLocale(s.pos[0], s.pos[2]), P = PORTAEREI.pista, ang = Math.atan2(P.b[0] - P.a[0], P.b[1] - P.a[1]);
        cataOn = false; gc.visible = true; guidaC.visible = navettaC.visible = false; sigC.gruppo.visible = true;
        gc.matrix.makeRotationY(PORTAEREI.psi).setPosition(PORTAEREI.x, 0, PORTAEREI.z); gc.matrixWorldNeedsUpdate = true;
        const dx = Math.sin(ang), dz = Math.cos(ang);
        const conto = (s.cataConto || 0) / 127;   // il conto alla rovescia: con il turbo dato il braccio scende piano e si china
        sigC.posa(conto * conto * 0.55); sigC.gruppo.position.set(X + dx * 6 - dz * 8, Q, Z + dz * 6 + dx * 8); sigC.gruppo.rotation.y = Math.atan2(-dx, -dz);
        return null;
      }
      guidaC.visible = navettaC.visible = true;
      const [X, Z] = naveLocale(s.pos[0], s.pos[2]), P = PORTAEREI.pista, ang = Math.atan2(P.b[0] - P.a[0], P.b[1] - P.a[1]);
      if (!cataOn) { cataOn = true; cataX = X; cataZ = Z; }
      gc.visible = true;
      gc.matrix.makeRotationY(PORTAEREI.psi).setPosition(PORTAEREI.x, 0, PORTAEREI.z); gc.matrixWorldNeedsUpdate = true;
      const dx = Math.sin(ang), dz = Math.cos(ang);
      guidaC.rotation.y = ang; guidaC.position.set(cataX + dx * 50, Q + 0.03, cataZ + dz * 50);
      navettaC.rotation.y = ang; navettaC.position.set(X, Q + 0.17, Z);
      sigC.posa(1); sigC.gruppo.visible = true;
      sigC.gruppo.position.set(cataX + dx * 6 - dz * 8, Q, cataZ + dz * 6 + dx * 8); sigC.gruppo.rotation.y = Math.atan2(-dx, -dz);
      return [X, Z, dx, dz];
    },
    nascondi(si) { nascosto = !!si; if (si) g.visible = false; },
    aggiorna(s, camera, tempo, buio = 0) {
      // le luci di notte: spente di giorno, piene da buio 0,8
      const forza = Math.min(1, Math.max(0, (buio - 0.45) / 0.35));
      luciVicine.visible = luciLontane.visible = forza > 0;
      luciVicine.material.opacity = forza; luciLontane.material.opacity = forza * 0.85;
      matLum.emissive.setRGB(0.55 * forza, 0.42 * forza, 0.22 * forza);   // la luce sulle figure dei segnalatori
      alonePiatt.visible = forza > 0; alonePiatt.material.opacity = 0.55 * forza;
      paletta.color.setHex(forza > 0 ? 0xffb060 : 0xe8541c); paletta.emissive.setHex(forza > 0 ? 0xff7a20 : 0x000000); paletta.emissiveIntensity = forza;
      for (const al of aloniPalette) { al.visible = forza > 0; al.material.opacity = forza; const dd = Math.max(1.4, camera.position.distanceTo(v) * 0.02); al.scale.set(dd, dd, 1); }
      sigC.lume(forza); sigN.lume(forza);
      seguiNave();
      posaManica(s && s.vento);
      barricata.visible = !!(s && s.guasto);
      // le luci grandi almeno ~12 px da lontano: dim = max(dim in metri, distanza × 0.015)
      lente.getWorldPosition(v);
      const dist = camera.position.distanceTo(v), min = clamp(dist * 0.014, 0, 14);
      const e = s && s.carrello ? erroreLso(pista, s.pos[0], s.pos[1], s.pos[2]) : null;
      // (16/12, fluidità) a più di 5 km, se nessuno si avvicina alla nave, il ponte di volo non si disegna (cavi di 5 cm, luci
      // di pochi pixel: non si vedrebbero); il segnalatore, alto due metri, sotto il pixel oltre 1,5 km
      g.visible = !nascosto && (!!e || dist < 5000);
      if (!g.visible) return;
      uomo.visible = dist < 1500;
      g.updateMatrixWorld(true);
      const alto = e ? e[1] : 0, riprova = !!e && e[0] < 260 && (alto < -9 || Math.abs(e[2]) > 14);
      // la palla: sopra la linea se alto, sotto (e rossa) se basso; ferma al centro e spenta se nessuno si avvicina
      const sale = clamp(alto / 9, -1, 1) * 1.7;
      palla.position.y = 3.5 + (e ? sale : 0);
      palla.material.color.setHex(e && alto < -4 ? 0xff3a1a : 0xffb020);
      palla.material.opacity = e ? 1 : 0.35;
      { const d = Math.max(palla.userData.dim, min * 1.25); palla.scale.set(d, d, 1); }
      verdi.material.size = Math.max(DIM_VERDI, min) / Math.tan(camera.fov * Math.PI / 360);   // come uno sprite: lato in metri
      lampo = riprova ? Math.floor(tempo * 4) % 2 : 0;
      for (const r of rosse) { r.visible = riprova && lampo === 1; const d = Math.max(r.userData.dim, min); r.scale.set(d, d, 1); }
      // il segnalatore: braccia dritte sulla linea, giù se alto, su se basso, in alto e agitate nel wave off
      let ang = 0;   // 0 = orizzontali; + = su
      if (e) ang = riprova ? 2.5 + 0.35 * Math.sin(tempo * 9) : clamp(-alto / 20, -0.6, 0.6);
      braccia[0].rotation.z = -ang; braccia[1].rotation.z = ang;
      uomo.rotation.y = 0;
    },
  };
}

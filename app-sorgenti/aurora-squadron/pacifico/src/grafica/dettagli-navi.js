// Aurora Squadron: Pacific 1942 — i dettagli delle navi (17/12, Davide: «dettagliare i modelli delle navi»).
//
// I modelli di Meshy hanno scafo e grosse torri, ma ponti spogli: niente mitragliere sulle gallerie, alberi senza gabbia
// né pennoni, nessuna scialuppa, nessun idrovolante. Qui si aggiungono al caricamento (una volta), nella STESSA geometria
// del modello (stessa texture, zero chiamate di disegno in più): scatole e cilindri messi sul ponte vero. Dove mettere
// ogni pezzo si legge dal modello stesso (una mappa delle altezze del ponte a 1 m): un pezzo sta solo dove il ponte è piano
// e libero, mai dentro una sovrastruttura. Niente caso: la stessa nave dà sempre gli stessi pezzi.
//
// Epoca (controllo in strumenti/controlla-dettagli-navi.mjs, nella build): solo pezzi del 1942. Americane: Bofors 40 mm
// quadrupli, Oerlikon 20 mm, radar CXAM (portaerei, incrociatori) o SC (altri), idrovolanti OS2U sulle catapulte.
// Giapponesi: mitragliere Type 96 da 25 mm triple e doppie, nessun radar, idrovolante Type 0 sugli incrociatori.
// Vietati: radome, missili, CIWS, eliporti, antenne a schiera. Le scialuppe stanno sulle navi con equipaggio, non sui caccia.
//
// Livelli: 1 = nave vicina (tutto), 0 = copia da lontano `lod` (solo ciò che si vede a distanza: gabbie, pennoni, radar,
// telemetri, idrovolante). Tetto dei triangoli aggiunti: TETTO (il controllo ferma la build se si supera).
import * as THREE from 'three';

export const TETTO = { vicino: 3600, lontano: 520, quota: 0.65 };   // triangoli aggiunti, e tetto sul totale del modello
export const PEZZI_1942 = {
  us: ['aa40', 'aa20', 'scialuppa', 'gabbia', 'pennone', 'radar-cxam', 'radar-sc', 'telemetro', 'proiettore', 'idrovolante', 'catapulta',
    'ventilatore', 'argano', 'parapetto', 'cariche', 'asta', 'antenna', 'galleria'],
  jp: ['aa25', 'aa25d', 'scialuppa', 'gabbia', 'pennone', 'telemetro', 'proiettore', 'idrovolante', 'catapulta', 'ventilatore', 'argano',
    'parapetto', 'cariche', 'asta', 'antenna', 'galleria'],
};
// pezzi di epoca sbagliata: se mai uno compare, la build si ferma con questo nome
export const PEZZI_VIETATI = ['radome', 'missile', 'ciws', 'eliporto', 'schiera', 'vls'];

// classi: nav = marina; maxQ = quota massima (m sull'acqua) dove stanno le armi; aa = [tipo, quanti, da, a (frazione della
// lunghezza dalla prua)]; scialuppe = quante coppie; radar = tipo; idro = idrovolanti; parapetto: corrimano; cariche = rastrelliere
export const CLASSI = {
  'portaerei-usa': { nav: 'us', maxQ: 18.4, fuori: 18.8, aa: ['aa40', 10, 0.1, 0.9], aa2: ['aa20', 12, 0.08, 0.95], scialuppe: 0, radar: 'radar-cxam', isola: true },
  'portaerei-giap': { nav: 'jp', maxQ: 18.4, fuori: 18.8, aa: ['aa25', 10, 0.1, 0.9], aa2: ['aa25d', 10, 0.08, 0.95], scialuppe: 0, radar: null, isola: true },
  'incrociatore-giap': { nav: 'jp', maxQ: 13, aa: ['aa25', 5, 0.15, 0.85], aa2: ['aa25d', 4, 0.12, 0.88], scialuppe: 1, radar: null, idro: 1, parapetto: true },
  'incrociatore-usa': { nav: 'us', maxQ: 12, aa: ['aa40', 6, 0.12, 0.9], aa2: ['aa20', 10, 0.08, 0.95], scialuppe: 1, radar: 'radar-cxam', idro: 2, parapetto: true },
  'corazzata-usa': { nav: 'us', maxQ: 22, aa: ['aa40', 10, 0.1, 0.92], aa2: ['aa20', 14, 0.06, 0.95], scialuppe: 1, radar: 'radar-cxam', idro: 2, parapetto: true },
  'caccia-usa': { nav: 'us', maxQ: 11, aa: ['aa40', 2, 0.3, 0.8], aa2: ['aa20', 8, 0.12, 0.9], scialuppe: 0, radar: 'radar-sc', cariche: true, parapetto: true },
  'caccia-giap': { nav: 'jp', maxQ: 11, aa: ['aa25d', 4, 0.3, 0.85], aa2: ['aa25', 2, 0.35, 0.6], scialuppe: 0, radar: null, cariche: true, parapetto: true },
  'trasporto-giap': { nav: 'jp', maxQ: 11, aa: ['aa25d', 4, 0.15, 0.9], aa2: ['aa25', 2, 0.3, 0.7], scialuppe: 1, radar: null, parapetto: true },
};

// ---- la scatola degli attrezzi: pezzi in una lista di triangoli ----
const CUBO = new THREE.BoxGeometry(1, 1, 1).toNonIndexed();
const cilindri = new Map();
const cilindro = seg => {
  if (!cilindri.has(seg)) cilindri.set(seg, new THREE.CylinderGeometry(1, 1, 1, seg).toNonIndexed());
  return cilindri.get(seg);
};
const _M = new THREE.Matrix4(), _L = new THREE.Matrix4(), _S = new THREE.Matrix4(), _R = new THREE.Matrix4(), _N = new THREE.Matrix3();
const _v = new THREE.Vector3();

class Kit {
  constructor(livello, nav) {
    this.pos = []; this.nor = []; this.col = []; this.tipi = new Map(); this.livello = livello; this.nav = nav;
    this.base = new THREE.Matrix4(); this.pila = [];
  }
  // un gruppo di pezzi in un sistema locale: origine (x,y,z), girato di yaw attorno alla verticale
  gruppo(x, y, z, yaw, f) {
    this.pila.push(this.base.clone());
    this.base.multiply(_M.makeTranslation(x, y, z)).multiply(_R.makeRotationY(yaw));
    f();
    this.base.copy(this.pila.pop());
  }
  aggiungi(g, loc, tono, tipo) {
    const m = this.base.clone().multiply(loc);
    _N.getNormalMatrix(m);
    const P = g.attributes.position, N = g.attributes.normal;
    for (let i = 0; i < P.count; i++) {
      _v.fromBufferAttribute(P, i).applyMatrix4(m); this.pos.push(_v.x, _v.y, _v.z);
      _v.fromBufferAttribute(N, i).applyMatrix3(_N).normalize(); this.nor.push(_v.x, _v.y, _v.z);
      this.col.push(tono, tono, tono);
    }
    this.tipi.set(tipo, (this.tipi.get(tipo) || 0) + P.count / 3);
  }
  // scatola w×h×d con il centro in (x,y,z); rx/rz: inclinazioni
  scatola(tipo, x, y, z, w, h, d, tono = 1, rx = 0, rz = 0) {
    _L.makeTranslation(x, y, z).multiply(_R.makeRotationX(rx)).multiply(_S.makeRotationZ(rz)).multiply(_M.makeScale(w, h, d));
    this.aggiungi(CUBO, _L, tono, tipo);
  }
  // cilindro verticale (rx = π/2: disteso lungo z, rz = π/2: lungo x)
  cil(tipo, x, y, z, r, h, seg = 6, tono = 1, rx = 0, rz = 0) {
    _L.makeTranslation(x, y, z).multiply(_R.makeRotationX(rx)).multiply(_S.makeRotationZ(rz)).multiply(_M.makeScale(r, h, r));
    this.aggiungi(cilindro(seg), _L, tono, tipo);
  }
  triangoli() { return this.pos.length / 9; }
}

// ---- la mappa delle altezze del ponte (1 m): per ogni cella la quota più alta di una superficie rivolta in su ----
const CELLA = 1;
function mappaAltezze(g) {
  const P = g.attributes.position.array, I = g.index ? g.index.array : null, n = (I ? I.length : P.length / 3) / 3;
  const b = g.boundingBox, x0 = b.min.x, z0 = b.min.z, nx = Math.ceil((b.max.x - x0) / CELLA) + 1, nz = Math.ceil((b.max.z - z0) / CELLA) + 1;
  const H = new Float32Array(nx * nz).fill(-1);
  const at = k => (I ? I[k] : k) * 3;
  for (let t = 0; t < n; t++) {
    const a = at(t * 3), c = at(t * 3 + 1), d = at(t * 3 + 2);
    const ax = P[a], ay = P[a + 1], az = P[a + 2], bx = P[c], by = P[c + 1], bz = P[c + 2], cx = P[d], cy = P[d + 1], cz = P[d + 2];
    const ny = (bz - az) * (cx - ax) - (bx - ax) * (cz - az);   // y della normale (segno: rivolto in su se > 0 con questo verso)
    const area = Math.abs(ny);
    if (area < 1e-6) continue;
    const i0 = Math.max(0, Math.floor((Math.min(az, bz, cz) - z0) / CELLA)), i1 = Math.min(nz - 1, Math.floor((Math.max(az, bz, cz) - z0) / CELLA));
    const j0 = Math.max(0, Math.floor((Math.min(ax, bx, cx) - x0) / CELLA)), j1 = Math.min(nx - 1, Math.floor((Math.max(ax, bx, cx) - x0) / CELLA));
    for (let i = i0; i <= i1; i++) for (let j = j0; j <= j1; j++) {
      const px = x0 + (j + 0.5) * CELLA, pz = z0 + (i + 0.5) * CELLA;
      // coordinate baricentriche nel piano xz
      const w0 = ((bz - cz) * (px - cx) + (cx - bx) * (pz - cz)) / (((bz - cz) * (ax - cx) + (cx - bx) * (az - cz)) || 1e-9);
      const w1 = ((cz - az) * (px - cx) + (ax - cx) * (pz - cz)) / (((bz - cz) * (ax - cx) + (cx - bx) * (az - cz)) || 1e-9);
      const w2 = 1 - w0 - w1;
      if (w0 < -0.02 || w1 < -0.02 || w2 < -0.02) continue;
      const y = w0 * ay + w1 * by + w2 * cy;
      if (y > H[i * nx + j]) H[i * nx + j] = y;
    }
  }
  const alt = (x, z) => {
    const j = Math.floor((x - x0) / CELLA), i = Math.floor((z - z0) / CELLA);
    return j < 0 || i < 0 || j >= nx || i >= nz ? -1 : H[i * nx + j];
  };
  // semilarghezza dello scafo a quella z (la cella occupata più lontana dall'asse, a ±1 m)
  const semi = z => {
    let m = 0;
    const i = Math.floor((z - z0) / CELLA);
    for (let k = Math.max(0, i - 1); k <= Math.min(nz - 1, i + 1); k++) for (let j = 0; j < nx; j++) if (H[k * nx + j] > 1) m = Math.max(m, Math.abs(x0 + (j + 0.5) * CELLA));
    return m;
  };
  // un punto è libero se il ponte lì è piano (±0.35 m) in un raggio r e non c'è niente sopra; ritorna la quota o null
  const libero = (x, z, r, maxQ, tol = 0.35) => {
    const y = alt(x, z);
    if (y < 1.5 || y > maxQ) return null;
    for (let dz = -r; dz <= r; dz += 0.5) for (let dx = -r; dx <= r; dx += 0.5) {
      const h = alt(x + dx, z + dz);
      if (h < y - tol || h > y + tol) return null;
    }
    return y;
  };
  return { alt, semi, libero, b, H, nx, nz };
}

// ---- i pezzi ----
const SC = 0.55, CH = 0.35, VE = 0.8;   // toni: scuro metallo, canne, chiaro

function aa40(k, x, y, z, yaw) {   // Bofors 40 mm quadruplo americano: vasca, scudo, quattro canne
  k.gruppo(x, y, z, yaw, () => {
    k.cil('aa40', 0, 0.45, 0, 1.25, 0.9, 7, 0.8);
    k.scatola('aa40', 0, 1.15, 0.1, 1.5, 1.0, 1.5, 0.95);
    k.scatola('aa40', -0.38, 1.55, -1.5, 0.22, 0.22, 2.3, CH, -0.3); k.scatola('aa40', 0.38, 1.55, -1.5, 0.22, 0.22, 2.3, CH, -0.3);
  });
}
function aa20(k, x, y, z, yaw) {   // Oerlikon 20 mm: vasca bassa, scudo, canna
  k.gruppo(x, y, z, yaw, () => {
    k.cil('aa20', 0, 0.35, 0, 0.85, 0.7, 6, 0.8);
    k.scatola('aa20', 0, 1.0, 0.15, 0.9, 0.7, 0.35, 0.95);
    k.scatola('aa20', 0, 1.0, -0.8, 0.12, 0.12, 1.3, CH, -0.25);
  });
}
function aa25(k, x, y, z, yaw) {   // Type 96 da 25 mm triplo: basamento, scudo basso, tre canne
  k.gruppo(x, y, z, yaw, () => {
    k.cil('aa25', 0, 0.4, 0, 1.0, 0.8, 6, 0.85);
    k.scatola('aa25', 0, 1.0, 0.1, 1.3, 0.8, 1.2, 0.95);
    k.scatola('aa25', 0, 1.2, -1.1, 0.7, 0.18, 1.8, CH, -0.28);
  });
}
function aa25d(k, x, y, z, yaw) {   // Type 96 doppio
  k.gruppo(x, y, z, yaw, () => {
    k.cil('aa25d', 0, 0.3, 0, 0.8, 0.6, 6, 0.85);
    k.scatola('aa25d', 0, 0.85, 0.05, 1.0, 0.65, 0.9, 0.95);
    k.scatola('aa25d', 0, 1.0, -0.9, 0.5, 0.16, 1.5, CH, -0.28);
  });
}
function scialuppa(k, x, y, z, yaw, lunga = 7.5) {   // scialuppa su due supporti: scafo, bordo, cabina
  k.gruppo(x, y, z, yaw, () => {
    k.scatola('scialuppa', 0, 0.4, 0, 2.2, 0.8, lunga * 0.7, 0.9);
    k.scatola('scialuppa', 0, 0.55, -lunga * 0.38, 1.2, 0.6, lunga * 0.2, 0.9);
    k.scatola('scialuppa', 0, 0.55, lunga * 0.38, 1.7, 0.6, lunga * 0.2, 0.9);
    k.scatola('scialuppa', 0, 1.0, 0.4, 1.5, 0.5, lunga * 0.3, 1.0);
    k.scatola('scialuppa', 0, 0.05, 0, 0.3, 0.1, lunga + 1, SC);   // supporto
  });
}
function idrovolante(k, nav, x, y, z, yaw) {   // OS2U Kingfisher / Type 0 «Pete»: fusoliera, ala, coda, galleggiante centrale
  k.gruppo(x, y, z, yaw, () => {
    k.scatola('idrovolante', 0, 1.3, 0, 0.85, 0.85, 8.2, 0.9);
    k.scatola('idrovolante', 0, 1.6, -0.5, 11.6, 0.14, 1.7, 0.95);
    k.scatola('idrovolante', 0, 1.6, 3.6, 4.2, 0.12, 1.0, 0.95);
    k.scatola('idrovolante', 0, 2.2, 3.7, 0.12, 1.5, 1.1, 0.95);
    k.scatola('idrovolante', 0, 0.55, -0.4, 0.7, 0.45, 6.6, 0.75);
    k.scatola('idrovolante', 0, 0.9, -0.4, 0.14, 0.7, 0.14, SC);
  });
}
function catapulta(k, x, y, z, yaw, lunga = 14) {   // catapulta: due rotaie su una base
  k.gruppo(x, y, z, yaw, () => {
    k.scatola('catapulta', 0, 0.35, 0, 1.4, 0.35, lunga, SC);
    k.scatola('catapulta', 0, 0.7, 0, 0.18, 0.3, lunga, CH);
  });
}
function ventilatore(k, x, y, z) {
  k.cil('ventilatore', x, y + 0.7, z, 0.35, 1.4, 6, VE);
  k.scatola('ventilatore', x, y + 1.5, z, 0.8, 0.4, 0.8, SC, 0.5);
}
function argano(k, x, y, z) {
  k.cil('argano', x, y + 0.4, z, 0.7, 0.8, 8, SC);
  k.cil('argano', x, y + 0.95, z, 0.45, 0.3, 8, 0.7);
}
function cariche(k, x, y, z) {   // rastrelliera di bombe di profondità: tre barili distesi
  for (let i = -1; i <= 1; i++) k.cil('cariche', x + i * 0.75, y + 0.45, z, 0.32, 1.3, 6, SC, 0, Math.PI / 2);
  k.scatola('cariche', x, y + 0.08, z, 2.6, 0.15, 1.4, SC);
}
function telemetro(k, x, y, z) {   // telemetro a tubo (lungo x) su un piedistallo
  k.cil('telemetro', x, y + 0.45, z, 0.45, 0.9, 6, SC);
  k.cil('telemetro', x, y + 1.15, z, 0.32, 5.0, 6, 0.7, 0, Math.PI / 2);
}
function proiettore(k, x, y, z) {
  k.cil('proiettore', x, y + 0.6, z, 0.3, 1.2, 6, SC);
  k.cil('proiettore', x, y + 1.5, z, 0.75, 0.9, 8, 0.75, Math.PI / 2, 0);
}
function gabbia(k, x, y, z, r = 1.15) {   // gabbia di vedetta: cilindro, bordo, tetto
  k.cil('gabbia', x, y, z, r, 1.0, 8, 0.8);
  k.cil('gabbia', x, y + 0.55, z, r + 0.15, 0.12, 8, SC);
}
function pennone(k, x, y, z, larghezza = 6) {   // pennone di traverso
  k.scatola('pennone', x, y, z, larghezza, 0.2, 0.2, CH);
}
function radar(k, tipo, x, y, z) {   // CXAM (letto di molle, 1941) o SC (più piccolo, 1941): una griglia piatta su un piccolo sostegno
  const f = tipo === 'radar-cxam' ? 1 : 0.62;
  k.scatola(tipo, x, y + 0.5, z, 0.3, 1.0, 0.3, SC);
  k.scatola(tipo, x, y + 1.9 * f + 0.4, z, 5.2 * f, 3.6 * f, 0.25, 0.9);
  k.scatola(tipo, x, y + 1.9 * f + 0.4, z - 0.2, 4.8 * f, 3.2 * f, 0.1, 0.4);
}

// una mitragliera di quel tipo
const ARMI = { aa40, aa20, aa25, aa25d };

// ---- l'albero: i punti alti e stretti del modello (alberi e antenne) ----
function trovaAlberi(M, ymax) {
  const { b } = M;
  const cima = [];
  for (let z = b.min.z; z <= b.max.z; z += 2) for (let x = b.min.x; x <= b.max.x; x += 2) {
    const y = M.alt(x, z);
    if (y > ymax * 0.45) cima.push([x, z, y]);
  }
  cima.sort((p, q) => q[2] - p[2]);
  const scelti = [];
  for (const c of cima) {
    if (scelti.length >= 3) break;
    if (scelti.some(s => Math.hypot(s[0] - c[0], s[1] - c[1]) < 22)) continue;
    // stretto: poche celle alte attorno alla cima (un albero), non un blocco (una sovrastruttura)
    let quante = 0;
    for (let dz = -3; dz <= 3; dz++) for (let dx = -3; dx <= 3; dx++) if (M.alt(c[0] + dx, c[1] + dz) > c[2] - 4) quante++;
    scelti.push([c[0], c[1], c[2], quante <= 24]);
  }
  return scelti;
}

function costruisci(M, cl, livello, ymax, L, K) {
  const { b } = M;
  const nav = cl.nav, rad = cl.radar;
  const z0 = b.min.z, z1 = b.max.z, lung = z1 - z0;
  // ---- alberi, gabbie, pennoni, radar, telemetri (si vedono anche da lontano) ----
  for (const [x, z, y, stretto] of trovaAlberi(M, ymax)) {
    if (stretto) {
      gabbia(K, x, y - 4.5, z);
      pennone(K, x, y - 2.4, z, 5.5);
      pennone(K, x, y - 7.5, z, 7.5);
      if (rad && y > ymax * 0.7) radar(K, rad, x, y - 0.2, z);
      K.scatola('antenna', x, y + 2.2, z, 0.1, 4.4, 0.1, CH);
    } else {
      telemetro(K, x, y, z);
      if (livello) proiettore(K, x + 1.8, y, z + 1.4);
    }
  }
  // l'isola della portaerei: alcuni pezzi sulla plancia
  // ---- idrovolanti e catapulte: sulle navi con `idro`, a poppa dove il ponte è piano ----
  if (cl.idro) {
    let messi = 0;
    for (let f = 0.92; f >= 0.3 && messi < cl.idro; f -= 0.012) {
      const z = z0 + lung * f;
      for (const x of [0, -3.2, 3.2, -5.5, 5.5]) {
        const y = M.libero(x, z, 2.2, cl.maxQ, 1.2);
        if (y == null || K.occupati.some(o => Math.hypot(o[0] - x, o[1] - z) < 9)) continue;
        K.occupati.push([x, z]);
        idrovolante(K, nav, x, y, z, 0);
        if (livello) catapulta(K, x, y, z, 0, 14);
        messi++; break;
      }
    }
  }
  if (!livello) return;
  // ---- mitragliere: lungo i bordi, dove il ponte è libero ----
  for (const [tipo, quante, da, a] of [cl.aa, cl.aa2]) {
    const fa = ARMI[tipo];
    let messe = 0;
    for (let giro = 0; giro < 2 && messe < quante * 2; giro++) {
      for (let q = 0; q < quante; q++) {
        const f = da + (a - da) * (quante > 1 ? q / (quante - 1) : 0.5);
        for (const lato of [-1, 1]) {
          const z = z0 + lung * f + (giro ? 1.7 : 0);
          const s = M.semi(z);
          let posto = null, galleria = false;
          if (cl.fuori) {   // portaerei: gallerie a sbalzo sotto il bordo del ponte di volo (come sulla Enterprise), solo dove fuori è vuoto
            let mezzo = 0;
            for (let x = 0; x <= s + 1; x += 0.5) if (M.alt(lato * x, z) > cl.fuori) mezzo = x;
            const x = lato * (mezzo + 1.7), yq = cl.fuori - 2.2;
            let vuoto = mezzo > 5;
            for (let dz = -3; dz <= 3 && vuoto; dz += 1.5) for (let dx = -0.7; dx <= 1.2; dx += 0.6) if (M.alt(x + lato * dx, z + dz) > 0) vuoto = false;
            if (vuoto) { posto = [x, yq]; galleria = true; }
          } else {
            for (const k of [0.84, 0.74, 0.62, 0.9]) {
              const x = lato * s * k, y = M.libero(x, z, 1.4, cl.maxQ);
              if (y != null) { posto = [x, y]; break; }
            }
          }
          if (!posto) continue;
          if (K.occupati.some(o => Math.hypot(o[0] - posto[0], o[1] - z) < 3.4)) continue;
          K.occupati.push([posto[0], z]);
          if (galleria) K.scatola('galleria', posto[0], posto[1] - 0.15, z, 2.3, 0.3, 5.2, SC);
          fa(K, posto[0], posto[1], z, lato > 0 ? -Math.PI / 2 * 0 + 0.35 : -0.35);
          messe++;
        }
      }
    }
  }
  // ---- scialuppe: su due bracci a centro nave, un lato per coppia ----
  for (let i = 0; i < cl.scialuppe; i++) {
    for (const lato of [-1, 1]) {
      let fatto = false;
      for (let f = 0.52 + i * 0.1; f < 0.8 && !fatto; f += 0.02) {
        const z = z0 + lung * f, s = M.semi(z);
        for (const k of [0.7, 0.6, 0.8]) {
          const x = lato * s * k, y = M.libero(x, z, 1.6, cl.maxQ);
          if (y == null || K.occupati.some(o => Math.hypot(o[0] - x, o[1] - z) < 5.5)) continue;
          K.occupati.push([x, z]); scialuppa(K, x, y, z, 0); fatto = true; break;
        }
      }
    }
  }
  // ---- prua e poppa: argano, asta della bandiera, ventilatori, cariche ----
  for (const f of [0.1, 0.14]) {
    const z = z0 + lung * f, y = M.libero(0, z, 1.0, cl.maxQ + 4);
    if (y != null) { argano(K, 0, y, z); break; }
  }
  { const z = z0 + 2.2, y = M.alt(0, z); if (y > 1.5 && y < cl.maxQ + 4) K.scatola('asta', 0, y + 1.1, z, 0.12, 2.2, 0.12, CH); }
  { const z = z1 - 2.5, y = M.alt(0, z); if (y > 1.5 && y < cl.maxQ + 6) K.scatola('asta', 0, y + 2.4, z, 0.15, 4.8, 0.15, CH); }
  let ventil = 0;
  for (let f = 0.3; f < 0.8 && ventil < 6; f += 0.035) {
    const z = z0 + lung * f, s = M.semi(z);
    for (const lato of [-1, 1]) {
      const x = lato * s * 0.45, y = M.libero(x, z, 1.0, cl.maxQ);
      if (y != null && !K.occupati.some(o => Math.hypot(o[0] - x, o[1] - z) < 3)) { K.occupati.push([x, z]); ventilatore(K, x, y, z); ventil++; }
    }
  }
  if (cl.cariche) {
    for (let f = 0.9; f > 0.78; f -= 0.02) {
      let ok = 0;
      for (const lato of [-1, 1]) {
        const z = z0 + lung * f, x = lato * M.semi(z) * 0.5, y = M.libero(x, z, 1.4, cl.maxQ);
        if (y != null && !K.occupati.some(o => Math.hypot(o[0] - x, o[1] - z) < 3)) { K.occupati.push([x, z]); cariche(K, x, y, z); ok++; }
      }
      if (ok) break;
    }
  }
  // ---- corrimano: due fili lungo il bordo dove il ponte è piano (sulle navi senza ponte di volo) ----
  if (cl.parapetto) {
    for (let z = z0 + 6; z < z1 - 6; z += 8) {
      const s = M.semi(z + 4);
      for (const lato of [-1, 1]) {
        const x = lato * (s - 0.35), y = M.libero(x, z + 4, 0.5, cl.maxQ);
        if (y == null || M.libero(x, z + 1, 0.4, cl.maxQ) == null || M.libero(x, z + 7, 0.4, cl.maxQ) == null) continue;
        K.scatola('parapetto', x, y + 0.95, z + 4, 0.1, 0.1, 7.6, SC);
        K.scatola('parapetto', x, y + 0.5, z + 4, 0.1, 0.1, 7.6, SC);
      }
    }
  }
}

// aggiunge i pezzi a una geometria della nave (già al suo posto: prua −z, acqua a y = 0); `classe`: chiave di CLASSI.
// Ritorna una geometria nuova con gli stessi attributi (userData compreso); `userData.dettagli` dice cosa è stato aggiunto.
export function conDettagli(g, classe, livello = 1, tinta = null) {
  const cl = CLASSI[classe];
  if (!cl) return g;
  g.computeBoundingBox();
  const M = mappaAltezze(g), ymax = g.boundingBox.max.y;
  const K = new Kit(livello, cl.nav); K.occupati = [];
  costruisci(M, cl, livello, ymax, g.boundingBox.max.z - g.boundingBox.min.z, K);
  const n = K.pos.length / 3;
  if (!n) { g.userData.dettagli = { triangoli: 0, tipi: {}, nav: cl.nav, classe }; return g; }
  const vecchi = g.attributes.position.count;
  const nuova = new THREE.BufferGeometry();
  const colore = g.attributes.color;
  for (const [nome, a] of Object.entries(g.attributes)) {
    const k = a.itemSize, arr = new Float32Array((vecchi + n) * k);
    arr.set(a.array.length === vecchi * k && a.array instanceof Float32Array ? a.array : Float32Array.from({ length: vecchi * k }, (_, i) => a.getComponent((i / k) | 0, i % k)));
    for (let i = 0; i < n; i++) for (let j = 0; j < k; j++) {
      arr[(vecchi + i) * k + j] = nome === 'position' ? K.pos[i * 3 + j] : nome === 'normal' ? K.nor[i * 3 + j]
        : nome === 'color' ? K.col[i * 3 + j] * (tinta ? 1 : 1) : nome === 'uv' ? (tinta ? tinta[j] : a.getComponent(0, j)) : 0;
    }
    nuova.setAttribute(nome, new THREE.BufferAttribute(arr, k));
  }
  if (g.index) {
    const vi = g.index.array, ni = new Uint32Array(vi.length + n);
    ni.set(vi); for (let i = 0; i < n; i++) ni[vi.length + i] = vecchi + i;
    nuova.setIndex(new THREE.BufferAttribute(ni, 1));
  }
  nuova.userData = g.userData;
  nuova.userData.dettagli = { triangoli: n / 3, tipi: Object.fromEntries(K.tipi), nav: cl.nav, classe, base: (g.index ? g.index.count : vecchi) / 3 };
  nuova.computeBoundingBox(); nuova.computeBoundingSphere();
  return nuova;
}

// un punto della texture del modello dove il colore è un grigio di fianco/sovrastruttura (per i pezzi aggiunti): fra i vertici
// a media altezza, quello con la luminosità mediana. Senza immagine leggibile (strumenti in Node) si prende il vertice centrale.
export function tintaDiNave(g) {
  const uv = g.attributes.uv, P = g.attributes.position;
  if (!uv) return null;
  const ymax = g.boundingBox ? g.boundingBox.max.y : 20;
  const cand = [];
  for (let i = 0; i < P.count; i += 3) { const y = P.getY(i); if (y > ymax * 0.22 && y < ymax * 0.6 && Math.abs(P.getX(i)) < ymax) cand.push(i); }
  if (!cand.length) return [uv.getX(0), uv.getY(0)];
  const mappa = g.userData.mappa, img = mappa && mappa.image;
  let dati = null, W = 0, H = 0;
  try {
    if (img && img.width && typeof OffscreenCanvas !== 'undefined') {
      W = 128; H = 128; const c = new OffscreenCanvas(W, H), x = c.getContext('2d'); x.drawImage(img, 0, 0, W, H); dati = x.getImageData(0, 0, W, H).data;
    }
  } catch (e) { dati = null; }
  if (!dati) { const m = cand[cand.length >> 1]; return [uv.getX(m), uv.getY(m)]; }
  const lum = i => {
    const u = uv.getX(i), v = uv.getY(i);
    const px = Math.min(W - 1, Math.max(0, Math.floor((u - Math.floor(u)) * W))), py = Math.min(H - 1, Math.max(0, Math.floor((mappa.flipY === false ? v - Math.floor(v) : 1 - (v - Math.floor(v))) * H)));
    const o = (py * W + px) * 4; return (dati[o] * 0.3 + dati[o + 1] * 0.59 + dati[o + 2] * 0.11) / 255;
  };
  const ordine = cand.map(i => [lum(i), i]).filter(p => p[0] > 0.12 && p[0] < 0.8).sort((a, b) => a[0] - b[0]);
  const m = (ordine.length ? ordine[ordine.length >> 1] : [0, cand[cand.length >> 1]])[1];
  return [uv.getX(m), uv.getY(m)];
}

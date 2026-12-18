// Controllo dei dettagli delle navi (17/12, grafica/dettagli-navi.js), nella build. Node, senza browser, qualche secondo.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-dettagli-navi.mjs [--tabella]
// Per ogni nave di FLOTTA con `dett`: prepara il modello come il gioco (flotta.js prepara) e verifica
//   1. TRIANGOLI: i pezzi aggiunti stanno nel tetto (TETTO.vicino, TETTO.lontano per la copia `lod`) e sono al massimo TETTO.quota del modello
//   2. EPOCA: ogni tipo di pezzo è di quelli del 1942 per la marina della nave (PEZZI_1942), nessuno dei vietati (radome, missili, CIWS…);
//      radar solo americani, niente radar sulle giapponesi
//   3. POSTO: tutti i pezzi dentro l'ingombro della nave, sopra l'acqua, e i dettagli aggiunti non diventano «ponte» della portaerei
//   4. CARATTERE: ci sono mitragliere e alberi con gabbia (se un cambio di forma del modello li facesse sparire, la build si ferma)
//   5. DETERMINISMO: due preparazioni danno gli stessi numeri
import path from 'node:path'; import fs from 'node:fs';
import { createRequire } from 'node:module';
import { PAC } from './comune.mjs';
const THREE = await import('three');
globalThis.document = { createElement: () => ({ width: 0, height: 0, getContext: () => null, style: {} }) };
const { NodeIO } = await import('@gltf-transform/core');
const { ALL_EXTENSIONS } = await import('@gltf-transform/extensions');
const { FLOTTA, prepara } = await import(path.join(PAC, 'src/grafica/flotta.js'));
const { TETTO, PEZZI_1942, PEZZI_VIETATI, CLASSI } = await import(path.join(PAC, 'src/grafica/dettagli-navi.js'));
let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);

// un file → il finto gltf che prepara() si aspetta (scena con le maglie, matrici del mondo, niente texture)
async function leggi(file) {
  const doc = await io.read(path.join(PAC, 'src/modelli', file + '.glb'));
  const radice = new THREE.Group();
  for (const nodo of doc.getRoot().listNodes()) {
    const m = nodo.getMesh(); if (!m) continue;
    for (const p of m.listPrimitives()) {
      const g = new THREE.BufferGeometry();
      for (const [nome, sem] of [['position', 'POSITION'], ['normal', 'NORMAL'], ['uv', 'TEXCOORD_0'], ['color', 'COLOR_0']]) {
        const a = p.getAttribute(sem); if (!a) continue;
        const k = a.getElementSize(), arr = new Float32Array(a.getCount() * k), v = new Array(k);
        for (let i = 0; i < a.getCount(); i++) { a.getElement(i, v); for (let j = 0; j < k; j++) arr[i * k + j] = v[j]; }
        g.setAttribute(nome, new THREE.BufferAttribute(arr, k));
      }
      if (p.getIndices()) g.setIndex(new THREE.BufferAttribute(Uint32Array.from(p.getIndices().getArray()), 1));
      const mesh = new THREE.Mesh(g, new THREE.MeshBasicMaterial());
      mesh.name = nodo.getName() === 'lod' || m.getName() === 'lod' ? 'lod' : nodo.getName();
      mesh.matrix.fromArray(nodo.getWorldMatrix()); mesh.matrix.decompose(mesh.position, mesh.quaternion, mesh.scale);
      radice.add(mesh);
    }
  }
  radice.updateMatrixWorld(true);
  return { scene: radice };
}

// ---- EPOCA DELLE NAVI (17/12, Davide: «niente navi moderne»): i nomi e la vernice ----
const NAVI_1942 = ['portaerei', 'portaereiGiap', 'trento', 'fletcher', 'fubuki', 'aki', 'corazzata', 'indianapolis'];
const nomiNavi = Object.entries(FLOTTA).filter(([, c]) => c.tipo === 'nave').map(([n]) => n);
ok('navi: solo classi del 1942 (nessun Chungmu, nessuna nave moderna)', nomiNavi.length === NAVI_1942.length && nomiNavi.every(n => NAVI_1942.includes(n)), nomiNavi.filter(n => !NAVI_1942.includes(n)).join(','));
{
  // (18/12) il Fletcher è un modello di Meshy completo: niente pezzi in codice sopra e niente ripittura
  const c = FLOTTA.fletcher;
  const origini = JSON.parse(fs.readFileSync(path.join(PAC, 'strumenti/origine-modelli.json'), 'utf8')).modelli;
  ok('Fletcher: modello di Meshy completo (nessun pezzo in codice, nessuna ripittura)', !!c && c.completo === true && !c.dett && !c.pittura, c ? JSON.stringify({ dett: c.dett, pittura: c.pittura }) : 'manca');
  ok('Fletcher: il modello è dichiarato di Meshy in origine-modelli.json', !!origini['nave-fletcher'] && origini['nave-fletcher'].origine === 'meshy', origini['nave-fletcher'] && origini['nave-fletcher'].origine);
}
{
  // (18/12) la portaerei americana è il modello di Meshy di Davide (task della portaerei del 1942), preparato con rifai-modello.mjs: niente pezzi in codice,
  // niente ponte ridisegnato (era lo scafo giapponese specchiato con ponte e isola nostri), isola a dritta (`specchia`)
  const c = FLOTTA.portaerei;
  const origini = JSON.parse(fs.readFileSync(path.join(PAC, 'strumenti/origine-modelli.json'), 'utf8')).modelli;
  ok('Portaerei americana: modello di Meshy completo (nessun pezzo in codice, nessuna ripittura, nessun ponte ridisegnato)', !!c && c.completo === true && !c.dett && !c.pittura && !c.ponte, c ? JSON.stringify({ dett: c.dett, pittura: c.pittura, ponte: c.ponte }) : 'manca');
  ok('Portaerei americana: ha il suo file (non lo scafo giapponese) ed è dichiarata di Meshy in origine-modelli.json', !!c && /nave-portaerei-usa/.test(c.f) && !!origini['nave-portaerei-usa'] && origini['nave-portaerei-usa'].origine === 'meshy', c && c.f);
  ok('Portaerei americana: isola a dritta (specchia) e ponte a 19,5 m sull\'acqua (scafo 25,25 m, pescaggio 5,75)', !!c && c.specchia === true && c.pescaggio === 5.75);
}
{
  // (18/12, regole 119) le misure della portaerei in sim/mondo.js (PORTAEREI: ponte, contorno, isola, corsia di appontaggio) sono quelle del modello di
  // Meshy, come lo prepara il gioco (prua −z, isola a dritta, acqua a y = 0). Se Davide rifà la portaerei, la build si ferma finché non si rimisura.
  const { PORTAEREI } = await import(path.join(PAC, 'src/sim/mondo.js'));
  const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
  const g = prepara(await leggi('nave-portaerei-usa'), FLOTTA.portaerei), P = g.attributes.position.array, n = P.length / 9;
  const Q = PORTAEREI.quota, I = PORTAEREI.isola, SC = PORTAEREI.scafo;
  const area = new Map(), ponte = [], isola = [];
  for (let t = 0; t < n; t++) {
    const a = t * 9, ux = P[a + 3] - P[a], uy = P[a + 4] - P[a + 1], uz = P[a + 5] - P[a + 2], vx = P[a + 6] - P[a], vy = P[a + 7] - P[a + 1], vz = P[a + 8] - P[a + 2];
    const nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx, l = Math.hypot(nx, ny, nz); if (!l) continue;
    const cy = (P[a + 1] + P[a + 4] + P[a + 7]) / 3;
    // il ponte: triangoli piani rivolti in su con tutti e tre i vertici al livello del ponte (i grandi triangoli della forma semplificata si valutano ai vertici)
    if (ny / l > 0.93) { const k = Math.round(cy * 4) / 4; area.set(k, (area.get(k) || 0) + l / 2); if ([1, 4, 7].every(i => Math.abs(P[a + i] - Q) < 0.7)) for (const o of [0, 3, 6]) ponte.push([P[a + o], P[a + o + 2]]); }
    if (cy > Q + 4) for (const o of [0, 3, 6]) isola.push([P[a + o], P[a + o + 2], P[a + o + 1]]);
  }
  const quotaPonte = [...area.entries()].filter(([k]) => k > 5).sort((p, q) => q[1] - p[1])[0][0];   // la quota con più superficie in piano
  ok(`portaerei: il ponte del modello sta a ${Q} m sull'acqua (PORTAEREI.quota)`, Math.abs(quotaPonte - Q) <= 0.6, `ponte a ${quotaPonte} m`);
  const zs = ponte.map(p => p[1]);
  ok('portaerei: il ponte ha abbastanza triangoli per essere misurato', ponte.length > 90, String(ponte.length / 3));
  ok(`portaerei: il ponte va da ${SC.prua} a ${SC.poppa} m (PORTAEREI.scafo, ±3 m)`, Math.abs(Math.min(...zs) - SC.prua) <= 3 && Math.abs(Math.max(...zs) - SC.poppa) <= 3, `Z ${Math.min(...zs).toFixed(1)}…${Math.max(...zs).toFixed(1)}`);
  // il contorno: la larghezza del ponte a ogni Z di PORTAEREI.profilo (fetta del ponte a quel Z), a sinistra e a dritta, a ±1,2 m
  const tri = []; for (let i = 0; i < ponte.length; i += 3) tri.push([ponte[i], ponte[i + 1], ponte[i + 2]]);
  const fetta = Z => { let lo = 99, hi = -99; for (const T of tri) for (let k = 0; k < 3; k++) { const [x0, z0] = T[k], [x1, z1] = T[(k + 1) % 3]; if ((z0 - Z) * (z1 - Z) > 0 || z0 === z1) continue; const x = x0 + (x1 - x0) * (Z - z0) / (z1 - z0); lo = Math.min(lo, x); hi = Math.max(hi, x); } return [lo, hi]; };
  const storti = PORTAEREI.profilo.filter(([Z]) => Z > SC.prua + 2 && Z < SC.poppa - 2).map(([Z, a, b]) => { const [lo, hi] = fetta(Z); return [Z, a, b, lo, hi]; }).filter(([, a, b, lo, hi]) => Math.abs(lo - a) > 1.2 || Math.abs(hi - b) > 1.2);
  ok('portaerei: il contorno del ponte è PORTAEREI.profilo (a ±1,2 m)', storti.length === 0, storti.map(r => `Z ${r[0]}: ${r[3].toFixed(1)}/${r[4].toFixed(1)} invece di ${r[1]}/${r[2]}`).join('; '));
  const ix = isola.map(p => p[0]), iz = isola.map(p => p[1]), iy = isola.map(p => p[2]);
  const mn = a => a.reduce((m, v) => Math.min(m, v), Infinity), mx = a => a.reduce((m, v) => Math.max(m, v), -Infinity);
  ok(`portaerei: l'isola è a dritta, X ${I.x0}..${I.x1}, Z ${I.z0}..${I.z1} alla base (PORTAEREI.isola, ±2 m)`, isola.length > 100 && Math.abs(mn(ix) - I.x0) <= 2 && Math.abs(mx(ix) - I.x1) <= 2 && Math.abs(mn(iz) - I.z0) <= 2 && Math.abs(mx(iz) - I.z1) <= 2,
    `X ${mn(ix).toFixed(1)}…${mx(ix).toFixed(1)}, Z ${mn(iz).toFixed(1)}…${mx(iz).toFixed(1)}`);
  ok(`portaerei: l'isola è alta ${I.alta} m sopra il ponte (±2 m)`, Math.abs(mx(iy) - Q - I.alta) <= 2, `${(mx(iy) - Q).toFixed(1)} m`);
  // la corsia di appontaggio: l'ala di dritta del più grande aereo del giocatore non tocca l'isola, quella di sinistra resta sul ponte
  // (18/12) escluso chi non ha il gancio (ASSETTO.senzaGancio: il B-25, 20,6 m d'ala: tra l'isola e il bordo ci sono 19,5 m): sul ponte non prende i cavi (prova-portaerei, 2b)
  const { ASSETTO: ASS } = await import(path.join(PAC, 'src/sim/pista.js'));
  const larghi = AEREI_GIOCO.filter(sc => !(ASS[sc.id] && ASS[sc.id].senzaGancio)).map(sc => [sc.id, sc.preparazione && sc.preparazione.misura]).filter(([, m]) => m).sort((a, b) => b[1] - a[1]);
  const [idLargo, spanLargo] = larghi[0], X0 = PORTAEREI.pista.a[0];
  ok(`portaerei: l'ala di dritta del più largo (${idLargo}, ${spanLargo} m) sulla corsia (X ${X0}) resta fuori dall'isola (X ${I.x0})`, X0 + spanLargo / 2 < I.x0 - 0.5, `ala a X ${(X0 + spanLargo / 2).toFixed(2)}`);
  ok(`portaerei: l'ala di sinistra resta sul ponte (X ${X0 - spanLargo / 2} contro −${SC.semi})`, X0 - spanLargo / 2 > -SC.semi, '');
  ok('portaerei: la corsia è la stessa dall\'inizio alla fine (pista.a[0] = pista.b[0])', PORTAEREI.pista.a[0] === PORTAEREI.pista.b[0]);

  // (18/12) l'ascensore animato di vita-ponte.js (ASC: pozzo nero col bordo giallo, aereo sulla piattaforma) sta DENTRO il primo dei quadrati bianchi che il
  // modello di Meshy ha dipinto sul ponte; la prima versione lo metteva 7 m più a prua (si vedeva il pozzo accanto al quadrato). Misurato sulla texture del
  // ponte (celle di 0,5 m, stessa preparazione del gioco: rotazione, specchio, scala, spostamento) e confrontato con ASC.
  {
    const { ASC } = await import(path.join(PAC, 'src/grafica/vita-ponte.js'));
    const sharp = (await import('sharp')).default;
    const doc = await io.read(path.join(PAC, 'src/modelli/nave-portaerei-usa.glb'));
    const img = await sharp(Buffer.from(doc.getRoot().listMaterials()[0].getBaseColorTexture().getImage())).raw().ensureAlpha().toBuffer({ resolveWithObject: true });
    const TW = img.info.width, TH = img.info.height, tx = img.data;
    const sc = await leggi('nave-portaerei-usa'), posa = prepara(sc, FLOTTA.portaerei).userData.posa;
    let main = null; sc.scene.traverse(o => { if (o.isMesh && o.name !== 'lod' && !main) main = o; });
    const gp = main.geometry, pos = gp.attributes.position, uvA = gp.attributes.uv, idx = gp.index ? gp.index.array : null;
    const vw = k => { const i = idx ? idx[k] : k, v = new THREE.Vector3().fromBufferAttribute(pos, i).applyMatrix4(main.matrixWorld).applyMatrix4(posa); if (FLOTTA.portaerei.specchia) v.x = 2 * posa.elements[12] - v.x; return [v.x, v.y, v.z, uvA.getX(i) * TW, uvA.getY(i) * TH]; };
    const cella = new Map();   // (X, Z) a celle di 0,5 m → [somma luminanza, n]
    for (let t = 0; t < (idx ? idx.length : pos.count) / 3; t++) {
      const A = [vw(t * 3), vw(t * 3 + 1), vw(t * 3 + 2)];
      if (!A.every(p => Math.abs(p[1] - Q) < 0.7)) continue;   // solo il piano del ponte
      const d = (A[1][3] - A[0][3]) * (A[2][4] - A[0][4]) - (A[2][3] - A[0][3]) * (A[1][4] - A[0][4]); if (Math.abs(d) < 1e-6) continue;
      const mn = i => Math.min(...A.map(p => p[i])), mx = i => Math.max(...A.map(p => p[i]));
      for (let y = Math.max(0, Math.floor(mn(4))); y <= Math.min(TH - 1, Math.ceil(mx(4))); y++) for (let x = Math.max(0, Math.floor(mn(3))); x <= Math.min(TW - 1, Math.ceil(mx(3))); x++) {
        const l1 = ((x + 0.5 - A[0][3]) * (A[2][4] - A[0][4]) - (A[2][3] - A[0][3]) * (y + 0.5 - A[0][4])) / d, l2 = ((A[1][3] - A[0][3]) * (y + 0.5 - A[0][4]) - (x + 0.5 - A[0][3]) * (A[1][4] - A[0][4])) / d, l0 = 1 - l1 - l2;
        if (l0 < 0 || l1 < 0 || l2 < 0) continue;
        const o = (y * TW + x) * 4, X = l0 * A[0][0] + l1 * A[1][0] + l2 * A[2][0], Z = l0 * A[0][2] + l1 * A[1][2] + l2 * A[2][2], k = Math.round(X / 0.5) * 4096 + Math.round(Z / 0.5);
        const e = cella.get(k) || [0, 0]; e[0] += (tx[o] + tx[o + 1] + tx[o + 2]) / 3; e[1]++; cella.set(k, e);
      }
    }
    const chiara = (xi, zi) => { const e = cella.get(xi * 4096 + zi); return !!e && e[0] / e[1] > 170; };
    // linee chiare orizzontali (in X 0..16) e verticali: le righe del bordo dei quadrati
    const orizz = []; for (let zi = -240; zi <= 240; zi++) { let n = 0; for (let xi = 0; xi <= 32; xi++) if (chiara(xi, zi)) n++; if (n >= 22) orizz.push(zi / 2); }
    const linee = []; for (const z of orizz) { const u = linee[linee.length - 1]; if (u && z - u[u.length - 1] <= 0.5) u.push(z); else linee.push([z]); }
    const mezzi = linee.map(u => u.reduce((a, b) => a + b, 0) / u.length);
    const quadrati = [];   // coppie di linee a 9,5–12,5 m una dall'altra
    for (let i = 0; i + 1 < mezzi.length; i++) if (mezzi[i + 1] - mezzi[i] >= 9.5 && mezzi[i + 1] - mezzi[i] <= 12.5) { quadrati.push([mezzi[i], mezzi[i + 1]]); i++; }
    ok('portaerei: il modello ha almeno due quadrati bianchi degli ascensori dipinti sul ponte (a X 0..16, 10–12 m lunghi)', quadrati.length >= 2, JSON.stringify(quadrati));
    if (quadrati.length) {
      const [zt, zb] = quadrati[0];   // il primo, a prua: quello dell'ascensore di vita-ponte.js
      const col = []; for (let xi = -4; xi <= 40; xi++) { let n = 0; for (let zi = Math.round(zt * 2) + 4; zi <= Math.round(zb * 2) - 4; zi++) if (chiara(xi, zi)) n++; if (n >= 12) col.push(xi / 2); }
      const sx = col.length ? (Math.min(...col) + Math.max(...col)) / 2 : NaN, mz = (zt + zb) / 2, lx = col.length ? Math.max(...col) - Math.min(...col) : 0;
      ok(`portaerei: l'ascensore di vita-ponte.js (X ${ASC.x}, Z ${ASC.z}) è al centro del primo quadrato dipinto (X ${sx.toFixed(2)}, Z ${mz.toFixed(2)}, ±1 m)`, Math.abs(ASC.x - sx) <= 1 && Math.abs(ASC.z - mz) <= 1, `quadrato X ${sx.toFixed(2)} Z ${mz.toFixed(2)}`);
      ok(`portaerei: il pozzo (${ASC.largo} × ${ASC.lungo} m) sta dentro le linee bianche del quadrato (${lx.toFixed(1)} × ${(zb - zt).toFixed(1)} m fra i centri delle linee)`, ASC.largo <= lx + 0.5 && ASC.lungo <= zb - zt + 0.5, '');
    }
  }
}
const righe = [];
for (const [nome, c] of Object.entries(FLOTTA)) {
  if (c.tipo !== 'nave') continue;
  if (c.completo) { ok(`${nome}: modello completo, senza classe di dettagli`, !c.dett, c.dett); continue; }   // (18/12) fatto da Meshy con i suoi pezzi
  ok(`${nome}: ha una classe di dettagli (c.dett)`, !!c.dett && !!CLASSI[c.dett], c.dett);
  if (!c.dett || !CLASSI[c.dett]) continue;
  const cl = CLASSI[c.dett];
  const g = prepara(await leggi(c.f.replace(/^.*\//, '').replace(/\.glb.*$/, '')), c);
  const d = g.userData.dettagli;
  ok(`${nome}: pezzi aggiunti`, !!d && d.triangoli > 0, d ? d.triangoli + ' triangoli' : '');
  if (!d) continue;
  const lodD = g.userData.lod && g.userData.lod.userData.dettagli;
  righe.push(`${nome.padEnd(13)} ${c.dett.padEnd(18)} base ${String(d.base).padStart(5)}  +${String(d.triangoli).padStart(5)} (${Math.round(d.triangoli / d.base * 100)}%)  lod +${lodD ? lodD.triangoli : '-'}  ${Object.entries(d.tipi).map(([k, v]) => k + ':' + Math.round(v)).join(' ')}`);
  ok(`${nome}: triangoli aggiunti ≤ ${TETTO.vicino}`, d.triangoli <= TETTO.vicino, d.triangoli + '');
  ok(`${nome}: aggiunti ≤ ${Math.round(TETTO.quota * 100)}% del modello`, d.triangoli <= d.base * TETTO.quota, Math.round(d.triangoli / d.base * 100) + '%');
  if (lodD) ok(`${nome}: copia da lontano, aggiunti ≤ ${TETTO.lontano}`, lodD.triangoli <= TETTO.lontano, lodD.triangoli + '');
  const permessi = PEZZI_1942[cl.nav], tipi = Object.keys(d.tipi);
  const fuori = tipi.filter(t => !permessi.includes(t)), vietati = tipi.filter(t => PEZZI_VIETATI.some(v => t.includes(v)));
  ok(`${nome}: solo pezzi del 1942 per la marina ${cl.nav === 'us' ? 'americana' : 'giapponese'}`, !fuori.length && !vietati.length, fuori.concat(vietati).join(','));
  const radar = tipi.filter(t => t.startsWith('radar'));
  ok(`${nome}: radar ${cl.nav === 'us' ? 'solo CXAM/SC' : 'nessuno (le giapponesi del 1942 non l\'avevano)'}`, cl.nav === 'us' ? radar.every(t => t === 'radar-cxam' || t === 'radar-sc') : radar.length === 0, radar.join(','));
  const aa = tipi.filter(t => t.startsWith('aa'));
  ok(`${nome}: ha mitragliere`, aa.length > 0 && aa.some(t => d.tipi[t] > 40), aa.map(t => t + ':' + Math.round(d.tipi[t])).join(' '));
  ok(`${nome}: ha gabbie e pennoni sugli alberi`, !!d.tipi.gabbia && !!d.tipi.pennone, '');
  if (cl.idro) ok(`${nome}: ha l'idrovolante`, !!d.tipi.idrovolante, '');
  // posto: i vertici aggiunti (in coda) dentro l'ingombro del modello base, sopra l'acqua
  const P = g.attributes.position.array, n0 = d.base * 3, nt = P.length / 3;
  let minY = 1e9, minX = 1e9, maxX = -1e9, minZ = 1e9, maxZ = -1e9, bminX = 1e9, bmaxX = -1e9, bminZ = 1e9, bmaxZ = -1e9;
  for (let i = 0; i < n0; i++) { bminX = Math.min(bminX, P[i * 3]); bmaxX = Math.max(bmaxX, P[i * 3]); bminZ = Math.min(bminZ, P[i * 3 + 2]); bmaxZ = Math.max(bmaxZ, P[i * 3 + 2]); }
  for (let i = n0; i < nt; i++) { minY = Math.min(minY, P[i * 3 + 1]); minX = Math.min(minX, P[i * 3]); maxX = Math.max(maxX, P[i * 3]); minZ = Math.min(minZ, P[i * 3 + 2]); maxZ = Math.max(maxZ, P[i * 3 + 2]); }
  ok(`${nome}: nessun pezzo sott'acqua`, minY > 0.5, 'quota minima ' + minY.toFixed(1) + ' m');
  ok(`${nome}: i pezzi dentro l'ingombro dello scafo (±3 m: le gallerie delle portaerei sporgono)`, minX >= bminX - 3 && maxX <= bmaxX + 3 && minZ >= bminZ - 1.5 && maxZ <= bmaxZ + 1.5, '');
  // determinismo
  const d2 = prepara(await leggi(c.f.replace(/^.*\//, '').replace(/\.glb.*$/, '')), c).userData.dettagli;
  ok(`${nome}: stessi pezzi a ogni caricamento`, JSON.stringify(d2.tipi) === JSON.stringify(d.tipi), '');
}
if (process.argv.includes('--tabella') || errori) console.log(righe.join('\n'));
console.log(errori ? `\n${errori} controlli falliti` : '\nDettagli delle navi: tutto a posto.');
process.exit(errori ? 1 : 0);

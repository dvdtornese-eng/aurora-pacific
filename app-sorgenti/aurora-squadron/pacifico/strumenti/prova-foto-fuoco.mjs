// Controllo della profondità di campo della modalità foto (18/12, nella build tramite prova-regressioni.mjs, blocco «modalità foto»).
// Senza browser: il calcolo vero (src/foto-fuoco.js) su immagini finte, e catturaProfondita() con una scheda finta che registra cosa le si chiede.
// Che cosa non deve più succedere:
//   • lo sfondo lontano resta nitido come l'aereo (non c'era profondità di campo);
//   • l'aereo sbava sullo sfondo: un alone del colore dell'aereo attorno ai suoi bordi (succede se la sfocatura non pesa i pixel a fuoco);
//   • i bordi dell'aereo si ammorbidiscono, o l'aereo intero (ali e coda comprese) esce dal campo a fuoco;
//   • la formula che legge la profondità si sposta da quella di three (un aggiornamento di three la cambierebbe in silenzio);
//   • catturaProfondita lascia la scena o la scheda cambiate (sfondo, nebbia, ombre, immagine di arrivo, oggetti nascosti).
// Col browser vero (la scheda vera, mouse e tocco): strumenti/prova-foto-browser.mjs misura che lo sfondo diventa più morbido e l'aereo no.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-foto-fuoco.mjs      (da solo; la build lo chiama da prova-regressioni.mjs)
import path from 'node:path';
import * as THREE from 'three';
const PAC = path.resolve(import.meta.dirname, '..');
const url = f => new URL('file://' + path.join(PAC, f)).href;

// il generatore di numeri a caso fisso: la prova dà sempre lo stesso risultato
const seme = n => () => { n = (n + 0x6D2B79F5) | 0; let t = Math.imul(n ^ (n >>> 15), 1 | n); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };

// come scrive la scheda una profondità 0..1 in quattro byte (packDepthToRGBA di three, riportata qui)
function impacchetta(v) {
  if (v <= 0) return [0, 0, 0, 0]; if (v >= 1) return [255, 255, 255, 255];
  const modf = x => { const i = Math.trunc(x); return [x - i, i]; };
  let [af, vuf] = modf(v * 16777216); let bf, gf;
  [bf, vuf] = modf(vuf / 256); [gf, vuf] = modf(vuf / 256);
  return [Math.round(vuf / 255 * 255), Math.round(gf * (256 / 255) * 255), Math.round(bf * (256 / 255) * 255), Math.round(af * 255)];
}
// la profondità 0..1 di un punto a distanza z lungo l'asse, con la proiezione vera di three
const profonditaDi = (cam, z) => { const p = new THREE.Vector3(0, 0, -z).applyMatrix4(cam.projectionMatrix); return (p.z + 1) / 2; };

export async function controlliFuoco(ok) {
  const X = await import(url('src/foto-fuoco.js'));

  // ---- 1. la profondità: dai byte alla distanza in metri ----
  {
    let peggio = 0;
    for (const v of [0.0001, 0.25, 0.5, 0.9, 0.99, 0.9990000001, 0.9999, 0.999999, 0.9999999]) { const b = impacchetta(v); peggio = Math.max(peggio, Math.abs(X.decodificaProfondita(...b) - v)); }
    ok('foto-fuoco: dai quattro byte di MeshDepthMaterial si torna alla profondità (errore sotto 1e-6)', peggio < 1e-6, `errore ${peggio}`);
    const cam = new THREE.PerspectiveCamera(60, 1.5, 0.5, 26000); cam.updateProjectionMatrix();
    let peggioD = 0;
    for (const z of [0.8, 8, 28, 120, 600, 5000, 25000]) { const d = X.distanzaDaProfondita(profonditaDi(cam, z), cam.near, cam.far); peggioD = Math.max(peggioD, Math.abs(d - z) / z); }
    ok('foto-fuoco: dalla profondità alla distanza in metri con la proiezione vera della camera (near 0,5 e far 26000: errore sotto 1e-6)', peggioD < 1e-6, `errore relativo ${peggioD}`);
    ok('foto-fuoco: profondità 0 = near, 1 = far (il cielo, sfondo bianco, è il più lontano)', Math.abs(X.distanzaDaProfondita(0, 0.5, 26000) - 0.5) < 1e-9 && Math.abs(X.distanzaDaProfondita(1, 0.5, 26000) - 26000) < 1e-6 && Math.abs(X.distanzaDaProfondita(1.002, 0.5, 26000) - 26000) < 1e-6);
    // la formula di lettura è quella di three: se three cambia come impacchetta la profondità questo controllo si rompe e la foto non resta sbagliata in silenzio
    const { ShaderChunk } = await import('three');
    const imp = ShaderChunk.packing || '';
    ok('foto-fuoco: la formula di lettura è quella di three (unpackRGBAToDepth = dot(v, UnpackFactors4), 255/256 e 1/256 alla terza)',
      /const vec4 UnpackFactors4 = vec4\( UnpackDownscale \/ PackFactors\.rgb, 1\.0 \/ PackFactors\.a \);/.test(imp) && /float unpackRGBAToDepth\( const in vec4 v \) \{\s*return dot\( v, UnpackFactors4 \);/.test(imp)
      && /const float UnpackDownscale = 255\. \/ 256\.;/.test(imp) && /const vec4 PackFactors = vec4\( 1\.0, 256\.0, 256\.0 \* 256\.0, 256\.0 \* 256\.0 \* 256\.0 \);/.test(imp));
  }

  // ---- 2. quanto sfocare ----
  {
    const c = (d, f = 28, z = 1) => X.cerchio(d, f, z);
    ok('foto-fuoco: l\'aereo intero resta a fuoco (±7 m dal fuoco, anche con la camera vicinissima) e a 28 m anche ±16 %', c(28) === 0 && c(21) === 0 && c(35) === 0 && c(8, 8) === 0 && c(14, 8) === 0 && c(12, 8) === 0);
    ok('foto-fuoco: il mare e il cielo lontani sono sfocati del tutto (600 m e 26000 m: oltre 0,95), il vicino poco (12 m oltre il campo: tra 0,1 e 0,6)', c(600) > 0.95 && c(26000) > 0.99 && c(47) > 0.1 && c(47) < 0.6, `${c(600).toFixed(3)} ${c(47).toFixed(3)}`);
    let crescente = true, prec = 0; for (let d = 35; d < 5000; d *= 1.1) { const v = c(d); if (v < prec - 1e-12) crescente = false; prec = v; }
    ok('foto-fuoco: la sfocatura cresce con la distanza dal fuoco, senza salti (davanti e dietro nello stesso modo)', crescente && Math.abs(c(28 + 40) - c(28 - 20 + 0)) < 1 && c(60, 100) > 0 && c(140, 100) > 0);
    ok('foto-fuoco: «forza» scala la sfocatura e non supera 1', Math.abs(c(300, 28, 0.5) - 0.5 * c(300)) < 1e-9 && c(300, 28, 2) <= 1);
  }

  // ---- 3. la sfocatura sull'immagine: lo sfondo si ammorbidisce, l'aereo no, nessun alone ----
  {
    const w = 250, h = 170, sw = 60, sh = 41;   // misure che non si dividono bene: la mappa è più piccola della foto
    const a = seme(7), rgba = new Uint8ClampedArray(w * h * 4);
    const RX0 = 90, RX1 = 160, RY0 = 55, RY1 = 115;   // l'«aereo»: rettangolo rosso a strisce
    const dentro = (x, y) => x >= RX0 && x < RX1 && y >= RY0 && y < RY1;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const k = (y * w + x) * 4, rum = (a() < 0.5 ? -1 : 1) * 40;   // lo sfondo: grigio con rumore forte (come il mare)
      if (dentro(x, y)) { const s = (x + y) % 6 < 3; rgba[k] = s ? 255 : 200; rgba[k + 1] = s ? 20 : 0; rgba[k + 2] = 10; }
      else { rgba[k] = 128 + rum; rgba[k + 1] = 128 + rum; rgba[k + 2] = 128 + rum; }
      rgba[k + 3] = 255;
    }
    const dist = new Float32Array(sw * sh);
    for (let j = 0; j < sh; j++) for (let i = 0; i < sw; i++) { const x = (i + 0.5) * w / sw, y = (j + 0.5) * h / sh; dist[j * sw + i] = dentro(x, y) ? 28 + (a() - 0.5) * 6 : 800; }
    const prima = Uint8ClampedArray.from(rgba);
    const t0 = performance.now();
    const r = X.sfoca(rgba, w, h, { sw, sh, dist }, { fuoco: 28 });
    const ms = performance.now() - t0;
    ok('foto-fuoco: la sfocatura riesce e dice quanto è a fuoco e quanto sfocato', r.stato === 'ok' && r.nitidi > 0.05 && r.sfocati > 0.5, JSON.stringify(r));
    // l'energia dello sfondo: differenza media tra pixel vicini, nell'anello lontano dall'aereo
    const energia = (img, x0, y0, x1, y1) => { let s = 0, n = 0; for (let y = y0; y < y1 - 1; y++) for (let x = x0; x < x1 - 1; x++) { const k = (y * w + x) * 4; s += Math.abs(img[k] - img[k + 4]) + Math.abs(img[k] - img[k + w * 4]); n += 2; } return s / n; };
    const eP = energia(prima, 0, 0, 60, 60), eD = energia(rgba, 0, 0, 60, 60);
    ok('foto-fuoco: lo sfondo lontano diventa molto più morbido (energia dei dettagli sotto un terzo)', eD < eP / 3, `prima ${eP.toFixed(1)} dopo ${eD.toFixed(1)}`);
    let diversi = 0, tot = 0; for (let y = RY0; y < RY1; y++) for (let x = RX0; x < RX1; x++) { tot++; const k = (y * w + x) * 4; if (rgba[k] !== prima[k] || rgba[k + 1] !== prima[k + 1] || rgba[k + 2] !== prima[k + 2]) diversi++; }
    ok('foto-fuoco: l\'aereo, bordi compresi, non cambia di un solo pixel', diversi === 0, `${diversi} di ${tot} pixel cambiati`);
    // l'alone: attorno all'aereo lo sfondo (grigio) non deve prendere il rosso dell'aereo
    let rosso = 0, nr = 0;
    for (let y = RY0 - 22; y < RY1 + 22; y++) for (let x = RX0 - 22; x < RX1 + 22; x++) {
      if (x < 0 || y < 0 || x >= w || y >= h) continue;
      const d = Math.max(RX0 - x, x - (RX1 - 1), RY0 - y, y - (RY1 - 1));   // distanza dal rettangolo
      if (d < 6 || d > 20) continue;
      const k = (y * w + x) * 4; rosso += Math.abs(rgba[k] - rgba[k + 1]); nr++;
    }
    ok('foto-fuoco: nessun alone: attorno all\'aereo lo sfondo sfocato resta grigio (il rosso dell\'aereo non sbava)', rosso / nr < 6, `scarto rosso-verde medio ${(rosso / nr).toFixed(2)}`);
    ok('foto-fuoco: l\'immagine di prova (42500 pixel) si sfoca in meno di 2 s', ms < 2000, `${ms.toFixed(0)} ms`);
  }
  {
    // la misura vera di un iPhone alla risoluzione nativa: il tempo deve restare sotto controllo (il lampo copre l'attesa, ma non per sempre)
    const w = 1170, h = 2532, sw = 293, sh = 633, rgba = new Uint8ClampedArray(w * h * 4).fill(130), dist = new Float32Array(sw * sh);
    for (let j = 0; j < sh; j++) for (let i = 0; i < sw; i++) dist[j * sw + i] = (Math.abs(i - sw / 2) < 40 && Math.abs(j - sh / 2) < 30) ? 28 : 900;
    const t0 = performance.now(); const r = X.sfoca(rgba, w, h, { sw, sh, dist }, { fuoco: 28 }); const ms = performance.now() - t0;
    ok('foto-fuoco: alla misura nativa di un iPhone (1170×2532, tre milioni di pixel) la sfocatura gira in meno di 8 s (qui ' + ms.toFixed(0) + ' ms; sul telefono è più lento ma il lampo copre l\'attesa)', r.stato === 'ok' && ms < 8000, `${r.stato} ${ms.toFixed(0)} ms`);
  }
  {
    const w = 64, h = 48, sw = 16, sh = 12, base = new Uint8ClampedArray(w * h * 4).map((_, i) => (i * 37) % 251);
    const prova = d => { const img = Uint8ClampedArray.from(base), r = X.sfoca(img, w, h, { sw, sh, dist: new Float32Array(sw * sh).fill(d) }, { fuoco: 28 }); return { r, uguale: img.every((v, i) => v === base[i]) }; };
    const tutto = prova(28), niente = prova(900);
    ok('foto-fuoco: tutto a fuoco o niente a fuoco (aereo non in scena): l\'immagine non si tocca e lo si dice', tutto.uguale && niente.uguale && /fuoco/.test(tutto.r.stato) && /fuoco/.test(niente.r.stato), `${tutto.r.stato} / ${niente.r.stato}`);
    const dati = X.sfoca(Uint8ClampedArray.from(base), w, h, null, { fuoco: 28 }), zero = X.sfoca(Uint8ClampedArray.from(base), w, h, { sw, sh, dist: new Float32Array(sw * sh) }, { fuoco: 0 });
    ok('foto-fuoco: senza mappa o senza distanza di fuoco non fa niente e non si rompe', dati.stato === 'dati mancanti' && zero.stato === 'dati mancanti');
  }

  // ---- 4. catturaProfondita con una scheda finta: cosa chiede e che cosa lascia com'era ----
  {
    const camera = new THREE.PerspectiveCamera(60, 1.5, 0.5, 26000); camera.updateProjectionMatrix();
    const grafo = new THREE.Scene(); grafo.background = new THREE.Color(0x889988); grafo.fog = new THREE.FogExp2(0x889988, 0.0002);
    const mesh = new THREE.Mesh(new THREE.BoxGeometry(1, 1, 1), new THREE.MeshBasicMaterial()), punti = new THREE.Points(new THREE.BufferGeometry(), new THREE.PointsMaterial()),
      alone = new THREE.Mesh(new THREE.BoxGeometry(1, 1, 1), new THREE.MeshBasicMaterial({ transparent: true, depthWrite: false })), spirito = new THREE.Sprite(new THREE.SpriteMaterial());
    const disco = new THREE.Mesh(new THREE.CircleGeometry(1.4, 16), new THREE.MeshBasicMaterial({ transparent: true, depthWrite: false })), grande = new THREE.Mesh(new THREE.PlaneGeometry(900, 900), new THREE.MeshBasicMaterial({ transparent: true, depthWrite: false })), discoVicino = new THREE.Mesh(new THREE.CircleGeometry(1.4, 16), new THREE.MeshBasicMaterial({ transparent: true, depthWrite: false }));
    disco.position.set(0, 0, -30); alone.position.set(0, 0, -400); grande.position.set(0, 0, -30);   // disco: l'elica a 30 m; alone: lontano (400 m); grande: un velo vicino ma enorme (nuvole, nebbia)
    discoVicino.position.set(0, 0, -6);   // lo stesso disco a 6 m: copre troppa inquadratura
    grafo.add(mesh, punti, alone, spirito, disco, grande, discoVicino);
    const colore = new THREE.Color(0x123456), arrivo = { nome: 'schermo' };
    const visto = {}; let colpiClear = 0;
    const rendererFinto = (guasta = false) => ({
      shadowMap: { autoUpdate: true, needsUpdate: true }, autoClear: false, info: { reset() { visto.info = true; } },
      getRenderTarget: () => arrivo, getClearColor: t => t.copy(colore), getClearAlpha: () => 0.25, setClearColor(c, a) { this._col = new THREE.Color(c).getHex(); this._alfa = a; },
      setRenderTarget(t) { this._rt = t; }, clear() { colpiClear++; },
      render(g, cam) {
        if (guasta) throw new Error('scheda');
        Object.assign(visto, { sopra: g.overrideMaterial && g.overrideMaterial.type, sfondo: g.background, nebbia: g.fog, autoUp: this.shadowMap.autoUpdate, serve: this.shadowMap.needsUpdate, autoClear: this.autoClear,
          chiaro: this._col, alfa: this._alfa, rt: this._rt && this._rt.isWebGLRenderTarget, w: this._rt.width, h: this._rt.height, mesh: mesh.visible, punti: punti.visible, alone: alone.visible, spirito: spirito.visible, disco: disco.visible, grande: grande.visible, vicino: discoVicino.visible, impacco: g.overrideMaterial && g.overrideMaterial.depthPacking, cam });
      },
      readRenderTargetPixels(rt, x, y, w, h, buf) {   // la prima metà in alto = 50 m, il resto cielo (bianco); la lettura parte dal basso
        const b50 = impacchetta(profonditaDi(camera, 50));
        for (let r = 0; r < h; r++) for (let c = 0; c < w; c++) { const k = (r * w + c) * 4, inAlto = (h - 1 - r) < h / 2; const px = inAlto ? b50 : [255, 255, 255, 255]; buf[k] = px[0]; buf[k + 1] = px[1]; buf[k + 2] = px[2]; buf[k + 3] = px[3]; }
      },
    });
    const r = rendererFinto(), m = X.catturaProfondita({ renderer: r, grafo, camera, w: 2532, h: 1170 });
    ok('foto-fuoco: la mappa è piccola (circa 700 px sul lato lungo), nella proporzione della foto, e le distanze tornano (50 m in alto, cielo = far in basso, righe nel verso giusto)',
      !!m && m.sw <= 760 && m.sh <= 400 && Math.abs(m.sw / m.sh - 2532 / 1170) < 0.05 && Math.abs(m.dist[0] - 50) < 0.01 && Math.abs(m.dist[m.sw * (m.sh - 1)] - 26000) < 1,
      m ? `${m.sw}×${m.sh} alto ${m.dist[0].toFixed(3)} basso ${m.dist[m.sw * (m.sh - 1)].toFixed(1)}` : 'null');
    ok('foto-fuoco: la scena si disegna con il materiale di profondità a quattro byte, senza sfondo, nebbia e ombre, su un\'immagine piccola e col bianco per il cielo',
      visto.sopra === 'MeshDepthMaterial' && visto.impacco === THREE.RGBADepthPacking && visto.sfondo === null && visto.nebbia === null && visto.autoUp === false && visto.serve === false && visto.autoClear === true && visto.chiaro === 0xffffff && visto.alfa === 1 && visto.rt && colpiClear === 1, JSON.stringify({ ...visto, cam: undefined }));
    ok('foto-fuoco: particelle, sprite, aloni lontani e veli enormi che non scrivono profondità restano fuori dalla mappa (solo il solido c\'è)', visto.mesh === true && visto.punti === false && visto.spirito === false && visto.alone === false && visto.grande === false, JSON.stringify({ m: visto.mesh, p: visto.punti, s: visto.spirito, a: visto.alone, g: visto.grande }));
    ok('foto-fuoco: il disco trasparente dell\'elica (piccolo, vicino) conta come parte dell\'aereo: a fuoco, non sfocato come lo sfondo', visto.disco === true, String(visto.disco));
    ok('foto-fuoco: lo stesso disco visto da vicinissimo (copre una bella fetta dell\'inquadratura) non conta come solido: lo sfondo che si vede attraverso resta sfocato', visto.vicino === false, String(visto.vicino));
    ok('foto-fuoco: a lavoro finito scena e scheda sono com\'erano (sfondo, nebbia, nessun materiale sopra, ombre, immagine di arrivo, colore di pulizia, tutto di nuovo visibile)',
      grafo.overrideMaterial === null && grafo.background && grafo.background.getHex() === 0x889988 && !!grafo.fog && r.shadowMap.autoUpdate === true && r.shadowMap.needsUpdate === true && r.autoClear === false
      && r._rt === arrivo && r._col === 0x123456 && r._alfa === 0.25 && mesh.visible && punti.visible && alone.visible && spirito.visible && disco.visible && grande.visible && discoVicino.visible);
    const g = rendererFinto(true), mg = X.catturaProfondita({ renderer: g, grafo, camera, w: 2532, h: 1170 });
    ok('foto-fuoco: se la scheda sbaglia torna null e rimette tutto a posto lo stesso', mg === null && grafo.overrideMaterial === null && grafo.fog && g._rt === arrivo && mesh.visible && punti.visible);
    ok('foto-fuoco: senza renderer, scena o camera non fa niente e non si rompe', X.catturaProfondita({ grafo, camera, w: 100, h: 100 }) === null && X.catturaProfondita({ renderer: r, camera, w: 100, h: 100 }) === null && X.catturaProfondita({ renderer: r, grafo, w: 100, h: 100 }) === null);
  }
}

// da solo
if (import.meta.url === new URL('file://' + process.argv[1]).href) {
  let errori = 0;
  await controlliFuoco((nome, si, d = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${d ? '  ' + d : ''}`); if (!si) errori++; });
  console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
  process.exit(errori ? 1 : 0);
}

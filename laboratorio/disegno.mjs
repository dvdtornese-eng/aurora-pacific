// La carta: terreno vero della mappa del gioco, piste, oggetti e frecce. Solo canvas 2D.
import { verso } from './modello.mjs';

export const COLORI = { usa: '#4da3ff', giappone: '#ff5a4d', '': '#e8e2c8' };
export const colore = p => COLORI[p] || COLORI[''];

/** alcune mappe sono compresse con gzip (il nome resta .bin) */
export async function sciogli(buf) {
  const u = new Uint8Array(buf, 0, 2);
  if (u[0] !== 0x1f || u[1] !== 0x8b) return buf;
  return new Response(new Blob([buf]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
}

/** quota del suolo dal .bin della mappa (vedi la nota dentro il suo .json) */
export function terreno(meta, buf) {
  const v = new Uint16Array(buf), [n, m] = meta.lati, [x0, z0] = meta.rettangolo;
  const k = (meta.quota_max - meta.quota_min) / 65535;
  const quota = (x, z) => {
    const i = Math.floor((x - x0) / meta.passo), j = Math.floor((z - z0) / meta.passo);
    return i < 0 || j < 0 || i >= n || j >= m ? meta.quota_min : meta.quota_min + v[j * n + i] * k;
  };
  return { quota, meta };
}

/** una mappa con le isole che le stanno attorno (`ambiente.contorno`): come nel gioco (nucleo/mondo_sim.gd) vale il suolo più alto, e piste e punti si aggiungono */
export function insieme(t, attorno) {
  if (!attorno) return t;
  return { quota: (x, z) => Math.max(t.quota(x, z), attorno.quota(x, z)),
    meta: { ...t.meta, piste: [...(t.meta.piste || []), ...(attorno.meta.piste || [])], punti: { ...attorno.meta.punti, ...t.meta.punti } } };
}

/** il terreno dipinto una volta sola, un pixel ogni `salto` campioni */
export function dipingiTerreno(t, salto = 2) {
  const { meta } = t, n = Math.floor(meta.lati[0] / salto), m = Math.floor(meta.lati[1] / salto);
  const tela = document.createElement('canvas');
  tela.width = n; tela.height = m;
  const c = tela.getContext('2d'), img = c.createImageData(n, m), [x0, z0] = meta.rettangolo, d = meta.passo * salto;
  for (let j = 0; j < m; j++) for (let i = 0; i < n; i++) {
    const q = t.quota(x0 + (i + .5) * d, z0 + (j + .5) * d);
    const col = q > 8 ? [92, 122, 70] : q > 0.3 ? [196, 176, 118] : q > -6 ? [62, 140, 148] : q > -20 ? [32, 92, 122] : [19, 52, 82];
    img.data.set([...col, 255], (j * n + i) * 4);
  }
  c.putImageData(img, 0, 0);
  return tela;
}

/** le frecce come si vedono: una sola per gruppo (da dove parte in media a dove arriva), quella scelta aperta in tutte le sue */
export function frecceViste(s) {
  const perCapo = new Map(), media = (l, k) => [0, 1].map(i => l.reduce((a, f) => a + f[k][i], 0) / l.length);
  for (const f of s.frecce) { if (!perCapo.has(f.sorgente)) perCapo.set(f.sorgente, []); perCapo.get(f.sorgente).push(f); }
  return [...perCapo].map(([sorgente, sue]) => {
    const acceso = !!s.scelto && s.scelto === sorgente, mezzo = { ...sue[0], da: media(sue, 'da'), a: media(sue, 'a') };
    return { sorgente, sue, mezzo, acceso, tratti: acceso || !sorgente?.bersagli ? sue : [mezzo] };
  });
}

export function disegna(c, vista, s) {
  const { larga, alta } = vista, k = vista.k;
  const sx = x => larga / 2 + (x - vista.cx) * k, sy = z => alta / 2 + (z - vista.cz) * k;
  c.clearRect(0, 0, larga, alta);
  c.fillStyle = '#133452'; c.fillRect(0, 0, larga, alta);
  for (const { tela, rettangolo: [x0, z0, w, h] } of s.sfondo || []) c.drawImage(tela, sx(x0), sy(z0), w * k, h * k);
  // quadretti di 2 km
  const passo = k > 0.02 ? 2000 : 10000;
  c.strokeStyle = 'rgba(255,255,255,.07)'; c.lineWidth = 1; c.beginPath();
  for (let x = Math.floor((vista.cx - larga / 2 / k) / passo) * passo; sx(x) < larga; x += passo) { c.moveTo(sx(x), 0); c.lineTo(sx(x), alta); }
  for (let z = Math.floor((vista.cz - alta / 2 / k) / passo) * passo; sy(z) < alta; z += passo) { c.moveTo(0, sy(z)); c.lineTo(larga, sy(z)); }
  c.stroke();
  for (const p of s.mappa?.meta.piste || []) {
    const [dx, dz] = p.direzione, m = p.lunghezza / 2;
    c.strokeStyle = '#d8d8d8'; c.lineWidth = Math.max(2, p.larghezza * k);
    c.beginPath(); c.moveTo(sx(p.centro[0] - dx * m), sy(p.centro[1] - dz * m)); c.lineTo(sx(p.centro[0] + dx * m), sy(p.centro[1] + dz * m)); c.stroke();
    if (k > 0.06) etichetta(c, `pista ${p.nome}`, sx(p.centro[0] + dx * m) + 4, sy(p.centro[1] + dz * m), '#ddd', 10);
  }

  const cerchio = (x, z, r, col, tratto = [6, 6], spessore = 1) => {
    c.save(); c.strokeStyle = col; c.setLineDash(tratto); c.lineWidth = spessore;
    c.beginPath(); c.arc(sx(x), sy(z), r * k, 0, 7); c.stroke(); c.restore();
  };
  const scelto = o => s.scelto && o.dati === s.scelto;
  const viste = s.strati;

  const nomi = [];
  if (viste.frecce) {
    let n = 0;
    for (const { sorgente, sue, mezzo, acceso, tratti } of frecceViste(s)) {
      c.strokeStyle = c.fillStyle = colore(sue[0].parte); c.globalAlpha = acceso ? 1 : s.scelto ? .2 : .6; c.lineWidth = acceso ? 2.5 : 1.6;
      for (const f of tratti) {
        const [x1, y1, x2, y2] = [sx(f.da[0]), sy(f.da[1]), sx(f.a[0]), sy(f.a[1])], a = Math.atan2(y2 - y1, x2 - x1);
        c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2); c.stroke();
        c.beginPath(); c.moveTo(x2, y2); c.lineTo(x2 - 11 * Math.cos(a - .35), y2 - 11 * Math.sin(a - .35)); c.lineTo(x2 - 11 * Math.cos(a + .35), y2 - 11 * Math.sin(a + .35)); c.fill();
      }
      c.globalAlpha = 1;
      if (sorgente?.bersagli && (acceso || !s.scelto)) { // il nome a un terzo, mezzo, due terzi della strada: così non si coprono
        const f = acceso ? mezzo : tratti[0], t = .32 + (n++ % 4) * .12;
        nomi.push([sorgente.id, sx(f.da[0] + (f.a[0] - f.da[0]) * t), sy(f.da[1] + (f.a[1] - f.da[1]) * t), colore(sue[0].parte), 11, 'center']);
      }
    }
  }

  const contati = new Map();
  for (const o of s.oggetti) {
    if (viste[o.genere] === false && !scelto(o)) continue;
    const [x, z] = o.pos(), col = colore(o.parte), su = scelto(o);
    let X = sx(x), Y = sy(z);
    if (o.genere === 'area') { cerchio(x, z, o.raggio, 'rgba(255,255,255,.35)', [14, 8]); continue; }
    if (o.genere === 'flotta' || o.genere === 'ronda') {
      if (o.raggio) cerchio(x, z, o.raggio, col, o.genere === 'ronda' ? [2, 6] : [8, 6], su ? 3 : 1);
      if (o.genere === 'flotta') { forma(c, 'croce', X, Y, su ? 9 : 6, col, su); nomi.push([o.nome, X, Y - Math.max(14, o.raggio * k * .9 || 0) - 4, col, 13, 'center']); }
      else { forma(c, 'cerchio', X, Y - 12, 4, col, su); if (su || k > .1) nomi.push([o.nome, X + 8, Y - 12, col, 10]); }
      continue;
    }
    if (o.genere === 'punto') { forma(c, 'croce', X, Y, su ? 7 : 3, su ? '#fff' : 'rgba(255,255,255,.55)'); if (su || k > .09) nomi.push([o.nome, X + 6, Y + 10, 'rgba(255,255,255,.7)', 10]); continue; }
    if (o.genere === 'cannone' && o.raggio && (su || viste.portate)) cerchio(x, z, o.raggio, col, [3, 5]);
    if (o.genere === 'terra') { // più reparti sullo stesso punto: uno accanto all'altro
      const n = contati.get(o.punto) || 0; contati.set(o.punto, n + 1); X += n * 11;
    }
    const tipo = { nave: 'quadrato', edificio: 'rombo', cannone: 'triangolo', aereo: 'cerchio', partenza: 'stella', terra: 'rombo', fumo: 'cerchio' }[o.genere];
    const r = su ? 9 : { nave: 6, edificio: 5, cannone: 5, aereo: 6, partenza: 8, terra: 4, fumo: 4 }[o.genere];
    if (o.genere === 'nave' || o.genere === 'aereo' || o.genere === 'partenza') {
      const [fx, fz] = verso(o.rotta || 0);
      c.strokeStyle = col; c.lineWidth = 2; c.beginPath(); c.moveTo(X, Y); c.lineTo(X + fx * r * 2.4, Y + fz * r * 2.4); c.stroke();
    }
    forma(c, tipo, X, Y, r, o.genere === 'fumo' ? '#999' : col, su, o.genere === 'nave' ? (o.rotta || 0) : 0, o.attesa);
    if (su || o.classe === 'portaerei' || (k > (o.genere === 'aereo' || o.genere === 'partenza' ? .03 : .13) && o.genere !== 'fumo')) nomi.push([o.nome, X + r + 4, Y + 3, col, su ? 13 : 10]);
  }
  // mentre si scelgono partenze e bersagli: un anello su ciò che è preso
  if (s.collega) {
    const dove = id => s.oggetti.find(o => o.dati.id === id)?.pos() || s.mappa?.meta.piste?.find(p => p.nome === id)?.centro;
    const anello = (p, col) => { if (!p) return; c.strokeStyle = col; c.lineWidth = 3; c.beginPath(); c.arc(sx(p[0]), sy(p[1]), 14, 0, 7); c.stroke(); };
    for (const id of s.collega.da || []) anello(dove(id), '#ffffff');
    for (const id of s.collega.bersagli || []) anello(dove(id), '#ffb020');
    if (s.collega.pos) anello(s.collega.pos, '#ffffff');
  }

  // i nomi per ultimi, saltando quelli che coprirebbero un altro
  const presi = [];
  for (const [t, X, Y, col, corpo, al] of nomi) {
    c.font = `600 ${corpo}px system-ui, sans-serif`;
    const w = c.measureText(t).width, box = [al ? X - w / 2 : X, Y - corpo, w, corpo + 2];
    if (corpo < 13 && presi.some(p => box[0] < p[0] + p[2] && p[0] < box[0] + box[2] && box[1] < p[1] + p[3] && p[1] < box[1] + box[3])) continue;
    presi.push(box);
    etichetta(c, t, box[0], Y, col, corpo);
  }
  // scala
  const lungo = [500, 1000, 2000, 5000, 10000].find(m => m * k > 70) || 20000;
  c.fillStyle = '#fff'; c.fillRect(14, alta - 18, lungo * k, 3);
  etichetta(c, lungo >= 1000 ? `${lungo / 1000} km` : `${lungo} m`, 14, alta - 24, '#fff', 11);
  etichetta(c, 'N ↑', larga - 34, 20, '#fff', 13);
  if (s.legenda) {
    const voci = [['quadrato', 'nave'], ['cerchio', 'aereo, caccia di ronda'], ['rombo', 'a terra: edifici e mezzi'], ['triangolo', 'cannone'], ['stella', 'dove parte chi gioca']];
    c.fillStyle = 'rgba(8,16,26,.85)'; c.fillRect(10, 10, 230, voci.length * 20 + 58);
    voci.forEach(([f, t], i) => { forma(c, f, 24, 26 + i * 20, 6, '#e8e2c8'); etichetta(c, t, 40, 30 + i * 20, '#fff', 12); });
    const y = 30 + voci.length * 20;
    etichetta(c, 'blu americani · rosso giapponesi', 18, y, '#fff', 12);
    etichetta(c, 'freccia = ondata che parte a turno', 18, y + 20, '#fff', 12);
  }
}

function forma(c, tipo, x, y, r, col, pieno = false, rotta = 0, vuoto = false) {
  c.save(); c.translate(x, y); c.rotate(rotta * Math.PI / 180);
  c.beginPath();
  if (tipo === 'cerchio') c.arc(0, 0, r, 0, 7);
  else if (tipo === 'quadrato') c.rect(-r * .75, -r, r * 1.5, r * 2);
  else if (tipo === 'rombo') { c.moveTo(0, -r); c.lineTo(r, 0); c.lineTo(0, r); c.lineTo(-r, 0); c.closePath(); }
  else if (tipo === 'triangolo') { c.moveTo(0, -r); c.lineTo(r, r); c.lineTo(-r, r); c.closePath(); }
  else if (tipo === 'stella') for (let i = 0; i < 10; i++) { const a = i * Math.PI / 5 - Math.PI / 2, q = i % 2 ? r * .45 : r; c.lineTo(q * Math.cos(a), q * Math.sin(a)); }
  else { c.moveTo(-r, 0); c.lineTo(r, 0); c.moveTo(0, -r); c.lineTo(0, r); c.strokeStyle = col; c.lineWidth = 2; c.stroke(); c.restore(); return; }
  if (!vuoto) { c.fillStyle = col; c.fill(); }
  c.lineWidth = pieno ? 3 : 1.2; c.strokeStyle = pieno ? '#fff' : vuoto ? col : 'rgba(0,0,0,.7)'; c.stroke();
  c.restore();
}

function etichetta(c, testo, x, y, col, corpo) {
  c.font = `600 ${corpo}px system-ui, sans-serif`;
  c.lineWidth = 3; c.strokeStyle = 'rgba(0,0,0,.75)'; c.lineJoin = 'round';
  c.strokeText(testo, x, y); c.fillStyle = col; c.fillText(testo, x, y);
}

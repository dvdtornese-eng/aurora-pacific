// La pagina del laboratorio: scegli un file, trascina, cambia, salva.
import { riscrivi } from './json.mjs';
import { leggi, controlla, tempi, genereFile, avantiDestra, inLocale } from './modello.mjs';
import { terreno, dipingiTerreno, disegna, colore, sciogli } from './disegno.mjs';

const $ = s => document.querySelector(s);
const crea = (tag, attr = {}, ...figli) => {
  const e = Object.assign(document.createElement(tag), attr);
  e.append(...figli.filter(x => x !== null && x !== undefined));
  return e;
};
const parametri = new URLSearchParams(location.search);
const foto = parametri.has('foto');
const DATI = '../godot/dati/';
const tela = $('#carta'), c = tela.getContext('2d');
const vista = { cx: 0, cz: 0, k: .03, larga: 0, alta: 0 };
const s = { doc: null, testo: '', file: '', oggetti: [], frecce: [], scelto: null, mappa: null, sfondo: null, elenco: null, prima: [], metti: null,
  strati: { flotta: true, nave: true, aereo: true, edificio: true, cannone: true, terra: true, ronda: true, partenza: true, punto: false, area: true, fumo: true, frecce: true, portate: false } };
const carte = new Map(), velocita = new Map();

const json = async v => (await fetch(v, { cache: 'no-store' })).json();

async function avvia() {
  const vivo = await fetch('/api/elenco').then(r => r.ok ? r.json() : null).catch(() => null);
  s.elenco = vivo || await json('elenco.json');
  s.scrive = !!vivo;
  $('#file').append(...s.elenco.file.map(f => new Option(f.replace(/^campagna\/missioni\//, 'missione ').replace(/^modi\//, 'scenario ').replace('.json', ''), f)));
  const primo = parametri.get('file') || s.elenco.file.find(f => f.includes('midway')) || s.elenco.file[0];
  $('#file').value = primo;
  if (foto) document.body.classList.add('foto');
  s.legenda = foto;
  misura();
  await apri(primo);
}

async function apri(file) {
  s.file = file;
  s.testo = await (await fetch(DATI + file, { cache: 'no-store' })).text();
  s.doc = JSON.parse(s.testo);
  s.salvato = s.testo;
  s.prima = []; s.scelto = null; s.metti = null;
  const id = s.doc.ambiente?.mappa;
  s.mappa = s.sfondo = null;
  if (id && s.elenco.mappe.includes(id)) {
    if (!carte.has(id)) {
      const meta = await json(`${DATI}mappe/${id}.json`);
      const t = terreno(meta, await sciogli(await (await fetch(DATI + 'mappe/' + meta.file)).arrayBuffer()));
      carte.set(id, { t, sfondo: dipingiTerreno(t) });
    }
    ({ t: s.mappa, sfondo: s.sfondo } = carte.get(id));
  }
  const tipi = new Set(JSON.stringify(s.doc).match(/(?<="tipo":")[a-z0-9_]+/g) || []);
  await Promise.all([...tipi].filter(t => s.elenco.aerei.includes(t) && !velocita.has(t))
    .map(async t => velocita.set(t, (await json(`${DATI}aerei/${t}.json`)).volo.vmax_livello_mare_ms)));
  rileggi();
  adatta();
  if (foto) window.pronto = true;
}

const risorse = () => ({ ...s.elenco, mappa: s.mappa?.meta, quota: s.mappa?.quota, velocita: t => velocita.get(t) });
const prendi = dove => dove.reduce((o, k) => o?.[k], s.doc);

function rileggi() {
  const l = leggi(s.doc, s.mappa?.meta);
  s.oggetti = l.oggetti; s.frecce = l.frecce;
  for (const f of s.frecce) f.sorgente = prendi(f.ondata);
  elenco(); scheda(); avvisi(); ridisegna();
  $('#salva').textContent = s.testo === riscrivi(s.testo, s.doc) && s.salvato === s.testo ? 'Salvato' : 'Salva';
}

function ridisegna() {
  c.setTransform(devicePixelRatio, 0, 0, devicePixelRatio, 0, 0);
  disegna(c, vista, s);
}

function misura() {
  const r = tela.getBoundingClientRect();
  vista.larga = r.width; vista.alta = r.height;
  tela.width = r.width * devicePixelRatio; tela.height = r.height * devicePixelRatio;
}

function adatta() {
  const zona = parametri.get('zona')?.split(',').map(Number);
  const punti = s.oggetti.filter(o => !['area', 'punto', 'fumo'].includes(o.genere)).map(o => o.pos());
  if (zona) { [vista.cx, vista.cz] = zona; vista.k = Math.min(vista.larga, vista.alta) / (2 * zona[2]); }
  else if (punti.length) {
    const xs = punti.map(p => p[0]), zs = punti.map(p => p[1]);
    const [a, b, d, e] = [Math.min(...xs), Math.max(...xs), Math.min(...zs), Math.max(...zs)];
    vista.cx = (a + b) / 2; vista.cz = (d + e) / 2;
    vista.k = Math.min(vista.larga / (b - a + 5000), vista.alta / (e - d + 5000));
  }
  ridisegna();
}

// ---- modifiche ----
function segna() { s.prima.push(JSON.stringify(s.doc)); if (s.prima.length > 100) s.prima.shift(); }
function annulla() {
  if (!s.prima.length) return;
  s.doc = JSON.parse(s.prima.pop()); s.scelto = null; rileggi();
}

async function salva() {
  const testo = riscrivi(s.testo, s.doc);
  if (s.scrive) {
    const r = await fetch('/salva?file=' + encodeURIComponent(s.file), { method: 'PUT', body: testo });
    if (!r.ok) return messaggio('Non salvato: ' + await r.text());
    s.testo = s.salvato = testo;
    messaggio('Salvato in godot/dati/' + s.file);
    rileggi();
  } else scarica(testo);
}
function scarica(testo = riscrivi(s.testo, s.doc)) {
  crea('a', { href: URL.createObjectURL(new Blob([testo], { type: 'application/json' })), download: s.file.split('/').pop() }).click();
}
const messaggio = t => { $('#messaggio').textContent = t; setTimeout(() => $('#messaggio').textContent = '', 5000); };

// ---- aggiungere, copiare, togliere ----
const nuovoId = base => {
  const usati = new Set([...JSON.stringify(s.doc).matchAll(/"id":"([^"]+)"/g)].map(m => m[1]));
  let n = 2, id = base;
  while (usati.has(id)) id = `${base}_${n++}`;
  return id;
};

function generi() {
  return genereFile(s.doc) === 'battaglia'
    ? ['nave', 'flotta', 'edificio', 'cannone', 'mezzi a terra', 'ronda', 'ondata usa', 'ondata giappone', 'punto']
    : ['nave', 'aereo', 'edificio', 'cannone', 'punto'];
}

function aggiungi(genere, x, z) {
  segna();
  const d = s.doc, p = [Math.round(x), Math.round(z)], b = genereFile(d) === 'battaglia';
  const o = s.oggetti.find(q => q.dati === s.scelto);
  const parte = o?.parte || 'usa';
  let nuovo;
  if (genere === 'nave') {
    if (b) {
      const f = o?.genere === 'flotta' ? o.dati : d.flotte.find(f => f.navi.includes(s.scelto)) || d.flotte[0];
      f.navi.push(nuovo = { id: nuovoId('nave'), tipo: 'fletcher', classe: 'cacciatorpediniere', posto: inLocale([f.inizio[0], f.inizio[1]], f.rotta, p), resiste: 3 });
    } else (d.navi ||= []).push(nuovo = { id: nuovoId('nave'), tipo: 'fletcher', classe: 'cacciatorpediniere', parte, pos: [p[0], 0, p[1]], rotta: 0, nodi: 15, compito: { tipo: 'naviga' } });
  } else if (genere === 'flotta') {
    d.flotte.push(nuovo = { id: nuovoId('flotta'), nome: 'Flotta nuova', parte, compito: 'pattuglia', punto: [...p], raggio_m: 2000, inizio: [...p], rotta: 0, nodi: 16, base: [p[0] - 3000, p[1]], rinascono: [[p[0] - 4000, p[1]]], rinasce_s: 150,
      navi: [{ id: nuovoId('nave'), tipo: 'fletcher', classe: 'cacciatorpediniere', posto: [0, 0], resiste: 3 }] });
  } else if (genere === 'edificio') {
    (d[b ? 'edifici' : 'bersagli'] ||= []).push(nuovo = { id: nuovoId('edificio'), ...(b ? { gruppo: 'stazioni' } : {}), parte, tipo: 'baracca_grande', pos: p, rotta: 0, raggio_m: 35, bombe_per_cadere: 1, raffiche_per_cadere: 3, brucia: 'medio' });
  } else if (genere === 'cannone') {
    (d[b ? 'cannoni' : 'contraerea'] ||= []).push(nuovo = { id: nuovoId('cannone'), parte, arma: 'flak_76', pos: p, portata_m: 4500, efficacia: .04 });
  } else if (genere === 'punto') {
    (d.punti ||= {})[nuovoId('punto')] = nuovo = [p[0], 450, p[1]];
  } else if (genere === 'aereo') {
    d.gruppi.push(nuovo = { id: nuovoId('gruppo'), tipo: parte === 'usa' ? 'f4f' : 'a6m', parte, ruolo: 'caccia', quanti: 2, formazione: 'sezione', esperienza: 'normale', pos: [p[0], 1500, p[1]], rotta: 0, velocita: 100, compito: { tipo: 'pattuglia', centro: [p[0], 1500, p[1]], raggio_m: 1500 } });
  } else if (genere === 'mezzi a terra' || genere === 'ronda') {
    const punto = nuovoId(genere === 'ronda' ? 'ronda' : 'reparto');
    (d.punti ||= {})[punto] = [p[0], genere === 'ronda' ? 500 : 0, p[1]];
    if (genere === 'ronda') (d.ronde ||= []).push(nuovo = { id: nuovoId('ronda'), parte, tipo: parte === 'usa' ? 'f4f' : 'a6m', da: [], dove: punto, raggio_m: 1500, quanti: [2, .25, 4], pausa_s: [10, 20] });
    else (d.a_terra ||= []).push(nuovo = { id: nuovoId('reparto'), parte, cosa: 'carro', quanti: 2, punto, compito: 'difendi', raggio_m: 250, sparsi_m: 200, rinasce_s: 70 });
  }
  s.metti = null;
  s.scelto = nuovo;
  rileggi();
}

function aggiungiOndata(parte) {
  segna();
  const l = ((s.doc.ondate ||= {})[parte] ||= { prima_s: 0, ogni_s: 80, in_volo_insieme: 2, giro: [] });
  const nuovo = { id: nuovoId(`ondata_${parte}`), compito: 'picchiata', contro: 'navi', bersagli: [], da: [], tipo: parte === 'usa' ? 'sbd' : 'd3a', carico: parte === 'usa' ? 'bomba_1000' : 'bomba_250', quanti: [3, .3, 5], quota_m: 2500 };
  l.giro.push(nuovo);
  s.scelto = nuovo;
  rileggi();
}

/** il contenitore (lista o tabella) e la chiave di un oggetto, ovunque sia */
function dovEsta(dati, radice = s.doc) {
  for (const [k, v] of Object.entries(radice)) {
    if (v === dati) return [radice, k];
    if (v && typeof v === 'object') { const r = dovEsta(dati, v); if (r) return r; }
  }
  return null;
}

function togli() {
  const posto = s.scelto && dovEsta(s.scelto);
  if (!posto) return;
  segna();
  const [in_, k] = posto;
  if (Array.isArray(in_)) in_.splice(+k, 1); else delete in_[k];
  s.scelto = null; rileggi();
}

function copia() {
  const posto = s.scelto && dovEsta(s.scelto);
  if (!posto || !Array.isArray(posto[0]) || !s.scelto.id) return;
  segna();
  const nuovo = JSON.parse(JSON.stringify(s.scelto));
  nuovo.id = nuovoId(s.scelto.id);
  posto[0].splice(+posto[1] + 1, 0, nuovo);
  s.scelto = nuovo;
  rileggi();
  const o = s.oggetti.find(q => q.dati === nuovo);
  if (o) { const [x, z] = o.pos(); o.sposta(x + 250, z + 250); rileggi(); }
}

// ---- il pannello ----
function elenco() {
  const dentro = $('#elenco');
  dentro.replaceChildren();
  const voce = (dati, nome, parte, nota) => dentro.append(crea('button', {
    className: 'voce' + (s.scelto === dati ? ' scelta' : ''),
    onclick: () => { s.scelto = dati; const o = s.oggetti.find(q => q.dati === dati); if (o) { [vista.cx, vista.cz] = o.pos(); } elenco(); scheda(); ridisegna(); },
  }, crea('i', { style: `background:${colore(parte)}` }), crea('span', { textContent: nome }), crea('small', { textContent: nota || '' })));
  const titolo = t => dentro.append(crea('h3', { textContent: t }));
  if (genereFile(s.doc) === 'battaglia') {
    titolo('Ondate');
    for (const t of tempi(s.doc, risorse()))
      voce(s.doc.ondate[t.parte].giro.find(w => w.id === t.id), t.id, t.parte, `${t.tipo} · ${t.km} km · ${t.minuti} min`);
  }
  for (const [genere, nome] of [['flotta', 'Flotte'], ['nave', 'Navi'], ['partenza', 'Chi gioca'], ['aereo', 'Aerei'], ['ronda', 'Ronde'], ['edificio', 'Edifici'], ['cannone', 'Cannoni'], ['terra', 'A terra'], ['fumo', 'Fumi'], ['punto', 'Punti'], ['area', 'Area']]) {
    const sue = s.oggetti.filter(o => o.genere === genere);
    if (sue.length) titolo(`${nome} (${sue.length})`);
    for (const o of sue) voce(o.dati, o.nome, o.parte, o.tipo);
  }
}

function scheda() {
  const dentro = $('#scheda');
  dentro.replaceChildren();
  const d = s.scelto;
  if (!d) return dentro.append(crea('p', { className: 'muto', textContent: 'Tocca un oggetto per cambiarlo, trascinalo per spostarlo. Trascina il mare per girare la carta.' }));
  const o = s.oggetti.find(q => q.dati === d);
  const chiavi = Array.isArray(d) ? null : Object.keys(d);
  const posto = dovEsta(d);
  dentro.append(crea('h2', { textContent: o?.nome || d.nome || d.id || posto?.[1] || '' }));
  if (o) {
    const [x, z] = o.pos();
    dentro.append(crea('p', { className: 'muto', textContent: `est ${Math.round(x)} · sud ${Math.round(z)}${s.mappa ? ` · quota ${Math.round(s.mappa.quota(x, z))} m` : ''}${o.punto ? ` · sta sul punto «${o.punto}»` : ''}${o.legato ? ` · ${o.legato}` : ''}` }));
  }
  if (chiavi) for (const k of chiavi) {
    const v = d[k];
    if (k === 'navi') continue;
    const semplice = v === null || typeof v !== 'object';
    const campo = crea(semplice ? 'input' : 'textarea', semplice ? { type: typeof v === 'number' ? 'number' : typeof v === 'boolean' ? 'checkbox' : 'text', step: 'any' } : { rows: Math.min(8, Math.ceil(JSON.stringify(v).length / 34)) });
    if (typeof v === 'boolean') campo.checked = v;
    else campo.value = semplice ? v : JSON.stringify(v);
    if (k === 'tipo') campo.setAttribute('list', o?.genere === 'nave' ? 'navi' : o?.genere === 'edificio' ? 'edifici' : 'aerei');
    if (k === 'arma') campo.setAttribute('list', 'armi');
    campo.onchange = () => {
      let nuovo;
      try { nuovo = !semplice ? JSON.parse(campo.value) : typeof v === 'boolean' ? campo.checked : typeof v === 'number' ? Number(campo.value) : campo.value; }
      catch { campo.classList.add('sbagliato'); return; }
      segna(); d[k] = nuovo; rileggi();
    };
    dentro.append(crea('label', {}, crea('span', { textContent: k }), campo));
  }
  dentro.append(crea('div', { className: 'riga' }, crea('button', { textContent: 'Copia', onclick: copia }), crea('button', { textContent: 'Togli', onclick: togli })));
}

function avvisi() {
  const l = controlla(s.doc, risorse());
  $('#conta').textContent = l.length ? `${l.length} da guardare` : 'tutto in ordine';
  $('#avvisi').replaceChildren(...l.map(a => crea('p', { className: a.grado, textContent: a.testo })));
}

// ---- mouse e dita ----
const mondo = (X, Y) => [vista.cx + (X - vista.larga / 2) / vista.k, vista.cz + (Y - vista.alta / 2) / vista.k];
function sotto(X, Y) {
  let meglio = null, vicino = 16;
  for (const o of s.oggetti) {
    if (s.strati[o.genere] === false || o.genere === 'area') continue;
    const [x, z] = o.pos();
    let px = vista.larga / 2 + (x - vista.cx) * vista.k, py = vista.alta / 2 + (z - vista.cz) * vista.k;
    if (o.genere === 'ronda') py -= 12;
    // a parità di distanza vince la nave sulla flotta, l'oggetto sul punto
    const q = Math.hypot(px - X, py - Y) + (o.genere === 'punto' ? 6 : o.genere === 'flotta' ? 3 : 0);
    if (q < vicino) { vicino = q; meglio = o; }
  }
  return meglio;
}

const dita = new Map();
let presa = null;
tela.addEventListener('pointerdown', e => {
  tela.setPointerCapture(e.pointerId);
  dita.set(e.pointerId, [e.offsetX, e.offsetY]);
  if (dita.size > 1) { presa = null; return; }
  if (s.metti) return aggiungi(s.metti, ...mondo(e.offsetX, e.offsetY));
  const o = sotto(e.offsetX, e.offsetY);
  presa = { X: e.offsetX, Y: e.offsetY, o, mosso: false, da: o ? o.pos() : [vista.cx, vista.cz] };
  s.scelto = o ? o.dati : null;
  elenco(); scheda(); ridisegna();
});
tela.addEventListener('pointermove', e => {
  if (!dita.has(e.pointerId)) return;
  const prima = [...dita.values()];
  dita.set(e.pointerId, [e.offsetX, e.offsetY]);
  if (dita.size === 2) {
    const dopo = [...dita.values()], lungo = p => Math.hypot(p[0][0] - p[1][0], p[0][1] - p[1][1]);
    return zoom(lungo(dopo) / (lungo(prima) || 1), (dopo[0][0] + dopo[1][0]) / 2, (dopo[0][1] + dopo[1][1]) / 2);
  }
  if (!presa) return;
  const dx = e.offsetX - presa.X, dy = e.offsetY - presa.Y;
  if (!presa.mosso && Math.hypot(dx, dy) < 5) return;
  if (!presa.mosso && presa.o) segna();
  presa.mosso = true;
  if (presa.o) { presa.o.sposta(presa.da[0] + dx / vista.k, presa.da[1] + dy / vista.k); const l = leggi(s.doc, s.mappa?.meta); s.oggetti = l.oggetti; s.frecce = l.frecce; for (const f of s.frecce) f.sorgente = prendi(f.ondata); presa.o = s.oggetti.find(q => q.dati === presa.o.dati && q.genere === presa.o.genere); ridisegna(); }
  else { vista.cx = presa.da[0] - dx / vista.k; vista.cz = presa.da[1] - dy / vista.k; ridisegna(); }
});
const lascia = e => { dita.delete(e.pointerId); if (presa?.mosso && presa.o) rileggi(); presa = null; };
tela.addEventListener('pointerup', lascia);
tela.addEventListener('pointercancel', lascia);
function zoom(quanto, X, Y) {
  const [x, z] = mondo(X, Y);
  vista.k = Math.min(1.5, Math.max(.004, vista.k * quanto));
  vista.cx = x - (X - vista.larga / 2) / vista.k; vista.cz = z - (Y - vista.alta / 2) / vista.k;
  ridisegna();
}
tela.addEventListener('wheel', e => { e.preventDefault(); zoom(Math.exp(-e.deltaY * .0015), e.offsetX, e.offsetY); }, { passive: false });

$('#file').onchange = e => apri(e.target.value);
$('#salva').onclick = salva;
$('#scarica').onclick = () => scarica();
$('#annulla').onclick = annulla;
$('#adatta').onclick = adatta;
$('#aggiungi').onfocus = () => $('#aggiungi').replaceChildren(new Option('Aggiungi…', ''), ...generi().map(g => new Option(g, g)));
$('#aggiungi').onchange = e => {
  const g = e.target.value;
  e.target.blur(); e.target.value = '';
  if (g.startsWith('ondata ')) return aggiungiOndata(g.slice(7));
  s.metti = g || null;
  if (s.metti) messaggio(`Tocca la carta dove mettere: ${g}`);
};
$('#strati').append(...Object.keys(s.strati).map(k => crea('label', {}, crea('input', { type: 'checkbox', checked: s.strati[k], onchange: e => { s.strati[k] = e.target.checked; ridisegna(); } }), ` ${k}`)));
addEventListener('resize', () => { misura(); ridisegna(); });
addEventListener('keydown', e => {
  if (/INPUT|TEXTAREA|SELECT/.test(document.activeElement.tagName)) return;
  if ((e.metaKey || e.ctrlKey) && e.key === 'z') { e.preventDefault(); annulla(); }
  else if (e.key === 'Delete' || e.key === 'Backspace') togli();
});

window.lab = { s, vista }; // per le prove
await avvia();
for (const [id, lista] of [['navi', s.elenco.navi], ['aerei', s.elenco.aerei], ['edifici', s.elenco.edifici], ['armi', s.elenco.armi]])
  document.body.append(crea('datalist', { id }, ...lista.map(x => crea('option', { value: x }))));

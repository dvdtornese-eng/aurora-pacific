// Controllo delle regressioni visive: le foto di un giro (uscite/) contro quelle approvate (riferimenti/).
//
//   node confronta.mjs --uscite <cartella> --riferimenti <cartella> [--approva [--tappe menu,volo]] [--nuove-vietate]
//                      [--solo progetto/piattaforma/formato,…] [--rapporto <cartella>] [--soglie <file>]
//
// Codici di uscita: 0 tutto bene, 1 difetti trovati, 2 non ha potuto lavorare.
import { readFileSync, writeFileSync, readdirSync, statSync, existsSync, mkdirSync, copyFileSync } from 'node:fs';
import { join, dirname, basename, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';
import { leggi, scrivi } from './png.mjs';
import { generaRapporto } from './rapporto-html.mjs';

const QUI = dirname(fileURLToPath(import.meta.url));
const SOGLIE_PREDEFINITE = join(QUI, 'soglie.json');
const YIQ_MASSIMO = 35215; // distanza fra bianco e nero
const RUMORE = 5; // sotto questa distanza (circa 3 livelli di luminosità) due punti sono lo stesso
const CAMPI_ECCEZIONE = ['progetto', 'piattaforma', 'formato', 'tappa'];
const NOME_SICURO = /^[\w-][\w. -]*$/;

// ---------------------------------------------------------------- soglie

export function caricaSoglie(percorso = SOGLIE_PREDEFINITE) {
  const s = JSON.parse(readFileSync(percorso, 'utf8'));
  const note = { ...s.sanita, ...s.predefinite };
  if (!s.sanita || !s.predefinite) throw new Error('soglie.json: servono «sanita» e «predefinite»');
  for (const [k, v] of Object.entries(note))
    if (!Number.isFinite(v)) throw new Error(`soglie.json: «${k}» non è un numero`);
  for (const [i, e] of (s.eccezioni ?? []).entries()) {
    const dove = `soglie.json, eccezione ${i + 1}`;
    if (!String(e['perché'] ?? e.perche ?? '').trim()) throw new Error(`${dove}: manca il «perché»`);
    for (const k of Object.keys(e))
      if (![...CAMPI_ECCEZIONE, 'perché', 'perche', 'soglie'].includes(k)) throw new Error(`${dove}: campo «${k}» sconosciuto`);
    if (!e.soglie || !Object.keys(e.soglie).length) throw new Error(`${dove}: mancano le soglie`);
    for (const [k, v] of Object.entries(e.soglie))
      if (!(k in note) || !Number.isFinite(v)) throw new Error(`${dove}: soglia «${k}» sconosciuta o non numerica`);
  }
  return s;
}

// Predefinite più le eccezioni che combaciano (un campo assente o "*" vale per tutti), nell'ordine del file.
export function soglieDi(soglie, chi) {
  const r = { ...soglie.sanita, ...soglie.predefinite, perche: [] };
  for (const e of soglie.eccezioni ?? []) {
    if (!CAMPI_ECCEZIONE.every((k) => e[k] === undefined || e[k] === '*' || e[k] === chi[k])) continue;
    Object.assign(r, e.soglie);
    r.perche.push(e['perché'] ?? e.perche);
  }
  return r;
}

// ---------------------------------------------------------------- foto sana

// Restituisce il motivo per cui la foto è rotta, oppure null.
export function controllaSanita(img, finestra, s) {
  const { larghezza: l, altezza: a, dati } = img;
  if (!Array.isArray(finestra) || finestra.length !== 2) return 'il rapporto non dichiara la finestra';
  if (l !== finestra[0] || a !== finestra[1])
    return `dimensione ${l}x${a}, ma la finestra dichiarata è ${finestra[0]}x${finestra[1]}`;
  const n = l * a;
  const h = [new Uint32Array(256), new Uint32Array(256), new Uint32Array(256), new Uint32Array(256)];
  for (let q = 0; q < n * 4; q += 4) {
    const alfa = dati[q + 3] / 255;
    const r = (dati[q] * alfa + 0.5) | 0, g = (dati[q + 1] * alfa + 0.5) | 0, b = (dati[q + 2] * alfa + 0.5) | 0;
    h[0][r]++; h[1][g]++; h[2][b]++;
    h[3][(77 * r + 150 * g + 29 * b) >> 8]++;
  }
  const percentile = (isto, p) => {
    let somma = 0;
    for (let v = 0; v < 256; v++) if ((somma += isto[v]) >= n * p) return v;
    return 255;
  };
  let scuri = 0;
  for (let v = 0; v < s.lumaNera; v++) scuri += h[3][v];
  if (scuri / n >= s.quotaNera) return 'schermo nero';
  const mediana = [0, 1, 2].map((c) => percentile(h[c], 0.5));
  if ([0, 1, 2].every((c) => percentile(h[c], 0.9999) - percentile(h[c], 0.0001) <= s.scartoTinta))
    return 'un colore solo';
  let vicini = 0;
  for (let q = 0; q < n * 4; q += 4) {
    if (Math.abs(dati[q] - mediana[0]) <= s.scartoUniforme && Math.abs(dati[q + 1] - mediana[1]) <= s.scartoUniforme &&
        Math.abs(dati[q + 2] - mediana[2]) <= s.scartoUniforme) vicini++;
  }
  if (vicini / n >= s.quotaUniforme) return `quasi tutta uguale (${percento(vicini / n)} dello stesso colore)`;
  const contrasto = percentile(h[3], 0.98) - percentile(h[3], 0.02);
  if (contrasto < s.contrastoMinimo) return `sbiadita: contrasto ${contrasto} su 255`;
  return null;
}

const num = (x, cifre) => x.toFixed(cifre).replace('.', ',');
const percento = (x) => `${num(x * 100, x < 0.1 ? 2 : 1)}%`;

// ---------------------------------------------------------------- confronto

function inYiq(img) {
  const n = img.larghezza * img.altezza;
  const y = new Float32Array(n), i = new Float32Array(n), q = new Float32Array(n);
  const d = img.dati;
  for (let k = 0, p = 0; k < n; k++, p += 4) {
    const alfa = d[p + 3] / 255;
    const r = d[p] * alfa, g = d[p + 1] * alfa, b = d[p + 2] * alfa;
    y[k] = r * 0.29889531 + g * 0.58662247 + b * 0.11448223;
    i[k] = r * 0.59597799 - g * 0.2741761 - b * 0.32180189;
    q[k] = r * 0.21147017 - g * 0.52261711 + b * 0.31114694;
  }
  return [y, i, q];
}

const PESI = [0.5053, 0.299, 0.1957];

// Quanto il punto k di «a» esce dai valori che «b» ha nei 3x3 punti attorno (0 = solo un bordo spostato).
function fuoriDaiVicini(a, b, k, x0, x1, y0, y1, l) {
  let distanza = 0;
  for (let c = 0; c < 3; c++) {
    const piano = b[c];
    const v = a[c][k];
    let min = v + 1e6, max = v - 1e6;
    for (let q = y0; q <= y1; q += l) {
      for (let p = q + x0; p <= q + x1; p++) {
        const w = piano[p];
        if (w < min) min = w;
        if (w > max) max = w;
      }
    }
    const fuori = v < min ? min - v : v > max ? v - max : 0;
    distanza += PESI[c] * fuori * fuori;
  }
  return distanza;
}

// Distanza fra le medie dei 3x3 punti attorno: un filo di 1 punto spalmato su due conserva la media,
// un oggetto sparito no.
function distanzaMedie(a, b, k, x, riga, l, altezza) {
  let distanza = 0;
  for (let c = 0; c < 3; c++) {
    let somma = 0, quanti = 0;
    for (let dy = riga > 0 ? -1 : 0; dy <= (riga < altezza - 1 ? 1 : 0); dy++) {
      for (let dx = x > 0 ? -1 : 0; dx <= (x < l - 1 ? 1 : 0); dx++) {
        somma += a[c][k + dy * l + dx] - b[c][k + dy * l + dx];
        quanti++;
      }
    }
    distanza += PESI[c] * (somma / quanti) ** 2;
  }
  return distanza;
}

// Due immagini della stessa dimensione. Restituisce misure, riquadri cambiati e la mappa dei punti diversi.
export function confrontaImmagini(prima, dopo, s) {
  const { larghezza: l, altezza: a } = prima;
  const n = l * a;
  const A = inYiq(prima), B = inYiq(dopo);
  const limite = YIQ_MASSIMO * s.tolleranzaPunto ** 2;

  // Le somme si fanno per celle di mezzo riquadro: i riquadri (2x2 celle) si sovrappongono a metà.
  const cella = Math.max(4, s.latoRiquadro >> 1);
  const cx = Math.ceil(l / cella), cy = Math.ceil(a / cella);
  const somme = Array.from({ length: 7 }, () => new Float64Array(cx * cy)); // punti, diversi, a, b, aa, bb, ab
  const [nPunti, nDiversi, sa, sb, saa, sbb, sab] = somme;
  const diversi = new Uint8Array(n);
  let totale = 0;
  const media = [0, 0, 0];

  for (let riga = 0, k = 0; riga < a; riga++) {
    const base = Math.floor(riga / cella) * cx;
    for (let x = 0; x < l; x++, k++) {
      const c = base + ((x / cella) | 0);
      const ya = A[0][k];
      let yb = B[0][k];
      const dy = ya - yb, di = A[1][k] - B[1][k], dq = A[2][k] - B[2][k];
      media[0] -= dy; media[1] -= di; media[2] -= dq;
      const distanza = PESI[0] * dy * dy + PESI[1] * di * di + PESI[2] * dq * dq;
      if (distanza > RUMORE) {
        // Un bordo spostato di poco non deve pesare sulla struttura (SSIM): lì vale il punto di prima.
        const medie = distanzaMedie(A, B, k, x, riga, l, a);
        if (medie <= RUMORE) yb = ya;
        else {
          // Inizio e fine (scostamenti) della finestra 3x3, senza uscire dai margini.
          const x0 = x > 0 ? -1 : 0, x1 = x < l - 1 ? 1 : 0;
          const y0 = k - (riga > 0 ? l : 0), y1 = k + (riga < a - 1 ? l : 0);
          let bordo = fuoriDaiVicini(A, B, k, x0, x1, y0, y1, l); // nei due versi: vale il peggiore
          if (bordo <= limite) bordo = Math.max(bordo, fuoriDaiVicini(B, A, k, x0, x1, y0, y1, l));
          if (bordo <= RUMORE) yb = ya;
          else if (distanza > limite && medie > limite && bordo > limite) {
            diversi[k] = 1;
            totale++;
            nDiversi[c]++;
          }
        }
      }
      nPunti[c]++;
      sa[c] += ya; sb[c] += yb; saa[c] += ya * ya; sbb[c] += yb * yb; sab[c] += ya * yb;
    }
  }

  const C1 = (0.01 * 255) ** 2, C2 = (0.03 * 255) ** 2;
  const riquadri = [];
  let peggiorQuota = 0, ssimMinimo = 1, ssimSomma = 0, contati = 0;
  for (let j = 0; j < Math.max(1, cy - 1); j++) {
    for (let i = 0; i < Math.max(1, cx - 1); i++) {
      const t = [0, 0, 0, 0, 0, 0, 0];
      for (let v = j; v < Math.min(j + 2, cy); v++)
        for (let u = i; u < Math.min(i + 2, cx); u++)
          for (let m = 0; m < 7; m++) t[m] += somme[m][v * cx + u];
      const [np, nd, ta, tb, taa, tbb, tab] = t;
      const ma = ta / np, mb = tb / np;
      const va = Math.max(0, taa / np - ma * ma), vb = Math.max(0, tbb / np - mb * mb), cov = tab / np - ma * mb;
      const ssim = ((2 * ma * mb + C1) * (2 * cov + C2)) / ((ma * ma + mb * mb + C1) * (va + vb + C2));
      // La quota si calcola sul riquadro intero: le strisce strette al margine non devono pesare di più.
      const quota = nd / Math.max(np, (cella * cella * 4) / 2);
      peggiorQuota = Math.max(peggiorQuota, quota);
      ssimMinimo = Math.min(ssimMinimo, ssim);
      ssimSomma += ssim;
      contati++;
      if (quota > s.quotaRiquadro || ssim < s.ssimMinimo)
        riquadri.push({ x: i * cella, y: j * cella, l: Math.min(l - i * cella, cella * 2), a: Math.min(a - j * cella, cella * 2), quota, ssim });
    }
  }

  const misure = {
    quota: totale / n,
    peggiorRiquadro: peggiorQuota,
    ssimMedio: ssimSomma / contati,
    ssimMinimo,
    scartoLuma: media[0] / n,
    scartoCroma: Math.hypot(media[1] / n, media[2] / n),
  };
  const motivi = [];
  if (misure.quota > s.quotaIntera) motivi.push(`${percento(misure.quota)} dei punti è diverso`);
  const perQuota = riquadri.filter((r) => r.quota > s.quotaRiquadro).length;
  if (perQuota) motivi.push(`${perQuota} riquadri cambiati (il peggiore al ${percento(misure.peggiorRiquadro)})`);
  if (riquadri.some((r) => r.ssim < s.ssimMinimo)) motivi.push(`struttura diversa (SSIM minimo ${num(misure.ssimMinimo, 2)})`);
  if (Math.abs(misure.scartoLuma) > s.scartoLuma)
    motivi.push(`luminosità di tutta la scena ${misure.scartoLuma > 0 ? '+' : ''}${num(misure.scartoLuma, 1)}`);
  if (misure.scartoCroma > s.scartoCroma) motivi.push(`deriva di colore ${num(misure.scartoCroma, 1)}`);
  return { misure, riquadri, diversi, motivi };
}

// Mappa delle differenze: la foto nuova sbiadita in grigio, i punti cambiati in rosso.
function mappa(dopo, diversi) {
  const dati = new Uint8Array(dopo.dati.length);
  for (let k = 0; k < diversi.length; k++) {
    const p = k * 4;
    const g = 150 + ((77 * dopo.dati[p] + 150 * dopo.dati[p + 1] + 29 * dopo.dati[p + 2]) >> 8) * 0.38;
    dati[p] = diversi[k] ? 230 : g;
    dati[p + 1] = diversi[k] ? 20 : g;
    dati[p + 2] = diversi[k] ? 60 : g;
    dati[p + 3] = 255;
  }
  return { larghezza: dopo.larghezza, altezza: dopo.altezza, dati };
}

// ---------------------------------------------------------------- un giro intero

const sottocartelle = (d) =>
  existsSync(d) ? readdirSync(d, { withFileTypes: true }).filter((e) => e.isDirectory()).map((e) => e.name).sort() : [];

const terne = (radice) =>
  sottocartelle(radice).flatMap((p) =>
    sottocartelle(join(radice, p)).flatMap((pl) => sottocartelle(join(radice, p, pl)).map((f) => [p, pl, f])));

export function confronta({ uscite, riferimenti, approva = false, tappe = '', nuoveVietate = false, solo = '', rapporto = null, soglie = SOGLIE_PREDEFINITE }) {
  if (!uscite || !riferimenti) throw new Error('Servono --uscite e --riferimenti');
  if (!existsSync(uscite) || !statSync(uscite).isDirectory()) throw new Error(`La cartella delle uscite non esiste: ${uscite}`);
  const s = caricaSoglie(soglie);
  // «solo» può essere un elenco con virgole; * vale per qualunque nome
  const filtri = solo.split(',').filter(Boolean).map((f) => f.split('/').filter(Boolean));
  const scelto = (t) => !filtri.length || filtri.some((f) => f.every((v, i) => v === '*' || v === t[i]));

  const foto = [];
  const problemi = []; // { testo, grave }: grave = non si è potuto lavorare
  let dichiarate = 0;
  let esentate = 0; // tappe che il piano ha escluso dalle foto con «foto»: false
  const fatti = new Set();
  const piattaforme = new Set();

  for (const terna of terne(uscite).filter(scelto)) {
    const [progetto, piattaforma, formato] = terna;
    const chiave = terna.join('/');
    const cartella = join(uscite, ...terna);
    piattaforme.add(`${progetto}/${piattaforma}`);
    let r;
    try {
      r = JSON.parse(readFileSync(join(cartella, 'rapporto.json'), 'utf8'));
      if (!Array.isArray(r.tappe)) throw new Error('manca l’elenco delle tappe');
    } catch (e) {
      problemi.push({ testo: `${chiave}: rapporto.json mancante o illeggibile (${e.message})`, grave: true });
      continue;
    }
    fatti.add(chiave);
    if (r.finito !== true) problemi.push({ testo: `${chiave}: il giro non è arrivato in fondo (finito: false)`, grave: false });

    const viste = new Set();
    for (const tappa of r.tappe) {
      const nome = String(tappa?.nome ?? '');
      if (!NOME_SICURO.test(nome) || viste.has(nome)) {
        problemi.push({ testo: `${chiave}: tappa con nome vuoto, doppio o non ammesso «${nome}»`, grave: true });
        continue;
      }
      if (tappa.senza_foto === true) esentate++;
      if (!tappa.foto) continue;
      viste.add(nome);
      dichiarate++;
      const voce = { progetto, piattaforma, formato, tappa: nome, esito: '', motivi: [], misure: null, riquadri: [] };
      foto.push(voce);
      const nuova = join(cartella, basename(String(tappa.foto)));
      const rif = join(riferimenti, ...terna, `${nome}.png`);
      const s1 = soglieDi(s, voce);
      voce.eccezioni = s1.perche;
      if (existsSync(rif)) voce.riferimento = rif;

      if (!existsSync(nuova)) {
        voce.esito = voce.riferimento ? 'mancante' : 'rotta';
        voce.motivi = ['la foto dichiarata non c’è'];
        continue;
      }
      voce.nuova = nuova;
      let img;
      try {
        img = leggi(nuova);
        const guasto = controllaSanita(img, r.dispositivo?.finestra, s1);
        if (guasto) throw new Error(guasto);
      } catch (e) {
        voce.esito = 'rotta';
        voce.motivi = [e.message];
        continue;
      }
      voce.larghezza = img.larghezza;
      voce.altezza = img.altezza;
      if (!voce.riferimento) {
        voce.esito = 'nuova';
        voce.motivi = ['non ha ancora un riferimento'];
        continue;
      }
      if (readFileSync(rif).equals(readFileSync(nuova))) {
        voce.esito = 'uguale';
        continue;
      }
      let prima;
      try {
        prima = leggi(rif);
      } catch (e) {
        voce.esito = 'cambiata';
        voce.motivi = [`riferimento rovinato: ${e.message}`];
        delete voce.riferimento;
        continue;
      }
      if (prima.larghezza !== img.larghezza || prima.altezza !== img.altezza) {
        voce.esito = 'cambiata';
        voce.motivi = [`il riferimento è ${prima.larghezza}x${prima.altezza}`];
        continue;
      }
      const c = confrontaImmagini(prima, img, s1);
      voce.misure = c.misure;
      voce.riquadri = c.riquadri;
      voce.motivi = c.motivi;
      voce.esito = c.motivi.length ? 'cambiata' : 'uguale';
      if (rapporto && c.diversi.includes(1))
        voce.mappa = salva(rapporto, voce, 'differenze', (d) => scrivi(d, mappa(img, c.diversi)));
    }
  }

  // Riferimenti senza foto, anche quando è saltato un intero formato di una piattaforma provata.
  for (const terna of terne(riferimenti).filter(scelto)) {
    const [progetto, piattaforma, formato] = terna;
    if (!piattaforme.has(`${progetto}/${piattaforma}`)) continue;
    for (const file of readdirSync(join(riferimenti, ...terna)).filter((f) => f.endsWith('.png')).sort()) {
      const tappa = file.slice(0, -4);
      if (foto.some((v) => v.progetto === progetto && v.piattaforma === piattaforma && v.formato === formato && v.tappa === tappa)) continue;
      foto.push({
        progetto, piattaforma, formato, tappa, esito: 'mancante', misure: null, riquadri: [], eccezioni: [],
        motivi: [fatti.has(terna.join('/')) ? 'il rapporto non ha più questa tappa' : 'il formato non ha girato'],
        riferimento: join(riferimenti, ...terna, file),
      });
    }
  }

  // Le copie per la pagina si fanno prima di approvare, così «prima» resta il vecchio riferimento.
  if (rapporto) {
    for (const v of foto) {
      for (const tipo of ['riferimento', 'nuova']) {
        if (v[tipo]) v[`${tipo}Copia`] = salva(rapporto, v, tipo, (d) => copyFileSync(v[tipo], d));
      }
    }
  }

  const approvate = [];
  if (approva) {
    for (const v of foto) {
      if (v.esito !== 'nuova' && v.esito !== 'cambiata') continue;
      if (tappe && !tappe.split(',').includes(v.tappa)) continue;   // chi ha guardato solo il menu non approva anche il volo
      const rif = join(riferimenti, v.progetto, v.piattaforma, v.formato, `${v.tappa}.png`);
      const prima = existsSync(rif);
      mkdirSync(dirname(rif), { recursive: true });
      copyFileSync(v.nuova, rif);
      approvate.push(`${v.progetto}/${v.piattaforma}/${v.formato}/${v.tappa}.png (${prima ? 'aggiornata' : 'aggiunta'})`);
    }
  }

  const conteggi = { uguale: 0, cambiata: 0, nuova: 0, mancante: 0, rotta: 0 };
  for (const v of foto) conteggi[v.esito]++;
  const falliti = approva ? ['mancante', 'rotta'] : ['cambiata', 'mancante', 'rotta', ...(nuoveVietate ? ['nuova'] : [])];
  let codice = falliti.some((e) => conteggi[e]) || problemi.length ? 1 : 0;
  if (!dichiarate && esentate) console.log(`Nessuna foto: il piano le ha escluse in tutte le ${esentate} tappe`);
  else if (!dichiarate) problemi.push({ testo: 'Nessuna foto da controllare', grave: true });
  if (problemi.some((p) => p.grave)) codice = 2;

  const risultato = { codice, conteggi, foto, problemi: problemi.map((p) => p.testo), approvate, approva };
  if (rapporto) generaRapporto(risultato, rapporto);
  return risultato;
}

// Mette un file nella cartella foto/ del resoconto e ne restituisce il percorso relativo.
function salva(rapporto, v, tipo, scriviIn) {
  const relativo = ['foto', v.progetto, v.piattaforma, v.formato, `${v.tappa}-${tipo}.png`].join('/');
  const destinazione = join(rapporto, relativo);
  mkdirSync(dirname(destinazione), { recursive: true });
  scriviIn(destinazione);
  return relativo;
}

// ---------------------------------------------------------------- riga di comando

function principale() {
  const { values: o } = parseArgs({
    options: {
      uscite: { type: 'string' }, riferimenti: { type: 'string' }, rapporto: { type: 'string' },
      solo: { type: 'string' }, tappe: { type: 'string' }, soglie: { type: 'string' },
      approva: { type: 'boolean' }, 'nuove-vietate': { type: 'boolean' },
    },
  });
  const r = confronta({ ...o, nuoveVietate: o['nuove-vietate'] });
  for (const p of r.problemi) console.log(`PROBLEMA  ${p}`);
  for (const v of r.foto) {
    if (v.esito === 'uguale') continue;
    console.log(`${v.esito.toUpperCase().padEnd(9)} ${v.progetto}/${v.piattaforma}/${v.formato}/${v.tappa}: ${v.motivi.join('; ')}`);
  }
  for (const a of r.approvate) console.log(`APPROVATA ${a}`);
  if (r.approva && !r.approvate.length) console.log('Nessun riferimento da cambiare.');
  console.log(`Foto: ${Object.entries(r.conteggi).map(([k, v]) => `${k} ${v}`).join(', ')} → codice ${r.codice}`);
  if (o.rapporto) console.log(`Pagina: ${join(o.rapporto, 'index.html')}`);
  return r.codice;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    process.exitCode = principale();
  } catch (e) {
    console.error(`Non ho potuto lavorare: ${e.message}`);
    process.exitCode = 2;
  }
}

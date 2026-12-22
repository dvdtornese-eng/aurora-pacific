// La pagina del resoconto: un solo index.html (stile e codice dentro, nessuna risorsa esterna),
// con le foto accanto nella cartella foto/. La scrive confronta.mjs; si può rigenerare dopo,
// quando arrivano gli altri esiti:  node rapporto-html.mjs <cartella del resoconto>
import { readFileSync, writeFileSync, existsSync, mkdirSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ALTRI = [['esito-controlli.json', 'Controlli'], ['esito-prove.json', 'Prove'], ['esito-prestazioni.json', 'Prestazioni']];
const ORDINE = { rotta: 0, mancante: 1, cambiata: 2, nuova: 3, uguale: 4 };

const sicuro = (t) => String(t ?? '').replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);
const indirizzo = (p) => p.split('/').map(encodeURIComponent).join('/');
const num = (x, cifre = 2) => x.toFixed(cifre).replace('.', ',');
const bollo = (esito) => {
  const colore = { uguale: 'v', verde: 'v', cambiata: 'r', mancante: 'r', rotta: 'r', rosso: 'r', nuova: 'g' }[esito] ?? 'g';
  return `<span class="bollo ${colore}">${sicuro(esito)}</span>`;
};

function leggiEsito(cartella, file, nome) {
  const vuoto = { titolo: nome, esito: 'non verificato', righe: [] };
  const p = join(cartella, file);
  if (!existsSync(p)) return vuoto;
  try {
    const e = JSON.parse(readFileSync(p, 'utf8'));
    const esito = ['verde', 'rosso'].includes(e.esito) ? e.esito : 'non verificato';
    return { titolo: e.titolo || nome, esito, righe: Array.isArray(e.righe) ? e.righe : [] };
  } catch (err) {
    return { ...vuoto, righe: [{ nome: file, esito: 'non verificato', dettaglio: `file illeggibile: ${err.message}` }] };
  }
}

function tabella(e) {
  const righe = e.righe.map((r) => `<tr><td>${sicuro(r?.nome)}</td><td>${bollo(r?.esito ?? 'non verificato')}</td><td>${sicuro(r?.dettaglio)}</td></tr>`).join('');
  return `<section class="scheda"><h2>${sicuro(e.titolo)} ${bollo(e.esito)}</h2>${
    righe ? `<div class="scorre"><table><thead><tr><th>Cosa</th><th>Esito</th><th>Dettaglio</th></tr></thead><tbody>${righe}</tbody></table></div>`
      : '<p class="piano">non verificato</p>'}</section>`;
}

// I riquadri si sovrappongono a metà: quelli che si toccano diventano un rettangolo solo.
function unisci(lista) {
  const zone = lista.map(({ x, y, l, a }) => ({ x, y, x2: x + l, y2: y + a }));
  for (let i = 0; i < zone.length; i++) {
    for (let j = i + 1; j < zone.length; j++) {
      const p = zone[i], q = zone[j];
      if (p.x > q.x2 || q.x > p.x2 || p.y > q.y2 || q.y > p.y2) continue;
      zone[i] = { x: Math.min(p.x, q.x), y: Math.min(p.y, q.y), x2: Math.max(p.x2, q.x2), y2: Math.max(p.y2, q.y2) };
      zone.splice(j, 1);
      j = i; // il rettangolo è cresciuto: si ricontrollano tutti
    }
  }
  return zone.map((z) => ({ x: z.x, y: z.y, l: z.x2 - z.x, a: z.y2 - z.y }));
}

function riquadri(v) {
  return unisci(v.riquadri ?? []).map((r) =>
    `<i style="left:${(r.x / v.larghezza) * 100}%;top:${(r.y / v.altezza) * 100}%;width:${(r.l / v.larghezza) * 100}%;height:${(r.a / v.altezza) * 100}%"></i>`).join('');
}

function figura(file, titolo, sopra = '') {
  if (!file) return `<figure><figcaption>${titolo}</figcaption><p class="vuota">non c’è</p></figure>`;
  return `<figure><figcaption>${titolo}</figcaption><a class="tela" href="${indirizzo(file)}"><img loading="lazy" src="${indirizzo(file)}" alt="${titolo}">${sopra}</a></figure>`;
}

function scheda(v) {
  const m = v.misure;
  const misure = m ? `<dl>${[
    ['punti diversi', `${num(m.quota * 100)}%`], ['riquadro peggiore', `${num(m.peggiorRiquadro * 100, 1)}%`],
    ['SSIM medio', num(m.ssimMedio, 3)], ['SSIM minimo', num(m.ssimMinimo)],
    ['luminosità', `${m.scartoLuma > 0 ? '+' : ''}${num(m.scartoLuma, 1)}`], ['colore', num(m.scartoCroma, 1)],
  ].map(([k, x]) => `<div><dt>${k}</dt><dd>${x}</dd></div>`).join('')}</dl>` : '';
  const due = v.riferimentoCopia && v.nuovaCopia;
  const scorri = due && v.esito !== 'uguale' ? `<details class="scorri"><summary>Confronta a scorrimento</summary>
<div class="prima-dopo"><img loading="lazy" src="${indirizzo(v.nuovaCopia)}" alt="nuova"><img loading="lazy" class="sopra" src="${indirizzo(v.riferimentoCopia)}" alt="riferimento"><b></b></div>
<input type="range" min="0" max="100" value="50" aria-label="Scorri fra riferimento e nuova"><p class="piano">A sinistra il riferimento, a destra la nuova.</p></details>` : '';
  const tre = v.esito === 'uguale' && !v.mappa
    ? figura(v.nuovaCopia, 'nuova (uguale al riferimento)')
    : figura(v.riferimentoCopia, 'riferimento') + figura(v.nuovaCopia, 'nuova', riquadri(v)) +
      (v.mappa ? figura(v.mappa, 'differenze', riquadri(v)) : '');
  return `<article class="scheda" data-esito="${v.esito}">
<h3>${sicuro(v.tappa)} ${bollo(v.esito)}</h3>
<p class="dove">${sicuro(`${v.progetto} · ${v.piattaforma} · ${v.formato}`)}</p>
${v.motivi.length ? `<p>${sicuro(v.motivi.join('; '))}</p>` : ''}
${(v.eccezioni ?? []).map((e) => `<p class="piano">Soglia particolare: ${sicuro(e)}</p>`).join('')}
<div class="foto">${tre}</div>${misure}${scorri}</article>`;
}

const STILE = `
:root{color-scheme:light dark;--fondo:#f4f5f7;--carta:#fff;--testo:#1c2330;--piano:#5d6778;--riga:#dde1e8;--v:#17734a;--r:#b4232f;--g:#8a5a00}
@media (prefers-color-scheme:dark){:root{--fondo:#10141b;--carta:#181e28;--testo:#e7ebf2;--piano:#9aa5b8;--riga:#2a3342;--v:#55c795;--r:#ff7b85;--g:#e6b450}}
*{box-sizing:border-box}
body{margin:0;background:var(--fondo);color:var(--testo);font:15px/1.5 system-ui,-apple-system,"Segoe UI",sans-serif}
main{max-width:1200px;margin:0 auto;padding:16px}
h1{font-size:1.5rem;margin:0 0 4px}h2{font-size:1.15rem;margin:0 0 10px}h3{font-size:1.05rem;margin:0}
.scheda{background:var(--carta);border:1px solid var(--riga);border-radius:12px;padding:14px;margin:0 0 14px;min-width:0}
.verdetto{border-left:6px solid var(--v)}.verdetto.r{border-left-color:var(--r)}.verdetto.g{border-left-color:var(--g)}
.numeri{display:grid;grid-template-columns:repeat(auto-fit,minmax(90px,1fr));gap:8px;margin-top:12px}
.numeri div{border:1px solid var(--riga);border-radius:8px;padding:8px;text-align:center}.numeri b{display:block;font-size:1.5rem}
.bollo{display:inline-block;font-size:.75rem;font-weight:600;border:1px solid;border-radius:99px;padding:0 8px;vertical-align:middle;white-space:nowrap}
.bollo.v{color:var(--v)}.bollo.r{color:var(--r)}.bollo.g{color:var(--g)}
.piano,.dove{color:var(--piano);margin:4px 0}
.foto{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,300px),1fr));gap:10px;margin-top:10px;align-items:start}
figure{margin:0;min-width:0}figcaption{color:var(--piano);font-size:.85rem}
img{display:block;width:100%;height:auto}
.tela{display:block;position:relative;max-width:520px}
.foto figure:only-child .tela{max-width:360px}
.tela i{position:absolute;outline:1.5px solid #ff2d55;background:#ff2d5518}
.vuota{border:1px dashed var(--riga);border-radius:8px;padding:24px;text-align:center;color:var(--piano);margin:0}
dl{display:flex;flex-wrap:wrap;gap:4px 18px;margin:10px 0 0;font-size:.85rem}dl div{display:flex;gap:6px}dt{color:var(--piano)}dd{margin:0;font-variant-numeric:tabular-nums}
details{margin-top:10px}summary{cursor:pointer;min-height:32px}
.scorri{max-width:720px}
.prima-dopo{position:relative;--x:50%}
.prima-dopo .sopra{position:absolute;inset:0;clip-path:inset(0 calc(100% - var(--x)) 0 0)}
.prima-dopo b{position:absolute;top:0;bottom:0;left:var(--x);width:2px;background:#ff2d55}
input[type=range]{width:100%;height:32px}
.scorre{overflow-x:auto}table{border-collapse:collapse;width:100%;font-size:.9rem}
th,td{text-align:left;padding:6px 8px;border-bottom:1px solid var(--riga);vertical-align:top;overflow-wrap:anywhere}
label{display:inline-flex;gap:8px;align-items:center;min-height:40px;cursor:pointer}
.solo article[data-esito=uguale]{display:none}
`;

const CODICE = `
document.getElementById('solo')?.addEventListener('change', (e) => document.body.classList.toggle('solo', e.target.checked));
for (const r of document.querySelectorAll('.scorri input'))
  r.addEventListener('input', () => r.previousElementSibling.style.setProperty('--x', r.value + '%'));
`;

export function pagina(dati, altri) {
  const c = dati.conteggi;
  const rosso = dati.codice !== 0 || altri.some((e) => e.esito === 'rosso');
  const mancano = altri.some((e) => e.esito === 'non verificato');
  const verdetto = rosso ? 'C’è qualcosa da guardare'
    : c.nuova ? 'Nessun difetto, ma ci sono foto da approvare' : mancano ? 'Le foto sono a posto' : 'Tutto a posto';
  const foto = [...dati.foto].sort((a, b) => ORDINE[a.esito] - ORDINE[b.esito]);
  return `<!doctype html>
<html lang="it"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Resoconto del collaudo</title><style>${STILE}</style></head><body><main>
<header class="scheda verdetto ${rosso ? 'r' : c.nuova || mancano ? 'g' : ''}">
<h1>${verdetto}</h1>
<p class="piano">Foto: ${dati.codice === 0 ? 'nessun difetto' : dati.codice === 2 ? 'il confronto non ha potuto lavorare del tutto' : 'difetti trovati'}${
  altri.filter((e) => e.esito !== 'verde').map((e) => ` · ${sicuro(e.titolo)}: ${e.esito}`).join('')}</p>
<div class="numeri">${Object.entries(c).map(([k, v]) => `<div><b>${v}</b>${k}</div>`).join('')}</div>
${dati.problemi.map((p) => `<p>${bollo('rosso')} ${sicuro(p)}</p>`).join('')}
${dati.approvate?.length ? `<p>Riferimenti cambiati ora: ${dati.approvate.map(sicuro).join(', ')}</p>` : ''}
</header>
${altri.map(tabella).join('\n')}
<h2>Foto</h2>
<label><input type="checkbox" id="solo"> solo cambiate (nasconde le uguali)</label>
${foto.map(scheda).join('\n') || '<p class="piano">non verificato: nessuna foto</p>'}
</main><script>${CODICE}</script></body></html>
`;
}

export function generaRapporto(risultato, cartella) {
  mkdirSync(cartella, { recursive: true });
  // Nel file di dati restano solo percorsi relativi alla cartella del resoconto.
  const foto = risultato.foto.map(({ riferimento, nuova, ...v }) => v);
  const esito = {
    titolo: 'Foto',
    esito: risultato.codice === 0 ? 'verde' : risultato.codice === 1 ? 'rosso' : 'non verificato',
    righe: foto.map((v) => ({ nome: `${v.progetto}/${v.piattaforma}/${v.formato}/${v.tappa}`, esito: v.esito, dettaglio: v.motivi.join('; ') })),
  };
  const dati = { ...esito, codice: risultato.codice, conteggi: risultato.conteggi, problemi: risultato.problemi, approvate: risultato.approvate, foto };
  writeFileSync(join(cartella, 'esito-immagini.json'), JSON.stringify(dati, null, 1));
  scriviPagina(cartella, dati);
}

function scriviPagina(cartella, dati) {
  const altri = ALTRI.map(([file, nome]) => leggiEsito(cartella, file, nome));
  writeFileSync(join(cartella, 'index.html'), pagina(dati, altri));
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const cartella = process.argv[2];
    if (!cartella) throw new Error('uso: node rapporto-html.mjs <cartella del resoconto>');
    scriviPagina(cartella, JSON.parse(readFileSync(join(cartella, 'esito-immagini.json'), 'utf8')));
    console.log(`Pagina: ${join(cartella, 'index.html')}`);
  } catch (e) {
    console.error(`Non ho potuto lavorare: ${e.message}`);
    process.exitCode = 2;
  }
}

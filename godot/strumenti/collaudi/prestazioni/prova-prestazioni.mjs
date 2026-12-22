// Controprove: rapporti finti buoni e guasti. Ogni regola deve essere stata vista rossa. Uso: node prova-prestazioni.mjs
import { mkdtempSync, writeFileSync, mkdirSync, rmSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { TETTI } from './comune.mjs';

const qui = dirname(fileURLToPath(import.meta.url)), tmp = mkdtempSync(join(tmpdir(), 'prestazioni-'));
let fatte = 0, n = 0;
const errori = [];
const atteso = (nome, ok, extra = '') => { fatte++; if (!ok) errori.push(`${nome} ${extra}`); };

const buono = () => ({
	versione: 1, progetto: 'p', piattaforma: 'ios', formato: 'iphone-lato', profilo: 'mobile', finito: true,
	dispositivo: { modello: 'finto', scheda: 'x', software: false, debug: false }, avvio_ms: 1200, peso_mb: 100,
	tappe: [{ nome: 'volo', fotogrammi: 600, ms: { mediano: 16.6, p95: 17, p99: 20, peggiore: 24 }, cpu_ms: { mediano: 5, p95: 6 }, gpu_ms: { mediano: 8, p95: 9 },
		script_ms: 1, fisica_ms: 0.5, chiamate: 80, chiamate_scena: 60, chiamate_ombre: 20, chiamate_schermo: 30, triangoli: 100000, oggetti: 60, nodi: 200, nodi_orfani: 0, particelle: 100,
		memoria_mb: 100, memoria_video_mb: 150, memoria_texture_mb: 100, shader_compilati: 0 }],
	errori: [], avvisi: [],
});
function cartella(...rapporti) {
	const c = join(tmp, String(n++));
	mkdirSync(c, { recursive: true });
	rapporti.forEach((r, i) => { mkdirSync(join(c, String(i))); writeFileSync(join(c, String(i), 'rapporto.json'), typeof r === 'string' ? r : JSON.stringify(r)); });
	return c;
}
function lancia(script, args) {
	const json = join(tmp, `e${n++}.json`);
	const p = spawnSync(process.execPath, [join(qui, script), ...args, '--json', json], { encoding: 'utf8' });
	let e = null;
	try { e = JSON.parse(readFileSync(json, 'utf8')); } catch { /* codice 2: niente file */ }
	return { codice: p.status, e, rossi: e ? e.righe.filter(r => r.esito === 'rosso').map(r => `${r.nome}: ${r.dettaglio}`).join(' | ') : '' };
}
const valuta = (mod, extra = []) => { const r = buono(); mod?.(r); return lancia('valuta.mjs', ['--uscite', cartella(r), ...extra]); };

const sano = valuta();
atteso('rapporto buono', sano.codice === 0 && sano.e.esito === 'verde', JSON.stringify(sano));

// Ogni tetto, superato di poco, deve diventare rosso e nominare la voce.
const T = TETTI.profili.mobile, sopra = k => T[k].v + 1;
const guasti = {
	...Object.fromEntries(['chiamate', 'chiamate_scena', 'chiamate_ombre', 'chiamate_schermo', 'triangoli', 'oggetti', 'nodi', 'nodi_orfani', 'particelle', 'shader_compilati', 'memoria_mb', 'memoria_video_mb', 'memoria_texture_mb', 'script_ms', 'fisica_ms']
		.map(k => [k, r => { r.tappe[0][k] = sopra(k); }])),
	...Object.fromEntries(['mediano', 'p95', 'p99', 'peggiore'].map(k => [`ms_${k}`, r => { r.tappe[0].ms[k] = sopra(`ms_${k}`); }])),
	cpu_mediano_ms: r => { r.tappe[0].cpu_ms.mediano = 99; }, cpu_p95_ms: r => { r.tappe[0].cpu_ms.p95 = 99; },
	gpu_mediano_ms: r => { r.tappe[0].gpu_ms.mediano = 99; }, gpu_p95_ms: r => { r.tappe[0].gpu_ms.p95 = 99; },
	processo_mb: r => { r.tappe[0].processo_mb = sopra('processo_mb'); },
	lunghi_al_minuto: r => { r.tappe[0].lunghi = sopra('lunghi_al_minuto'); },
	avvio_ms: r => { r.avvio_ms = sopra('avvio_ms'); }, peso_mb: r => { r.peso_mb = sopra('peso_mb'); },
	'non è finito': r => { r.finito = false; }, 'errori, il primo': r => { r.errori = [{ testo: 'guasto' }]; }, 'nessuna tappa': r => { r.tappe = []; },
};
for (const [k, mod] of Object.entries(guasti)) { const x = valuta(mod); atteso(`rosso: ${k}`, x.codice === 1 && x.rossi.includes(k), `→ ${x.codice} ${x.rossi}`); }

const lento = r => { r.tappe[0].ms = { mediano: 90, p95: 99, p99: 120, peggiore: 300 }; r.avvio_ms = 60000; };
for (const [nome, disp, frase] of [['software', { software: true }, 'disegnato dal processore'], ['debug', { debug: true }, 'indicazione (build di debug)'], ['software ignoto', { software: null }, 'non si sa']]) {
	const x = valuta(r => { lento(r); Object.assign(r.dispositivo, disp); });
	atteso(`${nome}: tempi non giudicati`, x.codice === 0 && x.e.esito === 'non verificato' && x.e.righe.some(r => r.dettaglio.includes(frase)), JSON.stringify(x.rossi));
	const y = valuta(r => { Object.assign(r.dispositivo, disp); r.tappe[0].nodi_orfani = 3; });
	atteso(`${nome}: conteggi giudicati lo stesso`, y.codice === 1);
}
atteso('software: memoria del processo non giudicata', valuta(r => { r.dispositivo.software = true; r.tappe[0].processo_mb = sopra('processo_mb'); }).codice === 0);
for (const [aperte, codice] of [[false, 0], [true, 1], [undefined, 1]]) {
	atteso(`memoria video con texture_compresse ${aperte}`, valuta(r => { r.dispositivo.texture_compresse = aperte; r.tappe[0].memoria_video_mb = sopra('memoria_video_mb'); }).codice === codice);
}
for (const [piattaforma, formato, codice] of [['macos', 'iphone-lato', 0], ['macos', 'mac', 1], ['ios', 'iphone-lato', 1]]) {
	atteso(`peso troppo grande su ${piattaforma} in formato ${formato}`, valuta(r => { Object.assign(r, { piattaforma, formato }); r.peso_mb = sopra('peso_mb'); }).codice === codice);
}
const nullo = valuta(r => { r.tappe[0].memoria_video_mb = null; r.tappe[0].gpu_ms = null; });
atteso('null → non verificato', nullo.codice === 0 && nullo.e.esito === 'non verificato' && nullo.e.righe.some(r => r.esito === 'non verificato' && r.dettaglio.includes('memoria_video_mb')));
atteso('profilo sconosciuto', valuta(r => { r.profilo = 'boh'; }).e.esito === 'non verificato');
atteso('profilo forzato «minimo»', valuta(r => { r.tappe[0].particelle = 1000; }, ['--profilo', 'minimo']).codice === 1);
atteso('zero rapporti → 2', lancia('valuta.mjs', ['--uscite', cartella()]).codice === 2);
atteso('cartella assente → 2', lancia('valuta.mjs', ['--uscite', join(tmp, 'no')]).codice === 2);
atteso('rapporto illeggibile → 2', lancia('valuta.mjs', ['--uscite', cartella('{rotto')]).codice === 2);

const base = cartella(buono());
atteso('uguale alla base', valuta(null, ['--base', base]).e.esito === 'verde');
atteso('entro la tolleranza', valuta(r => { r.tappe[0].triangoli = 101000; r.tappe[0].ms.mediano = 17.1; }, ['--base', base]).codice === 0);
for (const [k, mod] of Object.entries({
	triangoli: r => { r.tappe[0].triangoli = 110000; }, chiamate: r => { r.tappe[0].chiamate = 90; },
	memoria_video_mb: r => { r.tappe[0].memoria_video_mb = 180; }, cpu_mediano_ms: r => { r.tappe[0].cpu_ms.mediano = 8; },
	avvio_ms: r => { r.avvio_ms = 3000; }, sparita: r => { r.tappe[0].nome = 'altra'; },
})) { const x = valuta(mod, ['--base', base]); atteso(`peggiorato: ${k}`, x.codice === 1 && x.rossi.includes(k), `→ ${x.rossi}`); }
atteso('altro apparecchio: tempi non confrontati', valuta(r => { r.dispositivo.modello = 'altro'; r.tappe[0].cpu_ms.mediano = 8; }, ['--base', base]).codice === 0);
atteso('base vuota → 2', valuta(null, ['--base', cartella()]).codice === 2);

const serie = (f = () => ({})) => Array.from({ length: 18 }, (_, i) => ({ minuto: i + 1, fps_mediani: 60, ms_p95: 17.5, memoria_mb: 500 + (i % 3), blocchi: 0, batteria: 90 - i, stato_termico: 'nominal', ...f(i) }));
function calore(dati) { const file = join(tmp, `s${n++}.json`); writeFileSync(file, JSON.stringify(dati)); return lancia('calore.mjs', [file]); }
const fresco = calore(serie());
atteso('calore: serie buona', fresco.codice === 0 && !fresco.rossi, fresco.rossi);
for (const [nome, f, cerca] of [
	['si scalda', i => ({ fps_mediani: i < 8 ? 60 : 45 }), 'calore: fps'], ['p95 sale', i => ({ ms_p95: 17 + i }), 'calore: p95'],
	['perde memoria', i => ({ memoria_mb: 500 + i * 6 }), 'memoria: perdita'], ['memoria oltre il tetto', () => ({ memoria_mb: 1500 }), 'memoria: picco'],
	['due blocchi in 18 minuti', i => ({ blocchi: i % 9 === 5 ? 1 : 0 }), 'fluidità: blocchi'], ['stato termico', i => ({ stato_termico: i > 14 ? 'serious' : 'fair' }), 'stato del telefono'],
]) { const x = calore(serie(f)); atteso(`calore: ${nome}`, x.codice === 1 && x.rossi.includes(cerca), `→ ${x.rossi}`); }
atteso('calore: un picco non è una perdita', calore(serie(i => (i === 9 ? { memoria_mb: 700 } : {}))).codice === 0);
atteso('calore: un blocco solo si perdona', calore(serie(i => ({ blocchi: i === 9 ? 1 : 0 }))).codice === 0);
atteso('calore: il primo minuto carica', calore(serie(i => ({ minuto: i, blocchi: i ? 0 : 9 }))).codice === 0);
atteso('calore: serie corta → non verificato', calore(serie().slice(0, 5).map(v => ({ ...v, stato_termico: null }))).codice === 2);
atteso('calore: software', calore({ software: true, serie: serie(() => ({ fps_mediani: 10 })) }).codice === 0);
atteso('calore: serie vuota → 2', calore([]).codice === 2);

// Ogni numero dei tetti ha la sua fonte o è dichiarato ipotesi, e i profili hanno le stesse voci.
const voci = Object.keys(T).join();
atteso('tetti completi', ['ultra', 'high', 'medium', 'low', 'mobile', 'minimo'].every(p => Object.keys(TETTI.profili[p] ?? {}).join() === voci && Object.values(TETTI.profili[p]).every(x => typeof x.v === 'number' && x.fonte)));

rmSync(tmp, { recursive: true, force: true });
for (const e of errori) console.log('FALLITA', e);
console.log(`${fatte - errori.length}/${fatte} controprove superate`);
process.exitCode = errori.length ? 1 : 0;

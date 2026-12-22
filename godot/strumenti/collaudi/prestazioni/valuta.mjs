// Giudica le misure di un giro di collaudo: contro i tetti di tetti.json (assoluto) e contro un giro precedente (relativo).
// Uso: node valuta.mjs --uscite <cartella> [--base <cartella>] [--json <esito-prestazioni.json>] [--profilo <nome>]
//   --profilo forza un profilo (per esempio «minimo»); senza, vale quello scritto in ogni rapporto.json.
// Campi facoltativi oltre al contratto: tappe[].lunghi (fotogrammi oltre soglia_lungo_ms), tappe[].processo_mb, peso_mb.
// Uscita: 0 nessun rosso, 1 difetti, 2 non ho potuto (zero rapporti, file illeggibile, niente di verificato).
import { readdirSync, statSync, existsSync } from 'node:fs';
import { join } from 'node:path';
import { VERDE, ROSSO, NV, TETTI, numero, leggiJson, argomenti, impossibile, concludi } from './comune.mjs';

// Per ogni gruppo: [chiave del tetto, come si legge dalla tappa]
const CONTEGGI = ['chiamate', 'chiamate_scena', 'chiamate_ombre', 'chiamate_schermo', 'triangoli', 'oggetti', 'nodi', 'nodi_orfani', 'particelle', 'shader_compilati'].map(k => [k, t => t[k]]);
const MEMORIA = [['memoria_mb', t => t.memoria_mb]], VIDEO = ['memoria_video_mb', 'memoria_texture_mb'].map(k => [k, t => t[k]]);
const TEMPI = [
	...['mediano', 'p95', 'p99', 'peggiore'].map(k => [`ms_${k}`, t => t.ms?.[k]]),
	['cpu_mediano_ms', t => t.cpu_ms?.mediano], ['cpu_p95_ms', t => t.cpu_ms?.p95],
	['gpu_mediano_ms', t => t.gpu_ms?.mediano], ['gpu_p95_ms', t => t.gpu_ms?.p95],
	['script_ms', t => t.script_ms], ['fisica_ms', t => t.fisica_ms],
];

// Peggioramento ammesso rispetto alla base: [quota, margine fisso, motivo]
const TOLLERANZE = {
	triangoli: [0.02, 0, 'conteggio stabile: a parità di scena cambia solo per il contenuto'],
	chiamate: [0.02, 2, 'conteggio stabile'], chiamate_scena: [0.02, 2, 'conteggio stabile'], chiamate_ombre: [0.02, 2, 'conteggio stabile'],
	chiamate_schermo: [0.02, 2, 'conteggio stabile'], oggetti: [0.02, 2, 'conteggio stabile'], nodi: [0.02, 2, 'conteggio stabile'],
	nodi_orfani: [0, 0, 'nessun orfano in più'], shader_compilati: [0, 0, 'nessuna compilazione in più'],
	particelle: [0.15, 20, 'dipendono dal caso e dall\'istante della misura'],
	memoria_mb: [0.10, 5, 'allocatore e cache oscillano'], processo_mb: [0.10, 30, 'il sistema oscilla'],
	memoria_video_mb: [0.05, 4, 'quasi fissa a parità di risorse'], memoria_texture_mb: [0.05, 2, 'quasi fissa a parità di risorse'],
	ms_mediano: [0.10, 0.8, 'misura più stabile fra i tempi'], ms_p95: [0.20, 2, 'code rumorose'], ms_p99: [0.35, 4, 'code molto rumorose'],
	cpu_mediano_ms: [0.15, 0.8, 'rumore del sistema'], cpu_p95_ms: [0.25, 2, 'rumore del sistema'],
	gpu_mediano_ms: [0.15, 0.8, 'frequenza della scheda variabile'], gpu_p95_ms: [0.25, 2, 'frequenza variabile'],
	script_ms: [0.25, 0.5, 'valori piccoli'], fisica_ms: [0.25, 0.5, 'valori piccoli'], avvio_ms: [0.25, 250, 'dipende dal disco e dalla cache'],
};

function trova(cartella, trovati = []) {
	if (!existsSync(cartella)) return trovati;
	for (const nome of readdirSync(cartella).sort()) {
		const p = join(cartella, nome);
		if (statSync(p).isDirectory()) trova(p, trovati);
		else if (nome === 'rapporto.json') trovati.push(p);
	}
	return trovati;
}
function carica(cartella) {
	return trova(cartella).map(file => {
		let r;
		try { r = leggiJson(file); } catch (e) { impossibile(`${file} illeggibile (${e.message})`); }
		if (!r || typeof r !== 'object') impossibile(`${file} non è un rapporto`);
		return r;
	});
}
const chiave = r => `${r.progetto}/${r.piattaforma}/${r.formato}`;

const o = argomenti();
if (!o.uscite) impossibile('manca --uscite <cartella>');
const rapporti = carica(o.uscite);
if (!rapporti.length) impossibile(`nessun rapporto.json in ${o.uscite}`);
let base = null;
if (o.base !== undefined) {
	const lista = carica(o.base);
	if (!lista.length) impossibile(`nessun rapporto.json nella base ${o.base}`);
	base = new Map(lista.map(r => [chiave(r), r]));
}

const righe = [];
const riga = (nome, esito, dettaglio) => righe.push({ nome, esito, dettaglio });

// Perché i tempi non si possono giudicare (null = si possono).
function freno(d) {
	if (d?.software === true) return 'disegnato dal processore';
	if (d?.software !== false) return 'non si sa se è disegnato dal processore';
	if (d?.debug !== false) return 'debug';
	return null;
}

// Un gruppo di voci contro i tetti: una riga per ciò che è verificato, una per ciò che manca.
function assoluto(nome, voci, oggetto, tetti, perche = null) {
	const fuori = [], dentro = [], mancano = [];
	for (const [k, leggi] of voci) {
		const v = leggi(oggetto), max = tetti[k].v;
		if (!numero(v)) mancano.push(k);
		else if (v > max) fuori.push(`${k} ${v} > ${max}`);
		else dentro.push(`${k} ${v}`);
	}
	if (perche === 'debug') {
		if (fuori.length || dentro.length) riga(nome, NV, `indicazione (build di debug): ${fuori.length ? 'oltre il tetto: ' + fuori.join(', ') : 'entro i tetti'}`);
	} else if (perche) {
		riga(nome, NV, `non verificato: ${perche}`);
		return;
	} else if (fuori.length) riga(nome, ROSSO, fuori.join(', '));
	else if (dentro.length) riga(nome, VERDE, dentro.join(', '));
	if (mancano.length) riga(`${nome} (mancanti)`, NV, `non verificato: ${mancano.join(', ')}`);
}

function relativo(nome, voci, ora, prima, perche) {
	if (perche) return riga(nome, NV, `non verificato: ${perche}`);
	const peggio = [], mancano = [];
	let fatti = 0;
	for (const [k, leggi] of voci) {
		if (!TOLLERANZE[k]) continue; // il «peggiore» è un campione solo: si giudica solo col tetto
		const a = leggi(ora), b = leggi(prima);
		if (!numero(a) || !numero(b)) { mancano.push(k); continue; }
		fatti++;
		const [quota, margine, motivo] = TOLLERANZE[k], limite = b * (1 + quota) + margine;
		if (a > limite + 1e-9) peggio.push(`${k} ${b} → ${a} (ammesso ${+limite.toFixed(2)}: ${motivo})`);
	}
	if (peggio.length) riga(nome, ROSSO, peggio.join(', '));
	else if (fatti) riga(nome, VERDE, `${fatti} voci entro la tolleranza`);
	if (mancano.length) riga(`${nome} (mancanti)`, NV, `non verificato: ${mancano.join(', ')}`);
}

for (const r of rapporti) {
	const n = chiave(r), profilo = o.profilo || r.profilo, tetti = TETTI.profili[profilo];
	const tappe = Array.isArray(r.tappe) ? r.tappe : [];
	const errori = Array.isArray(r.errori) ? r.errori : null;
	if (r.finito !== true) riga(`${n} · giro`, ROSSO, 'il giro non è finito (finito diverso da true)');
	else if (!tappe.length) riga(`${n} · giro`, ROSSO, 'nessuna tappa misurata');
	else riga(`${n} · giro`, VERDE, `finito, ${tappe.length} tappe`);
	if (!errori) riga(`${n} · errori`, NV, 'non verificato: elenco errori assente');
	else if (errori.length) {
		const diversi = [...new Set(errori.map(e => e?.testo ?? String(e)))];
		riga(`${n} · errori`, ROSSO, `${errori.length} errori, il primo: ${diversi.slice(0, 5).join(' | ')}${diversi.length > 5 ? ` | e altri ${diversi.length - 5}` : ''}`);
	}
	else riga(`${n} · errori`, VERDE, 'nessuno');
	if (!tetti) { riga(`${n} · tetti`, NV, `non verificato: profilo «${profilo}» senza tetti`); continue; }

	const perche = freno(r.dispositivo);
	assoluto(`${n} · avvio`, [['avvio_ms', x => x.avvio_ms]], r, tetti, perche);
	// i formati da telefono si provano anche con l'app per computer, che porta texture quattro volte più grandi: il suo peso si giudica nel formato «mac»
	const altrui = ['macos', 'windows', 'linux'].includes(r.piattaforma) && r.formato !== 'mac';
	assoluto(`${n} · peso`, [['peso_mb', x => x.peso_mb]], r, tetti, altrui ? 'è l\'app per computer aperta in un formato da telefono' : null);
	for (const t of tappe) {
		const nt = `${n} · ${t.nome}`;
		assoluto(`${nt} · conteggi`, CONTEGGI, t, tetti);
		assoluto(`${nt} · memoria`, MEMORIA, t, tetti);
		assoluto(`${nt} · memoria video`, VIDEO, t, tetti, r.dispositivo?.texture_compresse === false ? 'questa scheda tiene aperte le texture compresse: un telefono vero ne usa molta meno' : null);
		// disegnando col processore, nel processo finiscono anche le texture e il codice generato da llvmpipe: non dice niente di un telefono
		if (t.processo_mb !== undefined) assoluto(`${nt} · memoria del processo`, [['processo_mb', x => x.processo_mb]], t, tetti, perche === 'debug' ? null : perche);
		assoluto(`${nt} · tempi`, TEMPI, t, tetti, perche);
		// Fotogrammi lunghi: se il peggiore sta sotto la soglia sono zero di sicuro, altrimenti serve il conteggio.
		const soglia = tetti.soglia_lungo_ms.v;
		const lunghi = numero(t.lunghi) ? t.lunghi : t.ms?.peggiore <= soglia && numero(t.ms?.peggiore) ? 0 : null;
		const durata = numero(t.fotogrammi) && numero(t.ms?.mediano) ? t.fotogrammi * t.ms.mediano / 60000 : 0;
		// Su tappe corte si conta almeno un minuto: un solo scatto in due secondi non diventa «30 al minuto».
		const alMinuto = lunghi === null ? null : +(lunghi / Math.max(1, durata)).toFixed(1);
		assoluto(`${nt} · fotogrammi lunghi`, [['lunghi_al_minuto', () => alMinuto]], t, tetti, perche);
	}

	if (!base) continue;
	const b = base.get(n);
	if (!b) { riga(`${n} · base`, NV, 'non verificato: nella base non c\'è questo rapporto'); continue; }
	if (b.finito !== true || (b.profilo !== r.profilo)) { riga(`${n} · base`, NV, 'non verificato: la base non è finita o ha un altro profilo'); continue; }
	const d = r.dispositivo ?? {}, e = b.dispositivo ?? {};
	// I tempi e l'avvio si confrontano solo fra misure vere dello stesso apparecchio.
	const diverso = d.software !== false || e.software !== false ? 'disegnato dal processore (o non noto)'
		: ['modello', 'scheda', 'debug', 'renderer', 'driver'].some(k => d[k] !== e[k]) ? 'apparecchio o tipo di build diverso dalla base' : null;
	relativo(`${n} · avvio contro base`, [['avvio_ms', x => x.avvio_ms]], r, b, diverso);
	for (const t of tappe) {
		const p = (b.tappe ?? []).find(x => x.nome === t.nome), nt = `${n} · ${t.nome}`;
		if (!p) { riga(`${nt} · base`, NV, 'non verificato: tappa nuova'); continue; }
		relativo(`${nt} · conteggi contro base`, CONTEGGI, t, p);
		relativo(`${nt} · memoria contro base`, [...MEMORIA, ...VIDEO, ...(t.processo_mb === undefined ? [] : [['processo_mb', x => x.processo_mb]])], t, p);
		relativo(`${nt} · tempi contro base`, TEMPI, t, p, diverso);
	}
	for (const p of b.tappe ?? []) if (!tappe.some(t => t.nome === p.nome)) riga(`${n} · ${p.nome} · base`, ROSSO, 'tappa presente nella base e sparita');
}
if (base) for (const k of base.keys()) if (!rapporti.some(r => chiave(r) === k)) riga(`${k} · base`, NV, 'non verificato: rapporto della base non rifatto in questo giro');

concludi('Prestazioni', righe, o.json);

// Controlla il registro dei difetti (difetti.json).
//   node controlla-registro.mjs [--riassunto] [--gate G2] [--da <ref git>] [--file <json>] [--radice <cartella>]
// Uscita: 0 tutto bene, 1 ci sono difetti nel registro, 2 non ho potuto controllare.
import { readFileSync, existsSync, statSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { dirname, resolve, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

const QUI = dirname(fileURLToPath(import.meta.url));
const VALORI = {
	area: ['volo', 'combattimento', 'mondo3d', 'vfx', 'audio', 'campagna', 'strumenti', 'rilascio'],
	verso_godot: ['uguale', 'adattare', 'non-serve'],
	tipo: ['prova', 'scena', 'foto', 'misura', 'dispositivo', 'processo'],
	stato: ['da-portare', 'portato'],
	priorita: [1, 2, 3],
};
const TESTI = ['id', 'area', 'difetto', 'regola', 'origine', 'verso_godot', 'tipo', 'stato'];

function fermo(messaggio) {
	console.error('NON CONTROLLATO: ' + messaggio);
	process.exit(2);
}

const opzioni = { riassunto: false, gate: null, da: null, file: resolve(QUI, 'difetti.json'), radice: resolve(QUI, '..', '..', '..') };
const argomenti = process.argv.slice(2);
for (let i = 0; i < argomenti.length; i++) {
	const nome = argomenti[i];
	if (nome === '--riassunto') { opzioni.riassunto = true; continue; }
	if (!['--gate', '--da', '--file', '--radice'].includes(nome)) fermo('opzione sconosciuta ' + nome);
	const valore = argomenti[++i];
	if (!valore || valore.startsWith('-')) fermo('manca il valore di ' + nome);
	opzioni[nome.slice(2)] = ['--file', '--radice'].includes(nome) ? resolve(valore) : valore;
}
// Il gate G3 e oltre non sono ancora definiti: meglio fermarsi che passare a vuoto.
if (opzioni.gate && opzioni.gate !== 'G2') fermo('conosco solo il gate G2, non ' + opzioni.gate);

let voci;
try {
	voci = JSON.parse(readFileSync(opzioni.file, 'utf8'));
} catch (e) {
	fermo('non leggo il registro: ' + e.message);
}
if (!Array.isArray(voci) || voci.length === 0) fermo('il registro è vuoto o non è un elenco');

const errori = [];
const visti = new Set();
for (const [n, v] of voci.entries()) {
	if (!v || typeof v !== 'object') { errori.push(`voce ${n + 1}: non è un oggetto`); continue; }
	const chi = v.id || `voce ${n + 1}`;
	for (const campo of TESTI) {
		if (typeof v[campo] !== 'string' || !v[campo].trim()) errori.push(`${chi}: manca il campo «${campo}»`);
	}
	if (!('controllo' in v)) errori.push(`${chi}: manca il campo «controllo»`);
	if (!('priorita' in v)) errori.push(`${chi}: manca il campo «priorita»`);
	for (const [campo, ammessi] of Object.entries(VALORI)) {
		if (v[campo] !== undefined && !ammessi.includes(v[campo])) errori.push(`${chi}: «${campo}» non ammette «${v[campo]}»`);
	}
	if (typeof v.id === 'string') {
		if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(v.id)) errori.push(`${chi}: id non in kebab-case`);
		if (visti.has(v.id)) errori.push(`${chi}: id doppio`);
		visti.add(v.id);
	}
	if (v.verso_godot === 'non-serve' && !(typeof v.perche === 'string' && v.perche.trim())) errori.push(`${chi}: «non-serve» senza perché`);
	if (v.stato === 'portato') controllaPortato(v, chi);
	else if (v.controllo !== null && v.controllo !== undefined) errori.push(`${chi}: ha un controllo ma non è «portato»`);
}

// Una voce portata deve indicare un file della radice che nomina il suo id.
function controllaPortato(v, chi) {
	if (typeof v.controllo !== 'string' || !v.controllo.trim()) { errori.push(`${chi}: «portato» senza controllo`); return; }
	const percorso = resolve(opzioni.radice, v.controllo);
	if (relative(opzioni.radice, percorso).startsWith('..')) { errori.push(`${chi}: il controllo è fuori dal progetto`); return; }
	if (!existsSync(percorso) || !statSync(percorso).isFile()) { errori.push(`${chi}: il file ${v.controllo} non esiste`); return; }
	const intero = new RegExp(`(?<![a-z0-9-])${String(v.id).replace(/[^a-z0-9-]/g, '')}(?![a-z0-9-])`);
	if (!intero.test(readFileSync(percorso, 'utf8'))) errori.push(`${chi}: ${v.controllo} non contiene l'id`);
}

// Le voci non si cancellano: si confronta con la versione di un riferimento git.
if (opzioni.da) {
	const git = (...a) => execFileSync('git', ['-C', dirname(opzioni.file), ...a], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], maxBuffer: 64 * 1024 * 1024 });
	let elenco;
	try {
		git('rev-parse', '--verify', opzioni.da + '^{commit}');
		elenco = git('ls-tree', '--name-only', opzioni.da, '--', './difetti.json').trim();
	} catch {
		fermo('non riesco a leggere il riferimento git «' + opzioni.da + '»');
	}
	if (!elenco) {
		console.log(`Nota: in ${opzioni.da} il registro non c'era ancora, niente da confrontare.`);
	} else {
		let prima;
		try {
			prima = JSON.parse(git('show', `${opzioni.da}:./difetti.json`));
		} catch (e) {
			fermo('il registro di ' + opzioni.da + ' non si legge: ' + e.message);
		}
		for (const p of prima) if (!visti.has(p.id)) errori.push(`${p.id}: sparita rispetto a ${opzioni.da} (le voci non si cancellano)`);
	}
}

if (opzioni.riassunto) {
	for (const campo of ['area', 'tipo', 'stato', 'priorita', 'verso_godot']) {
		console.log(`\n${campo}`);
		for (const valore of VALORI[campo]) console.log(`  ${String(valore).padEnd(14)} ${voci.filter((v) => v?.[campo] === valore).length}`);
	}
	console.log(`\nvoci in tutto: ${voci.length}`);
}

if (opzioni.gate) {
	const mancanti = voci.filter((v) => v?.priorita === 1 && v.stato !== 'portato' && v.verso_godot !== 'non-serve');
	for (const v of mancanti) errori.push(`gate ${opzioni.gate}: «${v.id}» (priorità 1) non è ancora portato`);
}

if (errori.length) {
	for (const e of errori) console.error('✗ ' + e);
	console.error(`${errori.length} difetti nel registro (${voci.length} voci).`);
	process.exit(1);
}
console.log(`✓ registro in ordine: ${voci.length} voci.`);

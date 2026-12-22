// Controprove di controlla-registro.mjs: registri guasti che devono fallire, uno buono che passa.
// Lavora solo in una cartella temporanea. Uscita: 0 tutto bene, 1 una prova è fallita, 2 non ho potuto provare.
import { mkdtempSync, writeFileSync, rmSync, readFileSync } from 'node:fs';
import { execFileSync, spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const QUI = dirname(fileURLToPath(import.meta.url));
const CONTROLLO = join(QUI, 'controlla-registro.mjs');
const buona = { id: 'voce-buona', area: 'volo', difetto: 'd', regola: 'r', origine: 'a.mjs:1', verso_godot: 'uguale', tipo: 'prova', stato: 'da-portare', controllo: null, priorita: 2 };
const portata = { ...buona, stato: 'portato', controllo: 'prova.gd' };

let dir;
let fatte = 0;
let fallite = 0;
try {
	dir = mkdtempSync(join(tmpdir(), 'registro-'));
	const file = join(dir, 'difetti.json');
	const git = (...a) => execFileSync('git', ['-C', dir, '-c', 'user.name=prova', '-c', 'user.email=prova@example.invalid', '-c', 'commit.gpgsign=false', '-c', 'core.hooksPath=/dev/null', ...a], { stdio: 'pipe' });
	writeFileSync(join(dir, 'prova.gd'), '# copre: voce-buona\n');
	writeFileSync(join(dir, 'altro.gd'), '# copre: voce-buona-e-lunga\n');

	function prova(nome, voci, atteso, extra = [], deveDire = '') {
		writeFileSync(file, typeof voci === 'string' ? voci : JSON.stringify(voci));
		const r = spawnSync(process.execPath, [CONTROLLO, '--file', file, '--radice', dir, ...extra], { encoding: 'utf8' });
		const detto = (r.stdout ?? '') + (r.stderr ?? '');
		fatte++;
		if (r.status === atteso && detto.includes(deveDire)) return;
		fallite++;
		console.error(`✗ ${nome}: uscita ${r.status}, attesa ${atteso}\n${detto}`);
	}

	prova('registro buono', [buona], 0);
	prova('portato con il suo id', [portata], 0);
	prova('riassunto', [buona], 0, ['--riassunto'], 'voci in tutto: 1');
	prova('id doppi', [buona, buona], 1, [], 'id doppio');
	for (const campo of Object.keys(buona)) {
		const { [campo]: _, ...senza } = buona;
		prova('manca ' + campo, [senza], 1, [], campo);
	}
	prova('area sbagliata', [{ ...buona, area: 'cielo' }], 1, [], 'area');
	prova('tipo sbagliato', [{ ...buona, tipo: 'boh' }], 1, [], 'tipo');
	prova('stato sbagliato', [{ ...buona, stato: 'fatto' }], 1, [], 'stato');
	prova('verso sbagliato', [{ ...buona, verso_godot: 'forse' }], 1, [], 'verso_godot');
	prova('priorità sbagliata', [{ ...buona, priorita: '1' }], 1, [], 'priorita');
	prova('non-serve senza perché', [{ ...buona, verso_godot: 'non-serve' }], 1, [], 'senza perché');
	prova('portato senza controllo', [{ ...portata, controllo: null }], 1, [], 'senza controllo');
	prova('portato con file assente', [{ ...portata, controllo: 'manca.gd' }], 1, [], 'non esiste');
	prova('portato con file senza id', [{ ...portata, controllo: 'altro.gd' }], 1, [], "non contiene l'id");
	prova('controllo fuori dal progetto', [{ ...portata, controllo: '../x.gd' }], 1, [], 'fuori dal progetto');
	prova('registro illeggibile', '{', 2);
	prova('registro vuoto', [], 2);
	prova('gate con priorità 1 aperta', [{ ...buona, priorita: 1 }], 1, ['--gate', 'G2'], 'non è ancora portato');
	prova('gate con priorità 1 portata', [{ ...portata, priorita: 1 }], 0, ['--gate', 'G2']);
	prova('gate sconosciuto', [buona], 2, ['--gate', 'G9']);

	git('init', '-q');
	writeFileSync(file, JSON.stringify([buona, { ...buona, id: 'seconda' }]));
	git('add', 'prova.gd');
	git('commit', '-qm', 'senza registro');
	git('tag', 'vuoto');
	git('add', 'difetti.json');
	git('commit', '-qm', 'registro');
	prova('voce sparita', [buona], 1, ['--da', 'HEAD'], 'sparita');
	prova('nessuna voce sparita', [buona, { ...buona, id: 'seconda' }], 0, ['--da', 'HEAD']);
	prova('riferimento senza registro', [buona], 0, ['--da', 'vuoto'], 'non c\'era ancora');
	prova('riferimento inesistente', [buona], 2, ['--da', 'non-esiste']);

	// Il registro vero deve essere in ordine e ogni origine deve indicare una riga che esiste.
	const radice = join(QUI, '..', '..', '..');
	const vero = JSON.parse(readFileSync(join(QUI, 'difetti.json'), 'utf8'));
	prova('registro vero', vero, 0);
	for (const v of vero) {
		const [percorso, riga] = v.origine.split(':');
		fatte++;
		let righe = 0;
		try { righe = readFileSync(join(radice, percorso), 'utf8').split('\n').length; } catch { /* resta 0 */ }
		// I controlli web possono sparire dopo il passaggio: si segnala solo una riga oltre la fine di un file che c'è.
		if (righe && !(Number(riga) >= 1 && Number(riga) <= righe)) { fallite++; console.error(`✗ ${v.id}: origine ${v.origine} non esiste`); }
	}
} catch (e) {
	console.error('NON PROVATO: ' + e.message);
	process.exitCode = 2;
} finally {
	if (dir) rmSync(dir, { recursive: true, force: true });
}
if (process.exitCode !== 2) {
	console.log(fallite ? `✗ ${fallite} prove fallite su ${fatte}` : `✓ ${fatte} prove superate`);
	process.exitCode = fallite ? 1 : 0;
}

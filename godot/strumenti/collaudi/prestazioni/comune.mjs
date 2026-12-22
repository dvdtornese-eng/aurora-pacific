// Pezzi usati sia da valuta.mjs sia da calore.mjs.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

export const VERDE = 'verde', ROSSO = 'rosso', NV = 'non verificato';
export const leggiJson = file => JSON.parse(readFileSync(file, 'utf8'));
export const TETTI = leggiJson(join(dirname(fileURLToPath(import.meta.url)), 'tetti.json'));
export const numero = x => typeof x === 'number' && Number.isFinite(x);

export function argomenti() {
	const a = process.argv.slice(2), o = {};
	for (let i = 0; i < a.length; i++) {
		if (a[i].startsWith('--')) o[a[i].slice(2)] = a[++i] ?? '';
		else (o._ ??= []).push(a[i]);
	}
	return o;
}

export function impossibile(messaggio) {
	console.error(`Non ho potuto giudicare: ${messaggio}`);
	process.exit(2);
}

// Stampa la tabella, scrive l'esito e chiude: 1 se c'è un rosso, 2 se niente è stato verificato, altrimenti 0.
export function concludi(titolo, righe, json) {
	const conta = e => righe.filter(r => r.esito === e).length;
	const esito = conta(ROSSO) ? ROSSO : conta(NV) || !conta(VERDE) ? NV : VERDE;
	const largo = Math.min(70, Math.max(10, ...righe.map(r => r.nome.length)));
	console.log(`${titolo}: ${esito.toUpperCase()} (${conta(VERDE)} verdi, ${conta(ROSSO)} rossi, ${conta(NV)} non verificati)`);
	for (const r of righe) console.log(`${r.esito.padEnd(14)}  ${r.nome.padEnd(largo)}${r.esito === VERDE ? '' : '  ' + r.dettaglio}`);
	if (json) {
		mkdirSync(dirname(json), { recursive: true });
		writeFileSync(json, JSON.stringify({ titolo, esito, righe }, null, 1) + '\n');
	}
	process.exitCode = conta(ROSSO) ? 1 : conta(VERDE) ? 0 : 2;
}

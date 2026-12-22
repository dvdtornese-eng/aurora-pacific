// Il gioco si scalda o perde memoria? Serie lunga sullo stesso telefono, una misura al minuto per 15-20 minuti.
// Uso: node calore.mjs <serie.json> [--profilo mobile|minimo|…] [--json <esito.json>]
// Ingresso: un elenco, oppure { "profilo": "mobile", "software": false, "debug": false, "serie": [ … ] }.
// Ogni voce: { "minuto": 1, "fps_mediani": 59.8, "ms_p95": 17.9, "memoria_mb": 620, "blocchi": 0, "batteria": 87, "stato_termico": "nominal" }
//   blocchi: fotogrammi oltre 100 ms in quel minuto; memoria_mb: memoria del processo; batteria: percentuale; stato_termico: iOS nominal|fair|serious|critical,
//   Android none|light|moderate|severe|critical|emergency|shutdown. Ciò che il telefono non sa dare vale null.
// «software» e «debug» assenti valgono false: la serie si registra su un telefono vero.
// Soglie (ipotesi da validare in G2): calo fps oltre 10%, p95 oltre +20%, memoria oltre 2 MB/min e oltre 30 MB in tutto.
import { VERDE, ROSSO, NV, TETTI, numero, leggiJson, argomenti, impossibile, concludi } from './comune.mjs';

const o = argomenti(), file = o._?.[0];
if (!file) impossibile('uso: node calore.mjs <serie.json> [--profilo …] [--json …]');
let dati;
try { dati = leggiJson(file); } catch (e) { impossibile(`${file} illeggibile (${e.message})`); }
const serie = Array.isArray(dati) ? dati : dati?.serie;
if (!Array.isArray(serie) || !serie.length) impossibile('la serie è vuota');
const profilo = o.profilo || dati.profilo || 'mobile', tetti = TETTI.profili[profilo];
if (!tetti) impossibile(`profilo «${profilo}» sconosciuto`);

const righe = [];
const riga = (nome, esito, dettaglio) => righe.push({ nome, esito, dettaglio });
const mediana = a => { const s = [...a].sort((x, y) => x - y), m = s.length >> 1; return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2; };
const punti = campo => serie.filter(v => numero(v.minuto) && numero(v[campo])).map(v => [v.minuto, v[campo]]).sort((a, b) => a[0] - b[0]);
const lunga = p => p.length >= 15 && p.at(-1)[0] - p[0][0] >= 14;
const corta = nome => riga(nome, NV, 'non verificato: servono almeno 15 misure su 15 minuti');
const perche = dati.software === true ? 'disegnato dal processore' : dati.debug === true ? 'build di debug' : null;

const fps = punti('fps_mediani');
if (perche) riga('calore: fps', NV, `non verificato: ${perche}`);
else if (!lunga(fps)) corta('calore: fps');
else {
	const inizio = mediana(fps.slice(0, 3).map(p => p[1])), fine = mediana(fps.slice(-5).map(p => p[1]));
	const calo = (inizio - fine) / inizio, minimo = tetti.fps.v * 0.95;
	const male = calo > 0.10 || fine < minimo;
	riga('calore: fps', male ? ROSSO : VERDE, `da ${inizio} a ${fine} fps (calo ${(calo * 100).toFixed(0)}%, minimo ${minimo})`);
}
const p95 = punti('ms_p95');
if (perche) riga('calore: p95', NV, `non verificato: ${perche}`);
else if (!lunga(p95)) corta('calore: p95');
else {
	const inizio = mediana(p95.slice(0, 3).map(p => p[1])), fine = mediana(p95.slice(-5).map(p => p[1]));
	riga('calore: p95', fine > inizio * 1.2 + 1 ? ROSSO : VERDE, `da ${inizio} a ${fine} ms`);
}

// Scatti: la mediana e il p95 non vedono due blocchi al minuto, chi gioca sì. Il primo minuto carica la partita; uno solo si perdona al sistema.
const blocchi = punti('blocchi').filter(p => p[0] > 0);
if (dati.software === true) riga('fluidità: blocchi', NV, `non verificato: ${perche}`);
else if (!blocchi.length) riga('fluidità: blocchi', NV, 'non verificato: la serie non li conta');
else {
	const quanti = blocchi.reduce((n, p) => n + p[1], 0);
	if (quanti <= 1 && !lunga(blocchi)) corta('fluidità: blocchi');
	else riga('fluidità: blocchi', quanti > 1 ? ROSSO : VERDE, `${quanti} fotogrammi oltre 100 ms in ${blocchi.length} minuti`);
}
const scale = punti('scala_3d');
if (scale.length) riga('nitidezza: scala del 3D', NV, `mediana ${mediana(scale.map(p => p[1]))}, minimo ${Math.min(...serie.map(v => v.scala_minima ?? 1))}: solo informazione`);

// Pendenza di Theil-Sen (mediana delle pendenze): un picco isolato non la sposta. I primi 3 minuti sono di riscaldamento.
const mem = punti('memoria_mb');
if (!lunga(mem)) corta('memoria: perdita');
else {
	const dopo = mem.filter(p => p[0] >= mem[0][0] + 3), pendenze = [];
	for (let i = 0; i < dopo.length; i++) for (let j = i + 1; j < dopo.length; j++) if (dopo[j][0] > dopo[i][0]) pendenze.push((dopo[j][1] - dopo[i][1]) / (dopo[j][0] - dopo[i][0]));
	const pendenza = mediana(pendenze), crescita = pendenza * (dopo.at(-1)[0] - dopo[0][0]);
	riga('memoria: perdita', pendenza > 2 && crescita > 30 ? ROSSO : VERDE, `${pendenza.toFixed(1)} MB al minuto, ${crescita.toFixed(0)} MB dopo il riscaldamento`);
	const picco = Math.max(...mem.map(p => p[1]));
	riga('memoria: picco', picco > tetti.processo_mb.v ? ROSSO : VERDE, `${picco} MB (tetto ${tetti.processo_mb.v})`);
}

const GRADI = { nominal: 0, fair: 1, serious: 2, critical: 3, none: 0, light: 1, moderate: 1, severe: 2, emergency: 3, shutdown: 3 };
const stati = serie.map(v => v.stato_termico).filter(s => s in GRADI);
const caldo = stati.find(s => GRADI[s] >= 2);
if (caldo) riga('calore: stato del telefono', ROSSO, `il telefono è arrivato a «${caldo}»`);
else if (stati.length < 15) riga('calore: stato del telefono', NV, 'non verificato: stato termico mancante o sconosciuto');
else riga('calore: stato del telefono', VERDE, 'mai oltre «fair/moderate»');

const bat = punti('batteria');
const consumo = bat.length > 1 ? (bat[0][1] - bat.at(-1)[1]) / (bat.at(-1)[0] - bat[0][0]) * 60 : null;
riga('batteria', NV, consumo === null ? 'non verificato: batteria mancante' : `${consumo.toFixed(0)}% all'ora: solo informazione, soglia [DA VERIFICARE]`);

concludi(`Calore (${profilo})`, righe, o.json);

// Taratura della SOPRAVVIVENZA con un pilota automatico (pilota-auto.mjs): quante ondate arriva a vincere ogni abilità, su più semi.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/tara-sopravvivenza.mjs [semi=8] [minuti max=20]
// Più processi in parallelo: DA=1 A=5 (intervallo di semi) e RIGHE=1 stampa una riga per partita («R abilità seme onde punti fine»),
// poi `node .../tara-sopravvivenza.mjs --somma file...` ne fa le mediane.
// Tiene anche conto dei punti e di cosa ha chiuso la partita (vite o portaerei affondata). Non fa parte del gioco.
import { nuovaPartita, passo } from '../src/sim/volo.js';
import { punteggioSurv, SURV, viteRimaste } from '../src/sim/missioni.js';
import { creaPilota, ABILITA } from './pilota-auto.mjs';

// SURV='{"pausa":1200,"onde":{"zeriPend":0.6}}' prova valori diversi senza toccare il codice
if (process.env.SURV) { const o = JSON.parse(process.env.SURV); Object.assign(SURV.onde, o.onde || {}); delete o.onde; Object.assign(SURV, o); }
if (process.argv[2] === '--somma') {   // le righe «R ...» di più processi, riunite
  const per = {};
  for (const f of process.argv.slice(3)) for (const l of (await import('fs')).readFileSync(f, 'utf8').split('\n')) {
    const m = l.match(/^R (\S+) (\d+) (\d+) (\d+) (\w+) ?(\w*)/); if (!m) continue;
    (per[m[1]] ||= []).push({ seme: +m[2], onde: +m[3], punti: +m[4], fine: m[5], tema: m[6] });
  }
  const med = v => { const o = [...v].sort((a, b) => a - b); return o.length % 2 ? o[o.length >> 1] : (o[o.length / 2 - 1] + o[o.length / 2]) / 2; };
  const perdite = {};
  for (const f of process.argv.slice(3)) for (const l of (await import('fs')).readFileSync(f, 'utf8').split('\n')) {
    const m = l.match(/^V (\S+) (\d+) (\w+) (\w+)/); if (m) { const k = perdite[m[1]] ||= {}; const w = `${m[2]}:${m[4]}${m[3] === 'pausa' ? '(pausa)' : ''}`; k[w] = (k[w] | 0) + 1; }
  }
  for (const [nome, r] of Object.entries(per)) {
    const o = r.map(x => x.onde), q = k => [...o].sort((a, b) => a - b)[Math.floor(o.length * k)];
    const istogramma = {}; for (const x of o) istogramma[x] = (istogramma[x] | 0) + 1;
    console.log(`${nome.padEnd(11)} ${o.length} partite · ondata mediana ${med(o)} · quartili ${q(0.25)}-${q(0.75)} · min ${Math.min(...o)} max ${Math.max(...o)} · punti mediana ${med(r.map(x => x.punti))}`);
    const temi = {}; for (const x of r) if (x.fine !== 'tempo') temi[x.tema] = (temi[x.tema] | 0) + 1;
    console.log('   la partita finisce durante un\'ondata di tipo', JSON.stringify(temi));
    console.log('   vite perse per ondata:tema', JSON.stringify(Object.fromEntries(Object.entries(perdite[nome] || {}).sort((a, b) => parseInt(a[0]) - parseInt(b[0])))));
    console.log('   ondate vinte → partite', JSON.stringify(istogramma), '· fine', JSON.stringify(r.reduce((a, x) => (a[x.fine] = (a[x.fine] | 0) + 1, a), {})));
  }
  process.exit(0);
}
const N = +process.argv[2] || 8, MIN = +process.argv[3] || 20, DA = +process.env.DA || 1, A = +process.env.A || N;
const mediana = v => { const o = [...v].sort((a, b) => a - b); return o.length % 2 ? o[o.length >> 1] : (o[o.length / 2 - 1] + o[o.length / 2]) / 2; };
const scelte = process.env.ABILITA ? process.env.ABILITA.split(',') : Object.keys(ABILITA);
for (const nome of scelte) {
  const onde = [], punti = [], fine = { vite: 0, nave: 0, tempo: 0 }, durate = [];
  for (let seme = DA; seme <= A; seme++) {
    const s = nuovaPartita(seme, 'dogfight', { missione: 'survival', modificatore: process.env.MOD || '' }), pilota = creaPilota(ABILITA[nome], seme);
    let vite = viteRimaste(s);
    for (let i = 0; i < MIN * 3600 && s.finitoAl < 0; i++) {
      passo(s, pilota(s)); s.eventi.length = 0; s.lampi.length = 0;
      if (process.env.RIGHE && viteRimaste(s) < vite) { vite = viteRimaste(s); console.log(`V ${nome} ${s.mis.onda} ${s.mis.stato ? 'in' : 'pausa'} ${s.mis.tema} ${s.abbattutoVolte | 0} ${s.schianti | 0}`); }
    }
    onde.push(s.mis.completate); punti.push(punteggioSurv(s)); durate.push(Math.round(s.passo / 3600));
    const motivo = s.finitoAl < 0 ? 'tempo' : s.nave && s.nave.salute <= 0 ? 'nave' : 'vite';
    fine[motivo === 'tempo' ? 'tempo' : motivo]++;
    if (process.env.RIGHE) console.log(`R ${nome} ${seme} ${s.mis.completate} ${punteggioSurv(s)} ${motivo} ${s.mis.tema}`);
  }
  console.log(`${nome.padEnd(13)} ondate vinte ${onde.join(',')}  mediana ${mediana(onde)}  punti mediana ${mediana(punti)}  minuti ${mediana(durate)}  fine: ${JSON.stringify(fine)}`);
}

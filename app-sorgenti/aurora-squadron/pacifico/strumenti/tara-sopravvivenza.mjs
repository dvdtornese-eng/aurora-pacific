// Taratura della SOPRAVVIVENZA con un pilota automatico (pilota-auto.mjs): quante ondate arriva a vincere ogni abilità, su più semi.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/tara-sopravvivenza.mjs [semi=8] [minuti max=20]
// Tiene anche conto dei punti e di cosa ha chiuso la partita (vite o portaerei affondata). Non fa parte del gioco.
import { nuovaPartita, passo } from '../src/sim/volo.js';
import { punteggioSurv, SURV } from '../src/sim/missioni.js';
import { creaPilota, ABILITA } from './pilota-auto.mjs';

// SURV='{"pausa":1200,"onde":{"zeriPend":0.6}}' prova valori diversi senza toccare il codice
if (process.env.SURV) { const o = JSON.parse(process.env.SURV); Object.assign(SURV.onde, o.onde || {}); delete o.onde; Object.assign(SURV, o); }
const N = +process.argv[2] || 8, MIN = +process.argv[3] || 20;
const mediana = v => { const o = [...v].sort((a, b) => a - b); return o.length % 2 ? o[o.length >> 1] : (o[o.length / 2 - 1] + o[o.length / 2]) / 2; };
const scelte = process.env.ABILITA ? process.env.ABILITA.split(',') : Object.keys(ABILITA);
for (const nome of scelte) {
  const onde = [], punti = [], fine = { vite: 0, nave: 0, tempo: 0 }, durate = [];
  for (let seme = 1; seme <= N; seme++) {
    const s = nuovaPartita(seme, 'dogfight', { missione: 'survival' }), pilota = creaPilota(ABILITA[nome], seme);
    for (let i = 0; i < MIN * 3600 && s.finitoAl < 0; i++) { passo(s, pilota(s)); s.eventi.length = 0; s.lampi.length = 0; }
    onde.push(s.mis.completate); punti.push(punteggioSurv(s)); durate.push(Math.round(s.passo / 3600));
    if (s.finitoAl < 0) fine.tempo++; else if (s.nave && s.nave.salute <= 0) fine.nave++; else fine.vite++;
  }
  console.log(`${nome.padEnd(13)} ondate vinte ${onde.join(',')}  mediana ${mediana(onde)}  punti mediana ${mediana(punti)}  minuti ${mediana(durate)}  fine: ${JSON.stringify(fine)}`);
}

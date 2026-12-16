// Prova della turbolenza (16/12, regole 62): un pilota automatico vola ironwall (temporale) con e senza le celle; si confrontano
// gli Zero abbattuti e quanto tempo si passa nelle celle. La turbolenza non deve rendere impossibile mirare.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-turbolenza.mjs [semi] [secondi]
import { nuovaPartita, passo } from '../src/sim/volo.js';
import { creaPilota, ABILITA } from './pilota-auto.mjs';
const N = +process.argv[2] || 6, SEC = +process.argv[3] || 120;
for (const nome of ['discreto', 'bravo']) {
  const r = { con: [], senza: [], dentro: [] };
  for (const celle of [true, false]) for (let seme = 1; seme <= N; seme++) {
    const s = nuovaPartita(seme, 'dogfight', { missione: 'ironwall' }), pilota = creaPilota(ABILITA[nome], seme);
    if (!celle) s.tempesta = null;
    let dentro = 0;
    for (let i = 0; i < SEC * 60 && s.finitoAl < 0; i++) { passo(s, pilota(s)); s.eventi.length = 0; s.lampi.length = 0; if (s.turb > 0.3) dentro++; }
    (celle ? r.con : r.senza).push(s.abbattuti); if (celle) r.dentro.push(Math.round(dentro / 60));
  }
  const m = v => (v.reduce((a, b) => a + b, 0) / v.length).toFixed(1);
  console.log(`${nome}: abbattuti con celle ${m(r.con)} (${r.con}) · senza ${m(r.senza)} (${r.senza}) · secondi nelle celle ${r.dentro}`);
}

// Taratura dello sbarco (BEACHHEAD) col pilota automatico (non fa parte del gioco): il pilota (pilota-auto.mjs) combatte gli Zero e,
// ogni tanto, lascia una bomba su una batteria viva con un errore di mira che dipende da quanto è bravo. Dice quanti voli riescono.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/tara-sbarco.mjs [voli]
import { nuovaPartita, passo } from '../src/sim/volo.js';
import { creaPilota, ABILITA } from './pilota-auto.mjs';
const N = +process.argv[2] || 16;
// errore di caduta della bomba (m) e secondi tra un passaggio e l'altro
const BOMBA = { principiante: { err: 90, ogni: 45 }, discreto: { err: 45, ogni: 28 }, bravo: { err: 20, ogni: 18 } };
const id = process.env.MISSIONE || 'op4m6';
for (const nome of (process.env.ABILITA || 'principiante,discreto,bravo').split(',')) {
  let riusciti = 0, sb = 0, giu = 0, morti = 0;
  for (let seme = 1; seme <= N; seme++) {
    const s = nuovaPartita(1, 'dogfight', { missione: id }), pilota = creaPilota(ABILITA[nome], seme);
    let n = 1234 + seme * 977; const rum = () => { n = (Math.imul(n, 1664525) + 1013904223) >>> 0; return n / 4294967296 * 2 - 1; };
    for (let i = 0; i < 420 * 60 && !s.esito; i++) {
      if (i % (BOMBA[nome].ogni * 60) === 20 * 60 + seme * 37 % 600) {
        const v = s.batterieCosta.filter(b => b.vivo);
        if (v.length) { const b = v[Math.floor((rum() * 0.5 + 0.5) * v.length) % v.length]; s.ordigni.push({ t: 0, pz: 0, x: b.x + rum() * BOMBA[nome].err, y: 200, z: b.z + rum() * BOMBA[nome].err, vx: 0, vy: -60, vz: 0, fine: s.passo + 3000 }); s.usoArmi++; }
      }
      passo(s, pilota(s)); s.eventi.length = 0; s.lampi.length = 0;
    }
    if (s.esito === 1) riusciti++; sb += s.sbarcati; giu += s.batterieGiu; if (s.salute <= 0 || s.abbattutoVolte) morti++;
  }
  console.log(`${nome.padEnd(13)} riusciti ${riusciti}/${N} (${Math.round(100 * riusciti / N)}%) · sbarcati in media ${(sb / N).toFixed(1)} · batterie giù ${(giu / N).toFixed(1)}`);
}

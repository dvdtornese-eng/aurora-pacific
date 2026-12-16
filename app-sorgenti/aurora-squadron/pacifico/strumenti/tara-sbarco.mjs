// Taratura dello sbarco (BEACHHEAD) col pilota automatico (non fa parte del gioco): pilota-auto.mjs con le opzioni
// { terreno, terra }: evita il rilievo, combatte gli Zero e attacca le batterie con bombe e razzi veri.
// Dice quanti voli riescono, per bravura. Misurato, non stimato.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/tara-sbarco.mjs [voli]      (ABILITA=discreto,bravo per sceglierne alcune)
import { nuovaPartita, passo } from '../src/sim/volo.js';
import { creaPilota, ABILITA } from './pilota-auto.mjs';
const N = +process.argv[2] || 16;
const id = process.env.MISSIONE || 'op4m6';
for (const nome of (process.env.ABILITA || 'principiante,discreto,bravo').split(',')) {
  let riusciti = 0, sb = 0, giu = 0, morti = 0, ordigni = 0, tempo = 0;
  for (let seme = 1; seme <= N; seme++) {
    const s = nuovaPartita(1, 'dogfight', { missione: id }), pilota = creaPilota(ABILITA[nome], seme, { terreno: true, terra: true });
    for (let i = 0; i < 420 * 60 && !s.esito; i++) { passo(s, pilota(s)); s.eventi.length = 0; s.lampi.length = 0; }
    if (s.esito === 1) riusciti++; sb += s.sbarcati; giu += s.batterieGiu; ordigni += s.usoArmi; tempo += s.passo / 60;
    if (s.schianti || s.abbattutoVolte) morti++;
  }
  console.log(`${nome.padEnd(13)} riusciti ${riusciti}/${N} (${Math.round(100 * riusciti / N)}%) · sbarcati ${(sb / N).toFixed(1)} · batterie giù ${(giu / N).toFixed(1)} · armi ${(ordigni / N).toFixed(1)} · schianti/abbattuti ${morti} · ${Math.round(tempo / N)} s`);
}

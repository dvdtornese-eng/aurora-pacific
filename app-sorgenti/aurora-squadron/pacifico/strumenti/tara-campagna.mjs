// Taratura di tutta la campagna col pilota automatico (pilota-auto.mjs con { terreno, terra }), lato americano.
//   node tara-campagna.mjs DA A [voli=3] [abilita=discreto,bravo] > righe.jsonl     (DA e A sono posti nella campagna, 0..99)
// Una riga JSON per missione e bravura: successo su `voli` voli (semi del pilota diversi). Il riarmo è un modello: finite le armi,
// dopo 40 s il carico torna pieno (il volo alla pista e il riarmo che un giocatore farebbe). Tetto 600 s di volo (900 s nelle missioni d'attacco), mitragliatrici riarmate dopo 40 s a secco.
import { nuovaPartita, passo } from '../src/sim/volo.js';
import { MISSIONI } from '../src/sim/missioni.js';
import { creaPilota, abilita } from './pilota-auto.mjs';
const [DA = 0, A = 99, N = 3, AB = 'discreto,bravo'] = process.argv.slice(2);
for (let i = +DA; i <= +A && i < MISSIONI.length; i++) {
  const m = MISSIONI[i];
  for (const nome of AB.split(',')) {
    let ok = 0, tempi = 0, schianti = 0, stelle = 0, sb = 0;
    for (let seme = 1; seme <= +N; seme++) {
      const s = nuovaPartita(1, 'dogfight', { missione: m.id }), pilota = creaPilota(abilita(nome, !process.env.SENZA_CACCIA), seme, { terreno: true, terra: true, caccia: !process.env.SENZA_CACCIA, ab: process.env.AB ? JSON.parse(process.env.AB) : undefined, salida: +process.env.SALIDA || undefined });
      const pieno = s.ord ? { ...s.ord } : null; let riarmo = -1;
      for (let k = 0; k < (+process.env.TETTO || (m.attacco ? 900 : 600)) * 60 && !s.esito; k++) {
        if (s.cartucce === 0 && !(s.rearm > 0)) s.rearm = s.passo + 2400;   // riarmo anche delle mitragliatrici (480 colpi) dopo 40 s
        if (s.rearm > 0 && s.passo >= s.rearm) { s.cartucce = 480; s.rearm = -1; }
        if (s.ord && pieno) {
          if (riarmo < 0 && s.ord.b + s.ord.g === 0 && s.ord.r < 2) riarmo = s.passo + 2400;
          if (riarmo >= 0 && s.passo >= riarmo) { s.ord = { ...pieno }; riarmo = -1; }
        }
        passo(s, pilota(s)); s.eventi.length = 0; s.lampi.length = 0;
      }
      if (s.esito === 1) { ok++; stelle += s.mis ? (s.mis.fatti ? 0 : 0) : 0; }
      tempi += s.passo / 60; if (s.schianti || s.abbattutoVolte) schianti++;
    }
    console.log(JSON.stringify({ i, id: m.id, nome: m.nome, op: m.operazione, tipo: m.attacco ? 'attacco' : (m.tipo || m.obiettivi.map(o => o.tipo).join('+')), d: m.difficolta, nome_ab: nome, ok, voli: +N, tempo: Math.round(tempi / +N), schianti }));
  }
}

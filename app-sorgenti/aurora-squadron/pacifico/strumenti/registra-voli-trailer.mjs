// Registra voli di dogfight giocati dal pilota automatico (pilota-auto.mjs), con i «momenti» annotati come fa il gioco
// (main.js segnaMomento): serve a montare il trailer di gameplay (filma-trailer.mjs). Non fa parte del gioco.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/registra-voli-trailer.mjs [semi=12] [passi=6000] > /tmp/trailer/voli.json
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { nuovoRegistro, annota } from '../src/registro.js';
import { creaPilota, ABILITA } from './pilota-auto.mjs';
const N = +process.argv[2] || 12, PASSI = +process.argv[3] || 6000;
const PESO = { 3: 4, 2: 3, 1: 2, 4: 1 };
const voli = [];
for (let seme = 1; seme <= N; seme++) {
  const s = nuovaPartita(seme, 'dogfight', { missione: null, aereo: 'p51' }), pil = creaPilota(ABILITA.bravo, seme);
  const reg = nuovoRegistro(seme); reg.modalita = 'dogfight'; reg.aereo = 'p51'; reg.momenti = [];
  let ultimoVicino = -1e9;
  for (let i = 0; i < PASSI && s.finitoAl < 0; i++) {
    const c = pil(s); annota(reg, c); passo(s, c);
    for (const e of s.eventi) { const t = e === 'abbattuto' ? 1 : e === 'affondata' ? 2 : e === 'affondataPortaerei' ? 3 : 0; if (t) reg.momenti.push([s.passo, t]); }
    s.eventi.length = 0; s.lampi.length = 0;
    if ((i & 7) === 0 && s.passo - ultimoVicino >= 480) for (const z of s.zeri || []) if (z.vivo && (z.x - s.pos[0]) ** 2 + (z.y - s.pos[1]) ** 2 + (z.z - s.pos[2]) ** 2 < 4900) { ultimoVicino = s.passo; reg.momenti.push([s.passo, 4]); break; }
  }
  reg.impronta = improntaStato(s);
  const forza = reg.momenti.reduce((n, m) => n + PESO[m[1]], 0);
  console.error(`seme ${seme}: ${reg.passi} passi, ${reg.momenti.length} momenti, forza ${forza}, abbattuti ${s.abbattuti}, salute ${Math.round(s.salute)}`);
  voli.push({ forza, reg });
}
voli.sort((a, b) => b.forza - a.forza);
process.stdout.write(JSON.stringify(voli.slice(0, +process.argv[4] || 4).map(v => v.reg)));

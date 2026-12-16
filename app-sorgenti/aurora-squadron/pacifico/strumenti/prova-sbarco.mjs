// Prova da riga di comando dello sbarco anfibio (regole 67+): mezzi, batterie, navi che bombardano, esito con e senza aiuto, determinismo.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-sbarco.mjs
import { nuovaPartita, passo, improntaStato, TASTO } from '../src/sim/volo.js';
import { MISSIONI } from '../src/sim/missioni.js';
let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };
const id = MISSIONI.find(m => m.sbarco).id;
const F = 8;
const nuova = () => nuovaPartita(1, 'dogfight', { missione: id });
const vai = (s, secondi, f) => { for (let i = 0; i < secondi * 60 && !s.finito; i++) { if (f) f(s, i); s.pos[1] = Math.max(s.pos[1], 700); s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); s.eventi.length = 0; s.lampi.length = 0; } };
{
  const s = nuova();
  ok(s.sbarco && s.sbarchi.length >= 7, `ci sono ${s.sbarchi.length} mezzi e ${s.batterieCosta.length} batterie (rotta ${s.sbarco && Math.round(Math.atan2(s.sbarco.uz, s.sbarco.ux) * 57.3)}°)`);
  ok(s.batterieCosta.length >= 3, 'almeno tre batterie sulla terra');
  ok(s.navi.filter(n => n.fisso).length === 3, 'tre navi del bombardamento');
  const a = nuova(), b = nuova();
  vai(a, 20); vai(b, 20);
  ok(improntaStato(a) === improntaStato(b), 'determinismo: stessa impronta');
}
// da soli (il giocatore lontano, nessuno spara alle batterie): quanti ne arrivano?
{
  const s = nuova(); s.pos[0] = -9000; s.pos[2] = 6000;
  vai(s, 300);
  console.log(`  da soli: ${s.sbarcati} a terra, ${s.sbarcoPersi} persi, batterie cadute ${s.batterieGiu}/${s.batterieCosta.length}, esito ${s.esito}`);
  ok(s.sbarcati + s.sbarcoPersi >= 1, 'in 260 s qualcuno è arrivato o è stato colpito');
}
// con aiuto: tutte le batterie distrutte all'inizio: tutti arrivano
{
  const s = nuova(); s.pos[0] = -9000; s.pos[2] = 6000;
  for (const b of s.batterieCosta) { b.vivo = 0; }
  vai(s, 300);
  ok(s.sbarcati === s.sbarchi.length, `senza batterie arrivano tutti (${s.sbarcati}/${s.sbarchi.length}), esito ${s.esito}`);
}
// bombe sulle batterie
{
  const s = nuova(); s.pos[0] = -9000; s.pos[2] = 6000;
  const b = s.batterieCosta[0];
  s.ordigni.push({ t: 0, pz: 0, x: b.x, y: 20, z: b.z, vx: 0, vy: -20, vz: 0, fine: s.passo + 3000 });
  vai(s, 5);
  ok(!b.vivo && s.batterieGiu >= 1, 'una bomba distrugge una batteria');
}
console.log(errori ? `${errori} problemi` : 'tutto ok'); process.exit(errori ? 1 : 0);

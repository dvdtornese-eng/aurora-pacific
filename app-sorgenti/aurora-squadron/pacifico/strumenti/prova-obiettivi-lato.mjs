// Prova degli obiettivi propri del lato giapponese (regole 95): Henderson Field (4 aerei parcheggiati + 4 cannoni) e la scorta
// ai Betty (4 su 6). Dal lato americano le stesse caselle restano com'erano. `node strumenti/prova-obiettivi-lato.mjs`
globalThis.localStorage = { getItem: () => null, setItem() {}, removeItem() {} };
const { nuovaPartita, passo, improntaStato } = await import('../src/sim/volo.js');
const { MISSIONI, testoObiettivo } = await import('../src/sim/missioni.js');
const { applicaLato } = await import('../src/missioni-lato.js');
let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };
const M = id => MISSIONI.find(m => m.id === id);
const lontano = s => { s.pos[0] = 6000; s.pos[1] = 1200; s.pos[2] = 6000; s.invulnerabileFino = 1e9; };

applicaLato(true);
ok(M('op6m2').obiettivi.map(o => o.tipo).join() === 'aerei,cannoni' && testoObiettivo(M('op6m2').obiettivi[0], M('op6m2')) === 'Destroy 4 parked aircraft', 'Henderson: obiettivi aerei + cannoni');
// Henderson: 4 aerei e 4 cannoni distrutti → missione riuscita
{
  const s = nuovaPartita(3, 'dogfight', { missione: 'op6m2', aereo: 'a6m' });
  lontano(s); passo(s, { sx: 0, sy: 0, b: 8 });
  s.distruttiAerei = 3; s.distruttaContraerea = 4; for (let i = 0; i < 30; i++) { lontano(s); passo(s, { sx: 0, sy: 0, b: 8 }); }
  ok(!(s.esito > 0), 'Henderson: con 3 aerei su 4 non è finita');
  s.distruttiAerei = 4; for (let i = 0; i < 30; i++) { lontano(s); passo(s, { sx: 0, sy: 0, b: 8 }); }
  ok(s.esito > 0, 'Henderson: 4 aerei + 4 cannoni = riuscita');
}
// Betty: 6 da scortare, ne bastano 4
{
  const a = nuovaPartita(5, 'dogfight', { missione: 'op5m5', aereo: 'a6m' }), b = nuovaPartita(5, 'dogfight', { missione: 'op5m5', aereo: 'a6m' });
  for (let i = 0; i < 60 * 8; i++) for (const x of [a, b]) { lontano(x); passo(x, { sx: 0, sy: 0, b: 8 }); x.eventi.length = 0; x.lampi.length = 0; }
  const n = s => s.stormo.filter(q => q.scorta && q.vivo).length;
  ok(n(a) === 6 && a.mis.b17 === 6, `Betty: 6 aerei da scortare (${n(a)})`);
  ok(improntaStato(a) === improntaStato(b), 'Betty: due partite uguali danno la stessa impronta');
  ok(a.mis.def.obiettivi[0].vivi === 4, 'Betty: ne servono 4');
}
// lato americano: le stesse caselle com'erano
applicaLato(false);
ok(M('op6m2').obiettivi.map(o => o.tipo).join() === 'terra' && M('op5m5').obiettivi[0].vivi === 1, 'lato americano: obiettivi originali');
{
  const s = nuovaPartita(5, 'dogfight', { missione: 'op5m5', aereo: 'p51' });
  for (let i = 0; i < 60 * 8; i++) { lontano(s); passo(s, { sx: 0, sy: 0, b: 8 }); s.eventi.length = 0; s.lampi.length = 0; }
  ok(s.stormo.filter(q => q.scorta && q.vivo).length === 3, 'lato americano: 3 B-17 da scortare, come prima');
}
console.log(errori ? errori + ' errori' : 'tutto bene'); process.exit(errori ? 1 : 0);

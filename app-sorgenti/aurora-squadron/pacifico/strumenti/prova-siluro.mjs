// Prova da riga di comando del SILURO MK 13 DEL TBF (16/12, rientra 18/12, voce AR, regole 135): chi vola il TBF e sceglie nell'hangar il carico MK 13 ha un
// siluro (col tasto della bomba) e 4 razzi. Lanciato basso (sotto 90 m dal mare) e lento (sotto 85 m/s) entra in acqua e corre dritto a 24 m/s; troppo alto
// o troppo veloce si rompe all'ingresso. In acqua colpisce la nave nemica che trova sul suo percorso; le navi nemiche che lo vedono arrivare «pettinano la
// scia» (si mettono parallele). Gli altri aerei non hanno questo carico: per loro la stessa scelta torna al carico di partenza. Simulazione pura, deterministica.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-siluro.mjs
import { nuovaPartita, passo, improntaStato, TASTO } from '../src/sim/volo.js';
import { ARMI, CARICHI, caricoPer, caricoDisponibile, TIPO_ORDIGNO } from '../src/sim/armi.js';
import { amica } from '../src/squadre.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };

const nuova = (aereo = 'tbf', carico = 'mk13') => nuovaPartita(1, 'esplora', { aereo, carico });
const incrociatore = s => s.navi.filter(n => n.vivo && !amica(n.squadra) && n.tipo === 1)[0];

// 1. il carico: solo per il TBF
{
  const t = nuova(), p = nuova('p51');
  ok(t.siluroCarico === 1 && t.ord && t.ord.b === 1 && t.ord.g === 0 && t.ord.r === 4 && t.carico === 'mk13', 'TBF con MK 13: un siluro, 4 razzi, nessun grappolo');
  ok(p.siluroCarico === 0 && p.ord.b === 4 && p.ord.g === 2 && p.ord.r === 8 && p.carico === 'std', 'P-51 con la stessa scelta: torna il carico di partenza (4/2/8), nessun siluro');
  const c = CARICHI.attacco.find(x => x.id === 'mk13');
  ok(c && c.aereo === 'tbf' && caricoDisponibile(c, 'tbf') && !caricoDisponibile(c, 'f4u') && caricoDisponibile(CARICHI.attacco[0], 'f4u'), 'la lista dell\'hangar offre il MK 13 solo con il TBF; gli altri carichi a tutti');
  ok(caricoPer('attacco', 'mk13', 'sbd').id === 'std' && caricoPer('attacco', 'heavy', 'sbd').id === 'heavy', '`caricoPer`: un carico fatto per un aereo non vale per un altro, gli altri sì');
  const n = nuova('tbf', 'std');
  ok(n.siluroCarico === 0 && n.ord.b === 4, 'TBF col carico di partenza: bombe normali, nessun siluro');
}

// 2. il lancio: basso e lento corre, alto o veloce si rompe
function lancia(quota, vel, aereo = 'tbf', carico = 'mk13') {
  const s = nuova(aereo, carico), n = incrociatore(s);
  s.invulnerabileFino = 1e9;
  s.pos[0] = n.x - 1200; s.pos[1] = quota; s.pos[2] = n.z; s.dir[0] = 1; s.dir[1] = 0; s.dir[2] = 0; s.vel = vel;
  const ev = []; let tipo = -1, rotto = -1;
  for (let i = 0; i < 400; i++) {
    s.eventi.length = 0;
    passo(s, { sx: 0, sy: 0, b: i === 1 ? TASTO.BOMBA : 0 });
    if (i === 2 && s.ordigni.length) { tipo = s.ordigni[0].t; rotto = s.ordigni[0].rotto; }
    ev.push(...s.eventi);
  }
  return { s, ev, tipo, rotto };
}
{
  const bene = lancia(40, 60), alto = lancia(150, 60), veloce = lancia(40, 95), bomba = lancia(40, 60, 'tbf', 'std');
  ok(bene.tipo === TIPO_ORDIGNO.SILURO && bene.rotto === 0 && bene.ev.includes('siluroInAcqua') && bene.s.mk13.length === 1 && bene.s.ord.b === 0, 'lanciato a 40 m e 60 m/s: il siluro entra in acqua e corre (e il carico scende a zero)');
  ok(alto.tipo === TIPO_ORDIGNO.SILURO && alto.rotto === 1 && alto.ev.includes('siluroRotto') && alto.s.mk13.length === 0, 'lanciato a 150 m (oltre 90) si rompe: spruzzo, nessuna corsa');
  ok(veloce.rotto === 1 && veloce.ev.includes('siluroRotto') && veloce.s.mk13.length === 0, 'lanciato a 95 m/s (oltre 85) si rompe: spruzzo, nessuna corsa');
  ok(bomba.tipo === TIPO_ORDIGNO.BOMBA && bomba.s.mk13.length === 0 && !bomba.ev.includes('siluroInAcqua'), 'col carico di partenza il tasto della bomba lancia una bomba, non un siluro');
  const q = bene.s.mk13[0];
  ok(Math.abs(Math.hypot(q.vx, q.vz) - ARMI.siluro.vel) < 1e-6, `in acqua corre a ${ARMI.siluro.vel} m/s lungo la direzione orizzontale del lancio`);
}

// 3. il colpo: un siluro che entra nello scafo di una nave nemica la colpisce sulla fiancata; uno che manca passa oltre
function inAcqua(distLat, lungo, prima, tieniNave = true) {
  const s = nuova(), n = incrociatore(s);
  s.invulnerabileFino = 1e9;
  const lontano = () => { s.pos[0] = n.x - 3000; s.pos[1] = 1500; s.pos[2] = n.z; passo(s, { sx: 0, sy: 0, b: 0 }); };
  for (let i = 0; i < prima; i++) lontano();
  const lx = n.fz, lz = -n.fx;
  if (tieniNave) s.mk13.push({ x: n.x + lx * distLat + n.fx * lungo, z: n.z + lz * distLat + n.fz * lungo, vx: -lx * ARMI.siluro.vel, vz: -lz * ARMI.siluro.vel, fine: s.passo + ARMI.siluro.vita });
  const salute0 = n.salute, danni0 = n.danni, ev = []; let pettina = 0, rotMax = 0;
  for (let i = 0; i < 60 * 14; i++) { s.eventi.length = 0; lontano(); ev.push(...s.eventi); pettina = Math.max(pettina, n.pettina); rotMax = Math.max(rotMax, Math.abs(n.rot)); }
  return { s, n, salute0, danni0, ev, pettina, rotMax };
}
{
  const colpo = inAcqua(100, 0, 30), manca = inAcqua(400, 900, 30), senza = inAcqua(0, 0, 30, false);
  ok(colpo.n.salute < colpo.salute0 && colpo.n.danni > colpo.danni0 && colpo.ev.includes('centro') && colpo.s.mk13.length === 0, `il siluro che entra nello scafo colpisce la nave (salute ${colpo.salute0} → ${colpo.n.salute}) e si spegne`);
  ok(manca.n.salute === manca.salute0 && manca.s.mk13.length === 1, 'il siluro che passa lontano dalla nave non fa danni e continua a correre');
  ok(senza.pettina === 0 && senza.rotMax === 0, 'senza siluri in acqua la nave non cambia rotta');
  const vede = inAcqua(400, 0, 30);
  ok(vede.pettina === 1 && vede.rotMax > 0.5, `la nave che vede arrivare il siluro «pettina la scia» (si mette quasi parallela: rot ${vede.rotMax.toFixed(2)} rad)`);
  ok(manca.pettina === 0 && manca.rotMax === 0, 'la nave non si muove per un siluro che passa a 900 m davanti alla sua prua (fuori dai 260 m)');
}

// 4. determinismo e impronta: stesso volo, stessa impronta; un siluro in acqua cambia l'impronta
{
  const a = inAcqua(100, 0, 30), b = inAcqua(100, 0, 30);
  ok(improntaStato(a.s) === improntaStato(b.s), 'stessa partita, stessa impronta (deterministica)');
  const c = inAcqua(400, 0, 30), d = inAcqua(400, 900, 30);
  ok(improntaStato(c.s) !== improntaStato(d.s), 'un siluro in acqua entra nell\'impronta (la sua posizione conta)');
}

// 5. il pezzo che parte (AR-2): ogni ordigno sganciato dice quale pezzo appeso se ne va (`pz`), così la grafica lo fa partire dal suo pilone; non entra nell'impronta
{
  const s = nuova('f4u', 'std'); s.invulnerabileFino = 1e9;
  for (let i = 0; i < 400; i++) {
    s.eventi.length = 0;
    passo(s, { sx: 0, sy: 0, b: i === 1 ? TASTO.BOMBA : i === 120 ? TASTO.GRAPPOLO : i === 240 ? TASTO.RAZZI : 0 });
  }
  ok(s.ord.b === 3 && s.ord.g === 1 && s.ord.r === 6, 'un colpo di ogni arma: 3 bombe, 1 grappolo e 6 razzi restano appesi');
  const g = nuova('f4u', 'std'); g.invulnerabileFino = 1e9;
  for (let i = 0; i < 4; i++) { g.pos[1] = 1500; passo(g, { sx: 0, sy: 0, b: i === 1 ? TASTO.BOMBA : 0 }); }
  ok(g.ordigni.length === 1 && g.ordigni[0].pz === 3, `la prima bomba su quattro parte dal pezzo 3 (pz ${g.ordigni[0] && g.ordigni[0].pz})`);
  const r = nuova('f4u', 'std'); r.invulnerabileFino = 1e9;
  for (let i = 0; i < 4; i++) { r.pos[1] = 1500; passo(r, { sx: 0, sy: 0, b: i === 1 ? TASTO.RAZZI : 0 }); }
  const prz = r.ordigni.filter(o => o.t === TIPO_ORDIGNO.RAZZO).map(o => o.pz).sort();
  ok(prz.length === 2 && prz[0] === 6 && prz[1] === 7, `la prima salva su otto razzi parte dai pezzi 6 e 7 (pz ${prz})`);
  // il siluro ha un solo pezzo
  const t2 = nuova(); t2.invulnerabileFino = 1e9; t2.pos[1] = 40; t2.vel = 60;
  for (let i = 0; i < 4; i++) passo(t2, { sx: 0, sy: 0, b: i === 1 ? TASTO.BOMBA : 0 });
  ok(t2.ordigni.length === 1 && t2.ordigni[0].pz === 0, 'il Mk 13 parte dal suo unico pezzo (pz 0)');
}

console.log(errori ? `\n${errori} controlli falliti` : '\nsiluro Mk 13: tutto ok');
process.exit(errori ? 1 : 0);

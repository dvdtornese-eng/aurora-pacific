// Scrive prove/nucleo/oro/volo-arcade.json: sequenze di 60 s volate con i moduli VERI del gioco (nuovaPartita, passo), che
// VoloArcade in Godot deve ripetere bit per bit. Dalla partita si tolgono nemici e battaglia (restano i soli numeri del
// volo) e a ogni passo si controlla che nessuna parte non copiata (urti, carrello, pista, danni) abbia toccato l'aereo.
// I comandi si salvano a tratti [passi, sx, sy, tasti]; i numeri con la virgola in esadecimale (i byte del double),
// perché la lettura del testo decimale non deve arrotondare.
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
const qui = import.meta.dirname, SIM = join(qui, '../../../app-sorgenti/aurora-squadron/pacifico/src/sim');
const { nuovaPartita, passo, regoleDi, TASTO } = await import(join(SIM, 'volo.js'));
const { sen, cos, rng, impronta } = await import(join(SIM, 'numeri.js'));
const { RILIEVI } = await import(join(SIM, 'rilievi.js'));

const PASSI = 3600, OGNI = 60;
const hex = d => { const b = Buffer.alloc(8); b.writeDoubleLE(d); return b.toString('hex'); };
const hex32 = v => v.toString(16).padStart(8, '0');
const stato = s => [...s.pos, ...s.q, ...s.qv, ...s.dir, s.vel, s.wR, s.wP, s.wY, s.rol];
const { FUOCO, TURBO, FRENO, MANOVRA } = TASTO;

// toglie tutto ciò che non è volo
function sgombera(s) {
  s.zeri = []; s.ondate = []; s.contraerea = []; s.mezzi = []; s.aTerra = []; s.navi = []; s.stormo = []; s.rinforzi = [];
  s.colpiNemici = []; s.granate = []; s.nave = null;
  s.prossimaIncursione = s.prossimoContrattacco = s.prossimoSorvolo = Infinity;
}
// rotazione del «sopra» dell'aereo, componente verticale (per i comandi che si tengono lontani dal mare)
const sopraY = s => { const [w, x, y, z] = s.qv; return 1 - 2 * (x * x + z * z); };

function sequenza(o) {
  const s = nuovaPartita(o.seme ?? 1, o.arena ? 'dogfight' : 'esplora', { aereo: o.aereo });
  sgombera(s);
  if (o.pos) { s.pos[0] = o.pos[0]; s.pos[1] = o.pos[1]; s.pos[2] = o.pos[2]; }
  const rotta = o.rotta ?? s.partenza.rotta;
  s.q = [cos(rotta / 2), 0, sen(rotta / 2), 0]; s.qv = s.q.slice();
  // la direzione, con la stessa formula di ruota(q, 0, 0, −1) di volo.js
  {
    const [w, x, y, z] = s.q, vx = 0, vy = 0, vz = -1;
    const tx = 2 * (y * vz - z * vy), ty = 2 * (z * vx - x * vz), tz = 2 * (x * vy - y * vx);
    s.dir = [vx + w * tx + (y * tz - z * ty), vy + w * ty + (z * tx - x * tz), vz + w * tz + (x * ty - y * tx)];
  }
  if (o.carb !== undefined) s.carb = o.carb;
  if (o.ali) s.ala = o.ali.slice();
  const peso = s.P.velCrociera / regoleDi(o.aereo).velCrociera;
  if (peso !== 1) throw new Error(`${o.nome}: il carico rallenta (${peso}), il campione va esteso`);
  const inizio = {
    pos: s.pos.map(hex), rotta: hex(rotta), vento: [hex(s.vento.vx), hex(s.vento.vz)], carb: hex(s.carb), ali: [hex(s.ala[0]), hex(s.ala[1])],
  };
  const gen = o.comandi(rng(o.semeComandi ?? 1));
  const comandi = [], tracce = [], stati = [];
  const viste = { manovre: new Set(), rientro: 0, muro: 0, isola: 0, tetto: 0, rolAuto: 0, secco: 0, qMin: 1e9, qMax: 0 };
  let h = 2166136261;
  for (let i = 0; i < PASSI; i++) {
    const [sx, sy, b] = gen(i, s);
    const u = comandi[comandi.length - 1];
    if (u && u[1] === sx && u[2] === sy && u[3] === b) u[0]++; else comandi.push([1, sx, sy, b]);
    passo(s, { sx, sy, b });
    if (s.schianti || s.rulla || s.carrello || s.salute !== 100 || s.guasto || s.salita || s.turb) throw new Error(`${o.nome}: al passo ${i + 1} ha agito una parte non copiata (schianti ${s.schianti}, carrello ${s.carrello}, salute ${s.salute}, quota ${s.pos[1]})`);
    h = impronta(stato(s), h);
    if ((i + 1) % OGNI === 0) tracce.push(hex32(h));
    if (i === 0 || (i + 1) % 600 === 0) stati.push({ passo: i + 1, v: stato(s).map(hex) });
    if (s.manovra) viste.manovre.add(s.manovra);
    if (s.rientro > 0) viste.rientro++;
    if (s.rolAuto) viste.rolAuto++;
    if (s.secco) viste.secco++;
    const d = Math.hypot(s.pos[0], s.pos[2] + 500); if (d > 9799.9) viste.muro++;
    if (RILIEVI.some(q => Math.hypot(s.pos[0] - q.x, s.pos[2] - q.z) < q.vieto + 0.1)) viste.isola++;
    if (s.pos[1] === (s.arena ? s.arena.tetto : 2600)) viste.tetto++;
    viste.qMin = Math.min(viste.qMin, s.pos[1]); viste.qMax = Math.max(viste.qMax, s.pos[1]);
  }
  console.log(o.nome.padEnd(22), o.aereo.padEnd(4), hex32(h), 'tratti', comandi.length, 'quota', viste.qMin.toFixed(0) + '-' + viste.qMax.toFixed(0),
    'manovre', [...viste.manovre].join(''), 'rientro', viste.rientro, 'muro', viste.muro, 'isola', viste.isola, 'tetto', viste.tetto, 'raddrizza', viste.rolAuto, 'secco', viste.secco);
  for (const k of o.copre || []) if (!(k === 'manovre' ? viste.manovre.size === 3 : viste[k] > 0)) throw new Error(`${o.nome}: non copre ${k}`);
  return { nome: o.nome, aereo: o.aereo, arena: !!o.arena, passi: PASSI, inizio, comandi, impronta: hex32(h), tracce, stati };
}

// a tratti: elenco di [secondi, sx, sy, tasti], ripetuto fino alla fine
const tratti = lista => () => {
  const v = []; for (const [sec, sx, sy, b = 0] of lista) for (let i = 0; i < Math.round(sec * 60); i++) v.push([sx, sy, b]);
  return i => v[i % v.length];
};
// diagonali con inversioni a caso (seme); sotto i 600 m si torna su
const diagonali = tasti => r => {
  let resta = 0, c = [0, 0, 0];
  return (i, s) => {
    if (--resta < 0) {
      resta = 10 + Math.floor(r() * 90);
      const lato = () => (r() < 0.5 ? -1 : 1) * (r() < 0.6 ? 100 : Math.floor(r() * 101));
      c = [lato(), lato(), tasti[Math.floor(r() * tasti.length)]];
    }
    if (s.pos[1] < 600) return sopraY(s) < 0 ? [0, 0, c[2] & ~MANOVRA] : [c[0] >> 2, 100, c[2] & ~MANOVRA];
    return c;
  };
};

// cabra fino al tetto, poi picchia col turbo fin verso i 900 m, e da capo (la direzione verticale resta fra −0,85 e 0,7)
const picchiate = () => {
  let su = true, fermo = 0;
  return (i, s) => {
    if (su && s.pos[1] === 2600 && ++fermo > 240) { su = false; fermo = 0; }
    else if (!su && s.pos[1] < 1100) su = true;
    if (su) return [0, s.dir[1] < 0.6 && sopraY(s) > 0 ? 100 : 0, TURBO];
    return [0, s.dir[1] > -0.75 && sopraY(s) > 0 ? -100 : 0, i % 1200 < 600 ? TURBO : FRENO];
  };
};

const sequenze = [
  { nome: 'crociera', aereo: 'p51', comandi: tratti([[8, 0, 0], [3, 25, 0], [5, 0, 0], [2, 0, 10], [2, 0, -10], [6, -12, 0], [4, 0, 0, FUOCO]]) },
  { nome: 'virata a fondo', aereo: 'f4u', comandi: tratti([[20, 100, 0], [20, -100, 0], [10, 100, 30], [5, 0, 0], [5, -100, -5, FRENO]]) },
  // sul mare una serie di giri, poi tirato a metà e stick lasciato da capovolti (mezzo tonneau automatico)
  { nome: 'giro della morte', aereo: 'p51', comandi: tratti([[12, 0, 100, TURBO], [3, 0, 0], [2.4, 0, 100], [6, 0, 0], [10, 8, 100], [2.2, 0, 100, TURBO], [8, 0, 0]]) },
  { nome: 'picchiata e cabrata', aereo: 'b25', pos: [-3000, 2000, -500], comandi: picchiate, copre: ['tetto'] },
  { nome: 'diagonali', aereo: 'f4u', semeComandi: 20261221, pos: [-2000, 1500, -700], comandi: diagonali([0, 0, TURBO, FRENO, FUOCO]) },
  { nome: 'manovre', aereo: 'a6m', semeComandi: 7, pos: [-1000, 1600, -500], comandi: () => (i, s) => [[0, 60, -60, 30][(i / 600 | 0) % 4], i % 900 < 120 ? 40 : 0, i % 170 < 5 ? MANOVRA : 0], copre: ['manovre'] },
  { nome: 'manovre a caso', aereo: 'p38', semeComandi: 1942, pos: [1000, 1700, -2000], comandi: diagonali([0, MANOVRA, MANOVRA | TURBO, FRENO, FUOCO]), copre: ['manovre'] },
  { nome: 'arena con rientro', aereo: 'a6m', arena: true, comandi: tratti([[25, 0, 0, TURBO], [15, 0, 0], [2, 0, 100], [8, 0, 0, TURBO], [4, 40, 20], [6, 0, 0]]), copre: ['rientro'] },
  { nome: 'arena a caso', aereo: 'b25', arena: true, seme: 5, semeComandi: 99, pos: [-100, 1500, -700], rotta: -1.5707963267948966, comandi: diagonali([0, TURBO, TURBO, MANOVRA]), copre: ['rientro'] },
  { nome: 'muri e vento', aereo: 'p47', seme: 7, pos: [7800, 1300, -500], rotta: -1.5707963267948966, comandi: tratti([[30, 0, 0, TURBO], [6, 30, 0], [10, 0, 0, TURBO], [14, -40, 0]]), copre: ['muro'] },
  { nome: 'muro del vulcano', aereo: 'p51', seme: 11, pos: [3300, 900, -4800], rotta: 0.1, comandi: tratti([[30, 0, 0, TURBO], [5, 100, 0], [25, 0, 0]]), copre: ['isola'] },
  { nome: 'serbatoio a secco', aereo: 'sbd', seme: 3, carb: 0.03, pos: [-5000, 1800, -500], comandi: tratti([[10, 20, 0, TURBO], [10, -20, 0, FRENO], [10, 60, 10]]), copre: ['secco'] },
  { nome: 'ala colpita', aereo: 'f4u', ali: [0.5, 0.25], pos: [-3000, 1500, -1500], comandi: tratti([[10, 0, 0], [8, 80, 20], [8, -80, 20], [6, 0, 0, TURBO], [2.4, 0, 100], [6, 0, 0]]) },
].map(sequenza);

writeFileSync(join(qui, '../../prove/nucleo/oro/volo-arcade.json'), JSON.stringify({ sequenze }) + '\n');
console.log('scritto prove/nucleo/oro/volo-arcade.json');

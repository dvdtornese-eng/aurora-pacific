// Aurora Squadron: Pacific 1942 — le missioni dalla parte del Giappone (16/12, regole 66). Davide: chi pilota un aereo giapponese
// non deve fare le missioni americane con la fazione invertita: difende la sua base e la sua flotta dai raid americani, scorta i
// G3M e i B5N verso le navi americane, intercetta i B-17. Le cento caselle sono le stesse (stessa simulazione, stessi numeri, stessi
// id e stelle): cambiano nome, testo e luogo, scritti qui per tipo di missione (caccia, incursione, misto, scorta, flotta, attacco)
// con i numeri veri di ogni missione. `applicaLato(si)` riscrive i testi in MISSIONI; con `false` rimette gli originali. Solo testi:
// niente di ciò che si conta nella simulazione e nel registro cambia.
import { MISSIONI, CAPITOLI } from './sim/missioni.js';
import { vestiOnori } from './onori.js';
import { vestiSquadriglia } from './squadriglia.js';

const ORIG = new Map();
// le dieci operazioni vissute dal Giappone (nome e testo): stessa campagna, vista dall'altra parte
const OPERAZIONI = [null,
  { nome: 'DAWN PATROL', testo: 'June 1942. The American carriers are somewhere north-east of the atoll. First patrols, first contacts.' },
  { nome: 'THE LONG WAVE', testo: 'The enemy has found our anchorage. Their bombers and Grummans come in waves: the fleet and the runways must hold.' },
  { nome: 'FLAK ALLEY', testo: 'Their guns have learned to hit back. Our strikes now face real anti-aircraft fire.' },
  { nome: 'SEA LANES', testo: 'Convoys feed the American advance. Cut the sea lanes, one hull at a time.' },
  { nome: 'HAWK SQUADRONS', testo: 'Their elite units are in the air. Hard difficulty from here on, and an ace with a name.' },
  { nome: 'THE AIRFIELDS', testo: 'Take the war to their runways: aircraft on the ramp, guns on the perimeter.' },
  { nome: 'CARRIER HUNT', testo: 'Find the American flat-tops. Without them there is no second wave.' },
  { nome: 'STORM FRONT', testo: 'Fighters, bombers and ships all at once. Fewer breaks, bigger numbers.' },
  { nome: 'BLACK SKY', testo: 'The sky fills with smoke and black tails. The enemy is throwing everything in.' },
  { nome: 'THE LAST OPERATION', testo: 'Everything that is left, on both sides. The fleet is decided here.' },
];
const tipoDi = m => m.attacco ? 'A' : m.eventi.some(e => e.tipo === 'flotta') ? 'F' : m.eventi.some(e => e.tipo === 'scorta') ? 'S'
  : m.eventi.some(e => e.tipo === 'incursione') ? (m.ondate.length ? 'M' : 'I') : 'C';
// i nomi legati a una fazione (un asso, un bombardiere) si cambiano; gli altri restano
const NOMI = {
  'BOMBERS INBOUND': 'RAIDERS INBOUND', 'STRAY BOMBERS': 'STRAY RAIDERS', 'FORTRESS ESCORT': 'BETTY ESCORT', 'LAST FORTRESS': 'LAST BETTY',
  'FORTRESS SHIELD': 'BETTY SHIELD', "MIDWAY'S DEFENDER": 'DEFENDER OF THE FLEET', 'MIDWAY, ONCE MORE': 'ONE MORE WAVE', 'NELL ALLEY': 'FORTRESS ALLEY',
  "KAGE'S FLIGHT": "COLE'S FLIGHT", 'ACE HOSHI': 'ACE MILLER', 'ACE RYU AND THE BLACK TAILS': 'ACE REYES AND THE BLACK TAILS', 'THE FORTRESS AIRFIELD': 'THE FORWARD AIRFIELD',
  'RELIEF FLIGHT': 'SUPPLY FLIGHT', 'RUNWAY DEFENSE': 'RUNWAY GUARD',
};
const LUOGHI = [[/THE FLEET, MIDWAY LAGOON/, 'OUR FLEET, THE ANCHORAGE'], [/MIDWAY LAGOON/, 'OUR LAGOON'], [/ENEMY /, 'AMERICAN '], [/EASTERN ISLAND/, 'THE AIRFIELD ISLAND'], [/SPIT ISLAND/, 'THE SEAPLANE BASE'], [/SAND ISLAND/, 'THE SEAPLANE BASE']];
const pick = (l, i) => l[i % l.length];
const somma = a => a.reduce((x, y) => x + y, 0);

function testoGiap(m, i, t) {
  const zeri = somma(m.ondate), inc = m.eventi.find(e => e.tipo === 'incursione'), n = inc ? inc.bombardieri : 0, sc = inc ? inc.scorta : 0;
  const hunters = m.eventi.filter(e => e.tipo === 'caccia').reduce((x, e) => x + (e.n || 0), 0), sil = m.eventi.filter(e => e.tipo === 'siluranti').reduce((x, e) => x + (e.n || 0), 0);
  const gruppi = m.ondate.length;
  switch (t) {
    case 'C': return pick([
      `American fighters are sweeping over our anchorage: ${zeri} Grummans in ${gruppi} groups. Take off and clear the sky before they reach the fleet.`,
      `Corsairs and Mustangs on a fighter sweep over the lagoon, ${zeri} of them in ${gruppi} waves. Break each wave and keep the base safe.`,
      `A patrol over the outer reef: ${zeri} American fighters looking for a fight. Give them one, and send the survivors home.`,
      `Yankee fighters are probing our defences, ${zeri} in ${gruppi} groups. Hit them hard, one wave at a time.`], i);
    case 'I': return pick([
      `American heavy bombers are inbound on our airfield: ${n} Fortresses and Avengers, ${sc} fighters covering them. Break the formation before the bombs fall.`,
      `A Fortress stream is heading for the runways, ${n} bombers with ${sc} escorts. Intercept them over the reef, the nearer the better.`,
      `${n} American bombers have been seen over the lagoon with ${sc} escorts. Get to altitude and stop them: the runways must hold.`,
      `Radar shows a bomber raid on our field: ${n} aircraft, ${sc} escorts. Every bomber that reaches the island costs us a runway.`], i);
    case 'M': return pick([
      `American fighters come first, ${zeri} of them, then a bomber stream of ${n} behind them. You cannot be everywhere: choose well.`,
      `Grummans clear the sky and ${n} bombers follow with ${sc} escorts. Hold the fighters off, then break the raid.`,
      `Two attacks in one: ${zeri} American fighters over the lagoon and a raid of ${n} bombers right behind. Save the base and the fleet.`,
      `A combined American strike: fighters first, then ${n} Fortresses and Avengers. Whoever holds the screen holds the runways.`], i);
    case 'S': return pick([
      `Three G3M bombers are circling over the lagoon, waiting for the strike order against the American fleet. Keep the Grummans off them.`,
      `Our Betties are heading out to strike the enemy ships. American hunters are already on their track: keep the bombers alive.`,
      `A bomber strike on the American carriers forms up over the lagoon. ${hunters} hunters will try to break it up: cover them.`,
      `G3M bombers carry the war to the Yankee fleet. Stay close, fly the cover, and bring them home.`], i);
    case 'F': return pick([
      `American torpedo planes are low on the water, heading for our carrier: ${sil}-plane waves, more than one. Do not let them through.`,
      `Our carrier is under attack from the sea: Avengers skimming the waves${inc ? ', with bombers high above' : ''}. Stop them before they drop.`,
      `Defend the fleet: American torpedo bombers on the deck, wave after wave. The carrier must stay afloat.`,
      `The flagship is the target: torpedo planes low, ${inc ? 'Fortresses high, ' : ''}and no second chance. Shield her.`], i);
    default: {   // 'A' attacco
      const nav = m.obiettivi.find(o => o.tipo === 'navi'), ter = m.obiettivi.find(o => o.tipo === 'terra');
      if (/CARRIER/.test(m.zona.luogo)) return pick([`The American carrier group has been found. Escorts will burn your bombs: go for the destroyers and cruisers first, then the carriers.`, `Strike the American flat tops. Their escorts are thick: sink ${nav ? nav.n : 3} ships before the fuel runs out.`], i);
      if (/CONVOY/.test(m.zona.luogo)) return pick([`An American convoy is crossing the open sea. Sink ${nav ? nav.n : 3} ships and the island stays cut off.`, `Their supply ships are running for the island. Sink ${nav ? nav.n : 3} of them and the garrison goes hungry.`], i);
      if (nav) return `American ships in the lane: sink ${nav.n} of them. Escort guns will answer, so come in low and fast.`;
      return pick([`An American airfield. Burn ${ter ? ter.n : 6} aircraft and vehicles on the ground and silence the guns.`, `The enemy field where the raids are staged: bomb the ramp, the hangars and the anti-aircraft guns.`], i);
    }
  }
}

export function applicaLato(si) {
  vestiOnori(si); vestiSquadriglia(si);   // (regole 79) gradi, livree e compagni della Marina imperiale
  for (const c of CAPITOLI) {
    if (!ORIG.has('cap' + c.id)) ORIG.set('cap' + c.id, { nome: c.nome, testo: c.testo });
    const o = ORIG.get('cap' + c.id), g = OPERAZIONI[c.id];
    c.nome = si && g ? g.nome : o.nome; c.testo = si && g ? g.testo : o.testo;
  }
  MISSIONI.forEach((m, i) => {
    if (!ORIG.has(m.id)) ORIG.set(m.id, { nome: m.nome, testo: m.testo, zona: m.zona });
    const o = ORIG.get(m.id);
    if (!si) { m.nome = o.nome; m.testo = o.testo; m.zona = o.zona; return; }
    m.nome = NOMI[o.nome] || o.nome;
    m.testo = testoGiap(m, i, tipoDi(m));
    let l = o.zona.luogo; for (const [da, a] of LUOGHI) l = l.replace(da, a);
    m.zona = { ...o.zona, luogo: l };
  });
}

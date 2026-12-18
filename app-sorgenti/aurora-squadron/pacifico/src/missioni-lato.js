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
// (regole 86) dalla parte giapponese gli assi nemici sono americani, con nome, livrea (la tinta resta) e frasi proprie: stessa sim, stessi
// numeri. Chiave = il nome dell'asso giapponese in sim/missioni-dati.js. Nomi inventati, non di persone reali.
const ASSI_USA = {
  'ACE KAGE': { nome: 'ACE COLE', sfida: 'Stay off him, boys. Cole takes this Zero alone.', perso: 'Cole... going in. Tell the carrier I tried.', frase: 'This is Cole. I have flown every sea of this war. Come on, Zero.' },
  'ACE HOSHI': { nome: 'ACE MILLER', sfida: 'Miller flies alone now. Clear the sky, all of you.', perso: 'Miller is hit. Twelve... was not enough.', frase: 'Miller here. Twelve of your pilots have fallen to me. You will be the thirteenth.' },
  'ACE IWAO': { nome: 'ACE TREMAINE', sfida: 'Stay clear, boys. Nobody touches my carrier.', perso: 'Tremaine is down. The carrier is on her own.', frase: 'Tremaine, guard of the carrier. Nobody drops a bomb on my deck.' },
  'ACE SHIRO': { nome: 'ACE DELANEY', sfida: 'Wingmen, hold off. Orange wing flies alone today.', perso: 'Delaney falls. The storm goes on without him.', frase: 'Delaney, orange wing. Count your bullets, Zero; I count my kills.' },
  'ACE RYU': { nome: 'ACE REYES', sfida: 'Black Tails, stand back. This duel belongs to Reyes.', perso: 'Reyes is down. The Black Tails fly on.', frase: 'Reyes of the Black Tails. Your carrier ends here, Sakura Leader.' },
  "ADMIRAL'S WINGMAN": { nome: "COMMODORE'S WINGMAN", sfida: "Fall back, all of you. The Commodore's wingman fights alone.", perso: 'The wingman is gone. Tell the Commodore...', frase: "Commodore's wingman. We turn the Japanese fleet to ash today, or we do not turn back at all." },
  // (regole 117) gli assi di metà campagna (op4m7, op5m9, op6m7, op7m8) hanno la loro tinta: dal lato giapponese diventano assi americani
  'ACE TAKEDA': { nome: 'ACE HARLAN', sfida: 'Jade wing takes the Zeros. Hold the circle, Harlan flies this one.', perso: 'Harlan is hit... the jade wing goes down.', frase: 'Harlan, jade wing. They call me the Heron. Let us see you try.' },
  'ACE SORA': { nome: 'ACE QUINN', sfida: 'Silver wing speaking. Keep clear, boys, I want him alone.', perso: 'Quinn falling. Tell the carrier... silver wing is out.', frase: 'This is Quinn, silver wing. I do not miss twice.' },
  'ACE MORI': { nome: 'ACE BRAXTON', sfida: 'Bronze wing on him. All fighters, break off and watch.', perso: 'Braxton is down. The bronze wing is finished.', frase: 'Braxton, bronze wing. Forty victories over the Solomons. Come closer.' },
  'ACE HAYATE': { nome: 'ACE GALE', sfida: 'Gale here. Let the young ones stay out of this fight.', perso: 'Gale... the wind has dropped.', frase: 'Gale, the storm wing. Last flight before the carrier group: make it count.' },
};
// il colore con cui il briefing presenta l'asso di metà campagna (lo dice solo il testo: la sim non lo legge)
const COLORE_ASSO = { 'ACE TAKEDA': 'jade', 'ACE SORA': 'silver', 'ACE MORI': 'bronze', 'ACE HAYATE': 'teal' };
// (regole 89) cinque missioni «storiche» del lato giapponese: stesse caselle e stessi obiettivi (la sim non cambia), ma con un nome,
// un luogo e un ordine propri, scritti sulla guerra vista da Rabaul e dalle isole del sud
const SPECIALI = {
  op6m2: { nome: 'HENDERSON FIELD', luogo: 'HENDERSON FIELD, SOUTHEAST ISLAND', testo: () => 'The American fighters that hunt our convoys take off from Henderson Field. Destroy the 4 aircraft parked on the ramp and silence 4 of the guns that cover them.',
    obiettivi: [{ tipo: 'aerei', n: 4 }, { tipo: 'cannoni', n: 4 }] },
  op8m8: { nome: 'THE CACTUS GUNS', luogo: 'CACTUS FIELD, GUN BELT', testo: m => `The guns around the field have sunk too many of our bombers. Silence ${m.obiettivi.find(o => o.tipo === 'cannoni').n} of them so the next wave can get in.` },
  op5m5: { nome: 'BETTY ESCORT TO LUNGA', luogo: 'LUNGA ROADS, SOUTH REEF', testo: () => 'Six Bettys fly to Lunga Roads in daylight, and you are the only escort they have. American fighters will come up to meet them: at least 4 of the 6 must come back.',
    eventi: m => m.eventi.map(e => (e.tipo === 'scorta' ? { ...e, n: 6 } : e)), obiettivi: [{ tipo: 'scorta', vivi: 4 }], stelle: m => [{ tipo: 'b17', n: 6 }, m.stelle[1]] },
  op4m9: { nome: 'THE RABAUL WATCH', luogo: 'RABAUL, EAST LAGOON', testo: m => { const e = m.eventi.find(x => x.tipo === 'incursione'); return `Fortresses are over Rabaul again: ${e ? e.bombardieri : 6} of them, with ${e ? e.scorta : 0} fighters in cover. Every bomber that gets through costs us a runway and a ship. Hold the sky over the harbor.`; } },
};
const pick = (l, i) => l[i % l.length];
const somma = a => a.reduce((x, y) => x + y, 0);

function testoGiap(m, i, t, originale) {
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
      if (m.obiettivi.some(o => o.tipo === 'portaerei')) return originale;   // «One of their carriers…» vale per entrambi i lati: l'obiettivo è una sola nave, non tre
      if (/CARRIER/.test(m.zona.luogo)) return pick([`The American carrier group has been found. Escorts will burn your bombs: go for the destroyers and cruisers first, then the carriers.`, `Strike the American flat tops. Their escorts are thick: sink ${nav ? nav.n : 3} ships before the fuel runs out.`], i);
      if (/CONVOY/.test(m.zona.luogo)) return pick([`An American convoy is crossing the open sea. Sink ${nav ? nav.n : 3} ships and the island stays cut off.`, `Their supply ships are running for the island. Sink ${nav ? nav.n : 3} of them and the garrison goes hungry.`], i);
      if (nav) return `American ships in the lane: sink ${nav.n} of them. Escort guns will answer, so come in low and fast.`;
      return pick([`An American airfield. Burn ${ter ? ter.n : 6} aircraft and vehicles on the ground and silence the guns.`, `The enemy field where the raids are staged: bomb the ramp, the hangars and the anti-aircraft guns.`], i);
    }
  }
}

export function applicaLato(si) {
  vestiOnori(si); vestiSquadriglia(si);   // (regole 79) gradi, livree, medaglie e compagni della Marina imperiale
  for (const c of CAPITOLI) {
    if (!ORIG.has('cap' + c.id)) ORIG.set('cap' + c.id, { nome: c.nome, testo: c.testo });
    const o = ORIG.get('cap' + c.id), g = OPERAZIONI[c.id];
    c.nome = si && g ? g.nome : o.nome; c.testo = si && g ? g.testo : o.testo;
  }
  MISSIONI.forEach((m, i) => {
    if (!ORIG.has(m.id)) ORIG.set(m.id, { nome: m.nome, testo: m.testo, zona: m.zona, asso: m.asso ? { ...m.asso } : null, obiettivi: m.obiettivi, eventi: m.eventi, stelle: m.stelle });
    const o = ORIG.get(m.id);
    if (m.asso && o.asso) Object.assign(m.asso, si && ASSI_USA[o.asso.nome] ? ASSI_USA[o.asso.nome] : o.asso);   // (regole 86) gli assi
    m.obiettivi = o.obiettivi; m.eventi = o.eventi; m.stelle = o.stelle;   // (regole 95) gli obiettivi propri del lato giapponese tornano come prima
    if (!si) { m.nome = o.nome; m.testo = o.testo; m.zona = o.zona; return; }
    m.nome = NOMI[o.nome] || o.nome;
    m.testo = testoGiap(m, i, tipoDi(m), o.testo);
    if (o.asso && ASSI_USA[o.asso.nome]) m.testo += o.asso.nome in COLORE_ASSO ? ` ${m.asso.nome} flies with them, ${COLORE_ASSO[o.asso.nome]} markings: he will challenge you on the radio.` : ` ${m.asso.nome} leads them and will challenge you on the radio.`;
    let l = o.zona.luogo; for (const [da, a] of LUOGHI) l = l.replace(da, a);
    m.zona = { ...o.zona, luogo: l };
    const sp = SPECIALI[m.id]; if (sp) { m.nome = sp.nome; m.testo = sp.testo(m); m.zona = { ...o.zona, luogo: sp.luogo };
      if (sp.eventi) m.eventi = sp.eventi(m); if (sp.obiettivi) m.obiettivi = sp.obiettivi; if (sp.stelle) m.stelle = sp.stelle(m); }   // (regole 89)
  });
}

// Aurora Squadron: Pacific 1942 — i dati delle missioni della campagna: le nove scritte a mano, il generatore con la tabella di
// difficoltà (D2, W10 tappa 1) e le cento missioni in dieci operazioni (D3, W10 tappa 2). Solo dati e funzioni pure: non importa
// niente dal resto della simulazione, così missioni.js può importarlo senza giri (la forma di una missione è spiegata là).

// Le nove missioni. livello 1 = sempre al livello difficile (capitolo III); 0 = quello scelto nelle impostazioni.
// I numeri sono di gioco, scelti per la prova: si regolano qui.
const A_MANO = [
  {
    id: 'scramble', capitolo: 1, nome: 'SCRAMBLE', livello: 0,
    zona: { cx: -4200, cz: -700, luogo: 'SAND ISLAND' },
    testo: 'Zeros over the lagoon. Get airborne and clear the sky before they reach the seaplane base.',
    ondate: [2, 3], primaOndata: 2.5, eventi: [],
    obiettivi: [{ tipo: 'zeri' }],
    stelle: [{ tipo: 'tempo', s: 180 }, { tipo: 'integro' }],
  },
  {
    id: 'bombers', capitolo: 1, nome: 'BOMBERS INBOUND', livello: 0,
    zona: { cx: -200, cz: -1700, luogo: 'NORTH OF EASTERN ISLAND' },
    testo: 'A formation of Nell bombers is heading for Eastern Island. Break it up before they reach the runways.',
    ondate: [2], primaOndata: 50, eventi: [{ a: 15, tipo: 'incursione', lontano: 2400, bombardieri: 6, scorta: 4 }],
    obiettivi: [{ tipo: 'bombardieri', n: 3 }],
    stelle: [{ tipo: 'bombe', max: 8 }, { tipo: 'bombardieri', n: 6 }],
  },
  {
    id: 'fortress', capitolo: 1, nome: 'FORTRESS ESCORT', livello: 0,
    zona: { cx: -2800, cz: -3400, luogo: 'NORTH LAGOON' },
    testo: 'Three B-17s are circling over the lagoon, waiting for the strike order. Keep the Zeros off them.',
    ondate: [2], primaOndata: 30,
    eventi: [{ a: 3, tipo: 'scorta', durata: 150 }, { a: 20, tipo: 'caccia', n: 3 }, { a: 70, tipo: 'caccia', n: 2 }, { a: 115, tipo: 'caccia', n: 3 }],
    obiettivi: [{ tipo: 'scorta', vivi: 1 }],
    stelle: [{ tipo: 'b17', n: 3 }, { tipo: 'abbattuti', n: 7 }],
  },
  {
    id: 'twofronts', capitolo: 2, nome: 'TWO FRONTS', livello: 0,
    zona: { cx: -1200, cz: 900, luogo: 'SOUTH LAGOON' },
    testo: 'Zeros in the lagoon and a bomber stream right behind them. You cannot be everywhere: choose well.',
    ondate: [3, 3], primaOndata: 2.5, eventi: [{ a: 45, tipo: 'incursione', bombardieri: 9, scorta: 6 }],
    obiettivi: [{ tipo: 'zeri' }, { tipo: 'bombardieri', n: 4 }],
    stelle: [{ tipo: 'bombe', max: 12 }, { tipo: 'tempo', s: 300 }],
  },
  {
    id: 'sharpshooter', capitolo: 2, nome: 'SHARPSHOOTER', livello: 0,
    zona: { cx: -4800, cz: -3600, luogo: 'NORTH-WEST REEF' },
    testo: 'The gun camera is rolling. Three pairs of Zeros: make every burst count.',
    ondate: [2, 2, 2], primaOndata: 2.5, eventi: [],
    obiettivi: [{ tipo: 'zeri' }],
    stelle: [{ tipo: 'precisione', p: 0.2 }, { tipo: 'tempo', s: 240 }],
  },
  {
    id: 'holdtheline', capitolo: 2, nome: 'HOLD THE LINE', livello: 0,
    zona: { cx: 400, cz: 1200, luogo: 'SOUTH OF EASTERN ISLAND' },
    testo: 'Two bomber formations, one after the other. Stop enough of them and the runways survive.',
    ondate: [], primaOndata: 0,
    eventi: [{ a: 15, tipo: 'incursione', bombardieri: 12, scorta: 8 }, { a: 140, tipo: 'incursione', bombardieri: 6, scorta: 4 }],
    obiettivi: [{ tipo: 'bombardieri', n: 8 }],
    stelle: [{ tipo: 'bombe', max: 16 }, { tipo: 'integro' }],
  },
  {
    id: 'hornets', capitolo: 3, nome: "HORNETS' NEST", livello: 1,
    zona: { cx: -300, cz: -4400, luogo: 'NORTH-EAST LAGOON' },
    testo: 'Their best pilots, in growing numbers. Three waves, hard difficulty.',
    ondate: [3, 4, 5], primaOndata: 2.5, eventi: [],
    obiettivi: [{ tipo: 'zeri' }],
    stelle: [{ tipo: 'tempo', s: 420 }, { tipo: 'integro' }],
  },
  {
    id: 'lastfortress', capitolo: 3, nome: 'LAST FORTRESS', livello: 1,
    zona: { cx: -800, cz: 3700, luogo: 'OPEN OCEAN, SOUTH OF THE REEF' },
    testo: 'The last B-17s on the island must get away. Three hunter groups are coming for them.',
    ondate: [3, 3], primaOndata: 10,
    eventi: [{ a: 3, tipo: 'scorta', durata: 180 }, { a: 25, tipo: 'caccia', n: 3 }, { a: 85, tipo: 'caccia', n: 3 }, { a: 145, tipo: 'caccia', n: 4 }],
    obiettivi: [{ tipo: 'scorta', vivi: 1 }],
    stelle: [{ tipo: 'b17', n: 2 }, { tipo: 'integro' }],
  },
  {
    id: 'defender', capitolo: 3, nome: "MIDWAY'S DEFENDER", livello: 1,
    zona: { cx: -2000, cz: -700, luogo: 'MIDWAY LAGOON' },
    testo: 'Everything they have left: Zeros, a big formation and a second strike. The battle is decided here.',
    ondate: [3, 4], primaOndata: 2.5,
    eventi: [{ a: 60, tipo: 'incursione', bombardieri: 12, scorta: 8 }, { a: 200, tipo: 'incursione', bombardieri: 9, scorta: 6 }],
    obiettivi: [{ tipo: 'zeri' }, { tipo: 'bombardieri', n: 10 }],
    stelle: [{ tipo: 'bombe', max: 12 }, { tipo: 'integro' }],
  },
  // ---- le missioni d'attacco (D1, regole 31): si bombarda, si lanciano i razzi ----
  {
    id: 'convoy', capitolo: 2, nome: 'CONVOY STRIKE', livello: 0, attacco: true, operazione: 2, scenario: 4,
    zona: { cx: 1750, cz: 2750, luogo: 'SOUTH-EAST SEA LANE' },
    testo: 'A Japanese troop convoy is steaming for the atoll. Sink two ships before they unload: bombs for the hulls, rockets for the escorts.',
    ondate: [2], primaOndata: 70, eventi: [],
    obiettivi: [{ tipo: 'navi', n: 2 }],
    stelle: [{ tipo: 'tempo', s: 300 }, { tipo: 'integro' }],
  },
  {
    id: 'basestrike', capitolo: 2, nome: 'BASE STRIKE', livello: 0, attacco: true, operazione: 2, scenario: 1,
    zona: { cx: 2650, cz: -1480, luogo: 'ENEMY AIRFIELD' },
    testo: 'Their forward airfield is full of parked aircraft. Hit it from the air before the next raid takes off.',
    ondate: [], primaOndata: 0, eventi: [],
    obiettivi: [{ tipo: 'terra', n: 6 }],
    stelle: [{ tipo: 'cannoni', n: 4 }, { tipo: 'ordigni', max: 10 }],
  },
];

// ---- (D2, W10 tappa 1) il generatore e la tabella di difficoltà ----
// Le missioni nuove non si scrivono una per una: ogni specifica dice di che tipo è (caccia, incursione, scorta, attacco), a che
// difficoltà (da 1, la più facile, a 6, riga della tabella qui sotto), dove si vola e il testo; il resto (quanti nemici, i tempi
// delle stelle) lo dà la tabella, così la difficoltà sale piano da una missione all'altra e la si regola in un posto solo.
//   ondate  gli Zero (come ondate di una missione) · inc  [bombardieri, scorta] di un'incursione · caccia  Zero per gruppo
//   in una scorta · tempo  secondi per la stella 'tempo'
export const DIFFICOLTA = [null,
  { ondate: [2, 2],       inc: [6, 4],   caccia: 3, tempo: 210 },
  { ondate: [2, 3],       inc: [8, 5],   caccia: 3, tempo: 230 },
  { ondate: [3, 3],       inc: [9, 6],   caccia: 3, tempo: 250 },
  { ondate: [3, 3, 3],    inc: [10, 6],  caccia: 4, tempo: 280 },
  { ondate: [3, 4, 3],    inc: [12, 8],  caccia: 4, tempo: 320 },
  { ondate: [4, 4, 4],    inc: [12, 8],  caccia: 5, tempo: 380 },
  // (D3) le righe 7-12 servono alle operazioni III-X; i bombardieri restano a 14+10 al massimo (il telefono)
  { ondate: [4, 4, 4, 3], inc: [12, 8],  caccia: 5, tempo: 420 },
  { ondate: [4, 5, 4, 3], inc: [14, 10], caccia: 5, tempo: 450 },
  { ondate: [5, 5, 4, 4], inc: [14, 10], caccia: 6, tempo: 480 },
  { ondate: [5, 5, 5, 4], inc: [14, 10], caccia: 6, tempo: 520 },
  { ondate: [5, 6, 5, 4], inc: [14, 10], caccia: 6, tempo: 560 },
  { ondate: [6, 6, 5, 5], inc: [14, 10], caccia: 7, tempo: 600 },
];
function generaMissione(g) {
  const T = DIFFICOLTA[g.d];
  const m = { id: g.id, capitolo: g.capitolo, nome: g.nome, livello: g.livello ? 1 : 0, operazione: g.operazione, zona: g.zona, testo: g.testo, difficolta: g.d,
    ondate: [], primaOndata: 2.5, eventi: [], obiettivi: [], stelle: [] };
  if (g.tipo === 'caccia') {
    m.ondate = g.d >= 9 ? T.ondate.slice(0, 2).map(n => Math.max(3, n - 1)) : T.ondate; m.obiettivi = [{ tipo: 'zeri' }];
    m.stelle = [{ tipo: 'tempo', s: T.tempo }, { tipo: 'integro' }];
  } else if (g.tipo === 'incursione') {
    m.ondate = g.zeri ? [T.ondate[0]] : []; m.primaOndata = g.zeri ? 50 : 0;
    m.eventi = [{ a: 15, tipo: 'incursione', lontano: 2600, bombardieri: T.inc[0], scorta: T.inc[1] }];
    m.obiettivi = [{ tipo: 'bombardieri', n: Math.ceil(T.inc[0] / 2) }];
    m.stelle = [{ tipo: 'bombe', max: Math.ceil(T.inc[0] * 1.3) }, { tipo: 'bombardieri', n: T.inc[0] }];
  } else if (g.tipo === 'scorta') {
    m.ondate = [2]; m.primaOndata = 30;
    const nc = Math.max(2, Math.ceil(T.caccia * (g.d >= 8 ? 0.45 : 0.67)));   // (regole 81) 3 ondate di T.caccia Zero sui B-17 non le fermava nessuno (il pilota automatico: 0 su 11 missioni di scorta)
    m.eventi = [{ a: 3, tipo: 'scorta', durata: 150, ...(g.nScorta ? { n: g.nScorta } : {}) }, { a: 25, tipo: 'caccia', n: nc }, { a: 75, tipo: 'caccia', n: nc }, { a: 120, tipo: 'caccia', n: nc }];
    m.obiettivi = [{ tipo: 'scorta', vivi: g.vivi || 1 }];
    m.stelle = [{ tipo: 'b17', n: g.nScorta || 3 }, { tipo: 'abbattuti', n: 2 + 3 * nc - 1 }];
  } else if (g.tipo === 'flotta') {
    // (42) difesa della flotta: la portaerei amica nella laguna, aerosiluranti B5N a pelo d'acqua a ondate; con `bomb`
    // anche una formazione di G3M che la bombarda dall'alto (con mitraglieri di coda) e la scorta di Zero. Stelle: la nave
    // sana (≥ 70% di scafo) e il tempo
    const n = Math.max(3, Math.min(6, 2 + Math.floor(g.d / 2)));
    m.ondate = g.zeri ? T.ondate.slice(0, 1) : []; m.primaOndata = 60;
    m.eventi = [{ a: 0, tipo: 'flotta' }];
    if (g.bomb) m.eventi.push({ a: 12, tipo: 'incursione', lontano: 2400, bombardieri: Math.min(T.inc[0], 10), scorta: Math.min(T.inc[1], 6), nave: true }, { a: 75, tipo: 'siluranti', lontano: 3000 + 700 * n, n });
    else {
      m.eventi.push({ a: 12, tipo: 'siluranti', lontano: 3000 + 700 * n, n });
      m.eventi.push({ a: 100 + 10 * n, tipo: 'siluranti', lontano: 3000 + 700 * n, n });
      if (g.d >= 8) m.eventi.push({ a: 190 + 10 * n, tipo: 'siluranti', lontano: 3000 + 700 * n, n });
    }
    m.obiettivi = [{ tipo: 'flotta' }, ...(g.zeri ? [{ tipo: 'zeri' }] : [])];
    m.stelle = [{ tipo: 'nave', min: 70 }, { tipo: 'tempo', s: T.tempo }];
  } else if (g.tipo === 'misto') {
    // Zero nel cielo e, poco dopo, i bombardieri: bisogna scegliere
    m.ondate = T.ondate.slice(0, 2); m.eventi = [{ a: 45, tipo: 'incursione', lontano: 3600, bombardieri: T.inc[0], scorta: T.inc[1] }];
    m.obiettivi = [{ tipo: 'zeri' }, { tipo: 'bombardieri', n: Math.ceil(T.inc[0] / 2) }];
    m.stelle = [{ tipo: 'bombe', max: Math.ceil(T.inc[0] * 1.3) }, { tipo: 'integro' }];
  } else if (g.tipo === 'sbarco') {
    // (regole 72) lo sbarco anfibio: N mezzi verso la spiaggia della base nemica (sim/sbarco.js), Zero a ondate che li mitragliano
    m.attacco = true; m.scenario = 1; m.sbarco = g.sbarco; m.ondate = T.ondate.slice(0, 2); m.primaOndata = 55;
    m.obiettivi = [{ tipo: 'sbarco', n: g.sbarco - 1 }];
    m.stelle = [{ tipo: 'tempo', s: 300 }, { tipo: 'integro' }];
  } else {   // 'attacco': i bersagli e le stelle li dà la specifica
    m.attacco = true; m.scenario = g.scenario; m.ondate = g.zeri ? [Math.max(3, T.ondate[0] - (g.d >= 9 ? 3 : 0))] : []; m.primaOndata = 70;
    m.obiettivi = g.obiettivi; m.stelle = g.stelle;
  }
  if (g.sommergibili) m.sommergibili = g.sommergibili;   // (regole 66)
  return m;
}

// ---- le missioni nuove (D2) ----
const NUOVE = [
  { id: 'northpatrol', capitolo: 1, operazione: 1, d: 1, tipo: 'caccia', sommergibili: 2, nome: 'NORTH PATROL', zona: { cx: -3000, cz: -5500, luogo: 'NORTH OF THE REEF' },
    testo: 'A routine patrol far out on the northern edge of the atoll. Two pairs of Zeros are sniffing around: send them home.' },
  { id: 'strays', capitolo: 1, operazione: 1, d: 1, tipo: 'incursione', nome: 'STRAY BOMBERS', zona: { cx: -6500, cz: -1500, luogo: 'WEST OF SAND ISLAND' },
    testo: 'A handful of Nell bombers lost their way and are drifting over the western reef. They still carry their bombs.' },
  { id: 'dusk', capitolo: 1, operazione: 1, d: 2, tipo: 'caccia', sommergibili: 2, nome: 'DUSK PATROL', zona: { cx: -5500, cz: 1500, luogo: 'WEST REEF, AT DUSK' },
    testo: 'Last patrol of the day. The light is going and so are the Zeros: five of them, in two groups.' },
  { id: 'relief', capitolo: 2, operazione: 2, d: 3, tipo: 'scorta', nome: 'RELIEF FLIGHT', zona: { cx: -2500, cz: 2000, luogo: 'SOUTH OF SPIT ISLAND' },
    testo: 'Three B-17s are ferrying supplies to the atoll. Hunters are already on their track: keep the bombers alive.' },
  { id: 'screen', capitolo: 2, operazione: 2, d: 4, tipo: 'incursione', zeri: true, nome: 'THE SCREEN', zona: { cx: -1000, cz: -3000, luogo: 'NORTH OF THE LAGOON' },
    testo: 'Zeros come first to clear the sky, then the bombers. Whoever holds the screen holds the runways.' },
  { id: 'blackhawk', capitolo: 3, operazione: 2, d: 5, tipo: 'caccia', livello: 1, nome: 'BLACK HAWKS', zona: { cx: -5500, cz: -5000, luogo: 'OUTER REEF, NORTH-WEST' },
    testo: 'An elite squadron with black tails. Hard difficulty: they fly better than the rest and they know it.' },
  { id: 'ironwall', capitolo: 3, operazione: 2, d: 6, tipo: 'misto', livello: 1, nome: 'IRON WALL', zona: { cx: -1500, cz: -6000, luogo: 'FAR NORTH, BEYOND THE REEF' },
    testo: 'The biggest strike yet: Zeros in three waves and a bomber stream behind them. Everything they have, all at once.' },
  // le due d'attacco nuove: un gruppo di portaerei e un secondo campo d'aviazione (si bombarda: tasti 1, 2 e 3)
  { id: 'carriergroup', capitolo: 2, operazione: 2, d: 4, tipo: 'attacco', nome: 'CARRIER GROUP', scenario: 2, zeri: true, zona: { cx: 3750, cz: 1250, luogo: 'THE CARRIER GROUP' },
    testo: 'Their carrier group has been found east of Midway. Escorts will burn your bombs: go for the destroyers and cruisers first.',
    obiettivi: [{ tipo: 'navi', n: 3 }], stelle: [{ tipo: 'tempo', s: 420 }, { tipo: 'integro' }] },
  { id: 'farfield', capitolo: 2, operazione: 2, d: 3, tipo: 'attacco', nome: 'FAR AIRFIELD', scenario: 4, zona: { cx: 4700, cz: -300, luogo: 'ENEMY FAR AIRFIELD' },
    testo: 'A second airfield, far east, where the raids are staged. Burn the aircraft on the ramp and silence the guns.',
    obiettivi: [{ tipo: 'terra', n: 5 }], stelle: [{ tipo: 'cannoni', n: 4 }, { tipo: 'ordigni', max: 9 }] },
].map(generaMissione);

// ---------------------------------------------------------------------------------------------------------------------
// (D3, W10 tappa 2) le cento missioni: dieci operazioni da dieci. Le prime due sono le venti di D2 (l'ordine qui sotto); le
// altre otto hanno nove missioni generate (un piano di nove lettere per operazione) e un finale scritto a mano.
//   c caccia · i incursione · s scorta · m misto (Zero e bombardieri) · N attacco alle navi · T attacco a terra · G cannoni
// Dall'operazione III le missioni d'attacco hanno la contraerea che fa danno (D4, sim/nemici.js).
// ---------------------------------------------------------------------------------------------------------------------
import { ZONE_GENERATE } from './zone-dati.js';
import { SCENARI, ARENA } from './mondo.js';

const ORDINE_I_II = [
  'scramble', 'northpatrol', 'bombers', 'strays', 'dusk', 'fortress', 'convoy', 'relief', 'farfield', 'twofronts',
  'sharpshooter', 'holdtheline', 'basestrike', 'carriergroup', 'screen', 'hornets', 'blackhawk', 'lastfortress', 'defender', 'ironwall',
];
// operazioni III-X: nove lettere e il nome del finale
const PIANI = {
  3: 'cNicTsmGi', 4: 'cNiNsNmci', 5: 'ccicsmcTm', 6: 'cTiGsTmTi', 7: 'cNiNmNscN', 8: 'mcNiTsmGc', 9: 'imcsimcNT', 10: 'miscNTGmi',
};
const NOMI = {
  c: ['SKY SWEEP', 'HIGH PATROL', 'LAGOON CLEARANCE', 'DAWN SWEEP', 'GRAY FLIGHT', 'LOW SKY', 'RED SUN RISING', 'NEEDLE POINT', 'STEEL WINGS', 'WINDWARD', 'HORIZON WATCH', 'SILVER LINE', 'CLEAR THE SKIES', 'BLUE ON BLUE', 'LONG PATROL', 'SCISSORS'],
  i: ['BOMBER STREAM', 'RUNWAY DEFENSE', 'BREAK THE WAVE', 'HEAVY LAYER', 'FLAT TOPS', 'SECOND WAVE', 'THE LONG ROAD', 'STRIKE PACKAGE', 'TOP COVER', 'NELL ALLEY', 'RAID WARNING', 'BLACK SMOKE', 'COUNTERSTRIKE'],
  s: ['FORTRESS SHIELD', 'WINGS OVER WATER', 'THE LONG WAY HOME', 'HEAVY LIFT', 'SAFE PASSAGE', 'SKY BRIDGE', 'GUARDIAN ANGEL', 'ESCORT DUTY'],
  m: ['TWO-FRONT WAR', 'CROSSFIRE', 'THUNDER AND LIGHTNING', 'DOUBLE TROUBLE', 'FULL HOUSE', 'PINCER', 'CHAIN REACTION', 'STORM WARNING', 'BLACK WEATHER', 'NO QUARTER', 'MAELSTROM', 'ALL HANDS'],
  N: ['HULL DOWN', 'SEA WOLF', 'FIRST ON THE WATER', 'BOMBS ON THE BOW', 'TORCH THE TRANSPORTS', 'DEEP WATER', 'SALT AND STEEL', 'ESCORT KILLER', 'THE BIG SHIPS', 'GUN SMOKE AT SEA', 'SINK OR SWIM', 'THE GREAT HUNT'],
  T: ['RAMP RAID', 'RAZE THE FIELD', 'GROUND ATTACK', 'BURN THE RAMP', 'HANGAR ROW', 'TRUCK BUSTERS', 'DUST AND FIRE', 'TARGET CAMP'],
  G: ['SILENCE THE GUNS', 'FLAK HUNTERS', 'GUN LINE', 'IRON FIST', 'AA SUPPRESSION', 'BLIND THE BASE'],
};
// i posti degli attacchi: le flotte giapponesi (scenario, quale: 0 gruppo di portaerei, 1 convoglio) e le basi (scenario)
const FLOTTE = [[4, 1], [2, 0], [3, 1], [1, 0], [3, 0], [2, 1], [4, 0], [1, 1]];
const BASI = [1, 4, 2, 3];
// il nome di un posto dalla sua posizione (Midway sta in −2000, −700; nord è −z): solo confronti, niente trigonometria
function nomeLuogo(cx, cz) {
  const dx = cx + 2000, dz = cz + 700, ax = dx < 0 ? -dx : dx, az = dz < 0 ? -dz : dz;
  const lat = az > ax * 0.45 ? (dz < 0 ? 'NORTH' : 'SOUTH') : '', lon = ax > az * 0.45 ? (dx < 0 ? 'WEST' : 'EAST') : '';
  const d2 = dx * dx + dz * dz, mare = d2 < 3000 * 3000 ? 'LAGOON' : d2 < 6500 * 6500 ? 'REEF' : 'OPEN SEA';
  return `${[lat, lon].filter(Boolean).join('-') || 'CENTRAL'} ${mare}`;
}
const piu = (n, a) => (a.reduce((x, y) => x + y, 0) | 0) + n;   // somma comoda per i testi

let _zona = 0, _nome = {}, _flotta = 0, _base = 0;
const nomeDi = l => { const i = _nome[l] = (_nome[l] | 0) + 1; const e = NOMI[l]; return e[(i - 1) % e.length] + (i > e.length ? ' II' : ''); };
const zonaLibera = () => { const [cx, cz] = ZONE_GENERATE[_zona++]; return { cx, cz, luogo: nomeLuogo(cx, cz) }; };
// il posto di un attacco: una flotta o una base, in fila (stesse regole di prima, lo stesso posto non torna di continuo)
function zonaAttacco(l) {
  if (l === 'N') {
    const [scen, f] = FLOTTE[_flotta++ % FLOTTE.length], sc = SCENARI[scen - 1], c = sc.flotte[f];
    return { scenario: scen, zona: { cx: c[0], cz: c[1], luogo: `${f ? 'TROOP CONVOY' : 'CARRIER GROUP'}, ${nomeLuogo(c[0], c[1])}` }, f };
  }
  const scen = BASI[_base++ % BASI.length], sc = SCENARI[scen - 1];
  return { scenario: scen, zona: { cx: sc.cx, cz: sc.cz, luogo: `${sc.nome.toUpperCase()} AIRFIELD` }, f: -1 };
}

function generaSlot(k, j, l) {
  // la difficoltà sale piano dentro l'operazione e tra le operazioni (1..12)
  const d = Math.max(1, Math.min(12, Math.floor(2.4 + (k - 3) * 1.1 + j * 0.35)));
  const T = DIFFICOLTA[d], hard = k >= 5 ? 1 : 0, flak = 'Their guns shoot to hit now: stay clear of the flak.';
  const base = { id: `op${k}m${j + 1}`, nome: nomeDi(l), d, livello: hard };
  if (l === 'c') return generaMissione({ ...base, tipo: 'caccia', zona: zonaLibera(), testo: `Zeros are out over the sea. ${piu(0, T.ondate)} of them, in ${T.ondate.length} groups: clear the sky and come home.` });
  if (l === 'i') return generaMissione({ ...base, tipo: 'incursione', zeri: d > 6, zona: zonaLibera(), testo: `A raid of ${T.inc[0]} bombers with ${T.inc[1]} fighters is heading for the runways. Break it up before it drops.` });
  if (l === 's') return generaMissione({ ...base, tipo: 'scorta', zona: zonaLibera(), testo: 'Three B-17s need cover while they circle. Hunters are already on their track: keep the bombers alive.' });
  if (l === 'm') return generaMissione({ ...base, tipo: 'misto', zona: zonaLibera(), testo: `Zeros first, then ${T.inc[0]} bombers behind them. You cannot be everywhere: choose well.` });
  // gli attacchi: i bersagli crescono con la difficoltà
  const z = zonaAttacco(l), tempo = 330 + 20 * d, st = [{ tipo: 'tempo', s: tempo }, { tipo: 'integro' }];
  if (l === 'N') {
    const n = Math.min(f2n(z.f), 2 + Math.floor(d / 3));
    return generaMissione({ ...base, tipo: 'attacco', scenario: z.scenario, zeri: d > 5, zona: z.zona, obiettivi: [{ tipo: 'navi', n }], stelle: st,
      testo: `${z.f ? 'A troop convoy' : 'A carrier group'} is at sea. Sink at least ${n} ships: bombs for the hulls, rockets for the escorts. ${flak}` });
  }
  if (l === 'T') {
    const n = Math.min(8, 4 + Math.floor(d / 3));
    return generaMissione({ ...base, tipo: 'attacco', scenario: z.scenario, zeri: d > 6, zona: z.zona, obiettivi: [{ tipo: 'terra', n }], stelle: [{ tipo: 'cannoni', n: 4 }, { tipo: 'ordigni', max: Math.max(8, 13 - Math.floor(d / 2)) }],
      testo: `An enemy airfield. Burn at least ${n} aircraft and vehicles on the ground. ${flak}` });
  }
  const n = Math.min(7, 4 + Math.floor(d / 4));
  return generaMissione({ ...base, tipo: 'attacco', scenario: z.scenario, zeri: d > 6, zona: z.zona, obiettivi: [{ tipo: 'cannoni', n }], stelle: st,
    testo: `Their anti-aircraft guns hold the airfield. Silence ${n} gun positions first, then clean up the ramp. ${flak}` });
}
// quante navi si possono affondare in un gruppo: il convoglio (f = 1) ne ha 10, il gruppo di portaerei 12
const f2n = f => (f ? 6 : 8);

// ---- i finali, scritti a mano: ogni operazione si chiude con uno. Dieci in tutto: I e II sono 'twofronts' e 'ironwall' (D1, D2);
// III-X qui. Assi con nome (uno Zero con scudo e salute doppi nell'ultima ondata, che parla alla radio) e l'attacco alla portaerei ----
const finale = (k, o) => ({ id: `op${k}final`, finale: true, livello: 1, difficolta: o.d, eventi: [], primaOndata: 2.5, ondate: [], obiettivi: [], stelle: [], ...o });
const FINALI = {
  3: finale(3, { nome: "KAGE'S FLIGHT", d: 5, asso: { nome: 'ACE KAGE', tinta: '#c43c2e', sfida: 'Keep your distance, my pilots. Kage will take him alone.', perso: 'Kage... down. The sea keeps all of us.', frase: 'This is Kage. I have flown over every sea of this war. Come, Americans.' },
    testo: 'Lieutenant Kage and his flight own the sky north of the atoll. Shoot down the ace and his wingmen: the guns on the ground are not the only danger now.',
    ondate: [3, 4], obiettivi: [{ tipo: 'zeri' }], stelle: [{ tipo: 'tempo', s: 300 }, { tipo: 'integro' }] }),
  4: finale(4, { nome: 'THE CONVOY KING', d: 7, attacco: true, scenario: 3, zeri: true,
    testo: 'The biggest troop convoy of the war, with its escorts and its guns. Sink five ships before they land a single soldier.',
    ondate: [4], primaOndata: 60, obiettivi: [{ tipo: 'navi', n: 3 }], stelle: [{ tipo: 'tempo', s: 480 }, { tipo: 'integro' }] }),
  5: finale(5, { nome: 'ACE HOSHI', d: 8, asso: { nome: 'ACE HOSHI', tinta: '#d2a53a', sfida: 'Hoshi flies alone now. Clear the sky, all of you.', perso: 'Hoshi falls. Thirteen... was not my number.', frase: 'Hoshi here. Twelve of your pilots have fallen to me. You will be the thirteenth.' },
    testo: 'Hoshi, the Zero ace with a star on his tail, leads three groups of hunters. Hard difficulty: the ace shoots first and fast.',
    ondate: [4, 4, 5], obiettivi: [{ tipo: 'zeri' }], stelle: [{ tipo: 'tempo', s: 420 }, { tipo: 'integro' }] }),
  6: finale(6, { nome: 'THE FORTRESS AIRFIELD', d: 9, attacco: true, scenario: 2, zeri: true,
    testo: 'Their main forward airfield, ringed with guns. Destroy eight targets on the ground and silence at least six guns.',
    ondate: [4], primaOndata: 60, obiettivi: [{ tipo: 'terra', n: 6 }, { tipo: 'cannoni', n: 4 }], stelle: [{ tipo: 'tempo', s: 540 }, { tipo: 'ordigni', max: 14 }] }),
  7: finale(7, { nome: 'SINK THE CARRIER', d: 9, attacco: true, scenario: 1, zeri: true,
    asso: { nome: 'ACE IWAO', tinta: '#4a9be0', sfida: 'Stay clear, boys. The Americans on my deck are mine alone.', perso: 'Iwao is down. The carrier is on her own.', frase: 'Iwao, guard of the carrier. Nobody drops a bomb on my deck.' },
    testo: 'One of their carriers is in range. Put it on the bottom: bombs on the flight deck, and watch the escorts. It takes a full load and then some.',
    ondate: [4], primaOndata: 70, obiettivi: [{ tipo: 'portaerei', n: 1 }], stelle: [{ tipo: 'tempo', s: 600 }, { tipo: 'integro' }] }),
  8: finale(8, { nome: 'STORM OF STEEL', d: 11, tipo: 'misto',
    asso: { nome: 'ACE SHIRO', tinta: '#ff9a3a', sfida: 'Wingmen, hold off. White wing flies alone today.', perso: 'Shiro falls. The storm goes on without him.', frase: 'Shiro, orange wing. Count your bullets, American; I count my kills.' },
    testo: 'Everything at once: four waves of Zeros and the biggest bomber stream they can launch. Hold the line.',
    ondate: [5, 6, 5, 4], eventi: [{ a: 50, tipo: 'incursione', lontano: 1200, bombardieri: 14, scorta: 10 }], obiettivi: [{ tipo: 'zeri' }, { tipo: 'bombardieri', n: 8 }], stelle: [{ tipo: 'bombe', max: 14 }, { tipo: 'integro' }] }),
  9: finale(9, { nome: 'ACE RYU AND THE BLACK TAILS', d: 11, asso: { nome: 'ACE RYU', tinta: '#2a2a33', sfida: 'Black Tails, stand back. This duel belongs to Ryu.', perso: 'Ryu is down. The Black Tails fly on.', frase: 'Ryu of the Black Tails. Your Midway ends here, Red Leader.' },
    testo: 'The black-tailed squadron comes in with a raid right behind it. Ryu leads them: break the squadron, then the bombers.',
    ondate: [5, 5, 5], eventi: [{ a: 90, tipo: 'incursione', bombardieri: 12, scorta: 8 }], obiettivi: [{ tipo: 'zeri' }, { tipo: 'bombardieri', n: 6 }], stelle: [{ tipo: 'bombe', max: 14 }, { tipo: 'integro' }] }),
  10: finale(10, { nome: 'MIDWAY, ONCE MORE', d: 12, asso: { nome: 'ADMIRAL\'S WINGMAN', tinta: '#b469e0', sfida: 'Fall back, all of you. The Admiral\'s wingman fights alone.', perso: 'The wingman is gone. Tell the admiral...', frase: 'Admiral\'s wingman. We turn Midway to ash today, or we do not turn back at all.' },
    testo: 'The last operation: the admiral\'s wingman leads the final assault. Four waves of Zeros and two bomber streams. Nothing is left after this.',
    ondate: [4, 3, 3], eventi: [{ a: 40, tipo: 'incursione', lontano: 0, bombardieri: 8, scorta: 5 }, { a: 110, tipo: 'incursione', lontano: 0, bombardieri: 6, scorta: 4 }], obiettivi: [{ tipo: 'zeri' }, { tipo: 'bombardieri', n: 5 }], stelle: [{ tipo: 'bombe', max: 14 }, { tipo: 'integro' }] }),
};

// ---- (42) le missioni di difesa della flotta: otto slot generati qui sopra diventano difesa della portaerei amica ----
// Si generano prima come gli altri (così nomi e zone di tutte le altre missioni non si spostano) e poi si rifanno con lo
// stesso id, la stessa difficoltà e lo stesso livello. F = solo aerosiluranti, D = bombardieri in formazione e aerosiluranti.
const CONVERSIONI = { 3: { 3: 'F' }, 4: { 5: 'S', 7: 'D' }, 5: { 6: 'F' }, 6: { 0: 'F' }, 7: { 0: 'D' }, 8: { 8: 'F' }, 9: { 5: 'D' }, 10: { 3: 'D' } };
const NOMI_FLOTTA = { F: ['TORPEDO ALLEY', 'LOW AND FAST', 'WAVE SKIMMERS', 'FLAT TOP DEFENSE'], D: ['SHIELD THE FLATTOP', 'FLEET DEFENSE', 'STEEL UMBRELLA', 'CARRIER SHIELD'] };
const _nf = { F: 0, D: 0 };
// (regole 72) lo sbarco anfibio: stesso modo, uno slot si rifà come sbarco con lo stesso id, la stessa difficoltà e livello
const NOMI_SBARCO = ['BEACHHEAD', 'LANDING CRAFT'];
let _ns = 0;
function convertiInSbarco(m) {
  const d = m.difficolta;
  return generaMissione({ id: m.id, nome: NOMI_SBARCO[_ns++ % NOMI_SBARCO.length], d, livello: m.livello, tipo: 'sbarco', sbarco: d >= 7 ? 8 : 7,
    zona: { cx: 4670, cz: -1480, luogo: 'EAST ISLAND, THE BEACH' },
    testo: 'The Marines go ashore at dawn. Their landing craft are running for the beach under the coast guns, and Zeros will try to strafe them: silence the batteries, shoot down the Zeros, and get at least six craft onto the sand. The cruiser and destroyers are shelling the shore and laying smoke.' });
}
function convertiInFlotta(m, c) {
  const d = m.difficolta, T = DIFFICOLTA[d];
  const testo = c === 'F'
    ? 'Our carrier is at sea in the lagoon and torpedo bombers are coming in at wave height. Stop them before they drop: three hits sink her.'
    : `A raid of ${Math.min(T.inc[0], 10)} bombers is heading for our carrier, with torpedo bombers right behind. Their tail gunners are awake: break the formation, then go low for the torpedo planes.`;
  return generaMissione({ id: m.id, nome: NOMI_FLOTTA[c][_nf[c]++ % NOMI_FLOTTA[c].length], d, livello: m.livello, tipo: 'flotta', bomb: c === 'D', zeri: d > 5,
    zona: { cx: ARENA.cx, cz: ARENA.cz, luogo: 'THE FLEET, MIDWAY LAGOON' }, testo });
}

// ---- (42) bombardieri in quota nelle missioni di caccia: una formazione serrata a 1500 m (passi di V al 55%) che va su Midway
// mentre gli Zero attaccano; va intercettata prima che sganci. Nelle caccia dalla difficoltà 3 in su ----
function aggiungiAlti(m) {
  const n = Math.min(9, 3 + Math.floor(m.difficolta / 2));
  m.eventi = [...m.eventi, { a: 45, tipo: 'incursione', lontano: 3600, bombardieri: n, scorta: 0, quota: 1500, serrata: 0.55 }];
  m.obiettivi = [...m.obiettivi, { tipo: 'bombardieri', n: Math.ceil(n * 0.7) }];
  m.stelle = [{ tipo: 'bombe', max: 4 }, m.stelle[1]];
  m.testo += ` A tight formation of ${n} bombers is climbing to 1500 m behind them: stop it before it reaches the runways.`;
  return m;
}

// ---- il montaggio ----
const TUTTE = [...A_MANO, ...NUOVE];
const GEN = [];
// (16/12) gli assi di metà campagna (operazioni IV-VII): in una missione di caccia o mista per operazione, l'ultima ondata ha un asso
// con nome e livrea propria (come i finali: scudo e salute doppi, sfida alla radio, la scorta si allontana). Nomi e colori inventati.
const ASSI_MEZZO = {
  4: { nome: 'ACE TAKEDA', tinta: '#3fb58a', sfida: 'Jade wing takes the Americans. Hold the circle, Takeda flies this one.', perso: 'Takeda is hit... the jade wing goes down.', frase: 'Takeda, jade wing. They call me the Heron. Let us see you try.' },
  5: { nome: 'ACE SORA', tinta: '#e6e6f0', sfida: 'Silver wing speaking. Keep clear, brothers, I want him alone.', perso: 'Sora falling. Tell the carrier... silver wing is out.', frase: 'This is Sora, silver wing. I do not miss twice.' },
  6: { nome: 'ACE MORI', tinta: '#9c5a2e', sfida: 'Bronze wing on him. All Zeros, break off and watch.', perso: 'Mori is down. The bronze wing is finished.', frase: 'Mori, bronze wing. Forty victories over the China coast. Come closer.' },
  7: { nome: 'ACE HAYATE', tinta: '#2ec4c4', sfida: 'Hayate here. Let the young ones stay out of this fight.', perso: 'Hayate... the wind has dropped.', frase: 'Hayate, the storm wing. Last flight before the carrier group: make it count.' },
};
const jAsso = k => { let r = -1; PIANI[k].split('').forEach((l, j) => { if ((l === 'c' || l === 'm') && !(CONVERSIONI[k] && CONVERSIONI[k][j])) r = j; }); return r; };
for (let k = 3; k <= 10; k++) PIANI[k].split('').forEach((l, j) => {
  const m = generaSlot(k, j, l), c = CONVERSIONI[k] && CONVERSIONI[k][j];
  const r = c ? (c === 'S' ? convertiInSbarco(m) : convertiInFlotta(m, c)) : (l === 'c' && m.difficolta >= 3 ? aggiungiAlti(m) : m);
  if (ASSI_MEZZO[k] && j === jAsso(k) && r.ondate && r.ondate.length) {
    r.asso = ASSI_MEZZO[k];
    r.testo += ` ${r.asso.nome} flies with them, ${r.asso.nome === 'ACE SORA' ? 'silver' : r.asso.nome === 'ACE TAKEDA' ? 'jade' : r.asso.nome === 'ACE MORI' ? 'bronze' : 'teal'} markings: he will challenge you on the radio.`;
  }
  GEN.push(r);
});
// le zone dei finali non d'attacco: quelle che restano nella lista
for (const k of [3, 5, 8, 9, 10]) { const [cx, cz] = ZONE_GENERATE[_zona++]; FINALI[k].zona = { cx, cz, luogo: nomeLuogo(cx, cz) }; }
for (const k of [4, 6, 7]) { const z = zonaAttacco(k === 4 ? 'N' : 'T'); const F = FINALI[k]; F.zona = z.zona; }
// il finale dell'operazione IV è il convoglio dello scenario 3 (flotta 1) e quello dell'VII il gruppo di portaerei dello scenario 1 (flotta 0)
{
  const set = (k, scen, c, luogo) => { FINALI[k].scenario = scen; FINALI[k].zona = { cx: c[0], cz: c[1], luogo }; };
  set(4, 3, SCENARI[2].flotte[1], 'THE GREAT CONVOY');
  set(6, 2, [SCENARI[1].cx, SCENARI[1].cz], 'THE FORWARD FORTRESS');
  set(7, 1, SCENARI[0].flotte[0], 'THE CARRIER');
}
for (const k of Object.keys(FINALI)) { GEN.push(FINALI[k]); }
// (16/12, teatri) dalla IV operazione gli attacchi si volano anche lontano da Midway: la giungla vulcanica (1) e l'atollo di corallo (2)
// si alternano; le basi e le flotte stanno negli stessi punti in ogni teatro (vedi mondo.js), cambiano terra, barriera e cielo.
// Le missioni di difesa e di caccia restano a Midway.
export const TEATRO_OPERAZIONE = [0, 0, 0, 0, 1, 2, 1, 2, 1, 2, 1];   // per operazione 0..10
for (const m of GEN) {
  const op = m.operazione || parseInt((/^op(\d+)/.exec(m.id) || [0, 0])[1], 10), t = m.attacco && m.scenario ? TEATRO_OPERAZIONE[op] | 0 : 0;
  if (t) { m.teatro = t; m.zona = { ...m.zona, luogo: `${m.zona.luogo}, ${t === 1 ? 'JUNGLE VOLCANO' : 'CORAL ATOLL'}` }; }
}
const PER_ID = Object.fromEntries([...TUTTE, ...GEN].map(m => [m.id, m]));
const ORDINE = [...ORDINE_I_II];
for (let k = 3; k <= 10; k++) { for (let j = 0; j < 9; j++) ORDINE.push(`op${k}m${j + 1}`); ORDINE.push(`op${k}final`); }
// (16/12) il cielo di ogni missione: lo legge la grafica (grafica/meteo.js) e, per il sole dei nemici, la simulazione (sim/sole.js).
// ora fissa (alba 5,9, tramonto 18,1, notte 22), livello 0 sereno … 3 temporale, foschia = quante volte più fitta.
// Senza `cielo` il tempo cambia da solo durante il volo, di giorno. Le prime venti missioni sono scelte a mano, le altre
// ottanta seguono il posto che occupano nell'operazione (0..9), così ogni operazione ha una mattina di foschia, un'alba,
// un po' di pioggia, un tramonto, due notti (una col temporale) e un finale diverso dal precedente.
const CIELO_A_MANO = {
  dusk: { ora: 18.1, livello: 0 },                 // DUSK PATROL
  blackhawk: { ora: 22, livello: 0 },              // BLACK HAWKS: notte con la luna
  ironwall: { ora: 15.5, livello: 3 },             // IRON WALL: temporale
  relief: { ora: 7.3, livello: 0, foschia: 2.6 },  // RELIEF FLIGHT: foschia del mattino
  strays: { ora: 5.9, livello: 0 },                // STRAY BOMBERS: alba
};
const CIELO_SLOT = [null, { ora: 7.3, livello: 0, foschia: 2.6 }, { ora: 5.9, livello: 1 }, null, { ora: 11, livello: 2 },
  { ora: 18.1, livello: 0 }, { ora: 22, livello: 0 }, { ora: 14.5, livello: 3 }, { ora: 22.5, livello: 3 }, null];
// (16/12, tempeste) nelle operazioni pari anche il posto 3 è un temporale del mattino, con le celle di turbolenza (regole 62)
const CIELO_TEMPESTA = { ora: 9.5, livello: 3 };
const CIELO_FINALE = k => (k % 2 ? { ora: 18.2, livello: 1 } : { ora: 23, livello: 0 });
export const MISSIONI_DATI = ORDINE.map((id, i) => {
  const m = PER_ID[id];
  m.capitolo = m.operazione = Math.floor(i / 10) + 1;   // il capitolo della mappa è l'operazione
  if (i >= 20 && !m.cielo) { const k = Math.floor(i / 10) + 1, c = i % 10 === 9 ? CIELO_FINALE(k) : i % 10 === 3 && k % 2 === 0 ? CIELO_TEMPESTA : CIELO_SLOT[i % 10]; if (c) m.cielo = c; }
  else if (CIELO_A_MANO[id]) m.cielo = CIELO_A_MANO[id];
  if (i === 9) m.finale = true;   // 'twofronts' chiude l'operazione I
  if (i === 19) m.finale = true;  // 'ironwall' la II
  return m;
});

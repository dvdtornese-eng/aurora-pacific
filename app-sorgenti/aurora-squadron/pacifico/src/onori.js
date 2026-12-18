// Aurora Squadron: Pacific 1942 — la carriera del pilota, parte seconda (16/12, Davide: «gradi, medaglie d'epoca con
// motivazioni, statistiche, sfide per missione e sblocchi»): le medaglie, le sfide di ogni missione e gli sblocchi
// dell'hangar (carichi, nastri, piloti, livree). Qui ci sono solo dati e prove, niente schermo e niente memoria:
// carriera.js li usa per assegnare (contaVolo) e il menu per mostrarli.
//
// Tutto si legge dalla carriera già pulita (`c`) e dai numeri del volo appena fatto (`v`, costruiti da contaVolo); le
// medaglie e le sfide si conquistano e restano (stessa regola dei trofei: una volta presa, la data non si toglie).
// I nomi delle onorificenze sono quelli veri dell'epoca (USAAF e Navy, 1942); le motivazioni sono scritte da noi nello
// stile dei testi ufficiali e non riportano fatti, nomi o date di persone reali.

import { MISSIONI } from './sim/missioni.js';
import { t as tx, LINGUA } from './lingua.js';   // (18/12) il diario di guerra si scrive nella lingua scelta

const somma = a => a.reduce((x, y) => x + y, 0);
const stelleDi = (c, id) => (c.missioni[id] ? c.missioni[id].stelle : [0, 0, 0]);
const fatta = v => !!v && v.esito > 0;
const riuscita = (c, id) => !!(c.missioni[id] && c.missioni[id].stelle[0]);
export const missioniFatte = c => MISSIONI.filter(m => riuscita(c, m.id)).length;
const capitoloFatto = (c, n) => MISSIONI.filter(m => m.capitolo === n).every(m => riuscita(c, m.id));

// ---- le medaglie ----
// `metallo`: oro | argento | bronzo | viola (il disco); `nastro`: le fasce del nastrino, a colori, da sinistra, con la
// larghezza (somma 24). `prova(c, v)`: c la carriera già aggiornata, v il volo (null quando si controlla la sola carriera).
// `motivazione(chi, c)`: il testo della motivazione, `chi` è «GRADO NOME». L'ordine è quello di precedenza: le più alte prima.
const N = (...f) => f;
export const MEDAGLIE = [
  {
    id: 'onore', nome: 'MEDAL OF HONOR', metallo: 'oro', stella: 5, nastro: N(['#8fb7e6', 24]),
    testo: 'Complete every one of the 100 missions of the campaign.',
    prova: c => missioniFatte(c) >= MISSIONI.length,
    motivazione: (chi) => `${chi} fought through the whole Pacific campaign, from the first patrol to the last operation. Time after time he flew into the heaviest fire and brought the fight to the enemy. His courage and his skill held the line at Midway and turned the war. He upheld the highest traditions of the Naval Service.`,
  },
  {
    id: 'croce', nome: 'NAVY CROSS', metallo: 'bronzo', croce: true, nastro: N(['#1b2f6b', 8], ['#f4f4f4', 8], ['#1b2f6b', 8]),
    testo: 'Sink an enemy aircraft carrier.',
    prova: c => c.portaerei >= 1,
    motivazione: (chi, c) => `${chi} pressed home his attack on an enemy aircraft carrier through a wall of anti-aircraft fire and left her burning and sinking. ${c.portaerei > 1 ? `He has now put ${c.portaerei} carriers on the bottom. ` : ''}Without those flat-tops the enemy has no second wave. His daring is in keeping with the finest traditions of the Naval Service.`,
  },
  {
    id: 'argento', nome: 'SILVER STAR', metallo: 'argento', stella: 5, nastro: N(['#b3202a', 4], ['#f4f4f4', 2], ['#1b2f6b', 12], ['#f4f4f4', 2], ['#b3202a', 4]),
    testo: 'Earn all three stars in 10 different missions.',
    prova: c => MISSIONI.filter(m => somma(stelleDi(c, m.id)) === 3).length >= 10,
    motivazione: (chi, c) => `${chi} completed ${MISSIONI.filter(m => somma(stelleDi(c, m.id)) === 3).length} missions with every objective met and every extra task done. In each one he flew with calm judgment and gallantry in the face of the enemy.`,
  },
  {
    id: 'dfc', nome: 'DISTINGUISHED FLYING CROSS', metallo: 'bronzo', croce: true, nastro: N(['#1b2f6b', 9], ['#f4f4f4', 2], ['#b3202a', 2], ['#f4f4f4', 2], ['#1b2f6b', 9]),
    testo: 'Shoot down 8 enemy planes in a single flight.',
    prova: (c, v) => !!v && v.presi >= 8,
    motivazione: (chi) => `${chi} took on the enemy formation alone and shot down eight aircraft in a single flight. His aggressive spirit and precise shooting broke the attack and saved the field below. Extraordinary achievement while participating in aerial flight.`,
  },
  {
    id: 'merito', nome: 'LEGION OF MERIT', metallo: 'argento', stella: 5, nastro: N(['#b3202a', 12], ['#f4f4f4', 2], ['#1b2f6b', 8], ['#f4f4f4', 2]),
    testo: 'Reach 50 victories in your career.',
    prova: c => c.vittorie >= 50,
    motivazione: (chi, c) => `${chi} has brought down ${c.vittorie} enemy aircraft. Exceptionally meritorious conduct in the performance of outstanding service: his example lifted the whole squadron.`,
  },
  {
    id: 'unita', nome: 'PRESIDENTIAL UNIT CITATION', metallo: 'oro', nastro: N(['#1b2f6b', 6], ['#e1b83a', 12], ['#1b2f6b', 6]),
    testo: 'Complete every mission of chapters I and II.',
    prova: c => capitoloFatto(c, 1) && capitoloFatto(c, 2),
    motivazione: (chi) => `${chi} flew with his squadron through the first patrols and the great raid on the atoll. Against superior numbers the squadron held the runways and kept Midway in American hands. Outstanding performance of duty in action.`,
  },
  {
    id: 'bronzo', nome: 'BRONZE STAR', metallo: 'bronzo', stella: 5, nastro: N(['#b3202a', 3], ['#f4f4f4', 1.5], ['#1b2f6b', 3.5], ['#f4f4f4', 1.5], ['#b3202a', 1], ['#f4f4f4', 1.5], ['#1b2f6b', 3.5], ['#f4f4f4', 1.5], ['#b3202a', 3]),
    testo: 'Sink 10 enemy ships.',
    prova: c => c.navi >= 10,
    motivazione: (chi, c) => `${chi} sank ${c.navi} enemy ships, cutting the sea lanes that fed the Japanese advance. Heroic achievement in connection with operations against the enemy.`,
  },
  {
    id: 'cuore', nome: 'PURPLE HEART', metallo: 'viola', cuore: true, nastro: N(['#f4f4f4', 2], ['#6a2a8a', 20], ['#f4f4f4', 2]),
    testo: 'Be shot down, and fly again.',
    prova: (c, v) => !!v && v.abbattuto >= 1 && (v.esito > 0 || v.fineBuona),
    motivazione: (chi) => `${chi} was shot down by the enemy, was pulled out of the fight with wounds, and went back up. For wounds received in action against the enemy.`,
  },
  {
    id: 'comm', nome: 'NAVY COMMENDATION MEDAL', metallo: 'bronzo', nastro: N(['#1b2f6b', 3], ['#f4f4f4', 1], ['#1b2f6b', 14], ['#f4f4f4', 1], ['#1b2f6b', 5]),
    testo: 'Make 5 landings on an aircraft carrier.',
    prova: c => c.appontaggi >= 5,
    motivazione: (chi, c) => `${chi} made ${c.appontaggi} landings on the flight deck of an aircraft carrier, line up, cut, hook and wire, on a moving ship in open sea. Superior airmanship in the carrier pattern.`,
  },
  {
    id: 'air2', nome: 'AIR MEDAL · 2ND AWARD', metallo: 'bronzo', nastro: N(['#e07a1f', 3], ['#1b2f6b', 18], ['#e07a1f', 3]), piccola: '2',
    testo: 'Fly 50 flights.',
    prova: c => c.voli >= 50,
    motivazione: (chi, c) => `${chi} has now flown ${c.voli} flights. Each one was carried out with the same discipline, and each one made the next flight of the squadron safer. Meritorious achievement while participating in aerial flight.`,
  },
  {
    id: 'air', nome: 'AIR MEDAL', metallo: 'bronzo', nastro: N(['#e07a1f', 3], ['#1b2f6b', 18], ['#e07a1f', 3]),
    testo: 'Fly 10 flights.',
    prova: c => c.voli >= 10,
    motivazione: (chi, c) => `${chi} completed ${c.voli} flights over the Pacific. Meritorious achievement while participating in aerial flight, in the face of enemy opposition.`,
  },
  {
    id: 'campagna', nome: 'ASIATIC-PACIFIC CAMPAIGN MEDAL', metallo: 'bronzo', nastro: N(['#e1b83a', 24]),
    testo: 'Complete your first mission.',
    prova: c => missioniFatte(c) >= 1,
    motivazione: (chi) => `${chi} took part in the first operations of the Pacific theater and returned. Awarded for service in the Asiatic-Pacific theater during the campaign of 1942.`,
  },
];
export const MEDAGLIA = Object.fromEntries(MEDAGLIE.map(m => [m.id, m]));

// le medaglie nuove dopo un volo (o alla sola carriera): torna gli id, e li segna con la data
export function controllaMedaglie(c, v, data) {
  const nuove = [];
  for (const m of MEDAGLIE) {
    if (c.medaglie[m.id]) continue;
    let si = false;
    try { si = !!m.prova(c, v); } catch { si = false; }
    if (si) { c.medaglie[m.id] = data; nuove.push(m.id); }
  }
  return nuove;
}
// la motivazione di una medaglia già presa, con il grado e il nome di chi la legge
export function motivazioneDi(m, c, grado) {
  const nome = c.pilota.nome ? c.pilota.nome.toUpperCase() : 'THE PILOT';
  const chi = `${grado} ${nome}${c.pilota.nominativo ? ` (“${c.pilota.nominativo}”)` : ''}`;
  return m.motivazione(chi, c);
}

// ---- le sfide: due per missione, scelte dal posto della missione nella campagna (sempre le stesse). Si prendono solo
// finendo la missione, ognuna vale 100 punti la prima volta. Le tre stelle (sim/missioni.js) restano come sono. ----
export const PUNTI_SFIDA = 100;
const TIPI_SFIDA = {
  perdite: { nome: 'NO LOSSES', testo: 'Never get shot down and never crash.', prova: v => v.abbattuto === 0 && v.schianti === 0 },
  sano: { nome: 'STAY SHARP', testo: 'Never let your health drop under 75%.', prova: v => v.saluteMin >= 75 },
  occhio: { nome: 'SHARP EYE', testo: 'Hit with at least 35% of your rounds (50 fired or more).', prova: v => v.spari >= 50 && v.centrati * 100 >= v.spari * 35 },
  rapido: { nome: 'SWIFT', testo: 'Finish in four fifths of the time of the time star.', prova: (v, m) => { const t = m.stelle.find(s => s.tipo === 'tempo'); return !!t && v.tempo <= t.s * 0.8; } },
  parco: { nome: 'LEAN LOAD', testo: 'Use two fewer bombs and rockets than the star allows.', prova: (v, m) => { const o = m.stelle.find(s => s.tipo === 'ordigni'); return !!o && v.ordigni <= Math.max(2, o.max - 2); } },
};
// quali tipi valgono per una missione: perdite e sano sempre, il tiro nelle missioni d'aria, gli altri dove la missione
// ha la stella che li misura
const valgono = m => ['perdite', 'sano', ...(m.attacco ? [] : ['occhio']), ...(m.stelle.some(s => s.tipo === 'tempo') ? ['rapido'] : []), ...(m.stelle.some(s => s.tipo === 'ordigni') ? ['parco'] : [])];
const cache = new Map();
export function sfideDi(m) {
  let r = cache.get(m.id);
  if (r) return r;
  const i = Math.max(0, MISSIONI.indexOf(m)), pool = valgono(m);
  const a = pool[i % pool.length];
  let b = pool[(i * 3 + 1) % pool.length];
  if (b === a) b = pool[(pool.indexOf(a) + 1) % pool.length];
  r = [a, b].map(t => ({ id: t, nome: TIPI_SFIDA[t].nome, testo: TIPI_SFIDA[t].testo, prova: v => !!TIPI_SFIDA[t].prova(v, m) }));
  cache.set(m.id, r);
  return r;
}
// le due sfide di un volo finito: [0|1, 0|1] (solo a missione riuscita)
export function provaSfide(m, v) { return sfideDi(m).map(s => (fatta(v) && s.prova(v) ? 1 : 0)); }

// ---- gli sblocchi dell'hangar: carichi, nastri, piloti e livree. Ciò che non è qui è aperto dall'inizio. Gli aerei si
// aprono coi punti (carriera.js). `ok(c)`: la condizione sulla carriera; `testo`: come si sblocca ----
const grado = (c, n) => gradoDi(c.vittorie) >= n;
export const SBLOCCHI = {
  carico: {
    r4: { testo: 'Reach Lieutenant (j.g.)', ok: c => grado(c, 1) },
    r8: { testo: 'Reach Lieutenant', ok: c => grado(c, 2) },
    rockets: { testo: 'Reach Lieutenant (j.g.)', ok: c => grado(c, 1) },
    cluster: { testo: 'Destroy 5 ground targets', ok: c => c.terra >= 5 },
    heavy: { testo: 'Sink 3 enemy ships', ok: c => c.navi >= 3 },
  },
  nastro: {
    stealth: { testo: 'Earn the Air Medal', ok: c => !!c.medaglie.air },
    api: { testo: 'Earn the Bronze Star', ok: c => !!c.medaglie.bronzo },
  },
  pilota: {
    hale: { testo: 'Reach 10 victories', ok: c => c.vittorie >= 10 },
    moreno: { testo: 'Sink 5 enemy ships', ok: c => c.navi >= 5 },
    novak: { testo: 'Earn the Purple Heart', ok: c => !!c.medaglie.cuore },
  },
  livrea: {
    mare: { testo: 'Reach Lieutenant', ok: c => grado(c, 2) },
    notte: { testo: 'Earn the Distinguished Flying Cross', ok: c => !!c.medaglie.dfc },
    oro: { testo: 'Earn the Navy Cross', ok: c => !!c.medaglie.croce },
  },
};
// le livree del giocatore (si applicano come tinta al modello, scena.js): `tinta` moltiplica i colori
export const LIVREE = [
  { id: 'std', nome: 'STANDARD', testo: 'The paint it left the factory with.', tinta: null },
  { id: 'mare', nome: 'GLOSSY SEA BLUE', testo: 'The overall dark blue of the Navy fighters from 1943.', tinta: '#7d93b8' },
  { id: 'notte', nome: 'NIGHT RAIDER', testo: 'Flat black for the dark hours.', tinta: '#4c5258' },
  { id: 'oro', nome: 'VICTORY GOLD', testo: 'For the one who sank a carrier.', tinta: '#e8c76a' },
];
export const LIVREA = Object.fromEntries(LIVREE.map(l => [l.id, l]));

// Il grado dalle vittorie: la tabella sta qui perché le serve anche questo file, e carriera.js la riprende.
// Marinai in volo nel Pacifico: l'Ensign è il grado d'ingresso, si sale con gli abbattimenti (5 = «asso» come nella guerra vera).
const ORO = ['#f6dc8a', '#b9862a'], ARGENTO = ['#f6f8f8', '#8e9a9e'];
export const GRADI = [
  { da: 0, nome: 'ENSIGN', insegna: 'barra', colore: ORO },
  { da: 5, nome: 'LIEUTENANT (J.G.)', insegna: 'barra', colore: ARGENTO },
  { da: 15, nome: 'LIEUTENANT', insegna: 'barre', colore: ARGENTO },
  { da: 30, nome: 'LIEUTENANT COMMANDER', insegna: 'foglia', colore: ORO },
  { da: 60, nome: 'COMMANDER', insegna: 'foglia', colore: ARGENTO },
  { da: 120, nome: 'CAPTAIN', insegna: 'aquila', colore: ARGENTO },
];
// (regole 79) dalla parte del Giappone gradi e livree della Marina imperiale: stessi id, stesse soglie, solo nomi, colori e testi
// (`vestiOnori(true)`, chiamata con applicaLato). Le medaglie restano com'erano.
const GRADI_GIAP = ['PETTY OFFICER 1ST CLASS', 'WARRANT OFFICER', 'ENSIGN', 'LIEUTENANT (J.G.)', 'LIEUTENANT', 'LIEUTENANT COMMANDER'];
const LIVREE_GIAP = {
  std: { nome: 'STANDARD', testo: 'The grey-green of the Imperial Navy fighters as they left the Nagoya line.' },
  mare: { nome: 'DEEP GREEN', testo: 'The dark green upper surfaces of the Zeros that flew from the carriers in 1942.', tinta: '#8aa088' },
  notte: { nome: 'NIGHT RAIDER', testo: 'Flat black for the dark hours.' },
  oro: { nome: 'AKAGI RED', testo: 'The red of the rising sun, for the one who sank a carrier.', tinta: '#d98a7a' },
};
// le medaglie della Marina imperiale (nomi d'epoca; i colori dei nastri e le forme sono approssimati [DA VERIFICARE])
const MEDAGLIE_GIAP = {
  onore: { nome: 'ORDER OF THE GOLDEN KITE', metallo: 'oro', stella: 5, nastro: N(['#f4f4f4', 4], ['#7a3a9a', 16], ['#f4f4f4', 4]),
    motivazione: chi => `${chi} fought through the whole Pacific campaign, from the first patrol to the last operation. Again and again he flew into the heaviest fire and carried the fight to the enemy fleet. For distinguished valor in the service of the Emperor.` },
  croce: { nome: 'ORDER OF THE RISING SUN', metallo: 'oro', stella: 5, croce: false, nastro: N(['#b3202a', 5], ['#f4f4f4', 14], ['#b3202a', 5]),
    motivazione: (chi, c) => `${chi} drove his attack home on an American aircraft carrier through a wall of anti-aircraft fire and left her burning and sinking. ${c.portaerei > 1 ? `The count of enemy carriers lost to him stands at ${c.portaerei}. ` : ''}Without her the enemy has no second wave. A deed worthy of the Combined Fleet.` },
  argento: { nome: 'ORDER OF THE SACRED TREASURE', metallo: 'argento', stella: 5, nastro: N(['#8fb7e6', 8], ['#f4f4f4', 8], ['#8fb7e6', 8]),
    motivazione: (chi, c) => `${chi} completed ${MISSIONI.filter(m => somma(stelleDi(c, m.id)) === 3).length} missions with every objective met and every extra task done. Calm judgment and a loyal heart in every flight.` },
  dfc: { nome: 'COMBINED FLEET CITATION', metallo: 'bronzo', croce: false, nastro: N(['#1b2f6b', 9], ['#f4f4f4', 2], ['#b3202a', 2], ['#f4f4f4', 2], ['#1b2f6b', 9]),
    motivazione: chi => `${chi} took on the enemy formation alone and shot down eight aircraft in a single flight. His fighting spirit broke the attack and saved the fleet below.` },
  merito: { nome: 'MEDAL WITH BLUE RIBBON', metallo: 'argento', stella: 0, nastro: N(['#1b3f8a', 20], ['#f4f4f4', 2], ['#1b3f8a', 2]),
    motivazione: (chi, c) => `${chi} has brought down ${c.vittorie} enemy aircraft. A long and faithful record of service: his example lifts every pilot who flies beside him.` },
  unita: { nome: 'UNIT CITATION OF THE COMBINED FLEET', metallo: 'oro', nastro: N(['#b3202a', 6], ['#e1b83a', 12], ['#b3202a', 6]),
    motivazione: chi => `${chi} flew with his squadron through the first patrols and the great raid on the atoll. Against superior numbers the squadron held the runways and the fleet anchorage. Cited by the Combined Fleet.` },
  bronzo: { nome: 'MEDAL WITH GREEN RIBBON', metallo: 'bronzo', stella: 0, nastro: N(['#2f7a4a', 20], ['#f4f4f4', 2], ['#2f7a4a', 2]),
    motivazione: (chi, c) => `${chi} sank ${c.navi} enemy ships, cutting the sea lanes that fed the American advance. Outstanding service against the enemy fleet.` },
  cuore: { nome: 'IMPERIAL WOUND MEDAL', metallo: 'viola', cuore: true, nastro: N(['#f4f4f4', 2], ['#b3202a', 20], ['#f4f4f4', 2]),
    motivazione: chi => `${chi} was shot down by the enemy, was pulled out of the fight with wounds, and went back up. For wounds received in battle against the enemy.` },
  comm: { nome: 'MEDAL WITH YELLOW RIBBON', metallo: 'bronzo', nastro: N(['#e1b83a', 14], ['#f4f4f4', 1], ['#1b2f6b', 3], ['#f4f4f4', 1], ['#e1b83a', 5]),
    motivazione: (chi, c) => `${chi} made ${c.appontaggi} landings on the flight deck of an aircraft carrier, line up, cut and down, on a moving ship in open sea. Superior airmanship.` },
  air2: { nome: 'MEDAL WITH PURPLE RIBBON', metallo: 'bronzo', nastro: N(['#7a3a9a', 20], ['#f4f4f4', 2], ['#7a3a9a', 2]), piccola: '2',
    motivazione: (chi, c) => `${chi} has now flown ${c.voli} flights. Each one was carried out with the same discipline, and each one made the next flight of the squadron safer.` },
  air: { nome: 'MEDAL WITH RED RIBBON', metallo: 'bronzo', nastro: N(['#b3202a', 20], ['#f4f4f4', 2], ['#b3202a', 2]),
    motivazione: (chi, c) => `${chi} completed ${c.voli} flights over the Pacific, in the face of enemy opposition. Faithful service in the air.` },
  campagna: { nome: 'GREATER EAST ASIA WAR MEDAL', metallo: 'bronzo', nastro: N(['#b3202a', 6], ['#f4f4f4', 12], ['#b3202a', 6]),
    motivazione: chi => `${chi} took part in the first operations of the Pacific war and returned. Awarded for service in the theater during the campaign.` },
};
const CHIAVI_MEDAGLIA = ['nome', 'metallo', 'stella', 'croce', 'cuore', 'nastro', 'piccola', 'motivazione'];
const ORIG_ONORI = { gradi: GRADI.map(g => ({ nome: g.nome, colore: g.colore, insegna: g.insegna })), livree: LIVREE.map(l => ({ nome: l.nome, testo: l.testo, tinta: l.tinta })),
  medaglie: MEDAGLIE.map(m => Object.fromEntries(CHIAVI_MEDAGLIA.map(k => [k, m[k]]))),
  sblocchi: Object.fromEntries(Object.entries(SBLOCCHI).flatMap(([gruppo, voci]) => Object.entries(voci).map(([id, v]) => [gruppo + '.' + id, v.testo]))) };
// gli sblocchi dell'hangar che nominano un grado (indice in GRADI) o una medaglia (id): dal lato giapponese dicono il nome imperiale, non quello americano
// (prima dicevano «Reach Lieutenant (j.g.)» anche quando quel grado, dal lato del Giappone, si chiama WARRANT OFFICER)
const SBLOCCHI_NOMINATI = { 'carico.r4': ['g', 1], 'carico.r8': ['g', 2], 'carico.rockets': ['g', 1], 'livrea.mare': ['g', 2],
  'nastro.stealth': ['m', 'air'], 'nastro.api': ['m', 'bronzo'], 'pilota.novak': ['m', 'cuore'], 'livrea.notte': ['m', 'dfc'], 'livrea.oro': ['m', 'croce'] };
const INSEGNE_GIAP = ['sakura', 'barra', 'barre', 'tre', 'stella', 'stella'];
export function vestiOnori(si) {
  for (const [chiave, [tipo, x]] of Object.entries(SBLOCCHI_NOMINATI)) {
    const [gruppo, id] = chiave.split('.');
    SBLOCCHI[gruppo][id].testo = si ? (tipo === 'g' ? `Reach the rank of ${GRADI_GIAP[x]}` : `Earn the medal: ${MEDAGLIE_GIAP[x].nome}`) : ORIG_ONORI.sblocchi[chiave];
  }
  GRADI.forEach((g, i) => { g.nome = si ? GRADI_GIAP[i] : ORIG_ONORI.gradi[i].nome; g.colore = si ? (i === 5 ? ARGENTO : ORO) : ORIG_ONORI.gradi[i].colore; g.insegna = si ? INSEGNE_GIAP[i] : ORIG_ONORI.gradi[i].insegna; });
  LIVREE.forEach((l, i) => { const x = si ? { ...ORIG_ONORI.livree[i], ...LIVREE_GIAP[l.id] } : ORIG_ONORI.livree[i]; l.nome = x.nome; l.testo = x.testo; l.tinta = x.tinta; });
  MEDAGLIE.forEach((m, i) => { const x = si && MEDAGLIE_GIAP[m.id] ? { ...ORIG_ONORI.medaglie[i], ...MEDAGLIE_GIAP[m.id] } : ORIG_ONORI.medaglie[i]; for (const k of CHIAVI_MEDAGLIA) { if (x[k] === undefined) delete m[k]; else m[k] = x[k]; } });
}
export function gradoDi(vittorie) {
  let i = 0;
  while (i + 1 < GRADI.length && vittorie >= GRADI[i + 1].da) i++;
  return i;
}

// ---- il diario di guerra (16/12): una pagina per volo, scritta da sola. Si salva solo una riga di numeri
// ({ d data, k 'm' missione | 'd' dogfight | 'o' open battle, m id, e esito, a abbattuti, t bersagli a terra, v navi, p compagni
// persi, g compagni partiti, s stelle, T secondi, i numero del volo }) e il testo lo si compone al momento ----
export const DIARIO_MAX = 60;
const CHIUSURE_BUONE = ['Coffee, a cigarette, and the ground crew counting holes in the wings.', 'The crews cheered us in. Tomorrow we go again.', 'Wrote this by the lamp in the ready room. Hands still shaking a little.', 'Chow was cold, but nobody complained.'];
const CHIUSURE_CATTIVE = ['Nobody said much on the way back.', 'We will do better. We have to.', 'Spent the evening going over every turn in my head.', 'The briefing officer was kind about it. That made it worse.'];
const MESI = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
export function dataDiario(d) { const [y, m, g] = d.split('-').map(Number); return `${g} ${tx(MESI[m - 1] || '')} ${y}`; }   // (18/12) il mese nella lingua scelta
export function paginaDiario(e) {
  // in minuscolo dentro la frase; in tedesco i nomi vanno con la maiuscola («Konvoi-Angriff»), quindi lì si porta solo ogni parola a «Titolo»
  const minuscolo = x => LINGUA === 'de' ? x.toLowerCase().replace(/(^|[\s-])(\p{L})/gu, (_, a, b) => a + b.toUpperCase()) : x.toLowerCase();
  const m = e.k === 'm' ? MISSIONI.find(x => x.id === e.m) : null;
  const titolo = m ? m.nome : e.k === 'd' ? 'DOGFIGHT' : 'OPEN BATTLE';
  const s = [];
  // (18/12) ogni frase si traduce da sola (la pagina è un testo unico, il traduttore del DOM non la riconoscerebbe), poi si uniscono
  s.push(m ? tx(`Orders: ${minuscolo(tx(m.nome))}, ${minuscolo(tx(m.zona.luogo))}.`) : tx(e.k === 'd' ? 'Free fight over the lagoon.' : 'Patrol over the whole theatre.'));
  s.push(tx(e.a ? `${e.a} ${e.a === 1 ? 'enemy' : 'enemies'} shot down.` : 'No kills.'));
  if (e.t) s.push(tx(`${e.t} ground ${e.t === 1 ? 'target' : 'targets'} hit.`));
  if (e.v) s.push(tx(`${e.v} ${e.v === 1 ? 'ship' : 'ships'} sunk.`));
  if (e.p) s.push(tx(e.p === 1 ? `Lost ${e.p} wingman: God rest him.` : `Lost ${e.p} wingmen: God rest them.`));
  else if (e.g) s.push(tx('All my wingmen came home.'));
  if (m) s.push(tx(e.e ? (e.s ? `Mission complete, ${e.s} of 3 stars.` : 'Mission complete.') : 'Mission failed.'));
  s.push(tx((e.e || !m ? CHIUSURE_BUONE : CHIUSURE_CATTIVE)[e.i % 4]));
  return { titolo, data: dataDiario(e.d), testo: s.join(' '), esito: m ? !!e.e : null };
}

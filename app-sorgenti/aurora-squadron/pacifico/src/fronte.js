// Aurora Squadron: Pacific 1942 — il fronte del Pacifico (16/12, campagna dinamica). Le dieci operazioni della campagna sono dieci
// isole in fila, da Midway verso il Giappone. L'isola di un'operazione si prende completando le sue dieci missioni; ma il nemico
// reagisce: ogni missione fallita aumenta la sua PRESSIONE su quell'isola (`pen`), ogni missione riuscita la fa calare. Con troppa
// pressione un'isola già presa si PERDE (il fronte arretra) e si riprende vincendo di nuovo in quel settore.
// Tutto si ricava dalle missioni già completate (c.missioni) più un solo numero salvato per isola (c.fronte.pen): i salvataggi
// vecchi si leggono intatti. Qui solo logica e dati, niente schermo.
import { MISSIONI, CAPITOLI } from './sim/missioni.js';
import { giapponese } from './lato.js';

export const PEN_MAX = 60;      // la pressione non sale oltre
export const PERSA_DA = 40;     // a questa pressione un'isola presa torna al nemico
const PEN_FALLITA = 8, PEN_RIUSCITA = 4, PEN_RIPRESA = 15;   // quanto cambia con una missione fallita / riuscita / riuscita su un'isola persa
export const N_ISOLE = CAPITOLI.length;

// le isole, una per operazione. x e y sono posizioni su una carta schematica (percento): non sono coordinate vere
export const ISOLE = [
  { k: 1, nome: 'MIDWAY', x: 78, y: 91, testo: 'Our outpost. Everything starts here.' },
  { k: 2, nome: 'WAKE ISLAND', x: 56, y: 81, testo: 'A lonely airstrip that sees every raid first.' },
  { k: 3, nome: 'ENIWETOK ATOLL', x: 76, y: 70, testo: 'A ring of coral with guns on every islet.' },
  { k: 4, nome: 'KWAJALEIN', x: 50, y: 60, testo: 'The convoys gather here before they sail east.' },
  { k: 5, nome: 'TRUK LAGOON', x: 72, y: 50, testo: 'Their great fleet anchorage, home of the hawks.' },
  { k: 6, nome: 'GUAM', x: 36, y: 43, testo: 'Airfields and revetments, a runway at every turn.' },
  { k: 7, nome: 'SAIPAN', x: 58, y: 35, testo: 'The carriers hide behind this island.' },
  { k: 8, nome: 'IWO JIMA', x: 33, y: 27, testo: 'Black sand, black smoke, no rest for anyone.' },
  { k: 9, nome: 'OKINAWA', x: 56, y: 17, testo: 'The sky is full. Everything they have is up.' },
  { k: 10, nome: 'JAPANESE HOME WATERS', x: 38, y: 7, testo: 'The last operation. The war is decided here.' },
];

// (regole 76) il fronte visto dal Giappone: le stesse dieci caselle, ma le isole sono le sue stazioni e la carta va dal Giappone verso
// le Hawaii o verso l'Australia (si sceglie nella carta, ricordato su questo dispositivo). Le prime sono avamposti già suoi
// da consolidare; il fronte avanza di isola in isola come per gli Alleati. Le posizioni dell'ottava via per le Hawaii sono quelle
// della carta americana a rovescio (Giappone in alto, Hawaii in basso).
const STAZIONI = {
  hawaii: [
    ['WAKE ISLAND', 'Our forward outpost. Hold it and every raid breaks here first.'], ['MARSHALL ATOLLS', 'Lagoons and airstrips: the staging ground for the eastern push.'],
    ['GILBERT ISLANDS', 'Coral runways on the edge of enemy range. Fighters first.'], ['HOWLAND AND BAKER', 'Two specks of sand with an airfield each. Whoever owns them sees Hawaii.'],
    ['PALMYRA ATOLL', 'Their picket line in the central Pacific. Break it.'], ['JOHNSTON ATOLL', 'The last stepping stone before the islands.'],
    ['MIDWAY', 'Their outpost. Take the atoll and the way east is open.'], ['FRENCH FRIGATE SHOALS', 'A flying-boat base on the road to Oahu.'],
    ['KAUAI', 'The first of the Hawaiian islands. Everything they have is up.'], ['PEARL HARBOR', 'The last operation. The war is decided here.'],
  ].map(([nome, testo], i) => ({ k: i + 1, nome, testo, x: ISOLE[N_ISOLE - 1 - i].x, y: ISOLE[N_ISOLE - 1 - i].y })),
  australia: [
    ['TRUK LAGOON', 'Our great anchorage. Fleet and fighters gather here.'], ['RABAUL', 'The airfields of New Britain. The southern push starts here.'],
    ['LAE AND SALAMAUA', 'Jungle strips on the New Guinea coast.'], ['PORT MORESBY', 'The enemy base across the mountains. Take it from the air first.'],
    ['GUADALCANAL', 'A runway in the jungle and a sea full of ships.'], ['CORAL SEA', 'Carriers on both sides. Find them first.'],
    ['NEW CALEDONIA', 'Nickel, airfields and the supply lane to Australia.'], ['TORRES STRAIT', 'The narrow passage to the Australian coast.'],
    ['CAPE YORK', 'The northern tip of Australia. Their last outer defences.'], ['AUSTRALIAN HOME WATERS', 'The last operation. The war is decided here.'],
  ].map(([nome, testo], i) => ({ k: i + 1, nome, testo, x: [50, 42, 62, 40, 58, 34, 60, 44, 64, 48][i], y: [8, 19, 30, 41, 52, 62, 72, 81, 89, 96][i] })),
};
const ROTTA_CHIAVE = 'aurora-pacifico:rotta-giap';
export const rottaGiap = () => { try { return localStorage.getItem(ROTTA_CHIAVE) === 'australia' ? 'australia' : 'hawaii'; } catch { return 'hawaii'; } };
export const scegliRotta = r => { try { localStorage.setItem(ROTTA_CHIAVE, r === 'australia' ? 'australia' : 'hawaii'); } catch { /* niente */ } };
// le isole della carta: quelle americane, o le stazioni giapponesi (`giap`: il giocatore pilota un aereo giapponese)
export const isoleDi = giap => (giap ? STAZIONI[rottaGiap()] : ISOLE);

export const pulisciFronte = d => {
  const pen = Array.isArray(d?.pen) ? d.pen : [];
  return { pen: Array.from({ length: N_ISOLE }, (_, i) => Math.max(0, Math.min(PEN_MAX, Math.floor(Number(pen[i])) || 0))) };
};
export const fronteVuoto = () => ({ pen: Array(N_ISOLE).fill(0) });

const missioniDi = k => MISSIONI.filter(m => m.capitolo === k);
// lo stato di una isola dalla carriera: fatte/n missioni, pressione, controllo (0-100), presa, persa
export function isola(c, k, meno = 0) {
  const ms = missioniDi(k), n = ms.length;
  const fatte = ms.filter(m => c.missioni[m.id] && c.missioni[m.id].stelle[0]).length - meno;   // `meno`: una missione appena completata da non contare (lo stato di prima)
  const pen = c.fronte ? c.fronte.pen[k - 1] | 0 : 0;
  const presa = n > 0 && fatte === n;
  const persa = presa && pen >= PERSA_DA;
  const controllo = Math.max(0, Math.min(100, (presa ? 100 : Math.round(fatte / Math.max(1, n) * 100)) - pen));
  return { k, n, fatte, pen, presa, persa, controllo, tenuta: presa && !persa };
}
// tutte le isole, con lo stato: 'tenuta' (nostra), 'persa' (presa e riperduta), 'fronte' (la prossima da prendere), 'nemica'.
// `linea` = quante isole di fila, da Midway, sono nostre: il fronte è subito dopo
export function fronte(c) {
  const v = isoleDi(giapponese(c.aereo)).map(i => ({ ...i, ...isola(c, i.k) }));
  let linea = 0;
  while (linea < v.length && v[linea].tenuta) linea++;
  v.forEach((x, j) => { x.stato = x.tenuta ? 'tenuta' : x.persa ? 'persa' : j === linea ? 'fronte' : 'nemica'; });
  // un'isola persa dietro al fronte è il fronte stesso: lì si combatte per riprenderla
  return { isole: v, linea };
}
// una missione della campagna è finita (riuscita o fallita): cambia la pressione. Torna l'evento per il debriefing o null
// `nuova`: la missione è stata completata per la prima volta proprio adesso (c.missioni è già aggiornato)
export function dopoMissione(c, k, riuscita, nuova = false) {
  if (!k || k < 1 || k > N_ISOLE) return null;
  if (!c.fronte) c.fronte = fronteVuoto();
  // lo stato PRIMA di questa missione: con l'esito appena scritto in c.missioni la presa si decide sul prima
  const prima = isola(c, k, riuscita && nuova ? 1 : 0);
  const eraPersa = prima.persa, eraPresa = prima.presa;
  const pen0 = c.fronte.pen[k - 1];
  c.fronte.pen[k - 1] = Math.max(0, Math.min(PEN_MAX, pen0 + (riuscita ? -(eraPersa ? PEN_RIPRESA : PEN_RIUSCITA) : PEN_FALLITA)));
  const dopo = isola(c, k);
  let cambia = null;
  if (!eraPresa && dopo.presa) cambia = 'presa';
  else if (!eraPersa && dopo.persa) cambia = 'persa';
  else if (eraPersa && !dopo.persa) cambia = 'ripresa';
  return { k, riuscita, cambia, controllo: dopo.controllo, pen: dopo.pen, prima: pen0 };
}
// la missione da volare adesso in un'isola: la prima non completata; se sono tutte fatte, la prima (per riprendere l'isola)
export function missioneConsigliata(c, k) {
  const ms = missioniDi(k);
  return ms.find(m => !(c.missioni[m.id] && c.missioni[m.id].stelle[0])) || ms[0] || null;
}

// ---- il cinegiornale: poche righe da cinegiornale d'epoca quando un'isola cambia mano (testi inventati per il gioco, non
// cronaca vera) ----
const PRESA = [
  'Our outpost stands. The first patrols are home and the flag still flies on the island.',
  'The strip is ours. Pilots walked off the runway with sand on their boots and a grin on their faces.',
  'The atoll is clear. Tonight the lagoon is quiet for the first time in weeks.',
  'The convoy anchorage is silent. Their supply lines now end at our guns.',
  'The great lagoon has fallen quiet. Their hawks have flown for the last time.',
  'Runways cratered, revetments empty. The island is ours and the way west is open.',
  'The carriers that hid here are gone. Their second wave will not be coming.',
  'Black sand, black smoke, and our flag on the ridge. Marines call it the longest day.',
  'The sky over the island is finally ours. Every plane they had is on the bottom or on the ramp, burning.',
  'The war in the Pacific is over where it counts. Crews on deck cheered until they lost their voices.',
];
const PRESA_GIAP = [
  'Wake is quiet. The first raiders came and went; our fighters are still on the ramp.',
  'The lagoons of the Marshalls are ours, and the staging ground is ready.',
  'Coral runways, fighters on every one. The Gilberts are held.',
  'Two specks of sand, and Hawaii is within reach. Our flag is on both.',
  'Their picket line is broken. The central Pacific is open.',
  'Johnston is ours. The islands lie just beyond the horizon.',
  'The atoll is taken. Crews cheer on the flight decks as the sun goes down.',
  'The flying-boat base is silent. The road to Oahu is clear.',
  'The first Hawaiian island is ours. Every plane they had is on the bottom or on the ramp.',
  'The war in the Pacific is decided where it counts. The fleet cheers until the men lose their voices.',
];
export function cinegiornale(k, cambia, giap = false) {
  const i = isoleDi(giap)[k - 1];
  if (!i) return null;
  if (cambia === 'persa') return { titolo: `${i.nome}: LOST`, testo: `The enemy counterattacked at dawn and took ${i.nome} back. Our units fell back to the sea. The front has moved.` };
  if (cambia === 'ripresa') return { titolo: `${i.nome}: RETAKEN`, testo: `Our flag is back on ${i.nome}. The counterattack broke on the beaches and the front holds again.` };
  return { titolo: `${i.nome}: OURS`, testo: giap ? PRESA_GIAP[k - 1] : PRESA[k - 1] };
}

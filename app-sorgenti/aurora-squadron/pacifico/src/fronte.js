// Aurora Squadron: Pacific 1942 — il fronte del Pacifico (16/12, campagna dinamica). Le dieci operazioni della campagna sono dieci
// isole in fila, da Midway verso il Giappone. L'isola di un'operazione si prende completando le sue dieci missioni; ma il nemico
// reagisce: ogni missione fallita aumenta la sua PRESSIONE su quell'isola (`pen`), ogni missione riuscita la fa calare. Con troppa
// pressione un'isola già presa si PERDE (il fronte arretra) e si riprende vincendo di nuovo in quel settore.
// Tutto si ricava dalle missioni già completate (c.missioni) più un solo numero salvato per isola (c.fronte.pen): i salvataggi
// vecchi si leggono intatti. Qui solo logica e dati, niente schermo.
import { MISSIONI, CAPITOLI } from './sim/missioni.js';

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
  const v = ISOLE.map(i => ({ ...i, ...isola(c, i.k) }));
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
export function cinegiornale(k, cambia) {
  const i = ISOLE[k - 1];
  if (!i) return null;
  if (cambia === 'persa') return { titolo: `${i.nome}: LOST`, testo: `The enemy counterattacked at dawn and took ${i.nome} back. Our units fell back to the sea. The front has moved.` };
  if (cambia === 'ripresa') return { titolo: `${i.nome}: RETAKEN`, testo: `Our flag is back on ${i.nome}. The counterattack broke on the beaches and the front holds again.` };
  return { titolo: `${i.nome}: OURS`, testo: PRESA[k - 1] };
}

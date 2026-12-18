// Aurora Squadron: Pacific 1942 — i compagni di squadriglia (16/12, carriera). Ogni gregario ha un nome, un grado che sale con
// gli abbattimenti, i voli fatti e uno stato: in forma, ferito (manca per un paio di voli) o caduto (resta nel memoriale).
// Qui solo logica e dati, niente schermo: carriera.js la salva dentro la carriera (`squadra`, `reclute`), main.js assegna i
// piloti a ogni volo con gregari e la radio li chiama per cognome. Nomi inventati, non di persone reali.

export const GRADI_COMPAGNI = [
  { da: 0, sigla: 'ENS', nome: 'ENSIGN' },
  { da: 3, sigla: 'LTJG', nome: 'LIEUTENANT (J.G.)' },
  { da: 8, sigla: 'LT', nome: 'LIEUTENANT' },
  { da: 15, sigla: 'LCDR', nome: 'LIEUTENANT COMMANDER' },
  { da: 30, sigla: 'CDR', nome: 'COMMANDER' },
];
export function gradoCompagno(abbattuti) {
  let i = 0;
  while (i + 1 < GRADI_COMPAGNI.length && abbattuti >= GRADI_COMPAGNI[i + 1].da) i++;
  return i;
}
const COGNOMI = ['DUNN', 'HALE', 'MORENO', 'NOVAK', 'BRANDT', 'OKAFOR', 'KOWALSKI', 'LINDQVIST', 'RYAN', 'COSTA', 'WHITLOCK', 'TANAKA', 'MERCER', 'DELANEY', 'HOLLIS', 'VARGA', 'PRUITT', 'SANTORO', 'BECKER', 'IVERSEN', 'MCCABE', 'ROSSI', 'THORNE', 'GALLO', 'PARISH', 'KEMP', 'LOWELL', 'ORTIZ', 'FINCH', 'DRAKE'];
const INIZIALI = 'JRWTBCDHMEFGLPSA';
export const ROSTER_MAX = 24, VIVI_MAX = 8, CADUTI_MAX = 12;
const RECUPERO = 2;   // voli che manca un ferito

const attivo = p => p.s === 0 || (p.s === 1 && p.r <= 0);
// (regole 79) dalla parte del Giappone gli stessi compagni (stesso id, stessi abbattimenti) si vedono con nome e grado della
// Marina imperiale: solo la veste, la carriera salva sempre il nome americano. `vestiSquadriglia(true)` la accende.
const GRADI_GIAP = ['PO', 'CPO', 'ENS', 'LTJG', 'LT'];
const COGNOMI_GIAP = ['SAKAI', 'NISHIZAWA', 'YAMAMOTO', 'ENDO', 'KOBAYASHI', 'HAYASHI', 'FUJITA', 'MORI', 'OTA', 'KATO', 'IWAMOTO', 'ABE', 'NAKAJIMA', 'SATO', 'TAKEDA', 'MIYAZAKI', 'HARA', 'OKABE', 'SUGIURA', 'KIMURA'];
const INIZIALI_GIAP = 'HKMSTYNIAR';
let giapVeste = false;
export const vestiSquadriglia = si => { giapVeste = !!si; };
const nomeDi = p => (giapVeste ? `${INIZIALI_GIAP[(p.id * 3) % INIZIALI_GIAP.length]}. ${COGNOMI_GIAP[(p.id * 7 + 2) % COGNOMI_GIAP.length]}` : p.n);
export const nomeCompleto = p => `${giapVeste ? GRADI_GIAP[gradoCompagno(p.a)] : GRADI_COMPAGNI[gradoCompagno(p.a)].sigla} ${nomeDi(p)}`;
export const cognome = p => nomeDi(p).split(' ').pop();

function nuovo(c) {
  const k = c.reclute++;
  const usati = new Set(c.squadra.map(p => p.n));
  let n, j = 0;
  do { n = `${INIZIALI[(k + j * 3) % INIZIALI.length]}. ${COGNOMI[(k * 7 + 3 + j) % COGNOMI.length]}`; j++; } while (usati.has(n) && j < 60);
  const p = { id: k + 1, n, a: 0, v: 0, s: 0, r: 0 };
  c.squadra.push(p);
  return p;
}
// i piloti del prossimo volo: i più esperti tra quelli in forma, e se mancano ne arrivano di nuovi. Cambia la carriera (nuove
// reclute): chi chiama poi la scrive. `scrivi: false` solo per l'anteprima del briefing (niente reclute vere: nomi provvisori)
export function assegna(c, n, scrivi = true) {
  const pronti = c.squadra.filter(attivo).sort((x, y) => y.a - x.a || x.id - y.id).slice(0, n);
  const fuori = [];
  if (pronti.length < n) {
    if (scrivi) while (pronti.length < n) pronti.push(nuovo(c));
    else { const copia = { squadra: c.squadra.map(p => ({ ...p })), reclute: c.reclute }; while (pronti.length < n) pronti.push({ ...nuovo(copia), provvisorio: true }); }
  }
  void fuori;
  return pronti;
}
// il volo è finito: chi ha volato conta il volo e gli abbattimenti, chi è stato abbattuto muore (55%) o torna ferito, chi era
// ferito e non ha volato si rimette un poco. `ids`: i piloti assegnati (posto k = gregario k), `piani`: gli aerei dei gregari
// (s.stormo, flag `gregario`). Torna gli eventi per il debriefing
export function chiudiVolo(c, ids, piani, seme) {
  const eventi = [];
  const per = new Map(c.squadra.map(p => [p.id, p]));
  for (const p of c.squadra) if (p.s === 1 && p.r > 0 && !ids.includes(p.id)) p.r--;
  ids.forEach((id, k) => {
    const p = per.get(id);
    if (!p) return;
    const pi = piani.find(a => a.gregario && a.posto === k);
    const grPrima = gradoCompagno(p.a);
    p.v++; p.a += pi ? pi.abb | 0 : 0;
    p.s = 0; p.r = 0;
    if (pi && !pi.vivo) {
      const muore = ((p.id * 37 + seme * 11 + p.v * 5) % 100) < 55;
      p.s = muore ? 2 : 1; p.r = muore ? 0 : RECUPERO;
      eventi.push({ id, tipo: muore ? 'caduto' : 'ferito', nome: nomeCompleto(p) });
    } else if (gradoCompagno(p.a) > grPrima) eventi.push({ id, tipo: 'promosso', nome: nomeCompleto(p), grado: GRADI_COMPAGNI[gradoCompagno(p.a)].nome });
  });
  // il memoriale e la squadra non crescono all'infinito: restano i caduti più recenti e i vivi più esperti
  const caduti = c.squadra.filter(p => p.s === 2), vivi = c.squadra.filter(p => p.s !== 2);
  const teniVivi = new Set(vivi.sort((x, y) => (ids.includes(y.id) - ids.includes(x.id)) || y.a - x.a || y.v - x.v).slice(0, VIVI_MAX).map(p => p.id));
  const teniCaduti = new Set(caduti.sort((x, y) => y.id - x.id).slice(0, CADUTI_MAX).map(p => p.id));
  c.squadra = c.squadra.filter(p => (p.s === 2 ? teniCaduti : teniVivi).has(p.id));
  return eventi;
}

// (16/12, fronte) un'isola presa porta un rinforzo: un pilota con un po' di esperienza, se c'è posto. Torna il pilota o null
export function rinforzo(c) {
  if (c.squadra.filter(p => p.s !== 2).length >= VIVI_MAX) return null;
  const p = nuovo(c); p.a = 2; p.v = 2;
  return p;
}
// un'isola persa costa un compagno: il più esperto tra quelli in forma resta ferito per un paio di voli. Torna il pilota o null
export function perditaFronte(c) {
  const p = c.squadra.filter(x => x.s === 0).sort((x, y) => y.v - x.v || y.a - x.a)[0];
  if (!p) return null;
  p.s = 1; p.r = RECUPERO;
  return p;
}

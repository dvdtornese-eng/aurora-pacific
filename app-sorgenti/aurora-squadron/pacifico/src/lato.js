// Aurora Squadron: Pacific 1942 — da che parte combatte il giocatore (16/12, regole 51).
// Davide: «se io scelgo aereo giapponese i miei wingman devono essere dello stesso tipo (se io sono giappo anche loro giappo)
// e di conseguenza i miei avversari devono essere americani e viceversa». Chi pilota l'A6M Zero o il Japanese Fighter è
// dalla parte del Giappone. La SIMULAZIONE non cambia: «amici» e «nemici» sono sempre le stesse squadre (blu e rossa), perciò
// niente cambia nei conti; cambia ciò che si vede e si sente (modelli degli aerei, delle navi, voci della radio).
// Solo dati e due funzioni: niente three.js, si legge anche da Node.
export const GIAPPONESI = ['a6m', 'jfight'];
export const giapponese = aereo => GIAPPONESI.includes(aereo);

// i gregari volano lo stesso aereo del giocatore: il numero è l'indice in MODELLI_BATTAGLIA (sim/battaglia.js).
// Lo Zero (a6m) è il modello 0, già nella battaglia; il P-47 è il «f4f» (nemici3d.js lo veste col P-47).
export const MODELLO_GREGARIO = { p51: 4, f4u: 3, p47: 2, p38: 8, tbf: 9, sbd: 10, a6m: 0, jfight: 11, f6f: 12 };

// la radio dalla parte del Giappone: stesse frasi, altre voci e altro nemico
// il nemico si chiama in un altro modo (anche nei fogli del menu: briefing, campagna, debriefing)
const NEMICI = [[/ZEROS/g, 'YANKEES'], [/Zeros/g, 'Grummans'], [/Zero/g, 'Grumman'], [/IJN DESTROYER/g, 'US DESTROYER']];
const VOCI = [
  [/RED THREE/g, 'SAKURA THREE'], [/RED TWO/g, 'SAKURA TWO'], [/Red Leader/g, 'Sakura Leader'], [/Red Three/g, 'Sakura Three'],
  [/Red Two/g, 'Sakura Two'], [/Red flight/g, 'Sakura flight'], [/MIDWAY/g, 'AIRBASE'], [/Midway/g, 'the base'],
  [/B-17s/g, 'Bettys'], [/B-17/g, 'Betty'], [/FORTRESS LEAD/g, 'BETTY LEAD'], [/Fortress(es)?/g, 'Betty$1'], [/LADY LEX/g, 'AKAGI'], [/Battleship Kirishima/g, 'Battleship North Carolina'], [/\bLSO\b/g, 'LANDING OFFICER'], [/Navy/g, 'Fleet'], ...NEMICI,
];
export function veste(testo) { for (const [da, a] of VOCI) testo = testo.replace(da, a); return testo; }
export function vesteNemici(testo) { for (const [da, a] of NEMICI) testo = testo.replace(da, a); return testo; }
// i testi di un pezzo di pagina, nodo per nodo (niente HTML riscritto)
export function vesteNemiciIn(el) {
  const w = document.createTreeWalker(el, NodeFilter.SHOW_TEXT);
  for (let n = w.nextNode(); n; n = w.nextNode()) { const t = vesteNemici(n.nodeValue); if (t !== n.nodeValue) n.nodeValue = t; }
}

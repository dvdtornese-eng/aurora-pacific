// Aurora Squadron: Pacific 1942 — da che parte combatte il giocatore (16/12, regole 51).
// Davide: «se io scelgo aereo giapponese i miei wingman devono essere dello stesso tipo (se io sono giappo anche loro giappo)
// e di conseguenza i miei avversari devono essere americani e viceversa». Chi pilota l'A6M Zero o il Japanese Fighter è
// dalla parte del Giappone. La SIMULAZIONE non cambia: «amici» e «nemici» sono sempre le stesse squadre (blu e rossa), perciò
// niente cambia nei conti; cambia ciò che si vede e si sente (modelli degli aerei, delle navi, voci della radio).
// Solo dati e due funzioni: niente three.js, si legge anche da Node.
export const GIAPPONESI = ['a6m', 'jfight', 'g3m', 'a6m46'];
export const giapponese = aereo => GIAPPONESI.includes(aereo);

// i gregari volano lo stesso aereo del giocatore: il numero è l'indice in MODELLI_BATTAGLIA (sim/battaglia.js).
// Lo Zero (a6m) è il modello 0, già nella battaglia; il P-47 è il «f4f» (nemici3d.js lo veste col P-47).
export const MODELLO_GREGARIO = { p51: 4, f4u: 3, p47: 2, p38: 8, tbf: 9, sbd: 10, a6m: 0, jfight: 11, f6f: 12, g3m: 5, c47: 13, p47d: 14, a6m46: 15, rustwing: 16 };   // (18/12) p47d, a6m46, rustwing: ognuno col suo modello leggero (in coda a MODELLI_BATTAGLIA)

// la radio dalla parte del Giappone: stesse frasi, altre voci e altro nemico
const VOCI = [
  [/RED THREE/g, 'SAKURA THREE'], [/RED TWO/g, 'SAKURA TWO'], [/Red Leader/g, 'Sakura Leader'], [/Red Three/g, 'Sakura Three'],
  [/Red Two/g, 'Sakura Two'], [/Red flight/g, 'Sakura flight'], [/MIDWAY/g, 'AIRBASE'], [/Midway/g, 'the base'],
  [/B-17s/g, 'Bettys'], [/B-17/g, 'Betty'], [/FORTRESS LEAD/g, 'BETTY LEAD'], [/Fortress(es)?/g, 'Betty$1'], [/LADY LEX/g, 'AKAGI'], [/Battleship Kirishima/g, 'Battleship North Carolina'], [/IJN DESTROYER/g, 'US DESTROYER'],
  [/ZEROS/g, 'YANKEES'], [/Zeros/g, 'Grummans'], [/Zero/g, 'Grumman'], [/Navy/g, 'Fleet'],
];
export function veste(testo) { for (const [da, a] of VOCI) testo = testo.replace(da, a); return testo; }

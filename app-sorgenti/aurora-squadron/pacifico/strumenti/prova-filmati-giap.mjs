// Prova dei filmati d'operazione dalla parte del Giappone (18/12, «FG»; commit originale 5e1309d), senza browser:
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-filmati-giap.mjs
// Chi gioca per il Giappone (A6M, Japanese Fighter) vede il filmato dal ponte giapponese: carta ruotata che parte dall'AKAGI, corsa libera senza
// catapulta sulla pista giapponese, atterraggio sul suo ponte, radio con le voci giapponesi, finale della campagna giapponese, i gregari col suo aereo.
// Dalla parte americana tutto resta com'era. Esce con codice 1 se un controllo fallisce.
import { nuovaPartita } from '../src/sim/volo.js';
import { PORTAEREI } from '../src/sim/mondo.js';
import { copioneOperazione, FILMATI, FINALE_GIAP } from '../src/apertura/filmati-dati.js';
import { svgMappa } from '../src/filmati.js';
import { veste } from '../src/lato.js';

let errori = 0;
const ok = (cond, msg) => { if (!cond) { console.error('  MALE: ' + msg); errori++; } else console.log('  ok: ' + msg); };
const forma = c => c.inquadrature.map(q => q.nome).join(' ');
const modelli = c => [...new Set(c.inquadrature.flatMap(q => Object.values(q.attori || {}).filter(a => a.ruolo === 'gregario').map(a => a.modello)))];
const decollo = c => c.inquadrature.find(q => q.nome === 'decollo'), atterra = c => c.inquadrature.find(q => q.nome === 'atterraggio');
const eventi = q => q.eventi.map(e => e.nome || e.fai).join(' ');
const ops = Object.keys(FILMATI).map(Number);

console.log('1. dalla parte americana tutto com\'era');
nuovaPartita(1, 'esplora');
let durateUsa = null;
{
  const us = ops.map(k => copioneOperazione(k)), f4u = ops.map(k => copioneOperazione(k, 'f4u')), p51 = ops.map(k => copioneOperazione(k, 'p51'));
  ok(JSON.stringify(us.map(c => c.durata)) === JSON.stringify(f4u.map(c => c.durata)) && JSON.stringify(us.map(forma)) === JSON.stringify(p51.map(forma)), 'senza aereo, col Corsair o col P-51D: stesse riprese e stessa durata (' + ops.length + ' filmati)');
  durateUsa = us.map(c => c.durata);
  const c1 = copioneOperazione(1);
  ok(c1.navetta && c1.navetta.da > 0 && /catapulta/.test(eventi(decollo(c1))) && /scossa/.test(eventi(decollo(c1))), 'il decollo ha la catapulta (la navetta, il suono e la scossa)');
  ok(JSON.stringify(modelli(c1)) === '["f4u"]' && Math.abs(decollo(c1).attori.eroe.chiavi[3][2] - PORTAEREI.pista.a[0]) < 0.01, 'i gregari sono Corsair e il capo corre sulla corsia del ponte (X ' + PORTAEREI.pista.a[0] + ')');
  const m = svgMappa(FILMATI[1], false);
  ok(/MIDWAY/.test(m) && !/AKAGI|fm-freccia|rotate\(180/.test(m), 'la carta parte dal Midway, senza la ruotata e senza la punta giapponese');
}

console.log('2. dalla parte del Giappone');
for (const aereo of ['a6m', 'jfight']) {
  nuovaPartita(1, 'esplora', { aereo });   // vestiPortaerei: il ponte giapponese, la pista a X 2
  const nome = aereo === 'a6m' ? 'A6M Zero' : 'Japanese Fighter', X = PORTAEREI.pista.a[0];
  ok(X === 2, `${nome}: il ponte è quello giapponese (pista a X ${X})`);
  const cop = ops.map(k => copioneOperazione(k, aereo));
  let conCata = 0, conNavetta = 0, suPista = 0, oltrePrua = 0, giu = 0, ruotaViva = 0;
  for (const [i, k] of ops.entries()) {
    const c = cop[i], d = decollo(c), a = atterra(c);
    if (d) {
      if (/catapulta|scossa/.test(eventi(d))) conCata++;
      if (c.navetta) conNavetta++;
      const ch = d.attori.eroe.chiavi;
      if (ch.every(([, , x]) => x === X)) suPista++;
      if (ch[ch.length - 1][1] > 124) oltrePrua++;
      if (ch[0][1] < 0 && ch[0][1] === ch[1][1]) giu++;
    }
    if (a && a.attori.eroe.chiavi.every(([, , x]) => x === X)) ruotaViva++;
  }
  const nDecolli = cop.filter(c => decollo(c)).length, nAtterra = cop.filter(c => atterra(c)).length;
  ok(nDecolli === 10 && nAtterra === 1, `${nome}: dieci decolli e un atterraggio, come dalla parte americana`);
  ok(conCata === 0 && conNavetta === 0, `${nome}: il ponte giapponese non ha la catapulta (niente navetta, niente suono, niente scossa)`);
  ok(suPista === nDecolli && oltrePrua === nDecolli && giu === nDecolli, `${nome}: la corsa libera parte ferma da 40 m a poppa e resta sulla pista giapponese fino oltre la prua (X ${X})`);
  ok(ruotaViva === 1, `${nome}: l'atterraggio sta sulla pista giapponese (X ${X})`);
  const tutti = new Set(cop.flatMap(modelli));
  ok(tutti.size === 1 && [...tutti][0] === (aereo === 'a6m' ? 'zero' : 'jfight'), `${nome}: i gregari volano il suo aereo (${[...tutti].join(' ')})`);
  ok(JSON.stringify(cop.map(c => c.durata)) === JSON.stringify(durateUsa), `${nome}: stessa durata dei filmati della parte americana`);
}
{
  nuovaPartita(1, 'esplora', { aereo: 'a6m' });
  const c = copioneOperazione(11, 'a6m'), r = c.inquadrature[0].eventi.map(e => e.testo || '').join('|');
  ok(c.inquadrature.length === 3 && /rotta/.test(forma(c)) && /atterraggio/.test(forma(c)), 'il filmato finale: carta, rotta, atterraggio');
  const a = atterra(c), ev = a.eventi.filter(e => e.nome === 'radio'), via = c.inquadrature[0].eventi.filter(e => e.nome === 'radio');
  ok(ev.length === 1 && /^Sakura Leader, you are on the glide path/.test(ev[0].testo) && ev[0].chi === 'LSO' && via.length === 1 && via[0].chi === 'AIRBASE' && /American carriers are turning away/.test(via[0].testo), 'il filmato finale giapponese ha la sua radio (la base, poi il segnalatore a Sakura Leader), non quella del Midway');
  ok(FINALE_GIAP[11].radio.every(([chi, t]) => !/MIDWAY|Red |Mustang/.test(chi + t)) && /AKAGI/.test(FINALE_GIAP[11].radio[2][0]) && FINALE_GIAP[11].luogo === 'THE FLEET HOLDS', 'FINALE_GIAP[11]: luogo, marca e radio giapponesi (nessuna voce americana)');
  ok(veste('MIDWAY') === 'AIRBASE' && veste('RED TWO') === 'SAKURA TWO' && veste('Red flight') === 'Sakura flight', 'le voci della radio dei filmati vengono da lato.js (veste)');
  const m = svgMappa({ ...FILMATI[1] }, true);
  ok(/AKAGI/.test(m) && !/MIDWAY/.test(m) && /rotate\(180 160 100\)/.test(m) && /id="fm-freccia"/.test(m) && /translate\(24 170\)/.test(m), 'la carta è ruotata di 180°: parte dall\'AKAGI, la terra ruota, la punta della rotta c\'è, il nord sta in basso a sinistra');
  const pos = /<circle cx="([\d.]+)" cy="([\d.]+)" r="11"/.exec(m);
  ok(pos && Math.abs(+pos[1] - (320 - FILMATI[1].bersaglio[0] * 320)) < 0.2 && Math.abs(+pos[2] - (200 - FILMATI[1].bersaglio[1] * 200)) < 0.2, 'il bersaglio è dall\'altra parte: la carta è vista dal Giappone (320 − x, 200 − y)');
  ok(svgMappa({ ...FILMATI[11], ...FINALE_GIAP[11] }, true).includes('THE AMERICANS WITHDRAW'), 'la marca del finale giapponese sta sulla carta');
}
if (errori) { console.error(`${errori} controlli falliti`); process.exit(1); }
console.log('tutto ok');

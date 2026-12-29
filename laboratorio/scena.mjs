// Il filmato d'apertura e la radio di una missione dello studio. Qui solo dati: la pagina li mostra (app.mjs), il gioco li
// legge (godot/avvio/bozza.gd), i controlli sono quelli delle missioni del gioco (gioco.mjs).
// Filmato: nella bozza «apertura» = "originale" (quello della missione di partenza) o {riprese, inquadrature}: le riprese sono le
// scelte fatte qui, le inquadrature ciò che il gioco proietta (formato di godot/regia/filmato.gd).
// Radio: le frasi del gioco riscritte stanno in «testi»; le frasi nuove in «radio» {chiave: {voce, testo}}, e il loro momento è un
// innesco della missione.

// ---- il filmato ----
/** dove sta la camera (metri, rispetto al soggetto: destra, alto, −avanti) per un aereo di 12 m e per una nave di 200 m */
export const RIPRESE = {
  accanto: { nome: 'Di fianco', fov: [46, 44], aereo: [[16, 3, -6], [13, 2.5, 8]], nave: [[170, 30, -90], [140, 26, 80]] },
  davanti: { nome: 'Di fronte', fov: [42, 40], aereo: [[4, 2, -30], [3, 1.5, -15]], nave: [[60, 28, -380], [45, 22, -240]] },
  dietro: { nome: 'Da dietro', fov: [48, 46], aereo: [[0, 6, 26], [0, 4, 16]], nave: [[30, 70, 350], [20, 50, 240]] },
  alto: { nome: 'Dall’alto', fov: [50, 48], aereo: [[8, 34, 22], [5, 22, 14]], nave: [[90, 320, 190], [60, 240, 130]] },
  giro: { nome: 'Gli gira attorno', fov: [48, 48], aereo: [[19, 4, 10], [-19, 7, 10]], nave: [[230, 40, 130], [-230, 60, 130]] },
};
export const RIPRESE_AL_MASSIMO = 4, SECONDI = [1.5, 5], FINALE_S = 2.5, APERTURA_S = 15;

const nome = id => id.replaceAll('_', ' ');

/** ciò che all'inizio della missione c'è già, coi nomi che il gioco sa cercare (Partita.cerca) */
export function soggetti(m) {
  const fuori = [{ chi: 'giocatore', nome: 'il tuo aereo', tipo: m.giocatore.tipo }];
  for (const [amici, prefisso, che] of [[true, 'gregario_', 'compagni'], [false, 'nemico_', 'nemici']]) {
    let n = 1;
    for (const g of m.gruppi || []) {
      if (g.in_attesa || (g.parte === m.giocatore.parte) !== amici) continue;
      fuori.push({ chi: prefisso + n, nome: `${nome(g.id) === che ? che : `${che}: ${nome(g.id)}`} (${g.tipo})`, tipo: g.tipo });
      n += g.quanti;
    }
  }
  (m.navi || []).forEach((v, i) => fuori.push({ chi: `nave_${i + 1}`, nome: v.nome || nome(v.id), tipo: v.tipo, nave: true }));
  return fuori;
}

const giro = (v, k) => v.map(x => Math.round(x * k * 10) / 10);
/** quanto è più grande del soggetto di misura: un quadrimotore chiede la camera più lontana, un caccia sottomarino più vicina */
function scala(soggetto, catalogo) {
  if (soggetto.nave) return Math.max(0.55, (catalogo?.navi?.find(x => x.id === soggetto.tipo)?.misura || 200) / 200);
  return Math.max(1, (catalogo?.aerei?.find(x => x.id === soggetto.tipo)?.misura || 12) / 13);
}

/** le inquadrature di un filmato fatto qui: le riprese scelte, poi l'ultima sul proprio aereo che passa ai comandi.
 *  Una ripresa di qualcuno che non c'è più passa al proprio aereo. */
export function inquadrature(m, riprese, catalogo) {
  const chi = soggetti(m);
  const una = (tipo, soggetto, dura) => {
    const r = RIPRESE[tipo] || RIPRESE.accanto, k = scala(soggetto, catalogo), [da, a] = r[soggetto.nave ? 'nave' : 'aereo'];
    const stretta = soggetto.nave ? 1.7 : 1.6;
    return { dura, camera: 'legata', chi: soggetto.chi, assetto: 'rotta', da: giro(da, k), a: giro(a, k), fov: r.fov, mano: 0.2,
      in_piedi: { da: giro(da, k * stretta), a: giro(a, k * stretta), fov: r.fov.map(f => f + 12) } };
  };
  const fuori = riprese.map(r => una(r.tipo, chi.find(x => x.chi === r.chi) || chi[0], r.s));
  const k = scala(chi[0], catalogo);
  fuori.push({ dura: FINALE_S, camera: 'legata', chi: 'giocatore', assetto: 'rotta', da: giro([7, 3, 14], k), a: giro([2, 2, 10], k), fov: [46, 52], mano: 0.2,
    in_piedi: { da: giro([8, 4, 21], k), a: giro([2, 2.5, 15], k), fov: [60, 64] }, arrivo: 'gioco' });
  return fuori;
}

export const durata = riprese => riprese.reduce((n, r) => n + r.s, FINALE_S);

/** l'apertura com'è adesso, da scrivere nella bozza */
export const apertura = (m, scelta, catalogo) => !scelta ? {} : scelta === 'originale' ? { apertura: 'originale' }
  : { apertura: { riprese: scelta.riprese, inquadrature: inquadrature(m, scelta.riprese, catalogo) } };

// ---- la radio ----
export const FRASI_AL_MASSIMO = 24, PAROLE_AL_MASSIMO = 16;
export const corta = t => t.replace(/\s+/g, ' ').trim().split(' ').slice(0, PAROLE_AL_MASSIMO).join(' ').slice(0, 200);
/** chi parla, quando il file della missione non gli dà un nome suo */
const VOCI = { io: 'Tu (a bassa voce)', capo: 'Il capo', controllo: 'Il controllo da terra', coda: 'Il mitragliere di coda', mitragliere: 'Il mitragliere', due: 'Numero due', tre: 'Numero tre', quattro: 'Numero quattro' };
export const chiParla = (voci, v) => voci?.[v]?.nome?.it || VOCI[v] || nome(v || '?').replace(/^./, c => c.toUpperCase());

export const nemici = m => (m.gruppi || []).filter(g => g.parte !== m.giocatore.parte).map(g => g.id);
/** i posti a cui ci si può avvicinare: [id, nome] */
export const posti = m => [
  ...(m.gruppi || []).filter(g => g.parte !== m.giocatore.parte).map(g => [g.id, g.id === 'nemici' ? 'i nemici' : `nemici: ${nome(g.id)}`]),
  ...(m.navi || []).map(v => [v.id, v.nome || nome(v.id)]),
  ...(m.bersagli || []).map(b => [b.id, b.nome || nome(b.id)]),
  ...Object.keys(m.punti || {}).map(p => [p, `il punto ${nome(p)}`]),
];

export const QUANDI = { tempo: 'dopo un po’ di secondi', abbattuti: 'quando cadono dei nemici', distanza: 'quando ti avvicini a…', obiettivo: 'quando un obiettivo è deciso' };
/** quali momenti hanno senso in questa missione */
export const quandi = m => Object.keys(QUANDI).filter(q => q === 'tempo' || (q === 'abbattuti' && nemici(m).length) || (q === 'distanza' && posti(m).length) || (q === 'obiettivo' && m.obiettivi?.length));
/** il momento di partenza di un tipo */
export function seNuovo(m, tipo) {
  if (tipo === 'abbattuti') return { tipo, gruppo: nemici(m), almeno: 1 };
  if (tipo === 'distanza') return { tipo, a: 'giocatore', b: posti(m)[0][0], sotto_m: 2000 };
  if (tipo === 'obiettivo') return { tipo, id: m.obiettivi[0].id, stato: 'riuscito' };
  return { tipo: 'tempo', secondi: 10 };
}

const azioni = i => (i.allora || []).filter(a => a.tipo === 'radio');
const scritta = chiave => /\.radio\.studio_\d+$/.test(chiave);
/** le frasi alla radio della missione del gioco, nell'ordine in cui stanno: [{chiave, quando}] */
export const delGioco = m => (m.inneschi || []).flatMap(i => azioni(i).flatMap(a => [a.battuta].flat().filter(k => !scritta(k))
  .map(chiave => ({ chiave, quando: i.se?.tipo === 'tempo' ? `a ${i.se.secondi} secondi` : `«${nome(i.id)}»` }))));
/** le frasi scritte qui: [{chiave, innesco}], finché il loro innesco c'è ancora */
export const mie = m => (m.inneschi || []).flatMap(i => azioni(i).flatMap(a => [a.battuta].flat().filter(scritta).map(chiave => ({ chiave, innesco: i }))));

/** aggiunge una frase: il suo innesco nella missione e la sua riga in `radio`; ritorna la chiave, o null se sono troppe */
export function nuovaFrase(m, base, radio, voce) {
  if (mie(m).length >= FRASI_AL_MASSIMO) return null;
  const presi = new Set([...(m.inneschi || []).map(i => i.id), ...Object.keys(radio).map(k => k.split('.').pop())]);
  let n = 1;
  while (presi.has(`studio_${n}`)) n++;
  const chiave = `${base}.radio.studio_${n}`;
  (m.inneschi ||= []).push({ id: `studio_${n}`, se: seNuovo(m, 'tempo'), allora: [{ tipo: 'radio', battuta: chiave }] });
  radio[chiave] = { voce, testo: 'Scrivi qui la tua frase.' };
  return chiave;
}

export function togliFrase(m, chiave) {
  m.inneschi = m.inneschi.filter(i => !azioni(i).some(a => a.battuta === chiave));
}

/** solo le righe di `radio` che la missione dice davvero */
export const radioUsata = (m, radio) => {
  const usate = new Set(mie(m).map(x => x.chiave));
  const fuori = Object.fromEntries(Object.entries(radio).filter(([k]) => usate.has(k)));
  return Object.keys(fuori).length ? { radio: fuori } : {};
};

/** i testi della missione con la radio della bozza dentro, per il controllo del gioco */
export function testiConRadio(testi, riscritte = {}, radio = {}) {
  const fuori = { ...testi, testi: { ...testi.testi } };
  for (const [k, t] of Object.entries(riscritte)) if (/\.radio\./.test(k) && fuori.testi[k]) fuori.testi[k] = { voce: fuori.testi[k].voce, en: t, it: t };
    else if (/\.obiettivo\.studio_\d+$/.test(k)) fuori.testi[k] = { en: t, it: t };
  for (const [k, r] of Object.entries(radio)) fuori.testi[k] = { voce: r.voce, en: r.testo, it: r.testo };
  return fuori;
}

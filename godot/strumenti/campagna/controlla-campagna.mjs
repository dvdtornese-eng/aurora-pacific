// Controlla i dati della campagna storica: numeri, date, aerei del periodo, fonti, regole di Davide, trailer, e ogni missione giocabile
// (formato, riferimenti, testi in due lingue, sequenza d'apertura, prova a secco).
// Uso: node godot/strumenti/campagna/controlla-campagna.mjs   (esce con 1 se qualcosa non va)
import { controllaApertura, controllaComuni, controllaMissione, DOCUMENTI, elencoMissioni, leggi } from './missione.mjs';
import { verifica } from './prova-a-secco.mjs';

const campagna = leggi('campagna.json');
const vecchie = leggi('dati/vecchie-missioni.json', DOCUMENTI);
const { trailer } = leggi('filmati.json');

const TIPI = ['combattimento', 'intercettazione', 'scorta', 'difesa_flotta', 'attacco_navi', 'attacco_terra', 'ricognizione',
  'pattugliamento', 'bombardamento', 'siluri', 'difesa_base', 'portaerei'];
const TIPI_ATTACCO = ['attacco_navi', 'attacco_terra', 'bombardamento', 'siluri', 'portaerei'];
const RUOLI = { m1: 'principale', m2: 'principale', m3: 'principale', m4: 'finale', s1: 'secondaria', s2: 'secondaria', g1: 'giapponese', g2: 'giapponese' };
// prima data in cui l'aereo del giocatore è accettato nel Pacifico (dai fatti in mezzi-storici.json e nelle schede)
const DAL = { p40: '1941-12-07', f4f: '1941-12-08', sbd: '1941-12-07', a6m: '1941-12-07', g3m: '1941-12-07', g4m: '1941-12-08', pby: '1941-12-07', b25: '1942-04-12', tbf: '1942-06-04',
  p38: '1942-08-04', f4u: '1943-02-13', f5: '1942-12-01', f6f: '1943-08-31', pb4y: '1943-02-14', p47d: '1943-08-16', p47: '1943-08-16', p51: '1945-01-01' };
const AL = { p40: '1945-09-02', f4f: '1943-12-31', b25: '1945-09-02' };
const GIAPPONESI = ['a6m', 'g3m', 'g4m'];
const MESI_OK = /^19(41|42|43|44|45)-\d\d-\d\d$/;

const guai = [];
const controlla = (ok, testo) => { if (!ok) guai.push(testo); };
const parole = t => t.trim().split(/\s+/).length;
const minuti = s => { const [, a, b] = s.match(/^(\d+):(\d\d) /) || []; return a === undefined ? NaN : +a + b / 60; };

const missioni = campagna.operazioni.flatMap(o => o.missioni);
const perId = new Map(missioni.map(m => [m.id, m]));

controlla(campagna.operazioni.length === 10, 'le operazioni devono essere 10');
controlla(missioni.length === 80 && perId.size === 80, `le missioni devono essere 80 e tutte diverse, sono ${missioni.length} (${perId.size})`);
for (const t of TIPI) controlla(missioni.some(m => m.tipo === t), `manca il tipo di missione «${t}»`);
for (const campo of ['titolo_it', 'titolo_en', 'gesto_unico']) {
  const visti = new Set();
  for (const m of missioni) { controlla(m[campo] && !visti.has(m[campo]), `${m.id}: ${campo} vuoto o ripetuto («${m[campo]}»)`); visti.add(m[campo]); }
}

for (const o of campagna.operazioni) {
  const n = o.operazione;
  controlla(o.missioni.map(m => m.id).join() === Object.keys(RUOLI).map(k => `op${n}-${k}`).join(), `operazione ${n}: id o ordine sbagliati`);
  const fonti = new Map(o.fonti.map(f => [f.id, f]));
  const fila = o.missioni.filter(m => m.ruolo === 'principale' || m.ruolo === 'finale');
  fila.forEach((m, i) => controlla(!i || fila[i - 1].data <= m.data, `${m.id}: le principali non sono in ordine di data`));
  controlla(o.filmato_apertura.durata_s <= 30, `operazione ${n}: il filmato d'apertura supera i 30 secondi`);

  for (const m of o.missioni) {
    const no = testo => guai.push(`${m.id}: ${testo}`);
    if (m.ruolo !== RUOLI[m.id.split('-')[1]]) no(`ruolo «${m.ruolo}» sbagliato`);
    if (!TIPI.includes(m.tipo) || (m.tipo2 && !TIPI.includes(m.tipo2))) no(`tipo sconosciuto ${m.tipo} / ${m.tipo2}`);
    if (!MESI_OK.test(m.data)) no(`data «${m.data}» non valida`);
    if (!DAL[m.aereo]) no(`aereo «${m.aereo}» senza data d'arrivo`);
    else if (m.data < DAL[m.aereo] || (AL[m.aereo] && m.data > AL[m.aereo])) no(`${m.aereo} fuori dal suo periodo il ${m.data}`);
    if ((m.ruolo === 'giapponese') !== GIAPPONESI.includes(m.aereo)) no('aereo e parte non vanno d\'accordo');
    if (m.si_apre_dopo && !perId.has(m.si_apre_dopo)) no(`si apre dopo una missione che non esiste (${m.si_apre_dopo})`);

    // fonti: ogni fatto ne ha almeno una, dichiarata e aperta davvero
    if (m.documentato.length < (m.storicita === 'documentata' ? 2 : 1)) no('troppo pochi fatti documentati per ciò che dichiara');
    for (const d of m.documentato) {
      if (!d.fonti.length) no(`fatto senza fonte: «${d.fatto.slice(0, 60)}»`);
      for (const f of d.fonti) if (!fonti.get(f)?.aperta || !/^https?:/.test(fonti.get(f).url)) no(`fonte ${f} mancante o mai aperta`);
    }
    if (!['documentata', 'ispirata'].includes(m.storicita)) no('storicità non dichiarata');
    if (!m.inventato.length) no('manca l\'elenco di ciò che è inventato');

    // regole di Davide: carichi solo negli attacchi, niente atterraggio obbligato nelle missioni d'aria
    const attacco = TIPI_ATTACCO.includes(m.tipo);
    if (!attacco && !/^nessuno/.test(m.carico)) no(`carico «${m.carico}» in una missione che non è d'attacco`);
    if (!attacco && /\b(?<!far )(atterr|appont)/i.test([m.obiettivo, ...m.stelle].join(' '))) no('chiede di atterrare in una missione d\'aria');
    if (m.stelle.length !== 2) no('le prove in più devono essere due');
    if (m.obiettivi_dinamici.length < 1 || m.obiettivi_dinamici.length > 3) no('gli obiettivi dinamici devono essere da uno a tre');

    // ciò che legge o sente il giocatore: corto, senza appunti di lavoro
    const testi = [m.titolo_it, m.briefing_it, m.obiettivo, m.debriefing_it, ...m.stelle, ...m.svolgimento, ...m.obiettivi_dinamici.flatMap(d => [d.se, d.allora])];
    for (const t of testi) if (/\[|MANCA|\bop\d+-/.test(t)) no(`appunto di lavoro in un testo del gioco: «${t.slice(0, 60)}»`);
    if (parole(m.briefing_it) > 62) no(`briefing di ${parole(m.briefing_it)} parole`);
    if (parole(m.debriefing_it) > 62) no(`debriefing di ${parole(m.debriefing_it)} parole`);

    const tempi = m.svolgimento.map(minuti);
    if (tempi.some(Number.isNaN) || tempi.some((t, i) => i && t <= tempi[i - 1])) no('le fasi non sono in ordine di tempo');
    if (tempi.at(-1) >= m.durata_min || m.durata_min > 10) no(`ultima fase a ${tempi.at(-1)} minuti su ${m.durata_min}`);
    if (!m.punto_di_ripresa) no('manca il punto di ripresa');
  }
}

// le 100 missioni di oggi: tutte hanno un destino, nessuna base è usata due volte
controlla(vecchie.length === 100 && new Set(vecchie.map(v => v.id)).size === 100, 'le missioni di oggi devono essere 100, una volta sola');
const basi = vecchie.filter(v => v.destino === 'missione').map(v => v.nuova);
controlla(new Set(basi).size === basi.length && basi.every(b => perId.has(b)), 'una missione nuova ha due basi vecchie, o la base non esiste');
controlla(vecchie.every(v => (v.destino === 'missione') === Boolean(v.nuova)), 'una missione di oggi non ha destino');

// trailer: 15 secondi, tagli attaccati, colpi di musica sui tagli
const q = trailer.inquadrature;
controlla(q[0].da === 0 && q.at(-1).a === trailer.durata_s && trailer.durata_s <= 15, 'il trailer deve durare al massimo 15 secondi');
q.forEach((x, i) => controlla(x.a - x.da >= 1 && (!i || x.da === q[i - 1].a), `trailer, inquadratura ${x.n}: buco o durata sotto un secondo`));
for (const c of trailer.musica.colpi_s) controlla(q.some(x => x.da === c), `trailer: il colpo di musica a ${c} s non cade su un taglio`);
controlla(Math.abs(trailer.musica.taglio_a_s - trailer.musica.taglio_da_s - trailer.durata_s) < 0.001, 'trailer: la musica non dura quanto le immagini');

// missioni giocabili: ognuna ha dati, testi, scheda storica e sequenza d'apertura, e regge alla prova a secco
guai.push(...controllaComuni(leggi('testi/comune.json')));
const giocabili = elencoMissioni();
for (const id of giocabili) {
  const scheda = perId.get(id);
  if (!scheda) { guai.push(`${id}: missione giocabile senza scheda in campagna.json`); continue; }
  const m = leggi(`missioni/${id}.json`), testi = leggi(`testi/${id}.json`);
  if (m.id !== id || testi.missione !== id) guai.push(`${id}: nome del file e id diversi`);
  const formato = controllaMissione(m, testi, scheda, campagna.operazioni.find(o => o.missioni.includes(scheda)));
  guai.push(...formato);
  guai.push(...controllaApertura(m, leggi(`filmati/${id}.json`)));
  if (!formato.length) guai.push(...verifica(m, testi, scheda).guai);
}

if (guai.length) { console.error(`CAMPAGNA: ${guai.length} problemi\n- ${guai.join('\n- ')}`); process.exit(1); }
const conta = f => missioni.filter(f).length;
console.log(`Campagna a posto: 80 missioni, ${conta(m => m.storicita === 'documentata')} documentate e ${conta(m => m.storicita === 'ispirata')} ispirate, `
  + `${missioni.reduce((a, m) => a + m.documentato.length, 0)} fatti con fonte, ${basi.length} missioni di oggi rifatte e ${100 - basi.length} nei turni di pattuglia, trailer di ${trailer.durata_s} secondi, ${giocabili.length} missioni giocabili (${giocabili.join(', ')}).`);

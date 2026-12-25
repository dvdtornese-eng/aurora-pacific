// Le missioni giocabili lette da fuori dal gioco: percorsi, controllo del formato e valutatore di riferimento.
// Il vocabolario (condizioni, azioni, compiti) sta in dati/campagna/formato.json; il motore vero è in nucleo/ e deve dare lo stesso esito.
import { existsSync, readFileSync, readdirSync } from 'node:fs';

export const RADICE = new URL('../../../', import.meta.url);
export const DATI = new URL('godot/dati/campagna/', RADICE);
export const DOCUMENTI = new URL('docs/godot/g1/campagna/', RADICE);
export const leggi = (nome, base = DATI) => JSON.parse(readFileSync(new URL(nome, base), 'utf8'));
export const elencoMissioni = () => readdirSync(new URL('missioni/', DATI)).filter(f => f.endsWith('.json')).map(f => f.slice(0, -5)).sort();

const FORMATO = leggi('formato.json');
const VERSIONE = { 'op3-m2': 2, 'op3-m3': 2, 'op1-m1': 3, 'op1-s1': 4, 'op1-g1': 5, 'op4-m4': 5, 'op7-m4': 6, 'op4-m3': 6, 'op7-m3': 7, 'op2-m1': 8, 'op3-g1': 8, 'op1-g2': 9, 'modi': 11, 'op4-g1': 12, 'op9-m2': 16, 'op10-m3': 16, 'op9-m4': 20, 'op8-m4': 20, 'op5-m2': 22 };   // da quale versione del formato esiste ciò che è nato con quella missione; il resto c'è dalla prima
const DUE_MOTORI = ['c47', 'g4m', 'g3m', 'b25', 'b26', 'ki21', 'p38', 'pb4y', 'b29'];   // chi può perderne uno e restare in volo
const NAVE_NASCOSTA = 15;   // da questo formato una nave nemica può restare senza segno, anche sulla carta, finché qualcuno non la trova
const ACCANTO = 11;   // da questo formato chi entra può cominciare vicino a dove è adesso un altro aereo
const RIMBALZO = 13;   // da questo formato ci sono le bombe che rimbalzano sull'acqua e le navi che esplodono («esplode»)
const CATAPULTA = 14;   // da questo formato un aereo può cominciare agganciato alla catapulta di prua («catapulta»)
const FILA = 19;   // da questo formato ci sono le bombe col paracadutino, che si lasciano a file
const FERMI = 10;   // da questo formato un gruppo può restare parcheggiato sul ponte («fermi»), anche verso prua
const FORMAZIONI = ['finger_four', 'sezione', 'vic', 'shotai', 'shotai_colonna', 'echelon_destro', 'echelon_sinistro', 'fronte', 'colonna',
  'combat_box', 'chutai', 'siluranti_linea', 'picchiata_colonna', 'gregari_davanti'];
const RUOLI = ['caccia', 'bombardiere', 'silurante', 'picchiatore', 'ricognitore', 'trasporto'];
const ESPERIENZE = ['novellino', 'normale', 'veterano', 'asso'];
const FUMI = ['nero', 'grande', 'medio', 'piccolo', 'bianco'];
const PARTI = ['usa', 'giappone'];
const MUTE_DA_SISTEMARE = ['op10-g1', 'op6-s2', 'op7-g2', 'op9-g2'];   // batterie dichiarate e mai accese: quando un innesco le accende si toglie la missione da qui
/** le piste disegnate sulla mappa della missione: il motore le conosce per nome */
export const pisteVere = mappa => { const f = new URL(`godot/dati/mappe/${mappa}.json`, RADICE); return existsSync(f) ? JSON.parse(readFileSync(f, 'utf8')).piste ?? [] : []; };
export const pisteDi = mappa => pisteVere(mappa).map(p => p.nome);
const CLASSI = ['portaerei', 'corazzata', 'incrociatore', 'cacciatorpediniere', 'trasporto', 'petroliera', 'sommergibile', 'idrovolante'];
const EVENTI = [...readFileSync(new URL('godot/nucleo/evento.gd', RADICE), 'utf8').split('enum Tipo {')[1].split('}')[0].matchAll(/^\s*([A-Z_]+),/gm)].map(x => x[1]);

const ORDIGNI = new Map([...readFileSync(new URL('godot/nucleo/missione/ordigno.gd', RADICE), 'utf8').split('const CARICHI')[1].split('\n}')[0].matchAll(/&"([a-z0-9_]+)": \[([^\]]*)\]/g)].map(x => [x[1], [...x[2].matchAll(/&"([a-z0-9_]+)"/g)].map(y => y[1])]));
const CARICHI = [...ORDIGNI.keys()];
/** i carichi con la spoletta ritardata, che lasciati bassi rimbalzano sull'acqua */
export const RITARDATI = [...(readFileSync(new URL('godot/nucleo/missione/ordigno.gd', RADICE), 'utf8').split('const RITARDATI')[1] ?? '').split('\n')[0].matchAll(/&"([a-z0-9_]+)"/g)].map(x => x[1]);
/** i carichi di bombe col paracadutino: un tocco ne lascia una fila */
export const FRENATE = [...(readFileSync(new URL('godot/nucleo/missione/ordigno.gd', RADICE), 'utf8').split('const FRENATE')[1] ?? '').split('\n')[0].matchAll(/&"([a-z0-9_]+)"/g)].map(x => x[1]);
export const A_FILA = +(readFileSync(new URL('godot/nucleo/missione/ordigno.gd', RADICE), 'utf8').match(/const A_FILA: int = (\d+)/)?.[1] ?? 1);
/** le versioni d'arma di un aereo («doolittle» per il B-25) */
const versioni = tipo => { const f = new URL(`godot/dati/aerei/${tipo}.json`, RADICE); return existsSync(f) ? Object.keys(JSON.parse(readFileSync(f, 'utf8')).armamento?.versioni ?? {}) : []; };

// i modelli che si vedono davvero: hanno la scheda in godot/mezzi/
const CARTELLE = { aereo: new URL('godot/mezzi/aerei/', RADICE), nave: new URL('godot/mezzi/navi/', RADICE), ordigno: new URL('godot/mezzi/ordigni/', RADICE) };
export const siVede = (id, genere) => existsSync(new URL(`${id}/scheda.json`, CARTELLE[genere]));
export const mezziDi = m => new Map([...[m.giocatore, ...m.gruppi].map(g => [g.tipo, 'aereo']), ...(m.navi ?? []).map(n => [n.tipo, 'nave'])]);
/** i mezzi di una missione che non si vedrebbero: né il modello giusto né quello di riserva */
export const invisibili = m => [...mezziDi(m)].filter(([id, genere]) => !siVede(id, genere) && !(m.ripiego_modelli?.[id] && siVede(m.ripiego_modelli[id], genere))).map(([id]) => id);

/** La missione come la vede chi ragiona a distanze: chi parte dal ponte (`sul_ponte`) sta dov'è la nave, sulla sua rotta. `fermo`: va anche piano come lei */
export function alPosto(m, fermo = false) {
  const su = g => { const n = g.sul_ponte && (m.navi ?? []).find(x => x.id === g.sul_ponte.nave); return n ? { ...g, pos: [n.pos[0], 20, n.pos[2]], rotta: n.rotta, velocita: fermo ? n.nodi * 0.5144 : g.velocita ?? 70 } : g; };
  return { ...m, giocatore: su(m.giocatore), gruppi: m.gruppi.map(su) };
}
const [POSTI, VERSO_PRUA] = ['POSTI', 'AVANTI'].map(k => +(readFileSync(new URL('godot/nucleo/missione/portaerei.gd', RADICE), 'utf8').match(new RegExp(`const ${k}: int = (\\d+)`))?.[1] ?? 0));   // quanti aerei stanno in fila sul ponte per partire, e quanti ancora più avanti se restano fermi

const numero = v => typeof v === 'number' && Number.isFinite(v);
const piano = (a, b) => Math.hypot(a[0] - b[0], a.at(-1) - b.at(-1));
const terna = v => Array.isArray(v) && v.length === 3 && v.every(numero);
const lista = v => Array.isArray(v) ? v : [v];
export const testoIntero = (t, lingua) => t?.frasi ? t.frasi.map(f => f[lingua] ?? '').join(' ') : t?.[lingua];

/** Chi va fermato, letto dalle condizioni: come `_da_fermare` in interfaccia/hud/obiettivi.gd. */
export const daFermare = c => !c ? [] : [
  ...(['attivi', 'abbattuti'].includes(c.tipo) || (c.tipo === 'vivi' && c.al_massimo !== undefined) ? lista(c.gruppo) : []),
  ...(Array.isArray(c.di) ? c.di.flatMap(daFermare) : [])];

/** Da chi bisogna allontanarsi per riuscire. */
const allontanarsi = c => !c ? [] : [
  ...(c.tipo === 'distanza' && c.a === 'giocatore' && c.sopra_m !== undefined ? [c] : []),
  // «lontano da una nave» si scrive «non» di «sotto_m»: la nave affondata non ha più distanza
  ...(c.tipo === 'non' && c.di?.tipo === 'distanza' && c.di.a === 'giocatore' && c.di.sotto_m !== undefined ? [c.di] : []),
  ...(Array.isArray(c.di) ? c.di.flatMap(allontanarsi) : [])];

/** la condizione di sconfitta contiene «di quel gruppo non resta nessuno» */
const siPerdeCon = (c, gruppo) => c?.tipo === 'vivi' ? c.al_massimo === 0 && [c.gruppo].flat().includes(gruppo) : (c?.di instanceof Array ? c.di : []).some(d => siPerdeCon(d, gruppo));

/** Tutti gli errori di una missione: campi sconosciuti o mancanti, riferimenti a cose che non esistono, luoghi impossibili, testi. */
// 22/12, op6-g2: l'ultima ondata doveva arrivare vicino alla città, ma chi giocava bene l'aveva già abbattuta, e la missione non finiva più.
// Si segue la strada della vittoria all'indietro: una distanza da un nemico che può essere già morto vuole un'altra via. Sotto i 1200 m da chi
// gioca non serve: per abbatterlo bisogna esserci passati
function troppoPresto(m) {
  const nemici = new Set(m.gruppi.filter(g => g.parte && g.parte !== m.giocatore.parte).map(g => g.id)), strada = [];
  const ferma = c => {
    if (c?.tipo === 'tutte') return c.di.flatMap(ferma);
    if (c?.tipo === 'una') { const r = c.di.map(ferma); return r.some(x => !x.length) ? [] : r.flat(); }
    const poi = c?.tipo === 'dopo' ? m.inneschi.find(i => i.id === c.innesco) : c?.tipo === 'obiettivo' && c.stato === 'riuscito' ? m.obiettivi.find(o => o.id === c.id) : null;
    if (poi) {
      if (strada.includes(poi.id)) return [];
      strada.push(poi.id); const r = ferma(poi.se ?? poi.riesce); strada.pop(); return r;
    }
    if (c?.tipo !== 'distanza' || c.sotto_m === undefined || ([c.a, c.b].includes('giocatore') && c.sotto_m >= 1200)) return [];
    return [c.a, c.b].filter(x => nemici.has(x)).map(gruppo => ({ gruppo, strada: strada.join(' ← ') }));
  };
  return ferma(m.esito.vittoria.se);
}

export function controllaMissione(m, testi, scheda, operazione) {
  const guai = [];
  const no = (dove, testo) => guai.push(`${m.id}, ${dove}: ${testo}`);
  const navi = new Map((m.navi ?? []).map(n => [n.id, n]));
  const gruppi = new Map([['giocatore', m.giocatore], ...m.gruppi.map(g => [g.id, g])]);
  const ids = l => new Set((l ?? []).map(x => x.id));
  const [bersagli, inneschi, obiettivi, contraeree] = [m.bersagli, m.inneschi, m.obiettivi, m.contraerea].map(ids);
  const punti = new Set(Object.keys(m.punti ?? {}));
  const battute = new Set(), scritte = new Set(), fasi = new Set(), entrati = new Set();
  const esiste = (insieme, v) => typeof v === 'string' && insieme.has(v);

  const TIPI = {
    numero, testo: v => typeof v === 'string' && v !== '', si_no: v => typeof v === 'boolean', scarto: terna, rotta: v => Array.isArray(v) && v.length > 0 && v.every(terna),
    gruppo: v => esiste(gruppi, v) || esiste(navi, v), gruppi: v => lista(v).length > 0 && lista(v).every(x => esiste(gruppi, x) || esiste(navi, x)),
    bersagli: v => Array.isArray(v) && v.length > 0 && v.every(x => esiste(bersagli, x) || esiste(navi, x)), bersaglio: v => esiste(bersagli, v) || esiste(navi, v), contraeree: v => Array.isArray(v) && v.every(x => esiste(contraeree, x)),
    // il salto dentro una missione: dove si riapre, con che tempo, che cosa si legge sul nero (un testo senza voce)
    area: v => v && terna([...(v.centro ?? []), v.raggio_m]) && numero(v.tetto_m) && Object.keys(v).length === 3, scritta: v => /\.scritta\./.test(v) && esiste(new Set(Object.keys(testi.testi)), v) && !testi.testi[v].voce,
    tempo: v => v && Object.keys(v).length > 0 && Object.entries(v).every(([k, x]) => k === 'vento' ? terna(x) : k === 'rovesci' ? Number.isInteger(x) && x > 0 && x <= 6 : k === 'fumi' ? Array.isArray(x) && x.every(f => FUMI.includes(f.brucia) && f.pos?.length === 2 && f.pos.every(numero)) : ['ora', 'livello', 'foschia'].includes(k) && numero(x) && x >= 0),
    arrivo: v => m.formato >= 11 && v && (esiste(gruppi, v.a) || esiste(navi, v.a)) && numero(v.m) && v.m >= 1000 && Object.keys(v).every(k => ['a', 'm', 'gradi', 'su'].includes(k)),
    vicino_a: v => v && esiste(gruppi, v.a) && terna(v.scarto) && Object.keys(v).length === 2,
    aerei: v => esiste(gruppi, v), nave: v => esiste(navi, v), navi: v => Array.isArray(v) && v.length > 0 && v.every(x => esiste(navi, x)), carico: v => CARICHI.includes(v),
    innesco: v => esiste(inneschi, v), obiettivo: v => esiste(obiettivi, v), punto: v => esiste(punti, v), evento: v => EVENTI.includes(v),
    luogo: v => v === 'partenza' || [punti, gruppi, bersagli, navi].some(x => esiste(x, v)),   // «partenza»: dove il giocatore ha cominciato
    portaerei: v => navi.get(v)?.classe === 'portaerei',
    posto: v => Array.isArray(v) && v.length === 2 && v.every(numero),   // sulla pista: metri oltre il centro, metri a destra
    ponte_o_pista: v => TIPI.portaerei(v) || pisteDi(m.ambiente?.mappa).includes(v),   // sul sentiero di discesa sono la stessa cosa
    soggetto: v => [gruppi, bersagli, navi].some(x => esiste(x, v)),
    strumenti: v => Array.isArray(v) && v.length > 0 && v.every(x => FORMATO.strumenti.includes(x)), numeri: v => Array.isArray(v) && v.every(numero),
    battuta: v => lista(v).length > 0 && lista(v).every(x => esiste(new Set(Object.keys(testi.testi)), x)), soglia: v => v && Object.keys(v).length > 0 && Object.entries(v).every(([k, x]) => ['almeno', 'al_massimo'].includes(k) && numero(x)),
  };
  function voce(genere, v, dove, navale, chi) {
    const def = FORMATO[genere][v?.tipo];
    if (!def) return no(dove, `«${v?.tipo}» non è fra ${genere}`);
    if ((VERSIONE[def.dal] ?? 1) > m.formato) no(dove, `«${v.tipo}» c'è dal formato ${VERSIONE[def.dal]}, la missione dichiara il ${m.formato}`);
    const campi = new Map(Object.entries(def.campi).map(([k, t]) => [k.replace('?', ''), { t, facoltativo: k.endsWith('?') }]));
    for (const k of Object.keys(v)) if (k !== 'tipo' && !campi.has(k)) no(dove, `${v.tipo}: campo «${k}» sconosciuto`);
    for (const [k, { t, facoltativo }] of campi) {
      if (v[k] === undefined) { if (!facoltativo) no(dove, `${v.tipo}: manca «${k}»`); continue; }
      if (t === 'condizioni') { if (!v[k].length) no(dove, `${v.tipo}: elenco vuoto`); v[k].forEach(x => voce('condizioni', x, dove)); }
      else if (t === 'condizione') voce('condizioni', v[k], dove);
      else if (t === 'compito') voce('compiti', v[k], dove, esiste(navi, v.gruppo), v.gruppo);
      else if (Array.isArray(t) ? !t.includes(v[k]) : !TIPI[t](v[k])) no(dove, `${v.tipo}: «${k}» non valido (${JSON.stringify(v[k])})`);
    }
    for (const [a, b] of [['almeno', 'al_massimo'], ['sotto_m', 'sopra_m'], ['entro_gradi', 'oltre_gradi'], ['spegni', 'accendi']]) if (campi.has(a) && campi.has(b) && v[a] === undefined && v[b] === undefined) no(dove, `${v.tipo}: serve ${a} o ${b}`);
    if (v.tipo === 'salto') { scritte.add(v.scritta); if (!(v.rotta >= 0 && v.rotta < 360) || !(v.velocita > 30 && v.velocita < 200)) no(dove, 'salto: rotta o velocità impossibili'); else if (terna(v.pos)) dentro(v.pos, `${dove}, salto`, 0, [v.area ?? m.area]); }
    if (v.tipo === 'radio') lista(v.battuta).forEach(b => battute.add(b));
    if (v.tipo === 'cannoneggia' && v.stato === 'fuoco') { if (!v.contro || v.contro === v.nave) no(dove, 'cannoneggia: manca la nave su cui sparare'); if (!(v.ogni_s >= 4 && v.ogni_s <= 90) || !(v.errore_m >= 20 && v.errore_m <= 1500)) no(dove, 'cannoneggia: «ogni_s» da 6 a 90, «errore_m» da 20 a 1500'); }
    if (v.tipo === 'nodi' && !(v.nodi >= 0 && v.nodi <= 40)) no(dove, `nodi: ${v.nodi} non è una velocità da nave`);
    if (v.tipo === 'sbanda' && ((v.gradi === undefined && v.prua_gradi === undefined) || !(Math.abs(v.gradi ?? 0) <= 35) || !((v.prua_gradi ?? 0) >= 0 && (v.prua_gradi ?? 0) <= 6))) no(dove, 'sbanda: servono «gradi» (da -35 a 35) o «prua_gradi» (da 0 a 6)');
    if (v.tipo === 'entra') entrati.add(v.gruppo);
    if (v.tipo === 'entra' && v.accanto) {
      if (m.formato < ACCANTO) no(dove, `entrare accanto a qualcuno si può dal formato ${ACCANTO}, la missione dichiara il ${m.formato}`);
      if (v.accanto.a === v.gruppo) no(dove, `${v.gruppo} entra accanto a se stesso`);
      if (v.accanto.a === 'giocatore' && terna(v.accanto.scarto) && v.accanto.scarto[0] > -400 && v.accanto.scarto[0] < 3500) no(dove, `${v.gruppo} compare davanti agli occhi del giocatore: almeno 400 metri dietro o 3.500 davanti`);
    }
    if (v.tipo === 'pianta' && !DUE_MOTORI.includes(m.gruppi.find(g => g.id === v.gruppo)?.tipo)) no(dove, `pianta: «${v.gruppo}» non è un gruppo di bimotori`);
    if (v.tipo === 'perde' && (v.gruppo === 'giocatore' || !(v.al_secondo > 0 && v.al_secondo * m.durata_prevista_s[1] < 2))) no(dove, 'perde: non sul giocatore, e il pieno deve bastare almeno per metà missione');
    if (genere === 'compiti' && (v.tipo === 'naviga') !== navale) no(dove, `il compito «${v.tipo}» non è per ${navale ? 'una nave' : 'un aereo'}`);
    if (v.tipo === 'fase' && genere === 'azioni') fasi.add(v.id);
    if (v.tipo === 'mitraglia') { if (v.rotta < 0 || v.rotta >= 360 || !(v.quota_m >= 10) || !(v.ogni_s >= 10)) no(dove, 'mitraglia: rotta, quota o giro impossibili'); for (const b of v.bersagli) if (!navi.has(b) && !(m.bersagli.find(x => x.id === b)?.raffiche_per_cadere >= 1)) no(dove, `«${b}» non dice quante raffiche regge`); }
    if (v.tipo === 'bombarda' && v.quota_m !== undefined) { if (m.formato < VERSIONE['op1-g2']) no(dove, `la quota della corsa c'è dal formato ${VERSIONE['op1-g2']}`); if (!(v.quota_m >= (FRENATE.includes(gruppi.get(chi)?.carico) ? 20 : 200) && v.quota_m <= m.area.tetto_m)) no(dove, `bombarda: quota ${v.quota_m} impossibile`); }
    if (v.tipo === 'bombarda' && v.corte_m !== undefined) { if (m.formato < VERSIONE['op4-g1']) no(dove, `le bombe corte ci sono dal formato ${VERSIONE['op4-g1']}`); if (!(v.corte_m >= 200 && v.corte_m <= 2000)) no(dove, 'corte_m va da 200 a 2000 metri: meno, e la rosa prende lo stesso la nave'); }
    if (v.tipo === 'rotta' && v.discesa !== undefined) { if (m.formato < VERSIONE['op1-g2']) no(dove, `la discesa ripida c'è dal formato ${VERSIONE['op1-g2']}`); if (!(v.discesa >= 0.05 && v.discesa <= 0.5)) no(dove, `rotta: discesa ${v.discesa} impossibile`); }
    if (v.tipo === 'atterra') {
      const g = m.gruppi.find(x => x.compito === v || m.inneschi.some(i => i.allora.some(z => z.compito === v && z.gruppo === x.id))), p = pisteVere(m.ambiente?.mappa).find(x => x.nome === v.pista);
      if (g && g.quanti !== 1) no(dove, `atterra: si scende uno per volta, «${g.id}» sono ${g.quanti}`);
      if (p && v.punti.every?.(terna) && TIPI.posto(v.posto)) {
        const u = v.punti.at(-1), l = Math.hypot(...p.direzione), asse = [(u[0] - p.centro[0]), (u[2] - p.centro[1])], lungo = (asse[0] * p.direzione[0] + asse[1] * p.direzione[1]) / l, largo = (asse[0] * p.direzione[1] - asse[1] * p.direzione[0]) / l;
        if (Math.abs(lungo) < p.lunghezza / 2 + 1200) no(dove, 'atterra: l\'ultimo punto è troppo vicino alla pista, non fa in tempo a scendere');
        if (Math.abs(largo) > Math.abs(lungo) * 0.35) no(dove, 'atterra: l\'ultimo punto non è sul prolungamento della pista');
        if (Math.abs(v.posto[0]) > p.lunghezza / 2 - 20 || Math.abs(v.posto[1]) > p.larghezza / 2) no(dove, 'atterra: il posto è fuori dalla pista');
      }
    }
    if (v.tipo === 'naviga' && v.rotta !== undefined) { if (m.formato < 6) no(dove, 'una rotta nuova per una nave c\'è dal formato 6'); if (!(v.rotta >= 0 && v.rotta < 360)) no(dove, 'rotta impossibile'); }
    if (Array.isArray(v.bersagli) && v.aerei_per_bersaglio) {
      const g = [...gruppi.values()].find(x => x.compito === v);
      if (g && v.bersagli.length * v.aerei_per_bersaglio !== g.quanti) no(dove, `${g.quanti} aerei non si dividono su ${v.bersagli.length} bersagli`);
    }
  }

  // gruppi: chi sono, da dove partono, che cosa fanno
  // chi salta altrove ha un'area di qua e una di là: ognuno sta in una delle due, e in mare aperto si può andare fino al doppio
  const aree = [m.area, ...m.inneschi.flatMap(i => i.allora).filter(a => a.tipo === 'salto' && TIPI.area(a.area)).map(a => a.area)];
  function dentro(p, dove, margine = 0, quali = aree) {
    const sue = quali.filter(a => Math.hypot(p[0] - a.centro[0], p.at(-1) - a.centro[1]) <= a.raggio_m + margine);
    if (!sue.length) no(dove, 'fuori dall\'area di volo');
    if (Math.max(Math.abs(p[0]), Math.abs(p.at(-1))) > (aree.length > 1 ? 60000 : 30000)) no(dove, 'fuori dal quadrato di 60 km');
    if (p.length === 3 && (p[1] < 0 || p[1] > Math.max(...(sue.length ? sue : quali).map(a => a.tetto_m)))) no(dove, `quota ${p[1]} impossibile`);
  }
  const io = alPosto(m).giocatore, occupati = new Set();
  for (const [id, g] of gruppi) {
    const dove = `gruppo ${id}`;
    if (!/^[a-z0-9]{2,8}$/.test(g.tipo)) no(dove, `tipo «${g.tipo}»`);
    if (g.versione !== undefined && !versioni(g.tipo).includes(g.versione)) no(dove, `versione «${g.versione}» che ${g.tipo} non ha (dati/aerei/${g.tipo}.json, armamento.versioni)`);
    if (g.carico && !CARICHI.includes(g.carico)) no(dove, `carico «${g.carico}» che il motore non conosce`);
    if (!PARTI.includes(g.parte) || !RUOLI.includes(g.ruolo)) no(dove, 'parte o ruolo sconosciuti');
    if (g.pos) { if (!terna(g.pos)) no(dove, 'posizione'); else dentro(g.pos, dove); if (!numero(g.rotta) || g.rotta < 0 || g.rotta >= 360 || !(g.velocita > 30 && g.velocita < 200)) no(dove, 'rotta o velocità'); }
    else if (g.sul_ponte) {
      const { nave, posto, lato = 0, fermi, catapulta } = g.sul_ponte, quanti = g.quanti ?? 1;
      if (lato && m.formato < 8) no(dove, '«lato» c\'è dal formato 8');
      if (!(Math.abs(lato) <= 6)) no(dove, 'sul ponte ci si sposta di lato al massimo di 6 metri');
      if (m.formato < 6) no(dove, '«sul_ponte» c\'è dal formato 6');
      if (!TIPI.portaerei(nave)) no(dove, `«${nave}» non è una portaerei di questa missione`);
      else if (navi.get(nave).parte !== g.parte) no(dove, 'parte da una portaerei dell\'altra parte');
      if (g.accanto || g.rotta !== undefined) no(dove, 'chi parte dal ponte non ha «accanto» né «rotta»: è in fila sulla nave');
      if (fermi !== undefined && (fermi !== true || id === 'giocatore')) no(dove, '«fermi» è vero oppure non c\'è, e non vale per il giocatore');
      if (fermi && m.formato < FERMI) no(dove, `«fermi» c'è dal formato ${FERMI}`);
      if (catapulta !== undefined) {
        if (m.formato < CATAPULTA) no(dove, `«catapulta» c'è dal formato ${CATAPULTA}, la missione dichiara il ${m.formato}`);
        if (catapulta !== true || quanti > 1 || posto !== undefined || g.sul_ponte.lato !== undefined || fermi) no(dove, 'sulla catapulta sta un aereo solo, senza «posto», «lato» né «fermi»');
        if (!g.in_attesa) { const k = `${nave} catapulta`; if (occupati.has(k)) no(dove, 'la catapulta è già presa'); occupati.add(k); }
        if ([...gruppi.values()].some(x => x.sul_ponte?.fermi && x.sul_ponte.nave === nave && x.sul_ponte.posto < 0)) no(dove, 'davanti alla catapulta è parcheggiato qualcuno');
      }
      const primo = fermi ? -VERSO_PRUA : 0;
      if (!catapulta) if (!Number.isInteger(posto) || posto < primo || posto + quanti > POSTI) no(dove, `sul ponte ci sono i posti da ${primo} a ${POSTI - 1}`);
      if (!catapulta) for (let i = 0; i < quanti; i++) { const k = `${nave} ${posto + i}`; if (occupati.has(k)) no(dove, `il posto ${posto + i} è già preso`); occupati.add(k); }
    }
    else if (!g.accanto || !gruppi.get(g.accanto.a)?.pos || !terna(g.accanto.scarto)) no(dove, 'manca il punto di partenza');
    if (g.pos && io.pos && piano(g.pos, io.pos) < 3000 && g.pos[1] < (m.ambiente.suolo_m ?? 0) + 3) no(dove, 'parte sotto terra');
    if (id === 'giocatore') {
      if (g.armi_cariche !== undefined && !['tutte', 'ali', 'muso'].includes(g.armi_cariche)) no(dove, 'armi_cariche: tutte, ali o muso');
      else if ((g.armi_cariche ?? 'tutte') !== 'tutte' && !versioni(g.tipo).includes(g.armi_cariche)) no(dove, `armi_cariche «${g.armi_cariche}»: a ${g.tipo} manca la versione con quelle armi (dati/aerei/${g.tipo}.json, armamento.versioni)`);
      continue;
    }
    if (!FORMAZIONI.includes(g.formazione) || !ESPERIENZE.includes(g.esperienza) || !(g.quanti >= 1)) no(dove, 'formazione, esperienza o numero');
    voce('compiti', g.compito, dove, false, id);
    // gli ordini del giocatore: li ascoltano i caccia dalla sua parte. Chi fa strada o recita una scena non può lasciarla
    const ascolta = g.ruolo === 'caccia' && g.parte === m.giocatore.parte, azioni = m.inneschi.flatMap(i => i.allora).filter(a => a.gruppo === id);
    if (g.obbedisce !== undefined && (g.obbedisce !== false || !ascolta)) no(dove, '«obbedisce» è falso oppure non c\'è, e si scrive solo sui caccia amici');
    // qualcuno che nessuno ha ancora riconosciuto: prima o poi qualcuno lo deve fare
    if (g.visto_come !== undefined && !(g.visto_come === 'ignoto' || (['amico', 'niente'].includes(g.visto_come) && g.parte !== m.giocatore.parte))) no(dove, '«visto_come» è ignoto, oppure, solo per un nemico, amico o niente');
    if (g.visto_come && m.formato < VERSIONE['op7-m3']) no(dove, `«visto_come» c'è dal formato ${VERSIONE['op7-m3']}, la missione dichiara il ${m.formato}`);
    if (!!g.visto_come !== azioni.some(a => a.tipo === 'riconosci')) no(dove, '«visto_come» e l\'azione «riconosci» vanno insieme');
    if (ascolta && g.obbedisce !== false && (['rotta', 'guida', 'pattuglia'].includes(g.compito?.tipo) || azioni.some(a => a.tipo === 'abbatti' || ['fuggi', 'rientra', 'guida'].includes(a.compito?.tipo)))) no(dove, 'fa strada o recita una scena: serve «obbedisce»: falso');
  }
  for (const n of navi.values()) {
    const dove = `nave ${n.id}`;
    if (!/^[a-z0-9]{2,12}$/.test(n.tipo) || !CLASSI.includes(n.classe) || !PARTI.includes(n.parte)) no(dove, 'tipo, classe o parte sconosciuti');
    if (!terna(n.pos) || n.pos[1] !== 0) no(dove, 'posizione: serve [x, 0, z]'); else dentro(n.pos, dove);
    if (!numero(n.rotta) || n.rotta < 0 || n.rotta >= 360 || !(n.nodi >= 0 && n.nodi <= 36)) no(dove, 'rotta o nodi');
    if (n.resiste !== undefined && !(n.resiste >= 1)) no(dove, '«resiste» è il numero di colpi che regge');
    const trovata = m.inneschi.some(i => i.allora.some(a => a.tipo === 'riconosci' && a.gruppo === n.id));
    if (n.visto_come !== undefined && !(n.visto_come === 'niente' && n.parte !== m.giocatore.parte)) no(dove, '«visto_come» di una nave può essere solo niente, e solo per una nemica');
    if (n.visto_come && m.formato < NAVE_NASCOSTA) no(dove, `una nave con «visto_come» si può dal formato ${NAVE_NASCOSTA}, la missione dichiara il ${m.formato}`);
    if (!!n.visto_come !== trovata) no(dove, '«visto_come» e l\'azione «riconosci» vanno insieme');
    if (n.insegna !== undefined && !(/^[A-Z][A-Z .]{1,13}$/.test(n.insegna) && m.formato >= VERSIONE['op8-m4'])) no(dove, `«insegna» è il nome vero della nave, in maiuscolo e fino a 14 lettere, dal formato ${VERSIONE['op8-m4']}`);
    if (n.esplode !== undefined && (n.esplode !== true || !n.resiste)) no(dove, '«esplode» è vero oppure non c\'è, e vuole «resiste»');
    if (n.esplode && m.formato < RIMBALZO) no(dove, `«esplode» c'è dal formato ${RIMBALZO}, la missione dichiara il ${m.formato}`);
    voce('compiti', n.compito, dove, true);
  }
  const mezzi = new Map([...mezziDi(m), ...[m.giocatore, ...m.gruppi].flatMap(g => ORDIGNI.get(g.carico) ?? []).map(o => [o, 'ordigno'])]);
  for (const [giusto, riserva] of Object.entries(m.ripiego_modelli ?? {})) {
    if (!mezzi.has(giusto)) no('ripiego_modelli', `«${giusto}» non c'è nella missione`);
    else if (!siVede(riserva, mezzi.get(giusto))) no('ripiego_modelli', `«${giusto}» usa «${riserva}», che non è un modello di ${mezzi.get(giusto)} esistente`);
  }
  for (const [n, p] of Object.entries(m.punti)) dentro(p, `punto ${n}`, 6000);
  for (const b of m.bersagli) { dentro(b.pos, b.id); if (!FUMI.includes(b.brucia)) no(b.id, `brucia «${b.brucia}»: può essere nero, grande, medio, piccolo o bianco`); }
  for (const c of m.contraerea) if (c.nave ? !navi.has(c.nave) || c.pos : !c.pos) no(c.id, 'una batteria sta su una nave che esiste o in un posto a terra'); else if (c.pos) dentro(c.pos, c.id);
  for (const c of m.contraerea) if (c.spara_a_tutti !== undefined && c.spara_a_tutti !== true) no(c.id, '«spara_a_tutti» è vero oppure non c\'è');
  // una batteria nasce spenta: se nessun innesco le dice di fare fuoco resta muta per tutta la missione (op9-m2, 22/12)
  if (!MUTE_DA_SISTEMARE.includes(m.id)) {
    const fuoco = m.inneschi.flatMap(i => i.allora ?? []).filter(a => a.tipo === 'contraerea' && a.stato === 'fuoco');
    for (const c of m.contraerea) if (!fuoco.some(a => !a.elenco || a.elenco.includes(c.id))) no(c.id, 'nessun innesco accende questa batteria: ci vuole un\'azione «contraerea» con stato «fuoco»');
  }
  const q = m.ambiente, scarto_h = ((q.fuso - q.lon / 15 + 36) % 24) - 12;      // da qui il cielo calcola il sole vero di quel giorno
  if (q.data !== scheda.data) no('ambiente', `data «${q.data}», la scheda dice ${scheda.data}`);
  if (!(Math.abs(q.lat) <= 60 && Math.abs(q.lon) <= 180 && Math.abs(q.fuso) <= 14 && Math.abs(scarto_h) <= 2.5)) no('ambiente', 'luogo e fuso non vanno insieme');
  if (m.formato < RIMBALZO && [m.giocatore, ...m.gruppi].some(g => RITARDATI.includes(g.carico))) no('formato', `le bombe che rimbalzano ci sono dal formato ${RIMBALZO}`);
  if (m.formato < FILA && [m.giocatore, ...m.gruppi].some(g => FRENATE.includes(g.carico))) no('formato', `le bombe col paracadutino ci sono dal formato ${FILA}`);
  for (const x of q.fumi ?? []) {
    if (!FUMI.includes(x.brucia)) no('ambiente.fumi', `brucia «${x.brucia}»: può essere nero, grande, medio, piccolo o bianco`);
    if (!(Array.isArray(x.pos) && x.pos.length === 2 && x.pos.every(n => Math.abs(n) <= 30000))) no('ambiente.fumi', 'il posto è [x, z], dentro la mappa');
    else if (m.bersagli.some(b => piano(b.pos.length === 2 ? [b.pos[0], 0, b.pos[1]] : b.pos, [x.pos[0], 0, x.pos[1]]) < 60)) no('ambiente.fumi', 'lì c\'è già un bersaglio: brucia lui');
  }
  if (q.rovesci !== undefined && !(Number.isInteger(q.rovesci) && q.rovesci > 0 && q.rovesci <= 6) && !(Array.isArray(q.rovesci) && q.rovesci.length && q.rovesci.every(r => r.length === 2 && r.every(n => Math.abs(n) <= 30000)))) no('ambiente.rovesci', 'un numero da 1 a 6, oppure un elenco di [x, z]');
  const nuovi = [m.giocatore.armi_cariche, m.ambiente.suolo_m, ...m.bersagli.map(b => b.raffiche_per_cadere), ...m.contraerea.map(c => c.spara_a_tutti)];
  if (m.formato < 3 && nuovi.some(x => x !== undefined)) no('formato', 'usa campi nati con il formato 3');
  if (!(Number.isInteger(m.formato) && m.formato >= 1 && m.formato <= FORMATO.versione)) no('formato', `versione ${m.formato} sconosciuta`);
  for (const x of [gruppi, navi, bersagli, punti]) if (x.has('partenza')) no('nomi', '«partenza» è il posto dove comincia il giocatore: non si può dare ad altri');
  for (const id of navi.keys()) if (gruppi.has(id) || bersagli.has(id)) no('nomi', `«${id}» è usato due volte`);
  if (gruppi.size !== m.gruppi.length + 1 || inneschi.size !== m.inneschi.length || obiettivi.size !== m.obiettivi.length || bersagli.size !== m.bersagli.length) no('nomi', 'un id è ripetuto');

  for (const i of m.inneschi) {
    for (const k of Object.keys(i)) if (!['id', 'se', 'allora', 'ripete_ogni_s', 'volte'].includes(k)) no(`innesco ${i.id}`, `campo «${k}» sconosciuto`);
    if (i.ripete_ogni_s !== undefined && !(i.ripete_ogni_s >= 5)) no(`innesco ${i.id}`, 'si ripete troppo in fretta');
    voce('condizioni', i.se, `innesco ${i.id}`); if (!i.allora.length) no(`innesco ${i.id}`, 'non fa niente'); i.allora.forEach(a => voce('azioni', a, `innesco ${i.id}`));
  }
  for (const g of m.gruppi) if (Boolean(g.in_attesa) !== entrati.has(g.id)) no(`gruppo ${g.id}`, '«in_attesa» e l\'azione «entra» vanno insieme');
  for (const o of m.obiettivi) for (const k of ['quando', 'riesce', 'fallisce']) if (o[k]) voce('condizioni', o[k], `obiettivo ${o.id}`); else if (k !== 'quando') no(`obiettivo ${o.id}`, `manca «${k}»`);
  // in volo gli ordini arrivano solo dalla radio: ogni obiettivo dice che cosa segnare, o perché non c'è niente da segnare
  const scende = (JSON.stringify(m).match(/"tipo":"a_terra","chi":"giocatore","dove":"[^"]*"/g) ?? []).join();   // le piste su cui il giocatore deve scendere
  const segni = (elenco, dove) => {
    for (const x of elenco ?? []) {
      const v = typeof x === 'string' ? { cosa: x } : x;
      for (const k of Object.keys(v)) if (!['cosa', 'dopo', 'attesa_s', 'fino', 'col_carico', 'nascosto', 'casa'].includes(k)) no(dove, `campo «${k}» sconosciuto`);
      if (!['*nave', '*terra'].includes(v.cosa) && (v.cosa === 'giocatore' || !TIPI.luogo(v.cosa))) no(dove, `«${v.cosa}» non c'è nella missione`);
      for (const k of ['dopo', 'fino']) if (v[k] !== undefined && !TIPI.innesco(v[k])) no(dove, `l'innesco «${v[k]}» non esiste`);
      if (v.attesa_s !== undefined && !(v.attesa_s > 0 && v.dopo)) no(dove, 'attesa_s vuole un numero e «dopo»');
      // chi segue BASE a dito tiene il BOOST fin quasi sul segno, e col BOOST l'aereo non scende da solo: a metà pista lo lascia tardi (22/12, op4-m4)
      const p = v.casa && m.punti?.[v.cosa];
      if (p) for (const q of pisteVere(m.ambiente?.mappa)) if (scende.includes(`"${q.nome}"`) && Math.hypot(p[0] - q.centro[0], p[2] - q.centro[1]) < q.lunghezza / 2 + 100) no(dove, `il segno di casa «${v.cosa}» sta sulla pista: va sul sentiero di discesa, qualche centinaio di metri prima`);
      if (v.nascosto && !m.gruppi.some(g => g.id === v.cosa && g.visto_come)) no(dove, `«${v.cosa}» non è nascosto: basta il nome`);
      // 22/12, op2-s2: chi non si sa ancora chi è non ha il segno del suo gruppo, e per due minuti a schermo non c'era niente
      if (!v.nascosto && m.gruppi.some(g => g.id === v.cosa && g.visto_come === 'ignoto')) no(dove, `«${v.cosa}» non si sa ancora chi è: senza «nascosto» a schermo non c'è niente finché non gli si arriva a 3 km`);
    }
  };
  segni(m.segna, 'segna');
  for (const o of m.obiettivi) {
    if (o.conta !== undefined && !(Array.isArray(o.conta) && o.conta.length && o.conta.every(g => m.gruppi.some(x => x.id === g)))) no(`obiettivo ${o.id}, conta`, 'vuole i nomi di uno o più gruppi della missione');
    if (o.conta && m.formato < 22) no('formato', '«conta» è nato con il formato 22');
    segni(o.segna, `obiettivo ${o.id}, segna`); segni(o.poi, `obiettivo ${o.id}, poi`);
    const mostra = (o.segna ?? daFermare(o.riesce)).length > 0;
    if (!mostra && !o.senza_segno) no(`obiettivo ${o.id}`, 'niente da segnare a schermo: chi gioca non sa dove andare. Serve «segna», oppure «senza_segno» con il motivo');
    if (mostra && o.senza_segno) no(`obiettivo ${o.id}`, '«senza_segno» e «segna» insieme');
    if (o.senza_segno && o.genere === 'principale') no(`obiettivo ${o.id}`, 'il principale deve avere sempre qualcosa da segnare');
    // si vince allontanandosi (22/12, op1-m3 e op3-m3): se resta segnato il bersaglio, chi gioca gli gira intorno finché lo abbattono
    for (const c of allontanarsi(o.riesce)) {
      if (!o.poi) no(`obiettivo ${o.id}`, `si riesce lontano da «${c.b}»: serve «poi» con la strada per andarsene`);
      if ((o.segna ?? []).some(x => (x.cosa ?? x) === c.b && !x.fino && !x.col_carico)) no(`obiettivo ${o.id}`, `«${c.b}» resta segnato anche quando bisogna allontanarsene`);
    }
    // il segno di casa non deve portare via chi gioca da chi deve coprire (22/12, op8-m3: finita la conta delle navi portava a 14 km dall'Avenger)
    const segnate = new Set(m.obiettivi.flatMap(q => q.segna ?? []).map(x => x.cosa ?? x));
    if (o.genere === 'principale') for (const x of o.poi ?? []) if (x.casa && !segnate.has(x.cosa)) for (const g of m.gruppi)
      if (g.parte === m.giocatore.parte && siPerdeCon(o.fallisce, g.id) && !segnate.has(g.id)) no(`obiettivo ${o.id}`, `si perde se cade «${g.id}», ma il segno porta a «${x.cosa}» e su «${g.id}» non va mai: serve in «segna»`);
  }
  for (const x of troppoPresto(m)) no('esito', `chi abbatte «${x.gruppo}» prima che si avvicini non finisce mai la missione (${x.strada}): serve anche il caso «vivi al_massimo 0»`);
  for (const k of ['vittoria', 'sconfitta']) { voce('condizioni', m.esito[k].se, k); if (!(m.esito[k].attesa_s >= 0)) no(k, 'manca l\'attesa'); }
  m.stelle.forEach((s, i) => voce('condizioni', s.se, `stella ${i + 1}`));
  if (m.stelle.length !== 3) no('stelle', 'devono essere tre');
  if (m.obiettivi.filter(o => o.genere === 'principale').length !== 1) no('obiettivi', 'ce ne vuole uno principale, uno solo');
  if (!m.inneschi.some(i => i.allora.some(a => a.tipo === 'ripresa'))) no('inneschi', 'manca il punto di ripresa');

  // testi: ogni chiave usata esiste in due lingue, nessuna resta orfana, la radio è corta, niente trattini lunghi
  battute.add(m.area.richiamo);
  const usate = new Set([...battute, ...scritte, ...m.obiettivi.map(o => o.testo), ...m.stelle.map(s => s.testo),
    ...['titolo', 'luogo', 'briefing', 'debriefing.vittoria', 'debriefing.sconfitta', 'fine.vittoria', 'fine.sconfitta', 'fine.abbattuto', 'storia'].map(k => `${m.id}.${k}`)]);
  for (const k of usate) if (!testi.testi[k]) no('testi', `manca «${k}»`);
  for (const [k, t] of Object.entries(testi.testi)) {
    if (!usate.has(k)) no('testi', `«${k}» non la usa nessuno`);
    for (const l of ['en', 'it']) {
      const testo = testoIntero(t, l);
      if (!testo?.trim() || t.frasi?.some(f => !f[l]?.trim())) no('testi', `«${k}» senza ${l}`);
      else if (/[—–\[\]]|\bTODO\b/.test(testo)) no('testi', `«${k}» (${l}): trattino lungo o appunto di lavoro`);
      else if (/\.radio\./.test(k) && testo.split(/\s+/).length > 16) no('testi', `«${k}» (${l}): battuta troppo lunga`);
    }
    if (/\.radio\.|\.briefing$|\.debriefing\./.test(k) && !testi.voci[t.voce]) no('testi', `«${k}» senza voce`);
  }
  // chi parla ha un nome per i sottotitoli: quello di sempre (audio/suoni.json) o il suo, nelle sette lingue
  for (const [chi, v] of Object.entries(testi.voci)) {
    if (!v.nome && !NOMI_SOLITI.has(chi)) no('voci', `«${chi}» senza «nome»: { en, it, es, fr, de, ja, pt }`);
    for (const l of v.nome ? LINGUE : []) if (!v.nome[l]?.trim()) no('voci', `il nome di «${chi}» manca in ${l}`);
  }

  // la scheda storica e la missione giocabile raccontano la stessa cosa
  const uguale = (k, atteso) => { if (testoIntero(testi.testi[`${m.id}.${k}`], 'it') !== atteso) no('testi', `«${k}» diverso da campagna.json`); };
  uguale('titolo', scheda.titolo_it); uguale('briefing', scheda.briefing_it); uguale('storia', scheda.debriefing_it); uguale(m.obiettivi.find(o => o.genere === 'principale')?.testo.slice(m.id.length + 1), scheda.obiettivo);
  uguale('stella.2', scheda.stelle[0]); uguale('stella.3', scheda.stelle[1]);
  if (testi.testi[`${m.id}.titolo`]?.en !== scheda.titolo_en) no('testi', 'titolo inglese diverso da campagna.json');
  if (m.giocatore.tipo !== scheda.aereo) no('giocatore', `vola ${m.giocatore.tipo}, la scheda dice ${scheda.aereo}`);
  if (/^nessuno/.test(scheda.carico) && (m.giocatore.carico || (scheda.tipo !== 'portaerei' && JSON.stringify(m).includes('"a_terra"')))) no('giocatore', 'missione d\'aria: niente carichi e niente atterraggio');
  if (!/^nessuno/.test(scheda.carico) && !m.giocatore.carico) no('giocatore', 'missione d\'attacco senza carico');
  const fonti = new Set(operazione.fonti.filter(f => f.aperta).map(f => f.id));
  for (const s of m.storici) {
    if (!s.fonti.length || !s.fonti.every(f => fonti.has(f))) no(`storico ${s.campo}`, 'fonte mancante');
    let v = m;
    for (const passo of s.campo.replace(/\[(\d+)\]/g, '.$1').split('.')) v = Array.isArray(v) && !/^\d+$/.test(passo) ? v.find(x => x.id === passo) : v?.[passo];
    if (v === undefined) no(`storico ${s.campo}`, 'il campo non esiste');
  }
  return guai;
}

const LINGUE = ['en', 'it', 'es', 'fr', 'de', 'ja', 'pt'];
const NOMI_SOLITI = new Set([...Object.keys(JSON.parse(readFileSync(new URL('godot/audio/suoni.json', RADICE), 'utf8')).radio.nomi), 'io']);   // «io» = i pensieri di chi vola
const ORDINI = readFileSync(new URL('godot/comandi/comandi_giocatore.gd', RADICE), 'utf8').match(/const ORDINI[^=]*= \[([^\]]*)\]/)[1].split(',').length;

/** I testi che valgono in ogni missione: a ogni ordine del tasto rispondono due battute corte, nelle sette lingue. */
export function controllaComuni(comuni) {
  const guai = [], no = (k, testo) => guai.push(`testi comuni, ${k}: ${testo}`);
  const servono = [...Array.from({ length: ORDINI }, (_, i) => `ordine_${i + 1}`), 'nessuno_risponde', 'niente_bersaglio'].flatMap(k => [`comune.radio.${k}`, `comune.radio.${k}_b`]);
  servono.push(...['riserva', 'secco', 'rifornimento', 'rifornito'].map(k => `comune.radio.${k}`));   // le dice il serbatoio (nucleo/missione/benzina.gd)
  for (const k of servono) if (!comuni.testi[k]) no(k, 'manca');
  for (const [k, t] of Object.entries(comuni.testi)) {
    if (!servono.includes(k)) no(k, 'non la usa nessuno');
    if (!comuni.voci[t.voce]) no(k, 'senza voce');
    for (const l of LINGUE) if (!t[l]?.trim() || /[—–\[\]]|\bTODO\b/.test(t[l]) || (l === 'ja' ? t[l].length > 20 : t[l].split(/\s+/).length > 9)) no(k, `${l}: manca, è lunga o ha un segno da togliere`);
  }
  return guai;
}

/** Quanti gradi (orizzontale, verticale) un punto sta fuori dal centro dell'inquadratura, in metà campi: 1 = sul bordo. */
export function nelQuadro(camera, mira, punto, fov, aspetto) {
  const meno = (a, b) => a.map((v, i) => v - b[i]), scala = (a, b) => a.reduce((n, v, i) => n + v * b[i], 0);
  const croce = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], unita = a => a.map(v => v / Math.hypot(...a));
  const f = unita(meno(mira, camera)), d = unita(croce(f, [0, 1, 0])), s = croce(d, f), p = meno(punto, camera), avanti = scala(p, f), campo = Math.tan(fov * Math.PI / 360);
  return avanti <= 0 ? [Infinity, Infinity] : [Math.abs(scala(p, d)) / avanti / campo / aspetto, Math.abs(scala(p, s)) / avanti / campo];
}

/** La sequenza d'apertura (formato di regia/filmato.gd): al massimo 15 secondi, i primi della missione; ogni soggetto esiste e sta nel quadro. */
export function controllaApertura(missione, f) {
  const m = alPosto(missione, true);
  const guai = [], no = t => guai.push(`${m.id}, apertura: ${t}`), q = f.inquadrature, durata = q.reduce((n, x) => n + x.dura, 0);
  const campi = [...readFileSync(new URL('godot/regia/filmato.gd', RADICE), 'utf8').split('const CAMPI')[1].split('= [')[1].split(']')[0].matchAll(/"([^"]+)"/g)].map(x => x[1]);
  if (f.id !== m.id) no('id diverso dalla missione');
  if (durata > 15.001 || Math.abs(durata - m.apertura_s) > 0.001) no(`dura ${durata} secondi, la missione ne prevede ${m.apertura_s} (al massimo 15)`);
  if (f.inquadrature.at(-1).arrivo !== 'gioco') no('l\'ultima inquadratura deve finire nella camera di gioco');
  if (f.battute?.length) no('la radio la dicono gli inneschi, non il filmato');
  // chi c'è in volo, nell'ordine in cui nasce: è quello che usa Partita.cerca
  const def = id => id === 'giocatore' ? m.giocatore : m.gruppi.find(g => g.id === id), schiera = p => m.gruppi.filter(g => !g.in_attesa && (g.parte === m.giocatore.parte) === p).flatMap(g => Array(g.quanti).fill(g));
  const [amici, nemici] = [schiera(true), schiera(false)];
  const trova = chi => chi === 'giocatore' ? m.giocatore : (chi.startsWith('nave_') ? m.navi ?? [] : chi.startsWith('gregario_') ? amici : nemici)[+chi.split('_')[1] - 1];
  // dov'è un mezzo dopo t secondi se va dritto: basta per sapere che cosa si vede
  const verso = g => { const r = (g.rotta ?? def(g.accanto.a).rotta) * Math.PI / 180; return [Math.sin(r), -Math.cos(r)]; };
  const dove = (g, t) => { const capo = g.pos ? g : def(g.accanto.a), [x, z] = verso(capo), [avanti, destra, su] = g.pos ? [0, 0, 0] : g.accanto.scarto, [vx, vz] = verso(g), v = (g.nodi !== undefined ? g.nodi * 0.5144 : g.velocita ?? capo.velocita ?? m.giocatore.velocita) * t;
    return [capo.pos[0] + x * avanti - z * destra + vx * v, capo.pos[1] + su, capo.pos[2] + z * avanti + x * destra + vz * v]; };
  let t = 0;
  q.forEach((x, i) => {
    const nome = `inquadratura ${i + 1}`, soggetto = trova(x.chi), altro = x.guarda_chi && trova(x.guarda_chi), quando_s = [t, t += x.dura];
    for (const c of [...Object.keys(x), ...Object.keys(x.in_piedi ?? {})]) if (!campi.includes(c)) no(`${nome}: campo «${c}» sconosciuto`);
    if (x.dura < 1) no(`${nome}: meno di un secondo`);
    if (x.tempo && x.tempo !== 1) no(`${nome}: il rallentatore sposta la radio dalle immagini`);
    if (!x.in_piedi) no(`${nome}: manca la versione per il telefono in piedi`);
    if (!soggetto || (x.guarda_chi && !altro)) return no(`${nome}: soggetto che non c'è`);
    if (x.camera !== 'legata') return;
    for (const v of [x, { ...x, ...x.in_piedi }]) for (const [k, p] of [[0, v.da], [1, v.a ?? v.da]]) if (soggetto.nodi === undefined && dove(soggetto, quando_s[k])[1] + p[1] < (m.ambiente.suolo_m ?? 0) + 1.5) no(`${nome}: camera sotto terra`);
    // il soggetto è l'origine; l'altro mezzo sta dove l'avranno portato rotta e velocità in quel momento
    const mira = k => { if (!altro) return null; const [a, b] = [dove(soggetto, quando_s[k]), dove(altro, quando_s[k])], [fx, fz] = verso(soggetto), d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]; return [d[2] * fx - d[0] * fz, d[1], -(d[0] * fx + d[2] * fz)]; };
    for (const [schermo, aspetto, v] of [['di lato', 844 / 390, x], ['4:3', 4 / 3, x], ['in piedi', 390 / 844, { ...x, ...x.in_piedi }]]) for (const [quando, k] of [['inizio', 0], ['fine', 1]]) {
      const posto = k ? v.a ?? v.da : v.da, [h, w] = nelQuadro(posto, mira(k) ?? v.guarda ?? [0, 0, 0], [0, 0, 0], v.fov[k], aspetto);
      if (h > 0.85 || w > 0.85) no(`${nome}, ${schermo}, ${quando}: il soggetto è fuori dal quadro (${h.toFixed(2)}, ${w.toFixed(2)})`);
      if (Math.hypot(...posto) < (soggetto.classe === 'idrovolante' ? 8 : soggetto.nodi !== undefined ? 60 : 5)) no(`${nome}, ${schermo}, ${quando}: camera dentro il soggetto`);
    }
  });
  return guai;
}

const soglia = (n, c) => (c.almeno === undefined || n >= c.almeno) && (c.al_massimo === undefined || n <= c.al_massimo);

/** Valutatore di riferimento. `s` è lo stato visto dalla missione: funzioni t, scattato, vivi, attivi, ordigni, caduti, distanza, quota, velocita, punta, nascosto, inseguito, osservato, carrello, a_terra, sentiero, ali, eventi, in_piedi, salute, obiettivo, esito, fase. */
export function vera(c, s) {
  const somma = (f, ids) => lista(ids).reduce((n, g) => n + f(g), 0);
  switch (c.tipo) {
    case 'tempo': return s.t >= c.secondi;
    case 'dopo': return s.scattato(c.innesco) !== undefined && s.t - s.scattato(c.innesco) >= c.secondi;
    case 'vivi': return soglia(somma(s.vivi, c.gruppo), c);
    case 'attivi': return soglia(somma(s.attivi, c.gruppo), c);
    case 'ordigni': return soglia(somma(s.ordigni, c.gruppo), c);
    case 'abbattuti': return somma(g => s.caduti(g, c.da), c.gruppo) >= c.almeno;
    case 'distanza': { const d = s.distanza(c.a, c.b); return Number.isFinite(d) && (c.sotto_m === undefined || d < c.sotto_m) && (c.sopra_m === undefined || d > c.sopra_m); }
    case 'bersagli': return soglia(c.elenco.filter(s.in_piedi).length, c.in_piedi);
    case 'salute': return soglia(s.salute(c.chi), c);
    case 'obiettivo': return s.obiettivo(c.id) === c.stato;
    case 'esito': return s.esito === c.stato;
    case 'quota': { const q = s.quota(c.chi); return Number.isFinite(q) && (c.sotto_m === undefined || q < c.sotto_m) && (c.sopra_m === undefined || q > c.sopra_m); }
    case 'velocita': return soglia(s.velocita(c.chi), c);
    case 'punta': { const a = s.punta(c.chi, c.verso); return Number.isFinite(a) && (c.entro_gradi === undefined || Math.abs(a) <= c.entro_gradi) && (c.oltre_gradi === undefined || Math.abs(a) > c.oltre_gradi) && (c.lato === undefined || (c.lato === 'destra') === (a > 0)); }
    case 'nascosto': return s.nascosto(c.chi, c.secondi);
    case 'ali': return s.ali(c.chi, c.entro_s) >= c.volte;
    case 'carrello': return s.carrello(c.chi) === c.giu;
    case 'a_terra': return s.a_terra(c.chi, c.dove);
    case 'sentiero': return s.sentiero(c);
    case 'osservato': return s.osservato(c.cosa, c.entro_m) >= c.secondi;
    case 'inseguito': return s.inseguito(c.chi, c.da, c.secondi);
    case 'ordine': return s.ordine(c);
    case 'evento': return s.eventi(c) >= c.almeno;
    case 'fase': return s.fase === c.id;
    case 'tutte': return c.di.every(x => vera(x, s));
    case 'una': return c.di.some(x => vera(x, s));
    case 'non': return !vera(c.di, s);
    default: throw new Error(`condizione «${c.tipo}» non ancora provata a secco`);
  }
}

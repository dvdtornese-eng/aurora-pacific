// Una missione nuova (o una partita singola) da zero: la mappa, il tuo aereo, i nemici. Data, luogo, area di volo e voci alla
// radio vengono da una missione del gioco sulla stessa mappa (il «modello»); tutto ciò che c'è dentro nasce qui e poi si cambia
// sulla carta. Senza pagina, così le prove passano ogni combinazione al controllo del gioco.
import { avantiDestra, distanza } from './modello.mjs';
import { compitoNuovo, inArea } from './strumenti.mjs';

export const QUANTI_NEMICI = [1, 2, 3, 4, 6, 8, 12];
export const BRAVURA = [['novellino', 'novellini'], ['normale', 'normali'], ['veterano', 'veterani'], ['asso', 'assi']];
const FORMAZIONE = { usa: 'finger_four', giappone: 'shotai' };
const ora = h => `${String(Math.floor(h)).padStart(2, '0')}:${String(Math.round((h % 1) * 60)).padStart(2, '0')}`;

/** dove comincia chi gioca e verso dove guarda: dove cominciava nel modello, col muso verso il centro dell'area */
function partenza(m) {
  const c = [m.area.centro[0], m.area.centro.at(-1)];
  const p = m.giocatore.pos ? [m.giocatore.pos[0], m.giocatore.pos.at(-1)] : c;
  const verso = distanza(p, c) > 1000 ? Math.atan2(c[0] - p[0], p[1] - c[1]) * 180 / Math.PI : m.giocatore.rotta ?? 0;
  return { p: p.map(Math.round), rotta: Math.round((verso + 360) % 360) % 360 };
}

/**
 * `modello` = la missione del gioco sulla mappa scelta. `o` = { aereo, nemico, quanti, bravura, gregari, ora, tempo, titolo,
 * quota(x, z) = il suolo della mappa, se ce l'ha: si parte sopra le montagne }.
 * `cat` = il catalogo (ruolo e parte di ogni aereo, col suo nome). Ritorna { doc, testi }: la missione e le sue parole.
 */
export function nuovaMissione(modello, o, cat) {
  const di = id => cat.aerei.find(a => a.id === id);
  const io = di(o.aereo), loro = di(o.nemico), id = modello.id;
  const principale = modello.obiettivi.find(x => x.genere === 'principale');
  const { p, rotta } = partenza(modello);
  let alta = 1500;
  if (o.quota) for (let a = -2000; a <= 6500; a += 250) for (let d = -1500; d <= 1500; d += 250)
    alta = Math.max(alta, Math.ceil((o.quota(...avantiDestra(p, rotta, a, d)) + 600) / 100) * 100);
  const doc = structuredClone(modello);
  delete doc._come_si_legge;
  if (doc.segna) doc.segna = [];
  const quanti = Math.max(1, Math.min(12, Math.round(o.quanti))), gregari = Math.max(0, Math.min(3, Math.round(o.gregari || 0)));
  Object.assign(doc, {
    durata_prevista_s: [120, 600], regole: { attaccanti_sul_giocatore_max: 2 }, punti: {}, gruppi: [], navi: [], bersagli: [], contraerea: [], storici: [], ripiego_modelli: {},
    giocatore: { tipo: io.id, parte: io.parte, ruolo: io.ruolo === 'picchiatore' ? 'picchiatore' : 'caccia', pos: [p[0], alta, p[1]], rotta, velocita: 100, manetta: 0.8 },
    inneschi: [{ id: 'ripresa', se: { tipo: 'tempo', secondi: 30 }, allora: [{ tipo: 'ripresa' }] }],
    obiettivi: [{ id: principale.id, genere: 'principale', testo: principale.testo, riesce: { tipo: 'attivi', gruppo: 'nemici', al_massimo: 0 },
      fallisce: { tipo: 'vivi', gruppo: 'giocatore', al_massimo: 0 } }],
    esito: { vittoria: { se: { tipo: 'obiettivo', id: principale.id, stato: 'riuscito' }, attesa_s: 8 }, sconfitta: { se: { tipo: 'vivi', gruppo: 'giocatore', al_massimo: 0 }, attesa_s: 5 } },
    stelle: [
      { testo: `${id}.stella.1`, se: { tipo: 'obiettivo', id: principale.id, stato: 'riuscito' } },
      { testo: `${id}.stella.2`, se: { tipo: 'abbattuti', gruppo: 'nemici', da: 'giocatore', almeno: Math.ceil(quanti / 2) } },
      { testo: `${id}.stella.3`, se: { tipo: 'salute', chi: 'giocatore', almeno: 0.6 } },
    ],
  });
  doc.ambiente = { ...doc.ambiente, ora: o.ora ?? doc.ambiente.ora, livello: o.tempo ?? doc.ambiente.livello };
  delete doc.ambiente.fumi;
  delete doc.ambiente.rovesci;
  if (gregari) doc.gruppi.push({ id: 'gregari', tipo: io.id, parte: io.parte, ruolo: 'caccia', quanti: gregari, formazione: 'sezione', esperienza: 'veterano',
    accanto: { a: 'giocatore', scarto: [-60, 40, 0] }, compito: compitoNuovo(doc, 'segui') });
  // i nemici davanti a te, quanto più lontano permette l'area di volo
  let lontano = 4500;
  while (lontano > 1000 && !inArea(doc, avantiDestra(p, rotta, lontano, 0), 200)) lontano -= 500;
  const n = avantiDestra(p, rotta, lontano, 0).map(Math.round);
  const bombardieri = loro.ruolo !== 'caccia';
  doc.gruppi.push({ id: 'nemici', tipo: loro.id, parte: loro.parte, ruolo: loro.ruolo, quanti,
    formazione: bombardieri ? 'vic' : FORMAZIONE[loro.parte], esperienza: o.bravura || 'normale',
    pos: [n[0], alta + 100, n[1]], rotta: (rotta + 180) % 360, velocita: bombardieri ? 80 : 100,
    // i caccia vengono a cercarti; bombardieri e siluranti tirano dritto e ti passano sotto
    compito: bombardieri ? compitoNuovo(doc, 'rotta', { punti: [[p[0], alta, p[1]]] }, n) : compitoNuovo(doc, 'attacca') });
  const tuoi = `Abbattine almeno ${Math.ceil(quanti / 2)} tu`, chi = `${quanti} ${loro.nome}`;
  const testi = {
    [`${id}.titolo`]: (o.titolo || `${chi} su ${String(doc.ambiente.mappa).replaceAll('_', ' ')}`).slice(0, 80),
    [`${id}.luogo`]: `${String(doc.ambiente.mappa).replaceAll('_', ' ').replace(/^./, c => c.toUpperCase())}, ore ${ora(doc.ambiente.ora)}`,
    [`${id}.briefing`]: [`Davanti a te ci sono ${chi}.`, gregari ? 'Non sei solo: i tuoi gregari ti seguono.' : 'Sei solo.', 'Abbattili tutti e torna.'],
    [principale.testo]: 'Abbatti tutti gli aerei nemici.',
    [`${id}.stella.1`]: 'Vinci la missione', [`${id}.stella.2`]: tuoi, [`${id}.stella.3`]: 'Torna con almeno il 60% di salute',
    [`${id}.debriefing.vittoria`]: 'Cielo libero. Bel lavoro.', [`${id}.debriefing.sconfitta`]: 'Stavolta è andata male. Si riprova.',
    [`${id}.fine.vittoria`]: 'Missione compiuta', [`${id}.fine.sconfitta`]: 'Missione fallita', [`${id}.fine.abbattuto`]: 'Ti hanno abbattuto',
    [`${id}.storia`]: 'Questa missione l’hai scritta tu nello studio.',
  };
  return { doc, testi };
}

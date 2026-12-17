// Aurora Squadron: Pacific 1942 — le scelte dell'hangar (16/12, regole 35): il carico per le due famiglie di volo, il nastro
// delle mitragliatrici e il pilota. Stanno su questo dispositivo (localStorage); i numeri veri sono in sim/armi.js.
// Il volo le riceve come opzioni di nuovaPartita (main.js) e il registro le scrive solo se non sono quelle di partenza.

import { CARICHI, NASTRI, PILOTI, trova } from './sim/armi.js';
import { LIVREE } from './onori.js';
import { leggi, sbloccato } from './carriera.js';

const CHIAVE = 'aurora-pacifico:hangar';
const PARTENZA = { aria: CARICHI.aria[0].id, attacco: CARICHI.attacco[0].id, nastro: NASTRI[0].id, pilota: PILOTI[0].id, livrea: LIVREE[0].id };

// (16/12, carriera) una scelta ancora chiusa dalla carriera (carriera.js, sbloccato) torna a quella di partenza
const aperta = (tipo, id, c) => sbloccato(c, tipo, id).aperto;
export function leggiHangar() {
  let h = {};
  try { h = JSON.parse(localStorage.getItem(CHIAVE) || '{}') || {}; } catch { /* niente */ }
  const c = leggi();
  const scelta = (tipo, elenco, id, base) => { const x = trova(elenco, id).id; return aperta(tipo, x, c) ? x : base; };
  return {
    aria: scelta('carico', CARICHI.aria, h.aria, PARTENZA.aria), attacco: scelta('carico', CARICHI.attacco, h.attacco, PARTENZA.attacco),
    nastro: scelta('nastro', NASTRI, h.nastro, PARTENZA.nastro), pilota: scelta('pilota', PILOTI, h.pilota, PARTENZA.pilota),
    livrea: scelta('livrea', LIVREE, h.livrea, PARTENZA.livrea),
  };
}
export function scriviHangar(cambi) {
  const h = { ...leggiHangar(), ...cambi };
  try { localStorage.setItem(CHIAVE, JSON.stringify(h)); } catch { /* memoria piena o privata */ }
  return h;
}
// le opzioni del volo: la famiglia la decide il volo (attacco = volo libero e missioni d'attacco)
// (109, 17/12, Davide: bombe e razzi «solo in determinate situazioni») nel volo libero, dove nessuna missione chiede di bombardare,
// chi non ha mai scelto un carico in hangar parte pulito (solo mitragliatrici); le missioni d'attacco partono col carico completo
export function opzioniHangar(attacco, libero = false) {
  const h = leggiHangar();
  let c = attacco ? h.attacco : h.aria;
  if (attacco && libero) { let sc = {}; try { sc = JSON.parse(localStorage.getItem(CHIAVE) || '{}') || {}; } catch { /* niente */ } if (!sc.attacco) c = 'guns'; }
  return { carico: c, nastro: h.nastro, pilota: h.pilota };
}
// per il registro: solo ciò che non è di partenza
export function diverse(o, attacco) {
  const r = {};
  if (o.carico !== (attacco ? PARTENZA.attacco : PARTENZA.aria)) r.carico = o.carico;
  if (o.nastro !== PARTENZA.nastro) r.nastro = o.nastro;
  if (o.pilota !== PARTENZA.pilota) r.pilota = o.pilota;
  return r;
}

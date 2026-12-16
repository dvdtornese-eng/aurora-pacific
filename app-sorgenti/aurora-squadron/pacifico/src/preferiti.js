// Aurora Squadron: Pacific 1942 — i replay preferiti (16/12). Fino a MAX voli da rivedere dal libretto del pilota (scheda
// REPLAYS), salvati su questo dispositivo (non nell'account: un volo registrato pesa qualche decina di kilobyte).
// Un replay vale solo con le regole con cui è stato registrato (VERSIONE_REGOLE): dopo un aggiornamento che le cambia
// resta nell'elenco ma non si può rivedere, e il libretto lo dice.
import { VERSIONE_REGOLE } from './registro.js';

export const MAX = 5;
const CHIAVE = 'aurora-pacifico:preferiti';
const LIMITE_BYTE = 120000;   // un volo più grosso non si salva: la memoria del browser è poca (5 MB per sito)

export function elenco() {
  try {
    const l = JSON.parse(localStorage.getItem(CHIAVE) || '[]');
    return Array.isArray(l) ? l.filter(x => x && x.reg && Array.isArray(x.reg.righe)) : [];
  } catch { return []; }
}
const scrivi = l => { try { localStorage.setItem(CHIAVE, JSON.stringify(l)); return true; } catch { return false; } };

// → 'ok' | 'gia' (è già nell'elenco) | 'pieno' | 'grande' | 'errore'
export function aggiungi(reg, nome) {
  if (!reg || !Array.isArray(reg.righe) || !reg.passi) return 'errore';
  const l = elenco();
  const id = `${reg.v}-${reg.seme}-${reg.passi}-${reg.impronta ?? ''}`;
  if (l.some(x => x.id === id)) return 'gia';
  if (l.length >= MAX) return 'pieno';
  if (JSON.stringify(reg).length > LIMITE_BYTE) return 'grande';
  l.unshift({ id, nome: String(nome || 'Flight').slice(0, 60), quando: new Date().toISOString().slice(0, 10), v: reg.v, passi: reg.passi, reg });
  return scrivi(l) ? 'ok' : 'errore';
}
export function togli(id) { scrivi(elenco().filter(x => x.id !== id)); }
export const vecchio = x => x.v !== VERSIONE_REGOLE;
export const MESSAGGIO = { ok: 'Saved to your record (REPLAYS).', gia: 'This replay is already saved.', pieno: `You can keep ${MAX} replays: delete one in RECORD → REPLAYS first.`, grande: 'This flight is too long to keep.', errore: 'The replay could not be saved.' };

// Aurora Squadron: Pacific 1942 — registrazione dei comandi, per rivedere un volo e (in futuro) farlo verificare dal server.
//
// Un volo è: versione delle regole + seme + un comando per ogni passo. I comandi uguali di fila si scrivono una volta
// con il numero di ripetizioni, così un minuto di volo pesa pochi kilobyte.

export const VERSIONE_REGOLE = 133;   // storia delle regole: REGOLE-STORIA.md (scrivi lì cosa cambia, qui solo il numero)
// (6/12) le missioni della campagna e gli aerei: il registro porta anche `missione` (id, o assente) e `aereo` ('p51'
// se assente). Il volo libero e il Dogfight col P-51D restano identici bit per bit, quindi la versione resta 24
// (come il 2/12 con il Dogfight): i voli già registrati si rivedono uguali.
export function nuovoRegistro(seme) {
  return { v: VERSIONE_REGOLE, seme, righe: [], passi: 0, impronta: null };
}

export function annota(reg, c) {
  const u = reg.righe[reg.righe.length - 1];
  if (u && u[0] === c.sx && u[1] === c.sy && u[2] === c.b) u[3]++;
  else reg.righe.push([c.sx, c.sy, c.b, 1]);
  reg.passi++;
}

// lettore: restituisce un comando per passo, nell'ordine
export function lettore(reg) {
  let r = 0, n = 0;
  return () => {
    const riga = reg.righe[r];
    if (!riga) return null;
    const c = { sx: riga[0], sy: riga[1], b: riga[2] };
    if (++n >= riga[3]) { r++; n = 0; }
    return c;
  };
}

const CHIAVE = 'aurora-pacifico:ultimo';
// (15/12, N1) col pilota di prova (carriera.js) l'ultimo volo sta solo in memoria: quello vero di questo dispositivo non
// si tocca, e REPLAY LAST FLIGHT mostra solo i voli del pilota di prova
let inMemoria = false, ultimoProva = null;
export function registroInMemoria(si) { inMemoria = !!si; ultimoProva = null; }
export function salva(reg) {
  if (inMemoria) { ultimoProva = reg; return; }
  try { localStorage.setItem(CHIAVE, JSON.stringify(reg)); } catch { /* memoria piena o privata: pazienza */ }
}
export function carica() {
  if (inMemoria) return ultimoProva;
  try {
    const r = JSON.parse(localStorage.getItem(CHIAVE) || 'null');
    return r && r.v === VERSIONE_REGOLE && Array.isArray(r.righe) ? r : null;
  } catch { return null; }
}

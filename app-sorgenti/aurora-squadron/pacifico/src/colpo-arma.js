// Aurora Squadron: Pacific 1942 — il colpo delle mitragliatrici del giocatore, calcolato in codice (6/12).
//
// Davide (6/12): «gli effetti audio per gli spari devono essere più accattivanti, per ora sembrano scorregge».
// Il colpo di prima erano due soffi di rumore filtrato (attorno a 2200 e a 420 Hz) che si spegnevano piano: niente
// attacco, niente corpo, solo un «pff». Questo colpo invece ha:
//   - lo schiocco: rumore acuto lungo pochi millesimi (l'attacco)
//   - il corpo: un tonfo che scende da circa 330 a 95 Hz, saturato perché faccia armoniche (le casse piccole non
//     riproducono i bassi veri, ma l'orecchio li ricostruisce dalle armoniche)
//   - il pugno: rumore attorno a 500 Hz, brevissimo, il colpo che si sente anche dalla cassa del telefono
//   - l'abbaio: rumore attorno a 1 kHz, breve, che dà il carattere della .50
//   - la coda: rumore scuro e debole, come il colpo che rimbalza nell'aria
//   - lo scatto dell'otturatore, appena accennato, circa 40 ms dopo
// Il grosso dell'energia si spegne prima del colpo successivo (66-83 ms): tra un colpo e l'altro il volume cala di
// circa 23 dB, la raffica fa «ta-ta-ta-ta» e non «brrrr». Misure (strumenti/prova-colpo.mjs, 12 colpi al
// secondo): energia divisa tra bassi, medi e acuti invece del 70% sopra i 1200 Hz; suonato con FORZA_COLPO in
// suoni.js ha lo stesso picco di prima ma circa 7 dB di intensità in più sopra i 400 Hz (quello che esce dal telefono).
//
// Funzione pura (niente Web Audio qui dentro), così si prova anche fuori dal browser. Math.random va bene: è audio,
// non la simulazione.

// durata di ogni colpo (s): oltre è silenzio
export const DURATA_COLPO = 0.2;

// filtro passa-basso a un polo (coefficiente per la frequenza di taglio fc)
const polo = (fc, sr) => 1 - Math.exp(-2 * Math.PI * fc / sr);

// passa-banda risonante a due poli (formule RBJ, guadagno di picco 0 dB), stato in st
function passaBanda(fc, q, sr) {
  const w = 2 * Math.PI * fc / sr, al = Math.sin(w) / (2 * q), a0 = 1 + al;
  return { b0: al / a0, b2: -al / a0, a1: -2 * Math.cos(w) / a0, a2: (1 - al) / a0, x1: 0, x2: 0, y1: 0, y2: 0 };
}
function filtra(f, x) {
  const y = f.b0 * x + f.b2 * f.x2 - f.a1 * f.y1 - f.a2 * f.y2;
  f.x2 = f.x1; f.x1 = x; f.y2 = f.y1; f.y1 = y;
  return y;
}

// un colpo: Float32Array lunga DURATA_COLPO, picco 0,95. caso: funzione 0..1 (di serie Math.random)
export function calcolaColpo(sr, caso = Math.random) {
  const n = Math.round(DURATA_COLPO * sr), out = new Float32Array(n);
  const vari = (v, quanto) => v * (1 + (caso() * 2 - 1) * quanto);   // ogni colpo un po' diverso
  const fAlto = vari(330, 0.12), fBasso = vari(95, 0.1), cala = vari(0.008, 0.2);
  const tCorpo = vari(0.02, 0.15), tPugno = vari(0.013, 0.2), tAbbaio = vari(0.018, 0.2), tCoda = vari(0.045, 0.2);
  const tScatto = vari(0.04, 0.12);
  const bPugno = passaBanda(vari(520, 0.12), 1.0, sr), bAbbaio = passaBanda(vari(1150, 0.15), 0.9, sr);
  const bScatto = passaBanda(vari(3200, 0.1), 2.5, sr);
  const kAlto = polo(1800, sr), kCoda = polo(600, sr), kCoda2 = polo(1100, sr);
  let lpAlto = 0, lpCoda = 0, lpCoda2 = 0, fase = 0;
  for (let i = 0; i < n; i++) {
    const t = i / sr, r = caso() * 2 - 1;
    // lo schiocco: rumore senza i bassi (rumore meno il suo passa-basso), pochi millesimi
    lpAlto += (r - lpAlto) * kAlto;
    const schiocco = (r - lpAlto) * Math.exp(-t / 0.004) * 1.6;
    // il corpo: sinusoide che scende di tono, attacco di 0,6 ms, saturata (le armoniche passano dalle casse piccole)
    const f = fBasso + (fAlto - fBasso) * Math.exp(-t / cala);
    fase += 2 * Math.PI * f / sr;
    const inv = (1 - Math.exp(-t / 0.0006)) * Math.exp(-t / tCorpo);
    const corpo = Math.tanh(Math.sin(fase) * inv * 3.2) * 0.42;
    // il pugno: rumore attorno a 500 Hz, il colpo «nel petto» che si sente anche dal telefono
    const pugno = filtra(bPugno, r) * Math.exp(-t / tPugno) * 2.6;
    // l'abbaio: rumore attorno a 1 kHz
    const abbaio = filtra(bAbbaio, r) * Math.exp(-t / tAbbaio) * 3.0;
    // la coda: rumore scuro (due passa-basso), entra in 3 ms e si spegne piano
    lpCoda += (r - lpCoda) * kCoda; lpCoda2 += (lpCoda - lpCoda2) * kCoda2;
    const coda = lpCoda2 * (1 - Math.exp(-t / 0.003)) * Math.exp(-t / tCoda) * 1.5;
    // lo scatto dell'otturatore
    const ts = t - tScatto;
    const scatto = ts > 0 ? filtra(bScatto, r) * Math.exp(-ts / 0.0025) * 0.5 : 0;
    out[i] = schiocco + corpo + pugno + abbaio + coda + scatto;
  }
  // saturazione morbida (unisce i pezzi e alza il volume percepito), poi picco a 0,95, e 2 ms di uscita per non
  // lasciare un gradino alla fine
  let picco = 0;
  for (let i = 0; i < n; i++) { out[i] = Math.tanh(out[i] * 1.5); picco = Math.max(picco, Math.abs(out[i])); }
  const g = 0.95 / (picco || 1), fine = Math.round(0.002 * sr);
  for (let i = 0; i < n; i++) out[i] *= g * Math.min(1, (n - 1 - i) / fine);
  return out;
}

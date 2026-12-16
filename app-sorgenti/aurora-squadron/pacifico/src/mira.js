// Aurora Squadron: Pacific 1942 — il mouse come una cloche (24/11, terzo giro).
//
// Prima il mouse spostava un punto di mira e l'aereo ci andava da solo: arrivato lì si fermava («gira un po' e si
// ferma») e la guida automatica sembrava un aggancio. Ora il mouse è uno stick: spostato a destra del centro l'aereo
// gira a destra e CONTINUA a girare finché il mouse resta lì; spostato in alto tira su il muso, e tenendolo su si fa il
// giro della morte. Al centro l'aereo va dritto. Quanto è piegata la cloche lo dice una tacca sul collimatore (hud.js).
// (27/11) Solo col puntatore bloccato: senza, il volo aspetta il clic (main.js), quindi niente più «punta col cursore».
// Fuori dalla simulazione: nella registrazione entrano gli stick già calcolati, quindi le partite si rigiocano uguali.

const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
const CORSA = 0.3;          // frazione del lato corto dello schermo per avere lo stick pieno
const ZONA_MORTA = 0.05;    // al centro, in questo cerchietto, l'aereo va dritto

export function creaMira() {
  const m = { x: 0, y: 0, media: 0 };   // posizione della cloche, −1..1 (x destra, y giù)

  // puntatore bloccato: si sommano gli spostamenti, come se si muovesse una cloche vera
  function muovi(dx, dy) {
    // un salto enorme in un solo evento (il browser che blocca il puntatore, una finestra che torna in primo piano) non è
    // un movimento della mano: si taglia; un singolo salto isolato del touchpad si scarta
    dx = clamp(dx, -120, 120); dy = clamp(dy, -120, 120);
    const passo = Math.abs(dx) + Math.abs(dy);
    const salto = passo > 40 && passo > 8 * (m.media + 2);
    m.media += (Math.min(passo, 60) - m.media) * 0.3;
    if (salto) return;
    const r = Math.max(120, Math.min(window.innerWidth, window.innerHeight) * CORSA);
    m.x = clamp(m.x + dx / r, -1, 1); m.y = clamp(m.y + dy / r, -1, 1);
  }
  function centra() { m.x = 0; m.y = 0; }
  // lo stick (−1..1): sy positivo = muso su (mouse in alto). `out` (facoltativo) si riempie e si restituisce, così a ogni
  // fotogramma non nasce un oggetto nuovo
  function stick(out = { sx: 0, sy: 0 }) {
    const d = Math.sqrt(m.x * m.x + m.y * m.y);
    if (d < ZONA_MORTA) { out.sx = 0; out.sy = 0; return out; }
    const k = (d - ZONA_MORTA) / (1 - ZONA_MORTA) / d;
    out.sx = clamp(m.x * k, -1, 1); out.sy = clamp(-m.y * k, -1, 1);
    return out;
  }
  return { m, muovi, centra, stick };
}

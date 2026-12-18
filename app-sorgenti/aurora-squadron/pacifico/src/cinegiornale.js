// Aurora Squadron: Pacific 1942 — il cinegiornale di fine operazione (16/12). Dopo l'ultima missione di ogni operazione, un
// breve filmato d'epoca in bianco e nero: titoli in stile anni '40, voce fuori campo scritta a schermo e i momenti migliori
// delle missioni dell'operazione (il montaggio di main.js, con la camera CINEMA). Si salta con SKIP, un tocco o Invio.
// Solo grafica: le riprese sono repliche dei voli registrati e non entrano nella simulazione, nel registro né nell'impronta.
//
// Qui: i voli migliori di ogni operazione (localStorage `aurora-pacifico:cinegiornale`, al massimo TRE per operazione, quelli
// coi momenti più forti), i testi, e l'interfaccia (schede di titolo, didascalia, grana, SKIP). Il montaggio lo fa main.js.

import { t as trad } from './lingua.js';

const CHIAVE = 'aurora-pacifico:cinegiornale';
const MAX_PER_OPERAZIONE = 3;
// (18/12) tetto alla memoria del browser: ogni volo ricordato è un registro intero (tutti i comandi del volo) e dieci operazioni per tre voli
// riempirebbero la quota del sito, che è la stessa dove si salva la carriera. Sopra il tetto si butta via l'operazione più vecchia
// (quelle di prima servono solo a chi rivede il cinegiornale con l'opzione «sempre»), mai quella appena vinta.
const TETTO_CARATTERI = 600000;
const PESO = { 3: 4, 2: 3, 1: 2, 4: 1 };
const ROMANI = ['', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X'];
const VOCE = {   // la voce fuori campo, una riga per tipo di momento (a rotazione)
  1: ['Another Zero goes down in flames.', 'The enemy fighter never saw him coming.', 'One less Zero over the lagoon.'],
  2: ['A Japanese warship slips beneath the waves.', 'Her guns fall silent. The sea takes her.'],
  3: ['The carrier is lost. The tide of the war has turned.'],
  4: ['A close call. The pilot lives to fly again.', 'Too close for comfort, but he brings her home.'],
};

// (regole 86) la voce fuori campo dalla parte del Giappone: il cinegiornale della Marina imperiale
const VOCE_GIAP = {
  1: ['Another Grumman goes down in flames.', 'The American fighter never saw him coming.', 'One less Yankee over the lagoon.'],
  2: ['An American warship slips beneath the waves.', 'Her guns fall silent. The sea takes her.'],
  3: ['The American carrier is lost. The tide of the war has turned.'],
  4: VOCE[4],
};
function leggi() { try { return JSON.parse(localStorage.getItem(CHIAVE)) || {}; } catch (e) { return {}; } }
const forza = reg => (reg.momenti || []).reduce((n, m) => n + (PESO[m[1]] || 0), 0);

// un volo vinto entra nell'operazione se ha momenti; restano i tre più forti
export function ricorda(operazione, id, nome, reg) {
  if (!operazione || !reg || !(reg.momenti || []).length) return;
  const tutto = leggi(), v = (tutto[operazione] || []).filter(x => x.id !== id);
  v.push({ id, nome, reg });
  v.sort((a, b) => forza(b.reg) - forza(a.reg));
  tutto[operazione] = v.slice(0, MAX_PER_OPERAZIONE);
  let testo = JSON.stringify(tutto);
  while (testo.length > TETTO_CARATTERI) {
    const vecchia = Object.keys(tutto).filter(k => +k !== +operazione).sort((x, y) => x - y)[0];
    if (vecchia !== undefined) delete tutto[vecchia];
    else if (tutto[operazione].length > 1) tutto[operazione].pop();   // c'è solo questa operazione: restano i voli più forti
    else break;
    testo = JSON.stringify(tutto);
  }
  try { localStorage.setItem(CHIAVE, testo); } catch (e) { /* memoria piena: niente cinegiornale, nient'altro */ }
}
export const voli = operazione => (leggi()[operazione] || []).slice().sort((a, b) => a.id < b.id ? -1 : 1);
export function rigaVoce(tipo, n, giap = false) { const T = giap ? VOCE_GIAP : VOCE; const v = T[tipo] || T[1]; return v[n % v.length]; }

// radice: #cinegiornale (index.html) · fine(): il filmato è finito o saltato
export function creaCinegiornale({ radice, finestra = window }) {
  const $ = s => radice.querySelector(s);
  const scheda = $('#cg-scheda'), riga1 = $('#cg-riga1'), riga2 = $('#cg-riga2'), riga3 = $('#cg-riga3'), voce = $('#cg-voce'), salta = $('#cg-salta'), grana = $('#cg-grana');
  const gctx = grana.getContext('2d'), rumore = gctx.createImageData(grana.width, grana.height);
  let attivo = false, inizio = 0, timer = null, digita = null, giro = 0, quando = null;

  const nuovaGrana = () => {
    const d = rumore.data;
    for (let i = 0; i < d.length; i += 4) { const v = 128 + (Math.random() - 0.5) * 150; d[i] = d[i + 1] = d[i + 2] = v; d[i + 3] = 255; }
    gctx.putImageData(rumore, 0, 0);
  };
  function chiudi(saltato) {
    if (!attivo) return;
    attivo = false; clearTimeout(timer); clearInterval(digita); clearInterval(giro);
    radice.hidden = true; document.body.classList.remove('cinegiornale'); scheda.hidden = true; voce.hidden = true;
    const f = quando; quando = null; if (f) f(saltato);
  }
  salta.addEventListener('click', e => { e.stopPropagation(); chiudi(true); });
  finestra.addEventListener('keydown', e => { if (attivo && e.key === 'Enter' && performance.now() - inizio > 600) { e.preventDefault(); chiudi(true); } }, true);
  // un tocco sul velo lo chiude, ma al CLICK e non al pointerdown: se si chiudesse prima, il click dello stesso tocco cadrebbe sul foglio del debriefing
  // che compare sotto il dito (sul telefono di lato SKIP sta dove il foglio ha i suoi pulsanti)
  radice.addEventListener('click', () => { if (attivo && performance.now() - inizio > 600) chiudi(true); });

  return {
    attivo: () => attivo,
    // avvia(): mostra il velo del cinegiornale (bianco e nero, grana); alFine(saltato) quando si chiude
    avvia(alFine) {
      attivo = true; quando = alFine; inizio = performance.now();
      radice.hidden = false; document.body.classList.add('cinegiornale');
      scheda.hidden = true; voce.hidden = true; nuovaGrana();
      giro = setInterval(nuovaGrana, 110);
    },
    // una scheda di titolo a tutto schermo (fondo nero), per `ms`, poi fa()
    titolo(r1, r2, r3, ms, fa) {
      if (!attivo) return;
      riga1.textContent = r1; riga2.textContent = r2; riga3.textContent = r3 || '';
      scheda.hidden = false; voce.hidden = true; scheda.classList.remove('entra'); void scheda.offsetWidth; scheda.classList.add('entra');
      clearTimeout(timer); timer = setTimeout(() => { scheda.hidden = true; if (attivo) fa(); }, ms);
    },
    // la voce fuori campo in basso, scritta a macchina
    voce(testo) {
      testo = trad(testo);   // la frase intera si traduce PRIMA di batterla a macchina (i pezzi non hanno traduzione)
      clearInterval(digita); voce.hidden = false; voce.textContent = '';
      let n = 0; digita = setInterval(() => { n += 1; voce.textContent = testo.slice(0, n); if (n >= testo.length) clearInterval(digita); }, 28);
    },
    nascondiVoce() { clearInterval(digita); voce.hidden = true; },
    chiudi: () => chiudi(false),
    ROMANI,
  };
}

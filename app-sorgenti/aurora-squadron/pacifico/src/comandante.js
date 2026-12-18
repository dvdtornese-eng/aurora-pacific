// Aurora Squadron: Pacific 1942 — il comandante del debriefing (16/12). Solo interfaccia (SVG, niente WebGL).
//
// Davide/coordinatore: a fine missione un breve debriefing con il volto del comandante che parla, la bocca a tempo con le parole come
// nei piloti. Il ritratto è un SVG piatto (americano: capitano di marina col berretto; giapponese: comandante col berretto cachi);
// parlaComandante() scrive la frase a macchina e a ogni lettera apre la bocca (vocali larga, consonanti poco, pause chiusa);
// ogni tanto batte le palpebre. Col «movimento ridotto» la frase compare tutta e la bocca resta chiusa.
import { t } from './lingua.js';
const PELLE = { usa: ['#d9a982', '#b98763'], giap: ['#e3b98e', '#c39469'] };

export function comandanteSvg(giap) {
  const [p, o] = PELLE[giap ? 'giap' : 'usa'];
  const divisa = giap ? '#6b6a3e' : '#1d2a44', berretto = giap ? '#7b7a45' : '#f1efe6', visiera = giap ? '#2d2a1c' : '#10151f', bordo = giap ? '#a2873a' : '#c9a227';
  return `<svg class="cmd-ritratto" viewBox="0 0 120 140" role="img" aria-label="${giap ? 'The Japanese commander' : 'The squadron commander'}">
    <path d="M6 140 Q8 106 40 98 L80 98 Q112 106 114 140Z" fill="${divisa}"/>
    <path d="M46 98 L60 118 L74 98Z" fill="${giap ? '#c9c19a' : '#f1efe6'}"/>
    ${giap ? '' : `<path d="M60 118 L56 140 L64 140Z" fill="#10151f"/>`}
    <rect x="50" y="84" width="20" height="18" rx="6" fill="${o}"/>
    <ellipse cx="60" cy="58" rx="27" ry="33" fill="${p}"/>
    <ellipse cx="33.5" cy="60" rx="4" ry="7" fill="${p}"/><ellipse cx="86.5" cy="60" rx="4" ry="7" fill="${p}"/>
    <path d="M34 56 Q36 84 60 90 Q84 84 86 56 Q80 78 60 82 Q40 78 34 56Z" fill="${o}" opacity=".45"/>
    <path d="M44 50 Q50 46 56 49 M64 49 Q70 46 76 50" stroke="#2b2118" stroke-width="3" fill="none" stroke-linecap="round"/>
    <g class="cmd-occhi"><ellipse cx="50" cy="57" rx="4.4" ry="2.6" fill="#f4efe6"/><ellipse cx="70" cy="57" rx="4.4" ry="2.6" fill="#f4efe6"/>
      <circle cx="50" cy="57" r="2.1" fill="#2a1d14"/><circle cx="70" cy="57" r="2.1" fill="#2a1d14"/>
      <circle cx="50.8" cy="56.2" r=".7" fill="#fff"/><circle cx="70.8" cy="56.2" r=".7" fill="#fff"/></g>
    <g class="cmd-palpebre" opacity="0"><rect x="45" y="53.6" width="10" height="7" rx="3" fill="${p}"/><rect x="65" y="53.6" width="10" height="7" rx="3" fill="${p}"/></g>
    <path d="M60 58 Q57 68 58 72 Q60 74 63 72" stroke="${o}" stroke-width="2" fill="none" stroke-linecap="round"/>
    ${giap ? '<path d="M52 77 Q60 74 68 77 Q60 79 52 77Z" fill="#2b2118"/>' : ''}
    <ellipse class="cmd-bocca" cx="60" cy="81" rx="6" ry="1" fill="#4a1d1a" stroke="#8c4a40" stroke-width="1"/>
    <path d="M31 40 Q30 14 60 12 Q90 14 89 40 Q60 34 31 40Z" fill="${berretto}"/>
    <path d="M30 38 Q60 30 90 38 L92 44 Q60 36 28 44Z" fill="${visiera}"/>
    <circle cx="60" cy="27" r="4.5" fill="${bordo}"/><path d="M57 27 L63 27" stroke="${visiera}" stroke-width="1.2"/>
  </svg>`;
}

// scrive `testo` dentro `el` (un elemento di testo) a macchina e muove la bocca del ritratto `svg`. Torna la funzione che ferma tutto.
export function parlaComandante(svg, el, testo, avvio = 700) {
  const bocca = svg.querySelector('.cmd-bocca'), palp = svg.querySelector('.cmd-palpebre');
  el.textContent = '';
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) { el.textContent = testo; return () => {}; }
  let i = 0, timer = 0;
  const apri = ry => bocca.setAttribute('ry', ry.toFixed(1));
  const via = setTimeout(() => {
    timer = setInterval(() => {
      if (!svg.isConnected) { clearInterval(timer); return; }   // il foglio è stato chiuso: niente resta acceso
      i++;
      el.textContent = testo.slice(0, i);
      const c = testo[i - 1].toLowerCase();
      apri(/[aeo]/.test(c) ? 4.6 : /[iu]/.test(c) ? 2.8 : /[a-z]/.test(c) ? 1.8 : c === ' ' ? 1.2 : 1);
      if (i >= testo.length) { clearInterval(timer); setTimeout(() => apri(1), 120); }
    }, 55);
  }, avvio);
  const palpebre = setInterval(() => { if (!svg.isConnected) { clearInterval(palpebre); return; } palp.setAttribute('opacity', '1'); setTimeout(() => palp.setAttribute('opacity', '0'), 130); }, 2600);
  return () => { clearTimeout(via); clearInterval(timer); clearInterval(palpebre); };
}

// la frase del comandante: tre pezzi (l'esito, i nemici e le perdite, un consiglio o un saluto), ognuno scelto da una riserva di
// varianti con un numero che dipende dal pilota e dal volo (stessa partita = stesse parole). Inglese d'epoca, breve.
// dati: { ok, abbattuti, nominativo, giap, abbattutoVolte, caduti: [nomi], feriti: [nomi], stelle (0..3), precisione (0..100 o null), record }
// T: la frase intera, col nome o il numero dentro, passa dal dizionario (le frasi con `{}`): si traduce prima di batterla a macchina
const T = t;
const scegli = (lista, n) => lista[Math.abs(n) % lista.length];
export function fraseComandante(d) {
  const cs = (d.nominativo || 'PILOT').toUpperCase(), a = d.abbattuti | 0, v = d.abbattutoVolte | 0, caduti = d.caduti || [], feriti = d.feriti || [];
  let seme = 7; for (const ch of cs) seme = (seme * 31 + ch.charCodeAt(0)) | 0; seme += a * 13 + v * 7 + (d.stelle | 0) * 3 + caduti.length;
  const J = !!d.giap;
  // 1 · l'esito
  const aperture = d.ok
    ? (J ? [T(`Well flown, ${cs}.`), T(`${cs}, the mission is accomplished.`), T(`Excellent, ${cs}. The fleet is pleased.`), T(`${cs}, you did your duty.`)]
         : [T(`Well done, ${cs}.`), T(`Nice flying, ${cs}.`), T(`${cs}, mission accomplished.`), T(`Good work out there, ${cs}.`)])
    : (J ? [T(`${cs}, the mission failed.`), T(`${cs}, we did not reach the objective.`), T(`A hard day, ${cs}.`)]
         : [T(`${cs}, that one got away from us.`), T(`${cs}, we did not make it today.`), T(`Tough one, ${cs}.`)]);
  // 2 · i nemici, la mira, il record
  let corpo = '';
  if (a === 0) corpo = t(d.ok ? 'Not a shot wasted, and the objective is ours.' : 'No kills on the board.');
  else if (a === 1) corpo = t('One enemy down.');
  else if (a < 5) corpo = scegli([T(`${a} enemy aircraft down.`), T(`${a} kills, and you came back.`), T(`${a} kills confirmed. Good shooting.`)], seme);
  else if (a < 9) corpo = scegli([T(`${a} enemy down. That is a squadron's work.`), T(`${a} confirmed kills. The whole base is talking about it.`)], seme);
  else corpo = scegli([T(`${a} enemy down! The sky was yours today.`), T(`${a} kills. I have not seen the like since the war began.`)], seme);
  if (d.precisione != null && d.precisione >= 45 && a > 0) corpo += ' ' + T(`${d.precisione}% on target, that is a marksman.`);
  if (d.record && d.ok) corpo += ' ' + t('A new best, too.');
  // 3 · le perdite
  let perdite = '';
  const nomi = l => l.length > 1 ? `${l[0]} ${t('and')} ${l[1]}` : l[0];   // (traduzione) «and» sta nel dizionario
  if (caduti.length) perdite = ' ' + (caduti.length > 2 ? T(`We lost ${caduti.length} of ours, ${nomi(caduti.slice(0, 2))} and others. We will remember them.`)
    : caduti.length > 1 ? T(`We lost ${caduti.length} of ours, ${nomi(caduti)}. We will remember them.`) : T(`We lost ${caduti[0]}. We will remember him.`));
  else if (feriti.length) perdite = ' ' + T(`${nomi(feriti.slice(0, 2))} bailed out and ${feriti.length > 1 ? 'are' : 'is'} safe, that is what matters.`);
  else if (v > 1) perdite = ' ' + T(`They shot you down ${v} times today.`);
  else if (v === 1) perdite = ' ' + t('You went into the water once, but you are here.');
  // 4 · la chiusura
  const chiusure = d.ok
    ? (J ? ['Rest, and be ready.', 'The Emperor will hear of this.', 'Eat, sleep, and fly again.']
         : ['Get some rest, we fly again at dawn.', 'Go get a hot meal. Out.', 'The coffee is on me tonight.'])
    : (J ? ['Study what went wrong and fly again.', 'The fleet needs you. Go again.']
         : ['Clear your head and we go again. Out.', 'Check your aircraft, then try it once more.']);
  return `${scegli(aperture, seme)} ${corpo}${perdite} ${t(scegli(chiusure, seme >> 3))}`.replace(/\s+/g, ' ').trim();
}

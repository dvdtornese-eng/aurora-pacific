// Aurora Squadron: Pacific 1942 — il comandante del debriefing (16/12). Solo interfaccia (SVG, niente WebGL).
//
// Davide/coordinatore: a fine missione un breve debriefing con il volto del comandante che parla, la bocca a tempo con le parole come
// nei piloti. Il ritratto è un SVG piatto (americano: capitano di marina col berretto; giapponese: comandante col berretto cachi);
// parlaComandante() scrive la frase a macchina e a ogni lettera apre la bocca (vocali larga, consonanti poco, pause chiusa);
// ogni tanto batte le palpebre. Col «movimento ridotto» la frase compare tutta e la bocca resta chiusa.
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
      i++;
      el.textContent = testo.slice(0, i);
      const c = testo[i - 1].toLowerCase();
      apri(/[aeo]/.test(c) ? 4.6 : /[iu]/.test(c) ? 2.8 : /[a-z]/.test(c) ? 1.8 : c === ' ' ? 1.2 : 1);
      if (i >= testo.length) { clearInterval(timer); setTimeout(() => apri(1), 120); }
    }, 55);
  }, avvio);
  const palpebre = setInterval(() => { palp.setAttribute('opacity', '1'); setTimeout(() => palp.setAttribute('opacity', '0'), 130); }, 2600);
  return () => { clearTimeout(via); clearInterval(timer); clearInterval(palpebre); };
}

// la frase del comandante: l'esito, quanti nemici, e un consiglio. Inglese d'epoca, breve
export function fraseComandante({ ok, abbattuti, nominativo, giap }) {
  const cs = (nominativo || 'PILOT').toUpperCase();
  if (giap) return ok ? `Well flown, ${cs}. ${abbattuti ? abbattuti + ' enemy aircraft down' : 'The objective is ours'}. The Emperor will hear of this. Rest, and be ready.`
    : `${cs}, the mission failed. Study what went wrong and fly again. The fleet needs you.`;
  return ok ? `Well done, ${cs}. ${abbattuti ? abbattuti + ' enemy down' : 'Objective achieved'}. Get some rest, we fly again at dawn.`
    : `${cs}, that one got away from us. Check your aircraft, clear your head, and we go again. Out.`;
}

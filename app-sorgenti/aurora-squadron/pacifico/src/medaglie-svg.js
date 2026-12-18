// Aurora Squadron: Pacific 1942 — il disegno delle medaglie e dei nastrini (16/12, onori.js). SVG fatto in codice: solo
// attributi di presentazione (niente style=, la CSP non li accetta) e niente id, così lo stesso disegno può stare in più
// fogli della pagina senza scontrarsi.

const METALLI = { oro: ['#e9c46a', '#a87b1d', '#fbe9a8'], argento: ['#dfe5e8', '#80898d', '#ffffff'], bronzo: ['#c98a4b', '#7a4a1d', '#e8b987'], viola: ['#7a3a9a', '#42205a', '#b784d0'] };

// il nastrino: una barretta di 24 × 8 con le fasce della medaglia
export function nastrino(m) {
  let x = 0;
  const fasce = m.nastro.map(([col, w]) => { const r = `<rect x="${x}" y="0" width="${w}" height="8" fill="${col}"/>`; x += w; return r; }).join('');
  return `<svg class="nastrino" viewBox="0 0 24 8" aria-hidden="true" preserveAspectRatio="none">${fasce}<rect x=".3" y=".3" width="23.4" height="7.4" fill="none" stroke="#000" stroke-opacity=".55" stroke-width=".6"/></svg>`;
}

const stellaPath = (cx, cy, R, r) => {
  const p = [];
  for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5, k = i % 2 ? r : R; p.push(`${(cx + Math.cos(a) * k).toFixed(2)} ${(cy + Math.sin(a) * k).toFixed(2)}`); }
  return `M${p.join('L')}Z`;
};

// la medaglia intera: il nastro che scende, il disco (stella, croce o cuore) col suo metallo. `chiusa` = ancora da prendere
export function medagliaSvg(m, chiusa = false) {
  const [a, b, c] = METALLI[m.metallo] || METALLI.bronzo;
  let x = 16;
  const fasce = m.nastro.map(([col, w]) => { const r = `<rect x="${(x).toFixed(2)}" y="0" width="${(w * 0.667).toFixed(2)}" height="15" fill="${col}"/>`; x += w * 0.667; return r; }).join('');
  let corpo;
  if (m.cuore) corpo = `<path d="M24 47c-9-7-14-12-14-18 0-5 4-8 8-8 3 0 5 1 6 4 1-3 3-4 6-4 4 0 8 3 8 8 0 6-5 11-14 18z" fill="${a}" stroke="${b}" stroke-width="1.4"/><path d="M24 42c-6-5-9-9-9-13 0-3 2-5 5-5 2 0 3 1 4 3" fill="none" stroke="${c}" stroke-width="1.2" stroke-linecap="round"/>`;
  else if (m.croce) corpo = `<path d="M21 17h6v9h9v6h-9v9h-6v-9h-9v-6h9z" fill="${a}" stroke="${b}" stroke-width="1.4" stroke-linejoin="round"/><circle cx="24" cy="29" r="4.6" fill="${c}" stroke="${b}" stroke-width="1"/>`;
  else if (m.stella) corpo = `<path d="${stellaPath(24, 31, 17, 7.2)}" fill="${a}" stroke="${b}" stroke-width="1.4" stroke-linejoin="round"/><circle cx="24" cy="31" r="4.2" fill="${c}" stroke="${b}" stroke-width="1"/>`;
  else corpo = `<circle cx="24" cy="31" r="15" fill="${a}" stroke="${b}" stroke-width="1.6"/><circle cx="24" cy="31" r="10.5" fill="none" stroke="${c}" stroke-width="1.4"/><path d="${stellaPath(24, 31, 6.4, 2.8)}" fill="${b}"/>`;
  const piccola = m.piccola ? `<text x="24" y="58" text-anchor="middle" font-size="9" font-weight="700" fill="${b}">${m.piccola}</text>` : '';
  return `<svg class="medaglia${chiusa ? ' chiusa' : ''}" viewBox="0 0 48 60" aria-hidden="true">${fasce}<path d="M8 15h32l-16 7z" fill="#000" fill-opacity=".25"/>${corpo}${piccola}</svg>`;
}

// le insegne di grado come percorsi SVG (24 × 24): le disegna il libretto (menu.js, insegna) e la toppa sul giubbotto del pilota
// (grafica/pilota-vivo.js, Path2D sul canvas)
export const FORME_INSEGNA = {
  barra: 'M3 8.5h18v7H3z',
  barre: 'M5 3h5.5v18H5zM13.5 3H19v18h-5.5z',
  foglia: 'M12 2.5c3.2 2 5 5.2 4.2 8.8 2-.2 3.4 1.6 2.4 3.8-1.8.3-3.2-.1-4.2-1L13 20.5h-2l-1.4-6.4c-1 .9-2.4 1.3-4.2 1-1-2.2.4-4 2.4-3.8-.8-3.6 1-6.8 4.2-8.8z',
  sakura: 'M12 1.5l2.6 4.6 5.1-1.2-.6 5.3 4.4 2.9-4.4 2.9.6 5.3-5.1-1.2L12 22.5l-2.6-4.6-5.1 1.2.6-5.3L0.5 12.9l4.4-2.9-.6-5.3 5.1 1.2z',
  tre: 'M2 3h20v4H2zM2 10h20v4H2zM2 17h20v4H2z',
  stella: 'M12 1.5l2.9 7.2 7.6.5-5.8 5 1.9 7.5L12 17.4l-6.6 4.3 1.9-7.5-5.8-5 7.6-.5z',
  aquila: 'M12 4c1 0 1.7.8 1.7 1.8l.1 1.4 6.7-2.6-1.6 4.2 3 .8-3.6 2.4 1.2 3.5-3.8-1.2-1.7 3.2h-2l-1.7-3.2-3.8 1.2 1.2-3.5-3.6-2.4 3-.8-1.6-4.2 6.7 2.6.1-1.4C10.3 4.8 11 4 12 4z',
};

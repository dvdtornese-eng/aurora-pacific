// Le icone dei pulsanti del menu (4/12): disegnate qui come SVG a un solo colore e scritte in src/menu/icone.css come
// maschere (mask-image) incluse nel foglio di stile: nessuna richiesta in più, e prendono il colore del testo.
//   node strumenti/crea-icone.mjs        (scrive src/menu/icone.css)
import { writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const stella = (R, r, cx, cy) => Array.from({ length: 10 }, (_, k) => {
  const a = -Math.PI / 2 + k * Math.PI / 5, q = k % 2 ? r : R;
  return `${(cx + Math.cos(a) * q).toFixed(2)},${(cy + Math.sin(a) * q).toFixed(2)}`;
}).join(' ');
const tratto = 'fill="none" stroke="black" stroke-linecap="round" stroke-linejoin="round"';
const pala = '<path d="M12 1.5c1.9 3.4 1.9 6.6 0 8.6-1.9-2-1.9-5.2 0-8.6zM12 22.5c-1.9-3.4-1.9-6.6 0-8.6 1.9 2 1.9 5.2 0 8.6z"/>';
const ICONE = {
  // due eliche incrociate, come sul modello del menu
  elica: `<g transform="rotate(45 12 12)">${pala}</g><g transform="rotate(-45 12 12)">${pala}</g><circle cx="12" cy="12" r="2.4"/>`,
  riprendi: '<path d="M7 4l13 8-13 8z"/>',
  rivedi: `<path d="M5.2 12a7 7 0 1 0 2.3-5.2" ${tratto} stroke-width="2.4"/><path d="M4 3.6v5.2h5.2" ${tratto} stroke-width="2.4"/>`,
  briefing: `<rect x="5" y="4.5" width="14" height="17" rx="1.6" ${tratto} stroke-width="2.2"/><path d="M9 4.5V3h6v1.5M8.5 11h7M8.5 14.5h7M8.5 18h4.5" ${tratto} stroke-width="2"/>`,
  comandi: '<circle cx="12" cy="6" r="3.4"/><path d="M12 9v6.5" stroke="black" stroke-width="2.6"/><rect x="4.5" y="15" width="15" height="5.5" rx="1.8"/>',
  opzioni: `<circle cx="12" cy="12" r="3" ${tratto} stroke-width="2.2"/><circle cx="12" cy="12" r="6.6" ${tratto} stroke-width="2.4"/><path d="M12 2.4v3M12 18.6v3M2.4 12h3M18.6 12h3M5.2 5.2l2.1 2.1M16.7 16.7l2.1 2.1M18.8 5.2l-2.1 2.1M7.3 16.7l-2.1 2.1" ${tratto} stroke-width="2.8"/>`,
  crediti: `<polygon points="${stella(10.4, 4.3, 12, 12.6)}"/>`,
  esci: `<path d="M10 4.5H5v15h5" ${tratto} stroke-width="2.3"/><path d="M9 12h11M16.2 8l4 4-4 4" ${tratto} stroke-width="2.3"/>`,
  chiudi: `<path d="M5 5l14 14M19 5L5 19" ${tratto} stroke-width="3"/>`,
  // l'hangar a botte (Quonset) con la porta aperta
  hangar: `<path d="M2.5 20.5V13a9.5 8.5 0 0 1 19 0v7.5" ${tratto} stroke-width="2.3"/><path d="M1.5 20.5h21" ${tratto} stroke-width="2.3"/><path d="M8 20.5v-6h8v6" ${tratto} stroke-width="2"/>`,
  // (6/12) la campagna: la carta piegata in tre con la rotta tratteggiata e la bandierina d'arrivo
  campagna: `<path d="M2.5 5.5l6-2 7 2.5 6-2v15l-6 2-7-2.5-6 2z" ${tratto} stroke-width="2"/><path d="M5.5 17c2-1 3-3.5 5.5-3.5s3-2.5 4.5-4.5" ${tratto} stroke-width="1.8" stroke-dasharray="1.6 2.2"/><path d="M16 9.5V4.8l3 1.4-3 1.4" ${tratto} stroke-width="1.6"/>`,
  // (6/12) i trofei: la coppa con i manici e la base
  // (6/12) l'accesso a tornil.it (la campagna si gioca solo con l'account): il lucchetto col buco della chiave
  accedi: `<path d="M7.5 10.5V7.8a4.5 4.5 0 0 1 9 0v2.7" ${tratto} stroke-width="2.4"/><path fill-rule="evenodd" d="M6 10.5h12a1.5 1.5 0 0 1 1.5 1.5v7.5a1.5 1.5 0 0 1-1.5 1.5H6a1.5 1.5 0 0 1-1.5-1.5V12A1.5 1.5 0 0 1 6 10.5zM12 13.6a1.6 1.6 0 0 0-.8 3V18.5h1.6v-1.9a1.6 1.6 0 0 0-.8-3z"/>`,
  trofei: `<path d="M7 3.5h10v5.5a5 5 0 0 1-10 0z"/><path d="M7 5.5H4.2v1.6a3.4 3.4 0 0 0 3.4 3.4M17 5.5h2.8v1.6a3.4 3.4 0 0 1-3.4 3.4" ${tratto} stroke-width="1.9"/><path d="M12 14v4" stroke="black" stroke-width="2.4"/><rect x="7.5" y="18" width="9" height="3" rx="1"/>`,
};
const codifica = s => s.replace(/"/g, "'").replace(/</g, '%3C').replace(/>/g, '%3E').replace(/#/g, '%23');
let css = '/* Generato da strumenti/crea-icone.mjs: non si modifica a mano. */\n';
for (const [nome, corpo] of Object.entries(ICONE)) {
  const svg = codifica(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">${corpo}</svg>`);
  css += `:root{--ico-${nome}:url("data:image/svg+xml,${svg}")}\n`;
}
const fuori = resolve(dirname(fileURLToPath(import.meta.url)), '../src/menu/icone.css');
writeFileSync(fuori, css);
console.log('scritto', fuori, css.length, 'byte');

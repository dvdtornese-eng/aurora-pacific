// Il cielo di una scena: quanto è alto il sole (gli stessi conti del gioco, godot/cielo/sole_vero.gd) e un disegno che fa
// vedere ora, nuvole, foschia e pioggia prima di andare in volo.
const rad = g => g * Math.PI / 180, gradi = r => r * 180 / Math.PI, giro = (v, n = 360) => ((v % n) + n) % n;

/** altezza del sole sull'orizzonte, in gradi: data e ora locali, fuso in ore, latitudine e longitudine */
export function altezzaSole({ data, ora, fuso, lat, lon }) {
  const [anno, mese, giorno] = data.split('-').map(Number);
  const t = (Date.UTC(anno, mese - 1, giorno) / 86400000 + 2440587.5 + (ora - fuso) / 24 - 2451545) / 36525;
  const l = rad(giro(280.46646 + t * (36000.76983 + 0.0003032 * t))), m = rad(357.52911 + t * (35999.05029 - 0.0001537 * t));
  const e = 0.016708634 - t * (0.000042037 + 0.0000001267 * t);
  const centro = (1.914602 - t * (0.004817 + 0.000014 * t)) * Math.sin(m) + (0.019993 - 0.000101 * t) * Math.sin(2 * m) + 0.000289 * Math.sin(3 * m);
  const nodo = rad(125.04 - 1934.136 * t), apparente = l + rad(centro - 0.00569 - 0.00478 * Math.sin(nodo));
  const obliquita = rad(23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60) / 60 + 0.00256 * Math.cos(nodo));
  const declinazione = Math.asin(Math.sin(obliquita) * Math.sin(apparente)), y = Math.tan(obliquita / 2) ** 2;
  const scarto = 4 * gradi(y * Math.sin(2 * l) - 2 * e * Math.sin(m) + 4 * e * y * Math.sin(m) * Math.cos(2 * l)
    - 0.5 * y * y * Math.sin(4 * l) - 1.25 * e * e * Math.sin(2 * m));
  const angolo = rad(giro((ora - fuso) * 60 + scarto + 4 * lon, 1440) / 4 - 180), f = rad(lat);
  return gradi(Math.asin(Math.max(-1, Math.min(1, Math.sin(f) * Math.sin(declinazione) + Math.cos(f) * Math.cos(declinazione) * Math.cos(angolo)))));
}

const orologio = ora => { const m = Math.round(ora * 60); return `${String(Math.floor(m / 60)).padStart(2, '0')}:${String(m % 60).padStart(2, '0')}`; };
const morbido = (a, b, v) => { const x = Math.max(0, Math.min(1, (v - a) / (b - a))); return x * x * (3 - 2 * x); };
const punto = (x, y) => `${x.toFixed(1)},${y.toFixed(1)}`;

/** il disegno (testo SVG) e la riga che lo spiega: la curva è il sole in tutta la giornata, il disco è l'ora scelta */
export function disegnoCielo(a) {
  const h = altezzaSole(a), x = ora => 10 + ora / 24 * 300, y = alto => 96 - Math.max(alto, -12) * 0.9;
  const livello = a.livello ?? 0, coperto = Math.min(1, 0.3 + 0.25 * Math.min(livello, 1) + 0.2 * Math.max(livello - 1, 0) + 0.2 * morbido(1.35, 2, livello));
  const fondo = h < -6 ? '#0b1530' : h < 6 ? '#b8683c' : h < 20 ? '#6f9cd0' : '#3f86d6';
  const curva = Array.from({ length: 49 }, (_, i) => punto(x(i / 2), y(altezzaSole({ ...a, ora: i / 2 })))).join(' ');
  const nuvole = Array.from({ length: Math.round(coperto * 14) }, (_, i) =>
    `<ellipse cx="${(i * 89) % 320}" cy="${14 + (i * 37) % 52}" rx="30" ry="10" fill="${livello >= 2 ? '#4a5260' : '#e8edf2'}" opacity="${(0.25 + coperto * 0.55).toFixed(2)}"/>`).join('');
  const pioggia = livello >= 1.8 ? Array.from({ length: 30 }, (_, i) => `<line x1="${(i * 47) % 320}" y1="${30 + (i * 23) % 50}" x2="${(i * 47) % 320 - 5}" y2="${42 + (i * 23) % 50}" stroke="#cfe0f0" opacity=".6"/>`).join('') : '';
  const svg = `<svg viewBox="0 0 320 112" width="100%" role="img" aria-label="Il cielo della scena">`
    + `<rect width="320" height="96" fill="${fondo}"/>`
    + `<polyline points="${curva}" fill="none" stroke="#fff" stroke-opacity=".45" stroke-dasharray="3 3"/>`
    + `<circle cx="${x(a.ora).toFixed(1)}" cy="${y(h).toFixed(1)}" r="8" fill="${h < 6 ? '#ff9a4a' : '#ffe27a'}"/>`
    + nuvole + pioggia
    + `<rect y="${96 - 34}" width="320" height="34" fill="#dfe6ec" opacity="${Math.min(1, a.foschia ?? 0).toFixed(2)}"/>`
    + `<rect y="96" width="320" height="16" fill="${h < -6 ? '#07101f' : '#14506e'}"/></svg>`;
  return { svg, riga: `${orologio(a.ora)} · ${h > 0 ? `sole a ${Math.round(h)}° sopra l’orizzonte` : 'sole sotto l’orizzonte: notte'}` };
}

// Ciò che «Salva» tiene di una scena del gioco: le sole differenze dall'originale. Così quello che qualcun altro aggiunge o
// migliora dopo continua ad arrivare. Il gioco le rimette sopra con la stessa regola (godot/avvio/scene_salvate.gd).
const tabella = v => !!v && typeof v === 'object' && !Array.isArray(v);
const conId = v => Array.isArray(v) && v.every(x => tabella(x) && typeof x.id === 'string') && new Set(v.map(x => x.id)).size === v.length;
const uguali = (a, b) => JSON.stringify(a) === JSON.stringify(b);

/** undefined se non è cambiato niente */
export function differenze(a, b) {
  if (uguali(a, b)) return undefined;
  if (conId(a) && conId(b)) {
    const prima = new Map(a.map(x => [x.id, x])), ora = new Set(b.map(x => x.id)), per = {}, nuovi = [];
    for (const x of b) {
      if (!prima.has(x.id)) nuovi.push(x);
      else { const d = differenze(prima.get(x.id), x); if (d !== undefined) per[x.id] = d; }
    }
    return { '§id': { per, nuovi, via: a.filter(x => !ora.has(x.id)).map(x => x.id) } };
  }
  if (tabella(a) && tabella(b)) {
    const r = {}, via = Object.keys(a).filter(k => !(k in b));
    for (const k in b) { const d = k in a ? differenze(a[k], b[k]) : b[k]; if (d !== undefined) r[k] = d; }
    if (via.length) r['§via'] = via;
    return r;
  }
  return b;
}

export function applica(a, c) {
  if (!tabella(c)) return c;
  if (c['§id']) {
    const { per, nuovi, via } = c['§id'], sue = Array.isArray(a) ? a : [], ci = new Set(sue.map(x => x.id));
    return [...sue.filter(x => !via.includes(x.id)).map(x => x.id in per ? applica(x, per[x.id]) : x), ...nuovi.filter(n => !ci.has(n.id))];
  }
  if (!tabella(a)) return c;
  const r = { ...a };
  for (const k in c) if (k !== '§via') r[k] = applica(a[k], c[k]);
  for (const k of c['§via'] || []) delete r[k];
  return r;
}

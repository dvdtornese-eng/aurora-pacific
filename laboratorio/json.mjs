// Riscrive un file JSON cambiando solo ciò che è cambiato: il resto resta com'era scritto a mano (spazi, righe, «1.0»).

/** legge il testo tenendo per ogni valore dove comincia e finisce */
export function analizza(t) {
  let i = 0;
  const salta = () => { while (i < t.length && /[\s,:]/.test(t[i])) i++; };
  const stringa = () => { const da = i++; while (t[i] !== '"') i += t[i] === '\\' ? 2 : 1; i++; return JSON.parse(t.slice(da, i)); };
  const valore = () => {
    salta();
    const n = { i, j: 0, val: null, figli: null };
    if (t[i] === '{' || t[i] === '[') {
      const oggetto = t[i] === '{';
      n.val = oggetto ? {} : [];
      n.figli = [];
      i++;
      for (salta(); t[i] !== '}' && t[i] !== ']'; salta()) {
        const chiave = oggetto ? stringa() : n.figli.length;
        const f = valore();
        n.val[chiave] = f.val;
        n.figli.push([chiave, f]);
      }
      i++;
    } else if (t[i] === '"') n.val = stringa();
    else {
      const da = i;
      while (i < t.length && !/[\s,\]}]/.test(t[i])) i++;
      n.val = JSON.parse(t.slice(da, i));
    }
    n.j = i;
    return n;
  };
  return valore();
}

export function uguale(a, b) {
  if (a === b) return true;
  if (!a || !b || typeof a !== 'object' || typeof b !== 'object' || Array.isArray(a) !== Array.isArray(b)) return false;
  const k = Object.keys(a);
  return k.length === Object.keys(b).length && k.every(x => x in b && uguale(a[x], b[x]));
}

/** un valore nuovo, scritto come nel progetto: su una riga se ci sta */
export function stampa(v, rientro = '', larga = 180) {
  const una = riga(v);
  if (!v || typeof v !== 'object' || rientro.length + una.length <= larga) return una;
  const dentro = rientro + '  ';
  const voci = Array.isArray(v)
    ? v.map(x => dentro + stampa(x, dentro, larga))
    : Object.entries(v).map(([k, x]) => `${dentro}${JSON.stringify(k)}: ${stampa(x, dentro, larga)}`);
  const [a, z] = Array.isArray(v) ? ['[', ']'] : ['{', '}'];
  return `${a}\n${voci.join(',\n')}\n${rientro}${z}`;
}

function riga(v) {
  if (Array.isArray(v)) return `[${v.map(riga).join(', ')}]`;
  if (v && typeof v === 'object') return `{${Object.entries(v).map(([k, x]) => `${JSON.stringify(k)}: ${riga(x)}`).join(', ')}}`;
  return JSON.stringify(v);
}

/** il testo originale con dentro i valori di `nuovo` */
export function riscrivi(testo, nuovo) {
  const radice = analizza(testo);
  const rientroDi = i => /^[ \t]*/.exec(testo.slice(testo.lastIndexOf('\n', i) + 1, i))[0];
  const rifai = (n, v) => {
    if (uguale(n.val, v)) return testo.slice(n.i, n.j);
    const stessi = n.figli && v && typeof v === 'object' && Array.isArray(n.val) === Array.isArray(v)
      && n.figli.length === Object.keys(v).length && n.figli.every(([k]) => Object.hasOwn(v, k));
    if (stessi) {
      let fuori = '', da = n.i;
      for (const [k, f] of n.figli) { fuori += testo.slice(da, f.i) + rifai(f, v[k]); da = f.j; }
      return fuori + testo.slice(da, n.j);
    }
    if (!n.figli || !v || typeof v !== 'object') return stampa(v, rientroDi(n.i));
    // voci aggiunte o tolte: chi resta uguale tiene il suo testo
    const fuoriRiga = testo.slice(n.i, n.j).includes('\n');
    const dentro = rientroDi(n.i) + '  ';
    const scrivi = (x, vecchio) => vecchio ? rifai(vecchio, x) : stampa(x, dentro);
    let voci;
    if (Array.isArray(v)) {
      const liberi = n.figli.map(([, f]) => f);
      const prendi = x => {
        let k = liberi.findIndex(f => uguale(f.val, x));
        if (k < 0 && x && x.id !== undefined) k = liberi.findIndex(f => f.val && f.val.id === x.id);
        return k < 0 ? null : liberi.splice(k, 1)[0];
      };
      voci = v.map(x => scrivi(x, prendi(x)));
    } else {
      const prima = new Map(n.figli);
      voci = Object.entries(v).map(([k, x]) => `${JSON.stringify(k)}: ${scrivi(x, prima.get(k))}`);
    }
    const [a, z] = Array.isArray(v) ? ['[', ']'] : ['{', '}'];
    if (!fuoriRiga) return `${a}${voci.join(', ')}${z}`;
    return `${a}\n${voci.map(x => dentro + x).join(',\n')}\n${rientroDi(n.i)}${z}`;
  };
  return testo.slice(0, radice.i) + rifai(radice, nuovo) + testo.slice(radice.j);
}

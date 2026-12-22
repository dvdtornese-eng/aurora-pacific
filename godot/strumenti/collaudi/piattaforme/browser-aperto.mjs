// La pagina aperta in un browser normale, con la scheda grafica vera: niente safaridriver, niente permessi da accendere nel Mac.
// È la pagina che chiede al server di prova che cosa fare e gli rimanda la risposta. Si usa da prova-browser.mjs con --motore aperto:
//   mac: Safari di questo Mac.   iphone, ipad: Safari nel simulatore di Xcode, se c'è.
import { execFileSync, spawnSync } from 'node:child_process';

const pausa = (ms) => new Promise((f) => { setTimeout(f, ms); });

/** Dentro la pagina: chiede un ordine alla volta, lo esegue, manda la risposta. */
export function ubbidisci() {
  const chiave = Math.random().toString(36).slice(2);
  const giro = async () => {
    try {
      const r = await fetch(`/__ordine?chi=${chiave}`, { cache: 'no-store' });
      if (r.status === 200) {
        const { n, f } = await r.json();
        let esito;
        try { esito = { bene: await new Function(`return (${f})()`)() }; } catch (e) { esito = { male: String(e?.message || e) }; }
        await fetch(`/__risposta?n=${n}`, { method: 'POST', body: JSON.stringify(esito) });
      }
    } catch { /* il server ha finito */ }
    setTimeout(giro, 200);
  };
  giro();
}

/** Dalla parte del server: la coda degli ordini. `rispondi` dice se la richiesta era sua. */
export function posta() {
  const coda = [], attese = new Map();
  let n = 0;
  const p = {
    chi: '', cambi: 0,
    rispondi(q, r, u) {
      if (u.pathname === '/__ordine') {
        if (u.searchParams.get('chi') !== p.chi) { p.chi = u.searchParams.get('chi'); p.cambi++; }
        const o = coda.shift();
        r.writeHead(o ? 200 : 204, { 'content-type': 'application/json' }); r.end(o ? JSON.stringify(o) : undefined);
        return true;
      }
      if (u.pathname !== '/__risposta') return false;
      const pezzi = [];
      q.on('data', (x) => pezzi.push(x)); q.on('end', () => {
        const a = attese.get(Number(u.searchParams.get('n'))), e = JSON.parse(Buffer.concat(pezzi).toString('utf8'));
        r.writeHead(204); r.end();
        if (a) (e.male === undefined ? a.bene(e.bene) : a.male(new Error(e.male)));
      });
      return true;
    },
    valuta(f, attesa = 120000) {
      const mio = ++n;
      return new Promise((bene, male) => {
        const sveglia = setTimeout(() => { attese.delete(mio); male(new Error('la pagina non risponde più')); }, attesa);
        const chiudi = (fa) => (x) => { clearTimeout(sveglia); attese.delete(mio); fa(x); };
        attese.set(mio, { bene: chiudi(bene), male: chiudi(male) });
        coda.push({ n: mio, f: String(f) });
      });
    },
  };
  return p;
}

/** Il dito o il mouse, finti ma dove li sente il motore. L'audio così non si sblocca: ci vuole un dito vero. */
const tocco = (x, y, dito) => `() => {
  const t = document.elementFromPoint(${x}, ${y}) || document.querySelector('canvas'), dove = { clientX: ${x}, clientY: ${y}, bubbles: true, cancelable: true, view: window };
  if (${dito}) {
    const d = new Touch({ identifier: 1, target: t, clientX: ${x}, clientY: ${y}, pageX: ${x}, pageY: ${y} });
    t.dispatchEvent(new TouchEvent('touchstart', { touches: [d], targetTouches: [d], changedTouches: [d], bubbles: true, cancelable: true }));
    setTimeout(() => t.dispatchEvent(new TouchEvent('touchend', { touches: [], targetTouches: [], changedTouches: [d], bubbles: true, cancelable: true })), 120);
  } else {
    t.dispatchEvent(new MouseEvent('mousemove', dove)); t.dispatchEvent(new MouseEvent('mousedown', { ...dove, button: 0, buttons: 1 }));
    setTimeout(() => t.dispatchEvent(new MouseEvent('mouseup', { ...dove, button: 0 })), 120);
  }
}`;

export function apriAperto(nome, server, attrezzi) {
  const mac = nome.startsWith('mac'), p = server.posta, udid = mac ? '' : attrezzi.accendi(nome.startsWith('ipad') ? 'iPad' : 'iPhone');
  const apri = (u) => {
    // `BROWSER_APERTO` serve a provare questo file dove Safari non c'è
    const [cosa, ...con] = process.env.BROWSER_APERTO ? [process.env.BROWSER_APERTO, u] : mac ? ['open', '-a', 'Safari', u] : ['xcrun', 'simctl', 'openurl', udid, u];
    const r = spawnSync(cosa, con, { encoding: 'utf8', timeout: 60000 });
    if (r.status !== 0) throw new Error(`${cosa}: ${r.stderr || r.error?.message}`);
  };
  const pagina = {
    chiusa: false, valuta: (f) => p.valuta(f), lati: () => p.valuta(() => [innerWidth, innerHeight]),
    vai: async (u) => {
      const prima = p.cambi;
      apri(u);
      for (let i = 0; p.cambi === prima; i++) { if (i > 120) throw new Error('il browser non ha aperto la pagina'); await pausa(500); }
      const mia = p.cambi;
      pagina.guardia = setInterval(() => { if (p.cambi > mia) pagina.chiusa = true; }, 500);   // la pagina è ripartita: di solito l'ha chiusa il sistema
    },
    foto: async () => {
      await p.valuta(() => { window.__spia.scatto = null; window.__spia.scatta = true; });
      for (let i = 0; i < 60; i++) { const d = await p.valuta(() => window.__spia.scatto); if (d) return attrezzi.stampa(d); await pausa(500); }
      throw new Error('il gioco non disegna più: nessun fotogramma in mezzo minuto (la finestra è coperta?)');
    },
    tocca: (x, y) => p.valuta(tocco(Math.round(x), Math.round(y), !mac)),
    pesi: () => attrezzi.pesi(),
    // la finestra resta aperta su un foglio bianco: chiuderla vorrebbe un permesso
    chiudi: async () => { clearInterval(pagina.guardia); await p.valuta(() => { setTimeout(() => location.replace('about:blank'), 300); }, 5000); },
  };
  return pagina;
}

/** Che Mac è: i numeri valgono solo per questo. */
export function macchina() {
  const di = (...a) => { try { return execFileSync(a[0], a.slice(1), { encoding: 'utf8', stdio: 'pipe' }).trim(); } catch { return '?'; } };
  return `${di('sysctl', '-n', 'machdep.cpu.brand_string')}, macOS ${di('sw_vers', '-productVersion')}, Safari ${di('defaults', 'read', '/Applications/Safari.app/Contents/Info', 'CFBundleShortVersionString')}`;
}

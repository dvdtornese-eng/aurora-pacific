// Aurora Squadron: Pacific 1942 — la navigazione dei menu con tastiera e gamepad (4/12).
// Davide: «ovviamente prevede anche navigabilità all'interno del menu». Come sulle console:
//   - frecce o WASD, croce o stick sinistro del gamepad: la scelta passa alla voce più vicina in quella direzione.
//     Si guarda dove stanno le voci sullo schermo, così vale uguale in tutte le disposizioni del menu
//   - Invio o A preme la voce scelta (una casella si spunta, un elenco passa al valore dopo); Esc o B torna indietro
//     (chiude il foglio; in pausa riprende il volo); START del gamepad parte o riprende
//   - su cursori ed elenchi destra e sinistra cambiano il valore; Q/E o LB/RB cambiano linguetta nei fogli
//   - lo stick destro scorre i fogli lunghi; tenendo una direzione la scelta si ripete
//   - la voce scelta si illumina solo mentre si naviga così (classe .naviga su <html>): col mouse o col dito sparisce,
//     e in basso compare la guida coi tasti
// In volo non fa niente, tranne START del gamepad che mette in pausa. Niente di qui entra nella simulazione.

const DIREZIONI = {
  ArrowUp: 'su', KeyW: 'su', ArrowDown: 'giu', KeyS: 'giu',
  ArrowLeft: 'sx', KeyA: 'sx', ArrowRight: 'dx', KeyD: 'dx',
};
// le voci che si possono scegliere (i collegamenti dei crediti no: sono dentro il testo, e su e giù lo scorrono)
const VOCI = 'button, a[href], input, select, [tabindex="0"]';
const VALORE = 'select, input[type=range]';
const radiceHtml = document.documentElement;

// i tasti dei suggerimenti in basso
const kbd = t => `<kbd>${t}</kbd>`;
const tondo = (t, c) => `<kbd class="tondo-${c}">${t}</kbd>`;

/**
 * strato()   → { radice, foglio, linguette, guida }: dove si naviga adesso (il foglio aperto o il menu) e dove sta la
 *              guida coi tasti (in fondo al foglio, o sotto i pulsanti del menu)
 * base()     → la voce da scegliere quando non ce n'è una (FLY, RESUME, la prima del foglio)
 * linguetta(verso), chiudi()          → cambiano linguetta e chiudono il foglio (menu.js)
 * modo()     → 'menu' | 'volo' | 'pausa' | 'fine'
 * start(), indietro(), padUsato()     → START, B senza foglio, primo uso del gamepad (main.js)
 */
export function creaNavigazione({ strato, base, linguetta, chiudi, modo, start, indietro, padUsato }) {
  const guida = document.getElementById('guida');
  let dispositivo = 'tasti';     // 'tasti' | 'pad': cosa dice la guida in basso
  let sottoMouse = null;         // l'ultima voce sotto il mouse: la navigazione riparte da lì

  const attiva = () => modo() !== 'volo';
  function visibile(el) {
    if (el.disabled || el.closest('[hidden], .crediti')) return false;
    if (!el.getClientRects().length) return false;
    return getComputedStyle(el).visibility !== 'hidden';
  }
  function voci() {
    const { radice } = strato();
    return [...radice.querySelectorAll(VOCI)].filter(visibile);
  }
  // la voce scelta adesso, se sta nello strato in uso
  function attuale() {
    const el = document.activeElement;
    if (!el || el === document.body) return null;
    const { radice } = strato();
    return radice.contains(el) && el.matches(VOCI) && visibile(el) ? el : null;
  }

  // ---- scegliere una voce: fuoco, luce, e il contenitore che scorre la porta in vista ----
  function scegli(el) {
    if (!el) return;
    radiceHtml.classList.add('naviga');
    el.focus({ preventScroll: true });
    inVista(el);
    aggiornaGuida();
  }
  // solo i due contenitori che scorrono (il testo dei fogli, la colonna dei pulsanti sul telefono): scrollIntoView
  // sposterebbe anche il pannello fisso del menu, che ha overflow:hidden
  function inVista(el) {
    const c = el.closest('.corpo-foglio, .comandi-m');
    if (!c || c.scrollHeight <= c.clientHeight + 1) return;
    const r = el.getBoundingClientRect(), q = c.getBoundingClientRect(), m = 10;
    if (r.top < q.top + m) c.scrollTop -= q.top + m - r.top;
    else if (r.bottom > q.bottom - m) c.scrollTop += r.bottom - (q.bottom - m);
  }

  // ---- la voce più vicina in una direzione ----
  // la distanza lungo la direzione (da bordo a bordo) più tre volte lo scarto di traverso (zero se le due voci si
  // sovrappongono): così si va prima alla voce proprio sotto (o accanto), poi a quella un po' di lato
  function punteggio(a, b, dir) {
    const acx = (a.left + a.right) / 2, acy = (a.top + a.bottom) / 2;
    const bcx = (b.left + b.right) / 2, bcy = (b.top + b.bottom) / 2;
    let lungo, trav, centro;
    if (dir === 'su' || dir === 'giu') {
      const v = dir === 'giu' ? 1 : -1;
      if ((bcy - acy) * v <= 2) return Infinity;
      lungo = Math.max(0, v > 0 ? b.top - a.bottom : a.top - b.bottom);
      trav = Math.max(0, b.left - a.right, a.left - b.right);
      centro = Math.abs(bcx - acx);
    } else {
      const v = dir === 'dx' ? 1 : -1;
      if ((bcx - acx) * v <= 2) return Infinity;
      lungo = Math.max(0, v > 0 ? b.left - a.right : a.left - b.right);
      trav = Math.max(0, b.top - a.bottom, a.top - b.bottom);
      centro = Math.abs(bcy - acy);
    }
    return lungo + trav * 3 + centro * 0.05;
  }
  function muovi(dir) {
    const lista = voci();
    const da = attuale();
    if (!da) { scegli(partenza(lista)); return; }
    const a = da.getBoundingClientRect();
    let meglio = null, punti = Infinity;
    for (const el of lista) {
      if (el === da) continue;
      const p = punteggio(a, el.getBoundingClientRect(), dir);
      if (p < punti) { punti = p; meglio = el; }
    }
    if (meglio) scegli(meglio);
    else if (dir === 'su' || dir === 'giu') scorri(dir === 'giu' ? 90 : -90);
  }
  // da dove si parte: la voce sotto il mouse se è nello strato, se no quella di base
  function partenza(lista = voci()) {
    if (sottoMouse && lista.includes(sottoMouse)) return sottoMouse;
    const b = base();
    return b && lista.includes(b) ? b : lista[0];
  }
  // il testo del foglio scorre (briefing e crediti lunghi, la colonna dei pulsanti sul telefono)
  function scorri(dy) {
    const { radice, foglio } = strato();
    const c = foglio ? radice.querySelector('.corpo-foglio') : null;
    if (c) c.scrollTop += dy;
  }

  // ---- cambiare il valore di un elenco o di un cursore ----
  function passaValore(el, verso, giro) {
    if (el.matches('select')) {
      const n = el.options.length;
      let i = el.selectedIndex + verso;
      i = giro ? (i + n) % n : Math.max(0, Math.min(n - 1, i));
      if (i === el.selectedIndex) return;
      el.selectedIndex = i;
    } else {
      const prima = el.value;
      if (verso > 0) el.stepUp(); else el.stepDown();
      if (el.value === prima) return;
    }
    el.dispatchEvent(new Event('input', { bubbles: true }));
    el.dispatchEvent(new Event('change', { bubbles: true }));
  }
  // premere la voce: un elenco passa al valore dopo (e ricomincia), un cursore resta (si cambia con destra e sinistra)
  function premi(el) {
    if (el.matches('select')) passaValore(el, 1, true);
    else if (el.matches('input[type=range]')) return;
    else el.click();
  }
  function direzione(dir) {
    const el = attuale();
    if (el && (dir === 'sx' || dir === 'dx') && el.matches(VALORE)) passaValore(el, dir === 'dx' ? 1 : -1, false);
    else muovi(dir);
  }

  // ---- tastiera (prima degli altri: in fase di cattura, prima del foglio di menu.js e dei tasti di main.js) ----
  window.addEventListener('keydown', e => {
    if (!attiva() || e.ctrlKey || e.metaKey || e.altKey) return;
    // (6/12) nelle caselle di testo (il profilo del pilota) lettere, Invio e frecce laterali servono a scrivere: passano
    // alla casella; su e giù spostano la scelta come sempre
    if (e.target?.matches?.('input[type=text], textarea') && e.code !== 'ArrowUp' && e.code !== 'ArrowDown') return;
    const dir = DIREZIONI[e.code];
    const ferma = () => { e.preventDefault(); e.stopImmediatePropagation(); };
    if (dir) {
      dispositivo = 'tasti';
      direzione(dir);
      ferma(); return;
    }
    const el = attuale();
    // Invio su caselle, elenchi e schede apribili: da solo il browser non le preme (e main.js partirebbe in volo)
    if ((e.code === 'Enter' || e.code === 'NumpadEnter') && el && el.matches('select, input, [role=button]')) {
      premi(el); ferma(); return;
    }
    if ((e.code === 'KeyQ' || e.code === 'KeyE') && strato().linguette) {
      dispositivo = 'tasti';
      linguetta(e.code === 'KeyE' ? 1 : -1);
      ferma();
    }
  }, true);

  // ---- mouse e dito: la luce si spegne (resta il passaggio del mouse di sempre) ----
  const spegni = () => { if (radiceHtml.classList.contains('naviga')) { radiceHtml.classList.remove('naviga'); aggiornaGuida(); } };
  window.addEventListener('pointerdown', spegni, true);
  window.addEventListener('pointermove', e => {
    if (e.pointerType === 'mouse' && Math.abs(e.movementX) + Math.abs(e.movementY) > 2) spegni();
  }, true);
  window.addEventListener('pointerover', e => {
    if (e.pointerType !== 'mouse') return;
    const v = e.target.closest?.(VOCI);
    if (v) sottoMouse = v;
  });

  // ---- gamepad: si legge a ogni fotogramma (main.js), anche in volo, così un tasto tenuto non vale come nuovo ----
  let prima = {}, ripeti = 0;
  function pad(dt) {
    const pads = navigator.getGamepads ? navigator.getGamepads() : [];
    let gp = null;
    for (const p of pads) if (p && p.connected) { gp = p; break; }
    if (!gp) { prima = {}; return; }
    const b = i => !!(gp.buttons[i] && (gp.buttons[i].pressed || gp.buttons[i].value > 0.5));
    const ax = gp.axes[0] || 0, ay = gp.axes[1] || 0;
    // la croce prima; poi lo stick, sull'asse più spinto
    let dir = b(12) ? 'su' : b(13) ? 'giu' : b(14) ? 'sx' : b(15) ? 'dx' : null;
    if (!dir && Math.max(Math.abs(ax), Math.abs(ay)) > 0.55) dir = Math.abs(ax) > Math.abs(ay) ? (ax > 0 ? 'dx' : 'sx') : (ay > 0 ? 'giu' : 'su');
    const ora = { A: b(0), B: b(1), LB: b(4), RB: b(5), START: b(9), dir };
    // «nuovo» confronta con il fotogramma prima: va letto PRIMA di sovrascrivere «prima»
    const precedente = prima;
    const nuovo = k => ora[k] && !precedente[k];
    prima = ora;
    if (!attiva()) {
      if (nuovo('START')) start();
      return;
    }
    const scosso = (dir && dir !== precedente.dir) || nuovo('A') || nuovo('B') || nuovo('LB') || nuovo('RB') || nuovo('START');
    if (scosso && dispositivo !== 'pad') { dispositivo = 'pad'; padUsato(); }
    // una direzione: subito, poi ripetuta finché si tiene (prima un attimo di attesa, come sulle console)
    if (dir) {
      if (dir !== precedente.dir) { direzione(dir); ripeti = 0.38; }
      else if ((ripeti -= dt) <= 0) { direzione(dir); ripeti = 0.11; }
    }
    if (nuovo('A')) {
      const el = attuale();
      if (el) { radiceHtml.classList.add('naviga'); premi(el); }
      else { const p = partenza(); scegli(p); if (p) premi(p); }
    }
    if (nuovo('B')) { if (strato().foglio) chiudi(); else indietro(); }
    if (strato().linguette && (nuovo('LB') || nuovo('RB'))) linguetta(nuovo('RB') ? 1 : -1);
    if (nuovo('START')) { if (strato().foglio) chiudi(); else start(); }
    // lo stick destro scorre il testo del foglio
    const sy = gp.axes[3] || 0;
    if (Math.abs(sy) > 0.2 && strato().foglio) scorri(sy * 900 * dt);
    if (scosso) aggiornaGuida();
  }

  // ---- la guida in basso: i tasti che servono adesso ----
  let guidaPrima = '';
  function aggiornaGuida() {
    if (!guida) return;
    const { foglio, linguette, guida: dove } = strato();
    if (dove && guida.parentNode !== dove) dove.append(guida);
    const m = modo(), el = attuale();
    const valore = el && el.matches(VALORE);
    let h = '';
    if (dispositivo === 'pad') {
      h += `<span>${tondo('A', 'a')} SELECT</span>`;
      if (valore) h += `<span>${kbd('◀')}${kbd('▶')} CHANGE</span>`;
      if (foglio) h += `<span>${tondo('B', 'b')} CLOSE</span>`;
      // in pausa B e START fanno la stessa cosa: un solo suggerimento, così la guida sta su una riga
      else if (m === 'pausa') h += `<span>${tondo('B', 'b')}${kbd('START')} RESUME</span>`;
      else h += `<span>${kbd('START')} FLY</span>`;
      if (linguette) h += `<span>${kbd('LB')}${kbd('RB')} TABS</span>`;
    } else {
      h += `<span>${kbd('↑')}${kbd('↓')}${kbd('←')}${kbd('→')} MOVE</span><span>${kbd('ENTER')} SELECT</span>`;
      if (valore) h += `<span>${kbd('←')}${kbd('→')} CHANGE</span>`;
      if (foglio) h += `<span>${kbd('ESC')} CLOSE</span>`;
      else if (m === 'pausa') h += `<span>${kbd('ESC')} RESUME</span>`;
      if (linguette) h += `<span>${kbd('Q')}${kbd('E')} TABS</span>`;
    }
    if (h !== guidaPrima) { guida.innerHTML = h; guidaPrima = h; }
  }

  // il menu cambia (pausa, fine volo, foglio aperto o chiuso): chi naviga coi tasti ritrova subito una voce accesa
  function entra() {
    aggiornaGuida();
    if (!radiceHtml.classList.contains('naviga') || !attiva()) return;
    requestAnimationFrame(() => { if (!attuale()) scegli(partenza()); else aggiornaGuida(); });
  }
  const naviga = () => radiceHtml.classList.contains('naviga');

  return { pad, entra, scegli, naviga, aggiornaGuida };
}

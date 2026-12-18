// Misura del testo a schermo, uguale per tutte le lingue (18/12). La usano prova-lingua-layout.mjs (nella build) e
// prova-lingua-browser.mjs (le foto). Ogni riga di testo visibile della pagina viene controllata:
//   FUORI        la riga esce dallo schermo e non c'è un riquadro che scorra per arrivarci
//   TAGLIATO     la riga esce da un riquadro che la taglia (overflow nascosto, puntini di sospensione compresi)
//   SOVRAPPOSTO  due righe di elementi diversi si coprono a vicenda
// Le righe coperte da un altro elemento (il menu sotto a un foglio aperto) non contano: non si vedono.
// La funzione `misuraPagina` gira DENTRO il browser (page.evaluate): niente import, niente variabili fuori.
export function misuraPagina() {
  const W = innerWidth, H = innerHeight;
  const stile = document.createElement('style');
  stile.textContent = '*{pointer-events:auto!important}';   // la HUD ha pointer-events:none: senza questo elementFromPoint non la vede
  document.head.append(stile);
  const tagli = v => v === 'hidden' || v === 'clip';
  const scorre = v => v === 'auto' || v === 'scroll';
  const cammino = el => {
    const p = [];
    for (let e = el; e && e !== document.body && e.parentElement; e = e.parentElement) {
      p.unshift(e.tagName.toLowerCase() + (e.id ? '#' + e.id : '') + ':' + [...e.parentElement.children].indexOf(e));
    }
    return p.slice(-5).join('>');
  };
  const doc = document.scrollingElement;
  const corpoBlocca = ['hidden', 'clip'].includes(getComputedStyle(document.body).overflowY) || ['hidden', 'clip'].includes(getComputedStyle(document.documentElement).overflowY);
  const paginaScorre = !corpoBlocca && doc.scrollHeight > doc.clientHeight + 1;
  const risultati = new Map();
  const segna = (tipo, k, v) => { const id = tipo + '|' + k; if (!risultati.has(id)) risultati.set(id, { tipo, k, v }); };
  const righe = [];
  const w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let n = w.nextNode(); n; n = w.nextNode()) {
    const testo = n.nodeValue.replace(/\s+/g, ' ').trim();
    if (!testo) continue;
    const el = n.parentElement; if (!el || /^(SCRIPT|STYLE|NOSCRIPT|TITLE)$/.test(el.tagName)) continue;
    if (el.checkVisibility ? !el.checkVisibility({ checkOpacity: true, checkVisibilityCSS: true }) : getComputedStyle(el).display === 'none') continue;
    if (el.closest('[hidden], [aria-hidden=true], .sr')) continue;
    let nascosto = false;
    for (let a = el; a && a !== document.documentElement; a = a.parentElement) { const cs = getComputedStyle(a); if (+cs.opacity < 0.05 || cs.visibility === 'hidden') { nascosto = true; break; } }
    if (nascosto) continue;
    const r = document.createRange(); r.selectNodeContents(n);
    const rett = [...r.getClientRects()].filter(q => q.width > 1.5 && q.height > 3);
    if (!rett.length) continue;
    const k = cammino(el);
    for (const q of rett) {
      const cx = q.left + q.width / 2, cy = q.top + q.height / 2;
      const dentroSchermo = cx >= 0 && cx <= W && cy >= 0 && cy <= H;
      if (dentroSchermo) {
        const h = document.elementFromPoint(cx, cy);
        if (!h || !(el.contains(h) || h.contains(el))) continue;   // coperta da un altro elemento: non si vede
      }
      // 1. i riquadri che tagliano o scorrono, dal più vicino al più lontano
      let fineX = false, fineY = false, fisso = false, tX = false, tY = false;
      for (let a = el; a && a !== document.documentElement; a = a.parentElement) {
        const cs = getComputedStyle(a);
        if (cs.position === 'fixed') fisso = true;
        const x0 = a.getBoundingClientRect().left + a.clientLeft, y0 = a.getBoundingClientRect().top + a.clientTop;
        if (!fineX) { if (scorre(cs.overflowX)) fineX = true; else if (tagli(cs.overflowX) && (q.right > x0 + a.clientWidth + 1.5 || q.left < x0 - 1.5)) tX = true; }
        if (!fineY) { if (scorre(cs.overflowY)) fineY = true; else if (tagli(cs.overflowY) && (q.bottom > y0 + a.clientHeight + 1.5 || q.top < y0 - 1.5)) tY = true; }
      }
      if (tX || tY) segna('TAGLIATO', k, testo.slice(0, 40));
      // 2. lo schermo
      const fuoriX = !fineX && (q.right > W + 1 || q.left < -1);
      const fuoriY = !fineY && (q.bottom > H + 1 || q.top < -1) && (fisso || !paginaScorre);
      if (fuoriX || fuoriY) segna('FUORI', k, testo.slice(0, 40));
      if (dentroSchermo) righe.push({ el, k, q, v: testo.slice(0, 40) });
    }
  }
  // 3. righe che si coprono (elementi diversi, almeno 2 px in tutte e due le direzioni)
  for (let i = 0; i < righe.length; i++) for (let j = i + 1; j < righe.length; j++) {
    const a = righe[i], b = righe[j]; if (a.el === b.el) continue;
    const dx = Math.min(a.q.right, b.q.right) - Math.max(a.q.left, b.q.left), dy = Math.min(a.q.bottom, b.q.bottom) - Math.max(a.q.top, b.q.top);
    if (dx > 2 && dy > 2) segna('SOVRAPPOSTO', a.k + ' × ' + b.k, a.v + ' × ' + b.v);
  }
  stile.remove();
  return [...risultati.values()];
}

// Le pagine del menu da aprire (window.__volo.menu.apri), con una scheda o una missione dove serve.
export const PAGINE = [['menu', null], ['opzioni', { scheda: 'volo' }], ['opzioni', { scheda: 'lingua' }], ['opzioni', { scheda: 'comandi' }], ['opzioni', { scheda: 'video' }], ['opzioni', { scheda: 'audio' }],
  ['comandi', null], ['hangar', null], ['pilota', null], ['crediti', null], ['scuola', null], ['sopravvivenza', null], ['campagna', null], ['fronte', null], ['carico', {}],
  ['missione', { id: 'convoy' }], ['missione', { id: 'scramble' }], ['missione', { id: 'op10final' }], ['missione', { id: 'op3final' }], ['missione', { id: 'op5m3' }], ['missione', { id: 'op2m7' }], ['lascia', null], ['accedi', null]];
export const nomePagina = ([pag, o]) => `${pag}${o?.scheda ? ':' + o.scheda : ''}${o?.id ? ':' + o.id : ''}`;

// In volo si accende tutto ciò che di solito è spento, con le frasi più lunghe che il gioco scrive, e si misura: è il caso peggiore.
export function accendiHud() {
  const q = id => document.getElementById(id);
  for (const id of ['carico', 'carburante']) { const e = q(id); if (e) e.hidden = false; }
  document.querySelectorAll('.tasto').forEach(e => { e.hidden = false; });
  const rt = q('rtb'); if (rt) { rt.className = ''; rt.firstChild.textContent = 'OUT OF AMMO'; rt.lastChild.textContent = 'LAND AT BASE TO REARM AND REFUEL · 12.3 KM'; rt.hidden = false; }
  const ms = q('messaggio'); if (ms) { ms.textContent = 'LOOK BACK'; ms.hidden = false; }
}

// Una frase vista senza traduzione: è davvero inglese rimasto, o un nome proprio, una sigla, un numero romano? (euristica per la prova)
// Inglese rimasto = almeno due parole comuni inglesi («the», «you», «to»…), oppure una scritta tutta maiuscola fatta di parole inglesi.
const PAROLE = new Set('the and to of you your with is are from this that not it be will can must have has was were or if our they we my their when where what how why who first last next more less each every than then them land fly flight mission missions score points time best show hide start stop pause quit exit play replay sign login account password pilot plane planes ship ships enemy enemies base wave waves life lives sink sunk shot crash crashed shoot target targets bomb bombs rocket rockets gun guns fire ammo fuel low full empty ready locked unlocked open close save load delete reset options settings controls keys mouse touch left right forward view camera sound music volume quality high medium hard easy normal'.split(' '));
// niente parole che esistono anche in italiano, spagnolo, francese, tedesco o portoghese («a», «in», «no», «per», «on», «me»…): darebbero falsi allarmi
export function sembraInglese(s) {
  const parole = s.toLowerCase().match(/[a-z]+/g) || [];
  if (parole.length < 2) return false;
  const inglesi = parole.filter(w => PAROLE.has(w)).length;
  return inglesi >= 2 || (inglesi >= 1 && parole.length <= 3 && /^[A-Z0-9 .,'·:!?+&()/-]+$/.test(s));
}

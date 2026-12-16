// Aurora Squadron: Pacific 1942 — i suoni dell'interfaccia (16/12), stile anni '40: l'ufficio del comando.
//  · clic dei menu: tasto di macchina da scrivere (colpo secco, tonfo, un filo di metallo); il pulsante grande (FLY) fa anche
//    la leva del carrello e il campanello a fine riga;
//  · interruttori, liste e cursori: un punto del telegrafo (tono corto con lo scatto del tasto);
//  · fogli: fruscio di carta all'apertura e alla chiusura; la mappa della campagna e il briefing si spiegano (fruscio lungo
//    e, dopo, il telegrafo che batte un messaggio); il libretto si sfoglia; le schede cambiano pagina;
//  · timbro: a fine missione (vittoria: un colpo secco; sconfitta: più sordo e doppio).
// Tutto sintetizzato con Web Audio (nessun file, nessuna licenza): passa dal bus degli effetti, quindi segue il cursore Effetti.
// Si disinstalla da sé se l'audio non c'è. Le funzioni di prova sono esposte in `ui` (installaInterfaccia restituisce `ui`).
export function installaInterfaccia(suoni, foglio) {
  let rum = null, ultimoTick = 0;
  const rnd = (a, b) => a + Math.random() * (b - a);
  function pronto() {
    const p = suoni.prese?.(); if (!p) return null;
    if (!rum || rum.ctx !== p.ctx) { const b = p.ctx.createBuffer(1, p.ctx.sampleRate, p.ctx.sampleRate), d = b.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; rum = { ctx: p.ctx, b }; }
    return { ctx: p.ctx, out: p.effetti, b: rum.b, t: p.ctx.currentTime + 0.012 };
  }
  // un colpo di rumore filtrato (f Hz, q), dura d secondi, ampiezza a
  function colpo(P, t, tipo, f, q, d, a) {
    const s = P.ctx.createBufferSource(); s.buffer = P.b;
    const fl = P.ctx.createBiquadFilter(); fl.type = tipo; fl.frequency.value = f; fl.Q.value = q;
    const g = P.ctx.createGain(); g.gain.setValueAtTime(a, t); g.gain.exponentialRampToValueAtTime(0.0008, t + d);
    s.connect(fl); fl.connect(g); g.connect(P.out); s.start(t, Math.random() * 0.7, d + 0.02);
  }
  function tono(P, t, tipo, f0, f1, d, a, att = 0.002) {
    const o = P.ctx.createOscillator(); o.type = tipo; o.frequency.setValueAtTime(f0, t); if (f1 !== f0) o.frequency.exponentialRampToValueAtTime(f1, t + d);
    const g = P.ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(a, t + att); g.gain.exponentialRampToValueAtTime(0.0008, t + d);
    o.connect(g); g.connect(P.out); o.start(t); o.stop(t + d + 0.03);
  }
  // il tasto della macchina da scrivere
  function tasto(P, t, forza = 1) {
    colpo(P, t, 'bandpass', rnd(2300, 3100), 1.2, 0.022, 0.2 * forza);     // il colpo dei tipi sulla carta
    tono(P, t, 'sine', rnd(150, 190), 70, 0.06, 0.28 * forza);               // il tonfo del tasto in fondo
    tono(P, t + 0.004, 'triangle', rnd(3000, 3500), 2800, 0.03, 0.035 * forza);   // il metallo
  }
  const ui = {
    tasto() { const P = pronto(); if (P) tasto(P, P.t); },
    // il pulsante grande: tasto, leva del carrello (rumore che sale) e campanello
    barra() {
      const P = pronto(); if (!P) return; const t = P.t;
      tasto(P, t, 1.25);
      const s = P.ctx.createBufferSource(); s.buffer = P.b; const f = P.ctx.createBiquadFilter(); f.type = 'bandpass'; f.Q.value = 1.4; f.frequency.setValueAtTime(700, t + 0.07); f.frequency.exponentialRampToValueAtTime(3200, t + 0.3);
      const g = P.ctx.createGain(); g.gain.setValueAtTime(0.0001, t + 0.07); g.gain.linearRampToValueAtTime(0.1, t + 0.12); g.gain.exponentialRampToValueAtTime(0.0008, t + 0.32);
      s.connect(f); f.connect(g); g.connect(P.out); s.start(t + 0.07, 0.2, 0.3);
      colpo(P, t + 0.31, 'bandpass', 1500, 1.5, 0.03, 0.2); tono(P, t + 0.31, 'sine', 120, 70, 0.08, 0.3);   // la leva in fondo
      tono(P, t + 0.4, 'sine', 2349, 2349, 1.1, 0.1, 0.003); tono(P, t + 0.4, 'sine', 3520, 3520, 0.7, 0.045, 0.003);   // il campanello
    },
    // il telegrafo: un messaggio di punti e linee ('.-.'); tono 640 Hz tra due scatti del tasto
    telegrafo(msg = '.', forza = 1) {
      const P = pronto(); if (!P) return; let t = P.t;
      for (const c of msg) {
        const d = c === '-' ? 0.17 : 0.055;
        colpo(P, t, 'bandpass', 1800, 2, 0.012, 0.12 * forza);                 // scatto giù
        const o = P.ctx.createOscillator(); o.type = 'sine'; o.frequency.value = 640;
        const f = P.ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 640; f.Q.value = 3;
        const g = P.ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(0.09 * forza, t + 0.006); g.gain.setValueAtTime(0.09 * forza, t + d); g.gain.linearRampToValueAtTime(0.0001, t + d + 0.012);
        o.connect(f); f.connect(g); g.connect(P.out); o.start(t); o.stop(t + d + 0.03);
        colpo(P, t + d, 'bandpass', 1300, 2, 0.014, 0.08 * forza);               // scatto su
        t += d + 0.06;
      }
    },
    // carta: 'fruscio' (un foglio), 'mappa' (si spiega), 'pagina' (si volta), 'chiudi' (si ripiega)
    carta(tipo = 'fruscio') {
      const P = pronto(); if (!P) return; const t = P.t;
      const [n, durata, grave, a] = { fruscio: [5, 0.32, 1800, 0.16], mappa: [9, 0.85, 1200, 0.2], pagina: [3, 0.18, 2200, 0.15], chiudi: [3, 0.2, 1500, 0.12] }[tipo] || [4, 0.3, 1800, 0.15];
      for (let i = 0; i < n; i++) {   // tanti piccoli strappi di rumore, a distanze irregolari, che crescono e calano
        const q = i / Math.max(1, n - 1), x = t + q * durata * rnd(0.85, 1.05), forza = Math.sin(Math.PI * Math.min(1, q + 0.12));
        colpo(P, x, 'bandpass', rnd(grave, grave * 2.6), 0.7, rnd(0.03, 0.09), a * (0.35 + 0.65 * forza) * rnd(0.6, 1));
      }
      if (tipo === 'mappa') colpo(P, t + 0.05, 'lowpass', 500, 0.5, 0.5, 0.06);   // il peso della carta grande
    },
    // il timbro: tonfo secco con lo schiaffo della carta; la sconfitta è più sorda e doppia
    timbro(vittoria = true) {
      const P = pronto(); if (!P) return; const t = P.t + 0.05;
      const colpoTimbro = x => { tono(P, x, 'sine', vittoria ? 110 : 80, 45, 0.16, 0.3); colpo(P, x, 'lowpass', 900, 0.7, 0.07, 0.18); colpo(P, x + 0.01, 'bandpass', 2600, 1, 0.03, 0.05); };
      colpoTimbro(t); if (!vittoria) colpoTimbro(t + 0.22);
      colpo(P, t + 0.12, 'bandpass', 2000, 0.7, 0.12, 0.05);
    },
  };
  // --- gli ascoltatori sull'interfaccia ---
  const CARTA = { campagna: 'mappa', fronte: 'mappa', missione: 'mappa', briefing: 'mappa' };
  addEventListener('click', e => {
    const el = e.target.closest?.('button, [role=button], [role=tab], .m-btn, [data-scheda], a[href]');
    if (!el || el.disabled || el.closest('canvas')) return;
    if (el.id === 'vai' || el.matches('.m-btn.primario')) ui.barra();
    else if (el.matches('[role=tab], [data-scheda]')) { ui.tasto(); ui.carta('pagina'); }
    else ui.tasto();
  }, true);
  addEventListener('change', e => { if (e.target.matches?.('input[type=checkbox], input[type=radio], select')) ui.telegrafo('.'); }, true);
  addEventListener('input', e => {
    if (!e.target.matches?.('input[type=range]')) return;
    const ora = performance.now(); if (ora - ultimoTick < 110) return; ultimoTick = ora; ui.telegrafo('.', 0.55);
  }, true);
  if (foglio) {
    let aperto = !foglio.hidden, pagina = foglio.dataset.pagina;
    new MutationObserver(() => {
      const ora = !foglio.hidden, p = foglio.dataset.pagina;
      if (ora && (!aperto || p !== pagina)) {
        if (CARTA[p]) { ui.carta('mappa'); setTimeout(() => ui.telegrafo('.-.'), 450); }
        else ui.carta(p === 'pilota' ? 'pagina' : 'fruscio');
      } else if (!ora && aperto) ui.carta('chiudi');
      aperto = ora; pagina = p;
    }).observe(foglio, { attributes: true, attributeFilter: ['hidden', 'data-pagina'] });
  }
  return ui;
}

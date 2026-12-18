// Aurora Squadron: Pacific 1942 — la modalità foto (16/12, rifatta il 18/12). Dalla pausa (PHOTO MODE): il volo resta fermo, la camera
// libera gira attorno al proprio aereo (replay-cam.js), cinque filtri d'epoca, un pulsante TAKE PHOTO e un'anteprima con SAVE.
// Solo grafica: niente entra nella simulazione, nei comandi o nel registro.
//
// Come si usa (Davide, 18/12: «con il modo foto posso orientare la telecamera ma non posso usare il mouse per scattare o salvare»):
//   • mouse: trascina per girare, rotella per avvicinare, clic su TAKE PHOTO (o Spazio/Invio); poi SAVE PHOTO nell'anteprima;
//   • tocco (iPhone/iPad): un dito gira, due dita avvicinano, TAKE PHOTO, poi SAVE OR SHARE (foglio di condivisione col file: «Salva
//     immagine» la mette in Foto) e, se il telefono non condivide, tenendo premuta la foto;
//   • tastiera: frecce girano, + e − avvicinano, Spazio/Invio scatta o salva, Esc torna indietro.
// La CAUSA del difetto: ogni pressione del mouse sulla superficie di gioco chiedeva il blocco del puntatore (comandi.js), anche qui, così
// dopo il primo trascinamento il cursore spariva e i pulsanti non si potevano più cliccare. Ora, a modalità accesa, le pressioni non
// arrivano al gioco (ascolto in cattura sulla finestra) e il puntatore resta libero. Funziona quindi anche dove il blocco non esiste.
//
// Perché due passi (scatto, poi SAVE): il foglio di condivisione di Safari vuole un gesto fresco dell'utente (dura circa un secondo) e lo
// scatto in alta risoluzione dura di più; col secondo tocco il gesto c'è sempre. L'anteprima è anche il ripiego: la foto è un'immagine
// vera che si può tenere premuta (iPhone) o salvare col tasto destro (Mac).
//
// Il filtro dal vivo è un filtro CSS sul canvas del mondo (costa niente); l'immagine salvata rifà lo stesso aspetto a mano,
// pixel per pixel (con vignetta e grana), così vale anche dove il canvas 2D non sa filtrare (Safari). Il canvas del mondo
// non conserva i pixel fra un fotogramma e l'altro: la copia si fa subito dopo il disegno (cattura(), dal ciclo). Lo scatto non
// contiene mai l'HUD: è il solo canvas del mondo (i menu e l'HUD sono altri elementi della pagina).
//
// Profondità di campo (18/12, foto-fuoco.js): con FOCUS BLUR acceso lo scatto disegna una volta la distanza di ogni punto dalla camera, tiene a fuoco
// l'aereo e sfoca cielo, mare e isole lontani. Dal vivo si vede solo un velo che ammorbidisce i bordi (la profondità vera costerebbe a ogni
// fotogramma): la foto salvata ha quella vera; se la scheda non la dà, la foto rifà lo stesso velo dei bordi.
//
// Salvataggio sul Safari di iPhone e iPad (18/12, cosa può andare storto e cosa si fa):
//   • il foglio di condivisione vuole un gesto fresco e un file già pronto: si chiama navigator.share subito, senza attese prima, e un solo
//     invio alla volta (un secondo tocco mentre il foglio è aperto dà un errore del browser);
//   • il Safari dei telefoni ha un tetto alla memoria dell'immagine (circa 16 milioni di pixel) e può restituire una foto vuota: il canvas
//     della foto non supera 12 milioni di pixel e, se la foto non si crea, si riprova più piccola e con la qualità un po' più bassa;
//   • se il foglio non si apre o il browser non sa condividere file: download, e il suggerimento di tenere premuta la foto (sull'iPhone «Salva
//     in Foto» arriva anche da lì, e la foto dell'anteprima si può tenere premuta: vedi stile.css, touch-callout);
//   • l'indirizzo dell'immagine non si butta subito (un download appena partito si interromperebbe): si rilascia dopo mezzo minuto.

import { catturaProfondita, sfoca } from './foto-fuoco.js';

const LIMITE_PIXEL = 12e6;   // sopra, la foto si riduce (Safari dei telefoni: tetto di circa 16 milioni di pixel per canvas)
const lum = (r, g, b) => 0.299 * r + 0.587 * g + 0.114 * b;
const FILTRI = {
  nessuno: { nome: 'NONE', css: 'none', px: null },
  seppia: { nome: 'SEPIA', css: 'sepia(.85) contrast(1.08) brightness(.97)',
    px: (o, r, g, b) => {
      const sr = 0.393 * r + 0.769 * g + 0.189 * b, sg = 0.349 * r + 0.686 * g + 0.168 * b, sb = 0.272 * r + 0.534 * g + 0.131 * b;
      o[0] = ((r + (sr - r) * 0.85 - 128) * 1.08 + 128) * 0.97; o[1] = ((g + (sg - g) * 0.85 - 128) * 1.08 + 128) * 0.97; o[2] = ((b + (sb - b) * 0.85 - 128) * 1.08 + 128) * 0.97;
    } },
  bn: { nome: 'B&W', css: 'grayscale(1) contrast(1.18)',
    px: (o, r, g, b) => { const v = (lum(r, g, b) - 128) * 1.18 + 128; o[0] = o[1] = o[2] = v; } },
  colore: { nome: 'COLOR', css: 'saturate(1.5) contrast(1.1)',
    px: (o, r, g, b) => { const l = lum(r, g, b); o[0] = (l + (r - l) * 1.5 - 128) * 1.1 + 128; o[1] = (l + (g - l) * 1.5 - 128) * 1.1 + 128; o[2] = (l + (b - l) * 1.5 - 128) * 1.1 + 128; } },
  // pellicola Kodachrome: rossi e gialli pieni, ombre dense, un velo caldo
  kodachrome: { nome: 'KODACHROME', css: 'saturate(1.5) contrast(1.15) sepia(.14) hue-rotate(-5deg) brightness(1.02)', gr: 20,
    px: (o, r, g, b) => { const l = lum(r, g, b); o[0] = (l + (r - l) * 1.5) * 1.04; o[1] = l + (g - l) * 1.45; o[2] = (l + (b - l) * 1.4) * 0.92; for (let k = 0; k < 3; k++) o[k] = (o[k] - 128) * 1.15 + 130; } },
  // cinegiornale: bianco e nero duro, grana grossa, bordi scuri (lo stesso aspetto del cinegiornale di fine operazione)
  cinegiornale: { nome: 'NEWSREEL', css: 'grayscale(1) contrast(1.4) brightness(.96) sepia(.08)', gr: 46, vig: 0.8,
    px: (o, r, g, b) => { const v = (lum(r, g, b) - 128) * 1.4 + 124; o[0] = v * 1.02; o[1] = v; o[2] = v * 0.96; } },
  sbiadito: { nome: 'FADED', css: 'saturate(.6) sepia(.25) brightness(1.02) contrast(.92)',
    px: (o, r, g, b) => { const l = lum(r, g, b); o[0] = (l + (r - l) * 0.6) * 0.88 + 34; o[1] = (l + (g - l) * 0.6) * 0.88 + 28; o[2] = (l + (b - l) * 0.6) * 0.88 + 20; } },
};
export const ORDINE_FILTRI = Object.keys(FILTRI);

// ---- funzioni pure (le prova prova-regressioni.mjs in Node, senza browser) ----
/** Il nome del file: pacifico-AAAAMMGG-HHMMSS.jpg */
export function nomeFoto(d = new Date()) {
  const p = n => String(n).padStart(2, '0');
  return `pacifico-${d.getFullYear()}${p(d.getMonth() + 1)}${p(d.getDate())}-${p(d.getHours())}${p(d.getMinutes())}${p(d.getSeconds())}.jpg`;
}
/** Come si consegna la foto: 'condividi' (foglio di condivisione col file: iPhone, iPad, telefoni) o 'scarica' (Mac e PC).
 *  Un Mac o un PC col mouse scaricano sempre, anche se il browser sa condividere. */
export function modoConsegna({ puoiCondividere, tocco }) { return puoiCondividere && tocco ? 'condividi' : 'scarica'; }
/** Che cosa fa un tasto nella modalità foto: dalla camera o dall'anteprima. suPulsante: il fuoco è su un pulsante (Spazio e
 *  Invio li preme il browser da solo). Torna 'scatta' | 'salva' | 'ancora' | 'esci' | 'sx' | 'dx' | 'su' | 'giu' | 'vicino' | 'lontano' | null. */
export function tastoFoto(code, { anteprima = false, suPulsante = false } = {}) {
  if (anteprima) {
    if (code === 'Escape') return 'ancora';
    if (!suPulsante && (code === 'Enter' || code === 'NumpadEnter' || code === 'Space' || code === 'KeyS')) return 'salva';
    return null;
  }
  if (code === 'Escape') return 'esci';
  if (!suPulsante && (code === 'Space' || code === 'Enter' || code === 'NumpadEnter')) return 'scatta';
  switch (code) {
    case 'ArrowLeft': return 'sx'; case 'ArrowRight': return 'dx'; case 'ArrowUp': return 'su'; case 'ArrowDown': return 'giu';
    case 'Equal': case 'NumpadAdd': case 'Plus': return 'vicino';
    case 'Minus': case 'NumpadSubtract': return 'lontano';
    default: return null;
  }
}

export function creaFoto({ scena, camera, canvas, barra, velo, grana, dof = null, avviso, anteprima, lampo, alza = () => {}, abbassa = () => {}, uscita = () => {},
  finestra = typeof window !== 'undefined' ? window : undefined, tocco = () => false, profondita = catturaProfondita }) {
  // alza() porta la scena alla risoluzione e alla qualità massime, abbassa() rimette quelle del volo: solo per lo scatto
  let acceso = false, filtro = 'nessuno', chiesta = false, nFot = 0, fase = 0, attesa = 0, scatto = null, fuoco = false, invio = false;
  const gctx = grana.getContext('2d'), rumore = gctx.createImageData(grana.width, grana.height);
  const img = anteprima.querySelector('img'), stato = anteprima.querySelector('[data-stato]');
  const bSalva = anteprima.querySelector('[data-salva]');
  const aperta = () => !anteprima.hidden;

  function applica() {
    canvas.style.filter = FILTRI[filtro].css;
    if (dof) dof.hidden = !fuoco;   // profondità di campo dal vivo: bordi sfocati, il centro a fuoco (nella foto, la profondità vera: elabora)
    barra.querySelectorAll('[data-dof]').forEach(b => { b.classList.toggle('on', fuoco); b.setAttribute('aria-pressed', fuoco ? 'true' : 'false'); });
    velo.hidden = filtro === 'nessuno'; grana.hidden = filtro === 'nessuno';
    barra.querySelectorAll('[data-filtro]').forEach(b => { const on = b.dataset.filtro === filtro; b.classList.toggle('on', on); b.setAttribute('aria-pressed', on ? 'true' : 'false'); });
  }
  barra.querySelectorAll('[data-filtro]').forEach(b => b.addEventListener('click', () => { filtro = b.dataset.filtro; applica(); }));
  barra.querySelectorAll('[data-dof]').forEach(b => b.addEventListener('click', () => { fuoco = !fuoco; applica(); }));
  barra.querySelector('[data-scatta]').addEventListener('click', () => scatta());
  barra.querySelector('[data-esci]').addEventListener('click', () => uscita());
  bSalva.addEventListener('click', () => salva());
  anteprima.querySelector('[data-ancora]').addEventListener('click', () => ancora());

  const SUGGERIMENTO = () => (tocco() ? 'DRAG TO ORBIT · PINCH TO ZOOM' : 'DRAG TO ORBIT · SCROLL TO ZOOM · SPACE TO SHOOT');
  // un messaggio (SAVED…, SHARED…) nell'anteprima: resta finché non cambia
  const dillo = t => { stato.textContent = t; };

  // la grana dal vivo: rumore piccolo (320×180) steso sullo schermo, rifatto ogni quattro fotogrammi
  function nuovaGrana() {
    const d = rumore.data;
    for (let i = 0; i < d.length; i += 4) { const v = 128 + (Math.random() - 0.5) * 120; d[i] = d[i + 1] = d[i + 2] = v; d[i + 3] = 255; }
    gctx.putImageData(rumore, 0, 0);
  }

  // l'immagine salvata: copia del canvas del mondo, profondità di campo, filtro, vignetta, grana (pixel per pixel)
  function elabora() {
    let w = canvas.width, h = canvas.height;
    const rid = Math.min(1, Math.sqrt(LIMITE_PIXEL / (w * h)));   // schermi enormi: sotto il tetto di memoria del Safari dei telefoni
    if (rid < 1) { w = Math.max(1, Math.round(w * rid)); h = Math.max(1, Math.round(h * rid)); }
    const c = document.createElement('canvas'); c.width = w; c.height = h;
    const ctx = c.getContext('2d', { willReadFrequently: true });
    ctx.drawImage(canvas, 0, 0, w, h);
    // la distanza di ogni punto dalla camera: si legge ora, la scena è quella del fotogramma appena disegnato (solo con FOCUS BLUR acceso)
    let esito = { stato: 'spento' }, mappa = null;
    const fz = fuoco && typeof camera.fuoco === 'function' ? camera.fuoco() : 0;
    if (fuoco) {
      try { mappa = profondita({ renderer: scena.renderer, grafo: scena.grafo, camera: scena.camera, w, h }); } catch { mappa = null; }
      if (!mappa) esito = { stato: 'profondità non disponibile' };
    }
    const F = FILTRI[filtro], conProfondita = !!mappa && fz > 0;
    if (F.px || fuoco) {
      const img2 = ctx.getImageData(0, 0, w, h), d = img2.data, o = [0, 0, 0];
      // FOCUS BLUR: la profondità vera (l'aereo a fuoco, mare e cielo lontani sfocati) prima del filtro; se la scheda non la dà, il ripiego è la
      // sfocatura dei bordi (copia ridotta a un sesto e riallargata, mescolata verso i bordi, il centro resta a fuoco)
      if (conProfondita) { try { esito = sfoca(d, w, h, mappa, { fuoco: fz }); } catch (e) { esito = { stato: 'errore: ' + (e && e.message) }; } }
      const bordi = fuoco && (!conProfondita || /^(dati mancanti|errore)/.test(esito.stato));
      let sf = null;
      if (bordi) {
        const pc = document.createElement('canvas'); pc.width = Math.max(1, w / 6 | 0); pc.height = Math.max(1, h / 6 | 0);
        const pcx = pc.getContext('2d', { willReadFrequently: true }); pcx.imageSmoothingQuality = 'high'; pcx.drawImage(canvas, 0, 0, pc.width, pc.height);
        const gr2 = document.createElement('canvas'); gr2.width = w; gr2.height = h;
        const gx = gr2.getContext('2d', { willReadFrequently: true }); gx.imageSmoothingQuality = 'high'; gx.drawImage(pc, 0, 0, w, h);
        sf = gx.getImageData(0, 0, w, h).data;
        esito = { ...esito, bordi: true };
      }
      if (F.px || sf) {
        const cx = w / 2, cy = h / 2, mezza = Math.hypot(cx, cy);
        for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
          const i = (y * w + x) * 4;
          let R = d[i], G = d[i + 1], B = d[i + 2];
          if (sf) { const q = Math.min(1, Math.max(0, (Math.hypot(x - cx, y - cy) / mezza - 0.28) / 0.5)), m = q * q * (3 - 2 * q); R += (sf[i] - R) * m; G += (sf[i + 1] - G) * m; B += (sf[i + 2] - B) * m; }
          if (F.px) F.px(o, R, G, B); else { o[0] = R; o[1] = G; o[2] = B; }
          const t = Math.min(1, Math.max(0, (Math.hypot(x - cx, y - cy) / mezza - 0.5) / 0.6)), vig = F.px ? 1 - (F.vig || 0.55) * t * t * (3 - 2 * t) : 1;
          const gr = F.px ? (Math.random() - 0.5) * (F.gr || 26) : 0;
          d[i] = o[0] * vig + gr; d[i + 1] = o[1] * vig + gr; d[i + 2] = o[2] * vig + gr;   // Uint8ClampedArray: si tiene tra 0 e 255 da sola
        }
      }
      ctx.putImageData(img2, 0, 0);
    }
    return { c, esito };
  }
  // dal canvas al file jpeg. toBlob può restituire null (memoria scarsa del Safari dei telefoni) o non rispondere: si aspetta al massimo 10 s
  function blobDa(c, qualita) {
    return new Promise(ris => {
      let finito = false; const fine = b => { if (!finito) { finito = true; ris(b || null); } };
      const t = setTimeout(() => fine(null), 10000); t.unref?.();
      try { c.toBlob(b => { clearTimeout(t); fine(b); }, 'image/jpeg', qualita); } catch { clearTimeout(t); fine(null); }
    });
  }
  async function creaBlob(c) {
    let blob = await blobDa(c, 0.92), w = c.width, h = c.height;
    if (!blob || !blob.size) {   // si riprova a due terzi di misura e con la qualità un po' più bassa
      const p = document.createElement('canvas'); p.width = Math.max(1, Math.round(w * 0.66)); p.height = Math.max(1, Math.round(h * 0.66));
      try { p.getContext('2d').drawImage(c, 0, 0, p.width, p.height); blob = await blobDa(p, 0.88); w = p.width; h = p.height; } catch { blob = null; }
    }
    return { blob: blob && blob.size ? blob : null, w, h };
  }
  // l'indirizzo dell'immagine si rilascia dopo mezzo minuto: un download appena partito non deve interrompersi
  const rilascia = url => { const t = setTimeout(() => { try { URL.revokeObjectURL(url); } catch { /* già rilasciato */ } }, 30000); t.unref?.(); };

  // ---- lo scatto: il lampo copre il canvas mentre si alza la risoluzione, poi compare l'anteprima ----
  function scatta() {
    if (!acceso || chiesta || aperta()) return false;
    chiesta = true;
    lampo.classList.remove('sfuma'); lampo.classList.add('pieno');
    return true;
  }
  function fineLampo() { lampo.classList.add('sfuma'); lampo.classList.remove('pieno'); }
  function mostraAnteprima(blob, w, h, esito) {
    if (scatto) rilascia(scatto.url);
    scatto = { blob, url: URL.createObjectURL(blob), nome: nomeFoto(), w, h };
    img.src = scatto.url;
    const t = tocco();
    bSalva.textContent = t ? 'SAVE OR SHARE' : 'SAVE PHOTO';
    dillo(t ? 'TOUCH AND HOLD THE PHOTO TO SAVE IT' : 'ENTER TO SAVE · ESC TO GO BACK');
    anteprima.hidden = false; barra.hidden = true;
    finestra.__ultimaFoto = { nome: scatto.nome, w, h, byte: blob.size, filtro, fuoco: esito };   // per le prove
    fineLampo();
  }
  function ancora() {   // dall'anteprima alla camera
    if (!aperta()) return;
    anteprima.hidden = true; barra.hidden = !acceso;
    if (scatto) { rilascia(scatto.url); scatto = null; img.removeAttribute('src'); }
  }

  // ---- il salvataggio: sempre da un clic o un tocco, quindi il gesto dell'utente c'è ----
  function scarica() {
    const a = document.createElement('a');
    // un Safari vecchio che non sa «download» aprirebbe la foto al posto del gioco: lì si lascia solo il suggerimento di tenerla premuta
    if (!('download' in a)) { dillo('TOUCH AND HOLD THE PHOTO TO SAVE IT'); finestra.__ultimaFoto = { ...finestra.__ultimaFoto, via: 'premi' }; return; }
    a.href = scatto.url; a.download = scatto.nome; document.body.append(a); a.click(); a.remove();
    dillo(tocco() ? 'TOUCH AND HOLD THE PHOTO TO SAVE IT' : `SAVED ${scatto.nome}`);   // sul telefono il download va in File, non in Foto: si ricorda l'altra strada
    finestra.__ultimaFoto = { ...finestra.__ultimaFoto, via: 'scarica' };
  }
  async function salva() {
    if (!scatto || !aperta() || invio) return;
    const file = new File([scatto.blob], scatto.nome, { type: 'image/jpeg' });
    let puoi = false;
    try { puoi = !!navigator.share && !!navigator.canShare?.({ files: [file] }); } catch { puoi = false; }
    if (modoConsegna({ puoiCondividere: puoi, tocco: tocco() }) === 'condividi') {
      invio = true;   // un secondo tocco mentre il foglio è aperto darebbe un errore del browser
      try {
        await navigator.share({ files: [file] });   // niente attese prima: il gesto dell'utente dura poco
        dillo('SHARED'); finestra.__ultimaFoto = { ...finestra.__ultimaFoto, via: 'condivisa' }; return;
      } catch (e) {
        if (e && e.name === 'AbortError') return;   // ha chiuso il foglio: la foto resta lì, può riprovare
        /* altro errore (permesso, file non accettato): si scarica */
      } finally { invio = false; }
    }
    try { scarica(); } catch { dillo('SAVE FAILED'); }
  }

  // ---- il puntatore e la tastiera: a modalità accesa non arrivano al gioco ----
  // comandi.js chiede il blocco del puntatore a ogni pressione del mouse sulla superficie: qui si ferma la pressione prima che ci arrivi
  // (la catena delle altre finestre in cattura, replay-cam.js compreso, ascolta lo stesso evento e non viene toccata)
  finestra.addEventListener('pointerdown', e => { if (acceso) e.stopPropagation(); }, true);
  finestra.addEventListener('contextmenu', e => { if (acceso && !aperta()) e.preventDefault(); });   // il tasto destro non apre menu sulla camera
  // il pizzico sul touchpad di Safari (gesture*) e Ctrl+rotella (pizzico di Chrome) non devono ingrandire la pagina
  const nonIngrandire = e => { if (acceso) e.preventDefault(); };
  finestra.addEventListener('gesturestart', nonIngrandire); finestra.addEventListener('gesturechange', nonIngrandire);
  finestra.addEventListener('wheel', e => { if (acceso && e.ctrlKey) e.preventDefault(); }, { passive: false });
  finestra.addEventListener('keydown', e => {
    if (!acceso) return;
    const az = tastoFoto(e.code, { anteprima: aperta(), suPulsante: !!e.target.closest?.('button, a, select, input') });
    if (az === null) {
      // Invio e Spazio su un pulsante li preme il browser; Invio fuori dai pulsanti riprenderebbe il volo (main.js): qui no
      if (e.code === 'Enter' || e.code === 'NumpadEnter') e.stopImmediatePropagation();
      return;
    }
    e.preventDefault(); e.stopImmediatePropagation();
    if (az === 'esci') uscita(); else if (az === 'ancora') ancora();
    else if (az === 'scatta') scatta(); else if (az === 'salva') salva();
    else if (az === 'sx') camera.orbita(-0.12, 0); else if (az === 'dx') camera.orbita(0.12, 0);
    else if (az === 'su') camera.orbita(0, 0.1); else if (az === 'giu') camera.orbita(0, -0.1);
    else if (az === 'vicino') camera.zoom(0.88); else if (az === 'lontano') camera.zoom(1 / 0.88);
  }, true);

  return {
    attiva: () => acceso,
    entra() {
      acceso = true; camera.manuale(true); barra.hidden = false; anteprima.hidden = true; lampo.classList.remove('pieno', 'sfuma');
      avviso.textContent = SUGGERIMENTO(); applica();
    },
    esci() {
      if (!acceso) return;
      if (fase) abbassa();
      fase = 0; acceso = false; chiesta = false; camera.manuale(false); barra.hidden = true; anteprima.hidden = true;
      canvas.style.filter = ''; if (dof) dof.hidden = true; velo.hidden = true; grana.hidden = true; lampo.classList.remove('pieno', 'sfuma');
      if (scatto) { rilascia(scatto.url); scatto = null; img.removeAttribute('src'); }
    },
    // a ogni fotogramma, prima del disegno: la camera attorno all'aereo
    prima(p) { if (acceso) camera.camera(p, false); },
    // a ogni fotogramma, subito dopo il disegno: la grana che cambia e, se chiesto, la cattura
    dopo() {
      if (!acceso) return;
      if (filtro !== 'nessuno' && (nFot++ & 3) === 0) nuovaGrana();
      if (!chiesta) return;
      // lo scatto: prima si alza la risoluzione e si aspettano due fotogrammi, poi si copia il canvas e si rimette com'era
      if (fase === 0) { alza(); fase = 1; attesa = 2; return; }
      if (--attesa > 0) return;
      let r = null;
      try { r = elabora(); } catch { r = null; }
      abbassa(); fase = 0; chiesta = false;
      if (!r) { fineLampo(); avviso.textContent = 'SAVE FAILED'; return; }
      creaBlob(r.c).then(({ blob, w, h }) => {
        if (!blob || !acceso) { fineLampo(); if (!blob) avviso.textContent = 'SAVE FAILED'; return; }
        mostraAnteprima(blob, w, h, r.esito);
      });
    },
    filtro: () => filtro, fuoco: () => fuoco,
    scatta, anteprimaAperta: aperta,
    // per le prove: l'ultima foto tenuta nell'anteprima
    ultima: () => (scatto ? { nome: scatto.nome, w: scatto.w, h: scatto.h, byte: scatto.blob.size } : null),
  };
}

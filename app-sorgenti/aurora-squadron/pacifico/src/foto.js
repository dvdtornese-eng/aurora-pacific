// Aurora Squadron: Pacific 1942 — la modalità foto (16/12). Dalla pausa (PHOTO MODE): il volo resta fermo, la camera libera
// gira attorno al proprio aereo (replay-cam.js: trascina, rotella o pizzico), cinque filtri d'epoca e SAVE, che salva (o,
// sul telefono, condivide) un'immagine. Solo grafica: niente entra nella simulazione, nei comandi o nel registro.
//
// Il filtro dal vivo è un filtro CSS sul canvas del mondo (costa niente); l'immagine salvata rifà lo stesso aspetto a mano,
// pixel per pixel (con vignetta e grana), così vale anche dove il canvas 2D non sa filtrare (Safari). Il canvas del mondo
// non conserva i pixel fra un fotogramma e l'altro: la copia si fa subito dopo il disegno (cattura(), dal ciclo).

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
  // cinegiornale: bianco e nero duro, grana grossa, bordi scuri
  cinegiornale: { nome: 'NEWSREEL', css: 'grayscale(1) contrast(1.4) brightness(.96) sepia(.08)', gr: 46, vig: 0.8,
    px: (o, r, g, b) => { const v = (lum(r, g, b) - 128) * 1.4 + 124; o[0] = v * 1.02; o[1] = v; o[2] = v * 0.96; } },
  sbiadito: { nome: 'FADED', css: 'saturate(.6) sepia(.25) brightness(1.02) contrast(.92)',
    px: (o, r, g, b) => { const l = lum(r, g, b); o[0] = (l + (r - l) * 0.6) * 0.88 + 34; o[1] = (l + (g - l) * 0.6) * 0.88 + 28; o[2] = (l + (b - l) * 0.6) * 0.88 + 20; } },
};
export const ORDINE_FILTRI = Object.keys(FILTRI);

export function creaFoto({ scena, camera, canvas, barra, velo, grana, dof = null, avviso, alza = () => {}, abbassa = () => {}, finestra = window }) {
  // alza() porta la scena alla risoluzione e alla qualità massime, abbassa() rimette quelle del volo: solo per lo scatto
  let acceso = false, filtro = 'nessuno', fuoco = false, chiesta = false, nFot = 0, fase = 0, attesa = 0;
  const gctx = grana.getContext('2d'), rumore = gctx.createImageData(grana.width, grana.height);

  function applica() {
    canvas.style.filter = FILTRI[filtro].css;
    if (dof) dof.hidden = !fuoco;
    barra.querySelectorAll('[data-dof]').forEach(b => b.classList.toggle('on', fuoco));
    velo.hidden = filtro === 'nessuno'; grana.hidden = filtro === 'nessuno';
    barra.querySelectorAll('[data-filtro]').forEach(b => b.classList.toggle('on', b.dataset.filtro === filtro));
  }
  barra.querySelectorAll('[data-filtro]').forEach(b => b.addEventListener('click', () => { filtro = b.dataset.filtro; applica(); }));
  barra.querySelectorAll('[data-dof]').forEach(b => b.addEventListener('click', () => { fuoco = !fuoco; applica(); }));
  barra.querySelector('[data-salva]').addEventListener('click', () => { chiesta = true; });
  barra.addEventListener('pointerdown', e => e.stopPropagation());

  const dillo = t => { avviso.textContent = t; clearTimeout(dillo.t); dillo.t = setTimeout(() => { avviso.textContent = 'DRAG TO ORBIT · PINCH OR WHEEL TO ZOOM'; }, 2500); };

  // la grana dal vivo: rumore piccolo (320×180) steso sullo schermo, rifatto ogni quattro fotogrammi
  function nuovaGrana() {
    const d = rumore.data;
    for (let i = 0; i < d.length; i += 4) { const v = 128 + (Math.random() - 0.5) * 120; d[i] = d[i + 1] = d[i + 2] = v; d[i + 3] = 255; }
    gctx.putImageData(rumore, 0, 0);
  }

  // l'immagine salvata: copia del canvas del mondo, filtro, vignetta, grana (pixel per pixel)
  function elabora() {
    const w = canvas.width, h = canvas.height;
    const c = document.createElement('canvas'); c.width = w; c.height = h;
    const ctx = c.getContext('2d', { willReadFrequently: true });
    ctx.drawImage(canvas, 0, 0, w, h);
    const F = FILTRI[filtro];
    if (F.px || fuoco) {
      // profondità di campo: copia sfocata (ridotta a un sesto e riallargata) mescolata verso i bordi, il centro resta a fuoco
      let sf = null;
      if (fuoco) {
        const pc = document.createElement('canvas'); pc.width = Math.max(1, w / 6 | 0); pc.height = Math.max(1, h / 6 | 0);
        const pcx = pc.getContext('2d', { willReadFrequently: true }); pcx.imageSmoothingQuality = 'high'; pcx.drawImage(canvas, 0, 0, pc.width, pc.height);
        const gr2 = document.createElement('canvas'); gr2.width = w; gr2.height = h;
        const gx = gr2.getContext('2d', { willReadFrequently: true }); gx.imageSmoothingQuality = 'high'; gx.drawImage(pc, 0, 0, w, h);
        sf = gx.getImageData(0, 0, w, h).data;
      }
      const img = ctx.getImageData(0, 0, w, h), d = img.data, o = [0, 0, 0];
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
      ctx.putImageData(img, 0, 0);
    }
    return c;
  }
  const nome = () => { const d = new Date(), p = n => String(n).padStart(2, '0'); return `pacifico-${d.getFullYear()}${p(d.getMonth() + 1)}${p(d.getDate())}-${p(d.getHours())}${p(d.getMinutes())}${p(d.getSeconds())}.jpg`; };
  function consegna(c) {
    c.toBlob(async blob => {
      if (!blob) { dillo('SAVE FAILED'); return; }
      const file = new File([blob], nome(), { type: 'image/jpeg' });
      // sul telefono si condivide (Salva immagine, Foto…); altrove si scarica
      try {
        if (navigator.canShare?.({ files: [file] }) && matchMedia('(pointer: coarse)').matches) { await navigator.share({ files: [file], title: 'Aurora Squadron: Pacific 1942' }); dillo('SHARED'); return; }
      } catch (e) { if (e && e.name === 'AbortError') return; }
      const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = file.name; document.body.append(a); a.click(); a.remove();
      setTimeout(() => URL.revokeObjectURL(a.href), 4000);
      dillo(`SAVED ${file.name}`);
      finestra.__ultimaFoto = { nome: file.name, w: c.width, h: c.height, byte: blob.size };   // per le prove
    }, 'image/jpeg', 0.92);
  }

  return {
    attiva: () => acceso,
    entra() { acceso = true; camera.manuale(true); barra.hidden = false; applica(); avviso.textContent = 'DRAG TO ORBIT · PINCH OR WHEEL TO ZOOM'; },
    esci() { if (!acceso) return; if (fase) abbassa(); fase = 0; acceso = false; chiesta = false; camera.manuale(false); barra.hidden = true; canvas.style.filter = ''; if (dof) dof.hidden = true; velo.hidden = true; grana.hidden = true; },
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
      const c = elabora();
      abbassa(); fase = 0; chiesta = false;
      consegna(c);
    },
    filtro: () => filtro,
  };
}

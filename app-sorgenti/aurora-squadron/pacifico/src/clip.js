// Aurora Squadron: Pacific 1942 — la clip video dei momenti migliori (16/12). Registra il canvas del mondo (la scena, senza
// menu né strumenti: una ripresa pulita) con MediaRecorder mentre gira il montaggio; nei salti fra un momento e l'altro la
// registrazione sta in pausa, così la clip ha solo i momenti. Formato: MP4 dove il browser lo sa fare (Safari, Chrome nuovi),
// se no WebM. Sul telefono la clip si condivide (Salva video, Messaggi…), altrove si scarica.
const TIPI = ['video/mp4;codecs=avc1.42E01E', 'video/mp4', 'video/webm;codecs=vp9', 'video/webm;codecs=vp8', 'video/webm'];

export const clipPossibile = canvas => typeof MediaRecorder !== 'undefined' && typeof canvas.captureStream === 'function' && TIPI.some(t => MediaRecorder.isTypeSupported(t));

export function creaClip({ canvas, finestra = window }) {
  let rec = null, pezzi = [], tipo = '', fine = null;

  function avvia() {
    if (!clipPossibile(canvas) || rec) return false;
    tipo = TIPI.find(t => MediaRecorder.isTypeSupported(t));
    pezzi = [];
    try {
      rec = new MediaRecorder(canvas.captureStream(30), { mimeType: tipo, videoBitsPerSecond: 5_000_000 });
    } catch { rec = null; return false; }
    rec.ondataavailable = e => { if (e.data && e.data.size) pezzi.push(e.data); };
    rec.start(500);
    return true;
  }
  const pausa = () => { if (rec && rec.state === 'recording') rec.pause(); };
  const riprendi = () => { if (rec && rec.state === 'paused') rec.resume(); };
  // → promessa del file (o null se non c'è niente)
  function ferma() {
    if (!rec) return Promise.resolve(null);
    const r = rec; rec = null;
    return new Promise(ok => {
      r.onstop = () => {
        const base = tipo.split(';')[0], ext = base === 'video/mp4' ? 'mp4' : 'webm';
        const blob = new Blob(pezzi, { type: base }); pezzi = [];
        ok(blob.size ? new File([blob], nomeFile(ext), { type: base }) : null);
      };
      try { if (r.state !== 'inactive') r.stop(); else r.onstop(); } catch { ok(null); }
    });
  }
  const annulla = () => { if (!rec) return; const r = rec; rec = null; r.ondataavailable = null; r.onstop = null; try { if (r.state !== 'inactive') r.stop(); } catch { /* già fermo */ } pezzi = []; };

  function nomeFile(ext) {
    const d = new Date(), p = n => String(n).padStart(2, '0');
    return `pacifico-momenti-${d.getFullYear()}${p(d.getMonth() + 1)}${p(d.getDate())}-${p(d.getHours())}${p(d.getMinutes())}${p(d.getSeconds())}.${ext}`;
  }
  // il file al giocatore: condivisione nativa sul telefono, scaricamento altrove → 'condiviso' | 'scaricato' | 'annullato'
  async function consegna(file) {
    try {
      if (navigator.canShare?.({ files: [file] }) && matchMedia('(pointer: coarse)').matches) { await navigator.share({ files: [file], title: 'Aurora Squadron: Pacific 1942' }); return 'condiviso'; }
    } catch (e) { if (e && e.name === 'AbortError') return 'annullato'; }
    const a = document.createElement('a'); a.href = URL.createObjectURL(file); a.download = file.name; document.body.append(a); a.click(); a.remove();
    setTimeout(() => URL.revokeObjectURL(a.href), 8000);
    finestra.__ultimaClip = { nome: file.name, byte: file.size, tipo: file.type };   // per le prove
    return 'scaricato';
  }
  return { avvia, pausa, riprendi, ferma, annulla, consegna, attivo: () => !!rec };
}

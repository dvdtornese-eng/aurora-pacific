// Aurora Squadron: Pacific 1942 — la radio parlata, opzionale (16/12, regole 66). SETTINGS → AUDIO → «Radio voice», spenta di
// default. Usa le voci del browser (speechSynthesis): il lato giapponese in ja-JP, l'altro nella lingua dell'interfaccia (it-IT o
// en-US); se il browser non ha una voce di quella lingua parla con la voce di base. Il volume è quello della radio.
// Limite vero: speechSynthesis non si può far passare per il WebAudio, quindi niente passa-banda: la «radio» è la scarica di
// statica che il gioco suona prima di ogni riga (suoni.radio) e un tono di voce un po' stretto (tono più alto, ritmo svelto).
// Una frase alla volta: se ne sta parlando una, la nuova (non urgente) si scarta; le urgenti (priorità 0) la interrompono.
import { italiano } from './lingua.js';

export function creaVoceRadio() {
  const ss = typeof speechSynthesis !== 'undefined' && typeof SpeechSynthesisUtterance !== 'undefined' ? speechSynthesis : null;
  let acceso = false, volume = 1, voci = [], attesa = 0;
  const leggiVoci = () => { try { voci = ss ? ss.getVoices() : []; } catch { voci = []; } };
  if (ss) { leggiVoci(); try { ss.addEventListener('voiceschanged', leggiVoci); } catch { /* browser senza evento */ } }
  // la voce migliore per la lingua (prefisso: «ja» prende ja-JP): preferisce quelle locali, altrimenti niente (voce di base)
  const voceDi = lingua => { const p = lingua.slice(0, 2).toLowerCase(); const l = voci.filter(v => v.lang && v.lang.toLowerCase().startsWith(p)); return l.find(v => v.localService) || l[0] || null; };
  const ferma = () => { clearTimeout(attesa); attesa = 0; if (ss) try { ss.cancel(); } catch { /* niente */ } };
  if (typeof document !== 'undefined') document.addEventListener('visibilitychange', () => { if (document.hidden) ferma(); });
  return {
    disponibile: !!ss,
    parlando: () => acceso && volume > 0,   // (16/12) il mix fa posto alla voce solo se parla davvero
    accendi(si) { acceso = !!si && !!ss; if (!acceso) ferma(); },
    volume(v) { volume = Math.max(0, Math.min(1, v)); if (!volume) ferma(); },
    ferma,
    // testo: la frase com'è scritta in chat; giap: il giocatore è dal lato del Giappone; nemico: voce intercettata
    dillo(testo, { giap = false, nemico = false, urgente = false } = {}) {
      if (!acceso || !volume || !testo) return;
      if (attesa || ss.speaking || ss.pending) { if (!urgente) return; ferma(); }   // una alla volta: le vecchie si saltano
      const lingua = giap ? 'ja-JP' : italiano ? 'it-IT' : 'en-US', v = voceDi(lingua);
      const u = new SpeechSynthesisUtterance(testo);
      u.lang = v ? v.lang : lingua; if (v) u.voice = v;
      u.volume = volume; u.rate = 1.08; u.pitch = nemico ? 0.8 : 1.1;
      // dopo la statica di suoni.radio: un attimo, poi la voce
      attesa = setTimeout(() => { attesa = 0; try { ss.speak(u); } catch { /* niente */ } }, 260);
    },
  };
}

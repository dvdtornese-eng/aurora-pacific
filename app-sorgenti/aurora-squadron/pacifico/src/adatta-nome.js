// (18/12) Il nome dell'aereo nell'hangar sta su una riga sola. I nomi lunghi (RUSTWING RELIC, A6M ZERO TSU-46, P-47D RAZORBACK,
// P-47 THUNDERBOLT) su telefono e iPad per traverso finivano tagliati con i puntini («RUSTWING R…»). Qui la scritta si rimpicciolisce
// finché ci sta intera, e si rifà da sola quando cambia il testo (anche quando la traduzione sostituisce il testo dopo di noi)
// o la larghezza (rotazione dello schermo, altra lingua). Il corpo di base lo decide il CSS (`.g-nome b`): qui si toglie solo l'eccesso.
export const CORPO_MINIMO = 11;   // px: sotto questo la scritta non si legge più sul telefono

// Rimpicciolisce `el` (testo su una riga, overflow nascosto) finché `scrollWidth <= clientWidth`. Ritorna true se ci sta.
export function adattaNome(el) {
  if (!el) return true;
  el.style.fontSize = '';
  const larghezza = el.clientWidth, testo = el.scrollWidth;
  if (!larghezza || testo <= larghezza) return true;   // nascosto (larghezza 0) o già dentro
  const corpo = parseFloat(getComputedStyle(el).fontSize) || 20;
  const nuovo = Math.max(CORPO_MINIMO, Math.round((Math.floor(corpo * larghezza / testo * 10) / 10 - 0.1) * 10) / 10);
  el.style.fontSize = nuovo + 'px';
  return el.scrollWidth <= el.clientWidth + 1;
}

// Tiene adattato `el` per sempre: testo cambiato (anche dalla traduzione) o larghezza cambiata.
export function tieniAdattato(el) {
  if (!el || el.__adattato) return;
  el.__adattato = true;
  let attesa = 0;
  const rifai = () => { cancelAnimationFrame(attesa); attesa = requestAnimationFrame(() => adattaNome(el)); };
  new MutationObserver(rifai).observe(el, { childList: true, characterData: true, subtree: true });
  if (typeof ResizeObserver !== 'undefined') new ResizeObserver(rifai).observe(el);
  else addEventListener('resize', rifai);
}

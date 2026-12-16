// (16/12) Impostazioni: le tre qualità come carte con ciò che cambiano davvero e una stima delle prestazioni,
// e le anteprime dal vivo (grandezza dei pulsanti, scossa dello schermo, lingua). Solo aspetto: le scelte le salva main.js
const $ = id => document.getElementById(id);
const NOMI = { alta: 'HIGH', media: 'MEDIUM', bassa: 'LOW' };

// il peso di un livello, in unità arbitrarie: pixel disegnati × (ombre, bordi lisci) + il resto del mondo.
// Serve solo a confrontare i livelli tra loro, non è una misura
const peso = q => q.dprMax ** 2 * (1 + (q.ombre ? 0.45 : 0) + (q.antialias ? 0.15 : 0)) * (1 + q.piante / 6000 + q.nuvole / 400);

/** opzioni: QUALITA (scena.js), ora() → il livello in uso, fps() → fotogrammi al secondo misurati (0 se ancora no) */
export function collegaImpostazioni({ QUALITA, ora, fps }) {
  const box = $('o-preset');
  const disegna = () => {
    if (!box) return;
    const q0 = ora(), f0 = fps(), p0 = peso(QUALITA[q0]);
    const max = peso(QUALITA.alta);
    box.replaceChildren(...['bassa', 'media', 'alta'].map(k => {
      const q = QUALITA[k], b = document.createElement('button');
      b.type = 'button'; b.className = 'o-carta' + (k === q0 ? ' in-uso' : ''); b.setAttribute('aria-pressed', String(k === q0));
      // la stima: i fotogrammi misurati col livello in uso, scalati col peso (su un solo numero: sempre «circa»)
      const stima = f0 > 0 ? Math.min(60, Math.round(f0 * p0 / peso(q) / 5) * 5) : 0;
      b.innerHTML = `<b>${NOMI[k]}</b>
        <span class="o-peso" aria-hidden="true"><i style="--w:${(peso(q) / max).toFixed(2)}"></i></span>
        <small>${q.ombre ? 'Shadows' : 'No shadows'} · ${q.antialias ? 'smooth edges' : 'sharp pixels'} · ${q.piante} trees</small>
        <em>${k === q0 ? (f0 > 0 ? `NOW · ${Math.round(f0)} fps` : 'IN USE') : stima ? `about ${stima} fps` : 'fly once to measure'}</em>`;
      // un tocco sceglie: come l'elenco qui sotto, e ricarica il gioco
      b.addEventListener('click', () => { if (k === q0) return; const s = $('o-qualita'); s.value = k; s.dispatchEvent(new Event('change')); });
      return b;
    }));
  };
  // le carte si rifanno quando si apre il foglio o si cambia scheda (non c'è niente da tenere acceso)
  document.addEventListener('click', () => setTimeout(disegna, 60));
  disegna();

  // anteprima della grandezza dei pulsanti: la prova cresce o cala subito
  const bott = $('o-grandezza'), prova = document.querySelector('.o-bottoni');
  const giu = () => { if (prova && bott) prova.dataset.g = bott.value; };
  bott?.addEventListener('change', giu); giu();
  // anteprima della scossa: il riquadro prende un colpo con la forza scelta
  const sco = $('o-scossa'), colpo = $('o-prova-scossa');
  const scuoti = () => {
    if (!colpo) return;
    colpo.parentElement.dataset.s = sco.value;
    colpo.classList.remove('colpo'); void colpo.offsetWidth; colpo.classList.add('colpo');
  };
  sco?.addEventListener('change', scuoti);
  // la lingua: il nome per esteso, nella sua lingua
  const lin = $('o-lingua'), nota = $('o-lingua-prova');
  const dice = () => { if (lin && nota) nota.textContent = lin.selectedOptions[0]?.textContent || ''; };
  lin?.addEventListener('change', dice); dice();
}

// Aurora Squadron: Pacific 1942 — i consigli a schermo del primo volo (16/12). Chi non ha mai volato non sa che il pollice
// guida da qualunque punto dello schermo, né quando sparare: tre consigli corti, uno alla volta, che spariscono da soli quando
// il giocatore ha fatto la cosa (sterzare, puntare un nemico, sparare) e non tornano più dopo il primo abbattimento.
// Solo interfaccia: legge la partita e il comando, non scrive nulla nella simulazione né nel registro. Si ricorda in `pref`.

const VOLI_MAX = 1;   // si mostrano solo finché il pilota ha al più un volo alle spalle
const TESTI = {
  sterzo: { tocco: 'DRAG YOUR THUMB ANYWHERE TO STEER', mouse: 'MOVE THE MOUSE TO STEER', tastiera: 'ARROW KEYS OR WASD TO STEER', gamepad: 'LEFT STICK TO STEER' },
  punta: { tocco: 'TURN TOWARD THE RED MARKER', mouse: 'TURN TOWARD THE RED MARKER', tastiera: 'TURN TOWARD THE RED MARKER', gamepad: 'TURN TOWARD THE RED MARKER' },
  fuoco: { tocco: 'KEEP THE ZERO IN THE RING · HOLD FIRE', mouse: 'KEEP THE ZERO IN THE RING · HOLD CLICK', tastiera: 'KEEP THE ZERO IN THE RING · HOLD SPACE', gamepad: 'KEEP THE ZERO IN THE RING · HOLD FIRE' },
};

export function creaConsigli({ el, dispositivo, voli, visti, ricorda }) {
  let fase = 'sterzo', t = 0, mosso = 0, chiudiA = 0, attivo = true, testo = '';
  const mostra = (s, secondi = 0) => { if (s === testo) return; testo = s; el.textContent = s; el.hidden = !s; if (s) { el.classList.remove('entra'); void el.offsetWidth; el.classList.add('entra'); } chiudiA = secondi ? t + secondi : 0; };
  const finito = () => visti().includes('primo');
  return {
    // a ogni fotogramma del volo vero; ok = false quando altro è sullo schermo (kill cam, epilogo, attesa del clic)
    aggiorna(s, c, dt, ok = true) {
      if (!attivo) return;
      if (finito() || voli() > VOLI_MAX) { attivo = false; mostra(''); return; }
      if (s.scuola || !s.zeri || !s.zeri.length) { mostra(''); return; }   // la lezione ha le sue frecce; senza nemici non c'è niente da consigliare
      if (!ok) { mostra(''); return; }
      t += dt;
      if (chiudiA && t > chiudiA) { mostra(''); chiudiA = 0; if (fase === 'fine') { attivo = false; ricorda('primo'); return; } }
      const d = dispositivo();
      if (s.abbattuti > 0 && fase !== 'fine') { fase = 'fine'; mostra('ZERO DOWN! NOW FINISH THE REST', 4); return; }
      if (fase === 'fine') return;
      if (fase === 'sterzo') {
        if (t > 1) mostra(TESTI.sterzo[d] || TESTI.sterzo.tocco);
        if (Math.abs(c.sx) + Math.abs(c.sy) > 35) mosso += dt;
        if (mosso > 0.8 || t > 14) { fase = 'punta'; mostra(''); }
        return;
      }
      // il nemico vivo più vicino e quanto sta davanti
      let n = null, dm = 1e9;
      for (const z of s.zeri) { if (!z.vivo) continue; const q = Math.hypot(z.x - s.pos[0], z.y - s.pos[1], z.z - s.pos[2]); if (q < dm) { dm = q; n = z; } }
      if (!n) return;
      const cosA = ((n.x - s.pos[0]) * s.dir[0] + (n.y - s.pos[1]) * s.dir[1] + (n.z - s.pos[2]) * s.dir[2]) / (dm || 1);
      if (fase === 'punta') {
        mostra(TESTI.punta[d] || TESTI.punta.tocco);
        if (cosA > 0.93 && dm < 1200) { fase = 'fuoco'; mostra(''); }
      } else if (fase === 'fuoco') {
        if (cosA < 0.8 || dm > 1800) { fase = 'punta'; mostra(''); return; }   // l'ha perso di vista: torna a indicare dov'è
        mostra(TESTI.fuoco[d] || TESTI.fuoco.tocco);
      }
    },
    nascondi() { mostra(''); },
  };
}

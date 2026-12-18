// Aurora Squadron: Pacific 1942 — i consigli a schermo del primo volo (16/12). Chi non ha mai volato non sa che il pollice
// guida da qualunque punto dello schermo, né quando sparare: tre consigli corti, uno alla volta, che spariscono da soli quando
// il giocatore ha fatto la cosa (sterzare, puntare un nemico, sparare) e non tornano più dopo il primo abbattimento.
// Solo interfaccia: legge la partita e il comando, non scrive nulla nella simulazione né nel registro. Si ricorda in `pref`.

const VOLI_MAX = 1;   // si mostrano solo finché il pilota ha al più un volo alle spalle
const TESTI = {
  sterzo: { tocco: 'DRAG YOUR THUMB ON THE LEFT HALF OF THE SCREEN TO STEER', mouse: 'MOVE THE MOUSE TO STEER', tastiera: 'ARROW KEYS OR WASD TO STEER', gamepad: 'LEFT STICK TO STEER' },
  punta: { tocco: 'TURN TOWARD THE RED MARKER', mouse: 'TURN TOWARD THE RED MARKER', tastiera: 'TURN TOWARD THE RED MARKER', gamepad: 'TURN TOWARD THE RED MARKER' },
  fuoco: { tocco: 'KEEP THE ZERO IN THE RING · HOLD FIRE', mouse: 'KEEP THE ZERO IN THE RING · HOLD CLICK', tastiera: 'KEEP THE ZERO IN THE RING · HOLD SPACE', gamepad: 'KEEP THE ZERO IN THE RING · HOLD FIRE' },
};

import { serveBase } from './sim/volo.js';
import { amica } from './squadre.js';

// le occasioni (dal secondo volo in poi, e anche nel primo quando capitano): ognuna si dice UNA volta sola, la prima volta
// che la situazione c'è davvero (un bersaglio a terra sotto un carico di bombe, i razzi davanti a un bersaglio, poca benzina
// con una portaerei amica). Il testo cambia col dispositivo (pulsante a schermo, tasto, gamepad).
const OCCASIONI = {
  bombe: { tocco: 'BOMB RUN: FLY LOW AND LEVEL, TAP BOMB AS THE TARGET PASSES BELOW YOU', tastiera: 'BOMB RUN: FLY LOW AND LEVEL, PRESS 1 AS THE TARGET PASSES BELOW YOU', gamepad: 'BOMB RUN: FLY LOW AND LEVEL, DROP AS THE TARGET PASSES BELOW YOU' },
  razzi: { tocco: 'ROCKETS FLY STRAIGHT: LINE UP THE TARGET, THEN TAP ROCKETS', tastiera: 'ROCKETS FLY STRAIGHT: LINE UP THE TARGET, THEN PRESS 3', gamepad: 'ROCKETS FLY STRAIGHT: LINE UP THE TARGET, THEN FIRE THEM' },
  appontaggio: { tocco: 'LOW ON FUEL OR AMMO? HEAD FOR THE CARRIER, TAP GEAR AND LAND INTO THE WIND', tastiera: 'LOW ON FUEL OR AMMO? HEAD FOR THE CARRIER, PRESS G AND LAND INTO THE WIND', gamepad: 'LOW ON FUEL OR AMMO? HEAD FOR THE CARRIER, GEAR DOWN AND LAND INTO THE WIND' },
};
const COME = d => (d === 'mouse' || d === 'tastiera' ? 'tastiera' : d === 'gamepad' ? 'gamepad' : 'tocco');
const bersagliTerra = s => { const r = []; for (const a of s.aTerra || []) if (a.vivo && !amica(a.squadra)) r.push(a); for (const m of s.mezzi || []) if (m.vivo && !amica(m.squadra)) r.push(m); return r; };

// (regole 76) dal lato giapponese il nemico è un caccia americano: lo stesso che disegna nemici3d.js (indice dell'id sui quattro tipi)
const NOMI_USA = ['CORSAIR', 'MUSTANG', 'THUNDERBOLT', 'LIGHTNING'];
export function creaConsigli({ el, dispositivo, voli, visti, ricorda, giap = () => false }) {
  let fase = 'sterzo', t = 0, mosso = 0, chiudiA = 0, attivo = true, testo = '', occ = false;
  const visti_ = visti;
  const mostra = (s, secondi = 0) => { if (s === testo) return; testo = s; el.textContent = s; el.hidden = !s; el.ownerDocument.body.classList.toggle('consiglio-acceso', !!s);   // il consiglio ha la precedenza sull'avviso «ruota il telefono» (stile.css)
    if (s) { el.classList.remove('entra'); void el.offsetWidth; el.classList.add('entra'); } chiudiA = secondi ? t + secondi : 0; };
  const finito = () => visti().includes('primo');
  function primo(s, c, dt) {
      if (!s.zeri.length) { mostra(''); return; }
      const d = dispositivo();
      if (s.abbattuti > 0 && fase !== 'fine') { fase = 'fine'; mostra(`${giap() ? 'YANKEE' : 'ZERO'} DOWN! NOW FINISH THE REST`, 4); return; }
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
        const t = TESTI.fuoco[d] || TESTI.fuoco.tocco;
        mostra(giap() ? t.replace('ZERO', NOMI_USA[(n.id | 0) % 4]) : t);
      }
  }
  // una occasione per volta, controllata ogni quarto di secondo circa; appena detta si ricorda (una volta sola)
  let controllo = 0;
  function occasioni(s) {
    if (t < controllo) return; controllo = t + 0.25;
    const visti = visti_(), d = COME(dispositivo());
    const dillo = id => { if (visti.includes(id)) return false; ricorda(id); occ = true; mostra(OCCASIONI[id][d], 7); return true; };
    const O = s.ord;
    if (O && (O.b > 0 || O.g > 0 || O.r > 0)) {
      let vic = null, dm = 1e9;
      for (const b of bersagliTerra(s)) { const q = Math.hypot(b.x - s.pos[0], b.z - s.pos[2]); if (q < dm) { dm = q; vic = b; } }
      if (vic && dm < 2000 && s.pos[1] < 1500) {
        if ((O.b > 0 || O.g > 0) && dillo('bombe')) return;
        const cosA = ((vic.x - s.pos[0]) * s.dir[0] + (vic.y - s.pos[1]) * s.dir[1] + (vic.z - s.pos[2]) * s.dir[2]) / (Math.hypot(vic.x - s.pos[0], vic.y - s.pos[1], vic.z - s.pos[2]) || 1);
        if (O.r > 0 && dm < 1400 && cosA > 0.9 && dillo('razzi')) return;
      }
    }
    if (!s.carrello && !s.rulla && s.carb >= 0 && serveBase(s) && (s.terreno.piste || []).some(q => q.amica && q.ponte)) dillo('appontaggio');
  }
  return {
    // a ogni fotogramma del volo vero; ok = false quando altro è sullo schermo (kill cam, epilogo, attesa del clic)
    aggiorna(s, c, dt, ok = true) {
      if (!ok || s.scuola || !s.zeri) { mostra(''); occ = false; return; }
      t += dt;
      if (chiudiA && t > chiudiA) { mostra(''); chiudiA = 0; occ = false; if (fase === 'fine') { attivo = false; ricorda('primo'); } }
      if (attivo && (finito() || voli() > VOLI_MAX)) { attivo = false; if (!occ) mostra(''); }
      if (attivo && !occ && s.zeri.length) { primo(s, c, dt); if (testo || fase === 'sterzo') return; }   // lo sterzo viene prima di tutto
      if (!attivo && !occ && testo) return;
      if (!occ && !testo) occasioni(s);
    },
    nascondi() { mostra(''); },
  };
}

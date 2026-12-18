// Aurora Squadron: Pacific 1942 — i consigli del primo volo (16/12). Chi non ha mai volato non sa che il pollice
// guida da qualunque punto dello schermo, né quando sparare: tre consigli corti, uno alla volta, che si smettono quando
// il giocatore ha fatto la cosa (sterzare, puntare un nemico, sparare) e non tornano più dopo il primo abbattimento.
// (18/12, Davide: «basta scritte sovrascritte a schermo: le informazioni rilevanti via radio») Non sono più un cartello sulla
// scena: li dice la radio di bordo (Midway), una frase alla volta, con la stessa chat dei nemici e dei gregari (radio.js, `istruzione`).
// Solo interfaccia: legge la partita e il comando, non scrive nulla nella simulazione né nel registro. Si ricorda in `pref`.

const VOLI_MAX = 1;   // si mostrano solo finché il pilota ha al più un volo alle spalle
// Frasi da radio, in inglese come tutte le altre (ognuna ha la sua riga in ogni dizionario di src/lingua: la build lo controlla)
const TESTI = {
  sterzo: { tocco: 'Leader, drag your thumb on the left half of the screen to steer.', mouse: 'Leader, move the mouse to steer.', tastiera: 'Leader, arrow keys or WASD to steer.', gamepad: 'Leader, left stick to steer.' },
  punta: { tocco: 'Bandits ahead! Turn toward the red marker.', mouse: 'Bandits ahead! Turn toward the red marker.', tastiera: 'Bandits ahead! Turn toward the red marker.', gamepad: 'Bandits ahead! Turn toward the red marker.' },
  fuoco: { tocco: 'Keep him in the ring, Leader. Hold FIRE!', mouse: 'Keep him in the ring, Leader. Hold the click!', tastiera: 'Keep him in the ring, Leader. Hold SPACE!', gamepad: 'Keep him in the ring, Leader. Hold fire!' },
  fine: 'That\'s one down! Now finish the rest, Leader.',
};
const COOLDOWN = 20;   // secondi: la stessa frase non si ripete prima (il bersaglio entra ed esce dall'anello, la frase resta una)

import { serveBase } from './sim/volo.js';
import { amica } from './squadre.js';

// le occasioni (dal secondo volo in poi, e anche nel primo quando capitano): ognuna si dice UNA volta sola, la prima volta
// che la situazione c'è davvero (un bersaglio a terra sotto un carico di bombe, i razzi davanti a un bersaglio, poca benzina
// con una portaerei amica). Il testo cambia col dispositivo (pulsante a schermo, tasto, gamepad).
const OCCASIONI = {
  bombe: { tocco: 'Bomb run, Leader: stay low and level, tap BOMB as the target passes under you.', tastiera: 'Bomb run, Leader: stay low and level, press 1 as the target passes under you.', gamepad: 'Bomb run, Leader: stay low and level, drop as the target passes under you.' },
  razzi: { tocco: 'Rockets fly straight, Leader. Line up the target, then tap ROCKETS.', tastiera: 'Rockets fly straight, Leader. Line up the target, then press 3.', gamepad: 'Rockets fly straight, Leader. Line up the target, then fire them.' },
  appontaggio: { tocco: 'Low on fuel or ammo? Head for the carrier, tap GEAR and land into the wind.', tastiera: 'Low on fuel or ammo? Head for the carrier, press G and land into the wind.', gamepad: 'Low on fuel or ammo? Head for the carrier, gear down and land into the wind.' },
};
// tutte le frasi che questo file può dire (le prove controllano che ognuna abbia la riga in ogni dizionario di src/lingua)
export const FRASI_CONSIGLI = [...new Set([...Object.values(TESTI.sterzo), ...Object.values(TESTI.punta), ...Object.values(TESTI.fuoco), TESTI.fine, ...Object.values(OCCASIONI).flatMap(o => Object.values(o))])];
const COME = d => (d === 'mouse' || d === 'tastiera' ? 'tastiera' : d === 'gamepad' ? 'gamepad' : 'tocco');
const bersagliTerra = s => { const r = []; for (const a of s.aTerra || []) if (a.vivo && !amica(a.squadra)) r.push(a); for (const m of s.mezzi || []) if (m.vivo && !amica(m.squadra)) r.push(m); return r; };

// di(frase, secondi): la radio dice la frase (radio.js, istruzione). `testo` è il consiglio in corso (serve alla macchina a stati qui sotto), non un cartello.
export function creaConsigli({ di, dispositivo, voli, visti, ricorda }) {
  let fase = 'sterzo', t = 0, mosso = 0, chiudiA = 0, attivo = true, testo = '', occ = false;
  const dette = new Map();   // frase → quando è stata detta (tempo di questo oggetto)
  const visti_ = visti;
  const mostra = (s, secondi = 0) => {
    if (s === testo) return;
    testo = s;
    if (s && t - (dette.get(s) ?? -1e9) >= COOLDOWN) { dette.set(s, t); di(s); }
    chiudiA = secondi ? t + secondi : 0;
  };
  const finito = () => visti().includes('primo');
  function primo(s, c, dt) {
      if (!s.zeri.length) { mostra(''); return; }
      const d = dispositivo();
      if (s.abbattuti > 0 && fase !== 'fine') { fase = 'fine'; mostra(TESTI.fine, 4); return; }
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

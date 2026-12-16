// Pacific 1942 — le emergenze del giocatore (16/12): il fuoco al motore e il lancio col paracadute. Simulazione: niente Math che
// cambia da un motore all'altro (vedi prova.mjs).
//   fuoco     parte quando un colpo porta la salute sotto FUOCO.soglia (non nel facile: lì non si scende sotto saluteMin). Brucia la
//             salute piano; si spegne picchiando (muso sotto −24°, sopra la velocità di crociera) per 2,5 s di fila (in totale, il
//             conteggio cala piano se si esce dalla picchiata), o appena le ruote toccano la pista.
//   lancio    tasto J / pulsante BAIL OUT, con il fuoco o con la salute sotto 15, a più di 60 m dal suolo. L'aereo è perso (conta come
//             un abbattuto), il pilota cade libero, apre il paracadute a 130 m dal suolo e scende piano. Toccato terra o mare, dopo 5 s
//             ricompare in volo (ricompari()). Nel frattempo è invulnerabile: la partita è in «fermo» come dopo un abbattimento.
import { quotaSolida } from './mondo.js';
import { abbattiGiocatore } from './nemici.js';

export const SALTA = 32768;
export const FUOCO = { soglia: 30, danno: 0.015, passiSpegni: 150, picchiata: -0.4, saltaMin: 15, quotaMin: 60 };
export const SALTO = { apre: 130, discesa: 7.5, caduta: 100, attesa: 300, tetto: 6000 };

export function accendiFuoco(s) {
  if (s.fuoco) return;
  s.fuoco = 1; s.spegni = 0;
  s.eventi.push('fuoco');
}

// ogni passo di volo (non in «fermo»)
export function passoEmergenza(s, cmd) {
  if (s.fuoco) {
    if (s.rulla) { s.fuoco = 0; s.eventi.push('fuocoSpento'); }
    else {
      if (s.dir[1] < FUOCO.picchiata && s.vel > s.P.velCrociera) {
        if (++s.spegni >= FUOCO.passiSpegni) { s.fuoco = 0; s.spegni = 0; s.eventi.push('fuocoSpento'); }
      } else if (s.spegni > 0) s.spegni--;
      if (s.fuoco) {
        s.salute -= FUOCO.danno;
        if (s.salute <= 0) { s.fuoco = 0; abbattiGiocatore(s); }
      }
    }
  }
  if ((cmd.b & SALTA) && !s.salto && (s.fuoco || s.salute < FUOCO.saltaMin) && !s.rulla && s.salute > 0) {
    const h = s.pos[1] - quotaSolida(s.terreno, s.pos[0], s.pos[2]);
    if (h < FUOCO.quotaMin) { s.eventi.push('saltoBasso'); return; }
    // si esce dall'aereo con un po' della sua velocità (e del suo assetto): poi l'aria lo frena
    s.salto = { x: s.pos[0], y: s.pos[1], z: s.pos[2], vx: s.dir[0] * s.vel * 0.5, vy: s.dir[1] * s.vel * 0.5 + 6, vz: s.dir[2] * s.vel * 0.5, t0: s.passo, aperto: 0, fine: 0, mare: 0 };
    s.fuoco = 0; s.spegni = 0;
    s.abbattutoVolte++;
    s.fermoFino = s.passo + SALTO.tetto;   // finché non tocca il suolo (passoSalto sceglie il passo vero)
    s.eventi.push('salto');
  }
}

// ogni passo mentre si è in «fermo» e si sta cadendo (chiamato da volo.js)
export function passoSalto(s) {
  const z = s.salto;
  if (!z || z.fine) return;
  const dt = 1 / 60;
  const suolo = quotaSolida(s.terreno, z.x, z.z), h = z.y - suolo;
  if (!z.aperto) {
    z.vy -= 9.8 * dt;
    if (z.vy < -SALTO.caduta) z.vy = -SALTO.caduta;
    z.vx *= 0.99; z.vz *= 0.99;
    if (h <= SALTO.apre) { z.aperto = s.passo; s.eventi.push('paracadute'); }
  } else {
    z.vy += (-SALTO.discesa - z.vy) * 0.04;     // la calotta frena: in un secondo o due si scende piano
    z.vx *= 0.97; z.vz *= 0.97;
    z.vx += 0.012; z.vz += 0.004;                // un filo di vento
  }
  z.x += z.vx * dt; z.y += z.vy * dt; z.z += z.vz * dt;
  if (z.aperto && s.difficile) { s.pos[0] = z.x; s.pos[1] = z.y; s.pos[2] = z.z; }   // i nemici mirano al pilota
  const sotto = quotaSolida(s.terreno, z.x, z.z);
  if (z.y <= sotto) {
    z.y = sotto; z.fine = s.passo; z.mare = sotto < 0.6 ? 1 : 0;
    s.fermoFino = s.passo + SALTO.attesa;
    s.eventi.push(z.mare ? 'salvoMare' : 'salvoTerra');
  }
}

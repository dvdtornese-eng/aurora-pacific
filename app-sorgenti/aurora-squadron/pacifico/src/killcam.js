// Aurora Squadron: Pacific 1942 — la kill cam (16/12). Quando abbatti un caccia o affondi una nave la camera lascia per un
// attimo il tuo aereo e gira attorno al bersaglio, al rallentatore, con le bande del cinema. Si salta con un tocco o con
// Invio. Solo grafica e tempo di gioco: niente di questo entra nei comandi registrati né nell'impronta, quindi il replay
// resta identico (i passi della simulazione sono gli stessi, passano solo più lenti).
//
// Non è mai troppo frequente: una pausa minima fra una e l'altra (più lunga per i caccia, che cadono a decine), niente nei
// primi secondi, niente se sei stato colpito da poco, se il bersaglio è lontano o se il volo sta finendo. Con «movimento
// ridotto» del sistema o l'opzione spenta non parte.

const TIPI = {
  // durata e rallentatore in secondi veri; giro = quanti radianti gira attorno; d = distanza, su = quota sopra il bersaglio
  aereo: { durata: 1.7, lento: 0.22, lentoFino: 1.0, giro: 0.9, d: 62, su: 14, fov: 46, pausa: 18, testo: 'SPLASH ONE', maxD: 900 },
  nave: { durata: 2.8, lento: 0.28, lentoFino: 1.7, giro: 0.8, d: 230, su: 70, fov: 42, pausa: 9, testo: 'SHIP SUNK', maxD: 3500 },
  // (16/12) la camera segue l'ordigno lanciato (siluro o bombe) fino all'impatto: `arma` = dura finché c'è, poi ancora 1,3 s sul colpo
  arma: { durata: 9, lento: 0.45, lentoFino: 8, giro: 0.6, d: 34, su: 9, fov: 52, pausa: 5, testo: 'WEAPON AWAY', maxD: 200, arma: 1 },
  portaerei: { durata: 3.4, lento: 0.25, lentoFino: 2.2, giro: 0.9, d: 300, su: 90, fov: 42, pausa: 9, testo: 'CARRIER SUNK', maxD: 4500 },
};

export function creaKillCam({ scena, radice, testo }) {
  const menoMoto = matchMedia('(prefers-reduced-motion: reduce)');
  let acceso = true;
  let c = null;                 // la ripresa in corso
  let ultima = -100;            // quando è finita l'ultima (tempo di gioco)
  const pos = [0, 0, 0], mira = [0, 0, 0];

  function ferma() {
    if (!c) return;
    c = null;
    scena.cinepresa(null);
    radice.hidden = true; radice.classList.remove('dentro');
  }

  // bersaglio: un oggetto con x, y, z che la simulazione continua a muovere (un aereo che cade), o un punto fermo
  function proponi(tipo, bersaglio, partita, tempo, { replay = false, colpitoDa = 0, scuola = false, finito = null, testoCam = '' } = {}) {
    const T = TIPI[tipo];
    if (!acceso || c || !T || menoMoto.matches || scuola || !bersaglio) return false;
    if (partita.finitoAl >= 0 || partita.passo < 600) return false;          // niente alla fine del volo né subito dopo il via
    if (tempo - ultima < (replay ? T.pausa * 0.4 : T.pausa)) return false;
    if (tempo - colpitoDa < 2.5) return false;                               // se ti stanno sparando devi vedere
    const dx = bersaglio.x - partita.pos[0], dy = bersaglio.y - partita.pos[1], dz = bersaglio.z - partita.pos[2];
    if (dx * dx + dy * dy + dz * dz > T.maxD * T.maxD) return false;
    // da che parte si gira: dal lato del giocatore, così nell'inquadratura c'è anche il suo traccianti
    const l = Math.hypot(dx, dz) || 1;
    c = { T, b: bersaglio, t: 0, a0: Math.atan2(-dx / l, dz / l), verso: (partita.passo & 1) ? 1 : -1, finito, chiuso: -1, alfa: 1, ox: bersaglio.x, oy: bersaglio.y, oz: bersaglio.z, k: T.lento };
    testo.textContent = testoCam || T.testo;
    radice.hidden = false; void radice.offsetWidth; radice.classList.add('dentro');
    metti();
    return true;
  }

  function metti() {
    const { T, b } = c;
    // il bersaglio che cade e sparisce (y < -10) si lascia dov'era
    // (17/12) al rallentatore la simulazione fa un passo ogni 3-4 fotogrammi e il bersaglio si disegna INTERPOLATO tra il passo di prima e
    // quello di adesso (alfa): la camera guardava la posizione del passo, non quella disegnata, e a scatti il bersaglio tremava nel quadro
    // e si fermava. Ora usa la stessa interpolazione (ox, oy, oz sono la posizione del passo prima; chi non li ha resta com'era)
    const al = c.alfa, interp = al < 1 && b.ox !== undefined;
    if (T.arma || (b.vivo !== undefined && b.y > -10)) {
      c.ox = interp ? b.ox + (b.x - b.ox) * al : b.x; c.oy = interp ? b.oy + (b.y - b.oy) * al : b.y; c.oz = interp ? b.oz + (b.z - b.oz) * al : b.z;
    }
    const f = Math.min(1, c.t / T.durata), ang = c.a0 + c.verso * T.giro * (f * f * (3 - 2 * f) - 0.5);
    const d = T.d * (1.1 - 0.25 * f);
    pos[0] = c.ox + Math.sin(ang) * d; pos[2] = c.oz - Math.cos(ang) * d;
    pos[1] = Math.max(6, c.oy + T.su * (1 - 0.3 * f));
    mira[0] = c.ox; mira[1] = Math.max(2, c.oy); mira[2] = c.oz;
    scena.cinepresa({ pos, mira, fov: T.fov, scossa: f < 0.25 ? 0.5 : 0.12, mano: 0.8, vento: 0 });
  }

  // un fotogramma, dt in secondi veri; restituisce il fattore di tempo da dare alla simulazione (1 = normale)
  function avanza(dt, tempo) {
    if (!c) return 1;
    c.t += dt;
    const { T } = c;
    if (T.arma && c.chiuso < 0 && c.finito && c.finito()) c.chiuso = c.t + 1.3;   // l'ordigno è arrivato: ancora un attimo sull'impatto
    if (c.t >= T.durata || (c.chiuso >= 0 && c.t >= c.chiuso)) { ferma(); ultima = tempo; return 1; }
    c.k = T.arma ? T.lento : c.t < T.lentoFino ? T.lento : T.lento + (1 - T.lento) * (c.t - T.lentoFino) / (T.durata - T.lentoFino);
    metti();
    return c.k;
  }

  return {
    proponi, avanza,
    // dopo i passi della simulazione, con la frazione di passo che si disegna: rimette la camera sul bersaglio come si vede
    aggiorna: alfa => { if (c) { c.alfa = alfa; metti(); } },
    ferma: () => { const era = !!c; ferma(); if (era) ultima = 0; },   // saltata o interrotta: la pausa riparte da zero
    attiva: () => !!c,
    abilita: si => { acceso = !!si; if (!acceso) ferma(); },
    azzera: () => { ferma(); ultima = -100; },
  };
}

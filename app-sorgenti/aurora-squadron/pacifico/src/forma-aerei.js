// Aurora Squadron: Pacific 1942 — la FORMA degli aerei del giocatore (17/12, Atlante, «stabilizzare le proporzioni»).
// Solo dati e una funzione, niente three.js (si legge anche da Node).
//
// Davide (17/12): le proporzioni degli aerei devono essere giuste. I modelli di Meshy hanno spesso l'ala o la fusoliera
// sbagliata (SBD: ala corta e fusoliera lunga 1,09 volte l'apertura, vero 0,80; Zero e TBF fusoliere lunghe 10-15%).
// Ogni scheda può dire `forma: { x, z }`: di quanto si allarga l'aereo (x, lungo le ali) e si allunga (z) rispetto al file
// com'è stato preparato (`preparazione`). Cosa succede:
//   - il modello .glb è già rifatto così (strumenti/forma-aereo.mjs scrive la scala del nodo, in modo ripetibile);
//   - tutte le misure della scheda (occhi, attacchi, bocche, eliche, tettuccio, carichi) restano scritte nel riferimento
//     di PRIMA, quello della preparazione, e qui vengono portate nel riferimento finale: la scheda che leggono tutti
//     (SCHEDA, AEREI_GIOCO in index.js) ha già i numeri nuovi;
//   - la forma resta in `scheda.forma` (e FORMA[id]) per chi ha tabelle sue per aereo (rullaggio.js, scena.js).
// Le misure VERE (apertura, lunghezza, altezza dei veri aerei) e le tolleranze stanno in strumenti/controlla-forma.mjs.
const per = (v, fx, fz) => [v[0] * fx, v[1], v[2] * fz];

export function conForma(s) {
  const f = s.forma;
  if (!f) return s;
  const fx = f.x || 1, fz = f.z || 1;
  const t = s.tettuccio, c = s.carico;
  return {
    ...s,
    occhi: per(s.occhi, fx, fz),
    attacchi: Object.fromEntries(Object.entries(s.attacchi).map(([k, v]) => [k, per(v, fx, fz)])),
    bocche: s.bocche.map(v => per(v, fx, fz)),
    eliche: s.eliche.map(e => ({ ...e, x: e.x * fx, z: e.z * fz })),
    tettuccio: t && {
      ...t, da: t.da * fz, arco: t.arco * fz, a: t.a * fz, pilotaZ: t.pilotaZ * fz, xmax: t.xmax * fx,
      archi: t.archi.map(z => z * fz), bordo: t.bordo.map(([z, y]) => [z * fz, y]),
    },
    carico: c && {
      ...c, z: c.z * fz, zr: c.zr * fz,
      ...(c.siluro ? { siluro: { ...c.siluro, z: c.siluro.z * fz } } : {}),
      ala: c.ala.map(([x, y]) => [x * fx, y]),
      stazioni: Object.fromEntries(Object.entries(c.stazioni).map(([k, a]) => [k, a.map(x => x * fx)])),
    },
  };
}

// (17/12) lo stesso per i modelli della BATTAGLIA (nemici, gregari, parcheggiati: aereo-<nome>.glb, grafica/flotta.js): di quanto si
// accorcia la fusoliera (z) dopo aver messo l'apertura vera. Zero 0,839 → 0,755 (vero), Zero grigio 0,816, TBF 0,844 → 0,738.
// Le tabelle che parlano di quei modelli con misure in metri (scatole del carrello, dischi delle eliche in grafica/carrelli.js)
// sono state scritte PRIMA: carrelli.js le porta al nuovo riferimento con questo numero.
export const LUNGO_BATTAGLIA = { zero: 0.9, zero2: 0.925, tbf: 0.875 };

// Aurora Squadron: Pacific 1942 — la FIRMA dei motori (16/12): un livello sintetizzato che sta sopra i campioni dei motori e
// dà a ogni motore il suo carattere, così si riconosce a orecchio chi sta passando a bassa quota.
//  · scarico: la frequenza di scoppio (cilindri/2 × giri/s) e le sue armoniche, passa-basso; più cilindri = più fitto e più liscio;
//  · grumo: il «potato-potato» dei radiali (i cilindri non scoppiano alla stessa distanza): il volume dello scarico gira alla
//    frequenza dei giri; i monofila da 9 cilindri sono i più grumosi, i V12 quasi niente;
//  · pale: il passaggio delle pale dell'elica (pale × giri/s), un battito cupo; l'elica a 4 pale è più grave e piena;
//  · sovralimentatore: nei V12 (Merlin, Allison) un sibilo acuto che sale coi giri; l'Allison del P-38 è doppio (due motori che battono);
//  · più motori (bimotore, quadrimotore): copie leggermente fuori giri tra loro, il battimento lento dei motori non sincronizzati.
// Giri: da rpm[0] (minimo) a rpm[1] (tutto gas). Numeri tipici d'epoca; [DA VERIFICARE] il resto è carattere, non misura.
export const MOTORI = {
  merlin:  { cil: 12, rpm: [900, 3000], pale: 4, grumo: 0.08, sibilo: 1, scuro: 1700, nome: 'Merlin V12' },
  allison: { cil: 12, rpm: [900, 3000], pale: 3, grumo: 0.1, sibilo: 0.45, scuro: 1500, nome: 'Allison V-1710', motori: 2 },
  r2800:   { cil: 18, rpm: [550, 2400], pale: 3, grumo: 0.35, sibilo: 0, scuro: 800, sub: 0.55, pg: 0.75, nome: 'R-2800 doppia stella' },   // Corsair: cupo e possente (giri bassi, sub-ottava, pale piene)
  r2800t:  { cil: 18, rpm: [700, 2700], pale: 4, grumo: 0.3, sibilo: 0, scuro: 1150, nome: 'R-2800 turbo' },
  sakae:   { cil: 14, rpm: [900, 3000], pale: 3, grumo: 0.3, sibilo: 0, scuro: 2700, luce: 0.14, pg: 0.22, nome: 'Sakae (Nakajima NK1C)' },   // Zero: leggero e acuto (giri alti, aria, poche pale)
  homare:  { cil: 18, rpm: [800, 2850], pale: 4, grumo: 0.22, sibilo: 0, scuro: 1450, luce: 0.05, pg: 0.5, nome: 'Homare' },   // Jfight: pieno e rotondo, a metà strada
  kinsei:  { cil: 14, rpm: [700, 2500], pale: 3, grumo: 0.42, sibilo: 0, scuro: 1450, nome: 'Kinsei' },
  r2600:   { cil: 14, rpm: [700, 2600], pale: 3, grumo: 0.4, sibilo: 0, scuro: 1100, nome: 'R-2600 Cyclone' },
  r1820:   { cil: 9, rpm: [600, 2300], pale: 3, grumo: 0.8, sibilo: 0, scuro: 1000, nome: 'Wright R-1820 Cyclone' },
};
// aereo del giocatore (id del gioco) → motore, e modello dei battaglioni (sim/battaglia.js MODELLI_BATTAGLIA) → motore e quanti
export const MOTORE_AEREO = { p51: 'merlin', p38: 'allison', f4u: 'r2800', p47: 'r2800t', a6m: 'sakae', jfight: 'homare', tbf: 'r2600', sbd: 'r1820', f6f: 'r2800' };
export const MOTORE_MODELLO = { zero: ['sakae', 1], b5n: ['sakae', 1], d3a: ['kinsei', 1], g3m: ['kinsei', 2], b17: ['r1820', 4], f4f: ['r2800t', 1], f4u: ['r2800', 1], p51: ['merlin', 1], p38: ['allison', 2], tbf: ['r2600', 1], sbd: ['r1820', 1], jfight: ['homare', 1], f6f: ['r2800', 1] };

export function creaFirma(ctx, uscita, tipo, molti = 1) {
  const S = MOTORI[tipo] || MOTORI.sakae, n = Math.max(S.motori || 1, molti);
  const out = ctx.createGain(); out.gain.value = 0; out.connect(uscita);
  const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = S.scuro; lp.Q.value = 0.7; lp.connect(out);
  const motori = [];
  for (let k = 0; k < n; k++) {
    const dis = 1 + (k - (n - 1) / 2) * 0.017;   // non sincronizzati: 1,7% di scarto tra un motore e l'altro (battimenti lenti)
    const sc = ctx.createOscillator(); sc.type = 'sawtooth';
    const gs = ctx.createGain(); gs.gain.value = 0.5 / Math.sqrt(n);
    const sc2 = ctx.createOscillator(); sc2.type = 'square'; const gs2 = ctx.createGain(); gs2.gain.value = 0.18 / Math.sqrt(n);   // la seconda armonica «quadra»: il ruvido
    // il grumo: il volume dello scarico gira alla frequenza dei giri
    const gr = ctx.createGain(); gr.gain.value = 1 - S.grumo * 0.5;
    const lfo = ctx.createOscillator(); lfo.type = 'sine'; const lfoG = ctx.createGain(); lfoG.gain.value = S.grumo * 0.5; lfo.connect(lfoG); lfoG.connect(gr.gain);
    sc.connect(gs); sc2.connect(gs2); gs.connect(gr); gs2.connect(gr); gr.connect(lp);
    // le pale: un battito cupo
    const pa = ctx.createOscillator(); pa.type = 'triangle'; const gp = ctx.createGain(); gp.gain.value = 0.42 * (S.pg ?? 1) / Math.sqrt(n); pa.connect(gp); gp.connect(out);
    let sib = null;
    if (S.sibilo) { sib = ctx.createOscillator(); sib.type = 'sine'; const gb = ctx.createGain(); gb.gain.value = 0.012 * S.sibilo / Math.sqrt(n); sib.connect(gb); gb.connect(out); sib.start(); }
    // sub-ottava (i radiali grandi) e aria (i motori leggeri e alti)
    let su = null, lu = null;
    if (S.sub) { su = ctx.createOscillator(); su.type = 'sine'; const g = ctx.createGain(); g.gain.value = S.sub * 0.4 / Math.sqrt(n); su.connect(g); g.connect(out); su.start(); }
    if (S.luce) { lu = ctx.createOscillator(); lu.type = 'triangle'; const g = ctx.createGain(); g.gain.value = S.luce / Math.sqrt(n); lu.connect(g); g.connect(out); lu.start(); }
    sc.start(); sc2.start(); lfo.start(); pa.start();
    motori.push({ sc, sc2, lfo, pa, sib, su, lu, dis });
  }
  let rate = 1;
  const t = () => ctx.currentTime;
  return {
    tipo, nome: S.nome,
    // giri 0..1 (minimo..tutto gas, oltre 1 col motore tirato), gain 0..1, rate = Doppler (1 = fermo)
    imposta(giri, gain, r = 1) {
      rate = r;
      const g = Math.max(0, Math.min(1.2, giri)), rpm = S.rpm[0] + (S.rpm[1] - S.rpm[0]) * g, rev = rpm / 60;
      for (const m of motori) {
        const f = rev * (S.cil / 2) * m.dis * rate;
        m.sc.frequency.setTargetAtTime(f, t(), 0.08); m.sc2.frequency.setTargetAtTime(f * 2, t(), 0.08);
        m.lfo.frequency.setTargetAtTime(rev * m.dis * rate, t(), 0.08);
        m.pa.frequency.setTargetAtTime(rev * S.pale * m.dis * rate, t(), 0.08);
        if (m.su) m.su.frequency.setTargetAtTime(f * 0.5, t(), 0.08);
        if (m.lu) m.lu.frequency.setTargetAtTime(f * 3, t(), 0.08);
        if (m.sib) m.sib.frequency.setTargetAtTime(rev * S.cil * 0.5 * 4.2 * m.dis * rate, t(), 0.1);
      }
      lp.frequency.setTargetAtTime((S.scuro + 900 * g) * rate, t(), 0.1);
      out.gain.setTargetAtTime(globalThis.__SENZA_FIRMA ? 0 : gain, t(), 0.1);   // __SENZA_FIRMA: solo per il confronto prima/dopo delle prove
    },
    uscita: out,
    fine() { out.gain.setTargetAtTime(0, t(), 0.1); setTimeout(() => { for (const m of motori) for (const o of [m.sc, m.sc2, m.lfo, m.pa, m.sib, m.su, m.lu]) try { o?.stop(); } catch { /* già fermo */ } out.disconnect(); }, 600); },
  };
}

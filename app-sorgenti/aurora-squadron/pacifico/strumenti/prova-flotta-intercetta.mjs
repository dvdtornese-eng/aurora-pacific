// Prova della difesa della flotta con un pilota automatico che abbatte un attaccante ogni N passi (di base 240): node prova-flotta-intercetta.mjs [N]
import { nuovaPartita, passo } from '../src/sim/volo.js';
import { MISSIONI, stelleMissione } from '../src/sim/missioni.js';
const ogni = +process.argv[2] || 240;
for (const m of MISSIONI.filter(m => m.eventi.some(e => e.tipo === 'flotta'))) {
  const r = [];
  for (const seme of [1, 2, 3]) {
    const s = nuovaPartita(seme, 'dogfight', { missione: m.id });
    for (let i = 0; i < 60 * 400 && s.finitoAl < 0; i++) {
      s.pos[0] = 6000; s.pos[1] = 1200; s.pos[2] = 6000; s.invulnerabileFino = 1e9;
      passo(s, { sx: 0, sy: 0, b: 8 }); s.eventi.length = 0; s.lampi.length = 0;
      if (s.passo % ogni === 0) {
        // abbatte l'attaccante più vicino alla nave (bombardieri e siluranti), come un pilota che intercetta, ma non dopo lo sgancio
        let t = null, dm = 1e12; const N = s.terreno.piste.find(q => q.ponte), cx = (N.ax + N.bx) / 2, cz = (N.az + N.bz) / 2;
        for (const a of s.stormo) if (a.vivo && a.squadra === 0 && a.ruolo === 1 && !a.aCasa) { const d = (a.x - cx) ** 2 + (a.z - cz) ** 2; if (d < dm && d < 3500 ** 2) { dm = d; t = a; } }
        if (!t) t = s.zeri.find(z => z.vivo);
        if (t) s.colpi.push({ x: t.x, y: t.y, z: t.z, vx: 0.01, vy: 0, vz: 0, fine: s.passo + 3, danno: 1e6 });
      }
    }
    r.push(`${s.nave.salute}%${s.esito === 1 ? 'V' : s.esito === -1 ? 'X' : '?'}`);
  }
  console.log(m.id, 'd' + m.difficolta, r.join(' '));
}

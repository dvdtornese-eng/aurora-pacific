// Scrive prove/nucleo/oro/volo-lontano.json: l'impronta di gira() del gioco di oggi (src/sim/nemici.js) più la sua legge della
// velocità (le tre righe di pilotaZero, copiate qui perché nel gioco non sono una funzione), su 6000 passi a seme.
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
const qui = import.meta.dirname, SIM = join(qui, '../../../app-sorgenti/aurora-squadron/pacifico/src/sim');
const { rng, impronta, clamp } = await import(join(SIM, 'numeri.js'));
const { gira, GIRA_CACCIA, GIRA_BOMBARDIERE } = await import(join(SIM, 'nemici.js'));
const seme = 20261221, r = rng(seme), dt = 1 / 60, v = [];
for (const [o, virata] of [[GIRA_CACCIA, 0.72], [GIRA_CACCIA, 0.5], [GIRA_BOMBARDIERE, 0.2]]) {
  const z = { x: 0, y: 1500, z: 0, fx: 0, fy: 0, fz: -1, vel: 92, bancata: 0, carico: 1 };
  let D = [0, 0, -1], vv = 92;
  for (let i = 0; i < 2000; i++) {
    if (i % 90 === 0) {
      const a = r() * 2 - 1, b = r() * 2 - 1, c = r() * 2 - 1, l = Math.sqrt(a * a + b * b + c * c) || 1;
      D = [a / l, b / l, c / l]; vv = 60 + r() * 80;
    }
    if (i % 500 === 250) D = [-z.fx, -z.fy, -z.fz];   // esattamente dietro
    gira(z, D, virata, dt, o);
    const costo = z.carico > 1.5 ? (z.carico - 1.5) * 0.9 : 0;
    z.vel += ((vv - z.vel) * 0.8 - 9.8 * z.fy * 0.6 - costo) * dt;
    z.vel = clamp(z.vel, 55, 150);
    z.x += z.fx * z.vel * dt; z.y += z.fy * z.vel * dt; z.z += z.fz * z.vel * dt;
    v.push(z.x, z.y, z.z, z.fx, z.fy, z.fz, z.vel, z.bancata, z.carico);
  }
}
writeFileSync(join(qui, '../../prove/nucleo/oro/volo-lontano.json'),
  JSON.stringify({ seme, passi: v.length / 9, impronta: impronta(v).toString(16).padStart(8, '0') }, null, 1) + '\n');
console.log('scritto prove/nucleo/oro/volo-lontano.json');

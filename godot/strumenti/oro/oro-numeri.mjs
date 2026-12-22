// Scrive prove/nucleo/oro/numeri.json: le impronte dei numeri del gioco di oggi (src/sim/numeri.js), che Godot deve ripetere uguali.
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
const qui = import.meta.dirname, SIM = join(qui, '../../../app-sorgenti/aurora-squadron/pacifico/src/sim');
const { sen, cos, atan2, rng, hash2, impronta } = await import(join(SIM, 'numeri.js'));
const hex = v => impronta(v).toString(16).padStart(8, '0');
const trig = []; for (let x = -12; x < 12; x += 0.0625) trig.push(sen(x), cos(x), atan2(x, 1.7 - x * 0.3));
const seme = 20261222, r = rng(seme), caso = Array.from({ length: 500 }, r);
const hash = Array.from({ length: 500 }, (_, i) => hash2(i * 37 - 900, i * 101 - 7000, i));
writeFileSync(join(qui, '../../prove/nucleo/oro/numeri.json'), JSON.stringify({ seme, trig: hex(trig), caso: hex(caso), hash: hex(hash) }, null, 1) + '\n');
console.log('scritto prove/nucleo/oro/numeri.json');

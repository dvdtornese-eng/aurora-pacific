// Prova (senza browser) dei consigli a schermo (src/consigli.js): il primo volo e le occasioni di bombe, razzi e appontaggio,
// ognuna una volta sola.   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-consigli.mjs
import { creaConsigli } from '../src/consigli.js';
let errori = 0; const ok = (c, si, d = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${c} ${d}`); if (!si) errori++; };
const el = { hidden: true, textContent: '', classList: { add() {}, remove() {} }, offsetWidth: 0 };
const mem = new Set();
const nuovo = (voli, disp = 'tocco') => creaConsigli({ el, dispositivo: () => disp, voli: () => voli, visti: () => [...mem], ricorda: id => mem.add(id) });
const base = () => ({ scuola: false, zeri: [], pos: [0, 800, 0], dir: [1, 0, 0], abbattuti: 0, ord: { b: 4, g: 2, r: 8 }, aTerra: [], mezzi: [], carb: 1, carrello: 0, rulla: 0, cartucce: 100, ordPieno: { b: 4, g: 2, r: 8 }, terreno: { piste: [] } });
const passa = (c, s, sec) => { for (let i = 0; i < sec * 20; i++) c.aggiorna(s, { sx: 0, sy: 0 }, 0.05, true); };
// 1) bombe: secondo volo, un camion nemico sotto
let c = nuovo(3), s = base(); s.mezzi = [{ vivo: 1, squadra: 0, x: 900, y: 0, z: 0 }];
passa(c, s, 1); ok('bombe: consiglio al bersaglio a terra', /BOMB RUN.*TAP BOMB/.test(el.textContent), el.textContent);
passa(c, s, 8); ok('bombe: sparisce da solo', el.hidden);
passa(c, s, 3); ok('bombe: non torna (una volta sola)', el.hidden && mem.has('bombe'));
// 2) razzi: bombe finite, bersaglio dritto davanti
c = nuovo(3, 'tastiera'); s = base(); s.ord = { b: 0, g: 0, r: 8 }; s.mezzi = [{ vivo: 1, squadra: 0, x: 900, y: 0, z: 0 }]; s.pos[1] = 300;
passa(c, s, 1); ok('razzi: consiglio (tastiera: PRESS 3)', /ROCKETS.*PRESS 3/.test(el.textContent), el.textContent);
passa(c, s, 8);
// 3) appontaggio: poca benzina, ponte amico
c = nuovo(3); s = base(); s.carb = 0.05; s.terreno.piste = [{ amica: 1, ponte: 1, ax: 0, az: 0, bx: 10, bz: 0 }];
passa(c, s, 1); ok('appontaggio: poca benzina con una portaerei', /CARRIER.*TAP GEAR/.test(el.textContent), el.textContent);
passa(c, s, 8); passa(c, s, 3); ok('appontaggio: una volta sola', el.hidden);
// 4) non nella scuola, e il primo volo ha la precedenza
mem.clear(); c = nuovo(3); s = base(); s.scuola = true; s.mezzi = [{ vivo: 1, squadra: 0, x: 900, y: 0, z: 0 }];
passa(c, s, 2); ok('nella scuola niente consigli', el.hidden);
c = nuovo(0); s = base(); s.zeri = [{ vivo: 1, x: 5000, y: 800, z: 0 }]; s.mezzi = [{ vivo: 1, squadra: 0, x: 900, y: 0, z: 0 }];
passa(c, s, 2); ok('primo volo: prima lo sterzo', /STEER/.test(el.textContent), el.textContent);
console.log(errori ? `${errori} NO` : 'tutto ok'); process.exit(errori ? 1 : 0);

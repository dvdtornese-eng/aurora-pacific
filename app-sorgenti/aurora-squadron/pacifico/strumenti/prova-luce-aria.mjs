// La luce nell'aria (16/12, rientra 18/12, voce ME-2): nebbia bassa del mattino, arcobaleno dopo la pioggia, raggi di sole.
// Prova in Node con three.js, senza schermo: la logica di `creaLuceAria` (src/grafica/luce-aria.js) cielo per cielo. Quello che
// si vede lo guardano prova-luce-aria-browser.mjs e prova-cielo-browser.mjs.
//   node strumenti/prova-luce-aria.mjs
import * as THREE from 'three';
import { creaLuceAria } from '../src/grafica/luce-aria.js';
import { OMBRA, QUOTA_CUMULI, applicaOmbra } from '../src/grafica/ombra-nuvole.js';
import fs from 'node:fs'; import path from 'node:path';

let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };

// il sole alla quota data (0..1 = seno dell'altezza), da est
const sole = y => new THREE.Vector3(Math.sqrt(1 - y * y), y, 0.1).normalize();
function cielo(sopra = {}) {
  return { camera: new THREE.PerspectiveCamera(), t: 100, dt: 0.1, ora: 11, L: 0, pioggia: 0, buio: 0, soleDir: sole(0.9), soleCol: new THREE.Color('#fff2d8'),
    passa: 1, foschiaCol: new THREE.Color('#dcecf7'), foschiaProg: 1, prova: null, ...sopra };
}
function nuovo() {
  const scena = new THREE.Scene(), luce = creaLuceAria(scena);
  const [nebbia, arco, raggi] = scena.children;
  return { scena, luce, nebbia, arco, raggi };
}

// 1. tre disegni in tutto, spenti finché non servono: nei cieli normali il budget del telefono (150 chiamate) non cambia
{
  const { scena, luce, nebbia, arco, raggi } = nuovo();
  ok('luce: tre disegni in tutto (nebbia, arcobaleno, raggi), tutti spenti alla nascita', scena.children.length === 3 && ![nebbia, arco, raggi].some(m => m.visible));
  luce.aggiorna(cielo());   // mezzogiorno, sereno
  ok('luce: a mezzogiorno col sereno restano spenti tutti e tre (nessuna chiamata di disegno in più)', ![nebbia, arco, raggi].some(m => m.visible), JSON.stringify(luce.stato()));
}

// 2. nebbia bassa: al mattino presto e con la foschia alta, mai sotto la pioggia
{
  const { luce, nebbia } = nuovo();
  luce.aggiorna(cielo({ ora: 6.8 }));
  const alba = nebbia.visible, forza = luce.stato().nebbia;
  luce.aggiorna(cielo({ ora: 9.5 }));
  const tardi = nebbia.visible;
  luce.aggiorna(cielo({ ora: 6.8, L: 2.5 }));
  const pioggia = nebbia.visible;
  luce.aggiorna(cielo({ ora: 12, foschiaProg: 3 }));
  const foschia = nebbia.visible;
  ok('nebbia: c\'è all\'alba (6:48), alle 9:30 è sparita, sotto la pioggia non c\'è, la foschia alta di una missione la riporta', alba && !tardi && !pioggia && foschia, `alba ${forza.toFixed(2)}`);
  const u = nebbia.material.uniforms;
  ok('nebbia: la forza arriva allo shader e il telo segue la camera a scatti di 500 m', u.fitta.value > 0.5 && nebbia.position.x % 500 === 0 && nebbia.position.z % 500 === 0);
  const piena = nebbia.geometry.drawRange.count; luce.risparmia(2); luce.aggiorna(cielo({ ora: 6.8 }));
  ok('nebbia: in risparmio (livello 2) si disegna uno strato solo invece di due', nebbia.geometry.drawRange.count * 2 === piena, `${piena} -> ${nebbia.geometry.drawRange.count}`);
}

// 3. arcobaleno: appena dopo la pioggia, sole basso e cielo che si apre; svanisce in 70 s; due archi (principale e secondario)
{
  const { luce, arco } = nuovo();
  luce.aggiorna(cielo({ pioggia: 1, L: 2, soleDir: sole(0.4), ora: 16.5 }));
  luce.aggiorna(cielo({ pioggia: 0, L: 0.3, soleDir: sole(0.4), ora: 16.5 }));
  const dopo = arco.visible, forza = luce.stato().arco;
  luce.aggiorna(cielo({ pioggia: 0, L: 0.3, soleDir: sole(0.9), ora: 12 }));
  const alto = arco.visible;
  for (let i = 0; i < 800; i++) luce.aggiorna(cielo({ pioggia: 0, L: 0.3, soleDir: sole(0.4), ora: 16.5, dt: 0.1 }));
  const dopo80 = arco.visible;
  ok('arcobaleno: compare dopo la pioggia col sole basso, non col sole alto, e dopo 80 s di sereno è sparito', dopo && !alto && !dopo80, `forza ${forza.toFixed(2)}`);
  const pos = arco.geometry.attributes.position.count, t = arco.geometry.attributes.t;
  ok('arcobaleno: due archi (38°–45,5° e il secondario 50°–55° più debole), con la coordinata del nastro e quale arco è', pos === 2 * 97 * 2 && t.itemSize === 2, `${pos} vertici`);
  const { luce: l2, arco: a2 } = nuovo();
  l2.aggiorna(cielo({ prova: { arco: 1 }, soleDir: sole(0.4) }));
  ok('arcobaleno: ?arcobaleno=1 lo forza anche col cielo secco', a2.visible && l2.stato().arco === 1);
}

// 4. raggi: sette teli, nuvole rotte e sole non troppo alto; si vedono anche di lato
{
  const { luce, raggi } = nuovo();
  luce.aggiorna(cielo({ L: 1, soleDir: sole(0.3), ora: 8.5 }));
  const rotte = raggi.visible, base = raggi.userData.base;
  luce.aggiorna(cielo({ L: 0, soleDir: sole(0.3), ora: 8.5 }));
  const sereno = raggi.visible;
  luce.aggiorna(cielo({ L: 1, soleDir: sole(0.95), ora: 12 }));
  const altoSole = raggi.visible;
  ok('raggi: sette teli con le nuvole rotte e il sole basso; col sereno o col sole alto sono spenti', rotte && !sereno && !altoSole && base.length === 7 && base.every(b => b.w === 1));
  const sh = raggi.material.fragmentShader;
  ok('raggi: il bagliore vale anche di lato (0,3 + 0,7·cos²), non solo guardando il sole', /0\.3 \+ 0\.7 \* pow\(max\(dot\(d, soleDir\), 0\.0\), 2\.0\)/.test(sh));
}

// 5. misure finali della nebbia (17/12: chiazze, mai un lenzuolo; da 900 m si vede il mare)
{
  const { nebbia } = nuovo(), sh = nebbia.material.fragmentShader;
  ok('nebbia: densità al massimo 0,6 (chiazze, mai un lenzuolo bianco)', /mix\(0\.3, 0\.6, fitta\)/.test(sh));
  ok('nebbia: da 350 a 900 m di quota sfuma del tutto (a 1200 m il mare non era un mare di latte)', /1\.0 - smoothstep\(350\.0, 900\.0, cameraPosition\.y\)/.test(sh));
}

// 6. l'ombra dei cumuli sul suolo: il pezzo di shader si aggancia davvero al Lambert di three.js (terra.js e rilievi.js lo usano), con
//    la stessa quota del mare e UNA sola mappa condivisa per riferimento (se three cambia i suoi pezzi, il suolo resterebbe senza ombra e nessuno se ne accorge)
{
  const lambert = THREE.ShaderLib.lambert.fragmentShader;
  ok('ombra dei cumuli: il Lambert di three ha ancora i due punti dove agganciarsi (`#include <common>` e `#include <opaque_fragment>`)', lambert.includes('#include <common>') && lambert.includes('#include <opaque_fragment>'));
  const s1 = { uniforms: {}, fragmentShader: lambert }, s2 = { uniforms: {}, fragmentShader: lambert };
  applicaOmbra(s1, 'vPos'); applicaOmbra(s2, 'vMondo');
  const f = s1.fragmentShader;
  ok('ombra dei cumuli: lo shader dichiara la mappa e scurisce la luce finita (36% al massimo) prima dell\'uscita, leggendo la posizione del suolo', /uniform sampler2D ombraNuv;/.test(f) && /outgoingLight \*= 1\.0 - 0\.36 \* omN;\s*\}\s*#include <opaque_fragment>/.test(f) && /vPos\.xz/.test(f) && /vMondo\.xz/.test(s2.fragmentShader));
  ok('ombra dei cumuli: le uniform sono le stesse per tutti i materiali (un cambio della mappa o della forza le raggiunge tutte)', s1.uniforms.ombraNuv === OMBRA.ombraNuv && s2.uniforms.forzaOmbra === OMBRA.forzaOmbra && s1.uniforms.soleOmbra === s2.uniforms.soleOmbra);
  const mare = fs.readFileSync(path.join(import.meta.dirname, '../src/grafica/mare.js'), 'utf8');
  ok('ombra dei cumuli: il suolo la legge alla stessa quota del mare (500 m)', QUOTA_CUMULI === 500 && /soleDir\.xz \* \(500\.0 \/ max\(soleDir\.y, 0\.25\)\)/.test(mare));
}

console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);

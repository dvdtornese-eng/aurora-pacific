// Le onde vere del mare (16/12, rientrano 18/12, voce MA, solo grafica): il mare ha una maglia ad anelli (fitta vicino alla camera) e il suo
// vertex shader alza e abbassa i vertici con due onde lunghe; `grafica/onda.js` ha la STESSA formula per chi galleggia (le navi).
// Prova in Node con three.js, senza schermo: la maglia vera (`creaMare`) e che la formula dello shader e quella di onda.js siano uguali.
// Quello che si vede lo guarda foto-mare-browser.mjs.   node strumenti/prova-onda.mjs
import * as THREE from 'three';
import fs from 'node:fs'; import path from 'node:path';
import { creaMare } from '../src/grafica/mare.js';
import { creaMondo } from '../src/sim/mondo.js';
import { glslAria, UNIFORMI_ATM } from '../src/grafica/atmosfera.js';
import { ONDA, altezzaOnda, ondaScafo, AFFONDO_TEMPESTA } from '../src/grafica/onda.js';

let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };
const leggi = f => fs.readFileSync(path.join(import.meta.dirname, '..', f), 'utf8');

const comuni = { nebbiaCol: { value: new THREE.Color('#aaaaaa') }, nebbiaDens: { value: 0.0001 }, tempo: { value: 0 }, ...UNIFORMI_ATM };
const mare = creaMare(creaMondo(1), { nebbia: 0.0001 }, comuni, { zenit: '#4488ff', cielo: '#88aaff', foschia: '#cccccc', oceano: '#114477', sabbia: '#bfb08c', sole: '#ffffff' },
  new THREE.Vector3(0, 1, 0), `uniform vec3 nebbiaCol; uniform float nebbiaDens;\n${glslAria('nebbiaCol', 'nebbiaDens')}`);

// 1. la maglia: anelli attorno al centro, uno ogni 28 m fino a 700 m, poi sempre più larghi fino a 30 km; circa 10.000 triangoli
{
  const pos = mare.geometry.attributes.position, tri = mare.geometry.index.count / 3;
  const raggi = new Set(); let max = 0;
  for (let i = 0; i < pos.count; i++) { const r = Math.round(Math.hypot(pos.getX(i), pos.getZ(i))); raggi.add(r); max = Math.max(max, r); }
  const r = [...raggi].sort((a, b) => a - b), vicini = r.filter(x => x <= 700);
  const passoMax = Math.max(...vicini.slice(1).map((x, i) => x - vicini[i]));
  ok('maglia: circa 10.000 triangoli (non una lastra di due), 96 spicchi per anello', tri > 9000 && tri < 11000 && (pos.count - 1) % 96 === 0, `${tri} triangoli, ${pos.count} vertici`);
  ok('maglia: anelli ogni 28 m fino a 700 m (le onde si vedono da vicino)', passoMax <= 28 && vicini.length >= 25, `passo massimo ${passoMax} m`);
  ok('maglia: arriva a 30 km dal centro (l\'orizzonte resta mare)', max === 30000, `${max} m`);
  ok('maglia: tutti i vertici stanno a quota zero (le onde le alza lo shader, non la maglia)', (() => { for (let i = 0; i < pos.count; i++) if (pos.getY(i) !== 0) return false; return true; })());
}

// 2. onda.js e lo shader hanno la stessa formula (ampiezze, sfumature con la distanza, direzioni, passi, velocità)
{
  const sh = mare.material.vertexShader, js = leggi('src/grafica/onda.js');
  const pezzi = [
    [/float a1 = \(0\.25 \+ 1\.7 \* tempesta\) \* \(1\.0 - smoothstep\(400\.0, 1000\.0, d\)\);/, /a1 = \(0\.25 \+ 1\.7 \* k\) \* \(1 - sm\(400, 1000, d\)\)/],
    [/float a2 = \(0\.1 \+ 0\.7 \* tempesta\) \* \(1\.0 - smoothstep\(100\.0, 350\.0, d\)\);/, /a2 = \(0\.1 \+ 0\.7 \* k\) \* \(1 - sm\(100, 350, d\)\)/],
    [/dot\(w\.xz, vec2\(-0\.6, 0\.8\)\) \* 0\.0475 - ora \* 0\.68/, /\(-0\.6 \* x \+ 0\.8 \* z\) \* 0\.0475 - ONDA\.ora \* 0\.68/],
    [/dot\(w\.xz, vec2\(-0\.83, 0\.56\)\) \* 0\.071 - ora \* 0\.83/, /\(-0\.83 \* x \+ 0\.56 \* z\) \* 0\.071 - ONDA\.ora \* 0\.83/],
  ];
  ok('formula: onda.js (JS) e il vertex shader del mare hanno le stesse ampiezze, distanze, direzioni, passi e velocità', pezzi.every(([a, b]) => a.test(sh) && b.test(js)));
  ok('formula: nei bassi fondali (laguna, riva) lo shader tiene l\'acqua piatta (`smoothstep(2.0, 22.0, prof)`)', /w\.y \+= \(a1 \* sin\(f1\) \+ a2 \* sin\(f2\)\) \* smoothstep\(2\.0, 22\.0, prof\)/.test(sh));
}

// 3. i valori: a mare calmo qualche decina di centimetri, in tempesta un paio di metri, lontano dalla camera niente
{
  const campiona = (tempesta, cx, cz, raggio) => {
    Object.assign(ONDA, { ora: 123.4, tempesta, cx, cz });
    let mn = 1e9, mx = -1e9;
    for (let i = 0; i < 4000; i++) { const a = i * 2.399963, d = Math.sqrt(i / 4000) * raggio, h = altezzaOnda(cx + Math.cos(a) * d, cz + Math.sin(a) * d); mn = Math.min(mn, h); mx = Math.max(mx, h); }
    return [mn, mx];
  };
  const [cmn, cmx] = campiona(0, 500, -300, 300), [tmn, tmx] = campiona(1, 500, -300, 300), [lmn, lmx] = campiona(1, 0, 0, 1);
  ok('onde: a mare calmo da -0,35 a +0,35 m (0,25 e 0,1 delle due onde)', cmx <= 0.35 + 1e-9 && cmn >= -0.35 - 1e-9 && cmx > 0.2 && cmn < -0.2, `${cmn.toFixed(2)} .. ${cmx.toFixed(2)} m`);
  ok('onde: col temporale fino a 2,75 m (1,95 e 0,8 delle due onde); il taglio delle navi al pelo dell\'acqua scende da 0,5 a 2,4 m con la tempesta', tmx <= 2.75 + 1e-9 && tmn >= -2.75 - 1e-9 && tmx > 1.5, `${tmn.toFixed(2)} .. ${tmx.toFixed(2)} m`);
  Object.assign(ONDA, { ora: 123.4, tempesta: 1, cx: 0, cz: 0 });
  ok('onde: oltre 1 km dalla camera l\'acqua è piatta (la maglia è larga e le onde lunghe sparirebbero comunque)', Math.abs(altezzaOnda(1500, 0)) < 1e-9 && Math.abs(altezzaOnda(0, -3000)) < 1e-9);
  const a = altezzaOnda(40, 70); ONDA.ora = 123.4;
  ok('onde: la stessa posizione e lo stesso tempo danno la stessa altezza (niente numeri a caso: le navi non tremano)', altezzaOnda(40, 70) === a);
}

// 4. uno scafo lungo segue l'acqua lungo tutta la sua lunghezza (quota media e beccheggio), non il solo punto del centro: in tempesta,
//    sulla portaerei (250 m), la carena rossa non resta sospesa fuori dall'acqua (errore tra scafo e acqua più basso che col solo centro)
{
  const prova = (tempesta, L) => {
    Object.assign(ONDA, { ora: 77.7, tempesta, cx: 0, cz: 0 });
    let sC = 0, sS = 0, N = 0, mxC = 0, mxS = 0, bec = 0, segnoOk = 0, segnoTot = 0, scC = 0, scS = 0;
    for (let i = 0; i < 3000; i++) {
      const x = (Math.sin(i * 12.9898) * 43758.5453 % 1) * 600, z = (Math.sin(i * 78.233) * 12345.678 % 1) * 600, a = i * 2.399963, fx = Math.cos(a), fz = Math.sin(a);
      const w = ondaScafo(x, z, fx, fz, L), hc = altezzaOnda(x, z), h = w.h, t0 = Math.tan(w.bec); bec = Math.max(bec, Math.abs(w.bec));
      for (let j = 0; j < 9; j++) {
        const t = (j / 8 - 0.5) * L, e = altezzaOnda(x + fx * t, z + fz * t), ec = hc - e, es = h + t0 * t - e;   // ec, es > 0: lo scafo sta sopra l'acqua
        sC += ec * ec; sS += (es + AFFONDO_TEMPESTA * tempesta) ** 2; N++; mxC = Math.max(mxC, Math.abs(ec)); mxS = Math.max(mxS, Math.abs(es)); if (ec > 0.5) scC++; if (es > 0.5) scS++;
      }
      const dP = altezzaOnda(x + fx * L * 0.4, z + fz * L * 0.4) - altezzaOnda(x - fx * L * 0.4, z - fz * L * 0.4);
      if (Math.abs(dP) > 0.5) { segnoTot++; if ((dP > 0) === (w.bec > 0)) segnoOk++; }
    }
    return { rmsC: Math.sqrt(sC / N), rmsS: Math.sqrt(sS / N), mxC, mxS, scC: scC / N, scS: scS / N, bec, segnoOk, segnoTot };
  };
  const t = prova(1, 250), c = prova(0, 250), p = prova(1, 80);
  ok('scafo lungo (portaerei 250 m, tempesta): senza l\'affondo, lo scarto quadratico fra la retta dello scafo e l\'acqua scende sotto il 70% di quello del solo centro e il massimo sotto il 75%',
    t.rmsS < 0.7 * t.rmsC && t.mxS < 0.75 * t.mxC, `scarto ${t.rmsC.toFixed(2)} -> ${t.rmsS.toFixed(2)} m, massimo ${t.mxC.toFixed(2)} -> ${t.mxS.toFixed(2)} m`);
  ok('scafo lungo: la carena scoperta oltre mezzo metro (la striscia rossa fuori dall\'acqua) passa dal ~34% della lunghezza della portaerei sotto il 20% (a mare calmo 0) e su una nave di 80 m sotto il 5%',
    t.scS < 0.2 && t.scS < 0.6 * t.scC && c.scS === 0 && p.scS < 0.05, `portaerei ${(100 * t.scC).toFixed(0)}% -> ${(100 * t.scS).toFixed(0)}%, nave di 80 m ${(100 * p.scC).toFixed(0)}% -> ${(100 * p.scS).toFixed(0)}%`);
  ok('scafo lungo: la prua sale quando l\'acqua davanti è più alta (beccheggio positivo = prua su), nel 99% dei casi con dislivello oltre mezzo metro fra i due estremi (la retta ha 5 punti, il confronto 2: nelle onde corte i due possono dissentire)', t.segnoTot > 500 && t.segnoOk >= 0.99 * t.segnoTot, `${t.segnoOk}/${t.segnoTot}`);
  ok('scafo lungo: il beccheggio dell\'onda resta piccolo (sotto 3° sulla portaerei, sotto 5° sul più piccolo di 80 m) e a mare calmo ancora di meno (< 0,6°)', t.bec * 57.3 < 3 && prova(1, 80).bec * 57.3 < 5 && c.bec * 57.3 < 0.6, `${(t.bec * 57.3).toFixed(2)}° tempesta, ${(c.bec * 57.3).toFixed(2)}° calmo`);
  ok('scafo lungo: restituisce sempre lo stesso oggetto (niente allocazioni a ogni fotogramma per ogni nave)', ondaScafo(10, 20, 1, 0, 100) === ondaScafo(30, 40, 0, 1, 200));
}

mare.geometry.dispose(); mare.material.dispose();
console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);

// Prove del mondo 3D (17/12, Davide: «erba più alta degli alberi e degli aerei, erba sulle portaerei»). Node, senza browser, pochi secondi;
// partono da `npm run build`. Usano il codice vero (creaSottobosco) con una tela finta, su tutti i teatri e gli scenari.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-mondo3d.mjs
import path from 'node:path';
import { PAC } from './comune.mjs';
let errori = 0;
const ok = (nome, si, d = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${d ? '  ' + d : ''}`); if (!si) errori++; };

// una tela finta: ogni chiamata del disegno 2D risponde e basta
const finto = () => new Proxy(function () {}, { get: (t, k) => (k === 'then' ? undefined : finto()), apply: () => finto(), set: () => true });
globalThis.document = { createElement: () => ({ width: 0, height: 0, getContext: () => finto(), style: {} }) };
const THREE = await import('three');
const { creaMondo, PORTAEREI, quotaSuolo, dentroScafo, naveLocale } = await import(path.join(PAC, 'src/sim/mondo.js'));
const { creaSottobosco, CIUFFO, misuraCiuffo } = await import(path.join(PAC, 'src/grafica/sottobosco.js'));
const { senzaNave } = await import(path.join(PAC, 'src/grafica/senza-nave.js'));

// 1. ERBA IN SCALA: ogni combinazione di numeri a caso e di densità dà un ciuffo entro i tetti (prima: fino a 4,7 m di altezza)
{
  let hMax = 0, wMax = 0;
  for (const r5 of [0, 0.5, 1]) for (const r7 of [0, 0.5, 1]) for (const r8 of [0, 0.5, 1]) for (const d of [0, 0.5, 1]) {
    const [w, h, p] = misuraCiuffo(r5, r7, r8, d); hMax = Math.max(hMax, h); wMax = Math.max(wMax, w, p);
  }
  ok(`erba: altezza massima ${hMax.toFixed(2)} m ≤ ${CIUFFO.altezzaMax} m (più bassa di un uomo, di un aereo e di un albero)`, hMax <= CIUFFO.altezzaMax + 1e-9);
  ok(`erba: larghezza massima ${wMax.toFixed(2)} m ≤ ${CIUFFO.larghezzaMax} m`, wMax <= CIUFFO.larghezzaMax + 1e-9);
}

// 2. I CIUFFI VERI di tutti i teatri e scenari (12 mondi): dentro i tetti, tutti sul terreno e mai sul ponte della portaerei, che
//    stavolta si mette proprio sopra la riva dell'isola (se il terreno la contasse, i ciuffi nascerebbero a 19,5 m sul ponte)
const posaNave = (x, z, psi) => { PORTAEREI.x = x; PORTAEREI.z = z; PORTAEREI.psi = psi; };
const nave0 = { x: PORTAEREI.x, z: PORTAEREI.z, psi: PORTAEREI.psi };
let totale = 0, fuoriScala = 0, suNave = 0, senzaTerra = 0, mondiSenzaErba = [];
for (let seme = 1; seme <= 12; seme++) {
  const mondo = creaMondo(seme);
  // la riva: il punto dell'isola principale più vicino al mare (quota 1,5..2,5), cercato sul riquadro
  const isola = mondo.isole[0], b = isola.box;
  let riva = null;
  for (let x = b.x0; x < b.x1 && !riva; x += 40) for (let z = b.z0; z < b.z1; z += 40) { const y = quotaSuolo(mondo, x, z); if (y > 1.6 && y < 2.6) { riva = [x, z]; break; } }
  posaNave(riva ? riva[0] : nave0.x, riva ? riva[1] : nave0.z, 0.6);
  const sotto = creaSottobosco(mondo, { ombre: 0 }, 'alta'), im = sotto.children[0];
  let visti = 0;
  const camera = new THREE.Vector3();
  for (const isoleX of mondo.isole) {
    const bb = isoleX.box;
    for (let x = bb.x0; x < bb.x1; x += 300) for (let z = bb.z0; z < bb.z1; z += 300) {
      camera.set(x, 2, z);
      for (let k = 0; k < 40; k++) { camera.x += 17; sotto.userData.aggiorna(camera); camera.x -= 17; sotto.userData.aggiorna(camera); }
      const A = im.instanceMatrix.array;
      for (let i = 0; i < im.count; i++) {
        const o = i * 16, h = Math.hypot(A[o + 4], A[o + 5], A[o + 6]), w = Math.max(Math.hypot(A[o], A[o + 1], A[o + 2]), Math.hypot(A[o + 8], A[o + 9], A[o + 10]));
        const px = A[o + 12], py = A[o + 13], pz = A[o + 14];
        totale++;
        if (h > CIUFFO.altezzaMax + 1e-4 || w > CIUFFO.larghezzaMax + 1e-4) fuoriScala++;
        const vera = senzaNave(() => quotaSuolo(mondo, px, pz));
        if (Math.abs(py + 0.03 - vera) > 0.02) suNave++;
        const [X, Z] = naveLocale(px, pz);
        if (dentroScafo(X, Z) && py > 8 && vera < 8) suNave++;
        if (vera < 1.45) senzaTerra++;   // i ciuffi nascono da 1,5 m (i numeri a 32 bit ballano di qualche millesimo)
        visti++;
      }
    }
  }
  if (!visti) mondiSenzaErba.push(seme);
}
posaNave(nave0.x, nave0.z, nave0.psi);
ok(`erba vera (12 mondi, ${totale} ciuffi): nessuno fuori scala`, totale > 1000 && fuoriScala === 0, `${fuoriScala} fuori scala`);
ok('erba: nessun ciuffo sul ponte o sull\'isola della portaerei, anche con la nave sopra la riva', suNave === 0, `${suNave} sulla nave`);
ok('erba: tutta sulla terra asciutta (mai in acqua)', senzaTerra === 0, `${senzaTerra} in acqua`);
ok('erba: ogni mondo ha qualche ciuffo', mondiSenzaErba.length === 0, mondiSenzaErba.join(','));

// 3. SCENA BIANCA (17/12, screenshot di Davide: mare quasi bianco, nuvole che riempiono lo schermo, isole sbiadite): contro il sole l'alone
//    di cielo, foschia e mare superava il bianco e il bagliore (qualità media e alta) lo stendeva su tutto. Si legge il codice vero:
//    l'alone ha un solo posto (ALONE_SOLE), resta piccolo, i tre shader lo usano e tagliano sotto il bianco; il bagliore parte da 1,0 o più
{
  const fs = await import('node:fs');
  const leggi = f => fs.readFileSync(path.join(PAC, f), 'utf8');
  const { ALONE_SOLE, TETTO_ALONE } = await import(path.join(PAC, 'src/grafica/atmosfera.js'));
  ok(`alone del sole: largo ${ALONE_SOLE.largo} ≤ 0,10 e stretto ${ALONE_SOLE.stretto} ≤ 0,25 (prima 0,18 e 0,35)`, ALONE_SOLE.largo <= 0.10 && ALONE_SOLE.stretto <= 0.25);
  ok('alone del sole: cielo, foschia e mare tagliati sotto il bianco', +TETTO_ALONE < 1);
  for (const f of ['src/scena.js', 'src/grafica/mare.js', 'src/grafica/atmosfera.js']) {
    const t = leggi(f);
    ok(`${f}: usa ALONE_SOLE e TETTO_ALONE`, /ALONE_SOLE\.largo/.test(t) && /TETTO_ALONE/.test(t));
    ok(`${f}: nessun alone scritto a mano (0,18 / 0,35)`, !/pow\(s, e?[0-9.]+\)\s*\*\s*0\.18/.test(t) && !/\*\s*0\.35\s*[+)]/.test(t.split('\n').filter(r => /pow\(s, (e2|90\.0)\)/.test(r)).join('\n')));
  }
  const sc = leggi('src/scena.js'), ld = /LATTE_DENS = ([\d.]+)/.exec(sc), lm = /LATTE_MESCOLA = ([\d.]+)/.exec(sc);
  ok(`nebbia «latte» in nuvola: densità ${ld && ld[1]} ≤ 0,0025 (prima 0,004: bianco totale a 1200 m)`, !!ld && +ld[1] <= 0.0025);
  ok(`nebbia «latte» in nuvola: mescola ${lm && lm[1]} ≤ 0,6 (prima 0,8)`, !!lm && +lm[1] <= 0.6);
  // 4. NAVI D'EPOCA (17/12): il Trento giapponese aveva le strisce rosse e bianche di riconoscimento della marina italiana; ora ha il
  //    tavolato (pittura «kure» in grafica/pittura-navi.js) e ogni nave ha la linea d'acqua rosso scuro con lo scafo sporco (usura)
  const fl = leggi('src/grafica/flotta.js'), righeNavi = fl.split('\n').filter(r => /^\s{2}(portaerei|portaereiGiap|trento|fletcher|fubuki|aki|corazzata|indianapolis): \{/.test(r));
  ok(`navi: ${righeNavi.length} su 8 col controllo d'usura (luce.usura)`, righeNavi.length === 8 && righeNavi.every(r => /usura: 1/.test(r) || /usura: 1/.test(fl.slice(fl.indexOf(r), fl.indexOf(r) + 900))));
  ok('Trento: pittura «kure» (via le strisce rosse e bianche)', /trento: \{[^\n]*pittura: 'kure'/.test(fl));
  const { PITTURE } = await import(path.join(PAC, 'src/grafica/pittura-navi.js'));
  ok('pittura «kure»: ridipinge le strisce', PITTURE.kure && PITTURE.kure.strisce === true);
  // 5. BOSCO (17/12): l'interno delle isole col monte era un prato senza alberi; ora le chiome sono nello shader del suolo (zero triangoli)
  const tt = leggi('src/grafica/terra.js');
  ok('suolo: chiome del bosco nello shader (chiome, sulMonte)', /vec3 chiome\(vec2 p\)/.test(tt) && /sulMonte/.test(tt) && /smoothstep\(0\.55, 0\.15, pixC/.test(tt));
  ok('suolo: roccia sui pendii (derivate) e granello fine da vicino', /dFdx\(vPos\)/.test(tt) && /roc2/.test(tt) && /vicino = 1\.0 - smoothstep\(40\.0, 160\.0, dCam\)/.test(tt));
  const df = /DENS_FOSCHIA = ([\d.]+)/.exec(leggi('src/grafica/meteo.js'));
  ok(`foschia: densità × ${df && df[1]} ≤ 0,85 (prima 1: scena sbiadita)`, !!df && +df[1] <= 0.85);
  const sch = leggi('src/grafica/schermo.js');
  const soglia = /luminanceThreshold:\s*([\d.]+)/.exec(sch);
  ok(`bagliore: la soglia (${soglia && soglia[1]}) sta almeno al bianco`, !!soglia && +soglia[1] >= 1.0);
}

// 6. BRUCIATO A TERRA (17/12): ogni scoppio sulla terra lascia una chiazza nera; in acqua, in aria e sul ponte della portaerei no
{
  const { creaSegniGuerra, ALTEZZA_BRUCIATO } = await import(path.join(PAC, 'src/grafica/segni-guerra.js'));
  const mondo = creaMondo(3), isola = mondo.isole[0], b = isola.box;
  const terra = []; let mare = null;
  for (let x = b.x0; x < b.x1 && terra.length < 5; x += 50) for (let z = b.z0; z < b.z1 && terra.length < 5; z += 50) if (quotaSuolo(mondo, x, z) > 2) terra.push([x, z]);
  for (let x = b.x0 - 400; x < b.x0 - 100 && !mare; x += 30) if (quotaSuolo(mondo, x, b.z0 - 300) < 0.3) mare = [x, b.z0 - 300];
  const g = creaSegniGuerra(mondo, { rogo() {} }), U = g.userData;
  ok('bruciato: partenza vuota e disegno spento', U.quanti().chiazze === 0 && U.chiazze.visible === false);
  const y0 = quotaSuolo(mondo, ...terra[0]);
  ok('bruciato: scoppio a terra → una chiazza', U.bruciatoAScoppio({ tipo: 'esplosione', x: terra[0][0], z: terra[0][1], y: y0 + 1 }) === true && U.quanti().chiazze === 1 && U.chiazze.visible);
  ok('bruciato: aereo schiantato a terra (con rotta) → chiazza', U.bruciatoAScoppio({ tipo: 'esplosione', x: terra[1][0], z: terra[1][1], y: quotaSuolo(mondo, ...terra[1]) + 1, aereo: 1, fx: 0.6, fz: -0.8 }) === true && U.quanti().chiazze === 2);
  ok('bruciato: scoppio in aria (oltre ' + ALTEZZA_BRUCIATO + ' m) → niente', U.bruciatoAScoppio({ tipo: 'esplosione', x: terra[2][0], z: terra[2][1], y: quotaSuolo(mondo, ...terra[2]) + ALTEZZA_BRUCIATO + 20 }) === false && U.quanti().chiazze === 2);
  if (mare) ok('bruciato: scoppio in mare → niente', U.bruciatoAScoppio({ tipo: 'esplosione', x: mare[0], z: mare[1], y: 2 }) === false && U.quanti().chiazze === 2);
  for (let i = 0; i < 100; i++) U.bruciatoAScoppio({ tipo: 'esplosione', x: terra[0][0] + i, z: terra[0][1], y: y0 + 1 });
  ok('bruciato: al massimo 60 chiazze (le vecchie lasciano il posto)', U.quanti().chiazze === 60);
  U.svuota();
  ok('bruciato: svuota() le toglie e spegne il disegno', U.quanti().chiazze === 0 && !U.chiazze.visible);
}

console.log(errori ? `prova-mondo3d: ${errori} controlli falliti` : 'prova-mondo3d: tutto in regola');
process.exit(errori ? 1 : 0);

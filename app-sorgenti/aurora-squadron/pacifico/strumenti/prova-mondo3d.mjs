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
  // (18/12) in questa versione la nebbia «latte» dentro la nuvola non c'è ancora: il controllo vale se rientra (costanti LATTE_DENS/LATTE_MESCOLA)
  // e in ogni caso vieta i vecchi numeri scritti a mano (0,004 e 0,8) che mandavano il mondo in bianco a 1200 m
  ok(`nebbia «latte» in nuvola: densità ${ld ? ld[1] : 'assente'} ≤ 0,0025 (prima 0,004: bianco totale a 1200 m)`, (!ld || +ld[1] <= 0.0025) && !/nebbiaNube \* 0\.004/.test(sc));
  ok(`nebbia «latte» in nuvola: mescola ${lm ? lm[1] : 'assente'} ≤ 0,6 (prima 0,8)`, (!lm || +lm[1] <= 0.6) && !/nebbiaNube \* 0\.8\b/.test(sc));
  // (18/12) dentro la nuvola il velo dello schermo è grigio sfumato, mai il bianco piatto (#eef1f3 copriva tutto di «latte»)
  const css = leggi('src/stile.css'), nube = /#nube\{[^}]*background:([^;]+);/.exec(css);
  ok('nuvola: il velo dello schermo non è bianco piatto', !!nube && /gradient/.test(nube[1]) && !/#e[ef][ef][0-9a-f]{3}\b/i.test(nube[1]), nube ? nube[1].slice(0, 60) : 'regola #nube non trovata');
  // 4. NAVI D'EPOCA (17/12): il Trento giapponese aveva le strisce rosse e bianche di riconoscimento della marina italiana; ora ha il
  //    tavolato (pittura «kure» in grafica/pittura-navi.js) e ogni nave ha la linea d'acqua rosso scuro con lo scafo sporco (usura)
  const fl = leggi('src/grafica/flotta.js'), righeNavi = fl.split('\n').filter(r => /^\s{2}(portaerei|portaereiGiap|trento|fletcher|fubuki|aki|corazzata|indianapolis): \{/.test(r));
  ok(`navi: ${righeNavi.length} su 8 col controllo d'usura (luce.usura)`, righeNavi.length === 8 && righeNavi.every(r => /usura: 1/.test(r) || /usura: 1/.test(fl.slice(fl.indexOf(r), fl.indexOf(r) + 900))));
  ok('Trento: pittura «kure» (via le strisce rosse e bianche)', /trento: \{[^\n]*pittura: 'kure'/.test(fl));
  const { PITTURE } = await import(path.join(PAC, 'src/grafica/pittura-navi.js'));
  ok('pittura «kure»: ridipinge le strisce', PITTURE.kure && PITTURE.kure.strisce === true);
  const df = /DENS_FOSCHIA = ([\d.]+)/.exec(leggi('src/grafica/meteo.js'));
  ok(`foschia: densità × ${df && df[1]} ≤ 0,85 (prima 1: scena sbiadita)`, !!df && +df[1] <= 0.85);
  const sch = leggi('src/grafica/schermo.js');
  const soglia = /luminanceThreshold:\s*([\d.]+)/.exec(sch);
  ok(`bagliore: la soglia (${soglia && soglia[1]}) sta almeno al bianco`, !!soglia && +soglia[1] >= 1.0);
}

// 5. LA VITA SUL PONTE D'EPOCA (18/12): col ponte americano rifatto (dritto, ±16 m, isola a dritta) uomini, ascensore, aerei parcheggiati,
//    fumo e corsia dei filmati stavano ancora dove c'era il vecchio ponte angolato largo ±37 m: sospesi sul mare (visto nelle foto).
//    Qui sul ponte vero (dentroScafo) e fuori dall'isola; la corsia dell'appontaggio e della catapulta è a X = −6 (pista.a[0], regole 119)
{
  const { PERSONE, ASC, SUL_PONTE } = await import(path.join(PAC, 'src/grafica/vita-ponte.js'));
  const { navettaA, CATAPULTA } = await import(path.join(PAC, 'src/apertura/filmati-dati.js'));
  const I = PORTAEREI.isola, nellIsola = (X, Z, m = 0) => X > I.x0 - m && X < I.x1 + m && Z > I.z0 - m && Z < I.z1 + m;
  const sc = PORTAEREI.scafo;
  // ogni uomo sta sul ponte (anche camminando, entro la sua ampiezza) e mai dentro l'isola
  const uominiFuori = PERSONE.filter(([X, Z, , amp]) => [-1, 0, 1].some(k => { const z = Z + k * amp; return !dentroScafo(X, z) || nellIsola(X, z, 1); }));
  ok(`ponte: ${PERSONE.length} uomini tutti sul ponte e fuori dall'isola`, uominiFuori.length === 0, uominiFuori.map(u => `[${u[0]}, ${u[1]}]`).join(' '));
  // l'ascensore: i quattro angoli dentro il contorno dello scafo, e non dentro l'isola
  const angoli = [[-1, -1], [-1, 1], [1, -1], [1, 1]].map(([a, b]) => [ASC.x + a * ASC.largo / 2, ASC.z + b * ASC.lungo / 2]);
  ok('ponte: i quattro angoli dell\'ascensore stanno sul ponte', angoli.every(([X, Z]) => dentroScafo(X, Z)), JSON.stringify(angoli));
  ok('ponte: l\'ascensore non è dentro l\'isola', angoli.every(([X, Z]) => !nellIsola(X, Z)));
  // gli aerei parcheggiati: il centro sul ponte (le ali possono sporgere dal bordo), fuori dall'isola, e ognuno in un posto suo (≥ 20 m)
  ok('ponte: gli aerei parcheggiati hanno il centro sul ponte, fuori dall\'isola', SUL_PONTE.every(([, X, Z]) => dentroScafo(X, Z) && !nellIsola(X, Z, 6)), JSON.stringify(SUL_PONTE));
  ok('ponte: gli aerei parcheggiati distano almeno 20 m uno dall\'altro', SUL_PONTE.every(([, X, Z], i) => SUL_PONTE.every(([, X2, Z2], j) => i === j || Math.hypot(X - X2, Z - Z2) >= 20)));
  // la navetta e il vapore della catapulta corrono sulla corsia (X della pista), dalla partenza alla prua
  const lato = [0, 1.3, 2, 2.5, 3.3, 3.7].map(t => navettaA(t)).filter(Boolean);
  ok('filmato: la navetta corre sulla corsia della catapulta (X della pista)', lato.length >= 4 && lato.every(([av, X]) => Math.abs(X - PORTAEREI.pista.a[0]) < 1e-9 && dentroScafo(X, -av)), JSON.stringify(lato));
  const fsLeggi = (await import('node:fs')).readFileSync, filmatiJs = fsLeggi(path.join(PAC, 'src/filmati.js'), 'utf8'), nemiciJs = fsLeggi(path.join(PAC, 'src/nemici3d.js'), 'utf8');
  ok('filmato: il vapore della catapulta segue la corsia della pista, non una diagonale', /naveInMondo\(PORTAEREI\.pista\.a\[0\] \+ lato, -a\)/.test(filmatiJs));
  ok('nave colpita: il fumo esce dal centro dell\'isola (PORTAEREI.isola, X 3..13, Z −11..32), non da fuori bordo', /const I = PORTAEREI\.isola, \[fx, fz\] = naveInMondo\(\(I\.x0 \+ I\.x1\) \/ 2, \(I\.z0 \+ I\.z1\) \/ 2\)/.test(nemiciJs) && !/naveInMondo\(26, 25\)/.test(nemiciJs));
}

// 5b. IL PONTE GIAPPONESE (regole 129): per chi vola un aereo giapponese la base amica è la portaerei giapponese (ponte piano ±16 m, isola a sinistra).
//     Gli aerei fermi, le luci e la corsia dei cavi stanno sul suo ponte, non su quello americano (cambiare nave senza cambiare i dati li lascerebbe nel mare)
{
  const { vestiPortaerei } = await import(path.join(PAC, 'src/sim/mondo.js'));
  const { SUL_PONTE_GIAP } = await import(path.join(PAC, 'src/grafica/vita-ponte.js'));
  vestiPortaerei(true);
  try {
    const I = PORTAEREI.isola, nellIsola = (X, Z, m = 0) => X > I.x0 - m && X < I.x1 + m && Z > I.z0 - m && Z < I.z1 + m, lane = PORTAEREI.pista;
    ok('ponte giapponese: l\'isola sta a sinistra (X < 0) e il ponte è largo ±16 m', I.x1 < 0 && PORTAEREI.scafo.semi === 16);
    ok('ponte giapponese: gli Zero fermi hanno il centro sul ponte, fuori dall\'isola (6 m) e distano 20 m uno dall\'altro',
      SUL_PONTE_GIAP.length === 3 && SUL_PONTE_GIAP.every(([, X, Z], i) => dentroScafo(X, Z) && !nellIsola(X, Z, 6) && SUL_PONTE_GIAP.every(([, X2, Z2], j) => i === j || Math.hypot(X - X2, Z - Z2) >= 20)), JSON.stringify(SUL_PONTE_GIAP));
    ok('ponte giapponese: gli Zero fermi (ala di 11 m) non entrano nella corsia d\'appontaggio per più di 2 m',
      SUL_PONTE_GIAP.every(([, X]) => Math.abs(X - lane.a[0]) - 5.5 >= lane.largo / 2 - 2));
    ok('ponte giapponese: la catapulta non c\'è, la corsia d\'appontaggio sta sul ponte da poppa a prua', PORTAEREI.senzaCata === 1 && [lane.a, lane.b].every(([X, Z]) => dentroScafo(X, Z)));
  } finally { vestiPortaerei(false); }
}

console.log(errori ? `prova-mondo3d: ${errori} controlli falliti` : 'prova-mondo3d: tutto in regola');
process.exit(errori ? 1 : 0);

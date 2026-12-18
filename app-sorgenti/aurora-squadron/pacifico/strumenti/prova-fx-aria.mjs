// Aurora Pacific — prova del fumo, dell'aria e dell'acqua alzata (18/12, «Fai ripartire tutto ciò che è fermo»): il vento sull'aria,
// le colonne di fumo a nastro che si piegano, l'aria che trema sopra i fuochi, le scie di condensa ad alta quota e la colonna d'acqua
// di un siluro nella fiancata. Il vero grafica/effetti.js gira in Node (senza scheda grafica: una tela finta basta per gli atlanti,
// il resto sono vertici in array) e si legge dai vertici dei nastri dove sta davvero il fumo.
//
//   node strumenti/prova-fx-aria.mjs          stampa i controlli (esce 1 se uno fallisce); prova-regressioni.mjs li usa (blocco 40)
import { register } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { PAC } from './comune.mjs';

const leggi = f => fs.readFileSync(path.join(PAC, f), 'utf8');

let pronto = false;
function preparaNode() {
  if (pronto) return;
  pronto = true;
  // fiamme.webp è un file di Vite: in Node basta un testo vuoto (la texture è di riserva)
  register('data:text/javascript,' + encodeURIComponent(
    `export async function load(url, ctx, next) { if (url.endsWith('.webp')) return { format: 'module', source: 'export default "";', shortCircuit: true }; return next(url, ctx); }`));
}

// i vertici in uso di un nastro (la scia come la vede la scheda): [{x, y, z}]
function vertici(mesh) {
  const g = mesh.geometry, p = g.getAttribute('position'), idx = g.index.array, n = g.drawRange.count;
  const visti = new Set(), r = [];
  for (let i = 0; i < n; i++) { const v = idx[i]; if (!visti.has(v)) { visti.add(v); r.push({ x: p.getX(v), y: p.getY(v), z: p.getZ(v) }); } }
  return r;
}

export async function controllaAria() {
  preparaNode();
  const risultati = [];
  const ok = (nome, si, d = '') => risultati.push({ nome, si: !!si, d });
  // una tela finta per gli atlanti (solo mentre si crea; poi il mondo torna com'era)
  const finto = new Proxy(function () {}, { get: (t, k) => k === Symbol.toPrimitive ? () => 0 : finto, apply: () => finto, set: () => true });
  const docPrima = globalThis.document;
  globalThis.document = { createElement: () => ({ width: 0, height: 0, style: {}, getContext: () => finto }) };
  try {
    const THREE = await import('three');
    const E = await import(pathToFileURL(path.join(PAC, 'src/grafica/effetti.js')).href);
    const crea = (cam = [180, 40, 180]) => {
      const scena = new THREE.Scene(); scena.fog = new THREE.FogExp2(0xbcd3e4, 0.0001);
      const camera = new THREE.PerspectiveCamera(60, 16 / 9, 0.5, 20000); camera.position.set(...cam); camera.lookAt(0, 40, 0);
      camera.updateMatrixWorld();
      const eff = E.creaEffetti(scena, { ombre: 2048, piante: 2000 }, new THREE.Vector3(0.4, 0.8, 0.3).normalize(), 1, camera);
      const nastri = [];
      scena.traverse(o => { if (o.isMesh && o.geometry.getAttribute('dati')) nastri.push(o); });   // il primo: fumo e scie; il secondo: l'acqua
      return { eff, nastri, camera, passo(dt = 1 / 60) { eff.aggiorna(dt, { camera, perPixel: 0.01 }); } };
    };
    const lungo = (v, ux, uz) => v.reduce((m, p) => Math.max(m, p.x * ux + p.z * uz), -1e9);   // quanto si spinge verso (ux, uz)
    const lato = (v, ux, uz) => v.reduce((m, p) => Math.max(m, Math.abs(p.x * -uz + p.z * ux)), 0);   // e quanto di fianco

    ok('vento: effetti.js esporta VENTO_ARIA {x, z} (lo imposta scena.js a ogni fotogramma)', !!E.VENTO_ARIA && 'x' in E.VENTO_ARIA && 'z' in E.VENTO_ARIA);

    // 1. la colonna di un incendio si piega col vento della partita (due direzioni, così non è sempre dalla stessa parte)
    for (const [vx, vz] of [[6, -6], [-6, 6], [7, 4]]) {
      E.VENTO_ARIA.x = vx; E.VENTO_ARIA.z = vz;
      const w = crea();
      for (let i = 0; i < 600; i++) { w.eff.rogo(0, 5, 0, 1.2, false); w.passo(); }
      const v = vertici(w.nastri[0]), n = Math.hypot(vx, vz), ux = vx / n, uz = vz / n;
      const su = Math.max(...v.map(p => p.y)), spinta = lungo(v, ux, uz), fianco = lato(v, ux, uz);
      ok(`vento (${vx}, ${vz}) m/s: la colonna sale (≥ 40 m) e si piega nel suo verso (≥ 20 m, più di 2 volte di fianco)`,
        v.length > 20 && su >= 40 && spinta >= 20 && spinta >= 2 * fianco, `${v.length} vertici, alta ${su.toFixed(0)} m, verso il vento ${spinta.toFixed(0)} m, di fianco ${fianco.toFixed(0)} m`);
    }
    // 2. senza vento di partita (aria ferma) la colonna non è un palo: gli alisei, da nord-est (x meno, z più)
    E.VENTO_ARIA.x = 0; E.VENTO_ARIA.z = 0;
    {
      const w = crea();
      for (let i = 0; i < 600; i++) { w.eff.rogo(0, 5, 0, 1.2, false); w.passo(); }
      const v = vertici(w.nastri[0]), spinta = lungo(v, -0.82, 0.57);
      ok('aria ferma: la colonna si piega comunque con gli alisei (≥ 10 m a sud-ovest), non è un palo', spinta >= 10, `${spinta.toFixed(0)} m`);
    }
    // 3. i fuochi sono colonne a nastro (al più 10 insieme, ognuna con le sue fiamme), non file di sbuffi; si spengono da sole; svuota le toglie
    {
      const conta = quanti => {
        const x = crea();
        for (let i = 0; i < 300; i++) { for (let k = 0; k < quanti; k++) x.eff.rogo(k * 200, 5, 0, 1, false); x.passo(); }
        return vertici(x.nastri[0]).length;
      };
      const dieci = conta(10), trenta = conta(30);
      ok('incendi: 30 fuochi lontani tra loro non riempiono il fumo più di 10 (le colonne sono al più 10, le più vicine)', dieci > 50 && trenta <= dieci * 1.4, `10 fuochi ${dieci} vertici, 30 fuochi ${trenta}`);
      const w = crea();
      for (let k = 0; k < 3; k++) w.eff.rogo(k * 200, 5, 0, 1, false);
      w.passo();
      for (let i = 0; i < 60 * 40; i++) w.passo();
      ok('incendi: senza nuove chiamate la colonna si spegne e il posto torna libero (40 s dopo niente da disegnare)', w.nastri[0].geometry.drawRange.count === 0, `${w.nastri[0].geometry.drawRange.count} indici`);
      for (let i = 0; i < 30; i++) w.eff.rogo(0, 5, 0, 1, false);
      w.passo(); w.eff.svuota(); w.passo();
      ok('svuota(): le colonne in corso spariscono (partita nuova)', w.nastri[0].geometry.drawRange.count === 0);
    }
    // 4. un deposito che salta lascia la sua colonna (la fa effetti.deposito, senza il nastro del chiamante)
    {
      const w = crea();
      w.eff.deposito(0, 0, 0, 1.3);
      for (let i = 0; i < 60 * 5; i++) w.passo();
      const v = vertici(w.nastri[0]);
      ok('deposito: dopo 5 s la colonna di fumo nero sale (≥ 20 m)', v.length > 10 && Math.max(...v.map(p => p.y)) >= 20, `${v.length} vertici`);
    }
    // 5. l'aria che trema: ogni scoppio fuori dal trailer lascia un punto caldo che si spegne in pochi secondi (max 12); nel trailer no
    {
      const w = crea();
      w.eff.esplodi(0, 5, 0, 1.2, false);
      const c = w.eff.caldi;
      ok('aria che trema: uno scoppio lascia un punto caldo (raggio e vita > 0, max 12 insieme)', c.length === 1 && c[0].r > 0 && c[0].vita > 0, `${c.length} punti`);
      for (let k = 0; k < 40; k++) w.eff.esplodi(k * 30, 5, 0, 1, false);
      ok('aria che trema: mai più di 12 punti caldi', w.eff.caldi.length <= 12, `${w.eff.caldi.length}`);
      for (let i = 0; i < 60 * 4; i++) w.passo();
      ok('aria che trema: dopo 4 s i punti caldi degli scoppi si sono spenti', w.eff.caldi.length === 0, `${w.eff.caldi.length}`);
      const t = crea(); t.eff.cinema = 1; t.eff.esplodi(0, 5, 0, 1.2, false);
      ok('aria che trema: nel trailer (cinema) lo scoppio non lascia punti caldi (la regia ha già il suo lampo)', t.eff.caldi.length === 0);
    }
    // 6. la condensa ad alta quota è un nastro lungo e sottile dietro un aereo veloce (≥ 500 m dopo 10 s a 75 m/s)
    {
      const w = crea([0, 1480, 300]);
      for (let i = 0; i < 60 * 10; i++) { const x = -1500 + i * 75 / 60; w.eff.condensaAlta(x, 1500, -6, w.__a = w.__a || {}, 1); w.eff.condensaAlta(x, 1500, 6, w.__b = w.__b || {}, 1); w.passo(); }
      const v = vertici(w.nastri[0]), xs = v.map(p => p.x);
      ok('condensa alta: dietro un bombardiere a 1500 m il nastro è lungo ≥ 500 m e sottile (≤ 30 m di spessore)',
        v.length > 20 && Math.max(...xs) - Math.min(...xs) >= 500 && Math.max(...v.map(p => p.z)) - Math.min(...v.map(p => p.z)) <= 30 + 12, `${(Math.max(...xs) - Math.min(...xs)).toFixed(0)} m`);
    }
    // 7. un siluro nella fiancata: una colonna d'acqua stretta e alta (non l'arco basso di una bomba)
    {
      const w = crea([120, 25, 160]);
      w.eff.siluro(0, 0);
      let alto = 0;
      for (let i = 0; i < 60 * 3; i++) { w.passo(); const v = vertici(w.nastri[1]); alto = Math.max(alto, ...v.map(p => p.y), 0); }
      const b = crea([120, 25, 160]);
      b.eff.colonna(0, 0, 1.6);
      let altoB = 0;
      for (let i = 0; i < 60 * 3; i++) { b.passo(); const v = vertici(b.nastri[1]); altoB = Math.max(altoB, ...v.map(p => p.y), 0); }
      ok('siluro: la colonna d\'acqua sale oltre 30 m ed è più alta di quella di una bomba grossa', alto >= 30 && alto > altoB, `siluro ${alto.toFixed(0)} m, bomba ${altoB.toFixed(0)} m`);
    }
    E.VENTO_ARIA.x = 0; E.VENTO_ARIA.z = 0;
  } finally {
    if (docPrima === undefined) delete globalThis.document; else globalThis.document = docPrima;
  }

  // il legame con il resto del gioco (testo dei file)
  const ef = leggi('src/grafica/effetti.js'), sc = leggi('src/scena.js'), sm = leggi('src/grafica/schermo.js'), n3 = leggi('src/nemici3d.js'), na = leggi('src/grafica/nastri.js');
  ok('vento: le particelle sono portate dal vento (di più in alto) e lo stile `colonna` porta il suo vento ai nastri',
    /P\[i \* 3\] \+= \(V\[i \* 3\] \+ VENTO_ARIA\.x \* kv\) \* dt/.test(ef) && /colonna: \{[^}]*vento: VENTO_COLONNA/.test(ef) && /st\.vento && dt > 0/.test(na));
  ok('vento: scena.js lo imposta a ogni fotogramma (partita se c\'è, se no gli alisei; fermo nel trailer e nei filmati)',
    /if \(s\.vento\) \{ VENTO_ARIA\.x = s\.vento\.vx; VENTO_ARIA\.z = s\.vento\.vz; \}\s*else if \(cinemaF\) \{ VENTO_ARIA\.x = 0; VENTO_ARIA\.z = 0; \}\s*else \{ VENTO_ARIA\.x = ALISEI\.x; VENTO_ARIA\.z = ALISEI\.z; \}/.test(sc)
      && /const ALISEI = \{ x: -3\.2, z: 2\.2 \}/.test(sc));
  ok('aria che trema: schermo.js ha l\'effetto (4 fonti, spento con n = 0) e scena.js gli passa i punti caldi vicini davanti alla camera, mai nei filmati',
    /uniform vec4 fonti\[4\]/.test(sm) && /if \(n < 0\.5\) return;/.test(sm) && /calore\(lista\)/.test(sm) && /schermo\.calore\(lista\)/.test(sc) && /if \(!cine\.attiva\) for \(const c of effetti\.caldi\)/.test(sc) && /lista\.length >= 4/.test(sc));
  ok('condensa alta: nemici3d (solo pesanti sopra QUOTA_SCIA) e scena.js (il giocatore da 1900 m) la collegano; le scie delle ali da 5 g',
    /grande > 1 && a\.vivo && dz\.position\.y > QUOTA_SCIA/.test(n3) && /condensaAltaGiocatore\(fermo\);/.test(sc) && /\(st\.g - 5\) \/ 3/.test(n3) && /\(c\.g - 5\) \/ 3/.test(sc));
  ok('siluro: nemici3d, quando un siluro (y = 4) entra nella fiancata della portaerei amica, alza la colonna d\'acqua col suo lampo',
    /l\.tipo === 'bombaNave' && l\.y === 4/.test(n3) && /eff\.siluro\(l\.x \+ rx \* lato \* 6, l\.z \+ rz \* lato \* 6\)/.test(n3));
  ok('incendi delle navi: le fiamme sono più alte (rogo con `alte`) nei punti di nemici3d che bruciano una nave', (n3.match(/eff\.rogo\([^;]*, true\)/g) || []).length >= 4);
  ok('depositi: scena.js non tiene più un nastro a parte (la colonna è di effetti.deposito)', !/chiFumo/.test(sc.slice(sc.indexOf('depositiBrucia'), sc.indexOf('function aggiornaOmbra'))));
  return { difetti: risultati.filter(r => !r.si), tutti: risultati };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const r = await controllaAria();
  for (const c of r.tutti) console.log(`${c.si ? 'ok  ' : 'NO  '} ${c.nome}${c.d ? '  — ' + c.d : ''}`);
  console.log(r.difetti.length ? `\n${r.difetti.length} controlli falliti` : '\ntutto ok');
  process.exit(r.difetti.length ? 1 : 0);
}

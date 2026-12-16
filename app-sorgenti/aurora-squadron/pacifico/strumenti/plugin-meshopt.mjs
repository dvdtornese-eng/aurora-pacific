// Plugin di Vite: comprime con meshopt la geometria dei modelli .glb che finiscono in dist/ (16/12, caricamento più veloce).
// I sorgenti in src/modelli/ restano come sono (i controlli e gli strumenti li leggono così); il file pubblicato ha gli stessi
// triangoli e le stesse texture, i vertici sono compressi (posizioni a 14 bit, normali e UV a 12). Lo legge grafica/gltf.js.
// Restano fuori i modelli con lo scheletro (pilota-*.glb): i pesi delle ossa si leggono a mano in grafica/pilota-vivo.js.
// Se un file non si lascia comprimere resta com'era (e la build lo scrive).
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { meshopt } from '@gltf-transform/functions';
import { MeshoptEncoder, MeshoptDecoder } from 'meshoptimizer';

export function comprimiModelli() {
  return {
    name: 'comprimi-modelli-meshopt',
    apply: 'build',
    async generateBundle(_, bundle) {
      await MeshoptEncoder.ready; await MeshoptDecoder.ready;
      const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ 'meshopt.encoder': MeshoptEncoder, 'meshopt.decoder': MeshoptDecoder });
      let prima = 0, dopo = 0;
      for (const [nome, pezzo] of Object.entries(bundle)) {
        if (pezzo.type !== 'asset' || !nome.endsWith('.glb') || /\/pilota-/.test(nome)) continue;
        const orig = Buffer.from(pezzo.source);
        try {
          const doc = await io.readBinary(orig);
          if (doc.getRoot().listSkins().length) continue;
          await doc.transform(meshopt({ encoder: MeshoptEncoder, level: 'medium' }));
          const nuovo = Buffer.from(await io.writeBinary(doc));
          if (nuovo.length >= orig.length) continue;
          prima += orig.length; dopo += nuovo.length; pezzo.source = nuovo;
        } catch (e) { console.warn(`meshopt: ${nome} resta com'è (${e.message})`); }
      }
      console.log(`meshopt: modelli ${(prima / 1e6).toFixed(1)} MB → ${(dopo / 1e6).toFixed(1)} MB`);
    },
  };
}

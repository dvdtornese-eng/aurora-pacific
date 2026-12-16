// Aurora Squadron: Pacific 1942 — tiene da parte i triangoli che prepara-caccia.mjs e prepara-p51.mjs tolgono come
// carrello, per prepara-carrello.mjs (N2). Si copiano i dati dei vertici: le trasformazioni di gltf-transform buttano i
// vertici non più usati e rinumerano gli altri, quindi gli indici non si possono tenere da parte.
const SEMANTICHE = [['POSITION', 'VEC3', 3], ['NORMAL', 'VEC3', 3], ['TEXCOORD_0', 'VEC2', 2]];

export function raccogliCarrello(prim) {
  const dati = SEMANTICHE.map(() => []);
  return {
    aggiungi(...vertici) {
      SEMANTICHE.forEach(([nome], k) => { const a = prim.getAttribute(nome); for (const i of vertici) dati[k].push(...a.getElement(i, [])); });
    },
    // la stessa matrice (4×4 per colonne, come transformMesh) data al modello, sui pezzi raccolti fin qui
    muovi(M) {
      const [p, n] = dati;
      for (let i = 0; i < p.length; i += 3) {
        const [x, y, z] = [p[i], p[i + 1], p[i + 2]], [u, v, w] = [n[i], n[i + 1], n[i + 2]];
        for (let c = 0; c < 3; c++) p[i + c] = M[c] * x + M[4 + c] * y + M[8 + c] * z + M[12 + c];
        const nn = [0, 1, 2].map(c => M[c] * u + M[4 + c] * v + M[8 + c] * w), l = Math.hypot(...nn) || 1;
        for (let c = 0; c < 3; c++) n[i + c] = nn[c] / l;
      }
    },
    // il file: solo il carrello, con la texture del modello intero
    async scrivi(doc, io, file) {
      const buffer = doc.getRoot().listBuffers()[0];
      SEMANTICHE.forEach(([nome, tipo], k) => prim.setAttribute(nome, doc.createAccessor().setType(tipo).setArray(new Float32Array(dati[k])).setBuffer(buffer)));
      prim.setIndices(doc.createAccessor().setType('SCALAR').setArray(Uint32Array.from({ length: dati[0].length / 3 }, (_, i) => i)).setBuffer(buffer));
      await io.write(file, doc);
      console.log('scritto il carrello', file, dati[0].length / 9, 'triangoli');
    },
  };
}

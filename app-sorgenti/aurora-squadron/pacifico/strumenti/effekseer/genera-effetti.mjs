// Scrive gli effetti di Effekseer del gioco come progetti dell'editor (.efkproj, XML) in src/grafica/fx/effetti/.
//
//   node strumenti/effekseer/genera-effetti.mjs          → riscrive i .efkproj
//   node strumenti/effekseer/cuoci.mjs                   → li converte in .efk (quelli che il gioco carica)
//
// Perché un generatore e non solo l'editor: nel cloud non c'è nessuno che possa muovere i cursori, e i numeri qui sotto
// sono la «prima stesura» che segue la skill effekseer-vfx-web (tempi, valori, forma che cambia, velocità che
// rallenta). Davide apre gli stessi .efkproj nell'editor di Effekseer sul Mac, li ritocca e li salva: da quel momento
// il file salvato dall'editor vale più di questo script. Per non perdere i suoi ritocchi lo script NON sovrascrive un
// .efkproj che l'editor ha già salvato (lo riconosce dall'assenza del segno GENERATO qui sotto; l'editor 1.80 con
// Cmd+S scrive il suo formato binario «EFKE» anche sopra un .efkproj, e il segno sparisce), a meno di passare --forza.
//
// Unità: metri e fotogrammi a 60 al secondo (come l'editor). Uno sprite di scala 1 è largo 1 m: scala = diametro.
// Colori: scritti come si vedono (sRGB). Il gioco disegna in luce lineare, quindi cuoci.mjs li converte nella copia che
// passa al convertitore: nell'editor il colore che si sceglie è quello che si vede nel gioco.
// I nomi degli elementi sono quelli delle proprietà di EffekseerCore 1.80.8 (Dev/Editor/EffekseerCore/Data): un nome
// sbagliato l'editor lo ignora in silenzio, per questo cuoci.mjs rilegge il risultato e controlla che ogni valore sia
// arrivato.

import { writeFileSync, readFileSync, existsSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const QUI = dirname(fileURLToPath(import.meta.url));
const CARTELLA = join(QUI, '../../src/grafica/fx/effetti');
const FORZA = process.argv.includes('--forza');
const GENERATO = '<!-- GENERATO da strumenti/effekseer/genera-effetti.mjs: se lo salvi dall\'editor diventa tuo -->';

// ---------------------------------------------------------------- mattoni dell'XML

const tag = (nome, ...dentro) => `<${nome}>${dentro.flat().filter((x) => x !== '' && x != null).join('')}</${nome}>`;
const num = (v) => String(Math.round(v * 100000) / 100000);
// FloatWithRandom / IntWithRandom: un numero fisso o [minimo, massimo]
const caso = (v, intero = false) => {
  const [a, b] = Array.isArray(v) ? v : [v, v];
  const f = intero ? Math.round : (x) => x;
  // per gli interi l'editor rifà il centro con la divisione intera ((9 + 14) / 2 = 11): uguale qui, se no il controllo
  // di cuoci.mjs vede un valore cambiato
  const centro = intero ? Math.floor((f(a) + f(b)) / 2) : (a + b) / 2;
  return [tag('Center', num(centro)), tag('Max', num(f(b))), tag('Min', num(f(a)))];
};
const vettore = (v) => ['X', 'Y', 'Z'].map((k, i) => tag(k, caso(v[i])));            // Vector3DWithRandom
const fisso3 = (v) => ['X', 'Y', 'Z'].map((k, i) => tag(k, num(v[i])));              // Vector3D
const colore = (c) => ['R', 'G', 'B', 'A'].map((k, i) => tag(k, caso(c[i] ?? 255, true)));   // ColorWithRandom
const coloreFisso = (c) => ['R', 'G', 'B', 'A'].map((k, i) => tag(k, num(c[i] ?? 255)));      // Color

// curve (EasingType di EffekseerCore): lineare 1, esce piano (ease out) quadratica 11, cubica 21, quartica 31
const CURVA = { lineare: 1, fuoriPiano: 11, fuoriPiano3: 21, fuoriPiano4: 31, entraPiano: 10 };
const BLEND = { opaco: 0, alfa: 1, somma: 2 };
const BILLBOARD = { faccia: 0, ruotato: 3, direzione: 4 };

// ---------------------------------------------------------------- un nodo (uno strato dell'effetto)
// quanti: particelle; ogni: fotogrammi tra una e l'altra (0 = tutte insieme); ritardo: fotogrammi prima della prima;
// vita: [min, max] fotogrammi; partenza: { raggio, giuX: [gradi], giroY } sfera da cui nascono (asse +Y verso fuori);
// corsa: [min, max] metri percorsi verso fuori in tutta la vita, con la curva «fuoriPiano» (parte veloce, rallenta);
// sale: metri verso l'alto in tutta la vita (si somma alla corsa); scala: { da, a, curva } diametro in metri, oppure
// { x: [da, a], y: [da, a] } per le scintille allungate; giro: gradi casuali sul piano dello schermo + gradi al
// fotogramma; tex: { file, celle: 2 (2×2), lato: px, cambio: fotogrammi per cella }; colore: { da: [r,g,b,a], a: [...] };
// luce: moltiplicatore sopra il bianco (solo nei nodi in somma); sfuma: { entra, esce } fotogrammi.
function nodo(p) {
  const vita = p.vita;
  const comuni = tag('CommonValues',
    tag('MaxGeneration', tag('Value', p.quanti)),
    tag('Life', caso(vita, true)),
    tag('Generation',
      tag('GenerationTime', caso(p.ogni || 0.0001)),
      p.ritardo ? tag('GenerationTimeOffset', caso(p.ritardo)) : ''));

  // dove nasce: una sfera (o un punto). Con EffectsRotation l'asse +Y della particella guarda fuori dalla sfera:
  // la «corsa» lungo +Y è un'esplosione verso fuori.
  const pz = p.partenza || { raggio: 0 };
  const generazione = tag('GenerationLocationValues',
    tag('EffectsRotation', 'True'),
    tag('Type', 1),
    tag('Sphere',
      tag('Radius', caso(pz.raggio ?? 0)),
      tag('RotationX', caso(pz.giuX ?? [0, 180])),
      tag('RotationY', caso(pz.giroY ?? [-180, 180]))));

  // come si muove: dall'origine a un punto «corsa» metri più fuori, con la curva che rallenta. Il «sale» è sull'asse
  // della particella, non del mondo: per salire davvero serve partenza.giuX vicino a 0 (verso l'alto).
  const corsa = p.corsa ?? [0, 0];
  const posizione = tag('LocationValues',
    tag('Type', 2),
    tag('Easing',
      tag('Start', vettore([0, 0, 0])),
      tag('End', vettore([0, corsa, 0])),
      tag('Type', CURVA[p.curvaCorsa || 'fuoriPiano3'])));

  const giro = p.giro || [0, 0];
  const rotazione = tag('RotationValues',
    tag('Type', 1),
    tag('PVA',
      tag('Rotation', vettore([0, 0, [-giro[0], giro[0]]])),
      tag('Velocity', vettore([0, 0, [-giro[1], giro[1]]]))));

  let scala;
  if (p.scala.x) {
    scala = tag('ScalingValues', tag('Type', 2), tag('Easing',
      tag('Start', vettore([p.scala.x[0], p.scala.y[0], 1])),
      tag('End', vettore([p.scala.x[1], p.scala.y[1], 1])),
      tag('Type', CURVA[p.scala.curva || 'lineare'])));
  } else {
    scala = tag('ScalingValues', tag('Type', 4), tag('SingleEasing',
      tag('Start', caso(p.scala.da)),
      tag('End', caso(p.scala.a)),
      tag('Type', CURVA[p.scala.curva || 'fuoriPiano3'])));
  }

  const t = p.tex;
  const celle = t.celle || 1;
  const comuniDisegno = tag('RendererCommonValues',
    tag('ColorTexture', `tex/${t.file}`),
    tag('AlphaBlend', BLEND[p.blend]),
    p.luce && p.luce !== 1 ? tag('EmissiveScaling', num(p.luce)) : '',
    p.sfuma?.entra ? [tag('FadeInType', 1), tag('FadeIn', tag('Frame', num(p.sfuma.entra)))] : '',
    p.sfuma?.esce ? [tag('FadeOutType', 1), tag('FadeOut', tag('Frame', num(p.sfuma.esce)))] : '',
    celle > 1 ? [
      tag('UV', 2),
      tag('UVAnimation',
        tag('AnimationParams',
          tag('Start', tag('X', 0), tag('Y', 0)),
          tag('Size', tag('X', t.lato / celle), tag('Y', t.lato / celle)),
          tag('FrameLength', tag('Value', t.cambio || 1000)),
          tag('FrameCountX', celle),
          tag('FrameCountY', celle),
          tag('LoopType', t.cambio ? 1 : 0),
          tag('StartSheet', caso([0, celle * celle - 1], true))),
        t.cambio ? tag('FlipbookInterpolationType', 1) : ''),
    ] : '');

  const disegno = tag('DrawingValues',
    tag('Type', 2),
    tag('ColorAll',
      tag('Type', 2),
      tag('Easing',
        tag('Start', colore(p.colore.da)),
        tag('End', colore(p.colore.a ?? p.colore.da)))),
    tag('Sprite', tag('Billboard', BILLBOARD[p.billboard || 'ruotato'])));

  return tag('Node', tag('Name', p.nome), comuni, posizione, rotazione, scala, generazione, comuniDisegno, disegno,
    '<Children></Children>');
}

function progetto(nodi, fine) {
  // l'editor vuole esattamente due cose nel documento (la dichiarazione e <EffekseerProject>): il segno va dentro
  return '<?xml version="1.0" encoding="utf-8"?>\n' + tag('EffekseerProject', GENERATO,
    tag('Root', tag('Name', 'Root'), tag('Children', nodi.map(nodo))),
    tag('ToolVersion', '1.80.8'), tag('Version', 3), tag('StartFrame', 0), tag('EndFrame', fine), tag('IsLoop', 'False')) + '\n';
}

// ---------------------------------------------------------------- i colori (skill §2.3, sRGB come si vedono)
const C = {
  nucleo: [255, 244, 214],
  fuocoChiaro: [255, 226, 170],
  // il fuoco appena nato: giallo-arancio. Con la curva di tono neutra della scena un arancio molto luminoso diventa
  // color salmone (rosa); il verde deve restare alto dove il fuoco è più chiaro (12/12, foto delle prove)
  fuocoCaldo: [255, 210, 130],
  fuoco: [255, 168, 72],
  bordo: [214, 84, 28],
  brace: [120, 40, 18],
  fuliggine: [38, 32, 29],
  fumo: [92, 84, 78],
  scintilla: [255, 214, 140],
  scintillaFredda: [255, 160, 70],
  // la fine di uno strato molto luminoso (lampo, bagliore): giallo, non arancio. Regola (12/12): negli strati che
  // superano il bianco (somma o luce > 1,5) il verde resta ≥ 210 su 255, se no la curva di tono lo fa salmone
  caldoChiaro: [255, 214, 150],
  // (15/12, giro 3) il corpo della palla di fuoco e il cuore del flak: arancio rosso che si spegne in rosso scuro.
  // Si possono usare perché questi strati ora hanno luce ≤ 1,2 (restano sotto il bianco: la curva di tono non li
  // schiarisce in sabbia); il chiaro lo fanno il Cuore e il Lampo, sommati, che restano gialli (verde ≥ 210)
  fuocoRosso: [255, 150, 62],
  rossoScuro: [150, 38, 14],
  fuligginePiena: [24, 21, 20],
  fumoNero: [58, 53, 50],
};
const a = (c, alfa) => [...c, alfa];

// ---------------------------------------------------------------- gli effetti

// SCOPPIO: un caccia che salta (scala 1; una nave o una bomba si suonano più grandi). Strati dal fondo:
// fuliggine (alfa, nasce 3 fotogrammi dopo) → palla di fuoco (alfa con luce: sommati, otto sbuffi arancio facevano un
// cuore rosa; si gonfia in fretta e rallenta, le celle si
// fondono una nell'altra) → bagliore → lampo (5 fotogrammi) → onda d'urto leggera → scintille allungate → braci.
// Il fumo che resta e i detriti con la scia restano di fiamme.js (illuminati dal sole, vivono 5-8 s).
// Giro 2 (13/12, W4b, ritocco fatto da Claude): palla di fuoco più grande e lunga (12 sbuffi, fino a 1 s), cuore più
// chiaro e più lungo, fuliggine più ampia, scintille più numerose e lunghe, braci che restano accese nel fumo.
const scoppio = [
  // giro 3 (15/12): fuliggine quasi nera che nasce prima (2 fotogrammi) e resta scura, il fumo nero che sale lo
  // continua fiamme.js
  { nome: 'Fuliggine', quanti: 8, ritardo: 2, vita: [90, 140], blend: 'alfa',
    partenza: { raggio: [0.6, 2.2], giuX: [0, 110] }, corsa: [3, 6.5],
    scala: { da: [4, 5], a: [13, 17] }, giro: [180, 0.6],
    tex: { file: 'fumo.png', celle: 2, lato: 512, cambio: 40 },
    colore: { da: a(C.fuligginePiena, 248), a: a(C.fumoNero, 215) }, sfuma: { entra: 3, esce: 60 } },
  // giro 3: via il color sabbia. Prima il corpo era giallo-arancio con luce 1,9: oltre il bianco la curva di tono lo
  // schiariva in beige tra 0,15 e 0,3 s. Ora arancio rosso con luce 1,15 (sotto il bianco: il colore resta) che si
  // spegne in rosso scuro ai bordi
  { nome: 'Fuoco', quanti: 12, vita: [40, 62], blend: 'alfa', luce: 1.15,
    partenza: { raggio: [0.6, 2], giuX: [0, 150] }, corsa: [3, 6],
    scala: { da: [3, 4], a: [9, 12] }, giro: [180, 1.5],
    tex: { file: 'fuoco.png', celle: 2, lato: 512, cambio: 14 },
    colore: { da: a(C.fuocoRosso, 255), a: a(C.rossoScuro, 255) }, sfuma: { esce: 26 } },
  { nome: 'Bagliore', quanti: 1, vita: 16, blend: 'somma', luce: 1.4, billboard: 'faccia',
    scala: { da: 16, a: 26 }, tex: { file: 'bagliore.png' },
    colore: { da: a([255, 215, 150], 200), a: a(C.caldoChiaro, 0) } },
  // il cuore: pochi sbuffi gialli sommati dentro la palla, brevi (il chiaro al centro, il corpo resta arancio rosso)
  { nome: 'Cuore', quanti: 4, vita: [14, 22], blend: 'somma', luce: 1.4,
    partenza: { raggio: [0.2, 1] }, corsa: [0.5, 2],
    scala: { da: [2.4, 3.2], a: [5, 6.5] }, giro: [180, 2],
    tex: { file: 'fuoco.png', celle: 2, lato: 512, cambio: 8 },
    colore: { da: a([255, 236, 180], 210), a: a(C.caldoChiaro, 0) } },
  // il nucleo bianco: 5 fotogrammi (prima 6), più chiaro
  { nome: 'Lampo', quanti: 1, vita: 5, blend: 'somma', luce: 2.8,
    scala: { da: 9, a: 15 }, giro: [180, 0], tex: { file: 'lampo.png' },
    colore: { da: a([255, 250, 236], 255), a: a(C.caldoChiaro, 0) } },
  // l'onda d'urto: un anello caldo sommato (si vede sul mare e sul fumo) più forte di prima
  { nome: 'Onda', quanti: 1, ritardo: 1, vita: 14, blend: 'somma', luce: 1, billboard: 'faccia',
    scala: { da: 4, a: 36, curva: 'fuoriPiano' }, tex: { file: 'anello.png' },
    colore: { da: a([255, 228, 190], 120), a: a([255, 214, 160], 0) } },
  // giro 3: e un anello chiaro in alfa (la condensa dell'onda), che si legge anche sul cielo chiaro dove la luce
  // sommata non si vede
  { nome: 'Condensa', quanti: 1, ritardo: 1, vita: 16, blend: 'alfa', billboard: 'faccia',
    scala: { da: 5, a: 40, curva: 'fuoriPiano' }, tex: { file: 'anello.png' },
    colore: { da: a([236, 234, 228], 120), a: a([226, 224, 220], 0) } },
  { nome: 'Scintille', quanti: 22, vita: [22, 44], blend: 'somma', luce: 2.1, billboard: 'direzione',
    partenza: { raggio: 0.5, giuX: [0, 165] }, corsa: [16, 32], curvaCorsa: 'fuoriPiano',
    scala: { x: [0.45, 0.12], y: [4.0, 0.9] }, tex: { file: 'scintilla.png' },
    colore: { da: a(C.scintilla, 255), a: a(C.scintillaFredda, 255) }, sfuma: { esce: 12 } },
  // braci: punti arancio che escono piano e restano accesi dentro il fumo per più di un secondo
  { nome: 'Braci', quanti: 8, ritardo: 6, vita: [60, 95], blend: 'somma', luce: 1.5, billboard: 'faccia',
    partenza: { raggio: [0.5, 2], giuX: [0, 150] }, corsa: [3, 7], curvaCorsa: 'fuoriPiano',
    scala: { da: [0.5, 0.8], a: [0.25, 0.4], curva: 'lineare' }, tex: { file: 'bagliore.png' },
    colore: { da: a(C.fuoco, 255), a: a(C.brace, 0) } },
];

// COLPO: un proiettile che prende un aereo o una nave. Piccolo e brevissimo: lampo, bagliore, una fiammata, scintille.
// Il grigio che resta lo fa fiamme.js. Giro 2 (13/12): fiammata arancio di un quinto di secondo, più scintille.
const colpo = [
  { nome: 'Fiammata', quanti: 2, vita: [9, 14], blend: 'alfa', luce: 1.8,
    partenza: { raggio: [0.05, 0.3] }, corsa: [0.3, 0.9],
    scala: { da: [0.9, 1.2], a: [2.2, 2.8] }, giro: [180, 2],
    tex: { file: 'fuoco.png', celle: 2, lato: 512, cambio: 6 },
    colore: { da: a(C.fuocoCaldo, 255), a: a(C.bordo, 200) }, sfuma: { esce: 6 } },
  { nome: 'Bagliore', quanti: 1, vita: 8, blend: 'somma', luce: 1.4, billboard: 'faccia',
    scala: { da: 3.4, a: 5 }, tex: { file: 'bagliore.png' },
    colore: { da: a([255, 220, 160], 220), a: a(C.caldoChiaro, 0) } },
  // giro 3 (15/12): il colpo a segno si deve vedere da dove si spara (100-300 m): lampo più grande e più chiaro
  { nome: 'Lampo', quanti: 1, vita: 4, blend: 'somma', luce: 2.6,
    scala: { da: 2.8, a: 3.8 }, giro: [180, 0], tex: { file: 'lampo.png' },
    colore: { da: a([255, 250, 236], 255), a: a(C.caldoChiaro, 0) } },
  // e più scintille, più lunghe (le schegge scure che cadono le fa fiamme.js)
  { nome: 'Scintille', quanti: 14, vita: [9, 20], blend: 'somma', luce: 2.1, billboard: 'direzione',
    partenza: { raggio: 0.1 }, corsa: [5, 13], curvaCorsa: 'fuoriPiano',
    scala: { x: [0.22, 0.06], y: [1.9, 0.45] }, tex: { file: 'scintilla.png' },
    colore: { da: a(C.scintilla, 255), a: a(C.scintillaFredda, 255) }, sfuma: { esce: 6 } },
];

// FLAK: lo scoppio di una granata contraerea. Lampo, un cuore di fuoco che dura un terzo di secondo, uno sbuffo scuro
// che si apre di colpo (la nuvola che resta e si allarga piano la fa fiamme.js), scintille.
// Giro 2 (13/12): lampo e bagliore più grandi (si vede da lontano nel cielo), fuoco che dura mezzo secondo, sbuffo
// scuro più ampio, il doppio delle schegge e più lunghe.
const flak = [
  // giro 3 (15/12, «flak nero col cuore rosso»): lo sbuffo quasi nero e coprente
  { nome: 'Scuro', quanti: 5, ritardo: 1, vita: [50, 75], blend: 'alfa',
    partenza: { raggio: [0.3, 1.2] }, corsa: [1.8, 3.6],
    scala: { da: [3, 4], a: [9.5, 13], curva: 'fuoriPiano4' }, giro: [180, 0.4],
    tex: { file: 'fumo.png', celle: 2, lato: 512 },
    colore: { da: a([22, 20, 19], 250), a: a([52, 48, 45], 215) }, sfuma: { esce: 36 } },
  // il cuore: rosso arancio con luce 1,2 (sotto il bianco, resta rosso) che si spegne in rosso scuro
  { nome: 'Fuoco', quanti: 5, vita: [18, 30], blend: 'alfa', luce: 1.2,
    partenza: { raggio: [0.2, 1] }, corsa: [1, 2.2],
    scala: { da: [2.2, 3], a: [5, 7] }, giro: [180, 2],
    tex: { file: 'fuoco.png', celle: 2, lato: 512, cambio: 8 },
    colore: { da: a([255, 132, 52], 255), a: a([140, 30, 10], 255) }, sfuma: { esce: 12 } },
  { nome: 'Bagliore', quanti: 1, vita: 12, blend: 'somma', luce: 1.4, billboard: 'faccia',
    scala: { da: 12, a: 18 }, tex: { file: 'bagliore.png' },
    colore: { da: a([255, 212, 150], 190), a: a(C.caldoChiaro, 0) } },
  { nome: 'Lampo', quanti: 1, vita: 5, blend: 'somma', luce: 2.6,
    scala: { da: 8, a: 12 }, giro: [180, 0], tex: { file: 'lampo.png' },
    colore: { da: a(C.nucleo, 255), a: a(C.caldoChiaro, 0) } },
  { nome: 'Scintille', quanti: 14, vita: [12, 26], blend: 'somma', luce: 2, billboard: 'direzione',
    partenza: { raggio: 0.3 }, corsa: [8, 18], curvaCorsa: 'fuoriPiano',
    scala: { x: [0.32, 0.1], y: [2.8, 0.7] }, tex: { file: 'scintilla.png' },
    colore: { da: a(C.scintilla, 255), a: a(C.scintillaFredda, 255) }, sfuma: { esce: 8 } },
];

const EFFETTI = { scoppio: [scoppio, 150], colpo: [colpo, 30], flak: [flak, 85] };

mkdirSync(CARTELLA, { recursive: true });
for (const [nome, [nodi, fine]] of Object.entries(EFFETTI)) {
  const file = join(CARTELLA, `${nome}.efkproj`);
  if (existsSync(file) && !FORZA && !readFileSync(file, 'utf8').includes(GENERATO)) {
    console.log(`${nome}.efkproj: salvato dall'editor, lo lascio com'è (--forza per riscriverlo)`);
    continue;
  }
  writeFileSync(file, progetto(nodi, fine));
  console.log(`${nome}.efkproj: scritto (${nodi.length} strati)`);
}

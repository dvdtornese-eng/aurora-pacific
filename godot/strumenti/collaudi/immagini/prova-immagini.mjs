// Controprove del confronto delle foto: ogni controllo deve diventare rosso almeno una volta.
// Uso: node prova-immagini.mjs [--tieni]   (con --tieni la cartella temporanea resta, per guardare la pagina)
import assert from 'node:assert/strict';
import { mkdtempSync, mkdirSync, writeFileSync, readFileSync, rmSync, existsSync, copyFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import { deflateSync, crc32 } from 'node:zlib';
import { leggi, scrivi, codifica } from './png.mjs';
import { confronta } from './confronta.mjs';

const QUI = dirname(fileURLToPath(import.meta.url));
const base = mkdtempSync(join(tmpdir(), 'prova-immagini-'));
let fatte = 0, fallite = 0;

function prova(nome, fn) {
  fatte++;
  try {
    fn();
    console.log(`  ok    ${nome}`);
  } catch (e) {
    fallite++;
    console.log(`  ROSSO ${nome}: ${e.message.split('\n')[0]}`);
  }
}

// ---------------------------------------------------------------- una scena finta ma credibile

// Cielo sfumato, mare ondoso, isola, aereo di 20x12 e HUD. Ogni punto è la media di 4x4 campioni,
// così «sposta: 0.5» muove davvero i bordi di mezzo pixel.
function scena({ l = 844, a = 390, sposta = 0, aereo = true, coloreAereo = [46, 58, 40] } = {}) {
  const dati = new Uint8Array(l * a * 4);
  const orizzonte = a * 0.45, ax = Math.round(l * 0.6) + 3, ay = Math.round(a * 0.3) + 5;
  const punto = (x, y) => {
    if (aereo && x >= ax && x < ax + 20 && y >= ay && y < ay + 12) return coloreAereo;
    if ((x >= 16 && x < 176 && y >= 16 && y < 40) || Math.hypot(x - (l - 70), y - (a - 70)) < 42) return [16, 24, 36];
    if ((x >= 24 && x < 120 && y >= 24 && y < 30) || Math.hypot(x - (l - 70), y - (a - 70)) < 45) return [240, 244, 250];
    if (Math.hypot((x - l * 0.25) / 3, y - orizzonte) < 34 && y < orizzonte) return [62, 112, 58];
    if (y < orizzonte) {
      const t = y / orizzonte;
      return [70 + 130 * t, 130 + 90 * t, 205 + 35 * t];
    }
    const onda = Math.sin(x / 9 + Math.sin(y / 5) * 2) * 9 + Math.sin(y / 3.1 + x / 23) * 7;
    return [18 + onda, 74 + onda + (y - orizzonte) / 12, 108 + onda];
  };
  for (let y = 0; y < a; y++) {
    for (let x = 0; x < l; x++) {
      let r = 0, g = 0, b = 0;
      for (let j = 0; j < 4; j++)
        for (let i = 0; i < 4; i++) {
          const c = punto(x + (i + 0.5) / 4 - sposta, y + (j + 0.5) / 4 - sposta);
          r += c[0]; g += c[1]; b += c[2];
        }
      const p = (y * l + x) * 4;
      dati[p] = Math.round(r / 16); dati[p + 1] = Math.round(g / 16); dati[p + 2] = Math.round(b / 16); dati[p + 3] = 255;
    }
  }
  return { larghezza: l, altezza: a, dati };
}

const cambia = (img, fn) => {
  const dati = Uint8Array.from(img.dati);
  for (let p = 0; p < dati.length; p += 4)
    for (let c = 0; c < 3; c++) dati[p + c] = Math.max(0, Math.min(255, Math.round(fn(dati[p + c], p + c))));
  return { ...img, dati };
};

// Numeri «a caso» sempre uguali.
let seme = 12345;
const caso = () => (seme = (seme * 1103515245 + 12345) % 2147483648) / 2147483648;

const BUONA = scena();

// ---------------------------------------------------------------- un giro finto

let giri = 0;
// foto: { tappa: immagine | Buffer | null (dichiarata ma assente) }; rif: { tappa: immagine }
function giro(foto, rif = {}, opzioni = {}, rapportoExtra = {}) {
  const dir = join(base, `giro-${++giri}`);
  const terna = ['banco', 'linux', 'iphone-lato'];
  const uscite = join(dir, 'uscite'), riferimenti = join(dir, 'riferimenti');
  const u = join(uscite, ...terna), r = join(riferimenti, ...terna);
  mkdirSync(u, { recursive: true });
  mkdirSync(r, { recursive: true });
  const metti = (p, x) => (Buffer.isBuffer(x) ? writeFileSync(p, x) : scrivi(p, x));
  for (const [nome, x] of Object.entries(foto)) if (x) metti(join(u, `${nome}.png`), x);
  for (const [nome, x] of Object.entries(rif)) metti(join(r, `${nome}.png`), x);
  writeFileSync(join(u, 'rapporto.json'), JSON.stringify({
    versione: 1, progetto: 'banco', piattaforma: 'linux', formato: 'iphone-lato', finito: true,
    dispositivo: { finestra: [844, 390] },
    tappe: Object.keys(foto).map((nome) => ({ nome, foto: `${nome}.png` })), ...rapportoExtra,
  }));
  return { dir, uscite, riferimenti, ...opzioni };
}

function attesa(nome, esito, codice, nuova, rif = BUONA, motivo = null) {
  prova(nome, () => {
    const r = confronta(giro({ volo: nuova }, rif ? { volo: rif } : {}));
    assert.equal(r.foto[0].esito, esito, `esito ${r.foto[0].esito} (${r.foto[0].motivi.join('; ')})`);
    assert.equal(r.codice, codice, `codice ${r.codice}`);
    if (motivo) assert.match(r.foto[0].motivi.join('; '), motivo);
  });
}

console.log('Confronto');
attesa('identica → uguale', 'uguale', 0, BUONA);
attesa('rumore minimo → uguale', 'uguale', 0, cambia(BUONA, (v) => v + Math.floor(caso() * 7) - 3));
attesa('bordi spostati di mezzo pixel → uguale', 'uguale', 0, scena({ sposta: 0.5 }));
attesa('aereo 20x12 sparito → cambiata', 'cambiata', 1, scena({ aereo: false }), BUONA, /riquadri cambiati/);
attesa('aereo poco contrastato sparito → cambiata', 'cambiata', 1, scena({ aereo: false }),
  scena({ coloreAereo: [150, 178, 208] }), /riquadri cambiati|struttura/);
attesa('scena schiarita del 15% → cambiata', 'cambiata', 1, cambia(BUONA, (v) => v * 1.15), BUONA, /luminosità/);
attesa('deriva di colore → cambiata', 'cambiata', 1, cambia(BUONA, (v, i) => v + (i % 4 === 0 ? 12 : 0)), BUONA, /colore/);

console.log('Foto sana');
const piena = (r, g, b) => cambia(BUONA, (_, i) => [r, g, b][i % 4]);
attesa('schermo nero → rotta', 'rotta', 1, piena(0, 0, 0), BUONA, /nero/);
attesa('schermo nero senza riferimento → rotta', 'rotta', 1, piena(0, 0, 0), null, /nero/);
attesa('tinta unita → rotta', 'rotta', 1, piena(120, 180, 220), BUONA, /colore solo/);
const conMacchia = piena(190, 195, 200);
for (let y = 10; y < 40; y++) conMacchia.dati.fill(30, (y * 844 + 10) * 4, (y * 844 + 110) * 4);
attesa('quasi tutta uguale → rotta', 'rotta', 1, conMacchia, null, /quasi tutta uguale/);
attesa('scena sbiadita dalla nebbia → rotta', 'rotta', 1, cambia(BUONA, (v) => 190 + (v - 128) * 0.12), null, /sbiadita/);
attesa('file mancante → mancante', 'mancante', 1, null);
prova('file dichiarato, assente e senza riferimento → rotta', () => {
  assert.equal(confronta(giro({ volo: null })).foto[0].esito, 'rotta');
});
const intera = codifica(BUONA);
attesa('PNG troncato → rotta', 'rotta', 1, intera.subarray(0, intera.length >> 1), BUONA, /troncato/);
const guasta = Buffer.from(intera);
guasta[guasta.length >> 1] ^= 1;
attesa('PNG con un bit rovinato → rotta (CRC)', 'rotta', 1, guasta, BUONA, /CRC/);
attesa('dimensione sbagliata → rotta', 'rotta', 1, scena({ l: 843 }), BUONA, /dimensione 843x390/);

console.log('Giro intero');
prova('senza riferimento → nuova, codice 0; con --nuove-vietate 1', () => {
  const g = giro({ volo: BUONA });
  const r = confronta(g);
  assert.deepEqual([r.foto[0].esito, r.codice], ['nuova', 0]);
  assert.equal(confronta({ ...g, nuoveVietate: true }).codice, 1);
});
prova('zero foto → codice 2', () => assert.equal(confronta(giro({})).codice, 2));
prova('zero foto perché il piano le esclude → codice 0', () => assert.equal(confronta(giro({}, {}, {}, { tappe: [{ nome: 'volo', foto: null, senza_foto: true }] })).codice, 0));
prova('zero foto senza che il piano lo dica → codice 2', () => assert.equal(confronta(giro({}, {}, {}, { tappe: [{ nome: 'volo', foto: null }] })).codice, 2));
prova('cartella delle uscite vuota → codice 2', () => {
  const vuota = join(base, 'vuota');
  mkdirSync(vuota);
  assert.equal(confronta({ uscite: vuota, riferimenti: vuota }).codice, 2);
});
prova('riferimento di una tappa non più dichiarata → mancante', () => {
  const r = confronta(giro({ volo: BUONA }, { volo: BUONA, mare: BUONA }));
  assert.deepEqual([r.conteggi.mancante, r.codice], [1, 1]);
});
prova('formato saltato di una piattaforma provata → mancante', () => {
  const g = giro({ volo: BUONA }, { volo: BUONA });
  mkdirSync(join(g.riferimenti, 'banco', 'linux', 'mac'), { recursive: true });
  scrivi(join(g.riferimenti, 'banco', 'linux', 'mac', 'volo.png'), BUONA);
  assert.deepEqual([confronta(g).conteggi.mancante, confronta(g).codice], [1, 1]);
  assert.equal(confronta({ ...g, solo: 'banco/linux/iphone-lato' }).codice, 0);
  assert.equal(confronta({ ...g, solo: '*/*/ipad-lato,*/*/iphone-lato' }).codice, 0);
  assert.equal(confronta({ ...g, solo: '*/*/mac,*/*/iphone-lato' }).codice, 1);
});
prova('rapporto con finito: false → codice 1', () =>
  assert.equal(confronta(giro({ volo: BUONA }, { volo: BUONA }, {}, { finito: false })).codice, 1));
prova('rapporto.json illeggibile → codice 2', () => {
  const g = giro({ volo: BUONA });
  writeFileSync(join(g.uscite, 'banco', 'linux', 'iphone-lato', 'rapporto.json'), '{');
  assert.equal(confronta(g).codice, 2);
});
prova('--solo che non trova niente → codice 2', () =>
  assert.equal(confronta({ ...giro({ volo: BUONA }), solo: 'banco/macos' }).codice, 2));
prova('--approva copia solo le foto sane e dice quali', () => {
  const g = giro({ volo: scena({ aereo: false }), mare: BUONA, buio: piena(0, 0, 0) }, { volo: BUONA }, { approva: true });
  const r = confronta(g);
  assert.equal(r.approvate.length, 2);
  assert.ok(!existsSync(join(g.riferimenti, 'banco/linux/iphone-lato/buio.png')));
  assert.equal(r.codice, 1);
  const dopo = confronta({ ...g, approva: false });
  assert.deepEqual([dopo.conteggi.uguale, dopo.conteggi.rotta], [2, 1]);
});
prova('--approva con --tappe lascia stare le altre', () => {
  const r = confronta({ ...giro({ volo: BUONA, mare: BUONA }, {}, { approva: true }), tappe: 'mare' });
  assert.deepEqual(r.approvate, ['banco/linux/iphone-lato/mare.png (aggiunta)']);
});
prova('eccezione alle soglie: vale solo con il suo «perché»', () => {
  const g = giro({ volo: cambia(BUONA, (v) => v * 1.15) }, { volo: BUONA });
  const dati = JSON.parse(readFileSync(join(QUI, 'soglie.json'), 'utf8'));
  const file = join(g.dir, 'soglie.json');
  const eccezione = { tappa: 'volo', soglie: { scartoLuma: 40, scartoCroma: 40, quotaIntera: 1, quotaRiquadro: 1, ssimMinimo: -1 } };
  writeFileSync(file, JSON.stringify({ ...dati, eccezioni: [eccezione] }));
  assert.throws(() => confronta({ ...g, soglie: file }), /perché/);
  writeFileSync(file, JSON.stringify({ ...dati, eccezioni: [{ ...eccezione, 'perché': 'prova' }] }));
  assert.equal(confronta({ ...g, soglie: file }).foto[0].esito, 'uguale');
});
prova('riga di comando e pagina HTML', () => {
  const g = giro({ volo: scena({ aereo: false }), mare: BUONA, nuova: BUONA }, { volo: BUONA, mare: BUONA, sparita: BUONA });
  const rapporto = join(g.dir, 'resoconto');
  mkdirSync(rapporto);
  writeFileSync(join(rapporto, 'esito-prove.json'), JSON.stringify({ titolo: 'Prove', esito: 'verde', righe: [{ nome: '<volo>', esito: 'verde', dettaglio: '12 controlli' }] }));
  const p = spawnSync(process.execPath, [join(QUI, 'confronta.mjs'), '--uscite', g.uscite, '--riferimenti', g.riferimenti, '--rapporto', rapporto], { encoding: 'utf8' });
  assert.equal(p.status, 1, p.stderr);
  const html = readFileSync(join(rapporto, 'index.html'), 'utf8');
  assert.match(html, /non verificato/);
  assert.match(html, /&#60;volo&#62;/);
  assert.doesNotMatch(html, /https?:\/\//);
  for (const [, src] of html.matchAll(/(?:src|href)="([^"]+)"/g)) assert.ok(existsSync(join(rapporto, src)), `manca ${src}`);
  const rifatta = spawnSync(process.execPath, [join(QUI, 'rapporto-html.mjs'), rapporto], { encoding: 'utf8' });
  assert.equal(rifatta.status, 0, rifatta.stderr);
});

console.log('PNG');
// Immagine piccola con colori, grigi e trasparenze scelti apposta.
function campione(tipo) {
  const l = 37, a = 23, dati = new Uint8Array(l * a * 4);
  for (let i = 0; i < l * a; i++) {
    let [r, g, b, alfa] = [(i * 7) & 255, (i * 3 + (i >> 5)) & 255, (i * i) & 255, 255];
    if (tipo.startsWith('grigio')) g = b = r;
    if (tipo === 'palette') [r, g, b] = [(i % 40) * 6, 255 - (i % 40) * 5, (i % 40) * 3];
    if (tipo === 'rgba' || tipo === 'grigio-alfa') alfa = (i * 11) & 255;
    dati.set([r, g, b, alfa], i * 4);
  }
  return { larghezza: l, altezza: a, dati };
}
const TIPI = ['grigio', 'grigio-alfa', 'rgb', 'rgba', 'palette'];
prova('andata e ritorno: ogni tipo di colore e ogni filtro', () => {
  for (const tipo of TIPI)
    for (const filtro of [0, 1, 2, 3, 4, 'misti']) {
      const img = campione(tipo);
      assert.deepEqual(leggi(codifica(img, { tipo, filtro })), img, `${tipo}, filtro ${filtro}`);
    }
});
const conConvert = spawnSync('convert', ['-version']).status === 0;
if (conConvert) {
  prova('PNG scritti da ImageMagick: letti giusti', () => {
    const forme = { grigio: ['-define', 'png:color-type=0'], 'grigio-alfa': ['-define', 'png:color-type=4'],
      rgb: ['-define', 'png:color-type=2'], rgba: ['-define', 'png:color-type=6'], palette: ['-define', 'png:color-type=3'] };
    for (const tipo of TIPI) {
      const img = campione(tipo);
      const da = join(base, `${tipo}-da.png`), a = join(base, `${tipo}-a.png`);
      scrivi(da, img, { tipo: tipo === 'palette' ? 'rgb' : tipo });
      const p = spawnSync('convert', [da, '-strip', ...forme[tipo], '-define', 'png:bit-depth=8', a], { encoding: 'utf8' });
      assert.equal(p.status, 0, p.stderr);
      assert.equal(readFileSync(a)[25], Number(forme[tipo][1].split('=')[1]), `${tipo}: convert ha scritto un altro tipo`);
      assert.deepEqual(leggi(a), img, tipo);
    }
  });
} else console.log('  --    PNG di un altro programma: non verificato (manca «convert»)');
prova('PNG non gestiti → errore chiaro', () => {
  const rifai = (posto, valore) => {
    const f = Buffer.from(codifica(campione('rgb')));
    f[posto] = valore;
    f.writeUInt32BE(crc32(f.subarray(12, 29)), 29);
    return f;
  };
  assert.throws(() => leggi(rifai(24, 16)), /16 bit/);
  assert.throws(() => leggi(rifai(28, 1)), /interlacciato/);
  assert.throws(() => leggi(Buffer.from('non sono un png')), /non è un PNG/);
  assert.throws(() => leggi(codifica(campione('rgb')).subarray(0, -12)), /IEND/);
});

console.log('Tempo');
prova('una foto 1440x900 diversa, con pagina, sotto 1,5 s', () => {
  const prima = scena({ l: 1440, a: 900 }), dopo = scena({ l: 1440, a: 900, aereo: false, sposta: 0.5 });
  const g = giro({ volo: dopo }, { volo: prima }, {}, { dispositivo: { finestra: [1440, 900] } });
  for (const [nome, extra] of [['solo confronto', {}], ['con pagina', { rapporto: join(g.dir, 'resoconto') }]]) {
    const t = performance.now();
    const r = confronta({ ...g, ...extra });
    const ms = Math.round(performance.now() - t);
    console.log(`        ${nome}: ${ms} ms`);
    assert.equal(r.codice, 1);
    assert.ok(ms < 1500, `${ms} ms`);
  }
});

if (process.argv.includes('--tieni')) console.log(`Cartella tenuta: ${base}`);
else rmSync(base, { recursive: true, force: true });
console.log(fallite ? `${fallite} prove rosse su ${fatte}` : `Tutte le ${fatte} prove superate`);
process.exitCode = fallite ? 1 : 0;

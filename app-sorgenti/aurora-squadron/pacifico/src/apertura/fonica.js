// Aurora Squadron: Pacific 1942 — la fonica del trailer d'apertura (10/12): i suoni REGISTRATI, a tempo con le immagini.
//
// Davide (10/12, «INTRO TRAILER AAA», il suono è la priorità): niente audio sintetico generico, campioni registrati veri
// (motori che si attenuano con la distanza, vento, mitragliatrici, contraerea, colpi, esplosioni, mare, portaerei, radio
// breve), la musica orchestrale sotto e gli effetti che si sentono sopra. Qui i 25 suoni di src/apertura/suoni (tagliati
// e livellati da strumenti/suoni-trailer.py da registrazioni Freesound CC0, vedi CREDITS.md) si mescolano mentre il
// trailer gira:
//   · i motori sono tre anelli continui (il proprio aereo, i gregari, gli Zero) che seguono gli aerei veri della regia:
//     più piano e più scuri quando sono lontani (l'aria si mangia gli acuti), a destra o a sinistra di dove stanno nello
//     schermo, più acuti mentre si avvicinano e più gravi mentre si allontanano (Doppler, dalla velocità vera);
//   · i passaggi vicini (un aereo che sfiora la camera) li trova la regia provando l'inquadratura prima di girarla:
//     qui suona un passaggio registrato col suo massimo nell'istante esatto in cui l'aereo è più vicino;
//   · i colpi (spari, scoppi, bombe, tuffi in mare) partono all'istante del copione sull'orologio dell'audio, lo stesso
//     della musica: suonano a tempo anche se un fotogramma tarda;
//   · il resto è ambiente: vento (quanto corre la camera), mare (quanto è bassa), fuoco (aerei e navi in fiamme vicini),
//     abitacolo (le inquadrature dalla cabina), il muro della contraerea (quanti colpi partono vicino).
// Gli effetti passano da un compressore leggero e dal loro volume (il cursore Effetti del gioco), la musica dal suo
// volume e dal suo arco (sale lungo l'attacco alla flotta, copione.js ARCO_MUSICA); poi tutti e due dalla «dinamica» del
// trailer (copione.js ARCO_MIX: piano sull'oceano e in cabina, pieno sull'attacco, mezzo secondo di silenzio prima del
// titolo) e da un limitatore di sicurezza che lavora solo sui picchi sopra −3 dBFS, poi dal generale (suoni.js).
// (10/12, giro 5) Prima il limitatore era uno solo e basso (−4 dB, rapporto 20) e schiacciava tutto: misurato sul video
// del giro 3, −11,2 LUFS integrati e appena 3,9 LU di escursione, dal sesto secondo alla fine sempre −13..−9 LUFS, il
// titolo non più forte del resto e niente bassi sulle bombe. Le esplosioni grosse abbassano un attimo la musica, così
// il colpo si sente, e portano un colpo di sub (40-60 Hz) sintetizzato qui.
//
// Come è fatta: il «davanti» decide (cosa suona, quanto forte, dove) e produce ordini semplici con l'istante del trailer;
// il «motore» li esegue su un contesto audio. Dal vivo il contesto è quello del gioco; nelle prove (?intro=prova) gli
// ordini si scrivono anche in un registro e renderizza() li rifà su un contesto fuori linea: così il video di verifica
// ha l'audio vero del trailer, calcolato dallo stesso codice, senza un altoparlante.
// Se un suono non arriva (rete), quel suono usa il vecchio sintetizzatore di suoni.js: il trailer non resta mai muto.

import { CAMPIONI as REGISTRATI } from './campioni-dati.js';
import { VOCI } from './voci-dati.js';
// i suoni registrati (Freesound CC0) e le voci radio (giro 5, Kokoro): si caricano e si suonano allo stesso modo
const CAMPIONI = { ...REGISTRATI, ...VOCI };
import { decodifica } from '../suoni.js';

const FREQ = 32000;                 // i file sono mono a 32 kHz: decodificati così
const SUONO = 343;                  // m/s
const ATTESA_MAX = 9000;            // ms: oltre, i suoni che mancano li fa il sintetizzatore
const url = f => new URL(`./suoni/${f}`, import.meta.url).href;

// gli anelli continui: il file, il filtro di partenza, il tono e il punto del file da cui partono (lo stesso motore per
// tre gruppi di aerei non deve battere in fase)
const CANALI = {
  motore: { file: 'merlin', fase: 0 },
  stormo: { file: 'merlin', fase: 2.3, tono: 0.955 },
  zeri: { file: 'merlin', fase: 4.1, tono: 1.13 },
  abitacolo: { file: 'abitacolo', fase: 0 },
  vento: { file: 'vento', fase: 0 },
  mare: { file: 'mare', fase: 1.5 },
  fuoco: { file: 'fuoco', fase: 0 },
  aa: { file: 'sbarramento', fase: 0 },
};
// i livelli di base degli anelli (i file sono tutti livellati a −14 dBFS sul loro mezzo secondo più forte)
const LIVELLO = { motore: 0.95, stormo: 0.8, zeri: 0.75, abitacolo: 0.55, vento: 0.42, mare: 0.5, fuoco: 0.6, aa: 0.62 };

// la distanza in metri dove un suono si sente a metà (ref), il livello e, per gli spari, i file fra cui scegliere
const COLPI = {
  spara: { ref: 28, g: 0.9 },
  raffica: { ref: 45, g: 0.75 },
  colpito: { ref: 22, g: 0.75 },
  esplodi: { ref: 140, g: 1.0 },
  abbatti: { ref: 110, g: 0.7 },
  bomba: { ref: 220, g: 1.1 },
  acqua: { ref: 170, g: 0.85 },
  tuffo: { ref: 120, g: 1.0 },
  flak: { ref: 110, g: 0.8 },
  crepitio: { ref: 160, g: 0.32 },
  campione: { ref: 60, g: 1 },
};

// gli attacchi dei colpi singoli dentro i file (secondi): le .50 di `raffica`, i botti di `cannoncino`
const COLPI_50 = [0.134, 0.265, 0.388, 0.519, 0.653, 0.787, 0.918, 1.046, 1.181];
const COLPI_20 = [0.055, 0.278, 0.553];
const COLPI_CRACK = [0.051, 0.804];

const lim = (x, a, b) => Math.max(a, Math.min(b, x));
// (10/12) gli effetti del trailer rispetto alla musica (−1,4 dB): misurato, prima stavano 10-14 dB sopra e la musica
// quasi non si sentiva; così la musica fa da letto e i colpi la superano di poco (1-2 dB nell'azione)
const QUOTA_EFFETTI = 0.85;
// (giro 5) dopo il limitatore del trailer: −1,2 dB, i picchi veri sotto −1 dBFS (vedi creaMotore)
const RIFINITURA = 0.87;
// l'aria si mangia gli acuti: il filtro passa-basso con la distanza (Hz)
const filtroAria = d => 700 + 15000 * Math.exp(-d / 650);

// ------------------------------------------------------------------------------------------------ il motore

// esegue gli ordini su un contesto audio. t0: l'istante del contesto in cui il trailer era a 0. canali: quali anelli
// unica: { nodo, livello, solo } = musica ed effetti insieme nel limitatore e poi in nodo (il trailer: dal vivo il generale
// del gioco col livello del cursore Effetti; fuori linea la destinazione, solo = 'musica' | 'effetti' per una parte sola).
// Senza unica (il menu dal vivo, senza musica) gli effetti vanno in uscitaEffetti e la musica in uscitaMusica
function creaMotore(ctx, uscitaEffetti, uscitaMusica, buf, musica, t0, canali, arco = null, unica = null, dinamica = null) {
  const ct = T => t0 + T;
  // effetti: somma → compressore leggero → recupero → (volume) → limitatore → generale degli effetti (per sfumare tutto
  // quando si salta). (10/12) Misurato sul mix del trailer: col solo compressore e il recupero a 1,35 gli scoppi della
  // flotta arrivavano a 0 dBFS (142 campioni tagliati, anche sommati al colpo dell'orchestra) e gli effetti stavano
  // 10-14 dB sopra la musica; ora recupero 1, effetti a QUOTA_EFFETTI e un limitatore veloce (prende in anticipo di
  // ~6 ms) per musica ed effetti insieme, i picchi sotto ~−1 dBFS
  const somma = ctx.createGain(); somma.gain.value = 1;
  const comp = ctx.createDynamicsCompressor();
  // (giro 5) il compressore degli effetti più morbido (era −20 dB, 3,5:1): lascia agli scoppi la loro differenza
  comp.threshold.value = -16; comp.knee.value = 8; comp.ratio.value = 2.2; comp.attack.value = 0.006; comp.release.value = 0.3;
  const recupero = ctx.createGain(); recupero.gain.value = 1;
  // (giro 5) il limitatore ora è solo di sicurezza: prende i picchi sopra −3 dBFS (prima −4, ma con tutto il mix
  // spinto dentro: era lui a fare il mix). Non è un muro: rapporto 20, e il DynamicsCompressor del browser aggiunge da
  // solo un guadagno di recupero (makeup, +1,7 dB con −3 e rapporto 20), così quel che passa la soglia esce verso −1 dBFS.
  // Misurato sul mix renderizzato: con −1,5 il colpo del titolo arrivava a −0,1 dBFS, con −3 a −0,6; dopo il limitatore
  // del trailer c'è quindi una rifinitura fissa di −1,2 dB (picchi sotto −1,5)
  const limita = ctx.createDynamicsCompressor();
  limita.threshold.value = -3; limita.knee.value = 0; limita.ratio.value = 20; limita.attack.value = 0.001; limita.release.value = 0.08;
  // la dinamica del trailer (copione.js ARCO_MIX) su musica ed effetti insieme, prima del limitatore
  const dinG = ctx.createGain(); dinG.gain.value = 1;
  dinG.connect(limita);
  const effetti = ctx.createGain(); effetti.gain.value = 1;
  // musica: abbassa (le esplosioni) → arco (il crescendo del copione) → volume → (limitatore) → uscita
  const abbassa = ctx.createGain(); abbassa.gain.value = 1;
  const arcoG = ctx.createGain(); arcoG.gain.value = 1;
  const volMusica = ctx.createGain(); volMusica.gain.value = 1;
  // (giro 5) le voci radio: un loro ramo (non passano dal compressore degli effetti) e, mentre parlano, musica ed
  // effetti un po' più bassi (sottoM, sottoE: guadagni a parte, così gli scoppi che abbassano la musica non li toccano)
  const voci = ctx.createGain(); voci.gain.value = 1;
  const sottoM = ctx.createGain(); sottoM.gain.value = 1;
  const sottoE = ctx.createGain(); sottoE.gain.value = 1;
  somma.connect(comp); comp.connect(recupero); recupero.connect(sottoE);
  abbassa.connect(sottoM); sottoM.connect(arcoG); arcoG.connect(volMusica);
  if (unica) {
    const livE = ctx.createGain(); livE.gain.value = unica.solo === 'musica' ? 0 : (unica.livello ?? 1) * QUOTA_EFFETTI;
    const livM = ctx.createGain(); livM.gain.value = unica.solo === 'effetti' ? 0 : 1;
    sottoE.connect(livE); livE.connect(dinG); volMusica.connect(livM); livM.connect(dinG);
    const livV = ctx.createGain(); livV.gain.value = unica.solo === 'musica' ? 0 : (unica.livello ?? 1) * QUOTA_EFFETTI;
    voci.connect(livV); livV.connect(dinG);
    const rifinitura = ctx.createGain(); rifinitura.gain.value = RIFINITURA;
    limita.connect(rifinitura); rifinitura.connect(effetti); effetti.connect(unica.nodo);
  } else {
    sottoE.connect(dinG); voci.connect(dinG); limita.connect(effetti); effetti.connect(uscitaEffetti);
    volMusica.connect(uscitaMusica);
  }
  // un arco [[T, guadagno]…] su un guadagno, sull'orologio dell'audio, dal punto del trailer dove il motore nasce
  function programma(g, curva) {
    const ora = ctx.currentTime, Tn = ora - t0;
    let v = curva[curva.length - 1][1];
    for (let i = 0; i < curva.length; i++) {
      if (Tn <= curva[i][0]) { v = i === 0 ? curva[0][1] : curva[i - 1][1] + (curva[i][1] - curva[i - 1][1]) * (Tn - curva[i - 1][0]) / (curva[i][0] - curva[i - 1][0]); break; }
    }
    g.gain.setValueAtTime(v, ora);
    for (const [T, x] of curva) if (T > Tn) g.gain.linearRampToValueAtTime(x, t0 + T);
  }
  if (dinamica && dinamica.length) programma(dinG, dinamica);
  // l'arco della musica sull'orologio dell'audio, dal punto del trailer dove il motore nasce (allo sblocco, anche a metà)
  if (arco && arco.length) programma(arcoG, arco);
  const vivi = new Set();
  const stereo = !!ctx.createStereoPanner;

  // una catena sorgente → filtro → volume → pan → (somma | musica)
  function catena(src, lp, verso) {
    const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = lp; f.Q.value = 0.5;
    const g = ctx.createGain(); g.gain.value = 0;
    src.connect(f); f.connect(g);
    let p = null;
    if (stereo) { p = ctx.createStereoPanner(); g.connect(p); p.connect(verso); } else g.connect(verso);
    return { f, g, p };
  }

  // gli anelli: partono tutti subito a volume zero e non si fermano più (costano pochissimo)
  const anelli = {};
  for (const nome of canali) {
    const c = CANALI[nome], b = buf[c.file], info = CAMPIONI[c.file];
    if (!b || !info || !info.ciclo) continue;
    const src = ctx.createBufferSource(); src.buffer = b; src.loop = true;
    src.loopStart = info.ciclo[0]; src.loopEnd = info.ciclo[1];
    src.playbackRate.value = c.tono || 1;
    const k = catena(src, 9000, somma);
    const durata = info.ciclo[1] - info.ciclo[0];
    src.start(ctx.currentTime, info.ciclo[0] + (c.fase % durata));
    vivi.add(src);
    anelli[nome] = { src, ...k, tono: c.tono || 1 };
  }

  // ordini: adesso = l'istante del contesto in cui l'ordine si esegue (dal vivo currentTime, fuori linea il suo T)
  function esegui(o, adesso) {
    switch (o.op) {
      case 'uno': {
        const b = o.nome === '@musica' ? musica : buf[o.nome]; if (!b) return;
        const rate = o.rate || 1;
        let quando = ct(o.T), da = o.da || 0, dur = o.durata ?? (b.duration - da);
        let entra = 0.004;
        if (quando < adesso) {
          const salta = (adesso - quando) * rate;
          if (salta >= dur - 0.02) return;
          da += salta; dur -= salta; quando = adesso; entra = 0.03;
        }
        const src = ctx.createBufferSource(); src.buffer = b; src.playbackRate.value = rate;
        const verso = o.nome === '@musica' ? abbassa : o.voce ? voci : somma;
        const k = catena(src, o.lp || 20000, verso);
        const fine = quando + dur / rate;
        k.g.gain.setValueAtTime(0, quando);
        k.g.gain.linearRampToValueAtTime(o.g, quando + entra);
        // sfumare alla fine del pezzo scelto (durata) o a un istante del trailer (fineT: lo stacco dell'inquadratura)
        let chiude = o.durata !== undefined ? fine : Infinity;
        if (o.fineT !== undefined) chiude = Math.min(chiude, Math.max(quando + entra, ct(o.fineT)));
        const sf = o.sfuma || 0.06;
        if (chiude < Infinity) {
          k.g.gain.setValueAtTime(o.g, Math.max(quando + entra, chiude - sf));
          k.g.gain.linearRampToValueAtTime(0, chiude);
        }
        if (k.p) {
          k.p.pan.setValueAtTime(lim(o.pan || 0, -1, 1), quando);
          if (o.panA) for (const [T, p] of o.panA) { const q = ct(T); if (q > quando) k.p.pan.linearRampToValueAtTime(lim(p, -1, 1), q); }
        }
        if (o.lpA) for (const [T, f] of o.lpA) { const q = ct(T); if (q > quando) k.f.frequency.linearRampToValueAtTime(f, q); }
        src.start(quando, da);
        src.stop(Math.min(fine, chiude) + 0.05);
        vivi.add(src);
        src.onended = () => { vivi.delete(src); try { k.p ? k.p.disconnect() : k.g.disconnect(); } catch { /* già staccato */ } };
        break;
      }
      case 'canale': {
        const a = anelli[o.nome]; if (!a) return;
        const tau = o.tau ?? 0.06;
        a.g.gain.setTargetAtTime(o.g, adesso, tau);
        if (o.rate) a.src.playbackRate.setTargetAtTime(a.tono * o.rate, adesso, tau * 1.5);
        if (o.lp) a.f.frequency.setTargetAtTime(o.lp, adesso, tau);
        if (a.p && o.pan !== undefined) a.p.pan.setTargetAtTime(lim(o.pan, -1, 1), adesso, tau);
        break;
      }
      case 'sottovoce': {
        // una voce radio parla da T per `durata` s: musica −7 dB, effetti −4 dB, poi tornano in un quarto di secondo
        if (ct(o.T) + o.durata < adesso) return;
        const q = Math.max(adesso, ct(o.T) - 0.06);
        sottoM.gain.setTargetAtTime(0.45, q, 0.04); sottoE.gain.setTargetAtTime(0.63, q, 0.04);
        sottoM.gain.setTargetAtTime(1, q + o.durata, 0.25); sottoE.gain.setTargetAtTime(1, q + o.durata, 0.25);
        break;
      }
      case 'abbassa': {
        const q = Math.max(adesso, ct(o.T));
        abbassa.gain.setTargetAtTime(o.quanto, q, 0.025);
        abbassa.gain.setTargetAtTime(1, q + o.durata, 0.4);
        break;
      }
      case 'sub': {
        // (giro 5) il colpo di sub sotto una bomba o il titolo: un seno che scende da 62 a 31 Hz in 0,7 s, attacco di
        // 8 ms e coda di un secondo. Dopo il compressore (non lo fa pompare), prima della dinamica e del limitatore
        // in ritardo di un fotogramma (le prove a 12 al secondo) parte adesso; oltre 0,3 s è passato, si salta
        if (adesso - ct(o.T) > 0.3) return;
        const q = Math.max(ct(o.T), adesso);
        const osc = ctx.createOscillator(); osc.type = 'sine';
        osc.frequency.setValueAtTime(62, q); osc.frequency.exponentialRampToValueAtTime(31, q + 0.7);
        const g = ctx.createGain(); g.gain.setValueAtTime(0, q);
        g.gain.linearRampToValueAtTime(o.g, q + 0.008); g.gain.setTargetAtTime(0, q + 0.06, (o.coda || 1) / 3.5);
        osc.connect(g); g.connect(recupero);
        osc.start(q); osc.stop(q + (o.coda || 1) * 1.6 + 0.1);
        vivi.add(osc);
        osc.onended = () => { vivi.delete(osc); try { g.disconnect(); } catch { /* già staccato */ } };
        break;
      }
      case 'volumeMusica': volMusica.gain.setTargetAtTime(o.g, adesso, 0.05); break;
      case 'ferma': {
        const s = Math.max(0.03, o.secondi);
        // verso lo zero da dove sono adesso (setTarget non ha bisogno del valore di partenza: vale anche fuori linea, dove
        // gli ordini si mettono tutti prima di suonare e .value non è ancora quello dell'istante giusto)
        for (const g of [effetti.gain, volMusica.gain]) g.setTargetAtTime(0, adesso, s / 4);
        for (const src of vivi) { try { src.stop(adesso + s + 0.05); } catch { /* già fermo */ } }
        break;
      }
      default: break;
    }
  }
  // staccare tutto (dopo ferma): i nodi tornano al garbage collector
  function stacca() {
    for (const src of vivi) { try { src.stop(); } catch { /* già fermo */ } }
    vivi.clear();
    try { effetti.disconnect(); volMusica.disconnect(); } catch { /* già staccati */ }
  }
  return { esegui, stacca, ctx, t0 };
}

// ------------------------------------------------------------------------------------------------ il davanti

// suoni: quello del gioco (prese, ora, avvia e il sintetizzatore di riserva) · prova: tiene il registro degli ordini
export function creaFonica({ suoni, prova = false, arco = null, dinamica = null }) {
  const buf = {};
  let musica = null, caricati = 0, finiti = false, promessa = null;
  let M = null;                       // il motore dal vivo (null finché l'audio non suona)
  let menuM = null;                   // il motore del menu dal vivo (solo motore lontano e vento)
  let Tora = 0;                       // l'istante del trailer adesso (l'ultimo ascolta)
  let attivo = false;                 // c'è un trailer in corso (ordini da dare)
  let volMus = 0.9;
  const registro = [];
  const ascolto = { pos: [0, 0, 0], R: [1, 0, 0], F: [0, 0, -1], cabina: false, vento: 0, vel: 0, primo: true };
  const ultimi = {};                  // l'ultimo istante di ogni famiglia di colpi (per non fare un muro)
  const canaliPrima = {};
  // i colpi e i passaggi già ordinati che possono ancora suonare: se l'audio si sblocca a trailer avviato (il primo tocco)
  // si rifanno sul motore nuovo, che li fa partire dal punto giusto (o li salta se sono finiti)
  const recenti = [];
  let aaE = 0, aaLiv = 0, giro = 0;

  // ---- il caricamento: tutti i file insieme, mentre si carica il gioco ----
  function carica() {
    if (promessa) return promessa;
    const nomi = Object.keys(CAMPIONI);
    const tutti = nomi.map(n => buf[n] ? Promise.resolve().finally(() => { caricati++; }) : decodifica(url(CAMPIONI[n].file), FREQ, 1)
      .then(b => { buf[n] = b; }, e => console.warn('suono del trailer non arrivato:', n, e))
      .finally(() => { caricati++; }));
    promessa = Promise.race([Promise.all(tutti), new Promise(r => setTimeout(r, ATTESA_MAX))]).then(() => { finiti = true; });
    return promessa;
  }
  const pronti = () => finiti;
  // a trailer finito la memoria dei suoni si rende (sono ~17 MB decodificati): restano solo quelli del menu dal vivo.
  // Un nuovo carica() (WATCH INTRO) li rifà, dalla cache del browser
  const DEL_MENU = ['merlin', 'vento', 'boato', 'flak1', 'flak2'];
  function libera() {
    if (attivo) return;
    for (const n of Object.keys(buf)) if (!DEL_MENU.includes(n)) delete buf[n];
    musica = null; registro.length = 0; recenti.length = 0;
    promessa = null; finiti = false; caricati = 0;
  }
  const avanzamento = () => caricati / Object.keys(CAMPIONI).length;

  // ---- dare un ordine: dal vivo al motore, nelle prove anche al registro ----
  function ordina(o) {
    o.Tf = Tora;
    if (prova && attivo) registro.push(o);
    if (M) M.esegui(o, M.ctx.currentTime);
    else if (o.op === 'uno' && o.nome !== '@musica') {
      recenti.push(o);
      // i più vecchi di 15 s sono finiti di sicuro (il passaggio più lungo dura 13 s)
      while (recenti.length && recenti[0].T < Tora - 15) recenti.shift();
    }
  }

  // ---- l'audio del trailer: inizia (al via del trailer, anche muto) e sblocca (quando l'audio suona davvero) ----
  // musicaBuf: la musica decodificata · vol: il suo volume (0..1) · T: l'istante del trailer adesso
  function inizia(musicaBuf, vol, T = 0) {
    ferma(0.05);
    musica = musicaBuf; volMus = vol; attivo = true; Tora = T;
    registro.length = 0;
    for (const k in ultimi) delete ultimi[k];
    for (const k in canaliPrima) delete canaliPrima[k];
    recenti.length = 0;
    aaE = 0; aaLiv = 0; ascolto.primo = true;
    if (musica) ordina({ op: 'uno', nome: '@musica', T: 0, g: vol, lp: 20000 });
    sblocca(T);
  }
  function sblocca(T) {
    if (!attivo || M) return !!M;
    const pr = suoni.prese && suoni.prese();
    if (!pr || pr.ctx.state !== 'running') return false;
    M = creaMotore(pr.ctx, pr.effetti, pr.musica, buf, musica, pr.ctx.currentTime - T, Object.keys(CANALI), arco,
      pr.generale ? { nodo: pr.generale, livello: pr.livelloEffetti ?? 1 } : null, dinamica);
    Tora = T;
    const ora = M.ctx.currentTime;
    // la musica dal punto dove siamo (il registro delle prove l'ha già dall'inizio)
    if (musica) M.esegui({ op: 'uno', nome: '@musica', T: 0, g: volMus, lp: 20000 }, ora);
    // i colpi e i passaggi già decisi che non sono ancora finiti; gli anelli ripartono al prossimo fotogramma
    for (const o of recenti) M.esegui(o, ora);
    recenti.length = 0;
    for (const k in canaliPrima) delete canaliPrima[k];
    return true;
  }
  // l'istante del contesto in cui il trailer era a 0 (apertura.js tiene le immagini su quest'orologio), o null
  const t0 = () => (M ? M.t0 : null);
  // saltare o finire: tutto sfuma in `secondi` e si ferma; il motore si stacca appena finita la sfumata
  function ferma(secondi = 0.4) {
    if (attivo && prova) registro.push({ op: 'ferma', secondi, Tf: Tora });
    attivo = false;
    if (!M) return;
    const m = M; M = null;
    m.esegui({ op: 'ferma', secondi }, m.ctx.currentTime);
    setTimeout(() => m.stacca(), (secondi + 0.3) * 1000);
  }
  function volumeMusica(v) { volMus = v; ordina({ op: 'volumeMusica', g: v }); }

  // ---- chi ascolta: la camera del trailer (o gli occhi del pilota nelle inquadrature dalla cabina) ----
  // c: { pos, mira, cabina, vento } · T: l'istante del trailer · dt: il fotogramma · stacco: la camera è saltata altrove
  function ascolta(T, dt, c, stacco) {
    Tora = T;
    const p = ascolto.pos, nuovo = c.pos;
    const v = !ascolto.primo && !stacco && dt > 0 ? Math.hypot(nuovo[0] - p[0], nuovo[1] - p[1], nuovo[2] - p[2]) / dt : ascolto.vel;
    ascolto.vel += (lim(v, 0, 400) - ascolto.vel) * Math.min(1, dt * 5 || 1);
    p[0] = nuovo[0]; p[1] = nuovo[1]; p[2] = nuovo[2];
    let fx = c.mira[0] - p[0], fy = c.mira[1] - p[1], fz = c.mira[2] - p[2];
    const l = Math.hypot(fx, fy, fz) || 1; fx /= l; fy /= l; fz /= l;
    ascolto.F[0] = fx; ascolto.F[1] = fy; ascolto.F[2] = fz;
    // destra = avanti × su (in pianta basta)
    const rl = Math.hypot(fz, fx) || 1; ascolto.R[0] = -fz / rl; ascolto.R[1] = 0; ascolto.R[2] = fx / rl;
    ascolto.cabina = !!c.cabina; ascolto.vento = c.vento || 0;
    ascolto.primo = false;
  }
  // distanza e posizione nello stereo di un punto, per chi ascolta adesso
  function dove(x, y, z) {
    const p = ascolto.pos, dx = x - p[0], dy = y - p[1], dz = z - p[2], d = Math.hypot(dx, dy, dz) || 0.001;
    const lato = (dx * ascolto.R[0] + dz * ascolto.R[2]) / d;
    return { d, pan: lim(lato * 1.1, -0.92, 0.92) };
  }

  // ---- i colpi: un file registrato che suona con il suo «colpo» all'istante T del trailer ----
  // nome: il file · o: { T, x, y, z (senza: al centro e vicino), forza, durata (s di file dopo il colpo), ref, rate, lp }
  function campione(nome, o, tipo = 'campione') {
    const c = CAMPIONI[nome], cfg = COLPI[tipo] || COLPI.campione;
    let d = 0, pan = 0;
    if (o.x !== undefined) ({ d, pan } = dove(o.x, o.y, o.z));
    else if (o.pan !== undefined) pan = lim(o.pan, -1, 1);     // un suono senza posto (la radio): il lato lo dice il copione
    const ref = o.ref ?? cfg.ref;
    const g = (o.forza ?? 1) * cfg.g * (o.x !== undefined ? ref / (ref + d) * 1.6 : 1);
    if (g < 0.004) return { d, pan };
    if (!c || !buf[nome]) { riserva(tipo, o, d, pan); return { d, pan }; }
    const colpo = o.colpo ?? (c.colpo || 0), rate = o.rate || 1;
    const da = Math.max(0, colpo - (o.prima ?? colpo));      // prima: quanti secondi di file prima del colpo (tutti)
    ordina({ op: 'uno', nome, T: o.T - (colpo - da) / rate, da, durata: o.durata !== undefined ? (colpo - da) + o.durata : undefined,
      g: lim(g, 0, 1.6), pan, lp: o.lp ?? filtroAria(d), rate, sfuma: o.sfuma ?? 0.12, fineT: o.fineT });
    return { d, pan };
  }
  // (giro 5) una voce radio (voci-dati.js): T è quando comincia a parlare (dopo il clic dello squelch), forza 0..1,6,
  // pan il lato in cuffia. Musica ed effetti si fanno da parte finché parla (op 'sottovoce')
  function voce(nome, o) {
    const c = VOCI[nome];
    if (!buf[nome]) return;
    const parla = c.durata - c.colpo;
    ordina({ op: 'sottovoce', T: o.T, durata: parla - 0.15 });
    ordina({ op: 'uno', nome, T: o.T - c.colpo, g: lim(o.forza ?? 1, 0, 1.6), pan: lim(o.pan ?? 0, -1, 1), lp: 20000, voce: true, sfuma: 0.04 });
  }
  // non più d'un colpo della stessa famiglia ogni `ms` (la contraerea spara 40 colpi al secondo: non 40 suoni)
  const raro = (chi, T, s) => { if (ultimi[chi] !== undefined && T - ultimi[chi] < s && T >= ultimi[chi]) return true; ultimi[chi] = T; return false; };
  const alterna = (...nomi) => nomi[(giro++) % nomi.length];

  // il sintetizzatore di riserva (suoni.js), solo dal vivo e solo se un file non è arrivato
  function riserva(tipo, o, d, pan) {
    if (!M || !suoni.boato) return;
    const dist = lim(d / 1500, 0, 0.95), f = o.forza ?? 1;
    if (tipo === 'esplodi' || tipo === 'bomba' || tipo === 'abbatti' || tipo === 'tuffo' || tipo === 'acqua') suoni.boato(f, dist, pan);
    else if (tipo === 'flak') suoni.scoppio(f, dist, pan);
    else if (tipo === 'spara') suoni.raffica(Math.round((o.durata || 0.8) / 0.068), 0.068, f, pan);
    else if (tipo === 'raffica' || tipo === 'crepitio') suoni.crepitio(Math.round((o.durata || 0.5) / 0.08), 0.08, Math.max(0.15, 1 - dist), pan);
    else if (tipo === 'colpito') suoni.metallo(Math.max(0.2, 1 - d / 400), pan);
  }

  // un evento del copione (regia.js lo chiama all'istante del suo t): tipo, o = { T, x, y, z, forza, durata, ruolo }
  function evento(tipo, o) {
    if (!attivo) return;
    const T = o.T ?? Tora;
    switch (tipo) {
      case 'spara': {
        // (17/12, Davide: «si deve sentire ta ta ta ta ta») le .50 del proprio aereo: un colpo secco per ogni lampo e ogni
        // traccia (stesso passo di regia.js, `ogni`), i singoli colpi veri tagliati al loro attacco, ogni secondo lo schiocco
        // acuto sopra e ogni quarto un colpo più pieno: la raffica si conta, non è più un ronzio unico. In cabina più forte
        const durata = o.durata || 0.8, passo = o.ogni || 0.07, n = Math.max(3, Math.round(durata / passo));
        const f = (o.forza ?? 1) * (ascolto.cabina ? 1.15 : 1);
        for (let k = 0; k < n; k++) {
          const t = T + k * passo + (Math.random() - 0.5) * 0.008;
          campione('raffica', { ...o, T: t, colpo: COLPI_50[(giro + k) % COLPI_50.length], prima: 0.004, durata: 0.11, sfuma: 0.05,
            rate: 0.94 + Math.random() * 0.14, forza: f * (k % 4 === 0 ? 1.25 : 1) * (0.88 + Math.random() * 0.24) * (k === n - 1 ? 0.85 : 1) }, 'spara');
          if (k % 2 === 1) campione('raffica3', { ...o, T: t, colpo: COLPI_CRACK[(k >> 1) % 2], prima: 0.004, durata: 0.07, sfuma: 0.04,
            rate: 0.95 + Math.random() * 0.1, forza: f * 0.55 }, 'spara');
        }
        giro++;
        break;
      }
      case 'raffica': {
        // un altro aereo spara: lo Zero col cannoncino da 20 mm, i gregari con le .50; lontano solo un crepitio chiaro
        const durata = o.durata || 0.6;
        if (o.ruolo === 'zero') {
          // (16/12) Davide: «fa le scorreggine». Il cannoncino registrato è 3 botti lunghi e cupi (39% dell'energia sotto 200 Hz)
          // per 9 lampi. Ora un colpo secco per ogni lampo: i singoli colpi delle .50 (colpi veri, ognuno tagliato al suo
          // attacco) a ~13 al secondo come i lampi, e ogni terzo il botto del cannoncino da 20 mm sotto, più corto. Il tono varia un po'
          const passo = 0.075, n = Math.max(2, Math.round(durata / passo)), lungo = Math.max(0, n - 1);
          for (let k = 0; k < n; k++) {
            const t = T + k * passo + (Math.random() - 0.5) * 0.012;
            campione('raffica', { ...o, T: t, colpo: COLPI_50[(giro + k) % COLPI_50.length], prima: 0.004, durata: 0.1, sfuma: 0.05,
              rate: 0.9 + Math.random() * 0.2, forza: 1.15 * (0.85 + Math.random() * 0.3) * (k === lungo ? 0.8 : 1) }, 'raffica');
            // lo schiocco: un colpo secco di mitragliatrice veloce (più acuto) sopra i botti, a ogni colpo dispari
            if (k % 2 === 1) campione('raffica3', { ...o, T: t, colpo: COLPI_CRACK[(k >> 1) % 2], prima: 0.004, durata: 0.07, sfuma: 0.04,
              rate: 0.92 + Math.random() * 0.1, forza: 0.6 }, 'raffica');
            if (k % 3 === 0) campione('cannoncino', { ...o, T: t, colpo: COLPI_20[(k / 3) % COLPI_20.length], prima: 0.004, durata: 0.16, sfuma: 0.08,
              rate: 1.05 + Math.random() * 0.1, forza: 0.7 }, 'raffica');
          }
          giro++;
        } else campione(alterna('raffica3', 'raffica2'), { ...o, T, durata: durata + 0.15, sfuma: 0.2, prima: 0.02, rate: 1.04 }, 'raffica');
        break;
      }
      case 'colpito':
        if (raro('colpito', T, 0.05)) break;
        // un pezzo corto dei colpi a segno registrati (sono una fila: ne parte uno a caso)
        campione('impatti', { ...o, T, colpo: 0.15 + Math.random() * 1.1, prima: 0.01, durata: 0.32, sfuma: 0.1 }, 'colpito');
        break;
      case 'abbatti':
        campione('esplosione1', { ...o, T, rate: 1.12, forza: (o.forza ?? 1) * 0.8 }, 'abbatti');
        break;
      case 'esplodi': {
        const r = campione(alterna('esplosione1', 'esplosione2'), { ...o, T }, 'esplodi');
        // le più forti si portano dietro il brontolio lungo; lontane quasi solo quello
        if ((o.forza ?? 1) >= 1.15 || r.d > 600) campione('boato', { ...o, T: T + 0.05, forza: (o.forza ?? 1) * (r.d > 600 ? 0.9 : 0.55) }, 'esplodi');
        if ((o.forza ?? 1) >= 1.2 && r.d < 1600) ordina({ op: 'abbassa', T, quanto: 0.6, durata: 0.45 });
        if ((o.forza ?? 1) >= 1.3 && r.d < 1200) ordina({ op: 'sub', T, g: lim(0.32 * (o.forza ?? 1) * 300 / (300 + r.d), 0, 0.5), coda: 0.9 });
        break;
      }
      case 'bomba': {
        // bomba sulla nave (o a terra): lo scoppio, il brontolio lungo, la musica che si abbassa un attimo
        const r = campione('esplosione2', { ...o, T, rate: 0.9 }, 'bomba');
        campione('boato', { ...o, T: T + 0.03 }, 'bomba');
        if (r.d < 2200) ordina({ op: 'abbassa', T, quanto: 0.5, durata: 0.6 });
        if (r.d < 2500) ordina({ op: 'sub', T, g: lim(0.42 * (o.forza ?? 1) * 500 / (500 + r.d), 0, 0.6), coda: 1.2 });
        break;
      }
      case 'acqua':
        // una bomba in mare: il tonfo sordo e la colonna d'acqua che ricade
        campione('tuffo', { ...o, T, rate: 0.82 }, 'acqua');
        campione('boato', { ...o, T, forza: (o.forza ?? 1) * 0.45, lp: 600 }, 'acqua');
        break;
      case 'tuffo':
        // un aereo che finisce in mare
        campione('tuffo', { ...o, T }, 'tuffo');
        campione('esplosione1', { ...o, T: T + 0.04, forza: 0.45, lp: 900 }, 'tuffo');
        break;
      case 'flak':
        // la contraerea pesante: solo lo scoppio (il fischio prima del colpo è di un proiettile che arriva, non di uno
        // che scoppia in cielo)
        if (raro('flak', T, 0.07)) break;
        campione(alterna('flak1', 'flak2'), { ...o, T, prima: 0.03, rate: 0.92 + Math.random() * 0.16 }, 'flak');
        break;
      case 'crepitio':
        // le mitragliere delle navi da lontano: il muro lo fa l'anello aa, qui solo qualche colpo che si stacca
        if (raro('crepitio', T, 0.16)) break;
        campione('raffica3', { ...o, T, prima: 0.01, durata: 0.25 + Math.random() * 0.25, rate: 1.25 + Math.random() * 0.25, sfuma: 0.1 }, 'crepitio');
        break;
      case 'campione':
        if (VOCI[o.nome]) voce(o.nome, { ...o, T });
        else campione(o.nome, { ...o, T }, 'campione');
        break;
      case 'sub':
        // un colpo di sub chiesto dal copione (il titolo): g 0..0,6
        ordina({ op: 'sub', T, g: lim(o.forza ?? 0.5, 0, 0.6), coda: o.coda || 1.4 });
        break;
      default: break;
    }
  }
  // un colpo di contraerea partito in (x, y, z): conta per il muro dell'anello aa
  function aa(x, y, z) {
    if (!attivo) return;
    const { d } = dove(x, y, z);
    aaE += 180 / (180 + d);
  }

  // ---- i passaggi vicini: la regia li trova provando l'inquadratura (vedi regia.js, prova) ----
  // lista: [{ T: istante del più vicino, d: la distanza minima, ruolo, panA: [[T, pan]…], fine: lo stacco }]
  function passaggi(lista) {
    if (!attivo) return;
    for (const p of lista) {
      const nome = p.ruolo === 'zero' ? 'passaggio3' : alterna('passaggio1', 'passaggio2');
      const c = CAMPIONI[nome];
      if (!c || !buf[nome]) { if (M && suoni.passaggio) suoni.passaggio(1.6, p.panA[0][1], p.panA[p.panA.length - 1][1], 1, Math.max(0, p.T - Tora - 0.7)); continue; }
      const g = lim(1.3 * 32 / (32 + p.d), 0.12, 1.1);
      const rate = p.ruolo === 'zero' ? 1.07 : 1;
      // il filtro: chiuso lontano, aperto al passaggio, di nuovo chiuso dopo
      const lpA = [[p.T - 1.2, 2200], [p.T - 0.1, 16000], [p.T + 0.6, 5000], [p.T + 2.2, 1600]];
      ordina({ op: 'uno', nome, T: p.T - c.colpo / rate, g, pan: p.panA[0][1], panA: p.panA, lp: 1400, lpA, rate, fineT: p.fine + 0.3, sfuma: 0.4 });
    }
  }

  // ---- gli anelli, a ogni fotogramma ----
  // attori: quelli della regia (pr, V, d.ruolo, ogg.vivo, presente, voli: [[T0, T1]…] dei passaggi registrati)
  // navi: le navi del set (danni, x, z) · dt: il fotogramma
  function fotogramma(T, dt, attori, navi) {
    if (!attivo) return;
    Tora = T;
    const gruppi = { motore: [0, 0, 0, 0, 1e9], stormo: [0, 0, 0, 0, 1e9], zeri: [0, 0, 0, 0, 1e9] };   // [Σg², Σg·rate, Σg·pan, Σg, dmin]
    let fuoco = 0, fuocoPan = 0;
    for (const at of attori) {
      if (!at.presente) { at._dP = undefined; continue; }
      const r = at.d.ruolo, gr = r === 'eroe' ? 'motore' : r === 'zero' ? 'zeri' : 'stormo';
      const { d, pan } = dove(at.pr[0], at.pr[1], at.pr[2]);
      // il Doppler: quanto in fretta cambia la distanza (liscio; a ogni stacco si riparte)
      if (at._dP !== undefined && dt > 0) at._vr = (at._vr || 0) + (lim((d - at._dP) / dt, -260, 260) - (at._vr || 0)) * Math.min(1, dt * 6);
      at._dP = d;
      const doppler = lim(SUONO / (SUONO + (at._vr || 0)), 0.72, 1.38);
      // i giri: la velocità vera (in picchiata il motore canta), lo Zero ferito tossisce e perde giri
      const vivo = at.ogg.vivo !== 0;
      const giri = lim(0.9 + 0.1 * at.V / 125, 0.88, 1.12) * (vivo ? (at.ogg.salute < 60 ? 0.93 : 1) : 0.8);
      let g = 30 / (30 + d) * (vivo ? 1 : 0.35);
      if (r === 'eroe' && ascolto.cabina) g = 0;           // dalla cabina il proprio motore è l'abitacolo
      else if (ascolto.cabina) g *= 0.55;                  // gli altri si sentono meno sotto il rumore della cabina
      // durante un passaggio registrato l'anello si fa da parte (il passaggio ha già il suo motore)
      if (at.voli) for (const [a, b] of at.voli) if (T > a && T < b) g *= 1 - Math.sin(Math.PI * (T - a) / (b - a)) ** 2 * 0.95;
      const G = gruppi[gr];
      G[0] += g * g; G[1] += g * doppler * giri; G[2] += g * pan; G[3] += g; G[4] = Math.min(G[4], d);
      if (!vivo) { const f = 40 / (40 + d); fuoco += f * f; fuocoPan += f * pan; }
    }
    for (const n of navi || []) {
      if (!(n.danni >= 55)) continue;
      const { d, pan } = dove(n.x, 10, n.z);
      const f = 90 / (90 + d) * n.danni / 100; fuoco += f * f; fuocoPan += f * pan;
    }
    for (const [nome, G] of Object.entries(gruppi)) {
      const g = Math.sqrt(G[0]), s = G[3] || 1;
      canale(nome, lim(g * LIVELLO[nome], 0, 1.2), G[3] ? G[1] / s : 1, G[3] ? filtroAria(G[4]) : 3000, G[3] ? G[2] / s : 0);
    }
    // la cabina: il motore da dentro, coi giri del proprio aereo
    const eroe = attori.find(a => a.d.ruolo === 'eroe' && a.presente);
    canale('abitacolo', ascolto.cabina ? LIVELLO.abitacolo : 0, eroe ? lim(0.92 + 0.08 * eroe.V / 125, 0.9, 1.15) : 1, 9000, 0);
    // il vento: quanto corre la camera (o quanto lo chiede il copione); in cabina il fruscio sul tettuccio
    const v = Math.max(lim((ascolto.vel - 20) / 200, 0, 1), ascolto.vento);
    canale('vento', LIVELLO.vento * (ascolto.cabina ? 0.55 : v), 0.85 + 0.3 * v, 1500 + 7000 * v, 0);
    // il mare: quanto è bassa la camera sull'acqua
    const h = ascolto.pos[1];
    canale('mare', LIVELLO.mare * lim(1 - (h - 2) / 40, 0, 1) ** 1.5, 1, 9000, 0);
    const fg = Math.sqrt(fuoco);
    canale('fuoco', LIVELLO.fuoco * lim(fg, 0, 1), 1, 7000, fg ? fuocoPan / (fg * fg) * fg : 0);
    // il muro della contraerea: i colpi partiti vicino nell'ultimo istante
    if (dt > 0) { aaLiv += (lim(aaE / dt / 25, 0, 1.3) - aaLiv) * Math.min(1, dt * 4); aaE = 0; }
    canale('aa', LIVELLO.aa * aaLiv, 1, 6000, 0);
  }
  // un anello cambia solo se cambia davvero (meno ordini, registro più corto)
  function canale(nome, g, rate, lp, pan) {
    const p = canaliPrima[nome];
    if (p && Math.abs(p[0] - g) < 0.006 && Math.abs(p[1] - rate) < 0.004 && Math.abs(p[2] - lp) < lp * 0.05 && Math.abs(p[3] - pan) < 0.03) return;
    canaliPrima[nome] = [g, rate, lp, pan];
    ordina({ op: 'canale', nome, g, rate, lp, pan });
  }

  // ---- il menu dal vivo: un motore lontano che gira, il vento, e ogni tanto un boato o la contraerea lontani ----
  function menu(si) {
    if (!si) {
      if (menuM) { const m = menuM; menuM = null; m.esegui({ op: 'ferma', secondi: 0.35 }, m.ctx.currentTime); setTimeout(() => m.stacca(), 700); }
      else if (suoni.ambiente) suoni.ambiente(0, 0, 0.3);
      return;
    }
    if (menuM) return;
    const pr = suoni.prese && suoni.prese();
    if (!pr || !buf.merlin || !buf.vento) { if (suoni.ambiente) suoni.ambiente(0.22, 0.35, 2.5, 0.96); return; }
    menuM = creaMotore(pr.ctx, pr.effetti, pr.musica, buf, null, pr.ctx.currentTime, ['stormo', 'vento']);
    const ora = pr.ctx.currentTime;
    menuM.esegui({ op: 'canale', nome: 'stormo', g: 0.16, rate: 0.97, lp: 900, pan: 0, tau: 0.8 }, ora);
    menuM.esegui({ op: 'canale', nome: 'vento', g: 0.1, rate: 0.9, lp: 2400, pan: 0, tau: 0.8 }, ora);
  }
  // un rumore lontano dietro il menu (regia.lontano): un brontolio o due o tre scoppi di contraerea, da una parte
  function lontano(pan) {
    if (!menuM) return false;
    const ora = menuM.ctx.currentTime, T = ora - menuM.t0;
    if (Math.random() < 0.55) menuM.esegui({ op: 'uno', nome: 'boato', T, g: 0.22, pan, lp: 700 }, ora);
    else for (let k = 0; k < 3; k++) menuM.esegui({ op: 'uno', nome: alterna('flak1', 'flak2'), T: T + k * 0.4 + Math.random() * 0.2 - 1.6, da: 1.6, g: 0.12, pan: pan + (Math.random() - 0.5) * 0.3, lp: 900 }, ora);
    return true;
  }

  // ---- le prove: il mix vero del trailer, rifatto fuori linea dal registro degli ordini ----
  // solo: 'musica' | 'effetti' per sentire una parte sola. Torna un AudioBuffer stereo
  async function renderizza(durata, solo = null, freq = 44100) {
    const OAC = window.OfflineAudioContext || window.webkitOfflineAudioContext;
    const c = new OAC(2, Math.ceil(durata * freq), freq);
    const m = creaMotore(c, null, null, buf, musica, 0, Object.keys(CANALI), arco, { nodo: c.destination, livello: 1, solo }, dinamica);
    for (const o of registro) m.esegui(o, Math.max(0, o.Tf));
    return c.startRendering();
  }

  return {
    carica, pronti, avanzamento, libera, inizia, sblocca, t0, ferma, volumeMusica, ascolta, dove, evento, aa, passaggi, fotogramma,
    menu, lontano, renderizza, attivo: () => attivo, suona: () => !!M, registro: () => registro,
  };
}

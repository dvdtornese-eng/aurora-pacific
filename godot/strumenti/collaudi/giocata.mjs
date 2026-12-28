#!/usr/bin/env node
// Il gioco si gioca bene? Una mano finta con due pollici fa le prime missioni, senza schermo e coi comandi della webapp, e le soglie dicono di no
// quando tornano i difetti che Davide ha trovato alla prima prova (22/12): colpi che non vanno a segno, nemico sorpassato subito, troppi pulsanti, voli a vuoto.
// Il 24/12 l'aiuto al tiro è stato tolto e poi rimesso minimo (12:52, dati/volo/tiro.json): `segno` è tornato, a 10 colpi su 100 (senza aiuto
// né margine la mano ne mette a segno da 1 a 5). Contro i caccia che scartano (op1-m1) `primo` e `sorpassi` non si pretendono: a 15 fps il
// primo abbattimento arriva fra mezzo minuto e due. Restano dove reggono (op1-m4); i numeri si stampano sempre.
// L'inseguimento ha la sua prova a parte (prove/nucleo/prova_a_dito.gd, `prova_si_insegue`).
// La partita è di prove/giocate (gioca.gd; che cosa misura: misure.gd). Qui si lanciano tutte insieme: mezzo minuto.
//   node godot/strumenti/collaudi/giocata.mjs [--progetto gioco] [--missioni op1-m1,op1-m4,atollo] [--fps 30,15] [--pretendi segno:20,…] [--fino 180]
// Esce con 0 se le soglie sono rispettate, 1 se una salta, 2 se non ha potuto giocare.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { godot, progetto, importa, inParallelo, lancia, errori } from './comune.mjs';

const op = { progetto: 'gioco', missioni: 'op1-m1,op1-m4,atollo', fps: '30,15', pretendi: 'segno:10,tasti:5,muto:45,vuoto:90', fino: '180' };
// tasti: cinque dal 24/12, quando Davide ha voluto il freno sul telefono
// soglie che valgono solo lì. atollo = Battaglia aperta di Midway: un caccia cade né con due o tre colpi né mai (Davide, 23/12; misurato 2,7 s il 25/12)
const IN_PIU = { 'op1-m4': 'primo:60,sorpassi:40', atollo: 'cade:1.2,dura:6' };
const COME = { atollo: ['--aereo=f4f', '--oggi=2026-12-10', '--salta'] };
for (let i = 2; i < process.argv.length; i += 2) op[process.argv[i].slice(2)] = process.argv[i + 1];

try {
  const g = godot(), { via } = progetto(op.progetto);
  if (!fs.existsSync(path.join(via, 'prove/giocate/misure.gd'))) throw new Error('questo progetto non ha le misure della partita (prove/giocate/misure.gd)');
  importa(g, via);
  const partite = op.missioni.split(',').flatMap((missione) => op.fps.split(',').map((fps) => ({ missione, fps })));
  const esiti = await inParallelo(partite, os.availableParallelism(), async ({ missione, fps }) => {
    const gioca = async (seme) => {
      const casa = fs.mkdtempSync(path.join(os.tmpdir(), 'giocata-'));   // salvataggi propri: le partite non si leggono la carriera a vicenda
      const r = await lancia([g, '--headless', '--path', via, '--rendering-method', 'gl_compatibility', '--audio-driver', 'Dummy', '--fixed-fps', fps,
        'res://prove/giocate/gioca.tscn', '--', '--profilo=web', `--missione=${missione}`, `--seme=${seme}`, ...(COME[missione] ?? []), '--bravura=0.5', '--tocco=1.5', `--fino=${op.fino}`, `--pretendi=${[op.pretendi, IN_PIU[missione]].filter(Boolean).join(',')}`],
      { env: { ...process.env, XDG_DATA_HOME: casa }, limite: 400000 });
      fs.rmSync(casa, { recursive: true, force: true });
      return r;
    };
    const partita = async (seme) => {
      let r = await gioca(seme);
      // Godot caduto da solo in un filo secondario (22/12, una volta su GitHub e mai in 116 partite qui): nel browser quei fili non ci sono.
      // Si rigioca una volta sola e si scrive dov'era; se cade di nuovo la partita resta non verificata, quindi rossa.
      const caduta = r.testo.search(/^=+\r?\n.*handle_crash|^.*Dumping the backtrace/m);
      if (caduta >= 0) {
        console.log(`CADUTO ${missione} a ${fps} fps (${r.segnale ?? r.stato}), la rigioco. Prima di cadere diceva:\n${r.testo.slice(0, caduta).trimEnd().split('\n').slice(-12).map((x) => `       ${x}`).join('\n')}`);
        r = await gioca(seme);
      }
      const righe = r.testo.split('\n'), dice = (che) => righe.filter((x) => new RegExp(`^\\s*[\\d.]+\\s+${che}\\s`).test(x)).map((x) => x.trim().replace(/^[\d.]+\s+/, ''));
      // senza schermo Godot usa un disegnatore finto, che si lamenta di materiali già tolti: con OpenGL vero la stessa missione non lo fa (22/12, op1-m4)
      const veri = r.testo.replace(/^ERROR: .*\r?\n\s+at: .*servers\/rendering\/dummy\/.*$/gm, '');
      const difetti = [...dice('SOGLIA'), ...errori(veri).filter((e) => !/still in use at exit/.test(e)).slice(0, 5)];   // chiudere a metà volo non è un difetto della partita
      // senza le misure alla fine la partita non è arrivata in fondo: uno zero così non vale
      const stato = !dice('TIRO').length ? 2 : r.stato !== 0 || difetti.length ? 1 : 0;
      console.log(`${['ok    ', 'ERRORE', 'NON VERIFICATO'][stato]} ${missione} a ${fps} fps, seme ${seme}`);
      for (const x of [...['FINE', 'TIRO', 'REGGONO', 'CODA', 'TASTI', 'VUOTI'].flatMap(dice), ...difetti, ...(stato === 2 ? righe.slice(-15) : [])]) console.log(`       ${x}`);
      return { stato, soglie: stato === 1 && dice('SOGLIA').length === difetti.length && difetti.length > 0 };
    };
    // Una partita sola è anche fortuna: il 22/12 col seme 1 op1-m1 a 15 fps metteva a segno 17 colpi su 100, con gli altri cinque semi da 29 a 40.
    // Se la prima manca solo una soglia se ne giocano altre due, con le stesse soglie, e devono andare bene tutte e due. Un errore del gioco resta rosso subito.
    const prima = await partita(1);
    if (!prima.soglie) return prima.stato;
    const altre = [(await partita(2)).stato, (await partita(3)).stato];
    if (altre.every((x) => x === 0)) console.log(`ok     ${missione} a ${fps} fps: solo la prima partita su tre era sotto soglia`);
    return altre.every((x) => x === 0) ? 0 : 1;
  });
  process.exitCode = esiti.includes(1) ? 1 : Math.max(...esiti);
} catch (e) {
  console.error(e.message);
  process.exitCode = 2;
}

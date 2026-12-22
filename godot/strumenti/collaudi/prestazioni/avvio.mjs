#!/usr/bin/env node
/**
 * Dove se ne va il tempo d'apertura? Apre il gioco due volte con una cartella dati nuova: la prima senza shader pronti, come chi lo ha
 * appena installato, la seconda con quelli della prima. Segna l'ora di ogni riga del diario dettagliato di Godot e mostra i vuoti più
 * lunghi: la riga dopo il vuoto dice chi stava lavorando.
 *   node avvio.mjs [--progetto gioco] [--fotogrammi 90] [--vuoto 80] [--finestra 1440x900] [-- argomenti per il gioco, es. --scena=volo]
 * Non giudica: il tetto dell'apertura lo guarda valuta.mjs. Uscite: 0 misurato, 2 non è partito.
 */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawn } from 'node:child_process';
import { godot, importa, prepara, progetto, schermo } from '../comune.mjs';

const argomenti = process.argv.slice(2), taglio = argomenti.indexOf('--');
const prima = taglio < 0 ? argomenti : argomenti.slice(0, taglio), delGioco = taglio < 0 ? [] : argomenti.slice(taglio + 1);
const op = (nome, base) => { const i = prima.indexOf(`--${nome}`); return i < 0 ? base : prima[i + 1]; };
const vuoto = Number(op('vuoto', 80)), fotogrammi = op('fotogrammi', '90');

function apri(comandi, env) {
  return new Promise((fatto) => {
    const t0 = performance.now(), righe = [];
    const p = spawn(comandi[0], comandi.slice(1), { env, stdio: ['ignore', 'pipe', 'pipe'] });
    for (const canale of [p.stdout, p.stderr]) {
      let resto = '';
      canale.setEncoding('utf8').on('data', (d) => {
        const t = performance.now() - t0, pezzi = (resto + d).split('\n');
        resto = pezzi.pop();
        for (const r of pezzi) if (r.trim()) righe.push([t, r.trim()]);
      });
    }
    const sveglia = setTimeout(() => p.kill('SIGKILL'), 300000);
    p.on('close', (stato) => { clearTimeout(sveglia); fatto({ stato, righe, tutto: performance.now() - t0 }); });
  });
}

const p = progetto(op('progetto', 'gioco')), g = godot(), dove = prepara(p);
importa(g, dove);
const casa = fs.mkdtempSync(path.join(os.tmpdir(), 'aurora-avvio-'));
const suono = process.platform === 'linux' || process.env.CI ? ['--audio-driver', 'Dummy'] : [];
const { comandi, env } = schermo([g, '--path', dove, '--verbose', '--benchmark', '--rendering-method', 'forward_plus', ...suono, '--windowed',
  '--resolution', op('finestra', '1440x900'), '--position', '0,0', '--quit-after', fotogrammi, '--', ...delGioco]);
// i nomi degli shader finiscono con cifre che non dicono niente
const breve = (r) => r.replace(/[0-9a-f]{32,}/g, '…').replace(/ remapped.*/, '').slice(0, 110);
let uscita = 0;
for (const giro of ['prima apertura, senza shader pronti', 'seconda apertura']) {
  const r = await apri(comandi, { ...env, HOME: casa, XDG_DATA_HOME: path.join(casa, 'dati'), XDG_CACHE_HOME: path.join(casa, 'cache'), XDG_CONFIG_HOME: path.join(casa, 'impostazioni') });
  console.log(`\nAPERTURA ${giro}: ${(r.tutto / 1000).toFixed(1)} s fino a ${fotogrammi} fotogrammi, uscita ${r.stato}`);
  if (r.stato !== 0) { uscita = 2; console.log(r.righe.slice(-12).map((x) => x[1]).join('\n')); continue; }
  const righe = r.righe.sort((a, b) => a[0] - b[0]);
  let prec = [0, 'inizio'];
  const vuoti = [];
  for (const x of righe) { if (x[0] - prec[0] >= vuoto) vuoti.push([x[0] - prec[0], x[0], prec[1], x[1]]); prec = x; }
  for (const [ms, t, da, a] of vuoti.sort((a, b) => b[0] - a[0]).slice(0, 15).sort((a, b) => a[1] - b[1])) console.log(`  a ${(t / 1000).toFixed(2)} s  ${ms.toFixed(0).padStart(5)} ms  dopo «${breve(da)}», prima di «${breve(a)}»`);
  const b = righe.findIndex((x) => x[1].startsWith('BENCHMARK'));
  if (b >= 0) console.log(righe.slice(b).map((x) => `  ${x[1]}`).filter((x) => /[\d.]+ (msec|ms)|\[|BENCH/.test(x)).slice(0, 40).join('\n'));
}
fs.rmSync(casa, { recursive: true, force: true });
process.exit(uscita);

// Prova del colpo delle mitragliatrici (6/12): una raffica di 12 colpi al secondo col colpo di prima (due soffi di rumore
// filtrato, rifatti qui con gli stessi filtri di Web Audio) e con quello di src/colpo-arma.js. Stampa picco, intensità,
// quanto cala il volume tra un colpo e l'altro e come si divide l'energia; scrive spari-prima.wav e spari-dopo.wav.
//   node strumenti/prova-colpo.mjs [forza]   (forza = FORZA_COLPO di src/suoni.js, di serie 0.23)
import { calcolaColpo } from '../src/colpo-arma.js';
import { writeFileSync } from 'fs';
import { tmpdir } from 'os';
import { join } from 'path';
const sr = 48000, durata = 1.6, cad = 12, N = Math.round(durata * sr);
function bp(fc, q) { const w = 2*Math.PI*fc/sr, al = Math.sin(w)/(2*q), a0 = 1+al;
  return { b0: al/a0, b2: -al/a0, a1: -2*Math.cos(w)/a0, a2: (1-al)/a0, x1:0,x2:0,y1:0,y2:0 }; }
const fl = (f,x) => { const y = f.b0*x + f.b2*f.x2 - f.a1*f.y1 - f.a2*f.y2; f.x2=f.x1; f.x1=x; f.y2=f.y1; f.y1=y; return y; };
// vecchio: colpo(0.07,2200,0.34) + colpo(0.09,420,0.3)
function vecchio(out, t0) {
  for (const [d, fc, fo] of [[0.07, 2200, 0.34], [0.09, 420, 0.3]]) {
    const f = bp(fc, 0.8), n = Math.round((d + 0.05) * sr), i0 = Math.round(t0 * sr);
    for (let i = 0; i < n && i0 + i < out.length; i++) {
      const t = i / sr, g = t < d ? fo * Math.pow(0.001 / fo, t / d) : 0.001;
      out[i0 + i] += fl(f, Math.random() * 2 - 1) * g;
    }
  }
}
const varianti = [0,1,2,3].map(() => calcolaColpo(sr));
function nuovo(out, t0, gain) {
  const v = varianti[Math.floor(Math.random() * 4)], rate = 0.94 + Math.random() * 0.12, i0 = Math.round(t0 * sr);
  for (let i = 0; i < out.length - i0; i++) { const p = i * rate; const k = Math.floor(p); if (k + 1 >= v.length) break;
    out[i0 + i] += (v[k] + (v[k+1]-v[k])*(p-k)) * gain; }
}
const A = new Float32Array(N), B = new Float32Array(N);
for (let t = 0.05; t < 1.2; t += 1 / cad) { vecchio(A, t); }
const G = Number(process.argv[2] || 0.23);
for (let t = 0.05; t < 1.2; t += 1 / cad) { nuovo(B, t, G); }
function stats(x, nome) {
  let pk = 0, s = 0; for (const v of x) { pk = Math.max(pk, Math.abs(v)); s += v*v; }
  const rms = Math.sqrt(s / Math.round(1.15*sr));
  // profondità dei buchi tra un colpo e l'altro: RMS in finestre di 5 ms, rapporto min/max nel periodo
  const w = Math.round(0.005*sr), env = []; for (let i = 0; i + w < 1.2*sr; i += w) { let q=0; for (let j=0;j<w;j++) q += x[i+j]**2; env.push(Math.sqrt(q/w)); }
  const per = Math.round(1/cad/0.005); let rap = [];
  for (let k = 20; k + per < env.length - 10; k += per) { const seg = env.slice(k, k+per); rap.push(Math.min(...seg)/Math.max(...seg)); }
  const buco = 20*Math.log10(rap.reduce((a,b)=>a+b,0)/rap.length);
  // energia per banda (FFT povera: filtri passa-banda)
  const bande = [[60,150],[150,300],[300,600],[600,1200],[1200,2500],[2500,6000]];
  const e = bande.map(([lo,hi]) => { const f = bp(Math.sqrt(lo*hi), Math.sqrt(lo*hi)/(hi-lo)); let q=0; for (const v of x) { const y = fl(f,v); q += y*y; } return q; });
  const tot = e.reduce((a,b)=>a+b,0);
  console.log(nome, 'picco', pk.toFixed(3), 'rms', (20*Math.log10(rms)).toFixed(1)+' dB', 'cresta', (20*Math.log10(pk/rms)).toFixed(1)+' dB', 'buco tra colpi', buco.toFixed(1)+' dB');
  const kw = (hpf, x) => { const w=2*Math.PI*hpf/sr, al=Math.sin(w)/(2*0.707), c=Math.cos(w), a0=1+al;
    const f={b0:(1+c)/2/a0,b1:-(1+c)/a0,b2:(1+c)/2/a0,a1:-2*c/a0,a2:(1-al)/a0}; let x1=0,x2=0,y1=0,y2=0,q=0;
    for (const v of x) { const y=f.b0*v+f.b1*x1+f.b2*x2-f.a1*y1-f.a2*y2; x2=x1;x1=v;y2=y1;y1=y; q+=y*y; } return 10*Math.log10(q/Math.round(1.15*sr)); };
  console.log('   intensità (passa-alto 100 Hz)', kw(100,x).toFixed(1), 'dB · dal telefono (passa-alto 400 Hz)', kw(400,x).toFixed(1), 'dB');
  console.log('   bande', bande.map((b,i)=>b.join('-')+':'+(100*e[i]/tot).toFixed(0)+'%').join(' '));
}
stats(A, 'prima'); stats(B, 'dopo ');
function wav(x, p) { const b = Buffer.alloc(44 + x.length*2); b.write('RIFF',0); b.writeUInt32LE(36+x.length*2,4); b.write('WAVEfmt ',8);
  b.writeUInt32LE(16,16); b.writeUInt16LE(1,20); b.writeUInt16LE(1,22); b.writeUInt32LE(sr,24); b.writeUInt32LE(sr*2,28); b.writeUInt16LE(2,32); b.writeUInt16LE(16,34);
  b.write('data',36); b.writeUInt32LE(x.length*2,40); for (let i=0;i<x.length;i++) b.writeInt16LE(Math.max(-32767,Math.min(32767,Math.round(x[i]*32767))),44+i*2); writeFileSync(p,b); }
const dove = process.env.USCITA || tmpdir();
wav(A, join(dove, 'spari-prima.wav')); wav(B, join(dove, 'spari-dopo.wav'));
console.log('scritti spari-prima.wav e spari-dopo.wav in', dove);

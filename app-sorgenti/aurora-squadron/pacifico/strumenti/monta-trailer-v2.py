#!/usr/bin/env python3
"""Trailer di gameplay v2 (16/12): tagli a tempo di musica (87 BPM) di voli di missione registrati dal pilota automatico.
Non fa parte del gioco. Passi:
  1. i voli:   node strumenti/registra-scene-trailer.mjs op7final bombe 1 9000 > /tmp/trailer2/carrier.json     (e gli altri, vedi SCENE)
               node strumenti/registra-appontaggio-trailer.mjs 2 12000 > /tmp/trailer2/landing.json
  2. piani:    python3 strumenti/monta-trailer-v2.py piani        → /tmp/trailer2/piano-<scena>.json
  3. ripresa:  python3 strumenti/monta-trailer-v2.py filma        (un filma-scena.mjs per scena, in /tmp/trailer2/riprese/<scena>/<id>/)
  4. sequenza: python3 strumenti/monta-trailer-v2.py monta        (fotogrammi esatti per ogni taglio in /tmp/trailer2/seq, poi ffmpeg: titoli e musica)
La musica (cyberwave-orchestra-combat-loop.mp3) ha 87,0 BPM: la battuta dura 0,6897 s = 16,55 fotogrammi a 24 fps; ogni taglio dura
un numero intero di battute e parte sul primo battito (la musica attacca a 0,68 s, dove cade il primo battito).
"""
import json, os, subprocess, sys, shutil, math
VERT = bool(os.environ.get('VERT'))   # VERT=1: la versione verticale 9:16 (720x1280), con i voli registrati sulla simulazione di allora
D = '/tmp/trailer2v' if VERT else '/tmp/trailer2'; FPS = 24; BEAT = 60 / 87.0; FB = BEAT * FPS
PAC = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
MUSICA = os.path.join(PAC, 'src/musica/cyberwave-orchestra-combat-loop.mp3'); OFFSET_MUSICA = 0.68
# (scena, passo d'inizio, battute, tipo del momento)
TAGLI = [
  ('storm', 3700, 6, 4), ('storm', 4560, 4, 4),
  ('bombers', 3300, 4, 1), ('bombers', 4050, 2, 1), ('bombers', 4230, 2, 1), ('bombers', 4400, 2, 1), ('bombers', 4700, 2, 1),
  ('sbarco', 3300, 4, 4), ('sbarco', 5300, 4, 1), ('sbarco', 6200, 2, 1),
  ('storm', 2700, 2, 4),
  ('carrier', 4950, 4, 3), ('carrier', 5160, 9, 3),
  ('landing', 7050, 7, 3), ('landing', 7700, 4, 3),
]
if VERT:
    TAGLI = [('storm', 4700, 6, 1), ('bombers', 5750, 4, 1), ('bombers', 6350, 4, 1), ('bombers', 6700, 2, 1),
             ('mezzi', 3300, 8, 4), ('mezzi', 3900, 4, 4), ('storm', 5760, 2, 1), ('landing', 7100, 6, 3)]
REGISTRI = {s: f'{D}/{s}.json' for s in ('storm', 'bombers', 'sbarco', 'carrier', 'landing')}
REGISTRI['mezzi'] = REGISTRI['sbarco']   # la stessa missione, ripresa con la camera dei mezzi da sbarco (MEZZI=1)

def frames_taglio():
    """per ogni taglio i fotogrammi esatti: la fine cade sul battito, arrotondata al fotogramma più vicino"""
    out = []; b = 0
    for (sc, da, nb, tipo) in TAGLI:
        n = round((b + nb) * FB) - round(b * FB); out.append(n); b += nb
    return out

def piani():
    nf = frames_taglio(); per = {}
    for i, (sc, da, nb, tipo) in enumerate(TAGLI):
        per.setdefault(sc, []).append({'id': f'c{i:02d}', 'da': da, 'a': da + math.ceil(nf[i] * 2.5) + 60, 'tipo': tipo, 'frames': nf[i]})
    for sc, p in per.items():
        p.sort(key=lambda c: c['da'])
        json.dump(p, open(f'{D}/piano-{sc}.json', 'w'))
    print({sc: len(p) for sc, p in per.items()}, 'fotogrammi', sum(nf), '=', round(sum(nf) / FPS, 2), 's,', sum(b for _, _, b, _ in TAGLI), 'battute')

def filma():
    scene = sorted({t[0] for t in TAGLI}) if len(sys.argv) < 3 else sys.argv[2:]
    for sc in scene:
        subprocess.run(['node', os.path.join(PAC, 'strumenti/filma-scena.mjs'), REGISTRI[sc], '0', f'{D}/piano-{sc}.json', f'{D}/riprese/{sc}'], check=True, env={**os.environ, **({'MEZZI': '1'} if sc == 'mezzi' else {}), 'W': '720' if VERT else '1280', 'H': '1280' if VERT else '720'})

def monta():
    nf = frames_taglio(); shutil.rmtree(f'{D}/seq', ignore_errors=True); os.makedirs(f'{D}/seq'); k = 0; mancano = []
    for i, (sc, da, nb, tipo) in enumerate(TAGLI):
        cart = f'{D}/riprese/{sc}/c{i:02d}'; ff = sorted(os.listdir(cart)) if os.path.isdir(cart) else []
        if len(ff) < nf[i]: mancano.append((i, sc, len(ff), nf[i]))
        for j in range(nf[i]):
            if not ff: raise SystemExit(f'taglio {i} ({sc}) senza fotogrammi')
            k += 1; os.symlink(f'{cart}/{ff[min(j, len(ff) - 1)]}', f'{D}/seq/f{k:05d}.jpg')   # se ne mancano, si ripete l'ultimo
    print('fotogrammi', k, 'durata', round(k / FPS, 2), 's; tagli corti:', mancano)
    T = k / FPS; fonte = '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
    def titolo(txt, x, y, t0, t1, size):
        return (f"drawtext=fontfile={fonte}:text='{txt}':fontcolor=white:fontsize={size}:x={x}:y={y}:borderw=2:bordercolor=black@0.7:"
                f"alpha='if(lt(t,{t0}),0,if(lt(t,{t0 + .5}),(t-{t0})/.5,if(lt(t,{t1 - .5}),1,if(lt(t,{t1}),({t1}-t)/.5,0))))'")
    g, s2, s3 = (40, 26, 34) if VERT else (64, 36, 48)
    vf = ','.join([titolo('AURORA SQUADRON', '(w-text_w)/2', 'h*0.30' if VERT else 'h*0.38', 0.3, 3.8, g), titolo('PACIFIC 1942', '(w-text_w)/2', ('h*0.30+60' if VERT else 'h*0.38+80'), 0.6, 3.8, s2),
                   titolo('PLAY IN YOUR BROWSER', '(w-text_w)/2', 'h*0.30' if VERT else 'h*0.44', T - 3.3, T - 0.2, s3), f'fade=t=in:st=0:d=0.4', f'fade=t=out:st={T - 0.5:.2f}:d=0.5'])
    af = f'afade=t=in:st=0:d=0.3,afade=t=out:st={T - 2:.2f}:d=2'
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-framerate', str(FPS), '-i', f'{D}/seq/f%05d.jpg', '-ss', str(OFFSET_MUSICA), '-i', MUSICA, '-t', f'{T:.3f}',
                    '-vf', vf, '-af', af, '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '22', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', f'{D}/trailer-v2.mp4'], check=True)
    print('→', f'{D}/trailer-v2.mp4')

{'piani': piani, 'filma': filma, 'monta': monta}[sys.argv[1]]()

#!/usr/bin/env python3
"""Mette nel formato dei fogli (vedi LEGGIMI.md) ciò che esce da `fluidi`.

  fluidi_fogli.py <cartella grezzi> <nome> <cartella uscita> [--veloce] [--perno x,y] [--raggio metri] [--calore gamma,forza,soglia]

Ritaglia tutti i fotogrammi con lo stesso quadrato (la sagoma al massimo riempie circa l'88% della cella), scrive
<nome>.webp (due strati affiancati), <nome>_moto.webp, <nome>.json e i due file .import per Godot.
"""
import json, os, sys
import numpy as np
from PIL import Image

LATO, CELLA, MCELLA, GIRI, BORDO, PIENO = 2048, 341, 85, 6, 12, 0.88


def opzione(nome, base):
    return sys.argv[sys.argv.index(nome) + 1] if nome in sys.argv else base


def ridimensiona(canale, riquadro, lato, filtro=Image.LANCZOS):
    return np.asarray(Image.fromarray(canale, 'F').resize((lato, lato), filtro, box=riquadro), dtype=np.float32)


def sfoca(a, r):
    """Media gaussiana semplice, separabile."""
    n = max(1, int(3 * r)); x = np.arange(-n, n + 1); k = np.exp(-0.5 * (x / r) ** 2); k /= k.sum()
    p = np.pad(a, ((n, n), (n, n)))
    p = np.apply_along_axis(lambda v: np.convolve(v, k, 'valid'), 0, p)
    return np.apply_along_axis(lambda v: np.convolve(v, k, 'valid'), 1, p)


def dilata(mx, my, w):
    """Porta il moto anche fuori dalla sagoma: medie pesate via via più larghe."""
    fx, fy, fatto = np.zeros_like(mx), np.zeros_like(my), np.zeros_like(w)
    for r in (0.8, 2.0, 4.0, 8.0, 16.0):
        g = sfoca(w, r); s = np.clip(g / 0.02, 0, 1) * (1 - fatto)
        fx += s * sfoca(mx, r) / np.maximum(g, 1e-6); fy += s * sfoca(my, r) / np.maximum(g, 1e-6); fatto += s
    return fx, fy


def importazione(cartella, nome, strati):
    """File .import: Godot completa da solo uid e percorsi alla prima importazione."""
    f = os.path.join(cartella, nome + '.import')
    comuni = ('compress/lossy_quality=0.7\ncompress/uastc_level=0\ncompress/rdo_quality_loss=0.0\ncompress/hdr_compression=1\n')
    if strati:
        testa, tipo = 'importer="2d_array_texture"', 'type="CompressedTexture2DArray"'
        par = ('compress/mode=2\ncompress/high_quality=true\n' + comuni + 'compress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\n'
               'slices/horizontal=2\nslices/vertical=1\n')
    else:
        testa, tipo = 'importer="texture"', 'type="CompressedTexture2D"'
        par = ('compress/mode=0\ncompress/high_quality=false\n' + comuni + 'compress/normal_map=0\ncompress/channel_pack=0\nmipmaps/generate=false\n'
               'mipmaps/limit=-1\nroughness/mode=0\nroughness/src_normal=""\nprocess/fix_alpha_border=false\nprocess/premult_alpha=false\n'
               'process/normal_map_invert_y=false\nprocess/hdr_as_srgb=false\nprocess/hdr_clamp_exposure=false\nprocess/size_limit=0\ndetect_3d/compress_to=0\n')
    if os.path.exists(f):  # già importato da Godot: si cambiano solo le opzioni, uid e percorsi restano
        vecchio = open(f).read()
        if testa in vecchio:
            open(f, 'w').write(vecchio.split('[params]')[0] + '[params]\n\n' + par); return
    open(f, 'w').write(f'[remap]\n\n{testa}\n{tipo}\n\n[deps]\n\nsource_file="res://effetti/fogli/{nome}"\n\n[params]\n\n{par}')


def main():
    grezzi, nome, uscita = sys.argv[1:4]; veloce = '--veloce' in sys.argv
    meta = json.load(open(f'{grezzi}/{nome}.meta')); n, L, M, coda = meta['fotogrammi'], meta['lato'], meta['moto_lato'], meta['coda']
    img = np.fromfile(f'{grezzi}/{nome}.img', dtype=np.float32).reshape(n, L, L, 8)[:, ::-1]      # y verso il basso
    mot = np.fromfile(f'{grezzi}/{nome}.moto', dtype=np.float32).reshape(n - 1, M, M, 3)[:, ::-1].copy(); mot[..., 1] *= -1
    mot = np.concatenate([mot, mot[-1:]])
    if coda:
        # ciclo: i fotogrammi in più, dopo l'ultimo, passano il testimone ai primi. Non tutti insieme (due fuochi in trasparenza si
        # vedrebbero doppi e rosati sul cielo) ma con un fronte ondulato che SALE dalla base alla velocità del fuoco: sotto c'è già
        # il giro nuovo, sopra finisce di salire quello vecchio
        img = img.copy(); base = float(opzione('--perno', '0.5,0.53').split(',')[1]); alto, morbido = 1.0, 0.16
        def fronte(i, N):
            r, c = np.mgrid[0:N, 0:N].astype(np.float32); h = base - (r + .5) / N + .035 * np.sin(c / N * 21 + i * .5) + .02 * np.sin(c / N * 47 - i * .8)
            k = np.clip((-.1 + (alto + .1 + morbido) * i / coda - h) / morbido, 0, 1); return (k * k * (3 - 2 * k))[..., None]
        for i in range(coda):
            k, q = fronte(i, L), fronte(i, M); img[i] = img[n - coda + i] * (1 - k) + img[i] * k; mot[i] = mot[n - coda + i] * (1 - q) + mot[i] * q
        img, mot = img[:n - coda], mot[:n - coda]
    n = len(img); assert n == GIRI * GIRI, 'servono 36 fotogrammi'
    img = np.maximum(img, 0)

    # --- ritaglio comune: il quadrato più piccolo che lascia la sagoma all'88% del lato
    vis = np.maximum(img[..., 3], img[..., 7]).max(0) > 0.02; ys, xs = np.where(vis.any(1))[0], np.where(vis.any(0))[0]
    x0, x1, y0, y1 = xs[0], xs[-1] + 1, ys[0], ys[-1] + 1; lato = max(x1 - x0, y1 - y0) / PIENO; cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    perno_sim = [float(v) for v in opzione('--perno', '0.5,0.53').split(',')]
    if '--perno-basso' in sys.argv:  # la fiamma: perno in basso al centro, sagoma centrata sul perno
        cx = perno_sim[0] * L; lato = max(lato, 2 * max(cx - x0, x1 - cx) / PIENO)
    print(f'  {nome}: sagoma x {x0}-{x1} y {y0}-{y1} su {L}; ritaglio di {lato:.0f} celle fini in {CELLA} px (ingrandimento {CELLA / lato:.2f})')
    if x0 < 3 or y0 < 3 or x1 > L - 3 or y1 > L - 3: print('  ATTENZIONE: la sagoma tocca il bordo della simulazione')
    m = 2 * int(np.ceil(max(0, lato / 2 - cx, lato / 2 - cy, cx + lato / 2 - L, cy + lato / 2 - L) / 2)) + 8; img = np.pad(img, ((0, 0), (m, m), (m, m), (0, 0))); box = (cx - lato / 2 + m, cy - lato / 2 + m, cx + lato / 2 + m, cy + lato / 2 + m)

    # --- calore: da luce del fuoco a temperatura apparente 0..1
    gam, forza, freddo = [float(v) for v in opzione('--calore', '0.5,0.5,0.14').split(',')]
    # maschera di sicurezza: 12 px di bordo vuoto in ogni cella
    d = np.minimum(np.arange(CELLA), np.arange(CELLA)[::-1]).astype(np.float32); d = np.minimum.outer(d, d); masc = np.clip((d - BORDO) / 6, 0, 1); masc = masc * masc * (3 - 2 * masc)
    A = np.zeros((LATO, LATO, 4), np.float32); B = np.zeros_like(A); amax = []
    for f in range(n):
        c = np.stack([ridimensiona(img[f, ..., k], box, CELLA) for k in range(8)], -1); c = np.maximum(c, 0) * masc[..., None]
        c[..., 3] = np.minimum(c[..., 3], 1); amax.append(float(c[..., 3].max()))
        luce = np.sqrt(np.clip(c[..., [0, 1, 2, 4, 5, 6]], 0, 1)); cal = np.clip(forza * c[..., 7], 0, None) ** gam; cal = np.clip((cal - freddo) / (1 - freddo), 0, 1)
        y, x = (f // GIRI) * CELLA, (f % GIRI) * CELLA
        A[y:y + CELLA, x:x + CELLA] = np.concatenate([luce[..., :3], c[..., 3:4]], -1); B[y:y + CELLA, x:x + CELLA] = np.concatenate([luce[..., 3:], cal[..., None]], -1)
    foglio = np.concatenate([A, B], 1)
    foglio8 = np.clip(np.round(foglio * 85) * 3, 0, 255).astype(np.uint8)  # passi di 3 su 255: non si vede (la luce è in radice) e pesa un terzo in meno

    # --- moto, in lati di cella
    mp = np.pad(mot, ((0, 0), (m // 2, m // 2), (m // 2, m // 2), (0, 0))); bm = tuple(b / 2 for b in box); sc = L / lato
    X = np.zeros((MCELLA * GIRI,) * 2, np.float32); Y = np.zeros_like(X)
    for f in range(n):
        mx, my, w = (ridimensiona(mp[f, ..., k], bm, MCELLA, Image.BOX) for k in range(3)); fx, fy = dilata(mx, my, w)
        y, x = (f // GIRI) * MCELLA, (f % GIRI) * MCELLA; X[y:y + MCELLA, x:x + MCELLA] = fx * sc; Y[y:y + MCELLA, x:x + MCELLA] = fy * sc
    mmax = float(np.percentile(np.hypot(X, Y), 99.95)); mmax = max(round(mmax, 4), 1e-3)
    moto8 = np.full((*X.shape, 3), 0, np.uint8); moto8[..., 0] = np.round(np.clip(0.5 + 0.5 * X / mmax, 0, 1) * 255); moto8[..., 1] = np.round(np.clip(0.5 + 0.5 * Y / mmax, 0, 1) * 255); moto8[..., 2] = 128

    os.makedirs(uscita, exist_ok=True)
    Image.fromarray(foglio8, 'RGBA').save(f'{uscita}/{nome}.webp', lossless=True, exact=True, quality=20 if veloce else 60, method=0 if veloce else 4)
    Image.fromarray(moto8, 'RGB').save(f'{uscita}/{nome}_moto.webp', lossless=True, exact=True, quality=100, method=6)
    px, py = perno_sim[0] * L + m, perno_sim[1] * L + m; perno = [round(float((px - box[0]) / lato), 4), round(float((py - box[1]) / lato), 4)]
    raggio = float(opzione('--raggio', '10')) * lato / L
    tempi = meta['tempi'][:n]
    j = {'colonne': GIRI, 'righe': GIRI, 'moto_max': mmax, 'durata': meta['durata'], 'raggio': round(raggio, 2), 'perno': perno, 'ciclo': bool(coda), 'tempi': [round(t, 4) for t in tempi]}
    open(f'{uscita}/{nome}.json', 'w').write(json.dumps(j) + '\n')
    importazione(uscita, f'{nome}.webp', True); importazione(uscita, f'{nome}_moto.webp', False)
    print(f'  {nome}: alfa massima {amax[0]:.2f} … {max(amax):.2f} … {amax[-1]:.2f}, moto_max {mmax}, perno {perno}, raggio {raggio:.1f} m, '
          f'{os.path.getsize(f"{uscita}/{nome}.webp") / 1e6:.2f} MB (simulazione {meta["secondi"]:.0f} s, {meta["passi"]} passi)')


main()

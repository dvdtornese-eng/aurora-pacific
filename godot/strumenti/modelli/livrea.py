"""Livrea nuova sull'originale: cambia la tinta, tiene il dettaglio.

  dipingi(materiale, dati, oggetto=None) → nodo «Livrea» (uscita 0 = colore)

Come lavora: cuoce posizione e normale dell'originale sulla SUA texture, divide i colori di Meshy in poche vernici («classi»),
toglie la tinta di ogni vernice e tiene soltanto quanto ogni punto è più chiaro o più scuro della sua vernice (pannelli, chiodi,
sporco, usura). Poi stende le tinte nuove a zone e sopra le insegne, misurate in metri. Il modello deve essere già raddrizzato, in
scala e con le stazioni applicate, prima dei tagli. Tutte le coordinate sono nel sistema del gioco (x destra, y alto, -z avanti).

dati (parte «livrea» della ricetta o file ricette/livree/<nome>.json):
  "classi":  {"verde": "#3f5e4c", "rosso": "#c8242b", …}   le vernici dell'originale (tinta media, sRGB)
  "tieni":   [{"classi": ["nero"], …dove}, …]               qui resta il colore di Meshy
  "zone":    [{"colore": "#A3A189", …dove}, …]              le tinte nuove, l'ultima vince
  "insegne": [{"forma": "hinomaru", "lato": "sopra", "centro": [x, z], "misura": 1.2}, …]
  "cancella": ["rosso", "bianco", "giallo"]                 insegne e scritte vecchie: via anche il loro rilievo e il loro alone
              oppure {"classi": […], "zone": [dove, …]}      solo in quei posti; con "piana" (0..1) in un dove si toglie lì il rilievo,
                                                             con "liscia" anche il disegno dei pannelli (poi si rifanno con «linee»);
                                                             "pari": 0..1 toglie le chiazze di tinta e lascia il rilievo
              "rilievo": true accanto a «classi»: i segni vecchi erano solo tinta, e sotto la lamiera ondulata resta ondulata
Senza «zone» restano le tinte dell'originale: si cancellano i segni vecchi (sotto si allarga la vernice attorno) e si stendono le insegne
nuove. Serve anche solo per i numeri: Meshy riflette spesso un fianco sull'altro e da una parte le scritte si leggono allo specchio. Un
«testo» con lato «fianchi» esce dritto su tutti e due.
  "vetri":   {"colore", "ruvido": 0.12, "poligoni": [{"lato": "dx|sx|sopra|sotto|davanti", "punti": [[z, y], …]}]}   vetri disegnati uno per uno
  "linee":   [{"asse": "x|y|z|corda", "linee": […], "dove"}, …]   giunti e chiodi nuovi, dove il rilievo dell'originale è stato tolto
             {"asse": "fori", "x": [a, b, passo], "corda": [da, a, file], "raggio": m, "dove"}   file di fori (freni in picchiata); anche "z"
  "corda":   {"x": […], "davanti": […], "dietro": […]}       bordi dell'ala, per le linee a parti di corda. Un elenco se servono anche i piani di coda
  "metallo": 0                                               quanto resta del metallo nudo dell'originale fuori dai posti di «tieni» (0 = tutto verniciato)
  "nudo":    {"metallo": .9, "ruvido": .36}                  aereo in metallo nudo: la prima zona è metallo dappertutto, il resto (zone, insegne) è vernice sopra.
                                                             Una zona con "metallo": 0..1 resta in parte metallo; «tieni» tiene anche il metallo dell'originale
  "lamiere": [{"z": […], "y": […], "quanto": 0.1, "dove"}, {"x": […], "corda": […], "quanto", "dove"}]   un tono per ogni casella fra le stazioni
  "portelli": [{"piano": "sopra|sotto|fianchi", "centro", "lati": [u, v] o "raggio", "solo": "dx|sx", "largo"}]   sportelli e tappi con le viti
  "spazzola": 0.06                                           rigatura fine lungo il volo
  "riflesso": 0.1                                            con «nudo»: chiaro in su, fascia scura all'orizzonte, cotti nel colore
  "forza":   0.8                                             quanto dettaglio dell'originale tenere (0..1.5)
dove = {"x": [a, b], "y": [a, b], "z": [a, b], "su": [a, b], "sfuma": m, "onda": m}   su = componente verticale della normale; "dentro": true = solo ciò che guarda la mezzeria; "dentro": 1.1 = solo ciò che guarda l'asse a quella quota (il telaio di un tettuccio visto dal pilota); "pianta": [[|x|, z], …] = dentro questo contorno visto dall'alto; "fianco": [[y, z], …] = visto di lato (il bordo dell'antiriflesso)
forma = hinomaru | stella | stella_barre | testo | fascia | poligono (vani dipinti: «punti» in metri attorno al centro)
lato = sopra | sotto | sx | dx | fianchi (tutti e due); una «fascia» usa x, y, z come le zone. centro = [x, z] per sopra e sotto, [z, y] per i fianchi. «immagine»: PNG con trasparenza.
"""
import hashlib
import os

import bpy
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

import base as B

QUI = os.path.dirname(os.path.abspath(__file__))


def _oggetto_di(materiale):
    for o in bpy.context.scene.objects:
        if o.type == 'MESH' and any(s.material == materiale for s in o.material_slots):
            return o
    raise ValueError(f'nessuna maglia usa il materiale {materiale.name}')


def _texture_colore(materiale):
    nt = materiale.node_tree
    for n in nt.nodes:
        if n.type == 'BSDF_PRINCIPLED':
            for l in n.inputs['Base Color'].links:
                if l.from_node.type == 'TEX_IMAGE':
                    return l.from_node.image
    for n in nt.nodes:
        if n.type == 'TEX_IMAGE' and n.image and n.image.colorspace_settings.name == 'sRGB':
            return n.image
    return None


def _leggi_immagine(img, lato):
    """immagine sRGB di Blender → matrice lineare (lato, lato, 3), riga 0 in alto"""
    w, h = img.size
    p = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(p)
    p = p.reshape(h, w, 4)[::-1, :, :3]
    if img.is_float or img.colorspace_settings.name != 'sRGB':
        s = p
    else:
        s = p                                                    # i pixel di Blender sono i valori del file: sRGB 0..1
        s = np.where(s <= .04045, s / 12.92, ((s + .055) / 1.055) ** 2.4)
    if (h, w) != (lato, lato):
        s = np.stack([ndimage.zoom(s[..., k], (lato / h, lato / w), order=1) for k in range(3)], -1)
    return s.astype(np.float32)


def _dove(d, p, n):
    """peso 0..1 di una zona; p = posizioni nel sistema del gioco, n = normali nel sistema del gioco"""
    w = np.ones(p.shape[:2], np.float32)
    s = max(d.get('sfuma', .01), 1e-3)
    onda = d.get('onda', 0)
    for i, k in enumerate('xyz'):
        if k in d:
            a = np.abs(p[..., 0]) if k == 'x' and d.get('specchio', True) else p[..., i]
            if onda:
                a = a + (B.rumore(p, [.55, .55, .55], 40 + i) - .5) * 2 * onda
            basso = np.clip((a - d[k][0]) / s + .5, 0, 1)
            if k == 'x' and d.get('specchio', True) and d[k][0] <= 0:      # da zero vuol dire «compresa la mezzeria»: niente striscia sfumata sotto la pancia
                basso = 1
            w *= basso * np.clip((d[k][1] - a) / s + .5, 0, 1)
    if 'su' in d:
        sn = max(d.get('sfuma_su', .15), 1e-3)
        a = n[..., 1] + ((B.rumore(p, [.55, .55, .55], 47) - .5) * onda * 4 if onda else 0)
        w *= np.clip((a - d['su'][0]) / sn + .5, 0, 1) * np.clip((d['su'][1] - a) / sn + .5, 0, 1)
    if d.get('dentro') and d['dentro'] is not True:
        verso = np.stack([-p[..., 0], d['dentro'] - p[..., 1]], -1)
        w *= np.clip(((n[..., :2] * verso).sum(-1) / np.maximum(np.hypot(verso[..., 0], verso[..., 1]), 1e-4) - .25) / .2 + .5, 0, 1)
    elif d.get('dentro'):                                           # solo ciò che guarda la mezzeria: la fodera di una cabina, non la pelle di fuori lì accanto
        w *= np.clip((.3 - n[..., 0] * np.sign(p[..., 0])) / .1 + .5, 0, 1)
    for k, u in (('pianta', np.abs(p[..., 0])), ('fianco', p[..., 1])):   # contorno visto dall'alto, [|x|, z] (il ripiano sopra il cruscotto), o di lato, [y, z]
        if k not in d:
            continue
        q = np.array(d[k], float); a = q.min(0) - .03; fitto = 500; lx, lz = np.ceil((q.max(0) + .03 - a) * fitto).astype(int)
        im = Image.new('L', (int(lx), int(lz))); ImageDraw.Draw(im).polygon([tuple(k) for k in (q - a) * fitto], fill=255)
        m = ndimage.gaussian_filter(np.asarray(im, np.float32) / 255, max(s * fitto / 3, .5))
        w *= ndimage.map_coordinates(m, [(p[..., 2] - a[1]) * fitto, (u - a[0]) * fitto], order=1)
    if 'raggio' in d:                                             # [y dell'asse, raggio] o [y, raggio, x] nei bimotori: dentro il cofano, non il suo labbro
        lato = np.abs(p[..., 0]) - (d['raggio'][2] if len(d['raggio']) > 2 else 0)
        r = np.hypot(lato, p[..., 1] - d['raggio'][0])
        w *= np.clip((d['raggio'][1] - r) / s + .5, 0, 1)
        if len(d['raggio']) > 3:                                  # quarto numero: da dove comincia (le punte gialle delle pale)
            w *= np.clip((r - d['raggio'][3]) / s + .5, 0, 1)
    return w


# ------------------------------------------------------------------ insegne (disegnate qui, quindi nostre)

BLU_USA, ROSSO_GIAP, BIANCO = '#23314A', '#A8231F', '#D9D8D0'


def _stella(d, c, r, colore, y=None):
    q = []
    for i in range(10):
        a = np.pi / 2 + i * np.pi / 5
        k = r if i % 2 == 0 else r * .381966
        q.append((c + k * np.cos(a), (c if y is None else y) - k * np.sin(a)))
    d.polygon(q, fill=colore)


def disegna(e, px=1024):
    """un'insegna come immagine RGBA quadrata (o larga, per il testo); «misura» in metri è il suo lato più lungo"""
    if 'immagine' in e:
        return Image.open(os.path.join(QUI, 'ricette', e['immagine'])).convert('RGBA')
    f = e['forma']
    if f == 'testo':
        if any(ord(k) > 0x2E80 for k in e['testo']):             # lettere giapponesi: Noto Sans CJK (OFL), viaggia dentro Blender
            car = ImageFont.truetype(os.path.join(bpy.utils.system_resource('DATAFILES', path='fonts'), 'Noto Sans CJK Regular.woff2'), px // 2)
        else:
            car = ImageFont.load_default(px // 2)                # Aileron, CC0: viaggia dentro Pillow
        g = int(e.get('grassetto', 0) * px / 2)                  # spessore in più, in parti dell'altezza delle lettere
        x0, y0, x1, y1 = car.getbbox(e['testo'], stroke_width=g)
        im = Image.new('RGBA', (int(x1 - x0) + 8, int(y1 - y0) + 8))
        ImageDraw.Draw(im).text((4 - x0, 4 - y0), e['testo'], font=car, fill=e['colore'], stroke_width=g, stroke_fill=e['colore'])
        return im
    im = Image.new('RGBA', (px, px))
    d = ImageDraw.Draw(im)
    c = px / 2
    if f == 'hinomaru':
        b = e.get('bordo', 0) / e['misura'] * px                 # bordo bianco in metri, dentro la misura
        if b:
            d.ellipse([1, 1, px - 1, px - 1], fill=e.get('colore_bordo', BIANCO))
        d.ellipse([1 + b, 1 + b, px - 1 - b, px - 1 - b], fill=e.get('colore', ROSSO_GIAP))
    elif f == 'stella':                                          # USA, dal maggio 1942: niente disco rosso, niente barre
        d.ellipse([1, 1, px - 1, px - 1], fill=e.get('colore', BLU_USA))
        _stella(d, c, c - 2, e.get('colore_stella', BIANCO))
        if 'centro_rosso' in e:                                  # fino al maggio 1942 (raid di Doolittle): in parti del raggio
            k = (c - 2) * e['centro_rosso']
            d.ellipse([c - k, c - k, c + k, c + k], fill=ROSSO_GIAP)
    elif f == 'stella_barre':                                    # USA, da settembre 1943: disco e barre con il bordo blu
        r = px / 4.25                                            # la misura è la larghezza intera, bordi compresi
        im = im.crop((0, 0, px, int(r * 2.25) + 1))
        d = ImageDraw.Draw(im)
        y, b, blu, bianco = r * 1.125, r / 8, e.get('colore', BLU_USA), e.get('colore_stella', BIANCO)
        alto = y - r * .309
        d.rectangle([0, alto - b, px - 1, alto + r / 2 + b], fill=blu)
        d.ellipse([c - r - b, y - r - b, c + r + b, y + r + b], fill=blu)
        d.rectangle([b, alto, px - 1 - b, alto + r / 2], fill=bianco)
        d.ellipse([c - r, y - r, c + r, y + r], fill=blu)
        _stella(d, c, r, bianco, y)
    elif f == 'poligono':                                        # «punti» in metri attorno al centro, [verso la punta dell'ala, verso la coda]: vani dipinti
        s = (1 if e['lato'] == 'sopra' else -1) * (-1 if e['centro'][0] < 0 else 1) * px / e['misura']
        d.polygon([(c + s * x, c + abs(s) * z) for x, z in e['punti']], fill=e['colore'])
    else:
        raise ValueError(f'insegna sconosciuta: {f}')
    return im


def _stendi(col, usura, p, n, e, scoperto=None):
    """scoperto = quanto metallo nudo si vede ancora in ogni punto: l'insegna lo copre"""
    if e['forma'] == 'fascia':                                   # una fascia tutto attorno (alla fusoliera, alla deriva…)
        k = (_dove({'sfuma': .004, **e}, p, n) * e.get('forza', .96) * (1 - .5 * usura))[..., None]
        if scoperto is not None:
            scoperto *= 1 - k[..., 0]
        return col * (1 - k) + B.srgb(e['colore']) * k
    im = disegna(e)
    a = np.asarray(im, np.float32) / 255
    rgb = np.where(a[..., :3] <= .04045, a[..., :3] / 12.92, ((a[..., :3] + .055) / 1.055) ** 2.4)
    h, w = a.shape[:2]
    m = e['misura'] / max(h, w)                                  # metri per pixel
    lato = e['lato']
    if lato in ('sopra', 'sotto'):
        # vista da sopra con il muso in alto; da sotto si specchia, così la stella resta dritta per chi guarda
        u = (p[..., 0] - e['centro'][0]) * (1 if lato == 'sopra' else -1)
        v = p[..., 2] - e['centro'][1]
        faccia = n[..., 1] * (1 if lato == 'sopra' else -1)
    else:
        s = 1 if lato == 'dx' else -1
        u = -(p[..., 2] - e['centro'][0]) * s                    # a destra il muso è a destra di chi guarda
        v = -(p[..., 1] - e['centro'][1])
        faccia = n[..., 0] * s
        faccia = np.where(p[..., 0] * s > -.02, faccia, -1)
    if 'gira' in e:
        g = np.radians(e['gira'])
        u, v = u * np.cos(g) - v * np.sin(g), u * np.sin(g) + v * np.cos(g)
    x, y = u / m + w / 2, v / m + h / 2
    q = (x > 1) & (x < w - 2) & (y > 1) & (y < h - 2) & (faccia > e.get('faccia', .25))
    if 'solo' in e:
        q &= _dove(e['solo'], p, n) > .5
    if not q.any():
        B.di('ATTENZIONE: insegna fuori dal modello', e)
        return col
    xi, yi = x[q], y[q]
    x0, y0 = xi.astype(int), yi.astype(int)
    fx, fy = (xi - x0)[:, None], (yi - y0)[:, None]
    A = np.concatenate([rgb * a[..., 3:], a[..., 3:]], -1)       # colore già moltiplicato per la trasparenza
    c = (A[y0, x0] * (1 - fx) + A[y0, x0 + 1] * fx) * (1 - fy) + (A[y0 + 1, x0] * (1 - fx) + A[y0 + 1, x0 + 1] * fx) * fy
    k = e.get('forza', .96) * (1 - .5 * usura[q])[:, None]       # la vernice delle insegne si consuma insieme al resto
    col[q] = col[q] * (1 - c[:, 3:] * k) + c[:, :3] * k
    if scoperto is not None:
        scoperto[q] *= 1 - c[:, 3] * k[:, 0]
    return col


# ------------------------------------------------------------------ giunti fra le lamiere, chiodi, fori

def linea(d, mezza, px):
    """copertura 0..1 di una riga larga 2·mezza alla distanza d, anche se è più sottile di un punto"""
    return np.clip((mezza - np.abs(d)) / px + .5, 0, 1) * min(1, 2 * mezza / px + .35)


def giunti(p, n, px, elenco, bordi=None, quale=None, nomi=()):
    """riga (0..1), chiodi (0..1), fori (0..1) e tono (attorno a 1) di ogni pannello"""
    forma = p.shape[:2]
    riga, chiodi, fori = (np.zeros(forma, np.float32) for _ in range(3))
    tono = np.ones(forma, np.float32)
    for i, g in enumerate(elenco):
        w = _dove({**g.get('dove', {}), 'sfuma': .004}, p, n)
        if 'pezzo' in g:
            w = w * np.isin(quale, [nomi.index(x) for x in g['pezzo']])
        qui = np.nonzero(w > 0)                                   # si lavora solo sui punti della zona
        w, q = w[qui] * g.get('forza', 1.0), p[qui]               # «forza»: giunti più tenui, o la pelle pare carta a quadretti
        ax, asse = np.abs(q[:, 0]), g['asse']
        if asse in ('corda', 'fori'):
            da, a = np.interp(ax, bordi['x'], bordi['davanti']), np.interp(ax, bordi['x'], bordi['dietro'])
            corda = (q[:, 2] - da) / (a - da)
        if asse == 'fori':                                        # righe dritte fra le due corde, buchi a passo fisso
            x0, x1, passo = g['x']
            c0, c1, file = g['corda']
            u = np.clip(np.round((ax - x0) / passo), 0, round((x1 - x0) / passo)) * passo + x0
            k = np.clip(np.round((corda - c0) / (c1 - c0) * (file - 1)), 0, file - 1)
            z = (c0 + k / (file - 1) * (c1 - c0)) * (a - da) + da
            d = np.hypot(ax - u, q[:, 2] - z)
            fori[qui] = np.maximum(fori[qui], np.clip((g['raggio'] - d) / px + .5, 0, 1) * w)
            continue
        v = corda * (a - da) if asse == 'corda' else ax if asse == 'x' else q[:, 'xyz'.index(asse)]
        lungo = q[:, 2] if asse == 'x' else ax if asse == 'corda' else (q[:, 1] + ax if asse == 'z' else q[:, 2])
        a_passo = np.abs((lungo / .04) % 1 - .5) < .22
        cella, r, c = (np.zeros(len(w), np.float32) for _ in range(3))
        for u in g['linee']:
            d = v - (u * (a - da) if asse == 'corda' else u)
            cella += d > 0
            r = np.maximum(r, linea(d, g.get('largo', .0025), px) * w)
            for s in (-.016, .016):                               # chiodi ai due lati del giunto, uno ogni 4 centimetri
                c = np.maximum(c, linea(d - s, .003, px) * a_passo * w)
        riga[qui], chiodi[qui] = np.maximum(riga[qui], r), np.maximum(chiodi[qui], c)
        tono[qui] *= 1 + (((np.sin(cella * 12.9898 + i * 78.233) * 43758.5453) % 1) - .5) * g.get('toni', .07) * w
    return riga, chiodi, fori, tono


def lamiere(p, n, elenco):
    """tono di ogni lamiera di un aereo in metallo: le stazioni (z e y, oppure x e parti di corda) fanno le caselle, ognuna un po'
    più chiara o più scura delle vicine. Destra e sinistra, sopra e sotto hanno ognuna le sue"""
    tono = np.ones(p.shape[:2], np.float32)
    for i, g in enumerate(elenco):
        w = _dove({**g.get('dove', {}), 'sfuma': .003}, p, n)
        qui = np.nonzero(w > 0)
        q = p[qui]
        ax = np.abs(q[:, 0])
        cella = (q[:, 0] > 0) * 1000.0
        if 'corda' in g:
            b = g['bordi_ala']
            da, a = np.interp(ax, b['x'], b['davanti']), np.interp(ax, b['x'], b['dietro'])
            cella += np.searchsorted(g['corda'], (q[:, 2] - da) / (a - da)) * 31.0 + (n[qui][:, 1] > 0) * 500.0
        for k, asse in enumerate('xyz'):
            if asse in g:
                cella += np.searchsorted(g[asse], ax if asse == 'x' else q[:, k]) * (1.0, 53.0, 7.0)[k]
        caso = (np.sin(cella * 12.9898 + i * 78.233) * 43758.5453) % 1
        tono[qui] *= (1 + (caso - .5) * 2 * g['quanto'] * w[qui]).astype(np.float32)
    return tono


def portelli(p, n, px, elenco):
    """sportelli e tappi: il filo scuro tutto attorno e una fila di viti appena dentro. «piano»: sopra o sotto (centro [x, z]),
    fianchi (centro [z, y]); il lato destro è quello con x positiva, «solo» tiene un lato soltanto"""
    riga, viti = np.zeros(p.shape[:2], np.float32), np.zeros(p.shape[:2], np.float32)
    for e in elenco:
        if e['piano'] == 'fianchi':
            u, v, guarda = p[..., 2], p[..., 1], np.abs(n[..., 0]) > .3
            lato = p[..., 0]
        else:
            u, v, guarda = np.abs(p[..., 0]), p[..., 2], n[..., 1] * (1 if e['piano'] == 'sopra' else -1) > .3
            lato = p[..., 0]
        if 'solo' in e:
            guarda &= lato * (1 if e['solo'] == 'dx' else -1) > 0
        du, dv = u - e['centro'][0], v - e['centro'][1]
        mu, mv = (e['raggio'], e['raggio']) if 'raggio' in e else (e['lati'][0] / 2, e['lati'][1] / 2)
        qui = np.nonzero(guarda & (np.abs(du) < mu + .06) & (np.abs(dv) < mv + .06))       # solo i punti lì attorno
        du, dv = du[qui], dv[qui]
        if 'raggio' in e:
            d = np.hypot(du, dv) - e['raggio']
            lungo = np.arctan2(dv, du) * e['raggio']
        else:
            qu, qv = np.abs(du) - mu, np.abs(dv) - mv
            d = np.hypot(np.maximum(qu, 0), np.maximum(qv, 0)) + np.minimum(np.maximum(qu, qv), 0)
            lungo = np.where(qu > qv, dv, du)
        riga[qui] = np.maximum(riga[qui], linea(d, e.get('largo', .004), px))
        viti[qui] = np.maximum(viti[qui], linea(d + .022, .006, px) * (np.abs((lungo / e.get('passo', .075)) % 1 - .5) < .09))
    return riga, viti


def _incidi(materiale, alto, px, w):
    """aggiunge alla mappa delle normali dell'originale un rilievo in metri, dove w > 0"""
    gy, gx = np.gradient(ndimage.gaussian_filter(alto, .5), px)
    for n in materiale.node_tree.nodes:
        if n.type == 'NORMAL_MAP' and n.inputs['Color'].links:
            nodo = n.inputs['Color'].links[0].from_node
            lx, ly = nodo.image.size
            k = np.empty(lx * ly * 4, np.float32)
            nodo.image.pixels.foreach_get(k)
            k = k.reshape(ly, lx, 4)
            z = lambda q: ndimage.zoom(q, (ly / q.shape[0], lx / q.shape[1]), order=1)[::-1] if q.shape != (ly, lx) else q[::-1]
            v = k[..., :3] * 2 - 1
            v[..., 0] -= z(gx) * z(w)
            v[..., 1] += z(gy) * z(w)
            k[..., :3] = v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-6) * .5 + .5
            nodo.image = nodo.image.copy()
            nodo.image.pixels.foreach_set(k.ravel())
            nodo.image.update()


# ------------------------------------------------------------------

def _classi(c, classi):
    """ogni punto alla vernice più vicina: conta la tinta più della luce, perché l'ombra non è un'altra vernice"""
    nomi = list(classi)
    lab = _lab(c)
    centri = _lab(np.stack([B.srgb(classi[k]) for k in nomi])[None])[0]
    q = np.stack([((lab - k) ** 2 * np.array([.35, 1.6, 1.6], np.float32)).sum(-1) for k in centri], -1)
    return nomi, q.argmin(-1)


def _lab(c):
    x = c @ np.array([[.4124, .2126, .0193], [.3576, .7152, .1192], [.1805, .0722, .9505]], np.float32) / np.array([.9505, 1, 1.089], np.float32)
    f = np.where(x > .008856, np.cbrt(np.maximum(x, 1e-6)), 7.787 * x + .1379)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1).astype(np.float32)


def dettaglio(c, quale, quante, pieno, raggio=48):
    """quanto ogni punto è più chiaro o più scuro della sua vernice lì intorno"""
    lum = c @ np.array([.2126, .7152, .0722], np.float32)
    det = np.ones_like(lum)
    bordo = np.zeros(lum.shape, bool)
    for i in range(quante):
        m = (quale == i) & pieno
        if m.sum() < 64:
            continue
        w = B.sfoca(m.astype(np.float32), raggio) + 1e-4
        rif = B.sfoca(np.where(m, lum, 0).astype(np.float32), raggio) / w
        det = np.where(m, lum / np.maximum(rif, 2e-3), det)
        bordo |= m & ~ndimage.binary_erosion(m, iterations=2, border_value=1)
    det = np.where(bordo, 1.0, det)                               # sul confine fra due vernici il colore è un misto: non è un segno
    return np.clip(det, .45, 1.7).astype(np.float32)


def _mezzeria_intera():
    """una zona che parte da x 0 deve coprire anche la mezzeria: prima lasciava una striscia a mezza tinta lungo la pancia (F4U, 22/12)"""
    peso = _dove({'x': [0, .5], 'sfuma': .1}, np.zeros((1, 1, 4), np.float32), np.zeros((1, 1, 4), np.float32))
    if abs(float(peso[0, 0]) - 1) > 1e-6:
        raise SystemExit(f'livrea: sulla mezzeria una zona vale {float(peso[0, 0]):.2f} invece di 1')


def dipingi(materiale, dati, oggetto=None, lato=None, lavoro='/tmp/modelli'):
    _mezzeria_intera()
    o = oggetto or _oggetto_di(materiale)
    img = _texture_colore(materiale)
    lato = lato or max(4096, img.size[0] if img else 0)
    c = _leggi_immagine(img, lato) if img else np.full((lato, lato, 3), .2, np.float32)
    p = B.cuoci(o, 'POSITION', lato, margine=4)
    pieno = p[..., 3] > .5
    p = np.stack([p[..., 0], p[..., 2], -p[..., 1]], -1)
    n = _normali(o, lato)
    nomi, quale = _classi(c, dati['classi'])
    pelle = [nomi.index(k) for k in dati.get('pelle', [])]      # vernici che nel dettaglio contano come una: se no le teste dei chiodi, più chiare, sono una vernice a parte e spariscono
    det = dettaglio(c, np.where(np.isin(quale, pelle), pelle[0], quale) if pelle else quale, len(nomi), pieno) ** dati.get('forza', .8)
    det = np.minimum(det, dati.get('tetto', 9))                 # quanto al più un punto è più chiaro della sua vernice: teste dei chiodi e chiazze non diventano brina
    if 'cancella' in dati:
        via = dati['cancella'] if isinstance(dati['cancella'], dict) else {'classi': dati['cancella']}
        segni = np.isin(quale, [nomi.index(k) for k in via['classi']]) & pieno
        qui = pieno                                               # da dove si prende la vernice buona: solo lì attorno, non dalle isole vicine
        if 'zone' in via:
            qui = pieno & (np.max([_dove(z, p, n) for z in via['zone']], 0) > .5)
            segni &= qui
        # via i puntini isolati (graffi chiari): si tengono; un segno vero è largo almeno qualche centimetro
        if 'zone' not in via:
            segni = ndimage.binary_opening(segni, iterations=max(1, lato // 2048))
        segni = ndimage.gaussian_filter(ndimage.binary_dilation(segni, iterations=lato // 340).astype(np.float32), lato / 1400)
        det = det + (1 - det) * segni
        piana = [_dove({**z, 'sfuma': z.get('sfuma', .1)}, p, n) * float(z['piana']) for z in via.get('zone', []) if z.get('piana')] if 'zone' in via else []
        lisce = [_dove({**z, 'sfuma': z.get('sfuma', .06)}, p, n) for z in via.get('zone', []) if z.get('liscia')] if 'zone' in via else []
        for z in via.get('zone', []) if 'zone' in via else []:
            if z.get('pari'):                                     # resta il rilievo, vanno via le chiazze di tinta
                det = det + (1 - det) * _dove(z, p, n) * z['pari']
        if lisce:                                                 # via rilievo e disegno: la pelle torna nuda, ci pensano le «linee»
            det = det + (1 - det) * np.max(lisce, 0)
        _spiana(materiale, np.max([segni * (not via.get('rilievo')), *piana, *lisce], 0))
        if not dati.get('zone'):
            c = _allarga(c, segni, qui)
    buchi = None
    if 'linee' in dati:
        px = 1 / _px_metro(p, pieno)
        B.di(f'giunti: {px * 1000:.1f} mm per punto')
        bordi = dati.get('corda')
        gruppi = [(dati['linee'], bordi)] if not isinstance(bordi, list) else [([g for g in dati['linee'] if g.get('bordi', 0) == i], b) for i, b in enumerate(bordi)]
        alto, buchi = np.zeros(p.shape[:2], np.float32), np.zeros(p.shape[:2], np.float32)
        for elenco, b in gruppi:
            riga, chiodi, fori, tono = giunti(p, n, px, elenco, b)
            det = det * tono * (1 - .42 * riga) * (1 - .12 * chiodi) * (1 - .30 * ndimage.gaussian_filter(riga, .012 / px))
            alto += chiodi * .0005 - riga * .0012 - fori * .004
            buchi = np.maximum(buchi, fori)
        _incidi(materiale, alto, px, np.ones_like(alto))
    usura = np.clip((det - 1.12) * 3, 0, 1)
    if 'lamiere' in dati:                                         # dopo l'usura: una lamiera chiara non è vernice consumata
        b = dati.get('corda')
        det = det * lamiere(p, n, [{**g, 'bordi_ala': b[0] if isinstance(b, list) else b} for g in dati['lamiere']])
    if 'portelli' in dati:
        px = 1 / _px_metro(p, pieno)
        riga, viti = portelli(p, n, px, dati['portelli'])
        det = det * (1 - .45 * riga) * (1 - .3 * viti)
        _incidi(materiale, viti * .0006 - riga * .0012, px, np.ones_like(riga))
    if 'spazzola' in dati:                                        # la lamiera tirata nel verso del volo
        det = det * (1 + (B.rumore(p, [.035, .035, .8], 21) - .5) * dati['spazzola'])
    intatta = not dati.get('zone')
    nuovo = c.copy() if intatta else np.broadcast_to(B.srgb(dati['zone'][0]['colore']), c.shape).copy()
    scoperto = np.ones(p.shape[:2], np.float32) if 'nudo' in dati else None
    for i, z in enumerate(dati.get('zone', [])):
        w = _dove(z, p, n)[..., None]
        nuovo += (B.srgb(z['colore']) - nuovo) * w
        if scoperto is not None and i:
            scoperto += (z.get('metallo', 0) - scoperto) * w[..., 0]
    for e in dati.get('insegne', []):
        for f in ([e] if e['lato'] != 'fianchi' else [{**e, 'lato': 'dx'}, {**e, 'lato': 'sx'}]):
            for g in ([f] if not f.get('specchio') else [f, {**f, 'centro': [-f['centro'][0], f['centro'][1]]}]):
                nuovo = _stendi(nuovo, usura, p, n, g, scoperto)
    # vernice stinta sopra, macchie larghe: poco, il resto lo fa già Meshy
    if not intatta:
        stinta = 1 + (B.rumore(p, [1.3, .8, 1.7], 5) - .5) * dati.get('macchie', .10)
        nuovo *= (det * stinta)[..., None]
    tenuto = np.zeros(p.shape[:2], np.float32)
    for t in dati.get('tieni', []):
        w = _dove(t, p, n)
        if 'classi' in t:
            k = np.isin(quale, [nomi.index(q) for q in t['classi']])
            w = w * ndimage.gaussian_filter(k.astype(np.float32), .7)
        nuovo += (c * t.get('luce', 1.0) - nuovo) * w[..., None]
        if scoperto is not None:
            tenuto = np.maximum(tenuto, w)
    if 'riflesso' in dati and scoperto is not None:
        # il cielo dello shader è liscio: sul metallo nudo si cuoce la fascia scura dell'orizzonte e il chiaro di ciò che guarda in su
        ny = n[..., 1]
        k = .35 * np.clip((ny - .15) / .75, 0, 1) - np.exp(-((ny + .12) / .2) ** 2) - .25 * np.clip((-ny - .4) / .5, 0, 1) + .3 * np.exp(-((ny - .22) / .12) ** 2)
        nuovo *= (1 + dati['riflesso'] * k * scoperto)[..., None]
    if 'metallo' in dati:                                         # le chiazze di metallo dell'originale, verniciate, sembravano lacca bagnata
        _smetalla(materiale, np.max([np.zeros(p.shape[:2], np.float32), *[_dove(t, p, n) for t in dati.get('tieni', [])]], 0), dati['metallo'])
    if scoperto is not None:
        _nuda(materiale, scoperto, tenuto, np.clip(dati['nudo']['ruvido'] * (1 + (1 - det) * .8), .15, .8), dati['nudo']['metallo'])
    for z in dati.get('sopra', []):                               # ritocchi finali sopra a tutto (per esempio il cofano)
        w = _dove(z, p, n)
        if 'classi' in z:
            k = np.isin(quale, [nomi.index(q) for q in z['classi']]).astype(np.float32)
            w = w * ndimage.gaussian_filter(k, .7)
        nuovo += (B.srgb(z['colore']) * (1 + (det - 1) * z.get('forza', 1))[..., None] - nuovo) * w[..., None]
        if scoperto is not None and 'lucido' not in z:
            _lucida(materiale, w, z.get('ruvido', .6))
        if 'lucido' in z:                                         # vetri riconosciuti dal colore dell'originale
            _lucida(materiale, w, z['lucido'])
    if buchi is not None and buchi.any():
        nuovo += (B.srgb(dati.get('dentro_i_fori', '#15181b')) - nuovo) * buchi[..., None]
    if 'vetri' in dati:
        v = dati['vetri']
        w = _vetri(v['poligoni'], p, n)
        nuovo += (B.srgb(v['colore']) * (.8 + .4 * B.rumore(p, [.3, .25, .5], 11))[..., None] - nuovo) * w[..., None]
        _lucida(materiale, w, v.get('ruvido', .12))
    chiave = hashlib.sha1(repr(dati).encode()).hexdigest()[:8]
    via = B.salva(np.clip(nuovo, 0, 1), f'{lavoro}/livrea-{o.name}-{chiave}.png')
    nt = materiale.node_tree
    v = nt.nodes.get('Livrea')
    if v:
        nt.nodes.remove(v)
    v = nt.nodes.new('ShaderNodeTexImage')
    v.name = v.label = 'Livrea'
    v.image = B.immagine(via)
    return v


def _allarga(c, segni, qui):
    """al posto dei segni cancellati la vernice che hanno attorno: prima da vicino, poi da più lontano dove manca"""
    buono = (qui & (segni < .02)).astype(np.float32)
    nuovo = np.where(segni[..., None] > 0, np.median(c[buono > 0], 0), c).astype(np.float32)
    fatto = np.zeros(buono.shape, bool)
    for r in (12, 48, 160):
        w = B.sfoca(buono, r)
        k = ~fatto & (w > .08) & (segni > 0)
        for i in range(3):
            v = B.sfoca(c[..., i] * buono, r)
            nuovo[..., i][k] = v[k] / w[k]
        fatto |= k
    return c + (nuovo - c) * segni[..., None]


def _vetri(poligoni, p, n, fitto=1200):
    """0..1 dove c'è un vetro: ogni poligono si proietta di lato (z, y), dall'alto o da sotto (x, z), con il bordo netto"""
    w = np.zeros(p.shape[:2], np.float32)
    for g in poligoni:
        q = np.array(g['punti'], float)
        a = q.min(0) - .02
        lx, ly = (np.ceil((q.max(0) + .02 - a) * fitto)).astype(int)
        im = Image.new('L', (int(lx), int(ly)))
        ImageDraw.Draw(im).polygon([tuple(k) for k in (q - a) * fitto], fill=255)
        m = ndimage.gaussian_filter(np.asarray(im, np.float32) / 255, 2)
        if g['lato'] == 'sopra':
            u, v, faccia = p[..., 0], p[..., 2], n[..., 1] > g.get('su', .6)
        elif g['lato'] == 'sotto':
            u, v, faccia = p[..., 0], p[..., 2], n[..., 1] < -g.get('su', .3)
        elif g['lato'] == 'davanti':                              # parabrezza: (x, y), con "z" per non dipingere anche il cofano
            u, v, faccia = p[..., 0], p[..., 1], (n[..., 2] < -.2) & (p[..., 2] > g['z'][0]) & (p[..., 2] < g['z'][1])
        else:
            s = 1 if g['lato'] == 'dx' else -1
            u, v, faccia = p[..., 2], p[..., 1], (n[..., 0] * s > .3) & (n[..., 1] < .75) & (p[..., 0] * s > 0)
        x, y = (u - a[0]) * fitto, (v - a[1]) * fitto
        if 'y' in g:                                              # non anche l'antenna che sta sopra il vetro
            faccia = faccia & (p[..., 1] > g['y'][0]) & (p[..., 1] < g['y'][1])
        k = faccia & (x > 0) & (y > 0) & (x < lx - 1) & (y < ly - 1)
        w[k] = np.maximum(w[k], ndimage.map_coordinates(m, [y[k], x[k]], order=1))
    return w


def _lucida(materiale, w, ruvido):
    """i vetri riflettono: nella mappa dell'originale ruvidità bassa e niente metallo dove w vale 1"""
    for n in materiale.node_tree.nodes:
        if n.type == 'SEPARATE_COLOR' and n.inputs[0].links:
            _ritocca(n.inputs[0].links[0].from_node, w, (1.0, ruvido, 0.0))


def _smetalla(materiale, tieni, resta):
    """nella mappa dell'originale il metallo scende a «resta» volte, tranne dove tieni vale 1"""
    for n in materiale.node_tree.nodes:
        if n.type == 'SEPARATE_COLOR' and n.inputs[0].links:
            nodo = n.inputs[0].links[0].from_node
            px = np.empty(nodo.image.size[0] * nodo.image.size[1] * 4, np.float32)
            nodo.image.pixels.foreach_get(px)
            px = px.reshape(nodo.image.size[1], nodo.image.size[0], 4)
            k = ndimage.zoom(tieni, (px.shape[0] / tieni.shape[0], px.shape[1] / tieni.shape[1]), order=1)[::-1]
            px[..., 1] = np.where(px[..., 2] > .1, np.maximum(px[..., 1], .5 * (1 - k)), px[..., 1])
            px[..., 2] *= resta + (1 - resta) * k
            nodo.image = nodo.image.copy()
            nodo.image.pixels.foreach_set(px.ravel())
            nodo.image.update()


def _nuda(materiale, scoperto, tenuto, ruvido, metallo):
    """riscrive ruvidità e metallo: pelle nuda dove scoperto vale 1, vernice dove vale 0, l'originale dove tenuto vale 1"""
    for n in materiale.node_tree.nodes:
        if n.type == 'SEPARATE_COLOR' and n.inputs[0].links:
            nodo = n.inputs[0].links[0].from_node
            lx, ly = nodo.image.size
            px = np.empty(lx * ly * 4, np.float32)
            nodo.image.pixels.foreach_get(px)
            px = px.reshape(ly, lx, 4)
            s, t, r = (ndimage.zoom(k, (ly / k.shape[0], lx / k.shape[1]), order=1)[::-1] for k in (scoperto, tenuto, ruvido))
            for i, v in ((1, r * s + .55 * (1 - s)), (2, metallo * s)):
                px[..., i] = px[..., i] * t + v * (1 - t)
            nodo.image = nodo.image.copy()
            nodo.image.pixels.foreach_set(px.ravel())
            nodo.image.update()


def _px_metro(p, pieno):
    """quanti punti della texture ci sono in un metro (valore di mezzo)"""
    d = np.linalg.norm(p[:, 1:] - p[:, :-1], axis=-1)[pieno[:, 1:] & pieno[:, :-1]][::97]
    return 1 / max(float(np.median(d[d > 0])), 1e-5)


def _spiana(materiale, segni):
    """toglie dalla mappa delle normali dell'originale il rilievo delle insegne vecchie"""
    for n in materiale.node_tree.nodes:
        if n.type == 'NORMAL_MAP' and n.inputs['Color'].links:
            _ritocca(n.inputs['Color'].links[0].from_node, segni, (.5, .5, 1))


def _ritocca(nodo, w, valore):
    """porta a «valore» i punti di una texture dove w vale 1 (su una copia: l'originale resta com'è)"""
    im = nodo.image
    lx, ly = im.size
    px = np.empty(lx * ly * 4, np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(ly, lx, 4)
    m = ndimage.zoom(w, (ly / w.shape[0], lx / w.shape[1]), order=1)[::-1, :, None]
    px[..., :3] += (np.array(valore, np.float32) - px[..., :3]) * m
    nodo.image = im.copy()
    nodo.image.pixels.foreach_set(px.ravel())
    nodo.image.update()


def _normali(o, lato):
    """normali della maglia (non della texture) nel sistema del gioco"""
    a = o.data.attributes.get('_normale') or o.data.attributes.new('_normale', 'FLOAT_VECTOR', 'CORNER')
    k = np.empty(len(o.data.loops) * 3, np.float32)
    o.data.corner_normals.foreach_get('vector', k)
    r = np.array(o.matrix_world)[:3, :3]
    k = k.reshape(-1, 3) @ (r / np.cbrt(max(abs(np.linalg.det(r)), 1e-12))).T
    a.data.foreach_set('vector', (k * .5 + .5).astype(np.float32).ravel())
    vecchi = [s.material for s in o.material_slots]
    m = B.materiale_emette('_normale', attributo='_normale')
    for s in o.material_slots:
        s.material = m
    q = B.cuoci(o, 'EMIT', lato, margine=4)[..., :3] * 2 - 1
    for s, x in zip(o.material_slots, vecchi):
        s.material = x
    bpy.data.materials.remove(m)
    o.data.attributes.remove(o.data.attributes['_normale'])
    q /= np.maximum(np.linalg.norm(q, axis=-1, keepdims=True), 1e-6)
    return np.stack([q[..., 0], q[..., 2], -q[..., 1]], -1)

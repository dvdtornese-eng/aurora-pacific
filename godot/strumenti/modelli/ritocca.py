"""Piccoli ritocchi alle texture di un aereo già cotto, senza rifare la cottura (sono i difetti che si vedono solo nelle foto).

  python ritocca.py ../../mezzi/aerei/d3a ricette/d3a.json

Voce «ritocchi_pelle» della ricetta (metri, sistema del gioco; valgono anche per il lato opposto se «specchio» è vero):
  scatola   [[x0, x1], [y0, y1], [z0, z1]]: i punti della pelle qui dentro
  verso     [x, y, z] facoltativo: solo le facce che guardano da quella parte
  fai       "spiana"   toglie dalla mappa delle normali l'ammaccatura larga e tiene righe e chiodi
            "copia"    ridipinge in tutte le livree col colore preso «da» [dx, dy, dz] più in là
  sfuma     metri di passaggio al bordo della scatola (0,03)
Si può rilanciare: «spiana» su una pelle già piana non cambia niente, «copia» rimette lo stesso colore."""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

TIPI = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}
QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def triangoli(glb):
    """(posizioni, uv) di ogni triangolo del modello, nel sistema del gioco, pezzi mobili compresi"""
    grezzo = Path(glb).read_bytes()
    lungo = struct.unpack('<I', grezzo[12:16])[0]
    j, dati = json.loads(grezzo[20:20 + lungo]), grezzo[28 + lungo:]

    def leggi(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; k = QUANTI[a['type']]
        return np.frombuffer(dati, TIPI[a['componentType']], a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k)
    pos, uv = [], []
    for n in j['nodes']:
        for p in j['meshes'][n['mesh']]['primitives'] if 'mesh' in n else []:
            if 'TEXCOORD_0' not in p['attributes'] or j['materials'][p.get('material', 0)]['name'] != 'vernice': continue
            i = leggi(p['indices']).reshape(-1, 3).astype(int)
            pos.append((leggi(p['attributes']['POSITION']) + np.array(n.get('translation', [0, 0, 0]), np.float32))[i]); uv.append(leggi(p['attributes']['TEXCOORD_0'])[i])
    return np.concatenate(pos), np.concatenate(uv)


def punti(pos, uv, lato, scatola, verso=None):
    """i punti della texture che cadono nella scatola: righe, colonne, posizione nello spazio"""
    s = np.array(scatola, float)
    n = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12
    buoni = ((pos.max(1) >= s[:, 0]) & (pos.min(1) <= s[:, 1])).all(1)
    if verso: buoni &= n @ (np.array(verso, float) / np.linalg.norm(verso)) > .5
    righe, colonne, dove = [], [], []
    for t in np.where(buoni)[0]:
        q = uv[t].astype(float) * lato
        x0, y0 = np.floor(q.min(0)).astype(int); x1, y1 = np.ceil(q.max(0)).astype(int)
        x, y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); x, y = x.ravel(), y.ravel()
        m = np.array([q[1] - q[0], q[2] - q[0]]).T
        if abs(np.linalg.det(m)) < 1e-6: continue
        b = np.linalg.solve(m, np.stack([x + .5 - q[0, 0], y + .5 - q[0, 1]]))
        w = np.stack([1 - b[0] - b[1], b[0], b[1]], 1); d = (w > -.02).all(1)
        p = w[d] @ pos[t]; e = ((p >= s[:, 0]) & (p <= s[:, 1])).all(1)
        righe.append(y[d][e] % lato); colonne.append(x[d][e] % lato); dove.append(p[e])
    return (np.concatenate(righe), np.concatenate(colonne), np.concatenate(dove)) if righe else (np.zeros(0, int), np.zeros(0, int), np.zeros((0, 3)))


def peso(dove, scatola, sfuma):
    s = np.array(scatola, float)
    return np.clip(np.minimum(dove - s[:, 0], s[:, 1] - dove).min(1) / max(sfuma, 1e-6), 0, 1)


def spiana(img, pos, uv, voce):
    """porta a zero la parte larga della pendenza (sopra 3 cm circa), lascia i dettagli fini"""
    a = np.asarray(img).astype(np.float32).copy(); lato = img.width
    r, c, dove = punti(pos, uv, lato, voce['scatola'], voce.get('verso'))
    if not len(r): raise SystemExit(f'ritocca: nessun punto nella scatola {voce["scatola"]}')
    densi = np.sqrt(len(r) / max(1e-6, np.prod(np.sort(np.ptp(dove, axis=0))[1:])))     # punti per metro
    largo = np.asarray(img.filter(ImageFilter.GaussianBlur(float(densi * .008)))).astype(np.float32)
    p = peso(dove, voce['scatola'], voce.get('sfuma', .03))[:, None]
    a[r, c, :2] -= (largo[r, c, :2] - 128) * p
    xy = (a[r, c, :2] - 127.5) / 127.5; a[r, c, 2] = 127.5 + 127.5 * np.sqrt(np.clip(1 - (xy ** 2).sum(1), 0, 1))
    return Image.fromarray(np.clip(np.round(a), 0, 255).astype(np.uint8)), len(r)


def copia(img, pos, uv, voce):
    from scipy.spatial import cKDTree
    a = np.asarray(img).astype(np.float32).copy(); da = np.array(voce['da'], float); s = np.array(voce['scatola'], float)
    r, c, dove = punti(pos, uv, img.width, voce['scatola'], voce.get('verso'))
    fr, fc, fonte = punti(pos, uv, img.width, (s + da[:, None] + np.array([[-.03, .03]])).tolist(), voce.get('verso'))
    if not len(r) or not len(fr): raise SystemExit(f'ritocca: niente da copiare per {voce["scatola"]}')
    vicino = cKDTree(fonte).query(dove + da)[1]; p = peso(dove, voce['scatola'], voce.get('sfuma', .03))[:, None]
    a[r, c] = a[r, c] * (1 - p) + a[fr[vicino], fc[vicino]] * p
    return Image.fromarray(np.clip(np.round(a), 0, 255).astype(np.uint8)), len(r)


def voci(ricetta, fai):
    for v in ricetta.get('ritocchi_pelle', []):
        if v['fai'] != fai: continue
        yield v
        if v.get('specchio'):
            (x0, x1), y, z = v['scatola']; yield {**v, 'scatola': [[-x1, -x0], y, z]}


def salva(img, file, esatta):
    """come prepara_aereo.salva: stessa compressione, copia da telefono compresa"""
    q = 95 if file.stem.endswith('normali') else 92
    img.save(file, **({'lossless': True, 'quality': 40, 'method': 3} if esatta else {'quality': q, 'method': 4}))
    piccola = file.with_name(file.stem + '_telefono.webp')
    if piccola.exists():
        lato = Image.open(piccola).width; img.resize((lato, lato), Image.LANCZOS).save(piccola, quality=q, method=4)


if __name__ == '__main__':
    cartella, ricetta = Path(sys.argv[1]), json.loads(Path(sys.argv[2]).read_text())
    nome = ricetta['id']; pos, uv = triangoli(cartella / f'{nome}.glb')
    for fai, file in [('spiana', [cartella / f'{nome}_normali.webp']), ('copia', [f for f in sorted(cartella.glob(f'{nome}*_colore.webp')) if 'lontano' not in f.name])]:
        for f in file if any(True for _ in voci(ricetta, fai)) else []:
            img = Image.open(f).convert('RGB')
            for v in voci(ricetta, fai): img, n = (spiana if fai == 'spiana' else copia)(img, pos, uv, v); print(f'{f.name}: {fai} {n} punti')
            salva(img, f, fai == 'spiana' and ricetta.get('normali_esatte'))

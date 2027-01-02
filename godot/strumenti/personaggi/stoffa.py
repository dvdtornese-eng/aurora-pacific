"""Stoffa pulita su calzoni e maniche del pilota di cabina: ridipinge solo le immagini, maglia e pesi restano identici.

  blender -b --factory-startup --python-exit-code 1 --python stoffa.py -- pilota.glb uscita.glb

Il colore di ogni punto si calcola dal suo posto sul corpo (non dall'immagine di prima): niente righe da stiratura, niente vecchie cinghie."""
import bpy, json, struct, sys, os, tempfile
import numpy as np

ENTRA, ESCE = sys.argv[sys.argv.index('--') + 1:][:2]
d = open(ENTRA, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); bin_ = d[28 + n:]
TIPI = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}; QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def dati(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
    assert not v.get('byteStride') or v['byteStride'] == TIPI[a['componentType']]().itemsize * QUANTI[a['type']]
    return np.frombuffer(bin_, TIPI[a['componentType']], a['count'] * QUANTI[a['type']], v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, QUANTI[a['type']])


def vista(i):
    v = j['bufferViews'][i]
    return bin_[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]


p = j['meshes'][0]['primitives'][0]; at = p['attributes']                          # la maglia intera: quella corta usa le stesse immagini
P = dati(at['POSITION']).astype(float); U = dati(at['TEXCOORD_0']).astype(float); J = dati(at['JOINTS_0']); Wt = dati(at['WEIGHTS_0']).astype(float)
F = dati(p['indices']).reshape(-1, 3)
sk = j['skins'][0]; NOMI = [j['nodes'][k]['name'] for k in sk['joints']]
M = dati(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
GIUNTO = {nome: np.linalg.inv(M[i])[:3, 3] for i, nome in enumerate(NOMI)}
dom = np.array(NOMI)[J[np.arange(len(J)), Wt.argmax(1)]]

imm = {im['name']: im for im in j['images']}
tmp = tempfile.mkdtemp()


def leggi(nome):
    f = os.path.join(tmp, nome + '.webp'); open(f, 'wb').write(vista(imm[nome]['bufferView']))
    i = bpy.data.images.load(f); w, h = i.size; a = np.empty(w * h * 4, np.float32); i.pixels.foreach_get(a)
    return a.reshape(h, w, 4)[::-1].copy()                                          # riga 0 in alto, come le UV glTF


def scrivi(nome, a, qualita):
    h, w = a.shape[:2]; i = bpy.data.images.new(nome + '_nuova', w, h, alpha=False); i.pixels.foreach_set(np.ascontiguousarray(a[::-1]).ravel())
    f = os.path.join(tmp, nome + '_nuova.webp'); i.file_format = 'WEBP'; i.save(filepath=f, quality=qualita)
    return open(f, 'rb').read()


col, nor, orm = leggi('colore'), leggi('normali'), leggi('orm')
H, Wd = col.shape[:2]

# gambe: pesate sul bacino, più avanti delle anche
centro = P[F].mean(1); osso = np.array([np.bincount([NOMI.index(x) for x in dom[f]], minlength=len(NOMI)).argmax() for f in F]); osso = np.array(NOMI)[osso]
vestito = (U[F].mean(1)[:, 1] < 0.5) & ((U[F].mean(1)[:, 1]) >= 0.0)              # la striscia alta dell'atlante: l'unica con la stoffa di prima
bracci = vestito & np.isin(osso, ['BraccioDx', 'BraccioSx', 'AvambraccioDx', 'AvambraccioSx'])
bacino = vestito & (osso == 'Bacino')
da_fare = bracci | bacino
assert bracci.sum() > 100 and bacino.sum() > 100, (bracci.sum(), bacino.sum())

# ginocchio: il punto più alto della gamba, a fette lungo z
gp = P[np.unique(F[bacino])]; gp = gp[gp[:, 2] < -0.15]
GINOCCHIO, ASSE = {}, {}
for s in (1, -1):
    q = gp[gp[:, 0] * s > 0]
    zz = np.arange(q[:, 2].min(), -0.1, 0.06); per = [q[(q[:, 2] >= z) & (q[:, 2] < z + 0.06)] for z in zz]
    ASSE[s] = (np.array([z + 0.03 for z, f in zip(zz, per) if len(f)]), np.array([(f[:, 0].max() + f[:, 0].min()) / 2 for f in per if len(f)]),
               np.array([(f[:, 1].max() + f[:, 1].min()) / 2 for f in per if len(f)]))
    fette = [(q[(q[:, 2] >= z) & (q[:, 2] < z + 0.05)], z + 0.025) for z in np.arange(q[:, 2].min(), -0.25, 0.05)]
    y, z, x = max((f[:, 1].max(), z, f[:, 0].mean()) for f, z in fette if len(f))
    GINOCCHIO[s] = np.array((x, y - 0.07, z))


def rumore3(q, passo, seme):
    g = q / passo; i = np.floor(g).astype(np.int64); f = g - i; f = f * f * (3 - 2 * f); out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                k = (i[:, 0] + dx) * 374761393 + (i[:, 1] + dy) * 668265263 + (i[:, 2] + dz) * 2147483647 + seme
                k = (k ^ (k >> 13)) * 1274126177; val = ((k ^ (k >> 16)) & 0xffff) / 65535 - 0.5
                out = out + val * (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
    return out


def pieghe(q, giunto, largo):
    """solchi morbidi attorno al ginocchio e al gomito, storti quanto basta"""
    r = np.linalg.norm(q - giunto, axis=1); vicino = np.exp(-(r / largo) ** 2)
    onda = np.sin((r + rumore3(q, 0.05, 11) * 0.035) * 2 * np.pi / 0.042)
    return vicino * onda


def texel(tri):
    """i pixel coperti da un triangolo (con mezzo pixel di margine) e le loro coordinate baricentriche"""
    t = U[tri] * (Wd, H) - 0.5; lo = np.floor(t.min(0)).astype(int) - 1; hi = np.ceil(t.max(0)).astype(int) + 1
    lo = np.maximum(lo, 0); hi = np.minimum(hi, (Wd - 1, H - 1))
    if (hi < lo).any():
        return None
    x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1)); x, y = x.ravel(), y.ravel()
    e1, e2 = t[1] - t[0], t[2] - t[0]; det = e1[0] * e2[1] - e2[0] * e1[1]
    if abs(det) < 1e-9:
        return None
    b1 = ((x - t[0, 0]) * e2[1] - (y - t[0, 1]) * e2[0]) / det; b2 = ((y - t[0, 1]) * e1[0] - (x - t[0, 0]) * e1[1]) / det; b0 = 1 - b1 - b2
    marg = 0.7 / max(1.0, np.sqrt(abs(det)))
    ok = (b0 >= -marg) & (b1 >= -marg) & (b2 >= -marg)
    return y[ok], x[ok], np.stack([b0[ok], b1[ok], b2[ok]], 1)


altri = np.zeros((H, Wd), bool)
for tri in F[~da_fare]:
    r = texel(tri)
    if r:
        altri[r[0], r[1]] = True

# il colore è quello del cuoio di prima (la parte scura), senza i chiari e senza la grana
prima = []
for tri in F[da_fare]:
    r = texel(tri)
    if r:
        prima.append(col[r[0], r[1], :3])
prima = np.concatenate(prima); lum = prima.mean(1); TINTA = np.median(prima[lum < np.percentile(lum, 65)], axis=0)

fatto = np.zeros((H, Wd), bool); nuovo = col.copy()
for k in np.flatnonzero(da_fare):
    tri = F[k]; r = texel(tri)
    if not r:
        continue
    y, x, b = r; q = b @ P[tri]; s = 1 if centro[k, 0] > -0.03 else -1
    v = 1 + rumore3(q, 0.11, 1) * 0.16 + rumore3(q, 0.035, 2) * 0.09 + rumore3(q, 0.012, 3) * 0.045
    if bacino[k]:
        v += pieghe(q, GINOCCHIO[s], 0.12) * 0.24 * (q[:, 2] < -0.2)
        # la cucitura lunga della gamba, un po' di fuori sul sopra, con i punti chiari ai due lati
        zz, xx, yy = ASSE[s]; lato_ = (q[:, 0] - np.polyval(np.polyfit(zz, xx, 2), q[:, 2])) * s - 0.035
        sopra = (q[:, 1] > np.interp(q[:, 2], zz, yy)) & (q[:, 2] < -0.12)
        v[sopra & (np.abs(lato_) < 0.004)] *= 0.55
        v[sopra & (np.abs(np.abs(lato_) - 0.009) < 0.002) & (np.mod(q[:, 2], 0.018) < 0.010)] *= 1.35
    else:
        lato = osso[k][-2:]; gomito = GIUNTO['Avambraccio' + lato]
        v += pieghe(q, gomito, 0.10) * 0.22
    c = TINTA[None, :] * v[:, None]
    nuovo[y, x, :3] = np.clip(c, 0, 1); fatto[y, x] = True

# il colore esce dai bordi delle isole (solo dove non c'è altro), sennò da lontano riaffiora quello di prima
esteso = fatto.copy()
for giro in range(6):
    for passo, asse in ((1, 0), (-1, 0), (1, 1), (-1, 1)):
        m = ~esteso & ~altri & np.roll(esteso, passo, asse)
        nuovo[m] = np.roll(nuovo, passo, asse)[m]; esteso |= m
assert fatto.sum() > 20000, fatto.sum()
assert np.array_equal(nuovo[~esteso], col[~esteso])


def ridotta(m, w, h):
    ys = (np.arange(h) * H / h + H / h / 2).astype(int); xs = (np.arange(w) * Wd / w + Wd / w / 2).astype(int)
    return m[ys][:, xs]


m = ridotta(esteso, nor.shape[1], nor.shape[0]); nor[m, :3] = (0.5, 0.5, 1.0)       # niente grana: le pieghe sono già nel colore
m = ridotta(esteso, orm.shape[1], orm.shape[0]); orm[m, 1] = 0.66

nuove = {'colore': scrivi('colore', nuovo, 88), 'normali': scrivi('normali', nor, 85), 'orm': scrivi('orm', orm, 85)}
viste = {imm[k]['bufferView']: v for k, v in nuove.items()}
corpo = bytearray()
for i, v in enumerate(j['bufferViews']):
    pezzo = viste.get(i, vista(i)); corpo.extend(b'\0' * (-len(corpo) % 4)); v['byteOffset'] = len(corpo); v['byteLength'] = len(pezzo); corpo.extend(pezzo)
corpo.extend(b'\0' * (-len(corpo) % 4)); j['buffers'][0]['byteLength'] = len(corpo)
t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
open(ESCE, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(t) + len(corpo)) + struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(corpo), 0x4E4942) + bytes(corpo))
print('STOFFA', os.path.basename(ENTRA), 'facce ridipinte', int(da_fare.sum()), 'pixel', int(fatto.sum()), 'tinta', [round(float(c), 3) for c in TINTA],
      'peso', len(d), '->', os.path.getsize(ESCE), {k: len(v) for k, v in nuove.items()})

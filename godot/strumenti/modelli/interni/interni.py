# Sedile, interni, cloche e manetta di un aereo:  blender -b --factory-startup --python interni.py -- p51 <aereo.glb> <cartella uscita>
# Coordinate del gioco (glTF): x destra, y alto, -z avanti. Un solo materiale «interni», immagini a parte (disegna_interni.py).
import bpy, bmesh, sys, math, random, json, os
from mathutils import Vector, Matrix, bvhtree

AEREO, MODELLO, USCITA = sys.argv[sys.argv.index('--') + 1:][:3]
LATO = 2048


def B(p):                                   # gioco -> Blender
    return Vector((p[0], -p[2], p[1]))


def V(*p):
    return Vector(p)


# ---------------------------------------------------------------- atlante (x0, y0, largo, alto in punti, y dall'alto; punti/m)
REG = {
    'verde': (0, 0, 1024, 1024, 600), 'nero': (1024, 0, 512, 512, 900), 'allum': (1536, 0, 512, 512, 900),
    'pelle': (1024, 512, 512, 512, 1400), 'tela': (1536, 512, 512, 512, 1200), 'cinghia': (0, 1024, 1024, 128, 1600),
    'gomma': (0, 1152, 256, 256, 900), 'rosso': (256, 1152, 128, 128, 900), 'giallo': (384, 1152, 128, 128, 900),
    'bianco': (512, 1152, 128, 128, 900), 'legno': (0, 1408, 1024, 640, 600),
    'q0': (1024, 1024, 512, 512, 0), 'q1': (1536, 1024, 512, 512, 0), 'q2': (1024, 1536, 512, 512, 0), 'q3': (1536, 1536, 512, 512, 0),
}
CASO = random.Random(1942)


# ---------------------------------------------------------------- solidi: (vertici, facce)
def da_bm(bm, m=None):
    bm.verts.index_update()
    v = [(m @ x.co) if m else x.co.copy() for x in bm.verts]
    f = [[x.index for x in fa.verts] for fa in bm.faces]
    bm.free()
    return v, f


def scatola(c, s, smusso=0.0, rot=None, seg=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=V(*s), verts=bm.verts)
    if smusso and (LOD == 0 or smusso > 0.02):
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=smusso, segments=seg or 1, affect='EDGES', profile=0.5)
    m = Matrix.Translation(V(*c)) @ (rot or Matrix.Identity(4))
    return da_bm(bm, m)


def rx(g):
    return Matrix.Rotation(math.radians(g), 4, 'X')


def ry(g):
    return Matrix.Rotation(math.radians(g), 4, 'Y')


def rz(g):
    return Matrix.Rotation(math.radians(g), 4, 'Z')


def tubo(punti, r, lati=8, chiuso=False, tappi=True):
    lati = max(4 if lati > 5 else 3, round(lati * 0.75)) if LOD == 0 else max(3, round(lati * 0.4))
    p = [V(*x) for x in punti]
    n = len(p)
    rr = r if isinstance(r, (list, tuple)) else [r] * n
    tang = []
    for i in range(n):
        a = p[(i - 1) % n] if (chiuso or i) else p[i]
        b = p[(i + 1) % n] if (chiuso or i < n - 1) else p[i]
        tang.append((b - a).normalized())
    base = tang[0].orthogonal().normalized()
    v = []
    for i in range(n):
        base = (base - tang[i] * base.dot(tang[i])).normalized()
        alt = tang[i].cross(base)
        for k in range(lati):
            a = 2 * math.pi * (k + 0.5) / lati
            v.append(p[i] + (base * math.cos(a) + alt * math.sin(a)) * rr[i])
    f = []
    for i in range(n if chiuso else n - 1):
        j = (i + 1) % n
        for k in range(lati):
            h = (k + 1) % lati
            f.append([i * lati + k, i * lati + h, j * lati + h, j * lati + k])
    if tappi and not chiuso:
        f.append(list(range(lati))[::-1])
        f.append([(n - 1) * lati + k for k in range(lati)])
    return v, f


def anelli(ann, tappo_a=True, tappo_b=True):
    """anelli con lo stesso numero di punti, cuciti in fila"""
    n = len(ann[0])
    v = [V(*p) for a in ann for p in a]
    f = []
    for i in range(len(ann) - 1):
        for k in range(n):
            h = (k + 1) % n
            f.append([i * n + k, i * n + h, (i + 1) * n + h, (i + 1) * n + k])
    if tappo_a:
        f.append(list(range(n))[::-1])
    if tappo_b:
        f.append([(len(ann) - 1) * n + k for k in range(n)])
    return v, f


def lastra(griglia, spessore):
    """una superficie a griglia [riga][colonna] con spessore (vettore): chiusa"""
    nr, nc = len(griglia), len(griglia[0])
    s = V(*spessore)
    v = [V(*p) for r in griglia for p in r]
    m = len(v)
    v += [p + s for p in v]
    f = []
    for i in range(nr - 1):
        for j in range(nc - 1):
            a, b, c, d = i * nc + j, i * nc + j + 1, (i + 1) * nc + j + 1, (i + 1) * nc + j
            f.append([a, b, c, d])
            f.append([m + d, m + c, m + b, m + a])
    giro = [j for j in range(nc)] + [i * nc + nc - 1 for i in range(1, nr)] + [(nr - 1) * nc + j for j in range(nc - 2, -1, -1)] + [i * nc for i in range(nr - 2, 0, -1)]
    for k in range(len(giro)):
        a, b = giro[k], giro[(k + 1) % len(giro)]
        f.append([b, a, a + m, b + m])
    return v, f


def profilo(punti, z0, z1, smusso=0.0):
    """poligono in x,y tirato lungo z"""
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, z0)) for x, y in punti]
    fa = bm.faces.new(vs)
    e = bmesh.ops.extrude_face_region(bm, geom=[fa])
    bmesh.ops.translate(bm, vec=(0, 0, z1 - z0), verts=[x for x in e['geom'] if isinstance(x, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if smusso and LOD == 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=smusso, segments=1, affect='EDGES')
    return da_bm(bm)


# ---------------------------------------------------------------- nodi
class Nodo:
    def __init__(self, nome, perno=(0, 0, 0)):
        self.nome, self.perno = nome, V(*perno)
        self.v, self.f, self.uv, self.liscio = [], [], [], []

    def metti(self, solido, reg, fronte=None, quadro=None, nastro=None, verso=None, uv_di=None):
        """reg: zona dell'atlante. fronte+quadro: le facce rivolte a `fronte` prendono il disegno `quadro` intero.
        nastro: (lunghezze, traverso) per le cinghie. verso: punto verso cui guardano le facce di una superficie aperta."""
        v, f = solido
        nor = []
        for fa in f:
            n = Vector((0, 0, 0))
            for k in range(len(fa)):
                a, b = v[fa[k]], v[fa[(k + 1) % len(fa)]]
                n += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
            nor.append(n.normalized() if n.length > 1e-12 else Vector((0, 1, 0)))
        if verso is None:
            vol = sum(v[fa[0]].dot(v[fa[k]].cross(v[fa[k + 1]])) for fa in f for k in range(1, len(fa) - 1))
            if vol < 0:
                f = [fa[::-1] for fa in f]
                nor = [-n for n in nor]
        else:
            q = V(*verso)
            for i, fa in enumerate(f):
                c = sum((v[j] for j in fa), Vector()) / len(fa)
                if (q - c).dot(nor[i]) < 0:
                    f[i] = fa[::-1]
                    nor[i] = -nor[i]
        uv = [None] * len(f)
        gruppi = {}
        for i, fa in enumerate(f):
            n = nor[i]
            if quadro and n.dot(V(*fronte).normalized()) > 0.9:
                gruppi.setdefault('q', []).append(i)
                continue
            asse = max(range(3), key=lambda k: abs(n[k]))
            gruppi.setdefault(asse, []).append(i)
        for asse, facce in gruppi.items():
            if asse == 'q':
                nn = V(*fronte).normalized()
                su = Vector((0, 1, 0)) if abs(nn.y) < 0.8 else Vector((0, 0, -1))
                su = (su - nn * su.dot(nn)).normalized()
                dx = su.cross(nn).normalized()
                pr = {j: (v[j].dot(dx), -v[j].dot(su)) for i in facce for j in f[i]}
                x0, y0, w, h, _ = REG[quadro]
            else:
                a, b = ((2, 1), (2, 0), (0, 1))[asse]
                pr = {j: (v[j][a], -v[j][b]) for i in facce for j in f[i]}
                x0, y0, w, h, d = REG[reg]
            umin, vmin = min(p[0] for p in pr.values()), min(p[1] for p in pr.values())
            du, dv = max(p[0] for p in pr.values()) - umin or 1e-6, max(p[1] for p in pr.values()) - vmin or 1e-6
            if asse == 'q':
                ku, kv, ou, ov = (w - 8) / du, (h - 8) / dv, x0 + 4, y0 + 4
            else:
                k = min(d, (w - 8) / du, (h - 8) / dv)
                ku = kv = k
                ou = x0 + 4 + CASO.random() * max(0.0, w - 8 - du * k)
                ov = y0 + 4 + CASO.random() * max(0.0, h - 8 - dv * k)
            for i in facce:
                uv[i] = [((ou + (pr[j][0] - umin) * ku) / LATO, 1 - (ov + (pr[j][1] - vmin) * kv) / LATO) for j in f[i]]
        if uv_di:
            for i, fa in enumerate(f):
                uv[i] = [uv_di(v[j]) for j in fa]
        base = len(self.v)
        self.v += v
        self.f += [[base + j for j in fa] for fa in f]
        self.uv += uv

    def nastro(self, punti, largo=0.046, spesso=0.005, lato=(1, 0, 0)):
        """una cinghia: la tessitura corre lungo il nastro"""
        p = [V(*x) for x in punti]
        s = V(*lato).normalized() * largo / 2
        ann, lung, tot = [], [], 0.0
        for i in range(len(p)):
            t = (p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]).normalized()
            n = t.cross(s).normalized() * spesso / 2
            ann.append([p[i] - s - n, p[i] + s - n, p[i] + s + n, p[i] - s + n])
            if i:
                tot += (p[i] - p[i - 1]).length
            lung.append(tot)
        v, f = anelli(ann)
        x0, y0, w, h, d = REG['cinghia']
        k = min(d, (w - 8) / max(tot, 1e-6))

        def uv(q):
            i = min(range(len(p)), key=lambda i: (p[i] - q).length)
            t = (q - p[i]).dot(s) / s.length_squared          # -1 .. 1 di traverso
            return ((x0 + 4 + lung[i] * k) / LATO, 1 - (y0 + h / 2 + t * (h / 2 - 4)) / LATO)

        self.metti((v, f), 'cinghia', uv_di=uv)


# ---------------------------------------------------------------- la pelle dell'aereo, per stare dentro
def leggi_pelle():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=MODELLO)
    o = bpy.data.objects['Corpo']
    me = o.data
    me.calc_loop_triangles()
    co = [o.matrix_world @ x.co for x in me.vertices]
    co = [Vector((p.x, p.z, -p.y)) for p in co]
    ch, rep = {}, []
    for i, p in enumerate(co):
        rep.append(ch.setdefault((round(p.x, 4), round(p.y, 4), round(p.z, 4)), i))
    par = list(range(len(co)))

    def trova(a):
        while par[a] != a:
            par[a] = par[par[a]]
            a = par[a]
        return a
    for t in me.loop_triangles:
        a, b, c = (trova(rep[i]) for i in t.vertices)
        par[b] = a
        par[trova(c)] = a
    gruppi = {}
    for t in me.loop_triangles:
        gruppi.setdefault(trova(rep[t.vertices[0]]), []).append(list(t.vertices))
    tri = [t for g in sorted(gruppi.values(), key=len)[-2:] for t in g]      # la fusoliera: i due pezzi più grossi
    albero = bvhtree.BVHTree.FromPolygons(co, tri)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return albero


PELLE = leggi_pelle()


def pelle(z, y):
    """semilarghezza della fusoliera a (z, y)"""
    lontano, o = None, Vector((0.0, y, z))
    while True:
        h = PELLE.ray_cast(o, Vector((1, 0, 0)), 0.75 - o.x)
        if h[0] is None:
            break
        lontano = h[0].x
        o = h[0] + Vector((0.002, 0, 0))
    return lontano


def fianco(z, y):
    """la x della fodera interna (positiva): dentro la pelle e mai più larga del profilo della cabina"""
    largo = 0.43 if y < 0.1 else 0.43 - (y - 0.1) * 0.36
    s = pelle(z, min(y, 0.29))
    return min(largo, s - 0.014) if s and s > 0.2 else largo


# ================================================================ il P-51D
def sedile(n):
    # catino: contorno a rettangolo stondato, bordo basso davanti e alto dietro
    N = 22 if LOD == 0 else 12

    def contorno(k, mx, mz, cz=0.915):
        a = 2 * math.pi * (k + 0.5) / N
        c, s = math.cos(a), math.sin(a)
        return (mx * math.copysign(abs(c) ** 0.45, c), cz + mz * math.copysign(abs(s) ** 0.45, s))

    def alto(z):
        t = min(1.0, max(0.0, (z - 0.79) / 0.25))
        return -0.19 + 0.115 * t ** 1.6

    def anello(mx, mz, y):
        r = []
        for k in range(N):
            x, z = contorno(k, mx, mz)
            r.append((x, y(z) if callable(y) else y, z))
        return r
    n.metti(anelli([anello(0.16, 0.10, -0.250), anello(0.197, 0.132, -0.232), anello(0.207, 0.140, alto),
                    anello(0.194, 0.128, alto), anello(0.186, 0.120, -0.218)]), 'verde')
    n.metti(tubo(anello(0.2005, 0.134, lambda z: alto(z) + 0.004), 0.0095, 6, chiuso=True), 'allum')

    # schienale curvo, con il bordo tondo tutto intorno
    nr, nc = (9, 7) if LOD == 0 else (4, 5)

    def zs(u, y):
        return 1.052 + (y + 0.2) * 0.085 - 0.032 * u * u

    def semi(y):
        return 0.192 - (0.052 * ((y - 0.17) / 0.15) ** 2 if y > 0.17 else 0.0)
    gr = []
    for i in range(nr):
        y = -0.21 + 0.53 * i / (nr - 1)
        gr.append([(semi(y) * u, y, zs(u, y)) for u in (-1 + 2 * j / (nc - 1) for j in range(nc))])
    n.metti(lastra(gr, (0, 0, 0.014)), 'verde')
    bordo = gr[0] + [r[-1] for r in gr[1:]] + gr[-1][-2::-1] + [r[0] for r in gr[-2:0:-1]]
    n.metti(tubo([(x, y, z + 0.006) for x, y, z in bordo], 0.010, 6, chiuso=True), 'allum')

    # cuscino dello schienale (kapok, tela) con due cuciture, e cuscino del paracadute sotto
    def cuscino(nr, nc, f, spess, reg):
        g = [[f(i / (nr - 1), j / (nc - 1)) for j in range(nc)] for i in range(nr)]
        n.metti(lastra(g, spess), reg)

    def gonfio(a, b, cuciture=()):
        g = (max(0.0, 1 - (2 * a - 1) ** 4) ** 0.5) * (max(0.0, 1 - (2 * b - 1) ** 4) ** 0.5)
        for c in cuciture:
            if abs(a - c) < 0.02:
                g *= 0.55
        return g
    righe = 11 if LOD == 0 else 5

    def schiena(i, j):
        a = i
        y = -0.15 + 0.36 * a
        u = -1 + 2 * j
        return (0.138 * u, y, zs(u * 0.72, y) - 0.004 - 0.036 * gonfio(a, j, (1 / 3, 2 / 3) if LOD == 0 else ()))
    cuscino(righe, 9 if LOD == 0 else 5, schiena, (0, 0, 0.006), 'tela')

    def sotto(i, j):
        z = 0.795 + 0.225 * i
        return (0.17 * (2 * j - 1), -0.214 + 0.036 * gonfio(i, j, (0.5,) if LOD == 0 else ()), z)
    cuscino(9 if LOD == 0 else 4, 9 if LOD == 0 else 5, sotto, (0, -0.008, 0), 'tela')

    # cinture: spallacci da dietro lo schienale fino alle spalle del pilota, cinturone dai lati del catino
    for s in (-1, 1):
        n.nastro([(s * 0.065, 0.12, 1.118), (s * 0.067, 0.24, 1.117), (s * 0.068, 0.325, 1.105), (s * 0.072, 0.358, 1.062),
                  (s * 0.080, 0.378, 1.015), (s * 0.086, 0.383, 0.975)])
        n.metti(scatola((s * 0.066, 0.135, 1.124), (0.058, 0.030, 0.014), 0.004), 'allum')
        n.nastro([(s * 0.200, -0.205, 1.000), (s * 0.214, -0.150, 0.955), (s * 0.205, -0.095, 0.915), (s * 0.182, -0.060, 0.885)],
                 0.05, 0.006, (0, 0.5, 0.87))
        n.metti(scatola((s * 0.205, -0.200, 0.995), (0.016, 0.048, 0.048), 0.004), 'allum')
        n.metti(scatola((s * 0.183, -0.058, 0.882), (0.022, 0.036, 0.050), 0.006, rx(30)), 'allum')
        # guide del sedile e fazzoletti che le legano allo schienale
        n.metti(tubo([(s * 0.165, -0.31, 1.128), (s * 0.165, 0.27, 1.128)], 0.015, 8), 'allum')
        for y in (-0.16, 0.14):
            n.metti(scatola((s * 0.165, y, 1.105), (0.036, 0.05, 0.035), 0.005), 'nero')
        n.metti(tubo([(s * 0.165, -0.20, 1.12), (s * 0.18, -0.232, 0.93), (s * 0.165, -0.31, 0.88)], 0.012, 6), 'allum')
    for y in (-0.22, 0.03, 0.25):
        n.metti(tubo([(-0.165, y, 1.128), (0.165, y, 1.128)], 0.011, 6), 'allum')
    # leva che regola l'altezza, a destra
    n.metti(tubo([(0.212, -0.17, 1.0), (0.236, -0.11, 0.93), (0.238, -0.075, 0.875)], 0.007, 6), 'allum')
    n.metti(tubo([(0.238, -0.078, 0.88), (0.239, -0.058, 0.850)], 0.014, 8), 'rosso')

    # piastra corazzata dietro la testa, con gli angoli tagliati, il poggiatesta di cuoio e le due saette
    n.metti(profilo([(-0.15, 0.285), (0.15, 0.285), (0.178, 0.35), (0.178, 0.66), (0.105, 0.792), (-0.105, 0.792),
                     (-0.178, 0.66), (-0.178, 0.35)], 1.130, 1.146, 0.004), 'verde')
    n.metti(scatola((0, 0.628, 1.096), (0.176, 0.150, 0.070), 0.030, seg=3 if LOD == 0 else 1), 'pelle')
    n.metti(scatola((0, 0.628, 1.127), (0.196, 0.170, 0.008), 0.003), 'nero')
    for s in (-1, 1):
        n.metti(tubo([(s * 0.13, 0.68, 1.15), (s * 0.165, 0.30, 1.215)], 0.012, 6), 'allum')
        for y in (0.36, 0.54, 0.70):
            n.metti(tubo([(s * 0.15, y, 1.146), (s * 0.15, y, 1.154)], 0.010, 6), 'allum')


def interni(n):
    centro = (0, 0.05, 0.6)
    zz = [-0.19, -0.05, 0.12, 0.30, 0.47, 0.64, 0.82, 1.03, 1.23] if LOD == 0 else [-0.19, 0.12, 0.47, 0.82, 1.23]
    yy = [-0.315, -0.21, -0.105, 0.0, 0.10, 0.19, 0.265, 0.325] if LOD == 0 else [-0.315, -0.105, 0.10, 0.325]

    def alto(z):
        return 0.20 if z < 0.0 else 0.325
    for s in (-1, 1):
        g = [[(s * fianco(z, min(y, alto(z))), min(y, alto(z)), z) for z in zz] for y in yy]
        v = [V(*p) for r in g for p in r]
        nc = len(zz)
        f = [[i * nc + j, i * nc + j + 1, (i + 1) * nc + j + 1, (i + 1) * nc + j] for i in range(len(yy) - 1) for j in range(nc - 1)]
        n.metti((v, f), 'verde', verso=centro, uv_di=lambda p: ((4 + (p.z + 0.2) * 590) / LATO, 1 - (40 + (0.33 - p.y) * 590) / LATO))
        # correnti e ordinate: hanno spessore vero
        for y in (0.015, 0.215):
            n.metti(tubo([(s * (fianco(z, y) - 0.006), y, z) for z in zz], 0.011, 4), 'verde')
        for z in ((0.10, 0.56, 1.02) if LOD == 0 else (0.56, 1.02)):
            n.metti(tubo([(s * (fianco(z, y) - 0.007), y, z) for y in yy[:-1] + [0.315]], 0.013, 4), 'verde')
        # il bordo della cabina: un profilo tondo che copre l'orlo frastagliato della pelle
        zb = [0.02, 0.28, 0.6, 0.85, 1.05, 1.24] if LOD == 0 else [0.02, 0.6, 1.24]
        n.metti(tubo([(s * min(0.334, (pelle(z, 0.322) or pelle(z, 0.29) or 0.35) - 0.018), 0.326, z) for z in zb], 0.016, 8), 'nero')
        # tubazioni lungo il fianco
        for y, r, reg in (((-0.245, 0.009, 'allum'), (-0.215, 0.006, 'nero')) if LOD == 0 else ()):
            n.metti(tubo([(s * (fianco(z, y) - 0.016 - r), y, z) for z in (-0.17, 0.15, 0.5, 0.9, 1.2)], r, 5), reg)

    # pavimento di legno e suole di gomma per i tacchi
    n.metti(scatola((0, -0.327, 0.515), (0.86, 0.024, 1.43)), 'legno')
    for s in (-1, 1):
        n.metti(scatola((s * 0.17, -0.311, 0.26), (0.115, 0.008, 0.40), 0.003), 'gomma')

    # paratia davanti: chiude il vuoto sotto il cruscotto
    def sezione(z, y1):
        ys = [-0.315, -0.105, 0.10, y1]
        return [(fianco(z, y), y) for y in ys] + [(-fianco(z, y), y) for y in ys[::-1]]
    n.metti(profilo(sezione(-0.18, 0.19), -0.196, -0.178), 'verde')
    for x in (-0.27, 0.0, 0.27):
        n.metti(scatola((x, -0.07, -0.174), (0.022, 0.47, 0.012), 0.003), 'verde')
    n.metti(scatola((0, 0.02, -0.174), (0.78, 0.022, 0.012), 0.003), 'verde')
    # pilastrino sotto il cruscotto con il selettore
    n.metti(profilo([(-0.085, -0.12), (0.085, -0.12), (0.105, 0.150), (-0.105, 0.150)], -0.06, 0.042, 0.006), 'nero', (0, 0, 1), 'q3')
    n.metti(tubo([(0, -0.035, 0.042), (0, -0.035, 0.058)], 0.026, 12), 'allum')
    n.metti(scatola((0, -0.035, 0.066), (0.016, 0.07, 0.016), 0.004, rz(35)), 'rosso')
    n.metti(scatola((0, 0.168, 0.03), (0.52, 0.022, 0.075), 0.006), 'nero')

    # pedaliera
    for s in (-1, 1):
        n.metti(scatola((s * 0.17, -0.205, 0.035), (0.095, 0.125, 0.018), 0.006, rx(-16)), 'allum')
        for k in ((-1, 0, 1) if LOD == 0 else ()):
            n.metti(scatola((s * 0.17, -0.205 + k * 0.035, 0.046 - k * 0.010), (0.085, 0.012, 0.008), 0.002, rx(-16)), 'gomma')
        n.metti(scatola((s * 0.17, -0.128, 0.014), (0.080, 0.028, 0.016), 0.004, rx(-16)), 'allum')
        n.metti(tubo([(s * 0.17, -0.23, 0.028), (s * 0.15, -0.29, -0.04), (s * 0.12, -0.285, -0.165)], 0.012, 8), 'nero')
        n.metti(tubo([(s * 0.17, -0.20, 0.02), (s * 0.21, -0.20, -0.17)], 0.008, 6), 'allum')
    n.metti(tubo([(-0.2, -0.285, -0.10), (0.2, -0.285, -0.10)], 0.012, 8), 'nero')

    # cuffia della cloche
    def giro(r, y, k=10 if LOD == 0 else 6):
        return [(r * math.cos(2 * math.pi * i / k), y, 0.47 + r * math.sin(2 * math.pi * i / k)) for i in range(k)]
    n.metti(anelli([giro(0.062, -0.315), giro(0.050, -0.300), giro(0.052, -0.292), giro(0.030, -0.278), giro(0.031, -0.270), giro(0.015, -0.255)]), 'tela')

    mensole(n)
    dietro(n, sezione)


def pomello(n, p, r, reg):
    n.metti(scatola(p, (r * 2, r * 2, r * 2), r * 0.85), reg) if LOD == 0 else n.metti(scatola(p, (r * 1.7,) * 3), reg)


def levetta(n, p, dx=0.0, reg='allum'):
    if LOD:
        return                                    # sul telefono restano quelle disegnate
    n.metti(tubo([p, (p[0] + dx, p[1] + 0.022, p[2] + 0.006)], 0.0036, 5), reg)


def ruota(n, c, asse, R, r, raggi, reg):
    c = V(*c)
    a = V(*asse).normalized()
    e1 = a.orthogonal().normalized()
    e2 = a.cross(e1)
    k = 12 if LOD == 0 else 8
    n.metti(tubo([c + (e1 * math.cos(2 * math.pi * i / k) + e2 * math.sin(2 * math.pi * i / k)) * R for i in range(k)], r, 6, chiuso=True), reg)
    for i in range(raggi):
        d = e1 * math.cos(2 * math.pi * i / raggi) + e2 * math.sin(2 * math.pi * i / raggi)
        n.metti(tubo([c, c + d * R], r * 0.55, 5), 'allum')
    n.metti(tubo([c - a * 0.012, c + a * 0.012], R * 0.17, 8), 'allum')


def mensole(n):
    for s in (-1, 1):
        # la mensola: un cassone con spessore che arriva fino alla fiancata, con le staffe sotto
        top = 0.040 if s < 0 else 0.015
        n.metti(scatola((s * 0.364, top - 0.022, 0.50), (0.124, 0.044, 0.76), 0.008), 'verde')
        for z in (0.18, 0.50, 0.84):
            n.metti(profilo([(s * 0.424, top - 0.15), (s * 0.424, top - 0.044), (s * 0.34, top - 0.044)], z - 0.008, z + 0.008), 'verde')

    # ---- sinistra: quadrante della manetta, passo e miscela, trim, flap, carrello
    n.metti(scatola((-0.345, 0.056, 0.575), (0.092, 0.034, 0.23), 0.010), 'nero')
    n.metti(scatola((-0.318, 0.074, 0.575), (0.010, 0.004, 0.19)), 'gomma')
    n.metti(scatola((-0.366, 0.0735, 0.575), (0.040, 0.002, 0.20)), 'nero')
    for x, reg in ((-0.352, 'giallo'), (-0.382, 'rosso')):
        n.metti(tubo([(x, 0.065, 0.62), (x, 0.138, 0.592)], 0.006, 6), 'allum')
        pomello(n, (x, 0.145, 0.589), 0.015, 'nero' if reg == 'giallo' else reg)
    ruota(n, (-0.318, -0.062, 0.745), (1, 0, 0), 0.078, 0.010, 4, 'nero')
    n.metti(tubo([(-0.43, -0.062, 0.745), (-0.32, -0.062, 0.745)], 0.012, 8), 'allum')
    ruota(n, (-0.355, 0.058, 0.755), (0, 1, 0), 0.032, 0.007, 3, 'nero')
    n.metti(tubo([(-0.355, 0.035, 0.755), (-0.355, 0.060, 0.755)], 0.008, 6), 'allum')
    n.metti(tubo([(-0.372, -0.02, 0.88), (-0.315, 0.06, 0.915)], 0.008, 6), 'allum')
    n.metti(scatola((-0.312, 0.066, 0.918), (0.05, 0.022, 0.032), 0.009), 'nero')
    n.metti(scatola((-0.362, 0.041, 0.33), (0.10, 0.002, 0.20)), 'nero', (0, 1, 0), 'q1')
    for i in range(4):
        levetta(n, (-0.39 + i * 0.022, 0.043, 0.40))
    n.metti(tubo([(-0.40, -0.135, 0.23), (-0.325, -0.09, 0.195)], 0.009, 8), 'allum')
    ruota(n, (-0.318, -0.086, 0.192), (0.85, 0.5, -0.3), 0.022, 0.008, 2, 'rosso')

    # ---- destra: interruttori, radio, ossigeno, manovella del tettuccio
    n.metti(scatola((0.362, 0.032, 0.31), (0.108, 0.030, 0.27), 0.006, rz(14)), 'nero', (-0.24, 0.97, 0), 'q0')
    for i in range(6 if LOD == 0 else 3):
        for x in (0.338, 0.385):
            levetta(n, (x, 0.047 + (x - 0.362) * 0.25, 0.215 + i * (0.037 if LOD == 0 else 0.074)), -0.005)
    n.metti(scatola((0.358, 0.048, 0.575), (0.095, 0.066, 0.165), 0.008), 'nero', (0, 1, 0), 'q1')
    for i in range(4):
        n.metti(tubo([(0.328, 0.080, 0.525 + i * 0.033), (0.328, 0.093, 0.525 + i * 0.033)], 0.0095, 8), 'rosso' if i == 0 else 'bianco')
    n.metti(scatola((0.362, 0.046, 0.775), (0.090, 0.060, 0.17), 0.008), 'nero', (0, 1, 0), 'q1')
    for z in (0.73, 0.82):
        n.metti(tubo([(0.350, 0.074, z), (0.350, 0.094, z)], 0.014, 8), 'nero')
        n.metti(scatola((0.350, 0.096, z), (0.004, 0.002, 0.022)), 'bianco')
    n.metti(tubo([(0.395, 0.165, 0.94), (0.345, 0.150, 0.94)], 0.042, 14), 'nero')
    n.metti(tubo([(0.347, 0.150, 0.94), (0.335, 0.147, 0.94)], 0.020, 10), 'allum')
    cavo = [(0.345, 0.125, 0.94), (0.34, 0.05, 0.955), (0.31, 0.06, 0.99), (0.30, 0.13, 1.03), (0.355, 0.17, 1.09)]
    n.metti(tubo(cavo, 0.013, 7), 'gomma')
    ruota(n, (0.335, 0.215, 0.30), (1, -0.15, 0), 0.046, 0.007, 3, 'allum')
    n.metti(tubo([(0.335, 0.215, 0.30), (0.40, 0.215, 0.30)], 0.014, 8), 'nero')
    n.metti(tubo([(0.328, 0.256, 0.315), (0.300, 0.258, 0.316)], 0.010, 7), 'rosso')
    # quadretti di strumenti alti sulle due fiancate, e la bombola sotto la mensola destra
    for s, z in ((1, 0.14), (-1, 0.12), (1, 0.52)):
        x = fianco(z, 0.15) - 0.028
        n.metti(scatola((s * x, 0.150, z), (0.040, 0.095, 0.115), 0.008), 'nero', (-s, 0, 0), 'q3')
    n.metti(tubo([(0.37, -0.165, 0.42), (0.37, -0.165, 0.44), (0.37, -0.165, 0.70), (0.37, -0.165, 0.72)], [0.022, 0.052, 0.052, 0.022], 12), 'giallo')
    for z in (0.47, 0.66):
        n.metti(tubo([(0.37, -0.165, z - 0.01), (0.37, -0.165, z + 0.01)], 0.056, 12), 'allum')


def dietro(n, sezione):
    # paratia dietro il sedile e, sopra, il ripiano della radio alla quota del dorso, sotto il tettuccio
    n.metti(profilo(sezione(1.23, 0.315), 1.222, 1.240), 'verde')
    n.metti(profilo([(-0.30, 0.30), (0.30, 0.30), (0.225, 0.505), (-0.225, 0.505)], 1.200, 1.214), 'verde')
    gr = [[(w * u, 0.508, z) for u in (-1, 0, 1)] for z, w in ((1.20, 0.23), (1.62, 0.23), (1.99, 0.17))]
    n.metti(lastra(gr, (0, -0.014, 0)), 'verde')
    # l'apparato radio con nervature e fasce, il dinamotore tondo, l'antenna e i cavi
    n.metti(scatola((-0.01, 0.570, 1.43), (0.25, 0.122, 0.22), 0.016), 'nero', (0, 0, -1), 'q2')
    for k in range(4 if LOD == 0 else 2):
        n.metti(scatola((-0.01, 0.634, 1.355 + k * (0.05 if LOD == 0 else 0.15)), (0.21, 0.008, 0.014), 0.002), 'allum')
    for x in (-0.10, 0.08):
        n.metti(scatola((x, 0.571, 1.43), (0.016, 0.130, 0.228), 0.003), 'allum')
    n.metti(tubo([(-0.10, 0.562, 1.65), (-0.07, 0.562, 1.65), (0.09, 0.562, 1.65), (0.12, 0.562, 1.65)], [0.028, 0.050, 0.050, 0.028], 12), 'allum')
    for x in ((-0.045, 0.065) if LOD == 0 else ()):
        n.metti(tubo([(x - 0.01, 0.562, 1.65), (x + 0.01, 0.562, 1.65)], 0.054, 12), 'nero')
    for x in ((-0.09, 0.03, 0.08) if LOD == 0 else ()):
        n.metti(tubo([(x, 0.56, 1.318), (x, 0.56, 1.294)], 0.018 if x < 0 else 0.013, 10), 'allum' if x < 0 else 'nero')
    for s in (-1, 1):
        n.metti(tubo([(s * 0.11, 0.62, 1.54), (s * 0.18, 0.52, 1.74), (s * 0.20, 0.515, 1.90)], 0.009, 6), 'gomma')


def cloche(n):
    n.metti(tubo([(0, -0.29, 0.47), (0, -0.155, 0.512), (0.004, -0.045, 0.555), (0.028, 0.008, 0.575), (0.041, 0.030, 0.577)], 0.014, 10), 'nero')
    n.metti(tubo([(0, -0.292, 0.47), (0, -0.25, 0.483)], 0.024, 10), 'allum')
    # impugnatura B-8: sezione ovale, scavi per le dita, grilletto e bottone
    ann = []
    k = 12 if LOD == 0 else 6
    for y, x, z, a, b in ((0.026, 0.040, 0.577, 0.017, 0.019), (0.045, 0.043, 0.578, 0.019, 0.022), (0.064, 0.045, 0.576, 0.016, 0.020),
                          (0.083, 0.047, 0.575, 0.019, 0.023), (0.102, 0.049, 0.573, 0.018, 0.022), (0.118, 0.050, 0.570, 0.024, 0.027),
                          (0.134, 0.050, 0.568, 0.018, 0.021)):
        ann.append([(x + a * math.cos(2 * math.pi * i / k), y, z + b * math.sin(2 * math.pi * i / k)) for i in range(k)])
    n.metti(anelli(ann), 'nero')
    n.metti(tubo([(0.050, 0.132, 0.568), (0.050, 0.143, 0.569)], 0.009, 8), 'rosso')
    n.metti(scatola((0.047, 0.094, 0.548), (0.010, 0.032, 0.010), 0.003, rx(-8)), 'allum')
    n.metti(scatola((0.034, 0.118, 0.580), (0.008, 0.012, 0.012), 0.003), 'allum')


def manetta(n):
    n.metti(tubo([(-0.322, 0.015, 0.572), (-0.314, 0.085, 0.568), (-0.300, 0.138, 0.566)], 0.010, 8), 'allum')
    n.metti(tubo([(-0.312, 0.141, 0.566), (-0.266, 0.141, 0.566)], 0.021, 12), 'nero')
    n.metti(tubo([(-0.268, 0.141, 0.566), (-0.259, 0.141, 0.566)], 0.018, 12), 'rosso')
    n.metti(tubo([(-0.318, 0.141, 0.566), (-0.312, 0.141, 0.566)], 0.024, 12), 'allum')


# ---------------------------------------------------------------- consegna
def ombra_ai_vertici(nodi):
    """ombra di contatto (morbida) nei colori ai vertici: profondità negli angoli senza dipingerla nelle immagini"""
    vv, ff = [], []
    for n in nodi:
        b = len(vv)
        vv += n.v
        ff += [[b + j for j in fa] for fa in n.f]
    albero = bvhtree.BVHTree.FromPolygons(vv, ff)
    caso = random.Random(7)
    dirs = []
    while len(dirs) < 48:
        d = Vector((caso.uniform(-1, 1), caso.uniform(-1, 1), caso.uniform(-1, 1)))
        if 0.1 < d.length <= 1:
            dirs.append(d.normalized())
    for n in nodi:
        memo, n.col = {}, []
        for fa in n.f:
            p = [n.v[j] for j in fa]
            c = sum(p, Vector()) / len(p)
            m = Vector((0, 0, 0))
            for k in range(len(p)):
                a, b = p[k], p[(k + 1) % len(p)]
                m += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
            m.normalize()
            col = []
            for j in fa:
                ch = (j, round(m.x), round(m.y), round(m.z))
                if ch not in memo:
                    o = n.v[j].lerp(c, 0.06) + m * 0.004
                    colpi = tot = 0.0
                    for d in dirs:
                        if d.dot(m) <= 0.15:
                            continue
                        tot += 1
                        h = albero.ray_cast(o, d, 0.14)
                        if h[0] is not None:
                            colpi += 1 - h[3] / 0.14 * 0.6
                    memo[ch] = 1.0 - 0.55 * (colpi / tot if tot else 0.0)
                col.append(memo[ch])
            n.col.append(col)


def scrivi(nodi, nome):
    mat = bpy.data.materials.new('interni')
    mat.use_nodes = True
    oggetti = []
    for n in nodi:
        me = bpy.data.meshes.new(n.nome)
        me.from_pydata([B(p - n.perno) for p in n.v], [], n.f)
        uv = me.uv_layers.new(name='UVMap')
        col = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
        i = 0
        for fi, poly in enumerate(me.polygons):
            for k, li in enumerate(poly.loop_indices):
                uv.data[li].uv = n.uv[fi][k]
                a = n.col[fi][k]
                col.data[li].color = (a, a, a, 1.0)
        me.materials.append(mat)
        for p in me.polygons:
            p.use_smooth = True
        me.set_sharp_from_angle(angle=math.radians(40))
        me.color_attributes.active_color = col
        o = bpy.data.objects.new(n.nome, me)
        o.location = B(n.perno)
        bpy.context.scene.collection.objects.link(o)
        oggetti.append(o)
    tri = sum(len(f) - 2 for n in nodi for f in n.f)
    os.makedirs(USCITA, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(USCITA, nome), export_format='GLB', export_yup=True, export_image_format='NONE',
                              export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_animations=False)
    for o in oggetti:
        bpy.data.objects.remove(o)
    bpy.data.materials.remove(mat)
    return tri


for LOD, suff, tetto in ((0, '', 8000), (1, '_telefono', 3000)):
    CASO.seed(1942)                                   # stesse UV sui pezzi uguali
    nodi = [Nodo('Sedile'), Nodo('Interni'), Nodo('Cloche', (0, -0.29, 0.47)), Nodo('Manetta', (-0.322, 0.015, 0.572))]
    sedile(nodi[0])
    interni(nodi[1])
    cloche(nodi[2])
    manetta(nodi[3])
    ombra_ai_vertici(nodi)
    t = scrivi(nodi, f'{AEREO}_interni{suff}.glb')
    print('TRI', suff or 'pieno', t, {n.nome: sum(len(f) - 2 for f in n.f) for n in nodi}, 'OK' if t <= tetto else 'TROPPI')

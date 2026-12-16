# Aurora Squadron: Pacific 1942 — la PORTAEREI giapponese (13/12, piano W5b, decisione D2: Meshy + rifinitura in Blender).
#
#   blender -b -P strumenti/prepara-portaerei.py -- originale-meshy.glb uscita.glb LIVELLO
#     LIVELLO: eroe (PC, solo trailer) | eroe-tel (telefono, solo trailer) | gioco
#
# Non fa parte della build. Dal modello di Meshy (1,7 milioni di triangoli, prua verso −x) tiene quello che gli riesce
# bene (scafo con lamiere e oblò, gallerie, piattaforme, sostegni del ponte, fumaiolo) e rifà per script quello che da
# vicino è impastato: il ponte di volo (un piano dritto: le doghe e le linee le disegna grafica/ponte.js), l'isola con
# la plancia e l'albero a tripode, gli alberi radio a traliccio, le mitragliere da 25 mm e i cannoni da 127 mm.
# Poi una maglia sola, UV nuove, colore (con l'ombra negli angoli) e normali cotti dal modello intero.
# Misure in metri: ponte a z = 0, prua −x, sinistra −y. Il galleggiamento del gioco è a −19,3 (copione.js, PONTE).
import bpy, bmesh, sys, math, os, random
from mathutils import Vector, Matrix

entrata, uscita, LIVELLO = sys.argv[sys.argv.index('--') + 1:][:3]
L = {'eroe': dict(scafo=46000, lato=4096, norm=2048, ricco=2, fondo=-23.5), 'eroe-tel': dict(scafo=17000, lato=2048, norm=1024, ricco=1, fondo=-23.5),
     'gioco': dict(scafo=6800, lato=1536, norm=512, ricco=0, fondo=-99)}[LIVELLO]
RICCO = L['ricco']
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=entrata)
s = bpy.context.scene; vl = bpy.context.view_layer
alto = next(o for o in s.objects if o.type == 'MESH')
me = alto.data; me.transform(alto.matrix_world); alto.parent = None; alto.matrix_world = Matrix.Identity(4); alto.name = 'alto'
xs = [v.co.x for v in me.vertices]; k = 250 / (max(xs) - min(xs)); cx = (max(xs) + min(xs)) / 2; zm = min(v.co.z for v in me.vertices)
PONTE_MESHY = 30.73                       # il ponte dal fondo, misurato (metri)
me.transform(Matrix.Translation((0, 0, -PONTE_MESHY)) @ Matrix.Scale(k, 4) @ Matrix.Translation((-cx, 0, -zm)))

# ---- il contorno del ponte (mezza larghezza a ogni x), misurato sul modello e reso uguale sui due lati ----
BORDO = [(-123.2, 9.4), (-115, 11.6), (-105, 12.9), (-95, 13.9), (-85, 14.6), (-75, 15.05), (-65, 15.3), (-50, 15.45), (20, 15.45), (55, 15.2), (70, 15.1), (78, 14.8), (86, 14.25), (95, 13.5), (105, 12.5), (115, 11.25), (123.4, 9.2)]
def mezzo(x):
    if x <= BORDO[0][0]: return BORDO[0][1]
    for (a, p), (b, q) in zip(BORDO, BORDO[1:]):
        if x <= b: return p + (q - p) * (x - a) / (b - a)
    return BORDO[-1][1]
# ---- le piattaforme (x, lato: −1 sinistra, +1 dritta, y del centro, raggio) e cosa ci sta sopra ----
VASCHE = [(-50.2, 15.6, 2.7, 1), (-32.3, 15.4, 2.9, 1), (-14.1, 15.2, 2.7, 1), (10.8, 16.4, 4.0, 1), (20.1, 14.9, 2.7, 1), (32.1, 15.1, 3.0, 1), (48.5, 14.4, 3.1, 1), (61.4, 13.9, 2.8, 1), (73.7, 13.6, 2.8, 1), (91.1, 12.7, 2.7, 1),
          (-50.2, 15.2, 2.7, -1), (-32.3, 15.0, 2.9, -1), (-14.1, 15.2, 2.7, -1), (-6.9, 16.0, 4.0, -1), (20.1, 14.9, 2.7, -1), (32.1, 15.1, 3.0, -1), (48.5, 14.4, 3.1, -1), (61.4, 13.9, 2.8, -1), (73.7, 13.6, 2.8, -1), (91.1, 12.7, 2.7, -1)]
GROSSI = {(10.8, 1), (-6.9, -1), (61.4, 1), (61.4, -1)}     # qui un cannone binato da 127 invece delle mitragliere

# ---- via dal modello di Meshy quello che si rifà ----
bm = bmesh.new(); bm.from_mesh(me)
via = []
for f in bm.faces:
    c = f.calc_center_median(); x, y, z = c; ay = abs(y); m = mezzo(x)
    fum = -16 < x < 1 and y > 11.2
    if z < L['fondo']: via.append(f); continue
    if z > -0.25 and not fum: via.append(f); continue
    if fum and -0.25 < z < 1.2 and y < 12.2: via.append(f); continue
    if z > -2.3 and ay > m + 0.25 and not (fum or x > 119 or x < -121): via.append(f); continue
    if ay > 22.3: via.append(f); continue
    if -4.35 < z < -1.8 and any(l * y > 0 and (x - vx) ** 2 + (ay - vy) ** 2 < (r + 0.3) ** 2 for vx, vy, r, l in VASCHE) and ay > 11.4: via.append(f)
bmesh.ops.delete(bm, geom=via, context='FACES')
# i pezzetti rimasti staccati (canne, gru tagliate)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.004)
visti = set()
for v0 in bm.verts:
    if v0 in visti: continue
    pila, isola = [v0], []
    visti.add(v0)
    while pila:
        v = pila.pop(); isola.append(v)
        for e in v.link_edges:
            w = e.other_vert(v)
            if w not in visti: visti.add(w); pila.append(w)
    if len(isola) < 12000:
        lo = [min(v.co[i] for v in isola) for i in range(3)]; hi = [max(v.co[i] for v in isola) for i in range(3)]
        if max(hi[i] - lo[i] for i in range(3)) < 4.5: 
            for v in isola: v.tag = True
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.tag], context='VERTS')
bm.to_mesh(me); bm.free()
print('INTERO', len(me.polygons))

# ---- i materiali dei pezzi nuovi: un colore con macchie e colature, cotto poi nell'atlante ----
def lineare(h): return [((int(h[i:i + 2], 16) / 255) / 12.92 if int(h[i:i + 2], 16) / 255 <= 0.04045 else ((int(h[i:i + 2], 16) / 255 + 0.055) / 1.055) ** 2.4) for i in (1, 3, 5)]
def materiale(nome, colore, sporco=0.18, scala=0.35):
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    co = nt.nodes.new('ShaderNodeNewGeometry'); mp = nt.nodes.new('ShaderNodeVectorMath'); mp.operation = 'MULTIPLY'; mp.inputs[1].default_value = (1, 1, 0.25)
    no = nt.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value = scala * 3; no.inputs['Detail'].default_value = 8
    rp = nt.nodes.new('ShaderNodeValToRGB'); c = lineare(colore)
    rp.color_ramp.elements[0].position = 0.3; rp.color_ramp.elements[1].position = 0.7
    rp.color_ramp.elements[0].color = [v * (1 - sporco) for v in c] + [1]; rp.color_ramp.elements[1].color = [min(1, v * (1 + sporco)) for v in c] + [1]
    nt.links.new(co.outputs['Position'], mp.inputs[0]); nt.links.new(mp.outputs[0], no.inputs['Vector'])
    nt.links.new(no.outputs['Fac' if 'Fac' in no.outputs else 0], rp.inputs[0]); nt.links.new(rp.outputs[0], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = 0.85
    return m
MAT = [materiale('grigio', '#6a7075', 0.26), materiale('scuro', '#3b3f43'), materiale('vetro', '#1b2327', 0.3), materiale('legno', '#8c7456', 0.12), materiale('tela', '#948a6e', 0.2),
       materiale('bianco', '#c9cbc6', 0.06), materiale('metallo', '#4a4e52', 0.25)]
GRIGIO, SCURO, VETRO, LEGNO, TELA, BIANCO, METALLO = range(7)

P = bmesh.new()
def pezzo(verts, facce, mat):
    vv = [P.verts.new(v) for v in verts]
    for f in facce:
        try: q = P.faces.new([vv[i] for i in f]); q.material_index = mat
        except ValueError: pass
def scatola(x0, x1, y0, y1, z0, z1, mat=GRIGIO, giu=False):
    v = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
    f = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)] + ([(3, 2, 1, 0)] if giu else [])
    pezzo(v, f, mat)
def tubo(a, b, r0, r1=None, n=6, mat=GRIGIO, tappi=True):
    a, b = Vector(a), Vector(b); r1 = r0 if r1 is None else r1; d = (b - a).normalized()
    u = d.orthogonal().normalized(); w = d.cross(u)
    v = [tuple(a + (u * math.cos(t) + w * math.sin(t)) * r0) for t in [2 * math.pi * i / n for i in range(n)]] + [tuple(b + (u * math.cos(t) + w * math.sin(t)) * r1) for t in [2 * math.pi * i / n for i in range(n)]]
    pezzo(v, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + ([tuple(range(n))[::-1], tuple(range(n, 2 * n))] if tappi else []), mat)
def solido(pianta, z0, z1, mat=GRIGIO, tetto=True, svaso=1.0, sotto=False):
    """una pianta (x, y) alzata da z0 a z1"""
    n = len(pianta); mx = sum(p[0] for p in pianta) / n; my = sum(p[1] for p in pianta) / n
    v = [(x, y, z0) for x, y in pianta] + [(mx + (x - mx) * svaso, my + (y - my) * svaso, z1) for x, y in pianta]
    pezzo(v, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + ([tuple(range(n, 2 * n))] if tetto else []) + ([tuple(range(n))[::-1]] if sotto else []), mat)
def parapetto(pianta, z0, h, sp=0.12, mat=GRIGIO):
    n = len(pianta); mx = sum(p[0] for p in pianta) / n; my = sum(p[1] for p in pianta) / n
    def dentro(p):
        d = Vector((p[0] - mx, p[1] - my)); l = d.length; return (mx + d.x * (l - sp) / l, my + d.y * (l - sp) / l)
    q = [dentro(p) for p in pianta]
    v = [(x, y, z0) for x, y in pianta] + [(x, y, z0 + h) for x, y in pianta] + [(x, y, z0 + h) for x, y in q] + [(x, y, z0) for x, y in q]
    f = []
    for i in range(n):
        j = (i + 1) % n; f += [(i, j, n + j, n + i), (n + i, n + j, 2 * n + j, 2 * n + i), (2 * n + i, 2 * n + j, 3 * n + j, 3 * n + i)]
    pezzo(v, f, mat)
def ovale(x0, x1, y0, y1, n=12, avanti=True):
    """pianta con la prua (verso −x) tonda e la poppa dritta, in senso antiorario"""
    r = (y1 - y0) / 2; my = (y0 + y1) / 2
    return [(x1, y0), (x1, y1)] + [(x0 + r - r * math.sin(t), my + r * math.cos(t)) for t in [math.pi * i / n for i in range(n + 1)]]

# ---- il ponte di volo: un piano dritto col suo spessore ----
passi = [BORDO[0][0]] + [x for x in range(-118, 121, 12 if RICCO else 20)] + [BORDO[-1][0]]
SOPRA, SPESSO = 0.0, 0.55
sx = [(x, -mezzo(x) - 0.12) for x in passi]; dx = [(x, mezzo(x) + 0.12) for x in passi]
n = len(passi)
pezzo([(x, y, SOPRA) for x, y in sx] + [(x, y, SOPRA) for x, y in dx], [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], LEGNO)
pezzo([(x, y, SOPRA) for x, y in sx] + [(x, y, SOPRA - SPESSO) for x, y in sx], [(n + i, n + i + 1, i + 1, i) for i in range(n - 1)], GRIGIO)
pezzo([(x, y, SOPRA) for x, y in dx] + [(x, y, SOPRA - SPESSO) for x, y in dx], [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], GRIGIO)
for (xx, v) in ((passi[0], 1), (passi[-1], -1)):       # i due capi scendono tondi (lo scivolo di poppa e la prua)
    m = mezzo(xx) + 0.12; R = 1.1
    pr = [(xx - v * R * math.sin(t), -R + R * math.cos(t)) for t in (0, 0.5, 1.0, 1.45)]
    vv = [(px, -m, pz) for px, pz in pr] + [(px, m, pz) for px, pz in pr]
    ff = [(i, i + 1, 4 + i + 1, 4 + i) for i in range(3)]
    pezzo(vv, ff if v < 0 else [f[::-1] for f in ff], LEGNO)
# la cunetta lungo i bordi
if RICCO:
    for lato in (sx, dx):
        g = 1 if lato is dx else -1
        for (xa, ya), (xb, yb) in zip(lato, lato[1:]): tubo((xa, ya + 0.1 * g, 0.06), (xb, yb + 0.1 * g, 0.06), 0.1, n=4, mat=METALLO, tappi=False)
    # cavi d'arresto (nove, tre a prua del centro e sei a poppa) sui loro ritti, e la barriera
    for x in (12, 24, 36, 48, 60, 72, 84, 93, 102):
        m = mezzo(x) - 0.7
        tubo((x, -m, 0.16), (x, m, 0.16), 0.035 if RICCO > 1 else 0.045, n=3, mat=SCURO, tappi=False)
        for g in (-1, 1): scatola(x - 0.35, x + 0.35, g * m - 0.3, g * m + 0.3, 0, 0.28, METALLO)
# il fumaiolo di Meshy resta; un collare dove entra nel ponte
solido([(-7.4 + 6.2 * math.cos(t), 15.5 + 3.5 * math.sin(t)) for t in [2 * math.pi * i / 20 for i in range(20)]], -0.5, 0.35, METALLO)

# ---- l'isola (a sinistra): tre piani, plancia con le finestre, telemetro, tripode ----
Y0, Y1 = -19.3, -13.3
base = ovale(-4.5, 17.5, Y0, Y1); solido(base, -2.6, 3.0)
solido(ovale(-3.2, 11.5, Y0 + 0.35, Y1 - 0.35), 3.0, 5.7)
pl = ovale(-2.4, 7.0, Y0 + 0.5, Y1 - 0.5)
solido(pl, 5.7, 6.65); solido([(x, y) for x, y in pl], 6.65, 7.75, VETRO, tetto=False); solido(ovale(-2.6, 7.2, Y0 + 0.35, Y1 - 0.35), 7.75, 8.0, sotto=True)
nf = len(pl)                                         # i montanti delle finestre
for i in range(nf):
    (xa, ya), (xb, yb) = pl[i], pl[(i + 1) % nf]; q = max(1, int(math.hypot(xb - xa, yb - ya) / (1.05 if RICCO else 2.4)))
    for j in range(q):
        t = j / q; x, y = xa + (xb - xa) * t, ya + (yb - ya) * t; tubo((x, y, 6.6), (x, y, 7.8), 0.07, n=4, tappi=False)
parapetto(ovale(-2.6, 7.2, Y0 + 0.35, Y1 - 0.35), 8.0, 1.15)
parapetto(base, 3.0, 1.0) if RICCO else None
# dentro la controplancia: bussola, binocoli, tenda
if RICCO:
    for x, y in ((-0.6, -16.3), (1.6, -17.6), (1.6, -15), (4.8, -17.8), (4.8, -14.8)): tubo((x, y, 8), (x, y, 9.4), 0.16, 0.12, 6, SCURO); tubo((x - 0.45, y, 9.5), (x + 0.35, y, 9.65), 0.13, n=5, mat=SCURO)
# il telemetro da 4,5 m sulla sua torretta
tubo((8.9, -16.3, 5.7), (8.9, -16.3, 9.2), 1.1, 0.95, 10 if RICCO else 6); tubo((8.9, -16.3, 9.2), (8.9, -16.3, 10.4), 1.35, 1.2, 10 if RICCO else 6, METALLO); tubo((8.9, -18.7, 9.85), (8.9, -13.9, 9.85), 0.3, n=8 if RICCO else 5, mat=METALLO)
# porte, oblò, scalette
if RICCO:
    for y, g in ((Y0, -1), (Y1, 1)):
        for x in (0.5, 5.5, 10.5, 15): scatola(x - 0.42, x + 0.42, y - 0.06 if g < 0 else y - 0.02, y + 0.02 if g < 0 else y + 0.06, 0.25, 2.2, SCURO, True)
        for x in (-1.2, 2.2, 3.6, 7.2, 8.8, 12.4, 13.6): tubo((x, y - 0.03, 1.9), (x, y + 0.03, 1.9), 0.22, n=8, mat=VETRO)
        yy = y - g * 0.35
        for x in (0, 2, 4, 6, 8, 10): tubo((x, yy - 0.03, 4.7), (x, yy + 0.03, 4.7), 0.2, n=8, mat=VETRO)
    for i in range(9): scatola(17.5, 17.8, -17.2, -16.5, 0.3 + i * 0.32, 0.36 + i * 0.32, METALLO, True)
# i paraschegge di amache arrotolate attorno alla plancia e alla base (come l'Akagi a Midway)
def amache(pianta, z0, z1, passo):
    m = len(pianta)
    for i in range(m):
        (xa, ya), (xb, yb) = pianta[i], pianta[(i + 1) % m]; d = math.hypot(xb - xa, yb - ya); q = max(1, round(d / passo)); nx, ny = (yb - ya) / d, -(xb - xa) / d
        for j in range(q):
            t = (j + 0.5) / q; x, y = xa + (xb - xa) * t + nx * 0.16, ya + (yb - ya) * t + ny * 0.16
            tubo((x, y, z0), (x, y, z1), passo * 0.47, n=5, mat=TELA)
if RICCO: amache(pl, 5.75, 6.6, 0.42 if RICCO > 1 else 0.62); amache(ovale(-2.6, 7.2, Y0 + 0.35, Y1 - 0.35), 8.15, 9.1, 0.42 if RICCO > 1 else 0.7)
else: solido(ovale(-2.75, 7.35, Y0 + 0.2, Y1 - 0.2), 8.1, 9.1, TELA, tetto=False)
# il tripode con coffa, proiettori, pennone, antenne
A0 = Vector((12.6, -16.3, 3.0)); C0 = Vector((11.8, -16.3, 14.6)); ng = 8 if RICCO else 5
tubo(A0, (11.6, -16.3, 18.5), 0.34, 0.2, ng); tubo((16.4, -18.3, 3), C0, 0.24, 0.18, ng); tubo((16.4, -14.3, 3), C0, 0.24, 0.18, ng)
tubo((11.6, -16.3, 18.5), (11.5, -16.3, 23.5), 0.11, 0.05, 5)
solido([(12 + 1.7 * math.cos(t), -16.3 + 1.9 * math.sin(t)) for t in [2 * math.pi * i / 12 for i in range(12)]], 10.6, 10.8, sotto=True); parapetto([(12 + 1.7 * math.cos(t), -16.3 + 1.9 * math.sin(t)) for t in [2 * math.pi * i / 12 for i in range(12)]], 10.8, 0.9)
solido([(11.8 + 1.15 * math.cos(t), -16.3 + 1.15 * math.sin(t)) for t in [2 * math.pi * i / 10 for i in range(10)]], 14.4, 15.6, sotto=True)
tubo((11.7, -21, 16.6), (11.7, -11.6, 16.6), 0.1, n=5)
if RICCO:
    for g in (-1, 1): tubo((11.7, -16.3 + g * 4.6, 16.6), (11.7, -16.3, 18.4), 0.03, n=3, mat=SCURO, tappi=False); tubo((11.7, -16.3 + g * 3.4, 16.6), (9.5, -16.3 + g * 1.5, 8.9), 0.025, n=3, mat=SCURO, tappi=False)
    for y in (-18.9, -13.7): tubo((14.2, y, 4), (14.2, y, 5.1), 0.35, n=6); tubo((13.6, y, 5.75), (14.7, y, 5.95), 0.62, n=10, mat=METALLO); tubo((13.55, y, 5.74), (13.6, y, 5.75), 0.52, n=10, mat=BIANCO)
    for a, b in (((16.4, -18.3, 3), (16.4, -14.3, 3)),): tubo(Vector(a).lerp(C0, 0.45), Vector(b).lerp(C0, 0.45), 0.1, n=4); tubo(Vector(a).lerp(C0, 0.72), Vector(b).lerp(C0, 0.72), 0.08, n=4)

# ---- gli alberi radio a traliccio ----
def traliccio(x, y, h):
    b, c = 0.75, 0.16
    ang = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; z0 = -1.4
    if not RICCO: tubo((x, y, z0), (x, y, h), 0.3, 0.08, 4); tubo((x, y - 1.6, h * 0.82), (x, y + 1.6, h * 0.82), 0.07, n=3); return
    hh = h * 0.62
    q = lambda i, t: (x + ang[i][0] * (b + (c - b) * t), y + ang[i][1] * (b + (c - b) * t), z0 + (hh - z0) * t)
    for i in range(4): tubo(q(i, 0), q(i, 1), 0.085, 0.06, 4, tappi=False)
    N = 7 if RICCO > 1 else 5
    for j in range(N):
        t0, t1 = j / N, (j + 1) / N
        for i in range(4): tubo(q(i, t0), q((i + 1) % 4, t1), 0.04, n=3, tappi=False)
    tubo((x, y, hh - 0.3), (x, y, h), 0.13, 0.05, 5); tubo((x, y - 1.8, h * 0.84), (x, y + 1.8, h * 0.84), 0.06, n=4)
for x in (-70.6, -44.5, 41, 67):
    for g in (-1, 1): traliccio(x, g * (mezzo(x) + 1.25), 12.5)

# ---- l'artiglieria ----
def mitragliera(x, y, g, z0=-4.75):
    """una trinata da 25 mm che guarda fuori bordo (g) e in su"""
    n = 8 if RICCO > 1 else 5
    tubo((x, y, z0), (x, y, z0 + 0.55), 0.95, 0.8, n, METALLO); tubo((x, y, z0 + 0.55), (x, y, z0 + 1.3), 0.35, 0.3, 5, METALLO)
    d = Vector((0, g * math.cos(0.85), math.sin(0.85)))
    for i in ((-1, 0, 1) if RICCO else (0,)):
        o = Vector((x + i * 0.34, y - g * 0.2, z0 + 1.45)); tubo(o - d * 0.5, o + d * 0.55, 0.13, n=5 if RICCO > 1 else 4, mat=SCURO); tubo(o + d * 0.5, o + d * 2.0, 0.055, 0.04, 4 if RICCO > 1 else 3, SCURO)
    if RICCO:
        for e in (-0.85, 0.85): scatola(x + e - 0.2, x + e + 0.2, y - g * 0.5 - 0.2, y - g * 0.5 + 0.2, z0 + 0.8, z0 + 1.25, SCURO, True)
def cannone(x, y, g, z0=-4.8):
    """un binato da 127 mm a 40 gradi"""
    n = 12 if RICCO > 1 else 7
    tubo((x, y, z0), (x, y, z0 + 0.9), 1.5, 1.4, n, METALLO)
    scatola(x - 1.15, x + 1.15, y - 0.95, y + 0.75, z0 + 0.9, z0 + 2.3, GRIGIO)
    d = Vector((0, g * math.cos(0.7), math.sin(0.7)))
    for i in (-0.45, 0.45): o = Vector((x + i, y + g * 0.2, z0 + 1.8)); tubo(o, o + d * 2.2, 0.22, 0.19, 6 if RICCO else 4, METALLO); tubo(o + d * 2.2, o + d * 5.0, 0.15, 0.11, 6 if RICCO else 4, SCURO)
for vx, vy, r, l in VASCHE: (cannone if (vx, l) in GROSSI else mitragliera)(vx, l * (vy + 0.55), l)

bmesh.ops.recalc_face_normals(P, faces=P.faces)
pm = bpy.data.meshes.new('pezzi'); P.to_mesh(pm); P.free()
pezzi = bpy.data.objects.new('pezzi', pm); s.collection.objects.link(pezzi)
for m in MAT: pm.materials.append(m)
# il piano del ponte deve guardare in su
for p in pm.polygons:
    if p.material_index == LEGNO and abs(p.normal.z) > 0.9 and p.normal.z < 0: p.flip()
print('PEZZI', sum(len(p.vertices) - 2 for p in pm.polygons))

# ---- lo scafo leggero ----
# Per il PC basta ridurre la maglia di Meshy. A 17.000 e 6.800 triangoli la riduzione straccia lo scafo (li spende tutti
# nelle gallerie): lì lo scafo si ricostruisce liscio, sezione per sezione, misurandolo con dei raggi sul modello intero,
# e i dettagli (lamiere, oblò, ruggine) arrivano dalla cottura
def riduci():
    o = alto.copy(); o.data = alto.data.copy(); s.collection.objects.link(o)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); vl.objects.active = o
    for giro in range(7):
        n = sum(len(p.vertices) - 2 for p in o.data.polygons)
        if n <= L['scafo'] * 1.05: break
        d = o.modifiers.new('r', 'DECIMATE'); d.ratio = max(L['scafo'] / n, 0.12); d.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=d.name)
    return o
def ricostruisci():
    global P
    from mathutils.bvhtree import BVHTree
    P = bmesh.new(); T = BVHTree.FromPolygons([v.co[:] for v in me.vertices], [tuple(p.vertices) for p in me.polygons])
    def mediana(l): l = sorted(l); return l[len(l) // 2] if l else None
    def largo(x, z):
        if -17 < x < 19 and z > -18.5: u = (x + 17) / 36; return largo(-17, z) * (1 - u) + largo(19, z) * u   # lì ci sono fumaiolo e isola
        l = []
        for g in (-1, 1):
            for e in (-0.9, -0.3, 0.3, 0.9):
                h = T.ray_cast(Vector((x + e, g * 40, z)), Vector((0, -g, 0)))[0]
                if h: l.append(abs(h.y))
        return mediana(l) or 0.3
    def capo(z, v):
        l = [h.x for y in (-0.5, 0, 0.5) for h in [T.ray_cast(Vector((v * 200, y, z)), Vector((-v, 0, 0)))[0]] if h]
        return mediana(l) if l else v * 100
    def cima(x): return -8.3 + 3.1 * max(0, (-x - 55) / 70) ** 1.6 + 0.9 * max(0, (x - 80) / 45) ** 1.5    # l'insellatura del ponte di coperta
    quote = [0, -1.6, -5, -8, -11.2] + ([-15.2] if RICCO else [-14.5, -18, -22.2])      # sotto la coperta (la prima segue l'insellatura)
    if RICCO: quote = [0, -0.9, -2.6, -4.6, -6.8, -9, -11.2, -13.2, -15.1]
    NS = 46 if RICCO else 26
    righe = []
    for q in quote:
        zc = cima(0) + q; xa, xb = capo(min(zc, -8.6), -1), capo(min(zc, -8.6), 1); r = []
        for i in range(NS + 1):
            u = i / NS; u = 0.5 - 0.5 * math.cos(math.pi * u) if True else u      # sezioni più fitte ai due capi
            x = xa + 0.25 + (xb - xa - 0.5) * u; z = cima(x) + q * (1 - 0.0) if q > -9 else cima(x) * max(0, 1 + (q + 9) / 6) + cima(0) * min(1, -(q + 9) / 6) + q
            w = largo(x, z - 0.15) if 0 < i < NS else 0.35
            r.append((x, w, z))
        righe.append(r)
    m = NS + 1
    for g in (-1, 1):
        v = [(x, g * w, z) for r in righe for x, w, z in r]; f = []
        for j in range(len(righe) - 1):
            for i in range(NS): a, b, c, d = j * m + i, j * m + i + 1, (j + 1) * m + i + 1, (j + 1) * m + i; f.append((a, b, c, d) if g > 0 else (d, c, b, a))
        pezzo(v, f, 0)
    top, bas = righe[0], righe[-1]
    pezzo([(x, -w, z) for x, w, z in top] + [(x, w, z) for x, w, z in top], [(i, i + 1, m + i + 1, m + i) for i in range(NS)], 0)       # la coperta
    if not RICCO: pezzo([(x, -w, z) for x, w, z in bas] + [(x, w, z) for x, w, z in bas], [(m + i, m + i + 1, i + 1, i) for i in range(NS)], 0)
    # gli hangar sotto il ponte, e il sotto del ponte
    xs2 = [-92 + 187 * i / (10 if RICCO else 6) for i in range((10 if RICCO else 6) + 1)]; nx = len(xs2)
    for g in (-1, 1): pezzo([(x, g * min(10.2, mezzo(x) - 2.5), cima(x) - 0.2) for x in xs2] + [(x, g * min(10.2, mezzo(x) - 2.5), -1.2) for x in xs2], [((i, i + 1, nx + i + 1, nx + i) if g > 0 else (nx + i, nx + i + 1, i + 1, i)) for i in range(nx - 1)], 0)
    for x in (xs2[0], xs2[-1]): e = min(10.2, mezzo(x) - 2.5); pezzo([(x, -e, cima(x) - 0.2), (x, e, cima(x) - 0.2), (x, e, -1.2), (x, -e, -1.2)], [(0, 1, 2, 3)], 0)
    nn = len(passi)
    pezzo([(x, -mezzo(x), -0.5) for x in passi] + [(x, -mezzo(x) + 1.6, -1.5) for x in passi] + [(x, mezzo(x) - 1.6, -1.5) for x in passi] + [(x, mezzo(x), -0.5) for x in passi],
        [(j * nn + i, j * nn + i + 1, (j + 1) * nn + i + 1, (j + 1) * nn + i) for j in range(3) for i in range(nn - 1)], 0)
    # piattaforme, mensole, sostegni
    nv = 12 if RICCO else 8
    for vx, vy, r, l in VASCHE:
        c = [(vx + r * math.cos(a), l * vy + r * math.sin(a)) for a in [2 * math.pi * i / nv for i in range(nv)]]
        solido(c, -6.1, -4.5, 0, tetto=False, svaso=1.0); solido([(vx + (x - vx) * 0.55, l * vy + (y - l * vy) * 0.55) for x, y in c], -7.1, -6.1, 0, svaso=1.8, tetto=False, sotto=True)
        pezzo([(x, y, -4.85) for x, y in c], [tuple(range(nv))], 0)
        if RICCO: scatola(vx - 0.5, vx + 0.5, *sorted((l * 9.5, l * (vy - 0.5))), -8.8, -6.6, 0, True)
    for x in (-118.5, -111.5, -104, -96, 99, 106, 113.5, 118):
        for g in (-1, 1): y = g * (mezzo(x) - 2.6); tubo((x - (1.2 if x < 0 else -0.8), min(abs(y), largo(x, cima(x) - 0.6) - 0.5) * g, cima(x) - 0.3), (x, y, -1.2), 0.42, n=4, mat=0, tappi=False)
    # il fumaiolo: esce dal fianco, piega e sale
    via_ = [((4.2, 12.6, -13.8), 4.0, 2.2), ((1.6, 14.4, -9.8), 4.8, 2.8), ((-2.6, 15.4, -5.6), 5.3, 3.0), ((-6.4, 15.6, -2.2), 5.5, 2.95), ((-7.4, 15.6, 0.4), 5.45, 2.9), ((-7.4, 15.6, 8.0), 5.45, 2.9)]
    na = 18 if RICCO else 10; pv = []
    for i, (c, rx, ry) in enumerate(via_):
        c = Vector(c); q = Vector(via_[min(i + 1, 5)][0]) - Vector(via_[max(i - 1, 0)][0]); q.normalize()
        ax = Vector((0, 1, 0)).cross(q).normalized(); ay_ = q.cross(ax).normalized()
        pv += [tuple(c + ax * rx * math.cos(a) + ay_ * ry * math.sin(a)) for a in [2 * math.pi * i2 / na for i2 in range(na)]]
    pv += [(-7.4 + 4.9 * math.cos(a), 15.6 + 2.4 * math.sin(a), 8.0) for a in [2 * math.pi * i2 / na for i2 in range(na)]] + [(-7.4 + 4.9 * math.cos(a), 15.6 + 2.4 * math.sin(a), 5.2) for a in [2 * math.pi * i2 / na for i2 in range(na)]]
    pezzo(pv, [(j * na + i, j * na + (i + 1) % na, (j + 1) * na + (i + 1) % na, (j + 1) * na + i) for j in range(7) for i in range(na)] + [tuple(7 * na + i for i in range(na))], 0)
    # lo sbalzo che regge l'isola
    sb = ovale(-6, 18.5, -19.4, -11, 10 if RICCO else 6); nb = len(sb)
    pezzo([(x, y, -2.4) for x, y in sb] + [(x, y, -6.5) for x, y in sb] + [(2 + (x - 2) * 0.72, -14.6 + (y + 15) * 0.5, -15.5) for x, y in sb], [((j + 1) * nb + i, (j + 1) * nb + (i + 1) % nb, j * nb + (i + 1) % nb, j * nb + i) for j in range(2) for i in range(nb)], 0)
    bmesh.ops.recalc_face_normals(P, faces=P.faces)
    bm2 = bpy.data.meshes.new('scafo'); P.to_mesh(bm2); P.free(); o = bpy.data.objects.new('nave', bm2); s.collection.objects.link(o)
    return o
RIFATTO = LIVELLO != 'eroe'
basso = ricostruisci() if RIFATTO else riduci()
basso.name = 'nave'
print('SCAFO', sum(len(p.vertices) - 2 for p in basso.data.polygons))
for o in (basso, pezzi):
    for p in o.data.polygons: p.use_smooth = o is basso and not RIFATTO
    while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name='UVMap')
bpy.ops.object.select_all(action='DESELECT'); basso.select_set(True); pezzi.select_set(True); vl.objects.active = basso
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(72), island_margin=0.0006, area_weight=0.4)
bpy.ops.object.mode_set(mode='OBJECT')
# il piano del ponte lo disegna grafica/ponte.js: nell'atlante gli basta un francobollo
u = pm.uv_layers.active.data
for p in pm.polygons:
    if p.material_index == LEGNO:
        for li in p.loop_indices: u[li].uv = u[li].uv * 0.12
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.pack_islands(margin=0.0006, rotate=True); bpy.ops.object.mode_set(mode='OBJECT')

# ---- la cottura ----
s.render.engine = 'CYCLES'; s.cycles.samples = 12
try:
    pr = bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type = 'METAL'; pr.get_devices()
    for d in pr.devices: d.use = True
    s.cycles.device = 'GPU'
except Exception as e: print('senza scheda grafica:', e)
for m in alto.data.materials:
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    for li in list(b.inputs['Metallic'].links): m.node_tree.links.remove(li)
    b.inputs['Metallic'].default_value = 0
def immagine(nome, lato, dati): im = bpy.data.images.new(nome, lato, lato, alpha=False); im.colorspace_settings.name = 'Non-Color' if dati else 'sRGB'; return im
col, nor, amb = immagine('colore', L['lato'], False), immagine('normali', L['norm'], True), immagine('ombra', L['lato'] // 2, True)
ms = bpy.data.materials.new('Nave'); ms.use_nodes = True; nt = ms.node_tree; tn = nt.nodes.new('ShaderNodeTexImage')
basso.data.materials.clear(); basso.data.materials.append(ms)
for p in basso.data.polygons: p.material_index = 0
per_pezzi = []
for m in MAT: t = m.node_tree.nodes.new('ShaderNodeTexImage'); per_pezzi.append((m.node_tree, t))
b = s.render.bake; b.margin = 4; b.use_pass_direct = b.use_pass_indirect = False; b.use_pass_color = True
def verso(im):
    for nodi, t in [(nt, tn)] + per_pezzi:
        t.image = im
        for n in nodi.nodes: n.select = False
        t.select = True; nodi.nodes.active = t
def cuoci(tipo, im, ogg, da=None, pulisci=False):
    verso(im); bpy.ops.object.select_all(action='DESELECT'); ogg.select_set(True)
    if da: da.select_set(True)
    vl.objects.active = ogg; b.use_selected_to_active = bool(da); b.cage_extrusion = 1.1 if RIFATTO else 0.22; b.max_ray_distance = 2.4 if RIFATTO else 0.6; b.use_clear = pulisci
    bpy.ops.object.bake(type=tipo)
alto.hide_render = False
if RIFATTO:
    # dove il raggio non trova il modello intero (pezzi ricostruiti in un altro posto) resta il grigio della nave
    b2 = lambda: next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    sotto, visto = immagine('sotto', L['lato'], False), immagine('visto', L['lato'], True)
    basso.data.materials.clear(); basso.data.materials.append(MAT[GRIGIO]); cuoci('DIFFUSE', sotto, basso, None, True)
    basso.data.materials.clear(); basso.data.materials.append(ms)
    cuoci('DIFFUSE', col, basso, alto, True); cuoci('NORMAL', nor, basso, alto, True)
    bianchi = bpy.data.materials.new('bianchi'); bianchi.use_nodes = True; bn = bianchi.node_tree; em = bn.nodes.new('ShaderNodeEmission')
    bn.links.new(em.outputs[0], next(n for n in bn.nodes if n.type == 'OUTPUT_MATERIAL').inputs[0])
    tenuti = list(alto.data.materials); alto.data.materials.clear(); alto.data.materials.append(bianchi); ind = [0] * len(alto.data.polygons); alto.data.polygons.foreach_set('material_index', ind)
    cuoci('EMIT', visto, basso, alto, True)
    import numpy as np
    def leggi(im): a = np.empty(im.size[0] * im.size[1] * 4, np.float32); im.pixels.foreach_get(a); return a.reshape(im.size[1], im.size[0], 4)
    C, S, V = leggi(col), leggi(sotto), leggi(visto)
    f = np.clip(V[:, :, :1], 0, 1); C[:, :, :3] = C[:, :, :3] * f + S[:, :, :3] * (1 - f); col.pixels.foreach_set(C.ravel()); col.update()
    N, r = leggi(nor), L['lato'] // L['norm']; f = f[::r, ::r]; N[:, :, :3] = N[:, :, :3] * f + np.array([0.5, 0.5, 1]) * (1 - f); nor.pixels.foreach_set(N.ravel()); nor.update()
else: cuoci('DIFFUSE', col, basso, alto, True); cuoci('NORMAL', nor, basso, alto, True)
cuoci('DIFFUSE', col, pezzi); cuoci('NORMAL', nor, pezzi)
alto.hide_render = True; s.cycles.samples = 48
w = bpy.data.worlds.new('w'); s.world = w; w.light_settings.distance = 7
cuoci('AO', amb, basso, None, True); cuoci('AO', amb, pezzi)
# il colore finale: l'ombra negli angoli dentro il colore; sotto il galleggiamento niente rosso storto (non si vede)
import numpy as np
A = np.empty(L['lato'] ** 2 * 4, np.float32); col.pixels.foreach_get(A); A = A.reshape(L['lato'], L['lato'], 4)
O = np.empty((L['lato'] // 2) ** 2 * 4, np.float32); amb.pixels.foreach_get(O); O = O.reshape(L['lato'] // 2, -1, 4)[:, :, 0].repeat(2, 0).repeat(2, 1)
A[:, :, :3] *= (0.42 + 0.58 * np.clip(O, 0, 1))[:, :, None]
col.pixels.foreach_set(A.ravel()); col.update()

# ---- una maglia sola, un materiale solo ----
for p in pm.polygons: p.material_index = 0
pm.materials.clear(); pm.materials.append(ms)
bpy.data.objects.remove(alto)
bpy.ops.object.select_all(action='DESELECT'); pezzi.select_set(True); basso.select_set(True); vl.objects.active = basso; bpy.ops.object.join()
for n in list(nt.nodes):
    if n.type == 'TEX_IMAGE': nt.nodes.remove(n)
bs = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); bs.inputs['Roughness'].default_value = 0.85
tc = nt.nodes.new('ShaderNodeTexImage'); tc.image = col; nt.links.new(tc.outputs[0], bs.inputs['Base Color'])
tx = nt.nodes.new('ShaderNodeTexImage'); tx.image = nor; nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tx.outputs[0], nm.inputs['Color']); nt.links.new(nm.outputs[0], bs.inputs['Normal'])
col.pack(); nor.pack()
zmin = min(v.co.z for v in basso.data.vertices)
bpy.ops.export_scene.gltf(filepath=uscita, export_format='GLB', use_selection=True, export_yup=True, export_animations=False, export_image_format='JPEG', export_jpeg_quality=82)
print('SCRITTO', LIVELLO, sum(len(p.vertices) - 2 for p in basso.data.polygons), 'triangoli', os.path.getsize(uscita) // 1024, 'KB', 'fondo', round(zmin, 2), 'pescaggio', round(-zmin - 19.3, 2))

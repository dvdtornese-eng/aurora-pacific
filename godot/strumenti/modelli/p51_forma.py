# P-51D: raddrizza i due bordi a dente di sega (apertura dell'abitacolo e labbro della presa d'aria
# sotto il muso) sul modello originale, prima della cottura. Sposta solo vertici: stessi triangoli, UV e nodi.
#   blender -b --factory-startup -P p51_forma.py -- entrata.glb uscita.glb
#   python p51_forma.py entrata.glb uscita.glb          (con il modulo bpy)
import sys
import bpy
from mathutils import Vector
from mathutils.geometry import intersect_point_line

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
src, dst = args[:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)


def bordi(nome):
    """Bordi aperti di una mesh, saldando i vertici per posizione (coordinate mondo)."""
    ob = bpy.data.objects[nome]
    k = [tuple(round(c, 4) for c in ob.matrix_world @ v.co) for v in ob.data.vertices]
    stessi, conta = {}, {}
    for i, p in enumerate(k):
        stessi.setdefault(p, []).append(i)
    for f in ob.data.polygons:
        v = [k[i] for i in f.vertices]
        if len(set(v)) == len(v):
            for e in zip(v, v[1:] + v[:1]):
                e = tuple(sorted(e))
                conta[e] = conta.get(e, 0) + 1
    return ob, stessi, [e for e, n in conta.items() if n == 1]


def catene(spigoli):
    vicini = {}
    for a, b in spigoli:
        vicini.setdefault(a, []).append(b)
        vicini.setdefault(b, []).append(a)
    visti = set()
    for p in vicini:
        if p not in visti:
            gruppo, coda = [], [p]
            visti.add(p)
            while coda:
                q = coda.pop()
                gruppo.append(q)
                nuovi = [r for r in vicini[q] if r not in visti]
                visti.update(nuovi)
                coda += nuovi
            yield gruppo


fus, stessi, aperti = bordi('aerial_mast')
_, _, vetro = bordi('gunsight_glass')
prima = [f.normal.copy() for f in fus.data.polygons]
nuove = {}

# 1. Abitacolo: il bordo a scalini della lamiera va sul bordo liscio dei vetri (entro 5 cm).
segmenti = [(Vector(a), Vector(b)) for a, b in vetro]
for p in {p for e in aperti for p in e}:
    x, y, z = p
    if abs(x) < .42 and -1.45 < y < .15 and 1.8 < z < 2.45:
        v = Vector(p)
        vicini = []
        for a, b in segmenti:
            q, t = intersect_point_line(v, a, b)
            q = a if t <= 0 else b if t >= 1 else q
            vicini.append(((q - v).length, q))
        d, q = min(vicini, key=lambda c: c[0])
        if d < .05:
            # 14 mm oltre il bordo e 4 mm sotto il vetro: niente fessure né superfici in lotta
            dentro = (Vector((0, -.7, 2.3)) - q).normalized()
            fuori = (q - Vector((0, q.y, 1.9))).normalized()
            nuove[p] = q + dentro * .014 - fuori * .004
n_abitacolo = len(nuove)

# 2. Presa d'aria: il labbro superiore a tre denti per lato diventa un arco.
in_zona = [g for g in catene(aperti)
           if all(abs(x) < .17 and -4.25 < y < -4.12 and 1.8 < z < 2.0 for x, y, z in g)]
labbro = min(in_zona, key=lambda g: min(p[1] for p in g))   # la catena che sporge di più
for p in labbro:
    x, y, z = p
    if z > 1.94:
        t = min(1.0, (x / .146) ** 2)
        nuove[p] = Vector((x, -4.212 + t * .029, 1.978 - t * .007))
n_labbro = len(nuove) - n_abitacolo

assert n_abitacolo > 80 and n_labbro >= 15, (n_abitacolo, n_labbro)   # modello diverso
inversa = fus.matrix_world.inverted()
for p, q in nuove.items():
    for i in stessi[p]:
        fus.data.vertices[i].co = inversa @ q
fus.data.update()
girati = sum(1 for n, f in zip(prima, fus.data.polygons) if f.area > 1e-7 and n.dot(f.normal) < 0)
spostamento = max((Vector(p) - q).length for p, q in nuove.items())
print(f'abitacolo {n_abitacolo} vertici, presa {n_labbro}, spostamento max {spostamento:.3f} m, '
      f'facce rovesciate {girati}')

bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_image_format='AUTO', export_yup=True)
print('scritto', dst)

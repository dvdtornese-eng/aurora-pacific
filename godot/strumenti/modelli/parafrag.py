# La bombetta a frammentazione da 23 libbre col paracadute: due modelli che il gioco ha già, rimpiccioliti e messi insieme.
#   python parafrag.py        scrive mezzi/ordigni/bomba_par_23/bomba_par_23.glb e _lontano.glb, e le sue immagini
# Il corpo è quello della bomba da 100 libbre, la calotta quella dei piloti. In aria ce ne sono anche trenta insieme: per questo sono
# leggere. La calotta è un po' più grande del vero, se no dal cielo non si vede. Assi in Godot: muso a -z, la calotta dietro la coda.
import pathlib, shutil, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from base import *
from PIL import Image

QUI = pathlib.Path(__file__).resolve().parents[2]
BOMBA, CALOTTA = QUI / 'mezzi/ordigni/bomba_100', QUI / 'personaggi/paracadute/calotta.glb'
VIA = QUI / 'mezzi/ordigni/bomba_par_23'
LUNGA, LARGA = 0.56, 1.8                 # m: AN-M41, 22 pollici; la calotta [scelta di gioco]
FUNI, CODA = 7.0, 0.24                   # m: le funi della calotta dei piloti, e dove si attaccano dietro il centro della bomba


def prendi(file, nome):
    prima = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(file))
    nuovi = [o for o in bpy.data.objects if o not in prima]
    o = next(o for o in nuovi if o.type == 'MESH' and o.name.startswith(nome))
    m = o.matrix_world.copy(); o.parent = None; o.matrix_world = m
    for altro in nuovi:                  # chi resta tiene occupato il suo nome: le funi diventavano «Funi.001» e la scena non le vestiva
        if altro is not o: bpy.data.objects.remove(altro)
    return o


def metti(o, nome, scala, dietro=0.0, in_piedi=False):
    """in Blender il muso guarda a +y: la calotta, che è in piedi, si corica con la cima verso -y"""
    from mathutils import Matrix
    o.matrix_world = Matrix.Translation((0, -dietro, 0)) @ Matrix.Scale(scala, 4) @ (Matrix.Rotation(np.radians(90), 4, 'X') if in_piedi else Matrix()) @ o.matrix_world
    solo(o); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.name = o.data.name = nome
    return o


def tinta(o, nome, u):
    """un punto solo dell'immagine per tutto il pezzo: da lontano basta il colore"""
    while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name='UVMap').data.foreach_set('uv', np.tile([u, 0.5], len(o.data.loops)).astype(np.float32))
    o.data.materials.clear(); o.data.materials.append(bpy.data.materials.get(nome) or materiale(nome))


VIA.mkdir(exist_ok=True)
corpo, tela = LUNGA / 0.977, LARGA / 7.3
dietro = CODA + FUNI * tela

vuota()
b = metti(prendi(BOMBA / 'bomba_100.glb', 'Vicino'), 'Bomba', corpo); riduci(b, 420)
c = metti(prendi(CALOTTA, 'Cupola'), 'Cupola', tela, dietro, True); riduci(c, 800)
f = metti(prendi(CALOTTA, 'Funi'), 'Funi', tela, dietro, True)
for o in (c, f):                         # le stoffe hanno il loro materiale nella scena .tscn; il nome serve solo a Vestito
    o.data.materials.clear(); o.data.materials.append(b.data.materials[0])
esporta([b, c, f], str(VIA / 'bomba_par_23.glb'))
vicini = [triangoli(o) for o in (b, c, f)]
scatola = np.concatenate([leggi(o).v for o in (b,)])
di('vicino', vicini, scatola.min(0), scatola.max(0), leggi(c).v.min(0), leggi(c).v.max(0))

vuota()
b = metti(prendi(BOMBA / 'bomba_100_lontano.glb', 'Lontano'), 'Bomba', corpo); riduci(b, 28); tinta(b, 'lontano', 0.25)
c = metti(prendi(CALOTTA, 'Cupola'), 'Cupola', tela, dietro, True); riduci(c, 116); tinta(c, 'lontano', 0.75)
solo(b); c.select_set(True); bpy.ops.object.join(); b.name = b.data.name = 'Lontano'
esporta([b], str(VIA / 'bomba_par_23_lontano.glb'))
di('lontano', triangoli(b))

for quale in ('colore', 'normali', 'orm'):
    for t in ('', '_telefono'):
        shutil.copyfile(BOMBA / f'bomba_100_{quale}{t}.webp', VIA / f'bomba_par_23_{quale}{t}.webp')
verde = np.asarray(Image.open(BOMBA / 'bomba_100_lontano_colore.webp').convert('RGB')).reshape(-1, 3).mean(0)
i = np.zeros((16, 16, 3), np.uint8); i[:, :8] = verde.astype(np.uint8); i[:, 8:] = (214, 209, 196)
Image.fromarray(i).save(VIA / 'bomba_par_23_lontano_colore.webp', lossless=True)

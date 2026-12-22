# Il pilota in cabina visto da lontano: dallo stesso modello Meshy della versione vicina, ridotto a meno di 300 triangoli.
#   python cabina_lontano.py VICINO.glb USCITA.glb          (python con bpy 5.3; VICINO è quello scritto da cabina.py)
# La forma si riempie e si liscia (via i fili, le fibbie, l'interno), si riduce, e il colore del modello vicino si cuoce in
# un'immagine da 256. Niente ossa: la testa è un pezzo a parte, segnato nella seconda mappa UV (x = 1), e la gira lo shader
# pilota_lontano.gdshader. Il bacino e le gambe non ci sono: da fuori stanno sotto il bordo della cabina.
import bpy, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ridotto import solo, triangoli, solidifica, pezzo, cuoci

entrata, uscita = sys.argv[-2:]
TESTA, CORPO = 116, 178              # triangoli per pezzo: la testa è quello che si guarda
LATO = 256                           # punti dell'immagine
SOTTO = -0.60                        # m sotto il centro della testa: qui finisce il busto

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=entrata)
sc = bpy.context.scene
vicino = next(o for o in sc.objects if o.type == 'MESH' and o.vertex_groups)
for m in list(vicino.modifiers): vicino.modifiers.remove(m)
mondo = vicino.matrix_world.copy(); vicino.parent = None; vicino.data.transform(mondo); vicino.matrix_world.identity()
for o in list(sc.objects):
    if o is not vicino: bpy.data.objects.remove(o)

pieno, da, Y, Z = solidifica(vicino)
collo = -0.112 - 0.42 * Y            # il piano che separa la testa dal bavero: più alto dietro, più basso sotto il mento
testa = pezzo('Capo', pieno & (Z > collo), da, TESTA)
corpo = pezzo('Corpo', pieno & (Z < collo + 0.02) & (Z > SOTTO), da, CORPO)
for o, quale in ((testa, 1.0), (corpo, 0.0)):
    o.data.uv_layers.new(name='Colore'); s = o.data.uv_layers.new(name='Testa')
    for d in s.data: d.uv = (quale, 0.0)
solo(testa); corpo.select_set(True); bpy.ops.object.join(); lontano = testa; lontano.name = lontano.data.name = 'Lontano'
segni = [d.uv.x > 0.5 for d in lontano.data.uv_layers['Testa'].data]
cuoci(vicino, lontano, LATO, lambda i: 1.7 if segni[i] else 1.0)          # la testa ha più immagine del resto
bpy.data.objects.remove(vicino)
bpy.ops.export_scene.gltf(filepath=uscita, export_format='GLB', export_yup=True, export_image_format='WEBP', export_image_quality=90,
                          export_animations=False, export_skins=False, export_tangents=False)
print('fatto', uscita, os.path.getsize(uscita) // 1024, 'KB', triangoli(lontano), 'triangoli')

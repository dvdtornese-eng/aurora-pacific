# Controllo della consegna: nodi, materiale, colori ai vertici, perni, triangoli entro i limiti
import bpy, sys
for f, tetto in ((sys.argv[-2], 8000), (sys.argv[-1], 3000)):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    o = {x.name: x for x in bpy.data.objects}
    assert {'Sedile', 'Interni', 'Cloche', 'Manetta'} <= set(o), list(o)
    tri = 0
    for n, x in o.items():
        x.data.calc_loop_triangles(); tri += len(x.data.loop_triangles)
        assert [m.name for m in x.data.materials] == ['interni'], n
        assert x.data.uv_layers and x.data.color_attributes, n
    assert tri <= tetto, tri
    assert o['Cloche'].location.length > 0.3 and o['Manetta'].location.length > 0.3
    print('OK', f.split('/')[-1], tri, {n: [round(v, 3) for v in (x.location.x, x.location.z, -x.location.y)] for n, x in o.items()})

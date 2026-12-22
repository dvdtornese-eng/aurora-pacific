# uso: python -I estrai.py <originale.glb> <busto.blend>
# busto (testa e colletto) dal modello intero di Meshy: salda i punti, porta in metri, salva busto.blend
import bpy, bmesh, sys, numpy as np
glb,out=sys.argv[1],sys.argv[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
o=[o for o in bpy.context.scene.objects if o.type=='MESH'][0]
bpy.context.view_layer.objects.active=o; o.select_set(True)
if o.parent:
    m=o.matrix_world.copy(); o.parent=None; o.matrix_world=m
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
print('img',[(i.name,tuple(i.size)) for i in bpy.data.images])
me=o.data; n=len(me.vertices); co=np.empty(n*3,np.float32); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)
cima=co[:,2].max(); alt=cima-co[:,2].min(); s=1.8/alt
co=(co-np.array([0,0,cima],np.float32))*s   # metri, z=0 in cima al casco
me.vertices.foreach_set('co',co.ravel()); me.update()
bm=bmesh.new(); bm.from_mesh(me)
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<-0.46 or abs(v.co.x)>0.30],context='VERTS')
bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6)
bm.to_mesh(me); bm.free()
print('busto',len(me.vertices),len(me.polygons))
for m in me.materials: print(m.name,[ (n.type,n.image.name if n.type=='TEX_IMAGE' else '') for n in m.node_tree.nodes])
bpy.ops.wm.save_as_mainfile(filepath=out,compress=False)

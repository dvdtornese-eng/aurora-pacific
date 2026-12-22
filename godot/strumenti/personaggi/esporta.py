# uso: python -I esporta.py <volto.blend> <uscita.glb> <lato texture> <usa|giap>
# texture ritagliate sul solo busto (2048), osso della testa, esportazione .glb con le forme
import bpy,sys,math,numpy as np
from mathutils import Vector
bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); out=sys.argv[2]; LATO=int(sys.argv[3]); LATO_ID=sys.argv[4]
OCCHI={'usa':([(-0.0306,-0.1286),(0.0300,-0.1282)],1.0),'giap':([(-0.0338,-0.1418),(0.0333,-0.1418)],0.0)}[LATO_ID]; OZ={'usa':0,'giap':-0.026}[LATO_ID]
o=bpy.data.objects['Volto']; 
for x in list(bpy.data.objects):
    if x is not o: bpy.data.objects.remove(x)
bpy.context.view_layer.objects.active=o; o.select_set(True); me=o.data
v0=me.uv_layers[0]; v0.name='vecchia'; nu=me.uv_layers.new(name='UVMap'); me.uv_layers.active=nu
n=len(me.loops); a=np.empty(n*2,np.float32); v0.data.foreach_get('uv',a); nu.data.foreach_set('uv',a)
co=np.array([v.co for v in me.vertices]); a=a.reshape(-1,2)
# il volto vale 1,7 volte il resto nello spazio della texture
import bmesh
bm=bmesh.new(); bm.from_mesh(me); uvl=bm.loops.layers.uv['UVMap']
fv=[f for f in bm.faces if f.material_index==0 and abs(f.calc_center_median().x)<0.058 and -0.245+OZ<f.calc_center_median().z<-0.09 and f.calc_center_median().y<-0.03]
print('facce del volto',len(fv))
# isole intere: si scala l'isola se la maggior parte sta nel volto
vis=set(); fs=set(fv)
key=lambda l:(l.vert.index,round(l[uvl].uv.x,5),round(l[uvl].uv.y,5))
from collections import defaultdict
m=defaultdict(list)
for f in bm.faces:
    if f.material_index==0:
        for l in f.loops: m[key(l)].append(f)
for f0 in list(bm.faces):
    if f0 in vis or f0.material_index: continue
    isola=[]; st=[f0]; vis.add(f0)
    while st:
        f=st.pop(); isola.append(f)
        for l in f.loops:
            for g in m[key(l)]:
                if g not in vis: vis.add(g); st.append(g)
    if sum(f in fs for f in isola)>len(isola)*0.3:
        for f in isola:
            for l in f.loops: l[uvl].uv*=1.7
bm.to_mesh(me); bm.free()
for p in me.polygons: p.select=(p.material_index==0)
bpy.ops.object.mode_set(mode='EDIT'); bpy.context.scene.tool_settings.use_uv_select_sync=True
bpy.ops.uv.pack_islands(rotate=False,scale=True,margin=0.0015); bpy.ops.object.mode_set(mode='OBJECT')
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=1; sc.render.bake.margin=6; sc.render.bake.use_clear=True
mt=me.materials[0]; nt=mt.node_tree; img=[bpy.data.images['Image_0'],bpy.data.images['Image_1'],bpy.data.images['Image_2']]
usc=[x for x in nt.nodes if x.type=='OUTPUT_MATERIAL'][0]; em=nt.nodes.new('ShaderNodeEmission'); ts=nt.nodes.new('ShaderNodeTexImage'); uvn=nt.nodes.new('ShaderNodeUVMap'); uvn.uv_map='vecchia'; nt.links.new(uvn.outputs[0],ts.inputs[0]); nt.links.new(ts.outputs[0],em.inputs[0]); nt.links.new(em.outputs[0],usc.inputs[0])
nu=me.uv_layers['UVMap']; me.uv_layers.active=nu; nu.active_render=True; nuove=[]
de=nt.nodes.new('ShaderNodeTexImage')
def nodo(t,**k):
    x=nt.nodes.new(t)
    for a,b in k.items(): setattr(x,a,b)
    return x
geo=nodo('ShaderNodeNewGeometry'); sepa=nodo('ShaderNodeSeparateXYZ'); nt.links.new(geo.outputs['Position'],sepa.inputs[0])
def mat(op,a,b):
    x=nodo('ShaderNodeMath',operation=op)
    for i,v in enumerate((a,b)):
        if isinstance(v,(int,float)): x.inputs[i].default_value=v
        else: nt.links.new(v,x.inputs[i])
    return x.outputs[0]
def rampa(v,a,b):    # 1 dentro a, 0 oltre b
    x=nodo('ShaderNodeMapRange',interpolation_type='SMOOTHSTEP'); nt.links.new(v,x.inputs[0]); x.inputs[1].default_value=a; x.inputs[2].default_value=b; x.inputs[3].default_value=1; x.inputs[4].default_value=0; return x.outputs[0]
dist=None
for cx,cz in OCCHI[0]:
    dx=mat('SUBTRACT',sepa.outputs[0],cx); dz=mat('SUBTRACT',sepa.outputs[2],cz); d1=mat('SQRT',mat('ADD',mat('MULTIPLY',dx,dx),mat('MULTIPLY',dz,dz)),0)
    dist=d1 if dist is None else mat('MINIMUM',dist,d1)
FO=OCCHI[1]; scuro=mat('SUBTRACT',1,mat('ADD',mat('MULTIPLY',rampa(dist,0.0018,0.0030),0.62*FO),mat('MULTIPLY',rampa(dist,0.0046,0.0060),0.34*FO)))
mix=nodo('ShaderNodeMix',data_type='RGBA',blend_type='MULTIPLY'); mix.inputs['Factor'].default_value=1; nt.links.new(ts.outputs[0],mix.inputs[6])
cm=nodo('ShaderNodeCombineColor'); [nt.links.new(scuro,cm.inputs[k]) for k in range(3)]; nt.links.new(cm.outputs[0],mix.inputs[7])
luc=nodo('ShaderNodeMix',data_type='RGBA'); nt.links.new(rampa(dist,0.0070,0.0095),luc.inputs['Factor']); nt.links.new(ts.outputs[0],luc.inputs[6]); luc.inputs[7].default_value=(1,0.16,0,1)
def tocca(i): nt.links.new((mix.outputs[2],luc.outputs[2],ts.outputs[0])[i],em.inputs[0])
other=[]
for ma in list(me.materials)[1:]:
    t=ma.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.new('butta',8,8); ma.node_tree.nodes.active=t; other.append((ma,t))
for i,(im,l,nome) in enumerate(zip(img,(LATO,LATO//2,LATO),('colore','orm','normali'))):
    tocca(i); ts.image=im; w=bpy.data.images.new(nome,l,l,alpha=False); 
    if i: w.colorspace_settings.name='Non-Color'
    de.image=w; nt.nodes.active=de; bpy.ops.object.bake(type='EMIT'); w.pack(); nuove.append(w); print('cotta',nome,l)
for ma,t in other: ma.node_tree.nodes.remove(t)
nt.nodes.clear(); usc=nt.nodes.new('ShaderNodeOutputMaterial'); p=nt.nodes.new('ShaderNodeBsdfPrincipled'); nt.links.new(p.outputs[0],usc.inputs[0])
tx=[nt.nodes.new('ShaderNodeTexImage') for _ in range(3)]
for t,w in zip(tx,nuove): t.image=w
sep=nt.nodes.new('ShaderNodeSeparateColor'); nm=nt.nodes.new('ShaderNodeNormalMap')
L=nt.links.new; L(tx[0].outputs[0],p.inputs['Base Color']); L(tx[1].outputs[0],sep.inputs[0]); L(sep.outputs[1],p.inputs['Roughness']); L(sep.outputs[2],p.inputs['Metallic']); L(tx[2].outputs[0],nm.inputs['Color']); L(nm.outputs[0],p.inputs['Normal'])
mt.name='Volto'; me.uv_layers.remove(me.uv_layers['vecchia'])
# due ossa: il busto fermo e la testa, col peso che sfuma nel collo
ar=bpy.data.armatures.new('Scheletro'); A=bpy.data.objects.new('Scheletro',ar); sc.collection.objects.link(A)
bpy.context.view_layer.objects.active=A; bpy.ops.object.mode_set(mode='EDIT')
b=ar.edit_bones.new('Busto'); b.head=(0,0.03,-0.46); b.tail=(0,0.03,-0.28); t=ar.edit_bones.new('Testa'); t.head=(0,0.02,-0.255); t.tail=(0,0.02,-0.05); t.parent=b
bpy.ops.object.mode_set(mode='OBJECT')
o.vertex_groups.clear(); z=co[:,2]-OZ*0.6; w=np.clip((z+0.325)/0.105,0,1); w=w*w*(3-2*w); gT=o.vertex_groups.new(name='Testa'); gB=o.vertex_groups.new(name='Busto')
for i,v in enumerate(w):
    if v>0: gT.add([i],float(v),'REPLACE')
    if v<1: gB.add([i],float(1-v),'REPLACE')
o.parent=A; md=o.modifiers.new('a','ARMATURE'); md.object=A
for im in list(bpy.data.images):
    if im not in nuove and im.users==0: bpy.data.images.remove(im)
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_morph=True,export_morph_normal=True,export_skins=True,export_yup=True,export_image_format='WEBP',export_image_quality=90,export_animations=False,export_tangents=False)
import os; print('glb',os.path.getsize(out)//1024,'KB')
bpy.ops.wm.save_as_mainfile(filepath=sys.argv[1].replace('.blend','-esportato.blend'))

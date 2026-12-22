# Le forme del volto fotografate in Blender, per giudicarle a occhio.
# foto delle forme: python foto.py file.blend uscita.png "jawOpen=1,..." ...   (Cycles, bassa risoluzione)
import bpy,sys,math,subprocess
from mathutils import Vector
bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); out=sys.argv[2]; o=bpy.data.objects['Volto']
for x in bpy.data.objects: x.hide_render=x.name!='Volto'
sc=bpy.context.scene; cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=85; cam.data.clip_start=0.01
C=Vector((0,-0.03,float(__import__('os').environ.get('ZC','-0.165'))))
def luce(e,p,s):
    l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=s; x=bpy.data.objects.new('l',l); x.location=C+Vector(p); x.rotation_euler=(-Vector(p)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(x)
luce(16,(0.6,-0.9,0.5),0.4); luce(4,(-0.9,-0.8,0.1),0.8); luce(12,(-0.3,0.9,0.6),0.4)
sc.world=bpy.data.worlds.new('w'); sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.2,.24,.28,1)
sc.render.engine='CYCLES'; sc.cycles.samples=10; sc.cycles.use_denoising=True; sc.render.resolution_x=sc.render.resolution_y=int(400); sc.render.use_persistent_data=True
gi=float(__import__('os').environ.get('GIRO','0')); di=float(__import__('os').environ.get('DIST','0.62'))
f=[]
for i,a in enumerate(sys.argv[3:]):
    for k in o.data.shape_keys.key_blocks: k.value=0
    for p in filter(None,a.split(',')):
        n,v=p.split('='); o.data.shape_keys.key_blocks[n].value=float(v)
    d=Vector((math.sin(math.radians(gi)),-math.cos(math.radians(gi)),0.02))*di; cam.location=C+d; cam.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
    q=out.replace('.png',f'-{i:02d}.png'); sc.render.filepath=q; bpy.ops.render.render(write_still=True); f.append(q)
from PIL import Image
col=min(5,len(f)); r=(len(f)+col-1)//col; I=Image.new('RGB',(400*col,400*r))
for i,q in enumerate(f): I.paste(Image.open(q).convert('RGB'),(400*(i%col),400*(i//col)))
I.save(out)

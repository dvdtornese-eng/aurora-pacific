# Prova isolata: volto parlante dal pilota di Meshy. Il volto resta quello di Meshy: qui si alleggerisce, si taglia la linea
# delle labbra, si aggiunge l'interno della bocca e si DEFORMANO i punti esistenti per ottenere le forme (shape key, nomi ARKit).
# uso: python -I volto.py <busto.blend> <uscita.blend> <triangoli> <usa|giap>   (misure del volto in MODELLI: linea delle labbra, occhi, ciglia)
import bpy, bmesh, sys, math, numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import scipy.sparse as sp, scipy.sparse.linalg as spl
bpy.ops.wm.open_mainfile(filepath=sys.argv[1])
USCITA=sys.argv[2]; TRI=int(sys.argv[3]); PANNI=0.54
MODELLI={
 'usa':dict(largh=0.0265, z0=-0.1900, occhi=[(-0.0315,0.0145),(0.0325,0.0145)], zu=0.0043, zl=-0.0040, zocc=-0.1287, ciglia=-0.115),
 'giap':dict(largh=0.0275, z0=-0.2160, occhi=[(-0.0340,0.0150),(0.0333,0.0155)], zu=0.0050, zl=-0.0040, zocc=-0.1420, ciglia=-0.1235)}
CFG=MODELLI[sys.argv[4]]; OZ=CFG['z0']+0.1900; OE=CFG['zocc']+0.1287
o=[o for o in bpy.data.objects if o.type=='MESH'][0]; o.name='Volto'
bpy.context.view_layer.objects.active=o; o.select_set(True)
alto=o.copy(); alto.data=o.data.copy(); alto.name='Alto'; bpy.context.scene.collection.objects.link(alto); alto.hide_set(True)
me=o.data
def xyz(m): a=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',a); return a.reshape(-1,3).astype(np.float64)
ss=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
av=[v.co.copy() for v in alto.data.vertices]; B=BVHTree.FromPolygons(av,[p.vertices[:] for p in alto.data.polygons])
def yf(x,z):
    h=B.ray_cast(Vector((x,-0.6,z)),Vector((0,1,0))); return h[0].y if h[0] else 0.0
OY=yf(0,CFG['z0'])+0.0826; print('volto avanti di mm',round(OY*1000,1))
co=xyz(me)
# 1. alleggerire: labbra e occhi tengono i punti, casco e colletto ne perdono di piu'
bocca=np.exp(-((co[:,0]/0.034)**2+((co[:,2]-OZ+0.192)/0.016)**2)**2)
occ=sum(np.exp(-(((co[:,0]-x)/0.020)**2+((co[:,2]-CFG['zocc'])/0.012)**2)**2) for x,_ in CFG['occhi'])
viso=ss(0.066,0.05,np.abs(co[:,0]))*ss(-0.25,-0.235,co[:,2]-OZ)*ss(-0.085,-0.098,co[:,2]-OE)
davanti=ss(-0.030,-0.050,co[:,1]-OY)
gola=PANNI*ss(0.085,0.06,np.abs(co[:,0]))*ss(-0.40,-0.37,co[:,2])*ss(-0.225,-0.25,co[:,2]-OZ)
prot=np.maximum(np.clip(np.maximum(bocca,np.maximum(occ,viso*0.78)),0,1)*davanti,gola*ss(0.0,-0.02,co[:,1]-OY))
prot=np.maximum(prot,PANNI*ss(0.13,0.05,co[:,1]))      # casco, cuffie e colletto: i bordi contro lo sfondo devono essere tondi; dietro non si vede mai
g=o.vertex_groups.new(name='riduci')
liv=np.round((1-prot)*40).astype(int)
for l in np.unique(liv): g.add(np.nonzero(liv==l)[0].tolist(),float(l)/40,'REPLACE')
d=o.modifiers.new('d','DECIMATE'); d.ratio=TRI/len(me.polygons); d.vertex_group='riduci'; d.vertex_group_factor=6.0
bpy.ops.object.modifier_apply(modifier='d')
co=xyz(me); f=np.maximum(bocca.max(),0)
nb=((np.abs(co[:,0])<0.03)&(np.abs(co[:,2]-OZ+0.192)<0.012)&(co[:,1]-OY<-0.05)).sum()
print('dopo riduzione',len(me.vertices),len(me.polygons),'punti attorno alle labbra',nb)
# 2. linea delle labbra: il punto piu' profondo fra labbro sopra e sotto, colonna per colonna
xs=np.linspace(-CFG['largh'],CFG['largh'],45); zs=[]
for x in xs:
    atteso=CFG['z0']-0.0035*(abs(x)/CFG['largh'])**3
    c=np.arange(atteso-0.0035,atteso+0.0035,0.00025); y=np.array([yf(x,z) for z in c])-((c-atteso)/0.0035)**2*0.0008
    zs.append(c[np.argmax(y)])
P=np.polyfit(xs/CFG['largh'],zs,4); linea=lambda x: np.polyval(P,np.clip(x/CFG['largh'],-1.08,1.08))
print('linea labbra mm',[round(float(linea(x))*1000,1) for x in (-0.0265,-0.013,0,0.013,0.0265)])
bm=bmesh.new(); bm.from_mesh(me)
lato=bm.verts.layers.int.new('lato'); prof=bm.verts.layers.float.new('prof')
uvl=bm.loops.layers.uv.verify()
for v in bm.verts: v.co.z-=linea(v.co.x)
W=CFG['largh']
def zona(f):
    c=f.calc_center_median(); return c.y-OY<-0.045 and abs(c.z)<0.02 and abs(c.x)<W+0.004
fs=[f for f in bm.faces if zona(f)]
# prima si avvicinano alla linea i punti gia' quasi sopra, per non avere triangoli sottili
for v in {v for f in fs for v in f.verts}:
    if abs(v.co.z)<0.00045: v.co.z=0
gg=set(fs)|{e for f in fs for e in f.edges}|{v for f in fs for v in f.verts}
r=bmesh.ops.bisect_plane(bm,geom=list(gg),dist=1e-6,plane_co=(0,0,0),plane_no=(0,0,1))
ta=[e for e in r['geom_cut'] if isinstance(e,bmesh.types.BMEdge)]
ta+= [e for f in bm.faces if zona(f) for e in f.edges if abs(e.verts[0].co.z)<1e-6 and abs(e.verts[1].co.z)<1e-6]
ta=list({e for e in ta if all(abs(v.co.x)<=W for v in e.verts)})
bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3])
ta=[e for e in ta if e.is_valid]
bmesh.ops.split_edges(bm,edges=ta)
bm.verts.ensure_lookup_table(); bm.verts.index_update()
bordo=[e for e in bm.edges if e.is_boundary and all(abs(v.co.z)<1e-6 and abs(v.co.x)<=W+1e-6 and v.co.y-OY<-0.045 for v in e.verts)]
sopra,sotto=set(),set()
for e in bordo:
    c=e.link_faces[0].calc_center_median().z
    for v in e.verts: (sopra if c>0 else sotto).add(v)
S=sorted(sopra,key=lambda v:v.co.x); T=sorted(sotto,key=lambda v:v.co.x)
print('taglio: archi',len(bordo),'sopra',len(S),'sotto',len(T),'angoli comuni',len(sopra&sotto),'x',S[0].co.x,S[-1].co.x)
for v in bm.verts: v.co.z+=linea(v.co.x)
# 3. interno della bocca: due pareti che partono dai bordi del taglio e si chiudono in fondo
for v in S: v[lato]=1
for v in T: v[lato]=2 if v not in sopra else 3
mat=len(me.materials); 
m=bpy.data.materials.new('Bocca'); me.materials.append(m); m2=bpy.data.materials.new('Denti'); me.materials.append(m2)
# (avanti->dietro in mm, su/giu' in mm)
TETTO=[(1.2,0.5),(3.0,2.0),(5.0,7.0),(10,13),(24,15),(40,8)]
FONDO=[(1.2,-0.5),(3.0,-2.0),(5.5,-9.0),(9.5,-5.0),(14,-1.5),(26,0.5),(42,3)]
def parete(L,prof_mm,cod):
    prec=L; file=[L]
    for k,(dy,dz) in enumerate(prof_mm):
        r=[]
        for v in L:
            t=abs(v.co.x)/W; st=math.sqrt(max(0,1-t**2.2)); 
            if v[lato]==3 : r.append(v); continue
            n=bm.verts.new((v.co.x*(1-0.10*k/6*(1 if k>1 else 0)),v.co.y+dy*0.001*(0.35+0.65*st)+ (0),v.co.z+dz*0.001*st)); n[lato]=cod; n[prof]=(k+1)/len(prof_mm); r.append(n)
        for a in range(len(L)-1):
            q=[prec[a],prec[a+1],r[a+1],r[a]]; q=[x for i,x in enumerate(q) if x not in q[:i]]
            if len(q)<3: continue
            if cod==11: q=q[::-1]
            try: fa=bm.faces.new(q)
            except ValueError: continue
            fa.material_index=mat; fa.smooth=True
            for l in fa.loops: l[uvl].uv=((0.25 if cod==11 else 0.75)+l.vert.co.x/0.12,l.vert[prof])
        prec=r; file.append(r)
    return file
FS=parete(S,TETTO,11); FT=parete(T,FONDO,12)
# chiusura in fondo
a,b=FS[-1],FT[-1]
if len(a)!=len(b): # numero diverso di punti: si uniscono a ventaglio
    i=j=0
    while i<len(a)-1 or j<len(b)-1:
        if j>=len(b)-1 or (i<len(a)-1 and a[i+1].co.x<=b[j+1].co.x): q=[a[i],a[i+1],b[j]]; i+=1
        else: q=[a[i],b[j+1],b[j]]; j+=1
        if len(set(q))==3:
            try: fa=bm.faces.new(q); fa.material_index=mat; [setattr(l[uvl],'uv',(0.25,1)) for l in fa.loops]
            except ValueError: pass
else:
    for i in range(len(a)-1):
        q=[a[i],a[i+1],b[i+1],b[i]]; q=[x for k,x in enumerate(q) if x not in q[:k]]
        if len(q)>2:
            fa=bm.faces.new(q); fa.material_index=mat; [setattr(l[uvl],'uv',(0.25,1)) for l in fa.loops]
# 4. denti: due archi lisci dietro alle labbra, coi denti dipinti nella texture (provvisori)
yl=min(v.co.y for v in S); zc=float(linea(0))
def arco(z1,z2,y0,cod,largo,v1,v2):
    N,R=20,4; righe=[]
    for r in range(R+1):
        q=r/R; fila=[]
        for i in range(N+1):
            u=i/N*2-1; x=u*largo; y=y0+0.0165*(abs(u)**2.3)+0.0012*(2*q-1)**2
            n=bm.verts.new((x,y,z1+(z2-z1)*q+0.0012*abs(u)**2*(1 if cod==21 else -1))); n[lato]=cod; fila.append((n,(i/N,v1+(v2-v1)*q)))
        righe.append(fila)
    for r in range(R):
        for i in range(N):
            q=[righe[r][i],righe[r][i+1],righe[r+1][i+1],righe[r+1][i]]
            fa=bm.faces.new([a for a,_ in q]); fa.material_index=mat+1; fa.smooth=True
            for l,(_,uv) in zip(fa.loops,q): l[uvl].uv=uv
arco(zc+0.0095,zc-0.0026,yl+0.0046,21,0.0235,0.0,0.5)     # sopra
arco(zc-0.0034,zc-0.0135,yl+0.0068,22,0.0215,0.5,1.0)     # sotto
bmesh.ops.recalc_face_normals(bm,faces=[f for f in bm.faces if f.material_index==mat+1])
for f in bm.faces:
    if f.material_index==mat+1:
        if f.normal.y>0: f.normal_flip()
    if f.material_index!=mat+1: f.smooth=True
bm.verts.index_update(); L=np.array([v[lato] for v in bm.verts]); PR=np.array([v[prof] for v in bm.verts])
bm.to_mesh(me); bm.free()
co=xyz(me); n=len(co); x,y,z=co.T
pelle=L<10
print('punti',n,'triangoli',sum(len(p.vertices)-2 for p in me.polygons))
# 5. pesi della mandibola: soluzione liscia (armonica) sulla maglia, 1 sul mento e sul labbro sotto, 0 su naso, casco e collo
ed=np.array([e.vertices[:] for e in me.edges]); ed=ed[pelle[ed].all(1)]
le=np.linalg.norm(co[ed[:,0]]-co[ed[:,1]],axis=1)+1e-5; w=1/le
A=sp.coo_matrix((np.r_[w,w],(np.r_[ed[:,0],ed[:,1]],np.r_[ed[:,1],ed[:,0]])),shape=(n,n)).tocsr(); Lp=sp.diags(np.asarray(A.sum(1)).ravel()+1e-12)-A
im=bpy.data.images['Image_0']; IW,IH=im.size; px=np.empty(IW*IH*4,np.float32); im.pixels.foreach_get(px); px=px.reshape(IH,IW,4)[:,:,:3]
uv=np.empty(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2); lv=np.empty(len(me.loops),np.int32); me.loops.foreach_get('vertex_index',lv)
lum=np.zeros(n); col=px[(uv[:,1]%1*IH).astype(int)%IH,(uv[:,0]%1*IW).astype(int)%IW]; lum[lv]=col.mean(1)
S1=(L==1); S2=(L==2); S3=(L==3); tx=np.clip(np.abs(x)/W,0,1); AN=0.36
gradi=np.asarray(A.sum(1)).ravel()
def armonica(val):          # val: nan = libero
    fis=~np.isnan(val); lib=pelle&~fis&(gradi>0); r=np.where(fis,val,0); r[lib]=spl.spsolve(Lp[lib][:,lib].tocsc(),-(Lp[lib]@r)); return np.clip(r,0,1)
val=np.full(n,np.nan)
val[pelle&(np.abs(x)<0.024)&(z-OZ<-0.209)&(z-OZ>-0.236)&(y-OY<-0.055)]=1
val[pelle&((z-OZ>-0.168)|(np.abs(x)>0.062)|(y-OY>-0.012)|(z-OZ<-0.262)|((np.abs(x)>0.045)&(lum<0.16)))]=0
mand=(1-tx**2.3)**0.75
val[S2]=(AN+(1-AN)*mand)[S2]; val[S1]=(AN*tx**3.5)[S1]; val[S3]=AN
J=armonica(val)
labS=lambda c: np.interp(x,np.sort(x[c|S3]),J[c|S3][np.argsort(x[c|S3])])
J[L==12]=(labS(S2)*(1-PR)+PR)[L==12]; J[L==22]=1; J[L==11]=(labS(S1)*(1-PR))[L==11]; J[L==21]=0
# interno: vicino al labbro segue il labbro
def ruota(theta,peso):
    P0=np.array([0,0.012+OY,-0.150+OZ]); q=co-P0; a=theta*peso; c,s=np.cos(a),np.sin(a); r=q.copy()
    r[:,1]=q[:,1]*c-q[:,2]*s; r[:,2]=q[:,1]*s+q[:,2]*c; return r+P0-co
D={}
stretta=np.where(L<20,np.exp(-((z-linea(x))/0.016)**2)*ss(-0.04,-0.06,y-OY)*ss(0.05,0.026,np.abs(x)),0); stretta=np.where((L==11)|(L==12),1-PR,stretta)
D['jawOpen']=ruota(math.radians(15),J); D['jawOpen'][:,0]-=x*0.10*stretta
# 6. labbra: campi lisci attorno alla linea
lz=linea(x); dz=z-lz; su=np.where(pelle,(dz>0)&~S2,(L==11)|(L==21)); su=(su|S1)&~(L==3)
fr=ss(-0.040,-0.060,y-OY); lat=ss(0.046,0.024,np.abs(x))
U=np.where(su,np.exp(-(np.abs(dz)/0.0085)**2),0)*fr*lat*ss(-0.168,-0.174,z-OZ); V=np.where(~su,np.exp(-(np.abs(dz)/0.0090)**2),0)*fr*lat
dentro=(L==11)|(L==12); PR0=PR; PR=np.where(dentro,PR*(1-np.clip(np.abs(x)/W,0,1)**5),PR); U=np.where(L==11,(1-PR)**1.5*lat,U); V=np.where(L==12,(1-PR)**1.5*lat,V); U[L>20]=0; V[L>20]=0
UV=np.maximum(U,V); UV[L==3]=lat[L==3]; ang=np.exp(-((np.abs(x)-0.027)/0.011)**2-(dz/0.011)**2)*fr; ang[L>20]=0
ang=np.where(dentro,np.exp(-((np.abs(x)-0.027)/0.011)**2)*(1-PR)**1.5,ang)
largo=np.exp(-(dz/0.017)**2)*fr*ss(0.052,0.020,np.abs(x))*ss(-0.166,-0.176,z-OZ); largo=np.where(dentro,(1-PR)**1.2,largo); largo[L>20]=0
cen=np.exp(-(x/0.016)**2); Z=np.zeros(n); sg=np.sign(x)
labbro=np.exp(-(dz/0.0045)**2)*fr*lat; labbro=np.where(dentro,(1-PR)**2,labbro); labbro[L>20]=0
v3=lambda a,b,c: np.stack([a,b,c],1)
D['mouthClose']=v3(Z,0.0022*labbro,np.where(su,-0.0010,0.0010)*labbro*ss(0.027,0.018,np.abs(x))*0)      # labbra premute
D['mouthFunnel']=v3(-x*0.30*largo,-0.0050*UV*(0.5+0.5*cen),0.0030*U*cen-0.0042*V*cen)
D['mouthPucker']=v3(-x*0.42*largo,-0.0075*UV*(0.35+0.65*cen),0.0004*U*cen-0.0006*V*cen)
D['mouthStretch']=v3(sg*0.0045*ang+x*0.06*largo,0.0018*ang,-0.0006*U+0.0003*V)
D['mouthSmile']=v3(sg*0.0048*ang,0.0022*ang,0.0055*ang+0.0012*np.where(su,1,0)*largo*np.clip(np.abs(x)/0.03,0,1))
D['mouthUpperUp']=v3(Z,-0.0008*U,0.0048*U*ss(0.027,0.012,np.abs(x)))
D['mouthLowerDown']=v3(Z,-0.0006*V,-0.0050*V*ss(0.027,0.012,np.abs(x)))
D['mouthRollLower']=v3(Z,0.0052*V*ss(0.027,0.012,np.abs(x))*np.exp(-(dz/0.006)**2*np.where(pelle,1,0)),0.0032*V*ss(0.027,0.012,np.abs(x)))
# 7. sopracciglia e palpebre
fro=ss(-0.040,-0.055,y-OY)*pelle
arcata=np.exp(-((z-CFG['ciglia'])/0.010)**2)*fro*ss(0.058,0.040,np.abs(x))
D['browInnerUp']=v3(Z,Z,0.0042*arcata*np.exp(-(x/0.026)**2))
D['browDown']=v3(-sg*0.0012*arcata*np.exp(-((np.abs(x)-0.02)/0.012)**2),Z,-0.0034*arcata*np.exp(-((np.abs(x)-0.02)/0.018)**2))
bl=np.zeros((n,3)); ZP=CFG['zocc']+0.0125
for cx,mez in CFG['occhi']:
    t=(x-cx)/mez; ap=np.sqrt(np.clip(1-np.abs(t)**2.2,0,1)); zu=CFG['zocc']+CFG['zu']*ap; zl=CFG['zocc']+CFG['zl']*ap-0.0004
    k=(np.abs(t)<1)&(z>zl)&(z<ZP)&(y-OY<-0.035)&pelle
    chi=zl+0.0005; nz=np.where(z<=zu,zl+(z-zl)/np.maximum(zu-zl,1e-5)*(chi-zl),chi+(z-zu)/(ZP-zu)*(ZP-chi)); 
    for i in np.nonzero(k)[0]:
        bl[i,2]=nz[i]-z[i]; bl[i,1]=yf(x[i],nz[i])-yf(x[i],z[i])-0.0009*ap[i]*min(1,(z[i]-zl[i])/0.004)
D['eyeBlink']=bl
o.shape_key_add(name='Basis',from_mix=False)
for k,dv in D.items():
    s=o.shape_key_add(name=k,from_mix=False); s.data.foreach_set('co',(co+dv).astype(np.float32).ravel()); s.slider_min,s.slider_max=0,1
    print(f"{k:16s} max {np.linalg.norm(dv,axis=1).max()*1000:.1f} mm, punti mossi {(np.linalg.norm(dv,axis=1)>1e-4).sum()}")
# materiali: interno scuro sfumato, denti dipinti
def tex(nome,arr):
    h,w=arr.shape[:2]; i=bpy.data.images.new(nome,w,h); b=np.ones((h,w,4),np.float32); b[:,:,:3]=arr[::-1]; i.pixels.foreach_set(b.ravel()); i.pack(); return i
yy=np.linspace(0,1,64)[:,None,None]; g=(1-yy)**1.6; inn=np.array([.40,.20,.18])*g+np.array([.035,.014,.013])*(1-g); inn=np.repeat(inn,64,1); xl=(np.linspace(0,1,64)-0.75)/0.15; lingua=(np.exp(-xl**4)*(1-0.30*np.exp(-(xl/0.10)**2)))[None,:,None]*np.clip((yy-0.40)/0.15,0,1)*np.clip((1.02-yy)/0.35,0,1); inn=(inn*(1-lingua)+np.array([.60,.385,.36])*lingua)[::-1]
H,Wd=256,1024; D2=np.zeros((H,Wd,3)); uu=np.linspace(-1,1,Wd)
# larghezze vere dei denti (mm) viste di fronte: davanti incisivi larghi, di lato canini e premolari di scorcio
smalto=np.array([.80,.745,.65]); colletto=np.array([.72,.60,.46]); geng=np.array([.42,.17,.155]); buio=np.array([.035,.012,.010])
for meta in (0,1):
    larg=np.array([8.4,6.3,4.6,2.5,1.7]) if meta==0 else np.array([5.3,5.6,4.8,3.4,2.4]); b=np.cumsum(larg)/larg.sum()
    q=(np.arange(128)+.5)/128; q=q if meta==0 else 1-q                                                  # 0 alla gengiva, 1 al bordo che taglia
    for i,u in enumerate(np.abs(uu)):
        k=min(np.searchsorted(b,u),4); a=0 if k==0 else b[k-1]; t=(u-a)/(b[k]-a); l=np.abs(2*t-1); mm=min(t,1-t)*larg[k]
        orlo=0.34+0.09*l**2; taglio=0.975-(0.05 if k!=2 else 0.10)*l**3-(0.02 if k==1 else 0)                  # gengiva ad arco, bordo arrotondato
        c=colletto+(smalto-colletto)*ss(0,0.30,q-orlo)[:,None]; c=c*(1-0.10*ss(0.80,1.0,q))[:,None]
        c=c*(0.90+0.10*(1-l**2)); fessura=0.10+0.16*ss(0.62,1.0,q); c=c*(1-0.80*np.exp(-(mm/fessura)**2))[:,None]      # fra un dente e l'altro
        c=geng+(c-geng)*ss(-0.02,0.02,q-orlo)[:,None]; c=buio+(c-buio)*(1-ss(-0.02,0.015,q-taglio))[:,None]
        D2[meta*128:(meta+1)*128,i]=c*(1-0.55*u**1.6)
for ma,im2,ro in ((m,tex('bocca',inn),0.35),(m2,tex('denti',D2[::-1]),0.25)):
    ma.use_nodes=True; nt=ma.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=im2; p=nt.nodes['Principled BSDF']; nt.links.new(t.outputs[0],p.inputs['Base Color']); p.inputs['Roughness'].default_value=ro; ma.use_backface_culling=False
bpy.ops.wm.save_as_mainfile(filepath=USCITA,compress=False)

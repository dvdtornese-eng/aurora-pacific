"""Navi senza ponte di volo (cacciatorpediniere): la chiama prepara_nave.py quando la ricetta non ha «ponte».

La forma è tutta dell'originale di Meshy. Le torri si staccano con un taglio booleano (risolutore MANIFOLD: l'originale è
chiuso), col perno al centro della barbetta: sotto resta il piano di taglio, chiuso, che si vede solo quando la torre gira.
Un solo materiale, «vernice».
"""
import json
import os

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image

import base as B
from consegna import consegna
from prepara_nave import MEZZI, _scatola, dentro_scatole, grandi_pezzi, raddrizza, spoglio


def saldato(o, soglia=1e-4):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=soglia)
    bm.to_mesh(o.data)
    bm.free()
    return o


def cubo(q):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    a = Vector((q['x'][0], q['y'][0], q['z'][0]))
    b = Vector((q['x'][1], q['y'][1], q['z'][1]))
    for v in bm.verts:
        v.co = Vector([a[i] if v.co[i] < 0 else b[i] for i in range(3)])
    m = bpy.data.meshes.new('cubo')
    bm.to_mesh(m)
    bm.free()
    o = bpy.data.objects.new('cubo', m)
    bpy.context.scene.collection.objects.link(o)
    return o


def booleano(o, altro, cosa):
    B.applica(o, 'BOOLEAN', operation=cosa, solver='MANIFOLD', object=altro)


def pulito(o, soglia):
    """via le briciole staccate"""
    B.applica(o, 'TRIANGULATE')
    q = B.leggi(o)
    t = grandi_pezzi(q, soglia)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.faces.ensure_lookup_table()
    if len(bm.faces) == len(t):
        bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.flatnonzero(~t)], context='FACES')
        bm.to_mesh(o.data)
    bm.free()
    B.di(o.name, (~t).sum(), 'triangoli di briciole tolti')


def forma(r, a, lav):
    B.vuota()
    grezzo, mat = B.importa(a.originale)
    B.di('originale', len(grezzo.t), 'triangoli')
    m = raddrizza(grezzo, r)
    B.di('misure', np.ptp(m.v, axis=0).round(2), 'min', m.v.min(0).round(2))
    img = next(n.image for n in mat.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image.colorspace_settings.name == 'sRGB')
    em = B.materiale_emette('originale', img=img)
    scafo = saldato(m.crea('Scafo_alto', em))
    if 'togli' in r:                                             # per esempio la bandiera con scritte inventate
        for q in r['togli']:
            c = cubo(q)
            booleano(scafo, c, 'DIFFERENCE')
            bpy.data.objects.remove(c)
    alti = []
    for i, t in enumerate(r['torri']):
        o = scafo.copy()
        o.data = scafo.data.copy()
        o.name = f'Torre_{i + 1}_alto'
        bpy.context.scene.collection.objects.link(o)
        c = cubo(t)
        booleano(o, c, 'INTERSECT')
        booleano(scafo, c, 'DIFFERENCE')
        bpy.data.objects.remove(c)
        for q in t.get('taglia', []):                            # canne doppie inventate dall'originale
            c = cubo(q)
            booleano(o, c, 'DIFFERENCE')
            bpy.data.objects.remove(c)
        pulito(o, 1.0)
        alti.append(o)
        q = B.leggi(o)
        B.di(o.name, len(q.t), 'triangoli', q.v.min(0).round(1), q.v.max(0).round(1))
    pulito(scafo, 1.0)
    f = .35 if a.prova else 1
    basso = []
    for k, (o, quanti) in enumerate([(scafo, r['triangoli']['scafo'])] + [(o, r['triangoli']['torre']) for o in alti]):
        q = B.leggi(o)
        x = B.Maglia(q.v, q.t).crea('Nave' if k == 0 else f'Torre_{k}')
        B.di(x.name, B.riduci(x, int(quanti * f)), 'triangoli')
        n = x.data.attributes.new('parte', 'INT', 'FACE')
        n.data.foreach_set('value', np.full(len(x.data.polygons), k, np.int32))
        basso.append(x)
    nave = B.fondi(basso, 'Nave')
    nave.data.materials.clear()
    nave.data.materials.append(B.materiale('Nave'))
    B.srotola(nave, a.lato)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=f'{lav}/forma.blend')
    B.di('forma: vicino', B.triangoli(nave), 'triangoli')


def dipingi(r, a, lav):
    c = np.load(f'{lav}/colore.npy').astype(np.float32)
    p = np.load(f'{lav}/posto.npy')
    ao = np.load(f'{lav}/ombra.npy').astype(np.float32)
    pieno = np.load(f'{lav}/pieno.npy')
    bpy.ops.wm.open_mainfile(filepath=f'{lav}/forma.blend')
    su = B.cuoci(bpy.data.objects['Nave'], 'NORMAL', a.lato, spazio='OBJECT')[..., 2] * 2 - 1
    L = r['livrea']
    z = p[..., 2]
    lum = c @ np.array([.2126, .7152, .0722], np.float32)
    medio = B.sfoca(lum, 24) + 1e-3
    dett = np.clip(lum / medio, .6, 1.5) ** .6
    grana = B.rumore(p, [5, 8, 3], 3) * .6 + B.rumore(p, [1.2, 1.8, 1], 4) * .4
    col = np.broadcast_to(B.srgb(L['sotto_acqua']), c.shape).copy()

    def tinta(col, k, colore):
        return col + (B.srgb(colore) - col) * k[..., None]
    for fa in L['fasce']:
        col = tinta(col, np.clip((z - fa['da']) / .04 + .5, 0, 1), fa['colore'])
    # la coperta: o dove Meshy l'ha dipinta di legno/linoleum, o tutto ciò che guarda in su
    q = L['coperta']
    if q['dove'] == 'bruno':
        k = (c[..., 0] > c[..., 2] * 1.7) & (c[..., 0] > c[..., 1] * 1.15) & (z > q['sopra'])
    else:
        k = (su > .9) & (z > q['sopra']) & (z < q['sotto'])
    col = tinta(col, k.astype(np.float32), q['colore'])
    for t in r['torri']:                                         # il piano scoperto dal taglio, sotto ogni torre
        k = dentro_scatole(p.reshape(-1, 3), [{'x': t['x'], 'y': t['y'], 'z': [t['z'][0] - .03, t['z'][0] + .03]}]).reshape(z.shape)
        col[k & (su > .9)] = B.srgb(q['colore'])
    for n in r.get('chiari', []):                                # numeri sullo scafo, già nell'originale
        k = dentro_scatole(p.reshape(-1, 3), [n]).reshape(z.shape) & (lum > n['soglia'])
        col[k] = B.srgb(n['colore'])
    for n in r.get('tinte', []):
        k = dentro_scatole(p.reshape(-1, 3), [n]).reshape(z.shape)
        col[k] = B.srgb(n['colore'])
    sale = np.clip(1 - abs(z - .8) / 1.4, 0, 1) * B.rumore(p, [2, 4, .8], 7) ** 2
    col += (B.srgb('#A9B0B2') - col) * (sale * .3)[..., None]
    cola = B.rumore(p, [.3, .3, 4.0], 11) * B.rumore(p, [3, 4, 5], 12)
    rug = np.clip((cola - .55) * 6, 0, 1) * np.clip((z + .3) / .6, 0, 1) * np.clip(1.1 - ao, 0, .8)
    col += (B.srgb('#5A3A26') - col) * (rug * .5)[..., None]
    col *= (dett * (.90 + grana * .20) * (.72 + .28 * ao))[..., None]
    B.salva(col, f'{lav}/tex/colore.webp')
    ruv = np.clip(.62 + (grana - .5) * .16 + rug * .2, .3, .95)
    B.salva(np.stack([ao, ruv, np.zeros_like(ruv)], -1), f'{lav}/tex/orm.webp', True, 88)
    nn = np.load(f'{lav}/normali.npy').astype(np.float32)
    nn[~pieno] = (.5, .5, 1)
    B.salva(nn, f'{lav}/tex/normali.webp', True, 92)


def parte(nave, k, nome):
    """copia di «nave» con le sole facce della parte k"""
    o = nave.copy()
    o.data = nave.data.copy()
    o.name = o.data.name = nome
    bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    strato = bm.faces.layers.int['parte']
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[strato] != k], context='FACES')
    bm.to_mesh(o.data)
    bm.free()
    o.data.attributes.remove(o.data.attributes['parte'])
    o.data.validate(clean_customdata=False)
    return o


def esporta(r, a, lav):
    bpy.ops.wm.open_mainfile(filepath=f'{lav}/forma.blend')
    nave = bpy.data.objects['Nave']
    for o in list(bpy.data.objects):
        if o != nave:
            bpy.data.objects.remove(o)
    nave.data.materials[0] = spoglio('vernice')
    pezzi = [parte(nave, 0, 'Scafo')]
    torri = []
    for i, t in enumerate(r['torri']):
        o = parte(nave, i + 1, f'Torre_{i + 1}')
        k = Vector((t['perno'][0], t['perno'][1], t['z'][0]))
        o.data.transform(Matrix.Translation(-k))
        if t.get('gira'):                                        # a riposo le torri di poppa guardano indietro
            o.data.transform(Matrix.Rotation(np.radians(t['gira']), 4, 'Z'))
        o.location = k
        pezzi.append(o)
        torri.append({'nome': o.name, 'centro': B.gioco(k), 'guarda': t['guarda']})
    bpy.data.objects.remove(nave)
    bpy.context.view_layer.update()
    T = f'{lav}/tex/'
    fuori = os.path.join(MEZZI, r['id']) if not a.prova else f'{lav}/uscita'
    os.makedirs(fuori, exist_ok=True)
    B.esporta(pezzi, f'{fuori}/{r["id"]}.glb')
    vicino = sum(B.triangoli(o) for o in pezzi)
    scatola = _scatola(pezzi)

    copie = []
    for o in pezzi:
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        B.solo(c)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        copie.append(c)
    corpo = B.fondi(copie, 'Corpo')
    B.solo(corpo)
    B.applica(corpo, 'WELD', merge_threshold=r['lontano_unisci'])
    q = B.leggi(corpo)
    q = q.prendi(grandi_pezzi(q, r['lontano_togli_sotto']))
    bpy.data.objects.remove(corpo)
    lont = q.crea('Lontano')
    B.riduci(lont, r['triangoli']['lontano'] - 50, r['lontano_unisci'])
    lato = r['texture']['lontano']
    lont.data.materials.append(spoglio('lontano'))
    B.srotola(lont, lato, 66, 3)
    em = B.materiale_emette('e_vernice', img=B.immagine(T + 'colore.webp'))
    for o in pezzi:
        o.data.materials[0] = em
    px = B.cuoci(lont, 'EMIT', lato, pezzi, .5, 2.0, 4, 4)
    B.salva(px[..., :3], T + 'lontano_colore.webp')
    lont.data.materials[0] = spoglio('lontano')
    lont.data.validate(clean_customdata=False)
    B.esporta([lont], f'{fuori}/{r["id"]}_lontano.glb')
    lontano = B.triangoli(lont)
    for f in ('colore', 'orm', 'normali', 'lontano_colore'):
        i = Image.open(f'{T}{f}.webp')
        q = 90 if f != 'orm' else 84
        i.save(f'{fuori}/{r["id"]}_{f}.webp', quality=q, method=5)
        if f != 'lontano_colore':
            i.resize((i.width // 2, i.height // 2), Image.LANCZOS).save(f'{fuori}/{r["id"]}_{f}_telefono.webp', quality=q, method=5)

    s = {k: r[k] for k in ('id', 'categoria', 'nome', 'versione')}
    s['misure'] = [round(scatola[1][k] - scatola[0][k], 2) for k in range(3)]
    s['scatola'] = scatola
    s.update(scena=f'res://mezzi/navi/{r["id"]}/{r["id"]}.tscn', dal=r['dal'], al=r['al'], licenza=r['licenza'],
             triangoli={'vicino': vicino, 'lontano': lontano}, texture_px=a.lato, uso=r['uso'])
    s['materiali'] = ['vernice']
    s['lontano_da'] = r['lontano_da']
    s['pescaggio'] = r['misure']['pescaggio']
    s['torri'] = torri
    s['punti'] = {k: [B.gioco(q) for q in v] for k, v in r['punti'].items()}
    s['da_rifare'] = r.get('da_rifare', [])
    s['fonti'] = r['fonti']
    B.scrivi_json(f'{fuori}/scheda.json', s)
    consegna(fuori, r)
    B.di(f'vicino {vicino}, lontano {lontano} triangoli')

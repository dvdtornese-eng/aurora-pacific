"""Il carrello animato dell'originale, montato su un aereo già cotto (F4F: la catena dei «solidi» l'aveva fuso chiuso nella fusoliera).

  python carrello_vivo.py ORIGINALE.glb ../../mezzi/aerei/f4f ricette/f4f.json

Voce «carrello_vivo» della ricetta (metri, sistema del gioco):
  posa         [A, t]: gioco = A · originale + t, con l'originale come lo apre Blender (misurata con i punti più vicini, scarto 4 mm)
  posa_al      il fotogramma dell'originale in cui vale la posa
  fermo        il pezzo dell'originale che resta fermo (gli altri si muovono rispetto a lui)
  chiuso, giu  i fotogrammi dell'originale: ruote dentro, ruote giù
  nodi         nome nel gioco → inizio dei nomi dei pezzi dell'originale che si muovono insieme
  triangoli    inizio del nome → quota da tenere (gli altri pezzi interi)
  texture      materiale → [x, y, lato] del quadrato libero nella texture dell'aereo dove copiare quella dell'originale
  tinta        materiale → quanto scurire il suo colore (1 = com'è): il bianco dell'originale in volo abbaglia
  portelli     i nodi che sono pelle: la faccia di fuori prende la vernice della pancia più indietro di «pancia» metri,
               quella di dentro il punto (u, v) «vano» della texture

Toglie dalla fusoliera ciò che nell'originale è carrello, mette i pezzi veri con la loro texture e scrive l'animazione «carrello» (0 = su).
Si può rifare da capo solo sull'aereo appena cotto: se i nodi ci sono già si ferma.
"""
import io
import json
import struct
import sys
from pathlib import Path

import bpy
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

from cruscotto import Glb
from ritocca import conta, liscia, salva

SECONDI = 2.0
CASO = np.random.default_rng(1)


def immagini(file):
    """materiale → (colore, orm, normali) come sono dentro il .glb"""
    d = Path(file).read_bytes(); n = struct.unpack('<I', d[12:16])[0]; g = json.loads(d[20:20 + n]); corpo = d[28 + n:]

    def apri(t):
        v = g['bufferViews'][g['images'][g['textures'][t['index']]['source']]['bufferView']]; i = v.get('byteOffset', 0)
        return Image.open(io.BytesIO(corpo[i:i + v['byteLength']])).convert('RGB')
    return {m['name']: lambda m=m: (apri(m['pbrMetallicRoughness']['baseColorTexture']), apri(m['pbrMetallicRoughness']['metallicRoughnessTexture']), apri(m['normalTexture']))
            for m in g['materials']}


def leggi(o, porta, quota=1.0):
    """triangoli (vertici e uv come nel glTF) di un pezzo portato nel sistema del gioco, ridotti alla quota chiesta"""
    if quota < 1.0:
        r = o.modifiers.new('riduci', 'DECIMATE'); r.ratio = quota
    m = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); m.calc_loop_triangles()
    v = np.array([p.co[:] for p in m.vertices]) @ porta[:3, :3].T + porta[:3, 3]; u = np.array([p.uv[:] for p in m.uv_layers[0].data]); u[:, 1] = 1 - u[:, 1]
    P = v[np.array([t.vertices[:] for t in m.loop_triangles])]; U = u[np.array([t.loops[:] for t in m.loop_triangles])]
    if np.linalg.det(porta[:3, :3]) < 0: P, U = P[:, ::-1], U[:, ::-1]
    for r in list(o.modifiers): o.modifiers.remove(r)
    return P, U


def normali(P):
    n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); a = np.linalg.norm(n, axis=1); return n / (a[:, None] + 1e-15), a


def campioni(P, quanti):
    a = normali(P)[1]; f = CASO.choice(len(P), quanti, p=a / a.sum()); r = CASO.dirichlet((1, 1, 1), quanti); return (r[:, :, None] * P[f]).sum(1)


def quaternione(R):
    from mathutils import Matrix
    q = Matrix(R.tolist()).to_quaternion(); return [q.x, q.y, q.z, q.w]


def occupato(g, corpo, x, y, l, lato):
    """qualche faccia che resta usa già quel quadrato della texture? (22/12: le ruote erano finite dipinte sotto il piano di coda)"""
    from PIL import ImageDraw
    im = Image.new('1', (l, l)); penna = ImageDraw.Draw(im)
    for mesh in g.j['meshes']:
        for p in mesh['primitives']:
            if p['material'] != corpo['material']: continue
            t = g.dati[p['attributes']['TEXCOORD_0']][g.dati[p['indices']].reshape(-1, 3)] * lato - (x, y)
            for q in t[((t.max(1) > 0) & (t.min(1) < l)).all(1)]: penna.polygon([tuple(k) for k in q], fill=1, outline=1)
    return im.getbbox() is not None


def dove_uv(P, T, UT):
    """uv dei triangoli P stesi sulla pelle T: ognuno prende la pianta (affine) del triangolo di pelle vicino da cui sborda meno"""
    vicini = cKDTree(T.mean(1)).query(P.mean(1), 32)[1]; meglio = None
    for vicino in vicini.T:
        t, u = T[vicino], UT[vicino]; e1, e2 = t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]; d = P - t[:, None, 0]
        a, b, c = (e1 * e1).sum(1), (e1 * e2).sum(1), (e2 * e2).sum(1); p, q = np.einsum('fkc,fc->fk', d, e1), np.einsum('fkc,fc->fk', d, e2); det = np.maximum(a * c - b * b, 1e-14)[:, None]
        s, r = (c[:, None] * p - b[:, None] * q) / det, (a[:, None] * q - b[:, None] * p) / det
        esce = np.maximum(0, -np.stack([s, r, 1 - s - r])).sum((0, 2))          # quanto il triangolo sborda da quello di pelle
        uv = u[:, None, 0] + s[..., None] * (u[:, 1] - u[:, 0])[:, None] + r[..., None] * (u[:, 2] - u[:, 0])[:, None]
        if meglio is None: meglio, resto = uv, esce
        else: k = esce < resto; meglio[k], resto[k] = uv[k], esce[k]
    return meglio


def monta(originale, cartella, ricetta):
    nome, v = ricetta['id'], ricetta['carrello_vivo']; glb = cartella / f'{nome}.glb'; g = Glb(glb)
    if any(n['name'] in v['nodi'] for n in g.j['nodes']): sys.exit(f'{glb}: il carrello c\'è già, si parte dall\'aereo appena cotto')
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=str(originale)); s = bpy.context.scene
    A, t = np.array(v['posa'][0]), np.array(v['posa'][1]); gioco = np.eye(4); gioco[:3, :3], gioco[:3, 3] = A, t
    fermo = bpy.data.objects[v['fermo']]; pezzi = {k: [o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith(tuple(q))] for k, q in v['nodi'].items()}
    passi = range(v['chiuso'], v['giu'] - 1, -1); pose = {}; s.frame_set(v['posa_al']); base = gioco @ np.array(fermo.matrix_world)
    for f in passi:
        s.frame_set(f); porta = base @ np.linalg.inv(np.array(fermo.matrix_world))
        for k, q in pezzi.items(): pose.setdefault(k, []).append(porta @ np.array(q[0].matrix_world))
    s.frame_set(v['chiuso']); qui = base @ np.linalg.inv(np.array(fermo.matrix_world))

    # la fusoliera senza le facce che nell'originale sono carrello
    corpo = g.j['meshes'][next(n for n in g.j['nodes'] if n['name'] == 'Corpo')['mesh']]['primitives'][0]; at = corpo['attributes']
    I = g.dati[corpo['indices']].reshape(-1, 3); C = g.dati[at['POSITION']][I].astype(float); UC = g.dati[at['TEXCOORD_0']][I].astype(float)
    interi = {o: leggi(o, qui @ np.array(o.matrix_world))[0] for q in pezzi.values() for o in q}
    mosso = cKDTree(np.concatenate([campioni(P, 15000) for P in interi.values()])); resta = cKDTree(campioni(leggi(fermo, base)[0], 700000))
    tutti = np.concatenate(list(interi.values())).reshape(-1, 3); zona = ((C.mean(1) > tutti.min(0) - .1) & (C.mean(1) < tutti.max(0) + .1)).all(1)
    w = np.array([[.6, .2, .2], [.2, .6, .2], [.2, .2, .6], [1 / 3] * 3, [.8, .1, .1], [.1, .8, .1], [.1, .1, .8]]); S = np.einsum('sk,fkc->fsc', w, C[zona])
    da, dr = mosso.query(S)[0], resta.query(S)[0]; via = np.zeros(len(I), bool); via[np.flatnonzero(zona)] = ((da < dr) & (da < .02)).mean(1) > .5
    corpo['indices'] = g.nuovo(I[~via].ravel(), 'SCALAR'); print(f'{nome}: tolte {via.sum()} facce dalla fusoliera')
    nC, aC = normali(C); fuori = ~via & (nC[:, 1] < -.3) & (aC > 0)

    for m, (x, y, l) in v['texture'].items():
        if occupato(g, corpo, x, y, l, Image.open(cartella / f'{nome}_colore.webp').width): sys.exit(f'{m}: il quadrato {x}, {y}, {l} copre la pelle di un altro pezzo')

    # texture: i quadrati liberi prendono le immagini dell'originale
    leggere = immagini(originale); copie = {m: leggere[m]() for m in v['texture']}
    for m, k in v.get('tinta', {}).items(): copie[m] = (copie[m][0].point(lambda q, k=k: round(q * k)), *copie[m][1:])
    livree = [f for f in sorted(cartella.glob(f'{nome}*_colore.webp')) if 'lontano' not in f.name]
    lato = Image.open(livree[0]).width; bordo = 8
    for quale, file in [(0, livree), (1, [cartella / f'{nome}_orm.webp']), (2, [cartella / f'{nome}_normali.webp'])]:
        for f in file:
            img = Image.open(f).convert('RGB')
            for m, q in v['texture'].items():          # la mappa delle ombre può essere più piccola del colore: stesso posto in proporzione
                x, y, l, b = [n * img.width // lato for n in (*q, bordo)]
                dentro = np.asarray(copie[m][quale].resize((l - 2 * b,) * 2, Image.LANCZOS)); img.paste(Image.fromarray(np.pad(dentro, ((b, b), (b, b), (0, 0)), 'edge')), (x, y))
            salva(img, f, quale == 2 and ricetta.get('normali_esatte'))

    tempo = g.nuovo(np.linspace(0, SECONDI, len(passi), dtype=np.float32)[:, None], 'SCALAR'); g.j['accessors'][tempo] |= {'min': [0.0], 'max': [SECONDI]}
    canali, curve, facce = [], [], 0
    for k, q in pezzi.items():
        P, U = [], []
        for o in q:
            quota = next((x for i, x in v['triangoli'].items() if o.name.startswith(i)), 1.0); p, u = leggi(o, qui @ np.array(o.matrix_world), quota)
            if k in v['portelli']:
                n = normali(p)[0]; pancia = fuori & (C.mean(1)[:, 2] > tutti[:, 2].min() + v['pancia'] - .1) & (C.mean(1)[:, 2] < tutti[:, 2].max() + v['pancia'] + .1)
                u = dove_uv(p + [0, 0, v['pancia']], C[pancia], UC[pancia]); interno = n[:, 1] > .3; u[interno] = v['vano'] + np.array([[0, 0], [2e-4, 0], [0, 2e-4]])
            else:
                x, y, l = v['texture'][o.material_slots[0].material.name.split('.')[0]]; u = (np.array([x, y]) + bordo + u * (l - 2 * bordo)) / lato
            P.append(p); U.append(u)
        P, U = np.concatenate(P), np.concatenate(U); perno = (P.reshape(-1, 3).max(0) + P.reshape(-1, 3).min(0)) / 2; facce += len(P); i0 = np.linalg.inv(pose[k][0]); giri, posti = [], []
        for m in pose[k]:
            d = m @ i0; a, _, b = np.linalg.svd(d[:3, :3]); giri.append(quaternione(a @ b)); posti.append(d[:3, :3] @ perno + d[:3, 3])
        N = np.repeat(normali(P)[0], 3, 0)
        prim = {'attributes': {'POSITION': g.nuovo((P.reshape(-1, 3) - perno).astype(np.float32), 'VEC3'), 'NORMAL': g.nuovo(N.astype(np.float32), 'VEC3'), 'TEXCOORD_0': g.nuovo(U.reshape(-1, 2).astype(np.float32), 'VEC2')},
                'indices': g.nuovo(np.arange(len(P) * 3).astype(np.uint16), 'SCALAR'), 'material': corpo['material']}
        g.j['meshes'].append({'name': k, 'primitives': [prim]}); g.j['nodes'].append({'name': k, 'mesh': len(g.j['meshes']) - 1, 'translation': perno.tolist()})
        g.j['scenes'][0]['nodes'].append(len(g.j['nodes']) - 1)
        for che, dati, tipo in (('translation', posti, 'VEC3'), ('rotation', giri, 'VEC4')):
            curve.append({'input': tempo, 'output': g.nuovo(np.array(dati, np.float32), tipo), 'interpolation': 'LINEAR'}); canali.append({'sampler': len(curve) - 1, 'target': {'node': len(g.j['nodes']) - 1, 'path': che}})
    g.j.setdefault('animations', []).append({'name': 'carrello', 'channels': canali, 'samplers': curve}); g.scrivi(glb)
    print(f'{nome}: {facce} facce nuove, {liscia(glb, {n.split("_")[0] for n in v["nodi"]}, 40)} con la luce rifatta'); conta(glb, cartella / 'scheda.json')


if __name__ == '__main__':
    monta(Path(sys.argv[1]), Path(sys.argv[2]), json.loads(Path(sys.argv[3]).read_text()))

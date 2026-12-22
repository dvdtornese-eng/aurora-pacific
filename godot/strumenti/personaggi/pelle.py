# La pelle dei volti: dove sta sul busto di Meshy, che colore ha, come risponde alla luce. E le luci del palco. Lo usano dividi.py e cuoci_luce.py.
# Meshy dipinge la faccia come il resto: macchie di luce e d'ombra già dentro il colore, tinta uguale dappertutto. Qui le macchie si tolgono, ogni
# zona prende il suo tono (sangue vicino alla pelle su naso e guance, barba fredda sul mento) e si aggiungono pori, chiazze, barba e sopracciglia.
import bpy, numpy as np, scipy.sparse as sp, scipy.sparse.linalg as spl
from mathutils import Vector
from scipy.spatial import cKDTree

# misure in metri dalla cima del casco: OZ quanto il volto è più basso di quello americano, z0 linea delle labbra, zocc occhi (come in volto.py)
VOLTI = {
    'usa': dict(OZ=0, z0=-0.1900, zocc=-0.1287, occhi=[-0.0315, 0.0325], ciglia=-.115, barba=.55,
                base=(.545, .345, .250), guance=(.545, .285, .205), fronte=(.565, .365, .262), mento=(.455, .305, .235),
                collo=(.50, .295, .215), labbra=(.385, .185, .150)),
    'giap': dict(OZ=-0.026, z0=-0.2160, zocc=-0.1420, occhi=[-0.0340, 0.0333], ciglia=-.1235, barba=.22,
                 base=(.51, .335, .225), guance=(.505, .285, .190), fronte=(.525, .350, .235), mento=(.455, .305, .215),
                 collo=(.475, .295, .200), labbra=(.36, .185, .145)),
}
SOLE = (.95, -.70, .45)     # da dove arriva la luce principale, rispetto al volto: la stessa CHIAVE di personaggi/palco/luce.gdshaderinc


def liscio(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def lineare(c):
    return np.where(c < .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def _punti(o):
    """posizioni, normali, spigoli e colore (come sta scritto nella texture) di ogni punto del busto"""
    me = o.data
    n = len(me.vertices)
    co, no = np.empty(n * 3, np.float32), np.empty(n * 3, np.float32)
    me.vertices.foreach_get('co', co)
    me.vertices.foreach_get('normal', no)
    ed = np.empty(len(me.edges) * 2, np.int32)
    me.edges.foreach_get('vertices', ed)
    im = bpy.data.images['Image_0']
    W, H = im.size
    px = np.empty(W * H * 4, np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(H, W, 4)[:, :, :3]
    uv, lv = np.empty(len(me.loops) * 2, np.float32), np.empty(len(me.loops), np.int32)
    me.uv_layers[0].data.foreach_get('uv', uv)
    me.loops.foreach_get('vertex_index', lv)
    uv = uv.reshape(-1, 2)
    c = np.zeros((n, 3))
    c[lv] = px[(uv[:, 1] * H).astype(int) % H, (uv[:, 0] * W).astype(int) % W]
    co = co.reshape(-1, 3).astype(float)
    # il .glb di Meshy ha i punti doppi lungo i tagli della mappa: qui si ricuciono, se no la pelle è fatta a toppe
    ed = np.r_[ed.reshape(-1, 2), cKDTree(co).query_pairs(2e-6, output_type='ndarray').astype(np.int32)]
    return co, no.reshape(-1, 3), ed, c


def _maglia(ed, w, n):
    """la matrice con cui un valore scorre lungo la maglia: w è quanto è facile passare per ogni spigolo"""
    A = sp.coo_matrix((np.r_[w, w], (np.r_[ed[:, 0], ed[:, 1]], np.r_[ed[:, 1], ed[:, 0]])), shape=(n, n)).tocsr()
    return sp.diags(np.asarray(A.sum(1)).ravel() + 1e-9) - A


def maschera(o, chi):
    """quanto ogni punto è pelle, da 0 a 1: si parte da punti sicuri e si cammina, fermandosi dove cambia colore o c'è una piega"""
    co, no, ed, c = _punti(o)
    n = len(co)
    lg = np.log(c + 0.04)
    dc = np.linalg.norm(lg[ed[:, 0]] - lg[ed[:, 1]], axis=1)
    dn = 1 - (no[ed[:, 0]] * no[ed[:, 1]]).sum(1)
    le = np.linalg.norm(co[ed[:, 0]] - co[ed[:, 1]], axis=1) + 1e-5
    cucito = le < 1e-4
    w = np.exp(-(np.where(cucito, 0, dc) / 0.10) ** 2 - np.where(cucito, 0, dn) / 0.12) / np.maximum(le, 3e-4) * 1e-3 + 1e-5
    L = _maglia(ed, w, n)
    x, y, z = co.T
    z = z - VOLTI[chi]['OZ']
    lum = c.mean(1)
    sat = (c.max(1) - c.min(1)) / (c.max(1) + 1e-5)
    val = np.full(n, np.nan)
    val[(np.abs(x) < 0.050) & (z > -0.232) & (z < -0.105) & (y < -0.055)] = 1                       # il viso
    val[(np.abs(x) < 0.022) & (z > -0.300) & (z < -0.245) & (y < 0.0) & (y > -0.07)] = 1            # la gola
    if chi == 'giap':                                                                              # sciarpa di seta e sottogola: niente collo in vista
        val[(np.abs(x) < 0.022) & (z < -0.235)] = 0
        val[(sat < .16) & (lum > .55) & (z < -0.225)] = 0
        val[(lum < .27) & (z < -.215)] = 0
        val[z < -0.262] = 0
    val[((lum < 0.20) & (np.abs(x) > 0.058)) | (z > -0.080) | (np.abs(x) > 0.078) | (z < -0.40) | ((np.abs(x) > 0.05) & (z < -0.30)) | (y > 0.03)] = 0
    noti = ~np.isnan(val)
    r = np.where(noti, val, 0)
    Li = L[~noti][:, ~noti].tocsr()
    r[~noti], info = spl.cg(Li, -(L[~noti] @ r), rtol=1e-5, maxiter=3000, M=sp.diags(1 / Li.diagonal()))
    print('maschera della pelle:', int((r > .5).sum()), 'punti, conto', 'finito' if info == 0 else 'NON finito')
    return r


def prepara(o, chi, p):
    """scrive sui punti del busto: Corr (di quanto cambiare il colore di Meshy), Zone (pelle, barba, sopracciglia), Ruvida"""
    C = VOLTI[chi]
    co, _, ed, c = _punti(o)
    n = len(co)
    c = lineare(c.clip(0, 1))
    p = liscio(.35, .65, p)
    x, y, z = co.T
    z = z - C['OZ']
    zL, zE, zB = (C[k] - C['OZ'] for k in ('z0', 'zocc', 'ciglia'))
    macchia = lambda cx, cz, rx, rz, forte=1: np.exp(-(((x - cx) / rx) ** 2 + ((z - cz) / rz) ** 2) ** forte)
    due = lambda cx, cz, rx, rz: np.exp(-(((np.abs(x) - cx) / rx) ** 2 + ((z - cz) / rz) ** 2))
    labbra = macchia(0, zL - .001, .027, .0075, 2)
    arco = sum(macchia(ox, zB, .022, .006, 2) for ox in C['occhi'])
    occhi = sum(macchia(ox, zE, .018, .007, 2) for ox in C['occhi'])
    # le macchie di luce dipinte: una media pesata che scorre sulla maglia, non nello spazio, e salta labbra, occhi e sopracciglia
    peso = p * (1 - .97 * np.clip(labbra + arco + occhi, 0, 1)) + 1e-4
    le = np.linalg.norm(co[ed[:, 0]] - co[ed[:, 1]], axis=1) + 1e-5
    L = _maglia(ed, (np.minimum(p[ed[:, 0]], p[ed[:, 1]]) + 1e-4) / np.maximum(le, 3e-4), n)
    M = sp.diags(peso) + L * .011 ** 2 / le.mean()
    lg = np.log(c + .01)
    basso = np.stack([spl.cg(M, peso * lg[:, k], rtol=1e-4, maxiter=800, M=sp.diags(1 / M.diagonal()))[0] for k in range(3)], 1)
    # i toni di una faccia, zona per zona
    guance = np.clip(.95 * due(.040, zL + .034, .020, .016) + .95 * macchia(0, zL + .028, .013, .013) + .5 * macchia(0, zL + .045, .012, .02), 0, 1)
    fronte = liscio(zE + .018, zE + .035, z)
    sotto_il_mento = liscio(-.262, -.245, z)
    barba = liscio(zL + .022, zL + .008, z) * liscio(.016, .024, np.maximum(np.abs(x), np.where(z < zL - .006, .05, 0)) + .012 * (z > zL + .004)) * sotto_il_mento
    barba = np.maximum(barba, liscio(zL + .016, zL + .010, z) * liscio(zL + .004, zL + .007, z) * liscio(.032, .024, np.abs(x)))    # baffi
    barba = np.maximum(barba, liscio(.05, .056, np.abs(x)) * liscio(zL + .05, zL + .02, z) * sotto_il_mento)                         # basette
    collo = liscio(-.245, -.262, z)
    T = np.log(np.array(C['base'])) * np.ones((n, 1))
    for m, k in ((fronte, 'fronte'), (barba * .75, 'mento'), (guance * .9, 'guance'), (collo, 'collo')):
        T = T * (1 - m[:, None]) + np.log(np.array(C[k])) * m[:, None]
    occhiaie = sum(macchia(ox * .93, zE - .0095, .015, .0055) for ox in C['occhi'])
    T += occhiaie[:, None] * np.array([-.16, -.22, -.12])
    rosse = np.clip(labbra, 0, 1) * liscio(.0275, .024, np.abs(x))
    T = T * (1 - rosse[:, None] * .85) + np.log(np.array(C['labbra'])) * rosse[:, None] * .85
    resta = .16         # di ciò che ha dipinto Meshy resta un sesto: se no la faccia è di gomma
    corr = np.exp(np.clip((T - basso * (1 - resta) - resta * basso[p > .9].mean(0)) * p[:, None], -1.6, 1.6))
    peli = np.clip(arco, 0, 1) * liscio(.75, .45, c.mean(1) / np.exp(basso).mean(1))
    for nome, v in (('Corr', corr), ('Zone', np.stack([p, barba * p * C['barba'], peli], 1))):
        o.data.attributes.new(nome, 'FLOAT_COLOR', 'POINT').data.foreach_set('color', np.c_[v, np.ones(n)].astype(np.float32).ravel())
    # naso, fronte e labbra più unti, guance e barba più opache
    ruvida = .50 - .08 * fronte - .13 * macchia(0, zL + .034, .016, .03) - .10 * rosse + .05 * barba - .05 * due(.030, zL + .052, .014, .008)
    o.data.attributes.new('Ruvida', 'FLOAT', 'POINT').data.foreach_set('value', ruvida.astype(np.float32))


def materiale(o):
    """il materiale di Meshy con la pelle vera dove Zone dice pelle. Senza riflessi: quelli li fa il gioco, qui si cuoce solo la luce diffusa"""
    nt = o.data.materials[0].node_tree
    lega = nt.links.new
    b = [n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'][0]
    entra = lambda nome: [l for l in nt.links if l.to_socket == b.inputs[nome]][0]
    colore, normali, ruvido = entra('Base Color').from_node, entra('Normal').from_node, entra('Roughness').from_socket

    def nodo(tipo, valori={}, **k):
        q = nt.nodes.new(tipo)
        for a, v in k.items():
            setattr(q, a, v)
        for a, v in valori.items():
            if isinstance(v, bpy.types.NodeSocket):
                lega(v, q.inputs[a])
            else:
                q.inputs[a].default_value = v
        return q

    conto = lambda op, a, c, taglia=False: nodo('ShaderNodeMath', {0: a, 1: c}, operation=op, use_clamp=taglia).outputs[0]
    posto = nodo('ShaderNodeTexCoord').outputs['Object']
    rumore = lambda scala, det=3, rug=.55: nodo('ShaderNodeTexNoise', {'Vector': posto, 'Scale': scala, 'Detail': det, 'Roughness': rug}).outputs[0]
    zone = nodo('ShaderNodeSeparateColor', {0: nodo('ShaderNodeAttribute', attribute_name='Zone').outputs['Color']})
    pelle, barba, peli = zone.outputs[0], zone.outputs[1], zone.outputs[2]
    corretto = nodo('ShaderNodeVectorMath', {0: colore.outputs[0], 1: nodo('ShaderNodeAttribute', attribute_name='Corr').outputs['Color']}, operation='MULTIPLY')
    # chiazze: il sangue non è uguale dappertutto, il rosso resta e verde e blu vanno su e giù
    largo, fine = conto('SUBTRACT', rumore(170), .5), conto('SUBTRACT', rumore(620, 2), .5)
    chiazze = nodo('ShaderNodeCombineColor', {i: conto('ADD', 1.0, conto('MULTIPLY', conto('ADD', conto('MULTIPLY', largo, a), conto('MULTIPLY', fine, c)), pelle))
                                             for i, (a, c) in enumerate(((.10, .10), (.42, .26), (.38, .24)))})
    chiazzato = nodo('ShaderNodeVectorMath', {0: corretto.outputs[0], 1: chiazze.outputs[0]}, operation='MULTIPLY')
    # barba di un giorno: punti scuri da mezzo millimetro
    punti = nodo('ShaderNodeTexVoronoi', {'Vector': posto, 'Scale': 1500}).outputs['Distance']
    punti = conto('MULTIPLY', conto('SUBTRACT', 1.0, conto('MULTIPLY', punti, 2.6), True), barba)
    con_barba = nodo('ShaderNodeMix', {'Factor': conto('MULTIPLY', punti, 1.15, True), 'A': chiazzato.outputs[0], 'B': (.045, .035, .032, 1)}, data_type='RGBA')
    # sopracciglia: peli sottili dove Meshy ha solo una macchia scura
    tirato = nodo('ShaderNodeMapping', {'Vector': posto, 'Scale': (420, 300, 2600)}).outputs[0]
    fili = nodo('ShaderNodeTexNoise', {'Vector': tirato, 'Scale': 1, 'Detail': 2}).outputs[0]
    buio = conto('SUBTRACT', 1.0, conto('MULTIPLY', peli, conto('SUBTRACT', conto('MULTIPLY', fili, 2.4), .55)))
    lega(nodo('ShaderNodeVectorMath', {0: con_barba.outputs['Result'], 'Scale': buio}, operation='SCALE').outputs[0], b.inputs['Base Color'])
    # pori e rughe sottili
    pori = conto('POWER', conto('MULTIPLY', nodo('ShaderNodeTexVoronoi', {'Vector': posto, 'Scale': 1050}).outputs['Distance'], 1.6, True), .6)
    rilievo = conto('ADD', conto('MULTIPLY', pori, .55), conto('MULTIPLY', rumore(900, 4, .7), .6))
    lega(nodo('ShaderNodeBump', {'Distance': .00055, 'Strength': conto('MULTIPLY', pelle, .85), 'Height': rilievo, 'Normal': normali.outputs[0]}).outputs[0], b.inputs['Normal'])
    # la luce entra nella pelle ed esce poco più in là, più rossa
    b.subsurface_method = 'RANDOM_WALK'
    lega(pelle, b.inputs['Subsurface Weight'])
    b.inputs['Subsurface Radius'].default_value = (1.0, .42, .26)
    b.inputs['Subsurface Scale'].default_value = .0015
    lega(nodo('ShaderNodeMix', {'Factor': pelle, 'A': ruvido, 'B': nodo('ShaderNodeAttribute', attribute_name='Ruvida').outputs['Fac']}, data_type='FLOAT').outputs['Result'], b.inputs['Roughness'])
    for l in [l for l in nt.links if l.to_socket == b.inputs['Metallic']]:
        nt.links.remove(l)
    b.inputs['Metallic'].default_value = 0
    b.inputs['Specular IOR Level'].default_value = 0


def luci(sc):
    """alba sul ponte: sole basso e morbido da destra, controluce freddo da dietro a sinistra, un riempimento appena, cielo sopra e legno sotto"""
    centro = Vector((0, -.03, -.17))
    for quanta, dove, larga, colore in ((21, SOLE, .30, (1, .80, .60)), (19, (-.80, .70, .45), .40, (.62, .80, 1)), (1.6, (-.9, -.9, .25), .9, (.62, .78, 1))):
        l = bpy.data.lights.new('l', 'AREA')
        l.energy, l.size, l.color = quanta, larga, colore
        x = bpy.data.objects.new('l', l)
        x.location = centro + Vector(dove)
        x.rotation_euler = (-Vector(dove)).to_track_quat('-Z', 'Y').to_euler()
        sc.collection.objects.link(x)
    w = sc.world = bpy.data.worlds.new('w')
    nt = w.node_tree
    cielo = nt.nodes['Background']
    cielo.inputs[1].default_value = .55
    alto = nt.nodes.new('ShaderNodeSeparateXYZ')
    da_uno = nt.nodes.new('ShaderNodeMapRange')
    da_uno.inputs[1].default_value = -1
    tinte = nt.nodes.new('ShaderNodeValToRGB')
    nt.links.new(nt.nodes.new('ShaderNodeTexCoord').outputs['Generated'], alto.inputs[0])
    nt.links.new(alto.outputs[2], da_uno.inputs[0])
    nt.links.new(da_uno.outputs[0], tinte.inputs[0])
    nt.links.new(tinte.outputs[0], cielo.inputs[0])
    e = tinte.color_ramp.elements
    e[0].position, e[0].color = .35, (.055, .050, .046, 1)
    e[1].position, e[1].color = 1, (.22, .33, .52, 1)
    for p, c in ((.52, (.42, .36, .33, 1)), (.47, (.10, .09, .085, 1))):
        e.new(p).color = c

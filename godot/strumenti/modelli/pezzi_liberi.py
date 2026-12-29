"""Gli «originali» di hangar dei bombardieri, posto di comando, contraerea e depositi: pezzi tagliati, scalati, copiati e messi insieme
dai modelli CC0 già nel gioco (autori in RISORSE.json), con le loro immagini. Qui non si disegna niente di nuovo: si prende e si sposta.

  python pezzi_liberi.py CARTELLA          # scrive CARTELLA/<nome>.glb, poi per ogni ricetta:
  python prepara_edificio.py ricette/hangar_bombardieri.json --originale CARTELLA/hangar.glb
  python prepara_edificio.py ricette/posto_comando.json      --originale CARTELLA/comando.glb --altri sacchi=CARTELLA/muro.glb porta=CARTELLA/paraschegge.glb
  python prepara_edificio.py ricette/flak_76.json            --originale CARTELLA/anello_grande.glb  --altri affusto=CARTELLA/affusto.glb culatta=CARTELLA/culatta.glb canna=CARTELLA/canna.glb casse=CARTELLA/cassa.glb
  python prepara_edificio.py ricette/mitragliere_25.json     --originale CARTELLA/anello_piccolo.glb --altri affusto=CARTELLA/affusto.glb culatta=CARTELLA/culatta.glb canne=CARTELLA/canne25.glb
  python prepara_edificio.py ricette/deposito_munizioni.json --originale CARTELLA/piazzola_a.glb --altri sacchi=CARTELLA/piazzola_a.glb piazzola=CARTELLA/piazzola_b.glb casse=CARTELLA/pila.glb
  python prepara_edificio.py ricette/deposito_carburante.json --originale CARTELLA/piazzola_a.glb --altri sacchi=CARTELLA/piazzola_a.glb piazzola=CARTELLA/piazzola_b.glb fusti=CARTELLA/fusto.glb
"""
import os
import sys

import bpy  # prima di bmesh e mathutils: stanno dentro bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base as B  # noqa: E402
import prepara_edificio as P  # noqa: E402
import rovina as R  # noqa: E402

MEZZI = P.MEZZI


def fonte(via, nodi=None):
    """il .glb già pronto di un mezzo (tutto, o solo i «nodi» detti) con la sua immagine e le sue normali: maglia in coordinate di Blender"""
    B.vuota()
    nome = via.split('/')[-1]
    bpy.ops.import_scene.gltf(filepath=f'{MEZZI}/{via}/{nome}.glb')
    bpy.context.view_layer.update()
    maglie = [B.leggi(o) for o in bpy.data.objects if o.type == 'MESH' and not o.name.startswith('lod') and (not nodi or o.name in nodi)]
    m = R.unisci(maglie)
    immagini = [f'{MEZZI}/{via}/{nome}_{q}.webp' for q in ('colore', 'normali')]
    return m, [f if os.path.exists(f) else None for f in immagini]


def scrivi(cartella, nome, m, immagini):
    """un .glb con le sue immagini dentro: prepara_edificio.py le ritrova come in un originale vero"""
    B.vuota()
    colore, normali = immagini
    mat = B.materiale_gioco('fonte', colore, normali=normali)
    o = m.crea(nome, mat)
    via = f'{cartella}/{nome}.glb'
    B.esporta([o], via)
    B.di(nome, len(m.t), 'triangoli', np.ptp(m.v, axis=0).round(2))


def nella(m, x=None, y=None, z=None):
    """il tratto dentro la scatola, tagliato netto"""
    s = {k: list(v) for k, v in zip('xyz', (x, y, z)) if v is not None}
    return P.spacca(m, s)[0]


def al_centro(m):
    """centro della pianta nello zero, il punto più basso a terra"""
    a, b = m.v.min(0), m.v.max(0)
    m.v = m.v - [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, a[2]]
    return m


def a_misura(m, larga, lunga, alta):
    al_centro(m)
    m.v = m.v * (np.array([larga, lunga, alta]) / np.ptp(m.v, axis=0))
    return m


def messo(m, x=0.0, y=0.0, z=0.0, giro=0.0, k=(1, 1, 1)):
    """una copia scalata asse per asse, girata in pianta (gradi) e spostata"""
    g = np.radians(giro)
    r = np.array([[np.cos(g), -np.sin(g), 0], [np.sin(g), np.cos(g), 0], [0, 0, 1]])
    return B.Maglia((m.v * k) @ r.T + (x, y, z), m.t.copy(), m.uv.copy())


def lungo_y(m, breccia):
    """una canna messa in piano lungo +y: «breccia» è il verso, lungo l'asse più lungo, dove sta la culatta"""
    c = m.v - m.v.mean(0)
    asse = np.linalg.svd(c, full_matrices=False)[2][0]
    if (asse @ breccia) > 0:
        asse = -asse
    m.v = c @ np.array(Vector(asse).rotation_difference(Vector((0, 1, 0))).to_matrix()).T
    return al_centro(m)


# ------------------------------------------------------------------ i sacchi di sabbia: un sacco del magazzino, ripetuto

def sacco():
    """un sacco solo, dalla catasta di sacchi dentro il magazzino di rg6166328: la sua forma piena, ammorbidita"""
    m, immagini = fonte('edifici/magazzini')
    q = nella(m, (-22.6, -19.0), (-6.4, -3.9), (.5, 1.9))
    n, area = q.normali()
    k = int(np.argmax(area * (n[:, 2] > .5)))                     # la tela: la faccia più larga che guarda in su
    tela = q.uv[k].mean(0)
    o = P.involucro(q).crea('sacco')
    B.applica(o, 'REMESH', mode='VOXEL', voxel_size=.2)
    B.applica(o, 'SMOOTH', factor=.6, iterations=5)
    B.riduci(o, 52)
    s = a_misura(B.leggi(o), 1.0, 1.0, 1.0)
    s.v[:, 2] -= .5                                               # lo zero nel mezzo del sacco
    s.uv = tela + s.v[s.t][:, :, :2] * .016                       # la trama della tela, la stessa su ogni sacco
    return s, immagini


LUNGO, GROSSO, ALTO, CORSO = .74, .56, .27, .205                  # metri: un sacco pieno e il passo fra due corsi


def muro(s, p0, p1, corsi, caso):
    """sacchi in fila da p0 a p1 (in pianta), a corsi sfalsati e mai messi uguali"""
    p0, p1 = np.array(p0, float), np.array(p1, float)
    lungo = np.linalg.norm(p1 - p0)
    verso = (p1 - p0) / lungo
    giro = np.degrees(np.arctan2(verso[1], verso[0]))
    fuori = []
    for c in range(corsi):
        x = -(c % 2) * LUNGO / 2
        while x < lungo - LUNGO * .25:
            a, b = max(x, 0), min(x + LUNGO, lungo)
            centro = p0 + verso * (a + b) / 2 + verso[::-1] * [-1, 1] * (caso.random() - .5) * .07
            k = ((b - a) * (1.02 + .1 * caso.random()), GROSSO * (.92 + .16 * caso.random()), ALTO * (.9 + .2 * caso.random()))
            fuori.append(messo(s, *centro, ALTO / 2 + c * CORSO, giro + (caso.random() - .5) * 10, k))
            x += LUNGO
    return fuori


def piazzola(s, larga, fonda, corsi, porta, seme):
    """un recinto di sacchi aperto davanti (-y): quattro lati, l'ultimo diviso dall'ingresso"""
    caso = np.random.default_rng(seme)
    x, y = larga / 2 - GROSSO / 2, fonda / 2 - GROSSO / 2
    lati = [((-x, y), (x, y)), ((x, y), (x, -y)), ((-x, -y), (-x, y)),
            ((x, -y), (porta / 2, -y)), ((-porta / 2, -y), (-x, -y))]
    return R.unisci([b for p0, p1 in lati for b in muro(s, p0, p1, corsi, caso)])


def anello(s, apotema, corsi, seme):
    """un parapetto di sacchi a otto lati, senza il lato dietro (-y): di lì entrano i serventi"""
    caso = np.random.default_rng(seme)
    r = apotema / np.cos(np.pi / 8)
    punti = [(r * np.cos(a), r * np.sin(a)) for a in np.radians(np.arange(292.5, 292.5 + 360, 45))]
    return R.unisci([b for p0, p1 in zip(punti[:7], punti[1:]) for b in muro(s, p0, p1, corsi, caso)])


# ------------------------------------------------------------------ casse, fusti, armi

def cassa():
    """una cassa di legno della merce davanti al magazzino, chiusa"""
    m, immagini = fonte('edifici/magazzini')
    q = nella(m, (-33.3, -32.05), (3.35, 4.65), (-.1, 1.15))
    return a_misura(P.tappa(q), 1.0, .72, .56), immagini


def pila(c, immagini):
    """nove casse in tre corsi: quattro, tre, due"""
    caso = np.random.default_rng(43)
    fuori = []
    for piano, posti in enumerate(([(-.52, -.38), (.52, -.38), (-.52, .38), (.52, .38)], [(-.5, -.34), (.52, -.3), (.02, .4)], [(-.3, -.05), (.62, .06)])):
        for x, y in posti:
            fuori.append(messo(c, x, y, piano * .57, (caso.random() - .5) * 8))
    return al_centro(R.unisci(fuori)), immagini


def saldata(m, quanto=1e-4):
    """la stessa maglia con i vertici doppi uniti: i pezzi staccati si possono contare"""
    o = m.crea('x')
    B.applica(o, 'WELD', merge_threshold=quanto)
    q = B.leggi(o)
    bpy.data.objects.remove(o)
    return q


def fusto():
    """un fusto intero del deposito di carburante (dal serbatoio di SonicBadger796, come prima)"""
    m, immagini = fonte('edifici/deposito_carburante')
    m = saldata(m)
    pezzi = m.pezzi()
    meglio = None
    for k in range(pezzi.max() + 1):
        q = m.v[m.t[pezzi == k]].reshape(-1, 3)
        d = np.ptp(q, axis=0)
        if abs(d[0] - .6) < .05 and abs(d[1] - .6) < .05 and abs(d[2] - .88) < .04 and abs(q[:, 2].min()) < .03:
            quanti = int((pezzi == k).sum())
            if meglio is None or quanti > meglio[0]:
                meglio = quanti, k
    if meglio is None:
        raise SystemExit('nel deposito di carburante non trovo un fusto intero')
    return al_centro(m.prendi(pezzi == meglio[1])), immagini


def affusto():
    """il piedistallo del cannone di poppa della nave da carico di dom111, staccato dalla sua piattaforma"""
    m, immagini = fonte('navi/trasporto')
    q = saldata(P.tappa(nella(m, (-1.05, 1.05), (-65.0, -62.35), (9.6, 13.0))))
    pezzi = q.pezzi()
    return al_centro(q.prendi(pezzi == np.bincount(pezzi).argmax())), immagini


def canna():
    """una canna sola della torre di prua della corazzata di Fiona Ford, messa in piano e chiusa"""
    m, immagini = fonte('navi/ncarolina', ['Torre_1'])
    q = P.tappa(nella(m, (-.95, .8), (47.4, 69.6), (7, 14)))
    y, z = q.v[:, 1], q.v[:, 2]
    fette = np.linspace(y.min(), y.max(), 12)
    asse = [(np.mean(y[(y >= a) & (y <= b)]), (z[(y >= a) & (y <= b)].min() + z[(y >= a) & (y <= b)].max()) / 2)
            for a, b in zip(fette, fette[1:]) if ((y >= a) & (y <= b)).any()]
    q.v[:, 2] -= np.polyval(np.polyfit(*np.array(asse).T, 1), y)   # la canna della torre è un po' alzata
    q = saldata(q)
    pezzi = q.pezzi()
    return al_centro(q.prendi(pezzi == np.bincount(pezzi).argmax())), immagini   # via gli anelli del ponte sotto la canna


def canne_gemelle():
    """le due canne della torretta dorsale del B-25 di mgg8, messe in piano lungo +y"""
    m, immagini = fonte('aerei/b25', ['Canne_1'])
    return lungo_y(m, np.array([0.0, 1.0, 0.0])), immagini


# ------------------------------------------------------------------ edifici

def hangar():
    """l'hangar dei caccia di federic20 senza le officine di lato; dove stavano, il muro è bucato e prende una copia del tratto col portone"""
    m, immagini = fonte('edifici/hangar_caccia')
    m = nella(m, x=(-17.3, 17.3))
    for lato in (-1, 1):
        muro_x = sorted([lato * 13.9, lato * 17.3])
        sano = nella(m, x=muro_x, y=(-25, -3), z=(-1, 6))
        sano.v[:, 1] += 28.0
        resto = P.spacca(m, {'x': muro_x, 'y': [3, 25], 'z': [-1, 6]})[1]
        m = R.unisci([resto, sano])
    return m, immagini


def comando():
    """la caserma di msbsbkdjmkhshsowk accorciata: la testata con una porta (fino al contrafforte) e l'altra testata attaccata"""
    m, immagini = fonte('edifici/centrale_elettrica')
    a = nella(m, x=(-16, -4.6))
    b = nella(m, x=(13.4, 16))
    b.v[:, 0] -= 18.0
    return al_centro(R.unisci([a, b])), immagini


def main():
    cartella = os.path.abspath(sys.argv[1])
    os.makedirs(cartella, exist_ok=True)
    scrivi(cartella, 'hangar', *hangar())
    scrivi(cartella, 'comando', *comando())
    s, tela = sacco()
    caso = np.random.default_rng(3)
    # il muretto del posto di comando: un metro, due lunghezze
    scrivi(cartella, 'muro', al_centro(R.unisci(muro(s, (-4.6, 0), (4.6, 0), 5, caso))), tela)
    scrivi(cartella, 'paraschegge', al_centro(R.unisci(muro(s, (-1.7, 0), (1.7, 0), 6, caso))), tela)
    scrivi(cartella, 'piazzola_a', al_centro(piazzola(s, 8.8, 4.2, 10, 2.2, 11)), tela)
    scrivi(cartella, 'piazzola_b', al_centro(piazzola(s, 6.3, 5.1, 10, 1.9, 12)), tela)
    c, legno = cassa()
    scrivi(cartella, 'cassa', c, legno)
    scrivi(cartella, 'pila', *pila(c, legno))
    scrivi(cartella, 'fusto', *fusto())
    scrivi(cartella, 'affusto', *affusto())
    scrivi(cartella, 'anello_grande', al_centro(anello(s, 2.3, 5, 76)), tela)
    scrivi(cartella, 'anello_piccolo', al_centro(anello(s, 1.02, 3, 25)), tela)
    scrivi(cartella, 'canna', *canna())
    gemelle, grigio = canne_gemelle()
    scrivi(cartella, 'canne25', gemelle, grigio)
    # la culatta del cannone è una delle due scatole di scatto del B-25
    scrivi(cartella, 'culatta', al_centro(P.tappa(nella(gemelle, x=(-1, 0), y=(-1, gemelle.v[:, 1].min() + .3)))), grigio)


if __name__ == '__main__':
    main()

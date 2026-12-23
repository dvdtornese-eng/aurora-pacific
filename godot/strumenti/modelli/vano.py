"""Apre il vano bombe di un aereo già montato: taglia la pelle vera della pancia in due portelli coi loro perni.

  python3 strumenti/modelli/vano.py [id …]            (senza nomi: tutti quelli di vano.json)

Qui non si disegna nessun pezzo: i portelli sono i triangoli della pancia del modello, tagliati lungo il contorno del vano; l'interno è la
stessa pelle della fusoliera vista da dentro (come la fodera delle cabine), chiusa ai due capi dalla sezione della fusoliera in quel punto.
Nodi: Vano_sx, Vano_dx (e Vano2_* per chi ha due vani) col perno sulla cerniera, asse z; Vano_fondo l'interno, che il gioco mostra solo a
portelli aperti. In scheda.json: «vano» {apre: gradi, siluri} e punti.vano, dove stanno appese le bombe dentro.
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from torrette import Glb, triangoli, AEREI, meno  # noqa: E402

QUI = Path(__file__).resolve().parent
DENTRO = 0.025                       # m: di quanto l'interno sta sotto la pelle
COLORI = {'usa': (86, 100, 68), 'giappone': (66, 92, 96)}


def piu(a, b):
    return tuple(x + y for x, y in zip(a, b))


def per(v, k):
    return tuple(x * k for x in v)


def norma(v):
    n = math.sqrt(sum(x * x for x in v)) or 1.0
    return tuple(x / n for x in v)


def faccia(a, b, c):
    """la normale geometrica del triangolo"""
    u, v = meno(b, a), meno(c, a)
    return norma((u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]))


def mescola(a, b, k):
    return tuple(tuple(x + (y - x) * k for x, y in zip(p, q)) for p, q in zip(a, b))


def taglia(poli, asse, a):
    """un poligono di vertici (pos, nor, uv) diviso dal piano coordinata[asse] = a: (sotto, sopra)"""
    sotto, sopra = [], []
    for i, p in enumerate(poli):
        q = poli[(i + 1) % len(poli)]
        dp, dq = p[0][asse] - a, q[0][asse] - a
        if dp <= 0:
            sotto.append(p)
        if dp >= 0:
            sopra.append(p)
        if dp * dq < 0:
            m = mescola(p, q, dp / (dp - dq))
            sotto.append(m)
            sopra.append(m)
    return sotto, sopra


class Maglia:
    """triangoli sciolti di un materiale, da rimettere in una primitiva"""
    def __init__(self, materiale, minima=5e-7):
        self.materiale, self.pos, self.nor, self.uv, self.minima = materiale, [], [], [], minima      # m²: sotto (mezzo millimetro quadrato) il triangolo non si scrive

    def poli(self, p):
        for i in range(1, len(p) - 1):
            u, v = meno(p[i][0], p[0][0]), meno(p[i + 1][0], p[0][0])       # triangoli senza area (ce n'erano già nei modelli): via
            if math.hypot(u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]) * 0.5 < self.minima:
                continue
            for v in (p[0], p[i], p[i + 1]):
                self.pos.append(v[0])
                self.nor.append(v[1])
                self.uv.append(v[2])

    def primitiva(self):
        # i vertici uguali una volta sola: sciolti, il modello pesava il triplo e nell'hangar ci metteva il doppio a montarsi
        visti, pos, nor, uv, idx = {}, [], [], [], []
        for p, n, t in zip(self.pos, self.nor, self.uv):
            chiave = tuple(round(x, 5) for x in (*p, *n, *t))
            if chiave not in visti:
                visti[chiave] = len(pos)
                pos.append(p)
                nor.append(n)
                uv.append(t)
            idx.append(visti[chiave])
        return {'materiale': self.materiale, 'pos': pos, 'nor': nor, 'uv': uv, 'idx': idx}


def sezione(tri, z):
    """i segmenti della pelle nel piano z"""
    seg = []
    for v in tri:
        q = []
        for i, j in ((0, 1), (1, 2), (2, 0)):
            a, b = v[i][0], v[j][0]
            if (a[2] - z) * (b[2] - z) < 0:
                k = (z - a[2]) / (b[2] - a[2])
                q.append(tuple(a[n] + (b[n] - a[n]) * k for n in range(3)))
        if len(q) == 2:
            seg.append(q)
    return seg


def a_quota(seg, y):
    xx = [a[0] + (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) for a, b in seg if min(a[1], b[1]) <= y <= max(a[1], b[1]) and abs(b[1] - a[1]) > 1e-6]
    return [x for x in xx if abs(x) < 1.9]


def pancia(seg, x):
    yy = [a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0]) for a, b in seg if min(a[0], b[0]) <= x <= max(a[0], b[0]) and abs(b[0] - a[0]) > 1e-6]
    return min(yy) if yy else None


def tinta(tipo, parte):
    """un punto della vernice, di colore fermo e rilievo piatto, del colore dell'interno: l'interno non ha una texture sua"""
    from PIL import Image, ImageStat
    cartella = AEREI / tipo
    voluto = COLORI[parte]
    colori = [Image.open(f).convert('RGB') for f in sorted(cartella.glob('*_colore.webp')) if 'lontano' not in f.name]
    normali = Image.open(cartella / f'{tipo}_normali.webp').convert('RGB')
    w, h = colori[0].size
    meglio, punti = None, 1e18
    piccole = [c.resize((w // 8, h // 8), Image.BOX) for c in colori]
    for py in range(2, h // 8 - 2):
        for px in range(2, w // 8 - 2):
            d = 0.0
            for c in piccole:
                q = c.getpixel((px, py))
                d += sum((a - b) ** 2 for a, b in zip(q, voluto))
            if d >= punti:
                continue
            u, v = (px + 0.5) / (w // 8), (py + 0.5) / (h // 8)
            fermo = True
            for c in colori:
                cw, ch = c.size
                q = ImageStat.Stat(c.crop((int(u * cw) - 9, int(v * ch) - 9, int(u * cw) + 10, int(v * ch) + 10)))
                fermo = fermo and max(q.stddev) < 6.0
            nw, nh = normali.size
            n = normali.getpixel((int(u * nw), int(v * nh)))
            if fermo and abs(n[0] - 128) < 8 and abs(n[1] - 128) < 8:
                meglio, punti = (u, v), d
    assert meglio, f'{tipo}: nessun punto fermo del colore dell’interno'
    return meglio


def orli(f, pelle):
    """i punti della pancia tolta che stanno sul bordo del vano, lato per lato: da lì salgono le pareti"""
    z0, z1 = f['z']
    for lato, (asse, a) in enumerate(((0, -f['mezza']), (0, f['mezza']), (2, z0), (2, z1))):
        for p in pelle:
            if abs(p[0][asse] - a) < 1e-5:
                f['orli'][lato].append(p[0])


def sfoltisci(punti, lungo, quanto=0.006):
    """la spezzata dell'orlo coi soli punti che servono (in fila lungo l'asse `lungo`)"""
    fila = []
    for p in sorted(punti, key=lambda p: (p[lungo], p[1])):
        if fila and abs(p[lungo] - fila[-1][lungo]) < 1e-3:
            continue                                   # due strati uno sull'altro: basta il più basso
        fila.append(p)

    def scegli(a, b):
        peggio, dove = 0.0, -1
        for i in range(a + 1, b):
            k = (fila[i][lungo] - fila[a][lungo]) / (fila[b][lungo] - fila[a][lungo])
            d = abs(fila[i][1] - fila[a][1] - (fila[b][1] - fila[a][1]) * k)
            if d > peggio:
                peggio, dove = d, i
        return scegli(a, dove) + scegli(dove, b)[1:] if peggio > quanto else [fila[a], fila[b]]
    return scegli(0, len(fila) - 1) if len(fila) > 2 else fila


def pozzo(fondo, f, uv):
    """il vano sopra la pancia tolta, come lo si fa estrudendo il buco verso l'alto: il soffitto piatto e le pareti che salgono dal bordo"""
    z0, z1 = f['z']
    m, t = f['mezza'], f['tetto']
    soffitto = [(-m, t, z0), (m, t, z0), (m, t, z1), (-m, t, z1)]
    if faccia(*soffitto[:3])[1] > 0:
        soffitto = soffitto[::-1]
    fondo.poli([(x, (0.0, -1.0, 0.0), uv) for x in soffitto])
    for lato, (lungo, verso) in enumerate(((2, (1.0, 0.0, 0.0)), (2, (-1.0, 0.0, 0.0)), (0, (0.0, 0.0, 1.0)), (0, (0.0, 0.0, -1.0)))):
        fila = sfoltisci(f['orli'][lato], lungo)
        assert len(fila) > 1, 'vano senza orlo da un lato'
        for p, q in zip(fila, fila[1:]):
            muro = [p, q, (q[0], t, q[2]), (p[0], t, p[2])]
            if sum(x * y for x, y in zip(faccia(*muro[:3]), verso)) < 0:
                muro = muro[::-1]
            fondo.poli([(x, verso, uv) for x in muro])


def interno(v, uv):
    """lo stesso triangolo visto dall'altra parte, un filo più dentro, del colore dell'interno"""
    out = [(piu(p, per(norma(n), -DENTRO)), per(n, -1.0), uv) for p, n, _ in v]
    return out[::-1]


def applica(glb, tipo, scrivi_scheda=True):
    voce = json.loads((QUI / 'vano.json').read_text()).get(tipo)
    if not voce:
        return False
    g = Glb(glb)
    if g.nodo('Vano_fondo'):
        print(f'{tipo}: vano già aperto (per rifarlo: rifai il .glb), aggiorno solo la scheda')
        if scrivi_scheda:
            _scheda(glb, voce, None)
        return True
    corpo = g.primitive('Corpo')
    uv = tuple(voce['texel']) if 'texel' in voce else tinta(tipo, voce['parte'])      # Blender non ha PIL: di norma è scritto
    tutti = []                                    # [(primitiva, [vertice × 3])]
    for k, p in enumerate(corpo):
        for t in range(0, len(p['idx']), 3):
            tutti.append((k, [(p['pos'][i], p['nor'][i], p['uv'][i]) for i in p['idx'][t:t + 3]]))
    tri = [v for _, v in tutti]
    resto = [Maglia(p['materiale']) for p in corpo]
    fondo = Maglia(corpo[0]['materiale'])
    porte = []                                    # [(nome, perno, maglie per materiale, fondo interno)]
    bombe = []
    fessure = []
    for n, vano in enumerate(voce['vani']):
        z0, z1 = vano['z']
        mezza = vano['mezza']
        assi = [sezione(tri, z0 + (z1 - z0) * k) for k in (0.15, 0.5, 0.85)]
        ventre = min(y for y in (pancia(s, 0.01) for s in assi) if y is not None)
        orlo = [y for y in (pancia(s, mezza * sgn) for s in assi for sgn in (-1, 1)) if y is not None]
        # la cerniera segue la pancia: la retta per l'orlo vicino ai due capi (nel G4M e nel Ki-21 la pancia sale verso la coda)
        capi = []
        for z in (z0 + 0.15, z1 - 0.15):
            s = sezione(tri, z)
            yy = [y for y in (pancia(s, mezza * sgn) for sgn in (-1, 1)) if y is not None]
            capi.append((z, sum(yy) / len(yy)))
        pendio = -math.atan2(capi[1][1] - capi[0][1], capi[1][0] - capi[0][0])
        perno_y, perno_z = (capi[0][1] + capi[1][1]) / 2, (capi[0][0] + capi[1][0]) / 2
        fessure.append({'z': (z0, z1), 'mezza': mezza, 'y': max(orlo) + 0.1, 'tetto': max(orlo) + voce['fondo'], 'orli': [[], [], [], []]})
        nome = 'Vano' if n == 0 else f'Vano{n + 1}'
        for lato, sgn in (('sx', -1), ('dx', 1)):
            a_serranda = voce.get('asse') is not None
            perno = (0.0, voce['asse'], 0.0) if a_serranda else (mezza * sgn, perno_y, perno_z)
            porte.append({'nome': f'{nome}_{lato}', 'n': n, 'sgn': sgn, 'perno': perno, 'pendio': 0.0 if a_serranda else pendio, 'maglie': [Maglia(p['materiale']) for p in corpo],
                          'dentro': Maglia(corpo[0]['materiale'], 1.2e-3)})     # la faccia interna non ha bisogno delle schegge
        bombe.append([0.0, round(ventre + voce.get('appese', 0.52), 3), round((z0 + z1) * 0.5, 3)])

    for k, v in tutti:
        giu = faccia(v[0][0], v[1][0], v[2][0])[1] < -0.25
        pezzi = [v]
        for n, f in enumerate(fessure):
            z0, z1 = f['z']
            lati = ((0, -f['mezza'], True), (0, f['mezza'], False), (2, z0, True), (2, z1, False))
            nuovi = []
            for poli in pezzi:
                xx, zz, yy = [p[0][0] for p in poli], [p[0][2] for p in poli], [p[0][1] for p in poli]
                if min(yy) >= f['tetto'] or max(xx) <= -f['mezza'] or min(xx) >= f['mezza'] or max(zz) <= z0 or min(zz) >= z1:
                    nuovi.append(poli)
                    continue
                for asse, a, fuori_sotto in lati:             # ciò che esce dalla scatola del vano resta alla fusoliera
                    sotto, sopra = taglia(poli, asse, a)
                    via, poli = (sotto, sopra) if fuori_sotto else (sopra, sotto)
                    if len(via) > 2:
                        nuovi.append(via)
                    if len(poli) < 3:
                        break
                if len(poli) < 3:
                    continue
                pelle, su = taglia(poli, 1, f['y'])           # sotto l'orlo è la pancia (va ai portelli)
                if len(su) > 2:                               # sopra, fino al soffitto, è roba di dentro: via
                    oltre = taglia(su, 1, f['tetto'])[1]
                    if len(oltre) > 2:
                        nuovi.append(oltre)
                if len(pelle) < 3:
                    continue
                sx, dx = taglia(pelle, 0, 0.001)[0], taglia(pelle, 0, -0.001)[1]      # un millimetro in comune: niente fessura in mezzo
                for meta, sgn in ((sx, -1), (dx, 1)):
                    if len(meta) < 3:
                        continue
                    porta = next(q for q in porte if q['n'] == n and q['sgn'] == sgn)
                    porta['maglie'][k].poli(meta)
                    if giu:
                        porta['dentro'].poli(interno(meta, uv))
                        orli(f, meta)
            pezzi = nuovi
        for poli in pezzi:
            resto[k].poli(poli)

    for f in fessure:
        pozzo(fondo, f, uv)

    g.nodo('Corpo')['mesh'] = g.mesh('Corpo', [m.primitiva() for m in resto])
    scena = g.j['scenes'][g.j.get('scene', 0)]['nodes']

    def nuovo(x):
        g.j['nodes'].append(x)
        scena.append(len(g.j['nodes']) - 1)

    for q in porte:
        perno = q['perno']

        c, s = math.cos(q['pendio']), math.sin(q['pendio'])
        raddrizza = lambda v: (v[0], v[1] * c + v[2] * s, -v[1] * s + v[2] * c)    # negli assi del perno: z lungo la cerniera

        def nel_perno(m):
            pr = m.primitiva()
            pr['pos'] = [raddrizza(meno(p, perno)) for p in pr['pos']]
            pr['nor'] = [raddrizza(v) for v in pr['nor']]
            return pr
        prim = [nel_perno(m) for m in q['maglie'] if m.pos] + [nel_perno(q['dentro'])]
        assert prim[0]['pos'], f"{tipo} {q['nome']}: portello vuoto"
        nodo = {'name': q['nome'], 'mesh': g.mesh(q['nome'], prim), 'translation': list(perno)}
        if q['pendio']:
            nodo['rotation'] = [math.sin(q['pendio'] / 2), 0.0, 0.0, math.cos(q['pendio'] / 2)]
        nuovo(nodo)
    nuovo({'name': 'Vano_fondo', 'mesh': g.mesh('Vano_fondo', [fondo.primitiva()])})
    conta = lambda mm: sum(len(m.pos) for m in mm) // 3
    print(f"{tipo}: portelli {', '.join(str(conta(q['maglie'])) for q in porte)} tri · interno {len(fondo.pos) // 3} · appese {bombe[0]}")
    g.scrivi(glb)
    if scrivi_scheda:
        _scheda(glb, voce, bombe)
    return True


def _scheda(glb, voce, bombe):
    scheda = Path(glb).with_name('scheda.json')
    testo = scheda.read_text()
    d = json.loads(testo)
    d['vano'] = {'apre': voce['apre'], 'siluri': voce.get('siluri', False), 'gonfia': voce.get('gonfia', 1.0)}
    if bombe:
        d['punti']['vano'] = bombe
    d['triangoli']['vicino'] = triangoli(Glb(glb))
    scheda.write_text(json.dumps(d, ensure_ascii=False, indent=1) + ('\n' if testo.endswith('\n') else ''))


def main():
    arg = [a for a in sys.argv[1:] if not a.startswith('-')]
    tutte = json.loads((QUI / 'vano.json').read_text())
    for tipo in arg or [k for k in tutte if not k.startswith('_')]:
        applica(AEREI / tipo / f'{tipo}.glb', tipo)


if __name__ == '__main__':
    main()

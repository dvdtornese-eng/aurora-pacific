"""Prepara la carta del Pacifico della schermata della campagna: interfaccia/campagna/carta.png.

    python3 strumenti/interfaccia/carta_pacifico.py [cartella delle mattonelle, per non riscaricarle]

Quote e fondali: Terrain Tiles di Tilezen su AWS Open Data (formato terrarium, zoom 5). Avviso richiesto: «United States 3DEP
(formerly NED) and global GMTED2010 and SRTM terrain data courtesy of the U.S. Geological Survey; Global ETOPO1 terrain data
U.S. National Oceanic and Atmospheric Administration». Pubblico dominio (USGS, NOAA).

L'immagine non è un disegno ma tre misure, che carta.gdshader colora: così le coste restano nette a ogni ingrandimento.
  rosso = distanza dalla costa (128 = costa, più alto = terra, un livello = 1/8 di punto)
  verde = profondità del mare (0 = riva, 255 = 9000 m, a radice) o altezza della terra (255 = 4500 m, a radice)
  blu   = luce radente sui rilievi (128 = piano)
La proiezione è quella di Mercatore, come le carte nautiche.
Serve: numpy, pillow, scipy.
"""
import math
import pathlib
import sys
import urllib.request

import numpy as np
from PIL import Image
from scipy import ndimage

ZOOM = 5
OVEST, EST = 100.0, 222.0            # gradi est; 222 = 138 ovest. Gli stessi quattro numeri stanno in carta.gd
SUD, NORD = -34.0, 52.0
LARGA = 1536                         # punti dell'immagine
VIA = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/%d/%d/%d.png"
QUI = pathlib.Path(__file__).resolve().parents[2] / "interfaccia" / "campagna"


def mercatore(lat):
    """latitudine -> gradi di Mercatore (stessa scala dei gradi di longitudine)"""
    return math.degrees(math.log(math.tan(math.pi / 4 + math.radians(lat) / 2)))


def quote(cartella):
    """la fascia chiesta, in metri, con le mattonelle intere"""
    lato = 360.0 / 2 ** ZOOM
    x0, x1 = int((OVEST + 180) // lato), int((EST + 180) // lato)
    y0, y1 = int((180 - mercatore(NORD)) // lato), int((180 - mercatore(SUD)) // lato)
    righe = []
    for y in range(y0, y1 + 1):
        riga = []
        for x in range(x0, x1 + 1):
            file = cartella / f"{ZOOM}-{x % 2 ** ZOOM}-{y}.png"
            if not file.exists():
                file.write_bytes(urllib.request.urlopen(VIA % (ZOOM, x % 2 ** ZOOM, y), timeout=60).read())
            a = np.asarray(Image.open(file).convert("RGB")).astype(np.float32)
            riga.append(a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768)
        righe.append(np.hstack(riga))
    tutto = np.vstack(righe)
    per_grado = 256 / lato
    sx, su = (OVEST + 180 - x0 * lato) * per_grado, (180 - mercatore(NORD) - y0 * lato) * per_grado
    largo, alto = (EST - OVEST) * per_grado, (mercatore(NORD) - mercatore(SUD)) * per_grado
    return tutto[round(su):round(su + alto), round(sx):round(sx + largo)]


def ridotta(a, misura):
    return np.asarray(Image.fromarray(a.astype(np.float32), "F").resize(misura, Image.BOX))


def main():
    cartella = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/carta-pacifico")
    cartella.mkdir(parents=True, exist_ok=True)
    q = quote(cartella)
    alta = round(LARGA * q.shape[0] / q.shape[1])
    misura = (LARGA, alta)
    terra = q > 0.5
    # un atollo di un punto solo resta una macchia: si tengono le terre di almeno tre punti
    nomi, quanti = ndimage.label(terra)
    grandi = np.bincount(nomi.ravel()) >= 3
    grandi[0] = False
    terra = grandi[nomi]
    lontano = ndimage.distance_transform_edt(terra) - ndimage.distance_transform_edt(~terra)
    lontano = ridotta(ndimage.gaussian_filter(lontano, 0.8), misura) * LARGA / q.shape[1]
    rosso = np.clip(128 + lontano * 8, 0, 255)
    fondo = ridotta(ndimage.gaussian_filter(np.clip(-q, 0, 9000), 2.2), misura)
    cima = ridotta(np.clip(q, 0, 4500), misura)
    verde = np.where(lontano > 0, np.sqrt(cima / 4500), np.sqrt(fondo / 9000)) * 255
    liscia = ndimage.gaussian_filter(np.clip(q, 0, None), 0.8)
    pendenza = ndimage.sobel(liscia, 1) + ndimage.sobel(liscia, 0)          # luce da nord-ovest
    blu = np.clip(128 + ridotta(np.arctan(pendenza / 900.0), misura) * 80, 0, 255)
    # le coste restano esatte; profondità e rilievo a gradini che non si vedono, il rilievo solo a terra: nel gioco pesa 0,67 MB invece di 1,08.
    # Non va compressa con perdita: la costa è scritta in un colore solo e si sposterebbe di due punti
    verde = np.clip(np.round(verde / 4) * 4, 0, 255)
    blu = np.where(rosso < 100, 128, np.clip(np.round(blu / 8) * 8, 0, 255))
    Image.fromarray(np.dstack([rosso, verde, blu]).round().astype(np.uint8)).save(QUI / "carta.png", optimize=True)
    print(misura, (QUI / "carta.png").stat().st_size)


main()

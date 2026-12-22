"""Scarica una volta le quote di Oahu (tessere «terrarium» del mosaico Terrain Tiles; qui sotto ci sono i dati NED 10 m e
SRTM dell'USGS, pubblico dominio) e le tiene in una cartella fuori da git. Le usa `cuoci_oahu.py`.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/oahu_scarica.py [cartella]     (di partenza OAHU_DEM o /tmp/oahu_dem)"""
import concurrent.futures as cf
import io
import math
import os
import pathlib
import sys
import urllib.request

import numpy as np
from PIL import Image

INDIRIZZO = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"
# zero della mappa: il centro di Wheeler Field. x est, z sud, metri
LAT0, LON0 = 21.4836, -158.0397
M_LAT = 110724.0
M_LON = 111320.0 * math.cos(math.radians(LAT0))
CARTELLA = pathlib.Path(sys.argv[1] if __name__ == "__main__" and len(sys.argv) > 1 else os.environ.get("OAHU_DEM", "/tmp/oahu_dem"))


def lonlat(x, z):
    return LON0 + x / M_LON, LAT0 - z / M_LAT


def tessera(z, lon, lat):
    """Coordinate (con decimali) nella griglia delle tessere a quello zoom."""
    n = 2 ** z
    return (lon + 180.0) / 360.0 * n, (1.0 - np.arcsinh(np.tan(np.radians(lat))) / math.pi) / 2.0 * n


def scarica(z, x, y):
    via = CARTELLA / f"{z}_{x}_{y}.png"
    if not via.exists():
        with urllib.request.urlopen(INDIRIZZO.format(z=z, x=x, y=y), timeout=40) as r:
            dati = r.read()
        Image.open(io.BytesIO(dati)).verify()
        via.write_bytes(dati)
    return via


class Mosaico:
    """Le quote di un rettangolo (in metri dallo zero) a uno zoom; si leggono per bilineare in qualunque punto."""

    def __init__(self, z, x0, z0, x1, z1):
        CARTELLA.mkdir(parents=True, exist_ok=True)
        ax, ay = tessera(z, *lonlat(x0, z0))
        bx, by = tessera(z, *lonlat(x1, z1))
        self.z, self.tx, self.ty = z, int(ax), int(ay)
        nx, ny = int(bx) - self.tx + 1, int(by) - self.ty + 1
        voglio = [(z, self.tx + i, self.ty + j) for j in range(ny) for i in range(nx)]
        with cf.ThreadPoolExecutor(8) as giro:
            vie = list(giro.map(lambda t: scarica(*t), voglio))
        self.q = np.zeros((ny * 256, nx * 256), np.float32)
        for (_, x, y), via in zip(voglio, vie):
            a = np.asarray(Image.open(via).convert("RGB")).astype(np.float32)
            j, i = (y - self.ty) * 256, (x - self.tx) * 256
            self.q[j:j + 256, i:i + 256] = a[..., 0] * 256.0 + a[..., 1] + a[..., 2] / 256.0 - 32768.0

    def __call__(self, x, z):
        from scipy import ndimage
        lon, lat = lonlat(x, z)
        u, v = tessera(self.z, lon, lat)
        u = (u - self.tx) * 256.0 - 0.5
        v = (v - self.ty) * 256.0 - 0.5
        return ndimage.map_coordinates(self.q, [v, u], order=1, mode="nearest")


if __name__ == "__main__":
    for zoom, x0, z0, x1, z1 in ((13, -28700, -28700, 36900, 36900), (14, -4200, -4200, 4200, 4200),
                                 (14, -8300, -14400, -4000, -10200), (14, -8300, 14200, 100, 22600),
                                 (14, 1900, 8100, 12400, 18500)):
        m = Mosaico(zoom, x0, z0, x1, z1)
        print(zoom, (x0, z0, x1, z1), m.q.shape, float(m.q.min()), float(m.q.max()))

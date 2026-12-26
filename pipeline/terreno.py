#!/usr/bin/env python3
"""Relieve por bloques a partir del LiDAR de terreno de 5 m de INEGI.

Otros módulos pueden consultar la altura real de cualquier punto:

    t = Terreno.descargar(este_min, norte_min, este_max, norte_max)
    t.altura(este, norte)   # metros sobre el nivel del mar; acepta arreglos
"""
import argparse
import io
import json
import re
import ssl
import urllib.parse
import urllib.request
import zipfile
from pathlib import Path

import certifi
import numpy as np
from pyproj import Transformer

from contrato import EPSG, H0, LADO, esquina, nombre_bloque
from glb import Malla, escribir_glb

RAIZ = Path(__file__).resolve().parents[1]
DATOS = RAIZ / "datos" / "inegi"
SALIDA = RAIZ / "salida" / "bloques"
API = "https://www.inegi.org.mx/app/geo2/elevacionesmex/getF10KDescarga.do"
PASO = 5.0       # separación de las muestras de INEGI
CENTRO = 2.5     # las muestras están al centro de cada celda de 5 m
MAX_BYTES = 200_000_000
VERDE = (0.13, 0.22, 0.08)
FUENTE = "Fuente: INEGI, Modelo Digital de Elevación LiDAR de terreno, 5 m"

A_GEO = Transformer.from_crs(EPSG, 4326, always_xy=True)


def hoja_de(lon, lat):
    """Claves de hoja 1:10,000 (ej. E14B27D4) para puntos dentro de E14B27.

    La carta 1:50,000 mide 20' x 15'. Se parte en A-F (3 columnas x 2 filas,
    desde el noroeste) y cada parte en 1-4 (2 x 2, desde el noroeste).
    """
    col = np.floor((np.asarray(lon) + 97.0) * 18).astype(int)
    fil = np.floor((19.75 - np.asarray(lat)) * 16).astype(int)
    if np.any((col < 0) | (col > 5) | (fil < 0) | (fil > 3)):
        raise ValueError("hay puntos fuera de la carta E14B27; falta agregar las cartas vecinas")
    letra = np.array(list("ABCDEF"))[(fil // 2) * 3 + col // 2]
    numero = ((fil % 2) * 2 + col % 2 + 1).astype(str)
    return np.char.add(np.char.add("E14B27", letra), numero)


def _pedir(url, datos=None):
    if not url.startswith("https://www.inegi.org.mx/"):
        raise ValueError(f"dirección inesperada: {url}")
    pedido = urllib.request.Request(url, data=datos, headers={"User-Agent": "python-urllib"})
    contexto = ssl.create_default_context(cafile=certifi.where())
    with urllib.request.urlopen(pedido, timeout=90, context=contexto) as r:
        contenido = r.read(MAX_BYTES + 1)
    if len(contenido) > MAX_BYTES:
        raise ValueError("descarga demasiado grande")
    return contenido


def leer_hoja(hoja, modelo="T"):
    """Muestras (este, norte, altura) de una hoja; la descarga solo una vez.

    modelo: "T" terreno, "S" superficie (incluye techos y árboles).
    """
    DATOS.mkdir(parents=True, exist_ok=True)
    cache = DATOS / (f"{hoja}.npy" if modelo == "T" else f"{hoja}_{modelo}.npy")
    if cache.exists():
        return np.load(cache)
    print(f"Descargando {hoja} ({modelo}) de INEGI...")
    consulta = urllib.parse.urlencode({"res": 5, "mod": modelo, "cve": hoja}).encode()
    ascii_ = [x for x in json.loads(_pedir(API, consulta)) if x["cve_soft"] == "19"]
    if not ascii_:
        raise ValueError(f"INEGI no tiene LiDAR de 5 m ({modelo}) para {hoja}")
    url = ascii_[0]["url_descarga"] + ascii_[0]["archivo"].split(",")[0].replace("|", "")
    with zipfile.ZipFile(io.BytesIO(_pedir(url))) as z:
        xyz = next(n for n in z.infolist() if n.filename.lower().endswith(".xyz"))
        if xyz.file_size > MAX_BYTES:
            raise ValueError("archivo descomprimido demasiado grande")
        with z.open(xyz) as f:
            puntos = np.loadtxt(io.TextIOWrapper(f, encoding="ascii"))
    temporal = cache.with_suffix(".tmp.npy")
    np.save(temporal, puntos)
    temporal.replace(cache)
    return puntos


class Terreno:
    """Rejilla de alturas; `z[fila, columna]` crece hacia el norte y el este."""

    def __init__(self, este0, norte0, z):
        self.este0, self.norte0, self.z = este0, norte0, z

    @classmethod
    def descargar(cls, este_min, norte_min, este_max, norte_max, leer=leer_hoja):
        # Margen de 3 celdas: la interpolación y las normales miran a los vecinos.
        c0, f0 = (int(np.floor(v / PASO)) - 3 for v in (este_min, norte_min))
        c1, f1 = (int(np.ceil(v / PASO)) + 3 for v in (este_max, norte_max))
        este = np.arange(c0, c1) * PASO + CENTRO
        norte = np.arange(f0, f1) * PASO + CENTRO
        ee, nn = np.meshgrid(este, norte)
        # Las hojas se traslapan. Cada muestra sale siempre de la hoja que le
        # toca, para que bloques generados por separado coincidan en el borde.
        duena = hoja_de(*A_GEO.transform(ee, nn))
        z = np.full(ee.shape, np.nan)
        for hoja in np.unique(duena):
            p = leer(str(hoja))
            c = np.floor(p[:, 0] / PASO).astype(int) - c0
            f = np.floor(p[:, 1] / PASO).astype(int) - f0
            dentro = (c >= 0) & (c < z.shape[1]) & (f >= 0) & (f < z.shape[0])
            parcial = np.full(ee.shape, np.nan)
            parcial[f[dentro], c[dentro]] = p[dentro, 2]
            z = np.where(duena == hoja, parcial, z)
        return cls(este[0], norte[0], z)

    def altura(self, este, norte):
        x = (np.asarray(este, float) - self.este0) / PASO
        y = (np.asarray(norte, float) - self.norte0) / PASO
        filas, columnas = self.z.shape
        if np.any((x < 0) | (y < 0) | (x > columnas - 1) | (y > filas - 1)):
            raise ValueError("punto fuera del terreno cargado")
        c = np.minimum(x.astype(int), columnas - 2)
        f = np.minimum(y.astype(int), filas - 2)
        u, v = x - c, y - f
        z = self.z
        h = ((z[f, c] * (1 - u) + z[f, c + 1] * u) * (1 - v)
             + (z[f + 1, c] * (1 - u) + z[f + 1, c + 1] * u) * v)
        if np.any(np.isnan(h)):
            raise ValueError("INEGI no tiene datos en parte de la zona pedida")
        return h


    def altura_malla(self, este, norte):
        """Altura sobre los triángulos de `malla_bloque` con paso 5.

        `altura` suaviza dentro de cada celda; esto da el plano exacto del
        triángulo, para apoyar calles sin que el suelo las atraviese.
        """
        e0 = np.floor(np.asarray(este, float) / PASO) * PASO
        n0 = np.floor(np.asarray(norte, float) / PASO) * PASO
        u, v = (este - e0) / PASO, (norte - n0) / PASO
        so, ne = self.altura(e0, n0), self.altura(e0 + PASO, n0 + PASO)
        se, no = self.altura(e0 + PASO, n0), self.altura(e0, n0 + PASO)
        return np.where(u >= v, so + (se - so) * u + (ne - se) * v, so + (no - so) * v + (ne - no) * u)

    def normal(self, este, norte):
        """Vector unitario hacia arriba, en ejes del contrato."""
        dx = (self.altura(este + PASO, norte) - self.altura(este - PASO, norte)) / (2 * PASO)
        dn = (self.altura(este, norte + PASO) - self.altura(este, norte - PASO)) / (2 * PASO)
        n = np.stack([-dx, np.ones_like(dx), dn], axis=-1)
        return n / np.linalg.norm(n, axis=-1, keepdims=True)


def malla_bloque(terreno, i, j, paso=5):
    """Malla del bloque en coordenadas locales (ver CONTRATO.md)."""
    if LADO % paso:
        raise ValueError(f"el paso debe dividir a {LADO}")
    n = LADO // paso + 1
    este0, norte0 = esquina(i, j)
    x, y = np.meshgrid(np.arange(n) * float(paso), np.arange(n) * float(paso))
    e, nte = este0 + x, norte0 + y
    h = terreno.altura(e, nte)
    # Normales desde el terreno, no desde la malla: así no se ve la unión.
    normales = terreno.normal(e, nte).reshape(-1, 3)
    posiciones = np.stack([x, h - H0, -y], axis=-1).reshape(-1, 3)
    k = np.arange(n * n).reshape(n, n)
    so, se, no, ne = (q.ravel() for q in (k[:-1, :-1], k[:-1, 1:], k[1:, :-1], k[1:, 1:]))
    triangulos = np.concatenate([np.stack([so, se, ne], 1), np.stack([so, ne, no], 1)])
    return Malla(posiciones, normales, triangulos, VERDE)


def escribir_indice(carpeta):
    bloques = []
    for ruta in carpeta.glob("b_*.glb"):
        m = re.fullmatch(r"b_(-?\d+)_(-?\d+)\.glb", ruta.name)
        if m:
            i, j = int(m[1]), int(m[2])
            bloques.append({"nombre": nombre_bloque(i, j), "i": i, "j": j, "archivo": ruta.name})
    bloques.sort(key=lambda b: (b["i"], b["j"]))
    (carpeta / "indice.json").write_text(
        json.dumps({"version": 1, "bloques": bloques}, indent=2) + "\n", encoding="utf-8")


def main():
    p = argparse.ArgumentParser(description="Genera bloques .glb que solo contienen terreno")
    p.add_argument("--i", nargs=2, type=int, default=[-1, 0], metavar=("DESDE", "HASTA"))
    p.add_argument("--j", nargs=2, type=int, default=[-1, 0], metavar=("DESDE", "HASTA"))
    p.add_argument("--paso", type=int, default=5, help="metros entre vértices")
    a = p.parse_args()
    if a.i[0] > a.i[1] or a.j[0] > a.j[1]:
        p.error("DESDE no puede ser mayor que HASTA")
    if a.paso < 1 or LADO % a.paso:
        p.error(f"--paso debe ser un divisor de {LADO}")
    este0, norte0 = esquina(a.i[0], a.j[0])
    este1, norte1 = esquina(a.i[1] + 1, a.j[1] + 1)
    terreno = Terreno.descargar(este0, norte0, este1, norte1)
    SALIDA.mkdir(parents=True, exist_ok=True)
    for i in range(a.i[0], a.i[1] + 1):
        for j in range(a.j[0], a.j[1] + 1):
            m = malla_bloque(terreno, i, j, a.paso)
            escribir_glb(SALIDA / f"{nombre_bloque(i, j)}.glb", {"terreno": m}, FUENTE)
            y = m.posiciones[:, 1] + H0
            print(f"{nombre_bloque(i, j)}: {len(m.triangulos)} triángulos, {y.min():.0f}-{y.max():.0f} m")
    escribir_indice(SALIDA)


if __name__ == "__main__":
    main()

"""Descarga de Overture Maps, con versión fija y copia local por paños de 2 km."""
import gzip
import json
import os
from collections import defaultdict
from functools import lru_cache

import certifi
import numpy as np
import shapely
from pyproj import Transformer

from contrato import EPSG
from terreno import A_GEO, RAIZ

# Versión fija para que las dos personas generen la misma ciudad. Overture retira
# las versiones viejas: al cambiarla, avisar y revisar el resultado.
VERSION = "2026-12-16.0"
DATOS = RAIZ / "datos" / "overture" / VERSION
FUENTE = "© OpenStreetMap contributors, Overture Maps Foundation (ODbL)"
PANO = 2000
A_UTM = Transformer.from_crs(4326, EPSG, always_xy=True)
COLUMNAS = {
    "building": ["sources", "names", "class", "height", "num_floors", "is_underground"],
    "segment": ["subtype", "class", "subclass", "connectors", "road_surface", "road_flags", "level_rules",
                "access_restrictions"],
    "land_use": ["subtype", "class", "names"],
    "water": ["subtype", "class", "names"],
    "division_area": ["subtype", "class", "names"],
}


def geometria_utm(fila):
    return shapely.transform(shapely.from_wkb(bytes.fromhex(fila["geometry"])),
                             lambda p: np.column_stack(A_UTM.transform(p[:, 0], p[:, 1])))


def _panos(zona):
    e0, n0, e1, n1 = (int(np.floor(v / PANO)) for v in zona)
    return [(a, b) for a in range(e0, e1 + 1) for b in range(n0, n1 + 1)]


def _ruta(tipo, pano):
    return DATOS / f"{tipo}_{pano[0]}_{pano[1]}.json.gz"


def _bajar(tipo, caja):
    from overturemaps.core import record_batch_reader
    os.environ.setdefault("SSL_CERT_FILE", certifi.where())
    lector = record_batch_reader(tipo, bbox=caja, release=VERSION)
    if lector is None:
        raise ValueError(f"Overture no devolvió '{tipo}' para {caja}")
    filas = lector.read_all().select(["id", "geometry", *COLUMNAS[tipo]]).to_pylist()
    for f in filas:
        f["geometry"] = f["geometry"].hex()
    return filas


def preparar(tipo, zona, bajar=_bajar):
    """Baja de una vez los paños que falten para cubrir la zona UTM."""
    faltan = [p for p in _panos(zona) if not _ruta(tipo, p).exists()]
    if not faltan:
        return
    a = np.array(faltan)
    e0, n0 = a.min(0) * PANO
    e1, n1 = (a.max(0) + 1) * PANO
    borde = shapely.segmentize(shapely.box(e0, n0, e1, n1), 500).exterior.coords
    lon, lat = A_GEO.transform(*np.array(borde).T)
    print(f"Descargando {tipo} de Overture {VERSION}: {(e1 - e0) * (n1 - n0) / 1e6:.0f} km²...", flush=True)
    grupos = defaultdict(list)
    for f in bajar(tipo, (min(lon), min(lat), max(lon), max(lat))):
        x0, y0, x1, y1 = geometria_utm(f).bounds
        for p in _panos((max(x0, e0), max(y0, n0), min(x1, e1 - 1), min(y1, n1 - 1))):
            grupos[p].append(f)
    DATOS.mkdir(parents=True, exist_ok=True)
    for p in faltan:
        temporal = _ruta(tipo, p).with_suffix(f".{os.getpid()}.tmp")
        with gzip.open(temporal, "wt", encoding="utf-8", compresslevel=5) as g:
            json.dump(grupos[p], g, ensure_ascii=False, default=str)
        temporal.replace(_ruta(tipo, p))


@lru_cache(maxsize=12)
def _leer(tipo, pano):
    with gzip.open(_ruta(tipo, pano), "rt", encoding="utf-8") as g:
        filas = json.load(g)
    cajas = np.array([geometria_utm(f).bounds for f in filas]).reshape(-1, 4)
    return filas, cajas


def descargar(tipo, zona):
    """Filas de `tipo` cuya caja toca la zona UTM (este0, norte0, este1, norte1).

    La geometría va en WKB hexadecimal; `geometria_utm` la convierte.
    """
    preparar(tipo, zona)
    e0, n0, e1, n1 = zona
    unicas = {}
    for p in _panos(zona):
        filas, c = _leer(tipo, p)
        toca = (c[:, 0] <= e1) & (c[:, 2] >= e0) & (c[:, 1] <= n1) & (c[:, 3] >= n0)
        for k in np.flatnonzero(toca):
            unicas[filas[k]["id"]] = filas[k]
    return [unicas[k] for k in sorted(unicas)]

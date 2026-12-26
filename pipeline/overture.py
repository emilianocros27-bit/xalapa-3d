"""Descarga de Overture Maps, con versión fija y copia local."""
import json
import os

import certifi
import numpy as np
import shapely
from pyproj import Transformer

from contrato import EPSG
from terreno import A_GEO, RAIZ

# Versión fija para que las dos personas generen la misma ciudad. Overture retira
# las versiones viejas: al cambiarla, avisar y revisar el resultado.
VERSION = "2026-12-16.0"
DATOS = RAIZ / "datos" / "overture"
FUENTE = "© OpenStreetMap contributors, Overture Maps Foundation (ODbL)"
A_UTM = Transformer.from_crs(4326, EPSG, always_xy=True)


def descargar(tipo, zona, columnas):
    """Filas de `tipo` que tocan la zona UTM (este0, norte0, este1, norte1).

    La geometría va en WKB hexadecimal; `geometria_utm` la convierte.
    """
    e0, n0, e1, n1 = zona
    lon, lat = A_GEO.transform([e0, e0, e1, e1], [n0, n1, n0, n1])
    caja = tuple(round(v, 5) for v in (min(lon), min(lat), max(lon), max(lat)))
    cache = DATOS / f"{tipo}_{VERSION}_{'_'.join(map(str, caja))}.json"
    if not cache.exists():
        from overturemaps.core import record_batch_reader
        print(f"Descargando {tipo} de Overture {VERSION}...")
        os.environ.setdefault("SSL_CERT_FILE", certifi.where())
        lector = record_batch_reader(tipo, bbox=caja, release=VERSION)
        if lector is None:
            raise ValueError(f"Overture no devolvió '{tipo}' para {caja}")
        filas = lector.read_all().select(["id", "geometry", *columnas]).to_pylist()
        for f in filas:
            f["geometry"] = f["geometry"].hex()
        DATOS.mkdir(parents=True, exist_ok=True)
        temporal = cache.with_suffix(".tmp")
        temporal.write_text(json.dumps(filas, ensure_ascii=False, default=str), encoding="utf-8")
        temporal.replace(cache)
    return json.loads(cache.read_text(encoding="utf-8"))


def geometria_utm(fila):
    return shapely.transform(shapely.from_wkb(bytes.fromhex(fila["geometry"])),
                             lambda p: np.column_stack(A_UTM.transform(p[:, 0], p[:, 1])))

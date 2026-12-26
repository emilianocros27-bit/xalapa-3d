#!/usr/bin/env python3
"""Edificios por bloque: contornos de OpenStreetMap y alturas medidas con LiDAR.

La altura del techo sale del modelo de superficie de INEGI (2009). Si ahí no
había nada construido, se usan las etiquetas de OSM o un valor estimado; cada
edificio registra de dónde salió su altura.
"""
import argparse
import json
import re
import urllib.parse
from collections import Counter
from dataclasses import dataclass, field
from functools import partial

import mapbox_earcut as earcut
import numpy as np
import shapely
from pyproj import Transformer
from shapely.geometry import LineString, Polygon
from shapely.geometry.polygon import orient

from contrato import EPSG, H0, bloque_de, esquina, nombre_bloque
from glb import Malla, escribir_glb
from terreno import RAIZ, Terreno, leer_hoja, pedir

DATOS = RAIZ / "datos" / "osm"
SALIDA = RAIZ / "salida" / "edificios"
API = "https://overpass-api.de/api/interpreter"
FUENTE = "© OpenStreetMap contributors (ODbL). Alturas: INEGI, MDE LiDAR 5 m"
COLOR = (0.62, 0.55, 0.45)
MARGEN = 100        # metros extra: edificios que cruzan el borde de la zona
CIMIENTO = 0.5      # metros bajo el suelo, para no dejar huecos en pendientes
ALTO_MINIMO = 2.2   # menos que esto en el LiDAR: no había edificio en 2009
ALTO_PISO = 3.0
PISOS_ESTIMADOS = 2
AREA_MINIMA = 9.0
OMITIR = {"roof", "ruins", "construction", "no"}

A_GEO = Transformer.from_crs(EPSG, 4326, always_xy=True)
A_UTM = Transformer.from_crs(4326, EPSG, always_xy=True)


@dataclass
class Edificio:
    id: str               # "way/123"
    contorno: Polygon     # UTM
    etiquetas: dict = field(default_factory=dict)
    base: float = 0.0     # metros sobre el nivel del mar
    techo: float = 0.0
    alto: float = 0.0     # del suelo medio al techo
    origen: str = ""      # lidar, osm o estimado


def descargar_osm(este0, norte0, este1, norte1):
    lon, lat = A_GEO.transform([este0, este0, este1, este1], [norte0, norte1, norte0, norte1])
    caja = f"{min(lat):.5f},{min(lon):.5f},{max(lat):.5f},{max(lon):.5f}"
    cache = DATOS / f"edificios_{caja.replace(',', '_')}.json"
    if not cache.exists():
        print("Descargando contornos de OpenStreetMap...")
        consulta = (f'[out:json][timeout:60];(way["building"]({caja});'
                    f'relation["building"]({caja}););out body geom;')
        crudo = pedir(API, urllib.parse.urlencode({"data": consulta}).encode())
        # Overpass responde 200 aunque se agote el tiempo; no guardar eso.
        if json.loads(crudo).get("remark"):
            raise ValueError("OpenStreetMap devolvió datos incompletos; intenta más tarde")
        DATOS.mkdir(parents=True, exist_ok=True)
        cache.write_bytes(crudo)
    return json.loads(cache.read_text(encoding="utf-8"))["elements"]


def _linea(puntos):
    x, y = A_UTM.transform([p["lon"] for p in puntos], [p["lat"] for p in puntos])
    return np.column_stack([x, y])


def _poligonos(elemento):
    if elemento["type"] == "way":
        p = _linea(elemento["geometry"])
        return [Polygon(p)] if len(p) >= 4 and np.allclose(p[0], p[-1]) else []

    def anillos(papel):
        lineas = [LineString(_linea(m["geometry"])) for m in elemento["members"]
                  if m["type"] == "way" and (m.get("role") or "outer") == papel and len(m.get("geometry", [])) > 1]
        return list(shapely.polygonize(lineas).geoms) if lineas else []
    huecos = shapely.union_all(anillos("inner"))
    return [p.difference(huecos) for p in anillos("outer")]


def leer_edificios(elementos):
    lista = []
    for e in elementos:
        etiquetas = e.get("tags", {})
        if etiquetas.get("building") in OMITIR:
            continue
        for p in _poligonos(e):
            for parte in shapely.get_parts(shapely.make_valid(p)):
                if parte.geom_type == "Polygon" and parte.area >= AREA_MINIMA:
                    lista.append(Edificio(f"{e['type']}/{e['id']}", orient(parte), etiquetas))
    return quitar_repetidos(lista)


def quitar_repetidos(lista):
    """Descarta contornos que ya están casi por completo dentro de otro."""
    lista = sorted(lista, key=lambda e: (-e.contorno.area, e.id))
    arbol = shapely.STRtree([e.contorno for e in lista])
    quedan = []
    for k, e in enumerate(lista):
        cruces = [o for o in arbol.query(e.contorno) if o < k]
        if not any(lista[o].contorno.intersection(e.contorno).area > 0.8 * e.contorno.area for o in cruces):
            quedan.append(e)
    return quedan


def _muestras(poligono, paso=1.0):
    """Puntos interiores, lejos de los muros, donde el LiDAR de 5 m los mezcla."""
    for retiro in (2.5, 1.0, 0.0):
        zona = poligono.buffer(-retiro)
        if zona.is_empty:
            continue
        x0, y0, x1, y1 = zona.bounds
        x, y = np.meshgrid(np.arange(x0 + paso / 2, x1, paso), np.arange(y0 + paso / 2, y1, paso))
        dentro = shapely.contains_xy(zona, x, y)
        if dentro.sum() >= 4:
            return x[dentro], y[dentro]
    c = poligono.representative_point()
    return np.array([c.x]), np.array([c.y])


def _numero(texto):
    m = re.match(r"\s*(\d+(?:\.\d+)?)", str(texto or ""))
    return float(m[1]) if m else 0.0


def asignar_alturas(edificios, terreno, superficie):
    for e in edificios:
        x, y = _muestras(e.contorno)
        suelo = terreno.altura(x, y)
        borde = np.vstack([np.asarray(a.segmentize(5).coords) for a in (e.contorno.exterior, *e.contorno.interiors)])
        orilla = terreno.altura(borde[:, 0], borde[:, 1])
        medido = float(np.median(superficie.altura(x, y) - suelo))
        etiqueta = _numero(e.etiquetas.get("height")) or ALTO_PISO * _numero(e.etiquetas.get("building:levels"))
        if medido >= ALTO_MINIMO:
            alto, e.origen = medido, "lidar"
        elif etiqueta:
            alto, e.origen = etiqueta, "osm"
        else:
            alto, e.origen = ALTO_PISO * PISOS_ESTIMADOS, "estimado"
        e.base = float(orilla.min()) - CIMIENTO
        # En una ladera, el techo nunca queda enterrado del lado alto.
        e.techo = max(float(np.median(suelo)) + alto, float(orilla.max()) + ALTO_MINIMO)
        e.alto = e.techo - float(np.median(suelo))


def malla_edificios(edificios, i, j):
    """Una sola malla con muros y techos planos, local al bloque."""
    este0, norte0 = esquina(i, j)
    posiciones, normales, triangulos, total = [], [], [], 0
    for e in edificios:
        anillos = [np.asarray(a.coords)[:-1] - (este0, norte0) for a in (e.contorno.exterior, *e.contorno.interiors)]
        y0, y1 = e.base - H0, e.techo - H0
        for a in anillos:  # exterior antihorario y huecos horarios: el muro mira afuera
            b = np.roll(a, -1, axis=0)
            d = b - a
            largo = np.linalg.norm(d, axis=1)
            a, b, d, largo = (q[largo > 1e-6] for q in (a, b, d, largo))
            n = len(a)
            v = np.empty((n, 4, 3))
            v[:, 0], v[:, 1] = (np.column_stack([q[:, 0], np.full(n, y0), -q[:, 1]]) for q in (a, b))
            v[:, 2], v[:, 3] = (np.column_stack([q[:, 0], np.full(n, y1), -q[:, 1]]) for q in (b, a))
            normal = np.column_stack([d[:, 1], np.zeros(n), d[:, 0]]) / largo[:, None]
            k = total + 4 * np.arange(n)[:, None]
            posiciones.append(v.reshape(-1, 3))
            normales.append(np.repeat(normal, 4, axis=0))
            triangulos.append(np.hstack([k, k + 1, k + 2, k, k + 2, k + 3]).reshape(-1, 3))
            total += 4 * n
        p = np.vstack(anillos)
        t = earcut.triangulate_float64(p, np.cumsum([len(a) for a in anillos]).astype(np.uint32))
        t = np.asarray(t, dtype=np.int64).reshape(-1, 3)
        u, w = p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]
        reves = u[:, 0] * w[:, 1] - u[:, 1] * w[:, 0] < 0
        t[reves] = t[reves][:, ::-1]
        posiciones.append(np.column_stack([p[:, 0], np.full(len(p), y1), -p[:, 1]]))
        normales.append(np.tile([0.0, 1.0, 0.0], (len(p), 1)))
        triangulos.append(t + total)
        total += len(p)
    return Malla(np.vstack(posiciones), np.vstack(normales), np.vstack(triangulos), COLOR)


def generar(i0, j0, i1, j1):
    """{(i, j): [Edificio]} con alturas; cada edificio va donde cae su centroide."""
    e0, n0 = esquina(i0, j0)
    e1, n1 = esquina(i1 + 1, j1 + 1)
    por_bloque = {(i, j): [] for i in range(i0, i1 + 1) for j in range(j0, j1 + 1)}
    for e in leer_edificios(descargar_osm(e0 - MARGEN, n0 - MARGEN, e1 + MARGEN, n1 + MARGEN)):
        b = bloque_de(e.contorno.centroid.x, e.contorno.centroid.y)
        if b in por_bloque:
            por_bloque[b].append(e)
    todos = [e for lista in por_bloque.values() for e in lista]
    if todos:
        x0, y0, x1, y1 = shapely.total_bounds([e.contorno for e in todos])
        terreno = Terreno.descargar(x0, y0, x1, y1)
        superficie = Terreno.descargar(x0, y0, x1, y1, leer=partial(leer_hoja, modelo="S"))
        asignar_alturas(todos, terreno, superficie)
    return por_bloque


def main():
    p = argparse.ArgumentParser(description="Genera .glb por bloque que solo contienen edificios")
    p.add_argument("--i", nargs=2, type=int, default=[-1, 0], metavar=("DESDE", "HASTA"))
    p.add_argument("--j", nargs=2, type=int, default=[-1, 0], metavar=("DESDE", "HASTA"))
    a = p.parse_args()
    if a.i[0] > a.i[1] or a.j[0] > a.j[1]:
        p.error("DESDE no puede ser mayor que HASTA")
    SALIDA.mkdir(parents=True, exist_ok=True)
    fichas = []
    for (i, j), lista in generar(a.i[0], a.j[0], a.i[1], a.j[1]).items():
        nombre = nombre_bloque(i, j)
        ruta = SALIDA / f"{nombre}.glb"
        if not lista:
            ruta.unlink(missing_ok=True)
            print(f"{nombre}: sin edificios")
            continue
        m = malla_edificios(lista, i, j)
        escribir_glb(ruta, {"edificios": m}, FUENTE)
        print(f"{nombre}: {len(lista)} edificios, {len(m.triangulos)} triángulos, "
              f"origen de altura {dict(Counter(e.origen for e in lista))}")
        fichas += [{"id": e.id, "bloque": nombre, "alto": round(e.alto, 1), "origen": e.origen,
                    "nombre": e.etiquetas.get("name", "")} for e in lista]
    (SALIDA / "edificios.json").write_text(json.dumps(fichas, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()

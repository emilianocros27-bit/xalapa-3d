#!/usr/bin/env python3
"""Edificios por bloque: contornos de Overture Maps y alturas medidas con LiDAR.

La altura del techo sale del modelo de superficie de INEGI (2009). Si ahí no
había nada construido, se usan los pisos de Overture o un valor estimado; cada
edificio registra de dónde salió su altura.
"""
import argparse
import json
import re
import zlib
from collections import Counter
from dataclasses import dataclass, field
from functools import partial

import mapbox_earcut as earcut
import numpy as np
import shapely
from shapely.geometry import Polygon
from shapely.geometry.polygon import orient

import fachadas
import lugares
from contrato import H0, bloque_de, esquina, nombre_bloque
from glb import Malla, escribir_glb
from overture import descargar, geometria_utm
from terreno import RAIZ, Terreno, leer_hoja

SALIDA = RAIZ / "salida" / "edificios"
FUENTE = "© OpenStreetMap contributors, Overture Maps Foundation, Microsoft, Google (ODbL). Alturas: INEGI, MDE LiDAR 5 m"
COLOR = (0.62, 0.55, 0.45)
MARGEN = 100        # metros extra: edificios que cruzan el borde de la zona
CIMIENTO = 0.5      # metros bajo el suelo, para no dejar huecos en pendientes
ALTO_MINIMO = 2.2   # menos que esto en el LiDAR: no había edificio en 2009
ALTO_PISO = 3.0
PISOS_ESTIMADOS = 2
AREA_MINIMA = 9.0
ESBELTEZ = 1.5      # alto / raíz del área; más que esto suele ser un árbol encima
OMITIR = {"roof"}   # techumbres sin muros
ORIGEN_AGREGADOS = (718000, 2160500)
# Edificios que Overture no trae, trazados sobre el LiDAR de INEGI: id, nombre
# y contorno en metros desde ORIGEN_AGREGADOS.
AGREGADOS = [
    ("propio/beaterio-oriente", "", [(146.1, -62.2), (167.6, -63.1), (170.2, -63.2), (170.0, -72.6), (161.5, -73.4),
                                     (155.4, -79.5), (154.6, -87.4), (144.4, -86.1)]),
    ("propio/hotel-salmones", "Hotel Salmones", [(131, -99), (171.3, -102.4), (171.3, -118.5), (143, -116), (143, -130),
                                                 (154, -132), (154, -147), (123.5, -147), (124.5, -140), (130, -118)]),
    ("propio/primo-verdad-esquina", "", [(163, -119), (173, -119), (174.5, -147), (156, -147), (156, -132), (163, -131)]),
    ("propio/colegio-norte", "", [(191.9, 140.2), (205, 140.5), (204.8, 147.4), (191.8, 147.1)]),
    ("propio/colegio-sur", "", [(192.2, 127), (192.4, 105.2), (200.5, 105.6), (200.9, 121), (200.9, 127.1)]),
]



@dataclass
class Edificio:
    id: str               # "way/123" si viene de OSM; si no, el ID de Overture
    contorno: Polygon     # UTM
    datos: dict = field(default_factory=dict)
    base: float = 0.0     # metros sobre el nivel del mar
    techo: float = 0.0
    alto: float = 0.0     # del suelo medio al techo
    origen: str = ""      # lidar, overture o estimado
    terreno: Terreno = None  # suelo bajo el edificio, para medir los muros
    modelado: bool = False   # sus ventanas son piezas aparte, no del shader
    pretil: float = 0.0      # metros que sube el muro sobre la azotea
    tejado: Polygon = None   # cuadrilátero que cubre la teja; si falta, es azotea

    @property
    def pisos(self):
        return max(1, int(self.datos.get("pisos") or round(self.alto / ALTO_PISO)))

    @property
    def azar(self):
        """De 0 a 0.99, siempre igual para el mismo edificio."""
        return zlib.crc32(self.id.encode()) % 100 / 100


def _identidad(fila):
    """(id, fuente del contorno). OSM llega como "w123@4" y pasa a "way/123"."""
    principal = next((s for s in fila["sources"] if not s.get("property")), {})
    m = re.match(r"([nwr])(\d+)", principal.get("record_id") or "")
    if principal.get("dataset") == "OpenStreetMap" and m:
        return {"n": "node", "w": "way", "r": "relation"}[m[1]] + "/" + m[2], "OpenStreetMap"
    return fila["id"], principal.get("dataset", "")


def leer_edificios(filas):
    lista = []
    for f in filas:
        if f.get("class") in OMITIR or f.get("is_underground"):
            continue
        ident, fuente = _identidad(f)
        datos = {"fuente": fuente, "nombre": (f.get("names") or {}).get("primary") or "",
                 "alto": f.get("height"), "pisos": f.get("num_floors")}
        for parte in shapely.get_parts(shapely.make_valid(geometria_utm(f))):
            if parte.geom_type == "Polygon" and parte.area >= AREA_MINIMA:
                lista.append(Edificio(ident, orient(parte), datos))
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


def agregados(zona):
    """Edificios de AGREGADOS que tocan la zona UTM."""
    cuadro = shapely.box(*zona)
    lista = [Edificio(i, orient(Polygon(np.add(puntos, ORIGEN_AGREGADOS))), {"fuente": "INEGI", "nombre": nombre})
             for i, nombre, puntos in AGREGADOS]
    return [e for e in lista if e.contorno.intersects(cuadro)]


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


def asignar_alturas(edificios, terreno, superficie):
    for e in edificios:
        x, y = _muestras(e.contorno)
        suelo = terreno.altura(x, y)
        borde = np.vstack([np.asarray(a.segmentize(5).coords) for a in (e.contorno.exterior, *e.contorno.interiors)])
        orilla = terreno.altura(borde[:, 0], borde[:, 1])
        medido = float(np.median(superficie.altura(x, y) - suelo))
        declarado = e.datos.get("alto") or ALTO_PISO * (e.datos.get("pisos") or 0)
        # Solo en contornos detectados por satélite: los de OSM los trazó alguien.
        arbol = e.datos.get("fuente") != "OpenStreetMap" and medido > ESBELTEZ * e.contorno.area ** 0.5
        if medido >= ALTO_MINIMO and not arbol:
            alto, e.origen = medido, "lidar"
        elif declarado:
            alto, e.origen = declarado, "overture"
        else:
            alto, e.origen = ALTO_PISO * PISOS_ESTIMADOS, "estimado"
        e.base = float(orilla.min()) - CIMIENTO
        # En una ladera, el techo nunca queda enterrado del lado alto.
        e.techo = max(float(np.median(suelo)) + alto, float(orilla.max()) + ALTO_MINIMO)
        e.alto = e.techo - float(np.median(suelo))
        e.terreno = terreno


def mallas_edificios(edificios, i, j):
    """Muros y techos y, en otras mallas, la teja."""
    extra, hastiales, pretiles = fachadas.detallar(edificios, i, j)
    return [malla_edificios(edificios, i, j, hastiales, pretiles), *extra]


def malla_edificios(edificios, i, j, hastiales=(), pretiles=()):
    """Una sola malla con muros y techos planos, local al bloque.

    Las UV llevan metros y datos del edificio, no texturas: ver CONTRATO.md.
    """
    este0, norte0 = esquina(i, j)
    posiciones, normales, triangulos, uvs, uvs2, total = [], [], [], [], [], 0
    for e in edificios:
        anillos = [np.asarray(a.coords)[:-1] - (este0, norte0) for a in (e.contorno.exterior, *e.contorno.interiors)]
        y0, y1 = e.base - H0, e.techo - H0
        clave = (0 if e.modelado else e.pisos) + e.azar
        corona = y1 + e.pretil
        for a in anillos:  # exterior antihorario y huecos horarios: el muro mira afuera
            b = np.roll(a, -1, axis=0)
            d = b - a
            largo = np.linalg.norm(d, axis=1)
            a, b, d, largo = (q[largo > 1e-6] for q in (a, b, d, largo))
            n = len(a)
            v = np.empty((n, 4, 3))
            v[:, 0], v[:, 1] = (np.column_stack([q[:, 0], np.full(n, y0), -q[:, 1]]) for q in (a, b))
            v[:, 2], v[:, 3] = (np.column_stack([q[:, 0], np.full(n, corona), -q[:, 1]]) for q in (b, a))
            normal = np.column_stack([d[:, 1], np.zeros(n), d[:, 0]]) / largo[:, None]
            sa, sb = (e.terreno.altura(q[:, 0] + este0, q[:, 1] + norte0) - H0 for q in (a, b))
            cero = np.zeros(n)
            uvs.append(np.stack([np.column_stack(q) for q in ((cero, y0 - sa), (largo, y0 - sb),
                                                             (largo, corona - sb), (cero, corona - sa))], 1).reshape(-1, 2))
            uvs2.append(np.repeat(np.column_stack([largo, np.full(n, clave)]), 4, axis=0))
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
        uvs.append(p)
        uvs2.append(np.tile([float(e.tejado is not None), clave], (len(p), 1)))
        triangulos.append(t + total)
        total += len(p)
    for v, normal, largo, e in hastiales:
        suelo = e.terreno.altura(v[:, 0] + este0, norte0 - v[:, 2]) - H0
        posiciones.append(v)
        normales.append(np.tile(normal, (3, 1)))
        uvs.append(np.column_stack([(0.0, largo, largo / 2), v[:, 1] - suelo]))
        uvs2.append(np.tile([largo, e.azar], (3, 1)))
        triangulos.append(np.array([[total, total + 1, total + 2]]))
        total += 3
    for e, v, normal, t, plano in pretiles:
        posiciones.append(v)
        normales.append(normal)
        uvs.append(np.column_stack([v[:, 0], -v[:, 2]]) if plano else np.column_stack([v[:, 0] + v[:, 2], v[:, 1] - (e.techo - H0) + 2.0]))
        uvs2.append(np.tile([0.0 if plano else 1.0, e.azar], (len(v), 1)))
        triangulos.append(t + total)
        total += len(v)
    return Malla(np.vstack(posiciones), np.vstack(normales), np.vstack(triangulos), COLOR,
                 uv=np.vstack(uvs), uv2=np.vstack(uvs2))


PARQUE_MAXIMO = 250.0   # metros por lado; más grande, no se alcanza a ver completo
JARDIN_MINIMO = 0.25    # con menos, faltan jardines por dibujar


def plazas(zona):
    """Áreas peatonales (plazas, explanadas) que tocan la zona UTM.

    También los parques que traen dibujados sus jardines: el resto es piso.
    """
    e0, n0, e1, n1 = zona
    amplia = (e0 - PARQUE_MAXIMO, n0 - PARQUE_MAXIMO, e1 + PARQUE_MAXIMO, n1 + PARQUE_MAXIMO)
    formas = {"pedestrian": [], "park": [], "grass": []}
    for f in descargar("land_use", amplia):
        clase = "pedestrian" if f.get("subtype") == "pedestrian" else f.get("class")
        g = geometria_utm(f)
        if clase in formas and g.geom_type in ("Polygon", "MultiPolygon"):
            formas[clase].append(shapely.make_valid(g))
    salida = formas["pedestrian"]
    if formas["grass"]:
        jardines = shapely.union_all(formas["grass"])
        for p in formas["park"]:
            x0, y0, x1, y1 = p.bounds
            if max(x1 - x0, y1 - y0) < PARQUE_MAXIMO and p.intersection(jardines).area >= JARDIN_MINIMO * p.area:
                salida.append(p.difference(jardines))
    cuadro = shapely.box(*zona)
    return [g for g in salida if g.intersects(cuadro)]


def quitar_falsos(edificios, abiertas):
    """El satélite confunde toldos y árboles de las plazas con edificios."""
    abierto = shapely.union_all(abiertas)
    return [e for e in edificios if e.datos.get("fuente") == "OpenStreetMap"
            or e.contorno.intersection(abierto).area < 0.5 * e.contorno.area]


def contornos(zona):
    """Edificios que tocan la zona UTM, sin alturas."""
    e0, n0, e1, n1 = zona
    amplia = (e0 - MARGEN, n0 - MARGEN, e1 + MARGEN, n1 + MARGEN)
    leidos = quitar_falsos(leer_edificios(descargar("building", amplia)), plazas(amplia))
    # Si Overture los suma algún día, no salen dos veces.
    return quitar_repetidos(leidos + agregados(amplia))


def reemplazados(carpeta=RAIZ / "godot" / "landmarks"):
    """IDs que ya tienen modelo propio, según REEMPLAZA de cada lugar icónico."""
    ids = set()
    for guion in sorted(carpeta.glob("*.gd")):
        for lista in re.findall(r"^const REEMPLAZA\b[^=]*=\s*\[(.*?)\]", guion.read_text(encoding="utf-8"), re.M | re.S):
            ids |= set(re.findall(r'"([^"]+)"', lista))
    return ids


def despejados(carpeta=RAIZ / "godot" / "landmarks"):
    """Suelo UTM que ocupan los lugares icónicos además de sus edificios.

    Sale de la constante opcional DESPEJA: polígonos en (x, fondo), los ejes de
    `Obra.levantar`. Ahí no van coches, postes, faroles, bancas ni árboles.
    """
    return shapely.union_all([shapely.make_valid(Polygon(lugares.a_utm(marco, *p.T)))
                              for marco, p in lugares.poligonos("DESPEJA", 2, carpeta)])


def generar(i0, j0, i1, j1):
    """{(i, j): [Edificio]} con alturas; cada edificio va donde cae su centroide."""
    e0, n0 = esquina(i0, j0)
    e1, n1 = esquina(i1 + 1, j1 + 1)
    por_bloque = {(i, j): [] for i in range(i0, i1 + 1) for j in range(j0, j1 + 1)}
    con_modelo = reemplazados()
    for e in contornos((e0, n0, e1, n1)):
        b = bloque_de(e.contorno.centroid.x, e.contorno.centroid.y)
        # Se quitan aquí y no en `contornos`: las calles y árboles deben respetarlos.
        if b in por_bloque and e.id not in con_modelo:
            por_bloque[b].append(e)
    todos = [e for lista in por_bloque.values() for e in lista]
    if todos:
        x0, y0, x1, y1 = shapely.total_bounds([e.contorno for e in todos])
        terreno = Terreno.descargar(x0, y0, x1, y1)
        superficie = Terreno.descargar(x0, y0, x1, y1, leer=partial(leer_hoja, modelo="S"))
        asignar_alturas(todos, terreno, superficie)
        fachadas.preparar(todos)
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
                    "contorno": e.datos["fuente"], "nombre": e.datos["nombre"]} for e in lista]
    (SALIDA / "edificios.json").write_text(json.dumps(fichas, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Calles por bloque: calzada, banquetas, plazas, escalinatas y pintura.

Parte de los ejes viales de Overture. Ensancha cada eje según su tipo, recorta
los edificios y pega el resultado a los triángulos del terreno. Los anchos son
estimados: Overture no trae el ancho de estas calles.
"""
import argparse
from collections import Counter, defaultdict

import mapbox_earcut as earcut
import numpy as np
import shapely
from shapely.geometry import Point, box
from shapely.ops import substring

from contrato import H0, LADO, esquina, nombre_bloque
from edificios import contornos, plazas
from glb import Malla, escribir_glb
from overture import FUENTE, descargar, geometria_utm
from terreno import PASO, RAIZ, Terreno

SALIDA = RAIZ / "salida" / "calles"
MARGEN = 40        # calles de fuera que asoman al bloque
BANQUETA = 1.6     # metros de ancho
LEJOS_DE_CALLE = 2.5   # una banqueta a más que esto de la calle es un andador

# clase: (ancho en un sentido, ancho en doble sentido, material, lleva banqueta)
VIAS = {
    "motorway": (8.0, 14.0, "asfalto", False),
    "trunk": (8.0, 14.0, "asfalto", True),
    "primary": (7.5, 11.0, "asfalto", True),
    "secondary": (7.0, 10.0, "asfalto", True),
    "tertiary": (6.0, 8.0, "asfalto", True),
    "residential": (5.5, 7.0, "concreto", True),
    "unclassified": (5.0, 6.0, "concreto", True),
    "living_street": (4.5, 5.5, "adoquin", True),
    "service": (3.5, 4.5, "concreto", False),
    "unknown": (4.0, 4.0, "concreto", False),
    "pedestrian": (5.0, 5.0, "adoquin", False),
    "footway": (2.0, 2.0, "andador", False),
    "path": (1.5, 1.5, "andador", False),
    "cycleway": (2.0, 2.0, "andador", False),
    "steps": (2.5, 2.5, "escalones", False),
}
# En un cruce gana el primero. Metros sobre el suelo y color lineal de respaldo.
CAPAS = {
    "asfalto": (0.06, (0.045, 0.047, 0.05)),
    "concreto": (0.06, (0.24, 0.235, 0.22)),
    "adoquin": (0.07, (0.16, 0.13, 0.11)),
    "escalones": (0.10, (0.22, 0.20, 0.17)),
    "andador": (0.08, (0.30, 0.27, 0.23)),
    "banqueta": (0.21, (0.36, 0.34, 0.31)),
}
SOBRE_CALZADA = 0.03
PINTURA = {"pintura_blanca": (0.75, 0.75, 0.72), "pintura_amarilla": (0.72, 0.45, 0.04)}
CON_RAYA = {"motorway", "trunk", "primary", "secondary", "tertiary"}
VEHICULOS = {k for k, v in VIAS.items() if v[2] in ("asfalto", "concreto")} | {"living_street"}
VACIO = shapely.Polygon()


def tramos_visibles(linea, fila):
    """Quita las partes subterráneas o bajo techo."""
    fuera = []
    for r in fila.get("level_rules") or []:
        if (r.get("value") or 0) < 0:
            fuera.append(r.get("between") or [0, 1])
    for r in fila.get("road_flags") or []:
        if {"is_tunnel", "is_indoor"} & set(r.get("values") or []):
            fuera.append(r.get("between") or [0, 1])
    partes, inicio = [], 0.0
    for a, b in sorted(fuera) + [[1.0, 1.0]]:
        if a > inicio:
            partes.append(substring(linea, inicio, a, normalized=True))
        inicio = max(inicio, b)
    return [p for p in partes if p.geom_type == "LineString" and p.length > 0.1]


def puentes_de(fila, linea):
    """Las partes de la calle que son puente. Los dibuja `puentes.py`."""
    return [substring(linea, *(r.get("between") or (0, 1)), normalized=True)
            for r in fila.get("road_flags") or [] if "is_bridge" in (r.get("values") or [])]


def sin_puentes(fila, linea, partes):
    """Lo que queda pegado al suelo de esas partes de la calle."""
    puentes = puentes_de(fila, linea)
    if not puentes:
        return partes
    quita = shapely.union_all([p.buffer(0.05, cap_style="flat") for p in puentes])
    return [p for l in partes for p in shapely.get_parts(shapely.difference(l, quita))
            if p.geom_type == "LineString" and p.length > 0.3]


def un_sentido(fila):
    for r in fila.get("access_restrictions") or []:
        cuando = r.get("when") or {}
        if r.get("access_type") == "denied" and cuando.get("heading") and not cuando.get("mode") \
                and not cuando.get("vehicle") and not cuando.get("using"):
            return True
    return False


def material_de(fila, clase):
    for r in fila.get("road_surface") or []:
        if r.get("value") == "paving_stones" and clase != "steps":
            return "adoquin"
    return VIAS[clase][2]


def _rayas(linea, largo, hueco, ancho):
    inicios = np.arange(hueco / 2, linea.length - largo, largo + hueco)
    return [substring(linea, s, s + largo).buffer(ancho / 2, cap_style="flat") for s in inicios]


def trazar(vias, explanadas, edificios):
    """{material: polígono UTM} sin traslapes entre materiales de suelo."""
    piezas, aceras, sueltas, pintura = defaultdict(list), [], [], defaultdict(list)
    nudos, centrales, cruces = defaultdict(set), [], []
    for f in vias:
        clase, sub = f.get("class"), f.get("subclass")
        if f.get("subtype") != "road" or clase not in VIAS:
            continue
        completa = geometria_utm(f)
        for linea in tramos_visibles(completa, f):
            if sub == "crosswalk":
                cruces.append(linea)
                continue
            if sub == "sidewalk":
                sueltas.append(linea)  # las banquetas salen del borde de la calle
                continue
            solo = un_sentido(f)
            ancho = VIAS[clase][0 if solo else 1]
            if sub in ("alley", "driveway", "parking_aisle"):
                ancho = VIAS["service"][0]
            apoyadas = sin_puentes(f, completa, [linea])
            for parte in apoyadas:
                piezas[material_de(f, clase)].append(parte.buffer(ancho / 2, quad_segs=4))
                if VIAS[clase][3]:
                    aceras.append(parte.buffer(ancho / 2 + BANQUETA, quad_segs=4))
            if clase in VEHICULOS:
                for c in f.get("connectors") or []:
                    p = linea.interpolate(c["at"], normalized=True)
                    nudos[c["connector_id"]].add((f["id"], round(p.x, 1), round(p.y, 1), 0 < c["at"] < 1))
            if clase in CON_RAYA:
                centrales += [(p, "pintura_blanca" if solo else "pintura_amarilla") for p in apoyadas]
    piezas["adoquin"] += explanadas
    if sueltas:
        # En los parques, OpenStreetMap marca andadores como banquetas.
        junto = shapely.union_all(aceras).buffer(LEJOS_DE_CALLE) if aceras else VACIO
        piezas["andador"] += [p.buffer(1.1, quad_segs=4) for l in sueltas
                              for p in shapely.get_parts(shapely.difference(l, junto)) if p.length > 6]

    obstaculos = shapely.union_all(edificios) if edificios else VACIO
    capas, ocupado = {}, obstaculos
    for material in CAPAS:
        if material == "banqueta":
            continue
        forma = shapely.union_all(piezas[material]) if piezas[material] else VACIO
        capas[material] = forma.difference(ocupado)
        ocupado = ocupado.union(forma)
    calzada = shapely.union_all([capas["asfalto"], capas["concreto"]])
    capas["banqueta"] = (shapely.union_all(aceras) if aceras else VACIO).difference(ocupado)

    # Sin raya dentro de los cruces: ahí se juntan 3 o más brazos.
    esquinas = [Point(x, y).buffer(8) for grupo in nudos.values()
                if sum(2 if medio else 1 for *_, medio in grupo) >= 3 for _, x, y, _ in grupo]
    libre = calzada.difference(shapely.union_all(esquinas)) if esquinas else calzada
    for linea, color in centrales:
        pintura[color] += _rayas(linea, 3.0, 5.0, 0.12)
    for color in PINTURA:
        capas[color] = shapely.union_all(pintura[color]).intersection(libre) if pintura[color] else VACIO
    cebra = [substring(c, s, s + 0.4).buffer(1.5, cap_style="flat") for c in cruces for s in np.arange(0.2, c.length - 0.4, 0.8)]
    if cebra:
        capas["pintura_blanca"] = capas["pintura_blanca"].union(shapely.union_all(cebra).intersection(calzada))
    return capas


def _poligonos(geometria):
    return [p for p in shapely.get_parts(geometria) if p.geom_type == "Polygon" and p.area > 1e-4]


def _triangular(poligono):
    anillos = [np.asarray(a.coords)[:-1] for a in (poligono.exterior, *poligono.interiors)]
    p = np.vstack(anillos)
    centro = p.mean(axis=0)  # coordenadas UTM grandes: earcut trabaja mejor cerca de 0
    t = earcut.triangulate_float64(p - centro, np.cumsum([len(a) for a in anillos]).astype(np.uint32))
    return p[np.asarray(t, dtype=np.int64)].reshape(-1, 3, 2)


def cortar(region, i, j, paso=PASO):
    """Triángulos (n, 3, 2) de la región, cortados por los del terreno.

    Cada trozo cae dentro de un solo triángulo del suelo, así que queda plano y
    pegado a él.
    """
    e0, n0 = esquina(i, j)
    region = shapely.intersection(region, box(e0, n0, e0 + LADO, n0 + LADO))
    if region.is_empty:
        return np.empty((0, 3, 2))
    lado = min(10 * paso, LADO)  # losas intermedias: evitan cruzar cada celda con todo el bloque
    k = int(LADO / lado)
    ex, ny = (q.ravel() for q in np.meshgrid(e0 + lado * np.arange(k), n0 + lado * np.arange(k)))
    losas = shapely.intersection(region, shapely.box(ex, ny, ex + lado, ny + lado))
    u, v = (q.ravel() * paso for q in np.meshgrid(np.arange(lado / paso), np.arange(lado / paso)))
    so, se, ne, no = (np.column_stack(q) for q in
                      ((u, v), (u + paso, v), (u + paso, v + paso), (u, v + paso)))
    base = np.concatenate([np.stack([so, se, ne], 1), np.stack([so, ne, no], 1)])
    salida = []
    for x, y, losa in zip(ex, ny, losas):
        if losa.is_empty:
            continue
        tri = base + (x, y)
        celdas = shapely.polygons(tri)
        shapely.prepare(losa)
        llenas = shapely.covers(losa, celdas)
        salida.append(tri[llenas])
        for trozo in shapely.intersection(celdas[~llenas], losa):
            salida += [_triangular(p) for p in _poligonos(trozo)]
    t = np.concatenate(salida) if salida else np.empty((0, 3, 2))
    a, b = t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    area = a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]
    t[area < 0] = t[area < 0][:, ::-1]
    return t[np.abs(area) > 1e-5]


def _alturas(terreno, t, paso):
    """Altura del suelo en cada vértice, en el plano del triángulo que lo contiene."""
    # El vértice puede caer en la orilla de una celda; se consulta un pelo hacia
    # adentro y se corrige con el plano para no leer la celda vecina.
    centro = t.mean(axis=1, keepdims=True)
    q = t + (centro - t) * 1e-6
    return terreno.altura_malla(q[..., 0], q[..., 1], paso)


def malla_suelo(terreno, t, i, j, alto, color, material, paso=PASO):
    e0, n0 = esquina(i, j)
    h = _alturas(terreno, t, paso) + alto - H0
    p = np.stack([t[..., 0] - e0, h, n0 - t[..., 1]], axis=-1).reshape(-1, 3)
    unicos, indice = np.unique(np.round(p, 3), axis=0, return_inverse=True)
    normales = terreno.normal(unicos[:, 0] + e0, n0 - unicos[:, 2])
    tri = indice.reshape(-1, 3)
    tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])]
    return Malla(unicos, normales, tri, color, material)


def malla_guarnicion(terreno, calzada, banqueta, i, j):
    """Cara vertical entre la calzada y la banqueta."""
    e0, n0 = esquina(i, j)
    zona = box(e0, n0, e0 + LADO, n0 + LADO)
    lineas = shapely.intersection(shapely.intersection(calzada, zona).boundary, banqueta.buffer(0.02))
    tramos = [np.asarray(g.coords) for g in shapely.get_parts(shapely.segmentize(lineas, 2.5))
              if g.geom_type == "LineString"]
    if not tramos:
        return None
    a = np.concatenate([c[:-1] for c in tramos])
    b = np.concatenate([c[1:] for c in tramos])
    largo = np.linalg.norm(b - a, axis=1)
    a, b, largo = a[largo > 0.01], b[largo > 0.01], largo[largo > 0.01]
    if not len(a):  # solo se tocan en puntos sueltos
        return None
    izquierda = np.column_stack([a[:, 1] - b[:, 1], b[:, 0] - a[:, 0]]) / largo[:, None]
    medio = (a + b) / 2 + izquierda * 0.05
    shapely.prepare(calzada)
    reves = ~shapely.contains_xy(calzada, medio[:, 0], medio[:, 1])
    a[reves], b[reves] = b[reves].copy(), a[reves].copy()  # la calle queda a la izquierda
    izquierda[reves] *= -1
    dentro = lambda q: np.clip(q, (e0, n0), (e0 + LADO, n0 + LADO))  # noqa: E731
    a, b = dentro(a), dentro(b)
    ha, hb = (terreno.altura_malla(q[:, 0], q[:, 1]) - H0 for q in (a, b))
    abajo, arriba = 0.0, CAPAS["banqueta"][0]
    n = len(a)
    v = np.empty((n, 4, 3))
    for k, (q, h, extra) in enumerate(((b, hb, abajo), (a, ha, abajo), (a, ha, arriba), (b, hb, arriba))):
        v[:, k] = np.column_stack([q[:, 0] - e0, h + extra, n0 - q[:, 1]])
    normal = np.column_stack([izquierda[:, 0], np.zeros(n), -izquierda[:, 1]])
    k = 4 * np.arange(n)[:, None]
    return Malla(v.reshape(-1, 3), np.repeat(normal, 4, axis=0),
                 np.hstack([k, k + 1, k + 2, k, k + 2, k + 3]).reshape(-1, 3),
                 CAPAS["banqueta"][1], "guarnicion")


def mallas_bloque(terreno, capas, i, j):
    lista = []
    for material, region in capas.items():
        if material in PINTURA:
            alto, color = CAPAS["asfalto"][0] + SOBRE_CALZADA, PINTURA[material]
        else:
            alto, color = CAPAS[material]
        t = cortar(region, i, j)
        if len(t):
            lista.append(malla_suelo(terreno, t, i, j, alto, color, material))
    calzada = shapely.union_all([capas[m] for m in ("asfalto", "concreto", "adoquin")])
    guarnicion = malla_guarnicion(terreno, calzada, capas["banqueta"], i, j)
    return lista + ([guarnicion] if guarnicion else [])


def capas_de_zona(zona):
    e0, n0, e1, n1 = zona
    amplia = (e0 - MARGEN, n0 - MARGEN, e1 + MARGEN, n1 + MARGEN)
    vias = descargar("segment", amplia)
    return trazar(vias, plazas(amplia), [e.contorno for e in contornos(zona)])


def generar(i0, j0, i1, j1):
    """{(i, j): [Malla]}"""
    zona = (*esquina(i0, j0), *esquina(i1 + 1, j1 + 1))
    terreno = Terreno.descargar(*zona)
    capas = capas_de_zona(zona)
    return {(i, j): mallas_bloque(terreno, capas, i, j)
            for i in range(i0, i1 + 1) for j in range(j0, j1 + 1)}


def main():
    p = argparse.ArgumentParser(description="Genera .glb por bloque que solo contienen calles")
    p.add_argument("--i", nargs=2, type=int, default=[-1, 0], metavar=("DESDE", "HASTA"))
    p.add_argument("--j", nargs=2, type=int, default=[-1, 0], metavar=("DESDE", "HASTA"))
    a = p.parse_args()
    if a.i[0] > a.i[1] or a.j[0] > a.j[1]:
        p.error("DESDE no puede ser mayor que HASTA")
    SALIDA.mkdir(parents=True, exist_ok=True)
    for (i, j), mallas in generar(a.i[0], a.j[0], a.i[1], a.j[1]).items():
        nombre = nombre_bloque(i, j)
        ruta = SALIDA / f"{nombre}.glb"
        if not mallas:
            ruta.unlink(missing_ok=True)
            print(f"{nombre}: sin calles")
            continue
        escribir_glb(ruta, {"calles": mallas}, FUENTE)
        print(f"{nombre}: {dict(Counter({m.material: len(m.triangulos) for m in mallas}))}")


if __name__ == "__main__":
    main()

"""Fachadas y techos: ventanas, balcones, pretiles, tinacos y teja.

Nada de esto viene de una medición. Overture y el LiDAR dan contorno, pisos y
altura; aquí se completa con lo común en Xalapa. Cada edificio se decide con un
número fijo que sale de su ID, así que el resultado siempre es el mismo.

Los tejados y pretiles son mallas. Las piezas repetidas (ventanas, balcones,
puertas) solo se anotan como posición, giro y tamaño: el visor dibuja copias.
"""
import hashlib

import mapbox_earcut as earcut
import numpy as np
import shapely
from shapely.geometry.polygon import orient

from contrato import H0, esquina
from glb import Malla

ALERO = 0.45
PENDIENTE = 0.42
GRUESO = 0.12
FONDO_PRETIL = 0.18
# Color de respaldo, RGB lineal, si el visor no tiene ese material.
COLORES = {"teja": (0.27, 0.085, 0.045), "madera": (0.07, 0.035, 0.02)}
# Un renglón de 8 float32 por pieza. (x, y, z): centro de la base, sobre el muro
# y local al bloque. `giro`: radianes alrededor de Y; el frente mira a +Z.
COLUMNAS = ("x", "y", "z", "giro", "ancho", "alto", "tipo", "azar")
VENTANA, VENTANA_ALTA, BALCON, PUERTA, CORTINA, TINACO, CORNISA = range(7)
TIPOS = ("ventana", "ventana_alta", "balcon", "puerta", "cortina", "tinaco", "cornisa")


def suerte(e, tema):
    """De 0 a 1, fijo por edificio y tema."""
    # Un CRC reparte mal los ID consecutivos.
    return int.from_bytes(hashlib.blake2b(f"{tema}:{e.id}".encode(), digest_size=4).digest(), "big") / 2 ** 32


class Caras:
    """Junta triángulos y cuadros sueltos por material."""

    def __init__(self):
        self.grupos = {}

    def cara(self, material, puntos, uv=None, clave=0.0):
        """Triángulo o cuadro con puntos (este, altura, norte), antihorario por fuera."""
        p = np.asarray(puntos, float) * (1, 1, -1)
        n = np.cross(p[1] - p[0], p[2] - p[0])
        largo = np.linalg.norm(n)
        if largo > 1e-6:
            self.grupos.setdefault(material, []).append((p, n / largo, uv, clave))

    def mallas(self):
        salida = []
        for material, caras in sorted(self.grupos.items()):
            tri, total = [], 0
            for p, *_ in caras:
                tri += [[total, total + 1, total + 2]] + ([[total, total + 2, total + 3]] if len(p) == 4 else [])
                total += len(p)
            con_uv = caras[0][2] is not None
            salida.append(Malla(
                np.vstack([p for p, *_ in caras]), np.vstack([np.tile(n, (len(p), 1)) for p, n, *_ in caras]),
                np.array(tri), COLORES[material], material,
                np.vstack([uv for *_, uv, _ in caras]) if con_uv else None,
                np.vstack([np.tile([0.0, k], (len(p), 1)) for p, _, _, k in caras]) if con_uv else None))
        return salida


def cuadrilatero(poligono):
    """El contorno como cuadrilátero convexo antihorario, o None si no lo es."""
    if poligono.interiors:
        return None
    for tolerancia in (0.2, 0.6, 1.2):
        p = shapely.simplify(poligono, tolerancia)
        if p.geom_type == "Polygon" and len(p.exterior.coords) == 5:
            p = orient(p)
            if abs(p.convex_hull.area - p.area) < 1e-6 and p.symmetric_difference(poligono).area < 0.07 * poligono.area:
                return p
    return None


def preparar(edificios):
    """Decide qué edificios llevan teja y cuáles pretil."""
    for e in edificios:
        e.modelado = True
        if e.pisos <= 2 and 30 <= e.contorno.area <= 380 and suerte(e, "teja") < 0.35:
            e.tejado = cuadrilatero(e.contorno)
        if e.tejado is None and suerte(e, "con pretil") < 0.7:
            e.pretil = 0.4 + 0.5 * suerte(e, "pretil")


def _tejado(piezas, muros, e, origen):
    """Techo de dos o cuatro aguas sobre un cuadrilátero, con alero."""
    y = e.techo - H0
    muro = np.asarray(e.tejado.exterior.coords)[:-1] - origen
    amplio = orient(e.tejado.buffer(ALERO, join_style="mitre", mitre_limit=10))
    alero = np.asarray(amplio.exterior.coords)[:-1] - origen
    if len(alero) != 4:
        return
    # Mismo vértice inicial en ambos anillos.
    alero = np.roll(alero, -int(np.argmin(np.linalg.norm(alero - muro[0], axis=1))), axis=0)
    lados = np.linalg.norm(np.roll(muro, -1, axis=0) - muro, axis=1)
    if lados[0] + lados[2] < lados[1] + lados[3]:  # los lados 0 y 2 son los largos
        muro, alero = np.roll(muro, -1, axis=0), np.roll(alero, -1, axis=0)
    a, b, c, d = alero
    ancho = (np.linalg.norm(b - c) + np.linalg.norm(d - a)) / 2
    largo = (np.linalg.norm(a - b) + np.linalg.norm(c - d)) / 2
    sube = min(PENDIENTE * ancho / 2, 2.6)
    base = y - ALERO * sube / (ancho / 2)
    f0, f1 = (d + a) / 2, (b + c) / 2         # extremos de la cumbrera
    cuatro = suerte(e, "aguas") < 0.4 and largo > 1.15 * ancho
    if cuatro:
        eje = (f1 - f0) / np.linalg.norm(f1 - f0)
        f0, f1 = f0 + eje * ancho / 2, f1 - eje * ancho / 2
    alto = lambda p, h: (p[0], h, p[1])
    clave = e.azar
    pend = np.hypot(ancho / 2, sube)
    def agua(p, q, *cima):
        """Una falda: `p` a `q` es el alero; `cima`, uno o dos puntos de la cumbrera."""
        w = np.linalg.norm(q - p)
        u = (q - p) / w
        uv = np.array([(0, 0), (w, 0), *((np.dot(r - p, u), pend) for r in cima)])
        puntos = [alto(p, base), alto(q, base), *(alto(r, base + sube) for r in cima)]
        piezas.cara("teja", puntos, uv, clave)
        piezas.cara("madera", [(x, h - GRUESO, z) for x, h, z in puntos[::-1]])
        piezas.cara("teja", [alto(p, base - GRUESO), alto(q, base - GRUESO), alto(q, base), alto(p, base)],
                    np.array([(0, 0), (w, 0), (w, GRUESO), (0, GRUESO)]), clave)
    agua(a, b, f1, f0)
    agua(c, d, f0, f1)
    if cuatro:
        agua(b, c, f1)
        agua(d, a, f0)
        return
    for p, q, r, m0, m1 in ((b, c, f1, muro[1], muro[2]), (d, a, f0, muro[3], muro[0])):
        # Canto de las tejas y muro triangular bajo la cumbrera.
        for s, t in ((p, r), (r, q)):
            hs, ht = (base + (sube if k is r else 0.0) for k in (s, t))
            piezas.cara("teja", [alto(s, hs - GRUESO), alto(t, ht - GRUESO), alto(t, ht), alto(s, hs)],
                        np.array([(0, 0), (1, 0), (1, GRUESO), (0, GRUESO)]), clave)
        medio = (m0 + m1) / 2
        w = np.linalg.norm(m1 - m0)
        cima = y + sube * (1 - ALERO / (ancho / 2)) - 0.02
        muros.append((np.array([alto(m0, y), alto(m1, y), alto(medio, cima)]) * (1, 1, -1),
                      np.array([(m1 - m0)[1], 0.0, (m1 - m0)[0]]) / w, w, e))


def _pretil(e, origen):
    """Interior y corona del pretil: [(vértices, normales, triángulos, es corona)]."""
    y0, y1 = e.techo - H0, e.techo - H0 + e.pretil
    dentro = e.contorno.buffer(-FONDO_PRETIL, join_style="mitre")
    if dentro.geom_type != "Polygon" or dentro.is_empty or dentro.interiors or e.contorno.interiors:
        return []
    dentro = orient(dentro)
    fuera, anillo = (np.asarray(p.exterior.coords)[:-1] - origen for p in (e.contorno, dentro))
    p = np.vstack([fuera, anillo])
    t = np.asarray(earcut.triangulate_float64(p, np.array([len(fuera), len(p)], np.uint32)), np.int64).reshape(-1, 3)
    u, w = p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]
    reves = u[:, 0] * w[:, 1] - u[:, 1] * w[:, 0] < 0
    t[reves] = t[reves][:, ::-1]
    corona = (np.column_stack([p[:, 0], np.full(len(p), y1), -p[:, 1]]), np.tile([0.0, 1.0, 0.0], (len(p), 1)), t, True)
    a, b = np.roll(anillo, -1, axis=0), anillo   # al revés: mira hacia la azotea
    d = b - a
    largo = np.linalg.norm(d, axis=1)
    k = largo > 1e-6
    a, b, d, largo = a[k], b[k], d[k], largo[k]
    v = np.stack([np.column_stack([q[:, 0], np.full(len(q), h), -q[:, 1]]) for q, h in ((a, y0), (b, y0), (b, y1), (a, y1))], 1)
    n = np.column_stack([d[:, 1], np.zeros(len(d)), d[:, 0]]) / largo[:, None]
    m = 4 * np.arange(len(a))[:, None]
    return [corona, (v.reshape(-1, 3), np.repeat(n, 4, axis=0), np.hstack([m, m + 1, m + 2, m, m + 2, m + 3]).reshape(-1, 3), False)]


def _tinaco(e, origen):
    """Tinaco sobre una base, en un punto de la azotea lejos de la orilla."""
    zona = e.contorno.buffer(-1.2)
    if zona.is_empty or suerte(e, "tinaco") > 0.7:
        return []
    p = max(shapely.get_parts(zona), key=lambda g: g.area).representative_point()
    return [(p.x - origen[0], e.techo - H0, origen[1] - p.y, 6.28 * suerte(e, "giro"), 1.0, 1.0, TINACO, e.azar)]


def _vanos(e, origen, arbol, vecinos):
    """Puertas, ventanas y balcones en los muros que dan a un espacio abierto."""
    anillo = np.asarray(e.contorno.exterior.coords)[:-1]
    techo, piso = e.techo - H0, e.alto / e.pisos
    tradicional = suerte(e, "estilo") < (0.6 if e.pisos <= 3 else 0.15)
    comercio = suerte(e, "comercio") < 0.3
    modulo = 2.7 + 0.9 * suerte(e, "modulo")
    piezas, puerta_puesta = [], False
    muros = [(p, q, float(np.linalg.norm(q - p))) for p, q in zip(anillo, np.roll(anillo, -1, axis=0))]
    muros = [m for m in muros if m[2] >= 1.9]
    if not muros:
        return piezas
    cuantos = [max(1, int((w - 0.4) / modulo)) for *_, w in muros]
    base = np.vstack([p + ((np.arange(n) + 0.5) / n)[:, None] * (q - p) for (p, q, _), n in zip(muros, cuantos)])
    afuera = np.vstack([np.tile([(q - p)[1] / w, -(q - p)[0] / w], (n, 1)) for (p, q, w), n in zip(muros, cuantos)])
    suelo = np.atleast_1d(e.terreno.altura(base[:, 0], base[:, 1])) - H0
    # Lo que tapa cada vano a 0.7 y 2 m, y si enfrente hay calle o patio amplio.
    tapa, libre = np.full(len(base), -np.inf), np.ones(len(base), bool)
    for fuera in (0.7, 2.0, 5.0):
        for k, o in zip(*arbol.query(shapely.points(base + afuera * fuera), predicate="within")):
            if vecinos[o] is e:
                tapa[k] = np.inf
            elif fuera < 5:
                tapa[k] = max(tapa[k], vecinos[o].techo - H0)
            else:
                libre[k] = False
    desde = 0
    for (p, q, largo), n in zip(muros, cuantos):
        tramo = slice(desde, desde + n)
        desde += n
        giro = np.arctan2(*(q - p)[::-1])
        def poner(tipo, donde, y, ancho, alto):
            piezas.append((donde[0] - origen[0], y, origen[1] - donde[1], giro, ancho, alto, tipo, e.azar))
        calle = bool((libre[tramo] & (tapa[tramo] == -np.inf)).all())
        if calle and largo > 3 and e.tejado is None and suerte(e, "cornisa") < 0.5:
            poner(CORNISA, (p + q) / 2, techo - 0.12, largo, 0.24)
        ancho = min(1.15 if tradicional else 1.6, largo / n - 0.7)
        if ancho < 0.6:
            continue
        for donde, g, t in zip(base[tramo], suelo[tramo], tapa[tramo]):
            for nivel in range(1, 41):
                y = techo - nivel * piso          # piso de este nivel
                if t == np.inf or y + piso - g < 2.2:
                    break
                visible = y + 0.9 > t
                if y - g >= 2.2:                  # todavía hay otro nivel abajo
                    alto = min(2.1, piso - 0.5) if tradicional else min(1.25, piso - 1.2)
                    if not visible or alto < 0.5:
                        continue
                    if tradicional and calle and suerte(e, "balcones") < 0.6:
                        poner(BALCON, donde, y + 0.1, ancho, alto)
                    elif tradicional:
                        poner(VENTANA_ALTA, donde, y + 0.7, ancho, alto - 0.6)
                    else:
                        poner(VENTANA, donde, y + 0.95, ancho, alto)
                    continue
                espacio = y + piso - g
                if visible and calle and comercio and largo / n > 2.6:
                    poner(CORTINA, donde, g, min(2.4, largo / n - 0.6), min(2.4, espacio - 0.35))
                elif visible and calle and not puerta_puesta:
                    poner(PUERTA, donde, g, min(1.1, ancho), min(2.3, espacio - 0.3))
                    puerta_puesta = True
                elif visible and espacio > 2.3:
                    poner(VENTANA_ALTA if tradicional else VENTANA, donde, g + 0.9, ancho, min(1.5, espacio - 1.2))
                break
    return piezas


def detallar(lista, i, j):
    """Mallas de teja y los muros que se suman a la de `edificios`.

    Devuelve (mallas, hastiales, pretiles), con hastial = muro triangular.
    """
    origen = np.array(esquina(i, j), float)
    caras, hastiales, pretiles = Caras(), [], []
    for e in lista:
        if e.tejado is not None:
            _tejado(caras, hastiales, e, origen)
        if e.pretil:
            pretiles += [(e, *parte) for parte in _pretil(e, origen)]
    return caras.mallas(), hastiales, pretiles


def piezas(lista, i, j, vecinos):
    """(n, 8) float32 con las piezas repetidas del bloque; ver COLUMNAS."""
    origen = np.array(esquina(i, j), float)
    arbol = shapely.STRtree([v.contorno for v in vecinos])
    filas = []
    for e in lista:
        filas += _vanos(e, origen, arbol, vecinos)
        if e.tejado is None:
            filas += _tinaco(e, origen)
    return np.array(filas, "<f4").reshape(-1, len(COLUMNAS))

"""Mobiliario urbano: postes, cables, faroles, bancas, barandales y coches.

Se reparte sobre calles, andadores y orillas reales de Overture, pero ninguna
fuente dice dónde está cada pieza: es una aproximación, siempre igual para el
mismo tramo. Usa el formato de piezas repetidas de CONTRATO.md.
"""
import hashlib

import numpy as np
import shapely

import calles
import edificios
import naturaleza
import puentes
from contrato import H0, LADO, esquina
from overture import descargar, geometria_utm
from terreno import Terreno

POSTE, CABLE, FAROL, BANCA, BARANDAL, COCHE = range(7, 13)
TIPOS = ("poste", "cable", "farol", "banca", "barandal", "coche")
# En estas piezas `alto` es lo que sube el suelo a lo largo de `ancho`.
INCLINADAS = (CABLE, BARANDAL, COCHE)
MARGEN = 60
ENTRE_POSTES = 32.0
CRUCE = 38.0           # cable de una calle a la siguiente
CABLE_MINIMO = 5.0
ENTRE_FAROLES = 16.0
CAJON = 6.2            # metros por coche estacionado
LARGO_COCHE = 4.2
TRAMO_BARANDAL = 2.5
SESGO = 0.5  # seno del ángulo desde el que un andador cruza la orilla en vez de seguirla
LAGO_MINIMO = 3000     # m²
CON_POSTES = {"primary", "secondary", "tertiary", "residential", "unclassified", "living_street"}
CON_COCHES = {"tertiary": 0.22, "residential": 0.36, "unclassified": 0.25, "living_street": 0.2}
ANDADORES = {"pedestrian", "footway", "path"}
VERDES = {"park", "garden", "plaza", "pedestrian"}


def suertes(tema, n):
    """`n` números de 0 a 1, siempre los mismos para ese tema."""
    semilla = int.from_bytes(hashlib.blake2b(tema.encode(), digest_size=8).digest(), "big")
    return np.random.default_rng(semilla).random(n)


def a_lo_largo(linea, metros):
    """(puntos, direcciones unitarias) de la línea a esas distancias."""
    metros = np.asarray(metros, float)
    a = shapely.get_coordinates(shapely.line_interpolate_point(linea, np.clip(metros - 0.5, 0, linea.length)))
    b = shapely.get_coordinates(shapely.line_interpolate_point(linea, np.clip(metros + 0.5, 0, linea.length)))
    d = b - a
    return shapely.get_coordinates(shapely.line_interpolate_point(linea, metros)), d / np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]


def a_la_derecha(d):
    return np.column_stack([d[:, 1], -d[:, 0]])


class Lugar:
    """Qué ocupa el suelo, para no encimar piezas."""

    def __init__(self, casas, calzada, agua):
        self.casas, self.calzada, self.agua = casas, calzada, agua
        for g in (casas, calzada, agua):
            shapely.prepare(g)

    def libre(self, p, en_calle=False):
        fuera = ~shapely.contains_xy(self.casas, p[:, 0], p[:, 1]) & ~shapely.contains_xy(self.agua, p[:, 0], p[:, 1])
        return fuera & (shapely.contains_xy(self.calzada, p[:, 0], p[:, 1]) == en_calle)


def _tramos(vias, clases):
    for fila in vias:
        if fila.get("class") in clases:
            completa = geometria_utm(fila)
            partes = calles.sin_puentes(fila, completa, calles.tramos_visibles(completa, fila))
            for k, linea in enumerate(partes):
                ancho = calles.VIAS[fila["class"]][0 if calles.un_sentido(fila) else 1]
                yield f"{fila['id']}/{k}", fila["class"], linea, ancho


def postes(vias, lugar):
    """[(punto, dirección)] por tramo, y los pares de postes que une un cable."""
    puestos, rumbo, pares, orillas = [], [], [], []
    for ident, _, linea, ancho in _tramos(vias, CON_POSTES):
        if linea.length < 14:
            continue
        n = max(1, round(linea.length / ENTRE_POSTES))
        p, d = a_lo_largo(linea, (np.arange(n) + 0.5) * linea.length / n)
        if suertes(f"lado {ident}", 1)[0] < 0.5:
            d = -d
        p = p + a_la_derecha(d) * (ancho / 2 + 0.45)
        anterior, primero = None, None
        for punto, dire, libre in zip(p, d, lugar.libre(p)):
            if not libre:
                anterior = None
                continue
            puestos.append(punto)
            rumbo.append(dire)
            k = len(puestos) - 1
            if anterior is not None:
                pares.append((anterior, k))
            anterior = k
            primero = k if primero is None else primero
        if primero is not None:
            orillas += [(primero, ident), (anterior if anterior is not None else primero, ident)]
    if len(orillas) > 1:
        # Une el final de cada calle con el poste más cercano de otra.
        arbol = shapely.STRtree(shapely.points([puestos[k] for k, _ in orillas]))
        hechos = {frozenset(x) for x in pares}
        for k, ident in orillas:
            cerca = [orillas[o] for o in arbol.query(shapely.Point(puestos[k]).buffer(CRUCE))]
            otros = [(float(np.linalg.norm(puestos[o] - puestos[k])), o) for o, i in cerca if i != ident and o != k]
            if otros and frozenset((k, min(otros)[1])) not in hechos:
                pares.append((k, min(otros)[1]))
                hechos.add(frozenset(pares[-1]))
    return np.array(puestos).reshape(-1, 2), np.array(rumbo).reshape(-1, 2), pares


def coches(vias, lugar):
    p, d, azar = [], [], []
    for ident, clase, linea, ancho in _tramos(vias, CON_COCHES):
        if ancho < 5.5 or linea.length < 28:
            continue
        cajones = np.arange(10, linea.length - 10, CAJON)
        s = suertes(f"coches {ident}", 2 * len(cajones) + 1)
        ocupa = s[1:len(cajones) + 1] < CON_COCHES[clase]
        if not ocupa.any():
            continue
        q, r = a_lo_largo(linea, cajones[ocupa] + 0.8 * s[len(cajones) + 1:][ocupa])
        # Del lado contrario a los postes.
        if suertes(f"lado {ident}", 1)[0] >= 0.5:
            r = -r
        q = q + a_la_derecha(r) * (ancho / 2 - 1.05)
        punta = r * LARGO_COCHE / 2
        bien = lugar.libre(q, True) & lugar.libre(q - punta, True) & lugar.libre(q + punta, True)
        p.append(q[bien])
        d.append(r[bien])
        azar.append(s[len(cajones) + 1:][ocupa][bien])
    return (np.vstack(p), np.vstack(d), np.concatenate(azar)) if p else (np.empty((0, 2)), np.empty((0, 2)), np.empty(0))


def de_parque(vias, verdes, lugar):
    """Faroles a un lado y bancas al otro, en los andadores de parques y orillas."""
    faroles, bancas = [], []
    for ident, _, linea, ancho in _tramos(vias, ANDADORES):
        dentro = [g for g in shapely.get_parts(shapely.intersection(linea, verdes)) if g.geom_type == "LineString"]
        for g in dentro:
            if g.length < 10:
                continue
            n = max(1, round(g.length / ENTRE_FAROLES))
            paso = g.length / n
            for destino, fase, lado, sobra in ((faroles, 0.5, 1, 0.4), (bancas, 0.95, -1, 0.65)):
                p, d = a_lo_largo(g, (np.arange(n) + fase) * paso)
                d = d * lado
                p = p + a_la_derecha(d) * (ancho / 2 + sobra)
                # Miran al andador: el frente de una pieza es la derecha de su giro.
                bien = lugar.libre(p)
                destino += [(q, -r) for q, r in zip(p[bien], d[bien])]
    return faroles, bancas


def barandales(lagos, lugar, andadores=()):
    """[(inicio, fin)] de cada tramo a la orilla de los lagos.

    Deja abierto el paso donde uno de los `andadores`, [(línea, ancho)], cruza la
    orilla. Si solo corre junto a ella, el barandal sigue.
    """
    salida = []
    ejes = [(np.array(s), ancho) for linea, ancho in andadores for s in zip(linea.coords, linea.coords[1:])]
    arbol = shapely.STRtree([shapely.LineString(s) for s, _ in ejes])
    for lago in lagos:
        if lago.area < LAGO_MINIMO:
            continue
        for borde in shapely.get_parts(lago.buffer(1.0).simplify(0.3)):
            anillo = shapely.LineString(borde.exterior.coords)
            n = int(anillo.length / TRAMO_BARANDAL)
            p = shapely.get_coordinates(shapely.line_interpolate_point(anillo, np.arange(n + 1) * anillo.length / n))
            bien = lugar.libre(p)
            tramos = shapely.linestrings(np.stack([p[:-1], p[1:]], axis=1))
            pasos = []
            for k, e in zip(*arbol.query(tramos, predicate="intersects")):
                eje, ancho = ejes[e]
                u, v = p[k + 1] - p[k], eje[1] - eje[0]
                if abs(u[0] * v[1] - u[1] * v[0]) > SESGO * np.linalg.norm(u) * np.linalg.norm(v):
                    pasos.append(shapely.intersection(tramos[k], arbol.geometries[e]).centroid.buffer(ancho / 2 + 0.3))
            for resto in shapely.difference(tramos[bien[:-1] & bien[1:]], shapely.union_all(pasos)):
                salida += [tuple(shapely.get_coordinates(g)) for g in shapely.get_parts(resto) if g.length > 0.4]
    return salida


def generar(zona, tableros=()):
    """(n, 8): este, norte, altura, giro, ancho, alto, tipo y azar de la zona UTM."""
    e0, n0, e1, n1 = zona
    amplia = (e0 - MARGEN, n0 - MARGEN, e1 + MARGEN, n1 + MARGEN)
    terreno = Terreno.descargar(*amplia)
    casas = shapely.union_all([e.contorno for e in calles.contornos(amplia)])
    capas = calles.capas_de_zona(amplia)
    lagos, cauces = naturaleza.aguas(amplia)
    vias = list(descargar("segment", amplia))
    verdes = [geometria_utm(f) for f in descargar("land_use", amplia) if {f.get("subtype"), f.get("class")} & VERDES]
    verdes = shapely.union_all([shapely.make_valid(g).buffer(4) for g in verdes if g.area > 0]
                               + [g.buffer(45) for g in lagos if g.area >= LAGO_MINIMO])
    # El adoquín de un parque o plaza no es calle: ahí sí van bancas.
    calzada = shapely.union_all([capas["asfalto"], capas["concreto"], capas["adoquin"].difference(verdes)])
    # Un metro de más: las piezas se colocan por su centro.
    ocupado = casas.buffer(0.35).union(edificios.despejados().buffer(1.0))
    lugar = Lugar(ocupado, calzada, shapely.union_all([*lagos, cauces]))
    dentro = lambda p: (p[:, 0] >= e0) & (p[:, 0] < e1) & (p[:, 1] >= n0) & (p[:, 1] < n1)
    filas = []

    def poner(tipo, p, d, y, ancho, alto, azar):
        k = dentro(p)
        n = len(p)
        filas.append(np.column_stack([p, y, np.arctan2(d[:, 1], d[:, 0]), np.broadcast_to(ancho, n), np.broadcast_to(alto, n),
                                      np.full(n, tipo), azar])[k])

    def suelo(p):
        q = np.clip(p, (amplia[0] + 1, amplia[1] + 1), (amplia[2] - 1, amplia[3] - 1))
        return terreno.altura_malla(q[:, 0], q[:, 1])

    p, d, pares = postes(vias, lugar)
    if len(p):
        # La luminaria sale hacia la calle, que queda a la izquierda.
        poner(POSTE, p, -d, suelo(p) + 0.15, 1.0, 1.0, suertes("postes", len(p)))
    if pares:
        a, b = (p[[x[k] for x in pares]] for k in (0, 1))
        v = b - a
        largo = np.linalg.norm(v, axis=1)
        k = largo > CABLE_MINIMO
        a, b, v, largo = a[k], b[k], v[k], largo[k]
        poner(CABLE, a, v / largo[:, None], suelo(a) + 0.15, largo, suelo(b) - suelo(a), np.zeros(len(a)))
    q, r, azar = coches(vias, lugar)
    if len(q):
        punta = r * LARGO_COCHE / 2
        sube = suelo(q + punta) - suelo(q - punta)
        poner(COCHE, q, r, (suelo(q + punta) + suelo(q - punta)) / 2 + calles.CAPAS["concreto"][0], LARGO_COCHE, sube, azar)
    for tipo, lista in zip((FAROL, BANCA), de_parque(vias, verdes, lugar)):
        if lista:
            q, r = (np.array(x) for x in zip(*lista))
            poner(tipo, q, r, suelo(q), 1.0, 1.0, np.zeros(len(q)))
    en_puentes = puentes.orillas(tableros)
    if en_puentes:
        a, b, ha, hb = (np.array(x) for x in zip(*en_puentes))
        largo = np.linalg.norm(b - a, axis=1)
        # La pieza mide 2.5 m: un tramo largo lleva varias.
        n = np.maximum(1, np.round(largo / TRAMO_BARANDAL)).astype(int)
        k = np.repeat(np.arange(len(a)), n)
        u = (np.concatenate([np.arange(m) for m in n]) / n[k])[:, None]
        poner(BARANDAL, a[k] + u * (b - a)[k], ((b - a) / largo[:, None])[k], ha[k] + u[:, 0] * (hb - ha)[k],
              (largo / n)[k], ((hb - ha) / n)[k], np.zeros(len(k)))
    # Con sus puentes: `_tramos` los quita, y es ahí donde un andador cruza el agua.
    a_pie = [(geometria_utm(f), calles.VIAS[f["class"]][1]) for f in vias if f.get("class") in ANDADORES | {"steps"}]
    tramos = barandales(lagos, lugar, a_pie)
    if tramos:
        a, b = (np.array(x) for x in zip(*tramos))
        v, sube = b - a, suelo(b) - suelo(a)
        largo = np.linalg.norm(v, axis=1)
        k = np.abs(sube) < 0.5 * largo
        poner(BARANDAL, a[k], (v / largo[:, None])[k], suelo(a[k]), largo[k], sube[k], np.zeros(k.sum()))
    return np.vstack(filas) if filas else np.empty((0, 8))


def del_bloque(todas, i, j):
    """Las piezas del bloque en ejes locales, listas para `piezas.f32`."""
    ex, ny = esquina(i, j)
    k = (todas[:, 0] >= ex) & (todas[:, 0] < ex + LADO) & (todas[:, 1] >= ny) & (todas[:, 1] < ny + LADO)
    t = todas[k]
    return np.column_stack([t[:, 0] - ex, t[:, 2] - H0, ny - t[:, 1], t[:, 3:]]).astype("<f4")

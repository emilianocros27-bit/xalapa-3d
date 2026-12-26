"""Puentes y pasos elevados: tablero, pretiles y columnas.

El relieve del INEGI no trae los puentes, así que una calle pegada al suelo se
hunde en el barranco. Aquí cada puente de Overture une sus dos apoyos y sube lo
necesario para librar las calles y el agua de abajo. Alturas y grosores son
estimados: Overture solo dice por dónde pasa.
"""
from collections import defaultdict
from dataclasses import dataclass

import numpy as np
import shapely
from shapely.ops import linemerge

import calles
from contrato import H0, LADO, esquina
from glb import Malla
from overture import geometria_utm

PASO = 5.0
SOBRE_SUELO = 0.10        # apenas arriba de la calle con que empalma
LIBRE_CALLE, LIBRE_PASO, LIBRE_AGUA = 5.6, 3.2, 0.9
PENDIENTE = 0.08          # con que sube y baja para librar algo
PENDIENTE_APOYO = 0.16    # la mayor desde su apoyo
GRUESO, GRUESO_ANDADOR = 0.9, 0.3
PRETIL_ALTO, PRETIL_ANCHO = 0.85, 0.28
ENTRE_COLUMNAS = 24.0
COLOR = (0.30, 0.29, 0.27)
A_PIE = {"pedestrian", "footway", "path", "steps", "cycleway"}


@dataclass
class Tablero:
    puntos: np.ndarray        # (n, 2) UTM
    alturas: np.ndarray       # (n,) de la superficie, sobre el nivel del mar
    ancho: float
    material: str
    a_pie: bool
    columnas: np.ndarray      # (m, 5): este, norte, dirección x e y, y altura del suelo
    nivel: int = 1

    @property
    def linea(self):
        return shapely.LineString(self.puntos)


def _nivel(fila):
    return max([r.get("value") or 0 for r in fila.get("level_rules") or []] + [1])


def _apoyos(cadenas, altura):
    """Altura de cada extremo. Donde se juntan varios puentes, el promedio de
    los apoyos según la distancia."""
    clave = lambda p: (round(p[0], 1), round(p[1], 1))
    extremos = [(clave(l.coords[0]), clave(l.coords[-1])) for l in cadenas]
    vecinos = defaultdict(list)
    for (a, b), l in zip(extremos, cadenas):
        vecinos[a].append((b, l.length))
        vecinos[b].append((a, l.length))
    valor = {k: altura(k) for k in vecinos}
    libres = [k for k, v in vecinos.items() if len(v) > 1 and any(len(vecinos[o]) == 1 for o, _ in v)]
    for _ in range(200 if libres else 0):
        for k in libres:
            pesos = [1 / max(d, 1) for _, d in vecinos[k]]
            valor[k] = sum(valor[o] * w for (o, _), w in zip(vecinos[k], pesos)) / sum(pesos)
    return [(valor[a], valor[b]) for a, b in extremos]


def levantar(s, inicio, fin, minimos):
    """Alturas en las distancias `s`: recta entre apoyos, más lo que haga falta.

    `minimos`: [(distancia, altura)] que el tablero debe librar.
    """
    largo = s[-1]
    h = inicio + (fin - inicio) * s / largo
    for d, alto in minimos:
        # Cerca de un apoyo no alcanza a subir: ahí manda la pendiente.
        alto = min(alto, inicio + PENDIENTE_APOYO * d, fin + PENDIENTE_APOYO * (largo - d))
        h = np.maximum(h, np.minimum(alto - PENDIENTE * np.abs(s - d),
                                     np.minimum(inicio + PENDIENTE_APOYO * s, fin + PENDIENTE_APOYO * (largo - s))))
    return h


def armar(vias, altura, espejos=()):
    """[Tablero] de todos los puentes. `altura(x, y)` acepta arreglos."""
    partes, suelo = [], []
    for f in vias:
        clase = f.get("class")
        if f.get("subtype") != "road" or clase not in calles.VIAS:
            continue
        linea = geometria_utm(f)
        visibles = calles.tramos_visibles(linea, f)
        ancho = calles.VIAS[clase][0 if calles.un_sentido(f) else 1]
        partes += [(g, ancho, calles.material_de(f, clase), clase in A_PIE, _nivel(f)) for g in calles.puentes_de(f, linea) if g.length > 1]
        suelo += [(g, ancho, clase in A_PIE) for g in calles.sin_puentes(f, linea, visibles)]
    if not partes:
        return []
    unidas = linemerge([g for g, *_ in partes])
    cadenas = [g for g in shapely.get_parts(unidas) if g.length > 2]
    arbol_partes = shapely.STRtree([g for g, *_ in partes])
    arbol_suelo = shapely.STRtree([g for g, *_ in suelo])

    def apoyo(p):
        h = float(altura(np.array([p[0]]), np.array([p[1]]))[0]) + SOBRE_SUELO
        return max([h] + [n + 0.35 for agua, n in espejos if agua.distance(shapely.Point(p)) < 3])

    def datos(l):
        k = [i for i in arbol_partes.query(l.buffer(0.1)) if l.distance(partes[i][0].interpolate(0.5, normalized=True)) < 0.1]
        propias = [partes[i] for i in k] or [partes[int(arbol_partes.nearest(l))]]
        return max(propias, key=lambda q: q[1])

    salida = []
    for l, (a, b), (_, ancho, material, a_pie, nivel) in sorted(
            zip(cadenas, _apoyos(cadenas, apoyo), map(datos, cadenas)), key=lambda t: t[2][4]):
        minimos, abajo = [], []
        for k in arbol_suelo.query(l, "intersects"):
            otra, su_ancho, pie = suelo[k]
            for p in shapely.get_coordinates(shapely.intersection(l, otra)):
                d = l.project(shapely.Point(p))
                if min(d, l.length - d) > 4:   # en la punta es la misma calle que sigue
                    libre = LIBRE_PASO if pie else LIBRE_CALLE
                    minimos.append((d, float(altura(p[:1], p[1:])[0]) + libre))
                    abajo.append(shapely.Point(p).buffer(su_ancho / 2 + ancho / 2 + 1))
        for t in salida:
            if t.nivel < nivel:
                for p in shapely.get_coordinates(shapely.intersection(l, t.linea)):
                    q = t.linea.project(shapely.Point(p))
                    lejos = np.r_[0, np.cumsum(np.linalg.norm(np.diff(t.puntos, axis=0), axis=1))]
                    minimos.append((l.project(shapely.Point(p)), float(np.interp(q, lejos, t.alturas)) + LIBRE_CALLE))
        s = np.unique(np.r_[np.linspace(0, l.length, max(2, round(l.length / PASO) + 1)),
                            [l.project(shapely.Point(p)) for p in l.coords]])
        s = s[np.r_[True, np.diff(s) > 0.3]]
        s[-1] = l.length
        puntos = shapely.get_coordinates(shapely.line_interpolate_point(l, s))
        for agua, n in espejos:
            if agua.intersects(l):
                minimos += [(d, n + LIBRE_AGUA) for d in s[shapely.contains_xy(agua, puntos)]]
        piso = altura(puntos[:, 0], puntos[:, 1])
        minimos += [(d, h + SOBRE_SUELO) for d, h in zip(s, piso)]
        alturas = levantar(s, a, b, minimos)
        columnas = []
        n = int(l.length // ENTRE_COLUMNAS)
        prohibido = shapely.union_all(abajo) if abajo else calles.VACIO
        for d in (np.arange(1, n + 1) * l.length / (n + 1)) if not a_pie else ():
            p = l.interpolate(d)
            q = l.interpolate(min(d + 0.5, l.length))
            h = float(altura(np.array([p.x]), np.array([p.y]))[0])
            if np.interp(d, s, alturas) - h > 2.8 and not prohibido.contains(p):
                r = np.array([q.x - p.x, q.y - p.y])
                columnas.append([p.x, p.y, *(r / np.linalg.norm(r)), h])
        salida.append(Tablero(puntos, alturas, ancho, material, a_pie, np.array(columnas).reshape(-1, 5), nivel))
    return salida


def _lados(puntos):
    """Vector unitario a la derecha en cada punto, alargado en las vueltas."""
    d = np.diff(puntos, axis=0)
    d /= np.linalg.norm(d, axis=1)[:, None]
    r = np.column_stack([d[:, 1], -d[:, 0]])
    m = np.vstack([r[:1], r[:-1] + r[1:], r[-1:]])
    m /= np.maximum(np.linalg.norm(m, axis=1), 1e-6)[:, None]
    coseno = np.r_[1, np.einsum("ij,ij->i", m[1:-1], r[1:]), 1]
    return m / np.maximum(coseno, 0.6)[:, None]


def _perfil(t):
    """Contorno del tablero: (a la derecha, arriba). El lado 0 es la calzada."""
    w = t.ancho / 2
    if t.a_pie:
        return np.array([(-w, 0), (w, 0), (w, -GRUESO_ANDADOR), (-w, -GRUESO_ANDADOR)])
    o = w + PRETIL_ANCHO
    return np.array([(-w, 0), (w, 0), (w, PRETIL_ALTO), (o, PRETIL_ALTO), (o, -GRUESO), (-o, -GRUESO),
                     (-o, PRETIL_ALTO), (-w, PRETIL_ALTO)])


def _malla(cuadros, color, material):
    q = np.asarray(cuadros, float)
    n = np.cross(q[:, 1] - q[:, 0], q[:, 3] - q[:, 0])
    largo = np.linalg.norm(n, axis=1)
    q, n = q[largo > 1e-9], n[largo > 1e-9] / largo[largo > 1e-9, None]
    k = np.arange(len(q))[:, None] * 4
    return Malla(q.reshape(-1, 3), np.repeat(n, 4, axis=0),
                 np.vstack([k + (0, 1, 2), k + (0, 2, 3)]), color, material)


def mallas(tableros, i, j):
    """[Malla] del bloque en ejes locales. Cada tramo va al bloque de su centro."""
    ex, ny = esquina(i, j)
    cuadros = defaultdict(list)
    en_bloque = lambda p: ex <= p[0] < ex + LADO and ny <= p[1] < ny + LADO
    local = lambda p, h: np.column_stack([p[:, 0] - ex, h - H0, ny - p[:, 1]])
    for t in tableros:
        caja = (*t.puntos.min(0), *t.puntos.max(0))
        if caja[2] < ex or caja[0] >= ex + LADO or caja[3] < ny or caja[1] >= ny + LADO:
            continue
        perfil, lado = _perfil(t), _lados(t.puntos)
        anillos = np.stack([local(t.puntos + lado * x, t.alturas + y) for x, y in perfil], axis=1)
        for k in range(len(t.puntos) - 1):
            if not en_bloque((t.puntos[k] + t.puntos[k + 1]) / 2):
                continue
            a, b = anillos[k], anillos[k + 1]
            for e in range(len(perfil)):
                f = (e + 1) % len(perfil)
                cuadros[t.material if e == 0 else "puente"].append((a[e], a[f], b[f], b[e]))
        # Tapas de las puntas, hasta la calzada.
        abajo = (3, 2) if t.a_pie else (5, 4)
        for k, al_reves in ((0, False), (-1, True)):
            if en_bloque(t.puntos[k]):
                c = anillos[k]
                izq, der = c[abajo[0]], c[abajo[1]]
                alto = np.array([0, GRUESO_ANDADOR if t.a_pie else GRUESO, 0])
                tapa = (izq, der, der + alto, izq + alto)
                cuadros["puente"].append(tapa[::-1] if al_reves else tapa)
        lejos = shapely.LineString(t.puntos)
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(t.puntos, axis=0), axis=1))]
        for x, y, dx, dy, h in t.columnas:
            if en_bloque((x, y)):
                arriba = float(np.interp(lejos.project(shapely.Point(x, y)), s, t.alturas)) - GRUESO + 0.05
                d, r = np.array([dx, dy]) * 0.5, np.array([dy, -dx]) * max(0.6, t.ancho * 0.3)
                pie = np.array([(x, y) + r - d, (x, y) + r + d, (x, y) - r + d, (x, y) - r - d])
                c0, c1 = local(pie, np.full(4, h - 1.5)), local(pie, np.full(4, arriba))
                for e in range(4):
                    f = (e + 1) % 4
                    cuadros["puente"].append((c0[e], c0[f], c1[f], c1[e]))
    return [_malla(q, COLOR if m == "puente" else calles.CAPAS[m][1], m) for m, q in cuadros.items()]


def orillas(tableros):
    """[(a, b, altura de a, altura de b)] para el barandal de los andadores."""
    salida = []
    for t in tableros:
        if t.a_pie:
            lado = _lados(t.puntos) * (t.ancho / 2 - 0.05)
            for signo in (1, -1):
                p = t.puntos + signo * lado
                salida += [(p[k], p[k + 1], t.alturas[k], t.alturas[k + 1]) for k in range(len(p) - 1)]
    return salida

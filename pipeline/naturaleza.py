#!/usr/bin/env python3
"""Árboles y agua por bloque.

Los árboles salen del LiDAR de INEGI: donde la superficie sobresale del terreno
y no hay edificio, hay copa. Cada árbol es un pico de esa diferencia, con su
altura medida. Los lagos, ríos y arroyos vienen de Overture.

    salida/naturaleza/b_i_j.f32   árboles: 6 flotantes por árbol (ver COLUMNAS)
    salida/naturaleza/b_i_j.glb   nodo `agua`, materiales `agua` y `rio`
    salida/naturaleza/indice.json
"""
import argparse
import json
import os
from concurrent.futures import ProcessPoolExecutor
from functools import partial

import numpy as np
import shapely

import calles
import edificios
import exportar
from contrato import E0, H0, LADO, N0, esquina, nombre_bloque
from glb import Malla, escribir_glb
from overture import descargar, geometria_utm, preparar
from terreno import PASO, RAIZ, Terreno, leer_hoja

SALIDA = RAIZ / "salida" / "naturaleza"
# Metros en ejes del contrato, locales al bloque; `y` es el suelo. `azar`: 0 a 1.
COLUMNAS = ("x", "y", "z", "alto", "copa", "azar")
MARGEN = 60          # para que un bloque no dependa del grupo en que se generó
ALTO_MINIMO = 3.5
ALTO_MAXIMO = 38.0   # más que eso es antena, torre o cable
PASADAS = 3          # la primera halla los picos; las otras llenan el bosque
JUNTO_A_CASA = 2.0   # la celda de 5 m mezcla el muro con lo de al lado
ORILLA = 4.0         # un tronco sobre la calle se corre a la banqueta, hasta aquí
ANCHOS = {"river": 5.0, "stream": 2.0, "canal": 2.5, "drain": 1.2}
CELDA = 2.0
DESNIVEL = 1.0        # metros: con menos, es la misma agua
ESPEJO_MINIMO = 0.1   # parte del lago
SOBRE_SUELO = {"agua": 0.15, "rio": 0.12}
COLOR = (0.03, 0.07, 0.06)


def azar(col, fil, semilla=0):
    """De 0 a 1, siempre igual para la misma celda del país."""
    h = (np.asarray(col, np.int64) * 73856093) ^ (np.asarray(fil, np.int64) * 19349663) ^ (semilla * 83492791)
    h = (h ^ (h >> 13)) * 1274126177 & 0x7FFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFF) / 0x100000


def _vecinos(a, relleno):
    """Las 8 celdas de alrededor, en un eje nuevo."""
    p = np.pad(a, 1, constant_values=relleno)
    f, c = a.shape
    return np.stack([p[1 + y:1 + y + f, 1 + x:1 + x + c]
                     for y in (-1, 0, 1) for x in (-1, 0, 1) if x or y])


def picos(alto, prohibido, desempate):
    """Máscara de las celdas con un árbol.

    `prohibido` son edificios: cuentan como vecinos, para que la orilla de un
    techo no parezca árbol, pero nunca dan uno.
    """
    # Un techo que falta en el mapa es plano; una copa, no.
    plano = (np.abs(_vecinos(alto, np.inf) - alto) < 0.4).sum(axis=0) >= 3
    copa = (alto >= ALTO_MINIMO) & (alto <= ALTO_MAXIMO) & ~plano & ~prohibido
    junto = _vecinos(prohibido, False).any(axis=0)
    valor = alto + desempate * 1e-3
    arbol = np.zeros_like(copa)
    for n in range(PASADAS):
        nuevos = copa & (valor > _vecinos(valor, -np.inf).max(axis=0))
        arbol |= nuevos
        cubierto = nuevos | _vecinos(nuevos, False).any(axis=0)
        copa &= ~cubierto & ~junto
        valor = np.where(cubierto, -np.inf, valor)
    return arbol


def arboles(terreno, superficie, casas, calzada, agua, zona):
    """(n, 6): este, norte, suelo, alto, copa y azar de cada árbol de la zona."""
    e0, n0, e1, n1 = zona
    col = np.arange(int((e0 - MARGEN) // PASO), int((e1 + MARGEN) // PASO))
    fil = np.arange(int((n0 - MARGEN) // PASO), int((n1 + MARGEN) // PASO))
    c, f = np.meshgrid(col, fil)
    x, y = (c + 0.5) * PASO, (f + 0.5) * PASO
    alto = superficie.altura(x, y) - terreno.altura(x, y)
    cerca = casas.buffer(JUNTO_A_CASA)
    shapely.prepare(cerca)
    mascara = picos(alto, shapely.contains_xy(cerca, x, y), azar(c, f))
    mascara &= (x >= e0) & (x < e1) & (y >= n0) & (y < n1)
    c, f, alto = c[mascara], f[mascara], alto[mascara]
    # Fuera del centro exacto de la celda, para que no se note la rejilla.
    x = (c + 0.5 + 0.5 * (azar(c, f, 1) - 0.5)) * PASO
    y = (f + 0.5 + 0.5 * (azar(c, f, 2) - 0.5)) * PASO
    x, y = a_la_orilla(x, y, calzada)
    fuera = shapely.union_all([casas, calzada, agua])
    shapely.prepare(fuera)
    bien = ~shapely.contains_xy(fuera, x, y) & (x >= e0) & (x < e1) & (y >= n0) & (y < n1)
    x, y, c, f, alto = (q[bien] for q in (x, y, c, f, alto))
    copa = np.clip(1.0 + 0.24 * alto, 1.8, 7.0) * (0.85 + 0.3 * azar(c, f, 3))
    return np.column_stack([x, y, terreno.altura_malla(x, y), alto, copa, azar(c, f, 4)])


def a_la_orilla(x, y, calzada):
    """La copa puede cubrir la calle, pero el tronco va en la banqueta."""
    shapely.prepare(calzada)
    k = np.flatnonzero(shapely.contains_xy(calzada, x, y))
    if not len(k):
        return x, y
    p = shapely.points(x[k], y[k])
    linea = shapely.get_coordinates(shapely.shortest_line(p, calzada.boundary)).reshape(-1, 2, 2)
    d = linea[:, 1] - linea[:, 0]
    largo = np.linalg.norm(d, axis=1)
    cerca = (largo < ORILLA) & (largo > 1e-6)
    nuevo = linea[cerca, 1] + d[cerca] / largo[cerca, None] * 0.6
    x, y = x.copy(), y.copy()
    x[k[cerca]], y[k[cerca]] = nuevo.T
    return x, y


def aguas(zona):
    """(lagos, cauces): polígonos de agua quieta y líneas con ancho estimado."""
    lagos, cauces = [], []
    for fila in descargar("water", zona):
        g = geometria_utm(fila)
        if g.geom_type in ("Polygon", "MultiPolygon"):
            lagos += [p for p in shapely.get_parts(shapely.make_valid(g)) if p.geom_type == "Polygon" and p.area > 20]
        elif "LineString" in g.geom_type and fila["class"] in ANCHOS:
            cauces.append(g.buffer(ANCHOS[fila["class"]] / 2, cap_style="flat"))
    return lagos, shapely.union_all(cauces)


class _Nivel:
    """Terreno plano, para que el agua de un lago quede horizontal."""

    def __init__(self, altura):
        self.nivel = altura

    def altura_malla(self, este, norte, paso=PASO):
        return np.full(np.shape(este), self.nivel)

    def normal(self, este, norte):
        return np.tile([0.0, 1.0, 0.0], (len(este), 1))


def sin_fuentes(lagos, despejado):
    """Los lagos, menos las fuentes que un lugar icónico ya dibuja en su sitio."""
    return [g for g in lagos if shapely.intersection(g, despejado).area < 0.5 * g.area]


def espejos(terreno, lago):
    """[(polígono, altura)] del agua, según el suelo medido adentro.

    El LiDAR rebota en la superficie, así que un estanque sale plano. Un mismo
    polígono de OpenStreetMap puede juntar varios, separados por represas: cada
    altura con bastante superficie es un espejo aparte, y el talud no lleva agua.
    """
    e0, n0, e1, n1 = lago.bounds
    x, y = (q.ravel() for q in np.meshgrid(np.arange(e0, e1 + CELDA, CELDA), np.arange(n0, n1 + CELDA, CELDA)))
    dentro = shapely.contains_xy(lago, x, y)
    if not dentro.any():
        x, y, dentro = *(np.array([v]) for v in lago.representative_point().coords[0]), np.array([True])
    x, y = x[dentro], y[dentro]
    h = terreno.altura(x, y)
    if np.subtract(*np.percentile(h, [90, 10])) < DESNIVEL:
        return [(lago, float(np.median(h)))]
    salida, quedan = [], h
    while len(quedan) >= ESPEJO_MINIMO * len(h):
        orden = np.sort(quedan)
        cuantos = np.searchsorted(orden, orden + DESNIVEL, side="right") - np.arange(len(orden))
        k = int(np.argmax(cuantos))
        if cuantos[k] < ESPEJO_MINIMO * len(h):
            break
        altura = float(np.median(orden[k:k + cuantos[k]]))
        cerca = np.abs(h - altura) < DESNIVEL
        celdas = shapely.box(x[cerca] - CELDA / 2, y[cerca] - CELDA / 2, x[cerca] + CELDA / 2, y[cerca] + CELDA / 2)
        # Ensanchar y encoger cierra huecos; el margen extra alcanza la orilla.
        forma = shapely.union_all(celdas).buffer(3 * CELDA).buffer(-2 * CELDA).intersection(lago)
        for otra, _ in salida:
            forma = forma.difference(otra)
        salida += [(p, altura) for p in shapely.get_parts(forma)
                   if p.geom_type == "Polygon" and p.area > 0.02 * lago.area]
        quedan = quedan[np.abs(quedan - altura) >= 2 * DESNIVEL]
    return salida or [(lago, float(np.median(h)))]


def mallas_agua(terreno, espejo, cauces, i, j):
    ex, ny = esquina(i, j)
    cuadro = shapely.box(ex, ny, ex + LADO, ny + LADO)
    partes = []
    for lago, h in espejo:
        if lago.intersects(cuadro):
            t = calles.cortar(lago, i, j, LADO // 10)  # es plano: basta con triángulos grandes
            if len(t):
                partes.append(calles.malla_suelo(_Nivel(h), t, i, j, SOBRE_SUELO["agua"], COLOR, "agua"))
    salida = []
    if partes:
        saltos = np.cumsum([0] + [len(m.posiciones) for m in partes[:-1]])
        salida.append(Malla(np.vstack([m.posiciones for m in partes]), np.vstack([m.normales for m in partes]),
                            np.vstack([m.triangulos + s for m, s in zip(partes, saltos)]), COLOR, "agua"))
    t = calles.cortar(shapely.intersection(cauces, cuadro), i, j)
    if len(t):
        salida.append(calles.malla_suelo(terreno, t, i, j, SOBRE_SUELO["rio"], COLOR, "rio"))
    return salida


def _guardar(ruta, escribir):
    temporal = ruta.with_name(ruta.name + ".tmp")
    escribir(temporal)
    temporal.replace(ruta)


def hacer_grupo(i0, j0, i1, j1, pedidos):
    zona = exportar.zona_de(i0, j0, i1, j1)
    amplia = (zona[0] - MARGEN, zona[1] - MARGEN, zona[2] + MARGEN, zona[3] + MARGEN)
    lagos, cauces = aguas(amplia)
    despejado = edificios.despejados()
    lagos = sin_fuentes(lagos, despejado)
    # Un lago puede salirse del grupo; su nivel se mide completo, siempre igual.
    cajas = np.array([amplia, *(g.bounds for g in lagos)])
    todo = (*cajas[:, :2].min(0), *cajas[:, 2:].max(0))
    terreno = Terreno.descargar(*todo)
    espejo = [e for g in lagos for e in espejos(terreno, g)]
    superficie = Terreno.descargar(*amplia, leer=partial(leer_hoja, modelo="S"))
    casas = shapely.union_all([e.contorno for e in edificios.contornos(amplia)])
    capas = calles.capas_de_zona(zona)
    # En un parque adoquinado sí hay árboles: solo se corren de los andadores.
    parques = shapely.union_all([shapely.make_valid(geometria_utm(f)) for f in descargar("land_use", amplia) if f.get("class") == "park"])
    calzada = shapely.union_all([capas["asfalto"], capas["concreto"], capas["andador"], capas["adoquin"].difference(parques)])
    cauces = shapely.difference(cauces, shapely.union_all([casas, calzada, *lagos]))
    a = arboles(terreno, superficie, casas.union(despejado), calzada, shapely.union_all([cauces, *lagos]), zona)
    bi, bj = np.floor((a[:, 0] - E0) / LADO), np.floor((a[:, 1] - N0) / LADO)
    cifras = []
    for i, j in pedidos:
        ex, ny = esquina(i, j)
        b = a[(bi == i) & (bj == j)]
        # Orden al azar: mostrar los primeros n reparte bien los que quedan.
        b = b[np.argsort(b[:, 5], kind="stable")]
        local = np.column_stack([b[:, 0] - ex, b[:, 2] - H0, ny - b[:, 1], b[:, 3:]]).astype("<f4")
        nombre = nombre_bloque(i, j)
        _guardar(SALIDA / f"{nombre}.f32", lambda r: local.tofile(r))
        agua = mallas_agua(terreno, espejo, cauces, i, j)
        ruta = SALIDA / f"{nombre}.glb"
        if agua:
            _guardar(ruta, lambda r: escribir_glb(r, {"agua": agua}, exportar.FUENTE))
        else:
            ruta.unlink(missing_ok=True)
        cifras.append({"i": i, "j": j, "arboles": len(local), "agua": bool(agua)})
    return cifras


def main():
    p = argparse.ArgumentParser(description="Genera árboles y agua por bloque")
    p.add_argument("--zona", nargs=4, type=int, metavar=("I0", "J0", "I1", "J1"))
    p.add_argument("--procesos", type=int, default=max(1, min(4, (os.cpu_count() or 2) - 2)))
    a = p.parse_args()
    limites, g = tuple(a.zona or exportar.CIUDAD), exportar.GRUPO
    zona = exportar.zona_de(*(v // g * g for v in limites[:2]), *(v // g * g + g - 1 for v in limites[2:]))
    amplia = (zona[0] - 200, zona[1] - 200, zona[2] + 200, zona[3] + 200)
    for tipo in ("building", "segment", "land_use", "water"):
        preparar(tipo, amplia)
    if a.zona:
        elegidos = [(i, j) for i in range(limites[0], limites[2] + 1) for j in range(limites[1], limites[3] + 1)]
    else:
        elegidos = exportar.bloques_de_ciudad(limites)
    grupos = {}
    for i, j in elegidos:
        grupos.setdefault((i // g * g, j // g * g), []).append((i, j))
    SALIDA.mkdir(parents=True, exist_ok=True)
    cifras, fallas = [], 0
    with ProcessPoolExecutor(a.procesos, max_tasks_per_child=8) as ex:
        tareas = {ex.submit(hacer_grupo, i, j, i + g - 1, j + g - 1, b): (i, j) for (i, j), b in grupos.items()}
        for t, grupo in tareas.items():
            try:
                cifras += t.result()
            except Exception as error:  # un grupo con falla no detiene la ciudad
                fallas += 1
                print(f"Falló el grupo {grupo}: {error!r}", flush=True)
    indice = SALIDA / "indice.json"
    previas = json.loads(indice.read_text(encoding="utf-8"))["bloques"] if indice.exists() else []
    todas = {(c["i"], c["j"]): c for c in previas + cifras}
    datos = {"columnas": COLUMNAS, "bloques": [todas[k] for k in sorted(todas)]}
    _guardar(indice, lambda r: r.write_text(json.dumps(datos), encoding="utf-8"))
    print(f"{len(cifras)} bloques, {sum(c['arboles'] for c in cifras)} árboles, "
          f"{sum(c['agua'] for c in cifras)} con agua, {fallas} grupos con falla")
    raise SystemExit(bool(fallas))


if __name__ == "__main__":
    main()

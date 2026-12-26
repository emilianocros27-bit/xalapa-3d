#!/usr/bin/env python3
"""Ciudad completa: une terreno, calles y edificios en bloques finales.

Por cada bloque escribe dos versiones con los mismos nodos:

    salida/bloques/b_i_j.glb   detalle completo, con b_i_j.piezas.f32 para las
                               ventanas, balcones, postes, coches y demás
                               piezas repetidas
    salida/lejos/b_i_j.glb     ligera, para verla a distancia

Trabaja por grupos de 4 x 4 bloques en paralelo y se puede interrumpir: al
repetirlo con --continuar, sigue donde se quedó.
"""
import argparse
import json
import os
import shutil
import time
from concurrent.futures import ProcessPoolExecutor, as_completed
from dataclasses import replace

import numpy as np
import shapely

import calles
import edificios
import fachadas
import mobiliario
import naturaleza
import puentes
from contrato import H0, LADO, esquina, nombre_bloque
from glb import Malla, escribir_glb
from overture import descargar, geometria_utm, preparar
from terreno import FUENTE as FUENTE_RELIEVE
from terreno import RAIZ, SALIDA, Terreno, escribir_indice, hoja_de, leer_hoja, malla_bloque
from terreno import A_GEO

LEJOS = RAIZ / "salida" / "lejos"
MUNICIPIO = "Xalapa"
CIUDAD = (-13, -11, 27, 17)   # i0, j0, i1, j1: abarca el municipio y su orilla urbana
MINIMO_URBANO = 20            # edificios para incluir un bloque fuera del municipio
GRUPO = 4
PASO_LEJOS = 25
CHICO = 110                   # m² de planta
FALDA = 12.0                  # metros que baja la orilla ligera, para tapar rendijas
DISCO_MINIMO = 1.5e9
ORILLA = 500                  # metros de más en los datos, para lo que cruza el borde
FUENTE = f"{edificios.FUENTE}. {FUENTE_RELIEVE}"


def zona_de(i0, j0, i1, j1):
    return (*esquina(i0, j0), *esquina(i1 + 1, j1 + 1))


def con_falda(m, n):
    """Agrega una pared hacia abajo en la orilla del terreno ligero."""
    k = np.arange(n * n).reshape(n, n)
    # Recorrido antihorario visto desde arriba.
    orilla = np.concatenate([k[0, :-1], k[:-1, -1], k[-1, :0:-1], k[:0:-1, 0]])
    abajo = m.posiciones[orilla] - (0, FALDA, 0)
    total = len(m.posiciones)
    a, b = orilla, np.roll(orilla, -1)
    c = total + np.arange(len(orilla))
    d = np.roll(c, -1)
    return Malla(np.vstack([m.posiciones, abajo]), np.vstack([m.normales, m.normales[orilla]]),
                 np.vstack([m.triangulos, np.column_stack([c, d, b]), np.column_stack([c, b, a])]),
                 m.color, m.material)


def edificios_lejos(lista):
    ligeros = []
    for e in lista:
        if e.contorno.area < 40:
            continue
        p = shapely.simplify(shapely.Polygon(e.contorno.exterior), 1.5)
        if p.geom_type != "Polygon" or p.is_empty or not p.is_valid:
            p = shapely.Polygon(e.contorno.exterior)
        p = shapely.geometry.polygon.orient(p)
        ligeros.append(replace(e, contorno=p, base=e.base - 3, modelado=False, pretil=0.0))
    return ligeros


def calles_lejos(terreno, capas, i, j):
    region = shapely.union_all([capas[m] for m in ("asfalto", "concreto", "adoquin", "banqueta")])
    # Simplificar puede cruzar bordes; make_valid repara la figura antes de cortarla.
    t = calles.cortar(shapely.make_valid(shapely.simplify(region, 0.6)), i, j, PASO_LEJOS)
    if not len(t):
        return []
    return [calles.malla_suelo(terreno, t, i, j, 0.6, (0.15, 0.15, 0.145), "calle_lejana", PASO_LEJOS)]


def puentes_de_zona(zona):
    """Se calculan una vez para toda la ciudad: un puente cruza varios grupos."""
    e0, n0, e1, n1 = zona
    amplia = (e0 - ORILLA, n0 - ORILLA, e1 + ORILLA, n1 + ORILLA)
    terrenos = {}

    def altura(x, y):
        h = np.empty(len(x))
        cx, cy = np.floor(x / LADO).astype(int), np.floor(y / LADO).astype(int)
        for a, b in set(zip(cx.tolist(), cy.tolist())):
            if (a, b) not in terrenos:
                try:
                    terrenos[a, b] = Terreno.descargar(a * LADO - 10, b * LADO - 10, (a + 1) * LADO + 10, (b + 1) * LADO + 10)
                except ValueError:  # fuera de las cartas del relieve
                    terrenos[a, b] = None
            k = (cx == a) & (cy == b)
            h[k] = terrenos[a, b].altura_malla(x[k], y[k]) if terrenos[a, b] else np.nan
        return h

    vias, partes = [], []
    for f in descargar("segment", amplia):
        suyas = calles.puentes_de(f, geometria_utm(f))
        if not suyas or np.isfinite(altura(*shapely.get_coordinates(suyas).T)).all():
            vias.append(f)
            partes += suyas
    cruces = shapely.union_all(partes)
    espejo = []
    for lago in naturaleza.aguas(amplia)[0]:
        if lago.intersects(cruces):
            b = lago.bounds
            espejo += naturaleza.espejos(Terreno.descargar(b[0] - 10, b[1] - 10, b[2] + 10, b[3] + 10), lago)
    cuadro = shapely.box(*zona)
    return [t for t in puentes.armar(vias, altura, espejo) if t.linea.intersects(cuadro)]


def hacer_grupo(i0, j0, i1, j1, pedidos, tableros=()):
    """Escribe los bloques pedidos de un grupo y devuelve sus cifras."""
    if shutil.disk_usage(RAIZ).free < DISCO_MINIMO:
        raise OSError("queda poco espacio en disco; se detuvo antes de llenarlo")
    zona = zona_de(i0, j0, i1, j1)
    e0, n0, e1, n1 = zona
    terreno = Terreno.descargar(e0 - PASO_LEJOS, n0 - PASO_LEJOS, e1 + PASO_LEJOS, n1 + PASO_LEJOS)
    por_bloque = edificios.generar(i0, j0, i1, j1)
    vecinos = [e for lista in por_bloque.values() for e in lista]
    capas = calles.capas_de_zona(zona)
    muebles = mobiliario.generar(zona, tableros)
    cifras = []
    for i, j in pedidos:
        ex, ny = esquina(i, j)
        lado = shapely.box(ex, ny, ex + LADO, ny + LADO)
        locales = {m: shapely.intersection(c, lado.buffer(1)) for m, c in capas.items()}
        lista = por_bloque[(i, j)]
        nodos = {"terreno": malla_bloque(terreno, i, j)}
        piezas = fachadas.piezas(lista, i, j, vecinos) if lista else np.empty((0, 8), "<f4")
        piezas = np.vstack([piezas, mobiliario.del_bloque(muebles, i, j)]).astype("<f4")
        elevadas = puentes.mallas(tableros, i, j)
        vias = calles.mallas_bloque(terreno, locales, i, j) + elevadas
        if vias:
            nodos["calles"] = vias
        if lista:
            nodos["edificios"] = edificios.mallas_edificios(lista, i, j)
        lejos = {"terreno": con_falda(malla_bloque(terreno, i, j, PASO_LEJOS), LADO // PASO_LEJOS + 1)}
        vias_lejos = calles_lejos(terreno, locales, i, j)
        if vias_lejos or elevadas:
            lejos["calles"] = vias_lejos + elevadas
        ligeros = edificios_lejos(lista)
        if ligeros:
            # Las casas chicas van aparte, para no dibujarlas a varios kilómetros.
            for nodo, grupo in (("edificios", [e for e in ligeros if e.contorno.area >= CHICO]),
                                ("edificios_chicos", [e for e in ligeros if e.contorno.area < CHICO])):
                if grupo:
                    m = edificios.malla_edificios(grupo, i, j)
                    lejos[nodo] = replace(m, material="edificios")
        nombre = f"{nombre_bloque(i, j)}.glb"
        temporal = SALIDA / f"{nombre_bloque(i, j)}.piezas.tmp"
        piezas.tofile(temporal)
        temporal.replace(temporal.with_suffix(".f32"))
        # El detallado va al final: si existe, el bloque quedó completo.
        for carpeta, contenido in ((LEJOS, lejos), (SALIDA, nodos)):
            temporal = carpeta / f"{nombre}.tmp"
            escribir_glb(temporal, contenido, FUENTE)
            temporal.replace(carpeta / nombre)
        y = nodos["terreno"].posiciones[:, 1] + H0
        cifras.append({"i": i, "j": j, "edificios": len(lista),
                       "medidos": sum(e.origen == "lidar" for e in lista),
                       "min": round(float(y.min()), 1), "max": round(float(y.max()), 1)})
    return cifras


def rellenar_huecos(bloques, limites):
    """Agrega los bloques vacíos rodeados o casi rodeados por la ciudad."""
    i0, j0, i1, j1 = limites
    union = shapely.union_all([shapely.box(i, j, i + 1, j + 1) for i, j in bloques])
    cerrada = union.buffer(2, join_style="mitre").buffer(-2, join_style="mitre")
    llena = shapely.union_all([shapely.Polygon(p.exterior) for p in shapely.get_parts(cerrada)])
    shapely.prepare(llena)
    dentro = {(i, j) for i in range(i0, i1 + 1) for j in range(j0, j1 + 1)
              if shapely.contains_xy(llena, i + 0.5, j + 0.5)}
    return sorted(dentro | set(bloques))


def bloques_de_ciudad(limites):
    """Bloques del municipio, más los urbanos pegados a su orilla."""
    zona = zona_de(*limites)
    municipio = shapely.union_all([geometria_utm(f) for f in descargar("division_area", zona)
                                   if f["subtype"] == "county" and f["class"] == "land"
                                   and (f.get("names") or {}).get("primary") == MUNICIPIO])
    if municipio.is_empty:
        raise ValueError(f"no encontré el límite de {MUNICIPIO} en Overture")
    e0, n0, *_ = zona
    ancho, alto = limites[2] - limites[0] + 1, limites[3] - limites[1] + 1
    cuenta = np.zeros((ancho, alto), int)
    sin_hallar = edificios.reemplazados()
    for f in descargar("building", zona):
        sin_hallar.discard(edificios._identidad(f)[0])
        c = geometria_utm(f).centroid
        a, b = int((c.x - e0) // LADO), int((c.y - n0) // LADO)
        if 0 <= a < ancho and 0 <= b < alto:
            cuenta[a, b] += 1
    if sin_hallar:
        print(f"Aviso: REEMPLAZA nombra edificios que no existen: {sorted(sin_hallar)}", flush=True)
    shapely.prepare(municipio)
    elegidos = []
    for a in range(ancho):
        for b in range(alto):
            i, j = limites[0] + a, limites[1] + b
            if cuenta[a, b] >= MINIMO_URBANO or municipio.intersects(shapely.box(*zona_de(i, j, i, j))):
                elegidos.append((i, j))
    return rellenar_huecos(elegidos, limites)


def main():
    p = argparse.ArgumentParser(description="Genera la ciudad completa en bloques finales")
    p.add_argument("--zona", nargs=4, type=int, metavar=("I0", "J0", "I1", "J1"),
                   help="solo ese rectángulo de bloques, completo")
    p.add_argument("--continuar", action="store_true", help="no repite los bloques ya generados")
    p.add_argument("--procesos", type=int, default=max(1, min(4, (os.cpu_count() or 2) - 2)))
    a = p.parse_args()
    limites = tuple(a.zona or CIUDAD)
    # Hasta el borde de los grupos, para que ningún proceso descargue por su cuenta.
    zona = zona_de(*(v // GRUPO * GRUPO for v in limites[:2]), *(v // GRUPO * GRUPO + GRUPO - 1 for v in limites[2:]))
    amplia = (zona[0] - ORILLA, zona[1] - ORILLA, zona[2] + ORILLA, zona[3] + ORILLA)
    for tipo in ("building", "segment", "land_use", "water"):
        preparar(tipo, amplia)
    if a.zona:
        elegidos = [(i, j) for i in range(limites[0], limites[2] + 1) for j in range(limites[1], limites[3] + 1)]
    else:
        elegidos = bloques_de_ciudad(limites)
    # Las hojas se bajan antes, una por una, para no pedirlas desde varios procesos.
    puntos = np.array([esquina(i + u, j + v) for i, j in elegidos for u in (-0.2, 0.5, 1.2) for v in (-0.2, 0.5, 1.2)])
    for hoja in np.unique(hoja_de(*A_GEO.transform(puntos[:, 0], puntos[:, 1]))):
        leer_hoja(str(hoja), "T")
        leer_hoja(str(hoja), "S")
    SALIDA.mkdir(parents=True, exist_ok=True)
    LEJOS.mkdir(parents=True, exist_ok=True)
    registro = SALIDA / "cifras.json"
    previas = json.loads(registro.read_text(encoding="utf-8")) if registro.exists() else []
    if a.continuar:
        # Sin cifras, el bloque es de un grupo que falló a la mitad: se repite.
        listos = {(c["i"], c["j"]) for c in previas}
        elegidos = [b for b in elegidos if b not in listos or not (SALIDA / f"{nombre_bloque(*b)}.glb").exists()]
    grupos = {}
    for i, j in elegidos:
        grupos.setdefault((i // GRUPO * GRUPO, j // GRUPO * GRUPO), []).append((i, j))
    print(f"{len(elegidos)} bloques ({len(elegidos) * LADO ** 2 / 1e6:.0f} km²) en {len(grupos)} grupos", flush=True)
    tableros = puentes_de_zona(zona)
    print(f"{len(tableros)} puentes", flush=True)

    def tocan(i, j):
        caja = shapely.box(*zona_de(i, j, i + GRUPO - 1, j + GRUPO - 1)).buffer(20)
        return [t for t in tableros if t.linea.intersects(caja)]

    inicio, hechos, cifras, fallas = time.time(), 0, [], []
    with ProcessPoolExecutor(a.procesos, max_tasks_per_child=8) as ex:
        tareas = {ex.submit(hacer_grupo, i, j, i + GRUPO - 1, j + GRUPO - 1, b, tocan(i, j)): (i, j) for (i, j), b in grupos.items()}
        for t in as_completed(tareas):
            hechos += 1
            try:
                cifras += t.result()
            except Exception as error:  # un grupo con datos malos no detiene la ciudad
                fallas.append((tareas[t], repr(error)))
                print(f"FALLA en el grupo {tareas[t]}: {error!r}", flush=True)
            if hechos % 5 == 0 or hechos == len(tareas):
                print(f"{hechos}/{len(tareas)} grupos, {time.time() - inicio:.0f} s", flush=True)
    escribir_indice(SALIDA)
    escribir_indice(LEJOS)
    todas = {(c["i"], c["j"]): c for c in previas + cifras}
    registro.write_text(json.dumps([todas[k] for k in sorted(todas)]) + "\n", encoding="utf-8")
    print(f"{len(cifras)} bloques, {sum(c['edificios'] for c in cifras)} edificios, "
          f"{sum(c['medidos'] for c in cifras)} con altura medida, {len(fallas)} grupos con falla")
    return 1 if fallas else 0


if __name__ == "__main__":
    raise SystemExit(main())

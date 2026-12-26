#!/usr/bin/env python3
"""Relieve de toda la zona en una sola rejilla, para Terrain3D.

Escribe `salida/terreno/alturas.f32` y `alturas.json` según CONTRATO.md. Cada
muestra coincide con un vértice del nodo `terreno` de los bloques.
"""
import argparse
import json

import numpy as np

from contrato import E0, H0, N0
from exportar import CIUDAD, zona_de
from terreno import PASO, RAIZ, Terreno

DESTINO = RAIZ / "salida" / "terreno"
FRANJA = 200  # filas por tanda, para no cargar toda la ciudad en memoria


def rejilla(zona, cargar=Terreno.descargar):
    """float32 (filas norte a sur, columnas oeste a este), relativo a H0."""
    e0, n0, e1, n1 = zona
    este = np.arange(e0, e1 + PASO, PASO, dtype=float)
    norte = np.arange(n1, n0 - PASO, -PASO, dtype=float)
    partes = []
    for k in range(0, len(norte), FRANJA):
        tramo = norte[k:k + FRANJA]
        terreno = cargar(e0, tramo[-1], e1, tramo[0])
        partes.append((terreno.altura(*np.meshgrid(este, tramo)) - H0).astype("<f4"))
    return np.concatenate(partes)


def escribir(alturas, zona, carpeta=DESTINO):
    carpeta.mkdir(parents=True, exist_ok=True)
    alto, ancho = alturas.shape
    datos = {"version": 1, "ancho": ancho, "alto": alto, "paso": int(PASO),
             "x0": int(zona[0] - E0), "z0": int(N0 - zona[3])}
    for nombre, contenido in (("alturas.f32", alturas.astype("<f4").tobytes()),
                              ("alturas.json", (json.dumps(datos) + "\n").encode())):
        temporal = carpeta / f"{nombre}.tmp"
        temporal.write_bytes(contenido)
        temporal.replace(carpeta / nombre)
    return datos


def main():
    p = argparse.ArgumentParser(description="Genera la rejilla de alturas para Terrain3D")
    p.add_argument("--zona", nargs=4, type=int, default=CIUDAD, metavar=("I0", "J0", "I1", "J1"),
                   help="rectángulo de bloques; si falta, toda la ciudad")
    a = p.parse_args()
    if a.zona[0] > a.zona[2] or a.zona[1] > a.zona[3]:
        p.error("I0 y J0 no pueden ser mayores que I1 y J1")
    zona = zona_de(*a.zona)
    alturas = rejilla(zona)
    datos = escribir(alturas, zona)
    print(f"{datos}, de {alturas.min() + H0:.1f} a {alturas.max() + H0:.1f} m")


if __name__ == "__main__":
    main()

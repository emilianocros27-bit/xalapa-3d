"""Lo que el pipeline lee de los lugares icónicos de `godot/landmarks/`.

Cada archivo es GDScript y se lee como texto, así que sus polígonos van con
números literales, un polígono por línea y el corchete final en su propia línea.
"""
import re
from functools import cache
from pathlib import Path

import numpy as np

CARPETA = Path(__file__).resolve().parents[1] / "godot" / "landmarks"
_NUMERO = r"(-?\d+(?:\.\d+)?)"


def poligonos(nombre, ejes, carpeta=CARPETA):
    """[(marco, arreglo n x ejes)] de la constante `nombre` de cada lugar.

    `ejes` es 2 para Vector2 y 3 para Vector3. `marco` trae este, norte, altura
    y giro del lugar, para pasar de sus ejes a UTM.
    """
    salida = []
    for guion in sorted(Path(carpeta).glob("*.gd")):
        texto = guion.read_text(encoding="utf-8")
        lista = re.search(rf"^const {nombre}\b[^=]*=\s*\[(.*?)^\]", texto, re.M | re.S)
        if not lista:
            continue
        marco = [float(re.search(rf"^const {n} := {_NUMERO}", texto, re.M)[1]) for n in ("ESTE", "NORTE", "ALTURA", "ROTACION_Y")]
        for poligono in re.findall(r"\[([^\[\]]*)\]", lista[1]):
            p = np.array(re.findall(rf"Vector{ejes}\({', '.join([_NUMERO] * ejes)}\)", poligono), float)
            if len(p) != poligono.count("Vector") or len(p) < 3:
                raise ValueError(f"{nombre} de {guion.name} solo admite polígonos de Vector{ejes} con números")
            salida.append((marco, p))
    return salida


def a_utm(marco, x, fondo):
    """(n, 2) UTM de puntos en los ejes del lugar; `fondo` crece hacia adentro."""
    este, norte, _, giro = marco
    c, s = np.cos(giro), np.sin(giro)
    return np.column_stack([este + c * x - s * fondo, norte + s * x + c * fondo])


def rebajas(carpeta=CARPETA):
    """Triángulos (n, 3, 3) UTM que el terreno no debe pasar.

    Salen de la constante opcional REBAJA: polígonos convexos de Vector3 en los
    ejes de Godot del lugar. Sirven para excavaciones que el LiDAR no distingue.
    """
    caras = []
    for marco, p in poligonos("REBAJA", 3, carpeta):
        v = np.column_stack([a_utm(marco, p[:, 0], -p[:, 2]), marco[2] + p[:, 1]])
        caras += [v[[0, k, k + 1]] for k in range(1, len(v) - 1)]
    return np.array(caras).reshape(-1, 3, 3)


@cache
def _rebajas_del_proyecto():
    return rebajas()


def rebajar(este, norte, z, caras=None):
    """Copia de `z[fila, columna]` sin pasar de esos triángulos.

    `este` y `norte` son los ejes de la rejilla, en orden creciente. De cada
    triángulo solo se mira su recuadro, para que una ciudad entera no cueste.
    """
    z = z.copy()
    for a, b, c in _rebajas_del_proyecto() if caras is None else caras:
        det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(det) < 1e-9:
            continue
        c0, c1 = np.searchsorted(este, [min(a[0], b[0], c[0]), max(a[0], b[0], c[0]) + 1e-6])
        f0, f1 = np.searchsorted(norte, [min(a[1], b[1], c[1]), max(a[1], b[1], c[1]) + 1e-6])
        if c0 == c1 or f0 == f1:
            continue
        x, y = np.meshgrid(este[c0:c1], norte[f0:f1])
        u = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / det
        v = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / det
        dentro = (u >= -1e-9) & (v >= -1e-9) & (u + v <= 1 + 1e-9)
        tope = u * a[2] + v * b[2] + (1 - u - v) * c[2]
        parte = z[f0:f1, c0:c1]
        z[f0:f1, c0:c1] = np.where(dentro, np.minimum(parte, tope), parte)
    return z

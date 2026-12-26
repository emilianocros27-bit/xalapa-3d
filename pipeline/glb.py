"""Escritor mínimo de glTF binario: nodos con nombre, un material por malla."""
import json
import struct
from dataclasses import dataclass

import numpy as np

FLOAT, UINT16, UINT32 = 5126, 5123, 5125
VERTICES, INDICES = 34962, 34963


@dataclass
class Malla:
    posiciones: np.ndarray  # (n, 3)
    normales: np.ndarray    # (n, 3), unitarias
    triangulos: np.ndarray  # (m, 3), antihorarios vistos desde afuera
    color: tuple = (0.6, 0.6, 0.6)  # RGB lineal
    material: str = ""              # si falta, el nombre del nodo
    uv: np.ndarray = None           # (n, 2), TEXCOORD_0
    uv2: np.ndarray = None          # (n, 2), TEXCOORD_1


def escribir_glb(ruta, mallas, fuente=""):
    """`mallas` es {nombre de nodo: Malla o lista de Mallas}."""
    datos = bytearray()
    vistas, accesores, nodos, objetos, materiales = [], [], [], [], []

    def agregar(arreglo, tipo, componente, destino, limites=False):
        vistas.append({"buffer": 0, "byteOffset": len(datos),
                       "byteLength": arreglo.nbytes, "target": destino})
        datos.extend(arreglo.tobytes())
        datos.extend(b"\0" * (-len(datos) % 4))
        acc = {"bufferView": len(vistas) - 1, "componentType": componente,
               "count": len(arreglo), "type": tipo}
        if limites:
            acc["min"] = arreglo.min(axis=0).tolist()
            acc["max"] = arreglo.max(axis=0).tolist()
        accesores.append(acc)
        return len(accesores) - 1

    for nombre, grupo in mallas.items():
        partes = []
        for m in grupo if isinstance(grupo, (list, tuple)) else [grupo]:
            pos = agregar(np.asarray(m.posiciones, "<f4"), "VEC3", FLOAT, VERTICES, limites=True)
            nor = agregar(np.asarray(m.normales, "<f4"), "VEC3", FLOAT, VERTICES)
            corto = len(m.posiciones) < 65535
            ind = agregar(np.asarray(m.triangulos, "<u2" if corto else "<u4").reshape(-1), "SCALAR",
                          UINT16 if corto else UINT32, INDICES)
            materiales.append({"name": m.material or nombre, "pbrMetallicRoughness": {
                "baseColorFactor": [*m.color, 1.0], "metallicFactor": 0.0, "roughnessFactor": 1.0}})
            atributos = {"POSITION": pos, "NORMAL": nor}
            for canal, uv in enumerate((m.uv, m.uv2)):
                if uv is not None:
                    atributos[f"TEXCOORD_{canal}"] = agregar(np.asarray(uv, "<f4"), "VEC2", FLOAT, VERTICES)
            partes.append({"attributes": atributos, "indices": ind, "material": len(materiales) - 1})
        nodos.append({"name": nombre, "mesh": len(objetos)})
        objetos.append({"name": nombre, "primitives": partes})

    doc = {"asset": {"version": "2.0", "generator": "xalapa-3d", "copyright": fuente},
           "scene": 0, "scenes": [{"nodes": list(range(len(nodos)))}],
           "nodes": nodos, "meshes": objetos, "materials": materiales,
           "accessors": accesores, "bufferViews": vistas, "buffers": [{"byteLength": len(datos)}]}
    texto = json.dumps(doc, ensure_ascii=False, separators=(",", ":")).encode()
    texto += b" " * (-len(texto) % 4)
    datos.extend(b"\0" * (-len(datos) % 4))
    with open(ruta, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(texto) + 8 + len(datos)))
        f.write(struct.pack("<I4s", len(texto), b"JSON") + texto)
        f.write(struct.pack("<I4s", len(datos), b"BIN\0") + datos)

"""Pruebas sin internet de la rejilla para Terrain3D."""
import json
import sys
import tempfile
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "pipeline"))
import alturas  # noqa: E402
from exportar import zona_de  # noqa: E402
from terreno import Terreno, malla_bloque  # noqa: E402


def cargar(e0, n0, e1, n1):
    e, n = np.meshgrid(np.arange(e0 - 17.5, e1 + 20, 5), np.arange(n0 - 17.5, n1 + 20, 5))
    return Terreno(e[0, 0], n[0, 0], 1400 + 15 * np.sin(e / 40) * np.cos(n / 30))


class PruebaAlturas(unittest.TestCase):
    def test_archivo_coincide_con_los_bloques(self):
        zona = zona_de(-1, -1, 0, 0)
        with tempfile.TemporaryDirectory() as d:
            alturas.escribir(alturas.rejilla(zona, cargar), zona, Path(d))
            datos = json.loads((Path(d) / "alturas.json").read_text())
            z = np.fromfile(Path(d) / "alturas.f32", "<f4").reshape(datos["alto"], datos["ancho"])
        # Es el ejemplo de CONTRATO.md.
        self.assertEqual(datos, {"version": 1, "ancho": 201, "alto": 201, "paso": 5, "x0": -500, "z0": -500})
        for i, j in ((-1, -1), (0, -1), (-1, 0), (0, 0)):
            v = malla_bloque(cargar(*zona), i, j).posiciones
            col = np.rint((v[:, 0] + i * 500 - datos["x0"]) / datos["paso"]).astype(int)
            fil = np.rint((v[:, 2] - j * 500 - datos["z0"]) / datos["paso"]).astype(int)
            np.testing.assert_allclose(z[fil, col], v[:, 1], atol=1e-3)


if __name__ == "__main__":
    unittest.main()

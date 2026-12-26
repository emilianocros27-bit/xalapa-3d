"""Pruebas sin internet: usan relieves inventados con fórmula conocida."""
import json
import struct
import sys
import tempfile
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "pipeline"))
from contrato import H0, bloque_de, esquina  # noqa: E402
from glb import escribir_glb  # noqa: E402
from lugares import rebajar, rebajas  # noqa: E402
from terreno import A_GEO, Terreno, escribir_indice, hoja_de, malla_bloque  # noqa: E402


def plano(e, n):
    return 1400 + 0.1 * (e - 718000) + 0.2 * (n - 2160500)


def lector(formula):
    """Imita leer_hoja: cubre el centro completo sin importar la hoja."""
    e, n = np.meshgrid(np.arange(716502.5, 719500, 5), np.arange(2159002.5, 2162000, 5))
    return lambda hoja: (143300, 431800, formula(e, n))


def cargar(i0, j0, i1, j1, formula=plano):
    return Terreno.descargar(*esquina(i0, j0), *esquina(i1 + 1, j1 + 1), leer=lector(formula))


class PruebaTerreno(unittest.TestCase):
    def test_rebajar(self):
        texto = ("const ESTE := 718000.0\nconst NORTE := 2160500.0\nconst ALTURA := 1400.0\nconst ROTACION_Y := 0.0\n"
                 "const REBAJA: Array[Array] = [\n\t[Vector3(0, 0, 0), Vector3(20, 2, 0), Vector3(20, 2, -20), Vector3(0, 0, -20)],\n]\n")
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(rebajas(Path(d)).shape, (0, 3, 3))
            (Path(d) / "a.gd").write_text(texto, encoding="utf-8")
            caras = rebajas(Path(d))
        self.assertEqual(caras.shape, (2, 3, 3))
        e, n = np.array([718010.0, 718030.0]), np.array([2160490.0, 2160505.0, 2160510.0])
        z = np.array([[1405.0, 1405.0], [1395.0, 1405.0], [1405.0, 1405.0]])
        # Baja al plano inclinado; no sube lo que ya está abajo ni toca lo de afuera.
        np.testing.assert_allclose(rebajar(e, n, z, caras), [[1405, 1405], [1395, 1405], [1401, 1405]])
        self.assertEqual(z[2, 0], 1405)

    def test_hojas_conocidas(self):
        # Extensiones tomadas de los archivos auxiliares de INEGI.
        self.assertEqual(str(hoja_de(-96.9236, 19.5273)), "E14B27D4")
        self.assertEqual(str(hoja_de(-96.75, 19.593)), "E14B27F1")
        self.assertEqual(str(hoja_de(*A_GEO.transform(718000, 2160500))), "E14B27D4")
        self.assertEqual(str(hoja_de(-96.99, 19.49)), "E14B37A1")
        with self.assertRaises(ValueError):
            hoja_de(-97.1, 19.5)

    def test_bloques(self):
        self.assertEqual(bloque_de(718000, 2160500), (0, 0))
        self.assertEqual(bloque_de(717999, 2160499), (-1, -1))

    def test_altura_exacta_en_un_plano(self):
        t = cargar(-1, -1, 0, 0)
        e, n = np.array([717500, 718001.3, 718500]), np.array([2160000, 2160777.7, 2161000])
        np.testing.assert_allclose(t.altura(e, n), plano(e, n), atol=1e-6)
        with self.assertRaises(ValueError):
            t.altura(0, 0)

    def test_malla_cumple_contrato(self):
        m = malla_bloque(cargar(0, 0, 0, 0), 0, 0)
        np.testing.assert_allclose(m.posiciones.min(0), [0, 0, -500], atol=1e-6)
        np.testing.assert_allclose(m.posiciones.max(0), [500, 150, 0], atol=1e-6)
        a, b, c = (m.posiciones[m.triangulos[:, k]] for k in range(3))
        caras = np.cross(b - a, c - a)
        self.assertTrue((caras[:, 1] > 0).all(), "hay triángulos boca abajo")
        caras /= np.linalg.norm(caras, axis=1, keepdims=True)
        np.testing.assert_allclose(m.normales[m.triangulos[:, 0]], caras, atol=1e-6)

    def test_bordes_iguales_generados_por_separado(self):
        def lomas(e, n):
            return 1400 + 20 * np.sin(e / 60) * np.cos(n / 45)
        a = malla_bloque(cargar(-1, 0, -1, 0, lomas), -1, 0)
        b = malla_bloque(cargar(0, 0, 0, 0, lomas), 0, 0)
        borde_a, borde_b = a.posiciones[:, 0] == 500, b.posiciones[:, 0] == 0
        np.testing.assert_allclose(a.posiciones[borde_a][:, 1:], b.posiciones[borde_b][:, 1:], atol=1e-9)
        np.testing.assert_allclose(a.normales[borde_a], b.normales[borde_b], atol=1e-9)

    def test_huecos_se_reportan(self):
        t = cargar(0, 0, 0, 0)
        t.z[50, 50] = np.nan
        with self.assertRaises(ValueError):
            malla_bloque(t, 0, 0)

    def test_glb_e_indice(self):
        m = malla_bloque(cargar(-1, 0, -1, 0), -1, 0, paso=50)
        with tempfile.TemporaryDirectory() as d:
            ruta = Path(d) / "b_-1_0.glb"
            escribir_glb(ruta, {"terreno": m}, "INEGI")
            crudo = ruta.read_bytes()
            magia, version, largo = struct.unpack("<4sII", crudo[:12])
            self.assertEqual((magia, version, largo), (b"glTF", 2, len(crudo)))
            n = struct.unpack("<I", crudo[12:16])[0]
            doc = json.loads(crudo[20:20 + n])
            self.assertEqual(doc["nodes"][0]["name"], "terreno")
            pos = np.frombuffer(crudo[28 + n:], "<f4", count=m.posiciones.size).reshape(-1, 3)
            np.testing.assert_allclose(pos, m.posiciones, atol=1e-3)
            escribir_indice(Path(d))
            self.assertEqual(json.loads((Path(d) / "indice.json").read_text())["bloques"],
                             [{"nombre": "b_-1_0", "i": -1, "j": 0, "archivo": "b_-1_0.glb"}])
        self.assertAlmostEqual(m.posiciones[0, 1] + H0, plano(717500, 2160500))


if __name__ == "__main__":
    unittest.main()

"""Pruebas sin internet de la versión ligera."""
import sys
import unittest
from pathlib import Path
from unittest import mock

import numpy as np
from shapely.geometry import Polygon, box

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "pipeline"))
import exportar  # noqa: E402
from edificios import Edificio  # noqa: E402
from terreno import Terreno, malla_bloque  # noqa: E402

E, N = 718000.0, 2160500.0


class PruebaExportar(unittest.TestCase):
    def test_falda_cerrada_y_hacia_afuera(self):
        t = Terreno(E - 47.5, N - 47.5, np.full((120, 120), 1410.0))
        m = exportar.con_falda(malla_bloque(t, 0, 0, 25), 21)
        falda = m.triangulos[800:]
        a, b, c = (m.posiciones[falda[:, k]] for k in range(3))
        cara, medio = np.cross(b - a, c - a), (a + b + c) / 3 - (250, 0, -250)
        self.assertEqual(len(falda), 160)
        self.assertTrue(((cara[:, [0, 2]] * medio[:, [0, 2]]).sum(1) > 0).all())

    def test_calles_lejanas_con_figura_invalida(self):
        t = Terreno(E - 47.5, N - 47.5, np.full((120, 120), 1410.0))
        x, y = E + 100, N + 100
        cruzada = Polygon([(x, y), (x + 50, y + 50), (x + 50, y), (x, y + 50)])
        capas = {m: Polygon() for m in ("asfalto", "concreto", "adoquin", "banqueta")}
        with mock.patch.object(exportar.shapely, "simplify", return_value=cruzada):
            malla, = exportar.calles_lejos(t, capas, 0, 0)
        self.assertGreater(len(malla.triangulos), 0)

    def test_rellena_huecos(self):
        anillo = [(i, j) for i in range(12) for j in range(12) if not (3 <= i <= 8 and 3 <= j <= 8)]
        self.assertEqual(len(exportar.rellenar_huecos(anillo, (0, 0, 11, 11))), 144)
        self.assertEqual(exportar.rellenar_huecos([(0, 0), (9, 0)], (0, 0, 11, 11)), [(0, 0), (9, 0)])

    def test_edificios_ligeros(self):
        lista = [Edificio("a", box(0, 0, 5, 5)), Edificio("b", box(0, 0, 20, 20), base=5, techo=9)]
        ligeros = exportar.edificios_lejos(lista)
        self.assertEqual([(e.id, e.base, e.techo) for e in ligeros], [("b", 2, 9)])


if __name__ == "__main__":
    unittest.main()

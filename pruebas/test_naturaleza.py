import sys
import unittest
from pathlib import Path

import numpy as np
import shapely
from shapely.geometry import box

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "pipeline"))
import naturaleza as nat  # noqa: E402
from contrato import E0, H0, N0  # noqa: E402
from terreno import Terreno  # noqa: E402

ZONA = (E0, N0, E0 + 200, N0 + 200)
NADA = shapely.Polygon()


def rejilla(formula):
    e, n = np.meshgrid(np.arange(E0 - 97.5, E0 + 300, 5), np.arange(N0 - 97.5, N0 + 300, 5))
    return Terreno(E0 - 97.5, N0 - 97.5, formula(e, n) * np.ones_like(e))


def copa(e, n, x, y, alto=12, radio=9):
    return np.maximum(0, alto * (1 - np.hypot(e - x, n - y) / radio))


class PruebaNaturaleza(unittest.TestCase):
    def arboles(self, encima, casas=NADA, calzada=NADA, agua=NADA):
        suelo = lambda e, n: H0 + 0.1 * (e - E0)  # noqa: E731
        return nat.arboles(rejilla(suelo), rejilla(lambda e, n: suelo(e, n) + encima(e, n)), casas, calzada, agua, ZONA)

    def test_un_arbol_medido(self):
        a = self.arboles(lambda e, n: copa(e, n, E0 + 52.5, N0 + 52.5))
        self.assertEqual(len(a), 1)
        self.assertLess(np.hypot(*(a[0, :2] - (E0 + 52.5, N0 + 52.5))), 2)
        self.assertAlmostEqual(a[0, 3], 12, places=6)
        self.assertAlmostEqual(a[0, 2], H0 + 0.1 * (a[0, 0] - E0), places=6)

    def test_sin_fuentes(self):
        fuente, lago = box(10, 10, 20, 20), box(30, 0, 200, 90)
        self.assertEqual(nat.sin_fuentes([fuente, lago], box(5, 5, 40, 40)), [lago])

    def test_edificios_no_son_arboles(self):
        techo = lambda e, n: 9.0 * ((abs(e - E0 - 100) < 15) & (abs(n - N0 - 100) < 15))  # noqa: E731
        casa = box(E0 + 85, N0 + 85, E0 + 115, N0 + 115)
        self.assertEqual(len(self.arboles(techo, casa)), 0)
        self.assertEqual(len(self.arboles(techo)), 0, "techo plano que falta en el mapa")

    def test_bosque_lleno_y_sin_encimarse(self):
        a = self.arboles(lambda e, n: 10 + 4 * nat.azar(e // 5, n // 5, 9))
        self.assertGreater(len(a), 150)
        d = np.hypot(*(a[:, None, :2] - a[None, :, :2]).T) + 99 * np.eye(len(a))
        self.assertGreater(d.min(), 4)

    def test_tronco_fuera_de_calle_y_agua(self):
        forma = lambda e, n: copa(e, n, E0 + 52.5, N0 + 52.5)  # noqa: E731
        calle = box(E0, N0 + 49, E0 + 200, N0 + 55)
        a = self.arboles(forma, calzada=calle)
        self.assertEqual(len(a), 1)
        self.assertFalse(calle.contains(shapely.Point(a[0, :2])))
        self.assertEqual(len(self.arboles(forma, agua=box(E0 + 40, N0 + 40, E0 + 65, N0 + 65))), 0)

    def test_lagos_separados_por_una_represa(self):
        def suelo(e, n):
            return H0 + np.clip((e - E0 - 100) / 2, 0, 10)   # 10 m de desnivel en 20 m
        lago = box(E0 + 20, N0 + 20, E0 + 200, N0 + 90)
        partes = sorted(nat.espejos(rejilla(suelo), lago), key=lambda p: p[1])
        self.assertEqual([round(h - H0) for _, h in partes], [0, 10])
        self.assertAlmostEqual(partes[0][0].area, 80 * 70, delta=500)
        self.assertAlmostEqual(partes[1][0].area, 80 * 70, delta=500)
        self.assertFalse(partes[0][0].intersects(box(E0 + 106, N0, E0 + 200, N0 + 99)))

    def test_lago_horizontal(self):
        t = rejilla(lambda e, n: H0 + 0.01 * (e - E0))
        lago = box(E0 + 20, N0 + 20, E0 + 120, N0 + 90)
        ((forma, h),) = nat.espejos(t, lago)
        self.assertEqual(forma, lago)
        self.assertAlmostEqual(h, H0 + 0.7, delta=0.02)
        (m,) = nat.mallas_agua(t, [(lago, h)], NADA, 0, 0)
        self.assertEqual(m.material, "agua")
        np.testing.assert_allclose(m.posiciones[:, 1], h - H0 + 0.15, atol=1e-3)
        a, b, c = (m.posiciones[m.triangulos[:, k]] for k in range(3))
        cara = np.cross(b - a, c - a)
        self.assertTrue((cara[:, 1] > 0).all())
        self.assertAlmostEqual(cara[:, 1].sum() / 2, lago.area, delta=0.5)


if __name__ == "__main__":
    unittest.main()

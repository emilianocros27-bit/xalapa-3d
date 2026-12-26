"""Pruebas sin internet del mobiliario urbano."""
import sys
import unittest
from pathlib import Path

import numpy as np
import shapely
from shapely.geometry import LineString, box

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "pipeline"))
import mobiliario as m  # noqa: E402
from contrato import E0, H0, N0  # noqa: E402

NADA = shapely.Polygon()



def con_lineas():
    """Cambia la lectura de Overture por líneas ya proyectadas."""
    original = m.geometria_utm
    m.geometria_utm = lambda f: f["linea"]
    return original


def calle(ident, clase, *puntos):
    return dict(id=ident, linea=LineString(puntos), **{"class": clase})


class Mobiliario(unittest.TestCase):
    def setUp(self):
        self.original = con_lineas()
        self.vias = [calle("a", "residential", (0, 0), (200, 0)), calle("b", "residential", (215, 0), (215, 150))]
        self.calzada = shapely.union_all([v["linea"].buffer(3.5, cap_style="flat") for v in self.vias])

    def tearDown(self):
        m.geometria_utm = self.original

    def test_suertes(self):
        np.testing.assert_array_equal(m.suertes("x", 5), m.suertes("x", 5))
        self.assertFalse(np.array_equal(m.suertes("x", 5), m.suertes("y", 5)))

    def test_a_lo_largo(self):
        p, d = m.a_lo_largo(LineString([(0, 0), (10, 0), (10, 10)]), [0, 5, 15, 20])
        np.testing.assert_allclose(p, [(0, 0), (5, 0), (10, 5), (10, 10)])
        np.testing.assert_allclose(d, [(1, 0), (1, 0), (0, 1), (0, 1)])
        np.testing.assert_allclose(m.a_la_derecha(d)[0], (0, -1))

    def test_postes(self):
        p, d, pares = m.postes(self.vias, m.Lugar(NADA, self.calzada, NADA))
        self.assertEqual(len(p), 6 + 5)
        self.assertFalse(shapely.contains_xy(self.calzada, p[:, 0], p[:, 1]).any())
        # 5 + 4 dentro de las calles y al menos uno que las une.
        self.assertGreaterEqual(len(pares), 10)
        self.assertEqual(len({frozenset(x) for x in pares}), len(pares))
        # La luminaria, a la izquierda de la dirección, mira a la calle.
        self.assertTrue(shapely.contains_xy(self.calzada, *(p - m.a_la_derecha(d)).T).all())

    def test_sin_postes_en_casas(self):
        casa = box(90, -20, 130, 20)
        p, _, pares = m.postes(self.vias[:1], m.Lugar(casa, self.calzada, NADA))
        self.assertFalse(shapely.contains_xy(casa, p[:, 0], p[:, 1]).any())
        for a, b in pares:
            self.assertFalse(LineString([p[a], p[b]]).crosses(casa))

    def test_coches(self):
        vias = [calle(f"c{k}", "residential", (0, 50 * k), (300, 50 * k)) for k in range(6)]
        calzada = shapely.union_all([v["linea"].buffer(3.5, cap_style="flat") for v in vias])
        p, d, azar = m.coches(vias, m.Lugar(NADA, calzada, NADA))
        self.assertGreater(len(p), 40)
        self.assertTrue(((azar >= 0) & (azar < 1)).all())
        for q, r in zip(p, d):
            largo = LineString([q - r * m.LARGO_COCHE / 2, q + r * m.LARGO_COCHE / 2]).buffer(0.8, cap_style="flat")
            self.assertTrue(calzada.buffer(0.01).contains(largo))
        cerca = np.linalg.norm(p[:, None] - p[None], axis=2) + np.eye(len(p)) * 99
        self.assertGreater(cerca.min(), m.LARGO_COCHE + 0.5)

    def test_parque(self):
        andador = calle("p", "pedestrian", (0, 0), (100, 0))
        faroles, bancas = m.de_parque([andador], box(-10, -20, 60, 20), m.Lugar(NADA, NADA, NADA))
        self.assertEqual((len(faroles), len(bancas)), (4, 4))
        for punto, giro in faroles + bancas:
            self.assertLessEqual(punto[0], 61)
            frente = m.a_la_derecha(np.array([giro]))[0]
            self.assertLess(abs((punto + frente)[1]), abs(punto[1]))   # mira al andador

    def test_barandal(self):
        lago = box(0, 0, 100, 60)
        tramos = m.barandales([lago, box(200, 0, 210, 10)], m.Lugar(NADA, box(40, -9, 50, 9), lago))
        puntos = np.array(tramos).reshape(-1, 2)
        self.assertLess(puntos[:, 0].max(), 150)      # el charco no lleva
        self.assertFalse(shapely.contains_xy(lago, puntos[:, 0], puntos[:, 1]).any())
        self.assertFalse(shapely.contains_xy(box(40, -9, 50, 9), puntos[:, 0], puntos[:, 1]).any())
        largos = [np.linalg.norm(b - a) for a, b in tramos]
        self.assertLessEqual(max(largos), m.TRAMO_BARANDAL * 1.02)

    def test_barandal_deja_pasar(self):
        lago = box(0, 0, 100, 60)
        libre = m.Lugar(NADA, NADA, lago)
        cruza, sigue = LineString([(50, -20), (50, 5)]), LineString([(0, -1.2), (100, -0.8)])
        antes, con_paso = m.barandales([lago], libre), m.barandales([lago], libre, [(cruza, 3.0), (sigue, 3.0)])
        self.assertTrue(any(shapely.LineString(t).intersects(cruza) for t in antes))
        self.assertGreaterEqual(min(cruza.distance(shapely.LineString(t)) for t in con_paso), 1.75)
        # Solo se abre el cruce; junto al andador que sigue la orilla queda completo.
        largo = lambda tramos: sum(np.linalg.norm(b - a) for a, b in tramos)
        self.assertAlmostEqual(largo(antes) - largo(con_paso), 3.6, delta=0.1)

    def test_del_bloque(self):
        todas = np.array([[E0 + 10, N0 + 20, H0 + 3, 0.5, 1, 1, m.POSTE, 0.2], [E0 + 510, N0 + 20, H0, 0, 1, 1, m.FAROL, 0]])
        r = m.del_bloque(todas, 0, 0)
        self.assertEqual(r.dtype, np.dtype("<f4"))
        np.testing.assert_allclose(r, [[10, 3, -20, 0.5, 1, 1, m.POSTE, 0.2]], rtol=1e-6)
        self.assertEqual(len(m.del_bloque(todas, 1, 0)), 1)
        self.assertEqual(m.del_bloque(np.empty((0, 8)), 0, 0).shape, (0, 8))


if __name__ == "__main__":
    unittest.main()

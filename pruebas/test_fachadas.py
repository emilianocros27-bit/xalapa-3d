"""Pruebas sin internet de tejados, pretiles y piezas de fachada."""
import sys
import unittest
from collections import Counter
from pathlib import Path

import numpy as np
from shapely.geometry import Point, Polygon, box

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "pipeline"))
import fachadas  # noqa: E402
from contrato import E0, H0, N0  # noqa: E402
from edificios import Edificio, malla_edificios, mallas_edificios  # noqa: E402


class Plano:
    def altura(self, x, y):
        return np.full(np.shape(x), H0, float)


def casa(forma, ident="way/1", alto=6.0, pisos=2, **extra):
    return Edificio(ident, forma, {"pisos": pisos}, H0 - 0.5, H0 + alto, alto, "lidar", Plano(), modelado=True, **extra)


def volumen(m):
    p = m.posiciones[m.triangulos]
    return np.einsum("ij,ij->i", p[:, 0], np.cross(p[:, 1], p[:, 2])).sum() / 6


def rect(x0, y0, x1, y1):
    return box(E0 + x0, N0 + y0, E0 + x1, N0 + y1)


class Fachadas(unittest.TestCase):
    def assertBien(self, m):
        p = m.posiciones[m.triangulos]
        n = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
        self.assertTrue((np.einsum("ij,ij->i", n, m.normales[m.triangulos[:, 0]]) > -1e-9).all(), "caras al revés")
        self.assertTrue(np.isfinite(m.posiciones).all())
        np.testing.assert_allclose(np.linalg.norm(m.normales, axis=1), 1, atol=1e-6)

    def test_cuadrilatero(self):
        self.assertIsNotNone(fachadas.cuadrilatero(rect(0, 0, 10, 6)))
        self.assertIsNone(fachadas.cuadrilatero(Point(0, 0).buffer(8)))
        ele = Polygon([(0, 0), (12, 0), (12, 5), (5, 5), (5, 12), (0, 12)])
        self.assertIsNone(fachadas.cuadrilatero(ele))
        self.assertIsNone(fachadas.cuadrilatero(rect(0, 0, 10, 10).difference(rect(3, 3, 6, 6))))

    def test_tejados(self):
        aguas = set()
        for k in range(12):
            f = rect(20, 20, 34, 28)
            e = casa(f, f"way/{k}", tejado=f)
            muros, *extra = mallas_edificios([e], 0, 0)
            por = {m.material: m for m in extra}
            self.assertEqual(set(por), {"teja", "madera"})
            for m in (muros, *extra):
                self.assertBien(m)
            # La cumbrera sube; el alero sale del muro y queda más abajo que él.
            y = por["teja"].posiciones[:, 1]
            self.assertAlmostEqual(y.max() - 6, fachadas.PENDIENTE * (8 + 2 * fachadas.ALERO) / 2 * (1 - 2 * fachadas.ALERO / (8 + 2 * fachadas.ALERO)), delta=0.25)
            self.assertLess(y.min(), 6)
            self.assertAlmostEqual(por["teja"].posiciones[:, 0].min(), 20 - fachadas.ALERO, places=5)
            aguas.add(len(muros.triangulos))
        self.assertEqual(aguas, {10, 12}, "debe haber de dos aguas (con hastial) y de cuatro")

    def test_pretil(self):
        e = casa(rect(10, 10, 20, 18), pretil=0.8)
        m = mallas_edificios([e], 0, 0)[0]
        self.assertBien(m)
        self.assertAlmostEqual(m.posiciones[:, 1].max(), 6.8)
        dentro = (10 - 2 * fachadas.FONDO_PRETIL) * (8 - 2 * fachadas.FONDO_PRETIL)
        # Sin piso de abajo, el volumen se mide desde el cimiento.
        m.posiciones = m.posiciones + (0, 0.5, 0)
        # La azotea sigue bajo el pretil: esa franja se cuenta dos veces.
        self.assertAlmostEqual(volumen(m), 80 * 7.3 - dentro * 0.8 + (80 - dentro) * 6.5 / 3, places=4)
        self.assertLess(malla_edificios([e], 0, 0).uv2[:, 1].max(), 1, "sin ventanas del shader")

    def test_piezas_miran_afuera(self):
        e = casa(rect(30, 30, 45, 40), pretil=0.5)
        p = fachadas.piezas([e], 0, 0, [e])
        self.assertEqual(p.dtype, np.dtype("<f4"))
        muro = p[p[:, 6] != fachadas.TINACO]
        self.assertGreater(len(muro), 8)
        frente = np.column_stack([np.sin(muro[:, 3]), np.cos(muro[:, 3])])
        lejos = muro[:, [0, 2]] + frente
        for (x, z), (u, w) in zip(muro[:, [0, 2]], lejos):
            self.assertLess(e.contorno.distance(Point(E0 + x, N0 - z)), 1e-3, "pegada al muro")
            self.assertAlmostEqual(e.contorno.distance(Point(E0 + u, N0 - w)), 1, places=3)
        arriba = muro[:, 1] + muro[:, 5]
        self.assertTrue((arriba < 6.2).all() and (muro[:, 1] >= 0).all())
        np.testing.assert_array_equal(p, fachadas.piezas([e], 0, 0, [e]))

    def test_sin_ventanas_contra_el_vecino(self):
        a = casa(rect(0, 0, 10, 10), "way/1")
        b = casa(rect(10, 0, 20, 10), "way/2", alto=9, pisos=3)
        pa = fachadas.piezas([a], 0, 0, [a, b])
        pared = (np.abs(pa[:, 0] - 10) < 0.01) & (pa[:, 6] != fachadas.TINACO)
        self.assertEqual(pared.sum(), 0)
        # El vecino alto sí asoma ventanas sobre la azotea de al lado.
        pb = fachadas.piezas([b], 0, 0, [a, b])
        lado = pb[(np.abs(pb[:, 0] - 10) < 0.01) & (pb[:, 6] != fachadas.TINACO)]
        self.assertGreater(len(lado), 0)
        self.assertTrue((lado[:, 1] > 6).all())

    def test_preparar(self):
        lista = [casa(rect(0, 12 * k, 10, 12 * k + 8), f"way/{k}") for k in range(300)]
        fachadas.preparar(lista)
        teja = Counter(e.tejado is not None for e in lista)
        self.assertAlmostEqual(teja[True] / 300, 0.35, delta=0.08)
        self.assertFalse(any(e.tejado is not None and e.pretil for e in lista))


if __name__ == "__main__":
    unittest.main()

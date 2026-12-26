"""Pruebas sin internet de los puentes."""
import sys
import unittest
from pathlib import Path

import numpy as np
import shapely
from shapely.geometry import LineString, box

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "pipeline"))
import calles  # noqa: E402
import puentes  # noqa: E402
from contrato import E0, H0, N0  # noqa: E402
from terreno import A_GEO  # noqa: E402

PUENTE = [{"values": ["is_bridge"], "between": [0.25, 0.75]}]


def via(puntos, clase="primary", **extra):
    lon, lat = A_GEO.transform(*zip(*[(E0 + x, N0 + y) for x, y in puntos]))
    return {"id": "x", "subtype": "road", "class": clase,
            "geometry": shapely.to_wkb(LineString(list(zip(lon, lat)))).hex(), **extra}


def plano(x, y):
    return np.full(len(x), H0, float)


def barranco(x, y):
    return H0 - 10.0 * ((x > E0 + 120) & (x < E0 + 280))


class Puentes(unittest.TestCase):
    def test_cruza_recto_el_barranco(self):
        (t,) = puentes.armar([via([(0, 50), (400, 50)], road_flags=PUENTE)], barranco)
        self.assertAlmostEqual(t.linea.length, 200, delta=0.5)
        np.testing.assert_allclose(t.alturas, H0 + puentes.SOBRE_SUELO, atol=1e-6)
        self.assertGreaterEqual(len(t.columnas), 5)

    def test_libra_la_calle_de_abajo(self):
        vias = [via([(0, 50), (400, 50)], road_flags=PUENTE), via([(200, 0), (200, 100)])]
        (t,) = puentes.armar(vias, plano)
        s = shapely.line_locate_point(t.linea, shapely.points(t.puntos))
        self.assertGreaterEqual(np.interp(100, s, t.alturas), H0 + puentes.LIBRE_CALLE - 0.3)
        self.assertAlmostEqual(t.alturas[0], H0 + puentes.SOBRE_SUELO)
        self.assertAlmostEqual(t.alturas[-1], H0 + puentes.SOBRE_SUELO)
        self.assertLessEqual(np.abs(np.diff(t.alturas) / np.diff(s)).max(), puentes.PENDIENTE_APOYO + 1e-6)
        for x, y, *_ in t.columnas:
            self.assertGreater(abs(x - E0 - 200), 5)

    def test_varias_partes_son_un_puente(self):
        todo = [{"values": ["is_bridge"]}]
        vias = [via([(0, 50), (130, 50)]), via([(130, 50), (200, 50)], road_flags=todo),
                via([(200, 50), (270, 50)], road_flags=todo), via([(270, 50), (400, 50)])]
        def suelo(x, y):
            return H0 - 10.0 * ((x > E0 + 135) & (x < E0 + 265))
        (t,) = puentes.armar(vias, suelo)
        np.testing.assert_allclose(t.alturas, H0 + puentes.SOBRE_SUELO, atol=1e-6)

    def test_sobre_el_agua(self):
        lago = (box(E0 + 110, N0, E0 + 290, N0 + 100), H0 + 0.5)
        (t,) = puentes.armar([via([(0, 50), (400, 50)], "footway", road_flags=PUENTE)], plano, [lago])
        self.assertTrue((t.alturas >= H0).all())
        self.assertGreater(t.alturas[len(t.alturas) // 2], H0 + 1.3)
        self.assertEqual(len(t.columnas), 0)
        orillas = puentes.orillas([t])
        self.assertEqual(len(orillas), 2 * (len(t.puntos) - 1))

    def test_malla_cerrada_y_hacia_afuera(self):
        for clase in ("primary", "footway"):
            (t,) = puentes.armar([via([(0, 50), (400, 50)], clase, road_flags=PUENTE)], plano)
            volumen, arriba = 0, 0
            for m in puentes.mallas([t], 0, 0):
                p = m.posiciones[m.triangulos]
                volumen += np.einsum("ij,ij->i", p[:, 0], np.cross(p[:, 1], p[:, 2])).sum() / 6
                np.testing.assert_allclose(np.linalg.norm(m.normales, axis=1), 1, atol=1e-6)
                if m.material != "puente":
                    arriba = m.normales[:, 1].min()
            w = t.ancho
            if t.a_pie:
                esperado = w * puentes.GRUESO_ANDADOR * 200
            else:
                esperado = ((w + 2 * puentes.PRETIL_ANCHO) * puentes.GRUESO + 2 * puentes.PRETIL_ANCHO * puentes.PRETIL_ALTO) * 200
            self.assertAlmostEqual(volumen, esperado, delta=0.06 * esperado)
            self.assertGreater(arriba, 0.99)

    def test_un_puente_en_dos_bloques(self):
        (t,) = puentes.armar([via([(300, 50), (700, 50)], road_flags=PUENTE)], plano)
        def piso(i):
            return sum(len(m.triangulos) for m in puentes.mallas([t], i, 0) if m.material != "puente")
        self.assertGreater(min(piso(0), piso(1)), 0)
        self.assertEqual(piso(0) + piso(1), 2 * (len(t.puntos) - 1))

    def test_la_calle_no_se_pega_abajo(self):
        capas = calles.trazar([via([(0, 50), (400, 50)], road_flags=PUENTE)], [], [])
        self.assertFalse(capas["asfalto"].intersects(box(E0 + 115, N0, E0 + 285, N0 + 100)))
        self.assertAlmostEqual(capas["asfalto"].area, 200 * 11, delta=250)


if __name__ == "__main__":
    unittest.main()

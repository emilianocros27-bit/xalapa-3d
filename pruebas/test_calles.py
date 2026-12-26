"""Pruebas sin internet: calles inventadas sobre un relieve con lomas."""
import sys
import unittest
from pathlib import Path

import numpy as np
import shapely
from shapely.geometry import LineString, box

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "pipeline"))
import calles  # noqa: E402
from contrato import H0  # noqa: E402
from terreno import A_GEO, Terreno, malla_bloque  # noqa: E402

E, N = 718000.0, 2160500.0


def via(puntos, clase="residential", **extra):
    lon, lat = A_GEO.transform(*zip(*puntos))
    return {"id": extra.pop("id", "x"), "subtype": "road", "class": clase,
            "geometry": shapely.to_wkb(LineString(list(zip(lon, lat)))).hex(), **extra}


def lomas():
    e, n = np.meshgrid(np.arange(E - 47.5, E + 560, 5), np.arange(N - 47.5, N + 560, 5))
    return Terreno(E - 47.5, N - 47.5, 1400 + 15 * np.sin(e / 40) * np.cos(n / 30))


def area(malla):
    a, b, c = (malla.posiciones[malla.triangulos[:, k]][:, [0, 2]] for k in range(3))
    u, w = b - a, c - a
    return np.abs(u[:, 0] * w[:, 1] - u[:, 1] * w[:, 0]).sum() / 2


CRUZ = [via([(E - 20, N + 200), (E + 520, N + 230)], "secondary", id="a"),
        via([(E + 200, N - 20), (E + 210, N + 520)], id="b")]


class PruebaCalles(unittest.TestCase):
    def test_materiales_no_se_traslapan(self):
        casa = box(E + 100, N + 200, E + 120, N + 215)
        capas = calles.trazar(CRUZ, [box(E + 300, N + 300, E + 340, N + 340)], [casa])
        suelo = [capas[m] for m in calles.CAPAS]
        self.assertAlmostEqual(sum(s.area for s in suelo), shapely.union_all(suelo).area, delta=0.01)
        self.assertLess(max(s.intersection(casa).area for s in suelo), 1e-6)
        self.assertGreater(capas["adoquin"].area, 1590)

    def test_banqueta_lejos_de_la_calle_es_andador(self):
        def camino(y):
            return via([(E + 100, y), (E + 200, y)], "footway", subclass="sidewalk")
        calle = via([(E, N), (E + 300, N)])
        junto = calles.trazar([calle, camino(N + 5)], [], [])
        parque = calles.trazar([calle, camino(N + 40)], [], [])
        self.assertEqual(junto["andador"].area, 0)
        self.assertAlmostEqual(parque["andador"].area, 100 * 2.2, delta=6)

    def test_calle_pegada_al_suelo(self):
        t = lomas()
        capas = calles.trazar(CRUZ, [], [])
        suelo = malla_bloque(t, 0, 0)
        # Altura del triángulo del terreno justo debajo de cada vértice de calle.
        for m in calles.mallas_bloque(t, capas, 0, 0):
            if m.material == "guarnicion":
                continue
            alto = calles.CAPAS["asfalto"][0] + calles.SOBRE_CALZADA if m.material in calles.PINTURA \
                else calles.CAPAS[m.material][0]
            h = t.altura_malla(m.posiciones[:, 0] + E, N - m.posiciones[:, 2]) - H0
            np.testing.assert_allclose(m.posiciones[:, 1] - h, alto, atol=0.003)
            a, b, c = (m.posiciones[m.triangulos[:, k]] for k in range(3))
            self.assertTrue((np.cross(b - a, c - a)[:, 1] > 0).all())
            recorte = capas[m.material].intersection(box(E, N, E + 500, N + 500))
            self.assertAlmostEqual(area(m), recorte.area, delta=recorte.area * 0.002 + 0.2)
        vertices = suelo.posiciones
        np.testing.assert_allclose(t.altura_malla(vertices[:, 0] + E, N - vertices[:, 2]) - H0, vertices[:, 1], atol=1e-6)

    def test_guarnicion_mira_a_la_calle(self):
        capas = calles.trazar(CRUZ[:1], [], [])
        m = calles.mallas_bloque(lomas(), capas, 0, 0)[-1]
        self.assertEqual(m.material, "guarnicion")
        a, b, c = (m.posiciones[m.triangulos[:, k]] for k in range(3))
        cara, normal = np.cross(b - a, c - a), m.normales[m.triangulos[:, 0]]
        self.assertTrue((np.einsum("ij,ij->i", cara, normal) > 0).all())
        q = (a + b + c) / 3 + normal * 0.3
        calzada = capas["asfalto"]
        dentro = shapely.contains_xy(calzada, q[:, 0] + E, N - q[:, 2])
        self.assertGreater(dentro.mean(), 0.99)

    def test_guarnicion_sin_orilla_comun(self):
        # Se tocan en una sola esquina: no hay cara vertical que dibujar.
        m = calles.malla_guarnicion(lomas(), box(E + 10, N + 10, E + 20, N + 20),
                                    box(E + 20.0195, N + 20.0195, E + 30, N + 30), 0, 0)
        self.assertIsNone(m)

    def test_tuneles_y_sentidos(self):
        linea = LineString([(0, 0), (100, 0)])
        partes = calles.tramos_visibles(linea, {"level_rules": [{"value": -1, "between": [0.2, 0.5]}]})
        self.assertEqual([round(p.length) for p in partes], [20, 50])
        self.assertEqual(calles.tramos_visibles(linea, {"road_flags": [{"values": ["is_tunnel"], "between": None}]}), [])
        nada = {"mode": None, "vehicle": None, "using": None}
        self.assertTrue(calles.un_sentido({"access_restrictions": [
            {"access_type": "denied", "when": {"heading": "backward", **nada}}]}))
        self.assertFalse(calles.un_sentido({"access_restrictions": [
            {"access_type": "denied", "when": {"heading": "backward", **nada, "mode": ["bicycle"]}}]}))


if __name__ == "__main__":
    unittest.main()

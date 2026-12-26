"""Simula dos compus con dos clones de un mismo remoto local."""
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "herramientas" / "coord.py"


def git(cwd, *args):
    subprocess.run(["git", *args], cwd=cwd, check=True, capture_output=True)


class PruebaCoord(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.remoto = self.tmp / "remoto.git"
        git(self.tmp, "init", "-q", "--bare", "-b", "main", str(self.remoto))
        self.ana, self.beto = self.tmp / "ana", self.tmp / "beto"
        self.clonar(self.ana)
        (self.ana / "base.txt").write_text("base\n")
        (self.ana / ".gitignore").write_text("/.coord/\n")
        git(self.ana, "add", ".")
        git(self.ana, "commit", "-qm", "base")
        git(self.ana, "push", "-q", "origin", "HEAD:main")
        self.clonar(self.beto)
        self.ok(self.ana, "iniciar", "ana")
        self.ok(self.beto, "iniciar", "beto")

    def clonar(self, destino):
        git(self.tmp, "clone", "-q", str(self.remoto), str(destino))
        git(destino, "config", "user.name", destino.name)
        git(destino, "config", "user.email", f"{destino.name}@example.com")
        git(destino, "checkout", "-q", "-B", "main")

    def lanzar(self, cwd, *args):
        return subprocess.Popen([sys.executable, str(SCRIPT), *args], cwd=cwd,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)

    def correr(self, cwd, *args):
        p = self.lanzar(cwd, *args)
        texto = p.communicate()[0]
        return p.returncode, texto

    def ok(self, cwd, *args):
        codigo, texto = self.correr(cwd, *args)
        self.assertEqual(codigo, 0, texto)
        return texto

    def falla(self, cwd, *args):
        codigo, texto = self.correr(cwd, *args)
        self.assertEqual(codigo, 1, texto)
        return texto

    def test_mensaje_llega_una_vez(self):
        self.ok(self.ana, "enviar", "Catedral", "Falta la cúpula")
        self.assertIn("Sin mensajes", self.ok(self.ana, "leer"))
        self.assertIn("Falta la cúpula", self.ok(self.beto, "leer"))
        self.assertIn("Sin mensajes", self.ok(self.beto, "leer"))
        self.assertIn("Falta la cúpula", self.ok(self.beto, "leer", "--todo"))

    def test_reservas_que_chocan(self):
        self.ok(self.ana, "tomar", "visor", "web/src")
        self.assertIn("ana", self.falla(self.beto, "tomar", "luz", "web/src/luz.ts"))
        self.falla(self.beto, "tomar", "todo-web", "web")
        self.falla(self.beto, "tomar", "mayus", "Web/SRC/luz.ts")
        self.ok(self.beto, "tomar", "otra", "web/src2")
        self.falla(self.beto, "soltar", "visor")
        self.ok(self.ana, "soltar", "visor")
        self.ok(self.beto, "tomar", "luz", "web/src/luz.ts")

    def test_reservas_simultaneas_gana_una(self):
        for n in range(4):
            procesos = [self.lanzar(self.ana, "tomar", f"a{n}", f"zona{n}"),
                        self.lanzar(self.beto, "tomar", f"b{n}", f"zona{n}")]
            textos = [p.communicate()[0] for p in procesos]
            self.assertEqual(sorted(p.returncode for p in procesos), [0, 1], textos)

    def test_mensajes_simultaneos_llegan_ambos(self):
        procesos = [self.lanzar(self.ana, "enviar", "A", "de ana"),
                    self.lanzar(self.beto, "enviar", "B", "de beto")]
        for p in procesos:
            self.assertEqual(p.wait(), 0, p.communicate()[0])
        self.assertIn("de beto", self.ok(self.ana, "leer"))
        self.assertIn("de ana", self.ok(self.beto, "leer"))

    def test_revisar(self):
        self.ok(self.ana, "tomar", "base", "base.txt")
        self.assertIn("Bien", self.ok(self.beto, "revisar"))
        git(self.beto, "mv", "base.txt", "movido.txt")
        self.assertIn("reservado por ana", self.falla(self.beto, "revisar"))
        git(self.beto, "reset", "-q", "--hard")
        (self.beto / "nuevo.txt").write_text("x")
        self.assertIn("sin reservar", self.falla(self.beto, "revisar"))
        self.ok(self.beto, "tomar", "nuevo", "nuevo.txt")
        self.assertIn("Bien", self.ok(self.beto, "revisar"))

    def test_sin_conexion_no_guarda_nada(self):
        self.remoto.rename(self.tmp / "apagado.git")
        self.falla(self.ana, "enviar", "Hola", "perdido")
        (self.tmp / "apagado.git").rename(self.remoto)
        self.assertNotIn("perdido", self.ok(self.ana, "leer", "--todo"))

    def test_rutas_y_nombres_invalidos(self):
        self.falla(self.ana, "tomar", "x", "../fuera")
        self.falla(self.ana, "tomar", "x", "/etc")
        self.falla(self.ana, "tomar", "../x", "web")


if __name__ == "__main__":
    unittest.main()

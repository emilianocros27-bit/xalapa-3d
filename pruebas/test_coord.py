"""Simula dos compus con dos clones de un mismo remoto local."""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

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
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8")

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

    def editar(self, cwd, ruta, codigo):
        entrada = json.dumps({"cwd": str(cwd), "tool_input": {"file_path": str(ruta)}})
        r = subprocess.run([sys.executable, str(SCRIPT), "proteger"], cwd=cwd, input=entrada,
                           capture_output=True, text=True, encoding="utf-8")
        self.assertEqual(r.returncode, codigo, r.stderr)
        return r.stderr

    def envejecer(self, cwd):
        os.utime(cwd / ".git" / "xalapa-fresco", (0, 0))

    def cambiar_main(self, archivo):
        git(self.ana, "checkout", "-q", "main")
        (self.ana / archivo).write_text("nuevo\n")
        git(self.ana, "add", archivo)
        git(self.ana, "commit", "-qm", archivo)
        git(self.ana, "push", "-q", "origin", "main")

    def test_proteger_ediciones(self):
        luz = self.beto / "godot" / "luz.gd"
        self.ok(self.beto, "tomar", "luz", "godot/luz.gd")
        self.ok(self.ana, "tomar", "agua", "godot/agua.gd")
        self.assertIn("estás en main", self.editar(self.beto, luz, 2))
        git(self.beto, "checkout", "-qb", "beto/luz")
        self.editar(self.beto, luz, 0)
        self.editar(self.beto, "godot/luz.gd", 0)
        self.assertIn("lo tiene ana", self.editar(self.beto, self.beto / "godot/agua.gd", 2))
        self.assertIn("no está reservado", self.editar(self.beto, self.beto / "otro.gd", 2))
        self.editar(self.beto, self.beto / ".coord" / "x", 2)
        self.editar(self.beto, self.tmp / "ajeno.txt", 0)

    def test_reglas_nuevas_frenan_hasta_integrarlas(self):
        self.ok(self.beto, "tomar", "luz", "luz.gd")
        git(self.beto, "checkout", "-qb", "beto/luz")
        self.editar(self.beto, self.beto / "luz.gd", 0)
        self.cambiar_main("GRAFICOS.md")
        self.envejecer(self.beto)
        self.assertIn("GRAFICOS.md", self.editar(self.beto, self.beto / "luz.gd", 2))
        self.assertIn("faltan 1", self.falla(self.beto, "revisar"))
        git(self.beto, "merge", "-q", "origin/main")
        self.editar(self.beto, self.beto / "luz.gd", 0)

    def test_aviso_automatico(self):
        self.ok(self.beto, "aviso", "--inicio")
        self.ok(self.ana, "enviar", "Hola", "cambio de plan")
        self.cambiar_main("codigo.py")
        self.assertEqual("", self.ok(self.beto, "aviso"))
        self.envejecer(self.beto)
        texto = self.ok(self.beto, "aviso")
        self.assertIn("cambio de plan", texto)
        self.assertIn("faltan 1 commit", texto)

    def test_aviso_sin_conexion_no_estorba(self):
        self.remoto.rename(self.tmp / "apagado.git")
        self.assertIn("no se pudo comprobar", self.ok(self.beto, "aviso", "--inicio"))

    def test_acentos_con_otra_codificacion(self):
        with mock.patch.dict(os.environ, {"PYTHONIOENCODING": "cp1252", "PYTHONUTF8": "0"}):
            self.ok(self.ana, "enviar", "Cúpula", "piñata → ñandú")
            self.assertIn("piñata → ñandú", self.ok(self.beto, "leer"))

    @unittest.skipIf(os.name == "nt", "simula un PATH de Unix")
    def test_hook_sin_python_frena_ediciones(self):
        hook = SCRIPT.with_name("hook.sh")
        vacio = {"PATH": str(self.tmp / "nada")}
        for orden, codigo in (("proteger", 2), ("aviso", 0)):
            r = subprocess.run(["/bin/sh", str(hook), orden], env=vacio, capture_output=True)
            self.assertEqual(r.returncode, codigo, r.stderr)
        r = subprocess.run(["/bin/sh", str(hook), "estado"], cwd=self.ana, capture_output=True)
        self.assertEqual(r.returncode, 0, r.stderr)

    def test_rutas_y_nombres_invalidos(self):
        self.falla(self.ana, "tomar", "x", "../fuera")
        self.falla(self.ana, "tomar", "x", "/etc")
        self.falla(self.ana, "tomar", "../x", "web")


if __name__ == "__main__":
    unittest.main()

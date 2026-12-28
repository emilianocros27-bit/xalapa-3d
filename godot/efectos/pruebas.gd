extends SceneTree
## Pruebas de la lluvia, sin ventana:
##   godot --headless --path godot --script res://efectos/pruebas.gd

const Lluvia := preload("res://efectos/lluvia.gd")
const Materiales := preload("res://materiales/materiales.gd")
const Ambiente := preload("res://ambiente/ambiente.gd")

var _fallas := 0


func _initialize() -> void:
	var ambiente := Ambiente.new()
	root.add_child(ambiente)
	var lluvia := Lluvia.new()
	lluvia.ambiente = ambiente
	root.add_child(lluvia)
	await process_frame
	var gotas: MeshInstance3D = lluvia.get_node("Gotas")
	var sol: DirectionalLight3D = ambiente.get_node("Sol")
	var asfalto: ShaderMaterial = Materiales.todos().asfalto
	var antes := [sol.light_energy, sol.light_color, ambiente._entorno.fog_density, ambiente._entorno.volumetric_fog_density,
		ambiente._entorno.fog_light_color]

	_revisar(not gotas.visible and lluvia.fuerza == 0.0, "empieza sin lluvia y sin dibujar gotas")
	_revisar(gotas.mesh.surface_get_array_index_len(0) == Lluvia.CUANTAS * 6, "dos triángulos por gota")
	var suyos: Array = Lluvia.GOTAS.get_shader_uniform_list().map(func(u: Dictionary) -> String: return u.name)
	_revisar("fuerza" in suyos and "techos" in suyos, "el shader de las gotas compila")

	lluvia.siguiente()
	_revisar(lluvia.objetivo == Lluvia.CHIPICHIPI and Lluvia.nombre(lluvia.objetivo) == "Chipichipi", "primero chipichipi")
	lluvia._process(1.0)
	_revisar(lluvia.fuerza > 0.0 and lluvia.fuerza < Lluvia.CHIPICHIPI, "arranca poco a poco")
	lluvia.siguiente()
	for n in 20:
		lluvia._process(1.0)
	_revisar(lluvia.fuerza == 1.0 and gotas.visible, "llega a aguacero")
	_revisar(asfalto.get_shader_parameter("agua") == 1.0 and asfalto.get_shader_parameter("lluvia") == 1.0, "moja el suelo y hace ondas")
	_revisar(sol.light_energy < antes[0] * 0.5, "el sol se apaga tras las nubes")
	lluvia.siguiente()
	for n in 20:
		lluvia._process(1.0)
	var despues := [sol.light_energy, sol.light_color, ambiente._entorno.fog_density, ambiente._entorno.volumetric_fog_density,
		ambiente._entorno.fog_light_color]
	_revisar(not gotas.visible and lluvia.nombre(lluvia.objetivo) == "", "al escampar deja de dibujar")
	_revisar(antes == despues, "al escampar la luz vuelve exactamente a como estaba")
	_revisar(asfalto.get_shader_parameter("agua") == Lluvia.AGUA_NORMAL and asfalto.get_shader_parameter("lluvia") == 0.0, "y el suelo también")
	await _techo(lluvia)
	await _arboles(lluvia)
	print("PRUEBAS: %s" % ("bien" if _fallas == 0 else "%d fallas" % _fallas))
	quit(mini(_fallas, 1))


func _techo(lluvia: Node3D) -> void:
	var camara := Camera3D.new()
	root.add_child(camara)
	camara.make_current()
	var losa := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(10, 0.2, 10)
	losa.add_child(forma)
	losa.position.y = 4.0
	root.add_child(losa)
	lluvia.poner(0.0)
	lluvia.poner(1.0)
	for n in 3:
		await physics_frame
	_revisar(absf(lluvia.techo(0.0, 0.0) - 4.1) < 0.01 and absf(lluvia.techo(-4.5, 4.5) - 4.1) < 0.01, "el techo tapa las gotas desde el primer momento")
	_revisar(lluvia.techo(8.0, 0.0) == Lluvia.SIN_TECHO, "y fuera del techo sí llueve")
	losa.position.x = 20.0
	for n in 60:
		await physics_frame
	_revisar(lluvia.techo(0.0, 0.0) == Lluvia.SIN_TECHO and absf(lluvia.techo(20.0, 0.0) - 4.1) < 0.01, "el mapa se pone al día")
	losa.position.x = 400.0
	for n in 3:
		await physics_frame
	camara.position.x = 400.0
	for n in 3:
		await physics_frame
	_revisar(absf(lluvia.techo(400.0, 0.0) - 4.1) < 0.01, "al viajar se llena de una vez")


## Hace de naturaleza.gd.
class Copas extends Node3D:
	var copas := PackedVector4Array()
	var repartos := 0


func _arboles(lluvia: Node3D) -> void:
	var suyos: Array = Lluvia.SALPICADURAS.get_shader_uniform_list().map(func(u: Dictionary) -> String: return u.name)
	_revisar("ahora" in suyos, "el shader de las salpicaduras compila")
	var camara := root.get_camera_3d()
	camara.position = Vector3(400, 6, 0)  # a 2 m de la losa
	var puntos := {}
	for n in 60:
		await physics_frame
		if n > 2:
			puntos[lluvia._salpico] = true
	var bien := puntos.keys().all(func(p: Vector3) -> bool: return absf(p.y - 4.1) < 0.01 and absf(p.x - 400.0) <= 5.0 and absf(p.z) <= 5.0)
	_revisar(puntos.size() > 30 and bien, "salpica justo sobre el piso: %d" % puntos.size())
	var arboles := Copas.new()
	root.add_child(arboles)
	arboles.copas.append(Vector4(400, 9, 0, 30))
	arboles.repartos = 1
	lluvia.naturaleza = arboles
	for n in 5:
		await physics_frame
	var antes: int = lluvia._siguiente
	for n in 30:
		await physics_frame
	var celda := posmod(0, Lluvia.LADO) * Lluvia.LADO + posmod(400, Lluvia.LADO)
	_revisar(lluvia._tapas[celda] == 9.0 and absf(lluvia.techo(400.0, 0.0) - 4.1) < 0.01, "la copa tapa las gotas y no cuenta como piso")
	_revisar(lluvia._siguiente == antes, "bajo el árbol no salpica")
	lluvia.poner(0.0)
	_revisar(not lluvia.get_node("Salpicaduras").visible, "sin lluvia no hay salpicaduras")


func _revisar(condicion: bool, texto: String) -> void:
	print("  %s %s" % ["bien " if condicion else "FALLA", texto])
	if not condicion:
		_fallas += 1

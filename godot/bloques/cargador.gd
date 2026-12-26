extends Node3D
## Carga la ciudad por distancia: `salida/bloques/` cerca y `salida/lejos/` en el
## resto. Lee los archivos en segundo plano y nunca muestra ambas a la vez.
##
## Uso: agregar este nodo a la escena. Sigue a la cámara activa.

## El entorno de la cámara ya tiene detalle completo.
signal cerca_listo
## Terminó de cargar la ciudad lejana.
signal lejos_listo

const Contrato := preload("res://visor/contrato.gd")
const MAX_TAREAS := 3
const POR_CUADRO := 2  # bloques que entran a la escena por cuadro, para no trabarla

## Bloques con detalle alrededor de la cámara: 1 da 3 x 3, 2 da 5 x 5.
@export var radio_cerca := 1
@export var con_colisiones := true
## Carpeta del pipeline. Vacía: `salida/` junto a `godot/`.
@export var salida := ""

## Sustitutos por nombre de material del contrato: {"asfalto": Material, ...}.
## Llenarlo antes de agregar el nodo a la escena.
var materiales := {}

var _indice := {"bloques": {}, "lejos": {}}  # Vector2i -> archivo
var _puestos := {"bloques": {}, "lejos": {}}  # Vector2i -> Node3D
var _tareas := {}  # [capa, Vector2i] -> id en WorkerThreadPool
var _fallidos := {}
var _pendientes_lejos: Array[Vector2i] = []
var _terminados: Array[Dictionary] = []
var _candado := Mutex.new()
var _centro := Vector2i(1 << 20, 0)
var _avisado_cerca := false
var _avisado_lejos := false


func _ready() -> void:
	if salida.is_empty():
		salida = ProjectSettings.globalize_path("res://").path_join("../salida").simplify_path()
	for capa: String in _indice:
		_indice[capa] = _leer_indice(salida.path_join(capa))
	_pendientes_lejos.assign(_indice.lejos.keys())


func _exit_tree() -> void:
	for id: int in _tareas.values():
		WorkerThreadPool.wait_for_task_completion(id)
	_tareas.clear()
	for t in _terminados:
		if t.nodo:
			t.nodo.free()
	_terminados.clear()


func _process(_delta: float) -> void:
	_integrar()
	var camara := get_viewport().get_camera_3d()
	if camara:
		var p := camara.global_position
		var centro := Contrato.bloque_de(p.x + Contrato.E0, Contrato.N0 - p.z)
		if centro != _centro:
			_centro = centro
			_avisado_cerca = false
			_quitar_alejados()
			# El más próximo queda al final, para sacarlo con pop_back.
			_pendientes_lejos.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
				return a.distance_squared_to(centro) > b.distance_squared_to(centro))
		_pedir()


## Cuántos bloques hay puestos y cuántos existen, por capa.
func progreso() -> Dictionary:
	return {
		"cerca": _puestos.bloques.size(), "lejos": _puestos.lejos.size(),
		"total": _indice.lejos.size(), "fallidos": _fallidos.size(),
	}


## Altura del suelo en Y del contrato, o NAN si falta `alturas.py` o es fuera.
func altura_suelo(x: float, z: float) -> float:
	var carpeta := salida.path_join("terreno")
	if not FileAccess.file_exists(carpeta.path_join("alturas.json")):
		return NAN
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(carpeta.path_join("alturas.json")))
	var c: float = (x - d.x0) / d.paso
	var f: float = (z - d.z0) / d.paso
	if c < 0.0 or f < 0.0 or c >= d.ancho - 1 or f >= d.alto - 1:
		return NAN
	var archivo := FileAccess.open(carpeta.path_join("alturas.f32"), FileAccess.READ)
	var h: Array[float] = []
	for fila in [int(f), int(f) + 1]:
		archivo.seek(4 * (fila * int(d.ancho) + int(c)))
		h.append(lerpf(archivo.get_float(), archivo.get_float(), c - int(c)))
	return lerpf(h[0], h[1], f - int(f))


func _leer_indice(carpeta: String) -> Dictionary:
	var ruta := carpeta.path_join("indice.json")
	var datos: Variant = null
	if FileAccess.file_exists(ruta):
		datos = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if not datos is Dictionary or datos.get("version") != 1.0:
		push_error("No pude leer %s. Genera la ciudad con pipeline/exportar.py" % ruta)
		return {}
	var bloques := {}
	for b: Dictionary in datos.bloques:
		bloques[Vector2i(int(b.i), int(b.j))] = carpeta.path_join(b.archivo)
	return bloques


func _distancia(b: Vector2i) -> int:
	return maxi(absi(b.x - _centro.x), absi(b.y - _centro.y))


func _pedir() -> void:
	var completo := true
	for r in radio_cerca + 1:
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var b := _centro + Vector2i(i, j)
				if maxi(absi(i), absi(j)) != r or not _indice.bloques.has(b):
					continue
				if _puestos.bloques.has(b) or _fallidos.has(["bloques", b]):
					continue
				completo = false
				_lanzar("bloques", b)
	if completo and not _avisado_cerca:
		_avisado_cerca = true
		cerca_listo.emit()
	while _tareas.size() < MAX_TAREAS and not _pendientes_lejos.is_empty():
		_lanzar("lejos", _pendientes_lejos.pop_back())
	if not _avisado_lejos and _puestos.lejos.size() + _fallidos.size() >= _indice.lejos.size() \
			and _pendientes_lejos.is_empty():
		_avisado_lejos = true
		lejos_listo.emit()


func _lanzar(capa: String, b: Vector2i) -> void:
	var clave := [capa, b]
	if _tareas.size() >= MAX_TAREAS or _tareas.has(clave):
		return
	var colisiones := con_colisiones and capa == "bloques"
	_tareas[clave] = WorkerThreadPool.add_task(_leer_bloque.bind(clave, _indice[capa][b], colisiones))


## Corre en otro hilo: no toca la escena ni el estado del nodo, salvo `_terminados`.
func _leer_bloque(clave: Array, ruta: String, colisiones: bool) -> void:
	var documento := GLTFDocument.new()
	var estado := GLTFState.new()
	var nodo: Node = null
	if documento.append_from_file(ruta, estado) == OK:
		nodo = documento.generate_scene(estado)
	if nodo and colisiones:
		var cuerpo := StaticBody3D.new()
		cuerpo.name = "Colision"
		for malla: MeshInstance3D in nodo.find_children("*", "MeshInstance3D", true, false):
			var forma := CollisionShape3D.new()
			forma.shape = malla.mesh.create_trimesh_shape()
			cuerpo.add_child(forma)
		nodo.add_child(cuerpo)
	_candado.lock()
	_terminados.append({"clave": clave, "nodo": nodo, "ruta": ruta})
	_candado.unlock()


func _integrar() -> void:
	for n in POR_CUADRO:
		_candado.lock()
		var t: Dictionary = {} if _terminados.is_empty() else _terminados.pop_front()
		_candado.unlock()
		if t.is_empty():
			return
		WorkerThreadPool.wait_for_task_completion(_tareas[t.clave])
		_tareas.erase(t.clave)
		var capa: String = t.clave[0]
		var b: Vector2i = t.clave[1]
		if not t.nodo:
			_fallidos[t.clave] = true
			push_error("No pude cargar %s" % t.ruta)
			continue
		if capa == "bloques" and _distancia(b) > radio_cerca + 1:
			t.nodo.free()  # la cámara se alejó mientras cargaba
			continue
		var nodo: Node3D = t.nodo
		nodo.name = ("" if capa == "bloques" else "lejos_") + Contrato.nombre_bloque(b.x, b.y)
		nodo.position = Contrato.origen_bloque(b.x, b.y)
		_vestir(nodo, capa == "bloques")
		_puestos[capa][b] = nodo
		if capa == "bloques" and _puestos.lejos.has(b):
			_puestos.lejos[b].hide()
		elif capa == "lejos" and _puestos.bloques.has(b):
			nodo.hide()
		add_child(nodo)


## Comparte un material por nombre entre todos los bloques.
func _vestir(nodo: Node3D, con_sombra: bool) -> void:
	for malla: MeshInstance3D in nodo.find_children("*", "MeshInstance3D", true, false):
		if not con_sombra:
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in malla.mesh.get_surface_count():
			var propio := malla.mesh.surface_get_material(s)
			var nombre := propio.resource_name
			if not materiales.has(nombre):
				materiales[nombre] = propio
			malla.mesh.surface_set_material(s, materiales[nombre])


## Con un bloque de margen, para no cargar y quitar al ir y venir por una orilla.
func _quitar_alejados() -> void:
	for b: Vector2i in _puestos.bloques.keys():
		if _distancia(b) > radio_cerca + 1:
			_puestos.bloques[b].queue_free()
			_puestos.bloques.erase(b)
			if _puestos.lejos.has(b):
				_puestos.lejos[b].show()

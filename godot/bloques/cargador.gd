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
const Piezas := preload("res://bloques/piezas.gd")
## Bloques en lectura o en espera de entrar a la escena. Varios por cuadro, para
## avanzar aunque bajen los FPS; Godot decide cuántos hilos los leen.
const MAX_TAREAS := 24
## Parte de cada cuadro para meter bloques a la escena, y su mínimo en segundos.
const PARTE_DEL_CUADRO := 0.2
const MINIMO := 0.004
## Metros hasta donde se dibuja cada nodo de `lejos/`, medidos al centro del
## bloque. Los que no están aquí se ven siempre.
const ALCANCE := {"calles": 2200.0, "edificios_chicos": 2800.0}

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
var _mallas_piezas := []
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
	_terminados.clear()


func _process(delta: float) -> void:
	_integrar(maxf(MINIMO, delta * PARTE_DEL_CUADRO))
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
	if _tareas.has(clave) or _tareas.size() >= MAX_TAREAS:
		return
	var colisiones := con_colisiones and capa == "bloques"
	_tareas[clave] = WorkerThreadPool.add_task(_leer_bloque.bind(clave, _indice[capa][b], colisiones, _terminados, _candado))


## Corre en otro hilo. Solo lee datos: crear mallas, materiales o nodos aquí
## obliga a esperar al hilo principal, y si este espera al hilo, se traban los dos.
## Es estática para que el nodo se pueda liberar mientras hay lecturas en curso.
static func _leer_bloque(clave: Array, ruta: String, colisiones: bool, lista: Array[Dictionary], candado: Mutex) -> void:
	var t := {"clave": clave, "ruta": ruta, "estado": null, "materiales": [], "caras": [], "piezas": []}
	var bytes := _sin_materiales(FileAccess.get_file_as_bytes(ruta), t.materiales)
	var estado := GLTFState.new()
	if not bytes.is_empty() and GLTFDocument.new().append_from_buffer(bytes, "", estado) == OK:
		t.estado = estado
		if colisiones:
			for malla: GLTFMesh in estado.get_meshes():
				t.caras.append(_caras(malla.mesh))
		if clave[0] == "bloques":
			t.piezas = Piezas.leer(ruta.get_basename() + ".piezas.f32")
	candado.lock()
	lista.append(t)
	candado.unlock()


## Quita los materiales del .glb y anota en `por_malla` los de cada superficie.
static func _sin_materiales(bytes: PackedByteArray, por_malla: Array) -> PackedByteArray:
	if bytes.size() < 20 or bytes.slice(0, 4).get_string_from_ascii() != "glTF":
		return PackedByteArray()
	var fin := 20 + bytes.decode_u32(12)
	var datos: Variant = JSON.parse_string(bytes.slice(20, fin).get_string_from_utf8())
	if not datos is Dictionary:
		return PackedByteArray()
	var originales: Array = datos.get("materials", [])
	for malla: Dictionary in datos.get("meshes", []):
		var suyos := []
		for parte: Dictionary in malla.primitives:
			suyos.append(originales[int(parte.material)] if parte.has("material") else {})
			parte.erase("material")
		por_malla.append(suyos)
	datos.erase("materials")
	var texto := JSON.stringify(datos).to_utf8_buffer()
	while texto.size() % 4:
		texto.append(0x20)
	var salida_glb := bytes.slice(0, 20)
	salida_glb.encode_u32(8, 20 + texto.size() + bytes.size() - fin)
	salida_glb.encode_u32(12, texto.size())
	salida_glb.append_array(texto)
	salida_glb.append_array(bytes.slice(fin))
	return salida_glb


static func _caras(malla: ImporterMesh) -> PackedVector3Array:
	var caras := PackedVector3Array()
	for s in malla.get_surface_count():
		var arreglos := malla.get_surface_arrays(s)
		var puntos: PackedVector3Array = arreglos[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arreglos[Mesh.ARRAY_INDEX]
		var base := caras.size()
		caras.resize(base + indices.size())
		for k in indices.size():
			caras[base + k] = puntos[indices[k]]
	return caras


func _crear_bloque(t: Dictionary, detalle: bool) -> Node3D:
	if not t.estado:
		return null
	var bloque := Node3D.new()
	var mallas: Array[GLTFMesh] = t.estado.get_meshes()
	for n: GLTFNode in t.estado.get_nodes():
		if n.mesh < 0:
			continue
		var parte := MeshInstance3D.new()
		parte.name = n.original_name
		parte.transform = n.xform
		parte.mesh = mallas[n.mesh].mesh.get_mesh()
		for s in parte.mesh.get_surface_count():
			parte.mesh.surface_set_material(s, _material(t.materiales[n.mesh][s]))
		if not detalle and ALCANCE.has(parte.name):
			parte.visibility_range_end = ALCANCE[parte.name]
		# El suelo no necesita proyectar sombra: la recibe, y es la malla más pesada.
		if not detalle or parte.name in [&"terreno", &"calles"]:
			parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bloque.add_child(parte)
	if t.piezas:
		if _mallas_piezas.is_empty():
			_mallas_piezas = Piezas.mallas(materiales)
		bloque.add_child(Piezas.nodo(t.piezas, _mallas_piezas))
	if t.caras:
		var cuerpo := StaticBody3D.new()
		cuerpo.name = "Colision"
		for caras: PackedVector3Array in t.caras:
			var forma := CollisionShape3D.new()
			forma.shape = ConcavePolygonShape3D.new()
			forma.shape.set_faces(caras)
			cuerpo.add_child(forma)
		bloque.add_child(cuerpo)
	return bloque


## Un material por nombre para toda la ciudad. Si no hay sustituto, color liso.
func _material(original: Dictionary) -> Material:
	var nombre: String = original.get("name", "")
	if not materiales.has(nombre):
		var liso := StandardMaterial3D.new()
		liso.resource_name = nombre
		var c: Array = original.get("pbrMetallicRoughness", {}).get("baseColorFactor", [0.6, 0.6, 0.6, 1.0])
		liso.albedo_color = Color(c[0], c[1], c[2]).linear_to_srgb()
		materiales[nombre] = liso
	return materiales[nombre]


func _integrar(segundos: float) -> void:
	var inicio := Time.get_ticks_usec()
	while Time.get_ticks_usec() - inicio < segundos * 1e6:
		_candado.lock()
		var t: Dictionary = {} if _terminados.is_empty() else _terminados.pop_front()
		_candado.unlock()
		if t.is_empty():
			return
		WorkerThreadPool.wait_for_task_completion(_tareas[t.clave])
		_tareas.erase(t.clave)
		var capa: String = t.clave[0]
		var b: Vector2i = t.clave[1]
		if capa == "bloques" and _distancia(b) > radio_cerca + 1:
			continue  # la cámara se alejó mientras cargaba
		var nodo := _crear_bloque(t, capa == "bloques")
		if not nodo:
			_fallidos[t.clave] = true
			push_error("No pude cargar %s" % t.ruta)
			continue
		nodo.name = ("" if capa == "bloques" else "lejos_") + Contrato.nombre_bloque(b.x, b.y)
		nodo.position = Contrato.origen_bloque(b.x, b.y)
		_puestos[capa][b] = nodo
		if capa == "bloques" and _puestos.lejos.has(b):
			_puestos.lejos[b].hide()
		elif capa == "lejos" and _puestos.bloques.has(b):
			nodo.hide()
		add_child(nodo)


## Con un bloque de margen, para no cargar y quitar al ir y venir por una orilla.
func _quitar_alejados() -> void:
	for b: Vector2i in _puestos.bloques.keys():
		if _distancia(b) > radio_cerca + 1:
			_puestos.bloques[b].queue_free()
			_puestos.bloques.erase(b)
			if _puestos.lejos.has(b):
				_puestos.lejos[b].show()

extends Node3D
## Árboles y agua de `salida/naturaleza/`. Agregar este nodo a la escena.
##
## Cerca de la cámara, árboles con ramas, hojas y sombra. Más lejos, un cartel de
## dos triángulos por árbol, sin sombra. Ambos grupos se reparten con el mismo
## círculo, así que ningún árbol falta ni sale dos veces.

signal listo

const Contrato := preload("res://visor/contrato.gd")
const Arboles := preload("res://naturaleza/arboles.gd")
const Materiales := preload("res://materiales/materiales.gd")
const HOJAS := preload("res://naturaleza/hojas.gdshader")
const TRONCO := preload("res://naturaleza/tronco.gdshader")
const CARTEL := preload("res://naturaleza/cartel.gdshader")
const AGUA := preload("res://naturaleza/agua.gdshader")

const POR_ARBOL := 6  # x, y, z, alto, copa, azar
const FLOTANTES := 16  # 12 de posición y 4 propios, como los pide MultiMesh
const RADIO := 130.0
## Metros que avanza la cámara antes de volver a repartir.
const PASO := 12.0
## Más allá solo se dibuja la mitad de los árboles de cada bloque, y luego nada.
const MITAD := 1500.0
const ALCANCE := 3500.0
## Segundos por cuadro para preparar bloques.
const TIEMPO := 0.004

var salida := ""

var _datos := {}  # Vector2i -> PackedFloat32Array
var _carteles := {}  # Vector2i -> MultiMeshInstance3D
var _pendientes: Array[Vector2i] = []
var _con_agua := {}
var _cerca: Array[MultiMesh] = []
var _material_cartel: ShaderMaterial
var _materiales_agua := {}
var _malla_cartel: ArrayMesh
var _centro := Vector2(INF, INF)


func _ready() -> void:
	set_process(false)
	var texto := FileAccess.get_file_as_string(salida.path_join("naturaleza/indice.json"))
	var indice: Variant = JSON.parse_string(texto) if texto else null
	if not indice is Dictionary:
		listo.emit.call_deferred()
		return
	for b: Dictionary in indice.bloques:
		var clave := Vector2i(int(b.i), int(b.j))
		_pendientes.append(clave)
		_con_agua[clave] = b.agua
	_crear_materiales()
	set_process(true)


## Árboles listos, dentro del círculo de detalle y bloques que faltan.
func progreso() -> Dictionary:
	var total := 0
	for d: PackedFloat32Array in _datos.values():
		total += d.size() / POR_ARBOL
	var cerca := 0
	for m in _cerca:
		cerca += m.instance_count
	return {"arboles": total, "con_detalle": cerca, "faltan": _pendientes.size()}


func _process(_delta: float) -> void:
	var camara := get_viewport().get_camera_3d()
	if not camara:
		return
	var aqui := Vector2(camara.global_position.x, camara.global_position.z)
	if _pendientes:
		_preparar(aqui)
	if aqui.distance_to(_centro) > PASO:
		_repartir(aqui)


func _preparar(aqui: Vector2) -> void:
	# Los más cercanos al final, para sacarlos con pop_back.
	if aqui.distance_to(_centro) > PASO:
		_pendientes.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _distancia(a, aqui) > _distancia(b, aqui))
	var inicio := Time.get_ticks_usec()
	while _pendientes and Time.get_ticks_usec() - inicio < TIEMPO * 1e6:
		var b: Vector2i = _pendientes.pop_back()
		var ruta := salida.path_join("naturaleza/" + Contrato.nombre_bloque(b.x, b.y))
		var datos := FileAccess.get_file_as_bytes(ruta + ".f32").to_float32_array()
		if datos:
			_datos[b] = datos
			_poner_carteles(b, datos)
			if _distancia(b, aqui) < RADIO:
				_centro = Vector2(INF, INF)
		if _con_agua[b]:
			_poner_agua(b, ruta + ".glb")
	if _pendientes.is_empty():
		listo.emit()


## Metros de la cámara al borde del bloque.
func _distancia(b: Vector2i, aqui: Vector2) -> float:
	var lado := Contrato.LADO
	var o := Contrato.origen_bloque(b.x, b.y)
	return aqui.distance_to(aqui.clamp(Vector2(o.x, o.z - lado), Vector2(o.x + lado, o.z)))


func _poner_carteles(b: Vector2i, datos: PackedFloat32Array) -> void:
	var nodo := MultiMeshInstance3D.new()
	nodo.name = "arboles_%d_%d" % [b.x, b.y]
	nodo.position = Contrato.origen_bloque(b.x, b.y)
	nodo.multimesh = _copias(_malla_cartel)
	nodo.material_override = _material_cartel
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.visibility_range_end = ALCANCE
	var buffer := PackedFloat32Array()
	buffer.resize(datos.size() / POR_ARBOL * FLOTANTES)
	for k in datos.size() / POR_ARBOL:
		_escribir(buffer, k * FLOTANTES, datos, k * POR_ARBOL, Vector3.ZERO, false)
	nodo.multimesh.instance_count = datos.size() / POR_ARBOL
	nodo.multimesh.buffer = buffer
	add_child(nodo)
	_carteles[b] = nodo


static func _copias(malla: Mesh) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = malla
	return m


## Copia un árbol a la memoria de un MultiMesh: matriz por filas y datos propios.
static func _escribir(a: PackedFloat32Array, i: int, d: PackedFloat32Array, j: int, origen: Vector3, girar: bool) -> void:
	var alto := d[j + 3]
	var copa := d[j + 4]
	var azar := d[j + 5]
	var tipo := Arboles.especie(azar, alto)
	if tipo == Arboles.PALMA:
		copa = clampf(copa, 2.2, 3.4)
	elif tipo == Arboles.ARAUCARIA:
		copa = minf(copa, alto * 0.26)
	var giro := fposmod(azar * 193.0, 1.0) * TAU if girar else 0.0
	var c := cos(giro) * copa
	var s := sin(giro) * copa
	a[i] = c
	a[i + 2] = s
	a[i + 3] = d[j] + origen.x
	a[i + 5] = alto
	a[i + 7] = d[j + 1] + origen.y
	a[i + 8] = -s
	a[i + 10] = c
	a[i + 11] = d[j + 2] + origen.z
	a[i + 12] = tipo
	a[i + 13] = fposmod(azar * 389.0, 1.0)
	a[i + 14] = copa
	a[i + 15] = alto


## Pasa a detalle los árboles del círculo y apaga ahí sus carteles.
func _repartir(aqui: Vector2) -> void:
	_centro = aqui
	var listas: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for b: Vector2i in _datos:
		var lejos := _distancia(b, aqui)
		var copias: MultiMesh = _carteles[b].multimesh
		copias.visible_instance_count = copias.instance_count / 2 if lejos > MITAD else -1
		if lejos >= RADIO:
			continue
		var origen := Contrato.origen_bloque(b.x, b.y)
		var d: PackedFloat32Array = _datos[b]
		var junto := aqui - Vector2(origen.x, origen.z)
		for j in range(0, d.size(), POR_ARBOL):
			if junto.distance_squared_to(Vector2(d[j], d[j + 2])) < RADIO * RADIO:
				var lista := listas[Arboles.especie(d[j + 5], d[j + 3])]
				var i := lista.size()
				lista.resize(i + FLOTANTES)
				_escribir(lista, i, d, j, origen, true)
				listas[Arboles.especie(d[j + 5], d[j + 3])] = lista
	for k in listas.size():
		_cerca[k].instance_count = listas[k].size() / FLOTANTES
		if listas[k]:
			_cerca[k].buffer = listas[k]
	_material_cartel.set_shader_parameter("centro", aqui)


func _crear_materiales() -> void:
	var ruido: Texture2D = Materiales.todos()["terreno"].get_shader_parameter("ruido")
	var hojas := ShaderMaterial.new()
	hojas.shader = HOJAS
	hojas.set_shader_parameter("hojas", Arboles.textura())
	var tronco := ShaderMaterial.new()
	tronco.shader = TRONCO
	tronco.set_shader_parameter("ruido", ruido)
	for malla: ArrayMesh in Arboles.mallas():
		malla.surface_set_material(0, tronco)
		malla.surface_set_material(1, hojas)
		var nodo := MultiMeshInstance3D.new()
		nodo.name = "cerca_%d" % _cerca.size()
		nodo.multimesh = _copias(malla)
		add_child(nodo)
		_cerca.append(nodo.multimesh)
	_malla_cartel = Arboles.cartel()
	_material_cartel = ShaderMaterial.new()
	_material_cartel.shader = CARTEL
	_material_cartel.set_shader_parameter("ruido", ruido)
	_material_cartel.set_shader_parameter("radio", RADIO)
	for nombre: String in ["agua", "rio"]:
		var m := ShaderMaterial.new()
		m.shader = AGUA
		m.set_shader_parameter("ruido", ruido)
		m.set_shader_parameter("corriente", 1.0 if nombre == "rio" else 0.0)
		_materiales_agua[nombre] = m


func _poner_agua(b: Vector2i, ruta: String) -> void:
	var estado := GLTFState.new()
	if GLTFDocument.new().append_from_buffer(FileAccess.get_file_as_bytes(ruta), "", estado) != OK:
		push_warning("No se pudo leer el agua de %s" % ruta)
		return
	for original: GLTFMesh in estado.get_meshes():
		var nodo := MeshInstance3D.new()
		nodo.name = "agua_%d_%d" % [b.x, b.y]
		nodo.mesh = original.mesh.get_mesh()
		nodo.position = Contrato.origen_bloque(b.x, b.y)
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in nodo.mesh.get_surface_count():
			var suyo := nodo.mesh.surface_get_material(s)
			var nombre := suyo.resource_name if suyo else "agua"
			nodo.mesh.surface_set_material(s, _materiales_agua.get(nombre, _materiales_agua.agua))
		add_child(nodo)

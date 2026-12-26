extends Node3D
## Los materiales sobre bloques reales de `salida/bloques/`:
##   godot --path godot res://materiales/prueba.tscn
##   godot --path godot --fullscreen res://materiales/prueba.tscn -- --medir=CARPETA
## Antes: pipeline/exportar.py --zona -1 -1 0 0

const Contrato := preload("res://visor/contrato.gd")
const Ambiente := preload("res://ambiente/ambiente.gd")
const Camara := preload("res://visor/camara.gd")
const Materiales := preload("res://materiales/materiales.gd")

const BLOQUES: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]
const CALENTAR := 90
const SEGUNDOS := 3.0

var _camara := Camara.new()
var _vistas: Array[Array] = []


func _ready() -> void:
	Materiales.mojar(0.5)
	var ambiente := Ambiente.new()
	add_child(ambiente)
	for b in BLOQUES:
		_poner(b)
	add_child(_camara)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_bajar_neblina(ambiente)
	_elegir_vistas()
	if _vistas.is_empty():
		get_tree().quit(1)
		return
	_camara.colocar(_vistas[0][1], _vistas[0][2])
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--medir="):
			_medir(argumento.trim_prefix("--medir="))


func _poner(b: Vector2i) -> void:
	var ruta := ProjectSettings.globalize_path("res://").path_join(
			"../salida/bloques/%s.glb" % Contrato.nombre_bloque(b.x, b.y)).simplify_path()
	var documento := GLTFDocument.new()
	var estado := GLTFState.new()
	if not FileAccess.file_exists(ruta) or documento.append_from_file(ruta, estado) != OK:
		push_error("Falta %s. Genera el centro con pipeline/exportar.py --zona -1 -1 0 0" % ruta)
		return
	var nodo: Node3D = documento.generate_scene(estado)
	nodo.position = Contrato.origen_bloque(b.x, b.y)
	var materiales := Materiales.todos()
	for malla: MeshInstance3D in nodo.find_children("*", "MeshInstance3D", true, false):
		malla.create_trimesh_collision()
		for s in malla.mesh.get_surface_count():
			var nombre := malla.mesh.surface_get_material(s).resource_name
			if materiales.has(nombre):
				malla.mesh.surface_set_material(s, materiales[nombre])
			else:
				push_warning("Sin material para '%s'" % nombre)
	add_child(nodo)


## Primer choque hacia abajo, o NAN si no hay nada.
func _suelo(x: float, z: float) -> float:
	var golpe := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(Vector3(x, 600, z), Vector3(x, -600, z)))
	return golpe.position.y if golpe else NAN


## La neblina se asienta sobre un plano; aquí se ajusta al relieve cargado.
func _bajar_neblina(ambiente: Node3D) -> void:
	var y := {}
	for lado: Vector2 in [Vector2(-400, 0), Vector2(400, 0), Vector2(0, -400), Vector2(0, 400), Vector2.ZERO]:
		y[lado] = _suelo(lado.x, lado.y)
		if is_nan(y[lado]):
			return
	var plano := Vector3((y[Vector2(400, 0)] - y[Vector2(-400, 0)]) / 800.0,
			(y[Vector2(0, 400)] - y[Vector2(0, -400)]) / 800.0, y[Vector2.ZERO])
	for nodo in ambiente.get_children():
		if nodo is FogVolume:
			nodo.material.set_shader_parameter("plano", plano)


## Metros libres desde `ojos` hacia `d`, hasta 200.
func _libre(ojos: Vector3, d: Vector3) -> float:
	var golpe := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(ojos, ojos + d * 200.0))
	return ojos.distance_to(golpe.position) if golpe else 200.0


## Busca calles: largas al frente y con construcciones a ambos lados.
func _elegir_vistas() -> void:
	for nombre: String in ["asfalto", "adoquin", "concreto", "andador"]:
		var mejor := []
		for punto in _puntos_de(nombre, 120):
			var ojos := punto + Vector3.UP * 1.65
			if absf(_suelo(punto.x, punto.z) - punto.y) > 0.3:
				continue
			for k in 16:
				var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0)
				var lado := d.cross(Vector3.UP)
				var angosta := 0.0
				for s: float in [-1.0, 1.0]:
					angosta += maxf(_libre(ojos + d * 12.0, lado * s) - 9.0, 0.0)
				var nota := minf(_libre(ojos, d), 120.0) - angosta * 4.0
				if mejor.is_empty() or nota > mejor[0]:
					mejor = [nota, ojos, ojos + d * 20.0 + Vector3.UP * 0.6]
		if not mejor.is_empty():
			_vistas.append([nombre, mejor[1], mejor[2]])
	for aerea: Array in [["azoteas", Vector2(-200, -5), 24.0, Vector2(-60, -20)],
			["aerea", Vector2(-430, 430), 190.0, Vector2(0, -60)]]:
		var y := _suelo(aerea[1].x, aerea[1].y)
		if not is_nan(y):
			_vistas.append([aerea[0], Vector3(aerea[1].x, y + aerea[2], aerea[1].y),
					Vector3(aerea[3].x, y, aerea[3].y)])


func _puntos_de(material: String, cuantos: int) -> Array[Vector3]:
	var puntos: Array[Vector3] = []
	var buscado: Material = Materiales.todos()[material]
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		for s in malla.mesh.get_surface_count():
			if malla.mesh.surface_get_material(s) != buscado:
				continue
			var datos := malla.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
			var i: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
			for n in cuantos:
				var t := azar.randi_range(0, i.size() / 3 - 1) * 3
				puntos.append(malla.global_transform * ((v[i[t]] + v[i[t + 1]] + v[i[t + 2]]) / 3.0))
	return puntos


func _medir(carpeta: String) -> void:
	_camara.con_control = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(carpeta)
	var resultado := {
		"equipo": RenderingServer.get_video_adapter_name(), "motor": Engine.get_version_info().string,
		"resolucion": "%dx%d" % [get_viewport().size.x, get_viewport().size.y], "vistas": {},
	}
	for vista: Array in _vistas:
		_camara.colocar(vista[1], vista[2])
		for n in CALENTAR:
			await get_tree().process_frame
		var tiempos: Array[float] = []
		var antes := Time.get_ticks_usec()
		var inicio := antes
		while antes - inicio < SEGUNDOS * 1e6:
			await get_tree().process_frame
			var ahora := Time.get_ticks_usec()
			tiempos.append((ahora - antes) / 1e6)
			antes = ahora
		tiempos.sort()
		resultado.vistas[vista[0]] = {
			"fps": snappedf(tiempos.size() * 1e6 / (antes - inicio), 0.1),
			"fps_1_peor": snappedf(1.0 / tiempos[int(tiempos.size() * 0.99)], 0.1),
			"triangulos": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			"ojos": str(vista[1]),
		}
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(carpeta.path_join(vista[0] + ".png"))
	var texto := JSON.stringify(resultado, "  ", false)
	FileAccess.open(carpeta.path_join("medicion.json"), FileAccess.WRITE).store_string(texto)
	print(texto)
	get_tree().quit()

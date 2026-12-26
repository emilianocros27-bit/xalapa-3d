extends Node3D
## Ciudad real con el ambiente del visor, para medir la carga:
##   godot --path godot res://bloques/prueba.tscn -- --medir=CARPETA

const Cargador := preload("res://bloques/cargador.gd")
const Ambiente := preload("res://ambiente/ambiente.gd")
const Camara := preload("res://visor/camara.gd")

## Nombre, ojos (x, z, metros sobre el suelo) y punto al que mira.
const VISTAS := [
	["azoteas", Vector3(-200, -5, 25), Vector3(-60, -20, 0)],
	["centro_aereo", Vector3(-420, 480, 260), Vector3(0, -100, 0)],
	["desde_el_sur", Vector3(-600, 2200, 420), Vector3(0, -600, 0)],
]

var _cargador := Cargador.new()
var _camara := Camara.new()
var _carpeta := ""


func _ready() -> void:
	add_child(Ambiente.new())
	add_child(_camara)
	_mirar(VISTAS[1])
	add_child(_cargador)
	_mirar(VISTAS[1])
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--medir="):
			_carpeta = argumento.trim_prefix("--medir=")
	if not _carpeta.is_empty():
		_medir()


func _mirar(vista: Array) -> void:
	var puntos: Array[Vector3] = []
	for p: Vector3 in [vista[1], vista[2]]:
		var suelo: float = _cargador.altura_suelo(p.x, p.y) if _cargador.is_inside_tree() else 0.0
		puntos.append(Vector3(p.x, (0.0 if is_nan(suelo) else suelo) + p.z, p.y))
	_camara.colocar(puntos[0], puntos[1])


func _medir() -> void:
	_camara.con_control = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(_carpeta)
	var inicio := Time.get_ticks_msec()
	var peor := 0.0
	var resultado := {
		"equipo": RenderingServer.get_video_adapter_name(), "motor": Engine.get_version_info().string,
		"resolucion": "%dx%d" % [get_viewport().size.x, get_viewport().size.y], "vistas": {},
	}
	var esperando := [true]
	_cargador.lejos_listo.connect(func() -> void: esperando[0] = false)
	while esperando[0] and Time.get_ticks_msec() - inicio < 90000:
		await get_tree().process_frame
		peor = maxf(peor, get_process_delta_time())
	resultado.carga = _cargador.progreso()
	resultado.carga.segundos = (Time.get_ticks_msec() - inicio) / 1000.0
	resultado.carga.peor_cuadro_ms = snappedf(peor * 1000.0, 1.0)
	for vista: Array in VISTAS:
		_mirar(vista)
		var desde := Time.get_ticks_msec()
		while Time.get_ticks_msec() - desde < 4000:
			await get_tree().process_frame
		var cuadros := 0
		desde = Time.get_ticks_usec()
		while Time.get_ticks_usec() - desde < 3000000:
			await get_tree().process_frame
			cuadros += 1
		resultado.vistas[vista[0]] = {
			"fps": snappedf(cuadros * 1e6 / (Time.get_ticks_usec() - desde), 0.1),
			"triangulos": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			"dibujos": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"video_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 1.0),
		}
		# Con la ventana tapada, macOS no dibuja: esperar un cuadro no terminaría.
		if not DisplayServer.window_can_draw():
			print("%s: ventana tapada; esos FPS no cuentan" % vista[0])
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(_carpeta.path_join(vista[0] + ".png"))
	var texto := JSON.stringify(resultado, "  ", false)
	FileAccess.open(_carpeta.path_join("medicion.json"), FileAccess.WRITE).store_string(texto)
	print(texto)
	get_tree().quit()

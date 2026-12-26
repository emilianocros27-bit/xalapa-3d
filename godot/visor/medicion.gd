extends Node
## Recorre vistas fijas, guarda una captura de cada una y mide FPS sin vsync.

const CALENTAR := 90
const SEGUNDOS := 3.0

## Nombre, ojos (x, z, altura sobre el suelo) y punto al que mira.
const VISTAS := [
	["calle", Vector3(214.0, 1.65, -300.0), Vector3(214.5, 4.0, -180.0)],
	["contraluz", Vector3(150.0, 1.65, -220.0), Vector3(260.0, 6.0, -221.0)],
	["fachadas", Vector3(212.0, 1.65, -262.0), Vector3(222.0, 3.2, -280.0)],
	["parque", Vector3(219.0, 1.65, -313.0), Vector3(262.0, 3.5, -352.0)],
	["azoteas", Vector3(120.0, 17.0, -330.0), Vector3(250.0, 2.0, -230.0)],
	["aerea", Vector3(40.0, 95.0, 40.0), Vector3(270.0, 0.0, -270.0)],
]

var carpeta := ""
var bloque: Node3D
var camara: CharacterBody3D


func _ready() -> void:
	camara.con_control = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	DirAccess.make_dir_recursive_absolute(carpeta)
	_medir()


func _medir() -> void:
	var tam := get_viewport().get_visible_rect().size
	var resultados := {
		"equipo": "%s, %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name()],
		"motor": Engine.get_version_info().string,
		"resolucion": "%dx%d" % [get_viewport().size.x, get_viewport().size.y],
		"interfaz": "%dx%d" % [tam.x, tam.y],
		"vistas": {},
	}
	for vista in VISTAS:
		var ojos: Vector3 = vista[1]
		var meta: Vector3 = vista[2]
		camara.colocar(bloque.sobre_suelo(ojos.x, ojos.z, ojos.y), bloque.sobre_suelo(meta.x, meta.z, meta.y))
		for n in CALENTAR:
			await get_tree().process_frame
		var tiempos: Array[float] = []
		var total := 0.0
		var antes := Time.get_ticks_usec()
		while total < SEGUNDOS:
			await get_tree().process_frame
			var ahora := Time.get_ticks_usec()
			tiempos.append((ahora - antes) / 1e6)
			total += tiempos[-1]
			antes = ahora
		tiempos.sort()
		var peores := tiempos.slice(int(tiempos.size() * 0.99))
		var suma := 0.0
		for t in peores:
			suma += t
		resultados.vistas[vista[0]] = {
			"fps": snappedf(tiempos.size() / total, 0.1),
			"fps_1_peor": snappedf(peores.size() / suma, 0.1),
			"triangulos": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			"dibujos": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"video_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1),
		}
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(carpeta.path_join(vista[0] + ".png"))
	var archivo := FileAccess.open(carpeta.path_join("medicion.json"), FileAccess.WRITE)
	archivo.store_string(JSON.stringify(resultados, "  ", false))
	archivo.close()
	print(JSON.stringify(resultados, "  ", false))
	get_tree().quit()

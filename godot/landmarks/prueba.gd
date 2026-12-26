extends Node3D
## Un lugar icónico dentro de la ciudad, para verlo y medirlo:
##   godot --path godot res://landmarks/prueba.tscn -- --medir=CARPETA
## Con --salida=CARPETA usa otros bloques; con --sin-lugar mide solo la ciudad.

const Cargador := preload("res://bloques/cargador.gd")
const Ambiente := preload("res://ambiente/ambiente.gd")
const Camara := preload("res://visor/camara.gd")
const Contrato := preload("res://visor/contrato.gd")
const Materiales := preload("res://materiales/materiales.gd")
const Lugares := preload("res://landmarks/lugares.gd")
const Catedral := preload("res://landmarks/catedral.gd")

## Nombre, ojos y punto al que mira, en ejes del edificio.
const VISTAS := [
	["frente", Vector3(6, 2.5, 34), Vector3(10.5, 13, 0)],
	["esquina", Vector3(48, 3, 30), Vector3(19, 12, -6)],
	["portico", Vector3(5, 1.6, 13), Vector3(11, 7, 0)],
	["portada", Vector3(36, 2, 7), Vector3(25, 6, -9)],
	["campanas", Vector3(30, 26, 14), Vector3(17.7, 26, -3)],
	["aerea", Vector3(75, 48, 60), Vector3(15, 6, -20)],
	["lejos", Vector3(130, 70, 190), Vector3(10, 10, -20)],
]

var _camara := Camara.new()
var _cargador := Cargador.new()
var _lugar := Transform3D.IDENTITY


func _ready() -> void:
	var opciones := {}
	for a in OS.get_cmdline_user_args():
		opciones[a.get_slice("=", 0)] = a.get_slice("=", 1)
	add_child(Ambiente.new())
	add_child(_camara)
	_cargador.materiales = Materiales.todos()
	_cargador.salida = opciones.get("--salida", "")
	if not opciones.has("--sin-lugar"):
		var lugares := Lugares.new()
		lugares.materiales = _cargador.materiales
		add_child(lugares)
	_lugar = Transform3D(Basis(Vector3.UP, Catedral.ROTACION_Y), Contrato.a_local(Catedral.ESTE, Catedral.NORTE, Catedral.ALTURA))
	_mirar(VISTAS[1])
	add_child(_cargador)
	if opciones.has("--medir"):
		_medir(opciones["--medir"])


func _mirar(vista: Array) -> void:
	_camara.colocar(_lugar * (vista[1] as Vector3), _lugar * (vista[2] as Vector3))


func _medir(carpeta: String) -> void:
	_camara.con_control = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(carpeta)
	var inicio := Time.get_ticks_msec()
	while Time.get_ticks_msec() - inicio < 60000:
		await get_tree().process_frame
		var p: Dictionary = _cargador.progreso()
		if p.lejos + p.fallidos >= p.total and p.cerca > 0:
			break
	for vista: Array in VISTAS:
		_mirar(vista)
		await get_tree().create_timer(1.5).timeout
		var cuadros := 0
		var desde := Time.get_ticks_usec()
		while Time.get_ticks_usec() - desde < 2000000:
			await get_tree().process_frame
			cuadros += 1
		print("%s %.1f FPS, %d triángulos" % [vista[0], cuadros * 1e6 / (Time.get_ticks_usec() - desde),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		# macOS no dibuja una ventana tapada: se fuerza el cuadro para no esperar siempre.
		if not DisplayServer.window_can_draw():
			print("  ventana tapada: esos FPS no cuentan")
		RenderingServer.force_draw()
		get_viewport().get_texture().get_image().save_png(carpeta.path_join(vista[0] + ".png"))
	get_tree().quit()

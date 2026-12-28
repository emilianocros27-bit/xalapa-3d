extends Node3D
## Un lugar icónico dentro de la ciudad, para verlo y medirlo:
##   godot --path godot res://landmarks/prueba.tscn -- --medir=CARPETA
## Con --lugar=NOMBRE elige cuál; con --salida=CARPETA usa otros bloques; con --sin-lugar mide solo la ciudad.

const Cargador := preload("res://bloques/cargador.gd")
const Ambiente := preload("res://ambiente/ambiente.gd")
const Camara := preload("res://visor/camara.gd")
const Contrato := preload("res://visor/contrato.gd")
const Materiales := preload("res://materiales/materiales.gd")
const Lugares := preload("res://landmarks/lugares.gd")

## Por lugar: nombre, ojos y punto al que mira, en ejes del edificio.
const VISTAS := {
	"catedral": [
		["frente", Vector3(6, 2.5, 21), Vector3(10.5, 13, 0)],
		["esquina", Vector3(46, 3, 20), Vector3(19, 12, -6)],
		["portico", Vector3(5, 1.6, 13), Vector3(11, 7, 0)],
		["portada", Vector3(36, 2, 7), Vector3(25, 6, -9)],
		["campanas", Vector3(30, 26, 14), Vector3(17.7, 26, -3)],
		["aerea", Vector3(75, 48, 60), Vector3(15, 6, -20)],
		["lejos", Vector3(130, 70, 190), Vector3(10, 10, -20)],
	],
	"parque_juarez": [
		["mirador", Vector3(-4, 8, 14), Vector3(-14, 6.5, 50)],
		["desde_abajo", Vector3(14, 1.5, 46), Vector3(-6, 3.5, 20)],
		["escalinata", Vector3(79, -2.2, 33), Vector3(64, 0, 9)],
		["quetzalcoatl", Vector3(37.5, 1.4, 27), Vector3(47, 1.2, 18)],
		["serpiente", Vector3(50, 4.2, 34), Vector3(53, 0.6, 18)],
		["fuente", Vector3(74, 7.4, -57), Vector3(66, 6, -64)],
		["monumento", Vector3(39, 7.3, -52), Vector3(47, 7.3, -59)],
		["aerea", Vector3(75, 45, 75), Vector3(15, 0, -15)],
	],
	"pinacoteca_diego_rivera": [
		["entrada", Vector3(5.6, 1.6, 8.5), Vector3(5.1, 3.1, -1.5)],
		["letrero", Vector3(5.9, 1.7, 1.8), Vector3(7.0, 2.8, -2.6)],
		["sala", Vector3(1.9, 1.7, -5.0), Vector3(5.4, 2.4, -14.0)],
		["mezzanine", Vector3(7.6, 4.6, -17.5), Vector3(4.0, 2.2, -8.0)],
		["calle", Vector3(-4, 3.2, 17), Vector3(5.5, 3.2, -2)],
		["aerea", Vector3(-20, 15, 17), Vector3(4, 2.5, -7)],
	],
	"centro_recreativo": [
		["esquina", Vector3(33, 0.8, 8.5), Vector3(25, 1.7, 0)],
		["portada", Vector3(27.6, 0.9, 6.5), Vector3(27.0, 1.3, 0)],
		["zaguan", Vector3(27.2, 1.2, -1.2), Vector3(26.8, 1.4, -9)],
		["corredor", Vector3(16.9, 1.6, -9.0), Vector3(8, 1.7, -18)],
		["patio", Vector3(14.6, 1.5, -20.1), Vector3(8.5, 1.4, -13)],
		["sala", Vector3(30, 1.6, -21), Vector3(18, 1.8, -12)],
		["aerea", Vector3(27, 17, 9), Vector3(13.5, 1, -11)],
	],
	"colegio_preparatorio": [
		["fachada", Vector3(39, 1.9, 4.6), Vector3(24, 3.4, -1)],
		["portada", Vector3(28.6, 1.6, 4.8), Vector3(23.9, 3.9, 0)],
		["patio", Vector3(33.5, 1.7, -36.5), Vector3(20, -0.6, -14)],
		["corredor", Vector3(11.4, 1.6, -36), Vector3(16, 0.8, -12)],
		["escalera", Vector3(24.4, -1.8, -27), Vector3(24.4, 0.3, -11)],
		["planta_alta", Vector3(34.8, 5.6, -10), Vector3(16, 1.5, -34)],
		["aerea", Vector3(38, 25, 6), Vector3(23, 0, -24)],
	],
	"colegio_de_veracruz": [
		["fachada", Vector3(11.2, 1.7, 7.6), Vector3(6.2, 3.7, 0)],
		["puerta", Vector3(12.9, 1.5, 3.6), Vector3(9.6, 3.3, 0)],
		["ventana", Vector3(5.6, 2.0, 3.4), Vector3(4.5, 3.4, 0)],
		["pretil", Vector3(14.5, 8.2, 5.5), Vector3(9.5, 6.4, 0)],
		["calle", Vector3(-7, 2.4, 5.6), Vector3(6, 3.6, 0)],
		["aerea", Vector3(20, 18, 16), Vector3(6.4, 3, -5)],
	],
	"el_beaterio": [
		["calle", Vector3(29.5, 1.7, 8.5), Vector3(14, 4.6, 0)],
		["portada", Vector3(22.5, 1.5, 7.5), Vector3(22.5, 4.4, 0)],
		["lateral", Vector3(9.5, 1.2, 6.5), Vector3(9.3, 4.6, 0)],
		["campanarios", Vector3(16.5, 1.6, 10.5), Vector3(22.8, 11.5, -1)],
		["detalle", Vector3(16.8, 1.6, 4.2), Vector3(14.2, 5.6, 0)],
		["aerea", Vector3(4, 24, 22), Vector3(17, 6, -6)],
	],
	"escuela_rebsamen": [
		["calle", Vector3(-15, 1.5, 6.2), Vector3(1, 3.6, 0)],
		["frente", Vector3(3.6, 0.5, 6.6), Vector3(3, 3.6, 0)],
		["escalinata", Vector3(-1.6, 0.5, 4.0), Vector3(3.6, 2.6, -6)],
		["portico", Vector3(8.0, 1.6, -1.6), Vector3(1.2, 2.4, -6.5)],
		["patio", Vector3(9.5, 1.6, -25.0), Vector3(-1, 3.2, -10)],
		["aerea", Vector3(-14, 27, 24), Vector3(2, 1, -18)],
	],
	"comision_geografica": [
		["esquina", Vector3(0.6, 1.7, 13.5), Vector3(0, 5.2, 0)],
		["puerta", Vector3(-2.6, 1.6, 5.6), Vector3(0.5, 3.0, 0)],
		["lucio", Vector3(-7.4, 1.5, 2.2), Vector3(-20, 3.6, -14.5)],
		["norte", Vector3(11.5, 2.0, 1.5), Vector3(17, 4.4, -14)],
		["remate", Vector3(1.5, 9.5, 9.0), Vector3(0, 9.4, 0)],
		["aerea", Vector3(6, 34, 34), Vector3(0, 1, -26)],
	],
	"palacio_episcopal": [
		["esquina", Vector3(-7.4, 1.6, 5.2), Vector3(2.2, 4.9, -1.2)],
		["juarez", Vector3(3.5, 1.4, 3.4), Vector3(16, 4.2, -0.6)],
		["puerta", Vector3(16.4, 1.0, 3.6), Vector3(19.4, 2.7, 0)],
		["revolucion", Vector3(-5.0, 1.8, 2.5), Vector3(0, 4.6, -10)],
		["pretil", Vector3(-5.5, 9.0, 6.5), Vector3(2.5, 8.6, -1.5)],
		["aerea", Vector3(-16, 32, 30), Vector3(13, 1, -10)],
	],
	"xallitic": [
		["lavaderos", Vector3(-1.6, 1.7, 10.6), Vector3(11, 1.7, -2.5)],
		["cruz", Vector3(10.5, 1.7, 4.4), Vector3(-6, 3.4, 8.4)],
		["puente", Vector3(-6.5, 5.4, 10.5), Vector3(-24, 5.6, 9.5)],
		["andador", Vector3(-1.0, 4.4, 17.4), Vector3(12, 0.8, 11.0)],
		["piletas", Vector3(3.4, 1.7, -0.9), Vector3(13, 0.6, -3.6)],
		["aerea", Vector3(22, 27, 34), Vector3(-7, 1, 2)],
	],
	"escalinata_xallitic": [
		["pie", Vector3(-1.8, 1.4, 7.2), Vector3(-0.2, 4.6, -20)],
		["desde_el_puente", Vector3(-3.5, 8.2, 20), Vector3(3.5, 3.4, -10)],
		["amarillo", Vector3(4.5, 1.2, 14), Vector3(11, 4.2, 0)],
		["subida", Vector3(-2.3, 6.1, -27.0), Vector3(0.2, 9.4, -48)],
		["bajada", Vector3(2.2, 15.5, -66), Vector3(-0.5, 5, -25)],
		["aerea", Vector3(-12, 40, 38), Vector3(8, 6, -22)],
	],
	"asilo_sayago": [
		["frente", Vector3(0.6, 1.8, 8.3), Vector3(0.2, 4.2, 0)],
		["subida", Vector3(12.5, 0.6, 8.6), Vector3(-2.5, 4.3, -0.5)],
		["portada", Vector3(-2.6, 2.1, 5.4), Vector3(0.6, 3.0, 0)],
		["balcon", Vector3(5.2, 5.9, 5.0), Vector3(-1.5, 6.2, 0)],
		["bajada", Vector3(-17, 2.7, 8.0), Vector3(4, 3.6, 1.0)],
		["aerea", Vector3(18, 26, 30), Vector3(-4, 1, -10)],
	],
	"parque_los_berros": [
		["kiosco", Vector3(1.5, 1.7, 11.5), Vector3(0, 3.4, 0)],
		["puerta", Vector3(8.5, 1.7, 7.5), Vector3(0, 3.0, 0)],
		["techo", Vector3(-1.6, 1.6, 6.2), Vector3(0.4, 5.6, 0)],
		["hidalgo", Vector3(4.6, 4.3, 115.5), Vector3(6.0, 6.7, 107)],
		["estatua", Vector3(4.4, 5.6, 111.6), Vector3(6.1, 8.9, 107)],
		["aerea", Vector3(9, 11, 12.5), Vector3(-1.5, 2, -2)],
	],
	"museo_antropologia": [
		["plaza", Vector3(8, 1.7, 44), Vector3(8, 3, 0)],
		["entrada", Vector3(-9, 1.7, 11), Vector3(12, 3.2, 0)],
		["letrero", Vector3(18, 1.6, 9), Vector3(22, 3, 0)],
		["salas", Vector3(22, 6, -48), Vector3(-10, -2, -110)],
		["aerea", Vector3(90, 55, 45), Vector3(-10, -5, -90)],
	],
	"teatro_del_estado": [
		["frente", Vector3(6, 2, 34), Vector3(6, 7, 0)],
		["entrada", Vector3(-14, 1.8, 14), Vector3(10, 6, 0)],
		["estatua", Vector3(1, 1.8, 19), Vector3(6, 7, 0)],
		["esquina", Vector3(52, 6, 26), Vector3(10, 8, -20)],
		["aerea", Vector3(70, 50, 60), Vector3(0, 2, -30)],
	],
	"palacio_gobierno": [
		["frente", Vector3(44, 5, 34), Vector3(44.5, 8, 0)],
		["esquina", Vector3(98, 3, 20), Vector3(60, 7, 0)],
		["arcos", Vector3(30, 1.8, 11), Vector3(42, 5, 0)],
		["portal", Vector3(14, 1.7, -2.2), Vector3(60, 2.5, -2.4)],
		["remate", Vector3(50, 15, 16), Vector3(44.5, 14, 0)],
		["aerea", Vector3(110, 50, 60), Vector3(40, 0, -30)],
	],
	"estadio_xalapeno": [
		["grada", Vector3(-47, 9.6, 58), Vector3(10, 3, 0)],
		["bajo_techo", Vector3(-12, 9.3, 84), Vector3(40, 7, 66)],
		["cancha", Vector3(-18, 1.7, -14), Vector3(30, 7, 60)],
		["columnata", Vector3(-46, 3, -48), Vector3(-90, 4, -92)],
		["calle", Vector3(28, 8.6, 118), Vector3(-10, 9.5, 88)],
		["aerea", Vector3(70, 75, 150), Vector3(0, 0, 0)],
	],
	"tlaqna": [
		["acceso", Vector3(-20, 0, 36), Vector3(4, 5, 0)],
		["frente", Vector3(20, 0, 46), Vector3(0, 8, -20)],
		["terraza", Vector3(-20, 1.7, 9), Vector3(20, 3, -4)],
		["norte", Vector3(-66, 3, 26), Vector3(-20, 5, -30)],
		["letras", Vector3(-15, -1.5, 32), Vector3(-10, 1, 10)],
		["aerea", Vector3(-75, 42, 65), Vector3(0, 2, -30)],
	],
	"casa_del_lago": [
		["patio", Vector3(-2, 1.7, 13), Vector3(9, 4.2, -10)],
		["lago", Vector3(2, 2.5, 48), Vector3(1, 4.5, 0)],
		["entrada", Vector3(-36, 7.2, 5.5), Vector3(-25, 7.6, -3.5)],
		["escalera", Vector3(-15, 1.7, 9), Vector3(-26, 5, -1)],
		["foro", Vector3(3, 1.7, -2), Vector3(14, 5, -15)],
		["aerea", Vector3(-45, 38, 50), Vector3(0, 4, -15)],
	],
	"mercado_jauregui": [
		["esquina", Vector3(97.5, 2.2, 10), Vector3(86, 5, -4)],
		["letrero", Vector3(-5, 4.9, -9), Vector3(1, 4.5, -14)],
		["revolucion", Vector3(-9, 6.5, -46), Vector3(-1.5, 6.5, -28)],
		["entrada", Vector3(95.5, 1.9, -8), Vector3(89, 1.9, -15)],
		["lucio", Vector3(96, 3.2, -26), Vector3(91.5, 5, -45)],
		["aerea", Vector3(140, 45, 50), Vector3(45, 3, -25)],
	],
	"rectoria_uv": [
		["pasillo", Vector3(9.5, -0.4, 12), Vector3(-3, 6, -10)],
		["plaza", Vector3(-15, 2.5, -56), Vector3(-6, 7, -28)],
		["estela", Vector3(87, -11.2, 41), Vector3(77, -8, 18)],
		["escalinata", Vector3(80, -7.4, 13), Vector3(60, -2, 7)],
		["pergola", Vector3(-12, 2.1, -20), Vector3(0, 9, 3)],
		["aerea", Vector3(75, 38, 70), Vector3(8, 2, 0)],
	],
	"usbi_uv": [
		["frente", Vector3(54, -0.4, -40), Vector3(18, 7.0, -20)],
		["acceso", Vector3(43.5, 0.9, -34), Vector3(25, 3.2, -25)],
		["aerea", Vector3(70, 36, -62), Vector3(0, 6, 0)],
		["ala_sur", Vector3(42, 3, 26), Vector3(12, 6, 12)],
		["atras", Vector3(-72, 6, 36), Vector3(-20, 7, 8)],
	],
	"museo_interactivo": [
		["frente", Vector3(-3, 3.8, 41), Vector3(-1.5, 6.3, 0)],
		["entrada", Vector3(2.5, 5.0, 19), Vector3(0, 6.2, 0)],
		["aerea", Vector3(30, 44, 112), Vector3(-10, 6, 0)],
		["planetario", Vector3(-26, 4.0, 47), Vector3(-46, 4, 25)],
		["avion", Vector3(-31, 3.4, 20), Vector3(-22, 4.2, 4)],
		["atras", Vector3(60, 32, -120), Vector3(0, 6, -40)],
	],
	"iglesia_san_jose": [
		["frente", Vector3(9, -1, 34), Vector3(8, 5, 0)],
		["esquina", Vector3(32, -2, 30), Vector3(10, 6, -4)],
		["portada", Vector3(13, 1.7, 9), Vector3(7.5, 7.5, 0)],
		["torre", Vector3(-9, 14, 14), Vector3(3, 14, -3)],
		["aerea", Vector3(40, 30, 40), Vector3(6, 3, -10)],
	],
	"iglesia_el_calvario": [
		["esquina", Vector3(27, 0.8, 26), Vector3(9, 8, 0)],
		["frente", Vector3(6, 1, 23), Vector3(7, 7.5, 0)],
		["portada", Vector3(8, 1.7, 13), Vector3(9.3, 7, 0)],
		["torres", Vector3(6, 14, 16), Vector3(10, 14, -4)],
		["aerea", Vector3(48, 34, 42), Vector3(5, 3, -10)],
		["atras", Vector3(40, 24, -50), Vector3(8, 5, -14)],
	],
	"palacio_municipal": [
		["frente", Vector3(25, 4, 34), Vector3(25, 7.5, 0)],
		["esquina", Vector3(-12, 2.5, 22), Vector3(20, 7, 0)],
		["arcos", Vector3(14, 1.8, 9), Vector3(24, 6, 0)],
		["portal", Vector3(4, 1.7, -2.0), Vector3(40, 2.4, -2.4)],
		["aerea", Vector3(-20, 45, 55), Vector3(25, 2, -15)],
	],
}

var _camara := Camara.new()
var _cargador := Cargador.new()
var _lugar := Transform3D.IDENTITY
var _vistas := []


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
	var nombre: String = opciones.get("--lugar", "catedral")
	var guion: GDScript = Lugares.LUGARES[nombre]
	_lugar = Transform3D(Basis(Vector3.UP, guion.ROTACION_Y), Contrato.a_local(guion.ESTE, guion.NORTE, guion.ALTURA))
	_vistas = VISTAS[nombre]
	_mirar(_vistas[1])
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
	for vista: Array in _vistas:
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

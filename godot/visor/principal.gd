extends Node3D
## Escena principal: une ambiente, ciudad y cámara, y muestra los FPS.
## Abre la ciudad de `salida/`. Si no se ha generado, usa el bloque inventado.
##
## Para capturas y rendimiento:
##   godot --path godot -- --medir=CARPETA
## Para abrir el bloque inventado aunque haya ciudad:
##   godot --path godot -- --bloque-prueba
## Para empezar con lluvia, de 0 a 1:
##   godot --path godot -- --lluvia=1

const Medicion := preload("res://visor/medicion.gd")
const BloquePrueba := preload("res://visor/bloque_prueba/bloque_prueba.gd")
const Cargador := preload("res://bloques/cargador.gd")
const Lugares := preload("res://landmarks/lugares.gd")
const Naturaleza := preload("res://naturaleza/naturaleza.gd")
const Materiales := preload("res://materiales/materiales.gd")
const Viajes := preload("res://visor/viajes.gd")
const Lluvia := preload("res://efectos/lluvia.gd")

const AYUDA := """WASD mover   Ratón mirar   Shift rápido
E / Q subir y bajar (volando)   Espacio saltar (caminando)
F volar o caminar   N / B lugar siguiente o anterior
L lluvia   H ocultar ayuda   Esc soltar ratón"""

## Carpeta con la ciudad generada. Vacía: siempre el bloque inventado.
var salida := ProjectSettings.globalize_path("res://").path_join("../salida").simplify_path()

## Ciudad o bloque inventado; el que se haya abierto.
var _cargador: Cargador
var _bloque: BloquePrueba
var _naturaleza: Naturaleza
var _lluvia: Lluvia

@onready var _ambiente := $Ambiente
@onready var _camara := $Camara

var _texto: Label
var _con_ayuda := true
var _parada := -1
var _lugar := ""


func _ready() -> void:
	_crear_texto()
	if "--bloque-prueba" not in OS.get_cmdline_user_args() \
			and FileAccess.file_exists(salida.path_join("bloques/indice.json")):
		_abrir_ciudad()
	else:
		_abrir_bloque()
	_lluvia = Lluvia.new()
	_lluvia.name = "Lluvia"
	_lluvia.ambiente = _ambiente
	_lluvia.naturaleza = _naturaleza
	add_child(_lluvia)
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--lluvia="):
			_lluvia.objetivo = clampf(argumento.trim_prefix("--lluvia=").to_float(), 0.0, 1.0)
			_lluvia.poner(_lluvia.objetivo)
		if argumento.begins_with("--medir="):
			_texto.hide()
			var medicion := Medicion.new()
			medicion.carpeta = argumento.trim_prefix("--medir=")
			medicion.sobre_suelo = sobre_suelo
			medicion.cargador = _cargador
			medicion.camara = _camara
			medicion.naturaleza = _naturaleza
			add_child(medicion)


func _abrir_ciudad() -> void:
	_cargador = Cargador.new()
	_cargador.name = "Ciudad"
	_cargador.salida = salida
	_cargador.materiales = Materiales.todos()
	_camara.colocar(sobre_suelo(-200.0, -5.0, 38.0), sobre_suelo(-60.0, -20.0, 0.0))
	add_child(_cargador)
	var lugares := Lugares.new()
	lugares.name = "Lugares"
	lugares.materiales = _cargador.materiales
	add_child(lugares)
	_naturaleza = Naturaleza.new()
	_naturaleza.name = "Naturaleza"
	_naturaleza.salida = salida
	add_child(_naturaleza)
	_ambiente.seguir_relieve(salida.path_join("terreno"))


func _abrir_bloque() -> void:
	_bloque = BloquePrueba.new()
	_bloque.name = "BloquePrueba"
	add_child(_bloque)
	_camara.colocar(sobre_suelo(212.0, -262.0, 1.7), sobre_suelo(212.0, -150.0, 6.0))


## Punto a `sobre` metros del suelo, en coordenadas del contrato.
func sobre_suelo(x: float, z: float, sobre: float) -> Vector3:
	if _bloque:
		return _bloque.sobre_suelo(x, z, sobre)
	var suelo := _cargador.altura_suelo(x, z)
	return Vector3(x, (0.0 if is_nan(suelo) else suelo) + sobre, z)


func _process(_delta: float) -> void:
	var modo := "Volando" if _camara.volando else "Caminando"
	_texto.text = "%d FPS   %s   %s   %s" % [Engine.get_frames_per_second(), modo, Lluvia.nombre(_lluvia.objetivo), _lugar]
	if _con_ayuda:
		_texto.text += "\n" + AYUDA


func _unhandled_key_input(evento: InputEvent) -> void:
	if not evento.pressed or evento.echo:
		return
	match evento.physical_keycode:
		KEY_H:
			_con_ayuda = not _con_ayuda
		KEY_L:
			_lluvia.siguiente()
		KEY_N:
			viajar(_parada + 1)
		KEY_B:
			viajar(maxi(_parada, 0) - 1)


## Lleva la cámara a un lugar icónico. Después del último sigue el primero.
func viajar(n: int) -> void:
	if not _cargador:
		return
	_parada = posmod(n, Viajes.total())
	var destino := Viajes.parada(_parada)
	_lugar = destino[0]
	var ojos: Vector3 = destino[1]
	ojos.y = maxf(ojos.y, sobre_suelo(ojos.x, ojos.z, _camara.OJOS).y)
	_camara.colocar(ojos, destino[2])


func _crear_texto() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	_texto = Label.new()
	_texto.position = Vector2(24, 18)
	_texto.add_theme_font_size_override("font_size", 20)
	_texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_texto.add_theme_constant_override("outline_size", 6)
	capa.add_child(_texto)

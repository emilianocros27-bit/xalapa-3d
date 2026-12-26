extends Node3D
## Escena principal: une ambiente, bloque de prueba y cámara, y muestra los FPS.
##
## Para capturas y rendimiento:
##   godot --path godot -- --medir=CARPETA

const Medicion := preload("res://visor/medicion.gd")

const AYUDA := """WASD mover   Ratón mirar   Shift rápido
E / Q subir y bajar (volando)   Espacio saltar (caminando)
F volar o caminar   H ocultar ayuda   Esc soltar ratón"""

@onready var _bloque := $BloquePrueba
@onready var _camara := $Camara

var _texto: Label
var _con_ayuda := true


func _ready() -> void:
	_camara.colocar(_bloque.sobre_suelo(212.0, -262.0, 1.7), _bloque.sobre_suelo(212.0, -150.0, 6.0))
	_crear_texto()
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--medir="):
			_texto.hide()
			var medicion := Medicion.new()
			medicion.carpeta = argumento.trim_prefix("--medir=")
			medicion.bloque = _bloque
			medicion.camara = _camara
			add_child(medicion)


func _process(_delta: float) -> void:
	var modo := "Volando" if _camara.volando else "Caminando"
	_texto.text = "%d FPS   %s" % [Engine.get_frames_per_second(), modo]
	if _con_ayuda:
		_texto.text += "\n" + AYUDA


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.pressed and not evento.echo and evento.physical_keycode == KEY_H:
		_con_ayuda = not _con_ayuda


func _crear_texto() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	_texto = Label.new()
	_texto.position = Vector2(24, 18)
	_texto.add_theme_font_size_override("font_size", 20)
	_texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_texto.add_theme_constant_override("outline_size", 6)
	capa.add_child(_texto)

extends SceneTree
## Pruebas de los materiales, sin ventana:
##   godot --headless --path godot --script res://materiales/pruebas.gd

const Obra := preload("res://landmarks/comun.gd")
const Materiales := preload("res://materiales/materiales.gd")
## Los nombres que promete CONTRATO.md.
const CONTRATO := ["terreno", "edificios", "asfalto", "concreto", "adoquin", "escalones", "andador",
	"banqueta", "guarnicion", "pintura_blanca", "pintura_amarilla", "calle_lejana", "teja", "puente"]

var _fallas := 0


func _initialize() -> void:
	var m := Materiales.todos()
	for nombre: String in CONTRATO:
		_revisar(m.has(nombre), "existe '%s'" % nombre)
	for nombre: String in Obra.COLORES:
		_revisar(m.has(nombre), "existe '%s' de los lugares icónicos" % nombre)
	_revisar(m.size() == CONTRATO.size() + Obra.COLORES.size(), "no hay nombres que nadie use")
	var parametros := true
	var lista := Materiales.SUPERFICIES.merged(Materiales.LUGARES)
	for nombre: String in lista:
		var existen: Array = m[nombre].shader.get_shader_uniform_list().map(func(u: Dictionary) -> String: return u.name)
		for clave: String in lista[nombre][1]:
			parametros = parametros and clave in existen
	_revisar(parametros, "cada valor propio existe en su shader")
	var compilan := true
	for x: ShaderMaterial in m.values():
		# Un shader con error de compilación no publica sus parámetros.
		compilan = compilan and x.shader.get_shader_uniform_list().size() >= 3
	_revisar(compilan, "todos los shaders compilan")
	_revisar(Materiales.todos().asfalto == m.asfalto, "se comparte un solo material por nombre")
	m.erase("asfalto")
	_revisar(Materiales.todos().has("asfalto"), "cambiar la copia no afecta al original")
	Materiales.mojar(3.0)
	_revisar(Materiales.todos().banqueta.get_shader_parameter("agua") == 1.0, "mojar() se limita a 1")
	print("PRUEBAS: %s" % ("bien" if _fallas == 0 else "%d fallas" % _fallas))
	quit(mini(_fallas, 1))


func _revisar(condicion: bool, texto: String) -> void:
	print("  %s %s" % ["bien " if condicion else "FALLA", texto])
	if not condicion:
		_fallas += 1

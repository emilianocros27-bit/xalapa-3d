extends RefCounted
## Un material por superficie, con los nombres de CONTRATO.md.
##
##   cargador.materiales = Materiales.todos()
##
## Todos se mapean por posición en el mundo, así que no se corta el dibujo entre
## bloques. `mojar()` cambia cuánta agua hay en toda la ciudad.

const CARPETA := "res://materiales/"

## Nombre del contrato -> [shader, valores propios].
const SUPERFICIES := {
	"terreno": ["terreno", {}],
	"edificios": ["edificios", {}],
	"asfalto": ["asfalto", {}],
	"calle_lejana": ["asfalto", {}],
	"adoquin": ["adoquin", {}],
	"concreto": ["concreto", {"claro": Color(0.60, 0.59, 0.56), "losa": 3.0, "encharca": 1.0}],
	"banqueta": ["concreto", {"claro": Color(0.62, 0.61, 0.58), "losa": 1.25, "encharca": 0.35}],
	"andador": ["concreto", {"claro": Color(0.60, 0.54, 0.47), "losa": 0.6, "encharca": 0.5}],
	"escalones": ["concreto", {"claro": Color(0.57, 0.54, 0.49), "losa": 0.9, "encharca": 0.15}],
	"guarnicion": ["concreto", {"claro": Color(0.64, 0.63, 0.59), "losa": 2.0, "encharca": 0.0}],
	"pintura_blanca": ["pintura", {"tinta": Color(0.80, 0.80, 0.77)}],
	"pintura_amarilla": ["pintura", {"tinta": Color(0.80, 0.56, 0.12)}],
}

static var _hechos := {}


static func todos() -> Dictionary:
	if _hechos.is_empty():
		var ruido := _textura(31, 0.02, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
		var celdas := _textura(32, 0.03, FastNoiseLite.TYPE_CELLULAR)
		for nombre: String in SUPERFICIES:
			var m := ShaderMaterial.new()
			m.resource_name = nombre
			m.shader = load(CARPETA + SUPERFICIES[nombre][0] + ".gdshader")
			m.set_shader_parameter("ruido", ruido)
			m.set_shader_parameter("celdas", celdas)
			for clave: String in SUPERFICIES[nombre][1]:
				m.set_shader_parameter(clave, SUPERFICIES[nombre][1][clave])
			_hechos[nombre] = m
	return _hechos.duplicate()


## 0 es seco, 0.5 una mañana húmeda y 1 recién llovido.
static func mojar(agua: float) -> void:
	for m: ShaderMaterial in todos().values():
		m.set_shader_parameter("agua", clampf(agua, 0.0, 1.0))


static func _textura(semilla: int, frecuencia: float, tipo: FastNoiseLite.NoiseType) -> ImageTexture:
	var r := FastNoiseLite.new()
	r.seed = semilla
	r.frequency = frecuencia
	r.noise_type = tipo
	r.fractal_octaves = 5
	if tipo == FastNoiseLite.TYPE_CELLULAR:
		r.fractal_type = FastNoiseLite.FRACTAL_NONE
		r.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var imagen := r.get_seamless_image(512, 512)
	imagen.generate_mipmaps()
	return ImageTexture.create_from_image(imagen)

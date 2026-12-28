extends RefCounted
## Un material por superficie, con los nombres de CONTRATO.md, y los que usan
## los lugares icónicos de `godot/landmarks/`.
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
	"teja": ["obra", {"usa_uv": true, "color": Color("74483a"), "rugoso": 0.92, "variacion": 0.32, "musgo": 0.45,
		"pieza": Vector2(0.24, 0.38), "junta": 0.008, "hundido": 0.015, "curva": 0.04}],
	"puente": ["concreto", {"claro": Color(0.55, 0.54, 0.51), "losa": 4.0, "encharca": 0.2}],
	"pintura_blanca": ["pintura", {"tinta": Color(0.80, 0.80, 0.77)}],
	"pintura_amarilla": ["pintura", {"tinta": Color(0.80, 0.56, 0.12)}],
}

## Los de `godot/landmarks/comun.gd`, con sus mismos colores. También los usan las
## piezas repetidas de `godot/bloques/piezas.gd`.
const LUGARES := {
	"muro_crema": ["obra", {"color": Color("c2a25f"), "variacion": 0.10, "escurrido": 0.32, "musgo": 0.15}],
	"muro_verde": ["obra", {"color": Color("7d8267"), "variacion": 0.10, "escurrido": 0.30, "musgo": 0.15}],
	"placa_concreto": ["obra", {"color": Color("8f8d86"), "grano": 0.003, "variacion": 0.09, "escurrido": 0.4, "musgo": 0.12, "pieza": Vector2(1.7, 0.85), "junta": 0.006, "hundido": 0.002}],
	"muro_durazno": ["obra", {"color": Color("c49c7c"), "variacion": 0.10, "escurrido": 0.28, "musgo": 0.18}],
	"muro_naranja": ["obra", {"color": Color("ab5a30"), "variacion": 0.10, "escurrido": 0.25, "musgo": 0.12}],
	"muro_ambar": ["obra", {"color": Color("b58c60"), "variacion": 0.10, "escurrido": 0.2, "musgo": 0.12}],
	"moldura_ladrillo": ["obra", {"color": Color("96584e"), "variacion": 0.12, "escurrido": 0.2, "musgo": 0.12}],
	"muro_coral": ["obra", {"color": Color("b5635e"), "variacion": 0.12, "escurrido": 0.22, "musgo": 0.1}],
	"muro_carmin": ["obra", {"color": Color("963f3b"), "variacion": 0.14, "escurrido": 0.2, "musgo": 0.18}],
	"hoja_maceta": ["obra", {"color": Color("2f4a1e"), "rugoso": 0.55, "grano": 0.0003, "variacion": 0.3}],
	"hierro_verde": ["obra", {"color": Color("26352f"), "rugoso": 0.5, "grano": 0.0003, "variacion": 0.12, "escurrido": 0.15}],
	"tablero_verde": ["obra", {"color": Color("56807a"), "variacion": 0.1, "escurrido": 0.2, "musgo": 0.1}],
	"caoba": ["obra", {"color": Color("54290f"), "rugoso": 0.5, "grano": 0.0004, "variacion": 0.12, "veta": 0.5}],
	"moldura_gris": ["obra", {"color": Color("7f8086"), "grano": 0.0008, "variacion": 0.08, "escurrido": 0.28, "musgo": 0.12}],
	"moldura_perla": ["obra", {"color": Color("a09e9e"), "grano": 0.0008, "variacion": 0.08, "escurrido": 0.28, "musgo": 0.08}],
	"muro_cal": ["obra", {"color": Color("c9c6bd"), "variacion": 0.1, "escurrido": 0.35, "musgo": 0.18}],
	"muro_almagre": ["obra", {"color": Color("6b3529"), "variacion": 0.14, "escurrido": 0.25, "musgo": 0.15}],
	"muro_limon": ["obra", {"color": Color("7a9e24"), "variacion": 0.1, "escurrido": 0.22, "musgo": 0.1}],
	"moldura_morada": ["obra", {"color": Color("4f3f6e"), "variacion": 0.1, "escurrido": 0.2, "musgo": 0.08}],
	"muro_mostaza": ["obra", {"color": Color("bd8a2c"), "variacion": 0.1, "escurrido": 0.22, "musgo": 0.1}],
	"muro_guinda": ["obra", {"color": Color("5a2233"), "variacion": 0.12, "escurrido": 0.2, "musgo": 0.08}],
	"muro_perla": ["obra", {"color": Color("9a9a96"), "variacion": 0.14, "escurrido": 0.4, "musgo": 0.2}],
	"laja": ["obra", {"color": Color("55544f"), "grano": 0.003, "variacion": 0.3, "musgo": 0.3, "pieza": Vector2(0.62, 0.48), "junta": 0.02}],
	"azulejo_azul": ["obra", {"color": Color("2c4f86"), "rugoso": 0.4, "grano": 0.0003, "variacion": 0.1}],
	"muro_arena": ["obra", {"color": Color("bfaa95"), "variacion": 0.08, "escurrido": 0.22, "musgo": 0.1}],
	"moldura_canela": ["obra", {"color": Color("6b4a3a"), "variacion": 0.12, "escurrido": 0.2, "musgo": 0.1}],
	"mosaico_verde": ["obra", {"color": Color("2f8069"), "rugoso": 0.35, "variacion": 0.2, "pieza": Vector2(0.05, 0.05), "junta": 0.003, "hundido": 0.001}],
	"moldura_blanca": ["obra", {"color": Color("c4c0b5"), "grano": 0.0008, "variacion": 0.07, "escurrido": 0.28, "musgo": 0.12}],
	"zocalo_rojo": ["obra", {"color": Color("431815"), "rugoso": 0.75, "variacion": 0.16, "escurrido": 0.2, "musgo": 0.25}],
	"cupula_roja": ["obra", {"color": Color("5c241b"), "rugoso": 0.82, "variacion": 0.2, "musgo": 0.35}],
	"azotea": ["obra", {"color": Color("5b5650"), "variacion": 0.2, "musgo": 0.4}],
	"piedra": ["obra", {"color": Color("3a3835"), "grano": 0.004, "variacion": 0.2, "musgo": 0.4,
		"pieza": Vector2(0.9, 0.45), "junta": 0.006}],
	"cantera": ["obra", {"color": Color("8a8176"), "grano": 0.003, "variacion": 0.15, "escurrido": 0.25, "musgo": 0.25,
		"pieza": Vector2(0.8, 0.4), "junta": 0.005}],
	"madera": ["obra", {"color": Color("2c1a11"), "rugoso": 0.62, "grano": 0.0004, "variacion": 0.1, "veta": 0.5,
		"pieza": Vector2(0.16, 2.4), "junta": 0.003, "hundido": 0.003}],
	"bronce": ["obra", {"color": Color("4a3b22"), "rugoso": 0.45, "metal": 0.8, "grano": 0.0003, "variacion": 0.25, "escurrido": 0.3}],
	"laton": ["obra", {"color": Color("8a6d35"), "rugoso": 0.35, "metal": 0.6, "grano": 0.0003, "variacion": 0.12}],
	"marmol": ["obra", {"color": Color("b5a78f"), "rugoso": 0.3, "grano": 0.0003, "variacion": 0.12, "pieza": Vector2(0.6, 0.6), "junta": 0.003, "hundido": 0.001}],
	"herreria": ["obra", {"color": Color("141416"), "rugoso": 0.55, "metal": 0.4, "grano": 0.0003, "variacion": 0.15}],
	"toldo_verde": ["obra", {"color": Color("0c4a3a"), "grano": 0.0003, "variacion": 0.12, "escurrido": 0.2}],
	"toldo_pizarra": ["obra", {"color": Color("3a3a3d"), "grano": 0.0003, "variacion": 0.12, "escurrido": 0.2}],
	"tela_roja": ["obra", {"color": Color("7a1512"), "grano": 0.0003, "variacion": 0.08}],
	"sombra": ["obra", {"color": Color("0d0b0a"), "grano": 0.0, "variacion": 0.0}],
	"cortina": ["obra", {"color": Color("82868a"), "rugoso": 0.5, "metal": 0.35, "grano": 0.0003, "variacion": 0.12, "escurrido": 0.35}],
	"tinaco": ["obra", {"color": Color("1b1b1d"), "rugoso": 0.6, "grano": 0.0003, "variacion": 0.2, "escurrido": 0.2}],
	"poste": ["obra", {"color": Color("77746c"), "variacion": 0.18, "escurrido": 0.35, "musgo": 0.2}],
	"cable": ["obra", {"color": Color("0c0c0d"), "rugoso": 0.8, "grano": 0.0, "variacion": 0.0}],
	"farol": ["obra", {"color": Color("ddd6bd"), "rugoso": 0.35, "grano": 0.0, "variacion": 0.05}],
	"llanta": ["obra", {"color": Color("101011"), "grano": 0.0003, "variacion": 0.1}],
	"vidrio": ["vidrio", {"color": Color("14191c")}],
}

static var _hechos := {}


static func todos() -> Dictionary:
	if _hechos.is_empty():
		var ruido := _textura(31, 0.02, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
		var celdas := _textura(32, 0.03, FastNoiseLite.TYPE_CELLULAR)
		var lista := SUPERFICIES.merged(LUGARES)
		for nombre: String in lista:
			var m := ShaderMaterial.new()
			m.resource_name = nombre
			m.shader = load(CARPETA + lista[nombre][0] + ".gdshader")
			m.set_shader_parameter("ruido", ruido)
			m.set_shader_parameter("celdas", celdas)
			for clave: String in lista[nombre][1]:
				m.set_shader_parameter(clave, lista[nombre][1][clave])
			_hechos[nombre] = m
	return _hechos.duplicate()


## 0 es seco, 0.5 una mañana húmeda y 1 recién llovido.
static func mojar(agua: float) -> void:
	for m: ShaderMaterial in todos().values():
		m.set_shader_parameter("agua", clampf(agua, 0.0, 1.0))


## Ondas de las gotas en los charcos, de 0 a 1.
static func llover(fuerza: float) -> void:
	for m: ShaderMaterial in todos().values():
		if m.shader.resource_path.get_file().get_basename() in ["asfalto", "adoquin", "concreto"]:
			m.set_shader_parameter("lluvia", clampf(fuerza, 0.0, 1.0))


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

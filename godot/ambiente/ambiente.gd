extends Node3D
## Amanecer húmedo de Xalapa: sol bajo, cielo, neblina y tono de imagen.

const ALTURA_SOL := 13.0   # grados sobre el horizonte
const RUMBO_SOL := 97.0    # grados desde el norte, hacia el este
const COLOR_SOL := Color(1.0, 0.79, 0.58)

const ENERGIA_SOL := 2.7
const COLOR_NIEBLA := Color(0.60, 0.62, 0.65)
const DENSIDAD_LEJOS := 0.00032  # a 3 km todavía se ve un tercio del color
const DENSIDAD_CERCA := 0.0012

const CIELO := preload("res://ambiente/cielo.gdshader")
const NEBLINA := preload("res://ambiente/neblina.gdshader")
## Lado mayor de la textura de relieve; la neblina no necesita más detalle.
const LADO_RELIEVE := 512
## En pantallas de más líneas que estas, la escena se dibuja más chica y se amplía.
const LINEAS_COMPLETAS := 1200
const ESCALA_GRANDE := 0.77

const FUERZA_OCLUSION := 2.4
## Metros de la cámara sobre el suelo. Desde arriba la oclusión casi no se ve y
## cuesta más de 2 ms por cuadro: se desvanece entre estas alturas y se apaga.
const OCLUSION_COMPLETA := 30.0
const SIN_OCLUSION := 45.0
## Lo que hay que bajar para prenderla otra vez, y no estar cambiando en la orilla.
const MARGEN_OCLUSION := 2.0

## Material de los bancos de neblina.
var neblina: ShaderMaterial

var _entorno: Environment
var _sol: DirectionalLight3D
var _cielo: ShaderMaterial
## Alturas reducidas de `seguir_relieve`; vacío si no hay.
var _alturas := PackedFloat32Array()
var _columnas := 0
var _zona := Rect2()


func _ready() -> void:
	_crear_sol()
	_crear_entorno()
	_crear_neblina()
	_ajustar_escala()
	get_viewport().size_changed.connect(_ajustar_escala)


func _process(_delta: float) -> void:
	var camara := get_viewport().get_camera_3d()
	if camara and _alturas:
		_ajustar_oclusion(_sobre_suelo(camara.global_position))


## Fuerza de la oclusión, de 0 a 1, a `metros` sobre el suelo.
static func fuerza_oclusion(metros: float) -> float:
	return 1.0 - smoothstep(OCLUSION_COMPLETA, SIN_OCLUSION, metros)


func _ajustar_oclusion(metros: float) -> void:
	var tope := SIN_OCLUSION if _entorno.ssao_enabled else SIN_OCLUSION - MARGEN_OCLUSION
	var prendida := metros < tope
	if prendida != _entorno.ssao_enabled:
		_entorno.ssao_enabled = prendida
	var fuerza := FUERZA_OCLUSION * fuerza_oclusion(metros)
	if prendida and not is_equal_approx(fuerza, _entorno.ssao_intensity):
		_entorno.ssao_intensity = fuerza


## Metros de `p` sobre el relieve reducido. Fuera del mapa toma la orilla.
func _sobre_suelo(p: Vector3) -> float:
	var filas := _alturas.size() / _columnas
	var c := clampi(int((p.x - _zona.position.x) / _zona.size.x * _columnas), 0, _columnas - 1)
	var f := clampi(int((p.z - _zona.position.y) / _zona.size.y * filas), 0, filas - 1)
	return p.y - _alturas[f * _columnas + c]


static func escala_3d(lineas: int) -> float:
	return ESCALA_GRANDE if lineas > LINEAS_COMPLETAS else 1.0


func _ajustar_escala() -> void:
	var vista := get_viewport()
	var escala := escala_3d(vista.size.y)
	if escala == vista.scaling_3d_scale:
		return
	vista.scaling_3d_scale = escala
	if escala == 1.0:
		vista.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	elif OS.get_name() == "macOS":
		vista.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL
	else:
		vista.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR


func _crear_sol() -> void:
	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	var h := deg_to_rad(ALTURA_SOL)
	var r := deg_to_rad(RUMBO_SOL)
	# Del suelo hacia el sol. Norte es -Z y este es +X.
	var hacia := Vector3(sin(r) * cos(h), sin(h), -cos(r) * cos(h))
	sol.basis = Basis.looking_at(-hacia)
	sol.light_color = COLOR_SOL
	sol.light_energy = ENERGIA_SOL
	# Con más, el borde suave (PCSS) se ve como una trama de puntos.
	sol.light_angular_distance = 0.15
	sol.light_volumetric_fog_energy = 0.38
	sol.shadow_enabled = true
	sol.shadow_blur = 1.2
	# Con más, la sombra se despega del objeto; con menos, salen ondas y gotas en los techos.
	sol.shadow_bias = 0.08
	sol.shadow_normal_bias = 1.6
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sol.directional_shadow_max_distance = 320.0
	sol.directional_shadow_split_1 = 0.06
	sol.directional_shadow_split_2 = 0.18
	sol.directional_shadow_split_3 = 0.45
	# Mezclar los cortes cuesta casi 3 ms en una M2 y apenas se nota.
	sol.directional_shadow_blend_splits = false
	# Con el valor normal (20 m) los edificios altos pierden su sombra de cerca.
	sol.directional_shadow_pancake_size = 200.0
	_sol = sol
	add_child(sol)


func _crear_entorno() -> void:
	var material := ShaderMaterial.new()
	material.shader = CIELO
	material.set_shader_parameter("ruido", _ruido_2d())
	_cielo = material
	var cielo := Sky.new()
	cielo.sky_material = material
	cielo.radiance_size = Sky.RADIANCE_SIZE_256

	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = cielo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.0

	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.0
	e.tonemap_white = 9.0

	e.ssao_enabled = true
	e.ssao_radius = 1.6
	e.ssao_intensity = FUERZA_OCLUSION
	e.ssao_power = 1.4
	e.ssao_light_affect = 0.12

	e.glow_enabled = true
	e.glow_intensity = 0.25
	e.glow_bloom = 0.02
	e.glow_hdr_threshold = 1.4

	# Cerca: neblina volumétrica. Lejos: niebla de profundidad con el color del cielo.
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = DENSIDAD_CERCA
	e.volumetric_fog_albedo = Color(0.93, 0.95, 0.97)
	e.volumetric_fog_anisotropy = 0.42
	e.volumetric_fog_length = 260.0
	e.volumetric_fog_detail_spread = 2.2
	e.volumetric_fog_ambient_inject = 0.55
	e.volumetric_fog_sky_affect = 0.25
	e.fog_enabled = true
	e.fog_light_color = COLOR_NIEBLA
	e.fog_density = DENSIDAD_LEJOS
	e.fog_aerial_perspective = 0.6
	e.fog_sky_affect = 0.0
	e.fog_sun_scatter = 0.0

	var mundo := WorldEnvironment.new()
	mundo.environment = e
	_entorno = e
	add_child(mundo)


## 0 es el amanecer de siempre y 1 un cielo cerrado de lluvia.
func nublar(cuanto: float) -> void:
	_cielo.set_shader_parameter("nublado", cuanto)
	_sol.light_energy = lerpf(ENERGIA_SOL, 0.04, cuanto)  # sin sombras marcadas
	_sol.light_color = COLOR_SOL.lerp(Color(0.86, 0.90, 0.95), cuanto)
	_entorno.fog_light_color = COLOR_NIEBLA.lerp(Color(0.40, 0.43, 0.46), cuanto)
	_entorno.fog_density = lerpf(DENSIDAD_LEJOS, 0.0010, cuanto)
	_entorno.volumetric_fog_density = lerpf(DENSIDAD_CERCA, 0.0022, cuanto)


func _crear_neblina() -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = 7
	ruido.frequency = 0.045
	ruido.fractal_octaves = 3
	var textura := ImageTexture3D.new()
	textura.create(Image.FORMAT_L8, 48, 48, 48, false, ruido.get_seamless_image_3d(48, 48, 48))
	var material := ShaderMaterial.new()
	material.shader = NEBLINA
	material.set_shader_parameter("ruido", textura)
	neblina = material
	var volumen := FogVolume.new()
	volumen.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	volumen.material = material
	add_child(volumen)


## Asienta la neblina sobre las alturas de `salida/terreno/`, según CONTRATO.md.
## Devuelve falso si no existen; entonces se queda el plano inclinado.
func seguir_relieve(carpeta: String) -> bool:
	var ruta := carpeta.path_join("alturas.json")
	var archivo := FileAccess.open(carpeta.path_join("alturas.f32"), FileAccess.READ)
	if not archivo or not FileAccess.file_exists(ruta):
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if not d is Dictionary or archivo.get_length() != int(d.ancho) * int(d.alto) * 4:
		push_error("alturas.json no corresponde con alturas.f32 en %s" % carpeta)
		return false
	var ancho := int(d.ancho)
	var salto := ceili(maxf(ancho, d.alto) / LADO_RELIEVE)
	var columnas := ceili(float(ancho) / salto)
	var filas := ceili(float(d.alto) / salto)
	var valores := PackedFloat32Array()
	valores.resize(columnas * filas)
	for f in filas:
		archivo.seek(4 * f * salto * ancho)
		var fila := archivo.get_buffer(4 * ancho).to_float32_array()
		for c in columnas:
			valores[f * columnas + c] = fila[c * salto]
	var imagen := Image.create_from_data(columnas, filas, false, Image.FORMAT_RF, valores.to_byte_array())
	imagen.convert(Image.FORMAT_RH)
	var paso: float = d.paso * salto
	neblina.set_shader_parameter("relieve", ImageTexture.create_from_image(imagen))
	# Las muestras están en el centro de cada pixel.
	_zona = Rect2(d.x0 - paso / 2.0, d.z0 - paso / 2.0, columnas * paso, filas * paso)
	neblina.set_shader_parameter("zona", Vector4(_zona.position.x, _zona.position.y, _zona.size.x, _zona.size.y))
	_alturas = valores
	_columnas = columnas
	return true


func _ruido_2d() -> ImageTexture:
	var ruido := FastNoiseLite.new()
	ruido.seed = 21
	ruido.frequency = 0.012
	ruido.fractal_octaves = 5
	var imagen := ruido.get_seamless_image(512, 512)
	imagen.generate_mipmaps()
	return ImageTexture.create_from_image(imagen)

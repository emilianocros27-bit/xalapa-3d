extends Node3D
## Bloque inventado de 500 x 500 m para probar el visor. No es una zona real:
## se sustituye por los datos del pipeline en la tarea `carga-bloques`.
## Sigue CONTRATO.md: X de 0 a 500, Z de 0 a -500 y Y relativa a H0.

const Contrato := preload("res://visor/contrato.gd")
const Constructor := preload("res://visor/bloque_prueba/constructor.gd")
const Casas := preload("res://visor/bloque_prueba/casas.gd")
const Arboles := preload("res://visor/bloque_prueba/arboles.gd")

const BLOQUE := Vector2i(0, 0)
const LADO := Contrato.LADO
const CALLES_X: Array[float] = [40.0, 125.0, 214.0, 300.0, 386.0, 466.0]
const CALLES_Z: Array[float] = [-45.0, -131.0, -221.0, -308.0, -396.0, -470.0]
const MEDIA_CALLE := 4.0
const BANQUETA := 1.9
const GUARNICION := 0.13
const PASO := 2.5
const PARQUE := Vector2i(3, 2)  # manzana sin casas

var _relieve := FastNoiseLite.new()
var _materiales := {}
var _azar := RandomNumberGenerator.new()


func _init() -> void:
	_relieve.seed = 3
	_relieve.frequency = 0.0035
	_relieve.fractal_octaves = 3
	_azar.seed = 1811


func _ready() -> void:
	position = Contrato.origen_bloque(BLOQUE.x, BLOQUE.y)
	_crear_materiales()
	_crear_suelo()
	_crear_cerros()
	_crear_manzanas()


## Altura del terreno sin guarniciones, relativa a H0.
func altura(x: float, z: float) -> float:
	return 18.0 + 0.045 * x + 0.03 * z + 6.0 * _relieve.get_noise_2d(x, z)


## Punto a `sobre` metros del suelo visible, con banqueta incluida.
func sobre_suelo(x: float, z: float, sobre: float) -> Vector3:
	return position + Vector3(x, altura(x, z) + _realce(x, z) + sobre, z)


func _a_calle(v: float, ejes: Array[float]) -> float:
	var d := INF
	for eje in ejes:
		d = minf(d, absf(v - eje))
	return d - MEDIA_CALLE


func _realce(x: float, z: float) -> float:
	return GUARNICION if minf(_a_calle(x, CALLES_X), _a_calle(z, CALLES_Z)) >= 0.0 else 0.0


func _crear_materiales() -> void:
	var fino := _ruido(11, 0.02, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
	var celdas := _ruido(12, 0.03, FastNoiseLite.TYPE_CELLULAR)
	var hojas := Arboles.textura_hojas()
	for nombre in ["suelo", "muro", "teja", "liso", "azotea", "vidrio", "madera", "hierro", "corteza", "hojas", "cerro"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://visor/bloque_prueba/%s.gdshader" % nombre)
		m.set_shader_parameter("ruido", fino)
		if nombre == "suelo":
			m.set_shader_parameter("celdas", celdas)
		if nombre == "hojas":
			m.set_shader_parameter("ramillete", hojas)
		_materiales[nombre] = m


func _ruido(semilla: int, frecuencia: float, tipo: FastNoiseLite.NoiseType) -> ImageTexture:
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


## Cortes de la rejilla, con doble línea en cada guarnición para que sea nítida.
func _cortes(ejes: Array[float], inicio: float, fin: float) -> Array[float]:
	var fijos: Array[float] = [inicio, fin]
	for eje in ejes:
		for lado in [-1.0, 1.0]:
			var borde: float = eje + lado * MEDIA_CALLE
			fijos.append_array([borde - lado * 0.008, borde - lado * 0.005, borde + lado * 0.005,
					borde + lado * 0.16, borde + lado * 0.17,
					borde + lado * BANQUETA, borde + lado * (BANQUETA + 0.01)])
	fijos.sort()
	var cortes: Array[float] = []
	for k in fijos.size() - 1:
		var partes := maxi(1, ceili((fijos[k + 1] - fijos[k]) / PASO))
		for p in partes:
			cortes.append(lerpf(fijos[k], fijos[k + 1], float(p) / partes))
	cortes.append(fin)
	return cortes


func _crear_suelo() -> void:
	var xs := _cortes(CALLES_X, 0.0, LADO)
	var zs := _cortes(CALLES_Z, -LADO, 0.0)
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	var indices := PackedInt32Array()
	for z in zs:
		for x in xs:
			var dx := _a_calle(x, CALLES_X)
			var dz := _a_calle(z, CALLES_Z)
			var d := minf(dx, dz)
			vertices.append(Vector3(x, altura(x, z) + (GUARNICION if d >= 0.0 else 0.0), z))
			var e := 0.5
			normales.append(Vector3(altura(x - e, z) - altura(x + e, z), 2.0 * e, altura(x, z - e) - altura(x, z + e)).normalized())
			# Rojo asfalto, verde adoquín, azul banqueta, alfa guarnición. Todo en cero: jardín.
			var color := Color(0, 0, 0, 0)
			if d < -0.0065:
				if dz < -0.0065:
					color.g = 1.0
				else:
					color.r = 1.0
			elif d < 0.165:
				color.a = 1.0
			elif d < BANQUETA + 0.005:
				color.b = 1.0
			colores.append(color)
	var n := xs.size()
	for f in zs.size() - 1:
		for k in n - 1:
			var a := f * n + k
			indices.append_array([a, a + 1, a + n + 1, a, a + n + 1, a + n])
	var arreglos := []
	arreglos.resize(Mesh.ARRAY_MAX)
	arreglos[Mesh.ARRAY_VERTEX] = vertices
	arreglos[Mesh.ARRAY_NORMAL] = normales
	arreglos[Mesh.ARRAY_COLOR] = colores
	arreglos[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
	malla.surface_set_material(0, _materiales.suelo)
	_agregar("terreno", malla, true)


## Cerros de fondo para que el bloque no termine en el vacío.
func _crear_cerros() -> void:
	const ANILLOS := 44
	const GAJOS := 256
	var c := Vector2(LADO / 2.0, -LADO / 2.0)
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var indices := PackedInt32Array()
	for a in ANILLOS:
		var t := float(a) / (ANILLOS - 1)
		for g in GAJOS + 1:
			var rumbo := Vector2.from_angle(TAU * g / GAJOS)
			# El primer anillo sigue el borde cuadrado del bloque.
			var borde := LADO / 2.0 / maxf(absf(rumbo.x), absf(rumbo.y))
			var p := c + rumbo * lerpf(borde - 1.0, 3600.0, t * t)
			vertices.append(Vector3(p.x, _altura_cerro(p, t), p.y))
			var e := 12.0
			normales.append(Vector3(_altura_cerro(p - Vector2(e, 0), t) - _altura_cerro(p + Vector2(e, 0), t), 2.0 * e,
					_altura_cerro(p - Vector2(0, e), t) - _altura_cerro(p + Vector2(0, e), t)).normalized())
	for a in ANILLOS - 1:
		for g in GAJOS:
			var k := a * (GAJOS + 1) + g
			indices.append_array([k, k + GAJOS + 1, k + 1, k + 1, k + GAJOS + 1, k + GAJOS + 2])
	var arreglos := []
	arreglos.resize(Mesh.ARRAY_MAX)
	arreglos[Mesh.ARRAY_VERTEX] = vertices
	arreglos[Mesh.ARRAY_NORMAL] = normales
	arreglos[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
	malla.surface_set_material(0, _materiales.cerro)
	_agregar("cerros", malla, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _altura_cerro(p: Vector2, t: float) -> float:
	var sube := smoothstep(0.25, 1.0, t)
	var loma := _relieve.get_noise_2d(p.x * 0.32 + 900.0, p.y * 0.32) * 0.5 + 0.5
	return altura(p.x, p.y) * (1.0 - sube) - 0.25 + sube * (30.0 + 330.0 * loma * loma)


func _crear_manzanas() -> void:
	var xs := _tramos(CALLES_X, 0.0, LADO)
	var zs := _tramos(CALLES_Z, -LADO, 0.0)
	var arboles: Array[Transform3D] = []
	var matas: Array[Transform3D] = []
	for i in xs.size():
		for j in zs.size():
			var m := Rect2(xs[i].x, zs[j].x, xs[i].y - xs[i].x, zs[j].y - zs[j].x).grow(0.05 - BANQUETA)
			if Vector2i(i, j) == PARQUE:
				_sembrar(m.grow(-3.0), 46, 150, arboles, matas)
			else:
				var c := Constructor.new()
				var patio := _casas_de_manzana(m, c)
				_agregar("edificios_%d_%d" % [i, j], c.malla(_materiales), true)
				if patio.size.x > 8.0 and patio.size.y > 8.0:
					_sembrar(patio.grow(-3.0), int(patio.get_area() / 130.0), int(patio.get_area() / 40.0), arboles, matas)
	_repartir(arboles, func(s: int) -> Mesh: return Arboles.arbol(s, _materiales), "arboles", 260.0)
	_repartir(matas, func(s: int) -> Mesh: return Arboles.mata(s, _materiales), "matas", 90.0)


func _tramos(ejes: Array[float], inicio: float, fin: float) -> Array[Vector2]:
	var orden := ejes.duplicate()
	orden.sort()
	var tramos: Array[Vector2] = []
	var desde := inicio - BANQUETA
	for eje in orden:
		tramos.append(Vector2(desde, eje - MEDIA_CALLE))
		desde = eje + MEDIA_CALLE
	tramos.append(Vector2(desde, fin + BANQUETA))
	return tramos


## Llena el contorno de la manzana con casas y devuelve el patio central.
func _casas_de_manzana(m: Rect2, c: Constructor) -> Rect2:
	var casas := Casas.new(c, _azar)
	var fondo := minf(14.0, m.size.y * 0.46)
	_hilera(casas, Vector2(m.position.x, m.position.y), Vector2.RIGHT, Vector2.UP, m.size.x, fondo, true)
	_hilera(casas, Vector2(m.position.x, m.end.y), Vector2.RIGHT, Vector2.DOWN, m.size.x, fondo, true)
	var libre := m.size.y - 2.0 * fondo
	var lado := minf(13.0, m.size.x * 0.42)
	if libre > 9.0:
		_hilera(casas, Vector2(m.position.x, m.position.y + fondo), Vector2.DOWN, Vector2.LEFT, libre, lado, false)
		_hilera(casas, Vector2(m.end.x, m.position.y + fondo), Vector2.DOWN, Vector2.RIGHT, libre, lado, false)
	return Rect2(m.position.x + lado, m.position.y + fondo, m.size.x - 2.0 * lado, libre)


func _hilera(casas: Casas, inicio: Vector2, a: Vector2, n: Vector2, largo: float, fondo: float, esquinas: bool) -> void:
	var u := 0.0
	while largo - u > 0.5:
		var ancho := _azar.randf_range(7.5, 13.0)
		if largo - u - ancho < 7.5:
			ancho = largo - u if largo - u < 15.0 else (largo - u) / 2.0
		var primera := u == 0.0
		var ultima := largo - u - ancho <= 0.5
		# Las de los extremos llegan al fondo para no dejar huecos hacia la calle.
		var hondo := fondo if primera or ultima else fondo - _azar.randf_range(0.0, 1.5)
		var q := inicio + a * u
		var bajo := INF
		var alto := -INF
		for e: Vector2 in [q, q + a * ancho, q - n * hondo, q + a * ancho - n * hondo]:
			bajo = minf(bajo, altura(e.x, e.y))
		for e: Vector2 in [q, q + a * ancho]:
			alto = maxf(alto, altura(e.x, e.y) + GUARNICION)
		casas.casa(q, a, n, ancho, hondo, bajo, alto, primera and esquinas, ultima and esquinas)
		u += ancho


func _sembrar(zona: Rect2, arboles: int, matas: int, lista_a: Array[Transform3D], lista_m: Array[Transform3D]) -> void:
	if zona.size.x <= 0.0 or zona.size.y <= 0.0:
		return
	for k in arboles + matas:
		var x := zona.position.x + _azar.randf() * zona.size.x
		var z := zona.position.y + _azar.randf() * zona.size.y
		var escala := _azar.randf_range(0.75, 1.3)
		var t := Transform3D(Basis(Vector3.UP, _azar.randf() * TAU).scaled(Vector3.ONE * escala),
				Vector3(x, altura(x, z) + GUARNICION, z))
		if k < arboles:
			lista_a.append(t)
		else:
			lista_m.append(t)


func _repartir(lista: Array[Transform3D], crear: Callable, nombre: String, alcance: float) -> void:
	const VARIANTES := 5
	const CELDA := 125.0
	# Un MultiMesh por zona y variante: lo que queda fuera de vista no se dibuja.
	var grupos := {}
	for k in lista.size():
		var o := lista[k].origin
		grupos.get_or_add(Vector3i(k % VARIANTES, floori(o.x / CELDA), floori(o.z / CELDA)), []).append(lista[k])
	var mallas := []
	for v in VARIANTES:
		mallas.append(crear.call(100 + v))
	for g: Vector3i in grupos:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mallas[g.x]
		mm.instance_count = grupos[g].size()
		for k in mm.instance_count:
			mm.set_instance_transform(k, grupos[g][k])
		var nodo := MultiMeshInstance3D.new()
		nodo.name = "%s_%d_%d_%d" % [nombre, g.x, g.y, -g.z]
		nodo.multimesh = mm
		if alcance < 100.0:
			nodo.visibility_range_end = alcance + CELDA
		add_child(nodo)


func _agregar(nombre: String, malla: Mesh, choca: bool) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.name = nombre
	nodo.mesh = malla
	add_child(nodo)
	if choca:
		var cuerpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		forma.shape = malla.create_trimesh_shape()
		cuerpo.add_child(forma)
		nodo.add_child(cuerpo)
	return nodo

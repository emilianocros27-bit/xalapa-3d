extends RefCounted
## Mallas y texturas de los árboles, hechas por código. Cada malla mide 1 de alto
## y 1 de radio de copa; el tamaño real lo pone cada copia.

enum {FRONDOSO, JACARANDA, ARAUCARIA, PALMA}

const LADO_HOJAS := 256
## El tronco baja un poco del suelo, para no flotar en las laderas.
const RAIZ := Vector3(0, -0.05, 0)
## Radio del tronco a la altura de una persona, por cada metro de copa.
const GRUESO := 0.075

static var _hechas := []


## Especie fija por árbol, según CONTRATO.md. Las muy bajas no son araucarias.
static func especie(azar: float, alto: float) -> int:
	var f := fposmod(azar * 97.0, 1.0)
	if f < 0.14:
		return ARAUCARIA if alto > 9.0 else FRONDOSO
	if f < 0.26:
		return PALMA
	if f < 0.48:
		return JACARANDA
	return FRONDOSO


## Una malla por especie: superficie 0 el tronco y 1 las hojas.
static func mallas() -> Array:
	if _hechas.is_empty():
		_hechas = [_copa(0.34, 0.66, 0.92, 260, 5), _copa(0.42, 0.74, 1.0, 230, 9), _araucaria(), _palma()]
	return _hechas


## Cuadro de dos triángulos que el shader voltea a la cámara.
static func cartel() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, -1, 0), Vector3(1, -1, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(-1.5, 0, -1.5), Vector3(3, 1.1, 3))
	return m


## Izquierda: ramo de hojas. Derecha: rama larga con hojas a los lados.
static func textura() -> ImageTexture:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var n := LADO_HOJAS
	var img := Image.create(n * 2, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.5, 0.5, 0.0))
	for k in 210:
		var giro := r.randf() * TAU
		var lejos := pow(r.randf(), 0.8) * n * 0.44
		var centro := Vector2(n * 0.5, n * 0.5) + Vector2.from_angle(giro) * lejos
		_hoja(img, centro, giro + r.randf_range(-0.9, 0.9), r.randf_range(6.0, 10.0), r.randf_range(2.6, 3.8), r.randf_range(0.45, 1.0), Rect2i(0, 0, n, n))
	var marco := Rect2i(n, 0, n, n)
	for k in 36:
		var t := (k / 2) / 18.0
		var lado := -1.0 if k % 2 else 1.0
		var largo := n * 0.46 * sin(PI * clampf(t * 0.86 + 0.12, 0.0, 1.0)) * r.randf_range(0.6, 1.0)
		var dir := Vector2(lado, -0.75).normalized()
		var base := Vector2(n * 1.5, n * (0.98 - t * 0.9))
		_hoja(img, base + dir * largo * 0.5, dir.angle(), largo * 0.55, 3.0, r.randf_range(0.55, 1.0), marco)
	_hoja(img, Vector2(n * 1.5, n * 0.5), -PI / 2, n * 0.5, 2.6, 0.6, marco)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _hoja(img: Image, c: Vector2, giro: float, largo: float, ancho: float, tono: float, marco: Rect2i) -> void:
	var eje := Vector2.from_angle(giro)
	var tope := int(maxf(largo, ancho)) + 1
	for y in range(maxi(marco.position.y, int(c.y) - tope), mini(marco.end.y, int(c.y) + tope + 1)):
		for x in range(maxi(marco.position.x, int(c.x) - tope), mini(marco.end.x, int(c.x) + tope + 1)):
			var d := Vector2(x, y) - c
			var u := d.dot(eje) / largo
			var v := d.dot(eje.orthogonal()) / ancho
			if absf(u) < 1.0 and absf(v) < 1.0 - u * u:
				var g := tono * (0.8 + 0.2 * absf(v))
				img.set_pixel(x, y, Color(g, g, g, 1.0))


## Copa redonda de varios bultos. `desde` es la altura donde empieza.
static func _copa(desde: float, centro: float, ancho: float, cartas: int, semilla: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var tronco := _inicio()
	_tubo(tronco, RAIZ, Vector3(0.03, desde + 0.08, 0.02), 0.085, 0.055)
	var bultos: Array[Vector3] = [Vector3(0, centro + 0.08, 0)]
	for k in 6:
		var g := TAU * k / 6.0 + r.randf_range(-0.3, 0.3)
		var b := Vector3(cos(g) * 0.5 * ancho, centro + r.randf_range(-0.12, 0.08), sin(g) * 0.5 * ancho)
		bultos.append(b)
		_tubo(tronco, Vector3(0.03, desde + r.randf_range(-0.06, 0.06), 0.02), b, 0.045, 0.012)
	var hojas := _inicio()
	var alto_bulto := (1.0 - desde) * 0.36
	for k in cartas:
		var b := bultos[k % bultos.size()]
		var dir := Vector3(r.randfn(), r.randfn() * 0.8 + 0.25, r.randfn()).normalized()
		var lejos := r.randf_range(0.65, 1.0)
		var p := b + dir * Vector3(0.46 * ancho, alto_bulto, 0.46 * ancho) * lejos
		p.y = clampf(p.y, desde, 0.95)
		var fuera := ((p - Vector3(0, centro - 0.1, 0)) * Vector3(1.0, 2.2, 1.0)).normalized()
		var cara := (dir + Vector3(r.randfn(), r.randfn(), r.randfn()) * 0.55).normalized()
		var luz := clampf(0.35 + 0.65 * (p.y - desde) / (1.0 - desde), 0.0, 1.0) * lerpf(0.6, 1.0, (lejos - 0.65) / 0.35)
		_carta(hojas, p, cara, r.randf() * TAU, 0.24 * ancho, 0.075, fuera, luz)
	return _malla(tronco, hojas)


static func _araucaria() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var tronco := _inicio()
	_tubo(tronco, RAIZ, Vector3(0, 0.97, 0), 0.075, 0.012)
	var hojas := _inicio()
	for piso in 15:
		var t := piso / 14.0
		var y := lerpf(0.16, 0.93, t)
		var largo := lerpf(1.0, 0.16, pow(t, 1.25))
		for k in 7:
			var g := TAU * (k + 0.5 * (piso % 2)) / 7.0 + r.randf_range(-0.12, 0.12)
			var dir := Vector3(cos(g), 0, sin(g))
			var medio := Vector3(0, y - 0.012, 0) + dir * largo * 0.55
			var punta := Vector3(0, y + 0.02, 0) + dir * largo
			var ancho := 0.30 * largo + 0.08
			_rama(hojas, [Vector3(0, y, 0), medio, punta], ancho, lerpf(0.55, 1.0, t))
			# Otra de canto: vista de lado, la rama no queda en una línea.
			_rama(hojas, [Vector3(0, y, 0), medio, punta], ancho * 0.22, lerpf(0.55, 1.0, t), true)
	return _malla(tronco, hojas)


static func _palma() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var tronco := _inicio()
	_tubo(tronco, RAIZ, Vector3(0.02, 0.45, 0), 0.085, 0.065)
	_tubo(tronco, Vector3(0.02, 0.45, 0), Vector3(0, 0.86, 0), 0.065, 0.055)
	var hojas := _inicio()
	for k in 22:
		var g := TAU * k * 0.381966 + r.randf_range(-0.1, 0.1)
		var dir := Vector3(cos(g), 0, sin(g))
		var alza := lerpf(0.15, -0.07, k / 21.0)
		var base := Vector3(0, 0.86, 0)
		_rama(hojas, [base, base + dir * 0.36 + Vector3(0, alza * 0.75, 0), base + dir * 0.74 + Vector3(0, alza * 0.75 - 0.03, 0),
				base + dir * 1.0 + Vector3(0, alza * 0.4 - 0.13, 0)], 0.30, lerpf(1.0, 0.6, k / 21.0))
	return _malla(tronco, hojas)


static func _inicio() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}


static func _punto(d: Dictionary, v: Vector3, n: Vector3, u: Vector2, luz: float) -> void:
	d.v.append(v)
	d.n.append(n)
	d.u.append(u)
	d.c.append(Color(luz, luz, luz))


static func _tubo(d: Dictionary, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var lados := 7
	var antes: int = d.v.size()
	for k in lados + 1:
		var g := TAU * k / lados
		var n := Vector3(cos(g), 0, sin(g))
		# El alto se estira más que el radio: 3 a 1 en un árbol normal.
		_punto(d, a + n * ra, n, Vector2(k / float(lados), a.y), 1.0)
		_punto(d, b + n * rb, n, Vector2(k / float(lados), b.y), 1.0)
	for k in lados:
		var i := antes + k * 2
		d.i.append_array(PackedInt32Array([i, i + 1, i + 3, i, i + 3, i + 2]))


## Carta de hojas. Un árbol mide unas tres veces más de alto que su radio.
static func _carta(d: Dictionary, p: Vector3, cara: Vector3, giro: float, ancho: float, alto: float, n: Vector3, luz: float) -> void:
	var x := cara.cross(Vector3.UP if absf(cara.y) < 0.9 else Vector3.RIGHT).normalized().rotated(cara, giro)
	var y := cara.cross(x)
	var medida := Vector3(ancho, alto, ancho)
	var i: int = d.v.size()
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_punto(d, p + (x * e.x + y * e.y) * medida, n, Vector2(e.x * 0.25 + 0.25, e.y * 0.5 + 0.5), luz)
	d.i.append_array(PackedInt32Array([i, i + 1, i + 2, i, i + 2, i + 3]))


## Tira que sigue `puntos`, con la rama larga de la textura.
static func _rama(d: Dictionary, puntos: Array, ancho: float, luz: float, de_canto := false) -> void:
	var i: int = d.v.size()
	var fin: Vector3 = puntos[-1] - puntos[0]
	var lado := Vector3(-fin.z, 0, fin.x).normalized() * ancho * 0.5
	if de_canto:
		lado = Vector3(0, ancho * 0.5, 0)
	for k in puntos.size():
		var t := k / float(puntos.size() - 1)
		var n := (Vector3.UP + Vector3(fin.x, 0, fin.z).normalized() * 0.6).normalized()
		var claro := luz * lerpf(0.55, 1.0, t)
		_punto(d, puntos[k] - lado, n, Vector2(0.5, 1.0 - t), claro)
		_punto(d, puntos[k] + lado, n, Vector2(1.0, 1.0 - t), claro)
	for k in puntos.size() - 1:
		var j := i + k * 2
		d.i.append_array(PackedInt32Array([j, j + 2, j + 3, j, j + 3, j + 1]))


static func _malla(tronco: Dictionary, hojas: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	for d: Dictionary in [tronco, hojas]:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = d.v
		a[Mesh.ARRAY_NORMAL] = d.n
		a[Mesh.ARRAY_TEX_UV] = d.u
		a[Mesh.ARRAY_COLOR] = d.c
		a[Mesh.ARRAY_INDEX] = d.i
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

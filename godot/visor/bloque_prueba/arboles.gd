extends RefCounted
## Árboles y matas hechos por código: tronco, ramas y ramilletes de hojas.

const Constructor := preload("res://visor/bloque_prueba/constructor.gd")


## Textura de un ramillete, dibujada hoja por hoja.
static func textura_hojas() -> ImageTexture:
	const T := 256
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var imagen := Image.create(T, T, false, Image.FORMAT_RGBA8)
	imagen.fill(Color(0.42, 0.5, 0.3, 0.0))
	for h in 230:
		var angulo := azar.randf() * TAU
		var centro := Vector2(T, T) / 2.0 + Vector2.from_angle(angulo) * sqrt(azar.randf()) * T * 0.44
		var eje := Vector2.from_angle(angulo + azar.randf_range(-0.9, 0.9))
		var largo := azar.randf_range(9.0, 15.0)
		var ancho := largo * azar.randf_range(0.36, 0.5)
		var tono := azar.randf_range(0.62, 1.0)
		for y in range(maxi(0, int(centro.y - largo)), mini(T, int(centro.y + largo) + 1)):
			for x in range(maxi(0, int(centro.x - largo)), mini(T, int(centro.x + largo) + 1)):
				var q := Vector2(x, y) - centro
				var a := q.dot(eje) / largo
				var b := q.dot(eje.orthogonal()) / ancho
				if absf(a) < 1.0 and absf(b) < 1.0 - a * a:
					var nervio := 0.82 if absf(b) < 0.1 else 1.0
					var v := tono * nervio * (0.9 + 0.1 * b)
					imagen.set_pixel(x, y, Color(v * 0.86, v, v * 0.66, 1.0))
	imagen.generate_mipmaps()
	return ImageTexture.create_from_image(imagen)


static func arbol(semilla: int, materiales: Dictionary) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var c := Constructor.new()
	var alto := azar.randf_range(3.0, 4.2)
	var inclina := Vector3(azar.randf_range(-0.4, 0.4), 0, azar.randf_range(-0.4, 0.4))
	var cruce := Vector3.UP * alto + inclina
	_rama(c, Vector3.DOWN * 0.4, cruce, 0.24, 0.17)
	for r in 6:
		var rumbo := TAU * (r + azar.randf() * 0.7) / 6.0
		var hacia := Vector3(sin(rumbo), 0, cos(rumbo))
		var punta := cruce + hacia * azar.randf_range(1.5, 2.3) + Vector3.UP * azar.randf_range(1.0, 2.6)
		_rama(c, cruce, punta, 0.11, 0.045)
		_copa(c, azar, punta, azar.randf_range(1.25, 1.75), 34, cruce)
	_copa(c, azar, cruce + Vector3.UP * 2.6, 1.9, 46, cruce)
	return c.malla(materiales)


static func mata(semilla: int, materiales: Dictionary) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var c := Constructor.new()
	_copa(c, azar, Vector3.UP * 0.45, 0.62, 16, Vector3.DOWN)
	return c.malla(materiales)


static func _rama(c: Constructor, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	const LADOS := 7
	var eje := (b - a).normalized()
	var x := eje.cross(Vector3.RIGHT if absf(eje.x) < 0.8 else Vector3.FORWARD).normalized()
	var y := eje.cross(x)
	for k in LADOS:
		var r0 := x * cos(TAU * k / LADOS) + y * sin(TAU * k / LADOS)
		var r1 := x * cos(TAU * (k + 1) / LADOS) + y * sin(TAU * (k + 1) / LADOS)
		c.cara("corteza", a + r0 * ra, a + r1 * ra, b + r1 * rb, b + r0 * rb, (r0 + r1).normalized())


static func _copa(c: Constructor, azar: RandomNumberGenerator, centro: Vector3, radio: float, cantidad: int, cruce: Vector3) -> void:
	for h in cantidad:
		var d := Vector3(azar.randfn(), azar.randfn(), azar.randfn()).normalized()
		var p := centro + d * radio * pow(azar.randf(), 0.4) * Vector3(1.0, 0.72, 1.0)
		var tam := radio * azar.randf_range(0.36, 0.54)
		var x := Vector3(azar.randfn(), azar.randfn() * 0.6, azar.randfn()).normalized()
		var y := x.cross(d + Vector3(0.01, 0.02, 0.03)).normalized()
		# Normal de conjunto: la copa se ilumina como volumen y no como tarjetas.
		var normal := ((p - centro).normalized() + (p - cruce).normalized() * 0.6).normalized()
		var hondo := clampf((p - centro).length() / radio, 0.0, 1.0)
		c.cara("hojas", p - x * tam - y * tam, p + x * tam - y * tam, p + x * tam + y * tam, p - x * tam + y * tam,
				normal, Color(azar.randf(), hondo, 0, 1))

extends RefCounted
## Rectoría de la Universidad Veracruzana: edificios "A" a "E", en la loma junto al estadio.
##
## Plantas y escalinata son de OpenStreetMap; las alturas, del LiDAR de INEGI.
## Fachadas, pérgola, plaza y estela se modelaron a mano viendo fotografías.

const Obra := preload("res://landmarks/comun.gd")

# Punto medio del pasillo entre "A" y "B", a la altura de su suelo.
const ESTE := 718260.0
const NORTE := 2159565.0
const ALTURA := 1365.0
const ROTACION_Y := 0.0
const REEMPLAZA: Array[String] = ["way/146689894", "way/146689895", "way/146689896", "way/146689897", "way/146689898",
	"70453d3b-def3-44ac-aafc-13c508b1c726", "6af59c5c-7d74-4ff4-a89c-80f9517acacb",
]
const DESPEJA: Array[Array] = [
	[Vector2(-18.2, 19.4), Vector2(0.0, -4.9), Vector2(4.5, -12.0), Vector2(12.0, -7.0), Vector2(7.7, 0.3), Vector2(-9.2, 27.9)],
	[Vector2(-17.0, 34.0), Vector2(2.0, 35.5), Vector2(6.0, 44.0), Vector2(1.0, 54.0), Vector2(-17.0, 55.0)],
	[Vector2(88.0, -36.0), Vector2(88.0, -28.0), Vector2(80.5, -21.0), Vector2(80.5, -5.5), Vector2(58.0, -5.0), Vector2(58.0, -11.0), Vector2(75.0, -11.5), Vector2(76.0, -34.0)],
]
const REBAJA: Array[Array] = [
	[Vector3(-22.0, 0.2, -23.0), Vector3(-1.0, 0.2, 9.0), Vector3(12.0, 0.2, -1.0), Vector3(-7.0, 0.2, -32.0)],
	[Vector3(-12.0, 1.35, -30.0), Vector3(7.0, 1.35, -32.0), Vector3(9.0, 1.35, -48.0), Vector3(-12.0, 1.35, -58.0)],
	[Vector3(-6.0, 0.1, 3.0), Vector3(3.0, -2.7, 16.5), Vector3(20.0, -2.7, 5.0), Vector3(11.0, 0.1, -8.5)],
]

const CERCA := 190.0
const CLARO := "moldura_blanca"
const SALMON := "muro_durazno"
const CREMA := "muro_crema"
const VUELO := 0.55      # lo que sobresale cada faja de concreto
const PASILLO := 0.35
const PLAZA := 1.5

# Plantas en (este, norte) locales, en sentido antihorario.
const A: Array[Vector2] = [Vector2(-32.11, 10.41), Vector2(-13.78, -14.49), Vector2(-0.04, -4.92), Vector2(-18.24, 19.35)]
const B: Array[Vector2] = [Vector2(-9.2, 27.92), Vector2(5.08, 4.59), Vector2(17.35, 11.97), Vector2(6.23, 28.85), Vector2(4.04, 27.48), Vector2(-0.78, 33.85)]
const PORCHE_B: Array[Vector2] = [Vector2(5.08, 4.59), Vector2(7.69, 0.33), Vector2(20.1, 7.79), Vector2(17.35, 11.97)]
const C: Array[Vector2] = [Vector2(22.48, -28.48), Vector2(32.81, -26.36), Vector2(31.46, -19.75), Vector2(34.93, -17.72), Vector2(32.56, -12.98), Vector2(18.5, -16.68), Vector2(20.12, -21.58)]
const D: Array[Vector2] = [Vector2(36.32, -8.16), Vector2(46.32, -7.45), Vector2(45.94, -0.74), Vector2(40.65, -1.09), Vector2(39.39, 6.21), Vector2(30.85, 6.1), Vector2(32.43, -2.36), Vector2(35.66, -2.32)]
const E: Array[Vector2] = [Vector2(13.58, -37.06), Vector2(19.08, -28.8), Vector2(2.75, -17.0), Vector2(-1.85, -25.83)]

# Anexos sin nombre en los datos.
const ANEXO_SUR: Array[Vector2] = [Vector2(37.6, -21.6), Vector2(43.5, -20.0), Vector2(40.7, -10.2), Vector2(34.8, -11.8)]
const ANEXO_NORTE: Array[Vector2] = [Vector2(34.0, 7.4), Vector2(36.5, 8.1), Vector2(33.1, 18.4), Vector2(30.5, 17.7)]


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "RectoriaUV"
	for detalle: bool in [true, false]:
		var parte := MeshInstance3D.new()
		parte.name = "Cerca" if detalle else "Lejos"
		parte.mesh = construir(detalle).malla(materiales)
		if detalle:
			parte.visibility_range_end = CERCA
			parte.visibility_range_end_margin = 10.0
		else:
			parte.visibility_range_begin = CERCA
			parte.visibility_range_begin_margin = 10.0
		raiz.add_child(parte)
	return raiz


static func construir(detalle: bool) -> Obra:
	var o := Obra.new()
	# Tramo ciego de cada lado, como fracción de su largo.
	_edificio(o, A, CLARO, 0.0, 5, 3.24, 2, [Vector2(0, 0.12), Vector2(0, 0.45), Vector2(0, 0.1), Vector2(0.55, 1)], detalle, 1)
	_edificio(o, B, SALMON, 0.9, 5, 2.95, 1, [Vector2(0.72, 1), Vector2(0, 0.3), Vector2(0.88, 1), Vector2(0, 1), Vector2(0, 1), Vector2(0.4, 1)], detalle, 2)
	_edificio(o, PORCHE_B, SALMON, 0.4, 1, 3.3, 1, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2(0, 1)], detalle, 3)
	_edificio(o, C, CREMA, -0.9, 2, 3.1, 1, [Vector2(0, 0.2), Vector2(0, 1), Vector2(0, 1), Vector2.ZERO, Vector2(0, 0.15), Vector2(0, 1), Vector2.ZERO], detalle, 4)
	_edificio(o, D, CREMA, -0.9, 3, 2.85, 1, [Vector2(0, 0.15), Vector2.ZERO, Vector2(0, 1), Vector2.ZERO, Vector2(0, 0.2), Vector2.ZERO, Vector2(0, 1), Vector2.ZERO], detalle, 5)
	_edificio(o, E, CREMA, -3.4, 2, 3.2, 1, [Vector2(0, 0.3), Vector2(0, 0.1), Vector2(0, 0.3), Vector2.ZERO], detalle, 6)
	_edificio(o, ANEXO_SUR, CREMA, -1.6, 2, 2.9, 1, [Vector2(0, 1), Vector2.ZERO, Vector2(0, 1), Vector2.ZERO], detalle, 7)
	_edificio(o, ANEXO_NORTE, CREMA, -0.9, 1, 3.0, 1, [Vector2(0, 1), Vector2.ZERO, Vector2(0, 1), Vector2.ZERO], detalle, 8)
	_pergola(o, detalle)
	_pasillo(o, detalle)
	_plaza(o, detalle)
	_escalinata(o, detalle)
	_estela(o, detalle)
	o.lugar = Transform3D.IDENTITY
	return o


## Ejes de un muro de `a` a `b`, con x a lo largo y z hacia afuera.
static func _muro(a: Vector2, b: Vector2) -> Transform3D:
	var x := Vector3(b.x - a.x, 0, a.y - b.y).normalized()
	return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(a.x, 0, -a.y))


static func _azar(a: int, b: int) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


## Edificio de fajas de concreto y ventanas corridas, remetidas entre faja y faja.
## `sotanos`: pisos que asoman del lado bajo de la loma. `ciegos`: tramo de muro
## macizo de cada lado, que sube más que la azotea.
static func _edificio(o: Obra, planta: Array[Vector2], muro: String, y0: float, pisos: int, alto: float, sotanos: int, ciegos: Array[Vector2], detalle: bool, semilla: int) -> void:
	var techo := y0 + pisos * alto
	o.lugar = Transform3D.IDENTITY
	var figura := PackedVector2Array(planta)
	o.levantar(muro, figura, y0 - sotanos * alto - 1.2, techo)
	o.levantar("azotea", figura, techo, techo + 0.05)
	for k in planta.size():
		var a := planta[k]
		var b := planta[(k + 1) % planta.size()]
		var largo := a.distance_to(b)
		o.lugar = _muro(a, b)
		# Pretil alrededor de la azotea.
		o.caja(muro, Vector3(0, techo - 0.55, -0.15), Vector3(largo, techo + 0.8, 0.0))
		var ciego := ciegos[k] * largo
		if ciego.y > ciego.x:
			_ciego(o, muro, ciego.x, ciego.y, y0, techo, y0 - sotanos * alto - 1.2, detalle and largo > 8.0)
		for lado: Vector2 in [Vector2(0, ciego.x), Vector2(ciego.y, largo)]:
			if lado.y - lado.x < 0.6:
				continue
			for p in range(-sotanos, pisos + 1):
				var y := y0 + p * alto
				var fin := y + (0.8 if p == pisos else 0.85)
				o.caja(muro, Vector3(lado.x - (VUELO if lado.x == 0.0 else 0.0), y - 0.5, -0.05), Vector3(lado.y + (VUELO if lado.y == largo else 0.0), fin, VUELO))
				if p == pisos:
					continue
				o.caja("vidrio", Vector3(lado.x, y + 0.85, 0.0), Vector3(lado.y, y + alto - 0.5, 0.05))
				if detalle:
					_ventanas(o, lado, y + 0.85, y + alto - 0.5, semilla * 100 + k * 10 + p)


static func _ventanas(o: Obra, lado: Vector2, y0: float, y1: float, semilla: int) -> void:
	var n := maxi(1, roundi((lado.y - lado.x) / 1.6))
	for k in n + 1:
		var x := lerpf(lado.x + 0.04, lado.y - 0.04, float(k) / n)
		o.caja("cortina", Vector3(x - 0.03, y0, 0.04), Vector3(x + 0.03, y1, 0.1))
	o.caja("cortina", Vector3(lado.x, y1 - 0.5, 0.04), Vector3(lado.y, y1 - 0.45, 0.09))
	for k in n:
		var x := lerpf(lado.x, lado.y, (k + 0.5) / n)
		var suerte := _azar(semilla, k)
		if suerte < 0.16:
			# Persiana a medio bajar.
			o.caja("placa_concreto", Vector3(x - 0.72, lerpf(y0, y1, 0.35), 0.05), Vector3(x + 0.72, y1 - 0.5, 0.065))
		elif suerte > 0.93:
			# Aire acondicionado sobre la faja.
			o.caja(CLARO, Vector3(x - 0.4, y0 - 0.02, 0.12), Vector3(x + 0.4, y0 + 0.5, VUELO + 0.12))
			o.caja("sombra", Vector3(x - 0.33, y0 + 0.05, VUELO + 0.12), Vector3(x + 0.1, y0 + 0.44, VUELO + 0.13))


## Muro macizo con ranuras verticales, más alto que el resto.
static func _ciego(o: Obra, muro: String, x0: float, x1: float, y0: float, techo: float, cimiento: float, ranuras: bool) -> void:
	o.caja(muro, Vector3(x0 - 0.02, cimiento, -2.2), Vector3(x1 + 0.02, techo + 1.4, VUELO + 0.08))
	if not ranuras or x1 - x0 < 4.0:
		return
	var medio := (x0 + x1) / 2.0
	for k in 3:
		var x := medio + (k - 1) * 0.75
		o.caja("sombra", Vector3(x - 0.17, y0 + 1.2, VUELO), Vector3(x + 0.17, techo - 0.6, VUELO + 0.09))
		o.caja(muro, Vector3(x + 0.25, y0 + 1.0, VUELO), Vector3(x + 0.45, techo - 0.4, VUELO + 0.4))


## Vigas que cruzan de azotea a azotea sobre el pasillo.
static func _pergola(o: Obra, detalle: bool) -> void:
	o.lugar = Transform3D.IDENTITY
	var n := 15 if detalle else 7
	const Y := 14.4
	var puntas: Array[Vector3] = []
	for k in n:
		var t := lerpf(0.3, 0.75, float(k) / (n - 1))
		var p := A[3].lerp(A[2], t)
		var q := B[0].lerp(B[1], t)
		var a := Vector3(p.x, Y, -p.y)
		var b := Vector3(q.x, Y, -q.y)
		o.barra(CLARO, a, b, 0.14, 0.32)
		if k == 0 or k == n - 1:
			puntas.append_array([a, b])
	for t: float in [0.08, 0.5, 0.92]:
		o.barra(CLARO, puntas[0].lerp(puntas[1], t) + Vector3.DOWN * 0.2, puntas[2].lerp(puntas[3], t) + Vector3.DOWN * 0.2, 0.2, 0.22)


## Escalera recta de `a` a `b` (la más alta), con `ancho` centrado en esa línea.
static func _tramo(o: Obra, material: String, a: Vector3, b: Vector3, ancho: float, detalle: bool) -> void:
	var plano := Vector3(b.x - a.x, 0, b.z - a.z)
	var largo := plano.length()
	var x := plano / largo
	o.lugar = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(a.x, 0, a.z))
	var perfil := PackedVector2Array([Vector2(largo, b.y - 1.6), Vector2(largo, b.y)])
	var n := ceili((b.y - a.y) / 0.165)
	if detalle:
		for k in range(n - 1, -1, -1):
			var y := a.y + (b.y - a.y) * (k + 1) / n
			if k < n - 1:
				perfil.append(Vector2(largo * (k + 1) / n, y))
			perfil.append(Vector2(largo * k / n, y))
			if k > 0:
				continue
		perfil.append(Vector2(0, a.y - 1.6))
	else:
		perfil.append_array([Vector2(0, a.y + 0.1), Vector2(0, a.y - 1.6)])
	o.extruir(material, perfil, -ancho / 2.0, ancho / 2.0)
	o.lugar = Transform3D.IDENTITY


static func _pasamanos(o: Obra, a: Vector3, b: Vector3) -> void:
	o.lugar = Transform3D.IDENTITY
	o.barra("cortina", a + Vector3.UP * 0.88, b + Vector3.UP * 0.88, 0.06, 0.06)
	o.barra("cortina", a + Vector3.UP * 0.48, b + Vector3.UP * 0.48, 0.035, 0.035)
	var n := maxi(1, int(a.distance_to(b) / 1.8))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		o.caja("cortina", p + Vector3(-0.03, -0.15, -0.03), p + Vector3(0.03, 0.92, 0.03))


static func _maceta(o: Obra, p: Vector3, semilla: int) -> void:
	o.tornear("cupula_roja", PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.32, 0.42), Vector2(0.36, 0.5), Vector2(0.0, 0.46)]), p, 8)
	for k in 5:
		var g := TAU * (k + _azar(semilla, k)) / 5.0
		_hoja(o, p + Vector3.UP * 0.45, g, 0.55 + 0.3 * _azar(k, semilla), 0.6, 0.12)


## Hoja arqueada en dos tramos, visible por los dos lados.
static func _hoja(o: Obra, p: Vector3, rumbo: float, largo: float, sube: float, ancho: float) -> void:
	var u := Vector3(cos(rumbo), 0, sin(rumbo))
	var v := Vector3(-u.z, 0, u.x) * ancho
	var medio := p + u * largo * 0.55 + Vector3.UP * sube
	var punta := p + u * largo + Vector3.UP * sube * 0.15
	for lado: Array in [[p, medio - v, medio + v], [punta, medio + v, medio - v]]:
		o.tri("toldo_verde", lado[0], lado[1], lado[2])
		o.tri("toldo_verde", lado[0], lado[2], lado[1])


static func _palmera(o: Obra, p: Vector3, alto: float, semilla: int, detalle: bool) -> void:
	o.lugar = Transform3D.IDENTITY
	o.tornear("cantera", PackedVector2Array([Vector2(0.24, -0.4), Vector2(0.17, alto * 0.4), Vector2(0.13, alto)]), p, 7 if detalle else 4)
	var n := 16 if detalle else 6
	for k in n:
		var g := TAU * (k + 0.6 * _azar(semilla, k)) / n
		_hoja(o, p + Vector3.UP * alto, g, 2.6 + 0.6 * _azar(k, semilla), 0.9 if k % 2 else 0.2, 0.28 if detalle else 0.5)


static func _pasillo(o: Obra, detalle: bool) -> void:
	o.lugar = Transform3D.IDENTITY
	o.levantar("cantera", PackedVector2Array([A[2], PORCHE_B[1], B[0], A[3]]), -2.6, PASILLO)
	# Escalinata ancha del extremo sur.
	var medio := (A[2] + PORCHE_B[1]) / 2.0
	var baja := (PORCHE_B[1] - A[2]).orthogonal().normalized()
	if baja.y > 0.0:
		baja = -baja
	var pie := medio + baja * 8.0
	_tramo(o, CREMA, Vector3(pie.x, -2.2, -pie.y), Vector3(medio.x, PASILLO, -medio.y), 9.2, detalle)
	for p: Array in [[Vector2(-3.0, 4.6), 6.5], [Vector2(3.0, 5.0), 5.5], [Vector2(-9.5, 21.5), 6.0]]:
		_palmera(o, Vector3(p[0].x, PASILLO, -p[0].y), p[1], int(p[1] * 10), detalle)
	if not detalle:
		return
	for k in 7:
		var p := A[3].lerp(A[2], 0.12 + 0.13 * k) + Vector2(1.5, 1.0)
		_maceta(o, Vector3(p.x, PASILLO, -p.y), k)
		if k > 2:
			var q := B[0].lerp(B[1], 0.13 * k) - Vector2(1.4, 0.8)
			_maceta(o, Vector3(q.x, PASILLO, -q.y), k + 20)
	var lateral := (PORCHE_B[1] - A[2]).normalized() * 4.4
	for s: float in [-1.0, 1.0]:
		var c := pie + lateral * s
		var d := medio + lateral * s
		_pasamanos(o, Vector3(c.x, -2.1, -c.y), Vector3(d.x, PASILLO, -d.y))
	# Letras de cada edificio, junto a las entradas.
	o.lugar = _muro(A[2], A[3])
	o.letrero("bronce", "A", Vector3(1.4, 2.0, VUELO + 0.12), 1.3, 0.1)
	o.lugar = _muro(B[0], B[1])
	o.letrero("bronce", "B", Vector3(B[0].distance_to(B[1]) - 1.8, 2.6, VUELO + 0.12), 1.3, 0.1)
	o.lugar = _muro(B[5], B[0])
	o.letrero("bronce", "B", Vector3(9.4, 2.8, VUELO + 0.12), 1.0, 0.1)


## Plaza del norte: piso ajedrezado, asta, jardinera con piedra labrada.
static func _plaza(o: Obra, detalle: bool) -> void:
	o.lugar = Transform3D.IDENTITY
	var figura := PackedVector2Array([Vector2(-12.5, 34.5), Vector2(2.0, 36.0), Vector2(5.0, 44.0), Vector2(0.0, 53.0), Vector2(-12.5, 54.0)])
	o.levantar("placa_concreto", figura, -1.2, PLAZA)
	_tramo(o, "placa_concreto", Vector3(-16.2, -0.25, -45), Vector3(-12.5, PLAZA, -45), 7.0, detalle)
	_tramo(o, "placa_concreto", Vector3(-11.4, 0.85, -31.4), Vector3(-10.2, PLAZA, -34.8), 4.0, detalle)
	# Asta con la bandera.
	o.tornear("poste", PackedVector2Array([Vector2(0.07, PLAZA), Vector2(0.04, PLAZA + 8.0), Vector2(0.0, PLAZA + 8.1)]), Vector3(-10.5, 0, -51.5), 6)
	for k in 3:
		var tela: String = ["toldo_verde", CLARO, "tela_roja"][k]
		var x := -10.45 + k * 0.6
		o.caja(tela, Vector3(x, PLAZA + 6.9, -51.51), Vector3(x + 0.6, PLAZA + 8.0, -51.49))
	# Jardinera y piedra.
	o.caja("cantera", Vector3(-3.6, PLAZA - 0.1, -47.0), Vector3(1.0, PLAZA + 0.6, -43.0))
	o.caja("toldo_verde", Vector3(-3.3, PLAZA + 0.6, -46.7), Vector3(0.7, PLAZA + 0.95, -43.3))
	_palmera(o, Vector3(-0.4, PLAZA + 0.6, -44.6), 4.2, 5, detalle)
	o.caja("piedra", Vector3(-3.0, PLAZA + 0.6, -45.6), Vector3(-2.0, PLAZA + 2.1, -44.6))
	o.tornear("piedra", PackedVector2Array([Vector2(0.5, 0.0), Vector2(0.68, 0.45), Vector2(0.62, 1.0), Vector2(0.38, 1.25), Vector2(0.0, 1.3)]), Vector3(-2.5, PLAZA + 2.05, -45.1), 10 if detalle else 5)
	if not detalle:
		return
	for i in 8:
		for j in 9:
			var x := -12.2 + i * 1.9
			var f := 36.6 + j * 1.9
			if (i + j) % 2 or not (Geometry2D.is_point_in_polygon(Vector2(x + 1.8, f), figura) and Geometry2D.is_point_in_polygon(Vector2(x + 1.8, f + 1.8), figura) and Geometry2D.is_point_in_polygon(Vector2(x, f + 1.8), figura)):
				continue
			o.caja("cantera", Vector3(x, PLAZA - 0.02, -f - 1.8), Vector3(x + 1.8, PLAZA + 0.012, -f))
	for s: float in [-3.4, 3.4]:
		_pasamanos(o, Vector3(-16.1, -0.2, -45 + s), Vector3(-12.5, PLAZA, -45 + s))
	# Setos en los bordes.
	o.caja("toldo_verde", Vector3(-12.2, PLAZA, -40.6), Vector3(-11.4, PLAZA + 0.7, -36.0))
	o.caja("toldo_verde", Vector3(-9.0, PLAZA, -53.4), Vector3(-1.0, PLAZA + 0.7, -52.7))
	for k in 4:
		_maceta(o, Vector3(-7.5 + k * 2.2, PLAZA, -37.2), 40 + k)


## Escalinata que baja de la loma a la calle, con descanso a media ladera.
static func _escalinata(o: Obra, detalle: bool) -> void:
	const PIE := Vector3(80.1, -11.85, 32.0)
	const QUIEBRE := Vector3(78.0, -9.55, 22.5)
	const VUELTA := Vector3(77.9, -9.1, 9.0)
	const CIMA := Vector3(59.0, -4.1, 8.15)
	_tramo(o, "cantera", PIE, QUIEBRE, 3.6, detalle)
	_tramo(o, "cantera", QUIEBRE, VUELTA, 3.6, detalle)
	_tramo(o, "cantera", VUELTA, CIMA, 3.6, detalle)
	o.caja("cantera", Vector3(76.2, -11.0, 7.2), Vector3(79.7, VUELTA.y + 0.01, 10.8))
	# Bordes verdes que contienen el jardín.
	for par: Array in [[PIE, QUIEBRE], [QUIEBRE, VUELTA], [VUELTA, CIMA]]:
		var a: Vector3 = par[0]
		var b: Vector3 = par[1]
		var lado := (b - a).cross(Vector3.UP).normalized() * 1.95
		for s: float in [-1.0, 1.0]:
			o.lugar = Transform3D.IDENTITY
			if s > 0.0 and b == CIMA or s < 0.0 and a == PIE:
				o.barra("toldo_verde", a + lado * s + Vector3.DOWN * 0.7, b + lado * s + Vector3.DOWN * 0.7, 0.28, 1.15)
			if detalle:
				_pasamanos(o, a + lado * s * 0.86 + Vector3.UP * 0.1, b + lado * s * 0.86 + Vector3.UP * 0.05)
	if not detalle:
		return
	# Luminarias de dos brazos.
	for p: Vector3 in [Vector3(82.0, -10.6, 24.0), Vector3(75.0, -8.4, 5.6), Vector3(66.0, -6.0, 5.4)]:
		o.lugar = Transform3D.IDENTITY
		o.tornear("mosaico_verde", PackedVector2Array([Vector2(0.09, -0.8), Vector2(0.05, 5.2)]), p, 6)
		for s: float in [-1.0, 1.0]:
			o.barra("poste", p + Vector3.UP * 5.1, p + Vector3(s * 1.1, 5.7, 0), 0.22, 0.07)
			o.caja("farol", p + Vector3(s * 0.75 - 0.2, 5.4, -0.08), p + Vector3(s * 0.75 + 0.2, 5.44, 0.08))


## Estela de piedra con el nombre, al pie de la escalinata.
static func _estela(o: Obra, detalle: bool) -> void:
	var frente := Vector3(0.22, 0, 0.976).normalized()
	o.lugar = Transform3D(Basis(Vector3.UP.cross(frente), Vector3.UP, frente), Vector3(84.0, -12.6, 30.6))
	o.caja("placa_concreto", Vector3(-1.9, -1.8, -0.8), Vector3(1.9, 0.35, 0.9))
	o.extruir("placa_concreto", PackedVector2Array([Vector2(-1.45, 0.3), Vector2(1.55, 0.3), Vector2(1.3, 4.9), Vector2(-1.3, 5.1)]), -0.3, 0.3)
	if not detalle:
		return
	for y: float in [1.2, 2.15, 3.1, 4.05]:
		o.caja("piedra", Vector3(-1.36, y, 0.29), Vector3(1.42, y + 0.02, 0.306))
	o.letrero("farol", "Universidad", Vector3(0.0, 2.9, 0.33), 0.3, 0.06)
	o.letrero("farol", "Veracruzana", Vector3(0.0, 2.48, 0.33), 0.3, 0.06)
	o.letrero("farol", "Rectoría", Vector3(0.0, 1.95, 0.33), 0.42, 0.06)
	# Flor de lis simplificada.
	for s: float in [-1.0, 1.0]:
		o.extruir("mosaico_verde", PackedVector2Array([Vector2(0.06 * s, 3.55), Vector2(0.5 * s, 4.0), Vector2(0.52 * s, 4.3), Vector2(0.34 * s, 4.38), Vector2(0.3 * s, 4.1), Vector2(0.06 * s, 3.85)]), 0.28, 0.36)
	o.extruir("toldo_verde", PackedVector2Array([Vector2(0.0, 3.4), Vector2(0.2, 4.1), Vector2(0.0, 4.65), Vector2(-0.2, 4.1)]), 0.28, 0.39)

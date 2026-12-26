extends RefCounted
## Parque Juárez, en el centro de Xalapa: mirador, escalinatas, balaustradas,
## jardineras, fuente, monumentos y el juego de Quetzalcóatl.
##
## Planta de OpenStreetMap y alturas del LiDAR de INEGI. Las formas se hicieron a
## mano viendo fotografías de Wikimedia Commons; sus medidas son estimadas. Los
## árboles, caminos, bancas y faroles los pone el resto de la ciudad.

const Obra := preload("res://landmarks/comun.gd")

# x = este - 717850, z = 2160400 - norte; y son metros sobre 1380.
const ESTE := 717850.0
const NORTE := 2160400.0
const ALTURA := 1380.0
const ROTACION_Y := 0.0
## El restaurante que queda debajo del mirador.
const REEMPLAZA: Array[String] = ["way/659857838"]
## Suelo ocupado, en (x, norte): el pipeline no pone ahí coches, faroles ni árboles.
const DESPEJA: Array[Array] = [
	# Mirador y cuerpo de abajo.
	[Vector2(-0.1, -53.6), Vector2(-2.9, 0.6), Vector2(-44.8, -0.5), Vector2(-44.1, -10.6), Vector2(-23.9, -10.0), Vector2(-22.0, -54.6)],
	[Vector2(-21.5, -66.4), Vector2(-10.1, -65.7), Vector2(-10.3, -60.0), Vector2(-4.9, -59.8), Vector2(-5.1, -53.9), Vector2(-21.8, -54.6)],
	# Escalinatas, con paso libre al pie y arriba.
	[Vector2(77.1, -24.1), Vector2(61.7, 1.6), Vector2(55.9, -1.9), Vector2(71.2, -27.6)],
	[Vector2(84.0, -14.9), Vector2(87.0, 5.0), Vector2(83.2, 5.6), Vector2(80.3, -14.4)],
	[Vector2(-46.1, 4.1), Vector2(-47.2, 27.8), Vector2(-51.0, 27.6), Vector2(-49.9, 3.9)],
	[Vector2(91.0, 28.6), Vector2(88.5, 61.5), Vector2(85.2, 61.3), Vector2(87.6, 28.4)],
	[Vector2(14.4, -18.9), Vector2(13.9, -2.3), Vector2(10.7, -2.3), Vector2(11.2, -18.9)],
	# Quetzalcóatl, fuente y monumentos.
	[Vector2(40.9, -22.1), Vector2(63.7, -19.3), Vector2(63.0, -13.4), Vector2(40.2, -16.1)],
	[Vector2(66.2, 59.7), Vector2(70.6, 59.7), Vector2(70.6, 64.1), Vector2(66.2, 64.1)],
	[Vector2(43.8, 56.0), Vector2(49.6, 56.0), Vector2(49.6, 61.8), Vector2(43.8, 61.8)],
	[Vector2(-11.6, 50.2), Vector2(-8.6, 50.2), Vector2(-8.6, 53.2), Vector2(-11.6, 53.2)],
]

const CERCA := 150.0
const CREMA := "muro_durazno"
const PISO := "cantera"
const TERRAZA := 6.0

## En (x, norte), como pide `levantar`.
const MIRADOR: Array[Vector2] = [Vector2(-0.1, -53.6), Vector2(-2.9, 0.6), Vector2(-44.8, -0.5),
	Vector2(-44.1, -10.6), Vector2(-23.9, -10.0), Vector2(-22.0, -54.6)]
## Parte maciza. El ala poniente va hueca: ahí está `pinacoteca_diego_rivera.gd`.
const MACIZO: Array[Vector2] = [Vector2(-0.1, -53.6), Vector2(-2.9, 0.6), Vector2(-24.2, 0.04), Vector2(-23.9, -10.0), Vector2(-22.0, -54.6)]
const BAJO_MIRADOR: Array[Vector2] = [Vector2(-21.5, -66.4), Vector2(-10.1, -65.7), Vector2(-10.3, -60.0),
	Vector2(-4.9, -59.8), Vector2(-5.1, -53.9), Vector2(-21.8, -54.6)]

## Pretiles bajos de los jardines, abiertos donde cruza un sendero.
const JARDINERAS: Array[Array] = [
	[Vector3(55.5, 1.89, -8.5), Vector3(49.4, 2.78, -8.2), Vector3(43.2, 3.27, -7.9), Vector3(37.1, 3.68, -7.6), Vector3(36.8, 4.18, -13.9), Vector3(36.5, 4.75, -20.2),
		Vector3(36.2, 5.47, -26.5), Vector3(42.5, 5.12, -26.8), Vector3(48.7, 4.08, -27.1), Vector3(54.9, 3.03, -27.4), Vector3(55.1, 2.72, -21.1), Vector3(55.3, 2.36, -14.8),
		Vector3(55.5, 1.89, -8.5)],
	[Vector3(-1.8, 5.39, -22.7), Vector3(5.5, 5.18, -23.0), Vector3(12.7, 5.06, -23.3), Vector3(13.1, 4.65, -17.5), Vector3(13.5, 4.23, -11.7), Vector3(9.8, 4.27, -11.5),
		Vector3(10.2, 3.91, -6.4), Vector3(4.8, 4.06, -6.2), Vector3(-0.6, 4.25, -5.9), Vector3(-1.0, 4.63, -11.5), Vector3(-1.4, 5.01, -17.1), Vector3(-1.8, 5.39, -22.7)],
	[Vector3(-36.4, 5.17, -50.8), Vector3(-36.9, 4.66, -58.6), Vector3(-37.3, 4.18, -66.5)],
	[Vector3(-35.0, 5.86, -31.0), Vector3(-35.3, 5.86, -31.4), Vector3(-35.6, 5.89, -36.9), Vector3(-36.0, 5.64, -42.5), Vector3(-36.3, 5.33, -48.1)],
	[Vector3(-35.1, 4.32, -68.4), Vector3(-32.0, 4.49, -71.0), Vector3(-25.8, 4.70, -71.6), Vector3(-19.7, 4.89, -72.1), Vector3(-13.6, 5.10, -72.7)],
	[Vector3(-7.6, 5.96, -29.5), Vector3(-13.7, 6.11, -29.1), Vector3(-19.7, 6.06, -28.6), Vector3(-25.7, 5.93, -28.2), Vector3(-31.7, 5.82, -27.8), Vector3(-33.1, 5.83, -29.1)],
	[Vector3(-10.9, 5.20, -73.0), Vector3(-5.1, 5.39, -73.5), Vector3(0.7, 5.59, -74.1), Vector3(6.5, 5.62, -74.6), Vector3(9.2, 5.58, -72.4)],
	[Vector3(12.6, 5.75, -33.4), Vector3(11.0, 5.61, -30.9), Vector3(3.0, 5.75, -30.3), Vector3(-4.9, 5.89, -29.7)],
	[Vector3(10.9, 5.57, -70.3), Vector3(11.6, 5.65, -63.1), Vector3(12.2, 5.79, -55.8)],
	[Vector3(12.5, 5.85, -53.1), Vector3(13.0, 5.90, -47.3), Vector3(13.5, 5.92, -41.5), Vector3(14.1, 5.86, -35.7), Vector3(14.0, 5.85, -35.7)],
	[Vector3(25.1, 5.85, -57.5), Vector3(24.2, 5.67, -65.0), Vector3(23.3, 5.53, -72.6)],
	[Vector3(24.4, 5.66, -75.1), Vector3(25.3, 5.74, -76.7), Vector3(31.5, 5.81, -77.3), Vector3(37.7, 5.85, -77.8), Vector3(43.9, 5.88, -78.4)],
	[Vector3(27.6, 5.79, -37.2), Vector3(27.6, 5.80, -37.3), Vector3(26.9, 5.87, -43.1), Vector3(26.2, 5.87, -49.0), Vector3(25.5, 5.87, -54.8)],
	[Vector3(47.2, 5.02, -34.9), Vector3(41.7, 5.52, -34.6), Vector3(36.2, 5.69, -34.3), Vector3(30.7, 5.71, -33.9), Vector3(29.5, 5.74, -35.2)],
	[Vector3(46.6, 5.90, -78.7), Vector3(52.5, 5.89, -79.2), Vector3(58.4, 5.86, -79.8), Vector3(64.3, 5.85, -80.3), Vector3(66.0, 5.88, -78.6)],
	[Vector3(67.1, 1.77, -36.2), Vector3(67.0, 1.78, -36.2), Vector3(61.3, 2.72, -35.8), Vector3(55.6, 3.66, -35.5), Vector3(49.9, 4.60, -35.1)],
	[Vector3(67.9, 5.90, -76.7), Vector3(68.9, 5.90, -75.6), Vector3(69.2, 5.97, -70.1), Vector3(69.6, 5.87, -64.7)],
	[Vector3(69.9, 5.62, -59.3), Vector3(70.3, 4.77, -52.7), Vector3(70.6, 3.40, -46.0), Vector3(71.0, 1.91, -39.4), Vector3(69.2, 1.75, -37.9)],
	[Vector3(-23.1, 4.77, -4.9), Vector3(-29.7, 4.62, -4.6), Vector3(-36.3, 3.71, -4.3), Vector3(-37.0, 5.51, -12.3), Vector3(-37.7, 5.56, -20.2)],
	[Vector3(-35.0, 5.64, -21.8), Vector3(-27.1, 5.83, -22.2), Vector3(-19.2, 5.96, -22.6), Vector3(-11.3, 5.78, -23.0)],
	[Vector3(-8.6, 5.59, -21.7), Vector3(-8.1, 5.23, -16.3), Vector3(-7.6, 4.86, -11.0), Vector3(-7.1, 4.50, -5.7), Vector3(-13.8, 4.72, -5.4), Vector3(-20.4, 4.77, -5.1)],
]
## Orilla de la calle Enríquez, con el paso abierto al centro.
const ORILLAS: Array[Array] = [
	[Vector3(-35.0, 4.28, -70.6), Vector3(-29.5, 4.66, -71.6), Vector3(-24.0, 4.84, -72.4), Vector3(-18.5, 5.0, -73.2), Vector3(-13.0, 5.16, -73.9),
		Vector3(-7.5, 5.33, -74.5), Vector3(-2.0, 5.51, -75.2), Vector3(3.5, 5.65, -75.8), Vector3(9.0, 5.59, -76.4)],
	[Vector3(23.0, 5.69, -78.4), Vector3(28.3, 5.79, -78.9), Vector3(33.7, 5.83, -79.4), Vector3(39.0, 5.85, -80.0), Vector3(44.3, 5.88, -80.6),
		Vector3(49.7, 5.89, -81.1), Vector3(55.0, 5.86, -81.7), Vector3(60.3, 5.85, -82.2)],
]
## Pie, arranque de arriba y ancho.
const ESCALERAS: Array[Array] = [
	[Vector3(72.6, -4.1, 23.3), Vector3(59.8, 1.1, 1.9), 6.0],
	[Vector3(82.6, -4.4, 11.7), Vector3(84.8, -3.35, -3.3), 3.0],
	[Vector3(-48.1, 1.4, -7.0), Vector3(-49.0, 3.3, -25.7), 3.0],
	[Vector3(89.1, -1.3, -31.5), Vector3(87.0, 3.8, -59.4), 2.6],
	[Vector3(12.7, 1.95, 15.9), Vector3(12.4, 3.2, 4.3), 2.4],
]


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "ParqueJuarez"
	for detalle: bool in [true, false]:
		var parte := MeshInstance3D.new()
		parte.name = "Cerca" if detalle else "Lejos"
		parte.mesh = construir(detalle).malla(materiales)
		if detalle:
			parte.visibility_range_end = CERCA
		else:
			parte.visibility_range_begin = CERCA
		raiz.add_child(parte)
	return raiz


static func construir(detalle: bool) -> Obra:
	var o := Obra.new()
	_mirador(o, detalle)
	for e: Array in ESCALERAS:
		_escalera(o, e[0], e[1], e[2], detalle)
	for orilla: Array in ORILLAS:
		_balaustrada(o, orilla, detalle)
	if detalle:
		for contorno: Array in JARDINERAS:
			for k in contorno.size() - 1:
				var largo := _tramo(o, contorno[k], contorno[k + 1])
				o.caja(CREMA, Vector3(-0.14, -0.5, -0.14), Vector3(largo + 0.14, 0.42, 0.14))
				o.caja("moldura_blanca", Vector3(-0.18, 0.42, -0.18), Vector3(largo + 0.18, 0.5, 0.18))
	_fuente(o, Vector3(68.4, 5.75, -61.9), detalle)
	_monumento(o, Vector3(46.7, 5.9, -58.9), true, detalle)
	_monumento(o, Vector3(-10.1, 5.8, -51.7), false, detalle)
	_quetzalcoatl(o, detalle)
	o.lugar = Transform3D.IDENTITY
	return o


## Pone el eje x de `a` hacia `b`, con su pendiente; y sigue vertical.
static func _tramo(o: Obra, a: Vector3, b: Vector3) -> float:
	var d := b - a
	var largo := Vector2(d.x, d.z).length()
	var x := d / largo
	o.lugar = Transform3D(Basis(x, Vector3.UP, Vector3(-x.z, 0, x.x)), a)
	return largo


static func _balaustrada(o: Obra, puntos: Array, detalle: bool, copas := false) -> void:
	for k in puntos.size() - 1:
		var largo := _tramo(o, puntos[k], puntos[k + 1])
		if detalle:
			o.caja(CREMA, Vector3(0, -0.8, -0.16), Vector3(largo, 0.02, 0.16))
			o.balaustrada(CREMA, 0.25, largo - 0.25, 0.0, 0.0, 0.95, 0.42)
		else:
			o.caja(CREMA, Vector3(0, -0.8, -0.12), Vector3(largo, 0.95, 0.12))
	for p: Vector3 in puntos:
		o.lugar = Transform3D(Basis.IDENTITY, p)
		if not detalle:
			if copas:
				o.caja(CREMA, Vector3(-0.3, 0, -0.3), Vector3(0.3, 1.9, 0.3))
			continue
		o.caja(CREMA, Vector3(-0.28, -0.8, -0.28), Vector3(0.28, 1.05, 0.28))
		o.caja(CREMA, Vector3(-0.35, 1.05, -0.35), Vector3(0.35, 1.16, 0.35))
		if copas:
			o.tornear(CREMA, PackedVector2Array([Vector2(0.2, 1.16), Vector2(0.2, 1.24), Vector2(0.08, 1.32), Vector2(0.1, 1.44),
				Vector2(0.34, 1.62), Vector2(0.4, 1.8), Vector2(0.5, 1.86), Vector2(0.5, 1.92), Vector2(0.38, 1.9), Vector2(0.0, 1.78)]), Vector3.ZERO, 12)
	o.lugar = Transform3D.IDENTITY


static func _mirador(o: Obra, detalle: bool) -> void:
	o.lugar = Transform3D.IDENTITY
	o.levantar(CREMA, PackedVector2Array(BAJO_MIRADOR), -10.0, 1.2)
	o.levantar(CREMA, PackedVector2Array(MACIZO), -10.0, TERRAZA - 0.7)
	o.levantar(CREMA, PackedVector2Array(MIRADOR), TERRAZA - 0.7, TERRAZA - 0.35)
	o.levantar("moldura_blanca", Geometry2D.offset_polygon(PackedVector2Array(MIRADOR), 0.25)[0], TERRAZA - 0.35, TERRAZA - 0.1)
	o.levantar(PISO, PackedVector2Array(MIRADOR), TERRAZA - 0.1, TERRAZA)
	# La orilla norte se abre donde llega el camino del parque.
	const ACCESO := Vector2(-15.0, -8.0)
	var norte := func(x: float) -> Vector3: return Vector3(x, TERRAZA, -lerpf(-0.5, 0.6, (x + 44.8) / 41.9))
	var vuelta := [norte.call(ACCESO.y)]
	for k: int in [1, 0, 5, 4, 3, 2]:
		vuelta.append(Vector3(MIRADOR[k].x, TERRAZA, -MIRADOR[k].y))
	vuelta.append(norte.call(ACCESO.x))
	var puntos := [vuelta[0]]
	for k in vuelta.size() - 1:
		var partes := maxi(1, roundi((vuelta[k + 1] as Vector3).distance_to(vuelta[k]) / 6.5))
		for p in partes:
			puntos.append((vuelta[k] as Vector3).lerp(vuelta[k + 1], (p + 1.0) / partes))
	_balaustrada(o, puntos, detalle, true)
	var medio: Vector3 = norte.call((ACCESO.x + ACCESO.y) / 2.0)
	_escalera(o, medio + Vector3(0.1, -1.4, -3.4), medio + Vector3(0, 0, 0.05), 6.6, detalle)


static func _escalera(o: Obra, pie: Vector3, arriba: Vector3, ancho: float, detalle: bool) -> void:
	var sube := arriba.y - pie.y
	var largo := _tramo(o, Vector3(pie.x, pie.y, pie.z), Vector3(arriba.x, pie.y, arriba.z))
	var n := ceili(sube / 0.16) if detalle else 6
	for k in n:
		o.caja(PISO, Vector3(largo * k / n, sube * k / n - 1.0, -ancho / 2.0), Vector3(largo * (k + 1) / n, sube * (k + 1) / n, ancho / 2.0))
	var lado := o.lugar.basis.z * (ancho / 2.0 + 0.25)
	var partes := maxi(1, roundi(largo / 6.0))
	for s: float in [-1.0, 1.0]:
		var puntos := []
		for k in partes + 1:
			puntos.append(pie.lerp(arriba, float(k) / partes) + lado * s + Vector3(0, 0.1, 0))
		_balaustrada(o, puntos, detalle)


## Pila redonda de azulejo con una taza de hierro al centro.
static func _fuente(o: Obra, p: Vector3, detalle: bool) -> void:
	o.lugar = Transform3D(Basis.IDENTITY, p)
	var lados := 32 if detalle else 10
	o.tornear("piedra", PackedVector2Array([Vector2(2.0, -0.5), Vector2(2.0, 0.14), Vector2(1.5, 0.16)]), Vector3.ZERO, lados)
	o.tornear("moldura_blanca", PackedVector2Array([Vector2(1.55, 0.14), Vector2(1.55, 0.5)]), Vector3.ZERO, lados)
	o.tornear("piedra", PackedVector2Array([Vector2(1.55, 0.5), Vector2(1.62, 0.5), Vector2(1.62, 0.62), Vector2(1.3, 0.62), Vector2(1.3, 0.38)]), Vector3.ZERO, lados)
	o.tornear("vidrio", PackedVector2Array([Vector2(1.32, 0.45), Vector2(0.0, 0.451)]), Vector3.ZERO, lados)
	o.tornear("herreria", PackedVector2Array([Vector2(0.34, 0.3), Vector2(0.36, 0.55), Vector2(0.2, 0.68), Vector2(0.17, 0.95), Vector2(0.2, 1.05),
		Vector2(0.09, 1.12), Vector2(0.12, 1.22), Vector2(0.5, 1.36), Vector2(0.56, 1.42), Vector2(0.48, 1.42), Vector2(0.0, 1.32)]), Vector3.ZERO, 16 if detalle else 6)


## Busto en pedestal. El `redondo` va dentro de una glorieta con pretil bajo.
static func _monumento(o: Obra, p: Vector3, redondo: bool, detalle: bool) -> void:
	o.lugar = Transform3D(Basis.IDENTITY, p)
	var figura := "moldura_blanca" if redondo else "bronce"
	var arriba := 3.3 if redondo else 3.2
	if redondo:
		o.tornear(CREMA, PackedVector2Array([Vector2(2.7, -0.4), Vector2(2.7, 0.34), Vector2(2.4, 0.34), Vector2(2.4, 0.1)]), Vector3.ZERO, 32 if detalle else 10)
		o.caja("moldura_blanca", Vector3(-0.8, -0.4, -0.8), Vector3(0.8, 0.3, 0.8))
		o.caja("zocalo_rojo", Vector3(-0.68, 0.3, -0.68), Vector3(0.68, 0.45, 0.68))
		# Cuatro caras que se cierran hacia arriba.
		o.tornear(CREMA, PackedVector2Array([Vector2(0.85, 0.45), Vector2(0.48, 3.0)]), Vector3.ZERO, 4, false)
		o.caja("moldura_blanca", Vector3(-0.46, 3.0, -0.46), Vector3(0.46, 3.14, 0.46))
		o.caja("piedra", Vector3(-0.36, 3.14, -0.36), Vector3(0.36, 3.3, 0.36))
	else:
		o.caja("moldura_blanca", Vector3(-1.2, -0.4, -1.2), Vector3(1.2, 0.35, 1.2))
		o.caja("piedra", Vector3(-0.75, 0.35, -0.75), Vector3(0.75, 0.62, 0.75))
		o.caja("piedra", Vector3(-0.55, 0.62, -0.55), Vector3(0.55, 0.95, 0.55))
		o.caja(CREMA, Vector3(-0.4, 0.95, -0.4), Vector3(0.4, 2.75, 0.4))
		o.caja("moldura_blanca", Vector3(-0.5, 2.75, -0.5), Vector3(0.5, 3.2, 0.5))
	if not detalle:
		o.caja(figura, Vector3(-0.25, arriba, -0.15), Vector3(0.25, arriba + 0.85, 0.15))
		return
	if not redondo:
		o.caja("bronce", Vector3(-0.28, 1.6, 0.4), Vector3(0.28, 2.3, 0.44))
	o.lugar = Transform3D(Basis.IDENTITY, p + Vector3(0, arriba, 0))
	o.extruir(figura, PackedVector2Array([Vector2(-0.15, 0), Vector2(0.15, 0), Vector2(0.3, 0.12), Vector2(0.42, 0.3), Vector2(0.38, 0.44), Vector2(0.14, 0.54),
		Vector2(-0.14, 0.54), Vector2(-0.38, 0.44), Vector2(-0.42, 0.3), Vector2(-0.3, 0.12)]), -0.15, 0.17)
	o.tornear(figura, PackedVector2Array([Vector2(0.12, 0.45), Vector2(0.1, 0.72)]), Vector3.ZERO, 10)
	o.tornear(figura, _bola(0.165, 0.21, 7), Vector3(0, 0.62, 0.03), 14)
	o.caja(figura, Vector3(-0.025, 0.76, 0.17), Vector3(0.025, 0.86, 0.225))


static func _bola(radio: float, medio_alto: float, pasos: int) -> PackedVector2Array:
	var perfil := PackedVector2Array()
	for k in pasos + 1:
		var g := lerpf(-PI / 2.0, PI / 2.0, float(k) / pasos)
		perfil.append(Vector2(maxf(radio * cos(g), 0.0), medio_alto * (1.0 + sin(g))))
	return perfil


## Tubo a lo largo de `camino`, con un radio por punto.
static func _tubo(o: Obra, material: String, camino: PackedVector3Array, radios: PackedFloat32Array, lados: int) -> void:
	var anillos := []
	for k in camino.size():
		var t := (camino[mini(k + 1, camino.size() - 1)] - camino[maxi(k - 1, 0)]).normalized()
		var s := t.cross(Vector3.UP).normalized()
		anillos.append([s, s.cross(t)])
	for k in camino.size() - 1:
		for l in lados:
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			for e: Vector2i in [Vector2i(k, l), Vector2i(k, l + 1), Vector2i(k + 1, l + 1), Vector2i(k + 1, l)]:
				var g := TAU * e.y / lados
				var afuera: Vector3 = anillos[e.x][0] * cos(g) + anillos[e.x][1] * sin(g)
				n.append(afuera)
				p.append(camino[e.x] + afuera * radios[e.x])
			if (p[1] - p[0]).cross(p[2] - p[0]).dot(n[0]) > 0.0:
				o.tri(material, p[0], p[1], p[2], [n[0], n[1], n[2]])
				o.tri(material, p[0], p[2], p[3], [n[0], n[2], n[3]])
			else:
				o.tri(material, p[0], p[2], p[1], [n[0], n[2], n[1]])
				o.tri(material, p[0], p[3], p[2], [n[0], n[3], n[2]])


## Juego infantil: serpiente emplumada con resbaladilla en la boca y la cola
## enroscada en postes. Mira a -x.
static func _quetzalcoatl(o: Obra, detalle: bool) -> void:
	var suelo := Transform3D(Basis(Vector3.UP, 0.12), Vector3(45.5, -0.75, 18.5))
	o.lugar = suelo
	const ROJO := "cupula_roja"
	const VERDE := "mosaico_verde"
	# Resbaladilla.
	var perfil := PackedVector2Array([Vector2(-5.6, 0.12), Vector2(-4.9, 0.18), Vector2(-1.2, 1.75), Vector2(-1.2, 1.6), Vector2(-4.8, 0.0), Vector2(-5.6, -0.05)])
	o.extruir(ROJO, perfil, -0.42, 0.42)
	for z: float in [-0.5, 0.42]:
		var borde := PackedVector2Array([Vector2(-5.6, 0.3), Vector2(-4.9, 0.42), Vector2(-1.2, 2.0), Vector2(-1.2, 1.55), Vector2(-4.8, -0.05), Vector2(-5.6, -0.1)])
		o.extruir(ROJO, borde, z, z + 0.08)
	# Mandíbula, cráneo y piedra que los carga.
	o.extruir(ROJO, PackedVector2Array([Vector2(-1.9, 1.45), Vector2(1.6, 1.3), Vector2(2.0, 1.6), Vector2(1.9, 2.0), Vector2(1.0, 1.82), Vector2(-1.9, 1.75)]), -0.8, 0.8)
	o.extruir(ROJO, PackedVector2Array([Vector2(1.1, 1.8), Vector2(2.0, 1.9), Vector2(2.6, 2.4), Vector2(2.3, 3.2), Vector2(1.2, 3.5), Vector2(-0.6, 3.05),
		Vector2(-1.5, 3.2), Vector2(-2.1, 2.95), Vector2(-2.0, 2.6), Vector2(-0.4, 2.55), Vector2(0.7, 2.3)]), -0.72, 0.72)
	for x: float in [0.9, 4.4]:
		o.tornear("zocalo_rojo", PackedVector2Array([Vector2(1.35, -1.6), Vector2(1.2, 0.5), Vector2(1.0, 1.35), Vector2(0.0, 1.45)]), Vector3(x, 0, 0), 7, false)
	# Colmillos, ojos, voluta y plumas, por los dos costados.
	for lado: float in [-1.0, 1.0]:
		if detalle:
			for x: float in [-1.6, -1.0, -0.45, 0.1]:
				o.lugar = suelo * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, 2.66, lado * 0.58))
				o.tornear("moldura_blanca", PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.14, 0.3), Vector2(0.0, 0.62)]), Vector3.ZERO, 8)
				o.lugar = suelo * Transform3D(Basis.IDENTITY, Vector3(x + 0.28, 1.72, lado * 0.58))
				o.tornear("moldura_blanca", PackedVector2Array([Vector2(0.14, 0.0), Vector2(0.11, 0.2), Vector2(0.0, 0.42)]), Vector3.ZERO, 8)
			var frente := Obra.DE_FRENTE if lado > 0.0 else Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
			o.lugar = suelo * Transform3D(frente, Vector3(0.35, 2.95, lado * 0.7))
			o.tornear("moldura_blanca", PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.3, 0.06), Vector2(0.17, 0.1), Vector2(0.0, 0.1)]), Vector3.ZERO, 14)
			o.tornear("sombra", PackedVector2Array([Vector2(0.17, 0.09), Vector2(0.1, 0.16), Vector2(0.0, 0.17)]), Vector3.ZERO, 12)
		o.lugar = suelo
		_voluta(o, VERDE, Vector2(1.75, 3.15), lado * 0.62, lado * 0.95, 22 if detalle else 8)
		for k in 3:
			var giro := Basis(Vector3.BACK, 0.25 - 0.3 * k) * Basis(Vector3.UP, -lado * 0.3)
			o.lugar = suelo * Transform3D(giro, Vector3(2.5, 2.75 - 0.42 * k, lado * 0.7))
			o.extruir(VERDE, PackedVector2Array([Vector2(0, -0.16), Vector2(0.7, -0.34), Vector2(1.5, -0.22), Vector2(2.1, 0.12), Vector2(1.4, 0.3), Vector2(0.6, 0.26), Vector2(0, 0.16)]), -0.05, 0.05)
	# Cuerpo ondulado que sale y entra del suelo, y la cola en espiral.
	o.lugar = suelo
	var camino := PackedVector3Array()
	var radios := PackedFloat32Array()
	var pasos := 44 if detalle else 14
	for k in pasos + 1:
		var t := float(k) / pasos
		camino.append(Vector3(2.0 + 11.5 * t, 0.6 + 1.9 * absf(cos(t * PI * 1.5)) - 1.0 * t, 1.7 * sin(t * PI * 2.0) * t))
		radios.append(lerpf(0.75, 0.5, t))
	var eje := Vector3(15.0, -1.0, 0.0)
	pasos = 52 if detalle else 16
	for k in range(1, pasos + 1):
		var t := float(k) / pasos
		var g := PI + TAU * 2.6 * t
		camino.append(eje + Vector3(1.5 * cos(g), 0.6 + 4.6 * t, 1.5 * sin(g)))
		radios.append(lerpf(0.5, 0.14, t))
	_tubo(o, "cantera", camino, radios, 12 if detalle else 5)
	for k in 5:
		var g := TAU * k / 5.0
		_tubo(o, "madera", PackedVector3Array([eje + Vector3(1.25 * cos(g), -1.0, 1.25 * sin(g)), eje + Vector3(0.75 * cos(g), 4.6 + 0.7 * (k % 3), 0.75 * sin(g))]),
			PackedFloat32Array([0.17, 0.12]), 7 if detalle else 4)


## Ceja enroscada, en un plano vertical entre z0 y z1.
static func _voluta(o: Obra, material: String, centro: Vector2, z0: float, z1: float, pasos: int) -> void:
	var antes := PackedVector2Array()
	for k in pasos + 1:
		var t := float(k) / pasos
		var rumbo := Vector2.from_angle(PI * 0.95 - TAU * 1.6 * t)
		var radio := lerpf(1.25, 0.16, sqrt(t))
		var par := PackedVector2Array([centro + rumbo * radio, centro + rumbo * maxf(radio - lerpf(0.3, 0.12, t), 0.02)])
		if k > 0:
			o.extruir(material, PackedVector2Array([antes[0], par[0], par[1], antes[1]]), minf(z0, z1), maxf(z0, z1))
		antes = par

extends RefCounted
## Parque de los Berros (Paseo Miguel Hidalgo), en Xalapa: glorieta del kiosco, con
## setos y bancas blancas, y el monumento a Hidalgo de la plaza norte.
##
## Los senderos vienen de Overture y el suelo, del LiDAR de INEGI. Lo demás se modeló
## viendo seis fotografías de Wikimedia Commons, con medidas estimadas. Son supuestos:
## el kiosco justo al centro de la glorieta, el lugar exacto del monumento (con un
## error de unos 3 m), el dibujo del piso y el acomodo de bancas y faroles.

const Obra := preload("res://landmarks/comun.gd")

# Centro de la glorieta. El frente mira a la plaza de Hidalgo, casi al norte.
const ESTE := 718577.0
const NORTE := 2160112.0
const ALTURA := 1352.5
const ROTACION_Y := 2.862
## La caja que el mapa trae en lugar del kiosco.
const REEMPLAZA: Array[String] = ["b4bbc407-ecdc-4923-b797-013908bb89c3"]
const DESPEJA: Array[Array] = [
	[Vector2(0.0, -15.6), Vector2(5.97, -14.41), Vector2(11.03, -11.03), Vector2(14.41, -5.97), Vector2(15.6, -0.0), Vector2(14.41, 5.97), Vector2(11.03, 11.03), Vector2(5.97, 14.41), Vector2(0.0, 15.6), Vector2(-5.97, 14.41), Vector2(-11.03, 11.03), Vector2(-14.41, 5.97), Vector2(-15.6, 0.0), Vector2(-14.41, -5.97), Vector2(-11.03, -11.03), Vector2(-5.97, -14.41)],
	[Vector2(1.5, -102.5), Vector2(10.5, -102.5), Vector2(10.5, -111.5), Vector2(1.5, -111.5)],
]
## El suelo de la glorieta baja parejo; el terreno tiene bordos de 10 cm.
const REBAJA: Array[Array] = [
	[Vector3(0.0, 0.281, 15.2), Vector3(5.82, 0.307, 14.04), Vector3(10.75, 0.286, 10.75), Vector3(14.04, 0.221, 5.82), Vector3(15.2, 0.123, 0.0), Vector3(14.04, 0.006, -5.82), Vector3(10.75, -0.112, -10.75), Vector3(5.82, -0.213, -14.04), Vector3(0.0, -0.281, -15.2), Vector3(-5.82, -0.307, -14.04), Vector3(-10.75, -0.286, -10.75), Vector3(-14.04, -0.221, -5.82), Vector3(-15.2, -0.123, -0.0), Vector3(-14.04, -0.006, 5.82), Vector3(-10.75, 0.112, 10.75), Vector3(-5.82, 0.213, 14.04)],
]

const CERCA := 170.0
const ROSA := "muro_durazno"
const GRIS := "muro_perla"
const HIERRO := "hierro_verde"
const BLANCO := "moldura_blanca"
const PIEDRA := "cantera"
## Inclinación del suelo hacia x y hacia z.
const PENDIENTE := Vector2(0.0081, 0.0185)
const SUELO := 0.1
const RADIO := 13.75
## Rumbo de los cuatro senderos que llegan, medido de z hacia x.
const ENTRADAS: Array[float] = [-0.035, 1.667, -2.978, -1.676]
const PISO := 2.85
const ALERO := 6.05
const HIDALGO := Vector3(6.0, 2.75, 107.0)


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "ParqueLosBerros"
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
	_glorieta(o, detalle)
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(0, SUELO, 0))
	_kiosco(o, detalle)
	_monumento(o, detalle)
	o.lugar = Transform3D.IDENTITY
	return o


## Ejes que siguen la pendiente del suelo; y sigue vertical.
static func _suelo() -> Transform3D:
	return Transform3D(Basis(Vector3(1, PENDIENTE.x, 0), Vector3.UP, Vector3(0, PENDIENTE.y, 1)), Vector3.ZERO)


## Punto de la glorieta, girado hacia el centro.
static func _hacia_el_centro(rumbo: float, radio: float) -> Transform3D:
	var p := Vector3(sin(rumbo) * radio, 0, cos(rumbo) * radio)
	return Transform3D(Basis(Vector3.UP, rumbo + PI), _suelo() * p)


## Distancia a lo largo del borde hasta la entrada más cercana.
static func _a_la_entrada(rumbo: float) -> float:
	var menor := INF
	for e in ENTRADAS:
		menor = minf(menor, absf(angle_difference(rumbo, e)) * RADIO)
	return menor


static func _gajo(g0: float, g1: float, r0: float, r1: float) -> PackedVector2Array:
	var salida := PackedVector2Array()
	for p: Vector2 in [Vector2(g0, r0), Vector2(g0, r1), Vector2(g1, r1), Vector2(g1, r0)]:
		salida.append(Vector2(sin(p.x), -cos(p.x)) * p.y)
	return salida


static func _glorieta(o: Obra, detalle: bool) -> void:
	const FRANJA := 0.035
	o.lugar = _suelo()
	# Piso de laja con anillos y ocho franjas claras que salen del kiosco.
	var anillos: Array[float] = [3.6, 6.6, 7.1, 10.2, 10.7, RADIO]
	for k in 8:
		var g := k * PI / 4.0
		for a in anillos.size() - 1:
			var r0 := anillos[a]
			var r1 := anillos[a + 1]
			var claro := FRANJA * 8.0 / r0
			_losa(o, PIEDRA, g - claro, g + claro, r0, r1, FRANJA * 8.0 / r1)
			for q in 4:
				var g0 := lerpf(g + claro, g + PI / 4.0 - claro, q / 4.0)
				var g1 := lerpf(g + claro, g + PI / 4.0 - claro, (q + 1) / 4.0)
				var h0 := lerpf(g + FRANJA * 8.0 / r1, g + PI / 4.0 - FRANJA * 8.0 / r1, q / 4.0)
				var h1 := lerpf(g + FRANJA * 8.0 / r1, g + PI / 4.0 - FRANJA * 8.0 / r1, (q + 1) / 4.0)
				_cuatro(o, "laja" if a % 2 == 0 else PIEDRA, g0, g1, h0, h1, r0, r1)
	o.tornear(PIEDRA, PackedVector2Array([Vector2(RADIO, -0.6), Vector2(RADIO, SUELO)]), Vector3.ZERO, 40, false)
	# Guarnición y seto, abiertos donde entra cada sendero.
	var n := 72 if detalle else 24
	for k in n:
		var g0 := TAU * k / n
		var g1 := TAU * (k + 1) / n
		if _a_la_entrada((g0 + g1) / 2.0) < 1.9:
			continue
		o.levantar("placa_concreto", _gajo(g0, g1, RADIO - 0.05, RADIO + 0.2), -0.6, 0.32)
		o.levantar("hoja_maceta", _gajo(g0, g1, RADIO + 0.35, RADIO + 1.15), -0.4, 0.72 + 0.05 * sin(k * 2.4))
	for k in 24:
		var g := TAU * (k + 0.5) / 24.0
		if _a_la_entrada(g) < 2.7:
			continue
		if detalle:
			o.lugar = _hacia_el_centro(g, RADIO - 0.6)
			_banca(o)
		if k % 4 == 1:
			o.lugar = _hacia_el_centro(g + TAU / 48.0, RADIO + 0.75)
			_farol(o)
	o.lugar = Transform3D.IDENTITY


static func _losa(o: Obra, material: String, g0: float, g1: float, r0: float, r1: float, claro: float) -> void:
	var g := (g0 + g1) / 2.0
	_cuatro(o, material, g0, g1, g - claro, g + claro, r0, r1)


## Cara de piso entre dos radios; `g` son los rumbos de adentro y `h`, los de afuera.
static func _cuatro(o: Obra, material: String, g0: float, g1: float, h0: float, h1: float, r0: float, r1: float) -> void:
	o.cuadro(material, Vector3(sin(g0) * r0, SUELO, cos(g0) * r0), Vector3(sin(h0) * r1, SUELO, cos(h0) * r1),
		Vector3(sin(h1) * r1, SUELO, cos(h1) * r1), Vector3(sin(g1) * r0, SUELO, cos(g1) * r0))


## Aro plano de hierro en el plano xy.
static func _aro(o: Obra, material: String, centro: Vector3, radio: Vector2, grueso: float, desde := 0.0, hasta := TAU, pasos := 9) -> void:
	for k in pasos:
		var u := Vector2.from_angle(lerpf(desde, hasta, float(k) / pasos))
		var v := Vector2.from_angle(lerpf(desde, hasta, float(k + 1) / pasos))
		var c := Vector2(centro.x, centro.y)
		var adentro := radio - Vector2.ONE * grueso
		o.extruir(material, PackedVector2Array([c + u * adentro, c + u * radio, c + v * radio, c + v * adentro]), centro.z - grueso / 2.0, centro.z + grueso / 2.0)


## Banca de hierro colado, blanca, con respaldo de tres arcos calados.
static func _banca(o: Obra) -> void:
	for k in 4:
		o.caja(BLANCO, Vector3(-0.78, SUELO + 0.42, -0.2 + k * 0.12), Vector3(0.78, SUELO + 0.45, -0.11 + k * 0.12))
	for x: float in [-0.74, 0.0, 0.74]:
		for z: float in [-0.18, 0.2]:
			o.caja(BLANCO, Vector3(x - 0.025, SUELO, z), Vector3(x + 0.025, SUELO + 0.42, z + 0.05))
		o.caja(BLANCO, Vector3(x - 0.025, SUELO + 0.45, -0.23), Vector3(x + 0.025, SUELO + 0.8, -0.19))
	for x: float in [-0.75, 0.75]:
		o.caja(BLANCO, Vector3(x - 0.03, SUELO + 0.64, -0.2), Vector3(x + 0.03, SUELO + 0.68, 0.22))
	for k in 3:
		var alto := 0.3 if k == 1 else 0.24
		_aro(o, BLANCO, Vector3(-0.5 + k * 0.5, SUELO + 0.6, -0.21), Vector2(0.25, alto + 0.06), 0.04, 0.0, PI, 7)
		_aro(o, BLANCO, Vector3(-0.5 + k * 0.5, SUELO + 0.66, -0.21), Vector2(0.12, 0.12), 0.03, 0.0, TAU, 7)
		o.caja(BLANCO, Vector3(-0.75 + k * 0.5, SUELO + 0.56, -0.225), Vector3(-0.25 + k * 0.5, SUELO + 0.6, -0.195))


static func _farol(o: Obra) -> void:
	o.tornear(HIERRO, PackedVector2Array([Vector2(0.11, -0.4), Vector2(0.11, 0.7), Vector2(0.06, 0.8), Vector2(0.045, 4.6)]), Vector3.ZERO, 6)
	o.caja(HIERRO, Vector3(-0.2, 4.6, -0.12), Vector3(0.2, 4.68, 0.42))
	o.caja("farol", Vector3(-0.16, 4.55, -0.06), Vector3(0.16, 4.6, 0.38))


## Cara `k` del cuerpo bajo, que se cierra hacia arriba; el origen queda en el muro.
static func _cara(k: int, y: float) -> Transform3D:
	const INCLINA := 0.153
	var g := k * PI / 4.0
	var apotema := (4.25 - (y - 0.55) * 0.167) * cos(PI / 8.0)
	return Transform3D(Basis(Vector3.UP, g) * Basis(Vector3.RIGHT, -INCLINA), Vector3(sin(g) * apotema, y, cos(g) * apotema))


static func _kiosco(o: Obra, detalle: bool) -> void:
	var piso := o.lugar
	# Zócalo, muro en talud con hiladas y cornisa.
	o.tornear(GRIS, PackedVector2Array([Vector2(4.52, -0.6), Vector2(4.5, 0.4), Vector2(4.42, 0.43), Vector2(4.4, 0.5), Vector2(4.25, 0.56)]), Vector3.ZERO, 8, false)
	var muro := PackedVector2Array([Vector2(4.25, 0.55)])
	if detalle:
		for k in range(1, 6):
			var y := 0.55 + k * 0.345
			var r := 4.25 - (y - 0.55) * 0.167
			muro.append_array(PackedVector2Array([Vector2(r, y - 0.02), Vector2(r - 0.035, y - 0.012), Vector2(r - 0.035, y + 0.012), Vector2(r, y + 0.02)]))
	muro.append(Vector2(3.9, 2.62))
	o.tornear(ROSA, muro, Vector3.ZERO, 8, false)
	o.tornear(GRIS, PackedVector2Array([Vector2(3.9, 2.6), Vector2(3.98, 2.64), Vector2(3.98, 2.7), Vector2(4.1, 2.75), Vector2(4.1, PISO)]), Vector3.ZERO, 8, false)
	o.tornear("laja", PackedVector2Array([Vector2(4.1, PISO), Vector2(0, PISO)]), Vector3.ZERO, 8, false)
	for k in 8:
		if k == 1:
			# Puerta a la bodega: hueco oscuro con jambas grises.
			o.lugar = piso * _cara(k, 0.56)
			o.caja(GRIS, Vector3(-0.56, -0.56, -0.2), Vector3(0.56, 1.62, 0.03))
			o.caja("sombra", Vector3(-0.42, -0.5, -0.1), Vector3(0.42, 1.48, 0.04))
			continue
		o.lugar = piso * _cara(k, 1.35)
		_ventana(o, detalle)
	# Columnas, ménsulas, barandal y viga.
	const R := 3.72
	var medio := R * sin(PI / 8.0)
	for k in 8:
		var g := (k + 0.5) * PI / 4.0
		o.lugar = piso * Transform3D(Basis(Vector3.UP, g), Vector3(sin(g) * R, PISO, cos(g) * R))
		_columna(o, detalle)
		if detalle:
			_mensula(o, -PI / 2.0, 1.05)
			for lado: float in [-1.0, 1.0]:
				_mensula(o, (PI / 2.0 - lado * PI / 2.0) + lado * PI / 8.0, 0.85)
		o.lugar = piso * Transform3D(Basis(Vector3.UP, k * PI / 4.0), Vector3(sin(k * PI / 4.0), 0, cos(k * PI / 4.0)) * R * cos(PI / 8.0) + Vector3(0, PISO, 0))
		o.caja(HIERRO, Vector3(-medio, 3.08, -0.05), Vector3(medio, 3.24, 0.05))
		if detalle:
			o.barandal(-medio + 0.12, medio - 0.12, 0.0, 0.0, 0.98, 0.16)
			for q in 8:
				var x := lerpf(-medio + 0.3, medio - 0.3, q / 7.0)
				for y: float in [0.28, 0.72]:
					_aro(o, "herreria", Vector3(x, y, 0), Vector2(0.09, 0.09), 0.016, 0.0, TAU, 7)
		else:
			o.caja("herreria", Vector3(-medio, 0.9, -0.03), Vector3(medio, 0.98, 0.03))
	o.lugar = piso
	_techo(o, detalle)


static func _ventana(o: Obra, detalle: bool) -> void:
	const M := 0.42
	const ALTO := 0.56
	const G := 0.12
	o.lugar = o.lugar * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.01))
	var arco := func(ancho: float, y: float, sube: float) -> PackedVector2Array:
		var p := PackedVector2Array()
		for k in 7:
			var t := k / 3.0 - 1.0
			p.append(Vector2(-t * ancho, y + sube * (1.0 - t * t)))
		return p
	var hueco: PackedVector2Array = arco.call(M, ALTO, 0.1)
	hueco.append_array(PackedVector2Array([Vector2(-M, 0), Vector2(M, 0)]))
	o.extruir("sombra", hueco, -0.1, 0.02)
	var arriba: PackedVector2Array = arco.call(M + G, ALTO + G, 0.1)
	var abajo: PackedVector2Array = arco.call(M, ALTO, 0.1)
	for k in 6:
		o.extruir(GRIS, PackedVector2Array([abajo[k], arriba[k], arriba[k + 1], abajo[k + 1]]), -0.1, 0.07)
	for lado: float in [-1.0, 1.0]:
		o.extruir(GRIS, PackedVector2Array([Vector2(lado * M, 0), Vector2(lado * (M + G), 0), Vector2(lado * (M + G), ALTO + G), Vector2(lado * M, ALTO)]), -0.1, 0.07)
	o.caja(GRIS, Vector3(-M - G, -G, -0.1), Vector3(M + G, 0, 0.07))
	if detalle:
		for k in 5:
			var x := lerpf(-M, M, (k + 1) / 6.0)
			o.caja("herreria", Vector3(x - 0.012, 0, 0.02), Vector3(x + 0.012, ALTO + 0.06, 0.04))


## Columna de hierro colado: pedestal, anillo, fuste y capitel.
static func _columna(o: Obra, detalle: bool) -> void:
	if not detalle:
		o.tornear(HIERRO, PackedVector2Array([Vector2(0.11, 0), Vector2(0.09, 3.2)]), Vector3.ZERO, 4, false)
		return
	o.tornear(HIERRO, PackedVector2Array([Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0.14, 0.16), Vector2(0.14, 0.95)]), Vector3.ZERO, 8, false)
	o.tornear(HIERRO, PackedVector2Array([Vector2(0.14, 0.95), Vector2(0.18, 1.0), Vector2(0.18, 1.06), Vector2(0.1, 1.14), Vector2(0.13, 1.2), Vector2(0.085, 1.26),
		Vector2(0.075, 2.5), Vector2(0.12, 2.55), Vector2(0.12, 2.6), Vector2(0.08, 2.66), Vector2(0.15, 2.84), Vector2(0.15, 2.9), Vector2(0.08, 2.92), Vector2(0.08, 3.24)]), Vector3.ZERO, 10)


## Ménsula calada de hierro que sale de la columna hacia `rumbo`.
static func _mensula(o: Obra, rumbo: float, vuelo: float) -> void:
	var antes := o.lugar
	o.lugar = antes * Transform3D(Basis(Vector3.UP, rumbo), Vector3.ZERO)
	# Cuarto de aro que nace en el fuste y toca la viga en la punta.
	_aro(o, HIERRO, Vector3(vuelo + 0.06, 2.3, 0), Vector2(vuelo, 0.86), 0.045, PI / 2.0, PI, 8)
	_aro(o, HIERRO, Vector3(0.24, 2.97, 0), Vector2(0.14, 0.14), 0.03, 0.0, TAU, 9)
	_aro(o, HIERRO, Vector3(0.5, 3.07, 0), Vector2(0.09, 0.09), 0.025, 0.0, TAU, 7)
	o.lugar = antes


static func _techo(o: Obra, detalle: bool) -> void:
	const VUELO := 4.95
	const CHICO := 1.05
	const ALTO := 7.35
	o.tornear("teja", PackedVector2Array([Vector2(VUELO, ALERO + 0.03), Vector2(CHICO, ALTO)]), Vector3.ZERO, 8, false)
	o.tornear(HIERRO, PackedVector2Array([Vector2(VUELO - 0.04, ALERO - 0.12), Vector2(VUELO, ALERO - 0.12), Vector2(VUELO, ALERO + 0.03)]), Vector3.ZERO, 8, false)
	o.tornear(BLANCO, PackedVector2Array([Vector2(0, ALTO), Vector2(CHICO, ALTO - 0.12), Vector2(VUELO, ALERO - 0.1)]), Vector3.ZERO, 8, false)
	# Linternilla y remate.
	o.tornear(HIERRO, PackedVector2Array([Vector2(CHICO, ALTO - 0.02), Vector2(0.95, ALTO + 0.02), Vector2(0.95, ALTO + 0.24)]), Vector3.ZERO, 8, false)
	o.tornear("teja", PackedVector2Array([Vector2(1.2, ALTO + 0.22), Vector2(0.1, ALTO + 0.62)]), Vector3.ZERO, 8, false)
	o.tornear(HIERRO, PackedVector2Array([Vector2(0.95, ALTO + 0.24), Vector2(1.2, ALTO + 0.2), Vector2(1.2, ALTO + 0.22)]), Vector3.ZERO, 8, false)
	o.tornear(BLANCO, PackedVector2Array([Vector2(0.1, ALTO + 0.6), Vector2(0.07, ALTO + 0.68), Vector2(0.15, ALTO + 0.78), Vector2(0.15, ALTO + 0.88), Vector2(0.0, ALTO + 0.98)]), Vector3.ZERO, 8 if detalle else 4)
	if not detalle:
		return
	# Alfardas y largueros, a la vista por debajo.
	var sobre := func(g: float, r: float) -> Vector3:
		return Vector3(sin(g) * r, lerpf(ALTO - 0.12, ALERO - 0.1, (r - CHICO) / (VUELO - CHICO)) - 0.1, cos(g) * r)
	for k in 8:
		var g := (k + 0.5) * PI / 4.0
		o.barra(HIERRO, sobre.call(g, VUELO - 0.05), sobre.call(g, CHICO), 0.07, 0.1)
		o.barra(HIERRO, sobre.call(g, CHICO), Vector3(0, ALTO - 0.12, 0), 0.06, 0.08)
		for r: float in [1.7, 2.75]:
			o.barra(HIERRO, sobre.call(g, r), sobre.call(g + PI / 4.0, r), 0.05, 0.08)
	# Canales de teja que asoman en el alero.
	for k in 8:
		var a: Vector3 = Vector3(sin((k + 0.5) * PI / 4.0), 0, cos((k + 0.5) * PI / 4.0)) * VUELO
		var b: Vector3 = Vector3(sin((k + 1.5) * PI / 4.0), 0, cos((k + 1.5) * PI / 4.0)) * VUELO
		for q in 17:
			var p := a.lerp(b, (q + 0.5) / 17.0)
			var dentro := p * (1.0 - 0.3 / p.length())
			o.barra("teja", p * 1.012 + Vector3(0, ALERO + 0.0, 0), dentro + Vector3(0, ALERO + 0.1, 0), 0.12, 0.07)


## Pedestal de piedra en talud, tablero negro con letras doradas y estatua de bronce.
static func _monumento(o: Obra, detalle: bool) -> void:
	var pie := Transform3D(Basis.IDENTITY, HIDALGO)
	o.lugar = pie
	const L := 2.15
	const C := 0.95
	var planta := PackedVector2Array([Vector2(-L + C, -L), Vector2(L - C, -L), Vector2(L, -L + C), Vector2(L, L - C), Vector2(L - C, L), Vector2(-L + C, L), Vector2(-L, L - C), Vector2(-L, -L + C)])
	o.levantar(PIEDRA, planta, -0.5, 0.42)
	o.levantar(PIEDRA, Geometry2D.offset_polygon(planta, -0.06)[0], 0.42, 0.5)
	# Cuerpo de cuatro caras que se cierran; los radios van a la esquina.
	var perfil := PackedVector2Array()
	for p: Vector2 in [Vector2(1.22, 0.45), Vector2(1.22, 0.74), Vector2(1.15, 0.8), Vector2(1.13, 0.95), Vector2(1.05, 1.05), Vector2(1.02, 1.15), Vector2(0.78, 3.95),
			Vector2(0.86, 3.98), Vector2(0.86, 4.2), Vector2(0.66, 4.36), Vector2(0.66, 4.56), Vector2(0, 4.56)]:
		perfil.append(Vector2(p.x * sqrt(2.0), p.y))
	o.tornear(PIEDRA, perfil, Vector3.ZERO, 4, false)
	o.caja("piedra", Vector3(-0.5, 4.5, -0.45), Vector3(0.5, 4.7, 0.45))
	o.lugar = pie * Transform3D(Basis(Vector3.RIGHT, -0.0855), Vector3(0, 1.15, 1.02))
	_tablero(o, detalle)
	if detalle:
		for k in 4:
			o.lugar = pie * Transform3D(Basis(Vector3.UP, k * PI / 2.0), Vector3.ZERO)
			var guia := PackedVector3Array()
			var gruesos := PackedFloat32Array()
			for q in 9:
				var t := q / 4.0 - 1.0
				guia.append(Vector3(t * 0.74, 3.66 + 0.2 * t * t, 0.81))
				gruesos.append(0.045 + 0.02 * (1.0 - absf(t)))
			o.tubo(PIEDRA, guia, gruesos, 6)
	o.lugar = pie * Transform3D(Basis.IDENTITY, Vector3(0, 4.7, 0))
	_estatua(o, detalle)


static func _tablero(o: Obra, detalle: bool) -> void:
	var lugar := o.lugar
	var forma := func(crece: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-0.6 - crece, 0.12 - crece), Vector2(0.6 + crece, 0.12 - crece), Vector2(0.6 + crece, 1.62 + crece),
			Vector2(0.28 + crece, 1.62 + crece), Vector2(0.28 + crece, 1.74 + crece), Vector2(-0.28 - crece, 1.74 + crece), Vector2(-0.28 - crece, 1.62 + crece), Vector2(-0.6 - crece, 1.62 + crece)])
	o.extruir(PIEDRA, forma.call(0.05), -0.05, 0.035)
	o.extruir("herreria", forma.call(0.0), -0.05, 0.045)
	if not detalle:
		return
	for r: Array in [["EL", 1.55, 0.085], ["ESTADO DE VERACRUZ", 1.34, 0.066], ["AL", 1.13, 0.07], ["PADRE DE LA PATRIA", 0.94, 0.062], ["MIGUEL HIDALGO Y COSTILLA", 0.68, 0.052], ["1753 – 1953", 0.4, 0.08]]:
		o.letrero("laton", r[0], Vector3(0, r[1], 0.045), r[2], 0.02)
	# Escudo labrado encima, entre roleos.
	var escudo := PackedVector2Array([Vector2(-0.2, 2.36), Vector2(-0.21, 2.06), Vector2(-0.12, 1.93), Vector2(0, 1.87), Vector2(0.12, 1.93), Vector2(0.21, 2.06), Vector2(0.2, 2.36), Vector2(0, 2.41)])
	o.extruir(GRIS, escudo, -0.05, 0.06)
	o.extruir(PIEDRA, Geometry2D.offset_polygon(escudo, -0.045)[0], 0.0, 0.1)
	for lado: float in [-1.0, 1.0]:
		for q: Vector3 in [Vector3(0.32, 2.3, 0.1), Vector3(0.36, 2.1, 0.1), Vector3(0.3, 1.92, 0.09)]:
			o.lugar = lugar * Transform3D(Obra.DE_FRENTE, Vector3(lado * q.x, q.y, 0.0))
			o.tornear(PIEDRA, PackedVector2Array([Vector2(q.z, -0.05), Vector2(q.z, 0.04), Vector2(q.z * 0.6, 0.07), Vector2(q.z * 0.5, 0.03), Vector2(q.z * 0.25, 0.08), Vector2(0, 0.08)]), Vector3.ZERO, 12)


## Anillos elípticos unidos: [altura, centro x, centro z, semieje x, semieje z, pliegues].
static func _manto(o: Obra, anillos: Array[Array], lados: int) -> void:
	var punto := func(a: Array, s: int) -> Vector3:
		var g := TAU * s / lados
		var r: float = 1.0 + a[5] * sin(g * 7.0)
		return Vector3(a[1] + cos(g) * a[3] * r, a[0], a[2] + sin(g) * a[4] * r)
	for k in anillos.size() - 1:
		for s in lados:
			o.cuadro("bronce", punto.call(anillos[k], s), punto.call(anillos[k + 1], s), punto.call(anillos[k + 1], s + 1), punto.call(anillos[k], s + 1))


## Hidalgo con levita y botas: brazo derecho tendido y estandarte en alto.
static func _estatua(o: Obra, detalle: bool) -> void:
	const B := "bronce"
	var base := o.lugar
	var lados := 28 if detalle else 7
	_manto(o, [[0.6, 0.03, -0.04, 0.02, 0.02, 0.0], [0.52, 0.03, -0.04, 0.42, 0.34, 0.09], [0.56, 0.03, -0.04, 0.43, 0.35, 0.09], [0.95, 0.02, 0.0, 0.32, 0.26, 0.05], [1.22, 0.0, 0.0, 0.225, 0.17, 0.01], [1.3, 0.0, 0.0, 0.23, 0.175, 0.0],
		[1.55, 0.0, 0.0, 0.28, 0.19, 0.0], [1.74, 0.0, 0.0, 0.3, 0.17, 0.0], [1.83, 0.0, 0.0, 0.2, 0.13, 0.0], [1.88, 0.0, 0.0, 0.08, 0.08, 0.0], [2.0, 0.0, 0.02, 0.07, 0.08, 0.0]] as Array[Array], lados)
	var r := 10 if detalle else 4
	for m: Array in [[PackedVector3Array([Vector3(-0.17, 0.04, 0.05), Vector3(-0.15, 0.3, 0.0), Vector3(-0.13, 0.7, 0.0)]), [0.075, 0.105, 0.12]],
			[PackedVector3Array([Vector3(0.24, 0.04, -0.08), Vector3(0.21, 0.3, -0.06), Vector3(0.15, 0.7, 0.0)]), [0.075, 0.105, 0.12]],
			[PackedVector3Array([Vector3(-0.17, 0.055, -0.02), Vector3(-0.19, 0.05, 0.15), Vector3(-0.2, 0.035, 0.25)]), [0.075, 0.065, 0.03]],
			[PackedVector3Array([Vector3(0.24, 0.055, -0.14), Vector3(0.28, 0.05, 0.02), Vector3(0.31, 0.035, 0.11)]), [0.075, 0.065, 0.03]],
			[PackedVector3Array([Vector3(-0.2, 1.72, 0.0), Vector3(-0.34, 1.62, 0.04), Vector3(-0.58, 1.46, 0.14), Vector3(-0.8, 1.42, 0.27)]), [0.1, 0.1, 0.085, 0.07]],
			[PackedVector3Array([Vector3(-0.7, 1.44, 0.21), Vector3(-0.88, 1.39, 0.32), Vector3(-0.95, 1.33, 0.36)]), [0.045, 0.045, 0.02]],
			[PackedVector3Array([Vector3(0.2, 1.7, 0.0), Vector3(0.34, 1.82, 0.02), Vector3(0.37, 2.06, 0.06), Vector3(0.31, 2.32, 0.1)]), [0.1, 0.105, 0.085, 0.065]],
			[PackedVector3Array([Vector3(0.33, 2.24, 0.085), Vector3(0.3, 2.39, 0.12), Vector3(0.3, 2.45, 0.12)]), [0.045, 0.055, 0.03]]]:
		o.tubo(B, m[0], PackedFloat32Array(m[1]), r)
	# Asta y estandarte, que cuelga de su travesaño.
	o.tubo(B, PackedVector3Array([Vector3(0.24, 0.62, 0.32), Vector3(0.3, 2.4, 0.13), Vector3(0.335, 3.72, 0.0)]), PackedFloat32Array([0.02, 0.02, 0.02]), 6 if detalle else 3)
	o.lugar = base * Transform3D(Basis(Vector3.BACK, 0.1) * Basis(Vector3.RIGHT, -0.08), Vector3(0.3, 2.52, 0.13))
	o.caja(B, Vector3(-0.4, 0.0, 0.0), Vector3(0.4, 1.0, 0.025))
	for y: float in [0.0, 1.0]:
		o.caja(B, Vector3(-0.45, y - 0.02, -0.01), Vector3(0.45, y + 0.02, 0.035))
	if not detalle:
		o.lugar = base
		o.caja(B, Vector3(-0.1, 1.9, -0.1), Vector3(0.1, 2.26, 0.12))
		return
	# Virgen en relieve: resplandor, manto y cabeza.
	for q: Array in [[0.5, 0.2, 0.36, 0.035], [0.46, 0.12, 0.26, 0.05]]:
		var ovalo := PackedVector2Array()
		for k in 20:
			ovalo.append(Vector2(0, q[0]) + Vector2.from_angle(TAU * k / 20.0) * Vector2(q[1], q[2]) * (1.0 + (0.06 if q[1] > 0.15 and k % 2 else 0.0)))
		o.extruir(B, ovalo, 0.0, q[3])
	o.lugar = o.lugar * Transform3D(Obra.DE_FRENTE, Vector3(0, 0.72, 0.03))
	o.tornear(B, PackedVector2Array([Vector2(0.055, 0.0), Vector2(0.05, 0.03), Vector2(0.0, 0.05)]), Vector3.ZERO, 10)
	# Cabeza, nariz, cuello de la levita y faldón al viento.
	o.lugar = base * Transform3D(Basis(Vector3.UP, -0.25), Vector3(0.0, 2.09, 0.03))
	o.tornear(B, PackedVector2Array([Vector2(0.0, -0.15), Vector2(0.06, -0.13), Vector2(0.1, -0.06), Vector2(0.118, 0.02), Vector2(0.112, 0.09), Vector2(0.075, 0.15), Vector2(0.0, 0.175)]), Vector3.ZERO, 14)
	o.extruir(B, PackedVector2Array([Vector2(-0.018, -0.04), Vector2(0.022, -0.04), Vector2(0.0, 0.05)]), 0.09, 0.145)
	# Pelo a los lados y atrás; la frente queda libre.
	o.tornear(B, PackedVector2Array([Vector2(0.06, -0.12), Vector2(0.12, -0.08), Vector2(0.132, 0.0), Vector2(0.115, 0.07), Vector2(0.0, 0.1)]), Vector3(0, 0, -0.035), 12)
	o.lugar = base
	for lado: float in [-1.0, 1.0]:
		o.extruir(B, PackedVector2Array([Vector2(lado * 0.02, 1.32), Vector2(lado * 0.16, 1.72), Vector2(lado * 0.08, 1.87)]), 0.12, 0.205)
	o.lugar = base * Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.22, 0, -0.12))
	o.extruir(B, PackedVector2Array([Vector2(-0.1, 1.2), Vector2(0.12, 1.15), Vector2(0.42, 0.78), Vector2(0.5, 0.62), Vector2(0.28, 0.6), Vector2(-0.05, 0.55)]), -0.03, 0.03)
	o.lugar = base
	o.caja(B, Vector3(-0.05, 1.21, 0.15), Vector3(0.07, 1.29, 0.2))

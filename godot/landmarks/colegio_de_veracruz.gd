extends RefCounted
## El Colegio de Veracruz, en la calle Carrillo Puerto: casona de una planta con
## fachada almohadillada, toldos redondos y balaustrada con remates de bola.
##
## La planta viene de la huella de OpenStreetMap (ODbL); suelo y altura, del LiDAR
## de INEGI. La fachada se modeló viendo dos fotografías CC0 de Koffermejia en
## Wikimedia Commons («El colegio de Veracruz 01» y «02»), con medidas estimadas.
## Son supuestos la azotea plana y los muros hacia los vecinos. No tiene interior.

const Obra := preload("res://landmarks/comun.gd")

# Esquina noroeste de la huella. La fachada mira al poniente y la x corre al sur,
# calle abajo; el cero de altura es la banqueta del extremo sur.
const ESTE := 718191.9
const NORTE := 2160639.99
const ALTURA := 1388.35
const ROTACION_Y := -1.55046
const REEMPLAZA: Array[String] = ["way/397099563"]

const MURO := "muro_mostaza"
const BLANCO := "moldura_blanca"
const BASE := "muro_naranja"
const REJA := "herreria"
const HOJA := "caoba"
const TOLDO := "toldo_pizarra"

const LARGO := 12.8
const FONDO := 13.09
const CIMIENTO := -3.0
## Suelo al pie de la fachada, de norte a sur y en tramos iguales (LiDAR).
const SUELO: Array[float] = [0.45, 0.35, 0.24, 0.1, 0.0]
const ZOCALO := 0.95
const REPISA := 1.75
const FRISO := 5.3
const CORNISA := 6.05
const TECHO := 6.5
const PRETIL := 7.55
const VENTANAS: Array[float] = [1.7, 4.55, 7.4]
const VANO := Vector2(1.1, 2.85)
const PUERTA := 10.9
const UMBRAL := 0.35
const DINTEL := 4.0
# La portada sobresale entre estas dos orillas.
const PORTADA := Vector2(9.22, 12.58)
## Para dibujar de perfil: la x de la figura sale del muro.
const PERFIL := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "ColegioDeVeracruz"
	for detalle: bool in [true, false]:
		var parte := MeshInstance3D.new()
		parte.name = "Cerca" if detalle else "Lejos"
		parte.mesh = construir(detalle).malla(materiales)
		if detalle:
			parte.visibility_range_end = 120.0
		else:
			parte.visibility_range_begin = 120.0
		raiz.add_child(parte)
	return raiz


static func construir(detalle: bool) -> Obra:
	var o := Obra.new()
	o.caja("muro_cal", Vector3(0, CIMIENTO, -FONDO), Vector3(LARGO, TECHO - 0.1, -0.3))
	o.caja("azotea", Vector3(0, TECHO - 0.1, -FONDO), Vector3(LARGO, TECHO, -0.3))
	for m: Array in [[0.0, -FONDO, LARGO, -FONDO + 0.2], [0.0, -FONDO + 0.2, 0.2, -0.3], [LARGO - 0.2, -FONDO + 0.2, LARGO, -0.3]]:
		o.caja("muro_cal", Vector3(m[0], TECHO, m[1]), Vector3(m[2], TECHO + 0.5, m[3]))
	_banqueta(o)
	_muro(o, detalle)
	for x in VENTANAS:
		_en(o, x)
		_ventana(o, detalle)
	_en(o, 0.0)
	_portada(o, detalle)
	_friso(o, detalle)
	_pretil(o, detalle)
	if detalle:
		_letreros(o)
	o.lugar = Transform3D.IDENTITY
	return o


static func _en(o: Obra, x: float, y := 0.0, z := 0.0) -> void:
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func _banqueta(o: Obra) -> void:
	var tramo := LARGO / (SUELO.size() - 1)
	for k in SUELO.size() - 1:
		o.extruir("laja", PackedVector2Array([Vector2(k * tramo, CIMIENTO), Vector2((k + 1) * tramo, CIMIENTO), Vector2((k + 1) * tramo, SUELO[k + 1] + 0.08), Vector2(k * tramo, SUELO[k] + 0.08)]), -0.3, 1.25)


## Muro de la fachada, con los vanos hundidos y el almohadillado encima.
static func _muro(o: Obra, detalle: bool) -> void:
	var fin := PORTADA.x
	o.caja(BASE, Vector3(0, CIMIENTO, -0.3), Vector3(fin, ZOCALO, 0.1))
	o.caja(MURO, Vector3(0, ZOCALO, -0.3), Vector3(fin, REPISA, 0.0))
	o.caja("muro_cal", Vector3(0, REPISA, -0.3), Vector3(VENTANAS[0] - 1.425, FRISO, 0.0))
	o.caja("muro_cal", Vector3(VENTANAS[2] + 1.425, REPISA, -0.3), Vector3(fin, FRISO, 0.0))
	for x in VENTANAS:
		_en(o, x, REPISA)
		o.muro_con_vano("muro_cal", 2.85, FRISO - REPISA, VANO.x, VANO.y, 0.0, -0.3, 0.0)
	_en(o, 0.0)
	# Tableros entre las rejillas del sótano, y cordón blanco bajo las ventanas.
	var orillas: Array[float] = [0.0]
	for x in VENTANAS:
		orillas.append_array([x - 0.62, x + 0.62])
	orillas.append(fin)
	for k in range(0, orillas.size(), 2):
		o.caja(MURO, Vector3(orillas[k] + 0.06, ZOCALO + 0.07, -0.02), Vector3(orillas[k + 1] - 0.06, REPISA - 0.24, 0.06))
	o.caja(BLANCO, Vector3(0, REPISA - 0.17, -0.02), Vector3(fin, REPISA - 0.05, 0.12))
	o.caja(BLANCO, Vector3(0, REPISA - 0.05, -0.02), Vector3(fin, REPISA, 0.17))
	const HILADAS := 10
	var alto := (FRISO - REPISA) / HILADAS
	if not detalle:
		for t: Array in [[0.0, 1.0], [2.4, 3.85], [5.25, 6.7], [8.1, fin]]:
			o.caja(MURO, Vector3(t[0], REPISA, 0.0), Vector3(t[1], FRISO, 0.05))
		o.caja(MURO, Vector3(0, REPISA + VANO.y + 0.2, 0.0), Vector3(fin, FRISO, 0.045))
		return
	var arranque := REPISA + VANO.y - VANO.x / 2.0
	for f in HILADAS:
		var y := REPISA + f * alto
		# El corte sigue el arco del marco.
		var sube := maxf(0.0, y - arranque)
		var medio := sqrt(maxf(0.0, 0.7 * 0.7 - sube * sube))
		var x := 0.0
		for k in VENTANAS.size() + 1:
			var hasta := fin if k == VENTANAS.size() else VENTANAS[k] - medio
			if k == VENTANAS.size() or medio > 0.0:
				o.caja(MURO, Vector3(x, y + 0.025, -0.02), Vector3(hasta, y + alto - 0.025, 0.05))
				x = hasta + 2.0 * medio


static func _ventana(o: Obra, detalle: bool) -> void:
	var x := o.lugar.origin.x
	_en(o, x, REPISA)
	o.extruir("vidrio", Obra.vano(VANO.x, VANO.y, 0.0), -0.3, -0.2)
	o.marco(BLANCO, VANO.x, VANO.y, 0.0, 0.15, -0.05, 0.09, 8 if detalle else 2)
	_en(o, x, REPISA + 2.5)
	_toldo(o, 1.5, 0.8, 0.62, detalle)
	_en(o, x)
	if not detalle:
		o.caja(REJA, Vector3(-0.68, REPISA + 0.86, 0.2), Vector3(0.68, REPISA + 0.92, 0.25))
		return
	# Hojas de madera con tablero abajo y vidrio arriba.
	for m: Array in [[-0.55, 0.0, -0.45, 2.35], [0.45, 0.0, 0.55, 2.35], [-0.06, 0.0, 0.06, 2.8], [-0.45, 0.0, 0.45, 0.75], [-0.45, 1.5, 0.45, 1.56], [-0.55, 2.25, 0.55, 2.35]]:
		o.caja(HOJA, Vector3(m[0], REPISA + m[1], -0.21), Vector3(m[2], REPISA + m[3], -0.14))
	# Repisa sobre dos ménsulas, y la rejilla del sótano entre ellas.
	o.caja(BLANCO, Vector3(-0.78, REPISA - 0.09, 0.0), Vector3(0.78, REPISA, 0.3))
	for lado: float in [-0.56, 0.56]:
		_mensula(o, x + lado, 1.05, REPISA - 0.09, 0.24, 0.13)
	_en(o, x, ZOCALO - 0.02)
	o.extruir("sombra", Obra.vano(0.62, 0.52, 0.0), 0.0, 0.03)
	o.marco(BASE, 0.62, 0.52, 0.0, 0.11, 0.0, 0.1)
	for k in 5:
		o.caja(REJA, Vector3(-0.22 + k * 0.11 - 0.008, 0.0, 0.03), Vector3(-0.22 + k * 0.11 + 0.008, 0.42, 0.05))
	_en(o, x)
	_reja(o)


## Barandal bajo, con roleos entre los barrotes.
static func _reja(o: Obra) -> void:
	const Z := 0.23
	for y: float in [0.05, 0.2, 0.74, 0.88]:
		o.caja(REJA, Vector3(-0.68, REPISA + y, Z - 0.015), Vector3(0.68, REPISA + y + 0.03, Z + 0.015))
		for lado: float in [-0.68, 0.655]:
			o.caja(REJA, Vector3(lado, REPISA + y, 0.0), Vector3(lado + 0.025, REPISA + y + 0.03, Z))
	for k in 6:
		var x := -0.67 + k * 0.268
		o.caja(REJA, Vector3(x - 0.012, REPISA, Z - 0.012), Vector3(x + 0.012, REPISA + 0.9, Z + 0.012))
		if k == 5:
			continue
		for e: Array in [[0.35, 0.1], [0.6, 0.1], [0.13, 0.055], [0.82, 0.05]]:
			_aro(o, REJA, Vector3(x + 0.134, REPISA + e[0], Z), e[1], 0.011)


static func _aro(o: Obra, material: String, centro: Vector3, radio: float, grueso: float, desde := 0.0, vuelta := TAU) -> void:
	var camino := PackedVector3Array()
	var radios := PackedFloat32Array()
	var pasos := maxi(4, int(9.0 * absf(vuelta) / TAU))
	for k in pasos + 1:
		var g := desde + vuelta * k / pasos
		camino.append(centro + Vector3(cos(g), sin(g), 0) * radio)
		radios.append(grueso)
	o.tubo(material, camino, radios, 4)


## Ménsula vista de perfil: vuela más arriba que abajo. `x` es de toda la fachada.
static func _mensula(o: Obra, x: float, y0: float, y1: float, vuelo: float, ancho: float) -> void:
	var antes := o.lugar
	o.lugar = Transform3D(PERFIL, Vector3(x, y0, 0))
	var h := y1 - y0
	o.extruir(MURO, PackedVector2Array([Vector2(-0.02, 0), Vector2(vuelo * 0.35, 0.0), Vector2(vuelo * 0.5, h * 0.12), Vector2(vuelo * 0.42, h * 0.3),
		Vector2(vuelo * 0.55, h * 0.5), Vector2(vuelo * 0.92, h * 0.64), Vector2(vuelo, h * 0.8), Vector2(vuelo * 0.95, h), Vector2(-0.02, h)]), -ancho / 2.0, ancho / 2.0)
	o.lugar = antes


## Toldo de gajos en cuarto de esfera, con faldón ondeado. La orilla queda en y = 0.
static func _toldo(o: Obra, ancho: float, alto: float, vuelo: float, detalle: bool) -> void:
	var gajos := 12 if detalle else 4
	var pasos := 5 if detalle else 2
	var punto := func(i: int, j: int) -> Vector3:
		var a := PI * i / gajos
		var b := PI / 2.0 * j / pasos
		return Vector3(-ancho / 2.0 * cos(a) * cos(b), alto * sin(b), 0.03 + vuelo * sin(a) * cos(b))
	for i in gajos:
		for j in pasos:
			var a: Vector3 = punto.call(i, j)
			var b: Vector3 = punto.call(i + 1, j)
			var c: Vector3 = punto.call(i + 1, j + 1)
			var d: Vector3 = punto.call(i, j + 1)
			o.cuadro(TOLDO, a, b, c, d)
			# Por dentro, un poco más abajo para que las dos caras no se encimen.
			var baja := Vector3(0, -0.015, -0.01)
			o.cuadro(TOLDO, d + baja, c + baja, b + baja, a + baja)
		var p: Vector3 = punto.call(i, 0)
		var q: Vector3 = punto.call(i + 1, 0)
		var m := (p + q) / 2.0 + Vector3(0, -0.17, 0)
		var orilla: Array[Vector3] = [p, p + Vector3(0, -0.1, 0), m, q + Vector3(0, -0.1, 0), q]
		for k in range(1, 4):
			o.tri(TOLDO, orilla[0], orilla[k], orilla[k + 1])
			o.tri(TOLDO, orilla[0], orilla[k + 1], orilla[k])


static func _portada(o: Obra, detalle: bool) -> void:
	var a := PUERTA - 1.0
	var b := PUERTA + 1.0
	# Muro alrededor del portón, hundido tras las pilastras.
	o.caja(MURO, Vector3(PORTADA.x, CIMIENTO, -0.3), Vector3(a, FRISO, 0.04))
	o.caja(MURO, Vector3(b, CIMIENTO, -0.3), Vector3(PORTADA.y, FRISO, 0.04))
	o.caja("muro_cal", Vector3(PORTADA.y, CIMIENTO, -0.3), Vector3(LARGO, FRISO, 0.02))
	o.caja("muro_cal", Vector3(a, DINTEL, -0.3), Vector3(b, FRISO, 0.04))
	o.caja("marmol", Vector3(a, CIMIENTO, -0.3), Vector3(b, UMBRAL, 0.12))
	o.caja("marmol", Vector3(a - 0.05, CIMIENTO, 0.1), Vector3(b + 0.05, UMBRAL - 0.14, 0.42))
	o.caja(HOJA, Vector3(a, UMBRAL, -0.3), Vector3(b, DINTEL, -0.18))
	for x: float in [PORTADA.x + 0.34, PORTADA.y - 0.34]:
		_pilastra(o, x, detalle)
	_en(o, PUERTA, 3.66)
	_toldo(o, 2.9, 0.92, 1.35, detalle)
	_en(o, PUERTA)
	if detalle:
		_porton(o)
		_escudo(o)
	_en(o, 0.0)


static func _pilastra(o: Obra, x: float, detalle: bool) -> void:
	_en(o, x)
	o.caja(BASE, Vector3(-0.37, CIMIENTO, 0.0), Vector3(0.37, 1.0, 0.24))
	o.caja(MURO, Vector3(-0.33, 1.0, 0.0), Vector3(0.33, 1.95, 0.2))
	o.caja(BLANCO, Vector3(-0.36, 1.95, 0.0), Vector3(0.36, 2.05, 0.23))
	o.caja(BLANCO, Vector3(-0.4, 2.05, 0.0), Vector3(0.4, 2.15, 0.27))
	o.caja(MURO, Vector3(-0.27, 2.15, 0.0), Vector3(0.27, 3.45, 0.12))
	o.caja(MURO, Vector3(-0.36, 3.45, 0.0), Vector3(0.36, 3.58, 0.25))
	o.caja(BLANCO, Vector3(-0.29, 3.58, 0.0), Vector3(0.29, 5.0, 0.13))
	o.caja(BLANCO, Vector3(-0.33, 5.0, 0.0), Vector3(0.33, 5.12, 0.18))
	o.caja(BLANCO, Vector3(-0.37, 5.12, 0.0), Vector3(0.37, FRISO, 0.23))
	if not detalle:
		return
	o.caja(MURO, Vector3(-0.25, 1.1, 0.2), Vector3(0.25, 1.85, 0.23))
	# Cuatro almohadas redondas y, arriba, el fuste estriado.
	for k in 4:
		o.lugar = Transform3D(PERFIL, Vector3(x, 2.17 + k * 0.32, 0))
		var figura := PackedVector2Array([Vector2(0.1, 0.0)])
		for q in 7:
			var g := -PI / 2.0 + PI * q / 6.0
			figura.append(Vector2(0.15 + 0.11 * cos(g), 0.15 + 0.14 * sin(g)))
		figura.append(Vector2(0.1, 0.3))
		o.extruir(MURO, figura, -0.35, 0.35)
	_en(o, x)
	for k in 5:
		var c := -0.22 + k * 0.11
		o.caja(MURO, Vector3(c - 0.032, 3.66, 0.13), Vector3(c + 0.032, 4.93, 0.165))


static func _porton(o: Obra) -> void:
	const Z := -0.18
	o.caja(HOJA, Vector3(-1.0, 3.35, Z), Vector3(1.0, 3.5, Z + 0.12))
	o.caja(HOJA, Vector3(-0.045, UMBRAL, Z), Vector3(0.045, 3.35, Z + 0.09))
	for k in 24:
		o.caja(HOJA, Vector3(-0.97 + k * 0.0825, 3.28, Z), Vector3(-0.93 + k * 0.0825, 3.35, Z + 0.08))
	for lado: float in [-1.0, 1.0]:
		var c := lado * 0.52
		# Travesaño alto, tablero largo con arco, medallón de la aldaba y rodapié.
		_tablero(o, c, 3.56, 3.94, 0.4, Z)
		_tablero(o, c, 0.45, 1.2, 0.4, Z)
		o.caja(HOJA, Vector3(c - 0.44, 1.27, Z), Vector3(c + 0.44, 1.35, Z + 0.07))
		o.lugar = Transform3D(Basis.IDENTITY, Vector3(PUERTA + c, 1.45, 0))
		o.marco(HOJA, 0.62, 1.72, 0.0, 0.08, Z, Z + 0.06, 6)
		o.marco(HOJA, 0.34, 0.95, 0.0, 0.05, Z, Z + 0.05, 5)
		_en(o, PUERTA)
		for k in 2:
			o.caja(HOJA, Vector3(c - 0.2 + k * 0.22, 0.6, Z), Vector3(c - 0.02 + k * 0.22, 1.05, Z + 0.05))
		o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(PUERTA + c, 1.85, Z))
		o.tornear(HOJA, PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.18, 0.05), Vector2(0.09, 0.07), Vector2(0.0, 0.08)]), Vector3.ZERO, 14)
		_en(o, PUERTA)
		_aro(o, "bronce", Vector3(c, 1.8, Z + 0.1), 0.06, 0.013)
		_aro(o, HOJA, Vector3(c - 0.08, 3.75, Z + 0.01), 0.07, 0.018, 0.0, PI)
		_aro(o, HOJA, Vector3(c + 0.08, 3.75, Z + 0.01), 0.07, 0.018, PI, PI)


static func _tablero(o: Obra, c: float, y0: float, y1: float, medio: float, z: float) -> void:
	const T := 0.05
	for m: Array in [[-medio, y0, -medio + T, y1], [medio - T, y0, medio, y1], [-medio + T, y0, medio - T, y0 + T], [-medio + T, y1 - T, medio - T, y1]]:
		o.caja(HOJA, Vector3(c + m[0], m[1], z), Vector3(c + m[2], m[3], z + 0.06))


## Cartela con el número 10, encima del toldo.
static func _escudo(o: Obra) -> void:
	const C := Vector3(0, 4.9, 0.1)
	o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(PUERTA, 0, 0) + C)
	o.tornear(HOJA, PackedVector2Array([Vector2(0.27, -0.05), Vector2(0.27, 0.05), Vector2(0.22, 0.09), Vector2(0.2, 0.06), Vector2(0.0, 0.06)]), Vector3.ZERO, 16)
	_en(o, PUERTA)
	for lado: float in [-1.0, 1.0]:
		for e: Array in [[0.33, 0.12, 0.1], [0.34, -0.1, 0.12], [0.55, -0.16, 0.09], [0.73, -0.2, 0.06], [0.14, 0.29, 0.08]]:
			_aro(o, HOJA, C + Vector3(lado * e[0], e[1], 0.0), e[2], 0.035)
	o.tornear(HOJA, PackedVector2Array([Vector2(0.09, 0.26), Vector2(0.11, 0.31), Vector2(0.0, 0.39)]), C, 8)
	o.letrero(BLANCO, "10", C + Vector3(0, 0, 0.09), 0.2, 0.04)


static func _friso(o: Obra, detalle: bool) -> void:
	for t: Array in [[0.0, PORTADA.x, 0.0], [PORTADA.x, LARGO, 0.14]]:
		var z: float = t[2]
		var x0: float = t[0]
		var x1: float = t[1]
		o.caja(BLANCO, Vector3(x0, FRISO, -0.3), Vector3(x1, CORNISA, z + 0.03))
		for c: Array in [[FRISO, FRISO + 0.07, 0.1], [FRISO + 0.07, FRISO + 0.14, 0.15], [CORNISA, CORNISA + 0.1, 0.4], [CORNISA + 0.1, CORNISA + 0.24, 0.5], [CORNISA + 0.24, CORNISA + 0.35, 0.6], [CORNISA + 0.35, TECHO, 0.68]]:
			o.caja(MURO, Vector3(x0, c[0], -0.3), Vector3(x1, c[1], z + c[2]))
	if not detalle:
		return
	var apoyos: Array[float] = []
	for k in 10:
		apoyos.append(0.2 + k * 0.96)
	apoyos.append_array([PORTADA.x + 0.34, 10.42, 11.38, PORTADA.y - 0.34])
	for k in apoyos.size():
		var fuera := 0.14 if apoyos[k] > PORTADA.x else 0.0
		_mensula(o, apoyos[k], FRISO + 0.14, CORNISA, 0.36 + fuera, 0.2)
		if k == apoyos.size() - 1 or apoyos[k + 1] - apoyos[k] < 0.7:
			continue
		# Guía vegetal: dos roleos encontrados y un botón en medio.
		var c := Vector3((apoyos[k] + apoyos[k + 1]) / 2.0, FRISO + 0.44, 0.04 + (0.14 if apoyos[k] + 0.4 > PORTADA.x else 0.0))
		for lado: float in [-1.0, 1.0]:
			_aro(o, MURO, c + Vector3(lado * 0.17, 0, 0), 0.115, 0.022)
			_aro(o, MURO, c + Vector3(lado * 0.17, 0.0, 0), 0.05, 0.02)
			_aro(o, MURO, c + Vector3(lado * 0.3, -0.05, 0), 0.06, 0.018, 0.0, lado * PI)
		o.lugar = Transform3D(Obra.DE_FRENTE, c)
		o.tornear(MURO, PackedVector2Array([Vector2(0.05, -0.02), Vector2(0.04, 0.03), Vector2(0.0, 0.04)]), Vector3.ZERO, 8)
		_en(o, 0.0)


## Antepecho que alterna tableros y balaustres, con dos pedestales sobre la puerta.
static func _pretil(o: Obra, detalle: bool) -> void:
	const Z := 0.12
	o.caja(MURO, Vector3(0, TECHO, Z - 0.17), Vector3(LARGO, TECHO + 0.16, Z + 0.17))
	o.caja(MURO, Vector3(0, PRETIL - 0.15, Z - 0.19), Vector3(LARGO, PRETIL, Z + 0.19))
	var y0 := TECHO + 0.16
	var y1 := PRETIL - 0.15
	for t: Array in [[0.0, 1.45, true], [1.45, 3.05, false], [3.05, 4.75, true], [4.75, 6.35, false], [6.35, 8.95, true], [9.7, 12.1, false]]:
		var a: float = t[0]
		var b: float = t[1]
		if not t[2] and detalle:
			var n := int((b - a) / 0.24)
			for k in n:
				o.tornear(BLANCO, PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.04, 0.08), Vector2(0.085, 0.27), Vector2(0.04, 0.5), Vector2(0.07, y1 - y0)]),
					Vector3(a + (k + 0.5) * (b - a) / n, y0, Z), 8)
			continue
		o.caja(MURO if t[2] else BLANCO, Vector3(a, y0, Z - 0.1), Vector3(b, y1, Z + 0.1 if t[2] else Z + 0.02))
		if not detalle:
			continue
		o.caja("moldura_gris", Vector3(a + 0.14, y0 + 0.08, Z + 0.09), Vector3(b - 0.14, y1 - 0.08, Z + 0.115))
		var c := Vector3((a + b) / 2.0, (y0 + y1) / 2.0, Z + 0.12)
		for lado: float in [-1.0, 1.0]:
			_aro(o, BLANCO, c + Vector3(lado * 0.2, 0, 0), 0.15, 0.025)
			_aro(o, BLANCO, c + Vector3(lado * 0.42, 0, 0), 0.1, 0.022)
	for x: float in [PORTADA.x + 0.11, PORTADA.y - 0.12]:
		o.caja(MURO, Vector3(x - 0.36, TECHO, Z - 0.25), Vector3(x + 0.36, PRETIL + 0.12, Z + 0.27))
		o.caja(MURO, Vector3(x - 0.43, PRETIL + 0.12, Z - 0.32), Vector3(x + 0.43, PRETIL + 0.24, Z + 0.34))
		o.tornear(MURO, PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.11, 0.1), Vector2(0.13, 0.17), Vector2(0.25, 0.28), Vector2(0.3, 0.43), Vector2(0.25, 0.58), Vector2(0.13, 0.69), Vector2(0.0, 0.73)])
			if detalle else PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.3, 0.43), Vector2(0.0, 0.73)]), Vector3(x, PRETIL + 0.24, Z), 16 if detalle else 5)
		if detalle:
			# Rombo al frente del pedestal.
			o.extruir(BLANCO, PackedVector2Array([Vector2(x - 0.17, 7.05), Vector2(x, 6.8), Vector2(x + 0.17, 7.05), Vector2(x, 7.3)]), Z + 0.26, Z + 0.3)


static func _letreros(o: Obra) -> void:
	var x := (VENTANAS[1] + VENTANAS[2]) / 2.0
	_logo(o, Vector3(x, 4.78, 0.08), 0.19)
	o.letrero(REJA, "El Colegio de", Vector3(x, 4.37, 0.08), 0.13, 0.04)
	o.letrero(REJA, "Veracruz", Vector3(x, 4.15, 0.08), 0.19, 0.04)
	# Pendón blanco que cuelga de una varilla, junto a la puerta.
	o.caja(REJA, Vector3(9.0, 4.02, 0.0), Vector3(9.03, 4.05, 1.0))
	o.caja(REJA, Vector3(9.0, 3.02, 0.0), Vector3(9.03, 3.05, 1.0))
	o.caja(BLANCO, Vector3(9.005, 3.05, 0.15), Vector3(9.025, 4.02, 0.98))
	for lado: float in [-1.0, 1.0]:
		o.lugar = Transform3D(Basis(Vector3.UP, lado * PI / 2.0), Vector3(9.015, 3.5, 0.565))
		_logo(o, Vector3(0, 0.25, 0.015), 0.15)
		o.letrero(REJA, "El Colegio de", Vector3(0, -0.1, 0.015), 0.075, 0.008)
		o.letrero(REJA, "Veracruz", Vector3(0, -0.25, 0.015), 0.12, 0.008)
	_en(o, 0.0)
	# Placa junto a la puerta.
	o.caja("zocalo_rojo", Vector3(8.62, 1.12, 0.05), Vector3(9.05, 1.5, 0.08))


## Emblema del colegio: cuatro lazos cruzados.
static func _logo(o: Obra, c: Vector3, radio: float) -> void:
	for k in 4:
		var d := Vector2.from_angle(PI / 4.0 + PI / 2.0 * k) * radio * 0.52
		_aro(o, REJA, c + Vector3(d.x, d.y, 0), radio * 0.45, radio * 0.07)

extends RefCounted
## Parroquia de San José, en Xalapa, con su atrio elevado. La portada da al sur.
##
## La planta es de OpenStreetMap y las alturas del terreno y la nave, del LiDAR de
## INEGI. Torre, portada, cúpulas y bardas se modelaron a mano viendo fotografías;
## sus medidas son estimadas. No incluye el interior.

const Obra := preload("res://landmarks/comun.gd")

# Esquina suroeste de la torre, al nivel del atrio.
const ESTE := 718598.2
const NORTE := 2160742.4
const ALTURA := 1384.5
const ROTACION_Y := 0.0
# Las otras dos huellas son detecciones falsas sobre el atrio y su estacionamiento.
const REEMPLAZA: Array[String] = ["way/426574584", "ee3c750f-a52f-42da-93b3-ee62948cde4c", "5d286fee-f750-4d3a-8413-2ce0403b0428"]
## Atrio, en (x, fondo): el pipeline no pone nada ahí.
const DESPEJA: Array[Array] = [
	[Vector2(-13.5, -17.5), Vector2(22.6, -17.5), Vector2(22.6, 0.0), Vector2(-13.5, 0.0)],
]

const CERCA := 170.0
const CIMIENTO := -7.0
const NAVE := 12.3       # ancho de torre y portada
const FONDO := 36.1
const TORRE := 5.0
const MUROS := 9.6       # alto de la nave
const CAPILLA := 6.8     # alto de los cuerpos laterales
const CENTRO := 8.7      # eje de la portada

# Atrio: orillas en x, frente en z y escalera.
const ATRIO_IZQ := -12.6
const ATRIO_DER := 21.6
const ATRIO := 16.5
const ESCALERA := 4.4
const ESCALONES := 16

const MURO := "muro_crema"
const CLARO := "moldura_blanca"
const ZOCALO := "zocalo_rojo"
const TEJA := "cupula_roja"


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "IglesiaSanJose"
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
	_cuerpos(o, detalle)
	_portada(o, detalle)
	_torre(o, detalle)
	_cupula(o, Vector3(5.6, MUROS, -20.5), 4.9, 1.6, detalle)
	_cupula(o, Vector3(6.6, MUROS, -9.5), 2.6, 0.7, detalle)
	_cupula(o, Vector3(16.3, CAPILLA, -6.8), 3.4, 0.8, detalle)
	_atrio(o, detalle)
	return o


static func _libre(o: Obra) -> void:
	o.lugar = Transform3D.IDENTITY


## Muros con zócalo, cornisa y pretil. `x0`, `x1` y fondos `f0`, `f1` en planta.
static func _bloque(o: Obra, x0: float, x1: float, f0: float, f1: float, alto: float) -> void:
	o.caja(MURO, Vector3(x0, CIMIENTO, -f1), Vector3(x1, alto - 0.05, -f0))
	o.caja("azotea", Vector3(x0, alto - 0.05, -f1), Vector3(x1, alto, -f0))
	o.caja(ZOCALO, Vector3(x0 - 0.08, CIMIENTO, -f1 - 0.08), Vector3(x1 + 0.08, 1.0, -f0 + 0.08))
	for lado: Array in [[x0 - 0.12, x0 + 0.3, f0, f1], [x1 - 0.3, x1 + 0.12, f0, f1], [x0, x1, f0 - 0.12, f0 + 0.3], [x0, x1, f1 - 0.3, f1 + 0.12]]:
		o.caja(MURO, Vector3(lado[0], alto - 0.05, -lado[3]), Vector3(lado[1], alto + 0.6, -lado[2]))
	o.caja(CLARO, Vector3(x1, alto - 0.3, -f1), Vector3(x1 + 0.2, alto - 0.05, -f0))
	o.caja(CLARO, Vector3(x0 - 0.2, alto - 0.3, -f1), Vector3(x0, alto - 0.05, -f0))


static func _cuerpos(o: Obra, detalle: bool) -> void:
	_bloque(o, 0.0, NAVE, 0.4, FONDO, MUROS)
	_bloque(o, NAVE, 20.5, 2.6, FONDO, CAPILLA)
	_bloque(o, -11.2, 0.0, 18.8, FONDO + 0.1, CAPILLA)
	# Contrafuertes y remates de la nave.
	for f: float in [8.0, 14.0, 26.5, 32.0]:
		o.caja(MURO, Vector3(-0.7, CIMIENTO, -f - 0.5), Vector3(0.1, MUROS - 1.2, -f + 0.5))
		if detalle:
			for x: float in [0.1, NAVE - 0.1]:
				o.copa(CLARO, Vector3(x, MUROS + 0.6, -f), 1.3)
	# Puerta de la capilla y ventanas al oriente y al poniente.
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(16.4, 0, -2.6))
	o.extruir("madera", Obra.vano(1.7, 3.2, 0.0), -0.1, 0.06)
	if detalle:
		o.marco(CLARO, 1.7, 3.2, 0.0, 0.25, -0.1, 0.14)
	var oriente := Basis(Vector3.UP, PI / 2.0)
	for f: float in [8.0, 13.0, 18.0, 23.0, 28.0, 33.0]:
		o.lugar = Transform3D(oriente, Vector3(20.5, 3.0, -f))
		_reja(o, 1.0, 1.8, detalle)
	for f: float in [22.0, 27.0, 32.0]:
		o.lugar = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-11.2, 3.0, -f))
		_reja(o, 1.0, 1.8, detalle)
	for x: float in [-8.5, -5.0, -1.8]:
		o.lugar = Transform3D(Basis.IDENTITY, Vector3(x, 2.8, -18.8))
		_reja(o, 1.0, 1.8, detalle)
	_libre(o)


static func _reja(o: Obra, ancho: float, alto: float, detalle: bool) -> void:
	var m := ancho / 2.0
	o.caja("vidrio", Vector3(-m, 0, -0.1), Vector3(m, alto, 0.03))
	if not detalle:
		return
	for lado: Array in [[-m - 0.16, -m], [m, m + 0.16]]:
		o.caja(CLARO, Vector3(lado[0], -0.16, -0.1), Vector3(lado[1], alto + 0.16, 0.14))
	for y: Array in [[-0.16, 0.0], [alto, alto + 0.16]]:
		o.caja(CLARO, Vector3(-m, y[0], -0.1), Vector3(m, y[1], 0.14))
	for k in 5:
		var x := lerpf(-m, m, (k + 0.5) / 5.0)
		o.caja("herreria", Vector3(x - 0.015, 0, 0.05), Vector3(x + 0.015, alto, 0.08))


## Portada barroca: arco entre columnas, ventana del coro y frontón de curvas.
static func _portada(o: Obra, detalle: bool) -> void:
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(CENTRO, 0, 0))
	var m := NAVE - CENTRO
	var pasos := 6 if detalle else 2
	var derecha: Array[Vector2] = [Vector2(m, 0), Vector2(m, 9.4)]
	for k in pasos + 1:
		var g := PI / 2.0 * k / pasos
		derecha.append(Vector2(m - 0.2 - 1.3 * sin(g), 11.2 - 1.3 * cos(g)))
	for k in pasos + 1:
		var g := PI / 2.0 * k / pasos
		derecha.append(Vector2(1.7 * cos(g) + 0.15 * (1.0 - k / float(pasos)), 11.5 + 1.7 * sin(g)))
	var figura := PackedVector2Array(derecha)
	for k in range(derecha.size() - 2, -1, -1):
		figura.append(Vector2(-derecha[k].x, derecha[k].y))
	o.extruir(MURO, figura, -0.5, 0.0)
	o.caja(ZOCALO, Vector3(-m, CIMIENTO, -0.4), Vector3(m, 1.0, 0.08))
	o.extruir("madera", Obra.vano(2.5, 4.6, 0.0, 7 if detalle else 3), -0.1, 0.12)
	o.lugar.origin.y = 7.0
	o.extruir("vidrio", Obra.vano(1.3, 2.2, 0.0), -0.1, 0.05)
	o.lugar.origin.y = 0.0
	# Entablamentos.
	o.caja(CLARO, Vector3(-2.8, 5.5, -0.1), Vector3(2.8, 5.85, 0.6))
	o.caja(CLARO, Vector3(-3.0, 5.85, -0.1), Vector3(3.0, 6.1, 0.8))
	o.caja(CLARO, Vector3(-m, 9.4, -0.1), Vector3(m, 9.65, 0.2))
	for lado: float in [-1.0, 1.0]:
		if not detalle:
			o.caja(CLARO, Vector3(lado * 2.1 - 0.4, 0, 0), Vector3(lado * 2.1 + 0.4, 5.5, 0.5))
			continue
		for x: float in [1.8, 2.45]:
			o.caja(CLARO, Vector3(lado * x - 0.29, 0, 0), Vector3(lado * x + 0.29, 1.1, 0.62))
			o.tornear(CLARO, PackedVector2Array([Vector2(0.27, 1.1), Vector2(0.27, 1.22), Vector2(0.21, 1.35), Vector2(0.22, 2.8), Vector2(0.18, 5.0), Vector2(0.26, 5.25), Vector2(0.28, 5.5)]), Vector3(lado * x, 0, 0.32), 10)
		o.copa(CLARO, Vector3(lado * 2.5, 6.1, 0.4), 1.2)
		o.tornear(CLARO, PackedVector2Array([Vector2(0.2, 6.1), Vector2(0.15, 6.35), Vector2(0.13, 9.0), Vector2(0.2, 9.4)]), Vector3(lado * 1.25, 0, 0.22), 8)
		o.copa(CLARO, Vector3(lado * (m - 0.35), 10.0, -0.2), 1.5)
		o.copa(CLARO, Vector3(lado * 1.95, 11.4, -0.2), 1.1)
		# Volutas del frontón.
		o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(CENTRO + lado * 2.3, 10.45, 0))
		o.tornear(CLARO, PackedVector2Array([Vector2(0.52, 0.0), Vector2(0.52, 0.16), Vector2(0.3, 0.2), Vector2(0.3, 0.1), Vector2(0.14, 0.12), Vector2(0.14, 0.24), Vector2(0, 0.26)]), Vector3.ZERO, 14, false)
		o.lugar = Transform3D(Basis.IDENTITY, Vector3(CENTRO, 0, 0))
	if detalle:
		o.marco(CLARO, 2.5, 4.6, 0.0, 0.3, -0.05, 0.2, 9)
		o.caja("herreria", Vector3(-0.02, 0, 0.1), Vector3(0.02, 4.6, 0.14))
		# Concha sobre la ventana del coro.
		for k in 9:
			var g := lerpf(0.12, PI - 0.12, k / 8.0)
			var r := Vector2(cos(g), sin(g))
			var n := Vector2(-r.y, r.x) * 0.13
			o.extruir(CLARO, PackedVector2Array([Vector2(0, 8.6) + r * 0.75 - n * 0.5, Vector2(0, 8.6) + r * 1.3 - n, Vector2(0, 8.6) + r * 1.3 + n, Vector2(0, 8.6) + r * 0.75 + n * 0.5]), -0.05, 0.2)
		o.lugar.origin.y = 7.0
		o.marco(CLARO, 1.3, 2.2, 0.0, 0.18, -0.05, 0.16)
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(CENTRO, 13.2, -0.25))
	o.caja(CLARO, Vector3(-0.5, -0.15, -0.35), Vector3(0.5, 0.2, 0.35))
	if detalle:
		o.copa(CLARO, Vector3(0, 0.2, 0), 1.2)
	_cruz(o, 1.3)
	_libre(o)


static func _cruz(o: Obra, y: float) -> void:
	o.caja("herreria", Vector3(-0.04, y - 0.2, -0.04), Vector3(0.04, y + 1.2, 0.04))
	o.caja("herreria", Vector3(-0.35, y + 0.65, -0.04), Vector3(0.35, y + 0.73, 0.04))


static func _torre(o: Obra, detalle: bool) -> void:
	var c := Vector3(TORRE / 2.0, 0, -TORRE / 2.0)
	var m := TORRE / 2.0
	o.caja(MURO, c + Vector3(-m - 0.15, CIMIENTO, -m), c + Vector3(m, 11.0, m + 0.25))
	o.caja(ZOCALO, c + Vector3(-m - 0.23, CIMIENTO, -m), c + Vector3(m, 1.0, m + 0.33))
	o.cornisa(CLARO, Rect2(-0.15, -TORRE, TORRE + 0.15, TORRE + 0.25), 10.7, 0.6, 0.45)
	# Óculos con marco redondo.
	for y: float in [5.0, 8.6]:
		var r := 0.45 if y < 6.0 else 0.75
		o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(c.x, y, 0.25))
		o.tornear("sombra", PackedVector2Array([Vector2(r * 0.7, 0.0), Vector2(r * 0.7, 0.04), Vector2(0, 0.05)]), Vector3.ZERO, 16 if detalle else 8, false)
		if detalle:
			o.tornear(CLARO, PackedVector2Array([Vector2(r, 0.0), Vector2(r, 0.14), Vector2(r * 0.7, 0.14), Vector2(r * 0.7, 0.0)]), Vector3.ZERO, 20, false)
	_libre(o)
	_campanario(o, c, 11.3, 2.05, 4.3, detalle)
	_campanario(o, c, 16.0, 1.45, 2.6, detalle)
	o.tornear(TEJA, PackedVector2Array([Vector2(1.5, 19.0), Vector2(1.35, 19.7), Vector2(0.95, 20.3), Vector2(0.4, 20.65), Vector2(0.0, 20.7)]), c, 12 if detalle else 8)
	o.tornear(CLARO, PackedVector2Array([Vector2(0.35, 20.5), Vector2(0.32, 21.3), Vector2(0.42, 21.4), Vector2(0.0, 21.9)]), c, 8)
	o.lugar = Transform3D(Basis.IDENTITY, c)
	_cruz(o, 21.9)
	_libre(o)


## Cuerpo de campanas: cuatro pilares, un arco por cara y cornisa.
static func _campanario(o: Obra, c: Vector3, y: float, m: float, alto: float, detalle: bool) -> void:
	var claro := m * 0.95
	for cara in 4:
		o.lugar = Transform3D(Basis(Vector3.UP, cara * PI / 2.0), c + Vector3(0, y, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, m))
		# Inglete: cada cara cede su grueso a la vecina.
		o.muro_con_vano(MURO, m * 2.0 - 0.02, alto, claro, alto * 0.8, 0.0, -0.45, 0.0)
		for lado: float in [-1.0, 1.0]:
			o.caja(CLARO, Vector3(lado * m * 0.78 - m * 0.14, 0, -0.05), Vector3(lado * m * 0.78 + m * 0.14, alto, 0.16))
		if detalle:
			o.marco(CLARO, claro, alto * 0.8, 0.0, 0.14, -0.05, 0.1)
			o.balaustrada(CLARO, -claro / 2.0, claro / 2.0, 0.0, -0.2, 0.7, 0.4)
	_libre(o)
	o.cornisa(CLARO, Rect2(c.x - m, c.z - m, m * 2.0, m * 2.0), y + alto, 0.4, 0.4)
	if detalle:
		o.tornear("bronce", PackedVector2Array([Vector2(m * 0.4, y + alto * 0.35), Vector2(m * 0.33, y + alto * 0.42), Vector2(m * 0.24, y + alto * 0.62), Vector2(0.0, y + alto * 0.72)]), c, 12)
		o.caja("madera", c + Vector3(-m + 0.4, y + alto * 0.72, -0.07), c + Vector3(m - 0.4, y + alto * 0.72 + 0.14, 0.07))
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				o.copa(CLARO, c + Vector3(x * (m + 0.1), y + alto + 0.4, z * (m + 0.1)), 0.9)


## Cúpula roja sobre tambor octagonal, con linternilla. `p` es el centro, a nivel de azotea.
static func _cupula(o: Obra, p: Vector3, r: float, tambor: float, detalle: bool) -> void:
	o.tornear(MURO, PackedVector2Array([Vector2(r, 0.0), Vector2(r, tambor)]), p, 8, false)
	o.tornear(CLARO, PackedVector2Array([Vector2(r, tambor - 0.05), Vector2(r + 0.22, tambor), Vector2(r + 0.22, tambor + 0.2), Vector2(r * 0.9, tambor + 0.22)]), p, 8, false)
	var perfil := PackedVector2Array()
	var pasos := 8 if detalle else 3
	for k in pasos + 1:
		var g := PI / 2.0 * k / pasos
		perfil.append(Vector2(r * 0.95 * cos(g), tambor + 0.15 + r * 0.82 * sin(g)))
	o.tornear(TEJA, perfil, p, 24 if detalle else 12)
	var y := tambor + r * 0.82
	var l := r * 0.15
	o.tornear(MURO, PackedVector2Array([Vector2(l, y - 0.1), Vector2(l, y + l * 2.6)]), p, 8, false)
	o.tornear(CLARO, PackedVector2Array([Vector2(l * 1.35, y + l * 2.6), Vector2(l * 1.35, y + l * 2.9), Vector2(l * 0.8, y + l * 3.6), Vector2(0, y + l * 4.0)]), p, 8, false)
	o.lugar = Transform3D(Basis.IDENTITY, p)
	_cruz(o, y + l * 4.0)
	if detalle and r > 3.0:
		for cara in 4:
			o.lugar = Transform3D(Basis(Vector3.UP, cara * PI / 2.0), p + Vector3(0, tambor + 0.2, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, r * 0.9))
			o.caja(MURO, Vector3(-0.6, 0, -1.0), Vector3(0.6, 1.5, 0.1))
			o.caja("vidrio", Vector3(-0.35, 0.15, 0.0), Vector3(0.35, 1.25, 0.12))
			o.caja(CLARO, Vector3(-0.7, 1.5, -1.0), Vector3(0.7, 1.65, 0.2))
	_libre(o)


## Atrio con muros en talud, balaustrada y escalera hacia la calle.
static func _atrio(o: Obra, detalle: bool) -> void:
	var a := CENTRO - ESCALERA / 2.0
	var b := CENTRO + ESCALERA / 2.0
	var largo := ESCALONES * 0.31
	var fin := ATRIO - 0.6
	o.caja("cantera", Vector3(ATRIO_IZQ, CIMIENTO, -0.3), Vector3(ATRIO_DER, 0.0, fin - largo))
	for tramo: Array in [[ATRIO_IZQ, a], [b, ATRIO_DER]]:
		o.caja("cantera", Vector3(tramo[0], CIMIENTO, fin - largo), Vector3(tramo[1], 0.0, fin))
	for k in ESCALONES if detalle else ESCALONES / 4:
		var n := float(ESCALONES if detalle else ESCALONES / 4)
		var alto := ESCALONES * 0.175 / n
		o.caja("cantera", Vector3(a, CIMIENTO, fin - largo + k * largo / n), Vector3(b, -(k + 1) * alto, fin - largo + (k + 1) * largo / n))
	# Talud: perfil (hacia afuera, y).
	var talud := PackedVector2Array([Vector2(-0.6, CIMIENTO), Vector2(0.8, CIMIENTO), Vector2(0.0, 0.25), Vector2(-0.6, 0.25)])
	var rojo := PackedVector2Array([Vector2(-0.3, CIMIENTO), Vector2(0.88, CIMIENTO), Vector2(0.42, -1.9), Vector2(-0.3, -1.9)])
	var frentes: Array[Array] = [[ATRIO_IZQ, a], [b, ATRIO_DER]]
	for t in frentes:
		o.lugar = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(t[1], 0, ATRIO))
		o.extruir(MURO, talud, 0.0, t[1] - t[0])
		o.extruir(ZOCALO, rojo, 0.0, t[1] - t[0])
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(ATRIO_DER, 0, 0))
	o.extruir(MURO, talud, -2.6, ATRIO)
	o.extruir(ZOCALO, rojo, -2.6, ATRIO)
	o.lugar = Transform3D(Basis(Vector3.UP, PI), Vector3(ATRIO_IZQ, 0, 0))
	o.extruir(MURO, talud, -ATRIO, 0.3)
	o.extruir(ZOCALO, rojo, -ATRIO, 0.3)
	_libre(o)
	for x: float in [ATRIO_IZQ, ATRIO_DER]:
		_esquina(o, MURO, x, Vector2(0.0, 0.25), Vector2(0.8, CIMIENTO))
		_esquina(o, ZOCALO, x, Vector2(0.42, -1.9), Vector2(0.88, CIMIENTO))
	# Balaustrada al frente; barda ciega con filo rojo a los lados.
	for t in frentes:
		if detalle:
			o.balaustrada(CLARO, t[0] + 0.3, t[1] - 0.3, 0.25, ATRIO - 0.3, 1.0, 0.6)
		else:
			o.caja(CLARO, Vector3(t[0], 0.25, ATRIO - 0.45), Vector3(t[1], 1.25, ATRIO - 0.15))
		for x: float in [t[0] + 0.3, t[1] - 0.3]:
			o.caja(MURO, Vector3(x - 0.35, 0.2, ATRIO - 0.65), Vector3(x + 0.35, 1.5, ATRIO + 0.05))
			o.caja(CLARO, Vector3(x - 0.42, 1.5, ATRIO - 0.72), Vector3(x + 0.42, 1.66, ATRIO + 0.12))
			if detalle:
				o.copa(CLARO, Vector3(x, 1.66, ATRIO - 0.3), 0.9)
	for x: float in [ATRIO_IZQ + 0.05, ATRIO_DER - 0.4]:
		o.caja(MURO, Vector3(x, 0.2, 0.0), Vector3(x + 0.35, 1.15, ATRIO - 0.6))
		o.caja(ZOCALO, Vector3(x - 0.06, 1.15, 0.0), Vector3(x + 0.41, 1.25, ATRIO - 0.6))
	# Pretil a los lados del hueco de la escalera y reja de entrada.
	for x: float in [a - 0.3, b]:
		o.caja(MURO, Vector3(x, -0.1, fin - largo), Vector3(x + 0.3, 0.95, fin))
		o.caja(CLARO, Vector3(x - 0.05, 0.95, fin - largo), Vector3(x + 0.35, 1.05, fin))
	if detalle:
		# Las dos hojas, abiertas hacia la calle para poder entrar.
		for x: float in [a + 0.05, b - 0.05]:
			o.lugar = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(x, 0, ATRIO))
			o.barandal(0.0, ESCALERA / 2.0, -2.9, 0.0, 2.4, 0.16)
	_libre(o)


## Cierra la esquina entre dos taludes. `arriba` y `abajo`: (hacia afuera, y).
static func _esquina(o: Obra, material: String, x: float, arriba: Vector2, abajo: Vector2) -> void:
	var s := 1.0 if x > 0.0 else -1.0
	var p := func(v: Vector2, fx: float, fz: float) -> Vector3: return Vector3(x + s * fx * v.x, v.y, ATRIO + fz * v.x)
	var caras := [
		[p.call(arriba, 0, 1), p.call(abajo, 0, 1), p.call(abajo, 1, 1), p.call(arriba, 1, 1)],
		[p.call(arriba, 1, 1), p.call(abajo, 1, 1), p.call(abajo, 1, 0), p.call(arriba, 1, 0)],
		[p.call(arriba, 0, 0), p.call(arriba, 0, 1), p.call(arriba, 1, 1), p.call(arriba, 1, 0)],
	]
	for c: Array in caras:
		if s > 0.0:
			o.cuadro(material, c[0], c[1], c[2], c[3])
		else:
			o.cuadro(material, c[3], c[2], c[1], c[0])

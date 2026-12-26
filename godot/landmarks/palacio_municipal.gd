extends RefCounted
## Palacio Municipal de Xalapa. Su portal da al sur, frente al Parque Juárez.
##
## La planta es de OpenStreetMap y la altura general, del LiDAR de INEGI. Arcos,
## balcones, ventanas y remate se modelaron a mano viendo fotografías; sus
## medidas y el número de vanos son estimados. No incluye el interior.

const Obra := preload("res://landmarks/comun.gd")

# Esquina suroeste, al nivel del portal.
const ESTE := 717821.8
const NORTE := 2160486.5
const ALTURA := 1386.8
const ROTACION_Y := 0.1135
const REEMPLAZA: Array[String] = ["way/146836892"]
## Escalones frente al portal, en (x, fondo): el pipeline no pone nada ahí.
const DESPEJA: Array[Array] = [
	[Vector2(-0.2, -3.2), Vector2(50.5, -3.2), Vector2(50.5, 0.0), Vector2(-0.2, 0.0)],
]

const CERCA := 170.0
const CIMIENTO := -4.0
const LARGO := 50.3
const VANOS := 13
const ANCHO := LARGO / VANOS
const PORTAL := 4.2      # fondo del portal
const ARRANQUE := 3.1    # donde nace el arco, sobre la columna
const PISO := 5.7        # segundo nivel
const TERCERO := 10.6
const CORNISA := 14.0
const AZOTEA := 14.6

const MURO := "moldura_blanca"
const PIEDRA := "cantera"

# Planta en (x, fondo), en metros desde la esquina de la fachada. En U.
const PLANTA: Array[Vector2] = [
	Vector2(LARGO, 0), Vector2(50.1, 14.1), Vector2(50.0, 29.7), Vector2(36.6, 29.6), Vector2(35.3, 13.1),
	Vector2(15.7, 13.2), Vector2(16.2, 29.8), Vector2(21.1, 29.7), Vector2(21.2, 38.9), Vector2(6.6, 39.4), Vector2(0, 0),
]


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "PalacioMunicipal"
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
	_cuerpo(o)
	_portal(o, detalle)
	_pisos(o, detalle)
	_remate(o, detalle)
	for k in PLANTA.size() - 1:
		_costado(o, PLANTA[k], PLANTA[k + 1], detalle)
	return o


static func _cuerpo(o: Obra) -> void:
	var izquierda := Vector2(PLANTA[9].x * PORTAL / PLANTA[9].y, PORTAL)
	var derecha := Vector2(LARGO - 0.06, PORTAL)
	var abajo := PackedVector2Array(PLANTA.slice(1, 10))
	abajo.append(izquierda)
	abajo.append(derecha)
	var arriba := PackedVector2Array([Vector2(0, 0), Vector2(LARGO, 0), derecha, izquierda])
	o.levantar(MURO, abajo, CIMIENTO, AZOTEA - 0.05)
	o.levantar("azotea", abajo, AZOTEA - 0.05, AZOTEA)
	o.levantar(MURO, arriba, PISO - 0.4, AZOTEA - 0.05)
	o.levantar("azotea", arriba, AZOTEA - 0.05, AZOTEA)
	# Piso del portal y escalones: la calle baja hacia el poniente.
	o.caja(PIEDRA, Vector3(-0.1, CIMIENTO, -PORTAL), Vector3(LARGO + 0.1, 0.0, 0.5))
	for k in 9:  # de 17 cm: es lo que sube la cámara al caminar
		o.caja(PIEDRA, Vector3(-0.1, CIMIENTO, 0.5 + k * 0.285), Vector3(LARGO + 0.1, -0.17 * (k + 1), 0.785 + k * 0.285))


static func _centro(k: int) -> float:
	return ANCHO * (k + 0.5)


static func _libre(o: Obra) -> void:
	o.lugar = Transform3D.IDENTITY


## Arco de medio punto que nace sobre columnas.
static func _arco(o: Obra, base: Transform3D, ancho: float, claro: float, detalle: bool) -> void:
	o.lugar = base * Transform3D(Basis.IDENTITY, Vector3(0, ARRANQUE, 0))
	# 5 cm de tramo recto evitan puntos repetidos en la figura.
	o.muro_con_vano(MURO, ancho, PISO - 0.4 - ARRANQUE, claro, claro / 2.0 + 0.05, 0.0, -0.6, 0.0)
	if detalle:
		o.marco(PIEDRA, claro, claro / 2.0 + 0.05, 0.0, 0.24, -0.05, 0.07, 8)


static func _portal(o: Obra, detalle: bool) -> void:
	for k in VANOS:
		_arco(o, Transform3D(Basis.IDENTITY, Vector3(_centro(k), 0, 0)), ANCHO, 3.0, detalle)
	for lado: float in [0.0, LARGO]:
		var giro := Basis(Vector3.UP, -PI / 2.0 if lado == 0.0 else PI / 2.0)
		_arco(o, Transform3D(giro, Vector3(lado, 0, -PORTAL / 2.0)), PORTAL, 2.8, detalle)
	_libre(o)
	for k in VANOS + 1:
		var x := clampf(k * ANCHO, 0.4, LARGO - 0.4)
		var esquina := k == 0 or k == VANOS
		o.caja(PIEDRA, Vector3(x - 0.4, 0.0, -0.7), Vector3(x + 0.4, 0.45, 0.1))
		o.caja(PIEDRA, Vector3(x - 0.44, ARRANQUE - 0.2, -0.74), Vector3(x + 0.44, ARRANQUE + 0.02, 0.14))
		if esquina or not detalle:
			var m := 0.36 if esquina else 0.26
			o.caja(PIEDRA, Vector3(x - m, 0.45, -0.3 - m), Vector3(x + m, ARRANQUE - 0.2, -0.3 + m))
			continue
		o.tornear(PIEDRA, PackedVector2Array([Vector2(0.38, 0.45), Vector2(0.38, 0.55), Vector2(0.3, 0.66), Vector2(0.31, 1.4),
			Vector2(0.26, ARRANQUE - 0.42), Vector2(0.3, ARRANQUE - 0.38), Vector2(0.38, ARRANQUE - 0.2)]), Vector3(x, 0, -0.3), 12)
	# Puertas y ventanas del fondo del portal, y faroles entre arcos.
	for k in VANOS:
		var fondo := Transform3D(Basis.IDENTITY, Vector3(_centro(k), 0, -PORTAL))
		o.lugar = fondo
		if k % 2 == 0:
			var ancho := 2.4 if k == VANOS / 2 else 1.7
			o.extruir("madera", Obra.vano(ancho, 3.7, 0.0), -0.1, 0.05)
			if detalle:
				o.marco(PIEDRA, ancho, 3.7, 0.0, 0.22, -0.1, 0.12)
		else:
			o.lugar = fondo * Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0))
			_ventana(o, 1.5, 2.4, detalle)
		if detalle and k > 0 and k % 2 == 0:
			o.lugar = Transform3D(Basis.IDENTITY, Vector3(k * ANCHO, 4.6, 0))
			_farol(o)
	_libre(o)


## Farol de pared sobre un brazo de hierro.
static func _farol(o: Obra) -> void:
	o.caja("herreria", Vector3(-0.03, 0.0, 0.0), Vector3(0.03, 0.06, 0.6))
	o.caja("herreria", Vector3(-0.03, -0.35, 0.0), Vector3(0.03, 0.06, 0.05))
	o.tornear("farol", PackedVector2Array([Vector2(0.0, -0.55), Vector2(0.09, -0.52), Vector2(0.15, -0.15), Vector2(0.0, -0.14)]), Vector3(0, 0, 0.55), 6, false)
	o.tornear("herreria", PackedVector2Array([Vector2(0.18, -0.15), Vector2(0.05, 0.0), Vector2(0.0, 0.02)]), Vector3(0, 0, 0.55), 6, false)


## Ventana recta con marco de cantera. Con `puerta` llega al piso y no lleva repisa.
static func _ventana(o: Obra, ancho: float, alto: float, detalle: bool, puerta := false) -> void:
	var m := ancho / 2.0
	o.caja("vidrio", Vector3(-m, 0.0, -0.1), Vector3(m, alto, 0.03))
	if not detalle:
		return
	for lado: float in [-1.0, 1.0]:
		var a := minf(lado * m, lado * (m + 0.2))
		o.caja(PIEDRA, Vector3(a, 0.0, -0.1), Vector3(a + 0.2, alto, 0.13))
	o.caja(PIEDRA, Vector3(-m - 0.2, alto, -0.1), Vector3(m + 0.2, alto + 0.22, 0.13))
	o.caja(PIEDRA, Vector3(-m - 0.32, alto + 0.22, -0.1), Vector3(m + 0.32, alto + 0.36, 0.28))
	if not puerta:
		o.caja(PIEDRA, Vector3(-m - 0.28, -0.16, -0.1), Vector3(m + 0.28, 0.0, 0.22))
	_hojas(o, m, alto)


static func _hojas(o: Obra, m: float, alto: float) -> void:
	for x: float in [-m + 0.05, 0.0, m - 0.05]:
		o.caja("madera", Vector3(x - 0.05, 0.0, 0.0), Vector3(x + 0.05, alto, 0.07))
	for y: float in [0.06, alto * 0.7]:
		o.caja("madera", Vector3(-m, y - 0.05, 0.0), Vector3(m, y + 0.05, 0.065))


static func _pisos(o: Obra, detalle: bool) -> void:
	# Balcón corrido del segundo nivel, imposta del tercero y cornisa.
	o.caja(PIEDRA, Vector3(-0.1, PISO - 0.4, -0.05), Vector3(LARGO + 0.1, PISO - 0.2, 0.45))
	o.caja(PIEDRA, Vector3(-0.15, PISO - 0.2, -0.05), Vector3(LARGO + 0.15, PISO, 0.95))
	o.caja(PIEDRA, Vector3(-0.05, TERCERO - 0.25, -0.05), Vector3(LARGO + 0.05, TERCERO, 0.2))
	o.cornisa(PIEDRA, Rect2(0, -PORTAL, LARGO, PORTAL), CORNISA, AZOTEA - CORNISA, 0.55)
	if detalle:
		o.barandal(0.0, LARGO, PISO, 0.85)
		for k in range(0, VANOS * 2 + 1):
			var x := clampf(k * ANCHO / 2.0, 0.12, LARGO - 0.12)
			o.extruir(PIEDRA, PackedVector2Array([Vector2(x - 0.1, PISO - 0.75), Vector2(x + 0.1, PISO - 0.75), Vector2(x + 0.1, PISO - 0.2), Vector2(x - 0.1, PISO - 0.2)]), 0.0, 0.6)
	else:
		o.caja("herreria", Vector3(0, PISO + 0.9, 0.82), Vector3(LARGO, PISO + 1.0, 0.87))
	for k in VANOS:
		var c := _centro(k)
		o.lugar = Transform3D(Basis.IDENTITY, Vector3(c, PISO, 0))
		_ventana(o, 1.45, 3.2, detalle, true)
		# Tercer nivel: dos ventanas de arco por vano, con su barandal.
		for lado: float in [-0.8, 0.8]:
			o.lugar = Transform3D(Basis.IDENTITY, Vector3(c + lado, TERCERO, 0))
			o.extruir("vidrio", Obra.vano(1.2, 2.5, 0.0, 5 if detalle else 2), -0.1, 0.03)
			if detalle:
				o.marco(PIEDRA, 1.2, 2.5, 0.0, 0.2, -0.1, 0.13)
				_hojas(o, 0.6, 1.9)
		if detalle:
			o.lugar = Transform3D(Basis.IDENTITY, Vector3(c, TERCERO, 0))
			o.caja(PIEDRA, Vector3(-1.65, -0.12, 0.0), Vector3(1.65, 0.0, 0.5))
			o.barandal(-1.6, 1.6, 0.0, 0.44, 0.9)
	_libre(o)


## Pretil con remate mixtilíneo, escudo y asta en el vano central.
static func _remate(o: Obra, detalle: bool) -> void:
	o.caja(MURO, Vector3(0, AZOTEA, -0.35), Vector3(LARGO, AZOTEA + 0.75, 0.0))
	o.caja(PIEDRA, Vector3(-0.05, AZOTEA + 0.75, -0.42), Vector3(LARGO + 0.05, AZOTEA + 0.87, 0.08))
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(LARGO / 2.0, AZOTEA, 0))
	var pasos := 7 if detalle else 2
	var figura := PackedVector2Array([Vector2(-3.4, 0.0), Vector2(3.4, 0.0)])
	for k in pasos + 1:
		var g := PI / 2.0 * k / pasos
		figura.append(Vector2(3.4 - 1.5 * sin(g), 2.4 - 1.5 * cos(g)))
	figura.append_array([Vector2(1.45, 2.4), Vector2(1.45, 3.0), Vector2(-1.45, 3.0), Vector2(-1.45, 2.4)])
	for k in range(pasos, -1, -1):
		var g := PI / 2.0 * k / pasos
		figura.append(Vector2(-3.4 + 1.5 * sin(g), 2.4 - 1.5 * cos(g)))
	o.extruir(MURO, figura, -0.4, 0.12)
	o.caja(PIEDRA, Vector3(-1.6, 3.0, -0.48), Vector3(1.6, 3.18, 0.22))
	o.tornear("herreria", PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.04, 8.0), Vector2(0.0, 8.05)]), Vector3(0, 0, -0.9), 6)
	_bandera(o, Vector3(0.05, 6.4, -0.9), 4 if detalle else 1)
	if detalle:
		var escudo := PackedVector2Array([Vector2(-0.62, 2.55), Vector2(-0.62, 1.35)])
		for k in 7:
			var g := PI + PI * k / 6.0
			escudo.append(Vector2(0.62 * cos(g), 1.35 + 0.75 * sin(g)))
		escudo.append(Vector2(0.62, 2.55))
		var chico := PackedVector2Array()
		for p in escudo:
			chico.append(Vector2(p.x * 0.75, 1.6 + (p.y - 1.6) * 0.78))
		o.extruir(PIEDRA, escudo, 0.1, 0.24)
		o.extruir("bronce", chico, 0.2, 0.3)
		for lado: float in [-1.0, 1.0]:
			o.copa(PIEDRA, Vector3(lado * 3.15, 0.87, -0.15), 0.9)
	_libre(o)


static func _bandera(o: Obra, p: Vector3, pasos: int) -> void:
	var telas := ["toldo_verde", "moldura_blanca", "tela_roja"]
	for k in 3 * pasos:
		var x0 := k * 0.8 / pasos
		var x1 := (k + 1) * 0.8 / pasos
		var a := p + Vector3(x0, -0.05 * x0, 0.13 * sin(x0 * 3.4))
		var b := p + Vector3(x1, -0.05 * x1, 0.13 * sin(x1 * 3.4))
		var h := Vector3(0, 1.35, 0)
		var tela: String = telas[k / pasos]
		o.cuadro(tela, a, b, b + h, a + h)
		o.cuadro(tela, b, a, a + h, b + h)


## Costados y patio trasero. El terreno sube hacia el fondo y tapa la planta baja.
static func _costado(o: Obra, a: Vector2, b: Vector2, detalle: bool) -> void:
	var d := b - a
	var m := d.length() / 2.0
	var x := Vector3(d.x, 0, -d.y).normalized()
	var base := Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3((a.x + b.x) / 2.0, 0, -(a.y + b.y) / 2.0))
	o.lugar = base
	o.caja(MURO, Vector3(-m, AZOTEA - 0.05, -0.3), Vector3(m, AZOTEA + 0.75, 0.0))
	o.caja(PIEDRA, Vector3(-m, CORNISA + 0.2, -0.1), Vector3(m, AZOTEA, 0.25))
	o.caja(PIEDRA, Vector3(-m, TERCERO - 0.25, -0.1), Vector3(m, TERCERO, 0.12))
	var n := int(m * 2.0 / 3.9)
	for k in n:
		var c := lerpf(-m, m, (k + 0.5) / n)
		o.lugar = base * Transform3D(Basis.IDENTITY, Vector3(c, PISO + 0.7, 0))
		_ventana(o, 1.4, 2.4, detalle)
		o.lugar = base * Transform3D(Basis.IDENTITY, Vector3(c, TERCERO + 0.6, 0))
		_ventana(o, 1.4, 1.9, detalle)
	_libre(o)

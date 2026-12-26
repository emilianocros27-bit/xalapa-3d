extends RefCounted
## Palacio de Gobierno de Veracruz, en Xalapa. Su fachada principal da al norte,
## frente a la Catedral.
##
## La planta y el patio son de OpenStreetMap y la altura general, del LiDAR de
## INEGI. Portal, balcones, torreones y remate se modelaron a mano viendo
## fotografías; sus medidas son estimadas. No incluye el interior.

const Obra := preload("res://landmarks/comun.gd")

# Esquina noreste, al nivel del portal.
const ESTE := 718025.3
const NORTE := 2160502.7
const ALTURA := 1385.8
const ROTACION_Y := -2.9906
const REEMPLAZA: Array[String] = ["relation/19247480"]

const CERCA := 170.0
const CIMIENTO := -9.0
const LARGO := 89.1
const TORREON := 8.4     # dos vanos en cada extremo
const TRAMOS := 19       # vanos entre los torreones
const PORTAL := 4.6      # fondo del portal
const PISO := 6.4        # piso del balcón
const CORNISA := 11.9
const AZOTEA := 12.5

const MURO := "muro_verde"
const CLARO := "moldura_blanca"

# Planta en (x, fondo), en metros desde la esquina de la fachada.
const FONDO_IZQ := Vector2(-14.4, 80.3)
const FONDO_DER := Vector2(91.8, 50.7)
const PATIO := Rect2(63.0, 21.0, 14.6, 14.7)


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "PalacioGobierno"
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
	_fachada(o, detalle)
	_torreon(o, 0.0, detalle)
	_torreon(o, LARGO - TORREON, detalle)
	_remate(o, detalle)
	_costado(o, Vector2(LARGO, 0), FONDO_DER, 0.0, detalle)
	_costado(o, FONDO_DER, FONDO_IZQ, -5.6, detalle)
	_costado(o, FONDO_IZQ, Vector2(0, 0), -1.0, detalle)
	_patio(o, detalle)
	return o


static func _izquierda(fondo: float) -> float:
	return FONDO_IZQ.x * fondo / FONDO_IZQ.y


static func _derecha(fondo: float) -> float:
	return LARGO + (FONDO_DER.x - LARGO) * fondo / FONDO_DER.y


static func _cuerpo(o: Obra) -> void:
	var a := PATIO.position
	var b := PATIO.end
	# Alrededor del patio, en cuatro partes; las caras internas no se ven.
	var plantas: Array[PackedVector2Array] = [
		[Vector2(_izquierda(PORTAL), PORTAL), Vector2(_derecha(PORTAL), PORTAL), Vector2(_derecha(a.y), a.y), Vector2(_izquierda(a.y), a.y)],
		[Vector2(_izquierda(a.y), a.y), Vector2(a.x, a.y), Vector2(a.x, b.y), Vector2(_izquierda(b.y), b.y)],
		[Vector2(b.x, a.y), Vector2(_derecha(a.y), a.y), Vector2(_derecha(b.y), b.y), Vector2(b.x, b.y)],
		[Vector2(_izquierda(b.y), b.y), Vector2(_derecha(b.y), b.y), FONDO_DER, FONDO_IZQ],
	]
	for p in plantas:
		o.levantar(MURO, p, CIMIENTO, AZOTEA - 0.05)
		o.levantar("azotea", p, AZOTEA - 0.05, AZOTEA)
	# Planta alta sobre el portal, y el piso del portal.
	o.caja(MURO, Vector3(0, PISO - 0.4, -PORTAL), Vector3(LARGO, AZOTEA - 0.05, 0))
	o.caja("azotea", Vector3(0.2, AZOTEA - 0.05, -PORTAL), Vector3(LARGO - 0.2, AZOTEA, -0.2))
	o.caja("cantera", Vector3(-0.3, CIMIENTO, -PORTAL), Vector3(LARGO + 0.3, 0.0, 0.5))


## Centro y ancho de cada vano de la fachada.
static func _vanos() -> Array[Vector2]:
	var salida: Array[Vector2] = []
	for k in 2:
		salida.append(Vector2(TORREON * (k + 0.5) / 2.0, TORREON / 2.0))
	var w := (LARGO - 2.0 * TORREON) / TRAMOS
	for k in TRAMOS:
		salida.append(Vector2(TORREON + w * (k + 0.5), w))
	for k in 2:
		salida.append(Vector2(LARGO - TORREON + TORREON * (k + 0.5) / 2.0, TORREON / 2.0))
	return salida


static func _poner(o: Obra, x: float, y: float, z := 0.0) -> void:
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func _fachada(o: Obra, detalle: bool) -> void:
	var vanos := _vanos()
	for k in vanos.size():
		var c := vanos[k].x
		var w := vanos[k].y
		_poner(o, c, 0.0)
		o.muro_con_vano(MURO, w, PISO - 0.4, 2.55, 5.1, 0.0, -0.7, 0.0)
		if not detalle:
			o.caja("vidrio", Vector3(-0.75, PISO + 0.1, -0.1), Vector3(0.75, PISO + 3.5, 0.03))
			_toldo(o, PISO + 3.7)
			continue
		o.marco(CLARO, 2.55, 5.1, 0.0, 0.2, -0.05, 0.1, 7)
		o.extruir(CLARO, PackedVector2Array([Vector2(-0.16, 5.05), Vector2(0.16, 5.05), Vector2(0.24, 5.6), Vector2(-0.24, 5.6)]), 0.0, 0.2)
		# Puerta del fondo del portal y farol colgante.
		o.lugar = Transform3D(Basis.IDENTITY, Vector3(c, 0, -PORTAL))
		if k % 2 == 0:
			o.extruir("madera", Obra.vano(1.7, 3.6, 0.0), -0.1, 0.06)
			o.marco(CLARO, 1.7, 3.6, 0.0, 0.2, -0.1, 0.12)
		else:
			o.lugar.origin.y = 1.1
			_ventana(o, 1.3, 2.4, 0.0)
		_poner(o, c, 0.0, -PORTAL / 2.0)
		o.caja("herreria", Vector3(-0.015, 4.5, -0.015), Vector3(0.015, PISO - 0.4, 0.015))
		o.tornear("bronce", PackedVector2Array([Vector2(0.1, 3.9), Vector2(0.17, 4.35), Vector2(0.0, 4.6)]), Vector3.ZERO, 6, false)
		# Puerta-balcón de la planta alta, con guardapolvo y toldo.
		_poner(o, c, PISO + 0.1)
		_ventana(o, 1.5, 3.4, 0.0, true)
		o.caja(CLARO, Vector3(-1.05, 3.62, -0.05), Vector3(1.05, 3.8, 0.28))
		_toldo(o, 3.6)
	_libre(o)
	# Pares de columnas abajo y pilastras arriba, entre vano y vano.
	for k in vanos.size() + 1:
		var x := 0.0 if k == 0 else vanos[k - 1].x + vanos[k - 1].y / 2.0
		x = clampf(x, 0.45, LARGO - 0.45)
		_columna(o, x, detalle)
	# Balcón corrido, cornisas y balaustrada.
	o.caja(CLARO, Vector3(-0.1, PISO - 0.4, -0.05), Vector3(LARGO + 0.1, PISO - 0.2, 0.75))
	o.caja(CLARO, Vector3(-0.2, PISO - 0.2, -0.05), Vector3(LARGO + 0.2, PISO, 1.25))
	o.caja(CLARO, Vector3(0, CORNISA - 0.6, -0.05), Vector3(LARGO, CORNISA - 0.4, 0.2))
	o.cornisa(CLARO, Rect2(0, -PORTAL, LARGO, PORTAL), CORNISA, AZOTEA - CORNISA, 0.6)
	if not detalle:
		o.caja("herreria", Vector3(0, PISO + 0.9, 1.1), Vector3(LARGO, PISO + 1.0, 1.15))
		o.caja(CLARO, Vector3(TORREON, AZOTEA, -0.15), Vector3(LARGO - TORREON, AZOTEA + 0.9, 0.15))
		return
	o.barandal(0.0, LARGO, PISO, 1.12)
	for x in range(1, int(LARGO / 0.7)):
		o.caja(CLARO, Vector3(x * 0.7 - 0.1, CORNISA - 0.22, 0.0), Vector3(x * 0.7 + 0.1, CORNISA, 0.3))
	for x in range(0, int(LARGO / 1.25) + 1):
		o.extruir(CLARO, PackedVector2Array([Vector2(x * 1.25 - 0.09, PISO - 0.75), Vector2(x * 1.25 + 0.09, PISO - 0.75), Vector2(x * 1.25 + 0.09, PISO - 0.2), Vector2(x * 1.25 - 0.09, PISO - 0.2)]), 0.0, 0.7)
	for k in range(2, 2 + TRAMOS):
		var c := vanos[k]
		o.balaustrada(CLARO, c.x - c.y / 2.0 + 0.3, c.x + c.y / 2.0 - 0.3, AZOTEA, 0.0)
		if k > 2:
			_pedestal(o, c.x - c.y / 2.0, AZOTEA, 0.0)


static func _libre(o: Obra) -> void:
	o.lugar = Transform3D.IDENTITY


static func _pedestal(o: Obra, x: float, y: float, z: float) -> void:
	o.caja(CLARO, Vector3(x - 0.3, y, z - 0.25), Vector3(x + 0.3, y + 1.05, z + 0.25))
	o.caja(CLARO, Vector3(x - 0.36, y + 1.05, z - 0.31), Vector3(x + 0.36, y + 1.15, z + 0.31))
	o.copa(CLARO, Vector3(x, y + 1.15, z), 0.85)


static func _columna(o: Obra, x: float, detalle: bool) -> void:
	if not detalle:
		o.caja(CLARO, Vector3(x - 0.4, 0.0, 0.0), Vector3(x + 0.4, PISO - 0.4, 0.4))
		o.caja(CLARO, Vector3(x - 0.35, PISO, 0.0), Vector3(x + 0.35, CORNISA - 0.6, 0.15))
		return
	o.caja(CLARO, Vector3(x - 0.48, 0.0, -0.02), Vector3(x + 0.48, 0.75, 0.55))
	o.caja(CLARO, Vector3(x - 0.48, 5.55, -0.02), Vector3(x + 0.48, PISO - 0.4, 0.55))
	for lado: float in [-0.23, 0.23]:
		o.tornear(CLARO, PackedVector2Array([Vector2(0.21, 0.75), Vector2(0.21, 0.87), Vector2(0.165, 1.0), Vector2(0.17, 2.6), Vector2(0.14, 5.2), Vector2(0.19, 5.35), Vector2(0.21, 5.55)]),
			Vector3(x + lado, 0.0, 0.3), 8)
		o.caja(CLARO, Vector3(x + lado - 0.15, PISO, 0.0), Vector3(x + lado + 0.15, CORNISA - 1.0, 0.16))
		o.caja(CLARO, Vector3(x + lado - 0.2, CORNISA - 1.0, 0.0), Vector3(x + lado + 0.2, CORNISA - 0.6, 0.24))
		o.caja(CLARO, Vector3(x + lado - 0.2, PISO, 0.0), Vector3(x + lado + 0.2, PISO + 0.35, 0.22))


## Toldo de tela sobre un vano. `y` es la orilla de arriba.
static func _toldo(o: Obra, y: float, m := 0.95) -> void:
	var a := Vector3(-m, y, 0.05)
	var b := Vector3(m, y, 0.05)
	var c := Vector3(m, y - 0.95, 1.05)
	var d := Vector3(-m, y - 0.95, 1.05)
	var caida := Vector3(0, -0.25, 0)
	for v: Array in [[a, d, c, b], [d, d + caida, c + caida, c]]:
		o.cuadro("toldo_verde", v[0], v[1], v[2], v[3])
		o.cuadro("toldo_verde", v[3], v[2], v[1], v[0])
	for lado: Array in [[a, Vector3(-m, y - 0.95, 0.05), d], [b, c, Vector3(m, y - 0.95, 0.05)]]:
		o.tri("toldo_verde", lado[0], lado[1], lado[2])
		o.tri("toldo_verde", lado[0], lado[2], lado[1])


static func _ventana(o: Obra, ancho: float, alto: float, apuntado: float, puerta := false, sencilla := false) -> void:
	var recta := apuntado == 0.0
	if recta:
		o.caja("vidrio", Vector3(-ancho / 2.0, 0.0, -0.1), Vector3(ancho / 2.0, alto, 0.03))
		o.caja(CLARO, Vector3(-ancho / 2.0 - 0.2, 0.0, -0.1), Vector3(-ancho / 2.0, alto + 0.2, 0.14))
		o.caja(CLARO, Vector3(ancho / 2.0, 0.0, -0.1), Vector3(ancho / 2.0 + 0.2, alto + 0.2, 0.14))
		o.caja(CLARO, Vector3(-ancho / 2.0, alto, -0.1), Vector3(ancho / 2.0, alto + 0.2, 0.14))
	if not puerta:
		o.caja(CLARO, Vector3(-ancho / 2.0 - 0.3, -0.16, -0.1), Vector3(ancho / 2.0 + 0.3, 0.0, 0.24))
	if sencilla:
		o.caja("madera", Vector3(-0.06, 0.0, 0.0), Vector3(0.06, alto, 0.07))
		o.caja("madera", Vector3(-ancho / 2.0, alto * 0.7, 0.0), Vector3(ancho / 2.0, alto * 0.7 + 0.1, 0.065))
		return
	# Hojas de madera: marco, parteluz y travesaños.
	for x: float in [-ancho / 2.0 + 0.05, -0.05, 0.05, ancho / 2.0 - 0.05]:
		o.caja("madera", Vector3(x - 0.05, 0.0, 0.0), Vector3(x + 0.05, alto, 0.07))
	for y: float in [0.06, alto * 0.3, alto * 0.72, alto - 0.05]:
		o.caja("madera", Vector3(-ancho / 2.0, y - 0.05, 0.0), Vector3(ancho / 2.0, y + 0.05, 0.065))
	if puerta:
		o.caja("madera", Vector3(-ancho / 2.0, 0.0, 0.0), Vector3(ancho / 2.0, alto * 0.28, 0.05))


## Tercer piso de cada esquina.
static func _torreon(o: Obra, x0: float, detalle: bool) -> void:
	var x1 := x0 + TORREON
	var alto := 17.3
	var fondo := -8.0
	o.caja(MURO, Vector3(x0 + 0.1, AZOTEA - 0.1, fondo), Vector3(x1 - 0.1, alto, 0.0))
	o.cornisa(CLARO, Rect2(x0 + 0.1, fondo, TORREON - 0.2, -fondo), alto - 0.1, 0.55, 0.5)
	o.caja("azotea", Vector3(x0 + 0.1, alto + 0.45, fondo), Vector3(x1 - 0.1, alto + 0.5, 0.0))
	var caras: Array[Transform3D] = [Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, 0, 0)),
		Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x1 - 0.1, 0, fondo / 2.0)),
		Transform3D(Basis(Vector3.UP, PI), Vector3((x0 + x1) / 2.0, 0, fondo)),
		Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(x0 + 0.1, 0, fondo / 2.0))]
	for k in 4:
		var m := (TORREON - 0.2) / 2.0 if k % 2 == 0 else -fondo / 2.0
		o.lugar = caras[k]
		if not detalle:
			o.caja(CLARO, Vector3(-m, alto + 0.45, -0.3), Vector3(m, alto + 1.4, 0.0))
			continue
		for x: float in [-m + 0.35, 0.0, m - 0.35]:
			o.caja(CLARO, Vector3(x - 0.28, AZOTEA, -0.05), Vector3(x + 0.28, alto - 0.1, 0.15))
		o.balaustrada(CLARO, -m + 0.3, m - 0.3, alto + 0.45, -0.1)
		_pedestal(o, -m + 0.1, alto + 0.45, -0.1)
		for x: float in [-m / 2.0, m / 2.0]:
			o.lugar = caras[k] * Transform3D(Basis.IDENTITY, Vector3(x, AZOTEA + 0.9, 0))
			_ventana(o, 1.3, 2.5, 0.0)
			o.caja(CLARO, Vector3(-0.95, 2.75, -0.05), Vector3(0.95, 2.93, 0.26))
			if k == 0:
				_toldo(o, 2.75, 0.85)
	_libre(o)


## Frontón central con escudo, reloj, campana y asta bandera.
static func _remate(o: Obra, detalle: bool) -> void:
	_poner(o, LARGO / 2.0, AZOTEA, 0.0)
	o.caja(CLARO, Vector3(-3.6, 0.0, -0.5), Vector3(3.6, 1.5, 0.25))
	var figura := PackedVector2Array([Vector2(-2.6, 1.5), Vector2(2.6, 1.5)])
	var pasos := 8 if detalle else 2
	for lado: float in [1.0, -1.0]:
		for k in pasos + 1:
			var t := float(k) / pasos if lado > 0.0 else 1.0 - float(k) / pasos
			# Curva cóncava de voluta, que sube hacia el centro.
			figura.append(Vector2(lado * lerpf(2.6, 1.15, sin(t * PI / 2.0)), lerpf(1.5, 4.0, 1.0 - cos(t * PI / 2.0))))
	o.extruir(MURO, figura, -0.45, 0.15)
	o.caja(CLARO, Vector3(-1.4, 4.0, -0.55), Vector3(1.4, 4.25, 0.35))
	o.lugar = Transform3D(Obra.DE_FRENTE, Vector3(LARGO / 2.0, AZOTEA + 4.95, 0.0))
	var lados := 24 if detalle else 8
	o.tornear(CLARO, PackedVector2Array([Vector2(0.0, -0.45), Vector2(0.95, -0.45), Vector2(0.95, 0.2), Vector2(0.72, 0.24), Vector2(0.72, 0.15), Vector2(0.0, 0.16)]), Vector3.ZERO, lados, false)
	_poner(o, LARGO / 2.0, AZOTEA, 0.0)
	o.tornear("herreria", PackedVector2Array([Vector2(0.09, 4.3), Vector2(0.05, 15.0), Vector2(0.0, 15.1)]), Vector3(0, 0, -0.8), 8)
	_bandera(o, Vector3(0.06, 13.0, -0.8), detalle)
	if detalle:
		for k in 12:
			var g := Vector2.from_angle(TAU * k / 12.0) * 0.57
			o.caja("herreria", Vector3(g.x - 0.04, 4.95 + g.y - 0.04, 0.15), Vector3(g.x + 0.04, 4.95 + g.y + 0.04, 0.2))
		o.caja("herreria", Vector3(-0.03, 4.95, 0.15), Vector3(0.03, 5.42, 0.21))
		o.caja("herreria", Vector3(0.0, 4.92, 0.15), Vector3(0.34, 4.98, 0.21))
		o.extruir("sombra", _corrida(Obra.vano(1.1, 1.9, 0.0), Vector2(0, 1.75)), 0.1, 0.17)
		_poner(o, LARGO / 2.0, AZOTEA + 1.75, 0.15)
		o.marco(CLARO, 1.1, 1.9, 0.0, 0.16, -0.05, 0.14)
		o.tornear("bronce", PackedVector2Array([Vector2(0.4, 0.45), Vector2(0.32, 0.6), Vector2(0.23, 0.95), Vector2(0.18, 1.2), Vector2(0.0, 1.32)]), Vector3(0, 0, 0.35), 12)
		_poner(o, LARGO / 2.0, AZOTEA, 0.0)
		for lado: float in [-1.0, 1.0]:
			_pedestal(o, lado * 3.3, 1.5 - 0.35, -0.1)
			o.copa(CLARO, Vector3(lado * 1.15, 4.25, -0.1), 0.7)
	_libre(o)


static func _corrida(f: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var g := PackedVector2Array()
	for p in f:
		g.append(p + d)
	return g


static func _bandera(o: Obra, p: Vector3, detalle: bool) -> void:
	var telas := ["toldo_verde", CLARO, "tela_roja"]
	var pasos := 4 if detalle else 1
	for t in 3:
		for k in pasos:
			var x0 := (t + float(k) / pasos) * 1.0
			var x1 := (t + float(k + 1) / pasos) * 1.0
			var a := p + Vector3(x0, -0.05 * x0, 0.16 * sin(x0 * 3.0))
			var b := p + Vector3(x1, -0.05 * x1, 0.16 * sin(x1 * 3.0))
			var h := Vector3(0, 1.7, 0)
			o.cuadro(telas[t], a, b, b + h, a + h)
			o.cuadro(telas[t], b, a, a + h, b + h)


## Costado o fondo: ventanas en dos o tres pisos, según lo que baje la calle.
static func _costado(o: Obra, a: Vector2, b: Vector2, suelo: float, detalle: bool) -> void:
	var d := b - a
	var largo := d.length()
	var x := Vector3(d.x, 0, -d.y).normalized()
	o.lugar = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3((a.x + b.x) / 2.0, 0, -(a.y + b.y) / 2.0))
	var base := o.lugar
	var m := largo / 2.0
	for y: float in [PISO - 0.4, AZOTEA - 0.6]:
		o.caja(CLARO, Vector3(-m, y, -0.1), Vector3(m, y + 0.3, 0.25))
		o.caja(CLARO, Vector3(-m, y + 0.3, -0.1), Vector3(m, y + 0.5, 0.45))
	o.caja(CLARO, Vector3(-m, AZOTEA - 0.1, -0.35), Vector3(m, AZOTEA + 0.9, 0.0))
	if suelo < -3.0:
		o.caja(CLARO, Vector3(-m, -0.3, -0.1), Vector3(m, 0.0, 0.25))
	var n := int(largo / 4.2)
	var pisos: Array[float] = [1.0, PISO + 0.7]
	if suelo < -3.0:
		pisos.append(-4.4)
	for k in n:
		var c := lerpf(-m, m, (k + 0.5) / n)
		if detalle:
			o.lugar = base
			var borde := lerpf(-m, m, float(k) / n)
			o.caja(CLARO, Vector3(maxf(borde - 0.3, -m), suelo - 2.0, -0.1), Vector3(borde + 0.3, AZOTEA - 0.6, 0.14))
		for y in pisos:
			o.lugar = base * Transform3D(Basis.IDENTITY, Vector3(c, y, 0))
			if not detalle:
				o.caja("vidrio", Vector3(-0.7, 0.0, -0.1), Vector3(0.7, 2.8, 0.03))
				continue
			_ventana(o, 1.4, 2.8, 0.0, false, true)
			o.caja(CLARO, Vector3(-1.0, 3.05, -0.05), Vector3(1.0, 3.22, 0.28))
			if y > 5.0:
				_toldo(o, 3.05, 0.9)
	_libre(o)


## Patio con arcada en los dos pisos.
static func _patio(o: Obra, detalle: bool) -> void:
	o.caja("cantera", Vector3(PATIO.position.x, CIMIENTO, -PATIO.end.y), Vector3(PATIO.end.x, -0.02, -PATIO.position.y))
	if not detalle:
		return
	var c := PATIO.get_center()
	for cara in 4:
		var giro := Basis(Vector3.UP, cara * PI / 2.0)
		for k in 4:
			for piso in 2:
				# Mira al centro del patio desde cada lado.
				o.lugar = Transform3D(giro, Vector3(c.x, 0, -c.y)) * Transform3D(Basis.IDENTITY, Vector3((k - 1.5) * 3.4, 0.1 + piso * PISO, -PATIO.size.x / 2.0))
				o.extruir("sombra", Obra.vano(2.4, 4.6, 0.0), -0.1, 0.03)
				o.marco(CLARO, 2.4, 4.6, 0.0, 0.22, -0.1, 0.18)
				if piso == 1:
					o.barandal(-1.2, 1.2, 0.0, 0.12)
	_libre(o)

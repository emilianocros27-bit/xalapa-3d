extends RefCounted
## El Beaterio (Templo Expiatorio Sagrado Corazón de Jesús), en Xalapa: fachada
## larga a la calle, con dos puertas, vitrales y dos campanarios redondos.
##
## La planta es de OpenStreetMap; el suelo y el alto de los techos, del LiDAR de
## INEGI. La fachada se modeló viendo fotografías de Wikimedia Commons, con
## medidas estimadas. Los costados, la bóveda y la parte de atrás no salen en
## ellas: son una suposición. No incluye el interior.

const Obra := preload("res://landmarks/comun.gd")

# Extremo poniente de la fachada, al nivel del piso de las puertas.
# Va 0.9 m al sur de la huella, pegada a la banqueta, como la ve el LiDAR.
const ESTE := 718117.1
const NORTE := 2160416.6
const ALTURA := 1383.4
const ROTACION_Y := -0.1316
const REEMPLAZA: Array[String] = ["way/470705602"]
## Banqueta frente a cada puerta, en (x, fondo).
const DESPEJA: Array[Array] = [
	[Vector2(7.6, -2.0), Vector2(10.8, -2.0), Vector2(10.8, 0.0), Vector2(7.6, 0.0)],
	[Vector2(20.9, -2.0), Vector2(24.1, -2.0), Vector2(24.1, 0.0), Vector2(20.9, 0.0)],
]

const AMBAR := "muro_ambar"
const ROJO := "moldura_ladrillo"
const PUERTA := "caoba"

const CIMIENTO := -2.0
# Contorno en (x, fondo), antihorario visto desde arriba.
const CONTORNO: Array[Vector2] = [Vector2(0, 0), Vector2(27.44, 0), Vector2(26.0, 23.9), Vector2(25.0, 38.6), Vector2(9.9, 37.7), Vector2(11.7, 9.0), Vector2(-0.3, 8.9)]
const ANCHO := 27.44
const MURO := 9.6
const PILASTRAS: Array[float] = [0.4, 7.1, 11.2, 17.9, 20.1, 24.9, 27.04]
const LATERAL := 9.15      # eje de la puerta poniente
const EJE := 22.5          # eje de la puerta principal
const TORRES: Array[float] = [19.0, 26.0]
const VANO := 2.3
const ARRANQUE := 3.6      # donde empiezan los arcos de las puertas
const DADO := 2.2
const ALFEIZAR := 3.1


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "ElBeaterio"
	for detalle: bool in [true, false]:
		var parte := MeshInstance3D.new()
		parte.name = "Cerca" if detalle else "Lejos"
		parte.mesh = construir(detalle).malla(materiales)
		if detalle:
			parte.visibility_range_end = 150.0
		else:
			parte.visibility_range_begin = 150.0
		raiz.add_child(parte)
	return raiz


static func construir(detalle: bool) -> Obra:
	var o := Obra.new()
	_cuerpo(o, detalle)
	_entablamento(o, detalle)
	for x in PILASTRAS:
		_pilastra(o, x, detalle)
	for x: float in [3.75, 14.55]:
		for lado: float in [-1.45, 1.45]:
			_ventanas(o, x + lado, ALFEIZAR, 2, 0.68, 2.3, detalle)
			_oculo(o, x + lado, 5.98, 0.36, detalle)
	for x in TORRES:
		_ventanas(o, x, ALFEIZAR, 1, 0.8, 2.3, detalle)
		_oculo(o, x, 6.55, 0.4, detalle)
		_torre(o, Vector3(x, MURO, -0.8), detalle)
	_puerta(o, LATERAL, false, detalle)
	_puerta(o, EJE, true, detalle)
	_ventanas(o, EJE, 5.55, 3, 0.58, 1.75, detalle)
	_balaustrada(o, detalle)
	_frontis(o, detalle)
	return o


static func _en(o: Obra, x: float, y: float, z := 0.0) -> void:
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func _libre(o: Obra) -> void:
	o.lugar = Transform3D.IDENTITY


## Franja de ancho `grueso` centrada en una línea del plano xy.
static func _cinta(o: Obra, material: String, linea: PackedVector2Array, grueso: float, z0: float, z1: float) -> void:
	var lados := PackedVector2Array()
	for k in linea.size():
		var rumbo := (linea[mini(k + 1, linea.size() - 1)] - linea[maxi(k - 1, 0)]).normalized()
		lados.append(Vector2(-rumbo.y, rumbo.x) * grueso / 2.0)
	for k in linea.size() - 1:
		o.extruir(material, PackedVector2Array([linea[k] - lados[k], linea[k + 1] - lados[k + 1], linea[k + 1] + lados[k + 1], linea[k] + lados[k]]), z0, z1)


static func _arco(centro: Vector2, radio: float, g0: float, g1: float, pasos: int) -> PackedVector2Array:
	var linea := PackedVector2Array()
	for k in pasos + 1:
		linea.append(centro + Vector2.from_angle(lerpf(g0, g1, float(k) / pasos)) * radio)
	return linea


## Disco de cara a la calle; con `hueco`, un aro.
static func _disco(o: Obra, material: String, p: Vector3, radio: float, grueso: float, lados: int, hueco := 0.0) -> void:
	var antes := o.lugar
	o.lugar = antes * Transform3D(Obra.DE_FRENTE, p)
	var perfil := PackedVector2Array([Vector2(radio, 0.0), Vector2(radio, grueso), Vector2(hueco, grueso)])
	if hueco > 0.0:
		perfil.append(Vector2(hueco, 0.0))
	o.tornear(material, perfil, Vector3.ZERO, lados, false)
	o.lugar = antes


static func _cuerpo(o: Obra, detalle: bool) -> void:
	var planta := PackedVector2Array(CONTORNO)
	o.levantar(AMBAR, planta, CIMIENTO, MURO - 0.1)
	o.levantar("azotea", planta, MURO - 0.1, MURO)
	for k in range(1, CONTORNO.size()):
		var a := CONTORNO[k]
		var b := CONTORNO[(k + 1) % CONTORNO.size()]
		o.barra(AMBAR, Vector3(a.x, MURO - 0.1, -a.y), Vector3(b.x, MURO - 0.1, -b.y), 0.24, 0.6)
	# Bóveda de la nave, detrás del frontis.
	var arco := _arco(Vector2.ZERO, 1.0, 0.0, PI, 14 if detalle else 6)
	for k in arco.size():
		arco[k] = Vector2(21.9 + arco[k].x * 3.7, MURO - 0.05 + arco[k].y * 2.5)
	o.extruir("muro_coral", arco, -31.0, -1.6)
	# Zócalo y moldura del rodapié, cortados en las puertas.
	for t: Array in [[0.0, LATERAL - 1.3], [LATERAL + 1.3, EJE - 1.3], [EJE + 1.3, ANCHO]]:
		o.caja(ROJO, Vector3(t[0], CIMIENTO, -0.05), Vector3(t[1], 0.22, 0.12))
		if detalle:
			o.caja(ROJO, Vector3(t[0], 0.22, -0.05), Vector3(t[1], 0.34, 0.06))
	for t: Array in [[0.0, LATERAL - 1.65], [LATERAL + 1.65, EJE - 1.65], [EJE + 1.65, ANCHO]]:
		o.caja(ROJO, Vector3(t[0], DADO, -0.05), Vector3(t[1], DADO + 0.12, 0.1))


static func _entablamento(o: Obra, detalle: bool) -> void:
	o.caja(ROJO, Vector3(0, 8.0, -0.05), Vector3(ANCHO, 8.13, 0.12))
	for c: Array in [[8.68, 8.82, 0.18], [8.82, 8.98, 0.26], [8.98, 9.16, 0.36], [9.16, 9.4, 0.46], [9.4, MURO + 0.02, 0.54]]:
		o.caja(ROJO, Vector3(-0.05, c[0], -0.2), Vector3(ANCHO + 0.05, c[1], c[2]))
		if detalle:
			for x in PILASTRAS:
				o.caja(ROJO, Vector3(maxf(x - 0.5, -0.12), c[0], 0.0), Vector3(minf(x + 0.5, ANCHO + 0.12), c[1], c[2] + 0.1))
	if not detalle:
		return
	var n := 88
	for k in n:
		var x := ANCHO * (k + 0.5) / n
		o.caja(ROJO, Vector3(x - 0.08, 8.84, 0.2), Vector3(x + 0.08, 8.97, 0.36))
	# Friso: una guía ondulada con una flor en cada vuelta.
	for t in PILASTRAS.size() - 1:
		var x0 := PILASTRAS[t] + 0.42
		var x1 := PILASTRAS[t + 1] - 0.42
		var vueltas := maxi(2, roundi((x1 - x0) / 0.5))
		var linea := PackedVector2Array()
		for k in vueltas * 5 + 1:
			var u := float(k) / 5.0
			linea.append(Vector2(lerpf(x0, x1, u / vueltas), 8.405 + 0.17 * sin(PI * u)))
		_cinta(o, ROJO, linea, 0.075, -0.02, 0.06)
		for k in vueltas:
			var alto := 8.35 if k % 2 == 0 else 8.46
			_disco(o, ROJO, Vector3(lerpf(x0, x1, (k + 0.5) / vueltas), alto, 0.0), 0.1, 0.07, 6)


static func _pilastra(o: Obra, x: float, detalle: bool) -> void:
	_en(o, x, 0)
	if not detalle:
		o.caja(ROJO, Vector3(-0.34, CIMIENTO, -0.05), Vector3(0.34, DADO + 0.15, 0.26))
		o.caja(ROJO, Vector3(-0.26, DADO, -0.05), Vector3(0.26, 7.4, 0.2))
		o.caja(ROJO, Vector3(-0.38, 7.4, -0.05), Vector3(0.38, 8.0, 0.3))
		_libre(o)
		return
	o.caja(ROJO, Vector3(-0.4, CIMIENTO, -0.05), Vector3(0.4, 0.3, 0.32))
	o.caja(ROJO, Vector3(-0.33, 0.3, -0.05), Vector3(0.33, DADO - 0.05, 0.22))
	# Tablero del pedestal, con su medallón.
	for m: Array in [[-0.24, 0.48, -0.19, 1.95], [0.19, 0.48, 0.24, 1.95], [-0.19, 0.48, 0.19, 0.53], [-0.19, 1.9, 0.19, 1.95]]:
		o.caja(ROJO, Vector3(m[0], m[1], 0.2), Vector3(m[2], m[3], 0.26))
	_disco(o, ROJO, Vector3(0, 1.22, 0.2), 0.18, 0.08, 14, 0.13)
	_disco(o, ROJO, Vector3(0, 1.22, 0.2), 0.08, 0.08, 10)
	for c: Array in [[DADO - 0.05, 0.38, 0.28], [DADO + 0.03, 0.42, 0.34], [DADO + 0.15, 0.37, 0.3], [DADO + 0.27, 0.32, 0.26]]:
		o.caja(ROJO, Vector3(-c[1], c[0], -0.05), Vector3(c[1], c[0] + 0.12, c[2]))
	# Fuste estriado.
	o.caja(ROJO, Vector3(-0.26, DADO + 0.39, -0.05), Vector3(0.26, 7.36, 0.17))
	for k in 6:
		var u := -0.225 + k * 0.09
		o.caja(ROJO, Vector3(u - 0.025, DADO + 0.5, 0.15), Vector3(u + 0.025, 7.28, 0.215))
	# Capitel con volutas, hojas y cabeza.
	o.caja(ROJO, Vector3(-0.28, 7.32, -0.05), Vector3(0.28, 7.39, 0.24))
	o.extruir(ROJO, PackedVector2Array([Vector2(-0.25, 7.39), Vector2(0.25, 7.39), Vector2(0.36, 7.9), Vector2(-0.36, 7.9)]), -0.05, 0.22)
	o.caja(ROJO, Vector3(-0.44, 7.9, -0.05), Vector3(0.44, 8.0, 0.34))
	for lado: float in [-1.0, 1.0]:
		_cinta(o, ROJO, _arco(Vector2(lado * 0.3, 7.77), 0.1, PI / 2.0, PI / 2.0 - lado * TAU * 0.8, 8), 0.06, 0.1, 0.33)
	for k in 3:
		var u := (k - 1) * 0.19
		o.extruir(ROJO, PackedVector2Array([Vector2(u - 0.08, 7.4), Vector2(u + 0.08, 7.4), Vector2(u + 0.09, 7.58), Vector2(u, 7.68), Vector2(u - 0.09, 7.58)]), 0.2, 0.29)
	o.tornear(ROJO, PackedVector2Array([Vector2(0.0, 7.68), Vector2(0.08, 7.74), Vector2(0.085, 7.83), Vector2(0.0, 7.92)]), Vector3(0, 0, 0.27), 7)
	# Roseta del friso.
	o.caja(AMBAR, Vector3(-0.34, 8.13, -0.05), Vector3(0.34, 8.68, 0.1))
	_disco(o, ROJO, Vector3(0, 8.405, 0.08), 0.19, 0.06, 12, 0.13)
	for k in 6:
		var r := Vector2.from_angle(TAU * k / 6.0) * 0.08
		_disco(o, ROJO, Vector3(r.x, 8.405 + r.y, 0.08), 0.045, 0.06, 5)
	_libre(o)


## Grupo de `n` vitrales de medio punto entre columnillas, sobre una repisa.
static func _ventanas(o: Obra, x: float, y: float, n: int, ancho: float, alto: float, detalle: bool) -> void:
	var paso := ancho + 0.16
	var arranque := alto - ancho / 2.0
	for k in n:
		_en(o, x + (k - (n - 1) / 2.0) * paso, y)
		o.extruir("vidrio", Obra.vano(ancho, alto, 0.0, 6 if detalle else 2), -0.1, 0.02)
		if not detalle:
			continue
		_cinta(o, ROJO, _arco(Vector2(0, arranque), ancho / 2.0 + 0.08, 0.0, PI, 10), 0.16, -0.05, 0.2)
		# Plomos del vitral.
		for q in 3:
			o.caja("herreria", Vector3(-ancho / 2.0, arranque * (q + 1) / 3.6, 0.0), Vector3(ancho / 2.0, arranque * (q + 1) / 3.6 + 0.02, 0.035))
		o.caja("herreria", Vector3(-0.01, 0, 0.0), Vector3(0.01, alto - 0.05, 0.035))
		if n == 1:
			_disco(o, "moldura_gris", Vector3(0, 1.25, 0.0), 0.2, 0.045, 14)
			_disco(o, "marmol", Vector3(0, 1.25, 0.0), 0.25, 0.05, 14, 0.18)
	_en(o, x, y)
	var medio := n * paso / 2.0
	o.caja(ROJO, Vector3(-medio - 0.16, -0.16, -0.05), Vector3(medio + 0.16, 0.0, 0.26))
	if detalle:
		for k in n + 1:
			var c := Vector3(-medio + k * paso, 0, 0.12)
			o.tornear(ROJO, PackedVector2Array([Vector2(0.095, 0.0), Vector2(0.095, 0.08), Vector2(0.06, 0.14), Vector2(0.055, arranque - 0.2), Vector2(0.06, arranque - 0.18),
				Vector2(0.075, arranque - 0.1), Vector2(0.115, arranque - 0.03)]), c, 8)
			o.caja(ROJO, c + Vector3(-0.11, arranque - 0.03, -0.14), c + Vector3(0.11, arranque + 0.02, 0.11))
		# Ménsulas de la repisa.
		for lado: float in ([-1.0, 1.0] if n != 2 else [-1.0, 0.0, 1.0]):
			var u := lado * medio
			o.extruir(ROJO, PackedVector2Array([Vector2(u - 0.05, -0.46), Vector2(u + 0.05, -0.46), Vector2(u + 0.1, -0.16), Vector2(u - 0.1, -0.16)]), -0.05, 0.16)
	_libre(o)


static func _oculo(o: Obra, x: float, y: float, radio: float, detalle: bool) -> void:
	var lados := 20 if detalle else 8
	_disco(o, "vidrio", Vector3(x, y, -0.05), radio, 0.07, lados)
	_disco(o, ROJO, Vector3(x, y, -0.05), radio + 0.17, 0.25, lados, radio)


## Hombre barbado en relieve, como los de las hojas de madera.
static func _busto(o: Obra, x: float, y: float) -> void:
	o.extruir(PUERTA, PackedVector2Array([Vector2(x - 0.17, y), Vector2(x + 0.17, y), Vector2(x + 0.13, y + 0.16), Vector2(x + 0.04, y + 0.22), Vector2(x - 0.04, y + 0.22), Vector2(x - 0.13, y + 0.16)]), 0.05, 0.1)
	o.tornear(PUERTA, PackedVector2Array([Vector2(0.0, 0.18), Vector2(0.06, 0.24), Vector2(0.075, 0.32), Vector2(0.0, 0.41)]), Vector3(x, y, 0.07), 7)


## Marco de tablero en la madera.
static func _tablero(o: Obra, x0: float, y0: float, x1: float, y1: float) -> void:
	for m: Array in [[x0, y0, x0 + 0.05, y1], [x1 - 0.05, y0, x1, y1], [x0 + 0.05, y0, x1 - 0.05, y0 + 0.05], [x0 + 0.05, y1 - 0.05, x1 - 0.05, y1]]:
		o.caja(PUERTA, Vector3(m[0], m[1], 0.04), Vector3(m[2], m[3], 0.09))


static func _puerta(o: Obra, x: float, principal: bool, detalle: bool) -> void:
	_en(o, x, 0)
	var m := VANO / 2.0
	var alto := ARRANQUE + m
	# Escalones: la calle sube hacia el oriente.
	for k in 3 if principal else 5:
		o.caja("piedra", Vector3(-1.3, CIMIENTO, 0.0), Vector3(1.3, -0.16 * k, 0.3 + 0.26 * k))
	o.extruir(PUERTA, Obra.vano(VANO, alto, 0.0, 9 if detalle else 3), -0.1, 0.05)
	if principal:
		for lado: float in [-1.0, 1.0]:
			o.caja("sombra", Vector3(lado * 0.56 - 0.48, 0.0, 0.0), Vector3(lado * 0.56 + 0.48, 2.35, 0.06))
	o.marco(AMBAR, VANO, alto, 0.0, 0.14, -0.05, 0.14, 9 if detalle else 3)
	var radio := m + 0.3
	_cinta(o, ROJO, _arco(Vector2(0, ARRANQUE), radio, 0.25, PI - 0.25, 14 if detalle else 4), 0.3, -0.05, 0.2)
	for lado: float in [-1.0, 1.0]:
		var c := lado * 1.47
		if not detalle:
			o.caja(ROJO, Vector3(c - 0.17, CIMIENTO, -0.05), Vector3(c + 0.17, 4.6, 0.18))
			continue
		o.caja(ROJO, Vector3(c - 0.2, CIMIENTO, -0.05), Vector3(c + 0.2, 0.75, 0.2))
		o.caja(ROJO, Vector3(c - 0.23, 0.75, -0.05), Vector3(c + 0.23, 0.86, 0.24))
		o.caja(ROJO, Vector3(c - 0.16, 0.86, -0.05), Vector3(c + 0.16, 3.2, 0.13))
		for u: float in [-0.13, 0.09]:
			o.caja(ROJO, Vector3(c + u, 1.05, 0.1), Vector3(c + u + 0.04, 3.02, 0.17))
		for y: float in [1.05, 2.98]:
			o.caja(ROJO, Vector3(c - 0.09, y, 0.1), Vector3(c + 0.09, y + 0.04, 0.17))
		o.extruir(ROJO, PackedVector2Array([Vector2(c - 0.16, 3.2), Vector2(c + 0.16, 3.2), Vector2(c + 0.22, 3.48), Vector2(c - 0.22, 3.48)]), -0.05, 0.2)
		o.caja(ROJO, Vector3(c - 0.26, 3.48, -0.05), Vector3(c + 0.26, 3.6, 0.28))
		# Ménsula abultada que recibe la cornisa del arco.
		o.tornear(ROJO, PackedVector2Array([Vector2(0.13, 3.6), Vector2(0.19, 3.76), Vector2(0.12, 3.92), Vector2(0.14, 4.0), Vector2(0.21, 4.2), Vector2(0.18, 4.36), Vector2(0.22, 4.42)]), Vector3(c, 0, 0.06), 10)
		o.caja(ROJO, Vector3(c - 0.3, 4.42, -0.05), Vector3(c + 0.3, 4.58, 0.34))
		if principal:
			# Roleo entre la cornisa y la ventana de tres arcos.
			_cinta(o, ROJO, _arco(Vector2(c + lado * 0.02, 4.8), 0.16, -lado * 0.3 + (PI if lado < 0.0 else 0.0), -lado * 0.3 + (PI if lado < 0.0 else 0.0) - lado * 5.0, 9), 0.09, -0.02, 0.17)
			_cinta(o, ROJO, PackedVector2Array([Vector2(c + lado * 0.2, 4.6), Vector2(c + lado * 0.17, 4.95), Vector2(c, 5.15), Vector2(c - lado * 0.12, 5.4)]), 0.1, -0.02, 0.17)
		else:
			o.copa(ROJO, Vector3(c, 4.58, 0.14), 0.62)
	if detalle:
		_hojas(o, principal, alto)
		# Clave con hojas.
		o.extruir(ROJO, PackedVector2Array([Vector2(-0.12, alto + 0.08), Vector2(0.12, alto + 0.08), Vector2(0.27, alto + 0.52), Vector2(-0.27, alto + 0.52)]), 0.0, 0.32)
		for lado: float in [-1.0, 1.0]:
			_disco(o, ROJO, Vector3(lado * 0.36, alto + 0.4, 0.0), 0.11, 0.3, 10)
		# Flores en la cara del arco.
		for k in 11:
			var g := lerpf(0.4, PI - 0.4, k / 10.0)
			if absf(g - PI / 2.0) > 0.15:
				_disco(o, ROJO, Vector3(radio * cos(g), ARRANQUE + radio * sin(g), 0.18), 0.07, 0.06, 6)
		if principal:
			o.caja("sombra", Vector3(1.72, 1.15, -0.02), Vector3(2.02, 1.95, 0.05))
			o.caja("laton", Vector3(1.75, 1.72, 0.0), Vector3(1.99, 1.75, 0.06))
			o.caja("moldura_blanca", Vector3(-2.03, 1.3, -0.02), Vector3(-1.7, 1.55, 0.04))
		else:
			_farol(o, Vector3(2.75, 3.35, 0.0))
	_libre(o)


## Tableros, tímpano y rosetón de las hojas.
static func _hojas(o: Obra, principal: bool, alto: float) -> void:
	for y: float in [2.35, ARRANQUE - 0.06]:
		o.caja(PUERTA, Vector3(-VANO / 2.0, y, 0.0), Vector3(VANO / 2.0, y + 0.1, 0.13))
	o.caja(PUERTA, Vector3(-0.04, 0.0, 0.0), Vector3(0.04, ARRANQUE, 0.12))
	for lado: float in [-1.0, 1.0]:
		for fila: Array in ([[2.5, 3.5]] if principal else [[0.12, 1.12], [1.22, 2.28], [2.5, 3.5]]):
			_tablero(o, minf(lado * 0.1, lado * 0.72), fila[0], maxf(lado * 0.1, lado * 0.72), fila[1])
			_tablero(o, minf(lado * 0.76, lado * 1.1), fila[0], maxf(lado * 0.76, lado * 1.1), fila[1])
			_busto(o, lado * 0.41, fila[0] + 0.28)
		var c := Vector2(lado * 0.52, ARRANQUE + 0.06)
		var vidrio := _arco(c, 0.42, 0.0, PI, 8)
		o.extruir("vidrio", vidrio, 0.0, 0.07)
		_cinta(o, PUERTA, _arco(c, 0.45, 0.0, PI, 8), 0.07, 0.0, 0.13)
	var p := Vector3(0, alto - 0.42, 0.0)
	_disco(o, "vidrio", p, 0.25, 0.08, 14)
	_disco(o, PUERTA, p, 0.35, 0.13, 16, 0.25)


static func _farol(o: Obra, p: Vector3) -> void:
	o.caja("herreria", p + Vector3(-0.05, -0.45, 0.0), p + Vector3(0.05, 0.1, 0.05))
	o.barra("herreria", p + Vector3(0, -0.35, 0.03), p + Vector3(0, -0.1, 0.38), 0.05, 0.05)
	o.tornear("herreria", PackedVector2Array([Vector2(0.05, -0.2), Vector2(0.09, 0.0), Vector2(0.13, 0.06)]), p + Vector3(0, 0, 0.38), 8)
	o.tornear("farol", PackedVector2Array([Vector2(0.1, 0.06), Vector2(0.16, 0.36)]), p + Vector3(0, 0, 0.38), 8)
	o.tornear("herreria", PackedVector2Array([Vector2(0.18, 0.36), Vector2(0.07, 0.48), Vector2(0.0, 0.62)]), p + Vector3(0, 0, 0.38), 8)


## Pretil calado sobre el tramo poniente.
static func _balaustrada(o: Obra, detalle: bool) -> void:
	const FIN := 18.0
	_en(o, 0, MURO, 0.12)
	o.caja(AMBAR, Vector3(0, 0, -0.14), Vector3(FIN, 0.28, 0.14))
	o.caja(ROJO, Vector3(0, 1.22, -0.17), Vector3(FIN, 1.36, 0.17))
	var postes: Array[float] = [0.4, 3.75, 7.1, 11.2, 14.55, 17.7]
	for x in postes:
		o.caja(ROJO, Vector3(x - 0.2, 0, -0.18), Vector3(x + 0.2, 1.3, 0.18))
	if not detalle:
		o.caja(ROJO, Vector3(0, 0.28, -0.05), Vector3(FIN, 1.22, 0.05))
		_libre(o)
		return
	for t in postes.size() - 1:
		var x0 := postes[t] + 0.2
		var x1 := postes[t + 1] - 0.2
		o.caja(ROJO, Vector3(x0, 0.5, -0.05), Vector3(x1, 0.56, 0.05))
		var n := roundi((x1 - x0) / 0.44)
		for k in n:
			var x := lerpf(x0, x1, (k + 0.5) / n)
			var medio := (x1 - x0) / n / 2.0
			o.caja(AMBAR, Vector3(x - medio - 0.03, 0.56, -0.05), Vector3(x - medio + 0.03, 1.22, 0.05))
			# Media luna con su hoja, y el aro de abajo.
			_cinta(o, AMBAR, _arco(Vector2(x, 1.12), medio - 0.02, PI, TAU, 6), 0.06, -0.05, 0.05)
			o.extruir(ROJO, PackedVector2Array([Vector2(x - 0.09, 1.22), Vector2(x, 1.0), Vector2(x + 0.09, 1.22)]), -0.05, 0.05)
			o.extruir(ROJO, PackedVector2Array([Vector2(x - 0.08, 0.56), Vector2(x + 0.08, 0.56), Vector2(x, 0.86)]), -0.05, 0.05)
			_disco(o, AMBAR, Vector3(x, 0.39, -0.05), 0.11, 0.1, 8, 0.06)
	_libre(o)


## Remate ondulado entre los campanarios.
static func _frontis(o: Obra, detalle: bool) -> void:
	_en(o, EJE, 0, -0.1)
	o.caja(AMBAR, Vector3(-2.75, MURO, -0.3), Vector3(2.75, 10.5, 0.1))
	o.caja(AMBAR, Vector3(-2.3, 10.5, -0.3), Vector3(2.3, 10.95, 0.05))
	var onda: Array[Vector2] = [Vector2(2.2, 10.95), Vector2(2.2, 11.2), Vector2(2.02, 11.36), Vector2(1.8, 11.3), Vector2(1.66, 11.38), Vector2(1.45, 11.66), Vector2(1.12, 11.86), Vector2(1.0, 12.02), Vector2(1.0, 12.3)]
	if not detalle:
		onda = [Vector2(2.2, 10.95), Vector2(2.1, 11.3), Vector2(1.0, 11.95), Vector2(1.0, 12.3)]
	var figura := PackedVector2Array(onda)
	for k in range(onda.size() - 1, -1, -1):
		figura.append(Vector2(-onda[k].x, onda[k].y))
	o.extruir(AMBAR, figura, -0.3, 0.0)
	o.extruir(AMBAR, PackedVector2Array([Vector2(-1.15, 12.3), Vector2(1.15, 12.3), Vector2(0, 12.62)]), -0.3, 0.05)
	for lado: float in [-1.0, 1.0]:
		o.extruir(ROJO, PackedVector2Array([Vector2(lado * 1.3, 12.3), Vector2(lado * 1.3, 12.44), Vector2(0, 12.8), Vector2(0, 12.64)]), -0.36, 0.18)
	if detalle:
		o.caja(ROJO, Vector3(-1.3, 12.2, -0.36), Vector3(1.3, 12.3, 0.14))
		o.caja("sombra", Vector3(-0.05, 11.85, 0.0), Vector3(0.05, 12.05, 0.02))
		for f: Array in [[2.75, 9.95, 0.16], [2.75, 10.42, 0.2], [2.3, 10.9, 0.14], [1.35, 11.24, 0.05]]:
			o.caja(ROJO, Vector3(-f[0], f[1], -0.1), Vector3(f[0], f[1] + 0.07, f[2]))
	_libre(o)


## Muro redondo con cuatro arcos abiertos, de `y0` a `y1`.
static func _tambor(o: Obra, radio: float, y0: float, y1: float, detalle: bool) -> void:
	const CLARO := 0.5
	var arranque := y1 - 1.25
	var angulos: Array[float] = [-PI / 4.0, -CLARO]
	var pasos := 8 if detalle else 2
	for k in range(1, pasos):
		angulos.append(-CLARO * cos(PI * k / pasos))
	angulos.append_array([CLARO, PI / 4.0])
	var punto := func(g: float, r: float, y: float) -> Vector3: return Vector3(sin(g) * r, y, cos(g) * r)
	var pie := func(g: float) -> float: return arranque + radio * sin(CLARO) * sqrt(maxf(0.0, 1.0 - pow(g / CLARO, 2.0)))
	var dentro := radio - 0.2
	var antes := o.lugar
	for cara in 4:
		o.lugar = antes * Transform3D(Basis(Vector3.UP, cara * PI / 2.0), Vector3.ZERO)
		for k in angulos.size() - 1:
			var a := angulos[k]
			var b := angulos[k + 1]
			var macizo := k == 0 or k == angulos.size() - 2
			var ya: float = y0 if macizo else pie.call(a)
			var yb: float = y0 if macizo else pie.call(b)
			o.cuadro(AMBAR, punto.call(a, radio, ya), punto.call(b, radio, yb), punto.call(b, radio, y1), punto.call(a, radio, y1))
			o.cuadro(AMBAR, punto.call(b, dentro, yb), punto.call(a, dentro, ya), punto.call(a, dentro, y1), punto.call(b, dentro, y1))
			if not macizo:
				o.cuadro(AMBAR, punto.call(a, dentro, ya), punto.call(b, dentro, yb), punto.call(b, radio, yb), punto.call(a, radio, ya))
				if detalle:
					# Arquivolta roja.
					for q: Array in [[ya, yb, 0.0]]:
						var fuera := radio + 0.05
						o.cuadro(ROJO, punto.call(a, fuera, q[0]), punto.call(b, fuera, q[1]), punto.call(b * 1.12, fuera, q[1] + 0.1), punto.call(a * 1.12, fuera, q[0] + 0.1))
						o.cuadro(ROJO, punto.call(a, radio, q[0]), punto.call(b, radio, q[1]), punto.call(b, fuera, q[1]), punto.call(a, fuera, q[0]))
						o.cuadro(ROJO, punto.call(a * 1.12, fuera, q[0] + 0.1), punto.call(b * 1.12, fuera, q[1] + 0.1), punto.call(b * 1.12, radio, q[1] + 0.1), punto.call(a * 1.12, radio, q[0] + 0.1))
		# Jambas.
		o.cuadro(AMBAR, punto.call(-CLARO, radio, y0), punto.call(-CLARO, dentro, y0), punto.call(-CLARO, dentro, arranque), punto.call(-CLARO, radio, arranque))
		o.cuadro(AMBAR, punto.call(CLARO, dentro, y0), punto.call(CLARO, radio, y0), punto.call(CLARO, radio, arranque), punto.call(CLARO, dentro, arranque))
		if detalle:
			# Pilastra roja entre arco y arco, y barandal del claro.
			o.lugar = antes * Transform3D(Basis(Vector3.UP, (cara + 0.5) * PI / 2.0), Vector3.ZERO)
			o.caja(ROJO, Vector3(-0.15, y0 + 0.75, radio - 0.1), Vector3(0.15, y1 - 0.35, radio + 0.07))
			o.lugar = antes * Transform3D(Basis(Vector3.UP, cara * PI / 2.0), Vector3.ZERO)
			for k in 3:
				var p: Vector3 = punto.call((k - 1) * 0.27, radio - 0.1, y0)
				o.tornear(ROJO, PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.085, 0.22), Vector2(0.04, 0.48), Vector2(0.06, 0.62)]), p, 6)
	o.lugar = antes


static func _torre(o: Obra, c: Vector3, detalle: bool) -> void:
	_en(o, c.x, c.y, c.z)
	var lados := 24 if detalle else 10
	o.tornear(AMBAR, PackedVector2Array([Vector2(1.0, 0.0), Vector2(1.0, 1.75)]), Vector3.ZERO, lados)
	for f: Array in [[0.0, 0.2, 1.1], [0.42, 0.72, 1.04], [1.1, 1.4, 1.04], [1.72, 1.9, 1.1]]:
		o.tornear(ROJO, PackedVector2Array([Vector2(0.9, f[0]), Vector2(f[2], f[0]), Vector2(f[2], f[1]), Vector2(0.0, f[1])]), Vector3.ZERO, lados, false)
	# Contrafuertes de voluta.
	for k in 4:
		o.lugar = Transform3D(Basis(Vector3.UP, PI / 4.0 + k * PI / 2.0), c)
		o.extruir(AMBAR, PackedVector2Array([Vector2(0.85, 0.0), Vector2(1.36, 0.0), Vector2(1.36, 0.85), Vector2(1.2, 1.1), Vector2(1.3, 1.35), Vector2(1.24, 1.58), Vector2(1.08, 1.66), Vector2(0.85, 1.66)]), -0.16, 0.16)
		if detalle:
			o.caja(ROJO, Vector3(0.9, 0.42, -0.19), Vector3(1.4, 0.72, 0.19))
			_disco(o, ROJO, Vector3(1.16, 1.44, -0.2), 0.11, 0.4, 8)
	_en(o, c.x, c.y, c.z)
	_tambor(o, 0.95, 1.9, 5.0, detalle)
	o.tornear(ROJO, PackedVector2Array([Vector2(0.0, 4.98), Vector2(0.98, 4.98), Vector2(1.04, 5.05), Vector2(1.04, 5.12), Vector2(0.99, 5.14), Vector2(0.99, 5.3), Vector2(1.2, 5.42), Vector2(1.27, 5.5),
		Vector2(1.27, 5.64), Vector2(0.95, 5.7), Vector2(0.55, 5.84), Vector2(0.5, 5.98), Vector2(0.36, 6.05), Vector2(0.36, 6.16), Vector2(0.27, 6.26), Vector2(0.24, 6.5), Vector2(0.1, 6.66), Vector2(0.0, 6.7)]), Vector3.ZERO, lados, false)
	o.caja("herreria", Vector3(-0.025, 6.6, -0.025), Vector3(0.025, 7.65, 0.025))
	o.caja("herreria", Vector3(-0.3, 7.2, -0.025), Vector3(0.3, 7.25, 0.025))
	if detalle:
		o.tornear(ROJO, PackedVector2Array([Vector2(0.72, 2.52), Vector2(1.0, 2.52), Vector2(1.0, 2.64), Vector2(0.72, 2.64), Vector2(0.72, 2.52)]), Vector3.ZERO, lados, false)
		for k in 22:
			o.lugar = Transform3D(Basis(Vector3.UP, TAU * k / 22.0), c)
			o.caja(ROJO, Vector3(-0.055, 5.26, 0.95), Vector3(0.055, 5.42, 1.18))
		_en(o, c.x, c.y, c.z)
		o.tornear("bronce", PackedVector2Array([Vector2(0.36, 3.1), Vector2(0.3, 3.2), Vector2(0.23, 3.55), Vector2(0.17, 3.72), Vector2(0.0, 3.8)]), Vector3.ZERO, 14)
		o.tornear("bronce", PackedVector2Array([Vector2(0.0, 3.72), Vector2(0.33, 3.1)]), Vector3.ZERO, 14)
		o.caja("madera", Vector3(-0.82, 3.78, -0.07), Vector3(0.82, 3.94, 0.07))
	_libre(o)

extends RefCounted
## La escalinata de Xallitic, en Xalapa: 87 escalones con su canal blanco al
## centro, el edificio amarillo y guinda, y las casas que suben por la ladera.
##
## El trazo viene de OpenStreetMap y Overture; suelo y alturas, del LiDAR de INEGI.
## Lo demás se modeló viendo fotografías de Wikimedia Commons, con medidas
## estimadas. El mapa junta las casas de la derecha en un solo contorno: aquí se
## parte en casas con la altura que mide el LiDAR. Son supuestos esos cortes, las
## casas de la izquierda (el mapa no las trae), sus colores y ventanas, y el número
## de escalones.

const Obra := preload("res://landmarks/comun.gd")

# Centro de la escalinata, al pie. Se sube hacia -z.
const ESTE := 717964.606
const NORTE := 2160969.257
const ALTURA := 1405.4
const ROTACION_Y := 1.1811
const REEMPLAZA: Array[String] = ["cf24e8a8-1162-43f9-a33b-09e1b713daf9", "63b67f08-740d-492a-8637-999e2bc7f6f7"]
const DESPEJA: Array[Array] = [
	[Vector2(-8.0, -8.0), Vector2(5.0, -8.0), Vector2(5.0, 69.5), Vector2(-4.4, 69.5), Vector2(-8.0, 26.0)],
	[Vector2(-28.0, 0.5), Vector2(-12.6, 0.5), Vector2(-12.6, 27.0), Vector2(-4.0, 27.0), Vector2(-4.0, 47.0), Vector2(-28.0, 47.0)],
]
## El terreno del LiDAR sube más parejo que los descansos.
const REBAJA: Array[Array] = [
	[Vector3(-10.5, -2.60, 8.0), Vector3(-3.0, -2.60, 8.0), Vector3(-3.0, -1.90, -3.0), Vector3(-10.5, -1.90, -3.0)],
	[Vector3(-3.0, -1.20, 8.0), Vector3(4.8, -1.20, 8.0), Vector3(4.8, -0.50, -3.0), Vector3(-3.0, -0.50, -3.0)],
	[Vector3(-10.5, -1.90, -3.0), Vector3(-3.0, -1.90, -3.0), Vector3(-3.0, -1.10, -10.0), Vector3(-10.5, -1.10, -10.0)],
	[Vector3(-3.0, -0.50, -3.0), Vector3(4.8, -0.50, -3.0), Vector3(4.8, 0.30, -10.0), Vector3(-3.0, 0.30, -10.0)],
	[Vector3(-10.5, -1.10, -10.0), Vector3(-3.0, -1.10, -10.0), Vector3(-3.0, 0.02, -16.0), Vector3(-10.5, 0.02, -16.0)],
	[Vector3(-3.0, 0.30, -10.0), Vector3(4.8, 0.30, -10.0), Vector3(4.8, 1.42, -16.0), Vector3(-3.0, 1.42, -16.0)],
	[Vector3(-10.5, 0.02, -16.0), Vector3(-3.0, 0.02, -16.0), Vector3(-3.0, 1.30, -22.5), Vector3(-10.5, 1.30, -22.5)],
	[Vector3(-3.0, 1.42, -16.0), Vector3(4.8, 1.42, -16.0), Vector3(4.8, 2.70, -22.5), Vector3(-3.0, 2.70, -22.5)],
	[Vector3(-10.5, 1.30, -22.5), Vector3(-3.0, 1.30, -22.5), Vector3(-3.0, 2.58, -28.5), Vector3(-10.5, 2.58, -28.5)],
	[Vector3(-3.0, 2.70, -22.5), Vector3(4.8, 2.70, -22.5), Vector3(4.8, 3.98, -28.5), Vector3(-3.0, 3.98, -28.5)],
	[Vector3(-7.0, 3.98, -28.5), Vector3(4.8, 3.98, -28.5), Vector3(4.8, 5.26, -34.5), Vector3(-7.0, 5.26, -34.5)],
	[Vector3(-7.0, 5.26, -34.5), Vector3(4.8, 5.26, -34.5), Vector3(4.8, 6.70, -40.0), Vector3(-7.0, 6.70, -40.0)],
	[Vector3(-7.0, 6.70, -40.0), Vector3(4.8, 6.70, -40.0), Vector3(4.8, 8.30, -46.0), Vector3(-7.0, 8.30, -46.0)],
	[Vector3(-5.5, 8.30, -46.0), Vector3(4.8, 8.30, -46.0), Vector3(4.8, 9.74, -51.5), Vector3(-5.5, 9.74, -51.5)],
	[Vector3(-5.5, 9.74, -51.5), Vector3(4.8, 9.74, -51.5), Vector3(4.8, 11.02, -57.5), Vector3(-5.5, 11.02, -57.5)],
	[Vector3(-5.5, 11.02, -57.5), Vector3(4.8, 11.02, -57.5), Vector3(4.8, 12.14, -62.5), Vector3(-5.5, 12.14, -62.5)],
	[Vector3(-5.5, 12.14, -62.5), Vector3(4.8, 12.14, -62.5), Vector3(4.8, 13.10, -67.0), Vector3(-5.5, 13.10, -67.0)],
	[Vector3(-5.5, 13.10, -67.0), Vector3(4.8, 13.10, -67.0), Vector3(4.8, 13.30, -69.5), Vector3(-5.5, 13.30, -69.5)],
]

const CAL := "muro_cal"
const LOSA := "placa_concreto"
const PIEDRA := "piedra"
const AMARILLO := "muro_mostaza"
const GUINDA := "muro_guinda"

const PASO := 0.16
const HUELLA := 0.30
const IZQUIERDA := -3.9
const DERECHA := 4.98
const FIN := 69.5
## Tramos: dónde empieza cada uno y cuántos escalones tiene.
const TRAMOS: Array[Vector2] = [Vector2(3.0, 5), Vector2(10.0, 7), Vector2(16.0, 8), Vector2(22.5, 8), Vector2(28.5, 8), Vector2(34.5, 9),
	Vector2(40.0, 10), Vector2(46.0, 9), Vector2(51.5, 8), Vector2(57.5, 7), Vector2(62.5, 6), Vector2(67.0, 2)]
## Casas: material, base, altura y planta (x, fondo, x, fondo…).
const CASAS: Array[Array] = [
	["moldura_ladrillo", 0.0, 6.6, [5.0, 12.2, 14.0, 12.2, 14.0, 18.2, 12.3, 19.0, 6.8, 19.0, 5.0, 15.5]],
	["muro_cal", 2.0, 10.4, [6.3, 22.7, 12.7, 24.1, 14.0, 19.2, 14.0, 30.0, 5.0, 30.0]],
	["muro_perla", 4.0, 15.4, [5.0, 30.0, 14.0, 30.0, 14.0, 41.0, 5.0, 41.0]],
	["muro_cal", 7.5, 18.0, [5.0, 41.0, 14.0, 41.0, 14.0, 52.0, 5.0, 52.0]],
	["muro_durazno", 10.5, 15.8, [5.0, 52.0, 14.0, 52.0, 14.0, 55.4, 5.0, 59.7]],
	["muro_carmin", 0.0, 5.0, [17.2, 0.6, 23.0, 0.9, 23.0, 8.0, 17.2, 8.0]],
	["muro_cal", 0.0, 4.6, [17.2, 8.0, 23.0, 8.0, 23.0, 19.0, 17.2, 19.0]],
	["muro_mostaza", 2.0, 12.9, [14.0, 19.0, 23.0, 19.0, 23.0, 30.0, 14.0, 30.0]],
	["muro_mostaza", 4.0, 18.2, [14.0, 30.0, 23.0, 30.0, 23.0, 41.0, 14.0, 41.0]],
	["moldura_ladrillo", 8.0, 17.6, [14.0, 41.0, 23.0, 41.0, 23.0, 51.1, 21.2, 52.0, 14.0, 52.0]],
	["muro_durazno", 1.5, 8.6, [23.0, 0.9, 28.5, 1.9, 27.2, 7.9, 23.0, 8.0]],
	["muro_naranja", 2.0, 11.4, [23.0, 8.0, 32.0, 8.0, 32.0, 19.0, 23.0, 19.0]],
	["muro_durazno", 4.0, 16.0, [23.0, 19.0, 32.0, 19.0, 32.0, 30.0, 23.0, 30.0]],
	["muro_mostaza", 6.5, 22.0, [23.0, 30.0, 32.0, 30.0, 32.0, 41.0, 23.0, 41.0]],
	["muro_cal", 9.0, 20.4, [23.0, 41.0, 32.0, 41.0, 32.0, 46.9, 23.0, 51.1]],
	["muro_carmin", 8.0, 14.6, [32.0, 8.0, 37.0, 8.2, 35.9, 13.0, 37.0, 15.4, 39.5, 12.6, 41.0, 19.0, 32.0, 19.0]],
	["muro_cal", 10.0, 18.8, [32.0, 19.0, 41.0, 19.0, 41.0, 30.0, 32.0, 30.0]],
	["muro_coral", 11.0, 21.4, [32.0, 30.0, 41.0, 30.0, 41.0, 42.6, 32.0, 46.9]],
	["muro_durazno", 11.0, 21.8, [42.7, 8.0, 45.6, 4.6, 50.0, 2.5, 50.0, 8.0]],
	["muro_perla", 11.0, 18.6, [41.0, 10.0, 42.7, 8.0, 50.0, 8.0, 50.0, 19.0, 41.0, 19.0]],
	["muro_naranja", 11.5, 19.6, [41.0, 19.0, 50.0, 19.0, 50.0, 30.0, 41.0, 30.0]],
	["muro_cal", 12.5, 20.2, [41.0, 30.0, 50.0, 30.0, 50.0, 34.7, 44.8, 40.8, 41.0, 41.0]],
	["muro_carmin", 12.5, 23.4, [50.0, 2.5, 51.4, 1.8, 57.0, 6.7, 57.6, 8.0, 59.0, 11.0, 59.0, 19.0, 50.0, 19.0]],
	["muro_crema", 12.5, 20.8, [50.0, 19.0, 59.0, 19.0, 59.0, 27.5, 56.9, 30.0, 52.0, 35.7, 50.0, 34.7]],
	["muro_cal", 13.5, 23.2, [59.0, 11.0, 59.5, 12.1, 65.3, 5.4, 72.6, 11.7, 66.3, 19.0, 59.0, 27.5]],
	["muro_almagre", 3.0, 21.6, [-14.2, 27.0, -4.0, 27.0, -4.0, 47.0, -14.2, 47.0]],
	["muro_coral", 5.0, 20.2, [-25.0, 28.0, -14.2, 28.0, -14.2, 46.0, -25.0, 46.0]],
	["muro_cal", 3.5, 16.4, [-22.5, 0.5, -12.6, 0.5, -12.6, 11.5, -22.5, 11.5]],
	["muro_carmin", 4.5, 18.2, [-28.0, 11.5, -17.5, 11.5, -17.5, 20.0, -28.0, 20.0]],
]


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "EscalinataXallitic"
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
	_escalones(o, detalle)
	_canal(o, detalle)
	_muros(o, detalle)
	_amarillo(o, detalle)
	_casas(o, detalle)
	return o


static func _libre(o: Obra) -> void:
	o.lugar = Transform3D.IDENTITY


## Perfil en (fondo, altura), extruido a lo largo de x.
static func _de_lado(o: Obra) -> void:
	o.lugar = Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3.ZERO)


## Acuesta el plano xy sobre el piso: `y` queda hacia el fondo.
static func _piso(o: Obra, x: float, y: float, fondo: float) -> void:
	o.lugar = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(x, y, -fondo))


static func _cinta(o: Obra, material: String, linea: PackedVector2Array, grueso: float, z0: float, z1: float) -> void:
	var lados := PackedVector2Array()
	for k in linea.size():
		var rumbo := (linea[mini(k + 1, linea.size() - 1)] - linea[maxi(k - 1, 0)]).normalized()
		lados.append(Vector2(-rumbo.y, rumbo.x) * grueso / 2.0)
	for k in linea.size() - 1:
		o.extruir(material, PackedVector2Array([linea[k] - lados[k], linea[k + 1] - lados[k + 1], linea[k + 1] + lados[k + 1], linea[k] + lados[k]]), z0, z1)


static func _arco(radio: float, g0: float, g1: float, pasos: int) -> PackedVector2Array:
	var linea := PackedVector2Array()
	for k in pasos + 1:
		linea.append(Vector2.from_angle(lerpf(g0, g1, float(k) / pasos)) * radio)
	return linea


## Altura del piso de la escalinata, sin los escalones.
static func _nivel(fondo: float) -> float:
	var y := 0.0
	for t in TRAMOS:
		y += clampf((fondo - t.x) / HUELLA + 0.5, 0.0, t.y) * PASO
	return y


static func _escalones(o: Obra, detalle: bool) -> void:
	_de_lado(o)
	var y := 0.0
	var antes := -8.0
	for t in TRAMOS:
		# Descanso de concreto y luego el tramo de piedra.
		var bajo := y - 1.6
		if y > 0.0:
			o.extruir(LOSA, Obra.rectangulo(antes, bajo, t.x + 0.05, y), IZQUIERDA, DERECHA)
		var fin: float = t.x + t.y * HUELLA
		var arriba: float = y + t.y * PASO
		var perfil := PackedVector2Array([Vector2(fin, bajo), Vector2(t.x, bajo)])
		if detalle:
			for k in int(t.y):
				perfil.append(Vector2(t.x + k * HUELLA, y + k * PASO))
				perfil.append(Vector2(t.x + k * HUELLA, y + (k + 1) * PASO))
			perfil.append(Vector2(fin, arriba))
		else:
			perfil.append_array(PackedVector2Array([Vector2(t.x, y), Vector2(fin, arriba)]))
		o.extruir(PIEDRA, perfil, IZQUIERDA, DERECHA)
		y = arriba
		antes = fin
	o.extruir(LOSA, Obra.rectangulo(antes, y - 1.6, FIN, y), IZQUIERDA, DERECHA)
	# Plazuela de laja al pie, con su círculo y su glifo.
	o.extruir("laja", PackedVector2Array([Vector2(-7.5, -2.5), Vector2(3.05, -2.5), Vector2(3.05, 0.0), Vector2(0.0, 0.0), Vector2(-7.5, -0.48)]), -7.4, DERECHA)
	if detalle:
		o.lugar = Transform3D(Basis(Vector3.RIGHT, atan2(0.48, 7.5)) * Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(-0.6, -0.235, 3.7))
		_cinta(o, LOSA, _arco(3.2, 0.0, TAU, 32), 0.1, -0.02, 0.015)
		_cinta(o, "moldura_blanca", _arco(0.62, 0.5, TAU - 0.2, 16), 0.16, 0.0, 0.03)
		for k in 9:
			var r := Vector2.from_angle(0.6 + k * 0.62)
			_cinta(o, "moldura_blanca", PackedVector2Array([r * 0.68, r * 0.88]), 0.2, 0.0, 0.03)
		var espiral := PackedVector2Array()
		for k in 11:
			espiral.append(Vector2.from_angle(0.3 + k * 0.62) * lerpf(0.4, 0.06, k / 10.0))
		_cinta(o, "moldura_blanca", espiral, 0.09, 0.0, 0.03)
	_libre(o)


## Canal blanco del centro, por piezas a nivel que bajan con los escalones.
static func _canal(o: Obra, detalle: bool) -> void:
	const MEDIO := 0.42
	const GRUESO := 0.13
	var cortes := PackedFloat32Array([2.2])
	for k in TRAMOS.size():
		var t := TRAMOS[k]
		var largo: float = t.y * HUELLA
		cortes.append(t.x + largo * 0.5)
		if k + 1 < TRAMOS.size():
			cortes.append(t.x + largo + 0.2)
			cortes.append(TRAMOS[k + 1].x - 0.2)
	cortes.append(68.2)
	for k in cortes.size() - 1:
		var a := cortes[k]
		var b := cortes[k + 1]
		# El canal se interrumpe en un descanso de en medio, a ras de piso.
		if a > 24.0 and b < 28.6:
			o.caja(PIEDRA, Vector3(-MEDIO, _nivel(a) - 0.2, -b), Vector3(MEDIO, _nivel(a) + 0.015, -a))
			continue
		var alto := _nivel(b) + 0.42
		var bajo := _nivel(a) - 0.3
		for lado: float in [-1.0, 1.0]:
			o.caja(CAL, Vector3(minf(lado * MEDIO, lado * (MEDIO - GRUESO)), bajo, -b), Vector3(maxf(lado * MEDIO, lado * (MEDIO - GRUESO)), alto, -a))
		o.caja(CAL, Vector3(-MEDIO, bajo, -a - GRUESO), Vector3(MEDIO, alto - 0.12, -a))
		if not detalle:
			continue
		o.caja("moldura_gris", Vector3(-MEDIO + GRUESO, bajo, -b), Vector3(MEDIO - GRUESO, alto - 0.3, -a - GRUESO))
		# Piedras atravesadas que hacen saltar el agua.
		var n := int((b - a) / 0.5)
		for q in n:
			var f := lerpf(a + 0.3, b - 0.1, float(q) / maxf(n - 1, 1))
			o.caja(PIEDRA, Vector3(-MEDIO + GRUESO, alto - 0.32, -f - 0.09), Vector3(MEDIO - GRUESO, alto - 0.18, -f + 0.09))
	o.caja(CAL, Vector3(-MEDIO, _nivel(68.0) - 0.3, -68.3), Vector3(MEDIO, _nivel(68.0) + 0.42, -68.2))


static func _muros(o: Obra, detalle: bool) -> void:
	# Pretil blanco que sube pegado a los escalones, y terraza detrás.
	_de_lado(o)
	var arriba := PackedVector2Array()
	for f: float in [3.0, 7.0, 13.0, 19.0, 25.0, 27.0]:
		arriba.append(Vector2(f, _nivel(f) + 0.95))
	var perfil := PackedVector2Array([Vector2(27.0, -2.5), Vector2(3.0, -2.5)])
	perfil.append_array(arriba)
	o.extruir(CAL, perfil, IZQUIERDA - 0.25, IZQUIERDA)
	var relleno := PackedVector2Array([Vector2(27.0, -2.5), Vector2(3.1, -2.5)])
	for p in arriba:
		relleno.append(Vector2(maxf(p.x, 3.1), p.y - 0.55))
	o.extruir(LOSA, relleno, -7.6, IZQUIERDA - 0.25)
	# Muro alto de contención con remate de piedra.
	var alto := PackedVector2Array([Vector2(27.0, -2.5), Vector2(-7.5, -2.5), Vector2(-7.5, 5.3), Vector2(8.0, 6.6), Vector2(27.0, 9.4)])
	o.extruir(CAL, alto, -8.0, -7.6)
	o.extruir(PIEDRA, PackedVector2Array([Vector2(-7.5, 5.3), Vector2(8.0, 6.6), Vector2(27.0, 9.4), Vector2(27.0, 9.6), Vector2(8.0, 6.8), Vector2(-7.5, 5.5)]), -8.1, -7.5)
	# Contrafuertes y banca roja.
	for f: float in [-6.2, -4.0, -1.8, 0.4]:
		o.lugar = Transform3D(Basis.IDENTITY, Vector3(-7.6, 0, -f))
		o.extruir(CAL, PackedVector2Array([Vector2(0, -2.5), Vector2(1.15, -2.5), Vector2(1.15, 0.2), Vector2(0.18, 4.2), Vector2(0, 4.2)]), -0.32, 0.32)
	_libre(o)
	o.caja("muro_almagre", Vector3(-7.6, -2.0, -2.4), Vector3(-6.75, 0.5, 7.0))
	if not detalle:
		return
	# Faroles de pared a los dos lados.
	for p: Vector3 in [Vector3(-7.6, 4.6, 5.0), Vector3(-7.6, 5.0, -4.0), Vector3(-7.6, 6.2, -14.0), Vector3(-4.0, 8.2, -30.0), Vector3(5.0, 4.4, -8.0), Vector3(5.0, 8.4, -28.0), Vector3(5.0, 11.6, -40.0), Vector3(5.0, 14.0, -50.0)]:
		var hacia := 1.0 if p.x < 0.0 else -1.0
		o.caja("herreria", p + Vector3(minf(0, hacia * 0.55), 0, -0.02), p + Vector3(maxf(0, hacia * 0.55), 0.04, 0.02))
		var c := p + Vector3(hacia * 0.5, 0, 0)
		o.tornear("farol", PackedVector2Array([Vector2(0.05, 0.05), Vector2(0.17, 0.34)]), c, 8)
		o.tornear("herreria", PackedVector2Array([Vector2(0.17, 0.34), Vector2(0.21, 0.36), Vector2(0.0, 0.42)]), c, 8)
	# Reja del descanso ancho.
	for k in 26:
		var f := 12.0 + k * 0.45
		o.caja("herreria", Vector3(IZQUIERDA - 0.14, _nivel(f) + 0.8, -f - 0.012), Vector3(IZQUIERDA - 0.11, _nivel(f) + 1.7, -f + 0.012))
	_de_lado(o)
	for y: float in [1.0, 1.66]:
		_cinta(o, "herreria", PackedVector2Array([Vector2(12.0, _nivel(13.0) + y), Vector2(18.0, _nivel(18.0) + y), Vector2(23.3, _nivel(23.3) + y)]), 0.04, IZQUIERDA - 0.15, IZQUIERDA - 0.1)
	_libre(o)


## Tres pisos con el piñón hacia la plazuela y techo de teja de dos aguas.
static func _amarillo(o: Obra, detalle: bool) -> void:
	const X0 := 5.0
	const X1 := 17.2
	const F0 := -2.6
	const F1 := 12.2
	const ALERO := 8.5
	const LOMO := 10.5
	const MEDIO := (X0 + X1) / 2.0
	_libre(o)
	o.extruir(AMARILLO, PackedVector2Array([Vector2(X0, -2.0), Vector2(X1, -2.0), Vector2(X1, ALERO), Vector2(MEDIO, LOMO), Vector2(X0, ALERO)]), -F1, -F0)
	o.caja("muro_almagre", Vector3(X0 - 0.06, -2.0, -F1), Vector3(X1 + 0.06, 0.45, -F0 + 0.06))
	var baja := (LOMO - ALERO) / (MEDIO - X0)
	for lado: float in [-1.0, 1.0]:
		var orilla := MEDIO + lado * (MEDIO - X0 + 0.6)
		var y := ALERO - 0.6 * baja
		for capa: Array in [["moldura_blanca", 0.02, 0.24, 0.7], ["teja", 0.24, 0.36, 0.62]]:
			o.extruir(capa[0], PackedVector2Array([Vector2(orilla, y + capa[1]), Vector2(MEDIO, LOMO + capa[1]), Vector2(MEDIO, LOMO + capa[2]), Vector2(orilla, y + capa[2])]), -F1 - capa[3], -F0 + capa[3])
	# Fachada del piñón: dos paños guinda con ventanas en pares por piso.
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(0, 0, -F0))
	for x: Array in [[5.5, 6.7], [10.0, 10.9], [11.3, 12.2], [15.5, 16.7]]:
		o.caja(GUINDA, Vector3(x[0], 1.2, -0.05), Vector3(x[1], 7.7, 0.03))
	for piso in 3:
		var y := 1.25 + piso * 2.45
		for x: float in [7.5, 9.2, 13.0, 14.7]:
			_ventana(o, x, y, 1.3, 1.7, detalle)
		if piso > 0:
			for x: float in [8.35, 13.85]:
				o.caja("moldura_blanca", Vector3(x - 1.8, y - 0.62, -0.05), Vector3(x + 1.8, y - 0.5, 0.42))
	# Costado de la escalinata: las ventanas suben con ella.
	o.lugar = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(X0, 0, 0))
	for piso in 3:
		var y := 1.25 + piso * 2.45
		for f: float in [-0.9, 2.2, 5.3, 8.4]:
			if y < _nivel(f + 0.8) + 0.5:
				continue
			o.caja(GUINDA, Vector3(-f - 1.05, y - 0.2, -0.05), Vector3(-f + 1.05, y + 1.95, 0.02))
			_ventana(o, -f, y, 1.3, 1.7, detalle)
			if piso > 0:
				o.caja("moldura_blanca", Vector3(-f - 1.0, y - 0.55, -0.05), Vector3(-f + 1.0, y - 0.43, 0.42))
	# Costado contrario: la casa vecina solo deja libre la orilla.
	o.lugar = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(X1, 0, 0))
	for piso in 3:
		for f: float in [-1.2]:
			o.caja(GUINDA, Vector3(f - 1.05, 1.05 + piso * 2.45, -0.05), Vector3(f + 1.05, 3.2 + piso * 2.45, 0.02))
			_ventana(o, f, 1.25 + piso * 2.45, 1.3, 1.7, detalle)
	_libre(o)


static func _ventana(o: Obra, x: float, y: float, ancho: float, alto: float, detalle: bool) -> void:
	var m := ancho / 2.0
	o.cuadro("vidrio", Vector3(x - m, y, 0.045), Vector3(x + m, y, 0.045), Vector3(x + m, y + alto, 0.045), Vector3(x - m, y + alto, 0.045))
	if not detalle:
		return
	for lado: float in [-m, -0.03, m - 0.07]:
		o.caja("herreria", Vector3(x + lado, y, 0.0), Vector3(x + lado + 0.07, y + alto, 0.08))
	for alza: float in [0.0, alto * 0.72, alto - 0.07]:
		o.caja("herreria", Vector3(x - m, y + alza, 0.0), Vector3(x + m, y + alza + 0.07, 0.08))
	for k in 6:
		var q := x - m + 0.12 + k * (ancho - 0.24) / 5.0
		o.caja("herreria", Vector3(q - 0.01, y, 0.2), Vector3(q + 0.01, y + 0.75, 0.22))
	for alza: float in [0.02, 0.73]:
		o.caja("herreria", Vector3(x - m, y + alza, 0.19), Vector3(x + m, y + alza + 0.03, 0.23))


static func _planta(casa: Array) -> PackedVector2Array:
	var planta := PackedVector2Array()
	for k in range(0, casa[3].size(), 2):
		planta.append(Vector2(casa[3][k], casa[3][k + 1]))
	return planta


## Casas de la ladera: muros, azotea y ventanas donde ninguna otra casa estorba.
static func _casas(o: Obra, detalle: bool) -> void:
	var plantas: Array[PackedVector2Array] = []
	for casa in CASAS:
		plantas.append(_planta(casa))
	for i in CASAS.size():
		var casa := CASAS[i]
		var planta := plantas[i]
		var base: float = casa[1]
		var alto: float = casa[2]
		_libre(o)
		o.levantar(casa[0], planta, base - 2.0, alto)
		for dentro in Geometry2D.offset_polygon(planta, -0.22):
			o.levantar("azotea" if i % 3 else "teja", dentro, alto - 0.1, alto + 0.03)
		if detalle and i % 2 == 0:
			var c := Vector2.ZERO
			for p in planta:
				c += p / planta.size()
			o.tornear("tinaco", PackedVector2Array([Vector2(0.5, 0.0), Vector2(0.55, 1.0), Vector2(0.25, 1.3), Vector2(0.0, 1.35)]), Vector3(c.x, alto + 0.03, -c.y), 10)
		for k in planta.size():
			var a := planta[k]
			var b := planta[(k + 1) % planta.size()]
			var largo := a.distance_to(b)
			if largo < 3.0:
				continue
			var rumbo := (b - a) / largo
			var afuera := Vector2(rumbo.y, -rumbo.x)
			if Geometry2D.is_point_in_polygon((a + b) / 2.0 + afuera * 0.1, planta):
				afuera = -afuera
				rumbo = -rumbo
				a = b
			o.lugar = Transform3D(Basis(Vector3(rumbo.x, 0, -rumbo.y), Vector3.UP, Vector3(afuera.x, 0, -afuera.y)), Vector3(a.x, 0, -a.y))
			var n := maxi(1, int(largo / 3.4))
			for q in n:
				var x := (q + 0.5) * largo / n
				var punto := a + rumbo * x + afuera * 0.8
				var tope := base + 0.6
				if punto.x > IZQUIERDA and punto.x < DERECHA + 0.05:
					tope = maxf(tope, _nivel(punto.y) + 0.5)
				elif punto.x > -7.7 and punto.x < 0.0:
					tope = maxf(tope, 7.0)
				for j in CASAS.size():
					if j != i and Geometry2D.is_point_in_polygon(punto, plantas[j]):
						tope = maxf(tope, float(CASAS[j][2]) + 0.4)
				var y := alto - 2.3
				while y > tope:
					var claro := 0.55 if (i + q) % 2 else 0.7
					if detalle:
						o.caja("moldura_blanca", Vector3(x - claro - 0.1, y - 0.12, -0.02), Vector3(x + claro + 0.1, y, 0.12))
						o.caja("herreria", Vector3(x - 0.025, y, 0.0), Vector3(x + 0.025, y + 1.3, 0.05))
						o.cuadro("moldura_blanca", Vector3(x - claro - 0.09, y, 0.015), Vector3(x + claro + 0.09, y, 0.015), Vector3(x + claro + 0.09, y + 1.39, 0.015), Vector3(x - claro - 0.09, y + 1.39, 0.015))
					o.cuadro("vidrio", Vector3(x - claro, y, 0.03), Vector3(x + claro, y, 0.03), Vector3(x + claro, y + 1.3, 0.03), Vector3(x - claro, y + 1.3, 0.03))
					y -= 2.9
	_libre(o)

extends RefCounted
## Antiguo Palacio Episcopal de Xalapa, en la esquina de Juárez y Revolución: casa
## de dos plantas con toldos, balcones y copas en el pretil.
##
## La planta viene de la huella de OpenStreetMap; suelo y altura, del LiDAR de
## INEGI. Las dos fachadas se modelaron viendo fotografías de Wikimedia Commons, con
## medidas estimadas. Son supuestos la azotea plana y los muros hacia los vecinos.
## No tiene interior.

const Obra := preload("res://landmarks/comun.gd")

# Esquina de las dos calles, al nivel de la banqueta. El frente es Juárez, al sur.
const ESTE := 717890.77
const NORTE := 2160694.41
const ALTURA := 1406.3
const ROTACION_Y := 0.0247
const REEMPLAZA: Array[String] = ["way/660618900"]

const ARENA := "muro_arena"
const CANELA := "moldura_canela"
const CREMA := ARENA
const REJA := "herreria"
const HOJA := "madera"
const TOLDO := "azotea"

const CIMIENTO := -4.0
const DADO := 1.6
const PISO := 5.6
const CORNISA := 9.15
const TECHO := 9.85
const PRETIL := 10.8
const NOROESTE := Vector2(0.52, 20.9)
const NORESTE := Vector2(29.0, 20.2)
const SURESTE := Vector2(28.3, 0.0)
# Centro de los vanos, desde el extremo izquierdo de cada fachada.
const VANOS_SUR: Array[float] = [3.15, 12.7, 19.2, 25.7]
const PUERTA := 2
const VANOS_PONIENTE: Array[float] = [1.7, 7.0, 11.6, 17.2]
## Suelo al pie de cada fachada, de izquierda a derecha y en tramos iguales (LiDAR).
const SUELO_SUR: Array[float] = [-0.04, -0.28, -0.52, -0.58, -0.62, -0.66]
const SUELO_PONIENTE: Array[float] = [1.32, 1.07, 0.78, 0.49, 0.22, 0.0]


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "PalacioEpiscopal"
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
	var planta := PackedVector2Array([Vector2.ZERO, SURESTE, NORESTE, NOROESTE])
	o.levantar(ARENA, planta, CIMIENTO, TECHO - 0.1)
	o.levantar("azotea", planta, TECHO - 0.1, TECHO)
	for t: Array in [[SURESTE, NORESTE], [NORESTE, NOROESTE]]:
		o.barra(ARENA, Vector3(t[0].x, TECHO - 0.1, -t[0].y), Vector3(t[1].x, TECHO - 0.1, -t[1].y), 0.25, 0.7)
	_fachada(o, Vector2.ZERO, SURESTE, VANOS_SUR, SUELO_SUR, 9, PUERTA, detalle)
	_fachada(o, NOROESTE, Vector2.ZERO, VANOS_PONIENTE, SUELO_PONIENTE, 7, -1, detalle)
	return o


## Pone el plano de trabajo sobre el muro que va de `a` a `b`, visto de frente.
static func _plano(o: Obra, a: Vector2, b: Vector2) -> float:
	o.lugar = Transform3D(Basis(Vector3.UP, atan2(b.y - a.y, b.x - a.x)), Vector3(a.x, 0, -a.y))
	return a.distance_to(b)


static func _suelo(alturas: Array[float], u: float) -> float:
	var k := clampf(u, 0.0, 1.0) * (alturas.size() - 1)
	var i := mini(int(k), alturas.size() - 2)
	return lerpf(alturas[i], alturas[i + 1], k - i)


static func _tablero(o: Obra, material: String, x0: float, y0: float, x1: float, y1: float, z0: float, z1: float, t := 0.05) -> void:
	for m: Array in [[x0, y0, x0 + t, y1], [x1 - t, y0, x1, y1], [x0 + t, y0, x1 - t, y0 + t], [x0 + t, y1 - t, x1 - t, y1]]:
		o.caja(material, Vector3(m[0], m[1], z0), Vector3(m[2], m[3], z1))


static func _fachada(o: Obra, a: Vector2, b: Vector2, vanos: Array[float], suelo: Array[float], copas: int, puerta: int, detalle: bool) -> void:
	var largo := _plano(o, a, b)
	var marco := o.lugar
	# Piso hasta la banqueta, que baja con la calle.
	var tramo := largo / (suelo.size() - 1)
	for k in suelo.size() - 1:
		o.extruir("placa_concreto", PackedVector2Array([Vector2(k * tramo, CIMIENTO), Vector2((k + 1) * tramo, CIMIENTO), Vector2((k + 1) * tramo, suelo[k + 1] + 0.08), Vector2(k * tramo, suelo[k] + 0.08)]), 0.0, 1.2)
	_dado(o, largo, vanos[puerta] if puerta >= 0 else -9.0, detalle)
	if detalle:
		_hiladas(o, largo, vanos, puerta)
	for c: Array in [[CORNISA, 9.27, 0.1], [9.27, 9.4, 0.2], [9.4, 9.56, 0.32], [9.56, 9.7, 0.46], [9.7, TECHO + 0.02, 0.58]]:
		# En la esquina, las cornisas de las dos calles se encuentran.
		var vuelo: float = c[2]
		o.caja(CANELA, Vector3(-vuelo if puerta >= 0 else 0.0, c[0], -0.05), Vector3(largo + (0.0 if puerta >= 0 else vuelo), c[1], vuelo))
	_pretil(o, marco, largo, copas, puerta >= 0, detalle)
	for k in vanos.size():
		o.lugar = marco * Transform3D(Basis.IDENTITY, Vector3(vanos[k], 0, 0))
		if k == puerta:
			_puerta(o, _suelo(suelo, vanos[k] / largo), detalle)
		else:
			_ventana(o, detalle)
		_balcon(o, detalle)
		_toldo(o, detalle)
	if detalle:
		for x: float in ([7.0, 22.4] if puerta >= 0 else [14.3]):
			o.lugar = marco * Transform3D(Basis.IDENTITY, Vector3(x, 5.75, 0))
			_farol(o)
		o.lugar = marco
		if puerta >= 0:
			# Placa de la calle y placas del museo.
			o.caja("sombra", Vector3(0.75, 4.1, 0.0), Vector3(1.35, 4.5, 0.05))
			for x: float in [20.75, 21.3]:
				o.caja("moldura_gris", Vector3(x, 2.1, 0.03), Vector3(x + 0.45, 3.0, 0.06))
		else:
			o.caja("sombra", Vector3(largo - 1.35, 4.1, 0.0), Vector3(largo - 0.75, 4.5, 0.05))
	o.lugar = Transform3D.IDENTITY


## Rodapié de sillares, cortado en la puerta.
static func _dado(o: Obra, largo: float, puerta: float, detalle: bool) -> void:
	var tramos: Array[Vector2] = [Vector2(0, largo)]
	if puerta > 0.0:
		tramos = [Vector2(-0.06, puerta - 1.05), Vector2(puerta + 1.05, largo)]
	else:
		tramos = [Vector2(0, largo + 0.06)]
	for t in tramos:
		o.caja(CANELA, Vector3(t.x, CIMIENTO, -0.05), Vector3(t.y, DADO - 0.1, 0.06))
		o.caja(CANELA, Vector3(t.x, DADO - 0.1, -0.05), Vector3(t.y, DADO, 0.13))
		if not detalle:
			continue
		for f in 9:
			var y := DADO - 0.13 - (f + 1) * 0.4
			var n := roundi((t.y - t.x) / 0.85)
			var paso := (t.y - t.x) / n
			for k in n + (f % 2):
				var x0 := maxf(t.x, t.x + (k - 0.5 * (f % 2)) * paso + 0.015)
				var x1 := minf(t.y, t.x + (k + 1 - 0.5 * (f % 2)) * paso - 0.015)
				o.caja(CANELA, Vector3(x0, y, 0.0), Vector3(x1, y + 0.37, 0.095))


## Hiladas del aplanado, cortadas en los vanos.
static func _hiladas(o: Obra, largo: float, vanos: Array[float], puerta: int) -> void:
	const ALTO := 0.39
	var n := int((CORNISA - DADO) / ALTO)
	for f in n:
		var y := DADO + f * ALTO
		var x := 0.0
		for k in vanos.size() + 1:
			var x1 := largo if k == vanos.size() else vanos[k] - 0.8
			if puerta >= 0 and k == 0:
				x = -0.035
			if puerta < 0 and k == vanos.size():
				x1 = largo + 0.035
			o.caja(ARENA, Vector3(x, y, -0.02), Vector3(x1, y + ALTO - 0.025, 0.035))
			if k < vanos.size():
				x = vanos[k] + 0.8


static func _pretil(o: Obra, marco: Transform3D, largo: float, copas: int, sur: bool, detalle: bool) -> void:
	o.caja(CREMA, Vector3(0, TECHO, -0.12), Vector3(largo, PRETIL - 0.12, 0.1))
	o.caja(CREMA, Vector3(-0.1, PRETIL - 0.12, -0.18), Vector3(largo + 0.1, PRETIL, 0.17))
	var paso := (largo - 0.2) / copas
	for k in copas + 1:
		# La copa de la esquina la pone la fachada de Juárez.
		if k == copas and not sur:
			continue
		o.lugar = marco * Transform3D(Basis.IDENTITY, Vector3(k * paso + 0.05, 0, 0))
		o.caja(CREMA, Vector3(-0.2, TECHO, -0.2), Vector3(0.2, PRETIL + 0.02, 0.2))
		o.caja(CANELA, Vector3(-0.25, PRETIL + 0.02, -0.25), Vector3(0.25, PRETIL + 0.1, 0.25))
		var e := 1.25 if k == 0 and sur else 1.0
		var perfil := PackedVector2Array()
		for p: Vector2 in ([Vector2(0.17, 0.0), Vector2(0.09, 0.14), Vector2(0.08, 0.22), Vector2(0.25, 0.36), Vector2(0.3, 0.5), Vector2(0.24, 0.6), Vector2(0.29, 0.63), Vector2(0.26, 0.69), Vector2(0.1, 0.78), Vector2(0.11, 0.86), Vector2(0.0, 1.0)]
				if detalle else [Vector2(0.09, 0.0), Vector2(0.28, 0.5), Vector2(0.0, 1.0)]):
			perfil.append(p * e)
		o.tornear(CANELA, perfil, Vector3(0, PRETIL + 0.1, 0), 14 if detalle else 4)
		if detalle:
			o.caja(CANELA, Vector3(-0.1, TECHO + 0.12, 0.15), Vector3(0.1, PRETIL - 0.2, 0.225))
			if k < copas:
				o.caja(CANELA, Vector3(0.36, TECHO + 0.16, 0.05), Vector3(paso - 0.36, PRETIL - 0.24, 0.125))
	o.lugar = marco


static func _marco(o: Obra, y0: float, y1: float, medio: float, grueso: float) -> void:
	for lado: float in [-1.0, 1.0]:
		var x := lado * (medio + grueso / 2.0)
		o.caja(CANELA, Vector3(x - grueso / 2.0, y0, -0.05), Vector3(x + grueso / 2.0, y1 + grueso, 0.12))
		o.caja(CANELA, Vector3(x - grueso / 5.0, y0, 0.0), Vector3(x + grueso / 5.0, y1 + 0.05, 0.16))
	o.caja(CANELA, Vector3(-medio, y1, -0.05), Vector3(medio, y1 + grueso, 0.12))
	o.caja(CANELA, Vector3(-medio - grueso - 0.05, y1 + grueso, -0.05), Vector3(medio + grueso + 0.05, y1 + grueso + 0.09, 0.2))


static func _ventana(o: Obra, detalle: bool) -> void:
	const ALTO := 4.65
	o.caja("vidrio", Vector3(-0.58, DADO, -0.1), Vector3(0.58, ALTO, 0.045))
	if not detalle:
		o.caja(CANELA, Vector3(-0.8, ALTO, -0.05), Vector3(0.8, ALTO + 0.3, 0.12))
		return
	_marco(o, DADO, ALTO, 0.58, 0.22)
	for m: Array in [[-0.58, DADO, -0.48, ALTO], [0.48, DADO, 0.58, ALTO], [-0.05, DADO, 0.05, ALTO], [-0.48, DADO, 0.48, DADO + 0.75], [-0.48, 3.75, 0.48, 3.85]]:
		o.caja(HOJA, Vector3(m[0], m[1], 0.0), Vector3(m[2], m[3], 0.065))
	for k in 8:
		var x := -0.49 + k * 0.14
		o.tornear(REJA, PackedVector2Array([Vector2(0.014, DADO), Vector2(0.014, ALTO)]), Vector3(x, 0, 0.13), 4, false)
	for y: float in [1.75, 2.6, 3.5, 4.45]:
		o.caja(REJA, Vector3(-0.56, y, 0.115), Vector3(0.56, y + 0.03, 0.145))


## Portón con herraje arriba y escalones hasta la banqueta.
static func _puerta(o: Obra, suelo: float, detalle: bool) -> void:
	const UMBRAL := -0.35
	const ALTO := 4.65
	o.caja(HOJA, Vector3(-0.75, UMBRAL, -0.1), Vector3(0.75, 3.55, 0.05))
	o.caja("sombra", Vector3(-0.75, 3.55, -0.1), Vector3(0.75, ALTO, 0.045))
	o.caja(ARENA, Vector3(-0.75, CIMIENTO, -0.1), Vector3(0.75, UMBRAL, 0.02))
	var n := maxi(1, ceili((UMBRAL - suelo - 0.08) / 0.16))
	for k in n:
		o.caja("piedra", Vector3(-1.0, CIMIENTO, 0.0), Vector3(1.0, UMBRAL - 0.16 * k, 0.3 + 0.28 * k))
	_marco(o, UMBRAL, ALTO, 0.75, 0.3)
	if not detalle:
		return
	for lado: float in [-1.0, 1.0]:
		# Basa de las jambas.
		o.caja(CANELA, Vector3(lado * 0.9 - 0.2, CIMIENTO, -0.05), Vector3(lado * 0.9 + 0.2, 0.75, 0.2))
		for f: Array in [[0.3, 1.1], [1.25, 2.3], [2.45, 3.4]]:
			_tablero(o, HOJA, minf(lado * 0.08, lado * 0.68), f[0], maxf(lado * 0.08, lado * 0.68), f[1], 0.0, 0.1, 0.07)
	o.caja(HOJA, Vector3(-0.75, 3.5, 0.0), Vector3(0.75, 3.64, 0.13))
	o.caja(HOJA, Vector3(-0.035, UMBRAL, 0.0), Vector3(0.035, 3.5, 0.11))
	for k in 5:
		var c := Vector2(-0.56 + k * 0.28, 4.1)
		for q in 8:
			var a := c + Vector2.from_angle(TAU * q / 8.0) * 0.13
			var b := c + Vector2.from_angle(TAU * (q + 1) / 8.0) * 0.13
			o.barra(REJA, Vector3(a.x, a.y, 0.08), Vector3(b.x, b.y, 0.08), 0.02, 0.02)
		o.caja(REJA, Vector3(c.x - 0.01, 3.64, 0.07), Vector3(c.x + 0.01, ALTO, 0.09))


static func _balcon(o: Obra, detalle: bool) -> void:
	const ALTO := 8.3
	o.caja("vidrio", Vector3(-0.55, PISO, -0.1), Vector3(0.55, ALTO, 0.045))
	o.caja(CANELA, Vector3(-1.1, PISO - 0.12, 0.0), Vector3(1.1, PISO, 0.72))
	o.caja(CANELA, Vector3(-1.02, PISO - 0.24, 0.0), Vector3(1.02, PISO - 0.12, 0.62))
	if not detalle:
		return
	o.caja(CANELA, Vector3(-0.92, PISO - 0.36, 0.0), Vector3(0.92, PISO - 0.24, 0.46))
	_marco(o, PISO, ALTO, 0.55, 0.2)
	for m: Array in [[-0.55, PISO, -0.45, ALTO], [0.45, PISO, 0.55, ALTO], [-0.05, PISO, 0.05, ALTO], [-0.45, PISO, 0.45, PISO + 0.8], [-0.45, 7.5, 0.45, 7.6]]:
		o.caja(HOJA, Vector3(m[0], m[1], 0.0), Vector3(m[2], m[3], 0.065))
	# Barandal de balaustres torneados, con los costados cerrados.
	var perfil := PackedVector2Array([Vector2(0.012, PISO), Vector2(0.012, PISO + 0.3), Vector2(0.032, PISO + 0.42), Vector2(0.012, PISO + 0.54), Vector2(0.012, PISO + 0.95)])
	for k in 15:
		o.tornear(REJA, perfil, Vector3(-1.05 + k * 0.15, 0, 0.67), 4, false)
	for lado: float in [-1.0, 1.0]:
		for k in 4:
			o.tornear(REJA, perfil, Vector3(lado * 1.05, 0, 0.09 + k * 0.145), 4, false)
		o.caja(REJA, Vector3(lado * 1.05 - 0.025, PISO + 0.95, 0.0), Vector3(lado * 1.05 + 0.025, PISO + 0.99, 0.7))
	for y: Array in [[0.05, 0.08], [0.78, 0.81], [0.95, 0.99]]:
		o.caja(REJA, Vector3(-1.05, PISO + y[0], 0.645), Vector3(1.05, PISO + y[1], 0.695))


## Toldo curvo con faldón ondeado, sobre el balcón.
static func _toldo(o: Obra, detalle: bool) -> void:
	const X := 1.12
	var curva := PackedVector2Array()
	var pasos := 7 if detalle else 2
	for k in pasos + 1:
		# Cuarto de arco que cae pegado al muro y se abre hacia la calle.
		var g := PI / 2.0 * k / pasos
		curva.append(Vector2(0.17 + 0.95 * (1.0 - cos(g)), 9.05 - 1.15 * sin(g)))
	for k in pasos:
		var a := curva[k]
		var b := curva[k + 1]
		o.cuadro(TOLDO, Vector3(-X, a.y, a.x), Vector3(-X, b.y, b.x), Vector3(X, b.y, b.x), Vector3(X, a.y, a.x))
		o.cuadro(TOLDO, Vector3(X, a.y - 0.02, a.x), Vector3(X, b.y - 0.02, b.x), Vector3(-X, b.y - 0.02, b.x), Vector3(-X, a.y - 0.02, a.x))
		# Costados, por las dos caras.
		for lado: float in [-X, X]:
			var p := Vector3(lado, a.y, a.x)
			var q := Vector3(lado, b.y, b.x)
			var r := Vector3(lado, b.y, 0.0)
			var s := Vector3(lado, a.y, 0.0)
			o.cuadro(TOLDO, p, q, r, s)
			o.cuadro(TOLDO, s, r, q, p)
	var fin := curva[pasos]
	var n := 11 if detalle else 1
	for k in n:
		var x0 := lerpf(-X, X, float(k) / n)
		var x1 := lerpf(-X, X, float(k + 1) / n)
		var c := (x0 + x1) / 2.0
		o.extruir(TOLDO, PackedVector2Array([Vector2(x0, fin.y + 0.01), Vector2(x0, fin.y - 0.13), Vector2(c, fin.y - 0.2), Vector2(x1, fin.y - 0.13), Vector2(x1, fin.y + 0.01)]), fin.x - 0.02, fin.x)


## Farol de bellota en un brazo de hierro con voluta.
static func _farol(o: Obra) -> void:
	o.caja(REJA, Vector3(-0.05, -0.5, 0.0), Vector3(0.05, 0.15, 0.06))
	o.barra(REJA, Vector3(0, 0.0, 0.03), Vector3(0, 0.0, 1.35), 0.05, 0.05)
	o.barra(REJA, Vector3(0, -0.45, 0.03), Vector3(0, -0.03, 0.85), 0.035, 0.035)
	for k in 9:
		var g := TAU * k / 10.0
		var h := TAU * (k + 1) / 10.0
		o.barra(REJA, Vector3(0, -0.14 + 0.12 * cos(g), 1.2 + 0.12 * sin(g)), Vector3(0, -0.14 + 0.12 * cos(h), 1.2 + 0.12 * sin(h)), 0.025, 0.025)
	var c := Vector3(0, 0, 1.33)
	o.tornear(REJA, PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.05, 0.12), Vector2(0.12, 0.2), Vector2(0.13, 0.32)]), c, 10)
	o.tornear("farol", PackedVector2Array([Vector2(0.13, 0.32), Vector2(0.2, 0.42), Vector2(0.2, 0.55), Vector2(0.15, 0.72)]), c, 12)
	o.tornear(REJA, PackedVector2Array([Vector2(0.16, 0.7), Vector2(0.08, 0.82), Vector2(0.03, 0.86), Vector2(0.0, 1.0)]), c, 10)

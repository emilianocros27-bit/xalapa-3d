extends RefCounted
## Museo de Antropología de Xalapa: ala de entrada con celosía de concreto y una
## fila de salas que baja escalonada con el terreno.
##
## Planta de OpenStreetMap; alturas de techos y suelo del LiDAR de INEGI. Fachada
## hecha a mano viendo fotografías de Wikimedia Commons, con medidas estimadas.
## Los costados y la parte de atrás no salen en ellas: son una suposición.

const Obra := preload("res://landmarks/comun.gd")

# Centro de la fachada: x hacia el noroeste, z hacia la avenida.
const ESTE := 717136.1
const NORTE := 2163122.6
const ALTURA := 1465.9
const ROTACION_Y := 2.0958
const REEMPLAZA: Array[String] = ["way/367905094"]
## Suelo ocupado, en (x, fondo): ahí el pipeline no pone coches, faroles ni árboles.
const DESPEJA: Array[Array] = [
	[Vector2(-43.0, -1.0), Vector2(43.0, -1.0), Vector2(43.0, 31.0), Vector2(-4.0, 31.0), Vector2(-4.0, 250.0), Vector2(-43.0, 250.0)],
	[Vector2(-6.0, -40.0), Vector2(21.0, -40.0), Vector2(21.0, 0.0), Vector2(-6.0, 0.0)],
]

const CERCA := 170.0
const MURO := "placa_concreto"
const TECHO := 7.4
const FONDO := -29.5
const ORILLA := 42.0
## Celosía: orilla izquierda, columnas, filas, paso, base y grueso.
const CELOSIA := -6.0
const COLUMNAS := 36
const FILAS := 3
const PASO := 1.3
const BASE := 3.1
const GRUESO := 0.32
## Salas de arriba a abajo: dónde empieza, dónde acaba y altura del techo.
const SALAS: Array[Vector3] = [
	Vector3(-29.5, -48.0, 5.0), Vector3(-48.0, -71.0, 3.0), Vector3(-71.0, -95.0, 2.1), Vector3(-95.0, -101.0, 3.2), Vector3(-101.0, -119.5, 4.2),
	Vector3(-119.5, -126.0, 2.2), Vector3(-126.0, -143.0, 0.3), Vector3(-143.0, -167.5, -0.9), Vector3(-167.5, -191.0, -1.7),
	Vector3(-191.0, -198.0, -0.6), Vector3(-198.0, -216.0, 0.1), Vector3(-216.0, -221.0, -2.0), Vector3(-221.0, -247.5, -3.8),
]
## El suelo baja casi parejo a lo largo de las salas.
## Centro del domo; más lejos, la ladera lo taparía.
const DOMO := Vector3(8.0, 0.1, 27.0)
const SUELO_ARRIBA := -1.4
const SUELO_ABAJO := -11.0


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "MuseoAntropologia"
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
	_entrada(o, detalle)
	_salas(o, detalle)
	_plaza(o, detalle)
	return o


static func _suelo(z: float) -> float:
	return remap(z, FONDO, -247.5, SUELO_ARRIBA, SUELO_ABAJO)


static func _entrada(o: Obra, detalle: bool) -> void:
	var fin := CELOSIA + COLUMNAS * PASO
	var arriba := BASE + FILAS * PASO * 0.92
	# Cuerpo detrás de la celosía y muros lisos.
	o.caja(MURO, Vector3(-ORILLA, -4.0, FONDO), Vector3(CELOSIA, TECHO, 0))
	o.caja(MURO, Vector3(fin, -4.0, FONDO), Vector3(ORILLA + 0.1, TECHO, 0))
	o.caja(MURO, Vector3(CELOSIA, arriba, FONDO), Vector3(fin, TECHO, 0))
	o.caja(MURO, Vector3(CELOSIA, 2.5, FONDO), Vector3(fin, BASE, 0))
	o.caja("vidrio", Vector3(CELOSIA, BASE, FONDO + 0.5), Vector3(fin, arriba, -0.75))
	# Abajo: el vestíbulo de vidrio, metido bajo el volado, y el muro del letrero.
	o.caja(MURO, Vector3(12.0, -4.0, FONDO), Vector3(fin, 2.5, -0.25))
	o.caja("vidrio", Vector3(CELOSIA, 0.1, FONDO + 0.5), Vector3(12.0, 2.5, -3.2))
	o.caja(MURO, Vector3(CELOSIA, -4.0, FONDO), Vector3(12.0, 0.1, 0.9))
	for lado: float in [0.0, FONDO]:
		var z0 := -0.75 if lado == 0.0 else FONDO
		var z1 := 0.0 if lado == 0.0 else FONDO + 0.5
		for k in COLUMNAS + 1:
			var x := CELOSIA + k * PASO
			o.caja(MURO, Vector3(x - GRUESO / 2.0, BASE, z0), Vector3(x + GRUESO / 2.0, arriba, z1))
		for k in range(1, FILAS):
			var y := BASE + k * PASO * 0.92
			o.caja(MURO, Vector3(CELOSIA, y - GRUESO / 2.0, z0), Vector3(fin, y + GRUESO / 2.0, z1))
	# Azotea hundida tras el pretil.
	o.caja("azotea", Vector3(-ORILLA + 0.5, TECHO, FONDO + 0.5), Vector3(ORILLA - 0.5, TECHO + 0.06, -0.5))
	if not detalle:
		return
	for x: float in [-3.6, -1.2, 1.2, 3.6, 6.0, 8.4, 10.8]:
		o.caja("herreria", Vector3(x - 0.03, 0.1, -3.22), Vector3(x + 0.03, 2.5, -3.14))
	for x: float in [2.4, 4.8, 7.2, 9.6]:
		o.caja(MURO, Vector3(x - 0.12, 0.1, -0.75), Vector3(x + 0.12, 1.3, -0.5))
	_letrero(o, "MUSEO DE ANTROPOLOGÍA DE XALAPA", Vector3(22.5, 1.75, -0.24), 0.42)
	_letrero(o, "UNIVERSIDAD VERACRUZANA", Vector3(22.5, 1.15, -0.24), 0.42)


## Letras de bulto, centradas en `centro`.
static func _letrero(o: Obra, texto: String, centro: Vector3, alto: float) -> void:
	var letras := TextMesh.new()
	letras.text = texto
	letras.font_size = 32
	letras.pixel_size = alto / 23.0
	letras.depth = 0.05
	letras.curve_step = 3.0
	var a := letras.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for k in range(0, i.size(), 3):
		o.tri("bronce", centro + v[i[k]], centro + v[i[k + 2]], centro + v[i[k + 1]])


## Cada sala es un cuerpo de concreto; hacia el jardín tiene ventanales entre muros.
static func _salas(o: Obra, detalle: bool) -> void:
	for s: Vector3 in SALAS:
		var piso := _suelo(s.y) - 2.0
		var ancho := -32.0 if s.y > -230.0 else -30.0
		o.caja(MURO, Vector3(ancho, piso, s.y), Vector3(-5.0, s.z, s.x))
		o.caja("azotea", Vector3(ancho + 0.4, s.z, s.y + 0.4), Vector3(-5.4, s.z + 0.05, s.x - 0.4))
		# Cuerpo bajo del otro costado.
		var bajo := (_suelo(s.x) + _suelo(s.y)) / 2.0 + 4.2
		if s.y > -232.0:
			o.caja(MURO, Vector3(-ORILLA, piso, s.y), Vector3(ancho, minf(bajo, s.z), s.x))
		var tramos := int((s.x - s.y) / 4.0)
		if tramos < 2:
			continue
		var paso := (s.x - s.y) / tramos
		for k in tramos:
			var z := s.y + (k + 0.5) * paso
			var y0 := _suelo(z) + 0.5
			o.caja("vidrio", Vector3(-5.1, y0, z - paso * 0.32), Vector3(-4.95, s.z - 1.3, z + paso * 0.32))
			if detalle:
				for m: float in [-0.32, 0.0, 0.32]:
					o.caja("herreria", Vector3(-5.0, y0, z + m * paso - 0.04), Vector3(-4.88, s.z - 1.3, z + m * paso + 0.04))
			o.caja(MURO, Vector3(-5.0, y0 - 1.5, z - paso * 0.5 - 0.18), Vector3(-4.2, s.z - 0.5, z - paso * 0.5 + 0.18))


## Domo bajo de piedra, pilares de la reja y bancos.
static func _plaza(o: Obra, detalle: bool) -> void:
	var lados := 40 if detalle else 16
	o.tornear("piedra", PackedVector2Array([Vector2(6.2, -0.3), Vector2(5.6, 0.12), Vector2(3.6, 0.55), Vector2(1.6, 0.78), Vector2(0.9, 0.8), Vector2(0.9, 0.7), Vector2(0.0, 0.7)]), DOMO, lados)
	o.tornear(MURO, PackedVector2Array([Vector2(7.4, -0.5), Vector2(7.4, 0.22), Vector2(6.6, 0.22), Vector2(6.6, -0.3)]), DOMO, lados)
	# Empedrado de la reja a la entrada y alrededor del domo.
	o.caja("piedra", Vector3(-6.0, -0.5, 0.9), Vector3(16.0, 0.07, 16.0))
	o.tornear("piedra", PackedVector2Array([Vector2(12.5, -0.6), Vector2(12.5, 0.0), Vector2(7.3, 0.0)]), DOMO, lados)
	for x: float in [2.6, 6.2, 9.8, 13.4]:
		o.caja(MURO, Vector3(x - 0.35, -0.5, 16.0), Vector3(x + 0.35, 2.5, 16.7))
	if not detalle:
		return
	for x: float in [16.0, 17.6, 19.2, 20.8, 22.4]:
		o.tornear(MURO, PackedVector2Array([Vector2(0.2, -0.3), Vector2(0.2, 0.36), Vector2(0.4, 0.36), Vector2(0.4, 0.48), Vector2(0.0, 0.48)]), Vector3(x, 0, 4.2), 12)
	for lado: Vector2 in [Vector2(-20.0, 2.25), Vector2(13.75, 34.0)]:
		for y: float in [0.25, 2.05]:
			o.caja("herreria", Vector3(lado.x, y, 16.33), Vector3(lado.y, y + 0.05, 16.37))
		for k in int((lado.y - lado.x) / 0.22):
			var x := lado.x + k * 0.22
			o.caja("herreria", Vector3(x, 0.0, 16.34), Vector3(x + 0.02, 2.25, 16.36))

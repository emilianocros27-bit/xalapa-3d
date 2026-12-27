extends RefCounted
## Pinacoteca Diego Rivera, debajo del ala poniente del mirador del Parque Juárez.
## La entrada da a la calle J. J. Herrera. El techo es la terraza, que construye
## `parque_juarez.gd`.
##
## Planta de OpenStreetMap y alturas del LiDAR de INEGI. La entrada se hizo viendo
## fotografías de Wikimedia Commons; la sala, viendo fotos de guías de turismo, con
## medidas estimadas. El tamaño de la sala, el número de arcos y los lugares de
## columnas y escalera son una suposición. Los cuadros son telas inventadas: no
## copian obras.

const Obra := preload("res://landmarks/comun.gd")

# Esquina norte de la fachada, al nivel de la entrada: x hacia el sur, z al poniente.
const ESTE := 717805.2
const NORTE := 2160399.5
const ALTURA := 1379.4
const ROTACION_Y := -1.5448
## El parque ya quita la huella del mirador.
const REEMPLAZA: Array[String] = []
## Banqueta de la entrada, en (x, fondo).
const DESPEJA: Array[Array] = [
	[Vector2(-1.0, -6.5), Vector2(11.0, -6.5), Vector2(11.0, 0.5), Vector2(-1.0, 0.5)],
]
## La sala queda dentro de la loma del parque.
const REBAJA: Array[Array] = [
	[Vector3(0.0, -1.0, 6.0), Vector3(11.5, -1.0, 6.0), Vector3(11.5, -1.0, -2.5), Vector3(0.0, -1.0, -2.5)],
	# Más honda que el piso: el terreno va cada 5 m y sube al parque en una celda.
	[Vector3(0.0, -5.0, 0.0), Vector3(10.5, -5.0, 0.0), Vector3(10.5, -5.0, -22.5), Vector3(0.0, -5.0, -22.5)],
]

const CERCA := 120.0
const CIMIENTO := -4.0
const ANCHO := 10.1
const TECHO := 5.9
const FONDO := 20.6
const FRENTE := 0.45       # fondo de la cara de los arcos
const GRUESO := 0.5
const VIDRIERA := 3.8      # fondo de la puerta
const ARCO := 4.21
const PILAR := 0.56
const CLAVE := 5.1         # alto del arco
const PUERTA := 1.875      # eje de la puerta
const MEDIA_PUERTA := 0.85
# Muro curvo del letrero, de la vidriera al último pilar, en (x, fondo).
const CURVA_A := Vector2(4.4, 3.8)
const CURVA_B := Vector2(9.8, 2.1)
const COMBA := 0.75
# Mezzanine y escalera.
const MEZZANINE := 2.88
const ORILLA := 12.3
const ESCALONES := 18

# Suelo del parque pegado al muro norte, cada 3 m hacia el fondo.
const ORILLA_X: Array[float] = [-4.5, -3.0, -1.5, 0.0]
const ORILLA_PARQUE: Array[Array] = [
	[2.21, 1.97, 1.74, 1.52], [2.95, 2.72, 2.48, 2.25], [3.67, 3.43, 3.19, 2.88], [4.36, 4.05, 3.73, 3.42],
	[4.8, 4.48, 4.13, 3.75], [5.15, 4.77, 4.39, 4.01], [5.22, 4.84, 4.49, 4.13], [5.27, 4.92, 4.56, 4.24],
	[5.27, 4.95, 4.64, 4.34], [5.28, 4.97, 4.68, 4.42], [5.27, 5.01, 4.75, 4.5],
]

const BLANCO := "moldura_blanca"
const CREMA := "muro_durazno"
const METAL := "moldura_gris"
const YESO := "farol"       # muros de adentro: sin escurrimientos de lluvia


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "PinacotecaDiegoRivera"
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
	_muros(o)
	_arcos(o, detalle)
	_orilla(o)
	if detalle:
		_vidriera(o)
		_letrero(o)
		_vigas(o)
		_sala(o)
		_cuadros(o)
	else:
		o.caja("sombra", Vector3(0.3, 0.0, -VIDRIERA - 0.2), Vector3(ANCHO - 0.3, TECHO, -VIDRIERA))
	return o


static func _muros(o: Obra) -> void:
	for x: float in [0.0, ANCHO - 0.35]:
		var afuera := x if x == 0.0 else x + 0.1
		var adentro := x + 0.25 if x == 0.0 else x
		o.caja(CREMA, Vector3(afuera, CIMIENTO, -FONDO), Vector3(afuera + 0.25, TECHO, -FRENTE - GRUESO))
		o.caja(YESO, Vector3(adentro, CIMIENTO, -FONDO), Vector3(adentro + 0.1, TECHO, -FRENTE - GRUESO))
	o.caja(YESO, Vector3(0.0, CIMIENTO, -FONDO - 0.2), Vector3(ANCHO, TECHO, -FONDO))
	# Pórtico y banqueta de laja; adentro, piso claro.
	o.caja("piedra", Vector3(-0.4, -1.5, -VIDRIERA), Vector3(ANCHO + 0.4, 0.0, 4.6))
	# Cuatro escalones hacia la calle, que baja al sur.
	for k in range(1, 5):
		o.caja("piedra", Vector3(-0.4, -1.5, 4.0), Vector3(ANCHO + 0.4, -0.15 * k, 4.6 + 0.32 * k))
	o.caja("marmol", Vector3(0.3, -0.5, -FONDO), Vector3(ANCHO - 0.3, 0.0, -VIDRIERA))


static func _arcos(o: Obra, detalle: bool) -> void:
	var pasos := 16 if detalle else 5
	var medio := (ARCO + PILAR) / 2.0
	for k in 2:
		o.lugar = Transform3D(Basis.IDENTITY, Vector3(PILAR + ARCO / 2.0 + k * (ARCO + PILAR), 0, -FRENTE - GRUESO))
		var figura := PackedVector2Array([Vector2(ARCO / 2.0, 0), Vector2(medio, 0), Vector2(medio, TECHO),
			Vector2(-medio, TECHO), Vector2(-medio, 0), Vector2(-ARCO / 2.0, 0)])
		var curva := Obra.vano(ARCO, CLAVE, 0.0, pasos).slice(2)
		curva.reverse()
		figura.append_array(curva)
		o.extruir(BLANCO, figura, 0.0, GRUESO)
	o.lugar = Transform3D.IDENTITY
	for x: float in [0.0, ANCHO - PILAR / 2.0]:
		o.caja(BLANCO, Vector3(x, 0, -FRENTE - GRUESO), Vector3(x + PILAR / 2.0, TECHO, -FRENTE))


## Orilla del parque junto al muro norte. Tapa el escalón que deja la excavación:
## repite la altura que tenía el suelo.
static func _orilla(o: Obra) -> void:
	for f in ORILLA_PARQUE.size() - 1:
		for c in ORILLA_X.size() - 1:
			var p: Array[Vector3] = []
			for e: Vector2i in [Vector2i(f, c), Vector2i(f, c + 1), Vector2i(f + 1, c + 1), Vector2i(f + 1, c)]:
				p.append(Vector3(ORILLA_X[e.y], ORILLA_PARQUE[e.x][e.y] + 0.05, -3.0 * e.x))
			o.cuadro("piedra", p[0], p[1], p[2], p[3])
			var baja := Vector3(0, -2.5, 0)
			if f == 0:
				o.cuadro("piedra", p[0] + baja, p[1] + baja, p[1], p[0])
			if c == 0:
				o.cuadro("piedra", p[3] + baja, p[0] + baja, p[0], p[3])


## Puerta corrediza abierta, con vidrio fijo arriba.
static func _vidriera(o: Obra) -> void:
	var z := -VIDRIERA
	var fin := CURVA_A.x
	var a := PUERTA - MEDIA_PUERTA
	var b := PUERTA + MEDIA_PUERTA
	o.caja("vidrio", Vector3(0.35, 0, z - 0.02), Vector3(a, 2.35, z + 0.02))
	o.caja("vidrio", Vector3(b, 0, z - 0.02), Vector3(fin, 2.35, z + 0.02))
	# Hoja corrida por delante del vidrio fijo.
	o.caja("vidrio", Vector3(b, 0.06, z + 0.06), Vector3(b + 1.5, 2.3, z + 0.09))
	o.caja(METAL, Vector3(b, 0.0, z + 0.05), Vector3(b + 1.5, 0.08, z + 0.1))
	o.caja("bronce", Vector3(b + 0.08, 0.98, z + 0.09), Vector3(b + 0.18, 1.12, z + 0.14))
	o.caja("vidrio", Vector3(0.35, 2.6, z - 0.02), Vector3(fin, TECHO, z + 0.02))
	o.caja(METAL, Vector3(0.35, 2.35, z - 0.1), Vector3(fin, 2.6, z + 0.12))
	for x: float in [0.35, a - 0.06, b, fin - 0.08]:
		o.caja(METAL, Vector3(x, 0, z - 0.06), Vector3(x + 0.07, 2.4, z + 0.05))
	# Costillas de vidrio verdoso que sostienen la parte alta.
	for x: float in [1.35, 2.4, 3.4]:
		o.caja("mosaico_verde", Vector3(x, 2.6, z + 0.02), Vector3(x + 0.025, TECHO, z + 0.32))
		o.caja(METAL, Vector3(x - 0.07, 2.6, z + 0.02), Vector3(x + 0.09, 2.74, z + 0.2))


## Punto del muro curvo y su normal, con `t` de 0 en la puerta a 1 en el pilar.
static func _curva(t: float) -> Array:
	var cuerda := CURVA_B - CURVA_A
	var radio := (cuerda.length_squared() / 4.0 + COMBA * COMBA) / (2.0 * COMBA)
	var al_frente := Vector2(cuerda.y, -cuerda.x).normalized()
	var centro := (CURVA_A + CURVA_B) / 2.0 + al_frente * (COMBA - radio)
	var normal := al_frente.rotated((t - 0.5) * 2.0 * asin(cuerda.length() / 2.0 / radio))
	var p := centro + normal * radio
	return [Vector3(p.x, 0, -p.y), Vector3(normal.x, 0, -normal.y)]


static func _letrero(o: Obra) -> void:
	const LOSAS := 9
	const PASOS := 27
	var frente := PackedVector2Array()
	for k in PASOS + 1:
		var p: Vector3 = _curva(float(k) / PASOS)[0]
		frente.append(Vector2(p.x, -p.z))
	for k in PASOS:
		var a := frente[k]
		var b := frente[k + 1]
		o.levantar(CREMA, PackedVector2Array([a, b, b + Vector2(0, 0.3), a + Vector2(0, 0.3)]), 0.0, TECHO)
	# Juntas de las losas: verticales y a cada 62 cm de alto.
	for k in range(1, LOSAS):
		_sobre_curva(o, float(k) / LOSAS)
		o.caja("cantera", Vector3(-0.007, 0, -0.01), Vector3(0.007, 4.96, 0.004))
	for k in PASOS:
		_sobre_curva(o, (k + 0.5) / PASOS)
		var medio := frente[k].distance_to(frente[k + 1]) / 2.0
		for f in range(1, 9):
			o.caja("cantera", Vector3(-medio, 0.62 * f - 0.007, -0.01), Vector3(medio, 0.62 * f + 0.007, 0.006))
	o.lugar = Transform3D.IDENTITY
	_renglon(o, "PINACOTECA", 0.56, 3.5, 0.33)
	_renglon(o, "DIEGO RIVERA", 0.56, 2.86, 0.37)
	_renglon(o, "ENTRADA LIBRE", 0.56, 2.3, 0.2)
	_renglon(o, "Martes a Domingo", 0.5, 1.95, 0.13)
	# Emblema de los tres arcos.
	for k in 3:
		_sobre_curva(o, 0.8 + 0.047 * k)
		o.lugar.origin.y = 1.05
		o.marco("laton", 0.17, 0.2, 0.0, 0.05, 0.0, 0.015, 6)
	o.lugar = Transform3D.IDENTITY


static func _sobre_curva(o: Obra, t: float) -> void:
	var c := _curva(t)
	var n: Vector3 = c[1]
	o.lugar = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), c[0])


## Texto letra por letra, para que siga la curva. `t` es el centro del renglón.
static func _renglon(o: Obra, texto: String, t: float, y: float, alto: float) -> void:
	var letra := ThemeDB.fallback_font
	var escala := alto / 23.0
	var largo_muro := (CURVA_B - CURVA_A).length() * 1.05
	var anchos := []
	var total := 0.0
	for c in texto:
		var a := letra.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x * escala * 1.08
		anchos.append(a)
		total += a
	var x := -total / 2.0
	for k in texto.length():
		if texto[k] != " ":
			_sobre_curva(o, t + (x + anchos[k] / 2.0) / largo_muro)
			o.letrero("laton", texto[k], Vector3(0, y, 0.02), alto, 0.04)
		x += anchos[k]
	o.lugar = Transform3D.IDENTITY


static func _vigas(o: Obra) -> void:
	var y := TECHO - 0.45
	for par: Array in [[Vector3(PUERTA + 1.6, y, -FRENTE - 0.4), Vector3(4.2, y, -VIDRIERA)], [Vector3(PUERTA + 4.8, y, -FRENTE - 0.4), Vector3(4.6, y, -VIDRIERA)]]:
		o.barra(BLANCO, par[0], par[1], 0.34, 0.45)
	# Riel con dos reflectores que alumbran el letrero.
	o.barra("herreria", Vector3(5.4, 4.75, -2.1), Vector3(8.4, 4.75, -1.2), 0.04, 0.04)
	for x: float in [6.1, 7.7]:
		var z := lerpf(-2.1, -1.2, (x - 5.4) / 3.0)
		o.caja("herreria", Vector3(x - 0.012, 4.75, z - 0.012), Vector3(x + 0.012, TECHO, z + 0.012))
		o.tornear("herreria", PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.07, 0.26), Vector2(0.0, 0.26)]), Vector3(x, 4.5, z), 10)


## Sala de doble altura: columnas, mezzanine de orilla curva y escalera.
static func _sala(o: Obra) -> void:
	o.caja(YESO, Vector3(0.3, TECHO - 0.06, -FONDO), Vector3(ANCHO - 0.3, TECHO, -VIDRIERA - 0.03))
	for c: Vector2 in [Vector2(3.6, 7.6), Vector2(7.0, 7.6), Vector2(3.6, 13.6), Vector2(7.0, 13.6)]:
		o.tornear(YESO, PackedVector2Array([Vector2(0.33, 0.0), Vector2(0.33, TECHO)]), Vector3(c.x, 0, -c.y), 24)
	var x0 := 0.35
	var x1 := 8.3
	const PASOS := 16
	var orilla := PackedVector2Array()
	for k in PASOS + 1:
		var t := float(k) / PASOS
		orilla.append(Vector2(lerpf(x0, x1, t), ORILLA - 1.3 * sin(PI * t)))
	var planta := orilla.duplicate()
	planta.append_array([Vector2(x1, ORILLA + 0.02), Vector2(ANCHO - 0.35, ORILLA + 0.02), Vector2(ANCHO - 0.35, FONDO), Vector2(x0, FONDO)])
	planta.remove_at(PASOS)
	o.levantar(YESO, planta, MEZZANINE - 0.4, MEZZANINE - 0.04)
	o.levantar("marmol", planta, MEZZANINE - 0.04, MEZZANINE)
	for k in PASOS:
		var a := Vector3(orilla[k].x, MEZZANINE - 0.5, -orilla[k].y)
		var b := Vector3(orilla[k + 1].x, MEZZANINE - 0.5, -orilla[k + 1].y)
		o.barra(YESO, a, b, 0.14, 0.85)
		for y: float in [0.5, 0.68, 0.86]:
			o.barra("herreria", a + Vector3(0, y + 0.45, 0), b + Vector3(0, y + 0.45, 0), 0.05, 0.05)
		if k % 2 == 0:
			o.caja("herreria", a + Vector3(-0.025, 0.8, -0.025), a + Vector3(0.025, 1.34, 0.025))
	# Escalera pegada al muro sur.
	var sube := MEZZANINE / ESCALONES
	var huella := 0.3
	var pie := ORILLA - ESCALONES * huella
	for k in ESCALONES:
		o.caja("marmol", Vector3(x1 + 0.1, sube * k, -ORILLA), Vector3(ANCHO - 0.35, sube * (k + 1), -(pie + huella * k)))
	var abajo := Vector3(x1 + 0.05, 0.0, -pie)
	var arriba := Vector3(x1 + 0.05, MEZZANINE, -ORILLA)
	for y: float in [0.45, 0.7, 0.95]:
		o.barra("herreria", abajo + Vector3(0, y, 0), arriba + Vector3(0, y, 0), 0.05, 0.05)
	for k in 7:
		var p := abajo.lerp(arriba, k / 6.0)
		o.caja("herreria", p + Vector3(-0.02, 0, -0.02), p + Vector3(0.02, 0.97, 0.02))


## Cuadros en los muros y piezas en pedestal.
static func _cuadros(o: Obra) -> void:
	const TELAS: Array[String] = ["tela_roja", "muro_crema", "mosaico_verde", "muro_naranja", "muro_verde"]
	var n := 0
	for y: float in [1.55, MEZZANINE + 1.5]:
		for f: float in [6.0, 8.4, 10.8, 13.4, 15.8, 18.2]:
			if y > 2.0 and f < 13.0:
				continue
			# De frente a la sala, sobre el muro norte.
			o.lugar = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.35, y, -f))
			_cuadro(o, 1.5 if n % 3 else 1.1, 1.1, TELAS[n % TELAS.size()], TELAS[(n + 2) % TELAS.size()])
			n += 1
		for x: float in [2.2, 5.0, 7.8]:
			o.lugar = Transform3D(Basis.IDENTITY, Vector3(x, y, -FONDO))
			_cuadro(o, 1.3, 1.0 if n % 2 else 1.4, TELAS[n % TELAS.size()], TELAS[(n + 3) % TELAS.size()])
			n += 1
	o.lugar = Transform3D.IDENTITY
	for p: Vector2 in [Vector2(5.3, 9.2), Vector2(5.3, 16.4)]:
		o.caja("sombra", Vector3(p.x - 0.28, 0, -p.y - 0.28), Vector3(p.x + 0.28, 1.05, -p.y + 0.28))
		o.tornear("bronce", PackedVector2Array([Vector2(0.14, 0.0), Vector2(0.2, 0.12), Vector2(0.1, 0.3), Vector2(0.17, 0.46), Vector2(0.0, 0.62)]), Vector3(p.x, 1.05, -p.y), 12)


## Marco de madera con una tela de dos colores.
static func _cuadro(o: Obra, ancho: float, alto: float, fondo: String, figura: String) -> void:
	var a := ancho / 2.0
	var b := alto / 2.0
	o.caja("madera", Vector3(-a - 0.07, -b - 0.07, 0), Vector3(a + 0.07, b + 0.07, 0.05))
	o.caja(fondo, Vector3(-a, -b, 0.05), Vector3(a, b, 0.06))
	o.extruir(figura, PackedVector2Array([Vector2(-a, -b), Vector2(a, -b), Vector2(a, -b * 0.4), Vector2(a * 0.2, b * 0.1), Vector2(-a * 0.4, -b * 0.3), Vector2(-a, 0)]), 0.06, 0.065)

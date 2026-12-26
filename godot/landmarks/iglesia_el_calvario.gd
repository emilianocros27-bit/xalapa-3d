extends RefCounted
## Parroquia de Nuestro Señor del Calvario, en Xalapa, con su atrio enrejado.
## La portada da al poniente y el costado sur, a la calle Libertad.
##
## Tamaño de OpenStreetMap; posición y alturas del LiDAR de INEGI, porque la huella
## está corrida unos 4 m al sur. Fachada, torres y reja, hechas a mano viendo
## fotografías de Wikimedia Commons, con medidas estimadas. La parte de atrás y el
## anexo no salen en ellas: son una suposición. No incluye el interior.

const Obra := preload("res://landmarks/comun.gd")

# Esquina norte de la fachada, al nivel del atrio: x hacia el sur, z al poniente.
const ESTE := 717901.2
const NORTE := 2161295.0
const ALTURA := 1430.6
const ROTACION_Y := -1.5708
# La iglesia, su anexo (dos huellas) y dos detecciones falsas sobre el atrio.
const REEMPLAZA: Array[String] = ["way/1090873067", "adfc205e-8e57-4597-8c2c-943a57dd0c61", "e24bb357-149b-42ef-897a-fcbf1dfd9548",
	"477f25b1-6473-4b9b-a277-9e8e11f813d0", "c1493cee-d0e6-4eb4-8ce0-e4a1fe7b675d"]
## Iglesia, anexo y atrio, en (x, fondo): el pipeline no pone nada ahí.
const DESPEJA: Array[Array] = [
	[Vector2(-17.5, -17.2), Vector2(21.0, -17.2), Vector2(21.0, 31.0), Vector2(-17.5, 31.0)],
]
## El atrio es plano y el terreno sube al norte.
const REBAJA: Array[Array] = [
	[Vector3(-12.0, -0.12, 18.0), Vector3(20.6, -0.12, 18.0), Vector3(20.6, -0.12, -30.5), Vector3(-12.0, -0.12, -30.5)],
]

const CERCA := 170.0
const CIMIENTO := -2.0
const ANCHO := 18.4
const NAVE := 10.4         # alto de los muros
const CENTRO := 9.0        # eje de la portada
const MEDIA := 4.4         # medio ancho de la portada
const TORRE_NORTE := 4.6
const TORRE_SUR := 5.0
const CRUCERO := 17.5      # fondo del centro de la cúpula

# Atrio: orillas en x y frente en z.
const ATRIO_NORTE := -7.0
const ATRIO_SUR := 20.5
const ATRIO := 16.6
const ENTRADA := 2.6       # eje del arco de entrada
const REJA_FONDO := 27.0

const MURO := "muro_naranja"
const GRIS := "moldura_gris"
const CREMA := "muro_crema"
const AL_SUR := PI / 2.0


static func crear(materiales := {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "IglesiaElCalvario"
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
	_torre_sur(o, detalle)
	_torre_norte(o, detalle)
	_cupula(o, detalle)
	_anexo(o, detalle)
	_atrio(o, detalle)
	_entrada(o, detalle)
	_esquina(o, detalle)
	return o


static func _en(o: Obra, x: float, y: float, z: float, giro := 0.0) -> void:
	o.lugar = Transform3D(Basis(Vector3.UP, giro), Vector3(x, y, z))


static func _libre(o: Obra) -> void:
	o.lugar = Transform3D.IDENTITY


## Franja de ancho `grueso` centrada en una línea del plano xy.
static func _cinta(o: Obra, material: String, linea: PackedVector2Array, grueso: float, z0: float, z1: float) -> void:
	var arriba := PackedVector2Array()
	var abajo := PackedVector2Array()
	for k in linea.size():
		var rumbo := (linea[mini(k + 1, linea.size() - 1)] - linea[maxi(k - 1, 0)]).normalized()
		var lado := Vector2(-rumbo.y, rumbo.x) * grueso / 2.0
		arriba.append(linea[k] + lado)
		abajo.append(linea[k] - lado)
	for k in linea.size() - 1:
		o.extruir(material, PackedVector2Array([abajo[k], abajo[k + 1], arriba[k + 1], arriba[k]]), z0, z1)


## La mitad derecha de una línea, de afuera al centro, más su reflejo.
static func _reflejar(derecha: PackedVector2Array) -> PackedVector2Array:
	var linea := derecha.duplicate()
	for k in range(derecha.size() - 1, -1, -1):
		if derecha[k].x > 0.001:
			linea.append(Vector2(-derecha[k].x, derecha[k].y))
	return linea


static func _cruz(o: Obra, material: String, p: Vector3, alto: float) -> void:
	var g := alto * 0.05
	o.caja(material, p + Vector3(-g, -0.1, -g), p + Vector3(g, alto, g))
	o.caja(material, p + Vector3(-alto * 0.3, alto * 0.6, -g), p + Vector3(alto * 0.3, alto * 0.6 + g * 2.0, g))


## Muros con zócalo, cornisa y pretil; fondos de `f0` a `f1`.
static func _bloque(o: Obra, x0: float, x1: float, f0: float, f1: float, alto: float, muro := MURO) -> void:
	o.caja(muro, Vector3(x0, CIMIENTO, -f1), Vector3(x1, alto - 0.05, -f0))
	o.caja("azotea", Vector3(x0, alto - 0.05, -f1), Vector3(x1, alto, -f0))
	o.caja(GRIS, Vector3(x0 - 0.06, CIMIENTO, -f1 - 0.06), Vector3(x1 + 0.06, 0.7, -f0 + 0.06))
	o.caja(GRIS, Vector3(x0 - 0.18, alto - 0.35, -f1 - 0.18), Vector3(x1 + 0.18, alto - 0.1, -f0 + 0.18))
	for l: Array in [[x0 - 0.05, x0 + 0.25, f0, f1], [x1 - 0.25, x1 + 0.05, f0, f1], [x0, x1, f0 - 0.05, f0 + 0.25], [x0, x1, f1 - 0.25, f1 + 0.05]]:
		o.caja(muro, Vector3(l[0], alto - 0.1, -l[3]), Vector3(l[1], alto + 0.5, -l[2]))


static func _cuerpos(o: Obra, detalle: bool) -> void:
	_bloque(o, 1.2, ANCHO - 1.2, 0.5, 27.0, NAVE)
	_bloque(o, 0.0, ANCHO, CRUCERO - 4.2, CRUCERO + 4.2, NAVE + 0.6)
	_bloque(o, 3.0, ANCHO - 3.0, 27.0, 30.4, 6.4)
	_bloque(o, -6.5, 1.2, 21.7, 30.4, 4.6)
	# Bóveda baja sobre la nave.
	var arco := PackedVector2Array()
	var pasos := 10 if detalle else 4
	for k in pasos + 1:
		var g := PI * k / pasos
		arco.append(Vector2(CENTRO + 5.6 * cos(g), NAVE - 0.1 + 1.5 * sin(g)))
	o.extruir("azotea", arco, -26.6, -4.6)
	# Contrafuertes y ventanas del costado sur, y las mismas ventanas al norte.
	for f: float in [8.6, 24.4]:
		o.caja(MURO, Vector3(ANCHO - 1.3, CIMIENTO, -f - 0.45), Vector3(ANCHO - 0.4, NAVE - 1.6, -f + 0.45))
	for f: float in [6.8, 11.0]:
		_en(o, ANCHO - 1.2, 5.2, -f, AL_SUR)
		_ventana(o, 1.1, 2.0, detalle)
		_en(o, 1.2, 6.4, -f, -AL_SUR)
		_ventana(o, 1.1, 1.8, detalle)
	_en(o, ANCHO, 5.6, -CRUCERO, AL_SUR)
	_ventana(o, 1.3, 2.4, detalle)
	_libre(o)


static func _ventana(o: Obra, ancho: float, alto: float, detalle: bool) -> void:
	o.extruir("vidrio", Obra.vano(ancho, alto, 0.0, 5 if detalle else 2), -0.1, 0.03)
	if not detalle:
		return
	o.marco(GRIS, ancho, alto, 0.0, 0.18, -0.1, 0.12)
	o.caja(GRIS, Vector3(-ancho / 2.0 - 0.25, -0.18, -0.1), Vector3(ancho / 2.0 + 0.25, 0.0, 0.18))
	for k in 3:
		var x := (k - 1) * ancho * 0.27
		o.caja("herreria", Vector3(x - 0.015, 0, 0.04), Vector3(x + 0.015, alto * 0.8, 0.07))


## Columna sobre pedestal o entablamento, de `y0` a `y1`, adosada al muro.
static func _columna(o: Obra, x: float, y0: float, y1: float, radio: float, detalle: bool) -> void:
	if not detalle:
		o.caja(CREMA, Vector3(x - radio, y0, -0.05), Vector3(x + radio, y1, radio * 1.9))
		return
	var h := y1 - y0
	var c := Vector3(x, y0, radio * 0.95)
	o.tornear(CREMA, PackedVector2Array([Vector2(radio * 1.3, 0.0), Vector2(radio * 1.3, 0.12), Vector2(radio, 0.25), Vector2(radio, h * 0.4), Vector2(radio * 0.86, h - 0.3)]), c, 14)
	o.tornear(GRIS, PackedVector2Array([Vector2(radio * 0.86, h - 0.3), Vector2(radio * 1.05, h - 0.24), Vector2(radio * 1.3, h - 0.1), Vector2(radio * 1.3, h)]), c, 14)


## Portada de dos cuerpos y remate ondulado que termina en volutas.
static func _portada(o: Obra, detalle: bool) -> void:
	var onda := PackedVector2Array([Vector2(4.35, 9.0), Vector2(4.3, 9.5), Vector2(3.9, 9.95), Vector2(3.4, 10.1), Vector2(2.95, 10.35), Vector2(2.65, 10.9),
		Vector2(2.2, 11.3), Vector2(1.7, 11.4), Vector2(1.35, 11.7), Vector2(1.0, 12.2), Vector2(0.5, 12.45), Vector2(0.0, 12.5)])
	if not detalle:
		onda = PackedVector2Array([Vector2(4.35, 9.4), Vector2(2.95, 10.4), Vector2(1.35, 11.6), Vector2(0.0, 12.5)])
	var figura := _reflejar(onda)
	figura.append(Vector2(-MEDIA, 9.0))
	figura.append(Vector2(-MEDIA, 0.0))
	figura.append(Vector2(MEDIA, 0.0))
	figura.append(Vector2(MEDIA, 9.0))
	_en(o, CENTRO, 0, 0)
	o.extruir(MURO, figura, -0.6, 0.0)
	for lado: float in [-1.0, 1.0]:
		o.caja(GRIS, Vector3(minf(lado * MEDIA, lado * 1.45), CIMIENTO, -0.4), Vector3(maxf(lado * MEDIA, lado * 1.45), 0.35, 0.06))
	_cinta(o, GRIS, _reflejar(onda), 0.34, -0.7, 0.28)
	# Puerta con abanico.
	o.extruir("madera", Obra.vano(2.9, 4.5, 0.0, 8 if detalle else 3), -0.1, 0.05)
	o.marco(GRIS, 2.9, 4.5, 0.0, 0.38, -0.05, 0.2, 8 if detalle else 3)
	# Entablamento y sus resaltes sobre las columnas.
	o.caja(GRIS, Vector3(-MEDIA, 5.3, -0.05), Vector3(MEDIA, 5.5, 0.18))
	o.caja(CREMA, Vector3(-MEDIA, 5.5, -0.05), Vector3(MEDIA, 5.8, 0.12))
	o.caja(MURO, Vector3(-MEDIA, 5.8, -0.05), Vector3(MEDIA, 6.0, 0.24))
	o.caja(GRIS, Vector3(-MEDIA, 6.0, -0.05), Vector3(MEDIA, 6.15, 0.4))
	for lado: float in [-1.0, 1.0]:
		for x: float in [2.3, 3.85]:
			var c := lado * x
			o.caja(GRIS, Vector3(c - 0.42, 0, -0.05), Vector3(c + 0.42, 1.15, 0.72))
			if detalle:
				o.caja(GRIS, Vector3(c - 0.48, 1.05, -0.05), Vector3(c + 0.48, 1.2, 0.78))
				o.caja(GRIS, Vector3(c - 0.48, 0, -0.05), Vector3(c + 0.48, 0.2, 0.78))
			_columna(o, c, 1.2, 5.3, 0.3, detalle)
			o.caja(GRIS, Vector3(c - 0.4, 5.3, -0.05), Vector3(c + 0.4, 6.15, 0.68))
		_columna(o, lado * 2.3, 6.15, 9.2, 0.27, detalle)
		o.caja(GRIS, Vector3(lado * 2.3 - 0.4, 9.2, -0.05), Vector3(lado * 2.3 + 0.4, 9.45, 0.6))
		if detalle:
			# Remate bulboso sobre las columnas de afuera.
			o.tornear(GRIS, PackedVector2Array([Vector2(0.34, 6.15), Vector2(0.34, 6.4), Vector2(0.2, 6.5), Vector2(0.42, 6.85), Vector2(0.4, 7.05), Vector2(0.18, 7.25),
				Vector2(0.27, 7.5), Vector2(0.14, 7.75), Vector2(0.17, 7.9), Vector2(0.0, 8.15)]), Vector3(lado * 3.85, 0, 0.34), 12)
	# Ventana del coro, de arco apuntado.
	_en(o, CENTRO, 6.55, 0)
	o.extruir("vidrio", Obra.vano(1.25, 2.3, 0.6, 5 if detalle else 2), -0.1, 0.04)
	if detalle:
		o.marco(GRIS, 1.25, 2.3, 0.6, 0.24, -0.05, 0.16)
		o.caja(GRIS, Vector3(-0.95, -0.2, -0.05), Vector3(0.95, 0.0, 0.22))
	_en(o, CENTRO, 0, 0)
	if not detalle:
		_libre(o)
		return
	# Onda menor, entre las columnas del segundo cuerpo.
	_cinta(o, GRIS, _reflejar(PackedVector2Array([Vector2(2.3, 9.5), Vector2(1.95, 9.95), Vector2(1.6, 10.05), Vector2(1.3, 10.3), Vector2(1.1, 10.75), Vector2(0.75, 11.05), Vector2(0.55, 11.4), Vector2(0.0, 11.55)])), 0.18, -0.05, 0.14)
	# Nicho con repisa.
	_en(o, CENTRO, 9.55, 0)
	o.marco(CREMA, 0.62, 1.4, 0.0, 0.2, -0.05, 0.2)
	o.extruir(GRIS, Obra.vano(0.62, 1.4, 0.0), -0.05, 0.03)
	o.caja(CREMA, Vector3(-0.5, -0.16, -0.05), Vector3(0.5, 0.0, 0.32))
	o.tornear(CREMA, PackedVector2Array([Vector2(0.0, -0.6), Vector2(0.14, -0.45), Vector2(0.24, -0.16)]), Vector3(0, 0, 0.05), 8)
	# Volutas al pie del remate.
	for lado: float in [-1.0, 1.0]:
		var espiral := PackedVector2Array()
		for k in 19:
			var g := TAU * 1.4 * k / 18.0
			espiral.append(Vector2(lado * (3.95 + (0.5 - 0.022 * k) * cos(g)), 8.95 - (0.5 - 0.022 * k) * sin(g)))
		_en(o, CENTRO, 0, 0)
		_cinta(o, GRIS, espiral, 0.2, -0.05, 0.3)
		# Farol de pared entre las columnas.
		var p := Vector3(lado * 3.08, 3.7, 0.0)
		o.barra("herreria", p, p + Vector3(0, 0.25, 0.75), 0.05, 0.05)
		o.tornear("farol", PackedVector2Array([Vector2(0.09, -0.35), Vector2(0.17, 0.05)]), p + Vector3(0, 0.15, 0.75), 6, false)
		o.tornear("herreria", PackedVector2Array([Vector2(0.2, 0.05), Vector2(0.0, 0.25)]), p + Vector3(0, 0.15, 0.75), 6, false)
	# Hojas y rayos del abanico.
	_en(o, CENTRO, 0, 0)
	o.caja("madera", Vector3(-1.45, 2.95, 0.0), Vector3(1.45, 3.13, 0.12))
	for x: float in [-1.45, -0.75, -0.06, 0.63, 1.33]:
		o.caja("madera", Vector3(x, 0, 0.0), Vector3(x + 0.12, 2.95, 0.1))
	for k in 7:
		var r := Vector2.from_angle(PI * (k + 0.5) / 7.0)
		o.barra("madera", Vector3(r.x * 0.35, 3.1 + r.y * 0.35, 0.05), Vector3(r.x * 1.4, 3.1 + r.y * 1.32, 0.05), 0.06, 0.08)
	_libre(o)


## Cuerpo de campanas cuadrado, de medio ancho `m`: arco por cara y pilastras crema.
static func _campanario(o: Obra, c: Vector3, m: float, alto: float, campana: bool, detalle: bool) -> void:
	var claro := m * 0.8
	for cara in 4:
		o.lugar = Transform3D(Basis(Vector3.UP, cara * PI / 2.0), c) * Transform3D(Basis.IDENTITY, Vector3(0, 0, m))
		o.muro_con_vano(MURO, m * 2.0 - 0.02, alto, claro, alto * 0.72, 0.0, -0.4, 0.0)
		if not detalle:
			continue
		o.marco(GRIS, claro, alto * 0.72, 0.0, 0.15, -0.05, 0.08)
		for lado: float in [-1.0, 1.0]:
			for x: float in [0.64, 0.9]:
				o.caja(CREMA, Vector3(lado * m * x - m * 0.07, 0.25, -0.05), Vector3(lado * m * x + m * 0.07, alto - 0.3, 0.1))
				o.caja(GRIS, Vector3(lado * m * x - m * 0.09, alto - 0.3, -0.05), Vector3(lado * m * x + m * 0.09, alto - 0.1, 0.14))
				o.caja(GRIS, Vector3(lado * m * x - m * 0.09, 0.0, -0.05), Vector3(lado * m * x + m * 0.09, 0.25, 0.14))
		o.barandal(-claro / 2.0, claro / 2.0, 0.0, -0.2, 0.8, 0.2)
	_libre(o)
	if detalle and campana:
		o.tornear("bronce", PackedVector2Array([Vector2(m * 0.34, alto * 0.38), Vector2(m * 0.27, alto * 0.45), Vector2(m * 0.2, alto * 0.6), Vector2(0.0, alto * 0.66)]), c, 12)
		o.caja("madera", c + Vector3(-m + 0.35, alto * 0.65, -0.07), c + Vector3(m - 0.35, alto * 0.65 + 0.14, 0.07))


static func _torre_sur(o: Obra, detalle: bool) -> void:
	var m := TORRE_SUR / 2.0
	var c := Vector3(ANCHO - m, 0, -m)
	const BASE := 12.0
	o.caja(MURO, Vector3(ANCHO - TORRE_SUR, CIMIENTO, -TORRE_SUR), Vector3(ANCHO, BASE, 0.05))
	o.caja(GRIS, Vector3(ANCHO - TORRE_SUR, CIMIENTO, -TORRE_SUR), Vector3(ANCHO + 0.06, 0.35, 0.11))
	o.cornisa(GRIS, Rect2(ANCHO - TORRE_SUR, -TORRE_SUR, TORRE_SUR, TORRE_SUR), BASE, 0.6, 0.5)
	_campanario(o, c + Vector3(0, BASE + 0.6, 0), 1.95, 4.0, true, detalle)
	o.caja(CREMA, c + Vector3(-1.98, BASE + 4.6, -1.98), c + Vector3(1.98, BASE + 5.0, 1.98))
	o.cornisa(GRIS, Rect2(c.x - 1.95, c.z - 1.95, 3.9, 3.9), BASE + 5.0, 0.5, 0.5)
	_campanario(o, c + Vector3(0, BASE + 5.5, 0), 1.7, 3.4, false, detalle)
	o.cornisa(GRIS, Rect2(c.x - 1.7, c.z - 1.7, 3.4, 3.4), BASE + 8.9, 0.5, 0.45)
	# Techo bajo de cuatro aguas, cupulín y cruz.
	o.lugar = Transform3D(Basis.IDENTITY, c + Vector3(0, BASE + 9.4, 0))
	o.tornear(MURO, PackedVector2Array([Vector2(2.7, 0.0), Vector2(0.75, 0.75)]), Vector3.ZERO, 4, false)
	o.tornear("moldura_blanca", PackedVector2Array([Vector2(0.6, 0.7), Vector2(0.52, 1.05), Vector2(0.3, 1.3), Vector2(0.0, 1.4)]), Vector3.ZERO, 12 if detalle else 6)
	_cruz(o, "moldura_blanca", Vector3(0, 1.4, 0), 0.9)
	# Reloj al sur, en el segundo cuerpo, y óculo ciego en la base.
	o.lugar = Transform3D(Basis(Vector3.UP, AL_SUR), Vector3(c.x + 1.7, BASE + 8.0, c.z)) * Transform3D(Obra.DE_FRENTE, Vector3.ZERO)
	var lados := 20 if detalle else 8
	o.tornear("moldura_blanca", PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.62, 0.14), Vector2(0.0, 0.14)]), Vector3.ZERO, lados, false)
	if detalle:
		o.tornear(GRIS, PackedVector2Array([Vector2(0.72, 0.0), Vector2(0.72, 0.18), Vector2(0.6, 0.18), Vector2(0.6, 0.0)]), Vector3.ZERO, lados, false)
		o.lugar = Transform3D(Basis(Vector3.UP, AL_SUR), Vector3(c.x + 1.84, BASE + 8.0, c.z))
		o.barra("herreria", Vector3.ZERO, Vector3(0.28, 0.2, 0), 0.03, 0.05)
		o.barra("herreria", Vector3.ZERO, Vector3(-0.05, 0.5, 0), 0.03, 0.04)
		o.lugar = Transform3D(Basis(Vector3.UP, AL_SUR), Vector3(ANCHO, 9.0, c.z)) * Transform3D(Obra.DE_FRENTE, Vector3.ZERO)
		o.tornear(CREMA, PackedVector2Array([Vector2(0.45, 0.0), Vector2(0.45, 0.05), Vector2(0.0, 0.05)]), Vector3.ZERO, 16, false)
	_libre(o)


## Torre baja: un cuerpo cuadrado de arcos abiertos y otro octagonal.
static func _torre_norte(o: Obra, detalle: bool) -> void:
	var m := TORRE_NORTE / 2.0
	var c := Vector3(m, 0, -m)
	const BASE := 10.6
	o.caja(MURO, Vector3(0, CIMIENTO, -TORRE_NORTE), Vector3(TORRE_NORTE, BASE, 0.05))
	o.caja(GRIS, Vector3(-0.06, CIMIENTO, -TORRE_NORTE), Vector3(TORRE_NORTE, 0.35, 0.11))
	o.cornisa(GRIS, Rect2(0, -TORRE_NORTE, TORRE_NORTE, TORRE_NORTE), BASE, 0.4, 0.3)
	_campanario(o, c + Vector3(0, BASE + 0.4, 0), 1.75, 3.7, false, detalle)
	o.cornisa(GRIS, Rect2(c.x - 1.75, c.z - 1.75, 3.5, 3.5), BASE + 4.1, 0.4, 0.4)
	var a := 1.35
	var y := BASE + 4.5
	var ancho := 2.0 * a * tan(PI / 8.0)
	for cara in 8:
		o.lugar = Transform3D(Basis(Vector3.UP, cara * PI / 4.0), c + Vector3(0, y, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, a))
		if cara % 2 == 0:
			o.muro_con_vano(MURO, ancho, 2.2, 0.66, 1.65, 0.0, -0.2, 0.0)
			if detalle:
				o.marco(GRIS, 0.66, 1.65, 0.0, 0.12, -0.05, 0.07)
		else:
			o.caja(MURO, Vector3(-ancho / 2.0, 0, -0.2), Vector3(ancho / 2.0, 2.2, 0.0))
			if detalle:
				o.caja(CREMA, Vector3(-0.16, 0.2, -0.05), Vector3(0.16, 2.0, 0.07))
	o.lugar = Transform3D(Basis.IDENTITY, c + Vector3(0, y + 2.2, 0))
	o.tornear(GRIS, PackedVector2Array([Vector2(1.45, 0.0), Vector2(1.8, 0.2), Vector2(1.8, 0.35), Vector2(1.3, 0.4)]), Vector3.ZERO, 8, false)
	o.tornear(MURO, PackedVector2Array([Vector2(1.4, 0.35), Vector2(0.5, 0.95)]), Vector3.ZERO, 8, false)
	o.tornear("moldura_blanca", PackedVector2Array([Vector2(0.45, 0.9), Vector2(0.38, 1.2), Vector2(0.0, 1.45)]), Vector3.ZERO, 10 if detalle else 6)
	_cruz(o, "herreria", Vector3(0, 1.4, 0), 0.8)
	_libre(o)


static func _cupula(o: Obra, detalle: bool) -> void:
	o.lugar = Transform3D(Basis.IDENTITY, Vector3(CENTRO, NAVE + 0.6, -CRUCERO))
	const R := 3.7
	o.tornear(MURO, PackedVector2Array([Vector2(R, 0.0), Vector2(R, 1.5)]), Vector3.ZERO, 8, false)
	o.tornear(GRIS, PackedVector2Array([Vector2(R, 1.4), Vector2(R + 0.25, 1.55), Vector2(R + 0.25, 1.75), Vector2(R * 0.9, 1.8)]), Vector3.ZERO, 8, false)
	var perfil := PackedVector2Array()
	var pasos := 8 if detalle else 3
	for k in pasos + 1:
		var g := PI / 2.0 * k / pasos
		perfil.append(Vector2(R * 0.93 * cos(g), 1.7 + 2.9 * sin(g)))
	o.tornear(MURO, perfil, Vector3.ZERO, 24 if detalle else 12)
	o.tornear(CREMA, PackedVector2Array([Vector2(0.6, 4.4), Vector2(0.6, 5.5)]), Vector3.ZERO, 8, false)
	o.tornear(GRIS, PackedVector2Array([Vector2(0.75, 5.5), Vector2(0.75, 5.65), Vector2(0.4, 6.0), Vector2(0.0, 6.15)]), Vector3.ZERO, 8, false)
	_cruz(o, "herreria", Vector3(0, 6.1, 0), 0.8)
	if detalle:
		for cara in 4:
			o.lugar = Transform3D(Basis(Vector3.UP, cara * PI / 2.0), Vector3(CENTRO, NAVE + 0.7, -CRUCERO)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, R * cos(PI / 8.0)))
			o.extruir("vidrio", Obra.vano(0.8, 1.1, 0.0), -0.1, 0.03)
			o.marco(GRIS, 0.8, 1.1, 0.0, 0.12, -0.1, 0.08)
	_libre(o)


## Salones parroquiales al norte, de un piso, con remate curvo.
static func _anexo(o: Obra, detalle: bool) -> void:
	_bloque(o, -17.0, -0.1, -5.0, 13.5, 4.4, CREMA)
	_en(o, -3.1, 0, 5.05)
	var curva := PackedVector2Array([Vector2(3.0, 4.8), Vector2(2.4, 5.0), Vector2(2.0, 5.5), Vector2(1.3, 5.6), Vector2(0.8, 6.0), Vector2(0.0, 6.1)])
	var remate := _reflejar(curva)
	remate.append(Vector2(-3.0, 4.2))
	remate.append(Vector2(3.0, 4.2))
	o.extruir(CREMA, remate, -0.3, 0.0)
	_cinta(o, "zocalo_rojo", _reflejar(curva), 0.2, -0.35, 0.1)
	o.extruir("madera", Obra.vano(2.0, 3.0, 0.0), -0.1, 0.05)
	if detalle:
		o.marco(MURO, 2.0, 3.0, 0.0, 0.25, -0.05, 0.12)
	for x: float in [-7.8, -10.6, -13.4]:
		_en(o, x, 1.3, 5.0)
		_ventana(o, 1.2, 1.8, detalle)
	_libre(o)


## Tramo de reja con el murete rebajado en curva, de `x0` a `x1`.
static func _tramo(o: Obra, x0: float, x1: float, detalle: bool) -> void:
	var curva := PackedVector2Array()
	var pasos := 10 if detalle else 2
	for k in pasos + 1:
		var t := float(k) / pasos
		curva.append(Vector2(lerpf(x0, x1, t), 0.95 - 0.42 * pow(sin(PI * t), 0.7)))
	var figura := curva.duplicate()
	figura.append(Vector2(x1, CIMIENTO))
	figura.append(Vector2(x0, CIMIENTO))
	o.extruir(CREMA, figura, -0.15, 0.15)
	o.caja(GRIS, Vector3(x0, CIMIENTO, -0.19), Vector3(x1, 0.08, 0.19))
	if not detalle:
		return
	_cinta(o, MURO, curva, 0.14, -0.22, 0.22)
	for y: float in [1.15, 2.05]:
		o.caja("herreria", Vector3(x0, y, -0.02), Vector3(x1, y + 0.05, 0.02))
	var n := maxi(2, int((x1 - x0) / 0.17))
	for k in range(1, n):
		var t := float(k) / n
		var x := lerpf(x0, x1, t)
		o.tornear("herreria", PackedVector2Array([Vector2(0.014, 0.9 - 0.42 * pow(sin(PI * t), 0.7)), Vector2(0.014, 2.25), Vector2(0.0, 2.35)]), Vector3(x, 0, 0), 3, false)


static func _pilar(o: Obra, x: float, detalle: bool) -> void:
	o.caja(CREMA, Vector3(x - 0.27, CIMIENTO, -0.27), Vector3(x + 0.27, 2.35, 0.27))
	o.caja(GRIS, Vector3(x - 0.31, CIMIENTO, -0.31), Vector3(x + 0.31, 0.1, 0.31))
	if not detalle:
		return
	o.caja(CREMA, Vector3(x - 0.33, 2.35, -0.33), Vector3(x + 0.33, 2.47, 0.33))
	o.tornear("herreria", PackedVector2Array([Vector2(0.06, 2.47), Vector2(0.06, 2.6), Vector2(0.17, 2.62), Vector2(0.27, 2.98), Vector2(0.31, 3.0), Vector2(0.0, 3.2)]), Vector3(x, 0, 0), 6, false)


## Reja a lo largo de x, con pilares repartidos.
static func _reja(o: Obra, x0: float, x1: float, detalle: bool) -> void:
	var n := maxi(1, roundi((x1 - x0) / 3.0))
	for k in n + 1:
		var x := lerpf(x0, x1, float(k) / n)
		_pilar(o, x, detalle)
		if k < n:
			_tramo(o, x + 0.27, lerpf(x0, x1, float(k + 1) / n) - 0.27, detalle)


static func _atrio(o: Obra, detalle: bool) -> void:
	# Piso con la esquina en chaflán.
	o.levantar("cantera", PackedVector2Array([Vector2(ATRIO_NORTE, 0.2), Vector2(ATRIO_NORTE, -ATRIO), Vector2(ATRIO_SUR - 2.3, -ATRIO), Vector2(ATRIO_SUR, -ATRIO + 2.3), Vector2(ATRIO_SUR, 0.2)]), CIMIENTO, 0.0)
	o.caja("cantera", Vector3(ANCHO - 1.3, CIMIENTO, -REJA_FONDO), Vector3(ATRIO_SUR, 0.0, -0.2))
	_en(o, 0, 0, ATRIO)
	_reja(o, ATRIO_NORTE + 0.2, ENTRADA - 2.9, detalle)
	_reja(o, ENTRADA + 2.9, ATRIO_SUR - 2.3, detalle)
	_en(o, ATRIO_SUR, 0, 0, AL_SUR)
	_reja(o, -ATRIO + 2.3, REJA_FONDO, detalle)
	_en(o, ATRIO_NORTE, 0, 0, -AL_SUR)
	o.caja(CREMA, Vector3(5.0, CIMIENTO, -0.12), Vector3(ATRIO, 2.3, 0.12))
	_libre(o)
	_araucaria(o, Vector3(-5.6, -0.2, 8.6), detalle)
	# Jardineras frente a la portada.
	for x: float in [5.2, 14.2]:
		o.caja("piedra", Vector3(x - 1.3, 0, 4.8), Vector3(x + 1.3, 0.5, 7.0))
		o.caja("toldo_verde", Vector3(x - 1.15, 0.5, 4.95), Vector3(x + 1.15, 0.62, 6.85))
		_palma(o, Vector3(x, 0.4, 5.9), 13.5 if x < 9.0 else 14.5, detalle)


## Palma de abanico: tronco delgado y copa de hojas dobladas.
static func _palma(o: Obra, p: Vector3, alto: float, detalle: bool) -> void:
	o.tornear("poste", PackedVector2Array([Vector2(0.27, 0.0), Vector2(0.19, 1.2), Vector2(0.15, alto)]), p, 9 if detalle else 4)
	var hojas := 44 if detalle else 12
	var dedos := 7 if detalle else 2
	for k in hojas:
		var giro := k * 2.39996
		var sube := lerpf(1.2, -1.1, float(k) / hojas)
		var rumbo := Vector3(cos(giro) * cos(sube), sin(sube), sin(giro) * cos(sube))
		var lado := Vector3(-sin(giro), 0, cos(giro))
		var a := p + Vector3(0, alto, 0) + rumbo * 0.8
		if detalle:
			o.barra("toldo_verde", p + Vector3(0, alto - 0.05, 0), a, 0.05, 0.04)
		# Cada hoja es un abanico de dedos que cuelgan de la punta.
		var paso := 2.3 / dedos
		for d in dedos:
			var g := -1.15 + paso * (d + 0.5)
			var b := a + (rumbo * cos(g - paso / 2.0) + lado * sin(g - paso / 2.0)) * 0.6
			var c := a + (rumbo * cos(g + paso / 2.0) + lado * sin(g + paso / 2.0)) * 0.6
			var punta := a + (rumbo * cos(g) + lado * sin(g)) * 1.25 + Vector3(0, -0.35, 0)
			for cara: Array in [[a, b, c], [b, punta, c]]:
				o.tri("toldo_verde", cara[0], cara[1], cara[2])
				o.tri("toldo_verde", cara[0], cara[2], cara[1])


## Araucaria del atrio, la más alta de la cuadra: 28 m según el LiDAR.
static func _araucaria(o: Obra, p: Vector3, detalle: bool) -> void:
	const ALTO := 28.0
	o.tornear("madera", PackedVector2Array([Vector2(0.55, 0.0), Vector2(0.4, 3.0), Vector2(0.05, ALTO)]), p, 8 if detalle else 4)
	var pisos := 17 if detalle else 7
	var ramas := 9 if detalle else 5
	for k in pisos:
		var t := (k + 0.5) / pisos
		var y := lerpf(4.0, ALTO, t)
		var largo := lerpf(5.2, 0.5, pow(t, 1.3)) * (0.88 + 0.12 * sin(k * 2.7))
		for s in ramas:
			var g := TAU * s / ramas + k * 0.9
			var rumbo := Vector3(cos(g), 0, sin(g))
			var lado := Vector3(-rumbo.z, 0, rumbo.x) * largo * (0.24 if detalle else 0.5)
			var a := p + Vector3(0, y + 0.5, 0)
			var media := p + Vector3(0, y - largo * 0.05, 0) + rumbo * largo * 0.6
			var punta := p + Vector3(0, y - largo * 0.12, 0) + rumbo * largo
			var cuelga := Vector3(0, -largo * 0.14, 0)
			for cara: Array in [[a, media + lado + cuelga, media], [media, media + lado + cuelga, punta], [a, media, media - lado + cuelga], [media, punta, media - lado + cuelga]]:
				o.tri("toldo_verde", cara[0], cara[1], cara[2])
				o.tri("toldo_verde", cara[0], cara[2], cara[1])


## Arco de entrada con rombos, remate ondulado y cruz.
static func _entrada(o: Obra, detalle: bool) -> void:
	_en(o, ENTRADA, 0, ATRIO)
	const M := 2.65
	var onda := PackedVector2Array([Vector2(M, 4.2), Vector2(2.45, 4.75), Vector2(2.0, 4.95), Vector2(1.6, 5.35), Vector2(1.0, 5.6), Vector2(0.6, 5.95), Vector2(0.0, 6.05)])
	o.muro_con_vano(CREMA, M * 2.0, 4.0, 3.1, 3.5, 0.0, -0.35, 0.35)
	var remate := _reflejar(onda)
	remate.append(Vector2(-M, 4.0))
	remate.append(Vector2(M, 4.0))
	o.extruir(CREMA, remate, -0.3, 0.3)
	_cinta(o, MURO, _reflejar(onda), 0.26, -0.42, 0.42)
	o.marco(MURO, 2.9, 3.4, 0.0, 0.3, -0.4, 0.4, 7 if detalle else 3)
	for lado: float in [-1.0, 1.0]:
		o.caja(GRIS, Vector3(lado * 2.2 - 0.55, 3.75, -0.5), Vector3(lado * 2.2 + 0.55, 4.05, 0.5))
		o.caja(GRIS, Vector3(lado * 2.1 - 0.62, CIMIENTO, -0.42), Vector3(lado * 2.1 + 0.62, 0.0, 0.42))
	o.caja(GRIS, Vector3(-1.45, CIMIENTO, -0.42), Vector3(1.45, 0.0, 0.42))
	if not detalle:
		_libre(o)
		return
	for z: float in [-1.0, 1.0]:
		_en(o, ENTRADA, 0, ATRIO, 0.0 if z > 0.0 else PI)
		_cinta(o, GRIS, _reflejar(PackedVector2Array([Vector2(2.3, 4.35), Vector2(1.8, 4.6), Vector2(1.4, 4.95), Vector2(0.9, 5.05), Vector2(0.5, 5.4), Vector2(0.0, 5.5)])), 0.12, 0.25, 0.36)
		o.caja(MURO, Vector3(-0.42, 4.35, 0.25), Vector3(0.42, 5.3, 0.34))
		_cruz(o, "moldura_blanca", Vector3(0, 4.5, 0.36), 0.7)
		o.extruir(GRIS, PackedVector2Array([Vector2(-0.2, 3.35), Vector2(0.2, 3.35), Vector2(0.32, 4.0), Vector2(-0.32, 4.0)]), 0.3, 0.48)
		for lado: float in [-1.0, 1.0]:
			for k in 6:
				var c := Vector2(lado * 2.22, 0.6 + k * 0.55)
				o.extruir("mosaico_verde", PackedVector2Array([c + Vector2(0, -0.2), c + Vector2(0.13, 0), c + Vector2(0, 0.2), c + Vector2(-0.13, 0)]), 0.3, 0.37)
	# Las dos hojas, abiertas hacia el atrio.
	for x: float in [-1.4, 1.4]:
		_en(o, ENTRADA + x, 0, ATRIO - 0.35, AL_SUR)
		o.barandal(0.0, 1.4, 0.03, 0.0, 2.2, 0.16)
	_libre(o)


## Muro en chaflán de la esquina, con nicho, placa y cruz.
static func _esquina(o: Obra, detalle: bool) -> void:
	_en(o, ATRIO_SUR - 1.15, 0, ATRIO - 1.15, PI / 4.0)
	const M := 1.65
	var onda := PackedVector2Array([Vector2(M, 2.5), Vector2(1.2, 2.6), Vector2(0.95, 3.0), Vector2(0.7, 3.6), Vector2(0.4, 3.85), Vector2(0.0, 3.9)])
	var figura := _reflejar(onda)
	figura.append(Vector2(-M, CIMIENTO))
	figura.append(Vector2(M, CIMIENTO))
	o.extruir(CREMA, figura, -0.2, 0.2)
	o.caja(GRIS, Vector3(-M, CIMIENTO, -0.24), Vector3(M, 0.08, 0.24))
	_cruz(o, "moldura_blanca", Vector3(0, 3.95, 0), 0.8)
	if detalle:
		_cinta(o, GRIS, _reflejar(onda), 0.14, -0.26, 0.26)
		o.caja("bronce", Vector3(-0.35, 0.8, 0.15), Vector3(0.35, 1.75, 0.24))
		o.lugar = o.lugar * Transform3D(Basis.IDENTITY, Vector3(0, 2.3, 0))
		o.extruir("sombra", Obra.vano(0.7, 1.05, 0.0), 0.1, 0.21)
		o.marco(MURO, 0.7, 1.05, 0.0, 0.1, 0.1, 0.28)
		o.caja(MURO, Vector3(-0.5, -0.12, 0.1), Vector3(0.5, 0.0, 0.36))
	_libre(o)

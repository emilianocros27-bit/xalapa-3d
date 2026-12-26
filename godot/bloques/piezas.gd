extends RefCounted
## Ventanas, balcones, postes, coches y demás de un bloque, como copias de pocas
## mallas. Los datos vienen de `salida/bloques/b_i_j.piezas.f32`; ver CONTRATO.md.
##
## Cada pieza tiene dos versiones: una de pocos triángulos, siempre puesta, y otra
## con relieve, en celdas de 125 m que solo aparecen cerca de la cámara.

const Obra := preload("res://landmarks/comun.gd")

const COLUMNAS := 8
const LADO := 500.0
const CELDAS := 4
## Distancia al centro de la celda; su esquina queda a 88 m del centro.
const CERCA := 170.0

enum {VENTANA, VENTANA_ALTA, BALCON, PUERTA, CORTINA, TINACO, CORNISA, POSTE, CABLE, FAROL, BANCA, BARANDAL, COCHE, TIPOS}
## Tamaño con que se modela cada pieza. Se estira al que pide el archivo.
const MEDIDA: Array[Vector2] = [Vector2(1.6, 1.25), Vector2(1.15, 1.5), Vector2(1.15, 2.1), Vector2(1.1, 2.3),
	Vector2(2.4, 2.4), Vector2(1, 1), Vector2(1, 0.24),
	Vector2(1, 1), Vector2(1, 1), Vector2(1, 1), Vector2(1, 1), Vector2(2.5, 1), Vector2(4.2, 1)]
## En estas, el alto del archivo es lo que sube el suelo a lo largo de la pieza.
const INCLINADAS: Array[int] = [CABLE, BARANDAL, COCHE]
const CON_SOMBRA: Array[int] = [BALCON, TINACO, CORNISA, POSTE, FAROL, BANCA, COCHE]
## Metros que la pieza puede salir de su punto de apoyo.
const VUELO := {CORNISA: 8.0, POSTE: 10.0, CABLE: 52.0, FAROL: 5.0, COCHE: 3.5}
const FLOTANTES := 16  # por copia: transformación 3 x 4 y cuatro datos para el shader


## Corre en otro hilo. Devuelve grupos {tipo, celda, datos, caja}; celda -1 es
## el bloque entero.
static func leer(ruta: String) -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	if not FileAccess.file_exists(ruta):
		return salida
	var f := FileAccess.get_file_as_bytes(ruta).to_float32_array()
	var renglones := {}  # Vector2i(tipo, celda) -> inicios
	for k in range(0, f.size() - COLUMNAS + 1, COLUMNAS):
		var tipo := int(f[k + 6])
		if tipo < 0 or tipo >= TIPOS:
			continue
		var cx := clampi(int(f[k] / LADO * CELDAS), 0, CELDAS - 1)
		var cz := clampi(int(-f[k + 2] / LADO * CELDAS), 0, CELDAS - 1)
		for celda: int in [-1, cx * CELDAS + cz]:
			var clave := Vector2i(tipo, celda)
			if not renglones.has(clave):
				renglones[clave] = PackedInt32Array()
			renglones[clave].append(k)
	for clave: Vector2i in renglones:
		var inicios: PackedInt32Array = renglones[clave]
		var datos := PackedFloat32Array()
		datos.resize(inicios.size() * FLOTANTES)
		var medida := MEDIDA[clave.x]
		var caja := AABB(Vector3(f[inicios[0]], f[inicios[0] + 1], f[inicios[0] + 2]), Vector3.ZERO)
		var n := 0
		for k in inicios:
			var s := sin(f[k + 3])
			var c := cos(f[k + 3])
			var ex := f[k + 4] / medida.x
			datos[n] = c * ex
			datos[n + 2] = s
			datos[n + 3] = f[k]
			if clave.x in INCLINADAS:
				datos[n + 4] = f[k + 5] / medida.x
				datos[n + 5] = 1.0
			else:
				datos[n + 5] = f[k + 5] / medida.y
			datos[n + 7] = f[k + 1]
			datos[n + 8] = -s * ex
			datos[n + 10] = c
			datos[n + 11] = f[k + 2]
			datos[n + 12] = f[k + 7]
			datos[n + 13] = f[k + 4]
			datos[n + 14] = f[k + 5]
			datos[n + 15] = clave.x
			n += FLOTANTES
			caja = caja.expand(Vector3(f[k], f[k + 1], f[k + 2]))
		salida.append({"tipo": clave.x, "celda": clave.y, "datos": datos, "caja": caja.grow(VUELO.get(clave.x, 3.5))})
	return salida


## En el hilo principal. `mallas` viene de `mallas()`.
static func nodo(grupos: Array, mallas: Array) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "piezas"
	for g: Dictionary in grupos:
		var cerca: bool = g.celda >= 0
		var malla: Mesh = mallas[g.tipo][0 if cerca else 1]
		if not malla:
			continue
		var copias := MultiMesh.new()
		copias.transform_format = MultiMesh.TRANSFORM_3D
		copias.use_custom_data = true
		copias.mesh = malla
		copias.custom_aabb = g.caja
		copias.instance_count = g.datos.size() / FLOTANTES
		copias.buffer = g.datos
		var parte := MultiMeshInstance3D.new()
		parte.multimesh = copias
		if cerca:
			parte.visibility_range_end = CERCA
			parte.visibility_range_end_margin = 10.0
		# Un marco sale 9 cm: su sombra casi no se nota y cuesta dibujarlo otra vez.
		if not cerca or g.tipo not in CON_SOMBRA:
			parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(parte)
	return raiz


## Por tipo: [con relieve, sencilla]. Null si esa versión no hace falta.
static func mallas(materiales: Dictionary) -> Array:
	if not materiales.has("pintura_coche"):
		materiales["pintura_coche"] = _pintura()
	var salida := []
	for tipo in TIPOS:
		var par := []
		for detalle: bool in [true, false]:
			var o := Obra.new()
			_pieza(o, tipo, detalle)
			par.append(o.malla(materiales) if o.triangulos() else null)
		if not par[1] and tipo <= CORTINA:
			par[1] = _sencilla(tipo)
		salida.append(par)
	return salida


## Un solo cuadro con marco y vano dibujados: a lo lejos hay decenas de miles. Lo
## tapa la versión con relieve cuando aparece.
static func _sencilla(tipo: int) -> Mesh:
	const PIXELES := 32
	var tam := MEDIDA[tipo] + Vector2(0.26, 0.24)
	var marco := Obra.COLORES.moldura_blanca as Color
	var vano := Obra.COLORES[{PUERTA: "madera", CORTINA: "cortina"}.get(tipo, "vidrio")] as Color
	var imagen := Image.create_empty(PIXELES, PIXELES, false, Image.FORMAT_RGB8)
	imagen.fill(marco)
	var orilla := Vector2i((Vector2(0.13, 0.12) / tam * PIXELES).ceil())
	imagen.fill_rect(Rect2i(orilla, Vector2i(PIXELES, PIXELES) - 2 * orilla), vano)
	if tipo <= BALCON:
		imagen.fill_rect(Rect2i(PIXELES / 2 - 1, orilla.y, 2, PIXELES - 2 * orilla.y), Obra.COLORES.madera)
	imagen.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(imagen)
	material.roughness = 0.6
	var cuadro := QuadMesh.new()
	cuadro.size = tam
	cuadro.center_offset = Vector3(0, MEDIDA[tipo].y / 2.0, 0.015)
	cuadro.material = material
	return cuadro


static func _pieza(o: Obra, tipo: int, detalle: bool) -> void:
	var w := MEDIDA[tipo].x / 2.0
	var h := MEDIDA[tipo].y
	match tipo:
		TINACO:
			_tinaco(o, detalle)
			return
		CORNISA:
			if not detalle:
				_saliente(o, "moldura_blanca", Vector3(-w, 0, -0.05), Vector3(w, h, 0.2))
			return
		POSTE:
			_poste(o, detalle)
			return
		COCHE:
			_coche(o, detalle)
			return
		CABLE, FAROL, BANCA, BARANDAL:
			if detalle:
				_de_calle(o, tipo)
			return
	if not detalle:
		return  # `_sencilla` hace estas con una imagen
	# Marco saliente: deja el vano hundido y da sombra.
	for lado: float in [-1.0, 1.0]:
		var x := lado * (w + 0.065)
		_barra(o, "moldura_blanca", Vector3(x - 0.065, -0.3 if tipo > BALCON else 0.0, 0), Vector3(x + 0.065, h, 0.09))
	_saliente(o, "moldura_blanca", Vector3(-w - 0.13, h, 0), Vector3(w + 0.13, h + 0.14, 0.11))
	match tipo:
		VENTANA:
			_plano(o, "vidrio", -w, 0, w, h, 0.03)
			_saliente(o, "moldura_blanca", Vector3(-w - 0.2, -0.09, 0), Vector3(w + 0.2, 0, 0.16))
			for x: float in [-w + 0.025, 0.0, w - 0.025]:
				_barra(o, "herreria", Vector3(x - 0.025, 0, 0), Vector3(x + 0.025, h, 0.055))
			for y: float in [0.025, h - 0.025]:
				_canto(o, "herreria", Vector3(-w, y - 0.025, 0), Vector3(w, y + 0.025, 0.05))
		VENTANA_ALTA:
			_plano(o, "vidrio", -w, 0, w, h, 0.03)
			_saliente(o, "moldura_blanca", Vector3(-w - 0.2, -0.09, 0), Vector3(w + 0.2, 0, 0.18))
			_saliente(o, "moldura_blanca", Vector3(-w - 0.2, h + 0.14, 0), Vector3(w + 0.2, h + 0.2, 0.18))
			_hojas(o, w, h, 0.0)
			# Protección de hierro, común en planta baja y alta.
			for k in 8:
				var x := lerpf(-w, w, (k + 0.5) / 8.0)
				_barra(o, "herreria", Vector3(x - 0.008, 0, 0.09), Vector3(x + 0.008, h, 0.106))
			for y: float in [h * 0.12, h * 0.88]:
				_canto(o, "herreria", Vector3(-w, y - 0.012, 0.085), Vector3(w, y + 0.012, 0.11))
		BALCON:
			_plano(o, "vidrio", -w, 0, w, h, 0.03)
			_hojas(o, w, h, h * 0.3)
			var m := w + 0.28
			_saliente(o, "moldura_blanca", Vector3(-m, -0.16, 0), Vector3(m, 0, 0.62))
			_saliente(o, "moldura_blanca", Vector3(-w - 0.22, h + 0.14, 0), Vector3(w + 0.22, h + 0.21, 0.24))
			o.barandal(-m + 0.05, m - 0.05, 0, 0.56, 0.95, 0.16)
			for lado: float in [-1.0, 1.0]:
				o.lugar = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(lado * (m - 0.05), 0, 0.3))
				o.barandal(-0.24, 0.26, 0, 0, 0.95, 0.16)
			o.lugar = Transform3D.IDENTITY
		PUERTA:
			_saliente(o, "madera", Vector3(-w, -0.3, 0), Vector3(w, h, 0.03))
			for lado: float in [-1.0, 1.0]:
				for tablero: Vector2 in [Vector2(0.1, 0.32), Vector2(0.37, 0.62), Vector2(0.67, 0.95)]:
					_saliente(o, "madera", Vector3(lado * w * 0.5 - w * 0.36, h * tablero.x, 0.03), Vector3(lado * w * 0.5 + w * 0.36, h * tablero.y, 0.055))
				_saliente(o, "bronce", Vector3(lado * 0.07 - 0.02, h * 0.43, 0.03), Vector3(lado * 0.07 + 0.02, h * 0.47, 0.09))
			o.caja("sombra", Vector3(-0.006, -0.3, 0.03), Vector3(0.006, h, 0.034))
			_saliente(o, "piedra", Vector3(-w - 0.13, -0.4, 0), Vector3(w + 0.13, 0.03, 0.2))
		CORTINA:
			# Lámina ondulada.
			var tramos := 22
			for k in tramos:
				var y0 := lerpf(0.0, h, float(k) / tramos)
				var y1 := lerpf(0.0, h, float(k + 1) / tramos)
				var z0 := 0.02 if k % 2 else 0.045
				var z1 := 0.045 if k % 2 else 0.02
				o.cuadro("cortina", Vector3(-w, y0, z0), Vector3(w, y0, z0), Vector3(w, y1, z1), Vector3(-w, y1, z1))
			_plano(o, "cortina", -w, -0.3, w, 0.0, 0.02)
			_barra(o, "herreria", Vector3(-w, 0.0, 0), Vector3(w, 0.08, 0.07))
			_barra(o, "herreria", Vector3(-0.09, 0.12, 0), Vector3(0.09, 0.2, 0.08))


static func _plano(o: Obra, material: String, x0: float, y0: float, x1: float, y1: float, z: float) -> void:
	o.cuadro(material, Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z))


## Cajas pegadas al muro, sin las caras que no se ven. Barra: frente y costados.
static func _barra(o: Obra, material: String, a: Vector3, b: Vector3) -> void:
	_plano(o, material, a.x, a.y, b.x, b.y, b.z)
	o.cuadro(material, Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z))
	o.cuadro(material, Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z))


## Canto: frente, arriba y abajo.
static func _canto(o: Obra, material: String, a: Vector3, b: Vector3) -> void:
	_plano(o, material, a.x, a.y, b.x, b.y, b.z)
	o.cuadro(material, Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z))
	o.cuadro(material, Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z))


static func _saliente(o: Obra, material: String, a: Vector3, b: Vector3) -> void:
	_canto(o, material, a, b)
	o.cuadro(material, Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z))
	o.cuadro(material, Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z))


## Dos hojas de madera con vidrio; `tablero`: alto de la parte ciega de abajo.
static func _hojas(o: Obra, w: float, h: float, tablero: float) -> void:
	for x: float in [-w + 0.035, -0.036, 0.036, w - 0.035]:
		_barra(o, "madera", Vector3(x - 0.035, 0, 0), Vector3(x + 0.035, h, 0.06))
	for y: float in [0.04, h * 0.68, h - 0.04]:
		_canto(o, "madera", Vector3(-w, y - 0.035, 0), Vector3(w, y + 0.035, 0.055))
	if tablero > 0.0:
		_canto(o, "madera", Vector3(-w, 0, 0), Vector3(w, tablero, 0.045))


static func _tinaco(o: Obra, detalle: bool) -> void:
	o.caja("cortina", Vector3(-0.6, 0, -0.6), Vector3(0.6, 0.7, 0.6))
	if not detalle:
		o.tornear("tinaco", PackedVector2Array([Vector2(0.55, 0.7), Vector2(0.55, 1.8), Vector2(0.0, 2.0)]), Vector3.ZERO, 6)
		return
	o.tornear("tinaco", PackedVector2Array([Vector2(0.555, 0.7), Vector2(0.58, 0.85), Vector2(0.56, 0.9), Vector2(0.58, 1.25), Vector2(0.56, 1.3),
		Vector2(0.58, 1.7), Vector2(0.45, 1.93), Vector2(0.2, 2.02), Vector2(0.2, 2.1), Vector2(0.0, 2.12)]), Vector3.ZERO, 14)
	o.tornear("cortina", PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.02, 1.1)]), Vector3(0.64, 0, 0), 5)


## Un color por coche, según el azar de la pieza.
static func _pintura() -> ShaderMaterial:
	var s := Shader.new()
	s.code = """shader_type spatial;
varying flat vec3 tinte;
const vec3 COLORES[8] = {vec3(0.62, 0.62, 0.60), vec3(0.62, 0.62, 0.60), vec3(0.30, 0.31, 0.32), vec3(0.09, 0.095, 0.10),
	vec3(0.015, 0.015, 0.017), vec3(0.27, 0.018, 0.015), vec3(0.025, 0.06, 0.17), vec3(0.20, 0.17, 0.12)};
void vertex() { tinte = COLORES[int(INSTANCE_CUSTOM.x * 7.999)]; }
void fragment() { ALBEDO = tinte; ROUGHNESS = 0.32; SPECULAR = 0.6; }
"""
	var m := ShaderMaterial.new()
	m.shader = s
	return m


## Poste de concreto con cruceta y luminaria. La luminaria mira a +Z.
static func _poste(o: Obra, detalle: bool) -> void:
	if not detalle:
		o.tornear("poste", PackedVector2Array([Vector2(0.08, -0.3), Vector2(0.06, 8.9)]), Vector3.ZERO, 3)
		return
	o.tornear("poste", PackedVector2Array([Vector2(0.15, -0.5), Vector2(0.09, 9.0), Vector2(0.0, 9.02)]), Vector3.ZERO, 8)
	o.caja("poste", Vector3(-0.06, 8.55, -1.0), Vector3(0.06, 8.67, 1.0))
	for z: float in [-0.9, 0.0, 0.9]:
		o.tornear("cupula_roja", PackedVector2Array([Vector2(0.05, 8.67), Vector2(0.03, 8.8), Vector2(0.0, 8.82)]), Vector3(0.1 if z == 0.0 else 0.0, 0, z), 5)
	o.caja("herreria", Vector3(-0.025, 7.2, 0.08), Vector3(0.025, 7.25, 1.7))
	o.caja("herreria", Vector3(-0.12, 7.14, 1.5), Vector3(0.12, 7.27, 2.15))
	o.caja("farol", Vector3(-0.09, 7.12, 1.6), Vector3(0.09, 7.14, 2.1))


static func _coche(o: Obra, detalle: bool) -> void:
	if not detalle:
		o.caja("pintura_coche", Vector3(-2.0, 0.3, -0.78), Vector3(2.0, 0.82, 0.78))
		o.caja("vidrio", Vector3(-1.25, 0.82, -0.62), Vector3(0.7, 1.36, 0.62))
		return
	# Costado: defensas, cofre, parabrisas y cajuela. El frente mira a +X.
	var carroceria := PackedVector2Array([Vector2(-2.08, 0.3), Vector2(2.05, 0.28), Vector2(2.1, 0.55), Vector2(2.0, 0.74),
		Vector2(1.0, 0.92), Vector2(-1.7, 0.95), Vector2(-2.05, 0.88)])
	o.extruir("pintura_coche", carroceria, -0.84, 0.84)
	var cabina := PackedVector2Array([Vector2(1.0, 0.9), Vector2(0.28, 1.4), Vector2(-1.05, 1.42), Vector2(-1.72, 0.93)])
	o.extruir("vidrio", cabina, -0.7, 0.7)
	o.extruir("pintura_coche", PackedVector2Array([Vector2(0.34, 1.38), Vector2(0.2, 1.45), Vector2(-1.0, 1.47), Vector2(-1.14, 1.38)]), -0.71, 0.71)
	for lado: float in [-1.0, 1.0]:
		var z := lado * 0.705
		for x: float in [-1.12, -0.32]:
			o.caja("pintura_coche", Vector3(x - 0.04, 0.92, z - 0.012), Vector3(x + 0.04, 1.4, z + 0.012))
		for x: float in [-1.3, 1.3]:
			o.lugar = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 0.31, lado * 0.76))
			o.tornear("llanta", PackedVector2Array([Vector2(0.0, -0.1), Vector2(0.31, -0.1), Vector2(0.31, 0.1), Vector2(0.0, 0.1)]), Vector3.ZERO, 12, false)
			o.tornear("cortina", PackedVector2Array([Vector2(0.0, -0.105), Vector2(0.19, -0.105), Vector2(0.19, 0.105), Vector2(0.0, 0.105)]), Vector3.ZERO, 8, false)
			o.lugar = Transform3D.IDENTITY
		o.caja("farol", Vector3(1.98, 0.58, lado * 0.62 - 0.16), Vector3(2.09, 0.7, lado * 0.62 + 0.16))
		o.caja("tela_roja", Vector3(-2.09, 0.66, lado * 0.66 - 0.13), Vector3(-2.0, 0.82, lado * 0.66 + 0.13))
	o.caja("llanta", Vector3(-2.12, 0.3, -0.8), Vector3(2.12, 0.42, 0.8))


static func _de_calle(o: Obra, tipo: int) -> void:
	match tipo:
		CABLE:
			# Tres líneas arriba y el haz de telefonía abajo. Cuelgan a la mitad.
			for hilo: Vector3 in [Vector3(-0.9, 8.82, 0.012), Vector3(0.0, 8.82, 0.012), Vector3(0.9, 8.82, 0.012), Vector3(0.16, 6.6, 0.03)]:
				var tramos := 8
				for k in tramos:
					var x0 := float(k) / tramos
					var x1 := float(k + 1) / tramos
					var a := Vector3(x0, hilo.y - 2.4 * x0 * (1.0 - x0), hilo.x)
					var b := Vector3(x1, hilo.y - 2.4 * x1 * (1.0 - x1), hilo.x)
					var g := hilo.z
					var orilla: Array[Vector3] = [Vector3(0, g, 0), Vector3(0, -g, g), Vector3(0, -g, -g)]
					for e in 3:
						o.cuadro("cable", a + orilla[e], a + orilla[(e + 1) % 3], b + orilla[(e + 1) % 3], b + orilla[e])
		FAROL:
			o.tornear("herreria", PackedVector2Array([Vector2(0.2, -0.2), Vector2(0.2, 0.12), Vector2(0.12, 0.3), Vector2(0.07, 0.7),
				Vector2(0.045, 0.8), Vector2(0.04, 3.0), Vector2(0.11, 3.08), Vector2(0.11, 3.14)]), Vector3.ZERO, 8)
			o.tornear("farol", PackedVector2Array([Vector2(0.1, 3.14), Vector2(0.21, 3.3), Vector2(0.21, 3.42), Vector2(0.13, 3.56), Vector2(0.0, 3.6)]), Vector3.ZERO, 10)
		BANCA:
			for k in 4:
				o.caja("toldo_verde", Vector3(-0.8, 0.43, -0.2 + k * 0.12), Vector3(0.8, 0.46, -0.11 + k * 0.12))
			for k in 3:
				o.caja("toldo_verde", Vector3(-0.8, 0.56 + k * 0.13, -0.29 - k * 0.02), Vector3(0.8, 0.65 + k * 0.13, -0.26 - k * 0.02))
			for x: float in [-0.72, 0.72]:
				o.caja("toldo_verde", Vector3(x - 0.03, -0.1, -0.3), Vector3(x + 0.03, 0.95, -0.24))
				o.caja("toldo_verde", Vector3(x - 0.03, -0.1, 0.2), Vector3(x + 0.03, 0.66, 0.25))
				o.caja("toldo_verde", Vector3(x - 0.03, 0.62, -0.26), Vector3(x + 0.03, 0.67, 0.25))
		BARANDAL:
			for y: float in [0.35, 0.68, 1.0]:
				o.caja("moldura_blanca", Vector3(0, y - 0.025, -0.025), Vector3(2.5, y + 0.025, 0.025))
			for x: float in [0.0, 1.25]:
				o.caja("moldura_blanca", Vector3(x - 0.035, -0.3, -0.035), Vector3(x + 0.035, 1.02, 0.035))

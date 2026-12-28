extends RefCounted
## Piezas para construir lugares icónicos con código: cajas, molduras, arcos y
## cuerpos torneados. Junta todo en una malla con una superficie por material.
##
## Ejes locales del edificio: x a lo largo de la fachada, y arriba, z hacia quien
## la mira de frente. `lugar` coloca y gira lo que se agregue después.

## Color de respaldo por material. El shader con ese nombre lo sustituye.
const COLORES := {
	"muro_crema": Color("c2a25f"), "moldura_blanca": Color("c4c0b5"), "zocalo_rojo": Color("431815"),
	"cupula_roja": Color("5c241b"), "vidrio": Color("14191c"), "madera": Color("2c1a11"),
	"piedra": Color("3a3835"), "bronce": Color("4a3b22"), "herreria": Color("141416"), "sombra": Color("0d0b0a"),
	"muro_verde": Color("7d8267"), "toldo_verde": Color("0c4a3a"), "toldo_pizarra": Color("33363f"), "tela_roja": Color("7a1512"), "azotea": Color("5b5650"), "cantera": Color("8a8176"), "placa_concreto": Color("8f8d86"), "muro_durazno": Color("c49c7c"), "mosaico_verde": Color("2f8069"), "muro_naranja": Color("ab5a30"), "muro_ambar": Color("b58c60"), "moldura_ladrillo": Color("96584e"), "muro_arena": Color("bfaa95"), "moldura_canela": Color("6b4a3a"), "muro_cal": Color("c9c6bd"), "laja": Color("55544f"), "muro_mostaza": Color("bd8a2c"), "muro_guinda": Color("5a2233"), "muro_perla": Color("9a9a96"), "muro_limon": Color("7a9e24"), "moldura_morada": Color("4f3f6e"), "muro_almagre": Color("6b3529"), "azulejo_azul": Color("2c4f86"), "moldura_perla": Color("a09e9e"), "moldura_gris": Color("7f8086"),
	"marmol": Color("b5a78f"), "muro_coral": Color("b5635e"), "muro_carmin": Color("963f3b"), "hoja_maceta": Color("2f4a1e"), "laton": Color("8a6d35"), "hierro_verde": Color("26352f"), "tablero_verde": Color("56807a"), "caoba": Color("54290f"),
	"cortina": Color("82868a"), "tinaco": Color("1b1b1d"),
	"poste": Color("77746c"), "cable": Color("0c0c0d"), "farol": Color("ddd6bd"), "llanta": Color("101011"),
}
## La teja es material de la ciudad, por eso no va en COLORES. Respaldo sin él:
const TEJA := Color("74483a")
const RUGOSIDAD := {"vidrio": 0.15, "bronce": 0.45, "marmol": 0.3, "laton": 0.35, "herreria": 0.55}

## Para tornear sobre un muro: el eje del cuerpo apunta hacia quien mira.
const DE_FRENTE := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)

var lugar := Transform3D.IDENTITY
var _puntos := {}
var _normales := {}


## Triángulo antihorario visto desde afuera.
func tri(material: String, a: Vector3, b: Vector3, c: Vector3, normales: Array[Vector3] = []) -> void:
	if not _puntos.has(material):
		_puntos[material] = PackedVector3Array()
		_normales[material] = PackedVector3Array()
	var cara := (b - a).cross(c - a)
	if cara.length_squared() < 1e-10:
		return
	var plana := cara.normalized()
	var n: Array[Vector3] = [plana, plana, plana]
	if normales:
		n = normales
	# Godot dibuja las caras en sentido horario.
	_puntos[material].append_array([lugar * a, lugar * c, lugar * b])
	_normales[material].append_array([lugar.basis * n[0], lugar.basis * n[2], lugar.basis * n[1]])


func cuadro(material: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tri(material, a, b, c)
	tri(material, a, c, d)


func caja(material: String, desde: Vector3, hasta: Vector3) -> void:
	extruir(material, rectangulo(desde.x, desde.y, hasta.x, hasta.y), desde.z, hasta.z)


## Figura en el plano xy, con grosor de z0 a z1.
func extruir(material: String, figura: PackedVector2Array, z0: float, z1: float) -> void:
	var f := _antihoraria(figura)
	var t := Geometry2D.triangulate_polygon(f)
	for k in range(0, t.size(), 3):
		var a := f[t[k]]
		var b := f[t[k + 1]]
		var c := f[t[k + 2]]
		if (b - a).cross(c - a) < 0.0:
			var x := b
			b = c
			c = x
		tri(material, Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(c.x, c.y, z1))
		tri(material, Vector3(a.x, a.y, z0), Vector3(c.x, c.y, z0), Vector3(b.x, b.y, z0))
	for k in f.size():
		var a := f[k]
		var b := f[(k + 1) % f.size()]
		cuadro(material, Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1))


## Planta en (x, -z), es decir vista desde arriba con el fondo hacia arriba.
func levantar(material: String, planta: PackedVector2Array, y0: float, y1: float) -> void:
	var antes := lugar
	lugar = lugar * Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
	extruir(material, planta, y0, y1)
	lugar = antes


## Cuerpo de revolución. `perfil`: (radio, altura), de abajo hacia arriba.
func tornear(material: String, perfil: PackedVector2Array, centro: Vector3, lados: int, liso := true) -> void:
	for k in perfil.size() - 1:
		var p := perfil[k]
		var q := perfil[k + 1]
		var pendiente := Vector2(q.y - p.y, p.x - q.x).normalized()
		for s in lados:
			var u := _rumbo(s, lados)
			var v := _rumbo(s + 1, lados)
			var a := centro + Vector3(u.x * p.x, p.y, u.y * p.x)
			var b := centro + Vector3(v.x * p.x, p.y, v.y * p.x)
			var c := centro + Vector3(v.x * q.x, q.y, v.y * q.x)
			var d := centro + Vector3(u.x * q.x, q.y, u.y * q.x)
			if not liso:
				cuadro(material, a, d, c, b)
				continue
			var nu := Vector3(u.x * pendiente.x, pendiente.y, u.y * pendiente.x)
			var nv := Vector3(v.x * pendiente.x, pendiente.y, v.y * pendiente.x)
			tri(material, a, d, c, [nu, nu, nv])
			tri(material, a, c, b, [nu, nv, nv])


static func _rumbo(s: int, lados: int) -> Vector2:
	return Vector2.from_angle(TAU * (s + 0.5) / lados)


static func rectangulo(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


## Contorno de un vano centrado en x = 0 con base en y = 0. `apuntado`: 0 da medio
## punto; 1, arco gótico equilátero.
static func vano(ancho: float, alto: float, apuntado: float, pasos := 5) -> PackedVector2Array:
	var m := ancho / 2.0
	var radio := m * (1.0 + apuntado)
	var flecha := sqrt(radio * radio - (radio - m) * (radio - m))
	var y := alto - flecha
	var limite := acos((radio - m) / radio)
	var salida := PackedVector2Array([Vector2(-m, 0), Vector2(m, 0)])
	for k in pasos + 1:
		var g := limite * k / pasos
		salida.append(Vector2(m - radio + radio * cos(g), y + radio * sin(g)))
	for k in range(pasos - 1, -1, -1):
		var g := limite * k / pasos
		salida.append(Vector2(radio - m - radio * cos(g), y + radio * sin(g)))
	return salida


## Marco de ese vano: sigue el arco y deja libre la base.
func marco(material: String, ancho: float, alto: float, apuntado: float, grueso: float, z0: float, z1: float, pasos := 5) -> void:
	var afuera := vano(ancho + 2.0 * grueso, alto + grueso, apuntado, pasos)
	var adentro := vano(ancho, alto, apuntado, pasos)
	var figura := afuera.slice(1)
	figura.append(afuera[0])
	figura.append(adentro[0])
	var interior := adentro.slice(1)
	interior.reverse()
	figura.append_array(interior)
	extruir(material, figura, z0, z1)


## Muro de `ancho` por `alto` con un vano centrado que llega al piso.
func muro_con_vano(material: String, ancho: float, alto: float, vano_ancho: float, vano_alto: float, apuntado: float, z0: float, z1: float) -> void:
	var hueco := vano(vano_ancho, vano_alto, apuntado)
	var figura := PackedVector2Array([Vector2(vano_ancho / 2.0, 0), Vector2(ancho / 2.0, 0), Vector2(ancho / 2.0, alto),
		Vector2(-ancho / 2.0, alto), Vector2(-ancho / 2.0, 0), Vector2(-vano_ancho / 2.0, 0)])
	var arco := hueco.slice(2)
	arco.reverse()
	figura.append_array(arco)
	extruir(material, figura, z0, z1)


## Cornisa de escalones alrededor de un rectángulo de planta (x0, z0, x1, z1).
func cornisa(material: String, planta: Rect2, y: float, alto: float, vuelo: float, escalones := 3) -> void:
	for k in escalones:
		var r := planta.grow(vuelo * (k + 1) / escalones)
		caja(material, Vector3(r.position.x, y + alto * k / escalones, r.position.y),
			Vector3(r.end.x, y + alto * (k + 1) / escalones, r.end.y))


## Balaustrada de piedra a lo largo de x, con el pie en `y` y centrada en `z`.
func balaustrada(material: String, x0: float, x1: float, y: float, z: float, alto := 0.95, separacion := 0.55) -> void:
	caja(material, Vector3(x0, y, z - 0.14), Vector3(x1, y + 0.14, z + 0.14))
	caja(material, Vector3(x0, y + alto - 0.14, z - 0.16), Vector3(x1, y + alto, z + 0.16))
	var n := int((x1 - x0) / separacion)
	var h := alto - 0.28
	for k in n:
		var x := lerpf(x0, x1, (k + 0.5) / n)
		tornear(material, PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.1, h * 0.35), Vector2(0.045, h * 0.7), Vector2(0.07, h)]),
			Vector3(x, y + 0.14, z), 5)


## Barandal de hierro a lo largo de x.
func barandal(x0: float, x1: float, y: float, z: float, alto := 1.0, separacion := 0.21) -> void:
	caja("herreria", Vector3(x0, y + alto - 0.05, z - 0.03), Vector3(x1, y + alto, z + 0.03))
	caja("herreria", Vector3(x0, y + 0.1, z - 0.015), Vector3(x1, y + 0.13, z + 0.015))
	var n := maxi(1, int((x1 - x0) / separacion))
	for k in n + 1:
		var x := lerpf(x0, x1, float(k) / n)
		tornear("herreria", PackedVector2Array([Vector2(0.016, y), Vector2(0.016, y + alto - 0.05)]), Vector3(x, 0, z), 3, false)


## Barra de sección rectangular entre dos puntos, apoyada sobre esa línea.
func barra(material: String, a: Vector3, b: Vector3, ancho: float, alto: float) -> void:
	var antes := lugar
	var eje := (b - a).normalized()
	var lado := (eje.cross(Vector3.UP) if absf(eje.y) < 0.999 else Vector3.RIGHT).normalized()
	lugar = antes * Transform3D(Basis(eje, lado.cross(eje), lado), a)
	caja(material, Vector3(0, 0, -ancho / 2.0), Vector3(a.distance_to(b), alto, ancho / 2.0))
	lugar = antes


## Tubo a lo largo de `camino`, con un radio por punto.
func tubo(material: String, camino: PackedVector3Array, radios: PackedFloat32Array, lados: int) -> void:
	var anillos := []
	for k in camino.size():
		var t := (camino[mini(k + 1, camino.size() - 1)] - camino[maxi(k - 1, 0)]).normalized()
		var s := (t.cross(Vector3.UP) if absf(t.y) < 0.999 else Vector3.RIGHT).normalized()
		anillos.append([s, s.cross(t)])
	for k in camino.size() - 1:
		for l in lados:
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			for e: Vector2i in [Vector2i(k, l), Vector2i(k, l + 1), Vector2i(k + 1, l + 1), Vector2i(k + 1, l)]:
				var g := TAU * e.y / lados
				var afuera: Vector3 = anillos[e.x][0] * cos(g) + anillos[e.x][1] * sin(g)
				n.append(afuera)
				p.append(camino[e.x] + afuera * radios[e.x])
			if (p[1] - p[0]).cross(p[2] - p[0]).dot(n[0]) > 0.0:
				tri(material, p[0], p[1], p[2], [n[0], n[1], n[2]])
				tri(material, p[0], p[2], p[3], [n[0], n[2], n[3]])
			else:
				tri(material, p[0], p[2], p[1], [n[0], n[2], n[1]])
				tri(material, p[0], p[3], p[2], [n[0], n[3], n[2]])


## Letras de bulto centradas en `centro`, de cara a quien mira.
func letrero(material: String, texto: String, centro: Vector3, alto: float, grueso := 0.05) -> void:
	var letras := TextMesh.new()
	letras.text = texto
	letras.font_size = 32
	letras.pixel_size = alto / 23.0
	letras.depth = grueso
	letras.curve_step = 3.0
	var arreglos := letras.get_mesh_arrays()
	var v: PackedVector3Array = arreglos[Mesh.ARRAY_VERTEX]
	var i: PackedInt32Array = arreglos[Mesh.ARRAY_INDEX]
	for k in range(0, i.size(), 3):
		tri(material, centro + v[i[k]], centro + v[i[k + 2]], centro + v[i[k + 1]])


## Copa de remate, con el pie en `p`.
func copa(material: String, p: Vector3, alto := 1.0) -> void:
	tornear(material, PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.2, 0.12), Vector2(0.08, 0.22), Vector2(0.24, 0.6), Vector2(0.17, 0.72), Vector2(0.0, 1.0)]
		.map(func(v: Vector2) -> Vector2: return v * alto)), p, 6)


## Casas sencillas: muros, azotea y ventanas donde ninguna otra estorba. Cada una es
## [material, base, altura, planta (x, fondo, x, fondo…)]. `tope` recibe un punto
## (x, fondo) y da la altura desde la que ahí puede haber ventanas.
func casas(lista: Array[Array], detalle: bool, tope: Callable) -> void:
	var plantas: Array[PackedVector2Array] = []
	for casa in lista:
		var planta := PackedVector2Array()
		for k in range(0, casa[3].size(), 2):
			planta.append(Vector2(casa[3][k], casa[3][k + 1]))
		plantas.append(planta)
	for i in lista.size():
		var casa := lista[i]
		var planta := plantas[i]
		var base: float = casa[1]
		var alto: float = casa[2]
		lugar = Transform3D.IDENTITY
		levantar(casa[0], planta, base - 2.0, alto)
		for dentro in Geometry2D.offset_polygon(planta, -0.22):
			levantar("azotea" if i % 3 else "teja", dentro, alto - 0.1, alto + 0.03)
		if detalle and i % 2 == 0:
			var c := Vector2.ZERO
			for p in planta:
				c += p / planta.size()
			tornear("tinaco", PackedVector2Array([Vector2(0.5, 0.0), Vector2(0.55, 1.0), Vector2(0.25, 1.3), Vector2(0.0, 1.35)]), Vector3(c.x, alto + 0.03, -c.y), 10)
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
			lugar = Transform3D(Basis(Vector3(rumbo.x, 0, -rumbo.y), Vector3.UP, Vector3(afuera.x, 0, -afuera.y)), Vector3(a.x, 0, -a.y))
			var n := maxi(1, int(largo / 3.4))
			for q in n:
				var x := (q + 0.5) * largo / n
				var punto := a + rumbo * x + afuera * 0.8
				var desde := maxf(base + 0.6, tope.call(punto))
				for j in lista.size():
					if j != i and Geometry2D.is_point_in_polygon(punto, plantas[j]):
						desde = maxf(desde, float(lista[j][2]) + 0.4)
				var y := alto - 2.3
				while y > desde:
					var claro := 0.55 if (i + q) % 2 else 0.7
					if detalle:
						caja("moldura_blanca", Vector3(x - claro - 0.1, y - 0.12, -0.02), Vector3(x + claro + 0.1, y, 0.12))
						caja("herreria", Vector3(x - 0.025, y, 0.0), Vector3(x + 0.025, y + 1.3, 0.05))
						cuadro("moldura_blanca", Vector3(x - claro - 0.09, y, 0.015), Vector3(x + claro + 0.09, y, 0.015), Vector3(x + claro + 0.09, y + 1.39, 0.015), Vector3(x - claro - 0.09, y + 1.39, 0.015))
					cuadro("vidrio", Vector3(x - claro, y, 0.03), Vector3(x + claro, y, 0.03), Vector3(x + claro, y + 1.3, 0.03), Vector3(x - claro, y + 1.3, 0.03))
					y -= 2.9
	lugar = Transform3D.IDENTITY


## Crea la malla. Usa `materiales` por nombre y color liso en lo que falte.
func malla(materiales: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	for nombre: String in _puntos:
		var arreglos := []
		arreglos.resize(Mesh.ARRAY_MAX)
		arreglos[Mesh.ARRAY_VERTEX] = _puntos[nombre]
		arreglos[Mesh.ARRAY_NORMAL] = _normales[nombre]
		if nombre == "teja":
			arreglos[Mesh.ARRAY_TEX_UV] = _canales(_puntos[nombre])
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
		if not materiales.has(nombre):
			var liso := StandardMaterial3D.new()
			liso.resource_name = nombre
			liso.albedo_color = TEJA if nombre == "teja" else COLORES[nombre]
			liso.roughness = RUGOSIDAD.get(nombre, 0.9)
			materiales[nombre] = liso
		m.surface_set_material(m.get_surface_count() - 1, materiales[nombre])
	return m


## UV de la teja en metros: a lo largo del alero y pendiente arriba.
static func _canales(puntos: PackedVector3Array) -> PackedVector2Array:
	var salida := PackedVector2Array()
	for k in range(0, puntos.size(), 3):
		var n := (puntos[k + 2] - puntos[k]).cross(puntos[k + 1] - puntos[k]).normalized()
		var alero := (Vector3.UP.cross(n) if absf(n.y) < 0.999 else Vector3.RIGHT).normalized()
		var subida := n.cross(alero)
		for q in 3:
			salida.append(Vector2(puntos[k + q].dot(alero), puntos[k + q].dot(subida)))
	return salida


func triangulos() -> int:
	var n := 0
	for p: PackedVector3Array in _puntos.values():
		n += p.size() / 3
	return n


static func _antihoraria(f: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(f):
		var g := f.duplicate()
		g.reverse()
		return g
	return f

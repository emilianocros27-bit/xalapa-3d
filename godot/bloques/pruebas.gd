extends SceneTree
## Pruebas sin datos reales, con una ciudad de 6 x 1 bloques inventada:
##   godot --headless --path godot -s res://bloques/pruebas.gd

const Cargador := preload("res://bloques/cargador.gd")
const Piezas := preload("res://bloques/piezas.gd")
const CARPETA := "user://prueba_bloques"
const ANCHO := 6

var _malas := 0


func _initialize() -> void:
	_correr()


func _correr() -> void:
	for capa in ["bloques", "lejos"]:
		_crear_capa(capa)
	var asfalto := StandardMaterial3D.new()
	var cargador := Cargador.new()
	cargador.salida = ProjectSettings.globalize_path(CARPETA)
	cargador.materiales = {"asfalto": asfalto}
	var camara := Camera3D.new()
	root.add_child(camara)
	root.add_child(cargador)
	camara.make_current()

	camara.position = Vector3(250, 50, -250)
	await _esperar(cargador)
	_comparar("detalle junto a la cámara", _visibles(cargador, "b_"), ["b_0_0", "b_1_0"])
	_comparar("lejos sin repetir", _visibles(cargador, "lejos_"), ["lejos_b_2_0", "lejos_b_3_0", "lejos_b_4_0"])
	var bloque: Node3D = cargador.get_node("b_1_0")
	_comparar("posición", bloque.position, Vector3(500, 0, 0))
	var malla: MeshInstance3D = bloque.find_children("*", "MeshInstance3D", true, false)[0]
	_comparar("material sustituido", malla.mesh.surface_get_material(0) == asfalto, true)
	_comparar("con colisión", bloque.get_node("Colision").get_child_count(), 1)
	_comparar("archivo dañado se reporta", cargador.progreso().fallidos, 1)

	camara.position.x = 1750
	await _esperar(cargador)
	# b_1_0 queda a 2 bloques: sigue puesto por el margen que evita recargas.
	_comparar("detalle con margen", _visibles(cargador, "b_"), ["b_1_0", "b_2_0", "b_3_0", "b_4_0"])
	_comparar("lejos donde se quitó", _visibles(cargador, "lejos_"), ["lejos_b_0_0"])

	camara.position.x = 2250
	await _esperar(cargador)
	_comparar("quita lo que sale del margen", _visibles(cargador, "b_"), ["b_2_0", "b_3_0", "b_4_0"])
	_comparar("lejos vuelve a verse", _visibles(cargador, "lejos_"), ["lejos_b_0_0", "lejos_b_1_0"])

	_probar_piezas()
	cargador.free()
	print("FALLARON %d" % _malas if _malas else "Todo bien")
	quit(1 if _malas else 0)


func _probar_piezas() -> void:
	var ruta := CARPETA.path_join("p.piezas.f32")
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	# Ventana al doble de ancho, coche en subida hacia el norte y un tipo que no existe.
	f.store_buffer(PackedFloat32Array([10, 2, -20, 0, 3.2, 1.25, Piezas.VENTANA, 0.5,
		300, 5, -400, PI / 2.0, 4.2, 1, Piezas.COCHE, 0.25, 0, 0, 0, 0, 1, 1, 99, 0]).to_byte_array())
	f.close()
	var grupos := Piezas.leer(ruta)
	_comparar("piezas: cerca y lejos por tipo", grupos.size(), 4)
	for g in grupos:
		var d: PackedFloat32Array = g.datos
		var t := Transform3D(Vector3(d[0], d[4], d[8]), Vector3(d[1], d[5], d[9]), Vector3(d[2], d[6], d[10]), Vector3(d[3], d[7], d[11]))
		if g.tipo == Piezas.VENTANA:
			_comparar("ventana estirada", (t * Vector3(0.8, 1.25, 0)).is_equal_approx(Vector3(11.6, 3.25, -20)), true)
		else:
			_comparar("coche inclinado", (t * Vector3(2.1, 0, 0)).is_equal_approx(Vector3(300, 5.5, -402.1)), true)
			_comparar("coche sin aplastar", t.basis.y, Vector3.UP)
	var mallas := Piezas.mallas({})
	for tipo in Piezas.TIPOS:
		var n: int = mallas[tipo][0].get_faces().size() / 3 if mallas[tipo][0] else 0
		_comparar("pieza %d de hasta 600 triángulos (%d)" % [tipo, n], n <= 600, true)


func _esperar(cargador: Node) -> void:
	for n in 400:
		await process_frame
		OS.delay_msec(2)
		if n > 5 and cargador._tareas.is_empty() and cargador._terminados.is_empty() and n > 60:
			return


func _visibles(cargador: Node, prefijo: String) -> Array:
	var nombres := []
	for hijo in cargador.get_children():
		if hijo.visible and not hijo.is_queued_for_deletion() and hijo.name.begins_with(prefijo):
			nombres.append(String(hijo.name))
	nombres.sort()
	return nombres


func _comparar(que: String, obtenido: Variant, esperado: Variant) -> void:
	var bien: bool = obtenido == esperado
	print("%s %s%s" % ["ok   " if bien else "FALLA", que, "" if bien else ": %s, esperaba %s" % [obtenido, esperado]])
	if not bien:
		_malas += 1


func _crear_capa(capa: String) -> void:
	var carpeta := CARPETA.path_join(capa)
	DirAccess.make_dir_recursive_absolute(carpeta)
	var lista := []
	for i in ANCHO:
		var archivo := "b_%d_0.glb" % i
		lista.append({"nombre": "b_%d_0" % i, "i": i, "j": 0, "archivo": archivo})
		if i == ANCHO - 1:
			if capa == "lejos":
				FileAccess.open(carpeta.path_join(archivo), FileAccess.WRITE).store_string("dañado")
			else:
				lista.pop_back()
			continue
		var raiz := Node3D.new()
		var malla := MeshInstance3D.new()
		malla.mesh = PlaneMesh.new()
		malla.mesh.material = StandardMaterial3D.new()
		malla.mesh.material.resource_name = "asfalto"
		raiz.add_child(malla)
		var documento := GLTFDocument.new()
		var estado := GLTFState.new()
		documento.append_from_scene(raiz, estado)
		documento.write_to_filesystem(estado, carpeta.path_join(archivo))
		raiz.free()
	var indice := FileAccess.open(carpeta.path_join("indice.json"), FileAccess.WRITE)
	indice.store_string(JSON.stringify({"version": 1, "bloques": lista}))

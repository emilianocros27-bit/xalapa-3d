extends SceneTree
## Pruebas del visor, sin ventana:
##   godot --headless --path godot --script res://visor/pruebas.gd

const Contrato := preload("res://visor/contrato.gd")
const Viajes := preload("res://visor/viajes.gd")

var _fallas := 0


func _initialize() -> void:
	_contrato()
	_viajes()
	var escena: Node3D = load("res://visor/principal.tscn").instantiate()
	escena.salida = ""  # con el bloque inventado, haya o no ciudad generada
	root.add_child(escena)
	await process_frame
	_bloque(escena.get_node("BloquePrueba"))
	_ambiente(escena.get_node("Ambiente"))
	await _caminar(escena.get_node("BloquePrueba"), escena.get_node("Camara"))
	_neblina(escena.get_node("Ambiente"))
	print("PRUEBAS: %s" % ("bien" if _fallas == 0 else "%d fallas" % _fallas))
	escena.queue_free()
	await process_frame
	quit(mini(_fallas, 1))


func _revisar(condicion: bool, texto: String) -> void:
	print("  %s %s" % ["bien " if condicion else "FALLA", texto])
	if not condicion:
		_fallas += 1


func _contrato() -> void:
	_revisar(Contrato.a_local(718000.0, 2160500.0, 1400.0) == Vector3.ZERO, "el origen queda en cero")
	_revisar(Contrato.a_local(718010.0, 2160520.0, 1430.0) == Vector3(10, 30, -20), "este +X, altura +Y, norte -Z")
	_revisar(Contrato.bloque_de(717999.0, 2160500.0) == Vector2i(-1, 0), "los bloques negativos usan floor")
	_revisar(Contrato.nombre_bloque(-1, 2) == "b_-1_2", "nombre de bloque")
	_revisar(Contrato.origen_bloque(-1, 2) == Vector3(-500, 0, -1000), "origen de bloque")


func _viajes() -> void:
	var cerca := true
	for n in Viajes.total():
		var p := Viajes.parada(n)
		cerca = cerca and p[0] != "" and p[1].is_finite() and p[1].distance_to(p[2]) > 5.0 and p[1].distance_to(p[2]) < 200.0
	_revisar(cerca and Viajes.total() >= 9, "hay una parada por lugar icónico")
	var catedral: Vector3 = Viajes.parada(0)[2]
	_revisar(Vector2(catedral.x, catedral.z).length() < 100.0, "la primera parada es la catedral")


func _bloque(bloque: Node3D) -> void:
	var caja: AABB = bloque.get_node("terreno").mesh.get_aabb()
	_revisar(absf(caja.position.x) < 0.01 and absf(caja.end.x - 500.0) < 0.01, "terreno: X de 0 a 500")
	_revisar(absf(caja.position.z + 500.0) < 0.01 and absf(caja.end.z) < 0.01, "terreno: Z de 0 a -500")
	_revisar(bloque.position == Contrato.origen_bloque(0, 0), "bloque en su esquina suroeste")


func _ambiente(ambiente: Node3D) -> void:
	_revisar(ambiente.escala_3d(1080) == 1.0 and ambiente.escala_3d(1200) == 1.0, "a 1080 líneas dibuja completo")
	_revisar(ambiente.escala_3d(1438) < 1.0 and ambiente.escala_3d(2160) < 1.0, "en pantallas grandes dibuja menos y amplía")
	var sol: DirectionalLight3D = ambiente.get_node("Sol")
	_revisar(sol.shadow_enabled and sol.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "sombras en cascada")
	_revisar(sol.global_basis.z.x > 0.9 and sol.global_basis.z.y > 0.0, "sol bajo hacia el este")
	for nodo in ambiente.get_children():
		if nodo is WorldEnvironment:
			var e: Environment = nodo.environment
			_revisar(e.tonemap_mode == Environment.TONE_MAPPER_ACES, "ACES")
			_revisar(e.ssao_enabled and e.volumetric_fog_enabled, "oclusión y neblina volumétrica")


func _neblina(ambiente: Node3D) -> void:
	var carpeta := "user://prueba_relieve"
	DirAccess.make_dir_recursive_absolute(carpeta)
	_revisar(not ambiente.seguir_relieve(carpeta + "/no_existe"), "sin alturas la neblina usa el plano")
	var datos := {"version": 1, "ancho": 1100, "alto": 3, "paso": 5, "x0": -500, "z0": -500}
	FileAccess.open(carpeta + "/alturas.json", FileAccess.WRITE).store_string(JSON.stringify(datos))
	var archivo := FileAccess.open(carpeta + "/alturas.f32", FileAccess.WRITE)
	for f in 3:
		for c in 1100:
			archivo.store_float(c * 0.1 + f)
	archivo.close()
	_revisar(ambiente.seguir_relieve(carpeta), "la neblina lee el relieve")
	var imagen: Image = ambiente.neblina.get_shader_parameter("relieve").get_image()
	_revisar(imagen.get_width() <= 512, "el relieve de la neblina se reduce")
	_revisar(absf(imagen.get_pixel(10, 0).r - 3.0) < 0.01, "conserva las alturas al reducir")
	_oclusion(ambiente)


func _oclusion(ambiente: Node3D) -> void:
	_revisar(ambiente.fuerza_oclusion(2.0) == 1.0 and ambiente.fuerza_oclusion(30.0) == 1.0, "oclusión completa en la calle y en los techos")
	_revisar(ambiente.fuerza_oclusion(45.0) == 0.0, "sin oclusión desde muy arriba")
	# El relieve de prueba sube 0.1 m por muestra, desde x = -500 y cada 5 m.
	_revisar(absf(ambiente._sobre_suelo(Vector3(0.0, 40.0, -500.0)) - 30.0) < 0.5, "mide la altura sobre el suelo")
	_revisar(is_finite(ambiente._sobre_suelo(Vector3(-9e5, 0.0, 9e5))), "fuera del mapa no falla")
	var e: Environment = ambiente._entorno
	ambiente._ajustar_oclusion(60.0)
	_revisar(not e.ssao_enabled, "arriba se apaga")
	ambiente._ajustar_oclusion(44.0)
	_revisar(not e.ssao_enabled, "no parpadea en la orilla")
	ambiente._ajustar_oclusion(2.0)
	_revisar(e.ssao_enabled and is_equal_approx(e.ssao_intensity, 2.4), "al bajar vuelve completa")


func _caminar(bloque: Node3D, camara: CharacterBody3D) -> void:
	camara.con_control = false
	camara.colocar(bloque.sobre_suelo(214.0, -262.0, 2.2), bloque.sobre_suelo(234.0, -262.0, 2.2))
	camara.cambiar_modo(false)
	for n in 60:
		await physics_frame
	_revisar(camara.is_on_floor(), "al caminar toca el suelo")
	var inicio := camara.global_position
	# La función normal de la cámara corre con rumbo cero; aquí se le da uno.
	camara.set_physics_process(false)
	for n in 240:
		await physics_frame
		camara.mover(Vector3.FORWARD, false, 1.0 / 60.0)
	var fin := camara.global_position
	_revisar(fin.x - inicio.x > 4.0, "avanza y sube la guarnición (x = %.2f)" % fin.x)
	_revisar(fin.x < 220.0, "la pared lo detiene (x = %.2f)" % fin.x)
	_revisar(absf(fin.y - bloque.sobre_suelo(fin.x, fin.z, 0.0).y) < 0.12, "sigue pegado al suelo")
	var vacio := Vector3(9000.0, 50.0, 9000.0)
	camara.colocar(vacio, vacio + Vector3.FORWARD)
	var alto := camara.global_position.y
	for n in 30:
		await physics_frame
		camara.mover(Vector3.FORWARD, false, 1.0 / 60.0)
	_revisar(is_equal_approx(camara.global_position.y, alto), "sin suelo cargado espera y no cae")
	var enterrado: Vector3 = bloque.sobre_suelo(214.0, -262.0, -3.0)
	camara.colocar(enterrado, enterrado + Vector3.RIGHT)
	for n in 60:
		await physics_frame
		camara.mover(Vector3.ZERO, false, 1.0 / 60.0)
	_revisar(absf(camara.global_position.y - bloque.sobre_suelo(214.0, -262.0, 0.0).y) < 0.12, "si queda enterrada sale a la superficie")

extends SceneTree
## PRUEBA AUTOMÁTICA de subir y bajar del coche y la bici (sin ventana).
## Sube con animación, acelera, pide bajar (frena solo y baja) y luego se tira en marcha.
##   POCALIPTO_SIN_INTRO=1 godot --headless --path . -s res://tools/pruebas_fisica/prueba_subir_bajar.gd

var mundo: Node
var sb: Node


func _initialize() -> void:
	_prueba.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


func _prueba() -> void:
	# En un claro del campo, llano y sin nada cerca (y sin la intro ni infectados)
	var ayuda = load("res://tools/pruebas_casas/ayuda.gd").new()
	await ayuda.cargar(self)
	mundo = ayuda.m
	sb = mundo.subir_bajar
	var j = mundo.jugador
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	var coche: Node3D = null
	for v in get_nodes_in_group("vehiculos"):
		if v.modelo == "lata":  # un auto normal, con puertas
			coche = v
			break
	var base: Vector3 = ayuda.claro()
	j.global_position = base + Vector3(6, 0, 0)
	await _esperar(1.5)
	for t in get_nodes_in_group("arboles"):
		if t.global_position.distance_to(base) < 40.0:
			t.queue_free()
	coche.global_position = base
	coche.rotation = Vector3.ZERO
	coche.velocidad = 0.0
	coche.averia = ""
	if "bateria" in coche:
		coche.bateria = 100.0
	j.global_position = base + Vector3(-1.8, 0, 0.5)
	await _esperar(0.5)

	print("\n=== COCHE: subir con animación")
	sb.subir_al_coche(coche)
	print("   ocupado al empezar: %s · dentro: %s" % [sb.ocupado, mundo.coche_actual != null])
	await _esperar(3.0)
	print("   tras 3 s: ocupado %s · dentro: %s · jugador visible: %s" % [sb.ocupado, mundo.coche_actual == coche, j.visible])
	Input.action_press("mover_arriba")
	await _esperar(3.0)
	Input.action_release("mover_arriba")
	print("   acelera 3 s: %.1f m/s" % coche.velocidad)
	sb.pedir_bajar(coche)
	print("   E: frenando=%s" % (sb._frenando == coche))
	var t := 0.0
	while mundo.coche_actual != null and t < 4.0:
		await _esperar(0.25)
		t += 0.25
	print("   bajó tras %.2f s · coche a %.2f m/s · jugador fuera a %.1f m del coche" % [t, coche.velocidad, j.global_position.distance_to(coche.global_position)])
	await _esperar(1.0)
	print("   control devuelto: %s" % j.puede_moverse)

	print("\n=== COCHE: tirarse en marcha")
	j.global_position = coche.global_position + coche.global_transform.basis.x * -1.6
	sb.subir_al_coche(coche)
	await _esperar(3.0)
	Input.action_press("mover_arriba")
	await _esperar(3.0)
	Input.action_release("mover_arriba")
	var v0: float = coche.velocidad
	sb.pedir_bajar(coche)
	await _esperar(0.1)
	sb.pedir_bajar(coche)
	await _esperar(0.05)
	print("   a %.1f m/s: fuera=%s · jugador rodando=%s (%.2f s)" % [v0, mundo.coche_actual == null, j.modo == "rodar", j.tiempo_rodando])
	await _esperar(1.5)
	print("   tras 1,5 s: coche solo a %.2f m/s · jugador a %.1f m · modo %s" % [coche.velocidad, j.global_position.distance_to(coche.global_position), j.modo])

	# ---------------- bici
	var bici: Node3D = null
	for b in mundo.get_tree().get_nodes_in_group("bicis"):
		bici = b
		break
	if bici == null:
		bici = CharacterBody3D.new()
		bici.set_script(load("res://scripts/3d/bici_3d.gd"))
		mundo.add_child(bici)
		await _esperar(0.1)
	bici.collision_mask = 0
	bici.global_position = base + Vector3(30, 0, 0)
	bici.rotation = Vector3.ZERO
	bici.bateria = 100.0
	j.global_position = bici.global_position + Vector3(1.2, 0, 0)
	await _esperar(0.3)
	print("\n=== BICI: subir con animación")
	sb.subir_a_bici(bici)
	await _esperar(1.2)
	print("   montado: %s" % (mundo.bici_actual == bici))
	Input.action_press("mover_arriba")
	await _esperar(2.5)
	Input.action_release("mover_arriba")
	print("   pedalea 2,5 s: %.1f m/s" % bici.velocidad)
	sb.pedir_bajar(bici)
	t = 0.0
	while mundo.bici_actual != null and t < 4.0:
		await _esperar(0.25)
		t += 0.25
	print("   bajó tras %.2f s · bici a %.2f m/s · tumbada %s" % [t, bici.velocidad, bici.tumbada])
	await _esperar(0.6)

	print("\n=== BICI: tirarse en marcha")
	sb.subir_a_bici(bici)
	await _esperar(1.2)
	Input.action_press("mover_arriba")
	await _esperar(2.5)
	Input.action_release("mover_arriba")
	v0 = bici.velocidad
	sb.pedir_bajar(bici)
	await _esperar(0.05)
	sb.pedir_bajar(bici)
	await _esperar(0.05)
	print("   a %.1f m/s: fuera=%s · jugador rodando=%s" % [v0, mundo.bici_actual == null, j.modo == "rodar"])
	await _esperar(1.5)
	print("   tras 1,5 s: bici %.2f m/s · inclinada %.0f° (tumbada %s)" % [bici.velocidad, rad_to_deg(bici.rotation.z), bici.tumbada])
	print("\n=== BICI: volver a subir (la levanta)")
	j.global_position = bici.global_position + Vector3(1.5, 0, 0)
	sb.subir_a_bici(bici)
	await _esperar(1.5)
	print("   montado: %s · inclinada %.0f° · tumbada %s" % [mundo.bici_actual == bici, rad_to_deg(bici.rotation.z), bici.tumbada])
	quit()

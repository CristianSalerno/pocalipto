extends SceneTree
## PRUEBA AUTOMÁTICA de la física del coche y la bici (sin ventana).
## Sube a un coche, lo aísla en una "pista" propia (solo choca con paredes de prueba) y
## mide: aceleración, inercia, giro, freno de mano y choques (de frente y en ángulo).
## Lo hace con la física NUEVA y con la VIEJA, para comparar.
## Uso:
##   POCALIPTO_SIN_INTRO=1 godot --headless --path . -s res://tools/pruebas_fisica/prueba_coche.gd

const CAPA_PRUEBA := 1 << 9  # capa 10: solo las paredes de prueba
var Atrezo = null  # se carga al empezar (atrezo.gd usa el autoload Ajustes, que aún no existe al compilar esto)

var mundo: Node
var coche: Node3D
var bici: Node3D
var paredes: Array[Node] = []
var fisica: Node


func _initialize() -> void:
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_prueba.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


func _soltar_todo() -> void:
	for a in ["mover_arriba", "mover_abajo", "mover_izquierda", "mover_derecha", "rodar"]:
		Input.action_release(a)


func _pared(pos: Vector3, giro: float, largo := 12.0) -> void:
	var p := StaticBody3D.new()
	p.collision_layer = CAPA_PRUEBA
	p.collision_mask = 0
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(largo, 2.0, 0.4)
	f.shape = b
	p.add_child(f)
	mundo.add_child(p)
	p.global_position = pos
	p.rotation.y = giro
	paredes.append(p)


func _quitar_paredes() -> void:
	for p in paredes:
		p.queue_free()
	paredes.clear()


func _colocar(v: Node3D, pos: Vector3) -> void:
	v.global_position = pos
	v.rotation = Vector3.ZERO
	v.velocidad = 0.0
	v.vel = Vector3.ZERO
	v.giro_vel = 0.0


func _linea(nombre: String, v: Node3D) -> void:
	var lat: float = v.vel.dot(v.global_transform.basis.x)
	var ladeo: float = v.rotation.z if v == bici else v.cuerpo.rotation.z
	var extra: float = v.salud if "salud" in v else v.bateria
	print("   %-34s vel=%6.2f m/s  lateral=%5.2f  rumbo=%6.1f°  ladeo=%5.1f°  salud/bat=%5.1f" % [
		nombre, v.velocidad, lat, rad_to_deg(v.rotation.y), rad_to_deg(ladeo), extra])


func _prueba() -> void:
	Atrezo = load("res://scripts/3d/atrezo.gd")
	await _esperar(1.5)
	fisica = root.get_node("Fisica")
	mundo = current_scene
	mundo.depuracion.inmortal = true
	for c in get_nodes_in_group("vehiculos"):
		if coche == null or c.modelo == "berlina":
			coche = c
	coche.averia = ""
	coche.salud = coche.vida_max
	mundo.subir_al_coche(coche)
	coche.collision_mask = CAPA_PRUEBA
	print("Coche de prueba: %s" % coche.datos["nombre"])
	var base := Vector3(-300, 0, -300)
	for modo in ["NUEVA", "VIEJA"]:
		fisica.poner_todas(modo == "NUEVA")
		print("\n================ COCHE · física %s ================" % modo)
		await _coche_recto_y_curvas(base)
		await _choque_frente(base)
		for angulo in [30.0, 62.0]:
			await _choque_angulo(base, angulo)
	mundo.bajar_del_coche()
	await _esperar(0.5)
	await _bici(base)
	await _jugador(base)
	fisica.poner_todas(true)
	print("\nObjetos empujables en el mapa: %d" % get_nodes_in_group("empujables").size())
	print("\nPRUEBA TERMINADA")
	quit()


func _coche_recto_y_curvas(base: Vector3) -> void:
	_colocar(coche, base)
	await _esperar(0.2)
	print(" 1) Acelerar a fondo (W):")
	Input.action_press("mover_arriba")
	for i in 6:
		await _esperar(1.0)
		_linea("t=%d s" % (i + 1), coche)
	Input.action_release("mover_arriba")
	print(" 2) Soltar el acelerador (inercia):")
	await _esperar(2.0)
	_linea("tras 2 s sin acelerar", coche)
	print(" 3) Acelerar y girar a la izquierda (W + A):")
	Input.action_press("mover_arriba")
	Input.action_press("mover_izquierda")
	await _esperar(0.5)
	_linea("0.5 s girando", coche)
	await _esperar(1.5)
	_linea("2 s girando", coche)
	print(" 4) Freno de mano en la curva (Espacio):")
	Input.action_press("rodar")
	await _esperar(0.5)
	_linea("0.5 s freno de mano", coche)
	await _esperar(0.5)
	_linea("1 s freno de mano", coche)
	_soltar_todo()
	await _esperar(0.3)


func _choque_frente(base: Vector3) -> void:
	print(" 5) Choque DE FRENTE contra una pared:")
	_colocar(coche, base)
	coche.salud = coche.vida_max
	_pared(base + Vector3(0, 1, -30), 0.0)
	Input.action_press("mover_arriba")
	var antes := 0.0
	for i in 300:
		await physics_frame
		if coche.get_slide_collision_count() > 0:
			break
		antes = coche.velocidad
	Input.action_release("mover_arriba")
	print("   velocidad al llegar: %.2f m/s" % antes)
	await _esperar(0.35)
	_linea("0.35 s después del golpe", coche)
	_quitar_paredes()
	await _esperar(0.3)


func _choque_angulo(base: Vector3, angulo: float) -> void:
	print(" 6) Choque EN ÁNGULO (pared girada %d°, sigue acelerando):" % angulo)
	_colocar(coche, base + Vector3(40, 0, 0))
	coche.salud = coche.vida_max
	_pared(base + Vector3(40, 1, -22), deg_to_rad(angulo), 40.0)
	Input.action_press("mover_arriba")
	var antes := 0.0
	for i in 300:
		await physics_frame
		if coche.get_slide_collision_count() > 0:
			break
		antes = coche.velocidad
	print("   velocidad al tocar: %.2f m/s" % antes)
	await _esperar(0.5)
	_linea("0.5 s después", coche)
	await _esperar(0.7)
	_linea("1.2 s después", coche)
	_soltar_todo()
	_quitar_paredes()
	await _esperar(0.3)


func _bici(base: Vector3) -> void:
	for b in get_nodes_in_group("bicis"):
		bici = b
	if bici == null:
		bici = CharacterBody3D.new()
		bici.set_script(load("res://scripts/3d/bici_3d.gd"))
		mundo.add_child(bici)
		await _esperar(0.1)
	mundo.subir_a_bici(bici)
	bici.collision_mask = CAPA_PRUEBA
	for modo in ["NUEVA", "VIEJA"]:
		fisica.poner_todas(modo == "NUEVA")
		print("\n================ BICI · física %s ================" % modo)
		_colocar(bici, base + Vector3(-60, 0, 0))
		bici.bateria = 100.0
		Input.action_press("mover_arriba")
		for i in 4:
			await _esperar(1.0)
			_linea("t=%d s" % (i + 1), bici)
		Input.action_press("mover_izquierda")
		await _esperar(0.6)
		_linea("girando 0.6 s", bici)
		await _esperar(1.0)
		_linea("girando 1.6 s", bici)
		_soltar_todo()
		await _esperar(1.5)
		_linea("1.5 s sin pedalear", bici)
	mundo.bajar_de_bici()


func _jugador(base: Vector3) -> void:
	var j: CharacterBody3D = mundo.jugador
	j.collision_mask = CAPA_PRUEBA
	for modo in ["NUEVA", "VIEJA"]:
		fisica.poner_todas(modo == "NUEVA")
		print("\n================ JUGADOR · física %s ================" % modo)
		j.global_position = base + Vector3(-100, 0, 0)
		j.velocity = Vector3.ZERO
		await _esperar(0.3)
		Input.action_press("mover_arriba")
		var t := 0.0
		for i in 4:
			await _esperar(0.1)
			print("   andando %.1f s: %.2f m/s" % [0.1 * (i + 1), Vector2(j.velocity.x, j.velocity.z).length()])
		await _esperar(0.6)
		Input.action_release("mover_arriba")
		for i in 3:
			await _esperar(0.05)
			print("   frenando %.2f s: %.2f m/s" % [0.05 * (i + 1), Vector2(j.velocity.x, j.velocity.z).length()])
		await _esperar(0.3)
	# Empujar un barril andando
	fisica.poner_todas(true)
	var barril = Atrezo.raiz_empujable(mundo, base + Vector3(-100, 0, -40), 0.0, 30.0, "barril")
	var forma := CylinderShape3D.new()
	forma.radius = 0.3
	forma.height = 0.88
	Atrezo.forma_en(barril, forma, Vector3(0, 0.44, 0))
	barril.collision_layer |= CAPA_PRUEBA
	j.global_position = base + Vector3(-100, 0, -38.5)
	await _esperar(0.2)
	var desde: Vector3 = barril.global_position
	Input.action_press("mover_arriba")
	await _esperar(1.5)
	Input.action_release("mover_arriba")
	await _esperar(0.5)
	print("\n   barril empujado andando 1.5 s: se ha movido %.2f m (congelado=%s)" % [barril.global_position.distance_to(desde), barril.freeze])

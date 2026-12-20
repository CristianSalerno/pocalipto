extends SceneTree
## Prueba sin ventana de las bicis abandonadas, la batería y el guardado.
##   godot --headless --path . -s res://tools/pruebas_bici/probar_abandonadas.gd -- guardar
##   godot --headless --path . -s res://tools/pruebas_bici/probar_abandonadas.gd -- cargar
## OJO: "guardar" pisa la partida guardada (user://partida.cfg): hacé copia antes y devolvela después.

var fase := "guardar"
var n := 0
var mundo: Node = null
var prueba: Node3D = null
var medidas := {}
var paso := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		fase = args[0]
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.cargar_partida = fase == "cargar"
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _bicis() -> Array:
	return get_nodes_in_group("bicis")


func _process(delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if fase == "cargar":
		if n == 10:
			var b: Node3D = mundo.get_node_or_null("BICI_PRUEBA_NO")
			for x in _bicis():
				if x.has_meta("x"):
					b = x
			var marcada: Node3D = null
			for x in _bicis():
				if absf(x.bateria - 50.0) < 0.01:
					marcada = x
			print("CARGAR: bicis=%d  la marcada: %s" % [_bicis().size(), ("%s pos=%s tipo=%s color=%s" % [marcada.name, marcada.global_position, marcada.tipo, marcada.color_cuadro.to_html()]) if marcada else "NO ESTÁ"])
			quit()
		return false
	if n == 5:
		var tipos := {}
		var bats := []
		for b in _bicis():
			tipos[b.tipo] = tipos.get(b.tipo, 0) + 1
			if b.tipo == "ebike":
				bats.append(roundi(b.bateria))
		print("BICIS al empezar: %d %s  baterías ebike: %s" % [_bicis().size(), tipos, bats])
		for b in _bicis():
			print("   %s %s color=%s apoyada=%.2f tirada=%.0f desgaste=%.2f" % [b.name, b.tipo, b.color_cuadro.to_html(false), b.apoyada, b.tumbada, b.desgaste])
	# Velocidad máxima de cada caso (8 s pedaleando a fondo en un sitio despejado)
	if n == 10:
		_empezar("ebike", 60.0)
	if n == 10 + 240:
		medidas["ebike con batería"] = [prueba.velocidad, 60.0 - prueba.bateria]
		_terminar()
		_empezar("ebike", 0.0)
	if n == 10 + 480:
		medidas["ebike sin batería"] = [prueba.velocidad, 0.0]
		_terminar()
		_empezar("clasica", 0.0)
	if n == 10 + 720:
		medidas["clásica"] = [prueba.velocidad, 0.0]
		_terminar()
		for k in medidas:
			print("%s: velocidad %.2f m/s (%.0f km/h), gastó %.2f %% en 8 s (llena dura %.1f min)" % [k, medidas[k][0], medidas[k][0] * 3.6, medidas[k][1], (8.0 * 100.0 / medidas[k][1] / 60.0) if medidas[k][1] > 0 else 0.0])
		# Marca una abandonada, la mueve y guarda
		var b: Node3D = _bicis()[0]
		b.global_position += Vector3(0.0, 0, 3.0)
		b.bateria = 50.0
		print("GUARDAR: marcada %s pos=%s tipo=%s color=%s" % [b.name, b.global_position, b.tipo, b.color_cuadro.to_html()])
		print("guardar_partida: '%s'" % mundo.guardar_partida())
		quit()
	if prueba and mundo.bici_actual == prueba:
		Input.action_press("mover_arriba")
	return false


func _empezar(tipo: String, bateria: float) -> void:
	prueba = CharacterBody3D.new()
	prueba.set_script(load("res://scripts/3d/bici_3d.gd"))
	prueba.tipo = tipo
	mundo.add_child(prueba)
	prueba.global_position = Vector3(-300, 0, -300)  # lejos de todo
	prueba.bateria = bateria
	mundo.subir_a_bici(prueba)


func _terminar() -> void:
	Input.action_release("mover_arriba")
	mundo.bajar_de_bici()
	prueba.queue_free()
	prueba = null

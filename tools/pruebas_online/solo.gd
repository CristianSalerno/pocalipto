extends SceneTree
## Jugando solo, lo que tocó el online sigue igual: carga, bici, coche y maletero.
##   godot --headless --path . -s res://tools/pruebas_online/solo.gd

var n := 0
var empezo := false
var mal := 0


func _initialize() -> void:
	Engine.max_fps = 60
	var a = root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.intro = false
	a.hora_inicio = 12


func _process(_d: float) -> bool:
	n += 1
	if n == 2:
		change_scene_to_file("res://escenas/mundo_3d.tscn")
	var m = current_scene
	if not empezo and m and m.get("jugador") != null and m.get("depuracion") != null:
		empezo = true
		_probar(m)
	return false


func ok(bien: bool, que: String) -> void:
	print("  ok     " if bien else "  FALLA  ", que)
	mal += 0 if bien else 1


func _probar(m) -> void:
	m.depuracion.inmortal = true
	await create_timer(5.0).timeout
	var b = m.crear_bici(m.refugio + Vector3(20, 0, 12), 0.0, "bici_solo")
	await create_timer(0.5).timeout
	m.jugador.global_position = b.global_position + Vector3(1, 0, 0)
	m.subir_a_bici(b)
	ok(m.bici_actual == b and b.conducido, "se sube a la bici")
	var p: Vector3 = b.global_position
	Input.action_press("mover_arriba")
	await create_timer(2.0).timeout
	Input.action_release("mover_arriba")
	ok(b.global_position.distance_to(p) > 1.5, "avanza (%.1f m)" % b.global_position.distance_to(p))
	m.bajar_de_bici()
	ok(m.bici_actual == null and b.is_in_group("interactuables"), "se baja")
	var v = get_nodes_in_group("vehiculos").filter(func(x): return x.has_method("maletero_cambia") and x.asientos() >= 2 and not x.datos.agua)[0]
	m.jugador.global_position = v.global_transform * v.sitio(1).origin
	m.subir_al_coche(v)
	await create_timer(1.0).timeout
	ok(v.conduzco, "conduce el coche")
	m.bajar_del_coche(true)
	v.maletero = {"l": 3}
	v.maletero_cambia("l", -1)
	ok(v.maletero.get("l", 0) == 2, "saca del maletero")
	ok(m.guardar_partida() == "", "guarda")
	var bicis: Array = load("res://scripts/partida.gd").cargar()["bicis"].map(func(x): return String(x[0]))
	ok(bicis.count("bici_solo") == 1, "la bici queda guardada")
	await create_timer(3.0).timeout
	print("TODO BIEN" if mal == 0 else "HAY %d FALLOS" % mal)
	quit(mal)

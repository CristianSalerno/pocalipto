extends SceneTree
## Jugando solo, lo que tocó el online sigue igual: carga, bici, coche y maletero, almacén, huerto, obra,
## búnker, supervivientes, refugios y rivales. Cuenta también los errores de los scripts.
##   godot --headless --path . -s res://tools/pruebas_online/solo.gd

var n := 0
var empezo := false
var mal := 0
var errores := Errores.new()


class Errores extends Logger:
	var vistos := {}

	func _log_error(_funcion: String, archivo: String, linea: int, codigo: String, motivo: String, _avisa: bool, tipo: int,
			_trazas: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_SCRIPT:
			vistos["%s:%d %s %s" % [archivo, linea, codigo, motivo]] = true


func _initialize() -> void:
	Engine.max_fps = 60
	OS.add_logger(errores)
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
	for i in 40:  # puede nacer pegada a algo del mundo: se le da tiempo a rodearlo
		await create_timer(0.25).timeout
		if b.global_position.distance_to(p) > 1.5:
			break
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
	v.preparar_maletero(true)  # (sortea lo de dentro la primera vez)
	v.maletero = {"l": 3}
	v.maletero_cambia("l", -1)
	ok(v.maletero.get("l", 0) == 2, "saca del maletero")
	ok(m.guardar_partida() == "", "guarda")
	var bicis: Array = load("res://scripts/partida.gd").cargar()["bicis"].map(func(x): return String(x[0]))
	ok(bicis.count("bici_solo") == 1, "la bici queda guardada")
	v.revisar_cabina()
	ok(v.extra.get("cabina", false), "revisa la guantera")
	await _base(m)
	await _gente(m)
	await _rivales(m)
	for e in errores.vistos:
		ok(false, e)
	print("TODO BIEN" if mal == 0 else "HAY %d FALLOS" % mal)
	quit(mal)


func _base(m) -> void:
	var tipos: Dictionary = load("res://datos/objetos.gd").OBJETOS
	m.almacen_meter("c", 5)
	ok(m.almacen_sacar("c", 5) == 5 and m.almacen_cuantos("c") == 0, "almacén")
	m.jugador.global_position = m.refugio + Vector3(0, 0.3, 4)
	var c := Vector2i(floori(m.jugador.global_position.x) + 4, floori(m.jugador.global_position.z) + 4)
	m.mochila.quitar(tipos["c"]["nombre"], 99)
	m._crear_objeto("c", Vector3(c.x, 0.5, c.y + 3), 2)
	for o in get_nodes_in_group("interactuables"):
		if o.get("tipo") is String and o.tipo == "c" and o.global_position.distance_to(Vector3(c.x, o.global_position.y, c.y + 3)) < 1.0:
			o.usar(m)
			break
	ok(m.mochila.cantidad(tipos["c"]["nombre"]) >= 2, "coge algo del suelo")
	m.crear_construccion("huerto", c, false, 0.0, 0.0, -1)
	var h = m.construccion_en(c, 0.0)
	m.mochila.anadir("s", 1)
	h.usar(m)
	ok(h.plantado, "planta")
	for i in 6:
		h.regado = true
		h.pasar_dia()
	ok(h.listo(), "crece")
	m.mochila.quitar(tipos["g"]["nombre"], 99)
	h.usar(m)
	ok(not h.plantado and m.mochila.cantidad(tipos["g"]["nombre"]) > 0, "cosecha")
	m.crear_construccion("lampara", c + Vector2i(1, 0), false, 0.0, 0.0, -1)
	var l = m.construccion_en(c + Vector2i(1, 0), 0.0)
	var antes: bool = l.abierta
	l.usar(m)
	ok(l.abierta != antes, "lámpara")
	m.crear_construccion("muro", c + Vector2i(2, 0), false, 0.0, 0.0, -1)
	var w = m.construccion_en(c + Vector2i(2, 0), 0.0)
	w.recibir_dano(10.0)
	ok(w.danada(), "daño")
	w.reparar()
	ok(not w.danada(), "reparar")
	m.construccion.desmontar(w)
	await create_timer(0.5).timeout
	ok(m.construccion_en(c + Vector2i(2, 0), 0.0) == null, "desmontar")
	m.crear_construccion("escotilla", c + Vector2i(-10, 0), false, 0.0, 0.0, -1)
	var n: int = m.bunker.excavadas.size()
	m.bunker.cavar(c + Vector2i(-8, 0))
	ok(m.bunker.excavadas.size() == n + 1, "cavar")


func _gente(m) -> void:
	var l: Array = get_nodes_in_group("supervivientes").filter(func(x): return x.refugio == null and x.caracter != "hostil")
	var s = l[0]
	m.jugador.global_position = s.global_position + Vector3(1.2, 0.2, 0)
	await create_timer(1.0).timeout
	m.jugador.global_position = s.global_position + Vector3(1.2, 0.2, 0)
	s.usar(m)
	var charla: Array = m.get_children().filter(func(x): return x.get("charla") != null)
	ok(charla.size() == 1, "habla con un superviviente")
	var antes: float = s.confianza
	s.conversacion.elegir("quien")
	s.charla_cambio()
	ok(s.confianza > antes, "sube la confianza")
	s.hacerse_aliado()
	for x in charla:
		x.cerrar()
	ok(s.aliado, "se hace aliado")
	m.jugador.global_position += Vector3(8, 0.2, 0)
	await create_timer(4.0).timeout
	ok(s.jugador == m.jugador, "sigue al jugador")
	var r = get_nodes_in_group("refugios")[0]
	m.jugador.global_position = r.global_position + Vector3(0, 0.3, 6)
	await create_timer(4.0).timeout
	ok(is_instance_valid(r.dueno), "el dueño aparece en su refugio")
	r.baul = {"l": 2}
	if is_instance_valid(r.dueno):
		m.jugador.global_position = r.dueno.global_position + Vector3(1, 0.2, 0)
		await create_timer(0.3).timeout
	r.robar()
	ok(r.cosas_en_baul() == 0, "roba en el refugio")
	m.construccion.desmontar(r.piezas[-1])
	await create_timer(3.0).timeout


func _rivales(m) -> void:
	var t = get_nodes_in_group("territorios")[0]
	m.jugador.global_position = t.global_position + Vector3(0, 0.3, 8)
	await create_timer(4.0).timeout
	ok(t.guardias.size() > 0, "hay guardias en el territorio")
	if t.guardias.size() > 0:
		t.guardias[0].recibir_golpe(5.0, m.jugador.global_position)
	await create_timer(3.0).timeout
	ok(t.hostil, "se enfadan si atacas")

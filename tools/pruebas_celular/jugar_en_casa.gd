extends SceneTree
## Partida normal para jugar, pero empezando DENTRO de la casa más cercana del barrio y sin infectados
## cerca (para probar el celular a mano). Empieza en primera persona con el ratón atrapado.
## Se juega con las teclas de siempre: M saca el celular, V cambia de vista, Esc suelta el ratón.
##   tools/pruebas_celular/jugar_en_casa.sh
## Con "auto": en vez de en la casa, empiezas al lado de un coche que arranca, al atardecer, con 4
## infectados a unos 12 m por delante que ya vienen a por ti (para probar cómo se cuelgan del coche:
## E para subir, espera a que lleguen, acelera y frena de golpe).
##   tools/pruebas_celular/jugar_en_casa.sh auto

var n := 0
var hecho := false


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 22 if "noche" in OS.get_cmdline_user_args() else 20  # (noche: para probar la linterna)
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	var mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	n += 1
	if n % 30 == 0 and not "zombis" in OS.get_cmdline_user_args() and not "auto" in OS.get_cmdline_user_args():   # sin infectados (salvo con "zombis")
		for z in mundo.get_tree().get_nodes_in_group("enemigos"):
			if not z.is_queued_for_deletion():
				z.queue_free()
	if hecho:
		return false
	if n < 30:
		return false
	hecho = true
	# La hora, fija al empezar (si no, una partida guardada trae la suya)
	mundo.reloj.minutos = (22 if "noche" in OS.get_cmdline_user_args() else 20) * 60
	var j: Node3D = mundo.jugador
	if "auto" in OS.get_cmdline_user_args():
		_empezar_junto_a_un_coche(mundo, j)
		return false
	# La casilla techada (de una casa del barrio) más cerca del jugador, en su centro
	var mejor := Vector2i.ZERO
	var dist := INF
	for techo in mundo.get_tree().get_nodes_in_group("techos"):
		if techo.get("casillas") == null:
			continue
		for c in techo.casillas:
			var d := Vector2(c.x + 0.5 - j.global_position.x, c.y + 0.5 - j.global_position.z).length()
			if d < dist:
				dist = d
				mejor = c
	if dist < INF:
		j.global_position = Vector3(mejor.x + 0.5, j.global_position.y + 0.1, mejor.y + 0.5)
	# Sin infectados en 40 m a la redonda (los demás siguen por el mundo)
	for z in mundo.get_tree().get_nodes_in_group("enemigos"):
		if z.global_position.distance_to(j.global_position) < (25.0 if "zombis" in OS.get_cmdline_user_args() else 40.0):
			z.queue_free()
	# Empieza en primera persona, con el ratón atrapado (V cambia de vista; Esc lo suelta)
	if not mundo.primera_persona:
		mundo.cambiar_vista()
	return false


## ("auto") Al lado de la puerta del coche más cercano que arranque, con 4 infectados delante.
func _empezar_junto_a_un_coche(mundo: Node, j: Node3D) -> void:
	var coche: Node3D = null
	var dist := INF
	for c in mundo.get_tree().get_nodes_in_group("vehiculos"):
		if not c.has_method("hueco_para") or not c.puede_arrancar():
			continue
		var d: float = c.global_position.distance_to(j.global_position)
		if d < dist:
			dist = d
			coche = c
	if coche == null:
		push_warning("jugar_en_casa auto: no hay ningún coche que arranque")
		return
	var t: Transform3D = coche.global_transform
	j.global_position = t * Vector3(-coche.datos["ancho"] / 2.0 - 0.8, 0.1, 0.3)
	# Fuera los infectados de alrededor, y 4 nuevos delante del coche que ya te han visto
	for z in mundo.get_tree().get_nodes_in_group("enemigos"):
		if z.global_position.distance_to(j.global_position) < 30.0:
			z.queue_free()
	for i in 4:
		var pos: Vector3 = t * Vector3((i - 1.5) * 1.6, 0.0, -coche.datos["largo"] / 2.0 - 12.0 - (i % 2) * 1.5)
		var z: Node3D = mundo.crear_enemigo(Vector3(pos.x, 0.0, pos.z))
		z.estado = "perseguir"
		z.sospecha = 100.0
		z.tiempo_sin_ver = 0.0

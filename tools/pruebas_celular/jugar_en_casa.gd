extends SceneTree
## Partida normal para jugar, pero empezando DENTRO de la casa más cercana del barrio y sin infectados
## cerca (para probar el celular a mano). Empieza en primera persona con el ratón atrapado.
## Se juega con las teclas de siempre: M saca el celular, V cambia de vista, Esc suelta el ratón.
##   tools/pruebas_celular/jugar_en_casa.sh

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
	if n % 30 == 0 and not "zombis" in OS.get_cmdline_user_args():   # sin infectados (salvo con "zombis")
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

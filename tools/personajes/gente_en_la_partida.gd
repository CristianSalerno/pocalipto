extends SceneTree
## Fotos de los SUPERVIVIENTES y los INFECTADOS dentro de la partida, en fila en la calle, y del retrato de la conversación.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/personajes/gente_en_la_partida.gd
## Guarda en _capturas_personajes/gente_{supervivientes,infectados,radiactivos,rivales,charla}.png   (se pueden pedir solo algunos: -- rivales; "noche" solo sale si se pide)

const TAM := Vector2i(1500, 620)

var mundo: Node
var visor: SubViewport


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.intro = false
	a.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_fotos.call_deferred()


func _esperar(cuadros: int) -> void:
	for i in cuadros:
		await physics_frame


func _guardar(nombre: String, imagen: Image) -> void:
	imagen.save_png(ProjectSettings.globalize_path("res://_capturas_personajes/gente_%s.png" % nombre))


func _fotos() -> void:
	await _esperar(90)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	mundo.reloj.minutos = 13 * 60.0
	visor = SubViewport.new()
	visor.size = TAM
	visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(visor)
	var camara := Camera3D.new()
	camara.fov = 30.0
	visor.add_child(camara)
	camara.current = true
	var centro := Vector3(29.5, 0.1, 24.0)
	for n in mundo.find_children("*", "Node3D", true, false):   # autos que tapan la fila
		if n is PhysicsBody3D and n != mundo.jugador and n.global_position.distance_to(centro + Vector3(1, 0, 2)) < 6.0 and n.global_position.y < 2.0 and not n is StaticBody3D:
			n.visible = false
	mundo.jugador.global_position = centro + Vector3(0, 0, 9)
	camara.look_at_from_position(centro + Vector3(0, 1.35, 5.6), centro + Vector3(0, 0.95, 0))
	for grupo in (["supervivientes", "infectados", "radiactivos", "rivales"] if OS.get_cmdline_user_args().is_empty() else Array(OS.get_cmdline_user_args())):
		for z in get_nodes_in_group("enemigos"):
			z.queue_free()
		await _esperar(2)
		var noche: bool = grupo == "noche"   # infectados persiguiendo, de noche, a 6, 14, 25 y 40 m de la cámara
		mundo.reloj.minutos = (0.5 if noche else 13.0) * 60.0
		if noche:   # a lo largo de la calle
			camara.look_at_from_position(centro + Vector3(2.5, 1.6, 3.2), centro + Vector3(-20, 1.0, 3.2))
		else:
			camara.look_at_from_position(centro + Vector3(0, 1.35, 5.6), centro + Vector3(0, 0.95, 0))
		var gente: Array[Node3D] = []
		var cuantos := 4 if noche else 6 if grupo == "supervivientes" else (7 if grupo == "infectados" else (6 if grupo == "rivales" else 3))
		for i in cuantos:
			var s := CharacterBody3D.new()
			s.position = centro + Vector3((i - (cuantos - 1) / 2.0) * (0.95 if cuantos > 3 else 1.6), 0, 0)
			if noche:
				s.position = centro + Vector3([-6.0, -14.0, -25.0, -40.0][i], 0, [2.0, 4.4, 2.6, 4.0][i])
			s.set_script(load({"supervivientes": "res://scripts/3d/superviviente_3d.gd", "rivales": "res://scripts/3d/rival_3d.gd"}.get(grupo, "res://scripts/3d/enemigo_3d.gd")))
			if grupo == "supervivientes":
				s.nombre = load("res://datos/supervivientes.gd").LISTA[i]["nombre"]
			else:
				s.semilla_aspecto = i + 1
				if grupo == "rivales":
					s.datos_grupo = load("res://datos/grupos_rivales.gd").LISTA[i % 2]
				s.radiactivo = grupo == "radiactivos" or (noche and i == 1)
			s.mundo = mundo
			s.jugador = mundo.jugador
			var t0 := Time.get_ticks_usec()
			mundo.add_child(s)
			print(grupo, " ", i, ": ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
			s.set_physics_process(false)
			s.set_process(false)
			s.modelo.rotation.y = -PI / 2.0 if noche else PI
			gente.append(s)
			if noche:
				s.estado = "perseguir"
				s.velocity = Vector3(1.6, 0, 0)
		for i in (90 if noche else 12):
			await _esperar(1)
			if noche:
				for s in gente:
					s.global_position.x += 1.6 / 60.0
					s._animar(1.0 / 60.0)
		await RenderingServer.frame_post_draw
		_guardar(grupo, visor.get_texture().get_image())
		if grupo == "supervivientes":
			for i in [2, 5]:
				mundo.jugador.global_position = gente[i].global_position + Vector3(0, 0, 1.5)   # (de lejos se cierra sola)
				var ventana = load("res://scripts/ventana_dialogo.gd").new()
				root.add_child(ventana)
				ventana.abrir(mundo, gente[i])
				await _esperar(12)
				await RenderingServer.frame_post_draw
				_guardar("charla_%d" % i, ventana.retrato.get_texture().get_image())
				ventana.queue_free()
			mundo.jugador.global_position = centro + Vector3(0, 0, 9)
		for s in gente:
			s.queue_free()
	quit()

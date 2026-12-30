extends SceneTree
## Fotos de los brazos en primera persona al andar y al correr con las manos vacías
## (scripts/3d/manos_andando.gd). No atrapa el ratón.
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 60 --resolution 960x540 -s res://tools/pruebas_pasos/manos_fp.gd -- CARPETA

var carpeta := "/tmp/manos"
var mundo: Node


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: carpeta = a[0]
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var aj := root.get_node("Ajustes")
	aj.mapa_aleatorio = false
	aj.intro = false
	aj.hora_inicio = 13
	aj.ahorro["precalentar"] = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_todo.call_deferred()


func espera(n: int) -> void:
	for i in n:
		await process_frame


func fotos(nombre: String, cuantas: int) -> void:
	for i in cuantas:
		await espera(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%d.png" % [carpeta, nombre, i])


func _todo() -> void:
	await espera(5)
	mundo = current_scene
	while mundo == null or mundo.get("jugador") == null or mundo.get("arsenal") == null:
		await espera(5)
		mundo = current_scene
	await espera(10)
	for r in mundo.find_children("*", "Node", true, false):
		if r.get_script() and r.get_script().resource_path.ends_with("raton_fp.gd"):
			r.process_mode = Node.PROCESS_MODE_DISABLED
	for z in get_nodes_in_group("enemigos"):
		z.queue_free()
	mundo.hud.visible = false
	mundo.depuracion.inmortal = true
	mundo.primera_persona = true
	mundo.jugador.primera_persona = true
	mundo.jugador.modelo.visible = false
	mundo.camara.fov = root.get_node("Ajustes").fov
	_a_campo_abierto()
	await espera(40)
	await fotos("0quieto", 1)
	Input.action_press("mover_arriba")
	await espera(50)
	await fotos("1andar", 6)
	Input.action_press("correr")
	await espera(50)
	await fotos("2correr", 6)
	print("RESULTADO modo=", mundo.jugador.modo, " vel=", mundo.jugador.velocity.length(), " en_mano=", mundo.arsenal.en_mano, " pistola=", mundo.lleva_pistola)
	Input.action_release("correr")
	Input.action_release("mover_arriba")
	await espera(50)
	await fotos("3quieto", 1)
	quit()


## Aparece delante de la puerta de una casa: lo lleva a donde haya 30 m libres hacia delante.
func _a_campo_abierto() -> void:
	var j: Node3D = mundo.jugador
	var espacio := j.get_world_3d().direct_space_state
	var desde := j.global_position
	for r in range(0, 120, 4):
		for i in 16:
			var p := desde + Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * r
			for k in 8:
				var giro := TAU * k / 8.0
				var q := PhysicsShapeQueryParameters3D.new()
				var caja := BoxShape3D.new()
				caja.size = Vector3(3, 2.0, 30)
				q.shape = caja
				q.collision_mask = 0xFFFFFFFF
				q.transform = Transform3D(Basis(Vector3.UP, giro), p + Vector3(0, 1.4, 0) + Vector3(-sin(giro), 0, -cos(giro)) * 14.0)
				q.exclude = [j.get_rid()]
				if espacio.intersect_shape(q, 1).is_empty():
					j.global_position = p
					j.suelo_y = p.y
					j.mirando = giro
					print("RESULTADO sitio ", p, " giro ", giro)
					return
	print("RESULTADO sin sitio libre")

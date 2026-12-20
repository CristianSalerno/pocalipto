extends SceneTree
## Fotos de Guido montado en la bici (pose de manos en el manillar y pies en los pedales).
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/pruebas_bici/capturar.gd -- CARPETA [parado|pedalea|gira]

var carpeta := "/tmp/bici"
var modo := "pedalea"
var n := 0
var mundo: Node = null
var bici: Node3D = null
var angulos := [Vector3(0, 1.6, -2.6), Vector3(2.6, 1.4, 0.0), Vector3(-1.8, 1.8, 2.2), Vector3(0.0, 7.0, 3.5)]
var foto := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
	if args.size() >= 2:
		modo = args[1]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if n == 3:
		mundo.reloj.minutos_por_segundo = 0.0
		mundo.reloj.minutos = 13 * 60
		for capa in mundo.find_children("*", "CanvasLayer", true, false):
			capa.visible = false  # sin HUD ni carteles
		bici = CharacterBody3D.new()
		bici.set_script(load("res://scripts/3d/bici_3d.gd"))
		mundo.add_child(bici)
		bici.global_position = _sitio_libre(mundo.jugador.global_position)
		bici.bateria = 100.0
		mundo.subir_a_bici(bici)
		bici.set_physics_process(false)  # quieta en el sitio: el pedaleo se simula abajo
	if n > 3 and bici:
		if modo != "parado":
			Input.action_press("mover_arriba")
			bici.velocidad = 3.0
			bici.fase_pedal += 0.12
			bici.bielas.rotation.x = -bici.fase_pedal
		if modo == "gira":
			bici.giro_manillar = 0.3
			bici.manillar.rotation.y = 0.3
	if n >= 90 and n % 20 == 0 and foto < angulos.size():
		var cam: Camera3D = mundo.camara
		mundo.set_process(false)  # que no mueva la cámara (la pose queda congelada en ese momento)
		var b := bici.global_transform
		cam.global_position = b * angulos[foto]
		cam.look_at(b * Vector3(0, 1.0, 0), Vector3.UP)
		RenderingServer.frame_post_draw.connect(_guardar.bind(foto), CONNECT_ONE_SHOT)
		foto += 1
	if foto >= angulos.size() and n > 90 + 20 * angulos.size() + 10:
		quit()
	return false


## Busca un sitio sin paredes en 4 m a la redonda (para que se vea la bici de todos lados).
func _sitio_libre(desde: Vector3) -> Vector3:
	for r in range(0, 60, 3):
		for i in 16:
			var a := TAU * i / 16.0
			var p := desde + Vector3(cos(a), 0, sin(a)) * r
			var q := PhysicsShapeQueryParameters3D.new()
			var bola := SphereShape3D.new()
			bola.radius = 4.0
			q.shape = bola
			q.collision_mask = 0xFFFFFFFF
			q.transform = Transform3D(Basis(), p + Vector3(0, 4.3, 0))  # por encima del suelo
			q.exclude = [mundo.jugador.get_rid()]
			if mundo.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return p
	return desde


func _guardar(i: int) -> void:
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.get_texture().get_image().save_png("%s/%s_%d.png" % [carpeta, modo, i])
	print("foto ", i)

extends SceneTree
## Fotos de cerca de la bici SOLA (sin nadie encima), desde 5 ángulos.
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/pruebas_bici/capturar_sola.gd -- CARPETA [nueva|vieja] [hora]
## Ejemplo: ... -- _capturas_bici/despues nueva 13     (hora 22 = de noche)
## nueva = eléctrica nueva, clasica = bici clásica nueva, vieja = la de cajas y tubos de antes

var carpeta := "/tmp/bici_sola"
var version := "nueva"
var hora := 13
var n := 0
var mundo: Node = null
var bici: Node3D = null
var angulos := [Vector3(1.9, 0.9, 0.0), Vector3(-1.9, 0.9, 0.0), Vector3(1.3, 1.1, -1.4), Vector3(-1.2, 1.3, 1.5), Vector3(0.0, 4.5, 2.0)]
var mira := [Vector3(0, 0.6, 0), Vector3(0, 0.6, 0), Vector3(0, 0.6, -0.1), Vector3(0, 0.6, 0.1), Vector3(0, 0.4, 0)]
var foto := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
	if args.size() >= 2:
		version = args[1]
	if args.size() >= 3:
		hora = int(args[2])
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = hora
	if "bici_hd" in ajustes:
		ajustes.bici_hd = version != "vieja"
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if n == 3:
		mundo.reloj.minutos_por_segundo = 0.0
		mundo.reloj.minutos = hora * 60
		for capa in mundo.find_children("*", "CanvasLayer", true, false):
			capa.visible = false  # sin HUD ni carteles
		bici = CharacterBody3D.new()
		bici.set_script(load("res://scripts/3d/bici_3d.gd"))
		if version == "clasica":
			bici.tipo = "clasica"
			bici.color_cuadro = Color(0.55, 0.12, 0.1)
		else:
			bici.color_cuadro = Color(0.14, 0.2, 0.36)
		bici.desgaste = 0.12  # nueva, como la del principio
		mundo.add_child(bici)
		bici.global_position = _sitio_libre(mundo.jugador.global_position)
		bici.set_physics_process(false)
		mundo.jugador.global_position = bici.global_position + Vector3(6, 0, 6)  # que no salga en la foto
		if hora >= 20 or hora <= 5:
			bici.conducido = true  # de noche, con el faro prendido
			bici.factor_luz = 1.0
	if n > 3 and bici:
		bici.fase_pedal = 0.6
		bici.bielas.rotation.x = -bici.fase_pedal
		if hora >= 20 or hora <= 5:
			bici.faro.visible = true
			bici.luz_faro.emission_energy_multiplier = 3.0
	if n >= 90 and n % 20 == 0 and foto < angulos.size():
		var cam: Camera3D = mundo.camara
		mundo.set_process(false)
		var b := bici.global_transform
		cam.global_position = b * angulos[foto]
		cam.look_at(b * mira[foto], Vector3.UP)
		cam.fov = 50.0
		RenderingServer.frame_post_draw.connect(_guardar.bind(foto), CONNECT_ONE_SHOT)
		foto += 1
	if foto >= angulos.size() and n > 90 + 20 * angulos.size() + 10:
		quit()
	return false


## Busca un sitio sin paredes en 4 m a la redonda.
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
			q.transform = Transform3D(Basis(), p + Vector3(0, 4.3, 0))
			q.exclude = [mundo.jugador.get_rid()]
			if mundo.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return p
	return desde


func _guardar(i: int) -> void:
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.get_texture().get_image().save_png("%s/sola_%s_h%d_%d.png" % [carpeta, version, hora, i])
	print("foto ", i)

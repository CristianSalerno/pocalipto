extends SceneTree
## Fotos de las bicis abandonadas del barrio (apoyadas en paredes y vallas, o tiradas), de día.
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/pruebas_bici/capturar_abandonadas.gd -- CARPETA

var carpeta := "/tmp/bicis_abandonadas"
var n := 0
var mundo: Node = null
var bicis: Array = []
var foto := 0
const FOTOS := 6


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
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
			capa.visible = false
		# Las apoyadas primero, después las tiradas
		for b in get_nodes_in_group("bicis"):
			if b.apoyada != 0.0:
				bicis.append(b)
		for b in get_nodes_in_group("bicis"):
			if b.tumbada != 0.0:
				bicis.append(b)
		print("bicis: ", bicis.size())
	if n >= 60 and n % 25 == 0 and foto < mini(FOTOS, bicis.size()):
		var b: Node3D = bicis[foto * maxi(1, bicis.size() / FOTOS)] if foto < FOTOS - 1 else bicis[bicis.size() - 1]
		mundo.jugador.global_position = b.global_position + Vector3(5, 0, 5)
		var cam: Camera3D = mundo.camara
		mundo.set_process(false)
		var t := b.global_transform
		var lado := 1.0 if b.apoyada <= 0.0 else -1.0  # desde el lado que no da a la pared
		var p := b.global_position + t.basis.x.normalized() * 1.9 * lado + Vector3(0, 1.5, 0) + t.basis.z * 0.6
		cam.global_position = p
		cam.look_at(b.global_position + Vector3(0, 0.45, 0), Vector3.UP)
		cam.fov = 50.0
		RenderingServer.frame_post_draw.connect(_guardar.bind(foto, str(b.name)), CONNECT_ONE_SHOT)
		foto += 1
	if foto >= mini(FOTOS, bicis.size()) and n > 60 + 25 * FOTOS + 10:
		quit()
	return false


func _guardar(i: int, nombre: String) -> void:
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.get_texture().get_image().save_png("%s/abandonada_%d_%s.png" % [carpeta, i, nombre])
	print("foto ", i)

extends SceneTree
## Fotos de cómo agarra Guido el celular (P3-84) desde varios ángulos, sin robar el foco ni el ratón:
##   QUIETO_MAX=120 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/pruebas_celular/capturar_agarre.gd -- _capturas_celular/ hd
##   (con el Guido viejo: POCALIPTO_GUIDO_VIEJO=1 ... -- _capturas_celular/ viejo)
## Deja <carpeta>agarre_<nombre>_<vista>.png: frente, costado, arriba (más cerca que la cámara del juego),
## mano (de cerca), juego (la cámara del juego) y primera (primera persona).
## La primera persona se pone con el "atrapa-ratón" (scripts/raton_fp.gd) APAGADO: no te quita el ratón.

var n := 0
var mundo: Node = null
var carpeta := "_capturas_celular/"
var nombre := "hd"
var foto: Camera3D
var vistas := ["frente", "costado", "arriba", "mano", "ojos", "juego", "primera"]
var i_vista := -1
var espera := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
	if args.size() >= 2:
		nombre = args[1]
	if args.size() >= 3 and args[2] == "rapido":
		vistas = ["frente", "costado", "mano", "ojos", "arriba"]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 14
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null or mundo.get("movil") == null:
		return false
	var cel: Node = mundo.movil
	if n < 420:
		return false
	if n == 420:
		mundo.reloj.minutos_por_segundo = 0.0
		mundo.clima.fijo = true
		mundo.depuracion.inmortal = true
		mundo.raton_fp.process_mode = Node.PROCESS_MODE_DISABLED  # nunca atrapar el ratón
		cel.alternar()
		foto = Camera3D.new()
		mundo.add_child(foto)
		return false
	if not mundo.primera_persona:
		cel.visible = false  # solo el muñeco (la pantalla grande se ve en las otras capturas)
	espera += 1
	if espera < 40:
		return false
	espera = 0
	i_vista += 1
	if i_vista >= vistas.size():
		print("AGARRE: FOTOS HECHAS (celular_t = %.2f)" % mundo.jugador.celular_t)
		quit(0)
		return false
	var j: Node3D = mundo.jugador
	var delante := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var derecha := Vector3(-delante.z, 0, delante.x)
	var p := j.global_position
	var vista: String = vistas[i_vista]
	match vista:
		"frente":
			_poner(p + delante * 1.6 + derecha * 0.25 + Vector3(0, 1.5, 0), p + Vector3(0, 1.3, 0), 40.0)
		"costado":
			_poner(p + derecha * 1.6 + delante * 0.3 + Vector3(0, 1.45, 0), p + Vector3(0, 1.3, 0) + delante * 0.2, 40.0)
		"arriba":
			_poner(p - delante * 1.2 + derecha * 0.4 + Vector3(0, 3.6, 0), p + Vector3(0, 1.1, 0) + delante * 0.2, 40.0)
		"mano":
			var m: Node3D = j._celular_mano
			var c := m.global_position
			_poner(c + delante * 0.45 + derecha * 0.25 + Vector3(0, 0.1, 0), c, 35.0)
		"ojos":  # desde detrás de la cabeza, por encima del hombro: lo que ve él
			var cab: Node3D = j.modelo.find_child("Cabeza", true, false)
			var o := (cab.global_position if cab else p + Vector3(0, 1.6, 0)) + Vector3(0, 0.3, 0) - delante * 0.25 + derecha * 0.4
			_poner(o, j._celular_mano.global_position, 35.0)
		"juego":
			foto.current = false
			mundo.camara.current = true
		"primera":
			if not mundo.primera_persona:
				foto.current = false
				mundo.cambiar_vista()
				espera = -60  # que suba el móvil y se coloque
				i_vista -= 1
				return false
	var archivo: String = carpeta + "agarre_%s_%s.png" % [nombre, vista]
	RenderingServer.frame_post_draw.connect(func():
		root.get_texture().get_image().save_png(archivo), CONNECT_ONE_SHOT)
	return false


func _poner(desde: Vector3, hacia: Vector3, fov: float) -> void:
	foto.global_position = desde
	foto.look_at(hacia)
	foto.fov = fov
	foto.current = true

extends SceneTree
## CAPTURAS DE LOS CAMINOS DE TIERRA: pone a Guido sobre un camino, con la cámara normal de
## arriba, y guarda una captura en PNG. Sirve para comparar el estilo viejo con el nuevo.
##
## Uso (con ventana, sin tomar el foco ni el ratón):
##   tools/caminos/capturar_todas.sh _capturas_caminos
## o una sola:
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/caminos/capturar.gd -- SITUACION salida.png [viejo] [noche] [alternar]
##
## Situaciones:
##   recto  tramo recto del sendero de la bici
##   borde  el borde del sendero, de cerca
##   cruce  la curva más cerrada del sendero (donde antes se pisaban los rectángulos)
##   vereda el caminito de casillas del barrio, de la puerta a la acera
##   alto   tramo recto con la cámara lo más alta posible

const FOTOGRAMA_CAPTURA := 110

var situacion := "recto"
var viejo := false
var noche := false
var salida := "captura.png"
var n := 0
var mundo: Node = null
var hecho := false
var sitio := Vector3.ZERO


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		situacion = args[0]
	if args.size() >= 2:
		salida = args[1]
	viejo = "viejo" in args
	noche = "noche" in args
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.calidad_alta = true
	ajustes.caminos_nuevos = not viejo
	ajustes.hora_inicio = 23 if noche else 12
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if n == 2:
		_preparar()
	if n > 2:
		_cada_fotograma()
	if n == 40 and "alternar" in OS.get_cmdline_user_args():
		# Prueba del interruptor de F2 en marcha: cambia de estilo a mitad de la prueba
		var ajustes = root.get_node("Ajustes")
		ajustes.caminos_nuevos = not ajustes.caminos_nuevos
		mundo.aplicar_estilo_caminos()
		print("caminos: cambiado a ", "nuevo" if ajustes.caminos_nuevos else "viejo")
	if n == FOTOGRAMA_CAPTURA and not hecho:
		hecho = true
		RenderingServer.frame_post_draw.connect(_guardar, CONNECT_ONE_SHOT)
	return false


func _guardar() -> void:
	var imagen := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(salida.get_base_dir())
	imagen.save_png(salida)
	print("captura guardada: ", salida)
	print("ratón atrapado: ", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	quit()


func _preparar() -> void:
	var m = mundo
	var j = m.jugador
	m.reloj.minutos_por_segundo = 0.0
	m.reloj.minutos = (23.0 if noche else 12.0) * 60.0
	m.clima.poner("despejado", 300)
	for grupo in ["supervivientes", "enemigos"]:
		for x in get_nodes_in_group(grupo):
			x.queue_free()
	m.vinetas_vistas.append("fabrica")
	for x in ["vertedero", "cisterna", "crater"]:
		m.vinetas_vistas.append("zona_" + x)
	for l in ["gasolinera", "granja", "pueblo"]:
		m.vinetas_vistas.append("lugar_" + l)
	if situacion == "vereda":
		# La casilla de salida (P) está en medio del caminito: un paso al lado para verlo
		sitio = j.global_position + Vector3(1.2, 0, 0.3)
		m.zoom = 0.8
	else:
		# El mismo sendero que la intro de la bici (mundo_3d.gd, _empezar_intro)
		var g: Vector3 = m.fabrica.entrada()
		var cz: float = g.z + 2.5
		var puntos := PackedVector2Array([Vector2(g.x - 390, cz - 30), Vector2(g.x - 300, cz - 44), Vector2(g.x - 215, cz - 30),
			Vector2(g.x - 140, cz - 36), Vector2(g.x - 75, cz - 14), Vector2(g.x - 40, cz - 1), Vector2(g.x, cz - 1)])
		m.mundo_grande.poner_camino(puntos)
		var p := Vector2.ZERO
		match situacion:
			"recto":
				p = puntos[2].lerp(puntos[3], 0.5)
				m.zoom = 1.0
			"alto":  # vista desde lo más alto que deja la cámara
				p = puntos[2].lerp(puntos[3], 0.5)
				m.zoom = 1.6
			"borde":
				var a := puntos[2]
				var b := puntos[3]
				var lado := (b - a).normalized().orthogonal()
				p = a.lerp(b, 0.5) + lado * 1.3
				m.zoom = ZOOM_CERCA
			"cruce":
				p = _curva_mas_cerrada(puntos) + Vector2(1.5, 1.5)
				m.zoom = 1.0
		sitio = Vector3(p.x, 0, p.y)
		if m.mundo_grande.get("relieve"):  # con lomas, a la altura del suelo (si no, queda enterrado)
			sitio.y = m.mundo_grande.relieve.pisable(p.x, p.y)
	j.global_position = sitio
	j.mirando = PI * 0.8
	if m.mundo_grande:
		m.mundo_grande.crear_todo_ya()


const ZOOM_CERCA := 0.55


func _curva_mas_cerrada(puntos: PackedVector2Array) -> Vector2:
	var mejor := 1
	var giro_max := 0.0
	for i in range(1, puntos.size() - 1):
		var giro := absf((puntos[i] - puntos[i - 1]).angle_to(puntos[i + 1] - puntos[i]))
		if giro > giro_max:
			giro_max = giro
			mejor = i
	return puntos[mejor]


func _cada_fotograma() -> void:
	var m = mundo
	m.hud.visible = false
	if m.get("tutorial") and m.tutorial:
		m.tutorial.visible = false
	for x in get_nodes_in_group("enemigos"):
		x.queue_free()
	m.jugador.global_position = sitio
	m.jugador.velocity = Vector3.ZERO
	# Que ninguna tecla de fuera abra la mochila, y la cámara ya puesta (no volando desde el barrio)
	if m.ventana_inventario.abierta:
		m.ventana_inventario.alternar()
	if n < 40:
		m._colocar_camara(10.0)

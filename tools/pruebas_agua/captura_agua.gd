extends SceneTree
## CAPTURAS DEL AGUA (con ventana, hace falta dibujar):
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/pruebas_agua/captura_agua.gd -- SITUACION salida.png
## Situaciones: fuente_dia (la fuente vacía), fuente_dentro (con el jugador dentro y un infectado
##              fuera), fuente_noche, fuente_cerca (más zoom), lago (la orilla de un lago),
##              mojado (el jugador recién salido del agua).

const FOTOGRAMA := 110

var situacion := "fuente_dia"
var salida := "agua.png"
var n := 0
var mundo: Node
var fuente: Node3D
var hecho := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		situacion = args[0]
	if args.size() >= 2:
		salida = args[1]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = true
	ajustes.intro = false
	ajustes.calidad_alta = true
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if n == 3:
		_preparar()
	if n > 3:
		mundo.hud.visible = situacion == "mojado"
		if mundo.get("tutorial") and mundo.tutorial:
			mundo.tutorial.visible = false
		for x in get_nodes_in_group("supervivientes"):
			x.queue_free()
		if situacion == "fuente_dentro" and n % 10 == 0:
			for e in get_nodes_in_group("enemigos"):
				e.estado = "perseguir"
				e.tiempo_sin_ver = 0.0
		if situacion == "mojado" and n == 60:
			mundo.jugador.global_position = fuente.global_position + Vector3(0, 0, 6.2)
	if n == (260 if situacion == "mojado" else FOTOGRAMA) and not hecho:
		hecho = true
		RenderingServer.frame_post_draw.connect(_guardar, CONNECT_ONE_SHOT)
	return false


func _preparar() -> void:
	var m = mundo
	var j = m.jugador
	m.reloj.minutos_por_segundo = 0.0
	m.reloj.minutos = (23.0 if situacion == "fuente_noche" else 11.5) * 60.0
	m.clima.poner("despejado", 300)
	m.vinetas_vistas.append("fabrica")
	for x in ["vertedero", "cisterna", "crater"]:
		m.vinetas_vistas.append("zona_" + x)
	for l in ["gasolinera", "granja", "pueblo"]:
		m.vinetas_vistas.append("lugar_" + l)
	for x in get_nodes_in_group("enemigos"):
		x.queue_free()
	fuente = get_nodes_in_group("fuentes")[0]
	m.zoom = 0.8
	match situacion:
		"fuente_dia", "fuente_noche":
			j.global_position = fuente.global_position + Vector3(2.0, 0, 6.0)
		"fuente_cerca":
			j.global_position = fuente.global_position + Vector3(-2.4, 0, 1.2)
			m.zoom = 0.55
		"fuente_dentro":
			j.global_position = fuente.global_position + Vector3(-2.2, 0, 1.5)
			m.zoom = 0.65
			m.crear_enemigo(fuente.global_position + Vector3(-6.5, 0, 2.0))
			m.crear_enemigo(fuente.global_position + Vector3(-5.5, 0, -2.0))
		"mojado":
			j.global_position = fuente.global_position + Vector3(-1.4, 0, 1.0)
			m.zoom = 0.5
		"lago":
			var mg = m.mundo_grande
			for radio in range(150, 2500, 25):
				var hecho_lago := false
				for k in 48:
					var a := TAU * k / 48.0
					var p: Vector3 = mg.centro + Vector3(cos(a), 0, sin(a)) * radio
					if mg.agua_en(p.x, p.z).x > 0.55 and mg.agua_en(p.x, p.z).x < 0.75:
						j.global_position = p
						hecho_lago = true
						break
				if hecho_lago:
					break
			m.zoom = 0.9
			mg.crear_todo_ya()


func _guardar() -> void:
	var imagen := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(salida.get_base_dir())
	imagen.save_png(salida)
	print("captura guardada: ", salida)
	quit()

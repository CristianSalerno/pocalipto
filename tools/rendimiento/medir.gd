extends SceneTree
## MEDIR RENDIMIENTO: abre la partida en una situación fija y mide los fps durante unos segundos.
## Sirve para comparar "antes" y "después" de un cambio de rendimiento.
##
## Uso (con ventana, porque hace falta dibujar de verdad):
##   tools/rendimiento/godot_quieto.sh --path . -s res://tools/rendimiento/medir.gd -- SITUACION ESCALA salida.json
## o todo de golpe con tools/rendimiento/medir_todo.sh CARPETA
##
## SITUACION: noche (en la calle, al lado de una farola, 23:00), dia (13:00) campo o bosque (13:00, en el campo
##   abierto a unos 300 m del barrio, mirando hacia lomas y árboles: para los lotes de MUNDO_VIVO.md)
## ESCALA: tamaño al que se dibuja el 3D respecto a la ventana de prueba (2560×1440 píxeles):
##   2.0 = 5120×2880 (lo que pasaba en el monitor 5K a pantalla completa)
##   0.75 = 1920×1080 (FHD de verdad)
##   "ajustes" = no se toca: decide el juego (Ajustes.resolucion)
## QUITAR (opcional): efectos que se apagan para ver cuánto cuestan, separados por comas:
##   (o una mejora del mundo vivo: pasto, plantas, suelo, relieve...)
##   ssao, ssil, msaa, msaa4 (pasar de MSAA 4x a 2x), vol (niebla volumétrica), dof (desenfoque), glow, sombras (de farolas y lámparas), sol

const ANCHO := 2560
const ALTO := 1440
const CALENTAR := 5.0  # segundos para que se asienten sombras y niebla antes de medir
const MEDIR := 8.0  # segundos de medición

var situacion := "noche"
var escala := "ajustes"
var salida := "medicion.json"
var quitar: PackedStringArray = []
var mundo: Node = null
var preparado := false
var _terminando := false
var t_inicio := 0.0
var ultimo_us := 0
var tiempos: Array[float] = []  # milisegundos de cada fotograma
var gpu: Array[float] = []
var cpu: Array[float] = []
var llamadas: Array[float] = []
var primitivas: Array[float] = []
var objetos: Array[float] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		situacion = args[0]
	if args.size() >= 2:
		escala = args[1]
	if args.size() >= 3:
		salida = args[2]
	if args.size() >= 4:
		quitar = args[3].split(",", false)
	# Sin sincronía vertical: así se ve cuántos fps da de verdad (si no, se queda en 60)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(ANCHO, ALTO))
	var pantalla := DisplayServer.window_get_current_screen()
	DisplayServer.window_set_position(DisplayServer.screen_get_usable_rect(pantalla).position)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.pantalla_completa = false
	ajustes.calidad_alta = not OS.get_environment("CALIDAD") in ["baja", "muy_baja"]
	ajustes.muy_baja = OS.get_environment("CALIDAD") == "muy_baja"  # CALIDAD=baja mide el modo para PC lentas
	ajustes.hora_inicio = 23 if situacion == "noche" else 13
	if situacion in ["campo", "bosque"]:
		ajustes.mapa_aleatorio = true
		OS.set_environment("POCALIPTO_SEMILLA", "4242")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if not preparado:
		_preparar()
		preparado = true
		t_inicio = Time.get_ticks_msec() / 1000.0
		return false
	if escala != "ajustes":
		root.scaling_3d_scale = float(escala)
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	_quitar_efectos()
	var ahora := Time.get_ticks_usec()
	var t := Time.get_ticks_msec() / 1000.0 - t_inicio
	if t > CALENTAR and ultimo_us > 0 and not _terminando:
		tiempos.append((ahora - ultimo_us) / 1000.0)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		cpu.append((Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0)
		llamadas.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		primitivas.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		objetos.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	ultimo_us = ahora
	if t > CALENTAR + MEDIR and not _terminando:
		_terminando = true
		_guardar()
		# Con POCALIPTO_CAPTURA=ruta.png guarda también una captura (para ver que todo se ve bien)
		var captura := OS.get_environment("POCALIPTO_CAPTURA")
		if captura != "":
			RenderingServer.frame_post_draw.connect(func():
				root.get_texture().get_image().save_png(captura)
				quit(), CONNECT_ONE_SHOT)
		else:
			quit()
	return false


func _preparar() -> void:
	var m = mundo
	var j = m.jugador
	m.reloj.minutos_por_segundo = 0.0  # el tiempo quieto
	m.reloj.minutos = (23.0 if situacion == "noche" else 13.0) * 60.0
	m.clima.poner("despejado", 300)
	m.vinetas_vistas.append("fabrica")
	for x in ["vertedero", "cisterna", "crater"]:
		m.vinetas_vistas.append("zona_" + x)
	for l in ["gasolinera", "granja", "pueblo"]:
		m.vinetas_vistas.append("lugar_" + l)
	if situacion in ["campo", "bosque"]:
		_ir_al_campo(["pradera", "bosque"] if situacion == "campo" else ["bosque"])
		return
	var farola := _farola_cerca(j.global_position)
	if farola:
		j.global_position = farola.global_position + Vector3(1.6, -farola.global_position.y, 1.2)
		j.mirando = PI * 0.75
	m.zoom = 0.85


## Al campo: el primer punto de pradera o bosque a 300 m del barrio (siempre el mismo con el mapa fijo).
func _ir_al_campo(biomas: Array) -> void:
	var mg: Node = mundo.mundo_grande
	if mg == null:
		return
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	var destino: Vector3 = mg.centro + Vector3(300, 0, 0)
	for a in 36:
		var p: Vector3 = mg.centro + Vector3(cos(a * TAU / 36.0), 0, sin(a * TAU / 36.0)) * 300.0
		if mg.bioma(p.x, p.z) in biomas and not mg.en_carretera(p.x, p.z, 10.0):
			destino = p
			break
	mundo.depuracion.inmortal = true
	mundo.depuracion.teletransportar(destino)
	mundo.jugador.mirando = PI * 0.25
	mundo.zoom = 0.85


func _quitar_efectos() -> void:
	if quitar.is_empty():
		return
	var m = mundo
	if "ssao" in quitar: m.entorno.ssao_enabled = false
	if "ssil" in quitar: m.entorno.ssil_enabled = false
	if "vol" in quitar: m.entorno.volumetric_fog_enabled = false
	if "glow" in quitar: m.entorno.glow_enabled = false
	if "dof" in quitar: m.atributos_camara.dof_blur_far_enabled = false
	if "msaa" in quitar: root.msaa_3d = Viewport.MSAA_DISABLED
	if "msaa4" in quitar: root.msaa_3d = Viewport.MSAA_2X  # de 4x a 2x
	if "sol" in quitar:
		m.sol.shadow_enabled = false
		m.luna.shadow_enabled = false
	var vivo := root.get_node("MundoVivo")
	for clave in quitar:  # mejoras del mundo vivo (MundoVivo.NOMBRES): pasto, plantas, suelo...
		if vivo.activas.has(clave) and vivo.on(clave):
			vivo.poner(clave, false)
	if "sombras" in quitar:
		for luz in root.find_children("*", "Light3D", true, false):
			if not luz is DirectionalLight3D:
				luz.shadow_enabled = false


func _farola_cerca(desde: Vector3) -> Node3D:
	var mejor: Node3D = null
	for f in get_nodes_in_group("farolas"):
		if mejor == null or f.global_position.distance_to(desde) < mejor.global_position.distance_to(desde):
			mejor = f
	return mejor


func _media(a: Array[float]) -> float:
	if a.is_empty():
		return 0.0
	var s := 0.0
	for x in a:
		s += x
	return s / a.size()


func _guardar() -> void:
	var ordenados := tiempos.duplicate()
	ordenados.sort()
	var peor_1 := 0.0
	if not ordenados.is_empty():
		peor_1 = ordenados[int(ordenados.size() * 0.99)]
	var ms := _media(tiempos)
	var tam_3d := Vector2(root.size) * root.scaling_3d_scale
	var datos := {
		"situacion": situacion,
		"escala": escala,
		"quitado": ",".join(quitar),
		"ventana": "%dx%d" % [root.size.x, root.size.y],
		"dibujo_3d": "%dx%d" % [int(tam_3d.x), int(tam_3d.y)],
		"fps": snappedf(1000.0 / ms, 0.1) if ms > 0 else 0.0,
		"fps_1_peor": snappedf(1000.0 / peor_1, 0.1) if peor_1 > 0 else 0.0,
		"ms_fotograma": snappedf(ms, 0.01),
		"ms_gpu": snappedf(_media(gpu), 0.01),
		"ms_cpu_scripts": snappedf(_media(cpu), 0.01),
		"llamadas_dibujo": int(_media(llamadas)),
		"primitivas": int(_media(primitivas)),
		"objetos": int(_media(objetos)),
		"fotogramas": tiempos.size(),
	}
	DirAccess.make_dir_recursive_absolute(salida.get_base_dir())
	var f := FileAccess.open(salida, FileAccess.WRITE)
	f.store_string(JSON.stringify(datos, "  "))
	f.close()
	print("MEDICION ", JSON.stringify(datos))

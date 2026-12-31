extends SceneTree
## MEDIR TIRONES: mueve al jugador en línea recta por el mundo (como si fuera en coche) y apunta
## cuánto tarda cada fotograma. Sirve para ver los "congelamientos" de cuando aparecen cosas nuevas
## (parcelas de campo, infectados, coches, lugares) y para comparar antes y después.
##
## Uso (con ventana, porque hace falta dibujar de verdad):
##   tools/rendimiento/godot_quieto.sh --disable-vsync --path . -s res://tools/rendimiento/medir_recorrido.gd -- RUTA HORA salida.json
##
## RUTA (el caso que se mide):
##   este / oeste / norte / sur: sale del centro del barrio hacia ese lado, recto
##   barrio: vuelta en círculo por las calles · quieto: sin moverse
##   horda: quieto en el barrio y sale la horda más grande que permite el juego
##   coche / coche_fp: sube al coche más cercano (faros de noche) y va hacia el este (fp = primera persona)
##   fp: a pie en primera persona hacia el este (sin atrapar el ratón)
##   zoom: vuelta por el barrio con la cámara de arriba alejada al máximo
##   pueblo / gasolinera / granja: vuelta alrededor de ese lugar · bosque: recto por el bosque más cercano
## HORA: dia (13:00) o noche (23:00)
## Variables de entorno: VELOCIDAD (m/s, 22 de fábrica = coche rápido), SEGUNDOS (40), CLIMA (despejado),
##   PANTALLA_COMPLETA=1 (ventana sin bordes que llena la pantalla, sin robar el foco: cuesta lo mismo
##   que la pantalla completa de macOS sin cambiar de escritorio)
##
## Lo que apunta:
##   fps medio, peor 1 % y peor 0,1 %, el fotograma más lento, y los TIRONES: fotogramas de más de
##   25 ms (se notan) y de más de 50 ms (congelamiento), con qué cambió en ese momento
##   (parcelas, infectados, nodos).

const ANCHO := 2560
const ALTO := 1440
const CALENTAR := 4.0
const TIRON_MS := 25.0
const CONGELADO_MS := 50.0

var ruta := "este"
var hora := "dia"
var salida := "recorrido.json"
var velocidad := 22.0
var segundos := 40.0
var clima := "despejado"
var mundo: Node = null
var preparado := false
var _terminando := false
var _avisado := false
var t_inicio := 0.0
var ultimo_us := 0
var tiempos: Array[float] = []
var tirones: Array = []
var _parcelas := 0
var _fisicas := 0
var _enemigos := 0
var _nodos := 0
var _direccion := Vector3.RIGHT
var _llamadas: Array[float] = []
var _objetos: Array[float] = []
var _primitivas: Array[float] = []
var _gpu: Array[float] = []
var _proceso: Array[float] = []  # ms de scripts (_process) por fotograma
var _fisica: Array[float] = []  # ms de física (_physics_process) por paso


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		ruta = args[0]
	if args.size() >= 2:
		hora = args[1]
	if args.size() >= 3:
		salida = args[2]
	if OS.get_environment("VELOCIDAD") != "":
		velocidad = float(OS.get_environment("VELOCIDAD"))
	if OS.get_environment("SEGUNDOS") != "":
		segundos = float(OS.get_environment("SEGUNDOS"))
	if OS.get_environment("CLIMA") != "":
		clima = OS.get_environment("CLIMA")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var pantalla := DisplayServer.window_get_current_screen()
	if OS.get_environment("PANTALLA_COMPLETA") != "":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_size(DisplayServer.screen_get_size(pantalla))
		DisplayServer.window_set_position(DisplayServer.screen_get_position(pantalla))
	else:
		DisplayServer.window_set_size(Vector2i(ANCHO, ALTO))
		DisplayServer.window_set_position(DisplayServer.screen_get_usable_rect(pantalla).position)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.pantalla_completa = false
	ajustes.calidad_alta = not OS.get_environment("CALIDAD") in ["baja", "muy_baja"]
	ajustes.muy_baja = OS.get_environment("CALIDAD") == "muy_baja"  # CALIDAD=baja mide el modo para PC lentas
	ajustes.hora_inicio = 23 if hora == "noche" else 13
	# APAGAR=reparto,barrio... apaga esas mejoras de rendimiento (Ajustes.ahorro) para comparar
	for clave in OS.get_environment("APAGAR").split(",", false):
		if ajustes.ahorro.has(clave):
			ajustes.ahorro[clave] = false
		else:
			push_error("APAGAR: no existe la mejora " + clave)
	if OS.get_environment("PLACA_FLOJA") != "":  # 1.5, 2...: dibuja de más, para imitar una placa de video floja
		ajustes.escala_prueba = float(OS.get_environment("PLACA_FLOJA"))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if mundo.has_method("precalentando") and mundo.precalentando():
		return false  # aún con la pantalla de carga (preparando sombreadores)
	if not preparado:
		_preparar()
		preparado = true
		t_inicio = Time.get_ticks_msec() / 1000.0
		return false
	var ahora := Time.get_ticks_usec()
	var t := Time.get_ticks_msec() / 1000.0 - t_inicio
	var j = mundo.jugador
	# Una foto justo antes de empezar a moverse (para comparar antes/después y ver que se ve igual)
	if t > CALENTAR - 1.5 and not _foto_hecha:  # (guardar la foto tarda ~300 ms: bien antes de medir)
		_foto_hecha = true
		if OS.get_environment("FOTOS") != "":
			root.get_texture().get_image().save_png(salida.get_basename() + ".png")
	if t > CALENTAR:
		_mover(j, delta, t - CALENTAR)
	if t > CALENTAR and not _avisado and EngineDebugger.is_active():
		_avisado = true
		EngineDebugger.send_message("medir:empieza", [])  # (perfilador.gd)
	if t > CALENTAR and ultimo_us > 0 and not _terminando:
		var ms := (ahora - ultimo_us) / 1000.0
		tiempos.append(ms)
		_llamadas.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		_objetos.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		_primitivas.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		_proceso.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		_fisica.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		var estado := _estado()
		if ms > TIRON_MS:
			tirones.append({
				"t": snappedf(t - CALENTAR, 0.01),
				"ms": snappedf(ms, 0.1),
				"parcelas": estado[0] - _parcelas,
				"fisicas": estado[1] - _fisicas,
				"enemigos": estado[2] - _enemigos,
				"nodos": estado[3] - _nodos,
				"x": snappedf(j.global_position.x, 1.0),
				"z": snappedf(j.global_position.z, 1.0),
			})
		_parcelas = estado[0]
		_fisicas = estado[1]
		_enemigos = estado[2]
		_nodos = estado[3]
	elif t <= CALENTAR:
		var estado := _estado()
		_parcelas = estado[0]
		_fisicas = estado[1]
		_enemigos = estado[2]
		_nodos = estado[3]
	ultimo_us = ahora
	if t > CALENTAR + segundos and not _terminando:
		_terminando = true
		_guardar()
		if EngineDebugger.is_active():
			EngineDebugger.send_message("medir:termina", [])
			create_timer(1.5).timeout.connect(quit)
		else:
			quit()
	return false


## 31/12/2026: los ajustes guardados se cargan DESPUÉS de abrir la ventana y volvían a poner la sincronía
## vertical: toda medida quedaba topada en los Hz de la pantalla (60 en una PC, 120 en la Mac).
func _sin_tope() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.vsync = false
	ajustes.limite_fps = 0
	if ajustes.escala_prueba != 1.0:
		ajustes.ajustar_3d()
		root.msaa_3d = Viewport.MSAA_8X
		print("PLACA FLOJA: 3D a %s, ventana %s, escala %.2f" % [ajustes.tamano_3d(), root.size, root.scaling_3d_scale])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0


func _estado() -> Array:
	var mg = mundo.get("mundo_grande")
	var parcelas := 0
	var fisicas := 0
	if mg:
		parcelas = mg.parcelas.size()
		fisicas = mg.con_fisica.size()
	return [parcelas, fisicas, get_nodes_in_group("enemigos").size(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]


func _preparar() -> void:
	_sin_tope()
	# LENTO=1: a partir de aquí (ya cargado), como una PC lenta: macOS deja este proceso solo en
	# los núcleos de bajo consumo. Así no hay que esperar cinco minutos a que cargue despacio.
	if OS.get_environment("LENTO") != "":
		OS.execute("/usr/sbin/taskpolicy", ["-b", "-p", str(OS.get_process_id())])
	var m = mundo
	m.reloj.minutos_por_segundo = 0.0
	m.reloj.minutos = (23.0 if hora == "noche" else 13.0) * 60.0
	m.clima.poner(clima, 300)
	m.vinetas_vistas.append("fabrica")
	for x in ["vertedero", "cisterna", "crater"]:
		m.vinetas_vistas.append("zona_" + x)
	for l in ["gasolinera", "granja", "pueblo"]:
		m.vinetas_vistas.append("lugar_" + l)
	match ruta:
		"oeste": _direccion = Vector3.LEFT
		"norte": _direccion = Vector3.FORWARD
		"sur": _direccion = Vector3.BACK
		_: _direccion = Vector3.RIGHT
	var j: Node3D = m.jugador
	match ruta:
		"pueblo", "gasolinera", "granja":
			for l in m.get_tree().get_nodes_in_group("lugares"):
				if l.nombre() == ruta:
					_poner(j, l.global_position + l.global_basis.z * 30.0)
		"bosque":
			_poner(j, _buscar_bioma("bosque"))
		"zoom":
			m.zoom = m.ZOOM_MAX
	_quitar_efectos(OS.get_environment("QUITAR").split(",", false))
	if ruta in ["fp", "coche_fp"]:
		# Primera persona SIN atrapar el ratón (raton_fp.gd lo atraparía): se apaga antes de cambiar
		m.raton_fp.process_mode = Node.PROCESS_MODE_DISABLED
		m.cambiar_vista()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if ruta.begins_with("coche"):
		var mejor: Node3D = null
		for c in m.get_tree().get_nodes_in_group("vehiculos"):
			if mejor == null or c.global_position.distance_to(j.global_position) < mejor.global_position.distance_to(j.global_position):
				mejor = c
		if mejor:
			mejor.averia = ""
			mejor.collision_mask = 0
			mejor.collision_layer = 0
			mejor.global_position = Vector3(j.global_position.x, 0, j.global_position.z)
			mejor.rotation.y = -PI / 2.0  # el morro mirando al este
			m.subir_al_coche(mejor)
			_coche = mejor


var _coche: Node3D = null
var _foto_hecha := false
var _horda_lanzada := false


## QUITAR=ssao,vol... apaga efectos para ver cuánto cuestan (como en medir.gd). "mitad" dibuja el
## 3D a la mitad de resolución: si así no sube, lo que frena es el procesador, no la tarjeta gráfica.
func _quitar_efectos(quitar: PackedStringArray) -> void:
	var m = mundo
	if "ssao" in quitar: m.entorno.ssao_enabled = false
	if "ssil" in quitar: m.entorno.ssil_enabled = false
	if "vol" in quitar: m.entorno.volumetric_fog_enabled = false
	if "glow" in quitar: m.entorno.glow_enabled = false
	if "dof" in quitar: m.atributos_camara.dof_blur_far_enabled = false
	if "msaa" in quitar: root.msaa_3d = Viewport.MSAA_DISABLED
	if "mitad" in quitar: root.scaling_3d_scale *= 0.5
	if "vol48" in quitar: RenderingServer.environment_set_volumetric_fog_volume_size(48, 48)
	if "vol32" in quitar: RenderingServer.environment_set_volumetric_fog_volume_size(32, 48)
	if "ssao_bajo" in quitar: RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 50, 300)
	if "sombra_dura" in quitar: RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
	if "sol" in quitar:
		m.sol.shadow_enabled = false
		m.luna.shadow_enabled = false
	if "sombras" in quitar:
		for luz in root.find_children("*", "Light3D", true, false):
			if not luz is DirectionalLight3D:
				luz.shadow_enabled = false
	# También las mejoras del mundo vivo (pasto, plantas...) y las de F2 (Fisica: arboles_nuevos...)
	var vivo := root.get_node("MundoVivo")
	var fisica := root.get_node("Fisica")
	for clave in quitar:
		if vivo.activas.has(clave):
			vivo.poner(clave, false)
		elif fisica.activas.has(clave):
			fisica.poner(clave, false)


func _poner(j: Node3D, p: Vector3) -> void:
	p.y = 0.0
	j.global_position = p


func _buscar_bioma(tipo: String) -> Vector3:
	var mg = mundo.mundo_grande
	var j: Vector3 = mundo.jugador.global_position
	for r in range(40, 4000, 25):
		for a in 24:
			var p := j + Vector3(cos(a * TAU / 24.0), 0, sin(a * TAU / 24.0)) * r
			if mg.bioma(p.x, p.z) == tipo and mg.bioma(p.x + 40, p.z) == tipo:
				return p
	return j


func _mover(j: Node3D, delta: float, t: float) -> void:
	# El jugador no choca mientras se mide: va recto, como un coche por la carretera
	if j is CollisionObject3D and j.collision_mask != 0 and _coche == null:
		j.collision_mask = 0
		j.collision_layer = 0
	if ruta == "horda" and not _horda_lanzada:
		_horda_lanzada = true
		mundo.noches_con_horda = 99  # la más grande que permite el juego
		mundo.tope_enemigos = 999  # aunque ya haya muchos infectados en el campo
		mundo._lanzar_horda()
	if ruta in ["quieto", "horda"]:
		return
	if _coche:
		_coche.global_position += _direccion * velocidad * minf(delta, 0.05)
		_coche.global_position.y = 0.0
		_coche.set("velocidad", 0.0)
		return
	if ruta in ["barrio", "zoom", "pueblo", "gasolinera", "granja"]:
		# Una vuelta en círculo de 30 m de radio alrededor de donde empieza
		var centro: Vector3 = j.get_meta("centro_medida", j.global_position)
		j.set_meta("centro_medida", centro)
		var a := t * velocidad / 30.0
		j.global_position = centro + Vector3(cos(a), 0, sin(a)) * 30.0 - Vector3(30, 0, 0)
		j.set("mirando", -a)
	else:
		j.global_position += _direccion * velocidad * minf(delta, 0.05)
		j.global_position.y = 0.0
		j.set("velocity", Vector3.ZERO)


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
	var n := ordenados.size()
	var ms := _media(tiempos)
	var p99: float = ordenados[int(n * 0.99)] if n > 0 else 0.0
	var p999: float = ordenados[mini(n - 1, int(n * 0.999))] if n > 0 else 0.0
	var peor: float = ordenados[n - 1] if n > 0 else 0.0
	var congelados := 0
	var ms_perdidos := 0.0
	for x in tirones:
		if x["ms"] > CONGELADO_MS:
			congelados += 1
		ms_perdidos += x["ms"]
	var peores := tirones.duplicate()
	peores.sort_custom(func(a, b): return a["ms"] > b["ms"])
	var datos := {
		"ruta": ruta,
		"vsync": DisplayServer.window_get_vsync_mode(),
		"pantalla_completa": OS.get_environment("PANTALLA_COMPLETA") != "",
		"apagadas": OS.get_environment("APAGAR"),
		"quitado": OS.get_environment("QUITAR"),
		"hora": hora,
		"clima": clima,
		"velocidad": velocidad,
		"segundos": segundos,
		"fps": snappedf(1000.0 / ms, 0.1) if ms > 0 else 0.0,
		"fps_1_peor": snappedf(1000.0 / p99, 0.1) if p99 > 0 else 0.0,
		"fps_01_peor": snappedf(1000.0 / p999, 0.1) if p999 > 0 else 0.0,
		"ms_peor_fotograma": snappedf(peor, 0.1),
		"tirones_25ms": tirones.size(),
		"congelados_50ms": congelados,
		"ms_en_tirones": snappedf(ms_perdidos, 1.0),
		"ms_gpu": snappedf(_media(_gpu), 0.01),
		"ms_proceso": snappedf(_media(_proceso), 0.01),
		"ms_fisica": snappedf(_media(_fisica), 0.01),
		"llamadas_dibujo": int(_media(_llamadas)),
		"objetos": int(_media(_objetos)),
		"primitivas": int(_media(_primitivas)),
		"fotogramas": n,
		"peores_15": peores.slice(0, 15),
		"fotogramas_ms": tiempos.map(func(x): return snappedf(x, 0.1)),
	}
	DirAccess.make_dir_recursive_absolute(salida.get_base_dir())
	var f := FileAccess.open(salida, FileAccess.WRITE)
	f.store_string(JSON.stringify(datos, "  "))
	f.close()
	print("RECORRIDO ", JSON.stringify(datos))

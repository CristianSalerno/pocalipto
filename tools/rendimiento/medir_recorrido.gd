extends SceneTree
## MEDIR TIRONES: mueve al jugador en línea recta por el mundo (como si fuera en coche) y apunta
## cuánto tarda cada fotograma. Sirve para ver los "congelamientos" de cuando aparecen cosas nuevas
## (parcelas de campo, infectados, coches, lugares) y para comparar antes y después.
##
## Uso (con ventana, porque hace falta dibujar de verdad):
##   tools/rendimiento/godot_quieto.sh --disable-vsync --path . -s res://tools/rendimiento/medir_recorrido.gd -- RUTA HORA salida.json
##
## RUTA: este / oeste / norte / sur (sale del centro del barrio hacia ese lado) o barrio (vuelta por las calles)
## HORA: dia (13:00) o noche (23:00)
## Variables de entorno: VELOCIDAD (m/s, 22 de fábrica = coche rápido), SEGUNDOS (40), CLIMA (despejado)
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
	DisplayServer.window_set_size(Vector2i(ANCHO, ALTO))
	var pantalla := DisplayServer.window_get_current_screen()
	DisplayServer.window_set_position(DisplayServer.screen_get_usable_rect(pantalla).position)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.pantalla_completa = false
	ajustes.calidad_alta = true
	ajustes.hora_inicio = 23 if hora == "noche" else 13
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if not preparado:
		_preparar()
		preparado = true
		t_inicio = Time.get_ticks_msec() / 1000.0
		return false
	var ahora := Time.get_ticks_usec()
	var t := Time.get_ticks_msec() / 1000.0 - t_inicio
	var j = mundo.jugador
	if t > CALENTAR:
		_mover(j, delta, t - CALENTAR)
	if t > CALENTAR and ultimo_us > 0 and not _terminando:
		var ms := (ahora - ultimo_us) / 1000.0
		tiempos.append(ms)
		_llamadas.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		_objetos.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		_primitivas.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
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
		quit()
	return false


func _estado() -> Array:
	var mg = mundo.get("mundo_grande")
	var parcelas := 0
	var fisicas := 0
	if mg:
		parcelas = mg.parcelas.size()
		fisicas = mg.con_fisica.size()
	return [parcelas, fisicas, get_nodes_in_group("enemigos").size(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]


func _preparar() -> void:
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


func _mover(j: Node3D, delta: float, t: float) -> void:
	# El jugador no choca mientras se mide: va recto, como un coche por la carretera
	if j is CollisionObject3D and j.collision_mask != 0:
		j.collision_mask = 0
		j.collision_layer = 0
	if ruta == "barrio":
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
		"llamadas_dibujo": int(_media(_llamadas)),
		"objetos": int(_media(_objetos)),
		"primitivas": int(_media(_primitivas)),
		"fotogramas": n,
		"peores_15": peores.slice(0, 15),
	}
	DirAccess.make_dir_recursive_absolute(salida.get_base_dir())
	var f := FileAccess.open(salida, FileAccess.WRITE)
	f.store_string(JSON.stringify(datos, "  "))
	f.close()
	print("RECORRIDO ", JSON.stringify(datos))

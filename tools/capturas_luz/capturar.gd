extends SceneTree
## CAPTURAS DE ILUMINACIÓN: abre la partida en una situación fija (hora, sitio, vista)
## y guarda una captura en PNG. Sirve para comparar la luz "antes" y "después" de un cambio.
##
## Uso (con ventana, porque hace falta dibujar de verdad):
##   godot --path . --fixed-fps 30 -s res://tools/capturas_luz/capturar.gd -- SITUACION salida.png
## o todas de golpe con tools/capturas_luz/capturar_todas.sh CARPETA
##
## Situaciones: calle_noche, linterna_fp, coche_faros, casa_lampara, campo_luna,
##              noche_niebla, atardecer, dia, amanecer, manana_niebla (08:15 con niebla),
##              dia_niebla (13:00 con niebla), dia_niebla_espesa (13:00, niebla espesa)

const HORAS := {
	"calle_noche": 23, "linterna_fp": 23, "coche_faros": 23, "casa_lampara": 23,
	"campo_luna": 1, "casa_dia": 13, "noche_niebla": 23, "atardecer": 20, "dia": 13, "charco_luna": 23, "porche": 23, "tormenta_dia": 9,
	"amanecer": 6, "manana_niebla": 8, "dia_niebla": 13, "dia_niebla_espesa": 13,
}
## Hora exacta (con minutos) de las situaciones que no caen en punto
const HORAS_EXACTAS := {"atardecer": 19.75, "amanecer": 6.5, "manana_niebla": 8.25}
## Clima de cada situación (las demás, despejado)
const CLIMAS := {"tormenta_dia": "tormenta", "noche_niebla": "niebla", "manana_niebla": "niebla",
	"dia_niebla": "niebla", "dia_niebla_espesa": "niebla_densa"}
const FOTOGRAMA_CAPTURA := 120  # deja que se asienten la niebla volumétrica y las sombras

var situacion := "calle_noche"
var sin_terror := false  # 3er argumento "viejo": sin las luces de terror (para comparar)
var salida := "captura.png"
var n := 0
var mundo: Node = null
var hecho := false
var _ms_inicio := 0  # para medir los fps medios entre el fotograma 40 y la captura


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		situacion = args[0]
	if args.size() >= 2:
		salida = args[1]
	sin_terror = args.size() >= 3 and args[2] == "viejo"
	# Ventana que no toma el teclado ni el ratón, en la esquina de abajo a la derecha
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var pantalla := DisplayServer.window_get_current_screen()
	var zona := DisplayServer.screen_get_usable_rect(pantalla)
	root.position = zona.position + zona.size - root.size
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.calidad_alta = true
	ajustes.hora_inicio = HORAS.get(situacion, 23)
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
	if n == 40:
		_ms_inicio = Time.get_ticks_msec()
	if n == FOTOGRAMA_CAPTURA and not hecho:
		print("captura guardada (fps medios: %.1f)" % ((FOTOGRAMA_CAPTURA - 40) * 1000.0 / maxf(Time.get_ticks_msec() - _ms_inicio, 1.0)))
		hecho = true
		RenderingServer.frame_post_draw.connect(_guardar, CONNECT_ONE_SHOT)
	return false


func _guardar() -> void:
	var imagen := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(salida.get_base_dir())
	imagen.save_png(salida)
	print("captura guardada: ", salida)
	print("ratón atrapado: ", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	var m = current_scene
	if m and m.get("camara") and m.get("jugador"):
		print("captura guardada (distancia de cámara: %.1f m)" % m.camara.global_position.distance_to(m.jugador.global_position))
		if OS.get_environment("CAPTURA_DEBUG") != "":
			print("foco: visible=%s energia=%.1f pos=%s dir=%s lleva=%s" % [m.foco.visible, m.foco.light_energy, m.foco.global_position, -m.foco.global_basis.z, m.lleva_linterna])
			if m.bruma_parches:
				print("bruma: visible=%s pos=%s dens=%s" % [m.bruma_parches.visible, m.bruma_parches.global_position, m.bruma_parches.material_bruma.get_shader_parameter("densidad")])
	quit()


func _preparar() -> void:
	var m = mundo
	var j = m.jugador
	m.reloj.minutos_por_segundo = 0.0  # el tiempo quieto
	m.reloj.minutos = float(HORAS_EXACTAS.get(situacion, HORAS.get(situacion, 23))) * 60.0
	m.clima.poner(CLIMAS.get(situacion, "despejado"), 300)
	m.clima.fijo = true
	if OS.get_environment("CAPTURA_RESPIRO") != "":  # niebla que va y viene: 0,3 = abierta, 0,85 = lo más espeso
		m.respiro_niebla_fijo = float(OS.get_environment("CAPTURA_RESPIRO"))
	for grupo in ["supervivientes", "enemigos"]:
		for x in get_nodes_in_group(grupo):
			x.queue_free()
	# Que no salgan viñetas ni rótulos
	m.vinetas_vistas.append("fabrica")
	for x in ["vertedero", "cisterna", "crater"]:
		m.vinetas_vistas.append("zona_" + x)
	for l in ["gasolinera", "granja", "pueblo"]:
		m.vinetas_vistas.append("lugar_" + l)
	if sin_terror and m.get("luces_terror"):
		m.luces_terror.nueva = false
		m.luces_terror.aplicar()
	var farola := _farola_cerca(j.global_position)
	match situacion:
		"charco_luna":
			var charco := _cerca(m.luces_terror.charcos.get_children(), j.global_position)
			j.global_position = charco.global_position + Vector3(0.8, -charco.global_position.y, 2.2)
			j.mirando = PI
			m.zoom = 0.85
		"porche":
			var p := _cerca(m.luces_terror.porches, j.global_position)
			var fuera: Vector3 = p.global_basis.z
			j.global_position = p.global_position + fuera * 2.5 + Vector3(0.8, -p.global_position.y, 0.6)
			m.zoom = 0.85
		"calle_noche", "atardecer", "dia", "noche_niebla", "tormenta_dia", "amanecer", "manana_niebla", "dia_niebla", "dia_niebla_espesa":
			j.global_position = farola.global_position + Vector3(1.6, -farola.global_position.y, 1.2)
			j.mirando = PI * 0.75
			m.zoom = 0.85
		"linterna_fp":
			j.global_position = farola.global_position + Vector3(6.0, -farola.global_position.y, 1.5)
			j.mirando = PI / 2.0  # mirando hacia el oeste, por la calle
			j.modelo.rotation.y = j.mirando
			m.lleva_linterna = true
			_primera_persona_sin_raton(m)
		"coche_faros":
			var coche := _coche_que_arranca(j.global_position)
			if coche:
				m.subir_al_coche(coche)
		"casa_lampara", "casa_dia":
			var luz := _luz_de_casa(j.global_position)
			if luz:
				var dentro: Vector2i = luz.casillas.keys()[0]
				j.global_position = Vector3(dentro.x + 0.5, 0, dentro.y + 0.5)
				var hacia: Vector3 = luz.pos_lampara - j.global_position
				j.mirando = atan2(-hacia.x, -hacia.z)
				j.modelo.rotation.y = j.mirando
				if not luz.encendida:
					luz.alternar()
				_primera_persona_sin_raton(m)
		"campo_luna":
			j.global_position += Vector3(0, 0, -70)
			m.zoom = 1.0
			if m.mundo_grande:
				m.mundo_grande.crear_todo_ya()


func _cada_fotograma() -> void:
	var m = mundo
	m.hud.visible = false
	if m.ventana_inventario.abierta:
		m.ventana_inventario.visible = false
	if m.get("tutorial") and m.tutorial:
		m.tutorial.visible = false
	for x in get_nodes_in_group("enemigos"):
		x.queue_free()
	var prueba := OS.get_environment("CAPTURA_FOCO")  # solo para depurar la linterna
	if prueba == "sin_sombra":
		m.foco.shadow_enabled = false
	elif prueba == "fuerte":
		m.foco.light_energy = 80.0
		m.foco.spot_attenuation = 0.0


func _farola_cerca(desde: Vector3) -> Node3D:
	var mejor: Node3D = null
	for f in get_nodes_in_group("farolas"):
		if mejor == null or f.global_position.distance_to(desde) < mejor.global_position.distance_to(desde):
			mejor = f
	return mejor


func _coche_que_arranca(desde: Vector3) -> Node3D:
	var mejor: Node3D = null
	for c in get_nodes_in_group("vehiculos"):
		if c.has_method("puede_arrancar") and c.puede_arrancar():
			if mejor == null or c.global_position.distance_to(desde) < mejor.global_position.distance_to(desde):
				mejor = c
	return mejor


func _luz_de_casa(desde: Vector3) -> Node3D:
	var mejor: Node3D = null
	for l in get_nodes_in_group("luces"):
		if l.get("casillas") == null or l.casillas.size() < 4:
			continue
		if mejor == null or l.global_position.distance_to(desde) < mejor.global_position.distance_to(desde):
			mejor = l
	return mejor


func _cerca(lista: Array, desde: Vector3) -> Node3D:
	var mejor: Node3D = null
	for x in lista:
		if mejor == null or x.global_position.distance_to(desde) < mejor.global_position.distance_to(desde):
			mejor = x
	return mejor


## Primera persona SIN atrapar el ratón (Pablo usa la compu mientras corren las capturas):
## se apaga el nodo que lo atrapa (scripts/raton_fp.gd) antes de cambiar de vista.
func _primera_persona_sin_raton(m) -> void:
	if m.raton_fp:
		m.raton_fp.set_process(false)
		m.raton_fp.set_process_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	m.cambiar_vista()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

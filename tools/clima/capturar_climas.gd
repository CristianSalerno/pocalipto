extends SceneTree
## CAPTURAS DE LOS CLIMAS: abre la partida y saca una captura de cada clima (de día, de noche, desde
## arriba y en primera persona, con rayos), una detrás de otra, en la carpeta que se le diga.
## Uso (con ventana, porque hace falta dibujar de verdad; con el lanzador que no roba el foco):
##   QUIETO_MAX=400 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 --resolution 1280x720 \
##       -s res://tools/clima/capturar_climas.gd -- $PWD/_capturas_clima
## Con un segundo argumento, solo las capturas cuyo nombre empieza así (ej. "tormenta").

## [nombre, clima, hora, vista ("arriba" o "fp"), rayo (distancia en m; 0 = ninguno), con la vitrina abierta]
const LISTA := [
	["01_despejado_dia", "despejado", 13.0, "arriba", 0.0, false],
	["02_nublado_dia", "nublado", 13.0, "arriba", 0.0, false],
	["03_niebla_dia", "niebla", 9.0, "arriba", 0.0, false],
	["04_niebla_espesa_dia", "niebla_densa", 9.0, "arriba", 0.0, false],
	["05_niebla_espesa_fp", "niebla_densa", 9.0, "fp", 0.0, false],
	["06_llovizna_dia", "llovizna", 13.0, "arriba", 0.0, false],
	["07_lluvia_dia", "lluvia", 13.0, "arriba", 0.0, false],
	["08_tormenta_dia", "tormenta", 15.0, "arriba", 0.0, false],
	["09_tormenta_dia_rayo", "tormenta", 15.0, "arriba", 40.0, false],
	["10_tormenta_noche", "tormenta", 23.0, "arriba", 0.0, false],
	["11_tormenta_noche_rayo_cerca", "tormenta", 23.0, "arriba", 35.0, false],
	["12_tormenta_noche_rayo_medio", "tormenta", 23.0, "arriba", 120.0, false],
	["13_tormenta_noche_fp_rayo", "tormenta", 23.0, "fp", 260.0, false],
	["14_tormenta_noche_fp_rayo_lejos", "tormenta", 23.0, "fp", 700.0, false],
	["15_relampagos_noche_fp", "relampagos", 22.0, "fp", 500.0, false],
	["16_acida_dia", "acida", 13.0, "arriba", 0.0, false],
	["17_vitrina", "tormenta", 21.0, "arriba", 0.0, true],
	["18_lluvia_noche_farola", "lluvia", 23.0, "arriba", 0.0, false],
	["19_lluvia_noche_fp", "lluvia", 23.0, "fp", 0.0, false],
	["20_despejado_noche", "despejado", 1.0, "arriba", 0.0, false],
	["21_lluvia_tarde_mojado", "lluvia", 18.0, "arriba", 0.0, false],
	["22_bici_tormenta_noche", "tormenta", 23.0, "arriba", 0.0, false],
	["23_bici_tormenta_noche_fp", "tormenta", 23.0, "fp", 0.0, false],
]
const ESPERA := 90  # fotogramas para que se asiente la niebla y la lluvia en cada captura
const ESPERA_RAYO := 3  # el rayo, unos fotogramas antes de sacar (en pleno destello)

var carpeta := "_capturas_clima"
var filtro := ""
var n := 0
var mundo: Node = null
var indice := -1
var cuenta := 0
var vista_fp := false
var esperando_foto := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
	if args.size() >= 2:
		filtro = args[1]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var pantalla := DisplayServer.window_get_current_screen()
	var zona := DisplayServer.screen_get_usable_rect(pantalla)
	root.position = zona.position + zona.size - root.size
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.calidad_alta = true
	ajustes.hora_inicio = 13
	DirAccess.make_dir_recursive_absolute(carpeta)
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null or mundo.get("tormenta") == null:
		return false
	if n == 2:
		_preparar()
		_siguiente()
		return false
	if n < 2 or esperando_foto or indice >= LISTA.size():
		return false
	_ocultar()
	cuenta += 1
	var s: Array = LISTA[indice]
	if s[4] > 0.0 and cuenta == ESPERA - ESPERA_RAYO:
		mundo.tormenta.lanzar_rayo(s[4])
	if cuenta == ESPERA:
		esperando_foto = true
		RenderingServer.frame_post_draw.connect(_guardar, CONNECT_ONE_SHOT)
	return false


func _siguiente() -> void:
	indice += 1
	while indice < LISTA.size() and not _pasa(String(LISTA[indice][0])):
		indice += 1
	if indice >= LISTA.size():
		print("listo: ", carpeta)
		quit()
		return
	var s: Array = LISTA[indice]
	var m = mundo
	m.clima.poner(s[1], 600.0)
	m.clima.fijo = true
	m.reloj.minutos = float(s[2]) * 60.0
	var quiere_fp: bool = s[3] == "fp"
	if quiere_fp != vista_fp:
		# Primera persona SIN atrapar el ratón (Pablo usa la compu mientras corre la prueba)
		if m.raton_fp:
			m.raton_fp.set_process(false)
			m.raton_fp.set_process_input(false)
		m.cambiar_vista()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		vista_fp = quiere_fp
	if String(s[0]).contains("bici") and not m.bici_actual:
		var b = m.bici
		if b == null or not is_instance_valid(b):
			b = CharacterBody3D.new()
			b.set_script(load("res://scripts/3d/bici_3d.gd"))
			m.add_child(b)
			m.bici = b
		var j = m.jugador
		b.global_position = j.global_position + Vector3(-sin(j.mirando), 0, -cos(j.mirando)) * 1.5
		b.rotation = Vector3(0, j.mirando + PI / 2.0, 0)
		b.bateria = 100.0
		m.subir_a_bici(b)
	if bool(s[5]) != m.vitrina_clima.abierta:
		m.vitrina_clima.alternar()
	cuenta = 0


## El filtro: nada (todas) o varios números o nombres separados por comas ("10,18,tormenta").
func _pasa(nombre: String) -> bool:
	if filtro == "":
		return true
	for f in filtro.split(","):
		if nombre.begins_with(f) or nombre.substr(3).begins_with(f):
			return true
	return false


func _guardar() -> void:
	var s: Array = LISTA[indice]
	var imagen := root.get_texture().get_image()
	var ruta: String = carpeta.path_join(String(s[0]) + ".png")
	imagen.save_png(ruta)
	print("captura guardada: ", ruta)
	esperando_foto = false
	_siguiente()


func _preparar() -> void:
	var m = mundo
	var j = m.jugador
	m.reloj.minutos_por_segundo = 0.0  # el tiempo quieto
	for grupo in ["supervivientes", "enemigos"]:
		for x in get_nodes_in_group(grupo):
			x.queue_free()
	m.vinetas_vistas.append("fabrica")
	for x in ["vertedero", "cisterna", "crater"]:
		m.vinetas_vistas.append("zona_" + x)
	for l in ["gasolinera", "granja", "pueblo"]:
		m.vinetas_vistas.append("lugar_" + l)
	# En la calle, junto a una farola, mirando hacia las casas
	var farola: Node3D = null
	for f in get_nodes_in_group("farolas"):
		if farola == null or f.global_position.distance_to(j.global_position) < farola.global_position.distance_to(j.global_position):
			farola = f
	if farola:
		j.global_position = farola.global_position + Vector3(3.0, -farola.global_position.y, 2.0)
	j.mirando = PI * 0.75
	j.modelo.rotation.y = j.mirando
	m.zoom = 0.85


func _ocultar() -> void:
	var m = mundo
	m.hud.visible = false
	if m.get("movil") and m.movil:
		m.movil.visible = false
	if m.get("tutorial") and m.tutorial:
		m.tutorial.visible = false
	for x in get_nodes_in_group("enemigos"):
		x.queue_free()

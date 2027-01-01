extends SceneTree
## FOTOS PARA VER QUE SE VE IGUAL (con ventana): la misma partida (misma semilla), sin HUD, con
## infectados de aspecto fijo, desde varios sitios. Se lanza con y sin las mejoras y se comparan
## las fotos con comparar_fotos.py.
##   APAGAR=reparto,precalentar,... tools/rendimiento/godot_quieto.sh --path . -s res://tools/rendimiento/fotos_iguales.gd -- CARPETA HORA

var carpeta := "/tmp/fotos"
var hora := "noche"
var mundo: Node = null
var t0 := 0.0
var paso := 0
const SITIOS := [
	# [nombre, desplazamiento desde el refugio, zoom]
	["casa", Vector3.ZERO, 1.0],
	["infectados_cerca", Vector3(0, 0, 6), 0.55],
	["calle", Vector3(-10, 0, 8), 1.6],
	["otra_casa", Vector3(14, 0, -10), 1.0],
	["campo", Vector3(180, 0, 20), 1.0],  # (21/12/2026: pasto tupido, árboles y plantas del campo)
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
	if args.size() >= 2:
		hora = args[1]
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.pantalla_completa = false
	ajustes.calidad_alta = not OS.get_environment("CALIDAD") in ["baja", "muy_baja"]
	ajustes.muy_baja = OS.get_environment("CALIDAD") == "muy_baja"  # CALIDAD=baja mide el modo para PC lentas
	ajustes.semilla_pruebas = 4242
	ajustes.hora_inicio = 23 if hora == "noche" else 13
	for clave in OS.get_environment("APAGAR").split(",", false):
		ajustes.ahorro[clave] = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if mundo.has_method("precalentando") and mundo.precalentando():
		return false
	if t0 == 0.0:
		t0 = Time.get_ticks_msec() / 1000.0
		_preparar()
		return false
	var t := Time.get_ticks_msec() / 1000.0 - t0
	# Cada sitio: colocar, esperar casi 4 s a que la cámara llegue y todo se asiente, foto
	var i := int(t / 4.0)
	if i >= SITIOS.size():
		quit()
		return false
	if i != paso - 1 and paso <= i:
		_ir(SITIOS[i])
		paso = i + 1
	elif fmod(t, 4.0) > 3.7 and not mundo.has_meta("foto_%d" % i):
		mundo.set_meta("foto_%d" % i, true)
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [carpeta, SITIOS[i][0], hora])
	return false


func _preparar() -> void:
	var m = mundo
	m.reloj.minutos_por_segundo = 0.0
	m.reloj.minutos = (23.0 if hora == "noche" else 13.0) * 60.0
	m.clima.poner(OS.get_environment("CLIMA") if OS.get_environment("CLIMA") != "" else "despejado", 300)
	if OS.get_environment("CLIMA") == "nevada":  # con la nieve ya juntada
		m.modulo("frio").nevada.junta = 1.0
	m.hud.visible = false
	for n in m.find_children("*", "CanvasLayer", true, false):
		if n != m.get("depuracion"):
			n.visible = false
	# Fuera los infectados que se crearon al azar; en su lugar, unos de aspecto fijo, quietos
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	var r: Vector3 = m.refugio
	var lista := [[Vector3(1.5, 0, 6.0), false, 777], [Vector3(-1.5, 0, 6.5), false, 31337], [Vector3(0.0, 0, 8.0), true, 99]]
	for d in lista:
		var e := CharacterBody3D.new()
		e.set_script(load("res://scripts/3d/enemigo_3d.gd"))
		e.position = r + d[0]
		e.radiactivo = d[1]
		e.semilla_aspecto = d[2]
		e.mundo = m
		e.jugador = m.jugador
		m.add_child(e)
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.modelo.rotation.y = PI  # mirando a la cámara
	var j: Node3D = m.jugador
	j.collision_mask = 0
	j.collision_layer = 0


func _ir(sitio: Array) -> void:
	var j: Node3D = mundo.jugador
	j.global_position = mundo.refugio + sitio[1]
	mundo.zoom = sitio[2]

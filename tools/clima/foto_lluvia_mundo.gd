extends SceneTree
## FOTOS DE LA LLUVIA EN EL MUNDO (charcos, árboles mojados, goteo) en la partida real, con cámara propia.
##   QUIETO_MAX=400 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 --resolution 1280x720 \
##       -s res://tools/clima/foto_lluvia_mundo.gd -- carpeta
## Saca: calle, calle_noche, carretera, bosque, despues (goteo sin lluvia) y seco (interruptor apagado); y auto (parabrisas).

const FOTOS := [
	["calle", "lluvia", 13.0, "calle"], ["calle_noche", "lluvia", 22.0, "calle"], ["auto", "lluvia", 13.0, "auto"],
	["auto_noche", "tormenta", 22.0, "auto"], ["bosque", "lluvia", 13.0, "bosque"], ["charco", "lluvia", 13.0, "suelo"],
	["despues", "despejado", 16.0, "bosque"], ["apagado", "lluvia", 13.0, "suelo"],
]
var carpeta := ""
var solo := ""
var i := -1
var cuenta := 0
var n := 0
var camara: Camera3D
var coche: Node3D
var base := Vector3.ZERO
var arbol := Vector3.INF


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	carpeta = a[0]
	solo = a[1] if a.size() > 1 else ""
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var aj = root.get_node("Ajustes")
	aj.mapa_aleatorio = false
	aj.intro = false
	aj.calidad_alta = true
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	var m = current_scene
	if m == null or m.get("jugador") == null or m.get_node_or_null("LluviaMundo") == null or m.camara == null:
		return false
	n += 1
	if n == 60:
		m.reloj.minutos_por_segundo = 0.0
		base = m.jugador.global_position
		camara = Camera3D.new()
		camara.fov = 60.0
		m.add_child(camara)
		_siguiente(m)
	if n <= 60 or i >= FOTOS.size():
		return false
	m.hud.visible = false
	for x in get_nodes_in_group("enemigos"):
		x.queue_free()
	cuenta += 1
	_encuadrar(m)
	if cuenta == 70:
		RenderingServer.frame_post_draw.connect(_guardar, CONNECT_ONE_SHOT)
	return false


func _siguiente(m) -> void:
	i += 1
	while i < FOTOS.size() and solo != "" and not String(FOTOS[i][0]) in solo.split(","):
		i += 1
	if i >= FOTOS.size():
		quit()
		return
	cuenta = 0
	var f: Array = FOTOS[i]
	m.clima.poner(f[1], 600.0)
	m.clima.fijo = true
	m.reloj.minutos = f[2] * 60.0
	root.get_node("Fisica").activas["lluvia_mundo"] = f[0] != "apagado"
	m.mojado.mojado = 1.0
	m.get_node("LluviaMundo").mojado = 1.0
	m.get_node("LluviaMundo").charco = 0.95
	if f[3] in ["bosque", "suelo"]:
		if arbol == Vector3.INF:
			for r in range(1, 60):
				for g in 12:
					var p: Vector3 = base + Vector3(cos(g * TAU / 12), 0, sin(g * TAU / 12)) * r * 12.0
					var q: Vector3 = m.mundo_grande.arbol_cerca(p, 12.0)
					if q != Vector3.INF and SonidoDe(m, q) == "bosque":
						arbol = q
						break
				if arbol != Vector3.INF:
					break
		m.jugador.global_position = arbol + Vector3(2.5, 0.5, 2.0)
	else:
		m.jugador.global_position = base
	if f[3] == "auto" and coche == null:
		for v in get_nodes_in_group("vehiculos"):
			if v.modelo in ["hatch", "sedan", "suv", "camioneta", "familiar"] and (coche == null or v.global_position.distance_to(base) < coche.global_position.distance_to(base)):
				coche = v
		if coche == null:
			for v in get_nodes_in_group("vehiculos"):
				if coche == null or v.global_position.distance_to(base) < coche.global_position.distance_to(base):
					coche = v
		print("auto: ", coche.modelo if coche else "ninguno")
	if f[3] == "auto" and coche:
		m.jugador.global_position = coche.global_position + coche.global_basis.x * 2.0
		coche.motor_encendido = true


func SonidoDe(_m, p: Vector3) -> String:
	return root.get_node("SonidoVivo").lugar(p)


func _encuadrar(m) -> void:
	var j: Vector3 = m.jugador.global_position
	match FOTOS[i][3]:
		"calle":
			camara.global_position = j + Vector3(4.5, 1.7, 5.5)
			camara.look_at(j + Vector3(-1, 0.4, -2))
		"bosque":
			camara.global_position = arbol + Vector3(6.5, 1.9, 6.0)
			camara.look_at(arbol + Vector3(0, 1.8, 0))
		"suelo":
			camara.global_position = arbol + Vector3(5.0, 2.2, 5.5)
			camara.look_at(arbol + Vector3(1.0, 0.0, 1.0))
		"auto":
			if coche:
				camara.global_position = coche.global_transform * Vector3(1.6, 1.9, -3.4)
				camara.look_at(coche.global_transform * Vector3(0, 0.9, -0.5))
	camara.current = true


func _guardar() -> void:
	root.get_texture().get_image().save_png(carpeta.path_join(FOTOS[i][0] + ".png"))
	print("foto ", FOTOS[i][0], " charco ", current_scene.get_node("LluviaMundo").charco)
	_siguiente(current_scene)

extends SceneTree
## Lo que faltaba probar en el juego de verdad (VR-01 a VR-04). Partes:
##   patio:  apagar y prender los interruptores manejando, un salto, la lanza a mano y el reinicio del patio
##   orilla: una partida normal: dónde aparecen los tráileres con lancha, y si la lancha se queda arriba
## tools/capturas_luz/godot_quieto.sh --path . -s res://tools/vehiculos_final.gd -- carpeta patio|orilla

var m: Node
var salida := ""
var REM: Script


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	salida = a[0]
	root.size = Vector2i(1280, 720)
	root.get_node("Ajustes").patio_vehiculos = a[1] == "patio"
	root.get_node("Ajustes").intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	for i in 200:
		await process_frame
	m = current_scene
	REM = load("res://scripts/3d/vehiculos/remolque_vehiculo.gd")
	await create_timer(4.0).timeout
	if a[1] == "patio":
		await _interruptores()
		await _salto()
		await _lanza()
		await _reinicio()
	else:
		await _orilla()
	quit()


func _espera(n: int) -> void:
	for i in n:
		await physics_frame


func _foto(n: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida.path_join(n + ".png"))


func _tecla(a: String) -> void:
	for si in [true, false]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = si
		Input.parse_input_event(e)
		await _espera(5)


func _interruptores() -> void:
	var a: Node3D = m.get_node("patio_sedan")
	m.subir_al_coche(a)
	await _espera(20)
	a.motor_encendido = true
	Input.action_press("mover_arriba")
	await _espera(60)
	for clave in ["vr_peso", "vr_suspension", "vr_ruedas", "vr_opticas", "vr_sonido", "vr_remolque", "vehiculos_reales"]:
		for valor in [false, true]:
			root.get_node("Fisica").poner(clave, valor)
			await _espera(12)
		print("interruptor ", clave, ": ida y vuelta, ", snappedf(a.velocidad * 3.6, 0.1), " km/h")
	Input.action_release("mover_arriba")


func _salto() -> void:
	var a: Node3D = m.get_node("patio_sedan")
	a.global_position.y += 1.0  # como si saliera de una loma: en el aire y cayendo
	a.peso.en_aire = true
	var y0 := a.global_position.y
	var golpe := 0.0
	var hundido := 0.0
	for i in 150:
		await physics_frame
		golpe = maxf(golpe, absf(a.peso._alto.y))
		hundido = minf(hundido, a.cuerpo.position.y)
	print("salto de ", snappedf(y0 - a.global_position.y, 0.1), " m: la suspensión se mueve a ", snappedf(golpe, 0.01), " m/s, la carrocería baja ", snappedf(hundido, 0.01), " m y queda en ", snappedf(a.cuerpo.position.y, 0.01), " salud ", snappedf(a.salud, 1.0), "/", a.vida_max)
	m.bajar_del_coche(true)
	await _espera(10)


func _lanza() -> void:
	m.patio.ir_al_lago()
	for i in 200:
		await process_frame
	var t: Node3D = m.get_node("patio_tren_trailer")
	for paso in 2:  # desenganchar y después levantarla
		var g: Vector3 = REM.gancho(t, -1.0)
		m.jugador.global_position = Vector3(g.x, root.get_node("MundoVivo").altura(g) + 0.05, g.z) + t.global_basis.x * 1.1
		var d: Vector3 = g - m.jugador.global_position
		m.jugador.mirando = atan2(-d.x, -d.z)
		await _espera(8)
		print("en la lanza: ", REM.texto(t, false))
		await _tecla("fabricar")
		await _espera(10)
	print("  a mano: ", t.extra.get("mano"), " tira ", t.extra.get("tira"))
	var p0 := t.global_position
	for tecla in ["mover_arriba", "mover_derecha"]:
		Input.action_press(tecla)
		await _espera(120)
		Input.action_release(tecla)
	print("  caminando lo movió ", snappedf(p0.distance_to(t.global_position), 0.01), " m; lancha arriba: ", m.get_node("patio_tren_lancha").extra.get("sobre", ""))
	await _foto("lanza")
	await _tecla("fabricar")
	print("  suelto: ", t.extra.get("mano"))


func _reinicio() -> void:
	await m.patio.restaurar()
	await _espera(30)
	var t: Node3D = m.get_node_or_null("patio_tren_trailer")
	print("reinicio: ", get_nodes_in_group("vehiculos").size(), " vehículos, tráiler ", t.extra if t else null)


func _orilla() -> void:
	var mg = m.mundo_grande
	var hechos: Array[Node3D] = []
	for r in 14:
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				if maxi(absi(x), absi(z)) == r and hechos.size() < 4:
					var c := Vector2i((m.jugador.global_position / mg.TAM).floor().x + x, (m.jugador.global_position / mg.TAM).floor().z + z)
					var ya: bool = m.has_node("trailer_%d_%d" % [c.x, c.y])
					mg._trailer_en_la_orilla(c)
					var t: Node3D = m.get_node_or_null("trailer_%d_%d" % [c.x, c.y])
					if t and not t in hechos:
						hechos.append(t)
						var b: Node3D = m.get_node_or_null(String(t.name) + "_lancha")
						print(t.name, " ya estaba " if ya else " nueva ", " semilla ", m.semilla_mapa, " nace ", t.global_position, " carga ", t.extra.get("carga"), " / ", b.extra.get("sobre") if b else "sin lancha", " fondo ", mg.agua_en(t.global_position.x, t.global_position.z), " agua_y ", mg.agua_y())
						for k in 40:
							await physics_frame
							if b and b.extra.get("sobre", "") == "":
								print("   se suelta en el paso ", k, " cuna ", b.get_meta("cuna") if b.has_meta("cuna") else null, " hondo ", b.hondo_agua, " y ", b.global_position.y, " carga ", t.extra.get("carga"))
								break
		await process_frame
	print("tráileres en 29x29 parcelas (máximo 4): ", hechos.size())
	var n := 0
	for t in hechos:
		var p0 := t.global_position
		m.jugador.global_position = t.global_transform * Vector3(4.0, 0.5, -3.0)
		var d: Vector3 = p0 - m.jugador.global_position
		m.jugador.mirando = atan2(-d.x, -d.z)
		await _espera(150)
		var b: Node3D = m.get_node_or_null(String(t.name) + "_lancha")
		print(t.name, " ", p0.round(), " se corrió ", snappedf(p0.distance_to(t.global_position), 0.01), " agua ", snappedf(t.hondo_agua, 0.01), " lancha ", "no" if b == null else ("arriba" if b.extra.get("sobre", "") != "" else "SUELTA"))
		n += 1
		await _foto("orilla%d" % n)

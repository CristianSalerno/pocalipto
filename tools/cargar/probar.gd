extends SceneTree
## Comprobación (y fotos, si hay ventana) de cargar gente al hombro (CG-01):
##   /Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 60 --path . -s res://tools/cargar/probar.gd -- CARPETA [gente|heridos|tecla|aldea]
##   QUIETO_MAX=400 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 60 -s res://tools/cargar/probar.gd -- CARPETA [gente|heridos|tecla|aldea]

var carpeta := "/tmp"
var mundo: Node
var j: Node3D
var c: Node
var camara: Camera3D


func _initialize() -> void:
	root.disable_3d = true
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	carpeta = OS.get_cmdline_user_args()[0]
	var aj := root.get_node("Ajustes")
	aj.mapa_aleatorio = false
	aj.intro = false
	aj.hora_inicio = 11
	aj.ahorro["precalentar"] = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_todo.call_deferred()


func pasos(s: float) -> void:
	for i in int(s * 60.0):
		await physics_frame


func mira(que: String, bien: bool) -> void:
	print("OK   " if bien else "MAL  ", que)


func pulsar() -> void:
	Input.action_press("cargar")
	await physics_frame
	await physics_frame
	Input.action_release("cargar")
	await physics_frame


func foto(nombre: String, lado := 1.0, lejos := 2.6) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var b := Basis(Vector3.UP, j.mirando)
	camara.global_position = j.global_position + b * Vector3(-lejos * lado, 1.7, -lejos * 0.55)
	camara.look_at(j.global_position + Vector3.UP * 1.0)
	camara.current = true
	Engine.time_scale = 0.0
	root.disable_3d = false
	for i in 14:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [carpeta, nombre], 0.9)
	print("FOTO ", nombre)
	root.disable_3d = true
	Engine.time_scale = 1.0


func traer(n: Node3D) -> void:
	n.global_position = j.global_position + Vector3(-sin(j.mirando), 0, -cos(j.mirando)) * 1.0
	n.velocity = Vector3.ZERO


## Un sitio en la calle, sin techo y con 7 m libres alrededor: para caminar y sacar fotos sin paredes.
func al_aire_libre() -> void:
	var espacio: PhysicsDirectSpaceState3D = j.get_world_3d().direct_space_state
	var desde := j.global_position
	for r in range(4, 80, 4):
		for k in 16:
			var p := desde + Vector3(r, 0, 0).rotated(Vector3.UP, k * TAU / 16.0)
			var suelo := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 40.0, p + Vector3.DOWN * 5.0))
			if suelo.is_empty() or absf(suelo["position"].y - desde.y) > 0.6:
				continue
			var pies: Vector3 = suelo["position"] + Vector3.UP * 0.5
			var libre := true
			for i in 16:
				if not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(pies, pies + Vector3(7, 0.3, 0).rotated(Vector3.UP, i * TAU / 16.0))).is_empty():
					libre = false
					break
			if libre:
				j.global_position = suelo["position"] + Vector3.UP * 0.1
				await pasos(0.6)
				print("AL AIRE LIBRE a %d m" % r)
				return
	print("SIN SITIO LIBRE")


func curarme() -> void:
	mundo.supervivencia.salud = 100.0


func _todo() -> void:
	for i in 6:
		await process_frame
	mundo = current_scene
	while mundo.get("jugador") == null or mundo.modulo("cargar") == null:
		await process_frame
	await pasos(1.0)
	j = mundo.jugador
	c = mundo.modulo("cargar")
	print("CARGADO a los %d s" % (Time.get_ticks_msec() / 1000))
	root.size = Vector2i(1280, 720)
	mundo.hud.visible = false
	camara = Camera3D.new()
	camara.fov = 50
	mundo.add_child(camara)
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	await pasos(0.2)
	var gente := get_nodes_in_group("supervivientes").filter(func(x): return not x.muerto)
	mira("hay gente (%d)" % gente.size(), gente.size() >= 3)

	var parte: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	if parte in ["", "gente"]:
		await _gente(gente)
	if parte in ["", "heridos"]:
		await _heridos(gente)
	if parte in ["", "tecla"]:
		await _tecla(gente[0])
	if parte in ["", "aldea"]:
		await _aldeano()
	print("FIN")
	quit()


func q(apretada: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_Q
	e.keycode = KEY_Q
	e.pressed = apretada
	Input.parse_input_event(e)
	await pasos(0.05)


## La Q de verdad: toque corto = cargar o bajar; mantener = rueda de acciones; sin nadie al lado, rueda al instante.
func _tecla(a: Node3D) -> void:
	for x in get_nodes_in_group("supervivientes"):
		x.global_position += Vector3(0, 0, 60)
	await pasos(0.5)
	await q(true)
	mira("sin nadie cerca, la rueda se abre al instante", mundo.rueda.abierta)
	await q(false)
	a.aliado = true
	traer(a)
	await pasos(0.3)
	traer(a)
	await q(true)
	mira("con alguien al lado, espera a ver si es un toque", not mundo.rueda.abierta and c.llevo() == null)
	await q(false)
	await pasos(0.2)
	mira("toque corto: lo carga", c.llevo() == a and not mundo.rueda.abierta)
	await q(true)
	var tope := Time.get_ticks_msec() + 500  # (la rueda cuenta tiempo de reloj, no de juego)
	while Time.get_ticks_msec() < tope:
		await process_frame
	mira("mantenida: abre la rueda y no lo suelta", mundo.rueda.abierta and c.llevo() == a)
	await q(false)
	await pasos(0.3)
	mira("al soltar la rueda lo sigo llevando", not mundo.rueda.abierta and c.llevo() == a)
	await q(true)
	await q(false)
	await pasos(0.8)
	mira("otro toque: lo baja", c.llevo() == null and a.cargado_por == null)
	a.global_position += Vector3(0, 0, 60)


## La gente de las aldeas tiene su propio guion: herida o al hombro no puede seguir peleando.
func _aldeano() -> void:
	var p: Dictionary = load("res://datos/supervivientes.gd").todos().filter(func(x): return x.get("escala", 1.0) > 1.05 and x.has("guion"))[0]
	var s := CharacterBody3D.new()
	s.set_script(load(p["guion"]))
	s.mundo = mundo
	s.jugador = j
	for dato in ["nombre", "ropa", "pantalon", "frases"]:
		s.set(dato, p[dato])
	s.position = j.global_position + Vector3(0, 0, -1)
	mundo.add_child(s)
	await pasos(0.3)
	s.aliado = true  # (así cae herido siempre; luego vuelve a ser vecino)
	s.salud = 5.0
	s.recibir_golpe(10.0, j.global_position, null)
	s.aliado = false
	await pasos(0.3)
	mira("aldeano %s cae herido" % p["nombre"], s.herido and s.modelo.rotation.x > 1.4)
	var z: Node3D = mundo.crear_enemigo(s.global_position + Vector3(0, 0, -5))
	await pasos(0.7)
	mira("herido no pelea y se desangra con un zombie cerca", s.estado == "herido" and s._en_peligro)
	z.queue_free()
	traer(s)
	curarme()
	await pulsar()
	await pasos(1.5)
	mira("cargo al aldeano", c.llevo() == s and s.global_position.distance_to(j.global_position) < 0.3)
	await foto("7_aldeano", 1.0)
	await pulsar()
	await pasos(0.8)
	s.curado()
	await pasos(0.5)
	mira("curado queda de pie y con su tamano (%.2f)" % s.modelo.scale.y, not s.herido and absf(s.modelo.scale.y - p["escala"]) < 0.01 and absf(s.modelo.rotation.x) < 0.2)
	s.queue_free()


func _gente(gente: Array) -> void:
	await al_aire_libre()
	var a: Node3D = gente[0]  # aliado tranquilo
	a.aliado = true
	a.confianza = 80
	traer(a)
	await pulsar()
	mira("levanta al aliado", c.llevo() == a and a.cargado_por == j)
	curarme()
	await pasos(1.2)
	await foto("1_aliado_lado", 1.0)
	await foto("1_aliado_otro", -1.0)
	mira("va mas despacio", j.efecto("vel") < 0.8)
	var antes := j.global_position
	Input.action_press("mover_arriba") if InputMap.has_action("mover_arriba") else Input.action_press("arriba")
	await pasos(1.0)
	print("a que paso va: %.2f m/s" % Vector2(j.velocity.x, j.velocity.z).length())
	await foto("2_andando", 1.0)
	await foto("2_andando_otro", -1.0)
	Input.action_press("correr")
	await pasos(0.6)
	await foto("2_corriendo", 1.0)
	Input.action_release("correr")
	await pasos(4.0)
	Input.action_release("mover_arriba") if InputMap.has_action("mover_arriba") else Input.action_release("arriba")
	mira("camina con el (%.1f m)" % antes.distance_to(j.global_position), a.global_position.distance_to(j.global_position) < 0.2 and antes.distance_to(j.global_position) > 1.0)
	mira("el aliado no me hace nada (%.0f)" % mundo.supervivencia.salud, mundo.supervivencia.salud > 97.0)
	await pulsar()
	await pasos(0.7)
	mira("lo baja y vuelve a lo suyo", a.cargado_por == null and c.llevo() == null and a.is_in_group("interactuables") and a.estado != "cargado")
	mira("queda de pie", absf(a.modelo.rotation.x) < 0.2 and a.modelo.position.length() < 0.3)
	mira("recupero mi paso", j.efecto("vel") > 0.95)
	a.global_position += Vector3(0, 0, 40)

	var b: Node3D = gente[1]  # hostil: pega
	b.aliado = false
	b.caracter = "hostil"
	b.confianza = -50
	b.salud = 100.0
	traer(b)
	curarme()
	await pulsar()
	await pasos(6.0)
	mira("el hostil me pega (%.0f)" % mundo.supervivencia.salud, c.llevo() == b and mundo.supervivencia.salud < 95.0)
	await foto("3_hostil", 1.0)
	b.recibir_golpe(500.0, j.global_position, j)
	await pasos(0.3)
	mira("si muere, lo suelto", c.llevo() == null and b.muerto)


func _heridos(gente: Array) -> void:
	var h: Node3D = gente[2]  # herido
	h.aliado = true
	h.salud = 5.0
	traer(h)
	h.recibir_golpe(10.0, j.global_position, null)
	await pasos(0.5)
	mira("cae herido y no muere", h.herido and not h.muerto)
	await foto("4_herido_suelo", 1.0)
	curarme()
	await pulsar()
	await pasos(4.0)
	mira("cargo al herido, no pega", c.llevo() == h and mundo.supervivencia.salud > 97.0)
	await foto("5_herido_hombro", 1.0)
	await pulsar()
	await pasos(0.8)
	mira("sigue herido en el suelo", h.herido and h.cargado_por == null and h.modelo.rotation.x > 1.4)
	mundo.mochila.anadir("v", 1)
	var vendas: int = mundo.mochila.cantidad("Stickov Bandage")
	h.usar(true)
	await pasos(0.3)
	mira("la venda lo levanta", not h.herido and mundo.mochila.cantidad("Stickov Bandage") == vendas - 1 and absf(h.modelo.rotation.x) < 0.3)
	h.global_position += Vector3(0, 0, 40)

	var z: Node3D = mundo.crear_enemigo(j.global_position + Vector3(0, 0, -1))
	await pasos(0.1)
	traer(z)
	curarme()
	await pulsar()
	await pasos(1.3)
	await foto("6_infectado", 1.0)
	await foto("6_infectado_otro", -1.0)
	await pasos(4.0)
	mira("cargo un infectado y muerde (%.0f)" % mundo.supervivencia.salud, c.llevo() == z and mundo.supervivencia.salud < 95.0)
	await pulsar()
	await pasos(0.7)
	mira("el infectado vuelve a lo suyo", z.cargado_por == null and not z.forma.disabled and z.estado != "cargado")
	z.queue_free()

extends SceneTree
## VITRINA del Guido nuevo (necesita ventana: usar con tools/capturas_luz/godot_quieto.sh).
## Pone el Guido nuevo y el de caricatura lado a lado, unas variantes de "Crear personaje" y una
## pose caminando, y guarda fotos en _capturas_guido_hd/.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/guido_hd/vitrina.gd
## Con "-- complexion": normal, delgado y fuerte lado a lado (fotos c_*). Se puede sumar "abierta".

var carpeta := ""
var camara: Camera3D
var mundo3d: Node3D
var muñecos: Array = []   # [raiz, rig]


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_armar.call_deferred()


func _armar() -> void:
	carpeta = ProjectSettings.globalize_path("res://_capturas_guido_hd/")
	DirAccess.make_dir_recursive_absolute(carpeta)
	mundo3d = Node3D.new()
	root.add_child(mundo3d)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.82, 0.83, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.environment = env
	mundo3d.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, -35, 0)
	sol.light_energy = 1.3
	sol.shadow_enabled = true
	mundo3d.add_child(sol)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(20, 20)
	suelo.mesh = plano
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.55, 0.55, 0.52)
	suelo.material_override = ms
	mundo3d.add_child(suelo)
	camara = Camera3D.new()
	camara.fov = 30
	mundo3d.add_child(camara)
	var P = load("res://datos/personaje.gd")
	var G = load("res://scripts/3d/guido_caricatura.gd")
	var ajustes = root.get_node("Ajustes")
	# 0: Guido nuevo · 1: el de antes · 2-4: variantes de "Crear personaje" con el nuevo
	var variantes := [
		{}, {"viejo": true},
		{"camiseta": "#2f3036", "pantalon": "#2b3d5c", "gafas": false, "estampa": false},
		{"piel": "#7d5236", "pelo": "#1a1414", "barba": "", "complexion": "delgado", "altura": 1.06, "camiseta": "#8c2f2a"},
		{"piel": "#f3d0b4", "pelo": "#c98e4f", "complexion": "fuerte", "altura": 0.94, "zapato": "#e8e4dc"},
	]
	var compl := "complexion" in OS.get_cmdline_user_args()
	if compl:
		variantes = [{"complexion": "delgado"}, {}, {"complexion": "fuerte"}]
	for i in variantes.size():
		var v: Dictionary = variantes[i].duplicate()
		ajustes.guido_hd = not v.get("viejo", false)
		v.erase("viejo")
		var raiz := Node3D.new()
		raiz.position = Vector3((i - (1 if compl else 2)) * (1.0 if compl else 1.1), 0, 0)
		mundo3d.add_child(raiz)
		var rig: Dictionary = G.new().construir(raiz, 1, P.aspecto(v))
		muñecos.append([raiz, rig])
	ajustes.guido_hd = true
	await _frames(10)
	if "abierta" in OS.get_cmdline_user_args():
		_girar()
		return
	if "caminando" in OS.get_cmdline_user_args():
		_posar()
		_girar()
		return
	if compl:
		await _foto("c_1_frente", Vector3(0, 1.1, -6.5), Vector3(0, 0.95, 0), 30)
		await _foto("c_2_tres_cuartos", Vector3(3.2, 1.3, -5.0), Vector3(0, 0.95, 0), 30)
		for i in 3:
			var x: float = muñecos[i][0].position.x
			await _foto("c_3_costado_%d" % i, Vector3(x + 3.0, 1.1, 0), Vector3(x, 0.95, 0), 36)
		await _foto("c_4_caras", Vector3(0, 1.7, -2.6), Vector3(0, 1.62, 0), 30)
		_posar()
		await _frames(4)
		await _foto("c_5_caminando", Vector3(2.2, 1.4, -5.5), Vector3(0, 0.95, 0), 32)
		print("VITRINA LISTA")
		quit()
		return
	# De frente, todos
	await _foto("1_todos_frente", Vector3(0, 1.1, -8.5), Vector3(0, 0.95, 0), 34)
	# El nuevo de cerca: frente, 3/4, costado, atrás
	var x0: float = muñecos[0][0].position.x
	await _foto("2_nuevo_frente", Vector3(x0, 1.15, -4.0), Vector3(x0, 1.0, 0), 30)
	await _foto("3_nuevo_tres_cuartos", Vector3(x0 + 2.6, 1.3, -3.0), Vector3(x0, 1.0, 0), 30)
	await _foto("4_nuevo_costado", Vector3(x0 + 4.0, 1.15, -0), Vector3(x0, 1.0, 0), 30)
	await _foto("5_nuevo_espalda", Vector3(x0 - 0.5, 1.3, 4.0), Vector3(x0, 1.0, 0), 30)
	await _foto("6_cara", Vector3(x0, 1.72, -1.4), Vector3(x0, 1.68, 0), 22)
	_posar()
	await _frames(4)
	await _foto("7_caminando_apuntando", Vector3(x0 + 3.0, 1.4, -2.8), Vector3(x0 + 0.5, 1.0, 0), 34)
	await _foto("8_caminando_costado", Vector3(x0 + 4.5, 1.15, -0), Vector3(x0 + 1.0, 1.0, 0), 34)
	print("VITRINA LISTA")
	quit()


## Caminando y apuntando: se giran las articulaciones como hace jugador_3d.gd
func _posar() -> void:
	for m in muñecos:
		var r: Dictionary = m[1]
		r.muslo_izq.rotation.x = 0.55
		r.rodilla_izq.rotation.x = -0.35
		r.muslo_der.rotation.x = -0.45
		r.rodilla_der.rotation.x = -0.7
		r.hombro_izq.rotation.x = -0.5
		r.codo_izq.rotation.x = 0.4
		r.hombro_der.rotation.x = 1.5
		r.codo_der.rotation.x = 0.05
		r.tronco.rotation.y = -0.25
		r.cabeza.rotation.y = 0.3
		r.cadera.position.y = 0.97


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nombre: String, desde: Vector3, mira: Vector3, fov: float) -> void:
	camara.position = desde
	camara.fov = fov
	camara.look_at(mira)
	await _frames(3)
	var img := root.get_texture().get_image()
	img.save_png(carpeta + nombre + ".png")
	print("captura: ", carpeta + nombre + ".png")


## Modo para mirar: la cámara da vueltas despacio alrededor de todos.
## Flechas izquierda/derecha: girar; arriba/abajo: acercar y alejar; Esc: salir.
func _girar() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, false)
	var angulo := PI
	var distancia := 7.5
	while true:
		await process_frame
		var d := 1.0 / 60.0
		angulo += d * 0.25
		if Input.is_key_pressed(KEY_LEFT):
			angulo -= d * 1.5
		if Input.is_key_pressed(KEY_RIGHT):
			angulo += d * 1.5
		if Input.is_key_pressed(KEY_UP):
			distancia = maxf(1.5, distancia - d * 3.0)
		if Input.is_key_pressed(KEY_DOWN):
			distancia = minf(12.0, distancia + d * 3.0)
		if Input.is_key_pressed(KEY_ESCAPE):
			quit()
			return
		camara.fov = 34
		camara.position = Vector3(sin(angulo) * distancia, 1.3, cos(angulo) * distancia)
		camara.look_at(Vector3(0, 0.95, 0))

extends SceneTree
## El andar y el correr en un estudio vacío, sin cargar el mundo (tarda segundos): Guido, un gordo y un
## flaco, de frente y de costado, y los brazos en primera persona. Para ajustar postura_natural.gd,
## zancada.gd y manos_andando.gd.
##   tools/capturas_luz/godot_quieto.sh --path . --resolution 480x480 -s res://tools/pruebas_pasos/estudio.gd -- CARPETA

const GENTE := {"guido": {}, "gordo": {"cuerpo": "gordo"}, "flaco": {"cuerpo": "flaco"}}
const RAPIDEZ := {"andar": 2.4, "correr": 4.5}
const PASO := 1.0 / 60.0

var carpeta := "/tmp/estudio_pasos"
var escena: Node3D
var camara: Camera3D


class JugadorFalso:
	extends Node
	var velocity := Vector3.ZERO
	var modo := "andar"
	var fase_paso := 0.0
	var tiempo_saltando := 0.0
	var tiempo_rodando := 0.0
	var _cae_vy := 0.0


class MundoFalso:
	extends Node3D
	var jugador: Node
	var brazo_izq_fp: Node3D
	var brazo_der_fp: Node3D
	# (igual que en mundo_3d.gd)
	func _poner_brazo(brazo: Node3D, mano: Vector3, direccion: Vector3, giro: float) -> void:
		var dir := direccion.normalized()
		var base := Basis.looking_at(dir, Vector3.UP)
		base = Basis(dir, giro) * base
		brazo.transform = Transform3D(base, mano - base * Vector3(0, -0.03, -0.335))


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: carpeta = a[0]
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_todo.call_deferred()


func foto(nombre: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])


func _todo() -> void:
	escena = Node3D.new()
	root.add_child(escena)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.9, 0.5, 0)
	sol.shadow_enabled = true
	escena.add_child(sol)
	var cielo := WorldEnvironment.new()
	cielo.environment = Environment.new()
	cielo.environment.background_mode = Environment.BG_COLOR
	cielo.environment.background_color = Color("#8fa0a8")
	cielo.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cielo.environment.ambient_light_color = Color.WHITE
	cielo.environment.ambient_light_energy = 0.6
	escena.add_child(cielo)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	piso.mesh.size = Vector2(20, 20)
	escena.add_child(piso)
	camara = Camera3D.new()
	escena.add_child(camara)
	camara.current = true
	for quien in GENTE:
		for forma in RAPIDEZ:
			await _persona(quien, forma)
	await _primera_persona()
	quit()


func _persona(quien: String, forma: String) -> void:
	var raiz := Node3D.new()
	escena.add_child(raiz)
	var rig: Dictionary
	if quien == "guido":
		rig = load("res://scripts/3d/personajes/personajes.gd").jugador(raiz, {}, 1)
	else:
		rig = load("res://scripts/3d/personajes/personaje_detalle.gd").construir(raiz, GENTE[quien])
	var z = load("res://scripts/3d/zancada.gd").new()
	z.medir(rig)
	var p = load("res://scripts/3d/postura_natural.gd").new()
	p.estilo("Guido" if quien == "guido" else quien)
	print("RESULTADO ", quien, " panza=", z.panza, " cierra=", z.cierra_brazos)
	var v: float = RAPIDEZ[forma]
	for i in 90:
		_paso(z, p, rig, raiz, v, forma)
	camara.fov = 32.0
	for k in 4:
		var antes: float = z.ciclo
		while fposmod(z.ciclo - antes, 1.0) < 0.25:
			_paso(z, p, rig, raiz, v, forma)
		for i in 3:
			await process_frame
		for vista in {"frente": Vector3(0, 1.0, -4.2), "lado": Vector3(4.2, 1.0, 0)}:
			var desde: Vector3 = {"frente": Vector3(0, 1.0, -4.2), "lado": Vector3(4.2, 1.0, 0)}[vista]
			camara.position = desde
			camara.look_at(Vector3(0, 0.95, 0))
			await foto("%s_%s_%s_%d" % [quien, forma, vista, k])
	raiz.queue_free()


func _paso(z, p, rig: Dictionary, raiz: Node3D, v: float, forma: String) -> void:
	z.animar(PASO, v * PASO, v, 1.0, forma, raiz)
	p.calcular(z, PASO, z.amplitud, forma == "correr")
	p.poner(rig, 1.0 - exp(-22.0 * PASO))


func _primera_persona() -> void:
	camara.position = Vector3(0, 1.62, 0)
	camara.rotation = Vector3.ZERO
	camara.fov = root.get_node("Ajustes").fov
	camara.near = 0.02
	var falso := MundoFalso.new()
	camara.add_child(falso)
	falso.jugador = JugadorFalso.new()
	falso.add_child(falso.jugador)
	var manos: Node3D = load("res://scripts/3d/mundo_3d.gd").MANOS_FP_NUEVAS.new()
	falso.add_child(manos)
	manos.montar(1, load("res://scripts/3d/personajes/personajes.gd").aspecto_fp({}))
	for q in manos.poses.values():
		q.visible = false
	falso.brazo_izq_fp = manos.brazo_izq
	falso.brazo_der_fp = manos.brazo_der
	var m = load("res://scripts/3d/manos_andando.gd").new()
	for forma in RAPIDEZ:
		var v: float = RAPIDEZ[forma]
		falso.jugador.modo = forma
		falso.jugador.velocity = Vector3(0, 0, -v)
		for k in 4:
			for i in (60 if k == 0 else 1):
				m.mover(falso, PASO, true, false)
			falso.jugador.fase_paso = TAU * k / 4.0
			m.mover(falso, PASO, true, false)
			manos.mano_der.poner_pose(m.pose(false))
			manos.mano_izq.poner_pose(m.pose(false))
			for i in 25:  # que los dedos terminen de cerrarse
				await process_frame
			await foto("fp_%s_%d" % [forma, k])

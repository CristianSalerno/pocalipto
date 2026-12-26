extends Node
## ESTUDIO: las armas en primera persona sin cargar la partida (3 s en vez de 60). Tiempo a mano: cada foto es exacta.
##   QUIETO_MAX=60 ../_cierre/con_godot.sh tools/capturas_luz/godot_quieto.sh --path . res://tools/manos/estudio_armas.tscn \
##      -- CARPETA ARMAS QUE [lado] [grande] [k=0.1,0.2]
## QUE = quieta, una, tactica, vacia, una_tactica, una_vacia, ciclo, destraba, tiro, rafaga, mira, sacar, corre, pared, seco, corta

const Brazo := preload("res://scripts/3d/brazo_guido.gd")
const Manejo := preload("res://scripts/3d/armas/manejo_arma.gd")
const DT := 1.0 / 120.0


class MovilFalso:
	var abierto := false


class DisparosFalso:
	var arma: ArmaEnMano
	func gatillo() -> void:
		if arma.espera <= 0.0 and arma.balas > 0:
			arma.gastar(false)


class JugadorFalso extends CharacterBody3D:
	var modo := "quieto"
	var tiempo_disparo := 0.0
	var tiempo_golpe := 0.0
	var apuntando_mira := false
	var puede_moverse := true
	var muerto := false


class MundoFalso extends Node3D:
	var arsenal
	var camara := Camera3D.new()
	var brazos_fp := Node3D.new()
	var pose_pistola := Node3D.new()
	var boca_fp: Node3D
	var jugador := JugadorFalso.new()
	var disparos := DisparosFalso.new()
	var movil := MovilFalso.new()
	var primera_persona := true
	var lleva_pistola := true
	var lleva_linterna := true
	var _sacar_movil := 0.0
	var _leer_movil := 0.0


class ArsenalFalso extends Node3D:
	var mundo
	var en_mano := ""
	var _fp := Node3D.new()
	var _der
	var _izq
	var _fp_modelos := {}
	var _visto_fp := ""
	func _giros(t: Transform3D) -> Array:
		return load("res://scripts/3d/armas/arsenal.gd").new()._giros(t)


var m: MundoFalso
var ar: ArsenalFalso
var man
var carpeta := ""
var clave := ""
var hojas := []
var lado := false
var ancho := 600
var ks := []
var una := false
var _luz := Camera3D.new()


func _ready() -> void:
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	_todo.call_deferred()


func _montar() -> void:
	m = MundoFalso.new()
	add_child(m)
	m.add_child(m.jugador)
	m.add_child(m.camara)
	m.camara.position = Vector3(0, 1.6, 0)
	m.camara.fov = 72.0
	m.camara.add_child(m.brazos_fp)
	m.brazos_fp.add_child(m.pose_pistola)
	ar = ArsenalFalso.new()
	ar.mundo = m
	m.arsenal = ar
	m.add_child(ar)
	m.brazos_fp.add_child(ar._fp)
	var aspecto := Personajes.aspecto_fp(Ajustes.personaje)
	ar._der = Brazo.crear("Der", 1 << 18, aspecto)
	ar._izq = Brazo.crear("Izq", 1 << 18, aspecto)
	for b in [ar._der, ar._izq]:
		b.poner_capa(1 << 18, false)
		ar._fp.add_child(b)
	m.disparos.arma = _arma("pistola")
	man = Manejo.new()
	man.preparar(ar)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 35, 0)
	sol.light_energy = 1.6
	sol.light_color = Color(1.0, 0.95, 0.86)
	m.add_child(sol)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.47, 0.52)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.78, 0.9)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = e
	m.add_child(we)
	m.add_child(_luz)
	_luz.fov = 40


func _arma(c: String) -> ArmaEnMano:
	var a: ArmaEnMano = ArmaEpoca.new(c) if Armas.ARMAS[c].get("epoca") else ArmaEnMano.new(c)
	a.balas = a.d["cargador"]
	return a


func _paso(dt := DT) -> void:
	var a := m.disparos.arma
	a.avanzar(dt)
	if a.recargando > 0.0:
		for p in a.avanzar_recarga(dt):
			if a is ArmaEpoca:
				(a as ArmaEpoca).al_paso(p, 90)
				if p == "sacar":
					a.gastadas = 0
			elif p == "lista":
				a.cambiar_cargador(9)
	elif a is ArmaEpoca:
		a.toca_ciclo()
	man.mover(0.0, una, dt)
	m.camara.fov = man.fov(72.0)


func _pasar(s: float) -> void:
	for i in maxi(1, roundi(s / DT)):
		_paso()


func _toma() -> void:
	if lado:
		var c: Vector3 = ar._fp.global_transform * Vector3(0, 0.02, -0.1)
		_luz.look_at_from_position(c + Vector3(-0.62, 0.22, 0.12), c)
		_luz.current = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var i := get_window().get_texture().get_image()
	i.resize(ancho, int(float(ancho) * i.get_height() / i.get_width()), Image.INTERPOLATE_LANCZOS)
	hojas.append(i)


func _hoja(nombre: String, columnas := 3) -> void:
	var w: int = hojas[0].get_width()
	var h: int = hojas[0].get_height()
	columnas = mini(columnas, hojas.size())
	var t := Image.create(w * columnas, h * ceili(hojas.size() / float(columnas)), false, hojas[0].get_format())
	for i in hojas.size():
		t.blit_rect(hojas[i], Rect2i(0, 0, w, h), Vector2i(i % columnas * w, i / columnas * h))
	t.save_jpg("%s/e_%s_%s%s.jpg" % [carpeta, clave, nombre, "_lado" if lado else ""], 0.88)
	hojas.clear()


func _todo() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	carpeta = args[0]
	lado = args.has("lado")
	if args.has("grande"):
		ancho = 900
	for a in args:
		if a.begins_with("k="):
			ks = Array(a.substr(2).split_floats(","))
	_montar()
	for c in args[1].split(","):
		for que in args[2].split(","):
			clave = c
			await _que(que)
	get_tree().quit()


func _que(que: String) -> void:
	man.soltar()
	ar.en_mano = "" if clave == "pistola" else clave
	var a := _arma(clave)
	m.disparos.arma = a
	una = que.begins_with("una")
	m.jugador.modo = "quieto"
	man.forzar_mira = false
	var pared: StaticBody3D
	if que == "pared":
		pared = StaticBody3D.new()
		var f := CollisionShape3D.new()
		f.shape = BoxShape3D.new()
		pared.add_child(f)
		m.add_child(pared)
		pared.position = Vector3(0, 1.6, -0.95)
		await get_tree().physics_frame
		await get_tree().physics_frame
	if que == "sacar":
		for i in 6:
			_pasar(0.09)
			await _toma()
		_hoja(que)
		return
	_pasar(1.5)
	match que:
		"quieta", "una", "pared":
			await _toma()
		"tiro", "rafaga":
			var cada := 0.017 if que == "tiro" else float(a.d["espera"])
			for i in 9:
				if i == 1 or que == "rafaga" and i > 0:
					a.gastar(false)
				_pasar(cada * (1.0 if i < 6 else 2.5) if que == "tiro" else cada)
				await _toma()
		"mira":
			man.forzar_mira = true
			for i in 5:
				_pasar(0.045)
				await _toma()
			_pasar(0.3)
			await _toma()
			a.gastar(false)
			for i in 3:
				_pasar(0.03)
				await _toma()
		"seco":
			a.balas = 0
			a.espera = 0.25
			for i in 6:
				_pasar(0.025)
				await _toma()
		"corre":
			m.jugador.modo = "correr"
			for i in 3:
				_pasar(0.12)
				await _toma()
		"corta":
			a.balas = 0
			_recarga(a)
			_pasar(a.recarga_total * 0.4)
			await _toma()
			a.cancelar_recarga()
			for i in 2:
				_pasar(0.07)
				await _toma()
			_pasar(0.3)
			await _toma()
			_recarga(a)
			_pasar(a.recarga_total * 0.4)
			await _toma()
			_pasar(a.recarga_total * 0.65)
			await _toma()
		_:
			if que.ends_with("vacia") or que == "peine" or que == "dos":
				a.balas = 0
				a.tiros = 1
				if clave == "doscanos":
					a.gastadas = 2
			elif que != "ciclo":
				a.balas = 1
				if clave == "doscanos":
					a.gastadas = 1
			_pasar(0.3)
			var total := 0.0
			if que == "ciclo":
				a.gastar(false)
				total = a.d["espera"]
			elif que == "destraba":
				a.trabada = true
				a.empezar_destrabe()
				total = a.recarga_total
			else:
				_recarga(a)
				total = a.recarga_total
			var fotos := ks if not ks.is_empty() else range(12).map(func(i): return (i + 0.5) / 12.0)
			var va := 0.0
			for k in fotos:
				_pasar((k - va) * total)
				va = k
				await _toma()
	_hoja(que)
	if pared:
		pared.free()
		await get_tree().physics_frame


func _recarga(a: ArmaEnMano) -> void:
	if a is ArmaEpoca:
		(a as ArmaEpoca).empezar_con(90)
	else:
		a.empezar_recarga()

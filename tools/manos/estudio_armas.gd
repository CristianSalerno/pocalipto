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
	var fase_paso := 0.0
	var mirando := 0.0
	func vel_andar() -> float:
		return 2.4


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
	var mirada_vertical := 0.0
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
var de_lado := 0.0
var desde := Vector3(-0.62, 0.22, 0.12)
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
	var j := m.jugador
	var v: float = {"andar": 2.4, "correr": 4.6, "agachado": 1.2}.get(j.modo, 0.0)
	j.velocity = Vector3(v * de_lado, 0, -v * (1.0 - absf(de_lado))).rotated(Vector3.UP, j.mirando)
	j.fase_paso += v * dt * (2.2 if v < 4.0 else 1.9)
	man.vaiven._fase_a = j.fase_paso   # (aquí no corre la física: la fase va exacta)
	man.vaiven._fase_b = j.fase_paso
	m.camara.rotation = Vector3(m.mirada_vertical, j.mirando, 0)
	man.mover(0.0, una, dt)
	m.camara.fov = man.fov(72.0)


func _pasar(s: float) -> void:
	for i in maxi(1, roundi(s / DT)):
		_paso()


func _toma() -> void:
	if lado:
		var c: Vector3 = ar._fp.global_transform * Vector3(0, 0.02, -0.1)
		_luz.look_at_from_position(c + desde, c)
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
	if que == "fps":
		_fps(a)
		return
	_pasar(1.5)
	match que:
		"ajusta":
			_ajusta()
			return
		"huesos":   # dónde queda cada articulación, vista desde el arma (metros)
			man.forzar_mira = true
			_pasar(0.6)
			for b in [ar._der, ar._izq]:
				print(b.lado, " muneca ", man._mano[b.lado].origin, " y ", man._mano[b.lado].basis.y, " z ", man._mano[b.lado].basis.z)
				for h in ["Pulgar0", "Pulgar1", "Pulgar2", "Indice1", "Indice2", "Indice3", "Medio1", "Medio2", "Medio3", "Menique1", "Menique2", "Menique3"]:
					print("  ", h, " ", ((man._mano[b.lado] as Transform3D) * b.hueso_en_muneca(h)).origin.snapped(Vector3.ONE * 0.001))
			for q in man.modelos[clave].en_arma:
				print("  * ", q, " ", man.modelos[clave].en_arma[q].origin.snapped(Vector3.ONE * 0.001))
			return
		"vistas", "vistas_mira":   # desde la izquierda, la derecha, arriba y delante
			man.forzar_mira = que == "vistas_mira"
			_pasar(0.6)
			await _toma()
			lado = true
			_luz.fov = 30
			for v in [Vector3(-0.6, 0.1, 0), Vector3(0.6, 0.1, 0), Vector3(0, 0.6, 0.1), Vector3(-0.2, 0.15, -0.6), Vector3(-0.3, 0.25, 0.5)]:
				desde = v
				await _toma()
			lado = false
			m.camara.current = true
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
		"camina", "corre", "agachado":
			m.jugador.modo = {"camina": "andar", "corre": "correr"}.get(que, "agachado")
			_pasar(1.6)
			var rad := TAU / 6.0   # seis momentos de una zancada entera (los dos pies)
			var v2: float = {"camina": 2.4 * 2.2, "corre": 4.6 * 1.9}.get(que, 1.2 * 2.2)
			for i in 6:
				_pasar(rad / v2)
				await _toma()
		"gira":
			for i in 6:
				for n in 9:
					if i in [1, 2]:
						m.jugador.mirando += 3.5 * DT
					_paso()
				await _toma()
			m.jugador.mirando = 0.0
		"frena", "costado":
			m.jugador.modo = "andar"
			de_lado = 1.0 if que == "costado" else 0.0
			_pasar(1.5)
			await _toma()
			m.jugador.modo = "quieto"
			for i in 5:
				_pasar(0.07)
				await _toma()
			de_lado = 0.0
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


## La misma escena a 30, 60 y 144 imágenes por segundo: cuánto se separan el arma y los codos, y si algo tiembla.
func _fps(a: ArmaEnMano) -> void:
	var pistas := {}
	for hz: int in [144, 60, 30]:
		seed(11)
		man.soltar()
		man.vaiven._azar.seed = 5
		man.vaiven._toca_dedos = 6.0
		man.vaiven._aire = 0.0
		man.vaiven._tiempo = 0.0
		a = _arma(clave)
		m.disparos.arma = a
		m.jugador.fase_paso = 0.0
		m.jugador.mirando = 0.0
		m.jugador.modo = "quieto"
		man.forzar_mira = false
		var pista := []
		var temblor := 0.0
		var antes := []
		for i in 11 * hz:
			var t: float = float(i) / hz
			m.jugador.modo = "andar" if t >= 2.0 and t < 4.0 else ("correr" if t >= 4.0 and t < 5.5 else "quieto")
			man.forzar_mira = t >= 6.5 and t < 8.5
			if t >= 9.0 and t < 9.5:
				m.jugador.mirando += 3.0 / hz
			if i == int(7.5 * hz) or i == 10 * hz:
				a.gastar(false)
			_paso(1.0 / hz)
			# temblor: ida y vuelta de una imagen a la siguiente (quieto o andando, sin tiros)
			antes.append(ar._fp.position)
			if antes.size() > 3:
				antes.pop_front()
			if antes.size() == 3 and t > 1.0 and t < 4.0:
				var p: Vector3 = antes[1] - antes[0]
				var q: Vector3 = antes[2] - antes[1]
				if p.dot(q) < 0.0:
					temblor = maxf(temblor, minf(p.length(), q.length()))
			if (i + 1) % (hz / 6) == 0:
				pista.append([ar._fp.transform, ar._der.codo_global() * 1.0, ar._izq.codo_global() * 1.0, m.camara.fov, t])
		pistas[hz] = pista
		print(clave, " zoom ", pista.map(func(x): return x[3]).min(), " ", hz, " temblor mm ", snappedf(temblor * 1000.0, 0.01))
	for hz in [60, 30]:
		var peor := [0.0, 0.0, 0.0, 0.0, 0.0]
		var cuando := [0.0, 0.0, 0.0, 0.0, 0.0]
		for i in pistas[144].size():
			var A: Array = pistas[144][i]
			var B: Array = pistas[hz][i]
			var d := [(A[0].origin - B[0].origin).length() * 1000.0,
					rad_to_deg(A[0].basis.get_rotation_quaternion().angle_to(B[0].basis.get_rotation_quaternion())),
					(A[1] - B[1]).length() * 1000.0, (A[2] - B[2]).length() * 1000.0, absf(A[3] - B[3])]
			for n in 5:
				if A[4] > 1.0 and d[n] > peor[n]:
					peor[n] = snappedf(d[n], 0.01)
					cuando[n] = snappedf(A[4], 0.1)
		print(clave, " ", hz, " contra 144: arma mm, giro °, codo der mm, codo izq mm, fov ", peor, " en s ", cuando)


func _recarga(a: ArmaEnMano) -> void:
	if a is ArmaEpoca:
		(a as ArmaEpoca).empezar_con(90)
	else:
		a.empezar_recarga()


## Busca los giros de los dedos para que cada articulación caiga donde se pide (metros, vista desde el arma) y los
## imprime: el resultado se copia a datos/armas_manos.gd. Solo se usa al preparar una postura nueva.
const Agarre := preload("res://datos/armas_manos.gd")

func _ajusta() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	for mano in Agarre.METAS:
		var g: Dictionary = Agarre.METAS[mano]
		var b: Node3D = ar._der if g["lado"] == "Der" else ar._izq
		b.poner_pose(g["de"], true)
		var base: Dictionary = b.datos_pose(g["de"])
		var M: Transform3D = Agarre.muneca(mano, man._agarres["pistola"]["empunadura" if g["lado"] == "Der" else "apoyo"][g["lado"]]["viejo"])
		var sale := base.duplicate()
		for dedo in g["dedos"]:
			var metas: Array = g["dedos"][dedo]
			var h0 := int(metas[0])
			var x := PackedFloat32Array([0, 0, 0, 0, 0])
			var prueba := func(v: PackedFloat32Array) -> float:
				var e := 0.0
				b.esqueleto.set_bone_pose_rotation(b._indice["%s%d" % [dedo, h0]], (base["%s%d" % [dedo, h0]] as Quaternion) * Quaternion.from_euler(Vector3(v[0], v[1], v[2])))
				for n in 2:
					b.esqueleto.set_bone_pose_rotation(b._indice["%s%d" % [dedo, h0 + 1 + n]], (base["%s%d" % [dedo, h0 + 1 + n]] as Quaternion) * Quaternion(Vector3.RIGHT, v[3 + n]))
				var pts := [(M * b.hueso_en_muneca("%s%d" % [dedo, h0 + 1])).origin, (M * b.hueso_en_muneca("%s%d" % [dedo, h0 + 2])).origin,
						M * man._yema(b, "%s%d" % [dedo, h0 + 2])]
				for n in 3:
					e += (pts[n] as Vector3).distance_squared_to(metas[n + 1]) * 1e4
				return e + 0.12 * (v[0] * v[0] + 2.0 * v[1] * v[1] + v[2] * v[2]) + 0.05 * (v[3] * v[3] + v[4] * v[4])
			var mejor: float = prueba.call(x)
			var salto := 0.5
			for i in 6000:
				var y := x.duplicate()
				for n in 5:
					y[n] += azar.randfn(0.0, salto)
				y[1] = clampf(y[1], -0.9, 0.9)
				y[3] = clampf(y[3], -0.5, 1.2)
				y[4] = clampf(y[4], -0.4, 1.0)
				var e: float = prueba.call(y)
				if e < mejor:
					mejor = e
					x = y
				if i % 600 == 599:
					salto *= 0.6
			prueba.call(x)
			print("# ", mano, " ", dedo, " error ", snappedf(mejor, 0.01), " ", x)
			for n in 3:
				var h := "%s%d" % [dedo, h0 + n]
				var q: Quaternion = b.esqueleto.get_bone_pose_rotation(b._indice[h])
				print('\t\t"%s": Quaternion(%.5f, %.5f, %.5f, %.5f),' % [h, q.x, q.y, q.z, q.w])

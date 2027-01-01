extends "res://tools/pruebas_tiro/caso.gd"
## Las pruebas de probar.gd (aparte, porque un guion que arranca con -s todavía no conoce los autoloads).
const Armas := preload("res://datos/armas.gd")
const ARMAS_1 := ["", "pala", "pistola", "revolver", "doscanos", "asalto", "cerrojo"]
const ARMAS_2 := ["tambor", "cuchillo", "hozymartillo", "hacha", "maza", "espadon", "granada", "botella"]
var m: Node
var libre: Vector3
var _peor := {}   # combinación -> manos de más
var _cuantas := 0


func todo() -> void:
	m = arbol.current_scene
	for grupo in ["supervivientes", "enemigos"]:
		for x in arbol.get_nodes_in_group(grupo):
			x.queue_free()
	m.reloj.minutos_por_segundo = 0.0
	m.depuracion.inmortal = true
	await cuadros(3)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("semilla"):   # semilla3: siempre el mismo sitio
			seed(int(a.trim_prefix("semilla")))
	libre = _llano(m)
	campo_libre(m, libre)
	m.jugador.global_position = libre
	var parte := OS.get_cmdline_user_args()
	if parte.is_empty() or "manos" in parte or "manos1" in parte or "manos2" in parte:
		await _manos(ARMAS_1 if "manos1" in parte else (ARMAS_2 if "manos2" in parte else ARMAS_1 + ARMAS_2))
	if parte.is_empty() or "choques" in parte:
		await _choques()
	if "traza" in parte:
		await _traza()
	if parte.is_empty() or "coches" in parte:
		await _coches()
	print("PRUEBA TOTAL: ", mal, " mal")
	arbol.quit(1 if mal else 0)


# --- MANOS ---------------------------------------------------------------------------------------

func _vistas(lado: String) -> Array:
	return m.manos_fp(lado).filter(func(n): return n.is_visible_in_tree())


func _mirar(que: String, segundos: float) -> void:
	# (todos los brazos colgados de la cámara, también los que el reparto no conozca)
	var brazos: Array = m.brazos_fp.find_children("*", "Node3D", true, false).filter(func(n): return n.get("esqueleto") != null)
	for i in int(segundos * 60.0):   # con --fixed-fps 60 va más rápido que el reloj
		await arbol.process_frame
		_cuantas += 1
		for lado in ["Izq", "Der"]:
			var hay := []
			for b in brazos:
				if is_instance_valid(b) and b.lado == lado and b.is_visible_in_tree():
					hay.append(str(m.brazos_fp.get_path_to(b)))
			if hay.size() > 1:
				_peor[que + " " + lado] = hay
			for b in brazos:
				if is_instance_valid(b) and b.is_visible_in_tree() and not _con_guante(b):
					_peor[que + " sin guante"] = str(m.brazos_fp.get_path_to(b))


## La manga también está en «encima»: el guante se conoce por su tejido (0 lana, 6 goma del traje).
func _con_guante(b: Node) -> bool:
	return b.encima.any(func(x): return x.material_override.get_shader_parameter("tejido") in [0, 6])


func _soltar_vicios(v: Node) -> void:
	if v.cigarro > 0.0:
		v._tirar_colilla()
	v._t_trago = -1.0
	v._t_cafe = -1.0
	v.tragos = 0


func _manos(claves: Array) -> void:
	var v = m.modulo("vicios")
	var ropero = m.modulo("frio").ropero
	if ropero._puesto.get("manos", {}).get("tipo", "") != "guantes":   # (usar otra vez es sacárselos)
		ropero.usar_callado("guantes")
	m.cambiar_vista()
	await cuadros(40)
	for clave in claves:
		if clave == "pala":
			m.mochila.contenido["Diglater Shovel"] = 1
			m.sacar_pala()
		elif clave == "pistola":   # (la de siempre: no es un objeto de la mochila)
			m.arsenal.guardar_arma(true)
			if m.lleva_pala:
				m.alternar_pala()
			if not m.lleva_pistola:
				m.alternar_pistola()
			ok(m.lleva_pistola and not m.lleva_pala, "pistola en la mano")
		elif clave != "":
			for parte in (["hoz", "martillo"] if clave == "hozymartillo" else [clave]):   # (son dos objetos)
				m.mochila.contenido[m.arsenal._nombre_objeto(parte)] = 1
			m.arsenal.equipar(clave, true)
		await _mirar(clave + " sacando", 0.5)
		for cosa in ["nada", "cigarrillo", "trago", "cafe"]:
			_soltar_vicios(v)
			await cuadros(4)
			match cosa:
				"cigarrillo":
					v._encender()
				"trago":
					v.tragos = 3
					v._beber()
				"cafe":
					v._tomar_cafe(m.OBJETOS["cafe"])
			var que := "%s+%s" % [clave, cosa]
			await _mirar(que, 0.7)
			if cosa == "cigarrillo":
				await _mirar(que, 2.0)
				var izq := _vistas("Izq")
				var en_mano: bool = v._fp.izq.is_visible_in_tree()
				print("PRUEBA       %s: izquierda=%d derecha=%d cigarrillo %s" % [que, izq.size(), _vistas("Der").size(), "en la mano" if en_mano else "en los labios"])
				if clave in ["pistola", "revolver", "cuchillo"]:
					ok(en_mano, que + ": una mano con el arma y la otra con el cigarrillo")
				elif clave != "" and Armas.dos_manos(clave):
					ok(not en_mano, que + ": el arma pide las dos, el cigarrillo va a los labios")
			if Armas.ARMAS.has(clave):
				m.disparos.arma.balas = 0
				m.mochila.contenido[m.OBJETOS["balas_pistola"]["nombre"]] = 30
				m.disparos.recargar()
				await _mirar(que + "+recarga", 0.6)
			m.alternar_linterna()
			await _mirar(que + "+luz", 0.6)
			m.movil.alternar()
			await _mirar(que + "+celular", 0.6)
			if m.movil.abierto:
				m.movil.alternar()
			if m.movil.luz_encendida:
				m.movil.alternar_luz()
			m.jugador.tiempo_golpe = 0.3
			await _mirar(que + "+golpe", 0.4)
		if clave == "pala":
			m.alternar_pala()
		elif clave != "":
			m.arsenal.guardar_arma(true)
		await _mirar(clave + " guardando", 0.3)
	_soltar_vicios(v)
	v._encender()
	await _mirar("a pie", 1.5)
	var bici := _bici(libre)
	m.subir_a_bici(bici)
	await _mirar("bici+cigarrillo", 1.0)
	m.bajar_de_bici()
	await _mirar("bajar de bici", 0.5)
	bici.queue_free()
	_soltar_vicios(v)
	m.cambiar_vista()
	await cuadros(5)
	for k in _peor:
		print("PRUEBA       de más: ", k, " ", _peor[k])
	ok(_peor.is_empty(), "nunca más de dos manos y siempre con guantes (%d fotogramas mirados)" % _cuantas)


# --- CHOQUES -------------------------------------------------------------------------------------

func _bici(p: Vector3) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	b.set_script(load("res://scripts/3d/bici_3d.gd"))
	m.add_child(b)
	b.global_position = p
	b.bateria = 100.0
	return b


func _bloque(medida: Vector3, delante: float, giro: float, capa := 1, corrido := 0.0) -> StaticBody3D:
	var s := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = medida
	f.shape = c
	s.add_child(f)
	s.collision_layer = capa
	m.add_child(s)
	s.global_position = libre + Vector3(corrido, medida.y * 0.5, -delante)
	s.rotation.y = giro
	return s


## Tira el vehículo hacia -Z a "rapidez" contra el bloque. Devuelve lo que pasó.
## Que venga andando de verdad: motor prendido y ruedas girando (si no, las cubiertas clavadas lo frenan solas).
func _ya_andando(b: Node3D, rapidez: float) -> void:
	if b.get("peso"):
		b.motor_encendido = true
		b.peso.giran = [rapidez, rapidez]


## El mundo sigue cargando cosas mientras se prueba: se vacía la pista otra vez justo antes de cada golpe.
func _despejar(menos: Array) -> void:
	var caja := BoxShape3D.new()
	caja.size = Vector3(40, 6, 50)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = caja
	q.transform.origin = libre + Vector3(0, 1, -10)
	q.collision_mask = 0xFFFFFFFF
	for h in m.get_world_3d().direct_space_state.intersect_shape(q, 256):
		if h.collider is StaticBody3D and not h.collider in menos:
			h.collider.collision_layer = 0


## Al chocar: qué encuentra el vehículo si se corre a cada lado y sigue (lo mismo que mira ChoqueSuave.hueco).
func _que_estorba(b: CharacterBody3D, bloque: Node3D) -> void:
	var c := KinematicCollision3D.new()
	for x in [0.45, -0.45, 0.9, -0.9]:
		var t := b.global_transform
		var a := "libre"
		if b.test_move(t, Vector3(x, 0, 0), c):
			a = "de lado %s %s" % ["BLOQUE" if c.get_collider() == bloque else str(c.get_collider()), c.get_normal().snapped(Vector3.ONE * 0.01)]
		t.origin.x += x
		if b.test_move(t, Vector3(0, 0, -0.8), c):
			a += " / adelante %s %s en %s" % ["BLOQUE" if c.get_collider() == bloque else str(c.get_collider()), c.get_normal().snapped(Vector3.ONE * 0.01), (c.get_position() - b.global_position).snapped(Vector3.ONE * 0.01)]
		print("TRAZA estorba %.2f: %s" % [x, a])


func _lanzar_contra(b: CharacterBody3D, bloque: Node3D, rapidez: float, segundos := 2.0) -> Dictionary:
	_despejar([bloque])
	b.global_position = libre
	b.rotation = Vector3.ZERO
	b.vel = Vector3(0, 0, -rapidez)
	b.velocidad = rapidez
	b.reset_physics_interpolation()
	_ya_andando(b, rapidez)
	Input.action_press("mover_arriba")
	var menor := 99.0
	var tiron := 0.0
	var hondo := 0.0
	var antes := rapidez
	var llega := 0.0   # la velocidad que traía al tocar
	var c := KinematicCollision3D.new()
	for i in int(segundos * Engine.physics_ticks_per_second):
		await arbol.physics_frame
		var r: float = Vector2(b.vel.x, b.vel.z).length()
		menor = minf(menor, r)
		tiron = maxf(tiron, antes - r)
		if llega == 0.0:
			for j in b.get_slide_collision_count():
				if b.get_slide_collision(j).get_collider() == bloque:
					llega = antes
					if "traza" in OS.get_cmdline_user_args():
						_que_estorba(b, bloque)
		antes = r
		if b.test_move(b.global_transform, Vector3.ZERO, c, 0.001, true) and c.get_collider() == bloque:
			hondo = maxf(hondo, c.get_depth())
	Input.action_release("mover_arriba")
	return {"llega": llega if llega > 0.0 else rapidez, "menor": menor, "tiron": tiron, "hondo": hondo, "avance": libre.z - b.global_position.z, "lado": b.global_position.x - libre.x, "final": antes}


func _choques() -> void:
	print("PRUEBA choques_suaves = ", m.get_node("/root/Fisica").on("choques_suaves"))
	var casos := [
		["pared a 30°", Vector3(12, 2, 0.4), 6.0, deg_to_rad(60), 1, 0.0],
		["pared a 45°", Vector3(12, 2, 0.4), 6.0, deg_to_rad(45), 1, 0.0],
		["pared de frente", Vector3(12, 2, 0.4), 6.0, 0.0, 1, 0.0],
		["poste centrado", Vector3(0.25, 3, 0.25), 6.0, 0.0, 1, 0.0],
		["poste corrido", Vector3(0.25, 3, 0.25), 6.0, 0.0, 1, 0.15],
		["esquina", Vector3(6, 2, 6), 9.0, 0.0, 1, 3.1],
		["bordillo", Vector3(12, 0.15, 3), 6.0, 0.0, 1, 0.0],
		["valla", Vector3(12, 1.1, 0.08), 6.0, 0.0, 4, 0.0],
	]
	for rapidez in [5.0, 9.0]:
		var b := _bici(libre)
		m.subir_a_bici(b)
		await cuadros(3)
		for k in casos:
			var bl := _bloque(k[1], k[2], k[3], k[4], k[5])
			await cuadros(2)
			var r: Dictionary = await _lanzar_contra(b, bl, rapidez)
			var cruza: bool = r.avance > k[2] + 0.4
			var bien: bool = r.hondo < 0.08
			if k[0] in ["pared de frente", "valla"]:
				bien = bien and not cruza
			elif k[0] == "bordillo" or k[0].begins_with("poste") or k[0] == "esquina":
				bien = bien and cruza and r.menor > rapidez * 0.35
			else:
				bien = bien and r.menor > rapidez * 0.6
			ok(bien, "bici %d m/s %s: menor %.1f, tirón %.1f, dentro %.2f, avance %.1f, lado %.1f" % [rapidez, k[0], r.menor, r.tiron, r.hondo, r.avance, r.lado])
			bl.queue_free()
			await cuadros(2)
		# bajarse pegado a una valla
		var v := _bloque(Vector3(0.1, 1.1, 8), 0.0, 0.0, 4, 0.5)
		b.global_position = libre
		b.rotation = Vector3.ZERO
		b.vel = Vector3.ZERO
		await cuadros(2)
		m.bajar_de_bici()
		await cuadros(2)
		ok(m.jugador.global_position.x < libre.x + 0.45, "bajar junto a una valla: queda de este lado (%.2f)" % (m.jugador.global_position.x - libre.x))
		v.queue_free()
		b.queue_free()
		await cuadros(3)


## Coche contra lo mismo, con el interruptor prendido y apagado, y bici contra un coche parado.
func _coches() -> void:
	var fisica = m.get_node("/root/Fisica")
	var casos := [
		["pared a 30°", Vector3(24, 2, 0.4), 9.0, deg_to_rad(60), 0.0],
		["pared a 45°", Vector3(24, 2, 0.4), 9.0, deg_to_rad(45), 0.0],
		["pared de frente", Vector3(24, 2, 0.4), 9.0, 0.0, 0.0],
		["poste centrado", Vector3(0.25, 3, 0.25), 9.0, 0.0, 0.0],
		["poste corrido", Vector3(0.25, 3, 0.25), 9.0, 0.0, 0.8],
		["esquina", Vector3(6, 2, 6), 11.0, 0.0, 3.7],
	]
	var estaba: bool = fisica.on("choques_suaves")
	for suave in ([true] if "solosuave" in OS.get_cmdline_user_args() else [true, false]):
		fisica.activas["choques_suaves"] = suave
		for k in casos:
			# (coche nuevo cada vez: el anterior queda abollado)
			var b: Node3D = m.crear_coche(libre, 0.0, Vector2i(3, 3), false, "", "sedan")
			b.averia = ""
			b.energia = b.energia_max
			await cuadros(3)
			m.subir_al_coche(b)
			var bl := _bloque(k[1], k[2], k[3], 1, k[4])
			await cuadros(2)
			var r: Dictionary = await _lanzar_contra(b, bl, 8.0)
			var linea := "coche 8 m/s %s (suave %s): llega %.1f, menor %.1f, tirón %.1f, dentro %.2f, avance %.1f, lado %.1f" % [k[0], suave, r.llega, r.menor, r.tiron, r.hondo, r.avance, r.lado]
			if suave:
				var bien: bool = r.hondo < 0.08
				if k[0] == "pared de frente":
					bien = bien and r.avance < k[2] + 0.4
				elif k[0].begins_with("pared"):
					bien = bien and r.menor > r.llega * 0.45
				elif k[4] > 0.0:   # le pega con la punta: se frena, pero sigue de largo
					bien = bien and r.tiron < r.llega * 0.65 and r.avance > k[2] - k[1].z * 0.5 - 2.3 + 1.2  # (1,2 m más allá de donde toca)
				ok(bien, linea)
			else:
				print("PRUEBA       ", linea)
			m.bajar_del_coche(true)
			bl.queue_free()
			b.queue_free()
			await cuadros(3)
		# la bici contra un coche parado: de costado, y rozándole la punta
		for corrido in [0.0, 2.2]:
			var quieto: Node3D = m.crear_coche(libre + Vector3(corrido, 0, -7.0), PI / 2.0, Vector2i(3, 3), false, "", "sedan")
			var bici := _bici(libre)
			await cuadros(3)
			m.subir_a_bici(bici)
			var r2: Dictionary = await _lanzar_contra(bici, quieto, 8.0)
			var linea2 := "bici 8 m/s contra coche parado, corrida %.1f (suave %s): menor %.1f, tirón %.1f, dentro %.2f, avance %.1f, lado %.1f" % [corrido, suave, r2.menor, r2.tiron, r2.hondo, r2.avance, r2.lado]
			if suave:
				ok(r2.hondo < 0.08 and (corrido == 0.0 or r2.menor > 4.0), linea2)
			else:
				print("PRUEBA       ", linea2)
			m.bajar_de_bici()
			quieto.queue_free()
			bici.queue_free()
			await cuadros(3)
	fisica.activas["choques_suaves"] = estaba


## Cuadro a cuadro, un coche contra una pared en diagonal (para ver qué lo frena).
func _traza() -> void:
	for grados in [60, 45]:
		var b: Node3D = m.crear_coche(libre, 0.0, Vector2i(3, 3), false, "", "sedan")
		b.averia = ""
		b.energia = b.energia_max
		await cuadros(3)
		m.subir_al_coche(b)
		var bl := _bloque(Vector3(24, 2, 0.4), 9.0, deg_to_rad(grados), 1, 0.0)
		await cuadros(2)
		b.global_position = libre
		b.rotation = Vector3.ZERO
		b.vel = Vector3(0, 0, -8)
		b.velocidad = 8.0
		_ya_andando(b, 8.0)
		_despejar([bl])
		Input.action_press("mover_arriba")
		for i in 100:
			await arbol.physics_frame
			if i % 4 == 0 or b.get_slide_collision_count() > 0 and i % 2 == 0:
				var con := ""
				for j in b.get_slide_collision_count():
					var c: KinematicCollision3D = b.get_slide_collision(j)
					var otro: Node3D = c.get_collider()
					con += " %s%s" % [otro.name, c.get_normal().snapped(Vector3.ONE * 0.01)]
					if otro != bl and otro is StaticBody3D and not (c.get_normal().y > 0.7):
						con += " [AJENO %s capa %d en %s, choca en %s]" % [otro.get_path(), otro.collision_layer, (otro.global_position - libre).snapped(Vector3.ONE * 0.1), (c.get_position() - libre).snapped(Vector3.ONE * 0.1)]
				print("TRAZA %d %d vel %s rumbo %.0f giro %.1f gas %.1f pos %s%s" % [grados, i, b.vel.snapped(Vector3.ONE * 0.1), rad_to_deg(b.rotation.y), b.giro_vel, b.gas, (b.global_position - libre).snapped(Vector3.ONE * 0.1), con])
		Input.action_release("mover_arriba")
		m.bajar_del_coche(true)
		bl.queue_free()
		b.queue_free()
		await cuadros(3)

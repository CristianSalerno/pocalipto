extends RefCounted
## La rareza de cada vehículo (lo que hace la tecla G y lo que pasa solo).
## Todo son funciones sueltas que reciben el vehículo: así el script grande queda igual para todos.
## Lo que hay que recordar o compartir online se guarda en `v.extra`.

const Averias := preload("res://scripts/3d/vehiculos/averias_vehiculo.gd")
const EfectosFisica := preload("res://scripts/3d/efectos_fisica.gd")
const Remolque := preload("res://scripts/3d/vehiculos/remolque_vehiculo.gd")
const Ahumadora := preload("res://scripts/3d/vehiculos/ahumadora.gd")
const CURA := 1.2  # vida por segundo de quien viaja en la caja de la ambulancia
const BALAS_TORRETA := 150


## Lo que ofrece la tecla G ahora mismo ("" = nada).
static func texto(v: Node3D, dentro: bool) -> String:
	if v.explotado or v.volcado:
		return ""
	var tira := Remolque.texto(v, dentro)
	if tira != "":
		return tira
	match String(v.datos.especial):
		"sirena":
			if dentro and v.mi_asiento <= 2 and not v.le_falta("bateria"):
				return "Siren off" if v.extra.get("sirena", false) else "Siren on"
		"cuchillas":
			if dentro:
				return "Stop the blades" if v.extra.get("activo", false) else "Start the blades"
		"acoplar":
			if dentro and v.conduzco and not Remolque.prendido():
				if String(v.extra.get("remolque", "")) != "":
					return "Drop the trailer"
				if _acoplado_cerca(v):
					return "Hitch the trailer"
		"soltar_sidecar":
			if dentro and v.mi_asiento != 3 and v.dibujo.tiene("sidecar"):
				return "Drop the sidecar"
		"cajon":
			if not dentro and not v.extra.get("cajon", false) and v.to_local(v.mundo.jugador.global_position).z > v.medio_largo * 0.4:
				return "Open the coffin"
		"plegar":
			if not dentro and v.ocupantes.is_empty():
				return "Fold and carry"
	tira = Remolque.texto(v, dentro, true)
	return tira if tira != "" else Averias.texto_empujar(v, dentro)


static func usar(v: Node3D, dentro: bool) -> void:
	if not v.explotado and not v.volcado and Remolque.usar(v, dentro):
		return
	var que := texto(v, dentro)
	if que == "":
		return
	if que == Averias.texto_empujar(v, dentro):
		Averias.alternar_empuje(v)
		return
	if que == Remolque.texto(v, dentro, true) and Remolque.usar(v, dentro, true):
		return
	match String(v.datos.especial):
		"sirena":
			v.poner_extra("sirena", not v.extra.get("sirena", false))
		"cuchillas":
			v.poner_extra("activo", not v.extra.get("activo", false))
			v._sonar_uno("golpe_metal", 3, v.global_position, 0.6)
		"acoplar":
			var ya := String(v.extra.get("remolque", ""))
			if ya != "":
				v.poner_extra("remolque", "")
				var viejo := _por_nombre(v, ya)
				if viejo:
					viejo.poner_extra("tira", "")
			else:
				var a := _acoplado_cerca(v)
				a.poner_extra("tira", String(v.name))
				v.poner_extra("remolque", String(a.name))
			v._sonar("cadena", 1.0)
		"soltar_sidecar":
			v.poner_extra("suelto", true)
			v.romper_pieza("sidecar", v.vel * 0.6 + v.global_transform.basis.x * 2.0)
			v._sonar_uno("golpe_metal", 3, v.global_position, 1.0)
		"cajon":
			_abrir_cajon(v)
		"plegar":
			v.poner_extra("plegado", Red.mi_id())
			v.mundo.plegado = v
			v.mundo.mostrar_mensaje("Folded. Press %s to put it down" % _tecla("fabricar"), 3.0)


static func _tecla(accion: String) -> String:
	for e in InputMap.action_get_events(accion):
		if e is InputEventKey:
			return OS.get_keycode_string(e.physical_keycode if e.physical_keycode else e.keycode)
	return "G"


## El monopatín que se lleva plegado se apoya delante de quien lo carga.
static func desplegar(v: Node3D, donde: Vector3, giro: float) -> void:
	v.global_position = donde
	v.rotation.y = giro
	v._cop_pos = donde
	v._cop_giro = giro
	v.poner_extra("plegado", 0)
	v.reset_physics_interpolation()


## Pone a la vista lo que diga `extra` (lo llama cada cambio, venga de acá o de otra computadora).
static func mostrar(v: Node3D) -> void:
	if v.modelo == "fm_ahumadora":
		Ahumadora.humo(v)
	var plegado: bool = int(v.extra.get("plegado", 0)) != 0
	if v.modelo == "monopatin":
		v.visible = not plegado
		v.collision_layer = 0 if plegado else 1
		if plegado:
			v.remove_from_group("interactuables")
		else:
			v.add_to_group("interactuables")
	if v.extra.get("suelto", false) and v.mi_asiento == 3 and v.modelo == "sidecar":
		v.mundo.herir_en_vehiculo(8.0)
		v.mundo.mostrar_mensaje("They let you go!", 2.5)
		v.mundo.bajar_del_coche(true)
	if v.modelo in Remolque.REMOLQUES:
		var pata: MeshInstance3D = v.dibujo.pieza("pata")
		if pata:
			pata.visible = String(v.extra.get("tira", "")) == "" and int(v.extra.get("mano", 0)) == 0


## La primera vez que se abre algo puede haber sorpresa. true = hoy no se sube, ya pasó algo.
static func antes_de_abrir(v: Node3D) -> bool:
	if v.modelo != "bus" or v.extra.get("abierto", false) or v.explotado:
		return false
	v.poner_extra("abierto", true)
	v.mover_pieza("puerta_1d", 1.0, 0.5)
	v._sonar("puerta_abre", 1.0)
	if v.semilla % 100 >= 60:
		return false
	var puerta: Vector3 = v.global_transform * Vector3(v.medio_ancho + 0.9, 0, -1.6)
	for i in 2 + v.semilla % 3:
		_sale_infectado(v, puerta + v.global_transform.basis * Vector3(0.7 * (i % 2), 0, 0.8 * i))
	v.mundo.mostrar_mensaje("The bus wasn't empty!", 3.0)
	return true


static func _sale_infectado(v: Node3D, pos: Vector3) -> void:
	if Red.es_cliente():
		Red.vehiculo_sorpresa(pos)
	else:
		v.mundo.crear_enemigo(pos, false)


static func _abrir_cajon(v: Node3D) -> void:
	v.poner_extra("cajon", true)
	for n in v.partes_del_baul():
		v.mover_pieza(n, 1.0, 0.5)
	v.mover_pieza("cajon", 1.0, 1.1)
	v._sonar("puerta_abre", 1.0, 0.7)
	await v.get_tree().create_timer(1.1).timeout
	if not is_instance_valid(v):
		return
	v.mover_pieza("cajon_tapa", 1.0, 0.4)
	v._sonar("golpe_seco", 1.0)
	var atras: Vector3 = v.global_transform * Vector3(0.9, 0, v.medio_largo + 1.0)
	if v.semilla % 5 < 2:
		_sale_infectado(v, atras)
		v.mundo.mostrar_mensaje("Not dead enough!", 2.5)
	else:
		for t in [["k", 1], ["l", 3], ["y", 1]]:
			v.mundo.soltar_en_suelo(t[0], t[1])
		v.mundo.mostrar_mensaje("Somebody was smuggling in here", 2.5)


static func _por_nombre(v: Node3D, nombre: String) -> Node3D:
	var n := v.get_parent().get_node_or_null(nombre) if nombre != "" else null
	return n as Node3D


static func _acoplado_cerca(v: Node3D) -> Node3D:
	var enganche: Vector3 = v.global_transform * v.dibujo.marca("acople", Vector3(0, 0.5, v.medio_largo))
	for o in v.get_tree().get_nodes_in_group("vehiculos"):
		if o.modelo == "acoplado" and not o.volcado and not o.explotado and String(o.extra.get("tira", "")) == "":
			var suyo: Vector3 = o.global_transform * o.dibujo.marca("acople", Vector3(0, 0.5, -o.medio_largo))
			if suyo.distance_to(enganche) < 2.6:
				return o
	return null


## Si otro lo arrastra, lo coloca detrás y devuelve true (no usa la física normal).
static func mueve(v: Node3D, delta: float) -> bool:
	if v.modelo == "monopatin" and int(v.extra.get("plegado", 0)) != 0:
		var quien := int(v.extra["plegado"])
		if v.mundo and v.mio():
			if quien != Red.mi_id() and not Red.jugadores.has(quien):
				desplegar(v, v.global_position, v.rotation.y)  # quien lo llevaba ya no está en la partida
			elif quien == Red.mi_id() and v.mundo.plegado == null:
				v.mundo.plegado = v  # partida cargada con el monopatín a cuestas: lo sigues llevando
		if quien == Red.mi_id() and v.mundo:
			v.global_position = v.mundo.jugador.global_position
		return true
	if Remolque.prendido():
		return Remolque.mueve(v, delta)
	if not v.modelo in Remolque.REMOLQUES:
		return false
	var tractor := _por_nombre(v, String(v.extra.get("tira", "")))
	if tractor == null or tractor.explotado:
		if v.has_meta("tractor"):
			v.remove_meta("tractor")
			for t in v.get_collision_exceptions():
				v.remove_collision_exception_with(t)
				t.remove_collision_exception_with(v)
		return false
	if not v.has_meta("tractor"):
		v.set_meta("tractor", true)
		v.add_collision_exception_with(tractor)
		tractor.add_collision_exception_with(v)
	var gancho: Vector3 = tractor.global_transform * tractor.dibujo.marca("acople", Vector3(0, 0.5, tractor.medio_largo))
	var mio: Vector3 = v.dibujo.marca("acople", Vector3(0, 0.5, -v.medio_largo))
	var hacia: Vector3 = gancho - v.global_position  # el origen del acoplado está sobre su eje
	hacia.y = 0.0
	if hacia.length() > 0.3:
		v.rotation.y = lerp_angle(v.rotation.y, atan2(-hacia.x, -hacia.z), 1.0 - exp(-14.0 * delta))
	var nuevo: Vector3 = gancho - Basis(Vector3.UP, v.rotation.y) * Vector3(0, 0, mio.z)
	var antes := v.global_position
	v.global_position = Vector3(nuevo.x, antes.y, nuevo.z)
	v.vel = (v.global_position - antes) / maxf(delta, 0.001)
	v.vel.y = 0.0
	if v.vel.length() > 25.0:
		v.vel = Vector3.ZERO
	v.velocidad = v.vel.dot(-v.global_transform.basis.z)
	v._cop_pos = v.global_position
	v._cop_giro = v.rotation.y
	v._apoyar(delta)
	v._animar(delta)
	v._carroceria(delta, 0.0)
	return true


static func despierto(v: Node3D) -> bool:
	return Averias.despierto(v) or Remolque.despierto(v) or v.extra.get("sirena", false) or v.extra.get("activo", false) \
		or int(v.extra.get("plegado", 0)) != 0 \
		or (v.modelo == "ambulancia" and v.mi_asiento >= 3)  # estacionada también cura (dormida dejaba de hacerlo)


## Lo que pasa solo, cada paso, en todas las computadoras.
static func paso(v: Node3D, delta: float) -> void:
	Averias.paso(v, delta)
	Remolque.paso(v, delta)
	match String(v.modelo):
		"patrullero", "ambulancia":
			_paso_sirena(v, delta)
			if v.modelo == "ambulancia" and v.mi_asiento >= 3 and not v.explotado:
				if v.mundo.supervivencia.salud < 100.0:
					v.mundo.supervivencia.sumar("salud", CURA * delta)
		"segway":
			# frenar de golpe con un segway es comerse el piso
			if v.conduzco and v.freno_mano and v.velocidad > 4.0:
				v._t_bobada += delta
				if v._t_bobada > 0.12:
					v._t_bobada = 0.0
					_volar(v, 6.0)
			else:
				v._t_bobada = 0.0
		"cortadora":
			_paso_cuchillas(v, delta)
		"bote":
			v.VELOCIDAD_MAX = float(v.datos.velocidad) * (1.0 + 0.25 * maxi(v.ocupantes.size() - 1, 0))
		"fm_ahumadora":
			Ahumadora.paso(v, delta)


static func _volar(v: Node3D, dano: float) -> void:
	var dir: Vector3 = -v.global_transform.basis.z
	var rapidez: float = absf(v.velocidad)
	var mundo: Node = v.mundo
	mundo.bajar_del_coche(true)
	mundo.jugador.caer_rodando(dir, minf(rapidez, 6.0))
	mundo.herir_en_vehiculo(dano)
	mundo.mostrar_mensaje("Nobody brakes hard on a segway", 2.5)


static func _paso_sirena(v: Node3D, delta: float) -> void:
	var si: bool = v.extra.get("sirena", false) and not v.explotado and not v.le_falta("bateria")
	if si and v._snd_sirena == null:
		v._snd_sirena = EfectosFisica.crear_bucle(v, "sirena", 120.0)
	if v._snd_sirena:
		EfectosFisica.ajustar_bucle(v._snd_sirena, 0.9 if si else 0.0, 1.0 if v.modelo == "patrullero" else 0.86, delta * 2.0)
	if si and v.mio():
		v._t_bobada -= delta
		if v._t_bobada <= 0.0:
			v._t_bobada = 1.2
			v.mundo.energia_mundo.ruido(v.global_position, 85.0)


static func _paso_cuchillas(v: Node3D, delta: float) -> void:
	if not v.extra.get("activo", false) or not v.motor_andando():
		return
	v._t_bobada -= delta
	if v._t_bobada > 0.0:
		return
	v._t_bobada = 0.2
	var centro: Vector3 = v.global_transform * Vector3(0, 0, -0.35)
	if v.mio():
		for e in v.get_tree().get_nodes_in_group("enemigos"):
			if e.global_position.distance_squared_to(centro) < 1.7:
				e.recibir_golpe(45.0, v.global_position)
				EfectosFisica.de(v).sonar("cuerpo_golpe", centro, 1.0, randf_range(0.93, 1.07))
	# los amigos también se cortan: cada computadora mira a su propia persona
	var j: Node3D = v.mundo.jugador
	if v.mundo.coche_actual == null and j.global_position.distance_squared_to(centro) < 1.3:
		v.mundo.jugador_herido(9.0, centro, "golpe")


## Piezas propias que se mueven (remos, paletas, cuchillas, torreta...).
static func animar(v: Node3D, delta: float) -> void:
	var d: ModeloVehiculo = v.dibujo
	match String(v.modelo):
		"cortadora":
			if v.extra.get("activo", false) and v.motor_andando():
				_girar(d, "cuchillas", Vector3.UP, delta * 40.0)
		"bote":
			v._vuelta += delta * clampf(v.velocidad * 1.6 + (1.5 if absf(v.gas) > 0.1 else 0.0), -5.0, 5.0)
			for lado in ["i", "d"]:
				var s := -1.0 if lado == "i" else 1.0
				var remo: MeshInstance3D = d.pieza("remo_" + String(lado))
				if remo == null:
					continue
				var t: Transform3D = d.reposo(remo.name)
				var va: float = sin(v._vuelta) * 0.55
				var hunde: float = cos(v._vuelta) * 0.13
				remo.transform = Transform3D(Basis(Vector3.UP, -s * va) * Basis(Vector3.BACK, s * hunde) * t.basis, t.origin)
		"cisne":
			_girar(d, "paletas", Vector3.RIGHT, -v.velocidad * delta * 2.4)
		"helicoptero":
			v.Vuelo.animar(v, delta)
		"lancha":
			var m: MeshInstance3D = d.pieza("motor_fuera")
			if m:
				var t: Transform3D = d.reposo("motor_fuera")
				m.transform = Transform3D(t.basis * Basis(Vector3.UP, -v.giro_volante * 0.5), t.origin)
			_girar(d, "helice", Vector3.BACK, (v.velocidad * 3.0 + v.gas * 8.0) * delta)
		"blindado":
			var torreta: MeshInstance3D = d.pieza("torreta")
			if torreta and v.ocupantes.has(5) and v.mundo:
				var hacia: float = v.mundo.mirada_de(v.ocupantes[5]) - v.rotation.y
				v._vuelta = lerp_angle(v._vuelta, hacia, 1.0 - exp(-8.0 * delta))
				var t: Transform3D = d.reposo("torreta")
				torreta.transform = Transform3D(Basis(Vector3.UP, v._vuelta) * t.basis, t.origin)
	Remolque.animar(v)


static func _girar(d: ModeloVehiculo, n: String, eje: Vector3, cuanto: float) -> void:
	var p := d.pieza(n)
	if p:
		p.transform.basis = p.transform.basis * Basis(eje, cuanto)

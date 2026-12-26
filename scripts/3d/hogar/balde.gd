extends Node3D
## EL BALDE: una cosa del mundo (no ocupa la mochila). Se levanta con E, se llena en cualquier grifo, bañera, bomba o
## piscina, se lleva colgando de la mano y con F se tira el agua: apaga lo que arda (apagar.gd). R lo deja en el suelo.
## Sacar un arma, subir a un vehículo, rodar o morirse lo suelta.

const Suelto = preload("res://scripts/3d/hogar/balde_suelto.gd")
const PoseSentado = preload("res://scripts/3d/vehiculos/pose_sentado.gd")
const Mando = preload("res://scripts/mando.gd")

# ---------------------------------------------------------------- NÚMEROS
const CABE := 9.0
const LLUVIA := 0.012  # litros por segundo que junta un balde dejado bajo la lluvia
const ALCANCE := 2.1  # m delante de ti donde cae el agua
const RADIO := 1.35  # m que moja
const SEG_TIRAR := 0.62
const MOMENTO := 0.42  # parte del gesto en que sale el agua
const ASA := 0.372  # m del fondo a la mano
const SEG_HERVIR := 5.0
const EVAPORA := 0.9  # lo que queda del agua después de hervirla

var mundo: Node3D
var hogar: Node3D
var _lleva := false
var _l := 0.0
var _q := "clean"
var _modelo: Node3D
var _agua: MeshInstance3D
var _malla: ArrayMesh
var _chorro: CPUParticles3D
var _tira := 0.0
var _salio := false
var _vaiven := Vector2.ZERO  # péndulo: adelante, lado
var _vel := Vector2.ZERO
var _antes := Vector3.ZERO
var _golpe_antes := Callable()
var _postura_antes := Callable()
var _ola := 0.0


func en_mano() -> bool:
	return _lleva


func litros() -> float:
	return _l


func _ready() -> void:
	process_priority = 60  # después del muñeco
	_chorro = CPUParticles3D.new()
	_chorro.mesh = _malla_chorro()
	_chorro.amount = 150
	_chorro.lifetime = 0.62
	_chorro.one_shot = true
	_chorro.explosiveness = 0.86
	_chorro.emitting = false
	_chorro.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_chorro.emission_sphere_radius = 0.12
	_chorro.spread = 13.0
	_chorro.gravity = Vector3(0, -9.8, 0)
	_chorro.particle_flag_align_y = true
	_chorro.scale_amount_min = 0.5
	_chorro.scale_amount_max = 1.7
	add_child(_chorro)


static func _malla_chorro() -> Mesh:
	var e := SphereMesh.new()
	e.radius = 0.02
	e.height = 0.1
	e.radial_segments = 6
	e.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.8, 0.84, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic_specular = 0.8
	e.material = m
	return e


## El mismo balde de los muebles, con el asa levantada (en el suelo la tiene caída hacia un lado).
func _malla_en_mano() -> ArrayMesh:
	if _malla:
		return _malla
	var de: Mesh = mundo.modulo("muebles").malla_balde()
	_malla = ArrayMesh.new()
	for s in de.get_surface_count():
		var a: Array = de.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var signo := 0.0
		for p in v:
			if p.y > 0.3:
				signo += p.z
		var giro := Basis(Vector3.RIGHT, -PI / 4.0 * signf(signo))
		var eje := Vector3(0, 0.25, 0)
		for i in v.size():
			if v[i].y > 0.268:
				v[i] = eje + giro * (v[i] - eje)
		a[Mesh.ARRAY_VERTEX] = v
		_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_malla.surface_set_material(s, de.surface_get_material(s))
	return _malla


# ---------------------------------------------------------------- el agua de dentro

func nueva_agua(padre: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = hogar.agua.disco(2.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 24.0
	padre.add_child(m)
	return m


func poner_agua(m: MeshInstance3D, l: float, q: String, agita: float) -> void:
	m.visible = l > 0.1
	if not m.visible:
		return
	var k := clampf(l / CABE, 0.0, 1.0)
	var r := lerpf(0.1, 0.13, k)
	m.position = Vector3(0, lerpf(0.04, 0.232, k), 0)
	m.scale = Vector3(r, 1, r)
	m.material_override = hogar.agua.material(q)
	m.set_instance_shader_parameter("agita", agita)


# ---------------------------------------------------------------- en el suelo

## El módulo de los muebles acaba de poner un balde de los de siempre: se le añade lo de cogerlo.
func hacer_cogible(cuerpo: RigidBody3D, l := 0.0, q := "clean", dejado := false) -> Node3D:
	var s: Node3D = Suelto.new()
	s.control = self
	s.cuerpo = cuerpo
	s.litros = l
	s.calidad = q
	s.dejado = dejado
	cuerpo.add_child(s)
	return s


func coger(s: Node3D) -> void:
	if _lleva or mundo.subir_bajar.ocupado:
		return
	var l: float = s.litros
	var q: String = s.calidad
	var clave: String = s.cuerpo.clave()
	mundo.modulo("muebles").rotos[clave] = true
	hogar._decir("balde", clave, [], s.global_position)
	s.cuerpo.queue_free()
	mundo.jugador.gesto_abajo = true
	mundo.jugador.gesto_mano = 0.45
	_tomar(l, q)
	_sonar("hogar/balde", mundo.jugador.global_position + Vector3(0, 0.4, 0), -3.0)


func _tomar(l: float, q: String) -> void:
	_lleva = true
	_l = l
	_q = q
	var ars = mundo.get("arsenal")
	if ars:
		ars.guardar_arma(true)
	var j: Node3D = mundo.jugador
	mundo.lleva_pistola = false
	mundo.lleva_pala = false
	j.lleva_pistola = false
	j.lleva_pala = false
	j.pose_arma = "pala"  # la mano cerrada
	_golpe_antes = j.golpe_propio
	_postura_antes = j.postura_arma
	j.golpe_propio = _golpear
	j.postura_arma = _postura
	_modelo = Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = _malla_en_mano()
	_modelo.add_child(m)
	_agua = nueva_agua(_modelo)
	add_child(_modelo)
	_vaiven = Vector2.ZERO
	_vel = Vector2.ZERO
	_antes = j.global_position
	_colocar(0.016)


func _soltar_manos() -> void:
	_lleva = false
	_tira = 0.0
	var j: Node3D = mundo.jugador
	if j.golpe_propio == _golpear:
		j.golpe_propio = _golpe_antes
	if j.postura_arma == _postura:
		j.postura_arma = _postura_antes
	var ars = mundo.get("arsenal")
	if ars == null or ars.en_mano == "":
		j.pose_arma = ""
	if is_instance_valid(_modelo):
		_modelo.queue_free()
	_modelo = null


## Lo deja en el suelo, a tus pies (de pie, con su agua). tumbado: se te cae.
func dejar(tumbado := false) -> void:
	if not _lleva:
		return
	var j: Node3D = mundo.jugador
	var frente := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var p: Vector3 = j.global_position + frente * 0.42 + frente.cross(Vector3.UP) * 0.2
	var esp: PhysicsDirectSpaceState3D = j.get_world_3d().direct_space_state
	var pecho: Vector3 = j.global_position + Vector3(0, 0.7, 0)
	if not esp.intersect_ray(PhysicsRayQueryParameters3D.create(pecho, Vector3(p.x, pecho.y, p.z), 1, [j.get_rid()])).is_empty():
		p = j.global_position  # hay una pared delante
	var y: float = j.global_position.y
	var toca := esp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.9, p.z), Vector3(p.x, y - 0.6, p.z), 1 | 32, [j.get_rid()]))
	p.y = toca["position"].y if not toca.is_empty() else y
	var t := Transform3D(Basis(Vector3.UP, randf() * TAU), p + Vector3(0, 0.005, 0))
	var l := _l
	var q := _q
	_soltar_manos()
	if tumbado and l > 0.5:
		derramar(p, l, q)
		l = 0.0
	var s := _poner(t, l, q)
	if s:
		hogar._decir("balde", s.clave(), [mundo.modulo("muebles").a_lista(t), l, q], p)
	_sonar("hogar/balde", p, 0.0 if tumbado else -4.0)


## Aparece un balde dejado por alguien.
func _poner(t: Transform3D, l: float, q: String) -> RigidBody3D:
	var mu: Node3D = mundo.modulo("muebles")
	for i in 5:  # (dos baldes no pueden nacer en el mismo sitio exacto)
		mu.movidos.erase(mu.clave_de(t.origin))
		if not mu.rotos.has(mu.clave_de(t.origin)):
			break
		t.origin.x += 0.11
	var s: RigidBody3D = mu.nuevo_suelto("balde", hogar, t, null, 0)
	if s:
		for h in s.get_children():
			if h is Suelto:
				h.litros = l
				h.calidad = q
				h.dejado = true
				h._dibujar()
	return s


func derramar(p: Vector3, l: float, _calidad: String) -> void:
	hogar.salpicadura(p, clampf(l / CABE, 0.2, 1.0))
	hogar.fuegos.mancha(p, clampf(l / CABE, 0.4, 1.0))
	_sonar("hogar/baldazo", p, -6.0)
	hogar.mojar(p, 0.8, l)


func beber_de(s: Node3D) -> void:
	mundo.jugador.gesto_abajo = true
	mundo.jugador.gesto_mano = 0.9
	s.litros = maxf(0.0, s.litros - hogar.agua.TRAGO)
	s._dibujar()
	hogar._decir("balde", s.cuerpo.clave(), [s.litros], s.global_position)
	_sonar("hogar/trago", s.global_position + Vector3(0, 0.3, 0), -2.0)
	hogar.agua.tragar(s.calidad)


# ---------------------------------------------------------------- en la mano

## E sobre una fuente con el balde: lo llena, o lo echa dentro.
func en_fuente(f: Node3D) -> void:
	if _tira > 0.0:
		return
	var ag: Node = hogar.agua
	if _l < CABE - 0.5 and f.hay_agua():
		var falta := CABE - _l
		mundo.empezar_tarea(f.mueble, "FILLING THE BUCKET", 1.0 if not f.hay_presion() else 2.4, func() -> void:
			if not _lleva or not is_instance_valid(f):
				return
			var r: Array = ag.coger(f, falta)
			_q = r[1] if _l < 0.3 else ag.peor(_q, r[1])
			_l += r[0]
			_ola = 1.0
			ag.contar(f)
			mundo.mostrar_mensaje("%d litres, %s. Do not spill the State's water." % [roundi(_l), _q] if r[0] > 0.3 else "Not even a bucketful of nothing.", 2.4))
		Red.extra.hogar.emitir("hogar/baldazo" if not f.hay_presion() else "hogar/lavarse", f.boca(), &"Suspenso", -5.0, 0.8, 14.0)
		if f.hay_presion():
			mundo.modulo("muebles").sonar("canilla", f.global_position, 0.8)
	elif _l > 0.5 and f.t["litros"] > 0.0 and not f.t.has("cisterna") and f.tipo != "piscina":
		var l := minf(_l, f.t["litros"] - f.litros())
		ag.echar(f, l, _q)
		_l -= l
		_tira = 0.0
		hogar.salpicadura(f.boca(), 0.7)
		_sonar("hogar/baldazo", f.boca(), -6.0)


## ¿Llevas un balde de agua turbia que se podría hervir? (lo preguntan el fogón, la hoguera, la cocina y la estufa)
func puede_hervir() -> bool:
	return _lleva and _l >= 0.5 and _q == "cloudy" and _tira <= 0.0


## E sobre un fuego encendido: hierve el agua del balde, que queda limpia, y llena las botellas vacías que lleves.
## (La que brilla no se arregla hirviéndola.) "cosa" es el fuego; "donde", el punto del que sale el vapor.
func hervir(cosa: Node3D, donde: Vector3) -> void:
	var j: Node3D = mundo.jugador
	var tiendas = mundo.modulo("tiendas")
	j.gesto_mano = 0.8
	_sonar("hogar/balde", donde, -4.0)
	if tiendas:
		tiendas.cuerpo._vapor(donde)
	mundo.empezar_tarea(cosa, "BOILING THE WATER", SEG_HERVIR, func() -> void:
		if not puede_hervir():
			return
		_l *= EVAPORA
		_q = "clean"
		_ola = 1.0
		var botellas := _embotellar()
		mundo.mostrar_mensaje("Boiled. Whatever lived in it has resigned." + (" %d bottle%s filled." % [botellas, "" if botellas == 1 else "s"] if botellas > 0 else ""), 3.0))
	mundo.tarea["gesto"] = func() -> void:
		j.gesto_abajo = true
		j.gesto_mano = 0.7


## Pasa agua limpia del balde (1 litro cada una) a las botellas vacías de la mochila.
func _embotellar() -> int:
	var vacia: String = mundo.OBJETOS["botella_vacia"]["nombre"]
	var n := 0
	while _l >= 1.0 and mundo.mochila.cantidad(vacia) > 0:
		mundo.mochila.quitar(vacia, 1)
		if mundo.mochila.anadir("a", 1) < 1:
			mundo.mochila.anadir("botella_vacia", 1)
			break
		_l -= 1.0
		n += 1
	return n


func _golpear() -> bool:
	if not _lleva:
		return false
	if _tira > 0.0:
		return true
	if _l < 0.5:
		return false  # vacío: el puñetazo de siempre
	_tira = SEG_TIRAR
	_salio = false
	mundo.jugador.espera_golpe = SEG_TIRAR + 0.15
	return true


func _sale_el_agua() -> void:
	_salio = true
	var j: Node3D = mundo.jugador
	var frente := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var de: Vector3 = _modelo.global_position + Vector3(0, 0.25, 0) + frente * 0.15
	var hasta: Vector3 = j.global_position + frente * ALCANCE
	var esp: PhysicsDirectSpaceState3D = j.get_world_3d().direct_space_state
	var pared := esp.intersect_ray(PhysicsRayQueryParameters3D.create(de, Vector3(hasta.x, de.y, hasta.z), 1, [j.get_rid()]))
	if not pared.is_empty():
		hasta = pared["position"] - frente * 0.1
	var suelo := esp.intersect_ray(PhysicsRayQueryParameters3D.create(hasta + Vector3(0, 0.6, 0), hasta + Vector3(0, -1.5, 0), 1 | 32, [j.get_rid()]))
	var piso: float = suelo["position"].y if not suelo.is_empty() else j.global_position.y
	hasta.y = piso
	var l := _l
	_l = 0.0
	chorro(de, hasta, l)
	hogar._decir("baldazo", "", [de, hasta, l], hasta)
	Mando.vibrar(0.25, 0.1, 0.12)
	mundo.energia_mundo.ruido(j.global_position, 5.0)


## El chorro que se ve (también el de otro jugador) y lo que apaga al llegar.
func chorro(de: Vector3, hasta: Vector3, l: float) -> void:
	var plano := Vector3(hasta.x - de.x, 0, hasta.z - de.z)
	var v := maxf(plano.length(), 0.6) / 0.42
	_chorro.global_position = de
	_chorro.direction = (plano.normalized() + Vector3(0, 0.22, 0)).normalized()
	_chorro.initial_velocity_min = v * 0.72
	_chorro.initial_velocity_max = v * 1.15
	_chorro.restart()
	SonidoVivo.emitir("hogar/baldazo", de, &"Suspenso", 1.0, randf_range(0.93, 1.07), 18.0)  # (cada uno el suyo)
	get_tree().create_timer(0.38, false).timeout.connect(func() -> void:
		hogar.salpicadura(hasta + Vector3(0, 0.06, 0), 1.0)
		hogar.salpicadura(hasta + Vector3(randf_range(-0.4, 0.4), 0.06, randf_range(-0.4, 0.4)), 0.7)
		hogar.fuegos.mancha(hasta, clampf(l / CABE, 0.5, 1.0))
		if hogar.mojar(hasta, RADIO, l) > 0:
			mundo.mostrar_mensaje(["Fire extinguished. Fill in form 12-B.", "Out. The fire has been nationalised.", "Steam. The only honest cloud today."].pick_random(), 2.4))


## La llama el muñeco al terminar de animarse: el brazo del balde.
func _postura(delta: float) -> void:
	var j: Node3D = mundo.jugador
	if not _lleva or j.muerto or j.vehiculo:
		return
	var rig := PoseSentado.piezas_de(j)
	var frente := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var der := frente.cross(Vector3.UP).normalized()
	if _tira > 0.0:
		_tira -= delta
		var u := 1.0 - maxf(_tira, 0.0) / SEG_TIRAR
		var atras := smoothstep(0.0, 0.28, u) * (1.0 - smoothstep(0.28, 0.5, u))
		var va := smoothstep(0.26, 0.5, u) * (1.0 - smoothstep(0.72, 1.0, u))
		if u >= MOMENTO and not _salio:
			_sale_el_agua()
		rig.tronco.rotation.y += -0.55 * atras + 0.35 * va
		rig.tronco.rotation.x += -0.12 * va
		var cadera: Vector3 = j.global_position + Vector3(0, 0.95, 0)
		var p := cadera + der * lerpf(0.3, 0.1, va) + frente * (0.12 - 0.42 * atras + 0.42 * va) + Vector3(0, 0.12 * atras + 0.3 * va - 0.12 * (1.0 - va), 0)
		PoseSentado.ik(rig.hombro_der, rig.codo_der, Vector3(0, -0.245, -0.01), p, Vector3(1, -0.6, 0.3), 1.0, 1.0)
		if atras + va > 0.02:
			var fondo: Vector3 = p - Vector3(0, 0.2, 0) + frente * 0.1 - der * 0.12
			PoseSentado.ik(rig.hombro_izq, rig.codo_izq, Vector3(0, -0.245, -0.01), fondo, Vector3(-1, -0.6, 0.3), 1.0, clampf((atras + va) * 1.4, 0.0, 1.0))
		return
	# Colgando: el brazo casi recto, un poco separado; lleno, el cuerpo se inclina al otro lado
	var peso := _l / CABE
	rig.hombro_der.rotation.x *= lerpf(0.45, 0.2, peso)
	rig.hombro_der.rotation.z += 0.2 * signf(rig.hombro_der.position.x)
	rig.codo_der.rotation.x = 0.12
	rig.tronco.rotation.z += 0.09 * peso * signf(rig.hombro_der.position.x)


func _process(delta: float) -> void:
	if not _lleva or get_tree().paused:
		return
	var j: Node3D = mundo.jugador
	var ars = mundo.get("arsenal")
	if j.muerto or mundo.coche_actual or j.tiempo_rodando > 0.0 or j.tiempo_saltando > 0.0:
		dejar(true)
		return
	if mundo.lleva_pistola or mundo.lleva_pala or (ars and ars.en_mano != ""):
		dejar()
		return
	if Input.is_action_just_pressed("reparar") and j.puede_moverse and not mundo.subir_bajar.ocupado and _tira <= 0.0 and mundo.tarea.is_empty() \
			and not (is_instance_valid(mundo.cosa_cercana) and mundo.cosa_cercana.is_in_group("vehiculos")):
		dejar()
		return
	_colocar(delta)
	_ola = move_toward(_ola, clampf(_vel.length() * 0.25, 0.0, 0.5), delta * 0.8)
	poner_agua(_agua, _l, _q, _ola)


func _colocar(delta: float) -> void:
	var j: Node3D = mundo.jugador
	var frente := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var der := frente.cross(Vector3.UP).normalized()
	var mano: Vector3 = PoseSentado.piezas_de(j).codo_der.to_global(Vector3(0, -0.27, -0.02))
	if mundo.primera_persona:
		var c: Camera3D = mundo.camara
		mano = c.global_position + frente * 0.42 + der * 0.3 + Vector3(0, -0.42, 0)
		if _tira > 0.0:
			var u := 1.0 - _tira / SEG_TIRAR
			mano += frente * 0.35 * sin(u * PI) + Vector3(0, 0.25 * sin(u * PI), 0)
	# Péndulo: la mano lo arrastra y él se retrasa
	var a := (mano - _antes) / maxf(delta, 0.004)
	_antes = mano
	var empuje := Vector2(a.dot(frente), a.dot(der)).limit_length(6.0)
	_vel += (-_vaiven * 34.0 - _vel * 5.0 - empuje * 1.1) * minf(delta, 0.03)
	_vaiven = (_vaiven + _vel * minf(delta, 0.03)).limit_length(0.5)
	var giro := Basis(der, _vaiven.x) * Basis(frente, _vaiven.y)
	if _tira > 0.0:
		var u := 1.0 - _tira / SEG_TIRAR
		var vuelca := smoothstep(0.26, 0.5, u) * (1.0 - smoothstep(0.75, 1.0, u))
		giro = Basis(der, -1.75 * vuelca + 0.5 * smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.25, 0.4, u)))
	_modelo.global_transform = Transform3D(giro * Basis(der, Vector3.UP, -frente), mano) * Transform3D(Basis(), Vector3(0, -ASA, 0))


## Otro balde como el de la mano, para el muñeco de otro jugador: cuelga del asa.
func para_otro() -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = _malla_en_mano()
	m.position.y = -ASA
	n.add_child(m)
	return n


func pistas() -> Array:
	if not _lleva or mundo.subir_bajar.ocupado:
		return []
	var l: Array = []
	if _l >= 0.5:
		l.append({"accion": "golpear", "texto": "Throw the water", "detalle": "%d l · %s" % [roundi(_l), _q]})
	l.append({"accion": "reparar", "texto": "Put the bucket down"})
	return l


func _sonar(nombre: String, p: Vector3, db := 0.0) -> void:
	Red.extra.hogar.emitir(nombre, p, &"Suspenso", db, randf_range(0.93, 1.07), 18.0)


# ---------------------------------------------------------------- guardar y contar

func guardar() -> Dictionary:
	var suelo := []
	for s in get_tree().get_nodes_in_group("baldes"):
		if s.dejado and not s.is_queued_for_deletion() and not s.cuerpo.is_queued_for_deletion():
			suelo.append([mundo.modulo("muebles").a_lista(s.cuerpo.global_transform), s.litros, s.calidad])
	return {"suelo": suelo, "mano": [_l, _q] if _lleva else []}


func cargar(d: Dictionary, con_mano := true) -> void:
	for s in get_tree().get_nodes_in_group("baldes"):
		if s.dejado:
			s.dejado = false
			s.cuerpo.free()
	for b in d.get("suelo", []):
		_recibir_uno(b)
	var m: Array = d.get("mano", [])
	if con_mano and m.size() == 2 and m[1] in hogar.agua.COLOR and not _lleva:
		_tomar(clampf(float(m[0]), 0.0, CABE), m[1])


func _recibir_uno(b) -> void:
	if b is Array and b.size() == 3 and b[0] is Array and b[0].size() == 12 and b[2] in hogar.agua.COLOR:
		_poner(mundo.modulo("muebles")._de_lista(b[0]), clampf(float(b[1]), 0.0, CABE), b[2])


func _suelto(clave: String) -> Node3D:
	for s in get_tree().get_nodes_in_group("baldes"):
		if not s.cuerpo.is_queued_for_deletion() and s.cuerpo.clave() == clave:
			return s
	return null


## [litros, calidad] del balde del suelo con esa clave.
func contenido(clave: String) -> Array:
	var s := _suelto(clave)
	return [s.litros, s.calidad] if s else [0.0, "clean"]


## (anfitrión) Un balde que se queda sin dueño: al suelo en p, para todos.
func abandonar(p: Vector3, l: float, q: String) -> void:
	var t := Transform3D(Basis(), p + Vector3(0, 0.005, 0))
	var s := _poner(t, l, q)
	if s:
		hogar._decir("balde", s.clave(), [mundo.modulo("muebles").a_lista(t), l, q], p)


## Otro jugador cogió (v vacío), dejó un balde ([sitio, litros, calidad]) o bebió de él ([litros]).
func recibir(clave: String, v) -> void:
	if v is Array and v.size() == 1:  # bebió de él
		var b := _suelto(clave)
		if b and v[0] is float and is_finite(v[0]):
			b.litros = clampf(v[0], 0.0, CABE)
			b._dibujar()
	elif v is Array and v.is_empty():
		mundo.modulo("muebles").rotos[clave] = true
		for s in get_tree().get_nodes_in_group("baldes"):
			if s.cuerpo.clave() == clave:
				s.cuerpo.queue_free()
	else:
		_recibir_uno(v)

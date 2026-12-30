extends Node3D
## MUEBLES Y OBJETOS SOVIÉTICOS (MS-02). Desde fuera:
##   mundo.modulo("muebles").amueblar(hab) -> Array          llena un cuarto con lógica (contrato casas <-> muebles)
##   mundo.modulo("muebles").crear(id, padre, t) -> Node3D   una pieza suelta (la lista: datos/muebles_nuevos.gd y datos/muebles_medidas.gd)
## Los cuartos solo existen de verdad cuando estás cerca (scripts/3d/muebles/habitacion.gd).

const Hilos := preload("res://scripts/hilos.gd")
const Habitacion := preload("res://scripts/3d/muebles/habitacion.gd")
const Vivo := preload("res://scripts/3d/muebles/vivo_mueble.gd")
const Suelto := preload("res://scripts/3d/muebles/suelto_mueble.gd")
const Lectura := preload("res://scripts/3d/muebles/lectura.gd")
const PoseSentado := preload("res://scripts/3d/vehiculos/pose_sentado.gd")
const EfectosFisica := preload("res://scripts/3d/efectos_fisica.gd")

const HILOS := 3  # cuartos que se piensan a la vez
const ALCANCE_ENCHUFE := 14.0
const ROBUSTOS := ["lata", "vidrio", "loza"]  # los pequeños de esto son redondos: ruedan

var mundo: Node3D
const SIN_LUZ_PROPIA := ["deposito", "altillo", "establo"]  # quien levanta la casa no les pone lámpara: la ponemos aquí

var habitaciones: Array[Node3D] = []
var registrados := {}  # clave -> true
var rotos := {}
var movidos := {}  # clave -> [12 números]
var bebidos := {}  # canilla -> día en que bebiste
var sentado_en: Node3D

var _tareas: Array = []  # [tarea, trabajo, al_terminar]
var _cola: Array = []
var _turno := 0
var _espera_techo := 0.0
var _espera_empujon := 0.0
var _golpe_antes := 0.0
var _sentado := {}
var _llama: Mesh
var _gota: Mesh
var _anicos := {}


func poner_lugares() -> void:
	ModelosMuebles.preparar()


func empezar(_nueva: bool) -> void:
	ModelosMuebles.preparar()


# ---------------------------------------------------------------- lo que usan los demás

## Amuebla un cuarto. Devuelve los nodos creados (uno por cuarto, con meta "piso").
func amueblar(hab: Dictionary) -> Array:
	var padre: Node3D = hab.get("padre")
	if padre == null or not hab.has("rect"):
		return []
	ModelosMuebles.preparar()
	var h := Node3D.new()
	h.set_script(Habitacion)
	if not hab.has("lampara") and hab.get("tipo", "") in SIN_LUZ_PROPIA:
		hab["lampara"] = true
	h.configurar(self, hab)
	padre.add_child(h)
	recordar(h)
	return [h]


## Una pieza suelta donde se quiera. Lo pequeño nace como cosa que se empuja; lo demás, quieto y con su choque.
func crear(id: String, padre: Node3D, t: Transform3D) -> Node3D:
	if not MueblesMedidas.M.has(id):
		push_warning("No existe el mueble " + id)
		return null
	ModelosMuebles.preparar()
	if MueblesNuevos.es_suelto(id):
		return nuevo_suelto(id, padre, t, null, hash(id))
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Mueble_" + id
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	cuerpo.transform = t
	var mi := MeshInstance3D.new()
	mi.mesh = ModelosMuebles.dar(id)["malla"]
	mi.visibility_range_end = 110.0
	cuerpo.add_child(mi)
	for c in MueblesNuevos.cajas(id, Transform3D()):
		cuerpo.add_child(MueblesNuevos.forma(c[0], c[1]))
	padre.add_child(cuerpo)
	_poner_partes(id, cuerpo, null, hash(id))
	return cuerpo


func _poner_partes(id: String, cuerpo: Node3D, habitacion: Node3D, semilla: int) -> void:
	if MueblesNuevos.vive(id):
		var v := nuevo_vivo(id, habitacion)
		v.semilla = semilla
		v.cuerpo = cuerpo
		cuerpo.add_child(v)
	else:
		var partes: Dictionary = ModelosMuebles.dar(id).get("partes", {})
		for n in partes:
			var p := MeshInstance3D.new()
			p.mesh = partes[n][0]
			p.position = partes[n][1]
			cuerpo.add_child(p)


# ---------------------------------------------------------------- lo que usan los cuartos

func nuevo_vivo(id: String, habitacion: Node3D) -> Node3D:
	var v := Node3D.new()
	v.set_script(Vivo)
	v.modulo = self
	v.id = id
	v.uso = MueblesNuevos.uso(id)
	v.habitacion = habitacion
	return v


func nuevo_suelto(id: String, padre: Node3D, t: Transform3D, habitacion: Node3D, semilla: int) -> Node3D:
	var global := padre.global_transform * t
	var c := clave_de(global.origin)
	if rotos.has(c):
		return null
	var s := RigidBody3D.new()
	s.set_script(Suelto)
	s.modulo = self
	s.id = id
	s.habitacion = habitacion
	s.material = MueblesNuevos.material(id)
	s.vidrio = MueblesNuevos.es_vidrio(id)
	s.mass = maxf(MueblesNuevos.peso(id), 0.15)
	s._clave = c
	var m: Array = MueblesMedidas.M[id]
	var tam: Vector3 = m[2]
	var centro: Vector3 = m[1] + tam / 2.0
	s.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	s.center_of_mass = centro - Vector3(0, tam.y * 0.15, 0)
	var mi := MeshInstance3D.new()
	mi.mesh = ModelosMuebles.dar(id)["malla"]
	s.add_child(mi)
	var col := CollisionShape3D.new()
	if s.material in ROBUSTOS and tam.x < 0.4 and absf(tam.x - tam.z) < tam.x * 0.6:
		var cil := CylinderShape3D.new()
		cil.radius = maxf(minf(tam.x, tam.z) / 2.0, 0.02)
		cil.height = maxf(tam.y, 0.03)
		col.shape = cil
	else:
		var caja := BoxShape3D.new()
		caja.size = Vector3(maxf(tam.x, 0.03), maxf(tam.y, 0.03), maxf(tam.z, 0.03))
		col.shape = caja
	col.position = centro
	s.add_child(col)
	s.transform = t
	padre.add_child(s)
	if movidos.has(c):
		s.global_transform = _de_lista(movidos[c])
	_poner_partes(id, s, habitacion, semilla)
	if id == "balde" and mundo.modulo("hogar"):  # (MS-20) se puede coger, llenar y tirar
		mundo.modulo("hogar").balde.hacer_cogible(s)
	return s


func recordar(h: Node3D) -> void:
	if not habitaciones.has(h):
		habitaciones.append(h)


func olvidar(h: Node3D) -> void:
	habitaciones.erase(h)


func clave_de(pos: Vector3) -> String:
	return "m%d,%d,%d" % [roundi(pos.x * 10.0), roundi(pos.y * 10.0), roundi(pos.z * 10.0)]


func a_lista(t: Transform3D) -> Array:
	var r := []
	for v in [t.basis.x, t.basis.y, t.basis.z, t.origin]:
		r.append_array([snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)])
	return r


func _de_lista(a: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), Vector3(a[6], a[7], a[8])).orthonormalized(), Vector3(a[9], a[10], a[11]))


## Hace "trabajo" en otro hilo y después llama a "al_terminar" en el normal.
func en_otro_hilo(trabajo: Callable, al_terminar: Callable, primero := false) -> void:
	if primero:  # (un cuarto recién roto por una explosión no espera a los patios de lejos)
		_cola.push_front([trabajo, al_terminar])
	else:
		_cola.append([trabajo, al_terminar])


func _llevar_hilos() -> void:
	for i in range(_tareas.size() - 1, -1, -1):
		var t: Array = _tareas[i]
		if WorkerThreadPool.is_task_completed(t[0]):
			Hilos.esperar(t[0])
			_tareas.remove_at(i)
			if t[2].is_valid():
				t[2].call()
	while _tareas.size() < HILOS and not _cola.is_empty():
		var c: Array = _cola.pop_front()
		if c[1].is_valid():
			_tareas.append([WorkerThreadPool.add_task(c[0], false, "amueblar"), c[0], c[1]])


func _exit_tree() -> void:
	Hilos.cerrando = true
	for t in _tareas:
		Hilos.esperar(t[0])
	_tareas.clear()
	_cola.clear()


# ---------------------------------------------------------------- sonidos y pedazos

func sonar(nombre: String, pos: Vector3, vol := 1.0, tono := 1.0) -> void:
	EfectosFisica.de(self).sonar("mueble_" + nombre, pos, vol, tono * randf_range(0.96, 1.05))


func sonar_golpe(material: String, pos: Vector3, vol := 0.6, tono := 1.0) -> void:
	EfectosFisica.de(self).sonar_uno("mueble_" + material, 3, pos, vol, tono * randf_range(0.93, 1.07))


func bucle(padre: Node3D, nombre: String) -> AudioStreamPlayer3D:
	return EfectosFisica.crear_bucle(padre, nombre, 14.0)


func se_rompio(s: Node3D) -> void:
	rotos[s.clave()] = true
	movidos.erase(s.clave())
	var pos := s.global_position + Vector3(0, 0.05, 0)
	EfectosFisica.de(self).sonar_uno("vidrio_roto", 3, pos, 0.7, randf_range(1.1, 1.45))
	var loza: bool = s.material == "loza"
	var padre := s.get_parent()
	if padre == null:
		return
	var suelo := pos.y
	var q := PhysicsRayQueryParameters3D.create(pos, pos - Vector3(0, 3, 0), 1 | 32)
	q.exclude = [s.get_rid()]
	var choca := get_world_3d().direct_space_state.intersect_ray(q)
	suelo = choca["position"].y if choca else pos.y - 0.05
	var mi := MeshInstance3D.new()
	mi.mesh = _malla_anicos(loza)
	mi.visibility_range_end = 14.0
	padre.add_child(mi)
	mi.global_position = Vector3(pos.x, suelo + 0.004, pos.z)
	mi.rotation.y = randf() * TAU
	var p := CPUParticles3D.new()
	p.mesh = _malla_anicos(loza, true)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 14
	p.lifetime = 0.55
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.4
	p.angular_velocity_max = 500.0
	padre.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)
	mundo.energia_mundo.ruido(pos, 7.0)


# Pedacitos de vidrio o loza (una malla para todos).
func _malla_anicos(loza: bool, uno := false) -> Mesh:
	var k := "%s%s" % [loza, uno]
	if not _anicos.has(k):
		var r := RandomNumberGenerator.new()
		r.seed = 27
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in (1 if uno else 22):
			var c := Vector3.ZERO if uno else Vector3.RIGHT.rotated(Vector3.UP, r.randf() * TAU) * r.randf_range(0.02, 0.32)
			var a := r.randf() * TAU
			st.set_normal(Vector3(r.randf_range(-0.3, 0.3), 1, r.randf_range(-0.3, 0.3)).normalized())
			for j in 3:
				st.add_vertex(c + Vector3.RIGHT.rotated(Vector3.UP, a - j * 2.1 + r.randf_range(-0.4, 0.4)) * r.randf_range(0.012, 0.038) + Vector3(0, r.randf() * 0.01, 0))
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(0.9, 0.88, 0.82) if loza else Color(0.62, 0.78, 0.72, 0.6)
		m.roughness = 0.12
		m.metallic_specular = 0.9
		if not loza:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		st.set_material(m)
		_anicos[k] = st.commit()
	return _anicos[k]


func malla_llama() -> Mesh:
	if _llama == null:
		var t := TorusMesh.new()
		t.inner_radius = 0.035
		t.outer_radius = 0.06
		t.rings = 14
		t.ring_segments = 5
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(0.25, 0.5, 1.0)
		t.material = m
		_llama = t
	return _llama


func malla_balde() -> Mesh:
	return ModelosMuebles.dar("balde")["malla"]


func malla_gota() -> Mesh:
	if _gota == null:
		var b := BoxMesh.new()
		b.size = Vector3(0.008, 0.045, 0.008)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.72, 0.8, 0.82, 0.6)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.1
		b.material = m
		_gota = b
	return _gota


# ---------------------------------------------------------------- lo que hacen al usarlos

## ¿Hay un enchufe con corriente en esta casa?
func hay_corriente(pos: Vector3) -> bool:
	for e in get_tree().get_nodes_in_group("enchufes"):
		if e.global_position.distance_to(pos) < ALCANCE_ENCHUFE and e.con_corriente():
			return true
	return false


func puede_beber(v: Node3D) -> bool:
	return v.id != "ducha" and bebidos.get(v.clave(), -1) != mundo.reloj.dia


func beber(v: Node3D) -> void:
	if not puede_beber(v):
		return
	bebidos[v.clave()] = mundo.reloj.dia
	mundo.supervivencia.sumar("sed", 10.0)
	mundo.mostrar_mensaje(MueblesTextos.al_azar(MueblesTextos.AGUA), 2.5)


func soda(v: Node3D) -> void:
	var moneda: String = mundo.OBJETOS["moneda"]["nombre"]
	if mundo.mochila.cantidad(moneda) < 1:
		sonar("tecla_1", v.global_position, 0.6)
		mundo.mostrar_mensaje("INSERT 1 KOPECK. The machine does not give credit. You don't have a kopeck.", 3.0)
		return
	mundo.mochila.quitar(moneda, 1)
	sonar("moneda", v.global_position, 0.8)
	var pos := v.global_position
	get_tree().create_timer(0.7).timeout.connect(func():
		sonar("soda", pos, 0.9)
		mundo.supervivencia.sumar("sed", 12.0)
		mundo.mostrar_mensaje(MueblesTextos.al_azar(MueblesTextos.SODA), 3.0))


func leer(nota: Array) -> void:
	var l := CanvasLayer.new()
	l.set_script(Lectura)
	l.mundo = mundo
	l.nota = nota
	mundo.add_child(l)


func enderezar(cosa: Node3D) -> void:
	if cosa == null or not cosa is RigidBody3D:
		return
	var s := cosa as RigidBody3D
	s.freeze = true
	var giro := s.global_rotation.y
	var q := PhysicsRayQueryParameters3D.create(s.global_position + Vector3.UP * 0.5, s.global_position - Vector3.UP * 1.5, 1 | 32)
	q.exclude = [s.get_rid(), mundo.jugador.get_rid()]
	var suelo := get_world_3d().direct_space_state.intersect_ray(q)
	var meta := Transform3D(Basis(Vector3.UP, giro), Vector3(s.global_position.x, suelo["position"].y if suelo else mundo.jugador.global_position.y, s.global_position.z))
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "global_transform", meta, 0.3)
	sonar_golpe(s.material, meta.origin, 0.6)
	movidos[s.clave()] = a_lista(meta)


# ---------------------------------------------------------------- sentarse

func sentar(v: Node3D) -> void:
	var j: Node3D = mundo.jugador
	if sentado_en or j.muerto or not j.puede_moverse:
		return
	var m: Array = MueblesMedidas.M[v.id]
	var local := Vector3(m[1].x + m[2].x / 2.0, MueblesSuperficies.ASIENTO.get(v.id, 0.45), m[1].z + m[2].z / 2.0)
	var giro := PI  # las personas miran hacia -Z y las sillas hacia +Z
	if v.id == "pupitre":
		giro = 0.0
	if m[2].x > 1.0:  # en los sofás, el sitio que tengas delante
		var x: float = v.to_local(j.global_position).x
		local.x = clampf(x, m[1].x + 0.4, m[1].x + m[2].x - 0.4)
	var frente := Vector3(0, 0, -1 if giro == 0.0 else 1)
	if m[2].z > 0.55:  # un sofá tiene respaldo gordo: te sientas más adelante
		local += frente * (m[2].z * 0.12)
	var base := (v.global_transform * Transform3D(Basis(Vector3.UP, giro), local + Vector3(0, 0.1, 0))).orthonormalized()
	if v.cuerpo is RigidBody3D:
		v.cuerpo.freeze = true
	sentar_en(v, base)
	if v.id.begins_with("sofa") or v.id.begins_with("sillon"):
		sonar("resorte", v.global_position, 0.5)
	else:
		sonar_golpe("madera", v.global_position, 0.3, 0.9)
	if randf() < 0.5:
		mundo.mostrar_mensaje(MueblesTextos.al_azar(MueblesTextos.SENTARSE), 3.0)


## Sienta al jugador en cualquier sitio (también el banco de la parada, scripts/3d/campana/). base: la cadera, mirando a -Z.
func sentar_en(v: Node3D, base: Transform3D) -> void:
	var j: Node3D = mundo.jugador
	_sentado = {"antes": j.global_position, "base": base, "capa": j.collision_layer, "t": 0.0, "vida": mundo.supervivencia.salud}
	sentado_en = v
	j.puede_moverse = false
	j.set_physics_process(false)
	j.collision_layer = 0
	j.velocity = Vector3.ZERO
	j.global_position = Vector3(base.origin.x, _sentado["antes"].y, base.origin.z)
	var z := base.basis.z
	j.mirando = atan2(z.x, z.z)


func levantarse() -> void:
	if sentado_en == null:
		return
	var j: Node3D = mundo.jugador
	sentado_en = null
	PoseSentado.soltar(j.modelo, PoseSentado.piezas_de(j))
	j.collision_layer = _sentado["capa"]
	j.global_position = _sentado["antes"]
	j.set_physics_process(true)
	if not j.muerto:
		j.puede_moverse = true
		sonar_golpe("madera", j.global_position, 0.2, 1.1)
	_sentado = {}


func _seguir_sentado(delta: float) -> void:
	var j: Node3D = mundo.jugador
	_sentado["t"] += delta
	var vida: float = mundo.supervivencia.salud
	var quiere := Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo").length() > 0.4 or Input.is_action_just_pressed("rodar")
	if not is_instance_valid(sentado_en) or j.muerto or vida < _sentado["vida"] - 1.5 or (_sentado["t"] > 0.4 and quiere):
		if not is_instance_valid(sentado_en):
			sentado_en = self
		levantarse()
		return
	_sentado["vida"] = vida
	mundo.supervivencia.sumar("energia", delta * 0.12)
	var rig: Dictionary = PoseSentado.piezas_de(j)
	var modelo: Node3D = j.modelo
	var cadera: Node3D = rig["cadera"]
	var base: Transform3D = _sentado["base"]
	modelo.global_transform = Transform3D(base.basis, base.origin - base.basis.y * cadera.position.y)
	cadera.position.x = 0.0
	cadera.position.z = 0.0
	modelo.global_position += base.origin - cadera.global_position
	var k := 1.0 - exp(-12.0 * delta)
	PoseSentado._girar(rig["tronco"], Vector3(0.06 + sin(_sentado["t"] * 1.6) * 0.012, 0, 0), k)
	PoseSentado._girar(rig["cabeza"], Vector3(-0.05, sin(_sentado["t"] * 0.35) * 0.3, 0), k)
	var pierna: float = rig["pantorrilla"] if rig["pantorrilla"] != null else 0.42
	var alto := base.origin.y - float(_sentado["antes"].y)
	for s in [-1.0, 1.0]:
		var suf := "izq" if s < 0.0 else "der"
		var pie := base * Vector3(s * 0.11, -minf(alto, 0.8) + 0.06, -0.5)
		PoseSentado.ik(rig["muslo_" + suf], rig["rodilla_" + suf], Vector3(0, -pierna, -0.04), pie, Vector3(s * 0.3, 0.35, -1.0), -1.0, k)
	for s in [-1.0, 1.0]:
		var suf := "izq" if s < 0.0 else "der"
		var m := Vector3(0.0, -0.245, -0.01)
		if rig.get("mano_der") != null:
			m = (rig["mano_der"] as Node3D).position
		m.x *= s
		var rodilla: Node3D = rig["rodilla_" + suf]
		PoseSentado.ik(rig["hombro_" + suf], rig["codo_" + suf], m, rodilla.global_position + base.basis.y * 0.1 + base.basis.z * 0.1, Vector3(s, -0.4, 0.5), 1.0, k)


func pistas() -> Array:
	return [{"accion": "@mover", "texto": "Stand up"}] if sentado_en else []


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	_llevar_hilos()
	if mundo == null or mundo.get("jugador") == null:
		return
	var j: Node3D = mundo.jugador
	if sentado_en:
		_seguir_sentado(delta)
	var n := habitaciones.size()
	if n > 0:
		for i in mini(ceili(n / 10.0), 40):
			_turno = (_turno + 1) % n
			var h := habitaciones[_turno]
			if is_instance_valid(h) and h.is_inside_tree():
				var d := h.to_global(h.centro) - j.global_position
				d.y *= 1.5
				h.mirar(d.length())
	# Golpe con la pala o el puño: lo que haya delante sale volando
	if j.tiempo_golpe > 0.0 and _golpe_antes <= 0.0:
		_golpear(j)
	_golpe_antes = j.tiempo_golpe
	_espera_empujon -= delta
	if _espera_empujon <= 0.0:
		_espera_empujon = 0.15
		_empujones(j)
	_espera_techo -= delta
	if _espera_techo <= 0.0:
		_espera_techo = 2.0
		_luces_de_techo(j)


func _golpear(j: Node3D) -> void:
	var delante := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	for s in _sueltos_cerca():
		var v: Vector3 = s.global_position - j.global_position
		if absf(v.y) < 1.7 and Vector2(v.x, v.z).length() < 1.35 and (Vector3(v.x, 0, v.z).normalized().dot(delante) > 0.45 or Vector2(v.x, v.z).length() < 0.3):
			if s.vidrio:
				s.romper()
			else:
				s.empujar((delante + Vector3(0, 0.45, 0)) * clampf(7.0 / sqrt(s.mass), 1.0, 5.0), s.global_position + Vector3(0, 0.15, 0))


# Los infectados no esquivan las sillas: se las llevan por delante.
func _empujones(j: Node3D) -> void:
	var lista := _sueltos_cerca()
	if lista.is_empty():
		return
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.global_position.distance_squared_to(j.global_position) > 250.0 or not e is CharacterBody3D:
			continue
		var v: Vector3 = e.velocity
		if v.length() < 0.4:
			v = -e.global_basis.z * 0.8 if e.get("persiguiendo") else Vector3.ZERO
		if v.length() < 0.4:
			continue
		for s in lista:
			var d: Vector3 = s.global_position - e.global_position
			if absf(d.y) < 1.0 and Vector2(d.x, d.z).length() < 0.75 and s != (sentado_en.cuerpo if sentado_en and sentado_en != self else null):
				s.empujar((v.normalized() * 0.6 + d.normalized() * 0.6 + Vector3.UP * 0.4) * clampf(v.length(), 0.8, 2.5), s.global_position + Vector3(0, 0.3, 0))


func _sueltos_cerca() -> Array:
	var r := []
	for s in get_tree().get_nodes_in_group("sueltos_mueble"):
		if not s.is_queued_for_deletion():
			r.append(s)
	return r


func _luces_de_techo(j: Node3D) -> void:
	var hora: float = mundo.reloj.hora()
	var de_noche := hora > 18.5 or hora < 7.5
	for h in habitaciones:
		if is_instance_valid(h) and h.lampara and is_instance_valid(h.lampara):
			var si: bool = de_noche and h.lampara.global_position.distance_to(j.global_position) < 25.0 and hay_corriente(h.lampara.global_position)
			if si != h.lampara.encendido:
				h.lampara.encender(si)


# ---------------------------------------------------------------- objetos de la mochila

func usar_objeto(tipo: String, _datos: Dictionary) -> bool:
	var aqui: Vector3 = mundo.jugador.global_position + Vector3(0, 1.0, 0)
	if tipo == "racion" and mundo.modulo("tiendas") and mundo.modulo("tiendas").mostrar_talon():
		return true  # con infectados cerca, se ponen a la cola detrás de ti
	match tipo:
		"formulario", "periodico", "manual", "racion", "carnet":
			sonar_golpe("papel", aqui, 0.6)
			leer(MueblesTextos.nota({"periodico": "diario", "manual": "libro_manual"}.get(tipo, tipo), randi()))
			return false
		"sello":
			sonar("sello", aqui, 0.9)
			mundo.mostrar_mensaje(MueblesTextos.al_azar(MueblesTextos.SELLO), 2.5)
			return false
		"jabon":
			sonar("canilla", aqui, 0.4, 1.3)
			mundo.supervivencia.sumar("radiacion", -6.0)
			mundo.mostrar_mensaje(MueblesTextos.USAR["jabon"], 3.0)
			return true
		"fosforos":
			sonar("gas", aqui, 0.5, 1.6)
			_cerilla()
			mundo.mostrar_mensaje(MueblesTextos.USAR["fosforos"], 2.5)
			return true
		"medalla", "insignia":
			sonar("moneda", aqui, 0.6)
			mundo.mostrar_mensaje(MueblesTextos.USAR[tipo], 3.0)
			return false
		"despertador":
			sonar("tecla_1", aqui, 0.6)
			mundo.mostrar_mensaje("You leave it on the ground. Four seconds. Walk away.", 3.0)
			var c := crear("despertador", mundo, Transform3D(Basis(), mundo.jugador.global_position + Vector3(-sin(mundo.jugador.mirando), 0.05, -cos(mundo.jugador.mirando)) * Vector3(0.6, 1, 0.6)))
			for k in 3:
				get_tree().create_timer(4.0 + k * 3.0).timeout.connect(func():
					if is_instance_valid(c):
						sonar("despertador", c.global_position, 1.0)
						mundo.energia_mundo.ruido(c.global_position, 32.0)
						if c is RigidBody3D:
							c.empujar(Vector3(randf_range(-0.6, 0.6), 1.4, randf_range(-0.6, 0.6))))
			return true
	return false


func _cerilla() -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.3)
	l.light_energy = 2.0
	l.omni_range = 5.0
	mundo.jugador.add_child(l)
	l.position = Vector3(0.25, 1.2, -0.4)
	var t := l.create_tween()
	for i in 24:
		t.tween_property(l, "light_energy", randf_range(1.2, 2.2), 0.25)
	t.tween_property(l, "light_energy", 0.0, 0.4)
	t.tween_callback(l.queue_free)


# ---------------------------------------------------------------- guardar

func guardar() -> Dictionary:
	return {"registrados": registrados.keys(), "rotos": rotos.keys(), "movidos": movidos.duplicate(), "bebidos": bebidos.duplicate()}


func cargar(d: Dictionary) -> void:
	for k in d.get("registrados", []):
		registrados[k] = true
	for k in d.get("rotos", []):
		rotos[k] = true
	for k in d.get("movidos", {}):
		movidos[k] = d["movidos"][k]
	for k in d.get("bebidos", {}):
		bebidos[k] = int(d["bebidos"][k])
	for h in habitaciones.duplicate():  # lo que ya se había puesto, de nuevo
		h.vaciar()
	for v in get_tree().get_nodes_in_group("vivos_mueble"):
		if v.guarda and not v.registrado and registrados.has(v.clave()):
			v.marcar_registrado()


## Otro jugador ha registrado un mueble (red.gd).
func registrado_por_otro(clave: String) -> void:
	registrados[clave] = true

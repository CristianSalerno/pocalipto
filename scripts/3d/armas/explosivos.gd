extends Node3D
## Lo que revienta antes de llegar a ser un problema de otro (DT-03): el cohete del lanzamisiles, la dinamita, la
## granada y la carga que se pega a la pared. Aquí solo vuelan, rebotan, chispean y esperan; el estallido y lo que
## rompe es cosa de modulos/destruccion.gd.
## Todo se crea al cargar y se reutiliza. En compañía cada máquina los ve volar, y dónde revientan lo dice el anfitrión.
const ModeloArma := preload("res://scripts/3d/armas/modelo_arma.gd")
const EfectosVehiculo := preload("res://scripts/3d/vehiculos/efectos_vehiculo.gd")
const Armas := preload("res://datos/armas.gd")
const EfectosFisica := preload("res://scripts/3d/efectos_fisica.gd")

const CUANTOS := {"cohete": 3, "dinamita": 4, "granada": 4, "carga": 3}
const GRAVEDAD := 14.0
const RADIO := {"dinamita": 0.045, "granada": 0.05, "carga": 0.1}
# El cohete sale despacio y agarra velocidad: se lo ve ir
const COHETE_SALE := 24.0
const COHETE_TOPE := 62.0
const COHETE_ACELERA := 75.0
const COHETE_VIVE := 4.5
const CONTAGIO := 3.4    # un estallido a menos de esto hace saltar a los otros explosivos

var mundo: Node3D
var _todos := []


func preparar(p_mundo: Node3D) -> void:
	mundo = p_mundo
	EfectosVehiculo._materiales()
	for clave: String in CUANTOS:
		for i in CUANTOS[clave]:
			_todos.append(_crear(clave))
	var efectos = mundo.disparos.efectos
	for s in ["granada_rebota", "granada_anilla", "carga_pip"]:
		efectos._cargar(s)


func _crear(clave: String) -> Dictionary:
	var n: Node3D = ModeloArma.crear(clave)
	n.visible = false
	add_child(n)
	for sobra in ["palanca", "anilla"]:  # ya se la sacaron
		var p := n.find_child(sobra, true, false) as Node3D
		if p:
			p.visible = false
	var v := {"clave": clave, "nodo": n, "vuela": false, "particulas": [], "luz": null, "sonido": null}
	var luz := OmniLight3D.new()
	luz.shadow_enabled = false
	luz.visible = false
	if clave == "cohete":
		var cola := n.find_child("escape", true, false) as Node3D
		var fuego := EfectosVehiculo._emisor(EfectosVehiculo._malla_fuego, 22, 0.14, Vector3(0.02, 0.02, 0.02), 1.0, 4.0)
		fuego.scale_amount_min = 0.14
		fuego.scale_amount_max = 0.34
		fuego.direction = Vector3.BACK
		fuego.gravity = Vector3.ZERO
		fuego.color_ramp = EfectosVehiculo._rampa([Color(1, 0.95, 0.75, 1.0), Color(1, 0.7, 0.28, 0.95), Color(0.9, 0.25, 0.05, 0.0)])
		# la estela: se queda en el aire y se abre, para poder seguir con la vista de dónde vino
		var humo := EfectosVehiculo._emisor(EfectosVehiculo._malla_humo, 120, 1.7, Vector3(0.05, 0.05, 0.05), 0.1, 0.7)
		humo.spread = 180.0
		humo.gravity = Vector3(0.15, 0.25, 0.05)
		humo.scale_amount_min = 0.35
		humo.scale_amount_max = 0.8
		humo.color_ramp = EfectosVehiculo._rampa([Color(0.78, 0.76, 0.72, 0.0), Color(0.72, 0.7, 0.67, 0.5), Color(0.6, 0.59, 0.57, 0.0)])
		for p in [fuego, humo]:
			p.local_coords = false
			p.emitting = false
			(cola if cola else n).add_child(p)
			v["particulas"].append(p)
		humo.visibility_range_end = 220.0
		luz.light_color = Color(1.0, 0.62, 0.28)
		luz.omni_range = 9.0
		luz.light_energy = 3.0
		luz.position.z = 0.5
		v["sonido"] = EfectosFisica.crear_bucle(n, "cohete_vuela", 90.0)
	elif clave == "dinamita" or clave == "carga":
		var llama := n.find_child("llama", true, false) as Node3D
		if clave == "dinamita":
			var chispas := EfectosVehiculo._emisor(EfectosVehiculo._malla_fuego, 16, 0.22, Vector3(0.004, 0.004, 0.004), 0.5, 1.7)
			chispas.spread = 80.0
			chispas.scale_amount_min = 0.02
			chispas.scale_amount_max = 0.07
			chispas.gravity = Vector3(0, -5, 0)
			chispas.local_coords = false
			chispas.emitting = false
			chispas.color_ramp = EfectosVehiculo._rampa([Color(1, 0.98, 0.8, 1.0), Color(1, 0.75, 0.3, 1.0), Color(1, 0.3, 0.05, 0.0)])
			(llama if llama else n).add_child(chispas)
			v["particulas"].append(chispas)
			v["sonido"] = EfectosFisica.crear_bucle(n, "mecha", 26.0)
			luz.light_color = Color(1.0, 0.7, 0.35)
		else:
			luz.light_color = Color(1.0, 0.12, 0.06)
		luz.omni_range = 2.6
		luz.light_energy = 1.4
		if llama:
			luz.position = n.to_local(llama.global_position) if n.is_inside_tree() else llama.position
	n.add_child(luz)
	v["luz"] = luz
	return v


## El fuego y el humo usan los materiales compartidos de los vehículos, que ya se precalientan solos.
func _libre(clave: String) -> Dictionary:
	var viejo := {}
	for v in _todos:
		if v["clave"] != clave:
			continue
		if not v["vuela"]:
			return v
		if viejo.is_empty() or v["edad"] > viejo["edad"]:
			viejo = v
	_reventar(viejo)  # hay demasiados: el más viejo salta ya
	return viejo


## Tira uno. En compañía, "de" es el muñeco de quien lo tiró (null = yo).
func tirar(clave: String, desde: Vector3, velocidad: Vector3, de: Node3D = null) -> void:
	var destruccion: Node = mundo.modulo("destruccion")
	if not destruccion.exploto.is_connected(_contagiar):
		destruccion.exploto.connect(_contagiar)
	var v := _libre(clave)
	var d: Dictionary = Armas.TIRAR.get(clave, {})
	v["vuela"] = true
	v["pos"] = desde
	v["vel"] = velocidad
	v["edad"] = 0.0
	v["mecha"] = float(d.get("mecha", COHETE_VIVE))
	v["clase"] = String(d.get("clase", "cohete"))
	v["rebota"] = float(d.get("rebota", 0.0))
	v["pega"] = bool(d.get("pega", false))
	v["pegado"] = null
	v["quieto"] = false
	v["pip"] = 0.0
	v["de"] = de
	v["giro"] = Vector3(randf_range(-9, -5), randf_range(-3, 3), randf_range(-3, 3))
	var n: Node3D = v["nodo"]
	n.global_position = desde
	n.visible = true
	if clave == "cohete":
		n.global_basis = _hacia(velocidad.normalized())
	for p: CPUParticles3D in v["particulas"]:
		p.restart()
		p.emitting = true
	(v["luz"] as Light3D).visible = clave != "granada"
	var s: AudioStreamPlayer3D = v["sonido"]
	if s:
		s.volume_db = 2.0 if clave == "cohete" else -4.0
		s.play()
	if clave == "granada":
		mundo.disparos.efectos.sonar("granada_anilla", desde, -4.0)


## El cohete, desde la punta del lanzador. Si la punta ya está metida en una pared, sale desde la pared.
func lanzar(boca: Vector3, dir: Vector3, de: Node3D = null) -> void:
	var quien: Node3D = de if de else mundo.jugador
	var pecho := quien.global_position + Vector3(0, 1.4, 0)
	var q := PhysicsRayQueryParameters3D.create(pecho, boca, 1, [quien.get_rid()] if quien is CollisionObject3D else [])
	var x := get_world_3d().direct_space_state.intersect_ray(q)
	tirar("cohete", boca if x.is_empty() else x["position"] - (boca - pecho).normalized() * 0.1, dir * COHETE_SALE, de)
	# el rebufo: lo que sale por atrás del tubo
	if mundo.efectos:
		mundo.efectos.polvo(boca - dir * 1.35, 1.6, Color(0.62, 0.6, 0.56))


func _hacia(dir: Vector3) -> Basis:
	return Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)


func _physics_process(delta: float) -> void:
	for v in _todos:
		if v["vuela"]:
			if v["clave"] == "cohete":
				_cohete(v, delta)
			else:
				_tirado(v, delta)


func _excluidos(v: Dictionary) -> Array[RID]:
	var quien = v["de"]
	var q: Object = quien if is_instance_valid(quien) else mundo.jugador
	var fuera: Array[RID] = []
	if q is CollisionObject3D:
		fuera.append((q as CollisionObject3D).get_rid())
	return fuera


## Lo primero que se cruza entre dos puntos. Los vidrios se rompen y siguen de largo.
func _choca(v: Dictionary, antes: Vector3, ahora: Vector3) -> Dictionary:
	var fuera := _excluidos(v)
	for vuelta in 3:
		var x := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(antes, ahora, 1 | 16, fuera))
		if x.is_empty():
			break
		var ventana := x["collider"] as Node
		while ventana and not "cuerpo_cristal" in ventana:
			ventana = ventana.get_parent()
		if ventana and x["collider"] == ventana.cuerpo_cristal:
			if not Red.es_cliente():
				ventana.recibir_dano(80.0)
			fuera.append(x["rid"])
			continue
		return x
	if not mundo.construccion.bajo_tierra() and ahora.y < MundoVivo.altura(ahora):
		var p := Vector3(ahora.x, MundoVivo.altura(ahora), ahora.z)
		if antes.y > p.y - 0.6:  # (un sótano queda por debajo del suelo de afuera)
			return {"position": p, "normal": MundoVivo.normal(p), "collider": null}
	return {}


func _cohete(v: Dictionary, delta: float) -> void:
	v["edad"] += delta
	var dir: Vector3 = (v["vel"] as Vector3).normalized()
	var rapido := minf((v["vel"] as Vector3).length() + COHETE_ACELERA * delta, COHETE_TOPE)
	# casi derecho: cae apenas y culebrea un poquito, como todo lo que fabricó el Estado
	dir = (dir + Vector3.DOWN * 0.028 * delta + dir.cross(Vector3.UP) * sin(v["edad"] * 13.0) * 0.05 * delta).normalized()
	v["vel"] = dir * rapido
	var antes: Vector3 = v["pos"]
	var ahora: Vector3 = antes + v["vel"] * delta
	var x := _choca(v, antes, ahora)
	var donde := Vector3.INF
	if not x.is_empty():
		donde = x["position"] + x["normal"] * 0.05
	for e in mundo.arsenal.botellas._blancos():
		var c: Vector3 = e.global_position + Vector3(0, 0.95, 0)
		var p := Geometry3D.get_closest_point_to_segment(c, antes, ahora if donde == Vector3.INF else donde)
		if absf(p.y - c.y) < 1.0 and Vector2(p.x - c.x, p.z - c.z).length() < 0.55:
			donde = p
			break
	if donde == Vector3.INF and v["edad"] > COHETE_VIVE:
		donde = ahora
	v["pos"] = ahora if donde == Vector3.INF else donde
	var n: Node3D = v["nodo"]
	n.global_position = v["pos"]
	n.global_basis = _hacia(dir).rotated(dir, v["edad"] * 9.0)
	if donde != Vector3.INF:
		_reventar(v)


func _tirado(v: Dictionary, delta: float) -> void:
	v["edad"] += delta
	v["mecha"] -= delta
	var n: Node3D = v["nodo"]
	if v["clave"] == "carga":
		_reloj(v, delta)
	if v["mecha"] <= 0.0:
		v["pos"] = n.global_position
		_reventar(v)
		return
	if v["pegado"] != null:   # (en un auto se va con el auto; si la pared ya no está, se cae)
		var a = v["pegado"]
		if is_instance_valid(a) and (a as Node3D).is_inside_tree():
			n.global_transform = (a as Node3D).global_transform * v["sitio"]
			v["pos"] = n.global_position
			return
		v["pegado"] = null
		v["quieto"] = false
		v["vel"] = Vector3.ZERO
	if v["quieto"]:
		# (si le volaron el piso de abajo, cae)
		if not _choca(v, v["pos"], v["pos"] + Vector3.DOWN * 0.2).is_empty():
			return
		v["quieto"] = false
	v["vel"] += Vector3.DOWN * GRAVEDAD * delta
	var antes: Vector3 = v["pos"]
	var radio: float = RADIO[v["clave"]]
	var paso: Vector3 = v["vel"] * delta
	var x := _choca(v, antes, antes + paso + paso.normalized() * radio)
	if x.is_empty():
		v["pos"] = antes + paso
		n.rotate_object_local((v["giro"] as Vector3).normalized(), (v["giro"] as Vector3).length() * delta)
	elif v["pega"]:
		_pegar(v, x)
	else:
		_rebotar(v, x, radio)
	n.global_position = v["pos"]


func _rebotar(v: Dictionary, x: Dictionary, radio: float) -> void:
	var normal: Vector3 = x["normal"]
	var vel: Vector3 = v["vel"]
	var contra := -vel.dot(normal)
	v["pos"] = x["position"] + normal * radio
	var roza := vel + normal * contra
	v["vel"] = roza * 0.62 + normal * contra * float(v["rebota"])
	v["giro"] = roza.cross(normal) * -6.0 + Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2))
	if contra > 1.4:
		mundo.disparos.efectos.sonar("granada_rebota", v["pos"], clampf(-16.0 + contra * 2.0, -16.0, 0.0), randf_range(0.9, 1.1) * (1.0 if v["clave"] == "granada" else 0.72))
	if (v["vel"] as Vector3).length() < 0.9 and normal.y > 0.6:
		v["quieto"] = true
		v["vel"] = Vector3.ZERO


## La carga queda con la espalda contra lo que tocó.
func _pegar(v: Dictionary, x: Dictionary) -> void:
	var normal: Vector3 = x["normal"]
	var n: Node3D = v["nodo"]
	# el frente del modelo mira a +X y cuelga por debajo de la mano (-Y)
	var arriba := Vector3.UP if absf(normal.y) < 0.8 else Vector3.FORWARD
	var lado := normal.cross(arriba).normalized()
	arriba = lado.cross(normal).normalized()
	var base := Basis(normal, arriba, lado)
	n.global_basis = base
	v["pos"] = x["position"] + normal * 0.07 + arriba * 0.155
	n.global_position = v["pos"]
	v["vel"] = Vector3.ZERO
	mundo.disparos.efectos.sonar("granada_rebota", x["position"], -3.0, 0.55)
	var a := x["collider"] as Node3D
	if a:
		v["pegado"] = a
		v["sitio"] = a.global_transform.affine_inverse() * n.global_transform
	else:
		v["quieto"] = true


## Pita cada vez más seguido.
func _reloj(v: Dictionary, delta: float) -> void:
	v["pip"] -= delta
	var luz: Light3D = v["luz"]
	luz.light_energy = move_toward(luz.light_energy, 0.15, delta * 14.0)
	if v["pip"] <= 0.0:
		v["pip"] = clampf(float(v["mecha"]) * 0.17, 0.07, 0.9)
		luz.light_energy = 2.6
		mundo.disparos.efectos.sonar("carga_pip", (v["nodo"] as Node3D).global_position, -3.0, 1.0 if v["mecha"] > 1.2 else 1.25)


func _guardar(v: Dictionary) -> void:
	v["vuela"] = false
	v["pegado"] = null
	(v["nodo"] as Node3D).visible = false
	(v["luz"] as Light3D).visible = false
	for p: CPUParticles3D in v["particulas"]:
		p.emitting = false
	if v["sonido"]:
		(v["sonido"] as AudioStreamPlayer3D).stop()


## En compañía solo el anfitrión hace estallar: a los demás les llega por la red, en el mismo sitio para todos.
func _reventar(v: Dictionary) -> void:
	var donde: Vector3 = v["pos"]
	_guardar(v)
	if Red.es_cliente():
		return
	mundo.modulo("destruccion").explotar(donde, v["clase"])


func _contagiar(punto: Vector3, _clase: String) -> void:
	for v in _todos:
		if v["vuela"] and v["clave"] != "cohete" and (v["pos"] as Vector3).distance_to(punto) < CONTAGIO:
			v["mecha"] = minf(v["mecha"], randf_range(0.08, 0.3))


## Se vacía al salir o al cargar otra partida.
func limpiar() -> void:
	for v in _todos:
		if v["vuela"]:
			_guardar(v)

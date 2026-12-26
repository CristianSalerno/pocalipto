## Botellas incendiarias (MS-07): vuelan en arco, se rompen contra lo primero que tocan y dejan un charco de
## fuego que quema a todos (también a ti), prende barriles y se apaga antes si llueve.
## Los charcos, las llamas sobre infectados y las botellas en vuelo se crean al cargar y se reutilizan.
extends Node3D

const ModeloArma := preload("res://scripts/3d/armas/modelo_arma.gd")
const CHARCOS := 4
const ANTORCHAS := 5
const GRAVEDAD := 14.0
const CADA := 0.4            # segundos entre quemadura y quemadura
const SIGUE := 2.6           # lo que siguen ardiendo al salir del charco

var mundo: Node3D
var _vuelos: Array[Dictionary] = []
var _charcos: Array[Dictionary] = []
var _antorchas: Array[Dictionary] = []
var _d: Dictionary = Armas.TIRAR["botella"]


func _ready() -> void:
	name = "BotellasFuego"
	EfectosVehiculo._materiales()
	for i in 3:
		var b := ModeloArma.crear("botella")
		b.visible = false
		add_child(b)
		var llama := _llama(10, 0.4, Vector3(0.02, 0.02, 0.02), 0.12, 0.25)
		llama.position.y = 0.16
		b.add_child(llama)
		_vuelos.append({"nodo": b, "vuela": false, "llama": llama})
	var mancha := _material_mancha()
	for i in CHARCOS:
		var c := Node3D.new()
		c.visible = false
		add_child(c)
		var fuegos: Array = [_llama(44, 0.8, Vector3(1.5, 0.05, 1.5), 0.45, 1.0), _llama(16, 0.95, Vector3(0.6, 0.05, 0.6), 0.9, 1.7)]
		var humo := EfectosVehiculo._emisor(EfectosVehiculo._malla_humo, 14, 2.4, Vector3(0.8, 0.1, 0.8), 1.0, 1.9)
		humo.color_ramp = EfectosVehiculo._rampa([Color(0.05, 0.05, 0.055, 0.0), Color(0.05, 0.05, 0.055, 0.55), Color(0.05, 0.05, 0.055, 0.0)])
		humo.position.y = 1.0
		humo.emitting = false
		fuegos.append(humo)
		for f in fuegos:
			c.add_child(f)
		var luz := OmniLight3D.new()
		luz.light_color = Color(1.0, 0.5, 0.18)
		luz.omni_range = 10.0
		luz.shadow_enabled = false
		luz.position.y = 0.9
		c.add_child(luz)
		var m := MeshInstance3D.new()
		var plano := PlaneMesh.new()
		plano.size = Vector2.ONE * float(_d["radio"]) * 2.0
		m.mesh = plano
		m.material_override = mancha
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position.y = 0.03
		c.add_child(m)
		_charcos.append({"nodo": c, "queda": 0.0, "toca": 0.0, "fuegos": fuegos, "luz": luz, "mancha": m})
	for i in ANTORCHAS:
		var f := _llama(14, 0.6, Vector3(0.18, 0.5, 0.18), 0.3, 0.6)
		add_child(f)
		_antorchas.append({"nodo": f, "quien": null, "queda": 0.0, "toca": 0.0})


func _llama(cuantas: int, dura: float, caja: Vector3, chica: float, grande: float) -> CPUParticles3D:
	var f := EfectosVehiculo._emisor(EfectosVehiculo._malla_fuego, cuantas, dura, caja, 0.9, 2.0)
	f.scale_amount_min = chica
	f.scale_amount_max = grande
	f.color_ramp = EfectosVehiculo._rampa([Color(1, 0.9, 0.6, 0.0), Color(1, 0.72, 0.32, 0.95), Color(0.9, 0.2, 0.05, 0.0)])
	f.emitting = false
	f.local_coords = false
	return f


static func _material_mancha() -> StandardMaterial3D:
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.018, 0.015, 0.9))
	g.add_point(0.55, Color(0.03, 0.025, 0.02, 0.7))
	g.set_color(g.get_point_count() - 1, Color(0.03, 0.025, 0.02, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.98, 0.5)
	t.width = 128
	t.height = 128
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.95
	return m


## Tira una botella desde un punto con una velocidad. En compañía, "de" es el muñeco de quien la tiró (null = yo).
func tirar(desde: Vector3, velocidad: Vector3, de: Node3D = null) -> void:
	for v in _vuelos:
		if v["vuela"]:
			continue
		v["vuela"] = true
		v["pos"] = desde
		v["vel"] = velocidad
		v["edad"] = 0.0
		v["de"] = de
		var n: Node3D = v["nodo"]
		n.global_position = desde
		n.visible = true
		(v["llama"] as CPUParticles3D).emitting = true
		return


func _physics_process(delta: float) -> void:
	for v in _vuelos:
		if v["vuela"]:
			_volar(v, delta)
	for c in _charcos:
		if c["queda"] > 0.0:
			_arder(c, delta)
	for a in _antorchas:
		if a["queda"] > 0.0:
			_antorcha(a, delta)


func _volar(v: Dictionary, delta: float) -> void:
	var antes: Vector3 = v["pos"]
	v["vel"] += Vector3.DOWN * GRAVEDAD * delta
	v["edad"] += delta
	var ahora: Vector3 = antes + v["vel"] * delta
	var quien = v.get("de")
	var fuera: Array[RID] = [(quien if is_instance_valid(quien) else mundo.jugador).get_rid()]
	var toca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(antes, ahora, 1 | 16, fuera))
	var donde := Vector3.INF
	if not toca.is_empty():
		donde = toca["position"] + toca["normal"] * 0.08
	elif not mundo.construccion.bajo_tierra() and ahora.y < MundoVivo.altura(ahora):
		donde = Vector3(ahora.x, MundoVivo.altura(ahora), ahora.z)
	else:
		for e in _blancos():
			var d: Vector3 = ahora - (e.global_position + Vector3(0, 0.95, 0))
			if absf(d.y) < 1.0 and Vector2(d.x, d.z).length() < 0.5:
				donde = ahora
				break
	if donde == Vector3.INF and v["edad"] > 5.0:
		donde = ahora
	v["pos"] = ahora
	var n: Node3D = v["nodo"]
	n.global_position = ahora
	n.rotate_object_local(Vector3.RIGHT, -11.0 * delta)
	if donde != Vector3.INF:
		v["vuela"] = false
		n.visible = false
		(v["llama"] as CPUParticles3D).emitting = false
		if not Red.es_cliente():   # en compañía, dónde se rompe lo dice el anfitrión
			romper(donde)
			Red.extra.botella_rota(donde)


## Se rompe aquí: cristales, llamarada y charco de fuego.
func romper(donde: Vector3) -> void:
	var nafta: Node = mundo.modulo("nafta")
	if nafta and Red.es_cliente() and nafta.gastar(donde):
		nafta.sonar(donde)  # el anfitrión avisa que se prendió un charco, no que se rompió una botella
		return
	incendiar(donde)
	var efectos = mundo.disparos.efectos
	efectos.sonar("vidrio_roto_%d" % randi_range(1, 3), donde, 0.0, randf_range(0.95, 1.1))
	efectos.sonar("botella_incendio", donde, 2.0, randf_range(0.95, 1.05))
	mundo.energia_mundo.ruido(donde, float(_d["ruido"]))


## Pone llamas en el piso (sin sonido): las de una botella o las de un charco de nafta.
func incendiar(donde: Vector3) -> void:
	var piso := donde
	var rayo := PhysicsRayQueryParameters3D.create(donde + Vector3.UP * 0.1, donde + Vector3.DOWN * 6.0, 1)
	var toca := get_world_3d().direct_space_state.intersect_ray(rayo)
	if not toca.is_empty():
		piso = toca["position"]
	if not mundo.construccion.bajo_tierra():
		piso.y = maxf(piso.y, MundoVivo.altura(piso))
	var c: Dictionary = _charcos[0]
	for otro in _charcos:
		if otro["queda"] < c["queda"]:
			c = otro
	c["queda"] = float(_d["dura"])
	c["toca"] = 0.0
	var n: Node3D = c["nodo"]
	n.global_position = piso
	n.visible = true
	for f in c["fuegos"]:
		f.emitting = true
	(c["mancha"] as MeshInstance3D).visible = true


func _blancos() -> Array:
	return get_tree().get_nodes_in_group("enemigos") + get_tree().get_nodes_in_group("rivales") + get_tree().get_nodes_in_group("animales")


func _arder(c: Dictionary, delta: float) -> void:
	var llueve := 0.0
	if mundo.clima and not mundo.construccion.bajo_tierra():
		llueve = clampf(float(mundo.clima.valor("lluvia")), 0.0, 1.0)
	c["queda"] -= delta * (1.0 + llueve * 1.5)
	var queda: float = c["queda"]
	var fuerza := clampf(queda / 2.0, 0.0, 1.0)
	(c["luz"] as OmniLight3D).light_energy = 3.0 * fuerza * randf_range(0.85, 1.1)
	if queda <= 1.0:
		for f in c["fuegos"]:
			f.emitting = false
	if queda <= 0.0:
		(c["nodo"] as Node3D).visible = false
		return
	c["toca"] -= delta
	if c["toca"] > 0.0 or queda <= 1.0:
		return
	c["toca"] = CADA
	var pos: Vector3 = (c["nodo"] as Node3D).global_position
	var radio: float = _d["radio"]
	var dano: float = float(_d["dano"]) * CADA
	for e in _blancos():
		if _cerca(e.global_position, pos, radio):
			prender(e)
	if _cerca(mundo.jugador.global_position, pos, radio) and mundo.coche_actual == null:
		mundo.jugador_herido(dano * 0.5, pos, "fuego")
	if Red.es_cliente():   # el resto del daño lo cuenta el anfitrión
		return
	for v in get_tree().get_nodes_in_group("vehiculos"):
		if _cerca(v.global_position, pos, radio + 1.2):
			v.recibir_dano(dano * 0.4, pos)
	for grupo in ["construcciones", "puertas"]:
		for p in get_tree().get_nodes_in_group(grupo):
			if p is Node3D and p.has_method("recibir_dano") and _cerca(p.global_position, pos, radio):
				p.recibir_dano(dano * 0.4)
	for b in get_tree().get_nodes_in_group("barriles_nafta"):
		if not b.rota and _cerca(b.global_position, pos, radio):
			b.reventar()
	var nafta: Node = mundo.modulo("nafta")
	if nafta and queda < float(_d["dura"]) - 0.4:  # la primera pasada no: el fuego tarda en correr
		nafta.prender_cerca(pos, radio * 0.7)


func _cerca(a: Vector3, b: Vector3, radio: float) -> bool:
	return absf(a.y - b.y) < 2.0 and Vector2(a.x - b.x, a.z - b.z).length() < radio


## Un cuerpo empieza a arder (y sigue un rato aunque salga del charco).
func prender(quien: Node3D) -> void:
	var libre: Dictionary = {}
	for a in _antorchas:
		if a["queda"] > 0.0 and is_instance_valid(a["quien"]) and a["quien"] == quien:
			a["queda"] = SIGUE
			return
		if a["queda"] <= 0.0 and libre.is_empty():
			libre = a
	if libre.is_empty() and Red.es_cliente():
		return
	if libre.is_empty():
		quien.recibir_golpe(float(_d["dano"]) * CADA, quien.global_position)
		return
	libre["quien"] = quien
	libre["queda"] = SIGUE
	libre["toca"] = 0.0
	(libre["nodo"] as CPUParticles3D).emitting = true


func _antorcha(a: Dictionary, delta: float) -> void:
	a["queda"] -= delta
	var f: CPUParticles3D = a["nodo"]
	if not is_instance_valid(a["quien"]) or not (a["quien"] as Node3D).is_inside_tree() or a["queda"] <= 0.0:
		a["queda"] = 0.0
		a["quien"] = null
		f.emitting = false
		return
	var quien: Node3D = a["quien"]
	f.global_position = quien.global_position + Vector3(0, 0.9, 0)
	a["toca"] -= delta
	if a["toca"] <= 0.0:
		a["toca"] = CADA
		if Red.es_cliente():
			return
		quien.recibir_golpe(float(_d["dano"]) * CADA, quien.global_position)

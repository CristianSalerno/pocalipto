extends Node3D
## GOTERAS: dentro de las casas no llueve, pero las más castigadas tienen el techo picado. Cuando llueve, en uno a
## tres sitios (siempre los mismos en cada casa) cae una gota cada tanto, salpica y va dejando un charquito; al parar
## de llover todavía gotea un rato y el charco se seca. En el techo queda la mancha de humedad.
## Qué casa gotea y dónde sale de la semilla de la casa: en una partida online todos ven las mismas.
## Solo se dibujan las de la casa en la que estás: hay MAX puestos, creados al cargar, que se mudan de casa en casa.
const MAX := 3
const ALTO_CASA := 3.0
const MANCHA := preload("res://scripts/3d/tormenta_3d.gd")

var mundo: Node3D
var _de_casa := {}  # casa -> Array de {pos (en el suelo, mundo), alto, agua 0..1}
var _casa: Variant = null
var _puestos: Array[Dictionary] = []
var _espera := 0.0
var _seco := 99.0  # segundos desde que dejó de llover
var _rayo := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	var agua := StandardMaterial3D.new()
	agua.albedo_color = Color(0.8, 0.88, 0.95, 0.9)
	agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	agua.roughness = 0.05
	agua.metallic_specular = 1.0
	var bola := SphereMesh.new()
	bola.radius = 0.022
	bola.height = 0.1
	bola.radial_segments = 8
	bola.rings = 4
	bola.material = agua
	var borron := _borron()
	var charco := StandardMaterial3D.new()
	charco.albedo_color = Color(0.05, 0.055, 0.06, 0.62)
	charco.albedo_texture = borron
	charco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	charco.roughness = 0.04
	charco.metallic_specular = 0.9
	var humedad := StandardMaterial3D.new()
	humedad.albedo_color = Color(0.2, 0.15, 0.08, 0.55)
	humedad.albedo_texture = borron
	humedad.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	humedad.roughness = 0.9
	for i in MAX:
		var aro_mat := StandardMaterial3D.new()  # (uno por puesto: cada aro se borra a su ritmo)
		aro_mat.albedo_texture = MANCHA._textura_aro()
		aro_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		aro_mat.roughness = 0.15
		aro_mat.metallic_specular = 1.0
		var p := {"gota": _pieza(bola), "aro": _pieza(_plano(0.3, aro_mat)), "mat": aro_mat,
			"charco": _pieza(_plano(1.0, charco)), "mancha": _pieza(_plano(1.1, humedad)), "g": null, "t": 0.0, "cae": -1.0, "aro_t": 1.0}
		p["mancha"].rotation.x = PI
		_puestos.append(p)
	_rayo.collision_mask = 1 | 4 | 16


func _pieza(malla: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m


func _plano(lado: float, mat: Material) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(lado, lado)
	q.orientation = PlaneMesh.FACE_Y
	q.material = mat
	return q


## Una mancha de borde irregular (el charco y la humedad del techo).
static func _borron() -> ImageTexture:
	var ruido := FastNoiseLite.new()
	ruido.seed = 7
	ruido.frequency = 0.045
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for x in 64:
		for y in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 - smoothstep(0.62, 0.78, d + ruido.get_noise_2d(x, y) * 0.35)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Los sitios donde gotea una casa. Las más arrasadas, más a menudo (una de cada tres, más o menos).
func goteras_de(casa: Node3D) -> Array:
	if _de_casa.has(casa):
		return _de_casa[casa]
	var r := RandomNumberGenerator.new()
	var sitios: Array[Vector3] = []  # ya en el mundo
	var gotea := false
	if "obra" in casa:  # casa nueva (casas/edificio.gd): en el piso de arriba o, calando, en el de abajo
		r.seed = hash([casa.semilla, "goteras"])
		gotea = r.randf() < 0.18 + casa.estado * 0.4
		if gotea:
			for s: Dictionary in casa.obra.superficies:
				var que: String = casa.obra.tipo_de(s["piso"], casa.obra.letra(s["piso"], s["c"].x, s["c"].y))
				if not s["rampa"] and not que in ["porche", "patio", "galeria", "balcon", "azotea"]:
					sitios.append(casa.global_transform * Vector3(s["c"].x + 0.5, s["h0"], s["c"].y + 0.5))
	else:  # casa del barrio viejo (techo_3d.gd)
		var celdas: Array = casa.interior.keys() if "interior" in casa and not casa.interior.is_empty() else casa.casillas.keys()
		r.seed = hash([str(celdas[0]), "goteras"])
		gotea = r.randf() < 0.35
		if gotea:
			for c: Vector2i in celdas:
				sitios.append(Vector3(c.x + 0.5, casa.global_position.y, c.y + 0.5))
	var lista := []
	if gotea and not sitios.is_empty():
		for i in r.randi_range(1, MAX):
			var p: Vector3 = sitios[r.randi() % sitios.size()] + Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3))
			if lista.all(func(q): return q["pos"].distance_to(p) > 1.5):
				lista.append({"pos": p, "agua": 0.0, "techo": p.y + (ALTO_CASA - 0.215 if "obra" in casa else ALTO_CASA - 0.015)})
	_de_casa[casa] = lista
	return lista


func _casa_en(p: Vector3) -> Node3D:
	var casas: Node = mundo.modulo("casas")
	var e: Node3D = casas.en(p) if casas else null
	if e != null:
		return e if e.montada else null
	var c := Vector2i(floori(p.x), floori(p.z))
	for t in get_tree().get_nodes_in_group("techos"):
		if t.casillas.has(c) and not t.has_method("es_obra"):
			return t
	return null


func _mudar(casa: Node3D) -> void:
	_casa = casa
	var lista := goteras_de(casa) if casa else []
	for i in MAX:
		var p := _puestos[i]
		p["g"] = lista[i] if i < lista.size() else null
		p["cae"] = -1.0
		p["t"] = randf_range(0.2, 1.5)
		p["aro_t"] = 1.0
		for n in ["gota", "aro", "charco", "mancha"]:
			p[n].visible = false
		if p["g"] == null:
			continue
		var g: Dictionary = p["g"]
		if not g.has("da"):
			# Lo primero que encuentra la gota al caer: el suelo, una mesa, una cama...
			_rayo.from = Vector3(g["pos"].x, g["techo"] - 0.3, g["pos"].z)
			_rayo.to = Vector3(g["pos"].x, g["pos"].y - 0.3, g["pos"].z)
			var choca := get_world_3d().direct_space_state.intersect_ray(_rayo)
			g["da"] = choca["position"].y if choca else g["pos"].y
			g["agua"] = 0.6 if mundo.clima.valor("lluvia") > 0.3 else 0.0  # (ya llevaba un rato lloviendo)
		var q: Vector3 = g["pos"]
		p["mancha"].global_position = Vector3(q.x, g["techo"], q.z)
		p["charco"].global_position = Vector3(q.x, g["da"] + 0.04, q.z)
		p["aro"].global_position = Vector3(q.x, g["da"] + 0.046, q.z)


func _process(delta: float) -> void:
	if mundo == null or mundo.jugador == null or mundo.clima == null or get_tree().paused:
		return
	var lluvia: float = mundo.clima.valor("lluvia")
	_seco = 0.0 if lluvia > 0.12 else _seco + delta
	var yo: Vector3 = mundo.jugador.global_position
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.4
		var casa := _casa_en(yo)
		if casa != _casa or not (_casa == null or is_instance_valid(_casa)):
			_mudar(casa)
	if _casa == null:
		return
	for p in _puestos:
		if p["g"] != null:
			_gotear(p, yo, lluvia, delta)


func _gotear(p: Dictionary, yo: Vector3, lluvia: float, delta: float) -> void:
	var g: Dictionary = p["g"]
	g["agua"] = clampf(g["agua"] + delta * (0.012 if _seco < 1.0 else -0.006), 0.0, 1.0)
	var mi_piso: bool = absf(yo.y - g["pos"].y) < 1.6  # (las de otros pisos ni se ven ni se oyen)
	p["mancha"].visible = mi_piso and mundo.primera_persona
	var charco: MeshInstance3D = p["charco"]
	charco.visible = mi_piso and g["agua"] > 0.05
	charco.scale = Vector3.ONE * lerpf(0.15, 0.85 if g["da"] - g["pos"].y < 0.15 else 0.35, sqrt(g["agua"]))
	# La gota cae de verdad: tarda lo que tarda algo en caer desde el techo
	if p["cae"] >= 0.0:
		p["cae"] += delta
		var y: float = g["techo"] - 4.9 * p["cae"] * p["cae"]
		p["gota"].global_position = Vector3(g["pos"].x, maxf(y, g["da"]), g["pos"].z)
		p["gota"].visible = mi_piso
		if y <= g["da"]:
			p["cae"] = -1.0
			p["aro_t"] = 0.0
			p["gota"].visible = false
			if mi_piso:
				SonidoVivo.emitir("suspenso/gotera", p["aro"].global_position, &"Suspenso", -10.0, 1.0, 10.0)
	elif _seco < 25.0:
		p["t"] -= delta
		if p["t"] <= 0.0:
			p["cae"] = 0.0
			p["t"] = randf_range(0.5, 1.6) * lerpf(1.8, 0.8, lluvia)
	if p["aro_t"] < 1.0:
		p["aro_t"] = minf(p["aro_t"] + delta * 2.6, 1.0)
		p["aro"].scale = Vector3.ONE * (0.25 + p["aro_t"])
		p["mat"].albedo_color.a = (1.0 - p["aro_t"]) * 0.7
	p["aro"].visible = mi_piso and p["aro_t"] < 1.0

extends Node3D
## APAGAR FUEGOS CON AGUA. Todo lo que arde en el juego se apaga por aquí: hornallas y estufas, fogones, vehículos y
## charcos de nafta. Con vapor y con ruido.
## Para un fuego nuevo basta con meterlo en el grupo "fuegos" y que tenga apagar_fuego() y arde() -> bool.

const VAPORES := 5
const LITROS_VEHICULO := 4.0  # un coche en llamas no se apaga con un vaso
const CHARCOS := 4
const SECA_EN := 45.0  # s que tarda en secarse la mancha del suelo

var mundo: Node3D
var _vapores: Array[CPUParticles3D] = []
var _turno := 0
var _manchas: Array[Dictionary] = []


func _ready() -> void:
	EfectosVehiculo._materiales()
	for i in VAPORES:
		var v := EfectosVehiculo._emisor(EfectosVehiculo._malla_humo, 26, 2.3, Vector3(0.28, 0.05, 0.28), 0.9, 2.4)
		v.one_shot = true
		v.explosiveness = 0.55
		v.emitting = false
		v.scale_amount_min = 0.45
		v.scale_amount_max = 1.2
		v.color_ramp = EfectosVehiculo._rampa([Color(0.92, 0.94, 0.95, 0.0), Color(0.92, 0.94, 0.95, 0.5), Color(0.95, 0.96, 0.97, 0.0)])
		add_child(v)
		_vapores.append(v)
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 64
	g.height = 64
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.55, 0.72, 1.0])
	g.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0)])
	for i in CHARCOS:
		var d := Decal.new()
		d.texture_albedo = g
		d.modulate = Color(0.06, 0.07, 0.08, 0.0)
		d.size = Vector3(1.9, 0.5, 1.5)
		d.visible = false
		d.cull_mask = 1 | (1 << 2)  # (capa 3: muebles bajo techo)
		add_child(d)
		_manchas.append({"nodo": d, "queda": 0.0})
	set_process(false)


func vapor(p: Vector3, fuerza := 1.0) -> void:
	var v := _vapores[_turno]
	_turno = (_turno + 1) % VAPORES
	v.global_position = p
	v.scale = Vector3.ONE * lerpf(0.7, 1.5, clampf(fuerza, 0.0, 1.0))
	v.restart()
	SonidoVivo.emitir("hogar/vapor", p, &"Suspenso", lerpf(-5.0, 1.0, fuerza), randf_range(0.92, 1.08), 26.0)


## El suelo queda oscuro un rato.
func mancha(p: Vector3, tam := 1.0) -> void:
	var m: Dictionary = _manchas[0]
	for x in _manchas:
		if x["queda"] < m["queda"]:
			m = x
	m["queda"] = SECA_EN
	var d: Decal = m["nodo"]
	d.global_position = p
	d.rotation.y = randf() * TAU
	d.size = Vector3(1.9 * tam, 0.5, 1.5 * tam)
	d.visible = true
	set_process(true)


func _process(delta: float) -> void:
	var queda := false
	for m in _manchas:
		if m["queda"] <= 0.0:
			continue
		m["queda"] -= delta
		var d: Decal = m["nodo"]
		var k: float = m["queda"] / SECA_EN
		d.modulate.a = 0.4 * smoothstep(0.0, 0.7, k) * smoothstep(1.0, 0.99, k)
		d.visible = m["queda"] > 0.0
		queda = queda or d.visible
	set_process(queda)


## Cae agua en p: apaga lo que arda a menos de "radio" metros. Devuelve cuántos fuegos apagó.
func mojar(p: Vector3, radio: float, litros := 9.0) -> int:
	var n := 0
	for f in get_tree().get_nodes_in_group("fuegos"):
		if f.arde() and _cerca(f, p, radio):
			f.apagar_fuego()
			vapor(f.global_position)
			n += 1
	for f in get_tree().get_nodes_in_group("fogatas"):
		if f.get("encendida") == true and f.has_method("_apagar") and _cerca(f, p, radio):
			f._apagar()
			vapor(f.global_position + Vector3(0, 0.15, 0))
			n += 1
	for f in get_tree().get_nodes_in_group("calor"):
		if f.get("uso") in ["gas", "estufa"] and f.get("encendido") == true and _cerca(f, p, radio):
			f.encender(false)
			vapor(f.global_position + Vector3(0, 0.85, 0), 0.5)
			n += 1
	if litros >= LITROS_VEHICULO:
		for v in get_tree().get_nodes_in_group("vehiculos"):
			if v.get("ardiendo") == true and not v.explotado and _cerca(v, p, radio + 1.6):
				v.apagar()
				vapor(v.global_position + Vector3(0, 0.9, 0))
				n += 1
	var ars = mundo.get("arsenal")
	if ars and ars.botellas:
		for c in ars.botellas._charcos:
			if c["queda"] > 1.0 and _cerca(c["nodo"], p, radio + 0.8):
				c["queda"] = 0.95
				vapor(c["nodo"].global_position + Vector3(0, 0.2, 0))
				n += 1
		for a in ars.botellas._antorchas:
			if a["queda"] > 0.0 and is_instance_valid(a["quien"]) and _cerca(a["quien"], p, radio):
				a["queda"] = 0.01
				vapor(a["quien"].global_position + Vector3(0, 0.9, 0), 0.4)
				n += 1
	return n


func _cerca(n: Node3D, p: Vector3, radio: float) -> bool:
	var d := n.global_position - p
	return absf(d.y) < 2.2 and Vector2(d.x, d.z).length() < radio

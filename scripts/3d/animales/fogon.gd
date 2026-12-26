extends Node3D
## FOGÓN DE CAMPAÑA: se arma con el "Campfire kit". Asa la carne cruda y espanta a los animales salvajes.
## Dura unos minutos; E le echa madera. Está en el grupo "fogatas" (ver animal_3d.gd, _hay_fuego_junto_a).

const Atrezo := preload("res://scripts/3d/atrezo.gd")
const POR_LENO := 300.0
const MAXIMO := 900.0
## Lo que se puede asar: qué sale, cómo se ve en la parrilla y qué se lee.
const ASADOS := {
	"carne_cruda": {"sale": "carne_asada", "modelo": "res://assets/animales/objetos/carne_cruda.glb", "accion": "Roast the meat", "listo": "+1 Roast meat. Smells like before."},
	"pescado": {"sale": "pescado_asado", "modelo": "res://assets/mar/pescado.glb", "accion": "Roast the fish", "listo": "+1 Roast fish. It belonged to the people."},
}

static var _mat_llama: StandardMaterial3D
static var _mat_humo: StandardMaterial3D

var mundo: Node3D
var encendida := true
var queda := POR_LENO
var _luz: OmniLight3D
var _particulas: Array[GPUParticles3D] = []
var _ruido: AudioStreamPlayer3D
var _asando: Node3D
var _que_aso := ""


func preparar(p_mundo: Node3D, segundos := POR_LENO) -> void:
	mundo = p_mundo
	queda = segundos
	add_child(load("res://assets/animales/objetos/fogon.glb").instantiate())
	add_to_group("interactuables")
	add_to_group("fogatas")
	_materiales()
	_luz = OmniLight3D.new()
	_luz.position = Vector3(0, 0.5, 0)
	_luz.omni_range = 7.5
	_luz.light_color = Color(1.0, 0.55, 0.22)
	_luz.shadow_enabled = true
	Atrezo.luz_cercana(_luz)
	add_child(_luz)
	_particulas = [
		_chorro(34, 0.65, 0.11, Vector2(0.17, 0.3), 0.5, 0.95, 8.0, [Color(1, 0.75, 0.3, 0), Color(1, 0.62, 0.2, 0.75), Color(1, 0.26, 0.05, 0.5), Color(0.4, 0.05, 0.01, 0)], _mat_llama, 0.35),
		_chorro(9, 1.6, 0.1, Vector2(0.014, 0.014), 0.7, 1.6, 22.0, [Color(1, 0.8, 0.4, 1), Color(1, 0.5, 0.1, 1), Color(1, 0.2, 0, 0)], _mat_llama, 1.0),
		_chorro(10, 3.4, 0.08, Vector2(0.5, 0.5), 0.45, 0.7, 10.0, [Color(0.2, 0.19, 0.18, 0), Color(0.3, 0.29, 0.28, 0.13), Color(0.4, 0.4, 0.4, 0)], _mat_humo, 1.8)]
	_ruido = SonidoVivo.crear_emisor(self, &"Efectos" if AudioServer.get_bus_index("Efectos") >= 0 else &"Master", 14.0)
	_ruido.stream = SonidoVivo.en_bucle(load("res://assets/audio/sfx/fuego.wav"))
	_ruido.volume_db = -8.0
	_ruido.play()
	if queda <= 0.0:
		_apagar()


static func _materiales() -> void:
	if _mat_llama:
		return
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.55)
	g.fill_to = Vector2(0.5, 0.02)
	g.width = 48
	g.height = 48
	var suave := Gradient.new()
	suave.set_color(0, Color.WHITE)
	suave.set_color(1, Color(1, 1, 1, 0))
	g.gradient = suave
	_mat_llama = StandardMaterial3D.new()
	_mat_llama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_llama.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_llama.vertex_color_use_as_albedo = true
	_mat_llama.albedo_texture = g
	_mat_llama.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mat_humo = _mat_llama.duplicate()
	_mat_llama.blend_mode = BaseMaterial3D.BLEND_MODE_ADD


func _chorro(cuantas: int, vida: float, radio: float, tam: Vector2, v0: float, v1: float, abre: float, colores: Array, m: Material, crece: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = cuantas
	g.lifetime = vida
	g.position = Vector3(0, 0.1, 0)
	g.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 4, 2))
	g.visibility_range_end = 60.0
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radio
	p.direction = Vector3.UP
	p.spread = abre
	p.initial_velocity_min = v0
	p.initial_velocity_max = v1
	p.gravity = Vector3(0, 0.25, 0)
	p.scale_min = 0.6
	p.scale_max = 1.2
	var c := Curve.new()
	c.max_value = 3.0
	c.add_point(Vector2(0, 0.7))
	c.add_point(Vector2(0.25, 1.0))
	c.add_point(Vector2(1, crece))
	var ct := CurveTexture.new()
	ct.curve = c
	p.scale_curve = ct
	var r := Gradient.new()
	r.colors = PackedColorArray(colores)
	var pasos := PackedFloat32Array()
	for i in colores.size():
		pasos.append(float(i) / (colores.size() - 1) if i > 1 else i * 0.12)
	r.offsets = pasos
	var rt := GradientTexture1D.new()
	rt.gradient = r
	p.color_ramp = rt
	g.process_material = p
	var q := QuadMesh.new()
	q.size = tam
	q.material = m
	g.draw_pass_1 = q
	add_child(g)
	return g


func _process(delta: float) -> void:
	if not encendida:
		return
	queda -= delta
	var t := Time.get_ticks_msec() * 0.001
	var k := clampf(queda / 40.0, 0.25, 1.0)
	_luz.light_energy = (1.9 + sin(t * 11.0) * 0.18 + sin(t * 27.0) * 0.12) * k
	if queda <= 0.0 or mundo.clima.valor("lluvia") > 0.6 and _sin_techo():
		_apagar()


func _sin_techo() -> bool:
	var r := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, global_position + Vector3.UP * 12.0, 1)
	return get_world_3d().direct_space_state.intersect_ray(r).is_empty()


func _apagar() -> void:
	encendida = false
	queda = 0.0
	_luz.visible = false
	_ruido.stop()
	for p in _particulas:
		p.emitting = false


func _prender() -> void:
	encendida = true
	_luz.visible = true
	_ruido.play()
	for p in _particulas:
		p.emitting = true


func _tiene(tipo: String) -> bool:
	return mundo.mochila.cantidad(mundo.OBJETOS[tipo]["nombre"]) > 0


## Lo primero que haya en la mochila para asar ("" = nada).
func _crudo() -> String:
	for tipo in ASADOS:
		if mundo.OBJETOS.has(tipo) and _tiene(tipo):
			return tipo
	return ""


## El balde con agua turbia que llevas en la mano (o null): se puede hervir aquí.
func _balde() -> Node:
	var hogar = mundo.modulo("hogar")
	return hogar.balde if hogar and hogar.balde and hogar.balde.puede_hervir() else null


func texto_accion() -> String:
	if _asando:
		return ""
	if encendida and _balde():
		return "Boil the water"
	if encendida and _crudo() != "":
		return ASADOS[_crudo()]["accion"]
	if queda < MAXIMO - POR_LENO:
		return "Add wood" if _tiene("m") else "It needs wood"
	return "Warm your hands"


func usar(_m: Node) -> void:
	if _asando:
		return
	var j: Node3D = mundo.jugador
	j.gesto_abajo = true
	if encendida and _balde():
		_balde().hervir(self, global_position + Vector3(0, 0.4, 0))
		return
	if encendida and _crudo() != "":
		_que_aso = _crudo()
		_asando = load("res://scripts/3d/objeto_3d.gd").crear_modelo(ASADOS[_que_aso]["modelo"])
		add_child(_asando)
		var marca: Node3D = find_child("parrilla*", true, false)
		_asando.position = marca.position if marca else Vector3(0, 0.27, 0)
		_asando.scale = Vector3.ONE * 0.8
		mundo.empezar_tarea(self, "Roasting", 4.0, _asada)
		mundo.tarea["gesto"] = func() -> void:
			j.gesto_abajo = true
			j.gesto_mano = 0.7
		return
	if queda < MAXIMO - POR_LENO:
		if not _tiene("m"):
			mundo.mostrar_mensaje("No wood left. Chop a tree or a chair.", 2.0)
			return
		mundo.mochila.quitar(mundo.OBJETOS["m"]["nombre"], 1)
		queda = minf(MAXIMO, queda + POR_LENO)
		j.gesto_mano = 0.8
		SonidoVivo.paso(global_position, 0.8, 1.3)
		if not encendida:
			_prender()
		return
	j.gesto_mano = 2.5
	mundo.mostrar_mensaje("Warmth. The State would like its share.", 2.4)


func _asada() -> void:
	if _asando:
		_asando.queue_free()
		_asando = null
	if mundo.mochila.quitar(mundo.OBJETOS[_que_aso]["nombre"], 1) < 1:
		return
	var sale: String = ASADOS[_que_aso]["sale"]
	var n: int = mundo.recoger(sale, 1)
	if n < 1:
		mundo.soltar_en_suelo(sale, 1)
	else:
		mundo.mostrar_mensaje(ASADOS[_que_aso]["listo"], 2.0, "botin")


## Si te vas a mitad del asado, la carne vuelve (nunca salió de la mochila).
func _physics_process(_d: float) -> void:
	if _asando and (mundo.tarea.is_empty() or mundo.tarea.get("objetivo") != self):
		_asando.queue_free()
		_asando = null

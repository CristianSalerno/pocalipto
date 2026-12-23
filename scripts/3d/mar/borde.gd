extends Node3D
## EL BORDE DEL MUNDO. En el mar: boyas del Estado, niebla, un altavoz que avisa y una corriente que
## devuelve a barcos y nadadores. En tierra: alambrada con carteles y niebla detrás.
## Todo sigue al jugador a lo largo del borde y solo existe cuando está cerca (el muro que de verdad
## no deja pasar está en mundo_grande.gd).

const Piezas = preload("res://scripts/3d/mar/piezas_mar.gd")
const CADA_BOYA := 40.0
const N_BOYAS := 11
const VOCES := [["voz_limite_1", "You are leaving the collective. Permission denied."],
	["voz_limite_2", "Turn around, comrade. There is nothing out there."],
	["voz_limite_3", "The current is property of the state. Thank you for your return."]]
const VER := 330.0  # desde cuántos metros se monta el borde
const EMPUJE := 13.0  # m/s2 de la corriente cuando te has pasado del todo

var mundo: Node3D
var costa: RefCounted
var _boyas: Array[MeshInstance3D] = []
var _luces: Array[OmniLight3D] = []
var _mar: Node3D
var _tierra: Node3D
var _alambre: MultiMeshInstance3D
var _boyas_chicas: MultiMeshInstance3D
var _carteles: Array[Node3D] = []
var _donde := ""  # qué trozo de borde de tierra está montado
var _voz: AudioStreamPlayer3D
var _t_voz := 0.0
var _n_voz := 0
var _t_campana := 5.0
var _mirar := 0.0


func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/niebla_borde.gdshader")
	var r := FastNoiseLite.new()
	r.frequency = 0.012
	r.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = r
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	mat.set_shader_parameter("ruido", tex)
	_mar = Node3D.new()
	add_child(_mar)
	for i in N_BOYAS:
		_boyas.append(Piezas.poner(_mar, "boya", Vector3.ZERO, 0.0, 420.0))
	for i in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.16, 0.08)
		l.omni_range = 15.0
		l.shadow_enabled = false
		_mar.add_child(l)
		_luces.append(l)
	_nieblas(_mar, mat, -1.0)
	_tierra = Node3D.new()
	add_child(_tierra)
	_alambre = _multi("alambrada")
	_boyas_chicas = _multi("boya_chica")
	for i in 7:
		var c := Piezas.poner(_tierra, "cartel_frontera", Vector3.ZERO, 0.0, 200.0)
		_carteles.append(c)
	_nieblas(_tierra, mat, -1.0)
	_mar.visible = false
	_tierra.visible = false
	_voz = SonidoVivo.crear_emisor(self, &"Radio", 70.0)


## Tres bancos de niebla, uno detrás de otro, por fuera (hacia -Z del padre).
func _nieblas(padre: Node3D, mat: Material, s: float) -> void:
	for i in 3:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(560.0 + i * 90.0, 30.0 + i * 16.0)
		m.mesh = q
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(0, q.size.y / 2.0 - 3.0, s * (16.0 + i * 20.0))
		m.sorting_offset = -5.0 * i
		padre.add_child(m)


func _multi(nombre: String) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.multimesh = MultiMesh.new()
	n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	n.multimesh.mesh = Piezas.malla(nombre)
	n.multimesh.instance_count = 40
	n.multimesh.visible_instance_count = 0
	_tierra.add_child(n)
	return n


func _physics_process(delta: float) -> void:
	var j: Node3D = mundo.jugador
	var v: Node3D = mundo.coche_actual if is_instance_valid(mundo.coche_actual) else null
	var p: Vector3 = v.global_position if v else j.global_position
	_mirar -= delta
	if _mirar <= 0.0:
		_mirar = 0.4
		_mar.visible = p.z < costa.z_boyas + VER
		_por_tierra(p)
	if not _mar.visible:
		return
	_mecer(p, delta)
	var pasa: float = costa.z_boyas - p.z
	if pasa > -45.0:
		_hablar(p, delta)
	if pasa > 0.0:
		var k := clampf(pasa / 45.0, 0.0, 1.0)
		if v and v.datos.agua:
			v.vel.z += EMPUJE * (0.25 + k * 0.75) * delta
			if v.vel.z < 0.0 and k > 0.5:
				v.vel.z *= 1.0 - 2.5 * k * delta
			# y le va girando la proa hacia casa
			v.rotation.y = lerp_angle(v.rotation.y, PI, k * 0.5 * delta)
		elif v == null and not j.muerto:
			j.global_position.z += (1.0 + 4.0 * k) * delta


func _mecer(p: Vector3, delta: float) -> void:
	var agua: Node = mundo.jugador.agua_comp.agua
	var t: float = agua.t if agua else 0.0
	var x0 := roundf(p.x / CADA_BOYA) * CADA_BOYA
	var y: float = mundo.mundo_grande.agua_y()
	for i in N_BOYAS:
		var x := x0 + (i - N_BOYAS / 2) * CADA_BOYA
		var b := _boyas[i]
		b.position = Vector3(x, y + costa.ola(x, costa.z_boyas, t), costa.z_boyas)
		b.rotation = Vector3(sin(t * 0.9 + x) * 0.1, x, cos(t * 0.75 + x * 0.7) * 0.1)
	var luz := clampf(1.0 - SonidoVivo.luz(), 0.0, 1.0)
	for i in 3:
		var b := _boyas[N_BOYAS / 2 - 1 + i]
		_luces[i].position = b.position + b.basis.y * 3.5
		_luces[i].light_energy = (0.3 + 3.2 * luz) * (1.0 if fmod(t + i * 0.9, 2.4) < 0.5 else 0.12)
	for n in _mar.get_children():
		if n is MeshInstance3D and n.mesh is QuadMesh:
			n.position.x = p.x
			n.position.z = costa.z_boyas - (n.mesh.size.x - 560.0) / 90.0 * 20.0 - 18.0
	_t_campana -= delta
	if _t_campana <= 0.0:
		_t_campana = randf_range(3.0, 7.0)
		SonidoVivo.emitir("mar/boya", _boyas[N_BOYAS / 2 + randi() % 3 - 1].position, &"Pasos", -4.0, randf_range(0.92, 1.05), 60.0)


func _hablar(p: Vector3, delta: float) -> void:
	_t_voz -= delta
	if _t_voz > 0.0:
		return
	_t_voz = 9.5
	var q: Array = VOCES[_n_voz % VOCES.size()]
	_n_voz += 1
	_voz.global_position = _boyas[N_BOYAS / 2].position + Vector3(0, 3, 0)
	_voz.stream = SonidoVivo.uno("mar/" + q[0])
	_voz.play()
	var prop: Node = mundo.modulo("propaganda")
	if prop and prop.get("emisora"):
		prop.emisora.subtitulo_calle(q[1], 5.0)
	else:
		mundo.mostrar_mensaje(q[1], 4.5, "voz")


## Alambrada, carteles y niebla del borde de tierra más cercano (este, oeste o sur).
func _por_tierra(p: Vector3) -> void:
	var medio: float = mundo.mundo_grande.MEDIO_MUNDO
	var c: Vector3 = costa.centro
	var lados := {"este": c.x + medio - p.x, "oeste": p.x - c.x + medio, "sur": c.z + medio - p.z}
	var cual := ""
	for l in lados:
		if lados[l] < VER - 40.0 and (cual == "" or lados[l] < lados[cual]):
			cual = l
	if cual == "":
		_tierra.visible = false
		_donde = ""
		return
	var s := roundf((p.x if cual == "sur" else p.z) / 48.0) * 48.0
	var clave := "%s%d" % [cual, int(s)]
	if clave == _donde:
		return
	if _donde != "" and lados[cual] < 60.0 and _donde.begins_with(cual) == false:
		mundo.mostrar_mensaje("The collective ends here. So do you, if you insist.", 3.0, "info")
	_donde = clave
	_tierra.visible = true
	# El padre mira hacia fuera con su -Z
	var giro: float = {"sur": PI, "este": -PI / 2.0, "oeste": PI / 2.0}[cual]
	var linea := medio - 4.0
	_tierra.rotation.y = giro
	_tierra.position = {"sur": Vector3(s, 0, c.z + linea), "este": Vector3(c.x + linea, 0, s), "oeste": Vector3(c.x - linea, 0, s)}[cual]
	var nv := 0
	var nb := 0
	for i in 40:
		var local := Vector3((i - 19.5) * 8.0, 0, 0)
		var g: Vector3 = _tierra.transform * local
		if g.z < costa.z_muro:
			continue
		if costa.agua(g.x, g.z) > 0.0:
			if i % 2 == 0:
				_boyas_chicas.multimesh.set_instance_transform(nb, Transform3D(Basis(), local + Vector3(0, 0.03, 0)))
				nb += 1
			continue
		var a: Vector3 = _tierra.transform * (local + Vector3(-4, 0, 0))
		var b: Vector3 = _tierra.transform * (local + Vector3(4, 0, 0))
		var ya := MundoVivo.altura(a)
		var yb := MundoVivo.altura(b)
		_alambre.multimesh.set_instance_transform(nv, Transform3D(Basis(Vector3.BACK, atan2(yb - ya, 8.0)), local + Vector3(0, (ya + yb) / 2.0, 0)))
		nv += 1
	_alambre.multimesh.visible_instance_count = nv
	_boyas_chicas.multimesh.visible_instance_count = nb
	for i in _carteles.size():
		var local := Vector3((i - 3) * 48.0 + 4.0, 0, 0.8)
		var g: Vector3 = _tierra.transform * local
		_carteles[i].visible = costa.agua(g.x, g.z) < -1.0 and g.z > costa.z_muro
		_carteles[i].position = local + Vector3(0, MundoVivo.altura(g), 0)

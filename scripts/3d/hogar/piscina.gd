extends Node3D
## UNA PISCINA de patio (las pone scripts/3d/hogar/piscinas.gd). Tres clases: "cavada" (en el suelo, de azulejo),
## "lona" (de armar) y "tanque" (tanque australiano de chapa). El agua es la misma de las fuentes de la plaza
## (scripts/3d/agua.gd): te hunde, te moja y hace ondas. Los litros y la calidad los lleva agua_casa.gd.
##   - R: meterse de un salto o salir. Si es honda, flotas. En la cavada también se baja por los escalones.
##   - E: beber, lavarse o llenar el balde, si el agua queda al alcance de la mano.
##   - Los infectados no miran por dónde van: se caen en la cavada y tardan en salir.
##   - Con frío de verdad se hiela: se camina por encima... hasta que cruje.

const PoseSentado = preload("res://scripts/3d/vehiculos/pose_sentado.gd")
const Muebles = preload("res://scripts/3d/muebles/materiales_muebles.gd")

# ---------------------------------------------------------------- NÚMEROS
const DATOS := {
	"cavada": {"litros": 28000.0, "alto": 0.0, "lleno": -0.14, "vacio": -2.0, "radio": 4.6},
	"lona": {"litros": 4200.0, "alto": 0.72, "lleno": 0.6, "vacio": 0.03, "radio": 2.3},
	"tanque": {"litros": 14000.0, "alto": 1.08, "lleno": 0.93, "vacio": 0.03, "radio": 2.6},
}
const COMO_ESTA := [["llena", 0.5], ["media", 0.8], ["vacia", 1.0]]  # (acumulado)
const ALCANCE := 0.65  # hasta cuánto por debajo del suelo llegan las manos
const GRADOS_HIELO := -4.0
const SEG_HELAR := 25.0
const AGUANTA := [3.0, 8.0]  # s que aguanta el hielo contigo encima
const REHIELA := 240.0  # minutos del juego hasta que se vuelve a cerrar
const CAIDA_SECA := [5.0, 11.0]  # vida que cuesta tirarse a una piscina vacía
const ZOMBI_LENTO := 0.42
const ZOMBI_ATRAPADO := 7.0  # s que tarda un infectado en encontrar la salida
const COLOR := {
	"clean": [Color(0.36, 0.66, 0.66), Color(0.03, 0.2, 0.24), 0.7], "cloudy": [Color(0.36, 0.5, 0.2), Color(0.05, 0.12, 0.04), 1.7],
	"glowing": [Color(0.5, 0.85, 0.22), Color(0.12, 0.36, 0.04), 1.2],
}
const LETREROS := ["NO RUNNING\nNO DIVING\nNO PRIVATE\nPROPERTY", "THIS POOL BELONGS\nTO THE PEOPLE.\nTHE PEOPLE MAY\nNOT ENTER."]

var mundo: Node3D
var hogar: Node3D
var tipo := "cavada"
var suerte := 0.0  # 0..1, decide cómo está al empezar
var con_pato := false
var fuente: Node3D
var helada := false
var forzar_hielo := false  # (para las pruebas)
var _d: Dictionary
## La tierra de alrededor: [medias medidas, radio de la esquina]
const ORLA := {"cavada": [Vector2(4.5, 3.5), 1.6], "lona": [Vector2(2.1, 1.4), 0.7], "tanque": [Vector2(2.65, 2.65), 2.65]}
const ANCHO_ORLA := 1.6
var _poli := PackedVector2Array()
var _agua: MeshInstance3D
var _flota: Node3D
var _hielo: MeshInstance3D
var _trozos: MultiMeshInstance3D
var _pato: Node3D
var _y := 0.0  # altura del agua que se ve
var _hiela := 0.0
var _t_mirar := 0.0
var _encima := 0.0
var _aguanta := 5.0
var _tiempo := 0.0
var _dentro := {}  # infectado -> segundos que lleva dentro

static var _mats := {}


func clave() -> String:
	return "piscina_%d_%d" % [roundi(global_position.x), roundi(global_position.z)]


func dato_inicial() -> Dictionary:
	var como := "vacia"
	for c in COMO_ESTA:
		if suerte < c[1]:
			como = c[0]
			break
	var k: float = {"llena": 0.95, "media": 0.5, "vacia": 0.0}[como]
	if tipo != "cavada" and como == "media":
		k = 0.7
	var red: String = "glowing" if hogar.agua._radiactivo(global_position) else ("clean" if fposmod(suerte * 7.0, 1.0) < 0.2 else "cloudy")
	return {"l": float(roundf(_d["litros"] * k)), "q": red, "red": red}


func _ready() -> void:
	_d = DATOS[tipo]
	_hacer_contorno()
	_vestir(load("res://assets/casas/piscina_%s.glb" % tipo).instantiate())
	_orla()
	if con_pato:
		_pato = load("res://assets/casas/piscina_pato.glb").instantiate()
		_pintar(_pato)
		add_child(_pato)
	_choques()
	add_to_group("interactuables")
	fuente = hogar.agua.montar(self, "piscina")
	fuente.t = fuente.t.duplicate()
	fuente.t["litros"] = _d["litros"]
	_y = superficie()
	nivel_cambiado()
	mundo.agua.fuentes.append(self)
	_aguanta = randf_range(AGUANTA[0], AGUANTA[1])


# ---------------------------------------------------------------- forma

func _hacer_contorno() -> void:
	var n := 56
	for i in n:
		var a := TAU * i / n
		var c := cos(a)
		var s := sin(a)
		if tipo == "tanque":
			_poli.append(Vector2(c, s) * 2.27)
		elif tipo == "lona":
			_poli.append(Vector2(signf(c) * pow(absf(c), 0.3) * 1.78, signf(s) * pow(absf(s), 0.3) * 1.08))
		else:
			var x := signf(c) * pow(absf(c), 2.0 / 2.6) * 3.2
			_poli.append(Vector2(x, signf(s) * pow(absf(s), 2.0 / 2.6) * 1.9 + _comba(x)))


static func _comba(x: float) -> float:
	return 0.5 * pow(x / 3.2, 2.0) - 0.25


func _local(p: Vector3) -> Vector2:
	var q := global_transform.affine_inverse() * p
	return Vector2(q.x, q.z)


func dentro(p: Vector3) -> bool:
	if absf(p.x - global_position.x) > _d["radio"] or absf(p.z - global_position.z) > _d["radio"]:
		return false
	return Geometry2D.is_point_in_polygon(_local(p), _poli)


func piso(q: Vector2) -> float:
	if tipo != "cavada":
		return 0.03
	if q.x < -2.75:
		return -0.3
	if q.x < -2.4:
		return -0.6
	if q.x < -2.05:
		return -0.9
	return lerpf(-1.15, -2.0, clampf((q.x + 1.9) / 3.2, 0.0, 1.0))


## El punto del borde más cercano (en local).
func _borde(q: Vector2) -> Vector2:
	var mejor := _poli[0]
	var d := INF
	for i in _poli.size():
		var b := Geometry2D.get_closest_point_to_segment(q, _poli[i], _poli[(i + 1) % _poli.size()])
		var e := b.distance_squared_to(q)
		if e < d:
			d = e
			mejor = b
	return mejor


func _mundo_de(q: Vector2, y := 0.0) -> Vector3:
	return global_transform * Vector3(q.x, y, q.y)


## Altura de la superficie según los litros que quedan.
func superficie() -> float:
	return lerpf(_d["vacio"], _d["lleno"], clampf(fuente.litros() / _d["litros"], 0.0, 1.0))


## Para agua.gd: Vector2(profundidad, altura del fondo). Helada o vacía: (0, lo que pisas).
func agua_en(p: Vector3) -> Vector2:
	if fuente == null or p.y > 1.4 or not dentro(p):
		return Vector2.ZERO
	var f := piso(_local(p))
	if _y <= f + 0.02:
		return Vector2(0.0, f)
	return Vector2(0.0, _y) if helada else Vector2(_y - f, f)


## El trozo de campo que hay que quitar (mundo_grande): solo si está cavada.
func hueco() -> Rect2:
	if tipo != "cavada":
		return Rect2()
	var de_lado := absf(sin(rotation.y)) > 0.7
	var m := Vector2(3.0, 4.0) if de_lado else Vector2(4.0, 3.0)
	return Rect2(Vector2(global_position.x, global_position.z) - m, m * 2.0).grow(-0.05)


# ---------------------------------------------------------------- aspecto

static func _propio(nombre: String) -> Material:
	if _mats.has(nombre):
		return _mats[nombre]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.95
	match nombre:
		"hormigon", "galvanizado":
			var r := "res://assets/energia/texturas/" + nombre
			m.albedo_texture = load(r + ".jpg")
			m.roughness_texture = load(r + "_orm.jpg")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.roughness = 1.0
			if nombre == "galvanizado":
				m.metallic = 0.45
				m.albedo_color = Color(1.25, 1.27, 1.25)
			else:
				m.normal_enabled = true
				m.normal_texture = load(r + "_relieve.jpg")
		"lona":
			m.roughness = 0.5
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"hierba":
			m.albedo_color = Color(0.4, 0.42, 0.2)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true
			m.backlight = Color(0.12, 0.14, 0.05)
		"hielo":
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color(0.72, 0.84, 0.88, 0.86)
			m.albedo_texture = _nube(0.9, 0.62)
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.35
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.16
			m.render_priority = 2  # (si no, el agua se dibuja encima)
			m.metallic_specular = 0.7
	_mats[nombre] = m
	return m


static func _nube(claro: float, oscuro: float) -> Texture2D:
	var t := NoiseTexture2D.new()
	var r := FastNoiseLite.new()
	r.noise_type = FastNoiseLite.TYPE_CELLULAR
	r.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	r.frequency = 0.014
	r.domain_warp_enabled = true
	t.noise = r
	t.seamless = true
	t.width = 256
	t.height = 256
	t.color_ramp = Gradient.new()
	t.color_ramp.offsets = PackedFloat32Array([0.0, 0.08, 1.0])
	t.color_ramp.colors = PackedColorArray([Color(1, 1, 1), Color(claro, claro, claro), Color(oscuro, oscuro + 0.05, oscuro + 0.08)])
	return t


## La tierra de alrededor: un material por tipo (cambia la forma en que se deshace).
func _tierra() -> ShaderMaterial:
	if not _mats.has("tierra_" + tipo):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/tierra_pileta.gdshader")
		m.render_priority = -9  # encima del manto (-10) y debajo del agua
		m.set_shader_parameter("medio", ORLA[tipo][0])
		m.set_shader_parameter("esquina", ORLA[tipo][1])
		m.set_shader_parameter("ancho", ANCHO_ORLA)
		m.set_shader_parameter("ruido", Manto.ruido())
		m.set_shader_parameter("capas_color", load("res://assets/mundo/suelo/suelo_color.jpg"))
		m.set_shader_parameter("capas_relieve", load("res://assets/mundo/suelo/suelo_relieve.jpg"))
		_mats["tierra_" + tipo] = m
	return _mats["tierra_" + tipo]


## El anillo donde la tierra se deshace en el pasto, por fuera de la malla de Blender.
func _orla() -> void:
	var medio: Vector2 = ORLA[tipo][0]
	var r: float = ORLA[tipo][1]
	var n := 48
	var filas := []
	for mas: float in [-0.35, 0.0, ANCHO_ORLA]:
		var f := PackedVector3Array()
		for i in n:
			var a := TAU * (i + 0.5) / n
			var u := Vector2(cos(a), sin(a))
			var q := (medio - Vector2(r, r)) * u.sign() + u * (r + mas)
			f.append(Vector3(q.x, 0.034 if mas <= 0.0 else 0.026, q.y))
		filas.append(f)
	var v := PackedVector3Array()
	for j in filas.size() - 1:
		for i in n:
			var k := (i + 1) % n
			v.append_array([filas[j][i], filas[j + 1][i], filas[j + 1][k], filas[j][i], filas[j + 1][k], filas[j][k]])
	var nor := PackedVector3Array()
	nor.resize(v.size())
	nor.fill(Vector3.UP)
	var l := []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = v
	l[Mesh.ARRAY_NORMAL] = nor
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
	var mi := MeshInstance3D.new()
	mi.name = "Orla"
	mi.mesh = malla
	mi.material_override = _tierra()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 190.0
	add_child(mi)


func _pintar(n: Node) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var viejo := mi.mesh.surface_get_material(i)
			var c := String(viejo.resource_name) if viejo else ""
			if c == "tierra":
				mi.set_surface_override_material(i, _tierra())
			elif c in ["hormigon", "galvanizado", "lona", "hierba"]:
				mi.set_surface_override_material(i, _propio(c))
			elif c != "agua":
				mi.set_surface_override_material(i, Muebles.dar(c))
		mi.visibility_range_end = 60.0 if String(mi.name).begins_with("hierba") else 190.0


func _vestir(n: Node) -> void:
	add_child(n)
	_pintar(n)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var c := String(mi.name)
		if c.begins_with("agua"):
			_agua = mi
		elif c.begins_with("flota"):
			_flota = mi
		elif c.begins_with("cartel"):
			_letrero(mi)
	_agua.mesh = _superficie_lisa()
	_agua.transform = Transform3D()
	_agua.material_override = mundo.agua.material
	_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_agua.set_instance_shader_parameter("espuma", 0.25)
	_agua.set_instance_shader_parameter("ancho_espuma", 0.08)


## La superficie, sin UV: el dibujo del agua usa la UV para saber qué es mar.
func _superficie_lisa() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for i in _poli.size():
		var a := _poli[i] * 1.015
		var b := _poli[(i + 1) % _poli.size()] * 1.015
		for q in [Vector2.ZERO, a, b]:
			v.append(Vector3(q.x, 0, q.y))
			n.append(Vector3.UP)
	var l := []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = v
	l[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
	return m


func _letrero(cartel: Node3D) -> void:
	var l := Label3D.new()
	l.text = LETREROS[0 if suerte < 0.5 else 1]
	l.font_size = 46
	l.pixel_size = 0.0023
	l.outline_size = 0
	l.modulate = Color("#7e1f17")
	l.double_sided = false
	l.shaded = true
	l.line_spacing = -6.0
	l.visibility_range_end = 25.0
	load("res://scripts/3d/letrero.gd").ajustar(l, 0.9)
	l.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(28.0)), Vector3(-3.45, 0, -2.55)) * Transform3D(Basis(), Vector3(0, 1.3, 0.05))
	add_child(l)


## Paredes: la cavada solo frena al jugador (y a los vehículos); a los infectados, nada.
func _choques() -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 4 | 128 if tipo == "cavada" else 1
	b.collision_mask = 0
	var alto: float = 1.4 if tipo == "cavada" else _d["alto"]
	for i in range(0, _poli.size(), 2):
		var p := _poli[i]
		var q := _poli[(i + 2) % _poli.size()]
		var m := (p + q) * 0.5
		if tipo == "cavada" and m.x < -2.55 and absf(m.y - _comba(m.x)) < 1.0:
			continue  # los escalones
		var f := CollisionShape3D.new()
		var c := BoxShape3D.new()
		c.size = Vector3(p.distance_to(q) + 0.05, alto, 0.12)
		f.shape = c
		f.position = Vector3(m.x, alto / 2.0, m.y)
		f.rotation.y = -(q - p).angle()
		b.add_child(f)
	add_child(b)
	if tipo == "cavada":
		var s := StaticBody3D.new()
		for x in [[Vector3(-3.45, 0.8, -2.55), Vector3(0.9, 1.6, 0.12), 28.0], [Vector3(3.35, 0.25, 2.55), Vector3(1.6, 0.5, 0.6), 0.0]]:
			var f := CollisionShape3D.new()
			var c := BoxShape3D.new()
			c.size = x[1]
			f.shape = c
			f.position = x[0]
			f.rotation.y = deg_to_rad(x[2])
			s.add_child(f)
		add_child(s)


## Cambió el dato: el color y si hay algo que ver.
func nivel_cambiado() -> void:
	if fuente == null:
		return
	var c: Array = COLOR[fuente.dato()["q"]]
	_agua.set_instance_shader_parameter("color_claro", c[0])
	_agua.set_instance_shader_parameter("color_hondo", c[1])
	_agua.set_instance_shader_parameter("absorcion", c[2])
	if fuente.dato().get("hielo", 0.0) > _minutos():
		_romper_dibujo(false)


func _colocar() -> void:
	var hay: bool = fuente.litros() > _d["litros"] * 0.02
	_agua.visible = hay
	_agua.position.y = _y
	if _flota:
		_flota.position.y = _y + 0.012 if hay else -1.93 if tipo == "cavada" else 0.05
	if _hielo:
		_hielo.visible = hay and _hiela > 0.01
		_hielo.position.y = _y + 0.006
		_hielo.transparency = 1.0 - _hiela
	if _trozos:
		_trozos.position.y = _y
		if not hay:
			_trozos.visible = false


func _process(delta: float) -> void:
	if fuente == null:
		return
	var j: Vector3 = mundo.jugador.global_position
	if absf(j.x - global_position.x) > 70.0 or absf(j.z - global_position.z) > 70.0:
		return
	_tiempo += delta
	var meta := superficie()
	_y = lerpf(_y, meta, 1.0 - exp(-2.0 * delta))
	_t_mirar -= delta
	if _t_mirar <= 0.0:
		_t_mirar = 1.0
		_mirar_frio()
	_colocar()
	if _pato:
		var a := _tiempo * 0.05
		var q := Vector2(cos(a) * 1.5 + 0.3, sin(a * 1.7) * 0.8 - 0.15)
		var seco := _y < piso(q) + 0.15
		if not helada:
			_pato.position = Vector3(q.x, (piso(q) + 0.12) if seco else _y + 0.012 * sin(_tiempo * 1.7), q.y)
			_pato.rotation = Vector3(0.05 * sin(_tiempo * 1.3), a * 3.0, 0.9 if seco else 0.06 * sin(_tiempo * 1.9))
	_andar_por_hielo(delta, j)


# ---------------------------------------------------------------- hielo

func _minutos() -> float:
	return (mundo.reloj.dia - 1) * 1440.0 + mundo.reloj.minutos


func _mirar_frio() -> void:
	var frio: Node = mundo.modulo("frio")
	var hace := 0.0
	if frio and Fisica.on("frio"):
		hace = frio.grados_fuera(global_position)
	var roto: bool = fuente.dato().get("hielo", 0.0) > _minutos()
	var meta := 1.0 if (hace < GRADOS_HIELO or forzar_hielo) and not roto and fuente.litros() > _d["litros"] * 0.02 else 0.0
	_hiela = move_toward(_hiela, meta, 1.0 / SEG_HELAR) if _tiempo > 3.0 else meta
	if _hiela > 0.0 and _hielo == null:
		_hielo = MeshInstance3D.new()
		_hielo.mesh = _agua.mesh
		_hielo.material_override = _propio("hielo")
		_hielo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_hielo)
	helada = _hiela > 0.95
	if _trozos and not roto:
		_trozos.visible = false


## Caminas por encima: cruje, avisa y al final se abre.
func _andar_por_hielo(delta: float, j: Vector3) -> void:
	if not helada or mundo.subir_bajar.ocupado or mundo.jugador.vehiculo != null or not dentro(j):
		_encima = 0.0
		return
	var antes := _encima
	_encima += delta * (1.6 if mundo.jugador.modo == "correr" else 1.0)
	for parte in [0.3, 0.65]:
		if antes < _aguanta * parte and _encima >= _aguanta * parte:
			SonidoVivo.emitir("hogar/vidrio_limpia", j, &"Suspenso", 2.0, 0.55, 20.0)
			mundo.mostrar_mensaje("The ice says something. It is not a compliment." if parte < 0.5 else "The ice is making a decision.", 2.0)
	if _encima >= _aguanta:
		romper_hielo()
		mundo.agua.salpicar(j, 1.5, _y)
		mundo.camara_arriba.sacudir(0.35)
		mundo.supervivencia.sumar("salud", -3.0)
		mundo.supervivencia.gastar_energia(15.0)
		mundo.hud.destello_dano()
		mundo.mostrar_mensaje("Through the ice. The state sends its coldest regards.", 3.0)


func romper_hielo() -> void:
	_encima = 0.0
	_aguanta = randf_range(AGUANTA[0], AGUANTA[1])
	fuente.dato()["hielo"] = _minutos() + REHIELA
	fuente.dato()["tocada"] = true
	hogar.agua.contar(fuente)
	_romper_dibujo(true)


func _romper_dibujo(sonar: bool) -> void:
	if _trozos != null and _trozos.visible and _hiela <= 0.0:
		return
	_hiela = 0.0
	helada = false
	if sonar:
		SonidoVivo.emitir("hogar/vidrio_limpia", global_position, &"Suspenso", 5.0, 0.4, 34.0)
		mundo.energia_mundo.ruido(global_position, 16.0)
	if _trozos == null:
		_trozos = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var c := CylinderMesh.new()
		c.top_radius = 0.34
		c.bottom_radius = 0.3
		c.height = 0.05
		c.radial_segments = 5
		c.rings = 0
		mm.mesh = c
		mm.instance_count = 34
		var r := RandomNumberGenerator.new()
		r.seed = hash(clave())
		var n := 0
		for i in 400:
			if n >= mm.instance_count:
				break
			var q := Vector2(r.randf_range(-3.1, 3.1), r.randf_range(-2.2, 2.2))
			if not Geometry2D.is_point_in_polygon(q * 1.08, _poli):
				continue
			var b := Basis.from_euler(Vector3(r.randf_range(-0.07, 0.07), r.randf() * TAU, r.randf_range(-0.07, 0.07)))
			mm.set_instance_transform(n, Transform3D(b.scaled_local(Vector3(r.randf_range(0.5, 1.4), 1, r.randf_range(0.5, 1.2))), Vector3(q.x, 0.0, q.y)))
			n += 1
		_trozos.multimesh = mm
		_trozos.material_override = _propio("hielo")
		_trozos.visibility_range_end = 60.0
		add_child(_trozos)
	_trozos.visible = true


# ---------------------------------------------------------------- usarla

func distancia_a(p: Vector3) -> float:
	if dentro(p):
		return 0.35
	return _borde(_local(p)).distance_to(_local(p))


func _estoy_dentro() -> bool:
	return dentro(mundo.jugador.global_position)


func _al_alcance() -> bool:
	return fuente.litros() > _d["litros"] * 0.02 and (_y > -ALCANCE or _estoy_dentro())


## Donde se meten las manos: el agua que tienes delante.
func boca() -> Vector3:
	var q := _local(mundo.jugador.global_position)
	if _estoy_dentro():
		var m: float = mundo.jugador.mirando
		return mundo.jugador.global_position * Vector3(1, 0, 1) + Vector3(-sin(m) * 0.4, _y, -cos(m) * 0.4)
	var b := _borde(q)
	return _mundo_de(b + (b - q).normalized() * 0.16, _y)


func chorro() -> CPUParticles3D:
	return null


func pistas_accion() -> Array:
	if not hogar.agua.activa():
		return []
	var l: Array = []
	if _al_alcance():
		if helada:
			l.append({"accion": "interactuar", "texto": "Break the ice"})
		else:
			l.append_array(hogar.agua.pistas_de(fuente))
	if not hogar.agua.hay_balde():
		l.append({"accion": "reparar", "texto": "Climb out" if _estoy_dentro() else ("Step on the ice" if helada else ("Get in" if fuente.litros() > _d["litros"] * 0.02 else "Climb in")), "detalle": "" if _al_alcance() or _estoy_dentro() else ("empty" if fuente.litros() <= _d["litros"] * 0.02 else "half empty")})
	return l


func texto_accion() -> String:
	var l := pistas_accion()
	return String(l[0]["texto"]).to_lower() if not l.is_empty() else ""


func usar(_principal) -> void:
	if mundo.subir_bajar.ocupado or not hogar.agua.activa() or not _al_alcance():
		return
	if helada:
		mundo.empezar_tarea(self, "BREAKING THE ICE", 2.2, romper_hielo)
	else:
		hogar.agua.usar(fuente)


func usar_segundo(_principal) -> bool:
	if hogar.agua.hay_balde() or not hogar.agua.activa():
		return false
	if not mundo.subir_bajar.ocupado:
		_saltar(not _estoy_dentro())
	return true


## Meterse de un salto o salir trepando por el borde.
func _saltar(entrar: bool) -> void:
	var sb: Node = mundo.subir_bajar
	var j: CharacterBody3D = mundo.jugador
	var q := _local(j.global_position)
	var b := _borde(q)
	var hacia := (b - q).normalized() if b.distance_to(q) > 0.02 else (-b if entrar else b).normalized()
	var meta := b + hacia * (1.15 if tipo == "cavada" else 0.75) if entrar else b + hacia * 0.62
	if entrar and not Geometry2D.is_point_in_polygon(meta, _poli):
		meta = b * 0.72
	var desde := j.global_position
	var hasta := _mundo_de(meta)
	hasta.y = desde.y
	if not entrar:
		var rayo := PhysicsRayQueryParameters3D.create(_mundo_de(b, _d["alto"] + 0.5), hasta + Vector3(0, _d["alto"] + 0.5, 0), 1)
		if not get_world_3d().direct_space_state.intersect_ray(rayo).is_empty():
			mundo.mostrar_mensaje("Something is in the way there", 1.6)
			return
	sb.ocupado = true
	sb._quieto(j)
	sb._sin_choque(j)
	j.modo = "saltar"
	var rig := PoseSentado.piezas_de(j)
	var y0: float = j.modelo.position.y
	var y1 := 0.0
	if entrar:
		y1 = _y if helada else (maxf(piso(meta), _y - j.agua_comp.FLOTA) if _y > piso(meta) else piso(meta))
	var cima: float = _d["alto"] + (0.42 if entrar else 0.12)
	var n := (hasta - desde).normalized()
	var seg := 0.85 if entrar else 1.15
	SonidoVivo.emitir("hogar/trepar", desde, &"Suspenso", -3.0, 1.0, 12.0)
	await sb._animar(seg, func(u: float, k: float) -> void:
		j.global_position = desde.lerp(hasta, smoothstep(0.12, 0.95, u))
		sb._encarar(j, j.global_position + n, k)
		var sube := smoothstep(0.0, 0.42, u)
		j.modelo.position.y = lerpf(y0, cima, sube) if u < 0.5 else lerpf(cima, y1, pow((u - 0.5) / 0.5, 1.7))
		var aire := smoothstep(0.1, 0.35, u) * (1.0 - smoothstep(0.75, 1.0, u))
		PoseSentado._girar(rig.tronco, Vector3(-0.35 * aire - (0.0 if entrar else 0.4 * (1.0 - u)), 0, 0), k)
		for s in ["izq", "der"]:
			var x := 1.0 if s == "der" else -1.0
			PoseSentado._girar(rig["muslo_" + s], Vector3((1.5 if entrar or s == "der" else 0.7) * aire, 0, x * 0.12), k)
			PoseSentado._girar(rig["rodilla_" + s], Vector3(-1.7 * aire, 0, 0), k)
			PoseSentado._girar(rig["hombro_" + s], Vector3((2.4 if entrar else 0.9) * aire, 0, x * 0.5 * aire), k)
			PoseSentado._girar(rig["codo_" + s], Vector3(0.4, 0, 0), k))
	sb._a_pie(j, rig, hasta)
	j.modelo.position.y = y1
	j.agua_comp._hundido = y1
	j.modo = "andar"
	sb.ocupado = false
	if not entrar:
		return
	if _y > piso(meta) + 0.1 and not helada:
		mundo.agua.salpicar(hasta, 1.5, _y)
		mundo.energia_mundo.ruido(hasta, 9.0)
	elif not helada and y1 < -1.0:
		var dano := randf_range(CAIDA_SECA[0], CAIDA_SECA[1])
		mundo.supervivencia.sumar("salud", -dano)
		mundo.hud.destello_dano()
		mundo.camara_arriba.sacudir(0.3)
		SonidoVivo.emitir("hogar/baldazo", hasta, &"Suspenso", -4.0, 0.6, 16.0)
		mundo.mostrar_mensaje("The pool is empty. You checked with your knees  −%d" % roundi(dano), 3.0)


# ---------------------------------------------------------------- infectados

## Un infectado anda cerca (cavada): devuelve [freno 0..1, altura a la que va el muñeco].
func pisar(e: Node3D, delta: float) -> Array:
	if tipo != "cavada" or fuente == null or not dentro(e.global_position):
		if _dentro.has(e):
			_dentro.erase(e)
		return [1.0, 0.0]
	if helada:
		return [0.8, _y]
	var q := _local(e.global_position)
	var f := piso(q)
	if not _dentro.has(e):
		_dentro[e] = 0.0
		if _y > f + 0.15:
			mundo.agua.salpicar(e.global_position, 1.3, _y)
		else:
			SonidoVivo.emitir("hogar/baldazo", e.global_position, &"Suspenso", -4.0, 0.55, 18.0)
	_dentro[e] += delta
	var freno := ZOMBI_LENTO
	if _dentro[e] < ZOMBI_ATRAPADO and _dentro[e] > 0.9 and _borde(q).distance_to(q) < 0.45:
		# Da contra la pared: resbala hacia el medio y lo vuelve a intentar
		freno = 0.0
		var c := (Vector2(0.4, 0.0) - q).normalized() * delta * 0.8
		e.global_position += global_basis * Vector3(c.x, 0, c.y)
	return [freno, maxf(f, _y - 1.05 + 0.05 * sin(_tiempo * 2.0 + e.get_instance_id() % 7))]  # si es honda, asoma la cabeza

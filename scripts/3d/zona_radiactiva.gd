extends Node3D
## ZONA RADIACTIVA: un sitio contaminado del campo. Cerca de ella el medidor Geiger se vuelve loco
## y te va subiendo la radiación (cuanto más al centro, más). Dentro viven MONSTRUOS RADIACTIVOS.
## Hay tres (las crea el mundo en scripts/3d/mundo_3d.gd, en _crear_zonas_radiactivas):
##   - "vertedero": bidones amarillos con el trébol, tirados y goteando, detrás de la fábrica.
##   - "cisterna": un camión cisterna volcado junto a la carretera del sur, con un charco verde enorme.
##   - "crater": un cráter en el bosque, rodeado de rocas y árboles muertos.
## En el centro de cada una hay pastillas antirradiación (por si te pilla la radiación ahí dentro).

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const DATOS := {
	"vertedero": {"nombre": "RADIOACTIVE DUMP", "frase": "Barrels with the yellow trefoil. The meter won't stop clicking...", "monstruos": 2},
	"cisterna": {"nombre": "THE OVERTURNED TANKER", "frase": "The truck lost its load a long time ago. What spilled out is still glowing.", "monstruos": 3},
	"crater": {"nombre": "THE CRATER", "frase": "Something fell here. Nothing has grown since.", "monstruos": 3},
}
const RADIO := 30.0  # metros hasta donde llega la radiación
const RADIO_VISIBLE := 20.0  # zona quemada que se ve
const INTENSIDAD := 1.6  # radiación por segundo en el centro (el 100 % se llena en ~1 minuto)

var tipo := "vertedero"
var mundo: Node
var cuerpo: StaticBody3D
var monstruos: Array = []
var limpia := false  # has matado a todos: no salen más hasta que te vayas lejos
var _espera := 0.0
var _mat_pintura: Material
var _mat_trebol: StandardMaterial3D
var _mat_verde: StandardMaterial3D
var _mat_charco: ShaderMaterial  # el charco: caldo verde que se pierde en el barro, sin canto
var _luz: OmniLight3D
var _motas: CPUParticles3D
var _brillo := 1.0
var _rnd := RandomNumberGenerator.new()


func construir(p_mundo: Node, p_tipo: String) -> void:
	mundo = p_mundo
	tipo = p_tipo
	add_to_group("zonas_radiactivas")
	_rnd.seed = hash(tipo)
	cuerpo = StaticBody3D.new()
	add_child(cuerpo)
	_mat_pintura = Atrezo.color(Color(0.85, 0.68, 0.12), 0.6, 0.3)
	_mat_trebol = StandardMaterial3D.new()
	_mat_trebol.albedo_texture = load("res://assets/texturas/radiactivo.png")
	_mat_trebol.roughness = 0.7
	_mat_verde = StandardMaterial3D.new()
	_mat_verde.albedo_color = Color(0.35, 0.95, 0.2)
	_mat_verde.emission_enabled = true
	_mat_verde.emission = Color(0.4, 1.0, 0.2)
	_mat_verde.emission_energy_multiplier = 1.6
	_mat_verde.roughness = 0.1
	_mat_charco = ShaderMaterial.new()
	_mat_charco.shader = load("res://shaders/charco_toxico.gdshader")
	_mat_charco.set_shader_parameter("ruido", Manto.ruido())
	_suelo_quemado()
	match tipo:
		"vertedero":
			for i in 14:
				var a := _rnd.randf() * TAU
				var r := _rnd.randf_range(1.0, 9.0)
				_bidon(Vector3(cos(a) * r, 0, sin(a) * r), _rnd.randf() < 0.35)
			for i in 4:
				_charco(Vector3(_rnd.randf_range(-7, 7), 0, _rnd.randf_range(-7, 7)), _rnd.randf_range(0.8, 2.2))
		"cisterna":
			_cisterna()
			_charco(Vector3(4.0, 0, 1.0), 4.0)
			_charco(Vector3(7.5, 0, -1.5), 2.0)
			for i in 5:
				_bidon(Vector3(_rnd.randf_range(-8, 8), 0, _rnd.randf_range(4, 9)), _rnd.randf() < 0.5)
		"crater":
			_crater()
	for i in 5:
		var a := _rnd.randf() * TAU
		Atrezo.arbol_seco(self, Vector3(cos(a), 0, sin(a)) * _rnd.randf_range(12, 19), _rnd.randi())
	_cartel(Vector3(0, 0, RADIO_VISIBLE - 2.0))
	_cartel(Vector3(-RADIO_VISIBLE + 3.0, 0, -4.0))
	# Luz verde y motas que suben (se ve de lejos por la noche)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 2.5, 0)
	luz.omni_range = 18.0
	luz.light_energy = 1.4
	luz.light_color = Color(0.45, 1.0, 0.3)
	add_child(luz)
	_luz = luz
	var motas := CPUParticles3D.new()
	motas.amount = 60
	motas.lifetime = 5.0
	motas.position = Vector3(0, 0.3, 0)
	motas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motas.emission_box_extents = Vector3(12, 0.2, 12)
	motas.direction = Vector3.UP
	motas.spread = 20.0
	motas.gravity = Vector3(0, 0.15, 0)
	motas.initial_velocity_min = 0.2
	motas.initial_velocity_max = 0.5
	var punto := SphereMesh.new()
	punto.radius = 0.035
	punto.height = 0.07
	punto.radial_segments = 6
	punto.rings = 3
	punto.material = _mat_verde
	motas.mesh = punto
	add_child(motas)
	_motas = motas


## Después de ganar la zona se apaga de a poco: k = 1 como siempre, 0 = ya no brilla.
func apagar(k: float) -> void:
	if absf(k - _brillo) < 0.01 and k > 0.0 or k == _brillo:
		return
	_brillo = k
	_luz.light_energy = 1.4 * k
	_luz.visible = k > 0.02
	_motas.emitting = k > 0.35
	_mat_verde.emission_energy_multiplier = 1.6 * maxf(k, 0.05)
	_mat_charco.set_shader_parameter("vivo", k)


func nombre() -> String:
	return DATOS[tipo]["nombre"]


func zona() -> Rect2:
	return Rect2(global_position.x - RADIO_VISIBLE - 4, global_position.z - RADIO_VISIBLE - 4, (RADIO_VISIBLE + 4) * 2, (RADIO_VISIBLE + 4) * 2)


func cerca(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < RADIO


## Radiación por segundo en ese punto (0 fuera de la zona).
func nivel_en(p: Vector3) -> float:
	if absf(p.y - global_position.y) > 3.0:
		return 0.0
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	if d >= RADIO:
		return 0.0
	return INTENSIDAD * pow(1.0 - d / RADIO, 1.5)


## Pastillas y algo de chatarra en el centro (partida nueva).
func poner_objetos() -> void:
	mundo._crear_objeto("r", to_global(Vector3(1.5, 0.05, 2.5)), 2)
	mundo._crear_objeto("h", to_global(Vector3(-2.0, 0.05, 1.0)), 3)


# ---------------------------------------------------------------- monstruos

func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0 or mundo == null or mundo.jugador == null:
		return
	_espera = 1.0
	var d: float = mundo.jugador.global_position.distance_to(global_position)
	monstruos = monstruos.filter(func(m): return is_instance_valid(m))
	if d > 160.0:
		for m in monstruos:
			m.queue_free()
		monstruos.clear()
		limpia = false
		return
	if d < 75.0 and monstruos.is_empty() and not limpia and not mundo.get("intro_activa"):
		for i in DATOS[tipo]["monstruos"]:
			var a := randf() * TAU
			var p := global_position + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 11.0)
			var m: Node3D = mundo.crear_enemigo(p, true)
			m.set_meta("de_zona", true)
			monstruos.append(m)
		return
	if not monstruos.is_empty():
		var vivos := 0
		for m in monstruos:
			if m.salud > 0.0:
				vivos += 1
		if vivos == 0:
			limpia = true


# ---------------------------------------------------------------- dibujo

func _choque(tam: Vector3, centro: Vector3, giro := Vector3.ZERO) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	forma.position = centro
	forma.rotation = giro
	cuerpo.add_child(forma)


func _suelo_quemado() -> void:
	var manto := Manto.de(self)
	manto.disco(Manto.TIERRA, Vector2.ZERO, RADIO_VISIBLE * 0.75)
	for i in 6:
		var a := i * TAU / 6.0 + position.x
		manto.disco(Manto.TIERRA, Vector2(cos(a), sin(a)) * RADIO_VISIBLE * 0.65, RADIO_VISIBLE * (0.28 + 0.1 * sin(a * 3.0)))
	manto.parametros = {"quemado": 1.0}
	manto.tender_en(mundo, self, 0.012)


func _charco(p: Vector3, r: float) -> void:
	var c := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * r * 2.6
	c.mesh = q
	c.material_override = _mat_charco
	c.set_instance_shader_parameter("radio", r)
	c.position = p + Vector3(0, 0.04, 0)
	add_child(c)
	c.scale = Vector3(1.0, 1.0, _rnd.randf_range(0.55, 0.9))
	c.rotation.y = _rnd.randf() * PI
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Bidón amarillo con el trébol (de pie o tumbado, goteando).
func _bidon(p: Vector3, tumbado: bool) -> void:
	var b := Node3D.new()
	b.position = p
	b.rotation.y = _rnd.randf() * TAU
	add_child(b)
	var oxido := Atrezo.color(Color(0.45, 0.28, 0.15), 0.9, 0.3)
	var cuerpo_b := Atrezo.cilindro(b, 0.3, 0.3, 0.88, Vector3(0, 0.44, 0), _mat_pintura if _rnd.randf() < 0.75 else oxido)
	for y in [0.15, 0.73]:
		Atrezo.cilindro(b, 0.315, 0.315, 0.04, Vector3(0, y, 0), oxido)
	var cartel := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	cartel.mesh = q
	cartel.material_override = _mat_trebol
	cartel.position = Vector3(0, 0.45, 0.305)
	b.add_child(cartel)
	if tumbado:
		b.rotation.x = PI / 2.0
		b.position.y = 0.3
		_charco(p + Vector3(_rnd.randf_range(-0.5, 0.5), 0, _rnd.randf_range(0.6, 1.2)), _rnd.randf_range(0.5, 1.0))
	_choque(Vector3(0.6, 0.6, 0.6), p + Vector3(0, 0.3, 0))
	if tumbado:
		cuerpo_b.position = Vector3(0, 0.44, 0)


func _cartel(p: Vector3) -> void:
	var madera := Atrezo.mat("madera_mueble", Color(0.5, 0.42, 0.34), 2.0)
	Atrezo.caja(self, Vector3(0.08, 1.6, 0.08), p + Vector3(0, 0.8, 0), madera)
	var tabla := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.75)
	tabla.mesh = q
	tabla.material_override = _mat_trebol
	tabla.position = p + Vector3(0, 1.45, 0.05)
	add_child(tabla)
	var atras := Atrezo.caja(self, Vector3(0.78, 0.78, 0.03), p + Vector3(0, 1.45, 0.025), madera)
	atras.rotation.z = 0.0
	var letras := Label3D.new()
	letras.text = "DANGER\nRADIOACTIVE"
	letras.font_size = 48
	letras.pixel_size = 0.004
	letras.modulate = Color(0.95, 0.85, 0.2)
	letras.outline_size = 8
	letras.position = p + Vector3(0, 0.78, 0.065)
	load("res://scripts/3d/letrero.gd").ajustar(letras, 0.9)
	Atrezo.caja(self, Vector3(1.0, 0.44, 0.03), p + Vector3(0, 0.78, 0.045), madera)  # tabla propia: antes las letras quedaban en el aire
	add_child(letras)


func _cisterna() -> void:
	var blanco := Atrezo.color(Color(0.78, 0.78, 0.74), 0.5, 0.4)
	var oxido := Atrezo.color(Color(0.42, 0.25, 0.14), 0.9, 0.3)
	var negro := Atrezo.color(Color(0.08, 0.08, 0.08), 0.8)
	var camion := Node3D.new()
	camion.rotation = Vector3(0, 0.3, PI / 2.0 - 0.15)  # volcado de lado
	camion.position = Vector3(0, 1.15, 0)
	add_child(camion)
	Atrezo.cilindro(camion, 1.15, 1.15, 7.0, Vector3(0, 0, 0), blanco, Vector3(PI / 2.0, 0, 0), 24)
	for z in [-3.0, -1.0, 1.0, 3.0]:
		Atrezo.cilindro(camion, 1.18, 1.18, 0.12, Vector3(0, 0, z), oxido, Vector3(PI / 2.0, 0, 0), 24)
	var trebol := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	trebol.mesh = q
	trebol.material_override = _mat_trebol
	trebol.position = Vector3(1.16, 0, 0)
	trebol.rotation.y = PI / 2.0
	camion.add_child(trebol)
	Atrezo.caja(camion, Vector3(2.2, 2.0, 2.0), Vector3(0, -0.1, -4.7), Atrezo.color(Color(0.55, 0.12, 0.1), 0.6, 0.3))
	Atrezo.caja(camion, Vector3(2.0, 0.8, 1.2), Vector3(0, 0.6, -5.2), Atrezo.color(Color(0.15, 0.2, 0.22), 0.2, 0.5))
	for z in [-4.6, -1.5, 2.5]:
		for x in [-1.0, 1.0]:
			Atrezo.cilindro(camion, 0.48, 0.48, 0.35, Vector3(x, -1.1, z), negro, Vector3(0, 0, PI / 2.0), 16)
	_choque(Vector3(2.4, 2.4, 9.5), Vector3(0, 1.15, -0.8), Vector3(0, 0.3, 0))


func _crater() -> void:
	var manto := Manto.de(self)
	manto.disco(Manto.TIERRA, Vector2.ZERO, 7.0)
	manto.parametros = {"quemado": 1.0, "tinte_tierra": Vector3(0.6, 0.6, 0.55)}
	manto.tender_en(mundo, self, 0.022)
	_charco(Vector3(0, 0.02, 0), 3.2)
	for i in 18:
		var a := i * TAU / 18.0 + _rnd.randf_range(-0.1, 0.1)
		Atrezo.roca(self, Vector3(cos(a), 0, sin(a)) * _rnd.randf_range(7.0, 9.0), _rnd.randi())
	# Un trozo de metal retorcido en medio (lo que cayó)
	var metal := Atrezo.color(Color(0.3, 0.32, 0.3), 0.5, 0.8)
	var trozo := Atrezo.caja(self, Vector3(1.6, 0.9, 1.1), Vector3(0.6, 0.3, -0.4), metal, Vector3(0.4, 0.7, 0.3))
	trozo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Atrezo.caja(self, Vector3(0.3, 1.8, 0.2), Vector3(-0.6, 0.7, 0.5), metal, Vector3(0.5, 0.2, -0.6))
	for i in 4:
		_bidon(Vector3(_rnd.randf_range(-5, 5), 0, _rnd.randf_range(-5, 5)), true)

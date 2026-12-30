extends Node3D
## Una ALDEA puesta en el mapa (AL-01): sus piezas, su gente y cómo te tratan. La crea scripts/modulos/aldeas.gd
## con los datos de datos/aldeas.gd.
##
## Cómo te tratan: empiezan desconfiando. Lo que le haces a uno le llega a los demás (un tercio): regalos y charla
## suben la confianza de todos. Amenazar, robar, disparar o matar a uno pone a la aldea entera en tu contra hasta
## que te alejes un buen rato. Con confianza de 40 o más de promedio, salen a pelear contra los infectados por ti.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const APARECER := 150.0  # la gente existe si hay un jugador más cerca que esto
const QUITAR := 220.0
const VER := 420.0  # más lejos no se dibuja
const SE_CONTAGIA := 0.35  # cuánto de lo que siente uno pasa a los demás
const AMIGOS := 40.0
const ATACAN := 30.0  # metros: si están enojados y estás así de cerca, van por ti
const CALMA_LEJOS := 100.0
const CALMA_TIEMPO := 120.0

var mundo: Node3D
var datos := {}
var id := ""
var giro := 0
var hostil := false
var gente := {}  # nombre -> aldeano
var _confianza := {}  # nombre -> lo último que se supo de cada uno
var _muertos := []
var _estorbos: Array[Rect2] = []  # (en coordenadas de la aldea) para no pararse encima de una pieza
var _encargados := 0
var _t := 0.0
var _calma := 0.0
var _fuego: OmniLight3D
var perro: Node3D
var edificios: Array[Node3D] = []  # los levanta scripts/modulos/aldeas.gd (planos: datos/plantas_aldeas.gd)
var vehiculos: Array[Node3D] = []  # los suyos, estacionados (también los pone el módulo)
var union: Node  # encontrarla y unirse: scripts/3d/aldea_union.gd
var rastros: Node3D  # huellas, latas y alambrados hasta la ruta: scripts/3d/aldea_rastros.gd
var alarma := 0.0  # segundos: el perro acaba de ladrarle a un infectado y todos salen a buscarlo


func construir(p_mundo: Node3D, p_datos: Dictionary, p_giro: int) -> void:
	mundo = p_mundo
	datos = p_datos
	id = datos["id"]
	giro = p_giro
	add_to_group("aldeas")
	for i in datos["piezas"].size():
		_poner_pieza(datos["piezas"][i], hash(id) % 1000 + i)
	load("res://scripts/3d/aldea_gestos.gd").precargar(load("res://datos/aldeas.gd").gente().filter(func(p): return p["aldea"] == id))
	union = load("res://scripts/3d/aldea_union.gd").new()
	add_child(union)
	union.preparar(self)
	visible = false  # (la primera revisión la enciende si estás cerca)


func nombre() -> String:
	return datos["nombre"]


func zona_de(d: Dictionary) -> Rect2:
	var lado: float = d["lado"]
	return Rect2(global_position.x - lado / 2.0, global_position.z - lado / 2.0, lado, lado)


func dentro(p: Vector3) -> bool:
	return absf(p.y - global_position.y) < 6.0 and zona_de(datos).has_point(Vector2(p.x, p.z))


func cerca(p: Vector3) -> bool:
	return dentro(p)


## Donde trabaja cada uno, en el mundo.
func puesto_de(persona: Dictionary) -> Vector3:
	var p: Vector2 = persona["puesto"]
	return to_global(Vector3(p.x, 0, p.y))


## ¿Se puede uno parar ahí (no hay una carpa, una mesa...)?
func libre(p: Vector3) -> bool:
	var l := to_local(p)
	for r in _estorbos:
		if r.has_point(Vector2(l.x, l.z)):
			return false
	return true


func confianza_media() -> float:
	var suma := 0.0
	for n in _confianza:
		suma += _confianza[n]
	return suma / maxf(_confianza.size(), 1.0)


func son_amigos() -> bool:
	return not hostil and confianza_media() >= AMIGOS


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if _fuego and visible:
		_fuego.light_energy = 2.2 + sin(Time.get_ticks_msec() / 90.0) * 0.25 + sin(Time.get_ticks_msec() / 37.0) * 0.15
	_t -= delta
	if _t > 0.0 or mundo.jugador == null:
		return
	_t = 1.0
	visible = global_position.distance_to(mundo.jugador.global_position) < VER
	if Red.es_cliente():
		return  # la gente la mueve el anfitrión (scripts/red/red_gente.gd)
	var j := Red.jugador_cercano(global_position)
	if j == null:
		return
	var d := global_position.distance_to(j.global_position)
	if d < APARECER and gente.is_empty() and _encargados == 0 and not mundo.get("intro_activa"):
		_llamar_gente(j)
	elif d > QUITAR and not gente.is_empty():
		_mandar_a_casa()
	alarma = maxf(0.0, alarma - 1.0)
	_ver_como_te_tratan()
	if hostil:
		_enojados(j, d)


func _llamar_gente(j: Node3D) -> void:
	for p in load("res://datos/aldeas.gd").gente():
		if p["aldea"] != id or p["nombre"] in _muertos:
			continue
		_encargados += 1
		Reparto.encargar(_crear.bind(p), Reparto.por_distancia(Reparto.NORMAL, global_position, j))
	if datos.has("perro") and not datos["perro"]["nombre"] in _muertos:
		_encargados += 1
		Reparto.encargar(_crear_perro, Reparto.por_distancia(Reparto.NORMAL, global_position, j))


func _crear_perro() -> void:
	_encargados -= 1
	if not is_inside_tree() or not is_instance_valid(mundo) or is_instance_valid(perro):
		return
	var p: Dictionary = datos["perro"]
	perro = CharacterBody3D.new()
	perro.set_script(load("res://scripts/3d/aldea_perro.gd"))
	perro.preparar(mundo, p["especie"], 0, false, 1)
	perro.aldea = self
	perro.frase = p["frase"]
	mundo.add_child(perro)
	perro.colocar(puesto_de(p), rotation.y + PI)
	perro.ha_muerto.connect(func(_a):
		_muertos.append(p["nombre"])
		ofendida())


func _crear(p: Dictionary) -> void:
	_encargados -= 1
	if not is_inside_tree() or not is_instance_valid(mundo):
		return
	var s := CharacterBody3D.new()
	s.set_script(load(p["guion"]))
	s.position = puesto_de(p)
	s.mundo = mundo
	s.jugador = mundo.jugador
	s.nombre = p["nombre"]
	s.ropa = p["ropa"]
	s.pantalon = p["pantalon"]
	s.sin_gafas = not p["gafas"]
	s.frases = p["frases"]
	s.radio_paseo = 4
	s.aldea = self
	mundo.add_child(s)
	if _confianza.has(p["nombre"]):
		s.confianza = _confianza[p["nombre"]]
	_confianza[p["nombre"]] = s.confianza
	s.enfadado = hostil
	gente[p["nombre"]] = s


func _mandar_a_casa() -> void:
	for n in gente:
		if is_instance_valid(gente[n]) and not gente[n].muerto:
			Reparto.borrar(gente[n])
	gente.clear()
	if is_instance_valid(perro) and perro.esta_vivo():
		Reparto.borrar(perro)
	perro = null


# ---------------------------------------------------------------- cómo te tratan

func _ver_como_te_tratan() -> void:
	var mayor := 0.0  # el cambio más grande de esta vez es el que se comenta por la aldea
	for n in gente.keys():
		var s = gente[n]
		if not is_instance_valid(s) or s.muerto:
			gente.erase(n)
			_confianza.erase(n)
			if not n in _muertos:
				_muertos.append(n)
			continue
		var cambio: float = s.confianza - _confianza.get(n, s.confianza)
		if absf(cambio) > absf(mayor):
			mayor = cambio
		if s.enfadado and not hostil:
			ofendida()
	_ver_si_les_roban()
	var parte := roundi(mayor * SE_CONTAGIA)
	for n in gente:
		var s: Node3D = gente[n]
		if absf(s.confianza - _confianza.get(n, s.confianza)) < absf(parte):
			s.confianza = clampi(s.confianza + parte, -100, 100)
		_confianza[n] = s.confianza


## Llevarse un vehículo suyo sin que te tengan confianza es robar.
func _ver_si_les_roban() -> void:
	if hostil or gente.is_empty() or son_amigos():
		return
	for v in vehiculos:
		if is_instance_valid(v) and v.conducido and dentro(v.global_position) and v.global_position.distance_to(v.origen) > 4.0:
			ofendida()
			return


## Le hiciste algo feo a uno: ahora es con todos.
func ofendida() -> void:
	hostil = true
	_calma = 0.0


func _enojados(j: Node3D, d: float) -> void:
	_calma = _calma + 1.0 if d > CALMA_LEJOS else 0.0
	if _calma > CALMA_TIEMPO:
		hostil = false
		for n in gente:
			gente[n].enfadado = false
			gente[n].furia = 0.0
		return
	for n in gente:
		var s: Node3D = gente[n]
		s.enfadado = true
		if s.furia <= 0.0 and s.ocupado_con == 0:
			var suyo: Node3D = Red.jugador_cercano(s.global_position)
			if s.global_position.distance_to(suyo.global_position) < ATACAN and not _muerto(suyo):
				s.atacar(suyo)


func _muerto(j: Node3D) -> bool:
	return mundo.supervivencia.esta_muerto if j == mundo.jugador else j.get("muerto") == true


# ---------------------------------------------------------------- partida guardada y online

func datos_guardar() -> Dictionary:
	_ver_como_te_tratan()
	return {"pos": global_position, "giro": giro, "hostil": hostil, "muertos": _muertos.duplicate(), "confianza": _confianza.duplicate(), "union": union.guardar()}


func cargar(d: Dictionary) -> void:
	hostil = d.get("hostil", false)
	_muertos = d.get("muertos", []).duplicate()
	_confianza = d.get("confianza", {}).duplicate()
	union.cargar(d.get("union", {}))


# ---------------------------------------------------------------- piezas

func _estorba(pos: Vector2, radio: float) -> void:
	_estorbos.append(Rect2(pos - Vector2.ONE * radio, Vector2.ONE * radio * 2.0))


func _poner_pieza(p: Dictionary, semilla: int) -> void:
	var pos := Vector3(p["pos"].x, 0, p["pos"].y)
	var g := deg_to_rad(p.get("giro", 0.0))
	match p["tipo"]:
		"hoguera":
			_hoguera(pos)
			_estorba(p["pos"], 1.4)
		"tronco":
			var r := Atrezo.raiz(self, pos, g)
			Atrezo.cilindro(r, 0.2, 0.22, 1.9, Vector3(0, 0.2, 0), Atrezo.color(Color(0.3, 0.2, 0.12), 0.95), Vector3(0, 0, PI / 2), 9)
			Atrezo.choque_caja(r, Vector3(1.9, 0.4, 0.4), Vector3(0, 0.2, 0))
			_estorba(p["pos"], 1.1)
		"carpa":
			_carpa(pos, g, p["color"])
			_estorba(p["pos"], 1.9)
		"mastil":
			_mastil(pos, p["color"], p["color2"])
			_estorba(p["pos"], 0.5)
		"cartel":
			_cartel(pos, g, p["texto"])
		"mesa":
			Atrezo.mesa(self, pos, g, semilla)
			_estorba(p["pos"], 1.2)
		"barril":
			Atrezo.barril(self, pos, semilla)
			_estorba(p["pos"], 0.6)
		"cajas":
			Atrezo.cajas(self, pos, semilla)
			_estorba(p["pos"], 1.1)
		"neumaticos":
			Atrezo.neumaticos(self, pos, semilla)
			_estorba(p["pos"], 0.7)
		"valla":  # a lo largo de X
			for i in int(p["largo"]) + 1:
				Atrezo.valla(self, pos + Vector3(i, 0, 0), [false, false, i < p["largo"], i > 0], semilla * 31 + i)
		"pieza":  # un modelo de assets/casas: {"modelo", "choques": [[tamaño, centro]…], "radio": para no pararse encima}
			_modelo(p, pos, g)
			_estorba(p["pos"], p.get("radio", 1.0))
		_:
			if load("res://scripts/3d/aldeas/piezas_consigna.gd").poner(self, p, semilla):
				return
			push_warning("Aldeas: no sé poner la pieza " + str(p["tipo"]))


func _modelo(p: Dictionary, pos: Vector3, g: float) -> void:
	var r := Atrezo.raiz(self, pos, g)
	var m := MeshInstance3D.new()
	m.mesh = Mat.pieza(p["modelo"])
	r.add_child(m)
	for c in p.get("choques", []):
		Atrezo.choque_caja(r, c[0], c[1])


func _hoguera(pos: Vector3) -> void:
	var r := Atrezo.raiz(self, pos)
	var piedra := Atrezo.color(Color(0.42, 0.4, 0.38), 0.95)
	for i in 9:
		var a := i * TAU / 9.0
		Atrezo.esfera(r, 0.16, Vector3(cos(a) * 0.75, 0.08, sin(a) * 0.75), piedra, Vector3(1, 0.65, 0.9))
	var lena := Atrezo.color(Color(0.22, 0.14, 0.08), 0.95)
	for i in 4:
		Atrezo.cilindro(r, 0.07, 0.07, 1.0, Vector3(0, 0.16, 0), lena, Vector3(PI / 2 - 0.35, i * PI / 4, 0), 8)
	var brasa := StandardMaterial3D.new()
	brasa.albedo_color = Color(1, 0.55, 0.15)
	brasa.emission_enabled = true
	brasa.emission = Color(1, 0.45, 0.1)
	brasa.emission_energy_multiplier = 3.0
	Atrezo.esfera(r, 0.3, Vector3(0, 0.06, 0), brasa, Vector3(1, 0.3, 1))
	var llamas := CPUParticles3D.new()
	llamas.amount = 40
	llamas.lifetime = 0.9
	llamas.position.y = 0.2
	llamas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	llamas.emission_sphere_radius = 0.25
	llamas.direction = Vector3.UP
	llamas.spread = 12.0
	llamas.gravity = Vector3(0, 1.2, 0)
	llamas.initial_velocity_min = 0.4
	llamas.initial_velocity_max = 0.9
	llamas.scale_amount_min = 0.6
	llamas.scale_amount_max = 1.3
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0))
	llamas.scale_amount_curve = curva
	var bola := SphereMesh.new()
	bola.radius = 0.09
	bola.height = 0.18
	bola.radial_segments = 6
	bola.rings = 3
	var fuego := StandardMaterial3D.new()
	fuego.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fuego.albedo_color = Color(1, 0.6, 0.2)
	bola.material = fuego
	llamas.mesh = bola
	r.add_child(llamas)
	_fuego = OmniLight3D.new()
	_fuego.position.y = 1.0
	_fuego.omni_range = 13.0
	_fuego.light_color = Color(1, 0.6, 0.3)
	_fuego.shadow_enabled = Ajustes.calidad_alta
	r.add_child(_fuego)
	Atrezo.luz_cercana(_fuego, 60.0)
	Atrezo.choque_cilindro(r, 0.75, 0.5)


func _carpa(pos: Vector3, g: float, color: Color) -> void:
	const ALTO := 1.7
	const MEDIO := 1.3
	const LARGO := 2.8
	var r := Atrezo.raiz(self, pos, g)
	var tela: StandardMaterial3D = Atrezo.color(color, 0.95).duplicate()
	tela.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lado := sqrt(ALTO * ALTO + MEDIO * MEDIO)
	for s in [-1.0, 1.0]:
		Atrezo.caja(r, Vector3(0.03, lado, LARGO), Vector3(s * MEDIO / 2, ALTO / 2, 0), tela, Vector3(0, 0, s * atan2(MEDIO, ALTO)))
	for dato in [[-LARGO / 2 + 0.02, 1.0, tela], [LARGO / 2 - 0.08, 0.75, Atrezo.color(Color(0.04, 0.04, 0.04), 1.0)]]:
		var fondo := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		prisma.size = Vector3(MEDIO * 2.0 * dato[1], ALTO * dato[1], 0.03)
		fondo.mesh = prisma
		fondo.material_override = dato[2]
		fondo.position = Vector3(0, ALTO * dato[1] / 2.0, dato[0])
		r.add_child(fondo)
	Atrezo.cilindro(r, 0.03, 0.03, LARGO + 0.3, Vector3(0, ALTO, 0), Atrezo.color(Color(0.3, 0.2, 0.12)), Vector3(PI / 2, 0, 0), 6)
	Atrezo.choque_caja(r, Vector3(MEDIO * 1.8, ALTO, LARGO), Vector3(0, ALTO / 2, 0))


## La bandera de la aldea: franja del palo de un color con una estrella, y dos franjas.
func _mastil(pos: Vector3, color: Color, color2: Color) -> void:
	var r := Atrezo.raiz(self, pos)
	Atrezo.cilindro(r, 0.05, 0.08, 7.0, Vector3(0, 3.5, 0), Atrezo.color(Color(0.75, 0.74, 0.7), 0.4, 0.5))
	Atrezo.caja(r, Vector3(0.7, 1.4, 0.02), Vector3(0.4, 6.2, 0), Atrezo.color(color2, 0.95))
	Atrezo.caja(r, Vector3(1.4, 0.7, 0.02), Vector3(1.45, 6.55, 0), Atrezo.color(Color(0.92, 0.9, 0.84), 0.95))
	Atrezo.caja(r, Vector3(1.4, 0.7, 0.02), Vector3(1.45, 5.85, 0), Atrezo.color(color, 0.95))
	for s in [1.0, -1.0]:
		_texto(r, "★", Vector3(0.4, 6.2, 0.02 * s), 0.0 if s > 0 else PI, 96, Color(0.95, 0.92, 0.85))
	Atrezo.choque_cilindro(r, 0.1, 7.0)


func _cartel(pos: Vector3, g: float, texto: String) -> void:
	var r := Atrezo.raiz(self, pos, g)
	var madera: Material = Atrezo.mat("madera_mueble", Color(0.72, 0.58, 0.45), 1.5)
	for s in [-1.0, 1.0]:
		var poste := Atrezo.raiz(r, Vector3(s * 3.2, 0, 0))
		Atrezo.cilindro(poste, 0.11, 0.14, 4.4, Vector3(0, 2.2, 0), madera, Vector3.ZERO, 8)
		Atrezo.choque_cilindro(poste, 0.14, 4.4)
	Atrezo.caja(r, Vector3(6.9, 0.18, 0.2), Vector3(0, 4.35, 0), madera)
	Atrezo.caja(r, Vector3(4.6, 1.0, 0.08), Vector3(0, 3.65, 0), madera)
	var rotulos := load("res://scripts/3d/rotulos.gd")
	for s in [1.0, -1.0]:
		var clave := texto if s > 0 or not rotulos.hay(texto + " SALIDA") else texto + " SALIDA"  # la cara de adentro despide
		if rotulos.hay(clave):
			rotulos.poner(r, clave, Vector3(0, 3.65, 0.055 * s), 0.0 if s > 0 else PI, 220.0, 0.01)
		else:
			_texto(r, texto, Vector3(0, 3.62, 0.05 * s), 0.0 if s > 0 else PI, 128, Color(0.93, 0.88, 0.76))


func _texto(padre: Node3D, texto: String, pos: Vector3, g: float, tam: int, color: Color, letra := "Pocalipto-Oeste") -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = load("res://assets/fuentes/%s.ttf" % letra)
	l.font_size = tam
	l.pixel_size = 0.0065
	l.modulate = color
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = pos
	l.rotation.y = g
	padre.add_child(l)

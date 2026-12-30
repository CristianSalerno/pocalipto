extends Node3D
## LA ENERGÍA DEL MUNDO: nafta (surtidores, barriles, bidones) y electricidad (paneles, molinos,
## baterías de casa, enchufes). Coloca todo al cargar, siempre igual con la misma semilla, y lo mueve
## con un temporizador de un segundo.
##   - Cada cosa que cambia tiene una `clave` igual en todas las máquinas, estado() y poner_estado():
##     con eso se guarda la partida (guardar/cargar) y se comparte online (cambiado/recibir, red.gd).
##   - Los vehículos dan: energia, energia_max, tipo_energia() y cargar_energia(cuanto) -> aceptado.

const Piezas = preload("res://scripts/3d/energia/piezas_energia.gd")
const Gasolinera = preload("res://scripts/3d/energia/gasolinera.gd")
const Surtidor = preload("res://scripts/3d/energia/surtidor_3d.gd")
const Barril = preload("res://scripts/3d/energia/barril_nafta.gd")
const Casa = preload("res://scripts/3d/energia/casa_energia.gd")
const Molino = preload("res://scripts/3d/energia/molino_3d.gd")
const Enchufe = preload("res://scripts/3d/energia/enchufe_3d.gd")
const PanelPortatil = preload("res://scripts/3d/energia/panel_portatil.gd")
const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")

const CASAS_BARRIO := 3  # casas del barrio con corriente
const CASAS_PUEBLO := 3
const BARRILES_CAMINO := 10
const RADIO_EXPLOSION := 6.5
const CADENA := 5.0  # un barril hace explotar a los que estén a menos de esto
const CARGA_ENCHUFE := 0.7  # % de celular por segundo junto a un enchufe con corriente
const CARGA_PANEL := 0.25
const DIRECCIONES := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]

var mundo: Node
var nodos := {}  # clave -> surtidor, barril, instalación, enchufe o panel
var casas: Array[Node] = []
var molinos: Array[Node] = []
var bidon_a_medias := 0.0  # litros en el bidón que estás llenando
var nafta_abierta := 0.0  # litros que quedan en el bidón lleno que ya has empezado a echar

# Lo que comparten todas las piezas (se crea una vez, al cargar)
var malla_bombilla: SphereMesh
var mat_bombilla: StandardMaterial3D
var malla_cable: CylinderMesh
var mat_cable: StandardMaterial3D

var _rnd := RandomNumberGenerator.new()
var _minutos := 0.0
var _tics := 0
var _manguera: AudioStreamPlayer3D
var _fuego: GPUParticles3D
var _destello: OmniLight3D
var _corriente := 0.0
var _mirado := -10000


func preparar(p_mundo: Node) -> void:
	mundo = p_mundo
	name = "Energia"
	_rnd.seed = hash("energia_%d" % mundo.semilla_mapa)
	_crear_compartido()
	if mundo.mundo_grande:
		for lugar in get_tree().get_nodes_in_group("lugares"):
			if Gasolinera.es(lugar.tipo):
				_poner_gasolinera(lugar)
			elif lugar.tipo == "granja":
				_poner_granja(lugar)
			elif lugar.tipo == "pueblo":
				_poner_pueblo(lugar)
		_poner_barriles_camino()
	_poner_barrio()
	mundo.reloj.tiempo_pasado.connect(func(m: float) -> void: _minutos += m)
	var reloj := Timer.new()
	reloj.wait_time = 1.0
	reloj.autostart = true
	reloj.timeout.connect(_tic)
	add_child(reloj)


func _crear_compartido() -> void:
	malla_bombilla = SphereMesh.new()
	malla_bombilla.radius = 0.06
	malla_bombilla.height = 0.12
	malla_bombilla.radial_segments = 10
	malla_bombilla.rings = 5
	mat_bombilla = StandardMaterial3D.new()
	mat_bombilla.albedo_color = Color(1.0, 0.85, 0.6)
	mat_bombilla.emission_enabled = true
	mat_bombilla.emission = Color(1.0, 0.75, 0.42)
	mat_bombilla.emission_energy_multiplier = 1.6
	malla_cable = CylinderMesh.new()
	malla_cable.top_radius = 0.014
	malla_cable.bottom_radius = 0.014
	malla_cable.height = 1.0
	malla_cable.radial_segments = 6
	malla_cable.rings = 1
	mat_cable = StandardMaterial3D.new()
	mat_cable.albedo_color = Color(0.06, 0.06, 0.065)
	mat_cable.roughness = 0.7
	_manguera = EfectosFisica.crear_bucle(self, "agua_fuente", 16.0)
	# La explosión: bola de fuego y destello, escondidos hasta que hacen falta
	_destello = OmniLight3D.new()
	_destello.light_color = Color(1.0, 0.6, 0.25)
	_destello.omni_range = 16.0
	_destello.shadow_enabled = false
	_destello.visible = false
	add_child(_destello)
	_fuego = GPUParticles3D.new()
	_fuego.emitting = false
	_fuego.one_shot = true
	_fuego.explosiveness = 0.9
	_fuego.amount = 40
	_fuego.lifetime = 0.9
	_fuego.visibility_aabb = AABB(Vector3(-7, -3, -7), Vector3(14, 14, 14))
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	p.damping_min = 3.0
	p.damping_max = 6.0
	p.gravity = Vector3(0, 2.5, 0)
	p.scale_min = 0.7
	p.scale_max = 1.6
	var rampa := Gradient.new()
	rampa.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	rampa.colors = PackedColorArray([Color(1, 0.9, 0.55, 1), Color(1, 0.5, 0.12, 0.9), Color(0.25, 0.1, 0.05, 0.6), Color(0.05, 0.05, 0.05, 0)])
	var textura_rampa := GradientTexture1D.new()
	textura_rampa.gradient = rampa
	p.color_ramp = textura_rampa
	_fuego.process_material = p
	var redonda := GradientTexture2D.new()
	redonda.fill = GradientTexture2D.FILL_RADIAL
	redonda.fill_from = Vector2(0.5, 0.5)
	redonda.fill_to = Vector2(0.5, 0.0)
	redonda.width = 64
	redonda.height = 64
	var suave := Gradient.new()
	suave.set_color(0, Color.WHITE)
	suave.set_color(1, Color(1, 1, 1, 0))
	redonda.gradient = suave
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = redonda
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 1.5)
	quad.material = m
	_fuego.draw_pass_1 = quad
	add_child(_fuego)


# ---------------------------------------------------------------- colocar

func _apuntar(nodo: Node3D, clave: String) -> void:
	nodo.gestor = self
	nodo.clave = clave
	nodos[clave] = nodo


func _barril(pos: Vector3, clave: String, minimo := 8.0, maximo := 45.0) -> void:
	var b := StaticBody3D.new()
	b.set_script(Barril)
	_apuntar(b, clave)
	b.litros = snappedf(_rnd.randf_range(minimo, maximo), 0.5)
	b.position = pos
	b.rotation.y = _rnd.randf() * TAU
	add_child(b)
	b.preparar()


func _instalacion(pos: Vector3, clave: String, sol: bool, viento_si: bool) -> Node3D:
	var c := Node3D.new()
	c.set_script(Casa)
	_apuntar(c, clave)
	c.con_sol = sol
	c.con_viento = viento_si
	c.bateria = _rnd.randf_range(45.0, 85.0)
	c.position = pos
	add_child(c)
	casas.append(c)
	return c


func _enchufe(pos: Vector3, giro: float, clave: String, instalacion: Node, modelo: String) -> void:
	var e := Node3D.new()
	e.set_script(Enchufe)
	_apuntar(e, clave)
	e.instalacion = instalacion
	e.position = pos
	e.rotation.y = giro
	add_child(e)
	e.preparar(modelo)
	if modelo == "enchufe_pared":  # los de fuera: una bombilla encima
		instalacion.poner_luz(pos + Vector3(0, 1.9, 0) + e.basis.z * 0.12 - instalacion.position, 4.5, 1.0)


func _molino(pos: Vector3, giro: float) -> void:
	var m := Node3D.new()
	m.set_script(Molino)
	m.gestor = self
	m.position = pos
	m.rotation.y = giro
	add_child(m)
	molinos.append(m)


func _poner_gasolinera(lugar: Node3D) -> void:
	var marcas: Dictionary = lugar.marcas_energia
	var tipo: String = lugar.tipo
	var chica := tipo == "gasolinera_chica"
	var inst := _instalacion(lugar.global_position, "casa_" + tipo, not chica, chica)
	var luces: Array = marcas.get("luz", [])
	if not luces.is_empty():
		inst.poner_luz(lugar.global_basis * (luces[0].origin as Vector3), 9.0)
	var surtidores: Array = marcas.get("surtidor", [])
	for i in surtidores.size():
		var s := StaticBody3D.new()
		s.set_script(Surtidor)
		_apuntar(s, "%s_surtidor_%d" % [tipo, i])
		s.instalacion = inst
		# Uno de cada tres está seco (el primero nunca)
		s.litros = 0.0 if i > 0 and _rnd.randf() < 0.35 else snappedf(_rnd.randf_range(25.0, 90.0), 0.5)
		s.transform = lugar.global_transform * (surtidores[i] as Transform3D).orthonormalized()
		add_child(s)
		s.preparar(chica, lugar.modelo_nuevo)
	var barriles: Array = marcas.get("barril", [])
	for i in barriles.size():
		_barril(lugar.to_global(barriles[i].origin), "%s_barril_%d" % [tipo, i], 10.0, 60.0)
	# Cargador en la fachada, al lado de la puerta
	var puertas: Array = marcas.get("puerta", [])
	var puerta: Vector3 = puertas[0].origin if not puertas.is_empty() else Vector3(0.2, 0, -2.0)
	_enchufe(lugar.to_global(Vector3(puerta.x + 1.6, 1.0, puerta.z + 0.13)), lugar.global_rotation.y, tipo + "_enchufe", inst, "cargador_pared")
	if chica:
		_molino(lugar.to_global(Vector3(-11.0, 0, -7.0)), lugar.global_rotation.y)


func _poner_granja(lugar: Node3D) -> void:
	var inst := _instalacion(lugar.to_global(Vector3(-9, 0, -6)), "casa_granja", false, true)
	inst.poner_luz(Vector3(0, 2.7, 0))
	_enchufe(lugar.to_global(Vector3(-7, 0.5, -2 + 0.13)), lugar.global_rotation.y, "granja_enchufe_fuera", inst, "enchufe_pared")
	_enchufe(lugar.to_global(Vector3(-7, 0.4, -2 - 0.13)), lugar.global_rotation.y + PI, "granja_enchufe_dentro", inst, "enchufe_interior")
	_molino(lugar.to_global(Vector3(0, 0, -14)), lugar.global_rotation.y)
	_barril(lugar.to_global(Vector3(14.5, 0, -9.5)), "granja_barril_0", 20.0, 60.0)
	_barril(lugar.to_global(Vector3(13.8, 0, -10.1)), "granja_barril_1", 10.0, 40.0)
	_barril(lugar.to_global(Vector3(-4.2, 0, 8.6)), "granja_barril_2", 5.0, 30.0)


func _poner_pueblo(lugar: Node3D) -> void:
	var quedan := range(lugar.casas.size())
	for n in mini(CASAS_PUEBLO, quedan.size()):
		var i: int = quedan.pop_at(_rnd.randi() % quedan.size())
		var c: Array = lugar.casas[i]
		var casa: Node3D = c[0]
		var frente: float = c[2] / 2.0
		var inst := _instalacion(casa.global_position, "casa_pueblo_%d" % i, true, false)
		inst.poner_luz(Vector3(0, 2.6, 0))
		_enchufe(casa.to_global(Vector3(0, 0.5, frente + 0.125)), casa.global_rotation.y, "pueblo_%d_fuera" % i, inst, "enchufe_pared")
		_enchufe(casa.to_global(Vector3(0, 0.4, frente - 0.145)), casa.global_rotation.y + PI, "pueblo_%d_dentro" % i, inst, "enchufe_interior")
		# Paneles en el faldón de delante (cuelgan del tejado: se funden con él)
		var alto := 3.0 + tan(0.42) * frente / 2.0 + 0.05
		for lado in [-1.0, 1.0]:
			var panel := Piezas.poner(c[3], "panel_solar_techo", Vector3(lado * 1.4, alto, frente / 2.0) + Vector3(0, cos(0.42), sin(0.42)) * 0.08)
			panel.rotation.x = 0.42
	_barril(lugar.to_global(Vector3(-33.0, 0, -9.0)), "pueblo_barril_0")
	_barril(lugar.to_global(Vector3(33.0, 0, 10.0)), "pueblo_barril_1")


## Barriles tirados junto a las carreteras, a menos de 2,5 km del barrio.
func _poner_barriles_camino() -> void:
	var mg: Node = mundo.mundo_grande
	var puestos := 0
	for intento in 200:
		if puestos >= BARRILES_CAMINO:
			break
		var lejos := _rnd.randf_range(-2500.0, 2500.0)
		var lado: float = (mg.ANCHO_CARRETERA / 2.0 + _rnd.randf_range(1.2, 3.5)) * (1.0 if _rnd.randf() < 0.5 else -1.0)
		var a_lo_ancho := _rnd.randf() < 0.5
		var lista = mg.carreteras_x if a_lo_ancho else mg.carreteras_z
		if lista.is_empty():
			continue
		var via: float = lista[_rnd.randi() % lista.size()]
		var p := Vector3(mg.centro.x + lejos, 0, via + lado) if a_lo_ancho else Vector3(via + lado, 0, mg.centro.z + lejos)
		if absf(p.x - mg.centro.x) > mg.MEDIO_MUNDO - 50.0 or absf(p.z - mg.centro.z) > mg.MEDIO_MUNDO - 50.0:
			continue
		if p.x > -4 and p.z > -4 and p.x < mundo.tamano_mapa.x + 4 and p.z < mundo.tamano_mapa.y + 4:
			continue  # dentro del barrio, no
		if mg.bioma(p.x, p.z) == "lago" or mg._reservado(p.x, p.z, 4.0) or mg.en_carretera(p.x, p.z, 0.6) or (mg.costa and mg.costa.impide(p.x, p.z)):
			continue
		p.y = mg.altura(p.x, p.z)
		_barril(p, "camino_barril_%d" % puestos, 0.0, 35.0)
		puestos += 1


## Casas del barrio: paneles en el techo, luz y un enchufe a cada lado de la misma pared.
func _poner_barrio() -> void:
	var techos := get_tree().get_nodes_in_group("techos")
	var puestas := 0
	while puestas < CASAS_BARRIO and not techos.is_empty():
		var techo: Node3D = techos.pop_at(_rnd.randi() % techos.size())
		if techo.interior.size() < 12:
			continue
		var opciones := []
		var suma := Vector2.ZERO
		for c in techo.interior:
			suma += Vector2(c) + Vector2(0.5, 0.5)
			if mundo._letra(c.x, c.y) != ".":
				continue
			for d in DIRECCIONES:
				if mundo._letra(c.x + d.x, c.y + d.y) == "#" and mundo.casilla_de_fuera_libre(c + d * 2):
					opciones.append([c, d])
		if opciones.is_empty():
			continue
		var elegida: Array = opciones[_rnd.randi() % opciones.size()]
		var hacia: Vector2i = elegida[1]
		var centro: Vector2 = suma / techo.interior.size()
		var clave := "barrio_%d" % puestas
		var inst := _instalacion(Vector3(centro.x, 0, centro.y), "casa_" + clave, true, false)
		# La luz, en la casilla más centrada que no toque ninguna pared
		var mejor: Vector2 = Vector2(elegida[0]) + Vector2(0.5, 0.5)
		for c in techo.interior:
			var q := Vector2(c) + Vector2(0.5, 0.5)
			var libre := DIRECCIONES.all(func(d: Vector2i) -> bool: return mundo._letra(c.x + d.x, c.y + d.y) != "#")
			if mundo._letra(c.x, c.y) == "." and libre and (mejor == Vector2(elegida[0]) + Vector2(0.5, 0.5) or q.distance_to(centro) < mejor.distance_to(centro)):
				mejor = q
		inst.poner_luz(Vector3(mejor.x - centro.x, 2.6, mejor.y - centro.y))
		var pared: Vector2 = Vector2(elegida[0] + hacia) + Vector2(0.5, 0.5)
		var giro := atan2(float(hacia.x), float(hacia.y))
		var afuera := Vector3(hacia.x, 0, hacia.y)
		_enchufe(Vector3(pared.x, 0.5, pared.y) + afuera * 0.125, giro, clave + "_fuera", inst, "enchufe_pared")
		_enchufe(Vector3(pared.x, 0.4, pared.y) - afuera * 0.125, giro + PI, clave + "_dentro", inst, "enchufe_interior")
		# Paneles en el trozo de techo más grande
		var grande := Rect2i()
		for r in techo.rectangulos():
			if (r as Rect2i).get_area() > grande.get_area():
				grande = r
		var medio := Vector2(grande.position) + Vector2(grande.size) / 2.0
		for lado in ([-1.0, 1.0] if grande.size.x >= 6 else [0.0]):
			var panel := Piezas.poner(techo, "panel_solar_techo", Vector3(medio.x + lado * 1.4, techo.ALTO + techo.GROSOR, medio.y))
			for mi in panel.find_children("*", "MeshInstance3D", true, false):
				techo.sombras.append([mi, mi.cast_shadow, mi.layers])
		puestas += 1


## Objetos nuevos por el mundo. `nueva` = partida nueva; si no, solo lo que antes no existía.
func poner_objetos(nueva: bool) -> void:
	for lugar in get_tree().get_nodes_in_group("lugares"):
		if Gasolinera.es(lugar.tipo):
			Gasolinera.poner_objetos(lugar, not nueva)
		elif lugar.tipo == "granja":
			for o in [["n", Vector3(12.8, 0.05, -8.6), 1], ["o", Vector3(13.6, 0.05, -8.0), 1], ["y", Vector3(6.5, 0.05, -9.0), 1],
					["w", Vector3(-0.2, 0.05, 6.4), 1], ["x", Vector3(7.0, 0.05, 1.0), 1], ["q", Vector3(-6.0, 0.05, -8.0), 1]]:
				mundo._crear_objeto(o[0], lugar.to_global(o[1]), o[2])
		elif lugar.tipo == "pueblo":
			for o in [["o", Vector3(-32.0, 0.05, -8.4), 1], ["z", Vector3(32.2, 0.05, 9.2), 1], ["d", Vector3(31.4, 0.05, 9.6), 1], ["q", Vector3(1.8, 0.05, 13.0), 1], ["y", Vector3(32.0, 0.05, 11.0), 1]]:
				mundo._crear_objeto(o[0], lugar.to_global(o[1]), o[2])
	if mundo.fabrica:
		for o in [["z", Vector3(4.0, 0.05, 3.0)], ["h", Vector3(4.8, 0.05, 3.4)], ["y", Vector3(-5.0, 0.05, 3.2)]]:
			mundo._crear_objeto(o[0], mundo.fabrica.to_global(o[1]), 1)
	# En el barrio, junto a las casas con corriente: un bidón vacío, un kit y un panel
	var cosas := ["o", "x", "q"]
	for i in cosas.size():
		var e: Node3D = nodos.get("barrio_%d_%s" % [i, "fuera" if i == 0 else "dentro"])
		if e:
			var p := e.global_position + e.global_basis.z * 0.5
			p.y = 0.05
			mundo._crear_objeto(cosas[i], p, 1)


## El patio de pruebas (scripts/3d/patio_vehiculos.gd): surtidores, cargadores y barriles donde diga.
## Devuelve la instalación que les da corriente.
func poner_patio(surtidores: Array, enchufes: Array, molino: Vector3) -> Node3D:
	var inst := _instalacion(molino, "casa_patio", true, true)
	for i in surtidores.size():
		var s := StaticBody3D.new()
		s.set_script(Surtidor)
		_apuntar(s, "patio_surtidor_%d" % i)
		s.instalacion = inst
		s.position = surtidores[i]
		add_child(s)
		s.preparar(false, false)
	for i in enchufes.size():
		_enchufe(enchufes[i], 0.0, "patio_enchufe_%d" % i, inst, "cargador_pared")
	_molino(molino, 0.0)
	rellenar_patio(surtidores.size())
	return inst


## Todo lleno otra vez (el patio lo pide cada poco: ahí la nafta y la corriente no se acaban).
func rellenar_patio(cuantos: int) -> void:
	nodos["casa_patio"].bateria = 100.0
	for i in cuantos:
		var s: Node = nodos.get("patio_surtidor_%d" % i)
		if is_instance_valid(s):
			s.litros = 90.0


# ---------------------------------------------------------------- cada segundo

func sol() -> float:
	return clampf(mundo.reloj.luz_del_dia() * (1.0 - 0.7 * mundo.clima.valor("nubes")), 0.0, 1.0)


func viento() -> float:
	return clampf(MundoVivo.viento_fuerza, 0.0, 1.0)


func _manda() -> bool:
	return not Red.es_cliente()


func _tic() -> void:
	_tics += 1
	var s := sol()
	var v := viento()
	var pasos := ceili(_minutos / 30.0)  # al dormir pasan horas de golpe: de media en media hora
	for c in casas:
		for i in pasos:
			c.pasar(_minutos / pasos, s, v)
	_minutos = 0.0
	var donde: Vector3 = mundo.jugador.global_position
	var es_noche: bool = mundo.reloj.luz_del_dia() < 0.35
	for c in casas:
		c.actualizar_luz(es_noche, donde)
	for m in molinos:
		m.revisar(donde)
	var manda := _manda()
	for e in get_tree().get_nodes_in_group("enchufes"):
		e.pasar(1.0, manda)
	for p in get_tree().get_nodes_in_group("paneles_portatiles"):
		p.pasar(1.0, manda)
	if manda and Red.activa():
		if _tics % 15 == 0:
			var d := {}
			for c in casas:
				d[c.clave] = c.bateria
			Red.energia_cambiada("casas", d)
		if _tics % 5 == 0:
			for e in get_tree().get_nodes_in_group("enchufes"):
				if e.vehiculo:
					cambiado(e)


# ---------------------------------------------------------------- vehículos y celular

## El vehículo (o bici) más cercano a `pos` que use esa energía ("nafta" o "electrica").
func vehiculo_cerca(pos: Vector3, alcance: float, tipo: String, tambien_llenos := false) -> Node3D:
	var mejor: Node3D = null
	var mejor_d := alcance
	for v in _con_energia():
		if v.tipo_energia() != tipo or (not tambien_llenos and v.energia >= v.energia_max - 0.05):
			continue
		var d: float = v.global_position.distance_to(pos)
		if d < mejor_d:
			mejor_d = d
			mejor = v
	return mejor


## El mismo vehículo que en la otra máquina (o en la partida): por nombre y, si no, por sitio.
func vehiculo_llamado(nombre: String, pos: Vector3, cerca_de: Vector3) -> Node3D:
	var parecido: Node3D = null
	for v in _con_energia():
		if v.tipo_energia() != "electrica" or v.global_position.distance_to(cerca_de) > Enchufe.SE_SUELTA:
			continue
		if String(v.name) == nombre:
			return v
		if v.global_position.distance_to(pos) < 1.5:
			parecido = v
	return parecido


func _con_energia() -> Array:
	var lista := []
	for grupo in ["vehiculos", "bicis"]:
		for v in get_tree().get_nodes_in_group(grupo):
			if v.has_method("tipo_energia") and v.has_method("cargar_energia") and not v.is_queued_for_deletion():
				lista.append(v)
	return lista


## % de celular por segundo que se carga estando en `pos` (0 = aquí no hay corriente).
func corriente_cerca(pos: Vector3) -> float:
	var ahora := Time.get_ticks_msec()
	if ahora - _mirado < 500:
		return _corriente
	_mirado = ahora
	_corriente = 0.0
	for e in get_tree().get_nodes_in_group("enchufes"):
		if e.global_position.distance_to(pos) < 1.7 and e.con_corriente():
			_corriente = CARGA_ENCHUFE
			return _corriente
	for p in get_tree().get_nodes_in_group("paneles_portatiles"):
		if p.global_position.distance_to(pos) < PanelPortatil.ALCANCE_CELULAR:
			_corriente = CARGA_PANEL * sol() if sol() > 0.05 else 0.0
	return _corriente


## Echa nafta de un bidón lleno de la mochila en un vehículo. Devuelve los litros que han entrado
## (0 = no tienes bidón o no cabe). Lo que sobra queda en el bidón para la próxima vez.
func echar_bidon(vehiculo: Node) -> float:
	if mundo.mochila.cantidad("Fuel Canski") <= 0 or not vehiculo.has_method("cargar_energia") or vehiculo.tipo_energia() != "nafta":
		return 0.0
	if nafta_abierta <= 0.0:
		nafta_abierta = Barril.BIDON
	var entra: float = vehiculo.cargar_energia(nafta_abierta)
	nafta_abierta -= entra
	if nafta_abierta <= 0.05:
		nafta_abierta = 0.0
		mundo.mochila.quitar("Fuel Canski", 1)
		mundo.mochila.anadir("o", 1)
	if entra > 0.0 and mundo.efectos:
		mundo.efectos.sonar("agua_fuente", vehiculo.global_position, 0.5, 0.8)
	return entra


## Objetos de la mochila que se usan sobre el mundo ("poner" en datos/objetos.gd).
func usar_objeto(que: String) -> void:
	if que == "panel":
		poner_panel()
	elif que == "nafta":
		var v := vehiculo_cerca(mundo.jugador.global_position, 4.0, "nafta")
		if v == null:
			mundo.ventana_inventario.mostrar_nota("No vehicle close by that needs fuel")
			return
		mundo.ventana_inventario.mostrar_nota("Poured %.1f L into the tank" % echar_bidon(v))


# ---------------------------------------------------------------- panel portátil

func poner_panel() -> void:
	var j: Node3D = mundo.jugador
	if mundo.coche_actual or mundo.bici_actual or mundo.a_cubierto():
		mundo.ventana_inventario.mostrar_nota("It needs open ground under the sky")
		return
	if mundo.mochila.quitar("Solar Panelski", 1) < 1:
		return
	var pos := j.global_position + Vector3(-sin(j.mirando), 0, -cos(j.mirando)) * 0.9
	pos.y = MundoVivo.altura(pos)
	var quien := multiplayer.get_unique_id() if Red.activa() else 1
	var n := 0
	while nodos.has("panel_%d_%d" % [quien, n]):
		n += 1
	var p := _crear_panel("panel_%d_%d" % [quien, n], [pos, j.mirando])
	mundo.ventana_inventario.mostrar_nota("Solar panel set up" if sol() > 0.05 else "Solar panel set up. It will charge when the sun is out")
	cambiado(p)


func _crear_panel(clave: String, v: Array) -> Node3D:
	var p := Node3D.new()
	p.set_script(PanelPortatil)
	_apuntar(p, clave)
	add_child(p)
	p.poner_estado(v)
	return p


func recoger_panel(p: Node3D) -> void:
	if mundo.mochila.anadir("q", 1) < 1:
		mundo.mostrar_mensaje(mundo.mochila.motivo_lleno("q"), 2.0)
		return
	Red.energia_cambiada(p.clave, null)
	_quitar_panel(p.clave)


func _quitar_panel(clave: String) -> void:
	if nodos.has(clave):
		var p: Node = nodos[clave]
		nodos.erase(clave)
		p.remove_from_group("interactuables")
		p.remove_from_group("paneles_portatiles")
		p.queue_free()


# ---------------------------------------------------------------- ruido, disparos y explosiones

func sonar_manguera(pos: Vector3, sigue: bool, delta: float) -> void:
	if sigue:
		_manguera.global_position = pos + Vector3(0, 0.8, 0)
		EfectosFisica.ajustar_bucle(_manguera, 0.45, 0.8, delta)
	else:
		_manguera.stop()
		_manguera.volume_db = -80.0


## Los infectados que lo oigan van hacia allí. Con un invitado, se lo dice al anfitrión.
func ruido(pos: Vector3, radio: float) -> void:
	if not _manda():
		Red.energia_cambiada("ruido", [pos, radio])
		return
	radio *= 1.0 - 0.3 * mundo.clima.valor("lluvia")
	for e in preload("res://scripts/3d/animales/blancos.gd").todos(get_tree()):
		if e.get("remoto") or not e.has_method("oir_grunido"):
			continue
		var d := Vector2(e.global_position.x - pos.x, e.global_position.z - pos.z).length()
		if d < radio:
			e.oir_grunido(pos, randf_range(0.3, 1.0) + d * 0.05)


## Desde mundo.disparar(): si hay un barril en la línea de tiro (y nada delante), explota.
## Devuelve dónde acaba la bala.
func disparo(origen: Vector3, delante: Vector3, fin: Vector3, hasta: float) -> Vector3:
	var mejor: Node3D = null
	var mejor_d := hasta
	for b in get_tree().get_nodes_in_group("barriles_nafta"):
		if b.rota:
			continue
		var hacia: Vector3 = b.global_position - origen
		var subida := absf(hacia.y)
		hacia.y = 0.0
		var d := hacia.length()
		if d > mejor_d or d < 0.3 or subida > 3.0:
			continue
		# Hay que apuntarle: 0,45 m de margen a cada lado, más un poco con la distancia
		if hacia.dot(delante) <= 0.0 or absf(hacia.cross(delante).y) > 0.45 + d * 0.04:
			continue
		var rayo := PhysicsRayQueryParameters3D.create(origen + Vector3(0, 1.0, 0), b.global_position + Vector3(0, 0.6, 0), 1)
		rayo.exclude = [mundo.jugador.get_rid(), b.get_rid()]
		if not get_world_3d().direct_space_state.intersect_ray(rayo).is_empty():
			continue
		mejor = b
		mejor_d = d
	if mejor == null:
		_a_la_nafta(fin, 0.25)
		return fin
	mejor.reventar.call_deferred()
	return mejor.global_position + Vector3(0, 0.6, 0)


## `origina` = ha empezado en esta máquina: es la que hace daño a infectados, vehículos y obras, y
## la que sigue la cadena. A cada jugador lo hiere su propia máquina.
func explotar(pos: Vector3, origina: bool) -> void:
	_fuego.global_position = pos
	_fuego.restart()
	_destello.global_position = pos + Vector3(0, 0.8, 0)
	_destello.light_energy = 9.0
	_destello.visible = true
	var t := create_tween()
	t.tween_property(_destello, "light_energy", 0.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void: _destello.visible = false)
	if mundo.efectos:
		mundo.efectos.chispas(pos, Vector3.UP, 1.0)
		mundo.efectos.polvo(pos, 1.0, Color(0.08, 0.075, 0.07))
		mundo.efectos.polvo(pos + Vector3(0, 1.0, 0), 1.0, Color(0.12, 0.11, 0.1))
		mundo.efectos.sonar("motor_explosion", pos, 1.0, 0.7)
		mundo.efectos.sonar("choque_auto_fuerte_1", pos, 0.9, 0.6)
	var lejos: float = mundo.jugador.global_position.distance_to(pos)
	if lejos < 40.0:
		mundo.camara_arriba.sacudir(clampf(1.0 - lejos / 40.0, 0.1, 0.9))
	if lejos < RADIO_EXPLOSION:
		mundo.jugador_herido(80.0 * (1.0 - lejos / RADIO_EXPLOSION), pos, "explosion")
	if not origina:
		return
	ruido(pos, 50.0)
	var tocados := get_tree().get_nodes_in_group("enemigos")
	for r in get_tree().get_nodes_in_group("rivales"):
		if not r in tocados:
			tocados.append(r)
	tocados.append_array(get_tree().get_nodes_in_group("animales") + get_tree().get_nodes_in_group("mascotas"))
	for e in tocados:
		var d: float = e.global_position.distance_to(pos)
		if d < RADIO_EXPLOSION and e.has_method("recibir_golpe"):
			e.recibir_golpe(160.0 * (1.0 - d / (RADIO_EXPLOSION + 2.0)), pos)
	for v in get_tree().get_nodes_in_group("vehiculos"):
		var d: float = v.global_position.distance_to(pos)
		if d < RADIO_EXPLOSION and v.has_method("recibir_dano"):
			v.recibir_dano(60.0 * (1.0 - d / (RADIO_EXPLOSION + 1.0)), pos)
	for grupo in ["construcciones", "puertas"]:
		for c in get_tree().get_nodes_in_group(grupo):
			if c.global_position.distance_to(pos) < 4.0 and c.has_method("recibir_dano"):
				c.recibir_dano(60.0)
	get_tree().create_timer(0.25).timeout.connect(_cadena.bind(pos))


## Un tiro o una explosión junto a un charco de nafta lo prende (modulos/nafta.gd).
func _a_la_nafta(pos: Vector3, margen: float) -> void:
	var nafta: Node = mundo.modulo("nafta")
	if nafta:
		nafta.prender_cerca(pos, margen)


func _cadena(pos: Vector3) -> void:
	_a_la_nafta(pos, 4.0)
	for b in get_tree().get_nodes_in_group("barriles_nafta"):
		if not b.rota and b.litros >= 1.0 and b.global_position.distance_to(pos) < CADENA:
			b.reventar()
			return  # de uno en uno: el siguiente lo hace explotar este


# ---------------------------------------------------------------- online y partida

## Algo ha cambiado aquí: que lo sepan los demás (ver Red.energia_cambiada).
func cambiado(nodo: Node) -> void:
	Red.energia_cambiada(nodo.clave, nodo.estado())


## Llega de otra máquina.
func recibir(clave: String, estado: Variant) -> void:
	if clave == "ruido":
		if _manda():
			ruido(estado[0], estado[1])
	elif clave == "casas":
		for c in estado:
			if nodos.has(c):
				nodos[c].poner_estado(estado[c])
	elif estado == null:
		_quitar_panel(clave)
	elif nodos.has(clave):
		nodos[clave].poner_estado(estado)
	elif clave.begins_with("panel_"):
		_crear_panel(clave, estado)


## Todo lo compartido (partida guardada y quien entra online), más lo tuyo (los bidones a medias).
func guardar() -> Dictionary:
	var d := {}
	for clave in nodos:
		d[clave] = nodos[clave].estado()
	return {"nodos": d, "bidones": [bidon_a_medias, nafta_abierta]}


## `lo_mio` = false cuando el estado viene del anfitrión.
func cargar(d: Dictionary, lo_mio := true) -> void:
	var guardados: Dictionary = d.get("nodos", {})
	for clave in guardados:
		if nodos.has(clave):
			nodos[clave].poner_estado(guardados[clave], true)
		elif String(clave).begins_with("panel_"):
			_crear_panel(clave, guardados[clave])
	if lo_mio and d.has("bidones"):
		bidon_a_medias = d["bidones"][0]
		nafta_abierta = d["bidones"][1]

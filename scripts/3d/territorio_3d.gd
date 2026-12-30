extends Node3D
## TERRITORIO DE UN GRUPO RIVAL (PS-04). Lo crea el mundo (scripts/3d/mundo_3d.gd, en
## _crear_territorios) con los datos de datos/grupos_rivales.gd.
##
## Qué hay:
##   - El CAMPAMENTO en el centro: hoguera, tiendas de campaña, una empalizada de estacas,
##     barriles, neumáticos, el estandarte del grupo y dos cajas con su botín (E: registrar).
##   - BANDERAS con el color del grupo marcando el borde del territorio (un círculo de unos 70 m).
##   - Los GUARDIAS (scripts/3d/rival_3d.gd), que salen cuando te acercas.
##
## Cómo se portan:
##   1. Entras en su territorio: te sale un aviso abajo.
##   2. Un guardia te ve: te grita que te vayas. Tienes unos segundos.
##   3. Si sigues dentro (o le pegas a alguno), todo el grupo va a por ti.
##   4. Si te alejas mucho, se calman y vuelven al campamento.
##
## Asaltos a tu base: a partir de cierto día, cada pocos días (de día, a una hora al azar),
## mandan a unos cuantos a por tu casa del barrio. Entran por el lado del barrio que da a su
## campamento, rompen barricadas y puertas como la horda, y pelean contigo y con tus aliados.
##
## Cada miembro que matas es uno menos (también los asaltantes). Si acabas con todos,
## el grupo desaparece: su territorio queda libre y ya no te atacan.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Letrero = preload("res://scripts/3d/letrero.gd")
const Rotulos := preload("res://scripts/3d/rotulos.gd")
const RADIO_CAMPAMENTO := 16.0  # zona sin árboles del campamento
const DISTANCIA_APARECER := 150.0  # los guardias salen cuando estás a esta distancia
const DISTANCIA_QUITAR := 230.0  # ...y se quitan (si no te persiguen) cuando te alejas más
const SEGUNDOS_PARA_IRSE := 7.0  # desde que te avisan hasta que te atacan
const CALMA := 45.0  # metros fuera del territorio a los que dejan de perseguirte
const HORA_ASALTO_MIN := 9.5
const HORA_ASALTO_MAX := 16.5

var mundo: Node
var datos := {}
var id := ""
var radio := 70.0
var efectivos := 0  # los que le quedan vivos
var derrotado := false
var ultimo_ataque := 0  # día del último asalto a tu base
var hora_asalto := 12.0  # hora del próximo asalto (se elige al azar)
var hostil := false  # van a por ti
var guardias: Array = []
var asaltantes: Array = []
var _alerta := -1.0  # segundos desde el aviso (-1 = no te han avisado)
var _avisado_ultimo := false
var _dentro_antes := false
var _espera := 0.0
var _banderas: Array[Node3D] = []
var _fuego: OmniLight3D
var _llamas: CPUParticles3D
var _rnd := RandomNumberGenerator.new()
var _mat_tela: StandardMaterial3D


func construir(p_mundo: Node, p_datos: Dictionary) -> void:
	mundo = p_mundo
	datos = p_datos
	id = datos["id"]
	radio = datos["radio"]
	efectivos = datos["miembros"]
	add_to_group("territorios")
	_rnd.seed = hash(id) + int(global_position.x)
	_mat_tela = StandardMaterial3D.new()
	_mat_tela.albedo_color = datos["panuelo"]
	_mat_tela.roughness = 0.95
	_mat_tela.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_tela.backlight_enabled = true  # con el sol detrás, la bandera deja pasar luz
	_mat_tela.backlight = _mat_tela.albedo_color * 0.4
	_campamento()
	_banderas_del_borde()
	_elegir_hora_asalto()


func nombre() -> String:
	return datos["nombre"]


## Zona del campamento (ahí no salen árboles).
func zona() -> Rect2:
	var r := RADIO_CAMPAMENTO + 4.0
	return Rect2(global_position.x - r, global_position.z - r, r * 2.0, r * 2.0)


func dentro(p: Vector3) -> bool:
	return absf(p.y - global_position.y) < 3.0 and Vector2(p.x - global_position.x, p.z - global_position.z).length() < radio


func cerca(p: Vector3) -> bool:
	return dentro(p)


## Hacia dónde está, visto desde el barrio ("norte", "sureste"...).
func rumbo_desde(p: Vector3) -> String:
	var a := rad_to_deg(atan2(global_position.x - p.x, -(global_position.z - p.z)))  # 0 = norte, 90 = este
	var nombres := ["north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest"]
	return nombres[posmod(roundi(a / 45.0), 8)]


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if mundo == null or mundo.jugador == null:
		return
	if _fuego:
		_fuego.light_energy = 2.2 + sin(Time.get_ticks_msec() / 90.0) * 0.25 + sin(Time.get_ticks_msec() / 37.0) * 0.15
	if derrotado:
		return
	guardias = guardias.filter(func(g): return is_instance_valid(g) and g.is_in_group("rivales"))
	asaltantes = asaltantes.filter(func(g): return is_instance_valid(g) and g.is_in_group("rivales"))
	_entrar_y_salir()
	if Red.es_cliente():
		return  # (online) lo demás lo decide el anfitrión: scripts/red/red_rivales.gd
	_comprobar_asalto()
	var j: Node3D = Red.jugador_cercano(global_position)  # (online) el que esté más cerca de los que juegan
	var muerto: bool = j.get("muerto") == true if j != mundo.jugador else mundo.supervivencia.esta_muerto
	var p: Vector3 = j.global_position
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	_espera -= delta
	if _espera <= 0.0:
		_espera = 1.0
		if d > DISTANCIA_QUITAR and not hostil:
			for g in guardias:
				g.remove_from_group("enemigos")
				g.remove_from_group("rivales")
				g.queue_free()
			guardias.clear()
		elif d < DISTANCIA_APARECER and guardias.is_empty() and not mundo.get("intro_activa"):
			_poner_guardias()
	# Entrar y salir del territorio
	var esta: bool = dentro(p) and not muerto
	# Avisar, y si no te vas, atacar
	if hostil:
		if d > radio + CALMA or muerto:
			_calmarse()
	elif esta and not guardias.is_empty():
		if _alerta < 0.0:
			for g in guardias:
				if g.global_position.distance_to(p) < g.VISTA_AVISO:
					_alerta = 0.0
					_avisar()
					Red.extra.rivales.paso(self, "aviso")
					break
		else:
			_alerta += delta
			# La segunda vez que te pillan, tienen menos paciencia
			var limite := SEGUNDOS_PARA_IRSE * (0.5 if _avisado_ultimo else 1.0)
			if _alerta > limite:
				ponerse_hostil()
	elif not esta and _alerta >= 0.0:
		_alerta = -1.0
		_avisado_ultimo = true


## Entrar y salir del territorio lo mira cada uno en su ordenador.
func _entrar_y_salir() -> void:
	var esta: bool = dentro(mundo.jugador.global_position) and not mundo.supervivencia.esta_muerto
	if esta and not _dentro_antes:
		mundo.mostrar_mensaje("You're entering the territory of %s" % nombre(), 3.0)
	elif not esta and _dentro_antes and not hostil:
		mundo.mostrar_mensaje("You're leaving the territory of %s" % nombre(), 2.5)
	_dentro_antes = esta


func _avisar() -> void:
	if not Red.activa() or dentro(mundo.jugador.global_position):
		mundo.mostrar_mensaje(_quien() + ": «" + datos["aviso"] + "»", 4.5)


## (invitado) Lo que cuenta el anfitrión de este grupo.
func paso_de_red(que: String, dato: Array) -> void:
	match que:
		"aviso":
			_avisar()
		"hostil":
			hostil = true
			_gritar_que_vienen()
		"calma":
			hostil = false
		"quedan":
			_quedan(dato[0])
		"derrota":
			efectivos = 0
			if not derrotado:
				_derrotar()
		"asalto":
			_anunciar_asalto(dato[0], dato[1])


func _quien() -> String:
	return nombre().to_upper().trim_prefix("THE ").trim_suffix("S")  # "THE CROWS" -> "CROW"


## Todo el grupo va a por ti.
func ponerse_hostil() -> void:
	if hostil or derrotado:
		return
	hostil = true
	_alerta = -1.0
	for g in guardias:
		g.atacar()
	_gritar_que_vienen()
	Red.extra.rivales.paso(self, "hostil")


func _gritar_que_vienen() -> void:
	var p: Vector3 = mundo.jugador.global_position
	if not Red.activa() or Vector2(p.x - global_position.x, p.z - global_position.z).length() < radio + CALMA:
		mundo.mostrar_mensaje("%s are coming for you!" % nombre(), 3.0)


func _calmarse() -> void:
	hostil = false
	_alerta = -1.0
	Red.extra.rivales.paso(self, "calma")
	for g in guardias:
		g.volver_a_su_sitio()


func _poner_guardias() -> void:
	var cuantos := mini(datos["guardias"], efectivos - asaltantes.size())
	for i in cuantos:
		var a := i * TAU / maxf(cuantos, 1) + _rnd.randf_range(-0.3, 0.3)
		var pos := global_position + Vector3(cos(a), 0, sin(a)) * _rnd.randf_range(4.0, 9.0)
		guardias.append(mundo.crear_rival(pos, self, false))


## Ha muerto uno de los suyos.
func baja(r: Node3D) -> void:
	guardias.erase(r)
	asaltantes.erase(r)
	efectivos -= 1
	if efectivos <= 0:
		_derrotar()
		Red.extra.rivales.paso(self, "derrota")
	else:
		_quedan(efectivos)
		Red.extra.rivales.paso(self, "quedan", [efectivos])


func _quedan(n: int) -> void:
	efectivos = n
	if n <= 3:
		mundo.mostrar_mensaje("%s: only %d left" % [nombre(), efectivos], 2.5)


func _derrotar() -> void:
	derrotado = true
	hostil = false
	mundo.hud.rotulo("YOU WIPED OUT " + nombre().to_upper(), "Their territory is free. They won't raid your base anymore.", 4.0, false)
	for b in _banderas:
		var t := b.create_tween()
		t.tween_property(b, "rotation:z", 1.4, 1.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)  # se caen
	if _llamas:
		_llamas.emitting = false
	if _fuego:
		_fuego.visible = false
		_fuego = null


# ---------------------------------------------------------------- asaltos a tu base

func _elegir_hora_asalto() -> void:
	hora_asalto = randf_range(HORA_ASALTO_MIN, HORA_ASALTO_MAX)


func _comprobar_asalto() -> void:
	var r: Node = mundo.reloj
	if efectivos < 2 or not asaltantes.is_empty():
		return
	if r.dia < datos["primer_ataque"] or r.dia - ultimo_ataque < datos["cada"]:
		return
	if r.hora() < hora_asalto or r.hora() > 18.0:
		return
	if mundo.get("intro_activa") or (mundo.tutorial and mundo.tutorial.activo):
		return
	lanzar_asalto()


## Manda a unos cuantos a por tu base (también desde el menú de depuración).
func lanzar_asalto() -> void:
	ultimo_ataque = mundo.reloj.dia
	_elegir_hora_asalto()
	var cuantos := mini(datos["atacantes"] + int(mundo.reloj.dia / 6), efectivos - 1)  # uno se queda en el campamento
	cuantos = maxi(cuantos, 1)
	var nuevos: Array = mundo.poner_asaltantes(self, cuantos)
	asaltantes.append_array(nuevos)
	if nuevos.is_empty():
		return
	_anunciar_asalto(nuevos.size(), rumbo_desde(mundo.refugio))
	Red.extra.rivales.paso(self, "asalto", [nuevos.size(), rumbo_desde(mundo.refugio)])


func _anunciar_asalto(cuantos: int, lado: String) -> void:
	mundo.hud.rotulo("%s ARE ATTACKING YOUR BASE!" % nombre().to_upper(), "%d coming from the %s." % [cuantos, lado], 3.5, false)


# ---------------------------------------------------------------- partida guardada

func datos_guardar() -> Array:
	return [efectivos, ultimo_ataque, derrotado]


func cargar(d: Array) -> void:
	efectivos = d[0]
	ultimo_ataque = d[1]
	if d[2] and not derrotado:
		derrotado = true
		for b in _banderas:
			b.rotation.z = 1.4
		if _llamas:
			_llamas.emitting = false
		if _fuego:
			_fuego.visible = false
			_fuego = null


# ---------------------------------------------------------------- dibujo

func _campamento() -> void:
	var manto := Manto.de(self)
	manto.disco(Manto.TIERRA, Vector2.ZERO, RADIO_CAMPAMENTO * 0.72)
	for i in 5:  # manchones pisados alrededor, para que no quede un círculo
		var a := i * TAU / 5.0 + position.x
		manto.disco(Manto.TIERRA, Vector2(cos(a), sin(a)) * RADIO_CAMPAMENTO * 0.6, RADIO_CAMPAMENTO * (0.3 + 0.12 * sin(a * 3.0)))
	manto.parametros = {"tinte_tierra": Vector3(0.85, 0.82, 0.78)}
	manto.tender_en(mundo, self, 0.012)
	# Hacia dónde queda el barrio (ahí está la entrada)
	var hacia_barrio: Vector3 = (mundo.refugio - global_position)
	hacia_barrio.y = 0.0
	hacia_barrio = hacia_barrio.normalized()
	var ang_entrada := atan2(hacia_barrio.z, hacia_barrio.x)
	_hoguera()
	# Tiendas de campaña alrededor de la hoguera (no delante de la entrada)
	var lonas := [datos["ropa"].lerp(Color(0.3, 0.32, 0.22), 0.6), Color(0.33, 0.36, 0.25), Color(0.4, 0.38, 0.32)]
	for i in 3:
		var a := ang_entrada + PI + (i - 1) * 0.95
		var p := Vector3(cos(a), 0, sin(a)) * 8.0
		_tienda(p, -a + PI / 2.0, lonas[i])
	_empalizada(ang_entrada)
	_estandarte(Vector3(0, 0, 0) - hacia_barrio * 3.2)
	# Cajas con su botín (se registran con E, como los armarios)
	var botin := {"clase": "cajonera", "nombre": "Crate of " + nombre().to_lower(),
		"color": Color(0.27, 0.31, 0.2),
		"botin": [["l", 0.7, 1, 2], ["a", 0.6, 1, 2], ["v", 0.5, 1, 2], ["c", 0.6, 4, 10], ["k", 0.3, 1, 1], ["m", 0.4, 2, 4], ["h", 0.4, 1, 3]]}
	for i in 2:
		var a := ang_entrada + PI + (i - 0.5) * 1.6 + 0.5
		var p := global_position + Vector3(cos(a), 0, sin(a)) * 5.2
		var caja := StaticBody3D.new()
		caja.set_script(load("res://scripts/3d/mueble_3d.gd"))
		caja.configurar("cajonera", botin, p, -a + PI / 2.0 + PI)
		mundo.add_child(caja)
		caja.global_position = p
	# Trastos: barriles, neumáticos y cajas
	for i in 6:
		var a := _rnd.randf() * TAU
		if absf(angle_difference(a, ang_entrada)) < 0.5:
			continue
		var p := Vector3(cos(a), 0, sin(a)) * _rnd.randf_range(10.0, 12.5)
		match i % 3:
			0: Atrezo.barril(self, p, _rnd.randi())
			1: Atrezo.neumaticos(self, p, _rnd.randi())
			2: Atrezo.cajas(self, p, _rnd.randi())
	_cartel(hacia_barrio * (RADIO_CAMPAMENTO + 2.5) + hacia_barrio.cross(Vector3.UP) * 3.5, ang_entrada)


func _hoguera() -> void:
	var piedra := Atrezo.color(Color(0.42, 0.4, 0.38), 0.9)
	for i in 9:
		var a := i * TAU / 9.0
		Atrezo.esfera(self, 0.16, Vector3(cos(a) * 0.75, 0.08, sin(a) * 0.75), piedra, Vector3(1.0, 0.65, 0.9))
	var lena := Atrezo.color(Color(0.22, 0.14, 0.08), 0.9)
	for i in 4:
		Atrezo.cilindro(self, 0.07, 0.07, 1.0, Vector3(0, 0.16, 0), lena, Vector3(PI / 2.0 - 0.35, i * PI / 4.0, 0), 8)
	var brasa := StandardMaterial3D.new()
	brasa.albedo_color = Color(1.0, 0.55, 0.15)
	brasa.emission_enabled = true
	brasa.emission = Color(1.0, 0.45, 0.1)
	brasa.emission_energy_multiplier = 3.0
	_llamas = CPUParticles3D.new()
	_llamas.amount = 40
	_llamas.lifetime = 0.9
	_llamas.position = Vector3(0, 0.2, 0)
	_llamas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_llamas.emission_sphere_radius = 0.25
	_llamas.direction = Vector3.UP
	_llamas.spread = 12.0
	_llamas.gravity = Vector3(0, 1.2, 0)
	_llamas.initial_velocity_min = 0.4
	_llamas.initial_velocity_max = 0.9
	_llamas.scale_amount_min = 0.6
	_llamas.scale_amount_max = 1.3
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0))
	_llamas.scale_amount_curve = curva
	_llamas.color = Color(1.0, 0.6, 0.2)
	var bola := SphereMesh.new()
	bola.radius = 0.09
	bola.height = 0.18
	bola.radial_segments = 6
	bola.rings = 3
	bola.material = brasa
	_llamas.mesh = bola
	add_child(_llamas)
	_fuego = OmniLight3D.new()
	_fuego.position = Vector3(0, 1.0, 0)
	_fuego.omni_range = 13.0
	_fuego.light_energy = 2.2
	_fuego.light_color = Color(1.0, 0.6, 0.3)
	_fuego.shadow_enabled = Ajustes.calidad_alta
	add_child(_fuego)


## Tienda de campaña: dos lonas inclinadas en forma de A, con una cuerda y estacas.
func _tienda(p: Vector3, giro: float, color: Color) -> void:
	var raiz := Atrezo.raiz(self, p, giro)
	var lona: StandardMaterial3D = Atrezo.color(color, 0.95).duplicate()
	lona.cull_mode = BaseMaterial3D.CULL_DISABLED
	lona.backlight_enabled = true
	lona.backlight = color * 0.2
	var largo := 2.6
	var alto := 1.45
	var medio := 1.15  # media anchura de la base
	var lado := sqrt(alto * alto + medio * medio)
	var inclinacion := atan2(medio, alto)
	for s in [-1, 1]:
		Atrezo.caja(raiz, Vector3(0.03, lado, largo), Vector3(s * medio / 2.0, alto / 2.0, 0), lona, Vector3(0, 0, s * inclinacion))
	# Fondo cerrado (un triángulo) y la entrada oscura delante
	var tri := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(medio * 2.0, alto, 0.03)
	tri.mesh = pr
	tri.material_override = lona
	tri.position = Vector3(0, alto / 2.0, -largo / 2.0)
	raiz.add_child(tri)
	var hueco := MeshInstance3D.new()
	var pr2 := PrismMesh.new()
	pr2.size = Vector3(medio * 1.1, alto * 0.75, 0.02)
	hueco.mesh = pr2
	hueco.material_override = Atrezo.color(Color(0.05, 0.05, 0.04), 1.0)
	hueco.position = Vector3(0, alto * 0.375, largo / 2.0 - 0.02)
	raiz.add_child(hueco)
	var madera := Atrezo.color(Color(0.35, 0.25, 0.15), 0.9)
	Atrezo.cilindro(raiz, 0.025, 0.025, largo + 0.6, Vector3(0, alto + 0.02, 0), madera, Vector3(PI / 2.0, 0, 0), 6)
	Atrezo.choque_caja(raiz, Vector3(medio * 1.8, alto, largo), Vector3(0, alto / 2.0, 0))


## Empalizada de estacas alrededor del campamento, en tres tramos (con huecos para pasar)
## y la entrada mirando al barrio.
func _empalizada(ang_entrada: float) -> void:
	var madera := Atrezo.mat("madera_mueble", Color(0.55, 0.45, 0.35), 2.0)
	var estaca := CylinderMesh.new()
	estaca.top_radius = 0.03
	estaca.bottom_radius = 0.11
	estaca.height = 1.0
	estaca.radial_segments = 6
	estaca.rings = 1
	estaca.material = madera
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = estaca
	var puestos: Array[Transform3D] = []
	var r := RADIO_CAMPAMENTO - 1.5
	var cuerpo := StaticBody3D.new()
	add_child(cuerpo)
	# Tramos: [desde, hasta] en radianes respecto a la entrada (la entrada queda en 0)
	var tramos := [[0.45, 1.9], [2.35, 3.95], [4.4, 5.85]]
	for tramo in tramos:
		var a: float = tramo[0]
		var anterior := Vector3.INF
		while a <= tramo[1]:
			var ang: float = ang_entrada + a
			var p := Vector3(cos(ang) * r, 0, sin(ang) * r)
			var alto := _rnd.randf_range(1.5, 2.1)
			var t := Transform3D(Basis().scaled(Vector3(1, alto, 1)).rotated(Vector3(sin(ang), 0, -cos(ang)), _rnd.randf_range(-0.08, 0.08)), p + Vector3(0, alto / 2.0, 0))
			puestos.append(t)
			if anterior != Vector3.INF and anterior.distance_to(p) > 2.5:
				_choque_tramo(cuerpo, anterior, p)
				anterior = p
			elif anterior == Vector3.INF:
				anterior = p
			a += 0.25 / r
		var fin := Vector3(cos(ang_entrada + tramo[1]) * r, 0, sin(ang_entrada + tramo[1]) * r)
		if anterior.distance_to(fin) > 0.3:
			_choque_tramo(cuerpo, anterior, fin)
	multi.instance_count = puestos.size()
	for i in puestos.size():
		multi.set_instance_transform(i, puestos[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = multi
	add_child(mmi)


func _choque_tramo(cuerpo: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(a.distance_to(b), 1.8, 0.25)
	forma.shape = caja
	forma.position = (a + b) / 2.0 + Vector3(0, 0.9, 0)
	forma.rotation.y = -atan2(b.z - a.z, b.x - a.x)
	cuerpo.add_child(forma)


## El estandarte del grupo: un mástil alto con su bandera (y plumas negras en los Cuervos).
func _estandarte(p: Vector3) -> void:
	var raiz := Atrezo.raiz(self, p, 0.0)
	var madera := Atrezo.color(Color(0.3, 0.22, 0.14), 0.9)
	Atrezo.cilindro(raiz, 0.05, 0.07, 4.2, Vector3(0, 2.1, 0), madera, Vector3.ZERO, 8)
	var bandera := Atrezo.caja(raiz, Vector3(1.3, 0.85, 0.02), Vector3(0.68, 3.65, 0), _mat_tela)
	bandera.rotation.y = 0.15
	var franja := Atrezo.color(datos["ropa"].darkened(0.2), 0.95)
	Atrezo.caja(raiz, Vector3(1.32, 0.16, 0.03), Vector3(0.68, 3.65, 0), franja, Vector3(0, 0.15, 0))
	if id == "cuervos":
		_plumas(raiz, Vector3(0, 4.25, 0))
	Atrezo.choque_cilindro(raiz, 0.1, 4.2)
	_banderas.append(raiz)


func _plumas(padre: Node3D, p: Vector3) -> void:
	var negro := Atrezo.color(Color(0.04, 0.04, 0.05), 0.5)
	for i in 5:
		var pluma := Atrezo.caja(padre, Vector3(0.05, 0.4, 0.015), p + Vector3(0, 0.12, 0), negro)
		pluma.rotation = Vector3(0, i * 0.7, (i - 2) * 0.32)


## Banderas en el borde del territorio (para que sepas dónde empieza).
func _banderas_del_borde() -> void:
	var madera := Atrezo.color(Color(0.33, 0.25, 0.17), 0.9)
	var cuantas := 12
	for i in cuantas:
		var a := i * TAU / cuantas + _rnd.randf_range(-0.08, 0.08)
		var p := Vector3(cos(a), 0, sin(a)) * radio
		var mg: Node = mundo.get("mundo_grande")
		var g := global_position + p
		if mg and (mg.bioma(g.x, g.z) == "lago" or mg.en_carretera(g.x, g.z, 1.0)):
			continue
		var raiz := Atrezo.raiz(self, p, -a)
		Atrezo.cilindro(raiz, 0.035, 0.05, 2.6, Vector3(0, 1.3, 0), madera, Vector3(0, 0, _rnd.randf_range(-0.06, 0.06)), 6)
		var tela := Atrezo.caja(raiz, Vector3(0.02, 0.45, 0.7), Vector3(0, 2.3, 0.36), _mat_tela)
		tela.rotation.x = _rnd.randf_range(-0.1, 0.1)
		if id == "cuervos":
			_plumas(raiz, Vector3(0, 2.55, 0))
		else:  # los Carroñeros cuelgan latas y chatarra
			var lata := Atrezo.color(Color(0.55, 0.52, 0.48), 0.5, 0.7)
			Atrezo.cilindro(raiz, 0.05, 0.05, 0.12, Vector3(0.05, 1.8, 0.1), lata, Vector3(0.3, 0, 0.2), 8)
		_banderas.append(raiz)


func _cartel(p: Vector3, ang_entrada: float) -> void:
	var raiz := Atrezo.raiz(self, p, -ang_entrada + PI / 2.0)
	var madera := Atrezo.mat("madera_mueble", Color(0.5, 0.42, 0.34), 2.0)
	for x in [-0.55, 0.55]:
		Atrezo.caja(raiz, Vector3(0.08, 1.9, 0.08), Vector3(x, 0.95, 0), madera)
	Atrezo.caja(raiz, Vector3(1.4, 0.75, 0.05), Vector3(0, 1.45, 0), madera)
	var pintado: String = {"cuervos": "CUERVOS", "carroneros": "CARROÑEROS"}.get(datos.get("id", ""), "")
	for s in [1, -1]:  # por las dos caras
		if pintado != "":  # clavado por delante de los postes
			Rotulos.poner(raiz, pintado, Vector3(0, 1.45, 0.055 * s), 0.0 if s > 0 else PI, 90.0, 0.014)
			continue
		var letras := Label3D.new()  # una banda nueva que todavía no tiene cartel pintado
		letras.text = nombre().to_upper() + "\nKEEP OUT"
		letras.font = load("res://assets/fuentes/Pocalipto-Garra.ttf")
		letras.font_size = 60
		letras.pixel_size = 0.004
		letras.modulate = datos["panuelo"].lightened(0.15)
		letras.outline_size = 10
		letras.outline_modulate = Color(0.05, 0.04, 0.03)
		letras.position = Vector3(0, 1.45, 0.035 * s)
		letras.rotation.y = 0.0 if s > 0 else PI
		Letrero.ajustar(letras, 0.98)  # entre los dos postes
		raiz.add_child(letras)
	Atrezo.choque_caja(raiz, Vector3(1.4, 1.9, 0.15), Vector3(0, 0.95, 0))

extends RefCounted
## ESCENAS DE CARRETERA: por qué hay un vehículo parado ahí. Ninguno está "porque sí":
##   sin_nafta  orillado y derecho, capó o baúl abierto, un bidón al lado: alguien siguió a pie
##   atacado    puertas abiertas de par en par, sangre seca y equipaje tirado; a veces contra un poste o un árbol
##   exodo      varios en fila, cargados, saliendo de la ciudad por su carril
##   cadena     dos o tres que chocaron uno atrás de otro, con conos y vidrios
##   control    barrera, bolsas de arena y bloques; un patrullero y los que esperaban su turno
##   zanja      uno que se fue de la calzada
## La llama ambiente.gd desde otro hilo: aquí solo se calcula (nada de nodos). Los sitios se dan en la
## propia base de la escena: -Z hacia donde iba el vehículo, +X la banquina de su mano.

const Datos = preload("res://datos/pueblos.gd")
const SEPARADOS := 0.42  # de las parcelas que no tocan sí o sí, cuántas llevan escena
const VIAJE := ["lata_cargada", "lata_familiar", "lata", "sedan", "rural", "hatch", "camioneta"]
const EQUIPAJE := ["valija", "valija_abierta", "caja_carton", "valija", "oso_peluche", "pelota", "zapatos", "bidon", "caja_abierta"]


## Una escena (o ninguna) en el tramo de carretera de esta parcela.
static func poner(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, fijo: float, eo: bool, desde: float, seguro: bool) -> void:
	if r.randf() > (1.0 if seguro else SEPARADOS):
		return
	var mg: Node = amb.mg
	var medio: float = mg.ANCHO_CARRETERA * 0.5
	for intento in 6:
		var a := desde + r.randf_range(10.0, mg.TAM - 10.0)
		var sentido := 1.0 if r.randf() < 0.5 else -1.0  # +1 hacia el este o el norte
		var eje: Vector3 = amb._en_tramo(fijo, eo, a, 0.0)
		var lejos: float = amb._dist_rect(mg.barrio, eje.x, eje.z)
		var que := _cual(r, lejos)
		var dir := (Vector3(1, 0, 0) if eo else Vector3(0, 0, -1)) * sentido
		if que == "exodo":  # se van: siempre de espaldas a la ciudad
			var ciudad: Vector2 = mg.barrio.get_center()
			if dir.dot(eje - Vector3(ciudad.x, 0, ciudad.y)) < 0.0:
				dir = -dir
		var base := Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), eje)
		if not _se_puede(amb, base, eo, 15.0 if que in ["exodo", "control"] else 7.0, medio):
			continue
		match que:
			"sin_nafta": _sin_nafta(amb, d, r, base, medio)
			"atacado": _atacado(amb, d, r, base, medio, fijo, eo, a)
			"exodo": _exodo(amb, d, r, base, medio)
			"cadena": _cadena(amb, d, r, base, medio)
			"control": _control(amb, d, r, base, medio)
			_: _zanja(amb, d, r, base, medio)
		return


static func _cual(r: RandomNumberGenerator, lejos: float) -> String:
	var pesos := {"sin_nafta": 30.0, "atacado": 24.0, "zanja": 15.0, "cadena": 12.0,
		"exodo": 24.0 if lejos < 330.0 else 5.0, "control": 10.0 if lejos > 90.0 and lejos < 420.0 else 3.0}
	var total := 0.0
	for k in pesos:
		total += pesos[k]
	var n := r.randf() * total
	for k in pesos:
		n -= pesos[k]
		if n <= 0.0:
			return k
	return "sin_nafta"


static func _se_puede(amb: RefCounted, base: Transform3D, eo: bool, largo: float, medio: float) -> bool:
	for z in [-largo, 0.0, largo]:
		var p := base * Vector3(medio, 0, z)
		if amb._cruce(p, eo) or not amb._libre(p) or amb.mg.barrio.grow(14.0).has_point(Vector2(p.x, p.z)):
			return false
	var campana: Node = amb.mg.mundo.modulo("campana")
	return campana == null or campana.coche_permitido([base.origin])


# ---------------------------------------------------------------- las piezas

## Un vehículo de verdad. extra: modelo, abrir [piezas], estado (como DatosVehiculos.estado_al_azar; sin él, al azar)
static func _auto(d: Dictionary, r: RandomNumberGenerator, base: Transform3D, x: float, z: float, giro: float, extra: Dictionary) -> void:
	var p := base * Vector3(x, 0, z)
	d["autos"].append([Vector3(p.x, 0, p.z), base.basis.get_euler().y + giro, true, extra])
	d["manchas"].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(1.4, 2.4)), p))


static func _cosa(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, nombre: String, x: float, z: float, giro := 0.0, tumbado := false) -> void:
	var p := base * Vector3(x, 0, z)
	var t := Transform3D(base.basis * Basis(Vector3.UP, giro), Vector3(p.x, amb._suelo(p.x, p.z), p.z))
	if tumbado:
		t.basis = Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, PI / 2.0)
		t.origin.y += 0.3 if nombre == "bidon" else 0.22
	amb._poner(d, nombre, t)


## Pieza de assets/pueblos, con su choque.
static func _pieza(amb: RefCounted, d: Dictionary, base: Transform3D, nombre: String, x: float, z: float, giro := 0.0) -> void:
	var p := base * Vector3(x, 0, z)
	var t := Transform3D(base.basis * Basis(Vector3.UP, giro), Vector3(p.x, amb._suelo(p.x, p.z), p.z))
	if not d["pueblos"].has(nombre):
		d["pueblos"][nombre] = []
	d["pueblos"][nombre].append(t)
	for q in Datos.CHOQUES.get(nombre, []):
		d["choques"].append([t * Transform3D(Basis(), q[0]), q[1]])


static func _sangre(d: Dictionary, r: RandomNumberGenerator, base: Transform3D, x: float, z: float, tam: float) -> void:
	d["sangre"].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(tam, 1.0, tam * r.randf_range(0.6, 1.0))), base * Vector3(x, 0, z)))


## Lo que quedó tirado: cosas de verdad (se empujan, y la valija abierta se registra). donde: [[id, x, z]]
static func _tirado(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, donde: Array) -> void:
	var o := base.origin
	var y0: float = amb._suelo(o.x, o.z)
	var puestos := []
	for q in donde:
		var id: String = q[0]
		if not MueblesMedidas.M.has(id):
			continue
		var p := base * Vector3(q[1], 0, q[2])
		var giro := r.randf() * TAU
		puestos.append({"id": id, "t": Transform3D(Basis(Vector3.UP, giro), Vector3(q[1], amb._suelo(p.x, p.z) - y0 + 0.02, q[2])), "giro": giro, "pos": Vector2(q[1], q[2]),
			"chico": false, "suelto": MueblesNuevos.es_suelto(id), "abierto": false, "volcado": false})
	d["escenas"].append({"t": Transform3D(base.basis, Vector3(o.x, y0, o.z)), "puestos": puestos, "semilla": r.randi() & 0xffffff})


## n bultos al azar alrededor de un punto
static func _bultos(r: RandomNumberGenerator, n: int, x: float, z: float, radio: float) -> Array:
	var l := []
	for i in n:
		var ang := i * TAU / n + r.randf_range(-0.4, 0.4)
		var lejos := radio * r.randf_range(0.65, 1.0)
		l.append([EQUIPAJE[r.randi() % EQUIPAJE.size()], x + cos(ang) * lejos, z + sin(ang) * lejos])
	return l


static func _viaje(r: RandomNumberGenerator) -> String:
	return VIAJE[r.randi() % VIAJE.size()]


static func _golpeado(r: RandomNumberGenerator, energia: float, roto := 0.35) -> Dictionary:
	return {"estado": "golpeado", "salud": r.randf_range(0.45, 0.8), "faltan": [], "energia": energia, "roto": roto * r.randf_range(0.6, 1.3)}


# ---------------------------------------------------------------- las escenas

static func _sin_nafta(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float) -> void:
	var x := medio + 0.5
	var batea := r.randf() < 0.5  # o se quedó sin nafta, o se rompió y miraron el motor
	_auto(d, r, base, x, 0, r.randf_range(-0.05, 0.05), {"modelo": _viaje(r), "abrir": ["baul"] if batea else ["capo", "puerta_1i"], "estado": _golpeado(r, 0.0, 0.2)})
	_cosa(amb, d, r, base, "cono", medio - 0.4, 6.5)
	if r.randf() < 0.6:
		_cosa(amb, d, r, base, "cono", medio - 0.2, 9.5, 0.0, true)
	var cosas := [["bidon", x + 1.5, 1.6], ["valija", x + 1.7, 2.9], ["valija_abierta", x + 1.9, 0.2], ["caja_herramientas" if not batea else "caja_carton", x + 0.9, -3.0 if not batea else 3.3]]
	if r.randf() < 0.5:
		cosas.append(["silla_cocina", x + 2.6, -1.0])  # se sentaron a esperar
	_tirado(amb, d, r, base, cosas)


static func _atacado(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float, fijo: float, eo: bool, a: float) -> void:
	var x := medio - 0.6
	var z := 0.0
	var giro := r.randf_range(-0.35, 0.05)
	var modo := r.randf()
	var contra := false
	if modo < 0.35:  # se estampó contra un poste de luz de los que ya están
		var lado := 1.0 if absi(hash(int(fijo))) % 2 == 0 else -1.0
		var p: Dictionary = amb._poste_en(fijo, eo, lado, roundi(a / amb.SEPARACION_POSTES))
		if not p.is_empty() and p["estado"] != "caido":
			var l: Vector3 = base.affine_inverse() * Vector3(p["t"].origin.x, base.origin.y, p["t"].origin.z)
			if l.x > 0.0:
				giro = -0.45
				x = l.x + sin(giro) * 2.6
				z = l.z + cos(giro) * 2.6
				contra = true
	elif modo < 0.75:  # contra un árbol seco de la banquina
		giro = -0.5
		x = medio + 2.6
		_cosa(amb, d, r, base, "arbol_seco", x - sin(giro) * 2.75, -cos(giro) * 2.75, r.randf() * TAU)
		var q := base * Vector3(x - sin(giro) * 2.75, 0, -cos(giro) * 2.75)
		d["choques"].append([Transform3D(Basis(), Vector3(q.x, amb._suelo(q.x, q.z) + 1.5, q.z)), Vector3(0.5, 3.0, 0.5)])
		contra = true
	var abrir := ["puerta_1i", "puerta_1d"]
	if contra:
		abrir.append("capo")
	_auto(d, r, base, x, z, giro, {"modelo": _viaje(r), "abrir": abrir, "estado": _golpeado(r, r.randf_range(0.05, 0.4), 0.8 if contra else 0.35)})
	_sangre(d, r, base, x - 1.7, z + 0.3, r.randf_range(1.5, 2.2))
	for i in 3:  # a rastras, hacia el otro lado
		_sangre(d, r, base, x - 2.6 - i * 1.1, z + 0.6 + i * r.randf_range(0.3, 0.9), 0.9 - i * 0.18)
	_tirado(amb, d, r, base, [["zapatos", x - 2.4, z + 1.8], ["valija_abierta", x + 2.0, z + 1.4]] + _bultos(r, 3, x + 0.4, z + 3.8, 1.8))


static func _exodo(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float) -> void:
	var cuantos := r.randi_range(3, 4)
	var z := -cuantos * 3.2
	var bultos := []
	for i in cuantos:
		var largo := r.randf_range(6.0, 7.6)
		var x := medio * 0.5 + r.randf_range(-0.25, 0.35)
		var giro := r.randf_range(-0.07, 0.07)
		if r.randf() < 0.3:  # el que quiso pasar por la banquina
			x = medio + 0.7
			giro = r.randf_range(-0.25, -0.1)
		var extra := {"modelo": "lata_cargada" if i == 0 else _viaje(r), "abrir": [["puerta_1i"], ["puerta_1i", "puerta_1d"], ["baul"], []][r.randi() % 4]}
		if r.randf() < 0.55:
			extra["estado"] = _golpeado(r, r.randf_range(0.0, 0.25), 0.4)
		_auto(d, r, base, x, z, giro, extra)
		bultos.append_array(_bultos(r, 2, medio + 2.2, z + 1.0, 1.5))
		z += largo
	_sangre(d, r, base, 0.2, -2.0, 1.6)
	_cosa(amb, d, r, base, "bolsas", medio + 3.0, 0.0, r.randf() * TAU)
	_cosa(amb, d, r, base, "cajas", medio + 2.4, -7.0, r.randf() * TAU)
	_tirado(amb, d, r, base, bultos)


static func _cadena(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float) -> void:
	var x := medio * 0.5
	_auto(d, r, base, x - 0.5, -4.4, 0.6, {"modelo": _viaje(r), "abrir": ["puerta_1i"], "estado": _golpeado(r, r.randf_range(0.0, 0.3), 0.8)})
	_auto(d, r, base, x + 0.3, 0.4, -0.12, {"modelo": _viaje(r), "abrir": ["capo"]})
	if r.randf() < 0.65:
		_auto(d, r, base, x + 0.9, 5.6, -0.3, {"modelo": _viaje(r), "abrir": ["puerta_1i", "puerta_1d"], "estado": _golpeado(r, r.randf_range(0.0, 0.3), 0.6)})
	for i in 4:
		_cosa(amb, d, r, base, "cono", r.randf_range(-1.6, 0.0), 8.5 + i * 1.6, 0.0, r.randf() < 0.4)
	_cosa(amb, d, r, base, "neumatico", medio + 1.6, -3.0, 1.0)
	for i in 3:
		d["manchas"].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(1.5, 3.0)), base * Vector3(x + r.randf_range(-2, 2), 0, r.randf_range(-6, 6))))
	_sangre(d, r, base, x - 1.9, 1.0, 1.4)
	_tirado(amb, d, r, base, _bultos(r, 4, medio + 1.9, 1.5, 1.8))


## Un control de la milicia: corta un carril y deja el otro para pasar en zigzag (también con el auto).
static func _control(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float) -> void:
	_pieza(amb, d, base, "barrera", medio + 0.9, -3.0, PI + (0.0 if r.randf() < 0.5 else 0.5))
	_pieza(amb, d, base, "bolsas_arena", medio + 1.6, -5.2, 0.15)
	_pieza(amb, d, base, "bolsas_arena", medio + 3.2, -3.6, PI / 2.0)
	_pieza(amb, d, base, "bloque", medio - 1.2, -7.2, 0.3)
	_pieza(amb, d, base, "bloque", -medio + 0.5, 1.5, -0.2)
	_pieza(amb, d, base, "bloque", -medio + 0.3, 4.4, 0.25)
	_auto(d, r, base, -medio - 1.0, -7.0, 0.5, {"modelo": "patrullero", "abrir": ["puerta_1i"], "estado": _golpeado(r, r.randf_range(0.1, 0.5), 0.3)})
	var z := 1.8
	for i in r.randi_range(1, 3):
		_auto(d, r, base, medio * 0.5 + r.randf_range(-0.2, 0.3), z, r.randf_range(-0.05, 0.05), {"modelo": _viaje(r), "abrir": [["puerta_1i"], ["baul"], ["puerta_1i", "puerta_1d"]][r.randi() % 3]})
		z += r.randf_range(5.6, 6.6)
	_cosa(amb, d, r, base, "cono", 0.0, -4.0)
	_cosa(amb, d, r, base, "cono", 0.0, -1.0, 0.0, true)
	_cosa(amb, d, r, base, "bidon", medio + 2.4, -6.6)
	_sangre(d, r, base, 0.3, -2.4, 1.9)
	_sangre(d, r, base, medio + 1.4, -3.9, 1.2)
	_tirado(amb, d, r, base, [["mesa_plegable", medio + 2.6, -1.0], ["silla_cocina", medio + 2.6, 0.3], ["bidon", medio + 1.6, 0.9]] + _bultos(r, 4, medio + 2.0, 5.0, 1.7))


static func _zanja(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float) -> void:
	var x := medio + r.randf_range(2.4, 3.2)
	_auto(d, r, base, x, 0, r.randf_range(-0.9, -0.45), {"modelo": _viaje(r), "abrir": ["puerta_1i"] if r.randf() < 0.7 else []})
	for i in 3:  # el derrape
		d["manchas"].append(Transform3D(base.basis * Basis(Vector3.UP, -0.3).scaled(Vector3(0.45, 1.0, 2.6)), base * Vector3(medio * 0.5 + i * 0.75, 0, 9.0 - i * 2.4)))
	_tirado(amb, d, r, base, [["valija", x - 1.9, 1.6], ["caja_carton", x + 1.8, 2.0]])

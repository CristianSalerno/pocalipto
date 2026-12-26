extends RefCounted
## HERIDAS DE BALA de un infectado: en qué parte del cuerpo entra la bala (mirando las articulaciones de
## verdad, así que vale de pie, agachado, trepado a un coche o tirado en el suelo) y lo que le hace: sacudir el
## hueso golpeado, trastabillar, renguear o caerse hacia donde iba la bala.
## Lo crea enemigo_3d.gd la primera vez que le dan (los sanos no gastan nada). Interruptor "heridas_bala".

const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")
const RADIO_CABEZA := 0.165
const CENTRO_CABEZA := 0.14     # del cuello al centro de la cabeza
const LARGO_CANILLA := 0.42
const PIERNAS_AGUANTAN := 62.0  # daño en las piernas que lo tira al suelo

var e: Node3D                   # el infectado
var cojera := 0.0               # 0 sano, 1 arrastrándose de una pierna
var cae_de_bala := false        # la caída de ahora es por un tiro (se desploma, no rueda como un tronco)
var _piernas := 0.0
var _dir := Vector3.FORWARD
var _angulo := 0.0              # 0 de pie, PI/2 en el suelo
var _vel := 0.0
var _seco := false              # tiro a la cabeza: se le aflojan las piernas de golpe
var _suena := false
var _golpes: Array = []         # [hueso, eje (visto desde su padre), ángulo, tiempo]
var _limpias := {}              # la postura de cada hueso sin la sacudida


func _init(infectado: Node3D) -> void:
	e = infectado


# ------------------------------------------------------------------ dónde pega
## Primero una esfera grande (barato: descarta a casi todos) y solo después cabeza, tronco, brazos y piernas.
## Devuelve {} o {"zona", "d" (metros hasta que entra), "punto"}.
static func donde_pega(quien: Node3D, desde: Vector3, dir: Vector3, hasta: float) -> Dictionary:
	var esc: float = quien.modelo.global_basis.y.length()
	var medio: Vector3 = quien.tronco.global_position
	var t := clampf((medio - desde).dot(dir), 0.0, hasta)
	if (desde + dir * t).distance_squared_to(medio) > 1.3 * 1.3 * esc * esc:
		return {}
	var cuello: Vector3 = quien.cabeza.global_position
	var centro: Vector3 = cuello + quien.cabeza.global_basis.y.normalized() * CENTRO_CABEZA * esc
	var mejor := {}
	var d := _esfera(desde, dir, centro, RADIO_CABEZA * esc)
	var d_cabeza := d if d >= 0.0 and d < hasta else INF
	# Los brazos cuentan como cuerpo, pero no le tapan la cabeza
	var pecho: Vector3 = quien.tronco.global_position.lerp(cuello, 0.62)
	for z in [["cuerpo", quien.cadera.global_position, pecho, 0.185, true],
			["cuerpo", quien.hombros[0].global_position, quien.hombros[1].global_position, 0.1, true],
			["cuerpo", quien.hombros[0].global_position, quien.codos[0].global_position, 0.075, false],
			["cuerpo", quien.hombros[1].global_position, quien.codos[1].global_position, 0.075, false],
			["piernas", quien.muslos[0].global_position, quien.rodillas[0].global_position, 0.11, false],
			["piernas", quien.muslos[1].global_position, quien.rodillas[1].global_position, 0.11, false],
			["piernas", quien.rodillas[0].global_position, _pie(quien.rodillas[0], esc), 0.09, false],
			["piernas", quien.rodillas[1].global_position, _pie(quien.rodillas[1], esc), 0.09, false]]:
		d = _capsula(desde, dir, hasta, z[1], z[2], float(z[3]) * esc)
		if d < 0.0 or (d_cabeza < INF and (not z[4] or d > d_cabeza)):
			continue
		if mejor.is_empty() or d < mejor["d"]:
			mejor = {"zona": z[0], "d": d}
	if d_cabeza < INF and (mejor.is_empty() or d_cabeza <= float(mejor["d"])):
		mejor = {"zona": "cabeza", "d": d_cabeza}
	if not mejor.is_empty():
		mejor["punto"] = desde + dir * float(mejor["d"])
	return mejor


static func centro_cabeza(quien: Node3D) -> Vector3:
	return quien.cabeza.global_position + quien.cabeza.global_basis.y.normalized() * CENTRO_CABEZA * quien.modelo.global_basis.y.length()


static func _pie(rodilla: Node3D, esc: float) -> Vector3:
	return rodilla.global_position - rodilla.global_basis.y.normalized() * LARGO_CANILLA * esc


static func _esfera(desde: Vector3, dir: Vector3, centro: Vector3, radio: float) -> float:
	var hacia := centro - desde
	var t := hacia.dot(dir)
	var lejos2 := hacia.length_squared() - t * t
	if lejos2 > radio * radio or t < -radio:
		return -1.0
	return maxf(0.02, t - sqrt(radio * radio - lejos2))


static func _capsula(desde: Vector3, dir: Vector3, hasta: float, a: Vector3, b: Vector3, radio: float) -> float:
	var p := Geometry3D.get_closest_points_between_segments(desde, desde + dir * hasta, a, b)
	var lejos2 := p[0].distance_squared_to(p[1])
	if lejos2 > radio * radio:
		return -1.0
	return maxf(0.02, desde.distance_to(p[0]) - sqrt(radio * radio - lejos2))


# ------------------------------------------------------------------ lo que le hace
## `t` = {"dano", "zona", "dir", "desde", "empuje" (m/s), "tira" (0..1: facilidad para tumbarlo)}. Solo en el anfitrión.
func recibir(t: Dictionary) -> void:
	var dir := _llano(t["dir"])
	var zona: String = t["zona"]
	var empuje: float = t["empuje"]
	var pesa := 0.45 if e.radiactivo else 1.0  # el grande casi no se mueve
	e.salud -= float(t["dano"])
	var muere: bool = e.salud <= 0.0
	var fuerza := empuje * pesa * (1.15 if zona == "cabeza" else (0.6 if zona == "piernas" else 1.0))
	sacudir(zona, dir, fuerza)
	if zona == "piernas":
		_piernas += float(t["dano"]) * pesa
		cojera = minf(1.0, cojera + 0.45 * pesa)
		_renguear()
	var cae := muere
	if not cae and zona == "piernas" and _piernas >= PIERNAS_AGUANTAN:
		cae = true
		_piernas = 0.0
	if not cae and randf() < float(t["tira"]) * pesa:
		cae = true
	if muere:
		_apagar()
	if e.estado == "trepado":
		if not cae and zona != "cabeza":
			e.agarre -= 0.35
			return
		e.soltarse_del_coche(dir * (1.0 + fuerza * 0.4), false)
		e._caida_muere = muere
		return
	if e.estado == "caido":
		e.velocity += dir * fuerza * 0.35
		if muere:
			e._caida_muere = true
			if e._caida_fase == "levanta":  # se estaba levantando: vuelve a caer
				_desplomar(dir, fuerza * 0.5, true, zona == "cabeza")
		return
	if cae:
		_desplomar(dir, fuerza, muere, zona == "cabeza")
		return
	# De pie: trastabilla, y se entera de dónde vino el tiro (no de dónde estás si le das de lejos)
	e.velocity = dir * fuerza * 0.55
	e._empujado = clampf(0.1 + fuerza * 0.05, 0.12, 0.42)
	e.darse_cuenta_del_tiro(t["desde"])


## Cae hacia donde iba la bala, con la misma física que los atropellos (enemigo_3d.gd, _fisica_caido).
func _desplomar(dir: Vector3, fuerza: float, muere: bool, seco: bool) -> void:
	e.caer(dir * minf(fuerza * (0.35 if seco else 0.75), 6.5), 2.4 if fuerza > 5.0 and not seco else 0.0, muere)
	empezar_caida(dir, fuerza, seco)


## También en un invitado, con lo que manda el anfitrión.
func empezar_caida(dir: Vector3, fuerza: float, seco: bool) -> void:
	cae_de_bala = true
	_dir = _llano(dir)
	_angulo = 0.05
	_vel = clampf(fuerza * 0.55, 0.9, 4.5)
	_seco = seco
	_suena = false


func en_el_suelo() -> bool:
	return _angulo >= PI / 2.0 - 0.01 and absf(_vel) < 0.3


## La postura mientras cae y cuando ya está tirado: gira sobre los talones hacia donde iba la bala,
## cada vez más rápido (como cae un árbol), con las rodillas que ceden.
func posar_caida(delta: float) -> void:
	if not en_el_suelo():
		_vel += (2.0 + 13.0 * sin(_angulo)) * delta
		_angulo += _vel * delta
		if _angulo >= PI / 2.0:
			_angulo = PI / 2.0
			if not _suena:
				_suena = true
				var ef = EfectosFisica.de(e)
				if ef:
					ef.sonar("cuerpo_golpe", e.global_position, clampf(0.35 + _vel * 0.07, 0.4, 0.9), randf_range(0.8, 0.95))
					ef.polvo(e.global_position + _dir * 0.9 + Vector3.UP * 0.08, 0.35)
			_vel = -_vel * 0.16 if _vel > 1.6 else 0.0
	var s := sin(_angulo)
	var esc: Vector3 = e._escala
	var eje := Vector3.UP.cross(_dir)
	var pose := Transform3D(Basis(eje, _angulo) * Basis(Vector3.UP, e.mirando) * Basis.from_scale(esc),
			-_dir * 0.5 * s * esc.y + Vector3.UP * (0.17 * s - (0.2 if _seco else 0.1) * sin(_angulo * 2.0)) * esc.y)
	var k := 1.0 - exp(-22.0 * delta)
	e.modelo.transform = e.modelo.transform.interpolate_with(pose, k)
	var cede := sin(minf(_angulo * 2.0, PI))  # a mitad de la caída, lo más doblado
	var de_cara := _dir.dot(Vector3(-sin(e.mirando), 0, -cos(e.mirando))) > 0.0  # cae de boca
	for i in 2:
		var otro := 1.0 if i == 0 else 0.55
		e.muslos[i].rotation.x = lerpf(e.muslos[i].rotation.x, cede * (0.9 if _seco else 0.55) * otro + 0.12 * i, k)
		e.rodillas[i].rotation.x = lerpf(e.rodillas[i].rotation.x, -cede * (1.6 if _seco else 0.9) * otro - 0.25 * (1 - i), k)
		e.hombros[i].rotation.x = lerpf(e.hombros[i].rotation.x, (0.5 if _seco else 1.3) * (1.0 - 0.4 * s) if not de_cara else 2.2 * s, k * 0.6)
		e.codos[i].rotation.x = lerpf(e.codos[i].rotation.x, 0.45 + 0.4 * cede, k * 0.6)
	e.tronco.rotation.x = lerpf(e.tronco.rotation.x, 0.18 * cede, k * 0.5)
	e.cabeza.rotation.x = lerpf(e.cabeza.rotation.x, -0.3 * cede, k * 0.5)


func _apagar() -> void:
	if e._rig.has("personaje"):
		OjosBrillantes.apagar(e._rig)


func _renguear() -> void:
	if e._marcha:
		e._marcha.renguea = maxf(e._marcha.renguea, cojera)
	if e._zancada:
		if e._zancada.arrastra < 0:
			e._zancada.arrastra = randi() % 2
		e._zancada.renguea = maxf(e._zancada.renguea, cojera)


## Cuánto anda de lo que andaba.
func paso() -> float:
	return 1.0 - 0.5 * cojera


static func _llano(v: Vector3) -> Vector3:
	var p := Vector3(v.x, 0, v.z)
	return p.normalized() if p.length() > 0.01 else Vector3.FORWARD


# ------------------------------------------------------------------ la sacudida del hueso golpeado
func sacudir(zona: String, dir: Vector3, fuerza: float) -> void:
	var hueso: Node3D = e.cabeza if zona == "cabeza" else (e.muslos[randi() % 2] if zona == "piernas" else e.tronco)
	var eje := Vector3.UP.cross(_llano(dir)) + Vector3.UP * randf_range(-0.6, 0.6)
	var padre := hueso.get_parent() as Node3D
	eje = (padre.global_basis.orthonormalized().inverse() * eje).normalized()
	var angulo := clampf(0.16 + fuerza * 0.07, 0.2, 0.75) * (1.3 if zona == "cabeza" else 1.0)
	_golpes.append([hueso, eje, -angulo if zona == "piernas" else angulo, 0.0])
	if _golpes.size() > 5:
		_golpes.pop_front()


## Antes de animar: quita la sacudida del fotograma anterior (si no, se sumaría).
func antes_de_animar() -> void:
	for hueso in _limpias:
		hueso.basis = _limpias[hueso]
	_limpias.clear()


## Después de animar: la suma. Sube en un par de fotogramas y vuelve como un muelle.
func despues_de_animar(delta: float) -> void:
	for i in range(_golpes.size() - 1, -1, -1):
		var g: Array = _golpes[i]
		g[3] += delta
		if g[3] > 0.55:
			_golpes.remove_at(i)
			continue
		var t: float = g[3]
		var k := minf(t / 0.035, 1.0) * exp(-t * 7.5) * cos(t * 13.0)
		var hueso: Node3D = g[0]
		if not _limpias.has(hueso):
			_limpias[hueso] = hueso.basis
		hueso.basis = Basis(g[1], float(g[2]) * k) * hueso.basis

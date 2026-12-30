extends Node3D
## LOS CERROS (30/12/2026): pocos, altos y distintos en cada mapa. Se suben por una calle en S que sale de la
## carretera; arriba hay letras gigantes con el nombre del pueblo, antenas, pararrayos y carteles; y por un
## costado se entra a una mina abandonada que recorre el cerro por dentro.
## Interruptor: Fisica "cerros" (apagado, el campo queda como antes).
## La forma (altura, camino, cueva) son solo cuentas: scripts/3d/cerros/cerro.gd. Lo que se ve: scripts/3d/cerros/cerro_3d.gd.
## Nada de aquí se guarda: sale siempre igual de la semilla del mapa. Los objetos sueltos los guarda el mundo.

const Modulos = preload("res://scripts/modulos/modulos.gd")
const Cerro = preload("res://scripts/3d/cerros/cerro.gd")
const Cobijos = preload("res://scripts/3d/cobijos.gd")
const Cerro3D = preload("res://scripts/3d/cerros/cerro_3d.gd")
const ALTO := 4.0  # (grupo "techos")

## [a cuántos metros del barrio, vueltas del camino, altura]
const CUALES := [[450.0, 3, 46.0], [1000.0, 4, 68.0], [1800.0, 5, 92.0]]
const TIPOS := ["radio", "observatorio", "monumento"]
const NOMBRES := ["NYETLYWOOD", "QUEUEGRAD", "POTATOGORSK", "VODKAGRAD", "BREADLINSK", "COMRADOVO", "POCALIPSK"]

var mundo: Node3D
var lista: Array = []  # los cerros (cerro.gd)
var casillas := {}  # (grupo "techos")
var interior := {}  # (grupo "techos")
var _nodos: Array = []
var _t := 0.0
var _dentro := false  # el jugador está dentro de una mina
var _escondidas: Array = []
var _luz := 0.0
var _cerca := 0.0
var _inclinar := 0.0  # radianes que hay que levantar la cámara para que la ladera no tape
var _inclinado := 0.0
var _firmes: Array = []  # reservas de sitio que no se tocan


func poner_lugares() -> void:
	if not Fisica.on("cerros") or mundo.mundo_grande == null or mundo.en_patio():
		return
	var mg: Node3D = mundo.mundo_grande
	var azar: RandomNumberGenerator = Modulos.azar(mundo.semilla_mapa, "cerros")
	var nombres := _barajar(NOMBRES, azar)
	var tipos := _barajar(TIPOS, azar)
	_firmes = _reservas_firmes()
	for i in CUALES.size():
		var semilla := azar.randi() % 1000000
		var alto := roundf(CUALES[i][2] * azar.randf_range(0.86, 1.15))
		var sitio := _buscar_sitio(CUALES[i][0] * azar.randf_range(0.9, 1.12), CUALES[i][1], semilla)
		if sitio.is_empty():
			continue
		var c = Cerro.new()
		c.crear(sitio[0], sitio[1], CUALES[i][1], alto, semilla)
		c.numero = lista.size()
		c.nombre = nombres[i]
		c.tipo = tipos[i]
		lista.append(c)
		mg.cerros = lista
		_quitar_carteles(c.zona)
		mg.reservar(c.zona)
		acceso(c)
	if lista.is_empty():
		push_warning("Cerros: no hay sitio en este mapa")
		return
	MundoVivo.cerros = self
	for c in lista:
		var n := Node3D.new()
		n.set_script(Cerro3D)
		n.name = "Cerro%d" % c.numero
		add_child(n)
		n.construir(mundo, c)
		_nodos.append(n)


func empezar(nueva: bool) -> void:
	if not lista.is_empty():
		add_to_group("techos")  # (aquí y no antes: el reparto de paneles del barrio sortea entre los techos)
	if not nueva or Red.es_cliente():
		return
	for n in _nodos:
		n.poner_objetos()


func _exit_tree() -> void:
	if MundoVivo.cerros == self:
		MundoVivo.cerros = null


static func _barajar(l: Array, azar: RandomNumberGenerator) -> Array:
	var r := l.duplicate()
	for i in range(r.size() - 1, 0, -1):
		var j := azar.randi() % (i + 1)
		var x = r[i]
		r[i] = r[j]
		r[j] = x
	return r


## El empalme con la carretera: ahí no serpentea. (Todo lo del cruce está aquí, por si cambian las calles.)
## Con la red de calles nuevas (rama calles-montanas) el empalme en "c.pie" lo hace ella y esto no toca nada.
## (Aquí la red todavía no está armada: se pregunta por el interruptor. Con get(): sin esa rama, es null.)
func acceso(c: RefCounted) -> void:
	if mundo.get("calles_nuevas") and MundoVivo.on("relieve"):
		return
	Trazado.quietos.append(Rect2(c.pie, Vector2.ZERO).grow(12.0))


# ---------------------------------------------------------------- el sitio

## Junto a una carretera, lo más cerca posible de la distancia pedida: [centro, frente] o [].
func _buscar_sitio(lejos: float, vueltas: int, semilla: int) -> Array:
	var mg: Node3D = mundo.mundo_grande
	var hasta: float = Cerro.radio_para(vueltas) + 14.0
	var barrio := Vector2(mg.centro.x, mg.centro.z)
	var lista_c := []
	for eo in [true, false]:
		for eje: float in (mg.carreteras_x if eo else mg.carreteras_z):
			for paso in range(-60, 61):
				var s: float = (barrio.x if eo else barrio.y) + paso * 48.0
				for l in [-1.0, 1.0]:
					var f := Vector2(0, -l) if eo else Vector2(-l, 0)
					var c := (Vector2(s, eje) if eo else Vector2(eje, s)) - f * hasta
					c = (c / 2.0).round() * 2.0
					# (el azar desempata: que no salga siempre al mismo lado del barrio)
					var orden := absf(c.distance_to(barrio) - lejos) + (hash([semilla, eo, paso, l, int(eje)]) % 160)
					lista_c.append([orden, c, f])
	lista_c.sort_custom(func(a, b): return a[0] < b[0])
	for x in lista_c:
		if estorbo(x[1], x[2], hasta) == "":
			return [x[1], x[2]]
	return []


## Los carteles y paradas sueltos de la ruta (propaganda.gd) también reservan su sitio, y hay uno cada 50 m:
## con ellos no entra ningún cerro. Son los únicos que ceden; todo lo demás del mapa se queda donde estaba.
func _reservas_firmes() -> Array:
	var sueltos := {}
	var prop: Node = mundo.modulo("propaganda")
	if prop:
		for s in prop._sitios:
			sueltos[Vector2i(roundi(s.pos.x), roundi(s.pos.z))] = true
	return mundo.mundo_grande.reservas.filter(func(r: Rect2) -> bool:
		return r.size.x > 10.5 or not sueltos.has(Vector2i(r.get_center().round())))


func _quitar_carteles(zona: Rect2) -> void:
	var prop: Node = mundo.modulo("propaganda")
	if prop == null:
		return
	var fuera := func(s: Dictionary) -> bool: return zona.has_point(Vector2(s.pos.x, s.pos.z))
	for s in prop._sitios.filter(fuera):
		var p := Vector2(s.pos.x, s.pos.z)
		mundo.mundo_grande.reservas = mundo.mundo_grande.reservas.filter(func(r: Rect2) -> bool:
			return r.size.x > 10.5 or r.get_center().distance_to(p) > 0.6)
		prop._sitios.erase(s)


## Qué impide poner un cerro ahí; "" si el sitio vale.
func estorbo(c: Vector2, f: Vector2, hasta: float) -> String:
	var mg: Node3D = mundo.mundo_grande
	var m := hasta - 4.0
	var r := Rect2(c - Vector2(m, m), Vector2(m, m) * 2.0)
	if mg.barrio.grow(60).intersects(r):
		return "barrio"
	for q in _firmes:
		if q.grow(10).intersects(r):
			return "reserva"
	for x: float in mg.carreteras_z:
		if x > r.position.x - 3.0 and x < r.end.x + 3.0:
			return "carretera"
	for z: float in mg.carreteras_x:
		if z > r.position.y - 3.0 and z < r.end.y + 3.0:
			return "carretera"
	for o in lista:  # nunca dos juntos
		if o.centro.distance_to(c) < o.radio + hasta + 250.0:
			return "otro cerro"
	if mg.relieve:  # ni encima de los cerros de los legendarios (modulos/legendarios.gd)
		for q: Dictionary in mg.relieve.cerros:
			var cerca: Vector2 = (q["c"] as Vector2).clamp(r.position, r.end)
			if cerca.distance_to(q["c"]) < q["radio"] + 40.0:
				return "cerro de un legendario"
	var pie := c + f * hasta
	for i in range(-3, 4):
		var p := pie + Vector2(-f.y, f.x) * i * 12.0
		if mg.costa and (mg.costa.en_puente(p.x, p.y, 8.0) or mg.costa.moja(p.x, p.y)):
			return "agua en el pie"
	for i in 10:
		for j in 10:
			var p := r.position + r.size * Vector2(i, j) / 9.0
			if mg.bioma(p.x, p.y) == "lago" or (mg.costa and mg.costa.estorba(p.x, p.y, 12.0)):
				return "lago o costa"
	return ""


# ---------------------------------------------------------------- la mina

## Altura que se pisa dentro de una mina; -INF fuera de ellas.
func pisa(p: Vector3) -> float:
	for c in lista:
		if c.cueva_mundo.has_point(Vector2(p.x, p.z)):
			return c.pisa_cueva(p)
	return -INF


func en_mina(p: Vector3) -> bool:
	for c in lista:
		if c.en_cueva(p):
			return true
	return false


## 0 a 1: cuánto se nota estar dentro (para la luz y la niebla).
func oscuridad() -> float:
	return _luz


## 0 a 1: cuánto se nota tener un cerro al lado (la niebla se abre).
func cerca() -> float:
	return _cerca


func _process(delta: float) -> void:
	if lista.is_empty() or mundo.jugador == null:
		return
	_luz = move_toward(_luz, 1.0 if _dentro else 0.0, delta * 1.6)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.15
	var j: Vector3 = mundo.jugador.global_position
	var antes := _dentro
	_dentro = en_mina(j)
	if antes != _dentro:
		Cobijos.de(mundo).revisar()  # (dentro no nieva a ninguna altura)
	_mirar_ladera(j)
	_cerca = 0.0
	for c in lista:
		_cerca = maxf(_cerca, 1.0 - smoothstep(c.radio + 40.0, c.radio + 220.0, c.centro.distance_to(Vector2(j.x, j.z))))
	for n in _nodos:
		n.mirar(j, _dentro)
	_esconder_campo(j, _dentro and not mundo.primera_persona)


## La cámara de arriba está a 8 m del jugador: en la ladera, el cerro puede quedar en medio. Aquí se mira
## cuánto hay que levantarla (cada poco, que las alturas cuestan) y sobre_la_ladera la mueve en cada fotograma.
func _mirar_ladera(j: Vector3) -> void:
	_inclinar = 0.0
	if mundo.primera_persona or _dentro or _cerca <= 0.0 or not lista.any(func(c): return c.zona.has_point(Vector2(j.x, j.z))):
		return
	var d: Vector3 = mundo.camara.global_position - j
	var plano := Vector2(d.x, d.z)
	if plano.length() < 0.3:
		return
	var dir := plano.normalized()
	var hasta := (d.length() + 1.0) * 0.65
	for i in range(1, 8):
		var x := hasta * i / 7.0
		var h: float = MundoVivo.altura(Vector3(j.x + dir.x * x, 500.0, j.z + dir.y * x)) - j.y + 0.8
		_inclinar = maxf(_inclinar, atan2(h, x))
	_inclinar = minf(_inclinar, 1.42)


func sobre_la_ladera(camara: Camera3D, pos: Vector3, delta: float) -> void:
	var mira := pos + Vector3(0, 0.6, 0)
	var d := camara.global_position - mira
	var plano := Vector2(d.x, d.z)
	var ahora := atan2(d.y, plano.length())
	_inclinado = lerpf(_inclinado, maxf(_inclinar - ahora, 0.0), 1.0 - exp(-4.0 * delta))
	if _inclinado < 0.005 or plano.length() < 0.05:
		return
	var a := minf(ahora + _inclinado, 1.45)
	var dir := plano.normalized() * cos(a) * d.length()
	camara.global_position = mira + Vector3(dir.x, sin(a) * d.length(), dir.y)
	camara.look_at(mira)


## Desde arriba, para ver la mina hay que quitar el cerro de encima.
func _esconder_campo(j: Vector3, si: bool) -> void:
	if not si:
		for n in _escondidas:
			if is_instance_valid(n):
				n.visible = true
		_escondidas.clear()
		return
	var mg: Node3D = mundo.mundo_grande
	for c: Vector2i in mg.parcelas:
		var n = mg.parcelas[c]
		if n is Node3D and is_instance_valid(n) and n.visible and Vector2(c.x * 64.0 + 32.0 - j.x, c.y * 64.0 + 32.0 - j.z).length() < 330.0:
			n.visible = false
			_escondidas.append(n)


# ---------------------------------------------------------------- grupo "techos" y lluvia

func cubre(c: Vector2i) -> bool:
	if mundo.jugador == null:
		return false
	var p := Vector3(c.x + 0.5, mundo.jugador.global_position.y, c.y + 0.5)
	return en_mina(p) or a_cubierto(p) and _en_caseta(p)


func _en_caseta(p: Vector3) -> bool:
	for n in _nodos:
		if n.en_caseta(p, true):
			return true
	return false


func a_cubierto(p: Vector3) -> bool:
	for c in lista:
		if c.zona.has_point(Vector2(p.x, p.z)):
			if _dentro and c.a_cueva(c.a_local(p.x, p.z)).x > 0.5:
				return true  # (dentro de la mina, el cerro entero es techo)
			return c.pisa_cueva(Vector3(p.x, 1.0, p.z)) > -INF or _nodos[c.numero].en_caseta(Vector3(p.x, INF, p.z))
	return false


func alto_cobijo(p: Vector3) -> float:
	for c in lista:
		if c.zona.has_point(Vector2(p.x, p.z)):
			if _dentro and c.a_cueva(c.a_local(p.x, p.z)).x > 0.5:
				return 300.0
			var h: float = _nodos[c.numero].techo_caseta(p)
			return h if h > -INF else 5.0
	return 2.4


func poner_visto(_visto: bool, _suave := false) -> void:
	pass


func rectangulos() -> Array:
	return []

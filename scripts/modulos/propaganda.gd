extends Node3D
## PROPAGANDA (23/12/2026): afiches en las paredes, vallas de carretera, paradas, columnas, tablones,
## pancartas y altavoces; y Radio Unanimidad en las radios de casa y en los vehículos.
## Lo de las carreteras se levanta cuando te acercas (cola Reparto) y se quita al alejarte.
## La radio (scripts/3d/propaganda/emisora.gd): el botón pasa apagada -> emisora 1, 2, 3, 4 -> apagada, igual en
## el vehículo (extra "radio" = número), en las radios de casa y en la de bolsillo (objeto "radio_portatil").
## Interruptor F2 "propaganda": apagado, no hay nada de esto y la radio es la de antes.
## Para otros módulos: pegar_afiche(padre, posición, giro) pone un afiche al azar en cualquier pared,
## y altavoz(posición, giro) planta un altavoz que funciona.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Afiches = preload("res://scripts/3d/propaganda/afiches.gd")
const Emisora = preload("res://scripts/3d/propaganda/emisora.gd")
const Altavoz = preload("res://scripts/3d/propaganda/altavoz_3d.gd")
const Modulos = preload("res://scripts/modulos/modulos.gd")
const LEJOS := 1500.0  # metros de carretera con propaganda, a cada lado del barrio
const VER := 230.0  # a menos de esto se levanta; a más de VER + 40 se quita
## Los vehículos sin radio (los demás la traen)
const SIN_RADIO := ["monopatin", "segway", "bici_carga", "silla", "cross", "fm_cross", "sidecar", "cortadora", "chocador", "acoplado", "trailer",
	"bote", "cisne", "inodoro", "supermercado", "cama", "zapatilla"]

var mundo: Node3D
var emisora: CanvasLayer
var altavoces: Array[Node3D] = []
var _sitios: Array = []  # {"tipo", "pos", "giro", "cual", "nodo"} de las carreteras
var _afiches: Array[Node3D] = []  # los pegados en paredes
var _radios := {}  # vehículo -> receptor encendido
var _bolsillo: AudioStreamPlayer3D  # la radio de bolsillo encendida
var _bolsillo_n := 0  # y en qué emisora está
var _espera := 0.0
var _espera_ruido := 0.0
var _mazo: Array = []
var _rnd: RandomNumberGenerator


## Vallas y pancartas salen a mitad de partida: sus materiales se preparan en la pantalla de carga.
func materiales_para_precalentar() -> Array:
	return Afiches.HOJAS.keys().map(func(h): return Afiches.material(h))


func poner_lugares() -> void:
	Afiches.precargar()
	Atrezo.mat("madera_mueble", Color(0.5, 0.42, 0.36), 1.0)  # (los postes de las pancartas)
	_rnd = Modulos.azar(mundo.semilla_mapa, "propaganda")
	_barrio()
	_junto_a_lugares()
	_carreteras()


func empezar(nueva: bool) -> void:
	emisora = Emisora.new()
	emisora.mundo = mundo
	add_child(emisora)
	for a in altavoces:
		a.emisora = emisora
		a.mundo = mundo
		add_child(a)
	_en_paredes.call_deferred()  # después de juntar las piezas del barrio (fundir_barrio.gd)
	Fisica.cambiada.connect(func(clave, _valor):
		if clave == "propaganda":
			_segun_interruptor())
	_segun_interruptor.call_deferred()
	if nueva and (not Red.activa() or Red.es_anfitrion()):
		_radios_por_el_suelo.call_deferred()


func guardar() -> Dictionary:
	return {"altavoces": altavoces.map(func(a): return [a.encendido, a.balazos])}


func cargar(d: Dictionary) -> void:
	var lista: Array = d.get("altavoces", [])
	for i in mini(lista.size(), altavoces.size()):
		altavoces[i].poner_estado(lista[i][0], lista[i][1])


func _segun_interruptor() -> void:
	var si: bool = Fisica.on("propaganda")
	visible = si
	process_mode = Node.PROCESS_MODE_INHERIT if si else Node.PROCESS_MODE_DISABLED
	emisora.visible = si
	for a in _afiches:
		if is_instance_valid(a):
			a.visible = si
	for a in altavoces:  # apagado: ni se usan ni estorban
		if si and not a.is_in_group("interactuables"):
			a.add_to_group("interactuables")
		elif not si and a.is_in_group("interactuables"):
			a.remove_from_group("interactuables")
	for c in find_children("*", "CollisionShape3D", true, false):
		c.set_deferred("disabled", not si)
	if not si:
		for v in _radios.keys():
			emisora.apagar(_radios[v])
		_radios.clear()
		_poner_bolsillo(0)
		if is_instance_valid(mundo.radio):
			mundo.radio.apagar(emisora)


# ---------------------------------------------------------------- poner carteles

## El siguiente afiche del mazo: no se repite ninguno hasta que salieron todos.
func _carta() -> int:
	if _mazo.is_empty():
		_mazo = range(Afiches.CUANTOS.afiches)
	return _mazo.pop_at(_rnd.randi() % _mazo.size())


## Un afiche al azar pegado en `padre` (posición del centro y giro: mira a +Z sin girar).
func pegar_afiche(padre: Node3D, pos: Vector3, giro: float, alto := 1.05) -> void:
	var a := Afiches.crear(padre, "afiches", _carta(), alto, _rnd.randf_range(0.1, 0.6), _rnd.randf_range(0.05, 0.5), _rnd.randf() * 90.0, 0.06)
	a.position = pos
	a.rotation = Vector3(0, giro, _rnd.randf_range(-0.05, 0.05))
	_afiches.append(a)


func altavoz(pos: Vector3, giro: float) -> void:
	var a := Node3D.new()
	a.set_script(Altavoz)
	a.position = pos
	a.rotation.y = giro
	altavoces.append(a)
	if emisora:
		a.emisora = emisora
		a.mundo = mundo
		add_child(a)


func _en_paredes() -> void:
	var lados := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]
	var puestos: Array[Vector2] = []
	var candidatas: Array = mundo.paredes.duplicate()
	for i in range(candidatas.size() - 1, 0, -1):
		var j := _rnd.randi_range(0, i)
		var x = candidatas[i]
		candidatas[i] = candidatas[j]
		candidatas[j] = x
	for p in candidatas:
		if puestos.size() >= 26:
			break
		var c := Vector2i(floori(p[1]), floori(p[2]))
		if mundo._letra(c.x, c.y) != "#" or not is_instance_valid(p[0]):
			continue
		var aqui := Vector2(p[1], p[2])
		if puestos.any(func(q): return q.distance_to(aqui) < 2.6):
			continue
		for l in lados:
			var al_lado := Vector2i(absi(l.y), absi(l.x))
			if mundo._letra(c.x + l.x, c.y + l.y) in mundo.INTERIOR or mundo._letra(c.x + l.x, c.y + l.y) in "#DO":
				continue
			if mundo._letra(c.x + al_lado.x, c.y + al_lado.y) != "#" or mundo._letra(c.x - al_lado.x, c.y - al_lado.y) != "#":
				continue
			var fuera := Vector3(l.x, 0, l.y)
			pegar_afiche(p[0], fuera * (mundo.GROSOR_PARED / 2.0 + 0.012) + Vector3(0, 1.62, 0), atan2(fuera.x, fuera.z), _rnd.randf_range(1.0, 1.25))
			puestos.append(aqui)
			break


## En las aceras del barrio: altavoces, columna, tablón y parada.
func _barrio() -> void:
	var libres: Array[Vector2i] = []
	for y in mundo.MAPA.size():
		for x in String(mundo.MAPA[y]).length():
			# acera con la carretera al sur (se ve de frente desde arriba)
			if mundo._letra(x, y) != "_" or mundo._letra(x, y + 1) != "=":
				continue
			var solo := true
			for d in range(-2, 3):
				if mundo._letra(x + d, y) != "_":
					solo = false
			if solo:
				libres.append(Vector2i(x, y))
	for tipo in ["altavoz", "columna", "parada", "tablon", "altavoz", "columna"]:
		if libres.is_empty():
			return
		var c: Vector2i = libres[_rnd.randi() % libres.size()]
		var pos := Vector3(c.x + 0.5, 0, c.y + 0.5)
		match tipo:
			"altavoz": altavoz(pos, 0.0)
			"parada": _parada(self, pos + Vector3(0, 0, -0.55), 0.0)
			"columna": _columna(self, pos)
			"tablon": _tablon(self, pos + Vector3(0, 0, -0.2), 0.0)
		var ancho := 2 if tipo == "parada" else 0
		for d in range(-ancho, ancho + 1):
			var k := Vector2i(c.x + d, c.y)
			if mundo.rejilla.is_in_boundsv(k):
				mundo.rejilla.set_point_solid(k, true)
				mundo.rejilla_romper.set_point_solid(k, true)
		libres = libres.filter(func(q): return absi(q.x - c.x) + absi(q.y - c.y) * 3 > 6)


## Un tablón o una columna y a veces un altavoz delante de los lugares (gasolinera, granja...).
func _junto_a_lugares() -> void:
	var mg: Node3D = mundo.mundo_grande
	var puestos := 0
	for zona: Rect2 in mg.reservas.duplicate():
		if puestos >= 9 or zona.size.x < 9.0 or zona.size.y < 9.0 or zona.size.x > 120.0:
			continue
		var x := zona.position.x + zona.size.x * _rnd.randf_range(0.2, 0.8)
		var z := zona.end.y + 2.7
		if not _libre(x, z, 2.0):
			continue
		var pos := Vector3(x, mg.altura(x, z), z)
		match puestos % 3:
			0: altavoz(pos, 0.0)
			1: _tablon(self, pos, 0.0)
			2: _columna(self, pos)
		mg.reservar(Rect2(x - 1.5, z - 1.5, 3, 3))
		puestos += 1


func _libre(x: float, z: float, r: float) -> bool:
	var mg: Node3D = mundo.mundo_grande
	if mg.barrio.grow(3.0).has_point(Vector2(x, z)) or mg.en_carretera(x, z, r) or mg._reservado(x, z, r) or (mg.costa and mg.costa.impide(x, z)):
		return false
	for d in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if mg.agua_en(x + d.x, z + d.y) != Vector2.ZERO:
			return false
	return true


func _carreteras() -> void:
	var mg: Node3D = mundo.mundo_grande
	var centro: Vector2 = mg.barrio.get_center()
	for eo in [true, false]:
		for eje: float in (mg.carreteras_x if eo else mg.carreteras_z):
			var medio: float = centro.x if eo else centro.y
			var a := medio - LEJOS
			var n := 0
			while a < medio + LEJOS:
				a += _rnd.randf_range(42.0, 62.0)
				n += 1
				if mg._cerca_de_cruce(a, eo) or mg._cerca_de_cruce(a + 6.0, eo) or mg._cerca_de_cruce(a - 6.0, eo):
					continue
				var tipo: String = ["valla", "afuera", "valla", "parada", "valla", "pancarta"][n % 6]
				var lado := -1.0 if eo or _rnd.randf() < 0.5 else 1.0
				var lejos: float = {"valla": 9.5, "parada": 5.4, "afuera": 5.0, "pancarta": 0.0}[tipo]
				if tipo == "pancarta" and eo:
					lejos = 6.0  # a lo largo de la carretera, entre dos postes
				var p := Vector2(a, eje + lado * lejos) if eo else Vector2(eje + lado * lejos, a)
				if tipo == "pancarta":
					if mg.barrio.grow(4.0).has_point(p) or (mg.costa and mg.costa.impide(p.x, p.y, eo)):
						continue
				elif not _libre(p.x, p.y, 1.4 if tipo != "valla" else 4.2):
					continue
				var giro := 0.0
				if eo:
					giro = _rnd.randf_range(-0.3, 0.3) if tipo == "valla" else 0.0
				elif tipo == "valla":
					giro = -lado * _rnd.randf_range(0.25, 0.5)
				elif tipo != "pancarta":
					giro = -lado * PI / 2.0
				if tipo == "valla" or tipo == "parada":
					var mitad := Vector2(5.0, 3.5) if tipo == "valla" else Vector2(2.6, 2.6)
					mg.reservar(Rect2(p - mitad, mitad * 2.0))
				_sitios.append({"tipo": tipo, "pos": Vector3(p.x, mg.altura(p.x, p.y), p.y), "giro": giro, "cual": _rnd.randi(), "valla": _sitios.size(), "nodo": null})


## Con las calles nuevas ya trazadas: los carteles de donde la carretera dobló se van a la orilla de
## la nueva más cercana (o se quitan), y todos se apoyan en el suelo de ahora.
func seguir_red() -> void:
	var mg: Node3D = mundo.mundo_grande
	var red: RedCaminos = mg.red
	var quedan := []
	for s: Dictionary in _sitios:
		var p := Vector2(s.pos.x, s.pos.z)
		var cerca := red.cerca(p.x, p.y, 1, 1)
		if cerca.x > 14.0 or red.tunel(p.x, p.y, 8.0) > -INF:
			continue
		if s.tipo != "pancarta" and red.cerca(p.x, p.y, 2, 4).x < 1.5:
			continue
		s.pos.y = mg.altura(p.x, p.y)
		quedan.append(s)
	_sitios = quedan
	for n in get_children():
		if n is Node3D and n not in _afiches and not mg.barrio.has_point(Vector2(n.position.x, n.position.z)) and absf(n.position.y) < 30.0:
			n.position.y = mg.altura(n.position.x, n.position.z)


func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.4
	var yo: Vector3 = mundo.jugador.global_position
	for s in _sitios:
		var d := Vector2(s.pos.x - yo.x, s.pos.z - yo.z).length()
		if s.nodo == null and d < VER:
			var n := Node3D.new()
			s.nodo = n
			Reparto.encargar(_levantar.bind(s, n), Reparto.NORMAL + d / 1000.0)
		elif s.nodo != null and d > VER + 40.0:
			if s.nodo.is_inside_tree():
				Reparto.borrar(s.nodo)
			else:
				s.nodo.queue_free()
			s.nodo = null
	_radios_de_vehiculos()


func _levantar(s: Dictionary, n) -> void:  # (n sin tipo: si ya se borró, un Node3D daría error)
	if not is_instance_valid(n) or s.nodo != n:
		return
	n.position = s.pos
	n.rotation.y = s.giro
	add_child(n)
	var r := RandomNumberGenerator.new()
	r.seed = s.cual
	match s.tipo:
		"valla":
			Afiches.modelo(n, "valla")
			var v := Afiches.crear(n, "vallas", s.valla * 5, 3.8, r.randf_range(0.2, 0.7), r.randf_range(0.2, 0.8), r.randf() * 90.0)
			v.position = Vector3(0, 4.5, 0.13)
		"parada": _parada(n, Vector3.ZERO, 0.0, r)
		"afuera":
			if r.randf() < 0.5: _tablon(n, Vector3.ZERO, 0.0, r)
			else: _columna(n, Vector3.ZERO, r)
		"pancarta": _pancarta(n, r)


func _parada(padre: Node3D, pos: Vector3, giro: float, r: RandomNumberGenerator = _rnd) -> void:
	var m := Afiches.modelo(padre, "parada", pos, giro)
	for x in [-0.75, 0.0, 0.75]:
		if r.randf() < 0.8:
			var a := Afiches.crear(m, "afiches", r.randi(), 0.95, r.randf_range(0.2, 0.9), r.randf_range(0.2, 0.7), r.randf() * 90.0)
			a.position = Vector3(x, 1.45 + r.randf_range(-0.06, 0.06), -0.555)
			a.rotation.z = r.randf_range(-0.06, 0.06)


func _columna(padre: Node3D, pos: Vector3, r: RandomNumberGenerator = _rnd) -> void:
	var m := Afiches.modelo(padre, "columna", pos, r.randf_range(-0.3, 0.3))
	for i in 4:
		var a := Afiches.crear_curvo(m, r.randi(), 1.28, 0.614 + i * 0.001, r.randf_range(0.2, 0.8), r.randf() * 90.0)
		a.position = Vector3(0, 1.62, 0)
		a.rotation.y = i * TAU / 4.0


func _tablon(padre: Node3D, pos: Vector3, giro: float, r: RandomNumberGenerator = _rnd) -> void:
	var m := Afiches.modelo(padre, "tablon", pos, giro)
	for x in [-0.6, 0.02, 0.62]:
		var a := Afiches.crear(m, "afiches", r.randi(), r.randf_range(0.72, 0.88), r.randf_range(0.2, 0.7), 0.4, r.randf() * 90.0)
		a.position = Vector3(x, 1.5 + r.randf_range(-0.05, 0.05), 0.048 + absf(x) * 0.002)
		a.rotation.z = r.randf_range(-0.07, 0.07)


## Tela roja entre dos postes de madera: cruza la carretera norte-sur y va a lo largo de las otras.
func _pancarta(n: Node3D, r: RandomNumberGenerator) -> void:
	var madera := Atrezo.mat("madera_mueble", Color(0.5, 0.42, 0.36), 1.0)
	var cable := Atrezo.color(Color(0.1, 0.1, 0.1), 0.8)
	for x in [-4.9, 4.9]:
		Atrezo.cilindro(n, 0.09, 0.12, 7.0, Vector3(x, 3.3, 0), madera, Vector3(0, 0, x * 0.006), 8)
		var poste := Node3D.new()
		poste.position.x = x
		n.add_child(poste)
		Atrezo.choque_cilindro(poste, 0.14, 4.0)
	for y in [4.72, 6.1]:
		Atrezo.cilindro(n, 0.012, 0.012, 9.8, Vector3(0, y, -0.02), cable, Vector3(0, 0, PI / 2), 5)
	var p := Afiches.crear(n, "pancartas", r.randi(), 1.4, r.randf_range(0.2, 0.6), 0.5, r.randf() * 90.0)
	p.position = Vector3(0, 5.4, 0)


# ---------------------------------------------------------------- radio en los vehículos

func con_radio(v: Node3D) -> bool:
	return Fisica.on("propaganda") and not v.modelo in SIN_RADIO and not v.explotado and not v.le_falta("bateria")


func _unhandled_input(evento: InputEvent) -> void:
	var v: Node3D = mundo.coche_actual
	if v and evento.is_action_pressed("radio_coche") and con_radio(v):
		var n: int = Emisora.siguiente(numero_radio(v))
		v.poner_extra("radio", n)
		emisora.anunciar(n)
		_espera = 0.0


## La emisora de un vehículo (0 = apagada). Las partidas viejas guardaban solo sí o no.
static func numero_radio(v: Node3D) -> int:
	return clampi(int(v.extra.get("radio", 0)), 0, Emisora.Textos.EMISORAS.size())


func _radios_de_vehiculos() -> void:
	var suena := {}
	for v in get_tree().get_nodes_in_group("vehiculos"):
		var n := numero_radio(v)
		if n > 0 and con_radio(v):
			suena[v] = true
			if not _radios.has(v):
				_radios[v] = emisora.encender(v, Vector3(0, 1.0, 0), 13.0, 1.0, n)
			elif int(_radios[v].get_meta("emisora")) != n - 1:
				emisora.sintonizar(_radios[v], n)
	for v in _radios.keys():
		if not suena.has(v):
			emisora.apagar(_radios[v])
			_radios.erase(v)
	if _bolsillo and mundo.mochila.cantidad(mundo.OBJETOS["radio_portatil"]["nombre"]) <= 0:
		_poner_bolsillo(0)  # la tiraste o la guardaste: ya no la llevas
	_espera_ruido -= 0.4
	if _espera_ruido <= 0.0:
		_espera_ruido = 6.0
		for v in _radios:
			if v.mio():
				mundo.energia_mundo.ruido(v.global_position, 14.0)
		if _bolsillo:
			mundo.energia_mundo.ruido(mundo.jugador.global_position, 8.0)


# ---------------------------------------------------------------- la radio de bolsillo

## Usarla desde la mochila: enciende, cambia de emisora y al final apaga. No se gasta (devuelve false).
func usar_objeto(tipo: String, _datos: Dictionary) -> bool:
	if tipo == "radio_portatil" and Fisica.on("propaganda"):
		var n: int = Emisora.siguiente(_bolsillo_n)
		_poner_bolsillo(n)
		emisora.anunciar(n)
		mundo.ventana_inventario.mostrar_nota("Radio off" if n == 0 else "Now playing: " + Emisora.nombre(n))
	return false


func _poner_bolsillo(n: int) -> void:
	_bolsillo_n = n
	if n == 0:
		if _bolsillo:
			emisora.apagar(_bolsillo)
			_bolsillo = null
	elif _bolsillo:
		emisora.sintonizar(_bolsillo, n)
	else:
		_bolsillo = emisora.encender(mundo.jugador, Vector3(0, 1.0, 0), 8.0, -5.0, n)


## Unas pocas tiradas por las aceras del barrio (las demás salen al registrar: datos/botin.gd).
func _radios_por_el_suelo() -> void:
	var rnd: RandomNumberGenerator = Modulos.azar(mundo.semilla_mapa, "radios")
	var puestas := 0
	for intento in 300:
		if puestas >= 3:
			return
		var x := rnd.randi_range(1, mundo.tamano_mapa.x - 2)
		var y := rnd.randi_range(1, mundo.tamano_mapa.y - 2)
		if mundo._letra(x, y) == "_" and not mundo.rejilla.is_point_solid(Vector2i(x, y)):
			var p := Vector3(x + 0.5, 0, y + 0.5)
			p.y = maxf(p.y, MundoVivo.altura(p))
			mundo._crear_objeto("radio_portatil", p, 1)
			puestas += 1

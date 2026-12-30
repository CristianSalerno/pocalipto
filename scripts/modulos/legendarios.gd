extends Node3D
## OBJETOS LEGENDARIOS (30/12/2026, pedidos por Pablo). Diez por mapa, uno de cada, en cofres rojos en la cima de
## cerros que se levantan solo para ellos: torres, tanques, el puño de piedra, trampolines de esquí y cápsulas caídas.
##   datos/legendarios.gd                    qué hace cada uno y sus pasos
##   scripts/3d/legendarios/sitio.gd         un lugar (estructura, baliza roja, escalera, guardianes)
##   scripts/3d/legendarios/cofre.gd         el cofre
##   scripts/3d/legendarios/aparato.gd       el objeto apoyado en el suelo, con su panel
##   scripts/3d/legendarios/efectos.gd       lo que hacen
## Las partidas viejas no reciben los lugares (cambiarían el suelo), pero los objetos funcionan igual.

const Fichas = preload("res://datos/legendarios.gd")
const Aparato = preload("res://scripts/3d/legendarios/aparato.gd")
const Efectos = preload("res://scripts/3d/legendarios/efectos.gd")
const Puesto = preload("res://scripts/3d/legendarios/puesto_encima.gd")
const Laika = preload("res://scripts/3d/legendarios/laika.gd")
const Sitio = preload("res://scripts/3d/legendarios/sitio.gd")
const LADO := 236.0  # metros libres que pide cada cerro
const RADIO_CERRO := 110.0
const ALTO_CERRO := 48.0
const RUMBOS := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]

var mundo: Node3D
var activo := false
var sitios: Array = []
var efectos: Node3D
var aparatos: Array = []
var estados := {}  # clave -> {paso, datos, cargas, dia}
var puesto: CanvasLayer
var laika: Node3D
var hongos: Array = []
var ajenos := {}  # "jugador_clave" -> el aparato que apoyó otro (solo se ve)
var _aviso := 150.0  # segundos hasta el rumor de las luces rojas (partida nueva)


func _ready() -> void:
	MundoVivo.epicos = self
	efectos = Efectos.new()
	add_child(efectos)
	efectos.configurar(self)
	set_process(false)


func _exit_tree() -> void:
	if MundoVivo.epicos == self:
		MundoVivo.epicos = null


# ---------------------------------------------------------------- los lugares

func poner_lugares() -> void:
	if not Fisica.on("legendarios") or mundo.en_patio():
		return
	if Red.es_cliente():
		if not Red.bienvenida.get("legendarios", false):
			return
	elif not mundo.datos_cargados.is_empty() \
			and mundo.datos_cargados.get("modulos", {}).get("legendarios", {"no": true}).has("no"):
		return
	activo = true
	var r: RandomNumberGenerator = mundo.modulos.azar(mundo.semilla_mapa, "legendarios")
	var claves: Array = _barajar(Fichas.CLAVES.duplicate(), r)
	var tipos: Array = _barajar(Sitio.TIPOS.keys() + Sitio.TIPOS.keys(), r)
	var mg: Node3D = mundo.mundo_grande
	var puestos: Array = []
	for i in claves.size():
		var c := _buscar(r, puestos, 500.0 if i < 3 else 1500.0, 1500.0 if i < 3 else 4300.0)
		if c == Vector2.INF:
			push_warning("Legendarios: no hubo lugar para " + claves[i])
			continue
		puestos.append(c)
		sitios.append({"clave": claves[i], "tipo": tipos[i], "c": c, "giro": r.randf() * TAU})
	# (primero se miden todos con el suelo de antes; después se levantan los cerros)
	var cerros: Array = []
	for s in sitios:
		cerros.append({"c": s["c"], "radio": RADIO_CERRO, "alto": ALTO_CERRO, "base": mg.relieve._campo(s["c"].x, s["c"].y)})
		mg.cumbres.append(Rect2(s["c"] - Vector2(8, 8), Vector2(16, 16)))
		if s["tipo"] == "trampolin":  # la pista baja 35 m: que no la crucen árboles
			for m in [14.0, 23.0, 32.0]:
				mg.cumbres.append(Rect2(s["c"] - Vector2(sin(s["giro"]), cos(s["giro"])) * m - Vector2(5, 5), Vector2(10, 10)))
	mg.relieve.cerros = cerros
	mg.relieve.olvidar_todo()
	for i in sitios.size():
		var s: Dictionary = sitios[i]
		var n: Node3D = Sitio.new()
		n.configurar(self, i, s["clave"], s["tipo"])
		n.position = Vector3(s["c"].x, mg.relieve.altura(s["c"].x, s["c"].y), s["c"].y)
		n.rotation.y = s["giro"]
		add_child(n)
		s["nodo"] = n


func _barajar(l: Array, r: RandomNumberGenerator) -> Array:
	for i in range(l.size() - 1, 0, -1):
		var k := r.randi_range(0, i)
		var x = l[i]
		l[i] = l[k]
		l[k] = x
	return l


func _buscar(r: RandomNumberGenerator, puestos: Array, de: float, hasta: float) -> Vector2:
	var mg: Node3D = mundo.mundo_grande
	var casas: Node = mundo.modulo("casas")
	for intento in 1500:
		var a := r.randf() * TAU
		var d := r.randf_range(de, hasta)
		var c := Vector2(mg.centro.x + cos(a) * d, mg.centro.z + sin(a) * d)
		if puestos.any(func(p: Vector2) -> bool: return p.distance_to(c) < LADO * 1.6):
			continue
		if mg.relieve._cuanto_relieve(c.x, c.y) < 0.995:
			continue
		if casas != null and not casas._zona_libre(Rect2(c - Vector2.ONE * LADO * 0.5, Vector2.ONE * LADO)):
			continue
		if not _tierra_firme(c):
			continue
		return c
	return Vector2.INF


## ¿Todo el cerro cae en seco? (la orilla de una laguna baja al agua y le cortaba una pared a la ladera)
func _tierra_firme(c: Vector2) -> bool:
	for radio in [35.0, 70.0, RADIO_CERRO]:
		for k in 16:
			var p: Vector2 = c + Vector2.from_angle(k * TAU / 16.0) * radio
			if mundo.mundo_grande.relieve._orilla_lago(p.x, p.y) < 0.2:
				return false
	return true


func clave_cofre(i: int) -> String:
	return "leg_cofre_%d" % i


func abierto(i: int) -> bool:
	return mundo.modulo("botin") != null and mundo.modulo("botin").ya_abierto(clave_cofre(i))


## Lo que se pisa arriba de las torres (-INF = aquí no hay nada). p.y dice en qué piso estás.
func altura(p: Vector3) -> float:
	for s in sitios:
		var c: Vector2 = s["c"]
		if absf(p.x - c.x) < 45.0 and absf(p.z - c.y) < 45.0 and s.has("nodo"):
			return s["nodo"].altura(p)
	return -INF


## Hacia dónde queda el legendario sin abrir más cercano.
func pista(pos: Vector3) -> String:
	var mejor := INF
	var hacia := Vector2.ZERO
	for i in sitios.size():
		var v: Vector2 = sitios[i]["c"] - Vector2(pos.x, pos.z)
		if v.length() < mejor and not abierto(i):
			mejor = v.length()
			hacia = v
	if mejor == INF:
		return "no more red lights out there." if activo else "nothing legendary on this old map."
	var rumbo: String = RUMBOS[posmod(roundi(atan2(hacia.x, -hacia.y) / (TAU / 8.0)), 8)]
	return "a red light blinks %d m to the %s." % [roundi(mejor / 10.0) * 10, rumbo]


# ---------------------------------------------------------------- partida

func empezar(nueva: bool) -> void:
	set_process(activo and nueva and not sitios.is_empty())


func _process(delta: float) -> void:
	_aviso -= delta
	if _aviso <= 0.0:
		set_process(false)
		mundo.mostrar_mensaje("Rumor: red lights blink on the high hills. The Party denies the hills.", 7.0)


func guardar() -> Dictionary:
	var l: Array = []
	for a in aparatos:
		l.append([a.clave, a.global_position, a.rotation.y])
	for a in ajenos.values():  # (lo que dejó apoyado un invitado sigue ahí al volver a cargar)
		l.append([a.clave, a.global_position, a.rotation.y])
	var d := {"aparatos": l, "estados": estados.duplicate(true), "hongos": hongos.duplicate()}
	if puesto != null:
		d["puesto"] = [puesto.clave, puesto.resta]
	if laika != null:
		d["laika"] = laika.resta
	if not activo:
		d["no"] = true
	return d


func cargar(d: Dictionary) -> void:
	estados = d.get("estados", {}).duplicate(true)
	for f in d.get("aparatos", []):
		if Fichas.FICHAS.has(f[0]):
			_apoyar(f[0], f[1], f[2])
	for p in d.get("hongos", []):
		apuntar_hongo(p)
	if d.has("puesto"):
		ponerse(d["puesto"][0], d["puesto"][1])
	if d.has("laika"):
		despertar_laika(d["laika"])


func pistas() -> Array:
	if puesto == null:
		return []
	var l: Array = [{"accion": "reparar", "texto": "Vent heat (hold: take off)"}]
	if puesto.clave == "leg_cohete":
		l.push_front({"accion": "rodar", "texto": "Fly (hold)"})
	return l


# ---------------------------------------------------------------- apoyar y guardar

func estado_de(clave: String) -> Dictionary:
	if not estados.has(clave):
		estados[clave] = {"paso": 0, "datos": {}, "cargas": int(Fichas.FICHAS[clave]["cargas"]), "dia": -1}
	return estados[clave]


func usar_objeto(tipo: String, _datos: Dictionary) -> bool:
	var v = mundo.ventana_inventario
	if mundo.coche_actual or mundo.bici_actual or mundo.a_cubierto():
		v.mostrar_nota("It needs open ground under the sky")
		return false
	if aparatos.any(func(a): return a.clave == tipo) or (puesto != null and puesto.clave == tipo) \
			or (tipo == "leg_laika" and laika != null):
		v.mostrar_nota("One is already working. Greed is capitalist.")
		return false
	var j: Node3D = mundo.jugador
	if j.trepando != null or (puesto != null and puesto.volando):
		return false
	var pos: Vector3 = j.global_position + Vector3(-sin(j.mirando), 0, -cos(j.mirando)) * 1.4
	var piso := MundoVivo.altura(pos)
	if absf(piso - j.global_position.y) > 1.0:
		v.mostrar_nota("The ground is too steep here")
		return false
	pos.y = piso
	_apoyar(tipo, pos, j.mirando)
	mundo.efectos.sonar("golpe_seco", pos, 0.8, 0.7)
	if v.visible:
		v.alternar()
	return true


func _apoyar(clave: String, pos: Vector3, giro: float) -> Node3D:
	var a: Node3D = Aparato.new()
	a.configurar(self, clave, estado_de(clave))
	add_child(a)
	a.global_position = pos
	a.rotation.y = giro
	aparatos.append(a)
	_avisar("puesto", pos, {"clave": clave, "giro": giro})
	return a


func _quitar_del_suelo(a: Node3D) -> void:
	aparatos.erase(a)
	_avisar("quitado", a.global_position, {"clave": a.clave, "estado": estado_de(a.clave).duplicate(true)})
	a.queue_free()


func recoger(a: Node3D) -> void:
	if not aparatos.has(a):
		return
	var clave: String = a.clave
	var pos := a.global_position
	_quitar_del_suelo(a)
	_devolver(clave, pos)


## A la mochila; si no entra (o ya no hay quien la lleve), al suelo.
func _devolver(clave: String, pos: Vector3) -> void:
	if mundo.supervivencia.esta_muerto or mundo.recoger(clave, 1) == 0:
		mundo._crear_objeto(clave, pos, 1)


# ---------------------------------------------------------------- ponerlos en marcha

func lanzar(a: Node3D) -> void:
	var clave: String = a.clave
	var e := estado_de(clave)
	var d: Dictionary = e["datos"]
	var pos := a.global_position
	var ficha: Dictionary = Fichas.FICHAS[clave]
	e["paso"] = 0
	e["datos"] = {}
	match clave:
		"leg_clima":
			difundir("clima", pos, {"clima": d.get("clima", "despejado")})
		"leg_tesla":
			difundir("tesla", pos, {})
		"leg_sputnik":
			var p: Vector3 = pos - a.global_basis.z * float(d.get("lejos", 60.0))
			p.y = MundoVivo.altura(p + Vector3.UP * 0.5)
			e["dia"] = int(mundo.reloj.dia)
			difundir("orbital", p, {})
		"leg_exo", "leg_cohete":
			_quitar_del_suelo(a)
			ponerse(clave, Puesto.DURA[clave])
			return
		"leg_samovar":
			difundir("te", pos, {})
		"leg_acordeon":
			difundir("baile", pos, {})
		"leg_laika":
			_quitar_del_suelo(a)
			despertar_laika(Laika.DURA)
			return
		"leg_valija":
			_quitar_del_suelo(a)
			estados.erase(clave)
			difundir("bomba", pos, {"giro": a.rotation.y})
			return
		"leg_copiadora":
			var tipo := String(d.get("objeto", ""))
			var dt: Dictionary = mundo.mochila.datos_de_tipo(tipo)
			if dt.is_empty() or mundo.mochila.cantidad(dt["nombre"]) <= 0:
				mundo.mostrar_mensaje("The glass is empty. The copier copied nothing, perfectly.", 4.0)
				return
			mundo._crear_objeto(tipo, pos + a.global_basis.z * 0.8, 1)
			mundo.mostrar_mensaje("Copied: %s. The original has been denounced." % dt["nombre"], 4.0)
	if int(ficha["cargas"]) > 0:
		e["cargas"] = int(e["cargas"]) - 1
		if e["cargas"] <= 0:
			_quitar_del_suelo(a)
			estados.erase(clave)
			difundir("humo", pos, {})
			mundo._crear_objeto("h", pos, 4)
			mundo._crear_objeto("cobre", pos + Vector3(0.5, 0, 0), 2)
			mundo.mostrar_mensaje("%s has served the people. It is scrap now." % String(ficha["titulo"]).capitalize(), 4.0)
			return
	_avisar("cuenta", pos, {"clave": clave, "estado": e.duplicate(true)})


func ponerse(clave: String, cuanto: float) -> void:
	quitarse()
	puesto = Puesto.new()
	mundo.add_child(puesto)
	puesto.configurar(self, clave, cuanto)


func quitarse() -> void:
	if puesto == null:
		return
	var clave: String = puesto.clave
	puesto.soltar()
	puesto = null
	_devolver(clave, mundo.jugador.global_position)


func despertar_laika(cuanto: float) -> void:
	if laika != null:
		return
	laika = Laika.new()
	laika.configurar(self, cuanto)
	add_child(laika)
	var p: Vector3 = mundo.jugador.global_position + Vector3(1.2, 0, 0.8)
	p.y = MundoVivo.altura(p)
	laika.global_position = p


func dormir_laika(_agotada: bool) -> void:
	if laika == null:
		return
	var pos: Vector3 = laika.global_position
	var giro: float = laika.rotation.y
	laika.queue_free()
	laika = null
	_apoyar("leg_laika", pos, giro)


func apuntar_hongo(pos: Vector3) -> void:
	hongos.append(pos)
	efectos.poner_hongo(pos)


# ---------------------------------------------------------------- online

func difundir(nombre: String, pos: Vector3, datos: Dictionary) -> void:
	efectos.hacer(nombre, pos, datos)
	_avisar(nombre, pos, datos)


func _avisar(nombre: String, pos: Vector3, datos: Dictionary) -> void:
	if Red.extra.en_marcha():
		Red.extra.legendarios.mandar(nombre, pos, datos)


## Llega de otro jugador (red_legendarios.gd).
func de_otro(quien: int, nombre: String, pos: Vector3, datos: Dictionary) -> void:
	if datos.has("estado"):
		poner_estado(datos.get("clave", ""), datos["estado"])
	if nombre == "cuenta":
		return
	var id := "%d_%s" % [quien, datos.get("clave", "")]
	if nombre in ["puesto", "quitado"]:
		if ajenos.has(id):
			ajenos[id].queue_free()
			ajenos.erase(id)
		if nombre == "puesto" and Fichas.FICHAS.has(datos.get("clave", "")):
			var a: Node3D = Aparato.new()
			a.de_otro = true
			a.configurar(self, datos["clave"], {"paso": 0, "datos": {}, "cargas": 1, "dia": -1})
			add_child(a)
			a.global_position = pos
			a.rotation.y = float(datos.get("giro", 0.0))
			ajenos[id] = a
		return
	efectos.hacer(nombre, pos, datos)


## Los usos gastados y los pasos hechos van con el objeto: si me lo pasan, sigue como estaba.
func poner_estado(clave: String, estado: Dictionary) -> void:
	if not Fichas.FICHAS.has(clave) or aparatos.any(func(a): return a.clave == clave):
		return
	if int(Fichas.FICHAS[clave]["cargas"]) > 0 and int(estado.get("cargas", 0)) <= 0:
		estados.erase(clave)  # se gastó del todo: el próximo será nuevo
	else:
		estados[clave] = estado.duplicate(true)


## Se fue un jugador: lo que tenía apoyado queda en el suelo, para que no se pierda un objeto único.
func se_fue(quien: int) -> void:
	for id in ajenos.keys():
		if id.begins_with("%d_" % quien):
			if Red.es_anfitrion():
				mundo._crear_objeto(ajenos[id].clave, ajenos[id].global_position, 1)
			ajenos[id].queue_free()
			ajenos.erase(id)


# ---------------------------------------------------------------- pruebas (menú F2)

func prueba_soltar() -> void:
	var j: Node3D = mundo.jugador
	for i in Fichas.CLAVES.size():
		var a := i * TAU / 10.0
		mundo._crear_objeto(Fichas.CLAVES[i], j.global_position + Vector3(cos(a), 0, sin(a)) * 2.5, 1)


## Todo lo que piden los pasos, a los pies.
func prueba_materiales() -> void:
	var falta := {}
	for clave in Fichas.CLAVES:
		for p in Fichas.FICHAS[clave]["pasos"]:
			if p["tipo"] == "material":
				falta[p["que"]] = int(falta.get(p["que"], 0)) + int(p["n"])
	for tipo in falta:
		mundo.soltar_en_suelo(tipo, falta[tipo])

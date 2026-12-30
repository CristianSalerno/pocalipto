extends Node3D
## HOGAR: que las casas sirvan para algo (MS-20). Ventanas por las que se entra, agua que se usa, piscinas
## y el balde que apaga fuegos. Cada cosa tiene su archivo en scripts/3d/hogar/; aquí están lo que se guarda
## en la partida y lo que se cuenta a los demás jugando en compañía.
##
## Ventanas: estados = {clave: "abierta" | "cerrada" | "rota" | "limpia"}. La clave sale del sitio y el piso, así
## vale igual para las del barrio, las casas nuevas (que se montan y desmontan) y las de Thornville.

const VentanaUso = preload("res://scripts/3d/hogar/ventana_uso.gd")
const Balde = preload("res://scripts/3d/hogar/balde.gd")
const Apagar = preload("res://scripts/3d/hogar/apagar.gd")
const Piscinas = preload("res://scripts/3d/hogar/piscinas.gd")
const CasaInicial = preload("res://scripts/3d/hogar/casa_inicial.gd")
const AguaCasa = preload("res://scripts/3d/hogar/agua_casa.gd")

var mundo: Node3D
var ventanas: Node  # ventana_uso.gd
var agua: Node  # agua_casa.gd
var balde: Node3D  # balde.gd
var fuegos: Node3D  # apagar.gd
var piscinas: Node3D  # piscinas.gd
var casa_inicial: Node3D  # casa_inicial.gd
var estados := {}
var _gotas: Array[CPUParticles3D] = []
var _gota := 0
var _sitios_sueltas := PackedVector2Array()  # dónde está cada una (no se mueven): se pregunta en cada paso
var _sueltas: Array = []  # ventanas de Thornville (no son de ningún edificio nuevo)
var callado := false  # true mientras se aplica algo que ya se sabe (al cargar, al montar, lo que cuenta otro)


func _ready() -> void:
	add_to_group("modulo_hogar")
	ventanas = VentanaUso.new()
	ventanas.name = "Ventanas"
	ventanas.mundo = mundo
	ventanas.hogar = self
	add_child(ventanas)
	agua = AguaCasa.new()
	agua.name = "Agua"
	agua.mundo = mundo
	agua.hogar = self
	add_child(agua)
	fuegos = Apagar.new()
	fuegos.name = "Fuegos"
	fuegos.mundo = mundo
	add_child(fuegos)
	balde = Balde.new()
	balde.name = "Balde"
	balde.mundo = mundo
	balde.hogar = self
	add_child(balde)


## Cuando los barrios ya pusieron lo suyo.
func poner_lugares() -> void:
	piscinas = Piscinas.new()
	piscinas.name = "Piscinas"
	piscinas.mundo = mundo
	piscinas.hogar = self
	add_child(piscinas)
	piscinas.poner()
	if Fisica.on("casas_nuevas"):
		casa_inicial = CasaInicial.new()
		casa_inicial.name = "CasaInicial"
		casa_inicial.mundo = mundo
		add_child(casa_inicial)
		casa_inicial.poner()


func empezar(_nueva: bool) -> void:
	if casa_inicial:
		casa_inicial.ocupar()
	for v in get_tree().get_nodes_in_group("ventanas"):  # las que se montaron antes que este módulo
		al_montar(v)


## Gotas que saltan (una cara mojada, un balde que se vuelca). Son siempre las mismas cuatro, por turno.
func salpicadura(p: Vector3, fuerza := 1.0) -> void:
	if _gotas.is_empty():
		for i in 4:
			var c := CPUParticles3D.new()
			c.mesh = mundo.modulo("muebles").malla_gota()
			c.amount = 36
			c.lifetime = 0.6
			c.one_shot = true
			c.explosiveness = 0.9
			c.emitting = false
			c.direction = Vector3.UP
			c.spread = 75.0
			c.gravity = Vector3(0, -9.8, 0)
			c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			c.emission_sphere_radius = 0.09
			add_child(c)
			_gotas.append(c)
	var g := _gotas[_gota]
	_gota = (_gota + 1) % _gotas.size()
	g.global_position = p
	g.initial_velocity_min = 0.6 + fuerza * 0.7
	g.initial_velocity_max = 1.0 + fuerza * 1.9
	g.scale_amount_min = 0.7
	g.scale_amount_max = 1.0 + fuerza * 0.8
	g.restart()


## AGUA SOBRE FUEGO, venga de donde venga (balde, lluvia, una manguera el día que la haya): apaga lo que arda a
## menos de "radio" metros de p. Devuelve cuántos fuegos apagó. Los fuegos nuevos se apuntan en apagar.gd.
func mojar(p: Vector3, radio := 1.35, litros := 9.0) -> int:
	return fuegos.mojar(p, radio, litros)


func pistas() -> Array:
	return ventanas.pistas() + balde.pistas()


# ---------------------------------------------------------------- ventanas

static func clave_ventana(v: Node3D) -> String:
	var p := v.global_position
	return "%d_%d_%d" % [roundi(p.x * 10.0), roundi(p.z * 10.0), v.piso]


## Una ventana acaba de aparecer en el mundo (al empezar, o al acercarte a su casa).
func al_montar(v: Node3D) -> void:
	if v.has_meta("hogar"):
		return
	v.set_meta("hogar", true)
	var k := clave_ventana(v)
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s_%d" % [k, int(mundo.get("semilla_mapa")) if mundo.get("semilla_mapa") != null else 0])
	v.set_meta("sin_pestillo", r.randf() < VentanaUso.SIN_PESTILLO)
	v.add_to_group("interactuables")
	if not estados.has(k) and not v.rota and v is VentanaCasa and v.trepable() and r.randf() < VentanaUso.YA_ABIERTAS:
		callado = true
		v.abrir(true, false)
		callado = false
	if v.has_meta("ya_rota") and not estados.has(k):
		callado = true
		v.romper(false)
		callado = false
	if v is VentanaCasa and v.edificio == null:
		_sueltas.append(v)
	aplicar_a(v)
	v.cambiada.connect(_cambio_ventana)


const VentanaCasa = preload("res://scripts/3d/casas/ventana_casa.gd")


func aplicar_a(v: Node3D, con_animacion := false) -> void:
	var como: String = estados.get(clave_ventana(v), "")
	if como == "":
		return
	var antes := callado
	callado = true
	match como:
		"abierta":
			v.abrir(true, con_animacion)
		"cerrada":
			v.abrir(false, con_animacion)
		"rota":
			v.romper(con_animacion)
		"limpia":
			v.romper(false)
			v.limpiar(con_animacion)
	callado = antes


func _cambio_ventana(v: Node3D) -> void:
	if callado:
		return
	var como := "limpia" if v.limpia else ("rota" if v.rota else ("abierta" if v.abierta else "cerrada"))
	var k := clave_ventana(v)
	estados[k] = como
	_decir("ventana", k, como, v.global_position)


## ¿Un infectado que está en p pasa ahora por una ventana de Thornville? (se le ve subir)
func trepando(p: Vector3) -> bool:
	if _sitios_sueltas.size() != _sueltas.size():
		_sitios_sueltas.clear()
		for v in _sueltas:
			_sitios_sueltas.append(Vector2(v.global_position.x, v.global_position.z))
	for i in _sitios_sueltas.size():
		var s := _sitios_sueltas[i]
		if absf(s.x - p.x) < 0.55 and absf(s.y - p.z) < 0.55:
			return _sueltas[i].pasable()
	return false


func _ventana_de_clave(k: String) -> Node3D:
	for v in get_tree().get_nodes_in_group("ventanas"):
		if clave_ventana(v) == k:
			return v
	return null


# ---------------------------------------------------------------- en compañía (scripts/red/red_hogar.gd)

func _decir(que: String, clave: String, valor, pos: Vector3) -> void:
	if Red.activa() and Red.extra and Red.extra.get("hogar"):
		Red.extra.hogar.decir(que, clave, valor, pos)


## Lo ha hecho otro jugador (o los infectados del anfitrión).
func recibir(que: String, clave: String, valor) -> void:
	if que == "ventana" and valor in ["abierta", "cerrada", "rota", "limpia"]:
		estados[clave] = valor
		var v := _ventana_de_clave(clave)
		if v:
			aplicar_a(v, true)
	elif que == "agua":
		agua.recibir(clave, valor)
	elif que == "luz" and valor is bool:
		_luz_de_otro(clave, valor)
	elif que == "balde":
		balde.recibir(clave, valor)
	elif que == "baldazo" and valor is Array and valor.size() == 3 and valor[0] is Vector3 and valor[1] is Vector3 and valor[2] is float:
		balde.chorro(valor[0], valor[1], valor[2])


func _luz_de_otro(clave: String, si: bool) -> void:
	var p := clave.split("_")
	if p.size() != 2:
		return
	var c := Vector2i(int(p[0]), int(p[1]))
	for l in get_tree().get_nodes_in_group("luces"):
		if l.clave == c:
			l.poner_de_otro(si)
			return
	if mundo.modulo("casas"):  # esa casa aquí aún no tiene interior
		mundo.modulo("casas").apuntar(c, si)


# ---------------------------------------------------------------- partida guardada

func guardar() -> Dictionary:
	return {"ventanas": estados.duplicate(), "agua": agua.guardar(), "baldes": balde.guardar()}


func cargar(d: Dictionary) -> void:
	estados = d.get("ventanas", {}).duplicate()
	agua.cargar(d.get("agua", {}))
	balde.cargar(d.get("baldes", {}))
	for v in get_tree().get_nodes_in_group("ventanas"):
		if v.has_meta("hogar"):
			aplicar_a(v)

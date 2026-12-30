extends Node
## SIGILO: cuánto se te ve, cuántos infectados te persiguen a la vez y los gruñidos de aviso.
## Lo crea el primer infectado que lo necesita (Sigilo.de(mundo)), como hijo del mundo.
##
## Cada infectado mira dos cosas para descubrirte (ver _percibir en enemigo_3d.gd):
##   1. Lo que calcula este nodo para TODOS a la vez: "visibilidad" (0 = invisible, 1 = a la vista).
##      Depende de:
##        - la LUZ donde estás (día, noche, linterna, farolas, la luz de la habitación);
##        - tu POSTURA: corriendo se te ve más, agachado mucho menos;
##        - si estás QUIETO: tras unos segundos sin moverte te confundes con lo que hay;
##        - si estás en un ARBUSTO: entre las ramas, y agachado, casi no se te ve.
##   2. Lo que calcula cada infectado por su cuenta: distancia, si estás delante o de reojo,
##      y cuánto de tu cuerpo tapan las cosas (troncos, coches, muros: tres rayos a cabeza, pecho y piernas).
##
## Interruptores (menú de desarrollo F9, autoload Fisica): "sigilo_sospecha", "sigilo_cobertura",
## "sigilo_luz", "sigilo_escondites", "sigilo_cadena" y "sigilo_ojo".

const MAXIMO_PERSIGUIENDO := 5  # a la vez; los demás te acechan de lejos hasta que haya hueco
const RADIO_GRUNIDO := 9.0  # metros a los que se oye el gruñido de "¡lo vi!"
const RADIO_ARBUSTO := 0.95  # metros desde el centro de un arbusto en los que estás "dentro"
const SEGUNDOS_QUIETO := 3.0  # lo que tarda en hacer todo su efecto quedarse quieto

var mundo: Node
var visibilidad := 1.0  # la del jugador de este ordenador, 0..1
var luz := 1.0  # 0 = oscuridad total, 1 = pleno día
var en_arbusto := false
var tiempo_quieto := 0.0
var perseguidores: Array = []  # infectados que te persiguen ahora mismo
var _espera := 0.0
var _ojo: Control


## El nodo de sigilo del mundo (lo crea si aún no existe).
static func de(p_mundo: Node) -> Node:
	var s := p_mundo.get_node_or_null("Sigilo")
	if s == null:
		s = Node.new()
		s.name = "Sigilo"
		s.set_script(load("res://scripts/3d/sigilo.gd"))
		s.mundo = p_mundo
		p_mundo.add_child(s)
	return s


func _ready() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 5
	add_child(capa)
	_ojo = Control.new()
	_ojo.set_script(load("res://scripts/ojo_sigilo.gd"))
	_ojo.sigilo = self
	capa.add_child(_ojo)


func _physics_process(delta: float) -> void:
	var j: Node3D = mundo.jugador
	if j == null:
		return
	# Quieto: cuenta mientras no te mueves (ni vas en coche o bici)
	var rapidez := Vector2(j.velocity.x, j.velocity.z).length()
	if rapidez < 0.25 and j.get("vehiculo") == null:
		tiempo_quieto += delta
	else:
		tiempo_quieto = 0.0
	# Lo demás no hace falta calcularlo en cada fotograma
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.12
	perseguidores = perseguidores.filter(func(z): return is_instance_valid(z) and not z.muriendo and z.estado in ["perseguir", "atacar", "romper"])
	luz = _calcular_luz(j)
	en_arbusto = Fisica.on("sigilo_escondites") and _en_arbusto(j.global_position)
	visibilidad = _calcular_visibilidad(j)


## Visibilidad de otro jugador (online): sin postura ni arbustos, solo la luz del día.
func visibilidad_de(objetivo: Node3D) -> float:
	if objetivo == mundo.jugador:
		return visibilidad
	var dia: float = mundo.reloj.luz_del_dia()
	return lerpf(0.45, 1.0, dia) if Fisica.on("sigilo_luz") else 1.0


func _calcular_visibilidad(j: Node3D) -> float:
	var v: float = Personajes.rasgo("visible") * j.efecto("visible")
	if Fisica.on("sigilo_luz"):
		v *= lerpf(0.4, 1.0, luz)
		if mundo.get("lleva_linterna") and j.get("factor_luz") > 0.3:
			v *= 1.2  # la linterna encendida se ve desde lejos
	match j.get("modo"):
		"correr": v *= 1.25
		"agachado": v *= 0.55
		"rodar": v *= 1.1
	if j.get("vehiculo") != null:
		return clampf(maxf(v, 0.9), 0.0, 1.3)  # en coche o bici no te escondes
	if Fisica.on("sigilo_escondites"):
		# Quieto un rato te confundes con lo que hay (agachado, mucho más)
		var quieto := 0.6 if j.get("modo") == "agachado" else 0.75
		v *= lerpf(1.0, quieto, clampf(tiempo_quieto / SEGUNDOS_QUIETO, 0.0, 1.0))
		if en_arbusto:
			v *= 0.3 if j.get("modo") == "agachado" else 0.6
	return clampf(v, 0.04, 1.3)


## Cuánta luz te da: 0 = negro, 1 = pleno día.
func _calcular_luz(j: Node3D) -> float:
	var dia: float = mundo.reloj.luz_del_dia()
	var l := lerpf(0.12, 1.0, dia)  # de noche, la luna da algo
	if j.global_position.y < -1.0:
		l = 0.08  # bajo tierra, en el búnker
	if mundo.get("clima"):
		l *= 1.0 - 0.3 * mundo.clima.valor("lluvia")  # con lluvia se ve peor
	# Linterna encendida: te delata
	if mundo.get("lleva_linterna") and j.get("factor_luz") > 0.3:
		l = maxf(l, 0.95)
	# La linterna del celular (más floja): también te delata, algo menos
	var cel = mundo.get("movil")
	if cel and cel.get("luz_encendida") and j.get("factor_luz") > 0.3:
		l = maxf(l, 0.75)
	if mundo.modulo("vicios"):
		l = maxf(l, mundo.modulo("vicios").delata())  # la brasa del cigarrillo
	# En una habitación con la luz encendida (de noche): se te ve desde fuera
	if mundo.get("jugador_iluminado"):
		l = maxf(l, 0.9)
	# Debajo de una farola encendida
	for farola in get_tree().get_nodes_in_group("farolas"):
		if not farola.visible or farola.light_energy < 0.1:
			continue
		var d: float = Vector2(farola.global_position.x - j.global_position.x, farola.global_position.z - j.global_position.z).length()
		var alcance: float = (farola.spot_range if farola is SpotLight3D else farola.get("omni_range")) * 0.8
		if d < alcance:
			l = maxf(l, (1.0 - d / alcance) * 0.9)
	return clampf(l, 0.0, 1.0)


func _en_arbusto(p: Vector3) -> bool:
	var plano := Vector2(p.x, p.z)
	for a in get_tree().get_nodes_in_group("arbustos"):
		if Vector2(a.global_position.x, a.global_position.z).distance_to(plano) < RADIO_ARBUSTO:
			return true
	var grande = mundo.get("mundo_grande")
	if grande != null and grande.has_method("_cosas_de"):
		var tam: float = grande.TAM
		var c := Vector2i(floori(p.x / tam), floori(p.z / tam))
		for punto in grande._cosas_de(c)["arbusto"]:
			if Vector2(punto.x, punto.z).distance_to(plano) < RADIO_ARBUSTO * 1.15:
				return true
	return false


# ---------------------------------------------------------------- cuántos te persiguen

## Un infectado quiere perseguirte: ¿hay hueco? (si no, te acecha de lejos)
func pedir_persecucion(z: Node) -> bool:
	if not Fisica.on("sigilo_cadena") or z in perseguidores:
		return true
	if perseguidores.size() >= MAXIMO_PERSIGUIENDO:
		return false
	perseguidores.append(z)
	return true


func dejar_persecucion(z: Node) -> void:
	perseguidores.erase(z)


## "¡Lo vi!": los infectados cercanos que no te buscan ya lo oyen y, cada uno con su
## tiempo de reacción, van a mirar a ese sitio. Si te ven allí, gruñen a su vez.
func grunir(quien: Node3D, donde: Vector3) -> void:
	if not Fisica.on("sigilo_cadena"):
		return
	for otro in get_tree().get_nodes_in_group("enemigos"):
		if otro == quien or otro.remoto or otro.muriendo:
			continue
		if otro.estado in ["perseguir", "atacar", "romper", "horda", "acechar",
				"esconderse", "escondido", "falso_muerto", "abrazo", "pierna", "ladron"]:
			continue
		var d: float = otro.global_position.distance_to(quien.global_position)
		if d < RADIO_GRUNIDO:
			otro.oir_grunido(donde, randf_range(0.4, 1.4) + d * 0.08)

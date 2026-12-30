## Lo del mundo nuevo jugando en compañía (MS-07b, MS-13 y MS-15). Cuelga del autoload Red con el mismo nombre en
## todos los ordenadores, así sus mensajes se entienden. Aquí van las armas y la botella; los animales, las mascotas,
## la limosna y la planta tienen cada uno su archivo en esta misma carpeta.
## Regla de siempre: el anfitrión decide el daño, el botín y quién muere; los demás lo ven.
extends Node

const PARTES := {"Animales": "res://scripts/red/red_animales.gd", "Mascotas": "res://scripts/red/red_mascotas.gd",
		"Limosna": "res://scripts/red/red_limosna.gd", "Planta": "res://scripts/red/red_planta.gd",
		"Botin": "res://scripts/red/red_botin.gd",
		"Hogar": "res://scripts/red/red_hogar.gd",
		"Techos": "res://scripts/red/red_techos.gd",
		"Base": "res://scripts/red/red_base.gd",
		"Rivales": "res://scripts/red/red_rivales.gd",
		"Gente": "res://scripts/red/red_gente.gd",
		"Voz": "res://scripts/red/red_voz.gd", "Bicis": "res://scripts/red/red_bicis.gd",
		"Destruccion": "res://scripts/red/red_destruccion.gd",
		"Legendarios": "res://scripts/red/red_legendarios.gd",
		"Cargar": "res://scripts/red/red_cargar.gd"}

var animales: Node
var mascotas: Node
var limosna: Node
var botin: Node
var planta: Node
var hogar: Node
var techos: Node
var base: Node
var rivales: Node
var gente: Node
var voz: Node
var bicis: Node
var destruccion: Node
var legendarios: Node
var cargar: Node
var _golpe_antes := 0.0


func _ready() -> void:
	name = "RedMundo"
	for cual in PARTES:
		var n: Node = load(PARTES[cual]).new()
		n.name = cual
		add_child(n)
	animales = get_node("Animales")
	mascotas = get_node("Mascotas")
	limosna = get_node("Limosna")
	botin = get_node("Botin")
	planta = get_node("Planta")
	hogar = get_node("Hogar")
	techos = get_node("Techos")
	base = get_node("Base")
	rivales = get_node("Rivales")
	gente = get_node("Gente")
	voz = get_node("Voz")
	bicis = get_node("Bicis")
	destruccion = get_node("Destruccion")
	legendarios = get_node("Legendarios")
	cargar = get_node("Cargar")


## La partida se cerró.
func limpiar() -> void:
	for n in get_children():
		n.limpiar()


## (anfitrión) Lo que hay que contarle a quien entra.
func estado() -> Dictionary:
	return {"animales": animales.estado(), "mascotas": mascotas.estado(), "limosna": limosna.estado(), "botin": botin.estado(), "planta": planta.estado(), "hogar": hogar.estado(), "techos": techos.estado(), "base": base.estado(), "rivales": rivales.estado(), "gente": gente.estado(), "bicis": bicis.estado(), "destruccion": destruccion.estado(), "legendarios": legendarios.estado(), "cargar": cargar.estado(), "mar": Red.mundo.modulo("mar").guardar() if Red.mundo.modulo("mar") else {}}


## (invitado) Lo que ya había al entrar.
func aplicar(d: Dictionary) -> void:
	animales.aplicar(d.get("animales", {}))
	mascotas.aplicar(d.get("mascotas", {}))
	limosna.aplicar(d.get("limosna", {}))
	botin.aplicar(d.get("botin", {}))
	planta.aplicar(d.get("planta", {}))
	hogar.aplicar(d.get("hogar", {}))
	techos.aplicar(d.get("techos", {}))
	base.aplicar(d.get("base", {}))
	rivales.aplicar(d.get("rivales", {}))
	gente.aplicar(d.get("gente", {}))
	bicis.aplicar(d.get("bicis", {}))
	destruccion.aplicar(d.get("destruccion", {}))
	legendarios.aplicar(d.get("legendarios", {}))
	cargar.aplicar(d.get("cargar", {}))
	if Red.mundo.modulo("mar"):
		Red.mundo.modulo("mar").cargar(d.get("mar", {}))


## La grúa del puerto (MS-09b): la mueve cualquiera, gira para todos y la carga la suelta el anfitrión una sola vez.
func grua() -> void:
	if Red.es_cliente():
		_pide_grua.rpc_id(1)
	else:
		_pide_grua()


@rpc("any_peer", "reliable")
func _pide_grua() -> void:
	if not Red.es_anfitrion() or not en_marcha() or Red.mundo.modulo("mar") == null:
		return
	var g: Node3D = Red.mundo.modulo("mar")._grua
	if g and not g.ocupada():
		_gira_grua.rpc()


@rpc("authority", "call_local", "reliable")
func _gira_grua() -> void:
	if en_marcha() and Red.mundo.modulo("mar") and Red.mundo.modulo("mar")._grua:
		Red.mundo.modulo("mar")._grua.girar(Red.mundo)


## ¿Hay partida en compañía con el mundo ya puesto?
static func en_marcha() -> bool:
	return Red.activa() and Red.mundo != null and is_instance_valid(Red.mundo) and Red.mundo.jugador != null


## El muñeco de otro jugador (o null).
static func remoto(id: int) -> Node3D:
	var r = Red.remotos.get(id)
	return r if is_instance_valid(r) else null


## Los demás jugadores que están a menos de tantos metros de un punto.
static func invitados_cerca(p: Vector3, radio: float) -> Array[int]:
	var hay: Array[int] = []
	for id in Red.remotos:
		var r = Red.remotos[id]
		if is_instance_valid(r) and Vector2(r.global_position.x - p.x, r.global_position.z - p.z).length() < radio:
			hay.append(id)
	return hay


func _process(_delta: float) -> void:
	if not en_marcha():
		return
	var j: Node3D = Red.mundo.jugador
	if j.tiempo_golpe > _golpe_antes + 0.05:
		_golpe_ajeno.rpc()
	_golpe_antes = j.tiempo_golpe


# ---------------------------------------------------------------- golpes y disparos de los demás

@rpc("any_peer", "unreliable")
func _golpe_ajeno() -> void:
	var r := remoto(multiplayer.get_remote_sender_id())
	if r and r.armas:
		r.armas.golpe()


## Llega el tiro de otro (scripts/red.gd): sube el brazo, el fogonazo sale de su arma y, en el anfitrión, se oye.
func tiro_de(id: int, clave: String, boca: Vector3) -> Vector3:
	var r := remoto(id)
	if r == null:
		return boca
	if Red.es_anfitrion():
		Red.mundo.disparos.ruido_tiro.sonar(r.global_position, 45.0 if clave == "torreta" else float(Armas.de(clave)["ruido"]), id)
	if r.armas == null or clave == "torreta":
		return boca
	r.armas.tiro()
	var punta: Vector3 = r.armas.boca()
	# (solo si el arma ya apunta: en el primer tiro el brazo todavía cuelga)
	return punta if punta.is_finite() and punta.distance_to(boca) < 0.45 else boca


# ---------------------------------------------------------------- botella incendiaria

## Tiré una botella: los demás la ven volar.
func botella_tirada(desde: Vector3, velocidad: Vector3) -> void:
	if en_marcha():
		_botella_vuela.rpc(desde, velocidad)


@rpc("any_peer", "reliable")
func _botella_vuela(desde: Vector3, velocidad: Vector3) -> void:
	var r := remoto(multiplayer.get_remote_sender_id())
	if not en_marcha() or r == null or Red.mundo.arsenal == null or not desde.is_finite() or not velocidad.is_finite():
		return
	if desde.distance_to(r.global_position) > 12.0:
		return
	if r.armas:
		r.armas.golpe()
	Red.mundo.arsenal.botellas.tirar(desde, velocidad.limit_length(40.0), r)
	Red.mundo.disparos.efectos.sonar("aire_pesado", desde, -6.0, 1.15)


## Tiré dinamita, una granada o una carga (DT-03): los demás la ven volar. Dónde revienta lo dice el anfitrión.
func explosivo_tirado(clave: String, desde: Vector3, velocidad: Vector3) -> void:
	if en_marcha():
		_explosivo_vuela.rpc(clave, desde, velocidad)


@rpc("any_peer", "reliable")
func _explosivo_vuela(clave: String, desde: Vector3, velocidad: Vector3) -> void:
	var r := remoto(multiplayer.get_remote_sender_id())
	if not en_marcha() or r == null or Red.mundo.arsenal == null or not desde.is_finite() or not velocidad.is_finite():
		return
	if not clave in ["dinamita", "granada", "carga"] or desde.distance_to(r.global_position) > 12.0:
		return
	if r.armas:
		r.armas.golpe()
	Red.mundo.arsenal.explosivos.tirar(clave, desde, velocidad.limit_length(40.0), r)
	Red.mundo.disparos.efectos.sonar("aire_pesado", desde, -6.0, 1.15)


## El compañero más cercano a una boca de arma: su cohete no choca con él mismo.
func quien_tiro(boca: Vector3) -> Node3D:
	var mejor: Node3D = null
	for r in Red.remotos.values():
		if is_instance_valid(r) and r.global_position.distance_to(boca) < (4.0 if mejor == null else mejor.global_position.distance_to(boca)):
			mejor = r
	return mejor


## (anfitrión) Dónde se rompió: el charco arde en el mismo sitio para todos.
func botella_rota(donde: Vector3) -> void:
	if en_marcha() and Red.es_anfitrion():
		_botella_arde.rpc(donde)


@rpc("authority", "reliable")
func _botella_arde(donde: Vector3) -> void:
	if en_marcha() and Red.mundo.arsenal:
		Red.mundo.arsenal.botellas.romper(donde)

extends Node3D
## EL SUSTO DE LA LINTERNA (SO-12). De noche, con la luz del celular prendida, si alumbras de golpe a un infectado
## que está cerca, suena un golpe de susto y él responde. El primero de cada noche, siempre; después, solo a veces y
## nunca seguido: si sonara cada vez, dejaría de asustar.

const CERCA := 9.0  # metros
const ANGULO := 14.0  # grados desde el centro del haz
const SIN_VERLO := 5.0  # segundos sin alumbrarlo para que cuente como "de golpe"

var _espera := 0.0
var _t := 100.0
var _visto := {}  # id del infectado → cuándo se alumbró por última vez
var _primero := true
var _descanso := 0.0


func _process(delta: float) -> void:
	var sv := SonidoVivo
	if sv.mundo == null or get_tree().paused:
		return
	_t += delta
	_descanso -= delta
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.1
	if sv.luz() > 0.6:  # ya es de día: la próxima noche vuelve a contar el primero
		_primero = true
		_visto.clear()
		return
	var movil: Node = sv.mundo.get("movil")
	if not sv.on("susto_linterna") or sv.luz() > 0.3 or movil == null:
		return
	var foco: SpotLight3D = movil.get("luz")
	if foco == null or not foco.is_visible_in_tree():
		return
	var desde := foco.global_position
	# Solo la dirección en el plano: el celular se lleva inclinado hacia el piso y de cerca el haz no llega al pecho.
	var haz := -foco.global_basis.z
	haz.y = 0.0
	for z: Node3D in get_tree().get_nodes_in_group("enemigos"):
		if z.get("muriendo"):
			continue
		var pecho := z.global_position + Vector3(0, 1.2, 0)
		var hacia := pecho - desde
		if hacia.length() > CERCA or rad_to_deg(haz.angle_to(Vector3(hacia.x, 0, hacia.z))) > ANGULO or not _se_ve(desde, pecho, z):
			continue
		var id := z.get_instance_id()
		var de_golpe: bool = _t - float(_visto.get(id, -100.0)) > SIN_VERLO
		_visto[id] = _t
		if not de_golpe:
			continue
		if _primero or (_descanso <= 0.0 and randf() < 0.5):
			_primero = false
			_descanso = randf_range(75.0, 180.0)
			_asustar(pecho)
			return


func _se_ve(desde: Vector3, hasta: Vector3, z: Node3D) -> bool:
	var rayo := PhysicsRayQueryParameters3D.create(desde, hasta)
	rayo.collision_mask = 1
	rayo.exclude = [SonidoVivo.mundo.jugador.get_rid()]
	var golpe := get_world_3d().direct_space_state.intersect_ray(rayo)
	return golpe.is_empty() or golpe.collider == z


func _asustar(punto: Vector3) -> void:
	SonidoVivo.emitir("entorno/susto", punto, &"Tension", -3.0, 1.0, 40.0)
	SonidoVivo.emitir("zombi/te_vio", punto, &"Zombis", 2.0, 1.0, 40.0)

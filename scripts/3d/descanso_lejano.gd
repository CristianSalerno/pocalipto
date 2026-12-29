extends Node
## DESCANSO DE LO LEJANO (29/12/2026, interruptor "guiones_justos"; PLAN_RENDIMIENTO.md, sección 10).
## Dos veces por segundo decide qué cosas chicas trabajan en cada fotograma y cuáles descansan:
##   - los iconos tirados en el suelo solo giran de cerca;
##   - las partículas de lejos (humo, llamas, vapor) se quedan quietas como en una foto;
##   - los barriles y neumáticos que nadie ha tocado no hacen nada.
## Al apagar el interruptor, todo vuelve a trabajar siempre.

const CADA := 0.5
const ICONOS_A := 16.0  # metros (de la cámara al objeto, sin contar la altura)
const PARTICULAS_A := 45.0
const PARTICULAS_A_FLOJO := 28.0

var _espera := 0.0
var _encendido := false
var _particulas: Array[CPUParticles3D] = []


func _ready() -> void:
	name = "DescansoLejano"
	for p in get_parent().find_children("*", "CPUParticles3D", true, false):
		_particulas.append(p)
	get_tree().node_added.connect(_al_entrar)


func _al_entrar(nodo: Node) -> void:
	if nodo is CPUParticles3D and not _particulas.has(nodo):
		_particulas.append(nodo)


func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = CADA
	var si: bool = Ajustes.con_ahorro("guiones_justos")
	if not si and not _encendido:
		return
	_encendido = si
	var jugador: Node3D = get_parent().get("jugador")
	if jugador == null:
		return
	repasar(jugador.global_position, si)


func repasar(centro: Vector3, si: bool) -> void:
	for o in get_tree().get_nodes_in_group("iconos_sueltos"):
		o.set_process(not si or o.global_position.distance_squared_to(centro) < ICONOS_A * ICONOS_A)
	for b in get_tree().get_nodes_in_group("empujables"):
		b.set_physics_process(not si or not b.freeze)
	var lejos := PARTICULAS_A_FLOJO if Ajustes.con_flojo("flojo_gente") else PARTICULAS_A
	for i in range(_particulas.size() - 1, -1, -1):
		if not is_instance_valid(_particulas[i]):
			_particulas.remove_at(i)
			continue
		var p := _particulas[i]
		if not p.is_inside_tree() or not p.emitting:
			continue  # (las que se apagan terminan solas)
		p.set_process_internal(not si or p.global_position.distance_squared_to(centro) < lejos * lejos)

extends Node
## DESCANSO DE LO LEJANO (29/12/2026, interruptor "guiones_justos"; PLAN_RENDIMIENTO.md, sección 10).
## Dos veces por segundo decide qué cosas chicas trabajan en cada fotograma y cuáles descansan:
##   - los iconos tirados en el suelo solo giran de cerca;
##   - las partículas de lejos (humo, llamas, vapor) se quedan quietas como en una foto;
##   - en calidad Very low, si la PC no llega, los movimientos se calculan 30 veces por segundo y no 60;
##   - los barriles y neumáticos que nadie ha tocado no hacen nada.
## Al apagar el interruptor, todo vuelve a trabajar siempre.

const CADA := 0.5
const ICONOS_A := 16.0  # metros (de la cámara al objeto, sin contar la altura)
const PARTICULAS_A := 45.0
const PARTICULAS_A_FLOJO := 28.0

const PASOS := 60
const PASOS_JUSTOS := 30
const FPS_POCOS := 42.0  # por debajo (3 segundos seguidos) se pasa a 30 pasos...
const FPS_SOBRAN := 72.0  # ...y solo se vuelve a 60 si sobra de verdad (que no ande yendo y viniendo)
const PACIENCIA := 6  # repasos seguidos (de medio segundo) antes de cambiar

var pasos_a_mano := 0  # solo pruebas: 30 o 60 a la fuerza (0 = lo decide el juego)
var _justos := false
var _seguidos := 0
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
	_elegir_pasos()
	var si: bool = Ajustes.con_ahorro("guiones_justos")
	if not si and not _encendido:
		return
	_encendido = si
	var jugador: Node3D = get_parent().get("jugador")
	if jugador == null:
		return
	repasar(jugador.global_position, si)


func _exit_tree() -> void:
	Engine.physics_ticks_per_second = PASOS


## En una PC lenta, a 15 fotogramas por segundo, el juego calcula 3 o 4 pasos de movimiento por cada
## fotograma que dibuja. Con 30 pasos hace la mitad, y no se pone en cámara lenta hasta los 10 fps.
## (31/12) Con cualquier calidad, no solo la muy baja: el dibujo va suavizado entre paso y paso.
## Manejando se queda en 60: a esa velocidad, un paso largo se nota en las ruedas y en los choques.
func _elegir_pasos() -> void:
	var fps := Engine.get_frames_per_second()
	var quiere_cambiar := fps > FPS_SOBRAN if _justos else fps < FPS_POCOS
	_seguidos = _seguidos + 1 if quiere_cambiar else 0
	if _seguidos >= PACIENCIA:
		_justos = not _justos
		_seguidos = 0
	var mundo := get_parent()
	var jugador = mundo.get("jugador")
	var a_pie: bool = mundo.get("coche_actual") == null and mundo.get("bici_actual") == null \
		and (jugador == null or jugador.vehiculo == null)
	var pasos := PASOS_JUSTOS if _justos and a_pie and (Ajustes.con_flojo("flojo_pasos") or Ajustes.con_ahorro("pasos_justos")) else PASOS
	if pasos_a_mano > 0:
		pasos = pasos_a_mano
	var ahora := Engine.physics_ticks_per_second
	if ahora != pasos and (ahora == PASOS or ahora == PASOS_JUSTOS):  # (otro valor: lo puso una prueba)
		Engine.physics_ticks_per_second = pasos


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

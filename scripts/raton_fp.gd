extends Node
## RATÓN EN PRIMERA PERSONA: mirar libre con el ratón (izquierda, derecha, arriba y abajo).
## Mientras vas a pie en primera persona, el ratón queda "atrapado" en la ventana y no se ve.
## Se suelta solo al abrir cualquier ventana o menú (pausa, inventario, mapa, conversación,
## viñeta, menú de depuración, modo obra), al subir a la bici o al coche, al morir o al volver a
## la vista de arriba. Con el ratón atrapado, A / D andan de lado (en vez de girar).
## El trackpad del Mac funciona igual que un ratón (mover un dedo = mirar). Además, deslizar con
## dos dedos también mira.

const SENSIBILIDAD := 0.0025  # radianes por píxel que mueves el ratón
const MIRAR_MAX := deg_to_rad(80.0)  # lo más que se puede mirar hacia arriba o hacia abajo

var mundo: Node  # lo pone el mundo


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # también con el juego en pausa (para soltar el ratón)


## ¿Toca tener el ratón atrapado ahora?
func toca_atrapar() -> bool:
	if mundo == null or not mundo.primera_persona:
		return false
	if get_tree().paused:
		return false
	if mundo.coche_actual or mundo.bici_actual or mundo.supervivencia.esta_muerto:
		return false
	if mundo.ventana_inventario.abierta or mundo.ventana_mapa.abierta:
		return false
	if mundo.construccion and mundo.construccion.libre:
		return false
	if mundo.depuracion and mundo.depuracion.get("abierto"):
		return false
	if not get_tree().get_nodes_in_group("dialogo_abierto").is_empty() or not get_tree().get_nodes_in_group("vinetas").is_empty():
		return false
	if not get_window().has_focus():
		return false  # si la ventana del juego no está adelante, el ratón es de quien usa la compu
	return true


func _process(_delta: float) -> void:
	var atrapar := toca_atrapar()
	var modo := Input.MOUSE_MODE_CAPTURED if atrapar else Input.MOUSE_MODE_VISIBLE
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != modo:
		Input.mouse_mode = modo
	if mundo and mundo.jugador:
		mundo.jugador.raton_fp = atrapar


func _input(evento: InputEvent) -> void:
	# Trackpad del Mac: deslizar con dos dedos también mueve la mirada (siempre, aunque el ratón
	# no esté atrapado; por ejemplo, jugando dentro del editor de Godot)
	if evento is InputEventPanGesture and mundo and mundo.primera_persona and toca_atrapar():
		var d: Vector2 = evento.delta
		_mirar(d * 18.0)
		return
	if not (evento is InputEventMouseMotion) or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if mundo == null or not toca_atrapar():
		return
	_mirar(evento.relative)


func _mirar(mov: Vector2) -> void:
	var j: Node3D = mundo.jugador
	j.mirando -= mov.x * SENSIBILIDAD
	j.modelo.rotation.y = j.mirando
	mundo.mirada_vertical = clampf(mundo.mirada_vertical - mov.y * SENSIBILIDAD, -MIRAR_MAX, MIRAR_MAX)

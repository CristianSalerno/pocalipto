extends Node
## RATÓN EN PRIMERA PERSONA: mirar libre con el ratón (izquierda, derecha, arriba y abajo).
## Mientras vas a pie en primera persona, el ratón queda "atrapado" en la ventana y no se ve.
## Se suelta solo al abrir cualquier ventana o menú (pausa, inventario, mapa, conversación,
## viñeta, menú de depuración, modo obra), al subir a la bici o al coche, al morir o al volver a
## la vista de arriba. A / D andan siempre de lado: nunca giran la vista (21/12/2026).
## Si al volver a la ventana el ratón no queda atrapado, un clic en la ventana lo atrapa.
## El trackpad del Mac funciona igual que un ratón (mover un dedo = mirar). Además, deslizar con
## dos dedos también mira.
## MANDO (20/12/2026): en primera persona el stick derecho también mira, y el izquierdo anda
## adelante/atrás y de lado, igual que con el ratón. La sensibilidad del ratón y del stick y el
## "invertir Y" salen de Options > Controls (Ajustes.sens_raton, sens_stick e invertir_y).

const SENSIBILIDAD := 0.0025  # radianes por píxel que mueves el ratón (con sensibilidad 1)
const GIRO_STICK := 2.6  # radianes por segundo con el stick derecho apretado del todo (sensibilidad 1)
const SUBIR_STICK := 1.6  # lo mismo arriba/abajo (más lento: si no, cuesta apuntar)
const MIRAR_MAX := deg_to_rad(80.0)  # lo más que se puede mirar hacia arriba o hacia abajo

var mundo: Node  # lo pone el mundo
var _foco := true  # ¿la ventana del juego está adelante? (avisos del sistema y clics)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # también con el juego en pausa (para soltar el ratón)
	_foco = get_window().has_focus()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_IN or que == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_foco = true
	elif que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_foco = false


## ¿Toca tener el ratón atrapado ahora?
func toca_atrapar() -> bool:
	if OS.has_environment("POCALIPTO_QUIETO"):
		return false  # pruebas automáticas: el ratón es de quien usa la compu
	if not puede_mirar():
		return false
	if not (_foco or get_window().has_focus()):
		return false  # si la ventana del juego no está adelante, el ratón es de quien usa la compu
	return true


## ¿Se puede mirar libre ahora? (a pie en primera persona, sin ventanas ni menús abiertos)
func puede_mirar() -> bool:
	if mundo == null or not mundo.primera_persona:
		return false
	if get_tree().paused:
		return false
	if mundo.bici_actual or mundo.supervivencia.esta_muerto:
		return false
	if mundo.ventana_inventario.abierta or mundo.ventana_mapa.abierta:
		return false
	if mundo.construccion and mundo.construccion.libre:
		return false
	if mundo.depuracion and mundo.depuracion.get("abierto"):
		return false
	if not get_tree().get_nodes_in_group("dialogo_abierto").is_empty() or not get_tree().get_nodes_in_group("vinetas").is_empty():
		return false
	return true


func _process(delta: float) -> void:
	var atrapar := toca_atrapar()
	var modo := Input.MOUSE_MODE_CAPTURED if atrapar else Input.MOUSE_MODE_VISIBLE
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != modo:
		Input.mouse_mode = modo
	var con_mando: bool = Ajustes.usando_mando and puede_mirar()
	if mundo and mundo.jugador:
		# Con el ratón atrapado o jugando con el mando: el stick izquierdo (o A / D) anda de lado
		mundo.jugador.raton_fp = atrapar or con_mando
	if con_mando and not mundo.rueda.abierta:
		var stick := Input.get_vector("mirar_izquierda", "mirar_derecha", "mirar_arriba", "mirar_abajo")
		if stick != Vector2.ZERO:
			# Curva: con el stick a medias gira despacio (para apuntar), del todo gira rápido
			stick = stick * stick.length()
			var s: float = Ajustes.sens_stick * delta / SENSIBILIDAD
			_mirar(Vector2(stick.x * GIRO_STICK * s, stick.y * SUBIR_STICK * s), 1.0)


func _input(evento: InputEvent) -> void:
	# Un clic dentro de la ventana: es nuestra; si toca mirar, se atrapa el ratón ya
	if evento is InputEventMouseButton and evento.pressed:
		_foco = true
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and toca_atrapar() and DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Trackpad del Mac: deslizar con dos dedos también mueve la mirada (siempre, aunque el ratón
	# no esté atrapado; por ejemplo, jugando dentro del editor de Godot)
	if evento is InputEventPanGesture and mundo and mundo.primera_persona and toca_atrapar():
		var d: Vector2 = evento.delta
		_mirar(d * 18.0, Ajustes.sens_raton)
		return
	if not (evento is InputEventMouseMotion) or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if mundo == null or mundo.rueda.abierta or not toca_atrapar():
		return
	_mirar(evento.relative, Ajustes.sens_raton)


## mov: lo que se ha movido (en píxeles de ratón); sens: sensibilidad (1 = la de siempre).
func _mirar(mov: Vector2, sens: float) -> void:
	var j: Node3D = mundo.jugador
	var paso := SENSIBILIDAD * sens
	if Ajustes.invertir_y:
		mov.y = -mov.y
	if mundo.coche_actual:  # sentado: gira la cabeza, no el cuerpo
		mundo.mirada_coche = clampf(mundo.mirada_coche - mov.x * paso, -2.6, 2.6) if mundo.mi_asiento != 5 else wrapf(mundo.mirada_coche - mov.x * paso, -PI, PI)
		mundo.mirada_coche_v = clampf(mundo.mirada_coche_v - mov.y * paso, -0.8, 0.8)
		mundo._ultima_mirada_coche = Time.get_ticks_msec()
		return
	j.mirando -= mov.x * paso
	j.modelo.rotation.y = j.mirando
	mundo.mirada_vertical = clampf(mundo.mirada_vertical - mov.y * paso, -MIRAR_MAX, MIRAR_MAX)

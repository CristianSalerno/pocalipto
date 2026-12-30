extends Node
## La mochila va colgada de un resorte: al trotar llega un poquito tarde y salta, sin despegarse de la espalda.
## Hija de la malla de la espalda (que ya sigue al esqueleto); solo la corre unos milímetros.

const TOPE := 0.018      # m que puede separarse
const RIGIDEZ := 210.0   # más alto = más pegada
const FRENO := 11.0
const CUANTO := 0.12     # cuánto del salto del pecho siente (1 = pega contra el tope a cada paso)
const LEJOS := 22.0      # más allá no se nota

@onready var _malla: MeshInstance3D = get_parent()
@onready var _esqueleto: Skeleton3D = _malla.get_parent()
var _hueso := 0
var _alto := INF       # dónde estaba el pecho en el fotograma anterior
var _subida := 0.0     # velocidad del pecho en el fotograma anterior
var _corrida := 0.0
var _velocidad := 0.0


func _ready() -> void:
	_hueso = maxi(_esqueleto.find_bone("Pecho"), 0)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if delta <= 0.0 or not _malla.is_visible_in_tree() or cam == null or cam.global_position.distance_squared_to(_esqueleto.global_position) > LEJOS * LEJOS:
		_alto = INF
		return
	if Ajustes.con_flojo("guiones_justos"):  # en calidad muy baja va fija a la espalda
		_alto = INF
		_malla.position.y = 0.0
		return
	var alto := (_esqueleto.global_transform * _esqueleto.get_bone_global_pose(_hueso)).origin.y
	if absf(alto - _alto) > 0.4:   # recién aparece o lo movieron de golpe
		_alto = alto
		_subida = 0.0
		return
	var paso := minf(delta, 0.033)
	var subida := (alto - _alto) / delta
	var tiron := clampf((subida - _subida) / delta, -45.0, 45.0)
	_alto = alto
	_subida = subida
	_velocidad += (-tiron * CUANTO - _corrida * RIGIDEZ - _velocidad * FRENO) * paso
	_corrida = clampf(_corrida + _velocidad * paso, -TOPE, TOPE)
	if absf(_corrida) >= TOPE:
		_velocidad = 0.0
	_malla.position.y = _corrida

extends Node
## SUAVIZADO DEL MOVIMIENTO (para pantallas de más de 60 Hz).
## La física corre 60 veces por segundo, pero muchas pantallas (la del Mac, por ejemplo) dibujan
## 120 cuadros por segundo. Sin esto, el personaje y los vehículos avanzan en un cuadro y se quedan
## quietos en el siguiente: se ven "vibrar" mientras la cámara se mueve pareja.
## Arreglo: entre dos pasos de física, lo que SE VE se dibuja en el punto intermedio (interpolación).
## Solo se mueven los dibujos (hijos visibles), nunca el cuerpo que choca: la física no cambia.
## Se prende y apaga desde el menú F9 ("suavizado").
##   SuavizadoVisual.poner(cuerpo)  → se cuelga del cuerpo y hace todo solo.

const SALTO_MAXIMO := 3.0  # m: si en un paso se movió más, fue un teletransporte: no se suaviza

var cuerpo: Node3D
var _antes: Transform3D
var _ahora: Transform3D
var _paso := false  # hubo un paso de física desde el último cuadro dibujado
## Montado en un vehículo: el dibujo va pegado al del vehículo (mismo punto intermedio), no al suyo propio.
## Si cada uno se suaviza por su lado, uno avanza a 120 y el otro a 60 y se ven temblar entre sí.
var sigue: Node3D = null
var ya_colocado := false  # en los coches el muñeco ya se sienta sobre el dibujo (pose_sentado.gd): no se corre otra vez
var _movidos: Array = []  # [nodo, transform local de verdad]


static func poner(en: Node3D) -> Node:
	var s: Node = load("res://scripts/3d/suavizado_visual.gd").new()
	s.name = "SuavizadoVisual"
	s.cuerpo = en
	en.add_child(s)
	return s


## El suavizado colgado de este cuerpo (o null).
static func de(en: Node) -> Node:
	return en.get_node_or_null("SuavizadoVisual") if en else null


func _ready() -> void:
	process_priority = 1000  # después de que todos movieron lo suyo en este cuadro
	_antes = cuerpo.global_transform
	_ahora = _antes
	# Antes de cualquier _process o _physics_process, todo vuelve a su sitio de verdad
	get_tree().process_frame.connect(_deshacer)
	get_tree().physics_frame.connect(_antes_del_paso)


## El cuerpo está quieto y dormido (una bici estacionada): deja de mirarlo hasta que despierte.
func descansar(si: bool) -> void:
	if si == not is_processing():
		return
	_deshacer()
	set_process(not si)
	if si:
		get_tree().process_frame.disconnect(_deshacer)
		get_tree().physics_frame.disconnect(_antes_del_paso)
	else:
		_antes = cuerpo.global_transform
		_ahora = _antes
		get_tree().process_frame.connect(_deshacer)
		get_tree().physics_frame.connect(_antes_del_paso)


func _exit_tree() -> void:
	_deshacer()
	if get_tree().process_frame.is_connected(_deshacer):
		get_tree().process_frame.disconnect(_deshacer)
		get_tree().physics_frame.disconnect(_antes_del_paso)


func _deshacer() -> void:
	for par in _movidos:
		if is_instance_valid(par[0]):
			par[0].transform = par[1]
	_movidos.clear()


func _activo() -> bool:
	return Fisica.on("suavizado") and cuerpo.visible


## Lo que hay que correr el dibujo ahora mismo si vas montado (null: no vas montado).
func _corrimiento_del_vehiculo() -> Variant:
	if sigue == null or not is_instance_valid(sigue) or not sigue.is_inside_tree():
		return null
	var s := de(sigue)
	return s.transform_visual() * sigue.global_transform.affine_inverse() if s else Transform3D()


## Dónde se DIBUJA el cuerpo ahora mismo (entre el paso de física anterior y el último).
func transform_visual() -> Transform3D:
	_registrar()
	var c: Variant = _corrimiento_del_vehiculo()
	if c != null:
		return (c as Transform3D) * cuerpo.global_transform
	if not _activo():
		return cuerpo.global_transform
	return _antes.interpolate_with(_ahora, Engine.get_physics_interpolation_fraction())


## Lleva un transform "de verdad" (por ejemplo, el de la cámara del conductor) al sitio dibujado.
func a_visual(t: Transform3D) -> Transform3D:
	return transform_visual() * _ahora.affine_inverse() * t


## Justo antes de cada paso de física: de aquí sale. (Se apunta en CADA paso: si el juego va a menos de
## 60 cuadros por segundo hay dos pasos en un cuadro, y contar desde el anteúltimo daba tirones.)
func _antes_del_paso() -> void:
	_deshacer()
	_antes = cuerpo.global_transform
	_paso = true


func _registrar() -> void:
	var t := cuerpo.global_transform
	if _paso:
		_paso = false
		_ahora = t
		if _antes.origin.distance_to(_ahora.origin) > SALTO_MAXIMO:
			_antes = _ahora
	elif not t.is_equal_approx(_ahora):
		# Algo lo movió fuera de la física (subir a un vehículo, cargar partida...)
		_antes = t
		_ahora = t


var _turno := randi() % 8
var _lejos := false

## A más de 45 m, o detrás de la cámara, el punto intermedio no se distingue. (Se mira cada 8 cuadros.)
func _no_se_nota() -> bool:
	_turno += 1
	if _turno % 8 == 0:
		_lejos = false
		if sigue == null and Ajustes.con_ahorro("suavizado_cerca"):
			var cam := get_viewport().get_camera_3d()
			if cam != null:
				var hacia := cuerpo.global_position - cam.global_position
				var d := hacia.length_squared()
				_lejos = d > 2025.0 or d > 100.0 and hacia.dot(cam.global_basis.z) > 0.0
	return _lejos


func _process(_delta: float) -> void:
	if _no_se_nota():
		return
	_registrar()
	if not _activo():
		return
	if ya_colocado and sigue:
		return
	var d := transform_visual() * _ahora.affine_inverse()
	if d.origin.length_squared() < 0.000001 and d.basis.is_equal_approx(Basis()):
		return
	for hijo in cuerpo.get_children():
		var n := hijo as Node3D
		if n == null or n is CollisionShape3D or n is Camera3D or n.top_level:
			continue
		_movidos.append([n, n.transform])
		n.global_transform = d * n.global_transform

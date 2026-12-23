extends Node3D
## BOTELLA VACÍA TIRADA (MS-08): vuela dando vueltas y revienta contra lo primero que toca.
## Los vidrios se quedan en el suelo. Quién la oye lo decide scripts/modulos/vicios.gd.

signal rota(donde: Vector3)

const ESCENA := preload("res://assets/vicios/botella_vacia.tscn")
const VIDRIOS := preload("res://assets/vicios/trozos.glb")

var velocidad := Vector3.ZERO
var _rayo := PhysicsRayQueryParameters3D.new()
var _cuerpo: Node3D
var _edad := 0.0


func _ready() -> void:
	_cuerpo = Node3D.new()
	var b: Node3D = ESCENA.instantiate()
	b.position.y = -0.12  # gira por el centro
	_cuerpo.add_child(b)
	add_child(_cuerpo)


func _physics_process(delta: float) -> void:
	_edad += delta
	velocidad.y -= 9.8 * delta
	var hasta := global_position + velocidad * delta
	_cuerpo.rotate_object_local(Vector3.RIGHT, 13.0 * delta)
	_rayo.from = global_position
	_rayo.to = hasta + velocidad.normalized() * 0.08
	var choque := get_world_3d().direct_space_state.intersect_ray(_rayo)
	if not choque.is_empty() and _edad > 0.08:
		_romper(choque.position + choque.normal * 0.04)
		return
	var suelo := MundoVivo.altura(hasta)
	if hasta.y < suelo + 0.04 or _edad > 6.0:
		hasta.y = suelo
		_romper(hasta)
		return
	global_position = hasta


func _romper(donde: Vector3) -> void:
	set_physics_process(false)
	SonidoVivo.emitir("vicios/botella", donde, &"Pasos", 4.0, randf_range(0.94, 1.06), 34.0)
	var v: Node3D = VIDRIOS.instantiate()
	get_parent().add_child(v)
	# los vidrios caen al pie de lo que haya golpeado
	_rayo.from = donde
	_rayo.to = donde + Vector3.DOWN * 6.0
	var abajo := get_world_3d().direct_space_state.intersect_ray(_rayo)
	var y := MundoVivo.altura(donde)
	if not abajo.is_empty() and not abajo.collider is CharacterBody3D:
		y = maxf(y, abajo.position.y)
	v.global_position = Vector3(donde.x, y + 0.012, donde.z)
	v.rotation.y = randf() * TAU
	v.set_meta("vidrios", true)
	rota.emit(v.global_position)
	queue_free()

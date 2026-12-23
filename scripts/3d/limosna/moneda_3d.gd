extends Node3D
## MONEDA TIRADA: vuela girando, rebota, tintinea y rueda hasta pararse. El suelo del campo no tiene
## choques (se mira su altura), así que lleva su propia física. Quién va a por ella lo decide
## scripts/modulos/limosna.gd.

signal cayo  # el primer rebote: ahí la oyen
signal quieta

const ESCENA := preload("res://assets/propaganda/moneda_suelo.tscn")
const TINTINEOS: Array[AudioStream] = [preload("res://assets/audio/limosna/moneda_1.ogg"),
	preload("res://assets/audio/limosna/moneda_2.ogg"), preload("res://assets/audio/limosna/moneda_3.ogg")]
const GRAVEDAD := 9.8
const REBOTE := 0.42

var velocidad := Vector3.ZERO
var parada := false
var pelea := -1.0  # segundos que quedan de pelea (-1: todavía no llegó nadie)
var edad := 0.0
var ajena := false  # la tiró otro jugador
var clave := ""  # su nombre en la red (scripts/red/red_limosna.gd)
var _rebotes := 0
var _cuerpo: Node3D
var _sonido: AudioStreamPlayer3D
var _rayo := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_cuerpo = ESCENA.instantiate()
	add_child(_cuerpo)
	_sonido = SonidoVivo.crear_emisor(self, &"Pasos", 16.0)
	tintinear(-8.0)


func tintinear(db: float) -> void:
	_sonido.stream = TINTINEOS.pick_random()
	_sonido.pitch_scale = randf_range(0.95, 1.1)
	SonidoVivo.tapar_si_pared(_sonido, db)
	_sonido.play()


func _physics_process(delta: float) -> void:
	edad += delta
	if parada:
		return
	velocidad.y -= GRAVEDAD * delta
	var hasta := global_position + velocidad * delta
	_rayo.from = global_position
	_rayo.to = hasta + velocidad.normalized() * 0.05
	var choque := get_world_3d().direct_space_state.intersect_ray(_rayo)
	if not choque.is_empty() and not choque.collider is CharacterBody3D:
		hasta = choque.position + choque.normal * 0.03
		_rebotar(choque.normal)
	var suelo := MundoVivo.altura(hasta)
	if hasta.y < suelo + 0.01:
		hasta.y = suelo + 0.01
		_rebotar(Vector3.UP)
	global_position = hasta
	if not parada:
		_cuerpo.rotate_object_local(Vector3.RIGHT, (6.0 + velocidad.length() * 3.0) * delta)


func _rebotar(normal: Vector3) -> void:
	var fuerza := absf(velocidad.dot(normal))
	velocidad = velocidad.bounce(normal) * REBOTE
	velocidad += Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)) * minf(fuerza, 1.0)
	_rebotes += 1
	if fuerza > 0.5:
		tintinear(linear_to_db(clampf(fuerza / 6.0, 0.1, 1.0)) + 2.0)
	if _rebotes == 1:
		cayo.emit()
	if normal.y > 0.7 and (velocidad.length() < 0.7 or _rebotes > 7):
		parada = true
		velocidad = Vector3.ZERO
		var t := create_tween()  # se tumba
		t.tween_property(_cuerpo, "rotation", Vector3(0, _cuerpo.rotation.y, 0), 0.18)
		quieta.emit()

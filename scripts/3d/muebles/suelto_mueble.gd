extends RigidBody3D
## COSA SUELTA (botella, olla, libro, silla...): quieta como una piedra hasta que algo la toca; entonces rueda, se cae
## y suena según de qué es. Lo de vidrio y loza se rompe. Interruptor F2 "objetos".

const CAPA_SUELO_OBJETOS := 32
const GOLPE_ROMPE := 3.1  # cambio de velocidad (m/s) que parte un vidrio

static var _roces := {}

var modulo: Node3D
var habitacion: Node3D
var id := ""
var material := "madera"
var vidrio := false
var rota := false
var _antes := Vector3.ZERO
var _espera := 0.0
var _clave := ""


func _ready() -> void:
	add_to_group("empujables")
	add_to_group("sueltos_mueble")
	collision_layer = 1
	collision_mask = 1 | CAPA_SUELO_OBJETOS
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	can_sleep = true
	linear_damp = 0.3
	angular_damp = 1.0
	continuous_cd = true
	physics_material_override = _roce(material)
	sleeping_state_changed.connect(_al_dormirse)


static func _roce(m: String) -> PhysicsMaterial:
	if not _roces.has(m):
		var p := PhysicsMaterial.new()
		p.friction = 0.9 if m in ["blando", "papel", "goma"] else 0.6
		p.bounce = 0.35 if m == "goma" else (0.02 if m in ["blando", "papel"] else 0.18)
		_roces[m] = p
	return _roces[m]


## Su nombre es el sitio donde nació (aunque ya no esté ahí).
func clave() -> String:
	if _clave == "":
		_clave = modulo.clave_de(global_position)
	return _clave


func _integrate_forces(estado: PhysicsDirectBodyState3D) -> void:
	_espera -= estado.step
	var salto := (estado.linear_velocity - _antes).length()
	_antes = estado.linear_velocity
	if salto > 0.9:
		_golpe(salto)
	if estado.transform.origin.y < -4.0:
		estado.transform.origin.y = 0.3
		estado.linear_velocity = Vector3.ZERO


func _golpe(fuerza: float) -> void:
	if vidrio and fuerza > GOLPE_ROMPE:
		romper.call_deferred()
		return
	if _espera > 0.0:
		return
	_espera = 0.1
	modulo.sonar_golpe(material, global_position, clampf(fuerza / 6.0, 0.12, 0.9), clampf(1.25 - mass * 0.02, 0.75, 1.25))


## Un empujón: v es la velocidad que se le quiere dar.
func empujar(v: Vector3, punto := Vector3.INF) -> void:
	if not Fisica.on("objetos"):
		return
	freeze = false
	sleeping = false
	for h in get_children():  # puede salir a la calle: vuelve a tener sombra del sol y de la luna
		if h is GeometryInstance3D:
			h.layers = 1
	var donde := (punto - global_position) if punto != Vector3.INF else Vector3(0, 0.06, 0)
	apply_impulse(v * mass, donde.limit_length(0.2))
	if v.length() < 0.9:
		modulo.sonar_golpe(material, global_position, 0.2, 1.1)


## Lo llaman los vehículos al golpearla.
func al_golpe(golpe: float, _punto: Vector3) -> void:
	if golpe > 1.0:
		_golpe(golpe)


## Una bala.
func al_tiro(punto: Vector3, hacia: Vector3) -> void:
	if vidrio:
		romper()
	else:
		empujar(hacia.normalized() * clampf(9.0 / mass, 0.4, 5.0) + Vector3.UP * 0.8, punto)


func romper() -> void:
	if rota:
		return
	rota = true
	modulo.se_rompio(self)
	queue_free()


func _al_dormirse() -> void:
	if sleeping and not freeze:
		modulo.movidos[clave()] = modulo.a_lista(global_transform)

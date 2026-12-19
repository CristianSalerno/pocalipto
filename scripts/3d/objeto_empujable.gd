extends RigidBody3D
## OBJETO EMPUJABLE (física nueva, interruptor "objetos"): barriles y montones de neumáticos.
## Empieza "congelado" (quieto como una pared, igual que antes). Cuando el coche, la bici o el
## jugador lo golpean, se suelta: rueda, se vuelca y suena. Si apagas la mejora (F9 o U),
## se vuelve a quedar quieto donde esté.
## El suelo para estos objetos es un plano invisible en la capa 6 (lo pone el mundo).

const CAPA_SUELO_OBJETOS := 32  # capa 6: solo la tocan estos objetos
const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")

var sonido_golpe := "barril"  # "barril" o "neumatico_golpe"
var _espera_sonido := 0.0


func _ready() -> void:
	add_to_group("empujables")
	collision_layer = 1
	collision_mask = 1 | CAPA_SUELO_OBJETOS
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	can_sleep = true
	linear_damp = 0.4
	angular_damp = 1.2
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	var roce := PhysicsMaterial.new()
	roce.friction = 0.7
	roce.bounce = 0.15
	physics_material_override = roce
	body_entered.connect(_al_tocar)
	Fisica.cambiada.connect(_al_cambiar_fisica)


func _al_cambiar_fisica(clave: String, valor: bool) -> void:
	if clave == "objetos" and not valor:
		freeze = true


func _physics_process(delta: float) -> void:
	_espera_sonido -= delta
	if not freeze and global_position.y < -3.0:
		# Se ha colado por algún sitio: vuelve a ponerse de pie encima del suelo
		global_position.y = 0.0
		linear_velocity = Vector3.ZERO


## Lo llaman el coche y la bici al golpearlo (golpe = velocidad contra él, m/s).
func al_golpe(golpe: float, punto: Vector3) -> void:
	_sonar(golpe, punto)


func _al_tocar(_otro: Node) -> void:
	var v := linear_velocity.length()
	if v > 1.2:
		_sonar(v * 0.7, global_position)


func _sonar(fuerza: float, punto: Vector3) -> void:
	if _espera_sonido > 0.0 or fuerza < 0.8:
		return
	_espera_sonido = 0.12
	var ef := EfectosFisica.de(self)
	if ef:
		ef.sonar(sonido_golpe, punto, clampf(fuerza / 8.0, 0.1, 1.0), randf_range(0.9, 1.1))
		if fuerza > 6.0:
			ef.polvo(global_position, 0.4)

extends Node3D
## VENTANA: un trozo de pared con un hueco de cristal (letra "O" en el mapa).
##   - Entera: nadie pasa, pero se ve a través (los infectados también te ven por ella).
##   - Un infectado que te persigue o va en horda puede romper el cristal a golpes.
##   - Rota: los infectados se cuelan por ella, y tú la puedes saltar con Espacio.
##   - Se tapia con una barricada (modo construcción: B, Q hasta "Barricada", E).
##
## Capas de choque (para que el cristal pare el paso pero no la vista):
##   capa 1 = pared normal · capa 3 = alféizar roto (solo choca el jugador) · capa 5 = cristal

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const CAPA_SOLO_JUGADOR := 4  # capa 3
const CAPA_CRISTAL := 16  # capa 5
const VIDA := 30.0  # el cristal aguanta 3 golpes
const ALTO_ALFEIZAR := 0.95  # de aquí para abajo, pared
const ALTO_DINTEL := 2.3  # de aquí para arriba, pared
const ALTO := 3.0
const GROSOR := 0.24

signal cambiada(ventana)

var casilla := Vector2i.ZERO
var horizontal := true  # true si las paredes están a izquierda y derecha
var rota := false
var lados_con_yeso := []  # +1 / -1: caras que dan a una habitación (llevan yeso como las paredes)
var salud := VIDA
var mat_pared: Material
var mat_yeso: Material
var cuerpo_bajo: StaticBody3D  # alféizar (debajo del cristal)
var cuerpo_cristal: StaticBody3D
var cristal: MeshInstance3D
var marco: Node3D
var dibujo: Node3D  # lo que se ve (para bajarlo si tapa al jugador)
var barra: Node3D


func configurar(p_casilla: Vector2i, p_horizontal: bool, p_mat_pared: Material, p_mat_yeso: Material) -> void:
	casilla = p_casilla
	horizontal = p_horizontal
	mat_pared = p_mat_pared
	mat_yeso = p_mat_yeso
	position = Vector3(casilla.x + 0.5, 0, casilla.y + 0.5)
	if not horizontal:
		rotation.y = PI / 2.0


func _ready() -> void:
	add_to_group("ventanas")
	dibujo = Node3D.new()
	add_child(dibujo)
	# Pared de abajo y de arriba (ladrillo), con remate arriba
	Atrezo.caja(dibujo, Vector3(1.0, ALTO_ALFEIZAR, GROSOR), Vector3(0, ALTO_ALFEIZAR / 2.0, 0), mat_pared)
	Atrezo.caja(dibujo, Vector3(1.0, ALTO - ALTO_DINTEL, GROSOR), Vector3(0, (ALTO + ALTO_DINTEL) / 2.0, 0), mat_pared)
	Atrezo.caja(dibujo, Vector3(1.0, 0.05, GROSOR + 0.04), Vector3(0, ALTO, 0), Atrezo.color(Color(0.5, 0.48, 0.45)))
	# Yeso por el lado de la habitación
	for lado in lados_con_yeso:
		var z: float = lado * (GROSOR / 2.0 + 0.006)
		Atrezo.caja(dibujo, Vector3(1.0, ALTO_ALFEIZAR, 0.012), Vector3(0, ALTO_ALFEIZAR / 2.0, z), mat_yeso)
		Atrezo.caja(dibujo, Vector3(1.0, ALTO - ALTO_DINTEL - 0.04, 0.012), Vector3(0, (ALTO + ALTO_DINTEL - 0.04) / 2.0, z), mat_yeso)
	# Alféizar de piedra que sobresale un poco
	Atrezo.caja(dibujo, Vector3(1.0, 0.05, GROSOR + 0.12), Vector3(0, ALTO_ALFEIZAR + 0.025, 0), Atrezo.color(Color(0.72, 0.7, 0.66)))
	# Marco de madera
	marco = Node3D.new()
	dibujo.add_child(marco)
	var madera := Atrezo.mat("madera_mueble", Color(0.85, 0.82, 0.78), 2.0)
	var hueco := ALTO_DINTEL - ALTO_ALFEIZAR
	for x in [-0.47, 0.47]:
		Atrezo.caja(marco, Vector3(0.06, hueco, 0.1), Vector3(x, ALTO_ALFEIZAR + hueco / 2.0, 0), madera)
	Atrezo.caja(marco, Vector3(1.0, 0.06, 0.1), Vector3(0, ALTO_DINTEL - 0.03, 0), madera)
	Atrezo.caja(marco, Vector3(0.04, hueco, 0.06), Vector3(0, ALTO_ALFEIZAR + hueco / 2.0, 0), madera)  # parteluz
	Atrezo.caja(marco, Vector3(0.9, 0.04, 0.06), Vector3(0, ALTO_ALFEIZAR + hueco / 2.0, 0), madera)  # travesaño
	# Cristal: transparente, un poco azulado y con reflejos; no hace sombra
	var vidrio := StandardMaterial3D.new()
	vidrio.albedo_color = Color(0.65, 0.8, 0.9, 0.22)
	vidrio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidrio.roughness = 0.05
	vidrio.metallic = 0.3
	cristal = Atrezo.caja(dibujo, Vector3(0.9, hueco - 0.04, 0.02), Vector3(0, ALTO_ALFEIZAR + hueco / 2.0, 0), vidrio)
	cristal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Cuerpos de choque
	# El dintel solo para al jugador: así un infectado alto cabe por la ventana rota
	var arriba := StaticBody3D.new()
	arriba.collision_layer = CAPA_SOLO_JUGADOR
	_forma(arriba, Vector3(1.0, ALTO - ALTO_DINTEL, GROSOR), (ALTO + ALTO_DINTEL) / 2.0)
	add_child(arriba)
	cuerpo_bajo = StaticBody3D.new()
	_forma(cuerpo_bajo, Vector3(1.0, ALTO_ALFEIZAR, GROSOR), ALTO_ALFEIZAR / 2.0)
	add_child(cuerpo_bajo)
	cuerpo_cristal = StaticBody3D.new()
	cuerpo_cristal.collision_layer = CAPA_CRISTAL
	cuerpo_cristal.collision_mask = 0
	_forma(cuerpo_cristal, Vector3(1.0, hueco, 0.1), ALTO_ALFEIZAR + hueco / 2.0)
	add_child(cuerpo_cristal)

	barra = Node3D.new()
	barra.set_script(load("res://scripts/3d/barra_vida_3d.gd"))
	add_child(barra)


func _forma(cuerpo: StaticBody3D, tam: Vector3, y: float) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	forma.position.y = y
	cuerpo.add_child(forma)


## Un infectado la golpea.
func recibir_dano(cantidad: float) -> void:
	if rota:
		return
	salud -= cantidad
	barra.poner(salud / VIDA, global_position + Vector3(0, ALTO + 0.4, 0))
	var t := create_tween()
	t.tween_property(cristal, "scale", Vector3(1.0, 1.0, 1.6), 0.05)
	t.tween_property(cristal, "scale", Vector3.ONE, 0.08)
	if salud <= 0.0:
		romper()


## El cristal se hace añicos: los infectados ya pueden colarse y tú puedes saltar por ella.
func romper(con_animacion := true) -> void:
	if rota:
		return
	rota = true
	salud = 0.0
	barra.visible = false
	cristal.visible = false
	cuerpo_cristal.queue_free()
	# El alféizar solo para al jugador (que lo salta); los infectados trepan por él
	cuerpo_bajo.collision_layer = CAPA_SOLO_JUGADOR
	cuerpo_bajo.add_to_group("valla")
	# Trozos de cristal que quedan en el marco
	var vidrio: Material = cristal.material_override
	for i in 3:
		var trozo := Atrezo.caja(dibujo, Vector3(randf_range(0.08, 0.18), randf_range(0.06, 0.14), 0.02),
			Vector3(randf_range(-0.4, 0.4), ALTO_ALFEIZAR + randf_range(0.05, 0.6), 0), vidrio)
		trozo.rotation.z = randf_range(-0.6, 0.6)
		trozo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if con_animacion:
		_anicos()
	cambiada.emit(self)


func _anicos() -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 24
	p.lifetime = 0.9
	p.explosiveness = 1.0
	var malla := BoxMesh.new()
	malla.size = Vector3(0.05, 0.04, 0.005)
	p.mesh = malla
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.8, 0.92, 1.0, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.5
	m.roughness = 0.1
	p.material_override = m
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.4, 0.3, 0.02)
	p.direction = Vector3(0, 0.3, 1)
	p.spread = 80.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.5
	p.gravity = Vector3(0, -9.8, 0)
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.position = Vector3(0, ALTO_ALFEIZAR + 0.35, 0)
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

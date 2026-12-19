extends CharacterBody3D
## BICI ELÉCTRICA (con la que empieza la historia): ruedas gordas, cuadro verde oliva y batería.
## Con E te subes y te bajas; W acelera (pedaleas con ayuda del motor), S frena, A/D giran.
## La batería se gasta con los metros que recorres. Sin batería se para y hay que bajarse.
## Hace muy poco ruido (los infectados casi no la oyen).

const VELOCIDAD_MAX := 8.5  # m/s (unos 30 km/h)
const ACELERACION := 4.0
const FRENADA := 9.0
const ROCE := 1.5
const GIRO := 2.4
const METROS_POR_PORCIENTO := 4.0  # con 100 % de batería haces 400 m

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const EstiloLuces = preload("res://scripts/3d/estilo_luces.gd")

var conducido := false
var velocidad := 0.0
var giro_manillar := 0.0
var bateria := 100.0
var factor_luz := 0.0
var manillar: Node3D
var ruedas: Array[Node3D] = []
var bielas: Node3D  # pedales (giran al pedalear)
var faro: SpotLight3D
var luz_faro: StandardMaterial3D
var fase_pedal := 0.0
var ojos := Vector3(0, 1.5, 0.02)  # dónde van los ojos del ciclista (primera persona)
var sin_bateria_avisado := false


func _ready() -> void:
	add_to_group("interactuables")
	add_to_group("bicis")
	collision_layer = 1
	collision_mask = 1 | 16
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.55, 1.1, 1.8)
	forma.shape = caja
	forma.position.y = 0.6
	add_child(forma)
	_construir()


func texto_accion() -> String:
	return "get on the bike (battery %d%%)" % roundi(bateria) if bateria > 0.5 else "get on the bike (no battery: it won't go)"


func usar(principal) -> void:
	principal.subir_a_bici(self)


func _physics_process(delta: float) -> void:
	var acelerar := 0.0
	var girar := 0.0
	if conducido:
		acelerar = Input.get_axis("mover_abajo", "mover_arriba")
		girar = Input.get_axis("mover_derecha", "mover_izquierda")
	if bateria <= 0.0:
		acelerar = minf(acelerar, 0.0)  # sin batería solo frenas
	if acelerar > 0.0:
		velocidad += ACELERACION * acelerar * delta
	elif acelerar < 0.0:
		velocidad -= FRENADA * delta if velocidad > 0.0 else 1.5 * delta
	else:
		velocidad = move_toward(velocidad, 0.0, ROCE * delta)
	velocidad = clampf(velocidad, -1.5, VELOCIDAD_MAX)
	giro_manillar = lerpf(giro_manillar, girar * 0.45, 1.0 - exp(-8.0 * delta))
	rotation.y += giro_manillar * GIRO * clampf(velocidad / 3.0, -1.0, 1.0) * delta
	velocity = -global_transform.basis.z * velocidad
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0
	for i in get_slide_collision_count():
		var otro := get_slide_collision(i).get_collider()
		if otro and otro.is_in_group("enemigos") and absf(velocidad) > 3.0:
			otro.recibir_golpe(absf(velocidad) * 3.0, global_position)
		velocidad *= 0.5
	# La batería se gasta con lo que avanzas
	if conducido and velocidad > 0.1:
		bateria = maxf(0.0, bateria - velocidad * delta / METROS_POR_PORCIENTO)
	_animar(delta)


func nivel_ruido() -> float:
	return 0.3 + absf(velocidad) / VELOCIDAD_MAX * 0.4 if conducido else 0.0


func _animar(delta: float) -> void:
	for r in ruedas:
		r.rotate_object_local(Vector3.UP, velocidad * delta / 0.36)
	manillar.rotation.y = giro_manillar
	if conducido and velocidad > 0.2:
		fase_pedal += velocidad * delta * 1.6
	bielas.rotation.x = -fase_pedal
	# Se inclina un poco al girar
	rotation.z = lerpf(rotation.z, -giro_manillar * clampf(velocidad / VELOCIDAD_MAX, 0.0, 1.0) * 0.35, 1.0 - exp(-6.0 * delta))
	var encendido := conducido and factor_luz > 0.1 and bateria > 0.0
	faro.visible = encendido
	luz_faro.emission_energy_multiplier = 3.0 if encendido else 0.0


## Un tubo del cuadro entre dos puntos.
func _tubo(padre: Node3D, a: Vector3, b: Vector3, radio: float, material: Material) -> void:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = radio
	cil.bottom_radius = radio
	cil.height = a.distance_to(b)
	cil.radial_segments = 10
	mi.mesh = cil
	mi.material_override = material
	padre.add_child(mi)
	mi.position = (a + b) / 2.0
	var dir := (b - a).normalized()
	mi.basis = Basis(Quaternion(Vector3.UP, dir)) if absf(dir.dot(Vector3.UP)) < 0.999 else Basis()


func _rueda(padre: Node3D, pos: Vector3, negro: Material, gris: Material) -> Node3D:
	var eje := Node3D.new()
	eje.position = pos
	padre.add_child(eje)
	var rueda := Node3D.new()
	rueda.rotation.z = PI / 2.0
	eje.add_child(rueda)
	var cubierta := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.25
	toro.outer_radius = 0.36  # ruedas gordas (fat bike)
	toro.rings = 28
	toro.ring_segments = 10
	cubierta.mesh = toro
	cubierta.material_override = negro
	cubierta.scale = Vector3(1, 1.25, 1)
	rueda.add_child(cubierta)
	Atrezo.cilindro(rueda, 0.24, 0.24, 0.05, Vector3.ZERO, gris, Vector3.ZERO, 20)
	Atrezo.cilindro(rueda, 0.05, 0.05, 0.14, Vector3.ZERO, negro, Vector3.ZERO, 8)
	ruedas.append(rueda)
	return eje


func _construir() -> void:
	var oliva := Atrezo.color(Color(0.33, 0.33, 0.17), 0.45, 0.4)
	var negro := Atrezo.color(Color(0.05, 0.05, 0.05), 0.85)
	var gris := Atrezo.color(Color(0.35, 0.35, 0.36), 0.4, 0.7)
	var cuerpo := Node3D.new()
	add_child(cuerpo)
	# La bici mira hacia -Z
	var trasera := Vector3(0, 0.36, 0.55)
	var delantera := Vector3(0, 0.36, -0.58)
	_rueda(cuerpo, trasera, negro, gris)
	var direccion := Node3D.new()
	direccion.position = Vector3(0, 0.95, -0.42)
	cuerpo.add_child(direccion)
	manillar = direccion
	var eje_delantero := _rueda(direccion, delantera - direccion.position, negro, gris)
	eje_delantero.position = delantera - direccion.position
	# Cuadro
	var pedalier := Vector3(0, 0.33, 0.0)
	var sillin := Vector3(0, 0.92, 0.22)
	var cabeza := Vector3(0, 0.9, -0.42)
	_tubo(cuerpo, pedalier, cabeza, 0.045, oliva)  # tubo inferior (con la batería)
	_tubo(cuerpo, pedalier, sillin, 0.038, oliva)  # tubo del sillín
	_tubo(cuerpo, sillin + Vector3(0, -0.12, 0), cabeza + Vector3(0, -0.02, 0), 0.035, oliva)  # barra de arriba
	_tubo(cuerpo, pedalier, trasera, 0.025, oliva)
	_tubo(cuerpo, sillin + Vector3(0, -0.1, 0), trasera, 0.022, oliva)
	_tubo(direccion, Vector3.ZERO, delantera - direccion.position, 0.035, gris)  # horquilla
	# Batería en el tubo de abajo
	var bat := Atrezo.caja(cuerpo, Vector3(0.11, 0.11, 0.5), (pedalier + cabeza) / 2.0 + Vector3(0, 0.06, 0), negro)
	bat.basis = Basis.looking_at(cabeza - pedalier, Vector3.UP)
	# Motor en el pedalier, bielas y pedales
	Atrezo.cilindro(cuerpo, 0.1, 0.1, 0.14, pedalier, negro, Vector3(0, 0, PI / 2.0), 14)
	bielas = Node3D.new()
	bielas.position = pedalier
	cuerpo.add_child(bielas)
	for lado in [-1.0, 1.0]:
		var biela := Node3D.new()
		biela.rotation.x = 0.0 if lado > 0 else PI
		bielas.add_child(biela)
		Atrezo.caja(biela, Vector3(0.025, 0.17, 0.03), Vector3(lado * 0.1, -0.08, 0), gris)
		Atrezo.caja(biela, Vector3(0.1, 0.025, 0.07), Vector3(lado * 0.16, -0.17, 0), negro)
	# Sillín, manillar y faro
	Atrezo.caja(cuerpo, Vector3(0.14, 0.05, 0.26), sillin + Vector3(0, 0.03, 0.02), negro)
	_tubo(direccion, Vector3(0, 0, 0), Vector3(0, 0.12, 0.04), 0.03, gris)
	_tubo(direccion, Vector3(-0.34, 0.14, 0.06), Vector3(0.34, 0.14, 0.06), 0.018, negro)
	for lado in [-1.0, 1.0]:
		Atrezo.cilindro(direccion, 0.022, 0.022, 0.12, Vector3(lado * 0.3, 0.14, 0.06), negro, Vector3(0, 0, PI / 2.0), 8)
	luz_faro = StandardMaterial3D.new()
	luz_faro.albedo_color = Color(1, 0.97, 0.85)
	luz_faro.emission_enabled = true
	luz_faro.emission = Color(1, 0.95, 0.8)
	Atrezo.cilindro(direccion, 0.035, 0.035, 0.05, Vector3(0, 0.02, -0.06), luz_faro, Vector3(PI / 2.0, 0, 0), 10)
	faro = SpotLight3D.new()
	faro.position = Vector3(0, 0.02, -0.1)
	faro.spot_range = 14.0
	faro.spot_angle = 26.0
	faro.light_energy = 3.5
	faro.rotation.x = -0.15
	faro.visible = false
	EstiloLuces.faro_bici(faro)
	direccion.add_child(faro)
	# Guardabarros
	for p in [trasera, delantera]:
		var g := Atrezo.caja(cuerpo if p == trasera else direccion, Vector3(0.14, 0.02, 0.45), (p if p == trasera else p - direccion.position) + Vector3(0, 0.42, 0), negro)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

extends CharacterBody2D
## El superviviente: se mueve con WASD, mira hacia el ratón
## y lleva un halo de luz que no atraviesa las paredes.
## Su escena es escenas/jugador.tscn (el dibujo está en assets/personaje/).
##
## Formas de moverse:
##   - Andar (WASD): velocidad normal, hace algo de ruido.
##   - Correr (Shift + WASD): más rápido, gasta energía y hace mucho ruido.
##   - Agachado (Ctrl o C + WASD): lento, pero casi no hace ruido.
##   - Rodar (Espacio): un impulso rápido para esquivar. Gasta energía.
## (El ruido servirá para que los enemigos te oigan, en la tarea P2-05.)

const VELOCIDAD_ANDAR := 140.0  # píxeles por segundo
const VELOCIDAD_CORRER := 230.0
const VELOCIDAD_AGACHADO := 70.0
const ACELERACION := 1100.0  # lo rápido que arranca (más alto = más brusco)
const FRENADO := 1500.0  # lo rápido que se para

const ENERGIA_POR_SEGUNDO := 22.0  # energía que se gasta corriendo
const ENERGIA_MINIMA_PARA_CORRER := 15.0  # si te agotas, hay que recuperar esto

const VELOCIDAD_RODAR := 400.0  # velocidad al empezar a rodar
const DURACION_RODAR := 0.35  # segundos que dura la voltereta
const ESPERA_RODAR := 0.35  # segundos de descanso antes de poder rodar otra vez
const ENERGIA_RODAR := 18.0  # energía que gasta cada voltereta
const GIRO := 18.0  # lo rápido que se gira hacia el ratón (más alto = más rápido)

const PASO_ANIMACION := 5.0  # píxeles recorridos por cada fotograma al caminar

# Fotogramas de assets/personaje/superviviente.png
const FOTO_PARADO := 0
const FOTOS_CAMINAR := [1, 2, 3, 4, 5, 6, 7, 8]
const FOTO_AGACHADO := 9
const FOTOS_AGACHADO_CAMINAR := [10, 9, 11, 9]
const FOTO_RODAR := 12

var cuerpo: Node2D
var sprite: Sprite2D
var luz: PointLight2D
var supervivencia: Node  # la pone main.gd (para gastar energía)
var tiempo := 0.0
var factor_luz := 1.0  # 1 = halo entero (de noche), 0 = apagado (de día)
var puede_moverse := true  # false mientras el inventario está abierto
var agotado := false  # se ha quedado sin energía: no puede correr hasta recuperarse
var modo := "parado"  # "parado", "andar", "correr", "agachado" o "rodar"
var distancia_animacion := 0.0
var tiempo_rodando := 0.0  # > 0 mientras está rodando
var espera_rodar := 0.0  # > 0 mientras no puede volver a rodar
var direccion_rodar := Vector2.RIGHT
var polvo: CPUParticles2D


func _ready() -> void:
	add_to_group("jugador")
	# Las piezas (colisión, dibujo, cámara y luz) están en la escena
	# escenas/jugador.tscn: se pueden ver y cambiar en el editor de Godot.
	cuerpo = $Cuerpo
	sprite = $Cuerpo/Sprite
	luz = $Luz
	_crear_polvo()


func _physics_process(delta: float) -> void:
	var direccion := Vector2.ZERO
	if puede_moverse:
		direccion = Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo")

	espera_rodar = max(0.0, espera_rodar - delta)
	if puede_moverse and Input.is_action_just_pressed("rodar"):
		_empezar_a_rodar(direccion)
	if tiempo_rodando > 0.0:
		_seguir_rodando(delta)
		return

	var agachado := puede_moverse and Input.is_action_pressed("agacharse")
	var quiere_correr := Input.is_action_pressed("correr") and direccion != Vector2.ZERO and not agachado
	var corre := quiere_correr and not agotado and _energia() > 0.0

	var velocidad := VELOCIDAD_ANDAR
	if agachado:
		velocidad = VELOCIDAD_AGACHADO
	elif corre:
		velocidad = VELOCIDAD_CORRER

	# Movimiento suave: acelera y frena poco a poco
	var objetivo := direccion * velocidad
	var cambio := ACELERACION if direccion != Vector2.ZERO else FRENADO
	velocity = velocity.move_toward(objetivo, cambio * delta)
	move_and_slide()

	# Energía
	if supervivencia:
		if corre and velocity.length() > VELOCIDAD_ANDAR:
			supervivencia.gastar_energia(ENERGIA_POR_SEGUNDO * delta)
			if _energia() <= 0.0:
				agotado = true
		else:
			supervivencia.recuperar_energia(delta)
		if agotado and _energia() >= ENERGIA_MINIMA_PARA_CORRER:
			agotado = false

	if agachado:
		modo = "agachado"
	elif velocity.length() < 10.0:
		modo = "parado"
	elif corre:
		modo = "correr"
	else:
		modo = "andar"

	if puede_moverse:
		# Gira hacia el ratón de forma suave (no de golpe)
		var angulo := (get_global_mouse_position() - global_position).angle()
		cuerpo.rotation = lerp_angle(cuerpo.rotation, angulo, 1.0 - exp(-GIRO * delta))
	_animar(delta)
	polvo.emitting = modo == "correr"


func _empezar_a_rodar(direccion: Vector2) -> void:
	if tiempo_rodando > 0.0 or espera_rodar > 0.0:
		return
	if supervivencia and supervivencia.energia < ENERGIA_RODAR:
		return  # demasiado cansado
	# Rueda hacia donde se mueve; si está quieto, hacia donde mira
	direccion_rodar = direccion.normalized() if direccion != Vector2.ZERO else Vector2.RIGHT.rotated(cuerpo.rotation)
	tiempo_rodando = DURACION_RODAR
	if supervivencia:
		supervivencia.gastar_energia(ENERGIA_RODAR)
	modo = "rodar"
	sprite.frame = FOTO_RODAR
	cuerpo.scale = Vector2.ONE
	polvo.emitting = true


func _seguir_rodando(delta: float) -> void:
	tiempo_rodando -= delta
	var avance := 1.0 - tiempo_rodando / DURACION_RODAR  # de 0 a 1
	# Empieza muy rápido y va frenando
	velocity = direccion_rodar * VELOCIDAD_RODAR * (1.0 - avance * 0.6)
	move_and_slide()
	# Da una vuelta completa mientras rueda
	cuerpo.rotation = direccion_rodar.angle() + TAU * avance
	if tiempo_rodando <= 0.0:
		tiempo_rodando = 0.0
		espera_rodar = ESPERA_RODAR
		cuerpo.rotation = direccion_rodar.angle()
		velocity = direccion_rodar * VELOCIDAD_ANDAR
		modo = "andar"


## Nubecitas de polvo en los pies al correr y al rodar.
func _crear_polvo() -> void:
	polvo = CPUParticles2D.new()
	polvo.name = "Polvo"
	polvo.emitting = false
	polvo.amount = 16
	polvo.lifetime = 0.45
	polvo.local_coords = false  # el polvo se queda donde cae, no sigue al jugador
	polvo.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	polvo.emission_sphere_radius = 5.0
	polvo.direction = Vector2.ZERO
	polvo.spread = 180.0
	polvo.gravity = Vector2.ZERO
	polvo.initial_velocity_min = 6.0
	polvo.initial_velocity_max = 18.0
	polvo.damping_min = 20.0
	polvo.damping_max = 30.0
	polvo.scale_amount_min = 1.5
	polvo.scale_amount_max = 3.0
	var rampa := Gradient.new()
	rampa.set_color(0, Color(0.62, 0.56, 0.46, 0.7))
	rampa.set_color(1, Color(0.62, 0.56, 0.46, 0.0))
	polvo.color_ramp = rampa
	polvo.show_behind_parent = true
	add_child(polvo)


## Cuánto ruido hace el jugador ahora: 0 = nada, 1 = andar, 2 = correr.
func nivel_ruido() -> float:
	match modo:
		"correr": return 2.0
		"rodar": return 1.5
		"andar": return 1.0
		"agachado": return 0.2 if velocity.length() > 10.0 else 0.0
	return 0.0


func _animar(_delta: float) -> void:
	if modo == "agachado":
		cuerpo.scale = Vector2(0.92, 0.92)
		if velocity.length() < 10.0:
			sprite.frame = FOTO_AGACHADO
		else:
			distancia_animacion += velocity.length() * get_physics_process_delta_time()
			var i := int(distancia_animacion / (PASO_ANIMACION * 1.5)) % FOTOS_AGACHADO_CAMINAR.size()
			sprite.frame = FOTOS_AGACHADO_CAMINAR[i]
		return
	cuerpo.scale = Vector2.ONE
	if modo == "parado":
		sprite.frame = FOTO_PARADO
		distancia_animacion = 0.0
		return
	# Cambia de fotograma según lo que se ha andado (al correr, más rápido)
	distancia_animacion += velocity.length() * get_physics_process_delta_time()
	var indice := int(distancia_animacion / PASO_ANIMACION) % FOTOS_CAMINAR.size()
	sprite.frame = FOTOS_CAMINAR[indice]


func _energia() -> float:
	return supervivencia.energia if supervivencia else 100.0


func _process(delta: float) -> void:
	# Pequeño parpadeo, como una linterna o una vela
	tiempo += delta
	luz.energy = (1.3 + sin(tiempo * 7.0) * 0.04 + sin(tiempo * 13.0) * 0.03) * factor_luz

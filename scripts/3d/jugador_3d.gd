extends CharacterBody3D
## El superviviente en 3D. 1 metro = 1 casilla del mapa.
## Se mueve con WASD o las flechas, mira hacia donde camina y lleva una linterna
## con sombras reales. Se juega solo con el teclado.
##
## Formas de moverse (igual que en 2D):
##   - Andar (WASD), correr (Shift, gasta energía), agacharse (Ctrl o C, silencioso)
##   - Rodar (Espacio): voltereta rápida para esquivar, gasta energía.
##   - Saltar vallas (Espacio junto a una valla, mirando hacia ella).
##   - Golpear (F): puñetazo a lo que tengas delante.
## El muñeco está hecho con piezas sencillas (cajas, cápsulas y esferas) y se anima
## moviendo piernas y brazos. Es provisional: más adelante se puede cambiar por un modelo.

const VELOCIDAD_ANDAR := 4.4  # metros por segundo
const VELOCIDAD_CORRER := 7.2
const VELOCIDAD_AGACHADO := 2.2
const ACELERACION := 34.0
const FRENADO := 46.0
const ENERGIA_POR_SEGUNDO := 22.0
const ENERGIA_MINIMA_PARA_CORRER := 15.0
const VELOCIDAD_RODAR := 12.5
const DURACION_RODAR := 0.35
const ESPERA_RODAR := 0.35
const ENERGIA_RODAR := 18.0
const GIRO := 14.0  # lo rápido que se gira hacia donde camina
const GIRO_PRIMERA_PERSONA := 2.2  # radianes por segundo al girar con A / D en primera persona
const RADIO := 0.3  # grosor del jugador (para chocar)

const DURACION_SALTO := 0.5  # segundos que dura el salto de una valla
const ALTURA_SALTO := 0.75
const ENERGIA_SALTO := 10.0

const DANO_GOLPE := 25.0  # un infectado tiene 100 de salud: 4 golpes
const ROTACION_PALA := Vector3(2.64, 0.0, 0.0)  # la pala cuelga junto a la pierna: la hoja abajo, un poco hacia fuera y atrás
const ALCANCE_GOLPE := 1.4  # metros
const ANGULO_GOLPE := 110.0  # grados delante de ti
const ESPERA_GOLPE := 0.55  # segundos entre golpes
const ENERGIA_GOLPE := 8.0

const LUZ_ENERGIA := 3.2  # fuerza de la linterna de noche
const LUZ_ALCANCE := 7.0  # metros que alumbra

var supervivencia: Node  # la pone el mundo (para gastar energía)
var camara: Camera3D  # la pone el mundo
## Primera persona (tecla V): W / S avanzan y retroceden hacia donde miras; A / D giran.
var primera_persona := false
var tiempo_disparo := 0.0  # > 0 mientras apunta y dispara (arma de pruebas)
var pistola: Node3D = null  # el arma en la mano derecha
var suelo_y := 0.0  # altura del suelo que pisas: 0 arriba; negativo en el búnker
var lleva_pistola := false  # la pone el mundo (tecla 1): si no, la pistola no se ve
var lleva_pala := false  # la pone el mundo (tecla 2): la pala en la mano (golpea más fuerte y cava)
var pala: Node3D = null
const DANO_PALA := 40.0  # con la pala: 3 golpes por infectado
const ALCANCE_PALA := 1.9
var puede_moverse := true
var agotado := false
var modo := "parado"  # "parado", "andar", "correr", "agachado" o "rodar"
var factor_luz := 1.0  # 1 = linterna entera (noche), 0 = apagada (día)
var mirando := 0.0  # ángulo hacia el que mira (en radianes)

var espera_golpe := 0.0
var tiempo_golpe := 0.0  # > 0 mientras dura la animación del puñetazo
var muerto := false
var vehiculo: Node = null  # el coche en el que va montado (o null)
var tiempo_saltando := 0.0  # > 0 mientras salta una valla
var salto_desde := Vector3.ZERO
var salto_hasta := Vector3.ZERO
var valla_cerca := false  # hay una valla justo delante (para el aviso en pantalla)
var tiempo_rodando := 0.0
var espera_rodar := 0.0
var direccion_rodar := Vector3.FORWARD
var fase_paso := 0.0  # avanza al caminar, para mover piernas y brazos
var tiempo := 0.0
var tiempo_respiracion := 0.0

# Piezas del muñeco (cada una es un punto de giro, como una articulación)
var modelo: Node3D  # todo el muñeco (gira hacia donde camina)
var cadera: Node3D  # pelvis: sube y baja al andar y al agacharse
var tronco: Node3D  # cintura: se inclina y gira un poco
var pecho: Node3D  # respira cuando está parado
var cabeza: Node3D
var muslo_izq: Node3D
var muslo_der: Node3D
var rodilla_izq: Node3D
var rodilla_der: Node3D
var hombro_izq: Node3D
var hombro_der: Node3D
var codo_izq: Node3D
var codo_der: Node3D
const CAPA_PERSONAJE := 2  # capa de dibujo del muñeco (para que su linterna no le haga sombra)
var linterna: OmniLight3D
var relleno: OmniLight3D  # luz suave para que el muñeco no se vea negro de noche
var polvo: CPUParticles3D


## Con qué choca: paredes (capa 1), alféizares de ventanas rotas (capa 3) y cristales (capa 5)
const MASCARA := 1 | 4 | 16


func _ready() -> void:
	add_to_group("jugador")
	collision_mask = MASCARA
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = RADIO
	capsula.height = 1.6
	forma.shape = capsula
	forma.position.y = 0.8
	add_child(forma)
	_construir_muneco()
	_cargar_modelo()
	_crear_linterna()
	_crear_polvo()


# ---------------------------------------------------------------- movimiento

func _physics_process(delta: float) -> void:
	var entrada := Vector2.ZERO
	if puede_moverse:
		entrada = Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo")
	# En el mapa, "arriba" es -Z y "derecha" es +X
	var direccion := Vector3(entrada.x, 0, entrada.y)
	if primera_persona and not muerto and tiempo_saltando <= 0.0 and tiempo_rodando <= 0.0:
		# A / D giran; W / S van hacia delante o hacia atrás según hacia dónde miras
		mirando -= entrada.x * GIRO_PRIMERA_PERSONA * delta
		modelo.rotation.y = mirando
		direccion = Vector3(-sin(mirando), 0, -cos(mirando)) * -entrada.y

	if muerto:
		return
	if tiempo_saltando > 0.0:
		_seguir_saltando(delta)
		return
	espera_golpe = max(0.0, espera_golpe - delta)
	if puede_moverse and Input.is_action_just_pressed("golpear") and espera_golpe <= 0.0 and tiempo_rodando <= 0.0:
		_golpear()
	valla_cerca = _hueco_tras_valla() != Vector3.INF
	espera_rodar = max(0.0, espera_rodar - delta)
	if puede_moverse and Input.is_action_just_pressed("rodar"):
		if valla_cerca:
			_empezar_a_saltar()
			if tiempo_saltando > 0.0:
				return
		else:
			_empezar_a_rodar(direccion)
	if tiempo_rodando > 0.0:
		_seguir_rodando(delta)
		return

	var agachado := puede_moverse and Input.is_action_pressed("agacharse")
	var quiere_correr := Input.is_action_pressed("correr") and direccion != Vector3.ZERO and not agachado
	var corre := quiere_correr and not agotado and _energia() > 0.0

	var vel := VELOCIDAD_ANDAR
	if agachado:
		vel = VELOCIDAD_AGACHADO
	elif corre:
		vel = VELOCIDAD_CORRER

	var objetivo := direccion * vel
	var plano := Vector3(velocity.x, 0, velocity.z)
	plano = plano.move_toward(objetivo, (ACELERACION if direccion != Vector3.ZERO else FRENADO) * delta)
	velocity = Vector3(plano.x, 0, plano.z)
	move_and_slide()
	global_position.y = suelo_y  # siempre pegado al suelo (bajo tierra, al del búnker)

	if supervivencia:
		if corre and plano.length() > VELOCIDAD_ANDAR:
			supervivencia.gastar_energia(ENERGIA_POR_SEGUNDO * delta)
			if _energia() <= 0.0:
				agotado = true
		else:
			supervivencia.recuperar_energia(delta)
		if agotado and _energia() >= ENERGIA_MINIMA_PARA_CORRER:
			agotado = false

	if agachado:
		modo = "agachado"
	elif plano.length() < 0.3:
		modo = "parado"
	elif corre:
		modo = "correr"
	else:
		modo = "andar"

	if puede_moverse and not primera_persona:
		_mirar_hacia(direccion, delta)
	_animar(delta, plano.length())
	if tiempo_golpe > 0.0:
		_animar_golpe(delta)
	if tiempo_disparo > 0.0:
		_animar_disparo(delta)
	polvo.emitting = modo == "correr"


## El personaje se gira solo hacia donde camina (no hace falta el ratón).
func _mirar_hacia(direccion: Vector3, delta: float) -> void:
	if direccion == Vector3.ZERO:
		return  # parado: sigue mirando hacia donde iba
	var angulo := atan2(-direccion.x, -direccion.z)  # el muñeco mira hacia -Z cuando el ángulo es 0
	mirando = lerp_angle(mirando, angulo, 1.0 - exp(-GIRO * delta))
	modelo.rotation.y = mirando


func _empezar_a_rodar(direccion: Vector3) -> void:
	if tiempo_rodando > 0.0 or espera_rodar > 0.0:
		return
	if supervivencia and supervivencia.energia < ENERGIA_RODAR:
		return
	if direccion != Vector3.ZERO:
		direccion_rodar = direccion.normalized()
	else:
		direccion_rodar = Vector3(-sin(mirando), 0, -cos(mirando))
	tiempo_rodando = DURACION_RODAR
	if supervivencia:
		supervivencia.gastar_energia(ENERGIA_RODAR)
	modo = "rodar"
	polvo.emitting = true
	modelo.rotation.y = atan2(-direccion_rodar.x, -direccion_rodar.z)
	mirando = modelo.rotation.y


func _seguir_rodando(delta: float) -> void:
	tiempo_rodando -= delta
	var avance := 1.0 - tiempo_rodando / DURACION_RODAR
	velocity = direccion_rodar * VELOCIDAD_RODAR * (1.0 - avance * 0.6)
	move_and_slide()
	global_position.y = suelo_y
	# Voltereta: el muñeco se hace una bola y da una vuelta hacia delante
	_postura_rodar(delta)
	cadera.rotation.x = -TAU * avance
	cadera.position.y = 0.5
	if tiempo_rodando <= 0.0:
		tiempo_rodando = 0.0
		espera_rodar = ESPERA_RODAR
		cadera.rotation.x = 0.0
		velocity = direccion_rodar * VELOCIDAD_ANDAR
		modo = "andar"


## Mira si hay una valla justo delante (a menos de 0,9 m) y sitio libre detrás.
## Devuelve el punto donde caería, o Vector3.INF si no se puede saltar.
func _hueco_tras_valla() -> Vector3:
	var delante := Vector3(-sin(mirando), 0, -cos(mirando))
	var espacio := get_world_3d().direct_space_state
	var origen := global_position + Vector3(0, 0.6, 0)
	var rayo := PhysicsRayQueryParameters3D.create(origen, origen + delante * 0.9)
	rayo.exclude = [get_rid()]
	var choque := espacio.intersect_ray(rayo)
	if choque.is_empty() or not choque["collider"].is_in_group("valla"):
		return Vector3.INF
	# ¿Hay sitio al otro lado?
	var destino: Vector3 = Vector3(choque["position"].x, 0, choque["position"].z) + delante * 0.6
	var forma := PhysicsShapeQueryParameters3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = RADIO
	capsula.height = 1.6
	forma.shape = capsula
	forma.transform = Transform3D(Basis(), destino + Vector3(0, 0.82, 0))
	forma.exclude = [get_rid()]
	if not espacio.intersect_shape(forma, 1).is_empty():
		return Vector3.INF
	return destino


func _empezar_a_saltar() -> void:
	if supervivencia and supervivencia.energia < ENERGIA_SALTO:
		return
	var destino := _hueco_tras_valla()
	if destino == Vector3.INF:
		return
	if supervivencia:
		supervivencia.gastar_energia(ENERGIA_SALTO)
	salto_desde = global_position
	salto_hasta = destino
	tiempo_saltando = DURACION_SALTO
	modo = "saltar"
	collision_layer = 0  # durante el salto no choca con nada
	collision_mask = 0


func _seguir_saltando(delta: float) -> void:
	tiempo_saltando -= delta
	var avance := clampf(1.0 - tiempo_saltando / DURACION_SALTO, 0.0, 1.0)
	global_position = salto_desde.lerp(salto_hasta, avance)
	modelo.position.y = sin(avance * PI) * ALTURA_SALTO
	# Postura: piernas recogidas y una mano apoyada hacia delante
	_girar(muslo_izq, 1.1, delta)
	_girar(muslo_der, 0.6, delta)
	_girar(rodilla_izq, -1.6, delta)
	_girar(rodilla_der, -1.2, delta)
	_girar(hombro_izq, 1.4, delta)
	_girar(hombro_der, 0.3, delta)
	_girar(tronco, -0.35, delta)
	if tiempo_saltando <= 0.0:
		tiempo_saltando = 0.0
		modelo.position.y = 0.0
		collision_layer = 1
		collision_mask = MASCARA
		velocity = (salto_hasta - salto_desde).normalized() * VELOCIDAD_ANDAR * 0.6
		modo = "andar"


## Puñetazo: daña a los enemigos que estén delante y cerca.
func _golpear() -> void:
	if supervivencia and supervivencia.energia < ENERGIA_GOLPE:
		return
	espera_golpe = ESPERA_GOLPE
	tiempo_golpe = 0.3
	if supervivencia:
		supervivencia.gastar_energia(ENERGIA_GOLPE)
	var delante := Vector3(-sin(mirando), 0, -cos(mirando))
	var alcance := ALCANCE_PALA if lleva_pala else ALCANCE_GOLPE
	for enemigo in get_tree().get_nodes_in_group("enemigos"):
		var hacia: Vector3 = enemigo.global_position - global_position
		if absf(hacia.y) > 3.0:
			continue  # está en otro piso (el búnker)
		hacia.y = 0
		if hacia.length() > alcance:
			continue
		if rad_to_deg(delante.angle_to(hacia.normalized())) > ANGULO_GOLPE / 2.0 and hacia.length() > 0.5:
			continue
		enemigo.recibir_golpe(DANO_PALA if lleva_pala else DANO_GOLPE, global_position)


func _animar_golpe(delta: float) -> void:
	tiempo_golpe -= delta
	var avance := 1.0 - tiempo_golpe / 0.3  # 0 → 1
	# El brazo derecho sale disparado hacia delante y vuelve; el tronco gira un poco
	var fuerza := sin(avance * PI)
	hombro_der.rotation.x = lerpf(0.4, 1.65, fuerza)
	codo_der.rotation.x = lerpf(1.2, 0.05, fuerza)
	tronco.rotation.y = -0.45 * fuerza
	hombro_izq.rotation.x = 0.6 * fuerza


## Cae al suelo al morir.
func morir() -> void:
	muerto = true
	puede_moverse = false
	velocity = Vector3.ZERO
	polvo.emitting = false
	var t := create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(modelo, "rotation:x", PI / 2.0, 0.8)
	t.parallel().tween_property(modelo, "position:y", 0.25, 0.8)


## Cuánto ruido hace: 0 = nada, 1 = andar, 2 = correr.
func nivel_ruido() -> float:
	if vehiculo:
		return vehiculo.nivel_ruido()
	if tiempo_golpe > 0.0:
		return 1.2
	match modo:
		"correr": return 2.0
		"rodar": return 1.5
		"andar": return 1.0
		"agachado": return 0.2 if Vector3(velocity.x, 0, velocity.z).length() > 0.3 else 0.0
	return 0.0


func _energia() -> float:
	return supervivencia.energia if supervivencia else 100.0


# ---------------------------------------------------------------- animación

## Mueve suavemente una articulación hacia el ángulo que toca.
func _girar(pieza: Node3D, x: float, delta: float, y := 0.0, z := 0.0) -> void:
	var k := 1.0 - exp(-18.0 * delta)
	pieza.rotation = Vector3(lerp_angle(pieza.rotation.x, x, k), lerp_angle(pieza.rotation.y, y, k), lerp_angle(pieza.rotation.z, z, k))


func _animar(delta: float, rapidez: float) -> void:
	var k := 1.0 - exp(-14.0 * delta)
	var agachado := modo == "agachado"
	var corriendo := modo == "correr"
	var amplitud := clampf(rapidez / VELOCIDAD_ANDAR, 0.0, 1.5)
	if modo == "parado":
		amplitud = 0.0
	# Al andar, la fase avanza según lo que se recorre
	fase_paso += rapidez * delta * (2.2 if not corriendo else 1.9)
	var s := sin(fase_paso)
	var c := cos(fase_paso)
	var paso := 0.55 if not corriendo else 0.75  # cuánto se abren las piernas

	if agachado:
		# En cuclillas: cadera baja, rodillas dobladas, tronco hacia delante
		var mov := clampf(rapidez / VELOCIDAD_AGACHADO, 0.0, 1.0)
		cadera.position.y = lerpf(cadera.position.y, 0.6, k)
		_girar(muslo_izq, 1.05 + s * 0.3 * mov, delta)
		_girar(muslo_der, 1.05 - s * 0.3 * mov, delta)
		_girar(rodilla_izq, -1.7, delta)
		_girar(rodilla_der, -1.7, delta)
		_girar(tronco, -0.5, delta)
		_girar(hombro_izq, 0.5 - s * 0.25 * mov, delta)
		_girar(hombro_der, 0.5 + s * 0.25 * mov, delta)
		_girar(codo_izq, 0.9, delta)
		_girar(codo_der, 0.9, delta)
		return

	# De pie: el cuerpo sube y baja dos veces por cada zancada
	cadera.position.y = lerpf(cadera.position.y, 0.95 + cos(fase_paso * 2.0) * 0.025 * amplitud, k)
	# Piernas: el muslo va adelante y atrás; la rodilla se dobla cuando la pierna sube
	_girar(muslo_izq, s * paso * amplitud, delta)
	_girar(muslo_der, -s * paso * amplitud, delta)
	_girar(rodilla_izq, -amplitud * (0.12 + 0.85 * maxf(0.0, c)), delta)
	_girar(rodilla_der, -amplitud * (0.12 + 0.85 * maxf(0.0, -c)), delta)
	# Brazos: al revés que las piernas; al correr los codos van más doblados
	var brazo := (0.45 if not corriendo else 0.7) * amplitud
	_girar(hombro_izq, -s * brazo, delta, 0.0, -0.08)
	_girar(hombro_der, s * brazo, delta, 0.0, 0.08)
	var codo := 0.25 + (0.35 if not corriendo else 1.1) * minf(amplitud, 1.0)
	_girar(codo_izq, codo, delta)
	_girar(codo_der, codo, delta)
	# Tronco: se inclina al correr y gira un poco con cada paso
	_girar(tronco, (-0.06 if not corriendo else -0.28) * minf(amplitud, 1.0), delta, s * 0.12 * amplitud)
	_girar(cabeza, 0.0, delta, -s * 0.08 * amplitud)
	# Respiración cuando está parado
	tiempo_respiracion += delta
	pecho.scale = Vector3(1.0, 1.0 + sin(tiempo_respiracion * 2.2) * 0.015 * (1.0 - minf(amplitud, 1.0)), 1.0)


## Montado en la bici: sentado, inclinado hacia el manillar y pedaleando (lo llama el mundo).
func postura_bici(delta: float, fase: float) -> void:
	var k := 1.0 - exp(-14.0 * delta)
	cadera.position.y = lerpf(cadera.position.y, 1.02, k)
	var s := sin(fase)
	_girar(muslo_izq, 1.05 + s * 0.42, delta)
	_girar(muslo_der, 1.05 - s * 0.42, delta)
	_girar(rodilla_izq, -1.25 - cos(fase) * 0.45, delta)
	_girar(rodilla_der, -1.25 + cos(fase) * 0.45, delta)
	_girar(tronco, -0.42, delta)
	_girar(cabeza, 0.3, delta)
	_girar(hombro_izq, 1.15, delta, 0.0, -0.18)
	_girar(hombro_der, 1.15, delta, 0.0, 0.18)
	_girar(codo_izq, 0.35, delta)
	_girar(codo_der, 0.35, delta)


## Postura de bola para la voltereta.
func _postura_rodar(delta: float) -> void:
	_girar(muslo_izq, 1.5, delta)
	_girar(muslo_der, 1.5, delta)
	_girar(rodilla_izq, -2.2, delta)
	_girar(rodilla_der, -2.2, delta)
	_girar(tronco, -0.7, delta)
	_girar(hombro_izq, 1.2, delta)
	_girar(hombro_der, 1.2, delta)
	_girar(codo_izq, 1.4, delta)
	_girar(codo_der, 1.4, delta)


func _process(delta: float) -> void:
	_copiar_pose()
	if pistola:
		pistola.visible = lleva_pistola
	if pala:
		pala.visible = lleva_pala
	tiempo += delta
	# Parpadeo suave de la linterna
	linterna.light_energy = (LUZ_ENERGIA + sin(tiempo * 7.0) * 0.08 + sin(tiempo * 13.0) * 0.05) * factor_luz
	linterna.visible = factor_luz > 0.01
	relleno.light_energy = 0.7 * factor_luz
	relleno.visible = linterna.visible


# ---------------------------------------------------------------- piezas

func _material(color: Color, rugosidad := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugosidad
	return m


## Añade una pieza al muñeco. Se dibuja en su propia capa para que su linterna
## no le haga sombra (el sol sí).
func _pieza(malla: Mesh, color: Color, pos: Vector3, padre: Node3D, escala := Vector3.ONE, rugosidad := 0.85) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = _material(color, rugosidad)
	mi.position = pos
	mi.scale = escala
	mi.layers = CAPA_PERSONAJE
	padre.add_child(mi)
	return mi


func _capsula(radio: float, alto: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radio
	m.height = alto
	m.radial_segments = 16
	m.rings = 6
	return m


func _esfera(radio: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radio
	m.height = radio * 2.0
	m.radial_segments = 16
	m.rings = 10
	return m


func _cilindro(arriba: float, abajo: float, alto: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = arriba
	m.bottom_radius = abajo
	m.height = alto
	m.radial_segments = 16
	return m


func _caja(tam: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = tam
	return b


func _articulacion(pos: Vector3, padre: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	padre.add_child(n)
	return n


# ---------------------------------------------------------------- modelo de Blender
## El personaje se ve con el modelo hecho en Blender (assets/personaje/personaje.glb), que tiene
## esqueleto. Las animaciones siguen siendo las de este script: se calculan sobre un "muñeco guía"
## invisible (cadera, muslos, rodillas, brazos...) y cada fotograma se copian a los huesos del modelo.
## Así andar, correr, agacharse, rodar, saltar, golpear y morir funcionan igual que antes.
const MODELO := "res://assets/personaje/personaje.glb"
var esqueleto: Skeleton3D = null
var huesos := []  # [índice del hueso, articulación guía]
var hueso_caderas := -1


func _cargar_modelo() -> void:
	if not ResourceLoader.exists(MODELO):
		return  # sin modelo se ve el muñeco hecho con formas
	var escena: PackedScene = load(MODELO)
	var pj := escena.instantiate() as Node3D
	pj.rotation.y = PI  # el modelo mira hacia +Z y el juego hacia -Z
	modelo.add_child(pj)
	for n in pj.find_children("*", "Skeleton3D", true, false):
		esqueleto = n
	if esqueleto == null:
		pj.queue_free()
		return
	# Esconder el muñeco de formas (sus articulaciones siguen moviéndose como guía)
	for n in modelo.find_children("*", "GeometryInstance3D", true, false):
		if not pj.is_ancestor_of(n):
			n.visible = false
	for n in pj.find_children("*", "MeshInstance3D", true, false):
		n.layers = CAPA_PERSONAJE
		n.extra_cull_margin = 1.0
		for i in n.mesh.get_surface_count():
			var m := n.mesh.surface_get_material(i) as BaseMaterial3D
			if m and m.resource_name in ["Piel", "Camiseta", "Pantalon"]:
				m.vertex_color_use_as_albedo = true  # el color (barba, manchas, suciedad) va pintado en los vértices
				m.vertex_color_is_srgb = false
			if m and m.resource_name == "DibujoCamiseta":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			elif m and m.resource_name == "Cristal":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color.a = 0.15
	var pares := {"Caderas": cadera, "Columna": tronco, "Pecho": pecho, "Cabeza": cabeza,
		"Muslo.L": muslo_izq, "Pierna.L": rodilla_izq, "Muslo.R": muslo_der, "Pierna.R": rodilla_der,
		"Brazo.L": hombro_izq, "Antebrazo.L": codo_izq, "Brazo.R": hombro_der, "Antebrazo.R": codo_der}
	# En el orden del esqueleto (los padres antes que los hijos)
	for i in esqueleto.get_bone_count():
		var nombre := esqueleto.get_bone_name(i)
		if pares.has(nombre):
			huesos.append([i, pares[nombre]])
	hueso_caderas = esqueleto.find_bone("Caderas")
	_poner_pistola()
	_poner_pala()


## Pistola en la mano derecha (pegada al hueso de la mano, así se mueve con ella).
func _poner_pistola() -> void:
	var enganche := BoneAttachment3D.new()
	enganche.bone_name = "Mano.R"
	esqueleto.add_child(enganche)
	pistola = Node3D.new()
	enganche.add_child(pistola)
	# El hueso de la mano apunta hacia abajo (eje Y): la pistola sale de la palma hacia delante
	pistola.position = Vector3(0.0, 0.09, 0.03)
	pistola.rotation = Vector3(PI / 2, 0, 0)
	var negro := _material(Color(0.07, 0.07, 0.08), 0.35)
	var gris := _material(Color(0.25, 0.25, 0.27), 0.4)
	for p in [[Vector3(0.035, 0.05, 0.2), Vector3(0, 0.03, -0.06), negro],  # corredera
			[Vector3(0.03, 0.12, 0.05), Vector3(0, -0.035, 0.01), gris],  # empuñadura
			[Vector3(0.01, 0.035, 0.035), Vector3(0, -0.005, -0.03), negro]]:  # gatillo
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[0]
		mi.mesh = b
		mi.material_override = p[2]
		mi.position = p[1]
		mi.layers = CAPA_PERSONAJE
		pistola.add_child(mi)


## La pala en la mano derecha, agarrada cerca del mango: cuelga junto a la pierna con la hoja casi en el suelo.
func _poner_pala() -> void:
	var enganche := BoneAttachment3D.new()
	enganche.bone_name = "Mano.R"
	esqueleto.add_child(enganche)
	pala = Node3D.new()
	pala.visible = false
	enganche.add_child(pala)
	pala.position = Vector3(0.0, 0.08, 0.02)
	pala.rotation = ROTACION_PALA
	var madera := _material(Color(0.5, 0.35, 0.2), 0.7)
	var acero := _material(Color(0.36, 0.37, 0.4), 0.45)
	acero.metallic = 0.7
	var filo := _material(Color(0.62, 0.63, 0.66), 0.3)
	filo.metallic = 0.85
	# El palo va a lo largo del eje Y de "pala": la hoja en -Y, el mango en T en +Y
	var palo := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.018
	c.bottom_radius = 0.018
	c.height = 0.75
	c.radial_segments = 10
	palo.mesh = c
	palo.material_override = madera
	palo.position = Vector3(0, -0.255, 0)
	pala.add_child(palo)
	var piezas := [
		[Vector3(0.12, 0.03, 0.03), Vector3(0, 0.13, 0), madera],  # mango en T
		[Vector3(0.05, 0.1, 0.05), Vector3(0, -0.64, 0), acero],  # casquillo
		[Vector3(0.2, 0.22, 0.012), Vector3(0, -0.79, 0), acero],  # hoja
		[Vector3(0.16, 0.03, 0.013), Vector3(0, -0.905, 0), filo],  # filo
		[Vector3(0.21, 0.025, 0.03), Vector3(0, -0.685, 0), acero],  # pisador
	]
	for p in piezas:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[0]
		mi.mesh = b
		mi.material_override = p[2]
		mi.position = p[1]
		pala.add_child(mi)
	for mi in pala.get_children():
		mi.layers = CAPA_PERSONAJE


## Apuntar con el brazo derecho estirado hacia delante.
func _animar_disparo(delta: float) -> void:
	tiempo_disparo -= delta
	var retroceso := maxf(0.0, tiempo_disparo - 0.25) * 3.0  # el arma sube un poco al disparar
	hombro_der.rotation.x = 1.5 + retroceso * 0.3
	codo_der.rotation.x = 0.05
	hombro_izq.rotation.x = 1.25
	codo_izq.rotation.x = 0.35
	tronco.rotation.y = -0.25


## Punta del cañón (para el fogonazo y la estela de la bala).
func boca_del_arma() -> Vector3:
	# Donde queda la pistola con el brazo estirado (delante del hombro derecho)
	var delante := Vector3(-sin(mirando), 0, -cos(mirando))
	var derecha := Vector3(-delante.z, 0, delante.x)
	return global_position + delante * 0.95 + derecha * 0.18 + Vector3(0, 1.4, 0)


## Copia la postura del muñeco guía a los huesos del modelo.
func _copiar_pose() -> void:
	if esqueleto == null:
		return
	var giro := Basis(Vector3.UP, PI)  # pasar del espacio del muñeco guía (mira a -Z) al del modelo (+Z)
	var base_inv := modelo.global_basis.orthonormalized().inverse()
	esqueleto.reset_bone_poses()
	for par in huesos:
		var i: int = par[0]
		var guia: Node3D = par[1]
		# Giro de la articulación guía respecto al muñeco, llevado al espacio del esqueleto
		var r := giro * (base_inv * guia.global_basis.orthonormalized()) * giro.inverse()
		var reposo := esqueleto.get_bone_global_rest(i)
		var padre := esqueleto.get_bone_parent(i)
		var global_padre := esqueleto.get_bone_global_pose(padre) if padre >= 0 else Transform3D()
		var global_reposo_padre := esqueleto.get_bone_global_rest(padre) if padre >= 0 else Transform3D()
		# Dónde queda la cabeza del hueso: la arrastra el padre
		var origen := global_padre * (global_reposo_padre.affine_inverse() * reposo.origin)
		var deseado := Transform3D(r * reposo.basis, origen)
		if i == hueso_caderas:
			var d := cadera.position - Vector3(0, 0.95, 0)
			deseado.origin += giro * d
		var local := global_padre.affine_inverse() * deseado
		esqueleto.set_bone_pose_rotation(i, local.basis.get_rotation_quaternion())
		esqueleto.set_bone_pose_position(i, local.origin)


## El personaje (según el diseño de Conie): grandote, con gafas, pelo rizado y bigote,
## camiseta blanca sucia con un dibujo, pantalón corto negro de bolsillos con rayas,
## calcetines blancos, zapatillas, reloj y una mochila militar verde.
func _construir_muneco() -> void:
	var camiseta := Color(0.86, 0.84, 0.79)
	var camiseta_sucia := Color(0.7, 0.67, 0.6)
	var pantalon := Color(0.1, 0.1, 0.11)
	var raya := Color(0.85, 0.85, 0.85)
	var piel := Color(0.88, 0.7, 0.58)
	var pelo := Color(0.12, 0.09, 0.07)
	var calcetin := Color(0.9, 0.9, 0.88)
	var zapatilla := Color(0.32, 0.33, 0.35)
	var suela := Color(0.85, 0.84, 0.8)
	var mochila := Color(0.29, 0.31, 0.19)
	var correa := Color(0.12, 0.12, 0.11)
	var montura := Color(0.05, 0.05, 0.05)
	var sangre := Color(0.42, 0.08, 0.06)

	modelo = Node3D.new()
	add_child(modelo)
	cadera = _articulacion(Vector3(0, 0.95, 0), modelo)

	# --- Piernas (el muñeco mira hacia -Z)
	for lado in [-1, 1]:
		var muslo := _articulacion(Vector3(lado * 0.12, 0, 0), cadera)
		_pieza(_capsula(0.11, 0.48), pantalon, Vector3(0, -0.2, 0), muslo)  # pantalón corto
		_pieza(_cilindro(0.112, 0.118, 0.05), pantalon, Vector3(0, -0.39, 0), muslo)  # bajo del pantalón
		for i in 2:  # dos rayas blancas por fuera
			_pieza(_caja(Vector3(0.012, 0.36, 0.02)), raya, Vector3(lado * 0.113, -0.22, -0.02 + i * 0.03), muslo)
		_pieza(_caja(Vector3(0.03, 0.12, 0.1)), pantalon.lightened(0.08), Vector3(lado * 0.11, -0.25, 0.03), muslo)  # bolsillo
		var rodilla := _articulacion(Vector3(0, -0.45, 0), muslo)
		_pieza(_capsula(0.07, 0.42), piel, Vector3(0, -0.19, 0), rodilla)  # pantorrilla
		_pieza(_cilindro(0.068, 0.066, 0.12), calcetin, Vector3(0, -0.36, 0), rodilla)  # calcetín
		# Zapatilla
		_pieza(_caja(Vector3(0.13, 0.09, 0.26)), zapatilla, Vector3(0, -0.45, -0.05), rodilla)
		_pieza(_caja(Vector3(0.14, 0.035, 0.27)), suela, Vector3(0, -0.5, -0.05), rodilla)
		_pieza(_caja(Vector3(0.02, 0.05, 0.12)), suela, Vector3(lado * 0.066, -0.45, -0.06), rodilla)  # raya de la zapatilla
		if lado < 0:
			muslo_izq = muslo
			rodilla_izq = rodilla
		else:
			muslo_der = muslo
			rodilla_der = rodilla

	# --- Tronco: barriga grande
	tronco = _articulacion(Vector3(0, 0.02, 0), cadera)
	_pieza(_cilindro(0.215, 0.215, 0.08), pantalon, Vector3(0, 0.0, 0), tronco)  # cintura del pantalón
	_pieza(_esfera(0.21), camiseta, Vector3(0, 0.14, 0), tronco, Vector3(1.22, 0.95, 1.08))
	_pieza(_esfera(0.17), camiseta, Vector3(0, 0.12, -0.08), tronco, Vector3(1.05, 0.95, 1.0))  # barriga
	_pieza(_esfera(0.1), piel, Vector3(0, 0.035, -0.15), tronco, Vector3(1.5, 0.35, 0.8))  # se asoma la tripa
	pecho = _articulacion(Vector3(0, 0.22, 0), tronco)
	_pieza(_capsula(0.21, 0.5), camiseta, Vector3(0, 0.12, 0), pecho, Vector3(1.28, 1, 0.98))
	# Dibujo de la camiseta (un mando de consola con cara) y manchas
	var dibujo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.27, 0.27)
	dibujo.mesh = quad
	var mat_dibujo := StandardMaterial3D.new()
	mat_dibujo.albedo_texture = load("res://assets/personaje/camiseta.png")
	mat_dibujo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_dibujo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat_dibujo.roughness = 0.9
	dibujo.material_override = mat_dibujo
	dibujo.position = Vector3(0, 0.2, -0.24)
	dibujo.rotation.y = PI
	dibujo.layers = CAPA_PERSONAJE
	tronco.add_child(dibujo)
	for m in [[Vector3(-0.13, -0.08, -0.2), 0.03], [Vector3(0.1, 0.2, -0.19), 0.02], [Vector3(0.16, -0.12, -0.17), 0.025]]:
		_pieza(_esfera(m[1]), sangre, m[0], pecho, Vector3(1, 1, 0.3))
	_pieza(_esfera(0.06), camiseta_sucia, Vector3(-0.05, -0.14, -0.19), pecho, Vector3(1.6, 0.8, 0.3))
	# Cuello de la camiseta y cuello
	_pieza(_cilindro(0.085, 0.1, 0.05), camiseta_sucia, Vector3(0, 0.37, 0), pecho)
	_pieza(_cilindro(0.075, 0.085, 0.09), piel, Vector3(0, 0.41, 0), pecho)

	# --- Cabeza: cara redonda, papada, gafas, bigote y pelo rizado
	cabeza = _articulacion(Vector3(0, 0.47, 0), pecho)
	_pieza(_esfera(0.12), piel, Vector3(0, 0.1, 0), cabeza, Vector3(1.05, 1.06, 1.0))
	_pieza(_esfera(0.08), piel, Vector3(0, 0.0, -0.05), cabeza, Vector3(1.3, 0.6, 0.9))  # papada
	_pieza(_esfera(0.022), piel.darkened(0.06), Vector3(0, 0.085, -0.122), cabeza, Vector3(1, 0.9, 1))  # nariz
	_pieza(_caja(Vector3(0.07, 0.016, 0.02)), pelo, Vector3(0, 0.055, -0.115), cabeza)  # bigote
	for lado in [-1, 1]:
		_pieza(_esfera(0.012), Color(0.08, 0.07, 0.06), Vector3(lado * 0.042, 0.11, -0.108), cabeza, Vector3.ONE, 0.3)  # ojos
		_pieza(_esfera(0.026), piel, Vector3(lado * 0.122, 0.09, 0), cabeza, Vector3(0.5, 1, 0.8))  # orejas
		# Gafas de pasta negra: cada cristal es un marco de 4 palos
		var cx: float = lado * 0.045
		var z := -0.123
		_pieza(_caja(Vector3(0.06, 0.008, 0.008)), montura, Vector3(cx, 0.133, z), cabeza)
		_pieza(_caja(Vector3(0.06, 0.008, 0.008)), montura, Vector3(cx, 0.09, z), cabeza)
		_pieza(_caja(Vector3(0.008, 0.05, 0.008)), montura, Vector3(cx - 0.03, 0.111, z), cabeza)
		_pieza(_caja(Vector3(0.008, 0.05, 0.008)), montura, Vector3(cx + 0.03, 0.111, z), cabeza)
		_pieza(_caja(Vector3(0.006, 0.006, 0.12)), montura, Vector3(lado * 0.118, 0.125, -0.06), cabeza)  # patillas
	_pieza(_caja(Vector3(0.02, 0.006, 0.008)), montura, Vector3(0, 0.125, -0.124), cabeza)  # puente
	# Pelo rizado: muchas bolitas oscuras arriba, detrás y a los lados
	var rizos := RandomNumberGenerator.new()
	rizos.seed = 7
	_pieza(_esfera(0.122), pelo, Vector3(0, 0.15, 0.015), cabeza, Vector3(1.04, 0.72, 1.02))
	for i in 26:
		var ang := rizos.randf() * TAU
		var alto := rizos.randf_range(0.12, 0.24)
		var radio := 0.12 * sqrt(maxf(0.0, 1.0 - pow((alto - 0.1) / 0.14, 2.0))) + 0.01
		var pos := Vector3(cos(ang) * radio, alto, sin(ang) * radio * 0.95 + 0.015)
		if pos.z < -0.06 and alto < 0.19:
			continue  # la frente queda despejada
		_pieza(_esfera(rizos.randf_range(0.032, 0.045)), pelo.lightened(rizos.randf_range(0.0, 0.1)), pos, cabeza)

	# --- Brazos: mangas cortas, brazos al aire y reloj en la muñeca izquierda
	for lado in [-1, 1]:
		var hombro := _articulacion(Vector3(lado * 0.27, 0.3, 0), pecho)
		_pieza(_esfera(0.075), camiseta, Vector3(0, -0.01, 0), hombro)
		_pieza(_cilindro(0.088, 0.094, 0.15), camiseta, Vector3(0, -0.07, 0), hombro)  # manga corta
		_pieza(_capsula(0.076, 0.32), piel, Vector3(0, -0.15, 0), hombro)
		var codo := _articulacion(Vector3(0, -0.29, 0), hombro)
		_pieza(_capsula(0.067, 0.3), piel, Vector3(0, -0.12, 0), codo)
		_pieza(_esfera(0.055), piel, Vector3(0, -0.3, -0.01), codo, Vector3(0.85, 1.1, 0.9))  # mano
		if lado < 0:
			_pieza(_cilindro(0.07, 0.07, 0.035), Color(0.08, 0.08, 0.08), Vector3(0, -0.23, 0), codo)  # reloj
			_pieza(_caja(Vector3(0.04, 0.012, 0.045)), Color(0.15, 0.17, 0.16), Vector3(0, -0.23, -0.066), codo, Vector3.ONE, 0.3)
			hombro_izq = hombro
			codo_izq = codo
		else:
			hombro_der = hombro
			codo_der = codo

	# --- Mochila militar verde (a la espalda, +Z)
	_pieza(_caja(Vector3(0.42, 0.5, 0.2)), mochila, Vector3(0, 0.1, 0.3), pecho)
	_pieza(_esfera(0.21), mochila, Vector3(0, 0.33, 0.3), pecho, Vector3(1.0, 0.35, 0.48))  # parte de arriba redonda
	_pieza(_caja(Vector3(0.3, 0.2, 0.07)), mochila.darkened(0.12), Vector3(0, -0.03, 0.42), pecho)  # bolsillo delantero
	for lado in [-1, 1]:
		_pieza(_caja(Vector3(0.07, 0.24, 0.14)), mochila.darkened(0.08), Vector3(lado * 0.24, 0.02, 0.3), pecho)  # bolsillos laterales
		_pieza(_caja(Vector3(0.045, 0.46, 0.025)), correa, Vector3(lado * 0.12, 0.13, -0.205), pecho)  # correas por delante
	_pieza(_caja(Vector3(0.24, 0.025, 0.02)), correa, Vector3(0, 0.25, -0.2), pecho)  # correa del pecho
	# Parche "GAMER SURVIVOR"
	_pieza(_caja(Vector3(0.16, 0.06, 0.01)), Color(0.15, 0.15, 0.13), Vector3(0, 0.18, 0.405), pecho)
	var parche := Label3D.new()
	parche.text = "GAMER\nSURVIVOR"
	parche.font_size = 32
	parche.pixel_size = 0.0011
	parche.modulate = Color(0.85, 0.82, 0.7)
	parche.outline_size = 0
	parche.position = Vector3(0, 0.18, 0.412)
	parche.layers = CAPA_PERSONAJE
	pecho.add_child(parche)
	_pieza(_esfera(0.025), Color(0.95, 0.78, 0.2), Vector3(0.1, 0.06, 0.46), pecho, Vector3(1, 1, 0.3))  # parche amarillo


func _crear_linterna() -> void:
	linterna = OmniLight3D.new()
	linterna.position = Vector3(0, 1.9, 0)
	linterna.omni_range = LUZ_ALCANCE
	linterna.omni_attenuation = 1.2
	linterna.light_color = Color(1.0, 0.82, 0.55)
	linterna.light_energy = LUZ_ENERGIA
	linterna.shadow_enabled = true  # las paredes tapan la luz de verdad
	linterna.shadow_caster_mask = 1  # pero el muñeco (capa 2) no hace sombra con ella
	linterna.light_cull_mask = 0xFFFFF & ~(1 << 18)  # no ilumina los brazos de primera persona (tienen su luz)
	add_child(linterna)
	relleno = OmniLight3D.new()
	relleno.position = Vector3(0, 1.1, 0.8)  # un poco hacia la cámara
	relleno.omni_range = 1.6
	relleno.light_color = Color(1.0, 0.85, 0.65)
	relleno.light_energy = 0.7
	relleno.light_specular = 0.0
	relleno.light_cull_mask = 0xFFFFF & ~(1 << 18)
	add_child(relleno)


func _crear_polvo() -> void:
	polvo = CPUParticles3D.new()
	polvo.emitting = false
	polvo.amount = 18
	polvo.lifetime = 0.5
	polvo.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2(0.12, 0.12)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	quad.material = m
	polvo.mesh = quad
	polvo.position = Vector3(0, 0.08, 0)
	polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	polvo.emission_sphere_radius = 0.15
	polvo.direction = Vector3(0, 1, 0)
	polvo.spread = 70.0
	polvo.gravity = Vector3.ZERO
	polvo.initial_velocity_min = 0.2
	polvo.initial_velocity_max = 0.6
	polvo.scale_amount_min = 0.8
	polvo.scale_amount_max = 1.8
	var rampa := Gradient.new()
	rampa.set_color(0, Color(0.62, 0.56, 0.46, 0.6))
	rampa.set_color(1, Color(0.62, 0.56, 0.46, 0.0))
	polvo.color_ramp = rampa
	add_child(polvo)

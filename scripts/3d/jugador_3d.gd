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
## El modelo experimental usa piezas articuladas sencillas que se animan con
## las mismas posturas de movimiento que el jugador original.

signal golpe_acertado  # un puñetazo o un palazo ha dado a alguien (la cámara se sacude)

const Habilidades = preload("res://datos/habilidades.gd")
const CelularEnMano = preload("res://scripts/celular/celular_en_mano.gd")
const VELOCIDAD_ANDAR := 4.4  # metros por segundo (las de antes: con "pasos" apagado en F9)
const VELOCIDAD_CORRER := 7.2
const VELOCIDAD_AGACHADO := 2.2
## Velocidades con "pasos" encendido (F9): más lentas, y los pies pisan sin patinar (scripts/3d/zancada.gd)
const VELOCIDAD_ANDAR_NUEVA := 2.5
const VELOCIDAD_CORRER_NUEVA := 5.0
const VELOCIDAD_AGACHADO_NUEVA := 1.0
const ACELERACION := 34.0
const FRENADO := 46.0
const ENERGIA_POR_SEGUNDO := 9.0  # al correr: unos 11 segundos seguidos con la energía llena
const ENERGIA_MINIMA_PARA_CORRER := 15.0
const VELOCIDAD_RODAR := 12.5
const DURACION_RODAR := 0.35
const ESPERA_RODAR := 0.35
const ENERGIA_RODAR := 18.0
const GIRO := 14.0  # lo rápido que se gira hacia donde camina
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
var tiempo_disparo := 0.0  # > 0 mientras apunta y dispara
var golpe_propio := Callable()  # (arsenal, MS-07) da el golpe si llevas un arma de época; devuelve true
var postura_arma := Callable()  # (arsenal) postura añadida para las armas de dos manos
var manos_de_arma := {}   # "der"/"izq" -> esa mano la lleva el arma (scripts/3d/armas/postura_muneco.gd)
var punta_viva := Callable()   # (arsenal) la punta del arma nueva levantada; null = la cuenta de siempre
var pose_arma := ""  # (arsenal) cómo cierra la mano el muñeco; "" = lo de siempre
var apuntando_mira := false  # con el ojo en la mira (botón derecho): no se corre
var golpe_arma := 0.0  # 1 al salir el tiro → 0: la patada del arma en los brazos
var pistola: Node3D = null  # el arma en la mano derecha
var forcejeo := Callable()  # agarrado por un infectado: recibe "golpear" o "rodar" y devuelve true si gastó la tecla
var suelo_y := 0.0  # altura del suelo que pisas: 0 arriba; negativo en el búnker


## Altura a la que van los pies: en el búnker, su suelo; arriba, el relieve del campo.
func _altura_suelo() -> float:
	return suelo_y if suelo_y < -1.0 else suelo_y + MundoVivo.altura(global_position)
var lleva_pistola := false  # la pone el mundo (tecla 1): si no, la pistola no se ve
var mira_celular := false  # la pone el mundo (celular abierto): Guido saca el teléfono y lo mira
var alumbra_celular := false  # la pone el mundo: modo linterna (celular cerrado, su luz prendida, en la mano)
var _alumbra_k := 0.0
var _corre_k := 0.0
var celular_t := 0.0  # 0 guardado → 1 delante de la cara (scripts/celular/celular_en_mano.gd)
var _celular_mano: Node3D = null  # el de la mano que lo lleva ahora
var celular_lado := "Der"  # "Izq" cuando alumbra con la izquierda y lleva un arma de una mano en la derecha
var _celulares := {}  # "Der" / "Izq" -> el teléfono de esa mano
var _rig := {}
var lleva_pala := false  # la pone el mundo (tecla 2): la pala en la mano (golpea más fuerte y cava)
var pala: Node3D = null
const DANO_PALA := 40.0  # con la pala: 3 golpes por infectado
const ALCANCE_PALA := 1.9
var puede_moverse := true
var quiere_ir := Vector3.ZERO           # hacia dónde aprietan las teclas (en el mundo)
var empuja_a: Node3D = null             # el vehículo que está empujando (averias_vehiculo.gd)
var _empuje_k := 0.0
var agotado := false
var rueda: CanvasLayer  # la rueda de acciones (la pone el mundo; los demás jugadores no tienen)
var modo := "parado"  # "parado", "andar", "correr", "agachado" o "rodar"
var factor_luz := 1.0  # 1 = linterna entera (noche), 0 = apagada (día)
var mirando := 0.0  # ángulo hacia el que mira (en radianes)
var raton_fp := false  # primera persona con el ratón atrapado (lo pone scripts/raton_fp.gd); A / D andan de lado siempre

var espera_golpe := 0.0
var gesto_mano := 0.0  # > 0: acariciar, dar de comer, ordeñar (scripts/3d/animales/)
var gesto_abajo := true  # agachado (perro, gallina) o de pie (vaca, caballo)
var _gesto_k := 0.0
var tiempo_golpe := 0.0:  # > 0 mientras dura la animación del puñetazo
	set(v):
		if v > tiempo_golpe and v > 0.0:
			dura_golpe = v
		tiempo_golpe = v
var dura_golpe := 0.3    # cuánto dura entera la que está en marcha
var pausa_golpe := 0.0   # > 0: el arma se clava un instante al dar (el golpe "pesa")
var muerto := false
var vehiculo: Node = null  # el coche en el que va montado (o null)
var asiento := 0  # en qué asiento va (1 = conduce); lo pone el mundo
var _cuadro_bici := -100  # último fotograma con la postura de la bici puesta
var en_bici: bool:  # va montado en una bici (las manos agarran el manubrio)
	get:
		return Engine.get_process_frames() - _cuadro_bici < 10
var en_agua := 0.0  # metros de agua donde estás (lo pone jugador_agua.gd; 0 = en seco)
var agua_comp: Node  # scripts/3d/jugador_agua.gd: meterse en el agua y mojarse
var _bici_esfuerzo := 0.0  # 0..1: cuánto empuja el cuerpo al pedalear (postura_bici)
var _bici_parado := 0.0  # 0..1: pie al suelo con la bici parada (postura_bici)
var tiempo_saltando := 0.0  # > 0 mientras salta una valla
var salto_desde := Vector3.ZERO
var salto_hasta := Vector3.ZERO
var trepador := Callable()  # Espacio ante una ventana rota o abierta (scripts/3d/hogar/ventana_uso.gd)
var ventana_delante := false
var valla_cerca := false  # hay una valla justo delante (para el aviso en pantalla)
var tiempo_rodando := 0.0
var espera_rodar := 0.0
var direccion_rodar := Vector3.FORWARD
var _inclinacion := Vector4.ZERO  # física nueva: (adelante, de lado, sus velocidades) del cuerpo
var _plano_antes := Vector3.ZERO
var _paso_contado := 0
var _espera_polvo_giro := 0.0
var fase_paso := 0.0  # avanza al caminar, para mover piernas y brazos
var tiempo := 0.0
var tiempo_respiracion := 0.0
var ritmo_cuerpo := 1.0  # esguince, adrenalina... (scripts/3d/tiendas/cuerpo.gd)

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
var _alto_cadera := 0.95  # altura de la cadera de pie: cada cuerpo tiene la suya
var _pantorrilla := 0.38  # de la rodilla a la planta (para los pedales)
var _mano_der: Node3D  # punto donde agarra la mano derecha (sirve también, en espejo, para la izquierda)
const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")
const Agua = preload("res://scripts/3d/agua.gd")
const SuavizadoVisual = preload("res://scripts/3d/suavizado_visual.gd")
var _duracion_rodar := DURACION_RODAR  # (más largas al tirarte de un vehículo)
var _vel_rodar := VELOCIDAD_RODAR
var _vueltas_rodar := 1.0
const GUIDO_CARICATURA = preload("res://scripts/3d/guido_caricatura.gd")
const Zancada = preload("res://scripts/3d/zancada.gd")
const PosturaNatural = preload("res://scripts/3d/postura_natural.gd")
var postura := PosturaNatural.new()  # espalda, cabeza y brazos al andar (interruptor "andar_natural")
var zancada := Zancada.new()  # piernas que pisan sin patinar (interruptor "pasos" en F9)
const EstiloLuces = preload("res://scripts/3d/estilo_luces.gd")
const CAPA_PERSONAJE := 2  # capa de dibujo del muñeco (para que su linterna no le haga sombra)
var linterna: OmniLight3D
var relleno: OmniLight3D  # luz suave para que el muñeco no se vea negro de noche
var polvo: CPUParticles3D


## Con qué choca: paredes (capa 1), alféizares de ventanas rotas (capa 3) y cristales (capa 5)
const MASCARA := 1 | 4 | 16


func _ready() -> void:
	SuavizadoVisual.poner(self)  # sin tirones en pantallas de 120 Hz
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
	_crear_linterna()
	_crear_polvo()
	agua_comp = Node.new()
	agua_comp.name = "Agua"
	agua_comp.set_script(load("res://scripts/3d/jugador_agua.gd"))
	add_child(agua_comp)


# ---------------------------------------------------------------- movimiento

func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return  # tiempo parado del todo: la velocidad real (metros / 0) no es un número y deformaría el muñeco para siempre
	var entrada := Vector2.ZERO
	if puede_moverse and not (rueda and rueda.flechas_ocupadas()):
		entrada = Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo")
	# En el mapa, "arriba" es -Z y "derecha" es +X
	var direccion := Vector3(entrada.x, 0, entrada.y)
	if primera_persona and not muerto and tiempo_saltando <= 0.0 and tiempo_rodando <= 0.0:
		# Como cualquier juego de PC: se mira SOLO con el ratón (o el stick derecho);
		# W / S van hacia delante y atrás, A / D de lado (nunca giran la vista).
		# (Antes, si el ratón no estaba atrapado, A / D giraban "como un tanque": quitado el 21/12/2026.)
		var delante := Vector3(-sin(mirando), 0, -cos(mirando))
		var derecha := Vector3(-delante.z, 0, delante.x)
		direccion = delante * -entrada.y + derecha * entrada.x
		if direccion.length() > 1.0:
			direccion = direccion.normalized()

	if muerto:
		return
	if tiempo_saltando > 0.0:
		_seguir_saltando(delta)
		return
	if trepando != null:  # agarrado a una escalera (scripts/3d/techos/trepar.gd)
		trepando.seguir(delta, entrada)
		return
	espera_golpe = max(0.0, espera_golpe - delta)
	var en_rueda: bool = rueda != null and rueda.manda()
	if puede_moverse and not en_rueda and Input.is_action_just_pressed("golpear") and forcejeo.is_valid() and forcejeo.call("golpear"):
		pass  # se está sacando a uno de encima
	elif puede_moverse and not en_rueda and Input.is_action_just_pressed("golpear") and espera_golpe <= 0.0 and tiempo_rodando <= 0.0 and not efectos.has("cargar"):
		_golpear()
	valla_cerca = not ventana_delante and _hueco_tras_valla() != Vector3.INF
	espera_rodar = max(0.0, espera_rodar - delta)
	if puede_moverse and not en_rueda and vuelo == null and Input.is_action_just_pressed("rodar") and not (forcejeo.is_valid() and forcejeo.call("rodar")):
		if trepador.is_valid() and trepador.call():
			return
		if valla_cerca:
			_empezar_a_saltar()
			if tiempo_saltando > 0.0:
				return
		else:
			_empezar_a_rodar(direccion)
	if tiempo_rodando > 0.0:
		_seguir_rodando(delta)
		return

	var agachado: bool = puede_moverse and (rueda.agachado() if rueda else Input.is_action_pressed("agacharse"))
	if vicioso:
		agachado = agachado or vicioso.cuclillas
		direccion = vicioso.torcer(direccion, delta)
	var quiere_correr := Input.is_action_pressed("correr") and direccion != Vector3.ZERO and not agachado and not mira_celular and not apuntando_mira  # mirando el celular no se corre
	var corre := quiere_correr and not agotado and _energia() > 0.0 and en_agua < Agua.PROFUNDIDAD_SIN_CORRER

	var vel := vel_andar()
	if agachado:
		vel = vel_agachado()
	elif corre:
		vel = vel_correr()
	if mira_celular:
		vel *= 0.65  # mirando el celular se anda más despacio
	if en_agua > 0.0:  # el agua frena: con agua al pecho vas a menos de la mitad
		vel *= lerpf(0.85, 0.4, clampf(en_agua / Agua.PROFUNDIDAD_MAX, 0.0, 1.0))

	quiere_ir = direccion
	var objetivo := direccion * vel
	if MundoVivo.techos != null:
		objetivo = MundoVivo.techos.en_cuesta(global_position, objetivo)  # tejados y escaleras frenan (o te resbalas)
	if borde_trepado != Vector3.ZERO:  # recién subido con la tecla aún pulsada: no se vuelve a caer por el hueco
		if entrada.length() < 0.2:
			borde_trepado = Vector3.ZERO
		elif objetivo.dot(borde_trepado) > 0.0:
			objetivo -= borde_trepado * objetivo.dot(borde_trepado)
	var plano := Vector3(velocity.x, 0, velocity.z)
	if Fisica.on("jugador"):
		plano = _mover_con_peso(plano, objetivo, corre, delta)
	else:
		plano = plano.move_toward(objetivo, (ACELERACION if direccion != Vector3.ZERO else FRENADO) * delta)
	velocity = Vector3(plano.x, 0, plano.z)
	var previa := velocity
	var antes := global_position
	move_and_slide()
	if suelo_y > -1.0 and global_position.y < _altura_suelo() + 0.6:  # (ni en el búnker ni en un techo)
		global_position = MundoVivo.sin_trepar(antes, global_position, MundoVivo.CUESTA_TOPE)
	_pegar_al_suelo(delta)  # siempre pegado al suelo (bajo tierra, al del búnker)
	if Fisica.on("objetos"):
		_empujar_objetos(objetivo)
	_pasar_trabados(objetivo, delta)
	_inclinar_cuerpo(plano, delta)

	if supervivencia:
		if corre and plano.length() > vel_andar():
			supervivencia.gastar_energia(ENERGIA_POR_SEGUNDO * delta * Personajes.rasgo("cansancio") * efecto("cansancio"))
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
	GestosAccion.antes(_rig)
	_animar(delta, plano.length())
	if vicioso:
		vicioso.posar(_rig, delta)
	if tiempo_golpe > 0.0:
		_animar_golpe(delta)
	if gesto_mano > 0.0 or _gesto_k > 0.0:
		_animar_gesto_mano(delta)
	if empuja_a != null or _empuje_k > 0.0:
		_animar_empuje(delta)
	GestosAccion.jugador(self, _rig, delta)
	golpe_arma = move_toward(golpe_arma, 0.0, delta * 5.5)
	if tiempo_disparo > 0.0:
		_animar_disparo(delta)
	if postura_arma.is_valid():
		postura_arma.call(delta)
	# Con el arma en la derecha, alumbra con la izquierda. Para cambiar de mano primero lo guarda.
	var lado := "Izq" if (lleva_pistola or pose_arma != "") and alumbra_celular and not mira_celular else "Der"
	if lado != celular_lado and celular_t <= 0.0:
		celular_lado = lado
		_celular_mano = _celulares[lado]
	celular_t = CelularEnMano.avanzar(celular_t, (mira_celular or alumbra_celular) and not muerto and lado == celular_lado, delta)
	_alumbra_k = move_toward(_alumbra_k, 1.0 if alumbra_celular and not mira_celular else 0.0, delta * 3.0)
	_corre_k = move_toward(_corre_k, 1.0 if modo == "correr" else 0.0, delta * 2.5)
	CelularEnMano.posar(_rig, celular_t, _celular_mano, _alumbra_k, fase_paso, _corre_k * _alumbra_k, celular_lado)
	polvo.emitting = modo == "correr" and en_agua <= 0.0


var trepando: RefCounted = null  # la escalera a la que vas agarrado
var borde_trepado := Vector3.ZERO  # hacia dónde queda la escalera que acabas de dejar arriba (hasta soltar la tecla)
var _cae_vy := 0.0
var _cae_desde := 0.0
var vuelo: Object = null  # la mochila cohete (legendarios/puesto_encima.gd), si la lleva puesta


## Los pies en el suelo. Si el suelo está bastante más abajo (te saliste de un techo), se cae de verdad.
func _pegar_al_suelo(delta: float) -> void:
	var h := _altura_suelo()
	if vuelo != null and vuelo.volar(self, h, delta):
		return
	if suelo_y < -1.0 or MundoVivo.techos == null or (_cae_vy == 0.0 and global_position.y - h < 0.6):
		global_position.y = h
		_cae_vy = 0.0
		return
	if _cae_vy == 0.0:
		_cae_desde = global_position.y
	_cae_vy -= 17.0 * delta
	global_position.y = maxf(h, global_position.y + _cae_vy * delta)
	if global_position.y <= h:
		_cae_vy = 0.0
		MundoVivo.techos.al_caer(self, _cae_desde - h)


## El personaje se gira solo hacia donde camina (no hace falta el ratón).
## Empujando un vehículo: cuerpo echado hacia delante y las dos manos en la chapa.
func _animar_empuje(delta: float) -> void:
	_empuje_k = move_toward(_empuje_k, 1.0 if is_instance_valid(empuja_a) else 0.0, delta * 5.0)
	tronco.rotation.x = lerpf(tronco.rotation.x, -0.6, _empuje_k)
	cabeza.rotation.x = lerpf(cabeza.rotation.x, 0.42, _empuje_k)
	for lado in [[hombro_izq, codo_izq], [hombro_der, codo_der]]:
		lado[0].rotation.x = lerpf(lado[0].rotation.x, 1.45, _empuje_k)
		lado[1].rotation.x = lerpf(lado[1].rotation.x, 0.3, _empuje_k)


func _mirar_hacia(direccion: Vector3, delta: float) -> void:
	if direccion == Vector3.ZERO:
		# Parado: sigue mirando hacia donde iba, o se gira hacia lo que acaba de usar (el perro, una tumba…)
		modelo.rotation.y = lerp_angle(modelo.rotation.y, mirando, 1.0 - exp(-GIRO * delta))
		return
	var angulo := atan2(-direccion.x, -direccion.z)  # el muñeco mira hacia -Z cuando el ángulo es 0
	var giro := GIRO
	if Fisica.on("jugador"):
		# Con peso: corriendo cuesta más cambiar de dirección (el cuerpo lleva inercia)
		giro = lerpf(16.0, 7.5, clampf(Vector2(velocity.x, velocity.z).length() / VELOCIDAD_CORRER, 0.0, 1.0))
	mirando = lerp_angle(mirando, angulo, 1.0 - exp(-giro * delta))
	modelo.rotation.y = mirando


func _empezar_a_rodar(direccion: Vector3) -> void:
	if tiempo_rodando > 0.0 or espera_rodar > 0.0 or en_agua >= Agua.PROFUNDIDAD_SIN_CORRER:
		return
	if supervivencia and supervivencia.energia < ENERGIA_RODAR * Personajes.rasgo("cansancio"):
		return
	if direccion != Vector3.ZERO:
		direccion_rodar = direccion.normalized()
	else:
		direccion_rodar = Vector3(-sin(mirando), 0, -cos(mirando))
	tiempo_rodando = DURACION_RODAR
	_duracion_rodar = DURACION_RODAR
	_vel_rodar = VELOCIDAD_RODAR
	_vueltas_rodar = 1.0
	if supervivencia:
		supervivencia.gastar_energia(ENERGIA_RODAR * Personajes.rasgo("cansancio"))
	modo = "rodar"
	polvo.emitting = true
	modelo.rotation.y = atan2(-direccion_rodar.x, -direccion_rodar.z)
	mirando = modelo.rotation.y


## Tirarse de un vehículo en marcha (subir_bajar.gd): sales despedido y das vueltas por el
## suelo, más largas cuanto más rápido ibas. No gasta energía (no es una voltereta a propósito).
func caer_rodando(direccion: Vector3, rapidez: float) -> void:
	direccion_rodar = Vector3(direccion.x, 0, direccion.z).normalized()
	_duracion_rodar = clampf(0.45 + rapidez * 0.05, 0.5, 0.95)
	_vel_rodar = maxf(rapidez, 4.0)
	_vueltas_rodar = 2.0 if rapidez > 6.0 else 1.0
	tiempo_rodando = _duracion_rodar
	espera_rodar = 0.0
	modo = "rodar"
	polvo.emitting = true
	modelo.position.y = 0.0
	modelo.rotation.y = atan2(-direccion_rodar.x, -direccion_rodar.z)
	mirando = modelo.rotation.y
	puede_moverse = true
	set_physics_process(true)


func _seguir_rodando(delta: float) -> void:
	tiempo_rodando -= delta
	var avance := 1.0 - tiempo_rodando / _duracion_rodar
	velocity = direccion_rodar * _vel_rodar * (1.0 - avance * 0.6)
	move_and_slide()
	_pegar_al_suelo(delta)
	# Voltereta: el muñeco se hace una bola y da una vuelta hacia delante
	_postura_rodar(delta)
	cadera.rotation.x = -TAU * avance * _vueltas_rodar
	cadera.position.y = 0.5 * _alto_cadera / 0.95
	if tiempo_rodando <= 0.0:
		tiempo_rodando = 0.0
		_duracion_rodar = DURACION_RODAR
		_vel_rodar = VELOCIDAD_RODAR
		_vueltas_rodar = 1.0
		espera_rodar = ESPERA_RODAR
		cadera.rotation.x = 0.0
		velocity = direccion_rodar * vel_andar()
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
		supervivencia.gastar_energia(ENERGIA_SALTO * Personajes.rasgo("cansancio"))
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
	if golpe_propio.is_valid() and golpe_propio.call():
		return
	if supervivencia and supervivencia.energia < ENERGIA_GOLPE:
		return
	espera_golpe = ESPERA_GOLPE
	tiempo_golpe = 0.3
	if supervivencia:
		supervivencia.gastar_energia(ENERGIA_GOLPE * Personajes.rasgo("cansancio") * Habilidades.factor("cansancio_golpe"))
	var delante := Vector3(-sin(mirando), 0, -cos(mirando))
	var alcance := (ALCANCE_PALA if lleva_pala else ALCANCE_GOLPE) * Personajes.rasgo("alcance")
	var acertado := false
	for enemigo in preload("res://scripts/3d/animales/blancos.gd").todos(get_tree()):
		var hacia: Vector3 = enemigo.global_position - global_position
		if absf(hacia.y) > 3.0:
			continue  # está en otro piso (el búnker)
		hacia.y = 0
		if hacia.length() > alcance + (enemigo.medidas_cuerpo().z * 0.6 if enemigo.is_in_group("animales") else 0.0):
			continue
		if rad_to_deg(delante.angle_to(hacia.normalized())) > ANGULO_GOLPE / 2.0 and hacia.length() > 0.5:
			continue
		enemigo.recibir_golpe((DANO_PALA if lleva_pala else DANO_GOLPE) * Personajes.rasgo("golpe"), global_position)
		acertado = true
	if Red.activa() and Red.extra.fuego_amigo(global_position, delante, alcance, ANGULO_GOLPE, "pala" if lleva_pala else "", 1):
		acertado = true
	if not acertado and lleva_pala:  # nadie de pie: la pala le da al que está en el suelo
		acertado = preload("res://scripts/3d/caido.gd").golpear_cerca(get_tree(), global_position, delante, alcance, DANO_PALA * Personajes.rasgo("golpe"))
	if acertado:
		golpe_acertado.emit()


func _animar_golpe(delta: float) -> void:
	if pausa_golpe > 0.0:
		pausa_golpe -= delta
	else:
		tiempo_golpe -= delta
	var avance := clampf(1.0 - tiempo_golpe / dura_golpe, 0.0, 1.0)  # 0 → 1
	# El brazo derecho sale disparado hacia delante y vuelve; el tronco gira un poco
	var fuerza := sin(avance * PI)
	hombro_der.rotation.x = lerpf(0.4, 1.65, fuerza)
	codo_der.rotation.x = lerpf(1.2, 0.05, fuerza)
	tronco.rotation.y = -0.45 * fuerza
	hombro_izq.rotation.x = 0.6 * fuerza


## Se agacha (o no) y mueve la mano derecha adelante: acariciar, dar de comer, ordeñar, cavar.
func _animar_gesto_mano(delta: float) -> void:
	gesto_mano = maxf(0.0, gesto_mano - delta)
	if modo != "parado" and modo != "agachado":
		gesto_mano = 0.0
	_gesto_k = move_toward(_gesto_k, 1.0 if gesto_mano > 0.0 else 0.0, delta * 3.5)
	var k := smoothstep(0.0, 1.0, _gesto_k)
	var vaiven := sin(Time.get_ticks_msec() * 0.0075)
	if gesto_abajo:
		cadera.position.y = lerpf(cadera.position.y, 0.56 * _alto_cadera / 0.95, k)
		for lado in [[muslo_izq, rodilla_izq, 1.35, -2.0], [muslo_der, rodilla_der, 0.45, -1.9]]:
			lado[0].rotation.x = lerpf(lado[0].rotation.x, lado[2], k)
			lado[1].rotation.x = lerpf(lado[1].rotation.x, lado[3], k)
	tronco.rotation.x = lerpf(tronco.rotation.x, -0.42 if gesto_abajo else -0.2, k)
	hombro_der.rotation.x = lerpf(hombro_der.rotation.x, 1.15 + vaiven * 0.16, k)
	hombro_der.rotation.z = lerpf(hombro_der.rotation.z, vaiven * 0.1, k)
	codo_der.rotation.x = lerpf(codo_der.rotation.x, 0.4 - vaiven * 0.2, k)
	hombro_izq.rotation.x = lerpf(hombro_izq.rotation.x, 0.7, k)
	codo_izq.rotation.x = lerpf(codo_izq.rotation.x, 0.9, k)
	cabeza.rotation.x = lerpf(cabeza.rotation.x, -0.2, k)


## Cae al suelo al morir.
func morir() -> void:
	muerto = true
	puede_moverse = false
	velocity = Vector3.ZERO
	polvo.emitting = false
	if is_zero_approx(modelo.rotation.x) and is_physics_processing() and GestosAccion.morir(self, modelo, _rig, false, -1.0, _sonar_caida):
		return
	var t := create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(modelo, "rotation:x", PI / 2.0, 0.8)
	t.parallel().tween_property(modelo, "position:y", 0.25, 0.8)
	# El cuerpo se afloja: si no, se quedaba tieso con el paso o el golpe a medias
	var flojo := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for f in [[hombro_izq, Vector3(0.25, 0, -0.55)], [hombro_der, Vector3(-0.15, 0, 0.75)], [codo_izq, Vector3(0.35, 0, 0)],
			[codo_der, Vector3(0.6, 0, 0)], [muslo_izq, Vector3(0.1, 0, -0.12)], [muslo_der, Vector3(-0.05, 0, 0.16)],
			[rodilla_izq, Vector3(-0.3, 0, 0)], [rodilla_der, Vector3(-0.1, 0, 0)], [cabeza, Vector3(0, 0.45, 0)]]:
		if is_instance_valid(f[0]):
			flojo.tween_property(f[0], "rotation", f[1], 0.45)
	flojo.tween_callback(_sonar_caida).set_delay(0.28)  # toca el suelo en el primer rebote


func _sonar_caida() -> void:
	var ef := EfectosFisica.de(self)
	if ef:
		ef.sonar_uno("caida", 2, global_position, 1.0, randf_range(0.85, 0.95))


## Lo que te hacen el frío, el alcohol y los vicios: cada módulo deja sus multiplicadores
## (vel, correr, ruido, cansancio, pulso, manos) con su nombre, y aquí se juntan todos.
var efectos := {}
var vicioso: Vicioso = null  # fumar, beber y la sentadilla (scripts/modulos/vicios.gd)
var pose_izq := ""  # pose de la mano izquierda que piden los vicios ("" = la normal)


func efecto(clave: String) -> float:
	var x := 1.0
	for quien in efectos:
		x *= float(efectos[quien].get(clave, 1.0))
	return x


## Velocidad de andar, correr y agachado (las nuevas, más lentas, o las de antes según "pasos" en F9).
func vel_andar() -> float:
	return (VELOCIDAD_ANDAR_NUEVA if Fisica.on("pasos") else VELOCIDAD_ANDAR) * Personajes.rasgo("velocidad") * efecto("vel") * ritmo_cuerpo


func vel_correr() -> float:
	return (VELOCIDAD_CORRER_NUEVA if Fisica.on("pasos") else VELOCIDAD_CORRER) * Personajes.rasgo("correr") * efecto("correr") * ritmo_cuerpo


func vel_agachado() -> float:
	return (VELOCIDAD_AGACHADO_NUEVA if Fisica.on("pasos") else VELOCIDAD_AGACHADO) * Personajes.rasgo("velocidad") * ritmo_cuerpo


## Cuánto ruido hace: 0 = nada, 1 = andar, 2 = correr.
## (Se calcula una vez por paso: se lo pregunta cada infectado.)
func nivel_ruido() -> float:
	var paso := Engine.get_physics_frames()
	if paso != _ruido_paso:
		_ruido_paso = paso
		_ruido_ahora = _calcular_ruido()
	return _ruido_ahora


var _ruido_paso := -1
var _ruido_ahora := 0.0

func _calcular_ruido() -> float:
	if vehiculo:
		return vehiculo.nivel_ruido()
	if agua_comp:
		return (_ruido_base() + agua_comp.ruido_extra()) * Personajes.rasgo("ruido") * efecto("ruido")
	return _ruido_base() * Personajes.rasgo("ruido") * efecto("ruido")


func _ruido_base() -> float:
	if tiempo_golpe > 0.0:
		return 1.2
	match modo:
		"correr": return 2.0
		"rodar": return 1.5
		"andar", "trepar": return 1.0
		"agachado":
			# Agachado casi no se oye (con "pasos", al ir tan despacio, todavía menos: oyen a medio metro)
			if Vector3(velocity.x, 0, velocity.z).length() <= 0.3:
				return 0.0
			return 0.1 if Fisica.on("pasos") else 0.2
	return 0.0


func _energia() -> float:
	return supervivencia.energia if supervivencia else 100.0


# ---------------------------------------------------------------- animación

## Mueve suavemente una articulación hacia el ángulo que toca.
func _girar(pieza: Node3D, x: float, delta: float, y := 0.0, z := 0.0) -> void:
	var k := 1.0 - exp(-18.0 * delta)
	pieza.rotation = Vector3(lerp_angle(pieza.rotation.x, x, k), lerp_angle(pieza.rotation.y, y, k), lerp_angle(pieza.rotation.z, z, k))


func _animar(delta: float, rapidez: float) -> void:
	if Fisica.on("pasos"):
		_animar_pisando(delta, rapidez)
		return
	var k := 1.0 - exp(-14.0 * delta)
	var agachado := modo == "agachado"
	var corriendo := modo == "correr"
	var amplitud := clampf(rapidez / VELOCIDAD_ANDAR, 0.0, 1.5)
	if modo == "parado":
		amplitud = 0.0
	# Al andar, la fase avanza según lo que se recorre
	fase_paso += rapidez * delta * (2.2 if not corriendo else 1.9)
	_sonar_pasos()
	var s := sin(fase_paso)
	var c := cos(fase_paso)
	var paso := 0.55 if not corriendo else 0.75  # cuánto se abren las piernas
	cadera.position.x = lerpf(cadera.position.x, 0.0, k)  # (la bici la mueve al poner el pie)
	cadera.position.z = lerpf(cadera.position.z, 0.0, k)  # (en la bici va sentado más atrás, en el sillín)

	if agachado:
		# En cuclillas: cadera baja, rodillas dobladas, tronco hacia delante
		var mov := clampf(rapidez / VELOCIDAD_AGACHADO, 0.0, 1.0)
		cadera.position.y = lerpf(cadera.position.y, 0.6 * _alto_cadera / 0.95, k)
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
	cadera.position.y = lerpf(cadera.position.y, _alto_cadera + cos(fase_paso * 2.0) * 0.025 * amplitud, k)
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


## Andar, correr y agacharse con las piernas de scripts/3d/zancada.gd: el pie apoyado se queda
## quieto en el suelo (el ciclo de pasos avanza con los metros recorridos, no con el tiempo).
## Brazos, tronco y cabeza se mueven a juego con las piernas, como antes.
func _animar_pisando(delta: float, rapidez: float) -> void:
	var agachado := modo == "agachado"
	var corriendo := modo == "correr"
	# Cuánto ha avanzado hacia donde mira (de lado o hacia atrás también cuenta)
	var real := get_real_velocity()
	real.y = 0.0
	var delante := -modelo.global_basis.z
	delante.y = 0.0
	delante = delante.normalized()
	var hacia_delante := real.dot(delante)
	var de_lado := absf(real.dot(Vector3(-delante.z, 0, delante.x)))
	var avance := (hacia_delante if absf(hacia_delante) >= de_lado else real.length()) * delta
	var rapidez_real := real.length()
	var forma := modo if modo in ["andar", "correr", "agachado"] else "parado"  # (agachado y quieto: en cuclillas, pies juntos)
	var normal := vel_agachado() if agachado else (vel_correr() if corriendo else vel_andar())
	var s := zancada.animar(delta, avance, rapidez_real, rapidez_real / normal, forma, modelo)
	fase_paso = TAU * zancada.ciclo  # (cámara en primera persona y pasos que suenan)
	_sonar_pasos()
	var amplitud := zancada.amplitud * clampf(rapidez / vel_andar(), 0.0, 1.3)
	var natural := Fisica.on("andar_natural")
	if not natural:
		postura.quitar(_rig)
		cadera.position.x = lerpf(cadera.position.x, 0.0, 1.0 - exp(-14.0 * delta))
	cadera.position.z = lerpf(cadera.position.z, 0.0, 1.0 - exp(-14.0 * delta))
	if agachado:
		var mov := zancada.amplitud
		if natural:
			pecho.rotation.x = lerpf(pecho.rotation.x, 0.0, 1.0 - exp(-14.0 * delta))
		_girar(tronco, -0.5, delta, s * 0.1)
		_girar(hombro_izq, 0.5 - s * 0.3 * mov, delta)
		_girar(hombro_der, 0.5 + s * 0.3 * mov, delta)
		_girar(codo_izq, 0.9, delta)
		_girar(codo_der, 0.9, delta)
		_girar(cabeza, 0.35, delta)  # mira al frente aunque vaya inclinado
		return
	tiempo_respiracion += delta
	pecho.scale = Vector3(1.0, 1.0 + sin(tiempo_respiracion * 2.2) * 0.015 * (1.0 - zancada.amplitud), 1.0)
	if natural:
		postura.calcular(zancada, delta, amplitud, corriendo, modelo.rotation.x)
		postura.poner(_rig, 1.0 - exp(-22.0 * delta))
		return
	# Brazos: al revés que las piernas; al correr los codos van más doblados
	var brazo := (0.4 if not corriendo else 0.75) * minf(amplitud, 1.2)
	_girar(hombro_izq, -s * brazo, delta, 0.0, -0.08)
	_girar(hombro_der, s * brazo, delta, 0.0, 0.08)
	var codo := 0.25 + (0.35 if not corriendo else 1.1) * minf(amplitud, 1.0)
	_girar(codo_izq, codo, delta)
	_girar(codo_der, codo, delta)
	# Tronco: se inclina al correr y gira un poco con cada paso
	_girar(tronco, (-0.05 if not corriendo else -0.22) * minf(amplitud, 1.0), delta, s * 0.12)
	_girar(cabeza, 0.0, delta, -s * 0.08)


## Montado en la bici (lo llama el mundo cada fotograma con la bici en la que va).
## Con "ciclista" apagado (F9) queda la postura de antes: solo pedalean las piernas.
func postura_bici(delta: float, bici: Node) -> void:
	_cuadro_bici = Engine.get_process_frames()
	if not Fisica.on("ciclista"):
		_postura_bici_vieja(delta, bici.fase_pedal)
		return
	var k := 1.0 - exp(-10.0 * delta)
	var fase: float = bici.fase_pedal
	var rapidez := absf(float(bici.velocidad))
	var rel := clampf(rapidez / float(bici.VELOCIDAD_MAX), 0.0, 1.0)
	var pedalea: bool = Input.is_action_pressed("mover_arriba") and rapidez > 0.2 and not bici.freno_forzado
	var frena: bool = bici.freno_forzado or (Input.is_action_pressed("mover_abajo") and rapidez > 0.5)
	var sin_bateria: bool = not bici.tiene_motor() if bici.has_method("tiene_motor") else bici.bateria <= 0.0
	# Esfuerzo: cuánto "empuja" el cuerpo (sin batería pedaleas tú solo y se nota mucho más)
	var esfuerzo_obj := (0.5 if not sin_bateria else 1.0) if pedalea else 0.0
	_bici_esfuerzo = lerpf(_bici_esfuerzo, esfuerzo_obj, 1.0 - exp(-5.0 * delta))
	var e := _bici_esfuerzo
	# Manillar: de -1 a 1 (a mucha velocidad el ángulo es chico, pero los brazos se tienen que notar)
	var max_ang := deg_to_rad(lerpf(30.0, 9.0, rel))
	var man := clampf(float(bici.giro_manillar) / max_ang, -1.0, 1.0)
	var lean: float = bici.rotation.z  # + = la bici se inclina a la izquierda
	var tambaleo: float = bici._tambaleo if "_tambaleo" in bici else 0.0
	var t := Time.get_ticks_msec() * 0.001
	var s := sin(fase)
	var c := cos(fase)

	# Parado: pie izquierdo al suelo, el derecho en el pedal, tronco más derecho
	_bici_parado = lerpf(_bici_parado, 1.0 if rapidez < 0.35 and not pedalea else 0.0, 1.0 - exp(-6.0 * delta))
	var p := _bici_parado

	# Cadera: sube y baja un poco con cada pedalada (dos por vuelta) y se va al lado del pie apoyado
	cadera.position.y = lerpf(cadera.position.y, 1.02 + absf(c) * 0.025 * e - p * 0.04, k)
	cadera.position.x = lerpf(cadera.position.x, -p * 0.05, k)
	cadera.position.z = lerpf(cadera.position.z, SILLIN_ATRAS, k)  # el culo encima del sillín, no del pedalier

	# (Piernas y brazos: al final, pegados a pedales y manillar)

	# Tronco:
	#  - echado hacia el manillar; más cuanto más rápido y cuanto más esfuerzo; atrás al frenar
	#  - se balancea de lado a lado con las pedaladas (hacia la pierna que empuja)
	#  - en las curvas se mete un poco más que la bici (el ciclista lleva el peso hacia dentro)
	#  - gira hacia donde dobla
	var tronco_x := -0.42 - rel * 0.14 - e * 0.1 + (0.16 if frena else 0.0)
	tronco_x = lerpf(tronco_x, -0.22, p)
	var tronco_z := s * 0.07 * e + lean * 0.35 + man * 0.05 + sin(t * 18.0) * 0.1 * tambaleo
	var tronco_y := man * 0.16 - s * 0.05 * e
	_girar(tronco, tronco_x, delta * 0.6, tronco_y, tronco_z)

	# Cabeza: mira hacia donde dobla, y se mantiene más derecha que el cuerpo (los ojos buscan
	# el horizonte): deshace parte de la inclinación de la bici y del balanceo del tronco
	var cabeza_x := 0.3 + rel * 0.08 + e * 0.06 - (0.12 if frena else 0.0)
	cabeza_x = lerpf(cabeza_x, 0.12, p)
	_girar(cabeza, cabeza_x, delta * 0.6, man * 0.35, -lean * 0.55 - tronco_z * 0.7)

	# Brazos siguiendo el manillar: al doblar a la izquierda, el puño izquierdo viene hacia el
	# cuerpo (codo más doblado) y el derecho se va hacia delante (brazo más estirado).
	# Al pedalear fuerte tiran del manillar a tirones; al frenar se estiran (sujetan el cuerpo).
	# Las manos van agarradas a los puños del manillar de verdad (se calcula el ángulo de hombro y codo
	# para llegar justo ahí): siguen al manillar al girar. Codos abiertos hacia fuera: pose de gordito
	# incómodo, no de ciclista. Las piernas, igual: cada pie pegado a su pedal.
	var manillar: Node3D = bici.manillar
	var tiron := Vector3(0, 0, -s * 0.02 * e)  # tirones al pedalear fuerte
	var kb := 1.0 - exp(-25.0 * delta)
	var puno: Vector3 = bici.get("puno_manillar") if bici.get("puno_manillar") != null else PUNO_MANILLAR
	_ik_miembro(hombro_izq, codo_izq, _mano_local(-1.0), manillar.global_transform * (puno * Vector3(-1, 1, 1) + tiron), Vector3(-1.0, -0.35, 0.45), 1.0, kb)
	_ik_miembro(hombro_der, codo_der, _mano_local(1.0), manillar.global_transform * (puno + tiron), Vector3(1.0, -0.35, 0.45), 1.0, kb)
	var bielas: Node3D = bici.bielas
	var pie := Vector3(0, -_pantorrilla, -0.04)
	var pedal: Vector3 = bici.get("pedal_biela") if bici.get("pedal_biela") != null else Vector3(0.16, -0.17, 0)
	var pedal_i: Vector3 = (bielas.get_child(0) as Node3D).global_transform * (pedal * Vector3(-1, 1, 1)) + Vector3.UP * 0.03
	var pedal_d: Vector3 = (bielas.get_child(1) as Node3D).global_transform * pedal + Vector3.UP * 0.03
	# Parado: el pie izquierdo baja al suelo, al lado de la bici
	var suelo_i: Vector3 = bici.global_transform * Vector3(-0.32, 0.03, 0.02)
	var kp := 1.0 - exp(-40.0 * delta)
	_ik_miembro(muslo_izq, rodilla_izq, pie, pedal_i.lerp(suelo_i, p), Vector3(-0.3, 0.25, -1.0), -1.0, kp)
	_ik_miembro(muslo_der, rodilla_der, Vector3(-pie.x, pie.y, pie.z), pedal_d, Vector3(0.3, 0.25, -1.0), -1.0, kp)
	# Respira más fuerte cuando se esfuerza
	pecho.scale = Vector3(1.0, 1.0 + sin(t * (2.2 + e * 2.5)) * (0.012 + e * 0.02), 1.0)


## Dónde están los puños del manillar (coordenadas del manillar de bici_3d.gd, lado derecho).
## Es el de la bici de antes; cada bici dice el suyo en "puno_manillar" (la nueva tiene otro manillar).
const PUNO_MANILLAR := Vector3(0.3, 0.14, 0.06)
## Cuánto más atrás que el pedalier se sienta (el sillín está a 0.22 m detrás).
const SILLIN_ATRAS := 0.14
## Largo de la pantorrilla (rodilla → planta del pie) respecto al muslo.
const PIERNA_BAJA := 0.85


## Punto de la mano en las coordenadas del codo (lado: 1 derecha, -1 izquierda, en espejo).
func _mano_local(lado: float) -> Vector3:
	var m := _mano_der.position if _mano_der else Vector3(0, -0.245, -0.01)
	return Vector3(m.x * lado, m.y, m.z)


## Brazo o pierna de dos piezas que tiene que llegar a un punto (cinemática inversa):
## raiz = hombro o muslo, medio = codo o rodilla, punta = la mano o el pie en coordenadas de "medio".
## polo: hacia dónde apunta el codo/rodilla (coordenadas del padre de la raíz).
## signo: 1 si la articulación del medio se dobla hacia delante (codo), -1 hacia atrás (rodilla).
func _ik_miembro(raiz: Node3D, medio: Node3D, punta: Vector3, objetivo: Vector3, polo: Vector3, signo: float, k: float) -> void:
	var padre := raiz.get_parent() as Node3D
	var obj := padre.global_transform.affine_inverse() * objetivo
	var u := medio.position * raiz.scale
	var f := punta * medio.scale
	var v := obj - raiz.position
	var d := v.length()
	# Cuánto doblar el medio para que la distancia raíz → punta sea justo d (búsqueda por mitades)
	var lo := 0.05
	var hi := 2.6
	var largo := func(a: float) -> float: return (u + Basis(Vector3.RIGHT, signo * a) * f).length()
	var ang := lo
	if d <= largo.call(hi):
		ang = hi
	elif d < largo.call(lo):
		for i in 18:
			ang = (lo + hi) * 0.5
			if largo.call(ang) > d:
				lo = ang
			else:
				hi = ang
	var w: Vector3 = u + Basis(Vector3.RIGHT, signo * ang) * f
	# Giro de la raíz: lleva "w" hacia el objetivo y el codo/rodilla hacia el polo
	var a1 := w.normalized()
	var b1 := (u - a1 * u.dot(a1)).normalized()
	var a2 := v.normalized()
	var b2 := (polo - a2 * polo.dot(a2)).normalized()
	var origen := Basis(a1, b1, a1.cross(b1))
	var destino := Basis(a2, b2, a2.cross(b2))
	var q := (destino * origen.transposed()).get_rotation_quaternion()
	raiz.quaternion = raiz.quaternion.slerp(q, k)
	medio.rotation = Vector3(lerp_angle(medio.rotation.x, signo * ang, k), lerp_angle(medio.rotation.y, 0.0, k), lerp_angle(medio.rotation.z, 0.0, k))


## La postura de antes (interruptor "ciclista" apagado).
func _postura_bici_vieja(delta: float, fase: float) -> void:
	var k := 1.0 - exp(-14.0 * delta)
	cadera.position.y = lerpf(cadera.position.y, 1.02, k)
	cadera.position.x = lerpf(cadera.position.x, 0.0, k)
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
	if not zancada.andando():
		postura.soltar(_rig, 1.0 - exp(-14.0 * delta))  # en bici, rodando, trepando...: el pecho y la cadera, derechos
	var mano_libre := celular_t <= CelularEnMano.BOLSILLO or celular_lado == "Izq"  # con el teléfono en la mano no lleva otra cosa
	if pistola:
		pistola.visible = lleva_pistola and mano_libre and pose_arma == ""
	if pala:
		pala.visible = lleva_pala and mano_libre
	tiempo += delta
	# Parpadeo suave de la linterna
	var energia: float = linterna.get_meta("energia", LUZ_ENERGIA)  # la pone estilo_luces.gd
	linterna.light_energy = energia * (1.0 + sin(tiempo * 7.0) * 0.025 + sin(tiempo * 13.0) * 0.015) * factor_luz
	linterna.visible = factor_luz > 0.01
	relleno.light_energy = relleno.get_meta("energia", 0.7) * factor_luz
	relleno.visible = linterna.visible


# ---------------------------------------------------------------- piezas

func _material(color: Color, rugosidad := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugosidad
	return m


## Pieza visual en la mano derecha: se mueve con el mismo brazo articulado.
func _poner_pistola(enganche: Node3D) -> void:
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
func _poner_pala(enganche: Node3D) -> void:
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
	var patea := golpe_arma * golpe_arma  # sube de golpe y baja despacio
	hombro_der.rotation.x = 1.5 + patea * 0.22
	codo_der.rotation.x = 0.05 + patea * 0.3  # el codo se dobla y se come el golpe
	if celular_lado == "Der" or celular_t <= 0.0:  # (con el celular en la izquierda, ese brazo va a lo suyo)
		hombro_izq.rotation.x = 1.25 + patea * 0.18
		codo_izq.rotation.x = 0.35 + patea * 0.2
	tronco.rotation.y = -0.25 + patea * 0.09


## De dónde sale la bala.
func boca_del_arma() -> Vector3:
	# Donde queda la pistola con el brazo estirado (delante del hombro derecho)
	var delante := Vector3(-sin(mirando), 0, -cos(mirando))
	var derecha := Vector3(-delante.z, 0, delante.x)
	return global_position + delante * 0.95 + derecha * 0.18 + Vector3(0, 1.4, 0)


## Dónde se ve la punta de la pistola con el brazo ya levantado (para el fogonazo). Medido en el muñeco:
## no se lee del hueso porque en el primer fotograma del tiro el brazo todavía cuelga.
func punta_del_arma() -> Vector3:
	if punta_viva.is_valid():
		var punta: Variant = punta_viva.call()
		if punta != null:
			return punta
	var delante := Vector3(-sin(mirando), 0, -cos(mirando))
	var derecha := Vector3(-delante.z, 0, delante.x)
	return global_position + delante * 0.62 + derecha * 0.385 + Vector3(0, 1.67, 0)


## Rehace el muñeco (al prender o apagar el Guido nuevo en el menú F2), mirando hacia el mismo lado.
func rehacer_muneco() -> void:
	var antes := modelo
	var donde := antes.transform
	var se_ve := antes.visible
	remove_child(antes)
	antes.queue_free()
	_construir_muneco()
	modelo.transform = donde
	modelo.visible = se_ve


## Construye y conecta las mismas articulaciones que usan las posturas de movimiento.
func _construir_muneco() -> void:
	modelo = Node3D.new()
	modelo.name = "GuidoCaricatura"
	add_child(modelo)
	# Con el aspecto que eligió quien juega (datos/personaje.gd; si no ha elegido nada, Guido)
	var rig := Personajes.jugador(modelo, Ajustes.personaje, CAPA_PERSONAJE)
	cadera = rig.cadera
	tronco = rig.tronco
	pecho = rig.pecho
	cabeza = rig.cabeza
	muslo_izq = rig.muslo_izq
	muslo_der = rig.muslo_der
	rodilla_izq = rig.rodilla_izq
	rodilla_der = rig.rodilla_der
	hombro_izq = rig.hombro_izq
	hombro_der = rig.hombro_der
	codo_izq = rig.codo_izq
	codo_der = rig.codo_der
	_mano_der = rig.mano_der
	_alto_cadera = rig.get("altura_cadera", 0.95)
	_pantorrilla = rig.get("pantorrilla", rodilla_izq.position.length() * PIERNA_BAJA)
	zancada.medir(rig)
	postura.estilo("Guido")
	_poner_pistola(rig.mano_der)
	_poner_pala(rig.mano_der)
	_rig = rig
	if not rig.has("mano_izq"):   # los armazones solo traen el enganche de la derecha: el espejo, para el celular
		var espejo := Node3D.new()
		espejo.name = "EngancheManoIzq"
		espejo.position = rig.mano_der.position * Vector3(-1, 1, 1)
		espejo.rotation = rig.mano_der.rotation
		rig.codo_izq.add_child(espejo)
		rig["mano_izq"] = espejo
	_celulares = {"Der": CelularEnMano.crear(rig.mano_der, CAPA_PERSONAJE),
			"Izq": CelularEnMano.crear(rig.mano_izq, CAPA_PERSONAJE, "Izq")}
	_celular_mano = _celulares[celular_lado]
	_enganchar_manos_nuevas()


## Manos nuevas (P3-90): la pistola y la pala pasan al punto de agarre de la mano nueva (los dedos las rodean).
func _enganchar_manos_nuevas() -> void:
	var hd := Personajes.con_manos(modelo)
	if hd == null or hd.get("brazo_der") == null:
		return
	var b: Node3D = hd.brazo_der
	pistola.reparent(b.agarre("pistola"), false)
	pistola.transform = Transform3D(Basis(), Vector3(0, 0.035, -0.01))   # la culata (centro en y = -0.035) en la palma
	pala.reparent(b.agarre("pala_t"), false)
	pala.transform = Transform3D(Basis(), Vector3(0, -0.13, 0))   # el mango en T (y = 0.13) en el puño


func _crear_linterna() -> void:
	linterna = OmniLight3D.new()
	linterna.position = Vector3(0, 1.9, 0)
	linterna.omni_range = LUZ_ALCANCE
	linterna.omni_attenuation = 1.2
	linterna.light_color = Color(1.0, 0.82, 0.55)
	linterna.light_energy = LUZ_ENERGIA
	linterna.shadow_enabled = true  # las paredes tapan la luz de verdad
	linterna.shadow_caster_mask = 1 | (1 << 2)  # (capa 3: muebles bajo techo) pero el muñeco (capa 2) no hace sombra con ella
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
	EstiloLuces.halo_jugador(linterna, relleno)


func _crear_polvo() -> void:
	polvo = CPUParticles3D.new()
	polvo.emitting = false
	polvo.amount = 18
	polvo.lifetime = 0.5
	polvo.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2(0.24, 0.24)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Nubecita redonda y difusa: sin esta textura se veían cuadrados blancos duros detrás de los pies
	var difusa := GradientTexture2D.new()
	difusa.width = 32
	difusa.height = 32
	difusa.fill = GradientTexture2D.FILL_RADIAL
	difusa.fill_from = Vector2(0.5, 0.5)
	difusa.fill_to = Vector2(1.0, 0.5)
	var borde := Gradient.new()
	borde.set_color(0, Color(1, 1, 1, 0.7))
	borde.set_color(1, Color(1, 1, 1, 0.0))
	difusa.gradient = borde
	m.albedo_texture = difusa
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


# ---------------------------------------------------------------- física nueva del jugador
## Movimiento con peso: en vez de llegar a la velocidad en línea recta (y casi al instante),
## se acerca con una curva suave ("media vida": cada X segundos recorre la mitad de lo que
## le falta; técnica de Rory Driscoll). Arrancar a correr cuesta un poco más que andar, frenar
## es algo más rápido, y dar la vuelta en seco "planta los pies" (y levanta polvo).
func _mover_con_peso(plano: Vector3, objetivo: Vector3, corre: bool, delta: float) -> Vector3:
	var media_vida := 0.1  # s: arrancar andando
	if objetivo == Vector3.ZERO:
		media_vida = 0.075  # frenar
	elif corre:
		media_vida = 0.16  # coger carrerilla
	var cambio_brusco := plano.length() > 3.0 and objetivo != Vector3.ZERO and plano.normalized().dot(objetivo.normalized()) < -0.2
	if cambio_brusco:
		media_vida = 0.13
		_espera_polvo_giro -= delta
		if _espera_polvo_giro <= 0.0:
			_espera_polvo_giro = 0.35
			var ef := EfectosFisica.de(self)
			if ef:
				ef.polvo(global_position + Vector3(0, 0.05, 0), 0.4)
	var k := 1.0 - exp(-0.693 / media_vida * delta)
	var nuevo := plano.lerp(objetivo, k)
	return nuevo.move_toward(objetivo, 0.4 * delta)  # que acabe de llegar del todo


## El cuerpo se inclina hacia delante al arrancar, hacia atrás al frenar y hacia dentro en las
## curvas (con un muelle, así se pasa un poquito y vuelve).
func _inclinar_cuerpo(plano: Vector3, delta: float) -> void:
	var a := (plano - _plano_antes) / maxf(delta, 0.001)
	_plano_antes = plano
	var obj_x := 0.0
	var obj_z := 0.0
	if Fisica.on("jugador") and modo != "agachado":
		var adelante := Vector3(-sin(mirando), 0, -cos(mirando))
		var izquierda := Vector3(-cos(mirando), 0, sin(mirando))
		obj_x = clampf(-a.dot(adelante) * 0.012, -0.14, 0.12)
		obj_z = clampf(a.dot(izquierda) * 0.008, -0.1, 0.1)
		if modo == "correr":
			obj_x -= 0.05  # corriendo, el cuerpo va algo echado hacia delante
	var k := 140.0
	var c := 2.0 * sqrt(k) * 0.55
	_inclinacion.z += (k * (obj_x - _inclinacion.x) - c * _inclinacion.z) * delta
	_inclinacion.x += _inclinacion.z * delta
	_inclinacion.w += (k * (obj_z - _inclinacion.y) - c * _inclinacion.w) * delta
	_inclinacion.y += _inclinacion.w * delta
	if vehiculo == null:
		modelo.rotation.x = _inclinacion.x
		modelo.rotation.z = _inclinacion.y


## El jugador empuja barriles y neumáticos al andar contra ellos: intenta que el objeto
## vaya a algo menos que su paso (más despacio cuanto más pesa).
func _empujar_objetos(querida: Vector3) -> void:
	for i in get_slide_collision_count():
		var choque := get_slide_collision(i)
		var r := choque.get_collider() as RigidBody3D
		if r == null:
			continue
		var n := choque.get_normal()
		n.y = 0.0
		n = n.normalized()
		var contra := maxf(-querida.dot(n), 0.0)
		if contra < 0.2:
			continue
		r.freeze = false
		r.sleeping = false
		var objetivo := contra * clampf(60.0 / r.mass, 0.3, 0.9)  # un barril de 30 kg: al 90 % de tu paso
		var falta := objetivo - r.linear_velocity.dot(-n)
		if falta > 0.0:
			r.apply_impulse(-n * falta * r.mass * 0.5, choque.get_position() - r.global_position + Vector3.UP * 0.1)


## Una silla o una olla que quedó trabada (contra la pared, otro mueble o el marco de una puerta) cerraba el paso
## para siempre. Si la empujas un rato sin avanzar, pasas por encima; al alejarte vuelve a chocar contigo.
## Interruptor F2 "muebles_pasar".
const TRABA_ESPERA := 0.7
const TRABA_PESO := 40.0  # lo más pesado (barriles llenos, máquinas) sí corta el paso
var _traba_t := 0.0
var _pasando := {}  # cuerpo suelto -> segundos que lleva sin chocar


func _pasar_trabados(querida: Vector3, delta: float) -> void:
	for r in _pasando.keys():
		if not is_instance_valid(r):
			_pasando.erase(r)
			continue
		_pasando[r] += delta
		var lejos: float = Vector2(r.global_position.x - global_position.x, r.global_position.z - global_position.z).length()
		if lejos > 1.3 or absf(r.global_position.y - global_position.y) > 2.0:
			remove_collision_exception_with(r)
			_pasando.erase(r)
	if querida.length() < 0.5 or not Fisica.on("muebles_pasar"):
		_traba_t = 0.0
		return
	# Cuenta lo que avanza hacia donde quiere (deslizarse de lado contra la silla no es avanzar)
	var avance := get_real_velocity().dot(querida.normalized())
	_traba_t = _traba_t + delta if avance < querida.length() * 0.2 else maxf(0.0, _traba_t - delta * 2.0)
	if _traba_t < TRABA_ESPERA:
		return
	for i in get_slide_collision_count():
		var r := get_slide_collision(i).get_collider() as RigidBody3D
		if r != null and r.is_in_group("sueltos_mueble") and r.mass <= TRABA_PESO and not _pasando.has(r):
			add_collision_exception_with(r)
			_pasando[r] = 0.0
			_traba_t = TRABA_ESPERA * 0.5  # (si hay otra detrás, no espera todo de nuevo)


## Pasos que suenan (más fuerte corriendo, casi nada agachado). Va con la fase de las piernas.
func _sonar_pasos() -> void:
	var cuenta := floori(fase_paso / PI)
	if cuenta == _paso_contado:
		return
	_paso_contado = cuenta
	if modo == "parado" or not visible:
		return
	if en_agua > 0.02 and agua_comp:
		agua_comp.paso_en_agua()  # chapoteo en vez de paso
		return
	var ef := EfectosFisica.de(self)
	if ef == null:
		return
	var volumen := 0.2  # pasos sutiles (antes 0.3 / 0.55 / 0.1)
	match modo:
		"correr": volumen = 0.34
		"agachado": volumen = 0.06
	if SonidoVivo.on("pasos_suelo") and SonidoVivo.raiz != null:  # sonido vivo: según el suelo que pisa
		SonidoVivo.paso(global_position, volumen, 1.0 if modo != "correr" else 1.08)
		return
	ef.sonar("paso_%d" % (randi() % 4 + 1), global_position, volumen, 1.0 if modo != "correr" else 1.08)

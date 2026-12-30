extends RefCounted
## CÓMO VUELA EL HELICÓPTERO (30/12/2026). Lo llaman fisica_vehiculo.gd y vehiculo_3d.gd cuando el
## vehículo tiene "vuela": true en datos/vehiculos.gd. Todo lo demás (piezas, nafta, golpes, fuego, baúl,
## guardar, online) es lo mismo de los autos.
##
## La física NO es inventada: es la de "Simplified Flight Simulation Library" para Godot, de fbcosentino
## (MIT, https://github.com/fbcosentino/godot-simplified-flightsim), pasada de RigidBody a nuestro
## CharacterBody3D. Lo que sale de ahí:
##   - Engine: el empuje es  arriba_del_aparato * FUERZA * potencia, y gasta  potencia * gasto * delta.
##   - Drag: el aire frena cada eje del aparato con  roce * (1,225 * v²) / 2 * densidad.
##   - Steering THRUSTED: el timón gira igual parado que en movimiento, y el giro se amortigua.
## Lo nuestro: se endereza solo al soltar y se queda quieto en el aire si no tocas nada (como en GTA), hay
## un techo de altura, y sin motor baja girando (autorrotación).
##
## Teclas, las de GTA V: W sube, S baja, A y D giran la cola; Num 8 y Num 5 (o flechas) inclinan adelante y
## atrás, Num 4 y Num 6 a los lados. Con mando: R2 sube, L2 baja, L1 y R1 giran, stick izquierdo inclina.

const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")

const GRAVEDAD := 9.8
const FUERZA := 19.6  # con media potencia justo se sostiene
const AIRE := 1.225
const ROCE := Vector3(0.05, 0.08, 0.016)  # de costado, de arriba abajo y de frente (la librería usa 1, 2 y 0,02)
const SUBE := 5.5  # m/s
const BAJA := 5.0
const CAE := 7.0  # sin motor
const CABECEO_MAX := 0.36  # radianes
const ALABEO_MAX := 0.34
const GIRO_MAX := 1.35  # radianes por segundo
const TECHO := 30.0  # desde aquí el aire "afina"; a TECHO + 5 ya no sube (las paredes del borde del mundo miden 40)
const ARRANQUE := 4.0  # segundos que tarda el rotor en agarrar vueltas
const VUELTAS := 26.0  # radianes por segundo del rotor, lanzado
const GOLPE_DESDE := 3.6  # m/s: posarse más rápido que esto rompe cosas
const SONIDO := "res://assets/audio/sfx/helicoptero_vuelo.wav"


static func _eje(menos: Key, mas: Key) -> float:
	return float(Input.is_physical_key_pressed(mas)) - float(Input.is_physical_key_pressed(menos))


static func leer_teclas(v: Node3D) -> void:
	v.freno_mano = false
	v.pide_caballito = false
	if Ajustes.usando_mando:
		v.gas = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
		v.giro_pedido = float(Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER)) - float(Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER))
		var palanca := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		palanca = Vector2.ZERO if palanca.length() < 0.2 else palanca
		v.pide_adelante = palanca.y
		v.pide_lado = palanca.x
		if absf(v.gas) < 0.08:
			v.gas = 0.0
		return
	# Las flechas también valen para "mover_*": aquí inclinan, así que no cuentan para subir ni girar
	var flechas := Vector2(_eje(KEY_LEFT, KEY_RIGHT), _eje(KEY_DOWN, KEY_UP))
	v.gas = 0.0 if flechas.y != 0.0 else Input.get_axis("mover_abajo", "mover_arriba")
	v.giro_pedido = 0.0 if flechas.x != 0.0 else Input.get_axis("mover_derecha", "mover_izquierda")
	v.pide_adelante = clampf(flechas.y + Input.get_axis("heli_atras", "heli_adelante"), -1.0, 1.0)
	v.pide_lado = clampf(flechas.x + Input.get_axis("heli_izquierda", "heli_derecha"), -1.0, 1.0)


## Metros que hay hasta lo que tiene debajo (suelo, techo o agua).
static func altura(v: Node3D) -> float:
	return v.global_position.y - _piso(v)


static func _piso(v: Node3D) -> float:
	return MundoVivo.altura(v.global_position)


static func en_el_aire(v: Node3D) -> bool:
	return v.datos.vuela and not v.posado


## Volando, o con las palas todavía dando vueltas: no se puede dormir.
static func despierto(v: Node3D) -> bool:
	return v.datos.vuela and (not v.posado or v.rotor_vel > 0.01)


## Nafta de este paso: en el aire, según la potencia; posado con el motor en marcha, poquito.
static func gasto(v: Node3D, delta: float) -> float:
	var cuanto := 0.15 if v.posado else maxf(v.potencia, 0.3) * 2.0
	return v.energia_max / float(v.datos.autonomia) * cuanto * delta


static func _paso_rotor(v: Node3D, delta: float) -> void:
	if v.motor_andando():
		v.rotor_vel = move_toward(v.rotor_vel, 1.0, delta / ARRANQUE)
	elif not v.posado and not v.explotado:
		v.rotor_vel = move_toward(v.rotor_vel, 0.6, delta / 3.0)  # el aire que entra por abajo lo sigue moviendo
	else:
		v.rotor_vel = move_toward(v.rotor_vel, 0.0, delta / 6.0)


static func mover(v: Node3D, delta: float) -> void:
	_paso_rotor(v, delta)
	var manda: bool = v.conducido and not v.freno_forzado
	var sube: float = v.gas if manda else 0.0
	var con_motor: bool = v.motor_andando()
	var listo: bool = con_motor and v.rotor_vel > 0.85

	if v.posado and not (listo and sube > 0.1):
		_quieto_en_tierra(v, delta)
		return

	# --- Inclinarse y girar (al soltar se endereza solo)
	var firme := 1.0 if con_motor else 0.6
	var cab: float = v.pide_adelante * CABECEO_MAX * firme if manda and not v.posado else 0.0
	var ala: float = v.pide_lado * ALABEO_MAX * firme if manda and not v.posado else 0.0
	v.cabeceo = lerpf(v.cabeceo, cab, 1.0 - exp(-2.6 * delta))
	v.alabeo = lerpf(v.alabeo, ala, 1.0 - exp(-2.8 * delta))
	var timon: float = v.giro_pedido * GIRO_MAX * firme if manda else 0.0
	v.giro_vel = lerpf(v.giro_vel, timon, 1.0 - exp(-3.0 * delta))
	v.rotation.y += v.giro_vel * delta
	v.rotation.x = lerp_angle(v.rotation.x, 0.0, 1.0 - exp(-4.0 * delta))
	v.rotation.z = lerp_angle(v.rotation.z, 0.0, 1.0 - exp(-4.0 * delta))

	# --- Qué velocidad de subida se busca, y la potencia que hace falta
	var alto := altura(v)
	var fino := clampf(1.0 - (v.global_position.y - TECHO) / 5.0, 0.0, 1.0)  # el aire, cada vez más fino
	var busca := sube * (SUBE * fino if sube > 0.0 else BAJA)
	if v.global_position.y > TECHO + 5.0:
		busca = minf(busca, -1.0)
	if not con_motor:
		busca = -CAE + 3.5 * maxf(sube, 0.0) * smoothstep(9.0, 2.0, alto)  # con W cerca del suelo, frena la caída
	elif busca < 0.0:
		busca = maxf(busca, -(1.1 + alto * 0.8))  # cerca del suelo baja despacito: se posa sin romperse
	if v.salud < v.vida_max * 0.2 and con_motor:
		busca = minf(busca, SUBE * 0.35)
	var base := Basis(Vector3.UP, v.rotation.y) * Basis.from_euler(Vector3(-v.cabeceo, 0.0, -v.alabeo))
	var hace_falta: float = (GRAVEDAD + (busca - v.vel.y) * 2.2) / (FUERZA * maxf(base.y.y, 0.5))
	if v.explotado:
		hace_falta = 0.0
	v.potencia = move_toward(v.potencia, clampf(hace_falta, 0.0, 1.0), 2.5 * delta)

	# --- Fuerzas: empuje, peso y roce del aire por eje
	var local: Vector3 = v.vel * base  # la velocidad, vista desde el aparato
	var roce := Vector3.ZERO
	for i in 3:
		roce[i] = -signf(local[i]) * ROCE[i] * AIRE * local[i] * local[i] * 0.5 * (1.0 if i == 1 else 1.6)
	var acel: Vector3 = base.y * FUERZA * v.potencia + Vector3.DOWN * GRAVEDAD + base * roce
	v.vel += acel * delta
	if v.pide_adelante == 0.0 and v.pide_lado == 0.0 or not manda:  # sin tocar nada se va frenando
		var suelta := exp(-0.55 * delta)
		v.vel.x *= suelta
		v.vel.z *= suelta
	var llano := Vector2(v.vel.x, v.vel.z).limit_length(v.VELOCIDAD_MAX)
	v.vel = Vector3(llano.x, clampf(v.vel.y, -16.0, SUBE * 1.2), llano.y)

	# --- Moverse y chocar
	var previa: Vector3 = v.vel
	v.velocity = v.vel
	v.move_and_slide()
	var golpe := 0.0
	var apoyo := false
	for i in v.get_slide_collision_count():
		var ch: KinematicCollision3D = v.get_slide_collision(i)
		if absf(ch.get_normal().y) > 0.6:
			golpe = maxf(golpe, absf(previa.y))
			v.vel.y = 0.0
			apoyo = apoyo or ch.get_normal().y > 0.6
	var piso := _piso(v)
	if v.global_position.y <= piso + 0.02 and v.vel.y <= 0.01:
		golpe = maxf(golpe, -previa.y)
		v.global_position.y = piso
		apoyo = true
	v.posado = apoyo and sube <= 0.1
	if apoyo:
		v.vel.y = maxf(v.vel.y, 0.0)
	if golpe > GOLPE_DESDE:
		_golpe_vertical(v, golpe)
	v.hondo_agua = 0.0  # el agua que haya debajo no moja el motor hasta que se posa
	if not v.celdas_bloqueadas.is_empty():
		v.get_parent().liberar_celdas(v.celdas_bloqueadas)
		v.celdas_bloqueadas = []
	v._choques_nuevos(previa, delta)
	v.velocidad = v.vel.dot(-v.global_transform.basis.z)
	v._animar(delta)
	v._carroceria(delta, v.gas)
	v._sonidos(delta, v.gas)


static func _quieto_en_tierra(v: Node3D, delta: float) -> void:
	v.potencia = move_toward(v.potencia, 0.0, delta)
	v.cabeceo = lerpf(v.cabeceo, 0.0, 1.0 - exp(-5.0 * delta))
	v.alabeo = lerpf(v.alabeo, 0.0, 1.0 - exp(-5.0 * delta))
	v.giro_vel = 0.0
	v.vel.y = 0.0
	v.vel = v.vel.move_toward(Vector3.ZERO, 9.0 * delta)  # los patines rascan el suelo
	if v.vel.length_squared() > 0.0004:
		var previa: Vector3 = v.vel
		v.velocity = v.vel
		v.move_and_slide()
		v._choques_nuevos(previa, delta)
	else:
		v.vel = Vector3.ZERO
	v._agua_debajo(delta)
	var piso := _piso(v)
	if v.global_position.y - piso > 0.35 and not _hay_algo_debajo(v):
		v.posado = false  # se quedó sin apoyo (rompieron el techo, se corrió el camión de abajo…)
	elif v.global_position.y - piso <= 0.35:
		v.global_position.y = lerpf(v.global_position.y, piso, 1.0 - exp(-10.0 * delta))
		MundoVivo.inclinar(v, delta)
	v.velocidad = v.vel.dot(-v.global_transform.basis.z)
	v._animar(delta)
	v._carroceria(delta, 0.0)
	v._sonidos(delta, 0.0)


static func _hay_algo_debajo(v: Node3D) -> bool:
	return v.test_move(v.global_transform, Vector3.DOWN * 0.3)


static func _golpe_vertical(v: Node3D, fuerza: float) -> void:
	var punto: Vector3 = v.global_position - v.global_transform.basis.z * 0.6
	v.recibir_dano((fuerza - 2.6) * 9.0, punto)
	v.romper_por_golpe(fuerza * 1.5, punto)
	var ef: Node = EfectosFisica.de(v)
	if ef:
		v._sacudir(ef, clampf(fuerza * 0.08, 0.1, 0.8))
	if fuerza > 5.0 and v._viaja_alguien_de_aca() and v.mundo:
		v.mundo.herir_en_vehiculo((fuerza - 4.0) * 7.0)


## La copia de otra computadora: la altura ya llegó con la posición; la inclinación se saca de cómo se mueve.
static func copia(v: Node3D, delta: float) -> void:
	v.posado = v.global_position.y - _piso(v) < 0.12 and v.vel.length_squared() < 0.05
	_paso_rotor(v, delta)
	v.potencia = 0.0 if v.posado else 0.5
	var local: Vector3 = v.vel * v.global_transform.basis.orthonormalized()
	var k := 1.0 - exp(-3.0 * delta)
	var tope: float = maxf(v.VELOCIDAD_MAX, 1.0)
	v.cabeceo = lerpf(v.cabeceo, clampf(-local.z / tope, -1.0, 1.0) * CABECEO_MAX * 0.8, k)
	v.alabeo = lerpf(v.alabeo, clampf(local.x / tope, -1.0, 1.0) * ALABEO_MAX * 0.8, k)
	if v.posado:
		MundoVivo.inclinar(v, delta)
	else:
		v.rotation.x = lerp_angle(v.rotation.x, 0.0, k)
		v.rotation.z = lerp_angle(v.rotation.z, 0.0, k)


static func carroceria(v: Node3D) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var tiembla: float = v.rotor_vel * (0.0035 if v.motor_andando() else 0.001) * (1.6 - 0.6 * v.rotor_vel)
	v.cuerpo.rotation = Vector3(-v.cabeceo + sin(t * 41.0) * tiembla, 0.0, -v.alabeo + sin(t * 33.0 + 1.0) * tiembla)
	v.cuerpo.position.y = sin(t * 57.0) * tiembla


static func animar(v: Node3D, delta: float) -> void:
	var paso: float = v.rotor_vel * VUELTAS * delta
	v.giro_rotor = fposmod(v.giro_rotor + paso, TAU)
	v.giro_cola = fposmod(v.giro_cola + paso * 1.7, TAU)
	_poner(v, "rotor", Basis(Vector3.UP, v.giro_rotor))
	_poner(v, "rotor_cola", Basis(Vector3.RIGHT, v.giro_cola))
	_poner(v, "volante", Basis.from_euler(Vector3(-v.pide_adelante * 0.2, 0.0, -v.pide_lado * 0.2)))


static func _poner(v: Node3D, nombre: String, giro: Basis) -> void:
	var p: MeshInstance3D = v.dibujo.pieza(nombre)
	if p:
		var rep: Transform3D = v.dibujo.reposo(nombre)
		p.transform = Transform3D(rep.basis * giro, rep.origin)


## La grabación de verdad (ver CREDITOS.md); si faltara, las tres del motor diésel que ya usan los camiones.
static func crear_sonidos(v: Node3D, canal: StringName) -> bool:
	if not ResourceLoader.exists(SONIDO):
		return false
	v._capas_motor.append(EfectosFisica.crear_bucle_de(v, SONIDO, 140.0, canal))
	return true


static func sonidos(v: Node3D, delta: float) -> void:
	var r: float = v.rotor_vel
	var vol: float = (0.25 + 0.35 * r + 0.2 * v.potencia) * smoothstep(0.02, 0.25, r) * (0.7 if v.desde_dentro else 1.0)
	var tono: float = 0.4 + 0.6 * r + (v.potencia - 0.5) * 0.12  # la librería: 0,2 + potencia * 0,8
	if v._capas_motor.size() == 1:
		EfectosFisica.ajustar_bucle(v._capas_motor[0], vol, tono, delta)
	else:
		for i in v._capas_motor.size():
			EfectosFisica.ajustar_bucle(v._capas_motor[i], vol * [0.75, 0.6, 0.0][i], tono * v.datos.tono, delta)
	var rapidez: float = v.vel.length()
	EfectosFisica.ajustar_bucle(v._snd_viento, clampf((rapidez - 5.0) / 14.0, 0.0, 1.0) * 0.3 if not v.posado else 0.0, 0.8 + rapidez / 40.0, delta)
	EfectosFisica.ajustar_bucle(v._snd_roce, 0.4 if v.posado and rapidez > 0.6 else 0.0, 0.9, delta)

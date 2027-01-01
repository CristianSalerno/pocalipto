extends CharacterBody3D
## INFECTADO: deambula, te persigue si te ve u oye, y te golpea si te alcanza.
##
## Cómo decide qué hacer (estados):
##   - "deambular": pasea despacio hacia puntos al azar cerca de donde apareció.
##   - "investigar": ha oído algo y va a ver qué era.
##   - "perseguir": te ha visto y va a por ti.
##   - "atacar": está pegado a ti y te golpea.
##   - "horda": de noche, va en grupo hacia tu refugio (la casa donde empezaste).
##   - "sospechar": ha visto algo raro; se para y mira hacia allí.
##   - "acechar": ya te ha visto, pero te persiguen demasiados a la vez: te ronda de lejos
##     hasta que haya hueco (ver MAXIMO_PERSIGUIENDO en scripts/3d/sigilo.gd).
##   - "romper": golpea una puerta cerrada, una valla, un muro o una barricada que le corta el paso.
##     Solo lo hace si te persigue o va en horda (paseando no rompe nada).
##     En el barrio lo sabe por su camino; fuera del barrio, porque se choca con ello de frente.
##   - "trepado": va colgado del coche que conduces (interruptor "infectados_trepan"), hasta que se suelta.
##   - "caido": se ha soltado del coche: vuela, rueda por el suelo, se queda tirado un momento y se levanta.
## Te VE si estás delante de él, a la distancia de visión y sin paredes en medio.
## SIGILO (interruptor "sigilo_sospecha", ver scripts/3d/sigilo.gd): no te descubre de golpe. Tiene un
## medidor de SOSPECHA (0 a 100) que se llena mientras te ve, más deprisa cuanto más cerca estés, más
## de frente, más iluminado y menos tapado. A 30 se para a mirar, a 60 se acerca a ver y a 100
## te persigue y GRUÑE: los infectados de alrededor van a mirar, cada uno a su ritmo, y se suman
## si te ven. Si te pierde, busca un rato por donde te vio y se rinde.
## Te OYE según el ruido que hagas: correr se oye de lejos, andar menos y agachado casi nada.
## No lleva ningún signo encima de la cabeza: lo que piensa se nota por la postura y los sonidos.
## No sabe abrir puertas ni saltar vallas: las echa abajo a golpes.
##
## MONSTRUO RADIACTIVO (radiactivo = true): un infectado mutado por la radiación. Más grande,
## con bultos verdes que brillan, aguanta mucho más (260), pega más fuerte (22) y cada golpe te da
## radiación. Estar cerca de él también te la sube (el medidor Geiger chasquea). Va algo más lento.
## Viven en las zonas radiactivas y a veces salen con la lluvia ácida.
##
## ONLINE (scripts/red.gd): en el anfitrión, cada infectado va a por el jugador más cercano
## (el anfitrión o un invitado). En los invitados los infectados son "muñecos" (remoto = true):
## no piensan, solo siguen al infectado de verdad del anfitrión; si les golpeas, se lo dice al anfitrión.

const VELOCIDAD_PASEO := 1.1  # metros por segundo
const VELOCIDAD_INVESTIGAR := 2.0
## Persiguiendo, cada infectado tiene su velocidad (tú: andando 2,5 y corriendo 5). La mayoría son más
## lentos que tú andando; unos pocos te alcanzan si vas andando, pero ninguno si corres.
const VELOCIDADES_PERSEGUIR := [
	[0.60, 1.7, 2.2],  # lentos: parte del total, mínima y máxima
	[0.28, 2.2, 2.7],  # normales
	[0.12, 3.2, 3.7],  # rápidos
]
const VELOCIDAD_RADIACTIVO := 2.2
const VISION_DIA := 11.0  # metros
const VISION_NOCHE := 6.0  # de noche ve menos... salvo que lleves la linterna encendida cerca
const ANGULO_VISION := 120.0  # grados
const OIDO_POR_RUIDO := 5.0  # metros que oye por cada nivel de ruido (correr = 2 → 10 m)
const DISTANCIA_GOLPE := 1.05
const DANO_GOLPE := 12.0
const ESPERA_GOLPE := 1.3  # segundos entre golpes
const OLVIDA_TRAS := 6.0  # segundos sin verte antes de rendirse
const RADIO := 0.3
const DANO_OBRA := 10.0  # lo que quita cada golpe a una puerta o a lo que construyes
const ESPERA_GOLPE_OBRA := 1.2
const RADIO_GRUPO := 1.1  # a menos de esto de otro infectado, se aparta (interruptor "zombis_grupo")
const MIRA_ADELANTE := 1.2  # metros por delante en su camino a los que apunta (interruptor "zombis_andar")

var mundo: Node  # lo pone el mundo (para pedir rutas y saber la hora)
var radiactivo := false  # lo pone el mundo antes de añadirlo (ver arriba)
var velocidad_perseguir := 2.2  # la elige _elegir_velocidad() al aparecer
var dano_golpe := DANO_GOLPE
var presa: Node3D  # el perro que lo distrae (scripts/3d/animales/perro_mascota.gd)
var jugador: Node3D
var salud := 100.0
var estado := "deambular"
var origen := Vector3.ZERO  # donde apareció (pasea cerca)
var objetivo := Vector3.ZERO  # a dónde va ahora
var ruta := PackedVector3Array()
var espera_ruta := 0.0
var espera_golpe := 0.0
var tiempo_sin_ver := 0.0
var pausa := 0.0  # se queda quieto un rato al llegar a un sitio
var fase_paso := 0.0
var cargado_por: Node3D = null  # quien lo lleva al hombro (scripts/modulos/cargar.gd)
var _rig: Dictionary = {}  # articulaciones del muñeco (y medidas de su cuerpo)
var _marcha: MarchaInfectado = null  # cómo renguea, se tuerce y se sacude este infectado ("infectados_podridos")
var _zancada: RefCounted = null  # piernas que pisan sin patinar (scripts/3d/zancada.gd, "pasos" en F9)
var _pos_pasos := Vector3.INF
var mirando := 0.0
var obstaculo: Node3D = null  # lo que está rompiendo
# Sigilo (scripts/3d/sigilo.gd)
const SIGILO := preload("res://scripts/3d/sigilo.gd")
var semilla_ropa := 0  # la que eligió su ropa: de ahí sale quién era y qué lleva encima
const RECAUDADOR := preload("res://scripts/3d/limosna/recaudador.gd")
const ALCANCE_SIGILO := 15.0  # metros a los que te ve si se te ve del todo (visibilidad 1)
var sospecha := 0.0  # 0..100: lo que lleva de descubrirte
var _fuerza_vista := 0.0  # 0..1: lo bien que te ve ahora mismo (0 = nada)
var _espera_sentidos := 0.0  # mira cada poco, no en cada fotograma
var _sin_ver := 0.0  # segundos sin ver nada (para que la sospecha baje)
var _visto_en := Vector3.ZERO  # dónde vio algo por última vez
var buscar_quedan := 0  # al perderte: sitios que mira alrededor antes de rendirse
var _grunido_en := -1.0  # cuenta atrás para reaccionar a un gruñido que oyó
var _grunido_donde := Vector3.ZERO
var _espera_hueco := 0.0  # (acechando) cada cuánto pregunta si ya puede perseguirte
# Andar de infectado (interruptor "zombis_andar")
var rumbo := Vector3.ZERO  # hacia dónde camina de verdad: gira poco a poco hacia donde quiere ir
var ritmo := 1.0  # cada uno anda un poco más rápido o más lento que los demás
var tambaleo := 0.0  # fase de su vaivén de lado a lado
# Online
var remoto := false  # (invitado) muñeco de un infectado del anfitrión
var red_id := 0
var semilla_aspecto := 0  # para que se vea igual en todos los ordenadores
var _dormido := 0.0  # R-07: tiempo acumulado sin pensar (cuando está lejos)
var muriendo := false
const Caido := preload("res://scripts/3d/caido.gd")
var caido: Node3D = null  # su cuerpo al caer (scripts/3d/caido.gd)
var caida_lado := 0.0  # (invitado) hacia dónde cayó en el ordenador del anfitrión
var golpe_desde := Vector3.INF  # de dónde vino el último golpe
var _destino_red := Vector3.INF
var _mirando_red := 0.0
var _espera_objetivo := 0.0
var estado_antes := ""  # lo que hacía antes de ponerse a romper
var encargo: Node = null  # quien manda sobre él un rato (scripts/modulos/limosna.gd: monedas y recaudador)

var modelo: Node3D
var cadera: Node3D
var tronco: Node3D
var cabeza: Node3D
var muslos := []
var rodillas := []
var hombros := []
var codos := []
var forma: CollisionShape3D


func _ready() -> void:
	# En los invitados, los infectados que crea el propio mundo (horda, campo, fábrica...) no existen:
	# solo los que manda el anfitrión.
	if Red.es_cliente() and not Red.creando_zombi:
		queue_free()
		return
	add_to_group("enemigos")
	collision_mask = 1 | 16 | 64  # paredes, cristales (los alféizares rotos los trepa) y la orilla del agua
	origen = global_position
	objetivo = origen
	mirando = randf() * TAU
	velocidad_perseguir = _elegir_velocidad()
	if radiactivo:
		add_to_group("radiactivos")
		salud = 260.0
		velocidad_perseguir = VELOCIDAD_RADIACTIVO
		dano_golpe = 22.0
	velocidad_perseguir = Decreto.apurar(velocidad_perseguir)  # (Turno Estajanovista)
	fase_paso = randf() * TAU
	tambaleo = randf() * TAU
	ritmo = randf_range(0.86, 1.1)
	Red.registrar_zombi(self)
	forma = CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = RADIO
	capsula.height = 1.7
	forma.shape = capsula
	forma.position.y = 0.85
	add_child(forma)
	_construir()
	set_process(false)  # solo hace falta mientras va colgado de un coche


## Estados que mueve scripts/modulos/astucia.gd (interruptor "zombis_astutos").
const ASTUTOS := ["esconderse", "escondido", "falso_muerto", "abrazo", "pierna", "ladron"]
var _gracia := 0.0  # recién perdido: durante unos segundos le cuesta más volver a verte


func _astucia() -> Node:
	return mundo.modulo("astucia") if mundo and mundo.has_method("modulo") else null


## Segundos sin verte hasta que se olvida de ti.
func _olvida() -> float:
	return _astucia().olvida_tras(self, OLVIDA_TRAS) if _astucia() else OLVIDA_TRAS


func _physics_process(delta: float) -> void:
	if jugador == null or mundo == null or cargado_por != null:
		return
	if remoto:
		_seguir_red(delta)
		return
	var fino: bool = Ajustes.con_ahorro("calculo_fino")
	if fino and estado == "deambular" and _duerme(delta):
		cuadro_saltado = Engine.get_process_frames()
		return
	if estado == "trepado":
		_fisica_trepado(delta)
		return
	if estado == "caido":
		_fisica_caido(delta)
		return
	if _empujado > 0.0:
		_fisica_empujado(delta)
		return
	if estado in ASTUTOS:  # escondido, agarrado a ti o huyendo con tu arma
		if _astucia() == null:
			estado = "perseguir"
		elif _astucia().lleva(self, delta):
			return
	if Red.activa():
		_espera_objetivo -= delta
		if _espera_objetivo <= 0.0 or not is_instance_valid(jugador):
			_espera_objetivo = 0.5
			_elegir_objetivo()
		if jugador == null:
			return
	if presa != null and _cazar_presa(delta):
		return
	if _junta_pasos():
		return
	delta *= _pasos_juntos
	# R-07: los que pasean lejos de ti (a más de 45 m) piensan 5 veces por segundo, no 60.
	# (Los de la horda, los que te persiguen o investigan siguen pensando en cada fotograma.)
	if estado == "deambular" and Ajustes.con_ahorro("menos_trabajo") and not Red.activa():
		var lejos := 25.0 if Ajustes.con_flojo("flojo_gente") else 45.0
		if global_position.distance_squared_to(jugador.global_position) > lejos * lejos:
			_dormido += delta
			if _dormido < 0.2:
				cuadro_saltado = Engine.get_process_frames()
				return
			delta = _dormido
		_dormido = 0.0
	espera_golpe = max(0.0, espera_golpe - delta)
	espera_ruta -= delta
	if encargo and encargo.lleva(self, delta):
		return
	if _asustado > 0.0:
		_fisica_asustado(delta)
		return
	var ve := _percibir(delta) if Fisica.on("sigilo_sospecha") else _ve_al_jugador()
	_reaccionar_grunido(delta)
	var distancia := _plano(global_position).distance_to(_plano(jugador.global_position))

	# --- Rompiendo algo: sigue hasta romperlo (salvo que te tenga al alcance)
	if estado == "romper":
		var roto: bool = not is_instance_valid(obstaculo) or obstaculo.get("roto") == true or obstaculo.get("rota") == true \
				or (obstaculo.get("abierta") == true)
		if ve and distancia < DISTANCIA_GOLPE and _mismo_piso() and not _objetivo_muerto():
			estado = "atacar"
		elif roto:
			estado = estado_antes
			obstaculo = null
			_ir_a(jugador.global_position if estado == "perseguir" else objetivo, true)
		else:
			_mirar_hacia(obstaculo.global_position - global_position, delta, 8.0)
			if espera_golpe <= 0.0:
				_golpear_obstaculo()
			_moverse(0.0, delta)
			_animar(delta)
			return

	# --- Decidir el estado
	if ve and not _objetivo_muerto():
		if not estado in ["perseguir", "atacar", "acechar"]:
			_empezar_persecucion()
		elif estado == "acechar":
			_espera_hueco -= delta
			if _espera_hueco <= 0.0:
				_espera_hueco = 0.5
				if SIGILO.de(mundo).pedir_persecucion(self):
					estado = "perseguir"
					_ir_a(jugador.global_position, true)
		if estado != "acechar":
			estado = "atacar" if distancia < DISTANCIA_GOLPE and _mismo_piso() else "perseguir"
		tiempo_sin_ver = 0.0
	elif estado in ["perseguir", "atacar", "acechar"]:
		tiempo_sin_ver += delta
		if estado == "atacar":
			estado = "perseguir"
		if tiempo_sin_ver > _olvida():
			_perder_rastro()
	else:
		_escuchar()

	# --- Si conduces y te tiene a mano, se cuelga del coche
	# (también el que venía a ver qué era ese ruido de motor y se lo encuentra delante)
	if estado in ["perseguir", "atacar", "investigar"] and Fisica.on("infectados_trepan") and _intentar_trepar(delta):
		return

	# --- Actuar
	var velocidad := 0.0
	match estado:
		"deambular":
			velocidad = VELOCIDAD_PASEO
			if _llego():
				pausa -= delta
				velocidad = 0.0
				if pausa <= 0.0:
					pausa = randf_range(1.5, 4.0)
					var al_azar := origen + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
					_ir_a(al_azar, true)
		"investigar":
			velocidad = minf(VELOCIDAD_INVESTIGAR, velocidad_perseguir)
			if _llego() and not Fisica.on("sigilo_sospecha"):
				estado = "deambular"  # como antes: llega y vuelve a pasear
				origen = global_position
				pausa = 2.5
			elif _llego():
				velocidad = 0.0
				pausa -= delta
				_mirar_hacia(Vector3(-sin(mirando + sin(pausa * 2.0) * 0.6), 0, -cos(mirando + sin(pausa * 2.0) * 0.6)), delta, 2.0)
				if pausa <= 0.0:
					if buscar_quedan > 0:
						# Te perdió: mira en otro sitio cerca de donde te vio
						buscar_quedan -= 1
						pausa = randf_range(1.0, 2.2)
						_ir_a(_visto_en + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), true)
					else:
						estado = "deambular"
						origen = global_position
						pausa = 2.5
		"sospechar":
			# Ha visto algo: se queda quieto mirando hacia allí mientras se decide
			velocidad = 0.0
			_mirar_hacia(_visto_en - global_position, delta, 4.0)
			if sospecha < 15.0:
				estado = "deambular"
				pausa = 1.0
		"acechar":
			# Te ronda a unos 5 m hasta que haya hueco para perseguirte
			velocidad = minf(VELOCIDAD_INVESTIGAR, velocidad_perseguir)
			var lejos := _plano(global_position - jugador.global_position)
			if lejos.length() < 0.1:
				lejos = Vector2.RIGHT
			var punto := lejos.normalized().rotated(0.5) * 5.5
			if espera_ruta <= 0.0:
				_ir_a(jugador.global_position + Vector3(punto.x, 0, punto.y), false)
			if lejos.length() < 4.0:
				velocidad = VELOCIDAD_PASEO
			_mirar_hacia(jugador.global_position - global_position, delta, 3.0)
		"horda":
			velocidad = minf(VELOCIDAD_INVESTIGAR, velocidad_perseguir)
			if espera_ruta <= 0.0 and ruta.is_empty() and _plano(global_position).distance_to(_plano(objetivo)) > 2.0:
				_ir_a(objetivo, true)  # vuelve a buscar camino (por si algo le cortó el paso)
			elif _llego():
				# Ya está en el refugio: se queda rondando la puerta
				estado = "deambular"
				origen = objetivo
		"perseguir":
			velocidad = velocidad_perseguir
			var meta := objetivo
			if ve:
				meta = jugador.global_position
			if _astucia():
				velocidad = _astucia().velocidad(self, velocidad)
				if ve:
					meta = _astucia().destino(self)
			if espera_ruta <= 0.0 and tiempo_sin_ver < OLVIDA_TRAS:
				_ir_a(meta, false)
		"atacar":
			velocidad = 0.0
			_mirar_hacia(jugador.global_position - global_position, delta, 10.0)
			if espera_golpe <= 0.0:
				_golpear()

	_buscar_obstaculo()
	_moverse(velocidad, delta)
	_buscar_obstaculo_fuera()
	_trepar(delta)
	if fino and _fuera_de_vista():
		_sin_animar += delta
		if _sin_animar >= 0.1:
			_animar(_sin_animar)
			_sin_animar = 0.0
	elif Ajustes.con_ahorro("guiones_justos") and _salta_animacion(_sin_animar + delta):
		_sin_animar += delta
	else:
		_animar(delta + _sin_animar)
		_sin_animar = 0.0


# ---------------------------------------------------------------- descansar (interruptor "calculo_fino")

const DUERME_A := 150.0  # metros: más lejos, el que solo pasea se queda dormido donde está
var _sueno := false
var _revisar_sueno := 0.0
var _salud_sueno := 0.0


## Paseando lejísimos y sin nada que hacer: ni piensa ni se mueve. Cada medio segundo mira si sigues
## lejos y si tu ruido no le llega. Un golpe, un gruñido, un encargo o que otro le cambie el estado lo
## despiertan en el acto (por eso se miran siempre). En compañía (online) nadie duerme.
func _duerme(delta: float) -> bool:
	if encargo != null or presa != null or _empujado > 0.0 or _grunido_en >= 0.0:
		_sueno = false
		return false
	_revisar_sueno -= delta
	if _revisar_sueno > 0.0:
		return _sueno and salud == _salud_sueno
	_revisar_sueno = randf_range(0.4, 0.6)
	_salud_sueno = salud
	var lejos := global_position.distance_to(jugador.global_position)
	_sueno = lejos > DUERME_A and not Red.activa() and jugador.nivel_ruido() * OIDO_POR_RUIDO < lejos
	return _sueno


var _pasos_juntos := 1.0  # cuántos pasos de física vale este
var _pasos_debe := 0
var _cuadro_movido := -1
var _juntado_en := -1

## (31/12, "paso_por_cuadro") Con el juego lento hay dos o tres pasos de física por fotograma dibujado: el que
## está a más de 12 m y no te pega los da juntos, en uno solo más largo. Con el juego fluido no cambia nada.
func _junta_pasos() -> bool:
	_pasos_juntos = 1.0
	if estado == "atacar" or Red.activa() or not Ajustes.con_ahorro("paso_por_cuadro") \
			or global_position.distance_squared_to(jugador.global_position) < 144.0:
		_pasos_debe = 0
		return false
	var cuadro := Engine.get_process_frames()
	if cuadro == _cuadro_movido:
		_pasos_debe = mini(_pasos_debe + 1, 2)
		return true
	# ("fuera_a_saltos") Fuera de la pantalla y a más de 14 m: un paso largo cada cuatro (15 por segundo). Va igual
	# de rápido y choca igual; cada uno empieza en un turno distinto para que no caigan todos en el mismo fotograma
	if Ajustes.con_ahorro("fuera_a_saltos") and _fuera_de_vista():
		if _pasos_debe < 3 and (Engine.get_physics_frames() + get_instance_id()) % 4 != 0:
			_pasos_debe += 1
			cuadro_saltado = cuadro
			return true
	_cuadro_movido = cuadro
	_pasos_juntos = 1.0 + _pasos_debe
	_pasos_debe = 0
	_juntado_en = Engine.get_physics_frames()
	return false


## Los que vale el paso de ahora mismo (1 si este paso no pidió juntarlos: compañeros, encargos...).
func _pasos_de_ahora() -> float:
	return _pasos_juntos if _juntado_en == Engine.get_physics_frames() else 1.0


var _sin_animar := 0.0  # segundos que lleva sin mover el muñeco

## (29/12, "guiones_justos") Mueve el muñeco como mucho una vez por fotograma dibujado (con el juego lento
## hay varios pasos de física en cada uno) y menos veces cuanto más lejos. El tiempo saltado se junta.
var cuadro_saltado := -1  # fotograma en el que no se movió (personaje_barato.gd no copia la postura)
var _cuadro_animado := -1

func _salta_animacion(junto: float) -> bool:
	var cuadro := Engine.get_process_frames()
	if _cuadro_animado == cuadro:
		return true
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var d := cam.global_position.distance_to(global_position)
		var cada := 0.0
		if Ajustes.muy_baja:
			cada = 0.12 if d > 45.0 else (0.08 if d > 28.0 else (0.045 if d > 16.0 else 0.0))
		else:
			cada = 0.05 if d > 55.0 else (0.03 if d > 32.0 else 0.0)
		if junto < cada:
			cuadro_saltado = cuadro
			return true
	_cuadro_animado = cuadro
	cuadro_saltado = -1
	return false

var _fuera := false
var _revisar_vista := 0

## ¿No se le ve? (la cámara no lo enfoca y no está pegado a ti). Entonces mueve las piernas 10 veces
## por segundo en vez de 60. Se mira 3 m hacia ti para que ya vaya fino antes de asomar por el borde.
func _fuera_de_vista() -> bool:
	_revisar_vista -= 1
	if _revisar_vista > 0:
		return _fuera
	_revisar_vista = 3
	var hacia := jugador.global_position - global_position
	var d := hacia.length()
	if d < 14.0:
		_fuera = false
		return false
	var cam := get_viewport().get_camera_3d()
	var p := global_position + Vector3.UP
	_fuera = cam != null and not cam.is_position_in_frustum(p) and not cam.is_position_in_frustum(p + hacia / d * 3.0)
	return _fuera


# ---------------------------------------------------------------- online

## (anfitrión) Va a por el jugador vivo más cercano (el anfitrión o un invitado).
func _elegir_objetivo() -> void:
	var mejor: Node3D = null
	var dist := INF
	for j in Red.objetivos():
		var d := global_position.distance_squared_to(j.global_position)
		if d < dist:
			dist = d
			mejor = j
	jugador = mejor if mejor else mundo.jugador


func _objetivo_muerto() -> bool:
	if jugador != mundo.jugador:
		return jugador.get("muerto") == true
	return mundo.supervivencia.esta_muerto


## (invitado) Lo que manda el anfitrión: dónde está, hacia dónde mira y qué hace.
func objetivo_red(pos: Vector3, mira: float, p_estado: String) -> void:
	_destino_red = pos
	_mirando_red = mira
	estado = p_estado


func _seguir_red(delta: float) -> void:
	if _destino_red == Vector3.INF:
		return
	if _coche_soltado != null:
		_excepcion_t -= delta
		if _excepcion_t <= 0.0 or not _bajo_coche():
			_quitar_excepcion_coche()
	if _pred_t > 0.0:
		_seguir_golpe(delta)
		return
	var antes := global_position
	if global_position.distance_to(_destino_red) > 5.0:
		global_position = _destino_red
	else:
		global_position = global_position.lerp(_destino_red, 1.0 - exp(-12.0 * delta))
	velocity = (global_position - antes) / maxf(delta, 0.001)
	mirando = lerp_angle(mirando, _mirando_red, 1.0 - exp(-12.0 * delta))
	if heridas and heridas.cae_de_bala and (estado == "caido" or not heridas.en_el_suelo()):
		_estado_visto = "caido"
		_rodando = true
		_levanta_t = 0.0
		heridas.posar_caida(delta)
		return
	if estado == "caido" and Fisica.on("atropellos"):
		if not _rodando:
			_empezar_a_rodar(velocity)
			var ef := EfectosFisica.de(self)
			if ef and _estado_visto != "trepado":  # lo ha tirado otro: aquí también se oye
				ef.atropello("auto", "medio", 6.0, global_position + Vector3.UP * 0.8, velocity)
		_estado_visto = estado
		_pose_rodar(delta, _plano(velocity).length())
		return
	_estado_visto = estado
	if _rodando:
		# Se pone de pie poco a poco
		_levanta_t += delta
		var de_pie := Transform3D(Basis(Vector3.UP, mirando) * Basis.from_scale(_escala), Vector3.ZERO)
		if GestosAccion.levantarse(modelo, _rig, mirando, _levanta_t, 0.8, delta):
			if _levanta_t < 0.8:
				return
		if _levanta_t < 0.8:
			modelo.transform = modelo.transform.interpolate_with(de_pie, 1.0 - exp(-6.0 * delta))
			return
		modelo.transform = de_pie
		_rodando = false
		if heridas:
			heridas.cae_de_bala = false
		_pos_pasos = Vector3.INF
	modelo.rotation.y = mirando
	_animar(delta)


# ---------------------------------------------------------------- sentidos

func _plano(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## ¿Ve al jugador? (delante, cerca y sin nada en medio)
func _ve_al_jugador() -> bool:
	if absf(jugador.global_position.y - global_position.y) > 3.0:
		return false  # está en el búnker (o tú arriba y él abajo)
	var hacia := jugador.global_position - global_position
	var distancia := _plano(hacia).length()
	var dia: float = mundo.reloj.luz_del_dia()
	var alcance := lerpf(VISION_NOCHE, VISION_DIA, dia)
	# De noche la linterna te delata: se te ve más
	if dia < 0.5 and jugador.factor_luz > 0.5:
		alcance = maxf(alcance, 8.0)
	# De noche, en una habitación con la luz encendida, se te ve desde lejos (por las ventanas)
	if mundo.get("jugador_iluminado"):
		alcance = maxf(alcance, VISION_DIA * 0.85)
	if jugador.modo == "agachado":
		alcance *= 0.6
	if distancia > alcance:
		return false
	if distancia > 1.6:  # muy cerca te nota aunque esté de espaldas
		var delante := Vector3(-sin(mirando), 0, -cos(mirando))
		var angulo := rad_to_deg(delante.angle_to(Vector3(hacia.x, 0, hacia.z).normalized()))
		if angulo > ANGULO_VISION / 2.0:
			return false
	# ¿Hay una pared o una puerta cerrada en medio?
	var rayo := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.5, 0), jugador.global_position + Vector3(0, 1.2, 0))
	rayo.exclude = _no_tapan()
	rayo.collision_mask = 1  # a través del cristal de una ventana sí te ve
	return get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()


## SIGILO: mira (cada 0,15 s) cuánto te ve y llena o vacía el medidor de sospecha.
## Devuelve true cuando ya te ha descubierto (o, si ya te perseguía, mientras te sigue viendo).
func _percibir(delta: float) -> bool:
	_espera_sentidos -= delta
	if _espera_sentidos <= 0.0:
		_espera_sentidos = 0.15
		_fuerza_vista = _fuerza_de_vista()
		if _fuerza_vista > 0.0:
			_visto_en = jugador.global_position
	if estado in ["perseguir", "atacar", "acechar"]:
		return _fuerza_vista > 0.06  # ya te tiene fichado: te sigue mientras quede algo de ti a la vista
	_gracia = maxf(0.0, _gracia - delta)
	if _fuerza_vista > 0.0:
		sospecha = minf(100.0, sospecha + _fuerza_vista * (110.0 if _gracia <= 0.0 else 40.0) * delta)
		_sin_ver = 0.0
	else:
		_sin_ver += delta
		if _sin_ver > 1.5:
			sospecha = maxf(0.0, sospecha - 14.0 * delta)
	if sospecha >= 100.0:
		return true
	if _fuerza_vista > 0.0 and estado in ["deambular", "sospechar", "investigar"]:
		if sospecha > 60.0:
			if estado != "investigar" or espera_ruta <= 0.0:
				estado = "investigar"
				buscar_quedan = 0
				_ir_a(_visto_en, false)
		elif sospecha > 30.0 and estado == "deambular":
			estado = "sospechar"
	return false


## Lo bien que te ve ahora: 0 = nada; 1 = de frente, cerca, iluminado y sin nada en medio.
func _fuerza_de_vista() -> float:
	if _objetivo_muerto() or absf(jugador.global_position.y - global_position.y) > 3.0:
		return 0.0
	var hacia := jugador.global_position - global_position
	var distancia := _plano(hacia).length()
	var sigilo: Node = SIGILO.de(mundo)
	var alcance: float = (ALCANCE_SIGILO if Fisica.on("sigilo_luz") else _alcance_viejo()) * sigilo.visibilidad_de(jugador)
	alcance = maxf(alcance, 1.3)
	# En un vehículo: de noche las luces se ven desde lejos, pero de cerca y de frente deslumbran
	var coche = jugador.get("vehiculo")
	var ciego := false
	if coche != null and is_instance_valid(coche) and coche.has_method("deslumbra") and coche.luces_on:
		if mundo.reloj.luz_del_dia() < 0.5:
			alcance = maxf(alcance, ALCANCE_LUCES)
		ciego = coche.deslumbra(global_position)
	if distancia > alcance:
		return 0.0
	var de_reojo := 1.0
	if distancia > 1.6:  # muy cerca te nota aunque esté de espaldas
		var delante := Vector3(-sin(mirando), 0, -cos(mirando))
		var angulo := rad_to_deg(delante.angle_to(Vector3(hacia.x, 0, hacia.z).normalized()))
		if angulo > 100.0:
			return 0.0
		if angulo > ANGULO_VISION / 2.0:
			de_reojo = 0.35  # por el rabillo del ojo: tarda más en darse cuenta
	var a_la_vista := _parte_visible()
	if a_la_vista <= 0.0:
		return 0.0
	var fuerza := (0.2 + 0.8 * (1.0 - distancia / alcance)) * de_reojo * a_la_vista
	if distancia < 1.6:
		fuerza = maxf(fuerza, 0.7 * a_la_vista)
	return fuerza * (0.35 if ciego else 1.0)


## El alcance de la vista de antes (sin el interruptor "sigilo_luz"): de día 11 m, de noche 6.
func _alcance_viejo() -> float:
	var dia: float = mundo.reloj.luz_del_dia()
	var alcance := lerpf(VISION_NOCHE, VISION_DIA, dia)
	if dia < 0.5 and jugador.get("factor_luz") != null and jugador.factor_luz > 0.5:
		alcance = maxf(alcance, 8.0)
	if mundo.get("jugador_iluminado"):
		alcance = maxf(alcance, VISION_DIA * 0.85)
	return alcance


## Cuánto de tu cuerpo ve (0 a 1). Con el interruptor "sigilo_cobertura" tira tres rayos (cabeza,
## pecho y piernas): detrás de un muro bajo o de un coche, agachado, no te ve; de pie, solo la cabeza.
func _parte_visible() -> float:
	var alturas := [1.2]
	if Fisica.on("sigilo_cobertura"):
		alturas = [0.95, 0.6, 0.25] if jugador.get("modo") == "agachado" else [1.6, 1.15, 0.35]
	var espacio := get_world_3d().direct_space_state
	var ojos := global_position + Vector3(0, 1.5, 0)
	var vistos := 0.0
	for h in alturas:
		var rayo := PhysicsRayQueryParameters3D.create(ojos, jugador.global_position + Vector3(0, h, 0))
		rayo.exclude = _no_tapan()
		rayo.collision_mask = 1  # a través del cristal de una ventana sí te ve
		var choque := espacio.intersect_ray(rayo)
		if choque.is_empty():
			vistos += 1.0
		elif choque.collider is Node and (choque.collider as Node).is_in_group("enemigos"):
			vistos += 0.6  # otro infectado en medio tapa un poco
	return vistos / alturas.size()


## Te acaba de descubrir: gruñe para avisar a los de alrededor y va a por ti
## (o te acecha de lejos si ya te persiguen demasiados).
func _empezar_persecucion() -> void:
	sospecha = 100.0
	var sigilo: Node = SIGILO.de(mundo)
	sigilo.grunir(self, jugador.global_position)
	if sigilo.pedir_persecucion(self):
		estado = "perseguir"
		_ir_a(jugador.global_position, true)
	else:
		estado = "acechar"
		_espera_hueco = 0.5


## Te ha perdido de vista hace rato: va a donde te vio por última vez y busca un poco.
func _perder_rastro() -> void:
	estado = "investigar"  # va al último sitio donde te vio
	SIGILO.de(mundo).dejar_persecucion(self)
	if Fisica.on("sigilo_sospecha"):
		sospecha = 55.0  # sigue con la mosca detrás de la oreja: si te vuelve a ver, te descubre antes
		buscar_quedan = 3 if Fisica.on("sigilo_cadena") else 0
		pausa = 1.5
		if Fisica.on("zombis_astutos") and Fisica.on("astucia_perder"):
			sospecha = 20.0
			buscar_quedan = mini(buscar_quedan, 2)
			_gracia = 8.0
	if not ruta.is_empty():
		# Su camino era de los que rompen puertas, y buscando ya no rompe nada: sin otro camino se quedaba
		# empujando una puerta cerrada para siempre. Si no hay por dónde, busca desde donde está.
		_ir_a(objetivo, true)


## Otro infectado ha gruñido cerca ("¡lo vi!"): tras un momento, va a mirar allí.
func oir_grunido(donde: Vector3, retraso: float) -> void:
	if _grunido_en < 0.0:
		_grunido_en = retraso
		_grunido_donde = donde


func _reaccionar_grunido(delta: float) -> void:
	if _grunido_en < 0.0:
		return
	_grunido_en -= delta
	if _grunido_en >= 0.0:
		return
	_grunido_en = -1.0
	if estado in ["deambular", "sospechar", "investigar"]:
		estado = "investigar"
		sospecha = maxf(sospecha, 45.0)
		_visto_en = _grunido_donde
		buscar_quedan = maxi(1, _por_tiro)
		pausa = 1.0
		if _por_tiro > 0:  # el tiro ya trae su error (cuanto más lejos lo oye, peor lo ubica)
			_por_tiro = 0
			_ir_a(_grunido_donde, true)
			return
		_ir_a(_grunido_donde + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), true)


func _elegir_velocidad() -> float:
	var suerte := randf()
	for clase in VELOCIDADES_PERSEGUIR:
		suerte -= clase[0]
		if suerte < 0.0:
			return randf_range(clase[1], clase[2])
	return 2.2


## Si el jugador hace ruido cerca, va a ver qué ha sido.
## La horda: ir hacia el refugio del jugador.
func ir_al_refugio(refugio: Vector3) -> void:
	estado = "horda"
	_ir_a(refugio, true)


func _escuchar() -> void:
	var ruido: float = jugador.nivel_ruido()
	if absf(jugador.global_position.y - global_position.y) > 3.0:
		ruido *= 0.25  # bajo tierra casi no se te oye
	if ruido <= 0.0:
		return
	var distancia := _plano(global_position).distance_to(_plano(jugador.global_position))
	# Con lluvia oye menos (el ruido de la lluvia te tapa)
	var lluvia: float = mundo.clima.valor("lluvia") if mundo.get("clima") else 0.0
	if distancia < ruido * OIDO_POR_RUIDO * (1.0 - 0.35 * lluvia):
		if estado != "investigar" or espera_ruta <= 0.0:
			estado = "investigar"
			sospecha = maxf(sospecha, 35.0)
			_visto_en = jugador.global_position
			_ir_a(jugador.global_position, false)


# ---------------------------------------------------------------- moverse

func _ir_a(destino: Vector3, ya := false) -> void:
	var fino: bool = Ajustes.con_ahorro("calculo_fino")
	if fino and not ya and _espera_turno():
		espera_ruta = 0.05  # sigue por el camino que llevaba y vuelve a pedir enseguida
		return
	objetivo = destino
	# Si te persigue o va en horda, su camino puede pasar rompiendo puertas y construcciones
	var t0 := Time.get_ticks_usec() if fino else 0
	var romper: bool = estado in ["perseguir", "atacar", "horda"]
	var pesos := _encarecer_malas(romper)
	if not _malas_casa.is_empty() and Time.get_ticks_msec() > _malas_casa_en:
		_malas_casa.clear()
	RutasCasa.evitar = _malas_casa
	ruta = mundo.ruta(global_position, destino, romper)
	if ruta.is_empty():
		var cerca := _casilla_libre_junto(destino, romper)
		if cerca != Vector3.INF:
			ruta = mundo.ruta(global_position, cerca, romper)
	for c: Vector2i in pesos:
		(mundo.rejilla_romper if romper else mundo.rejilla).set_point_weight_scale(c, pesos[c])
	RutasCasa.evitar = _sin_malas
	espera_ruta = 0.5 if not ya else 1.0
	if fino:
		_us_caminos += Time.get_ticks_usec() - t0
		_estado_ruta = estado
		_aplazos = 0


## Sin camino al punto exacto (el jugador pegado a un mueble, subido a algo o justo fuera de la rejilla):
## la casilla libre de al lado que le queda más a mano. Antes iba en línea recta y se clavaba en la primera pared.
func _casilla_libre_junto(destino: Vector3, romper: bool) -> Vector3:
	var r: AStarGrid2D = mundo.rejilla_romper if romper else mundo.rejilla
	var yo := Vector2i(floori(global_position.x), floori(global_position.z))
	var b := Vector2i(floori(destino.x), floori(destino.z))
	if not r.is_in_boundsv(yo) or yo == b:
		return Vector3.INF
	if r.is_in_boundsv(b) and not r.is_point_solid(b):
		return Vector3.INF  # la casilla está libre: no es por eso
	var c: Vector2i = mundo.casilla_libre(r, destino, 2)
	return Vector3(c.x + 0.5, 0, c.y + 0.5) if c != Vector2i.MAX else Vector3.INF


# ---- Atascos: la rejilla de caminos no sabe de muebles tirados en la calle, bicis ni autos. Si lleva un rato
# empujando uno, apunta esa casilla como mala y busca otro camino (rodea) durante un rato.
const ATASCO_CADA := 1.2
const MALAS_DURAN := 15.0
var _malas := {}  # casillas por las que no pudo pasar
var _malas_quedan := 0.0
var _atasco_t := 0.0
var _atasco_desde := Vector3.INF


## Sube lo que cuesta pasar por sus casillas malas. Devuelve los pesos de antes, para dejarlos como estaban.
func _encarecer_malas(romper: bool) -> Dictionary:
	var antes := {}
	var r: AStarGrid2D = mundo.rejilla_romper if romper else mundo.rejilla
	for c: Vector2i in _malas:
		if r.is_in_boundsv(c):
			antes[c] = r.get_point_weight_scale(c)
			r.set_point_weight_scale(c, antes[c] + 40.0)
	return antes


func _mirar_atasco(velocidad: float, delta: float) -> void:
	if not _malas.is_empty():
		_malas_quedan -= delta
		if _malas_quedan <= 0.0:
			_malas.clear()
	if velocidad <= 0.0 or ruta.size() < 2:
		_atasco_t = 0.0
		_atasco_desde = global_position
		return
	_atasco_t += delta
	if _atasco_t < ATASCO_CADA:
		return
	_atasco_t = 0.0
	var parado := _plano(global_position).distance_to(_plano(_atasco_desde)) < 0.3
	_atasco_desde = global_position
	if not parado:
		return
	for i in get_slide_collision_count():
		var cosa := get_slide_collision(i).get_collider() as Node
		if cosa == null or cosa.is_in_group("enemigos") or cosa.is_in_group("jugador") or absf(get_slide_collision(i).get_normal().y) > 0.7:
			continue  # el suelo, tú u otro que va delante no cuentan
		if _malas.size() >= 12:
			_malas.clear()
		_malas[Vector2i(floori(ruta[0].x), floori(ruta[0].z))] = true
		_malas_quedan = MALAS_DURAN
		_ir_a(objetivo, true)
		return


const TOPE_CAMINOS := 1000  # microsegundos por paso de física para volver a buscar caminos (entre todos)
static var _us_caminos := 0
static var _paso_caminos := -1
var _aplazos := 0
var _estado_ruta := ""  # qué hacía cuando buscó su camino

## Turnos: si en este paso ya se gastó el tiempo de buscar caminos, el que solo quiere REFRESCAR el suyo
## espera un poco (0,3 s como mucho). Los de cerca tienen el doble de margen. El que no tiene camino o
## acaba de cambiar de idea lo busca siempre.
func _espera_turno() -> bool:
	var paso := Engine.get_physics_frames()
	if paso != _paso_caminos:
		_paso_caminos = paso
		_us_caminos = 0
	if _us_caminos < TOPE_CAMINOS or ruta.is_empty() or estado != _estado_ruta or _aplazos >= 6:
		return false
	if _us_caminos < TOPE_CAMINOS * 2 and global_position.distance_squared_to(jugador.global_position) < 100.0:
		return false
	_aplazos += 1
	return true


func _llego() -> bool:
	if not ruta.is_empty():
		return false
	# Fuera del barrio no hay rejilla de caminos: va en línea recta hasta el objetivo
	var casilla := Vector2i(floori(global_position.x), floori(global_position.z))
	if not mundo.rejilla.is_in_boundsv(casilla):
		return _plano(global_position).distance_to(_plano(objetivo)) < 1.0
	return true


var _hoyo := [1.0, 0.0]  # si se cayó en una piscina: [cuánto lo frena, a qué altura pisa]


func _moverse(velocidad: float, delta: float) -> void:
	if mundo.modulo("hogar") and mundo.modulo("hogar").piscinas:
		_hoyo = mundo.modulo("hogar").piscinas.pisar(self, delta)
		velocidad *= _hoyo[0]
	if heridas:
		velocidad *= heridas.paso()
	var andar := Fisica.on("zombis_andar")
	var direccion := Vector3.ZERO
	# Va tachando los puntos del camino por los que ya pasó (andando natural, un poco antes)
	_justo = maxf(0.0, _justo - delta)
	var rodea := not _malas.is_empty() or _justo > 0.0  # rodeando algo pisa el camino exacto, sin recortar esquinas
	var ya_paso := 0.6 if andar and not rodea else 0.35
	while not ruta.is_empty() and _plano(global_position).distance_to(_plano(ruta[0])) < ya_paso:
		ruta.remove_at(0)
	if velocidad > 0.0:
		# Antes: iba derecho al siguiente punto (giros en ángulo recto, como un robot).
		# Ahora: apunta a un punto algo más adelante en el camino, así las esquinas salen en curva.
		var siguiente := _punto_adelante() if andar and not rodea else (ruta[0] if not ruta.is_empty() else objetivo)
		var hacia := siguiente - global_position
		hacia.y = 0
		if hacia.length() > 0.2:
			direccion = hacia.normalized()
			if _rodeo > 0.0:
				direccion = _rodear(delta)
	if andar and direccion != Vector3.ZERO:
		direccion = _andar_natural(direccion, velocidad, delta)
		velocidad *= ritmo * (0.86 + 0.24 * absf(sin(fase_paso)))  # un tirón a cada paso
	var deseada := direccion * velocidad
	if Fisica.on("zombis_grupo"):
		deseada += _apartarse()
	velocity = velocity.move_toward(Vector3(deseada.x, 0, deseada.z), 12.0 * delta)
	if _descansa_quieto(delta):
		return
	var antes := _plano(global_position)
	var pasos := _pasos_de_ahora()
	velocity *= pasos  # (move_and_slide avanza siempre un paso de los normales)
	move_and_slide()
	velocity /= pasos
	_mirar_atasco(velocidad, delta)
	global_position.y = _a_suelo(delta)
	if direccion != Vector3.ZERO:
		_mirar_hacia(direccion, delta, 6.0)
		_mirar_si_avanza(antes, velocidad, delta)


var _sin_avanzar := 0.0
var _rodeo := 0.0
var _rodeo_lado := 1.0

## Quiere andar y casi no se mueve: está trabado contra un mueble, una valla o una esquina.
func _mirar_si_avanza(antes: Vector2, velocidad: float, delta: float) -> void:
	if velocidad < 0.3 or not Fisica.on("zombis_rodean"):
		return
	if _plano(global_position).distance_to(antes) < velocidad * delta * 0.25:
		_sin_avanzar += delta
	else:
		_sin_avanzar = maxf(_sin_avanzar - delta, 0.0)
	if _sin_avanzar > 0.8 and _plano(global_position).distance_to(_plano(objetivo)) > 1.2:
		_sin_avanzar = 0.0
		_rodeo = 0.7
		_rodeo_lado = -_rodeo_lado  # si por un lado no salió, prueba por el otro
		_destrabarse()


const RutasCasa = preload("res://scripts/3d/casas/rutas_casa.gd")
const JUSTO := 5.0  # segundos pisando el camino exacto después de trabarse (cortar la esquina es lo que lo clavó)
const MUEBLE_LIVIANO := 40.0
var _justo := 0.0
var _malas_casa: Array[Vector3] = []  # dónde se trabó dentro o al lado de una casa (la rejilla del barrio no lo sabe)
var _malas_casa_en := 0
static var _sin_malas: Array[Vector3] = []

## Trabado de verdad: patea la silla que lo frena (y pasa por encima); si es algo fijo, busca otro camino.
func _destrabarse() -> void:
	_justo = JUSTO
	var pateo := false
	for i in get_slide_collision_count():
		var r := get_slide_collision(i).get_collider() as RigidBody3D
		if r == null or not r.is_in_group("sueltos_mueble") or r.mass > MUEBLE_LIVIANO:
			continue
		pateo = true
		var hacia := r.global_position - global_position
		hacia.y = 0.0
		r.empujar(hacia.normalized() * 1.6 + Vector3.UP * 0.4)
		add_collision_exception_with(r)
		get_tree().create_timer(2.5).timeout.connect(_volver_a_chocar.bind(r.get_instance_id()))
	if pateo or ruta.is_empty():
		return
	var ahora := Time.get_ticks_msec()
	if ahora > _malas_casa_en or _malas_casa.size() >= 6:
		_malas_casa.clear()
	_malas_casa_en = ahora + 15000
	_malas_casa.append(Vector3(ruta[0].x, global_position.y, ruta[0].z))
	_ir_a(objetivo, true)


func _volver_a_chocar(cual: int) -> void:
	var r := instance_from_id(cual) as PhysicsBody3D
	if r != null:
		remove_collision_exception_with(r)


## Un momento de costado, por el borde de lo que lo traba; luego sigue hacia el punto justo de su camino.
func _rodear(delta: float) -> Vector3:
	_rodeo -= delta
	var recto := (ruta[0] if not ruta.is_empty() else objetivo) - global_position
	recto.y = 0.0
	return recto.normalized().rotated(Vector3.UP, 1.35 * _rodeo_lado) if recto.length() > 0.05 else recto


var _pos_quieto := Vector3.INF
var _tiempo_quieto := 0.0

## Parado en el mismo sitio: choques y altura del suelo se miran 5 veces por segundo en vez de 60
## (si algo lo mueve, vuelve a mirarlos en cada paso).
func _descansa_quieto(delta: float) -> bool:
	if velocity != Vector3.ZERO or global_position != _pos_quieto or not Ajustes.con_ahorro("calculo_fino"):
		_pos_quieto = global_position
		_tiempo_quieto = 0.0
		return false
	_tiempo_quieto += delta
	if _tiempo_quieto < 0.2:
		return true
	_tiempo_quieto = 0.0
	return false


## Altura de los pies: pegado al suelo, pero si se acaba el techo (o le abren la trampilla) cae, no se teletransporta.
func _a_suelo(delta: float) -> float:
	var h := _altura_piso(delta)
	return h if global_position.y - h < 0.6 or not Fisica.on("techos") else maxf(h, global_position.y - 9.0 * delta)


var _piso_en := Vector3.INF
var _piso_alto := 0.0
var _piso_hace := 0.0

## La altura del piso. De lejos ("suelo_recordado") se vuelve a mirar cada 25 cm andados o cada 0,3 s.
func _altura_piso(delta: float) -> float:
	_piso_hace += delta
	if _piso_hace < 0.3 and Ajustes.con_ahorro("suelo_recordado") and global_position.distance_squared_to(jugador.global_position) > 625.0 \
			and Vector2(global_position.x - _piso_en.x, global_position.z - _piso_en.z).length_squared() < 0.0625:
		return _piso_alto
	_piso_hace = 0.0
	_piso_en = global_position
	_piso_alto = MundoVivo.altura(global_position)
	return _piso_alto


## (volando de un golpe o cayéndose) Lo que baja el suelo de golpe al pasar el borde de un techo.
func _borde() -> float:
	var h := MundoVivo.altura(global_position)
	var baja := _suelo_antes - h if _sigue_en_el_aire() else 0.0
	_suelo_antes = h
	return baja if baja > 0.6 and Fisica.on("techos") else 0.0


var _suelo_antes := 0.0
var _borde_marco := -9

func _sigue_en_el_aire() -> bool:
	var f := Engine.get_physics_frames()
	var si := f - _borde_marco <= 2
	_borde_marco = f
	return si


## El punto del camino que queda MIRA_ADELANTE metros por delante (o el objetivo si no hay camino).
func _punto_adelante() -> Vector3:
	if ruta.is_empty():
		return objetivo
	var desde := Vector3(global_position.x, 0, global_position.z)
	var queda := MIRA_ADELANTE
	for p in ruta:
		var tramo := desde.distance_to(p)
		if tramo >= queda:
			return desde.lerp(p, queda / tramo)
		queda -= tramo
		desde = p
	return ruta[ruta.size() - 1]


## Andar torpe: se tambalea de lado a lado y no puede girar de golpe.
func _andar_natural(direccion: Vector3, velocidad: float, delta: float) -> Vector3:
	tambaleo += delta * (1.2 + velocidad * 0.35)
	var lado := Vector3(-direccion.z, 0, direccion.x)
	var vaiven := sin(tambaleo) * 0.22 + sin(tambaleo * 0.37 + ritmo * 7.0) * 0.18
	# Cuando ya te tiene cerca va más derecho a por ti
	if estado == "perseguir" and _plano(global_position).distance_to(_plano(jugador.global_position)) < 3.0:
		vaiven *= 0.3
	var querida := (direccion + lado * vaiven).normalized()
	if rumbo == Vector3.ZERO:
		rumbo = querida
	var a := Vector2(rumbo.x, rumbo.z)
	var angulo := a.angle_to(Vector2(querida.x, querida.z))
	var giro := (2.2 if velocidad < 2.5 else 3.6) * delta  # radianes que puede girar en este paso
	if absf(angulo) > 2.0:
		giro *= 3.0  # si tiene que dar media vuelta, la da más rápido (si no, se iría lejos)
	a = a.rotated(clampf(angulo, -giro, giro))
	rumbo = Vector3(a.x, 0, a.y)
	return rumbo


## Se aparta de los infectados que tiene demasiado cerca: así no se amontonan en un punto
## y, al rodearte, se reparten a tu alrededor.
func _apartarse() -> Vector3:
	var empuje := Vector3.ZERO
	var yo := _plano(global_position)
	if Ajustes.con_ahorro("calculo_fino"):
		return _apartarse_fino(yo)
	for otro in get_tree().get_nodes_in_group("enemigos"):
		if otro == self or absf(otro.global_position.y - global_position.y) > 2.0:
			continue
		var d := yo - _plano(otro.global_position)
		var distancia := d.length()
		if distancia >= RADIO_GRUPO:
			continue
		if distancia < 0.01:  # justo encima: se aparta hacia cualquier lado
			d = Vector2.from_angle(randf() * TAU)
			distancia = 0.01
		empuje += Vector3(d.x, 0, d.y) / distancia * (1.0 - distancia / RADIO_GRUPO)
	return empuje.limit_length(1.0) * 1.6


const CELDA := 1.6  # (más que RADIO_GRUPO: entre dos repartos nadie se mueve más que lo que sobra)
static var _vecinos := {}  # Vector2i → infectados en esa celda; uno solo para todos
static var _paso_vecinos := -100

## Lo mismo, mirando solo a los que están en su celda y las de al lado (antes, cada uno miraba a todos).
func _apartarse_fino(yo: Vector2) -> Vector3:
	var paso := Engine.get_physics_frames()
	if paso - _paso_vecinos >= 3 or paso < _paso_vecinos:
		_paso_vecinos = paso
		_vecinos.clear()
		for e in get_tree().get_nodes_in_group("enemigos"):
			var p: Vector3 = e.global_position
			var c := Vector2i(floori(p.x / CELDA), floori(p.z / CELDA))
			if _vecinos.has(c):
				_vecinos[c].append(e)
			else:
				_vecinos[c] = [e]
	var empuje := Vector3.ZERO
	var alto := global_position.y
	var cx := floori(yo.x / CELDA)
	var cz := floori(yo.y / CELDA)
	for x in range(cx - 1, cx + 2):
		for z in range(cz - 1, cz + 2):
			var lista: Variant = _vecinos.get(Vector2i(x, z))
			if lista == null:
				continue
			for otro in lista:
				if not is_instance_valid(otro) or otro == self or not otro.is_inside_tree():
					continue
				var p: Vector3 = otro.global_position
				if absf(p.y - alto) > 2.0:
					continue
				var d := yo - Vector2(p.x, p.z)
				var distancia := d.length()
				if distancia >= RADIO_GRUPO:
					continue
				if distancia < 0.01:
					d = Vector2.from_angle(randf() * TAU)
					distancia = 0.01
				empuje += Vector3(d.x, 0, d.y) / distancia * (1.0 - distancia / RADIO_GRUPO)
	return empuje.limit_length(1.0) * 1.6


## ¿El jugador está en su mismo piso? (en las casas de dos plantas no te pega a través del techo)
func _mismo_piso() -> bool:
	return absf(jugador.global_position.y - global_position.y) < 1.6


var _en_ventana := false
var _ventana_en := Vector3.INF

## Al pasar por una ventana rota, el muñeco sube como si trepara por el alféizar.
func _trepar(delta: float) -> void:
	if _tiempo_quieto == 0.0 and (_ventana_en.distance_squared_to(global_position) > 0.0144 or not Ajustes.con_ahorro("suelo_recordado")):  # (parado, no hace falta volver a mirarlo cada vez)
		_ventana_en = global_position
		var casilla := Vector2i(floori(global_position.x), floori(global_position.z))
		_en_ventana = mundo.ventanas.has(casilla) or (mundo.modulo("casas") != null and mundo.modulo("casas").trepando(global_position)) \
				or (mundo.modulo("hogar") != null and mundo.modulo("hogar").trepando(global_position))
	var en_ventana := _en_ventana
	modelo.position.y = lerpf(modelo.position.y, 0.55 if en_ventana else _hoyo[1], 1.0 - exp(-10.0 * delta))


func _mirar_hacia(direccion: Vector3, delta: float, rapidez: float) -> void:
	if Vector2(direccion.x, direccion.z).length() < 0.01:
		return
	mirando = lerp_angle(mirando, atan2(-direccion.x, -direccion.z), 1.0 - exp(-rapidez * delta))
	modelo.rotation.y = mirando


# ---------------------------------------------------------------- atacar y recibir daño

## Si lo siguiente de su camino es algo que hay que romper y ya está pegado, se pone a romperlo.
func _buscar_obstaculo() -> void:
	if ruta.is_empty() or not estado in ["perseguir", "horda"]:
		return
	var casilla := Vector2i(floori(ruta[0].x), floori(ruta[0].z))
	if not mundo.rejilla_romper.is_in_boundsv(casilla) or mundo.rejilla_romper.get_point_weight_scale(casilla) <= 1.0:
		return  # ahí no hay nada que romper (comprobación rápida)
	var cosa: Node3D = mundo.obstaculo_en(casilla)
	if cosa and _plano(global_position).distance_to(Vector2(casilla.x + 0.5, casilla.y + 0.5)) < 1.0:
		estado_antes = estado
		estado = "romper"
		obstaculo = cosa
		espera_golpe = maxf(espera_golpe, 0.4)


## Fuera del barrio no hay rejilla de caminos: el infectado va en línea recta hacia ti.
## Si al andar choca con algo que has construido (valla, muro, puerta cerrada...) y lo tiene
## delante, en vez de quedarse empujando se pone a romperlo.
func _buscar_obstaculo_fuera() -> void:
	if not ruta.is_empty() and estado in ["perseguir", "horda"] and mundo.modulo("casas"):
		var paso: Node3D = mundo.modulo("casas").obstaculo(global_position, ruta[0])
		if paso:  # puerta cerrada o ventana de una casa nueva
			estado_antes = estado
			estado = "romper"
			obstaculo = paso
			espera_golpe = maxf(espera_golpe, 0.4)
			return
	if not ruta.is_empty() or not estado in ["perseguir", "horda"]:
		return  # dentro del barrio ya lo decide _buscar_obstaculo (con la rejilla)
	var hacia := objetivo - global_position
	hacia.y = 0.0
	if hacia.length() < 0.3:
		return
	hacia = hacia.normalized()
	for i in get_slide_collision_count():
		var cosa := get_slide_collision(i).get_collider() as Node3D
		if cosa and cosa.get_parent().is_in_group("ventanas") and not cosa.get_parent().pasable() \
				and hacia.dot(-get_slide_collision(i).get_normal()) > 0.6:  # una ventana de Thornville: la rompe
			estado_antes = estado
			estado = "romper"
			obstaculo = cosa.get_parent()
			espera_golpe = maxf(espera_golpe, 0.4)
			return
		if cosa == null or not cosa.is_in_group("construcciones") or cosa.is_queued_for_deletion():
			continue
		if cosa.get("roto") == true or not cosa.bloquea() or absf(cosa.global_position.y - global_position.y) > 1.0:
			continue
		# Solo si se choca de frente (si solo la roza de lado, sigue resbalando por ella)
		var normal := get_slide_collision(i).get_normal()
		normal.y = 0.0
		if normal.length() < 0.01 or hacia.dot(-normal.normalized()) < 0.7:
			continue
		# Si la toca por una punta y al lado hay un hueco (otra pieza rota, por ejemplo), cabe por ahí
		var eje := Vector3.RIGHT if cosa.a_lo_largo_x else Vector3.BACK
		var lado := (get_slide_collision(i).get_position() - cosa.global_position).dot(eje)
		if absf(lado) > 0.38:
			var paso := (Vector2i(1, 0) if cosa.a_lo_largo_x else Vector2i(0, 1)) * (1 if lado > 0.0 else -1)
			var vecina: Node3D = mundo.construccion_en(cosa.casilla + paso, cosa.nivel)
			if vecina == null or not vecina.bloquea():
				continue
		estado_antes = estado
		estado = "romper"
		obstaculo = cosa
		espera_golpe = maxf(espera_golpe, 0.4)
		return


func _golpear_obstaculo() -> void:
	espera_golpe = ESPERA_GOLPE_OBRA
	var t := create_tween().set_parallel(true)
	for h in hombros:
		t.tween_property(h, "rotation:x", 2.2, 0.15)
	t.chain().tween_interval(0.05)
	for h in hombros:
		t.chain().tween_property(h, "rotation:x", 1.0, 0.2)
	obstaculo.recibir_dano(DANO_OBRA)


func _golpear() -> void:
	if encargo and encargo.golpea(self):   # el recaudador cobra en vez de pegar
		espera_golpe = ESPERA_GOLPE
		return
	if _astucia() and _astucia().agarra(self):
		return
	_zarpazo()
	if jugador != mundo.jugador and jugador.get("peer") != null:
		Red.herir(jugador.peer, dano_golpe, global_position, 8.0 if radiactivo else 0.0)  # a un invitado
		return
	mundo.jugador_herido(dano_golpe, global_position)
	if radiactivo and absf(global_position.y - jugador.global_position.y) < 3.0:
		mundo.supervivencia.sumar("radiacion", 8.0)


func _zarpazo() -> void:
	espera_golpe = ESPERA_GOLPE
	if GestosAccion.zarpazo(_rig):
		return
	# Animación de zarpazo: los brazos bajan de golpe
	var t := create_tween().set_parallel(true)
	for h in hombros:
		t.tween_property(h, "rotation:x", 0.2, 0.12)
	t.chain().tween_interval(0.05)
	for h in hombros:
		t.chain().tween_property(h, "rotation:x", 1.35, 0.3)


## Va a por un animal (tu perro lo muerde o le ladra: lo distrae). false = deja la presa y vuelve a lo suyo.
func _cazar_presa(delta: float) -> bool:
	if not is_instance_valid(presa) or not presa.esta_vivo() or presa.get("en_coche") == true:
		presa = null
		return false
	var hacia := presa.global_position - global_position
	var d := Vector2(hacia.x, hacia.z).length()
	if d > 14.0 or absf(hacia.y) > 3.0 or (jugador and d > 2.0 and global_position.distance_to(jugador.global_position) < 1.6):
		presa = null
		return false
	espera_golpe = maxf(0.0, espera_golpe - delta)
	espera_ruta -= delta
	if d > 1.15:
		if Ajustes.con_ahorro("calculo_fino"):
			# Antes buscaba camino 60 veces por segundo. Ahora 5: entre medias corrige solo el final.
			objetivo = presa.global_position
			if espera_ruta <= 0.0 or _estado_ruta != "presa":
				_ir_a(presa.global_position, true)
				_estado_ruta = "presa"
				espera_ruta = 0.2
		else:
			_ir_a(presa.global_position)
		_moverse(velocidad_perseguir, delta)
	else:
		_mirar_hacia(hacia, delta, 10.0)
		if espera_golpe <= 0.0:
			_zarpazo()
			presa.recibir_golpe(dano_golpe, global_position)
		_moverse(0.0, delta)
	_animar(delta)
	return true


# ---------------------------------------------------------------- balas (interruptor "heridas_bala")
const Heridas = preload("res://scripts/3d/armas/heridas.gd")
var heridas: Heridas = null  # solo la tienen los que ya recibieron un tiro


func _con_heridas() -> Heridas:
	if heridas == null:
		heridas = Heridas.new(self)
	return heridas


## Un tiro (anfitrión, o partida de uno). `t` viene de disparos.gd: ver heridas.gd, recibir().
func recibir_tiro(t: Dictionary) -> void:
	if muriendo:
		return
	golpe_desde = t.get("desde", golpe_desde)
	_con_heridas().recibir(t)
	Red.contar_herida(red_id, t["zona"], t["dir"], float(t["empuje"]), estado == "caido" and heridas.cae_de_bala)


## Lo que se ve del tiro en un invitado: la sacudida, y si el anfitrión lo tumbó, cómo cae.
func ver_tiro(zona: String, dir: Vector3, empuje: float, cae: bool) -> void:
	_con_heridas().sacudir(zona, dir, empuje)
	if cae and not heridas.cae_de_bala:
		if not _rodando:
			_escala = modelo.scale
		_rodando = true
		_levanta_t = 0.0
		heridas.empezar_caida(dir, empuje, zona == "cabeza")


## ¿Ya está muerto, aunque todavía esté cayendo?
func esta_rematado() -> bool:
	return muriendo or salud <= 0.0


## Empieza a caer con esta velocidad (y este salto). Lo que sigue lo lleva _fisica_caido.
func caer(empujon: Vector3, salto: float, muere: bool) -> void:
	if estado in ASTUTOS and _astucia():
		_astucia().limpiar(self)
	if estado != "caido":
		_escala = modelo.scale
	estado = "caido"
	_empujado = 0.0
	obstaculo = null
	ruta.clear()
	velocity = Vector3(empujon.x, 0.0, empujon.z)
	_por_atropello = true  # el daño ya lo hizo la bala: el porrazo no suma
	_pisado = false
	_caida_suave = false
	_caida_golpeado = true
	_caida_vy = salto
	_caida_alto = maxf(0.0, global_position.y - MundoVivo.altura(global_position))
	_caida_fase = "aire"
	_caida_t = 0.0
	_caida_giro = 0.0
	_caida_tirado = randf_range(1.0, 2.0)
	_caida_rumbo = atan2(-empujon.z, empujon.x)
	_caida_muere = muere


## Le han dado: si fue de cerca (o ya te seguía) va a por ti; si no, va a mirar al sitio de donde vino.
func darse_cuenta_del_tiro(desde: Vector3) -> void:
	tiempo_sin_ver = 0.0
	if cargado_por != null or estado in ["perseguir", "atacar", "romper", "acechar", "abrazo", "pierna"]:
		return
	if estado in ASTUTOS and _astucia():
		_astucia().limpiar(self)
	if global_position.distance_to(desde) < 14.0:
		estado = "perseguir"
		sospecha = 100.0
		return
	estado = "investigar"
	sospecha = maxf(sospecha, 90.0)
	_visto_en = desde
	buscar_quedan = 3
	pausa = 0.0
	_ir_a(desde, true)


## Oyó un tiro (scripts/3d/armas/ruido_tiro.gd): gira la cabeza ya y luego va al LUGAR del ruido.
func oir_tiro(donde: Vector3, retraso: float, lugares: int) -> void:
	if not estado in ["deambular", "sospechar", "investigar"]:
		return
	if _grunido_en < 0.0:
		_grunido_en = retraso
	_grunido_donde = donde
	_por_tiro = lugares
	_oido_t = 1.6


var _por_tiro := 0     # sitios que mira alrededor si lo que oyó fue un tiro (0: fue un gruñido)
var _oido_t := 0.0     # mientras dura, tiene la cabeza vuelta hacia el ruido
var _oido_giro := 0.0
var _cabeza_vuelta := false
var _cabeza_limpia := Basis.IDENTITY


## La cabeza se va hacia el ruido antes que el cuerpo.
func _volver_la_cabeza(delta: float) -> void:
	if _oido_t <= 0.0 and absf(_oido_giro) < 0.01:
		return
	_oido_t -= delta
	var quiere := 0.0
	if _oido_t > 0.0:
		var h := _grunido_donde - global_position
		quiere = clampf(angle_difference(mirando, atan2(-h.x, -h.z)), -1.25, 1.25)
	_oido_giro = lerpf(_oido_giro, quiere, 1.0 - exp(-11.0 * delta))
	_cabeza_limpia = cabeza.basis
	_cabeza_vuelta = true
	cabeza.basis = Basis(Vector3.UP, _oido_giro) * cabeza.basis


## Para el combate (tarea P2-06): resta salud y lo empuja un poco hacia atrás.
func recibir_golpe(dano: float, desde: Vector3) -> void:
	golpe_desde = desde
	if remoto:
		_parpadeo_rojo()
		Red.golpe_a_zombi(red_id, dano, desde)  # quien decide es el anfitrión
		return
	salud -= dano
	_parpadeo_rojo()
	var empuje := global_position - desde
	empuje.y = 0
	velocity += empuje.normalized() * 4.0
	if estado == "trepado" and salud > 0.0:
		agarre -= 0.5  # un golpe casi lo suelta
		return
	if estado == "trepado":
		soltarse_del_coche(Vector3.ZERO, true)
	if estado == "caido":
		if salud <= 0.0:
			_caida_muere = true  # muere cuando deje de rodar
		return
	if cargado_por == null and estado in ASTUTOS and salud > 0.0 and _astucia() and _astucia().golpeado(self):
		return
	if estado != "atacar" and cargado_por == null:
		estado = "perseguir"
		tiempo_sin_ver = 0.0
		sospecha = 100.0
	if salud <= 0.0:
		morir()


## Un golpe con un arma de mano (datos/armas.gd, GOLPE): además del daño lo empuja, lo aturde, a veces lo tira al
## suelo y a veces lo ESPANTA: retrocede un rato sin atacar. Matar a uno a golpes también asusta a los de al lado.
func recibir_golpe_arma(dano: float, desde: Vector3, clave: String) -> void:
	var d: Dictionary = Armas.GOLPE.get(clave, {})
	if remoto:
		golpe_desde = desde
		_parpadeo_rojo()
		Red.golpe_a_zombi(red_id, dano, desde, clave)
		return
	if d.is_empty() or muriendo:
		recibir_golpe(dano, desde)
		return
	var dir := global_position - desde
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var fuerza := float(d["empuje"]) * (0.45 if radiactivo else 1.0)
	var persona := is_in_group("rivales")
	if estado in ["caido", "trepado"] or persona:
		recibir_golpe(dano, desde)
		if persona and salud > 0.0 and not estado in ["caido", "trepado"]:
			velocity = dir * fuerza
			_empujado = float(d["aturde"]) * 0.6
		return
	golpe_desde = desde
	var muere := salud <= dano
	var cae := muere or randf() < float(d["tira"]) * (0.45 if radiactivo else 1.0)
	_con_heridas().sacudir("cuerpo", dir, fuerza)
	if cae:
		salud -= dano
		_parpadeo_rojo()
		heridas._desplomar(dir, fuerza * 1.4, muere, false)
		if muere:
			heridas._apagar()
			_espantar_cerca(float(d["espanta"]))
	else:
		recibir_golpe(dano, desde)
		if estado in ["abrazo", "pierna"]:  # sigue agarrado a ti: el golpe lo afloja (astucia.gd), no lo aparta ni lo espanta
			return
		velocity = dir * fuerza
		_empujado = float(d["aturde"]) * (0.5 if radiactivo else 1.0)
		if randf() < float(d["espanta"]):
			espantar(randf_range(1.4, 2.4))
	Red.contar_herida(red_id, "cuerpo", dir, fuerza, cae)


## Le da miedo: durante estos segundos retrocede de cara a ti y no ataca. (Ni los radiactivos ni los que cobran.)
func espantar(segundos: float) -> void:
	if radiactivo or encargo or muriendo or is_in_group("rivales") or estado in ["caido", "trepado"]:
		return
	_asustado = maxf(_asustado, segundos)


func _espantar_cerca(ganas: float) -> void:
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e != self and e.has_method("espantar") and e.global_position.distance_to(global_position) < 4.5 and randf() < 0.3 + ganas:
			e.espantar(randf_range(1.2, 2.2))


func _fisica_asustado(delta: float) -> void:
	_asustado -= delta
	var huye: Vector3 = global_position - jugador.global_position
	huye.y = 0.0
	huye = huye.normalized()
	velocity = velocity.move_toward(huye * 1.9, 9.0 * delta)
	velocity.y = 0.0
	move_and_slide()
	global_position.y = _a_suelo(delta)
	_mirar_hacia(-huye, delta, 6.0)
	_animar(delta)


## Parpadea en rojo un momento al recibir un golpe.
## Material rojo del golpe, uno solo para todos (crear uno en cada golpe obligaba a la tarjeta
## gráfica a prepararlo en mitad de la pelea). También lo usa superviviente_3d.gd.
static var _rojo: StandardMaterial3D = null


static func material_rojo() -> StandardMaterial3D:
	if _rojo == null:
		_rojo = StandardMaterial3D.new()
		_rojo.albedo_color = Color(1, 0.1, 0.05, 0.6)
		_rojo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_rojo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _rojo


func _parpadeo_rojo() -> void:
	if not muriendo and salud > 0.0 and not estado in ["caido", "trepado", "abrazo", "pierna", "falso_muerto"]:
		GestosAccion.golpeado(_rig)
	var rojo := material_rojo()
	var piezas := modelo.find_children("*", "MeshInstance3D", true, false)
	for p in piezas:
		p.material_overlay = rojo
	await get_tree().create_timer(0.12).timeout
	for p in piezas:
		if is_instance_valid(p):
			p.material_overlay = null


func morir() -> void:
	if muriendo:
		return
	if cargado_por != null:
		mundo.modulo("cargar").soltar_a(self)
	muriendo = true
	Registro.anotar("infectado_muere", {"a_metros": roundi(global_position.distance_to(mundo.jugador.global_position)) if mundo and mundo.get("jugador") else -1})
	if _rig.has("personaje"):
		OjosBrillantes.apagar(_rig)
	if mundo and mundo.has_method("modulo") and mundo.modulo("limosna"):
		mundo.modulo("limosna").al_morir(self)
	if _astucia():
		_astucia().al_morir(self)
	var tirado := estado == "caido"  # se soltó de un coche y ya está en el suelo: no hace falta tumbarlo
	if estado == "trepado":
		soltarse_del_coche(Vector3.ZERO, true)
	_quitar_excepcion_coche()
	set_process(false)
	set_physics_process(false)
	remove_from_group("enemigos")
	forma.set_deferred("disabled", true)
	caido = Caido.poner(self, modelo, _rig, semilla_ropa, true)
	caido.red_id = red_id
	if not tirado:
		caido.caer(caida_lado if caida_lado != 0.0 else caido.lado_de(golpe_desde))
	Red.zombi_muerto(red_id, caido.lado)
	if mundo and mundo.has_method("modulo") and mundo.modulo("botin") and mundo.modulo("botin").activo():
		mundo.modulo("botin").al_morir(self)  # desde aquí el cuerpo lo cuida él: se puede revisar
		return
	var t := create_tween()
	t.tween_interval(20.0)
	t.tween_callback(queue_free)


# ---------------------------------------------------------------- trepar a los coches (interruptor "infectados_trepan")
# Cuando conduces y un infectado que te persigue llega a tocar el coche (y no vas muy rápido), se
# cuelga de él. El coche tiene 4 huecos y admite dos colgados (ver hueco_para en vehiculo_3d.gd):
# el que viene por delante acaba tirado en el capó, golpeando el parabrisas; los otros, en un costado
# o detrás, arrastrando las piernas.
# AGARRE: empieza en 1 y se va gastando solo (aguanta de 6 a 10 segundos, menos cuanto más corres).
# Lo que mide el coche (acel_local, tiron) lo gasta de golpe: un frenazo tira al del capó hacia
# delante, una curva cerrada tira al del costado hacia fuera, un acelerón al de atrás y un choque a todos.
# Al llegar a 0 se suelta: sale con la velocidad del coche más el empujón, rueda por el suelo, se hace
# daño según lo rápido que ibas, se queda tirado un momento y se levanta. Si lo pisas, es un atropello normal.

const SuavizadoVisual = preload("res://scripts/3d/suavizado_visual.gd")
const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")
const ALTO_PECHO := 1.2  # altura del pecho en el muñeco: por ahí se agarra
const TIEMPO_SUBIR := 0.45  # segundos que tarda en encaramarse
const FRENAZO := 7.0  # m/s²: frenar más fuerte que esto despega al del capó
const CURVA_FUERTE := 5.0  # m/s² de lado: más que esto despega al del costado
const DANO_CAIDA := 9.0  # daño al caer = (velocidad - 3 m/s) × esto (a unos 14 m/s, lo mata)

const ALCANCE_LUCES := 32.0  # m: hasta dónde ven de noche las luces de un vehículo
var coche_trepado: Node3D = null
var hueco_trepado := ""
var agarre := 1.0  # 1 = bien agarrado · 0 = se suelta
var _aguante := 8.0  # segundos que aguanta si conduces tranquilo
var _trepa_t := 0.0
var _trepa_desde := Transform3D()  # dónde estaba el muñeco al agarrarse (visto desde el coche)
var _escala := Vector3.ONE  # tamaño del muñeco (el radiactivo es más grande)
var _bam := Vector2.ZERO  # cuánto se va el cuerpo de lado (x) y adelante/atrás (y) por la inercia
var _bam_v := Vector2.ZERO
var _brazo_golpe := 0  # con qué brazo da el próximo golpe
var _desde_golpe := 9.0  # segundos desde el último golpe en la chapa
var _por_tiron := Vector3.ZERO  # el último choque que lo sacudió
var _volantazo_lado := 0.0  # hacia qué lado fue el último volantazo
var _volantazo_hace := 9.0
var _rapidez_alta := 0.0  # a cuánto iba el coche antes de empezar a frenar
var _freno_contado := false  # esta frenada ya lo sacudió
var _dentro := 0.0  # 0: por fuera del cristal · 1: ventana rota, mete los brazos
var _coche_soltado: Node3D = null  # del que acaba de caerse (no choca con él hasta apartarse)
var _caida_vy := 0.0
var _caida_alto := 0.0  # altura sobre el suelo
var _caida_giro := 0.0  # vueltas que lleva rodando (radianes)
var _caida_rumbo := 0.0
var _caida_fase := ""  # "aire", "suelo" o "levanta"
var _caida_t := 0.0
var _caida_suave := false  # se baja sin más (no sale despedido)
var _caida_golpeado := false
var _caida_muere := false
var _caida_tirado := 1.5  # segundos que se queda en el suelo
var _caida_desde := Transform3D()


## Lo que no cuenta como "pared en medio" al mirarte: él, tú y (con el interruptor) el coche que
## conduces. Antes la chapa del coche te tapaba del todo y dentro de un coche nunca te veían.
func _no_tapan() -> Array[RID]:
	var lista: Array[RID] = [get_rid(), jugador.get_rid()]
	if Fisica.on("infectados_trepan"):
		var coche = jugador.get("vehiculo")
		if coche != null and coche is CollisionObject3D and coche.has_method("hueco_para"):
			lista.append(coche.get_rid())
	return lista


## ¿Se cuelga ahora del coche que conduces? Más fácil cuanto más despacio vas.
func _intentar_trepar(delta: float) -> bool:
	var coche: Node3D = mundo.get("coche_actual")
	if coche == null or jugador != mundo.jugador or not coche.has_method("hueco_para"):
		return false
	var rapidez: float = coche.vel_medida.length()
	if rapidez > coche.VELOCIDAD_TREPAR_MAX:
		return false
	var hueco: String = coche.hueco_para(global_position)
	if hueco == "":
		return false
	# Parado se agarra en un cuarto de segundo; cerca del límite necesita suerte
	if randf() > delta * lerpf(4.0, 0.7, rapidez / coche.VELOCIDAD_TREPAR_MAX):
		return false
	coche.trepados[hueco] = self
	coche_trepado = coche
	hueco_trepado = hueco
	estado = "trepado"
	GestosAccion.cortar(_rig)
	agarre = 1.0
	_aguante = randf_range(6.0, 10.0)
	_trepa_t = 0.0
	_bam = Vector2.ZERO
	_bam_v = Vector2.ZERO
	_por_tiron = Vector3.ZERO
	_volantazo_lado = 0.0
	_volantazo_hace = 9.0
	_rapidez_alta = 0.0
	_freno_contado = false
	_dentro = 0.0
	_escala = modelo.scale
	velocity = Vector3.ZERO
	ruta.clear()
	obstaculo = null
	espera_golpe = randf_range(0.5, 0.9)
	_trepa_desde = _carroceria(true).affine_inverse() * modelo.global_transform
	forma.set_deferred("disabled", true)  # colgado no choca con nada
	set_process(true)
	return true


## La carrocería del coche del que cuelga (con su cabeceo y balanceo). dibujada = donde se ve
## en este fotograma (ver suavizado_visual.gd); si no, donde está para la física.
func _carroceria(dibujada: bool) -> Transform3D:
	var t: Transform3D = coche_trepado.cuerpo.global_transform
	if dibujada:
		var s := SuavizadoVisual.de(coche_trepado)
		if s:
			return s.a_visual(t)
	return t


func _fisica_trepado(delta: float) -> void:
	var coche := coche_trepado
	if not is_instance_valid(coche) or not coche.is_inside_tree() or mundo.get("coche_actual") != coche \
			or not Fisica.on("infectados_trepan"):
		soltarse_del_coche(Vector3.ZERO, true)  # te bajaste (o ya no hay coche): se baja y sigue a lo suyo
		return
	_trepa_t += delta
	_desde_golpe += delta
	var a: Vector3 = coche.acel_local
	var adelante := -a.z  # > 0 acelera, < 0 frena
	var rapidez: float = coche.vel_medida.length()
	# --- Agarre: se gasta solo, y más con lo que hace el coche
	# (con el coche parado casi no se cansa: para quitártelo de encima hay que moverse)
	var perdida := delta / _aguante * clampf(rapidez / 2.0, 0.15, 1.0) * (1.0 + rapidez / 16.0)
	match hueco_trepado:
		"capo":
			perdida += maxf(0.0, -adelante - FRENAZO) * 0.32 * delta  # frenazo: sale por delante
			perdida += maxf(0.0, absf(a.x) - 6.0) * 0.12 * delta
		"atras":
			perdida += maxf(0.0, adelante - 3.5) * 0.25 * delta  # acelerón: se queda atrás
			perdida += maxf(0.0, absf(a.x) - 6.0) * 0.2 * delta
		_:
			var hacia_fuera := a.x * (1.0 if hueco_trepado == "izq" else -1.0)  # el coche se le va de debajo
			perdida += maxf(0.0, hacia_fuera - CURVA_FUERTE) * 0.3 * delta
			perdida += maxf(0.0, absf(adelante) - 9.0) * 0.1 * delta
	var golpe: Vector3 = coche.tiron
	if golpe != Vector3.ZERO:
		perdida += (golpe.length() - 1.0) / 5.0  # un choque: 6 m/s de golpe lo sueltan seguro
		_por_tiron = golpe
	if Fisica.on("trepados_sueltan"):
		perdida += _perdida_por_sacudidas(delta, a, adelante)
	if _trepa_t > TIEMPO_SUBIR:
		agarre -= perdida
	# --- El cuerpo se va para el lado contrario de la aceleración (muelle que se pasa y vuelve)
	var quiere := Vector2(clampf(-a.x * 0.03, -0.35, 0.35), clampf(-a.z * 0.03, -0.35, 0.35))
	_bam_v += ((quiere - _bam) * 60.0 - _bam_v * 5.5) * delta
	_bam += _bam_v * delta
	# --- Golpea la chapa o el cristal (unos golpes y el vidrio se rompe; después te alcanza a ti)
	espera_golpe -= delta
	if espera_golpe <= 0.0 and _trepa_t > TIEMPO_SUBIR:
		espera_golpe = randf_range(0.6, 1.1)  # (la voz lo ve subir y suena el gruñido de ataque)
		_brazo_golpe = 1 - _brazo_golpe
		_desde_golpe = 0.0
		coche.golpe_de_infectado(hueco_trepado)
		var ef := EfectosFisica.de(self)
		if ef:
			ef.sonar("cuerpo_golpe", global_position, 0.45, randf_range(0.9, 1.15))
			if hueco_trepado == "capo" and mundo.get("primera_persona") == true:
				ef.sacudir(0.05)  # lo tienes en la cara
	global_position = _carroceria(false) * coche.ancla_trepar(hueco_trepado)
	if agarre <= 0.0:
		soltarse_del_coche(_empujon_al_soltarse(coche, a), false)


## Lo que lo despega con "trepados_sueltan": frenar, girar fuerte y, sobre todo, dar volantazos a un lado y
## a otro. (Antes la curva tenía que pasar de 5 m/s² y los coches no llegan: girando no se soltaba nunca.)
## El volantazo se mira en las ruedas y no en la aceleración: el bus, el blindado o el carrito de golf van
## tan despacio que apenas tiran de lado y no había forma de quitárselos. En los pesados cuesta más.
func _perdida_por_sacudidas(delta: float, a: Vector3, adelante: float) -> float:
	var frena := maxf(0.0, -adelante - 4.5 * clampf(float(coche_trepado.datos.frenada) / 13.0, 0.5, 1.0)) \
			* (0.35 if hueco_trepado == "capo" else 0.22)
	var de_lado := maxf(0.0, absf(a.x) - 2.5) * 0.15
	if (hueco_trepado == "izq" and a.x > 0.0) or (hueco_trepado == "der" and a.x < 0.0):
		de_lado *= 1.6  # el coche se le va de debajo
	var perdida := (frena + de_lado) * delta
	var pesado := clampf((float(coche_trepado.datos.masa) - 2000.0) / 5000.0, 0.0, 1.0)
	# Un frenazo de verdad (perder de una vez casi la mitad de lo que corre) cuenta como un golpe seco,
	# aunque el vehículo sea lento y la frenada dure medio segundo. Una vez por frenada
	var rapidez: float = coche_trepado.vel_medida.length()
	_rapidez_alta = maxf(rapidez, _rapidez_alta - 1.5 * delta)
	if adelante > 0.5:
		_freno_contado = false
	elif not _freno_contado and _rapidez_alta - rapidez > minf(2.5, float(coche_trepado.datos.velocidad) * 0.4):
		perdida += lerpf(0.35, 0.25, pesado)
		_freno_contado = true
	_volantazo_hace += delta
	var lado := signf(a.x) if absf(a.x) > 2.0 else 0.0
	var ruedas: float = coche_trepado.angulo_ruedas
	if absf(ruedas) > 0.12 and coche_trepado.vel_medida.length() > 2.0:
		lado = -signf(ruedas)
	if lado != 0.0:
		if lado != _volantazo_lado:
			if _volantazo_lado != 0.0 and _volantazo_hace < 1.2:
				# un volantazo hacia el otro lado: 0,22 en un auto, 0,15 en el bus o el blindado
				perdida += lerpf(0.22, 0.15, pesado)
			_volantazo_lado = lado
		_volantazo_hace = 0.0
	return perdida


## Hacia dónde sale despedido: lo contrario de lo que hizo el coche (él sigue como iba).
func _empujon_al_soltarse(coche: Node3D, a: Vector3) -> Vector3:
	if _por_tiron != Vector3.ZERO and coche.tiron != Vector3.ZERO:
		return -_por_tiron * 0.6
	var base: Basis = coche.global_transform.basis.orthonormalized()
	if a.length() > (2.5 if Fisica.on("trepados_sueltan") else 4.5):
		return -(base * a).normalized() * clampf(a.length() * 0.22, 1.0, 4.0)
	# Se le acabaron las fuerzas: resbala hacia fuera
	match hueco_trepado:
		"capo":
			return base.x * (1.5 if randf() < 0.5 else -1.5)
		"izq":
			return -base.x * 1.2
		"der":
			return base.x * 1.2
	return base.z * 1.2


## Se suelta del coche. suave = se baja sin más; si no, sale con la velocidad del coche más el empujón.
func soltarse_del_coche(empujon: Vector3, suave: bool) -> void:
	if estado != "trepado":
		return
	var coche := coche_trepado
	coche_trepado = null
	set_process(false)
	estado = "caido"
	if heridas:
		heridas.cae_de_bala = false
	velocity = Vector3(empujon.x, 0.0, empujon.z)
	_quitar_excepcion_coche()
	_por_atropello = false
	_pisado = false
	if is_instance_valid(coche):
		if coche.trepados.get(hueco_trepado) == self:
			coche.trepados.erase(hueco_trepado)
		velocity += coche.vel_medida
		if coche.is_inside_tree():
			# Sale de dentro de la caja del coche: no choca con él hasta que se aparta
			_coche_soltado = coche
			add_collision_exception_with(coche)
			coche.add_collision_exception_with(self)
			if suave:  # se baja hacia fuera
				var fuera := global_position - coche.global_position
				velocity += Vector3(fuera.x, 0.0, fuera.z).normalized() * 1.6
	forma.set_deferred("disabled", false)
	_caida_suave = suave
	_caida_vy = 0.5 if suave else 2.0 + empujon.length() * 0.35
	_caida_alto = maxf(0.0, global_position.y - MundoVivo.altura(global_position))
	_caida_fase = "aire"
	_caida_t = 0.0
	_caida_giro = 0.0
	_caida_golpeado = false
	_caida_muere = false
	_caida_tirado = randf_range(1.2, 2.4)
	_caida_rumbo = atan2(-velocity.z, velocity.x) if velocity.length() > 0.5 else mirando
	_caida_desde = modelo.transform
	if suave:
		_caida_fase = "levanta"


# ---------------------------------------------------------------- atropellos (interruptor "atropellos")
# Lo llaman todos los vehículos al chocarlo (las cuentas del golpe, en scripts/3d/vehiculos/atropello.gd):
#   suave: trastabilla hacia donde lo empujan · medio: cae, rueda y se levanta · fuerte: sale despedido y muere.
# Si ya está en el suelo, las ruedas le pasan por encima. En un invitado el infectado es un muñeco: aquí se ve
# el golpe al momento y el daño lo decide el anfitrión.

const Atropello := preload("res://scripts/3d/vehiculos/atropello.gd")
var _empujado := 0.0  # segundos que sigue trastabillando
var _asustado := 0.0  # segundos que retrocede sin atacar (golpe con un arma de mano)
var _por_atropello := false  # cayó por un golpe de un vehículo (no por soltarse)
var _pisado := false
var _rodando := false  # (invitado) tirado en el suelo
var _levanta_t := 0.0
var _estado_visto := ""
var _pred_t := 0.0  # (invitado) segundos que se mueve por su cuenta tras el golpe
var _pred_vel := Vector3.ZERO
var _pred_vy := 0.0
var _pred_alto := 0.0
var _excepcion_t := 0.0


## previa: velocidad del vehículo · n: del infectado hacia el vehículo. Devuelve lo que pasó:
## "suave", "medio", "fuerte", "pisado" o "" (nada nuevo).
func atropellado(previa: Vector3, n: Vector3, golpe: float, vehiculo: Node3D, punto: Vector3) -> String:
	if muriendo or estado == "trepado":
		return ""
	var plana := Vector3(previa.x, 0.0, previa.z)
	var nivel := _nivel_de(golpe)
	var lanzada := plana * 1.12 - n * 0.6
	if nivel != "suave" and nivel != "pisado":
		# Sale hacia delante y hacia el lado por el que lo pilló
		var de_lado: Vector3 = vehiculo.global_transform.basis.x.normalized()
		var donde := de_lado.dot(global_position - vehiculo.global_position)
		var ancho: float = vehiculo.medio_ancho if "medio_ancho" in vehiculo else 0.35
		var cuanto := clampf(donde / ancho, -1.0, 1.0)
		if absf(cuanto) < 0.3:
			cuanto = 0.3 if cuanto >= 0.0 else -0.3
		lanzada = plana * 1.08 - n * golpe * 0.15 + de_lado * cuanto * maxf(plana.length() * 0.35, 2.0)
	if remoto:
		if nivel == "pisado":
			_sin_chocar_con(vehiculo)
			if _pisado:
				return nivel
			_pisado = true
		elif nivel == "suave" and _pred_t > 0.0:
			return ""
		else:
			_golpe_aqui(lanzada, nivel, vehiculo)
		_efectos_atropello(vehiculo, nivel, golpe, punto, plana)
		Red.atropello_a_zombi(red_id, lanzada, golpe, String(vehiculo.name))
		return nivel
	var seguia := nivel == "suave" and _empujado > 0.15
	aplicar_atropello(lanzada, golpe, vehiculo)
	if seguia:
		return ""
	if nivel != "pisado":
		_efectos_atropello(vehiculo, nivel, golpe, punto, plana)
	return nivel


func _nivel_de(golpe: float) -> String:
	var tirado := _caida_fase != "levanta" if not remoto else true
	if (estado == "caido" and tirado) or (remoto and _pred_t > 0.0 and _rodando):
		return "pisado"
	return "suave" if golpe < Atropello.SUAVE else ("medio" if golpe < Atropello.FUERTE else "fuerte")


## (el anfitrión) Lo que le pasa de verdad. También llega por la red cuando lo atropella un invitado.
func aplicar_atropello(lanzada: Vector3, golpe: float, vehiculo: Node3D) -> void:
	if muriendo or estado == "trepado":
		return
	var nivel := _nivel_de(golpe)
	if estado != "atacar" and estado != "caido":
		estado = "perseguir"  # se ha enterado de que estás ahí
		tiempo_sin_ver = 0.0
		sospecha = 100.0
	if nivel == "pisado":
		_sin_chocar_con(vehiculo)
		_pisar(golpe, vehiculo)
		return
	if nivel == "suave":
		_empujado = 0.4
		if _plano(velocity).length() < _plano(lanzada).length():
			velocity = Vector3(lanzada.x, 0.0, lanzada.z)
		return
	_sin_chocar_con(vehiculo)
	GestosAccion.cortar(_rig)
	if estado != "caido":
		_escala = modelo.scale
	estado = "caido"
	_empujado = 0.0
	obstaculo = null
	ruta.clear()
	velocity = Vector3(lanzada.x, 0.0, lanzada.z)
	_por_atropello = true
	_pisado = false
	_caida_suave = false
	_caida_golpeado = false
	_caida_vy = 2.2 if nivel == "medio" else clampf(golpe * 0.42, 3.0, 6.0)
	_caida_alto = maxf(0.0, global_position.y - MundoVivo.altura(global_position))
	_caida_fase = "aire"
	_caida_t = 0.0
	_caida_giro = 0.0
	_caida_tirado = randf_range(1.2, 2.4)
	_caida_rumbo = atan2(-velocity.z, velocity.x)
	_caida_muere = false
	if heridas:
		heridas.cae_de_bala = false
	salud -= golpe * (5.0 if nivel == "medio" else 17.0)
	_parpadeo_rojo()
	if salud <= 0.0:
		_caida_muere = true  # muere cuando deje de rodar


func _efectos_atropello(vehiculo: Node3D, nivel: String, golpe: float, punto: Vector3, hacia: Vector3) -> void:
	var ef := EfectosFisica.de(self)
	if ef:
		var quien := "bici" if vehiculo != null and vehiculo.is_in_group("bicis") else "auto"
		ef.atropello(quien, nivel, golpe, punto, hacia)


## (anfitrión) Lo atropelló un invitado con su vehículo.
func atropello_de_red(lanzada: Vector3, golpe: float, vehiculo: Node3D) -> void:
	var nivel := _nivel_de(golpe)
	aplicar_atropello(lanzada, golpe, vehiculo)
	if nivel != "pisado":  # (el pisado ya hace los suyos)
		_efectos_atropello(vehiculo, nivel, golpe, global_position + Vector3.UP * 0.8, lanzada)


## Trastabilla: va hacia donde lo empujaron, sin pensar en nada más.
func _fisica_empujado(delta: float) -> void:
	_empujado -= delta
	velocity = velocity.move_toward(Vector3.ZERO, 3.5 * delta)
	velocity.y = 0.0
	move_and_slide()
	global_position.y = _a_suelo(delta)
	_animar(delta)


## No choca con ese vehículo hasta apartarse (si no, lo llevaría pegado al morro).
func _sin_chocar_con(vehiculo: Node3D) -> void:
	_excepcion_t = 1.2
	if vehiculo == null or vehiculo == _coche_soltado:
		return
	_quitar_excepcion_coche()
	_coche_soltado = vehiculo
	add_collision_exception_with(vehiculo)
	vehiculo.add_collision_exception_with(self)


## ¿Sigue dentro de la caja del vehículo del que se apartaba?
func _bajo_coche() -> bool:
	if _coche_soltado == null or not is_instance_valid(_coche_soltado) or not _coche_soltado.is_inside_tree():
		return false
	var ancho: float = _coche_soltado.medio_ancho if "medio_ancho" in _coche_soltado else 0.35
	var largo: float = _coche_soltado.medio_largo if "medio_largo" in _coche_soltado else 0.95
	var p: Vector3 = _coche_soltado.to_local(global_position)
	return absf(p.x) <= ancho + RADIO + 0.15 and absf(p.z) <= largo + RADIO + 0.15


## En el suelo y con el vehículo encima: si se mueve, lo pisa; si está quieto, se arrastra hacia fuera.
func _bajo_las_ruedas() -> void:
	var v: Vector3 = _coche_soltado.vel
	var rapidez := _plano(v).length()
	if rapidez > 1.5:
		_pisar(rapidez, _coche_soltado)
	elif not _caida_muere:
		var p: Vector3 = _coche_soltado.to_local(global_position)
		var lado: Vector3 = _coche_soltado.global_transform.basis.x.normalized() * (1.0 if p.x >= 0.0 else -1.0)
		velocity = lado * 1.5


## Las ruedas le pasan por encima (una vez por caída).
func _pisar(rapidez: float, vehiculo: Node3D) -> void:
	if _pisado:
		return
	_pisado = true
	var masa: float = Atropello.masa_total(vehiculo.masa if vehiculo != null and "masa" in vehiculo else 20.0)
	salud -= minf(rapidez * 5.0, 60.0) * masa / (masa + Atropello.MASA_INFECTADO)
	_parpadeo_rojo()
	if salud <= 0.0:
		_caida_muere = true
	_efectos_atropello(vehiculo, "pisado", rapidez, global_position + Vector3.UP * 0.2, velocity)
	if vehiculo != null and vehiculo.has_method("pisar_cuerpo"):
		vehiculo.pisar_cuerpo(rapidez)


## Lo que se manda por la red: al ponerse de pie ya no es "caido" (los invitados lo ven levantarse).
func estado_para_red() -> String:
	return "levanta" if estado == "caido" and _caida_fase == "levanta" else estado


## (invitado) El golpe se ve al momento; en unas décimas vuelve a mandar el anfitrión.
func _golpe_aqui(lanzada: Vector3, nivel: String, vehiculo: Node3D) -> void:
	_pred_t = 0.35
	_pred_vel = Vector3(lanzada.x, 0.0, lanzada.z)
	_pred_vy = 0.0
	_pred_alto = maxf(0.0, global_position.y - MundoVivo.altura(global_position))
	if nivel == "suave":
		return
	_pred_vy = 2.2 if nivel == "medio" else 4.0
	_pisado = false
	_sin_chocar_con(vehiculo)
	_empezar_a_rodar(lanzada)
	_parpadeo_rojo()


func _seguir_golpe(delta: float) -> void:
	_pred_t -= delta
	_pred_vy -= 20.0 * delta
	_pred_alto = maxf(0.0, _pred_alto + _pred_vy * delta)
	velocity = _pred_vel
	move_and_slide()
	_pred_alto += _borde()
	global_position.y = MundoVivo.altura(global_position) + _pred_alto
	if _rodando:
		_estado_visto = "caido"
		_pose_rodar(delta, _plano(velocity).length())
	else:
		_animar(delta)


func _empezar_a_rodar(hacia: Vector3) -> void:
	GestosAccion.cortar(_rig)
	if not _rodando:
		_escala = modelo.scale
	_rodando = true
	_levanta_t = 0.0
	_caida_giro = 0.0
	_caida_rumbo = atan2(-hacia.z, hacia.x) if _plano(hacia).length() > 0.5 else mirando


func _quitar_excepcion_coche() -> void:
	if _coche_soltado != null and is_instance_valid(_coche_soltado):
		remove_collision_exception_with(_coche_soltado)
		_coche_soltado.remove_collision_exception_with(self)
	_coche_soltado = null


func _fisica_caido(delta: float) -> void:
	_caida_t += delta
	var rapidez := _plano(velocity).length()
	if _caida_alto > 0.0 or _caida_vy > 0.0:
		_caida_vy -= 20.0 * delta
		_caida_alto += _caida_vy * delta
		if _caida_alto <= 0.0:
			_caida_alto = 0.0
			if not _caida_golpeado and not _caida_suave:
				# El porrazo: duele según lo rápido que iba el coche
				_caida_golpeado = true
				# (al atropellado ya le dolió el golpe del coche)
				var dano := 0.0 if _por_atropello else maxf(0.0, rapidez - 3.0) * DANO_CAIDA
				if dano > 0.5:
					salud -= dano
					_parpadeo_rojo()
					if salud <= 0.0:
						_caida_muere = true
				var ef := EfectosFisica.de(self)
				if ef:
					ef.sonar("cuerpo_golpe", global_position, clampf(0.4 + rapidez / 14.0, 0.4, 1.0), 0.85)
			if _caida_vy < -4.0 and not _caida_suave:
				_caida_vy *= -0.3  # rebota una vez
			else:
				_caida_vy = 0.0
				if _caida_fase == "aire":
					_caida_fase = "suelo"
					_caida_t = 0.0
	else:
		velocity = velocity.move_toward(Vector3.ZERO, 9.0 * delta)  # roza con el suelo
		if _caida_fase == "aire":
			_caida_fase = "suelo"
			_caida_t = 0.0
	velocity.y = 0.0
	move_and_slide()
	_caida_alto += _borde()
	global_position.y = MundoVivo.altura(global_position) + _caida_alto
	var encima := false  # ¿tiene el coche encima?
	# Ya se apartó del coche: vuelve a chocar con él (y se le puede atropellar)
	if _coche_soltado != null:
		if not is_instance_valid(_coche_soltado):
			_coche_soltado = null
		else:
			encima = _bajo_coche()
			if not encima:
				_quitar_excepcion_coche()
			elif _por_atropello and _caida_fase == "suelo":
				_bajo_las_ruedas()
	var k := 1.0 - exp(-14.0 * delta)
	if _caida_fase == "levanta":
		# Se pone de pie mirando hacia ti
		var hacia := jugador.global_position - global_position
		if _plano(hacia).length() > 0.3:
			mirando = lerp_angle(mirando, atan2(-hacia.x, -hacia.z), 1.0 - exp(-4.0 * delta))
		var dura := 0.4 if _caida_suave else 0.85
		if not _caida_suave and GestosAccion.levantarse(modelo, _rig, mirando, _caida_t, dura, delta):
			if _caida_t >= dura and _caida_alto <= 0.0:
				_terminar_caida()
			return
		var t := smoothstep(0.0, 1.0, _caida_t / dura)
		var de_pie := Transform3D(Basis(Vector3.UP, mirando) * Basis.from_scale(_escala), Vector3.ZERO)
		modelo.transform = _caida_desde.interpolate_with(de_pie, t)
		for i in 2:
			hombros[i].rotation.x = lerpf(hombros[i].rotation.x, 1.0, k)
			muslos[i].rotation.x = lerpf(muslos[i].rotation.x, 0.0, k)
			rodillas[i].rotation.x = lerpf(rodillas[i].rotation.x, 0.0, k)
		cabeza.rotation.x = lerpf(cabeza.rotation.x, 0.0, k)
		if _caida_t >= dura and _caida_alto <= 0.0:
			_terminar_caida()
		return
	var de_bala: bool = heridas != null and heridas.cae_de_bala
	if de_bala:
		heridas.posar_caida(delta)
		if not heridas.en_el_suelo():
			return
	else:
		_pose_rodar(delta, rapidez)
	if _caida_fase == "suelo" and (rapidez < 0.3 or (encima and _caida_t > 1.5)):
		if _caida_muere:
			_caida_muere = false
			morir()
		elif _caida_t > _caida_tirado and not encima:
			_caida_fase = "levanta"
			_caida_t = 0.0
			_caida_desde = modelo.transform


## Rueda de costado como un tronco, en la dirección en la que salió.
func _pose_rodar(delta: float, rapidez: float) -> void:
	var k := 1.0 - exp(-14.0 * delta)
	if rapidez > 0.6:
		_caida_giro -= clampf(rapidez * 1.8, 0.0, 14.0) * delta
	else:
		var media := TAU if GestosClip.hay() and not _caida_muere else PI  # (el clip de levantarse sale de boca arriba)
		_caida_giro = move_toward(_caida_giro, roundf(_caida_giro / media) * media, 6.0 * delta)  # queda boca arriba o boca abajo
	var eje := Vector3(sin(_caida_rumbo), 0.0, cos(_caida_rumbo))  # a lo largo del cuerpo, cruzado a la marcha
	var tumbado := Basis(Vector3.UP, _caida_rumbo) * Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, _caida_giro)
	var pose := Transform3D(tumbado * Basis.from_scale(_escala), -eje * 0.85 * _escala.y + Vector3.UP * 0.24)
	modelo.transform = modelo.transform.interpolate_with(pose, k)
	var mueve := clampf(rapidez / 4.0, 0.0, 1.0)
	for i in 2:
		hombros[i].rotation.x = lerpf(hombros[i].rotation.x, 2.7 + sin(_caida_giro * 1.3 + i * 2.0) * 0.6 * mueve, k)
		muslos[i].rotation.x = lerpf(muslos[i].rotation.x, sin(_caida_giro + i * PI) * 0.35 * mueve, k)
		rodillas[i].rotation.x = lerpf(rodillas[i].rotation.x, -0.35, k)
	cabeza.rotation.x = lerpf(cabeza.rotation.x, 0.0, k)
	tronco.rotation.x = lerpf(tronco.rotation.x, 0.0, k)


## Ya está de pie: vuelve a perseguirte.
func _terminar_caida() -> void:
	modelo.transform = Transform3D(Basis(Vector3.UP, mirando) * Basis.from_scale(_escala), Vector3.ZERO)
	if heridas:
		heridas.cae_de_bala = false
	estado = "perseguir"
	tiempo_sin_ver = 0.0
	sospecha = 100.0
	espera_golpe = 0.6
	_pos_pasos = Vector3.INF
	rumbo = Vector3.ZERO
	velocity = Vector3.ZERO
	_ir_a(jugador.global_position, true)


## Colgado del coche: el muñeco se coloca en cada fotograma donde se DIBUJA el coche (si no, vibraría).
func _process(delta: float) -> void:
	if estado != "trepado" or not is_instance_valid(coche_trepado):
		return
	var pose := _pose_trepado()
	if _trepa_t < TIEMPO_SUBIR:
		# Se encarama: del suelo a su sitio, con un saltito
		var t := smoothstep(0.0, 1.0, _trepa_t / TIEMPO_SUBIR)
		pose = _trepa_desde.interpolate_with(pose, t)
		pose.origin.y += sin(t * PI) * (0.45 if hueco_trepado == "capo" and Fisica.on("trepados_sueltan") else 0.2)
	modelo.global_transform = _carroceria(true) * pose
	# --- Brazos, piernas y cabeza
	var k := 1.0 - exp(-16.0 * delta)
	var reloj := Time.get_ticks_msec() * 0.001 + fase_paso
	var fuera: bool = Fisica.on("trepados_sueltan") and not coche_trepado.datos.abierto
	if fuera:
		_dentro = move_toward(_dentro, 1.0 if coche_trepado.ventana_rota(hueco_trepado) else 0.0, 3.0 * delta)
	var en_capo: bool = hueco_trepado == "capo" and not (fuera and coche_trepado.capo_plano)
	# El brazo que golpea se levanta mientras espera y cae de golpe; el otro se queda agarrado
	var levantado := 3.75 if en_capo else 2.7
	var agarrado := 2.95 if en_capo else 1.85
	var codo := 0.25
	if fuera:  # con el cristal sano, brazos doblados: las manos apoyan en él y no lo atraviesan
		levantado = lerpf(2.6 if en_capo else 1.3, levantado, _dentro)
		agarrado = lerpf(2.0 if en_capo else 0.6, agarrado, _dentro)
		codo = lerpf(1.3 if en_capo else 1.7, codo, _dentro)
	for i in 2:
		var brazo := agarrado + sin(reloj * 7.0 + i * 2.0) * 0.05
		if i == _brazo_golpe:
			brazo = lerpf(agarrado - 0.1, levantado, smoothstep(0.12, 0.5, _desde_golpe))
		hombros[i].rotation.x = lerpf(hombros[i].rotation.x, brazo, 1.0 - exp(-30.0 * delta))
		codos[i].rotation.x = lerpf(codos[i].rotation.x, codo, k)
		# Patalea buscando dónde apoyarse (más cuanto peor agarrado va)
		var patada := sin(reloj * (5.0 + (1.0 - agarre) * 5.0) + i * PI)
		muslos[i].rotation.x = lerpf(muslos[i].rotation.x, patada * (0.14 if en_capo else 0.3), k)
		rodillas[i].rotation.x = lerpf(rodillas[i].rotation.x, -0.2 - 0.5 * maxf(0.0, patada), k)
	tronco.rotation.x = lerpf(tronco.rotation.x, 0.32 if en_capo else -0.1, k)  # en el capó arquea la espalda para mirarte
	tronco.rotation.z = lerpf(tronco.rotation.z, sin(reloj * 3.0) * 0.08, k)
	tronco.rotation.y = lerpf(tronco.rotation.y, 0.0, k)
	cabeza.rotation.y = lerpf(cabeza.rotation.y, 0.0, k)
	cabeza.rotation.x = lerpf(cabeza.rotation.x, 0.5 if en_capo else 0.15, k)
	cabeza.rotation.z = 0.25 + sin(reloj * 4.0) * 0.15


## Postura colgado, vista desde la carrocería del coche (que mira hacia -Z).
##   - capó: boca abajo, cabeza hacia el parabrisas; las piernas se van de lado en las curvas y
##     todo el cuerpo resbala hacia delante al frenar y hacia el cristal al acelerar.
##   - costado: de cara a la puerta, colgado de la ventanilla; las piernas van arrastrando hacia atrás.
##   - detrás: echado sobre el maletero, las piernas arrastran.
func _pose_trepado() -> Transform3D:
	var coche := coche_trepado
	var ancla: Vector3 = coche.ancla_trepar(hueco_trepado)
	var v: float = coche.velocidad
	var tiembla := sin(Time.get_ticks_msec() * 0.009 + fase_paso) * 0.03
	var b: Basis
	var desliz := Vector3.ZERO
	var fuera: bool = Fisica.on("trepados_sueltan") and not coche.datos.abierto
	var hueco := "frente" if hueco_trepado == "capo" and fuera and coche.capo_plano else hueco_trepado
	match hueco:
		"frente":  # sin capó: de pie contra el parabrisas, las piernas colgando
			b = Basis(Vector3.BACK, _bam.x * 1.2 + tiembla) * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.12)
			desliz = Vector3(_bam.x * 0.4, 0.0, minf(_bam.y * 0.4, 0.0) + _dentro * 0.3)
		"capo":
			b = Basis(Vector3.UP, PI - _bam.x * 1.6 + tiembla) * Basis(Vector3.RIGHT, -(PI / 2.0 - 0.15))
			desliz = Vector3(_bam.x * 0.45, 0.0, _bam.y * 0.6)
			if fuera:
				desliz.z = minf(desliz.z, 0.04) + _dentro * 0.4
		"atras":
			var arrastra := 0.45 + clampf(v * 0.07, 0.0, 0.8) + _bam.y
			b = Basis(Vector3.BACK, _bam.x * 1.2 + tiembla) * Basis(Vector3.RIGHT, -arrastra)
			desliz = Vector3(_bam.x * 0.3, 0.0, 0.0)
		_:
			var lado := -1.0 if hueco_trepado == "izq" else 1.0
			var arrastra := clampf(v * 0.08, -0.3, 1.0) + _bam.y + tiembla
			var abre := lado * maxf(_bam.x * 1.5 * lado, -0.08)  # las piernas se abren hacia fuera, no atraviesan la puerta
			b = Basis(Vector3.BACK, abre) * Basis(Vector3.RIGHT, -arrastra) * Basis(Vector3.UP, lado * PI / 2.0)
			desliz = Vector3(-lado * _dentro * 0.2, 0.0, _bam.y * 0.25)
	return Transform3D(b * Basis.from_scale(_escala), ancla + desliz - b * Vector3(0.0, ALTO_PECHO * _escala.y, 0.0))


# ---------------------------------------------------------------- aspecto

func _animar(delta: float) -> void:
	if heridas:
		heridas.antes_de_animar()
	if _cabeza_vuelta:  # quita el giro del fotograma anterior (si no, se sumaría)
		_cabeza_vuelta = false
		cabeza.basis = _cabeza_limpia
	_animar_cuerpo(delta)
	_volver_la_cabeza(delta)
	if heridas:
		heridas.despues_de_animar(delta)


func _animar_cuerpo(delta: float) -> void:
	GestosAccion.antes(_rig)
	var rapidez := _plano(velocity).length()
	var s := 0.0
	var amplitud := clampf(rapidez / 2.0, 0.0, 1.2)
	var k := 1.0 - exp(-12.0 * delta)
	if Fisica.on("pasos"):
		# Pies que pisan de verdad (scripts/3d/zancada.gd): pasos cortos, arrastrando poco los pies
		if _zancada == null:
			_zancada = load("res://scripts/3d/zancada.gd").new()
			_zancada.persona = false
			_zancada.medir(_rig)
			if _marcha:
				_zancada.arrastra = _marcha.lado
				_zancada.renguea = _marcha.renguea
			_zancada.ciclo = fase_paso / TAU  # cada uno a su ritmo (no todos con el mismo pie)
		# Lo que se ha movido de verdad (a veces le empujan otros o se aparta sin "velocity")
		var delante := -modelo.global_basis.z
		var movido := _plano(global_position - _pos_pasos) if _pos_pasos != Vector3.INF else Vector2.ZERO
		_pos_pasos = global_position
		if movido.length() > 1.0:
			movido = Vector2.ZERO  # (teletransporte)
		var avance := movido.dot(Vector2(delante.x, delante.z).normalized())
		rapidez = movido.length() / maxf(delta, 0.001)
		_zancada.animar(delta, avance, rapidez, rapidez / 2.0, "zombi" if rapidez > 0.1 else "parado", modelo)
		fase_paso = TAU * _zancada.ciclo
		s = sin(fase_paso)
	else:
		fase_paso += rapidez * delta * 2.4
		s = sin(fase_paso)
		# Andar torpe: rodillas rígidas, una pierna arrastra, cuerpo que se balancea
		muslos[0].rotation.x = lerpf(muslos[0].rotation.x, s * 0.45 * amplitud, k)
		muslos[1].rotation.x = lerpf(muslos[1].rotation.x, -s * 0.3 * amplitud, k)
		rodillas[0].rotation.x = lerpf(rodillas[0].rotation.x, -amplitud * 0.3 * maxf(0.0, cos(fase_paso)), k)
	if _marcha:
		_marcha.aplicar(delta, _rig, fase_paso, clampf(rapidez, 0.0, 1.0),
			estado in ["perseguir", "atacar", "investigar", "horda", "romper", "acechar"], espera_golpe < ESPERA_GOLPE - 0.5)
		GestosAccion.infectado(self, _rig, delta)
		return
	tronco.rotation.z = lerpf(tronco.rotation.z, s * 0.12 * amplitud + 0.06, k)
	tronco.rotation.x = lerpf(tronco.rotation.x, -0.25 if estado == "perseguir" else -0.12, k)
	cabeza.rotation.z = 0.35 + sin(Time.get_ticks_msec() / 700.0) * 0.08
	# Brazos estirados hacia delante cuando te busca; caídos cuando pasea
	if espera_golpe < ESPERA_GOLPE - 0.5:
		var alto_brazos := 1.35 if estado in ["perseguir", "atacar", "investigar", "horda", "romper", "acechar"] else 0.25
		for i in hombros.size():
			hombros[i].rotation.x = lerpf(hombros[i].rotation.x, alto_brazos + sin(fase_paso + i) * 0.1, k)
	GestosAccion.infectado(self, _rig, delta)


func _material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


func _pieza(malla: Mesh, c: Color, pos: Vector3, padre: Node3D, escala := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = _material(c)
	mi.position = pos
	mi.scale = escala
	padre.add_child(mi)
	return mi


func _capsula(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	m.rings = 4
	return m


func _nodo(pos: Vector3, padre: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	padre.add_child(n)
	return n


var ojos: Array = []  # los ojos que brillan (el monstruo radiactivo los tiene verdes)


## Lo que lo hace infectado: ojos sin pupila que brillan, manchas de sangre, ropa rota y una boca abierta.
func _zombificar(rnd: RandomNumberGenerator) -> void:
	var sangre := _material(Color(0.4, 0.04, 0.03))
	var barato: bool = Ajustes.con_ahorro("personajes")
	if barato:
		# Con los personajes baratos, las manchas salen de unas pocas "plantillas" (siguen siendo
		# al azar, pero así muchos infectados comparten la misma malla fundida)
		rnd = RandomNumberGenerator.new()
		rnd.seed = 1000 + (semilla_aspecto if semilla_aspecto != 0 else randi()) % 8
	for n in modelo.find_children("*", "MeshInstance3D", true, false):
		match String(n.name):
			"Pupila", "BrilloOjo", "Pestanas", "Ceja":
				n.visible = false
			"Ojo":
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.95, 0.92, 0.6)
				m.emission_enabled = true
				m.emission = Color(0.9, 0.85, 0.45)
				m.emission_energy_multiplier = 1.2
				n.material_override = m
				ojos.append(n)
			"Boca", "Labios":
				n.material_override = _material(Color(0.12, 0.03, 0.03))
				n.scale.y *= 2.6  # boca abierta
	# Manchas de sangre en la camiseta y en la cara (encima de las piezas)
	var pecho := cabeza.get_parent() as Node3D
	for i in 4:
		var mancha := MeshInstance3D.new()
		mancha.mesh = _esfera_sangre() if barato else SphereMesh.new()
		mancha.material_override = sangre
		mancha.position = Vector3(rnd.randf_range(-0.14, 0.14), rnd.randf_range(-0.05, 0.25), -0.2 if i < 3 else 0.2)
		mancha.scale = Vector3(rnd.randf_range(0.07, 0.13), rnd.randf_range(0.06, 0.12), 0.03)
		pecho.add_child(mancha)
	var boca := MeshInstance3D.new()
	boca.mesh = _esfera_sangre() if barato else SphereMesh.new()
	boca.material_override = sangre
	boca.position = Vector3(rnd.randf_range(-0.05, 0.05), 0.05, -0.2)
	boca.scale = Vector3(0.06, 0.05, 0.02)
	cabeza.add_child(boca)


static var _sangre_comun: SphereMesh = null


static func _esfera_sangre() -> SphereMesh:
	if _sangre_comun == null:
		_sangre_comun = SphereMesh.new()
	return _sangre_comun


## El verde que brilla y la mota que se desprende: los mismos para todos los radiactivos (nadie los cambia).
static var _brillo_mutado: StandardMaterial3D
static var _mota_mutada: SphereMesh


## El monstruo radiactivo: más grande y encorvado, con bultos verdes que brillan por todo el cuerpo,
## un brazo enorme, ojos verdes, una luz verde alrededor y motas que se le desprenden.
func _mutar(rnd: RandomNumberGenerator) -> void:
	modelo.scale = Vector3(1.32, 1.3, 1.32)
	tronco.rotation.x = 0.28  # encorvado
	if _brillo_mutado == null:
		_brillo_mutado = StandardMaterial3D.new()
		_brillo_mutado.albedo_color = Color(0.45, 1.0, 0.25)
		_brillo_mutado.emission_enabled = true
		_brillo_mutado.emission = Color(0.4, 1.0, 0.2)
		_brillo_mutado.emission_energy_multiplier = 2.2
		_brillo_mutado.roughness = 0.2
		_mota_mutada = SphereMesh.new()
		_mota_mutada.radius = 0.025
		_mota_mutada.height = 0.05
		_mota_mutada.radial_segments = 6
		_mota_mutada.rings = 3
		_mota_mutada.material = _brillo_mutado
	var brillo := _brillo_mutado
	var sitios := [[tronco, Vector3(0.12, 0.45, 0.12)], [tronco, Vector3(-0.15, 0.3, 0.14)], [tronco, Vector3(0.05, 0.55, -0.12)],
		[tronco, Vector3(-0.1, 0.18, -0.15)], [cabeza, Vector3(0.09, 0.2, 0.04)], [cabeza, Vector3(-0.07, 0.08, 0.1)],
		[hombros[1], Vector3(0.04, -0.1, 0.03)], [codos[1], Vector3(-0.03, -0.12, 0.04)], [muslos[0], Vector3(0.05, -0.2, -0.06)]]
	if _rig.has("personaje"):
		Brotes.poner(_rig, Brotes.tipo_de(_rig))   # personajes nuevos: le salen de la piel de su cuerpo
		sitios = []
	for s in sitios:
		var bulto := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		var r := rnd.randf_range(0.045, 0.085)
		esfera.radius = r
		esfera.height = r * 2.0
		esfera.radial_segments = 10
		esfera.rings = 6
		bulto.mesh = esfera
		bulto.material_override = brillo
		bulto.position = s[1]
		s[0].add_child(bulto)
	# Brazo derecho enorme (deformado)
	hombros[1].scale = Vector3(1.6, 1.15, 1.6)
	for mi in ojos:
		mi.material_override.albedo_color = Color(0.5, 1.0, 0.3)
		mi.material_override.emission = Color(0.4, 1.0, 0.2)
		mi.material_override.emission_energy_multiplier = 3.0
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 1.3, 0)
	luz.omni_range = 4.5
	luz.light_energy = 1.3
	luz.light_color = Color(0.45, 1.0, 0.3)
	add_child(luz)
	var motas := CPUParticles3D.new()
	motas.amount = 16
	motas.lifetime = 1.6
	motas.position = Vector3(0, 1.2, 0)
	motas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motas.emission_sphere_radius = 0.4
	motas.direction = Vector3.UP
	motas.gravity = Vector3(0, 0.4, 0)
	motas.initial_velocity_min = 0.1
	motas.initial_velocity_max = 0.3
	motas.mesh = _mota_mutada
	add_child(motas)


func _construir() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.randomize()
	if semilla_aspecto != 0:
		rnd.seed = semilla_aspecto  # (online) igual en todos los ordenadores
	# El cuerpo se hace como el de Guido y los supervivientes (scripts/3d/guido_caricatura.gd),
	# con la misma forma, pero con piel verdosa, ropa sucia, sin gafas ni mochila y ojos que brillan.
	var piel := Color(0.58, 0.66, 0.5).darkened(rnd.randf_range(0.0, 0.18))  # piel verdosa
	if radiactivo:
		piel = Color(0.42, 0.55, 0.3)  # piel podrida, más verde
	var ropa: Color = [Color(0.35, 0.3, 0.45), Color(0.45, 0.35, 0.25), Color(0.5, 0.5, 0.48), Color(0.3, 0.38, 0.45), Color(0.55, 0.22, 0.2)][rnd.randi() % 5]
	var pantalon: Color = [Color(0.2, 0.22, 0.28), Color(0.3, 0.27, 0.22), Color(0.25, 0.25, 0.25)][rnd.randi() % 3]
	var mujer := rnd.randf() < 0.45
	var peinados := ["melena", "coleta", "corto", "moño"] if mujer else ["corto", "rapado", "calvo", "rizos"]
	var aspecto := {
		"sexo": "mujer" if mujer else "hombre",
		"piel": piel,
		"pelo": Color(0.15, 0.13, 0.12).lightened(rnd.randf_range(0.0, 0.45)),
		"camiseta": ropa.darkened(0.15),
		"pantalon": pantalon,
		"peinado": peinados[rnd.randi() % peinados.size()],
		"barba": "" if mujer else ["", "barba", "perilla", "bigote"][rnd.randi() % 4],
		"gafas": false,
		"mochila": false,
		"estampa": false,
		"pendientes": false,
	}
	modelo = _nodo(Vector3.ZERO, self)
	modelo.rotation.y = mirando
	var nuevo: bool = Personajes.nuevos()
	var rig: Dictionary
	if nuevo:
		var semilla: int = semilla_aspecto if semilla_aspecto != 0 else rnd.randi()
		semilla_ropa = semilla
		if semilla == RECAUDADOR.SEMILLA:
			rig = RECAUDADOR.construir(modelo)
		else:
			rig = Personajes.infectado(modelo, semilla, radiactivo)
		if Fisica.on("infectados_podridos"):
			_marcha = MarchaInfectado.new(semilla)
	else:
		rig = load("res://scripts/3d/guido_caricatura.gd").new().construir(modelo, 1, aspecto)
	_rig = rig
	cadera = rig["cadera"]
	tronco = rig["tronco"]
	cabeza = rig["cabeza"]
	muslos = [rig["muslo_izq"], rig["muslo_der"]]
	rodillas = [rig["rodilla_izq"], rig["rodilla_der"]]
	hombros = [rig["hombro_izq"], rig["hombro_der"]]
	codos = [rig["codo_izq"], rig["codo_der"]]
	if not nuevo:
		_zombificar(rnd)
	hombros[0].rotation.x = 0.25
	hombros[1].rotation.x = 0.25
	codos[0].rotation.x = 0.3
	codos[1].rotation.x = 0.3

	if radiactivo:
		_mutar(rnd)
	# R-04: de unas 70 piezas sueltas a unas 11 (ver fundir_personaje.gd)
	if not nuevo and Ajustes.con_ahorro("personajes"):
		load("res://scripts/3d/fundir_personaje.gd").fundir(modelo, rig.values())

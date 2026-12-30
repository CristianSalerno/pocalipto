extends "res://scripts/3d/superviviente_3d.gd"
## Gente de una ALDEA (AL-01). Es un superviviente como los demás (hablar, regalar, cambiar, online), pero:
## no huye de los infectados (los pelea), se queda por su puesto y, si te metes con uno, responden todos.
## La aldea (scripts/3d/aldea_3d.gd) lleva la cuenta de cómo te tratan.

const DEFENSA := 9.0  # siempre pelean contra los infectados que se acerquen así
const DEFENSA_AMIGOS := 25.0  # si les caes bien, salen a buscarlos

const Gestos := preload("res://scripts/3d/aldea_gestos.gd")

var aldea: Node3D  # (en un invitado, null: aquí solo es un muñeco)
var escala := 1.0
var _ficha := {}
var _lleva := {}  # lo que tiene en las manos, la boca y la espalda (aldea_gestos.gd)
var _cruce := 0.0  # 0 = brazos sueltos, 1 = cruzados
var _enemigo: Node3D
var _t_enemigo := 0.0
var _t_atasco := 0.0


func _leer_datos() -> void:
	super()
	for p in load("res://datos/supervivientes.gd").todos():
		if p["nombre"] == nombre:
			_ficha = p
			escala = p.get("escala", 1.0)


func _crear_modelo() -> void:
	super()
	modelo.scale = Vector3.ONE * escala
	_lleva = Gestos.equipar(modelo, rig, _ficha)


func _ready() -> void:
	super()
	etiqueta.position.y *= escala
	burbuja.position.y *= escala


func _physics_process(delta: float) -> void:
	if herido or cargado_por != null:  # en el suelo o al hombro de alguien: ni pelea ni pasea (CG-01)
		Gestos.mostrar(_lleva, false)
		super(delta)
		return
	if mundo == null or muerto or remoto or aliado:
		super(delta)
		return
	_recibir_mordiscos(delta)
	if muerto:
		return
	salud = minf(100.0, salud + RECUPERA_POR_SEGUNDO * delta * 0.5)
	if furia <= 0.0 and estado != "hablando":
		var e := _a_quien_pego(delta)
		if e:
			espera_ruta -= delta
			espera_golpe -= delta
			var v := _pelear(e, delta)
			_moverse(v, delta)
			_animar(v)
			return
		if estado == "pelear":
			estado = "rebuscar"
			pausa = 1.0
	if estado == "pasear":  # caminando contra algo: que elija otro sitio
		_t_atasco = _t_atasco + delta if Vector2(velocity.x, velocity.z).length() < 0.3 else 0.0
		if _t_atasco > 1.5:
			_t_atasco = 0.0
			ruta.clear()
	super(delta)


func _a_quien_pego(delta: float) -> Node3D:
	_t_enemigo -= delta
	if is_instance_valid(_enemigo) and not _enemigo.is_in_group("enemigos"):
		_enemigo = null
	if _t_enemigo <= 0.0:
		_t_enemigo = randf_range(0.25, 0.4)
		_enemigo = null
		var mejor := DEFENSA_AMIGOS if aldea and (aldea.son_amigos() or aldea.alarma > 0.0) else DEFENSA
		for e in get_tree().get_nodes_in_group("enemigos"):
			var d := global_position.distance_to(e.global_position)
			if d < mejor and _es_peligro(e) and origen.distance_to(e.global_position) < 45.0:
				mejor = d
				_enemigo = e
	return _enemigo if is_instance_valid(_enemigo) else null


## (para lo que hace un superviviente: no huye de ninguno; herido en el suelo sí le importan)
func _infectado_cerca() -> Node3D:
	return super() if herido else null


## Un superviviente amenazado se va corriendo; esta gente no.
func huir_de_ti() -> void:
	if remoto:
		super()
		return
	enfadado = true
	atacar(jugador)
	if aldea:
		aldea.ofendida()


func atacar(a_quien: Node3D) -> void:
	jugador = a_quien
	trabajo = {}
	ruta.clear()
	furia = 20.0


func recibir_golpe(dano: float, desde: Vector3, quien: Node3D = null) -> void:
	super(dano, desde, quien)
	if aldea and not remoto:
		aldea.ofendida()


func _saludar_si_llegas(cerca_jugador: float) -> void:
	if _lejos_antes and cerca_jugador < 6.0 and not enfadado and presentacion != "" and not estado in ["huir", "hablando"]:
		_lejos_antes = false
		decir(presentacion, 3.0)
		if confianza >= 40:
			_saludo = 1.6
			Red.extra.gente.gesto(self, "saludo")
		return
	super(cerca_jugador)


func _sitio_libre_cerca(centro: Vector3, radio: int) -> Vector3:
	if aldea == null:
		return super(centro, radio)
	for intento in 12:
		var p := centro + Vector3(randf_range(-radio, radio), 0, randf_range(-radio, radio))
		if aldea.libre(p):
			return p
	return global_position


## De pie en su puesto (un superviviente rebusca y se esconde agachado).
func _animar(velocidad: float) -> void:
	var de_verdad := estado
	if estado in ["rebuscar", "esconderse"]:
		estado = "en_su_puesto"
	Gestos.mostrar(_lleva, true)
	Gestos.antes(rig, _lleva)
	var cruza: bool = _lleva.get("pose") == "cruzados" and velocidad < 0.2 and _golpe <= 0.0 and _saludo <= 0.0 and _susto <= 0.0 and _alegria <= 0.0 and not estado in ["hablando", "pelear"]
	super(velocidad)
	estado = de_verdad
	var golpe := sin((1.0 - _golpe / 0.35) * PI) if _golpe > 0.0 else 0.0
	_cruce = move_toward(_cruce, 1.0 if cruza else 0.0, get_physics_process_delta_time() * 3.0)
	Gestos.cruzar(modelo, rig, _lleva, Time.get_ticks_msec() / 1000.0, smoothstep(0.0, 1.0, _cruce))
	Gestos.posar(modelo, rig, _lleva, Time.get_ticks_msec() / 1000.0 + escala * 7.0 + origen.x, golpe, _saludo > 0.0 or _susto > 0.0)


## En la cama no se lleva el fusil.
func _postura_dormido() -> void:
	super()
	Gestos.mostrar(_lleva, false)


## Al caer suelta lo que lleva en las manos.
func _morir() -> void:
	Gestos.mostrar(_lleva, false)
	super()

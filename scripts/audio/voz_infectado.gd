extends Node3D
## VOZ DE UN INFECTADO (sonido vivo, lote 9). SonidoVivo se la cuelga a cada infectado (grupo "enemigos").
## Mira lo que hace su infectado (estado, salud, golpes) y suena según eso, siempre desde su cabeza:
##   quieto (respira y gruñe bajito) · deambula (gemidos) · alerta (olfatea, gruñido de duda)
##   te vio (grito, una vez) · persigue (gruñidos rabiosos seguidos) · ataca (con cada zarpazo)
##   come (algunos, cuando se paran: masticar y desgarrar) · herido (con cada golpe) · muere (una vez)
## Cada infectado tiene su propio tono de voz (más grave o más agudo), y el radiactivo es más grave.
## Detrás de una pared se oye apagado. Sus pasos arrastrados se oyen de cerca, según el suelo.

# Cada cuánto vuelve a sonar según lo que hace: [mínimo, máximo] en segundos
const CADA := {"quieto": [6.0, 14.0], "deambula": [4.0, 11.0], "alerta": [2.5, 6.0], "persigue": [1.4, 3.2],
		"come": [1.5, 3.5]}
# Qué tan importante es cada sonido (uno no corta a otro más importante)
const PRIORIDAD := {"quieto": 0, "deambula": 0, "come": 0, "alerta": 1, "persigue": 2, "ataca": 3, "herido": 4,
		"te_vio": 5, "muere": 6}
const Reales := preload("res://scripts/audio/zombis_reales.gd")
const LEJOS := 30.0  # más lejos no se molesta en sonar (antes 45: se oían infectados que no estaban cerca)

var infectado: Node3D
var tono := 1.0
var comilon := false  # algunos, cuando se paran, se ponen a comer
var _voz: AudioStreamPlayer3D
var _prioridad_actual := -1
var _espera := 0.0
var _estado_antes := ""
var _salud_antes := 100.0
var _golpe_antes := 0.0
var _muerto := false
var _ultimo_grito := -100.0
var _paso_contado := 0
var _espera_pared := 0.0
var _base_db := 0.0
var _t := 0.0
var _sin_mirar := 0.0
var _descanso := 0.0
var _alcance := 0.0
var _espera_alcance := 0.0


func _ready() -> void:
	infectado = get_parent()
	var semilla: int = infectado.get("semilla_aspecto") if infectado.get("semilla_aspecto") else infectado.get_instance_id()
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash(semilla)
	tono = rnd.randf_range(0.82, 1.15)
	if infectado.get("radiactivo"):
		tono *= 0.8
	comilon = rnd.randf() < 0.3
	position = Vector3(0, 1.55, 0)
	_voz = SonidoVivo.crear_emisor(self, &"Zombis", 25.0)
	_voz.finished.connect(func(): _prioridad_actual = -1)
	_espera = rnd.randf_range(1.0, 8.0)  # que no arranquen todos a la vez
	_salud_antes = infectado.get("salud")


func _process(delta: float) -> void:
	# Lejos no suena nada: descansa un rato (menos cuanto más cerca, para que nunca llegue tarde)
	_sin_mirar += delta
	if _sin_mirar < _descanso and not _voz.playing:
		return
	if _sin_mirar < 0.05 and Ajustes.con_ahorro("fuera_a_saltos"):
		return  # (31/12) veinte veces por segundo alcanza para oírlo a tiempo
	delta = _sin_mirar
	_sin_mirar = 0.0
	var sv := SonidoVivo
	if sv.raiz == null or get_tree().paused:
		return
	_t += delta
	var activo := sv.on("voces_zombi")
	var distancia: float = global_position.distance_to(sv.cabeza())
	var lejos := distancia > LEJOS
	if sv.on("zombis_reales"):
		if distancia <= Reales.CAZANDO:
			_mirar_alcance(0.2 if infectado.get("estado") != _estado_antes else delta)
		else:
			_alcance = 0.0
		lejos = distancia > _alcance
		if lejos and _voz.playing:
			_voz.stop()  # se fue lejos o hay una pared: no queda sonando
			_prioridad_actual = -1
	# (a 40 m/s, lo más rápido que te puedes acercar)
	_descanso = clampf((distancia - LEJOS) / 40.0, 0.0, 0.5) if lejos and Ajustes.con_ahorro("calculo_fino") else 0.0
	# Muere: una vez, y nada más
	if infectado.get("muriendo"):
		if not _muerto:
			_muerto = true
			if activo and not lejos:
				_sonar("muere", 3.0)
		return
	var estado: String = infectado.get("estado")
	var salud: float = infectado.get("salud")
	var golpe: float = infectado.get("espera_golpe")
	if activo and not lejos:
		if estado in ["perseguir", "atacar"] and not _estado_antes in ["perseguir", "atacar", "romper", ""] and _t - _ultimo_grito > 8.0:
			_ultimo_grito = _t
			_sonar("te_vio", 5.0, 40.0)
		elif salud < _salud_antes - 0.5:
			_sonar("herido", 2.0)
		elif golpe > _golpe_antes + 0.5 and estado in ["atacar", "romper", "trepado"]:
			if not _pide("ataca"):
				_sonar("ataca", 2.0)
	_salud_antes = salud
	_golpe_antes = golpe
	_estado_antes = estado
	# Lo de siempre, cada tanto según lo que hace
	_espera -= delta
	if estado in ["esconderse", "escondido", "falso_muerto"]:
		_espera = 1.0  # callado: si no, se delata
		if _voz.playing:
			_voz.stop()
	if _espera <= 0.0:
		var que := _que_dice(estado)
		var rango: Array = CADA.get(que, [5.0, 10.0])
		_espera = randf_range(rango[0], rango[1])
		if activo and not lejos and not _pide(que):
			_sonar(que, 0.0 if que != "persigue" else 2.0)
	# Detrás de una pared, apagado (se revisa mientras suena, porque se mueve)
	if _voz.playing:
		_espera_pared -= delta
		if _espera_pared <= 0.0:
			_espera_pared = 0.3
			sv.tapar_si_pared(_voz, _base_db)
	_pasos(activo and not lejos)


## Hasta dónde se oye ahora (se revisa cinco veces por segundo, solo de cerca).
func _mirar_alcance(delta: float) -> void:
	_espera_alcance -= delta
	if _espera_alcance <= 0.0:
		_espera_alcance = 0.2
		_alcance = Reales.alcance(infectado)
		if _voz.playing:
			_voz.max_distance = _alcance


func _que_dice(estado: String) -> String:
	match estado:
		"perseguir", "atacar", "romper", "horda", "trepado", "abrazo", "pierna", "ladron":
			return "persigue"
		"caido":
			return "alerta"
		"investigar":
			return "alerta"
	if infectado.get("pausa") > 0.0:
		return "come" if comilon else "quieto"
	return "deambula"


func _sonar(que: String, volumen_db: float, alcance := 25.0) -> void:
	var p: int = PRIORIDAD.get(que, 0)
	if _voz.playing and p < _prioridad_actual:
		return
	if not SonidoVivo.voces_leidas():
		return  # (solo los primeros segundos de la partida)
	var s := SonidoVivo.uno("zombi/" + que)
	if s == null:
		return
	_prioridad_actual = p
	_base_db = volumen_db + randf_range(-2.0, 1.0) - (4.0 if que in ["quieto", "come"] else 0.0)
	_voz.stream = s
	# Por cercanía: fuerte de cerca y se apaga rápido; pasado el alcance no se oye nada.
	# (Sale del infectado: izquierda / derecha según dónde está, ver SonidoVivo.crear_emisor)
	_voz.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	_voz.unit_size = alcance / 5.0
	_voz.max_distance = alcance
	if SonidoVivo.on("zombis_reales"):
		_voz.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		_voz.unit_size = 4.0
		_voz.max_distance = _alcance  # 15 m tranquilo, 25 cazando, y mucho menos con una pared
	_voz.pitch_scale = tono * randf_range(0.95, 1.05)
	SonidoVivo.tapar_si_pared(_voz, _base_db)
	_espera_pared = 0.3
	_voz.play()


## A veces, en vez de gruñir, pide una moneda (scripts/modulos/limosna.gd decide cuándo y qué).
func _pide(que: String) -> bool:
	var m: Node = infectado.get("mundo")
	var limosna: Node = m.modulo("limosna") if m and m.has_method("modulo") else null
	return limosna != null and limosna.ofrecer(infectado, self, que)


## Una frase con su propia voz. false si estaba con algo más importante (un grito, un quejido).
func decir(s: AudioStream, volumen_db: float, alcance: float) -> bool:
	if not SonidoVivo.on("voces_zombi") or (_voz.playing and _prioridad_actual > 3):
		return false
	_prioridad_actual = 3
	_base_db = volumen_db
	_voz.stream = s
	_voz.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	_voz.unit_size = alcance / 4.0
	_voz.max_distance = minf(alcance, maxf(_alcance, 1.0)) if SonidoVivo.on("zombis_reales") else alcance
	_voz.pitch_scale = randf_range(0.96, 1.04)  # (el tono ya viene en la grabación: hay cuatro)
	SonidoVivo.tapar_si_pared(_voz, _base_db)
	_espera_pared = 0.3
	_voz.play()
	return true


## Pasos arrastrados, solo de cerca (12 m): se oyen venir antes de verlos.
func _pasos(activo: bool) -> void:
	var cuenta := floori(float(infectado.get("fase_paso")) / PI)
	if cuenta == _paso_contado:
		return
	_paso_contado = cuenta
	if not activo or not SonidoVivo.on("pasos_suelo"):
		return
	if infectado.global_position.distance_to(SonidoVivo.cabeza()) > 12.0:
		return
	var rapido: bool = infectado.get("estado") in ["perseguir", "atacar", "horda"]
	SonidoVivo.paso(infectado.global_position, 0.35 if rapido else 0.2, 0.85, &"Zombis")

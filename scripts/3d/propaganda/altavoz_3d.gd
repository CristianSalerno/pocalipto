extends Node3D
## ALTAVOZ DE LA CALLE: cada tanto suelta una sintonía y un anuncio del partido. Lo oyen los
## infectados y van a ver qué es. Con E (la caja del poste) se apaga o se enciende: encenderlo suena
## enseguida, así que sirve para llevárselos a otro lado. A tiros se calla para siempre.

const Afiches = preload("res://scripts/3d/propaganda/afiches.gd")
const SINTONIA := preload("res://assets/audio/radio/sintonia_calle.ogg")
const CLIC := preload("res://assets/audio/sfx/luz_clic.wav")
const CADA := [80.0, 170.0]  # segundos entre anuncios
const ALCANCE := 34.0  # metros a los que se oye bien
const RUIDO := 26.0  # metros a los que atrae infectados
const AGUANTA := 2  # balazos hasta romperse

var emisora: CanvasLayer
var mundo: Node3D
var encendido := true
var balazos := 0
var _espera := 30.0
var _fase := 0  # 0 callado · 1 sintonía · 2 anuncio
var _anuncio := {}
var _voz: AudioStreamPlayer3D
var _clic: AudioStreamPlayer3D
var _palanca: Node3D
var _bocinas: Array[Node3D] = []


func _ready() -> void:
	add_to_group("interactuables")
	var m := Afiches.modelo(self, "altavoz")
	_palanca = m.find_child("palanca*", true, false)
	for b in ["bocina_a*", "bocina_b*"]:
		var n: Node3D = m.find_child(b, true, false)
		if n:
			_bocinas.append(n)
	_voz = SonidoVivo.crear_emisor(self, &"Radio", ALCANCE)
	_voz.position = Vector3(0, 5, 0)
	_clic = SonidoVivo.crear_emisor(self, &"Pasos", 10.0)
	_clic.stream = CLIC
	_clic.pitch_scale = 0.7
	_clic.position = Vector3(0, 1.4, 0.16)
	_espera = randf_range(15.0, 60.0)
	_mostrar()


func _process(delta: float) -> void:
	if not encendido or rota():
		return
	_espera -= delta
	if _espera > 0.0:
		return
	match _fase:
		0:
			if global_position.distance_to(SonidoVivo.cabeza()) > 60.0 or emisora.get("_calle_t") > 0.0:
				_espera = 4.0  # nadie que lo oiga, o ya está hablando otro
				return
			_decir(SINTONIA, "", 2.6)
			_fase = 1
		1:
			_anuncio = emisora.anuncio_de_calle()
			var s: AudioStream = load(_anuncio.ruta)
			_decir(s, _anuncio.texto, s.get_length() + 0.6)
			_fase = 2
		2:
			_fase = 0
			_espera = randf_range(CADA[0], CADA[1])


func _decir(s: AudioStream, texto: String, dura: float) -> void:
	_voz.stream = s
	SonidoVivo.tapar_si_pared(_voz, 3.0)
	_voz.play()
	_espera = dura
	mundo.energia_mundo.ruido(global_position, RUIDO)
	if texto != "" and global_position.distance_to(SonidoVivo.cabeza()) < ALCANCE:
		emisora.subtitulo_calle(texto, dura)


func rota() -> bool:
	return balazos >= AGUANTA


func texto_accion() -> String:
	if rota():
		return ""
	return "silence the loudspeaker" if encendido else "turn on the loudspeaker (attracts zombies)"


func usar(_principal) -> void:
	if rota():
		return
	encendido = not encendido
	_fase = 0
	_espera = 1.2  # recién encendido, habla enseguida
	if not encendido:
		_callar()
	_clic.play()
	_mostrar()


## Un balazo en el poste o en las bocinas (scripts/3d/armas/disparos.gd).
func recibir_bala(_punto: Vector3) -> void:
	if rota():
		return
	balazos += 1
	_mostrar()
	if rota():
		_callar()
		mundo.mostrar_mensaje("The voice of the people has stopped. The people can now think.", 3.5)


func poner_estado(p_encendido: bool, p_balazos: int) -> void:
	encendido = p_encendido
	balazos = p_balazos
	_mostrar()


func _callar() -> void:
	if _voz.playing:
		emisora.subtitulo_calle("", 0.0)
	_voz.stop()
	_fase = 0


func _mostrar() -> void:
	if _palanca:
		_palanca.rotation.x = 0.6 if encendido else -0.6
	for i in _bocinas.size():
		if balazos > i:  # la bocina rota cuelga del cable
			_bocinas[i].rotation = Vector3(1.25, 0.3, 0.5 - i)

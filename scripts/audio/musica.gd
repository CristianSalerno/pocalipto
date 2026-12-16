extends Node
## Banda sonora compartida: un tema por escena, con fundido al cambiar de modo.
## El volumen general de Ajustes se sigue aplicando mediante el bus Master.

const ESCENA_MENU := "res://escenas/menu_principal.tscn"
const ESCENA_MUNDO := "res://escenas/mundo_3d.tscn"
const TEMA_MENU: AudioStreamOggVorbis = preload("res://assets/audio/amanece_el_oxido.ogg")
const TEMA_MUNDO: AudioStreamOggVorbis = preload("res://assets/audio/la_ciudad_se_apaga.ogg")
const DURACION_FUNDIDO := 1.15
const VOLUMEN_MENU := 0.62
const VOLUMEN_MUNDO := 0.36
const SILENCIO_DB := -80.0

var _tema_menu: AudioStreamPlayer
var _tema_mundo: AudioStreamPlayer
var _actual: AudioStreamPlayer
var _fundido: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tema_menu = _crear_reproductor(TEMA_MENU, "TemaMenu")
	_tema_mundo = _crear_reproductor(TEMA_MUNDO, "TemaMundo")
	get_tree().scene_changed.connect(_al_cambiar_escena)
	_al_cambiar_escena()


func _crear_reproductor(tema: AudioStreamOggVorbis, nombre: String) -> AudioStreamPlayer:
	var pista := tema.duplicate() as AudioStreamOggVorbis
	pista.loop = true
	var reproductor := AudioStreamPlayer.new()
	reproductor.name = nombre
	reproductor.stream = pista
	reproductor.volume_db = SILENCIO_DB
	reproductor.bus = &"Master"
	add_child(reproductor)
	return reproductor


func _al_cambiar_escena() -> void:
	var escena := get_tree().current_scene
	if escena == null:
		return
	match escena.scene_file_path:
		ESCENA_MENU:
			_cambiar_tema(_tema_menu, VOLUMEN_MENU)
		ESCENA_MUNDO:
			_cambiar_tema(_tema_mundo, VOLUMEN_MUNDO)
		_:
			_cambiar_tema(null, 0.0)


func _cambiar_tema(siguiente: AudioStreamPlayer, volumen: float) -> void:
	if _actual == siguiente:
		return
	_actual = siguiente
	if _fundido != null and _fundido.is_running():
		_fundido.kill()
	if siguiente != null and not siguiente.playing:
		siguiente.volume_db = SILENCIO_DB
		siguiente.play()

	_fundido = create_tween().set_parallel(true)
	for reproductor: AudioStreamPlayer in [_tema_menu, _tema_mundo]:
		if not reproductor.playing:
			continue
		var destino := volumen if reproductor == siguiente else 0.0
		_fundido.tween_method(
			_fijar_volumen.bind(reproductor),
			db_to_linear(reproductor.volume_db),
			destino,
			DURACION_FUNDIDO
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fundido.chain().tween_callback(_detener_inactivos)


func _fijar_volumen(amplitud: float, reproductor: AudioStreamPlayer) -> void:
	reproductor.volume_db = maxf(linear_to_db(maxf(amplitud, 0.0001)), SILENCIO_DB)


func _detener_inactivos() -> void:
	for reproductor: AudioStreamPlayer in [_tema_menu, _tema_mundo]:
		if reproductor != _actual:
			reproductor.stop()

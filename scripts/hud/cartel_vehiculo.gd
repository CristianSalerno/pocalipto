extends Control
## CARTEL DEL VEHÍCULO: al subirte a uno, a la izquierda sale grande el logo de su
## marca con el modelo; a los pocos segundos se achica y se va abajo a la izquierda, donde queda
## mientras lo manejas. Al bajarte desaparece. Los logos (assets/marcas/<clave>.png) los hace
## tools/marcas/hacer_marcas.py (ya llevan el nombre del modelo).

const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const CARPETA := "res://assets/marcas/"
const SEGUNDOS := 3.5  # lo que dura grande
const LOGO := Vector2(256, 128)
const ESCALA_CHICO := 0.5
const DESDE := 24.0  # entra deslizándose desde la izquierda

var mundo: Node
var sitio_grande := Vector2.ZERO  # los dos sitios los pone hud_papel.gd
var sitio_chico := Vector2.ZERO   # (esquina de abajo a la izquierda del cartel ya achicado)
var chico := 0.0  # 0 = grande arriba, 1 = achicado en la esquina
var _coche: Node = null
var _ruta := ""  # el logo que se está cargando
var _logo: TextureRect
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = LOGO + Vector2(12, 8)
	modulate.a = 0.0
	visible = false
	var fondo := Panel.new()
	fondo.name = "Fondo"
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.add_theme_stylebox_override("panel", Estilo.caja_mancha(8, 0))
	fondo.size = size
	add_child(fondo)
	_logo = TextureRect.new()
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.position = Vector2(6, 4)
	_logo.size = LOGO
	add_child(_logo)


func _process(_delta: float) -> void:
	var coche: Node = mundo.get("coche_actual") if mundo else null
	if coche != _coche:
		_coche = coche
		_ruta = ""
		if coche:
			_pedir(coche)
		elif visible:
			_irse()
	if visible:
		scale = Vector2.ONE * lerpf(1.0, ESCALA_CHICO, chico)
		position = sitio_grande.lerp(sitio_chico - Vector2(0, size.y * ESCALA_CHICO), chico)
	if _ruta != "":
		var estado := ResourceLoader.load_threaded_get_status(_ruta)
		if estado == ResourceLoader.THREAD_LOAD_LOADED:
			_logo.texture = ResourceLoader.load_threaded_get(_ruta)
			_ruta = ""
			_mostrar()
		elif estado != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_ruta = ""


## El logo se carga aparte, para que subirse no dé un tirón.
func _pedir(coche: Node) -> void:
	var ruta := CARPETA + String(coche.modelo) + ".png"
	if ResourceLoader.exists(ruta) and ResourceLoader.load_threaded_request(ruta) == OK:
		_ruta = ruta


func _mostrar() -> void:
	if _tween:
		_tween.kill()
	visible = true
	chico = 0.0
	modulate.a = 0.0
	for hijo in get_children():
		hijo.set_meta("x", hijo.get_meta("x", hijo.position.x))
		hijo.position.x = hijo.get_meta("x") - DESDE
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	for hijo in get_children():
		_tween.tween_property(hijo, "position:x", hijo.get_meta("x"), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_interval(SEGUNDOS)
	_tween.chain().tween_property(self, "chico", 1.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _irse() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, Estilo.SEGUNDOS_IRSE)
	_tween.tween_callback(func(): visible = false)

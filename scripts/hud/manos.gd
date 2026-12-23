extends Control
## MANOS Y MOCHILA (HUD nuevo, abajo a la derecha).
##   - Pistola, linterna y pala: su icono solo aparece mientras la llevas fuera / encendida.
##   - Mochila: icono + huecos y peso, solo unos segundos cuando cambia lo que llevas,
##     o siempre si vas casi lleno (entonces en amarillo).
##   - En modo desarrollo (menú F2 con algo activado) además, en chiquito: "H: keys · Map no. N".
## Todo se alinea a la derecha y aparece/desaparece con fundido.

const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const Iconos = preload("res://scripts/hud/iconos_tinta.gd")

const ICONO := 22.0
const PASO := 32.0
const SEGUNDOS_MOCHILA := 3.5

var mundo: Node
var semilla := -1  # número del mapa (solo se enseña en modo desarrollo)
var _cosas := {"pistola": 0.0, "linterna": 0.0, "pala": 0.0, "mochila": 0.0}  # alfa de cada una
var _lleva := {"pistola": false, "linterna": false, "pala": false}
var _texto_mochila := ""
var _balas := ""  # "12 / 15": las del cargador y las de repuesto (vacío = sin arma)
var _sin_balas := false
var _mochila_llena := false
var _mochila_hasta := -1.0
var _dev := ""  # línea de desarrollo ("" = no se ve)
var _tiempo := 0.0
var _fuente: Font
var _fondo: StyleBoxFlat
var _sucio := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuente = Estilo.fuente(Estilo.FUENTE_HUD)
	_fondo = Estilo.caja_mancha(12, 0)
	size = Vector2(360, 64)


## Lo llama el HUD cada fotograma con lo que llevas en las manos.
func poner_manos(pistola: bool, linterna: bool, pala: bool) -> void:
	_lleva["pistola"] = pistola
	_lleva["linterna"] = linterna
	_lleva["pala"] = pala


## Balas del arma que llevas. Se avisa en amarillo cuando quedan pocas.
func poner_balas(texto: String, pocas: bool) -> void:
	if texto != _balas or pocas != _sin_balas:
		_balas = texto
		_sin_balas = pocas
		_sucio = true


## Lo llama el HUD cuando cambia la mochila.
func mochila_cambiada(mochila: Node) -> void:
	var texto := "%d/%d · %.1f kg" % [mochila.huecos_usados(), mochila.HUECOS, mochila.peso_total()]
	if mochila.infinito:
		texto = "∞ (debug)"
	_mochila_llena = not mochila.infinito and (mochila.peso_total() >= mochila.peso_maximo() * 0.85 or mochila.huecos_usados() >= mochila.HUECOS - 1)
	if texto != _texto_mochila:
		if _texto_mochila != "":  # (al empezar la partida no hace falta enseñarla)
			_mochila_hasta = _tiempo + SEGUNDOS_MOCHILA
		_texto_mochila = texto
		_sucio = true


func _process(delta: float) -> void:
	_tiempo += delta
	# Modo desarrollo: lo mira en el menú F2 (scripts/menu_depuracion.gd)
	var dev := ""
	var dep = mundo.get("depuracion") if mundo else null
	if dep and dep.has_method("activo") and dep.activo():
		dev = ("Create: buttons" if Ajustes.usando_mando else "H: keys") + ("  ·  Map no. %d" % semilla if semilla >= 0 else "")
	if dev != _dev:
		_dev = dev
		_sucio = true
	var metas := {
		"pistola": 1.0 if _lleva["pistola"] else 0.0,
		"linterna": 1.0 if _lleva["linterna"] else 0.0,
		"pala": 1.0 if _lleva["pala"] else 0.0,
		"mochila": 1.0 if (_mochila_llena or _tiempo < _mochila_hasta) else 0.0,
	}
	for k in _cosas:
		var antes: float = _cosas[k]
		var vel := 1.0 / (Estilo.SEGUNDOS_APARECER if metas[k] > antes else Estilo.SEGUNDOS_IRSE)
		_cosas[k] = move_toward(antes, metas[k], delta * vel)
		if _cosas[k] != antes:
			_sucio = true
	if _mochila_llena and _cosas["mochila"] > 0.0:
		_sucio = true  # (late en amarillo)
	if _sucio:
		_sucio = false
		queue_redraw()


func _draw() -> void:
	var y := size.y - 6.0 - ICONO * 0.5
	# Primero se mide (de derecha a izquierda), luego la mancha de fondo y encima los iconos
	var piezas := []  # [x, tipo, alfa]
	var x := size.x
	for k in ["linterna", "pistola", "pala"]:
		var a: float = _cosas[k]
		if a > 0.01:
			var ancho := PASO
			if k == "pistola" and _balas != "":
				ancho += _fuente.get_string_size(_balas, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 6.0
			x -= ancho * a
			piezas.append([x, k, a])
	var a_m: float = _cosas["mochila"]
	var w_m := _fuente.get_string_size(_texto_mochila, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	if a_m > 0.01:
		x -= (w_m + 10.0 + PASO) * a_m
		piezas.append([x, "mochila", a_m])
	if size.x - x > 4.0:
		draw_style_box(_fondo, Rect2(x - 6.0, y - ICONO * 0.5 - 6.0, size.x - x + 6.0, ICONO + 12.0))
	for p in piezas:
		var px: float = p[0]
		var a: float = p[2]
		var centro := Vector2(px + PASO * 0.5, y)
		match p[1]:
			"pala":
				Iconos.dibujar(self, "pala", centro, ICONO, Color(Estilo.TINTA_CLARA, a))
			"linterna":
				draw_circle(centro + Vector2(9.0, 0.0), 6.0, Color(1.0, 0.92, 0.5, 0.3 * a))  # encendida: brillo
				Iconos.dibujar(self, "svg:linterna", centro, ICONO, Color(1, 1, 1, a))
			"mochila":
				var col := Estilo.AVISO if _mochila_llena else Estilo.TINTA_CLARA
				if _mochila_llena:
					col = col.lerp(Estilo.TINTA_CLARA, 0.5 + 0.5 * sin(_tiempo * 4.0))
				Iconos.dibujar(self, "svg:mochila", centro, ICONO, Color(1, 1, 1, a))
				_texto(Vector2(px + PASO, y + 5.0), _texto_mochila, 14, Color(col, a))
			_:
				Iconos.dibujar(self, "svg:" + str(p[1]), centro, ICONO, Color(1, 1, 1, a))
				_texto(Vector2(px + PASO, y + 5.0), _balas, 14, Color(Estilo.AVISO if _sin_balas else Estilo.TINTA_CLARA, a))
	if _dev != "":
		var w := _fuente.get_string_size(_dev, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		_texto(Vector2(size.x - w - 4.0, y - ICONO * 0.5 - 12.0), _dev, 13, Estilo.TINTA_TENUE)


func _texto(p: Vector2, s: String, tam: int, col: Color) -> void:
	draw_string(_fuente, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.6 * col.a))
	draw_string(_fuente, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)

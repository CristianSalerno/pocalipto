extends CanvasLayer
## La versión del juego, siempre a la vista abajo a la derecha (menú y partida): así cualquier captura
## o video de un beta tester dice con qué versión se hizo. Flota despacito y casi no tapa.
## El número sale de application/config/version (project.godot) y el nombre, de NOMBRE.

const NOMBRE := "Five-Year Plan"
const OPACIDAD := 0.42
const MARGEN := Vector2(16, 10)

var _texto: Label
var _t := 0.0


## "0.4.0-alpha+abc123" -> "Alpha 0.4"
static func numero_corto() -> String:
	var v := String(ProjectSettings.get_setting("application/config/version", "dev"))
	var partes := v.get_slice("+", 0).split("-")
	var n := partes[0].trim_suffix(".0")
	return "%s %s" % [partes[1].get_slice(".", 0).capitalize(), n] if partes.size() > 1 else n


func _ready() -> void:
	name = "VersionVisible"
	layer = 127  # por encima del juego y de los menús; el contador de fps va en la 128
	process_mode = Node.PROCESS_MODE_ALWAYS  # también en pausa
	_texto = Label.new()
	_texto.text = "POCALIPTO  %s  “%s”" % [numero_corto(), NOMBRE]
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_texto.add_theme_font_size_override("font_size", 15)
	_texto.add_theme_color_override("font_color", Color(0.96, 0.91, 0.78))
	_texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_texto.add_theme_constant_override("outline_size", 3)
	add_child(_texto)


var _espera := 0.0

func _process(delta: float) -> void:
	_t += delta
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.1 if Ajustes.con_ahorro("guiones_justos") else 0.0
	var hueco := _texto.get_viewport_rect().size - _texto.size - MARGEN
	_texto.position = hueco + Vector2(sin(_t * 0.45) * 3.0, sin(_t * 0.8) * 2.5)
	_texto.modulate.a = OPACIDAD + sin(_t * 0.6) * 0.06

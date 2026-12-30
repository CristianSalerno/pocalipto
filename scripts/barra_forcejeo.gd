extends Control
## BARRA DEL FORCEJEO: sale solo mientras un infectado te tiene agarrado (scripts/modulos/astucia.gd).
## Al llenarse, te lo sacas de encima.

const ANCHO := 220.0

var astucia: Node
var _visto := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(ANCHO, 40)
	visible = false


func _process(delta: float) -> void:
	visible = astucia.abrazado != null or astucia.en_pierna != null
	if not visible:
		_visto = 0.0
		return
	var pantalla := get_viewport_rect().size
	position = Vector2((pantalla.x - ANCHO) * 0.5, pantalla.y * 0.62)
	var cuanto: float = astucia.esfuerzo_abrazo if astucia.abrazado else astucia.esfuerzo_pierna
	_visto = lerpf(_visto, clampf(cuanto, 0.0, 1.0), 1.0 - exp(-18.0 * delta))
	queue_redraw()


func _draw() -> void:
	var texto := "GET IT OFF YOUR BACK!" if astucia.abrazado else "IT HAS YOUR LEG!"
	var letra := get_theme_default_font()
	draw_string_outline(letra, Vector2(0, 14), texto, HORIZONTAL_ALIGNMENT_CENTER, ANCHO, 15, 5, Color(0, 0, 0, 0.8))
	draw_string(letra, Vector2(0, 14), texto, HORIZONTAL_ALIGNMENT_CENTER, ANCHO, 15, Color(1, 0.92, 0.8))
	draw_rect(Rect2(0, 22, ANCHO, 12), Color(0.08, 0.07, 0.06, 0.75))
	draw_rect(Rect2(2, 24, (ANCHO - 4) * _visto, 8), Color(0.85, 0.2, 0.15).lerp(Color(1.0, 0.85, 0.35), _visto))

extends Control
## Estado de tu perro, chiquito, encima de tus vitales: nombre, vida y hambre. Si está bien, casi no se ve.

const Estilo := preload("res://scripts/hud/estilo_papel.gd")

var hud: Node
var perro: Node3D
var _alfa := 0.35
var _t := 0.0
var _aviso := 0.0  # recién nombrado o recién comido: se ve entero un rato
var _fondo := Estilo.caja_mancha(9, 6)


func _ready() -> void:
	size = Vector2(168, 40)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func destacar(seg := 5.0) -> void:
	_aviso = seg


func _process(delta: float) -> void:
	_t += delta
	_aviso -= delta
	visible = perro != null and is_instance_valid(perro) and perro.esta_vivo()
	if not visible:
		return
	var pantalla := get_viewport_rect().size
	position = Vector2(18, pantalla.y - float(hud.franja_alto) - size.y - 8.0)
	var mal: bool = perro.hambre < 30.0 or perro.vida < perro.vida_max * 0.6
	_alfa = move_toward(_alfa, 1.0 if mal or _aviso > 0.0 else 0.42, delta * 1.5)
	queue_redraw()


func _draw() -> void:
	if perro == null or not is_instance_valid(perro):
		return
	modulate.a = _alfa
	draw_style_box(_fondo, Rect2(Vector2.ZERO, size))
	_huella(Vector2(20, 21))
	var f := Estilo.fuente(Estilo.FUENTE_HUD)
	draw_string(f, Vector2(40, 17), perro.nombre, HORIZONTAL_ALIGNMENT_LEFT, 86, 14, Estilo.TINTA_CLARA)
	var que := ""
	match String(perro.estado):
		"sentado": que = "stays"
		"pelea": que = "fights!"
		"en_coche": que = "rides"
	if perro.hambre < 30.0 and fmod(_t, 2.0) < 1.2:
		que = "hungry"
	if que != "":
		draw_string(f, Vector2(110, 16), que, HORIZONTAL_ALIGNMENT_RIGHT, 50, 11, Estilo.AVISO if que in ["hungry", "fights!"] else Estilo.TINTA_TENUE)
	_barra(Rect2(40, 23, 120, 4), perro.vida / perro.vida_max, Estilo.SALUD)
	_barra(Rect2(40, 30, 120, 4), perro.hambre / 100.0, Estilo.HAMBRE)


func _barra(r: Rect2, v: float, c: Color) -> void:
	draw_rect(r, Color(1, 1, 1, 0.16))
	draw_rect(Rect2(r.position, Vector2(maxf(2.0, r.size.x * clampf(v, 0, 1)), r.size.y)), c)


func _huella(c: Vector2) -> void:
	var color: Color = Estilo.PELIGRO if perro.vida < perro.vida_max * 0.35 else Estilo.TINTA_CLARA
	draw_circle(c + Vector2(0, 3), 5.2, color)
	for p in [Vector2(-7, -2), Vector2(-2.6, -6.5), Vector2(2.6, -6.5), Vector2(7, -2)]:
		draw_circle(c + p, 2.3, color)

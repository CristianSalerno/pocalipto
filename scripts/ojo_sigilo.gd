extends Control
## OJO DEL SIGILO (abajo a la izquierda, encima de la mochila): cuánto se te ve.
##   - Ojo casi cerrado y gris: escondido.  - Medio abierto y amarillo: se te puede ver.
##   - Abierto y blanco: a la vista.        - Borde rojo: algún infectado te persigue.
## Se apaga con el interruptor "sigilo_ojo" del menú de desarrollo (F9).

var sigilo: Node
var _apertura := 1.0  # lo que se ve dibujado (va detrás del valor de verdad, suave)
var _rojo := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	size = Vector2(150, 64)
	position = Vector2(34, -170)


func _process(delta: float) -> void:
	var activo: bool = Fisica.on("sigilo_ojo") and Fisica.on("sigilo_sospecha") and sigilo != null
	visible = activo and sigilo.mundo.get("coche_actual") == null
	if not visible:
		return
	position.y = get_viewport_rect().size.y - 170.0
	_apertura = lerpf(_apertura, clampf(sigilo.visibilidad, 0.0, 1.0), 1.0 - exp(-6.0 * delta))
	_rojo = lerpf(_rojo, 1.0 if not sigilo.perseguidores.is_empty() else 0.0, 1.0 - exp(-5.0 * delta))
	queue_redraw()


func _draw() -> void:
	var centro := Vector2(34, 32)
	var ancho := 26.0
	var alto := lerpf(2.0, 15.0, _apertura)
	var color := Color(0.55, 0.62, 0.7).lerp(Color(1.0, 0.85, 0.35), clampf((_apertura - 0.2) * 2.5, 0.0, 1.0))
	color = color.lerp(Color(1, 1, 0.95), clampf((_apertura - 0.6) * 2.5, 0.0, 1.0))
	color = color.lerp(Color(1.0, 0.3, 0.25), _rojo)
	# Fondo redondo oscuro
	draw_circle(centro, 31.0, Color(0.08, 0.07, 0.06, 0.75))
	draw_arc(centro, 31.0, 0, TAU, 40, color.darkened(0.3).lerp(Color(1, 0.3, 0.25), _rojo), 2.0 + _rojo * 2.0, true)
	# Contorno del ojo (dos curvas)
	var arriba := PackedVector2Array()
	var abajo := PackedVector2Array()
	for i in 17:
		var t := float(i) / 16.0
		var x := lerpf(-ancho, ancho, t)
		var y := sin(t * PI) * alto
		arriba.append(centro + Vector2(x, -y))
		abajo.append(centro + Vector2(x, y))
	var forma := arriba.duplicate()
	for i in range(abajo.size() - 1, -1, -1):
		forma.append(abajo[i])
	draw_colored_polygon(forma, Color(color, 0.18))
	draw_polyline(arriba, color, 2.5, true)
	draw_polyline(abajo, color, 2.5, true)
	# Pupila (solo se ve si el ojo está algo abierto)
	if alto > 5.0:
		draw_circle(centro, minf(alto * 0.6, 7.5), color)
		draw_circle(centro, minf(alto * 0.25, 3.0), Color(0.08, 0.07, 0.06))
	# Texto al lado
	var texto := "HIDDEN" if _apertura < 0.3 else ("SEEN" if _rojo > 0.5 else ("VISIBLE" if _apertura > 0.7 else "HALF-HIDDEN"))
	draw_string(get_theme_default_font(), Vector2(72, 38), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)

extends Control
## OJO DEL SIGILO (arriba en el centro, iconito chico sin texto): cuánto se te ve.
##   - Ojo casi cerrado y gris: escondido.  - Medio abierto y amarillo: se te puede ver.
##   - Abierto y blanco: a la vista.        - Borde rojo: algún infectado te persigue.
## Se apaga con el interruptor "sigilo_ojo" del menú de desarrollo (F9).

var sigilo: Node
var _apertura := 1.0  # lo que se ve dibujado (va detrás del valor de verdad, suave)
var _rojo := 0.0
var _pintado := Vector2(-1, -1)  # apertura y rojo de lo último dibujado


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(36, 36)


func _process(delta: float) -> void:
	var activo: bool = Fisica.on("sigilo_ojo") and Fisica.on("sigilo_sospecha") and sigilo != null
	visible = activo and sigilo.mundo.get("coche_actual") == null
	if not visible:
		return
	position = Vector2(get_viewport_rect().size.x * 0.5 - size.x * 0.5, 10.0)
	_apertura = lerpf(_apertura, clampf(sigilo.visibilidad, 0.0, 1.0), 1.0 - exp(-6.0 * delta))
	_rojo = lerpf(_rojo, 1.0 if not sigilo.perseguidores.is_empty() else 0.0, 1.0 - exp(-5.0 * delta))
	var ahora := Vector2(_apertura, _rojo)
	if Ajustes.con_ahorro("guiones_justos") and (ahora - _pintado).length_squared() < 0.0001:
		return  # se vería igual
	_pintado = ahora
	queue_redraw()


func _draw() -> void:
	var centro := size * 0.5
	var ancho := 11.0
	var alto := lerpf(1.0, 6.5, _apertura)
	var color := Color(0.55, 0.62, 0.7).lerp(Color(1.0, 0.85, 0.35), clampf((_apertura - 0.2) * 2.5, 0.0, 1.0))
	color = color.lerp(Color(1, 1, 0.95), clampf((_apertura - 0.6) * 2.5, 0.0, 1.0))
	color = color.lerp(Color(1.0, 0.3, 0.25), _rojo)
	# Fondo redondo oscuro
	draw_circle(centro, 16.0, Color(0.08, 0.07, 0.06, 0.6))
	draw_arc(centro, 16.0, 0, TAU, 32, color.darkened(0.3).lerp(Color(1, 0.3, 0.25), _rojo), 1.0 + _rojo * 1.5, true)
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
	draw_polyline(arriba, color, 1.5, true)
	draw_polyline(abajo, color, 1.5, true)
	# Pupila (solo se ve si el ojo está algo abierto)
	if alto > 2.5:
		draw_circle(centro, minf(alto * 0.6, 3.5), color)
		draw_circle(centro, minf(alto * 0.25, 1.4), Color(0.08, 0.07, 0.06))

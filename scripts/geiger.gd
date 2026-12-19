extends Control
## MEDIDOR GEIGER (arriba a la derecha, debajo del reloj).
## - La aguja marca la radiación que hay AHORA donde estás (lluvia ácida, zonas radiactivas,
##   monstruos radiactivos). Y suena: cuanta más radiación, más chasquidos por segundo.
## - La barra de abajo es la DOSIS que llevas acumulada (de 0 a 100 %):
##   verde hasta 40 % (nada grave), amarillo hasta 75 % (ya no te curas y pierdes salud poco a poco)
##   y rojo por encima (pierdes salud más rápido y te cansas antes).
##   Baja sola muy despacio, o de golpe con las pastillas antirradiación (en el inventario).

const ESCALA := 2.0  # radiación por segundo con la aguja al fondo

var nivel := 0.0  # radiación de ahora
var dosis := 0.0  # 0..100
var acido := false  # te está mojando la lluvia ácida
var _aguja := 0.0
var _tiempo := 0.0
var _chasquidos := []  # momentos de los últimos chasquidos (para el puntito que parpadea)
var _reproductor: AudioStreamPlayer
var _salida: AudioStreamGeneratorPlayback
var _hasta_chasquido := 0.0
var _muestras_chasquido := 0
var _fuente: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(222, 62)
	_fuente = load("res://assets/fuentes/VT323-Regular.ttf")
	# Sonido: se generan los chasquidos al momento (ruido muy corto)
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.15
	_reproductor = AudioStreamPlayer.new()
	_reproductor.stream = gen
	_reproductor.volume_db = -8.0
	add_child(_reproductor)
	_reproductor.play()
	_salida = _reproductor.get_stream_playback() as AudioStreamGeneratorPlayback


func actualizar(p_nivel: float, p_dosis: float, p_acido: bool) -> void:
	nivel = p_nivel
	dosis = p_dosis
	acido = p_acido


func _process(delta: float) -> void:
	_tiempo += delta
	var objetivo := pow(clampf(nivel / ESCALA, 0.0, 1.0), 0.6)
	objetivo += sin(_tiempo * 23.0) * 0.012 * minf(1.0, nivel * 3.0)  # tiembla un poco
	_aguja = lerpf(_aguja, objetivo, 1.0 - exp(-8.0 * delta))
	_sonar()
	queue_redraw()


## Rellena el sonido: silencio con chasquidos al azar (más cuanta más radiación).
func _sonar() -> void:
	if _salida == null:
		return
	var por_segundo := 0.15 + nivel * 30.0
	var hueco := _salida.get_frames_available()
	var tasa := 22050.0
	for i in hueco:
		var v := 0.0
		if _muestras_chasquido > 0:
			v = randf_range(-1.0, 1.0) * (float(_muestras_chasquido) / 60.0) * 0.9
			_muestras_chasquido -= 1
		else:
			_hasta_chasquido -= 1.0 / tasa
			if _hasta_chasquido <= 0.0:
				_hasta_chasquido = -log(maxf(randf(), 0.0001)) / por_segundo  # al azar, como la radiación de verdad
				_muestras_chasquido = 60
				_chasquidos.append(_tiempo)
		_salida.push_frame(Vector2(v, v))
	while _chasquidos.size() > 8:
		_chasquidos.pop_front()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.05, 0.06, 0.42)  # sencillo, como el resto del HUD
	var peligro := dosis > 75.0 or nivel > 1.0
	if acido or peligro:  # solo con peligro sale un borde verde que parpadea
		fondo.border_color = Color(0.5, 1.0, 0.25, 0.6 + 0.4 * absf(sin(_tiempo * 5.0)))
		fondo.set_border_width_all(2)
	fondo.set_corner_radius_all(14)
	draw_style_box(fondo, r)
	# Trébol
	var c := Vector2(24, 24)
	var amarillo := Color(0.95, 0.78, 0.15)
	draw_circle(c, 15.0, amarillo)
	for k in 3:
		var a0 := deg_to_rad(-90.0 - 30.0 + k * 120.0)
		var puntos := PackedVector2Array([c])
		for i in 9:
			var a := a0 + deg_to_rad(60.0) * i / 8.0
			puntos.append(c + Vector2(cos(a), sin(a)) * 13.0)
		draw_colored_polygon(puntos, Color(0.08, 0.08, 0.07))
	draw_circle(c, 4.2, amarillo)
	draw_circle(c, 2.8, Color(0.08, 0.08, 0.07))
	# Puntito que se enciende con cada chasquido
	var reciente: bool = not _chasquidos.is_empty() and _tiempo - float(_chasquidos[-1]) < 0.06
	draw_circle(Vector2(24, 50), 3.0, Color(0.5, 1.0, 0.3) if reciente else Color(0.2, 0.25, 0.2))
	# Esfera con la aguja (radiación de ahora)
	var centro := Vector2(92, 46)
	var radio := 30.0
	var zonas := [[0.0, 0.45, Color(0.35, 0.75, 0.3)], [0.45, 0.75, Color(0.9, 0.75, 0.2)], [0.75, 1.0, Color(0.9, 0.25, 0.15)]]
	for z in zonas:
		draw_arc(centro, radio, PI + PI * z[0], PI + PI * z[1], 12, z[2], 4.0, true)
	for i in 6:
		var a := PI + PI * i / 5.0
		draw_line(centro + Vector2(cos(a), sin(a)) * (radio - 7), centro + Vector2(cos(a), sin(a)) * (radio - 3), Color(1, 1, 1, 0.5), 1.0)
	var ang := PI + PI * clampf(_aguja, 0.0, 1.0)
	draw_line(centro, centro + Vector2(cos(ang), sin(ang)) * (radio - 4), Color(1, 0.95, 0.85), 2.0, true)
	draw_circle(centro, 3.0, Color(0.9, 0.9, 0.9))
	if _fuente:
		draw_string(_fuente, Vector2(52, 60), "%.1f mSv/h" % (nivel * 40.0), HORIZONTAL_ALIGNMENT_CENTER, 80, 15, Color(0.85, 0.88, 0.9))
	# Dosis acumulada
	var x0 := 132.0
	if _fuente:
		var titulo := "ACID RAIN!" if acido and fmod(_tiempo, 1.0) < 0.6 else "RADIATION"
		draw_string(_fuente, Vector2(x0, 18), titulo, HORIZONTAL_ALIGNMENT_LEFT, 84, 15, Color(0.5, 1.0, 0.3) if acido else Color(0.85, 0.65, 0.35))
		draw_string(_fuente, Vector2(x0, 38), "%d %%" % roundi(dosis), HORIZONTAL_ALIGNMENT_LEFT, 84, 24, Color(1, 1, 1))
	var barra := Rect2(x0, 44, 78, 8)
	draw_rect(barra, Color(0.15, 0.15, 0.15))
	var col := Color(0.35, 0.8, 0.3) if dosis < 40.0 else (Color(0.95, 0.75, 0.2) if dosis < 75.0 else Color(0.95, 0.25, 0.15))
	if dosis >= 75.0:
		col = col.lerp(Color(1, 1, 1), 0.3 * absf(sin(_tiempo * 6.0)))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * clampf(dosis / 100.0, 0.0, 1.0), barra.size.y)), col)
	for m in [0.4, 0.75]:
		draw_line(Vector2(x0 + barra.size.x * m, 43), Vector2(x0 + barra.size.x * m, 53), Color(0, 0, 0, 0.6), 1.0)

extends CanvasLayer
## La intro de la campaña (unos 10 segundos; cualquier tecla, botón o clic la salta): la carretera vacía con el humo
## al fondo, y luego la parada contigo sentado en el banco.

const RENGLONES := [
	[0.6, 4.4, "The last bus left four years ago."],
	[5.0, 9.6, "The next one has been approved."],
]
const CORTE := 4.7   # segundos del primer plano
const DURA := 10.2

var mundo: Node3D
var modulo: Node3D
var t := 0.0
var _negro: ColorRect
var _banda_a: ColorRect
var _banda_b: ColorRect
var _letra: Label
var _saltar: Label
var _minutos := 0.0


func _ready() -> void:
	layer = 15
	add_to_group("dialogo_abierto")  # mientras tanto, las teclas del juego no hacen nada
	for r in get_tree().get_nodes_in_group("rotulos"):
		r.queue_free()
	mundo.hud.visible = false
	_minutos = mundo.reloj.minutos
	_banda_a = _rect(Color.BLACK)
	_banda_b = _rect(Color.BLACK)
	_letra = Label.new()
	_letra.add_theme_font_override("font", load("res://assets/fuentes/RussoOne-Regular.ttf"))
	_letra.add_theme_font_size_override("font_size", 30)
	_letra.add_theme_color_override("font_color", Color("e6d9b8"))
	_letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_letra)
	_saltar = Label.new()
	_saltar.text = "any key: skip"
	_saltar.add_theme_font_override("font", load("res://assets/fuentes/ChakraPetch-SemiBold.ttf"))
	_saltar.add_theme_font_size_override("font_size", 14)
	_saltar.modulate = Color(1, 1, 1, 0.45)
	add_child(_saltar)
	_negro = _rect(Color.BLACK)


func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _process(delta: float) -> void:
	mundo.reloj.minutos = _minutos  # el turno no empieza hasta que se te ve la cara
	t += minf(delta, 0.05)  # (los primeros fotogramas de la partida tardan: que no se coman la intro)
	var v := get_viewport().get_visible_rect().size
	var alto := v.y * 0.115
	_banda_a.size = Vector2(v.x, alto)
	_banda_b.position = Vector2(0, v.y - alto)
	_banda_b.size = Vector2(v.x, alto)
	_negro.size = v
	_negro.color.a = maxf(1.0 - smoothstep(0.3, 1.5, t), 1.0 - smoothstep(0.0, 0.35, absf(t - CORTE)))
	_letra.size = Vector2(v.x, alto)
	_letra.position = Vector2(0, v.y - alto + (alto - 42.0) / 2.0)
	_saltar.position = Vector2(v.x - 130, 14)
	_letra.modulate.a = 0.0
	for r in RENGLONES:
		if t > r[0] and t < r[1]:
			_letra.text = r[2]
			_letra.modulate.a = minf(smoothstep(r[0], r[0] + 0.5, t), 1.0 - smoothstep(r[1] - 0.4, r[1], t))
	if t > DURA:
		terminar()


func _input(e: InputEvent) -> void:
	if t < 0.5:
		return
	var salta: bool = (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed) \
			or (e is InputEventJoypadButton and e.pressed)
	if salta:
		get_viewport().set_input_as_handled()
		terminar()


## Lo llama el módulo desde _colocar_camara.
func colocar(camara: Camera3D, _delta: float) -> void:
	var s: Vector3 = modulo.sitio
	camara.fov = 42.0
	if t < CORTE:
		# Desde el arcén, bajito, con la parada a un lado y la carretera (y el humo) al fondo
		var hacia: Vector3 = modulo.donde_planta() - s
		var lado := 1.0 if hacia.x >= 0.0 else -1.0
		var k := t / CORTE
		camara.global_position = s + Vector3(-lado * (17.0 - k * 2.2), 1.15 + k * 0.25, 9.2)
		var rumbo := Vector3(hacia.x, 0, clampf(hacia.z, -absf(hacia.x) * 0.45, absf(hacia.x) * 0.2)).normalized()
		camara.look_at(camara.global_position + rumbo * 30.0 + Vector3(0, 3.4, -4.5))
	else:
		var k := (t - CORTE) / (DURA - CORTE)
		k = k * k * (3.0 - 2.0 * k)
		var mira := s + Vector3(0.1, 1.75, -0.6)
		camara.global_position = s + Vector3(3.6 - k * 1.7, 1.75 + k * 0.1, 10.6 - k * 4.2)
		camara.look_at(mira)


func terminar() -> void:
	if is_queued_for_deletion():
		return
	modulo.intro = null
	mundo.hud.visible = true
	mundo._empezar_transicion()
	mundo.hud.rotulo("Day 1 since the plant did not explode.", "You have mail.", 4.0, false)
	modulo.cuotas.avisar()
	queue_free()

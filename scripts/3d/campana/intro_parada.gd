extends CanvasLayer
## La intro de una partida nueva (medio minuto; cualquier tecla, botón o clic la salta): un narrador cuenta la
## historia (datos/historia.gd) sobre tres planos: la carretera vacía con el humo al fondo, la parada sola en mitad
## de la nada, y tú sentado en el banco. Cada frase espera a que termine la anterior, así la letra va con la voz.

const Historia = preload("res://datos/historia.gd")
const ANTES := 1.4       # negro y silencio antes de la primera frase
const ENTRE := 0.55      # respiro entre dos frases
const ENTRE_PLANOS := 1.0
const FINAL := 1.8       # el banco, un momento más, cuando ya terminó de hablar
const BAJA_MUSICA := 7.0 # decibelios que bajan la música y el ambiente mientras habla

var mundo: Node3D
var modulo: Node3D
var t := 0.0
var _voz: AudioStreamPlayer
var _frases: Array[Dictionary] = []   # {"plano", "texto", "voz", "dura"}
var _cual := -1          # la frase que se está diciendo
var _desde := 0.0        # cuándo empezó
var _toca := ANTES       # cuándo empieza la siguiente
var _plano := 0
var _plano_desde := 0.0
var _duran := [1.0, 1.0, 1.0]   # segundos de cada plano
var _negro: ColorRect
var _banda_a: ColorRect
var _banda_b: ColorRect
var _letra: Label
var _saltar: Label
var _minutos := 0.0
var _desenfoque := 19.0   # el de la cámara del juego: se devuelve al terminar


func _ready() -> void:
	layer = 15
	add_to_group("dialogo_abierto")  # mientras tanto, las teclas del juego no hacen nada
	for r in get_tree().get_nodes_in_group("rotulos"):
		r.queue_free()
	mundo.hud.visible = false
	_minutos = mundo.reloj.minutos
	_desenfoque = mundo.atributos_camara.dof_blur_far_distance
	_banda_a = _rect(Color.BLACK)
	_banda_b = _rect(Color.BLACK)
	_letra = Label.new()
	_letra.add_theme_font_override("font", load("res://assets/fuentes/RussoOne-Regular.ttf"))
	_letra.add_theme_font_size_override("font_size", 30)
	_letra.add_theme_color_override("font_color", Color("e6d9b8"))
	_letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_letra)
	_saltar = Label.new()
	_saltar.text = "Press any key to skip"
	_saltar.add_theme_font_override("font", load("res://assets/fuentes/ChakraPetch-SemiBold.ttf"))
	_saltar.add_theme_font_size_override("font_size", 18)
	_saltar.modulate = Color(1, 1, 1, 0.75)
	_saltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_saltar)
	_negro = _rect(Color.BLACK)
	_voz = AudioStreamPlayer.new()
	add_child(_voz)
	_preparar_frases()


func _preparar_frases() -> void:
	var nombre: String = str(Ajustes.personaje.get("nombre", "")).strip_edges()
	var otro := nombre != "" and nombre != Historia.NOMBRE
	_duran = [ANTES, 0.0, FINAL]
	for f in Historia.NARRACION:
		var con_nombre: bool = otro and f.has("si_otro")
		var s: AudioStream = load(Historia.VOZ % (f.otra_voz if con_nombre else f.voz))
		var dura := s.get_length() if s else 4.0
		_frases.append({"plano": f.plano, "texto": f.si_otro % nombre if con_nombre else f.texto, "voz": s, "dura": dura})
		_duran[f.plano] += dura + ENTRE


## Dice la que toca cuando terminó la anterior. Si el sonido se atrasa (un tirón al cargar), la letra lo espera.
func _narrar() -> void:
	if t < _toca or _voz.playing:
		return
	if _cual == _frases.size() - 1:
		terminar()
		return
	_cual += 1
	var f := _frases[_cual]
	_desde = t
	if f.plano != _plano:
		_plano = f.plano
		_plano_desde = t
	_toca = t + f.dura + ENTRE
	if _cual == _frases.size() - 1:
		_toca = t + f.dura + FINAL
	elif _frases[_cual + 1].plano != f.plano:
		_toca = t + f.dura + ENTRE_PLANOS
	_letra.text = f.texto
	if f.voz:
		_voz.stream = f.voz
		_voz.play()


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
	_narrar()
	if is_queued_for_deletion():
		return
	SonidoVivo.agachar(BAJA_MUSICA * smoothstep(0.3, 1.4, t))
	# Negro al empezar y en cada corte (se cierra justo antes de la frase del plano siguiente y se abre con ella)
	var negro := 1.0 - smoothstep(0.3, 1.5, t)
	if _cual >= 0 and _cual < _frases.size() - 1 and _frases[_cual + 1].plano != _plano:
		negro = maxf(negro, smoothstep(_toca - 0.4, _toca - 0.05, t))
	if _plano > 0:
		negro = maxf(negro, 1.0 - smoothstep(0.0, 0.5, t - _plano_desde))
	_negro.color.a = negro
	_letra.size = Vector2(v.x, alto)
	_letra.position = Vector2(0, v.y - alto + (alto - 42.0) / 2.0)
	_saltar.size = Vector2(300, 26)
	_saltar.position = Vector2(v.x - 324, (alto - 26.0) / 2.0)
	# Letra más chica si la ventana es angosta: la frase siempre en un renglón
	_letra.add_theme_font_size_override("font_size", clampi(int(v.x * 0.0205), 16, 30))
	_letra.modulate.a = 0.0
	if _cual >= 0:
		var fin := _desde + float(_frases[_cual].dura) + 0.3
		_letra.modulate.a = minf(smoothstep(_desde, _desde + 0.3, t), 1.0 - smoothstep(fin - 0.3, fin, t))


func _input(e: InputEvent) -> void:
	if t < 0.8:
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
	mundo.atributos_camara.dof_blur_far_distance = maxf(_desenfoque, 45.0) if _plano == 1 else _desenfoque
	var k := clampf((t - _plano_desde) / float(_duran[_plano]), 0.0, 1.0)
	if _plano == 0:
		# Desde el arcén, bajito, con la parada a un lado y la carretera (y el humo) al fondo
		var hacia: Vector3 = modulo.donde_planta() - s
		var lado := 1.0 if hacia.x >= 0.0 else -1.0
		camara.global_position = s + Vector3(-lado * (17.0 - k * 3.4), 1.15 + k * 0.35, 9.2)
		var rumbo := Vector3(hacia.x, 0, clampf(hacia.z, -absf(hacia.x) * 0.45, absf(hacia.x) * 0.2)).normalized()
		camara.look_at(camara.global_position + rumbo * 30.0 + Vector3(0, 3.4, -4.5))
	elif _plano == 1:
		# Desde el otro lado de la carretera, en alto: la parada chiquita en mitad de la nada. Baja despacio.
		camara.global_position = s + Vector3(-11.0 + k * 4.0, 8.0 - k * 2.0, 16.0 - k * 1.5)
		camara.fov = 50.0
		camara.look_at(s + Vector3(0.0, 2.2, 0.0))
	else:
		k = k * k * (3.0 - 2.0 * k)
		camara.global_position = s + Vector3(3.6 - k * 1.9, 1.75 + k * 0.1, 10.6 - k * 4.9)
		camara.look_at(s + Vector3(0.1, 1.75, -0.6))


func terminar() -> void:
	if is_queued_for_deletion():
		return
	modulo.intro = null
	_voz.stop()
	SonidoVivo.agachar(0.0)
	mundo.atributos_camara.dof_blur_far_distance = _desenfoque
	mundo.hud.visible = true
	mundo._empezar_transicion()
	mundo.hud.rotulo("Day 1 since the plant did not explode.", "You have mail.", 4.0, false)
	modulo.cuotas.avisar()
	queue_free()


func _exit_tree() -> void:
	SonidoVivo.agachar(0.0)  # (si se vuelve al menú a mitad de la narración)

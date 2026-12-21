extends CanvasLayer
## CELULAR NUEVO (P3-84). Se saca y se guarda con la M, como el móvil viejo (scripts/movil.gd),
## y por fuera es el mismo aparato (TOKO, pantalla verde). Lo nuevo:
##
##   SEÑAL (0 a 4 rayitas, ver scripts/celular/senal.gd): todo lo que habla con otro jugador necesita
##     que LOS DOS tengan señal. Baja con radiación, tormenta, lluvia fuerte, bajo tierra y lejos del pueblo.
##   BATERÍA de verdad: mirar la hora casi no gasta; la linterna, la ubicación en vivo y mandar el mapa
##     gastan mucho. Se carga enchufándolo a la batería de la bici (le quita autonomía) o en el refugio.
##   MOJADO: con lluvia en la mano, o si el agua te llega a los bolsillos, falla (parpadea, se apaga
##     a ratos) hasta que se seca.
##   LINTERNA del celular: luz ancha, corta y floja.
##   TIMBRE: al llegar un mensaje o una llamada suena, y los infectados de cerca lo oyen y vienen.
##     Modos: timbre / vibrar (solo muy cerca) / silencio.
##   ONLINE (con scripts/red.gd): contactos con sus rayitas, mensajes (frases rápidas y texto libre;
##     sin señal quedan pendientes y salen solos), compartir ubicación (foto o en vivo: un pin en el
##     minimapa y el mapa que se desvanece; con mala señal, impreciso) y mandar el mapa descubierto.
##   LLAMAR: suena del otro lado (y atrae infectados allí), pero todavía SIN VOZ.
##
## TECLAS con el celular abierto: 1-9 eligen · N baja · Intro acepta · 0 o Borrar vuelve.
## MANDO: R1 baja · cruceta → acepta · cruceta ← vuelve (cruceta ↓ lo guarda, como siempre).
## (El interruptor del menú F2 cambia entre este y el viejo; ver mundo_3d.gd, cambiar_movil()).

const Senal = preload("res://scripts/celular/senal.gd")
const Tonos = preload("res://scripts/celular/tonos.gd")

const VERDE := Color(0.62, 0.72, 0.52)  # luz de la pantalla
const TINTA := Color(0.1, 0.14, 0.08)  # letras de la pantalla
const ESCALA := 1.3  # tamaño encima del juego (en primera persona va en la mano)
## Los mensajes de antes del apagón (los mismos del móvil viejo).
const MENSAJES_VIEJOS := [
	["Unknown", "anyone alive? if u read this we're at the corner shop. bring water"],
	["Neighbour 3B", "Don't open the door to anyone. ANYONE. They're not themselves anymore"],
	["No name", "Camp at the north gas station. There's food. Come by day"],
	["Unknown", "the bikers take everything. careful with lights at night"],
	["Mum", "I love you. Hide and don't go out at night"],
]
const FRASES := ["Come here", "Danger! Stay away", "I'm OK", "Need help!", "On my way", "Where are you?", "Stay hidden", "Found supplies"]
## Alertas automáticas que llegan de vez en cuando si hay señal (también en solitario: el timbre importa).
const ALERTAS := [
	"EMERGENCY ALERT: Stay indoors. Do not approach infected persons.",
	"EMERGENCY ALERT: Acid rain expected. Seek shelter.",
	"EMERGENCY ALERT: Evacuation points are CLOSED. Do not travel.",
	"EMERGENCY ALERT: Radiation levels high in open areas.",
	"EMERGENCY ALERT: Conserve water. Boil before drinking.",
]
## Gasto de batería en % por MINUTO real
const GASTO := {"base": 0.05, "pantalla": 0.3, "linterna": 2.2, "vivo": 3.0, "mapa": 6.0, "llamada": 1.4}
const CARGA_BICI := 1.2  # % por segundo que gana el celular enchufado a la bici
const COSTE_BICI := 0.4  # % por segundo que pierde la bici
const CARGA_REFUGIO := 0.5  # % por segundo en el refugio (cargador solar)
const RADIO_REFUGIO := 12.0
const PIN_SEGUNDOS := 180.0  # lo que dura un pin compartido (se desvanece al final)
const VIVO_SEGUNDOS := 120.0  # ubicación en vivo
const VIVO_CADA := 4.0
const RUIDO_TIMBRE := 16.0  # metros a los que los infectados oyen el timbre
const RUIDO_VIBRAR := 3.0
const MAPA_SEGUNDOS := [0.0, 45.0, 22.0, 12.0, 7.0]  # lo que tarda mandar el mapa según las rayitas
const ERROR_PIN := [0.0, 80.0, 35.0, 12.0, 3.0]  # metros de imprecisión del pin según las rayitas

var mundo: Node  # los pone el mundo
var reloj: Node
var clima: Node
var abierto := false
var en_3d := false
var pantalla_3d: SubViewport
var aparato: Control

# ---- estado
var carga := 85.0  # batería, 0 a 100
var humedad := 0.0  # 0 seco, 1 empapado
var calidad := 0.0  # señal 0..1
var rayas := 0  # señal 0..4 (0 si está apagado)
var modo_sonido := "timbre"  # "timbre", "vibrar" o "silencio"
var luz_encendida := false
var cargando := ""  # "" · "bici" · "refugio"
var bici_cargando: Node3D = null
var apagon := 0.0  # segundos que le quedan apagado por el agua
var pantalla := "inicio"
var cursor := 0
var opciones: Array = []  # [texto, Callable] de la pantalla actual
var chat_con := ""  # conversación abierta ("todos", "p<id>" o "viejo:<nombre>")
var contacto_sel := ""  # contacto elegido en Contactos
var conversaciones := {}  # clave -> Array de {de, texto, estado ("pendiente", "enviado", "leido"), hora}
var no_leidos := {}  # clave -> cuántos
var salida: Array = []  # mensajes pendientes {id, clave, para (id de red), texto}
var contactos := {}  # id de red -> {rayas, visto (ms con señal), oido (ms del último aviso), encendido}
var pines: Array = []  # {peer, nombre, pos, error, nacido (ms), vivo}
var envio_mapa := {}  # {para, nombre, progreso}
var llamada := {}  # {clave, para, estado ("llamando", "entrante", "hablando"), t}
var vivo_queda := 0.0
var escribiendo := false
var forzar_rayas := -1  # (pruebas) si es 0 o más, la señal es esa
var _acciones_guardadas := {}
var _t_vivo := 0.0
var _t_senal := 0.0
var _t_estado := 0.0
var _t_salida := 0.0
var _t_carga := 0.0
var _t_ruido := 0.0
var _parpadeo := 0.0
var _aviso_carga := ""
var _alerta_dia := -1
var _alerta_minuto := 0.0
var _id_mensaje := 0
var _resultado := ""  # cartel de una línea (p. ej. "Map sent ✓") que se ve un rato en la pantalla
var _t_resultado := 0.0
var _t_dibujo := 0.0
var _cubierto := false  # bajo techo (se mira dos veces por segundo)
var _climas_en: Dictionary = {}

# ---- dibujo
var lbl_estado: Label
var lbl_bateria: Label
var lbl_titulo: Label
var lbl_cuerpo: Label
var lbl_pie: Label
var barra: ProgressBar
var velo: ColorRect  # negro: apagado o parpadeo por el agua
var campo_texto: LineEdit
var _pantalla_fondo: Panel

# ---- sonido y luz
var snd_propio: AudioStreamPlayer  # timbre, aviso, vibración
var snd_tono: AudioStreamPlayer  # tono de llamada y ocupado
var snd_tecla: AudioStreamPlayer
var snd_remoto: AudioStreamPlayer3D  # el teléfono de otro jugador que suena cerca
var luz: SpotLight3D


func _ready() -> void:
	layer = 5
	_armar_aparato()
	visible = false
	pantalla_3d = SubViewport.new()
	pantalla_3d.size = Vector2i(190, 400)
	pantalla_3d.transparent_bg = true
	pantalla_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(pantalla_3d)
	# Sonidos (creados una vez)
	snd_propio = AudioStreamPlayer.new()
	snd_propio.volume_db = -6.0
	add_child(snd_propio)
	snd_tono = AudioStreamPlayer.new()
	snd_tono.volume_db = -12.0
	add_child(snd_tono)
	snd_tecla = AudioStreamPlayer.new()
	snd_tecla.stream = Tonos.de("tecla")
	snd_tecla.volume_db = -14.0
	add_child(snd_tecla)
	snd_remoto = AudioStreamPlayer3D.new()
	snd_remoto.stream = Tonos.de("timbre")
	snd_remoto.unit_size = 4.0
	snd_remoto.max_distance = 40.0
	_al_mundo(snd_remoto)
	for t in ["timbre", "aviso", "vibracion", "tono_llamada", "ocupado"]:
		Tonos.de(t)  # (se fabrican ahora, al cargar, no cuando suenan)
	# Linterna del celular: ancha, corta y floja; sin sombras (barata)
	luz = SpotLight3D.new()
	luz.spot_angle = 50.0
	luz.spot_range = 8.0
	luz.spot_attenuation = 1.0
	luz.spot_angle_attenuation = 1.4
	luz.light_energy = 6.0
	luz.light_color = Color(0.92, 0.96, 1.0)  # luz de LED, más fría que la linterna
	luz.light_volumetric_fog_energy = 0.12
	luz.shadow_enabled = false
	luz.light_cull_mask = 0xFFFFF & ~(1 << 18)  # no alumbra los brazos de primera persona
	luz.visible = false
	_al_mundo(luz)
	# Conversaciones de antes del apagón
	for m in MENSAJES_VIEJOS:
		var clave := "viejo:" + str(m[0])
		_conv(clave).append({"de": m[0], "texto": m[1], "estado": "leido", "hora": "--:--"})
	_alerta_minuto = randf_range(8.0, 21.0) * 60.0
	_rehacer()


# ---------------------------------------------------------------- el aparato (dibujo)

func _armar_aparato() -> void:
	aparato = Control.new()
	aparato.size = Vector2(190, 400)
	aparato.position = Vector2(-1000, -1000)
	add_child(aparato)
	var carcasa := Panel.new()
	carcasa.size = aparato.size
	carcasa.add_theme_stylebox_override("panel", _caja(Color(0.2, 0.24, 0.3), Color(0.08, 0.09, 0.11), 34, 3))
	aparato.add_child(carcasa)
	var marco := Panel.new()
	marco.position = Vector2(12, 30)
	marco.size = Vector2(166, 230)
	marco.add_theme_stylebox_override("panel", _caja(Color(0.12, 0.13, 0.14), Color(0.05, 0.05, 0.06), 10, 2))
	aparato.add_child(marco)
	var marca := _texto("TOKO", 10, Color(0.75, 0.78, 0.82), Vector2(12, 12), 166)
	marca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pantalla_fondo = Panel.new()
	_pantalla_fondo.position = Vector2(20, 38)
	_pantalla_fondo.size = Vector2(150, 214)
	_pantalla_fondo.add_theme_stylebox_override("panel", _caja(VERDE, VERDE.darkened(0.3), 4, 1))
	aparato.add_child(_pantalla_fondo)
	lbl_estado = _texto("", 10, TINTA, Vector2(24, 39), 142)
	lbl_bateria = _texto("", 10, TINTA, Vector2(24, 39), 142)
	lbl_bateria.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var raya := ColorRect.new()
	raya.color = TINTA
	raya.position = Vector2(22, 54)
	raya.size = Vector2(146, 1)
	aparato.add_child(raya)
	lbl_titulo = _texto("", 12, TINTA, Vector2(24, 56), 142)
	lbl_cuerpo = _texto("", 10, TINTA, Vector2(24, 74), 142)
	lbl_cuerpo.size.y = 158
	lbl_cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_cuerpo.clip_text = true
	lbl_cuerpo.add_theme_constant_override("line_spacing", -2)
	barra = ProgressBar.new()
	barra.position = Vector2(26, 200)
	barra.size = Vector2(138, 10)
	barra.show_percentage = false
	var lleno := _caja(TINTA, TINTA, 2, 0)
	var hueco := _caja(VERDE.darkened(0.15), TINTA, 2, 1)
	barra.add_theme_stylebox_override("fill", lleno)
	barra.add_theme_stylebox_override("background", hueco)
	barra.visible = false
	aparato.add_child(barra)
	campo_texto = LineEdit.new()
	campo_texto.position = Vector2(24, 170)
	campo_texto.size = Vector2(142, 22)
	campo_texto.max_length = 60
	campo_texto.add_theme_font_size_override("font_size", 10)
	campo_texto.add_theme_color_override("font_color", TINTA)
	campo_texto.add_theme_stylebox_override("normal", _caja(VERDE.lightened(0.15), TINTA, 2, 1))
	campo_texto.add_theme_stylebox_override("focus", _caja(VERDE.lightened(0.2), TINTA, 2, 1))
	campo_texto.visible = false
	campo_texto.text_submitted.connect(func(_t): _terminar_texto(true))
	campo_texto.gui_input.connect(_teclas_campo)
	aparato.add_child(campo_texto)
	lbl_pie = _texto("", 8, TINTA.lightened(0.2), Vector2(22, 238), 146)
	lbl_pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	velo = ColorRect.new()
	velo.color = Color(0.03, 0.04, 0.03)
	velo.position = _pantalla_fondo.position
	velo.size = _pantalla_fondo.size
	velo.visible = false
	aparato.add_child(velo)
	# Teclado (más chico que el del viejo: la pantalla es más grande)
	var teclas := ["1", "2 abc", "3 def", "4 ghi", "5 jkl", "6 mno", "7 pqrs", "8 tuv", "9 wxyz", "*", "0 ⌫", "#"]
	for i in teclas.size():
		var b := Panel.new()
		b.position = Vector2(22 + (i % 3) * 50, 270 + int(i / 3) * 31)
		b.size = Vector2(46, 26)
		b.add_theme_stylebox_override("panel", _caja(Color(0.8, 0.82, 0.84), Color(0.45, 0.47, 0.5), 12, 1))
		aparato.add_child(b)
		var l := _texto(teclas[i], 10, Color(0.15, 0.17, 0.2), b.position + Vector2(0, 6), 46)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _caja(fondo: Color, borde: Color, radio: int, grosor: int) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fondo
	e.border_color = borde
	e.set_border_width_all(grosor)
	e.set_corner_radius_all(radio)
	return e


func _texto(t: String, tam: int, color: Color, pos: Vector2, ancho: float) -> Label:
	var l := Label.new()
	l.text = t
	l.position = pos
	l.size = Vector2(ancho, tam + 6)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	aparato.add_child(l)
	return l


## En primera persona (true) el celular se dibuja en la pantalla escondida (va en la mano); si no, encima.
func poner_en_3d(si: bool) -> void:
	if si == en_3d:
		return
	en_3d = si
	aparato.get_parent().remove_child(aparato)
	if si:
		pantalla_3d.add_child(aparato)
		aparato.position = Vector2.ZERO
		aparato.scale = Vector2.ONE
		visible = false
	else:
		add_child(aparato)
		aparato.scale = Vector2.ONE * ESCALA
		aparato.position = _sitio(true)
		visible = abierto
	pantalla_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si and abierto else SubViewport.UPDATE_DISABLED


func _sitio(dentro: bool) -> Vector2:
	var tam := get_viewport().get_visible_rect().size
	var alto := 400.0 * ESCALA
	return Vector2(tam.x - 190.0 * ESCALA - 30.0, tam.y - alto - 16.0 if dentro else tam.y + 20.0)


func alternar() -> void:
	if escribiendo:
		return
	abierto = not abierto
	if abierto:
		_silenciar_si_suena()
		if not llamada.is_empty() and llamada["estado"] == "entrante":
			pantalla = "llamada"
		elif pantalla in ["escribir"]:
			pantalla = "inicio"
		cursor = 0
	_rehacer()
	if en_3d:
		pantalla_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS if abierto else SubViewport.UPDATE_DISABLED
		return
	visible = true
	aparato.scale = Vector2.ONE * ESCALA
	aparato.position = _sitio(not abierto)
	var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(aparato, "position", _sitio(abierto), 0.3)
	if not abierto:
		t.tween_callback(func(): visible = abierto)


## (compatibilidad con el móvil viejo)
func bateria() -> int:
	return int(ceilf(carga))


## Encendido y funcionando (con batería y sin estar apagado por el agua).
func funciona() -> bool:
	return carga > 0.0 and apagon <= 0.0


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if mundo == null or mundo.get("jugador") == null:
		return
	_t_senal -= delta
	if _t_senal <= 0.0:
		_t_senal = 0.5
		_cubierto = mundo.a_cubierto()
		calidad = Senal.calidad(mundo, mundo.jugador.global_position)
		rayas = Senal.rayitas(calidad) if funciona() else 0
		if forzar_rayas >= 0 and funciona():
			rayas = forzar_rayas
	_mojarse(delta)
	_gastar(delta)
	_cargar(delta)
	_mover_luz()
	_llamada_en_curso(delta)
	_ubicacion_en_vivo(delta)
	_mandando_mapa(delta)
	_alerta_automatica()
	_t_estado -= delta
	if _t_estado <= 0.0:
		_t_estado = 1.5
		if Red.activa():
			Red.cel_estado(rayas)
	_t_salida -= delta
	if _t_salida <= 0.0:
		_t_salida = 1.0
		_vaciar_salida()
	_t_resultado -= delta
	if snd_remoto.playing and _t_ruido > 0.0:
		_t_ruido -= delta
		if _t_ruido <= 0.0:
			snd_remoto.stop()
	if not abierto:
		return
	if not escribiendo and (Input.is_action_just_pressed("movil_siguiente") or Input.is_action_just_pressed("cambiar_arma")):
		if opciones.size() > 0:
			cursor = (cursor + 1) % opciones.size()
			_clic()
			_t_dibujo = 0.0
	_t_dibujo -= delta
	if _t_dibujo <= 0.0:
		_t_dibujo = 0.1
		_rehacer()


func _input(evento: InputEvent) -> void:
	if not abierto or escribiendo:
		return
	# Mando: R1 baja (en _process), cruceta → acepta, cruceta ← vuelve
	if evento is InputEventJoypadButton and evento.pressed:
		if evento.button_index == JOY_BUTTON_DPAD_RIGHT:
			_elegir(cursor)
		elif evento.button_index == JOY_BUTTON_DPAD_LEFT:
			_clic()
			_atras()
		return
	if not (evento is InputEventKey) or not evento.pressed or evento.echo:
		return
	var k: int = evento.keycode
	if k >= KEY_1 and k <= KEY_9:
		_elegir(k - KEY_1)
	elif k >= KEY_KP_1 and k <= KEY_KP_9:
		_elegir(k - KEY_KP_1)
	elif k in [KEY_0, KEY_KP_0, KEY_BACKSPACE]:
		_clic()
		_atras()
	elif k in [KEY_ENTER, KEY_KP_ENTER]:
		_elegir(cursor)
	else:
		return
	get_viewport().set_input_as_handled()


func _clic() -> void:
	if funciona():
		snd_tecla.play()


func _elegir(i: int) -> void:
	if not funciona():
		return
	_clic()
	if i >= 0 and i < opciones.size():
		cursor = i
		var c: Callable = opciones[i][1]
		if c.is_valid():
			c.call()
	_rehacer()


func _atras() -> void:
	match pantalla:
		"chat", "contacto":
			_ir("mensajes" if pantalla == "chat" else "contactos")
		"frases":
			_ir("chat")
		"mapa_envio":
			if not envio_mapa.is_empty():
				_cortar_mapa("Cancelled")
			_ir("inicio")
		"llamada":
			_colgar()
		_:
			_ir("inicio")


func _ir(p: String) -> void:
	pantalla = p
	cursor = 0
	_rehacer()


# ---------------------------------------------------------------- batería, agua y carga

func _gastar(delta: float) -> void:
	if carga <= 0.0:
		return
	var por_minuto: float = GASTO["base"]
	if abierto:
		por_minuto += GASTO["pantalla"]
	if luz_encendida:
		por_minuto += GASTO["linterna"]
	if vivo_queda > 0.0:
		por_minuto += GASTO["vivo"]
	if not envio_mapa.is_empty():
		por_minuto += GASTO["mapa"]
	if not llamada.is_empty():
		por_minuto += GASTO["llamada"]
	if rayas == 1:
		por_minuto *= 1.5  # con poca señal "busca antena" y gasta más
	carga = maxf(0.0, carga - por_minuto * delta / 60.0)
	if carga <= 0.0:
		_se_apaga("Battery dead")


func _se_apaga(por: String) -> void:
	luz_encendida = false
	vivo_queda = 0.0
	if not envio_mapa.is_empty():
		_cortar_mapa(por)
	if not llamada.is_empty():
		_colgar(false)
	snd_propio.stop()
	snd_tono.stop()
	if mundo and mundo.has_method("mostrar_mensaje"):
		mundo.mostrar_mensaje("Phone: " + por, 2.0)


func _cargar(delta: float) -> void:
	var antes := cargando
	cargando = ""
	var j: Node3D = mundo.jugador
	# En el refugio: cargador solar
	var r: Vector3 = mundo.get("refugio") if mundo.get("refugio") != null else Vector3.INF
	if r != Vector3.INF and j.global_position.y > -1.0 and Vector2(j.global_position.x - r.x, j.global_position.z - r.z).length() < RADIO_REFUGIO:
		cargando = "refugio"
		carga = minf(100.0, carga + CARGA_REFUGIO * delta)
	# Enchufado a la bici
	if bici_cargando:
		var b := bici_cargando
		var cerca: bool = is_instance_valid(b) and (mundo.get("bici_actual") == b or b.global_position.distance_to(j.global_position) < 3.0)
		if not cerca:
			_desenchufar("Cable unplugged")
		elif float(b.bateria) <= 0.0:
			_desenchufar("Bike battery empty")
		elif carga >= 100.0:
			_desenchufar("Phone fully charged")
		else:
			cargando = "bici"
			carga = minf(100.0, carga + CARGA_BICI * delta)
			b.bateria = maxf(0.0, float(b.bateria) - COSTE_BICI * delta)
	if cargando != antes and cargando == "refugio" and carga < 99.0:
		mundo.mostrar_mensaje("Phone charging (solar charger at the shelter)", 2.0)


## Bicis eléctricas a mano (montado o a menos de 2,5 m).
func _bici_cerca() -> Node3D:
	var j: Node3D = mundo.jugador
	var b: Node3D = mundo.get("bici_actual")
	if b and b.get("tipo") == "ebike":
		return b
	var mejor: Node3D = null  # la más cercana; si hay varias, mejor una con batería
	var puntos := INF
	for otra in get_tree().get_nodes_in_group("bicis"):
		var d: float = otra.global_position.distance_to(j.global_position)
		if otra.get("tipo") == "ebike" and d < 2.5:
			var p := d + (0.0 if float(otra.bateria) > 0.5 else 10.0)
			if p < puntos:
				puntos = p
				mejor = otra
	return mejor


func _enchufar() -> void:
	var b := _bici_cerca()
	if b == null:
		_avisar("No e-bike next to you")
		return
	if float(b.bateria) <= 0.5:
		_avisar("The bike battery is empty")
		return
	bici_cargando = b
	_avisar("Plugged into the bike")


func _desenchufar(por := "Unplugged") -> void:
	bici_cargando = null
	_avisar(por)


## Se moja: en la mano con lluvia (rápido), en el bolsillo si estás empapado (despacio),
## de golpe si el agua te llega a los bolsillos. Mojado falla: parpadea y se apaga a ratos.
func _mojarse(delta: float) -> void:
	var j: Node3D = mundo.jugador
	var lluvia: float = clima.valor("lluvia") if clima else 0.0
	var a_la_intemperie: bool = lluvia > 0.05 and not _cubierto
	var sube := 0.0
	if a_la_intemperie:
		sube = lluvia / (18.0 if abierto else 140.0)
	var sup: Node = mundo.get("supervivencia")
	if sup and float(sup.mojado) > 0.6 and not abierto:
		sube = maxf(sube, 1.0 / 200.0)
	var agua: Node = j.get("agua_comp")
	if agua and float(agua.hondo) > 0.85:
		if humedad < 0.9:
			_avisar("Your phone got soaked!")
		humedad = 1.0
	if sube > 0.0:
		humedad = minf(1.0, humedad + sube * delta)
	else:
		humedad = maxf(0.0, humedad - delta / (110.0 if _cubierto else 180.0))
	# Apagones
	if apagon > 0.0:
		apagon -= delta
		if apagon <= 0.0 and carga > 0.0:
			rayas = Senal.rayitas(calidad)
	elif humedad > 0.35 and carga > 0.0 and randf() < (humedad - 0.35) * 0.3 * delta:
		apagon = randf_range(1.0, 4.0) * (0.5 + humedad)
		rayas = 0
		_se_apaga("wet, it switched off")
	# Parpadeo de la pantalla
	_parpadeo = 0.0
	if humedad > 0.2 and randf() < humedad * 0.15:
		_parpadeo = randf_range(0.3, 0.9)


# ---------------------------------------------------------------- linterna

func alternar_luz() -> void:
	if not funciona():
		return
	luz_encendida = not luz_encendida


func _mover_luz() -> void:
	var on: bool = luz_encendida and funciona() and not mundo.supervivencia.esta_muerto and mundo.get("coche_actual") == null
	if luz.visible != on:
		luz.visible = on
	if not on:
		return
	var j: Node3D = mundo.jugador
	if mundo.get("primera_persona") and mundo.camara:
		var c: Camera3D = mundo.camara
		luz.global_transform = c.global_transform.translated_local(Vector3(-0.15, -0.2, -0.1))
		return
	var delante := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var desde := j.global_position + Vector3(0, 1.15, 0) + delante * 0.35
	luz.global_position = desde
	luz.look_at(desde + delante * 4.0 + Vector3(0, -1.0, 0), Vector3.UP)


# ---------------------------------------------------------------- timbre y ruido

## Suena tu celular: "mensaje" (un aviso corto) o "llamada" (en bucle hasta que contestes).
func sonar(que: String) -> void:
	if not funciona():
		return
	var radio := 0.0
	match modo_sonido:
		"timbre":
			snd_propio.stream = Tonos.de("timbre" if que == "llamada" else "aviso")
			snd_propio.volume_db = -6.0
			snd_propio.play()
			radio = RUIDO_TIMBRE
		"vibrar":
			snd_propio.stream = Tonos.de("vibracion")
			snd_propio.volume_db = -10.0
			snd_propio.play()
			radio = RUIDO_VIBRAR
		_:
			return
	if que != "llamada":
		get_tree().create_timer(1.6).timeout.connect(func():
			if llamada.is_empty() or llamada.get("estado") != "entrante":
				snd_propio.stop())
	_hacer_ruido(radio, 2.0 if que != "llamada" else 25.0)


func _silenciar_si_suena() -> void:
	if llamada.is_empty() or llamada.get("estado") != "entrante":
		snd_propio.stop()


## El ruido del timbre: los infectados de cerca van a mirar. Online, también se oye en los otros
## ordenadores (en tu muñeco) y el anfitrión, que es quien manda en los infectados, los hace venir.
func _hacer_ruido(radio: float, segundos: float) -> void:
	if radio <= 0.0:
		return
	var p: Vector3 = mundo.jugador.global_position
	if not Red.activa() or Red.es_anfitrion():
		atraer(p, radio)
	if Red.activa():
		Red.cel_mandar(0, "suena", [radio, segundos])


## Los infectados que están a menos de "radio" metros de "p" van a ver qué suena.
func atraer(p: Vector3, radio: float) -> void:
	if radio <= 0.0:
		return
	var lluvia: float = clima.valor("lluvia") if clima else 0.0
	radio *= 1.0 - 0.3 * lluvia  # la lluvia tapa el timbre
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.get("remoto") or not e.has_method("oir_grunido"):
			continue
		var d := Vector2(e.global_position.x - p.x, e.global_position.z - p.z).length()
		if d < radio:
			e.oir_grunido(p, randf_range(0.3, 1.0) + d * 0.05)


func cambiar_sonido() -> void:
	modo_sonido = {"timbre": "vibrar", "vibrar": "silencio", "silencio": "timbre"}[modo_sonido]
	if modo_sonido == "vibrar":
		snd_propio.stream = Tonos.de("vibracion")
		snd_propio.volume_db = -10.0
		snd_propio.play()
		get_tree().create_timer(0.8).timeout.connect(func(): if llamada.is_empty(): snd_propio.stop())


func _icono_sonido() -> String:
	return {"timbre": "♪", "vibrar": "≈", "silencio": "×"}[modo_sonido]


# ---------------------------------------------------------------- contactos

## Los otros jugadores de la partida (id de red).
func _jugadores() -> Array:
	var lista := []
	if not Red.activa():
		return lista
	var yo := multiplayer.get_unique_id()
	for id in Red.jugadores:
		if int(id) != yo:
			lista.append(int(id))
	return lista


func _nombre(id: int) -> String:
	return str(Red.jugadores.get(id, {}).get("nombre", "Player"))


func _rayas_de(id: int) -> int:
	var c: Dictionary = contactos.get(id, {})
	if c.is_empty() or Time.get_ticks_msec() - int(c.get("oido", 0)) > 6000:
		return 0
	return int(c.get("rayas", 0))


func _visto(id: int) -> String:
	var c: Dictionary = contactos.get(id, {})
	if c.is_empty() or int(c.get("visto", 0)) == 0:
		return "never"
	var s := (Time.get_ticks_msec() - int(c["visto"])) / 1000
	if s < 60:
		return "%ds ago" % s
	if s < 3600:
		return "%dm ago" % (s / 60)
	return "%dh ago" % (s / 3600)


## Línea de un contacto: "Pablo ▂▄▆·" o "Pablo · no signal (seen 2m ago)".
func _linea_contacto(id: int) -> String:
	var r := _rayas_de(id)
	if r > 0:
		return "%s %s" % [_nombre(id), Senal.dibujo(r)]
	return "%s · no signal (seen %s)" % [_nombre(id), _visto(id)]


## Contactos de antes del apagón (nunca contestan).
func _viejos() -> Array:
	var nombres := []
	for m in MENSAJES_VIEJOS:
		if not m[0] in nombres:
			nombres.append(m[0])
	return nombres


# ---------------------------------------------------------------- mensajes

func _conv(clave: String) -> Array:
	if not conversaciones.has(clave):
		conversaciones[clave] = []
	return conversaciones[clave]


func _hora() -> String:
	if reloj == null:
		return "--:--"
	var total := int(reloj.minutos)
	return "%02d:%02d" % [total / 60, total % 60]


## Escribe un mensaje en la conversación "clave". Sale ya si hay señal, o queda pendiente (⌛).
func mandar_mensaje(clave: String, texto: String) -> void:
	texto = texto.strip_edges().left(60)
	if texto == "":
		return
	_id_mensaje += 1
	var id := "%d_%d" % [multiplayer.get_unique_id() if Red.activa() else 1, _id_mensaje]
	var entrada := {"de": "me", "texto": texto, "estado": "pendiente", "hora": _hora(), "id": id, "faltan": 0}
	_conv(clave).append(entrada)
	var destinos := []
	if clave == "todos":
		destinos = _jugadores()
	elif clave.begins_with("p"):
		destinos = [int(clave.substr(1))]
	else:
		destinos = [-1]  # contacto viejo: nunca llega
	entrada["faltan"] = destinos.size()
	for d in destinos:
		salida.append({"id": id, "clave": clave, "para": d, "texto": texto, "entrada": entrada})
	_vaciar_salida()
	if entrada["estado"] == "pendiente":
		_avisar("No signal: it will send itself later" if rayas == 0 else "Waiting for them to have signal")


## Lo pendiente sale solo cuando los dos tenéis señal.
func _vaciar_salida() -> void:
	if salida.is_empty() or rayas == 0 or not funciona():
		return
	for s in salida.duplicate():
		var para: int = s["para"]
		if para < 0 or not Red.activa() or not Red.jugadores.has(para) or _rayas_de(para) == 0:
			continue
		Red.cel_mandar(para, "msg", [s["id"], s["clave"] == "todos", s["texto"]])
		salida.erase(s)
		var e: Dictionary = s["entrada"]
		e["faltan"] = int(e["faltan"]) - 1
		if int(e["faltan"]) <= 0:
			e["estado"] = "enviado"


func _recibir_mensaje(desde: int, al_grupo: bool, texto: String) -> void:
	var clave := "todos" if al_grupo else "p%d" % desde
	_conv(clave).append({"de": _nombre(desde), "texto": texto, "estado": "leido", "hora": _hora()})
	if not (abierto and pantalla == "chat" and chat_con == clave):
		no_leidos[clave] = int(no_leidos.get(clave, 0)) + 1
		mundo.mostrar_mensaje("📱 %s: %s  (M)" % [_nombre(desde), texto.left(40)], 3.0)
	sonar("mensaje")


func _total_no_leidos() -> int:
	var n := 0
	for k in no_leidos:
		n += int(no_leidos[k])
	return n


## De vez en cuando llega una alerta automática (si hay señal). Suena: cuidado con los infectados.
func _alerta_automatica() -> void:
	if reloj == null or rayas == 0:
		return
	if _alerta_dia == -1:
		_alerta_dia = int(reloj.dia)  # el primer día no: la primera llega mañana
		return
	if int(reloj.dia) == _alerta_dia or float(reloj.minutos) < _alerta_minuto:
		return
	_alerta_dia = int(reloj.dia)
	_alerta_minuto = randf_range(8.0, 21.0) * 60.0
	var clave := "viejo:ALERT"
	_conv(clave).append({"de": "ALERT", "texto": ALERTAS[randi() % ALERTAS.size()], "estado": "leido", "hora": _hora()})
	no_leidos[clave] = int(no_leidos.get(clave, 0)) + 1
	mundo.mostrar_mensaje("📱 Emergency alert on your phone  (M)", 3.0)
	sonar("mensaje")


# ---------------------------------------------------------------- ubicación

func mandar_ubicacion(en_vivo: bool) -> void:
	if rayas == 0:
		_avisar("No signal")
		return
	var con_senal := 0
	for id in _jugadores():
		if _rayas_de(id) > 0:
			con_senal += 1
	if _jugadores().is_empty():
		_avisar("Nobody else is in the game")
		return
	if en_vivo:
		vivo_queda = VIVO_SEGUNDOS
		_t_vivo = 0.0
		_avisar("Live location ON (2 min)")
	else:
		_enviar_pin(false)
		_avisar("Location sent to %d" % con_senal if con_senal > 0 else "Nobody has signal now")


func _enviar_pin(en_vivo: bool) -> void:
	var p: Vector3 = mundo.jugador.global_position
	var error: float = ERROR_PIN[clampi(rayas, 0, 4)]
	var a := randf() * TAU
	var lejos := sqrt(randf()) * error
	var falso := p + Vector3(cos(a), 0, sin(a)) * lejos
	for id in _jugadores():
		if _rayas_de(id) > 0:
			Red.cel_mandar(id, "pin", [falso, error, en_vivo])


func _ubicacion_en_vivo(delta: float) -> void:
	if vivo_queda <= 0.0:
		return
	vivo_queda -= delta
	if not funciona():
		vivo_queda = 0.0
		return
	_t_vivo -= delta
	if _t_vivo <= 0.0 and rayas > 0:
		_t_vivo = VIVO_CADA
		_enviar_pin(true)
	if vivo_queda <= 0.0:
		_avisar("Live location OFF")


func _recibir_pin(desde: int, pos: Vector3, error: float, en_vivo: bool) -> void:
	if rayas == 0:
		return  # sin señal no te llega
	var nuevo := true
	for p in pines:
		if p["peer"] == desde:
			nuevo = false
			p["pos"] = pos
			p["error"] = error
			p["nacido"] = Time.get_ticks_msec()
			p["vivo"] = en_vivo
	if nuevo:
		pines.append({"peer": desde, "nombre": _nombre(desde), "pos": pos, "error": error, "nacido": Time.get_ticks_msec(), "vivo": en_vivo})
		mundo.mostrar_mensaje("📍 %s shared their location (see the map)" % _nombre(desde), 3.0)


## Lo llaman el minimapa y el mapa para dibujar los pines compartidos.
##   lienzo: dónde dibujar · a_pantalla: Callable(Vector3) -> Vector2 · px_por_metro · dentro: Callable(Vector2) -> bool
func dibujar_pines(lienzo: CanvasItem, a_pantalla: Callable, px_por_metro: float, dentro: Callable, con_nombre := true) -> void:
	var ahora := Time.get_ticks_msec()
	for p in pines.duplicate():
		var edad := (ahora - int(p["nacido"])) / 1000.0
		if edad > PIN_SEGUNDOS:
			pines.erase(p)
			continue
		var alfa := clampf((PIN_SEGUNDOS - edad) / (PIN_SEGUNDOS * 0.35), 0.0, 1.0)  # se desvanece al final
		var m: Vector2 = a_pantalla.call(p["pos"])
		if not dentro.call(m):
			continue
		var color := Color(0.35, 0.75, 1.0) if p["vivo"] else Color(1.0, 0.55, 0.85)
		var r := float(p["error"]) * px_por_metro
		if r > 4.0:
			lienzo.draw_circle(m, r, Color(color, 0.14 * alfa))
			lienzo.draw_arc(m, r, 0.0, TAU, 32, Color(color, 0.6 * alfa), 1.5)
		lienzo.draw_circle(m, 5.5, Color(0, 0, 0, 0.8 * alfa))
		lienzo.draw_circle(m, 4.0, Color(color, alfa))
		if con_nombre:
			var f: Font = lienzo.get_theme_default_font()
			lienzo.draw_string(f, m + Vector2(8, 4), str(p["nombre"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.9 * alfa))


# ---------------------------------------------------------------- mandar el mapa

func empezar_mapa(id: int) -> void:
	if rayas == 0:
		_avisar("No signal")
		return
	if _rayas_de(id) == 0:
		_avisar("%s has no signal" % _nombre(id))
		return
	envio_mapa = {"para": id, "nombre": _nombre(id), "progreso": 0.0}
	_ir("mapa_envio")


func _mandando_mapa(delta: float) -> void:
	if envio_mapa.is_empty():
		return
	var id: int = envio_mapa["para"]
	var peor := mini(rayas, _rayas_de(id))
	if not funciona():
		_cortar_mapa("Phone switched off")
		return
	if peor == 0 or not Red.jugadores.has(id):
		_cortar_mapa("Signal lost: transfer cut")
		return
	if peor == 1 and randf() < 0.02 * delta:
		_cortar_mapa("Weak signal: transfer cut")
		return
	envio_mapa["progreso"] = minf(1.0, float(envio_mapa["progreso"]) + delta / MAPA_SEGUNDOS[peor])
	if float(envio_mapa["progreso"]) >= 1.0:
		Red.cel_mandar(id, "mapa", [datos_mapa()])
		_conv("p%d" % id).append({"de": "me", "texto": "[Map sent]", "estado": "enviado", "hora": _hora()})
		_avisar("Map sent to %s ✓" % envio_mapa["nombre"])
		envio_mapa = {}
		if pantalla == "mapa_envio":
			_ir("inicio")


func _cortar_mapa(por: String) -> void:
	if envio_mapa.is_empty():
		return
	envio_mapa = {}
	_avisar(por)
	if mundo:
		mundo.mostrar_mensaje("Map: " + por, 2.5)


## Lo que se manda: con el mapa de papel (nodo "Descubierto"), lo descubierto y las notas;
## si no, los sitios que ya conoces.
func datos_mapa() -> Dictionary:
	var d := {"sitios": mundo.vinetas_vistas.duplicate()}
	var desc: Node = mundo.get_node_or_null("Descubierto")
	if desc and desc.has_method("datos_guardar"):
		d["papel"] = desc.datos_guardar()
	return d


func _recibir_mapa(desde: int, d: Dictionary) -> void:
	var nuevos := 0
	for s in d.get("sitios", []):
		if not s in mundo.vinetas_vistas:
			mundo.vinetas_vistas.append(s)
			nuevos += 1
	var desc: Node = mundo.get_node_or_null("Descubierto")
	if desc and d.has("papel") and desc.has_method("unir"):
		desc.unir(d["papel"])
		var ids := {}
		for n in desc.notas:
			ids[n.get("id", "")] = true
		for n in d["papel"].get("notas", []):
			if n is Dictionary and not ids.has(n.get("id", "")):
				desc.notas.append(n.duplicate())
				nuevos += 1
		desc.notas_cambiadas.emit()
	var clave := "p%d" % desde
	_conv(clave).append({"de": _nombre(desde), "texto": "[Map received: %d new]" % nuevos, "estado": "leido", "hora": _hora()})
	mundo.mostrar_mensaje("📱 %s sent you their map (%d new)" % [_nombre(desde), nuevos], 3.5)
	sonar("mensaje")


# ---------------------------------------------------------------- llamadas (sin voz todavía)

func llamar(clave: String) -> void:
	if rayas == 0:
		_avisar("No signal")
		snd_tono.stream = Tonos.de("ocupado")
		snd_tono.play()
		return
	llamada = {"clave": clave, "para": int(clave.substr(1)) if clave.begins_with("p") else -1, "estado": "llamando", "t": 0.0}
	snd_tono.stream = Tonos.de("tono_llamada")
	snd_tono.play()
	var para: int = llamada["para"]
	if para >= 0 and _rayas_de(para) > 0:
		Red.cel_mandar(para, "llama", [])
	_ir("llamada")


func _llamada_en_curso(delta: float) -> void:
	if llamada.is_empty():
		return
	llamada["t"] = float(llamada["t"]) + delta
	var t: float = llamada["t"]
	var para: int = llamada["para"]
	match llamada["estado"]:
		"llamando":
			var nadie := para < 0 or not Red.jugadores.has(para) or _rayas_de(para) == 0
			if (nadie and t > 8.0) or t > 30.0:
				_fin_llamada("No answer" if not nadie or para < 0 else "Not available")
				if para >= 0 and not nadie:
					Red.cel_mandar(para, "cuelga", [])
		"entrante":
			_t_ruido_llamada(delta)
			if t > 25.0:
				Red.cel_mandar(para, "cuelga", [])
				_fin_llamada("Missed call from " + _nombre(para))
		"hablando":
			if rayas == 0 or _rayas_de(para) == 0 or not Red.jugadores.has(para):
				Red.cel_mandar(para, "cuelga", [])
				_fin_llamada("Call dropped (signal)")


## Mientras suena una llamada entrante, el timbre sigue llamando a los infectados.
var _t_timbre := 0.0
func _t_ruido_llamada(delta: float) -> void:
	_t_timbre -= delta
	if _t_timbre <= 0.0:
		_t_timbre = 4.0
		_hacer_ruido(RUIDO_TIMBRE if modo_sonido == "timbre" else (RUIDO_VIBRAR if modo_sonido == "vibrar" else 0.0), 4.5)


func _colgar(avisar_al_otro := true) -> void:
	if llamada.is_empty():
		_ir("inicio")
		return
	if avisar_al_otro and int(llamada["para"]) >= 0:
		Red.cel_mandar(int(llamada["para"]), "cuelga", [])
	_fin_llamada("Call ended")


func _contestar() -> void:
	if llamada.is_empty() or llamada["estado"] != "entrante":
		return
	llamada["estado"] = "hablando"
	llamada["t"] = 0.0
	snd_propio.stop()
	Red.cel_mandar(int(llamada["para"]), "atiende", [])


func _fin_llamada(por: String) -> void:
	llamada = {}
	snd_propio.stop()
	snd_tono.stop()
	if por != "Call ended":
		snd_tono.stream = Tonos.de("ocupado")
		snd_tono.play()
	_avisar(por)
	if pantalla == "llamada":
		_ir("inicio")


func _llamada_entrante(desde: int) -> void:
	if not funciona() or rayas == 0 or not llamada.is_empty():
		Red.cel_mandar(desde, "cuelga", [])
		return
	llamada = {"clave": "p%d" % desde, "para": desde, "estado": "entrante", "t": 0.0}
	_t_timbre = 4.0
	sonar("llamada")
	mundo.mostrar_mensaje("📱 Incoming call from %s  (M to answer)" % _nombre(desde), 4.0)
	if abierto:
		_ir("llamada")


# ---------------------------------------------------------------- lo que llega por la red (scripts/red.gd)

## Otro jugador dice cómo está su señal (cada 1,5 s).
func red_estado(desde: int, sus_rayas: int) -> void:
	var c: Dictionary = contactos.get(desde, {})
	c["rayas"] = sus_rayas
	c["oido"] = Time.get_ticks_msec()
	if sus_rayas > 0:
		c["visto"] = Time.get_ticks_msec()
	contactos[desde] = c


func red_recibir(desde: int, que: String, datos: Array) -> void:
	if mundo == null:
		return
	match que:
		"suena":
			# El teléfono de otro suena: se oye en su muñeco; el anfitrión hace venir a los infectados
			var r = Red.remotos.get(desde)
			if r and is_instance_valid(r):
				snd_remoto.global_position = r.global_position + Vector3(0, 1.0, 0)
				snd_remoto.stream = Tonos.de("timbre" if float(datos[0]) >= RUIDO_TIMBRE - 0.1 else "vibracion")
				if float(datos[0]) > 0.0:
					snd_remoto.play()
					_t_ruido = minf(float(datos[1]), 4.5)
				if Red.es_anfitrion():
					atraer(r.global_position, float(datos[0]))
			return
	if not funciona():
		return  # apagado: no llega nada (los mensajes se vuelven a mandar más tarde)
	match que:
		"msg":
			_recibir_mensaje(desde, bool(datos[1]), str(datos[2]))
		"pin":
			_recibir_pin(desde, datos[0], float(datos[1]), bool(datos[2]))
		"mapa":
			_recibir_mapa(desde, datos[0])
		"llama":
			_llamada_entrante(desde)
		"atiende":
			if not llamada.is_empty() and int(llamada["para"]) == desde and llamada["estado"] == "llamando":
				llamada["estado"] = "hablando"
				llamada["t"] = 0.0
				snd_tono.stop()
		"cuelga":
			if not llamada.is_empty() and int(llamada["para"]) == desde:
				_fin_llamada("Call ended" if llamada["estado"] == "hablando" else ("No answer" if llamada["estado"] == "llamando" else "Missed call from " + _nombre(desde)))


# ---------------------------------------------------------------- escribir texto libre

func _empezar_texto() -> void:
	escribiendo = true
	pantalla = "escribir"
	# Mientras escribes, las teclas no mueven a Guido ni abren nada: se apartan las acciones
	_acciones_guardadas.clear()
	for a in InputMap.get_actions():
		if str(a).begins_with("ui_"):
			continue
		_acciones_guardadas[a] = InputMap.action_get_events(a)
		InputMap.action_erase_events(a)
	campo_texto.text = ""
	campo_texto.visible = true
	campo_texto.grab_focus()
	_rehacer()


func _teclas_campo(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and evento.keycode == KEY_ESCAPE:
		campo_texto.accept_event()
		_terminar_texto(false)


func _terminar_texto(mandar: bool) -> void:
	if not escribiendo:
		return
	escribiendo = false
	for a in _acciones_guardadas:
		for e in _acciones_guardadas[a]:
			InputMap.action_add_event(a, e)
	_acciones_guardadas.clear()
	campo_texto.release_focus()
	campo_texto.visible = false
	if mandar and campo_texto.text.strip_edges() != "":
		mandar_mensaje(chat_con, campo_texto.text)
	pantalla = "chat"
	_rehacer()


# ---------------------------------------------------------------- pantallas

func _avisar(texto: String) -> void:
	_resultado = texto
	_t_resultado = 3.0


## Rehace el texto de la pantalla y la lista de opciones.
func _rehacer() -> void:
	if aparato == null:
		return
	var tiene_senal := rayas > 0
	lbl_estado.text = ("%s %s" % [Senal.dibujo(rayas), _icono_sonido()]) if funciona() else ""
	if luz_encendida:
		lbl_estado.text += " ☀"
	lbl_bateria.text = ("⚡" if cargando != "" else "") + "%d%%" % bateria()
	barra.visible = false
	opciones = []
	var cuerpo := ""
	var titulo := ""
	var pie := "1-9 choose · N next · 0 back"
	match pantalla:
		"inicio":
			if _climas_en.is_empty():
				_climas_en = load("res://scripts/hud.gd").CLIMAS_EN
			var dia: String = _climas_en.get(clima.nombre(), clima.nombre()) if clima else ""
			titulo = "%s  Day %d" % [_hora(), reloj.dia if reloj else 1]
			cuerpo = dia + ("" if tiene_senal else "  · NO SIGNAL") + "\n"
			var nl := _total_no_leidos()
			opciones = [
				["Messages" + (" (%d new)" % nl if nl > 0 else ""), func(): _ir("mensajes")],
				["Contacts", func(): _ir("contactos")],
				["Share location" + (" (LIVE)" if vivo_queda > 0.0 else ""), func(): _ir("ubicacion")],
				["Send map", func(): _ir("mapa_elegir")],
				["Call", func(): _ir("llamar")],
				["Flashlight: " + ("ON" if luz_encendida else "off"), alternar_luz],
				["Sound: " + {"timbre": "ring", "vibrar": "vibrate", "silencio": "silent"}[modo_sonido], cambiar_sonido],
				["Charge" + (" (plugged in)" if bici_cargando else ""), func(): _ir("cargar")],
			]
			pie = "1-9 choose · N next · M put away"
		"mensajes":
			titulo = "Messages"
			if Red.activa() and _jugadores().size() > 1:
				opciones.append([_fila_conv("todos", "Everyone"), _abrir_chat.bind("todos")])
			for id in _jugadores():
				opciones.append([_fila_conv("p%d" % id, _nombre(id)), _abrir_chat.bind("p%d" % id)])
			if conversaciones.has("viejo:ALERT"):
				opciones.append([_fila_conv("viejo:ALERT", "ALERT"), _abrir_chat.bind("viejo:ALERT")])
			for n in _viejos():
				opciones.append([_fila_conv("viejo:" + n, n), _abrir_chat.bind("viejo:" + n)])
		"chat":
			titulo = _titulo_conv(chat_con)
			var lista: Array = _conv(chat_con)
			var lineas := []
			for i in range(maxi(0, lista.size() - 4), lista.size()):
				var m: Dictionary = lista[i]
				var marca := ""
				if m["de"] == "me":
					marca = " ⌛" if m["estado"] == "pendiente" else " ✓"
				lineas.append("%s: %s%s" % ["Me" if m["de"] == "me" else m["de"], m["texto"], marca])
			cuerpo = "\n".join(lineas) if not lineas.is_empty() else "(no messages)"
			if chat_con != "viejo:ALERT":
				opciones = [["Quick reply…", func(): _ir("frases")], ["Type…", _empezar_texto]]
		"frases":
			titulo = "Quick reply"
			for f in FRASES:
				opciones.append([f, func(): mandar_mensaje(chat_con, f); _ir("chat")])
		"escribir":
			titulo = "Type a message"
			cuerpo = "To: %s\n\nEnter: send · Esc: cancel" % _titulo_conv(chat_con)
			pie = ""
		"contactos":
			titulo = "Contacts"
			if not Red.activa():
				cuerpo = "Nobody online.\n"
			for id in _jugadores():
				opciones.append([_linea_contacto(id), func(): contacto_sel = "p%d" % id; _ir("contacto")])
			for n in _viejos():
				opciones.append([n + " · no signal (seen 41 days ago)", func(): contacto_sel = "viejo:" + n; _ir("contacto")])
		"contacto":
			titulo = _titulo_conv(contacto_sel)
			if contacto_sel.begins_with("p"):
				cuerpo = _linea_contacto(int(contacto_sel.substr(1))) + "\n"
			opciones = [["Message", _abrir_chat.bind(contacto_sel)], ["Call", llamar.bind(contacto_sel)]]
			if contacto_sel.begins_with("p"):
				opciones.append(["Send map", empezar_mapa.bind(int(contacto_sel.substr(1)))])
		"ubicacion":
			titulo = "Share location"
			cuerpo = "Everyone online sees a pin on their map for 3 min. Weak signal = imprecise pin.\n"
			if vivo_queda > 0.0:
				cuerpo += "LIVE: %d s left\n" % int(vivo_queda)
			opciones = [["Snapshot (cheap)", mandar_ubicacion.bind(false)]]
			if vivo_queda > 0.0:
				opciones.append(["Stop live", func(): vivo_queda = 0.0; _avisar("Live location OFF")])
			else:
				opciones.append(["Live, 2 min (battery!)", mandar_ubicacion.bind(true)])
		"mapa_elegir":
			titulo = "Send map to…"
			cuerpo = "Sends the places you found" + (" and your notes" if mundo.get_node_or_null("Descubierto") else "") + ". Slower with weak signal; it can cut.\n"
			if _jugadores().is_empty():
				cuerpo += "\nNobody online."
			for id in _jugadores():
				opciones.append([_linea_contacto(id), empezar_mapa.bind(id)])
		"mapa_envio":
			titulo = "Sending map"
			if envio_mapa.is_empty():
				cuerpo = "Done."
			else:
				var peor := mini(rayas, _rayas_de(int(envio_mapa["para"])))
				var falta: float = (1.0 - float(envio_mapa["progreso"])) * float(MAPA_SEGUNDOS[maxi(peor, 1)])
				cuerpo = "To %s\n%d%%   ~%d s\nSignal: %s\n" % [envio_mapa["nombre"], int(float(envio_mapa["progreso"]) * 100.0), int(falta), Senal.dibujo(peor)]
				barra.visible = true
				barra.value = float(envio_mapa["progreso"]) * 100.0
			opciones = [["Cancel", func(): _cortar_mapa("Cancelled"); _ir("inicio")]]
		"llamar":
			titulo = "Call"
			for id in _jugadores():
				opciones.append([_linea_contacto(id), llamar.bind("p%d" % id)])
			for n in _viejos():
				opciones.append([n, llamar.bind("viejo:" + n)])
		"llamada":
			if llamada.is_empty():
				titulo = "Call"
				cuerpo = "Call ended."
			else:
				titulo = _titulo_conv(llamada["clave"])
				var t := int(llamada["t"])
				match llamada["estado"]:
					"llamando":
						cuerpo = "Calling…\n☎ ringing on their side"
						opciones = [["Hang up", _colgar]]
					"entrante":
						cuerpo = "INCOMING CALL\n☎ ☎ ☎"
						opciones = [["Answer", _contestar], ["Reject", _colgar]]
					"hablando":
						cuerpo = "Connected %02d:%02d\n\n(Voice calls aren't in the game yet: no audio.)" % [t / 60, t % 60]
						opciones = [["Hang up", _colgar]]
		"cargar":
			titulo = "Charge"
			cuerpo = "Battery %d%%. At your shelter it charges by itself (solar charger).\n" % bateria()
			if cargando == "refugio":
				cuerpo += "Charging at the shelter ⚡\n"
			if bici_cargando:
				cuerpo += "Plugged into the bike (bike %d%%)\n" % int(bici_cargando.bateria)
				opciones = [["Unplug", _desenchufar.bind("Unplugged")]]
			else:
				opciones = [["Plug into the e-bike", _enchufar]]
	if opciones.size() > 0:
		cursor = clampi(cursor, 0, opciones.size() - 1)
	var filas := []
	for i in opciones.size():
		filas.append(("▶" if i == cursor else "  ") + "%d %s" % [i + 1, opciones[i][0]])
	if humedad > 0.3:
		cuerpo = "(wet!) " + cuerpo
	lbl_titulo.text = titulo
	var mostrado := cuerpo + ("\n" if cuerpo != "" and not cuerpo.ends_with("\n") else "") + "\n".join(filas)
	if _t_resultado > 0.0 and _resultado != "":
		mostrado = "» " + _resultado + "\n" + mostrado
	lbl_cuerpo.text = mostrado
	lbl_pie.text = pie
	# Apagado / mojado
	if carga <= 0.0:
		velo.visible = true
		velo.color = Color(0.03, 0.04, 0.03)
	elif apagon > 0.0:
		velo.visible = true
		velo.color = Color(0.03, 0.04, 0.03)
	elif _parpadeo > 0.0:
		velo.visible = true
		velo.color = Color(0.03, 0.04, 0.03, _parpadeo)
	else:
		velo.visible = false


func _abrir_chat(clave: String) -> void:
	chat_con = clave
	no_leidos.erase(clave)
	_ir("chat")


func _titulo_conv(clave: String) -> String:
	if clave == "todos":
		return "Everyone"
	if clave.begins_with("p"):
		return _nombre(int(clave.substr(1)))
	return clave.trim_prefix("viejo:")


func _fila_conv(clave: String, nombre: String) -> String:
	var n := int(no_leidos.get(clave, 0))
	var pendiente := false
	for s in salida:
		if s["clave"] == clave:
			pendiente = true
	return nombre + (" (%d)" % n if n > 0 else "") + (" ⌛" if pendiente else "")


# ---------------------------------------------------------------- guardar y cargar

func guardar() -> Dictionary:
	var viejas := {}
	for k in conversaciones:
		if str(k).begins_with("viejo:"):
			var lista := []
			for m in conversaciones[k]:
				lista.append({"de": m["de"], "texto": m["texto"], "estado": m["estado"], "hora": m["hora"]})
			viejas[k] = lista
	return {"carga": carga, "humedad": humedad, "modo": modo_sonido, "conversaciones": viejas, "alerta_dia": _alerta_dia}


func cargar(d: Dictionary) -> void:
	if d.is_empty():
		return
	carga = float(d.get("carga", carga))
	humedad = float(d.get("humedad", 0.0))
	modo_sonido = str(d.get("modo", "timbre"))
	_alerta_dia = int(d.get("alerta_dia", -1))
	var viejas: Dictionary = d.get("conversaciones", {})
	for k in viejas:
		conversaciones[k] = viejas[k]
	_rehacer()


## Lo 3D (la luz y el sonido del teléfono de otro) cuelga del mundo, no de esta capa 2D.
func _al_mundo(n: Node3D) -> void:
	if mundo:
		mundo.add_child.call_deferred(n)
	else:
		add_child(n)


func _exit_tree() -> void:
	for n in [luz, snd_remoto]:
		if is_instance_valid(n) and n.get_parent() != self:
			n.queue_free()
	if escribiendo:
		_terminar_texto(false)  # que no se queden las teclas apartadas

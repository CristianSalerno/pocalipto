extends CanvasLayer
## VITRINA DEL CLIMA (F7, o desde el menú de desarrollo F2): para probar cada clima sin esperar.
## El juego NO se para: se ve el clima de verdad alrededor. Se maneja con el ratón o con teclas:
##   1 a 9: elegir el clima (de golpe o poco a poco, según "Change")
##   [ y ]: una hora menos / más · T (mantener): el tiempo corre rápido, como siempre
##   R: un rayo al azar · N: un rayo encima tuyo
##   P: dejar el clima quieto (no cambia solo) · H: esconder el panel (las teclas siguen andando)
##   F7 o Esc: cerrar
## Abajo, cada efecto de la tormenta se puede apagar para comparar (rayos, sombras, fogonazo, sonidos...).

const CLIMA := preload("res://scripts/clima.gd")
const TORMENTA := preload("res://scripts/3d/tormenta_3d.gd")
const MOJADO := preload("res://scripts/3d/mojado_3d.gd")
const NOMBRES_EN := {
	"despejado": "Clear", "nublado": "Cloudy", "niebla": "Fog", "niebla_densa": "Thick fog", "llovizna": "Drizzle",
	"lluvia": "Rain", "tormenta": "Storm", "relampagos": "Dry lightning", "acida": "Acid rain",
	"nevada": "Snow", "ventisca": "Blizzard",
}
const HORAS := [["Dawn", 6.5], ["Noon", 13.0], ["Dusk", 19.5], ["Night", 23.0], ["3 AM", 3.0]]
const VERDE := Color(0.4, 1.0, 0.55)

var mundo: Node
var abierta := false
var de_golpe := true  # cambiar de clima de golpe (si no, poco a poco como en el juego: 40 min del juego)
var _escondida := false
var _panel: PanelContainer
var _estado: Label
var _botones_clima := {}
var _boton_cambio: Button
var _boton_fijo: Button
var _boton_quieto: Button
var _botones_opcion := {}
var _botones_mojado := {}
var _vel_guardada := -1.0
var _raton_antes := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	layer = 39
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_panel = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.07, 0.1, 0.88)
	estilo.border_color = Color(0.45, 0.6, 1.0)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	estilo.set_content_margin_all(12)
	_panel.add_theme_stylebox_override("panel", estilo)
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.offset_left = -430
	_panel.offset_right = -12
	_panel.offset_top = 12
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_panel.add_child(col)
	var titulo := Label.new()
	titulo.text = "WEATHER SHOWCASE  (F7)"
	titulo.add_theme_font_size_override("font_size", 24)
	titulo.add_theme_color_override("font_color", Color(0.6, 0.75, 1.0))
	col.add_child(titulo)
	_estado = Label.new()
	_estado.add_theme_font_size_override("font_size", 16)
	_estado.add_theme_color_override("font_color", Color(0.85, 0.88, 0.95))
	col.add_child(_estado)
	# Los climas
	col.add_child(_subtitulo("Weather  (keys 1-9)"))
	var rejilla := GridContainer.new()
	rejilla.columns = 3
	col.add_child(rejilla)
	for i in CLIMA.ORDEN.size():
		var c: String = CLIMA.ORDEN[i]
		var b := _boton("%d · %s" % [i + 1, NOMBRES_EN[c]], func(): elegir_clima(c))
		b.custom_minimum_size = Vector2(128, 0)
		rejilla.add_child(b)
		_botones_clima[c] = b
	var fila := HBoxContainer.new()
	col.add_child(fila)
	_boton_cambio = _boton("", func(): de_golpe = not de_golpe; _refrescar())
	fila.add_child(_boton_cambio)
	_boton_fijo = _boton("", func(): mundo.clima.fijo = not mundo.clima.fijo; _refrescar())
	fila.add_child(_boton_fijo)
	# La hora
	col.add_child(_subtitulo("Time of day  ([ ] one hour · hold T: fast)"))
	var horas := HBoxContainer.new()
	col.add_child(horas)
	horas.add_child(_boton("-1h", func(): mover_hora(-1.0)))
	for h in HORAS:
		var hora: float = h[1]
		horas.add_child(_boton(h[0], func(): poner_hora(hora)))
	horas.add_child(_boton("+1h", func(): mover_hora(1.0)))
	_boton_quieto = _boton("", _alternar_quieto)
	col.add_child(_boton_quieto)
	# Rayos a mano
	col.add_child(_subtitulo("Lightning  (R: random · N: right above you)"))
	var rayos := HBoxContainer.new()
	col.add_child(rayos)
	rayos.add_child(_boton("Above you", func(): _rayo(30.0)))
	rayos.add_child(_boton("Close", func(): _rayo(110.0)))
	rayos.add_child(_boton("Mid", func(): _rayo(300.0)))
	rayos.add_child(_boton("Horizon", func(): _rayo(800.0)))
	# Interruptores de cada efecto
	col.add_child(_subtitulo("Effects (turn off to compare)"))
	for o in TORMENTA.OPCIONES:
		var clave_o: String = o[0]
		var b := _boton("", func(): TORMENTA.activo[clave_o] = not TORMENTA.activo[clave_o]; _refrescar())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(b)
		_botones_opcion[clave_o] = [b, o[1]]
	for o in [["con_mojado", "Everything gets wet (shiny ground, cars, Guido)"], ["con_reflejos", "Reflections on wet ground (SSR)"]]:
		var prop: String = o[0]
		var b := _boton("", func(): _alternar_mojado(prop); _refrescar())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(b)
		_botones_mojado[prop] = [b, o[1]]
	col.add_child(_boton("Soak everything now / dry it", func(): mundo.mojado.mojado = 0.0 if mundo.mojado.mojado > 0.5 else 1.0))
	col.add_child(_boton("Cover everything in snow / melt it", func():
		if Nevada.actual: Nevada.actual.junta = 0.0 if Nevada.actual.junta > 0.5 else 1.0))
	var vol := HBoxContainer.new()
	col.add_child(vol)
	var lbl := Label.new()
	lbl.text = "Storm volume "
	lbl.add_theme_font_size_override("font_size", 16)
	vol.add_child(lbl)
	var barra := HSlider.new()
	barra.min_value = 0.0
	barra.max_value = 1.5
	barra.step = 0.05
	barra.value = TORMENTA.volumen
	barra.custom_minimum_size = Vector2(220, 24)
	barra.focus_mode = Control.FOCUS_NONE
	barra.value_changed.connect(func(v: float): TORMENTA.volumen = v)
	vol.add_child(barra)
	var ayuda := Label.new()
	ayuda.text = "P: lock weather  ·  H: hide panel  ·  F7 / Esc: close"
	ayuda.add_theme_font_size_override("font_size", 15)
	ayuda.add_theme_color_override("font_color", Color(0.6, 0.65, 0.72))
	col.add_child(ayuda)


func _subtitulo(texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Color(0.55, 0.62, 0.75))
	return l


func _boton(texto: String, al_pulsar: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE  # (si no, Espacio y las flechas lo pulsan al jugar)
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(al_pulsar)
	return b


func alternar() -> void:
	abierta = not abierta
	visible = abierta
	_escondida = false
	_panel.visible = true
	if abierta:
		_raton_antes = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_refrescar()
	else:
		Input.mouse_mode = _raton_antes


func elegir_clima(c: String) -> void:
	if Red.es_cliente():
		mundo.mostrar_mensaje("Online: only the host can change the weather", 2.0)
		return
	if de_golpe:
		mundo.clima.poner(c, mundo.clima._duracion(c))
		mundo.clima.cambiado.emit(c)
	else:
		mundo.clima.cambiar_a(c, 40.0)  # (aquí más rápido que en la partida, para verlo)
	_refrescar()


func poner_hora(h: float) -> void:
	if Red.es_cliente():
		return
	mundo.reloj.minutos = h * 60.0  # (de golpe: sin que pase el tiempo para el hambre ni la sed)


func mover_hora(horas: float) -> void:
	if Red.es_cliente():
		return
	var r: Node = mundo.reloj
	r.minutos = fposmod(r.minutos + horas * 60.0, 24.0 * 60.0)


func _alternar_quieto() -> void:
	var r: Node = mundo.reloj
	if _vel_guardada < 0.0:
		_vel_guardada = r.minutos_por_segundo
		r.minutos_por_segundo = 0.0
	else:
		r.minutos_por_segundo = _vel_guardada
		_vel_guardada = -1.0
	_refrescar()


func _alternar_mojado(cual: String) -> void:
	if cual == "con_mojado":
		MOJADO.con_mojado = not MOJADO.con_mojado
	else:
		MOJADO.con_reflejos = not MOJADO.con_reflejos


func _rayo(distancia: float) -> void:
	if mundo.tormenta:
		mundo.tormenta.lanzar_rayo(distancia)


func _refrescar() -> void:
	if mundo == null:
		return
	var ahora: String = mundo.clima.clave()
	for c in _botones_clima:
		var b: Button = _botones_clima[c]
		b.modulate = VERDE if c == ahora else Color.WHITE
	_boton_cambio.text = "Change: " + ("instant" if de_golpe else "gradual (40 game min, in-game: 4 h)")
	_boton_fijo.text = "Lock weather [P]: " + ("YES" if mundo.clima.fijo else "no")
	_boton_quieto.text = "Freeze time: " + ("YES" if _vel_guardada >= 0.0 else "no")
	for k in _botones_opcion:
		var b: Button = _botones_opcion[k][0]
		var on: bool = TORMENTA.activo[k]
		b.text = ("[x] " if on else "[  ] ") + _botones_opcion[k][1]
		b.modulate = Color.WHITE if on else Color(1, 1, 1, 0.55)
	for k in _botones_mojado:
		var b: Button = _botones_mojado[k][0]
		var on: bool = MOJADO.con_mojado if k == "con_mojado" else MOJADO.con_reflejos
		b.text = ("[x] " if on else "[  ] ") + _botones_mojado[k][1]
		b.modulate = Color.WHITE if on else Color(1, 1, 1, 0.55)


func _process(_delta: float) -> void:
	if not abierta or mundo == null:
		return
	var cl: Node = mundo.clima
	var texto := "%s   ·   %s" % [mundo.reloj.texto(), NOMBRES_EN.get(cl.clave(), cl.clave())]
	if cl.mezcla < 1.0:
		texto += "\nChanging %s → %s  (%d %%)" % [NOMBRES_EN[cl.actual], NOMBRES_EN[cl.siguiente], int(cl.mezcla * 100.0)]
	else:
		texto += "\nNext change in %s" % ("— (locked)" if cl.fijo else "%d h %02d min" % [int(cl.minutos_para_cambiar) / 60, int(cl.minutos_para_cambiar) % 60])
	texto += "\nrain %.2f · wind %.2f · lightning %.2f · fog %.3f · sun %.2f" % [cl.valor("lluvia"), cl.valor("viento"), cl.valor("rayos"), cl.valor("bruma"), cl.valor("luz")]
	texto += "\nwet ground %d %%  ·  brightness %d %%" % [int(mundo.mojado.mojado * 100.0), int(Ajustes.brillo * 100.0)]
	_estado.text = texto
	for c in _botones_clima:
		(_botones_clima[c] as Button).modulate = VERDE if c == cl.clave() else Color.WHITE


func _input(evento: InputEvent) -> void:
	if not (evento is InputEventKey and evento.pressed and not evento.echo):
		return
	var k: int = evento.keycode
	if k == KEY_F7:
		get_viewport().set_input_as_handled()
		if mundo.ventana_inventario.abierta or (mundo.ventana_mapa and mundo.ventana_mapa.abierta):
			return
		alternar()
		return
	if not abierta:
		return
	if k >= KEY_1 and k <= KEY_9:
		var i := k - KEY_1
		if i < CLIMA.ORDEN.size():
			elegir_clima(CLIMA.ORDEN[i])
		get_viewport().set_input_as_handled()
		return
	match k:
		KEY_ESCAPE:
			alternar()
		KEY_BRACKETLEFT:
			mover_hora(-1.0)
		KEY_BRACKETRIGHT:
			mover_hora(1.0)
		KEY_R:
			_rayo(-1.0)
		KEY_N:
			_rayo(30.0)
		KEY_P:
			mundo.clima.fijo = not mundo.clima.fijo
			_refrescar()
		KEY_H:
			_escondida = not _escondida
			_panel.visible = not _escondida
		_:
			return  # las demás teclas, para el juego (moverse, mirar...)
	get_viewport().set_input_as_handled()

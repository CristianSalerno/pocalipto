extends CanvasLayer
## Interfaz en pantalla: ayuda de teclas, mochila, reloj, barras y avisos.
## Se dibuja encima del juego y no le afecta la oscuridad.

var etiqueta_ayuda: Label
var pista_teclas: Label  # "H: keys" (o "Create: buttons" con el mando)
var etiqueta_mochila: Label
var etiqueta_reloj: Label
var etiqueta_aviso: Label
var panel_construccion: Label  # explicación del modo construcción (tecla B)
var barras: Control
var tiempo_mensaje := 0.0  # segundos que queda visible un mensaje especial
var velo_dano: ColorRect  # parpadeo rojo cuando te hacen daño
var geiger: Control  # medidor de radiación (scripts/geiger.gd), debajo del reloj
var velo_radiacion: ColorRect  # verde, cuando la lluvia ácida te quema o llevas mucha radiación
var _tiempo_rad := 0.0
var pantalla_final: Control  # "Has sobrevivido N días"


const ICONO := preload("res://scripts/hud_icono.gd")
## Los nombres internos de las fases del día y del clima están en castellano; en pantalla, en inglés.
const FASES_EN := {"Amanecer": "Dawn", "Día": "Day", "Atardecer": "Dusk", "Noche": "Night"}
const CLIMAS_EN := {"Despejado": "Clear", "Nublado": "Cloudy", "Niebla": "Fog", "Niebla espesa": "Thick fog", "Llovizna": "Drizzle", "Lluvia": "Rain", "Tormenta": "Storm", "Relámpagos": "Lightning", "Lluvia ácida": "Acid rain", "Nevada": "Snow", "Ventisca": "Blizzard"}
const Mando = preload("res://scripts/mando.gd")
const AYUDA := "Esc: pause  ·  WASD: move  ·  Shift: run  ·  Ctrl/C: crouch  ·  Space: roll/jump  ·  F: hit  ·  E: use  ·  Tab: inventory  ·  Q (hold): action wheel  ·  B: build  ·  O: blueprint (build from above)  ·  V: view  ·  G: craft  ·  M: phone (1-9 choose, N next, 0 back)  ·  1: pistol  ·  2: shovel  ·  K: shoot  ·  L: flashlight  ·  J: map  ·  Z/X: zoom  ·  T: fast time  ·  F11: fullscreen  ·  F7: weather showcase  ·  F9 (or F2, º): dev menu  ·  U: new / old physics"

var franja: Control  # lo de abajo (barra, mochila, manos)
var placa_der: PanelContainer
var placa_izq_ref: PanelContainer
var franja_alto := 100.0
var minimapa: Control
var reloj_caja: PanelContainer  # el reloj de arriba a la derecha
var lbl_dia: Label
var lbl_hora: Label
var lbl_clima: Label
var lbl_rapido: Label
var icono_clima: Control
var icono_sol: Control
var arco_dia: Control  # el sol/luna que recorre el arco según la hora
var icono_pistola: TextureRect
var icono_linterna: TextureRect
var _superviv: Node
var caja_mojado: HBoxContainer  # gota azul + "Wet 60%" (al salir del agua o con lluvia)
var lbl_mojado: Label
var tiempo_ayuda := 15.0  # al empezar, la ayuda de teclas se ve un rato (luego con H)


func configurar(supervivencia: Node) -> void:
	_superviv = supervivencia
	barras = Control.new()
	barras.set_script(load("res://scripts/barras.gd"))
	barras.configurar(supervivencia)
	_crear_franja()
	_crear_reloj()
	geiger = Control.new()
	geiger.set_script(load("res://scripts/geiger.gd"))
	geiger.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	geiger.offset_left = -414
	geiger.offset_right = -192
	geiger.offset_top = 104
	geiger.offset_bottom = 166
	add_child(geiger)


## Abajo: la barra de metal (salud, hambre, sed, energía) en el centro; la mochila a la
## izquierda y lo que llevas en las manos a la derecha, en dos placas oscuras.
func _crear_franja() -> void:
	franja = Control.new()
	franja.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	franja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(franja)
	move_child(franja, 1)  # debajo de los avisos
	franja.add_child(barras)
	var placa_izq := _placa()
	franja.add_child(placa_izq)
	placa_izq.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	var fila_i := HBoxContainer.new()
	fila_i.add_theme_constant_override("separation", 8)
	placa_izq.add_child(fila_i)
	fila_i.add_child(_icono_textura("res://assets/hud/tinta/mochila.svg", 20))
	etiqueta_mochila.reparent(fila_i)
	etiqueta_mochila.position = Vector2.ZERO
	etiqueta_mochila.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	etiqueta_mochila.add_theme_font_size_override("font_size", 18)
	placa_der = _placa()
	franja.add_child(placa_der)
	var fila_d := HBoxContainer.new()
	fila_d.add_theme_constant_override("separation", 12)
	placa_der.add_child(fila_d)
	icono_pistola = _icono_textura("res://assets/hud/tinta/pistola.svg", 22)
	icono_linterna = _icono_textura("res://assets/hud/tinta/linterna.svg", 22)
	fila_d.add_child(icono_pistola)
	fila_d.add_child(icono_linterna)
	caja_mojado = HBoxContainer.new()
	caja_mojado.add_theme_constant_override("separation", 4)
	caja_mojado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gota := _icono_textura("res://assets/hud/tinta/sed.svg", 20)
	gota.modulate = Color(0.45, 0.75, 1.0)
	caja_mojado.add_child(gota)
	lbl_mojado = _etiqueta(16)
	lbl_mojado.reparent(caja_mojado)
	lbl_mojado.position = Vector2.ZERO
	lbl_mojado.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl_mojado.add_theme_color_override("font_color", Color(0.7, 0.88, 1.0))
	caja_mojado.visible = false
	fila_d.add_child(caja_mojado)
	var pista := _etiqueta(16)
	pista.reparent(fila_d)
	pista.text = "H: keys"
	pista_teclas = pista
	pista.modulate = Color(1, 1, 1, 0.55)
	pista.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	placa_izq_ref = placa_izq
	# Minimapa arriba a la derecha
	minimapa = Control.new()
	minimapa.set_script(load("res://scripts/minimapa.gd"))
	minimapa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimapa.position = Vector2(get_viewport().get_visible_rect().size.x - minimapa.LADO - 16, 16)
	add_child(minimapa)
	get_viewport().size_changed.connect(_colocar_franja)
	_colocar_franja.call_deferred()


## Placa sencilla: cápsula oscura medio transparente, sin bordes (como la barra de abajo).
func _placa() -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.05, 0.05, 0.06, 0.42)
	e.set_corner_radius_all(100)
	e.content_margin_top = 7
	e.content_margin_bottom = 7
	e.content_margin_left = 16
	e.content_margin_right = 16
	p.add_theme_stylebox_override("panel", e)
	return p


func _icono_textura(ruta: String, lado: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(ruta)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(lado, lado)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## La barra ocupa el centro de abajo (hasta 720 px de ancho) y las placas van a los lados.
func _colocar_franja() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	placa_izq_ref.reset_size()
	placa_der.reset_size()
	var lados := maxf(placa_izq_ref.size.x, placa_der.size.x) + 32.0
	var ancho := minf(720.0, pantalla.x - lados * 2.0)
	var alto := placa_der.size.y
	barras.position = Vector2((pantalla.x - ancho) / 2.0, pantalla.y - alto - 16.0)
	barras.size = Vector2(ancho, alto)
	placa_izq_ref.position = Vector2(16, pantalla.y - placa_izq_ref.size.y - 16)
	placa_der.position = Vector2(pantalla.x - placa_der.size.x - 16, pantalla.y - placa_der.size.y - 16)
	if minimapa:
		minimapa.position = Vector2(pantalla.x - minimapa.LADO - 16, 16)
	franja_alto = alto + 16.0


## Reloj de arriba a la derecha: el día en grande, la hora, el sol o la luna en su arco y el clima.
func _crear_reloj() -> void:
	reloj_caja = PanelContainer.new()
	reloj_caja.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	reloj_caja.offset_left = -414
	reloj_caja.grow_horizontal = Control.GROW_DIRECTION_BEGIN  # si el texto es largo, crece hacia la izquierda
	reloj_caja.offset_right = -192
	reloj_caja.offset_top = 16
	reloj_caja.offset_bottom = 98
	reloj_caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.05, 0.06, 0.42)  # sencillo, como la barra de abajo
	fondo.set_corner_radius_all(14)
	fondo.set_content_margin_all(10)
	fondo.content_margin_left = 14
	fondo.content_margin_right = 14
	reloj_caja.add_theme_stylebox_override("panel", fondo)
	add_child(reloj_caja)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	reloj_caja.add_child(fila)
	# Día en grande
	var dia := VBoxContainer.new()
	dia.add_theme_constant_override("separation", -4)
	fila.add_child(dia)
	var palabra := _etiqueta(15)
	palabra.reparent(dia)
	palabra.text = "DAY"
	palabra.modulate = Color(1, 1, 1, 0.55)
	palabra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_dia = _etiqueta(46)
	lbl_dia.reparent(dia)
	lbl_dia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_dia.custom_minimum_size.x = 46
	var raya := ColorRect.new()
	raya.color = Color(1, 1, 1, 0.12)
	raya.custom_minimum_size = Vector2(1, 0)
	fila.add_child(raya)
	# Hora, arco del día y clima
	var derecha := VBoxContainer.new()
	derecha.add_theme_constant_override("separation", 0)
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(derecha)
	var arriba := HBoxContainer.new()
	derecha.add_child(arriba)
	lbl_hora = _etiqueta(32)
	lbl_hora.reparent(arriba)
	lbl_hora.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icono_sol = ICONO.new("sol", Color(1, 0.85, 0.4), 22.0)
	icono_sol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arriba.add_child(icono_sol)
	var abajo := HBoxContainer.new()
	abajo.add_theme_constant_override("separation", 6)
	derecha.add_child(abajo)
	icono_clima = ICONO.new("nube", Color(0.85, 0.88, 0.92), 18.0)
	icono_clima.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	abajo.add_child(icono_clima)
	lbl_clima = _etiqueta(19)
	lbl_clima.reparent(abajo)
	lbl_clima.modulate = Color(0.85, 0.88, 0.92)
	lbl_rapido = _etiqueta(15)
	lbl_rapido.reparent(derecha)
	lbl_rapido.modulate = Color(1, 0.8, 0.4)
	lbl_rapido.text = ""


## Lo llama el mundo cada fotograma.
func actualizar_reloj(reloj: Node, clima: Node, pistola: bool, linterna: bool) -> void:
	var total := int(reloj.minutos)
	lbl_dia.text = str(reloj.dia)
	lbl_hora.text = "%02d:%02d" % [total / 60, total % 60]
	var fase: String = reloj.fase()
	icono_sol.tipo = "luna" if fase == "Noche" else "sol"
	icono_sol.color = Color(0.8, 0.85, 1.0) if fase == "Noche" else (Color(1, 0.6, 0.3) if fase in ["Amanecer", "Atardecer"] else Color(1, 0.85, 0.4))
	var nombre_clima: String = clima.nombre()
	lbl_clima.text = FASES_EN.get(fase, fase) + " · " + CLIMAS_EN.get(nombre_clima, nombre_clima)
	var tipos := {"Despejado": "sol", "Nublado": "nube", "Niebla": "niebla", "Niebla espesa": "niebla", "Llovizna": "lluvia", "Lluvia": "lluvia", "Tormenta": "tormenta", "Relámpagos": "tormenta", "Lluvia ácida": "lluvia"}
	icono_clima.tipo = tipos.get(nombre_clima, "nube")
	icono_clima.color = Color(0.55, 1.0, 0.3) if nombre_clima == "Lluvia ácida" else Color(0.85, 0.88, 0.92)
	if icono_clima.tipo == "sol" and fase == "Noche":
		icono_clima.tipo = "luna"
	lbl_rapido.text = "» fast time (T)" if reloj.acelerado else ""
	icono_pistola.modulate = Color(1, 1, 1, 1.0) if pistola else Color(1, 1, 1, 0.2)
	icono_linterna.modulate = Color(1, 0.92, 0.6, 1.0) if linterna else Color(1, 1, 1, 0.2)
	etiqueta_reloj.text = reloj.texto() + "  ·  " + nombre_clima  # (por compatibilidad, escondida)


func _process(delta: float) -> void:
	# Mojado: gota azul con el porcentaje (se ve mientras estés algo mojado)
	if caja_mojado and _superviv:
		var m: float = _superviv.get("mojado") if _superviv.get("mojado") != null else 0.0
		var ver := m > 0.03
		if ver != caja_mojado.visible:
			caja_mojado.visible = ver
			_colocar_franja.call_deferred()
		if ver:
			lbl_mojado.text = ("Soaked " if m > 0.6 else "Wet ") + "%d%%" % roundi(m * 100.0)
	# Velo verde: parpadea si la lluvia ácida te quema, y late si llevas mucha radiación
	_tiempo_rad += delta
	if velo_radiacion and geiger:
		var a := 0.0
		if geiger.acido:
			a = 0.12 + 0.08 * absf(sin(_tiempo_rad * 4.0))
		if geiger.dosis > 60.0:
			a = maxf(a, (geiger.dosis - 60.0) / 40.0 * 0.18 * (0.5 + 0.5 * sin(_tiempo_rad * 2.2)))
		velo_radiacion.color.a = a
	etiqueta_ayuda.text = Mando.AYUDA if Ajustes.usando_mando else AYUDA
	if pista_teclas:
		pista_teclas.text = "Create: buttons" if Ajustes.usando_mando else "H: keys"
	if Input.is_action_just_pressed("ayuda") and not get_parent().get("coche_actual"):  # (al volante, H es la bocina)
		etiqueta_ayuda.visible = not etiqueta_ayuda.visible
		tiempo_ayuda = 0.0
	if tiempo_ayuda > 0.0:
		tiempo_ayuda -= delta
		if tiempo_ayuda <= 0.0:
			var t := create_tween()
			t.tween_property(etiqueta_ayuda, "modulate:a", 0.0, 0.8)
			t.tween_callback(func():
				etiqueta_ayuda.visible = false
				etiqueta_ayuda.modulate.a = 1.0)


func _ready() -> void:
	velo_radiacion = ColorRect.new()
	velo_radiacion.color = Color(0.35, 0.85, 0.1, 0.0)
	velo_radiacion.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo_radiacion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo_radiacion)
	velo_dano = ColorRect.new()
	velo_dano.color = Color(0.7, 0.0, 0.0, 0.0)
	velo_dano.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo_dano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo_dano)

	etiqueta_ayuda = _etiqueta(18)
	etiqueta_ayuda.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	etiqueta_ayuda.offset_left = 16
	etiqueta_ayuda.offset_right = -460  # que no pise el reloj ni el minimapa
	etiqueta_ayuda.offset_top = 12
	etiqueta_ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta_ayuda.text = AYUDA
	etiqueta_ayuda.modulate = Color(1, 1, 1, 1)

	etiqueta_mochila = _etiqueta(20)

	etiqueta_reloj = _etiqueta(30)
	etiqueta_reloj.visible = false

	etiqueta_aviso = _etiqueta(27)
	etiqueta_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	etiqueta_aviso.offset_left = -360
	etiqueta_aviso.offset_right = 360
	etiqueta_aviso.offset_top = -200
	etiqueta_aviso.offset_bottom = -128
	etiqueta_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta_aviso.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM

	panel_construccion = _etiqueta(23)
	panel_construccion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_construccion.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	panel_construccion.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel_construccion.offset_left = -500
	panel_construccion.offset_right = 500
	panel_construccion.offset_top = -270
	panel_construccion.offset_bottom = -176
	panel_construccion.add_theme_color_override("font_color", Color(1.0, 0.93, 0.75))


func _etiqueta(tam: int) -> Label:
	var e := Label.new()
	e.add_theme_font_size_override("font_size", tam)
	e.add_theme_color_override("font_shadow_color", Color.BLACK)
	e.add_theme_constant_override("shadow_offset_x", 1)
	e.add_theme_constant_override("shadow_offset_y", 1)
	add_child(e)
	return e


## Pantalla de muerte: "Has sobrevivido N días".
func mostrar_pantalla_final(dias: int, horas: int) -> void:
	for c in get_children():  # los estados y avisos no se mezclan con el texto final
		if c is CanvasItem:
			c.hide()
	pantalla_final = ColorRect.new()
	pantalla_final.color = Color(0.05, 0.0, 0.0, 0.0)
	pantalla_final.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(pantalla_final)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_CENTER)
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.grow_vertical = Control.GROW_DIRECTION_BOTH
	caja.add_theme_constant_override("separation", 18)
	pantalla_final.add_child(caja)
	var titulo := Label.new()
	titulo.text = "YOU DIED"
	titulo.add_theme_font_size_override("font_size", 86)
	titulo.add_theme_color_override("font_color", Color(0.85, 0.15, 0.1))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	var resumen := Label.new()
	var texto_dias := "%d day%s" % [dias, "" if dias == 1 else "s"]
	resumen.text = "You survived %s and %d hour%s" % [texto_dias, horas, "" if horas == 1 else "s"]
	resumen.add_theme_font_size_override("font_size", 40)
	resumen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(resumen)
	var ayuda := Label.new()
	ayuda.text = "Enter or R: start again    ·    Esc: main menu"
	ayuda.add_theme_font_size_override("font_size", 27)
	ayuda.add_theme_color_override("font_color", Color(0.75, 0.75, 0.7))
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(ayuda)
	caja.modulate.a = 0.0
	var t := create_tween().set_parallel(true)
	t.tween_property(pantalla_final, "color:a", 0.75, 1.5)
	t.tween_property(caja, "modulate:a", 1.0, 1.5)


func pantalla_final_visible() -> bool:
	return pantalla_final != null


## Parpadeo rojo de la pantalla al recibir un golpe.
func destello_dano() -> void:
	velo_dano.color.a = 0.45
	var t := create_tween()
	t.tween_property(velo_dano, "color:a", 0.0, 0.5)


## Muestra un mensaje abajo en la pantalla durante unos segundos.
func mostrar_mensaje(texto: String, segundos := 1.5) -> void:
	etiqueta_aviso.text = Mando.traducir(texto) if Ajustes.usando_mando else texto
	tiempo_mensaje = segundos


## Pone el aviso normal ("E: abrir puerta"), salvo que haya un mensaje especial.
func poner_aviso(texto: String, delta: float) -> void:
	if tiempo_mensaje > 0.0:
		tiempo_mensaje -= delta
	else:
		etiqueta_aviso.text = Mando.traducir(texto) if Ajustes.usando_mando else texto


## Texto del modo construcción ("" para quitarlo).
func poner_construccion(texto: String) -> void:
	panel_construccion.text = Mando.traducir_construccion(texto) if Ajustes.usando_mando else texto


func borrar_aviso() -> void:
	etiqueta_aviso.text = ""
	tiempo_mensaje = 0.0


## Rótulo grande en el centro (al empezar la partida y cada amanecer).
## Con "negro" la pantalla empieza en negro y se aclara poco a poco.
func rotulo(grande: String, pequeno: String, segundos := 4.0, negro := false) -> void:
	for viejo in get_tree().get_nodes_in_group("rotulos"):
		if viejo.get_parent() == self:
			viejo.queue_free()  # uno nuevo quita al anterior (que no se pisen los textos)
	var capa := Control.new()
	capa.add_to_group("rotulos")
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(capa)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 1.0 if negro else 0.0)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(fondo)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_CENTER)
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.grow_vertical = Control.GROW_DIRECTION_BOTH
	caja.add_theme_constant_override("separation", 14)
	if not negro:
		caja.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		caja.offset_top = 90
	capa.add_child(caja)
	var fuente := load("res://assets/fuentes/PTSansNarrow-Bold.ttf")
	var t1 := Label.new()
	t1.text = grande
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.add_theme_font_override("font", fuente)
	t1.add_theme_font_size_override("font_size", 56 if negro else 42)
	t1.add_theme_color_override("font_color", Color(0.93, 0.86, 0.72))
	t1.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	t1.add_theme_constant_override("shadow_offset_y", 3)
	t1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t1.custom_minimum_size.x = 820
	caja.add_child(t1)
	if pequeno != "":
		var t2 := Label.new()
		t2.text = pequeno
		t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t2.add_theme_font_size_override("font_size", 20 if negro else 17)
		t2.add_theme_color_override("font_color", Color(0.78, 0.74, 0.66))
		t2.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		t2.add_theme_constant_override("shadow_offset_y", 2)
		caja.add_child(t2)
	caja.modulate.a = 0.0
	var t := capa.create_tween()  # (si un rótulo nuevo quita este, su animación se va con él)
	t.tween_property(caja, "modulate:a", 1.0, 1.0)
	t.tween_interval(segundos)
	if negro:
		t.parallel().tween_property(fondo, "color:a", 0.0, segundos + 0.5).set_delay(1.2)
	t.tween_property(caja, "modulate:a", 0.0, 1.2)
	t.tween_callback(capa.queue_free)


## Número del mapa (abajo a la derecha), por si quieres repetir uno que te guste.
func poner_semilla(numero: int) -> void:
	var e := _etiqueta(18)
	e.text = "Map no. %d" % numero
	e.modulate = Color(1, 1, 1, 0.6)
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	e.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	e.offset_left = -300
	e.offset_right = -16
	e.offset_top = -88
	e.offset_bottom = -68


func actualizar_mochila(mochila: Node) -> void:
	etiqueta_mochila.text = "%d/%d  ·  %.1f/%d kg" % [
		mochila.huecos_usados(), mochila.HUECOS, mochila.peso_total(), int(mochila.peso_maximo())]
	if mochila.infinito:
		etiqueta_mochila.text = "∞ (debug)"

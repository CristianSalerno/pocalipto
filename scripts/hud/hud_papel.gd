extends "res://scripts/hud.gd"
## HUD NUEVO "PAPEL Y TINTA" (20/12/2026). Interruptor: Ajustes.hud_nuevo (menú F2, o
## POCALIPTO_HUD_VIEJO=1 para el de antes, scripts/hud.gd, que queda tal cual).
## Mantiene TODA la API del HUD viejo (configurar, actualizar_reloj, actualizar_mochila,
## poner_semilla, mostrar_mensaje, poner_aviso, borrar_aviso, poner_construccion, rotulo,
## destello_dano, mostrar_pantalla_final, pantalla_final_visible, geiger, minimapa, franja_alto),
## así mundo_3d.gd no nota la diferencia.
##
## ZONAS DE LA PANTALLA
##   Arriba centro ....... ojo del sigilo (scripts/ojo_sigilo.gd, lo pone scripts/3d/sigilo.gd).
##   Arriba derecha ...... minimapa redondo; debajo el reloj en una línea (sol/luna, "Day 3 · 18:40",
##                         clima); la fase y el clima en palabras solo unos segundos cuando cambian.
##   Derecha ............. columna de ESTADOS (scripts/hud/estados.gd): mojado, frío, radiación...
##   Abajo izquierda ..... VITALES (scripts/hud/vitales.gd): salud siempre; lo demás cuando importa.
##   Abajo centro ........ hints de teclas (scripts/hud/pistas_teclas.gd, variable "pistas") y,
##                         justo encima, el VEHÍCULO (scripts/hud/vehiculo_hud.gd).
##   Abajo derecha ....... MANOS y mochila (scripts/hud/manos.gd) y, encima, el CINTURÓN de teclas
##                         que valen siempre: mochila, fabricar, móvil... (scripts/hud/cinturon.gd).
##   Izquierda, arriba ... CARTEL del vehículo (scripts/hud/cartel_vehiculo.gd): el logo, grande, al
##                         subirte; enseguida se achica y queda encima de los vitales.
##   Izquierda, al medio . AVISOS apilados (scripts/hud/avisos.gd).
##
## SISTEMA DE MENSAJES (de más a menos importante):
##   1. RÓTULO: rotulo(grande, pequeño, segundos, negro). Lo grande del mundo: lugar descubierto,
##      amanecer, la lluvia ácida, un asalto. Centrado arriba, uno a la vez (el nuevo quita al viejo).
##   2. AVISO (toast): mostrar_mensaje(texto, segundos, tipo). Algo que acaba de pasar. Se apilan a
##      la izquierda (máximo 4), cada uno se va solo, no se repiten (×2). Tipos:
##        "info"    (punto)       lo normal: "You put the pistol away"
##        "bien"    (visto verde) algo salió bien: "Fixed! It starts now"
##        "peligro" (triángulo)   cuidado: infectados, algo roto, alguien murió. Duran más.
##        "botin"   (saquito)     conseguiste cosas: "You found: ...", "(+5 wood)"
##        "voz"     (bocadillo)   alguien habla o la radio: "NAME: «...»", "RADIO: ..."
##      Si no se dice el tipo, tipo_de() lo adivina con reglas sencillas por las palabras.
##   3. HINT DE TECLAS: lo que puedes hacer AHORA ("E: get in"). Abajo en el centro, lo lleva el
##      script de hints (pistas). poner_aviso() sigue funcionando: su texto sale chiquito encima.
##      poner_construccion(): el panel del modo construcción, en el mismo sitio.
##   4. ESTADO: lo que le pasa a la persona mientras dure (columna de la derecha). No es un mensaje:
##      no hay que avisarlo con mostrar_mensaje, el chip ya sale solo y explica su efecto.
##   Regla: un mismo hecho va a UN solo nivel. Lo que dura es estado; lo que pasa es aviso;
##   lo que se puede hacer es hint; lo que cambia la partida es rótulo.

const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const EstiloMenu = preload("res://scripts/menus/estilo_menu.gd")
const RUTA_PISTAS := "res://scripts/hud/pistas_teclas.gd"
const RUTA_MINIMAPA_PAPEL := "res://scripts/hud/minimapa_papel.gd"
const MARGEN := 16.0
const ALTO_PISTAS := 64.0  # sitio que se deja abajo en el centro para los hints de teclas

var mundo: Node  # el mundo (padre del HUD)
var pistas: Control = null  # hints de teclas (scripts/hud/pistas_teclas.gd), si existe
var estados: Control  # columna de estados (scripts/hud/estados.gd)
var vitales: Control
var manos: Control
var cinturon: Control  # teclas siempre a la vista (scripts/hud/cinturon.gd)
var vehiculo: Control
var cartel: Control  # logo y nombre del vehículo al subirte (scripts/hud/cartel_vehiculo.gd)
var avisos: VBoxContainer
var columna_der: VBoxContainer  # reloj y estados, debajo del minimapa
var fila_reloj: HBoxContainer
var lbl_reloj: Label  # "Day 3 · 18:40"
var lbl_fase: Label  # "Dusk · Rain" (solo unos segundos al cambiar)
var _fase_clima := ""
var _fase_hasta := 0.0
var _tiempo := 0.0
var _regex_botin: RegEx


func _ready() -> void:
	super()  # crea los velos, las etiquetas de ayuda, aviso y construcción
	# La lista larga de teclas ya no sale sola al empezar: solo con H (y como una tarjeta en el centro)
	tiempo_ayuda = 0.0
	etiqueta_ayuda.visible = false
	etiqueta_ayuda.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	etiqueta_ayuda.custom_minimum_size = Vector2(760, 0)
	etiqueta_ayuda.grow_horizontal = Control.GROW_DIRECTION_BOTH
	etiqueta_ayuda.grow_vertical = Control.GROW_DIRECTION_BOTH
	etiqueta_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estilo_texto(etiqueta_ayuda, 17)
	var caja_ayuda := Estilo.caja_mancha(12, 16)
	caja_ayuda.bg_color = Color(0.06, 0.05, 0.04, 0.82)
	etiqueta_ayuda.add_theme_stylebox_override("normal", caja_ayuda)
	# El texto de poner_aviso (si alguien lo usa), chiquito, encima de los hints
	_estilo_texto(etiqueta_aviso, 16)
	etiqueta_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	etiqueta_aviso.offset_left = -360
	etiqueta_aviso.offset_right = 360
	etiqueta_aviso.offset_bottom = -(ALTO_PISTAS + 40.0)
	etiqueta_aviso.offset_top = etiqueta_aviso.offset_bottom - 60.0
	# Panel del modo construcción: tinta clara sobre mancha
	_estilo_texto(panel_construccion, 16)
	panel_construccion.add_theme_color_override("font_color", Estilo.TINTA_CLARA)
	panel_construccion.add_theme_stylebox_override("normal", Estilo.caja_mancha(10, 8))
	panel_construccion.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel_construccion.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel_construccion.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel_construccion.offset_left = 0
	panel_construccion.offset_right = 0
	panel_construccion.offset_bottom = -(ALTO_PISTAS + 40.0)
	panel_construccion.offset_top = panel_construccion.offset_bottom
	panel_construccion.visible = false


func configurar(supervivencia: Node) -> void:
	_superviv = supervivencia
	mundo = get_parent()
	# Sonido y números de la radiación (el chip se dibuja en la columna de estados)
	geiger = load("res://scripts/hud/geiger_papel.gd").new()
	add_child(geiger)
	# Minimapa arriba a la derecha (el de papel si ya existe)
	var ruta_mini := RUTA_MINIMAPA_PAPEL if ResourceLoader.exists(RUTA_MINIMAPA_PAPEL) else "res://scripts/minimapa.gd"
	minimapa = load(ruta_mini).new()
	add_child(minimapa)
	_crear_columna_derecha()
	# Vitales abajo a la izquierda
	vitales = load("res://scripts/hud/vitales.gd").new()
	vitales.supervivencia = supervivencia
	add_child(vitales)
	# Manos y mochila abajo a la derecha
	manos = load("res://scripts/hud/manos.gd").new()
	manos.mundo = mundo
	add_child(manos)
	# Teclas de lo que se puede hacer siempre (mochila, fabricar, móvil...), encima de las manos
	cinturon = load("res://scripts/hud/cinturon.gd").new()
	cinturon.mundo = mundo
	add_child(cinturon)
	# Vehículo abajo en el centro, encima de los hints
	vehiculo = load("res://scripts/hud/vehiculo_hud.gd").new()
	vehiculo.mundo = mundo
	add_child(vehiculo)
	# Marca y modelo al subirte a un vehículo, a la izquierda, encima de los avisos
	cartel = load("res://scripts/hud/cartel_vehiculo.gd").new()
	cartel.mundo = mundo
	add_child(cartel)
	# Avisos a la izquierda, a media altura
	avisos = load("res://scripts/hud/avisos.gd").new()
	add_child(avisos)
	# Hints de teclas (los hace otro script; se coloca solo)
	if ResourceLoader.exists(RUTA_PISTAS):
		pistas = load(RUTA_PISTAS).new()
		add_child(pistas)
		if pistas.get("margen_abajo") != null:
			pistas.margen_abajo = MARGEN + 10.0  # pegadas abajo; el vehículo y los avisos van encima
	# Que los velos de daño y radiación sigan detrás de todo, y los rótulos delante
	move_child(velo_radiacion, 0)
	move_child(velo_dano, 1)
	get_viewport().size_changed.connect(_colocar)
	_colocar()
	_colocar.call_deferred()


func _crear_columna_derecha() -> void:
	columna_der = VBoxContainer.new()
	columna_der.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna_der.add_theme_constant_override("separation", 2)
	add_child(columna_der)
	# Reloj en una línea: sol/luna, "Day 3 · 18:40" y el clima
	var caja := PanelContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mancha := Estilo.caja_mancha(10, 3)
	mancha.content_margin_left = 8
	mancha.content_margin_right = 8
	caja.add_theme_stylebox_override("panel", mancha)
	caja.size_flags_horizontal = Control.SIZE_SHRINK_END
	columna_der.add_child(caja)
	fila_reloj = HBoxContainer.new()
	fila_reloj.add_theme_constant_override("separation", 6)
	fila_reloj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(fila_reloj)
	icono_sol = ICONO.new("sol", Color(1, 0.85, 0.4), 16.0)
	icono_sol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila_reloj.add_child(icono_sol)
	lbl_reloj = Label.new()
	_estilo_texto(lbl_reloj, 17)
	fila_reloj.add_child(lbl_reloj)
	icono_clima = ICONO.new("nube", Color(0.85, 0.88, 0.92), 16.0)
	icono_clima.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila_reloj.add_child(icono_clima)
	# Fase y clima en palabras (solo al cambiar) y "fast time"
	lbl_fase = Label.new()
	_estilo_texto(lbl_fase, 13)
	lbl_fase.add_theme_color_override("font_color", Estilo.TINTA_TENUE)
	lbl_fase.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_fase.size_flags_horizontal = Control.SIZE_SHRINK_END
	lbl_fase.modulate.a = 0.0
	columna_der.add_child(lbl_fase)
	lbl_rapido = Label.new()
	_estilo_texto(lbl_rapido, 13)
	lbl_rapido.add_theme_color_override("font_color", Estilo.AVISO)
	lbl_rapido.size_flags_horizontal = Control.SIZE_SHRINK_END
	columna_der.add_child(lbl_rapido)
	# Estados
	estados = load("res://scripts/hud/estados.gd").new()
	estados.hud = self
	estados.size_flags_horizontal = Control.SIZE_SHRINK_END
	columna_der.add_child(estados)


## Coloca cada zona según el tamaño de la pantalla.
func _colocar() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	var lado: float = minimapa.LADO if minimapa and minimapa.get("LADO") != null else 160.0
	if minimapa:
		minimapa.position = Vector2(pantalla.x - lado - MARGEN, MARGEN)
	columna_der.reset_size()
	var ancho_col := 340.0
	columna_der.custom_minimum_size.x = ancho_col
	columna_der.position = Vector2(pantalla.x - ancho_col - MARGEN, MARGEN + lado + 28.0)  # (debajo queda la pista de la tecla del mapa)
	vitales.position = Vector2(MARGEN, pantalla.y - vitales.size.y - MARGEN)
	manos.position = Vector2(pantalla.x - manos.size.x - MARGEN, pantalla.y - manos.size.y - MARGEN)
	cinturon.position = Vector2(pantalla.x - cinturon.size.x - MARGEN, manos.position.y + 16.0 - cinturon.size.y)
	vehiculo.position = Vector2((pantalla.x - vehiculo.size.x) * 0.5, pantalla.y - ALTO_PISTAS - vehiculo.size.y - 8.0)
	avisos.position = Vector2(MARGEN, pantalla.y * 0.36)
	cartel.sitio_grande = Vector2(MARGEN, maxf(MARGEN, avisos.position.y - cartel.size.y - 10.0))
	cartel.sitio_chico = Vector2(MARGEN, vitales.position.y - 8.0)
	franja_alto = vitales.size.y + MARGEN


func _estilo_texto(l: Label, tam: int) -> void:
	l.add_theme_font_override("font", Estilo.fuente(Estilo.FUENTE_HUD))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Estilo.TINTA_CLARA)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Lo llama el mundo cada fotograma.
func actualizar_reloj(reloj: Node, clima: Node, pistola: bool, linterna: bool) -> void:
	var total := int(reloj.minutos)
	var texto := "Day %d · %02d:%02d" % [reloj.dia, total / 60, total % 60]
	if lbl_reloj.text != texto:
		lbl_reloj.text = texto
	var fase: String = reloj.fase()
	var nombre_clima: String = clima.nombre()
	icono_sol.tipo = "luna" if fase == "Noche" else "sol"
	icono_sol.color = Color(0.8, 0.85, 1.0) if fase == "Noche" else (Color(1, 0.6, 0.3) if fase in ["Amanecer", "Atardecer"] else Color(1, 0.85, 0.4))
	var tipos := {"Despejado": "sol", "Nublado": "nube", "Niebla": "niebla", "Niebla espesa": "niebla", "Llovizna": "lluvia", "Lluvia": "lluvia", "Tormenta": "tormenta", "Relámpagos": "tormenta", "Lluvia ácida": "lluvia"}
	var tipo_clima: String = tipos.get(nombre_clima, "nube")
	if tipo_clima == "sol" and fase == "Noche":
		tipo_clima = "luna"
	# Con cielo despejado el sol ya está a la izquierda: el icono del clima solo si dice algo más
	icono_clima.visible = tipo_clima not in ["sol", "luna"]
	if icono_clima.tipo != tipo_clima:
		icono_clima.tipo = tipo_clima
	icono_clima.color = Estilo.RADIACION if nombre_clima == "Lluvia ácida" else Color(0.85, 0.88, 0.92)
	# Fase y clima en palabras: solo unos segundos cuando cambian
	var fase_clima: String = FASES_EN.get(fase, fase) + " · " + CLIMAS_EN.get(nombre_clima, nombre_clima)
	if fase_clima != _fase_clima:
		_fase_hasta = _tiempo + 4.0
		_fase_clima = fase_clima
		lbl_fase.text = fase_clima
	var rapido := "» fast time (T)" if reloj.acelerado else ""
	if lbl_rapido.text != rapido:
		lbl_rapido.text = rapido
	var lleva_pala: bool = bool(mundo.get("lleva_pala")) if mundo else false
	manos.poner_manos(pistola, linterna, lleva_pala)
	var disparos = mundo.get("disparos") if mundo else null
	if disparos:
		manos.poner_balas(disparos.texto(), disparos.arma.balas <= mini(3, int(disparos.arma.d["cargador"]) / 3))
	etiqueta_reloj.text = reloj.texto() + "  ·  " + nombre_clima  # (por compatibilidad, escondida)


func _process(delta: float) -> void:
	super(delta)  # velos de radiación y la ayuda con H
	_tiempo += delta
	var meta := 1.0 if _tiempo < _fase_hasta else 0.0
	if lbl_fase and lbl_fase.modulate.a != meta:
		lbl_fase.modulate.a = move_toward(lbl_fase.modulate.a, meta, delta * (4.0 if meta > 0.0 else 1.2))


func actualizar_mochila(mochila: Node) -> void:
	manos.mochila_cambiada(mochila)


func poner_semilla(numero: int) -> void:
	manos.semilla = numero


# ------------------------------------------------------------------ mensajes

## Aviso (toast) a la izquierda. "tipo": "info", "bien", "peligro", "botin" o "voz" (si no viene,
## se adivina). Los de peligro duran más. Ver SISTEMA DE MENSAJES arriba.
func mostrar_mensaje(texto: String, segundos := 1.5, tipo := "") -> void:
	if texto.strip_edges() == "":
		return
	var t := Mando.traducir(texto) if Ajustes.usando_mando else texto
	if tipo == "":
		tipo = tipo_de_mensaje(texto)
	var dura := maxf(segundos, 2.5)
	if tipo == "peligro":
		dura = maxf(segundos * 1.5, 4.5)
	elif tipo == "voz":
		dura = maxf(segundos, 4.0)
	avisos.agregar(t, dura, tipo)


## Adivina el tipo de un mensaje por sus palabras (para las ~40 llamadas que no lo dicen).
func tipo_de_mensaje(texto: String) -> String:
	var t := texto.to_lower()
	if t.begins_with("[debug]"):
		return "info"
	if "«" in texto or t.begins_with("radio:"):
		return "voz"
	for p in ["infected", "horde", "attack", "coming for", "broke your", "died", "has died", "acid", "radiation",
			"careful", "dried out", "burn", "you're down", "dead"]:
		if p in t:
			return "peligro"
	if _regex_botin == null:
		_regex_botin = RegEx.create_from_string("\\(\\+\\d")
	if _regex_botin.search(texto) or t.begins_with("you found") or t.begins_with("you steal") \
			or "harvest" in t:
		return "botin"
	for p in ["fixed", "built", "chopped", "ready", "saved", "loaded", "closed!", "armoured", "good as new",
			"you dug", "lined with", "you got back up", "joined"]:
		if p in t:
			return "bien"
	return "info"


## Texto de poner_aviso (lo que puedes hacer ahora). Los hints de teclas lo llevan otro script;
## esto queda por compatibilidad: sale chiquito encima de los hints.
func poner_aviso(texto: String, _delta: float) -> void:
	var t := Mando.traducir(texto) if Ajustes.usando_mando else texto
	if etiqueta_aviso.text != t:
		etiqueta_aviso.text = t


func borrar_aviso() -> void:
	etiqueta_aviso.text = ""
	tiempo_mensaje = 0.0


func poner_construccion(texto: String) -> void:
	super(texto)
	panel_construccion.visible = texto != ""
	# Los textos largos (blindar el coche) se salían por los dos lados: como mucho, el ancho de la pantalla menos un margen
	var fuente := panel_construccion.get_theme_font("font")
	var letra := panel_construccion.get_theme_font_size("font_size")
	var ancho := fuente.get_multiline_string_size(panel_construccion.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x + 24.0
	var tope := get_viewport().get_visible_rect().size.x - 160.0
	panel_construccion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if ancho > tope else TextServer.AUTOWRAP_OFF
	panel_construccion.custom_minimum_size.x = tope if ancho > tope else 0.0


## Rótulo grande (lugar descubierto, amanecer, eventos): tinta clara, una raya a mano debajo.
## Con "negro" la pantalla empieza en negro y se aclara poco a poco.
func rotulo(grande: String, pequeno: String, segundos := 4.0, negro := false) -> void:
	for viejo in get_tree().get_nodes_in_group("rotulos"):
		if viejo.get_parent() == self:
			viejo.queue_free()  # uno nuevo quita al anterior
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
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_constant_override("separation", 6)
	if negro:
		caja.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	else:
		caja.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		caja.offset_top = 96
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.grow_vertical = Control.GROW_DIRECTION_BOTH if negro else Control.GROW_DIRECTION_END  # (que no suba a pisar el ojo)
	capa.add_child(caja)
	var t1 := Label.new()
	t1.text = grande
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estilo_texto(t1, 40 if negro else 30)
	t1.add_theme_font_override("font", EstiloMenu.FUENTE_TITULO)  # letra de cartel (23/12/2026)
	t1.add_theme_color_override("font_color", EstiloMenu.COLOR_CREMA)
	t1.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	t1.add_theme_constant_override("shadow_offset_y", 2)
	t1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t1.custom_minimum_size.x = 820
	caja.add_child(t1)
	# Raya a mano debajo del título (se dibuja de izquierda a derecha)
	var raya := Control.new()
	raya.custom_minimum_size = Vector2(820, 16)
	raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raya.set_meta("avance", 0.0)
	var ancho_titulo := minf(780.0, EstiloMenu.FUENTE_TITULO.get_string_size(grande, HORIZONTAL_ALIGNMENT_LEFT, -1, 40 if negro else 30).x + 30.0)
	var dibujar_raya := func():
		var av: float = raya.get_meta("avance")
		# Dos barras rojas que se abren desde una estrella
		var medio := Vector2(410.0, 8.0)
		var largo := ancho_titulo * 0.5 * av
		if av > 0.05:
			for lado: float in [-1.0, 1.0]:
				raya.draw_colored_polygon(PackedVector2Array([medio + Vector2(16 * lado, -3), medio + Vector2((16 + largo) * lado, -3),
					medio + Vector2((12 + largo) * lado, 3), medio + Vector2(12 * lado, 3)]), EstiloMenu.COLOR_ACENTO)
			EstiloMenu.estrella(raya, medio, 9.0, EstiloMenu.COLOR_ACENTO)
	raya.draw.connect(dibujar_raya)
	caja.add_child(raya)
	if pequeno != "":
		var t2 := Label.new()
		t2.text = pequeno
		t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_estilo_texto(t2, 18 if negro else 16)
		t2.add_theme_color_override("font_color", Color(Estilo.TINTA_CLARA, 0.75))
		t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t2.custom_minimum_size.x = 820
		caja.add_child(t2)
	caja.modulate.a = 0.0
	var t := capa.create_tween()  # (si un rótulo nuevo quita este, su animación se va con él)
	t.tween_property(caja, "modulate:a", 1.0, 0.8)
	var avanzar_raya := func(v: float):
		raya.set_meta("avance", v)
		raya.queue_redraw()
	t.parallel().tween_method(avanzar_raya, 0.0, 1.0, 0.7).set_delay(0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(segundos)
	if negro:
		t.parallel().tween_property(fondo, "color:a", 0.0, segundos + 0.5).set_delay(1.2)
	t.tween_property(caja, "modulate:a", 0.0, 1.0)
	t.tween_callback(capa.queue_free)


func mostrar_pantalla_final(dias: int, horas: int) -> void:
	if avisos:
		avisos.limpiar()
	super(dias, horas)

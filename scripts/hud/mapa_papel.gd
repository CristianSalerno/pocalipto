extends CanvasLayer
## MAPA DE PAPEL (tecla J, HUD nuevo): el mapa a pantalla completa, como si lo hubiera ido
## dibujando el personaje en un papel viejo. Solo sale lo que has descubierto (lo demás, negro).
## Misma forma de usarlo que el mapa viejo (scripts/ventana_mapa.gd): mundo, abierta, alternar().
##
##   Rueda / Z X ............ acercar y alejar
##   Arrastrar / WASD ....... mover el mapa (con mando: stick izquierdo; zoom: stick derecho)
##   Clic ................... poner una nota (icono + texto) · clic en una nota: cambiarla o borrarla
##   Arrastrar una nota ..... moverla
##   Clic derecho ........... marca rápida (una cruz) · sobre una nota: borrarla
##   ✕ con mando ............ nota en la cruz del centro
##   J / Esc ................ cerrar
##   Modo desarrollo (F2): Mayúsculas + clic te lleva a ese sitio.
##
## Qué apunta el mapa solo (al descubrirlo): el terreno (bosque, campos, lagos...), el barrio
## casa por casa, carreteras y el sendero, los lugares, la fábrica, refugios, territorios, zonas
## con radiación, tus construcciones y los coches y bicis que has visto.
## El terreno lo pinta un shader (scripts/hud/mapa_papel.gdshader); lo demás se dibuja encima
## con trazo a mano (scripts/hud/estilo_papel.gd y scripts/hud/iconos_mapa.gd).

const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const Iconos = preload("res://scripts/hud/iconos_mapa.gd")
const Descubierto = preload("res://scripts/hud/descubierto.gd")
const SHADER = preload("res://scripts/hud/mapa_papel.gdshader")

const ZOOM_CERCA := 0.12  # metros por píxel con lo más cerca
const ZOOM_LEJOS := 9.0  # ... y lo más lejos (todo el mundo cabe en la pantalla)
const ZOOM_INICIAL := 0.6
const VELOCIDAD_PANTALLA := 650.0  # píxeles por segundo al mover con teclas o stick
const PIEZAS_MURO := ["valla", "muro", "barricada", "chapa", "puerta", "puerta_blindada", "pinchos", "hormigon", "escotilla"]
const PIEZAS_ICONO := ["hoguera", "huerto", "cama", "mesa", "almacen"]
const TINTA_RADIACION := Color(0.32, 0.5, 0.08)

var mundo: Node
var abierta := false
var descubierto: Node
var mpp := ZOOM_INICIAL  # metros por píxel
var centro := Vector2.ZERO  # punto del mundo (x, z) que está en el centro de la pantalla

var raiz: Control  # recoge los clics del mapa
var terreno: ColorRect  # el papel y el terreno (shader)
var capa: Control  # carreteras, lugares, construcciones... (pegado al mundo: al mover el mapa solo se desplaza)
var capa_notas: Control
var viva: Control  # tu flecha y la cruz del mando (se repinta siempre)
var marco: Control  # rosa de los vientos, escala y ayuda (quietos en la pantalla)
var ventanita: PanelContainer  # para escribir o cambiar una nota
var _titulo_nota: Label
var _texto_nota: LineEdit
var _botones_icono: Array[Button] = []
var _boton_borrar: Button
var _icono_elegido := "cruz"
var _nota_editando = null  # la nota que se cambia (null = nueva)
var _punto_nueva := Vector2.ZERO  # dónde va la nota nueva (x, z)

var _ppm_dibujado := 0.0  # píxeles por metro con los que se dibujó "capa"
var _tiempo_quieto := 0.0  # para repintar la capa cuando se deja de hacer zoom
var _tramos: Array = []  # [[a, b, tipo]] carreteras y sendero descubiertos, en metros (x, z)
var _pulsado := false
var _derecho := false
var _arrastrando := false
var _inicio := Vector2.ZERO
var _nota_tocada = null
var _version_vista := -1
var _version_biomas_vista := -1


func _ready() -> void:
	layer = 12
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if mundo:
		descubierto = Descubierto.de(mundo)
		descubierto.notas_cambiadas.connect(_al_cambiar_notas)
	raiz = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	raiz.gui_input.connect(_raton)
	add_child(raiz)
	terreno = ColorRect.new()
	terreno.set_anchors_preset(Control.PRESET_FULL_RECT)
	terreno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	terreno.material = mat
	raiz.add_child(terreno)
	var recorte := Control.new()  # (lo pegado al mundo, recortado a la pantalla)
	recorte.set_anchors_preset(Control.PRESET_FULL_RECT)
	recorte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	recorte.clip_contents = true
	raiz.add_child(recorte)
	capa = Control.new()
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.draw.connect(_dibujar_capa)
	recorte.add_child(capa)
	capa_notas = Control.new()
	capa_notas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_notas.draw.connect(_dibujar_notas)
	recorte.add_child(capa_notas)
	viva = Control.new()
	viva.set_anchors_preset(Control.PRESET_FULL_RECT)
	viva.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viva.draw.connect(_dibujar_viva)
	raiz.add_child(viva)
	marco = Control.new()
	marco.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.draw.connect(_dibujar_marco)
	raiz.add_child(marco)
	_crear_ventanita()


func _al_cambiar_notas() -> void:
	if capa_notas:
		capa_notas.queue_redraw()


func alternar() -> void:
	abierta = not abierta
	visible = abierta
	get_tree().paused = abierta and not Red.activa()  # (online no se para) con el mapa abierto el juego se para
	ventanita.visible = false
	_pulsado = false
	_arrastrando = false
	_nota_tocada = null
	if abierta:
		var j: Vector3 = mundo.jugador.global_position
		centro = Vector2(j.x, j.z)
		_buscar_tramos()
		_actualizar_texturas(true)
		_rehacer_capas()


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if mundo == null:
		return
	if Input.is_action_just_pressed("mapa") and not (abierta and ventanita.visible) \
			and not mundo.ventana_inventario.abierta and not mundo.supervivencia.esta_muerto:
		alternar()
	if not abierta:
		return
	_actualizar_texturas(false)
	if not ventanita.visible and get_tree().paused:  # (online el juego no se para: las teclas mueven al personaje)
		_teclas(delta)
	# Cuando se deja de hacer zoom, la capa se vuelve a dibujar nítida
	if not is_equal_approx(_ppm_dibujado, 1.0 / mpp):
		_tiempo_quieto += delta
		if _tiempo_quieto > 0.12:
			_rehacer_capas()
	_colocar_vista()
	viva.queue_redraw()


func _teclas(delta: float) -> void:
	var mover := Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo")
	if mover != Vector2.ZERO:
		centro += mover * VELOCIDAD_PANTALLA * mpp * delta
		_limitar_centro()
	var zoom := Input.get_action_strength("alejar") - Input.get_action_strength("acercar")
	if absf(zoom) > 0.05:
		_zoom(exp(zoom * 1.8 * delta), raiz.size / 2.0)
	if Input.is_action_just_pressed("interactuar"):  # (✕ con mando, E con teclado): nota en el centro
		var nota = _nota_en(raiz.size / 2.0)
		if nota != null:
			_abrir_ventanita(nota, raiz.size / 2.0)
		else:
			_punto_nueva = centro
			_abrir_ventanita(null, raiz.size / 2.0)


func _input(evento: InputEvent) -> void:
	if not abierta:
		return
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if ventanita.visible:
			ventanita.visible = false
		else:
			alternar()
	elif ventanita.visible and evento.is_action_pressed("ui_cancel") and not evento is InputEventKey:
		get_viewport().set_input_as_handled()  # ○ del mando: cerrar la nota
		ventanita.visible = false


# ---------------------------------------------------------------- vista (zoom y desplazamiento)

func _a_pantalla(p: Vector2) -> Vector2:
	return (p - centro) / mpp + raiz.size / 2.0


func _a_mundo(m: Vector2) -> Vector2:
	return centro + (m - raiz.size / 2.0) * mpp


func _zoom(factor: float, alrededor: Vector2) -> void:
	var antes := _a_mundo(alrededor)
	mpp = clampf(mpp * factor, ZOOM_CERCA, ZOOM_LEJOS)
	centro += antes - _a_mundo(alrededor)  # el punto bajo el ratón se queda quieto
	_limitar_centro()
	_tiempo_quieto = 0.0


func _limitar_centro() -> void:
	if descubierto == null:
		return
	var o: Vector2 = descubierto.origen
	var lado: float = Descubierto.LADO * Descubierto.CELDA
	centro = centro.clamp(o, o + Vector2(lado, lado))


## Pasa la vista al shader y coloca las capas pegadas al mundo.
func _colocar_vista() -> void:
	var tam := raiz.size
	var mat: ShaderMaterial = terreno.material
	mat.set_shader_parameter("vista_origen", centro - tam * mpp / 2.0)
	mat.set_shader_parameter("vista_metros", tam * mpp)
	mat.set_shader_parameter("px_por_metro", 1.0 / mpp)
	mat.set_shader_parameter("tam_px", tam)
	var escala := (1.0 / mpp) / maxf(_ppm_dibujado, 0.0001)
	for c in [capa, capa_notas]:
		c.scale = Vector2(escala, escala)
		c.position = tam / 2.0 - centro / mpp
	marco.queue_redraw()


func _actualizar_texturas(forzar: bool) -> void:
	if descubierto == null:
		return
	if not forzar and _version_vista == descubierto.version and _version_biomas_vista == descubierto.version_biomas:
		return
	_version_vista = descubierto.version
	_version_biomas_vista = descubierto.version_biomas
	var mat: ShaderMaterial = terreno.material
	mat.set_shader_parameter("mascara", descubierto.textura_mascara())
	mat.set_shader_parameter("biomas", descubierto.textura_biomas())
	mat.set_shader_parameter("tex_origen", descubierto.origen)
	mat.set_shader_parameter("tex_metros", Descubierto.LADO * Descubierto.CELDA)
	mat.set_shader_parameter("barrio", descubierto.textura_barrio)
	mat.set_shader_parameter("barrio_tam", Vector2(mundo.tamano_mapa))


func _rehacer_capas() -> void:
	_ppm_dibujado = 1.0 / mpp
	_tiempo_quieto = 0.0
	capa.queue_redraw()
	capa_notas.queue_redraw()
	_colocar_vista()


# ---------------------------------------------------------------- ratón

func _raton(evento: InputEvent) -> void:
	if evento is InputEventMouseButton:
		var b: InputEventMouseButton = evento
		if b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(1.0 / 1.18, b.position)
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.18, b.position)
		elif b.button_index == MOUSE_BUTTON_LEFT or b.button_index == MOUSE_BUTTON_RIGHT:
			if b.pressed:
				if ventanita.visible:
					ventanita.visible = false  # clic fuera de la ventanita: se cierra
					return
				_pulsado = true
				_derecho = b.button_index == MOUSE_BUTTON_RIGHT
				_arrastrando = false
				_inicio = b.position
				_nota_tocada = _nota_en(b.position)
			elif _pulsado:
				_pulsado = false
				if _arrastrando:
					if _nota_tocada != null:
						descubierto.mover_nota(_nota_tocada, _nota_tocada["x"], _nota_tocada["z"])
				elif _derecho:
					if _nota_tocada != null:
						descubierto.borrar_nota(_nota_tocada)
					else:
						var p := _a_mundo(b.position)
						descubierto.nueva_nota(p.x, p.y, "cruz", "")
				elif b.shift_pressed and mundo.depuracion and mundo.depuracion.activo():
					var p := _a_mundo(b.position)  # depuración: te lleva a ese sitio
					alternar()
					mundo.depuracion.teletransportar(Vector3(p.x, 0, p.y), "the spot marked on the map")
				elif _nota_tocada != null:
					_abrir_ventanita(_nota_tocada, b.position)
				else:
					_punto_nueva = _a_mundo(b.position)
					_abrir_ventanita(null, b.position)
				_nota_tocada = null
	elif evento is InputEventMouseMotion and _pulsado:
		var m: InputEventMouseMotion = evento
		if not _arrastrando and m.position.distance_to(_inicio) > 5.0:
			_arrastrando = true
		if _arrastrando:
			if _nota_tocada != null and not _derecho:
				var p := _a_mundo(m.position)
				_nota_tocada["x"] = snappedf(p.x, 0.1)
				_nota_tocada["z"] = snappedf(p.y, 0.1)
				capa_notas.queue_redraw()
			else:
				centro -= m.relative * mpp
				_limitar_centro()


## La nota que hay bajo un punto de la pantalla (o null).
func _nota_en(m: Vector2):
	if descubierto == null:
		return null
	var mejor = null
	var mejor_d := 16.0
	for n in descubierto.notas:
		var d := _a_pantalla(Vector2(n["x"], n["z"])).distance_to(m)
		if d < mejor_d:
			mejor_d = d
			mejor = n
	return mejor


# ---------------------------------------------------------------- la ventanita de las notas

func _crear_ventanita() -> void:
	ventanita = PanelContainer.new()
	ventanita.add_theme_stylebox_override("panel", Estilo.caja_papel(12))
	ventanita.visible = false
	raiz.add_child(ventanita)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 8)
	ventanita.add_child(caja)
	_titulo_nota = Label.new()
	_titulo_nota.add_theme_font_override("font", Estilo.fuente(Estilo.FUENTE_TITULO))
	_titulo_nota.add_theme_font_size_override("font_size", 22)
	_titulo_nota.add_theme_color_override("font_color", Estilo.TINTA)
	caja.add_child(_titulo_nota)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)
	caja.add_child(fila)
	for icono in Iconos.NOTAS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(36, 36)
		b.flat = true
		b.tooltip_text = Iconos.NOMBRES[icono]
		b.focus_mode = Control.FOCUS_ALL
		var vacio := StyleBoxEmpty.new()
		for estado in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			b.add_theme_stylebox_override(estado, vacio)
		b.draw.connect(func():
			var c := b.size / 2.0
			if icono == _icono_elegido:
				Estilo.trazo_circulo(b, c, 16.0, Estilo.TINTA, 1.6)
			elif b.has_focus() or b.is_hovered():
				Estilo.trazo_circulo(b, c, 16.0, Estilo.TINTA_SUAVE, 1.2)
			Iconos.dibujar(b, icono, c, 22.0, Iconos.color_nota(icono)))
		b.pressed.connect(func():
			_icono_elegido = icono
			for o in _botones_icono:
				o.queue_redraw())
		b.mouse_entered.connect(b.queue_redraw)
		b.mouse_exited.connect(b.queue_redraw)
		b.focus_entered.connect(b.queue_redraw)
		b.focus_exited.connect(b.queue_redraw)
		fila.add_child(b)
		_botones_icono.append(b)
	_texto_nota = LineEdit.new()
	_texto_nota.max_length = 40
	_texto_nota.placeholder_text = "Write something (optional)"
	_texto_nota.custom_minimum_size = Vector2(300, 0)
	_texto_nota.add_theme_font_override("font", Estilo.fuente(Estilo.FUENTE_MANO))
	_texto_nota.add_theme_font_size_override("font_size", 17)
	_texto_nota.add_theme_color_override("font_color", Estilo.TINTA)
	_texto_nota.add_theme_color_override("font_placeholder_color", Estilo.TINTA_SUAVE)
	_texto_nota.add_theme_color_override("caret_color", Estilo.TINTA)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Estilo.PAPEL.lightened(0.15)
	fondo.border_color = Estilo.TINTA_SUAVE
	fondo.border_width_bottom = 2
	fondo.set_content_margin_all(6)
	_texto_nota.add_theme_stylebox_override("normal", fondo)
	_texto_nota.add_theme_stylebox_override("focus", fondo)
	_texto_nota.text_submitted.connect(func(_t): _guardar_nota())
	caja.add_child(_texto_nota)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 10)
	caja.add_child(botones)
	var guardar := _boton("Save")
	guardar.pressed.connect(_guardar_nota)
	botones.add_child(guardar)
	_boton_borrar = _boton("Delete")
	_boton_borrar.add_theme_color_override("font_color", Estilo.TINTA_ROJA)
	_boton_borrar.pressed.connect(func():
		if _nota_editando != null:
			descubierto.borrar_nota(_nota_editando)
		ventanita.visible = false)
	botones.add_child(_boton_borrar)
	var cancelar := _boton("Cancel")
	cancelar.pressed.connect(func(): ventanita.visible = false)
	botones.add_child(cancelar)


func _boton(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_override("font", Estilo.fuente(Estilo.FUENTE_HUD))
	b.add_theme_font_size_override("font_size", 16)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Estilo.TINTA)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0, 0, 0, 0)
	normal.border_color = Estilo.TINTA_SUAVE
	normal.border_width_bottom = 2
	normal.set_content_margin_all(4)
	var encima := normal.duplicate()
	encima.border_color = Estilo.TINTA
	encima.bg_color = Color(Estilo.PAPEL_SOMBRA, 0.5)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", encima)
	b.add_theme_stylebox_override("pressed", encima)
	b.add_theme_stylebox_override("focus", encima)
	return b


func _abrir_ventanita(nota, junto_a: Vector2) -> void:
	_nota_editando = nota
	_titulo_nota.text = "NEW NOTE" if nota == null else "EDIT NOTE"
	_icono_elegido = "cruz" if nota == null else str(nota.get("icono", "cruz"))
	_texto_nota.text = "" if nota == null else str(nota.get("texto", ""))
	_boton_borrar.visible = nota != null
	ventanita.visible = true
	ventanita.reset_size()
	var tam := ventanita.get_combined_minimum_size()
	var pos := junto_a + Vector2(18, -tam.y * 0.5)
	if pos.x + tam.x > raiz.size.x - 10:
		pos.x = junto_a.x - 18 - tam.x
	ventanita.position = pos.clamp(Vector2(10, 10), raiz.size - tam - Vector2(10, 10))
	for b in _botones_icono:
		b.queue_redraw()
	if Ajustes.usando_mando:
		_botones_icono[maxi(Iconos.NOTAS.find(_icono_elegido), 0)].grab_focus()
	else:
		_texto_nota.grab_focus()
		_texto_nota.caret_column = _texto_nota.text.length()


func _guardar_nota() -> void:
	if not ventanita.visible:
		return
	if _nota_editando != null:
		descubierto.cambiar_nota(_nota_editando, _icono_elegido, _texto_nota.text)
	else:
		descubierto.nueva_nota(_punto_nueva.x, _punto_nueva.y, _icono_elegido, _texto_nota.text)
	ventanita.visible = false


# ---------------------------------------------------------------- lo que el mapa apunta solo

func _visto(p: Vector3) -> bool:
	return descubierto != null and descubierto.visto(p.x, p.z)


## Carreteras y sendero: los trozos que pasan por celdas descubiertas.
func _buscar_tramos() -> void:
	_tramos.clear()
	var mg = mundo.get("mundo_grande")
	if mg == null or descubierto == null:
		return
	var o: Vector2 = descubierto.origen
	var paso: float = Descubierto.CELDA
	var lado: float = Descubierto.LADO * paso
	var barrio: Rect2 = mg.barrio
	if mg.red:
		_tramos_red(mg.red, barrio)
	for cz in ([] if mg.red else mg.carreteras_x):
		_tramos_recta(func(t): return Vector2(o.x + t, cz), lado, paso, barrio, "carretera")
	for cx in ([] if mg.red else mg.carreteras_z):
		_tramos_recta(func(t): return Vector2(cx, maxf(o.y + t, mg.costa.fin_carretera() if mg.costa else -INF)), lado, paso, barrio, "carretera")
	for q in (mg.costa.pasarelas() if mg.costa else []):  # muelles de madera
		if descubierto.visto(q[0].x, q[0].y) or descubierto.visto(q[1].x, q[1].y):
			_tramos.append([q[0], q[1], "carretera"])
	for i in range(1, mg.camino.size()):
		var a: Vector2 = mg.camino[i - 1]
		var b: Vector2 = mg.camino[i]
		var medio := (a + b) / 2.0
		if descubierto.visto(medio.x, medio.y):
			_tramos.append([a, b, "sendero"])


## La red de caminos nueva, de a ~24 m, solo lo descubierto y fuera del barrio.
func _tramos_red(red: RedCaminos, barrio: Rect2) -> void:
	for v: Dictionary in red.vias:
		var pts: PackedVector2Array = v.pts
		var tipo: String = ["", "carretera", "carretera", "tierra", "sendero"][v.nivel]
		var i := 0
		while i < pts.size() - 1:
			var j := mini(i + 3, pts.size() - 1)
			var medio := (pts[i] + pts[j]) / 2.0
			if not v.tun[i] and descubierto.visto(medio.x, medio.y) and not barrio.has_point(medio):
				_tramos.append([pts[i], pts[j], tipo])
			i = j


func _tramos_recta(punto: Callable, lado: float, paso: float, barrio: Rect2, tipo: String) -> void:
	var desde = null
	var t := 0.0
	while t <= lado:
		var p: Vector2 = punto.call(t + paso * 0.5)
		var vale: bool = descubierto.visto(p.x, p.y) and not barrio.has_point(p)
		if vale and desde == null:
			desde = punto.call(t)
		elif not vale and desde != null:
			_tramos.append([desde, punto.call(t), tipo])
			desde = null
		t += paso
	if desde != null:
		_tramos.append([desde, punto.call(lado), tipo])


func _m(p: Vector2) -> Vector2:  # metros → puntos de la capa
	return p * _ppm_dibujado


func _m3(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) * _ppm_dibujado


func _rotulo(l: CanvasItem, donde: Vector2, texto: String, tam := 17, color := Estilo.TINTA, fuente_ruta := Estilo.FUENTE_TITULO) -> void:
	var f := Estilo.fuente(fuente_ruta)
	var ancho := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var p := donde - Vector2(ancho / 2.0, 0)
	l.draw_string_outline(f, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(Estilo.PAPEL, 0.85))
	l.draw_string(f, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


func _sitio(l: CanvasItem, pos: Vector3, icono: String, nombre: String, color := Estilo.TINTA) -> void:
	var m := _m3(pos)
	Iconos.dibujar(l, icono, m, 24.0, color)
	if nombre != "":
		_rotulo(l, m + Vector2(0, 30), nombre, 17, color)


func _dibujar_capa() -> void:
	if mundo == null or descubierto == null:
		return
	var ppm := _ppm_dibujado
	var vistas: Array = mundo.vinetas_vistas
	# Carreteras (doble línea) y sendero (puntos)
	var mg = mundo.get("mundo_grande")
	var medio: float = (mg.ANCHO_CARRETERA if mg else 7.0) / 2.0 * ppm
	for tramo in _tramos:
		var a := _m(tramo[0])
		var b := _m(tramo[1])
		if tramo[2] == "carretera":
			var n := (b - a).orthogonal().normalized()
			if medio >= 2.5:
				capa.draw_line(a, b, Color(0.95, 0.9, 0.78, 0.7), medio * 2.0)
				Estilo.trazo(capa, a + n * medio, b + n * medio, Estilo.TINTA, 1.5, 0.8)
				Estilo.trazo(capa, a - n * medio, b - n * medio, Estilo.TINTA, 1.5, 0.8)
			else:
				Estilo.trazo(capa, a, b, Estilo.TINTA, 2.2, 0.6)
		elif tramo[2] == "tierra":  # camino de tierra: una sola raya fina
			capa.draw_line(a, b, Color(Estilo.TINTA, 0.6), maxf(1.2, medio * 0.5), true)
		else:
			var largo := a.distance_to(b)
			var k := 0.0
			while k < largo:
				capa.draw_circle(a.lerp(b, k / largo), 1.3, Estilo.TINTA)
				k += 6.0
	# Tus construcciones: de cerca pieza a pieza; de lejos, un cuadrito por grupo
	var cerca := mpp_dibujado() <= 1.2
	var grupos := {}
	for c in get_tree().get_nodes_in_group("construcciones"):
		var p: Vector3 = c.global_position
		if not _visto(p):
			continue
		if not cerca:
			grupos[Vector2i(floori(p.x / 12.0), floori(p.z / 12.0))] = true
			continue
		var pieza: String = c.get("pieza")
		var m := _m3(p)
		if pieza in PIEZAS_ICONO:
			Iconos.dibujar(capa, pieza, m, maxf(10.0, ppm * 1.2), Estilo.TINTA)
		elif pieza in PIEZAS_MURO:
			var largo := maxf(ppm, 3.0) * 0.5
			var esquina: int = c.get("esquina")
			var g := 2.4 if pieza in ["muro", "hormigon", "puerta_blindada"] else 1.5
			if esquina >= 0:
				for d in c.BRAZOS[esquina]:
					capa.draw_line(m, m + Vector2(d) * largo, Estilo.TINTA, g)
			else:
				var eje := Vector2(1, 0) if c.get("a_lo_largo_x") else Vector2(0, 1)
				capa.draw_line(m - eje * largo, m + eje * largo, Estilo.TINTA_ROJA if pieza == "pinchos" else Estilo.TINTA, g)
		else:
			var lado := maxf(ppm, 2.0)
			capa.draw_rect(Rect2(m - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), Estilo.TINTA_SUAVE)
	for g in grupos:
		var m := (Vector2(g) + Vector2(0.5, 0.5)) * 12.0 * ppm
		var r := Rect2(m - Vector2(4, 4), Vector2(8, 8))
		Estilo.rayado(capa, r, Estilo.TINTA, 2.5, 1.0)
		capa.draw_rect(r, Estilo.TINTA, false, 1.4)
	# Coches y bicis que has visto
	for v in get_tree().get_nodes_in_group("vehiculos"):
		if _visto(v.global_position):
			Iconos.dibujar(capa, "coche", _m3(v.global_position), 14.0, Estilo.TINTA_AZUL)
	for v in get_tree().get_nodes_in_group("bicis"):
		if _visto(v.global_position):
			Iconos.dibujar(capa, "bici", _m3(v.global_position), 13.0, Estilo.TINTA_AZUL)
	# Zonas con radiación (círculo a rayas y el trébol)
	for z in get_tree().get_nodes_in_group("zonas_radiactivas"):
		if "zona_" + z.tipo in vistas:
			var c := _m3(z.global_position)
			var r: float = z.RADIO * ppm
			_circulo_discontinuo(capa, c, r, TINTA_RADIACION, 1.6)
			_sitio(capa, z.global_position, "radiacion", z.nombre().capitalize(), TINTA_RADIACION)
	# Territorios de grupos rivales
	for t in get_tree().get_nodes_in_group("territorios"):
		if not ("territorio_" + t.id) in vistas:
			continue
		var color: Color = t.datos["panuelo"]
		if t.derrotado:
			color = Estilo.TINTA_SUAVE
		var tinta_t := Color(color.darkened(0.35), 0.9)
		_circulo_discontinuo(capa, _m3(t.global_position), t.radio * ppm, tinta_t, 2.0)
		_sitio(capa, t.global_position, "territorio", "Territory of " + t.nombre() + (" (empty)" if t.derrotado else ""), tinta_t)
	# Refugios de supervivientes
	for r in get_tree().get_nodes_in_group("refugios"):
		if "refugio_" + r.dueno_nombre in vistas:
			_sitio(capa, r.global_position, "refugio", "Shelter of " + r.dueno_nombre)
	for a in get_tree().get_nodes_in_group("aldeas"):  # AL-01
		if "aldea_" + a.id in vistas:
			_sitio(capa, a.global_position, "hoguera", a.nombre())
	# Lugares: con nombre si ya llegaste; un "?" si solo lo has visto de lejos
	for lugar in get_tree().get_nodes_in_group("lugares"):
		if "lugar_" + lugar.tipo in vistas:
			_sitio(capa, lugar.global_position, lugar.tipo, lugar.nombre().capitalize())
		elif _visto(lugar.global_position):
			_sitio(capa, lugar.global_position, "pregunta", "")
	# La fábrica y tu barrio
	var fabrica = mundo.get("fabrica")
	if fabrica and ("fabrica" in vistas or _visto(fabrica.global_position)):
		_sitio(capa, fabrica.global_position, "fabrica", "Factory")
	var t: Vector2i = mundo.tamano_mapa
	var hogar := Vector3(t.x / 2.0, 0, -4.0)
	Iconos.dibujar(capa, "hogar", _m3(hogar) + Vector2(0, -26), 22.0, Estilo.TINTA)
	_rotulo(capa, _m3(hogar), "Neighbourhood", 19)


func mpp_dibujado() -> float:
	return 1.0 / maxf(_ppm_dibujado, 0.0001)


func _circulo_discontinuo(l: CanvasItem, c: Vector2, r: float, color: Color, grosor: float) -> void:
	var n := clampi(int(r * TAU / 9.0), 12, 160)
	for i in range(0, n, 2):
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		l.draw_line(c + Vector2.from_angle(a0) * r, c + Vector2.from_angle(a1) * r, color, grosor, true)


func _dibujar_notas() -> void:
	if descubierto == null:
		return
	var f := Estilo.fuente(Estilo.FUENTE_MANO)
	for n in descubierto.notas:
		var m := _m(Vector2(n["x"], n["z"]))
		var icono := str(n.get("icono", "cruz"))
		var color := Iconos.color_nota(icono)
		if n == _nota_tocada and _arrastrando:
			Estilo.trazo_circulo(capa_notas, m, 15.0, Estilo.TINTA_SUAVE, 1.2)
		Iconos.dibujar(capa_notas, icono, m, 20.0, color)
		var texto := str(n.get("texto", ""))
		if texto != "":
			var ancho := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var p := m + Vector2(-ancho / 2.0, 26)
			capa_notas.draw_string_outline(f, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(Estilo.PAPEL, 0.9))
			capa_notas.draw_string(f, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)


func _dibujar_viva() -> void:
	if mundo == null or mundo.jugador == null:
		return
	var j: Vector3 = mundo.jugador.global_position
	# Ubicaciones compartidas por el celular (scripts/celular/celular.gd): pin que se desvanece
	if mundo.get("movil") and mundo.movil.has_method("dibujar_pines"):
		mundo.movil.dibujar_pines(viva, func(p: Vector3): return _a_pantalla(Vector2(p.x, p.z)), 1.0 / maxf(mpp, 0.0001),
			func(m: Vector2): return Rect2(Vector2.ZERO, raiz.size).has_point(m))
	Iconos.flecha(viva, _a_pantalla(Vector2(j.x, j.z)), -mundo.jugador.mirando, 15.0)
	if Ajustes.usando_mando and not ventanita.visible:  # cruz del centro (para poner notas con ✕)
		var c := raiz.size / 2.0
		viva.draw_arc(c, 9.0, 0.0, TAU, 24, Estilo.TINTA_ROJA, 1.5, true)
		viva.draw_line(c + Vector2(-15, 0), c + Vector2(-5, 0), Estilo.TINTA_ROJA, 1.5)
		viva.draw_line(c + Vector2(5, 0), c + Vector2(15, 0), Estilo.TINTA_ROJA, 1.5)
		viva.draw_line(c + Vector2(0, -15), c + Vector2(0, -5), Estilo.TINTA_ROJA, 1.5)
		viva.draw_line(c + Vector2(0, 5), c + Vector2(0, 15), Estilo.TINTA_ROJA, 1.5)


# ---------------------------------------------------------------- rosa de los vientos, escala y ayuda

func _dibujar_marco() -> void:
	var tam := marco.size
	# Rosa de los vientos (arriba a la derecha)
	var c := Vector2(tam.x - 78, 86)
	var f := Estilo.fuente(Estilo.FUENTE_TITULO)
	marco.draw_circle(c, 40.0, Color(Estilo.PAPEL, 0.75))
	Estilo.trazo_circulo(marco, c, 40.0, Estilo.TINTA, 1.4)
	Estilo.trazo_circulo(marco, c, 30.0, Estilo.TINTA_SUAVE, 1.0)
	for k in 4:
		var a := k * PI / 2.0 - PI / 2.0
		var punta := c + Vector2.from_angle(a) * 36.0
		var lado1 := c + Vector2.from_angle(a + PI / 2.0) * 6.0
		var lado2 := c + Vector2.from_angle(a - PI / 2.0) * 6.0
		marco.draw_colored_polygon(PackedVector2Array([c, lado1, punta]), Estilo.TINTA_ROJA if k == 0 else Estilo.TINTA)
		Estilo.trazo_forma(marco, PackedVector2Array([lado1, punta, lado2]), Estilo.TINTA, 1.2, false, 0.4)
	for k in 4:
		var a := k * PI / 2.0 + PI / 4.0
		Estilo.trazo(marco, c, c + Vector2.from_angle(a) * 20.0, Estilo.TINTA, 1.0, 0.3)
	var n_ancho := f.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	marco.draw_string_outline(f, c + Vector2(-n_ancho / 2.0, -46), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Estilo.PAPEL)
	marco.draw_string(f, c + Vector2(-n_ancho / 2.0, -46), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Estilo.TINTA_ROJA)
	# Escala (abajo a la izquierda): una distancia redonda que mida ~120 px
	var metros := 120.0 * mpp
	var redonda := 10.0
	for v in [10.0, 20.0, 50.0, 100.0, 200.0, 500.0, 1000.0, 2000.0]:
		if v <= metros:
			redonda = v
	var largo := redonda / mpp
	var o := Vector2(40, tam.y - 56)
	marco.draw_rect(Rect2(o - Vector2(10, 30), Vector2(largo + 20, 46)), Color(Estilo.PAPEL, 0.75))
	Estilo.trazo(marco, o, o + Vector2(largo, 0), Estilo.TINTA, 2.0, 0.5)
	for k in 3:
		var x := largo * k / 2.0
		Estilo.trazo(marco, o + Vector2(x, -6), o + Vector2(x, 6), Estilo.TINTA, 1.5, 0.3)
	marco.draw_rect(Rect2(o + Vector2(0, -3), Vector2(largo / 2.0, 3)), Estilo.TINTA)
	var etiqueta := "%d m" % int(redonda) if redonda < 1000.0 else "%d km" % int(redonda / 1000.0)
	marco.draw_string(Estilo.fuente(Estilo.FUENTE_MANO), o + Vector2(0, -12), etiqueta, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Estilo.TINTA)
	# Ayuda (abajo, chiquita)
	var ayuda := _texto_ayuda()
	var fh := Estilo.fuente(Estilo.FUENTE_HUD)
	var ancho := fh.get_string_size(ayuda, HORIZONTAL_ALIGNMENT_LEFT, -1, Estilo.TAM_HINT).x
	var p := Vector2((tam.x - ancho) / 2.0, tam.y - 20)
	marco.draw_rect(Rect2(p - Vector2(10, 17), Vector2(ancho + 20, 24)), Estilo.MANCHA)
	marco.draw_string(fh, p, ayuda, HORIZONTAL_ALIGNMENT_LEFT, -1, Estilo.TAM_HINT, Estilo.TINTA_CLARA)


func _texto_ayuda() -> String:
	if Ajustes.usando_mando:
		return "Left stick: move  ·  Right stick: zoom  ·  ✕: note  ·  Touchpad: close"
	var texto := "Wheel / Z X: zoom  ·  Drag / WASD: move  ·  Click: note  ·  Right click: quick mark  ·  %s: close" % tecla_de("mapa")
	if mundo and mundo.depuracion and mundo.depuracion.activo():
		texto += "  ·  Shift+click: go"
	return texto


## La tecla (del teclado) que hace una acción, como texto: "J".
static func tecla_de(accion: String) -> String:
	if InputMap.has_action(accion):
		for e in InputMap.action_get_events(accion):
			if e is InputEventKey:
				var k: InputEventKey = e
				var codigo := k.keycode if k.keycode != KEY_NONE else k.physical_keycode
				return OS.get_keycode_string(codigo)
	return "?"

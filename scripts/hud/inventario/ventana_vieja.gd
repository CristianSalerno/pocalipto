extends CanvasLayer
## Ventana de inventario: se abre y se cierra con Tab (o I).
## Muestra cada objeto que llevas con su icono, su nombre y cuántos tienes.
## Se maneja con el teclado: flechas (o WASD) para elegir hueco,
## E o Intro para comer o beber, y Q para tirar una unidad al suelo.
## (También funciona con el ratón: clic para usar, clic derecho para tirar.)
## Arriba se ve cuántos huecos y cuántos kilos llevas (ver scripts/mochila.gd).
## Debajo está la lista FABRICAR (recetas de datos/recetas.gd): baja con las flechas
## hasta una receta y pulsa E para fabricarla.

signal objeto_pulsado(nombre: String)  # clic izquierdo en un objeto
signal objeto_soltado(nombre: String)  # clic derecho en un objeto
signal receta_pulsada(indice: int)  # E (o clic) en una receta

const DatosObjetos = preload("res://datos/objetos.gd")
const DatosRecetas = preload("res://datos/recetas.gd")

const COLUMNAS := 6
const ALTO_INFINITO := 236.0  # alto de la lista de objetos con materiales infinitos
const TAM_HUECO := 72  # tamaño de cada hueco en píxeles
const TAM_ICONO := 48  # los iconos miden 16 px y se dibujan 3 veces más grandes

var rejilla: GridContainer
var nota: Label  # mensajito dentro de la ventana ("Te comes la lata"...)
var etiqueta_carga: Label  # "Huecos 3/12 · Peso 4.5/25 kg"
var mochila: Node
var seleccion := 0  # hueco elegido con el teclado
var etiqueta_ayuda_inv: Label  # la línea de teclas de abajo (cambia si juegas con mando)
var etiqueta_seleccion: Label  # "Lata de comida x2 — E: comer · Q: tirar"
var huecos_dibujados := []  # Panel de cada hueco, para marcar el elegido
var caja_recetas: VBoxContainer
var recetas_dibujadas := []  # PanelContainer de cada receta
var abierta := false
var nota_de := Callable()  # tiendas.gd: (tipo) -> "goes off in 5 h" o "" (lo fresco)
var cerca_de_mesa := false  # lo pone el mundo al abrir la ventana
var retrato: VBoxContainer  # el personaje dibujado (scripts/retrato_personaje.gd)
var panel_equipo: VBoxContainer  # lo que llevas puesto, alrededor del retrato (scripts/hud/panel_equipo.gd)
var rollo_recetas: ScrollContainer
var rollo_rejilla: ScrollContainer  # solo se desliza con los materiales infinitos (hay de todo)
var lleva_pistola := false  # lo pone el mundo al abrir (para dibujarla en la mano)
var fotograma_abierta := -1  # la tecla que abrió la ventana no debe usar nada


func _ready() -> void:
	layer = 10  # por encima del resto de la interfaz
	visible = false

	# Fondo oscuro semitransparente que cubre toda la pantalla
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.55)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)

	# Un contenedor que centra la ventana en la pantalla
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _estilo(Color(0.12, 0.11, 0.10), Color(0.45, 0.36, 0.25), 3, 16))
	centro.add_child(panel)

	# A la izquierda, el personaje (cómo está); a la derecha, la mochila y fabricar
	var dos_lados := HBoxContainer.new()
	dos_lados.add_theme_constant_override("separation", 18)
	panel.add_child(dos_lados)
	retrato = VBoxContainer.new()
	retrato.set_script(load("res://scripts/retrato_personaje.gd"))
	panel_equipo = load("res://scripts/hud/panel_equipo.gd").new()
	dos_lados.add_child(panel_equipo)
	panel_equipo.armar(self, retrato)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 7)
	columna.custom_minimum_size.x = 800
	dos_lados.add_child(columna)

	var titulo := Label.new()
	var quien := Red.nombre_propio() if Red.activa() else String(Ajustes.personaje.get("nombre", "")).strip_edges()
	titulo.text = ("%s'S BACKPACK" % quien.to_upper()) if quien != "" else "INVENTORY"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", Color(0.93, 0.85, 0.7))
	columna.add_child(titulo)

	etiqueta_carga = Label.new()
	etiqueta_carga.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta_carga.add_theme_font_size_override("font_size", 20)
	etiqueta_carga.add_theme_color_override("font_color", Color(0.75, 0.75, 0.7))
	columna.add_child(etiqueta_carga)
	columna.add_child(panel_equipo.barra)

	rejilla = GridContainer.new()
	rejilla.columns = COLUMNAS
	rejilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	rejilla.add_theme_constant_override("h_separation", 8)
	rejilla.add_theme_constant_override("v_separation", 8)
	rollo_rejilla = ScrollContainer.new()
	rollo_rejilla.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rollo_rejilla.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rollo_rejilla.add_child(rejilla)
	columna.add_child(rollo_rejilla)

	var titulo_recetas := Label.new()
	titulo_recetas.text = "CRAFT"
	titulo_recetas.add_theme_font_size_override("font_size", 24)
	titulo_recetas.add_theme_color_override("font_color", Color(0.93, 0.85, 0.7))
	columna.add_child(titulo_recetas)
	caja_recetas = VBoxContainer.new()
	caja_recetas.add_theme_constant_override("separation", 4)
	caja_recetas.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # a todo el ancho: así se leen las descripciones
	rollo_recetas = ScrollContainer.new()  # con una mochila grande, las recetas se deslizan
	rollo_recetas.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rollo_recetas.add_child(caja_recetas)
	columna.add_child(rollo_recetas)

	etiqueta_seleccion = Label.new()
	etiqueta_seleccion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta_seleccion.add_theme_font_size_override("font_size", 22)
	etiqueta_seleccion.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	columna.add_child(etiqueta_seleccion)

	nota = Label.new()
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nota.add_theme_font_size_override("font_size", 20)
	nota.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(nota)

	var ayuda := Label.new()
	etiqueta_ayuda_inv = ayuda
	ayuda.text = "Arrows: select    ·    E / Enter: use or craft    ·    Q: drop one    ·    Tab / I: close"
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.add_theme_font_size_override("font_size", 19)
	ayuda.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	columna.add_child(ayuda)


## Abre la ventana si está cerrada y la cierra si está abierta.
func alternar() -> void:
	abierta = not abierta
	visible = abierta
	fotograma_abierta = Engine.get_process_frames()
	retrato.mostrar(abierta, lleva_pistola)
	if abierta:
		nota.text = ""
		actualizar()


## Conecta la ventana con la mochila (llamar una vez al crearla) y con la salud, el hambre...
func configurar(p_mochila: Node, p_supervivencia: Node = null) -> void:
	mochila = p_mochila
	retrato.supervivencia = p_supervivencia
	mochila.cambiada.connect(func(): if abierta: actualizar())
	(func(): if get_parent().modulo("equipo"): get_parent().modulo("equipo").cambio.connect(func(): if abierta: panel_equipo.actualizar())).call_deferred()


## Muestra un mensajito dentro de la ventana.
func mostrar_nota(texto: String) -> void:
	nota.text = texto


## Vuelve a dibujar los huecos con lo que llevas ahora.
func actualizar() -> void:
	for hijo in rejilla.get_children():
		rejilla.remove_child(hijo)
		hijo.queue_free()
	huecos_dibujados.clear()
	rejilla.columns = columnas()

	var pilas: Array = mochila.pilas()
	for i in huecos():
		if i < pilas.size():
			var nombre: String = pilas[i][0]
			rejilla.add_child(_crear_hueco(nombre, pilas[i][1], mochila.datos_de(nombre)))
		else:
			rejilla.add_child(_crear_hueco("", 0, {}))

	var peso: float = mochila.peso_total()
	etiqueta_carga.text = "Slots %d / %d     ·     Weight %.1f / %d kg" % [
		mochila.huecos_usados(), huecos(), peso, int(mochila.peso_maximo())]
	if mochila.infinito:
		etiqueta_carga.text = "DEBUG: infinite materials (nothing is used up, no workbench needed)"
	# En rojo si vas casi al máximo
	var lleno: bool = not mochila.infinito and (peso > mochila.peso_maximo() * 0.9 or mochila.huecos_usados() >= huecos())
	etiqueta_carga.add_theme_color_override("font_color", Color(0.95, 0.45, 0.35) if lleno else Color(0.75, 0.75, 0.7))

	for hijo in caja_recetas.get_children():
		caja_recetas.remove_child(hijo)
		hijo.queue_free()
	recetas_dibujadas.clear()
	for i in DatosRecetas.RECETAS.size():
		caja_recetas.add_child(_crear_fila_receta(i))
	rollo_recetas.custom_minimum_size.y = {1: 340.0, 2: 236.0}.get(ceili(huecos() / float(columnas())), 122.0)
	# Con materiales infinitos hay más de cien objetos: se ven dos filas y el resto se desliza
	rollo_rejilla.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if mochila.infinito else ScrollContainer.SCROLL_MODE_DISABLED
	rollo_rejilla.custom_minimum_size.y = ALTO_INFINITO if mochila.infinito else 0.0
	seleccion = mini(seleccion, huecos() + DatosRecetas.RECETAS.size() - 1)  # (al quitar los infinitos hay menos)
	panel_equipo.actualizar()
	_marcar_seleccion()


## Huecos que se dibujan: los de la mochila o, con materiales infinitos, uno por cada objeto que hay.
func huecos() -> int:
	return maxi(mochila.HUECOS, mochila.contenido.size()) if mochila.infinito else mochila.HUECOS


## Con más huecos, más columnas: así la ventana no se sale de la pantalla.
func columnas() -> int:
	return COLUMNAS if huecos() <= COLUMNAS * 2 else 10


## Teclado: mover la selección, usar y tirar.
func _process(_delta: float) -> void:
	if etiqueta_ayuda_inv:
		etiqueta_ayuda_inv.text = AYUDA_MANDO if Ajustes.usando_mando else AYUDA_TECLADO
	if not abierta or Engine.get_process_frames() == fotograma_abierta:
		return
	if panel_equipo.teclas():
		return
	var columnas := columnas()
	var total: int = huecos()
	var n_recetas: int = DatosRecetas.RECETAS.size()
	var antes := seleccion
	if seleccion < total:
		# En los huecos de la mochila
		if Input.is_action_just_pressed("mover_derecha"):
			seleccion = (seleccion + 1) % total
		if Input.is_action_just_pressed("mover_izquierda") and seleccion % columnas == 0:
			panel_equipo.entrar(seleccion / columnas)
			_marcar_seleccion()
			return
		if Input.is_action_just_pressed("mover_izquierda"):
			seleccion = (seleccion - 1 + total) % total
		if Input.is_action_just_pressed("mover_abajo"):
			if seleccion + columnas >= total and n_recetas > 0:
				seleccion = total  # baja a la primera receta
			else:
				seleccion = (seleccion + columnas) % total
		elif Input.is_action_just_pressed("mover_arriba"):
			if seleccion - columnas < 0 and n_recetas > 0:
				seleccion = total + n_recetas - 1  # sube a la última receta
			else:
				seleccion = (seleccion - columnas + total) % total
	else:
		# En la lista de recetas
		var i := seleccion - total
		if Input.is_action_just_pressed("mover_abajo"):
			seleccion = total + i + 1 if i + 1 < n_recetas else 0
		elif Input.is_action_just_pressed("mover_arriba"):
			seleccion = total + i - 1 if i > 0 else total - columnas
		if seleccion == antes and Input.is_action_just_pressed("inv_usar"):
			receta_pulsada.emit(i)
	if seleccion != antes:
		_marcar_seleccion()
		if seleccion < huecos_dibujados.size():
			rollo_rejilla.ensure_control_visible(huecos_dibujados[seleccion].get_parent())
	if seleccion >= total:
		return
	var nombre := _nombre_seleccionado()
	if nombre != "":
		if Input.is_action_just_pressed("inv_usar"):
			objeto_pulsado.emit(nombre)
		elif Input.is_action_just_pressed("inv_tirar"):
			objeto_soltado.emit(nombre)


func _nombre_seleccionado() -> String:
	var pilas: Array = mochila.pilas()
	if seleccion >= huecos():
		return ""
	return pilas[seleccion][0] if seleccion < pilas.size() else ""


## Marca con un borde claro el hueco elegido y explica qué se puede hacer con él.
func _marcar_seleccion() -> void:
	var elegido: int = seleccion if panel_equipo.foco < 0 else -1  # (con el cursor en el equipo, ninguno)
	for i in huecos_dibujados.size():
		var hueco: Panel = huecos_dibujados[i]
		var estilo: StyleBoxFlat = hueco.get_theme_stylebox("panel").duplicate()
		estilo.border_color = Color(0.98, 0.85, 0.45) if i == elegido else Color(0.32, 0.28, 0.22)
		estilo.set_border_width_all(3 if i == elegido else 2)
		hueco.add_theme_stylebox_override("panel", estilo)
	for i in recetas_dibujadas.size():
		var fila: PanelContainer = recetas_dibujadas[i]
		var elegida: bool = elegido == huecos() + i
		var estilo: StyleBoxFlat = fila.get_theme_stylebox("panel").duplicate()
		estilo.border_color = Color(0.98, 0.85, 0.45) if elegida else Color(0.32, 0.28, 0.22)
		estilo.set_border_width_all(3 if elegida else 1)
		fila.add_theme_stylebox_override("panel", estilo)
	if elegido < 0:
		return
	panel_equipo.mirar(mochila.tipo_de(_nombre_seleccionado()))
	if seleccion >= huecos():
		if seleccion - huecos() < recetas_dibujadas.size():
			rollo_recetas.ensure_control_visible.call_deferred(recetas_dibujadas[seleccion - huecos()])
		_poner_seleccion(_texto_receta(seleccion - huecos()))
		return
	var nombre := _nombre_seleccionado()
	if nombre == "":
		_poner_seleccion("(empty slot)")
		return
	var datos: Dictionary = mochila.datos_de(nombre)
	var texto := "%s x%d" % [nombre, mochila.cantidad(nombre)]
	if datos.has("consumir") or datos.has("poner") or datos.has("modulo"):
		texto += "   —   E: %s" % String(datos.get("verbo", "Use")).to_lower()
	texto += "   ·   Q: drop"
	var nota: String = nota_de.call(mochila.tipo_de(nombre)) if nota_de.is_valid() else ""
	_poner_seleccion(texto + ("   ·   " + nota if nota != "" else ""))


func _crear_hueco(nombre: String, cantidad: int, datos: Dictionary) -> Control:
	var ruta_icono: String = datos.get("icono", "")
	var verbo: String = datos.get("verbo", "Use")
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 2)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var hueco := Panel.new()
	hueco.custom_minimum_size = Vector2(TAM_HUECO, TAM_HUECO)
	var lleno := nombre != ""
	var color_fondo := Color(0.22, 0.20, 0.18) if lleno else Color(0.16, 0.15, 0.14)
	hueco.add_theme_stylebox_override("panel", _estilo(color_fondo, Color(0.32, 0.28, 0.22), 2, 0))
	hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(hueco)
	huecos_dibujados.append(hueco)

	if lleno:
		# El hueco responde al ratón: clic para usar (si se puede), clic derecho para tirar
		hueco.mouse_filter = Control.MOUSE_FILTER_STOP
		hueco.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hueco.tooltip_text = ("Click: %s\n" % verbo.to_lower() if datos.has("consumir") or datos.has("poner") or datos.has("modulo") else "") + "Right click: drop one"
		hueco.gui_input.connect(_al_pulsar_hueco.bind(nombre))
		hueco.mouse_entered.connect(func(): hueco.modulate = Color(1.25, 1.2, 1.05))
		hueco.mouse_exited.connect(func(): hueco.modulate = Color.WHITE)
		panel_equipo.preparar(hueco, mochila.tipo_de(nombre))

	if lleno and ruta_icono != "" and ResourceLoader.exists(ruta_icono):
		var icono := TextureRect.new()
		icono.texture = load(ruta_icono)
		icono.texture_filter = panel_equipo.filtro(icono.texture)  # los de 16 px, nítidos
		icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono.size = Vector2(TAM_ICONO, TAM_ICONO)
		icono.position = Vector2(TAM_HUECO - TAM_ICONO, TAM_HUECO - TAM_ICONO) / 2.0
		hueco.add_child(icono)

	if lleno:
		var numero := Label.new()
		numero.text = "x%d" % cantidad
		numero.add_theme_font_size_override("font_size", 20)
		numero.add_theme_color_override("font_shadow_color", Color.BLACK)
		numero.position = Vector2(TAM_HUECO - 30, TAM_HUECO - 22)
		hueco.add_child(numero)

	var etiqueta := Label.new()
	etiqueta.text = nombre
	etiqueta.custom_minimum_size = Vector2(TAM_HUECO, 0)
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD
	etiqueta.max_lines_visible = 2
	etiqueta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	etiqueta.add_theme_font_size_override("font_size", 16)
	etiqueta.add_theme_color_override("font_color", Color(0.85, 0.82, 0.75))
	caja.add_child(etiqueta)
	return caja


# ---------------------------------------------------------------- recetas

## Cuántos de cada ingrediente faltan para una receta: letra -> cuántos (vacío si no falta nada).
## true si la receta pide mesa de trabajo y no estás junto a una.
## Elige una receta por su número (G abre el inventario en la primera).
func elegir_receta(indice: int) -> void:
	seleccion = huecos() + clampi(indice, 0, DatosRecetas.RECETAS.size() - 1)
	_marcar_seleccion()


## Elige la primera receta de mesa de trabajo (al abrir el inventario desde la mesa).
func elegir_receta_de_mesa() -> void:
	for i in DatosRecetas.RECETAS.size():
		if DatosRecetas.RECETAS[i].get("mesa", false):
			seleccion = huecos() + i
			_marcar_seleccion()
			return


func falta_mesa(indice: int) -> bool:
	return DatosRecetas.RECETAS[indice].get("mesa", false) and not cerca_de_mesa and not mochila.infinito


func faltan_para(indice: int) -> Dictionary:
	var faltan := {}
	var ingredientes: Dictionary = DatosRecetas.RECETAS[indice]["ingredientes"]
	for tipo in ingredientes:
		var tengo: int = mochila.cantidad(DatosObjetos.OBJETOS[tipo]["nombre"])
		if tengo < ingredientes[tipo]:
			faltan[tipo] = ingredientes[tipo] - tengo
	return faltan


func _texto_ingredientes(ingredientes: Dictionary) -> String:
	var partes := []
	for tipo in ingredientes:
		partes.append("%d %s" % [ingredientes[tipo], String(DatosObjetos.OBJETOS[tipo]["nombre"]).to_lower()])
	return " + ".join(partes)


func _texto_receta(indice: int) -> String:
	var receta: Dictionary = DatosRecetas.RECETAS[indice]
	var nombre: String = DatosObjetos.OBJETOS[receta["resultado"]]["nombre"]
	var faltan := faltan_para(indice)
	if falta_mesa(indice):
		return "%s   —   you need to be next to a workbench (build one with B)" % nombre
	if faltan.is_empty():
		return "%s   —   E: craft (uses %s)" % [nombre, _texto_ingredientes(receta["ingredientes"])]
	return "%s   —   you need: %s" % [nombre, _texto_ingredientes(faltan)]


func _crear_fila_receta(indice: int) -> Control:
	var receta: Dictionary = DatosRecetas.RECETAS[indice]
	var datos: Dictionary = DatosObjetos.OBJETOS[receta["resultado"]]
	var se_puede := faltan_para(indice).is_empty() and not falta_mesa(indice)
	var fila := PanelContainer.new()
	fila.add_theme_stylebox_override("panel", _estilo(Color(0.2, 0.18, 0.16) if se_puede else Color(0.15, 0.14, 0.13), Color(0.32, 0.28, 0.22), 1, 6))
	fila.mouse_filter = Control.MOUSE_FILTER_STOP
	fila.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	fila.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			receta_pulsada.emit(indice))
	var linea := HBoxContainer.new()
	linea.add_theme_constant_override("separation", 10)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(linea)
	var icono := TextureRect.new()
	if ResourceLoader.exists(datos.get("icono", "")):
		icono.texture = load(datos["icono"])
	icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.custom_minimum_size = Vector2(32, 32)
	icono.modulate = Color.WHITE if se_puede else Color(1, 1, 1, 0.45)
	linea.add_child(icono)
	var nombre := Label.new()
	nombre.text = datos["nombre"] + ("  x%d" % receta["cantidad"] if receta["cantidad"] > 1 else "")
	nombre.custom_minimum_size = Vector2(190, 0)
	nombre.add_theme_font_size_override("font_size", 22)
	nombre.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8) if se_puede else Color(0.6, 0.58, 0.55))
	linea.add_child(nombre)
	var ingredientes := Label.new()
	var partes := []
	for tipo in receta["ingredientes"]:
		var nombre_ing: String = DatosObjetos.OBJETOS[tipo]["nombre"]
		partes.append("%d %s (you have %d)" % [receta["ingredientes"][tipo], nombre_ing.to_lower(), mochila.cantidad(nombre_ing)])
	ingredientes.text = "← " + " + ".join(partes)
	ingredientes.custom_minimum_size = Vector2(220, 0)
	ingredientes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # con muchos ingredientes baja de línea: no ensancha la ventana
	ingredientes.add_theme_font_size_override("font_size", 19)
	ingredientes.add_theme_color_override("font_color", Color(0.55, 0.85, 0.5) if faltan_para(indice).is_empty() else Color(0.85, 0.5, 0.4))
	var textos := VBoxContainer.new()  # la descripción debajo: así ninguna receta ensancha la ventana
	textos.add_theme_constant_override("separation", 0)
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.add_child(ingredientes)
	linea.add_child(textos)
	var descripcion := Label.new()
	descripcion.text = receta.get("descripcion", "")
	if receta.get("mesa", false):
		descripcion.text += "  (workbench)"
	descripcion.add_theme_font_size_override("font_size", 16)
	descripcion.add_theme_color_override("font_color", Color(0.6, 0.6, 0.58))
	descripcion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # entera: al final dice si hace falta el banco de trabajo
	textos.add_child(descripcion)
	recetas_dibujadas.append(fila)
	return fila


func _al_pulsar_hueco(evento: InputEvent, nombre: String) -> void:
	if evento is InputEventMouseButton:
		if evento.button_index == MOUSE_BUTTON_LEFT and not evento.pressed:  # al soltar: si se arrastra, no se usa
			objeto_pulsado.emit(nombre)
		elif evento.button_index == MOUSE_BUTTON_RIGHT and evento.pressed:
			objeto_soltado.emit(nombre)


func _estilo(fondo: Color, borde: Color, grosor: int, margen: int) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = borde
	estilo.set_border_width_all(grosor)
	estilo.set_corner_radius_all(4)
	estilo.set_content_margin_all(margen)
	return estilo


const AYUDA_TECLADO := "Arrows: select    ·    E / Enter: use or craft    ·    Q: drop one    ·    Tab / I: close"
const AYUDA_MANDO := "Left stick: select    ·    ✕: use or craft    ·    ○: drop one    ·    △: close"


## El texto de lo elegido, con los botones del mando si juegas con él.
func _poner_seleccion(texto: String) -> void:
	if Ajustes.usando_mando:
		texto = texto.replace("E: ", "✕: ").replace("Q: ", "○: ")
	etiqueta_seleccion.text = texto

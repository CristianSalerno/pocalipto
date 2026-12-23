extends VBoxContainer
## EQUIPO, dentro del inventario (23/12/2026): el muñeco con los lugares alrededor, los bolsillos del cinturón y la
## ficha que compara la pieza que miras con la que llevas puesta.
## - Clic en un lugar: te sacas lo que hay. Clic derecho: lo emparchas. Clic derecho en un bolsillo: lo vacías.
## - Arrastrar: de la mochila a un lugar (o a un bolsillo) y de un lugar a la mochila.
## - Teclado y mando: con la flecha izquierda, desde la primera columna de la mochila, se pasa al equipo.
## Aquí solo se dibuja y se pide: las reglas están en scripts/modulos/equipo.gd y scripts/3d/invierno/ropero.gd.

const Objetos = preload("res://datos/objetos.gd")
const Invierno = preload("res://datos/invierno.gd")
const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const Controles = preload("res://scripts/controles.gd")
const IZQUIERDA := [["sombrero", "HEAD"], ["cuello", "NECK"], ["torso", "COAT"], ["pecho", "VEST"], ["manos", "HANDS"]]
const DERECHA := [["espalda", "BACK"], ["cintura", "BELT"], ["piernas", "LEGS"], ["pies", "FEET"]]
const LADO := 56.0
const BORDE := Color(0.45, 0.36, 0.25)
const ELEGIDO := Color(0.98, 0.85, 0.45)
const VERDE := "#9ccf6f"
const ROJO := "#ef7a62"
const TENUE := "#a59c8b"

var ventana: CanvasLayer
var retrato: VBoxContainer
var barra: Control  # la barra de carga (la ventana la pone encima de los huecos)
var foco := -1  # lugar elegido con el teclado (índice de _casillas), o -1
var _casillas: Array[Panel] = []  # izquierda, derecha y bolsillos
var _claves := []  # el lugar de cada casilla, o el número de bolsillo
var _ficha: RichTextLabel
var _caja_bolsillos: HBoxContainer
var _aviso_bolsillos: Label
var _mirando := ""  # tipo de la pieza que se compara
var _receta := 0  # huella del personaje dibujado
var _espalda := ""


func armar(p_ventana: CanvasLayer, p_retrato: VBoxContainer) -> void:
	ventana = p_ventana
	retrato = p_retrato
	add_theme_constant_override("separation", 6)
	var medio := HBoxContainer.new()
	medio.add_theme_constant_override("separation", 6)
	add_child(medio)
	medio.add_child(_columna(IZQUIERDA))
	medio.add_child(retrato)
	medio.add_child(_columna(DERECHA))
	_caja_bolsillos = HBoxContainer.new()
	_caja_bolsillos.add_theme_constant_override("separation", 6)
	_caja_bolsillos.custom_minimum_size.y = LADO
	add_child(_caja_bolsillos)
	_aviso_bolsillos = _letra("", 15, Estilo.TINTA_TENUE)
	_aviso_bolsillos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso_bolsillos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso_bolsillos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_caja_bolsillos.add_child(_aviso_bolsillos)
	for i in 2:
		_caja_bolsillos.add_child(_casilla(i, "POUCH"))
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override("panel", _caja(Color(0.07, 0.065, 0.06), Color(0.32, 0.28, 0.22), 1, 8))
	add_child(marco)
	_ficha = RichTextLabel.new()
	_ficha.bbcode_enabled = true
	_ficha.scroll_active = false
	_ficha.custom_minimum_size = Vector2(0, 142)
	_ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for t in ["normal_font_size", "bold_font_size"]:
		_ficha.add_theme_font_size_override(t, 16)
	_ficha.add_theme_constant_override("line_separation", 0)
	marco.add_child(_ficha)
	barra = Control.new()
	barra.custom_minimum_size = Vector2(0, 12)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.draw.connect(_dibujar_barra)


func _mundo() -> Node: return ventana.get_parent()
func _equipo() -> Node: return _mundo().modulo("equipo") if _mundo().has_method("modulo") else null


func _puesto(lugar: String) -> String:
	return _equipo().puesto(lugar) if _equipo() else ""


func _columna(lugares: Array) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 6)
	for l in lugares:
		c.add_child(_casilla(l[0], l[1]))
	return c


func _letra(texto: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _caja(fondo: Color, borde: Color, grosor: int, margen: int) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fondo
	e.border_color = borde
	e.set_border_width_all(grosor)
	e.set_corner_radius_all(4)
	e.set_content_margin_all(margen)
	return e


func _casilla(clave, titulo: String) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(LADO, LADO)
	p.add_theme_stylebox_override("panel", _caja(Color(0.16, 0.15, 0.14), BORDE, 2, 0))
	var icono := TextureRect.new()
	icono.name = "Icono"
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(icono)
	var l := _letra(titulo, 13, Estilo.TINTA_TENUE)
	l.name = "Titulo"
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	var vida := ColorRect.new()  # lo que le queda antes de romperse
	vida.name = "Vida"
	vida.position = Vector2(5, LADO - 8)
	vida.size = Vector2(LADO - 10, 4)
	vida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(vida)
	var i := _casillas.size()
	_casillas.append(p)
	_claves.append(clave)
	p.gui_input.connect(_al_pulsar.bind(i))
	p.mouse_entered.connect(func():
		p.modulate = Color(1.25, 1.2, 1.05)
		if _tipo(i) != "":
			mirar(_tipo(i)))
	p.mouse_exited.connect(func(): p.modulate = Color.WHITE)
	p.set_drag_forwarding(func(_a): return _arrastrar(_tipo(i), i, p), func(_a, d): return _vale(d, i), func(_a, d): _soltar(d, i))
	return p


## Lo que hay en una casilla (tipo de objeto) o "".
func _tipo(i: int) -> String:
	if _claves[i] is int:
		return _equipo().en_bolsillo(_claves[i]) if _equipo() and _claves[i] < _equipo().cuantos_bolsillos() else ""
	return _puesto(_claves[i])


# ---------------------------------------------------------------- dibujar

func actualizar() -> void:
	if _equipo() == null:
		return
	var huella := hash(Ajustes.personaje)
	if huella != _receta:
		retrato.rehacer(_receta != 0 and _puesto("espalda") != _espalda)
		_receta = huella
		_espalda = _puesto("espalda")
	var bolsillos: int = _equipo().cuantos_bolsillos()
	for i in _casillas.size():
		var p := _casillas[i]
		if _claves[i] is int:
			p.visible = _claves[i] < bolsillos
		var tipo := _tipo(i)
		var icono: TextureRect = p.get_node("Icono")
		var ruta: String = Objetos.OBJETOS.get(tipo, {}).get("icono", "")
		icono.texture = load(ruta) if ruta != "" and ResourceLoader.exists(ruta) else null
		icono.texture_filter = filtro(icono.texture)
		icono.modulate.a = 1.0
		p.get_node("Titulo").visible = icono.texture == null
		if tipo != "":
			var nombre: String = Objetos.OBJETOS[tipo]["nombre"]
			if _claves[i] is int:
				var hay: int = _mundo().mochila.cantidad(nombre)
				icono.modulate.a = 1.0 if hay > 0 else 0.3
				p.tooltip_text = "%s x%d\nDrag food, drink or medicine here\nRight click: back to default" % [nombre, hay]
			else:
				p.tooltip_text = "%s\nClick: %s%s" % [nombre, String(Objetos.OBJETOS[tipo]["verbo"]).to_lower(),
					"\nRight click: patch up" if _equipo().arreglo(tipo) != "" else ""]
		else:
			p.tooltip_text = "Drag something here" if _claves[i] is int else "Nothing extra here. Drag something to wear it."
		var vida: ColorRect = p.get_node("Vida")
		var queda: float = _equipo().estado(tipo) if tipo != "" and not _claves[i] is int else -1.0
		vida.visible = queda >= 0.0
		if vida.visible:
			vida.size.x = (LADO - 10) * maxf(queda, 0.04)
			vida.color = Estilo.PELIGRO.lerp(Estilo.BIEN, queda)
	_aviso_bolsillos.text = "Belt pouches\n%s: use what you need" % Controles.nombre_tecla(Controles.tecla_principal("bolsillo", Ajustes.teclas_propias)) if bolsillos > 0 \
		else "No belt, no pouches.\nA belt keeps medicine within reach."
	_bordes()
	mirar(_mirando)


## Los iconos dibujados a 16 px van nítidos; los del equipo son grandes y van suaves.
static func filtro(textura: Texture2D) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_NEAREST if textura and textura.get_width() <= 64 else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _bordes() -> void:
	for i in _casillas.size():
		var e: StyleBoxFlat = _casillas[i].get_theme_stylebox("panel")
		e.bg_color = Color(0.22, 0.20, 0.18) if _tipo(i) != "" else Color(0.13, 0.12, 0.11)
		e.border_color = ELEGIDO if i == foco else (BORDE if _tipo(i) != "" else Color(0.28, 0.25, 0.2))
		e.set_border_width_all(3 if i == foco else 2)


func _dibujar_barra() -> void:
	var m: Node = ventana.mochila
	var tope: float = m.peso_maximo()
	var peso: float = m.peso_total()
	var despues := tope
	if _mirando != "" and _es_equipo(_mirando) and _puesto(_lugar(_mirando)) != _mirando:
		despues = _equipo().numeros(_equipo().con(_mirando)).carga
	var total := maxf(maxf(tope, despues), 1.0)
	var t := barra.size
	barra.draw_rect(Rect2(Vector2.ZERO, t), Color(0.07, 0.065, 0.06))
	barra.draw_rect(Rect2(0, 0, t.x * tope / total, t.y), Color(0.2, 0.18, 0.16))
	if despues > tope:  # lo que ganarías
		barra.draw_rect(Rect2(t.x * tope / total, 0, t.x * (despues - tope) / total, t.y), Color(0.3, 0.42, 0.22))
	elif despues < tope:  # lo que perderías
		barra.draw_rect(Rect2(t.x * despues / total, 0, t.x * (tope - despues) / total, t.y), Color(0.42, 0.17, 0.13))
	var parte := peso / maxf(minf(tope, despues), 1.0)
	var color := Estilo.BIEN if parte < 0.7 else (Estilo.AVISO if parte < 0.9 else Estilo.PELIGRO)
	barra.draw_rect(Rect2(0, 2, t.x * minf(peso / total, 1.0), t.y - 4), color.darkened(0.15))
	barra.draw_rect(Rect2(Vector2.ZERO, t), BORDE, false, 1.0)


# ---------------------------------------------------------------- la ficha

func _lugar(tipo: String) -> String:
	return Objetos.OBJETOS.get(tipo, {}).get("prenda", [""])[0]


func _es_equipo(tipo: String) -> bool:
	return Objetos.OBJETOS.get(tipo, {}).has("equipo")


func _abriga(tipo: String) -> float:
	return float(Invierno.ABRIGA.get("_".join(Objetos.OBJETOS[tipo]["prenda"]), 0.0))


## La pieza que se está mirando (con el ratón o el teclado). Si no es algo de ponerse, el resumen de lo puesto.
func mirar(tipo: String) -> void:
	_mirando = tipo if _lugar(tipo) != "" else ""
	barra.queue_redraw()
	if _equipo() == null:
		return
	_ficha.text = _resumen() if _mirando == "" else _comparar(_mirando)


func _cambio(titulo: String, antes: float, ahora: float, unidad: String, decimales := 0) -> String:
	var f := "%." + str(decimales) + "f"
	if absf(antes - ahora) < 0.05:
		return "[color=%s]%s[/color] %s%s" % [TENUE, titulo, f % ahora, unidad]
	return "[color=%s]%s[/color] %s → [color=%s]%s%s[/color]" % [TENUE, titulo, f % antes, VERDE if ahora > antes else ROJO, f % ahora, unidad]


func _comparar(tipo: String) -> String:
	var e := _equipo()
	var lugar := _lugar(tipo)
	var ya := _puesto(lugar)
	var llevada := ya == tipo
	var lineas := ["[b]%s[/b]%s" % [Objetos.OBJETOS[tipo]["nombre"], "  [color=%s](wearing)[/color]" % TENUE if llevada
		else ("  [color=%s]instead of %s[/color]" % [TENUE, Objetos.OBJETOS[ya]["nombre"]] if ya != "" else "")]]
	var suyo: Dictionary = e.de(tipo)
	var otro: Dictionary = e.de(ya) if ya != "" else {}
	if lugar in ["espalda", "cintura"]:
		var a: Dictionary = e.numeros(e.conjunto())
		var b: Dictionary = a if llevada else e.numeros(e.con(tipo))
		lineas.append(_cambio("Carry", a.carga, b.carga, " kg") + "    " + _cambio("Slots", a.huecos, b.huecos, ""))
		if lugar == "cintura":
			lineas.append(_cambio("Pouches", a.bolsillos, b.bolsillos, "") + "    " + _cambio("Reload speed", 100.0 / a.recarga, 100.0 / b.recarga, "%"))
			if float(suyo.get("municion", 1.0)) < 1.0:
				lineas.append("[color=%s]Ammo weighs half[/color]" % VERDE)
	if suyo.has("vida"):
		lineas.append("[color=%s]Stops[/color]  %s    %s    %s" % [TENUE,
			_cambio("hits", 100.0 * otro.get("golpe", 0.0), 100.0 * suyo["golpe"], "%"),
			_cambio("bites", 100.0 * otro.get("mordida", 0.0), 100.0 * suyo["mordida"], "%"),
			_cambio("bullets", 100.0 * otro.get("bala", 0.0), 100.0 * suyo["bala"], "%")])
	var calor_antes := float(Invierno.ABRIGA.get("%s_%s" % [lugar, Ajustes.personaje.get(lugar, "")], 0.0))
	var calor := calor_antes if llevada else _abriga(tipo)
	var linea := "[color=%s]Weight[/color] %.1f kg" % [TENUE, float(Objetos.OBJETOS[tipo]["peso"])]
	if calor > 0.0 or calor_antes > 0.0:
		linea += "    " + _cambio("Warmth", calor_antes, calor, "°", 1)
	if suyo.has("vida"):
		linea += "    [color=%s]Condition[/color] %d%%" % [TENUE, roundi(e.estado(tipo) * 100.0)]
	lineas.append(linea)
	if suyo.has("pero"):
		lineas.append("[color=%s]But: %s[/color]" % ["#e2b75c", suyo["pero"]])
	if e.arreglo(tipo) != "":
		var con_que: String = Objetos.OBJETOS[e.arreglo(tipo)]["nombre"]
		lineas.append("[color=%s]%s[/color]" % [TENUE, "Right click / drop key: patch up (1 %s, you have %d)" % [con_que, _mundo().mochila.cantidad(con_que)]
			if llevada else "Wear it to patch it up"])
	if suyo.has("huecos") or suyo.has("mas_huecos") or (otro.has("mas_huecos") and not llevada):
		var fuera: Array = e.sobraria(e.con(tipo))
		if not fuera.is_empty():
			lineas.append("[color=%s]%s: %s[/color]" % [ROJO, "If you take it off, won't fit" if llevada else "Won't fit", e._enumerar(fuera)])
	return "\n".join(lineas)


func _resumen() -> String:
	var e := _equipo()
	var lineas := ["[b]What you have on[/b]"]
	for l in [["sombrero", "Head"], ["pecho", "Chest"]]:
		var tipo := _puesto(l[0])
		var d: Dictionary = e.de(tipo) if tipo != "" else {}
		lineas.append("[color=%s]%s[/color]  %s" % [TENUE, l[1], "stops %d%% of hits, %d%% of bites, %d%% of bullets" % [
			roundi(d["golpe"] * 100), roundi(d["mordida"] * 100), roundi(d["bala"] * 100)] if d.has("vida") else "bare, like the shop shelves"])
	lineas.append("[color=%s]Warmth[/color]  +%.1f°" % [TENUE, Invierno.abrigo_de(Personajes.Receta.para_armar(Ajustes.personaje))])
	if e.empapada:
		lineas.append("[color=#80ccff]Soaked: cloth bags hold less[/color]")
	lineas.append("[color=%s]Click or drag to wear. Click a slot to take it off.[/color]" % TENUE)
	return "\n".join(lineas)


# ---------------------------------------------------------------- ratón y arrastre

func _al_pulsar(evento: InputEvent, i: int) -> void:
	if not evento is InputEventMouseButton:
		return
	if evento.button_index == MOUSE_BUTTON_LEFT and not evento.pressed:
		usar(i)
	elif evento.button_index == MOUSE_BUTTON_RIGHT and evento.pressed:
		alternativa(i)


## Clic (o E): sacarse la pieza, o usar lo del bolsillo.
func usar(i: int) -> void:
	var tipo := _tipo(i)
	if tipo == "":
		ventana.mostrar_nota("Nothing there yet. Wear something from the backpack.")
	elif _claves[i] is int and _mundo().mochila.cantidad(Objetos.OBJETOS[tipo]["nombre"]) <= 0:
		ventana.mostrar_nota("That pouch is empty: you have none left")
	else:
		ventana.objeto_pulsado.emit(Objetos.OBJETOS[tipo]["nombre"])


## Clic derecho (o Q): emparchar la pieza, o vaciar el bolsillo.
func alternativa(i: int) -> void:
	if _claves[i] is int:
		_equipo().poner_en_bolsillo(_claves[i], "")
	elif _tipo(i) != "" and _equipo().arreglo(_tipo(i)) != "":
		_equipo().arreglar(_tipo(i))
	elif _tipo(i) != "":
		ventana.mostrar_nota("Nothing to patch up there")
	actualizar()


func _arrastrar(tipo: String, desde: int, quien: Control) -> Variant:
	if tipo == "":
		return null
	var icono := TextureRect.new()
	var ruta: String = Objetos.OBJETOS[tipo].get("icono", "")
	if ResourceLoader.exists(ruta):
		icono.texture = load(ruta)
	icono.texture_filter = filtro(icono.texture)
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.size = Vector2(48, 48)
	icono.position = Vector2(-24, -24)
	var caja := Control.new()
	caja.add_child(icono)
	quien.set_drag_preview(caja)
	return {"equipo_tipo": tipo, "desde": desde}


func _vale(d: Variant, i: int) -> bool:
	if not d is Dictionary or not d.has("equipo_tipo"):
		return false
	if _claves[i] is int:
		return _equipo().vale_en_bolsillo(d["equipo_tipo"])
	return d["desde"] < 0 and _lugar(d["equipo_tipo"]) == _claves[i]


func _soltar(d: Variant, i: int) -> void:
	if _claves[i] is int:
		_equipo().poner_en_bolsillo(_claves[i], d["equipo_tipo"])
		actualizar()
	else:
		ventana.objeto_pulsado.emit(Objetos.OBJETOS[d["equipo_tipo"]]["nombre"])


## Prepara un hueco de la mochila (lo llama la ventana): se puede arrastrar y, al pasar por encima, se compara.
func preparar(hueco: Control, tipo: String) -> void:
	hueco.set_drag_forwarding(func(_a): return _arrastrar(tipo, -1, hueco), _vale_mochila, _soltar_mochila)
	hueco.mouse_entered.connect(func(): mirar(tipo))


func _vale_mochila(_a: Vector2, d: Variant) -> bool:
	return d is Dictionary and d.get("desde", -1) >= 0


func _soltar_mochila(_a: Vector2, d: Variant) -> void:
	if _claves[d["desde"]] is int:
		alternativa(d["desde"])
	else:
		usar(d["desde"])


# ---------------------------------------------------------------- teclado y mando

func entrar(fila: int) -> void:
	foco = IZQUIERDA.size() + clampi(fila, 0, DERECHA.size() - 1)
	_elegir()


func _elegir() -> void:
	_bordes()
	mirar(_tipo(foco) if foco >= 0 and not _claves[foco] is int else "")
	if foco < 0:
		return
	var tipo := _tipo(foco)
	ventana._poner_seleccion("(empty slot)" if tipo == "" else "%s   —   E: %s   ·   Q: %s" % [Objetos.OBJETOS[tipo]["nombre"],
		String(Objetos.OBJETOS[tipo].get("verbo", "use")).to_lower(), "reset pouch" if _claves[foco] is int else "patch up"])


## Con el cursor en el equipo: mueve, usa o vuelve a la mochila. Devuelve true si se queda con las teclas.
func teclas() -> bool:
	if foco < 0:
		return false
	var n := IZQUIERDA.size()
	var final := n + DERECHA.size()
	var bolsillos: int = _equipo().cuantos_bolsillos()
	var antes := foco
	if Input.is_action_just_pressed("mover_derecha"):
		if foco < n:
			foco = n + mini(foco, DERECHA.size() - 1)
		elif foco >= final and foco + 1 < final + bolsillos:
			foco += 1
		else:
			foco = -1
			_bordes()
			ventana._marcar_seleccion()
			return true
	elif Input.is_action_just_pressed("mover_izquierda"):
		if foco >= final:
			foco = foco - 1 if foco > final else n - 1
		elif foco >= n:
			foco -= n
	elif Input.is_action_just_pressed("mover_abajo"):
		if foco == n - 1 or foco == final - 1:
			foco = final if bolsillos > 0 else foco
		elif foco < final:
			foco += 1
	elif Input.is_action_just_pressed("mover_arriba"):
		if foco >= final:
			foco = final - 1
		elif foco > 0 and foco != n:
			foco -= 1
	if foco != antes:
		_elegir()
	elif Input.is_action_just_pressed("inv_usar"):
		usar(foco)
	elif Input.is_action_just_pressed("inv_tirar"):
		alternativa(foco)
	return true

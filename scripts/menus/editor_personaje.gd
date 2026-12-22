extends Control
## CREAR PERSONAJE con los personajes nuevos. Sale al pulsar "New game", antes de empezar la partida.
## A la izquierda, tu personaje en 3D (respira, mira el puntero); a la derecha, pestañas con las opciones,
## y abajo lo que cada elección te da y te quita. Las opciones están en datos/personajes/catalogo.gd
## (las que todavía no tienen archivo no salen) y las ventajas en datos/personajes/rasgos.gd.
##
## Teclas: Q/E o Tab = pestaña · W/S o flechas = fila · A/D o flechas = cambiar
##         R = al azar · Intro = empezar (o escribir el nombre) · Esc = volver
## Ratón: arrastrar para girar, rueda para acercarse.
## Mando: L1/R1 pestaña, cruceta o stick, ✕ empezar, □ al azar, ○ volver.
##
## Se usa igual que crear_personaje.gd: señales elegido(eleccion) y cancelado. Lo que manda "elegido" es una
## receta en texto (RecetaPersonaje.a_texto), lista para Ajustes.personaje.

signal elegido(eleccion: Dictionary)
signal cancelado

const Estilo := preload("res://scripts/menus/estilo_menu.gd")
const Catalogo := preload("res://datos/personajes/catalogo.gd")
const Receta := preload("res://datos/personajes/receta.gd")
const Rasgos := preload("res://datos/personajes/rasgos.gd")

const VERDE := Color(0.55, 0.78, 0.36)
const ROJO := Color(0.93, 0.42, 0.30)
## Pestaña -> [[clave de la receta, nombre en pantalla]...]
const PESTANAS := [
	["Body", [["nombre", "Name"], ["cuerpo", "Body"], ["piel", "Skin"]]],
	["Face", [["cara", "Face"], ["ojos", "Eyes"], ["forma_ojos", "Eye shape"], ["cejas", "Eyebrows"], ["marca", "Skin"]]],
	["Features", [["nariz", "Nose"], ["orejas", "Ears"], ["boca", "Mouth"], ["menton", "Chin"], ["cachetes", "Cheeks"]]],
	["Hair", [["pelo", "Hair"], ["color_pelo", "Hair color"], ["barba", "Beard"], ["color_barba", "Beard color"]]],
	["Clothes", [["torso", "Top"], ["color_torso", "Top color"], ["estampa", "Print"], ["piernas", "Bottoms"],
		["color_piernas", "Bottoms color"], ["pies", "Shoes"], ["color_pies", "Shoes color"]]],
	["Style", [["dibujo_torso", "Top pattern"], ["color2_torso", "Top 2nd color"], ["dibujo_piernas", "Bottoms pattern"],
		["color2_piernas", "Bottoms 2nd color"], ["tatuaje", "Tattoo"], ["lugar_tatuaje", "Tattoo spot"]]],
	["Extras", [["sombrero", "Hat"], ["color_sombrero", "Hat color"], ["lentes", "Glasses"], ["color_lentes", "Frame color"],
		["espalda", "Back"], ["color_espalda", "Bag color"]]],
]
## Claves que se miran de cerca (la cámara va a la cara)
const DE_CARA := ["cara", "forma_ojos", "marca", "nariz", "orejas", "boca", "menton", "cachetes", "ojos", "cejas", "pelo", "color_pelo", "barba", "color_barba", "sombrero", "color_sombrero", "lentes", "color_lentes"]
## Los números de rasgos.gd en pantalla: nombre, y si subir es bueno
const NUMEROS := {"velocidad": ["Walk", true], "correr": ["Sprint", true], "cansancio": ["Fatigue", false], "recuperacion": ["Recovery", true],
	"dano": ["Damage taken", false], "curacion": ["Healing", true], "hambre": ["Hunger", false], "sed": ["Thirst", false], "frio": ["Cold", false],
	"carga": ["Carry", true], "ruido": ["Noise", false], "visible": ["Visibility", false], "golpe": ["Punch", true], "alcance": ["Reach", true]}

var receta := {}       # en texto (colores "#rrggbb")
var pestana := 0
var fila_activa := 0
var filas_ui := []     # [clave, panel, etiqueta del valor o null, muestras [botón, "#rrggbb"]]
var campo_nombre: LineEdit
var vista: SubViewport
var _cuadro: TextureRect   # donde se ve lo que dibuja la vista
var camara: Camera3D
var giro := 0.0

var _caja_filas: VBoxContainer
var _caja_rasgos: VBoxContainer
var _caja_total: HFlowContainer
var _botones_pestana: Array[Button] = []
var _raiz: Node3D
var _rig := {}
var _cadera_y := 0.0
var _tiempo := 0.0
var _de_cerca := 0.0          # 0 cuerpo entero, 1 cara
var _quiere_cerca := 0.0
var _arrastrando := false
var _mirada := Vector2.ZERO
var _salto := 1.0             # el rebote al cambiar algo (0 empieza, 1 quieto)
var _rehacer := false         # el muñeco se rearma una vez por fotograma como mucho
var _ruleta := 0              # vueltas que le quedan a RANDOM
var _ruleta_t := 0.0
var _guardadas := {}          # mallas y piezas ya usadas: volver a una opción no cuesta nada
var _por_cargar: Array[String] = []
var _stick := Vector2i.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	receta = Receta.con_ropa_que_haya(Receta.de_texto(Receta.desde_vieja(Ajustes.personaje)))
	receta.erase("zombi")
	_pedir_archivos()
	_montar_fondo()
	_montar_escena()
	_montar_panel()
	abrir_pestana(0)
	_armar_muneco()


## Lo que se guarda en Ajustes.personaje.
func para_guardar() -> Dictionary:
	var r: Dictionary = Receta.a_texto(receta)
	r["nombre"] = String(r.get("nombre", "")).strip_edges()
	if r["nombre"] == "":
		r["nombre"] = "Survivor"
	return r


## Guarda en Ajustes, como hace hoy el menú principal al recibir "elegido".
func guardar_en_ajustes() -> void:
	Ajustes.personaje = para_guardar()
	Ajustes.guardar()


# ---------------------------------------------------------------- la pantalla

func _montar_fondo() -> void:
	var fondo := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.30, 0.20, 0.14), Color(0.11, 0.085, 0.075), Color(0.03, 0.028, 0.03)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.27, 0.42)
	g.fill_to = Vector2(0.78, 0.95)
	fondo.texture = g
	fondo.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _montar_panel() -> void:
	var titulo := Estilo.etiqueta("CREATE YOUR SURVIVOR", 34)
	titulo.position = Vector2(40, 22)
	add_child(titulo)
	var pista := Estilo.etiqueta("Drag to rotate  ·  Wheel to zoom", 15, Estilo.COLOR_TEXTO_APAGADO)
	pista.position = Vector2(42, 66)
	add_child(pista)

	var margen := MarginContainer.new()
	add_child(margen)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margen.anchor_left = 1.0
	margen.offset_left = -610
	margen.offset_right = -36
	margen.offset_top = 22
	margen.offset_bottom = -14
	var derecha := VBoxContainer.new()
	derecha.add_theme_constant_override("separation", 8)
	margen.add_child(derecha)

	var arriba := HBoxContainer.new()
	arriba.add_theme_constant_override("separation", 6)
	derecha.add_child(arriba)
	for i in PESTANAS.size():
		var b := Button.new()
		b.text = PESTANAS[i][0]
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 42
		b.add_theme_font_override("font", Estilo.FUENTE_BOTON)
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(abrir_pestana.bind(i))
		arriba.add_child(b)
		_botones_pestana.append(b)

	_caja_filas = VBoxContainer.new()
	_caja_filas.add_theme_constant_override("separation", 4)
	derecha.add_child(_caja_filas)

	var hueco := Control.new()
	hueco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	derecha.add_child(hueco)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Estilo.caja(Estilo.COLOR_PANEL, Estilo.COLOR_BORDE, 1, 14, 8))
	derecha.add_child(panel)
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 6)
	panel.add_child(dentro)
	_caja_rasgos = VBoxContainer.new()
	_caja_rasgos.add_theme_constant_override("separation", 0)
	dentro.add_child(_caja_rasgos)
	_caja_total = HFlowContainer.new()
	_caja_total.add_theme_constant_override("h_separation", 6)
	_caja_total.add_theme_constant_override("v_separation", 4)
	dentro.add_child(_caja_total)

	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 10)
	derecha.add_child(botones)
	var volver := Estilo.boton("Back", 110)
	volver.pressed.connect(func(): cancelado.emit())
	var azar := Estilo.boton("RANDOM!", 240)
	azar.pressed.connect(al_azar)
	azar.alignment = HORIZONTAL_ALIGNMENT_CENTER
	azar.add_theme_font_override("font", Estilo.FUENTE_LOGO)
	azar.add_theme_font_size_override("font_size", 26)
	azar.add_theme_stylebox_override("normal", Estilo.caja(Estilo.COLOR_ACENTO, Color(1.0, 0.72, 0.4), 2, 18, 6))
	azar.add_theme_stylebox_override("hover", Estilo.caja(Color(0.97, 0.45, 0.2), Color.WHITE, 2, 18, 6))
	azar.add_theme_stylebox_override("pressed", Estilo.caja(Color(0.7, 0.24, 0.1), Color.WHITE, 2, 18, 6))
	azar.add_theme_color_override("font_color", Color.WHITE)
	var empezar := Estilo.boton("Start  ▶", 160)
	empezar.pressed.connect(_empezar)
	for b: Button in [volver, azar, empezar]:
		b.focus_mode = Control.FOCUS_NONE   # las teclas las lleva esta pantalla (ver _input)
		b.mouse_entered.disconnect(b.grab_focus)
		b.custom_minimum_size.y = 54
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botones.add_child(b)
	azar.size_flags_stretch_ratio = 1.6
	var ayuda := Estilo.etiqueta("Q/E: tab  ·  W/S: choose  ·  A/D: change  ·  R: random  ·  Enter: start  ·  Esc: back", 13, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	derecha.add_child(ayuda)


func abrir_pestana(i: int) -> void:
	pestana = posmod(i, PESTANAS.size())
	fila_activa = 0
	for k in _botones_pestana.size():
		var b := _botones_pestana[k]
		var esta := k == pestana
		var normal := Estilo.caja(Color(0.32, 0.12, 0.06, 0.95) if esta else Color(0.1, 0.09, 0.085, 0.75),
			Estilo.COLOR_ACENTO if esta else Color(0.3, 0.25, 0.2, 0.8), 2 if esta else 1, 8, 4)
		for estado in ["normal", "pressed", "hover"]:
			b.add_theme_stylebox_override(estado, normal)
		b.add_theme_color_override("font_color", Color.WHITE if esta else Estilo.COLOR_TEXTO_APAGADO)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
	_hacer_filas()
	_quiere_cerca = _cerca_de_la_fila()
	_actualizar()


# ---------------------------------------------------------------- las filas

## ¿Tiene sentido esta fila ahora? (un color de algo que no llevas puesto, no)
func _sirve(clave: String) -> bool:
	match clave:
		"nombre", "piel", "ojos": return true
		"color_pelo": return true   # también tiñe las cejas
		"color_barba": return receta.get("barba", "") != ""
		"estampa": return receta.get("torso", "") in ["remera", "musculosa"] and Catalogo.estampas().size() > 1 and Catalogo.hay("torso", receta["torso"], receta["cuerpo"])
	if clave == "lugar_tatuaje":
		return receta.get("tatuaje", "") != ""
	if clave.begins_with("color2_"):
		return not receta.get("dibujo_" + clave.trim_prefix("color2_"), "") in ["", "liso"]
	if clave.begins_with("color_"):
		var lugar := clave.trim_prefix("color_")
		return receta.get(lugar, "") != "" and Catalogo.hay(lugar, receta[lugar], receta["cuerpo"])
	return Catalogo.ids(clave, receta["cuerpo"]).size() > 1


func _hacer_filas() -> void:
	for h in _caja_filas.get_children():
		_caja_filas.remove_child(h)
		h.queue_free()
	filas_ui.clear()
	campo_nombre = null
	for f in PESTANAS[pestana][1]:
		if _sirve(f[0]):
			_caja_filas.add_child(_crear_fila(f[0], f[1]))
	if filas_ui.is_empty():
		_caja_filas.add_child(Estilo.etiqueta("The closet is empty. For now, dignity is optional.", 17, Estilo.COLOR_TEXTO_APAGADO))
	fila_activa = clampi(fila_activa, 0, maxi(0, filas_ui.size() - 1))


func _crear_fila(clave: String, titulo: String) -> Control:
	var i := filas_ui.size()
	var panel := PanelContainer.new()
	panel.custom_minimum_size.y = 42
	panel.mouse_entered.connect(_marcar.bind(i))
	var caja := HBoxContainer.new()
	caja.add_theme_constant_override("separation", 8)
	panel.add_child(caja)
	var nombre := Estilo.etiqueta(titulo, 18)
	nombre.custom_minimum_size.x = 145
	nombre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(nombre)
	var valor: Label = null
	var muestras := []
	if clave == "nombre":
		campo_nombre = LineEdit.new()
		campo_nombre.text = String(receta.get("nombre", ""))
		campo_nombre.placeholder_text = "Survivor"
		campo_nombre.max_length = 14
		campo_nombre.custom_minimum_size = Vector2(300, 34)
		campo_nombre.focus_mode = Control.FOCUS_CLICK
		campo_nombre.add_theme_font_override("font", Estilo.FUENTE_TEXTO)
		campo_nombre.add_theme_font_size_override("font_size", 20)
		campo_nombre.text_changed.connect(func(t): receta["nombre"] = t)
		campo_nombre.focus_entered.connect(_marcar.bind(i))
		caja.add_child(campo_nombre)
	elif Receta.es_color(clave):
		for c in Catalogo.paleta(clave):
			var m := Button.new()
			m.custom_minimum_size = Vector2(32, 32)
			m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			m.focus_mode = Control.FOCUS_NONE
			m.pressed.connect(func(): _marcar(i); _poner(clave, c))
			m.mouse_entered.connect(_marcar.bind(i))
			caja.add_child(m)
			muestras.append([m, c])
	else:
		caja.add_child(_flecha("◀", _cambiar.bind(i, -1)))
		valor = Estilo.etiqueta("", 19)
		valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		valor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caja.add_child(valor)
		caja.add_child(_flecha("▶", _cambiar.bind(i, 1)))
	filas_ui.append([clave, panel, valor, muestras])
	return panel


func _flecha(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(46, 34)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", Estilo.caja(Color(0.17, 0.14, 0.12), Color(0.4, 0.32, 0.24), 1, 6, 2))
	b.add_theme_stylebox_override("hover", Estilo.caja(Estilo.COLOR_ACENTO, Color.WHITE, 1, 6, 2))
	b.add_theme_stylebox_override("pressed", Estilo.caja(Color(0.6, 0.2, 0.1), Color.WHITE, 1, 6, 2))
	b.pressed.connect(accion)
	return b


func _marcar(i: int) -> void:
	if filas_ui.is_empty():
		return
	fila_activa = posmod(i, filas_ui.size())
	if campo_nombre and campo_nombre.has_focus() and filas_ui[fila_activa][0] != "nombre":
		campo_nombre.release_focus()
	_quiere_cerca = _cerca_de_la_fila()
	_pintar_filas()


func _cerca_de_la_fila() -> float:
	if filas_ui.is_empty():
		return 0.0
	return 1.0 if filas_ui[fila_activa][0] in DE_CARA else 0.0


## Cambia la opción de la fila i (hacia delante o hacia atrás).
func _cambiar(i: int, paso: int) -> void:
	if i >= filas_ui.size():
		return
	_marcar(i)
	var clave: String = filas_ui[i][0]
	if clave == "nombre":
		return
	var lista: Array = Catalogo.paleta(clave) if Receta.es_color(clave) else Catalogo.ids(clave, receta["cuerpo"])
	if not lista.is_empty():
		_poner(clave, lista[posmod(maxi(0, lista.find(receta.get(clave))) + paso, lista.size())])


func _poner(clave: String, valor: String) -> void:
	if receta.get(clave) == valor:
		return
	# si la cara era la de siempre de ese cuerpo, la acompaña al cambiar de cuerpo
	if clave == "cuerpo" and receta["cara"] == Receta.CARA_DE.get(receta["cuerpo"]):
		receta["cara"] = Receta.CARA_DE[valor]
	if clave == "color_pelo" and receta.get("color_barba") == receta.get("color_pelo"):
		receta["color_barba"] = valor
		_pintar("color_barba")
	receta[clave] = valor
	if Receta.es_color(clave):
		_pintar(clave)   # solo cambia el material: no hace falta rearmar
	else:
		_rehacer = true
	_actualizar()


## Vuelve a mirar qué filas hacen falta, los textos y las ventajas.
func _actualizar() -> void:
	var hacen_falta := []
	for f in PESTANAS[pestana][1]:
		if _sirve(f[0]):
			hacen_falta.append(f[0])
	if hacen_falta != filas_ui.map(func(u): return u[0]):
		var clave: String = filas_ui[fila_activa][0] if fila_activa < filas_ui.size() else ""
		_hacer_filas.call_deferred()   # puede venir del botón de una fila que se va a borrar
		(func(): fila_activa = maxi(0, hacen_falta.find(clave)); _pintar_filas()).call_deferred()
	_pintar_filas()
	_pintar_rasgos()


func _pintar_filas() -> void:
	for i in filas_ui.size():
		var ui: Array = filas_ui[i]
		var activa: bool = i == fila_activa
		var estilo := StyleBoxFlat.new()
		estilo.set_corner_radius_all(6)
		estilo.corner_detail = 1
		estilo.content_margin_left = 12
		estilo.content_margin_right = 8
		estilo.bg_color = Color(0.32, 0.12, 0.06, 0.9) if activa else Color(0.05, 0.045, 0.04, 0.6)
		if activa:
			estilo.border_color = Estilo.COLOR_ACENTO
			estilo.border_width_left = 5
		ui[1].add_theme_stylebox_override("panel", estilo)
		if ui[2]:
			ui[2].text = Catalogo.nombre(ui[0], receta.get(ui[0], ""))
		for m in ui[3]:
			var elegida: bool = m[1] == receta.get(ui[0])
			for estado in ["normal", "hover", "pressed"]:
				var s := StyleBoxFlat.new()
				s.bg_color = Color(String(m[1]))
				s.set_corner_radius_all(16)
				s.set_border_width_all(3 if elegida else 1)
				s.border_color = Color.WHITE if elegida else (Color(1, 1, 1, 0.6) if estado == "hover" else Color(0, 0, 0, 0.6))
				m[0].add_theme_stylebox_override(estado, s)


# ---------------------------------------------------------------- ventajas y desventajas

## Solo cuenta lo que de verdad se puede llevar puesto hoy.
func _puesta() -> Dictionary:
	var r := receta.duplicate()
	for lugar in Receta.LUGARES:
		if lugar != "estampa" and (not Catalogo.hay(lugar, r.get(lugar, ""), r["cuerpo"]) or Catalogo.ids(lugar, r["cuerpo"]).size() < 2):
			r[lugar] = "-"
	return r


func _pintar_rasgos() -> void:
	var r := _puesta()
	for caja in [_caja_rasgos, _caja_total]:
		for h in caja.get_children():
			caja.remove_child(h)
			h.queue_free()
	var claves: Array = PESTANAS[pestana][1].map(func(f): return f[0])
	var hay := false
	for x in Rasgos.lista(r):
		if x["lugar"] in claves:
			hay = true
			var e := Estilo.etiqueta(("+  " if x["bueno"] else "–  ") + x["texto"], 16, VERDE if x["bueno"] else ROJO)
			_caja_rasgos.add_child(e)
	if not hay:
		_caja_rasgos.add_child(Estilo.etiqueta("Nothing special here. Pure style.", 16, Estilo.COLOR_TEXTO_APAGADO))
	var n: Dictionary = Rasgos.numeros(r)
	for clave in NUMEROS:
		var p := roundi((n[clave] - 1.0) * 100.0)
		if p == 0:
			continue
		var bueno: bool = (p > 0) == NUMEROS[clave][1]
		var ficha := PanelContainer.new()
		var color := VERDE if bueno else ROJO
		ficha.add_theme_stylebox_override("panel", Estilo.caja(Color(color, 0.14), Color(color, 0.55), 1, 7, 1))
		ficha.add_child(Estilo.etiqueta("%s %+d%%" % [NUMEROS[clave][0], p], 13, color.lightened(0.25)))
		_caja_total.add_child(ficha)


# ---------------------------------------------------------------- al azar

## La ruleta: pasan varios de golpe mientras gira, y se queda con el último.
func al_azar() -> void:
	_ruleta = 5
	_ruleta_t = 0.0
	if campo_nombre and campo_nombre.has_focus():
		campo_nombre.release_focus()


func _tirar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var nombre: String = receta.get("nombre", "")
	var r: Dictionary = Receta.azar(rng)
	r["nombre"] = nombre
	for lugar in Receta.LUGARES:   # lo que todavía no tiene archivo se cambia por algo que sí
		if not Catalogo.hay(lugar, r[lugar], r["cuerpo"]):
			var ids: Array = Catalogo.ids(lugar, r["cuerpo"])
			if not ids.is_empty():
				r[lugar] = ids[rng.randi() % ids.size()]
	receta = r
	_rehacer = true


# ---------------------------------------------------------------- el muñeco

func _montar_escena() -> void:
	# (un cuadro con la foto y no un SubViewportContainer: ese dibuja a 1280x720 aunque la
	# ventana sea más grande, y el muñeco salía pixelado)
	var contenedor := TextureRect.new()
	contenedor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	contenedor.stretch_mode = TextureRect.STRETCH_SCALE
	contenedor.mouse_filter = Control.MOUSE_FILTER_STOP
	contenedor.gui_input.connect(_al_tocar_muneco)
	add_child(contenedor)
	contenedor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	contenedor.offset_right = -620
	vista = SubViewport.new()
	vista.own_world_3d = true
	vista.transparent_bg = true
	vista.msaa_3d = Viewport.MSAA_4X
	add_child(vista)
	contenedor.texture = vista.get_texture()
	_cuadro = contenedor
	var medir := func() -> void:
		var escala := get_viewport().get_screen_transform().get_scale()
		vista.size = Vector2i((contenedor.size * escala).round()).clamp(Vector2i(64, 64), Vector2i(2400, 2400))
	contenedor.resized.connect(medir)
	get_tree().root.size_changed.connect(medir)
	medir.call_deferred()
	camara = Camera3D.new()
	camara.fov = 26.0
	vista.add_child(camara)
	# principal cálida de costado, relleno frío, y una naranja por detrás que recorta la silueta
	_luz(Vector3(-0.62, 0.75, 0), Color(1.0, 0.93, 0.82), 1.25, true)
	_luz(Vector3(-0.2, -1.0, 0), Color(0.62, 0.74, 1.0), 0.38)
	_luz(Vector3(-0.45, PI - 0.7, 0), Color(1.0, 0.55, 0.28), 1.5)
	_luz(Vector3(-0.5, PI + 0.8, 0), Color(0.55, 0.7, 1.0), 0.7)
	var entorno := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.66, 0.62)
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.6
	entorno.environment = e
	vista.add_child(entorno)
	var suelo := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.72
	disco.bottom_radius = 0.78
	disco.height = 0.07
	disco.radial_segments = 72
	suelo.mesh = disco
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.17, 0.13, 0.11)
	mat.roughness = 0.75
	suelo.material_override = mat
	suelo.position.y = -0.035
	vista.add_child(suelo)


func _luz(mira: Vector3, color: Color, fuerza: float, sombra := false) -> void:
	var l := DirectionalLight3D.new()
	l.rotation = mira
	l.light_color = color
	l.light_energy = fuerza
	l.shadow_enabled = sombra
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	l.directional_shadow_max_distance = 9.0
	vista.add_child(l)


func _armar_muneco() -> void:
	_rehacer = false
	var vieja := _raiz
	_raiz = Node3D.new()
	vista.add_child(_raiz)
	_rig = PersonajeDetalle.construir(_raiz, Receta.para_armar(receta), 1)
	_cadera_y = _rig["cadera"].position.y
	for m in _mallas():
		_guardadas[m.mesh] = true   # sin esto se soltaría la malla acomodada y habría que rehacerla
	_animar(0.0)
	if vieja:
		vieja.queue_free()
		vieja.visible = false
		_salto = 0.0


func _mallas() -> Array[Node]:
	return (_rig["personaje"] as PersonajeDetalle).esqueleto.find_children("*", "MeshInstance3D", false, false)


## Cambia un color en los materiales del muñeco que ya está armado.
func _pintar(clave: String) -> void:
	if _rehacer or _rig.is_empty():
		return
	var p: PersonajeDetalle = _rig["personaje"]
	var c := Color(String(receta[clave]))
	var de_piel := []
	match clave:
		"piel":
			de_piel = [p.esqueleto.get_node("Cuerpo").material_override, p.esqueleto.get_node("Cabeza").get_surface_override_material(0),
				p.brazo_izq.malla.get_surface_override_material(0), p.brazo_der.malla.get_surface_override_material(0)]
			var a := c.srgb_to_linear()
			var b := PersonajeDetalle.PIEL_BASE.srgb_to_linear()
			for m: ShaderMaterial in de_piel:
				m.set_shader_parameter("tinte", Vector3(a.r / b.r, a.g / b.g, a.b / b.b))
		"ojos":
			p.esqueleto.get_node("Cabeza").get_surface_override_material(1).set_shader_parameter("iris", c)
		"color_pelo":
			_pintar_nodo("Pelo", "color", c)
			_pintar_nodo("Cejas", "color", c)
		"color_barba":
			_pintar_nodo("Barba", "color", c)
		_ when clave.begins_with("color2_"):
			_pintar_nodo(clave.trim_prefix("color2_").capitalize(), "color2", c)
		_:
			_pintar_nodo(clave.trim_prefix("color_").capitalize(), "color1", c)


func _pintar_nodo(nombre: String, uniforme: String, c: Color) -> void:
	var m: MeshInstance3D = _rig["personaje"].esqueleto.get_node_or_null(nombre)
	if m == null:
		return
	for i in m.mesh.get_surface_count():
		var mat := m.get_surface_override_material(i)
		if mat is ShaderMaterial:
			mat.set_shader_parameter(uniforme, c)


## Pide en otro hilo todos los archivos que se pueden elegir, para que cambiar de opción no espere al disco.
func _pedir_archivos() -> void:
	for id in Catalogo.ids("cuerpo"):
		_por_cargar.append(Catalogo.CUERPOS + id + ".res")
	for carpeta in [Catalogo.PIEZAS, Catalogo.TEXTURAS]:
		for a in ResourceLoader.list_directory(carpeta):
			if a.get_extension() in ["res", "webp"]:
				_por_cargar.append(carpeta + a)
	for ruta in _por_cargar:
		ResourceLoader.load_threaded_request(ruta)


func _recoger_archivos() -> void:
	for i in range(_por_cargar.size() - 1, -1, -1):
		var estado := ResourceLoader.load_threaded_get_status(_por_cargar[i])
		if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if estado == ResourceLoader.THREAD_LOAD_LOADED:
			_guardadas[_por_cargar[i]] = ResourceLoader.load_threaded_get(_por_cargar[i])
		_por_cargar.remove_at(i)


func _exit_tree() -> void:
	for ruta in _por_cargar:   # lo pedido hay que recogerlo, si no queda colgado
		ResourceLoader.load_threaded_get(ruta)
	_por_cargar.clear()


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if not _por_cargar.is_empty():
		_recoger_archivos()
	if _ruleta > 0:
		_ruleta_t -= delta
		if _ruleta_t <= 0.0:
			_ruleta -= 1
			_ruleta_t = 0.09 + 0.05 * (5 - _ruleta)
			_tirar()
			if _ruleta == 0:
				if campo_nombre:
					campo_nombre.text = receta["nombre"]
				_actualizar()
		giro += delta * 14.0
		_quiere_cerca = 0.0
	if _rehacer:
		_armar_muneco()
	_tiempo += delta
	_animar(delta)
	_mover_camara(delta)


## Reposo: respira, se balancea un poco y mira el puntero (o a cualquier lado, si está lejos).
func _animar(delta: float) -> void:
	if not _arrastrando and _ruleta == 0:
		giro = lerp_angle(giro, 0.28 if _de_cerca > 0.5 else 0.35, 1.0 - exp(-delta * 1.2))   # vuelve despacio a mirarte
	_raiz.rotation.y = PI + giro
	var respira := sin(_tiempo * 1.7)
	var balanceo := sin(_tiempo * 0.55)
	_rig["cadera"].position = Vector3(balanceo * 0.012, _cadera_y - 0.004 + respira * 0.002, 0)
	_rig["cadera"].rotation.z = balanceo * 0.015
	_rig["tronco"].rotation = Vector3(0.015 - respira * 0.008, balanceo * 0.03, -balanceo * 0.02)
	_rig["pecho"].rotation = Vector3(-0.012 + respira * 0.018, 0, -balanceo * 0.01)
	_rig["hombro_izq"].rotation = Vector3(-0.05 + respira * 0.02, 0, -0.10 - respira * 0.012)
	_rig["hombro_der"].rotation = Vector3(-0.05 + respira * 0.02, 0, 0.10 + respira * 0.012)
	_rig["codo_izq"].rotation.x = 0.16 + balanceo * 0.03
	_rig["codo_der"].rotation.x = 0.16 - balanceo * 0.03
	# las piernas compensan la cadera para que los pies no patinen
	for lado in ["muslo_izq", "muslo_der"]:
		_rig[lado].rotation.z = -balanceo * 0.029
	var raton := _cuadro.get_local_mouse_position() / _cuadro.size.max(Vector2.ONE) - Vector2(0.5, 0.35)
	var quiere := Vector2(clampf(raton.x, -0.6, 0.9), clampf(raton.y, -0.5, 0.6))
	quiere += Vector2(sin(_tiempo * 0.37) * 0.15, sin(_tiempo * 0.61) * 0.05)
	_mirada = _mirada.lerp(quiere, 1.0 - exp(-delta * 4.0))
	var girado := wrapf(giro, -PI, PI)
	var frente := clampf(1.5 - absf(girado), 0.0, 1.0)   # de espaldas no te busca
	_rig["cabeza"].rotation = Vector3(-_mirada.y * 0.35 * frente - 0.02, (clampf(_mirada.x * 0.42 - girado * 0.9, -0.75, 0.75)) * frente, balanceo * 0.02)
	# el rebote al cambiar algo
	_salto = minf(1.0, _salto + delta * 2.6)
	var r := sin(_salto * 13.0) * pow(1.0 - _salto, 2.0) * 0.045
	_raiz.scale = Vector3(1.0 - r * 0.6, 1.0 + r, 1.0 - r * 0.6)


func _mover_camara(delta: float) -> void:
	_de_cerca = lerpf(_de_cerca, _quiere_cerca, 1.0 - exp(-delta * 6.0))
	var c: CuerpoPersonaje = _rig["personaje"].cuerpo
	var cara: float = c.art["Cabeza"].y + 0.105
	var t := smoothstep(0.0, 1.0, _de_cerca)
	var mira := Vector3(0, lerpf(0.86, cara, t), 0)
	var lejos := lerpf(5.0, 1.45, t)
	camara.look_at_from_position(mira + Vector3(0, lerpf(0.22, 0.03, t), lejos), mira)


func _al_tocar_muneco(evento: InputEvent) -> void:
	if evento is InputEventMouseButton:
		if evento.button_index == MOUSE_BUTTON_LEFT:
			_arrastrando = evento.pressed
			if campo_nombre:
				campo_nombre.release_focus()
		elif evento.pressed and evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			_quiere_cerca = minf(1.0, _quiere_cerca + 0.2)
		elif evento.pressed and evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_quiere_cerca = maxf(0.0, _quiere_cerca - 0.2)
	elif evento is InputEventMouseMotion and _arrastrando:
		giro += evento.relative.x * 0.01


func _empezar() -> void:
	_ruleta = 0
	elegido.emit(para_guardar())


# ---------------------------------------------------------------- teclado y mando

func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	# Escribiendo el nombre: solo Intro, Esc, Tab y la flecha abajo salen del campo
	if campo_nombre and campo_nombre.has_focus():
		if evento is InputEventKey and evento.pressed and evento.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_DOWN, KEY_TAB]:
			campo_nombre.release_focus()
			_marcar(1)
			get_viewport().set_input_as_handled()
		return
	var usada := true
	if evento is InputEventKey and evento.pressed:
		match evento.physical_keycode:
			KEY_Q: abrir_pestana(pestana - 1)
			KEY_E: abrir_pestana(pestana + 1)
			KEY_TAB: abrir_pestana(pestana + (-1 if evento.shift_pressed else 1))
			KEY_W, KEY_UP: _marcar(fila_activa - 1)
			KEY_S, KEY_DOWN: _marcar(fila_activa + 1)
			KEY_A, KEY_LEFT: _cambiar(fila_activa, -1)
			KEY_D, KEY_RIGHT: _cambiar(fila_activa, 1)
			KEY_R:
				if not evento.echo:
					al_azar()
			KEY_ENTER, KEY_KP_ENTER:
				if not evento.echo:
					if campo_nombre and filas_ui[fila_activa][0] == "nombre":
						campo_nombre.grab_focus()
						campo_nombre.select_all()
					else:
						_empezar()
			KEY_ESCAPE: cancelado.emit()
			_: usada = false
	elif evento is InputEventJoypadButton and evento.pressed:
		match evento.button_index:
			JOY_BUTTON_LEFT_SHOULDER: abrir_pestana(pestana - 1)
			JOY_BUTTON_RIGHT_SHOULDER: abrir_pestana(pestana + 1)
			JOY_BUTTON_DPAD_UP: _marcar(fila_activa - 1)
			JOY_BUTTON_DPAD_DOWN: _marcar(fila_activa + 1)
			JOY_BUTTON_DPAD_LEFT: _cambiar(fila_activa, -1)
			JOY_BUTTON_DPAD_RIGHT: _cambiar(fila_activa, 1)
			JOY_BUTTON_A: _empezar()
			JOY_BUTTON_X: al_azar()
			JOY_BUTTON_B: cancelado.emit()
			_: usada = false
	elif evento is InputEventJoypadMotion and evento.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var v := 0 if absf(evento.axis_value) < 0.6 else int(signf(evento.axis_value))
		var antes: int = _stick.x if evento.axis == JOY_AXIS_LEFT_X else _stick.y
		if v != 0 and v != antes:
			if evento.axis == JOY_AXIS_LEFT_X:
				_cambiar(fila_activa, v)
			else:
				_marcar(fila_activa + v)
		if evento.axis == JOY_AXIS_LEFT_X:
			_stick.x = v
		else:
			_stick.y = v
	else:
		usada = false
	if usada:
		get_viewport().set_input_as_handled()

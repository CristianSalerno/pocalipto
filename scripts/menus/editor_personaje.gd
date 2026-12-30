extends Control
## CREAR PERSONAJE con los personajes nuevos. Sale al pulsar "New game", antes de empezar la partida.
## A la izquierda, tu personaje en 3D; a la derecha, pestañas con filas. La fila elegida se abre y muestra una fotito
## de cada opción puesta en TU personaje, y la cámara se acerca a lo que estás cambiando (encuadre_personaje.gd).
## Las opciones están en datos/personajes/catalogo.gd (las que no tienen archivo no salen) y las ventajas en rasgos.gd.
##
## Teclas: Q/E o Tab = pestaña · W/S o flechas = fila · A/D o flechas = cambiar · R = todo al azar · T = esta pestaña al azar
##         K = candado (el azar no lo toca) · Z = deshacer · F = cuerpo entero · P = pose · L = luz · I = infectado
##         N = escribir el nombre · 1-5 = personajes guardados · Intro = empezar · Esc = volver
## Ratón: arrastrar para girar, rueda para acercarse.
## Mando: L1/R1 pestaña, cruceta o stick, stick derecho gira, ✕ empezar, □ al azar, △ pose, ○ volver.
##
## Se usa igual que crear_personaje.gd: señales elegido(eleccion) y cancelado. Lo que manda "elegido" es una
## receta en texto (RecetaPersonaje.a_texto), lista para Ajustes.personaje.

signal elegido(eleccion: Dictionary)
signal cancelado

const Estilo := preload("res://scripts/menus/estilo_menu.gd")
const Catalogo := preload("res://datos/personajes/catalogo.gd")
const Receta := preload("res://datos/personajes/receta.gd")
const Rasgos := preload("res://datos/personajes/rasgos.gd")
const Encuadre := preload("res://scripts/menus/encuadre_personaje.gd")
const Fotos := preload("res://scripts/menus/fotos_personaje.gd")
const Icono := preload("res://scripts/menus/iconos_editor.gd")
const Apodos := preload("res://datos/personajes/apodos.gd")
const Nombres := preload("res://datos/personajes/nombres.gd")
const Zombificar := preload("res://scripts/3d/personajes/zombificar.gd")
const CLIC := preload("res://assets/audio/sfx/luz_clic.wav")

const VERDE := Color(0.55, 0.78, 0.36)
const ROJO := Color(0.93, 0.42, 0.30)
## Pestaña -> [[clave de la receta, nombre en pantalla]...]
const PESTANAS := [
	["Body", [["cuerpo", "Body"], ["piel", "Skin tone"]]],
	["Face", [["cara", "Face"], ["ojos", "Eye color"], ["forma_ojos", "Eye shape"], ["cejas", "Eyebrows"], ["marca", "Skin"]]],
	["Features", [["nariz", "Nose"], ["orejas", "Ears"], ["boca", "Mouth"], ["menton", "Chin"], ["cachetes", "Cheeks"]]],
	["Hair", [["pelo", "Hair"], ["color_pelo", "Hair color"], ["barba", "Beard"], ["color_barba", "Beard color"]]],
	["Clothes", [["torso", "Top"], ["color_torso", "Top color"], ["estampa", "Print"], ["piernas", "Bottoms"],
		["color_piernas", "Bottoms color"], ["pies", "Shoes"], ["color_pies", "Shoes color"]]],
	["Style", [["tatuaje", "Tattoo"], ["lugar_tatuaje", "Tattoo spot"], ["dibujo_torso", "Top pattern"], ["color2_torso", "Top 2nd color"],
		["dibujo_piernas", "Bottoms pattern"], ["color2_piernas", "Bottoms 2nd color"]]],
	["Extras", [["sombrero", "Hat"], ["color_sombrero", "Hat color"], ["lentes", "Glasses"], ["color_lentes", "Frame color"],
		["espalda", "Back"], ["color_espalda", "Bag color"]]],
	["Winter", [["cuello", "Neck"], ["color_cuello", "Scarf color"], ["manos", "Hands"], ["color_manos", "Glove color"], ["color2_sombrero", "Hat fur"]]],
]
## Los números de rasgos.gd en pantalla: nombre, y si subir es bueno
const NUMEROS := {"velocidad": ["Walk", true], "correr": ["Sprint", true], "cansancio": ["Fatigue", false], "recuperacion": ["Recovery", true],
	"dano": ["Damage taken", false], "curacion": ["Healing", true], "hambre": ["Hunger", false], "sed": ["Thirst", false], "frio": ["Cold", false],
	"carga": ["Carry", true], "ruido": ["Noise", false], "visible": ["Visibility", false], "golpe": ["Punch", true], "alcance": ["Reach", true]}
## Poses: cuánto se suma a cada articulación (x adelante, z hacia afuera; el lado izquierdo va al revés en y/z)
const POSES := [
	["Chill", {}],
	["Hello", {"hombro_der": Vector3(0.15, 0, 2.35), "codo_der": Vector3(0.35, 0, 0.35), "cabeza": Vector3(0, 0, -0.10)}],
	["Flex", {"hombro_der": Vector3(0.1, 0, 1.35), "codo_der": Vector3(0.0, 0, 1.75), "hombro_izq": Vector3(0.1, 0, -1.35), "codo_izq": Vector3(0.0, 0, -1.75), "pecho": Vector3(-0.10, 0, 0)}],
	["Panic", {"hombro_der": Vector3(2.55, 0, 0.25), "codo_der": Vector3(0.75, 0, 0), "hombro_izq": Vector3(2.55, 0, -0.25), "codo_izq": Vector3(0.75, 0, 0), "tronco": Vector3(-0.08, 0, 0)}],
	["Monday", {"tronco": Vector3(-0.20, 0, 0), "pecho": Vector3(-0.22, 0, 0), "cabeza": Vector3(-0.40, 0, 0.06), "hombro_der": Vector3(0.36, 0, -0.06), "hombro_izq": Vector3(0.36, 0, 0.06)}],
]
const POSE_INFECTADO := {"hombro_der": Vector3(1.35, 0, -0.05), "codo_der": Vector3(0.35, 0, 0), "hombro_izq": Vector3(1.05, 0, 0.05), "codo_izq": Vector3(0.65, 0, 0),
	"tronco": Vector3(-0.12, 0, 0), "cabeza": Vector3(0.05, 0, 0.32)}
const LUCES := ["Shelter", "Night", "Flashlight"]
const GUARDADOS := "user://personajes_guardados.json"
const HUECOS := 5
const ANCHO_PANEL := 596.0

var receta := {}       # en texto (colores "#rrggbb")
var pestana := 0
var fila_activa := 0
var filas_ui := []     # [{clave, panel, valor, muestras [[botón, "#rrggbb"]], casillas [{boton, valor, foto, id}]}]
var campo_nombre: LineEdit
const ANCHO_NOMBRE := 500.0  # lo que cabe entre el borde y el dado
var vista: SubViewport
var _cuadro: TextureRect   # donde se ve lo que dibuja la vista
var camara: Camera3D
var giro := 0.35

var _caja_filas: VBoxContainer
var _desplaza: ScrollContainer
var _caja_rasgos: VBoxContainer
var _caja_total: HFlowContainer
var _botones_pestana: Array[Button] = []
var _iconos_pestana := []
var _apodo: Label
var _aviso: Label
var _barra := {}              # botones de abajo a la izquierda
var _botones_hueco: Array[Button] = []
var _guardados := []          # recetas guardadas (o null)
var _fondo: GradientTexture2D
var _fotos: Fotos
var _clic: AudioStreamPlayer
var _raiz: Node3D
var _rig := {}
var _cadera_y := 0.0
var _tiempo := 0.0
var _arrastrando := false
var _mirada := Vector2.ZERO
var _rehacer := false         # el muñeco se rearma una vez por fotograma como mucho
var _rehacer_filas := false
var _ruleta := 0              # vueltas que le quedan a RANDOM
var _ruleta_t := 0.0
var _solo_pestana := false    # la ruleta solo toca lo de esta pestaña
var _guardadas := {}          # mallas y piezas ya usadas: volver a una opción no cuesta nada
var _por_cargar: Array[String] = []
var _stick := Vector2i.ZERO
var _candados := {}           # clave -> true: el azar no la toca
var _historia := []           # para deshacer
var _antes_numeros := {}
# la cámara
var _foco := "cuerpo"         # la clave que se está mirando
var _entero := true           # F: cuerpo entero aunque la fila sea otra
var _acercar := 1.0           # rueda
var _subir := 0.0             # arrastrar hacia arriba o abajo
var _giro_a_mano := false
var _cam_mira := Vector3(0, 0.87, 0)
var _cam_alto := 2.8
# pose, luz e infectado
var _pose := 0
var _sumas := {}
var _luz_modo := 0
var _infectado := false
var _luces := []              # [luz, fuerza de siempre, color de siempre]
var _entorno: Environment
var _linterna: SpotLight3D
var _pared: StandardMaterial3D
var _numeros_pared := []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	receta = Receta.con_ropa_que_haya(Receta.de_texto(Receta.desde_vieja(Ajustes.personaje)))
	receta.erase("zombi")
	_fotos = Fotos.new()
	_fotos.lista.connect(_llego_foto)
	add_child(_fotos)
	_clic = AudioStreamPlayer.new()
	_clic.stream = CLIC
	_clic.volume_db = -22.0
	add_child(_clic)
	_pedir_archivos()
	_montar_fondo()
	_montar_escena()
	_montar_izquierda()
	_montar_panel()
	_leer_guardados()
	abrir_pestana(0)
	_armar_muneco()
	_poner_luz(0)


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
	_fondo = GradientTexture2D.new()
	_fondo.gradient = Gradient.new()
	_fondo.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_fondo.fill = GradientTexture2D.FILL_RADIAL
	_fondo.fill_from = Vector2(0.27, 0.42)
	_fondo.fill_to = Vector2(0.78, 0.95)
	fondo.texture = _fondo
	fondo.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _poner_nombre(n: String) -> void:
	campo_nombre.text = n
	_ajustar_nombre()


## La letra se achica lo justo para que se lea el nombre entero (los largos se cortaban por la derecha).
func _ajustar_nombre() -> void:
	var tam := 34
	while tam > 18 and Estilo.FUENTE_LOGO.get_string_size(campo_nombre.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ANCHO_NOMBRE:
		tam -= 1
	campo_nombre.add_theme_font_size_override("font_size", tam)
	# El ancho sigue al tamaño de letra elegido.
	var texto := campo_nombre.text if campo_nombre.text != "" else campo_nombre.placeholder_text
	campo_nombre.custom_minimum_size.x = maxf(90.0,
			Estilo.FUENTE_LOGO.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 34.0)
	var cursor := campo_nombre.caret_column
	campo_nombre.caret_column = 0                      # vuelve a enseñar el principio
	campo_nombre.caret_column = cursor


## Encima del personaje: su nombre, el apodo, los guardados y la barra de abajo.
func _montar_izquierda() -> void:
	var arriba := HBoxContainer.new()
	arriba.position = Vector2(30, 34)
	arriba.add_theme_constant_override("separation", 8)
	add_child(arriba)
	campo_nombre = LineEdit.new()
	campo_nombre.placeholder_text = "Your name"
	campo_nombre.max_length = Nombres.LARGO_MAX
	campo_nombre.custom_minimum_size = Vector2(90, 54)
	campo_nombre.focus_mode = Control.FOCUS_CLICK
	campo_nombre.add_theme_font_override("font", Estilo.FUENTE_LOGO)
	campo_nombre.add_theme_color_override("font_color", Color.WHITE)
	var quieto := Estilo.caja(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0), 0, 8, 0)
	var escribiendo := Estilo.caja(Color(0, 0, 0, 0.45), Estilo.COLOR_ACENTO, 2, 8, 0)
	campo_nombre.add_theme_stylebox_override("normal", quieto)
	campo_nombre.add_theme_stylebox_override("focus", escribiendo)
	campo_nombre.text_changed.connect(func(t: String) -> void:
		receta["nombre"] = t
		_ajustar_nombre())
	campo_nombre.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	campo_nombre.add_theme_constant_override("outline_size", 8)
	arriba.add_child(campo_nombre)
	_poner_nombre(String(receta.get("nombre", "")))
	var dado := _boton_icono("dado", 40, "Random name")
	dado.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dado.pressed.connect(_nombre_al_azar)
	arriba.add_child(dado)
	_apodo = Estilo.etiqueta("", 17, Color(1.0, 0.66, 0.36))
	_apodo.position = Vector2(39, 86)
	_apodo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_apodo.add_theme_constant_override("outline_size", 6)
	add_child(_apodo)

	var huecos := VBoxContainer.new()
	huecos.position = Vector2(30, 140)
	huecos.add_theme_constant_override("separation", 7)
	add_child(huecos)
	huecos.add_child(Estilo.etiqueta("SAVED", 13, Estilo.COLOR_TEXTO_APAGADO))
	for i in HUECOS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(66, 66)
		b.focus_mode = Control.FOCUS_NONE
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.clip_contents = true
		b.gui_input.connect(_al_tocar_hueco.bind(i))
		b.mouse_entered.connect(func() -> void: _avisar("Click: load  ·  Right click: replace" if _guardados[i] else "Click: save this survivor here"))
		b.mouse_exited.connect(_avisar.bind(""))
		var numero := Estilo.etiqueta(str(i + 1), 13, Color(1, 1, 1, 0.7))
		numero.position = Vector2(5, 1)
		b.add_child(numero)
		huecos.add_child(b)
		_botones_hueco.append(b)

	var abajo := HBoxContainer.new()
	add_child(abajo)
	abajo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	abajo.offset_left = 30
	abajo.offset_top = -58
	abajo.offset_bottom = -18
	abajo.add_theme_constant_override("separation", 7)
	for x in [["pose", _cambiar_pose], ["luz", _cambiar_luz], ["infectado", _cambiar_infectado], ["entero", _cambiar_entero], ["deshacer", deshacer]]:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(98, 40)
		b.add_theme_font_override("font", Estilo.FUENTE_BOTON)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(x[1])
		abajo.add_child(b)
		_barra[x[0]] = b
	_aviso = Estilo.etiqueta("", 15, Estilo.COLOR_TEXTO)
	add_child(_aviso)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_aviso.offset_left = 34
	_aviso.offset_top = -86
	_aviso.offset_bottom = -62
	_avisar("")
	_pintar_barra()


func _montar_panel() -> void:
	var lamina := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.045, 0.04, 0.038, 0.80)
	estilo.border_color = Color(Estilo.COLOR_BORDE, 0.7)
	estilo.border_width_left = 2
	estilo.content_margin_left = 18
	estilo.content_margin_right = 22
	estilo.content_margin_top = 14
	estilo.content_margin_bottom = 10
	lamina.add_theme_stylebox_override("panel", estilo)
	add_child(lamina)
	lamina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lamina.anchor_left = 1.0
	lamina.offset_left = -ANCHO_PANEL
	var derecha := VBoxContainer.new()
	derecha.add_theme_constant_override("separation", 8)
	lamina.add_child(derecha)

	var arriba := HBoxContainer.new()
	arriba.add_theme_constant_override("separation", 4)
	derecha.add_child(arriba)
	for i in PESTANAS.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 56)
		b.pressed.connect(func() -> void: _sonar(1.0); abrir_pestana(i))
		var dentro := VBoxContainer.new()
		dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dentro.alignment = BoxContainer.ALIGNMENT_CENTER
		dentro.add_theme_constant_override("separation", 2)
		b.add_child(dentro)
		dentro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var ico := Icono.new(PESTANAS[i][0], 22.0)
		dentro.add_child(ico)
		var texto := Estilo.etiqueta(PESTANAS[i][0], 13)
		texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dentro.add_child(texto)
		arriba.add_child(b)
		_botones_pestana.append(b)
		_iconos_pestana.append([ico, texto])

	_desplaza = ScrollContainer.new()
	_desplaza.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_desplaza.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	derecha.add_child(_desplaza)
	_caja_filas = VBoxContainer.new()
	_caja_filas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caja_filas.add_theme_constant_override("separation", 4)
	_desplaza.add_child(_caja_filas)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Estilo.caja(Color(0.09, 0.08, 0.075, 0.95), Color(Estilo.COLOR_BORDE, 0.6), 1, 12, 7))
	derecha.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 5)
	panel.add_child(caja)
	_caja_rasgos = VBoxContainer.new()
	_caja_rasgos.add_theme_constant_override("separation", -2)
	caja.add_child(_caja_rasgos)
	_caja_total = HFlowContainer.new()
	_caja_total.add_theme_constant_override("h_separation", 5)
	_caja_total.add_theme_constant_override("v_separation", 4)
	caja.add_child(_caja_total)

	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 8)
	derecha.add_child(botones)
	var volver := Estilo.boton("Back", 84)
	volver.pressed.connect(func() -> void: cancelado.emit())
	var esta := Estilo.boton("This tab", 112)
	esta.pressed.connect(al_azar.bind(true))
	var azar := Estilo.boton("RANDOM!", 190)
	azar.pressed.connect(al_azar)
	azar.add_theme_font_override("font", Estilo.FUENTE_LOGO)
	_colorear(azar, Estilo.COLOR_ACENTO, Color(1.0, 0.72, 0.4))
	var empezar := Estilo.boton("START", 130)
	empezar.pressed.connect(_empezar)
	empezar.add_theme_font_override("font", Estilo.FUENTE_LOGO)
	_colorear(empezar, Color(0.27, 0.45, 0.16), Color(0.7, 0.9, 0.45))
	for b: Button in [volver, esta, azar, empezar]:
		b.focus_mode = Control.FOCUS_NONE   # las teclas las lleva esta pantalla (ver _input)
		b.mouse_entered.disconnect(b.grab_focus)
		b.custom_minimum_size.y = 50
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botones.add_child(b)
	for b: Button in [volver, esta]:
		b.add_theme_font_size_override("font_size", 17)
	azar.size_flags_stretch_ratio = 1.5
	var ayuda := Estilo.etiqueta("Q/E tab  ·  W/S row  ·  A/D change  ·  R random  ·  T this tab  ·  K lock  ·  Enter start", 12, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	derecha.add_child(ayuda)


func _colorear(b: Button, fondo: Color, borde: Color) -> void:
	b.add_theme_font_size_override("font_size", 23)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", Estilo.caja(fondo, borde, 2, 10, 4))
	b.add_theme_stylebox_override("hover", Estilo.caja(fondo.lightened(0.18), Color.WHITE, 2, 10, 4))
	b.add_theme_stylebox_override("pressed", Estilo.caja(fondo.darkened(0.25), Color.WHITE, 2, 10, 4))


func _boton_icono(cual: String, lado: int, ayuda := "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(lado, lado)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", Estilo.caja(Color(0, 0, 0, 0.35), Color(0.4, 0.32, 0.24, 0.8), 1, 4, 4))
	b.add_theme_stylebox_override("hover", Estilo.caja(Estilo.COLOR_ACENTO, Color.WHITE, 1, 4, 4))
	b.add_theme_stylebox_override("pressed", Estilo.caja(Color(0.6, 0.2, 0.1), Color.WHITE, 1, 4, 4))
	var ico := Icono.new(cual, lado * 0.6)
	_centrar(b, ico)
	b.set_meta("icono", ico)
	if ayuda != "":
		b.mouse_entered.connect(_avisar.bind(ayuda))
		b.mouse_exited.connect(_avisar.bind(""))
	return b


func _centrar(donde: Control, que: Control) -> void:
	var medio := CenterContainer.new()
	medio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medio.add_child(que)
	donde.add_child(medio)
	medio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## La línea chica de abajo a la izquierda. Vacía = la ayuda de siempre.
func _avisar(texto: String) -> void:
	if _aviso:
		_aviso.text = texto if texto != "" else "Drag to rotate  ·  Wheel to zoom"
		_aviso.modulate.a = 1.0 if texto != "" else 0.55


func _sonar(tono := 1.0) -> void:
	_clic.pitch_scale = tono * randf_range(0.95, 1.05)
	_clic.play()


func abrir_pestana(i: int) -> void:
	pestana = posmod(i, PESTANAS.size())
	fila_activa = 0
	for k in _botones_pestana.size():
		var b := _botones_pestana[k]
		var esta := k == pestana
		var normal := Estilo.caja(Color(0.36, 0.13, 0.06, 0.95) if esta else Color(0.12, 0.105, 0.1, 0.8),
			Estilo.COLOR_ACENTO if esta else Color(0.3, 0.25, 0.2, 0.6), 0, 4, 4)
		normal.border_width_bottom = 4 if esta else 1
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("pressed", normal)
		b.add_theme_stylebox_override("hover", normal if esta else Estilo.caja(Color(0.22, 0.15, 0.12, 0.95), Color(0.6, 0.45, 0.3), 1, 4, 4))
		var color := Color.WHITE if esta else Estilo.COLOR_TEXTO_APAGADO
		_iconos_pestana[k][0].color = Color(1.0, 0.62, 0.36) if esta else color
		_iconos_pestana[k][1].add_theme_color_override("font_color", color)
	_desplaza.scroll_vertical = 0
	_hacer_filas()
	_enfocar()
	_actualizar()


# ---------------------------------------------------------------- las filas

## ¿Tiene sentido esta fila ahora? (un color de algo que no llevas puesto, no)
func _sirve(clave: String) -> bool:
	match clave:
		"piel", "ojos": return true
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
	_rehacer_filas = false
	_fotos.vaciar_cola()
	for h in _caja_filas.get_children():
		_caja_filas.remove_child(h)
		h.queue_free()
	filas_ui.clear()
	var claves: Array = PESTANAS[pestana][1].filter(func(f): return _sirve(f[0]))
	fila_activa = clampi(fila_activa, 0, maxi(0, claves.size() - 1))
	for f in claves:
		_caja_filas.add_child(_crear_fila(f[0], f[1]))
	_pintar_filas()


func _crear_fila(clave: String, titulo: String) -> Control:
	var i := filas_ui.size()
	var abierta := i == fila_activa
	var fila := {"clave": clave, "valor": null, "punto": null, "muestras": [], "casillas": []}
	var panel := PanelContainer.new()
	fila["panel"] = panel
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 6)
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(columna)
	panel.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_sonar(1.2)
			_marcar(i))
	panel.mouse_entered.connect(func() -> void: panel.self_modulate = Color(1.5, 1.4, 1.35) if i != fila_activa else Color.WHITE)
	panel.mouse_exited.connect(func() -> void: panel.self_modulate = Color.WHITE)
	var cabecera := HBoxContainer.new()
	cabecera.add_theme_constant_override("separation", 8)
	cabecera.custom_minimum_size.y = 30
	cabecera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(cabecera)
	var nombre := Estilo.etiqueta(titulo, 17)
	nombre.custom_minimum_size.x = 148
	nombre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecera.add_child(nombre)
	if Receta.es_color(clave):
		var aire := Control.new()
		aire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aire.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cabecera.add_child(aire)
		var punto := Panel.new()
		punto.custom_minimum_size = Vector2(54, 18)
		punto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		punto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cabecera.add_child(punto)
		fila["punto"] = punto
	else:
		cabecera.add_child(_flecha("◀", _cambiar.bind(i, -1)))
		var valor := Estilo.etiqueta("", 17)
		valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		valor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		valor.clip_text = true
		cabecera.add_child(valor)
		cabecera.add_child(_flecha("▶", _cambiar.bind(i, 1)))
		fila["valor"] = valor
	var candado := _boton_icono("candado", 26, "Lock: RANDOM won't touch it")
	candado.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	candado.pressed.connect(_candado.bind(clave))
	cabecera.add_child(candado)
	fila["candado"] = candado
	if abierta:
		var caja := HFlowContainer.new()
		caja.add_theme_constant_override("h_separation", 4)
		caja.add_theme_constant_override("v_separation", 4)
		columna.add_child(caja)
		if Receta.es_color(clave):
			for c in Catalogo.paleta(clave):
				var m := Button.new()
				m.custom_minimum_size = Vector2(36, 30)
				m.focus_mode = Control.FOCUS_NONE
				m.pressed.connect(_poner.bind(clave, c))
				caja.add_child(m)
				fila["muestras"].append([m, c])
		else:
			var ids: Array = Catalogo.ids(clave, receta["cuerpo"])
			for v in ids:
				caja.add_child(_crear_casilla(fila, v, 85.0 if ids.size() <= 6 else 72.0))
	filas_ui.append(fila)
	return panel


## Un casillero con la foto de cómo quedaría esa opción en tu personaje.
func _crear_casilla(fila: Dictionary, valor: String, lado: float) -> Button:
	var clave: String = fila["clave"]
	var b := Button.new()
	b.custom_minimum_size = Vector2(lado, lado)
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	b.pressed.connect(_poner.bind(clave, valor))
	b.mouse_entered.connect(_avisar.bind(Catalogo.nombre(clave, valor)))
	b.mouse_exited.connect(_avisar.bind(""))
	var foto := TextureRect.new()
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(foto)
	foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	fila["casillas"].append({"boton": b, "valor": valor, "foto": foto, "id": ""})
	return b


## Pide (o pone, si ya estaban) las fotos de la fila abierta.
func _pedir_fotos() -> void:
	if filas_ui.is_empty() or _ruleta > 0:
		return
	var fila: Dictionary = filas_ui[fila_activa]
	var clave: String = fila["clave"]
	_fotos.vaciar_cola()
	for c in fila["casillas"]:
		if clave in ["estampa", "tatuaje"]:
			if c["foto"].texture == null and c["foto"].get_child_count() == 0:
				if c["valor"] == "":
					var no := Icono.new("ninguno", 30.0)
					no.color = Color(0.25, 0.2, 0.17) if clave == "tatuaje" else Estilo.COLOR_TEXTO_APAGADO
					_centrar(c["foto"], no)
				else:
					c["foto"].texture = _dibujo_suelto(clave, c["valor"])
			continue
		var quedaria := _con(clave, c["valor"])
		c["id"] = _fotos.pedir(quedaria, clave)
		var ya := _fotos.foto(c["id"])
		if ya:
			c["foto"].texture = ya


func _dibujo_suelto(clave: String, id: String) -> Texture2D:
	if clave == "estampa":
		return load(Catalogo.TEXTURAS + "estampa_" + id + ".webp")
	for ext in ["png", "webp", "jpg", "svg"]:
		if ResourceLoader.exists(Catalogo.TATUAJES + id + "." + ext):
			return load(Catalogo.TATUAJES + id + "." + ext)
	return null


func _llego_foto(id: String, foto: Texture2D) -> void:
	if fila_activa < filas_ui.size():
		for c in filas_ui[fila_activa]["casillas"]:
			if c["id"] == id:
				var cuadro: TextureRect = c["foto"]
				if cuadro.texture == null:
					cuadro.modulate.a = 0.0
					cuadro.create_tween().tween_property(cuadro, "modulate:a", 1.0, 0.18)
				cuadro.texture = foto
	for i in _guardados.size():
		if _guardados[i] and Fotos.id_de(_guardados[i], "cara") == id:
			_botones_hueco[i].icon = foto


func _flecha(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(36, 26)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", Estilo.caja(Color(0.17, 0.14, 0.12), Color(0.4, 0.32, 0.24), 1, 6, 0))
	b.add_theme_stylebox_override("hover", Estilo.caja(Estilo.COLOR_ACENTO, Color.WHITE, 1, 6, 0))
	b.add_theme_stylebox_override("pressed", Estilo.caja(Color(0.6, 0.2, 0.1), Color.WHITE, 1, 6, 0))
	b.pressed.connect(accion)
	return b


## Elige la fila i: se abre y la cámara va a lo que cambia.
func _marcar(i: int) -> void:
	if filas_ui.is_empty():
		return
	if campo_nombre.has_focus():
		campo_nombre.release_focus()
	var nueva := posmod(i, filas_ui.size())
	if nueva != fila_activa:
		fila_activa = nueva
		_rehacer_filas = true   # al final del fotograma: puede venir de un botón de la fila que se va a borrar
	_enfocar()


func _candado(clave: String) -> void:
	_sonar(0.8)
	if _candados.has(clave):
		_candados.erase(clave)
	else:
		_candados[clave] = true
	_pintar_filas()


## Cambia la opción de la fila i (hacia delante o hacia atrás).
func _cambiar(i: int, paso: int) -> void:
	if i >= filas_ui.size():
		return
	_marcar(i)
	var clave: String = filas_ui[i]["clave"]
	var lista: Array = Catalogo.paleta(clave) if Receta.es_color(clave) else Catalogo.ids(clave, receta["cuerpo"])
	if not lista.is_empty():
		_poner(clave, lista[posmod(maxi(0, lista.find(receta.get(clave))) + paso, lista.size())])


## La receta como quedaría con ese cambio.
func _con(clave: String, valor: String) -> Dictionary:
	var r := receta.duplicate()
	# si la cara era la de siempre de ese cuerpo, la acompaña al cambiar de cuerpo
	if clave == "cuerpo" and r["cara"] == Receta.CARA_DE.get(r["cuerpo"]):
		r["cara"] = Receta.CARA_DE[valor]
	if clave == "color_pelo" and r.get("color_barba") == r.get("color_pelo"):
		r["color_barba"] = valor
	r[clave] = valor
	return r


func _poner(clave: String, valor: String) -> void:
	_enfocar()
	if receta.get(clave) == valor:
		return
	_sonar(1.45)
	_recordar()
	receta = _con(clave, valor)
	if Receta.es_color(clave) and not _infectado:
		_pintar(clave)   # solo cambia el material: no hace falta rearmar
		if clave == "color_pelo" and receta["barba"] != "":
			_pintar("color_barba")
	else:
		_rehacer = true
	_actualizar()


func _recordar() -> void:
	_historia.append(receta.duplicate())
	if _historia.size() > 60:
		_historia.pop_front()
	_pintar_barra()


func deshacer() -> void:
	if _historia.is_empty() or _ruleta > 0:
		return
	_sonar(0.7)
	receta = _historia.pop_back()
	_poner_nombre(String(receta.get("nombre", "")))
	_rehacer = true
	_actualizar()
	_pintar_barra()


## Vuelve a mirar qué filas hacen falta, los textos y las ventajas.
func _actualizar() -> void:
	var hacen_falta := []
	for f in PESTANAS[pestana][1]:
		if _sirve(f[0]):
			hacen_falta.append(f[0])
	if hacen_falta != filas_ui.map(func(u): return u["clave"]):
		var clave: String = filas_ui[fila_activa]["clave"] if fila_activa < filas_ui.size() else ""
		fila_activa = maxi(0, hacen_falta.find(clave))
		_rehacer_filas = true
	else:
		_pintar_filas()
	_pintar_rasgos()
	_apodo.text = Apodos.de(receta)


func _pintar_filas() -> void:
	for i in filas_ui.size():
		var ui: Dictionary = filas_ui[i]
		var activa: bool = i == fila_activa
		var estilo := StyleBoxFlat.new()
		estilo.set_corner_radius_all(6)
		estilo.corner_detail = 1
		estilo.content_margin_left = 12
		estilo.content_margin_right = 6
		estilo.content_margin_top = 2
		estilo.content_margin_bottom = 7 if activa else 2
		estilo.bg_color = Color(0.21, 0.10, 0.065, 0.95) if activa else Color(0.12, 0.105, 0.098, 0.75)
		if activa:
			estilo.border_color = Estilo.COLOR_ACENTO
			estilo.border_width_left = 5
		ui["panel"].add_theme_stylebox_override("panel", estilo)
		var puesto: String = receta.get(ui["clave"], "")
		if ui["valor"]:
			ui["valor"].text = Catalogo.nombre(ui["clave"], puesto)
			ui["valor"].add_theme_color_override("font_color", Color.WHITE if activa else Estilo.COLOR_TEXTO)
		if ui["punto"]:
			ui["punto"].add_theme_stylebox_override("panel", Estilo.caja(Color(puesto) if puesto.begins_with("#") else Color.BLACK, Color(0, 0, 0, 0.6), 1, 0, 0))
		var con_candado: bool = _candados.has(ui["clave"])
		var ico: Icono = ui["candado"].get_meta("icono")
		ico.icono = "candado" if con_candado else "abierto"
		ico.color = Color(1.0, 0.75, 0.3) if con_candado else Color(1, 1, 1, 0.28)
		for m in ui["muestras"]:
			var elegida: bool = m[1] == puesto
			for estado in ["normal", "hover", "pressed"]:
				var s := Estilo.caja(Color(String(m[1])), Color.WHITE if elegida else (Color(1, 1, 1, 0.7) if estado == "hover" else Color(0, 0, 0, 0.6)), 3 if elegida else 1, 0, 0)
				m[0].add_theme_stylebox_override(estado, s)
		for c in ui["casillas"]:
			var elegida: bool = c["valor"] == puesto
			var fondo := Color(0.62, 0.56, 0.48) if ui["clave"] == "tatuaje" else Color(0.20, 0.165, 0.145)
			c["boton"].add_theme_stylebox_override("normal", Estilo.caja(fondo.lightened(0.10) if elegida else fondo, Color(1.0, 0.62, 0.3) if elegida else Color(0.38, 0.31, 0.25), 3 if elegida else 1, 0, 0))
			for estado in ["hover", "pressed"]:
				c["boton"].add_theme_stylebox_override(estado, Estilo.caja(fondo.lightened(0.18), Color.WHITE, 3 if elegida else 2, 0, 0))
	_pedir_fotos()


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
	var hay := 0
	for x in Rasgos.lista(r):
		if x["lugar"] in claves and hay < 4:
			hay += 1
			_caja_rasgos.add_child(Estilo.etiqueta(("+  " if x["bueno"] else "–  ") + x["texto"], 15, VERDE if x["bueno"] else ROJO))
	if hay == 0:
		_caja_rasgos.add_child(Estilo.etiqueta("Nothing special here. Pure style.", 15, Estilo.COLOR_TEXTO_APAGADO))
	var n: Dictionary = Rasgos.numeros(r)
	for clave in NUMEROS:
		var p := roundi((n[clave] - 1.0) * 100.0)
		var antes: int = _antes_numeros.get(clave, p)
		_antes_numeros[clave] = p
		if p == 0:
			continue
		var bueno: bool = (p > 0) == NUMEROS[clave][1]
		var ficha := PanelContainer.new()
		var color := VERDE if bueno else ROJO
		ficha.add_theme_stylebox_override("panel", Estilo.caja(Color(color, 0.14), Color(color, 0.55), 1, 6, 1))
		ficha.add_child(Estilo.etiqueta("%s %+d%%" % [NUMEROS[clave][0], p], 13, color.lightened(0.25)))
		_caja_total.add_child(ficha)
		if p != antes:   # lo que acaba de cambiar, brilla
			ficha.modulate = Color(2.6, 2.6, 2.6)
			ficha.create_tween().tween_property(ficha, "modulate", Color.WHITE, 0.9)


# ---------------------------------------------------------------- al azar

## La ruleta: pasan varios de golpe mientras gira, y se queda con el último.
func al_azar(solo_esta_pestana := false) -> void:
	if _ruleta == 0:
		_recordar()
	_solo_pestana = solo_esta_pestana
	_ruleta = 5
	_ruleta_t = 0.0
	_fotos.vaciar_cola()
	if campo_nombre.has_focus():
		campo_nombre.release_focus()


func _tirar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var r: Dictionary = Receta.azar(rng)
	var de_aca: Array = PESTANAS[pestana][1].map(func(f): return f[0])
	for clave in receta:
		if clave == "nombre" or _candados.has(clave) or (_solo_pestana and not clave in de_aca):
			r[clave] = receta[clave]
	for lugar in Receta.LUGARES:   # lo que todavía no tiene archivo se cambia por algo que sí
		if not Catalogo.hay(lugar, r[lugar], r["cuerpo"]):
			var ids: Array = Catalogo.ids(lugar, r["cuerpo"])
			if not ids.is_empty():
				r[lugar] = ids[rng.randi() % ids.size()]
	receta = r
	_rehacer = true
	if not _solo_pestana:          # RANDOM también sortea el nombre; "This tab" lo deja
		receta["nombre"] = Nombres.nuevo([receta["nombre"]])
		_poner_nombre(receta["nombre"])
	_sonar(1.0 + 0.12 * (5 - _ruleta))


func _nombre_al_azar() -> void:
	_sonar(1.3)
	_recordar()
	receta["nombre"] = Nombres.nuevo([receta["nombre"]])
	_poner_nombre(receta["nombre"])


# ---------------------------------------------------------------- personajes guardados

func _leer_guardados() -> void:
	_guardados.resize(HUECOS)
	var a := FileAccess.open(GUARDADOS, FileAccess.READ)
	if a:
		var leido = JSON.parse_string(a.get_as_text())
		if leido is Array:
			for i in mini(HUECOS, leido.size()):
				if leido[i] is Dictionary:
					_guardados[i] = Receta.a_texto(Receta.con_ropa_que_haya(Receta.de_texto(leido[i])))
					_guardados[i].erase("zombi")
	for i in HUECOS:
		_pintar_hueco(i)


func _pintar_hueco(i: int) -> void:
	var b := _botones_hueco[i]
	var lleno: bool = _guardados[i] != null
	b.add_theme_stylebox_override("normal", Estilo.caja(Color(0.2, 0.165, 0.145, 0.9) if lleno else Color(0, 0, 0, 0.3), Color(0.5, 0.4, 0.3) if lleno else Color(0.4, 0.34, 0.28, 0.5), 1, 2, 2))
	for estado in ["hover", "pressed"]:
		b.add_theme_stylebox_override(estado, Estilo.caja(Color(0.32, 0.2, 0.14, 0.95), Color.WHITE, 2, 2, 2))
	for h in b.get_children():
		if h is CenterContainer:
			h.queue_free()
	if lleno:
		b.icon = _fotos.foto(_fotos.pedir(_guardados[i], "cara", true))
	else:
		var mas := Icono.new("mas", 26.0)
		mas.color = Color(1, 1, 1, 0.35)
		_centrar(b, mas)


func _al_tocar_hueco(evento: InputEvent, i: int) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_RIGHT or (evento.button_index == MOUSE_BUTTON_LEFT and _guardados[i] == null):
			_guardar_en(i)
		elif evento.button_index == MOUSE_BUTTON_LEFT:
			_traer(i)


func _guardar_en(i: int) -> void:
	if _ruleta > 0:
		return
	_sonar(0.9)
	_guardados[i] = para_guardar()
	var a := FileAccess.open(GUARDADOS, FileAccess.WRITE)
	if a:
		a.store_string(JSON.stringify(_guardados))
	_pintar_hueco(i)
	_avisar("Saved. %s is safe here. Only here." % _guardados[i]["nombre"])


func _traer(i: int) -> void:
	if _guardados[i] == null or _ruleta > 0:
		return
	_sonar(1.2)
	_recordar()
	receta = _guardados[i].duplicate()
	_poner_nombre(receta["nombre"])
	_rehacer = true
	_actualizar()


# ---------------------------------------------------------------- la barra de abajo

func _pintar_barra() -> void:
	var textos := {"pose": "Pose: " + POSES[_pose][0], "luz": LUCES[_luz_modo], "infectado": "Infected" if _infectado else "If bitten…", "entero": "Full body", "deshacer": "Undo"}
	for x in _barra:
		var b: Button = _barra[x]
		b.text = textos[x]
		var prendido: bool = (x == "infectado" and _infectado) or (x == "entero" and _entero) or (x == "luz" and _luz_modo > 0) or (x == "pose" and _pose > 0)
		b.add_theme_stylebox_override("normal", Estilo.caja(Color(0.33, 0.13, 0.07, 0.9) if prendido else Color(0, 0, 0, 0.45), Estilo.COLOR_ACENTO if prendido else Color(0.4, 0.33, 0.26, 0.8), 1, 8, 4))
		for estado in ["hover", "pressed"]:
			b.add_theme_stylebox_override(estado, Estilo.caja(Color(0.45, 0.18, 0.09, 0.95), Color.WHITE, 1, 8, 4))
		b.modulate.a = 0.45 if x == "deshacer" and _historia.is_empty() else 1.0


func _cambiar_pose() -> void:
	_sonar(1.1)
	_pose = (_pose + 1) % POSES.size()
	_mostrar_entero()
	_pintar_barra()


func _cambiar_luz() -> void:
	_sonar(0.6)
	_poner_luz((_luz_modo + 1) % LUCES.size())
	_pintar_barra()


func _cambiar_infectado() -> void:
	_sonar(0.5)
	_infectado = not _infectado
	_rehacer = true
	_mostrar_entero()
	_pintar_barra()


func _cambiar_entero() -> void:
	_sonar(1.0)
	if _entero:
		_enfocar()
	else:
		_mostrar_entero()


## Refugio, noche o linterna (apunta con el ratón): para ver cómo se va a ver en la partida.
func _poner_luz(modo: int) -> void:
	_luz_modo = modo
	for l in _luces:
		l[0].light_energy = l[1] * [1.0, 0.34, 0.10][modo]
		l[0].light_color = l[2] if modo == 0 else (l[2] as Color).lerp(Color(0.45, 0.6, 1.0), 0.8)
	_entorno.ambient_light_energy = [0.42, 0.38, 0.12][modo]
	_entorno.ambient_light_color = Color(0.72, 0.66, 0.62) if modo == 0 else Color(0.4, 0.5, 0.8)
	_linterna.visible = modo == 2
	_fondo.gradient.colors = [PackedColorArray([Color(0.36, 0.25, 0.17), Color(0.15, 0.115, 0.095), Color(0.04, 0.036, 0.036)]),
		PackedColorArray([Color(0.075, 0.095, 0.16), Color(0.035, 0.045, 0.08), Color(0.012, 0.014, 0.022)]),
		PackedColorArray([Color(0.05, 0.05, 0.055), Color(0.025, 0.025, 0.03), Color(0.01, 0.01, 0.012)])][modo]
	var fuerza: float = [0.30, 0.12, 0.10][modo]
	_pared.albedo_color.a = fuerza
	for n in _numeros_pared:
		n.modulate.a = fuerza * 1.5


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
	contenedor.offset_right = -ANCHO_PANEL
	vista = SubViewport.new()
	vista.own_world_3d = true
	vista.transparent_bg = true
	vista.msaa_3d = Viewport.MSAA_4X
	add_child(vista)
	contenedor.texture = vista.get_texture()
	_cuadro = contenedor
	contenedor.resized.connect(_medir)
	get_tree().root.size_changed.connect(_medir)
	_medir.call_deferred()
	camara = Camera3D.new()
	camara.fov = Encuadre.FOV
	camara.near = 0.02
	vista.add_child(camara)
	# principal cálida de costado, relleno frío, y una naranja por detrás que recorta la silueta
	_luz(Vector3(-0.62, 0.75, 0), Color(1.0, 0.93, 0.82), 1.25, true)
	_luz(Vector3(-0.2, -1.0, 0), Color(0.62, 0.74, 1.0), 0.38)
	_luz(Vector3(-0.45, PI - 0.7, 0), Color(1.0, 0.55, 0.28), 1.5)
	_luz(Vector3(-0.5, PI + 0.8, 0), Color(0.55, 0.7, 1.0), 0.7)
	_linterna = SpotLight3D.new()
	_linterna.light_color = Color(1.0, 0.94, 0.80)
	_linterna.light_energy = 9.0
	_linterna.spot_range = 12.0
	_linterna.spot_angle = 11.0
	_linterna.spot_attenuation = 0.6
	_linterna.shadow_enabled = true
	_linterna.visible = false
	vista.add_child(_linterna)
	var entorno := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.6
	entorno.environment = e
	_entorno = e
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
	_montar_pared()


func _medir() -> void:
	if not is_inside_tree():
		return
	var escala := get_viewport().get_screen_transform().get_scale()
	vista.size = Vector2i((_cuadro.size * escala).round()).clamp(Vector2i(64, 64), Vector2i(2400, 2400))


## Detrás, las rayas de medir de las fotos de la policía: se ve cuánto mide cada cuerpo.
func _montar_pared() -> void:
	_pared = StandardMaterial3D.new()
	_pared.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pared.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pared.albedo_color = Color(1.0, 0.86, 0.68, 0.3)
	for i in range(1, 23):
		var larga := i % 5 == 0
		var raya := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2.6 if larga else 0.16, 0.007 if larga else 0.005)
		raya.mesh = q
		raya.material_override = _pared
		raya.position = Vector3(0.0 if larga else 0.76, i * 0.1, -0.9)
		vista.add_child(raya)
		if larga:
			var n := Label3D.new()
			n.text = str(i * 10)
			n.font = Estilo.FUENTE_TITULO
			n.font_size = 64
			n.pixel_size = 0.0013
			n.outline_size = 0
			n.modulate = Color(1.0, 0.86, 0.68, 0.4)
			n.position = Vector3(0.78, i * 0.1 + 0.055, -0.9)
			vista.add_child(n)
			_numeros_pared.append(n)


func _luz(mira: Vector3, color: Color, fuerza: float, sombra := false) -> void:
	var l := DirectionalLight3D.new()
	l.rotation = mira
	l.light_color = color
	l.light_energy = fuerza
	l.shadow_enabled = sombra
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	l.directional_shadow_max_distance = 9.0
	vista.add_child(l)
	_luces.append([l, fuerza, color])


func _armar_muneco() -> void:
	_rehacer = false
	_fotos.esperar()
	var vieja := _raiz
	_raiz = Node3D.new()
	vista.add_child(_raiz)
	var lista: Dictionary = Receta.para_armar(receta)
	if _infectado:
		lista = Zombificar.receta(lista, 7, 1.0)
	_rig = PersonajeDetalle.construir(_raiz, lista, 1)
	_cadera_y = _rig["cadera"].position.y
	for m in _mallas():
		_guardadas[m.mesh] = true   # sin esto se soltaría la malla acomodada y habría que rehacerla
	_animar(0.0)
	# el muñeco recién llegado copia la postura recién en el fotograma que viene: sin esto se ve un instante con la cabeza derecha
	(_rig["personaje"] as PersonajeDetalle).copiar_postura()
	if vieja:
		vieja.queue_free()
		vieja.visible = false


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
				_actualizar()
		if not _solo_pestana:
			giro += delta * 14.0
			_mostrar_entero()
	if _rehacer_filas:
		_hacer_filas()
		_mostrar_fila.call_deferred()
	if _rehacer:
		_armar_muneco()
	var vuelta := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	if absf(vuelta) > 0.2:
		giro += vuelta * delta * 3.0
		_giro_a_mano = true
	delta = minf(delta, 0.034)   # armar el muñeco puede tardar: que ese rato no se vea como un salto
	_tiempo += delta
	_mover_camara(delta)
	_animar(delta)


func _mostrar_fila() -> void:
	if fila_activa < filas_ui.size():
		_desplaza.ensure_control_visible(filas_ui[fila_activa]["panel"])


## Reposo: respira, se balancea un poco y mira el puntero (o a cualquier lado, si está lejos). Encima va la pose.
func _animar(delta: float) -> void:
	_raiz.rotation.y = PI + giro
	var respira := sin(_tiempo * 1.7)
	var balanceo := sin(_tiempo * 0.55)
	var base := {
		"tronco": Vector3(0.015 - respira * 0.008, balanceo * 0.03, -balanceo * 0.02), "pecho": Vector3(-0.012 + respira * 0.018, 0, -balanceo * 0.01),
		"hombro_izq": Vector3(-0.05 + respira * 0.02, 0, -0.10 - respira * 0.012), "hombro_der": Vector3(-0.05 + respira * 0.02, 0, 0.10 + respira * 0.012),
		"codo_izq": Vector3(0.16 + balanceo * 0.03, 0, 0), "codo_der": Vector3(0.16 - balanceo * 0.03, 0, 0),
	}
	_rig["cadera"].position = Vector3(balanceo * 0.012, _cadera_y - 0.004 + respira * 0.002, 0)
	_rig["cadera"].rotation.z = balanceo * 0.015
	# las piernas compensan la cadera para que los pies no patinen
	for lado in ["muslo_izq", "muslo_der"]:
		_rig[lado].rotation.z = -balanceo * 0.029
	var raton := _cuadro.get_local_mouse_position() / _cuadro.size.max(Vector2.ONE) - Vector2(0.5, 0.35)
	var quiere := Vector2(clampf(raton.x, -0.6, 0.9), clampf(raton.y, -0.5, 0.6))
	quiere += Vector2(sin(_tiempo * 0.37) * 0.15, sin(_tiempo * 0.61) * 0.05)
	if _foco in Encuadre.DE_CABEZA and not _entero:
		quiere = Vector2.ZERO   # de cerca se queda quieto, que lo estás peinando
	_mirada = _mirada.lerp(quiere, 1.0 - exp(-delta * 4.0))
	var girado := wrapf(giro, -PI, PI)
	var frente := clampf(1.5 - absf(girado), 0.0, 1.0)   # de espaldas no te busca
	var sigue := 0.9 if _entero else 0.0   # de cerca la cabeza gira con el cuerpo: si no, nunca verías el perfil
	base["cabeza"] = Vector3(-_mirada.y * 0.35 * frente - 0.02, clampf(_mirada.x * 0.42 - girado * sigue, -0.75, 0.75) * frente, balanceo * 0.02)
	# la pose, que entra y sale suave (de cerca se pone derecho, menos infectado)
	var pose: Dictionary = {}
	if _entero:
		pose = POSE_INFECTADO if _infectado and _pose == 0 else POSES[_pose][1]
	for parte in base:
		var suma: Vector3 = _sumas.get(parte, Vector3.ZERO)
		suma = suma.lerp(pose.get(parte, Vector3.ZERO), 1.0 - exp(-delta * 9.0)) if delta > 0.0 else suma
		_sumas[parte] = suma
		var mas := Vector3.ZERO
		if _entero and _pose == 1 and parte == "codo_der":
			mas.z = sin(_tiempo * 9.0) * 0.35
		elif _entero and _pose == 3:
			mas = Vector3(sin(_tiempo * 23.0), 0, sin(_tiempo * 19.0 + parte.length())) * 0.045
		_rig[parte].rotation = base[parte] + suma + mas


# ---------------------------------------------------------------- la cámara

## Va a lo que cambia la fila elegida.
func _enfocar() -> void:
	if filas_ui.is_empty():
		return
	var clave: String = filas_ui[fila_activa]["clave"]
	var misma_cara := clave in Encuadre.DE_CABEZA and _foco in Encuadre.DE_CABEZA and not _entero   # de la barba al pelo nada se mueve
	if (clave != _foco or _entero) and not misma_cara:
		_giro_a_mano = false
		_acercar = 1.0
		_subir = 0.0
	_foco = clave
	_entero = clave == "cuerpo"
	_pintar_barra()


func _mostrar_entero() -> void:
	if not _entero:
		_entero = true
		_giro_a_mano = false
		_acercar = 1.0
		_subir = 0.0
		_pintar_barra()


func _mover_camara(delta: float) -> void:
	var art: Dictionary = (_rig["personaje"] as PersonajeDetalle).cuerpo.art
	var e: Dictionary = Encuadre.ENTERO if _entero else (Encuadre.de_cara(art) if _foco in Encuadre.DE_CABEZA else Encuadre.de(_foco, receta, art))
	var suave := 1.0 - exp(-delta * 6.5)
	if not _arrastrando and not _giro_a_mano and _ruleta == 0:
		giro = lerp_angle(giro, e["giro"], suave)
	var punto: Vector3 = Basis(Vector3.UP, PI + giro) * (e["punto"] as Vector3)
	var girado := absf(wrapf(giro - float(e["giro"]), -PI, PI))
	if girado > 1.6 and not _entero:
		punto.x = 0.0
	_cam_mira = _cam_mira.lerp(punto, suave)
	_cam_alto = lerpf(_cam_alto, clampf(e["alto"] * _acercar, 0.24, 2.9), suave)
	var lejos := Encuadre.distancia(_cam_alto)
	var angulo := clampf(0.045 + _subir, -0.35, 1.1)
	camara.look_at_from_position(_cam_mira + Vector3(0, sin(angulo), cos(angulo)) * lejos, _cam_mira)
	# un poco a la derecha, para que no lo tapen el nombre ni los guardados
	camara.h_offset = -0.06 * _cam_alto
	if _linterna.visible:
		var raton := _cuadro.get_local_mouse_position()
		var hacia := _cam_mira + Vector3(sin(_tiempo * 0.7) * 0.12, 0.25 * _cam_alto + sin(_tiempo * 1.1) * 0.05, 0)
		if Rect2(Vector2.ZERO, _cuadro.size).has_point(raton):
			hacia = camara.project_position(raton * Vector2(vista.size) / _cuadro.size, lejos)
		var desde := camara.position + Vector3(0.25, -0.12, 0.6)
		_linterna.look_at_from_position(desde, hacia)


func _al_tocar_muneco(evento: InputEvent) -> void:
	if evento is InputEventMouseButton:
		if evento.button_index == MOUSE_BUTTON_LEFT:
			_arrastrando = evento.pressed
			if evento.double_click:
				_cambiar_entero()
			campo_nombre.release_focus()
		elif evento.pressed and evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			_acercar = maxf(0.18, _acercar * 0.88)
		elif evento.pressed and evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_acercar = minf(4.0, _acercar * 1.14)
	elif evento is InputEventMouseMotion and _arrastrando:
		giro += evento.relative.x * 0.01
		_subir = clampf(_subir + evento.relative.y * 0.004, -0.35, 1.0)
		_giro_a_mano = true


func _empezar() -> void:
	if _ruleta > 0:
		return
	_sonar(0.6)
	elegido.emit(para_guardar())


# ---------------------------------------------------------------- teclado y mando

func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	# Escribiendo el nombre: solo Intro, Esc, Tab y la flecha abajo salen del campo
	if campo_nombre.has_focus():
		if evento is InputEventKey and evento.pressed and evento.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_DOWN, KEY_TAB]:
			campo_nombre.release_focus()
			get_viewport().set_input_as_handled()
		return
	var usada := true
	if evento is InputEventKey and evento.pressed:
		var tecla: int = evento.physical_keycode
		match tecla:
			KEY_Q: abrir_pestana(pestana - 1)
			KEY_E: abrir_pestana(pestana + 1)
			KEY_TAB: abrir_pestana(pestana + (-1 if evento.shift_pressed else 1))
			KEY_W, KEY_UP: _marcar(fila_activa - 1)
			KEY_S, KEY_DOWN: _marcar(fila_activa + 1)
			KEY_A, KEY_LEFT: _cambiar(fila_activa, -1)
			KEY_D, KEY_RIGHT: _cambiar(fila_activa, 1)
			KEY_Z: deshacer()
			_:
				usada = not evento.echo and _tecla_suelta(tecla)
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
			JOY_BUTTON_Y: _cambiar_pose()
			JOY_BUTTON_RIGHT_STICK: _cambiar_entero()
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
	if usada and is_inside_tree():
		get_viewport().set_input_as_handled()


## Las teclas que no se repiten al dejarlas apretadas.
func _tecla_suelta(tecla: int) -> bool:
	match tecla:
		KEY_R: al_azar()
		KEY_T: al_azar(true)
		KEY_K:
			if fila_activa < filas_ui.size():
				_candado(filas_ui[fila_activa]["clave"])
		KEY_F: _cambiar_entero()
		KEY_P: _cambiar_pose()
		KEY_L: _cambiar_luz()
		KEY_I: _cambiar_infectado()
		KEY_N:
			campo_nombre.grab_focus()
			campo_nombre.select_all()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: _traer(tecla - KEY_1)
		KEY_ENTER, KEY_KP_ENTER: _empezar()
		KEY_ESCAPE: cancelado.emit()
		_: return false
	return true

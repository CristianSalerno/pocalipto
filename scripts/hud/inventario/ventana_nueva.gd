extends CanvasLayer
## LA VENTANA DE INVENTARIO NUEVA. A la izquierda, el personaje en vivo (visor_personaje.gd) con sus ranuras de ropa
## alrededor y las cuatro de armas debajo; a la derecha, la lista de la pestaña y la ficha de lo que estés mirando.
##   WEAR: lo que se puede poner · WEAPONS: armas · BACKPACK: todo lo demás · CRAFT: recetas · STATUS: cómo estás
##   SKILLS: lo que aprendiste usando el cuerpo (HA-01). Encima del personaje, una frase de cómo estás y lo que dura un rato.
##
## No decide nada del juego: usar, ponerse, tirar y fabricar salen por las señales de siempre, y las ranuras de armas
## las guarda la fachada (scripts/ventana_inventario.gd). Todo se puede hacer con ratón, teclado o mando.
## Las medidas son para 1280x720 (el proyecto escala la interfaz); en pantallas anchas se queda centrada.

signal objeto_pulsado(nombre: String)
signal objeto_soltado(nombre: String)
signal receta_pulsada(indice: int)

const G := preload("res://scripts/hud/inventario/gusto.gd")
const Ficha := preload("res://scripts/hud/inventario/ficha.gd")
const Visor := preload("res://scripts/hud/inventario/visor_personaje.gd")
const Casilla := preload("res://scripts/hud/inventario/casilla.gd")
const Boton := preload("res://scripts/hud/inventario/boton.gd")
const Objetos := preload("res://datos/objetos.gd")
const Recetas := preload("res://datos/recetas.gd")
const Armas := preload("res://datos/armas.gd")
const Controles := preload("res://scripts/controles.gd")
const Habilidades := preload("res://datos/habilidades.gd")

const PESTANAS := ["WEAR", "WEAPONS", "BACKPACK", "CRAFT", "STATUS", "SKILLS"]
const ANCHO_MAXIMO := 1480.0
## lugar de la receta del personaje, rótulo, silueta cuando está vacía
const LUGARES := [
	["sombrero", "HEAD", "gorra"], ["lentes", "FACE", "lentes_cuadrados"], ["cuello", "NECK", "bufanda"],
	["torso", "BODY", "campera"], ["pecho", "VEST", "chaleco_miliciano"],
	["espalda", "BACK", "mochila_vieja"], ["manos", "HANDS", "guantes"], ["cintura", "BELT", "cinturon_conscripto"],
	["piernas", "LEGS", "jean"], ["pies", "FEET", "botas"],
]
const RANURAS := [["principal", "PRIMARY", "asalto"], ["secundaria", "SECONDARY", "doscanos"], ["corta", "SIDEARM", "pistola"], ["golpe", "MELEE", "hacha"]]
const FILTROS := {
	"WEAR": [["ALL", []], ["HEAD", ["sombrero", "lentes", "cuello"]], ["BODY", ["torso", "pecho", "manos"]], ["LEGS", ["piernas", "pies"]], ["BAGS", ["espalda", "cintura"]]],
	"WEAPONS": [["ALL", []], ["GUNS", ["fuego"]], ["MELEE", ["golpe"]], ["THROW", ["tirar"]]],
	"BACKPACK": [["ALL", []], ["FOOD", ["comida"]], ["MEDS", ["medicinas"]], ["MATERIALS", ["materiales"]], ["AMMO", ["municion"]], ["BREAKFAST", ["desayuno"]], ["OTHER", ["otros"]]],
	"CRAFT": [["ALL", []], ["READY", ["lista"]]],
	"STATUS": [],
	"SKILLS": [],
}
const MEDICINAS := ["v", "k", "r", "pastillas_yodo", "suero"]
const COMIDAS := ["l", "a", "g", "carne_cruda", "carne_asada", "leche", "huevo", "pescado", "pescado_asado", "vodka"]
const MATERIALES := ["m", "c", "t", "h", "e", "b", "s", "n", "o", "x", "w", "y", "z", "d", "q", "cuero", "hueso", "hilo", "cinta", "alambre",
	"tornillos", "resorte", "engranaje", "tela", "cobre", "valvula", "pegamento", "papel", "fusible", "botella_vacia"]
const FRASES := {
	"pistola": "Standard issue. Eight good reasons to keep talking.",
	"asalto": "Unity, thirty times a magazine. Aim at the individual.",
	"doscanos": "Grandmother's. She never needed the second barrel.",
	"cerrojo": "Patience, in 7.62. Built for queues and long distances.",
	"comisaria": "It belonged to a commissar. He no longer objects.",
	"revolver": "It spins. So does your head. There are six left.",
	"tambor": "The five-year plan, delivered in five seconds.",
	"hoz": "Half of the flag. The sharp half.", "martillo": "The other half of the flag. For nails, and other arguments.",
	"llave": "Fixes pipes, taps and opinions.", "zapador": "Digs, cuts, rows and fries eggs. The manual insists.",
	"hacha": "For wood. Officially.", "cano": "Central heating, now portable.", "balalaika": "Three strings. One warning.",
	"cuchillo": "Cuts bread. When there is bread.", "bayoneta": "Issued in 1943. Still waiting for its receipt.",
	"cuchilla": "The canteen never explained the meat.", "sable": "Won the civil war. Lost the apartment.",
	"espadon": "From the opera. The third act got out of hand.", "hachuela": "The axe's understudy. Very ambitious.",
	"hacha_bombero": "In case of fire, form a queue.", "palanca": "Opens doors. The Party only promised to.",
	"cabilla": "A piece of the bright future. It fell off.", "tabla": "Furniture, before the five-year plan.",
	"sarten": "Non-stick. Zombies agree.",
	"hockey": "Factory No. 4, bronze medal. Two teams competed.", "senal": "It said STOP. Now it insists.",
	"rodillo": "Grandmother's foreign policy.", "sopapa": "Even the dead respect the plumber.",
	"lanzacohetes": "Openness, delivered through the wall.", "cohete": "One rocket, one new window.",
	"dinamita": "Many sticks, one opinion.", "granada": "A small lemon with a short temper.",
	"maza": "He broke the quota. Now break the wall.", "carga": "Approved demolition permit, with a clock.",
	"botella": "Warm greetings from the collective.", "p": "The working class, in tool form. Digs graves of any size.",
	"ushanka": "Ears up for parades, ears down for February.", "gorro_lana": "Knitted by a cousin who never liked you.",
	"pasamontanas": "Warm, and nobody can report you by name.", "telogreika": "One size. The size is wrong for everyone.",
	"tapado": "Long enough to hide the trousers. And the shaking.", "tapado_piel": "The moths ate first. They had seniority.",
	"campera": "Two stripes. The third was requisitioned.", "bufanda": "Red, itchy and ideologically sound.",
	"guantes": "Five fingers each, as promised by the plan.", "mitones": "For counting coins that no longer exist.",
	"valenki": "Pressed felt. Indestructible until it rains.", "acolchado": "A mattress with legs. Very flattering, comrade.",
	"medias_ojotas": "The people's summer uniform. Nobody is proud.",
	"traje_plomo": "Radiation stays outside. So does your social life.", "mascara_gas": "Breathe normally. Everything is normal.",
	"capucha_nuclear": "A window to the future. The future is yellow. Plant suit, 1 of 7 pieces.",
	"chaqueta_nuclear": "White, so the accident shows. Plant suit, 1 of 7 pieces.",
	"pantalon_nuclear": "Sealed at the ankle. Plan your breakfast. Plant suit, 1 of 7 pieces.",
	"guantes_nucleares": "For touching what must not be touched. Plant suit, 1 of 7 pieces.",
	"botas_nucleares": "They never leave the Plant. These ones did. Plant suit, 1 of 7 pieces.",
	"tanque_aire": "Forty minutes of air from 1985. A good year. Plant suit, 1 of 7 pieces.",
}

var fachada: Node
var mochila: Node
var abierta := false
var cerca_de_mesa := false
var lleva_pistola := false
var nota_de := Callable()

var pestana := "WEAR"
var filtro := {"WEAR": 0, "WEAPONS": 0, "BACKPACK": 0, "CRAFT": 0, "STATUS": 0, "SKILLS": 0}
var elegida := ""        # id de lo elegido (clic, teclado o mando)
var encima := ""         # id de lo que tiene el ratón encima
var _anterior := "WEAR"  # la pestaña con la que se abre (fabricar, con G, no cuenta)

var _supervivencia: Node
var _raiz: Control
var _fondo: Control
var visor: TextureRect
var _ranuras := {}   # id -> casilla
var _lista: Array = []  # casillas de la lista (se reutilizan)
var _ids: Array = []
var _rollo: ScrollContainer
var _rejilla: GridContainer
var _soltar_lista: Control
var _papelera: Control
var _pestanas := {}
var _filtros: Array = []
var _resumen: Control
var _estado: Control
var _habilidades: Control  # la hoja de SKILLS
var _como: Control  # la frase de cómo estás, sobre el personaje
var _hoja: Control
var _nombre: Label
var _tipo: Label
var _frase: Label
var _datos: RichTextLabel
var _botones: Array = []
var _menu: PanelContainer
var _menu_caja: VBoxContainer
var _menu_acciones: Array = []
var _menu_en := 0
var _nota := ""
var _nota_t := 0.0
var _sucia := false
var _rumbo := Vector2i.ZERO
var _repite := 0.0
var _marco := Rect2()
var _iconos := {}
var _lista_en := Rect2()
var _t := 0.0


func _ready() -> void:
	layer = 10
	visible = false
	_raiz = Control.new()
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_raiz)
	_fondo = _lienzo(_dibujar_fondo)
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visor = Visor.new()
	visor.ventana = self
	_raiz.add_child(visor)
	for l in LUGARES:
		_ranuras["s:" + l[0]] = _casilla("ranura", _raiz)
	for r in RANURAS:
		_ranuras["r:" + r[0]] = _casilla("arma", _raiz)
	_resumen = _lienzo(_dibujar_resumen)
	for i in PESTANAS.size():
		var b := _boton("pestana")
		b.pulsado.connect(ir_a.bind(PESTANAS[i]))
		_pestanas[PESTANAS[i]] = b
	for i in 7:
		var b := _boton("filtro")
		b.pulsado.connect(_filtrar.bind(i))
		_filtros.append(b)
	_soltar_lista = Control.new()   # soltar algo puesto en la lista = sacárselo
	_soltar_lista.set_drag_forwarding(Callable(), func(_p, d): return vale_en("lista", d), func(_p, d): soltar_en("lista", d))
	_raiz.add_child(_soltar_lista)
	_estado = _lienzo(_dibujar_estado)
	_habilidades = _lienzo(_dibujar_habilidades)
	_como = _lienzo(_dibujar_como)
	_rollo = ScrollContainer.new()
	_rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rollo.mouse_filter = Control.MOUSE_FILTER_PASS
	_rollo.set_drag_forwarding(Callable(), func(_p, d): return vale_en("lista", d), func(_p, d): soltar_en("lista", d))
	_soltar_lista.add_child(_rollo)
	var barra := _rollo.get_v_scroll_bar()
	barra.custom_minimum_size.x = 6
	for n in ["scroll", "scroll_focus"]:
		barra.add_theme_stylebox_override(n, G.caja(G.HUECO, Color.TRANSPARENT, 0, 3))
	for n in ["grabber", "grabber_highlight", "grabber_pressed"]:
		barra.add_theme_stylebox_override(n, G.caja(G.BORDE if n == "grabber" else G.TENUE, Color.TRANSPARENT, 0, 3))
	_rejilla = GridContainer.new()
	_rejilla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rejilla.add_theme_constant_override("h_separation", 8)
	_rejilla.add_theme_constant_override("v_separation", 8)
	_rejilla.mouse_filter = Control.MOUSE_FILTER_PASS
	_rollo.add_child(_rejilla)
	_crear_hoja()
	_papelera = _lienzo(_dibujar_papelera)
	_papelera.mouse_filter = Control.MOUSE_FILTER_STOP
	_papelera.visible = false
	_papelera.set_drag_forwarding(Callable(), func(_p, d): return vale_en("suelo", d), func(_p, d): soltar_en("suelo", d))
	_menu = PanelContainer.new()
	_menu.add_theme_stylebox_override("panel", G.caja(G.PAPEL, G.SELLO, 2, 0, 6))
	_menu.visible = false
	_menu.z_index = 20
	_raiz.add_child(_menu)
	_menu_caja = VBoxContainer.new()
	_menu_caja.add_theme_constant_override("separation", 4)
	_menu.add_child(_menu_caja)
	for i in 8:
		var b := Boton.new()
		b.custom_minimum_size = Vector2(196, 30)
		b.pulsado.connect(func(): _hacer_menu(i))
		_menu_caja.add_child(b)
	for l in LUGARES + RANURAS:   # se preparan al cargar, no al abrir
		_silueta(l[2])
	_raiz.resized.connect(_acomodar)
	set_process(false)
	set_process_input(false)


func _lienzo(dibujar: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(dibujar)
	_raiz.add_child(c)
	return c


func _boton(modo: String) -> Control:
	var b := Boton.new()
	b.modo = modo
	_raiz.add_child(b)
	return b


func _casilla(modo: String, padre: Node) -> Control:
	var c := Casilla.new()
	c.ventana = self
	c.modo = modo
	c.mirada.connect(_al_mirar)
	c.dejada.connect(_al_dejar)
	c.pulsada.connect(_al_pulsar)
	c.opciones.connect(func(_c): abrir_menu())
	padre.add_child(c)
	return c


func _crear_hoja() -> void:
	_hoja = _lienzo(_dibujar_hoja)
	var caja := VBoxContainer.new()
	caja.name = "caja"
	caja.add_theme_constant_override("separation", 5)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hoja.add_child(caja)
	_tipo = _letrero(caja, G.letra(), 12, G.SELLO)
	_nombre = _letrero(caja, G.titulo(), 25, G.TINTA)
	_nombre.add_theme_constant_override("line_spacing", -6)
	_frase = _letrero(caja, G.mano(), 17, G.TENUE)
	_datos = RichTextLabel.new()
	_datos.bbcode_enabled = true
	_datos.fit_content = true
	_datos.scroll_active = false
	_datos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_datos.add_theme_font_override("normal_font", G.letra())
	_datos.add_theme_font_size_override("normal_font_size", 14)
	_datos.add_theme_color_override("default_color", G.TINTA)
	_datos.add_theme_constant_override("line_separation", 3)
	_datos.tab_size = 1
	caja.add_child(_datos)
	for i in 5:
		var b := _boton("accion")
		b.pulsado.connect(func(): _hacer(_acciones_de(_actual()), i))
		_botones.append(b)


func _letrero(padre: Node, f: Font, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(l)
	return l


func configurar(p_mochila: Node, p_supervivencia: Node = null) -> void:
	mochila = p_mochila
	_supervivencia = p_supervivencia
	mochila.cambiada.connect(actualizar)
	fachada.ranuras_cambiadas.connect(actualizar)
	var equipo: Node = _mundo().modulo("equipo")
	if equipo:
		equipo.cambio.connect(actualizar)


func _mundo() -> Node:
	return get_parent()


func _ropero() -> Node:
	var frio: Node = _mundo().modulo("frio")
	return frio.get("ropero") if frio else null


func puesto(lugar: String) -> String:
	var r := _ropero()
	return r.puesto(lugar) if r else ""


# ---------------------------------------------------------------- abrir, cerrar y colocar

func alternar() -> void:
	abierta = not abierta
	visible = abierta
	set_process(abierta)
	set_process_input(abierta)
	visor.mostrar(abierta)
	_cerrar_menu()
	_nota_t = 0.0
	encima = ""
	_rumbo = Vector2i.ZERO
	_son("equipo/hebilla" if abierta else "equipo/tela", -9.0, 1.0 if abierta else 0.9)
	if abierta:
		pestana = _anterior if _anterior != "SKILLS" or _con_habilidades() else "WEAR"
		_acomodar()
		_refrescar(true)
		_raiz.modulate.a = 0.0
		create_tween().tween_property(_raiz, "modulate:a", 1.0, 0.12)
	elif _raiz.get_viewport().gui_get_focus_owner():
		_raiz.get_viewport().gui_release_focus()


func _acomodar() -> void:
	if not abierta:
		return
	var t := _raiz.size
	var w := minf(t.x - 48.0, ANCHO_MAXIMO)
	var x := roundf((t.x - w) * 0.5)
	var arriba := 74.0
	var abajo := t.y - 50.0
	_marco = Rect2(x, arriba, w, abajo - arriba)
	# pestañas
	var px := x + w
	for i in range(PESTANAS.size() - 1, -1, -1):
		var b: Control = _pestanas[PESTANAS[i]]
		b.visible = PESTANAS[i] != "SKILLS" or _con_habilidades()
		if not b.visible:
			continue
		b.poner(PESTANAS[i], str(i + 1), PESTANAS[i] == pestana)
		b.size = Vector2(b.ancho(), 38)
		px -= b.size.x
		b.position = Vector2(px, 20)
		px -= 6.0
	# el personaje y sus ranuras
	var izq := clampf(w * 0.415, 500.0, 600.0)
	var alto_armas := 88.0
	var alto_resumen := 34.0
	var alto := _marco.size.y - alto_armas - alto_resumen - 18.0
	var lado := Vector2(86, (alto - 4 * 8.0) / 5.0)
	for i in LUGARES.size():
		var c: Control = _ranuras["s:" + LUGARES[i][0]]
		c.size = lado
		c.position = Vector2(x if i < 5 else x + izq - lado.x, arriba + (i % 5) * (lado.y + 8.0)).round()
	visor.position = Vector2(x + lado.x + 8.0, arriba)
	visor.size = Vector2(izq - 2.0 * lado.x - 16.0, alto)
	_como.position = visor.position
	_como.size = visor.size
	_como.visible = _con_habilidades()
	var wa := (izq - 3 * 8.0) / 4.0
	for i in 4:
		var c: Control = _ranuras["r:" + RANURAS[i][0]]
		c.size = Vector2(wa, alto_armas)
		c.position = Vector2(x + i * (wa + 8.0), arriba + alto + 10.0).round()
	_resumen.position = Vector2(x, abajo - alto_resumen)
	_resumen.size = Vector2(izq, alto_resumen)
	# la ficha y la lista
	var wf := 276.0
	_hoja.position = Vector2(x + w - wf, arriba)
	_hoja.size = Vector2(wf, _marco.size.y)
	var lx := x + izq + 18.0
	_lista_en = Rect2(lx, arriba, x + w - wf - 14.0 - lx, _marco.size.y)
	_papelera.position = Vector2(lx, abajo - 58.0)
	_papelera.size = Vector2(_lista_en.size.x, 58)
	_colocar_lista()
	_fondo.queue_redraw()


func _colocar_lista() -> void:
	var fx := _lista_en.position.x
	var hay: Array = FILTROS[pestana]
	var fy := _lista_en.position.y
	for i in _filtros.size():
		var b: Control = _filtros[i]
		b.visible = i < hay.size()
		if b.visible:
			b.poner(hay[i][0], "", filtro[pestana] == i)
			b.size = Vector2(b.ancho(), 26)
			if fx > _lista_en.position.x and fx + b.size.x > _lista_en.end.x:  # no caben todos: sigue en otra línea
				fx = _lista_en.position.x
				fy += 31.0
			b.position = Vector2(fx, fy)
			fx += b.size.x + 6.0
	var y := fy + (36.0 if not hay.is_empty() else 0.0)
	_estado.visible = pestana == "STATUS"
	if _estado.visible:
		_estado.position = Vector2(_lista_en.position.x, y)
		_estado.size = Vector2(_lista_en.size.x, _alto_estado())
		y += _estado.size.y + 6.0
	_habilidades.visible = pestana == "SKILLS"
	if _habilidades.visible:
		_habilidades.position = _lista_en.position
		_habilidades.size = _lista_en.size
		_habilidades.queue_redraw()
	_soltar_lista.position = Vector2(_lista_en.position.x, y)
	_soltar_lista.size = Vector2(_lista_en.size.x, _lista_en.end.y - y)
	_rollo.size = _soltar_lista.size
	var ancho := _lista_en.size.x - 12.0
	_rejilla.columns = 1 if pestana in ["WEAPONS", "CRAFT"] else maxi(3, int((ancho + 8.0) / 102.0))
	_rejilla.custom_minimum_size.x = ancho


# ---------------------------------------------------------------- qué hay

func ir_a(cual: String) -> void:
	if cual == pestana or cual == "SKILLS" and not _con_habilidades():
		return
	pestana = cual
	if cual != "CRAFT":
		_anterior = cual
	_cerrar_menu()
	_son("equipo/tela", -14.0, 1.25)
	elegida = ""
	encima = ""
	_rollo.scroll_vertical = 0
	_acomodar()
	_refrescar(true)


func _filtrar(i: int) -> void:
	filtro[pestana] = i
	_rollo.scroll_vertical = 0
	elegida = ""
	_colocar_lista()
	_refrescar(true)
	_son("equipo/tela", -16.0, 1.4)


## Se puede llamar muchas veces: se rehace una sola vez, al final del fotograma.
func actualizar() -> void:
	if abierta and not _sucia:
		_sucia = true
		_refrescar.call_deferred()


func _icono(tipo: String) -> Texture2D:
	if not _iconos.has(tipo):
		var ruta: String = "res://assets/objetos/zapador.png" if tipo == "p" else String(Objetos.OBJETOS.get(tipo, {}).get("icono", ""))
		if ruta == "" or not ResourceLoader.exists(ruta):
			ruta = "res://assets/objetos/%s.png" % tipo
		if not ResourceLoader.exists(ruta) and tipo == "pistola":
			ruta = "res://assets/hud/icono_pistola.png"
		_iconos[tipo] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _iconos[tipo]


## Las figuras lisas de las ranuras vacías (hechas de los iconos con tools/inventario/siluetas.py).
func _silueta(tipo: String) -> Texture2D:
	return load("res://assets/hud/siluetas/%s.png" % tipo)


func es_arma(tipo: String) -> bool:
	return tipo == "p" or tipo == "pistola" or Armas.ARMAS.has(tipo) or Armas.GOLPE.has(tipo) or Armas.TIRAR.has(tipo)


func clase_de(tipo: String) -> String:
	var d: Dictionary = Objetos.OBJETOS.get(tipo, {})
	if d.has("prenda"):
		return "prenda"
	if es_arma(tipo):
		return "arma"
	for clave in Armas.ARMAS:
		if Armas.ARMAS[clave].get("objeto_cargador", "") == d.get("nombre", "-"):
			return "municion"
	if tipo in MEDICINAS or _en_tema("medicinas", tipo):
		return "medicinas"
	if tipo in COMIDAS or _en_tema("comida", tipo):
		return "comida"
	return "materiales" if tipo in MATERIALES else "otros"


var _temas := {}
func _en_tema(tema: String, tipo: String) -> bool:
	if not _temas.has(tema):
		_temas[tema] = load("res://datos/objetos_extra/%s.gd" % tema).LISTA
	return _temas[tema].has(tipo)


func _refrescar(elegir_primera := false) -> void:
	_sucia = false
	if not abierta or mochila == null:
		return
	visor.rehacer()
	_poner_ranuras()
	var datos := _cosas()
	_ids = datos.map(func(d): return d["id"])
	var modo := "fila" if pestana == "WEAPONS" else ("receta" if pestana == "CRAFT" else "carta")
	while _lista.size() < datos.size():
		_lista.append(_casilla(modo, _rejilla))
	var alto := {"fila": 76.0, "receta": 60.0, "carta": 104.0}
	for i in _lista.size():
		var c: Control = _lista[i]
		c.visible = i < datos.size()
		if c.visible:
			c.modo = modo
			c.custom_minimum_size = Vector2(0, alto[modo])
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c.poner(datos[i])
	if elegida == "" or _casilla_de(elegida) == null:
		elegida = _ids[0] if not _ids.is_empty() else "s:torso"
		elegir_primera = true
	if elegir_primera:
		var c := _casilla_de(elegida)
		if c:
			c.grab_focus.call_deferred()
	_estado.queue_redraw()
	_resumen.queue_redraw()
	_como.queue_redraw()
	_habilidades.queue_redraw()
	_soltar_lista.queue_redraw()
	_fondo.queue_redraw()
	_mostrar_ficha()


func _poner_ranuras() -> void:
	var equipo: Node = _mundo().modulo("equipo")
	for l in LUGARES:
		var tipo := puesto(l[0])
		_ranuras["s:" + l[0]].poner({"id": "s:" + l[0], "rotulo": l[1], "silueta": _silueta(l[2]), "icono": _icono(tipo) if tipo != "" else null,
			"nombre": Objetos.OBJETOS[tipo]["nombre"] if tipo != "" else "", "estado": equipo.estado(tipo) if equipo and tipo != "" else -1.0,
			"dato": "WET" if tipo != "" and _supervivencia and l[0] == "torso" and _supervivencia.mojado > 0.4 else ""})
	var mano: String = fachada.en_mano()
	var espalda := []
	for r in RANURAS:
		var clave: String = fachada.ranuras[r[0]]
		if r[0] in ["principal", "secundaria"] and clave != "" and clave != mano:
			espalda.append(clave)
		_ranuras["r:" + r[0]].poner({"id": "r:" + r[0], "rotulo": r[1], "silueta": _silueta(r[2]), "icono": _icono(clave) if clave != "" else null,
			"nombre": fachada.nombre_de(clave) if clave != "" else "", "dato": _balas(clave), "en_mano": clave != "" and clave == mano})
	visor.armas(mano, espalda)


func _balas(clave: String) -> String:
	if clave == "" or not Armas.es_fuego(clave):
		return "×%d" % mochila.cantidad(fachada.nombre_de(clave)) if Armas.TIRAR.has(clave) else ""
	var a: RefCounted = _mundo().disparos.de_clave(clave)
	if _mundo().disparos.infinitas():
		return "%d / ∞" % a.balas
	return a.texto(mochila.cantidad(a.d["objeto_cargador"]))


func _cosas() -> Array:
	var valen: Array = FILTROS[pestana][filtro[pestana]][1] if not FILTROS[pestana].is_empty() else []
	var l := []
	match pestana:
		"SKILLS":
			pass
		"WEAPONS":
			for clave in fachada.mis_armas():
				var clase := "fuego" if Armas.es_fuego(clave) else ("tirar" if Armas.TIRAR.has(clave) else "golpe")
				if valen.is_empty() or clase in valen:
					l.append(_fila_de_arma(clave))
		"CRAFT":
			for i in Recetas.RECETAS.size():
				var r: Dictionary = Recetas.RECETAS[i]
				var lista: bool = fachada.faltan_para(i).is_empty() and not fachada.falta_mesa(i)
				if not valen.is_empty() and not lista:
					continue
				var piezas := []
				for tipo in r["ingredientes"]:
					piezas.append([_icono(tipo), mochila.cantidad(Objetos.OBJETOS[tipo]["nombre"]), r["ingredientes"][tipo]])
				l.append({"id": "c:%d" % i, "nombre": Objetos.OBJETOS[r["resultado"]]["nombre"], "icono": _icono(r["resultado"]), "cantidad": r["cantidad"], "piezas": piezas,
					"apagada": not lista, "dato": "READY" if lista else ("WORKBENCH" if fachada.falta_mesa(i) else "")})
			l.sort_custom(func(a, b): return int(a["apagada"]) * 100 + int(a["id"].substr(2)) < int(b["apagada"]) * 100 + int(b["id"].substr(2)))
		_:
			var orden := LUGARES.map(func(x): return x[0])
			var equipo: Node = _mundo().modulo("equipo")
			for nombre in mochila.contenido:
				var tipo: String = mochila.tipo_de(nombre)
				if tipo == "" or mochila.cantidad(nombre) <= 0:
					continue
				var clase := clase_de(tipo)
				var lugar: String = Objetos.OBJETOS[tipo].get("prenda", [""])[0]
				if pestana == "WEAR" and (clase != "prenda" or not (valen.is_empty() or lugar in valen)):
					continue
				if pestana == "BACKPACK" and (clase in ["prenda", "arma"] or not (valen.is_empty() or clase in valen or Objetos.categorias(tipo).any(func(c): return c in valen))):
					continue
				if pestana == "STATUS" and clase not in ["medicinas", "comida"]:
					continue
				l.append({"id": "o:" + tipo, "nombre": nombre, "icono": _icono(tipo), "cantidad": mochila.cantidad(nombre),
					"marca": lugar != "" and puesto(lugar) == tipo, "estado": equipo.estado(tipo) if equipo and lugar != "" else -1.0,
					"orden": orden.find(lugar) if lugar != "" else ["medicinas", "comida", "municion", "materiales", "otros"].find(clase)})
			l.sort_custom(func(a, b): return a["orden"] < b["orden"] if a["orden"] != b["orden"] else a["nombre"] < b["nombre"])
	return l


func _fila_de_arma(clave: String) -> Dictionary:
	var n := Ficha.numeros(clave)
	var ranura: String = fachada.ranura_de(clave)
	var en_mano: bool = clave == fachada.en_mano()
	var rotulo := "IN HAND" if en_mano else ""
	for r in RANURAS:
		if r[0] == ranura and not en_mano:
			rotulo = r[1]
	return {"id": "a:" + clave, "nombre": fachada.nombre_de(clave), "icono": _icono(clave), "dato": _balas(clave), "rotulo": rotulo, "en_mano": en_mano, "marca": ranura != "",
		"barras": [["DAMAGE", sqrt(n["dano"] / 220.0), G.PEOR, str(roundi(n["dano"]))], ["NOISE", n["ruido"] / 70.0, G.TENUE, "%d m" % roundi(n["ruido"])]]}


func _casilla_de(id: String) -> Control:
	if _ranuras.has(id):
		return _ranuras[id]
	var i := _ids.find(id)
	return _lista[i] if i >= 0 else null


## Qué es ese id: {"clase": prenda, arma, objeto, receta o vacia, "tipo"}.
func _cosa(id: String) -> Dictionary:
	var que := id.substr(2)
	match id.left(2):
		"s:":
			var tipo := puesto(que)
			return {"clase": "prenda", "tipo": tipo} if tipo != "" else {"clase": "vacia", "tipo": que}
		"r:":
			var clave: String = fachada.ranuras[que]
			return {"clase": "arma", "tipo": clave} if clave != "" else {"clase": "vacia", "tipo": que}
		"a:":
			return {"clase": "arma", "tipo": que}
		"c:":
			return {"clase": "receta", "tipo": que}
		"o:":
			return {"clase": "prenda" if Objetos.OBJETOS[que].has("prenda") else "objeto", "tipo": que}
	return {"clase": "vacia", "tipo": ""}


func _actual() -> String:
	return encima if encima != "" and _casilla_de(encima) else elegida


# ---------------------------------------------------------------- qué se puede hacer con cada cosa

## Lista de acciones; la primera es la de E / doble clic, y la que lleve "inv_tirar", la de Q.
func _acciones_de(id: String) -> Array:
	var c := _cosa(id)
	var tipo: String = c["tipo"]
	var l := []
	match c["clase"]:
		"prenda":
			var llevada := puesto(Objetos.OBJETOS[tipo]["prenda"][0]) == tipo
			var verbo: String = Objetos.OBJETOS[tipo].get("verbo", "Wear")
			if llevada and verbo != "Take off":
				l.append({"texto": "Take off", "hacer": sacarse.bind(tipo)})
				l.append({"texto": verbo, "hacer": _usar.bind(tipo)})
			else:
				l.append({"texto": "Take off", "hacer": sacarse.bind(tipo)} if llevada else {"texto": "Wear", "hacer": ponerse.bind(tipo)})
			var e: Node = _mundo().modulo("equipo")
			if e and e.arreglo(tipo) != "":
				l.append({"texto": "Patch up (1 %s)" % Objetos.OBJETOS[e.arreglo(tipo)]["nombre"], "hacer": func(): e.arreglar(tipo); actualizar()})
			l.append({"texto": "Drop", "tecla": "inv_tirar", "peligro": true, "hacer": _tirar.bind(tipo, 1)})
		"arma":
			var ranura: String = fachada.ranura_de(tipo)
			if fachada.en_mano() == tipo:
				l.append({"texto": "Put away", "hacer": func(): fachada.guardar_arma(); actualizar()})
			elif ranura != "" or Armas.TIRAR.has(tipo):
				l.append({"texto": "Take in hand", "hacer": empunar.bind(tipo)})
			for r in RANURAS:
				if r[0] != ranura and r[0] in fachada.ranuras_de(tipo):
					l.append({"texto": "Equip as " + r[1].to_lower(), "hacer": colgar.bind(tipo, r[0])})
			if ranura != "":
				l.append({"texto": "Unequip", "hacer": descolgar.bind(ranura)})
			if tipo not in fachada.SIEMPRE:
				l.append({"texto": "Drop", "tecla": "inv_tirar", "peligro": true, "hacer": _tirar.bind(tipo, 1)})
		"receta":
			l.append({"texto": "Craft", "hacer": func(): receta_pulsada.emit(int(tipo)); actualizar()})
		"objeto":
			var d: Dictionary = Objetos.OBJETOS[tipo]
			var n: int = mochila.cantidad(d["nombre"])
			if d.has("consumir") or d.has("modulo") or d.has("poner"):
				l.append({"texto": d.get("verbo", "Use"), "hacer": _usar.bind(tipo)})
			var e: Node = _mundo().modulo("equipo")
			if e and e.vale_en_bolsillo(tipo):
				for i in mini(e.cuantos_bolsillos(), 2):
					if e.en_bolsillo(i) != tipo:
						l.append({"texto": "Put in pouch %d" % (i + 1), "hacer": e.poner_en_bolsillo.bind(i, tipo)})
			l.append({"texto": "Drop one" if n > 1 else "Drop", "tecla": "inv_tirar", "peligro": true, "hacer": _tirar.bind(tipo, 1)})
			if n > 3:
				l.append({"texto": "Drop half (%d)" % (n / 2), "peligro": true, "hacer": _tirar.bind(tipo, n / 2)})
			if n > 1:
				l.append({"texto": "Drop all (%d)" % n, "peligro": true, "hacer": _tirar.bind(tipo, n)})
		"vacia":
			if id.begins_with("r:"):
				l.append({"texto": "See my weapons", "hacer": ir_a.bind("WEAPONS")})
			elif id.begins_with("s:"):
				l.append({"texto": "See what fits", "hacer": _ver_para.bind(tipo)})
	if not l.is_empty() and not l[0].has("tecla"):
		l[0]["tecla"] = "inv_usar"
	return l


func _hacer(acciones: Array, i: int) -> void:
	if i < acciones.size():
		_cerrar_menu()
		acciones[i]["hacer"].call()


func _hacer_tecla(tecla: String) -> void:
	for a in _acciones_de(_actual()):
		if a.get("tecla", "") == tecla:
			_cerrar_menu()
			a["hacer"].call()
			return
	if tecla == "inv_tirar" and _cosa(_actual())["tipo"] in fachada.SIEMPRE:
		fachada.tirar(fachada.nombre_de(_cosa(_actual())["tipo"]))


func _ver_para(lugar: String) -> void:
	for i in FILTROS["WEAR"].size():
		if lugar in FILTROS["WEAR"][i][1]:
			filtro["WEAR"] = i
	pestana = ""
	ir_a("WEAR")


func _usar(tipo: String) -> void:
	objeto_pulsado.emit(Objetos.OBJETOS[tipo]["nombre"])
	actualizar()


func ponerse(tipo: String) -> void:
	if puesto(Objetos.OBJETOS[tipo]["prenda"][0]) != tipo:
		_usar(tipo)


## Sacarse algo: tiene que caber en la mochila (la espalda y el cinturón lo revisan ellos, equipo.gd).
func sacarse(tipo: String) -> void:
	var lugar: String = Objetos.OBJETOS[tipo]["prenda"][0]
	if puesto(lugar) != tipo:
		return
	if not mochila.infinito and lugar not in ["espalda", "cintura"] and mochila.huecos_usados() >= mochila.HUECOS:
		mostrar_nota("No room in the backpack for that. Drop something, or keep wearing it.")
		_son("equipo/chapa", -12.0, 0.7)
		return
	_usar(tipo)
	if puesto(lugar) == tipo and Objetos.OBJETOS[tipo].has("luego"):   # la primera vez baja las orejeras
		_usar(tipo)


func colgar(clave: String, ranura := "") -> void:
	if fachada.colgar(clave, ranura):
		_son("equipo/hebilla", -7.0, 0.9)
		mostrar_nota("Equipped: " + fachada.nombre_de(clave))


func descolgar(ranura: String) -> void:
	var clave: String = fachada.ranuras[ranura]
	fachada.descolgar(ranura)
	_son("equipo/tela", -8.0, 0.85)
	mostrar_nota("Back in the bag: " + fachada.nombre_de(clave))


func empunar(clave: String) -> void:
	if fachada.ranura_de(clave) == "" and not fachada.ranuras_de(clave).is_empty():
		colgar(clave)
	fachada.empunar(clave)
	actualizar()


func _tirar(tipo: String, cuantos: int) -> void:
	for i in cuantos:
		objeto_soltado.emit(Objetos.OBJETOS[tipo]["nombre"])
	if cuantos > 1:
		mostrar_nota("You dropped: %s ×%d" % [Objetos.OBJETOS[tipo]["nombre"], cuantos])


# ---------------------------------------------------------------- arrastrar y soltar

func arrastrar(id: String) -> Dictionary:
	var c := _cosa(id)
	if c["clase"] in ["vacia", "receta"]:
		return {}
	_cerrar_menu()
	return {"id": id, "clase": c["clase"], "tipo": c["tipo"], "puesta": id.left(2) in ["s:", "r:"]}


func vale_en(id: String, dato: Variant) -> bool:
	if not (dato is Dictionary and dato.has("clase")):
		return false
	var tipo: String = dato["tipo"]
	if id == "suelo":
		return tipo not in fachada.SIEMPRE
	if id == "lista":
		return dato["puesta"]
	if id.begins_with("s:"):
		return dato["clase"] == "prenda" and Objetos.OBJETOS[tipo]["prenda"][0] == id.substr(2) and puesto(id.substr(2)) != tipo
	if id.begins_with("r:"):
		return dato["clase"] == "arma" and id.substr(2) in fachada.ranuras_de(tipo) and fachada.ranuras[id.substr(2)] != tipo
	return id != "" and dato["puesta"]


func soltar_en(id: String, dato: Dictionary) -> void:
	var tipo: String = dato["tipo"]
	if id == "suelo":
		_tirar(tipo, mochila.cantidad(Objetos.OBJETOS[tipo]["nombre"]) if dato["clase"] == "objeto" else 1)
	elif id.begins_with("s:"):
		ponerse(tipo)
	elif id.begins_with("r:"):
		colgar(tipo, id.substr(2))
	elif dato["clase"] == "prenda":
		sacarse(tipo)
	elif dato["clase"] == "arma":
		descolgar(String(dato["id"]).substr(2) if String(dato["id"]).begins_with("r:") else fachada.ranura_de(tipo))


## Encima del personaje: la ropa se la pone, el arma la agarra y la comida se la come.
func vale_en_personaje(dato: Variant) -> bool:
	if not (dato is Dictionary and dato.has("clase")):
		return false
	match dato["clase"]:
		"prenda":
			return puesto(Objetos.OBJETOS[dato["tipo"]]["prenda"][0]) != dato["tipo"]
		"arma":
			return fachada.en_mano() != dato["tipo"]
	return Objetos.OBJETOS[dato["tipo"]].has("consumir") or Objetos.OBJETOS[dato["tipo"]].has("modulo")


func soltar_en_personaje(dato: Dictionary) -> void:
	match dato["clase"]:
		"prenda": ponerse(dato["tipo"])
		"arma": empunar(dato["tipo"])
		_: _usar(dato["tipo"])


func _notification(que: int) -> void:
	if que == NOTIFICATION_DRAG_BEGIN or que == NOTIFICATION_DRAG_END:
		if _papelera == null or not abierta:
			return
		var dato = _raiz.get_viewport().gui_get_drag_data() if que == NOTIFICATION_DRAG_BEGIN else null
		_papelera.visible = vale_en("suelo", dato)
		for id in _ranuras:
			_ranuras[id].queue_redraw()


# ---------------------------------------------------------------- mirar, elegir y menú

func _al_mirar(c: Control) -> void:
	var id: String = c.d.get("id", "")
	if c.has_focus():
		if elegida != id:
			elegida = id
			_a_la_vista(c)
	else:
		encima = id
	if not _menu.visible:
		_mostrar_ficha()


func _al_dejar(c: Control) -> void:
	if encima == c.d.get("id", ""):
		encima = ""
		if not _menu.visible:
			_mostrar_ficha()


func _a_la_vista(c: Control) -> void:
	if c.get_parent() == _rejilla:
		_rollo.ensure_control_visible.call_deferred(c)


func _al_pulsar(c: Control, doble: bool) -> void:
	elegida = c.d.get("id", "")
	_cerrar_menu()
	_mostrar_ficha()
	if doble:
		_hacer(_acciones_de(elegida), 0)


func abrir_menu() -> void:
	encima = ""
	_menu_acciones = _acciones_de(elegida)
	var c := _casilla_de(elegida)
	if _menu_acciones.is_empty() or c == null:
		return
	_menu_en = 0
	for i in _menu_caja.get_child_count():
		var b: Control = _menu_caja.get_child(i)
		b.visible = i < _menu_acciones.size()
		if b.visible:
			b.peligro = _menu_acciones[i].get("peligro", false)
			b.poner(_menu_acciones[i]["texto"], _tecla(_menu_acciones[i].get("tecla", "")))
	_marcar_menu()
	_menu.visible = true
	_menu.reset_size()
	var r := c.get_global_rect()
	var p := Vector2(r.end.x - 14.0, r.position.y + 18.0)
	if c.modo in ["fila", "receta"]:
		p.x = r.get_center().x
	if _raiz.get_local_mouse_position().distance_to(r.get_center()) < r.size.length() * 0.5 and not Ajustes.usando_mando:
		p = _raiz.get_local_mouse_position() + Vector2(4, 4)
	_menu.position = p.min(_raiz.size - _menu.size - Vector2(12, 12))
	_mostrar_ficha()


func _marcar_menu() -> void:
	for i in _menu_caja.get_child_count():
		var b: Control = _menu_caja.get_child(i)
		b.principal = i == _menu_en
		b.queue_redraw()


func _cerrar_menu() -> void:
	if _menu:
		_menu.visible = false


func _hacer_menu(i: int) -> void:
	_hacer(_menu_acciones, i)


func _tecla(accion: String) -> String:
	if accion == "":
		return ""
	if Ajustes.usando_mando:
		return Controles.nombre_boton(Controles.boton_de(accion, Ajustes.botones_propios))
	return Controles.nombre_tecla(Controles.tecla_principal(accion, Ajustes.teclas_propias))


func _input(e: InputEvent) -> void:
	if not abierta or fachada.fotograma_abierta == Engine.get_process_frames():
		return
	if e is InputEventMouseButton and e.pressed and _menu.visible and not _menu.get_global_rect().has_point(e.position):
		_cerrar_menu()
	var pasa := false
	if e is InputEventKey and e.pressed and not e.echo:
		var n: int = e.physical_keycode - KEY_1
		if n >= 0 and n < PESTANAS.size():
			ir_a(PESTANAS[n])
			pasa = true
		elif e.physical_keycode == KEY_X:
			abrir_menu()
			pasa = true
		elif e.physical_keycode in [KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_PAGEUP, KEY_PAGEDOWN]:
			_otra_pestana(-1 if e.physical_keycode in [KEY_BRACKETLEFT, KEY_PAGEUP] else 1)
			pasa = true
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				_otra_pestana(-1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
				pasa = true
			JOY_BUTTON_X:
				abrir_menu()
				pasa = true
	if not pasa and not _raiz.get_viewport().gui_is_dragging():
		if e.is_action_pressed("inv_usar"):
			if _menu.visible:
				_hacer_menu(_menu_en)
			else:
				encima = "" if Ajustes.usando_mando else encima
				_hacer_tecla("inv_usar")
			pasa = true
		elif e.is_action_pressed("inv_tirar"):
			if _menu.visible:
				_cerrar_menu()
			else:
				_hacer_tecla("inv_tirar")
			pasa = true
	# las flechas las movemos nosotros (_process): que Godot no mueva el foco por su cuenta
	for a in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev", "ui_accept"]:
		pasa = pasa or e.is_action(a)
	if pasa and not e is InputEventMouse:
		_raiz.get_viewport().set_input_as_handled()


func _otra_pestana(paso: int) -> void:
	var cuantas := PESTANAS.size() if _con_habilidades() else PESTANAS.size() - 1  # SKILLS es la última
	ir_a(PESTANAS[posmod(PESTANAS.find(pestana) + paso, cuantas)])


func _process(delta: float) -> void:
	_t += delta
	if _nota_t > 0.0:
		_nota_t -= delta
		if _nota_t <= 0.4:
			_fondo.queue_redraw()
	if _estado.visible and fmod(_t, 0.5) < delta:
		_estado.queue_redraw()
	if fmod(_t, 0.5) < delta:
		_como.queue_redraw()
		if _habilidades.visible:
			_habilidades.queue_redraw()
	var v := Vector2i(int(Input.is_action_pressed("mover_derecha") or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_action_pressed("mover_izquierda") or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT)),
		int(Input.is_action_pressed("mover_abajo") or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_action_pressed("mover_arriba") or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP)))
	if v.x != 0 and v.y != 0:
		v.y = 0
	_repite -= delta
	if v == Vector2i.ZERO:
		_rumbo = v
	elif v != _rumbo:
		_rumbo = v
		_repite = 0.36
		mover(v)
	elif _repite <= 0.0:
		_repite = 0.1
		mover(v)


## Pasa a la casilla más cercana en esa dirección (o a la opción del menú).
func mover(v: Vector2i) -> void:
	if _menu.visible:
		_menu_en = posmod(_menu_en + v.y, _menu_acciones.size())
		_marcar_menu()
		return
	var de := _casilla_de(elegida)
	if de == null:
		return
	encima = ""
	var r := de.get_global_rect()
	var mejor: Control = null
	var menor := INF
	for c in _ranuras.values() + _lista.slice(0, _ids.size()):
		if c == de:
			continue
		var o: Rect2 = c.get_global_rect()
		var d := o.get_center() - r.get_center()
		var va := d.dot(Vector2(v))
		var hueco := (o.position.x - r.end.x if v.x > 0 else r.position.x - o.end.x) if v.x != 0 else (o.position.y - r.end.y if v.y > 0 else r.position.y - o.end.y)
		if va <= 1.0 or hueco < -4.0:
			continue
		var cruce := maxf(0.0, maxf(o.position.y - r.end.y, r.position.y - o.end.y) if v.x != 0 else maxf(o.position.x - r.end.x, r.position.x - o.end.x))
		var lado := absf(d.y if v.x != 0 else d.x)
		var nota := va + cruce * 4.0 + lado * 0.6
		if nota < menor:
			menor = nota
			mejor = c
	if mejor:
		mejor.grab_focus()
		_son("equipo/tela", -22.0, 1.7)


# ---------------------------------------------------------------- la ficha

func _mostrar_ficha() -> void:
	var id := _actual()
	var c := _cosa(id)
	var tipo: String = c["tipo"]
	var l := []
	var extra := []
	var titulo := ""
	var rotulo := ""
	var frase := ""
	match c["clase"]:
		"prenda":
			var lugar: String = Objetos.OBJETOS[tipo]["prenda"][0]
			var ya := puesto(lugar)
			titulo = Objetos.OBJETOS[tipo]["nombre"]
			rotulo = _rotulo_de(lugar) + (" · WEARING" if ya == tipo else (" · VS %s" % Objetos.OBJETOS[ya]["nombre"].to_upper() if ya != "" else ""))
			frase = Ficha.frase(tipo)
			l = Ficha.prenda(_mundo(), tipo, ya)
			extra = Ficha.avisos(_mundo(), tipo, ya == tipo)
		"arma":
			var contra := _rival(tipo)
			titulo = fachada.nombre_de(tipo)
			rotulo = ("GUN" if Armas.es_fuego(tipo) else ("THROWN" if Armas.TIRAR.has(tipo) else "MELEE")) + (" · IN HAND" if fachada.en_mano() == tipo else "")
			if contra != "" and contra != tipo:
				rotulo += " · VS " + String(fachada.nombre_de(contra)).to_upper()
			frase = FRASES.get(tipo, Ficha.frase(tipo))
			l = Ficha.arma(tipo, contra)
			if tipo in fachada.SIEMPRE:
				extra.append("[color=%s]State property: weighs nothing, cannot be dropped.[/color]" % Ficha.ORO)
		"receta":
			var r: Dictionary = Recetas.RECETAS[int(tipo)]
			titulo = Objetos.OBJETOS[r["resultado"]]["nombre"] + (" ×%d" % r["cantidad"] if r["cantidad"] > 1 else "")
			rotulo = "RECIPE" + (" · WORKBENCH" if r.get("mesa", false) else "")
			frase = r["descripcion"]
			for t in r["ingredientes"]:
				var hay: int = mochila.cantidad(Objetos.OBJETOS[t]["nombre"])
				l.append("[color=%s]%s[/color]\t[color=%s]%d / %d[/color]" % [Ficha.TENUE, Objetos.OBJETOS[t]["nombre"], Ficha.VERDE if hay >= r["ingredientes"][t] else Ficha.ROJO, hay, r["ingredientes"][t]])
			if fachada.falta_mesa(int(tipo)):
				extra.append("[color=%s]Stand next to a workbench to make this.[/color]" % Ficha.ROJO)
		"objeto":
			titulo = Objetos.OBJETOS[tipo]["nombre"]
			rotulo = {"medicinas": "MEDICINE", "comida": "FOOD & DRINK", "materiales": "MATERIAL", "municion": "AMMUNITION"}.get(clase_de(tipo), "PERSONAL EFFECTS")
			for grupo in Objetos.categorias(tipo):
				rotulo += " · " + Objetos.CATEGORIAS.get(grupo, grupo.to_upper())
			frase = Ficha.frase(tipo)
			l = Ficha.objeto(_mundo(), tipo)
			var nota: String = nota_de.call(tipo) if nota_de.is_valid() else ""
			if nota != "":
				extra.append("[color=%s]%s[/color]" % [Ficha.ORO, nota.capitalize() if nota.length() < 3 else nota[0].to_upper() + nota.substr(1)])
		"vacia":
			titulo = "Nothing here"
			rotulo = _rotulo_de(tipo)
			frase = "An empty slot is a statement of equality."
	_tipo.text = rotulo
	_nombre.text = titulo
	_frase.text = frase
	_frase.visible = frase != ""
	var filas := l.map(func(t): return "[cell]%s  [/cell][cell]%s[/cell]" % [t.get_slice("\t", 0), t.get_slice("\t", 1)])
	_datos.text = ("[table=2]%s[/table]" % "".join(filas) if not filas.is_empty() else "") + ("\n" + "\n".join(extra) if not extra.is_empty() else "")
	var acciones := _acciones_de(id)
	var caja: Control = _hoja.get_node("caja")
	caja.position = Vector2(16, 176)
	caja.size = Vector2(_hoja.size.x - 32.0, 0)
	var n := mini(acciones.size(), _botones.size())
	for i in _botones.size():
		var b: Control = _botones[i]
		b.visible = i < n
		if b.visible:
			b.principal = i == 0 and not acciones[i].get("peligro", false)
			b.peligro = acciones[i].get("peligro", false)
			b.poner(acciones[i]["texto"], _tecla(acciones[i].get("tecla", "")))
			b.size = Vector2(_hoja.size.x - 28.0, 32)
			b.position = _hoja.position + Vector2(14, _hoja.size.y - 14.0 - (n - i) * 38.0 + 6.0)
	_hoja.queue_redraw()


func _rotulo_de(lugar: String) -> String:
	for l in LUGARES + RANURAS:
		if l[0] == lugar:
			return l[1]
	return ""


## Contra qué se compara un arma: la que ocupa su ranura.
func _rival(clave: String) -> String:
	for r in fachada.ranuras_de(clave):
		if fachada.ranuras[r] != "" and fachada.ranuras[r] != clave and fachada.ranura_de(clave) == "":
			return fachada.ranuras[r]
	return ""


# ---------------------------------------------------------------- dibujos

func _dibujar_fondo() -> void:
	var t := _fondo.size
	_fondo.draw_rect(Rect2(Vector2.ZERO, t), Color(G.FONDO, 0.985))
	if _marco.size == Vector2.ZERO:
		return
	# la cartilla abierta sobre la mesa: papel, doble filete rojo y la banda del título
	var hoja := Rect2(_marco.position.x - 16, 8, _marco.size.x + 32, t.y - 14)
	_fondo.draw_rect(Rect2(hoja.position + Vector2(5, 6), hoja.size), Color(0, 0, 0, 0.4))
	_fondo.draw_rect(hoja, G.PAPEL)
	for i in 7:   # manchas de té y de dedos: siempre las mismas
		var p := hoja.position + hoja.size * Vector2(G.Estilo.azar(i * 3.1), G.Estilo.azar(i * 7.7 + 2.0))
		var radio := 30.0 + 70.0 * G.Estilo.azar(i + 0.5)
		if hoja.grow(-radio).has_point(p):
			_fondo.draw_circle(p, radio, Color(0.55, 0.42, 0.22, 0.045))
	_fondo.draw_rect(hoja.grow(-5), G.SELLO, false, 1.5)
	_fondo.draw_rect(Rect2(hoja.position + Vector2(5, 5), Vector2(hoja.size.x - 10, 49)), G.ROJO)
	# el sol del porvenir, detrás del personaje
	var caja := Rect2(visor.position, visor.size)
	_fondo.draw_style_box(G.caja(Color(0.15, 0.062, 0.045), G.TINTA, 1, 0), caja)
	var c := caja.get_center() + Vector2(0, caja.size.y * 0.02)
	for i in 24:
		var a := TAU * i / 24.0
		var b := a + TAU / 48.0
		_fondo.draw_colored_polygon(PackedVector2Array([c, _borde(c, a, caja), _borde(c, b, caja)]), Color(0.52, 0.1, 0.065, 0.42))
	for i in 5:
		_fondo.draw_circle(c, caja.size.x * (0.44 - i * 0.05), Color(0.95, 0.55, 0.25, 0.035))
	G.escribir(_fondo, G.letra(), _pista_visor(), caja.get_center().x, caja.end.y - 9, 11, Color(G.CREMA, 0.6), 0)
	# cabecera
	var x := _marco.position.x
	G.estrella(_fondo, Vector2(x + 14, 37), 14, G.CREMA)
	var w := G.escribir(_fondo, G.titulo(), "RATION BOOK", x + 38, 49, 32, G.CREMA)
	var quien: String = Red.nombre_propio() if Red.activa() else String(Ajustes.personaje.get("nombre", ""))
	G.escribir(_fondo, G.mano(), G.corto(G.mano(), "Bearer: " + (quien if quien != "" else "nobody in particular"), 16, _pestanas["WEAR"].position.x - x - w - 70), x + w + 54, 47, 17, Color(G.CREMA, 0.8))
	# lo vacío
	if _ids.is_empty() and pestana != "SKILLS":
		var r := Rect2(_soltar_lista.position, _soltar_lista.size)
		var frases := {"WEAR": "Nothing to wear.", "WEAPONS": "Nothing here. Talk to them.", "BACKPACK": "Nothing. As promised.", "CRAFT": "Nothing you can make right now.", "STATUS": "No food, no medicine. Stay healthy."}
		G.escribir(_fondo, G.mano(), frases[pestana], r.get_center().x, r.position.y + minf(120.0, r.size.y * 0.5), 20, G.TENUE, 0)
	# pie: la nota, o las teclas
	var y := _fondo.size.y - 21.0
	if _nota_t > 0.0:
		G.estrella(_fondo, Vector2(x + 8, y - 5), 7, G.SELLO)
		G.escribir(_fondo, G.letra(), G.corto(G.letra(), _nota, 15, _marco.size.x - 30), x + 24, y, 15, Color(G.SELLO, clampf(_nota_t / 0.4, 0.0, 1.0)))
		return
	var mando: bool = Ajustes.usando_mando
	for p in [["L stick" if mando else "Arrows", "Select"], [_tecla("inv_usar"), "Main action"], ["□" if mando else "X", "Options"], [_tecla("inv_tirar"), "Drop"],
			["L1 R1" if mando else "1-%d" % (PESTANAS.size() if _con_habilidades() else PESTANAS.size() - 1), "Tabs"], [_tecla("inventario"), "Close"]]:
		x += G.tecla(_fondo, p[0], x, y - 5) + 7.0
		x += G.escribir(_fondo, G.letra(), p[1], x, y, 13, G.TENUE) + 20.0
	if not mando:
		G.escribir(_fondo, G.letra(), "Drag, double-click or right-click anything", _marco.end.x, y, 13, G.APAGADO, 1)


func _pista_visor() -> String:
	return "R stick: turn and zoom" if Ajustes.usando_mando else "Drag to turn · wheel to zoom"


## Dónde corta el rayo de ese ángulo el borde del marco.
func _borde(c: Vector2, a: float, r: Rect2) -> Vector2:
	var v := Vector2(cos(a), sin(a))
	var k := INF
	if absf(v.x) > 0.001:
		k = minf(k, ((r.end.x - 1.0 if v.x > 0 else r.position.x + 1.0) - c.x) / v.x)
	if absf(v.y) > 0.001:
		k = minf(k, ((r.end.y - 1.0 if v.y > 0 else r.position.y + 1.0) - c.y) / v.y)
	return c + v * k


func _dibujar_resumen() -> void:
	var s := _resumen.size
	_resumen.draw_style_box(G.caja(G.PANEL, Color.TRANSPARENT, 0, 0), Rect2(Vector2.ZERO, s))
	if mochila == null:
		return
	var equipo: Node = _mundo().modulo("equipo")
	var peso: float = mochila.peso_total()
	var tope: float = mochila.peso_maximo()
	var pecho := puesto("pecho")
	var cabeza := puesto("sombrero")
	var para := 0.0
	if equipo:
		para = 0.6 * float(equipo.de(pecho).get("golpe", 0.0) if pecho != "" else 0.0) + 0.4 * float(equipo.de(cabeza).get("golpe", 0.0) if cabeza != "" else 0.0)
	var abrigo: float = _ropero().abrigo() if _ropero() else 0.0
	var datos := [["WEIGHT", "%.1f / %d kg" % [peso, roundi(tope)] + (" (%.1f water)" % mochila.agua if mochila.agua >= 0.1 else ""), G.PEOR if peso > tope * 0.9 else G.TINTA], ["SLOTS", "%d / %d" % [mochila.huecos_usados(), mochila.HUECOS], G.PEOR if mochila.huecos_usados() >= mochila.HUECOS else G.TINTA],
		["WARMTH", "+%d°" % roundi(abrigo), G.TINTA], ["ARMOR", "%d%%" % roundi(para * 100.0), G.TINTA]]
	if mochila.infinito:
		datos[0][1] = "unlimited"
		datos[1][1] = "∞"
	var x := 14.0
	var total := 0.0
	for d in datos:
		total += _medir(d[0], 11) + 7.0 + _medir(d[1], 14)
	var aire := (s.x - 28.0 - total) / 3.0
	for d in datos:
		x += G.escribir(_resumen, G.letra(), d[0], x, 22, 11, G.TENUE) + 7.0
		x += G.escribir(_resumen, G.letra(), d[1], x, 22.5, 14, d[2]) + aire


func _medir(texto: String, tam: int) -> float:
	return G.letra().get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x


func _dibujar_hoja() -> void:
	_hoja.draw_style_box(G.caja(G.PANEL, G.BORDE, 1, 0), Rect2(Vector2.ZERO, _hoja.size))
	var r := Rect2(14, 14, _hoja.size.x - 28, 150)
	var c := _cosa(_actual())
	_hoja.draw_rect(r, G.HUECO if c["clase"] == "vacia" else G.FOTO)
	var tipo: String = c["tipo"]
	if c["clase"] == "receta":
		tipo = Recetas.RECETAS[int(tipo)]["resultado"]
	var icono: Texture2D = null
	var tinte := Color.WHITE
	if c["clase"] == "vacia":
		for l in LUGARES + RANURAS:
			if l[0] == tipo:
				icono = _silueta(l[2])
		tinte = Color(0.36, 0.28, 0.18, 0.3)
	else:
		icono = _icono(tipo)
	_hoja.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if icono and icono.get_width() <= 64 else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if c["clase"] != "vacia":
		G.halo(_hoja, Rect2(r.get_center() - Vector2(r.size.x * 0.5, r.size.y * 0.5), r.size), 0.34)
	G.icono(_hoja, icono, r.grow(-10), tinte)
	if c["clase"] == "arma" and _balas(tipo) != "":
		G.escribir(_hoja, G.letra(), _balas(tipo), r.end.x - 8, r.end.y - 9, 18, G.CREMA, 1)
	var equipo: Node = _mundo().modulo("equipo")
	if c["clase"] == "prenda" and equipo and equipo.estado(tipo) >= 0.0:
		var e: float = equipo.estado(tipo)
		G.escribir(_hoja, G.letra(), "%d%%" % roundi(e * 100.0), r.end.x - 8, r.end.y - 10, 13, G.CREMA, 1)
		G.barra(_hoja, Rect2(r.position.x + 1, r.end.y - 4, r.size.x - 2, 3), e, G.MEJOR if e > 0.6 else (G.REGULAR if e > 0.3 else G.PEOR))


func _dibujar_papelera() -> void:
	_papelera.draw_style_box(G.caja(Color(0.3, 0.07, 0.05, 0.97), G.PEOR, 2, 0), Rect2(Vector2.ZERO, _papelera.size))
	G.escribir(_papelera, G.titulo(), "DROP HERE TO THROW AWAY", _papelera.size.x * 0.5, 37, 22, G.CREMA, 0)


func _males() -> Array:
	var tiendas: Node = _mundo().modulo("tiendas")
	var cuerpo: Node = tiendas.get("cuerpo") if tiendas else null
	var l := []
	if cuerpo:
		for f in cuerpo.FICHAS:
			if cuerpo.tiene(f[0]):
				l.append([f[1], f[2], Color(f[3]).darkened(0.15)])
	var frio: Node = _mundo().modulo("frio")
	if frio and frio.nivel() > 0:
		l.append([["", "Cold", "Freezing", "Frozen"][frio.nivel()], "find a fire or a coat", Color(0.2, 0.42, 0.66)])
	var empapado: Node = _mundo().modulo("empapado")
	if empapado:
		for m in empapado.males():
			l.append([m[0], m[1], Color("4a6a86")])
	return l


func _alto_estado() -> float:
	return 7 * 31.0 + 14.0 + 34.0 + maxf(1.0, _males().size()) * 24.0 + 40.0


func _dibujar_estado() -> void:
	var s := _estado.size
	if _supervivencia == null:
		return
	_estado.draw_style_box(G.caja(G.PANEL, Color.TRANSPARENT, 0, 0), Rect2(0, 0, s.x, s.y - 34))
	var frio: Node = _mundo().modulo("frio")
	var filas := []
	for b in [["salud", "HEALTH", Color("a8261c")], ["hambre", "FOOD", Color("b8791c")], ["sed", "WATER", Color("2f6690")], ["energia", "ENERGY", Color("8a7a1e")]]:
		var maximo: float = _supervivencia.tope(b[0])
		filas.append([b[1], _supervivencia.get(b[0]) / maximo, b[2], ("%d" if maximo <= 100.0 else "%d / {0}".format([roundi(maximo)])) % roundi(_supervivencia.get(b[0]))])
	filas.append(["BODY HEAT", (frio.calor / 100.0) if frio else 1.0, Color("b0522a"), "%d° outside" % roundi(frio.grados) if frio else ""])
	filas.append(["RADIATION", _supervivencia.radiacion / 100.0, Color("56762a"), "%d" % roundi(_supervivencia.radiacion)])
	filas.append(["WETNESS", _supervivencia.mojado, Color("4a6a86"), "%d%%" % roundi(_supervivencia.mojado * 100.0)])
	var y := 27.0
	for f in filas:
		G.escribir(_estado, G.letra(), f[0], 14, y, 13, G.TENUE)
		G.barra(_estado, Rect2(106, y - 9, s.x - 106 - 92, 9), f[1], f[2])
		G.escribir(_estado, G.letra(), f[3], s.x - 14, y, 13, G.TINTA, 1)
		y += 31.0
	_estado.draw_rect(Rect2(14, y - 14, s.x - 28, 1), G.BORDE)
	y += 10.0
	var males := _males()
	if males.is_empty():
		G.escribir(_estado, G.mano(), "No complaints on file. Complaints are not filed.", 14, y + 2, 17, G.TENUE)
	for m in males:
		_estado.draw_circle(Vector2(20, y - 4), 5, m[2])
		var w := G.escribir(_estado, G.letra(), m[0], 34, y, 14, G.TINTA)
		G.escribir(_estado, G.letra(), m[1], 34 + w + 10, y, 12, G.TENUE)
		y += 24.0
	G.escribir(_estado, G.letra(), "WITHIN REACH", 2, s.y - 8, 13, G.SELLO)


# ---------------------------------------------------------------- habilidades y cómo estás (HA-02)

func _con_habilidades() -> bool:
	return Fisica.on("habilidades") and _mundo().modulo("habilidades") != null


## La frase arriba y, abajo, lo que dura un rato con lo que le queda.
func _dibujar_como() -> void:
	if not _con_habilidades() or _supervivencia == null:
		return
	var m: Node = _mundo().modulo("habilidades")
	var s := _como.size
	var f := G.mano()
	var frase: String = m.frase()
	var alto := f.get_multiline_string_size(frase, HORIZONTAL_ALIGNMENT_CENTER, s.x - 24, 18).y
	_como.draw_rect(Rect2(1, 1, s.x - 2, alto + 12), Color(0.06, 0.035, 0.03, 0.62))
	_como.draw_multiline_string(f, Vector2(12, 6 + f.get_ascent(18)), frase, HORIZONTAL_ALIGNMENT_CENTER, s.x - 24, 18, -1, G.CREMA)
	var l: Array = m.momentaneos()
	if l.is_empty():
		return
	var y := s.y - 26.0 - l.size() * 20.0
	_como.draw_rect(Rect2(1, y - 4, s.x - 2, l.size() * 20.0 + 6), Color(0.06, 0.035, 0.03, 0.72))
	for e in l:
		var color := Color("9cc46a") if e[3] else Color("ef7a5f")
		var w := G.escribir(_como, G.letra(), e[0], 10, y + 11, 13, color)
		var t := ceili(e[2])
		var wt := G.escribir(_como, G.letra(), "%d:%02d" % [t / 60, t % 60], s.x - 10, y + 11, 13, G.CREMA, 1)
		G.escribir(_como, G.letra(), G.corto(G.letra(), e[1], 11, s.x - w - wt - 36), 18 + w, y + 11, 11, Color(G.CREMA, 0.65))
		y += 20.0


## Cada habilidad: nivel, cuánto falta, cómo se aprende y "original → lograda".
func _dibujar_habilidades() -> void:
	var s := _habilidades.size
	var alto := (s.y - 6 * 6.0) / 7.0
	var y := 0.0
	for h in Habilidades.LISTA:
		var d: Dictionary = Habilidades.LISTA[h]
		var n := Habilidades.nivel(h)
		_habilidades.draw_style_box(G.caja(G.PANEL, Color.TRANSPARENT, 0, 0), Rect2(0, y, s.x, alto))
		var w := G.escribir(_habilidades, G.titulo(), d["nombre"].to_upper(), 12, y + 23, 19, G.TINTA)
		G.escribir(_habilidades, G.letra(), G.corto(G.letra(), d["como"], 11, s.x - w - 80), 20 + w, y + 22, 11, G.TENUE)
		G.escribir(_habilidades, G.titulo(), "MAX" if n >= Habilidades.TOPE else str(n), s.x - 12, y + 24, 21, G.SELLO if n > 0 else G.TENUE, 1)
		G.barra(_habilidades, Rect2(12, y + 32, s.x - 24, 5), 1.0 if n >= Habilidades.TOPE else float(Habilidades.puntos.get(h, 0.0)) / Habilidades.pide(h), G.SELLO)
		_cuentas(Habilidades.cuentas(h), y + alto - 13)
		y += alto + 6.0
	# el cuerpo: lo que comiste
	_habilidades.draw_style_box(G.caja(G.PANEL, Color.TRANSPARENT, 0, 0), Rect2(0, y, s.x, alto))
	var w := G.escribir(_habilidades, G.titulo(), "BODY", 12, y + 23, 19, G.TINTA)
	G.escribir(_habilidades, G.letra(), "eat when full to grow · run to shrink", 20 + w, y + 22, 11, G.TENUE)
	G.escribir(_habilidades, G.letra(), Habilidades.talle(), s.x - 12, y + 22, 13, G.SELLO, 1)
	G.barra(_habilidades, Rect2(12, y + 32, s.x - 24, 5), Habilidades.panza, Color("b8791c"))
	var filas := []
	for c in [["Run", "correr"], ["Punch", "golpe"], ["Pain", "dano"]]:
		var x: float = 1.0 + Habilidades.PANZA[c[1]] * Habilidades.panza
		filas.append([c[0], "100%", "%d%%" % roundi(x * 100.0), roundi(x * 100.0) != 100, c[1] == "correr"])
	_cuentas(filas, y + alto - 13)


func _cuentas(filas: Array, y: float) -> void:
	var x := 12.0
	for c in filas:
		x += G.escribir(_habilidades, G.letra(), c[0], x, y, 12, G.TENUE) + 6.0
		x += G.escribir(_habilidades, G.letra(), c[1], x, y, 12, G.TENUE if c[3] else G.TINTA)
		if c[3]:
			x += G.escribir(_habilidades, G.letra(), "→", x + 2.0, y, 12, G.TENUE) + 4.0
			x += G.escribir(_habilidades, G.letra(), c[2], x, y, 13, G.PEOR if c.size() > 4 and c[4] else G.MEJOR)
		x += 9.0


# ---------------------------------------------------------------- lo que pide la fachada

func mostrar_nota(texto: String) -> void:
	_nota = texto
	_nota_t = 3.5
	_fondo.queue_redraw()


func elegir_receta(indice: int) -> void:
	if pestana != "CRAFT":
		var antes := _anterior
		ir_a("CRAFT")
		_anterior = antes
	filtro["CRAFT"] = 0
	_colocar_lista()
	elegida = "c:%d" % indice if indice > 0 else ""
	_refrescar(true)


func elegir_receta_de_mesa() -> void:
	for i in Recetas.RECETAS.size():
		if Recetas.RECETAS[i].get("mesa", false):
			elegir_receta(i)
			return


func _son(cual: String, db: float, tono: float) -> void:
	if _mundo().has_method("sonar_mano"):
		_mundo().sonar_mano(cual, db, tono)

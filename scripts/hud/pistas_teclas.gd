extends Control
## PISTAS DE TECLAS (hints dinámicos) del HUD nuevo.
## En vez de una lista enorme de teclas, abajo en el centro salen, muy chiquitas, SOLO las teclas
## que sirven ahora mismo: junto a una puerta "[E] Open door", en el coche "[E] Get out", etc.
##
## Cómo se usa (desde el mundo, cada fotograma, o cuando cambie lo que hay alrededor):
##     hud.pistas.poner([
##         {accion = "interactuar", texto = "Open door"},
##         {accion = "reparar", texto = "Fix", detalle = "1 scrap, 2 rag"},
##         {accion = "@acelerar", texto = "Drive", aprender = "conducir"},
##     ])
##   - accion: el nombre de la acción del InputMap ("interactuar", "vista"...). La tecla que se
##     dibuja sale de ahí (y, si se está jugando con el mando, el botón del mando). También vale
##     una acción "compuesta" que empieza por @ (ver COMPUESTAS): @mover, @acelerar, @girar, @raton.
##   - texto: el verbo, corto ("Open door"). En INGLÉS (es lo que ve el jugador).
##   - detalle (opcional): más tenue y pequeño ("takes 5 s · noisy · +5 wood").
##   - aprender (opcional): es una LECCIÓN. Solo sale las primeras veces (VECES_LECCION veces, unos
##     SEGUNDOS_LECCION segundos cada vez, menos si ya la usas) y después nunca más. Lo aprendido
##     se guarda en user://pistas.cfg (no en la partida).
## Si un fotograma nadie llama a poner(), las pistas se van solas (con un fundido).
## Salen como mucho MAXIMO a la vez, en el orden en que vienen (la primera es la más importante).
##
## Rendimiento: no se crea ningún nodo ni ningún StyleBox. Todo se dibuja en _draw(), y solo se
## vuelve a dibujar cuando la lista cambia o mientras dura un fundido.

const Estilo = preload("res://scripts/hud/estilo_papel.gd")

const MAXIMO := 5
const VECES_LECCION := 3  # cuántas veces se enseña una lección antes de darla por aprendida
const SEGUNDOS_LECCION := 8.0  # cuánto se ve cada vez
const SEGUNDOS_IRSE := 0.22  # fundido de salida de una pista (más rápido que el del HUD)
const ARCHIVO := "user://pistas.cfg"
const ARCHIVO_PRUEBA := "user://pistas_prueba.cfg"  # las pruebas no tocan las pistas del jugador

## Altura (desde el borde de abajo de la pantalla) de la línea de las pistas. El HUD la puede cambiar.
var margen_abajo := 110.0

## Acciones compuestas: varias teclas en una sola "tecla" dibujada.
## "acciones": las del InputMap (para sacar las teclas y para saber si el jugador ya las usa).
## "mando": lo que se dibuja con el mando. "teclado" (opcional): texto fijo con el teclado.
const COMPUESTAS := {
	"@mover": {"acciones": ["mover_arriba", "mover_izquierda", "mover_abajo", "mover_derecha"], "mando": "L-stick"},
	"@acelerar": {"acciones": ["mover_arriba", "mover_abajo"], "mando": "L-stick"},
	"@girar": {"acciones": ["mover_izquierda", "mover_derecha"], "mando": "L-stick"},
	"@heli_altura": {"acciones": ["mover_arriba", "mover_abajo"], "mando": "R2/L2"},
	"@heli_giro": {"acciones": ["mover_izquierda", "mover_derecha"], "mando": "L1/R1"},
	"@heli_inclinar": {"acciones": [], "teclado": "Arrows", "mando": "L-stick"},
	"@raton": {"acciones": [], "teclado": "Mouse", "mando": "R-stick"},
}

## Botones del mando: o un texto ("L1") o una forma que se dibuja (cruz, círculo...).
const BOTONES_MANDO := {
	JOY_BUTTON_A: "cruz", JOY_BUTTON_B: "circulo", JOY_BUTTON_X: "cuadrado", JOY_BUTTON_Y: "triangulo",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "dpad_arriba", JOY_BUTTON_DPAD_DOWN: "dpad_abajo",
	JOY_BUTTON_DPAD_LEFT: "dpad_izquierda", JOY_BUTTON_DPAD_RIGHT: "dpad_derecha",
	JOY_BUTTON_TOUCHPAD: "Pad", JOY_BUTTON_BACK: "Create", JOY_BUTTON_START: "Options",
}
const EJES_MANDO := {
	JOY_AXIS_TRIGGER_LEFT: "L2", JOY_AXIS_TRIGGER_RIGHT: "R2",
	JOY_AXIS_LEFT_X: "L-stick", JOY_AXIS_LEFT_Y: "L-stick",
	JOY_AXIS_RIGHT_X: "R-stick", JOY_AXIS_RIGHT_Y: "R-stick",
}
const FORMAS := ["cruz", "circulo", "cuadrado", "triangulo", "dpad_arriba", "dpad_abajo", "dpad_izquierda", "dpad_derecha"]

const ALTO_TAPA := 20.0  # alto de la "tecla" dibujada
const ALTO_FILA := 28.0  # alto de la mancha de cada pista
const SEPARACION := 10.0  # entre pista y pista

# Lo que declaró el mundo y en qué fotograma
var _declarada: Array = []
var _fotograma_puesto := -10
var _cambio := true
var _mando_antes := false
var _vigente_antes := false

# Las pistas que se están dibujando. Cada una es un diccionario:
#   clave, accion, texto, detalle, alfa, meta (1 = quiere verse, 0 = se va), x, x_meta, ancho,
#   tapa (texto o forma), ancho_tapa, ancho_texto
var _items: Array = []

# Lecciones
var _veces := {}  # lección → veces que ya se enseñó (se guarda en ARCHIVO)
var _tiempo_leccion := {}  # lección → segundos que lleva en pantalla esta vez
var _ultima_vez := {}  # lección → instante en que se pidió por última vez
var _acabadas := {}  # lecciones que ya se enseñaron esta vez (no vuelven hasta que dejen de pedirse)
var _reloj := 0.0

var _fuente: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuente = Estilo.fuente(Estilo.FUENTE_HUD)
	_cargar()
	resized.connect(queue_redraw)


## El mundo dice qué pistas tocan ahora (ver arriba). Se puede llamar cada fotograma: si la lista
## es la misma de antes, no se hace nada.
func poner(lista: Array) -> void:
	_fotograma_puesto = Engine.get_process_frames()
	if lista != _declarada:
		_declarada = lista
		_cambio = true


## Quita todas las pistas (con fundido).
func quitar() -> void:
	poner([])


## Para probar: olvida todo lo aprendido (las lecciones vuelven a salir).
func olvidar_lecciones() -> void:
	_veces.clear()
	_acabadas.clear()
	_tiempo_leccion.clear()
	_guardar()
	_cambio = true


func _process(delta: float) -> void:
	_reloj += delta
	# Si el mundo dejó de declarar pistas (una ventana abierta, una animación...), se van.
	# (Se acepta el fotograma anterior: el mundo puede procesarse antes o después que este nodo.)
	var vigente := Engine.get_process_frames() - _fotograma_puesto <= 1
	var lista: Array = _declarada if vigente else []
	if vigente != _vigente_antes:
		_vigente_antes = vigente
		_cambio = true
	if Ajustes.usando_mando != _mando_antes:
		_mando_antes = Ajustes.usando_mando
		_cambio = true
	if _seguir_lecciones(lista, delta):
		_cambio = true
	if _cambio:
		_cambio = false
		_rehacer(lista)
	_animar(delta)


# ---------------------------------------------------------------- lecciones

## Lleva la cuenta de las lecciones. Devuelve true si alguna ha cambiado (sale o se va).
func _seguir_lecciones(lista: Array, delta: float) -> bool:
	var cambio := false
	var vistas := {}
	for p in lista:
		var l: String = p.get("aprender", "")
		if l == "" or vistas.has(l):
			continue
		vistas[l] = true
		_ultima_vez[l] = _reloj
		if _veces.get(l, 0) >= VECES_LECCION or _acabadas.has(l):
			continue
		var t: float = _tiempo_leccion.get(l, 0.0) + delta
		# Si ya está usando lo que se le enseña, la lección se acorta
		if t > 1.5 and t < SEGUNDOS_LECCION - 1.5 and _esta_usando(p.get("accion", "")):
			t = SEGUNDOS_LECCION - 1.5
		_tiempo_leccion[l] = t
		if t >= SEGUNDOS_LECCION:
			_acabar_leccion(l)
			cambio = true
	# Lecciones que ya no se piden: si se vieron un rato, cuentan como una vez
	for l in _tiempo_leccion.keys():
		if _reloj - _ultima_vez.get(l, 0.0) > 1.5:
			if not _acabadas.has(l) and _tiempo_leccion[l] > 2.0:
				_veces[l] = _veces.get(l, 0) + 1
				_guardar()
			_tiempo_leccion.erase(l)
			_acabadas.erase(l)
	for l in _acabadas.keys():
		if _reloj - _ultima_vez.get(l, 0.0) > 1.5:
			_acabadas.erase(l)
	return cambio


func _acabar_leccion(l: String) -> void:
	_acabadas[l] = true
	_veces[l] = _veces.get(l, 0) + 1
	_guardar()


func _leccion_visible(l: String) -> bool:
	return l == "" or (_veces.get(l, 0) < VECES_LECCION and not _acabadas.has(l))


func _esta_usando(accion: String) -> bool:
	var acciones: Array = COMPUESTAS[accion]["acciones"] if COMPUESTAS.has(accion) else [accion]
	for a in acciones:
		if InputMap.has_action(a) and Input.is_action_pressed(a):
			return true
	return false


func _cargar() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_archivo()) != OK:
		return
	for l in cfg.get_section_keys("aprendido") if cfg.has_section("aprendido") else []:
		_veces[l] = int(cfg.get_value("aprendido", l, 0))


func _guardar() -> void:
	var cfg := ConfigFile.new()
	for l in _veces:
		cfg.set_value("aprendido", l, _veces[l])
	cfg.save(_archivo())


# ---------------------------------------------------------------- colocar y animar

## La lista ha cambiado: decide qué pistas se ven y dónde (no se crea ningún nodo).
func _rehacer(lista: Array) -> void:
	var nuevas: Array = []
	for p in lista:
		if nuevas.size() >= MAXIMO:
			break
		if not _leccion_visible(p.get("aprender", "")):
			continue
		nuevas.append(p)
	var claves := {}
	for p in nuevas:
		claves[String(p.get("accion", "")) + "|" + String(p.get("texto", ""))] = p
	# Las que ya no tocan se van (se quedan en su sitio mientras se apagan)
	for it in _items:
		if not claves.has(it.clave):
			it.meta = 0.0
	# Las que siguen o llegan
	var orden: Array = []
	for p in nuevas:
		var clave: String = String(p.get("accion", "")) + "|" + String(p.get("texto", ""))
		var it: Dictionary = {}
		for viejo in _items:
			if viejo.clave == clave:
				it = viejo
		if it.is_empty():
			it = {"clave": clave, "alfa": 0.0, "x": 0.0, "nuevo": true}
			_items.append(it)
		it.meta = 1.0
		it.accion = p.get("accion", "")
		it.texto = p.get("texto", "")
		it.detalle = p.get("detalle", "")
		_medir(it)
		orden.append(it)
	# En fila, centradas
	var total := 0.0
	for it in orden:
		total += it.ancho
	total += SEPARACION * maxf(orden.size() - 1, 0)
	var x := -total / 2.0
	for it in orden:
		it.x_meta = x
		if it.nuevo:
			it.nuevo = false
			it.x = x  # la nueva aparece ya en su sitio
		x += it.ancho + SEPARACION
	queue_redraw()


## Calcula la tecla que se dibuja y lo que mide la pista.
func _medir(it: Dictionary) -> void:
	it.tapa = tecla_de(it.accion)
	var tam := Estilo.TAM_HINT
	if it.tapa in FORMAS:
		it.ancho_tapa = ALTO_TAPA
	else:
		it.ancho_tapa = maxf(ALTO_TAPA, _fuente.get_string_size(it.tapa, HORIZONTAL_ALIGNMENT_LEFT, -1, tam - 3).x + 10.0)
	it.ancho_texto = _fuente.get_string_size(it.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	it.ancho_detalle = 0.0 if it.detalle == "" else _fuente.get_string_size(it.detalle, HORIZONTAL_ALIGNMENT_LEFT, -1, tam - 3).x
	it.ancho = 6.0 + it.ancho_tapa + 7.0 + it.ancho_texto + (0.0 if it.detalle == "" else 7.0 + it.ancho_detalle) + 10.0


func _animar(delta: float) -> void:
	var mueve := false
	var borrar := []
	for it in _items:
		var velocidad := 1.0 / (Estilo.SEGUNDOS_APARECER if it.meta > it.alfa else SEGUNDOS_IRSE)
		if it.alfa != it.meta:
			it.alfa = move_toward(it.alfa, it.meta, velocidad * delta)
			mueve = true
		if it.meta > 0.0 and absf(it.x - it.x_meta) > 0.3:
			it.x = lerpf(it.x, it.x_meta, minf(1.0, delta * 14.0))
			mueve = true
		elif it.meta > 0.0:
			it.x = it.x_meta
		if it.meta == 0.0 and it.alfa <= 0.0:
			borrar.append(it)
	for it in borrar:
		_items.erase(it)
	if mueve or not borrar.is_empty():
		queue_redraw()


# ---------------------------------------------------------------- qué tecla es

## El texto de la tecla de una acción ("E", "Space", "WASD") o, con el mando, su botón
## ("L1", "R2") o el nombre de una forma que se dibuja ("cruz", "dpad_arriba"...).
static func tecla_de(accion: String) -> String:
	var mando: bool = Ajustes.usando_mando
	if COMPUESTAS.has(accion):
		var c: Dictionary = COMPUESTAS[accion]
		if mando:
			return c["mando"]
		if c.has("teclado"):
			return c["teclado"]
		var teclas := []
		for a in c["acciones"]:
			teclas.append(_tecla_teclado(a))
		return "".join(teclas) if teclas.size() >= 4 else "/".join(teclas)
	if not InputMap.has_action(accion):
		return accion
	if mando:
		for e in InputMap.action_get_events(accion):
			if e is InputEventJoypadButton and BOTONES_MANDO.has(e.button_index):
				return BOTONES_MANDO[e.button_index]
			if e is InputEventJoypadMotion and EJES_MANDO.has(e.axis):
				return EJES_MANDO[e.axis]
	return _tecla_teclado(accion)


## La primera tecla del teclado de una acción, con su nombre corto.
static func _tecla_teclado(accion: String) -> String:
	if not InputMap.has_action(accion):
		return "?"
	for e in InputMap.action_get_events(accion):
		if e is InputEventKey:
			var codigo: int = e.keycode
			if e.physical_keycode != KEY_NONE and DisplayServer.get_name() != "headless":
				# La tecla física, con la letra que tiene en el teclado de este ordenador
				codigo = DisplayServer.keyboard_get_keycode_from_physical(e.physical_keycode)
			if codigo == KEY_NONE:
				codigo = e.physical_keycode
			var nombre := OS.get_keycode_string(codigo)
			match nombre:
				"Escape": return "Esc"
				"Control": return "Ctrl"
			return nombre
		if e is InputEventMouseButton:
			return "Click" if e.button_index == MOUSE_BUTTON_LEFT else "R-click"
	return "?"


## Parte una frase de las de antes ("chop tree (takes 5 s · gives 5 wood)") en verbo y detalle.
## Para las cosas que todavía no tienen pistas_accion().
static func desde_frase(accion: String, frase: String) -> Dictionary:
	var verbo := frase
	var detalle := ""
	var corte := frase.find("  ·  ")
	if corte >= 0:
		detalle = frase.substr(corte + 5).strip_edges()
		verbo = frase.substr(0, corte)
	var parentesis := verbo.find(" (")
	if parentesis >= 0 and verbo.ends_with(")"):
		var dentro := verbo.substr(parentesis + 2, verbo.length() - parentesis - 3)
		detalle = dentro if detalle == "" else dentro + " · " + detalle
		verbo = verbo.substr(0, parentesis)
	verbo = verbo.strip_edges()
	if verbo != "":
		verbo = verbo[0].to_upper() + verbo.substr(1)
	return {"accion": accion, "texto": verbo, "detalle": detalle}


# ---------------------------------------------------------------- dibujo

func _draw() -> void:
	if _items.is_empty():
		return
	var y := size.y - margen_abajo  # la línea de abajo de las pistas
	var centro_x := size.x / 2.0
	var tam := Estilo.TAM_HINT
	for it in _items:
		var a: float = it.alfa
		if a <= 0.0:
			continue
		var x0: float = centro_x + it.x
		# Mancha suave detrás
		var fondo := Rect2(x0, y - ALTO_FILA, it.ancho, ALTO_FILA)
		draw_colored_polygon(Estilo.rect_redondo(fondo, ALTO_FILA / 2.0), _con_alfa(Estilo.MANCHA, a))
		# La tecla
		var tapa := Rect2(x0 + 6.0, y - (ALTO_FILA + ALTO_TAPA) / 2.0, it.ancho_tapa, ALTO_TAPA)
		_dibujar_tapa(tapa, it.tapa, a)
		# El verbo y el detalle
		var base := y - ALTO_FILA / 2.0 + tam * 0.36
		var tx: float = tapa.end.x + 7.0
		draw_string(_fuente, Vector2(tx, base), it.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, _con_alfa(Estilo.TINTA_CLARA, a))
		if it.detalle != "":
			draw_string(_fuente, Vector2(tx + it.ancho_texto + 7.0, base - 0.5), it.detalle, HORIZONTAL_ALIGNMENT_LEFT, -1, tam - 3, _con_alfa(Estilo.TINTA_TENUE, a))


## Dibuja una "tecla": cuadradito redondeado con la letra (o un botón redondo del mando con su forma).
func _dibujar_tapa(r: Rect2, tapa: String, a: float) -> void:
	var tinta := _con_alfa(Estilo.TINTA_CLARA, a * 0.9)
	var relleno := _con_alfa(Estilo.TINTA_CLARA, a * 0.12)
	var c := r.get_center()
	if tapa in FORMAS:
		# Botón redondo del mando
		var radio := r.size.y / 2.0
		draw_circle(c, radio, relleno)
		draw_arc(c, radio, 0.0, TAU, 20, tinta, 1.2, true)
		var s := radio * 0.45
		match tapa:
			"cruz":
				draw_line(c + Vector2(-s, -s), c + Vector2(s, s), tinta, 1.6, true)
				draw_line(c + Vector2(-s, s), c + Vector2(s, -s), tinta, 1.6, true)
			"circulo":
				draw_arc(c, s * 1.1, 0.0, TAU, 16, tinta, 1.5, true)
			"cuadrado":
				draw_rect(Rect2(c - Vector2(s, s), Vector2(s, s) * 2.0), tinta, false, 1.5)
			"triangulo":
				var t := PackedVector2Array([c + Vector2(0, -s * 1.15), c + Vector2(s * 1.1, s * 0.8), c + Vector2(-s * 1.1, s * 0.8), c + Vector2(0, -s * 1.15)])
				draw_polyline(t, tinta, 1.5, true)
			_:  # flechas de la cruceta
				var dir: Vector2 = {"dpad_arriba": Vector2.UP, "dpad_abajo": Vector2.DOWN, "dpad_izquierda": Vector2.LEFT, "dpad_derecha": Vector2.RIGHT}[tapa]
				var lado := dir.orthogonal()
				draw_colored_polygon(PackedVector2Array([c + dir * s * 1.2, c - dir * s * 0.7 + lado * s, c - dir * s * 0.7 - lado * s]), tinta)
		return
	# Tecla del teclado (o botón con nombre, como L1): con un filo abajo, como una tecla de verdad
	var forma := Estilo.rect_redondo(r, 4.0)
	draw_colored_polygon(forma, relleno)
	forma.append(forma[0])
	draw_polyline(forma, tinta, 1.2, true)
	draw_line(Vector2(r.position.x + 3.0, r.end.y + 1.5), Vector2(r.end.x - 3.0, r.end.y + 1.5), _con_alfa(Estilo.TINTA_CLARA, a * 0.35), 1.5)
	var tam := Estilo.TAM_HINT - 3
	var ancho := _fuente.get_string_size(tapa, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(_fuente, Vector2(c.x - ancho / 2.0, c.y + tam * 0.36), tapa, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, tinta)


static func _con_alfa(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * a)


func _archivo() -> String:
	return ARCHIVO_PRUEBA if preload("res://scripts/partida.gd").es_prueba() else ARCHIVO

extends Node2D
## Escena principal del prototipo.
## Construye el mapa a partir de un dibujo de texto (MAPA), coloca al jugador,
## los objetos que se pueden recoger y la interfaz (HUD).

const TILE := 32  # tamaño de cada casilla en píxeles

# Leyenda del mapa:
#   ' '  exterior (tierra / hierba)
#   '.'  suelo de la casa
#   '#'  pared (bloquea el paso y la luz)
#   'D'  puerta (se abre y se cierra con E)
#   'A'  armario, 'J' cajonera (se registran con E y dan objetos al azar)
#   'P'  posición inicial del jugador (sobre el camino)
#   ','  camino de tierra
#   'T'  árbol seco, 'b' arbusto, 'r' roca, 'X' coche abandonado (decoración del exterior)
#   'm' madera, 'c' clavos, 'l' lata de comida, 'a' botella de agua
const MAPA := [
	"                                 b           b ",
	"                                               ",
	" b   ###########################        T      ",
	"     #A.....J#J.......A#J.....A#               ",
	"   r #..m....#....l....#...c...#            b  ",
	"     #.......#.........#.......#               ",
	"     #.......#.........#.......#               ",
	"     ####D####.........###D#####    r          ",
	"     #....................a....#               ",
	" b   #.........................#           T   ",
	"     ####D####....m....###D#####               ",
	"     #.......#.........#.......#               ",
	"  T  #...l...#.........#...m...#   b           ",
	"     #J.....A#.........#A.....J#               ",
	"     #########.........#########      r      b ",
	"             #........J#                       ",
	"             #####D#####                       ",
	"        r         ,           b                ",
	"   b              P      r              X      ",
	"            b     ,               T            ",
	"                  ,        b                   ",
]

# Color general de la escena según la hora (negro = no se ve nada)
const COLOR_NOCHE := Color(0.035, 0.035, 0.05)
const COLOR_DIA := Color(0.95, 0.93, 0.86)
const TONO_ATARDECER := Color(1.0, 0.7, 0.5)  # tono anaranjado al amanecer y al anochecer

# Los datos de objetos y muebles están en la carpeta datos/
const DatosObjetos = preload("res://datos/objetos.gd")
const DatosMuebles = preload("res://datos/muebles.gd")
var OBJETOS: Dictionary = DatosObjetos.OBJETOS
var MUEBLES: Dictionary = DatosMuebles.MUEBLES

# Texturas (assets/tiles y assets/decoracion)
const TEX_SUELO := preload("res://assets/tiles/suelo_madera.png")  # 4 variantes
const TEX_TIERRA := preload("res://assets/tiles/tierra.png")  # 2 variantes
const TEX_HIERBA := preload("res://assets/tiles/hierba.png")
# Decoración: textura, forma de choque ("circulo" o "caja"), tamaño del choque,
# si tapa la luz y si se dibuja por encima del jugador (las ramas del árbol)
const DECORACION := {
	"T": {"textura": "res://assets/decoracion/arbol_seco.png", "choque": "circulo", "tam": Vector2(7, 7), "encima": true},
	"b": {"textura": "res://assets/decoracion/arbusto.png"},
	"r": {"textura": "res://assets/decoracion/roca.png", "choque": "circulo", "tam": Vector2(8, 8)},
	"X": {"textura": "res://assets/decoracion/coche.png", "choque": "caja", "tam": Vector2(58, 28), "tapa_luz": true},
}

# Escenas de las piezas del juego (se pueden abrir y cambiar en el editor)
const ESCENA_JUGADOR := preload("res://escenas/jugador.tscn")
const ESCENA_PARED := preload("res://escenas/pared.tscn")
const ESCENA_OBJETO := preload("res://escenas/objeto.tscn")
const ESCENA_PUERTA := preload("res://escenas/puerta.tscn")
const ESCENA_MUEBLE := preload("res://escenas/mueble.tscn")



var mochila: Node  # lo que llevas encima (ver scripts/mochila.gd)
var inventario := {}  # atajo a mochila.contenido: nombre -> cantidad
var etiqueta_hud: Label
var jugador: CharacterBody2D
var niebla: PointLight2D  # niebla de memoria: recuerda las zonas ya vistas
var oscuridad: CanvasModulate  # da el color general de la escena (día o noche)
var reloj: Node  # cuenta los días y la hora
var supervivencia: Node  # salud, hambre y sed
var etiqueta_reloj: Label
var ventana_inventario: CanvasLayer  # la ventana que se abre con Tab / I
var etiqueta_aviso: Label  # aviso del tipo "E: abrir puerta"
var cosa_cercana: Node2D = null  # lo que se usaría al pulsar E (puerta, objeto...)

var tiempo_mensaje := 0.0  # segundos que queda visible un mensaje especial
const DISTANCIA_USO := 40.0  # a cuántos píxeles hay que estar para usar algo
const RADIO_JUGADOR := 10.0


func _ready() -> void:
	randomize()  # que el botín de los muebles cambie en cada partida
	mochila = Node.new()
	mochila.set_script(load("res://scripts/mochila.gd"))
	add_child(mochila)
	inventario = mochila.contenido
	mochila.cambiada.connect(_actualizar_hud)
	_configurar_controles()

	reloj = Node.new()
	reloj.set_script(load("res://scripts/reloj.gd"))
	add_child(reloj)

	supervivencia = Node.new()
	supervivencia.set_script(load("res://scripts/supervivencia.gd"))
	add_child(supervivencia)
	reloj.tiempo_pasado.connect(supervivencia.avanzar)
	supervivencia.muerto.connect(_al_morir)

	oscuridad = CanvasModulate.new()
	oscuridad.color = COLOR_NOCHE
	add_child(oscuridad)

	_construir_mapa()
	_crear_hud()
	_actualizar_hud()

	ventana_inventario = CanvasLayer.new()
	ventana_inventario.set_script(load("res://scripts/ventana_inventario.gd"))
	add_child(ventana_inventario)
	ventana_inventario.configurar(mochila)
	ventana_inventario.objeto_pulsado.connect(consumir)
	ventana_inventario.objeto_soltado.connect(_tirar_al_suelo)


func _configurar_controles() -> void:
	var acciones := {
		"mover_arriba": [KEY_W, KEY_UP],
		"mover_abajo": [KEY_S, KEY_DOWN],
		"mover_izquierda": [KEY_A, KEY_LEFT],
		"mover_derecha": [KEY_D, KEY_RIGHT],
		"interactuar": [KEY_E],
		"inventario": [KEY_TAB, KEY_I],
		"acelerar_tiempo": [KEY_T],
		"correr": [KEY_SHIFT],
		"agacharse": [KEY_CTRL, KEY_C],
		"rodar": [KEY_SPACE],  # tecla de prueba: el tiempo pasa muy rápido
	}
	for accion in acciones:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
		for tecla in acciones[accion]:
			var evento := InputEventKey.new()
			evento.physical_keycode = tecla
			InputMap.action_add_event(accion, evento)


func _construir_mapa() -> void:
	var alto := MAPA.size()
	var ancho := 0
	for fila in MAPA:
		ancho = max(ancho, fila.length())

	# Terreno exterior: un rectángulo grande de hierba debajo de todo
	var margen := 10
	var exterior := TextureRect.new()
	exterior.texture = TEX_HIERBA
	exterior.stretch_mode = TextureRect.STRETCH_TILE  # la textura se repite
	exterior.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	exterior.position = Vector2(-margen, -margen) * TILE
	exterior.size = Vector2(ancho + margen * 2, alto + margen * 2) * TILE
	exterior.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(exterior)

	# Límites invisibles para no salir del mapa
	_crear_limites(ancho, alto)

	var posicion_inicial := Vector2(ancho / 2.0, alto - 2) * TILE
	var objetos_pendientes := []
	var puertas_pendientes := []
	var muebles_pendientes := []
	var decoracion_pendiente := []

	niebla = PointLight2D.new()
	niebla.set_script(load("res://scripts/niebla_memoria.gd"))
	add_child(niebla)

	for y in alto:
		var fila: String = MAPA[y]
		for x in fila.length():
			var c := fila[x]
			var pos := Vector2(x, y) * TILE
			match c:
				"#":
					_crear_pared(pos)
					niebla.poner_opaca(Vector2i(x, y), true)
				".":
					_crear_suelo(pos, x, y)
				"D":
					_crear_suelo(pos, x, y)
					puertas_pendientes.append(Vector2i(x, y))
				"P":
					_crear_tierra(pos, x, y)
					posicion_inicial = pos + Vector2(TILE, TILE) / 2.0
				",":
					_crear_tierra(pos, x, y)
				_:
					if OBJETOS.has(c):
						_crear_suelo(pos, x, y)
						objetos_pendientes.append([c, pos + Vector2(TILE, TILE) / 2.0])
					elif MUEBLES.has(c):
						_crear_suelo(pos, x, y)
						muebles_pendientes.append([c, pos + Vector2(TILE, TILE) / 2.0])
					elif DECORACION.has(c):
						decoracion_pendiente.append([c, pos + Vector2(TILE, TILE) / 2.0])

	# Los objetos se crean después del suelo para que se dibujen encima
	for o in objetos_pendientes:
		_crear_objeto(o[0], o[1])

	for casilla in puertas_pendientes:
		_crear_puerta(casilla)

	for m in muebles_pendientes:
		var mueble := ESCENA_MUEBLE.instantiate()
		mueble.configurar(MUEBLES[m[0]]["clase"], MUEBLES[m[0]], m[1])
		add_child(mueble)

	for d in decoracion_pendiente:
		_crear_decoracion(d[0], d[1])

	jugador = ESCENA_JUGADOR.instantiate()
	jugador.position = posicion_inicial
	jugador.supervivencia = supervivencia
	add_child(jugador)

	niebla.configurar(ancho, alto, TILE, jugador)

	# Las ramas de los árboles se dibujan por encima del jugador
	for ramas in get_tree().get_nodes_in_group("ramas"):
		move_child(ramas, -1)


func _crear_suelo(pos: Vector2, x: int, y: int) -> void:
	# Tablones de madera: una de 4 variantes, elegida según la casilla
	var suelo := Sprite2D.new()
	suelo.texture = TEX_SUELO
	suelo.hframes = 4
	suelo.frame = _variante(x, y, 4)
	suelo.centered = false
	suelo.position = pos
	add_child(suelo)


func _crear_tierra(pos: Vector2, x: int, y: int) -> void:
	var tierra := Sprite2D.new()
	tierra.texture = TEX_TIERRA
	tierra.hframes = 2
	tierra.frame = _variante(x, y, 2)
	tierra.centered = false
	tierra.position = pos
	add_child(tierra)


## Número "al azar" pero siempre el mismo para cada casilla (de 0 a n-1),
## para que el suelo no se vea repetido y no cambie entre partidas.
func _variante(x: int, y: int, n: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663)) % n


func _crear_decoracion(tipo: String, pos: Vector2) -> void:
	var datos: Dictionary = DECORACION[tipo]
	var sprite := Sprite2D.new()
	sprite.texture = load(datos["textura"])
	sprite.position = pos
	sprite.rotation = _variante(int(pos.x), int(pos.y), 4) * PI / 2.0 if tipo != "X" else 0.0
	if datos.get("encima", false):
		sprite.add_to_group("ramas")
	if not datos.has("choque"):
		add_child(sprite)
		return
	# Con choque: un cuerpo estático con su forma
	var cuerpo := StaticBody2D.new()
	cuerpo.position = pos
	add_child(cuerpo)
	var forma := CollisionShape2D.new()
	var tam: Vector2 = datos["tam"]
	if datos["choque"] == "circulo":
		var circulo := CircleShape2D.new()
		circulo.radius = tam.x
		forma.shape = circulo
	else:
		var caja := RectangleShape2D.new()
		caja.size = tam
		forma.shape = caja
	cuerpo.add_child(forma)
	if datos.get("tapa_luz", false):
		var oclusor := LightOccluder2D.new()
		var poligono := OccluderPolygon2D.new()
		var m := tam / 2.0
		poligono.polygon = PackedVector2Array([-m, Vector2(m.x, -m.y), m, Vector2(-m.x, m.y)])
		oclusor.occluder = poligono
		cuerpo.add_child(oclusor)
	if datos.get("encima", false):
		add_child(sprite)  # el árbol se dibuja aparte para ponerlo encima del jugador
	else:
		sprite.position = Vector2.ZERO
		cuerpo.add_child(sprite)


func _crear_pared(pos: Vector2) -> void:
	# La pared (colisión, dibujo y "oclusor" que tapa la luz) está en escenas/pared.tscn
	var pared := ESCENA_PARED.instantiate()
	pared.position = pos + Vector2(TILE, TILE) / 2.0
	# Casi siempre ladrillo normal; de vez en cuando, uno agrietado
	var casilla := Vector2i(pos / TILE)
	pared.get_node("Dibujo").frame = 1 if _variante(casilla.x, casilla.y, 7) == 0 else 0
	add_child(pared)


func _crear_puerta(casilla: Vector2i) -> void:
	# Si hay pared a la izquierda o a la derecha, la puerta va en horizontal
	var fila: String = MAPA[casilla.y]
	var izquierda := casilla.x > 0 and fila[casilla.x - 1] == "#"
	var derecha := casilla.x + 1 < fila.length() and fila[casilla.x + 1] == "#"
	var puerta := ESCENA_PUERTA.instantiate()
	puerta.configurar(casilla, TILE, izquierda or derecha)
	add_child(puerta)
	puerta.cambiada.connect(_al_cambiar_puerta)
	niebla.poner_opaca(casilla, true)  # empieza cerrada: tapa la vista


func _al_cambiar_puerta(puerta) -> void:
	niebla.poner_opaca(puerta.casilla, not puerta.abierta)


func _process(delta: float) -> void:
	_actualizar_luz_del_dia()
	if supervivencia.esta_muerto:
		return  # muerto ya no se puede hacer nada

	if Input.is_action_just_pressed("inventario"):
		ventana_inventario.alternar()
		jugador.puede_moverse = not ventana_inventario.abierta and not supervivencia.esta_muerto

	if ventana_inventario.abierta:
		etiqueta_aviso.text = ""
		tiempo_mensaje = 0.0
		return  # con el inventario abierto no se usan puertas

	# Buscar lo más cercano que se pueda usar con E (puertas, objetos, muebles...)
	cosa_cercana = null
	var mejor := DISTANCIA_USO
	for cosa in get_tree().get_nodes_in_group("interactuables"):
		if cosa.is_queued_for_deletion():
			continue
		var d := jugador.global_position.distance_to(cosa.global_position)
		if d < mejor:
			mejor = d
			cosa_cercana = cosa

	if tiempo_mensaje > 0.0:
		tiempo_mensaje -= delta  # dejamos el mensaje especial un rato
	elif cosa_cercana:
		etiqueta_aviso.text = "E: " + cosa_cercana.texto_accion()
	else:
		etiqueta_aviso.text = ""

	if Input.is_action_just_pressed("interactuar") and cosa_cercana:
		cosa_cercana.usar(self)


## Cambia la oscuridad de la escena según la hora del reloj.
func _actualizar_luz_del_dia() -> void:
	var dia: float = reloj.luz_del_dia()  # 0 = noche, 1 = día
	var color := COLOR_NOCHE.lerp(COLOR_DIA, dia)
	# Al amanecer y al anochecer, un tono anaranjado (más fuerte a media transición)
	var tono := sin(dia * PI) * 0.6
	color = color.lerp(color * TONO_ATARDECER, tono)
	oscuridad.color = color
	# De día el halo del jugador y la niebla de memoria se apagan poco a poco
	jugador.factor_luz = 1.0 - dia
	niebla.poner_intensidad(1.0 - dia)
	etiqueta_reloj.text = reloj.texto() + ("  (T: tiempo rápido)" if reloj.acelerado else "")


func _al_morir() -> void:
	# De momento solo se para al jugador; la pantalla final llega en la tarea P2-06
	jugador.puede_moverse = false
	mostrar_mensaje("Has muerto. (La pantalla final llegará en la tarea P2-06)", 9999.0)


## Come o bebe un objeto del inventario (por su nombre, por ejemplo "Agua").
func consumir(nombre: String) -> void:
	if mochila.cantidad(nombre) <= 0 or supervivencia.esta_muerto:
		return
	var datos: Dictionary = mochila.datos_de(nombre)
	if not datos.has("consumir"):
		return

	# Si no te hace falta, no lo gastas
	var hace_falta := false
	for barra in datos["consumir"]:
		if supervivencia.get(barra) < supervivencia.MAXIMO - 1.0:
			hace_falta = true
	if not hace_falta:
		ventana_inventario.mostrar_nota("Ahora no te hace falta")
		return

	for barra in datos["consumir"]:
		supervivencia.sumar(barra, datos["consumir"][barra])
	mochila.quitar(nombre, 1)
	var verbo: String = datos.get("verbo", "Usar")
	ventana_inventario.mostrar_nota("%s: %s" % [verbo, nombre])


## Muestra un mensaje abajo en la pantalla durante unos segundos.
func mostrar_mensaje(texto: String, segundos := 1.5) -> void:
	etiqueta_aviso.text = texto
	tiempo_mensaje = segundos


## Mete objetos en la mochila. "tipo" es la letra del objeto (ver datos/objetos.gd).
## Devuelve cuántos ha podido meter (puede que no quepan todos).
func recoger(tipo: String, cantidad: int) -> int:
	var metidos: int = mochila.anadir(tipo, cantidad)
	if metidos < cantidad:
		mostrar_mensaje(mochila.motivo_lleno(tipo), 2.0)
	return metidos


## Deja objetos en el suelo, junto al jugador (lo que no cabe o lo que tiras).
func soltar_en_suelo(tipo: String, cantidad: int) -> void:
	if cantidad <= 0:
		return
	# Un poco desplazado al azar para que no queden todos uno encima de otro
	var pos := jugador.global_position + Vector2(randf_range(-8, 8), randf_range(-8, 8))
	var objeto := ESCENA_OBJETO.instantiate()
	objeto.configurar(tipo, OBJETOS[tipo], pos, cantidad)
	add_child(objeto)
	move_child(objeto, jugador.get_index())  # que se dibuje debajo del jugador


## Clic derecho en el inventario: tirar una unidad al suelo.
func _tirar_al_suelo(nombre: String) -> void:
	if mochila.quitar(nombre, 1) > 0:
		soltar_en_suelo(mochila.tipo_de(nombre), 1)
		ventana_inventario.mostrar_nota("Has tirado: " + nombre)


func _crear_limites(ancho: int, alto: int) -> void:
	var grosor := 4.0
	var rects := [
		Rect2(-grosor, -grosor, ancho + grosor * 2, grosor),  # arriba
		Rect2(-grosor, alto, ancho + grosor * 2, grosor),  # abajo
		Rect2(-grosor, 0, grosor, alto),  # izquierda
		Rect2(ancho, 0, grosor, alto),  # derecha
	]
	for r in rects:
		var cuerpo := StaticBody2D.new()
		var forma := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size * TILE
		forma.shape = rect
		cuerpo.position = (r.position + r.size / 2.0) * TILE
		cuerpo.add_child(forma)
		add_child(cuerpo)


func _crear_objeto(tipo: String, pos: Vector2) -> void:
	var objeto := ESCENA_OBJETO.instantiate()
	objeto.configurar(tipo, OBJETOS[tipo], pos)
	add_child(objeto)


func _crear_hud() -> void:
	# CanvasLayer: se dibuja encima del juego y no le afecta la oscuridad
	var capa := CanvasLayer.new()
	add_child(capa)
	etiqueta_hud = Label.new()
	etiqueta_hud.position = Vector2(16, 12)
	etiqueta_hud.add_theme_font_size_override("font_size", 15)
	etiqueta_hud.add_theme_color_override("font_shadow_color", Color.BLACK)
	capa.add_child(etiqueta_hud)

	# Barras de salud, hambre y sed abajo a la izquierda
	var barras := VBoxContainer.new()
	barras.set_script(load("res://scripts/barras.gd"))
	barras.configurar(supervivencia)
	barras.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	barras.offset_left = 16
	barras.offset_top = -126
	barras.offset_bottom = -16
	capa.add_child(barras)

	# Reloj arriba a la derecha
	etiqueta_reloj = Label.new()
	etiqueta_reloj.add_theme_font_size_override("font_size", 22)
	etiqueta_reloj.add_theme_color_override("font_shadow_color", Color.BLACK)
	etiqueta_reloj.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	etiqueta_reloj.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	etiqueta_reloj.offset_left = -400
	etiqueta_reloj.offset_right = -16
	etiqueta_reloj.offset_top = 12
	capa.add_child(etiqueta_reloj)

	# Aviso en la parte de abajo de la pantalla
	etiqueta_aviso = Label.new()
	etiqueta_aviso.add_theme_font_size_override("font_size", 20)
	etiqueta_aviso.add_theme_color_override("font_shadow_color", Color.BLACK)
	etiqueta_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	etiqueta_aviso.offset_left = -300
	etiqueta_aviso.offset_right = 300
	etiqueta_aviso.offset_top = -70
	etiqueta_aviso.offset_bottom = -40
	capa.add_child(etiqueta_aviso)


func _actualizar_hud() -> void:
	var texto := "WASD: moverse    Shift: correr    Ctrl / C: agacharse    Espacio: rodar    E: usar / recoger    Tab / I: inventario    T: tiempo rápido (prueba)\n\n"
	texto += "Mochila: %d / %d huecos  ·  %.1f / %d kg" % [
		mochila.huecos_usados(), mochila.HUECOS, mochila.peso_total(), int(mochila.PESO_MAXIMO)]
	etiqueta_hud.text = texto

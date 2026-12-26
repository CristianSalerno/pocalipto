extends Control
## CINTURÓN DE TECLAS (HUD nuevo, abajo a la derecha, encima de las manos y la mochila).
## Los hints de abajo en el centro (pistas_teclas.gd) enseñan la tecla de lo que tienes DELANTE
## (una puerta, un coche). Pero hay cosas que puedes hacer SIEMPRE y que no dependen de nada del
## mundo: abrir la mochila, fabricar, construir, sacar el móvil, la linterna... Esas van aquí,
## siempre a la vista, chiquitas y tenues: "[Tab] Bag  [G] Craft  [B] Build  [M] Phone ...".
## Lo que llevas fuera o encendido (linterna, pistola, pala, móvil) se pinta más claro.
## Se esconde cuando no toca: en coche o bici, construyendo, o con una ventana abierta.
## Interruptor: Ajustes.teclas_a_la_vista (menú F2).

const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const TintaJunta = preload("res://scripts/hud/tinta_junta.gd")
const Pistas = preload("res://scripts/hud/pistas_teclas.gd")

const TAM := 13  # letra (más chica que los hints: esto es de fondo)
const ALTO_TAPA := 17.0
const HUECO := 12.0  # entre una tecla y la siguiente

## accion del InputMap, texto (en inglés: lo ve el jugador) y "estado": la variable del mundo
## que dice si eso está fuera o encendido ("" = no tiene).
const COSAS := [
	["inventario", "Bag", ""],
	["fabricar", "Craft", ""],
	["construir", "Build", ""],
	["movil", "Phone", "movil"],
	["linterna", "Light", "lleva_linterna"],
	["pistola", "Pistol", "lleva_pistola"],
	["pala", "Shovel", "lleva_pala"],
	["vista", "View", ""],
	["ayuda", "Keys", ""],
]

var mundo: Node
var _alfa := 0.0
var _firma := ""  # para redibujar solo cuando cambia algo
var _lista: Array = []  # [tapa, texto, encendido]
var _espera := 0.0
var _fuente: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuente = Estilo.fuente(Estilo.FUENTE_HUD)
	size = Vector2(760, 26)


func _process(delta: float) -> void:
	var meta := 1.0 if _toca() else 0.0
	if _alfa != meta:
		_alfa = move_toward(_alfa, meta, delta / (Estilo.SEGUNDOS_APARECER if meta > _alfa else Estilo.SEGUNDOS_IRSE))
		queue_redraw()
	# La lista se rehace unas pocas veces por segundo (no hace falta más)
	_espera -= delta
	if _espera > 0.0 or _alfa <= 0.0:
		return
	_espera = 0.2
	var lista := []
	var firma := str(Ajustes.con_ahorro("interfaz_junta"))
	for c in COSAS:
		if not _disponible(c[0]):
			continue
		var encendido := _encendido(c[2])
		var tapa: String = Pistas.tecla_de(c[0])
		lista.append([tapa, c[1], encendido])
		firma += tapa + ("1" if encendido else "0")
	if firma != _firma:
		_firma = firma
		_lista = lista
		queue_redraw()


## ¿Se enseña el cinturón ahora?
func _toca() -> bool:
	if mundo == null or not Ajustes.teclas_a_la_vista:
		return false
	if Ajustes.usando_mando:
		return false  # (con el mando, de momento, solo los hints y la tarjeta de botones)
	if mundo.get("coche_actual") != null or mundo.get("bici_actual") != null:
		return false  # (en un vehículo mandan los hints de conducir)
	var obra = mundo.get("construccion")
	if obra and obra.activo:
		return false
	for nombre in ["ventana_inventario", "ventana_mapa"]:
		var v = mundo.get(nombre)
		if v and v.get("abierta"):
			return false
	return true


## ¿Tiene sentido enseñar esta tecla? (la pala, solo si llevas una; la pistola, si existe en esta partida)
func _disponible(accion: String) -> bool:
	if not InputMap.has_action(accion):
		return false
	match accion:
		"pala":
			var mochila = mundo.get("mochila")
			return mochila != null and (mochila.infinito or mochila.cantidad("Shovel") >= 1)
		"pistola":
			return bool(mundo.get_script().get_script_constant_map().get("ARMA_DE_PRUEBAS", false))
	return true


func _encendido(estado: String) -> bool:
	if estado == "":
		return false
	var v = mundo.get(estado)
	if v is Node:  # el móvil: está "encendido" si lo tienes abierto
		return bool(v.get("abierto"))
	return bool(v)


func _draw() -> void:
	if _alfa <= 0.01 or _lista.is_empty():
		return
	# Se mide de derecha a izquierda (va pegado al borde derecho)
	var anchos := []
	var total := 0.0
	for it in _lista:
		var w_tapa := maxf(ALTO_TAPA, _fuente.get_string_size(it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TAM - 2).x + 9.0)
		var w_texto := _fuente.get_string_size(it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, TAM).x
		anchos.append([w_tapa, w_texto])
		total += w_tapa + 5.0 + w_texto + HUECO
	total -= HUECO
	var x := size.x - total - 8.0
	var y := size.y / 2.0
	var fondo := Rect2(x - 8.0, 0.0, total + 16.0, size.y)
	draw_colored_polygon(Estilo.rect_redondo(fondo, size.y / 2.0), Color(Estilo.MANCHA, Estilo.MANCHA.a * 0.8 * _alfa))
	# Primero todas las teclas, luego los bordes y al final las letras: como no se pisan se ve
	# igual, y Godot junta las letras en pocas órdenes (Ajustes.ahorro "interfaz_junta")
	var junta: bool = Ajustes.con_ahorro("interfaz_junta")
	var tinta = TintaJunta.new() if junta else self
	var letras := []
	for i in _lista.size():
		var it: Array = _lista[i]
		var fuerza := (1.0 if it[2] else 0.75) * _alfa
		var color := Color(Estilo.TINTA_CLARA, fuerza)
		var tapa := Rect2(x, y - ALTO_TAPA / 2.0, anchos[i][0], ALTO_TAPA)
		var forma := Estilo.rect_redondo(tapa, 4.0)
		tinta.draw_colored_polygon(forma, Color(Estilo.TINTA_CLARA, (0.3 if it[2] else 0.1) * _alfa))
		forma.append(forma[0])
		tinta.draw_polyline(forma, color, 1.0, true)
		var w_letra := _fuente.get_string_size(it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TAM - 2).x
		letras.append([Vector2(tapa.get_center().x - w_letra / 2.0, y + (TAM - 2) * 0.36), it[0], TAM - 2, color])
		letras.append([Vector2(tapa.end.x + 5.0, y + TAM * 0.36), it[1], TAM, color])
		if not junta:
			_escribir(letras)
		x += anchos[i][0] + 5.0 + anchos[i][1] + HUECO
	if junta:
		tinta.volcar(self)
		_escribir(letras)


func _escribir(letras: Array) -> void:
	for l in letras:
		draw_string(_fuente, l[0], l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, l[2], l[3])
	letras.clear()

extends RefCounted
## GENERADOR DE MAPAS: inventa un barrio distinto en cada partida.
## Devuelve el mapa como lista de textos, con las mismas letras que datos/mapa.gd,
## así que el resto del juego lo construye igual que el mapa fijo.
##
## Cómo lo hace:
##   1. Traza una calle de este a oeste con acera, farolas y coches.
##   2. Coloca casas a los dos lados, de tamaños al azar, con la puerta mirando a la calle.
##   3. Divide cada casa en habitaciones (cortándola en dos una y otra vez) con puertas entre ellas.
##   4. Amuebla cada habitación según su tipo: dormitorio, salón, cocina o trastero.
##   5. Pone jardín con valla, camino de tierra, decoración, objetos e infectados.
##   6. Abre ventanas (letra "O") en las paredes de fuera de las casas.
##   7. Deja una plaza junto a la calle con una fuente en medio ('Q' el centro, 'q' lo que ocupa).

const ANCHO := 72
const ALTO := 48

var rnd := RandomNumberGenerator.new()
var g := []  # la rejilla: g[y][x] es una letra
var ocupado := {}  # casillas reservadas por muebles grandes (Vector2i -> true)
var casas := []  # Rect2i de cada casa (paredes incluidas)
var habitaciones := []  # [Rect2i del suelo, índice de casa]
var inicio := Vector2i(-1, -1)
var plaza := Rect2i()  # la plaza de la fuente (al norte de la calle)
const LADO_PLAZA := 13


## Crea un mapa nuevo. Con la misma semilla sale siempre el mismo mapa.
static func generar(semilla: int) -> Array:
	var gen = load("res://scripts/3d/generador_mapa.gd").new()
	return gen._generar(semilla)


func _generar(semilla: int) -> Array:
	rnd.seed = semilla
	for y in ALTO:
		var fila := []
		fila.resize(ANCHO)
		fila.fill(" ")
		g.append(fila)

	var fila_calle := rnd.randi_range(20, 25)
	_calle(fila_calle)
	var px := rnd.randi_range(8, ANCHO - LADO_PLAZA - 8)
	plaza = Rect2i(px, fila_calle - 1 - LADO_PLAZA, LADO_PLAZA, LADO_PLAZA)
	_plaza()
	_casas_en_franja(2, fila_calle - 3, true)  # al norte de la calle, puerta abajo
	_casas_en_franja(fila_calle + 5, ALTO - 3, false)  # al sur de la calle, puerta arriba
	_ventanas()
	_coches(fila_calle)
	_decoracion()
	_enemigos()
	if inicio.x < 0:
		inicio = Vector2i(floori(ANCHO / 2.0), fila_calle - 1)
	g[inicio.y][inicio.x] = "P"

	var filas := []
	for fila in g:
		filas.append("".join(fila))
	return filas


# ---------------------------------------------------------------- utilidades

func _en(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < ANCHO and y < ALTO


func _letra(x: int, y: int) -> String:
	return g[y][x] if _en(x, y) else "~"


func _poner(x: int, y: int, c: String) -> void:
	if _en(x, y):
		g[y][x] = c


func _libre(x: int, y: int) -> bool:
	return _en(x, y) and g[y][x] == " " and not ocupado.has(Vector2i(x, y))


# ---------------------------------------------------------------- calle

func _calle(f: int) -> void:
	for x in ANCHO:
		_poner(x, f - 1, "_")
		_poner(x, f, "=")
		_poner(x, f + 1, "=")
		_poner(x, f + 2, "_")
	# Farolas en las dos aceras, alternadas
	var x := rnd.randi_range(3, 8)
	var arriba := true
	while x < ANCHO - 2:
		_poner(x, f - 1 if arriba else f + 2, "V")
		arriba = not arriba
		x += rnd.randi_range(9, 14)


func _coches(f: int) -> void:
	# Un coche que funciona cerca del jugador y varios abandonados
	var usados := []
	var x_k := clampi(inicio.x + rnd.randi_range(-6, 6), 4, ANCHO - 5) if inicio.x >= 0 else floori(ANCHO / 2.0)
	var fila_k := f if (inicio.y >= 0 and inicio.y < f) else f + 1
	_poner(x_k, fila_k, "K")
	usados.append(x_k)
	for i in rnd.randi_range(2, 4):
		for intento in 20:
			var x := rnd.randi_range(4, ANCHO - 5)
			var lejos := true
			for u in usados:
				if absi(u - x) < 7:
					lejos = false
			if lejos:
				_poner(x, f + rnd.randi_range(0, 1), "X")
				usados.append(x)
				break


# ---------------------------------------------------------------- plaza

## Plaza con suelo de acera, una fuente de 9 × 9 casillas en medio, farolas y dos árboles.
func _plaza() -> void:
	var r := plaza
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			_poner(x, y, "_")
	var centro := Vector2i(r.position.x + LADO_PLAZA / 2, r.position.y + LADO_PLAZA / 2)
	for y in range(centro.y - 4, centro.y + 5):
		for x in range(centro.x - 4, centro.x + 5):
			_poner(x, y, "q")
	_poner(centro.x, centro.y, "Q")
	_poner(r.position.x, r.end.y - 1, "V")
	_poner(r.end.x - 1, r.end.y - 1, "V")
	_poner(r.position.x, r.position.y, "T")
	_poner(r.end.x - 1, r.position.y, "T")
	if rnd.randf() < 0.6:
		_poner(r.end.x - 1, r.position.y + 2, "G")


# ---------------------------------------------------------------- casas

## Coloca casas de oeste a este dentro de la franja de filas [y0, y1].
func _casas_en_franja(y0: int, y1: int, puerta_abajo: bool) -> void:
	var x := rnd.randi_range(2, 5)
	while true:
		var ancho := rnd.randi_range(12, 20)
		var alto := mini(rnd.randi_range(9, 13), y1 - y0 - 3)
		if alto < 8 or x + ancho + 3 >= ANCHO:
			break
		# La plaza de la fuente está en el lado norte: las casas la saltan
		if puerta_abajo and plaza.size.x > 0 and x + ancho + 2 > plaza.position.x and x < plaza.end.x + 2:
			x = plaza.end.x + rnd.randi_range(3, 5)
			continue
		# Pegada a la calle, con un jardín delante de 2-4 casillas
		var jardin := rnd.randi_range(2, 4)
		var y := (y1 - jardin - alto + 1) if puerta_abajo else (y0 + jardin)
		y = clampi(y, y0, y1 - alto + 1)
		if rnd.randf() < 0.15:
			x += rnd.randi_range(6, 10)  # a veces un solar vacío
			continue
		_casa(Rect2i(x, y, ancho, alto), puerta_abajo)
		x += ancho + rnd.randi_range(4, 7)


func _casa(r: Rect2i, puerta_abajo: bool) -> void:
	var indice := casas.size()
	casas.append(r)
	# Paredes exteriores y suelo
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var borde := x == r.position.x or x == r.end.x - 1 or y == r.position.y or y == r.end.y - 1
			_poner(x, y, "#" if borde else ".")
	# Habitaciones
	var suelo := Rect2i(r.position + Vector2i(1, 1), r.size - Vector2i(2, 2))
	var salas := []
	_dividir(suelo, 3, salas)
	for s in salas:
		habitaciones.append([s, indice])
	# Puerta de la calle: en la pared que mira a la calle, donde dentro haya suelo libre
	var y_puerta := r.end.y - 1 if puerta_abajo else r.position.y
	var dentro := y_puerta - 1 if puerta_abajo else y_puerta + 1
	var fuera := y_puerta + 1 if puerta_abajo else y_puerta - 1
	var opciones := []
	for x in range(r.position.x + 2, r.end.x - 2):
		if _letra(x, dentro) == "." and _letra(x - 1, dentro) == "." and _letra(x + 1, dentro) == ".":
			opciones.append(x)
	if opciones.is_empty():
		return
	var x_puerta: int = opciones[rnd.randi() % opciones.size()]
	_poner(x_puerta, y_puerta, "D")
	# Camino de tierra hasta la acera
	var y := fuera
	var paso := 1 if puerta_abajo else -1
	while _letra(x_puerta, y) == " ":
		_poner(x_puerta, y, ",")
		y += paso
	if inicio.x < 0:
		inicio = Vector2i(x_puerta, fuera + paso)  # el jugador empieza delante de la primera casa
	# Valla alrededor del jardín (con hueco para el camino y alguna tabla caída)
	if rnd.randf() < 0.75:
		var v := Rect2i(r.position - Vector2i(2, 2), r.size + Vector2i(4, 4))
		for vx in range(v.position.x, v.end.x):
			for vy in [v.position.y, v.end.y - 1]:
				_valla(vx, vy)
		for vy in range(v.position.y, v.end.y):
			for vx in [v.position.x, v.end.x - 1]:
				_valla(vx, vy)
	# Muebles y objetos
	for s in salas:
		_amueblar(s)


## Ventanas en las paredes que dan a la calle o al jardín: nunca en esquinas,
## ni junto a una puerta u otra ventana, y solo donde dentro hay suelo libre.
func _ventanas() -> void:
	for r in casas:
		var bordes := []
		for x in range(r.position.x + 1, r.end.x - 1):
			bordes.append([Vector2i(x, r.position.y), Vector2i(0, 1)])  # pared de arriba: dentro está abajo
			bordes.append([Vector2i(x, r.end.y - 1), Vector2i(0, -1)])
		for y in range(r.position.y + 1, r.end.y - 1):
			bordes.append([Vector2i(r.position.x, y), Vector2i(1, 0)])
			bordes.append([Vector2i(r.end.x - 1, y), Vector2i(-1, 0)])
		for b in bordes:
			var c: Vector2i = b[0]
			var dentro: Vector2i = c + b[1]
			var lado := Vector2i(b[1].y, b[1].x)  # a lo largo de la pared
			if _letra(c.x, c.y) != "#" or not _letra(dentro.x, dentro.y) in ".R" or ocupado.has(dentro):
				continue
			if _letra(c.x + lado.x, c.y + lado.y) != "#" or _letra(c.x - lado.x, c.y - lado.y) != "#":
				continue  # esquina, puerta u otra ventana al lado
			if rnd.randf() < 0.35:
				_poner(c.x, c.y, "O")


func _valla(x: int, y: int) -> void:
	if _letra(x, y) == " " and rnd.randf() > 0.08:
		_poner(x, y, "F")


## Corta un rectángulo de suelo en habitaciones, poniendo un tabique con puerta.
func _dividir(r: Rect2i, profundidad: int, salas: Array) -> void:
	var puede_x := r.size.x >= 9
	var puede_y := r.size.y >= 7
	if profundidad <= 0 or (not puede_x and not puede_y) or (profundidad < 3 and rnd.randf() < 0.25):
		salas.append(r)
		return
	var vertical := puede_x and (not puede_y or r.size.x > r.size.y or rnd.randf() < 0.5)
	for intento in 10:
		if vertical:
			var px := rnd.randi_range(r.position.x + 3, r.end.x - 4)
			# El tabique no puede acabar justo delante de una puerta
			if _letra(px, r.position.y - 1) == "D" or _letra(px, r.end.y) == "D":
				continue
			for y in range(r.position.y, r.end.y):
				_poner(px, y, "#")
			_poner(px, rnd.randi_range(r.position.y + 1, r.end.y - 2), "D")
			_dividir(Rect2i(r.position, Vector2i(px - r.position.x, r.size.y)), profundidad - 1, salas)
			_dividir(Rect2i(Vector2i(px + 1, r.position.y), Vector2i(r.end.x - px - 1, r.size.y)), profundidad - 1, salas)
			return
		else:
			var py := rnd.randi_range(r.position.y + 3, r.end.y - 4)
			if _letra(r.position.x - 1, py) == "D" or _letra(r.end.x, py) == "D":
				continue
			for x in range(r.position.x, r.end.x):
				_poner(x, py, "#")
			_poner(rnd.randi_range(r.position.x + 1, r.end.x - 2), py, "D")
			_dividir(Rect2i(r.position, Vector2i(r.size.x, py - r.position.y)), profundidad - 1, salas)
			_dividir(Rect2i(Vector2i(r.position.x, py + 1), Vector2i(r.size.x, r.end.y - py - 1)), profundidad - 1, salas)
			return
	salas.append(r)


# ---------------------------------------------------------------- muebles

func _cerca_de_puerta(x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if _letra(x + dx, y + dy) == "D":
				return true
	return false


## Casillas de la habitación pegadas a una pared (y la dirección hacia la pared).
func _junto_a_pared(s: Rect2i) -> Array:
	var lista := []
	for y in range(s.position.y, s.end.y):
		for x in range(s.position.x, s.end.x):
			if _letra(x, y) != "." or ocupado.has(Vector2i(x, y)) or _cerca_de_puerta(x, y):
				continue
			for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
				if _letra(x + d.x, y + d.y) == "#":
					lista.append([Vector2i(x, y), d])
					break
	# Barajar con el generador del mapa (no con el azar general), para que
	# el mismo número de mapa dé siempre exactamente el mismo barrio
	for i in range(lista.size() - 1, 0, -1):
		var j := rnd.randi_range(0, i)
		var tmp = lista[i]
		lista[i] = lista[j]
		lista[j] = tmp
	return lista


func _poner_mueble(s: Rect2i, letra: String) -> bool:
	for sitio in _junto_a_pared(s):
		var p: Vector2i = sitio[0]
		var hacia_pared: Vector2i = sitio[1]
		var extra := []  # casillas que ocupa además de la suya
		if letra == "B":  # cama: 2 casillas hacia dentro
			extra = [p - hacia_pared]
		elif letra == "S":  # sofá: 2 de ancho a lo largo de la pared
			var lado := Vector2i(hacia_pared.y, hacia_pared.x)
			extra = [p + lado, p - lado]
		var cabe := true
		for e in extra:
			if not s.has_point(e) or _letra(e.x, e.y) != "." or ocupado.has(e) or _cerca_de_puerta(e.x, e.y):
				cabe = false
		if not cabe:
			continue
		_poner(p.x, p.y, letra)
		ocupado[p] = true
		for e in extra:
			ocupado[e] = true
		return true
	return false


func _amueblar(s: Rect2i) -> void:
	var area := s.size.x * s.size.y
	var tipos := ["dormitorio", "salon", "cocina", "trastero"]
	var tipo: String = tipos[rnd.randi() % tipos.size()]
	if area < 12:
		tipo = "trastero"
	match tipo:
		"dormitorio":
			_poner_mueble(s, "B")
			_poner_mueble(s, "A")
			_poner_mueble(s, "J")
		"salon":
			_poner_mueble(s, "S")
			_poner_mueble(s, "E")
			_en_el_centro(s, "R")
		"cocina":
			_en_el_centro(s, "W")
			_poner_mueble(s, "J")
			_poner_mueble(s, "A")
		"trastero":
			_poner_mueble(s, "A")
			for i in rnd.randi_range(1, 2):
				_suelto(s, "Z")
	# Objetos sueltos por el suelo
	for i in rnd.randi_range(0, 2):
		_suelto(s, ["m", "c", "l", "a"][rnd.randi() % 4])


## Mesa o alfombra en medio de la habitación (necesita espacio alrededor).
func _en_el_centro(s: Rect2i, letra: String) -> void:
	if s.size.x < 4 or s.size.y < 4:
		return
	var c := s.position + Vector2i(floori(s.size.x / 2.0), floori(s.size.y / 2.0))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var p := c + Vector2i(dx, dy)
			if _letra(p.x, p.y) != "." or ocupado.has(p) or _cerca_de_puerta(p.x, p.y):
				return
	_poner(c.x, c.y, letra)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			ocupado[c + Vector2i(dx, dy)] = true


func _suelto(s: Rect2i, letra: String) -> void:
	for intento in 15:
		var p := Vector2i(rnd.randi_range(s.position.x, s.end.x - 1), rnd.randi_range(s.position.y, s.end.y - 1))
		if _letra(p.x, p.y) == "." and not ocupado.has(p) and not _cerca_de_puerta(p.x, p.y):
			_poner(p.x, p.y, letra)
			ocupado[p] = true
			return


# ---------------------------------------------------------------- exterior

func _lejos_de_todo(x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if _letra(x + dx, y + dy) != " ":
				return false
	return true


func _decoracion() -> void:
	var cuantas := {"T": 14, "b": 28, "r": 18, "G": 8, "N": 5, "U": 4}
	for letra in cuantas:
		for i in cuantas[letra]:
			for intento in 30:
				var x := rnd.randi_range(1, ANCHO - 2)
				var y := rnd.randi_range(1, ALTO - 2)
				if _lejos_de_todo(x, y):
					_poner(x, y, letra)
					break


func _enemigos() -> void:
	var cuantos := rnd.randi_range(5, 8)
	var puestos := 0
	for intento in 300:
		if puestos >= cuantos:
			break
		var x := rnd.randi_range(1, ANCHO - 2)
		var y := rnd.randi_range(1, ALTO - 2)
		if _letra(x, y) != " ":
			continue
		if inicio.x >= 0 and Vector2(x, y).distance_to(Vector2(inicio)) < 14:
			continue  # no demasiado cerca de donde empiezas
		_poner(x, y, "I")
		puestos += 1
	# Alguno dentro de una casa (que no sea la tuya)
	for h in habitaciones:
		if h[1] != 0 and rnd.randf() < 0.15:
			_suelto(h[0], "I")

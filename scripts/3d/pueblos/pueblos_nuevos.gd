extends RefCounted
## PUEBLOS CON TRAZA (CA-01): cada uno se dibuja solo, siguiendo una de tres ideas de pueblo de verdad:
##   aldea   una calle de tierra que serpentea, casas a los dos lados y el pozo con la tienda en medio
##   cruce   nació donde se cruzan dos caminos: comercios en la esquina, plaza, y casas en las calles de atrás
##   obrero  el pueblo de una fábrica: una avenida que da la vuelta, bloques alrededor de un patio y un arco de entrada
## Sale un plano con el mismo formato que datos/barrios.gd, y además:
##   entradas   [[punto, dirección hacia fuera]] por dónde entran los caminos (metros del barrio)
##   semaforos  [[punto, giro]]
##   vestido    lo mismo que datos/pueblos.gd BARRIOS

const COMUNES := ["lata", "lata", "lata_familiar", "hatch", "sedan", "rural"]
const CASITAS := [["dacha", 20], ["dacha_altillo", 21], ["dacha_torre", 18], ["dacha_galeria", 21], ["casa_dos", 21], ["casa_doble", 25], ["casa_campo", 26]]
const BORDE := 5.0  # lo que se reserva alrededor: las calles llegan hasta ahí

## [tipo, a qué distancia del cruce de carreteras, nombre, frase]
const LISTA := [
	["cruce", 1450.0, "Krasny Perekryostok", "All roads lead here. None were approved."],
	["obrero", 1450.0, "Settlement of the 14th Shift", "There are only three shifts. Do not ask."],
	["cruce", 3150.0, "Novo-Vchera", "New Yesterday. Rebuilt every year, as it was."],
	["aldea", 900.0, "Lower Potatoes", "Upper Potatoes was a planning error."],
	["aldea", 2100.0, "Tikhaya Ochered", "The Quiet Queue. It still has not moved."],
	["aldea", 2700.0, "Glory to the Ditch", "The ditch was completed ahead of schedule."],
]

var casas: Node
var r: RandomNumberGenerator
var p: Dictionary


func _init(p_casas: Node, p_azar: RandomNumberGenerator) -> void:
	casas = p_casas
	r = p_azar


## Los pone todos. Los de asfalto van en las diagonales del mapa: por ahí pasan las carreteras secundarias.
func poner() -> void:
	var mg: Node3D = casas.mundo.mundo_grande
	if mg.carreteras_x.is_empty() or mg.carreteras_z.is_empty():
		return
	var cruz := Vector2(mg.carreteras_z[0], mg.carreteras_x[0])
	var lados: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	var giro := r.randi() % 4
	for i in LISTA.size():
		var q: Array = LISTA[i]
		var plano := hacer(q[0])
		var hacia: Vector2 = lados[(giro + [0, 2, 1, 3, 0, 2][i]) % 4].normalized()
		var desvio := r.randf_range(-0.25, 0.25)
		var donde := Vector2.INF
		for vuelta in 4:  # (si por ahí es todo agua, por el cuadrante de al lado)
			donde = _sitio(mg, cruz + hacia.rotated(desvio + vuelta * PI / 2.0) * float(q[1]), plano.tam)
			if donde != Vector2.INF:
				break
		if donde == Vector2.INF:
			push_warning("Pueblos nuevos: no hay sitio para " + q[2])
			continue
		plano["nombre"] = q[2]
		plano["frase"] = q[3]
		casas.levantar_planeado("pueblo_%d" % i, plano, donde, r)
		var zona := Rect2(donde, plano.tam).grow(BORDE)
		mg.reservar(zona)
		var puntos := []
		for e in plano.entradas:
			puntos.append([donde + e[0], e[1]])
		mg.pueblos.append({"r": zona, "puntos": puntos, "nivel": RedCaminos.TIERRA if q[0] == "aldea" else RedCaminos.SECUNDARIA})
		for s in plano.semaforos:
			mg.semaforos.append([donde + s[0], s[1]])


## El sitio libre más cercano a donde se quería.
func _sitio(mg: Node3D, quiero: Vector2, tam: Vector2) -> Vector2:
	for radio in 16:
		var n := maxi(1, radio * 6)
		for k in n:
			var e := (quiero + Vector2.from_angle(k * TAU / n) * radio * 45.0 - tam / 2.0).round()
			var zona := Rect2(e, tam).grow(BORDE + 22.0)
			if casas._zona_libre(zona) and _en_seco(mg, zona):
				return e
	return Vector2.INF


func _en_seco(mg: Node3D, z: Rect2) -> bool:
	if mg.costa == null:
		return true
	for i in 7:
		for j in 7:
			var q := z.position + z.size * Vector2(i, j) / 6.0
			if mg.costa.mar(q.x, q.y) > -90.0 or mg.costa.rio_dentro(q.x, q.y) > -40.0:
				return false
	return true


func hacer(tipo: String) -> Dictionary:
	p = {"tam": Vector2.ZERO, "parcelas": [], "casas": [], "calles": [], "plazas": [], "piezas": [], "entradas": [], "semaforos": [],
		"vestido": {"piezas": [], "autos": [], "zonas": []}}
	call("_" + tipo)
	if r.randf() < 0.5:
		_espejo()
	return p


# ---------------------------------------------------------------- las tres trazas

func _aldea() -> void:
	p.tam = Vector2(150, 94)
	var fase := r.randf() * TAU
	var onda := r.randf_range(5.0, 7.0)
	var eje := func(x: float) -> float: return 47.0 + sin(x * TAU / 165.0 + fase) * onda
	var linea := PackedVector2Array()
	for i in 41:
		var x := -BORDE + i * 4.0
		linea.append(Vector2(x, eje.call(x)))
	_calle("tierra", linea, 5.0)
	# La plaza va donde la calle hace la panza; de ahí baja otra calle hacia el campo
	var medio := roundf(r.randf_range(62.0, 88.0))
	var z0: float = eje.call(medio)
	_calle("tierra", PackedVector2Array([Vector2(medio, z0), Vector2(medio + 2.0, 74), Vector2(medio, 94.0 + BORDE)]), 4.0)
	var arriba := _tope(eje, medio - 11, medio + 11, -1) - 3.2
	p.plazas.append([medio - 11, arriba - 13, 22, 12])
	p.casas.append(["tienda", roundi(medio - 5), roundi(arriba - 22), 0])
	_pieza("pozo", medio - 7, arriba - 5, 20)
	_pieza("busto", medio + 7, arriba - 6, 0)
	_pieza("banco", medio - 3, arriba - 3, 0)
	_pieza("tablon", medio + 9.5, arriba - 11.5, -20)
	_pieza("farola", medio - 10, arriba - 1.5, 0)
	for lado: String in ["n", "s"]:
		var hueco := 12.0 if lado == "n" else 5.0
		_casitas(1.0, medio - hueco, eje, lado)
		_casitas(medio + hueco, 149.0, eje, lado)
	for x: float in [18.0, 42.0, 108.0, 134.0]:
		_postes(x, eje.call(x) - 3.0)
	var d: Dictionary = p.vestido
	d.autos.append(["tractor" if r.randf() < 0.5 else "camioneta", medio + 14, eje.call(medio + 14) + 1.0, 84, "calle"])
	d.autos.append([COMUNES, 30, eje.call(30.0) - 1.2, 90, "roto", 0.6])
	d.zonas.append(["granja", Rect2(medio - 11, arriba - 33, 22, 10)])
	_entrada(linea[0], Vector2(-1, 0))
	_entrada(linea[-1], Vector2(1, 0))


func _cruce() -> void:
	p.tam = Vector2(150, 130)
	var dobla := r.randf_range(3.0, 5.0) * (1.0 if r.randf() < 0.5 else -1.0)
	var eo := PackedVector2Array()
	for i in 41:
		var x := -BORDE + i * 4.0
		eo.append(Vector2(x, 65.0 + dobla * 0.6 * (smoothstep(110.0, 155.0, x) - smoothstep(40.0, -5.0, x))))
	var ns := PackedVector2Array()
	for i in 36:
		var z := -BORDE + i * 4.0
		ns.append(Vector2(75.0 + dobla * (smoothstep(100.0, 135.0, z) - smoothstep(30.0, -5.0, z)), z))
	_calle("asfalto", eo, 7.0)
	_calle("asfalto", ns, 7.0)
	# Calles de atrás, de tierra: salen de la calle que cruza y acaban en el campo
	_calle("tierra", PackedVector2Array([Vector2(74, 38), Vector2(40, 37), Vector2(2, 38)]), 4.0)
	_calle("tierra", PackedVector2Array([Vector2(2, 92.5), Vector2(40, 91.5), Vector2(75, 92), Vector2(112, 91.5), Vector2(148, 92.5)]), 4.0)
	# La esquina de los comercios y la plaza, en frente
	var esquina: String = ["supermercado", "comedor"][r.randi() % 2]
	var ancha := 22 if esquina == "supermercado" else 14
	p.casas.append_array([[esquina, 69 - ancha, 60 - (14 if esquina == "supermercado" else 10), 0], ["bar", 30, 51, 0], ["jruschovka", 7, 49, 0],
		["cultura", 86, 18, 0],
		["panaderia", 58, 71, 2], ["farmacia", 44, 71, 2], ["jruschovka", 23, 71, 2], ["garajes", 3, 72, 2],
		["milicia", 83, 71, 2], ["consultorio", 99, 71, 2], ["jruschovka", 118, 71, 2], ["kiosco", 81, 56, 3]])
	p.plazas.append([85, 32, 24, 27])
	_pieza("estatua" if r.randf() < 0.6 else "fuente", 97, 45, 0)
	for q in [[87, 40, 90], [87, 50, 90], [107, 40, -90], [107, 50, -90]]:
		_pieza("banco", q[0], q[1], q[2])
	_pieza("tablon", 104, 57.5, 10)
	_pieza("buzones", 82.5, 46, 90)
	_parcela(112, 28.5, 37)
	_fila(1.0, 70.0, 35.4, "n")
	_fila(1.0, 71.0, 95.0, "s")
	_fila(80.0, 149.0, 95.0, "s")
	for x: float in [14.0, 40.0, 110.0, 136.0]:
		_pieza("farola", x, 60.2, 0)
	for z: float in [16.0, 106.0, 120.0]:
		_pieza("farola", 80.5, z, -90)
	p.semaforos.append_array([[Vector2(70.4, 60.4), 0.0], [Vector2(79.6, 69.6), PI]])
	var d: Dictionary = p.vestido
	d.piezas.append_array([["parada", 91, 60.2, 0], ["bicicletero", 41, 59.8, 0], ["poste", 5, 60.2, 0], ["poste", 125, 69.8, 180]])
	d.autos.append_array([["patrullero", 89, 67.6, -90, "calle"], ["ambulancia", 105, 67.6, -90, "calle", 0.8], ["bus", 98, 62.6, 90, "calle", 0.8], [COMUNES, 36, 62.6, 90, "calle", 0.8],
		[COMUNES, 27, 67.6, -90, "roto", 0.7], [COMUNES, 122, 67.4, -90, "calle", 0.7], [COMUNES, 72.6, 28, 0, "calle", 0.7], ["reparto", 77.4, 108, 180, "calle", 0.6]])
	d.zonas.append_array([["fondo_tienda", Rect2(47, 41, 20, 4.5)], ["fondo_tienda", Rect2(43, 82, 24, 6)], ["patio_bloque", Rect2(8, 82, 32, 6)], ["patio_bloque", Rect2(114, 82, 32, 6)],
		["contenedores", Rect2(24, 52, 4, 7)], ["juegos", Rect2(82, 82, 26, 7)], ["vereda", Rect2(44, 68.8, 24, 2)]])
	_entrada(eo[0], Vector2(-1, 0))
	_entrada(eo[-1], Vector2(1, 0))
	_entrada(ns[0], Vector2(0, -1))
	_entrada(ns[-1], Vector2(0, 1))


func _obrero() -> void:
	p.tam = Vector2(140, 124)
	# La avenida da la vuelta completa, con las esquinas redondas
	var z := Rect2(26, 27, 88, 70)
	var c := 15.0
	var vuelta := PackedVector2Array()
	for k in 4:
		var eje: Vector2 = [Vector2(z.end.x - c, z.position.y + c), Vector2(z.end.x - c, z.end.y - c), Vector2(z.position.x + c, z.end.y - c), Vector2(z.position.x + c, z.position.y + c)][k]
		for i in 7:
			vuelta.append(eje + Vector2.from_angle(-PI / 2.0 + k * PI / 2.0 + i * PI / 12.0) * c)
	vuelta.append(vuelta[0])
	_calle("asfalto", vuelta, 6.0)
	_calle("asfalto", PackedVector2Array([Vector2(70, 97), Vector2(70, 124.0 + BORDE)]), 7.0)
	_calle("asfalto", PackedVector2Array([Vector2(26, 62), Vector2(10, 61), Vector2(-BORDE, 58)]), 6.0)
	# Bloques mirando a la avenida, con el patio detrás; por fuera, lo de todos
	p.casas.append_array([["jruschovka", 43, 32, 2], ["jruschovka", 63, 32, 2], ["jruschovka", 83, 32, 2], ["jruschovka", 43, 82, 0], ["jruschovka", 83, 82, 0],
		["jruschovka", 99, 55, 1], ["jruschovka", 31, 66, 3],
		["cultura", 60, 9, 0], ["barraca", 36, 13, 0], ["consultorio", 87, 13, 0],
		["comedor", 46, 102, 2], ["tienda", 30, 102, 2], ["oficina", 79, 102, 2], ["milicia", 93, 102, 2],
		["garajes", 120, 46, 3], ["garajes", 120, 66, 3]])
	p.plazas.append_array([[59, 52, 22, 20], [61, 22, 18, 2.2]])
	_pieza("cohete" if r.randf() < 0.5 else "mosaico", 70, 58, 0)
	for q in [[60.5, 57, 90], [60.5, 67, 90], [79.5, 57, -90], [79.5, 67, -90]]:
		_pieza("banco", q[0], q[1], q[2])
	_calle("tierra", PackedVector2Array([Vector2(70, 72), Vector2(69, 82), Vector2(70, 94)]), 2.0)
	_calle("tierra", PackedVector2Array([Vector2(81, 62), Vector2(90, 72), Vector2(108, 75)]), 2.0)
	_pieza("arco", 70, 116, 0)
	for q in [[50, 22.6, 0], [92, 22.6, 0], [21.6, 45, 90], [21.6, 80, 90], [118.4, 42, -90], [118.4, 84, -90], [58, 101.2, 180], [88, 101.2, 180], [65, 110, 90], [75, 121, -90]]:
		_pieza("farola", q[0], q[1], q[2])
	_pieza("tablon", 64.5, 100.8, 10)
	_pieza("buzones", 79.5, 43, 0)
	# Casitas de los primeros obreros, en la calle de la segunda entrada
	p.parcelas.append(["dacha_torre", 1, 67, 18, 32, "s"])
	p.parcelas.append(["dacha_torre", 1, 22, 18, 32, "n"])
	p.semaforos.append_array([[Vector2(65.4, 101.4), PI], [Vector2(74.6, 92.6), 0.0]])
	var d: Dictionary = p.vestido
	d.piezas.append_array([["parada", 54, 101.6, 180], ["bicicletero", 57, 24, 0], ["poste", 30, 21.6, 0], ["poste", 110, 21.6, 0], ["poste", 117.6, 62, 90]])
	d.autos.append_array([["bus", 52, 98.4, -90, "calle", 0.8], [COMUNES, 50, 25.4, 90, "calle", 0.7], [COMUNES, 90, 25.4, 90, "calle", 0.7], [COMUNES, 27.6, 50, 0, "roto", 0.7],
		[COMUNES, 112.4, 72, 0, "calle", 0.7], ["patrullero", 97, 98.6, -90, "calle", 0.8], ["reparto", 71.8, 108, 0, "calle", 0.6]])
	d.zonas.append_array([["patio_bloque", Rect2(43, 46, 14, 16)], ["patio_bloque", Rect2(84, 46, 12, 14)], ["juegos", Rect2(44, 66, 14, 13)], ["huertas", Rect2(82, 75, 14, 6)],
		["fondo_tienda", Rect2(30, 113, 30, 5)], ["contenedores", Rect2(100, 78, 6, 4)], ["contenedores", Rect2(122, 64, 8, 2)], ["obra", Rect2(108, 104, 14, 14)]])
	_entrada(Vector2(70, 124.0 + BORDE), Vector2(0, 1))
	_entrada(Vector2(-BORDE, 58), Vector2(-1, 0))


# ---------------------------------------------------------------- piezas sueltas

func _calle(tipo: String, linea: PackedVector2Array, ancho: float) -> void:
	for i in linea.size() - 1:
		p.calles.append([tipo, linea[i].x, linea[i].y, linea[i + 1].x, linea[i + 1].y, ancho])


func _pieza(cual: String, x: float, z: float, giro: float) -> void:
	p.piezas.append([cual, x, z, giro])


func _postes(x: float, z: float) -> void:
	p.vestido.piezas.append(["poste", x, z, 0])


func _entrada(punto: Vector2, fuera: Vector2) -> void:
	p.entradas.append([punto, fuera])


## Lo más al norte (-1) o al sur (1) que llega la calle entre dos x.
func _tope(eje: Callable, a: float, b: float, lado: int) -> float:
	var t: float = eje.call(a)
	for i in 5:
		var z: float = eje.call(lerpf(a, b, i / 4.0))
		t = minf(t, z) if lado < 0 else maxf(t, z)
	return t


## Terrenos entre dos x, pegados a una calle que serpentea. Alguno queda baldío.
func _casitas(desde: float, hasta: float, eje: Callable, lado: String) -> void:
	var x := roundf(desde)
	while true:
		var q: Array = CASITAS[r.randi() % CASITAS.size()]
		var w: float = q[1]
		if x + w > hasta:
			q = CASITAS[2]
			w = q[1]
			if x + w > hasta:
				return
		var z := floorf(_tope(eje, x, x + w, -1) - 3.4 - 32.0) if lado == "n" else ceilf(_tope(eje, x, x + w, 1) + 3.4)
		if r.randf() < 0.88:
			p.parcelas.append([q[0], x, z, w, 32, lado])
		x += w + 1.0


func _fila(desde: float, hasta: float, frente: float, lado: String) -> void:
	_casitas(desde, hasta, func(_x: float) -> float: return frente + (3.4 if lado == "n" else -3.4), lado)


func _parcela(x: float, z: float, ancho: float) -> void:
	p.parcelas.append(["casa_campo", x, z, ancho, 32, "n"])


## El mismo pueblo visto en el espejo: este por oeste.
func _espejo() -> void:
	var w: float = p.tam.x
	for q in p.casas:
		var t: Vector2i = casas.tamano(q[0])
		q[1] = w - q[1] - (t.x if q[3] % 2 == 0 else t.y)
		q[3] = [0, 3, 2, 1][q[3]]
	for q in p.parcelas:
		q[1] = w - q[1] - q[3]
	for q in p.plazas:
		q[0] = w - q[0] - q[2]
	for q in p.calles:
		q[1] = w - q[1]
		q[3] = w - q[3]
	for lista in [p.piezas, p.vestido.piezas, p.vestido.autos]:
		for q in lista:
			q[1] = w - q[1]
			q[3] = -q[3]
	for q in p.vestido.zonas:
		q[1] = Rect2(w - q[1].end.x, q[1].position.y, q[1].size.x, q[1].size.y)
	for q in p.entradas:
		q[0].x = w - q[0].x
		q[1].x = -q[1].x
	for q in p.semaforos:
		q[0].x = w - q[0].x

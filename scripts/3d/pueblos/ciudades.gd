extends "res://scripts/3d/pueblos/pueblos_nuevos.gd"
## CIUDADES (ML-01, interruptor "mundo_lleno"): cuatro ciudades grandes en cuadrícula, de 16 a 30 manzanas cada una.
## Cada manzana es un barrio de casas (barrio_casas.gd) que va de eje a eje de sus cuatro calles. Las cuatro se pintan
## enteras y se recortan justo por el medio: así las manzanas se tocan sin costuras y se calculan en hilos distintos.
## Las calles del norte y del oeste de cada manzana son las suyas: ahí pone autos, faroles y paradas (las otras, el vecino).

const PX := 84.0  # de calle a calle, de este a oeste (par: el recorte del suelo va de 2 en 2 m)
const PZ := 78.0
const CALLE := 7.0
const AVENIDA := 9.0
const SALE := 8.0  # lo que asoman las avenidas fuera de la ciudad: ahí llegan los caminos

## centro = manzanas de alrededor de la plaza; medio y borde = lo demás. Cuanto más se repite, más sale.
const CIUDADES := [
	{"nombre": "Pyatiletka", "frase": "The five-year city, finished in year eleven.", "col": 6, "fil": 5, "lejos": 2100.0,
		"centro": ["comercial", "mercado", "comercial"], "medio": ["bloques", "bloques", "bloques", "parque", "comercial", "bloques"],
		"borde": ["bloques", "casitas", "bloques", "casitas", "industrial", "parque", "obra"]},
	{"nombre": "Krasnozavodsk-12", "frase": "Cities 1 to 11 are classified.", "col": 5, "fil": 5, "lejos": 2600.0,
		"centro": ["comercial", "industrial", "bloques"], "medio": ["bloques", "industrial", "bloques", "mercado", "parque"],
		"borde": ["industrial", "industrial", "casitas", "bloques", "industrial", "obra"]},
	{"nombre": "Dolgostroy", "frase": "Under construction since 1951.", "col": 5, "fil": 4, "lejos": 3300.0,
		"centro": ["obra", "comercial", "mercado"], "medio": ["obra", "bloques", "bloques"],
		"borde": ["obra", "casitas", "bloques", "obra", "casitas", "parque"]},
	{"nombre": "Ocheredgrad", "frase": "Population: still being counted, in line.", "col": 4, "fil": 4, "lejos": 3900.0,
		"centro": ["comercial", "mercado", "comercial"], "medio": ["comercial", "bloques"],
		"borde": ["casitas", "bloques", "comercial", "casitas", "parque", "industrial"]},
]
const LOCALES := ["farmacia", "panaderia", "tienda", "bar", "oficina", "consultorio"]
const PUESTOS := ["puesto_verdura", "puesto_ropa", "puesto_repuestos", "puesto_trastos", "puesto_volcado"]

var _bolsas := {}


func poner() -> void:
	var mg: Node3D = casas.mundo.mundo_grande
	if mg.carreteras_x.is_empty() or mg.carreteras_z.is_empty():
		return
	var cruz := Vector2(mg.carreteras_z[0], mg.carreteras_x[0])
	var giro := r.randf() * TAU
	var puestas: Array[Vector2] = []
	var antes := [casas.montar_ahora, casas.desmontar_ahora, casas.vista_ahora]
	casas.montar_ahora = 60.0  # (hay muchas juntas: se amueblan más de cerca)
	casas.desmontar_ahora = 100.0
	casas.vista_ahora = 300.0
	for i in CIUDADES.size():
		var c: Dictionary = CIUDADES[i]
		var tam := Vector2(c.col * PX, c.fil * PZ)
		var donde := Vector2.INF
		var mejor := 0.0
		for vuelta in 10:  # se prueban varios rumbos y gana el que la deja más lejos de las otras ciudades
			var e := _sitio(mg, cruz + Vector2.from_angle(giro + (i * 3 + vuelta) * TAU / 10.0) * float(c.lejos), tam)
			if e == Vector2.INF:
				continue
			var aire := 1800.0  # (con esto ya sobra)
			for q in puestas:
				aire = minf(aire, q.distance_to(e + tam / 2.0))
			if aire > mejor:
				mejor = aire
				donde = e
			if aire >= 1800.0:
				break
		if donde == Vector2.INF:
			push_warning("Ciudades: no hay sitio para " + c.nombre)
			continue
		puestas.append(donde + tam / 2.0)
		_ciudad(mg, i, c, (donde / 2.0).round() * 2.0, tam)
	casas.montar_ahora = antes[0]
	casas.desmontar_ahora = antes[1]
	casas.vista_ahora = antes[2]


func _ciudad(mg: Node3D, i: int, c: Dictionary, donde: Vector2, tam: Vector2) -> void:
	var medio := Vector2i(c.col / 2, c.fil / 2)
	_bolsas = {}
	for fila in c.fil:
		for col in c.col:
			var tipo := "plaza"
			var esta := Vector2i(col, fila)
			if esta != medio:
				var al_cruce: bool = col >= medio.x - 1 and col <= medio.x and fila >= medio.y - 1 and fila <= medio.y
				var orilla: bool = col == 0 or fila == 0 or col == c.col - 1 or fila == c.fil - 1
				tipo = _de_la_bolsa(c, "centro" if al_cruce else ("borde" if orilla else "medio"))
			_manzana(c, esta, medio, tipo)
			p["nombre"] = c.nombre
			p["frase"] = c.frase
			p["sin_nombre"] = true
			casas.levantar_planeado("ciudad_%d_%d_%d" % [i, col, fila], p, donde + Vector2(col * PX, fila * PZ), r)
	var zona := Rect2(donde, tam).grow(SALE)
	mg.reservar(zona)
	var av := donde + Vector2(medio.x * PX, medio.y * PZ)
	mg.pueblos.append({"r": zona, "nivel": RedCaminos.SECUNDARIA, "puntos": [
		[Vector2(zona.position.x, av.y), Vector2(-1, 0)], [Vector2(zona.end.x, av.y), Vector2(1, 0)],
		[Vector2(av.x, zona.position.y), Vector2(0, -1)], [Vector2(av.x, zona.end.y), Vector2(0, 1)]]})
	# Semáforos: a lo largo de las dos avenidas, un cruce sí y otro no
	for k in range(1, c.col):
		if (k - medio.x) % 2 == 0:
			_semaforo(mg, donde + Vector2(k * PX, medio.y * PZ), _ancho(k, medio.x), AVENIDA)
	for k in range(1, c.fil):
		if k != medio.y and (k - medio.y) % 2 == 0:
			_semaforo(mg, donde + Vector2(medio.x * PX, k * PZ), AVENIDA, CALLE)
	var l := Node3D.new()
	l.set_script(casas.LugarCasas)
	casas.add_child(l)
	l.position = Vector3(donde.x + tam.x / 2.0, 0, donde.y + tam.y / 2.0)
	l.configurar("ciudad_%d" % i, c.nombre, c.frase, maxf(tam.x, tam.y) * 0.55)


func _semaforo(mg: Node3D, cruce: Vector2, ns: float, eo: float) -> void:
	var d := Vector2(ns / 2.0 + 1.1, eo / 2.0 + 1.1)
	mg.semaforos.append([cruce - d, 0.0])
	mg.semaforos.append([cruce + d, PI])


## Saca un tipo de manzana sin repetir hasta que se acaba la lista: quedan bien repartidos.
func _de_la_bolsa(c: Dictionary, cual: String) -> String:
	if _bolsas.get(cual, []).is_empty():
		var b: Array = c[cual].duplicate()
		for i in range(b.size() - 1, 0, -1):
			var j := r.randi() % (i + 1)
			var t: String = b[i]
			b[i] = b[j]
			b[j] = t
		_bolsas[cual] = b
	return _bolsas[cual].pop_back()


func _ancho(k: int, avenida: int) -> float:
	return AVENIDA if k == avenida else CALLE


# ---------------------------------------------------------------- una manzana

func _manzana(c: Dictionary, esta: Vector2i, medio: Vector2i, tipo: String) -> void:
	p = {"tam": Vector2(PX, PZ), "parcelas": [], "casas": [], "calles": [], "plazas": [], "piezas": [], "entradas": [], "semaforos": [],
		"pueblo": {"piezas": [], "autos": [], "zonas": []}}
	var norte := esta.y == 0
	var sur: bool = esta.y == c.fil - 1
	var oeste := esta.x == 0
	var este: bool = esta.x == c.col - 1
	# Lo que se pinta: hasta el medio de cada calle; en las orillas de la ciudad, la calle entera y un poco de campo
	var a := Vector2(-12.0 if oeste else 0.0, -12.0 if norte else 0.0)
	var b := Vector2(PX + (12.0 if este else 0.0), PZ + (12.0 if sur else 0.0))
	p["recorte"] = Rect2(a, b - a)
	for k in 2:
		var w := _ancho(esta.y + k, medio.y)
		var fuera := SALE if w == AVENIDA else 0.0
		_calle("asfalto", PackedVector2Array([Vector2(-fuera if oeste else -14.0, k * PZ), Vector2(PX + (fuera if este else 14.0), k * PZ)]), w)
		w = _ancho(esta.x + k, medio.x)
		fuera = SALE if w == AVENIDA else 0.0
		_calle("asfalto", PackedVector2Array([Vector2(k * PX, -fuera if norte else -14.0), Vector2(k * PX, PZ + (fuera if sur else 14.0))]), w)
	call("_m_" + tipo)
	_de_la_calle(_ancho(esta.y, medio.y) / 2.0, _ancho(esta.x, medio.x) / 2.0, tipo)


## Lo que hay en las dos calles de la manzana (la del norte y la del oeste).
func _de_la_calle(mn: float, mo: float, tipo: String) -> void:
	var d: Dictionary = p.pueblo
	var avenida := mn > 4.0
	_pieza("farola", r.randf_range(18, 24), mn + 1.2, 180)
	_pieza("farola", r.randf_range(56, 62), -mn - 1.2, 0)
	_pieza("farola", mo + 1.2, r.randf_range(36, 44), -90)
	for x: float in [12.0, 70.0]:
		d.piezas.append(["poste", x, mn + 1.3, 180])
	if avenida or r.randf() < 0.2:
		d.piezas.append(["parada", r.randf_range(34, 48), mn + 1.4, 180])
	var especial: Array = {"comercial": ["reparto"], "mercado": ["reparto", "camioneta"], "industrial": ["camioneta", "reparto"], "plaza": ["patrullero", "ambulancia"],
		"obra": ["camioneta"]}.get(tipo, COMUNES)
	var carril := mn - 1.15
	d.autos.append([COMUNES, r.randf_range(14, 40), carril, -90, "calle", 0.65])
	d.autos.append([especial, r.randf_range(46, 70), carril, -90, "calle", 0.6])
	d.autos.append([COMUNES, r.randf_range(14, 70), -carril, 90, "calle" if r.randf() < 0.5 else "roto", 0.55])
	d.autos.append([COMUNES, mo - 1.15, r.randf_range(14, 64), 180, "calle" if r.randf() < 0.6 else "roto", 0.6])
	d.autos.append([COMUNES, 1.15 - mo, r.randf_range(14, 64), 0, "calle", 0.35])
	if avenida:
		d.autos.append(["bus", r.randf_range(30, 60), -1.6, 90 + r.randf_range(-14, 14), "roto", 0.3])


## Una hilera de edificios a lo largo de un lado de la manzana, con la puerta a la calle y el mismo aire entre todos.
func _hilera(lado: String, lista: Array, desde: float, hasta: float) -> void:
	var largos: Array[float] = []
	var total := 0.0
	var van := []
	for q: String in lista:
		var w: float = casas.tamano(q).x
		if total + w > hasta - desde:
			break
		van.append(q)
		largos.append(w)
		total += w
	var aire := (hasta - desde - total) / van.size() if not van.is_empty() else 0.0
	var s := desde + aire / 2.0
	for i in van.size():
		var fondo: float = casas.tamano(van[i]).y
		match lado:
			"n": p.casas.append([van[i], roundi(s), 8, 2])
			"s": p.casas.append([van[i], roundi(s), roundi(70.0 - fondo), 0])
			"o": p.casas.append([van[i], 8, roundi(s), 3])
			"e": p.casas.append([van[i], roundi(76.0 - fondo), roundi(s), 1])
		s += largos[i] + aire


func _varios(de: Array, n: int) -> Array:
	var quedan := de.duplicate()
	var v := []
	for i in n:
		if quedan.is_empty():
			break
		v.append(quedan.pop_at(r.randi() % quedan.size()))
	return v


## Monoblocks alrededor de un patio.
func _m_bloques() -> void:
	var local: String = LOCALES[r.randi() % LOCALES.size()]
	_hilera("n", ["jruschovka", local, "jruschovka"] if r.randf() < 0.5 else ["jruschovka", "jruschovka", "jruschovka"], 8, 76)
	_hilera("s", ["jruschovka", "jruschovka", "jruschovka"] if r.randf() < 0.6 else ["jruschovka", "barraca", "jruschovka"], 8, 76)
	if r.randf() < 0.75:
		_hilera("o", ["jruschovka"], 24, 54)
	if r.randf() < 0.75:
		_hilera("e", ["jruschovka"], 24, 54)
	_calle("tierra", PackedVector2Array([Vector2(3, 22.5), Vector2(30, 22.5), Vector2(42, 38), Vector2(56, 55.5), Vector2(81, 55.5)]), 2.0)
	p.pueblo.zonas.append_array([["juegos", Rect2(44, 24, 17, 13)], ["patio_bloque", Rect2(23, 41, 18, 13)], ["contenedores", Rect2(23, 25, 7, 4)]])
	_pieza("tendedero", 54, 49, 0)
	_pieza("alfombrero", 36, 27, 90)
	_pieza("buzones", 33, 21.5, 0)
	if r.randf() < 0.6:
		p.pueblo.piezas.append(["bicicletero", 30, 56.6, 0])
	_alamos(5, Rect2(22, 24, 40, 30))


## Negocios a las dos calles y, por el medio, el callejón de carga.
func _m_comercial() -> void:
	_hilera("n", ["supermercado"] + _varios(LOCALES, 4) if r.randf() < 0.5 else ["bar", "jruschovka"] + _varios(LOCALES, 3), 8, 76)
	_hilera("s", ["comedor"] + _varios(LOCALES, 2) + ["jruschovka"], 8, 76)
	_calle("tierra", PackedVector2Array([Vector2(2, 39), Vector2(40, 38.4), Vector2(82, 39)]), 4.5)
	p.pueblo.zonas.append_array([["fondo_tienda", Rect2(9, 25, 24, 8)], ["fondo_tienda", Rect2(44, 45, 28, 7)], ["contenedores", Rect2(52, 27, 9, 4)],
		["vereda", Rect2(26, 5.6, 22, 1.8)]])
	p.pueblo.autos.append(["reparto", 34, 38.4, 84, "calle", 0.8])
	p.pueblo.piezas.append(["bicicletero", 70, 6.4, 0])
	_pieza("tablon", 50, 6.4, 0)


func _m_plaza() -> void:
	_hilera("n", ["milicia", "consultorio", "oficina"], 8, 76)
	_hilera("s", ["cultura", "bar"], 8, 76)
	p.plazas.append([14, 25, 56, 25])
	_pieza(["estatua", "fuente", "cohete"][r.randi() % 3], 42, 37, 0)
	_pieza("busto", 22, 37, 90)
	_pieza("mosaico", 63, 37, -90)
	for x: float in [30.0, 54.0]:
		_pieza("banco", x, 29, 180)
		_pieza("banco", x, 46, 0)
		_pieza("farola", x + 4.0, 27, 180)
	_pieza("tablon", 36, 48, 0)
	p.pueblo.piezas.append_array([["bicicletero", 18, 47, 0], ["cantero", 34, 33, 0], ["cantero", 50, 33, 0], ["cantero", 34, 42, 0], ["cantero", 50, 42, 0]])
	p.pueblo.zonas.append(["vereda", Rect2(30, 5.6, 24, 1.8)])
	_alamos(6, Rect2(8, 25, 5, 26))
	_alamos(6, Rect2(71, 25, 5, 26))


## Las casitas que quedaron de cuando esto era un pueblo.
func _m_casitas() -> void:
	_casitas(8.0, 77.0, func(_x: float) -> float: return 3.6, "s")
	_casitas(8.0, 77.0, func(_x: float) -> float: return 74.4, "n")


## Talleres y depósitos detrás de un muro, con dos portones.
func _m_industrial() -> void:
	_hilera("n", ["planta_admin", "barraca"], 11, 73)
	_hilera("s", ["garajes", "barraca", "garajes"] if r.randf() < 0.5 else ["garajes", "garajes", "comedor"], 11, 73)
	p["muros"] = [[7.4, 8.0, 7.4, 32.0], [7.4, 46.0, 7.4, 70.0], [76.6, 8.0, 76.6, 32.0], [76.6, 46.0, 76.6, 70.0]]
	_calle("tierra", PackedVector2Array([Vector2(2, 39), Vector2(42, 39.6), Vector2(82, 39)]), 8.0)
	p.pueblo.zonas.append_array([["obra", Rect2(14, 47, 12, 8)], ["contenedores", Rect2(34, 48, 9, 5)], ["fondo_tienda", Rect2(50, 46, 20, 8)], ["contenedores", Rect2(58, 27, 9, 5)]])
	p.pueblo.piezas.append_array([["bloque", 10, 34, 0], ["bloque", 74, 44, 20], ["barrera", 9, 39, 90]])
	p.pueblo.autos.append_array([["camioneta", 30, 38, 80, "calle", 0.8], ["tractor", 56, 41, 200, "calle", 0.6], [COMUNES, 46, 31, 35, "roto", 0.8]])


## La feria: dos hileras de puestos mirando al paso.
func _m_mercado() -> void:
	_hilera("n", ["supermercado", "panaderia", "bar"], 8, 76)
	_hilera("s", ["comedor", "tienda", "farmacia"], 8, 76)
	p.plazas.append([10, 28, 64, 22])
	var x := 15.0
	while x < 71.0:
		for lado in 2:
			if r.randf() < 0.85:
				p.pueblo.piezas.append([PUESTOS[r.randi() % PUESTOS.size()], x + r.randf_range(-0.3, 0.3), 33.0 if lado == 0 else 45.0, (0.0 if lado == 0 else 180.0) + r.randf_range(-4, 4)])
		x += 6.0
	p.pueblo.zonas.append_array([["fondo_tienda", Rect2(10, 50.5, 26, 5)], ["contenedores", Rect2(60, 51, 9, 4)]])
	p.pueblo.piezas.append(["bicicletero", 72, 39, 90])
	p.pueblo.autos.append(["reparto", 7.6, 39, 90, "calle", 0.7])


## Lo que se iba a construir: un bloque terminado, el resto en planos.
func _m_obra() -> void:
	_hilera("n", ["jruschovka", "barraca"], 8, 76)
	if r.randf() < 0.5:
		_hilera("o", ["jruschovka"], 32, 62)
	_calle("tierra", PackedVector2Array([Vector2(82, 62), Vector2(50, 58), Vector2(38, 40), Vector2(3, 27)]), 5.0)
	p.pueblo.zonas.append_array([["obra", Rect2(48, 26, 22, 12)], ["obra", Rect2(56, 42, 16, 12)], ["obra", Rect2(24, 52, 18, 14)], ["contenedores", Rect2(26, 24, 9, 4)]])
	p.pueblo.piezas.append_array([["barrera", 77, 61, 90], ["bloque", 72, 68, 0], ["bloque", 66, 68, 0], ["bloque", 60, 68, 0], ["tablas", 46, 46, 30]])
	p.pueblo.autos.append(["camioneta", 47, 53, 30, "roto", 0.8])
	_pieza("tablon", 72, 57, -90)


func _m_parque() -> void:
	_calle("tierra", PackedVector2Array([Vector2(4, 4), Vector2(24, 22), Vector2(42, 38), Vector2(62, 58), Vector2(80, 74)]), 2.6)
	_calle("tierra", PackedVector2Array([Vector2(80, 4), Vector2(60, 20), Vector2(42, 38), Vector2(20, 60), Vector2(4, 74)]), 2.6)
	p.plazas.append([32, 29, 20, 18])
	_pieza("cohete" if r.randf() < 0.4 else "estatua", 42, 38, 0)
	for q in [[34, 32, 135], [50, 32, -135], [34, 44, 45], [50, 44, -45], [22, 26, 45], [64, 52, -135]]:
		_pieza("banco", q[0], q[1], q[2])
	_pieza("farola", 33, 38, 90)
	_pieza("farola", 51, 38, -90)
	p.casas.append(["kiosco", 40, 9, 2])
	p.pueblo.zonas.append_array([["juegos", Rect2(56, 28, 18, 15)], ["patio_bloque", Rect2(9, 32, 18, 14)]])
	p.pueblo.piezas.append_array([["arco_futbol", 32, 66, 90], ["arco_futbol", 52, 66, -90], ["bicicletero", 48, 10, 0]])
	p.pueblo["bicis"] = [[26, 30, r.randf() * 360.0, "tirada"]]
	_alamos(16, Rect2(9, 9, 66, 60))


## Árboles sueltos, lejos de las sendas y de lo que ya hay.
func _alamos(n: int, donde: Rect2) -> void:
	for i in n:
		var q := donde.position + donde.size * Vector2(r.randf(), r.randf())
		var bien := true
		for c in p.calles:
			var s := Geometry2D.get_closest_point_to_segment(q, Vector2(c[1], c[2]), Vector2(c[3], c[4]))
			bien = bien and s.distance_to(q) > c[5] / 2.0 + 1.3
		for z in p.pueblo.zonas:
			bien = bien and not z[1].has_point(q)
		for c in p.casas:
			bien = bien and not Rect2(c[1], c[2], 22, 22).grow(1.0).has_point(q)
		for z in p.piezas:
			bien = bien and Vector2(z[1], z[2]).distance_to(q) > 3.0
		if bien:
			p.pueblo.piezas.append(["alamo", q.x, q.y, r.randf() * 360.0])


## (una ciudad es larga: se mira el agua cada 40 m, que un río no se cuele entre dos muestras)
func _en_seco(mg: Node3D, z: Rect2) -> bool:
	if mg.costa == null:
		return true
	var n := Vector2i(ceili(z.size.x / 40.0), ceili(z.size.y / 40.0))
	for i in n.x + 1:
		for j in n.y + 1:
			var q := z.position + z.size * Vector2(float(i) / n.x, float(j) / n.y)
			if mg.costa.mar(q.x, q.y) > -90.0 or mg.costa.rio_dentro(q.x, q.y) > -40.0:
				return false
	return true

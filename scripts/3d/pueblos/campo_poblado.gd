extends "res://scripts/3d/pueblos/pueblos_nuevos.gd"
## EL CAMPO CON GENTE (ML-01, interruptor "mundo_lleno"): más pueblos, lugares al costado de la ruta y casas de campo.
## La ruta se queda recta donde tiene algo al lado, así que los lugares van en grupos de dos o tres
## y entre grupo y grupo queda un tramo largo y vacío, con sus curvas. Donde manda el desierto (mg.vida_en) no hay casi nada.

## [tipo, a qué distancia del cruce, nombre, frase]
const PUEBLOS := [
	["aldea", 1200.0, "Upper Potatoes", "Officially a planning error. Population 40."],
	["cruce", 1900.0, "Zavtra", "Tomorrow. The bus gets here then."],
	["aldea", 1750.0, "Bread-on-Paper", "Record harvest. On paper."],
	["obrero", 2300.0, "Tractor Number Nine", "One to eight are in repair."],
	["aldea", 2500.0, "Little Quota", "Big Quota was not met."],
	["cruce", 3000.0, "Dvoynaya Smena", "Double Shift. It never closes, it never opens."],
	["aldea", 3200.0, "Three Goats Collective", "Two goats. The third is a rumour."],
	["obrero", 3600.0, "Cementny", "Everything here is grey by decree."],
	["aldea", 3500.0, "Comrade's Rest", "Rest is permitted on alternate Sundays."],
	["aldea", 3900.0, "Pozhaluysta", "Please. Nobody has ever said it back."],
	["cruce", 4100.0, "Far Enough", "The railway ran out of rails here."],
	["aldea", 4300.0, "Last Inspection", "The inspector never left."],
]
const CASERIOS := [["Kilometre 14", "Kilometres 1 to 13 were cancelled."], ["Five Chimneys", "Four of them are for show."], ["Mud Ambassador", "Diplomatic status pending since 1964."],
	["Red Turnip", "The turnip was painted."], ["Honest Scales", "They weigh what they are told."], ["Beyond the Fence", "Nobody remembers which side."],
	["Shared Boots", "Your turn is Thursday."], ["Potemkin Corner", "Do not walk behind the houses."]]
const PARADORES := [["Canteen No. 7", "Soup: yes. Spoon: bring your own."], ["Roadside Canteen Vostok", "Open until the soup ends. It ended."], ["The Patient Driver", "Fuel arrives any year now."],
	["Buffet Progress", "Progress is served cold."], ["Tea Point 31", "Tea is out. The point remains."], ["Canteen of Two Chairs", "Please eat in shifts."]]
const GRANJAS := ["dacha", "casa_campo", "cabana", "dacha_galeria", "dacha_torre", "casa_campo", "dacha_altillo", "casa_dos"]
const REJA := 1000.0  # una casa de campo por cuadrado, más o menos

var _caserios := 0
var _paradores := 0
var _n := 0


func poner() -> void:
	var mg: Node3D = casas.mundo.mundo_grande
	if mg.carreteras_x.is_empty() or mg.carreteras_z.is_empty():
		return
	_de_la_ruta(mg)  # (primero: solo caben pegados a la ruta)
	_mas_pueblos(mg)
	_del_campo(mg)


func _mas_pueblos(mg: Node3D) -> void:
	var cruz := Vector2(mg.carreteras_z[0], mg.carreteras_x[0])
	var a := r.randf() * TAU
	for i in PUEBLOS.size():
		var q: Array = PUEBLOS[i]
		var plano := hacer(q[0])
		var donde := Vector2.INF
		for vuelta in 5:
			a += 2.39996  # (el ángulo de oro: nunca dos seguidos para el mismo lado)
			var quiero: Vector2 = cruz + Vector2.from_angle(a) * float(q[1])
			if mg.vida_en(quiero.x, quiero.y) < 0.0:
				continue
			donde = _sitio(mg, quiero, plano.tam)
			if donde != Vector2.INF:
				break
		if donde == Vector2.INF:
			continue
		_fundar(mg, plano, donde, q[2], q[3], BORDE)
		var puntos := []
		for e in plano.entradas:
			puntos.append([donde + e[0], e[1]])
		mg.pueblos.append({"r": Rect2(donde, plano.tam).grow(BORDE), "puntos": puntos, "nivel": RedCaminos.TIERRA if q[0] == "aldea" else RedCaminos.SECUNDARIA})
		for s in plano.semaforos:
			mg.semaforos.append([donde + s[0], s[1]])


func _fundar(mg: Node3D, plano: Dictionary, donde: Vector2, nombre: String, frase: String, borde: float) -> void:
	plano["nombre"] = nombre
	plano["frase"] = frase
	plano["sin_nombre"] = nombre == ""
	casas.levantar_planeado("campo_%d" % _n, plano, donde, r)
	_n += 1
	mg.reservar(Rect2(donde, plano.tam).grow(borde))


# ---------------------------------------------------------------- al costado de la ruta

func _de_la_ruta(mg: Node3D) -> void:
	var lejos: float = mg.MEDIO_MUNDO - 250.0
	for eo: bool in [true, false]:
		for eje: float in (mg.carreteras_x if eo else mg.carreteras_z):
			var m: float = mg.centro.x if eo else mg.centro.z
			for sentido: float in [-1.0, 1.0]:
				var d := r.randf_range(330.0, 480.0)
				var quedan := r.randi_range(2, 3)
				while d < lejos:
					var s := m + sentido * d
					var q := Vector2(s, eje) if eo else Vector2(eje, s)
					if mg.vida_en(q.x, q.y) >= 0.0 and _un_lugar(mg, eo, eje, s):
						quedan -= 1
						d += r.randf_range(240.0, 330.0)
					else:
						d += 90.0
					if quedan <= 0:
						quedan = r.randi_range(2, 3)
						d += r.randf_range(480.0, 800.0)  # la nada


func _un_lugar(mg: Node3D, eo: bool, eje: float, s: float) -> bool:
	var suerte := r.randf()
	var tipo := "caserio" if suerte < 0.38 else ("parador" if suerte < 0.68 else ("koljos" if suerte < 0.85 else "granja"))
	var lado := 1.0 if r.randf() < 0.5 else -1.0  # +1: al sur o al este de la ruta
	p = _vacio()
	if eo:
		call("_r_" + tipo, lado > 0.0)
	else:
		call("_calle_corta", tipo, lado > 0.0)
	for vuelta in 2:
		var separa: float = mg.ANCHO_CARRETERA / 2.0 + 5.0
		var t: Vector2 = p.tam
		var e: Vector2
		if eo:
			e = Vector2(s - t.x / 2.0, eje + separa if lado > 0.0 else eje - separa - t.y)
		else:
			e = Vector2(eje + separa if lado > 0.0 else eje - separa - t.x, s - t.y / 2.0)
		e = e.round()
		if _cabe(mg, Rect2(e, t), eo, eje):
			var n := ["", ""]
			if tipo == "caserio" and _caserios < CASERIOS.size():
				n = CASERIOS[_caserios]
				_caserios += 1
			elif tipo == "parador" and _paradores < PARADORES.size():
				n = PARADORES[_paradores]
				_paradores += 1
			_fundar(mg, p, e, n[0], n[1], 2.0)
			return true
		lado = -lado  # del otro lado de la ruta, con el plano dado vuelta
		p = _vacio()
		if eo:
			call("_r_" + tipo, lado > 0.0)
		else:
			call("_calle_corta", tipo, lado > 0.0)
	return false


## Como casas._zona_libre, pero pegado a su propia ruta.
func _cabe(mg: Node3D, z: Rect2, eo: bool, eje: float) -> bool:
	if mg.barrio.grow(120.0).intersects(z):
		return false
	for q: Rect2 in mg.reservas:
		if q.grow(24.0).intersects(z):
			return false
	for otra: float in (mg.carreteras_x + mg.carreteras_z):
		var en_x: bool = otra in mg.carreteras_z
		if en_x != eo and is_equal_approx(otra, eje):
			continue
		if en_x and otra > z.position.x - 40.0 and otra < z.end.x + 40.0:
			return false
		if not en_x and otra > z.position.y - 40.0 and otra < z.end.y + 40.0:
			return false
	for i in 9:
		for j in 9:
			var q := z.grow(12.0).position + z.grow(12.0).size * Vector2(i, j) / 8.0
			if mg.bioma(q.x, q.y) == "lago":
				return false
	return _en_seco(mg, z)


func _vacio() -> Dictionary:
	return {"tam": Vector2.ZERO, "parcelas": [], "casas": [], "calles": [], "plazas": [], "piezas": [], "entradas": [], "semaforos": [],
		"pueblo": {"piezas": [], "autos": [], "zonas": []}}


## z contada desde la ruta: al norte de ella el plano va al revés. alto = lo que mide la cosa hacia el fondo.
func _z(z: float, alto := 0.0) -> float:
	return z if p.sur else p.tam.y - z - alto


func _edificio(cual: String, x: float, z: float) -> void:
	p.casas.append([cual, roundi(x), roundi(_z(z, casas.tamano(cual).y)), 2 if p.sur else 0])


func _rect(x: float, z: float, w: float, h: float) -> Rect2:
	return Rect2(x, _z(z, h), w, h)


## Unas cuantas casas en fila mirando a la ruta, y a veces la tienda.
func _r_caserio(sur: bool) -> void:
	p["sur"] = sur
	var con_tienda := r.randf() < 0.6
	p.tam = Vector2(96 if con_tienda else 80, 40)
	var hasta: float = p.tam.x - (16.0 if con_tienda else 0.0)
	_casitas(0.0, hasta, func(_x: float) -> float: return -2.0 if sur else 42.0, "s" if sur else "n")
	if con_tienda:
		_edificio("tienda", hasta + 3, 5)
		p.pueblo.zonas.append(["fondo_tienda", _rect(hasta + 2, 17, 12, 6)])
	_calle("tierra", PackedVector2Array([Vector2(0, _z(-1.0)), Vector2(p.tam.x / 2, _z(-0.4)), Vector2(p.tam.x, _z(-1.0))]), 2.4)
	p.pueblo.piezas.append(["parada", hasta - 2.0, _z(-1.2), 180 if sur else 0])
	p.pueblo.autos.append([COMUNES, r.randf_range(10, 60), _z(-2.6), 90, "roto", 0.6])


func _r_parador(sur: bool) -> void:
	p["sur"] = sur
	p.tam = Vector2(52, 32)
	_calle("tierra", PackedVector2Array([Vector2(4, _z(-3)), Vector2(12, _z(5)), Vector2(40, _z(5)), Vector2(48, _z(-3))]), 7.0)
	_edificio("comedor" if r.randf() < 0.6 else "bar", 14, 12)
	_edificio("kiosco", 36, 11)
	_pieza("farola", 32, _z(10), 180 if sur else 0)
	_pieza("bomba", 8, _z(12), 0)
	_pieza("letrina", 45, _z(24), 180 if sur else 0)
	_pieza("banco", 32, _z(14), 180 if sur else 0)
	p.pueblo.zonas.append_array([["fondo_tienda", _rect(12, 23, 18, 7)], ["contenedores", _rect(33, 22, 8, 4)]])
	p.pueblo.piezas.append_array([["parada", 26, _z(-0.6), 180 if sur else 0], ["bicicletero", 31, _z(11.4), 0]])
	p.pueblo.autos.append_array([[["reparto", "camioneta"], 18, _z(5), 86, "calle", 0.8], [COMUNES, 34, _z(5), 95, "calle", 0.7], [COMUNES, 5, _z(19), 20, "roto", 0.7]])


## Un galpón del koljós: tractores, fardos y la casa del encargado.
func _r_koljos(sur: bool) -> void:
	p["sur"] = sur
	p.tam = Vector2(76, 44)
	_calle("tierra", PackedVector2Array([Vector2(34, _z(-4)), Vector2(35, _z(12)), Vector2(34, _z(30))]), 5.0)
	_edificio("barraca", 6, 10)
	_edificio("garajes", 42, 8)
	_edificio("cabana", 44, 28)
	_pieza("tractor", 30, _z(27), r.randf_range(0, 360))
	_pieza("pacas", 24, _z(36), 20)
	_pieza("pacas", 18, _z(38), -10)
	_pieza("pozo", 62, _z(26), 0)
	p.pueblo.zonas.append_array([["granja", _rect(4, 24, 18, 11)], ["huertas", _rect(58, 30, 16, 12)]])
	p.pueblo.autos.append_array([["tractor", 35, _z(20), 170, "calle", 0.8], ["camioneta", 39, _z(6), 15, "roto", 0.6]])


func _r_granja(sur: bool) -> void:
	_granja(sur, GRANJAS[r.randi() % GRANJAS.size()])


## Una casa sola con su terreno, el corral y lo que quedó tirado.
func _granja(sur: bool, planta: String) -> void:
	p["sur"] = sur
	p.tam = Vector2(52, 38)
	p.parcelas.append([planta, 2, 2 if sur else 4, 27, 32, "s" if sur else "n"])
	_calle("tierra", PackedVector2Array([Vector2(33, _z(-4)), Vector2(34, _z(8)), Vector2(33, _z(18))]), 3.0)
	p.pueblo.zonas.append(["granja" if r.randf() < 0.65 else "huertas", _rect(32, 21, 18, 13)])
	_pieza("pacas" if r.randf() < 0.5 else "lena", 41, _z(15), r.randf() * 360.0)
	if r.randf() < 0.45:
		_pieza("tractor", 44, _z(8), r.randf() * 360.0)
	p.pueblo.autos.append([COMUNES + ["camioneta"], 34, _z(9), r.randf_range(-20, 20), "calle" if r.randf() < 0.5 else "roto", 0.6])
	if r.randf() < 0.6:
		p.pueblo["bicis"] = [[39, _z(5), r.randf() * 360.0, "tirada"]]
	p.pueblo.piezas.append(["buzon", 30.5, _z(0.5), 180 if sur else 0])


## Junto a una ruta que va de norte a sur: una callecita de tierra que entra, con cosas a los dos lados.
func _calle_corta(tipo: String, al_este: bool) -> void:
	p["sur"] = true
	p.tam = Vector2(66 if tipo == "granja" else 82, 74)
	var w: float = p.tam.x
	_calle("tierra", PackedVector2Array([Vector2(-6, 37), Vector2(w * 0.5, 36.4), Vector2(w - 4, 37.4)]), 4.5)
	match tipo:
		"caserio":
			_casitas(1.0, w, func(_x: float) -> float: return 37.0, "n")
			_casitas(1.0, w, func(_x: float) -> float: return 37.0, "s")
		"parador":
			p.casas.append_array([["comedor", 8, 33 - casas.tamano("comedor").y, 0], ["kiosco", 27, 28, 0], ["tienda", 8, 41, 2]])
			_pieza("farola", 24, 33.4, 0)
			_pieza("bomba", 36, 32, 0)
			_parcela(44, 1, 34)
			p.pueblo.zonas.append_array([["fondo_tienda", Rect2(8, 14, 20, 7)], ["contenedores", Rect2(8, 53, 9, 4)]])
			p.pueblo.autos.append([["reparto", "camioneta"], 34, 35.6, 88, "calle", 0.8])
		"koljos":
			p.casas.append_array([["barraca", 10, 33 - casas.tamano("barraca").y, 0], ["garajes", 10, 42, 2], ["cabana", 58, 43, 2]])
			_pieza("tractor", 44, 28, 40)
			_pieza("pacas", 52, 22, 10)
			_pieza("pacas", 57, 25, -20)
			p.pueblo.zonas.append_array([["granja", Rect2(42, 8, 22, 10)], ["huertas", Rect2(36, 56, 20, 12)]])
			p.pueblo.autos.append(["tractor", 40, 38, 85, "calle", 0.7])
		"granja":
			_parcela(8, 1, 34)
			p.pueblo.zonas.append(["granja", Rect2(12, 44, 24, 13)])
			_pieza("pacas", 44, 45, 15)
			p.pueblo["bicis"] = [[46, 30, r.randf() * 360.0, "tirada"]]
	p.pueblo.autos.append([COMUNES, w - 14.0, 37, 96, "roto", 0.6])
	p.pueblo.piezas.append(["poste", 6, 33.6, 0])
	if not al_este:
		_espejo()
		for q in p.pueblo.get("bicis", []):
			q[0] = w - q[0]


# ---------------------------------------------------------------- en medio del campo

func _del_campo(mg: Node3D) -> void:
	var c := Vector2(mg.centro.x, mg.centro.z)
	for i in range(-4, 5):
		for j in range(-4, 5):
			for intento in 3:
				var q := c + (Vector2(i, j) + Vector2(r.randf_range(-0.42, 0.42), r.randf_range(-0.42, 0.42))) * REJA
				if mg.vida_en(q.x, q.y) < 0.0:
					continue
				p = _vacio()
				_granja(r.randf() < 0.5, GRANJAS[r.randi() % GRANJAS.size()])
				var e: Vector2 = (q - p.tam / 2.0).round()
				var zona := Rect2(e, p.tam).grow(14.0)
				if casas._zona_libre(zona) and _en_seco(mg, zona):
					_fundar(mg, p, e, "", "", 3.0)
					break

extends RefCounted
## LA COSTA (MS-09): dónde hay mar, río, puentes y muelles. Solo cuentas: ni nodos ni azar suelto,
## así sirve en los hilos que calculan las parcelas y sale igual en todos los jugadores con la misma
## semilla. La crea mundo_grande.gd al configurar el mundo (si Fisica.on("mar")) y la consultan
## mundo_grande (bioma, hondura del agua, carreteras), relieve (alturas y arena) y MundoVivo (tableros).
##
## El MAR ocupa todo el norte (z pequeñas). El RÍO nace en una dársena al suroeste del barrio, pasa
## pegado a su lado oeste, cruza la carretera del norte y desemboca al este del puerto. El PUERTO
## está donde la carretera del norte llega al agua.
##
## Con "agua_entra" el mar además SE METE en la tierra: una ría al oeste, un CANAL al este que parte una
## ciudad en dos (la avenida en una orilla y el microdistrito en la otra) y acaba en una laguna con una
## isla, y unas lagunas repartidas por el campo. Todo cuenta como río (rio_dentro).

const OlasBlender = preload("res://scripts/3d/mar/olas_blender.gd")
const NIVEL := 0.07  # el agua, medida en las alturas de relieve.gd (AGUA_Y - SUELO_Y)
const LEJOS_COSTA := 780.0  # del centro del barrio a la orilla del mar
const LEJOS_BOYAS := 1290.0  # la línea de boyas del Estado
const LEJOS_MURO := 1360.0  # y el muro que no se ve
const MEDIO_RIO := 12.0  # medio ancho del río
const HONDO_RIO := 3.0
const HONDO_MAR := 7.0
const ALTO_PUENTE := 3.7  # el tablero (deja unos 3 m libres para la lancha)
const RAMPA := 31.0  # metros que tarda la carretera en subir al puente
const MEDIO_TABLERO := 5.0  # medio ancho del puente
const NADA := -9999.0
const PASO_TABLA := 4.0
const MEDIO_CANAL := 14.0
const PATIO_O := 42.0  # del canal a la avenida (ahí caben el malecón y la rampa del puente)
const PATIO_E := 70.0  # del canal al microdistrito (más, porque la calle hace una curva)
const HUECO_ROTO := 11.0  # lo que le falta en medio a un puente volado


## Un brazo de agua que va de norte a sur, con el ancho y el rumbo en tablas (una muestra cada PASO_TABLA).
class Brazo:
	var x := PackedFloat32Array()
	var coseno := PackedFloat32Array()
	var medio := PackedFloat32Array()
	var z0 := 0.0
	var z1 := 0.0
	var caja := Rect2()

	func en(z: float) -> Vector3:  # (x del centro, coseno, medio ancho)
		var f := clampf((z - z0) / PASO_TABLA, 0.0, x.size() - 1.001)
		var i := floori(f)
		f -= i
		return Vector3(lerpf(x[i], x[i + 1], f), lerpf(coseno[i], coseno[i + 1], f), lerpf(medio[i], medio[i + 1], f))

	func dentro(px: float, pz: float) -> float:
		var e := en(pz)
		if pz > z1:  # (la punta es redonda)
			return e.z - Vector2(px - e.x, pz - z1).length()
		return e.z - absf(px - e.x) * e.y - maxf(z0 - pz, 0.0)


## Una laguna puesta a mano: redonda pero con la orilla que entra y sale, y a veces con una isla.
class Laguna:
	var c := Vector2.ZERO
	var radio := 50.0
	var isla := Vector2.ZERO
	var radio_isla := 0.0
	var caja := Rect2()
	var ruido: FastNoiseLite

	func dentro(px: float, pz: float) -> float:
		var v := Vector2(px, pz) - c
		var lejos := maxf(v.length(), 0.01)
		var d := radio * (1.0 + 0.4 * ruido.get_noise_2d(c.x + v.x / lejos * 170.0, c.y + v.y / lejos * 170.0)) - lejos
		if radio_isla > 0.0:
			d = minf(d, isla.distance_to(Vector2(px, pz)) - radio_isla)
		return d

var centro := Vector3.ZERO
var barrio := Rect2()
var cx := 0.0  # la carretera que lleva al puerto
var z_costa := 0.0  # la orilla del mar, sin contar entrantes y salientes
var z_boyas := 0.0
var z_muro := 0.0
var z_darsena := 0.0  # donde se acaba el río (dársena redonda)
var x_darsena := -50.0
var puentes: Array[Dictionary] = []  # {eo, fijo, a, b}: va de "a" a "b" a lo largo de la carretera
## Suelos hechos por el hombre: {r: Rect2, y: altura, tipo}. "losa" = hormigón apoyado en tierra;
## "madera" = embarcadero sobre pilotes; "puente" = tablero de un puente.
var tableros: Array[Dictionary] = []
var rampa_botes := Rect2()  # la rampa de hormigón del puerto que entra en el agua
var espigon: PackedVector2Array = []  # rompeolas con el faro en la punta
var llanos: Array[Rect2] = []  # lugares reservados después (los apunta mundo_grande.reservar)
var _llanos_cerca := ZonasCerca.new(45.0)
var zona_planta := Rect2()  # prado llano que se guarda para la central (MS-10)
var brazos: Array[Brazo] = []  # la ría y el canal ("agua_entra")
var lagunas: Array[Laguna] = []
var canal: Brazo
var ciudad := {}  # {barrio: Rect2} lo que va a las orillas del canal (ver casas.poner_barrio)
var calles_ciudad: Array = []  # [puntos]: las calles que unen los barrios con el puente volado
var z_puente_ciudad := 0.0
var _costa := FastNoiseLite.new()
var _tipo := FastNoiseLite.new()
var _x_rio := PackedFloat32Array()
var _cos_rio := PackedFloat32Array()
var _z0 := 0.0  # principio (norte) de la tabla del río
var _caja_rio := Rect2()


func configurar(mg: Node, semilla: int) -> void:
	centro = mg.centro
	barrio = mg.barrio
	cx = mg.carreteras_z[0]
	z_costa = roundf(centro.z - LEJOS_COSTA)
	z_boyas = centro.z - LEJOS_BOYAS
	z_muro = centro.z - LEJOS_MURO
	_costa.seed = semilla + 901
	_costa.frequency = 0.0032
	_costa.fractal_octaves = 3
	_tipo.seed = semilla + 902
	_tipo.frequency = 0.0026
	_tipo.fractal_octaves = 2
	_trazar_rio(mg)
	_poner_puerto()
	var m = mg.get("mundo")
	# (lo decide el mundo: una partida guardada o un invitado usan el mapa con el que se empezó)
	if m.agua_entra if m and m.get("agua_entra") != null else Fisica.on("agua_entra"):
		_meter_el_mar(mg, semilla)
	_buscar_puentes(mg)
	_poner_muelles_rio()
	if canal:
		_poner_orillas_del_canal()


# ---------------------------------------------------------------- el trazado

func _trazar_rio(mg: Node) -> void:
	z_darsena = barrio.end.y + 72.0
	var oeste: float = cx
	var este: float = cx
	for x in mg.carreteras_z:
		oeste = minf(oeste, x)
		este = maxf(este, x)
	var z := centro.z
	# De norte a sur: [z, x]
	var puntos: Array[Vector2] = [Vector2(z - 1000, este + 200), Vector2(z - 820, este + 196), Vector2(z - 700, este + 182),
		Vector2(z - 590, este + 166), Vector2(z - 500, este + 140), Vector2(z - 425, este + 84),
		Vector2(z - 362, (oeste + este) / 2.0), Vector2(z - 300, oeste - 84),
		Vector2(z - 228, minf(-52.0, oeste - 118.0)), Vector2(z - 130, -62), Vector2(barrio.position.y - 26, -51),
		Vector2(barrio.end.y + 10, -50), Vector2(z_darsena, x_darsena), Vector2(z_darsena + 60, x_darsena)]
	_z0 = puntos[0].x
	var n := ceili((puntos[-1].x - _z0) / PASO_TABLA) + 1
	var crudo := PackedFloat32Array()
	crudo.resize(n)
	var k := 0
	for i in n:
		var zz := _z0 + i * PASO_TABLA
		while k < puntos.size() - 2 and zz > puntos[k + 1].x:
			k += 1
		crudo[i] = lerpf(puntos[k].y, puntos[k + 1].y, clampf((zz - puntos[k].x) / (puntos[k + 1].x - puntos[k].x), 0.0, 1.0))
	# Las esquinas se redondean (varias pasadas de media)
	for pasada in 40:
		var otro := crudo.duplicate()
		for i in range(1, n - 1):
			otro[i] = (crudo[i - 1] + crudo[i] * 2.0 + crudo[i + 1]) / 4.0
		crudo = otro
	_x_rio = crudo
	_cos_rio.resize(n)
	var menor := INF
	var mayor := -INF
	for i in n:
		var pend := (crudo[mini(i + 1, n - 1)] - crudo[maxi(i - 1, 0)]) / (PASO_TABLA * 2.0)
		_cos_rio[i] = 1.0 / sqrt(1.0 + pend * pend)
		menor = minf(menor, crudo[i])
		mayor = maxf(mayor, crudo[i])
	_caja_rio = Rect2(menor, _z0, mayor - menor, z_darsena - _z0).grow(70.0)


## La ría, el canal con su laguna y las lagunas del campo.
func _meter_el_mar(mg: Node, semilla: int) -> void:
	var oeste: float = mg.carreteras_z.min()
	var este: float = mg.carreteras_z.max()
	var calle: float = mg.carreteras_x.max()  # la carretera que cruza el canal
	# La ría: boca ancha y se va cerrando tierra adentro
	var xr := oeste - 305.0
	_brazo([Vector3(xr - 40, z_costa - 110, 58), Vector3(xr - 25, z_costa + 40, 46), Vector3(xr + 22, z_costa + 150, 30),
		Vector3(xr - 8, z_costa + 260, 22), Vector3(xr + 26, z_costa + 350, 17), Vector3(xr + 10, z_costa + 430, 24)])
	# El canal: con curvas en el campo y recto entre los dos barrios
	var xc := par(este + 370.0)
	var m := MEDIO_CANAL
	canal = _brazo([Vector3(xc - 24, z_costa - 110, 34), Vector3(xc - 14, z_costa + 40, 24), Vector3(xc + 34, z_costa + 190, 17),
		Vector3(xc + 30, z_costa + 330, 15), Vector3(xc - 22, z_costa + 460, 15), Vector3(xc, calle - 220, m), Vector3(xc, calle - 100, m),
		Vector3(xc, calle, m), Vector3(xc, calle + 90, m), Vector3(xc + 8, calle + 150, 20)])
	var l := _laguna(Vector2(xc + 14, calle + 178), 74.0)
	l.isla = l.c + Vector2(20, 14)
	l.radio_isla = 17.0
	# Los dos barrios, cara a cara. (medidas de datos/plantas_tiendas.gd y datos/barrios.gd)
	z_puente_ciudad = calle - 50.0  # la calle mayor de la avenida
	var a := Rect2(roundf(xc - m - PATIO_O - 100.0), roundf(calle - 86.0), 100, 70)
	var b := Rect2(roundf(xc + m + PATIO_E), roundf(calle - 124.0), 120, 108)
	ciudad = {"avenida": a, "microdistrito": b}
	for z: float in mg.carreteras_x:  # (en un mapa con otra carretera por en medio, que busquen sitio como siempre)
		if z < calle - 1.0 and z > calle - 134.0:
			ciudad = {}
	if not ciudad.is_empty():
		var s := z_puente_ciudad
		calles_ciudad = [PackedVector2Array([Vector2(a.end.x - 9.0, s), Vector2(xc - m - 3.0, s)]),
			_curva(Vector2(xc + m + 3.0, s), Vector2(xc + m + 40.0, s), Vector2(b.position.x, b.position.y + 55.0))]
	# Lagunas sueltas, lejos de las carreteras y de lo que ya tiene sitio
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla + 903
	var puestas := 0
	for intento in 300:
		if puestas >= 5:
			break
		var p := Vector2(centro.x, centro.z) + Vector2.from_angle(azar.randf() * TAU) * azar.randf_range(230.0, 880.0)
		var radio := azar.randf_range(34.0, 68.0)
		if _cabe_laguna(mg, p, radio):
			var nueva := _laguna(p, radio)
			puestas += 1
			if radio > 52.0:
				nueva.isla = p + Vector2.from_angle(azar.randf() * TAU) * radio * 0.3
				nueva.radio_isla = radio * 0.17


func _cabe_laguna(mg: Node, p: Vector2, radio: float) -> bool:
	var borde := radio * 1.4
	if p.y < z_costa + 170.0 + borde or _hasta(barrio, p.x, p.y) < borde + 90.0 or _hasta(zona_planta, p.x, p.y) < borde + 60.0:
		return false
	for z: float in mg.carreteras_x:
		if absf(p.y - z) < borde + 130.0:  # (junto a la carretera van los pueblos)
			return false
	for x: float in mg.carreteras_z:
		if absf(p.x - x) < borde + 45.0:
			return false
	for r in ciudad.values():
		if _hasta(r, p.x, p.y) < borde + 40.0:
			return false
	for q in lagunas:
		if q.c.distance_to(p) < q.radio * 1.4 + borde + 120.0:
			return false
	for q in brazos:
		if q.dentro(p.x, p.y) > -borde - 70.0:
			return false
	return p.y > z_darsena + borde + 80.0 or absf(p.x - rio(p.y).x) * rio(p.y).y > borde + 90.0


## Un brazo que pasa por esos puntos (x, z, medio ancho), de norte a sur, con las esquinas redondeadas.
func _brazo(puntos: Array) -> Brazo:
	var b := Brazo.new()
	b.z0 = puntos[0].y
	b.z1 = puntos[-1].y
	var n := ceili((b.z1 - b.z0) / PASO_TABLA) + 1
	var crudo: Array[Vector2] = []
	var k := 0
	for i in n:
		var z := b.z0 + i * PASO_TABLA
		while k < puntos.size() - 2 and z > puntos[k + 1].y:
			k += 1
		var f := clampf((z - puntos[k].y) / (puntos[k + 1].y - puntos[k].y), 0.0, 1.0)
		crudo.append(Vector2(lerpf(puntos[k].x, puntos[k + 1].x, f), lerpf(puntos[k].z, puntos[k + 1].z, f)))
	for pasada in 60:
		var otro := crudo.duplicate()
		for i in range(1, n - 1):
			otro[i] = (crudo[i - 1] + crudo[i] * 2.0 + crudo[i + 1]) / 4.0
		crudo = otro
	var caja := Rect2(crudo[0].x, b.z0, 0, b.z1 - b.z0)
	var ancho := 0.0
	for i in n:
		var pend := (crudo[mini(i + 1, n - 1)].x - crudo[maxi(i - 1, 0)].x) / (PASO_TABLA * 2.0)
		b.x.append(crudo[i].x)
		b.medio.append(crudo[i].y)
		b.coseno.append(1.0 / sqrt(1.0 + pend * pend))
		caja = caja.expand(Vector2(crudo[i].x, b.z0))
		ancho = maxf(ancho, crudo[i].y)
	b.caja = caja.grow(ancho + 76.0)
	brazos.append(b)
	return b


func _laguna(c: Vector2, radio: float) -> Laguna:
	var l := Laguna.new()
	l.c = c
	l.radio = radio
	l.ruido = _costa
	l.caja = Rect2(c, Vector2.ZERO).grow(radio * 1.4 + 76.0)
	lagunas.append(l)
	return l


## Una calle que sale recta de "a", pasa por "medio" y llega derecha (de oeste a este) a "b".
static func _curva(a: Vector2, medio: Vector2, b: Vector2) -> PackedVector2Array:
	var l := PackedVector2Array([a])
	for i in 13:
		var f := i / 12.0
		l.append(Vector2(lerpf(medio.x, b.x, f), lerpf(medio.y, b.y, smoothstep(0.0, 1.0, f))))
	l.append(b + Vector2(4.0, 0))
	return l


## Por dónde va el río en esa z: (x del centro, coseno de lo torcido que va).
func rio(z: float) -> Vector2:
	var f := clampf((z - _z0) / PASO_TABLA, 0.0, _x_rio.size() - 1.001)
	var i := floori(f)
	return Vector2(lerpf(_x_rio[i], _x_rio[i + 1], f - i), lerpf(_cos_rio[i], _cos_rio[i + 1], f - i))


## Hacia dónde baja el río (hacia el mar) en esa z, como vector (x, z).
func rumbo_rio(z: float) -> Vector2:
	return (Vector2(rio(z - 4.0).x, z - 4.0) - Vector2(rio(z + 4.0).x, z + 4.0)).normalized()


## La z de la orilla del mar en esa x (recta delante del puerto).
func orilla_mar(x: float) -> float:
	var libre := smoothstep(150.0, 330.0, absf(x - cx - 10.0))
	return z_costa + (_costa.get_noise_2d(x, 0.0) * 85.0 + _costa.get_noise_2d(x * 7.0, 500.0) * 9.0) * libre


## Cuánto hay de (roca, acantilado) en la orilla del mar en esa x. (0, 0) es playa de arena.
func tipo_costa(x: float) -> Vector2:
	var libre := smoothstep(150.0, 230.0, x - cx) + smoothstep(-340.0, -420.0, x - cx)
	if libre <= 0.0:
		return Vector2.ZERO
	var n := _tipo.get_noise_2d(x, 0.0)
	return Vector2(smoothstep(-0.08, 0.04, n), smoothstep(0.08, 0.22, n)) * minf(libre, 1.0)


## Metros hacia dentro del MAR (negativo = metros de tierra hasta la orilla).
func mar(x: float, z: float) -> float:
	if z > z_costa + 330.0:
		return NADA
	var d := orilla_mar(x) - z
	return minf(d, _espigon(x, z))


## Metros hasta el rompeolas (0 o menos: encima). INF si está lejos.
func _espigon(x: float, z: float) -> float:
	if absf(x - espigon[0].x) > 60.0 or z < espigon[-1].y - 40.0 or z > espigon[0].y + 40.0:
		return INF
	var p := Vector2(x, z)
	var lejos := INF
	for i in espigon.size() - 1:
		lejos = minf(lejos, p.distance_to(Geometry2D.get_closest_point_to_segment(p, espigon[i], espigon[i + 1])))
	return minf(lejos - 5.0, p.distance_to(espigon[-1]) - 11.0)  # (la punta, más ancha: ahí va el faro)


static func par(v: float) -> float:
	return roundf(v / 2.0) * 2.0


## ¿Hay una losa de hormigón ahí? (aunque el río o el mar lleguen hasta su borde)
func losa(x: float, z: float) -> bool:
	for t in tableros:
		if t["tipo"] == "losa" and (t["r"] as Rect2).has_point(Vector2(x, z)):
			return true
	return false


## Metros hacia dentro del RÍO (negativo = metros de tierra hasta la orilla).
func rio_dentro(x: float, z: float) -> float:
	var aqui := Vector2(x, z)
	var d := NADA
	if _caja_rio.has_point(aqui):
		if z < z_darsena:
			var r := rio(z)
			d = MEDIO_RIO + sin(z * 0.05) * 1.2 - absf(x - r.x) * r.y
		d = maxf(d, 21.0 - Vector2(x - x_darsena, z - z_darsena).length())
	for b in brazos:
		if b.caja.has_point(aqui):
			d = maxf(d, b.dentro(x, z))
	for l in lagunas:
		if l.caja.has_point(aqui):
			d = maxf(d, l.dentro(x, z))
	return d


## ¿Cae cerca del río, del canal o de alguna laguna? (para descartar rápido)
func _cerca_del_rio(p: Vector2) -> bool:
	if _caja_rio.has_point(p):
		return true
	for b in brazos:
		if b.caja.has_point(p):
			return true
	for l in lagunas:
		if l.caja.has_point(p):
			return true
	return false


## Metros hacia dentro del agua (mar o río). Muy negativo si está lejos de los dos.
func agua(x: float, z: float) -> float:
	return maxf(mar(x, z), rio_dentro(x, z))


func moja(x: float, z: float) -> bool:
	return agua(x, z) > 0.0


## Si toda una parcela es mar abierto (el agua se dibuja con casillas grandes).
func mar_abierto(origen: Vector3, tam: float) -> bool:
	return origen.z + tam < z_costa - 110.0


## Metros de agua en un punto (0 en tierra).
func hondura(x: float, z: float) -> float:
	var h := 0.0
	var m := mar(x, z)
	if m > 0.0:
		var c := tipo_costa(x)
		# La playa baja despacio; en el puerto, las rocas y el acantilado se hace hondo enseguida
		var brusco := maxf(maxf(c.x * 0.6, c.y), 1.0 - smoothstep(95.0, 175.0, absf(x - cx - 35.0)))
		h = 3.5 * smoothstep(0.0, lerpf(62.0, 13.0, brusco), m + lerpf(5.0, 1.0, brusco) * smoothstep(0.0, 4.0, m)) + (HONDO_MAR - 3.5) * smoothstep(50.0, 240.0, m)
	var r := rio_dentro(x, z)
	if r > 0.0:
		h = maxf(h, HONDO_RIO * smoothstep(-0.6, 8.0, r))
	return h


## Barrios de casas: si caen al borde de una laguna, la laguna se retira (si no, su orilla tapa la calle)
var secos: Array[Rect2] = []
var _secos_cerca := ZonasCerca.new(50.0)

## Interruptor "caminos_secos": las lagunas también se retiran de las carreteras (antes quedaban
## tramos enteros bajo el agua). Se prende cuando ya se eligieron todos los lugares, para que en las
## partidas guardadas sigan donde estaban. Son las z (este-oeste) y las x (norte-sur) de cada una.
var caminos_eo: Array[float] = []
var caminos_ns: Array[float] = []
## Cuánto más allá de la caja del río se mira si hay que secar. El río seca hasta 160 m; con 60 la cuenta se
## cortaba de golpe y una laguna terminaba en una pared de tierra. Pasa a 160 también con los lugares ya elegidos.
var margen_rio := 60.0

## Cuánto hay que secar los lagos del azar (0..1): pegados al mar, al río o en el prado de la
## central no puede haber ninguno (se suma al ruido que los hace, así encogen con suavidad).
func secar(x: float, z: float) -> float:
	var s := smoothstep(-460.0, -310.0, mar(x, z)) if z < z_costa + 330.0 else 0.0
	if _caja_rio.grow(margen_rio).has_point(Vector2(x, z)):
		var dx := absf(x - rio(minf(z, z_darsena)).x) + maxf(z - z_darsena, 0.0) + maxf(_z0 - z, 0.0)
		s = maxf(s, 1.0 - smoothstep(100.0, 160.0, dx))
	for b in brazos:
		if b.caja.grow(40.0).has_point(Vector2(x, z)):
			s = maxf(s, 1.0 - smoothstep(60.0, 110.0, -b.dentro(x, z)))
	for l in lagunas:
		if l.caja.grow(40.0).has_point(Vector2(x, z)):
			s = maxf(s, 1.0 - smoothstep(60.0, 110.0, -l.dentro(x, z)))
	for r in _secos_cerca.de(secos, x, z):
		s = maxf(s, 1.0 - smoothstep(8.0, 50.0, _hasta(r, x, z)))
	if s >= 1.0:
		return 1.0
	for z_camino in caminos_eo:
		if absf(z - z_camino) < 60.0:
			s = maxf(s, 1.0 - smoothstep(9.0, 60.0, absf(z - z_camino)))
	for x_camino in caminos_ns:
		if absf(x - x_camino) < 60.0 and con_carretera(z):
			s = maxf(s, 1.0 - smoothstep(9.0, 60.0, absf(x - x_camino)))
	return maxf(s, 1.0 - smoothstep(20.0, 90.0, _hasta(zona_planta, x, z)))


## El bioma, donde manda la costa ("" = el de siempre). La playa cuenta como "campo" (sin árboles).
func bioma(x: float, z: float) -> String:
	var m := mar(x, z)
	if maxf(m, rio_dentro(x, z)) > 0.0:
		return "campo" if losa(x, z) else "lago"
	if m > -42.0:
		return "secarral" if tipo_costa(x).x > 0.5 else "campo"
	if zona_planta.has_point(Vector2(x, z)):
		return "pradera"
	return ""


## ¿Puede haber carretera ahí? (las que van al norte se acaban al llegar al puerto)
func con_carretera(z: float) -> bool:
	return z > par(z_costa) + 26.0


## Le quita a los trozos de carretera lo que cae en el mar o encima de un puente (que lleva la suya).
func cortar(trozos: Array, eo: bool) -> Array:
	var quedan := []
	var tope := par(z_costa) + 26.0
	for t in trozos:
		var a: float = t.position.x if eo else maxf(t.position.y, tope)
		var b: float = t.end.x if eo else t.end.y
		var eje: float = t.get_center().y if eo else t.get_center().x
		if eo and eje < tope:
			continue
		var partes := [[a, b]]
		for q in puentes:
			if q["eo"] == eo and absf(q["fijo"] - eje) < 1.0:
				var nuevas := []
				for p in partes:
					nuevas.append([p[0], minf(p[1], q["a"] - 3.0)])
					nuevas.append([maxf(p[0], q["b"] + 3.0), p[1]])
				partes = nuevas
		for p in partes:
			if p[1] - p[0] > 0.01:
				quedan.append(Rect2(p[0], t.position.y, p[1] - p[0], t.size.y) if eo else Rect2(t.position.x, p[0], t.size.x, p[1] - p[0]))
	return quedan


## Lo que necesita el dibujo del agua en un punto (ver shaders/agua.gdshader): cuánto es mar (0 río),
## metros a la orilla y cuánto rompen las olas ahí (en el puerto, casi nada).
func para_agua(x: float, z: float) -> Vector3:
	var m := mar(x, z)
	return Vector3(smoothstep(-45.0, 6.0, m), clampf(m, -20.0, 200.0), lerpf(0.12, 1.0, smoothstep(95.0, 170.0, absf(x - cx - 25.0))))


# ---------------------------------------------------------------- alturas

## La altura del suelo contando la costa. "h" es la que tendría sin mar (relieve.gd).
func altura(x: float, z: float, h: float) -> float:
	var m := mar(x, z)
	var r := rio_dentro(x, z)
	if m <= -320.0 and r <= -70.0:
		return h
	if rampa_botes.has_area():
		var lejos := _hasta(rampa_botes, x, z)
		if lejos <= 0.0:
			return _alto_rampa(z)
		# Los costados de la rampa bajan de a poco al fondo (si no, se veía un rectángulo claro bajo el agua)
		if lejos < 5.0 and maxf(m, r) > 0.0 and not tableros.any(func(t): return t["tipo"] == "losa" and _hasta(t["r"], x, z) <= 0.0):
			return lerpf(_alto_rampa(z), minf(h, NIVEL - hondura(x, z)), smoothstep(0.0, 5.0, lejos + _costa.get_noise_2d(x * 12.0, z * 12.0)))
	# Bajo las losas el suelo queda justo debajo; su talud se esconde dentro del bloque
	for t in tableros:
		if t["tipo"] == "losa" and _hasta((t["r"] as Rect2).grow(-1.9), x, z) <= 0.0:
			return t["y"] - 0.1
	if maxf(m, r) > 0.0:
		var e := _espigon(x, z)
		if e < 9.0:
			return maxf(NIVEL - hondura(x, z), lerpf(1.15, NIVEL - 3.5, smoothstep(0.0, 9.0, e)))
		return minf(h, NIVEL - hondura(x, z))
	var tm := -m
	var tr := -r
	# De la orilla hacia dentro: playa que sube despacio, o roca, o acantilado bajo
	var c := tipo_costa(x) if tm < 320.0 else Vector2.ZERO
	var p := 0.0
	if tm < 320.0:
		p = NIVEL + 0.18 * smoothstep(0.0, 3.0, tm) + 1.1 * smoothstep(2.0, 45.0, tm)
		p += c.x * 1.3 * smoothstep(0.0, 6.0, tm) + c.y * 4.2 * smoothstep(0.5, 6.0, tm)
		if c.x > 0.0:
			p += c.x * absf(_costa.get_noise_2d(x * 40.0, z * 40.0)) * 2.4 * smoothstep(0.0, 3.0, tm) * (1.0 - smoothstep(12.0, 34.0, tm))
		p *= 1.0 - smoothstep(90.0, 300.0, tm)
		h *= smoothstep(18.0, 120.0, tm)
	if tr < 70.0:
		var w := smoothstep(4.0, 60.0, tr)
		p = lerpf(NIVEL + 0.5 * smoothstep(0.0, 4.5, tr), p, w)
		h *= w
		p *= smoothstep(0.0, 14.0, _hasta(barrio, x, z))
	# El prado de la central, a ras (altura 0): su piso y sus muros están hechos a esa altura
	p *= smoothstep(4.0, 50.0, _hasta(zona_planta, x, z))
	# Lo mismo los lugares hechos a altura 0 (si no, la gasolinera grande quedaba enterrada un metro)
	for l in _llanos_cerca.de(llanos, x, z):
		var a := _hasta(l, x, z)
		if a < 45.0:
			p *= smoothstep(4.0, 45.0, a)
	h += p
	# Bajo las losas de hormigón el suelo queda justo debajo, y alrededor se acomoda
	for t in tableros:
		if t["tipo"] != "losa":
			continue
		var d := _hasta(t["r"], x, z)
		if d < 18.0:
			h = lerpf(t["y"] - 0.1, h, smoothstep(1.5, 18.0, d))
	var esp := _espigon(x, z)
	if esp < 6.0:
		h = maxf(h, lerpf(1.15, NIVEL, smoothstep(0.0, 6.0, esp)))
	# Terraplenes de los puentes
	for q in puentes:
		var l := absf((z if q["eo"] else x) - q["fijo"])
		if l > 14.0:
			continue
		var s: float = x if q["eo"] else z
		var fuera := maxf(maxf(q["a"] - s, s - q["b"]), 0.0)
		if fuera > RAMPA + 8.0:
			continue
		var k := clampf(1.0 - (fuera - 4.0) / RAMPA, 0.0, 1.0)
		k = lerpf(k, smoothstep(0.0, 1.0, k), 0.6)
		h = lerpf(h, maxf(h, ALTO_PUENTE + 0.04), k * (1.0 - smoothstep(MEDIO_TABLERO + 0.6, 13.0, l)))
	return h


func _alto_rampa(z: float) -> float:
	return lerpf(0.6, -1.35, clampf((rampa_botes.end.y - 1.0 - z) / (rampa_botes.size.y - 2.0), 0.0, 1.0))


## ¿Toca esa zona la rampa de tierra de un puente? (ver "Terraplenes" en altura(): ahí el suelo sube
## varios metros, y un edificio hecho a altura 0 quedaba con el frente enterrado).
func junto_a_puente(zona: Rect2) -> bool:
	for q in puentes:
		var largo: float = q["b"] - q["a"] + (RAMPA + 8.0) * 2.0
		var inicio := Vector2(q["a"] - RAMPA - 8.0, q["fijo"] - 14.0)
		var rampa := Rect2(inicio, Vector2(largo, 28.0)) if q["eo"] else Rect2(inicio.y, inicio.x, 28.0, largo)
		if rampa.intersects(zona):
			return true
	return false


## ¿Hay un embarcadero de madera encima de ese punto?
func sobre_madera(x: float, z: float) -> bool:
	for t in tableros:
		if t["tipo"] == "madera" and (t["r"] as Rect2).has_point(Vector2(x, z)):
			return true
	return false


## Los muelles de madera como rayas para los mapas: [punta, punta, ancho].
func pasarelas() -> Array:
	var sale := []
	for t in tableros:
		if t["tipo"] == "madera":
			var r: Rect2 = t["r"]
			var c := r.get_center()
			var m := Vector2(r.size.x / 2.0, 0) if r.size.x > r.size.y else Vector2(0, r.size.y / 2.0)
			sale.append([c - m, c + m, minf(r.size.x, r.size.y)])
	return sale


## Altura de lo que se pisa por encima del suelo (puente, muelle), o -INF si ahí no hay nada.
func tablero(x: float, z: float) -> float:
	if tableros.is_empty() or (z > z_costa + 60.0 and not _cerca_del_rio(Vector2(x, z))):
		return -INF
	for t in tableros:
		if (t["r"] as Rect2).has_point(Vector2(x, z)):
			return t["y"]
	return -INF


## Lo mismo, sabiendo a qué altura estás: quien va por debajo del puente (o por el agua, junto al
## muelle) no sube de golpe.
func pisa(p: Vector3) -> float:
	var y := tablero(p.x, p.z)
	return y if y > -INF and p.y > y - 0.75 else -INF


# ---------------------------------------------------------------- materiales del suelo

## Cambia la mezcla de relieve.mezcla(): arena en la playa, grava entre las rocas, barro en el río.
func mezclar(x: float, z: float, v: PackedFloat32Array) -> PackedFloat32Array:
	var m := mar(x, z)
	var r := rio_dentro(x, z)
	if m < -90.0 and r < -16.0:
		return v
	var c := tipo_costa(x)
	# (la franja donde la arena se funde corre entera con el ruido: siempre 18 m de ancho, nunca un corte)
	var desde := -46.0 - _costa.get_noise_2d(x * 9.0, z * 9.0) * 26.0
	var arena := smoothstep(desde, desde + 18.0, m) * (1.0 - c.x * (0.85 if m < 0.0 else 0.3))
	var grava := smoothstep(-16.0, -4.0, m) * c.x * 0.8
	var esp := _espigon(x, z)
	if esp < 5.0:
		grava = maxf(grava, 0.95)
		arena = 0.0
	var tierra := 0.0
	if r > -16.0:
		tierra = smoothstep(-9.0, -1.0, r) * 0.8
		arena = maxf(arena, smoothstep(0.5, 3.0, r) * 0.7)
	for q in puentes:  # (de a poco, sin que se vea un recuadro alrededor del puente)
		var al_lado := absf((z if q["eo"] else x) - q["fijo"])
		var a_lo_largo := absf((x if q["eo"] else z) - (q["a"] + q["b"]) / 2.0)
		tierra *= 1.0 - 0.5 * (1.0 - smoothstep(8.0, 18.0, al_lado)) * (1.0 - smoothstep(48.0, 64.0, a_lo_largo))
	var queda := 1.0 - maxf(maxf(arena, grava), tierra)
	for i in [0, 2, 4]:
		v[i] *= queda
	v[1] = maxf(v[1] * queda, tierra * (1.0 - arena))
	v[3] = maxf(v[3] * queda, arena)
	v[5] = maxf(v[5] * queda, grava)
	return v


## Lo que devuelve relieve.orilla() cerca de mi agua (ver allí): < 0 dentro, 0 en el borde, 1 lejos.
func orilla(x: float, z: float) -> float:
	var m := mar(x, z)
	var r := rio_dentro(x, z)
	if tablero(x, z) > -INF and (maxf(m, r) <= 0.0 or losa(x, z)):
		return 1.0  # (debajo de un puente o de un muelle de madera sí hay agua)
	if m > 0.0:
		return -0.05 - 0.03 * smoothstep(0.0, 1.0, hondura(x, z) / 3.5)  # (sin nenúfares en el mar)
	if r > 0.0:
		return -0.08 * hondura(x, z) / HONDO_RIO
	var o := 1.0
	if r > -30.0:
		o = 0.004 * -r
	if m > -4.0:
		o = minf(o, 0.031 + 0.008 * -m)  # arena mojada, pero sin juncos ni charcos
	return o


# ---------------------------------------------------------------- lo que se construye

func _poner_puerto() -> void:
	# (todo en números pares: las casillas del agua y del suelo miden 2 m)
	var b := par(z_costa)
	var x := par(cx)
	tableros.append({"r": Rect2(x - 42.0, b - 14.0, 126.0, 40.0), "y": 1.0, "tipo": "losa", "nombre": "puerto"})
	tableros.append({"r": Rect2(x + 26.0, b - 62.0, 4.0, 48.0), "y": 1.0, "tipo": "madera", "nombre": "muelle"})
	tableros.append({"r": Rect2(x + 16.0, b - 66.0, 24.0, 4.0), "y": 1.0, "tipo": "madera", "nombre": "punta"})
	rampa_botes = Rect2(x - 58.0, b - 14.0, 10.0, 24.0)
	espigon = PackedVector2Array([Vector2(x + 112.0, b + 14.0), Vector2(x + 118.0, b - 34.0), Vector2(x + 104.0, b - 92.0)])
	# Embarcadero de la playa, al oeste
	var xp := x - 210.0
	tableros.append({"r": Rect2(xp, par(orilla_mar(xp)) - 34.0, 2.0, 42.0), "y": 0.8, "tipo": "madera", "nombre": "playa"})
	zona_planta = Rect2(x - 652.0, par(centro.z) - 684.0, 260.0, 200.0)


func _buscar_puentes(mg: Node) -> void:
	for z in mg.carreteras_x:
		if z > z_darsena - 24.0 or z < z_costa:
			continue
		var a := INF
		var b := -INF
		for k in range(-5, 6):
			var r := rio(z + k)
			a = minf(a, r.x - (MEDIO_RIO + 1.3) / r.y)
			b = maxf(b, r.x + (MEDIO_RIO + 1.3) / r.y)
		_puente(true, z, a, b)
	if canal:
		for z in mg.carreteras_x:
			if z > z_costa + 60.0 and z < canal.z1 - 20.0:
				var e := canal.en(z)
				_puente(true, z, e.x - (e.z + 1.3) / e.y, e.x + (e.z + 1.3) / e.y)
		if not ciudad.is_empty():  # el que une los dos barrios: volado
			var e := canal.en(z_puente_ciudad)
			_puente(true, z_puente_ciudad, e.x - e.z - 1.3, e.x + e.z + 1.3, true)
	for x in mg.carreteras_z:
		var a := INF
		var b := -INF
		var z := z_costa + 60.0
		while z < z_darsena:
			if rio_dentro(x - 5.0, z) > -0.5 or rio_dentro(x, z) > -0.5 or rio_dentro(x + 5.0, z) > -0.5:
				a = minf(a, z)
				b = maxf(b, z)
			z += 1.0
		if b > a:
			_puente(false, x, a, b)


## "roto": volado por la mitad. Se sube por las dos orillas, pero en medio faltan HUECO_ROTO metros.
func _puente(eo: bool, fijo: float, a: float, b: float, roto := false) -> void:
	puentes.append({"eo": eo, "fijo": fijo, "a": a, "b": b, "roto": roto})
	var trozos := [[a - 3.0, b + 3.0]]
	if roto:
		var medio := (a + b) / 2.0
		trozos = [[a - 3.0, medio - HUECO_ROTO / 2.0], [medio + HUECO_ROTO / 2.0, b + 3.0]]
	for t in trozos:
		var largo: float = t[1] - t[0]
		var r := Rect2(t[0], fijo - MEDIO_TABLERO, largo, MEDIO_TABLERO * 2.0) if eo else Rect2(fijo - MEDIO_TABLERO, t[0], MEDIO_TABLERO * 2.0, largo)
		tableros.append({"r": r, "y": ALTO_PUENTE + 0.04, "tipo": "puente", "nombre": "puente"})


## Las dos orillas de la ciudad partida: hormigón, embarcaderos frente a frente (se cruza en bote) y el de la isla.
func _poner_orillas_del_canal() -> void:
	if not ciudad.is_empty():
		var z0 := par(z_puente_ciudad)
		var x := canal.en(z0).x
		var oeste := par(x - MEDIO_CANAL)
		var este := par(x + MEDIO_CANAL)
		for t in [[z0 - 74.0, 60.0], [z0 + 14.0, 22.0]]:
			tableros.append({"r": Rect2(oeste - 6.0, t[0], 10.0, t[1]), "y": 0.75, "tipo": "losa", "nombre": "malecon_oeste"})
			tableros.append({"r": Rect2(este - 4.0, t[0], 10.0, t[1]), "y": 0.75, "tipo": "losa", "nombre": "malecon"})
		tableros.append({"r": Rect2(oeste + 4.0, z0 - 30.0, 6.0, 2.0), "y": 0.72, "tipo": "madera", "nombre": "canal_oeste"})
		tableros.append({"r": Rect2(este - 10.0, z0 - 48.0, 6.0, 2.0), "y": 0.72, "tipo": "madera", "nombre": "canal_este"})
	var l := lagunas[0]
	tableros.append({"r": Rect2(par(l.isla.x - l.radio_isla) - 8.0, par(l.isla.y), 12.0, 2.0), "y": 0.72, "tipo": "madera", "nombre": "isla"})
	var ria := brazos[0]
	var zr := par(ria.z1 - 10.0)
	var e := ria.en(zr)
	tableros.append({"r": Rect2(par(e.x + e.z / e.y) - 8.0, zr, 12.0, 2.0), "y": 0.72, "tipo": "madera", "nombre": "ria"})


## Orilla de hormigón a lo largo del barrio, a los dos lados del puente, y embarcaderos chicos.
func _poner_muelles_rio() -> void:
	var tramos := [[barrio.position.y - 8.0, barrio.end.y + 8.0]]
	for q in puentes:
		if not q["eo"]:
			continue
		var nuevos := []
		for t in tramos:
			for par in [[t[0], minf(t[1], q["fijo"] - 12.0)], [maxf(t[0], q["fijo"] + 12.0), t[1]]]:
				if par[1] - par[0] > 8.0:
					nuevos.append(par)
		tramos = nuevos
	for t in tramos:
		var xr := par(rio((t[0] + t[1]) / 2.0).x + MEDIO_RIO)
		tableros.append({"r": Rect2(xr - 4.0, par(t[0]), 10.0, par(t[1] - t[0])), "y": 0.75, "tipo": "losa", "nombre": "malecon"})
	if not tramos.is_empty():
		var t: Array = tramos[-1]
		var zc: float = (t[0] + t[1]) / 2.0
		tableros.append({"r": Rect2(par(rio(zc).x + MEDIO_RIO) - 10.0, par(zc), 6.0, 2.0), "y": 0.72, "tipo": "madera", "nombre": "barrio"})
	# Uno de pescadores, río abajo, pasado el puente del norte
	var z := par(centro.z - 540.0)
	var lado := rio(z)
	tableros.append({"r": Rect2(par(lado.x - MEDIO_RIO / lado.y) - 6.0, z, 12.0, 2.0), "y": 0.72, "tipo": "madera", "nombre": "pescadores"})


## Lugares que hay que guardar para que nadie más construya ni crezca nada.
func reservas() -> Array[Rect2]:
	var l: Array[Rect2] = [zona_planta]
	for t in tableros:
		if t["tipo"] == "losa":
			l.append(t["r"])
	for r: Rect2 in ciudad.values():
		l.append(r.grow_individual(5, 5, 5, 13))
	for calle in calles_ciudad:  # (que no crezcan árboles en la calle del puente volado)
		var caja := Rect2(calle[0], Vector2.ZERO)
		for p in calle:
			caja = caja.expand(p)
		l.append(caja.grow(5.0))
	return l


## ¿Está sobre un puente o en su rampa? (para no dejar coches, postes ni carteles ahí)
func en_puente(x: float, z: float, margen := 0.0) -> bool:
	for q in puentes:
		var l := absf((z if q["eo"] else x) - q["fijo"])
		var s: float = x if q["eo"] else z
		if l < 13.0 + margen and s > q["a"] - RAMPA - margen and s < q["b"] + RAMPA + margen:
			return true
	return false


## ¿Estorba poner algo aquí? (agua, puente, muelle o fuera de la costa)
func estorba(x: float, z: float, margen := 2.0) -> bool:
	return agua(x, z) > -margen or en_puente(x, z) or tablero(x, z) > -INF


## Para lo que se pone a lo largo de las carreteras (postes, carteles, barriles): además de lo
## anterior, nada al norte de donde la carretera se acaba.
func impide(x: float, z: float, eo := true) -> bool:
	return estorba(x, z, 1.5) or (not eo and not con_carretera(z - 6.0)) or z < par(z_costa) + 4.0


## La z donde se acaban las carreteras que van al norte.
func fin_carretera() -> float:
	return par(z_costa) + 26.0


## Color para los mapas (transparente = que lo pinte el mapa como siempre).
func color_mapa(x: float, z: float) -> Color:
	var m := mar(x, z)
	var r := rio_dentro(x, z)
	if m < -45.0 and r < -40.0:
		return Color(0, 0, 0, 0)
	var y := tablero(x, z)
	if y > 3.0:
		return Color(0.66, 0.64, 0.58)  # puente
	if y > -INF:
		return Color(0.5, 0.49, 0.46) if losa(x, z) else Color(0.5, 0.36, 0.22)
	if m > 0.0:
		return Color(0.2, 0.36, 0.48).lerp(Color(0.1, 0.2, 0.31), smoothstep(10.0, 260.0, m))
	if r > 0.0:
		return Color(0.2, 0.36, 0.48)
	if m > -36.0:
		return Color(0.4, 0.39, 0.36) if tipo_costa(x).x > 0.5 else Color(0.72, 0.64, 0.46)
	return Color(0, 0, 0, 0)


static func _hasta(r: Rect2, x: float, z: float) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return sqrt(dx * dx + dz * dz)


# ---------------------------------------------------------------- oleaje

## Altura de la ola en un punto del mar (la misma cuenta que el shader del agua, "ola_mar").
func ola(x: float, z: float, t: float) -> float:
	var fuerza := smoothstep(2.0, 90.0, mar(x, z))
	if fuerza <= 0.0:
		return 0.0
	if Fisica.on("agua_blender"):
		return OlasBlender.altura(x, z, t) * fuerza
	return ((sin(z * 0.2 + x * 0.05 + t * 0.9) * 0.5 + sin(x * 0.16 - z * 0.1 + t * 0.7) * 0.32
		+ sin((x + z) * 0.31 + t * 1.3) * 0.18)) * 0.24 * fuerza


## La ola bajo un barco: (altura, cabeceo, balanceo) para esa posición y ese tamaño.
func ola_barco(donde: Transform3D, medio_largo: float, medio_ancho: float, agua_nodo: Node) -> Vector3:
	if agua_nodo == null:
		return Vector3.ZERO
	var t: float = agua_nodo.t
	var o := donde.origin
	var proa := o - donde.basis.z.normalized() * medio_largo
	var popa := o + donde.basis.z.normalized() * medio_largo
	var der := o + donde.basis.x.normalized() * medio_ancho
	var izq := o - donde.basis.x.normalized() * medio_ancho
	return Vector3(ola(o.x, o.z, t),
		atan2(ola(proa.x, proa.z, t) - ola(popa.x, popa.z, t), medio_largo * 2.0) * 1.6,
		atan2(ola(der.x, der.z, t) - ola(izq.x, izq.z, t), medio_ancho * 2.0) * 1.6)

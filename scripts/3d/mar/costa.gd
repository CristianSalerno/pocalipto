extends RefCounted
## LA COSTA (MS-09): dónde hay mar, río, puentes y muelles. Solo cuentas: ni nodos ni azar suelto,
## así sirve en los hilos que calculan las parcelas y sale igual en todos los jugadores con la misma
## semilla. La crea mundo_grande.gd al configurar el mundo (si Fisica.on("mar")) y la consultan
## mundo_grande (bioma, hondura del agua, carreteras), relieve (alturas y arena) y MundoVivo (tableros).
##
## El MAR ocupa todo el norte (z pequeñas). El RÍO nace en una dársena al suroeste del barrio, pasa
## pegado a su lado oeste, cruza la carretera del norte y desemboca al este del puerto. El PUERTO
## está donde la carretera del norte llega al agua.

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
var zona_planta := Rect2()  # prado llano que se guarda para la central (MS-10)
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
	_buscar_puentes(mg)
	_poner_muelles_rio()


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
	if not _caja_rio.has_point(Vector2(x, z)):
		return NADA
	var d := NADA
	if z < z_darsena:
		var r := rio(z)
		d = MEDIO_RIO + sin(z * 0.05) * 1.2 - absf(x - r.x) * r.y
	return maxf(d, 21.0 - Vector2(x - x_darsena, z - z_darsena).length())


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
	for r in secos:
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
	for l in llanos:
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
	if tableros.is_empty() or (z > z_costa + 60.0 and not _caja_rio.has_point(Vector2(x, z))):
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


func _puente(eo: bool, fijo: float, a: float, b: float) -> void:
	puentes.append({"eo": eo, "fijo": fijo, "a": a, "b": b})
	var largo := b - a + 6.0
	var r := Rect2(a - 3.0, fijo - MEDIO_TABLERO, largo, MEDIO_TABLERO * 2.0) if eo else Rect2(fijo - MEDIO_TABLERO, a - 3.0, MEDIO_TABLERO * 2.0, largo)
	tableros.append({"r": r, "y": ALTO_PUENTE + 0.04, "tipo": "puente", "nombre": "puente"})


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

## Altura de la ola en un punto del mar (la misma cuenta que shaders/agua.gdshader, "olas_mar").
func ola(x: float, z: float, t: float) -> float:
	var fuerza := smoothstep(2.0, 90.0, mar(x, z))
	if fuerza <= 0.0:
		return 0.0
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

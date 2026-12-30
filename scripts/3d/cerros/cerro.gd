extends RefCounted
## UN CERRO (solo cuentas, sin nodos: se consulta desde los hilos que calculan las parcelas).
## Sale de un sitio, un frente (hacia qué lado está la carretera), una cantidad de vueltas y una altura.
## Sabe: qué altura tiene la ladera, por dónde va el camino en S, dónde hay sitio llano para construir
## y qué forma tiene la cueva de dentro.
##
## Dos maneras de medir:
##   local  Vector2(u, v): metros desde el centro; v va hacia la carretera, u hacia un lado.
##   cueva  Vector2(s, l): s = metros hacia dentro desde la boca, l = hacia un lado.

const ANGULO := 0.87  # hasta dónde llega cada tramo del camino, a cada lado del frente (radianes)
const CIMA := 36.0  # radio del llano de arriba
const BAJA := 22.0  # metros que se acerca al centro cada tramo largo
const VUELTA := 18.0  # metros entre un tramo y el siguiente, en la curva cerrada
const MEDIO_CAMINO := 3.1
const LLANO_CAMINO := 4.6  # hasta aquí el suelo tiene justo la altura del camino
const TALUD := 17.0  # hasta aquí se nota el camino en la ladera
const CELDA := 12.0
const PISO := 0.3  # altura del suelo de la cueva en la boca
const MEDIA_BOCA := 3.0
const NADA := INF

var numero := 0
var nombre := ""
var tipo := "radio"  # qué hay arriba: "radio", "observatorio" o "monumento"
var semilla := 0
var centro := Vector2.ZERO
var frente := Vector2(0, 1)
var lado := Vector2(1, 0)
var alto := 60.0
var radio := 180.0
var zona := Rect2()
var pie := Vector2.ZERO  # donde el camino toca la carretera (en metros del mundo)
var pie_dir := Vector2.ZERO  # hacia dónde sale de ella

var camino := PackedVector2Array()  # local, un punto cada 3 m
var alturas := PackedFloat32Array()
var tramo := PackedInt32Array()  # a qué tramo pertenece cada punto (para mezclar los que se acercan)
var llanos: Array = []  # {"p": local, "r": radio, "h": altura, "mira": Vector2 local, "que": String}
var senda := PackedVector2Array()  # caminito de tierra del pie a la cueva (local)
var _celdas := {}
var _perfil_r := PackedFloat32Array()  # de fuera adentro
var _perfil_h := PackedFloat32Array()
var _ruido := FastNoiseLite.new()
var _cresta := FastNoiseLite.new()

# --- la cueva
var cueva_lado := 1.0  # +1 o -1: a qué lado del cerro está la boca
var boca := 0.0  # distancia del centro a la boca (en metros, siempre par)
var pasillos: Array = []  # [a, b, medio ancho]
var salas: Array = []  # [centro, radio, qué es]
var cueva_caja := Rect2()  # en medidas de la cueva
var cueva_mundo := Rect2()


func crear(p_centro: Vector2, p_frente: Vector2, vueltas: int, p_alto: float, p_semilla: int) -> void:
	centro = p_centro
	frente = p_frente
	lado = Vector2(-frente.y, frente.x)
	alto = p_alto
	semilla = p_semilla
	radio = radio_para(vueltas)
	var m := radio + 10.0
	zona = Rect2(centro - Vector2(m, m), Vector2(m, m) * 2.0)
	_ruido.seed = semilla
	_ruido.frequency = 0.02
	_ruido.fractal_octaves = 3
	_cresta.seed = semilla + 1
	_cresta.frequency = 0.013
	_cresta.fractal_octaves = 2
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash("cerro_%d" % semilla)
	_trazar_camino(vueltas, 1.0 if rnd.randf() < 0.5 else -1.0)
	cueva_lado = 1.0 if rnd.randf() < 0.5 else -1.0
	_trazar_cueva(rnd)


static func radio_para(vueltas: int) -> float:
	return CIMA + 12.0 + BAJA * (vueltas - 1) + VUELTA * (vueltas - 1) + 26.0


# ---------------------------------------------------------------- medidas

func a_local(x: float, z: float) -> Vector2:
	var d := Vector2(x, z) - centro
	return Vector2(d.dot(lado), d.dot(frente))


func a_mundo(p: Vector2) -> Vector2:
	return centro + lado * p.x + frente * p.y


func a_cueva(p: Vector2) -> Vector2:
	return Vector2(boca - p.x * cueva_lado, p.y)


func de_cueva(c: Vector2) -> Vector2:
	return a_mundo(Vector2((boca - c.x) * cueva_lado, c.y))


# ---------------------------------------------------------------- el camino en S

static func _polar(r: float, a: float) -> Vector2:
	return Vector2(sin(a), cos(a)) * r


func _trazar_camino(vueltas: int, empieza: float) -> void:
	var p := PackedVector2Array()
	var t := PackedInt32Array()
	var largo_pie := radio + 14.0
	pie = a_mundo(Vector2(0, largo_pie))
	pie_dir = -frente
	# Entrada: recta desde la carretera y curva suave hasta el primer tramo
	var r := radio - 26.0
	var giro := 15.0
	var v := largo_pie - 2.5
	while v > r + giro:
		p.append(Vector2(0, v))
		t.append(0)
		v -= 2.0
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		p.append(Vector2(empieza * giro * (1.0 - cos(a)), r + giro - giro * sin(a)))
		t.append(0)
	var s := empieza
	var desde := giro / r * 1.0
	for i in vueltas:
		# Cada tramo cruza el frente y se va acercando al centro
		var ultimo := i == vueltas - 1
		var r2 := r - (12.0 if i == 0 or ultimo else BAJA)
		if vueltas == 1:
			r2 = CIMA + 12.0
		if ultimo:
			r2 = CIMA + 12.0
		var a0 := desde if i == 0 else -s * ANGULO
		if i == 0:
			a0 = desde * s
		var a1 := s * (ANGULO if not ultimo else 0.25)
		var pasos := maxi(4, ceili(absf(a1 - a0) * r / 3.0))
		for k in range(1, pasos + 1):
			var f := float(k) / pasos
			p.append(_polar(lerpf(r, r2, f), lerpf(a0, a1, f)))
			t.append(i)
		var e := _polar(1.0, a1)
		var tg := Vector2(cos(a1), -sin(a1)) * s
		if ultimo:
			# Último giro: entra al llano de arriba
			var c := e * (r2 - 13.0)
			for k in range(1, 8):
				var a := PI * 0.5 * k / 7.0
				p.append(c + e * 13.0 * cos(a) + tg * 13.0 * sin(a))
				t.append(i)
			var fin := p[-1]
			for k in range(1, 8):
				p.append(fin - e * 3.0 * k)
				t.append(i)
		else:
			# Curva cerrada
			var c := e * (r2 - VUELTA * 0.5)
			for k in range(1, 11):
				var a := PI * k / 11.0
				p.append(c + (e * cos(a) + tg * sin(a)) * VUELTA * 0.5)
				t.append(i if k < 6 else i + 1)
			r = r2 - VUELTA
			llanos.append({"p": c + tg * (VUELTA * 0.5 + 12.0), "r": 8.5, "h": 0.0, "mira": -tg, "que": "curva"})
		s = -s
	# Suavizar las uniones y repartir los puntos cada 3 m
	for vez in 3:
		var q := p.duplicate()
		for i in range(1, p.size() - 1):
			q[i] = p[i] * 0.5 + (p[i - 1] + p[i + 1]) * 0.25
		p = q
	camino.clear()
	tramo.clear()
	camino.append(p[0])
	tramo.append(t[0])
	var falta := 3.0
	for i in range(1, p.size()):
		var a := p[i - 1]
		var d := a.distance_to(p[i])
		while d >= falta:
			a = a.move_toward(p[i], falta)
			d -= falta
			falta = 3.0
			camino.append(a)
			tramo.append(t[i])
		falta -= d
	# Alturas: llano al salir de la carretera, sube parejo y llega llano arriba
	var n := camino.size()
	var fin_subida := n - 12
	for i in n:
		var f := clampf((i - 7.0) / (fin_subida - 7.0), 0.0, 1.0)
		alturas.append(alto * (f + 0.0) if f < 1.0 else alto)
	for vez in 6:
		var q := alturas.duplicate()
		for i in range(1, n - 1):
			q[i] = (alturas[i - 1] + alturas[i] * 2.0 + alturas[i + 1]) * 0.25
		alturas = q
	# Casillas para encontrar rápido los puntos cercanos
	for i in n:
		var c := Vector2i((camino[i] / CELDA).floor())
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				var k := c + Vector2i(dx, dy)
				if not _celdas.has(k):
					_celdas[k] = PackedInt32Array()
				_celdas[k].append(i)
	# Perfil de la ladera: a qué altura está el cerro según lo lejos del centro (sale del camino)
	var suma := {}
	for i in n:
		var rr := roundi(camino[i].length() / 8.0)
		if camino[i].length() > CIMA + 6.0 and alturas[i] > 0.5:
			if not suma.has(rr):
				suma[rr] = [0.0, 0]
			suma[rr][0] += alturas[i]
			suma[rr][1] += 1
	_perfil_r.append(radio)
	_perfil_h.append(0.0)
	var claves := suma.keys()
	claves.sort()
	claves.reverse()
	for k in claves:
		var h: float = suma[k][0] / suma[k][1]
		if k * 8.0 < radio - 12.0:
			_perfil_r.append(k * 8.0)
			_perfil_h.append(maxf(h, _perfil_h[-1]))
	_perfil_r.append(CIMA)
	_perfil_h.append(alto)
	# Sitios llanos: los de las curvas ya están; se les pone la altura del camino que tienen al lado
	for ll in llanos:
		ll["h"] = altura_camino(ll["p"])
	# Y uno en mitad de cada tramo, del lado de la bajada
	for i in vueltas:
		var puntos := []
		for k in n:
			if tramo[k] == i and k > 24 and k < n - 26:
				puntos.append(k)
		if puntos.size() < 12:
			continue
		var k: int = puntos[int(puntos.size() * (0.5 if i % 2 == 0 else 0.42))]
		var fuera := camino[k].normalized()
		llanos.append({"p": camino[k] + fuera * 10.5, "r": 6.0, "h": alturas[k], "mira": -fuera, "que": "borde"})


## Altura del camino en su punto más cercano (para los sitios llanos de al lado).
func altura_camino(p: Vector2) -> float:
	var mejor := INF
	var h := 0.0
	for i in camino.size():
		var d := camino[i].distance_squared_to(p)
		if d < mejor:
			mejor = d
			h = alturas[i]
	return h


## Metros hasta el centro del camino (INF si está lejos).
func hasta_camino(p: Vector2) -> float:
	var cerca = _celdas.get(Vector2i((p / CELDA).floor()))
	if cerca == null:
		return INF
	var mejor := INF
	var ultimo := camino.size() - 1
	for i: int in cerca:
		var q := Geometry2D.get_closest_point_to_segment(p, camino[i], camino[mini(i + 1, ultimo)])
		mejor = minf(mejor, q.distance_squared_to(p))
	return sqrt(mejor)


# ---------------------------------------------------------------- altura de la ladera

func altura(x: float, z: float) -> float:
	if not zona.has_point(Vector2(x, z)):
		return 0.0
	var p := a_local(x, z)
	var h := _ladera(p)
	# El camino manda sobre la ladera: junto a él, su altura; después, un talud
	var cerca = _celdas.get(Vector2i((p / CELDA).floor()))
	if cerca != null:
		var por_tramo := {}  # tramo -> [distancia, altura]
		var ultimo := camino.size() - 1
		for i: int in cerca:
			var j := mini(i + 1, ultimo)
			var a := camino[i]
			var ab := camino[j] - a
			var f := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
			var d := p.distance_to(a + ab * f)
			var t := tramo[i]
			if not por_tramo.has(t) or d < por_tramo[t][0]:
				por_tramo[t] = [d, lerpf(alturas[i], alturas[j], f)]
		var suma := 0.0
		var suma_h := 0.0
		var peso := 0.0
		for t in por_tramo:
			var w := 1.0 - smoothstep(LLANO_CAMINO, TALUD, por_tramo[t][0])
			suma += w * w * w
			suma_h += w * w * w * por_tramo[t][1]
			peso = maxf(peso, w)
		if peso > 0.0:
			h = lerpf(h, suma_h / suma, peso)
	for ll in llanos:
		var d: float = p.distance_to(ll["p"])
		if d < ll["r"] + 9.0:
			# (el camino sigue a su altura: el llano no lo pisa)
			var w := 1.0 - smoothstep(ll["r"], ll["r"] + 9.0, d)
			h = lerpf(h, ll["h"], w * smoothstep(LLANO_CAMINO - 0.5, LLANO_CAMINO + 2.0, hasta_camino(p)))
	return maxf(_junto_a_la_cueva(p, h), 0.0)


func _ladera(p: Vector2) -> float:
	var r := p.length()
	if r < 0.01:
		return alto
	# Por el frente es pareja (ahí va el camino); por los lados y detrás, quebradas y crestas
	var angulo := absf(atan2(p.x, p.y))
	var suelta := smoothstep(ANGULO + 0.12, ANGULO + 0.75, angulo)
	var dir := p / r
	var bulto := _ruido.get_noise_2d(dir.x * 70.0, dir.y * 70.0) * 0.5 + 0.5
	r += maxf(r - CIMA, 0.0) * suelta * bulto * 0.3
	var h := 0.0
	if r <= CIMA:
		h = alto
	elif r < radio:
		for i in range(1, _perfil_r.size()):
			if r >= _perfil_r[i]:
				h = lerpf(_perfil_h[i], _perfil_h[i - 1], (r - _perfil_r[i]) / (_perfil_r[i - 1] - _perfil_r[i]))
				break
		# Por detrás no hay camino: una ladera redonda, sin los escalones que dejan los tramos
		h = lerpf(h, alto * pow(1.0 - smoothstep(CIMA - 14.0, radio, r), 1.15), suelta)
	var media := smoothstep(CIMA, CIMA + 25.0, r) * smoothstep(0.0, alto * 0.25, h)
	var cresta := 1.0 - absf(_cresta.get_noise_2d(p.x, p.y)) * 2.2
	h += media * (_ruido.get_noise_2d(p.x, p.y) * (3.0 + 6.0 * suelta) + cresta * 5.0 * suelta)
	return h


## Delante de la boca, una zanja llana para entrar; encima de la cueva, siempre cerro de sobra.
func _junto_a_la_cueva(p: Vector2, h: float) -> float:
	var c := a_cueva(p)
	if c.x < -60.0 or not cueva_caja.grow(24.0).has_point(c):
		return h
	if c.x <= 0.05:
		var w := 1.0 - smoothstep(4.2, 13.0, absf(c.y))
		return lerpf(h, minf(h, PISO), w)
	var q := -distancia_cueva(c)
	if q > -14.0:
		var minimo := techo_de(maxf(q, 0.0)) + 3.2
		h = maxf(h, minimo * (1.0 - smoothstep(4.0, 14.0, -q)))
	return h


# ---------------------------------------------------------------- la cueva

func _trazar_cueva(rnd: RandomNumberGenerator) -> void:
	# La boca: donde la ladera ya tiene bastante altura para taparla
	cueva_caja = Rect2()
	var u := radio
	while u > CIMA + 40.0:
		u -= 2.0
		if _ladera(Vector2(u * cueva_lado, 0)) > 9.0:
			break
	boca = roundf(u / 2.0) * 2.0
	var g := 1.0 if rnd.randf() < 0.5 else -1.0
	var hondo := boca - 6.0  # más allá se pasaría al otro lado
	var a := Vector2(-3, 0)
	var b := Vector2(16, 0)
	var c := Vector2(30, 7 * g)
	var d := Vector2(44, 4 * g)
	pasillos = [[a, b, MEDIA_BOCA], [b, c, 2.5], [c, d, 2.4]]
	salas = [[d, 7.0, "cruce"]]
	# Rama corta: el almacén
	var e := d + Vector2(8, 17 * g)
	var f := e + Vector2(7, 9 * g)
	pasillos.append([d, e, 2.0])
	pasillos.append([e, f, 2.0])
	salas.append([f, 5.5, "almacen"])
	# Rama larga: la sala grande
	var g1 := d + Vector2(12, -14 * g)
	var g2 := g1 + Vector2(15, -4 * g)
	var grande := g2 + Vector2(17, 6 * g)
	pasillos.append([d, g1, 2.3])
	pasillos.append([g1, g2, 2.2])
	pasillos.append([g2, grande, 2.4])
	salas.append([grande, 11.5, "grande"])
	# Desde la sala grande, un paso estrecho a un sitio escondido
	var h := grande + Vector2(4, -17 * g)
	pasillos.append([grande, h, 1.5])
	salas.append([h, 4.2, "secreto"])
	if hondo > 110.0:
		var i := grande + Vector2(18, 8 * g)
		var j := i + Vector2(10, 14 * g)
		pasillos.append([grande, i, 1.9])
		pasillos.append([i, j, 1.9])
		salas.append([j, 6.5, "santuario"])
	cueva_caja = Rect2(-3, 0, 1, 1)
	for s in salas:
		cueva_caja = cueva_caja.merge(Rect2(s[0], Vector2.ZERO).grow(s[1] + 3.0))
	for s in pasillos:
		cueva_caja = cueva_caja.merge(Rect2(s[1], Vector2.ZERO).grow(s[2] + 3.0))
	cueva_mundo = Rect2(de_cueva(cueva_caja.position), Vector2.ZERO).expand(de_cueva(cueva_caja.end)).abs()
	# Caminito de tierra: sale del camino, abajo, y rodea el pie hasta la boca
	senda.clear()
	var r := radio - 3.0
	var hasta := PI * 0.5
	var salida := Vector2((boca + 22.0) * cueva_lado, 0)
	senda.append(Vector2(0, radio - 1.0))
	for k in range(1, 19):
		var ang := hasta * k / 19.0
		senda.append(_polar(maxf(r, salida.length() * smoothstep(0.7, 1.0, k / 19.0)), ang * cueva_lado))
	senda.append(salida)
	senda.append(Vector2((boca + 3.0) * cueva_lado, 0))


## Metros hasta la pared de la cueva (negativo = dentro).
func distancia_cueva(c: Vector2) -> float:
	var m := INF
	for t in pasillos:
		var q := Geometry2D.get_closest_point_to_segment(c, t[0], t[1])
		m = minf(m, c.distance_to(q) - t[2])
	for s in salas:
		m = minf(m, c.distance_to(s[0]) - s[1])
	# Paredes con entrantes, menos en la boca (ahí manda el marco de cemento)
	return m + _ruido.get_noise_2d(c.x * 5.0 + 900.0, c.y * 5.0) * 1.1 * smoothstep(3.0, 9.0, c.x)


## Alto del techo de la cueva según lo lejos que estés de la pared.
static func techo_de(q: float) -> float:
	return 1.5 + 1.75 * sqrt(maxf(q, 0.0))


func piso_cueva(c: Vector2) -> float:
	var k := smoothstep(4.0, 18.0, c.x)
	return PISO + k * (0.35 + _ruido.get_noise_2d(c.x * 1.6, c.y * 1.6 + 300.0) * 0.6)


## Altura que se pisa si estás DENTRO de la cueva; -INF si no. p.y dice si vas por dentro o por encima.
## (y = 0 justo quiere decir "no sé": es lo que preguntan los que ponen cosas en el mapa, y va por encima.)
func pisa_cueva(p: Vector3, margen := 0.4) -> float:
	if p.y == 0.0 or p.y > 7.0 or not cueva_mundo.has_point(Vector2(p.x, p.z)):
		return -INF
	var c := a_cueva(a_local(p.x, p.z))
	if c.x < 0.0 or distancia_cueva(c) > margen:
		return -INF
	return piso_cueva(c)


func en_cueva(p: Vector3) -> bool:
	return pisa_cueva(p) > -INF and a_cueva(a_local(p.x, p.z)).x > 1.5


## El agujero del suelo en la boca (una fila de cuadros de 2 m).
func hueco() -> Rect2:
	return Rect2(de_cueva(Vector2(0.1, -3.9)), Vector2.ZERO).expand(de_cueva(Vector2(1.9, 3.9))).abs()


# ---------------------------------------------------------------- qué está ocupado (para árboles y pasto)

## ¿Hay algo aquí? camino, llanos, senda, la boca o la cima. margen en metros.
func ocupado(x: float, z: float, margen := 0.0) -> bool:
	# Delante de las letras no crece monte: se tienen que leer desde la carretera
	var p := a_local(x, z)
	if p.y > 20.0 and absf(p.x) < 38.0 and p.length() < CIMA + 30.0:
		return true
	return libre(x, z) <= margen


## Metros libres hasta lo más cercano que no sea ladera (INF si nada).
func libre(x: float, z: float) -> float:
	var p := a_local(x, z)
	var m := hasta_camino(p) - MEDIO_CAMINO - 0.8
	m = minf(m, p.length() - CIMA - 1.0)
	for ll in llanos:
		m = minf(m, p.distance_to(ll["p"]) - ll["r"])
	if p.length() > radio - 40.0:
		m = minf(m, hasta_senda(p) - 1.6)
	var c := a_cueva(p)
	if c.x > -26.0 and c.x < 9.0:
		m = minf(m, absf(c.y) - 6.5)
	return m


func hasta_senda(p: Vector2) -> float:
	var m := INF
	for i in senda.size() - 1:
		m = minf(m, Geometry2D.get_closest_point_to_segment(p, senda[i], senda[i + 1]).distance_squared_to(p))
	return sqrt(m)

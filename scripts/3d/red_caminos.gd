class_name RedCaminos
extends RefCounted
## RED DE CAMINOS (CA-01): montañas, carreteras que las rodean, túneles, caminos de tierra y senderos.
##
## Se calcula UNA vez, al cargar, cuando ya están puestos todos los lugares, y después solo se lee (así
## las parcelas la pueden consultar desde sus hilos). Todo sale de la semilla: mismo mapa, misma red.
##
## Cómo se piensa (sin copiar código de nadie, ver CREDITOS.md):
## 1. Montañas: un ruido de crestas que se apaga cerca del barrio, los lugares, el agua y los trozos rectos.
## 2. Cada camino busca la ruta más barata por una cuadrícula de 40 m: subir cuesta caro, los lagos no se
##    pasan, y si rodear sale peor que agujerear, hace un túnel (Galin y otros, 2010).
## 3. Jerarquía: carreteras principales -> secundarias que cierran vueltas -> caminos de tierra que unen
##    cada lugar con lo que ya hay -> senderos apenas marcados (Galin y otros, 2011).
## 4. Cada camino tiene su altura propia, con cuesta máxima, y el terreno se acomoda: de ahí salen los
##    cortes en la roca, los terraplenes y los riscos.

const G := 40.0  # metros de la cuadrícula de rutas
const PASO := 8.0  # metros entre puntos de un camino
const ALTO := 105.0  # metros de la montaña más alta
const CELDA := 32.0
const ALCANCE := 36.0  # hasta dónde mueve el terreno un camino
const TUNEL := 9.0  # metros de tierra encima a partir de los que se hace túnel
const PRINCIPAL := 1
const SECUNDARIA := 2
const TIERRA := 3
const SENDERO := 4
const MEDIO := [0.0, 3.5, 2.75, 2.0, 0.6]
const CUESTA := [0.0, 0.085, 0.1, 0.14, 1.0]
const AGUANTE := [0.0, 0.05, 0.06, 0.085, 0.2]  # cuesta a partir de la que una ruta empieza a buscar otra cosa

var mg: Node
var semilla := 0
var ancho := 0  # nodos por lado de la cuadrícula
var esquina := Vector2.ZERO
var masc := PackedFloat32Array()  # cuánta montaña se permite en cada nodo
var altos := PackedFloat32Array()  # altura natural de cada nodo
var tapado := PackedByteArray()  # 1 agua, 2 un lugar
var nodo_red := PackedInt32Array()  # qué punto de la red hay junto a cada nodo (-1: ninguno)
var lista_nodos: Array[Vector2i] = []  # [vía, punto] de cada número de nodo_red
## {nivel, medio, pts, h, n (altura natural), s, tun (por tramo), cruces, primero (su primer tramo global)}
var vias: Array[Dictionary] = []
var rectas := {true: [], false: []}  # trozos de las carreteras viejas que siguen rectos: Vector3(eje, desde, hasta)
var cruces: Array[Dictionary] = []  # {pos, vias, nivel}: dónde se juntan dos caminos
var lista := false
var tardanza := {}  # ms de cada paso, para las pruebas

# Los tramos de todos los caminos, seguidos
var _ax := PackedFloat32Array()
var _az := PackedFloat32Array()
var _bx := PackedFloat32Array()
var _bz := PackedFloat32Array()
var _ha := PackedFloat32Array()
var _hb := PackedFloat32Array()
var _via := PackedInt32Array()
var _niv := PackedByteArray()
var _tun := PackedByteArray()
var _celdas_tunel := {}  # lo mismo, solo los tramos de túnel (casi todo el mapa no tiene ninguno)
var _celdas := {}  # int -> PackedInt32Array de tramos
var _de_parcela := {}  # Vector2i -> PackedInt32Array de tramos (los dibuja esa parcela)

var _cresta := FastNoiseLite.new()
var _region := FastNoiseLite.new()
var _capricho := FastNoiseLite.new()
var _azar := RandomNumberGenerator.new()

# La búsqueda de rutas
var _g := PackedFloat32Array()
var _de := PackedInt32Array()
var _salto := PackedByteArray()
var _cerrado := PackedByteArray()
var _mk := PackedFloat32Array()
var _mv := PackedInt32Array()


func _init(p_mg: Node, p_semilla: int) -> void:
	mg = p_mg
	semilla = p_semilla
	_cresta.seed = semilla + 501
	_cresta.frequency = 0.00115
	_cresta.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_cresta.fractal_octaves = 4
	_cresta.fractal_gain = 0.42
	_region.seed = semilla + 502
	_region.frequency = 0.0004
	_region.fractal_octaves = 2
	_capricho.seed = semilla + 503
	_capricho.frequency = 0.004
	_capricho.fractal_octaves = 2
	_azar.seed = hash([semilla, "red de caminos"])


# ---------------------------------------------------------------- consultas (valen desde cualquier hilo)

## Metros que suma la montaña en un punto.
func montana(x: float, z: float) -> float:
	if masc.is_empty():
		return 0.0
	var u := (x - esquina.x) / G
	var v := (z - esquina.y) / G
	var i := floori(u)
	var j := floori(v)
	if i < 0 or j < 0 or i >= ancho - 1 or j >= ancho - 1:
		return 0.0
	u -= i
	v -= j
	var k := j * ancho + i
	var m := lerpf(lerpf(masc[k], masc[k + 1], u), lerpf(masc[k + ancho], masc[k + ancho + 1], u), v)
	return _monte(x, z, m) if m > 0.0 else 0.0


func _monte(x: float, z: float, m: float) -> float:
	var c := clampf(_cresta.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0)
	return m * ALTO * (0.12 + 0.88 * pow(c, 1.7))


func _clave(x: float, z: float) -> int:
	return ((floori(x / CELDA) + 4096) << 13) | (floori(z / CELDA) + 4096)


## La altura natural "n" de un punto, ya acomodada a los caminos que pasan cerca.
func asentar(x: float, z: float, n: float) -> float:
	var ids = _celdas.get(_clave(x, z))
	if ids == null:
		return n
	var peso := 0.0
	var suma := 0.0
	var suma_h := 0.0
	var cuneta := 0.0
	var encima := false
	var via := -1
	var d2 := INF
	var h := 0.0
	var t_tun := 0
	var niv := 0
	var total: int = ids.size()
	for q in total + 1:
		var e: int = ids[q] if q < total else -1
		var esta: int = _via[e] if e >= 0 else -2
		if esta != via:
			if via >= 0 and d2 < ALCANCE * ALCANCE:
				# Lo que manda esta vía aquí
				var medio: float = MEDIO[niv]
				var d := sqrt(d2)
				var w: float
				if t_tun:
					# (llano hasta un cuadro entero de suelo por detrás de la pared: si no, el monte asoma dentro)
					w = 1.0 - smoothstep(medio + 4.0, medio + 6.6, d)
				else:
					w = 1.0 - smoothstep(medio + 1.2, medio + 1.2 + minf(7.5 + absf(n - h) * 0.85, 30.0), d)
				if w > 0.0:
					var manda := w * w * (6.0 if niv == 1 else 3.0 if niv == 2 else 1.0)
					suma += manda
					suma_h += manda * h
					peso = maxf(peso, w)
					if d < medio + 1.0:
						encima = true
					elif niv < TIERRA and not t_tun:
						var b := 1.0 - pow((d - medio - 2.6) / 1.4, 2.0)
						if b > 0.0:
							cuneta = maxf(cuneta, b * b)
			via = esta
			d2 = INF
		if e < 0:
			break
		if _niv[e] == SENDERO:
			via = -1
			continue
		var ax := _ax[e]
		var az := _az[e]
		var ux := _bx[e] - ax
		var uz := _bz[e] - az
		var t := clampf(((x - ax) * ux + (z - az) * uz) / (ux * ux + uz * uz), 0.0, 1.0)
		var ex := x - ax - ux * t
		var ez := z - az - uz * t
		var dd := ex * ex + ez * ez
		if dd < d2:
			d2 = dd
			h = _ha[e] + (_hb[e] - _ha[e]) * t
			t_tun = _tun[e]
			niv = _niv[e]
	if peso <= 0.0:
		return n
	var r := lerpf(n, suma_h / suma, peso)
	return r if encima else r - cuneta * 0.32


## El camino más cercano de esos niveles: Vector3(metros desde su BORDE, tramo, por dónde del tramo 0..1).
func cerca(x: float, z: float, de_nivel := 1, a_nivel := 4) -> Vector3:
	var r := Vector3(INF, -1, 0)
	var ids = _celdas.get(_clave(x, z))
	if ids == null:
		return r
	for e: int in ids:
		var niv := _niv[e]
		if niv < de_nivel or niv > a_nivel:
			continue
		var ax := _ax[e]
		var az := _az[e]
		var ux := _bx[e] - ax
		var uz := _bz[e] - az
		var t := clampf(((x - ax) * ux + (z - az) * uz) / (ux * ux + uz * uz), 0.0, 1.0)
		var d: float = Vector2(x - ax - ux * t, z - az - uz * t).length() - MEDIO[niv]
		if d < r.x:
			r = Vector3(d, e, t)
	return r


## Metros hasta el borde del asfalto, del camino de tierra y del sendero más cercanos (INF si no hay a mano).
func distancias(x: float, z: float) -> Vector3:
	var r := Vector3(INF, INF, INF)
	var ids = _celdas.get(_clave(x, z))
	if ids == null:
		return r
	for e: int in ids:
		var ax := _ax[e]
		var az := _az[e]
		var ux := _bx[e] - ax
		var uz := _bz[e] - az
		var t := clampf(((x - ax) * ux + (z - az) * uz) / (ux * ux + uz * uz), 0.0, 1.0)
		var niv := _niv[e]
		var d: float = Vector2(x - ax - ux * t, z - az - uz * t).length() - MEDIO[niv]
		var k := 0 if niv < TIERRA else niv - 2
		if d < r[k]:
			r[k] = d
	return r


## Si el punto está en un túnel (o sobre él): la altura del piso del túnel. Si no, -INF.
## "punta": metros de más por delante de cada boca (para que no caigan rocas sobre el portal).
func tunel(x: float, z: float, margen := 7.6, punta := 0.0) -> float:
	var ids = _celdas_tunel.get(_clave(x, z))
	if ids == null:
		return -INF
	for e: int in ids:
		var a := Vector2(_ax[e], _az[e])
		var u := Vector2(_bx[e], _bz[e]) - a
		var t := (Vector2(x, z) - a).dot(u) / u.length_squared()
		var de_mas := 0.02 + punta / u.length()
		if t >= -de_mas and t <= 1.0 + de_mas and absf((Vector2(x, z) - a).cross(u.normalized())) < MEDIO[_niv[e]] + margen:
			return lerpf(_ha[e], _hb[e], t)
	return -INF


## ¿Este trozo de la carretera vieja (recta) sigue estando donde estaba?
func sigue_recta(este_oeste: bool, eje: float, desde: float, hasta: float) -> bool:
	for r: Vector3 in rectas[este_oeste]:
		if absf(r.x - eje) < 1.0 and desde >= r.y - 1.0 and hasta <= r.z + 1.0:
			return true
	return false


func tramos_de(c: Vector2i) -> PackedInt32Array:
	return _de_parcela.get(c, PackedInt32Array())


func nivel_de(tramo: int) -> int:
	return _niv[tramo]


func via_de(tramo: int) -> int:
	return _via[tramo]


func en_tunel(tramo: int) -> bool:
	return _tun[tramo] != 0


## Las dos puntas de un tramo, vistas desde arriba.
func puntas(tramo: int) -> PackedVector2Array:
	return PackedVector2Array([Vector2(_ax[tramo], _az[tramo]), Vector2(_bx[tramo], _bz[tramo])])


## Un punto de una vía, a "s" metros de su comienzo: [posición, rumbo, altura].
func punto(via: int, s: float) -> Array:
	var v := vias[via]
	var ss: PackedFloat32Array = v.s
	var i := clampi(ss.bsearch(s) - 1, 0, ss.size() - 2)
	var t := clampf((s - ss[i]) / maxf(ss[i + 1] - ss[i], 0.01), 0.0, 1.0)
	return [v.pts[i].lerp(v.pts[i + 1], t), (v.pts[i + 1] - v.pts[i]).normalized(), lerpf(v.h[i], v.h[i + 1], t)]


# ---------------------------------------------------------------- construcción

func construir() -> void:
	var t0 := Time.get_ticks_msec()
	esquina = Vector2(mg.centro.x, mg.centro.z) - Vector2.ONE * mg.MEDIO_MUNDO
	ancho = roundi(mg.MEDIO_MUNDO * 2.0 / G) + 1
	var piezas := _piezas_principales()
	_poner_mascara()
	tardanza["mascara"] = Time.get_ticks_msec() - t0
	_g.resize(ancho * ancho)
	_de.resize(ancho * ancho)
	_salto.resize(ancho * ancho)
	_cerrado.resize(ancho * ancho)
	nodo_red.resize(ancho * ancho)
	nodo_red.fill(-1)
	for p in piezas:
		_hacer_principal(p)
	tardanza["principales"] = Time.get_ticks_msec() - t0
	for q in mg.pueblos:
		q["libres"] = q.puntos.duplicate()
	_hacer_secundarias()
	_unir_pueblos()
	tardanza["secundarias"] = Time.get_ticks_msec() - t0
	_unir_lugares()
	tardanza["lugares"] = Time.get_ticks_msec() - t0
	_unir_parajes()
	tardanza["parajes"] = Time.get_ticks_msec() - t0
	_hacer_senderos()
	tardanza["total"] = Time.get_ticks_msec() - t0
	# Lo de la búsqueda ya no hace falta
	_g = PackedFloat32Array()
	_de = PackedInt32Array()
	_salto = PackedByteArray()
	_cerrado = PackedByteArray()
	lista = true


func _nodo(p: Vector2) -> int:
	return clampi(roundi((p.y - esquina.y) / G), 0, ancho - 1) * ancho + clampi(roundi((p.x - esquina.x) / G), 0, ancho - 1)


func _sitio(k: int) -> Vector2:
	return esquina + Vector2(k % ancho, k / ancho) * G


## Las carreteras de siempre, cortadas donde el barrio y los puentes, con los trozos que no se pueden mover.
func _piezas_principales() -> Array:
	var piezas := []
	for eo in [true, false]:
		for eje: float in (mg.carreteras_x if eo else mg.carreteras_z):
			var m: float = mg.centro.x if eo else mg.centro.z
			var largo: float = mg.MEDIO_MUNDO * 2.0
			var medio: float = mg.ANCHO_CARRETERA / 2.0
			var r := Rect2(m - largo / 2.0, eje - medio, largo, medio * 2.0) if eo else Rect2(eje - medio, m - largo / 2.0, medio * 2.0, largo)
			var fijos := _fijos(eo, eje)
			for t: Rect2 in mg._trozos_carretera(r, eo):
				var a := t.position.x if eo else t.position.y
				var b := t.end.x if eo else t.end.y
				if b - a < 4.0:
					continue
				var mios: Array[Vector2] = [Vector2(a, minf(a + 60.0, b)), Vector2(maxf(b - 60.0, a), b)]
				for f: Vector2 in fijos:
					if f.y > a and f.x < b:
						mios.append(Vector2(maxf(f.x, a), minf(f.y, b)))
				mios.sort_custom(func(p, q): return p.x < q.x)
				var juntos: Array[Vector2] = []
				for f in mios:
					# (un hueco corto no da para una curva: se queda recto)
					if not juntos.is_empty() and f.x < juntos[-1].y + 320.0:
						juntos[-1].y = maxf(juntos[-1].y, f.y)
					else:
						juntos.append(f)
				for f in juntos:
					rectas[eo].append(Vector3(eje, f.x, f.y))
				piezas.append({"eo": eo, "eje": eje, "fijos": juntos})
	return piezas


## Por dónde una carretera vieja no se puede mover: barrio, lugares pegados a ella, cruces, entradas.
func _fijos(eo: bool, eje: float) -> Array[Vector2]:
	var r: Array[Vector2] = []
	var b: Rect2 = mg.barrio.grow(120.0)
	r.append(Vector2(b.position.x, b.end.x) if eo else Vector2(b.position.y, b.end.y))
	var zonas: Array = Trazado.quietos.duplicate()
	for z: Rect2 in mg.reservas:
		if maxf(z.size.x, z.size.y) > 4.0:
			zonas.append(z)
	for z: Rect2 in zonas:
		var cerca_eje := maxf((z.position.y if eo else z.position.x) - eje, eje - (z.end.y if eo else z.end.x))
		if cerca_eje < 32.0:
			var m := 14.0 if maxf(z.size.x, z.size.y) < 12.0 else 60.0
			r.append(Vector2(z.position.x - m, z.end.x + m) if eo else Vector2(z.position.y - m, z.end.y + m))
	for c: float in (mg.carreteras_z if eo else mg.carreteras_x):
		r.append(Vector2(c - 60.0, c + 60.0))
	return r


func _poner_mascara() -> void:
	masc.resize(ancho * ancho)
	altos.resize(ancho * ancho)
	tapado.resize(ancho * ancho)
	tapado.fill(0)
	var costa = mg.costa
	for j in ancho:
		for i in ancho:
			var x := esquina.x + i * G
			var z := esquina.y + j * G
			var k := j * ancho + i
			var m := smoothstep(-0.12, 0.2, _region.get_noise_2d(x, z))
			if costa:
				var mar: float = costa.mar(x, z)
				var rio: float = costa.rio_dentro(x, z)
				if mar > -50.0 or rio > -22.0:
					tapado[k] = 1
				m *= smoothstep(330.0, 700.0, -mar) * smoothstep(90.0, 300.0, -rio)
			if mg.relieve._orilla_lago(x, z) < 0.05:
				tapado[k] = 1
			if m > 0.0:
				m *= smoothstep(-0.16, 0.06, mg._ruido_bioma.get_noise_2d(x, z))
			masc[k] = m
	_apagar(mg.barrio, 30.0, 250.0)
	for r: Rect2 in mg.reservas:
		var grande := maxf(r.size.x, r.size.y)
		if grande > 8.0:
			_apagar(r, 10.0, 120.0 if grande < 40.0 else 190.0)
			_tapar(r.grow(16.0))
	for c: Dictionary in mg.relieve.cerros:  # los cerros de los legendarios: ni montaña encima ni calles por la ladera
		var r := Rect2(c["c"], Vector2.ZERO)
		_apagar(r, c["radio"], c["radio"] + 120.0)
		_tapar(r.grow(c["radio"] + 20.0))
	_tapar(mg.barrio.grow(20.0))
	if costa and costa.zona_planta.has_area():
		_apagar(costa.zona_planta, 20.0, 200.0)
		_tapar(costa.zona_planta.grow(16.0))
	for p in mg.camino:
		_apagar(Rect2(p, Vector2.ZERO), 20.0, 160.0)
	for eo in [true, false]:
		for r: Vector3 in rectas[eo]:
			var z := Rect2(r.y, r.x, r.z - r.y, 0.0) if eo else Rect2(r.x, r.y, 0.0, r.z - r.y)
			_apagar(z, 14.0, 150.0)
	for j in ancho:
		for i in ancho:
			var x := esquina.x + i * G
			var z := esquina.y + j * G
			var k := j * ancho + i
			altos[k] = mg.relieve._lomas_en(x, z) + (_monte(x, z, masc[k]) if masc[k] > 0.0 else 0.0)


func _celdas_de(r: Rect2) -> Rect2i:
	var a := Vector2i(clampi(ceili((r.position.x - esquina.x) / G), 0, ancho), clampi(ceili((r.position.y - esquina.y) / G), 0, ancho))
	var b := Vector2i(clampi(floori((r.end.x - esquina.x) / G) + 1, 0, ancho), clampi(floori((r.end.y - esquina.y) / G) + 1, 0, ancho))
	return Rect2i(a, (b - a).maxi(0))


func _apagar(r: Rect2, desde: float, hasta: float) -> void:
	var cs := _celdas_de(r.grow(hasta))
	for j in range(cs.position.y, cs.end.y):
		for i in range(cs.position.x, cs.end.x):
			var k := j * ancho + i
			if masc[k] > 0.0:
				masc[k] *= smoothstep(desde, hasta, mg.relieve._distancia(r, esquina.x + i * G, esquina.y + j * G))


func _tapar(r: Rect2) -> void:
	var cs := _celdas_de(r)
	for j in range(cs.position.y, cs.end.y):
		for i in range(cs.position.x, cs.end.x):
			if tapado[j * ancho + i] == 0:
				tapado[j * ancho + i] = 2


# ---------------------------------------------------------------- rutas

const VECINOS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1),
	Vector2i(2, 1), Vector2i(-2, 1), Vector2i(2, -1), Vector2i(-2, -1), Vector2i(1, 2), Vector2i(-1, 2), Vector2i(1, -2), Vector2i(-1, -2)]

func _meter(clave: float, valor: int) -> void:
	var i := _mk.size()
	_mk.append(clave)
	_mv.append(valor)
	while i > 0:
		var p := (i - 1) >> 1
		if _mk[p] <= clave:
			break
		_mk[i] = _mk[p]
		_mv[i] = _mv[p]
		i = p
	_mk[i] = clave
	_mv[i] = valor


func _sacar() -> int:
	var r := _mv[0]
	var n := _mk.size() - 1
	var clave := _mk[n]
	var valor := _mv[n]
	_mk.resize(n)
	_mv.resize(n)
	if n == 0:
		return r
	var i := 0
	while true:
		var h := i * 2 + 1
		if h >= n:
			break
		if h + 1 < n and _mk[h + 1] < _mk[h]:
			h += 1
		if _mk[h] >= clave:
			break
		_mk[i] = _mk[h]
		_mv[i] = _mv[h]
		i = h
	_mk[i] = clave
	_mv[i] = valor
	return r


## La ruta más barata. "fuentes": {nodo: coste}. Con meta >= 0 va hasta ese nodo; con meta = -1, hasta tocar
## la red después de "minimo" metros. Devuelve [nodos, saltos (1: a este nodo se llega por un túnel)].
func _ruta(fuentes: Dictionary, meta: int, nivel: int, minimo := 0.0, tope := 6000.0) -> Array:
	_g.fill(INF)
	_cerrado.fill(0)
	_mk.clear()
	_mv.clear()
	var fin := _sitio(meta) if meta >= 0 else Vector2.ZERO
	for k: int in fuentes:
		_g[k] = fuentes[k]
		_de[k] = -1
		_salto[k] = 0
		_meter(fuentes[k] + (_sitio(k).distance_to(fin) if meta >= 0 else 0.0), k)
	var aguanta: float = AGUANTE[nivel]
	var con_tunel := nivel <= SECUNDARIA
	var llega := -1
	while not _mk.is_empty():
		var k := _sacar()
		if _cerrado[k]:
			continue
		_cerrado[k] = 1
		var g := _g[k]
		if k == meta or (meta < 0 and nodo_red[k] >= 0 and g >= minimo and not fuentes.has(k)):
			llega = k
			break
		if g > tope * 6.0:
			break
		var i := k % ancho
		var j := k / ancho
		var h := altos[k]
		for q in VECINOS.size():
			var v := VECINOS[q]
			var ni := i + v.x
			var nj := j + v.y
			if ni < 1 or nj < 1 or ni >= ancho - 1 or nj >= ancho - 1:
				continue
			var n := nj * ancho + ni
			if _cerrado[n] or (tapado[n] and n != meta):
				continue
			if nodo_red[n] >= 0 and n != meta and (meta >= 0 or g < minimo) and g > 130.0 and (meta < 0 or _sitio(n).distance_to(fin) > 130.0):
				continue  # (dos caminos no se cruzan de cualquier manera)
			var l := G if q < 4 else G * 1.41421 if q < 8 else G * 2.23607
			var s := (altos[n] - h) / l / aguanta
			var c := g + l * (1.0 + s * s + 0.7 * absf(_capricho.get_noise_2d(ni * G, nj * G)))
			if c < _g[n]:
				_g[n] = c
				_de[n] = k
				_salto[n] = 0
				_meter(c + (_sitio(n).distance_to(fin) if meta >= 0 else 0.0), n)
		if not con_tunel or h < 3.0:
			continue
		for q in 8:
			var v := VECINOS[q]
			for largo: int in [4, 6, 9]:
				var ni: int = i + v.x * largo
				var nj: int = j + v.y * largo
				if ni < 1 or nj < 1 or ni >= ancho - 1 or nj >= ancho - 1:
					break
				var n := nj * ancho + ni
				if _cerrado[n] or tapado[n] or nodo_red[n] >= 0:
					continue
				var m: int = (j + v.y * (largo / 2)) * ancho + i + v.x * (largo / 2)
				if altos[m] < maxf(h, altos[n]) + 16.0:
					continue
				var l: float = G * largo * (1.0 if q < 4 else 1.41421)
				var s := absf(altos[n] - h) / l
				if s > 0.07:
					continue
				var c := g + l * 2.6 + 140.0
				if c < _g[n]:
					_g[n] = c
					_de[n] = k
					_salto[n] = 1
					_meter(c + (_sitio(n).distance_to(fin) if meta >= 0 else 0.0), n)
	if llega < 0:
		return []
	var nodos := PackedInt32Array()
	var saltos := PackedByteArray()
	while llega >= 0:
		nodos.append(llega)
		saltos.append(_salto[llega])
		llega = _de[llega]
	nodos.reverse()
	saltos.reverse()
	return [nodos, saltos]


## Un camino en construcción: puntos con su peso de alisado (0: no se mueve) y si va bajo tierra.
class Trazo:
	var p := PackedVector2Array()
	var suelto := PackedByteArray()
	var hondo := PackedByteArray()

	func poner(q: Vector2, libre: bool, bajo := false) -> void:
		if not p.is_empty() and p[-1].distance_squared_to(q) < 1.0:
			suelto[-1] = mini(suelto[-1], int(libre))
			return
		p.append(q)
		suelto.append(int(libre))
		hondo.append(int(bajo))

	## Hasta ese punto en línea recta, con un punto cada "paso" metros.
	func hasta(q: Vector2, paso: float, libre: bool, bajo := false) -> void:
		if p.is_empty():
			poner(q, libre, bajo)
			return
		var a := p[-1]
		var n := maxi(1, roundi(a.distance_to(q) / paso))
		for i in n:
			poner(a.lerp(q, (i + 1.0) / n), libre, bajo)

	func alisar(vueltas: int) -> void:
		var n := p.size()
		for _v in vueltas:
			var antes := p[0]
			for i in range(1, n - 1):
				var yo := p[i]
				if suelto[i]:
					p[i] = yo * 0.5 + (antes + p[i + 1]) * 0.25
				antes = yo


func _sumar_ruta(t: Trazo, ruta: Array, desde: int, hasta: int) -> void:
	for i in range(desde, hasta):
		t.hasta(_sitio(ruta[0][i]), PASO, true, ruta[1][i] == 1)


func _hacer_principal(pieza: Dictionary) -> void:
	var t := Trazo.new()
	var eo: bool = pieza.eo
	var eje: float = pieza.eje
	var fijos: Array[Vector2] = pieza.fijos
	for f in fijos.size():
		if f > 0:
			var a := _en_linea(eo, eje, fijos[f - 1].y)
			var b := _en_linea(eo, eje, fijos[f].x)
			var ruta := _ruta({_nodo(a): 0.0}, _nodo(b), PRINCIPAL)
			if not ruta.is_empty():
				_sumar_ruta(t, ruta, 1, ruta[0].size() - 1)
		var s := fijos[f].x
		var n := maxi(1, roundi((fijos[f].y - s) / PASO))
		for i in n + 1:
			t.hasta(_en_linea(eo, eje, lerpf(s, fijos[f].y, float(i) / n)), PASO, i == 0 and f > 0)
	t.alisar(34)
	_nueva_via(PRINCIPAL, t)


func _en_linea(eo: bool, eje: float, s: float) -> Vector2:
	var d := eje + Trazado.desvio(mg, eo, eje, s)
	return Vector2(s, d) if eo else Vector2(d, s)


## Vueltas de asfalto viejo que unen un brazo de la carretera con otro pasando por el campo.
func _hacer_secundarias() -> void:
	if mg.carreteras_x.is_empty() or mg.carreteras_z.is_empty():
		return
	var cruz := Vector2(mg.carreteras_z[0], mg.carreteras_x[0])
	for radio: float in [1250.0, 2700.0]:
		for lado: float in [-1.0, 1.0]:
			for arriba: float in [-1.0, 1.0]:
				var a := cruz + Vector2(lado * radio * _azar.randf_range(0.85, 1.15), 0)
				var b := cruz + Vector2(0, arriba * radio * _azar.randf_range(0.85, 1.15))
				var medio := cruz + Vector2(lado, arriba) * radio * _azar.randf_range(0.72, 0.95)
				if _por_un_pueblo(a, b, medio):
					continue
				var na := _red_junto(a, 420.0)
				var nb := _red_junto(b, 420.0)
				if na < 0 or nb < 0:
					continue
				var ka := _nodo(_punto_red(na))
				var kb := _nodo(_punto_red(nb))
				var km := _nodo_libre(medio)
				if km < 0:
					continue
				var r1 := _ruta({ka: 0.0}, km, SECUNDARIA)
				if r1.is_empty():
					continue
				var r2 := _ruta({km: 0.0}, kb, SECUNDARIA)
				var t := Trazo.new()
				t.poner(_punto_red(na), false)
				_sumar_ruta(t, r1, 1, r1[0].size())
				if r2.is_empty():
					t.alisar(26)
					_nueva_via(SECUNDARIA, t, na)
					continue
				_sumar_ruta(t, r2, 1, r2[0].size() - 1)
				t.hasta(_punto_red(nb), PASO, false)
				t.alisar(26)
				_nueva_via(SECUNDARIA, t, na, nb)


## Si hay un pueblo de asfalto cerca, la vuelta entra por una de sus calles y sale por otra.
func _por_un_pueblo(a: Vector2, b: Vector2, medio: Vector2) -> bool:
	var elegido := {}
	var cerca_de := 950.0
	for q in mg.pueblos:
		var d: float = q.r.get_center().distance_to(medio)
		if q.nivel == SECUNDARIA and q.libres.size() >= 2 and d < cerca_de:
			cerca_de = d
			elegido = q
	if elegido.is_empty():
		return false
	var hecho := false
	for meta: Vector2 in [a, b]:
		var mejor := []
		var nota := INF
		for e in elegido.libres:
			# (que salga hacia donde va, no por el otro lado)
			var n: float = e[0].distance_to(meta) - e[1].dot((meta - e[0]).normalized()) * 400.0
			if n < nota:
				nota = n
				mejor = e
		if _entrada_a_red(mejor, _red_junto(meta, 420.0), SECUNDARIA):
			elegido.libres.erase(mejor)
			hecho = true
	return hecho


## De la entrada de un pueblo a la red: a un punto suyo (nb) o, con -1, al que salga más barato.
func _entrada_a_red(e: Array, nb: int, nivel: int) -> bool:
	var sale: Vector2 = e[0] + e[1] * 34.0
	var k := _nodo_libre(e[0] + e[1] * 62.0)
	if k < 0 or _sitio(k).distance_to(e[0]) > 160.0:
		return false
	var ruta := _ruta({k: 0.0}, _nodo(_punto_red(nb)) if nb >= 0 else -1, nivel)
	if ruta.is_empty():
		return false
	var t := Trazo.new()
	t.poner(e[0], false)
	t.hasta(sale, PASO, false)
	if nb < 0:
		_acabar_en_red(t, ruta, 0, nivel, 22)
	else:
		_sumar_ruta(t, ruta, 0, ruta[0].size() - 1)
		t.hasta(_punto_red(nb), PASO, true)
		t.suelto[-1] = 0
		t.alisar(26)
		_nueva_via(nivel, t, -1, nb)
	return true


## Las entradas que sobran: la primera siempre se une; las demás salen al campo como caminos de tierra.
func _unir_pueblos() -> void:
	for q in mg.pueblos:
		var unido: bool = q.libres.size() < q.puntos.size()
		for e in q.libres:
			if _entrada_a_red(e, -1, TIERRA if unido else q.nivel):
				unido = true


func _punto_red(n: int) -> Vector2:
	var v := lista_nodos[n]
	return vias[v.x].pts[v.y]


## El punto de la red más cercano a un sitio (su número en lista_nodos), o -1.
func _red_junto(p: Vector2, tope: float) -> int:
	var mejor := -1
	var d := tope
	var cs := _celdas_de(Rect2(p, Vector2.ZERO).grow(tope))
	for j in range(cs.position.y, cs.end.y):
		for i in range(cs.position.x, cs.end.x):
			var n := nodo_red[j * ancho + i]
			if n >= 0 and tapado[j * ancho + i] == 0:
				var e := _punto_red(n).distance_to(p)
				if e < d:
					d = e
					mejor = n
	return mejor


func _nodo_libre(p: Vector2) -> int:
	for radio in 6:
		for q in 12:
			var k := _nodo(p + Vector2.from_angle(q * TAU / 12.0) * radio * 60.0)
			if tapado[k] == 0 and nodo_red[k] < 0:
				return k
	return -1


## Cada lugar del mapa (casas sueltas, granjas, refugios...) queda unido a la red.
func _unir_lugares() -> void:
	var pendientes := []
	# Los cerros (módulo "cerros", si está) se unen por el pie de su calle, no por cualquier lado
	var zonas: Array = mg.reservas.duplicate()
	var cerros: Node = mg.mundo.modulo("cerros")
	if cerros and cerros.get("lista") != null:
		for c in cerros.lista:
			zonas.erase(c.zona)
			zonas.append(Rect2(c.pie, Vector2.ZERO).grow(5.0))
	for q in mg.pueblos:  # (estos entran por sus calles)
		zonas.erase(q.r)
	for r: Rect2 in zonas:
		if maxf(r.size.x, r.size.y) < 9.0 or r.intersects(mg.barrio):
			continue
		var c := r.get_center()
		if absf(c.x - mg.centro.x) > mg.MEDIO_MUNDO - 100.0 or absf(c.y - mg.centro.z) > mg.MEDIO_MUNDO - 100.0:
			continue
		if mg.costa and (mg.costa.mar(c.x, c.y) > 0.0 or mg.costa.rio_dentro(c.x, c.y) > -4.0):
			continue
		var n := _red_junto(c, 900.0)
		pendientes.append([_punto_red(n).distance_to(c) if n >= 0 else 9999.0, r])
	pendientes.sort_custom(func(a, b): return a[0] < b[0])
	for p in pendientes:
		_unir_lugar(p[1])


func _unir_lugar(r: Rect2) -> void:
	for i in 4:
		for t in [0.25, 0.5, 0.75]:
			var a: Vector2 = r.position + r.size * [Vector2(t, 0), Vector2(t, 1), Vector2(0, t), Vector2(1, t)][i]
			if cerca(a.x, a.y, PRINCIPAL, TIERRA).x < 13.0:
				return
	var fuentes := {}
	var cs := _celdas_de(r.grow(78.0))
	for j in range(cs.position.y, cs.end.y):
		for i in range(cs.position.x, cs.end.x):
			var k := j * ancho + i
			if tapado[k] == 0:
				fuentes[k] = 2.0 * mg.relieve._distancia(r, esquina.x + i * G, esquina.y + j * G)
	if fuentes.is_empty():
		return
	# (si la red ya pasa por al lado, basta con una entrada corta)
	for k: int in fuentes:
		if nodo_red[k] >= 0:
			var q := _punto_red(nodo_red[k])
			var borde := q.clamp(r.position, r.end)
			if q.distance_to(borde) < 90.0:
				var corto := Trazo.new()
				corto.poner(borde, false)
				corto.hasta(q, PASO, true)
				corto.suelto[-1] = 0
				_nueva_via(TIERRA, corto, -1, nodo_red[k])
				return
	var ruta := _ruta(fuentes, -1, TIERRA)
	if ruta.is_empty():
		return
	var t := Trazo.new()
	t.poner(_sitio(ruta[0][0]).clamp(r.position, r.end), false)
	_acabar_en_red(t, ruta, 0, TIERRA, 14)


func _acabar_en_red(t: Trazo, ruta: Array, desde: int, nivel: int, vueltas: int, na := -1) -> void:
	var nb := nodo_red[ruta[0][-1]]
	_sumar_ruta(t, ruta, desde, ruta[0].size() - 1)
	t.hasta(_punto_red(nb), PASO, true)
	t.suelto[-1] = 0
	t.alisar(vueltas)
	_nueva_via(nivel, t, na, nb)


## Caminos de tierra por todo el campo: de cada paraje a la red, y a veces sigue hasta otro camino.
func _unir_parajes() -> void:
	const CADA := 820.0
	var n := floori(mg.MEDIO_MUNDO / CADA)
	var sitios := []
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var p := Vector2(mg.centro.x + (i + _azar.randf_range(-0.36, 0.36)) * CADA, mg.centro.z + (j + _azar.randf_range(-0.36, 0.36)) * CADA)
			sitios.append(p)
	sitios.sort_custom(func(a, b): return a.length_squared() < b.length_squared())
	for p: Vector2 in sitios:
		var k := _nodo(p)
		if tapado[k] or nodo_red[k] >= 0:
			continue
		var ruta := _ruta({k: 0.0}, -1, TIERRA, 0.0, 1800.0)
		if ruta.is_empty():
			continue
		var t := Trazo.new()
		t.poner(p if _nodo(p) == k else _sitio(k), false)
		_acabar_en_red(t, ruta, 1, TIERRA, 14)
		if _azar.randf() < 0.62:
			_seguir(vias.size() - 1, TIERRA, 14)


## Alarga un camino que acaba en ninguna parte hasta otro sitio de la red: cierra una vuelta.
func _seguir(via: int, nivel: int, vueltas: int) -> void:
	var p: Vector2 = vias[via].pts[0]
	var k := _nodo(p)
	var ruta := _ruta({k: 0.0}, -1, nivel, 420.0, 1500.0)
	if ruta.is_empty() or ruta[0].size() < 4:
		return
	var nb := nodo_red[ruta[0][-1]]
	var t := Trazo.new()
	t.poner(p, false)
	if lista_nodos[nb].x == via:
		return
	_acabar_en_red(t, ruta, 1, nivel, vueltas)


## Senderos: a las cimas, y atajos por el bosque entre dos caminos.
func _hacer_senderos() -> void:
	var cimas := []
	for j in range(8, ancho - 8, 1):
		for i in range(8, ancho - 8, 1):
			var k := j * ancho + i
			if altos[k] < 40.0:
				continue
			var cima := true
			for v: Vector2i in VECINOS:
				for l: int in [1, 3, 5]:
					if altos[(j + v.y * l) * ancho + i + v.x * l if j + v.y * l < ancho and i + v.x * l < ancho and j + v.y * l >= 0 and i + v.x * l >= 0 else k] > altos[k]:
						cima = false
						break
				if not cima:
					break
			if cima:
				cimas.append(k)
	for k: int in cimas:
		_sendero(k, false)
	for _i in 110:
		var p := Vector2(mg.centro.x, mg.centro.z) + Vector2.from_angle(_azar.randf() * TAU) * _azar.randf_range(180.0, 3600.0)
		_sendero(_nodo(p), true)


func _sendero(k: int, sigue: bool) -> void:
	if tapado[k] or nodo_red[k] >= 0:
		return
	var ruta := _ruta({k: 0.0}, -1, SENDERO, 0.0, 420.0)
	if ruta.is_empty():
		return
	var t := Trazo.new()
	t.poner(_sitio(k), false)
	_acabar_en_red(t, ruta, 1, SENDERO, 8)
	if sigue:
		_seguir(vias.size() - 1, SENDERO, 8)


# ---------------------------------------------------------------- una vía terminada

## Le da altura al camino, busca sus túneles y lo apunta en los índices.
func _nueva_via(nivel: int, t: Trazo, na := -1, nb := -1) -> void:
	var p := t.p
	var n := p.size()
	if n < 2:
		return
	var s := PackedFloat32Array()
	var nat := PackedFloat32Array()
	s.resize(n)
	nat.resize(n)
	for i in n:
		s[i] = 0.0 if i == 0 else s[i - 1] + p[i].distance_to(p[i - 1])
		nat[i] = mg.relieve.natural(p[i].x, p[i].y)
	var h := nat.duplicate()
	var tun := PackedByteArray()
	tun.resize(n)
	var v := {"nivel": nivel, "medio": MEDIO[nivel], "pts": p, "s": s, "n": nat, "cruces": [], "primero": _ax.size(), "largo": s[-1]}
	var numero := vias.size()
	if nivel < SENDERO:
		_perfil(h, nat, s, t, nivel, na, nb)
		if nivel <= SECUNDARIA:
			_marcar_tuneles(tun, nat, h, s)
	v["h"] = h
	v["tun"] = tun
	vias.append(v)
	for q in [[na, 0.0], [nb, s[-1]]]:
		if q[0] >= 0:
			var otra := lista_nodos[q[0]]
			vias[otra.x].cruces.append([vias[otra.x].s[otra.y], numero])
			v.cruces.append([q[1], otra.x])
			cruces.append({"pos": _punto_red(q[0]), "vias": [otra.x, numero], "nivel": maxi(nivel, vias[otra.x].nivel)})
	_apuntar(numero)


func _perfil(h: PackedFloat32Array, nat: PackedFloat32Array, s: PackedFloat32Array, t: Trazo, nivel: int, na: int, nb: int) -> void:
	var n := h.size()
	# Bajo tierra, derecho de boca a boca
	var i := 0
	while i < n:
		if t.hondo[i]:
			var a := maxi(i - 1, 0)
			var b := i
			while b < n - 1 and t.hondo[b]:
				b += 1
			for q in range(a, b + 1):
				h[q] = lerpf(nat[a], nat[b], (s[q] - s[a]) / maxf(s[b] - s[a], 1.0))
			i = b
		i += 1
	# Media de lo que hay alrededor
	var r := 4 if nivel == PRINCIPAL else 3 if nivel == SECUNDARIA else 2
	for _v in 2:
		var antes := h.duplicate()
		for q in n:
			var suma := 0.0
			for w in range(maxi(q - r, 0), mini(q + r, n - 1) + 1):
				suma += antes[w]
			h[q] = suma / (mini(q + r, n - 1) - maxi(q - r, 0) + 1)
	# Cuesta máxima: a medio camino entre recortar las lomas y rellenar los valles
	var c: float = CUESTA[nivel]
	var bajo := h.duplicate()
	var alto := h.duplicate()
	for q in range(1, n):
		var l := (s[q] - s[q - 1]) * c
		bajo[q] = minf(bajo[q], bajo[q - 1] + l)
		alto[q] = maxf(alto[q], alto[q - 1] - l)
	for q in range(n - 2, -1, -1):
		var l := (s[q + 1] - s[q]) * c
		bajo[q] = minf(bajo[q], bajo[q + 1] + l)
		alto[q] = maxf(alto[q], alto[q + 1] - l)
	# Alturas obligadas: llanos, puntas y uniones con lo que ya hay
	var minimo := PackedFloat32Array()
	var maximo := PackedFloat32Array()
	minimo.resize(n)
	maximo.resize(n)
	for q in n:
		var pin := INF
		if mg.relieve._cuanto_relieve(t.p[q].x, t.p[q].y) < 0.02:
			pin = nat[q]
		if q == 0 or q == n - 1:
			pin = nat[q]
			var otro := na if q == 0 else nb
			if otro >= 0:
				pin = vias[lista_nodos[otro].x].h[lista_nodos[otro].y]
		elif nivel == PRINCIPAL:
			# (el cruce de las dos carreteras de siempre)
			var o := cerca(t.p[q].x, t.p[q].y, PRINCIPAL, PRINCIPAL)
			if o.x < 1.0:
				pin = lerpf(_ha[int(o.y)], _hb[int(o.y)], o.z)
		minimo[q] = pin if pin != INF else -INF
		maximo[q] = pin
	var cc := c * 1.25
	for q in range(1, n):
		var l := (s[q] - s[q - 1]) * cc
		minimo[q] = maxf(minimo[q], minimo[q - 1] - l)
		maximo[q] = minf(maximo[q], maximo[q - 1] + l)
	for q in range(n - 2, -1, -1):
		var l := (s[q + 1] - s[q]) * cc
		minimo[q] = maxf(minimo[q], minimo[q + 1] - l)
		maximo[q] = minf(maximo[q], maximo[q + 1] + l)
	for q in n:
		h[q] = (bajo[q] + alto[q]) * 0.5
		h[q] = (minimo[q] + maximo[q]) * 0.5 if minimo[q] > maximo[q] else clampf(h[q], minimo[q], maximo[q])


func _marcar_tuneles(tun: PackedByteArray, nat: PackedFloat32Array, h: PackedFloat32Array, s: PackedFloat32Array) -> void:
	var n := h.size()
	var i := 0
	while i < n - 1:
		if nat[i] - h[i] > TUNEL:
			var b := i
			while b < n - 1 and nat[b + 1] - h[b + 1] > TUNEL:
				b += 1
			if s[b] - s[i] > 34.0:
				for q in range(i, b):
					tun[q] = 1
			i = b
		i += 1


func _apuntar(numero: int) -> void:
	var v := vias[numero]
	var p: PackedVector2Array = v.pts
	var h: PackedFloat32Array = v.h
	var nivel: int = v.nivel
	var alcance := ALCANCE if nivel < SENDERO else 14.0
	for i in p.size() - 1:
		var e := _ax.size()
		_ax.append(p[i].x)
		_az.append(p[i].y)
		_bx.append(p[i + 1].x)
		_bz.append(p[i + 1].y)
		_ha.append(h[i])
		_hb.append(h[i + 1])
		_via.append(numero)
		_niv.append(nivel)
		_tun.append(v.tun[i])
		var x0 := floori((minf(p[i].x, p[i + 1].x) - alcance) / CELDA)
		var x1 := floori((maxf(p[i].x, p[i + 1].x) + alcance) / CELDA)
		var z0 := floori((minf(p[i].y, p[i + 1].y) - alcance) / CELDA)
		var z1 := floori((maxf(p[i].y, p[i + 1].y) + alcance) / CELDA)
		for cx in range(x0, x1 + 1):
			for cz in range(z0, z1 + 1):
				var c := ((cx + 4096) << 13) | (cz + 4096)
				if not _celdas.has(c):
					_celdas[c] = PackedInt32Array()
				_celdas[c].append(e)
				if _tun[e] != 0:
					if not _celdas_tunel.has(c):
						_celdas_tunel[c] = PackedInt32Array()
					_celdas_tunel[c].append(e)
		var m: Vector2 = (p[i] + p[i + 1]) * 0.5 / mg.TAM
		var parcela := Vector2i(floori(m.x), floori(m.y))
		if not _de_parcela.has(parcela):
			_de_parcela[parcela] = PackedInt32Array()
		_de_parcela[parcela].append(e)
	if nivel == SENDERO:
		return
	# Los nodos de la cuadrícula que tocan este camino (no en un túnel ni pegado a un puente)
	for i in range(1, p.size() - 1):
		if v.tun[i] or v.tun[i - 1] or (nivel == PRINCIPAL and mg.costa and mg.costa.junto_a_puente(Rect2(p[i], Vector2.ZERO).grow(12.0))):
			continue
		var k := _nodo(p[i])
		if nodo_red[k] < 0 or (nivel < TIERRA and _sitio(k).distance_to(p[i]) < _sitio(k).distance_to(_punto_red(nodo_red[k]))):
			nodo_red[k] = lista_nodos.size()
			lista_nodos.append(Vector2i(numero, i))

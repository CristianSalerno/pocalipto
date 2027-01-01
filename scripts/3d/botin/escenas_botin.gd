extends RefCounted
## ESCENAS CON BOTÍN: pequeñas historias en la banquina, en el monte y en las veredas. Nunca un objeto suelto al azar:
## la valija que se abrió al correr, el cajón de ayuda que cayó a tiempo (para nadie), el que se sentó a esperar.
## Cada parcela tiene las suyas, siempre las mismas para el mismo mapa. Junto a los pueblos hay muchas más que lejos.
##
## Una escena es una lista de piezas [qué, x, z, giro, (ladeo)]. X va a lo largo del camino y +Z mira hacia él.
##   qué = un recipiente de hallazgo.gd ("mochila", "valija"...)  o  "*modelo" = solo decorado.

const Piezas = preload("res://scripts/3d/botin/piezas_botin.gd")
const Hallazgo = preload("res://scripts/3d/botin/hallazgo.gd")
const FOGON := "res://assets/animales/objetos/fogon.glb"
const DE_LADO := Vector3(-1.45, 0.0, 0.0)  # boca arriba

const CAMINO := {
	# El éxodo: salieron con todo y se quedaron sin manos
	"exodo": {"peso": 3.0, "radio": 1.7, "piezas": [["valija", -0.7, 0.0, 0.3], ["*ropa", 0.35, 0.1, 0.5], ["atado", 1.5, -0.35, 1.1]]},
	"exodo_largo": {"peso": 2.0, "radio": 2.4, "piezas": [["valija", -1.9, 0.2, -0.5], ["valija", -1.35, -0.55, 0.9], ["mochila", 0.3, -0.4, 0.4], ["*ropa", 1.3, 0.1, 2.2], ["atado", -0.5, 0.5, 0.0]]},
	# El que se cansó de caminar
	"descanso": {"peso": 2.0, "radio": 1.4, "piezas": [["mochila", 0.0, -0.6, 3.14], ["sentado", 0.0, -0.18, 0.0], ["valija", 0.85, -0.25, -0.5], ["*latas", -0.75, 0.25, 0.6]]},
	# El correo llegó hasta acá
	"correo": {"peso": 1.6, "radio": 1.5, "piezas": [["paquete", 0.0, 0.0, 0.2], ["paquete", 1.15, -0.5, 2.3], ["atado", -1.0, -0.25, 0.0]]},
	# Se soltó la lona del camión en la curva
	"carga": {"peso": 2.0, "radio": 1.9, "piezas": [["carga", -0.6, -0.2, 0.35], ["carga", 0.65, 0.35, -0.7], ["*latas", 1.55, -0.3, 1.0]]},
	"militar": {"peso": 0.9, "radio": 1.5, "piezas": [["militar", 0.0, 0.0, 0.15], ["tirado", -1.25, 0.1, 0.5]]},
	"medica": {"peso": 0.9, "radio": 1.5, "piezas": [["medica", 0.45, 0.15, -0.4], ["*manta", -0.5, 0.0, 1.35], ["*latas", 1.2, -0.3, 0.0]]},
}
const MONTE := {
	"campamento": {"peso": 3.0, "radio": 2.4, "piezas": [["*fogon", 0.0, 0.9, 0.0], ["*manta", -1.3, -0.3, 0.35], ["mochila", -0.35, -0.9, 0.3], ["*latas", 0.95, 0.35, 0.8]]},
	"campamento_ultimo": {"peso": 2.0, "radio": 2.4, "piezas": [["*fogon", 0.0, 1.2, 0.0], ["mochila", 0.05, -0.52, 3.3], ["sentado", 0.0, -0.1, 0.0], ["*latas", 0.95, 0.5, 0.2], ["*manta", -1.4, 0.2, 0.1]]},
	"caido": {"peso": 2.0, "radio": 1.5, "piezas": [["tirado", 0.0, 0.0, 0.4], ["mochila", -0.95, -0.95, 0.8, DE_LADO]]},
	"ayuda": {"peso": 1.6, "radio": 3.6, "atras": 2.4, "piezas": [["ayuda", 0.0, 0.0, 0.1], ["*paracaidas", 0.0, 0.0, 0.1]]},
	"militar": {"peso": 0.8, "radio": 1.7, "piezas": [["militar", 0.0, 0.0, 0.2], ["militar", 0.25, -0.75, -0.25], ["*latas", -1.0, 0.4, 0.0]]},
}
const VEREDA := ["exodo", "correo", "descanso", "exodo_largo", "medica"]

const CERCA_DE_GENTE := 110.0  # metros hasta un pueblo o lugar: ahí hay más
const CAMINO_CERCA := 0.8  # probabilidad por parcela de 64 m
const CAMINO_LEJOS := 0.4
const MONTE_CERCA := 0.3
const MONTE_LEJOS := 0.11
const MONTE_LLENO := 0.24  # con "mundo_lleno", lejos de todo pero en zona con vida
const RED_CADA := 95.0  # metros entre escenas en las rutas con curvas y los caminos de tierra ("mundo_lleno")

var modulo: Node3D
var _claros := {}  # parcela -> {posición: radio}: dónde va el pasto pisado (una escena puede tocar dos parcelas)


func _sortear(tabla: Dictionary, azar: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in tabla:
		total += tabla[k]["peso"]
	var r := azar.randf() * total
	for k in tabla:
		r -= tabla[k]["peso"]
		if r <= 0.0:
			return k
	return tabla.keys()[0]


## Las escenas de una parcela: [[nombre, tabla, posición, giro], ...]
func de_parcela(c: Vector2i, cosas: Dictionary) -> Array:
	var mg = modulo.mundo.mundo_grande
	var azar: RandomNumberGenerator = mg._azar_de(c, 7723)
	var t: float = mg.TAM
	var o := Vector2(c.x * t, c.y * t)
	var habitado := _cerca_de_gente(mg, o + Vector2(t, t) / 2.0)
	var salen := []
	for eo in [true, false]:
		for fijo: float in (mg.carreteras_x if eo else mg.carreteras_z):
			var desde: float = o.y if eo else o.x
			if fijo < desde or fijo >= desde + t:
				continue
			if mg.red and not mg.red.sigue_recta(eo, fijo, o.x if eo else o.y, (o.x if eo else o.y) + t):
				continue  # la carretera nueva se fue para otro lado
			var toca: bool = azar.randf() < (CAMINO_CERCA if habitado else CAMINO_LEJOS)
			var cual := _sortear(CAMINO, azar)
			for intento in 6:
				var a: float = (o.x if eo else o.y) + azar.randf_range(5.0, t - 5.0)
				var lado := 1.0 if azar.randf() < 0.5 else -1.0
				var lat: float = fijo + lado * (mg.ANCHO_CARRETERA / 2.0 + azar.randf_range(1.5, 3.2))
				var p := Vector2(a, lat) if eo else Vector2(lat, a)
				# +Z de la escena mira a la carretera
				var giro := (PI if lado > 0.0 else 0.0) if eo else (-PI / 2.0 if lado > 0.0 else PI / 2.0)
				if toca and _sirve(mg, p, giro, CAMINO[cual], cosas, 0.3):
					salen.append([cual, CAMINO, p, giro + azar.randf_range(-0.2, 0.2)])
					toca = false
	var lleno: bool = modulo.mundo.mundo_lleno
	var lejos := MONTE_LLENO if lleno and mg.vida_en(o.x + t / 2.0, o.y + t / 2.0) >= 0.0 else MONTE_LEJOS
	var monte: bool = azar.randf() < (MONTE_CERCA if habitado else lejos)
	var cual_m := _sortear(MONTE, azar)
	for intento in 8:
		var p := o + Vector2(azar.randf_range(6.0, t - 6.0), azar.randf_range(6.0, t - 6.0))
		var giro := azar.randf() * TAU
		if monte and _sirve(mg, p, giro, MONTE[cual_m], cosas, 9.0):
			salen.append([cual_m, MONTE, p, giro])
			monte = false
	if lleno and mg.red:
		_por_la_red(mg, c, cosas, habitado, salen)
	return salen


## Las mismas historias, en los caminos que doblan (los que no son una recta de las de siempre).
func _por_la_red(mg, c: Vector2i, cosas: Dictionary, habitado: bool, salen: Array) -> void:
	var red: RedCaminos = mg.red
	var zona := Rect2(Vector2(c) * mg.TAM, Vector2.ONE * mg.TAM)
	var vistas := {}
	for e in red.tramos_de(c):
		vistas[red.via_de(e)] = red.nivel_de(e)
	for via: int in vistas:
		var nivel: int = vistas[via]
		for k in floori(red.vias[via].largo / RED_CADA):
			var azar := RandomNumberGenerator.new()
			azar.seed = hash([int(mg.semilla), via, k, 7724])
			var q: Array = red.punto(via, (k + azar.randf()) * RED_CADA)
			var eje: Vector2 = q[0]
			if not zona.has_point(eje) or azar.randf() > (0.7 if habitado else (0.5 if mg.vida_en(eje.x, eje.y) >= 0.0 else 0.15)):
				continue
			var u: Vector2 = q[1]
			var eo := absf(u.x) > absf(u.y)
			if nivel == RedCaminos.PRINCIPAL and maxf(absf(u.x), absf(u.y)) > 0.9999 and red.sigue_recta(eo, eje.y if eo else eje.x, (eje.x if eo else eje.y) - 40.0, (eje.x if eo else eje.y) + 40.0):
				continue  # ahí ya las pone la recta
			if red.tunel(eje.x, eje.y, 8.0) > -INF:
				continue
			var cual := _sortear(CAMINO, azar)
			for lado: float in ([1.0, -1.0] if azar.randf() < 0.5 else [-1.0, 1.0]):
				var n := Vector2(-u.y, u.x) * lado
				var p: Vector2 = eje + n * (RedCaminos.MEDIO[nivel] + azar.randf_range(2.4, 3.6))
				var giro := atan2(-n.x, -n.y)  # +Z mira al camino
				if _sirve(mg, p, giro, CAMINO[cual], cosas, 0.3) and salen.all(func(x): return x[2].distance_to(p) > 6.0):
					salen.append([cual, CAMINO, p, giro])
					break


func _cerca_de_gente(mg, p: Vector2) -> bool:
	if mg.barrio.grow(CERCA_DE_GENTE).has_point(p):
		return true
	for r: Rect2 in mg.reservas:
		if r.size.x > 14.0 and r.size.y > 14.0 and r.grow(CERCA_DE_GENTE - 40.0).has_point(p):
			return true
	return false


## ¿Entra ahí? Fuera del asfalto, del agua y de los lugares, en llano y sin árboles, autos ni cabañas encima.
func _sirve(mg, p: Vector2, giro: float, e: Dictionary, cosas: Dictionary, margen: float) -> bool:
	var radio: float = e["radio"]
	if e.has("atras"):  # la tela del paracaídas queda por detrás
		p -= Vector2(sin(giro), cos(giro)) * float(e["atras"]) * 0.7
	if mg.en_carretera(p.x, p.y, margen) or mg.barrio.grow(3.0).has_point(p) or mg._reservado(p.x, p.y, radio + 1.0) or mg._en_camino(p.x, p.y, radio + 1.5):
		return false
	var y: float = mg.altura(p.x, p.y)
	for k in 8:
		var q := p + Vector2.from_angle(k * TAU / 8.0) * radio
		if mg.agua_en(q.x, q.y).x > 0.0 or absf(mg.altura(q.x, q.y) - y) > 0.12 * radio + 0.08:
			return false
	for que in cosas:
		var hueco: float = radio + ({"coche": 2.4, "cabana": 4.0, "arbusto": 0.3, "rama": 0.3}.get(que, 0.7) as float)
		for x in cosas[que]:
			var s: Vector3 = x if x is Vector3 else x[0]
			if Vector2(s.x, s.z).distance_to(p) < hueco:
				return false
	return true


func en_parcela(nodo: Node3D, c: Vector2i, d: Dictionary) -> void:
	var mg = modulo.mundo.mundo_grande
	for s in de_parcela(c, d["cosas"]):
		var sigue := func() -> bool: return is_instance_valid(nodo) and mg.parcelas.get(c, nodo) == nodo
		_apuntar_claro(mg, s[2], s[1][s[0]], s[3])
		montar(nodo, s[1][s[0]], s[2], s[3], sigue)
	for p: Vector2 in _claros.get(c, {}):
		_aplastar_pasto(mg, c, p, _claros[c][p])


## Alrededor de una escena el pasto está pisado: si no, la hierba alta la tapa entera.
func _apuntar_claro(mg, p: Vector2, e: Dictionary, giro: float) -> void:
	var radio: float = e["radio"]
	if e.has("atras"):
		p -= Vector2(sin(giro), cos(giro)) * float(e["atras"]) * 0.7
	var t: float = mg.TAM
	var orilla := Vector2.ONE * (radio + 3.0)
	var desde := Vector2i(((p - orilla) / t).floor())
	var hasta := Vector2i(((p + orilla) / t).floor())
	for y in range(desde.y, hasta.y + 1):
		for x in range(desde.x, hasta.x + 1):
			var c := Vector2i(x, y)
			if not _claros.has(c):
				_claros[c] = {}
			if not _claros[c].has(p):
				_claros[c][p] = radio
				_aplastar_pasto(mg, c, p, radio)  # por si esa parcela ya estaba puesta


## Baja "cuánto pasto hay" en los datos de la parcela (un cuadro cada 2 m), con el borde suave.
func _aplastar_pasto(mg, c: Vector2i, p: Vector2, radio: float) -> void:
	if not mg.relieve.datos.has(c):
		return
	var img: Image = mg.relieve.datos[c]["imagen"]
	var paso: float = mg.TAM / img.get_width()
	var local := p - Vector2(c.x, c.y) * float(mg.TAM)
	var r := ceili((radio + 3.0) / paso) + 1
	var medio := Vector2i((local / paso).floor())
	for j in range(maxi(medio.y - r, 0), mini(medio.y + r + 1, img.get_height())):
		for i in range(maxi(medio.x - r, 0), mini(medio.x + r + 1, img.get_width())):
			var lejos := local.distance_to(Vector2(i, j) * paso)
			var queda := smoothstep(radio + 0.8, radio + 3.0, lejos)
			var color := img.get_pixel(i, j)
			color.g *= queda
			img.set_pixel(i, j, color)
	var pasto: Node = mg.get_node_or_null("PastoVivo")
	if pasto:
		pasto._con_datos = -1  # que vuelva a leerlos


## Pone una escena pieza por pieza (cada una en su fotograma).
func montar(padre: Node3D, e: Dictionary, p: Vector2, giro: float, sigue: Callable) -> void:
	var mg = modulo.mundo.mundo_grande
	for x in e["piezas"]:
		var q := Vector2(x[1], x[2]).rotated(-giro) + p
		var pos: Vector3 = mg._en_el_suelo(Vector3(q.x, 0, q.y)) if mg else Vector3(q.x, 0, q.y)
		var hacer := func() -> void:
			if sigue.call():
				_poner(padre, x, pos, giro + float(x[3]))
		if Reparto.activo():
			Reparto.encargar(hacer, Reparto.por_distancia(Reparto.NORMAL, pos, modulo.mundo.jugador))
		else:
			hacer.call()


func _poner(padre: Node3D, x: Array, pos: Vector3, giro: float) -> void:
	var que: String = x[0]
	if not que.begins_with("*"):
		Hallazgo.poner(padre, modulo, que, pos, giro, x[4] if x.size() > 4 else Vector3.ZERO)
	elif que == "*fogon":
		var f: Node3D = load(FOGON).instantiate()
		f.position = pos
		f.rotation.y = giro
		padre.add_child(f)
		for mi in f.find_children("*", "MeshInstance3D", true, false):
			mi.visibility_range_end = 95.0
	else:
		Piezas.poner(padre, que.substr(1), pos, giro, 95.0)


## Las veredas del barrio: lo que quedó de los que se fueron primero.
func en_el_barrio() -> void:
	var mundo = modulo.mundo
	var azar := RandomNumberGenerator.new()
	azar.seed = hash("escenas_%d" % mundo.semilla_mapa)
	var mapa: Array = mundo.MAPA
	var hechas: Array[Vector2] = []
	var libre := func() -> bool: return is_instance_valid(modulo)
	for intento in 160:
		var y := azar.randi_range(1, mapa.size() - 2)
		var fila: String = mapa[y]
		var x := azar.randi_range(3, maxi(fila.length() - 4, 3))
		var cual: String = VEREDA[azar.randi() % VEREDA.size()]
		if hechas.size() >= 4:
			continue
		var p := Vector2(x + 0.5, y + 0.5)
		if hechas.any(func(h): return h.distance_to(p) < 13.0):
			continue
		# Una franja de 5 × 2 casillas de vereda o pasto, sin nada
		var limpio := true
		for dx in range(-2, 3):
			for dy in [0, -1]:
				if not _letra(mapa, x + dx, y + dy) in ["_", " "]:
					limpio = false
				elif not mundo.casilla_de_fuera_libre(Vector2i(x + dx, y + dy)):
					limpio = false
		if limpio:
			hechas.append(p)
			montar(modulo, CAMINO[cual], p, azar.randf_range(-0.15, 0.15), libre)


func _letra(mapa: Array, x: int, y: int) -> String:
	return mapa[y][x] if y >= 0 and y < mapa.size() and x >= 0 and x < mapa[y].length() else "#"

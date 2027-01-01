extends RefCounted
## VIDA DEL CAMINO (interruptor "mundo_lleno"): lo que uno se cruza por las rutas con curvas, los caminos de tierra,
## los senderos y el campo abierto. Las rectas viejas ya las viste ambiente.gd; esto es para todo lo demás.
##   rutas       autos con su historia (escenas_ruta.gd), paradas de colectivo, carteles, cercas y basura
##   tierra      autos en la zanja, la carga que se cayó del tractor, puestos de verdura sin verdura, bicis
##   senderos    la bici del que siguió a pie, un alto en el camino
##   campo       campamentos, picnics, la cosecha que quedó, el auto que se perdió, la bici contra un árbol
## Donde mg.vida_en() da negativo (el desierto) sale muy poco: ahí la gracia es que no haya nadie.
## Se calcula en otro hilo (nada de nodos) y con su propio azar: no cambia nada de lo que ya había.

const Escenas = preload("res://scripts/3d/pueblos/escenas_ruta.gd")
const CADA := [0.0, 120.0, 105.0, 125.0, 180.0]  # metros entre un sitio y el siguiente, según el camino
const HAY := [0.0, 0.8, 0.75, 0.7, 0.5]  # de esos sitios, cuántos tienen algo
const EN_DESIERTO := 0.3  # lo que queda de todo eso en las zonas vacías
const CAMPO := 0.17  # de cada parcela sin camino
const DETALLE := 14.0  # metros entre carteles, basura y tramos de cerca


static func poner(amb: RefCounted, d: Dictionary, c: Vector2i) -> void:
	var mg: Node = amb.mg
	var zona := Rect2(Vector2(c) * mg.TAM, Vector2.ONE * mg.TAM)
	if mg.red:
		var red: RedCaminos = mg.red
		var vistas := {}
		for e in red.tramos_de(c):
			vistas[red.via_de(e)] = red.nivel_de(e)
		for via: int in vistas:
			var nivel: int = vistas[via]
			_sitios(amb, d, red, via, nivel, zona)
			if nivel != RedCaminos.SENDERO:
				_detalles(amb, d, red, via, nivel, zona)
	_en_el_campo(amb, d, c, zona)


static func _azar(mg: Node, a: int, b: int, sal: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(mg.semilla), a, b, sal])
	return r


## ¿Este punto del camino ya lo viste la carretera recta de siempre, o es un túnel, un lugar o el agua?
static func _ocupado(amb: RefCounted, red: RedCaminos, eje: Vector2, u: Vector2, nivel: int) -> bool:
	var mg: Node = amb.mg
	var eo := absf(u.x) > absf(u.y)
	if nivel == RedCaminos.PRINCIPAL and maxf(absf(u.x), absf(u.y)) > 0.9999:
		var a := eje.x if eo else eje.y
		if red.sigue_recta(eo, eje.y if eo else eje.x, a - 40.0, a + 40.0):
			return true
	return red.tunel(eje.x, eje.y, 8.0) > -INF or mg._reservado(eje.x, eje.y, 6.0) or mg.barrio.grow(16.0).has_point(eje) \
		or mg.bioma(eje.x, eje.y) == "lago"


## Al costado del camino: seco, libre y sin otro camino encima.
static func _costado(amb: RefCounted, red: RedCaminos, p: Vector2) -> bool:
	return red.cerca(p.x, p.y).x > 0.6 and amb._libre(Vector3(p.x, 0, p.y))


static func _lejos_de_cruces(red: RedCaminos, p: Vector2, metros: float) -> bool:
	for q in red.cruces:
		if p.distance_squared_to(q.pos) < metros * metros:
			return false
	return true


# ---------------------------------------------------------------- los sitios

static func _sitios(amb: RefCounted, d: Dictionary, red: RedCaminos, via: int, nivel: int, zona: Rect2) -> void:
	var mg: Node = amb.mg
	var largo: float = red.vias[via].largo
	for k in floori(largo / CADA[nivel]) + 1:
		var r := _azar(mg, via, k, 9103)
		var s: float = (k + r.randf_range(0.2, 0.8)) * CADA[nivel]
		if s < 14.0 or s > largo - 14.0:
			continue
		var q: Array = red.punto(via, s)
		var eje: Vector2 = q[0]
		if not zona.has_point(eje):
			continue
		if r.randf() > HAY[nivel] * (1.0 if mg.vida_en(eje.x, eje.y) >= 0.0 else EN_DESIERTO):
			continue
		if _ocupado(amb, red, eje, q[1], nivel) or not _lejos_de_cruces(red, eje, 20.0):
			continue
		var u: Vector2 = q[1] * (1.0 if r.randf() < 0.5 else -1.0)
		var base := Transform3D(Basis(Vector3.UP, atan2(-u.x, -u.y)), Vector3(eje.x, 0, eje.y))
		var medio: float = RedCaminos.MEDIO[nivel]
		# Cuánto dobla ahí: en una curva cerrada, una fila de autos quedaría fuera del camino
		var recto: bool = minf(absf(red.punto(via, s - 12.0)[1].dot(q[1])), absf(red.punto(via, s + 12.0)[1].dot(q[1]))) > 0.985
		var orilla := base * Vector3(medio + 2.4, 0, 0)
		if not _costado(amb, red, Vector2(orilla.x, orilla.z)):
			continue
		match nivel:
			RedCaminos.SENDERO: _de_sendero(amb, d, r, base, medio)
			RedCaminos.TIERRA: _de_tierra(amb, d, r, base, medio)
			_: _de_ruta(amb, d, r, base, medio, recto)


static func _coche_ok(amb: RefCounted, base: Transform3D) -> bool:
	var campana: Node = amb.mg.mundo.modulo("campana")
	return campana == null or campana.coche_permitido([base.origin])


static func _de_ruta(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float, recto: bool) -> void:
	var n := r.randf()
	if n < 0.14:
		_parada(amb, d, r, base, medio)
	elif n < 0.24 or not _coche_ok(amb, base):
		_bici(amb, d, r, base, medio + 1.3)
	elif n < 0.5:
		Escenas._sin_nafta(amb, d, r, base, medio)
	elif n < 0.68 or not recto:
		Escenas._zanja(amb, d, r, base, medio)
	elif n < 0.82:
		Escenas._cadena(amb, d, r, base, medio)
	elif n < 0.94:
		Escenas._exodo(amb, d, r, base, medio)
	else:
		Escenas._control(amb, d, r, base, medio)


static func _de_tierra(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float) -> void:
	var n := r.randf()
	if n < 0.16:
		_bici(amb, d, r, base, medio + 1.1)
	elif n < 0.24:
		_parada(amb, d, r, base, medio)
	elif n < 0.35:
		_puesto(amb, d, r, base, medio)
	elif n < 0.46:
		_carga_caida(amb, d, r, base, medio)
	elif not _coche_ok(amb, base):
		_alto(amb, d, r, base, medio + 2.6)
	elif n < 0.76:
		Escenas._sin_nafta(amb, d, r, base, medio)
	else:
		Escenas._zanja(amb, d, r, base, medio)


static func _de_sendero(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float) -> void:
	if r.randf() < 0.55:
		_bici(amb, d, r, base, medio + 1.0)
	else:
		_alto(amb, d, r, base, medio + 2.8)


## La parada del colectivo que no viene: el refugio mira al camino, con el que dejó las cosas en el banco.
static func _parada(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float) -> void:
	var x := medio + 2.3
	Escenas._pieza(amb, d, base, "parada", x, 0.0, -PI / 2.0)
	Escenas._cosa(amb, d, r, base, "papelera", medio + 1.9, 3.4)
	Escenas._tirado(amb, d, r, base, [["valija", medio + 1.4, -3.3], [Escenas.EQUIPAJE[r.randi() % Escenas.EQUIPAJE.size()], medio + 1.1, 1.0]])
	if r.randf() < 0.35:
		d["bicis"].append([base * Vector3(medio + 1.2, 0, 4.9), base.basis.get_euler().y + r.randf_range(-0.4, 0.4), 0.0, 1.0])


## Una bici tirada y lo que llevaba encima.
static func _bici(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, x: float) -> void:
	d["bicis"].append([base * Vector3(x, 0, 0), base.basis.get_euler().y + r.randf_range(-0.7, 0.7), 0.0, 1.0 if r.randf() < 0.5 else -1.0])
	var l := Escenas._bultos(r, r.randi_range(1, 2), x + 0.8, 1.7, 0.7)
	if r.randf() < 0.35:
		l.append(["caja_herramientas", x + 0.7, -1.3])  # intentó arreglarla
	Escenas._tirado(amb, d, r, base, l)


## Un puesto de la ruta: vendía lo que sobraba de la cuota. No sobraba.
static func _puesto(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float) -> void:
	var x := medio + 2.6
	Escenas._pieza(amb, d, base, ["puesto_verdura", "puesto_trastos", "puesto_volcado"][r.randi() % 3], x, 0.0, -PI / 2.0)
	Escenas._cosa(amb, d, r, base, "cartel_bajo", medio + 1.4, -4.6, -PI / 2.0 + r.randf_range(-0.3, 0.3))
	Escenas._tirado(amb, d, r, base, [["cajon_verdura", x - 0.2, 2.2], ["cajon_madera", x + 0.8, 2.5], ["silla_cocina", x + 1.6, 0.2], ["balde", x + 0.9, -2.1]])


## Lo que se cayó del acoplado y nadie volvió a buscar.
static func _carga_caida(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, medio: float) -> void:
	var l := []
	var que: String = ["fardo", "cajon_madera", "cajon_verdura", "bidon_leche"][r.randi() % 4]
	for i in r.randi_range(3, 5):
		l.append([que, medio + r.randf_range(0.5, 2.3), -5.0 + i * 2.3 + r.randf_range(-0.5, 0.5)])
	l.append(["caja_abierta", medio + 2.4, 5.6])
	Escenas._tirado(amb, d, r, base, l)


## Alguien paró a comer. Mesa plegable, dos sillas y la radio (sigue sin dar buenas noticias).
static func _alto(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D, x: float) -> void:
	Escenas._tirado(amb, d, r, base, [["mesa_plegable", x, 0.0], ["silla_cocina", x + 0.1, 1.1], ["silla_cocina", x - 0.1, -1.1],
		["caja_carton", x + 1.5, 0.7], ["valija_abierta", x + 1.4, -1.2], ["botella_verde", x - 0.8, 0.6]])
	Escenas._cosa(amb, d, r, base, "bolsas", x + 2.3, 0.0, r.randf() * TAU)


# ---------------------------------------------------------------- los costados

static func _detalles(amb: RefCounted, d: Dictionary, red: RedCaminos, via: int, nivel: int, zona: Rect2) -> void:
	var mg: Node = amb.mg
	var largo: float = red.vias[via].largo
	var medio: float = RedCaminos.MEDIO[nivel]
	for k in range(1, floori(largo / DETALLE)):
		var q: Array = red.punto(via, k * DETALLE)
		var eje: Vector2 = q[0]
		if not zona.has_point(eje) or _ocupado(amb, red, eje, q[1], nivel):
			continue
		var r := _azar(mg, via, k, 9211)
		var vida: float = mg.vida_en(eje.x, eje.y)
		var u: Vector2 = q[1]
		var n := Vector2(-u.y, u.x) * (1.0 if r.randf() < 0.5 else -1.0)
		var giro := atan2(-u.y, u.x)
		if r.randf() < (0.3 if vida >= 0.0 else 0.08):  # basura en la banquina
			var p := eje + n * (medio + r.randf_range(0.9, 4.5))
			if _costado(amb, red, p):
				var nombre: String = ["bolsas", "cajas", "neumatico", "bidon", "cono", "caja"][r.randi() % 6]
				var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(p.x, amb._suelo(p.x, p.y) - 0.03, p.y))
				if nombre in ["bidon", "cono"] and r.randf() < 0.6:
					t.basis = t.basis * Basis(Vector3.FORWARD, PI / 2.0)
					t.origin.y += 0.3 if nombre == "bidon" else 0.22
				amb._poner(d, nombre, t)
		if nivel != RedCaminos.TIERRA and r.randf() < 0.045:
			var p := eje + n * (medio + 2.2)
			if _costado(amb, red, p):
				amb._poner(d, ["cartel", "cartel_bajo", "flecha"][r.randi() % 3], Transform3D(Basis(Vector3.UP, giro + PI / 2.0 + r.randf_range(-0.4, 0.4))
					* Basis(Vector3.FORWARD, r.randf_range(-0.2, 0.2)), Vector3(p.x, amb._suelo(p.x, p.y) - 0.1, p.y)))
		# Cercas de los campos, por tramos largos y siempre del mismo lado del camino
		if vida < 0.0 or absi(hash(Vector3i(via, k / 8, 31))) % 100 >= 55:
			continue
		var lado := 1.0 if absi(hash(Vector3i(via, k / 8, 32))) % 2 == 0 else -1.0
		for j in 2:
			var w: Array = red.punto(via, minf(k * DETALLE + j * 6.0, largo))
			var v: Vector2 = w[1]
			var p: Vector2 = w[0] + Vector2(-v.y, v.x) * lado * (medio + 6.5)
			if r.randf() < 0.14 or not (mg.bioma(p.x, p.y) in ["pradera", "campo"]) or not _costado(amb, red, p) or not _lejos_de_cruces(red, p, 13.0):
				continue
			var t := Transform3D(Basis(Vector3.UP, atan2(-v.y, v.x)), Vector3(p.x, amb._suelo(p.x, p.y) - 0.03, p.y))
			if r.randf() < 0.15:
				t.basis = t.basis * Basis(Vector3.RIGHT, r.randf_range(-0.5, 0.5))
			amb._poner(d, "cerca", t)
			d["choques"].append([t * Transform3D(Basis(), Vector3(0, 0.6, 0)), Vector3(5.8, 1.2, 0.2)])


# ---------------------------------------------------------------- el campo abierto

static func _en_el_campo(amb: RefCounted, d: Dictionary, c: Vector2i, zona: Rect2) -> void:
	var mg: Node = amb.mg
	var r: RandomNumberGenerator = mg._azar_de(c, 9337)
	var p := zona.position + Vector2(r.randf_range(10.0, mg.TAM - 10.0), r.randf_range(10.0, mg.TAM - 10.0))
	if r.randf() > CAMPO * (1.0 if mg.vida_en(p.x, p.y) >= 0.0 else EN_DESIERTO):
		return
	if amb._dist_rect(mg.barrio, p.x, p.y) < 60.0 or mg.en_carretera(p.x, p.y, 14.0) or not amb._libre(Vector3(p.x, 0, p.y)) or mg._reservado(p.x, p.y, 9.0):
		return
	if not (mg.bioma(p.x, p.y) in ["pradera", "campo", "bosque", "secarral"]):
		return
	for k in 6:  # en llano y en seco
		var q := p + Vector2.from_angle(k * TAU / 6.0) * 4.0
		if mg.agua_en(q.x, q.y).x > 0.0 or absf(amb._suelo(q.x, q.y) - amb._suelo(p.x, p.y)) > 0.7:
			return
	var base := Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(p.x, 0, p.y))
	var abierto: bool = mg.bioma(p.x, p.y) != "bosque"
	var n := r.randf()
	if n < 0.3:
		_campamento(amb, d, r, base)
	elif n < 0.5:
		Escenas._cosa(amb, d, r, base, "arbol_seco", 0.0, -1.2, r.randf() * TAU)
		_bici(amb, d, r, base, 0.6)
	elif n < 0.66:
		_alto(amb, d, r, base, 0.0)
	elif n < 0.86 and abierto:
		_cosecha(amb, d, r, base)
	elif abierto and _coche_ok(amb, base):  # cortó camino por el campo y hasta acá llegó
		Escenas._auto(d, r, base, 0.0, 0.0, 0.0, {"modelo": Escenas._viaje(r), "abrir": ["puerta_1i", "baul"], "estado": Escenas._golpeado(r, r.randf_range(0.0, 0.3), 0.4)})
		Escenas._tirado(amb, d, r, base, Escenas._bultos(r, 3, 0.4, 3.8, 1.4))
	else:
		_alto(amb, d, r, base, 0.0)


static func _campamento(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D) -> void:
	Escenas._cosa(amb, d, r, base, "tienda", 0.0, -3.0)
	var q := base * Vector3(0, 0, -3.0)
	d["choques"].append([Transform3D(base.basis, Vector3(q.x, amb._suelo(q.x, q.z) + 1.0, q.z)), Vector3(2.6, 2.0, 3.6)])
	Escenas._cosa(amb, d, r, base, "fogata", 0.0, 1.0)
	Escenas._cosa(amb, d, r, base, "troncos", -1.6, 1.4, 0.3)
	Escenas._cosa(amb, d, r, base, "troncos", 1.4, 2.2, 1.9)
	Escenas._cosa(amb, d, r, base, "bolsas", -2.6, -4.6, 2.0)
	Escenas._tirado(amb, d, r, base, [["baul", 2.3, -2.4], ["olla", 0.8, 0.6], ["valija_abierta", -2.2, -1.2], ["botella_verde", -0.9, 2.1]])
	if r.randf() < 0.45:
		d["bicis"].append([base * Vector3(3.2, 0, 0.6), base.basis.get_euler().y + r.randf_range(-0.5, 0.5), 0.0, -1.0])


## La cosecha récord que nadie levantó: fardos en hilera y, a veces, el tractor que la iba a llevar.
static func _cosecha(amb: RefCounted, d: Dictionary, r: RandomNumberGenerator, base: Transform3D) -> void:
	var l := []
	for i in 6:
		l.append(["fardo", -2.4 + (i % 2) * 2.6 + r.randf_range(-0.3, 0.3), -4.0 + (i / 2) * 3.4])
	l.append(["bidon_leche", 1.9, 4.4])
	l.append(["cajon_madera", 1.2, 5.1])
	Escenas._tirado(amb, d, r, base, l)
	if r.randf() < 0.4 and _coche_ok(amb, base):
		Escenas._auto(d, r, base, 4.4, 0.0, 0.1, {"modelo": "tractor"})

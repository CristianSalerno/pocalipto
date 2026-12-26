extends RefCounted
## VESTIDO de un barrio: garages junto a las casas, patios con trastos, veredas, fondos de tiendas, obras,
## bicis apoyadas y autos estacionados. Es azar con criterio: cada cosa solo sabe ponerse donde la pondría alguien
## (el buzón en el portillo, el gallinero al fondo, la bici contra la pared...) y nunca encima de otra.
## Usa su propia tirada, para no mover ni una casa de las que ya había.

const Datos = preload("res://datos/pueblos.gd")
const Tiendas = preload("res://datos/plantas_tiendas.gd")
## Lo que la gente vende en las mesas de la feria.
const ENCIMA := ["samovar", "matrioshkas", "matrioshkas", "tetera_roja", "olla", "frasco_pepinos", "frasco_remolacha", "globo_terraqueo", "oso_peluche", "camion_juguete", "telefono_verde", "despertador", "valenki", "planta_geranio", "radio_punto", "ajedrez", "vaso_podstakan"]

var b: Node3D  # el barrio (barrio_casas.gd)
var pueblos: Node3D
var r := RandomNumberGenerator.new()
var ocupado: Array[Rect2] = []  # en metros del barrio
var _patio: Array[Dictionary] = []  # muebles del patio que se está llenando
var _bicis := 0


func _init(barrio: Node3D, modulo_pueblos: Node3D, sal: String) -> void:
	b = barrio
	pueblos = modulo_pueblos
	r.seed = hash("%d_vestir_%s" % [pueblos.mundo.semilla_mapa, sal])


# ---------------------------------------------------------------- herramientas

func ocupar(q: Rect2) -> void:
	ocupado.append(q)
	pueblos.anotar_ocupado(Rect2(q.position + Vector2(b.position.x, b.position.z), q.size))


func cabe(q: Rect2) -> bool:
	for o in ocupado:
		if o.intersects(q):
			return false
	return true


static func huella(x: float, z: float, tam: Vector2, giro := 0.0) -> Rect2:
	var c := absf(cos(deg_to_rad(giro)))
	var s := absf(sin(deg_to_rad(giro)))
	var t := Vector2(tam.x * c + tam.y * s, tam.x * s + tam.y * c)
	return Rect2(Vector2(x, z) - t / 2.0, t)


## Busca un hueco de ese tamaño dentro de la zona. INF si no hay.
func hueco(zona: Rect2, tam: Vector2, intentos := 14, aire := 0.35) -> Vector2:
	if zona.size.x < tam.x or zona.size.y < tam.y:
		return Vector2.INF
	for i in intentos:
		var p := Vector2(r.randf_range(zona.position.x + tam.x / 2, zona.end.x - tam.x / 2), r.randf_range(zona.position.y + tam.y / 2, zona.end.y - tam.y / 2))
		if cabe(huella(p.x, p.y, tam).grow(aire)):
			return p
	return Vector2.INF


## Pieza repetida (MultiMesh del barrio) en un hueco de la zona. Devuelve dónde quedó.
func pieza(nombre: String, zona: Rect2, tam: Vector2, giro := 0.0, intentos := 14) -> Vector2:
	var t := huella(0, 0, tam, giro).size
	var p := hueco(zona, t, intentos)
	if p != Vector2.INF:
		b.poner(nombre, p.x, p.y, giro)
		ocupar(huella(p.x, p.y, t))
	return p


## Mueble de la vida diaria (módulo muebles): lo chico se empuja, y los que se abren traen lo suyo dentro.
func mueble(id: String, x: float, z: float, giro := 0.0, y := 0.0, chico := false) -> void:
	if not MueblesMedidas.M.has(id):
		push_warning("Vestir: no existe " + id)
		return
	_patio.append({"id": id, "t": Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), Vector3(x, y, z)), "giro": deg_to_rad(giro), "pos": Vector2(x, z),
		"chico": chico, "suelto": MueblesNuevos.es_suelto(id), "abierto": false, "volcado": false})


func mueble_en(id: String, zona: Rect2, giro := 0.0, intentos := 12) -> Vector2:
	var m: Vector3 = MueblesMedidas.M[id][2]
	var t := huella(0, 0, Vector2(m.x, m.z), giro).size
	var p := hueco(zona, t, intentos, 0.2)
	if p != Vector2.INF:
		mueble(id, p.x, p.y, giro)
		ocupar(huella(p.x, p.y, t))
	return p


## Cierra el patio: todo lo apuntado pasa a ser un "cuarto" al aire libre, que se monta al acercarse.
func cerrar_patio(zona: Rect2) -> void:
	if _patio.is_empty():
		return
	var m: Node = pueblos.mundo.modulo("muebles")
	if m:
		m.amueblar({"padre": b, "tipo": "patio", "rect": zona, "y": 0.0, "alto": 3.0, "semilla": r.randi() & 0xffffff, "puestos": _patio, "mas_lejos": 24.0, "lampara": false})
	_patio = []


## Montón de trastos: lo que se junta contra una pared (barril, neumáticos, cajones...).
func monton(x: float, z: float, giro: float, que: Array, cuantos: int) -> void:
	var a := deg_to_rad(giro)
	var u := Vector2(cos(a), -sin(a))
	var s := 0.0
	for i in cuantos:
		var id: String = que[r.randi() % que.size()]
		var m: Vector3 = MueblesMedidas.M[id][2]
		s += m.x / 2.0
		var p := Vector2(x, z) + u * s
		var h := huella(p.x, p.y, Vector2(m.x, m.z), giro)
		if cabe(h):
			mueble(id, p.x, p.y, giro + r.randf_range(-12, 12))
			ocupar(h)
		s += m.x / 2.0 + r.randf_range(0.1, 0.35)


## Bici de verdad. como: "pared" (apoyada, la pared queda hacia "lado"), "tirada"
func bici(x: float, z: float, giro: float, como: String, lado := 1.0) -> void:
	_bicis += 1
	pueblos.pedir_bici(Vector3(x, 0, z) + b.position, deg_to_rad(giro), 0.28 * lado if como == "pared" else 0.0, (1.0 if r.randf() < 0.5 else -1.0) if como == "tirada" else 0.0)
	ocupar(huella(x, z, Vector2(0.7, 1.8), giro))


func auto(modelo: String, x: float, z: float, giro: float, como := "calle") -> void:
	pueblos.pedir_auto(Vector3(x, 0, z) + b.position, deg_to_rad(giro), modelo, como)
	ocupar(huella(x, z, Vector2(2.2, 4.8), giro))


# ---------------------------------------------------------------- una casa con su terreno

## casa: rectángulo de la casa. puertas: x de las puertas de calle. hacia: +1 si la calle está al sur.
## Devuelve los huecos que hay que dejar en la valla de la calle: [[x0, x1]].
func garage_de(terreno: Rect2, casa: Rect2, frente: float, hacia: float) -> Array:
	var libre_o := casa.position.x - terreno.position.x
	var libre_e := terreno.end.x - casa.end.x
	var al_este := libre_e >= libre_o
	var sitio := maxf(libre_e, libre_o)
	var clase := "casa" if sitio > 6.1 and r.randf() < 0.7 else ("chapa" if sitio > 4.75 else "")
	if clase == "":
		return []
	var d: Dictionary = Datos.GARAGES[clase]
	var an: float = d["ancho"] + 0.32
	var x := (terreno.end.x - an / 2.0 - 0.55) if al_este else (terreno.position.x + an / 2.0 + 0.55)
	var z := frente - hacia * r.randf_range(6.4, 7.4)
	pueblos.poner_garage(clase, Vector3(x, 0, z) + b.position, 0.0 if hacia > 0 else PI)
	var fo: float = d["fondo"] + 0.5
	ocupar(Rect2(x - an / 2, minf(z, z - hacia * fo), an, fo).grow(0.25))
	ocupar(Rect2(x - 1.7, minf(z, frente), 3.4, absf(frente - z)))  # la entrada de autos
	for s in [-0.75, 0.75]:
		b._sendas.append([Vector2(x + s + b.position.x, z + b.position.z), Vector2(x + s + b.position.x, frente + b.position.z + hacia * 1.6)])
	return [[x - 1.75, x + 1.75]]


func parcela(terreno: Rect2, casa: Rect2, frente: float, hacia: float, puertas: Array, puertas_todas: Array) -> void:
	var fondo := terreno.position.y if hacia > 0 else terreno.end.y
	ocupar(casa.grow(0.15))
	for p in puertas_todas:  # delante de cada puerta no se pone nada
		ocupar(Rect2(p.x - 0.9, p.y - 1.6, 1.8, 3.2))
	for x in puertas:
		ocupar(Rect2(x - 0.8, minf(casa.get_center().y, frente), 1.6, absf(frente - casa.get_center().y)))
	var dentro := terreno.grow(-0.7)
	var giro := 0.0 if hacia > 0 else 180.0
	var cara := casa.end.y if hacia > 0 else casa.position.y  # la fachada
	var espalda := casa.position.y if hacia > 0 else casa.end.y
	var jardin := Rect2(dentro.position.x, minf(cara, frente), dentro.size.x, absf(frente - cara)).grow_individual(0, -0.6, 0, -0.6)
	var atras := Rect2(dentro.position.x, minf(espalda, fondo), dentro.size.x, absf(fondo - espalda)).grow_individual(0, -0.7, 0, -0.7)
	var px: float = puertas[0] if not puertas.is_empty() else terreno.get_center().x
	# el portillo: buzón, y canteros a los lados del caminito
	b.poner("buzon", px - 1.25, frente + hacia * 0.35, giro)
	var con_canteros := r.randf()  # unas casas los tienen de a pares, otras uno solo y otras ninguno
	for i in 2:
		for s in [-1.0, 1.0]:
			var p := Vector2(px + s * r.randf_range(1.4, 1.8), frente - hacia * (1.5 + i * r.randf_range(1.6, 2.6)))
			if r.randf() < (0.7 if con_canteros < 0.35 else (0.25 if con_canteros < 0.75 else 0.0)) and cabe(huella(p.x, p.y, Vector2(1, 1))):
				b.poner("cantero", p.x, p.y, r.randf() * 360.0)
				ocupar(huella(p.x, p.y, Vector2(1, 1)))
	# el jardín, a la vista de la calle
	if r.randf() < 0.6:
		pieza("mesa_patio", jardin, Vector2(1.9, 1.9), r.randf_range(-25, 25))
	if r.randf() < 0.5:
		pieza("arena" if r.randf() < 0.5 else "pozo", jardin if r.randf() < 0.5 else atras, Vector2(2.3, 2.3))
		mueble_en("pelota", jardin)
	if r.randf() < 0.45:
		mueble_en("banco_plaza", jardin, giro)
	if r.randf() < 0.5:
		mueble_en("cucha", jardin, r.randf_range(-40, 40) + giro)
	# la bici de la casa: contra la pared, o tirada donde la dejó el nene
	var n := r.randf()
	var lado := 1.0 if r.randf() < 0.5 else -1.0
	if n < 0.5:
		var bx := (casa.position.x - 0.42) if lado < 0 else (casa.end.x + 0.42)
		var bz := casa.get_center().y + hacia * casa.size.y * 0.22
		if cabe(huella(bx, bz, Vector2(0.5, 1.8))):
			bici(bx, bz, giro, "pared", (-1.0 if lado > 0 else 1.0) * (-1.0 if hacia < 0 else 1.0) * -1.0)
	elif n < 0.75:
		var p := hueco(jardin, Vector2(1.9, 1.9))
		if p != Vector2.INF:
			bici(p.x, p.y, r.randf() * 360.0, "tirada")
	# contra las paredes de la casa se junta de todo
	var trastos := ["barril_200", "neumaticos", "cajon_madera", "bolsas_cemento", "lena", "balde", "bidon", "caja_carton", "tacho"]
	for s in [casa.position.x - 0.5, casa.end.x + 0.5]:
		monton(s, casa.get_center().y - r.randf_range(-0.5, 2.0), 90, trastos, r.randi_range(2, 4))
	monton(casa.position.x + r.randf_range(0.6, 2.0), espalda - hacia * 0.5, 0, trastos + ["palangana", "herramientas_jardin"], r.randi_range(2, 4))
	# el fondo: gallinero, invernadero, leña, taller al aire libre
	if r.randf() < 0.55:
		pieza("gallinero", Rect2(atras.position, atras.size - Vector2(1.5, 0)), Vector2(5.0, 1.9), 0.0, 26)
	if r.randf() < 0.45:
		pieza("invernadero", atras, Vector2(2.8, 4.0), 0.0, 26)
	if r.randf() < 0.6:
		pieza("tablas", atras, Vector2(1.1, 2.9), r.randf_range(-20, 20))
	var tronco := mueble_en("tronco_hacha", atras)
	if tronco != Vector2.INF:
		for i in r.randi_range(1, 3):
			mueble_en("lena", Rect2(tronco - Vector2(2, 2), Vector2(4, 4)).intersection(atras), r.randf() * 180.0)
	for i in r.randi_range(3, 5):
		mueble_en(["palangana", "neumatico", "balde", "cajon_madera", "silla_cocina", "bidon", "herramientas_jardin", "fardo"][r.randi() % 8], atras, r.randf() * 360.0)
	# la calle: basura que nadie retira, junto a la valla
	if r.randf() < 0.7:
		var p := hueco(Rect2(terreno.position.x + 1, minf(frente, frente + hacia * 1.4), terreno.size.x - 2, 1.4), Vector2(1.3, 1.1), 10, 0.0)
		if p != Vector2.INF:
			b.poner("basura", p.x, p.y, r.randf() * 360.0)
			ocupar(huella(p.x, p.y, Vector2(1.3, 1.1)))
	cerrar_patio(terreno.grow(1.5))


# ---------------------------------------------------------------- lo común de cada barrio (datos/pueblos.gd)

func barrio(plano: Dictionary, d: Dictionary) -> void:
	for q in plano["piezas"]:  # lo que ya está puesto no se pisa
		var t: Vector2 = {"fuente": Vector2(6.4, 6.4), "estatua": Vector2(4, 4), "cohete": Vector2(6, 6), "tractor": Vector2(4, 6), "mosaico": Vector2(9, 1), "arco": Vector2(9, 2),
			"tendedero": Vector2(4.4, 1.4), "columpio": Vector2(3.6, 3), "pacas": Vector2(3, 3)}.get(q[0], Vector2(2, 1.6))
		ocupar(huella(q[1], q[2], t, q[3]))
	for q in plano["casas"] + Tiendas.EN_BARRIOS.get(b.clave, []):  # edificios (las tiendas llegan después) y su entrada
		var t := Vector2(b.modulo.tamano(q[0]))
		if int(q[3]) % 2 == 1:
			t = Vector2(t.y, t.x)
		var sale: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][int(q[3]) % 4]
		var suyo := Rect2(Vector2(q[1], q[2]), t).grow(0.5)
		ocupar(suyo)
		ocupar(Rect2(suyo.get_center() - Vector2(1.6, 1.6) + sale * t / 2.0, Vector2(3.2, 3.2)).expand(suyo.get_center() + sale * (t / 2.0 + Vector2(2.6, 2.6))))
	for c in plano["calles"]:  # por donde se camina y se maneja no se deja nada tirado
		var de := Vector2(c[1], c[2])
		var hasta := Vector2(c[3], c[4])
		var medio: float = c[5] / 2.0 + 0.15
		var n := maxi(1, ceili(de.distance_to(hasta) / 2.5)) if de.x != hasta.x and de.y != hasta.y else 1
		for i in n:
			ocupar(Rect2(de.lerp(hasta, float(i) / n), Vector2.ZERO).expand(de.lerp(hasta, float(i + 1) / n)).grow(medio))
	for q in d.get("cooperativas", []):
		pueblos.poner_cooperativa(Vector3(q[0], 0, q[1]) + b.position, deg_to_rad(q[2]), q[3])
		var dir := Vector2(cos(deg_to_rad(q[2])), -sin(deg_to_rad(q[2])))
		var atras := Vector2(-sin(deg_to_rad(q[2])), -cos(deg_to_rad(q[2])))
		var a := Vector2(q[0], q[1]) - dir * 2.1 + atras * 7.2
		ocupar(Rect2(a, Vector2.ZERO).expand(Vector2(q[0], q[1]) + dir * (4.1 * (q[3] - 1) + 2.1) - atras * 5.5))
	for q in d.get("garages", []):
		pueblos.poner_garage(q[0], Vector3(q[1], 0, q[2]) + b.position, deg_to_rad(q[3]), q[4] if q.size() > 4 else {})
		var g: Dictionary = Datos.GARAGES[q[0]]
		var atras := Vector2(-sin(deg_to_rad(q[3])), -cos(deg_to_rad(q[3])))
		var c: Vector2 = Vector2(q[1], q[2]) + atras * (g["fondo"] / 2.0 - 2.0)
		ocupar(huella(c.x, c.y, Vector2(g["ancho"] + 0.8, g["fondo"] + 5.0), q[3]))
	for q in d.get("piezas", []):
		b.poner(q[0], q[1], q[2], q[3])
		ocupar(huella(q[1], q[2], {"parada": Vector2(5.2, 2.8), "bicicletero": Vector2(2.6, 2.2), "obra": Vector2(5.4, 4.4)}.get(q[0], Vector2(1.2, 1.2)), q[3]))
		if q[0] == "bicicletero":  # bicis en su sitio, y alguna que ya se cayó
			var a := deg_to_rad(q[3])
			for i in r.randi_range(1, 3):
				var p := Vector3(-0.8 + i * 0.75, 0, 0.1).rotated(Vector3.UP, a)
				pueblos.pedir_bici(Vector3(q[1], 0, q[2]) + p + b.position, a + r.randf_range(-0.06, 0.06), 0.1, 0.0)
	if d.has("feria"):
		_feria(d["feria"])
	for q in d.get("sueltos", []):  # muebles con su sitio exacto (bancos junto al sendero, etc.)
		var m: Vector3 = MueblesMedidas.M[q[0]][2]
		mueble(q[0], q[1], q[2], q[3])
		ocupar(huella(q[1], q[2], Vector2(m.x, m.z), q[3]))
	if d.has("sueltos"):
		cerrar_patio(d["rect_sueltos"])
	for q in d.get("autos", []):
		if q.size() > 5 and r.randf() > float(q[5]):
			continue
		var m: String = q[0][r.randi() % q[0].size()] if q[0] is Array else q[0]
		auto(m, q[1] + r.randf_range(-0.12, 0.12), q[2] + r.randf_range(-0.12, 0.12), q[3] + r.randf_range(-2.5, 2.5), q[4] if q.size() > 4 else "calle")
	for q in d.get("bicis", []):
		bici(q[0], q[1], q[2], q[3], q[4] if q.size() > 4 else 1.0)
	for q in d.get("zonas", []):
		_zona(q[0], q[1])


## LA FERIA: dos hileras de puestos a los lados de un sendero, mirando al paso y a la misma distancia unos de otros.
## f: {"paso": [x, z, x, z...], "xs": [x de cada pareja], "norte": [rubros], "sur": [rubros], "choque": [auto, giro], "contenedor": [x, z, giro]}
func _feria(f: Dictionary) -> void:
	var paso: Array = f["paso"]
	var zona := Rect2(paso[0], paso[1], 0, 0)
	for fila in 2:
		var lado := -1.0 if fila == 0 else 1.0
		var rubros: Array = f["norte" if fila == 0 else "sur"]
		for i in rubros.size():
			var x: float = f["xs"][i]
			for k in range(0, paso.size() - 2, 2):
				var p := Vector2(paso[k], paso[k + 1])
				var q := Vector2(paso[k + 2], paso[k + 3])
				if x < minf(p.x, q.x) or x > maxf(p.x, q.x):
					continue
				var u := (p - q).normalized() * signf(p.x - q.x)  # siempre hacia el este
				var fuera := Vector2(-u.y, u.x) * lado
				var c := p.lerp(q, (x - p.x) / (q.x - p.x)) + fuera * 2.55
				var giro := rad_to_deg(atan2(-fuera.x, -fuera.y))
				_puesto(rubros[i], c, giro)
				if rubros[i] == "volcado":  # el auto salió de la ruta y se lo llevó por delante
					var a := deg_to_rad(giro + float(f["choque"][1]))
					var frente := Vector2(sin(a), cos(a))
					var ca := c - frente * 3.35
					auto(f["choque"][0], ca.x, ca.y, giro + float(f["choque"][1]) + 180.0, "roto")
					for s in [-0.7, 0.7]:
						var hu := ca + Vector2(frente.y, -frente.x) * float(s)
						b._sendas.append([hu + Vector2(b.position.x, b.position.z), hu - frente * 4.5 + Vector2(b.position.x, b.position.z)])
				zona = zona.expand(c)
				break
	var t: Array = f["contenedor"]
	mueble("contenedor", t[0], t[1], t[2])
	ocupar(huella(t[0], t[1], Vector2(1.6, 1.3), t[2]))
	for s in [-1.5, 1.5]:
		b.poner("basura", t[0] + s, t[1] + 0.2, r.randf() * 360.0)
	cerrar_patio(zona.grow(4.0))


## Un puesto con lo suyo. La mercadería de cada rubro ya viene en la pieza; aquí va lo que se puede tocar y abrir.
func _puesto(rubro: String, c: Vector2, giro: float) -> void:
	b.poner("puesto_" + rubro, c.x, c.y, giro)
	ocupar(huella(c.x, c.y, Vector2(2.9, 2.6), giro))
	var a := deg_to_rad(giro)
	var en := func(id: String, x: float, z: float, g := 0.0, y := 0.0) -> void:
		var p := c + Vector2(x * cos(a) + z * sin(a), -x * sin(a) + z * cos(a))
		mueble(id, p.x, p.y, giro + g + r.randf_range(-7, 7), y, y > 0.0)
	if rubro == "volcado":  # lo que voló cayó al lado, no en la otra punta
		en.call("cajon_verdura", 1.75, 0.9, 50.0)
		en.call("taburete_madera", -1.75, -0.2, 30.0)
		return
	en.call("taburete_madera", 0.15, -0.35)  # el del vendedor, detrás del mostrador
	match rubro:
		"verdura":
			en.call("cajon_verdura", 1.85, 0.5)
			en.call("cajon_verdura", 1.85, 0.0)
			en.call("bolsa_papas", 1.8, -0.5)
		"ropa":
			en.call("maniqui", 1.8, 0.65)
			en.call("valija", 1.85, -0.1, 90.0)
			en.call("caja_carton", 1.8, -0.6)
		"repuestos":
			en.call("caja_herramientas", 1.8, 0.6, 90.0)
			en.call("neumaticos", 1.85, 0.0)
			en.call("bidon", 1.8, -0.6)
		"trastos":
			var que := ENCIMA.duplicate()
			for i in 6:  # sobre la mesa, en dos filas
				var id: String = que.pop_at(r.randi() % que.size())
				en.call(id, -0.95 + i * 0.38, 0.3 + 0.24 * (i % 2), 0.0, 0.85)
			en.call(["televisor", "caballito"][r.randi() % 2], 1.9, 0.5)
			en.call("caja_carton", 1.8, -0.35)


func _zona(tipo: String, z: Rect2) -> void:
	match tipo:
		"juegos":
			for id in ["tobogan", "calesita", "subibaja", "arenero", "perekladina"]:
				if r.randf() < 0.8:
					mueble_en(id, z, 90.0 * (r.randi() % 4), 20)
			for i in 2:
				mueble_en("banco_plaza", z, 90.0 * (r.randi() % 4))
			mueble_en("pelota", z)
			mueble_en("urna", z)
			if r.randf() < 0.6:
				var p := hueco(z, Vector2(1.9, 1.9))
				if p != Vector2.INF:
					bici(p.x, p.y, r.randf() * 360.0, "tirada")
		"patio_bloque":  # lo que hay entre edificios: ropa, ajedrez, alfombras, palomar
			for id in ["mesa_ajedrez", "tendedero", "tendedero", "banco_plaza", "banco_plaza", "sacudidor_alfombras", "urna", "palomar", "neumaticos"]:
				if r.randf() < 0.75:
					mueble_en(id, z, 90.0 * (r.randi() % 2), 20)
			for i in r.randi_range(2, 4):
				pieza("cantero", z, Vector2(1.1, 1.1), r.randf() * 90.0)
			for i in 2:
				mueble_en(["palangana", "pelota", "balde", "cajon_madera"][r.randi() % 4], z, r.randf() * 360.0)
		"fondo_tienda":  # cajas, contenedor, carritos
			for id in ["contenedor", "pila_cajas", "pila_cajas", "cajon_madera", "cajon_madera", "carrito", "caja_carton", "caja_carton", "tacho", "barril_200"]:
				mueble_en(id, z, r.randf_range(-15, 15) + 90.0 * (r.randi() % 2), 16)
			pieza("basura", z, Vector2(1.3, 1.1), r.randf() * 360.0)
		"contenedores":
			for i in 2:
				mueble_en("contenedor", z, 0.0 if z.size.x > z.size.y else 90.0, 16)
			for i in 2:
				pieza("basura", z.grow(0.6), Vector2(1.3, 1.1), r.randf() * 360.0)
			mueble_en("neumatico", z)
			mueble_en("caja_carton", z)
		"obra":
			pieza("obra", z, Vector2(5.2, 4.2), 0.0, 20)
			for id in ["bolsas_cemento", "bolsas_cemento", "balde", "pila_cajas", "herramientas_jardin", "barril_200", "cajon_madera"]:
				mueble_en(id, z, r.randf() * 360.0)
			for i in 2:
				pieza("tablas", z, Vector2(1.1, 2.9), 90.0 * (r.randi() % 2))
		"granja":
			for i in r.randi_range(4, 7):
				mueble_en("fardo", z, r.randf() * 180.0)
			for id in ["barril_200", "barril_200", "bidon", "neumaticos", "cajon_madera", "pila_cajas", "balde"]:
				mueble_en(id, z, r.randf() * 360.0)
			pieza("gallinero", z, Vector2(5.0, 1.9), 0.0, 20)
			pieza("tablas", z, Vector2(1.1, 2.9), r.randf_range(-20, 20))
		"vereda":  # máquina de soda, urna, cabina, kvas
			for id in ["maquina_soda", "urna", "banco_plaza", "cabina_telefono", "buzon_correo"]:
				if r.randf() < 0.7:
					mueble_en(id, z, 0.0, 16)
			pieza("cantero", z, Vector2(1.1, 1.1))
		"huertas":  # la quinta de los vecinos
			var gz := z.position.y + 1.0
			while gz < z.end.y - 4.4:
				for gx in range(int(z.position.x) + 1, int(z.end.x) - 1, 2):
					if cabe(huella(gx, gz, Vector2(1.9, 1.0))):
						b.poner("huerta" if r.randf() < 0.55 else "huerta_seca", gx, gz, 0.0 if r.randf() < 0.5 else 180.0)
						ocupar(huella(gx, gz, Vector2(1.9, 1.0)))
				gz += 1.5
			pieza("invernadero", z, Vector2(2.8, 4.0), 0.0, 26)
			for id in ["balde", "herramientas_jardin", "barril_200", "cajon_verdura"]:
				mueble_en(id, z, r.randf() * 360.0)
		"kvas":
			mueble_en("tanque_kvas", z, 0.0, 20)
			mueble_en("cajon_madera", z)
			mueble_en("urna", z)
	cerrar_patio(z.grow(1.0))


# ---------------------------------------------------------------- una casa perdida en el campo

## o: medidas de la casa (obra). al: pasa de metros de la casa a metros del barrio. gr: giro de la casa en grados.
func salvaje(o: RefCounted, al: Callable, gr: float, clase: String) -> void:
	var an: float = o.ancho
	var fo: float = o.fondo
	var zona := func(x0: float, z0: float, x1: float, z1: float) -> Rect2:
		return Rect2(al.call(x0, z0), Vector2.ZERO).expand(al.call(x1, z1))
	ocupar(zona.call(-0.9, -0.3, an + 0.3, fo + 0.3))
	var en: float = b.modulo.entrada_de(o)
	ocupar(zona.call(en - 1.6, fo, en + 1.6, fo + 6.0))  # la entrada de la gente
	ocupar(zona.call(an / 2 - 1.2, -2.2, an / 2 + 1.2, 0.0))
	ocupar(zona.call(an - 2.4, -4.9, an - 0.6, -2.2))  # la letrina
	ocupar(zona.call(-4.5, -0.4, -2.7, 4.4))  # la soga
	ocupar(zona.call(an + 2.4, fo - 1.6, an + 3.6, fo - 0.4))  # la bomba de agua
	if clase != "":
		var g: Dictionary = Datos.GARAGES[clase]
		var medio: float = float(g["ancho"]) / 2.0 + 0.16
		var p: Vector2 = al.call(an + 1.0 + medio, fo - 0.6)
		pueblos.poner_garage(clase, Vector3(p.x, 0, p.y) + b.position, deg_to_rad(gr))
		ocupar(zona.call(an + 0.7, fo - 1.1 - float(g["fondo"]), an + 1.3 + medio * 2.0, fo + 6.0))
		_abrir_valla(zona.call(an + 1.0, fo + 4.0, an + 1.0 + medio * 2.0, fo + 6.0))
		for s in [-0.75, 0.75]:
			var a: Vector2 = al.call(an + 1.0 + medio + s, fo - 0.6)
			var c: Vector2 = al.call(an + 1.0 + medio + s * 1.3, fo + 6.5)
			b._sendas.append([a + Vector2(b.position.x, b.position.z), c + Vector2(b.position.x, b.position.z)])
	var jardin: Rect2 = zona.call(-4.0, fo + 0.8, an + 4.0, fo + 4.4)
	var atras: Rect2 = zona.call(-4.0, -5.6, an + 4.0, -0.9)
	var recto := int(roundf(gr / 90.0)) % 2 == 0
	if r.randf() < 0.55:
		pieza("pozo", jardin, Vector2(1.7, 1.7))
	if r.randf() < 0.5:
		pieza("mesa_patio", jardin, Vector2(1.9, 1.9), r.randf_range(-25, 25))
	if r.randf() < 0.5:
		pieza("gallinero", atras, Vector2(5.0, 1.9), 0.0 if recto else 90.0, 26)
	if r.randf() < 0.35:
		pieza("invernadero", atras, Vector2(2.8, 4.0), 90.0 if recto else 0.0, 26)
	if r.randf() < 0.7:
		pieza("tablas", atras, Vector2(1.1, 2.9), 90.0 if recto else 0.0)
	var tronco := mueble_en("tronco_hacha", atras)
	if tronco != Vector2.INF:
		mueble_en("lena", Rect2(tronco - Vector2(2, 2), Vector2(4, 4)), r.randf() * 180.0)
	for i in r.randi_range(4, 7):
		mueble_en(["palangana", "neumatico", "balde", "cajon_madera", "silla_cocina", "bidon", "herramientas_jardin", "fardo", "barril_200"][r.randi() % 9], atras if r.randf() < 0.65 else jardin, r.randf() * 360.0)
	if r.randf() < 0.45:
		mueble_en("cucha", jardin, gr + r.randf_range(-30, 30))
	if r.randf() < 0.5:  # la bici, tirada donde se bajaron
		var p := hueco(jardin, Vector2(1.9, 1.9))
		if p != Vector2.INF:
			bici(p.x, p.y, r.randf() * 360.0, "tirada")
	cerrar_patio(jardin.merge(atras))


## Quita los trozos de valla que cierran una entrada de autos.
func _abrir_valla(q: Rect2) -> void:
	for p in ["valla", "valla_rota"]:
		if b._sitios.has(p):
			b._sitios[p] = b._sitios[p].filter(func(t: Transform3D) -> bool: return not q.has_point(Vector2(t.origin.x, t.origin.z)))
	b._choques_valla = b._choques_valla.filter(func(c: Array) -> bool: return not q.has_point(Vector2(c[0].origin.x, c[0].origin.z)))
	for c in b.vallas.keys():
		if q.has_point(Vector2(c.x + 0.5 - b.position.x, c.y + 0.5 - b.position.z)):
			b.vallas.erase(c)


# ---------------------------------------------------------------- el barrio donde se empieza (mapa de letras)

## Contra las paredes, trastos; en los jardines, lo de todos los días; en la vereda, lo de la calle.
func mapa_de_letras(mapa: Array, garage: Dictionary) -> void:
	var alto := mapa.size()
	var ancho := 0
	for f in mapa:
		ancho = maxi(ancho, String(f).length())
	var letra := func(x: int, y: int) -> String:
		return mapa[y][x] if y >= 0 and y < alto and x >= 0 and x < String(mapa[y]).length() else " "
	for y in alto:  # todo lo dibujado está ocupado, y delante de puertas y ventanas no se pone nada
		var desde := -1
		for x in ancho + 1:
			var c: String = letra.call(x, y)
			if x < ancho and c != " ":
				if desde < 0:
					desde = x
				if c in "DO":
					ocupar(Rect2(x - 0.4, y - (1.6 if c == "D" else 0.8), 1.8, 4.2 if c == "D" else 2.6))
					ocupar(Rect2(x - (1.6 if c == "D" else 0.8), y - 0.4, 4.2 if c == "D" else 2.6, 1.8))
			elif desde >= 0:
				ocupar(Rect2(desde, y, x - desde, 1))
				desde = -1
	if not garage.is_empty():
		pueblos.poner_garage(garage["clase"], garage["pos"], garage["giro"], {"hay": "auto", "modelo": "lata_familiar"})
		var z: Rect2i = garage["zona"]
		ocupar(Rect2(z))
	var base := ocupado.size()
	# contra las paredes de afuera
	var trastos := ["barril_200", "neumaticos", "cajon_madera", "bolsas_cemento", "lena", "balde", "bidon", "caja_carton", "tacho", "palangana", "herramientas_jardin"]
	for cy in range(0, alto, 16):
		for cx in range(0, ancho, 16):
			for y in range(cy, mini(cy + 16, alto)):
				for x in range(cx, mini(cx + 16, ancho)):
					if letra.call(x, y) != " ":
						continue
					for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
						if letra.call(x + d.x, y + d.y) != "#" or r.randf() > 0.3:
							continue
						var id: String = trastos[r.randi() % trastos.size()]
						var m: Vector3 = MueblesMedidas.M[id][2]
						var p := Vector2(x + 0.5, y + 0.5) + Vector2(d) * (0.42 - m.z / 2.0)
						var giro := 0.0 if d.x == 0 else 90.0
						var h := huella(p.x, p.y, Vector2(m.x, m.z), giro)
						if cabe(h):
							mueble(id, p.x, p.y, giro + r.randf_range(-10, 10))
							ocupar(h)
						break
			# el jardín: solo donde hay casa cerca
			var zona := Rect2(cx, cy, 16, 16).intersection(Rect2(0, 0, ancho, alto)).grow(-0.4)
			for i in 26:
				var p := Vector2(r.randf_range(zona.position.x, zona.end.x), r.randf_range(zona.position.y, zona.end.y))
				var n := r.randf()
				if not _casa_cerca(letra, Vector2i(p), 4):
					continue
				var aqui := Rect2(p - Vector2(2.6, 2.6), Vector2(5.2, 5.2)).intersection(zona)
				if n < 0.05:
					pieza("gallinero", aqui, Vector2(5.0, 1.9), 0.0, 8)
				elif n < 0.1:
					pieza("pozo", aqui, Vector2(1.7, 1.7), 0.0, 6)
				elif n < 0.17:
					pieza("mesa_patio", aqui, Vector2(1.9, 1.9), r.randf_range(-25, 25), 6)
				elif n < 0.25:
					pieza("tablas", aqui, Vector2(1.1, 2.9), r.randf_range(-20, 20), 6)
				elif n < 0.32:
					mueble_en("tendedero", aqui, 90.0 * (r.randi() % 2), 8)
				elif n < 0.4:
					pieza("cantero", aqui, Vector2(1.1, 1.1), r.randf() * 90.0, 6)
				else:
					mueble_en(["palangana", "neumatico", "balde", "cajon_madera", "silla_cocina", "bidon", "herramientas_jardin", "pelota", "banco_plaza", "tronco_hacha", "lena", "cucha", "fardo"][r.randi() % 13], aqui, r.randf() * 360.0, 5)
			cerrar_patio(zona)
	# el cordón: buzón, basura sin retirar, postes de luz
	for y in alto:
		var pasto: int = -1 if letra.call(0, y) == "_" and letra.call(0, y + 1) == "=" else (1 if letra.call(0, y) == "_" and letra.call(0, y - 1) == "=" else 0)
		if pasto == 0:
			continue
		var zc := y + 0.5 + pasto * 0.95
		for x in range(3, ancho - 2, 5):
			var n := r.randf()
			var que := "buzon" if n < 0.2 else ("basura" if n < 0.5 else ("cantero" if n < 0.62 else ""))
			var px := x + r.randf_range(-1.0, 1.0)
			if que != "" and cabe(huella(px, zc, Vector2(1.2, 0.8))):
				b.poner(que, px, zc, 0.0 if pasto < 0 else 180.0)
				ocupar(huella(px, zc, Vector2(1.2, 0.8)))
	# los infectados dan la vuelta a lo que pesa
	for i in range(base, ocupado.size()):
		var o := ocupado[i]
		if o.size.x < 0.9 and o.size.y < 0.9:
			continue
		for y in range(floori(o.position.y + 0.3), ceili(o.end.y - 0.3)):
			for x in range(floori(o.position.x + 0.3), ceili(o.end.x - 0.3)):
				tapar(Vector2i(x, y))


func tapar(c: Vector2i) -> void:
	for q in [pueblos.mundo.rejilla, pueblos.mundo.rejilla_romper]:
		if q.is_in_boundsv(c):
			q.set_point_solid(c, true)


static func _casa_cerca(letra: Callable, c: Vector2i, r_max: int) -> bool:
	for y in range(-r_max, r_max + 1, 2):
		for x in range(-r_max, r_max + 1, 2):
			for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
				if letra.call(c.x + x + d.x, c.y + y + d.y) in ["#", "F"]:
					return true
	return false

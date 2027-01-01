class_name Manto
extends RefCounted
## MANTO: la única manera de poner en el mundo "suelo de tal material con tal forma" sin que se vea
## un rectángulo. Se piden formas (tramos, rectángulos, discos, líneas o casillas) de cuatro
## materiales y se tienden todas juntas en UNA capa que se funde con el campo (shaders/manto.gdshader):
##
##     var m := Manto.new()
##     m.tramo(Manto.ASFALTO, Vector2(0, 0), Vector2(60, 0), 3.5)   # calle de 7 m de ancho
##     m.rect(Manto.BALDOSA, Rect2(10, 10, 14, 14))
##     m.tender(self, 0.02)
##
## Las medidas son metros del MUNDO (x, z). Se puede calcular en la carga: no crea nada después.

const Sombreador = preload("res://shaders/manto.gdshader")
const Pintura = preload("res://shaders/pintura_suelo.gdshader")
const ASFALTO := 0
const BALDOSA := 1
const TIERRA := 2
const HORMIGON := 3
const PX := 0.5       # metros por píxel de la textura de distancias
const ALCANCE := 4.0  # metros que se guardan a cada lado del borde
const CELDA := 2.0    # cuadros de la malla (los mismos triángulos que el suelo del campo)
const VAIVEN := 0.85  # metros que se tuerce el trazado, como mucho
const ESQUINA := 3.4  # radio con que se redondea el cordón en los cruces

var formas := []       # [material, clase, datos, caja]
var sitio := Transform2D.IDENTITY  # de los metros en que se pide a los del mundo
var huecos: Array[Rect2] = []  # donde no va manto (suelos de casas): solo cuadros enteros
var vaiven := VAIVEN
var minimo := -INF  # con relieve, sobre esta losa ("losa") la capa no baja de esta altura
var losa := Rect2()
var parametros := {}   # los del sombreador que cambian (rodada, tinte_tierra, quemado…)

var recorte := Rect2()  # si tiene tamaño, solo se pinta eso (mundo, en múltiplos de CELDA): las manzanas de una ciudad se tocan sin pisarse

static var tendidos := []  # [malla, manto, caja] de lo tendido: así las pisadas saben qué suelo hay
static var _ruido: Texture2D
static var _serpentea: FastNoiseLite
static var _ondas: FastNoiseLite
static var _roturas: FastNoiseLite
static var _pinturas := {}


static func ruido() -> Texture2D:
	if _ruido == null:
		_ruido = load("res://scripts/3d/relieve.gd").textura_ruido()
	return _ruido


## Cuánto se tuerce el trazado en un punto del mundo (igual para suelos, cordones y consultas).
static func desvio(x: float, z: float) -> Vector2:
	if _serpentea == null:
		var r := FastNoiseLite.new()
		r.seed = 31
		r.frequency = 0.034
		r.fractal_octaves = 2
		_serpentea = r
		_ondas = FastNoiseLite.new()  # la ondulación corta del cordón: unos 20 cm cada 6 u 8 metros
		_ondas.seed = 58
		_ondas.frequency = 0.1
		_ondas.fractal_type = FastNoiseLite.FRACTAL_NONE
	var largo := Vector2(_serpentea.get_noise_2d(x, z), _serpentea.get_noise_2d(x + 517.0, z - 211.0)) * 2.0
	var corto := Vector2(_ondas.get_noise_2d(x, z), _ondas.get_noise_2d(x - 133.0, z + 341.0)) * 0.42
	return (largo + corto).clamp(-Vector2.ONE, Vector2.ONE)


## Dónde está vencido el cordón (0 = sano, 1 = comido por la tierra y el pasto).
static func roto(x: float, z: float) -> float:
	if _roturas == null:
		_roturas = FastNoiseLite.new()
		_roturas.seed = 77
		_roturas.frequency = 0.075
		_roturas.fractal_octaves = 2
	return smoothstep(0.12, 0.42, _roturas.get_noise_2d(x, z))


## Un manto que se dibuja con las medidas del nodo (sus metros locales, con su giro), y no con las del mundo.
static func de(padre: Node3D) -> Manto:
	var m := Manto.new()
	var t := padre.global_transform if padre.is_inside_tree() else padre.transform
	m.sitio = Transform2D(Vector2(t.basis.x.x, t.basis.x.z), Vector2(t.basis.z.x, t.basis.z.z), Vector2(t.origin.x, t.origin.z))
	return m


func vacio() -> bool:
	return formas.is_empty()


## Una calle o senda recta de "medio" metros a cada lado (el vaivén ya la tuerce). Las puntas son redondas.
func tramo(material: int, a: Vector2, b: Vector2, medio: float) -> void:
	a = sitio * a
	b = sitio * b
	formas.append([material, "tramo", [a, b, medio], Rect2(a, Vector2.ZERO).expand(b).grow(medio)])


func linea(material: int, puntos: PackedVector2Array, medio: float) -> void:
	for i in puntos.size() - 1:
		tramo(material, puntos[i], puntos[i + 1], medio)


func rect(material: int, r: Rect2, redondeo := 1.5) -> void:
	r = sitio * r
	formas.append([material, "rect", [r.get_center(), r.size / 2.0, minf(redondeo, minf(r.size.x, r.size.y) / 2.0)], r])


func disco(material: int, centro: Vector2, radio: float) -> void:
	tramo(material, centro, centro, radio)


## Franja desigual a caballo del borde de un rectángulo (una losa o un piso de verdad que no se puede romper):
## unas veces entra mucho y otras casi nada, así el canto recto deja de verse. "lados" = "nsoe" (z-, z+, x-, x+).
func orla(material: int, r: Rect2, medio: float, lados := "nsoe") -> void:
	var a := r.position
	var b := r.end
	var esquinas := {"n": [a, Vector2(b.x, a.y)], "s": [Vector2(a.x, b.y), b], "o": [a, Vector2(a.x, b.y)], "e": [Vector2(b.x, a.y), b]}
	for lado: String in esquinas:
		if not lados.contains(lado):
			continue
		var p: Vector2 = esquinas[lado][0]
		var q: Vector2 = esquinas[lado][1]
		var fuera := (q - p).orthogonal().normalized()
		var n := maxi(ceili(p.distance_to(q) / 2.2), 1)
		var antes := p
		for i in n + 1:
			var c := p.lerp(q, float(i) / n)
			var w := sitio * c
			var s := sin(w.x * 1.31 + w.y * 0.77) * 0.6 + sin(w.x * 0.43 - w.y * 0.59 + 1.7) * 0.4
			c += fuera * s * medio * 0.6
			tramo(material, antes, c, medio * (0.95 + 0.4 * sin(w.x * 0.9 + w.y * 1.13)))
			antes = c


## Calle de asfalto con vereda a los lados: los cordones salen después con cordones_de_calles().
func calle(a: Vector2, b: Vector2, medio: float, vereda := 1.8) -> void:
	tramo(ASFALTO, a, b, medio)
	if vereda > 0.0:
		tramo(BALDOSA, a, b, medio + vereda)


## A qué distancia del borde de un material está un punto (positivo = dentro), sin contar el vaivén.
func dentro_de(material: int, p: Vector2, salvo := -1) -> float:
	var d := -INF
	for i in formas.size():
		var f: Array = formas[i]
		if f[0] != material or i == salvo or f[1] == "casillas":
			continue
		if f[1] == "filete":
			d = maxf(d, _en_filete(p - f[2][0], f[2]))
			continue
		var a: Vector2 = f[2][0]
		var b: Vector2 = f[2][1]
		var m: float = f[2][2]
		if f[1] == "tramo":
			d = maxf(d, m - Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p))
		else:
			var q := (p - a).abs() - (b - Vector2(m, m))
			d = maxf(d, m - q.max(Vector2.ZERO).length() - minf(maxf(q.x, q.y), 0.0))
	return d


## Los trozos [desde, hasta] donde el asfalto toca la vereda (sin los que cruzan otra calle).
func bordes_de_calles() -> Array:
	redondear()
	var lista := []
	for i in formas.size():
		var f: Array = formas[i]
		if f[0] != ASFALTO or f[1] != "tramo" or f[2][0] == f[2][1]:
			continue
		var a: Vector2 = f[2][0]
		var b: Vector2 = f[2][1]
		var l: Vector2 = (b - a).orthogonal().normalized() * (f[2][2] + 0.05)
		var n := roundi(a.distance_to(b))
		for lado: float in [-1.0, 1.0]:
			for k in n:
				var p := a.lerp(b, float(k) / n) + l * lado
				var q := a.lerp(b, float(k + 1) / n) + l * lado
				var medio := (p + q) / 2.0
				if recorte.has_area() and not recorte.has_point(medio):
					continue
				if dentro_de(ASFALTO, medio, i) < -0.3 and dentro_de(BALDOSA, medio + l.normalized() * lado * 0.5) > 0.3:
					lista.append([p, q])
	for i in formas.size():
		var f: Array = formas[i]
		if f[0] == ASFALTO and f[1] == "filete" and f[2][5]:
			for t in _arco(f[2]):
				var medio: Vector2 = (t[0] + t[1]) / 2.0
				if recorte.has_area() and not recorte.has_point(medio):
					continue
				if dentro_de(ASFALTO, medio, i) < -0.15:
					lista.append(t)
	return lista


## Redondea las esquinas donde se cruzan calles: en cada rincón pone un "filete", que es el asfalto que
## queda fuera de un círculo apoyado en las dos orillas. La vereda dobla con el mismo centro.
func redondear() -> void:
	formas = formas.filter(func(f): return f[1] != "filete" or f[2][6])
	var ejes := []  # [desde, hasta, medio ancho, ancho de la vereda]
	for i in formas.size():
		var f: Array = formas[i]
		if f[0] != ASFALTO:
			continue
		if f[1] == "tramo" and f[2][0].distance_to(f[2][1]) > 0.1:
			var vereda := 0.0
			if i + 1 < formas.size():
				var g: Array = formas[i + 1]
				if g[0] == BALDOSA and g[1] == "tramo" and g[2][0] == f[2][0] and g[2][1] == f[2][1]:
					vereda = g[2][2] - f[2][2]
			ejes.append([f[2][0], f[2][1], f[2][2], vereda])
		elif f[1] == "rect":
			var c: Vector2 = f[2][0]
			var h: Vector2 = f[2][1]
			ejes.append([c - Vector2(h.x, 0), c + Vector2(h.x, 0), h.y, 0.0])
			ejes.append([c - Vector2(0, h.y), c + Vector2(0, h.y), h.x, 0.0])
	for i in ejes.size():
		for j in range(i + 1, ejes.size()):
			var a: Array = ejes[i]
			var b: Array = ejes[j]
			var da: Vector2 = (a[1] - a[0]).normalized()
			var db: Vector2 = (b[1] - b[0]).normalized()
			if absf(da.cross(db)) < 0.35:
				continue
			for lado: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
				var na := da.orthogonal() * lado.x
				var nb := db.orthogonal() * lado.y
				for radio: float in [ESQUINA, 2.6, 1.8]:
					# El centro está a "radio" de las dos orillas
					var pa: Vector2 = a[0] + na * (a[2] + radio)
					var pb: Vector2 = b[0] + nb * (b[2] + radio)
					var o := pa + da * ((pb - pa).cross(db) / da.cross(db))
					var sa: float = (o - a[0]).dot(da)
					var sb: float = (o - b[0]).dot(db)
					if sa < -0.5 or sb < -0.5 or sa > a[0].distance_to(a[1]) + 0.5 or sb > b[0].distance_to(b[1]) + 0.5:
						continue
					if dentro_de(ASFALTO, o) > -radio * 0.7:
						continue
					var vereda := minf(a[3], b[3])
					_filete(ASFALTO, o, na, nb, radio, minf(a[2], b[2]), vereda > 0.0)
					if vereda > 0.0 and radio - vereda > 0.3:
						_filete(BALDOSA, o, na, nb, radio - vereda, minf(a[2], b[2]) + vereda, false)
					break


func _filete(material: int, o: Vector2, na: Vector2, nb: Vector2, radio: float, medio: float, cordon: bool, fijo := false) -> void:
	formas.append([material, "filete", [o, na, nb, radio, medio, cordon, fijo], Rect2(o, Vector2.ZERO).grow(radio * 1.5 + 1.0)])


## Lo que mete un filete en el punto "q" (contado desde el centro del círculo); -INF fuera de su rincón.
static func _en_filete(q: Vector2, f: Array) -> float:
	var na: Vector2 = f[1]
	var nb: Vector2 = f[2]
	var cruz := na.cross(nb)
	if q.cross(nb) / cruz > 0.0 or na.cross(q) / cruz > 0.0:
		return -INF
	var tope: float = f[3] + f[4]
	if -q.dot(na) > tope or -q.dot(nb) > tope:
		return -INF
	return minf(q.length() - f[3], minf(f[4], 2.0))


## Los trozos de cordón que siguen la curva de un filete.
static func _arco(f: Array) -> Array:
	var desde := (-(f[1] as Vector2)).angle()
	var giro := (-(f[1] as Vector2)).angle_to(-(f[2] as Vector2))
	var radio: float = f[3] - 0.05
	var n := maxi(roundi(absf(giro) * radio / 0.8), 2)
	var lista := []
	for k in n:
		lista.append([f[0] + Vector2.from_angle(desde + giro * k / n) * radio, f[0] + Vector2.from_angle(desde + giro * (k + 1) / n) * radio])
	return lista


## Calles y veredas hechas con casillas: pone las dos, les redondea las esquinas y devuelve los cordones.
func calles_de_casillas(calle_de: Dictionary, vereda_de: Dictionary) -> Array:
	casillas(ASFALTO, calle_de.keys())
	casillas(BALDOSA, vereda_de.keys())
	var filetes := []
	for c: Vector2i in vereda_de:
		for s: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			# "s" va de la esquina hacia dentro de la vereda: las otras tres casillas son calle
			var dx := Vector2i(s.x, 0)
			var dz := Vector2i(0, s.y)
			if not (calle_de.has(c - dx) and calle_de.has(c - dz) and calle_de.has(c - s)):
				continue
			var radio := minf(3.0, minf(_orilla(calle_de, c, dx, dz), _orilla(calle_de, c, dz, dx)))
			if radio < 0.9:
				continue
			var esquina := Vector2(c) + Vector2(0.5, 0.5) - Vector2(s) * 0.5
			var o := esquina + Vector2(s) * radio
			_filete(ASFALTO, o, Vector2(dx), Vector2(dz), radio, 1.0, true, true)
			filetes.append(formas.back()[2])
			var ancho := 0
			while ancho < 4 and vereda_de.has(c + s * ancho):
				ancho += 1
			if radio - ancho > 0.3:
				_filete(BALDOSA, o, Vector2(dx), Vector2(dz), radio - ancho, ancho + 1.0, false, true)
	var bordes := []
	for c: Vector2i in calle_de:
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not vereda_de.has(c + d):
				continue
			var medio := Vector2(c) + Vector2(0.5, 0.5) + Vector2(d) * 0.5
			if filetes.any(func(f): return _en_filete(medio - f[0], f) > -0.02):
				continue
			var l := Vector2(d).orthogonal() * 0.5
			bordes.append([medio - l, medio + l] if (l.x + l.y) > 0.0 else [medio + l, medio - l])
	for f in filetes:
		bordes.append_array(_arco(f))
	return bordes


## Metros de orilla recta desde la casilla "c" hacia "paso" (la mitad si al final hay otra esquina igual).
static func _orilla(calle_de: Dictionary, c: Vector2i, paso: Vector2i, dentro: Vector2i) -> float:
	for k in range(1, 7):
		if calle_de.has(c + paso * k):
			return k / 2.0
		if not calle_de.has(c + paso * k - dentro):
			return k
	return 7.0


## Casillas de un metro sueltas (el mapa de texto del barrio): se funden en una sola forma.
func casillas(material: int, lista: Array) -> void:
	if lista.is_empty():
		return
	var caja := Rect2(Vector2(lista[0]), Vector2.ONE)
	var hay := {}
	for c in lista:
		hay[Vector2i(c)] = true
		caja = caja.merge(Rect2(Vector2(c), Vector2.ONE))
	formas.append([material, "casillas", hay, caja])


## Lo mismo pero al terminar de colocar los lugares, pegado al relieve de verdad: los lugares se levantan antes
## de reservar su sitio, y si cerca hay una laguna la orilla sube unos centímetros y cortaría el manto en recto.
func tender_en(mundo: Node, padre: Node3D, alto: float) -> void:
	# "self" va atado a la llamada: si no, nadie sujeta el manto y se libera antes de tenderse
	_tender_luego.bind(self).call_deferred(mundo, padre, alto)


func _tender_luego(mundo: Node, padre: Node3D, alto: float, _yo: RefCounted) -> void:
	if not is_instance_valid(padre) or not is_instance_valid(mundo):
		return
	var mg = mundo.get("mundo_grande")
	tender(padre, alto, mg.relieve if mg and absf(padre.global_position.y) < 0.01 else null)


## Tiende la capa. "relieve" (o null) es el del mundo grande: con él la capa sigue las lomas.
func tender(padre: Node3D, alto: float, relieve = null, lejos := 420.0) -> MeshInstance3D:
	if formas.is_empty():
		return null
	return _colocar(_dibujo(), padre, alto, relieve, lejos)


# Pintar las distancias es lo caro y no toca ningún nodo: con muchos pueblos se hace en varios hilos a la vez.
static var _pendientes := []  # [tarea, manto, padre, alto, cordones]

## Como tender() y cordones() juntos, pero se calcula en otro hilo. Hay que llamar a terminar_pendientes() después.
func tender_en_hilo(padre: Node3D, alto: float, hormigon: Material) -> void:
	if formas.is_empty():
		return
	desvio(0.0, 0.0)  # (los ruidos se crean aquí: dos hilos a la vez los harían dobles)
	roto(0.0, 0.0)
	var caja_de_hilo := {}
	var tarea := WorkerThreadPool.add_task(func():
		caja_de_hilo["dibujo"] = _dibujo()
		caja_de_hilo["bordes"] = bordes_de_calles())
	_pendientes.append([tarea, self, padre, alto, hormigon, caja_de_hilo])


static func terminar_pendientes() -> void:
	for q in _pendientes:
		WorkerThreadPool.wait_for_task_completion(q[0])
		q[1]._colocar(q[5]["dibujo"], q[2], q[3])
		cordones(q[2], q[5]["bordes"], q[3], q[4])
	_pendientes.clear()


## [distancias, ancho y alto en píxeles, caja]: la textura con la distancia al borde de cada material.
func _dibujo() -> Array:
	redondear()
	var caja: Rect2 = formas[0][3]
	for f in formas:
		caja = caja.merge(f[3])
	caja = caja.grow(ALCANCE)
	if recorte.has_area():
		caja = recorte
	var o := (caja.position / CELDA).floor() * CELDA
	caja = Rect2(o, ((caja.end - o) / CELDA).ceil() * CELDA)
	var ancho := int(caja.size.x / PX)
	var alto_px := int(caja.size.y / PX)
	var torcidos := PackedVector2Array()  # dónde cae cada píxel, ya torcido
	torcidos.resize(ancho * alto_px)
	for j in alto_px:
		for i in ancho:
			var p := o + Vector2(i + 0.5, j + 0.5) * PX
			torcidos[j * ancho + i] = p + desvio(p.x, p.y) * vaiven
	var datos := PackedByteArray()
	datos.resize(ancho * alto_px * 4)
	for f in formas:
		if f[1] == "casillas":
			datos = _pintar_casillas(datos, torcidos, ancho, alto_px, f)
		else:
			datos = _pintar(datos, torcidos, ancho, alto_px, o, f)
	# La calle manda: la vereda llega hasta el asfalto y no lo pisa (así los cruces salen solos)
	# Donde el cordón está vencido, tierra y pasto se comen un poco de las dos
	for k in range(0, datos.size(), 4):
		if datos[k] > 0 and datos[k + 1] > 255 - datos[k]:
			datos[k + 1] = 255 - datos[k]
			var cerca := 1.0 - absf(datos[k] - 127.5) / 48.0  # (a metro y medio ya no se nota)
			if cerca > 0.0:
				var p := o + Vector2((k / 4) % ancho + 0.5, (k / 4) / ancho + 0.5) * PX
				var menos := int(roto(p.x, p.y) * cerca * 20.0)
				datos[k] = maxi(datos[k] - menos, 0)
				datos[k + 1] = maxi(datos[k + 1] - menos, 0)
	return [datos, ancho, alto_px, caja]


func _colocar(dibujo: Array, padre: Node3D, alto: float, relieve = null, lejos := 420.0) -> MeshInstance3D:
	var datos: PackedByteArray = dibujo[0]
	var ancho: int = dibujo[1]
	var alto_px: int = dibujo[2]
	var caja: Rect2 = dibujo[3]
	var o := caja.position
	var malla := _malla(datos, ancho, caja, alto, relieve, padre.global_position if padre.is_inside_tree() else Vector3.ZERO)
	if malla == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = Sombreador
	mat.render_priority = -10
	mat.set_shader_parameter("distancia", ImageTexture.create_from_image(Image.create_from_data(ancho, alto_px, false, Image.FORMAT_RGBA8, datos)))
	mat.set_shader_parameter("origen", o)
	mat.set_shader_parameter("tamano", caja.size)
	mat.set_shader_parameter("alcance", ALCANCE)
	mat.set_shader_parameter("mojado", 0.0)  # (lo mueve mojado_3d.gd cuando llueve)
	mat.set_shader_parameter("ruido", ruido())
	mat.set_shader_parameter("capas_color", load("res://assets/mundo/suelo/suelo_color.jpg"))
	mat.set_shader_parameter("capas_relieve", load("res://assets/mundo/suelo/suelo_relieve.jpg"))
	mat.set_shader_parameter("asfalto", load("res://assets/texturas/asfalto.png"))
	mat.set_shader_parameter("asfalto_r", load("res://assets/texturas/asfalto_relieve.png"))
	mat.set_shader_parameter("baldosa", load("res://assets/casas/texturas/baldosa.jpg"))
	mat.set_shader_parameter("baldosa_r", load("res://assets/casas/texturas/baldosa_relieve.jpg"))
	mat.set_shader_parameter("hormigon", load("res://assets/energia/texturas/hormigon.jpg"))
	mat.set_shader_parameter("hormigon_r", load("res://assets/energia/texturas/hormigon_relieve.jpg"))
	for clave in parametros:
		mat.set_shader_parameter(clave, parametros[clave])
	var mi := MeshInstance3D.new()
	mi.name = "Manto"
	mi.mesh = malla
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = lejos
	mi.add_to_group("mantos")
	tendidos = tendidos.filter(func(t): return is_instance_valid(t[0]))
	tendidos.append([mi, self, caja])
	padre.add_child(mi)
	if mi.is_inside_tree():
		mi.global_transform = Transform3D(Basis(), Vector3(0, padre.global_position.y, 0))
	return mi


func _pintar(datos: PackedByteArray, torcidos: PackedVector2Array, ancho: int, alto: int, o: Vector2, f: Array) -> PackedByteArray:
	var canal: int = f[0]
	var zona: Rect2 = (f[3] as Rect2).grow(ALCANCE + vaiven)
	var i0 := clampi(floori((zona.position.x - o.x) / PX), 0, ancho)
	var i1 := clampi(ceili((zona.end.x - o.x) / PX), 0, ancho)
	var j0 := clampi(floori((zona.position.y - o.y) / PX), 0, alto)
	var j1 := clampi(ceili((zona.end.y - o.y) / PX), 0, alto)
	if f[1] == "filete":
		for j in range(j0, j1):
			for i in range(i0, i1):
				var k := j * ancho + i
				var d := _en_filete(torcidos[k] - f[2][0], f[2])
				if d > -ALCANCE:
					datos[k * 4 + canal] = maxi(datos[k * 4 + canal], mini(int((d / ALCANCE + 1.0) * 127.5), 255))
		return datos
	var es_tramo: bool = f[1] == "tramo"
	var a: Vector2 = f[2][0]
	var b: Vector2 = f[2][1]  # (punta del tramo, o medio tamaño del rectángulo)
	var m: float = f[2][2]    # (medio ancho, o redondeo)
	var ab := b - a
	var largo2 := maxf(ab.length_squared(), 0.0001)
	var dentro := b - Vector2(m, m)
	for j in range(j0, j1):
		for i in range(i0, i1):
			var k := j * ancho + i
			var p := torcidos[k] - a
			var d: float
			if es_tramo:
				d = m - (p - ab * clampf(p.dot(ab) / largo2, 0.0, 1.0)).length()
			else:
				var q := p.abs() - dentro
				d = m - q.max(Vector2.ZERO).length() - minf(maxf(q.x, q.y), 0.0)
			if d > -ALCANCE:
				var v := mini(int((d / ALCANCE + 1.0) * 127.5), 255)
				if v > datos[k * 4 + canal]:
					datos[k * 4 + canal] = v
	return datos


## Distancia al borde de un montón de casillas: dos pasadas hacia fuera y dos hacia dentro.
func _pintar_casillas(datos: PackedByteArray, torcidos: PackedVector2Array, ancho: int, alto: int, f: Array) -> PackedByteArray:
	var hay: Dictionary = f[2]
	var canal: int = f[0]
	var n := ancho * alto
	var fuera := PackedFloat32Array()
	var dentro := PackedFloat32Array()
	fuera.resize(n)
	dentro.resize(n)
	var tope := ALCANCE + 1.0
	for k in n:
		var si: bool = hay.has(Vector2i(torcidos[k].floor()))
		fuera[k] = 0.0 if si else tope
		dentro[k] = tope if si else 0.0
	fuera = _distancias(fuera, ancho, alto)
	dentro = _distancias(dentro, ancho, alto)
	for k in n:
		var d := dentro[k] - fuera[k]
		if d > -ALCANCE:
			var v := clampi(int((d / ALCANCE + 1.0) * 127.5), 0, 255)
			if v > datos[k * 4 + canal]:
				datos[k * 4 + canal] = v
	return datos


static func _distancias(d: PackedFloat32Array, ancho: int, alto: int) -> PackedFloat32Array:
	var recto := PX
	var esquina := PX * 1.414
	for j in range(1, alto):
		for i in range(1, ancho - 1):
			var k := j * ancho + i
			d[k] = minf(minf(d[k], d[k - 1] + recto), minf(d[k - ancho] + recto, minf(d[k - ancho - 1], d[k - ancho + 1]) + esquina))
	for j in range(alto - 2, -1, -1):
		for i in range(ancho - 2, 0, -1):
			var k := j * ancho + i
			d[k] = minf(minf(d[k], d[k + 1] + recto), minf(d[k + ancho] + recto, minf(d[k + ancho - 1], d[k + ancho + 1]) + esquina))
	return d


func _malla(datos: PackedByteArray, ancho: int, caja: Rect2, alto: float, relieve, _sitio: Vector3) -> ArrayMesh:
	# Sin lomas, los cuadros son de 1 m para poder saltarse los suelos de las casas
	var lado := CELDA if relieve != null or huecos.is_empty() else 1.0
	var nx := int(caja.size.x / lado)
	var nz := int(caja.size.y / lado)
	var por := int(lado / PX)
	var corte := int((1.0 - 3.0 / ALCANCE) * 127.5)  # hasta 3 m por fuera del borde puede haber algo
	var tapado := {}
	for h in huecos:
		for z in range(floori(h.position.y / lado), ceili(h.end.y / lado)):
			for x in range(floori(h.position.x / lado), ceili(h.end.x / lado)):
				if h.grow(0.01).encloses(Rect2(x * lado, z * lado, lado, lado)):
					tapado[Vector2i(x, z)] = true
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var indices := PackedInt32Array()
	var puestos := {}
	var o := caja.position
	for j in nz:
		for i in nx:
			if not tapado.is_empty() and tapado.has(Vector2i(roundi(o.x / lado) + i, roundi(o.y / lado) + j)):
				continue
			var hay := false
			for v in por:
				for u in por:
					var k := (((j * por) + v) * ancho + i * por + u) * 4
					if maxi(maxi(datos[k], datos[k + 1]), maxi(datos[k + 2], datos[k + 3])) > corte:
						hay = true
						break
				if hay:
					break
			if not hay:
				continue
			var esquinas := PackedInt32Array()
			for e in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]:
				if not puestos.has(e):
					puestos[e] = vertices.size()
					var x: float = o.x + e.x * lado
					var z: float = o.y + e.y * lado
					var h: float = alto + (relieve.pisable(x, z) if relieve != null else 0.0)
					if h < minimo and losa.has_point(Vector2(x, z)):
						h = minimo
					vertices.append(Vector3(x, h, z))
					normales.append(relieve.normal(x, z, 1.0) if relieve != null else Vector3.UP)
				esquinas.append(puestos[e])
			indices.append_array([esquinas[0], esquinas[1], esquinas[2], esquinas[1], esquinas[3], esquinas[2]])
	if vertices.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Dónde queda en el mundo un punto del trazado después de torcerlo (para cordones y rayas).
static func torcer(p: Vector2, cuanto := VAIVEN) -> Vector2:
	var q := p
	for i in 3:
		q = p - desvio(q.x, q.y) * cuanto
	return q


## Rayas pintadas y gastadas: cada una es [desde, hasta, ancho] en metros del mundo.
static func rayas(padre: Node3D, lista: Array, alto: float, color := Color(0.8, 0.7, 0.33), cuanto := VAIVEN) -> MeshInstance3D:
	if lista.is_empty():
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for r in lista:
		var a := torcer(r[0], cuanto)
		var b := torcer(r[1], cuanto)
		var l: Vector2 = (b - a).orthogonal().normalized() * r[2] / 2.0
		var q := [a - l, b - l, b + l, a + l]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		var orden := [0, 1, 2, 0, 2, 3] if (b - a).cross(l) > 0.0 else [0, 2, 1, 0, 3, 2]
		for i in orden:
			st.set_uv(uv[i])
			st.add_vertex(Vector3(q[i].x, alto, q[i].y))
	if not _pinturas.has(color):
		var m := ShaderMaterial.new()
		m.shader = Pintura
		m.render_priority = -9
		m.set_shader_parameter("ruido", ruido())
		m.set_shader_parameter("color", color)
		_pinturas[color] = m
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _pinturas[color]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 160.0
	padre.add_child(mi)
	if mi.is_inside_tree():
		mi.global_transform = Transform3D(Basis(), Vector3(0, padre.global_position.y, 0))
	return mi


## Cordones de vereda: piezas de hormigón sueltas de un metro, algunas corridas, hundidas o perdidas.
## "tramos" = [desde, hasta] en metros del mundo.
static func cordones(padre: Node3D, tramos: Array, alto: float, material: Material, cuanto := VAIVEN) -> MultiMeshInstance3D:
	var sitios: Array[Transform3D] = []
	var azar := RandomNumberGenerator.new()
	azar.seed = 90 + tramos.size()
	for t in tramos:
		var a: Vector2 = t[0]
		var b: Vector2 = t[1]
		var piezas := maxi(1, roundi(a.distance_to(b)))
		for i in piezas:
			if azar.randf() < 0.1:
				continue
			var p := torcer(a.lerp(b, float(i) / piezas), cuanto)
			var q := torcer(a.lerp(b, float(i + 1) / piezas), cuanto)
			var medio := (p + q) / 2.0
			var mal := roto(medio.x, medio.y)  # tramos vencidos: piezas perdidas, tumbadas y medio enterradas
			if azar.randf() < mal * 0.6:
				continue
			var suelta := 1.0 + mal * 3.0
			var giro := Basis(Vector3.UP, -(q - p).angle() + azar.randf_range(-0.035, 0.035) * suelta)
			giro = giro * Basis(Vector3(0, 0, 1), azar.randf_range(-0.02, 0.02) * suelta) * Basis(Vector3(1, 0, 0), azar.randf_range(-0.07, 0.07) * suelta)
			var hundido := azar.randf_range(0.0, 0.03) + (0.05 if azar.randf() < 0.08 else 0.0) + mal * azar.randf_range(0.02, 0.07)
			sitios.append(Transform3D(giro.scaled_local(Vector3(p.distance_to(q) * azar.randf_range(0.93, 0.985), 1, 1)), Vector3(medio.x, alto - hundido, medio.y)))
	if sitios.is_empty():
		return null
	var caja := BoxMesh.new()
	caja.size = Vector3(1.0, 0.18, 0.17)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = caja
	mm.instance_count = sitios.size()
	for i in sitios.size():
		mm.set_instance_transform(i, sitios[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 120.0
	padre.add_child(mi)
	if mi.is_inside_tree():
		mi.global_transform = Transform3D(Basis(), Vector3(0, padre.global_position.y, 0))
	return mi

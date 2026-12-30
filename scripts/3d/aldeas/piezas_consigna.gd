extends RefCounted
## Las piezas de VILLA CONSIGNA (AL-06): la plaza, los cinco edificios, el portón y los vehículos pintados.
## Todo sale de Atrezo, de los muebles y de los vehículos que ya había. Cada edificio mira hacia +Z y se
## arma con Obra (una malla por color). Se llama al cargar el mundo desde aldea_3d.gd.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Rotulos := preload("res://scripts/3d/rotulos.gd")
const Obra = preload("res://scripts/3d/aldeas/obra.gd")
const DATOS = preload("res://datos/aldea_villa_consigna.gd")
const MEDIDAS = preload("res://datos/muebles_medidas.gd")
const DENTRO := 34.0  # metros a los que se dejan de dibujar las cosas de adentro

const ARCOIRIS := [Color("#e4473c"), Color("#f39a2d"), Color("#f7d63e"), Color("#4fae5a"), Color("#3f7fd6"), Color("#8a4fc0")]
const TRANS := [Color("#6fcdf0"), Color("#f4a9c4"), Color("#f7f4ee"), Color("#f4a9c4"), Color("#6fcdf0")]
const CREMA := Color("#f2e6cf")
const ROSA := Color("#ee8fb0")
const AZUL := Color("#2f5fc4")
const NOCHE := Color("#25305e")
const AGUA := Color("#58c7bb")
const AMARILLO := Color("#f6cf4a")
const MADERA := Color("#d9b07a")
const NEGRO := Color("#22242b")


## Devuelve false si la pieza no es de las suyas.
static func poner(aldea: Node3D, p: Dictionary, semilla: int) -> bool:
	var pos := Vector3(p["pos"].x, 0, p["pos"].y)
	var g := deg_to_rad(p.get("giro", 0.0))
	var r := Atrezo.raiz(aldea, pos, g)
	match p["tipo"]:
		"vc_plaza": _plaza(aldea, r)
		"vc_porton": _porton(aldea, r)
		"vc_cafe": _cafe(aldea, r)
		"vc_casa": _casa(aldea, r)
		"vc_tienda": _tienda(aldea, r)
		"vc_taller": _taller(aldea, r)
		"vc_nodo": _nodo(aldea, r)
		"vc_vehiculo": _vehiculo(aldea, r, p, semilla)
		"vc_pancarta": _pancarta(aldea, r, p["texto"], p["color"])
		"vc_gato": _gato(r)
		"vc_marcha":
			var m := Node3D.new()
			m.set_script(load("res://scripts/3d/aldeas/marcha.gd"))
			m.name = "Marcha"
			aldea.add_child(m)
			m.preparar(aldea)
		_:
			r.queue_free()
			return false
	if p.has("estorbo"):
		aldea._estorba(p["pos"], p["estorbo"])
	return true


# ---------------------------------------------------------------- ayudas

static func _c(c: Color, rugosidad := 0.8) -> StandardMaterial3D:
	return Atrezo.color(c, rugosidad)


## Un mueble del juego, de adorno (cerrado, con choque).
static func _mueble(r: Node3D, clave: String, pos: Vector3, giro := 0.0, choca := true) -> void:
	var n := Atrezo.raiz(r, pos, deg_to_rad(giro))
	var datos: Dictionary = ModelosMuebles.dar(clave)
	var mallas := [[datos["malla"], Vector3.ZERO]]
	for parte in datos["partes"]:
		if parte != "botin" and not ModelosMuebles.se_abre(clave, parte):
			mallas.append(datos["partes"][parte])
	var puertas = ModelosMuebles.cerrada(clave)
	if puertas:
		mallas.append([puertas, Vector3.ZERO])
	for m in mallas:
		if m[0] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.position = m[1]
		mi.visibility_range_end = DENTRO
		n.add_child(mi)
	if choca and MEDIDAS.M.has(clave):
		var t: Vector3 = MEDIDAS.M[clave][2]
		Atrezo.choque_caja(n, t, MEDIDAS.M[clave][1] + t / 2.0)


static func _texto(aldea: Node3D, r: Node3D, texto: String, pos: Vector3, tam: int, color := Color.WHITE, giro := 0.0, hasta := 60.0, ancho := 0.0) -> Label3D:
	# grande = papel recortado; chico = rotulador
	aldea._texto(r, texto, pos, deg_to_rad(giro), tam, color, "Pocalipto-Papel" if tam >= 60 else "Pocalipto-Rotulador")
	var l: Label3D = r.get_child(r.get_child_count() - 1)
	l.line_spacing = -6
	l.visibility_range_end = hasta
	if ancho > 0.0:
		l.width = ancho / l.pixel_size
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## La letra lisa y sin gracia de la tienda de teléfonos.
static func _limpio(aldea: Node3D, r: Node3D, texto: String, pos: Vector3, tam: int, color := Color.WHITE, giro := 0.0, hasta := 60.0) -> Label3D:
	var l := _texto(aldea, r, texto, pos, tam, color, giro, hasta)
	l.font = load("res://assets/fuentes/PTSans-Regular.ttf")
	return l


## Paredes, piso y techo de un edificio. "abre" = [centro, ancho, alto] del hueco de entrada; "ventanas" = lista igual
## para los vidrios del frente, con la altura del alféizar al final.
static func _casco(o, ancho: float, fondo: float, alto: float, fuera: Color, dentro: Color, abre: Array, ventanas := [], piso := MADERA) -> void:
	var mf := _c(fuera)
	var md := _c(dentro)
	var x := ancho / 2.0
	var z := fondo / 2.0
	o.caja(Vector3(ancho + 0.3, 0.1, fondo + 0.3), Vector3(0, 0.0, 0), _c(Color("#cfc6b4")))
	o.caja(Vector3(ancho - 0.2, 0.04, fondo - 0.2), Vector3(0, 0.05, 0), _c(piso, 0.6))
	for l in [-1.0, 1.0]:
		o.caja(Vector3(0.14, alto, fondo), Vector3(l * (x - 0.07), alto / 2.0, 0), mf)
		o.caja(Vector3(0.05, alto, fondo - 0.4), Vector3(l * (x - 0.16), alto / 2.0, 0), md)
		o.choque(Vector3(0.2, alto, fondo), Vector3(l * (x - 0.1), alto / 2.0, 0))
	o.caja(Vector3(ancho, alto, 0.14), Vector3(0, alto / 2.0, -z + 0.07), mf)
	o.caja(Vector3(ancho - 0.3, alto, 0.05), Vector3(0, alto / 2.0, -z + 0.16), md)
	o.choque(Vector3(ancho, alto, 0.2), Vector3(0, alto / 2.0, -z + 0.1))
	# El frente: columnas entre los huecos, dintel arriba y antepecho debajo de los vidrios
	var huecos := [[abre[0], abre[1], abre[2], 0.0]] + ventanas
	huecos.sort_custom(func(a, b): return a[0] < b[0])
	var desde := -x
	for h in huecos + [[x + 0.5, 1.0, 0.0, 0.0]]:
		var hasta: float = h[0] - h[1] / 2.0
		if hasta - desde > 0.02:
			_muro(o, desde, hasta, 0.0, alto, z, mf, md)
		desde = h[0] + h[1] / 2.0
	for h in huecos:
		var a: float = h[0] - h[1] / 2.0
		var b: float = h[0] + h[1] / 2.0
		_muro(o, a, b, h[2], alto, z, mf, md)
		if h[3] > 0.0:
			_muro(o, a, b, 0.0, h[3], z, mf, md)
		if not is_equal_approx(h[0], abre[0]):
			var centro := Vector3(h[0], (h[2] + h[3]) / 2.0, z - 0.1)
			o.caja(Vector3(h[1], h[2] - h[3], 0.03), centro, Obra.vidrio())
			o.choque(Vector3(h[1], h[2] - h[3], 0.1), centro)
			for lado in [a, b, h[0]]:
				o.caja(Vector3(0.07, h[2] - h[3], 0.1), Vector3(lado, centro.y, z - 0.1), _c(CREMA))
	# Techo con pretil
	o.caja(Vector3(ancho, 0.16, fondo), Vector3(0, alto + 0.02, 0), _c(dentro.lerp(Color.WHITE, 0.4)))
	o.choque(Vector3(ancho, 0.2, fondo), Vector3(0, alto, 0))
	for l in [-1.0, 1.0]:
		o.caja(Vector3(0.2, 0.35, fondo + 0.12), Vector3(l * x, alto + 0.2, 0), _c(CREMA))
		o.caja(Vector3(ancho + 0.2, 0.35, 0.2), Vector3(0, alto + 0.2, l * z), _c(CREMA))


static func _muro(o, a: float, b: float, y0: float, y1: float, z: float, mf: Material, md: Material) -> void:
	if y1 - y0 < 0.02:
		return
	var c := Vector3((a + b) / 2.0, (y0 + y1) / 2.0, z)
	o.caja(Vector3(b - a, y1 - y0, 0.14), c - Vector3(0, 0, 0.07), mf)
	o.caja(Vector3(b - a, y1 - y0, 0.05), c - Vector3(0, 0, 0.16), md)
	o.choque(Vector3(b - a, y1 - y0, 0.2), c - Vector3(0, 0, 0.1))


static func _luz(r: Node3D, pos: Vector3, color := Color("#ffe2b8"), fuerza := 1.6, alcance := 8.0) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = fuerza
	l.omni_range = alcance
	Atrezo.luz_cercana(l, 40.0, 0.0)
	l.shadow_enabled = false
	r.add_child(l)


static func _lampara(o, pos: Vector3, color: Color) -> void:
	o.barra(pos, pos + Vector3(0, 0.8, 0), 0.012, _c(NEGRO))
	o.cilindro(0.06, 0.24, 0.2, pos, _c(color))
	o.bola(0.08, pos - Vector3(0, 0.1, 0), Obra.brillo(Color("#ffe9b0"), 2.0))


static func _maceta(o, pos: Vector3, color: Color, alto := 0.5) -> void:
	o.cilindro(0.24, 0.17, 0.36, pos + Vector3(0, 0.18, 0), _c(color))
	for i in 5:
		var a := i * TAU / 5.0
		o.bola(0.17, pos + Vector3(cos(a) * 0.13, 0.4 + alto * 0.4 + 0.07 * (i % 2), sin(a) * 0.13), _c(Color("#4f9a55").lerp(Color("#7dbb5c"), i / 5.0)), Vector3(1, 1.3, 1), 8)


static func _cartel(o, tam: Vector2, pos: Vector3, fondo: Color, borde: Color) -> void:
	o.blanda(Vector3(tam.x + 0.16, tam.y + 0.16, 0.1), pos, _c(borde))
	o.blanda(Vector3(tam.x, tam.y, 0.1), pos + Vector3(0, 0, 0.03), _c(fondo))


# ---------------------------------------------------------------- la plaza

static func _plaza(aldea: Node3D, r: Node3D) -> void:
	var o := Obra.new(r)
	# El piso: círculo grande, calle hasta el portón y rotonda donde la marcha pega la vuelta
	o.cilindro(13.6, 13.6, 0.05, Vector3(0, 0.01, 0), _c(Color("#c9b48c"), 0.95), Vector3.ZERO, 48)
	o.cilindro(13.0, 13.0, 0.06, Vector3(0, 0.02, 0), _c(Color("#ead9b6"), 0.95), Vector3.ZERO, 48)
	o.cilindro(5.0, 5.0, 0.07, Vector3(0, 0.025, 0), _c(Color("#dcc496"), 0.95), Vector3.ZERO, 36)
	o.caja(Vector3(7.0, 0.05, 16.0), Vector3(0, 0.012, 20.0), _c(Color("#ead9b6"), 0.95))
	o.cilindro(7.0, 7.0, 0.055, Vector3(0, 0.014, 27.0), _c(Color("#ead9b6"), 0.95), Vector3.ZERO, 36)
	o.cilindro(1.4, 1.4, 0.12, Vector3(0, 0.04, 27.0), _c(AGUA), Vector3.ZERO, 24)
	for i in 6:  # paso de cebra arcoíris al salir de la plaza
		o.caja(Vector3(0.9, 0.03, 1.8), Vector3(-2.75 + i * 1.1, 0.045, 14.6), _c(ARCOIRIS[i], 0.9))
	# Veredas de cada edificio
	for v in [[Vector3(-16.0, 0, 0), Vector3(7, 0.05, 3)], [Vector3(16.0, 0, 0), Vector3(7, 0.05, 3)], [Vector3(0, 0, -17.0), Vector3(4, 0.05, 9)]]:
		o.caja(v[1], v[0] + Vector3(0, 0.012, 0), _c(Color("#ead9b6"), 0.95))
	for l in [-1.0, 1.0]:
		o.caja(Vector3(3, 0.05, 8), Vector3(l * 12.0, 0.012, -12.5), _c(Color("#ead9b6"), 0.95), Vector3(0, -l * PI / 4.0, 0))
	# Fuente
	o.cilindro(2.3, 2.4, 0.5, Vector3(0, 0.25, 0), _c(ROSA), Vector3.ZERO, 28)
	o.cilindro(2.05, 2.05, 0.04, Vector3(0, 0.51, 0), Obra.brillo(Color("#5cc4e8"), 0.15), Vector3.ZERO, 28)
	o.cilindro(0.3, 0.4, 1.0, Vector3(0, 0.9, 0), _c(CREMA))
	o.cilindro(1.0, 0.5, 0.22, Vector3(0, 1.4, 0), _c(AMARILLO), Vector3.ZERO, 20)
	o.cilindro(0.9, 0.9, 0.03, Vector3(0, 1.51, 0), Obra.brillo(Color("#5cc4e8"), 0.15), Vector3.ZERO, 20)
	o.bola(0.3, Vector3(0, 1.75, 0), _c(AGUA))
	Atrezo.choque_cilindro(r, 2.4, 0.9)
	aldea._estorba(Vector2.ZERO, 2.8)
	# Lápices de colores en el borde, con lugar para pasar por las veredas y la calle
	for i in 48:
		var a := i * TAU / 48.0
		var p := Vector3(sin(a), 0, cos(a)) * 13.3
		if absf(p.x) < 4.0 and p.z > 0.0 or absf(p.x) < 2.6 or absf(p.z) < 2.4 or absf(absf(p.x) - absf(p.z)) < 3.2 and p.z < 0.0:
			continue
		var c: Color = ARCOIRIS[i % 6]
		o.cilindro(0.11, 0.11, 0.7, p + Vector3(0, 0.35, 0), _c(c), Vector3.ZERO, 6)
		o.cilindro(0.03, 0.11, 0.16, p + Vector3(0, 0.78, 0), _c(MADERA), Vector3.ZERO, 6)
		o.cilindro(0.0, 0.035, 0.06, p + Vector3(0, 0.88, 0), _c(c), Vector3.ZERO, 6)
	# Árboles redondos, macetas y bolitas de colores en el pasto
	for p in DATOS.ARBOLES:
		var b := Vector3(p.x, 0, p.y)
		o.cilindro(0.12, 0.17, 1.7, b + Vector3(0, 0.85, 0), _c(Color("#8a5a3a")), Vector3.ZERO, 8)
		o.bola(1.05, b + Vector3(0, 2.4, 0), _c(Color("#63ad5a")))
		o.bola(0.7, b + Vector3(0.55, 2.0, 0.3), _c(Color("#7bc062")))
		o.bola(0.65, b + Vector3(-0.5, 2.9, -0.2), _c(Color("#7bc062")))
		Atrezo.choque_cilindro(Atrezo.raiz(r, b), 0.22, 2.0)
		aldea._estorba(p, 0.7)
	var azar := RandomNumberGenerator.new()
	azar.seed = 27
	for i in 70:
		var a := azar.randf() * TAU
		var d := azar.randf_range(15.0, 34.0)
		var p := Vector3(cos(a) * d, 0.05, sin(a) * d)
		if absf(p.x) > 8.0 or p.z < 0.0:
			o.bola(azar.randf_range(0.05, 0.11), p, _c(ARCOIRIS[i % 6]), Vector3.ONE, 7)
	for i in 8:
		var a := deg_to_rad([22.0, 63.0, 105.0, 168.0, 192.0, 255.0, 297.0, 338.0][i])
		_maceta(o, Vector3(sin(a), 0, cos(a)) * 12.2, ARCOIRIS[(i * 2) % 6])
		aldea._estorba(Vector2(sin(a), cos(a)) * 12.2, 0.5)
	# Mástiles con banderas y la guirnalda de luces que los une
	var puntas: Array[Vector3] = []
	for i in 6:
		var a := deg_to_rad([35.0, 112.0, 160.0, 200.0, 248.0, 325.0][i])
		var p := Vector3(sin(a), 0, cos(a)) * 11.0
		aldea._estorba(Vector2(p.x, p.z), 0.5)
		o.cilindro(0.05, 0.07, 4.6, p + Vector3(0, 2.3, 0), _c(CREMA), Vector3.ZERO, 8)
		o.bola(0.1, p + Vector3(0, 4.62, 0), _c(AMARILLO))
		o.bandera(1.3, 0.85, p + Vector3(0.7, 4.0, 0), ARCOIRIS if i % 2 == 0 else TRANS)
		puntas.append(p + Vector3(0, 3.4, 0))
	for i in puntas.size():
		var a := puntas[i]
		var b := puntas[(i + 1) % puntas.size()]
		var antes := a
		for k in range(1, 13):
			var t := k / 12.0
			var q := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.6, 0)
			o.barra(antes, q, 0.012, _c(NEGRO), 4)
			if k < 12:
				o.bola(0.06, q - Vector3(0, 0.07, 0), Obra.brillo([Color("#ffe08a"), Color("#ff9ac0"), Color("#8adcff")][k % 3], 1.6), Vector3.ONE, 7)
			antes = q
	# Tótem EN VIVO
	o.blanda(Vector3(1.3, 2.7, 0.3), Vector3(5.4, 1.35, -9.2), _c(NEGRO))
	o.caja(Vector3(1.1, 1.9, 0.04), Vector3(5.4, 1.55, -9.04), Obra.brillo(Color("#f0508a"), 0.7))
	o.choque(Vector3(1.3, 2.7, 0.3), Vector3(5.4, 1.35, -9.2))
	_texto(aldea, r, "● LIVE\n\nREVOLUTION\nEVERY DAY\n6 PM\n(not Mondays)", Vector3(5.4, 1.55, -9.0), 38)
	o.cerrar()
	for i in 4:
		var a := deg_to_rad([50.0, 74.0, 286.0, 310.0][i])
		_mueble(r, "banco_plaza", Vector3(sin(a), 0, cos(a)) * 11.6, rad_to_deg(a) + 180.0)
		aldea._estorba(Vector2(sin(a), cos(a)) * 11.6, 1.0)
	_luz(r, Vector3(0, 3.4, 0), Color("#ffd8a8"), 1.3, 13.0)


static func _porton(aldea: Node3D, r: Node3D) -> void:
	var o := Obra.new(r)
	for l in [-1.0, 1.0]:
		o.blanda(Vector3(0.9, 4.0, 0.9), Vector3(l * 4.2, 2.0, 0), _c(ROSA))
		o.blanda(Vector3(1.1, 0.25, 1.1), Vector3(l * 4.2, 4.1, 0), _c(CREMA))
		o.bola(0.35, Vector3(l * 4.2, 4.5, 0), _c(AMARILLO))
		o.choque(Vector3(0.9, 4.0, 0.9), Vector3(l * 4.2, 2.0, 0))
		o.bandera(1.4, 0.9, Vector3(l * 5.6, 3.4, 0), ARCOIRIS if l < 0 else TRANS)
		# Cerca baja de tablas de colores a cada lado
		for i in 22:
			o.caja(Vector3(0.4, 1.0 + 0.12 * (i % 2), 0.07), Vector3(l * (5.0 + i * 0.5), 0.5, 0), _c(ARCOIRIS[i % 6].lerp(Color.WHITE, 0.25)))
		o.caja(Vector3(11.0, 0.1, 0.05), Vector3(l * 10.2, 0.7, -0.06), _c(CREMA))
		o.choque(Vector3(11.0, 1.1, 0.12), Vector3(l * 10.2, 0.55, 0))
	o.blanda(Vector3(9.6, 1.3, 0.3), Vector3(0, 4.9, 0), _c(NOCHE))
	o.caja(Vector3(9.3, 0.08, 0.34), Vector3(0, 4.4, 0), Obra.brillo(Color("#ff7fb0"), 1.2))
	Rotulos.poner(r, "VILLA CONSIGNA", Vector3(0, 5.0, 0.165), 0.0, 220.0, 0.01)
	Rotulos.poner(r, "VILLA CONSIGNA SALIDA", Vector3(0, 5.0, -0.165), PI, 220.0, 0.01)
	# El cartel de los 2 km, del lado de afuera
	o.cilindro(0.06, 0.06, 2.2, Vector3(6.6, 1.1, 2.2), _c(MADERA), Vector3.ZERO, 8)
	_cartel(o, Vector2(2.7, 1.0), Vector3(6.6, 2.0, 2.27), CREMA, Color("#c0392b"))
	Rotulos.poner(r, "2 KM", Vector3(6.6, 2.0, 2.36), 0.0, 90.0, 0.01)
	o.cerrar()


# ---------------------------------------------------------------- los edificios

static func _cafe(aldea: Node3D, r: Node3D) -> void:
	var o := Obra.new(r)
	_casco(o, 10.0, 8.0, 3.4, ROSA, Color("#f3a5bf"), [0.0, 1.8, 2.5], [[-3.0, 2.9, 2.5, 0.8], [3.0, 2.9, 2.5, 0.8]])
	for i in 20:  # toldo a rayas
		o.caja(Vector3(0.5, 0.05, 1.5), Vector3(-4.75 + i * 0.5, 2.85, 4.65), _c(AZUL if i % 2 == 0 else Color.WHITE), Vector3(0.32, 0, 0))
		o.cilindro(0.25, 0.25, 0.05, Vector3(-4.75 + i * 0.5, 2.6, 5.36), _c(AZUL if i % 2 == 0 else Color.WHITE), Vector3(PI / 2, 0, 0), 12)
	_cartel(o, Vector2(6.4, 1.2), Vector3(0, 4.35, 3.9), AZUL, CREMA)
	Rotulos.poner(r, "LATTE", Vector3(0, 4.35, 3.99), 0.0, 160.0, 0.01)
	# Taza gigante en el techo
	o.cilindro(0.75, 0.5, 1.1, Vector3(-3.7, 4.2, 2.0), _c(Color.WHITE), Vector3.ZERO, 20)
	o.cilindro(0.66, 0.66, 0.05, Vector3(-3.7, 4.74, 2.0), _c(Color("#8a5a3a")), Vector3.ZERO, 20)
	o.cerrar()
	# Adentro
	o.blanda(Vector3(5.6, 1.05, 0.7), Vector3(-1.4, 0.55, -1.6), _c(AZUL))
	o.blanda(Vector3(5.8, 0.08, 0.85), Vector3(-1.4, 1.1, -1.6), _c(MADERA, 0.5))
	o.choque(Vector3(5.6, 1.1, 0.8), Vector3(-1.4, 0.55, -1.6))
	for i in 6:
		o.caja(Vector3(5.6, 0.07, 0.02), Vector3(-1.4, 0.72 - i * 0.07, -1.24), _c(ARCOIRIS[i]))
	# Cafetera y bandeja de medialunas
	o.blanda(Vector3(0.95, 0.6, 0.5), Vector3(-2.9, 1.45, -1.65), _c(Color("#d8dce0"), 0.3))
	o.blanda(Vector3(0.95, 0.1, 0.55), Vector3(-2.9, 1.8, -1.65), _c(Color("#c0392b")))
	for i in 5:
		o.cilindro(0.05, 0.04, 0.09, Vector3(-3.25 + i * 0.17, 1.9, -1.65), _c(ARCOIRIS[i]), Vector3.ZERO, 8)
		o.bola(0.09, Vector3(-0.6 + i * 0.2, 1.2, -1.55), _c(Color("#d8923f")), Vector3(1.0, 0.6, 0.6), 8)
	o.caja(Vector3(1.2, 0.04, 0.4), Vector3(-0.2, 1.15, -1.55), _c(CREMA))
	# Pared del fondo: menú, estante y neón
	o.blanda(Vector3(2.8, 1.5, 0.06), Vector3(-2.9, 2.35, -3.77), _c(NEGRO))
	_texto(aldea, r, "OAT LATTE . . . . . 9\nALMOND LATTE . . 9\nLATTE LATTE . . . 11\nPLAIN COFFEE . . . ask", Vector3(-2.9, 2.35, -3.73), 34, CREMA, 0, DENTRO)
	_texto(aldea, r, "THE PEOPLE'S LATTE", Vector3(1.6, 2.75, -3.76), 74, Color("#59b8ff"), 0, DENTRO).shaded = false
	_cartel(o, Vector2(1.9, 0.8), Vector3(1.6, 1.95, -3.78), AMARILLO, NEGRO)
	_texto(aldea, r, "WI-FI PASSWORD:\nfight4freewifi (paid)", Vector3(1.6, 1.95, -3.69), 26, NEGRO, 0, DENTRO)
	for x in [-3.2, -1.4, 0.4]:
		_lampara(o, Vector3(x, 2.5, -1.5), ARCOIRIS[int(absf(x)) % 6])
	o.bandera(1.2, 0.8, Vector3(-4.75, 2.2, -0.2), TRANS, PI / 2)
	o.bandera(1.2, 0.8, Vector3(4.75, 2.2, -0.2), ARCOIRIS, PI / 2)
	# Computadoras abiertas, todas escribiendo el mismo manifiesto
	for p in [Vector3(-3.1, 0.78, 1.9), Vector3(3.1, 0.78, 1.0)]:
		o.blanda(Vector3(0.4, 0.03, 0.28), p, _c(Color("#c9ced4"), 0.4))
		o.caja(Vector3(0.4, 0.27, 0.02), p + Vector3(0, 0.15, -0.16), _c(Color("#c9ced4"), 0.4), Vector3(-0.2, 0, 0))
		o.caja(Vector3(0.36, 0.23, 0.01), p + Vector3(0, 0.15, -0.145), Obra.brillo(Color("#bfe6ff"), 0.8), Vector3(-0.2, 0, 0))
	o.cerrar(DENTRO, false)
	for x in [-3.3, -2.0, -0.7, 0.6]:
		_mueble(r, "taburete_bar", Vector3(x, 0.05, -0.75))
	_mueble(r, "mesa_redonda", Vector3(-3.1, 0.05, 1.9))
	_mueble(r, "silla_roja", Vector3(-3.1, 0.05, 2.75), 180)
	_mueble(r, "mesa_redonda", Vector3(3.1, 0.05, 1.0))
	_mueble(r, "silla_roja", Vector3(3.1, 0.05, 1.85), 180)
	_mueble(r, "sofa_rojo", Vector3(3.6, 0.05, -2.9))
	_mueble(r, "planta_ficus", Vector3(4.3, 0.05, 3.2))
	_mueble(r, "estante_bar", Vector3(-0.2, 0.05, -3.5))
	_luz(r, Vector3(0, 2.8, 0), Color("#ffd2dc"))


static func _casa(aldea: Node3D, r: Node3D) -> void:
	var o := Obra.new(r)
	_casco(o, 10.0, 8.0, 3.2, Color("#7cc8ea"), Color("#f7efd9"), [0.0, 1.7, 2.5], [[-3.1, 2.4, 2.4, 0.9], [3.1, 2.4, 2.4, 0.9]])
	# Marco rosa de la puerta y piso de arriba amarillo (por fuera: arriba no se sube)
	for l in [-1.0, 1.0]:
		o.blanda(Vector3(0.18, 2.6, 0.24), Vector3(l * 0.95, 1.3, 4.0), _c(ROSA))
	o.blanda(Vector3(2.1, 0.2, 0.24), Vector3(0, 2.6, 4.0), _c(ROSA))
	o.blanda(Vector3(8.0, 2.6, 6.0), Vector3(0, 4.65, -0.6), _c(AMARILLO))
	o.blanda(Vector3(8.5, 0.22, 6.5), Vector3(0, 6.05, -0.6), _c(ROSA))
	o.choque(Vector3(8.0, 2.8, 6.0), Vector3(0, 4.7, -0.6))
	for x in [-2.7, 0.0, 2.7]:
		o.blanda(Vector3(1.4, 1.3, 0.1), Vector3(x, 4.95, 2.41), _c(CREMA))
		o.caja(Vector3(1.2, 1.1, 0.06), Vector3(x, 4.95, 2.45), _c(Color("#4d7c96"), 0.15))
		o.caja(Vector3(0.06, 1.1, 0.06), Vector3(x, 4.95, 2.47), _c(CREMA))
		o.caja(Vector3(0.5, 1.1, 0.02), Vector3(x + (0.33 if x < 1.0 else -0.33), 4.95, 2.485), _c(ROSA))
		# Un aire en cada cuarto
		o.blanda(Vector3(0.9, 0.5, 0.4), Vector3(x + 0.1, 3.95, 2.6), _c(Color("#eceff1")))
		o.cilindro(0.18, 0.18, 0.03, Vector3(x - 0.05, 3.95, 2.81), _c(Color("#8c969c")), Vector3(PI / 2, 0, 0), 14)
	_cartel(o, Vector2(4.6, 0.95), Vector3(0, 3.35, 4.1), ROSA, CREMA)
	Rotulos.poner(r, "COMMON HOUSE", Vector3(0, 3.35, 4.19), 0.0, 160.0, 0.01)
	o.cerrar()
	# Adentro: la tele gigante, sofás en ronda y las cajas del delivery
	o.blanda(Vector3(3.8, 2.1, 0.14), Vector3(0, 1.8, -3.72), _c(NEGRO))
	o.caja(Vector3(3.6, 1.9, 0.02), Vector3(0, 1.8, -3.64), Obra.brillo(Color("#7c1f34"), 0.8))
	_texto(aldea, r, "REVOLUTION\nSEASON 9", Vector3(0, 2.1, -3.62), 72, CREMA, 0, DENTRO).shaded = false
	_texto(aldea, r, "Are you still watching?", Vector3(0, 1.3, -3.62), 38, AMARILLO, 0, DENTRO).shaded = false
	for l in [-1.0, 1.0]:
		o.blanda(Vector3(0.5, 1.5, 0.45), Vector3(l * 2.4, 0.8, -3.5), _c(NEGRO))
		for y in [0.5, 1.1]:
			o.cilindro(0.17, 0.17, 0.03, Vector3(l * 2.4, y, -3.26), _c(Color("#6d7280")), Vector3(PI / 2, 0, 0), 14)
	for i in 6:
		o.cilindro(1.9 - i * 0.3, 1.9 - i * 0.3, 0.02, Vector3(0, 0.08 + i * 0.006, -0.9), _c(ARCOIRIS[i], 0.95), Vector3.ZERO, 26)
	o.blanda(Vector3(1.0, 0.3, 0.25), Vector3(-4.65, 2.6, -1.0), _c(Color("#eceff1")), Vector3(0, PI / 2, 0))
	_cartel(o, Vector2(2.3, 1.2), Vector3(-4.76, 1.7, 1.6), CREMA, ROSA)
	for i in 5:
		o.blanda(Vector3(0.42, 0.07, 0.42), Vector3(2.9, 0.12 + i * 0.075, 1.9), _c([Color("#c79a5e"), Color("#e8dcc4")][i % 2]), Vector3(0, i * 0.3, 0))
	o.cerrar(DENTRO, false)
	var aviso := Atrezo.raiz(r, Vector3(-4.64, 1.7, 1.6), PI / 2)
	o = Obra.new(aviso)
	o.blanda(Vector3(2.4, 1.3, 0.05), Vector3.ZERO, _c(ROSA))
	o.blanda(Vector3(2.25, 1.15, 0.05), Vector3(0, 0, 0.02), _c(CREMA))
	o.cerrar(DENTRO, false)
	_texto(aldea, aviso, "EVERYTHING BELONGS\nTO EVERYONE\nexcept my charger\nand my yoghurt", Vector3(0, 0, 0.06), 34, Color("#a8305c"), 0, DENTRO)
	_mueble(r, "sofa_verde", Vector3(0, 0.05, 0.9), 180)
	_mueble(r, "sillon_rojo", Vector3(-2.4, 0.05, -0.8), 90)
	_mueble(r, "sillon_verde", Vector3(2.4, 0.05, -0.8), -90)
	_mueble(r, "mesa_ratona", Vector3(0, 0.1, -0.8))
	_mueble(r, "heladera", Vector3(4.2, 0.05, -3.2))
	_mueble(r, "guitarra", Vector3(-4.3, 0.05, -3.3), 0, false)
	_mueble(r, "planta_cactus", Vector3(4.3, 0.05, 3.2))
	_luz(r, Vector3(0, 2.7, 0.3))


static func _tienda(aldea: Node3D, r: Node3D) -> void:
	var o := Obra.new(r)
	var blanco := Color("#f4f5f6")
	_casco(o, 12.0, 8.0, 3.8, blanco, Color.WHITE, [0.0, 2.2, 2.9], [[-3.5, 4.2, 3.0, 0.12], [3.5, 4.2, 3.0, 0.12]], Color("#dfe3e6"))
	_limpio(aldea, r, "yoStore", Vector3(0, 3.43, 4.02), 120, Color("#3a3f47"), 0, 160)
	o.cerrar()
	for x in [-3.3, 0.0, 3.3]:
		o.blanda(Vector3(2.2, 0.1, 1.1), Vector3(x, 0.9, -0.4 if x != 0.0 else -1.6), _c(MADERA, 0.5))
		for l in [-1.0, 1.0]:
			o.blanda(Vector3(0.1, 0.85, 1.0), Vector3(x + l * 0.95, 0.45, -0.4 if x != 0.0 else -1.6), _c(MADERA, 0.5))
		o.choque(Vector3(2.2, 0.95, 1.1), Vector3(x, 0.47, -0.4 if x != 0.0 else -1.6))
		for i in 5:
			var p := Vector3(x - 0.8 + i * 0.4, 1.03, -0.4 if x != 0.0 else -1.6)
			o.caja(Vector3(0.16, 0.012, 0.3), p + Vector3(0, 0, 0.02), _c(ARCOIRIS[i]), Vector3(0.6, 0, 0))
			o.caja(Vector3(0.14, 0.012, 0.27), p + Vector3(0, 0.01, 0.026), Obra.brillo(Color("#d6efff"), 0.6), Vector3(0.6, 0, 0))
	_limpio(aldea, r, "yoPhone 27", Vector3(-3.4, 2.9, -3.78), 90, Color("#3a3f47"), 0, DENTRO)
	_limpio(aldea, r, "Same as the 26. But yours.", Vector3(-3.4, 2.4, -3.78), 46, Color("#7a818a"), 0, DENTRO)
	_limpio(aldea, r, "36 anti-system instalments\n(with interest)", Vector3(3.4, 2.6, -3.78), 52, Color("#d0447c"), 0, DENTRO)
	for x in [-4.0, 0.0, 4.0]:
		o.caja(Vector3(2.4, 0.04, 0.3), Vector3(x, 3.7, -0.4), Obra.brillo(Color.WHITE, 1.4))
	o.cerrar(DENTRO, false)
	for i in 3:  # la fila de los que están contra el consumo
		_mueble(r, "poste_cola", Vector3(-1.9, 0.05, 5.0 + i * 1.4), 90)
		_mueble(r, "poste_cola", Vector3(1.9, 0.05, 5.0 + i * 1.4), 90)
	_mueble(r, "planta_ficus", Vector3(-5.3, 0.05, -3.3))
	_mueble(r, "planta_ficus", Vector3(5.3, 0.05, -3.3))
	# yoPhone gigante que gira en el techo (el Tween da la vuelta solo)
	var gira := Atrezo.raiz(r, Vector3(0, 5.6, 2.2))
	o = Obra.new(gira)
	o.cilindro(0.1, 0.1, 0.6, Vector3(0, -1.6, 0), _c(Color("#8c969c"), 0.4))
	o.blanda(Vector3(1.5, 2.8, 0.2), Vector3.ZERO, _c(Color("#d6497f"), 0.4))
	o.caja(Vector3(1.34, 2.6, 0.02), Vector3(0, 0, 0.1), Obra.brillo(Color("#2b3f8c"), 0.8))
	for i in 3:
		o.cilindro(0.13, 0.13, 0.05, Vector3(-0.45, 1.05 - i * 0.32, -0.12), _c(NEGRO, 0.2), Vector3(PI / 2, 0, 0))
	o.cerrar()
	_limpio(aldea, gira, "● LIVE\nin line\nsince\nTuesday", Vector3(0, 0, 0.12), 62, Color.WHITE, 0, 120)
	var t := gira.create_tween().set_loops()
	t.tween_property(gira, "rotation:y", TAU, 14.0).from(0.0)
	_luz(r, Vector3(0, 3.2, 0), Color("#f2f6ff"), 1.8, 9.0)


static func _taller(aldea: Node3D, r: Node3D) -> void:
	var o := Obra.new(r)
	_casco(o, 10.0, 8.0, 3.5, AGUA, AMARILLO, [0.0, 5.4, 2.9], [], Color("#b9b2a4"))
	for l in [-1.0, 1.0]:
		o.caja(Vector3(0.16, 2.9, 0.3), Vector3(l * 2.75, 1.45, 3.95), _c(NEGRO))
	o.caja(Vector3(5.7, 0.18, 0.3), Vector3(0, 2.95, 3.95), _c(NEGRO))
	_cartel(o, Vector2(6.4, 1.05), Vector3(0, 4.55, 3.9), Color("#e4573c"), CREMA)
	Rotulos.poner(r, "TALLER", Vector3(0, 4.55, 3.99), 0.0, 160.0, 0.01)
	o.cerrar()
	# Tachos y manchas de pintura
	for i in 9:
		var p := Vector3(-3.8 + (i % 3) * 0.45, 0.07, -2.9 + (i / 3) * 0.5)
		o.cilindro(0.17, 0.15, 0.32, p + Vector3(0, 0.16, 0), _c(Color("#d8dce0"), 0.4))
		o.cilindro(0.15, 0.15, 0.02, p + Vector3(0, 0.33, 0), _c(ARCOIRIS[i % 6], 0.4))
	for i in 14:
		o.cilindro(0.12 + 0.05 * (i % 4), 0.12 + 0.05 * (i % 4), 0.01, Vector3(sin(i * 2.3) * 2.6, 0.076, 1.0 + cos(i * 1.7) * 2.3), _c(ARCOIRIS[i % 6], 0.4), Vector3.ZERO, 10)
	# La impresora industrial artesanal
	o.blanda(Vector3(1.7, 1.2, 1.1), Vector3(3.6, 0.66, -2.8), _c(Color("#8b95a0"), 0.5))
	o.blanda(Vector3(1.5, 0.4, 0.8), Vector3(3.6, 1.45, -2.8), _c(NEGRO, 0.5))
	o.cilindro(0.16, 0.16, 1.5, Vector3(3.6, 1.0, -2.2), _c(ROSA), Vector3(0, 0, PI / 2))
	o.caja(Vector3(1.2, 0.02, 0.9), Vector3(3.6, 0.85, -1.85), _c(Color.WHITE), Vector3(0.4, 0, 0))
	o.choque(Vector3(1.7, 1.6, 1.2), Vector3(3.6, 0.8, -2.8))
	_texto(aldea, r, "HANDMADE (industrially)", Vector3(3.6, 1.45, -2.38), 24, CREMA, 0, DENTRO)
	# Pancartas ya listas, contra la pared
	var hechas := DATOS.PANCARTAS
	for i in hechas.size():
		var x := -3.6 + (i % 3) * 2.5
		var y := 2.75 - (i / 3) * 0.95
		if i / 3 == 1 and i % 3 == 2:
			x = 1.2
		_cartel(o, Vector2(2.1, 0.68), Vector3(x, y, -3.76), [ROSA, AGUA, Color.WHITE][i % 3], NEGRO)
		if Rotulos.hay("TALLER " + hechas[i]):
			Rotulos.poner(r, "TALLER " + hechas[i], Vector3(x, y, -3.67), 0.0, DENTRO, 0.005)
		else:
			_texto(aldea, r, hechas[i], Vector3(x, y, -3.66), 27, NOCHE, 0, DENTRO)
	o.cerrar(DENTRO, false)
	_mueble(r, "mesa_plegable", Vector3(0, 0.05, -1.0))
	_mueble(r, "escalera_mano", Vector3(-4.4, 0.05, 0.6), 90, false)
	_mueble(r, "caja_carton", Vector3(4.2, 0.05, 1.4), 20)
	_mueble(r, "pila_cajas", Vector3(4.1, 0.05, 2.6))
	_mueble(r, "balde", Vector3(1.5, 0.05, 0.4), 0, false)
	var muro := Atrezo.raiz(r, Vector3(4.76, 2.1, 0.2), -PI / 2)
	o = Obra.new(muro)
	o.blanda(Vector3(1.7, 1.5, 0.05), Vector3.ZERO, _c(Color.WHITE))
	o.cerrar(DENTRO, false)
	_texto(aldea, muro, "OUTRAGE CALENDAR\nMON  brunch prices\nTUE  no signal\nWED  day off\nTHU  Monday\nFRI  to be decided", Vector3(0, 0, 0.05), 28, Color("#a8305c"), 0, DENTRO)
	_luz(r, Vector3(0, 2.9, 0.5))


static func _nodo(aldea: Node3D, r: Node3D) -> void:
	var o := Obra.new(r)
	_casco(o, 9.0, 8.0, 3.3, NOCHE, Color("#39457c"), [-1.6, 1.4, 2.5], [[1.9, 3.0, 2.4, 0.9]], Color("#5a6076"))
	for l in [-1.0, 1.0]:
		o.blanda(Vector3(0.14, 2.6, 0.22), Vector3(-1.6 + l * 0.78, 1.3, 4.0), _c(Color.WHITE))
	o.blanda(Vector3(1.75, 0.16, 0.22), Vector3(-1.6, 2.6, 4.0), _c(Color.WHITE))
	o.blanda(Vector3(3.3, 0.12, 0.2), Vector3(1.9, 0.85, 4.0), _c(AGUA))
	o.blanda(Vector3(3.3, 0.12, 0.2), Vector3(1.9, 2.45, 4.0), _c(AGUA))
	_cartel(o, Vector2(4.6, 1.1), Vector3(0, 4.15, 3.9), AGUA, CREMA)
	Rotulos.poner(r, "NODO", Vector3(0, 4.15, 3.99), 0.0, 160.0, 0.01)
	# Techo: paneles solares y la antena
	for i in 3:
		o.caja(Vector3(2.0, 0.06, 1.5), Vector3(-2.9 + i * 2.2, 3.85, -1.6), _c(Color("#1d3a78"), 0.25), Vector3(0.45, 0, 0))
		for k in 3:
			o.caja(Vector3(0.03, 0.065, 1.5), Vector3(-3.4 + i * 2.2 + k * 0.5, 3.852, -1.6), _c(Color("#a9c3e8")), Vector3(0.45, 0, 0))
		o.cilindro(0.04, 0.04, 0.8, Vector3(-2.9 + i * 2.2, 3.6, -2.1), _c(Color("#8c969c")), Vector3.ZERO, 6)
	for l in [Vector3(-0.35, 0, -0.35), Vector3(0.35, 0, -0.35), Vector3(0, 0, 0.4)]:
		o.barra(Vector3(3.3, 3.4, 1.2) + l, Vector3(3.3, 7.8, 1.2) + l * 0.15, 0.035, _c(Color("#d84a3c")))
	for k in 5:
		o.cilindro(0.36 - k * 0.06, 0.36 - k * 0.06, 0.03, Vector3(3.3, 4.2 + k * 0.8, 1.2), _c(Color.WHITE), Vector3.ZERO, 3)
	o.cilindro(0.5, 0.12, 0.2, Vector3(3.3, 6.4, 1.55), _c(Color("#eceff1")), Vector3(PI / 2.6, 0, 0), 18)
	o.bola(0.12, Vector3(3.3, 7.9, 1.2), Obra.brillo(Color("#ff4a4a"), 2.5))
	o.cerrar()
	# Servidores con lucecitas y cables
	for i in 4:
		var x := -3.8 + i * 0.85
		o.blanda(Vector3(0.75, 2.1, 0.7), Vector3(x, 1.1, -3.35), _c(NEGRO, 0.5))
		for k in 9:
			o.caja(Vector3(0.6, 0.015, 0.02), Vector3(x, 0.4 + k * 0.2, -2.995), _c(Color("#4b5164")))
			o.bola(0.02, Vector3(x - 0.22 + 0.1 * ((k * 3 + i) % 5), 0.5 + k * 0.17, -2.99), Obra.brillo([Color("#5dff9a"), Color("#59b8ff"), Color("#ffd24a")][(k + i) % 3], 2.5), Vector3.ONE, 5)
		o.barra(Vector3(x, 2.1, -3.1), Vector3(x + 0.6, 3.1, -3.3), 0.025, _c(ARCOIRIS[i]))
		o.barra(Vector3(x + 0.6, 3.1, -3.3), Vector3(3.8, 3.05 - i * 0.05, -3.6), 0.025, _c(ARCOIRIS[i]))
	o.choque(Vector3(3.5, 2.2, 0.8), Vector3(-2.5, 1.1, -3.35))
	_cartel(o, Vector2(1.5, 0.42), Vector3(-2.5, 2.55, -3.05), Color("#d8382e"), CREMA)
	_texto(aldea, r, "DO NOT TOUCH THE ROUTER", Vector3(-2.5, 2.55, -2.95), 25, Color.WHITE, 0, DENTRO)
	# Los monitores con el mapa de megas
	for i in 2:
		var c := [Color("#1f6d62"), Color("#7a2230")][i] as Color
		o.blanda(Vector3(1.35, 0.85, 0.08), Vector3(1.6 + i * 1.5, 1.95, -3.72), _c(NEGRO))
		o.caja(Vector3(1.25, 0.75, 0.02), Vector3(1.6 + i * 1.5, 1.95, -3.67), Obra.brillo(c, 0.9))
	_texto(aldea, r, "FIBRE\n1000 MB", Vector3(1.6, 1.95, -3.65), 42, Color.WHITE, 0, DENTRO).shaded = false
	_texto(aldea, r, "SOVIET ZONE\n0 MB", Vector3(3.1, 1.95, -3.65), 42, Color.WHITE, 0, DENTRO).shaded = false
	# Máquina de matcha 24 h
	o.blanda(Vector3(0.9, 1.9, 0.7), Vector3(4.0, 1.0, 0.4), _c(Color("#8fc16a")), Vector3(0, -PI / 2, 0))
	o.choque(Vector3(0.7, 1.9, 0.9), Vector3(4.0, 1.0, 0.4))
	o.caja(Vector3(0.02, 0.6, 0.6), Vector3(3.64, 1.4, 0.4), Obra.brillo(Color("#e9ffd6"), 0.6))
	o.blanda(Vector3(0.3, 0.3, 1.0), Vector3(-4.2, 2.7, 0.4), _c(Color("#eceff1")))
	o.cerrar(DENTRO, false)
	_texto(aldea, r, "MATCHA\n24 H", Vector3(3.62, 1.4, 0.4), 40, Color("#3c6b2a"), -90, DENTRO)
	var muro := Atrezo.raiz(r, Vector3(-4.26, 1.8, 1.4), PI / 2)
	o = Obra.new(muro)
	o.blanda(Vector3(1.9, 0.8, 0.05), Vector3.ZERO, _c(CREMA))
	o.cerrar(DENTRO, false)
	_texto(aldea, muro, "DAYS WITHOUT WI-FI: 0\nlet's keep it that way", Vector3(0, 0, 0.05), 34, Color("#a02c22"), 0, DENTRO)
	_mueble(r, "escritorio_oficina", Vector3(2.2, 0.05, -2.9))
	_mueble(r, "silla_oficina", Vector3(2.2, 0.05, -1.9), 180)
	_mueble(r, "sillon_verde", Vector3(-3.4, 0.05, 0.4), 90)
	_mueble(r, "planta_cactus", Vector3(3.9, 0.05, 2.9))
	_luz(r, Vector3(0, 2.8, 0.2), Color("#a9d8ff"), 1.4)


# ---------------------------------------------------------------- vehículos pintados, pancartas y el gato

## Uno de los vehículos del juego, nuevo y pintado, con sus adornos. De adorno: choca, pero no se maneja (AL-10).
static func _vehiculo(aldea: Node3D, r: Node3D, p: Dictionary, semilla: int) -> void:
	var v := vestir(aldea, r, p["cual"], semilla)
	var t: Vector3 = v.caja.size
	Atrezo.choque_caja(r, Vector3(maxf(t.x, 0.5), t.y * 0.9, t.z), v.caja.get_center() * Vector3(1, 0.9, 1))
	aldea._estorba(p["pos"], maxf(t.x, t.z) / 2.0 + 0.3)


static func _pintar(v: Node3D, segundo: Color) -> void:
	for mi in v.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count() if mi.mesh else 0:
			var m = mi.get_active_material(s)
			if m is ShaderMaterial and m.get_shader_parameter("color_segundo") != null:
				m.set_shader_parameter("color_segundo", segundo)


## El vehículo con su pintura y sus adornos, como hijo de "r" (mira hacia −Z).
static func vestir(aldea: Node3D, r: Node3D, cual: String, semilla: int) -> ModeloVehiculo:
	var d: Dictionary = DATOS.VEHICULOS[cual]
	var v := ModeloVehiculo.new()
	r.add_child(v)
	v.armar(d["modelo"], semilla, d["color"])
	_pintar(v, d["color2"])
	v.desgaste(0.0, 0.06)
	var o := Obra.new(r)
	var alto := v.caja.end.y
	var x := v.caja.size.x / 2.0
	match cual:
		"marchomovil":
			for l in [-1.0, 1.0]:
				o.caja(Vector3(0.02, 0.28, 3.0), Vector3(l * (x - 0.13), 0.75, 0.9), _c(Color.WHITE))
				o.blanda(Vector3(0.03, 0.95, 2.4), Vector3(l * (x - 0.13), 1.65, 0.95), _c(Color("#e85a92")))
				_texto(aldea, r, "THE MARCHMOBILE\nToilet, air con\nand sockets", Vector3(l * (x - 0.1), 1.65, 0.95), 46, Color.WHITE, l * 90.0, 70)
			for i in 4:  # parlantes
				var p := Vector3(-0.6 + (i % 2) * 1.2, alto + 0.3, 0.1 + (i / 2) * 1.0)
				o.blanda(Vector3(0.8, 0.65, 0.6), p, _c(NEGRO))
				o.cilindro(0.22, 0.22, 0.04, p - Vector3(0, 0, 0.3), _c(Color("#6d7280")), Vector3(PI / 2, 0, 0), 14)
			o.cilindro(0.03, 0.03, 1.7, Vector3(0.8, alto + 0.8, 2.2), _c(CREMA), Vector3.ZERO, 6)
			o.bandera(1.2, 0.8, Vector3(0.8, alto + 1.25, 2.8), ARCOIRIS, PI / 2)
		"electrico":
			for l in [-1.0, 1.0]:
				_texto(aldea, r, "0 EMISSIONS*", Vector3(l * (x - 0.03), 0.78, 0.2), 34, Color.WHITE, l * 90.0, 50)
			_texto(aldea, r, "NO GAS", Vector3(0, 0.62, v.caja.end.z + 0.01), 30, NOCHE, 0, 40)
		"hibrida":
			o.caja(Vector3(1.2, 0.05, 1.3), Vector3(0, alto + 0.05, 0.6), _c(Color("#1d3a78"), 0.25))
			o.cilindro(0.012, 0.02, 0.9, Vector3(0.7, alto + 0.4, 1.6), _c(NEGRO), Vector3.ZERO, 6)
			for l in [-1.0, 1.0]:
				_texto(aldea, r, "HYBRID\nto drive to the corner", Vector3(l * (x - 0.06), 0.88, 0.2), 30, Color.WHITE, l * 90.0, 50)
			_texto(aldea, r, "GAS2?", Vector3(0, 0.75, v.caja.end.z + 0.01), 30, NOCHE, 0, 40)
		"bici":
			o.cilindro(0.02, 0.02, 1.5, Vector3(0, 1.55, -0.75), _c(MADERA), Vector3.ZERO, 6)
			for i in 8:  # sombrilla de gajos
				var a := i * TAU / 8.0
				o.caja(Vector3(0.62, 0.03, 0.85), Vector3(sin(a) * 0.4, 2.25, -0.75 + cos(a) * 0.4), _c(ROSA if i % 2 == 0 else Color.WHITE), Vector3(0.35, a, 0))
		"monopatin":
			o.blanda(Vector3(0.1, 0.19, 0.02), Vector3(0, alto + 0.08, v.caja.position.z + 0.2), _c(Color("#e85a92")))
		"segway":
			_texto(aldea, r, "MALL PATROL", Vector3(0, 0.75, v.caja.position.z - 0.02), 14, AMARILLO, 180, 25)
			for i in 4:  # la biblioteca ambulante
				o.blanda(Vector3(0.26, 0.06, 0.2), Vector3(0.02 * (i % 2), v.caja.position.y + 0.25 + i * 0.065, 0.42), _c([Color("#b3362c"), Color("#3f6db0"), Color("#d9a43a"), Color("#5c8a4e")][i]), Vector3(0, i * 0.25, 0))
	o.cerrar()
	return v


static func _pancarta(aldea: Node3D, r: Node3D, texto: String, color: Color) -> void:
	var o := Obra.new(r)
	o.cilindro(0.03, 0.03, 2.0, Vector3(0, 1.0, 0), _c(MADERA), Vector3.ZERO, 6)
	_cartel(o, Vector2(1.9, 0.9), Vector3(0, 2.0, 0.04), color, CREMA)
	o.cerrar()
	if Rotulos.hay(texto):
		Rotulos.poner(r, texto, Vector3(0, 2.0, 0.13), 0.0, 90.0, 0.01)
	else:
		_texto(aldea, r, texto, Vector3(0, 2.0, 0.14), 38, Color.WHITE, 0, 60)


## Che Miau, Comandante de la siesta. Duerme en su almohadón y no se le puede hablar.
static func _gato(r: Node3D) -> void:
	var o := Obra.new(r)
	o.cilindro(0.34, 0.38, 0.14, Vector3(0, 0.07, 0), _c(Color("#b3362c")), Vector3.ZERO, 18)
	o.cerrar(60.0)
	var g := ModeloAnimal.new()
	r.add_child(g)
	g.position.y = 0.14
	g.preparar("gato", DATOS.PELAJE_GATO)
	g.poner("dormir")
	var cabeza := BoneAttachment3D.new()
	g.esqueleto.add_child(cabeza)
	cabeza.bone_name = "cabeza"
	var i := g.esqueleto.find_bone("cabeza")
	# (en la postura de reposo la cabeza mira al frente: se cuelga la boina derecha respecto de eso)
	var reposo := g.esqueleto.get_bone_global_rest(i).affine_inverse()
	var boina := Node3D.new()
	cabeza.add_child(boina)
	boina.transform = reposo * Transform3D(Basis.IDENTITY, DATOS.BOINA_GATO)
	var b := Obra.new(boina)
	b.bola(0.045, Vector3.ZERO, _c(Color("#c8322b")), Vector3(1.0, 0.45, 1.0), 12)
	b.cilindro(0.004, 0.004, 0.02, Vector3(0, 0.024, 0), _c(Color("#c8322b")), Vector3.ZERO, 6)
	b.cerrar(40.0, false)

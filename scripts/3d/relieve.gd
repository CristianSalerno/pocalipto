extends RefCounted
## RELIEVE DEL CAMPO: dice qué altura tiene el suelo en cada punto (lomas, bajadas, taludes,
## cunetas) y de qué está hecho (pasto, tierra, barro, grava, arena, roca).
## Sale siempre igual para el mismo número de mapa. Lo usa mundo_grande.gd para crear el suelo
## de cada parcela, y el autoload MundoVivo para que todo vaya pegado al suelo.
##
## Dónde es llano (altura 0): el barrio, la fábrica y los demás lugares reservados, y los lagos.
## Las carreteras suben y bajan con suavidad, y el suelo de al lado se acomoda a ellas.
## La altura nunca baja de -0,5 m (el juego usa "y < -1" para saber si estás en el búnker).

const PASO := 2.0  # metros entre vértices del suelo
const ALTO_LOMAS := 10.0  # metros de la loma más alta
const Suelo = preload("res://shaders/suelo.gdshader")

var cerros: Array = []  # cerros altos puestos a mano (modulos/legendarios.gd); fijos antes de empezar
var mg: Node  # mundo_grande.gd
var n_lado := 32  # cuadros por lado de una parcela (TAM / PASO)
var material: ShaderMaterial
var _lomas := FastNoiseLite.new()
var _medio := FastNoiseLite.new()
var _fino := FastNoiseLite.new()
var _talud := FastNoiseLite.new()
var _sendero := FastNoiseLite.new()
var _manchas := FastNoiseLite.new()
var _sueltas := {}  # Vector2i (vértice) -> altura, donde todavía no hay rejilla (lo lejano)
var _firma_sueltas := []  # con qué terreno se calcularon
var _rejillas := {}  # Vector2i (parcela) -> PackedFloat32Array con las alturas (con un borde de 1)
var _candado := Mutex.new()  # las parcelas se calculan en hilos aparte (R-03): _rejillas se toca con el candado
var _zona_camino := Rect2()  # por dónde pasa el sendero de la bici (para no buscarlo en todo el mapa)
## Lo que necesitan el pasto 3D y las plantas de cada parcela (lote 2), sacado al hacer su malla:
##   imagen: Image de 32 × 32 (un píxel cada PASO metros, flotantes): rojo = altura del suelo,
##           verde = cuánto pasto (0 a 1), azul = lo seco que está (0 verde, 1 pajizo), alfa = lo alto.
##   mezcla: PackedFloat32Array con la mezcla de materiales de cada vértice (7 valores, ver mezcla()).
var datos := {}  # Vector2i -> {"imagen": Image, "mezcla": PackedFloat32Array, "pendiente": PackedFloat32Array}


func configurar(p_mg: Node, semilla: int) -> void:
	mg = p_mg
	n_lado = roundi(mg.TAM / PASO)
	_lomas.seed = semilla + 101
	_lomas.frequency = 0.0036
	_lomas.fractal_octaves = 3
	_medio.seed = semilla + 102
	_medio.frequency = 0.017
	_medio.fractal_octaves = 2
	_fino.seed = semilla + 103
	_fino.frequency = 0.085
	_fino.fractal_type = FastNoiseLite.FRACTAL_NONE
	_talud.seed = semilla + 104
	_talud.frequency = 0.0055
	_talud.fractal_octaves = 2
	_sendero.seed = semilla + 105
	_sendero.frequency = 0.0042
	_sendero.fractal_octaves = 2
	_manchas.seed = semilla + 106
	_manchas.frequency = 0.011
	_manchas.fractal_octaves = 3
	_crear_material()


func _crear_material() -> void:
	material = ShaderMaterial.new()
	material.shader = Suelo
	material.set_shader_parameter("capas_color", load("res://assets/mundo/suelo/suelo_color.jpg"))
	material.set_shader_parameter("capas_relieve", load("res://assets/mundo/suelo/suelo_relieve.jpg"))
	material.set_shader_parameter("ruido", textura_ruido())
	material.set_shader_parameter("mojado", 0.0)
	# Cuántas veces se repite cada textura por metro (pasto, pasto seco, tierra, bosque, arena, secarral, grava, roca)
	material.set_shader_parameter("escalas", PackedFloat32Array([0.42, 0.36, 0.4, 0.38, 0.45, 0.3, 0.36, 0.22]))


## Ruido que se repite sin costura: rompe los bordes entre capas y da manchas grandes de color.
static func textura_ruido() -> NoiseTexture2D:
	var r := FastNoiseLite.new()
	r.seed = 7
	r.frequency = 0.012
	r.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = r
	return t


func olvidar(c: Vector2i) -> void:
	_candado.lock()
	_rejillas.erase(c)
	_candado.unlock()
	datos.erase(c)


func olvidar_todo() -> void:
	_candado.lock()
	_rejillas.clear()
	_sueltas.clear()
	_candado.unlock()
	datos.clear()
	_zona_camino = Rect2()


# ---------------------------------------------------------------- altura

var montes: RedCaminos = null  # las montañas (CA-01): se apunta antes que mg.red, para poder trazar los caminos

## Altura exacta del relieve en un punto (lenta: varias capas de ruido). Para pisar, usa pisable().
func altura(x: float, z: float) -> float:
	if not MundoVivo.on("relieve"):
		return 0.0
	if mg.red:  # montañas y red de caminos nueva (CA-01)
		return mg.red.asentar(x, z, natural(x, z))
	var h := _altura_tierra(x, z)
	if mg.costa:
		h = mg.costa.altura(x, z, h)
	for c in mg.cerros:
		h += c.altura(x, z)
	return h


## La altura del terreno como si no hubiera caminos: lomas más altas, montañas, orillas y mar.
func natural(x: float, z: float) -> float:
	if not MundoVivo.on("relieve"):
		return 0.0
	var k := _cuanto_relieve(x, z)
	var o := _orilla_lago(x, z)
	var h := 0.0
	if k > 0.0:
		h = _campo(x, z) * k * 1.4 + montes.montana(x, z) * k
	h = _con_cerros(h, x, z)
	if o < 0.2:
		h = h * (1.0 - _borde_lago(o)) + _perfil_orilla(o)
	return mg.costa.altura(x, z, h) if mg.costa else h


func _altura_tierra(x: float, z: float) -> float:
	var k := _cuanto_relieve(x, z)
	var o := _orilla_lago(x, z)
	if o < 0.2:
		return altura_campo(x, z, k) * (1.0 - _borde_lago(o)) + _perfil_orilla(o)
	return altura_campo(x, z, k)


# ---------------------------------------------------------------- orillas (lote 5)

## Hasta qué valor del ruido de biomas (el agua empieza en -0,42) baja el campo hacia una laguna.
## Con -0,2 una loma de 15 m caía en 12 m: paredes de tierra en la orilla.
const LAGO_LOMAS := -0.08
const AGUA_Y := 0.03  # altura del agua de los lagos (la de _crear_agua)

## Qué tan lejos del borde del lago (en "ruido", no en metros): < 0 dentro del agua, 0 en la orilla.
## Lejos de los lagos devuelve 1.
func orilla(x: float, z: float) -> float:
	var o := _orilla_lago(x, z)
	return minf(o, mg.costa.orilla(x, z)) if mg.costa else o


func _orilla_lago(x: float, z: float) -> float:
	if not MundoVivo.on("orillas"):
		return 1.0
	var lejos := Vector2(x - mg.centro.x, z - mg.centro.z).length()
	if lejos < 110.0:
		return 1.0
	var b: float = mg._ruido_bioma.get_noise_2d(x, z)
	if mg.costa and b < -0.2:  # (más arriba ya es tierra firme y da igual: esta cuenta es cara)
		b += mg.costa.secar(x, z)
	return clampf(b + 0.42 + smoothstep(125.0, 110.0, lejos), -1.0, 1.0)


## Cuánto manda la orilla sobre el relieve normal (1 junto al agua, 0 a partir de 0,2).
func _borde_lago(o: float) -> float:
	return 1.0 - smoothstep(0.02, 0.2, o)


## La orilla: el fondo baja despacio (se puede entrar caminando) hasta LAGO_HONDO (3,5 m) en el
## centro, como el agua de scripts/3d/agua.gd; en el borde el suelo sube un poco (un lomito de
## 20 cm) para que los bordes cuadrados del agua queden escondidos debajo.
func _perfil_orilla(o: float) -> float:
	var agua: float = AGUA_Y - mg.SUELO_Y
	if o < 0.0:
		return agua - mg.LAGO_HONDO * smoothstep(0.0, -mg.LAGO_ORILLA, o)
	return (agua + 0.2 * smoothstep(0.0, 0.012, o)) * _borde_lago(o)


## El campo con los cerros de los legendarios encima: {c, radio, alto, base}. Van después de los llanos (k): si alguien
## reserva un pedacito cerca más tarde (las huellas de una aldea), el cerro no se aplana y lo de arriba no queda en el aire.
func altura_campo(x: float, z: float, k: float) -> float:
	return _con_cerros(_campo_llano(x, z, k), x, z)


func _con_cerros(h: float, x: float, z: float) -> float:
	for c in cerros:
		var d: float = c["c"].distance_to(Vector2(x, z))
		if d < c["radio"]:
			var m: float = 1.0 - smoothstep(10.0, c["radio"], d)
			h = lerpf(h, c["base"], m) + c["alto"] * m
	return h


## ¿Cae en la ladera de un cerro de legendario?
func en_cerro(x: float, z: float, margen := 0.0) -> bool:
	return cerros.any(func(c: Dictionary) -> bool: return c["c"].distance_to(Vector2(x, z)) < c["radio"] + margen)


func _campo_llano(x: float, z: float, k: float) -> float:
	if k <= 0.0:
		return 0.0
	var h := _campo(x, z)
	# Carreteras: el suelo se acomoda a la altura de la carretera y deja una cuneta al lado
	var medio: float = mg.ANCHO_CARRETERA * 0.5
	var peso := 0.0
	var suma := 0.0
	var suma_h := 0.0
	var cuneta := 0.0
	var encima := false
	for cz in mg.carreteras_x:
		var d := absf(z - cz)
		if d < medio + 10.0:
			var w := 1.0 - smoothstep(medio + 1.2, medio + 10.0, d)
			suma += w
			suma_h += w * _lomas_en(x, cz) * 0.55
			peso = maxf(peso, w)
			cuneta = maxf(cuneta, _bulto(d - (medio + 2.6)))
			encima = encima or d < medio + 1.0
	for cx in mg.carreteras_z:
		var d := absf(x - cx)
		if d < medio + 10.0:
			var w := 1.0 - smoothstep(medio + 1.2, medio + 10.0, d)
			suma += w
			suma_h += w * _lomas_en(cx, z) * 0.55
			peso = maxf(peso, w)
			cuneta = maxf(cuneta, _bulto(d - (medio + 2.6)))
			encima = encima or d < medio + 1.0
	if peso > 0.0:
		h = lerpf(h, suma_h / suma, peso)
		if not encima:
			h -= cuneta * 0.32
	return h * k


func _bulto(t: float) -> float:
	var v := 1.0 - (t / 1.4) * (t / 1.4)
	return v * v if v > 0.0 else 0.0


func _lomas_en(x: float, z: float) -> float:
	var v := clampf((_lomas.get_noise_2d(x, z) + 0.5) / 1.0, 0.0, 1.0)
	return pow(v, 1.7) * ALTO_LOMAS


## El campo sin carreteras: lomas grandes + ondulación + micro-relieve + taludes (escalones de tierra).
func _campo(x: float, z: float) -> float:
	var h := _lomas_en(x, z)
	h += (_medio.get_noise_2d(x, z) * 0.5 + 0.5) * 0.9
	h += _fino.get_noise_2d(x, z) * 0.06
	var t := _talud.get_noise_2d(x, z)
	# (franjas anchas: con 0.05 de ruido alguno salía casi vertical)
	h += smoothstep(0.13, 0.22, t) * 2.3 + smoothstep(0.34, 0.43, t) * 2.0
	return h


## De 0 (llano: barrio, lugares, lagos) a 1 (relieve completo).
func _cuanto_relieve(x: float, z: float) -> float:
	var k := smoothstep(0.0, 85.0, _distancia(mg.barrio.grow(4.0), x, z))
	if k <= 0.0:
		return 0.0
	for r in mg.zonas_cerca.de(mg.reservas, x, z):
		var d := _distancia(r.grow(5.0), x, z)
		if d < 45.0:
			k *= smoothstep(0.0, 45.0, d)
			if k <= 0.0:
				return 0.0
	# Lagos: el agua está a la altura 0, así que alrededor el suelo baja hasta ahí
	var lejos := Vector2(x - mg.centro.x, z - mg.centro.z).length()
	if lejos > 95.0:
		var b: float = mg._ruido_bioma.get_noise_2d(x, z)
		if mg.costa and b < LAGO_LOMAS:
			b += mg.costa.secar(x, z)
		k *= lerpf(1.0, smoothstep(-0.42, LAGO_LOMAS, b), smoothstep(95.0, 125.0, lejos))
	return k


func _distancia(r: Rect2, x: float, z: float) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return sqrt(dx * dx + dz * dz)


## Alturas de una parcela en una rejilla de PASO metros (con un borde de un cuadro de más, para
## calcular hacia dónde mira el suelo en los bordes). Se guarda para no calcularla dos veces.
func rejilla(c: Vector2i) -> PackedFloat32Array:
	_candado.lock()
	var hecha = _rejillas.get(c)
	_candado.unlock()
	if hecha != null:
		return hecha
	var lado := n_lado + 3
	var r := PackedFloat32Array()
	r.resize(lado * lado)
	var x0: float = c.x * mg.TAM - PASO
	var z0: float = c.y * mg.TAM - PASO
	for j in lado:
		for i in lado:
			r[j * lado + i] = altura(x0 + i * PASO, z0 + j * PASO)
	_candado.lock()
	if _rejillas.size() > 160:
		_rejillas.clear()
	_rejillas[c] = r
	_candado.unlock()
	return r


## Altura del suelo TAL COMO SE DIBUJA (triángulos de PASO metros): lo que hay que usar para pisar.
func pisable(x: float, z: float) -> float:
	if not MundoVivo.on("relieve"):
		return 0.0
	var tam: float = mg.TAM
	var c := Vector2i(floori(x / tam), floori(z / tam))
	var u := (x - c.x * tam) / PASO
	var v := (z - c.y * tam) / PASO
	var i := mini(floori(u), n_lado - 1)
	var j := mini(floori(v), n_lado - 1)
	var fx := u - i
	var fz := v - j
	var a: float
	var b: float
	var d: float
	var e: float
	_candado.lock()
	var hecha = _rejillas.get(c)
	_candado.unlock()
	if hecha != null:
		var r: PackedFloat32Array = hecha
		var lado := n_lado + 3
		var k := (j + 1) * lado + i + 1
		a = r[k]
		b = r[k + 1]
		d = r[k + lado]
		e = r[k + lado + 1]
	else:
		var x0 := c.x * tam + i * PASO
		var z0 := c.y * tam + j * PASO
		_revisar_sueltas()
		a = _altura_suelta(x0, z0)
		b = _altura_suelta(x0 + PASO, z0)
		d = _altura_suelta(x0, z0 + PASO)
		e = _altura_suelta(x0 + PASO, z0 + PASO)
	if fx + fz <= 1.0:
		return a + (b - a) * fx + (d - a) * fz
	return e + (d - e) * (1.0 - fx) + (b - e) * (1.0 - fz)


## La altura de un vértice sin rejilla, recordada: quien vive lejos (barcos, autos, gente) la pedía entera
## (cuatro alturas completas) en cada paso, aunque estuviera quieto.
func _altura_suelta(x: float, z: float) -> float:
	var c := Vector2i(roundi(x / PASO), roundi(z / PASO))
	_candado.lock()
	var h = _sueltas.get(c)
	_candado.unlock()
	if h != null:
		return h
	h = altura(x, z)
	_candado.lock()
	if _sueltas.size() > 20000:
		_sueltas.clear()
	_sueltas[c] = h
	_candado.unlock()
	return h


## Si cambió algo que mueve el terreno (un lugar reservado, los caminos, un cerro), lo recordado no vale.
func _revisar_sueltas() -> void:
	var f := [mg._generacion, mg.reservas.size(), mg.red != null, cerros.size(), mg.cerros.size(), mg.costa.secos.size() if mg.costa else -1]
	_candado.lock()
	if f != _firma_sueltas:
		_firma_sueltas = f
		_sueltas.clear()
	_candado.unlock()


## Hacia dónde mira el suelo (para inclinar coches y bicis, y para saber si es empinado).
func normal(x: float, z: float, paso := 1.2) -> Vector3:
	if not MundoVivo.on("relieve"):
		return Vector3.UP
	return Vector3(pisable(x - paso, z) - pisable(x + paso, z), 2.0 * paso, pisable(x, z - paso) - pisable(x, z + paso)).normalized()


# ---------------------------------------------------------------- de qué está hecho el suelo

## Cuánto hay de cada material en un punto: [pasto seco, tierra, bosque, arena, secarral, grava, humedad].
## El pasto verde es lo que queda. La roca la pone el shader donde el suelo es empinado.
func mezcla(x: float, z: float) -> PackedFloat32Array:
	var b: float = mg._ruido_bioma.get_noise_2d(x, z)
	var hum: float = mg._ruido_humedad.get_noise_2d(x, z)
	var lejos := Vector2(x - mg.centro.x, z - mg.centro.z).length()
	if lejos < 70.0:
		b *= lejos / 70.0
	var manchas := _manchas.get_noise_2d(x, z)
	var bosque := smoothstep(0.1, 0.22, b)
	for r in mg.bosques:
		bosque = maxf(bosque, 1.0 - smoothstep(0.0, 12.0, _distancia(r.grow(-14.0), x, z) + _medio.get_noise_2d(x * 1.3, z * 1.3) * 12.0))
	var secarral := smoothstep(-0.16, -0.3, hum) * (1.0 - bosque)
	var campo := smoothstep(0.18, 0.26, hum) * smoothstep(0.09, 0.02, b)
	var arena := smoothstep(-0.27, -0.4, b + (mg.costa.secar(x, z) if mg.costa and b < -0.27 else 0.0)) * smoothstep(110.0, 135.0, lejos)
	var seco := smoothstep(0.08, 0.45, manchas - hum * 0.6) * 0.75
	# Tierra: cultivos, manchones pelados y senderos gastados (líneas que serpentean por el campo)
	var tierra := maxf(campo * 0.85, smoothstep(0.3, 0.42, -manchas))
	var s := absf(_sendero.get_noise_2d(x, z))
	if s < 0.03 and _manchas.get_noise_2d(x * 0.3 + 900.0, z * 0.3) > -0.1:
		tierra = maxf(tierra, smoothstep(0.024, 0.008, s))
	if not Ajustes.caminos_nuevos and _zona_camino.has_point(Vector2(x, z)) and mg._en_camino(x, z, 2.4):
		tierra = 1.0  # (con los caminos nuevos, el sendero lo pinta scripts/3d/caminos_tierra.gd)
	# Alrededor de la gente el suelo está gastado: manchones que se van apagando, sin línea
	var gente := 1.0 - smoothstep(-4.0, 16.0, _distancia(mg.barrio, x, z) + _medio.get_noise_2d(x * 1.5, z * 1.5) * 10.0)
	if gente > 0.0:
		tierra = maxf(tierra, smoothstep(0.05, 0.35, _medio.get_noise_2d(x * 2.0, z * 2.0)) * gente)
	# Grava al borde de las carreteras
	var grava := 0.0
	var medio: float = mg.ANCHO_CARRETERA * 0.5
	var a_calle: float = Trazado.distancia(mg, x, z)
	if mg.red:
		var ds: Vector3 = mg.red.distancias(x, z)
		if ds.y < 6.0:  # los bordes de los caminos de tierra
			tierra = maxf(tierra, 1.0 - smoothstep(-0.3, 2.6, ds.y + _medio.get_noise_2d(x * 3.0, z * 3.0) * 2.2))
		if ds.z < 4.0 and _medio.get_noise_2d(x * 1.1 + 70.0, z * 1.1) > -0.32:  # senderos apenas marcados, a ratos se pierden
			tierra = maxf(tierra, (1.0 - smoothstep(0.1, 1.5, ds.z)) * 0.92)
	if a_calle < 12.0:
		grava = 1.0 - smoothstep(medio - 0.6, medio + 3.2, a_calle + _medio.get_noise_2d(x * 3.0, z * 3.0) * 2.6)
	var v := PackedFloat32Array([seco, tierra, bosque, arena, secarral, grava, clampf(hum * 0.5 + 0.5, 0.0, 1.0)])
	return mg.costa.mezclar(x, z, v) if mg.costa else v


## Cuánto pasto hay en un punto según su mezcla y su pendiente (0 = nada, 1 = pradera tupida).
static func cuanto_pasto(m: PackedFloat32Array, o: int, pendiente: float) -> float:
	var suelo_pelado := maxf(maxf(m[o + 1], m[o + 3]), m[o + 5] * 1.3)  # tierra, arena, grava
	var d := clampf(1.0 - suelo_pelado * 1.25, 0.0, 1.0)
	d *= 1.0 - 0.7 * m[o + 2]  # en el bosque, poco (allí van helechos)
	d *= 1.0 - 0.55 * m[o + 4]  # en el secarral, matas sueltas
	d *= 1.0 - smoothstep(0.06, 0.14, pendiente)  # en la roca de los taludes, nada
	return d


## La imagen de datos del pasto de una parcela (ver "datos" arriba).
func _imagen_pasto(c: Vector2i, vertices: PackedVector3Array, m: PackedFloat32Array, pendientes: PackedFloat32Array) -> Image:
	var n := n_lado + 1
	var img := Image.create_empty(n_lado, n_lado, false, Image.FORMAT_RGBAF)
	var x0: float = c.x * mg.TAM
	var z0: float = c.y * mg.TAM
	# Los sitios sin pasto alto que tocan la parcela: el pasto se va aclarando hacia ellos, sin línea recta
	var parcela := Rect2(x0, z0, mg.TAM, mg.TAM).grow(10.0)
	var limpios: Array[Rect2] = []
	for r: Rect2 in mg.reservas + [mg.barrio]:
		if r.intersects(parcela):
			limpios.append(r)
	var cerro: RefCounted = null  # en un cerro solo se limpia el camino y lo construido
	for q in mg.cerros:
		if q.zona.intersects(parcela):
			cerro = q
			limpios.erase(q.zona)
	for j in n_lado:
		for i in n_lado:
			var v := j * n + i
			var o := v * 7
			var x := x0 + i * PASO
			var z := z0 + j * PASO
			var d := cuanto_pasto(m, o, pendientes[v])
			var libre := minf(Trazado.distancia(mg, x, z) - mg.ANCHO_CARRETERA / 2.0 - 0.6, 14.0)
			if mg.red:
				var ds: Vector3 = mg.red.distancias(x, z)
				libre = minf(libre, minf(ds.y - 0.3, ds.z + 0.5))
			for r in limpios:
				libre = minf(libre, _distancia(r, x, z) - 1.0)
			if cerro != null:
				libre = minf(libre, cerro.libre(x, z))
			var fuera: bool = libre <= 0.0 or (_zona_camino.has_point(Vector2(x, z)) and mg._en_camino(x, z, 1.6))
			if not fuera and libre < 14.0:
				var ondas := _medio.get_noise_2d(x * 5.0, z * 5.0) * 4.0 + _manchas.get_noise_2d(x * 5.0, z * 5.0) * 2.0
				ondas -= maxf(_medio.get_noise_2d(x * 1.7 + 300.0, z * 1.7), 0.0) * 14.0  # bahías largas: que no calque el rectángulo
				d *= smoothstep(0.0, 4.0, libre - 2.0 + ondas)
			var b: String = "" if fuera else mg.bioma(x, z)
			if fuera or b == "lago":
				d = 0.0
			var seco := clampf(maxf(m[o], m[o + 4] * 1.2) + m[o + 2] * 0.15, 0.0, 1.0)
			var alto := clampf(0.3 + m[o + 6] * 0.7 - m[o + 5] * 0.5 - m[o] * 0.2, 0.15, 1.0)
			# Campo de cultivo: hileras de trigo abandonado (el shader las dibuja si "alto" pasa de 1,5)
			if b == "campo" and m[o + 1] > 0.6 and pendientes[v] < 0.1:
				d = 0.92
				seco = 0.85
				alto = 2.0 + _manchas.get_noise_2d(x * 3.0, z * 3.0) * 0.4
			img.set_pixel(i, j, Color(vertices[v].y, d, seco, alto))
	return img


func poner_camino() -> void:
	_zona_camino = Rect2()
	if mg.camino.size() < 2:
		return
	var minimo := Vector2(INF, INF)
	var maximo := -minimo
	for p in mg.camino:
		minimo = minimo.min(p)
		maximo = maximo.max(p)
	_zona_camino = Rect2(minimo, maximo - minimo).grow(4.0)


# ---------------------------------------------------------------- malla del suelo

## La malla del suelo de una parcela. Con "mezclado" lleva en cada vértice cuánto hay de cada
## material (para shaders/suelo.gdshader); sin él, el color del bioma (para el material de antes).
func malla(c: Vector2i, mezclado: bool) -> ArrayMesh:
	var s := calcular_malla(c, mezclado)
	if s["datos"] != null:
		datos[c] = s["datos"]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s["arrays"], [], {}, s["formato"])
	return m


## Las cuentas de malla(), sin crear la malla ni guardar nada en "datos" (vale para un hilo
## aparte): {"arrays", "formato", "datos" (o null)}. En los "huecos" (Rect2 del mundo, debajo de
## las fuentes del barrio) no se pone suelo.
func calcular_malla(c: Vector2i, mezclado: bool, huecos: Array = []) -> Dictionary:
	var r := rejilla(c)
	var lado := n_lado + 3
	var n := n_lado + 1
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	var extra := PackedFloat32Array()
	var uvs := PackedVector2Array()
	vertices.resize(n * n)
	normales.resize(n * n)
	colores.resize(n * n)
	if mezclado:
		extra.resize(n * n * 4)
	else:
		uvs.resize(n * n)
	var con_datos := mezclado or MundoVivo.on("pasto") or MundoVivo.on("plantas")
	var todas := PackedFloat32Array()
	var pendientes := PackedFloat32Array()
	if con_datos:
		todas.resize(n * n * 7)
		pendientes.resize(n * n)
	var x0: float = c.x * mg.TAM
	var z0: float = c.y * mg.TAM
	for j in n:
		for i in n:
			var k := (j + 1) * lado + i + 1
			var v := j * n + i
			var x := x0 + i * PASO
			var z := z0 + j * PASO
			vertices[v] = Vector3(i * PASO, r[k] + mg.SUELO_Y, j * PASO)
			normales[v] = Vector3(r[k - 1] - r[k + 1], 2.0 * PASO, r[k - lado] - r[k + lado]).normalized()
			var m := PackedFloat32Array()
			if con_datos:
				m = mezcla(x, z)
				for q in 7:
					todas[v * 7 + q] = m[q]
				pendientes[v] = 1.0 - normales[v].y
			if mezclado:
				colores[v] = Color(m[0], m[1], m[2], m[3])
				extra[v * 4] = m[4]
				extra[v * 4 + 1] = m[5]
				extra[v * 4 + 2] = m[6]
				extra[v * 4 + 3] = 1.0 - smoothstep(0.015, 0.065, orilla(x, z))  # tierra mojada junto al agua
			else:
				colores[v] = mg._color_bioma(mg.bioma(x, z), x, z)
				uvs[v] = Vector2(x, z) * 0.22
	var del_suelo = null
	if con_datos:
		del_suelo = {"mezcla": todas, "pendiente": pendientes, "imagen": _imagen_pasto(c, vertices, todas, pendientes)}
	var indices := PackedInt32Array()
	indices.resize(n_lado * n_lado * 6)
	var q := 0
	for j in n_lado:
		for i in n_lado:
			if not huecos.is_empty():
				var celda := Rect2(x0 + i * PASO, z0 + j * PASO, PASO, PASO)
				var tapa := false
				for h in huecos:
					if celda.intersects(h):
						tapa = true
				if tapa:
					continue
			var a := j * n + i
			indices[q] = a
			indices[q + 1] = a + 1
			indices[q + 2] = a + n
			indices[q + 3] = a + 1
			indices[q + 4] = a + n + 1
			indices[q + 5] = a + n
			q += 6
	indices.resize(q)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_COLOR] = colores
	arrays[Mesh.ARRAY_INDEX] = indices
	var formato := 0
	if mezclado:
		arrays[Mesh.ARRAY_CUSTOM0] = extra
		formato = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	else:
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	return {"arrays": arrays, "formato": formato, "datos": del_suelo}

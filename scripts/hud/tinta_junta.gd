extends RefCounted
## TINTA JUNTA (MS-25): un "lienzo" que apunta los triángulos en vez de pintarlos. Godot gasta
## una orden de dibujo por cada raya con bordes suaves, por cada círculo y por cada polígono: un
## coche del minimapa son diez. Aquí se apuntan todos en el mismo orden, con la misma forma que
## les da Godot, y "volcar" los pinta de una vez (una orden).
## Tiene los mismos nombres que CanvasItem (draw_polyline, draw_circle...) para que los iconos de
## iconos_mapa.gd se dibujen aquí sin cambiar nada. Lo único que no sabe es escribir letras: antes
## de una letra hay que volcar.
##   var t := TintaJunta.new();  t.draw_circle(...);  t.volcar(lienzo)

const BORDE := 1.25  # ancho del borde suave de Godot (FEATHER_SIZE)
const LADOS := 64  # lados de un círculo relleno de Godot

static var _circulo := PackedVector2Array()  # círculo de radio 1 ya en triángulos
static var _indices := PackedInt32Array()  # 0, 1, 2, 3... (Godot los pide)
static var _plantillas := {}  # "tipo|tamaño|color" → [puntos, colores] de un icono en el origen

var puntos := PackedVector2Array()
var colores := PackedColorArray()
var _giro := Transform2D.IDENTITY
var _girado := 0  # hasta dónde están ya movidos los puntos


## Pinta todo lo apuntado en "lienzo" y se queda vacía.
func volcar(lienzo: CanvasItem) -> void:
	if puntos.is_empty():
		return
	if _indices.size() < puntos.size():
		_indices = PackedInt32Array(range(puntos.size() * 2))
	RenderingServer.canvas_item_add_triangle_array(lienzo.get_canvas_item(), _indices.slice(0, puntos.size()), puntos, colores)
	_girado = 0
	puntos = PackedVector2Array()
	colores = PackedColorArray()


## Un icono de iconos_mapa.gd centrado en "donde". La forma se calcula una vez y luego se copia.
func icono(iconos: GDScript, tipo: String, donde: Vector2, t: float, col: Color) -> void:
	var clave := [tipo, t, col]
	var p = _plantillas.get(clave)
	if p == null:
		var molde = get_script().new()
		iconos._dibujar(molde, tipo, Vector2.ZERO, t, col)
		p = [molde.puntos, molde.colores]
		_plantillas[clave] = p
	puntos.append_array(Transform2D(0.0, donde) * (p[0] as PackedVector2Array))
	colores.append_array(p[1])


## Como el de CanvasItem: vale para lo que se dibuje después (termina siempre con uno en cero).
func draw_set_transform(donde: Vector2, angulo := 0.0) -> void:
	if _giro != Transform2D.IDENTITY:
		puntos = puntos.slice(0, _girado) + _giro * puntos.slice(_girado)
	_giro = Transform2D(angulo, donde)
	_girado = puntos.size()


func draw_circle(centro: Vector2, radio: float, color: Color) -> void:
	if _circulo.is_empty():
		for i in LADOS:
			_circulo.append(Vector2.from_angle(TAU * i / LADOS))
			_circulo.append(Vector2.from_angle(TAU * ((i + 1) % LADOS) / LADOS))
			_circulo.append(Vector2.ZERO)
	puntos.append_array(Transform2D(Vector2(radio, 0), Vector2(0, radio), centro) * _circulo)
	_pintar(color)


func draw_colored_polygon(forma: PackedVector2Array, color: Color) -> void:
	for i in Geometry2D.triangulate_polygon(forma):
		puntos.append(forma[i])
	_pintar(color)


func draw_rect(r: Rect2, color: Color) -> void:
	_cuatro(r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end)
	_pintar(color)


func draw_line(a: Vector2, b: Vector2, color: Color, grosor := 1.0, suave := false) -> void:
	if suave:
		draw_polyline(PackedVector2Array([a, b]), color, grosor, true)
		return
	var n := (b - a).orthogonal().normalized() * grosor * 0.5
	_cuatro(a + n, a - n, b + n, b - n)
	_pintar(color)


func draw_arc(centro: Vector2, radio: float, desde: float, hasta: float, cuantos: int, color: Color, grosor := 1.0, suave := false) -> void:
	var p := PackedVector2Array()
	for i in cuantos:
		p.append(centro + Vector2.from_angle(lerpf(desde, hasta, float(i) / (cuantos - 1))) * radio)
	draw_polyline(p, color, grosor, suave)


## Raya de varios puntos con bordes suaves: el centro, los dos bordes largos y las dos puntas.
func draw_polyline(p: PackedVector2Array, color: Color, grosor := 1.0, suave := false) -> void:
	var n := p.size()
	if n < 2:
		return
	if suave:
		grosor *= 0.5  # (Godot hace lo mismo: el centro mide la mitad y el resto es borde)
	var medio := grosor * 0.5
	var borde := BORDE * minf(grosor, 1.0)
	var cerrada := p[0].is_equal_approx(p[n - 1])
	var lados := PackedVector2Array()  # hacia dónde se abre la raya en cada punto (con la esquina)
	for i in n:
		var antes := p[i - 1].direction_to(p[i]) if i > 0 else (p[n - 2].direction_to(p[n - 1]) if cerrada else p[0].direction_to(p[1]))
		var luego := p[i].direction_to(p[i + 1]) if i < n - 1 else (p[0].direction_to(p[1]) if cerrada else antes)
		lados.append(_esquina(antes, luego))
	for i in n - 1:
		_cuatro(p[i] + lados[i] * medio, p[i] - lados[i] * medio, p[i + 1] + lados[i + 1] * medio, p[i + 1] - lados[i + 1] * medio)
	_pintar(color)
	if not suave:
		return
	var nada := Color(color, 0.0)
	var fuera := medio + borde
	for signo in [1.0, -1.0]:
		for i in n - 1:
			var l0: Vector2 = lados[i] * signo
			var l1: Vector2 = lados[i + 1] * signo
			_cuatro(p[i] + l0 * medio, p[i] + l0 * fuera, p[i + 1] + l1 * medio, p[i + 1] + l1 * fuera)
			colores.append_array([color, nada, color, nada, color, nada])
	if cerrada:
		return
	for punta in [[p[0], p[1].direction_to(p[0]), lados[0]], [p[n - 1], p[n - 2].direction_to(p[n - 1]), lados[n - 1]]]:
		var c: Vector2 = punta[0]
		var d: Vector2 = punta[1] * borde
		var l: Vector2 = punta[2]
		_cuatro(c + l * medio, c + l * medio + d, c - l * medio, c - l * medio + d)
		colores.append_array([color, nada, color, nada, color, nada])
		for signo in [1.0, -1.0]:  # las esquinitas de la punta
			puntos.append_array([c + l * medio * signo, c + l * medio * signo + d, c + l * fuera * signo + d])
			puntos.append_array([c + l * medio * signo, c + l * fuera * signo + d, c + l * fuera * signo])
			colores.append_array([color, nada, nada, color, nada, nada])


## Lado de la raya en un punto donde cambia de dirección (más largo cuanto más cerrada la esquina).
static func _esquina(antes: Vector2, luego: Vector2) -> Vector2:
	var suma := antes + luego
	if suma.length_squared() < 0.0001:
		return luego.orthogonal()
	var bisectriz := suma.normalized().orthogonal()
	return bisectriz / maxf(bisectriz.dot(luego.orthogonal()), 1.0 / 3.0)


func _cuatro(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	puntos.append_array([a, b, c, b, c, d])


## Pone color a los puntos que aún no tienen.
func _pintar(color: Color) -> void:
	var desde := colores.size()
	colores.resize(puntos.size())
	for i in range(desde, puntos.size()):
		colores[i] = color

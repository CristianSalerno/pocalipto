extends Control
## MINIMAPA (arriba a la derecha): un círculo con el terreno de alrededor (unos 90 m),
## con un aro fino y una N encima (estilo sencillo). El norte siempre arriba.
## Se ven las paredes y calles del barrio, el bosque, los lagos, las carreteras, los coches,
## los sitios descubiertos y los infectados que tienes cerca (puntos rojos). Tú eres la flecha.
## El dibujo del terreno se hace poco a poco (unas filas por fotograma) para no dar tirones.

const LADO := 160.0  # tamaño en pantalla
const METROS := 90.0  # lo que se ve de lado a lado
const PIXELES := 128  # resolución del terreno pintado (cubre 2 × METROS)
const VE_INFECTADOS := 45.0  # metros

var mundo: Node
var imagen: Image
var textura: ImageTexture
var dibujo: TextureRect
var capa: Control
var _centro := Vector3.INF  # centro de la imagen pintada
var _pintando := -1  # fila por la que va pintando (-1 = nada que pintar)
var _centro_nuevo := Vector3.ZERO
var _img_nueva: Image
var _colores_barrio := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(LADO, LADO)
	size = Vector2(LADO, LADO)
	imagen = Image.create(PIXELES, PIXELES, false, Image.FORMAT_RGB8)
	imagen.fill(Color(0.2, 0.22, 0.16))
	textura = ImageTexture.create_from_image(imagen)
	dibujo = TextureRect.new()
	dibujo.texture = textura
	dibujo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dibujo.stretch_mode = TextureRect.STRETCH_SCALE
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var circulo := ShaderMaterial.new()
	circulo.shader = Shader.new()
	circulo.shader.code = """
shader_type canvas_item;
uniform vec2 desplaza = vec2(0.0);  // dónde estás dentro de la imagen (0..1)
uniform float zoom = 0.5;            // parte de la imagen que se ve
void fragment() {
	vec2 d = UV - vec2(0.5);
	float r = length(d);
	if (r > 0.5) discard;
	vec2 uv = desplaza + d * zoom;
	vec3 c = texture(TEXTURE, uv).rgb;
	c *= 1.0 - smoothstep(0.38, 0.5, r) * 0.25;  // un poco más oscuro hacia el borde
	COLOR = vec4(c, 0.92);
}
"""
	dibujo.material = circulo
	var radio := LADO * 0.5 - 2.0
	dibujo.position = Vector2(LADO / 2.0 - radio, LADO / 2.0 - radio)
	dibujo.size = Vector2(radio, radio) * 2.0
	add_child(dibujo)
	capa = Control.new()
	capa.position = dibujo.position
	capa.size = dibujo.size
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.draw.connect(_dibujar_capa)
	add_child(capa)
	var aro := Control.new()  # aro fino y la N del norte
	aro.size = Vector2(LADO, LADO)
	aro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aro.draw.connect(func():
		var c := Vector2(LADO, LADO) / 2.0
		aro.draw_arc(c, LADO / 2.0 - 1.5, 0.0, TAU, 96, Color(1, 1, 1, 0.55), 2.0, true)
		aro.draw_circle(c + Vector2(0, -LADO / 2.0 + 1.5), 9.0, Color(0.08, 0.08, 0.09, 0.85))
		aro.draw_string(get_theme_default_font(), c + Vector2(-4.5, -LADO / 2.0 + 6.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.9)))
	add_child(aro)


func _process(_delta: float) -> void:
	if mundo == null or mundo.jugador == null:
		return
	var j: Vector3 = mundo.jugador.global_position
	# Repintar el terreno si te alejas del centro de lo pintado
	if _pintando < 0 and (_centro == Vector3.INF or Vector2(j.x - _centro.x, j.z - _centro.z).length() > METROS * 0.45):
		_centro_nuevo = Vector3(roundf(j.x), 0, roundf(j.z))
		_img_nueva = Image.create(PIXELES, PIXELES, false, Image.FORMAT_RGB8)
		_pintando = 0
	if _pintando >= 0:
		var filas := PIXELES if _centro == Vector3.INF else 8  # la primera vez, de golpe
		for k in filas:
			_pintar_fila(_pintando)
			_pintando += 1
			if _pintando >= PIXELES:
				imagen = _img_nueva
				textura.update(imagen)
				_centro = _centro_nuevo
				_pintando = -1
				break
	# Dónde estás dentro de la imagen
	var total := METROS * 2.0
	var mat: ShaderMaterial = dibujo.material
	mat.set_shader_parameter("desplaza", Vector2((j.x - _centro.x) / total + 0.5, (j.z - _centro.z) / total + 0.5))
	mat.set_shader_parameter("zoom", METROS / total)
	capa.queue_redraw()


func _pintar_fila(py: int) -> void:
	var total := METROS * 2.0
	var mg: Node = mundo.mundo_grande
	for px in PIXELES:
		var x := _centro_nuevo.x + (px / float(PIXELES) - 0.5) * total
		var z := _centro_nuevo.z + (py / float(PIXELES) - 0.5) * total
		_img_nueva.set_pixel(px, py, _color(x, z, mg))


func _color(x: float, z: float, mg: Node) -> Color:
	var cx := floori(x)
	var cz := floori(z)
	if cx >= 0 and cz >= 0 and cx < mundo.tamano_mapa.x and cz < mundo.tamano_mapa.y:
		var c: String = mundo._letra(cx, cz)
		if c in "#O":
			return Color(0.85, 0.8, 0.7)  # paredes
		if c in mundo.INTERIOR or c == "D":
			return Color(0.45, 0.33, 0.25)  # suelo de casa
		if c in "=K":
			return Color(0.3, 0.3, 0.32)
		if c in "_,P":
			return Color(0.55, 0.5, 0.42)
		if c in "qQ":  # la fuente de la plaza: agua dentro del círculo, piedra alrededor
			var agua: Node = mundo.get("agua")
			if agua and agua.profundidad(Vector3(x, 0, z)) > 0.0:
				return Color(0.2, 0.36, 0.48)
			return Color(0.55, 0.5, 0.42)
		return Color(0.34, 0.4, 0.24)
	if mg == null:
		return Color(0.34, 0.4, 0.24)
	if mg.costa:  # mar, río, puentes, muelles y playa
		var de_costa: Color = mg.costa.color_mapa(x, z)
		if de_costa.a > 0.0:
			return de_costa
	if mg.red and mg.red.distancias(x, z).y < 0.0 and mg.red.distancias(x, z).x > 0.0:
		return Color(0.5, 0.4, 0.29)  # camino de tierra
	if mg.en_carretera(x, z):
		return Color(0.3, 0.3, 0.32)
	if mg._en_camino(x, z, 1.8):
		return Color(0.55, 0.42, 0.3)
	for r: Rect2 in mg.reservas_cerca(x, z):
		if r.has_point(Vector2(x, z)):
			return Color(0.5, 0.45, 0.4)
	match mg.bioma(x, z):
		"bosque": return Color(0.16, 0.26, 0.14)
		"lago": return Color(0.2, 0.36, 0.48)
		"campo": return Color(0.62, 0.55, 0.28)
		"secarral": return Color(0.5, 0.42, 0.3)
	return Color(0.34, 0.4, 0.24)


func _a_capa(p: Vector3) -> Vector2:
	var j: Vector3 = mundo.jugador.global_position
	return capa.size / 2.0 + Vector2(p.x - j.x, p.z - j.z) / METROS * capa.size.x


func _dentro(m: Vector2) -> bool:
	return m.distance_to(capa.size / 2.0) < capa.size.x / 2.0 - 4.0


func _dibujar_capa() -> void:
	if mundo == null:
		return
	for c in get_tree().get_nodes_in_group("vehiculos"):
		var m := _a_capa(c.global_position)
		if _dentro(m):
			capa.draw_rect(Rect2(m - Vector2(3, 4), Vector2(6, 8)), Color(0.55, 0.7, 0.95))
	for l in get_tree().get_nodes_in_group("lugares"):
		var m := _a_capa(l.global_position)
		if _dentro(m):
			capa.draw_circle(m, 4, Color(0.95, 0.8, 0.3))
	# Territorios de los grupos rivales que ya conoces (PS-04): el borde, en su color
	for t in get_tree().get_nodes_in_group("territorios"):
		if t.derrotado or not ("territorio_" + t.id) in mundo.vinetas_vistas:
			continue
		var color: Color = t.datos["panuelo"]
		color.a = 0.85
		var anterior := Vector2.INF
		for i in 73:
			var a := i * TAU / 72.0
			var m := _a_capa(t.global_position + Vector3(cos(a), 0, sin(a)) * t.radio)
			if _dentro(m) and anterior != Vector2.INF and _dentro(anterior):
				capa.draw_line(anterior, m, color, 2.0)
			anterior = m
		var centro := _a_capa(t.global_position)
		if _dentro(centro):
			capa.draw_circle(centro, 5, Color(0.05, 0.05, 0.05))
			capa.draw_circle(centro, 4, t.datos["panuelo"])
	for r in get_tree().get_nodes_in_group("refugios"):  # P3-51: refugios de supervivientes que conoces
		var m := _a_capa(r.global_position)
		if _dentro(m) and ("refugio_" + r.dueno_nombre) in mundo.vinetas_vistas:
			capa.draw_rect(Rect2(m - Vector2(4, 4), Vector2(8, 8)), Color(0.1, 0.07, 0.04))
			capa.draw_rect(Rect2(m - Vector2(3, 3), Vector2(6, 6)), Color(0.45, 0.85, 0.45))
	for a in get_tree().get_nodes_in_group("aldeas"):  # AL-01
		var m := _a_capa(a.global_position)
		if _dentro(m) and ("aldea_" + a.id) in mundo.vinetas_vistas:
			capa.draw_rect(Rect2(m - Vector2(5, 5), Vector2(10, 10)), Color(0.1, 0.07, 0.04))
			capa.draw_rect(Rect2(m - Vector2(4, 4), Vector2(8, 8)), Color(0.95, 0.6, 0.25))
	for z in get_tree().get_nodes_in_group("zonas_radiactivas"):
		var m := _a_capa(z.global_position)
		if _dentro(m):
			capa.draw_circle(m, 5, Color(0.1, 0.1, 0.05))
			capa.draw_circle(m, 4, Color(0.55, 1.0, 0.25))
	if mundo.fabrica:
		var m := _a_capa(mundo.fabrica.global_position)
		if _dentro(m):
			capa.draw_circle(m, 4, Color(0.9, 0.45, 0.25))
	for s in get_tree().get_nodes_in_group("supervivientes"):
		var m := _a_capa(s.global_position)
		if _dentro(m):
			capa.draw_circle(m, 3, Color(0.5, 0.8, 1.0) if s.get("aliado") else Color(0.4, 0.95, 0.5))  # azul: va contigo
	var j: Vector3 = mundo.jugador.global_position
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.global_position.distance_to(j) < VE_INFECTADOS:
			var m := _a_capa(e.global_position)
			if _dentro(m):
				capa.draw_circle(m, 3.2, Color(0.1, 0, 0))
				capa.draw_circle(m, 2.4, Color(1.0, 0.6, 0.1) if e.is_in_group("rivales") else Color(0.95, 0.2, 0.15))  # naranja: rivales
	# Ubicaciones que te han compartido por el celular (scripts/celular/celular.gd)
	if mundo.get("movil") and mundo.movil.has_method("dibujar_pines"):
		mundo.movil.dibujar_pines(capa, _a_capa, capa.size.x / METROS, _dentro, false)
	# Tú: flecha que gira con lo que miras
	var c := capa.size / 2.0
	var ang: float = -mundo.jugador.mirando
	var punta := PackedVector2Array([Vector2(0, -8), Vector2(6, 6), Vector2(0, 3), Vector2(-6, 6)])
	var g := PackedVector2Array()
	for p in punta:
		g.append(c + p.rotated(ang))
	capa.draw_colored_polygon(g, Color(1, 1, 1))
	capa.draw_polyline(g + PackedVector2Array([g[0]]), Color(0.1, 0.05, 0.02), 1.5)

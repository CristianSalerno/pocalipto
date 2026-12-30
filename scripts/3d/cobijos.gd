extends Node
## DÓNDE HAY TECHO CERCA DEL JUGADOR: un mapa de 128 × 128 m (se repite, siempre centrado en ti) que dice, en cada
## casilla de 1 m, hasta qué altura no llueve ni nieva. Lo miran las gotas de lluvia, las salpicaduras del suelo,
## los copos y la nieve posada, así que lo que se añada aquí vale para todos a la vez.
## Antes cada uno tenía su propia lista y a casi todos les faltaba algo: por eso llovía dentro de las casas.
##   Cobijos.de(mundo) da el único que hay. Solo trabaja si llueve o si alguien pone hace_falta.
const TAM := 128
const POR_CUADRO := 220  # casillas por fotograma: una vuelta entera, algo más de un segundo
const URGENTE := 22  # al aparecer o teletransportarte, lo de alrededor se mira de golpe (metros)
const NADA := -1000.0

## Lo que se pega en los sombreadores de partículas (necesitan "uniform sampler2D cobijos").
## Mira las cuatro casillas de alrededor: pegado a la pared por fuera tampoco cae (el alero).
const CODIGO := """
uniform sampler2D cobijos : filter_nearest, repeat_enable;
float techo_en(vec2 p) {
	return texture(cobijos, (floor(p) + 0.5) / 128.0).r;
}
bool bajo_techo(vec3 p) {
	float h = max(max(techo_en(p.xz + vec2(0.4, 0.4)), techo_en(p.xz + vec2(-0.4, 0.4))),
		max(techo_en(p.xz + vec2(0.4, -0.4)), techo_en(p.xz + vec2(-0.4, -0.4))));
	return p.y < h;
}
"""

var mundo: Node3D
var textura: ImageTexture
var hace_falta := false  # (la nieve lo pone en cada fotograma mientras hay nieve)
var _img: Image
var _i := 0
var _sucio := false
var _fuentes: Array[Node] = []
var _sueltos := {}  # casilla -> altura: tejados de casillas (barrio viejo, lo que construyes)
var _ultimo := Vector3.INF


static func de(p_mundo: Node3D) -> Node:
	var hay := p_mundo.get_node_or_null("Cobijos")
	if hay == null:
		hay = load("res://scripts/3d/cobijos.gd").new()
		hay.name = "Cobijos"
		hay.mundo = p_mundo
		p_mundo.add_child(hay)
	return hay


func _init() -> void:
	_img = Image.create(TAM, TAM, false, Image.FORMAT_RF)
	_img.fill(Color(NADA, 0, 0))
	textura = ImageTexture.create_from_image(_img)


## Hasta qué altura hay techo en ese punto (NADA = al aire). Solo vale cerca del jugador.
func alto(p: Vector3) -> float:
	return _img.get_pixel(posmod(floori(p.x), TAM), posmod(floori(p.z), TAM)).r


## Ha cambiado un tejado (se construyó o se rompió): se mira ya lo de alrededor.
func revisar() -> void:
	_ultimo = Vector3.INF


func _process(_delta: float) -> void:
	if mundo.jugador == null or mundo.clima == null:
		return
	if not hace_falta and mundo.clima.valor("lluvia") < 0.01:
		_ultimo = Vector3.INF  # (cuando vuelva a llover, lo de cerca primero)
		return
	hace_falta = false
	var j: Vector3 = mundo.jugador.global_position
	if _ultimo.distance_to(j) > 30.0:
		_buscar_fuentes(j)
		for x in range(floori(j.x) - URGENTE, floori(j.x) + URGENTE):
			for z in range(floori(j.z) - URGENTE, floori(j.z) + URGENTE):
				_mirar(x, z)
		_sucio = true
	_ultimo = j
	for n in POR_CUADRO:
		_i = (_i + 1) % (TAM * TAM)
		if _i == 0:
			_buscar_fuentes(j)
		var ix := _i % TAM
		var iz := _i / TAM
		# La casilla de ese píxel más cercana al jugador
		_mirar(floori((j.x - ix) / TAM + 0.5) * TAM + ix, floori((j.z - iz) / TAM + 0.5) * TAM + iz)
	if _sucio:
		_sucio = false
		textura.update(_img)


func _mirar(x: int, z: int) -> void:
	var h: float = _sueltos.get(Vector2i(x, z), NADA)
	var p := Vector3(x + 0.5, 0.0, z + 0.5)
	for f in _fuentes:
		if is_instance_valid(f) and f.a_cubierto(p):
			h = maxf(h, f.global_position.y + (f.alto_cobijo(p) if f.has_method("alto_cobijo") else 2.4))
			break
	var ix := posmod(x, TAM)
	var iz := posmod(z, TAM)
	if absf(_img.get_pixel(ix, iz).r - h) > 0.01:
		_img.set_pixel(ix, iz, Color(h, 0, 0))
		_sucio = true


## Quién tiene techo por aquí. Cada uno responde a a_cubierto(punto) y, si no es de 2,4 m, a alto_cobijo(punto).
func _buscar_fuentes(j: Vector3) -> void:
	_fuentes.clear()
	for l in get_tree().get_nodes_in_group("lugares"):
		if l is Node3D and l.has_method("a_cubierto") and Vector2(l.global_position.x - j.x, l.global_position.z - j.z).length() < 130.0:
			_fuentes.append(l)
	if mundo.fabrica and mundo.fabrica.global_position.distance_to(j) < 130.0:
		_fuentes.append(mundo.fabrica)
	var planta: Node = mundo.modulo("planta")  # (MS-10)
	if planta and planta.recinto and planta.sitio.distance_to(j) < 200.0:
		_fuentes.append(planta.recinto)
	var pueblos: Node = mundo.modulo("pueblos")  # (garages)
	if pueblos and pueblos.hay_cerca():
		_fuentes.append(pueblos)
	var techos: Node = mundo.modulo("techos")  # (casas de los pueblos, con sus áticos y casetas)
	if techos:
		_fuentes.append(techos)
	if mundo.mundo_grande and mundo.mundo_grande.red_malla:  # (túneles, CA-01)
		_fuentes.append(mundo.mundo_grande.red_malla.techo)
	var cerros: Node = mundo.modulo("cerros")  # (las minas y las casetas de los cerros)
	if cerros and not cerros.lista.is_empty():
		_fuentes.append(cerros)
	_sueltos.clear()
	for t in get_tree().get_nodes_in_group("techos"):
		for c: Vector2i in t.casillas:  # (los módulos de casas y de la planta las tienen vacías)
			_sueltos[c] = t.global_position.y + t.ALTO
	for o in get_tree().get_nodes_in_group("construcciones"):
		if o.pieza == "techo":
			_sueltos[o.casilla] = o.global_position.y + 2.4

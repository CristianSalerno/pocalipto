extends Control
## MINIMAPA DE PAPEL (HUD nuevo, arriba a la derecha): un círculo con el trozo de mapa de papel
## que tienes alrededor (mismo dibujo que el mapa grande: scripts/hud/mapa_papel.gdshader), con
## lo no descubierto en negro. El norte siempre arriba. Encima: tus notas cercanas, los sitios
## conocidos, coches y bicis, tus construcciones, los infectados cerca (rojo; naranja los rivales)
## y los supervivientes (verde; azul si van contigo). Tú eres la flecha roja.
## Debajo, una pista chiquita con la tecla que abre el mapa grande.
## Misma forma de usarlo que el viejo (scripts/minimapa.gd): const LADO y var mundo.

const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const Iconos = preload("res://scripts/hud/iconos_mapa.gd")
const Descubierto = preload("res://scripts/hud/descubierto.gd")
const TintaJunta = preload("res://scripts/hud/tinta_junta.gd")
const SHADER = preload("res://scripts/hud/mapa_papel.gdshader")

const LADO := 160.0  # tamaño en pantalla
const METROS := 110.0  # lo que se ve de lado a lado
const VE_INFECTADOS := 45.0  # metros
const RECORTE := 48  # celdas del trozo de mapa que se sube al gráfico (48 × 8 m = 384 m)
const MAX_PIEZAS := 400  # construcciones que se dibujan como mucho

var mundo: Node
var descubierto: Node
var terreno: ColorRect
var capa: Control
var _desde := Vector2i(-99999, -99999)  # celda de la esquina del recorte subido
var _version := -1
var _version_biomas := -1
var _espera := 0.0
var _sin_pintar := 0.0
var _pintado := Vector3.INF  # x, z y hacia dónde mira Guido en lo último pintado
var _tex_mascara: ImageTexture
var _tex_biomas: ImageTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(LADO, LADO)
	size = Vector2(LADO, LADO)
	var radio := LADO * 0.5 - 3.0
	terreno = ColorRect.new()
	terreno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	terreno.position = Vector2(LADO / 2.0 - radio, LADO / 2.0 - radio)
	terreno.size = Vector2(radio, radio) * 2.0
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("redondo", true)
	mat.set_shader_parameter("opacidad", 0.94)
	terreno.material = mat
	add_child(terreno)
	capa = Control.new()
	capa.position = terreno.position
	capa.size = terreno.size
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.draw.connect(_dibujar_capa)
	add_child(capa)
	var aro := Control.new()  # aro de tinta, la N y la pista de la tecla del mapa
	aro.size = Vector2(LADO, LADO)
	aro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aro.draw.connect(_dibujar_aro.bind(aro))
	add_child(aro)
	set_meta("aro", aro)


var _aro_dice := "?"

func _process(delta: float) -> void:
	if mundo == null or mundo.get("jugador") == null:
		return
	if descubierto == null:
		descubierto = Descubierto.de(mundo)
	var j: Vector3 = mundo.jugador.global_position
	_espera -= delta
	var celda: Vector2i = descubierto.celda_de(j.x, j.z)
	var mitad := RECORTE / 2
	var lejos := absi(celda.x - (_desde.x + mitad)) > mitad - 10 or absi(celda.y - (_desde.y + mitad)) > mitad - 10
	if lejos or (_espera <= 0.0 and (_version != descubierto.version or _version_biomas != descubierto.version_biomas)):
		_subir_recorte(celda - Vector2i(mitad, mitad))
		_espera = 0.3
	var mat: ShaderMaterial = terreno.material
	var tam := terreno.size
	var mpp := METROS / tam.x
	if Ajustes.con_ahorro("guiones_justos"):  # solo se repinta si algo cambió, y no en cada fotograma
		_sin_pintar += delta
		var ahora := Vector3(j.x, j.z, mundo.jugador.mirando)
		var cambio := absf(ahora.x - _pintado.x) + absf(ahora.y - _pintado.y) > mpp * 0.5 or absf(ahora.z - _pintado.z) > 0.03
		# (31/12: 15 veces por segundo y no 30: pintarlo cuesta más de 1 ms y en 66 ms no te corres ni un píxel)
		if _sin_pintar < ((0.15 if Ajustes.muy_baja else 0.064) if cambio else 0.25):
			return
		_sin_pintar = 0.0
		_pintado = ahora
	mat.set_shader_parameter("vista_origen", Vector2(j.x, j.z) - tam * mpp / 2.0)
	mat.set_shader_parameter("vista_metros", tam * mpp)
	mat.set_shader_parameter("px_por_metro", 1.0 / mpp)
	mat.set_shader_parameter("tam_px", tam)
	capa.queue_redraw()
	var aro: Control = get_meta("aro")
	if aro and Ajustes.con_ahorro("guiones_justos"):  # el aro es fijo: solo cambia el nombre de la tecla
		var dice := "Touchpad" if Ajustes.usando_mando else _tecla_mapa()
		if dice != _aro_dice:
			_aro_dice = dice
			aro.queue_redraw()
	elif aro and Engine.get_process_frames() % 20 == 0:
		aro.queue_redraw()  # (por si cambia de teclado a mando)


## Sube al gráfico el trozo de lo descubierto que hay alrededor (pequeño, para que sea rápido).
func _subir_recorte(desde: Vector2i) -> void:
	_version = descubierto.version
	_version_biomas = descubierto.version_biomas
	var r: Array = descubierto.recorte(desde, RECORTE)
	_desde = r[2]
	if _tex_mascara == null:
		_tex_mascara = ImageTexture.create_from_image(r[0])
		_tex_biomas = ImageTexture.create_from_image(r[1])
	else:
		_tex_mascara.update(r[0])
		_tex_biomas.update(r[1])
	var mat: ShaderMaterial = terreno.material
	mat.set_shader_parameter("mascara", _tex_mascara)
	mat.set_shader_parameter("biomas", _tex_biomas)
	mat.set_shader_parameter("tex_origen", descubierto.origen + Vector2(_desde) * Descubierto.CELDA)
	mat.set_shader_parameter("tex_metros", RECORTE * Descubierto.CELDA)
	mat.set_shader_parameter("barrio", descubierto.textura_barrio)
	mat.set_shader_parameter("barrio_tam", Vector2(mundo.tamano_mapa))


func _a_capa(p: Vector3) -> Vector2:
	var j: Vector3 = mundo.jugador.global_position
	return capa.size / 2.0 + Vector2(p.x - j.x, p.z - j.z) / METROS * capa.size.x


func _dentro(m: Vector2, margen := 4.0) -> bool:
	return m.distance_to(capa.size / 2.0) < capa.size.x / 2.0 - margen


func _visto(p: Vector3) -> bool:
	return descubierto.visto(p.x, p.z)


func _dibujar_capa() -> void:
	if mundo == null or descubierto == null:
		return
	# Con "interfaz_junta" todo se apunta en una tinta y se pinta de una vez al final (mismo orden)
	var tinta = TintaJunta.new() if Ajustes.con_ahorro("interfaz_junta") else null
	var lienzo = tinta if tinta else capa
	var j: Vector3 = mundo.jugador.global_position
	var alcance := METROS * 0.75
	var vistas: Array = mundo.vinetas_vistas
	var ppm := capa.size.x / METROS
	# Carreteras de fuera del barrio (doble línea) y el sendero (puntos)
	var mg = mundo.get("mundo_grande")
	if mg:
		var medio: float = mg.ANCHO_CARRETERA / 2.0 * ppm
		if mg.red:
			_dibujar_red(lienzo, mg.red, j, alcance, ppm, mg.barrio)
		for cz in ([] if mg.red else mg.carreteras_x):
			if absf(cz - j.z) < alcance:
				_carretera(lienzo, Vector3(j.x - alcance, 0, cz), Vector3(j.x + alcance, 0, cz), medio, mg.barrio)
		for cx in ([] if mg.red else mg.carreteras_z):
			if absf(cx - j.x) < alcance:
				_carretera(lienzo, Vector3(cx, 0, maxf(j.z - alcance, mg.costa.fin_carretera() if mg.costa else -INF)), Vector3(cx, 0, j.z + alcance), medio, mg.barrio)
		for q in (mg.costa.pasarelas() if mg.costa else []):  # muelles de madera
			if q[0].distance_to(Vector2(j.x, j.z)) < alcance + 60.0:
				_carretera(lienzo, Vector3(q[0].x, 0, q[0].y), Vector3(q[1].x, 0, q[1].y), q[2] / 2.0 * ppm, mg.barrio)
		for i in range(1, mg.camino.size()):
			var a: Vector2 = mg.camino[i - 1]
			if absf(a.x - j.x) > alcance or absf(a.y - j.z) > alcance:
				continue
			var b: Vector2 = mg.camino[i]
			var ma := _a_capa(Vector3(a.x, 0, a.y))
			var mb := _a_capa(Vector3(b.x, 0, b.y))
			var largo := ma.distance_to(mb)
			var k := 0.0
			while k < largo:
				var p := ma.lerp(mb, k / largo)
				if _dentro(p) and descubierto.visto(lerpf(a.x, b.x, k / largo), lerpf(a.y, b.y, k / largo)):
					lienzo.draw_circle(p, 1.0, Estilo.TINTA)
				k += 5.0
	# Tus construcciones (rayitas de tinta)
	var n := 0
	for c in get_tree().get_nodes_in_group("construcciones"):
		var p: Vector3 = c.global_position
		if absf(p.x - j.x) > alcance or absf(p.z - j.z) > alcance:
			continue
		var m := _a_capa(p)
		if _dentro(m):
			lienzo.draw_rect(Rect2(m - Vector2(1.2, 1.2), Vector2(2.4, 2.4)), Estilo.TINTA)
			n += 1
			if n > MAX_PIEZAS:
				break
	# Zonas con radiación, territorios y refugios conocidos
	for z in get_tree().get_nodes_in_group("zonas_radiactivas"):
		var m := _a_capa(z.global_position)
		if ("zona_" + z.tipo) in vistas and m.distance_to(capa.size / 2.0) < capa.size.x / 2.0 + z.RADIO * ppm:
			_arco_recortado(lienzo, z.global_position, z.RADIO, Color(0.32, 0.5, 0.08), 1.5)
			if _dentro(m, 8.0):
				_icono(lienzo, "radiacion", m, 13.0, Color(0.32, 0.5, 0.08))
	for t in get_tree().get_nodes_in_group("territorios"):
		if t.derrotado or not ("territorio_" + t.id) in vistas:
			continue
		var color: Color = t.datos["panuelo"]
		_arco_recortado(lienzo, t.global_position, t.radio, Color(color.darkened(0.35), 0.9), 2.0)
		var m := _a_capa(t.global_position)
		if _dentro(m, 8.0):
			_icono(lienzo, "territorio", m, 13.0, color)
	for r in get_tree().get_nodes_in_group("refugios"):
		var m := _a_capa(r.global_position)
		if _dentro(m, 8.0) and ("refugio_" + r.dueno_nombre) in vistas:
			_icono(lienzo, "refugio", m, 13.0, Estilo.TINTA)
	for a in get_tree().get_nodes_in_group("aldeas"):  # AL-01
		var m := _a_capa(a.global_position)
		if _dentro(m, 8.0) and ("aldea_" + a.id) in vistas:
			_icono(lienzo, "hoguera", m, 14.0, Estilo.TINTA)
	for l in get_tree().get_nodes_in_group("lugares"):
		var m := _a_capa(l.global_position)
		if _dentro(m, 8.0) and _visto(l.global_position):
			_icono(lienzo, l.tipo if ("lugar_" + l.tipo) in vistas else "pregunta", m, 14.0, Estilo.TINTA)
	var fabrica = mundo.get("fabrica")
	if fabrica:
		var m := _a_capa(fabrica.global_position)
		if _dentro(m, 8.0) and _visto(fabrica.global_position):
			_icono(lienzo, "fabrica", m, 14.0, Estilo.TINTA)
	# Coches y bicis
	for v in get_tree().get_nodes_in_group("vehiculos"):
		var m := _a_capa(v.global_position)
		if _dentro(m, 6.0):
			_icono(lienzo, "coche", m, 11.0, Estilo.TINTA_AZUL)
	for v in get_tree().get_nodes_in_group("bicis"):
		var m := _a_capa(v.global_position)
		if _dentro(m, 6.0):
			_icono(lienzo, "bici", m, 10.0, Estilo.TINTA_AZUL)
	# Tus notas
	for nota in descubierto.notas:
		var m := _a_capa(Vector3(nota["x"], 0, nota["z"]))
		if _dentro(m, 6.0):
			var icono := str(nota.get("icono", "cruz"))
			_icono(lienzo, icono, m, 12.0, Iconos.color_nota(icono))
	# Gente cerca: supervivientes (verde, azul si van contigo) e infectados (rojo, naranja rivales)
	for s in get_tree().get_nodes_in_group("supervivientes"):
		var m := _a_capa(s.global_position)
		if _dentro(m):
			lienzo.draw_circle(m, 3.4, Estilo.TINTA)
			lienzo.draw_circle(m, 2.5, Color(0.3, 0.5, 0.85) if s.get("aliado") else Color(0.25, 0.6, 0.25))
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.global_position.distance_to(j) < VE_INFECTADOS:
			var m := _a_capa(e.global_position)
			if _dentro(m):
				lienzo.draw_circle(m, 3.4, Estilo.TINTA)
				lienzo.draw_circle(m, 2.5, Color(0.85, 0.45, 0.1) if e.is_in_group("rivales") else Estilo.TINTA_ROJA)
	# Ubicaciones compartidas por el celular (scripts/celular/celular.gd)
	if mundo.get("movil") and mundo.movil.has_method("dibujar_pines"):
		if tinta:
			tinta.volcar(capa)  # (los pines van encima y se pintan sueltos)
		mundo.movil.dibujar_pines(capa, _a_capa, capa.size.x / METROS, _dentro, false)
	# Tú
	Iconos.flecha(lienzo, capa.size / 2.0, -mundo.jugador.mirando, 9.0)
	if tinta:
		tinta.volcar(capa)


func _icono(lienzo, tipo: String, donde: Vector2, t: float, col: Color) -> void:
	if lienzo == capa:
		Iconos.dibujar(capa, tipo, donde, t, col)
	elif tipo == "pregunta":  # es una letra: la tinta no escribe
		lienzo.volcar(capa)
		Iconos.dibujar(capa, tipo, donde, t, col)
	else:
		lienzo.icono(Iconos, tipo, donde, t, col)


## La red de caminos nueva: asfalto con dos rayas, tierra con una, senderos a puntos.
func _dibujar_red(lienzo, red: RedCaminos, j: Vector3, alcance: float, ppm: float, barrio: Rect2) -> void:
	for cx in range(floori((j.x - alcance) / 64.0), floori((j.x + alcance) / 64.0) + 1):
		for cz in range(floori((j.z - alcance) / 64.0), floori((j.z + alcance) / 64.0) + 1):
			for e in red.tramos_de(Vector2i(cx, cz)):
				if red.en_tunel(e):
					continue
				var q := red.puntas(e)
				var medio := (q[0] + q[1]) / 2.0
				if barrio.has_point(medio) or not descubierto.visto(medio.x, medio.y):
					continue
				var a := _a_capa(Vector3(q[0].x, 0, q[0].y))
				var b := _a_capa(Vector3(q[1].x, 0, q[1].y))
				if not _dentro(a, 2.0) or not _dentro(b, 2.0):
					continue
				var nivel := red.nivel_de(e)
				if nivel == RedCaminos.SENDERO:
					lienzo.draw_circle(a, 1.0, Estilo.TINTA)
				elif nivel == RedCaminos.TIERRA:
					lienzo.draw_line(a, b, Color(Estilo.TINTA, 0.55), 2.0, true)
				else:
					var ancho: float = RedCaminos.MEDIO[nivel] * ppm
					var n := (b - a).orthogonal().normalized() * ancho
					lienzo.draw_line(a, b, Color(0.95, 0.9, 0.78, 0.7), ancho * 2.0)
					lienzo.draw_line(a + n, b + n, Estilo.TINTA, 1.3, true)
					lienzo.draw_line(a - n, b - n, Estilo.TINTA, 1.3, true)


func _carretera(lienzo, a3: Vector3, b3: Vector3, medio: float, barrio: Rect2) -> void:
	# a trozos, solo por lo descubierto y fuera del barrio (el barrio ya tiene sus calles)
	var trozos := 24
	var n := (_a_capa(b3) - _a_capa(a3)).orthogonal().normalized()
	for i in trozos:
		var p0 := a3.lerp(b3, float(i) / trozos)
		var p1 := a3.lerp(b3, float(i + 1) / trozos)
		var pm := (p0 + p1) / 2.0
		if not _visto(pm) or barrio.has_point(Vector2(pm.x, pm.z)):
			continue
		var m0 := _a_capa(p0)
		var m1 := _a_capa(p1)
		if not _dentro(m0, 2.0) or not _dentro(m1, 2.0):
			continue
		lienzo.draw_line(m0, m1, Color(0.95, 0.9, 0.78, 0.7), medio * 2.0)
		lienzo.draw_line(m0 + n * medio, m1 + n * medio, Estilo.TINTA, 1.3, true)
		lienzo.draw_line(m0 - n * medio, m1 - n * medio, Estilo.TINTA, 1.3, true)


func _arco_recortado(lienzo, centro: Vector3, radio: float, color: Color, grosor: float) -> void:
	var anterior := Vector2.INF
	for i in 49:
		var a := i * TAU / 48.0
		var m := _a_capa(centro + Vector3(cos(a), 0, sin(a)) * radio)
		if i % 2 == 1 and _dentro(m) and anterior != Vector2.INF and _dentro(anterior):
			lienzo.draw_line(anterior, m, color, grosor)
		anterior = m


func _dibujar_aro(aro: Control) -> void:
	var c := Vector2(LADO, LADO) / 2.0
	var r := LADO / 2.0 - 2.0
	aro.draw_arc(c, r, 0.0, TAU, 96, Estilo.PAPEL_SOMBRA, 4.0, true)
	Estilo.trazo_circulo(aro, c, r, Estilo.TINTA, 2.0)
	# La N del norte, en una manchita de papel
	var arriba := c + Vector2(0, -r)
	aro.draw_circle(arriba, 9.5, Estilo.PAPEL)
	Estilo.trazo_circulo(aro, arriba, 9.5, Estilo.TINTA, 1.4)
	var f := Estilo.fuente(Estilo.FUENTE_TITULO)
	var w := f.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	aro.draw_string(f, arriba + Vector2(-w / 2.0, 5.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Estilo.TINTA_ROJA)
	# Pista: qué tecla abre el mapa grande
	var tecla := "Touchpad" if Ajustes.usando_mando else _tecla_mapa()
	var fh := Estilo.fuente(Estilo.FUENTE_HUD)
	var tam := 13
	var ancho_t := fh.get_string_size(tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var texto := "map"
	var ancho_x := fh.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var total := ancho_t + 10.0 + 5.0 + ancho_x
	var o := Vector2(c.x - total / 2.0, LADO + 14.0)
	aro.draw_rect(Rect2(o + Vector2(-6, -13), Vector2(total + 12, 18)), Estilo.MANCHA)
	var tecla_r := Rect2(o + Vector2(-2, -12), Vector2(ancho_t + 8, 16))
	aro.draw_rect(tecla_r, Estilo.TINTA_TENUE, false, 1.0)
	aro.draw_string(fh, o + Vector2(2, 0), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Estilo.TINTA_CLARA)
	aro.draw_string(fh, o + Vector2(ancho_t + 15.0, 0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Estilo.TINTA_TENUE)


func _tecla_mapa() -> String:
	if InputMap.has_action("mapa"):
		for e in InputMap.action_get_events("mapa"):
			if e is InputEventKey:
				var k: InputEventKey = e
				return OS.get_keycode_string(k.keycode if k.keycode != KEY_NONE else k.physical_keycode)
	return "J"

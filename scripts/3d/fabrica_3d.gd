extends Node3D
## LA FÁBRICA ("Riverdale Factory"): una nave de ladrillo abandonada en el bosque, al oeste del barrio.
## Patio vallado con alambrada, portón de chapa oxidada entreabierto, depósito de agua en alto,
## chimenea y claraboyas en el tejado. Dentro hay infectados (es donde empieza la historia).
## La primera vez que llegas al patio sale la viñeta de cómic "fabrica".
##
## Medidas (en metros), con el centro de la fachada en el origen y la fachada mirando al sur (+Z):

const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const ANCHO := 36.0
const FONDO := 22.0
const ALTO := 8.0
const PUERTA := 5.0  # hueco del portón
const ALTO_PUERTA := 4.6
const PATIO := 14.0  # metros de patio delante de la fachada
const INFECTADOS := 9

const Atrezo = preload("res://scripts/3d/atrezo.gd")

var mundo: Node
var tejado: Node3D  # se esconde desde arriba si estás dentro
var cuerpo: StaticBody3D
var ladrillo: Material
var oxido: Material
var hormigon: Material
var cristal_roto: StandardMaterial3D


func construir(p_mundo: Node) -> void:
	mundo = p_mundo
	add_to_group("fabricas")
	ladrillo = Atrezo.mat("ladrillo", Color(0.82, 0.62, 0.55), 0.5, true)
	oxido = Atrezo.color(Color(0.42, 0.26, 0.16), 0.9, 0.35)
	hormigon = Atrezo.mat("acera", Color(0.55, 0.55, 0.55), 0.35, true)
	cristal_roto = StandardMaterial3D.new()
	cristal_roto.albedo_color = Color(0.06, 0.08, 0.1)
	cristal_roto.roughness = 0.2
	cristal_roto.metallic = 0.4
	cuerpo = StaticBody3D.new()
	add_child(cuerpo)
	_nave()
	_portones()
	_tejado()
	_interior()
	_deposito()
	_valla()
	_letrero()


## Zona que ocupa (en coordenadas del mundo), para que no salgan árboles encima.
func zona() -> Rect2:
	var p := global_position
	return Rect2(p.x - ANCHO / 2.0 - 12, p.z - FONDO - 6, ANCHO + 24, FONDO + PATIO + 10)


## ¿Está este punto dentro de la nave?
func dentro(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < ANCHO / 2.0 and l.z < 0.0 and l.z > -FONDO


## Para la lluvia y la nieve (scripts/3d/cobijos.gd)
func a_cubierto(p: Vector3) -> bool:
	return dentro(p)


func alto_cobijo(_p: Vector3) -> float:
	return ALTO


## ¿Está en el patio (o dentro)? Para la viñeta de cómic.
func en_el_patio(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < ANCHO / 2.0 + 6 and l.z < PATIO + 1.0 and l.z > -FONDO


## Puerta del patio (por donde se entra desde el camino).
func entrada() -> Vector3:
	return to_global(Vector3(0, 0, PATIO + 2.0))


func _muro(tam: Vector3, centro: Vector3, material: Material = null) -> void:
	Atrezo.caja(self, tam, centro, material if material else ladrillo)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	forma.position = centro
	cuerpo.add_child(forma)


func _nave() -> void:
	var g := 0.45  # grosor de las paredes
	var medio := ANCHO / 2.0
	var lado := (ANCHO - PUERTA) / 2.0
	# Fachada (con el hueco del portón) y las otras tres paredes
	_muro(Vector3(lado, ALTO, g), Vector3(-medio + lado / 2.0, ALTO / 2.0, 0))
	_muro(Vector3(lado, ALTO, g), Vector3(medio - lado / 2.0, ALTO / 2.0, 0))
	_muro(Vector3(PUERTA, ALTO - ALTO_PUERTA, g), Vector3(0, ALTO_PUERTA + (ALTO - ALTO_PUERTA) / 2.0, 0))
	_muro(Vector3(ANCHO, ALTO, g), Vector3(0, ALTO / 2.0, -FONDO))
	_muro(Vector3(g, ALTO, FONDO), Vector3(-medio, ALTO / 2.0, -FONDO / 2.0))
	_muro(Vector3(g, ALTO, FONDO), Vector3(medio, ALTO / 2.0, -FONDO / 2.0))
	# Frontón escalonado sobre la fachada y cornisa
	_muro(Vector3(ANCHO * 0.55, 1.4, g), Vector3(4.0, ALTO + 0.7, 0))
	Atrezo.caja(self, Vector3(ANCHO + 0.4, 0.25, g + 0.2), Vector3(0, ALTO, 0.05), ladrillo)
	# Pilastras (columnas de ladrillo en la fachada)
	for i in 7:
		var x := -medio + i * ANCHO / 6.0
		if absf(x) > PUERTA / 2.0 + 0.4:
			Atrezo.caja(self, Vector3(0.6, ALTO, 0.25), Vector3(x, ALTO / 2.0, 0.3), ladrillo)
	# Ventanas: dos filas por fuera (cristales negros y algunos rotos) en fachada y laterales
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 7
	for fila in 2:
		var y := 2.4 + fila * 3.2
		for i in 8:
			var x := -medio + 2.2 + i * (ANCHO - 4.4) / 7.0
			if absf(x) < PUERTA / 2.0 + 1.2 and fila == 0:
				continue
			_ventana(Vector3(x, y, g / 2.0 + 0.02), 0.0, rnd)
		for i in 4:
			var z := -3.0 - i * (FONDO - 6.0) / 3.0
			_ventana(Vector3(medio + g / 2.0 + 0.02, y, z), PI / 2.0, rnd)
			_ventana(Vector3(-medio - g / 2.0 - 0.02, y, z), -PI / 2.0, rnd)
	# Suelo de hormigón por dentro
	Atrezo.caja(self, Vector3(ANCHO, 0.06, FONDO), Vector3(0, 0.0, -FONDO / 2.0), hormigon)
	# Chimenea
	var chimenea := Atrezo.cilindro(self, 0.7, 0.95, 16.0, Vector3(medio - 3.0, 8.0, -FONDO - 2.0), ladrillo, Vector3.ZERO, 14)
	chimenea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.95
	cil.height = 16.0
	forma.shape = cil
	forma.position = Vector3(medio - 3.0, 8.0, -FONDO - 2.0)
	cuerpo.add_child(forma)


func _ventana(pos: Vector3, giro: float, rnd: RandomNumberGenerator) -> void:
	var v := Node3D.new()
	v.position = pos
	v.rotation.y = giro
	add_child(v)
	var gris := Atrezo.color(Color(0.18, 0.17, 0.16), 0.8)
	Atrezo.caja(v, Vector3(2.0, 2.2, 0.06), Vector3.ZERO, gris)  # marco
	# Cuadritos de cristal (algunos rotos: se ve oscuro detrás)
	for fy in 4:
		for fx in 4:
			if rnd.randf() < 0.25:
				continue  # roto: no hay cristal
			var c := Atrezo.caja(v, Vector3(0.42, 0.48, 0.03), Vector3(-0.69 + fx * 0.46, -0.78 + fy * 0.52, 0.03), cristal_roto)
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Atrezo.caja(v, Vector3(2.2, 0.12, 0.2), Vector3(0, -1.15, 0.08), ladrillo)  # alféizar


func _portones() -> void:
	# Dos hojas de chapa oxidada correderas, entreabiertas
	for datos in [[-2.15, -0.06], [2.45, 0.04]]:
		var hoja := Node3D.new()
		hoja.position = Vector3(datos[0], ALTO_PUERTA / 2.0, 0.42)
		hoja.rotation.y = datos[1]
		add_child(hoja)
		Atrezo.caja(hoja, Vector3(2.7, ALTO_PUERTA, 0.08), Vector3.ZERO, oxido)
		for y in [-1.6, 0.0, 1.6]:
			Atrezo.caja(hoja, Vector3(2.7, 0.12, 0.05), Vector3(0, y, 0.06), Atrezo.color(Color(0.33, 0.2, 0.13), 0.9, 0.4))
		Atrezo.caja(hoja, Vector3(0.08, ALTO_PUERTA - 0.4, 0.05), Vector3(0, 0, 0.06), Atrezo.color(Color(0.33, 0.2, 0.13), 0.9, 0.4))
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(2.7, ALTO_PUERTA, 0.15)
		forma.shape = caja
		forma.position = hoja.position
		forma.rotation = hoja.rotation
		cuerpo.add_child(forma)
	# Riel del portón
	Atrezo.caja(self, Vector3(PUERTA + 4.0, 0.12, 0.12), Vector3(0.2, ALTO_PUERTA + 0.1, 0.45), Atrezo.color(Color(0.2, 0.2, 0.2), 0.6, 0.6))


func _tejado() -> void:
	tejado = Node3D.new()
	add_child(tejado)
	var chapa := Atrezo.color(Color(0.3, 0.29, 0.28), 0.85, 0.3)
	Atrezo.caja(tejado, Vector3(ANCHO + 0.6, 0.25, FONDO + 0.6), Vector3(0, ALTO + 0.12, -FONDO / 2.0), chapa)
	# Claraboyas en diente de sierra (por donde entra la luz)
	var luz_claraboya := StandardMaterial3D.new()
	luz_claraboya.albedo_color = Color(0.55, 0.65, 0.72, 0.6)
	luz_claraboya.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	luz_claraboya.roughness = 0.1
	for i in 4:
		var z := -3.5 - i * 5.0
		var diente := Atrezo.caja(tejado, Vector3(ANCHO - 2.0, 1.4, 0.15), Vector3(0, ALTO + 0.9, z), chapa, Vector3(-0.5, 0, 0))
		diente.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		Atrezo.caja(tejado, Vector3(ANCHO - 3.0, 0.05, 1.6), Vector3(0, ALTO + 0.3, z - 0.9), luz_claraboya)
	# Luz que entra por las claraboyas (se ve el haz con la niebla)
	for i in 3:
		var foco := SpotLight3D.new()
		foco.position = Vector3(-9.0 + i * 9.0, ALTO - 0.2, -8.0 - (i % 2) * 5.0)
		foco.rotation.x = -PI / 2.0 + 0.25
		foco.spot_range = 12.0
		foco.spot_angle = 22.0
		foco.light_energy = 2.2
		foco.light_color = Color(0.72, 0.82, 1.0)
		foco.light_volumetric_fog_energy = 3.0
		foco.shadow_enabled = false
		add_child(foco)


func _interior() -> void:
	var hierro := Atrezo.color(Color(0.25, 0.25, 0.27), 0.6, 0.6)
	# Pilares de hierro
	for fila in 2:
		for i in 5:
			var x := -ANCHO / 2.0 + 6.0 + i * 6.0
			var z := -7.0 - fila * 8.0
			_muro(Vector3(0.35, ALTO, 0.35), Vector3(x, ALTO / 2.0, z), hierro)
	# Pasarela al fondo
	_muro(Vector3(ANCHO - 2.0, 0.15, 1.6), Vector3(0, 3.6, -FONDO + 1.2), hierro)
	for i in 12:
		Atrezo.caja(self, Vector3(0.05, 1.0, 0.05), Vector3(-ANCHO / 2.0 + 1.5 + i * 3.0, 4.15, -FONDO + 2.0), hierro)
	Atrezo.caja(self, Vector3(ANCHO - 2.0, 0.05, 0.05), Vector3(0, 4.65, -FONDO + 2.0), hierro)
	# Máquinas viejas, cajas y bidones
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 21
	for i in 6:
		var p := Vector3(rnd.randf_range(-ANCHO / 2.0 + 3, ANCHO / 2.0 - 3), 0, rnd.randf_range(-FONDO + 4, -4))
		if absf(p.x) < 4.0 and p.z > -9.0:
			continue  # el pasillo del portón libre
		var tam := Vector3(rnd.randf_range(1.5, 3.2), rnd.randf_range(1.0, 2.2), rnd.randf_range(1.2, 2.2))
		_muro(tam, p + Vector3(0, tam.y / 2.0, 0), Atrezo.color(Color(0.3, 0.33, 0.3).lerp(Color(0.4, 0.25, 0.15), rnd.randf()), 0.8, 0.5))
	for i in 5:
		Atrezo.barril(self, Vector3(rnd.randf_range(-ANCHO / 2.0 + 2, ANCHO / 2.0 - 2), 0, rnd.randf_range(-FONDO + 2, -2)), i)


func _deposito() -> void:
	var p := Vector3(ANCHO / 2.0 + 4.5, 0, -6.0)
	var hierro := Atrezo.color(Color(0.22, 0.2, 0.18), 0.8, 0.5)
	var madera := Atrezo.color(Color(0.36, 0.26, 0.18), 0.95)
	for dx in [-1.6, 1.6]:
		for dz in [-1.6, 1.6]:
			Atrezo.cilindro(self, 0.12, 0.16, 12.0, p + Vector3(dx, 6.0, dz), hierro, Vector3.ZERO, 8)
	for y in [4.0, 8.0]:
		Atrezo.caja(self, Vector3(3.4, 0.12, 0.12), p + Vector3(0, y, -1.6), hierro)
		Atrezo.caja(self, Vector3(3.4, 0.12, 0.12), p + Vector3(0, y, 1.6), hierro)
	Atrezo.cilindro(self, 2.3, 2.3, 4.0, p + Vector3(0, 14.0, 0), madera, Vector3.ZERO, 20)
	Atrezo.cilindro(self, 0.0, 2.6, 1.4, p + Vector3(0, 16.7, 0), hierro, Vector3.ZERO, 20)
	for y in [12.6, 15.2]:
		Atrezo.cilindro(self, 2.33, 2.33, 0.12, p + Vector3(0, y, 0), hierro, Vector3.ZERO, 20)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(3.6, 12, 3.6)
	forma.shape = caja
	forma.position = p + Vector3(0, 6, 0)
	cuerpo.add_child(forma)


## Alambrada alrededor del patio, con postes y alambre de espino arriba. Hueco de entrada en el sur.
func _valla() -> void:
	var malla := _textura_alambrada()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = malla
	mat.albedo_color = Color(0.55, 0.55, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.6, 0.6, 0.6)
	var poste := Atrezo.color(Color(0.35, 0.35, 0.36), 0.6, 0.6)
	var x0 := -ANCHO / 2.0 - 6.0
	var x1 := ANCHO / 2.0 + 6.0
	var z1 := PATIO
	var tramos := [[Vector3(x0, 0, 0), Vector3(x0, 0, z1)], [Vector3(x1, 0, 0), Vector3(x1, 0, z1)],
		[Vector3(x0, 0, z1), Vector3(-3.0, 0, z1)], [Vector3(3.0, 0, z1), Vector3(x1, 0, z1)]]
	for t in tramos:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var largo := a.distance_to(b)
		var centro := (a + b) / 2.0
		var giro := atan2(b.x - a.x, b.z - a.z) - PI / 2.0
		var panel := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(largo, 2.4)
		panel.mesh = quad
		panel.material_override = mat
		panel.position = centro + Vector3(0, 1.2, 0)
		panel.rotation.y = giro
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(panel)
		var n := int(largo / 3.0) + 1
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			Atrezo.cilindro(self, 0.04, 0.04, 2.8, p + Vector3(0, 1.4, 0), poste, Vector3.ZERO, 6)
		for k in 3:  # alambre de espino (más fino se corta a trozos desde lejos)
			var hilo := Atrezo.cilindro(self, 0.026, 0.026, largo, centro + Vector3(0, 2.5 + k * 0.12, 0), poste, Vector3(0, giro, PI / 2.0), 4)
			hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(largo, 3.0, 0.2)
		forma.shape = caja
		forma.position = centro + Vector3(0, 1.5, 0)
		forma.rotation.y = giro
		cuerpo.add_child(forma)
	# Patio de tierra
	var manto := Manto.de(self)
	manto.rect(Manto.TIERRA, Rect2(x0 + 1.0, -2.0, x1 - x0 - 2.0, z1 + 1.0), 5.0)
	manto.tramo(Manto.TIERRA, Vector2(0, z1 - 3.0), Vector2(0, z1 + 5.0), 3.0)
	manto.tender_en(mundo, self, 0.012)


func _textura_alambrada() -> Texture2D:
	var tam := 64
	var img := Image.create(tam, tam, true, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in tam:
		for grosor in 2:
			var a := (i + grosor) % tam
			img.set_pixel(a, i, Color(0.8, 0.8, 0.8, 1))
			img.set_pixel(tam - 1 - a, i, Color(0.8, 0.8, 0.8, 1))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _letrero() -> void:
	var letras := Label3D.new()
	letras.text = "RIVERDALE\nFACTORY"
	letras.font = load("res://assets/fuentes/Pocalipto-Oeste.ttf")
	letras.font_size = 170
	letras.pixel_size = 0.009
	letras.modulate = Color(0.86, 0.8, 0.72)
	letras.outline_size = 0
	letras.line_spacing = -20
	letras.position = Vector3(5.5, 6.1, 0.26)
	letras.shaded = true
	letras.double_sided = false
	add_child(letras)


## Sitios dentro de la nave donde hay sacos de cemento (junto a las máquinas del fondo).
func sitios_cemento() -> Array:
	return [to_global(Vector3(-ANCHO / 2.0 + 3.0, 0.05, -FONDO + 3.5)), to_global(Vector3(ANCHO / 2.0 - 3.5, 0.05, -FONDO + 4.0)),
		to_global(Vector3(-6.0, 0.05, -12.0))]


## Infectados dentro de la nave (los crea el mundo al empezar una partida nueva).
func crear_infectados() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 5
	for i in INFECTADOS:
		var p := to_global(Vector3(rnd.randf_range(-ANCHO / 2.0 + 3, ANCHO / 2.0 - 3), 0, rnd.randf_range(-FONDO + 3, -6)))
		mundo.crear_enemigo(p)


func _process(delta: float) -> void:
	# Desde arriba, si estás dentro, el tejado se desvanece para ver la nave
	if mundo and mundo.jugador and tejado:
		CorteCamara.fundir(tejado, mundo.primera_persona or not dentro(mundo.jugador.global_position), delta, mundo.camara_arriba.nueva and mundo.camara_arriba.con_fundido)

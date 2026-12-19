extends StaticBody3D
## Una pieza construida por el jugador (valla, muro...), que ocupa una casilla.
## Los datos de cada pieza están en datos/construcciones.gd.
## "a_lo_largo_x" = true si va de izquierda a derecha; false si va de arriba abajo.
## Los infectados la golpean (recibir_dano) hasta romperla; se repara en el modo construcción.

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const DatosConstrucciones = preload("res://datos/construcciones.gd")

var pieza := ""
var casilla := Vector2i.ZERO
var a_lo_largo_x := true
var salud := 0.0
var salud_max := 0.0
var roto := false
var mundo: Node3D  # lo pone el mundo
var dibujo: Node3D  # todo lo que se ve (tiembla al recibir un golpe)
var barra: Node3D  # barrita de vida
var nivel := 0.0  # altura del suelo: 0 = superficie; negativo = en el búnker
var abierta := false  # solo las puertas
var hoja: Node3D  # la hoja de la puerta (gira al abrir)
var forma: CollisionShape3D
var fuego: OmniLight3D  # solo la hoguera
var foco: OmniLight3D  # solo la lámpara de obra
var cristal_foco: StandardMaterial3D
var _espera_pinchos := 0.0
var _tiempo := 0.0


func configurar(p_pieza: String, p_casilla: Vector2i, p_a_lo_largo_x: bool, p_nivel := 0.0) -> void:
	pieza = p_pieza
	casilla = p_casilla
	a_lo_largo_x = p_a_lo_largo_x
	nivel = p_nivel
	position = Vector3(casilla.x + 0.5, nivel, casilla.y + 0.5)
	rotation.y = 0.0 if a_lo_largo_x else PI / 2.0


func _ready() -> void:
	add_to_group("construcciones")
	var datos: Dictionary = DatosConstrucciones.PIEZAS[pieza]
	if datos.get("saltable", false):
		add_to_group("valla")  # el jugador puede saltarla con Espacio
	if datos.has("accion"):
		add_to_group("interactuables")  # se usa con E (por ejemplo, la mesa de trabajo)
	salud_max = datos["vida"]
	if salud <= 0.0:
		salud = salud_max
	dibujo = Node3D.new()
	add_child(dibujo)
	var en_ventana: bool = mundo != null and mundo.ventana_en(casilla) != null
	dibujar(dibujo, pieza, null, casilla.x * 31 + casilla.y * 17, en_ventana)
	barra = Node3D.new()
	barra.set_script(load("res://scripts/3d/barra_vida_3d.gd"))
	add_child(barra)
	_actualizar_barra.call_deferred()
	forma = CollisionShape3D.new()
	var caja := BoxShape3D.new()
	var alto: float = datos["alto"]
	caja.size = Vector3(1.0, alto, datos.get("fondo", 0.14))
	forma.shape = caja
	forma.position.y = alto / 2.0
	add_child(forma)
	if datos.get("sin_choque", false):
		collision_layer = 0  # se pisa (suelo, pinchos, trampilla)
	if es_puerta():
		hoja = dibujo.get_node_or_null("Hoja")
	if pieza == "lampara":
		foco = OmniLight3D.new()
		foco.position = Vector3(0, 1.62, -0.12)
		foco.omni_range = 9.0
		foco.light_color = Color(1.0, 0.93, 0.8)
		foco.light_energy = 2.0
		foco.shadow_enabled = true
		Atrezo.luz_cercana(foco)
		add_child(foco)
		var cristal := dibujo.find_child("CristalFoco", true, false) as MeshInstance3D
		if cristal:
			cristal_foco = (cristal.material_override as StandardMaterial3D).duplicate()
			cristal.material_override = cristal_foco
		_poner_lampara()
	if pieza == "hoguera":
		fuego = OmniLight3D.new()
		fuego.position = Vector3(0, 0.6, 0)
		fuego.omni_range = 7.0
		fuego.light_color = Color(1.0, 0.6, 0.25)
		fuego.light_energy = 2.2
		fuego.shadow_enabled = true
		Atrezo.luz_cercana(fuego)
		add_child(fuego)
		var llamas := CPUParticles3D.new()
		llamas.amount = 26
		llamas.lifetime = 0.7
		llamas.position = Vector3(0, 0.2, 0)
		llamas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		llamas.emission_sphere_radius = 0.12
		llamas.direction = Vector3.UP
		llamas.spread = 12.0
		llamas.gravity = Vector3(0, 1.5, 0)
		llamas.initial_velocity_min = 0.3
		llamas.initial_velocity_max = 0.7
		llamas.scale_amount_min = 0.6
		llamas.scale_amount_max = 1.2
		var quad := QuadMesh.new()
		quad.size = Vector2(0.18, 0.26)
		var m := StandardMaterial3D.new()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		quad.material = m
		llamas.mesh = quad
		var rampa := Gradient.new()
		rampa.set_color(0, Color(1.0, 0.85, 0.3, 1.0))
		rampa.add_point(0.5, Color(1.0, 0.4, 0.1, 0.8))
		rampa.set_color(rampa.get_point_count() - 1, Color(0.3, 0.1, 0.05, 0.0))
		llamas.color_ramp = rampa
		add_child(llamas)


func es_puerta() -> bool:
	return pieza == "puerta" or pieza == "puerta_blindada"


## La lámpara: "abierta" = apagada (así las nuevas salen encendidas).
func _poner_lampara() -> void:
	if foco:
		foco.visible = not abierta
	if cristal_foco:
		cristal_foco.emission_energy_multiplier = 0.0 if abierta else 4.0


## ¿Corta el paso a los infectados? (las puertas abiertas, el suelo o los pinchos, no)
func bloquea() -> bool:
	if es_puerta() and abierta:
		return false
	return DatosConstrucciones.PIEZAS[pieza].get("bloquea", true)


func _process(delta: float) -> void:
	_tiempo += delta
	if fuego:
		fuego.light_energy = 2.0 + sin(_tiempo * 11.0) * 0.25 + sin(_tiempo * 23.0) * 0.15
	if hoja:
		hoja.rotation.y = lerp_angle(hoja.rotation.y, -1.6 if abierta else 0.0, 1.0 - exp(-10.0 * delta))
	# En el búnker, desde arriba, las piezas altas se ven bajitas (como una maqueta) para ver dentro
	if nivel < -1.0 and mundo:
		var alta: bool = DatosConstrucciones.PIEZAS[pieza]["alto"] > 1.2
		var objetivo := 1.0 if mundo.vista_interior() or not alta else 0.35
		if absf(dibujo.scale.y - objetivo) > 0.001:
			dibujo.scale.y = objetivo


func _physics_process(delta: float) -> void:
	if pieza != "pinchos" or roto:
		return
	_espera_pinchos -= delta
	if _espera_pinchos > 0.0:
		return
	_espera_pinchos = 0.4
	for e in get_tree().get_nodes_in_group("enemigos"):
		var d := Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z)
		if d.length() < 0.65 and absf(e.global_position.y - global_position.y) < 1.0:
			e.recibir_golpe(14.0, global_position)
			if is_instance_valid(e):
				e.velocity *= 0.3  # se queda enganchado
			recibir_dano(5.0)
			if roto:
				return


func texto_accion() -> String:
	if es_puerta():
		return "cerrar la puerta" if abierta else "abrir la puerta"
	if pieza == "lampara":
		return "encender la lámpara" if abierta else "apagar la lámpara"
	return DatosConstrucciones.PIEZAS[pieza].get("accion", "")


func usar(principal) -> void:
	match pieza:
		"mesa":
			principal.abrir_inventario(true)
		"puerta", "puerta_blindada":
			abierta = not abierta
			forma.disabled = abierta
			principal.actualizar_paso(casilla)
		"lampara":
			abierta = not abierta
			_poner_lampara()
		"cama":
			principal.dormir()
		"escotilla":
			principal.bunker.bajar(self)


func _actualizar_barra() -> void:
	barra.poner(salud / salud_max, global_position + Vector3(0, DatosConstrucciones.PIEZAS[pieza]["alto"] + 0.35, 0))


## Un infectado la golpea. Tiembla, saltan astillas y, si se queda sin vida, se rompe.
func recibir_dano(cantidad: float) -> void:
	if roto:
		return
	salud -= cantidad
	astillas(get_parent(), global_position + Vector3(0, 0.7, 0))
	var t := create_tween()
	t.tween_property(dibujo, "position:z", 0.06, 0.05)
	t.tween_property(dibujo, "position:z", -0.04, 0.06)
	t.tween_property(dibujo, "position:z", 0.0, 0.08)
	_actualizar_barra()
	if salud <= 0.0:
		roto = true
		mundo.construccion_rota(self)


## Repara la pieza del todo.
func reparar() -> void:
	salud = salud_max
	_actualizar_barra()


func danada() -> bool:
	return salud < salud_max - 0.01


## Trocitos de madera que saltan al golpear (se borran solos).
static func astillas(padre: Node, pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 10
	p.lifetime = 0.7
	p.explosiveness = 0.95
	var malla := BoxMesh.new()
	malla.size = Vector3(0.06, 0.02, 0.02)
	p.mesh = malla
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.45, 0.28)
	p.material_override = m
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -9.8, 0)
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.position = pos
	padre.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Caja con aristas vivas (para el hormigón: así las piezas pegadas forman una pared continua).
static func _bloque(padre: Node3D, tam: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = material
	mi.position = pos
	padre.add_child(mi)
	return mi


## Madera con un tono un poco distinto en cada tabla (si no, parecen todas recortadas de lo mismo).
static func _tabla(rnd: RandomNumberGenerator, material: Material, clara := true) -> Material:
	if material:
		return material
	var tonos := [Color(0.95, 0.84, 0.68), Color(0.88, 0.76, 0.6), Color(1.0, 0.9, 0.74), Color(0.82, 0.7, 0.55)] if clara \
		else [Color(0.62, 0.52, 0.42), Color(0.56, 0.46, 0.37), Color(0.68, 0.57, 0.45)]
	return Atrezo.mat("madera_mueble", tonos[rnd.randi() % tonos.size()], 2.0)


## Dibuja la pieza dentro de "padre", a lo largo del eje X.
## Si se da "material", todas las partes lo usan (para la vista previa transparente).
static func dibujar(padre: Node3D, p_pieza: String, material: Material = null, semilla := 0, en_ventana := false) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var oscura: Material = material if material else Atrezo.mat("madera_mueble", Color(0.62, 0.52, 0.42), 2.0)
	var metal: Material = material if material else Atrezo.color(Color(0.55, 0.55, 0.58), 0.5, 0.6)
	var hierro: Material = material if material else Atrezo.color(Color(0.2, 0.2, 0.21), 0.55, 0.7)
	var hormigon: Material = material if material else Atrezo.mat("hormigon", Color(0.95, 0.95, 0.93), 0.5, true)
	var chapa_ox: Material = material if material else Atrezo.mat("chapa_oxidada", Color.WHITE, 0.9, true)
	match p_pieza:
		"valla":
			# Tres postes con la punta en pico y dos tablas clavadas (cada una de un tono)
			for x in [-0.44, 0.0, 0.44]:
				Atrezo.caja(padre, Vector3(0.09, 1.02, 0.09), Vector3(x, 0.51, 0), oscura)
				Atrezo.cilindro(padre, 0.0, 0.064, 0.12, Vector3(x, 1.08, 0), oscura, Vector3(0, PI / 4, 0), 4)
			for altura in [0.38, 0.82]:
				var tabla := Atrezo.caja(padre, Vector3(1.04, 0.13, 0.035), Vector3(rnd.randf_range(-0.02, 0.02), altura, 0.06), _tabla(rnd, material))
				tabla.rotation.z = rnd.randf_range(-0.035, 0.035)
				for x in [-0.44, 0.0, 0.44]:  # cabezas de los clavos
					Atrezo.cilindro(padre, 0.011, 0.011, 0.012, Vector3(x, altura + tabla.rotation.z * x, 0.082), hierro, Vector3(PI / 2, 0, 0), 6)
		"mesa":
			# Tablero, cuatro patas, una balda abajo y herramientas encima
			Atrezo.caja(padre, Vector3(1.0, 0.07, 0.7), Vector3(0, 0.9, 0), _tabla(rnd, material))
			for x in [-0.44, 0.44]:
				for z in [-0.29, 0.29]:
					Atrezo.caja(padre, Vector3(0.08, 0.87, 0.08), Vector3(x, 0.435, z), oscura)
			Atrezo.caja(padre, Vector3(0.9, 0.04, 0.58), Vector3(0, 0.22, 0), oscura)
			Atrezo.caja(padre, Vector3(0.3, 0.12, 0.2), Vector3(0.3, 0.3, 0.05), oscura)  # caja de madera en la balda
			# Martillo
			Atrezo.caja(padre, Vector3(0.28, 0.03, 0.03), Vector3(-0.2, 0.95, 0.12), oscura, Vector3(0, 0.4, 0))
			Atrezo.caja(padre, Vector3(0.05, 0.05, 0.1), Vector3(-0.07, 0.96, 0.18), metal, Vector3(0, 0.4, 0))
			# Sierra
			Atrezo.caja(padre, Vector3(0.36, 0.01, 0.1), Vector3(0.18, 0.94, -0.12), metal, Vector3(0, -0.2, 0))
			Atrezo.caja(padre, Vector3(0.08, 0.04, 0.09), Vector3(0.02, 0.955, -0.09), oscura, Vector3(0, -0.2, 0))
			# Tornillo de banco
			Atrezo.caja(padre, Vector3(0.12, 0.1, 0.12), Vector3(0.42, 0.98, 0.25), hierro)
			# Clavos sueltos
			for i in 4:
				Atrezo.caja(padre, Vector3(0.03, 0.006, 0.006), Vector3(rnd.randf_range(-0.3, 0.2), 0.94, rnd.randf_range(-0.25, 0.0)), metal, Vector3(0, rnd.randf() * PI, 0))
		"barricada":
			# Tres tablas clavadas de lado a lado, por las dos caras de la puerta
			var alturas: Array = [0.95, 1.18, 1.41] if en_ventana else [0.4, 0.85, 1.3]  # en una ventana, tapan el hueco del cristal
			for lado in [-1.0, 1.0]:
				for i in 3:
					var altura: float = alturas[i]
					var tabla := Atrezo.caja(padre, Vector3(1.12, 0.15, 0.04), Vector3(0, altura, lado * 0.16), _tabla(rnd, material, i != 1))
					tabla.rotation.z = rnd.randf_range(-0.16, 0.16)
					for x in [-0.42, 0.42]:
						Atrezo.caja(padre, Vector3(0.02, 0.02, 0.01), Vector3(x, altura + tabla.rotation.z * x, lado * 0.185), hierro)
		"chapa":
			# Postes de hierro y planchas de chapa ondulada oxidada, solapadas y atornilladas
			for x in [-0.46, 0.46]:
				Atrezo.caja(padre, Vector3(0.08, 2.1, 0.08), Vector3(x, 1.05, -0.05), hierro)
			for y in [0.5, 1.6]:
				Atrezo.caja(padre, Vector3(1.0, 0.06, 0.05), Vector3(0, y, -0.06), hierro)  # travesaños
			for i in 3:
				var c := Atrezo.caja(padre, Vector3(1.0, 0.74, 0.025), Vector3(rnd.randf_range(-0.02, 0.02), 0.37 + i * 0.66, 0.006 * (i % 2)), chapa_ox)
				c.rotation.z = rnd.randf_range(-0.025, 0.025)
				for x in [-0.42, -0.14, 0.14, 0.42]:
					Atrezo.cilindro(padre, 0.012, 0.012, 0.012, Vector3(x, 0.37 + i * 0.66 + 0.3, 0.025), metal, Vector3(PI / 2, 0, 0), 6)
		"hormigon":
			# Pared de hormigón que ocupa la casilla entera, con un zócalo más oscuro abajo
			_bloque(padre, Vector3(1.0, 2.6, 1.0), Vector3(0, 1.3, 0), hormigon)
			var zocalo: Material = material if material else Atrezo.mat("hormigon", Color(0.7, 0.7, 0.68), 0.5, true)
			_bloque(padre, Vector3(1.006, 0.12, 1.006), Vector3(0, 0.06, 0), zocalo)
		"puerta_blindada":
			# Marco de hormigón (del grosor de la pared) y hoja de acero pintada con mirilla
			_bloque(padre, Vector3(0.12, 2.6, 1.0), Vector3(-0.44, 1.3, 0), hormigon)
			_bloque(padre, Vector3(0.12, 2.6, 1.0), Vector3(0.44, 1.3, 0), hormigon)
			_bloque(padre, Vector3(0.76, 0.3, 1.0), Vector3(0, 2.45, 0), hormigon)
			Atrezo.caja(padre, Vector3(0.8, 0.05, 0.2), Vector3(0, 0.025, 0), hierro)  # umbral
			var pintada: Material = material if material else Atrezo.mat("metal_pintado", Color.WHITE, 1.0)
			var bisagra := Node3D.new()
			bisagra.name = "Hoja"
			bisagra.position = Vector3(-0.38, 0, 0)
			padre.add_child(bisagra)
			Atrezo.caja(bisagra, Vector3(0.76, 2.26, 0.07), Vector3(0.38, 1.15, 0), pintada)
			for lado in [-1.0, 1.0]:
				# Refuerzos, remaches, manilla y mirilla por las dos caras
				for y in [0.45, 1.15, 1.85]:
					Atrezo.caja(bisagra, Vector3(0.68, 0.08, 0.02), Vector3(0.38, y, lado * 0.045), pintada)
					for x in [0.08, 0.68]:
						Atrezo.cilindro(bisagra, 0.012, 0.012, 0.012, Vector3(x, y, lado * 0.056), metal, Vector3(PI / 2, 0, 0), 6)
				Atrezo.caja(bisagra, Vector3(0.04, 0.2, 0.04), Vector3(0.66, 1.05, lado * 0.065), metal)
				Atrezo.caja(bisagra, Vector3(0.2, 0.06, 0.02), Vector3(0.38, 1.62, lado * 0.045), hierro)
			for y in [0.3, 2.0]:
				Atrezo.cilindro(bisagra, 0.025, 0.025, 0.14, Vector3(0.0, y, 0), hierro, Vector3.ZERO, 8)
		"puerta":
			# Marco de postes y dintel; la hoja de tablas gira sobre la bisagra de la izquierda
			for x in [-0.47, 0.47]:
				Atrezo.caja(padre, Vector3(0.08, 2.05, 0.12), Vector3(x, 1.02, 0), oscura)
			Atrezo.caja(padre, Vector3(1.02, 0.1, 0.12), Vector3(0, 2.0, 0), oscura)
			var bisagra := Node3D.new()
			bisagra.name = "Hoja"
			bisagra.position = Vector3(-0.42, 0, 0)
			padre.add_child(bisagra)
			for i in 5:
				Atrezo.caja(bisagra, Vector3(0.16, 1.9, 0.04), Vector3(0.09 + i * 0.17, 0.97, 0), _tabla(rnd, material))
			for y in [0.4, 1.5]:
				Atrezo.caja(bisagra, Vector3(0.84, 0.12, 0.03), Vector3(0.42, y, 0.035), oscura)
			Atrezo.caja(bisagra, Vector3(0.84, 0.1, 0.03), Vector3(0.42, 0.95, 0.035), oscura, Vector3(0, 0, 0.95))
			Atrezo.caja(bisagra, Vector3(0.05, 0.12, 0.04), Vector3(0.75, 1.0, 0.06), metal)
			for y in [0.25, 1.65]:
				Atrezo.caja(bisagra, Vector3(0.18, 0.04, 0.015), Vector3(0.09, y, 0.03), hierro)  # bisagras
		"pinchos":
			# Estacas afiladas clavadas en dos travesaños, inclinadas hacia fuera
			for z in [-0.25, 0.25]:
				Atrezo.caja(padre, Vector3(1.0, 0.08, 0.08), Vector3(0, 0.06, z), oscura)
			for i in 5:
				for lado in [-1.0, 1.0]:
					var e := Atrezo.cilindro(padre, 0.0, 0.035, 0.5, Vector3(-0.4 + i * 0.2, 0.22, lado * 0.18), _tabla(rnd, material), Vector3(lado * 0.45, 0, rnd.randf_range(-0.1, 0.1)), 6)
					e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		"suelo":
			for i in 5:
				var tabla := Atrezo.caja(padre, Vector3(1.0, 0.04, 0.19), Vector3(0, 0.025, -0.4 + i * 0.2), _tabla(rnd, material, i % 2 == 0))
				tabla.rotation.y = rnd.randf_range(-0.01, 0.01)
				for x in [-0.45, 0.45]:
					Atrezo.caja(padre, Vector3(0.015, 0.01, 0.015), Vector3(x, 0.05, -0.4 + i * 0.2), hierro)
		"suelo_hormigon":
			_bloque(padre, Vector3(1.0, 0.06, 1.0), Vector3(0, 0.03, 0), hormigon)
		"revestir":
			# Solo se ve en transparente: la casilla que se va a revestir
			_bloque(padre, Vector3(0.98, 0.04, 0.98), Vector3(0, 0.02, 0), hormigon)
		"techo":
			for x in [-0.45, 0.45]:
				for z in [-0.45, 0.45]:
					Atrezo.caja(padre, Vector3(0.08, 2.4, 0.08), Vector3(x, 1.2, z), oscura)
			for z in [-0.45, 0.45]:
				Atrezo.caja(padre, Vector3(1.0, 0.08, 0.08), Vector3(0, 2.38 - z * 0.08, z), oscura)
			Atrezo.caja(padre, Vector3(1.15, 0.03, 1.15), Vector3(0, 2.45, 0), chapa_ox, Vector3(0.08, 0, 0))
		"hoguera":
			# Piedras en círculo y troncos cruzados
			var piedra: Material = material if material else Atrezo.color(Color(0.42, 0.41, 0.39), 0.95)
			for k in 9:
				var a := k * TAU / 9.0
				Atrezo.esfera(padre, 0.09, Vector3(cos(a) * 0.32, 0.06, sin(a) * 0.32), piedra, Vector3(1.2, 0.8 + rnd.randf() * 0.3, 1.0))
			for k in 4:
				var tronco := Atrezo.cilindro(padre, 0.04, 0.05, 0.55, Vector3(0, 0.15, 0), oscura, Vector3(0.9, k * PI / 4.0, 0), 8)
				tronco.position += Vector3(cos(k * PI / 4.0), 0, -sin(k * PI / 4.0)) * 0.02
			var brasas: Material = material if material else Atrezo.color(Color(0.9, 0.35, 0.1), 0.6)
			if not material:
				brasas = brasas.duplicate()
				brasas.emission_enabled = true
				brasas.emission = Color(1.0, 0.4, 0.1)
				brasas.emission_energy_multiplier = 2.0
			Atrezo.esfera(padre, 0.12, Vector3(0, 0.05, 0), brasas, Vector3(1.4, 0.4, 1.4))
		"lampara":
			# Foco de obra en un trípode
			for k in 3:
				var a := k * TAU / 3.0
				var pata := Atrezo.cilindro(padre, 0.012, 0.012, 0.95, Vector3(cos(a) * 0.17, 0.44, sin(a) * 0.17), hierro, Vector3.ZERO, 6)
				pata.rotation = Vector3(sin(a) * -0.38, 0, cos(a) * 0.38)
			Atrezo.cilindro(padre, 0.016, 0.016, 0.8, Vector3(0, 1.2, 0), hierro, Vector3.ZERO, 6)
			var amarillo: Material = material if material else Atrezo.color(Color(0.85, 0.65, 0.1), 0.5, 0.3)
			Atrezo.caja(padre, Vector3(0.26, 0.2, 0.12), Vector3(0, 1.62, 0.0), amarillo, Vector3(-0.3, 0, 0))
			var cristal: Material = material
			if not material:
				var c := StandardMaterial3D.new()
				c.albedo_color = Color(1, 0.97, 0.85)
				c.emission_enabled = true
				c.emission = Color(1, 0.93, 0.75)
				c.emission_energy_multiplier = 4.0
				cristal = c
			var cara := Atrezo.caja(padre, Vector3(0.21, 0.15, 0.02), Vector3(0, 1.64, -0.065), cristal, Vector3(-0.3, 0, 0))
			cara.name = "CristalFoco"
		"cama":
			# Catre de madera con colchoneta, almohada y una manta arrugada
			var tela: Material = material if material else Atrezo.mat("tela", Color(0.5, 0.55, 0.4), 1.0)
			var manta: Material = material if material else Atrezo.mat("tela", Color(0.75, 0.32, 0.26), 1.0)
			for x in [-0.45, 0.45]:
				for z in [-0.4, 0.4]:
					Atrezo.caja(padre, Vector3(0.05, 0.3, 0.05), Vector3(x, 0.15, z), oscura)
			Atrezo.caja(padre, Vector3(1.0, 0.06, 0.88), Vector3(0, 0.3, 0), oscura)
			Atrezo.caja(padre, Vector3(0.96, 0.1, 0.82), Vector3(0, 0.38, 0), tela)
			Atrezo.caja(padre, Vector3(0.55, 0.06, 0.84), Vector3(0.18, 0.45, 0), manta, Vector3(0, 0, 0.05))
			Atrezo.caja(padre, Vector3(0.22, 0.1, 0.5), Vector3(-0.36, 0.47, 0), tela)
		"escotilla":
			# Marco de tablas y trampilla de chapa con asa
			for z in [-0.48, 0.48]:
				Atrezo.caja(padre, Vector3(1.0, 0.14, 0.08), Vector3(0, 0.07, z), oscura)
			for x in [-0.48, 0.48]:
				Atrezo.caja(padre, Vector3(0.08, 0.14, 1.0), Vector3(x, 0.07, 0), oscura)
			Atrezo.caja(padre, Vector3(0.86, 0.04, 0.86), Vector3(0, 0.12, 0), chapa_ox)
			Atrezo.cilindro(padre, 0.025, 0.025, 0.25, Vector3(0, 0.16, 0.2), metal, Vector3(0, 0, PI / 2), 8)
			for k in 4:
				Atrezo.caja(padre, Vector3(0.03, 0.02, 0.03), Vector3(-0.38 + (k % 2) * 0.76, 0.15, -0.38 + int(k / 2) * 0.76), metal)
		"cavar":
			# Bloque de tierra (solo se ve en transparente al elegir dónde cavar)
			Atrezo.caja(padre, Vector3(0.96, 2.5, 0.96), Vector3(0, 1.25, 0), oscura)
		"muro":
			# Dos postes gruesos, tablas tumbadas (cada una de un tono) y una riostra en diagonal detrás
			for x in [-0.45, 0.45]:
				Atrezo.caja(padre, Vector3(0.1, 1.9, 0.1), Vector3(x, 0.95, -0.06), oscura)
			Atrezo.caja(padre, Vector3(1.15, 0.09, 0.04), Vector3(0, 0.95, -0.12), oscura, Vector3(0, 0, 0.95))
			var n := 9
			for i in n:
				var altura := 0.1 + i * 0.2
				var tabla := Atrezo.caja(padre, Vector3(1.0 - rnd.randf_range(0.0, 0.06), 0.18, 0.05), Vector3(rnd.randf_range(-0.02, 0.02), altura, 0), _tabla(rnd, material, i % 3 != 1))
				tabla.rotation.z = rnd.randf_range(-0.025, 0.025)
				for x in [-0.45, 0.45]:  # cabezas de los clavos
					Atrezo.cilindro(padre, 0.011, 0.011, 0.012, Vector3(x, altura, 0.03), hierro, Vector3(PI / 2, 0, 0), 6)

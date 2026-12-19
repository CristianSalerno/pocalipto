extends CharacterBody3D
## COCHE: con E te subes y te bajas; W/S aceleran y frenan, A/D giran.
## Hay 6 modelos (de los 80 a 2026, ver datos/coches.gd), cada uno con su velocidad,
## su ruido y su aguante. Los coches se ABOLLAN al chocar: la chapa se hunde donde das,
## los cristales se rajan y luego revientan, sale humo del motor y al final no arranca.
## Algunos coches abandonados están AVERIADOS (rueda pinchada, batería, motor): con R
## y algo de chatarra se arreglan. R también arregla la chapa de un coche golpeado.
## Si atropella a un infectado le hace daño según la velocidad. De noche enciende los faros.
## Se puede BLINDAR en el modo construcción (estilo Mad Max): nivel 1 tablas y chapas,
## nivel 2 ariete con pinchos delante.

const MARCHA_ATRAS_MAX := 5.0
const FRENADA := 16.0
const ROCE := 3.0  # lo que frena solo si no aceleras
const GIRO := 2.0  # lo rápido que gira el volante
const DANO_POR_VELOCIDAD := 9.0  # daño al atropellar = velocidad × esto

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Coches = preload("res://datos/coches.gd")
const EstiloLuces = preload("res://scripts/3d/estilo_luces.gd")

var modelo := "berlina"  # lo pone el mundo antes de añadirlo (ver datos/coches.gd)
var semilla := 1  # para el color y los detalles
var datos: Dictionary
var VELOCIDAD_MAX := 14.0
var ACELERACION := 7.0
var vida_max := 100.0
var salud := -1.0  # 0 = destrozado (no arranca); -1 = aún sin poner
var fraccion_inicial := 1.0  # con cuánta vida aparece (los abandonados, menos)
var averia := ""  # "" = funciona; si no, "rueda", "bateria" o "motor" (ver datos/coches.gd)
var celdas_bloqueadas: Array = []  # casillas que tapa estando aparcado (para los caminos)
var origen := Vector3.ZERO

var conducido := false  # alguien lo conduce
var velocidad := 0.0  # positiva hacia delante, negativa marcha atrás
var giro_volante := 0.0
var factor_luz := 0.0  # 1 de noche (faros encendidos)
var ruedas_delanteras: Array[Node3D] = []
var ruedas: Array[Node3D] = []
var faros: Array[SpotLight3D] = []
var luz_faros: StandardMaterial3D
var blindaje := 0  # 0 = normal, 1 = tablas y chapas, 2 = además ariete con pinchos
var piezas_blindaje: Node3D
var volante: Node3D  # gira con giro_volante (se ve en primera persona)
var aguja: Node3D  # aguja del velocímetro
var luz_relojes: StandardMaterial3D
var luz_cabina: OmniLight3D
var ojos := Vector3(-0.36, 1.27, 0.45)  # dónde van los ojos del conductor (lo calcula cada modelo)
var cuerpo: Node3D
var chapa: MeshInstance3D  # la carrocería (se abolla)
var techo: MeshInstance3D
var cristales: MeshInstance3D
var mat_cristal: StandardMaterial3D
var desde_dentro := false  # conduces en primera persona: los cristales casi transparentes para ver fuera
var humo: GPUParticles3D
var rueda_pinchada: Node3D = null
var _mallas_limpias := {}  # copia de la chapa sin golpes (para arreglarla)
var _espera_golpe := 0.0


func _ready() -> void:
	add_to_group("interactuables")
	add_to_group("vehiculos")
	datos = Coches.MODELOS.get(modelo, Coches.MODELOS["berlina"])
	VELOCIDAD_MAX = datos["velocidad"]
	ACELERACION = datos["aceleracion"]
	vida_max = datos["vida"]
	if salud < 0.0:
		salud = vida_max * fraccion_inicial
	origen = global_position
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	var alto: float = _techo_y() - datos["suelo"] * 0.5
	caja.size = Vector3(datos["ancho"], alto, datos["largo"])  # el coche mira hacia -Z
	forma.shape = caja
	forma.position.y = datos["suelo"] * 0.5 + alto / 2.0
	add_child(forma)
	_construir()
	_actualizar_estado()


func _techo_y() -> float:
	var m := 0.0
	for p in datos["cristales"]:
		m = maxf(m, p.y)
	return m


func texto_accion() -> String:
	var t := "get in the " + String(datos["nombre"]).to_lower()
	if averia != "":
		var av: Dictionary = Coches.AVERIAS[averia]
		t += "  ·  BROKEN: %s (R: fix with %s)" % [av["texto"], _texto_coste(av["coste"])]
	elif salud < vida_max - 1.0:
		t += "  ·  R: fix the bodywork (%s)" % _texto_coste(Coches.ARREGLO_CHAPA["coste"])
	return t


func _texto_coste(coste: Dictionary) -> String:
	var nombres := {"h": "chatarra", "t": "trapo", "c": "clavos", "m": "madera"}
	var partes := []
	for k in coste:
		partes.append("%d %s" % [coste[k], nombres.get(k, k)])
	return ", ".join(partes)


func usar(principal) -> void:
	principal.subir_al_coche(self)


## ¿Se puede conducir? (con la rueda pinchada sí, pero muy despacio)
func puede_arrancar() -> bool:
	return salud > 0.0 and averia in ["", "rueda"]


func _physics_process(delta: float) -> void:
	var acelerar := 0.0
	var girar := 0.0
	_espera_golpe -= delta
	if conducido:
		acelerar = Input.get_axis("mover_abajo", "mover_arriba")
		girar = Input.get_axis("mover_derecha", "mover_izquierda")
		if not puede_arrancar():
			acelerar = 0.0
	var tope := VELOCIDAD_MAX * (0.3 if averia == "rueda" else 1.0) * (0.6 if salud < vida_max * 0.2 else 1.0)

	if acelerar > 0.0:
		velocidad += ACELERACION * acelerar * delta if velocidad >= 0.0 else FRENADA * delta
	elif acelerar < 0.0:
		velocidad -= FRENADA * delta if velocidad > 0.0 else ACELERACION * 0.6 * delta
	else:
		velocidad = move_toward(velocidad, 0.0, ROCE * delta)
	velocidad = clampf(velocidad, -MARCHA_ATRAS_MAX, tope)

	# El volante gira las ruedas de delante; el coche solo gira si se mueve
	giro_volante = lerpf(giro_volante, girar * 0.5, 1.0 - exp(-8.0 * delta))
	rotation.y += giro_volante * GIRO * clampf(velocidad / 4.0, -1.0, 1.0) * delta

	var delante := -global_transform.basis.z
	velocity = delante * velocidad
	velocity.y = 0.0
	var antes := velocidad
	move_and_slide()
	global_position.y = 0.0
	if not celdas_bloqueadas.is_empty() and global_position.distance_to(origen) > 1.5:
		get_parent().liberar_celdas(celdas_bloqueadas)  # ya no está aparcado ahí
		celdas_bloqueadas = []

	# Choques: contra paredes frena de golpe y se abolla; contra infectados, los atropella
	for i in get_slide_collision_count():
		var choque := get_slide_collision(i)
		var otro := choque.get_collider()
		if otro and otro.is_in_group("enemigos"):
			if absf(antes) > 2.0:
				var dano := absf(antes) * DANO_POR_VELOCIDAD * (2.0 if blindaje >= 2 else 1.0)
				otro.recibir_golpe(dano, global_position)
				if blindaje >= 2:  # el ariete los aparta a un lado
					var lado: Vector3 = (otro.global_position - global_position).normalized()
					otro.velocity += Vector3(lado.x, 0, lado.z) * 6.0
				if _espera_golpe <= 0.0:
					_espera_golpe = 0.3
					recibir_dano(absf(antes) * (0.3 if blindaje >= 1 else 0.7), choque.get_position())
			velocidad *= 0.92 if blindaje >= 1 else 0.7
		else:
			if absf(antes) > 3.0 and _espera_golpe <= 0.0:
				_espera_golpe = 0.5
				recibir_dano((absf(antes) - 2.0) * (2.5 if blindaje >= 1 else 5.0), choque.get_position())
			velocidad *= 0.4

	_animar(delta)


## Ruido del motor (para que los infectados lo oigan): 0 parado, hasta 3 a tope.
## Cada modelo suena distinto: el eléctrico casi no se oye.
func nivel_ruido() -> float:
	if not conducido or not puede_arrancar():
		return 0.0
	return (1.5 + absf(velocidad) / VELOCIDAD_MAX * 1.5) * datos["ruido"]


# ---------------------------------------------------------------- golpes y averías

## Un golpe: quita vida y hunde la chapa donde ha sido (punto en coordenadas del mundo).
func recibir_dano(cantidad: float, punto: Vector3) -> void:
	if cantidad <= 0.5:
		return
	salud = maxf(0.0, salud - cantidad)
	abollar(to_local(punto), clampf(cantidad / 25.0, 0.05, 0.22))
	_actualizar_estado()


## Hunde la chapa alrededor de un punto (coordenadas del coche) hacia el centro del coche.
func abollar(punto: Vector3, fuerza: float) -> void:
	if chapa == null:
		return
	var malla := chapa.mesh as ArrayMesh
	var nueva := ArrayMesh.new()
	var centro := Vector3(0, punto.y * 0.5 + 0.3, 0)
	var hacia_dentro := (centro - punto)
	hacia_dentro.y *= 0.4
	hacia_dentro = hacia_dentro.normalized()
	for s in malla.get_surface_count():
		var arrays := malla.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			var d := vertices[i].distance_to(punto)
			if d < 0.75:
				var k := 1.0 - d / 0.75
				vertices[i] += hacia_dentro * fuerza * k * k
		arrays[Mesh.ARRAY_VERTEX] = vertices
		nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		nueva.surface_set_material(s, malla.surface_get_material(s))
	chapa.mesh = nueva


## Golpes al azar según lo dañado que esté (para los coches abandonados y al cargar partida).
func abollar_al_azar() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla * 31 + 7
	var golpes := int((1.0 - salud / vida_max) * 8.0)
	for i in golpes:
		var z: float = rnd.randf_range(-datos["largo"] / 2.0, datos["largo"] / 2.0)
		var lado := -1.0 if rnd.randf() < 0.5 else 1.0
		var punto := Vector3(lado * datos["ancho"] / 2.0, rnd.randf_range(datos["suelo"] + 0.1, 0.9), z)
		if rnd.randf() < 0.35:
			punto = Vector3(rnd.randf_range(-0.6, 0.6), 0.6, sign(z) * datos["largo"] / 2.0)
		abollar(punto, rnd.randf_range(0.06, 0.16))


## Cristales rajados o rotos, humo y rueda pinchada según la vida y la avería.
func _actualizar_estado() -> void:
	if mat_cristal == null:
		return
	var f := salud / vida_max
	if desde_dentro:
		# Desde el asiento: se ve la calle a través del cristal (solo un leve tinte y reflejo)
		mat_cristal.albedo_color = Color(0.8, 0.83, 0.85, 0.3) if f < 0.55 else Color(0.75, 0.85, 0.92, 0.08)
		mat_cristal.metallic = 0.0
		mat_cristal.roughness = 0.1
	elif f < 0.55:
		mat_cristal.metallic = 0.4
		mat_cristal.albedo_color = Color(0.5, 0.55, 0.58, 0.8)  # rajados: blanquecinos
		mat_cristal.roughness = 0.7
	else:
		mat_cristal.metallic = 0.4
		mat_cristal.albedo_color = Color(0.1, 0.13, 0.16, 0.92)
		mat_cristal.roughness = 0.08
	cristales.visible = f >= 0.25  # muy golpeado: los cristales han reventado
	humo.emitting = f < 0.4 or averia == "motor"
	var proceso := humo.process_material as ParticleProcessMaterial
	proceso.color = Color(0.12, 0.12, 0.12, 0.7) if f < 0.15 or averia == "motor" else Color(0.55, 0.55, 0.55, 0.45)
	if rueda_pinchada:
		rueda_pinchada.scale = Vector3(1, 0.78, 1) if averia == "rueda" else Vector3.ONE
	cuerpo.rotation.z = 0.035 if averia == "rueda" else 0.0
	if salud <= 0.0 and averia == "":
		averia = "motor"


## Arreglos (los llama el mundo cuando terminas de reparar con R).
func arreglar_averia() -> void:
	averia = ""
	salud = maxf(salud, vida_max * 0.3)
	_actualizar_estado()


func arreglar_chapa() -> void:
	salud = vida_max
	if _mallas_limpias.has("chapa"):
		chapa.mesh = _mallas_limpias["chapa"]
	_actualizar_estado()


func _animar(delta: float) -> void:
	for r in ruedas:
		r.rotate_object_local(Vector3.UP, velocidad * delta / datos["ruedas"][2])  # giran al avanzar
	for r in ruedas_delanteras:
		r.get_parent().rotation.y = giro_volante
	var encendidos := conducido and factor_luz > 0.1 and puede_arrancar()
	for f in faros:
		f.visible = encendidos
	luz_faros.emission_energy_multiplier = 3.0 if encendidos else (0.6 if datos.get("barra_luz", false) and conducido else 0.0)
	# El volante gira bastante más que las ruedas (como en un coche de verdad)
	volante.rotation.y = giro_volante * 2.6
	aguja.rotation.z = 1.9 - absf(velocidad) / VELOCIDAD_MAX * 3.4
	luz_relojes.emission_energy_multiplier = 0.25 if conducido and averia != "bateria" else 0.0
	luz_cabina.visible = conducido
	luz_cabina.light_energy = 0.5 - factor_luz * 0.4


# ---------------------------------------------------------------- la carrocería

## Estira una silueta de perfil (z, y) a lo ancho. "estrechar": cuánto se mete hacia dentro arriba.
func _extruir(perfil: PackedVector2Array, medio_ancho: float, estrechar := 0.0, desde_y := 0.0) -> ArrayMesh:
	# La silueta siempre en el mismo sentido (para que las caras miren hacia fuera)
	var area := 0.0
	for i in perfil.size():
		var a := perfil[i]
		var b := perfil[(i + 1) % perfil.size()]
		area += a.x * b.y - b.x * a.y
	if area < 0.0:
		perfil.reverse()
	var ancho_en := func(y: float) -> float:
		return medio_ancho - estrechar * clampf((y - desde_y) / 0.6, 0.0, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Lados (izquierdo y derecho): la silueta rellena
	var tri := Geometry2D.triangulate_polygon(perfil)
	st.set_smooth_group(-1)
	for lado in [1.0, -1.0]:
		var k := 0
		while k < tri.size():
			var orden := [tri[k], tri[k + 1], tri[k + 2]] if lado > 0 else [tri[k], tri[k + 2], tri[k + 1]]
			for idx in orden:
				var p := perfil[idx]
				st.set_uv(Vector2(p.x, p.y))
				st.add_vertex(Vector3(lado * ancho_en.call(p.y), p.y, p.x))
			k += 3
	# El contorno: capó, techo, maletero... (con las esquinas suavizadas)
	st.set_smooth_group(1)
	for i in perfil.size():
		var a := perfil[i]
		var b := perfil[(i + 1) % perfil.size()]
		var ra := Vector3(ancho_en.call(a.y), a.y, a.x)
		var rb := Vector3(ancho_en.call(b.y), b.y, b.x)
		var la := Vector3(-ra.x, a.y, a.x)
		var lb := Vector3(-rb.x, b.y, b.x)
		for v in [ra, rb, la, rb, lb, la]:
			st.set_uv(Vector2(v.x, v.z))
			st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


func _silueta_con_ruedas() -> PackedVector2Array:
	var p := PackedVector2Array(datos["perfil"])
	var suelo: float = datos["suelo"]
	var radio: float = datos["ruedas"][2]
	var hueco := radio + 0.07
	# De detrás hacia delante por abajo, recortando el hueco de cada rueda
	for zr in [datos["ruedas"][1], datos["ruedas"][0]]:
		p.append(Vector2(zr + hueco, suelo))
		for k in 13:
			var a := k * PI / 12.0
			p.append(Vector2(zr + cos(a) * hueco, maxf(radio + sin(a) * hueco, suelo + 0.001 * k)))
		p.append(Vector2(zr - hueco, suelo))
	return p


func _construir() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var colores: Array = datos["colores"]
	var color_coche: Color = colores[rnd.randi() % colores.size()]
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = color_coche
	pintura.metallic = 0.45
	pintura.roughness = 0.38
	pintura.clearcoat_enabled = true
	pintura.clearcoat = 0.6
	mat_cristal = StandardMaterial3D.new()
	mat_cristal.albedo_color = Color(0.1, 0.13, 0.16, 0.92)
	mat_cristal.metallic = 0.4
	mat_cristal.roughness = 0.08
	mat_cristal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var negro := Atrezo.color(Color(0.05, 0.05, 0.05), 0.8)
	var plastico := Atrezo.color(Color(0.1, 0.1, 0.1), 0.65)
	var cromo := Atrezo.color(Color(0.7, 0.7, 0.72), 0.25, 0.9)
	var adorno: Material = cromo if datos.get("cromo", false) else plastico
	var largo: float = datos["largo"]
	var ancho: float = datos["ancho"]
	var suelo: float = datos["suelo"]
	var cristal: Array = datos["cristales"]
	var cintura: float = cristal[0].y
	var techo_y := _techo_y()
	var medio_cristal: float = ancho / 2.0 * datos["ancho_cristal"]
	cuerpo = Node3D.new()
	add_child(cuerpo)
	# Carrocería (con los huecos de las ruedas)
	chapa = MeshInstance3D.new()
	chapa.mesh = _extruir(_silueta_con_ruedas(), ancho / 2.0, 0.05, cintura - 0.4)
	chapa.material_override = pintura
	cuerpo.add_child(chapa)
	_mallas_limpias["chapa"] = chapa.mesh
	# Ventanas. En la furgoneta solo hay cristal delante; detrás es chapa.
	var silueta_cristal := PackedVector2Array(cristal)
	cristales = MeshInstance3D.new()
	cuerpo.add_child(cristales)
	if datos.has("ventanas_delante"):
		var corte: float = datos["ventanas_delante"]
		var delante := PackedVector2Array([Vector2(-9, -1), Vector2(corte, -1), Vector2(corte, 9), Vector2(-9, 9)])
		var parte_cristal := Geometry2D.intersect_polygons(silueta_cristal, delante)
		var parte_chapa := Geometry2D.clip_polygons(silueta_cristal, delante)
		if not parte_cristal.is_empty():
			cristales.mesh = _extruir(parte_cristal[0], medio_cristal, 0.05, cintura)
		if not parte_chapa.is_empty():
			var trasera := MeshInstance3D.new()
			trasera.mesh = _extruir(parte_chapa[0], medio_cristal + 0.01, 0.05, cintura)
			trasera.material_override = pintura
			cuerpo.add_child(trasera)
	else:
		cristales.mesh = _extruir(silueta_cristal, medio_cristal, 0.06, cintura)
	cristales.material_override = mat_cristal
	# Marco de las ventanas (pilares y techo) del color del coche
	var n := silueta_cristal.size()
	var centro_cristal := Vector2.ZERO
	for p in silueta_cristal:
		centro_cristal += p / n
	for i in range(n - 1):
		var a: Vector2 = silueta_cristal[i]
		var b: Vector2 = silueta_cristal[i + 1]
		var dir := (b - a).normalized()
		var fuera := Vector2(-dir.y, dir.x)
		if ((a + b) / 2.0 - centro_cristal).dot(fuera) < 0.0:
			fuera = -fuera  # siempre hacia fuera de la ventana
		var grosor := 0.045 if absf(dir.y) < 0.3 else 0.07  # el techo más fino, los pilares más anchos
		var banda := PackedVector2Array([a - fuera * 0.01, b - fuera * 0.01, b + fuera * grosor, a + fuera * grosor])
		if absf(dir.y) < 0.3:
			# Techo: una plancha de lado a lado
			var marco := MeshInstance3D.new()
			marco.mesh = _extruir(banda, medio_cristal + 0.012, 0.06, cintura)
			marco.material_override = pintura
			cuerpo.add_child(marco)
			techo = marco
		else:
			# Parabrisas y luneta: solo los pilares de los lados (el cristal queda libre)
			for lado in [-1.0, 1.0]:
				var pilar_lado := MeshInstance3D.new()
				pilar_lado.mesh = _extruir(banda, 0.045)
				pilar_lado.position.x = lado * (medio_cristal - 0.05)
				pilar_lado.material_override = pintura
				cuerpo.add_child(pilar_lado)
	# Pilar del medio (entre puertas)
	var z_medio: float = (cristal[1].x + cristal[cristal.size() - 2].x) / 2.0
	if not datos.has("ventanas_delante"):
		var pilar := PackedVector2Array([Vector2(z_medio - 0.05, cintura), Vector2(z_medio + 0.05, cintura), Vector2(z_medio + 0.05, techo_y), Vector2(z_medio - 0.05, techo_y)])
		var mi := MeshInstance3D.new()
		mi.mesh = _extruir(pilar, medio_cristal + 0.008, 0.06, cintura)
		mi.material_override = pintura
		cuerpo.add_child(mi)
	# Parachoques, rejilla, puertas, retrovisores
	for lado in [-1.0, 1.0]:
		Atrezo.caja(cuerpo, Vector3(ancho + 0.04, 0.16, 0.14), Vector3(0, suelo + 0.12, lado * (largo / 2.0 + 0.02)), adorno)
		Atrezo.caja(cuerpo, Vector3(0.12, 0.07, 0.05), Vector3(lado * (medio_cristal + 0.08), cintura + 0.06, cristal[0].x + 0.12), plastico)  # retrovisor
		for z in [cristal[0].x + 0.05, z_medio]:  # rayas de las puertas
			Atrezo.caja(cuerpo, Vector3(0.012, cintura - suelo - 0.12, 0.012), Vector3(lado * (ancho / 2.0 + 0.002), (cintura + suelo) / 2.0 + 0.03, z), negro)
		Atrezo.caja(cuerpo, Vector3(0.02, 0.025, 0.14), Vector3(lado * (ancho / 2.0 + 0.01), cintura - 0.1, z_medio - 0.25), adorno)  # manilla
	var frente: float = -largo / 2.0
	var y_faros: float = suelo + (datos["perfil"][2].y - suelo) * 0.62
	Atrezo.caja(cuerpo, Vector3(ancho * 0.45, 0.14, 0.03), Vector3(0, y_faros - 0.02, frente - 0.015), negro)  # rejilla
	# Faros (se encienden de noche) y pilotos rojos
	luz_faros = StandardMaterial3D.new()
	luz_faros.albedo_color = Color(1, 0.97, 0.85)
	luz_faros.emission_enabled = true
	luz_faros.emission = Color(1, 0.95, 0.8)
	var rojo := Atrezo.color(Color(0.7, 0.05, 0.05), 0.3)
	if datos.get("barra_luz", false):
		Atrezo.caja(cuerpo, Vector3(ancho * 0.9, 0.035, 0.03), Vector3(0, y_faros + 0.05, frente - 0.01), luz_faros)
		Atrezo.caja(cuerpo, Vector3(ancho * 0.9, 0.04, 0.03), Vector3(0, y_faros + 0.08, largo / 2.0 + 0.01), rojo)
	for lado in [-1.0, 1.0]:
		var x: float = lado * (ancho / 2.0 - 0.24)
		if not datos.get("barra_luz", false):
			Atrezo.caja(cuerpo, Vector3(0.3, 0.12, 0.04), Vector3(x, y_faros, frente - 0.01), luz_faros)
			Atrezo.caja(cuerpo, Vector3(0.24, 0.12, 0.04), Vector3(x, y_faros + 0.04, largo / 2.0 + 0.01), rojo)
		var faro := SpotLight3D.new()
		faro.position = Vector3(x, y_faros, frente - 0.1)
		faro.spot_range = 26.0  # que de noche se vea la carretera de lejos
		faro.spot_angle = 32.0
		faro.light_energy = 6.0
		faro.light_color = Color(1, 0.95, 0.85)
		faro.rotation.x = -0.12
		faro.visible = false
		EstiloLuces.faro_coche(faro)  # alcance, fuerza y bruma según "luces nuevas"
		Atrezo.luz_cercana(faro, 50.0, 25.0)
		cuerpo.add_child(faro)
		faros.append(faro)
	if datos.get("caja_abierta", false):  # pickup: lona sobre la caja de carga
		var z0: float = cristal[cristal.size() - 1].x + 0.08
		Atrezo.caja(cuerpo, Vector3(ancho - 0.1, 0.04, largo / 2.0 - z0 - 0.08), Vector3(0, datos["perfil"][4].y + 0.01, (z0 + largo / 2.0) / 2.0), Atrezo.color(Color(0.12, 0.12, 0.11), 0.9))
	if datos.get("rueda_atras", false):  # todoterreno: rueda de repuesto en la puerta de atrás
		var rueda := Atrezo.cilindro(cuerpo, 0.34, 0.34, 0.22, Vector3(0, cintura - 0.05, largo / 2.0 + 0.12), negro, Vector3(PI / 2, 0, 0))
		Atrezo.cilindro(rueda, 0.18, 0.18, 0.23, Vector3.ZERO, cromo)
	# Óxido en los coches viejos
	if modelo in ["berlina", "compacto"] and rnd.randf() < 0.7:
		var oxido := Atrezo.color(Color(0.42, 0.24, 0.12), 0.95)
		for i in 3:
			var lado := -1.0 if rnd.randf() < 0.5 else 1.0
			Atrezo.caja(cuerpo, Vector3(0.01, rnd.randf_range(0.12, 0.25), rnd.randf_range(0.3, 0.6)),
				Vector3(lado * (ancho / 2.0 + 0.004), rnd.randf_range(suelo + 0.12, cintura - 0.15), rnd.randf_range(-largo / 3.0, largo / 3.0)), oxido)
	_construir_interior()
	_crear_humo(frente + 0.7, cintura + 0.05)
	# Ruedas (las de delante giran con el volante)
	var radio: float = datos["ruedas"][2]
	var x_rueda := ancho / 2.0 - 0.13
	for p in [Vector3(-x_rueda, radio, datos["ruedas"][0]), Vector3(x_rueda, radio, datos["ruedas"][0]),
			Vector3(-x_rueda, radio, datos["ruedas"][1]), Vector3(x_rueda, radio, datos["ruedas"][1])]:
		var eje := Node3D.new()
		eje.position = p
		cuerpo.add_child(eje)
		var rueda := Node3D.new()
		rueda.rotation.z = PI / 2
		eje.add_child(rueda)
		Atrezo.cilindro(rueda, radio, radio, 0.24, Vector3.ZERO, negro, Vector3.ZERO, 20)
		Atrezo.cilindro(rueda, radio * 0.55, radio * 0.55, 0.25, Vector3.ZERO, cromo if datos.get("cromo", false) else Atrezo.color(Color(0.35, 0.36, 0.38), 0.35, 0.8), Vector3.ZERO, 10)
		ruedas.append(rueda)
		if p.z < 0:
			ruedas_delanteras.append(rueda)
		elif p.x > 0:
			rueda_pinchada = eje


func _crear_humo(z: float, y: float) -> void:
	humo = GPUParticles3D.new()
	humo.position = Vector3(0, y, z)
	humo.amount = 26
	humo.lifetime = 2.2
	humo.emitting = false
	humo.local_coords = false
	var proceso := ParticleProcessMaterial.new()
	proceso.direction = Vector3(0, 1, 0)
	proceso.spread = 25.0
	proceso.initial_velocity_min = 0.4
	proceso.initial_velocity_max = 0.9
	proceso.gravity = Vector3(0, 0.5, 0)
	proceso.scale_min = 0.5
	proceso.scale_max = 1.0
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.3))
	curva.add_point(Vector2(1, 1.6))
	var tex := CurveTexture.new()
	tex.curve = curva
	proceso.scale_curve = tex
	proceso.color = Color(0.55, 0.55, 0.55, 0.45)
	humo.process_material = proceso
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var g2 := GradientTexture2D.new()
	g2.gradient = grad
	g2.fill = GradientTexture2D.FILL_RADIAL
	g2.fill_from = Vector2(0.5, 0.5)
	g2.fill_to = Vector2(0.5, 0.0)
	m.albedo_texture = g2
	quad.material = m
	humo.draw_pass_1 = quad
	cuerpo.add_child(humo)


## Pone el blindaje de un nivel (y los anteriores). Estilo Mad Max: madera, chapa oxidada y pinchos.
## Se adapta al tamaño de cada modelo.
func blindar(nivel: int) -> void:
	blindaje = nivel
	if piezas_blindaje:
		piezas_blindaje.queue_free()
	piezas_blindaje = Node3D.new()
	add_child(piezas_blindaje)
	if nivel <= 0:
		return
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 99
	var madera := Atrezo.mat("madera_mueble", Color(0.85, 0.75, 0.62), 2.0)
	var oxido := Atrezo.color(Color(0.45, 0.27, 0.15), 0.85, 0.35)
	var hierro := Atrezo.color(Color(0.5, 0.5, 0.48), 0.6, 0.6)
	var clavo := Atrezo.color(Color(0.3, 0.3, 0.3), 0.5, 0.7)
	var largo: float = datos["largo"]
	var ancho: float = datos["ancho"]
	var suelo: float = datos["suelo"]
	var cristal: Array = datos["cristales"]
	var cintura: float = cristal[0].y
	var techo_y := _techo_y()
	var z_parabrisas: float = cristal[0].x
	var z_luneta: float = cristal[cristal.size() - 1].x
	var medio: float = ancho / 2.0 * datos["ancho_cristal"]
	# Tablas cruzadas en las ventanas de los lados y la de atrás
	var z_ini: float = cristal[1].x
	var z_fin: float = cristal[cristal.size() - 2].x
	for x in [-medio - 0.04, medio + 0.04]:
		for i in 3:
			var y := cintura + 0.1 + i * (techo_y - cintura - 0.15) / 3.0
			var t := Atrezo.caja(piezas_blindaje, Vector3(0.03, 0.09, z_fin - z_ini + 0.3), Vector3(x, y, (z_ini + z_fin) / 2.0), madera)
			t.rotation.x = rnd.randf_range(-0.12, 0.12)
	for i in 3:
		var t := Atrezo.caja(piezas_blindaje, Vector3(medio * 2.0 - 0.1, 0.09, 0.03), Vector3(0, cintura + 0.1 + i * 0.13, z_luneta + 0.04), madera)
		t.rotation.z = rnd.randf_range(-0.1, 0.1)
	# Rejilla de chapa con agujeros en el parabrisas (se ve a través)
	var arriba: Vector2 = cristal[1]
	var largo_parabrisas := Vector2(z_parabrisas, cintura).distance_to(arriba)
	var inclinacion := atan2(arriba.x - z_parabrisas, arriba.y - cintura)
	for i in 4:
		var barra := Atrezo.caja(piezas_blindaje, Vector3(0.03, largo_parabrisas, 0.02),
			Vector3(-medio * 0.7 + i * medio * 0.47, (cintura + arriba.y) / 2.0, (z_parabrisas + arriba.x) / 2.0 - 0.04), hierro)
		barra.rotation.x = inclinacion
	# Chapas oxidadas atornilladas en las puertas
	var alto_puerta := cintura - suelo - 0.1
	for x in [-ancho / 2.0 - 0.015, ancho / 2.0 + 0.015]:
		for z in [z_parabrisas + 0.45, (z_parabrisas + z_luneta) / 2.0 + 0.5]:
			var c := Atrezo.caja(piezas_blindaje, Vector3(0.03, alto_puerta, 0.9), Vector3(x, suelo + 0.05 + alto_puerta / 2.0, z), oxido)
			c.rotation.x = rnd.randf_range(-0.05, 0.05)
			for k in 4:
				Atrezo.caja(piezas_blindaje, Vector3(0.02, 0.025, 0.025), Vector3(x * 1.01, suelo + 0.12 + (k % 2) * (alto_puerta - 0.15), z - 0.38 + int(k / 2) * 0.76), clavo)
	# Rueda de repuesto en el techo
	Atrezo.cilindro(piezas_blindaje, 0.3, 0.3, 0.18, Vector3(0, techo_y + 0.14, (z_ini + z_fin) / 2.0), Atrezo.color(Color(0.05, 0.05, 0.05), 0.8))
	if nivel >= 2:
		# Ariete: tablones en cuña delante del coche, forrados de chapa y con pinchos
		var frente := -largo / 2.0
		for lado in [-1, 1]:
			var a := Atrezo.caja(piezas_blindaje, Vector3(ancho * 0.62, 0.35, 0.08), Vector3(lado * ancho * 0.25, suelo + 0.15, frente - 0.3), oxido)
			a.rotation.y = -lado * 0.55
		Atrezo.caja(piezas_blindaje, Vector3(ancho + 0.1, 0.12, 0.12), Vector3(0, suelo + 0.32, frente - 0.15), madera)
		for i in 7:
			var x := -ancho * 0.44 + i * ancho * 0.147
			var z := frente - 0.25 - (0.35 - absf(x) * 0.45)
			Atrezo.cilindro(piezas_blindaje, 0.0, 0.035, 0.28, Vector3(x, suelo + 0.15, z - 0.12), hierro, Vector3(-PI / 2, 0, 0), 6)


func _construir_interior() -> void:
	var interior := Node3D.new()
	cuerpo.add_child(interior)
	# Todo el interior está pensado para un coche "de referencia"; se mueve según el modelo
	# (el parabrisas de referencia empieza en z = -0.6 y a 0.85 de altura)
	var cristal: Array = datos["cristales"]
	var escala_ancho: float = datos["ancho"] / 1.7
	interior.position = Vector3(0, cristal[0].y - 0.85, cristal[0].x + 0.6)
	interior.scale = Vector3(escala_ancho, 1, 1)
	ojos = Vector3(-0.36 * escala_ancho, 1.27, 0.45) + interior.position
	var plastico := Atrezo.color(Color(0.13, 0.12, 0.11), 0.7)
	var tela := Atrezo.color(Color(0.22, 0.2, 0.18), 0.95)
	var cromo := Atrezo.color(Color(0.7, 0.7, 0.72), 0.25, 0.9)
	# Suelo y laterales por dentro (que no se vea la pintura de fuera)
	Atrezo.caja(interior, Vector3(1.5, 0.03, 1.55), Vector3(0, 0.84, 0.2), Atrezo.color(Color(0.12, 0.11, 0.1), 0.95))
	for x in [-0.72, 0.72]:
		Atrezo.caja(interior, Vector3(0.05, 0.2, 1.5), Vector3(x, 0.93, 0.2), plastico)
	# Asientos: conductor y copiloto
	for x in [-0.36, 0.36]:
		Atrezo.caja(interior, Vector3(0.5, 0.12, 0.5), Vector3(x, 0.92, 0.6), tela)
		Atrezo.caja(interior, Vector3(0.5, 0.42, 0.1), Vector3(x, 1.17, 0.86), tela, Vector3(-0.18, 0, 0))
		Atrezo.caja(interior, Vector3(0.26, 0.14, 0.08), Vector3(x, 1.35, 0.9), tela, Vector3(-0.18, 0, 0))
	# Salpicadero
	Atrezo.caja(interior, Vector3(1.42, 0.2, 0.38), Vector3(0, 0.96, -0.42), plastico)
	Atrezo.caja(interior, Vector3(1.42, 0.05, 0.3), Vector3(0, 1.07, -0.48), plastico, Vector3(-0.25, 0, 0))
	# Relojes (se iluminan al conducir) con la aguja del velocímetro
	luz_relojes = StandardMaterial3D.new()
	luz_relojes.albedo_color = Color(0.85, 0.83, 0.75)
	luz_relojes.emission_enabled = true
	luz_relojes.emission = Color(0.45, 0.85, 0.55)
	luz_relojes.emission_energy_multiplier = 0.0
	var relojes := Node3D.new()
	relojes.position = Vector3(-0.36, 1.03, -0.23)
	relojes.rotation.x = 0.35
	interior.add_child(relojes)
	Atrezo.caja(relojes, Vector3(0.36, 0.14, 0.04), Vector3(0, 0, -0.01), plastico)
	for x in [-0.08, 0.08]:
		Atrezo.cilindro(relojes, 0.055, 0.055, 0.01, Vector3(x, 0, 0.012), luz_relojes, Vector3(PI / 2, 0, 0))
	aguja = Node3D.new()
	aguja.position = Vector3(-0.08, 0, 0.02)
	relojes.add_child(aguja)
	Atrezo.caja(aguja, Vector3(0.005, 0.045, 0.004), Vector3(0, 0.022, 0), Atrezo.color(Color(0.9, 0.25, 0.1), 0.5))
	# Columna y volante (un aro con tres radios)
	var soporte := Node3D.new()
	soporte.position = Vector3(-0.36, 0.99, -0.16)
	soporte.rotation.x = 1.1  # inclinado hacia el conductor
	interior.add_child(soporte)
	Atrezo.cilindro(soporte, 0.03, 0.035, 0.25, Vector3(0, -0.13, 0), plastico)
	volante = Node3D.new()
	soporte.add_child(volante)
	var aro := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.15
	toro.outer_radius = 0.178
	toro.rings = 32
	toro.ring_segments = 10
	aro.mesh = toro
	aro.material_override = Atrezo.color(Color(0.05, 0.05, 0.05), 0.55)
	volante.add_child(aro)
	Atrezo.cilindro(volante, 0.045, 0.05, 0.04, Vector3.ZERO, plastico)
	for angulo in [0.0, 2.2, -2.2]:
		var radio := Node3D.new()
		radio.rotation.y = angulo
		volante.add_child(radio)
		Atrezo.caja(radio, Vector3(0.03, 0.015, 0.12), Vector3(0, 0, 0.09), plastico)
	Atrezo.caja(volante, Vector3(0.02, 0.012, 0.03), Vector3(0, 0.01, -0.15), cromo)  # marca de arriba
	# Retrovisor
	Atrezo.caja(interior, Vector3(0.22, 0.07, 0.03), Vector3(0, 1.34, -0.5), plastico, Vector3(0.1, 0, 0))
	Atrezo.caja(interior, Vector3(0.2, 0.055, 0.005), Vector3(0, 1.34, -0.484), cromo, Vector3(0.1, 0, 0))
	# Palanca de cambios
	Atrezo.cilindro(interior, 0.01, 0.012, 0.14, Vector3(0, 0.92, 0.1), cromo)
	Atrezo.caja(interior, Vector3(0.04, 0.045, 0.04), Vector3(0, 0.99, 0.1), plastico)
	# Techo por dentro (tapizado claro)
	var techo_a: Vector2 = cristal[1]
	var techo_b: Vector2 = cristal[cristal.size() - 2]
	var ancho_techo: float = datos["ancho"] * datos["ancho_cristal"] / escala_ancho - 0.2
	Atrezo.caja(interior, Vector3(ancho_techo, 0.02, absf(techo_b.x - techo_a.x) - 0.15), Vector3(0, _techo_y() - 0.05 - interior.position.y, (techo_a.x + techo_b.x) / 2.0 - interior.position.z), Atrezo.color(Color(0.55, 0.52, 0.47), 0.95))
	# Luz suave de cabina para que por dentro no se vea todo negro
	luz_cabina = OmniLight3D.new()
	luz_cabina.position = Vector3(0, 1.2, 0.1)
	luz_cabina.omni_range = 1.3
	luz_cabina.light_color = Color(1.0, 0.95, 0.88)
	luz_cabina.light_specular = 0.1
	luz_cabina.visible = false
	interior.add_child(luz_cabina)


## Al conducir en primera persona los cristales se vuelven casi transparentes (desde fuera, oscuros).
func vista_interior(si: bool) -> void:
	if desde_dentro == si:
		return
	desde_dentro = si
	_actualizar_estado()

extends Node3D
## MODO CONSTRUCCIÓN (tecla B)
## Se construye en la casilla que hay justo delante del personaje, hacia donde mira.
## Se ve una cuadrícula en el suelo y la pieza en transparente:
## verde si se puede poner ahí, roja si no (y abajo se explica por qué).
## Teclas: E o Intro = colocar · R = girar · Q = cambiar de pieza · B = salir.
## Sobre una pieza tuya: E = desmontarla (recuperas materiales) · R = repararla si está dañada.
## Sobre un mueble de casa (armario, cama, sofá...): E = desmontarlo para sacar materiales.
## Tardas unos segundos, haces ruido (los infectados lo oyen) y si te mueves, paras.

const DatosConstrucciones = preload("res://datos/construcciones.gd")
const DatosObjetos = preload("res://datos/objetos.gd")
const DatosMuebles = preload("res://datos/muebles.gd")
const Construccion3D = preload("res://scripts/3d/construccion_3d.gd")
const Construccion = preload("res://scripts/3d/construccion_3d.gd")
const NO_SE_CONSTRUYE := "#DOFTrGNUVXABSEWJ"  # letras del mapa donde no se puede construir

const COLOR_BIEN := Color(0.35, 1.0, 0.45, 0.45)
const COLOR_MAL := Color(1.0, 0.25, 0.2, 0.45)

var mundo: Node3D  # lo pone el mundo
var activo := false
var libre := false  # modo libre (tecla O): desde arriba con el ratón, ver scripts/3d/modo_libre.gd
var modo_libre: Node3D
var indice_pieza := 0
var girada := false  # R: la pieza gira 90 grados
var casilla := Vector2i.ZERO  # donde se pondría la pieza
var problema := ""  # "" si se puede construir, o el motivo por el que no
var pieza_debajo: Node3D = null  # pieza tuya en la casilla (para desmontarla)
var mueble_debajo: Node3D = null  # mueble de la casa en la casilla (para desmontarlo)
var coche_debajo: Node3D = null  # coche delante (para blindarlo)
var desmontando: Node3D = null  # mueble que estás desmontando ahora
var progreso := 0.0  # segundos que llevas desmontando
var espera_martillazo := 0.0

var cuadricula: MeshInstance3D
var fantasma: Node3D  # la pieza transparente
var mat_fantasma: StandardMaterial3D
var mat_cuadricula: ShaderMaterial
var pieza_dibujada := ""


func _ready() -> void:
	# Cuadrícula: un plano con un sombreador que pinta las líneas de las casillas
	# y se difumina hacia los bordes.
	var sombreador := Shader.new()
	sombreador.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec2 centro;
uniform vec2 casilla;
uniform vec4 color_linea : source_color;
varying vec3 pos_mundo;
void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = pos_mundo.xz;
	vec2 d = 0.5 - abs(fract(p) - 0.5);  // distancia a la línea más cercana
	float ancho = fwidth(p.x) * 1.5 + 0.015;
	float linea = 1.0 - smoothstep(0.0, ancho, min(d.x, d.y));
	float relleno = (floor(p) == casilla) ? 0.18 : 0.0;
	float borde = 1.0 - smoothstep(1.6, 3.4, length(p - centro));
	ALBEDO = color_linea.rgb;
	ALPHA = max(linea * 0.55, relleno) * borde * color_linea.a;
}
"""
	mat_cuadricula = ShaderMaterial.new()
	mat_cuadricula.shader = sombreador
	cuadricula = MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(8, 8)
	cuadricula.mesh = plano
	cuadricula.material_override = mat_cuadricula
	cuadricula.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cuadricula)

	mat_fantasma = StandardMaterial3D.new()
	mat_fantasma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_fantasma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_fantasma.albedo_color = COLOR_BIEN
	fantasma = Node3D.new()
	add_child(fantasma)
	modo_libre = Node3D.new()
	modo_libre.set_script(load("res://scripts/3d/modo_libre.gd"))
	modo_libre.construccion = self
	add_child(modo_libre)
	visible = false


## Puerta o ventana en esa casilla (o null).
func _hueco_en(c: Vector2i) -> Node3D:
	var p: Node3D = mundo.puerta_en(c)
	return p if p else mundo.ventana_en(c)


## ¿Estás en el búnker? (bajo tierra se construyen otras cosas)
func bajo_tierra() -> bool:
	return mundo.jugador.suelo_y < -1.0


func lista() -> Array:
	return DatosConstrucciones.ORDEN_BUNKER if bajo_tierra() else DatosConstrucciones.ORDEN


func pieza_actual() -> String:
	var l := lista()
	return l[posmod(indice_pieza, l.size())]


func datos_pieza() -> Dictionary:
	return DatosConstrucciones.PIEZAS[pieza_actual()]


func entrar() -> void:
	activo = true
	visible = true
	girada = false
	_actualizar()


## Tecla O: el modo libre (desde arriba). Si ya estaba, se sale del todo.
func alternar_libre() -> void:
	if libre:
		salir()
		return
	if not activo:
		entrar()
	_parar_de_desmontar("")
	libre = true
	cuadricula.visible = false
	fantasma.visible = false
	modo_libre.mundo = mundo
	modo_libre.empezar()


func salir() -> void:
	_parar_de_desmontar("")
	if libre:
		libre = false
		modo_libre.terminar()
		cuadricula.visible = true
	activo = false
	visible = false
	mundo.hud.poner_construccion("")


## Se llama cada fotograma mientras el modo está activo.
func actualizar(delta: float) -> void:
	if libre:
		modo_libre.actualizar(delta)
		return
	if desmontando:
		_seguir_desmontando(delta)
		return
	if Input.is_action_just_pressed("construir_pieza"):
		indice_pieza = (posmod(indice_pieza, lista().size()) + 1) % lista().size()
	if Input.is_action_just_pressed("construir_girar"):
		if pieza_debajo:
			reparar(pieza_debajo)
		else:
			girada = not girada
	_actualizar()
	if Input.is_action_just_pressed("interactuar") or Input.is_action_just_pressed("construir_colocar"):
		if pieza_debajo:
			desmontar(pieza_debajo)
		elif coche_debajo:
			_blindar(coche_debajo)
		elif mueble_debajo:
			_empezar_a_desmontar(mueble_debajo)
		elif problema == "":
			colocar()
		else:
			mundo.mostrar_mensaje(problema, 1.5)
		_actualizar()


func _actualizar() -> void:
	var j: Vector3 = mundo.jugador.global_position
	# Hacia dónde mira, redondeado a norte, sur, este u oeste
	var angulo: float = mundo.jugador.mirando
	var cuarto := posmod(roundi(angulo / (PI / 2.0)), 4)
	var dir: Vector2i = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0)][cuarto]
	casilla = Vector2i(floori(j.x), floori(j.z)) + dir
	# La pieza se pone atravesada delante de ti; con R se gira.
	# Las barricadas siguen la puerta.
	var a_lo_largo_x := (dir.y != 0) != girada
	var y: float = mundo.jugador.suelo_y
	var abajo := bajo_tierra()
	var hueco: Node3D = null if abajo else _hueco_en(casilla)
	if hueco and datos_pieza().get("solo_en_puertas", false):
		a_lo_largo_x = hueco.horizontal

	pieza_debajo = null
	for p in get_tree().get_nodes_in_group("construcciones"):
		if p.casilla == casilla and absf(p.nivel - y) < 1.0 and not p.is_queued_for_deletion():
			pieza_debajo = p
	mueble_debajo = null
	coche_debajo = null
	if pieza_debajo == null and not abajo and _hueco_en(casilla) == null:  # en puertas y ventanas no hay muebles
		mueble_debajo = mundo.mueble_en_casilla(casilla)
	if pieza_debajo == null and mueble_debajo == null and not abajo:
		for coche in get_tree().get_nodes_in_group("vehiculos"):
			var local: Vector3 = coche.to_local(Vector3(casilla.x + 0.5, 0.5, casilla.y + 0.5))
			if absf(local.x) < 1.4 and absf(local.z) < 2.4:  # la casilla toca el coche
				coche_debajo = coche
	problema = "" if pieza_debajo or mueble_debajo or coche_debajo else _motivo_no_se_puede()

	var centro := Vector3(casilla.x + 0.5, y, casilla.y + 0.5)
	cuadricula.global_position = Vector3(centro.x, y + 0.03, centro.z)
	mat_cuadricula.set_shader_parameter("centro", Vector2(centro.x, centro.z))
	mat_cuadricula.set_shader_parameter("casilla", Vector2(casilla))
	mat_cuadricula.set_shader_parameter("color_linea", Color(1, 1, 1, 1) if problema == "" else Color(1, 0.6, 0.5, 1))

	var en_ventana := not abajo and mundo.ventana_en(casilla) != null
	var clave := pieza_actual() + ("_ventana" if en_ventana else "")
	if pieza_dibujada != clave:
		for hijo in fantasma.get_children():
			hijo.queue_free()
		Construccion.dibujar(fantasma, pieza_actual(), mat_fantasma, 0, en_ventana)
		pieza_dibujada = clave
	fantasma.visible = pieza_debajo == null and mueble_debajo == null and coche_debajo == null
	fantasma.global_position = centro
	fantasma.rotation.y = 0.0 if a_lo_largo_x else PI / 2.0
	mat_fantasma.albedo_color = COLOR_BIEN if problema == "" else COLOR_MAL

	mundo.hud.poner_construccion(_texto_panel())


func _texto_panel() -> String:
	var datos := datos_pieza()
	var linea1 := "CONSTRUIR: %s  (%s)" % [datos["nombre"], _texto_coste(datos["coste"])]
	if datos["coste"].is_empty():
		linea1 = "CONSTRUIR: %s" % datos["nombre"]
	if datos.has("herramienta"):
		linea1 += "  ·  hace falta %s" % String(DatosObjetos.OBJETOS[datos["herramienta"]]["nombre"]).to_lower()
	if bajo_tierra():
		linea1 = "BÚNKER · " + linea1
	var linea2: String = datos["descripcion"]
	if pieza_debajo:
		var suya: Dictionary = DatosConstrucciones.PIEZAS[pieza_debajo.pieza]
		linea2 = "E: desmontar %s (recuperas %s)" % [suya["nombre"].to_lower(), _texto_coste(_devolucion(pieza_debajo), false)]
		if pieza_debajo.danada():
			linea2 = "Vida: %d / %d   ·   R: reparar (%s)   ·   %s" % [ceili(pieza_debajo.salud), int(pieza_debajo.salud_max), _texto_coste(suya["reparar"]), linea2]
	elif coche_debajo:
		linea2 = _texto_coche(coche_debajo)
	elif mueble_debajo:
		linea2 = _texto_mueble(mueble_debajo)
	elif problema != "":
		linea2 = problema
	var linea3 := "E / Intro: colocar   ·   R: girar   ·   Q: otra pieza   ·   O: modo libre (desde arriba)   ·   B: salir"
	return linea1 + "\n" + linea2 + "\n" + linea3


# ---------------------------------------------------------------- blindar el coche

func _texto_coche(coche: Node3D) -> String:
	var nivel: int = coche.blindaje
	if nivel >= DatosConstrucciones.BLINDAJE.size():
		return "Coche blindado del todo. Listo para la carretera."
	var b: Dictionary = DatosConstrucciones.BLINDAJE[nivel]
	return "E: blindar el coche con %s (%s) · %s" % [b["nombre"], _texto_coste(b["coste"]), b["descripcion"]]


func _blindar(coche: Node3D) -> void:
	var nivel: int = coche.blindaje
	if nivel >= DatosConstrucciones.BLINDAJE.size():
		mundo.mostrar_mensaje("Ya no se puede blindar más", 1.5)
		return
	var coste: Dictionary = DatosConstrucciones.BLINDAJE[nivel]["coste"]
	var falta := []
	for tipo in coste:
		var nombre: String = DatosObjetos.OBJETOS[tipo]["nombre"]
		if mundo.mochila.cantidad(nombre) < coste[tipo]:
			falta.append("%d %s" % [coste[tipo] - mundo.mochila.cantidad(nombre), nombre.to_lower()])
	if not falta.is_empty():
		mundo.mostrar_mensaje("Para blindarlo te falta: " + ", ".join(falta), 2.0)
		return
	for tipo in coste:
		mundo.mochila.quitar(DatosObjetos.OBJETOS[tipo]["nombre"], coste[tipo])
	coche.blindar(nivel + 1)
	Construccion3D.astillas(mundo, coche.global_position + Vector3(0, 0.8, 0))
	mundo.mostrar_mensaje("Coche blindado: " + DatosConstrucciones.BLINDAJE[nivel]["nombre"], 2.0)


# ---------------------------------------------------------------- desmontar muebles de la casa

func _texto_mueble(mueble: Node3D) -> String:
	var datos: Dictionary = DatosMuebles.DESMONTAR[mueble.get_meta("letra")]
	if mueble.get("registrado") == false:
		return "%s: regístralo antes de desmontarlo (sal con B y pulsa E junto a él)" % datos["nombre"]
	return "E: desmontar %s (tardas %d s y haces ruido · te da %s)" % [
		String(datos["nombre"]).to_lower(), int(datos["segundos"]), _texto_coste(datos["da"], false)]


func _empezar_a_desmontar(mueble: Node3D) -> void:
	if mueble.get("registrado") == false:
		mundo.mostrar_mensaje("Regístralo antes de desmontarlo", 1.5)
		return
	desmontando = mueble
	progreso = 0.0
	espera_martillazo = 0.0


func _seguir_desmontando(delta: float) -> void:
	var datos: Dictionary = DatosMuebles.DESMONTAR[desmontando.get_meta("letra")]
	var plano := Vector2(mundo.jugador.velocity.x, mundo.jugador.velocity.z)
	if plano.length() > 0.5 or not is_instance_valid(desmontando):
		_parar_de_desmontar("Has dejado de desmontar")
		return
	progreso += delta
	espera_martillazo -= delta
	if espera_martillazo <= 0.0:
		# Golpe: el personaje da un martillazo (hace ruido) y saltan astillas
		espera_martillazo = 0.6
		mundo.jugador.tiempo_golpe = 0.3
		var p: Vector3 = Vector3(casilla.x + 0.5, 0.6, casilla.y + 0.5)
		Construccion3D.astillas(mundo, p)
	var total: float = datos["segundos"]
	var lineas := [
		"DESMONTANDO: %s" % datos["nombre"],
		_barra_texto(progreso / total) + "  %d%%" % int(100.0 * progreso / total),
		"Muévete para parar",
	]
	mundo.hud.poner_construccion("\n".join(lineas))
	if progreso >= total:
		var mueble := desmontando
		desmontando = null
		mundo.desmontar_mueble(mueble)
		_actualizar()


func _parar_de_desmontar(mensaje: String) -> void:
	if desmontando == null:
		return
	desmontando = null
	if mensaje != "":
		mundo.mostrar_mensaje(mensaje, 1.2)


func _barra_texto(fraccion: float) -> String:
	var llenos := int(clampf(fraccion, 0.0, 1.0) * 20.0)
	return "[" + "|".repeat(llenos) + ".".repeat(20 - llenos) + "]"


func _texto_coste(coste: Dictionary, con_lo_que_tienes := true) -> String:
	var partes := []
	for tipo in coste:
		var nombre: String = DatosObjetos.OBJETOS[tipo]["nombre"]
		var texto := "%d %s" % [coste[tipo], nombre.to_lower()]
		if con_lo_que_tienes:
			texto += ", tienes %d" % mundo.mochila.cantidad(nombre)
		partes.append(texto)
	return " · ".join(partes)


## Devuelve "" si se puede construir en "casilla", o el motivo por el que no.
func _motivo_no_se_puede() -> String:
	var datos := datos_pieza()
	if datos.has("herramienta"):
		var herramienta: String = DatosObjetos.OBJETOS[datos["herramienta"]]["nombre"]
		if mundo.mochila.cantidad(herramienta) < 1:
			return "Necesitas una %s (se hace en la mesa de trabajo)" % herramienta.to_lower()
	if bajo_tierra():
		return _motivo_bajo_tierra()
	if datos.get("donde", "") == "bunker":
		return "Eso solo se puede hacer bajo tierra, en el búnker"
	# Se puede construir en todo el mundo (no solo en el barrio), menos en el agua y en el límite
	var en_barrio: bool = mundo.rejilla.is_in_boundsv(casilla)
	var mg: Node = mundo.mundo_grande
	if not en_barrio:
		if mg == null:
			return "Ahí no se puede construir: es el borde del mapa"
		if absf(casilla.x + 0.5 - mg.centro.x) > mg.MEDIO_MUNDO - 3.0 or absf(casilla.y + 0.5 - mg.centro.z) > mg.MEDIO_MUNDO - 3.0:
			return "Ahí no se puede construir: es el borde del mundo"
		if mg.bioma(casilla.x + 0.5, casilla.y + 0.5) == "lago":
			return "Ahí no se puede construir: es agua"
	var puerta: Node3D = mundo.puerta_en(casilla)
	var ventana: Node3D = mundo.ventana_en(casilla)
	if datos_pieza().get("solo_en_puertas", false):
		if puerta == null and ventana == null:
			return "La barricada va en una puerta o una ventana: ponte delante de una"
		if puerta and puerta.abierta and not puerta.rota:  # en el hueco de una puerta rota sí se puede
			return "Cierra la puerta para poder atrancarla"
		return _motivo_faltan_materiales()
	if (puerta or ventana) and pieza_actual() == "escotilla":
		return "La entrada del búnker no puede ir en una puerta"
	if puerta or ventana:
		return "En puertas y ventanas solo se puede poner una barricada (Q para elegirla)"
	if mundo._letra(casilla.x, casilla.y) in NO_SE_CONSTRUYE or (en_barrio and mundo.rejilla.is_point_solid(casilla)):
		return "Ahí no se puede construir: ya hay algo"
	# ¿Hay alguien o algo encima? (tú, un infectado, un coche, un mueble...)
	var forma := PhysicsShapeQueryParameters3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.9, 1.0, 0.9)
	forma.shape = caja
	forma.transform = Transform3D(Basis(), Vector3(casilla.x + 0.5, 0.7, casilla.y + 0.5))
	if not mundo.get_world_3d().direct_space_state.intersect_shape(forma, 1).is_empty():
		return "Ahí no se puede construir: hay algo en medio"
	for cosa in get_tree().get_nodes_in_group("interactuables"):
		var p: Vector3 = cosa.global_position
		if floori(p.x) == casilla.x and floori(p.z) == casilla.y and absf(p.y) < 3.0:
			return "Ahí no se puede construir: hay algo en el suelo"
	if pieza_actual() == "escotilla":
		# Debajo no puede haber otro búnker justo pegado (la escalera iría en medio de una sala)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if mundo.bunker.esta_excavada(casilla + Vector2i(dx, dy)) and mundo.construccion_en(casilla + Vector2i(dx, dy), mundo.bunker.PROFUNDIDAD) != null:
					return "Justo debajo hay algo construido en tu búnker"
	return _motivo_faltan_materiales()


## Las normas bajo tierra: se cava al lado de lo cavado, y se construye en lo cavado.
func _motivo_bajo_tierra() -> String:
	var bunker: Node = mundo.bunker
	if pieza_actual() == "cavar":
		var motivo: String = bunker.motivo_no_cavar(casilla)
		return motivo if motivo != "" else _motivo_faltan_materiales()
	if pieza_actual() == "revestir":
		if not bunker.esta_excavada(casilla):
			return "Ahí hay tierra: primero cávalo"
		if bunker.esta_revestida(casilla):
			return "Esta casilla ya es de hormigón"
		return _motivo_faltan_materiales()
	if not bunker.esta_excavada(casilla):
		return "Ahí hay tierra: primero cávalo (Q hasta «Cavar»)"
	if datos_pieza().get("donde", "") == "fuera":
		return "Eso no se puede poner bajo tierra"
	for e in bunker.entradas:
		if is_instance_valid(e) and e.casilla == casilla:
			return "Ahí está la escalera"
	var forma := PhysicsShapeQueryParameters3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.9, 1.0, 0.9)
	forma.shape = caja
	forma.transform = Transform3D(Basis(), Vector3(casilla.x + 0.5, bunker.PROFUNDIDAD + 0.7, casilla.y + 0.5))
	if not mundo.get_world_3d().direct_space_state.intersect_shape(forma, 1).is_empty():
		return "Ahí no se puede construir: hay algo en medio"
	return _motivo_faltan_materiales()


func _motivo_faltan_materiales() -> String:
	var falta := []
	var coste: Dictionary = datos_pieza()["coste"]
	for tipo in coste:
		var nombre: String = DatosObjetos.OBJETOS[tipo]["nombre"]
		var tengo: int = mundo.mochila.cantidad(nombre)
		if tengo < coste[tipo]:
			falta.append("%d %s" % [coste[tipo] - tengo, nombre.to_lower()])
	if not falta.is_empty():
		return "Te falta: " + ", ".join(falta)
	return ""


func colocar() -> void:
	var datos := datos_pieza()
	var pieza := pieza_actual()
	var donde := casilla
	var nivel: float = mundo.jugador.suelo_y
	var a_lo_largo_x := is_equal_approx(fantasma.rotation.y, 0.0)
	var hacer := func() -> void:
		var coste: Dictionary = datos["coste"]
		for tipo in coste:
			if mundo.mochila.cantidad(DatosObjetos.OBJETOS[tipo]["nombre"]) < coste[tipo]:
				mundo.mostrar_mensaje("Te faltan materiales", 1.5)
				return
		for tipo in coste:
			mundo.mochila.quitar(DatosObjetos.OBJETOS[tipo]["nombre"], coste[tipo])
		if pieza == "cavar":
			mundo.bunker.cavar(donde)
			mundo.mostrar_mensaje("Has cavado un metro más de búnker", 1.2)
		elif pieza == "revestir":
			mundo.bunker.revestir_varias([donde])
			mundo.mostrar_mensaje("Casilla revestida de hormigón", 1.2)
		else:
			mundo.crear_construccion(pieza, donde, a_lo_largo_x, 0.0, nivel)
			mundo.mostrar_mensaje("Has construido: " + String(datos["nombre"]).to_lower(), 1.2)
		if datos.has("segundos") and not activo:
			entrar()  # vuelves al modo construcción para seguir cavando
		elif activo:
			_actualizar()
	if datos.has("segundos"):
		if datos.get("herramienta", "") == "p":
			mundo.sacar_pala()  # se cava con la pala en la mano
		salir()  # mientras dura la tarea no se está en el modo construcción
		# Lleva un rato: se hace como talar (barra de progreso, ruido, si te mueves paras)
		var marca: Node3D = mundo.bunker.marca
		marca.global_position = Vector3(donde.x + 0.5, nivel, donde.y + 0.5)
		var titulo := "CAVANDO" if pieza == "cavar" else "CONSTRUYENDO: " + String(datos["nombre"]).to_upper()
		mundo.empezar_tarea(marca, titulo, float(datos["segundos"]), hacer)
	else:
		hacer.call()


## Lo que se recupera al desmontar: todo si está entera; si está dañada, en proporción.
func _devolucion(p: Node3D) -> Dictionary:
	var coste: Dictionary = DatosConstrucciones.PIEZAS[p.pieza]["coste"]
	var vuelve := {}
	for tipo in coste:
		vuelve[tipo] = ceili(coste[tipo] * p.salud / p.salud_max)
	return vuelve


## Deja la pieza como nueva, si llevas los materiales.
func reparar(p: Node3D) -> void:
	var datos: Dictionary = DatosConstrucciones.PIEZAS[p.pieza]
	if not p.danada():
		mundo.mostrar_mensaje("No le hace falta: está entera", 1.2)
		return
	var coste: Dictionary = datos["reparar"]
	for tipo in coste:
		if mundo.mochila.cantidad(DatosObjetos.OBJETOS[tipo]["nombre"]) < coste[tipo]:
			mundo.mostrar_mensaje("Para repararla necesitas " + _texto_coste(coste, false), 1.8)
			return
	for tipo in coste:
		mundo.mochila.quitar(DatosObjetos.OBJETOS[tipo]["nombre"], coste[tipo])
	p.reparar()
	mundo.mostrar_mensaje("Has reparado: " + datos["nombre"].to_lower(), 1.2)


## Quita una pieza y devuelve sus materiales (si no caben, caen al suelo).
func desmontar(p: Node3D) -> void:
	var datos: Dictionary = DatosConstrucciones.PIEZAS[p.pieza]
	var coste := _devolucion(p)
	for tipo in coste:
		var metidos: int = mundo.mochila.anadir(tipo, coste[tipo])
		if metidos < coste[tipo]:
			mundo.soltar_en_suelo(tipo, coste[tipo] - metidos)
	mundo.quitar_construccion(p)
	mundo.mostrar_mensaje("Has desmontado: " + datos["nombre"].to_lower(), 1.2)

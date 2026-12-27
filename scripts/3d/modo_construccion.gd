extends Node3D
## MODO CONSTRUCCIÓN (tecla B)
## Se construye en la casilla que señalas con el ratón (hasta ALCANCE metros de ti); con el mando,
## o si no usas el ratón, en la casilla que hay justo delante del personaje. En primera persona,
## donde miras.
## Se ve una cuadrícula en el suelo y la pieza en transparente:
## verde si se puede poner ahí, roja si no (y abajo se explica por qué).
## Teclas: E o Intro = colocar · R = girar · Q = cambiar de pieza · B = salir.
## Las paredes (vallas, muros, chapa) se colocan solas en la buena dirección: si a los lados
## hay otras paredes, se unen con ellas, y si hay una a un lado y otra delante o detrás,
## se pone en forma de L para cerrar la esquina. Con R se elige a mano:
## automática → recta ─ → recta │ → esquinas └ ┌ ┐ ┘ → automática...
## Sobre una pieza tuya: E = desmontarla (recuperas materiales) · R = repararla si está dañada.
## Sobre un mueble de casa (armario, cama, sofá...): E = desmontarlo para sacar materiales.
## Tardas unos segundos, haces ruido (los infectados lo oyen) y si te mueves, paras.

const DatosConstrucciones = preload("res://datos/construcciones.gd")
const DatosObjetos = preload("res://datos/objetos.gd")
const DatosMuebles = preload("res://datos/muebles.gd")
const Construccion3D = preload("res://scripts/3d/construccion_3d.gd")
const Construccion = preload("res://scripts/3d/construccion_3d.gd")
const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")
const NO_SE_CONSTRUYE := "#DOFTrGNUVXABSEWJ"  # letras del mapa donde no se puede construir

const COLOR_BIEN := Color(0.35, 1.0, 0.45, 0.45)
const COLOR_MAL := Color(1.0, 0.25, 0.2, 0.45)

var mundo: Node3D  # lo pone el mundo
var activo := false
var libre := false  # modo libre (tecla O): desde arriba con el ratón, ver scripts/3d/modo_libre.gd
var modo_libre: Node3D
var indice_pieza := 0
var giro := 0  # R: 0 = automático; paredes: 1 = recta ─, 2 = recta │, 3..6 = esquinas · otras piezas: 1 = girada
const ALCANCE := 4.5  # metros hasta donde llega el ratón (o la mirada en primera persona)
var _pies := 0  # la cama: hacia dónde van los pies (Construccion.PIES)
const NOMBRES_GIRO := ["automatic", "straight ─", "straight │", "corner └", "corner ┌", "corner ┐", "corner ┘"]
var _x := true  # cómo quedaría la pieza (lo calcula _actualizar)
var _esquina := -1
var _usa_raton := false  # true desde que mueves el ratón; false si usas el mando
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
	giro = 0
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
		elif datos_pieza().get("esquina", false):
			giro = (giro + 1) % NOMBRES_GIRO.size()
		else:
			giro = (giro + 1) % (4 if pieza_actual() == "cama" else 2)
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
	var y: float = mundo.jugador.suelo_y
	casilla = Vector2i(floori(j.x), floori(j.z)) + dir
	var apuntada := _casilla_apuntada(y)
	if apuntada != Vector2i(-99999, -99999):
		casilla = apuntada
		var hacia := Vector2(casilla.x + 0.5 - j.x, casilla.y + 0.5 - j.z)
		if hacia.length() > 0.3:  # la pieza se pone "atravesada" según desde dónde la miras
			dir = Vector2i(signi(roundi(hacia.x)), 0) if absf(hacia.x) > absf(hacia.y) else Vector2i(0, signi(roundi(hacia.y)))
	var abajo := bajo_tierra()
	_calcular_forma(dir, y)
	var hueco: Node3D = null if abajo else _hueco_en(casilla)
	if hueco and datos_pieza().get("solo_en_puertas", false):
		_x = hueco.horizontal
		_esquina = -1

	pieza_debajo = null
	for p in get_tree().get_nodes_in_group("construcciones"):
		if p.ocupa(casilla) and absf(p.nivel - y) < 1.0 and not p.is_queued_for_deletion():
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
	var es_cama := pieza_actual() == "cama"
	if es_cama:
		_pies = (Construccion.PIES.find(dir) + giro) % 4  # la almohada, de tu lado; los pies, hacia el otro
		if giro == 0 and mundo.motivo_pies_de_cama(casilla, y, _pies) != "":
			_pies = maxi(mundo.pies_de_cama(casilla, y, _pies), 0)
		if problema == "":
			problema = mundo.motivo_pies_de_cama(casilla, y, _pies)

	var centro := Vector3(casilla.x + 0.5, y, casilla.y + 0.5)
	if not abajo:
		centro.y += MundoVivo.altura(centro)  # en una loma, la pieza fantasma va sobre el suelo
	cuadricula.global_position = Vector3(centro.x, centro.y + 0.03, centro.z)
	mat_cuadricula.set_shader_parameter("centro", Vector2(centro.x, centro.z))
	mat_cuadricula.set_shader_parameter("casilla", Vector2(casilla))
	mat_cuadricula.set_shader_parameter("color_linea", Color(1, 1, 1, 1) if problema == "" else Color(1, 0.6, 0.5, 1))

	var en_ventana := not abajo and mundo.ventana_en(casilla) != null
	var clave := pieza_actual() + ("_ventana" if en_ventana else "") + "_%d" % _esquina
	if pieza_dibujada != clave:
		for hijo in fantasma.get_children():
			hijo.queue_free()
		Construccion.dibujar_forma(fantasma, pieza_actual(), _esquina, mat_fantasma, 0, en_ventana)
		pieza_dibujada = clave
	fantasma.visible = pieza_debajo == null and mueble_debajo == null and coche_debajo == null
	fantasma.global_position = centro
	fantasma.rotation.y = 0.0 if _x or _esquina >= 0 else PI / 2.0
	if es_cama:
		fantasma.global_position += Vector3(Construccion.PIES[_pies].x, 0, Construccion.PIES[_pies].y) * 0.5
		fantasma.rotation.y = -_pies * PI / 2.0
	mat_fantasma.albedo_color = COLOR_BIEN if problema == "" else COLOR_MAL

	mundo.hud.poner_construccion(_texto_panel())


## La casilla que señalas: con el ratón (vista de arriba) o con la mirada (primera persona).
## Devuelve (-99999, -99999) si no señalas nada cerca (entonces vale la de delante de ti).
func _casilla_apuntada(y: float) -> Vector2i:
	var nada := Vector2i(-99999, -99999)
	var cam: Camera3D = mundo.camara
	if cam == null or mundo.get("coche_actual") != null:
		return nada
	var desde: Vector3
	var rayo: Vector3
	if mundo.primera_persona:
		desde = cam.global_position
		rayo = -cam.global_basis.z
	elif _usa_raton:
		var raton := get_viewport().get_mouse_position()
		if not get_viewport().get_visible_rect().has_point(raton):
			return nada
		desde = cam.project_ray_origin(raton)
		rayo = cam.project_ray_normal(raton)
	else:
		return nada
	if rayo.y > -0.02:
		return nada  # mira al cielo
	var punto := desde + rayo * ((y - desde.y) / rayo.y)
	var j: Vector3 = mundo.jugador.global_position
	if Vector2(punto.x - j.x, punto.z - j.z).length() > ALCANCE:
		return nada
	return Vector2i(floori(punto.x), floori(punto.z))


## Cómo queda la pieza (recta en X, recta en Z o esquina) según R y las paredes de al lado.
func _calcular_forma(dir: Vector2i, y: float) -> void:
	_esquina = -1
	var atravesada := dir.y != 0  # por defecto, de lado a lado delante de ti
	if not datos_pieza().get("esquina", false):
		_x = atravesada != (giro == 1)
		return
	match giro:
		1:
			_x = true
			return
		2:
			_x = false
			return
		3, 4, 5, 6:
			_esquina = [0, 1, 2, 3][giro - 3]  # └ ┌ ┐ ┘ = norte-este, este-sur, sur-oeste, oeste-norte
			_x = true
			return
	# Automático: mira qué paredes de al lado llegan hasta esta casilla
	var une := []
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		var c: Vector2i = casilla + d
		var vecina: Node3D = mundo.construccion_en(c, y)
		if vecina and _es_pared(vecina) and vecina.llega_a(-d):
			une.append(d)
		elif y > -1.0 and mundo.rejilla.is_in_boundsv(c) and mundo._letra(c.x, c.y) in "#O":
			une.append(d)  # la pared de una casa
	var en_x := une.filter(func(d): return d.y == 0)
	var en_z := une.filter(func(d): return d.x == 0)
	if en_x.size() == 1 and en_z.size() == 1:
		for k in Construccion.BRAZOS.size():
			if en_x[0] in Construccion.BRAZOS[k] and en_z[0] in Construccion.BRAZOS[k]:
				_esquina = k
		_x = true
	elif not en_x.is_empty() and en_z.is_empty():
		_x = true
	elif not en_z.is_empty() and en_x.is_empty():
		_x = false
	else:
		_x = atravesada


func _es_pared(p: Node3D) -> bool:
	return DatosConstrucciones.PIEZAS[p.pieza].get("esquina", false) or p.pieza in ["puerta", "hormigon", "puerta_blindada"]


func _input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion and evento.relative.length() > 1.5:
		_usa_raton = true
	elif evento is InputEventJoypadMotion and absf(evento.axis_value) > 0.5:
		_usa_raton = false
	elif evento is InputEventJoypadButton:
		_usa_raton = false


func _texto_panel() -> String:
	var datos := datos_pieza()
	var linea1 := "BUILD: %s  (%s)" % [datos["nombre"], _texto_coste(datos["coste"])]
	if datos["coste"].is_empty():
		linea1 = "BUILD: %s" % datos["nombre"]
	if datos.has("herramienta"):
		linea1 += "  ·  needs %s" % String(DatosObjetos.OBJETOS[datos["herramienta"]]["nombre"]).to_lower()
	if bajo_tierra():
		linea1 = "BUNKER · " + linea1
	var linea2: String = datos["descripcion"]
	if pieza_debajo:
		var suya: Dictionary = DatosConstrucciones.PIEZAS[pieza_debajo.pieza]
		linea2 = "E: dismantle %s (you get back %s)" % [suya["nombre"].to_lower(), _texto_coste(_devolucion(pieza_debajo), false)]
		if pieza_debajo.has_meta("refugio"):
			linea2 += "  ·  It belongs to %s: stealing!" % pieza_debajo.get_meta("refugio").dueno_nombre
		if pieza_debajo.danada():
			linea2 = "Health: %d / %d   ·   R: repair (%s)   ·   %s" % [ceili(pieza_debajo.salud), int(pieza_debajo.salud_max), _texto_coste(suya["reparar"]), linea2]
	elif coche_debajo:
		linea2 = _texto_coche(coche_debajo)
	elif mueble_debajo:
		linea2 = _texto_mueble(mueble_debajo)
	elif problema != "":
		linea2 = problema
	var forma := ""
	if datos.get("esquina", false):
		forma = " (%s)" % NOMBRES_GIRO[giro]
	if mundo.hud.get("pistas"):
		# HUD nuevo: las teclas van en las pistas (pistas_contexto); el panel deja el nombre y el coste
		return linea1 + "\n" + linea2.replace("E: ", "").replace("R: ", "")
	var donde := "mouse: where   ·   " if _usa_raton and not mundo.primera_persona else ""
	var linea3 := donde + "E / Enter: place   ·   R: rotate%s   ·   Q: next piece   ·   O: free mode   ·   B / Esc: exit" % forma
	return linea1 + "\n" + linea2 + "\n" + linea3


## Pistas de teclas del modo construcción para el HUD nuevo (scripts/hud/pistas_teclas.gd).
## Las que llevan "aprender" solo salen las primeras veces.
func pistas_contexto() -> Array:
	if libre:
		return []  # el modo libre (O) tiene su propio panel con sus teclas
	if desmontando:
		return [{"accion": "@mover", "texto": "Stop"}]
	var lista: Array = []
	if pieza_debajo:
		lista.append({"accion": "interactuar", "texto": "Dismantle", "detalle": "get back " + _texto_coste(_devolucion(pieza_debajo), false)})
		if pieza_debajo.danada():
			var suya: Dictionary = DatosConstrucciones.PIEZAS[pieza_debajo.pieza]
			lista.append({"accion": "construir_girar", "texto": "Repair", "detalle": _texto_coste(suya["reparar"], false)})
	elif coche_debajo:
		if coche_debajo.blindaje < DatosConstrucciones.BLINDAJE.size():
			lista.append({"accion": "interactuar", "texto": "Armour car"})
	elif mueble_debajo:
		if mueble_debajo.get("registrado") != false:
			lista.append({"accion": "interactuar", "texto": "Dismantle"})
	elif problema == "":
		lista.append({"accion": "interactuar", "texto": "Place"})
	lista.append({"accion": "construir_pieza", "texto": "Next piece"})
	lista.append({"accion": "construir", "texto": "Exit"})
	if pieza_debajo == null:
		var forma: String = NOMBRES_GIRO[giro] if datos_pieza().get("esquina", false) else ""
		lista.append({"accion": "construir_girar", "texto": "Rotate", "detalle": forma, "aprender": "construir_girar"})
	lista.append({"accion": "construir_libre", "texto": "Free mode", "aprender": "construir_libre"})
	return lista


# ---------------------------------------------------------------- blindar el coche

func _texto_coche(coche: Node3D) -> String:
	var nivel: int = coche.blindaje
	if nivel >= DatosConstrucciones.BLINDAJE.size():
		return "Car fully armoured. Ready for the road."
	var b: Dictionary = DatosConstrucciones.BLINDAJE[nivel]
	return "E: armour the car with %s (%s) · %s" % [b["nombre"], _texto_coste(b["coste"]), b["descripcion"]]


func _blindar(coche: Node3D) -> void:
	var nivel: int = coche.blindaje
	if nivel >= DatosConstrucciones.BLINDAJE.size():
		mundo.mostrar_mensaje("It can't be armoured any further", 1.5)
		return
	var coste: Dictionary = DatosConstrucciones.BLINDAJE[nivel]["coste"]
	var falta := []
	for tipo in coste:
		var nombre: String = DatosObjetos.OBJETOS[tipo]["nombre"]
		if mundo.mochila.cantidad(nombre) < coste[tipo]:
			falta.append("%d %s" % [coste[tipo] - mundo.mochila.cantidad(nombre), nombre.to_lower()])
	if not falta.is_empty():
		mundo.mostrar_mensaje("To armour it you need: " + ", ".join(falta), 2.0)
		return
	for tipo in coste:
		mundo.mochila.quitar(DatosObjetos.OBJETOS[tipo]["nombre"], coste[tipo])
	coche.blindar(nivel + 1)
	_sonar("golpe_metal_1", coche.global_position)
	Construccion3D.astillas(mundo, coche.global_position + Vector3(0, 0.8, 0))
	mundo.mostrar_mensaje("Car armoured: " + DatosConstrucciones.BLINDAJE[nivel]["nombre"], 2.0)


# ---------------------------------------------------------------- desmontar muebles de la casa

func _texto_mueble(mueble: Node3D) -> String:
	var datos: Dictionary = DatosMuebles.DESMONTAR[mueble.get_meta("letra")]
	if mueble.get("registrado") == false:
		return "%s: search it before dismantling it (exit with B and press E next to it)" % datos["nombre"]
	return "E: dismantle %s (takes %d s and makes noise · gives %s)" % [
		String(datos["nombre"]).to_lower(), int(datos["segundos"]), _texto_coste(datos["da"], false)]


func _empezar_a_desmontar(mueble: Node3D) -> void:
	if mueble.get("registrado") == false:
		mundo.mostrar_mensaje("Search it before dismantling it", 1.5)
		return
	desmontando = mueble
	progreso = 0.0
	espera_martillazo = 0.0


func _seguir_desmontando(delta: float) -> void:
	if not is_instance_valid(desmontando):  # (se rompió o se lo llevaron)
		desmontando = null
		return
	var datos: Dictionary = DatosMuebles.DESMONTAR[desmontando.get_meta("letra")]
	var plano := Vector2(mundo.jugador.velocity.x, mundo.jugador.velocity.z)
	if plano.length() > 0.5:
		_parar_de_desmontar("You stopped dismantling")
		return
	progreso += delta
	espera_martillazo -= delta
	if espera_martillazo <= 0.0:
		# Golpe: el personaje da un martillazo (hace ruido) y saltan astillas
		espera_martillazo = 0.6
		mundo.jugador.tiempo_golpe = 0.3
		var p: Vector3 = Vector3(casilla.x + 0.5, _suelo(casilla) + 0.6, casilla.y + 0.5)
		Construccion3D.astillas(mundo, p)
		_sonar("mueble_madera_%d" % (randi() % 3 + 1), p)
	var total: float = datos["segundos"]
	var lineas := [
		"DISMANTLING: %s" % datos["nombre"],
		_barra_texto(progreso / total) + "  %d%%" % int(100.0 * progreso / total),
		"Move to stop",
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
			texto += ", you have %d" % mundo.mochila.cantidad(nombre)
		partes.append(texto)
	return " · ".join(partes)


## Altura del suelo de una casilla (planta baja): donde se apoyaría la pieza.
func _suelo(c: Vector2i) -> float:
	return MundoVivo.altura(Vector3(c.x + 0.5, 0.0, c.y + 0.5))


func _sonar(nombre: String, punto: Vector3) -> void:
	var ef := EfectosFisica.de(self)
	if ef:
		ef.sonar(nombre, punto, 0.8)


## Devuelve "" si se puede construir en "casilla", o el motivo por el que no.
func _motivo_no_se_puede() -> String:
	var datos := datos_pieza()
	if datos.has("herramienta"):
		var herramienta: String = DatosObjetos.OBJETOS[datos["herramienta"]]["nombre"]
		if mundo.mochila.cantidad(herramienta) < 1:
			return "You need a %s (craft it at the workbench)" % herramienta.to_lower()
	if bajo_tierra():
		return _motivo_bajo_tierra()
	if datos.get("donde", "") == "bunker":
		return "That can only be done underground, in the bunker"
	# Se puede construir en todo el mundo (no solo en el barrio), menos en el agua y en el límite
	var en_barrio: bool = mundo.rejilla.is_in_boundsv(casilla)
	var mg: Node = mundo.mundo_grande
	if not en_barrio:
		if mg == null:
			return "You can't build there: it's the edge of the map"
		if absf(casilla.x + 0.5 - mg.centro.x) > mg.MEDIO_MUNDO - 3.0 or absf(casilla.y + 0.5 - mg.centro.z) > mg.MEDIO_MUNDO - 3.0:
			return "You can't build there: it's the edge of the world"
		if mg.bioma(casilla.x + 0.5, casilla.y + 0.5) == "lago":
			return "You can't build there: it's water"
	var puerta: Node3D = mundo.puerta_en(casilla)
	var ventana: Node3D = mundo.ventana_en(casilla)
	if datos_pieza().get("solo_en_puertas", false):
		if puerta == null and ventana == null:
			return "Barricades go on a door or a window: stand in front of one"
		if puerta and puerta.abierta and not puerta.rota:  # en el hueco de una puerta rota sí se puede
			return "Close the door to barricade it"
		return _motivo_faltan_materiales()
	if (puerta or ventana) and pieza_actual() == "escotilla":
		return "The bunker entrance can't go on a door"
	if puerta or ventana:
		return "Only a barricade can go on doors and windows (Q to select it)"
	if mundo._letra(casilla.x, casilla.y) in NO_SE_CONSTRUYE or (en_barrio and mundo.rejilla.is_point_solid(casilla)):
		return "You can't build there: something's already there"
	var piso := _suelo(casilla)
	if absf(mundo.jugador.global_position.y - piso) > 1.6:  # en un piso de arriba o en un techo: la pieza caería abajo
		return "You can only build at ground level"
	# ¿Hay alguien o algo encima? (tú, un infectado, un coche, un mueble...)
	var forma := PhysicsShapeQueryParameters3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.9, 1.0, 0.9)
	forma.shape = caja
	forma.transform = Transform3D(Basis(), Vector3(casilla.x + 0.5, piso + 0.75, casilla.y + 0.5))
	if not mundo.get_world_3d().direct_space_state.intersect_shape(forma, 1).is_empty():
		return "You can't build there: something's in the way"
	for cosa in get_tree().get_nodes_in_group("interactuables"):
		var p: Vector3 = cosa.global_position
		if floori(p.x) == casilla.x and floori(p.z) == casilla.y and absf(p.y - piso) < 2.4:
			return "You can't build there: there's something on the ground"
	if pieza_actual() == "escotilla":
		# Debajo no puede haber otro búnker justo pegado (la escalera iría en medio de una sala)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if mundo.bunker.esta_excavada(casilla + Vector2i(dx, dy)) and mundo.construccion_en(casilla + Vector2i(dx, dy), mundo.bunker.PROFUNDIDAD) != null:
					return "There's something built right below, in your bunker"
	return _motivo_faltan_materiales()


## Las normas bajo tierra: se cava al lado de lo cavado, y se construye en lo cavado.
func _motivo_bajo_tierra() -> String:
	var bunker: Node = mundo.bunker
	if pieza_actual() == "cavar":
		var motivo: String = bunker.motivo_no_cavar(casilla)
		return motivo if motivo != "" else _motivo_faltan_materiales()
	if pieza_actual() == "revestir":
		if not bunker.esta_excavada(casilla):
			return "That's solid earth: dig it first"
		if bunker.esta_revestida(casilla):
			return "This tile is already concrete"
		return _motivo_faltan_materiales()
	if not bunker.esta_excavada(casilla):
		return "That's solid earth: dig it first (Q until «Dig»)"
	if datos_pieza().get("donde", "") == "fuera":
		return "That can't go underground"
	for e in bunker.entradas:
		if is_instance_valid(e) and e.casilla == casilla:
			return "The ladder is there"
	var forma := PhysicsShapeQueryParameters3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.9, 1.0, 0.9)
	forma.shape = caja
	forma.transform = Transform3D(Basis(), Vector3(casilla.x + 0.5, bunker.PROFUNDIDAD + 0.7, casilla.y + 0.5))
	if not mundo.get_world_3d().direct_space_state.intersect_shape(forma, 1).is_empty():
		return "You can't build there: something's in the way"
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
		return "You need: " + ", ".join(falta)
	return ""


func colocar() -> void:
	var datos := datos_pieza()
	var pieza := pieza_actual()
	var donde := casilla
	var nivel: float = mundo.jugador.suelo_y
	var a_lo_largo_x := _x
	var esquina := _pies if pieza == "cama" else _esquina
	var hacer := func() -> void:
		var coste: Dictionary = datos["coste"]
		for tipo in coste:
			if mundo.mochila.cantidad(DatosObjetos.OBJETOS[tipo]["nombre"]) < coste[tipo]:
				mundo.mostrar_mensaje("You're missing materials", 1.5)
				return
		for tipo in coste:
			mundo.mochila.quitar(DatosObjetos.OBJETOS[tipo]["nombre"], coste[tipo])
		if pieza == "cavar":
			mundo.bunker.cavar(donde)
			mundo.mostrar_mensaje("You dug one more metre of bunker", 1.2)
		elif pieza == "revestir":
			mundo.bunker.revestir_varias([donde])
			mundo.mostrar_mensaje("Tile lined with concrete", 1.2)
		else:
			mundo.avisar_techo = true
			mundo.crear_construccion(pieza, donde, a_lo_largo_x, 0.0, nivel, esquina).recien_puesta()
			Registro.anotar("construir", {"pieza": pieza})
			mundo.mostrar_mensaje("You built: " + String(datos["nombre"]).to_lower(), 1.2)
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
		if nivel > -1.0:
			marca.global_position.y += MundoVivo.altura(marca.global_position)
		var titulo := "DIGGING" if pieza == "cavar" else "BUILDING: " + String(datos["nombre"]).to_upper()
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
		mundo.mostrar_mensaje("It doesn't need it: it's intact", 1.2)
		return
	var coste: Dictionary = datos["reparar"]
	for tipo in coste:
		if mundo.mochila.cantidad(DatosObjetos.OBJETOS[tipo]["nombre"]) < coste[tipo]:
			mundo.mostrar_mensaje("To repair it you need " + _texto_coste(coste, false), 1.8)
			return
	for tipo in coste:
		mundo.mochila.quitar(DatosObjetos.OBJETOS[tipo]["nombre"], coste[tipo])
	p.reparar()
	p.martillazos()
	mundo.mostrar_mensaje("You repaired: " + datos["nombre"].to_lower(), 1.2)


## Quita una pieza y devuelve sus materiales (si no caben, caen al suelo).
func desmontar(p: Node3D) -> void:
	var datos: Dictionary = DatosConstrucciones.PIEZAS[p.pieza]
	var coste := _devolucion(p)
	for tipo in coste:
		var metidos: int = mundo.mochila.anadir(tipo, coste[tipo])
		if metidos < coste[tipo]:
			mundo.soltar_en_suelo(tipo, coste[tipo] - metidos)
	_sonar("mueble_madera_2", p.global_position)
	Construccion3D.astillas(mundo, p.global_position + Vector3(0, 0.6, 0))
	Red.extra.base.desmontada(p, coste)
	mundo.quitar_construccion(p)
	mundo.mostrar_mensaje("You dismantled: " + datos["nombre"].to_lower(), 1.2)
	if p.has_meta("refugio") and is_instance_valid(p.get_meta("refugio")):
		p.get_meta("refugio").pieza_quitada(p)  # P3-51: era del refugio de alguien (es robar)

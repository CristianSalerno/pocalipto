extends Node3D
## MODO LIBRE DE CONSTRUCCIÓN (tecla O, de "obra"): la cámara sube y ves tu base desde arriba, como un plano.
## El personaje se queda quieto. Con el ratón vas dibujando un PROYECTO (piezas en azul) y,
## cuando lo tienes, Intro lo construye todo de golpe si llevas los materiales (y la pala si hay que
## cavar). Construirlo lleva su tiempo: el reloj del juego avanza (y te da hambre y sed).
##
## Teclas:
##   Clic izquierdo .... añadir al proyecto. Arrastrando: una fila de piezas, o una habitación entera.
##   Clic derecho ...... quitar del proyecto (o desmontar algo ya construido, y recuperas materiales).
##   Q / E ............. cambiar de herramienta (piezas, "Habitación", cavar, revestir y los planos).
##   R ................. girar la pieza o el plano.
##   Intro ............. construir todo el proyecto.
##   Retroceso ......... borrar el proyecto.
##   WASD / flechas .... mover la vista · Rueda o Z / X: acercar y alejar.
##   O o B ............. salir (el proyecto se queda guardado hasta que lo construyas o lo borres).
##
## Herramienta "Habitación": arrastras un rectángulo. En la superficie pone paredes de hormigón
## alrededor y suelo de hormigón dentro; en el búnker cava y reviste de hormigón todo el rectángulo.

const DatosConstrucciones = preload("res://datos/construcciones.gd")
const DatosObjetos = preload("res://datos/objetos.gd")
const DatosPlanos = preload("res://datos/planos.gd")
const Construccion = preload("res://scripts/3d/construccion_3d.gd")
const NO_SE_CONSTRUYE := "#DOFTrGNUVXABSEWJ"  # letras del mapa del barrio donde no se puede construir

## Minutos de juego que lleva hacer cada cosa en el modo libre
const MINUTOS := {"cavar": 1.5, "revestir": 1.0, "escotilla": 20.0, "hormigon": 4.0}
const MINUTOS_PIEZA := 3.0

var mundo: Node3D
var construccion: Node3D
var activo := false
var indice := 0
var giro := 0  # 0..3 (cuartos de vuelta)
var foco := Vector3.ZERO  # el punto al que mira la cámara
var plan := {}  # clave -> {"tipo", "casilla", "x", "nivel"}
var cursor := Vector2i.ZERO
var arrastrando := false
var desde := Vector2i.ZERO
var _izq_antes := false
var _der_antes := false
var _borrar_antes := false
var _clave_vista := ""
var _plan_cambiado := true
var _nivel_dibujado := 99.0

var fantasmas: Node3D  # el proyecto, en azul
var vista_previa: Node3D  # lo que se añadiría con el clic (verde o rojo)
var mat_plan: StandardMaterial3D
var mat_bien: StandardMaterial3D
var mat_mal: StandardMaterial3D
var mat_tierra: StandardMaterial3D
var mat_suelo: StandardMaterial3D
var mat_cursor: StandardMaterial3D
var marco_cursor: MeshInstance3D


func _ready() -> void:
	mat_plan = _transparente(Color(0.2, 0.5, 1.0, 0.6))
	mat_bien = _transparente(Color(0.35, 1.0, 0.45, 0.5))
	mat_mal = _transparente(Color(1.0, 0.25, 0.2, 0.5))
	mat_tierra = _transparente(Color(0.6, 0.42, 0.22, 0.55))
	mat_suelo = _transparente(Color(0.45, 0.75, 1.0, 0.5))
	mat_cursor = _transparente(Color(1, 1, 1, 0.35))
	fantasmas = Node3D.new()
	add_child(fantasmas)
	vista_previa = Node3D.new()
	add_child(vista_previa)
	marco_cursor = MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(0.96, 0.96)
	marco_cursor.mesh = plano
	marco_cursor.material_override = mat_cursor
	add_child(marco_cursor)
	visible = false


func _transparente(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


# ---------------------------------------------------------------- herramientas

func bajo_tierra() -> bool:
	return mundo.jugador.suelo_y < -1.0


func nivel_vista() -> float:
	return mundo.jugador.suelo_y


## Lo que se puede elegir con Q / E: "habitacion", piezas y "plano:N".
func herramientas() -> Array:
	var lista: Array = ["habitacion"]
	for p in (DatosConstrucciones.ORDEN_BUNKER if bajo_tierra() else DatosConstrucciones.ORDEN):
		if p != "barricada":
			lista.append(p)
	for i in DatosPlanos.PLANOS.size():
		lista.append("plano:%d" % i)
	return lista


func herramienta() -> String:
	var l := herramientas()
	return l[posmod(indice, l.size())]


func _nombre_herramienta(h: String) -> String:
	if h == "habitacion":
		return "Concrete room"
	if h.begins_with("plano:"):
		return "Blueprint: " + String(DatosPlanos.PLANOS[int(h.substr(6))]["nombre"])
	return DatosConstrucciones.PIEZAS[h]["nombre"]


func _descripcion_herramienta(h: String) -> String:
	if h == "habitacion":
		if bajo_tierra():
			return "Drag a rectangle: it gets dug out and lined with concrete (floor, ceiling and walls)."
		return "Drag a rectangle: concrete walls around and a floor inside (then add a door)."
	if h.begins_with("plano:"):
		var p: Dictionary = DatosPlanos.PLANOS[int(h.substr(6))]
		var donde := " (It must touch what's already dug.)" if bajo_tierra() else " (Click where the hatch goes.)"
		return String(p["descripcion"]) + donde
	return DatosConstrucciones.PIEZAS[h]["descripcion"]


# ---------------------------------------------------------------- entrar y salir

func empezar() -> void:
	activo = true
	visible = true
	foco = mundo.jugador.global_position
	mundo.jugador.puede_moverse = false
	mundo.jugador.velocity = Vector3.ZERO
	_plan_cambiado = true
	_clave_vista = ""


func terminar() -> void:
	activo = false
	visible = false
	arrastrando = false
	mundo.jugador.puede_moverse = true
	mundo.camara.projection = Camera3D.PROJECTION_PERSPECTIVE
	mundo.hud.poner_construccion("")


## La cámara: desde arriba, casi en vertical, sin perspectiva (como un plano).
func colocar_camara(camara: Camera3D, _delta: float) -> void:
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = clampf(20.0 * mundo.zoom, 9.0, 34.0)
	var alto := 40.0 if not bajo_tierra() else 9.0  # bajo tierra, la cámara no puede salir a la superficie
	var desde_aqui := Vector3(foco.x, nivel_vista() + alto, foco.z + alto * 0.27)
	camara.global_position = desde_aqui
	camara.look_at(Vector3(foco.x, nivel_vista(), foco.z), Vector3.UP)


# ---------------------------------------------------------------- cada fotograma

func actualizar(delta: float) -> void:
	# Mover la vista con WASD
	var mover := Vector2(Input.get_axis("mover_izquierda", "mover_derecha"), Input.get_axis("mover_arriba", "mover_abajo"))
	foco += Vector3(mover.x, 0, mover.y) * mundo.camara.size * 0.8 * delta
	# Casilla bajo el ratón
	var cam: Camera3D = mundo.camara
	var raton := get_viewport().get_mouse_position()
	var origen := cam.project_ray_origin(raton)
	var dir := cam.project_ray_normal(raton)
	if absf(dir.y) > 0.001:
		var t := (nivel_vista() - origen.y) / dir.y
		var punto := origen + dir * t
		cursor = Vector2i(floori(punto.x), floori(punto.z))
	marco_cursor.global_position = Vector3(cursor.x + 0.5, nivel_vista() + 0.04, cursor.y + 0.5)
	if _nivel_dibujado != nivel_vista():
		_plan_cambiado = true
	# Teclas
	if Input.is_action_just_pressed("construir_pieza"):
		indice += 1
		giro = 0
	if Input.is_action_just_pressed("interactuar"):
		indice -= 1
		giro = 0
	if Input.is_action_just_pressed("construir_girar"):
		giro = (giro + 1) % 4
	if Input.is_action_just_pressed("construir_colocar"):
		construir_todo()
	var borrar := Input.is_physical_key_pressed(KEY_BACKSPACE)
	if borrar and not _borrar_antes and not plan.is_empty():
		plan.clear()
		_plan_cambiado = true
		mundo.mostrar_mensaje("Project cleared", 1.2)
	_borrar_antes = borrar
	# Ratón
	var izq := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var der := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if izq and not _izq_antes:
		arrastrando = true
		desde = cursor
	if not izq and _izq_antes and arrastrando:
		arrastrando = false
		var items := _items_herramienta(desde, cursor)
		var problema := _problema_plano(items)
		if problema != "":
			mundo.mostrar_mensaje(problema, 2.0)
		else:
			_anadir(items)
	if der and not _der_antes:
		arrastrando = false
		_quitar(cursor)
	_izq_antes = izq
	_der_antes = der
	# Dibujos
	if _plan_cambiado:
		_dibujar_plan()
	_dibujar_vista_previa()
	mundo.hud.poner_construccion(_texto_panel())


# ---------------------------------------------------------------- qué añade cada herramienta

func _item(tipo: String, c: Vector2i, x: bool, nivel: float) -> Dictionary:
	return {"tipo": tipo, "casilla": c, "x": x, "nivel": nivel}


func _clave(it: Dictionary) -> String:
	var capa: String = it["tipo"] if it["tipo"] in ["cavar", "revestir"] else "pieza"
	return "%d,%d,%d,%s" % [it["casilla"].x, it["casilla"].y, int(it["nivel"]), capa]


## Lo que añadiría la herramienta arrastrando de "a" a "b" (o con un clic, si a == b).
func _items_herramienta(a: Vector2i, b: Vector2i) -> Array:
	var h := herramienta()
	var n := nivel_vista()
	var items := []
	if h.begins_with("plano:"):
		return _items_plano(int(h.substr(6)), b)
	var x0 := mini(a.x, b.x)
	var x1 := maxi(a.x, b.x)
	var y0 := mini(a.y, b.y)
	var y1 := maxi(a.y, b.y)
	if h == "habitacion":
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var c := Vector2i(x, y)
				if bajo_tierra():
					items.append(_item("cavar", c, true, n))
					items.append(_item("revestir", c, true, n))
				elif x == x0 or x == x1 or y == y0 or y == y1:
					items.append(_item("hormigon", c, true, n))
				else:
					items.append(_item("suelo_hormigon", c, true, n))
		return items
	if h == "cavar" or h == "revestir" or h.begins_with("suelo"):
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				if h == "revestir":
					items.append(_item("cavar", Vector2i(x, y), true, n))
				items.append(_item(h, Vector2i(x, y), true, n))
		return items
	# Piezas: una fila (en la dirección en la que más se ha arrastrado)
	var en_x := absi(b.x - a.x) >= absi(b.y - a.y)
	var largo := maxi(absi(b.x - a.x), absi(b.y - a.y))
	var paso := Vector2i(signi(b.x - a.x), 0) if en_x else Vector2i(0, signi(b.y - a.y))
	var a_lo_largo_x := en_x if largo > 0 else giro % 2 == 0
	for i in largo + 1:
		items.append(_item(h, a + paso * i, a_lo_largo_x, n))
		if h == "cama":
			items[-1]["pies"] = giro  # ocupa dos casillas (Construccion.PIES)
	return items


## Un plano ya hecho puesto con su entrada (o su centro, bajo tierra) en "c", girado "giro".
func _items_plano(numero: int, c: Vector2i) -> Array:
	var mapa: Array = DatosPlanos.PLANOS[numero]["mapa"]
	var ancla := Vector2i(mapa[0].length() / 2, mapa.size() / 2)
	for fila in mapa.size():
		var col: int = String(mapa[fila]).find("E")
		if col >= 0:
			ancla = Vector2i(col, fila)
	var abajo: float = mundo.bunker.PROFUNDIDAD
	var items := []
	for fila in mapa.size():
		var linea: String = mapa[fila]
		for col in linea.length():
			var letra := linea[col]
			if letra == " ":
				continue
			var d := _girar(Vector2i(col, fila) - ancla)
			var casilla := c + d
			items.append(_item("cavar", casilla, true, abajo))
			items.append(_item("revestir", casilla, true, abajo))
			if letra == "E" and not bajo_tierra():
				items.append(_item("escotilla", casilla, true, 0.0))
			elif DatosPlanos.PIEZA.has(letra):
				var a_lo_largo_x := giro % 2 == 0
				if letra == "P":  # la puerta, en la dirección de la pared en la que está
					var izq := _letra_en(mapa, col - 1, fila)
					var en_fila := izq == "#" or _letra_en(mapa, col + 1, fila) == "#"
					a_lo_largo_x = en_fila == (giro % 2 == 0)
				items.append(_item(DatosPlanos.PIEZA[letra], casilla, a_lo_largo_x, abajo))
	return items


## Un plano (o una habitación del búnker) entero o nada: su entrada tiene que poderse poner o,
## bajo tierra, tiene que tocar lo ya cavado (o lo que ya vas a cavar en el proyecto).
func _problema_plano(items: Array) -> String:
	if bajo_tierra():
		var hay_cavar := false
		for it in items:
			if it["tipo"] == "cavar":
				hay_cavar = true
				var c: Vector2i = it["casilla"]
				for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if mundo.bunker.esta_excavada(c + d) or plan.has("%d,%d,%d,cavar" % [c.x + d.x, c.y + d.y, int(it["nivel"])]):
						return ""
		return "It must touch an already dug part of the bunker" if hay_cavar else ""
	for it in items:
		if it["tipo"] == "escotilla":
			var m := motivo(it)
			return "" if m == "" else "The blueprint entrance can't go there: " + m.to_lower()
	return ""


func _letra_en(mapa: Array, col: int, fila: int) -> String:
	if fila < 0 or fila >= mapa.size() or col < 0 or col >= String(mapa[fila]).length():
		return " "
	return String(mapa[fila])[col]


func _girar(d: Vector2i) -> Vector2i:
	for i in giro:
		d = Vector2i(-d.y, d.x)
	return d


# ---------------------------------------------------------------- comprobar

## "" si se puede añadir al proyecto; "ya" si ya está hecho (se ignora); si no, el motivo.
func motivo(it: Dictionary) -> String:
	var tipo: String = it["tipo"]
	var c: Vector2i = it["casilla"]
	var nivel: float = it["nivel"]
	var bunker: Node = mundo.bunker
	var datos: Dictionary = DatosConstrucciones.PIEZAS.get(tipo, {})
	if tipo == "cavar":
		return "ya" if bunker.esta_excavada(c) else ""
	var abajo := nivel < -1.0
	var cavada: bool = bunker.esta_excavada(c) or plan.has(_clave(_item("cavar", c, true, nivel)))
	if tipo == "revestir":
		if bunker.esta_revestida(c):
			return "ya"
		return "" if cavada else "You need to dig there first"
	if abajo:
		if datos.get("donde", "") == "fuera":
			return "That doesn't go underground"
		if not cavada:
			return "That's solid earth: dig it first"
		for e in bunker.entradas:
			if is_instance_valid(e) and e.casilla == c:
				return "The ladder is there"
	else:
		if datos.get("donde", "") == "bunker":
			return "That only goes in the bunker"
		var m := _motivo_superficie(c, tipo)
		if m != "":
			return m
	if tipo == "cama" and it.has("pies"):
		var c2: Vector2i = c + Construccion.PIES[it["pies"]]
		if abajo and not bunker.esta_excavada(c2):
			if not plan.has(_clave(_item("cavar", c2, true, nivel))):
				return "The bed takes two tiles: dig the other one first"
		elif plan.has(_clave(_item("cama", c2, true, nivel))):
			return "The bed takes two tiles and something's planned there"
		else:
			var m: String = mundo.motivo_pies_de_cama(c, nivel, it["pies"])
			if m != "" and mundo.construccion_en(c, nivel) == null:
				return m
	for k in plan:  # los pies de una cama del proyecto
		var otra: Dictionary = plan[k]
		if otra.has("pies") and otra["nivel"] == nivel and otra["casilla"] + Construccion.PIES[otra["pies"]] == c:
			return "There's already a bed planned there"
	var hay: Node3D = mundo.construccion_en(c, nivel)
	if hay:
		return "ya" if hay.pieza == tipo else "There's already " + String(DatosConstrucciones.PIEZAS[hay.pieza]["nombre"]).to_lower()
	return ""


func _motivo_superficie(c: Vector2i, tipo: String) -> String:
	var en_barrio: bool = mundo.rejilla.is_in_boundsv(c)
	var mg: Node = mundo.mundo_grande
	if not en_barrio:
		if mg == null:
			return "It's the edge of the map"
		if absf(c.x + 0.5 - mg.centro.x) > mg.MEDIO_MUNDO - 3.0 or absf(c.y + 0.5 - mg.centro.z) > mg.MEDIO_MUNDO - 3.0:
			return "It's the edge of the world"
		if mg.bioma(c.x + 0.5, c.y + 0.5) == "lago":
			return "It's water"
	if mundo.puerta_en(c) or mundo.ventana_en(c):
		return "There's a door or a window there"
	if mundo._letra(c.x, c.y) in NO_SE_CONSTRUYE or (en_barrio and mundo.rejilla.is_point_solid(c) and mundo.construccion_en(c) == null):
		return "Something's already there"
	if tipo == "escotilla":
		for e in mundo.bunker.entradas:
			if is_instance_valid(e) and absi(e.casilla.x - c.x) <= 2 and absi(e.casilla.y - c.y) <= 2:
				return "Too close to another entrance"
	return ""


func _anadir(items: Array) -> void:
	var puestos := 0
	var motivo_malo := ""
	# Primero lo que se cava y se reviste (las piezas de abajo lo necesitan)
	items.sort_custom(func(a, b): return _orden(a) < _orden(b))
	for it in items:
		var m := motivo(it)
		if m == "ya":
			continue
		if m != "":
			motivo_malo = m
			continue
		plan[_clave(it)] = it
		puestos += 1
	if puestos > 0:
		_plan_cambiado = true
	elif motivo_malo != "":
		mundo.mostrar_mensaje(motivo_malo, 1.5)


func _orden(it: Dictionary) -> int:
	match it["tipo"]:
		"escotilla": return 0
		"cavar": return 1
		"revestir": return 2
		"cama": return 4  # al final: así sabe hacia dónde le caben los pies
	return 3


## Clic derecho: quita del proyecto lo de esa casilla; si no hay nada, desmonta lo construido.
func _quitar(c: Vector2i) -> void:
	var quitado := false
	for k in plan.keys():
		if plan[k]["casilla"] == c:
			plan.erase(k)
			quitado = true
	if quitado:
		_plan_cambiado = true
		return
	var hecho: Node3D = mundo.construccion_en(c, nivel_vista())
	if hecho:
		construccion.desmontar(hecho)


# ---------------------------------------------------------------- dibujar

func _dibujar_plan() -> void:
	_plan_cambiado = false
	_nivel_dibujado = nivel_vista()
	for hijo in fantasmas.get_children():
		hijo.queue_free()
	var por_casilla := {}  # lo que se ve de cada casilla: la pieza si hay, si no el suelo
	for k in plan:
		var it: Dictionary = plan[k]
		var c: Vector2i = it["casilla"]
		var clave := "%d,%d" % [c.x, c.y]
		var mejor: Dictionary = por_casilla.get(clave, {})
		if mejor.is_empty() or _orden(it) > _orden(mejor) or (it["nivel"] == nivel_vista() and mejor["nivel"] != nivel_vista()):
			por_casilla[clave] = it
	for clave in por_casilla:
		_dibujar_item(fantasmas, por_casilla[clave], mat_plan)


## Una cosa del proyecto: a la altura a la que estás, la pieza en transparente;
## si es de otro piso (el búnker visto desde arriba), un cuadrado plano como en un plano.
func _dibujar_item(padre: Node3D, it: Dictionary, material: StandardMaterial3D) -> void:
	var tipo: String = it["tipo"]
	var c: Vector2i = it["casilla"]
	var n := Node3D.new()
	padre.add_child(n)
	var mismo_piso: bool = absf(it["nivel"] - nivel_vista()) < 1.0
	if mismo_piso and tipo != "cavar" and tipo != "revestir":
		n.position = Vector3(c.x + 0.5, nivel_vista(), c.y + 0.5)
		n.rotation.y = 0.0 if it["x"] else PI / 2.0
		if tipo == "cama":
			var pies: int = it.get("pies", 0 if it["x"] else 1)
			n.position += Vector3(Construccion.PIES[pies].x, 0, Construccion.PIES[pies].y) * 0.5
			n.rotation.y = -pies * PI / 2.0
		Construccion.dibujar_forma(n, tipo, -1, material, 0)
		return
	var losa := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(0.94, 0.94)
	losa.mesh = plano
	var m := material
	if material == mat_plan:
		m = mat_tierra if tipo == "cavar" else (mat_suelo if tipo == "revestir" else mat_plan)
	losa.material_override = m
	n.add_child(losa)
	n.position = Vector3(c.x + 0.5, nivel_vista() + 0.05, c.y + 0.5)
	if not mismo_piso and tipo != "cavar" and tipo != "revestir":
		# Las paredes y las piezas del piso de abajo, un poco más oscuras que el suelo
		var marca := MeshInstance3D.new()
		var p2 := PlaneMesh.new()
		p2.size = Vector2(0.6, 0.6)
		marca.mesh = p2
		marca.material_override = material
		marca.position.y = 0.01
		n.add_child(marca)


func _dibujar_vista_previa() -> void:
	var h := herramienta()
	var clave := "%s|%s|%s|%d|%s|%d|%d" % [h, cursor, desde, giro, arrastrando, plan.size(), int(nivel_vista())]
	if clave == _clave_vista:
		return
	_clave_vista = clave
	for hijo in vista_previa.get_children():
		hijo.queue_free()
	var items := _items_herramienta(desde if arrastrando else cursor, cursor)
	if items.size() > 400:
		items = items.slice(0, 400)
	var dibujadas := {}
	items.sort_custom(func(a, b): return _orden(a) > _orden(b))
	for it in items:
		var k := "%d,%d" % [it["casilla"].x, it["casilla"].y]
		if dibujadas.has(k):
			continue
		dibujadas[k] = true
		var m := motivo(it)
		_dibujar_item(vista_previa, it, mat_mal if m != "" and m != "ya" else mat_bien)


# ---------------------------------------------------------------- materiales y panel

## Todo lo que cuesta el proyecto: {letra: cuántos}
func coste_total() -> Dictionary:
	var total := {}
	for k in plan:
		var tipo: String = plan[k]["tipo"]
		var coste: Dictionary = DatosConstrucciones.PIEZAS[tipo]["coste"]
		for letra in coste:
			total[letra] = total.get(letra, 0) + coste[letra]
	return total


func minutos_total() -> float:
	var total := 0.0
	for k in plan:
		total += MINUTOS.get(plan[k]["tipo"], MINUTOS_PIEZA)
	return total


func _hace_falta_pala() -> bool:
	for k in plan:
		if plan[k]["tipo"] in ["cavar", "escotilla"]:
			return true
	return false


## Lo que falta para construir el proyecto (vacío si tienes todo).
func faltan() -> Array:
	var falta := []
	if mundo.mochila.infinito:
		return falta
	var total := coste_total()
	for letra in total:
		var nombre: String = DatosObjetos.OBJETOS[letra]["nombre"]
		var tengo: int = mundo.mochila.cantidad(nombre)
		if tengo < total[letra]:
			falta.append("%d %s" % [total[letra] - tengo, nombre.to_lower()])
	if _hace_falta_pala() and mundo.mochila.cantidad("Shovel") < 1:
		falta.append("a shovel")
	return falta


func _texto_coste(coste: Dictionary) -> String:
	var partes := []
	for letra in coste:
		partes.append("%d %s" % [coste[letra], String(DatosObjetos.OBJETOS[letra]["nombre"]).to_lower()])
	return ", ".join(partes) if not partes.is_empty() else "nada"


func _texto_panel() -> String:
	var h := herramienta()
	var donde := "BUNKER" if bajo_tierra() else "SURFACE"
	var lineas := ["FREE MODE (%s) · %s" % [donde, _nombre_herramienta(h)], _descripcion_herramienta(h)]
	if plan.is_empty():
		lineas.append("Empty project: click (or drag) to add things.")
	else:
		lineas.append("Project: %d items · takes %s · costs %s" % [plan.size(), _texto_horas(minutos_total() / 60.0), _texto_coste(coste_total())])
		var falta := faltan()
		lineas.append(("You need: " + ", ".join(falta)) if not falta.is_empty() else "You have everything! Press Enter to build it.")
	lineas.append("Click: add · Drag: row or room · Right click: remove · Q / E: tool · R: rotate")
	lineas.append("Enter: build everything · Backspace: clear project · WASD: move · Wheel: zoom · O: exit")
	return "\n".join(lineas)


func _texto_horas(horas: float) -> String:
	if horas < 1.0:
		return "%d min" % maxi(1, roundi(horas * 60.0))
	return "%d h %02d min" % [int(horas), int(fmod(horas, 1.0) * 60.0)]


# ---------------------------------------------------------------- construir todo

func construir_todo() -> void:
	if plan.is_empty():
		mundo.mostrar_mensaje("The project is empty", 1.2)
		return
	var falta := faltan()
	if not falta.is_empty():
		mundo.mostrar_mensaje("To build it all you need: " + ", ".join(falta), 2.5)
		return
	var coste := coste_total()
	for letra in coste:
		mundo.mochila.quitar(DatosObjetos.OBJETOS[letra]["nombre"], coste[letra])
	var items: Array = plan.values()
	items.sort_custom(func(a, b): return _orden(a) < _orden(b))
	var bunker: Node = mundo.bunker
	var devolver := {}
	var hechas := 0
	var minutos := 0.0
	var no_puestas := 0
	# 1) Trampillas (cada una cava su hueco de 3 × 3)
	for it in items:
		if it["tipo"] == "escotilla":
			if mundo.construccion_en(it["casilla"], 0.0) == null and _motivo_superficie(it["casilla"], "escotilla") == "":
				mundo.crear_construccion("escotilla", it["casilla"], true)
				hechas += 1
				minutos += MINUTOS["escotilla"]
			else:
				_devolver(devolver, "escotilla")
				no_puestas += 1
	# 2) Cavar (solo lo que queda unido a lo ya cavado)
	var por_cavar := []
	for it in items:
		if it["tipo"] == "cavar":
			por_cavar.append(it["casilla"])
	if not por_cavar.is_empty():
		var cavadas: int = bunker.cavar_varias(por_cavar)
		hechas += cavadas
		minutos += cavadas * MINUTOS["cavar"]
	# 3) Revestir de hormigón
	var por_revestir := []
	for it in items:
		if it["tipo"] == "revestir":
			if bunker.esta_excavada(it["casilla"]) and not bunker.esta_revestida(it["casilla"]):
				por_revestir.append(it["casilla"])
			elif not bunker.esta_revestida(it["casilla"]):
				_devolver(devolver, "revestir")
				no_puestas += 1
	if not por_revestir.is_empty():
		bunker.revestir_varias(por_revestir)
		hechas += por_revestir.size()
		minutos += por_revestir.size() * MINUTOS["revestir"]
	# 4) Las piezas
	var j: Vector3 = mundo.jugador.global_position
	var celda_jugador := Vector2i(floori(j.x), floori(j.z))
	for it in items:
		var tipo: String = it["tipo"]
		if tipo in ["escotilla", "cavar", "revestir"]:
			continue
		var c: Vector2i = it["casilla"]
		var nivel: float = it["nivel"]
		var ok := mundo.construccion_en(c, nivel) == null
		if nivel < -1.0 and not bunker.esta_excavada(c):
			ok = false
		var choca: bool = not DatosConstrucciones.PIEZAS[tipo].get("sin_choque", false)
		if tipo == "cama" and it.has("pies") and mundo.motivo_pies_de_cama(c, nivel, it["pies"]) != "":
			ok = false
		if choca and c == celda_jugador and absf(nivel - mundo.jugador.suelo_y) < 1.0:
			ok = false  # no se construye encima de ti
		if not ok:
			_devolver(devolver, tipo)
			no_puestas += 1
			continue
		mundo.avisar_techo = true
		mundo.crear_construccion(tipo, c, it["x"], 0.0, nivel, it.get("pies", -1))
		Registro.anotar("construir", {"pieza": tipo})
		hechas += 1
		minutos += MINUTOS.get(tipo, MINUTOS_PIEZA)
	for letra in devolver:
		var metidos: int = mundo.mochila.anadir(letra, devolver[letra])
		if metidos < devolver[letra]:
			mundo.soltar_en_suelo(letra, devolver[letra] - metidos)
	plan.clear()
	_plan_cambiado = true
	# Construirlo lleva su tiempo (el reloj avanza: hambre, sed y quizá se hace de noche)
	mundo.reloj.avanzar(minutos)
	mundo.supervivencia.sumar("energia", -minf(60.0, minutos / 6.0))
	var texto := "Construction finished! %d items in %s" % [hechas, _texto_horas(minutos / 60.0)]
	if no_puestas > 0:
		texto += " (%d couldn't be placed: their materials were returned)" % no_puestas
	mundo.mostrar_mensaje(texto, 4.0)
	Construccion.astillas(mundo, mundo.jugador.global_position + Vector3(0, 1.0, 0))


func _devolver(devolver: Dictionary, tipo: String) -> void:
	var coste: Dictionary = DatosConstrucciones.PIEZAS[tipo]["coste"]
	for letra in coste:
		devolver[letra] = devolver.get(letra, 0) + coste[letra]

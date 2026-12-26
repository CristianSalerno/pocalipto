extends Node3D
## EL BÚNKER: túneles y salas bajo tierra, a 12 m de profundidad.
## - Con la pala (y materiales) se construye una "Entrada de búnker" en la superficie (tecla B).
##   Al hacerla se cava un hueco de 3 × 3 debajo, con una escalera de mano.
## - E en la trampilla: bajas. E en la escalera: subes.
## - Abajo, en el modo construcción (B), la primera pieza es "Cavar": con la pala vas haciendo
##   el búnker más grande, casilla a casilla (tardas unos segundos por casilla).
## - Abajo se puede construir (mesa, cama, hoguera, muros, puertas, suelo...). Los infectados
##   no bajan: es el sitio más seguro del juego. Pero las paredes son de tierra: no hay luz natural.
## - Con bloques de hormigón se puede "revestir" cada casilla: suelo, techo y paredes de hormigón,
##   con fluorescentes en el techo. Así el búnker parece una casa.
## - Las casillas cavadas (y las revestidas) se guardan en la partida.

const PROFUNDIDAD := -12.0
const ALTO := 2.8  # del suelo al techo
const MAX_DISTANCIA := 30  # casillas que se puede alejar de una entrada

const Atrezo = preload("res://scripts/3d/atrezo.gd")

var mundo: Node
var excavadas := {}  # Vector2i -> true
var revestidas := {}  # Vector2i -> true (casillas con suelo, techo y paredes de hormigón)
var entradas: Array = []  # las trampillas (construcciones "escotilla")
var escaleras := {}  # escotilla -> nodo escalera de abajo
var geometria: Node3D
var cuerpo: StaticBody3D
var marca: Node3D  # donde se cava ahora (para la barra de progreso)
var _mat_tierra: Material
var _mat_suelo: Material
var _mat_madera: Material
var _mat_techo: StandardMaterial3D
var _mat_hormigon: Material
var _mat_hormigon_suelo: Material
var _mat_hormigon_techo: Material
var _techos: Array[GeometryInstance3D] = []
var paredes: Node3D  # las paredes de tierra: desde arriba se ven bajitas (como una maqueta)
var _negro: ColorRect  # la pantalla en negro al bajar y subir
var _viajando := false
const ALTO_DESDE_ARRIBA := 0.35  # fracción de la altura que se ve en tercera persona


func _ready() -> void:
	_mat_tierra = Atrezo.mat("tierra", Color(0.42, 0.34, 0.28), 0.6, true)
	_mat_suelo = Atrezo.mat("tierra", Color(0.36, 0.3, 0.25), 0.45, true)
	_mat_madera = Atrezo.mat("madera_mueble", Color(0.55, 0.45, 0.36), 2.0)
	_mat_techo = Atrezo.mat("tierra", Color(0.3, 0.25, 0.21), 0.6, true)
	_mat_hormigon = Atrezo.mat("hormigon", Color(0.92, 0.92, 0.9), 0.5, true)
	_mat_hormigon_suelo = Atrezo.mat("hormigon", Color(0.62, 0.62, 0.6), 0.7, true)
	_mat_hormigon_techo = Atrezo.mat("hormigon", Color(0.8, 0.8, 0.78), 0.5, true)
	marca = Node3D.new()
	add_child(marca)


func esta_excavada(c: Vector2i) -> bool:
	return excavadas.has(c)


## ¿Se puede cavar ahí? Devuelve "" si sí, o el motivo.
func motivo_no_cavar(c: Vector2i) -> String:
	if excavadas.has(c):
		return "This is already dug"
	var junto := false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if excavadas.has(c + d):
			junto = true
	if not junto:
		return "You can only dig next to what's already dug"
	var cerca := false
	for e in entradas:
		if is_instance_valid(e) and absi(e.casilla.x - c.x) <= MAX_DISTANCIA and absi(e.casilla.y - c.y) <= MAX_DISTANCIA:
			cerca = true
	if not cerca:
		return "Too far from the entrance (%d m at most)" % MAX_DISTANCIA
	return ""


## Cava una casilla (lo llama el modo construcción al terminar la tarea).
func cavar(c: Vector2i) -> void:
	excavadas[c] = true
	_rehacer()
	Red.extra.base.bunker_cambio([c], false)


## Cava muchas de golpe (modo libre y planos): solo las que quedan unidas a lo ya cavado.
## Devuelve cuántas ha cavado.
func cavar_varias(lista: Array) -> int:
	var pendientes := lista.duplicate()
	var hechas := 0
	var avanza := true
	while avanza and not pendientes.is_empty():
		avanza = false
		for c in pendientes.duplicate():
			if excavadas.has(c):
				pendientes.erase(c)
			elif motivo_no_cavar(c) == "":
				excavadas[c] = true
				pendientes.erase(c)
				hechas += 1
				avanza = true
	_rehacer()
	Red.extra.base.bunker_cambio(lista.filter(func(c): return excavadas.has(c)), false)
	return hechas


func esta_revestida(c: Vector2i) -> bool:
	return revestidas.has(c)


## Reviste de hormigón casillas ya cavadas.
func revestir_varias(lista: Array) -> void:
	for c in lista:
		if excavadas.has(c):
			revestidas[c] = true
	_rehacer()
	Red.extra.base.bunker_cambio(lista.filter(func(c): return revestidas.has(c)), true)


## Una trampilla nueva (o cargada): debajo se cava un hueco de 3 × 3 con una escalera.
func preparar_entrada(escotilla: Node3D) -> void:
	entradas.append(escotilla)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			excavadas[escotilla.casilla + Vector2i(dx, dy)] = true
	_rehacer()


func quitar_entrada(escotilla: Node3D) -> void:
	entradas.erase(escotilla)
	_rehacer()


func cargar(lista: Array, con_hormigon: Array = []) -> void:
	for c in lista:
		excavadas[c] = true
	for c in con_hormigon:
		revestidas[c] = true
	_rehacer()


## Bajar por una trampilla.
func bajar(escotilla: Node3D) -> void:
	_viaje(_abajo.bind(escotilla))


## Subir por la escalera de una trampilla.
func subir(escotilla: Node3D) -> void:
	_viaje(_arriba.bind(escotilla))


## Entrar y salir pasa por negro (la cámara no puede viajar: atravesaría el suelo). Mientras, se oyen los peldaños.
func _viaje(llegar: Callable) -> void:
	if _viajando:
		return
	if not Fisica.on("bunker_fundido"):
		llegar.call()
		return
	_viajando = true
	var j: Node3D = mundo.jugador
	var podia: bool = j.puede_moverse
	j.puede_moverse = false
	SonidoVivo.emitir("pisadas/madera_hueca" if SonidoVivo.on("pasos_nuevos") else "techos/peldano_madera", j.global_position, &"Pasos", -8.0 if SonidoVivo.on("pasos_nuevos") else 0.0, 0.85, 18.0)
	if _negro == null:
		var capa := CanvasLayer.new()
		capa.layer = 90
		add_child(capa)
		_negro = ColorRect.new()
		_negro.color = Color.BLACK
		_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
		capa.add_child(_negro)
	_negro.modulate.a = 0.0
	_negro.visible = true
	var tw := create_tween()
	tw.tween_property(_negro, "modulate:a", 1.0, 0.22)
	tw.tween_callback(func():
		llegar.call()
		SonidoVivo.emitir("pisadas/madera_hueca" if SonidoVivo.on("pasos_nuevos") else "techos/peldano_madera", j.global_position, &"Pasos", -8.0 if SonidoVivo.on("pasos_nuevos") else 0.0, 1.0, 18.0))
	tw.tween_interval(0.12)
	tw.tween_callback(func():
		j.puede_moverse = podia
		_viajando = false)
	tw.tween_property(_negro, "modulate:a", 0.0, 0.35)
	tw.tween_callback(_negro.hide)


func _abajo(escotilla: Node3D) -> void:
	if not is_instance_valid(escotilla) or mundo.jugador.muerto:
		return
	var j: Node3D = mundo.jugador
	j.suelo_y = PROFUNDIDAD
	j.global_position = Vector3(escotilla.casilla.x + 0.5, PROFUNDIDAD, escotilla.casilla.y + 1.3)
	j.velocity = Vector3.ZERO
	mundo._colocar_camara(10.0)
	if mundo.hud.get("pistas"):  # HUD nuevo: subir y cavar salen como pistas de teclas
		mundo.mostrar_mensaje("You go down to the bunker", 2.5)
	else:
		mundo.mostrar_mensaje("You go down to the bunker  ·  E at the ladder: go up  ·  B: dig and build", 3.0)


func _arriba(escotilla: Node3D) -> void:
	if not is_instance_valid(escotilla) or mundo.jugador.muerto:
		return
	var j: Node3D = mundo.jugador
	j.suelo_y = 0.0
	var sitio := Vector3(escotilla.casilla.x + 0.5, 0, escotilla.casilla.y + 1.5)
	for d in [Vector3(0, 0, 1.2), Vector3(0, 0, -1.2), Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0)]:
		var p: Vector3 = Vector3(escotilla.casilla.x + 0.5, 0, escotilla.casilla.y + 0.5) + d
		if mundo._hay_sitio(p):
			sitio = p
			break
	j.global_position = sitio
	j.velocity = Vector3.ZERO
	mundo._colocar_camara(10.0)
	mundo.mostrar_mensaje("You come up to the surface", 1.5)


func _process(_delta: float) -> void:
	# El techo solo se ve en primera persona (desde arriba taparía todo)
	var ver: bool = mundo != null and mundo.vista_interior()
	for t in _techos:
		if is_instance_valid(t):
			t.visible = ver
	if paredes:
		paredes.scale.y = 1.0 if ver else ALTO_DESDE_ARRIBA


## Caja normal (tierra) o con aristas vivas (hormigón: así las casillas forman una superficie seguida).
func _caja(padre: Node3D, tam: Vector3, pos: Vector3, material: Material, viva: bool) -> MeshInstance3D:
	if not viva:
		return Atrezo.caja(padre, tam, pos, material)
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = material
	mi.position = pos
	padre.add_child(mi)
	return mi


## Vuelve a hacer toda la geometría (suelo, techo, paredes de tierra, vigas, luces y escaleras).
func _rehacer() -> void:
	if geometria:
		geometria.queue_free()
	if cuerpo:
		cuerpo.queue_free()
	for e in escaleras.values():
		if is_instance_valid(e):
			e.queue_free()
	escaleras.clear()
	_techos.clear()
	geometria = Node3D.new()
	add_child(geometria)
	paredes = Node3D.new()
	paredes.position.y = PROFUNDIDAD
	geometria.add_child(paredes)
	cuerpo = StaticBody3D.new()
	add_child(cuerpo)
	if excavadas.is_empty():
		return
	var y := PROFUNDIDAD
	var vecinos := [[Vector2i(0, -1), Vector3(0, 0, -0.5), Vector3(1.0, ALTO, 0.3)], [Vector2i(0, 1), Vector3(0, 0, 0.5), Vector3(1.0, ALTO, 0.3)],
		[Vector2i(1, 0), Vector3(0.5, 0, 0), Vector3(0.3, ALTO, 1.0)], [Vector2i(-1, 0), Vector3(-0.5, 0, 0), Vector3(0.3, ALTO, 1.0)]]
	var rnd := RandomNumberGenerator.new()
	for c in excavadas:
		rnd.seed = hash(c)
		var centro := Vector3(c.x + 0.5, y, c.y + 0.5)
		var hormigon: bool = revestidas.has(c)
		# Suelo y techo (de hormigón, sin juntas entre casillas, si está revestida)
		var suelo := _caja(geometria, Vector3(1.0, 0.1, 1.0), centro + Vector3(0, -0.05, 0), _mat_hormigon_suelo if hormigon else _mat_suelo, hormigon)
		suelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var techo := _caja(geometria, Vector3(1.0, 0.3, 1.0), centro + Vector3(0, ALTO + 0.15, 0), _mat_hormigon_techo if hormigon else _mat_techo, hormigon)
		techo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_techos.append(techo)
		# Paredes de tierra donde no hay hueco al lado (un poco irregulares)
		for v in vecinos:
			if excavadas.has(c + v[0]):
				continue
			# La pared va justo fuera de la casilla (así no quita sitio para construir)
			var fuera: Vector3 = v[1] * 1.3
			var plano := Vector3(centro.x, 0, centro.z)  # dentro de "paredes", que ya está a la profundidad
			var pared := _caja(paredes, v[2], plano + fuera + Vector3(0, ALTO / 2.0, 0), _mat_hormigon if hormigon else _mat_tierra, hormigon)
			if not hormigon:
				pared.position += Vector3(v[0].x, 0, v[0].y) * rnd.randf_range(0.0, 0.05)
			var forma := CollisionShape3D.new()
			var caja := BoxShape3D.new()
			caja.size = v[2]
			forma.shape = caja
			forma.position = centro + fuera + Vector3(0, ALTO / 2.0, 0)
			cuerpo.add_child(forma)
			# Tablones que sujetan la tierra
			if (c.x + c.y) % 2 == 0 and not hormigon:
				var dentro := -Vector3(v[0].x, 0, v[0].y) * 0.06
				Atrezo.caja(paredes, Vector3(0.12, ALTO, 0.12), plano + v[1] + dentro + Vector3(0, ALTO / 2.0, 0), _mat_madera)
		# Esquinas: donde se juntan dos paredes queda un hueco que se rellena
		for dx in [-1, 1]:
			for dz in [-1, 1]:
				if excavadas.has(c + Vector2i(dx, 0)) or excavadas.has(c + Vector2i(0, dz)):
					continue
				var esquina := Vector3(centro.x + dx * 0.65, 0, centro.z + dz * 0.65)
				_caja(paredes, Vector3(0.3, ALTO, 0.3), esquina + Vector3(0, ALTO / 2.0, 0), _mat_hormigon if hormigon else _mat_tierra, hormigon)
		# Vigas en el techo cada dos casillas

		if c.x % 2 == 0 and not hormigon:
			var viga := Atrezo.caja(geometria, Vector3(0.14, 0.14, 1.0), centro + Vector3(-0.5, ALTO - 0.07, 0), _mat_madera)
			_techos.append(viga)
		# Fluorescentes en el techo de hormigón (uno cada 3 × 3)
		if hormigon and posmod(c.x, 3) == 1 and posmod(c.y, 3) == 1:
			var luz_f := OmniLight3D.new()
			luz_f.position = centro + Vector3(0, ALTO - 0.3, 0)
			luz_f.omni_range = 5.5
			luz_f.light_energy = 1.0
			luz_f.light_color = Color(0.92, 0.97, 1.0)
			geometria.add_child(luz_f)
			var tubo_m := StandardMaterial3D.new()
			tubo_m.albedo_color = Color(0.95, 0.98, 1.0)
			tubo_m.emission_enabled = true
			tubo_m.emission = Color(0.9, 0.96, 1.0)
			tubo_m.emission_energy_multiplier = 3.5
			var caja_f := Atrezo.caja(geometria, Vector3(1.0, 0.06, 0.16), centro + Vector3(0, ALTO - 0.04, 0), Atrezo.color(Color(0.75, 0.75, 0.74), 0.5, 0.4))
			var tubo_f := Atrezo.cilindro(geometria, 0.022, 0.022, 0.92, centro + Vector3(0, ALTO - 0.09, 0), tubo_m, Vector3(0, 0, PI / 2), 8)
			_techos.append(caja_f)
			_techos.append(tubo_f)
		# Bombillas colgando (una cada 3 × 3)
		elif not hormigon and posmod(c.x, 3) == 1 and posmod(c.y, 3) == 1:
			var luz := OmniLight3D.new()
			luz.position = centro + Vector3(0, ALTO - 0.4, 0)
			luz.omni_range = 4.5
			luz.light_energy = 0.8
			luz.light_color = Color(1.0, 0.78, 0.5)
			geometria.add_child(luz)
			var bombilla := StandardMaterial3D.new()
			bombilla.albedo_color = Color(1, 0.85, 0.6)
			bombilla.emission_enabled = true
			bombilla.emission = Color(1, 0.8, 0.5)
			bombilla.emission_energy_multiplier = 3.0
			Atrezo.esfera(geometria, 0.06, centro + Vector3(0, ALTO - 0.45, 0), bombilla)
			Atrezo.cilindro(geometria, 0.005, 0.005, 0.4, centro + Vector3(0, ALTO - 0.22, 0), _mat_madera)
	# Escaleras de mano debajo de cada trampilla (con E se sube)
	for e in entradas:
		if not is_instance_valid(e):
			continue
		var esc := Node3D.new()
		esc.set_script(load("res://scripts/3d/escalera_bunker.gd"))
		esc.position = Vector3(e.casilla.x + 0.5, y, e.casilla.y + 0.5)
		esc.bunker = self
		esc.escotilla = e
		add_child(esc)
		escaleras[e] = esc
		# El agujero: sin techo en esa casilla, y un tubo de tierra hacia arriba
		for t in _techos:
			if is_instance_valid(t) and Vector2(t.global_position.x, t.global_position.z).distance_to(Vector2(e.casilla.x + 0.5, e.casilla.y + 0.5)) < 0.3:
				t.queue_free()
		var tubo := Atrezo.cilindro(geometria, 0.5, 0.5, absf(y) - ALTO, Vector3(e.casilla.x + 0.5, (y + ALTO) / 2.0, e.casilla.y + 0.5), _mat_tierra, Vector3.ZERO, 12)
		tubo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_techos.append(tubo)

extends CanvasLayer
## LA RUEDA DE ACCIONES (29/12/2026, pedida por Cristian): elegir arma, usar una acción o cambiar la radio sin
## acordarse de la tecla. Va por PESTAÑAS: Weapons, Actions y Radio (si llevas muchas armas, Weapons se parte en dos).
##
##   Mando ..... mantener ← de la cruceta, apuntar con el stick derecho y soltar. L1 / R1: pestaña. ○: cancelar.
##               Un toque corto de ← sigue siendo construir (comparten botón: ver quiere_construir).
##   Ratón ..... mantener la rueda apretada, apuntar y soltar. Girarla: pestaña. Clic derecho: cancelar.
##   Teclado ... mantener Q, apuntar con el ratón o con ← / →, y soltar. ↑ / ↓: pestaña. Esc: cancelar.
##               Con alguien al lado o al hombro, un toque corto de Q lo carga o lo baja (ver quiere_cargar).
##
## El juego NO se para mientras está abierta. Las acciones no se repiten aquí: se "pulsa" la acción de siempre
## (InputEventAction), así que si cambia lo que hace una tecla, la rueda hace lo mismo.
## Mientras está cerrada no dibuja ni calcula nada.

const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const Controles = preload("res://scripts/controles.gd")
const Armas = preload("res://datos/armas.gd")
const Especial = preload("res://scripts/3d/vehiculos/especial_vehiculo.gd")

const TOQUE_MS := 200  # menos que esto en ← es un toque: construir
const MAX_POR_PESTANA := 10  # con más armas que esto, los golpes van en su propia pestaña
const STICK_MIN := 0.5  # cuánto hay que empujar el stick para apuntar
const RATON_MIN := 26.0  # píxeles de ratón para empezar a apuntar
const RATON_MAX := 90.0

var mundo: Node
var abierta := false
var pestana := 0
var elegido := -1
var pestanas: Array = []  # [{nombre, vacio, cosas: [{id, tipo, nombre, texto, icono | letra, activa}]}]

var _lienzo: Control
var _fuente: Font
var _raton := Vector2.ZERO
var _angulo := NAN  # hacia dónde se apunta (0 = arriba), NAN = a ningún lado
var _apretada_en := -1  # ← del mando pulsada: aún no se sabe si es toque o rueda
var _toque_en := -10000  # cuándo se pidió construir (toque corto o desde la rueda); caduca enseguida
var _es_cargar := false  # lo que está pulsado es la Q con alguien para cargar (no la ← del mando)
var _toque_cargar_en := -10000  # cuándo se pidió cargar o bajar a alguien con un toque corto
var _agachado := false
var _iconos := {}  # ruta -> textura (guardadas: si no, Godot las suelta antes de dibujarlas)
var _cerrada_en := -10  # fotograma en que se cerró


func _ready() -> void:
	layer = 9  # debajo del inventario (10), encima del HUD
	_fuente = Estilo.fuente(Estilo.FUENTE_HUD)
	_lienzo = Control.new()
	_lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.visible = false
	_lienzo.draw.connect(_dibujar)
	add_child(_lienzo)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_apretada_en = -1
		cerrar(false)


# ---------------------------------------------------------------- abrir y cerrar

## ¿Se puede abrir ahora? (sin ventanas, sin construir, sin el móvil en la mano, vivo...)
func puede_abrir() -> bool:
	if mundo == null or mundo.jugador == null or mundo.supervivencia.esta_muerto or get_tree().paused:
		return false
	if mundo.ventana_inventario.abierta or mundo.ventana_mapa.abierta or mundo.movil.abierto or mundo.construccion.activo:
		return false
	if mundo.subir_bajar.ocupado or mundo.talando or (mundo.depuracion and mundo.depuracion.get("abierto")):
		return false
	if not get_tree().get_nodes_in_group("dialogo_abierto").is_empty() or not get_tree().get_nodes_in_group("vinetas").is_empty():
		return false
	var foco := get_viewport().gui_get_focus_owner()
	return not (foco is LineEdit or foco is TextEdit)


## Lo pregunta el mundo en vez de mirar la tecla: con el mando, ← no construye hasta saber que era un toque corto.
func quiere_construir() -> bool:
	if Time.get_ticks_msec() - _toque_en < 250:
		_toque_en = -10000
		return true
	return Input.is_action_just_pressed("construir") and _apretada_en < 0 and not abierta


## Lo pregunta el módulo "cargar": la Q es un toque corto para él y la rueda si se mantiene.
func quiere_cargar() -> bool:
	if Time.get_ticks_msec() - _toque_cargar_en < 250:
		_toque_cargar_en = -10000
		return true
	return Input.is_action_just_pressed("cargar") and _apretada_en < 0 and not abierta


## ¿Esta tecla también es la de cargar, y hay a quien cargar o bajar? (si no, la rueda se abre al instante)
func _puede_ser_cargar(evento: InputEvent) -> bool:
	var cargar: Node = mundo.modulo("cargar")
	return cargar != null and evento.is_action("cargar") and cargar.hay_a_quien()


func abrir() -> void:
	if abierta or not puede_abrir():
		return
	pestanas = _hacer_pestanas()
	pestana = 0
	while pestana < pestanas.size() - 1 and pestanas[pestana].cosas.is_empty():
		pestana += 1
	elegido = -1
	_angulo = NAN
	_raton = Vector2.ZERO
	_agachado = Input.is_action_pressed("agacharse")
	abierta = true
	_lienzo.visible = true
	_lienzo.queue_redraw()


## con_eleccion = true: hace lo que esté apuntado. false: cancelar.
func cerrar(con_eleccion: bool) -> void:
	if not abierta:
		return
	abierta = false
	_cerrada_en = Engine.get_process_frames()
	_lienzo.visible = false
	var cosas: Array = pestanas[pestana].cosas
	if con_eleccion and elegido >= 0 and elegido < cosas.size():
		_hacer(cosas[elegido])


## ¿Son de la rueda los botones? También un instante después de cerrarla: el ○ que cancela no hace rodar.
func manda() -> bool:
	return abierta or Engine.get_process_frames() - _cerrada_en <= 2


## Mientras está abierta L1 cambia de pestaña: agacharse se queda como estaba al abrirla.
func agachado() -> bool:
	return _agachado if abierta else Input.is_action_pressed("agacharse")


## ← y → del teclado apuntan: mientras se usan no se anda con ellas (con WASD sí).
func flechas_ocupadas() -> bool:
	return abierta and [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN].any(func(k): return Input.is_physical_key_pressed(k))


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("rueda"):
		if abierta or not puede_abrir():
			return
		if evento is InputEventJoypadButton and evento.is_action("construir") and _a_pie():
			_apretada_en = Time.get_ticks_msec()
			_es_cargar = false
		elif _puede_ser_cargar(evento):
			_apretada_en = Time.get_ticks_msec()
			_es_cargar = true
		else:
			abrir()
			get_viewport().set_input_as_handled()
		return
	if evento.is_action_released("rueda"):
		if _apretada_en >= 0:
			_apretada_en = -1
			if puede_abrir():
				if _es_cargar:
					_toque_cargar_en = Time.get_ticks_msec()
				else:
					_toque_en = Time.get_ticks_msec()
		elif abierta:
			cerrar(true)
			get_viewport().set_input_as_handled()
		return
	if not abierta:
		return
	var usado := true
	if evento is InputEventMouseMotion:
		_raton = (_raton + evento.relative).limit_length(RATON_MAX)
		if _raton.length() >= RATON_MIN:
			apuntar(Vector2.UP.angle_to(_raton))
	elif evento is InputEventMouseButton:
		if evento.pressed:
			match evento.button_index:
				MOUSE_BUTTON_WHEEL_DOWN: cambiar_pestana(1)
				MOUSE_BUTTON_WHEEL_UP: cambiar_pestana(-1)
				MOUSE_BUTTON_RIGHT: cerrar(false)
	elif evento is InputEventJoypadButton:
		if evento.pressed:
			match evento.button_index:
				JOY_BUTTON_LEFT_SHOULDER: cambiar_pestana(-1)
				JOY_BUTTON_RIGHT_SHOULDER: cambiar_pestana(1)
				JOY_BUTTON_B: cerrar(false)
				JOY_BUTTON_START:
					cerrar(false)
					usado = false
	elif evento is InputEventKey and evento.pressed:
		match evento.physical_keycode:
			KEY_RIGHT: _paso(1)
			KEY_LEFT: _paso(-1)
			KEY_DOWN: cambiar_pestana(1)
			KEY_UP: cambiar_pestana(-1)
			KEY_ESCAPE: cerrar(false)
			_: usado = false
	else:
		usado = false
	if usado:
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _apretada_en >= 0:
		if not puede_abrir():
			_apretada_en = -1
		elif Time.get_ticks_msec() - _apretada_en >= TOQUE_MS:
			_apretada_en = -1
			abrir()
	if not abierta:
		return
	if not puede_abrir():
		cerrar(false)
		return
	var stick := Input.get_vector("mirar_izquierda", "mirar_derecha", "mirar_arriba", "mirar_abajo")
	if stick.length() >= STICK_MIN:  # (al soltar el stick se queda lo último apuntado)
		apuntar(Vector2.UP.angle_to(stick))


## angulo en radianes, 0 = arriba y hacia la derecha en positivo.
func apuntar(angulo: float) -> void:
	_angulo = angulo
	var n: int = pestanas[pestana].cosas.size()
	var nuevo := posmod(roundi(angulo / TAU * n), n) if n > 0 else -1
	if nuevo != elegido:
		elegido = nuevo
		_lienzo.queue_redraw()


func cambiar_pestana(paso: int) -> void:
	pestana = posmod(pestana + paso, pestanas.size())
	elegido = -1
	if not is_nan(_angulo):
		apuntar(_angulo)
	_lienzo.queue_redraw()


func _paso(d: int) -> void:
	var n: int = pestanas[pestana].cosas.size()
	if n > 0:
		elegido = (0 if d > 0 else n - 1) if elegido < 0 else posmod(elegido + d, n)
		_angulo = NAN
		_raton = Vector2.ZERO
		_lienzo.queue_redraw()


func _a_pie() -> bool:
	return mundo.coche_actual == null and mundo.bici_actual == null


# ---------------------------------------------------------------- qué hay en cada pestaña

func _hacer_pestanas() -> Array:
	var armas := _armas()
	var lista := []
	if armas.size() > MAX_POR_PESTANA:
		lista.append({"nombre": "Guns", "vacio": "", "cosas": armas.filter(func(a): return a.id == "" or a.fuego)})
		lista.append({"nombre": "Melee", "vacio": "", "cosas": armas.filter(func(a): return a.id != "" and not a.fuego)})
	else:
		lista.append({"nombre": "Weapons", "vacio": "Not from here", "cosas": armas})
	lista.append({"nombre": "Actions", "vacio": "Nothing to do", "cosas": _acciones()})
	lista.append({"nombre": "Radio", "vacio": "No radio here", "cosas": _emisoras()})
	return lista


## Las mismas armas por las que pasa R1 (arsenal.siguiente). En un vehículo, solo las de fuego y si se puede tirar.
func _armas() -> Array:
	var en_coche: bool = mundo.coche_actual != null
	if mundo.bici_actual or mundo.arsenal == null or (en_coche and not mundo.tira_desde_el_coche()):
		return []
	var ahora: String = mundo.arsenal.en_mano
	if ahora == "":
		ahora = "pala" if mundo.lleva_pala else ("pistola" if mundo.lleva_pistola else "")
	var claves := ["pistola"]
	for clave in mundo.arsenal.ORDEN:
		if clave in ["hoz", "martillo"] and mundo.arsenal.tiene("hozymartillo"):
			continue
		if mundo.arsenal.tiene(clave) and (Armas.es_fuego(clave) or not en_coche):
			claves.append(clave)
	if not en_coche and mundo.mochila.cantidad("Diglater Shovel") > 0:
		claves.append("pala")
	claves.append("")
	return claves.map(func(c): return _arma(c, c == ahora))


func _arma(clave: String, activa: bool) -> Dictionary:
	if clave == "":
		return {"id": "", "tipo": "arma", "nombre": "Empty hands", "texto": "Put it away", "icono": "objetos/guantes.png", "activa": activa, "fuego": false}
	if clave == "pala":
		return {"id": clave, "tipo": "arma", "nombre": "Shovel", "texto": "Hits and digs", "icono": "objetos/zapador.png", "activa": activa, "fuego": false}
	var fuego := Armas.es_fuego(clave)
	var datos: Dictionary = Armas.ARMAS.get(clave, Armas.GOLPE.get(clave, Armas.TIRAR.get(clave, {})))
	var texto := "Throw it" if Armas.TIRAR.has(clave) else "Melee"
	if fuego:
		var a = mundo.disparos.de_clave(clave)
		texto = "%d / ∞" % a.balas if mundo.disparos.infinitas() else a.texto(mundo.mochila.cantidad(a.d["objeto_cargador"]))
	return {"id": clave, "tipo": "arma", "nombre": String(datos["nombre"]), "texto": texto,
		"icono": "objetos/%s.png" % ("hoz" if clave == "hozymartillo" else clave), "activa": activa, "fuego": fuego}


func _acciones() -> Array:
	var l := []
	var coche: Node3D = mundo.coche_actual
	if _a_pie():
		_accion(l, "linterna", "Phone light", "Uses phone battery", "hud/tinta/linterna.svg", bool(mundo.lleva_linterna))
		_accion(l, "movil", "Phone", "Take it out", "hud/tinta/telefono.svg")
	elif coche and coche.conduzco and coche.datos.luz > 0.0:
		_accion(l, "linterna", "Headlights", "On / off", "hud/tinta/linterna.svg")
	_accion(l, "mapa", "Map", "Open it", "hud/tinta/mapa.svg")
	if coche and Especial.texto(coche, true) != "":
		_accion(l, "fabricar", Especial.texto(coche, true), "", "objetos/kit_mecanico.png")
	if _a_pie():
		_accion(l, "construir", "Build", "Build mode", "objetos/martillo.png")
		_accion(l, "fabricar", "Craft", "Open the craft list", "objetos/kit_mecanico.png")
		if Fisica.on("limosna") and mundo.modulo("limosna"):
			_con_objeto(l, "moneda", "moneda", "Throw a kopeck")
		var vicios: Node = mundo.modulo("vicios")
		if Fisica.on("vicios") and vicios:
			_con_objeto(l, "fumar", "cigarrillos", "Smoke")
			_con_objeto(l, "vodka", "vodka", "Drink vodka")
			_accion(l, "cuclillas", "Slav squat", "Heels down", "objetos/jogging.png", bool(vicios.yo.cuclillas))
		var equipo: Node = mundo.modulo("equipo")
		if equipo and equipo.cuantos_bolsillos() > 0:
			_accion(l, "bolsillo", "Belt pouch", "Use what you need", "objetos/cinturon_herramientas.png")
	var mascota: Node = mundo.modulo("mascota")
	if mascota and Fisica.on("mascotas"):
		_accion(l, "llamar_mascota", "Whistle", "Call your pet", "objetos/hueso.png")
		if mascota.perro and _a_pie():
			_accion(l, "mascota_orden", "Pet: sit / follow", "", "objetos/collar.png")
	if mundo.modulo("campana") and mundo.modulo("campana").get("cuotas"):
		_accion(l, "cuotas", "Quotas", "Your card", "objetos/formulario.png")
	return l


func _accion(l: Array, id: String, nombre: String, texto: String, icono: String, activa := false) -> void:
	l.append({"id": id, "tipo": "accion", "nombre": nombre, "texto": texto, "icono": icono, "activa": activa})


## Solo si llevas ese objeto; debajo, cuántos te quedan.
func _con_objeto(l: Array, id: String, objeto: String, nombre: String) -> void:
	var n: int = mundo.mochila.cantidad(mundo.OBJETOS[objeto]["nombre"])
	if n > 0:
		_accion(l, id, nombre, "x%d" % n, "objetos/%s.png" % objeto)


## La radio del vehículo o, con las cuatro emisoras (RA-01), la de bolsillo. Hoy hay dos formas de guardarla:
## sí o no (una emisora) o un número (0 = apagada). Se mira cuál trae scripts/modulos/propaganda.gd.
func _emisoras() -> Array:
	var p: Node = mundo.modulo("propaganda")
	if p == null or not Fisica.on("propaganda"):
		return []
	var coche: Node3D = mundo.coche_actual
	var varias: bool = p.has_method("numero_radio")
	var ahora := 0
	if coche:
		if not p.con_radio(coche):
			return []
		ahora = p.numero_radio(coche) if varias else int(bool(coche.extra.get("radio", false)))
	elif varias and mundo.OBJETOS.has("radio_portatil") and mundo.mochila.cantidad(mundo.OBJETOS["radio_portatil"]["nombre"]) > 0:
		ahora = p.get("_bolsillo_n")
	else:
		return []
	var textos := load("res://datos/radio.gd")
	var lista: Array = textos.EMISORAS if varias else [{"nombre": textos.EMISORA, "dial": "ON", "lema": "The only station"}]
	var l := []
	for i in lista.size():
		l.append({"id": str(i + 1), "tipo": "radio", "nombre": lista[i]["nombre"], "texto": lista[i]["lema"],
			"letra": String(lista[i]["dial"]).trim_suffix(" FM"), "activa": ahora == i + 1})
	l.append({"id": "0", "tipo": "radio", "nombre": "Radio off", "texto": "Silence", "letra": "OFF", "activa": ahora == 0})
	return l


# ---------------------------------------------------------------- hacer lo elegido

func _hacer(cosa: Dictionary) -> void:
	match cosa.tipo:
		"arma": _sacar(cosa.id)
		"radio": _sintonizar(int(cosa.id))
		"accion":
			if cosa.id == "construir":
				_toque_en = Time.get_ticks_msec()
			else:
				_pulsar(cosa.id)


func _sacar(clave: String) -> void:
	var a: Node = mundo.arsenal
	if a.en_mano == clave and clave != "":
		return
	match clave:
		"":
			if a.en_mano != "":
				a.guardar_arma()
			elif mundo.lleva_pala:
				mundo.alternar_pala()
			elif mundo.lleva_pistola:
				mundo.alternar_pistola()
		"pistola":
			if a.en_mano != "" or not mundo.lleva_pistola:
				a.guardar_arma(true)
				mundo.alternar_pistola()
		"pala":
			if not mundo.lleva_pala:
				mundo.alternar_pala()
		_:
			a.equipar(clave)


func _sintonizar(n: int) -> void:
	var p: Node = mundo.modulo("propaganda")
	var coche: Node3D = mundo.coche_actual
	if p.has_method("numero_radio"):
		if coche:
			coche.poner_extra("radio", n)
		else:
			p._poner_bolsillo(n)
		p.emisora.anunciar(n)
	elif coche:
		coche.poner_extra("radio", n > 0)
	p.set("_espera", 0.0)


## Pulsa y suelta una acción como si fuera su tecla.
func _pulsar(accion: String) -> void:
	for apretada in [true, false]:
		var e := InputEventAction.new()
		e.action = accion
		e.pressed = apretada
		Input.parse_input_event(e)
		for i in 3:
			await get_tree().process_frame


# ---------------------------------------------------------------- dibujo

func _dibujar() -> void:
	var l := _lienzo
	var centro := l.size / 2.0
	var fuera := minf(l.size.x, l.size.y) * 0.4
	var dentro := fuera * 0.46
	l.draw_rect(Rect2(Vector2.ZERO, l.size), Color(0, 0, 0, 0.42))
	var hoja: Dictionary = pestanas[pestana]
	var cosas: Array = hoja.cosas
	var n := cosas.size()
	for i in n:
		var c: Dictionary = cosas[i]
		var este := i == elegido
		var forma := _sector(centro, TAU * i / n, TAU / n, dentro, fuera * (1.035 if este else 1.0))
		l.draw_colored_polygon(forma, Estilo.PAPEL if este else Color(Estilo.MANCHA, 0.82))
		forma.append(forma[0])
		l.draw_polyline(forma, Estilo.AVISO if c.activa else Color(Estilo.TINTA_CLARA, 0.35), 3.0 if c.activa else 1.3, true)
		var medio := centro + Vector2.UP.rotated(TAU * i / n) * (dentro + fuera) * 0.5
		var lado := minf(fuera * 0.34, (dentro + fuera) * 0.5 * TAU / n * 0.72)
		if c.has("letra"):
			_texto(c.letra, medio + Vector2(0, 9), 26, Estilo.TINTA if este else Estilo.TINTA_CLARA)
		else:
			l.draw_texture_rect(_icono(c.icono), Rect2(medio - Vector2.ONE * lado / 2.0, Vector2.ONE * lado), false)
	l.draw_circle(centro, dentro - 7.0, Color(Estilo.MANCHA, 0.88), true, -1.0, true)
	_nombres_pestanas(centro + Vector2(0, -dentro * 0.56))
	if elegido >= 0 and elegido < n:
		var ancho := dentro * 1.7
		var y := centro.y - dentro * 0.1
		y += _parrafo(cosas[elegido].nombre, Vector2(centro.x, y), 23, ancho, Estilo.TINTA_CLARA)
		_parrafo(cosas[elegido].texto, Vector2(centro.x, y), 15, ancho * 0.94, Color(Estilo.TINTA_CLARA, 0.7))
	else:
		_texto(hoja.vacio if n == 0 else "Choose", centro + Vector2(0, 7), 20, Estilo.TINTA_CLARA)
	_texto("L1 / R1: tab" if Ajustes.usando_mando else "Wheel: tab", centro + Vector2(0, dentro * 0.74), 14, Color(Estilo.TINTA_CLARA, 0.8))


func _icono(ruta: String) -> Texture2D:
	if not _iconos.has(ruta):
		_iconos[ruta] = load("res://assets/" + ruta)
	return _iconos[ruta]


func _nombres_pestanas(donde: Vector2) -> void:
	var total := 0.0
	var anchos := []
	for p in pestanas:
		anchos.append(_fuente.get_string_size(p.nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
		total += anchos[-1] + 10.0
	var x := donde.x - (total - 10.0) / 2.0
	for i in pestanas.size():
		_lienzo.draw_string(_fuente, Vector2(x, donde.y), pestanas[i].nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			Estilo.AVISO if i == pestana else Color(Estilo.TINTA_CLARA, 0.6))
		x += anchos[i] + 10.0


func _texto(t: String, donde: Vector2, tam: int, color: Color) -> void:
	var w := _fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	_lienzo.draw_string(_fuente, donde - Vector2(w / 2.0, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


## Texto centrado en varias líneas. Devuelve lo que ocupa de alto.
func _parrafo(t: String, arriba: Vector2, tam: int, ancho: float, color: Color) -> float:
	if t == "":
		return 0.0
	_lienzo.draw_multiline_string(_fuente, arriba - Vector2(ancho / 2.0, 0), t, HORIZONTAL_ALIGNMENT_CENTER, ancho, tam, 3, color)
	return _fuente.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, ancho, tam, 3).y + 2.0


## Un trozo de la rueda con el borde un poco irregular, como el resto del HUD dibujado a mano.
func _sector(centro: Vector2, medio: float, abre: float, r0: float, r1: float) -> PackedVector2Array:
	var puntos := PackedVector2Array()
	var trozos := maxi(8, int(abre * 14.0))
	for lado in 2:
		var r := r1 if lado == 0 else r0
		var mitad := abre / 2.0 - 3.0 / r
		for i in trozos + 1:
			var t := float(i) / trozos
			var a := medio + lerpf(-mitad, mitad, t if lado == 0 else 1.0 - t)
			puntos.append(centro + Vector2.UP.rotated(a) * (r + sin(a * 23.0 + lado) * 1.4))
	return puntos

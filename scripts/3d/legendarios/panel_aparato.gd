extends CanvasLayer
## EL PANEL DE UN OBJETO LEGENDARIO: a la izquierda la lista de pasos, a la derecha el paso que toca, con sus agujas,
## flechas y palancas. El mundo NO se para: los infectados siguen viniendo. Lo hecho queda guardado al cerrar.
## Teclas: A/D/W/S o flechas, E (o Intro o Espacio) para actuar, Esc para soltar. Mando: cruceta, A, L1 y R1, B.

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const DatosObjetos = preload("res://datos/objetos.gd")
const ALTO := Vector2(560, 330)
const DIRS := ["izq", "der", "arr", "aba"]
const VENTANA_RITMO := 0.17  # segundos de margen para acertar una nota
const VERDE := Color("7fb35a")

var mundo: Node3D
var aparato: Node3D
var ficha: Dictionary
var cerrando := false
var pulsado := {}  # lo que está apretado ahora
var p := {}  # el paso en curso y sus números
var lienzo: Control
var filas: Array[Label] = []
var aviso: Label
var _t := 0.0
var _rojo := 0.0
var _bien := 0.0
var _sonido: AudioStreamPlayer
var _iconos := {}  # tipo -> dibujo. Hay que guardarlos: si nadie los tiene, Godot los suelta y sale un cuadrado gris


func _ready() -> void:
	layer = 10
	add_to_group("dialogo_abierto")


func abrir(el_mundo: Node3D, el_aparato: Node3D) -> void:
	mundo = el_mundo
	aparato = el_aparato
	ficha = aparato.ficha
	mundo.jugador.puede_moverse = false
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.32)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var partes: Array = Estilo.panel_centrado(ficha["titulo"])
	add_child(partes[0])
	var columna: VBoxContainer = partes[1]
	var hace: Label = Estilo.etiqueta(ficha["hace"], 17, Estilo.COLOR_TEXTO)
	hace.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(hace)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 26)
	columna.add_child(lados)
	var lista := VBoxContainer.new()
	lista.custom_minimum_size.x = 285
	lista.add_theme_constant_override("separation", 12)
	lados.add_child(lista)
	for i in ficha["pasos"].size():
		var l: Label = Estilo.etiqueta("", 17, Estilo.COLOR_TEXTO)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 285
		lista.add_child(l)
		filas.append(l)
	lienzo = Control.new()
	lienzo.custom_minimum_size = ALTO
	lienzo.draw.connect(_dibujar)
	lados.add_child(lienzo)
	aviso = Estilo.etiqueta(ficha["lema"], 16, Estilo.COLOR_ACENTO)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(aviso)
	var ayuda: Label = Estilo.etiqueta("The world does not wait for you  ·  Esc: let go (your progress stays)", 13, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(ayuda)
	_sonido = AudioStreamPlayer.new()
	_sonido.volume_db = -10.0
	add_child(_sonido)
	_empezar_paso()


func cerrar() -> void:
	if cerrando:
		return
	cerrando = true
	remove_from_group("dialogo_abierto")
	if is_instance_valid(mundo) and not mundo.supervivencia.esta_muerto:
		mundo.jugador.puede_moverse = true
	if is_instance_valid(aparato):
		aparato.panel = null
	queue_free()


func _sonar(cual: String, tono := 1.0) -> void:
	var ruta := "res://assets/audio/sfx/%s.wav" % cual
	if ResourceLoader.exists(ruta):
		_sonido.stream = load(ruta)
		_sonido.pitch_scale = tono
		_sonido.play()


func _nombre(tipo: String) -> String:
	return String(DatosObjetos.OBJETOS[tipo]["nombre"])


# ---------------------------------------------------------------- los pasos

func _empezar_paso() -> void:
	var n: int = aparato.estado["paso"]
	for i in filas.size():
		filas[i].text = "%s  %d. %s" % ["✓" if i < n else (">" if i == n else " "), i + 1, ficha["pasos"][i]["texto"]]
		filas[i].add_theme_color_override("font_color", VERDE if i < n else (Estilo.COLOR_ACENTO if i == n else Estilo.COLOR_TEXTO_APAGADO))
	if n >= ficha["pasos"].size():
		return
	p = ficha["pasos"][n].duplicate()
	_t = 0.0
	match String(p["tipo"]):
		"bombear":
			p["v"] = 0.0
		"aguja":
			p["bien"] = 0
			p["zona"] = randf_range(0.2, 0.8)
		"dial":
			p["i"] = 0
		"frecuencia":
			p["v"] = 0.5
			p["meta"] = randf_range(0.08, 0.32) if randf() < 0.5 else randf_range(0.68, 0.92)
			p["k"] = 0.0
		"codigo":
			_nuevo_codigo()
		"ritmo":
			_nuevo_ritmo()
		"equilibrio":
			p["v"] = 0.0
			p["vel"] = 0.0
			p["k"] = 0.0
		"llaves":
			p["k"] = 0.0
		"objeto":
			p["i"] = 0
			p["lista"] = mundo.mochila.contenido.keys().filter(func(x): return _se_copia(mundo.mochila.tipo_de(x)))


## Los legendarios no se fotocopian: la ley del pueblo tiene un límite.
func _se_copia(tipo: String) -> bool:
	return tipo != "" and tipo != "p" and not tipo.begins_with("leg_")


func _nuevo_codigo() -> void:
	p["flechas"] = range(int(p["largo"])).map(func(_i): return DIRS.pick_random())
	p["i"] = 0
	p["mira"] = 0.9 + 0.36 * float(p["largo"])
	_t = 0.0


func _nuevo_ritmo() -> void:
	p["flechas"] = range(int(p["largo"])).map(func(_i): return DIRS.pick_random())
	p["notas"] = range(int(p["largo"])).map(func(_i): return 0)  # 0 falta, 1 bien, -1 mal
	_t = -1.6


func _hecho(valor: Variant = null) -> void:
	if p.has("guarda"):
		aparato.estado["datos"][p["guarda"]] = valor
	aparato.estado["paso"] += 1
	_bien = 1.0
	_sonar("mueble_sello", 1.0)
	aviso.text = "Step complete, comrade."
	aparato.al_avanzar()
	if aparato.estado["paso"] >= ficha["pasos"].size():
		var a := aparato
		cerrar()
		a.lanzar()
		return
	_empezar_paso()


func _fallo(texto: String) -> void:
	_rojo = 1.0
	aviso.text = texto
	_sonar("arranque_falla", 1.1)
	aparato.fallar()


## Una tecla apretada: izq, der, arr, aba u ok.
func apretar(que: String) -> void:
	pulsado[que] = true
	if p.is_empty() or cerrando:
		return
	match String(p["tipo"]):
		"material":
			if que == "ok":
				_poner_material()
		"bombear":
			if que == "ok":
				p["v"] += 1.0 / float(p["golpes"]) + 0.012
				aparato.mover("bombear")
				_sonar("roce_metal", 0.8 + 0.5 * float(p["v"]))
				if p["v"] >= 1.0:
					_hecho()
		"aguja":
			if que == "ok":
				if absf(_aguja() - float(p["zona"])) <= float(p["ancho"]) / 2.0:
					p["bien"] += 1
					p["zona"] = randf_range(0.12, 0.88)
					_bien = 0.6
					_sonar("mueble_tecla", 1.0 + 0.12 * p["bien"])
					if p["bien"] >= int(p["veces"]):
						_hecho()
				else:
					p["bien"] = maxi(0, p["bien"] - 1)
					_fallo("Missed. The machine hits back.")
		"dial":
			var n: int = p["opciones"].size()
			if que in ["izq", "der"]:
				p["i"] = posmod(p["i"] + (1 if que == "der" else -1), n)
				_sonar("mueble_tecla", 0.9)
			elif que == "ok":
				_hecho(p["opciones"][p["i"]][0])
		"objeto":
			if p["lista"].is_empty():
				aviso.text = "Your bag has nothing worth copying."
			elif que in ["izq", "der"]:
				p["i"] = posmod(p["i"] + (1 if que == "der" else -1), p["lista"].size())
				_sonar("mueble_tecla", 0.9)
			elif que == "ok":
				_hecho(mundo.mochila.tipo_de(p["lista"][p["i"]]))
		"codigo":
			if que == "ok" or _t < p["mira"]:
				return
			if p["flechas"][p["i"]] == que:
				p["i"] += 1
				_sonar("mueble_tecla", 0.9 + 0.08 * p["i"])
				if p["i"] >= p["flechas"].size():
					_hecho()
			else:
				_fallo("Wrong. Moscow sends a new one.")
				_nuevo_codigo()
		"ritmo":
			if que != "ok":
				_tocar(que)


func soltar(que: String) -> void:
	pulsado.erase(que)


func _poner_material() -> void:
	var nombre := _nombre(p["que"])
	if mundo.mochila.cantidad(nombre) < int(p["n"]):
		aviso.text = "You need %d × %s." % [p["n"], nombre]
		_sonar("golpe_seco", 1.2)
		return
	mundo.mochila.quitar(nombre, int(p["n"]))
	_hecho()


func _aguja() -> float:
	return 0.5 + 0.5 * sin(_t * float(p["vel"]) * PI)


func _tocar(que: String) -> void:
	for i in p["flechas"].size():
		if p["notas"][i] == 0 and absf(_t - i * float(p["paso"])) <= VENTANA_RITMO:
			var va: bool = p["flechas"][i] == que
			p["notas"][i] = 1 if va else -1
			if va:
				_bien = 0.4
				aparato.nota(DIRS.find(que))
			else:
				_rojo = 0.6
				aparato.nota(-1)
			return


func _process(delta: float) -> void:
	if cerrando:
		return
	if not is_instance_valid(aparato) or mundo.supervivencia.esta_muerto \
			or aparato.global_position.distance_to(mundo.jugador.global_position) > 4.0:
		cerrar()
		return
	_t += delta
	_rojo = move_toward(_rojo, 0.0, delta * 2.0)
	_bien = move_toward(_bien, 0.0, delta * 2.0)
	var lado := float(pulsado.has("der")) - float(pulsado.has("izq"))
	match String(p.get("tipo", "")):
		"bombear":
			p["v"] = maxf(0.0, p["v"] - 0.16 * delta)
		"frecuencia":
			p["v"] = clampf(p["v"] + lado * 0.22 * delta, 0.0, 1.0)
			p["meta"] = clampf(p["meta"] + sin(_t * 0.7) * 0.012 * delta, 0.02, 0.98)
			p["k"] = clampf(p["k"] + (delta if _senal() > 0.8 else -delta * 0.8), 0.0, p["seg"])
			aparato.mover("girar", p["v"])
			if p["k"] >= p["seg"]:
				_hecho()
		"equilibrio":
			# se cae sola hacia el lado al que ya está inclinada, con tirones
			p["vel"] += (p["v"] * 1.1 + sin(_t * 1.9) * 0.55 + sin(_t * 4.3 + 1.0) * 0.4 + lado * 2.6) * delta
			p["vel"] *= exp(-1.5 * delta)
			p["v"] += p["vel"] * delta
			if absf(p["v"]) <= p["zona"]:
				p["k"] += delta
				if p["k"] >= p["seg"]:
					_hecho()
			else:
				p["k"] = maxf(0.0, p["k"] - delta * 0.5)
				if absf(p["v"]) >= 1.0:
					p["v"] = 0.0
					p["vel"] = 0.0
					p["k"] *= 0.5
					_fallo("Overload! Try to be more centrist, comrade.")
		"llaves":
			p["k"] = clampf(p["k"] + (delta if pulsado.has("izq") and pulsado.has("der") else -delta * 2.0), 0.0, p["seg"])
			aparato.mover("llaves", float(p["k"]) / float(p["seg"]))
			if p["k"] >= p["seg"]:
				_hecho()
		"ritmo":
			for i in p["flechas"].size():
				if p["notas"][i] == 0 and _t > i * float(p["paso"]) + VENTANA_RITMO:
					p["notas"][i] = -1
					_rojo = 0.5
			if _t > p["flechas"].size() * float(p["paso"]) + 0.4:
				var bien: int = p["notas"].count(1)
				if bien >= ceili(p["flechas"].size() * 0.7):
					_hecho()
				else:
					_fallo("%d of %d. The people have ears, comrade." % [bien, p["flechas"].size()])
					_nuevo_ritmo()
	if not cerrando:
		lienzo.queue_redraw()


func _senal() -> float:
	return exp(-pow((float(p["v"]) - float(p["meta"])) / 0.05, 2.0))


func _input(evento: InputEvent) -> void:
	if cerrando or not (evento is InputEventKey or evento is InputEventJoypadButton):
		return
	var que := ""
	var salir := false
	if evento is InputEventJoypadButton:
		que = {JOY_BUTTON_DPAD_LEFT: "izq", JOY_BUTTON_LEFT_SHOULDER: "izq", JOY_BUTTON_DPAD_RIGHT: "der", JOY_BUTTON_RIGHT_SHOULDER: "der",
			JOY_BUTTON_DPAD_UP: "arr", JOY_BUTTON_DPAD_DOWN: "aba", JOY_BUTTON_A: "ok"}.get(evento.button_index, "")
		salir = evento.button_index == JOY_BUTTON_B
	else:
		que = {KEY_A: "izq", KEY_LEFT: "izq", KEY_D: "der", KEY_RIGHT: "der", KEY_W: "arr", KEY_UP: "arr", KEY_S: "aba", KEY_DOWN: "aba",
			KEY_E: "ok", KEY_ENTER: "ok", KEY_SPACE: "ok"}.get(evento.physical_keycode, "")
		salir = evento.is_action_pressed("pausa")
	get_viewport().set_input_as_handled()
	if salir and evento.is_pressed():
		cerrar()
	elif que != "":
		if not evento.is_pressed():
			soltar(que)
		elif not evento.is_echo():
			apretar(que)


# ---------------------------------------------------------------- el dibujo

func _texto(t: String, y: float, tam := 20, color := Estilo.COLOR_CREMA) -> void:
	lienzo.draw_string(Estilo.FUENTE_TITULO, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, ALTO.x, tam, color)


func _flecha(c: Vector2, r: float, cual: String, color: Color) -> void:
	var a: float = {"der": 0.0, "aba": PI / 2, "izq": PI, "arr": -PI / 2}[cual]
	var d := Vector2.from_angle(a)
	var n := d.orthogonal()
	lienzo.draw_colored_polygon(PackedVector2Array([c + d * r, c + n * r * 0.85, c - n * r * 0.85]), color)
	lienzo.draw_line(c, c - d * r * 0.85, color, r * 0.62)


func _barra(r: Rect2, k: float, color: Color) -> void:
	lienzo.draw_rect(r, Color(0, 0, 0, 0.55))
	lienzo.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0.0, 1.0), r.size.y)), color)
	lienzo.draw_rect(r, Estilo.COLOR_BORDE, false, 2.0)


func _dibujar() -> void:
	var fondo := Color(0.07, 0.065, 0.06).lerp(Estilo.COLOR_ROJO, _rojo * 0.5).lerp(VERDE, _bien * 0.25)
	lienzo.draw_rect(Rect2(Vector2.ZERO, ALTO), fondo)
	lienzo.draw_rect(Rect2(Vector2.ZERO, ALTO), Estilo.COLOR_BORDE, false, 3.0)
	if p.is_empty():
		return
	var cx := ALTO.x / 2.0
	_texto(String(p["texto"]).to_upper(), 40, 24, Estilo.COLOR_ACENTO)
	var pie := ""
	match String(p["tipo"]):
		"material":
			var hay: int = mundo.mochila.cantidad(_nombre(p["que"]))
			if not _iconos.has(p["que"]):
				_iconos[p["que"]] = load(DatosObjetos.OBJETOS[p["que"]]["icono"])
			var icono: Texture2D = _iconos[p["que"]]
			lienzo.draw_texture_rect(icono, Rect2(cx - 60, 80, 120, 120), false, Color.WHITE if hay >= p["n"] else Color(1, 1, 1, 0.35))
			_texto("%s   %d / %d" % [_nombre(p["que"]), hay, p["n"]], 240, 21, VERDE if hay >= p["n"] else Estilo.COLOR_ROJO.lightened(0.3))
			pie = "E: put it in"
		"bombear":
			_barra(Rect2(80, 140, ALTO.x - 160, 46), p["v"], Estilo.COLOR_ROJO.lerp(VERDE, clampf(p["v"], 0, 1)))
			pie = "E, E, E, E! It leaks"
		"aguja":
			var r := Rect2(60, 140, ALTO.x - 120, 46)
			_barra(r, 0.0, VERDE)
			lienzo.draw_rect(Rect2(r.position.x + (p["zona"] - p["ancho"] / 2.0) * r.size.x, r.position.y, p["ancho"] * r.size.x, r.size.y), VERDE)
			var x := r.position.x + _aguja() * r.size.x
			lienzo.draw_line(Vector2(x, 124), Vector2(x, 202), Estilo.COLOR_CREMA, 5.0)
			for i in int(p["veces"]):
				lienzo.draw_circle(Vector2(cx + (i - (p["veces"] - 1) / 2.0) * 34.0, 240), 10.0, VERDE if i < p["bien"] else Color(0.3, 0.28, 0.25))
			pie = "E when the needle is in the green"
		"dial", "objeto":
			var es_dial: bool = p["tipo"] == "dial"
			var n: int = p["opciones"].size() if es_dial else p["lista"].size()
			if n > 0:
				_texto(String(p["opciones"][p["i"]][1]) if es_dial else String(p["lista"][p["i"]]), 170, 34)
				_flecha(Vector2(48, 160), 20, "izq", Estilo.COLOR_ACENTO)
				_flecha(Vector2(ALTO.x - 48, 160), 20, "der", Estilo.COLOR_ACENTO)
				_texto("%d / %d" % [p["i"] + 1, n], 225, 17, Estilo.COLOR_TEXTO_APAGADO)
			pie = "A / D: choose   ·   E: confirm"
		"frecuencia":
			var r := Rect2(60, 90, ALTO.x - 120, 110)
			lienzo.draw_rect(r, Color(0.02, 0.09, 0.05))
			var onda := PackedVector2Array()
			var s := _senal()
			for i in 90:
				var u := i / 89.0
				var ruido := sin(u * 97.0 + _t * 31.0) * sin(u * 41.0 - _t * 23.0)
				onda.append(r.position + Vector2(u * r.size.x, 55.0 + 46.0 * lerpf(ruido * 0.7, sin(u * 25.0 + _t * 6.0), s)))
			lienzo.draw_polyline(onda, Color(0.45, 0.95, 0.5), 2.5)
			_texto("%.1f MHz" % (88.0 + 20.0 * p["v"]), 232, 22)
			_barra(Rect2(140, 246, ALTO.x - 280, 14), p["k"] / p["seg"], VERDE)
			pie = "Hold A / D: tune until the wave is clean, then keep it"
		"codigo":
			var mirando: bool = _t < p["mira"]
			var n: int = p["flechas"].size()
			for i in n:
				var c := Vector2(cx + (i - (n - 1) / 2.0) * 66.0, 160)
				lienzo.draw_rect(Rect2(c - Vector2(28, 28), Vector2(56, 56)), Color(0.16, 0.15, 0.14))
				if mirando or i < p["i"]:
					_flecha(c, 17, p["flechas"][i], Estilo.COLOR_CREMA if mirando else VERDE)
				else:
					_texto_en("?", c, Estilo.COLOR_TEXTO_APAGADO)
			if mirando:
				_barra(Rect2(140, 226, ALTO.x - 280, 12), 1.0 - _t / p["mira"], Estilo.COLOR_ACENTO)
			pie = "Memorise it!" if mirando else "Repeat it with W A S D"
		"ritmo":
			var x0 := 110.0
			lienzo.draw_rect(Rect2(0, 120, ALTO.x, 80), Color(0.14, 0.13, 0.12))
			lienzo.draw_circle(Vector2(x0, 160), 34.0, Color(1, 1, 1, 0.12))
			lienzo.draw_arc(Vector2(x0, 160), 34.0, 0, TAU, 40, Estilo.COLOR_ACENTO, 3.0)
			for i in p["flechas"].size():
				var x: float = x0 + (i * p["paso"] - _t) * 210.0
				if x > 12.0 and x < ALTO.x - 12.0 and p["notas"][i] != 1:
					_flecha(Vector2(x, 160), 18, p["flechas"][i], Estilo.COLOR_CREMA if p["notas"][i] == 0 else Estilo.COLOR_ROJO)
			_texto("%d / %d" % [p["notas"].count(1), p["flechas"].size()], 240, 21)
			pie = "W A S D when the arrow is in the circle"
		"equilibrio":
			var c := Vector2(cx, 230)
			var medio: float = p["zona"] * 1.15
			lienzo.draw_arc(c, 130, -PI / 2 - 1.15, -PI / 2 + 1.15, 40, Estilo.COLOR_ROJO, 16.0)
			lienzo.draw_arc(c, 130, -PI / 2 - medio, -PI / 2 + medio, 24, VERDE, 16.0)
			lienzo.draw_line(c, c + Vector2.from_angle(-PI / 2 + p["v"] * 1.15) * 122.0, Estilo.COLOR_CREMA, 5.0)
			lienzo.draw_circle(c, 11, Estilo.COLOR_CREMA)
			_barra(Rect2(140, 254, ALTO.x - 280, 14), p["k"] / p["seg"], VERDE)
			pie = "A / D: push it back to the green"
		"llaves":
			for i in 2:
				var c := Vector2(cx + (i * 2 - 1) * 110.0, 155)
				var va: bool = pulsado.has(["izq", "der"][i])
				lienzo.draw_circle(c, 48, Color(0.2, 0.19, 0.17))
				lienzo.draw_arc(c, 48, 0, TAU, 40, VERDE if va else Estilo.COLOR_BORDE, 4.0)
				var d := Vector2.from_angle(-PI / 2 + PI / 2 * p["k"] / p["seg"])
				lienzo.draw_line(c - d * 34.0, c + d * 34.0, Estilo.COLOR_ROJO, 12.0)
			_barra(Rect2(140, 236, ALTO.x - 280, 14), p["k"] / p["seg"], VERDE)
			pie = "Hold A and D at the same time"
	_texto(pie, ALTO.y - 22, 18, Estilo.COLOR_TEXTO)


func _texto_en(t: String, c: Vector2, color: Color) -> void:
	lienzo.draw_string(Estilo.FUENTE_TITULO, c + Vector2(-28, 10), t, HORIZONTAL_ALIGNMENT_CENTER, 56, 28, color)

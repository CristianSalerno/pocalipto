extends Control
## CREAR PERSONAJE: sale al pulsar "New game", antes de empezar la partida.
## A la izquierda, tu personaje en 3D dando vueltas despacio; a la derecha, las filas para
## elegir: nombre, cuerpo, complexión, altura, piel, peinado, color de pelo, barba, gafas,
## camiseta, estampado, pantalón y zapatillas. Las opciones y colores están en datos/personaje.gd.
##
## Teclas: W/S o flechas arriba/abajo = fila · A/D o flechas izquierda/derecha = cambiar
##         R = al azar · Intro = empezar · Esc = volver al menú
## Ratón: clic en ◀ ▶ o en un color; arrastrar el muñeco para girarlo.
## Mando: cruceta o stick para moverse, ✕ empezar, □ al azar, ○ volver.
## Usa la fuente de los menús (Russo One).

signal elegido(eleccion: Dictionary)  # ha pulsado "Start" (lo recoge el menú principal)
signal cancelado

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const Datos = preload("res://datos/personaje.gd")
const Guido = preload("res://scripts/3d/guido_caricatura.gd")

var eleccion := {}  # clave -> valor (colores como "#rrggbb")
var fila_activa := 1
var filas_ui := []  # [Control fila, Label valor o null, Array muestras o null]
var campo_nombre: LineEdit
var vista: SubViewport
var raiz_muneco: Node3D
var giro := 0.0
var _arrastrando := false
var boton_empezar: Button
var _stick := Vector2i.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	eleccion = Datos.INICIAL.duplicate()
	if not Ajustes.personaje.is_empty() and not Personajes.es_receta(Ajustes.personaje):
		eleccion.merge(Ajustes.personaje, true)  # lo último que elegiste
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.03, 0.035, 1.0)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var fila := HBoxContainer.new()
	fila.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fila.offset_left = 40
	fila.offset_right = -40
	fila.offset_top = 28
	fila.offset_bottom = -24
	fila.add_theme_constant_override("separation", 30)
	add_child(fila)

	# --- Izquierda: el muñeco en 3D
	var izquierda := VBoxContainer.new()
	izquierda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(izquierda)
	var titulo := Estilo.etiqueta("CREATE YOUR SURVIVOR", 34)
	izquierda.add_child(titulo)
	var marco := PanelContainer.new()
	var estilo_marco := StyleBoxFlat.new()
	estilo_marco.bg_color = Color(0.09, 0.09, 0.1)
	estilo_marco.set_corner_radius_all(18)
	marco.add_theme_stylebox_override("panel", estilo_marco)
	marco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	izquierda.add_child(marco)
	var contenedor := SubViewportContainer.new()
	contenedor.stretch = true
	contenedor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenedor.gui_input.connect(_al_tocar_muneco)
	marco.add_child(contenedor)
	vista = SubViewport.new()
	vista.own_world_3d = true
	vista.transparent_bg = true
	vista.msaa_3d = Viewport.MSAA_4X
	contenedor.add_child(vista)
	_montar_escena()
	var pista := Estilo.etiqueta("Drag to rotate", 15, Estilo.COLOR_TEXTO_APAGADO)
	pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	izquierda.add_child(pista)

	# --- Derecha: las filas
	var derecha := VBoxContainer.new()
	derecha.custom_minimum_size.x = 560
	derecha.add_theme_constant_override("separation", 5)
	fila.add_child(derecha)
	for i in Datos.FILAS.size():
		derecha.add_child(_crear_fila(i))
	var hueco := Control.new()
	hueco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	derecha.add_child(hueco)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 12)
	derecha.add_child(botones)
	var volver := Estilo.boton("Back", 130)
	volver.pressed.connect(func(): cancelado.emit())
	botones.add_child(volver)
	var azar := Estilo.boton("Randomize", 180)
	azar.pressed.connect(_al_azar)
	botones.add_child(azar)
	boton_empezar = Estilo.boton("Start  ▶", 220)
	boton_empezar.pressed.connect(_empezar)
	botones.add_child(boton_empezar)
	for b in [volver, azar, boton_empezar]:
		b.focus_mode = Control.FOCUS_NONE  # las teclas las lleva esta pantalla (ver _input)
	var ayuda := Estilo.etiqueta("W/S: choose  ·  A/D: change  ·  R: randomize  ·  Enter: start  ·  Esc: back", 14, Estilo.COLOR_TEXTO_APAGADO)
	derecha.add_child(ayuda)
	_actualizar()


# ---------------------------------------------------------------- el muñeco

func _montar_escena() -> void:
	var cam := Camera3D.new()
	cam.fov = 28.0
	vista.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.35, 5.6), Vector3(0, 1.05, 0))
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.7, 0.6, 0)
	sol.light_energy = 1.0
	sol.shadow_enabled = true
	vista.add_child(sol)
	var relleno := DirectionalLight3D.new()
	relleno.rotation = Vector3(-0.3, -2.4, 0)
	relleno.light_energy = 0.45
	relleno.light_color = Color(0.75, 0.82, 1.0)
	vista.add_child(relleno)
	var entorno := WorldEnvironment.new()
	entorno.environment = Environment.new()
	entorno.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.environment.ambient_light_color = Color(0.7, 0.68, 0.66)
	entorno.environment.ambient_light_energy = 0.45
	vista.add_child(entorno)
	# Un círculo de suelo debajo
	var suelo := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 1.1
	disco.bottom_radius = 1.1
	disco.height = 0.04
	suelo.mesh = disco
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.19, 0.17)
	suelo.material_override = mat
	suelo.position.y = -0.02
	vista.add_child(suelo)


func _rehacer_muneco() -> void:
	if raiz_muneco:
		raiz_muneco.queue_free()
	raiz_muneco = Node3D.new()
	vista.add_child(raiz_muneco)
	Guido.new().construir(raiz_muneco, 1, Datos.aspecto(eleccion))
	raiz_muneco.rotation.y = PI + giro  # de frente (el muñeco mira a -Z)


func _process(delta: float) -> void:
	if not _arrastrando:
		giro += delta * 0.35
	if raiz_muneco:
		raiz_muneco.rotation.y = PI + giro


func _al_tocar_muneco(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		_arrastrando = evento.pressed
	elif evento is InputEventMouseMotion and _arrastrando:
		giro += evento.relative.x * 0.01


# ---------------------------------------------------------------- las filas

func _crear_fila(i: int) -> Control:
	var datos: Array = Datos.FILAS[i]
	var clave: String = datos[0]
	var panel := PanelContainer.new()
	panel.mouse_entered.connect(func(): _marcar(i))
	var caja := HBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	panel.add_child(caja)
	var nombre := Estilo.etiqueta(datos[1], 19)
	nombre.custom_minimum_size.x = 150
	nombre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caja.add_child(nombre)
	var valor: Label = null
	var muestras: Array = []
	match datos[2]:
		"nombre":
			campo_nombre = LineEdit.new()
			campo_nombre.text = String(eleccion.get("nombre", "Guzman Barbato"))
			campo_nombre.max_length = 26
			campo_nombre.custom_minimum_size = Vector2(300, 34)
			campo_nombre.add_theme_font_override("font", Estilo.FUENTE_TEXTO)
			campo_nombre.add_theme_font_size_override("font_size", 20)
			campo_nombre.text_changed.connect(func(t): eleccion["nombre"] = t)
			campo_nombre.focus_entered.connect(func(): _marcar(i))
			caja.add_child(campo_nombre)
		"opciones":
			var menos := _flecha("◀", func(): _cambiar(i, -1))
			caja.add_child(menos)
			valor = Estilo.etiqueta("", 20)
			valor.custom_minimum_size.x = 200
			valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			valor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			caja.add_child(valor)
			caja.add_child(_flecha("▶", func(): _cambiar(i, 1)))
		"colores":
			for c in Datos.COLORES[clave]:
				var m := Button.new()
				m.custom_minimum_size = Vector2(32, 32)
				m.focus_mode = Control.FOCUS_NONE
				var codigo: String = c
				m.pressed.connect(func(): _marcar(i); eleccion[clave] = codigo; _actualizar())
				caja.add_child(m)
				muestras.append([m, codigo])
	filas_ui.append([panel, valor, muestras])
	return panel


func _flecha(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(40, 34)
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(accion)
	return b


func _muestra(color: Color, elegida: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(16)
	s.set_border_width_all(3 if elegida else 1)
	s.border_color = Color.WHITE if elegida else Color(0, 0, 0, 0.6)
	return s


## Cambia la opción de la fila i (hacia delante o hacia atrás).
func _cambiar(i: int, paso: int) -> void:
	_marcar(i)
	var datos: Array = Datos.FILAS[i]
	var clave: String = datos[0]
	match datos[2]:
		"opciones":
			var lista: Array = Datos.OPCIONES[clave]
			var actual := 0
			for k in lista.size():
				if lista[k][0] == eleccion.get(clave):
					actual = k
			eleccion[clave] = lista[posmod(actual + paso, lista.size())][0]
		"colores":
			var lista: Array = Datos.COLORES[clave]
			var actual: int = maxi(0, lista.find(eleccion.get(clave)))
			eleccion[clave] = lista[posmod(actual + paso, lista.size())]
	_actualizar()


func _al_azar() -> void:
	for datos in Datos.FILAS:
		var clave: String = datos[0]
		if clave in Datos.OPCIONES:
			var lista: Array = Datos.OPCIONES[clave]
			eleccion[clave] = lista[randi() % lista.size()][0]
		elif clave in Datos.COLORES:
			var lista: Array = Datos.COLORES[clave]
			eleccion[clave] = lista[randi() % lista.size()]
	# Peinados de chica más probables con cuerpo de mujer (y al revés), para que salgan más variados
	if eleccion["sexo"] == "mujer" and randf() < 0.6:
		eleccion["peinado"] = ["melena", "coleta", "moño"][randi() % 3]
	_actualizar()


## Pone los textos y marca la fila elegida; rehace el muñeco.
func _actualizar() -> void:
	for i in filas_ui.size():
		var datos: Array = Datos.FILAS[i]
		var clave: String = datos[0]
		var ui: Array = filas_ui[i]
		var estilo := StyleBoxFlat.new()
		estilo.set_corner_radius_all(8)
		estilo.content_margin_left = 12
		estilo.content_margin_right = 12
		estilo.content_margin_top = 3
		estilo.content_margin_bottom = 3
		estilo.bg_color = Color(0.32, 0.12, 0.06, 0.9) if i == fila_activa else Color(1, 1, 1, 0.04)
		if i == fila_activa:
			estilo.border_color = Estilo.COLOR_ACENTO
			estilo.border_width_left = 5
		ui[0].add_theme_stylebox_override("panel", estilo)
		var apagada: bool = clave == "barba" and eleccion.get("sexo") == "mujer"
		ui[0].modulate.a = 0.4 if apagada else 1.0
		if ui[1]:
			var texto := "?"
			for o in Datos.OPCIONES[clave]:
				if o[0] == eleccion.get(clave):
					texto = o[1]
			ui[1].text = texto
		for m in ui[2]:
			var elegida: bool = m[1] == eleccion.get(clave)
			for estado in ["normal", "hover", "pressed"]:
				m[0].add_theme_stylebox_override(estado, _muestra(Color(m[1]), elegida))
	_rehacer_muneco()


func _marcar(i: int) -> void:
	fila_activa = clampi(i, 0, Datos.FILAS.size() - 1)
	if fila_activa != 0 and campo_nombre and campo_nombre.has_focus():
		campo_nombre.release_focus()
	_actualizar()


func _empezar() -> void:
	if String(eleccion.get("nombre", "")).strip_edges() == "":
		eleccion["nombre"] = "Survivor"
	elegido.emit(eleccion.duplicate())


# ---------------------------------------------------------------- teclado y mando

func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	# Escribiendo el nombre: solo Intro, Esc y las flechas salen del campo
	if campo_nombre and campo_nombre.has_focus():
		if evento is InputEventKey and evento.pressed and evento.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_DOWN, KEY_TAB]:
			campo_nombre.release_focus()
			_marcar(1)
			get_viewport().set_input_as_handled()
		return
	var usada := true
	if evento is InputEventKey and evento.pressed:
		match evento.physical_keycode:
			KEY_W, KEY_UP: _marcar(fila_activa - 1)
			KEY_S, KEY_DOWN: _marcar(fila_activa + 1)
			KEY_A, KEY_LEFT: _cambiar(fila_activa, -1)
			KEY_D, KEY_RIGHT: _cambiar(fila_activa, 1)
			KEY_R: _al_azar()
			KEY_ENTER, KEY_KP_ENTER:
				if fila_activa == 0 and campo_nombre:
					campo_nombre.grab_focus()
				else:
					_empezar()
			KEY_ESCAPE: cancelado.emit()
			_: usada = false
	elif evento is InputEventJoypadButton and evento.pressed:
		match evento.button_index:
			JOY_BUTTON_DPAD_UP: _marcar(fila_activa - 1)
			JOY_BUTTON_DPAD_DOWN: _marcar(fila_activa + 1)
			JOY_BUTTON_DPAD_LEFT: _cambiar(fila_activa, -1)
			JOY_BUTTON_DPAD_RIGHT: _cambiar(fila_activa, 1)
			JOY_BUTTON_A: _empezar()
			JOY_BUTTON_X: _al_azar()
			JOY_BUTTON_B: cancelado.emit()
			_: usada = false
	elif evento is InputEventJoypadMotion and evento.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var v := 0 if absf(evento.axis_value) < 0.6 else int(signf(evento.axis_value))
		var antes: int = _stick.x if evento.axis == JOY_AXIS_LEFT_X else _stick.y
		if v != 0 and v != antes:
			if evento.axis == JOY_AXIS_LEFT_X:
				_cambiar(fila_activa, v)
			else:
				_marcar(fila_activa + v)
		if evento.axis == JOY_AXIS_LEFT_X:
			_stick.x = v
		else:
			_stick.y = v
	else:
		usada = false
	if usada:
		get_viewport().set_input_as_handled()

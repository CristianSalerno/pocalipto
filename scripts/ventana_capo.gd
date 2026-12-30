extends CanvasLayer
## EL CAPÓ (VH-05). Se abre con E delante del vehículo y tapa TODA la pantalla: miras el motor de
## cerca, en 3D, y trabajas con las manos. Cada repuesto se saca (va a tu mochila) o se pone:
## batería, pieza de motor, radiador y rueda; con el kit de mecánica se arregla la chapa.
## El tiempo NO se para: si te muerden mientras trabajas, la pantalla se pone roja.
##
## Ratón: pasa por encima de una pieza y MANTÉN el clic. Teclas: A/D elige · mantén E · Esc cierra.
## Los modelos del motor son assets/energia/vano_*.glb: cada uno trae "hueco_<pieza>" y la pieza
## colgada ahí sin mover nada queda en su lugar.

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const DatosObjetos = preload("res://datos/objetos.gd")
const DatosVehiculos = preload("res://datos/vehiculos.gd")
const FUENTE = preload("res://assets/fuentes/PTSans-Bold.ttf")
const FUENTE_FINA = preload("res://assets/fuentes/PTSans-Bold.ttf")
const DISTANCIA_MAXIMA := 3.0
const MODELOS := {"bateria": "bateria_auto", "motor": "pieza_motor", "radiador": "radiador", "rueda": "rueda_auxilio"}
const ORDEN := ["rueda", "motor", "radiador", "bateria"]  # de izquierda a derecha en pantalla
const CHAPA := "chapa"
const VERDE := Color(0.5, 0.82, 0.42)
const ROJO := Color(0.95, 0.3, 0.2)
const FONDO := Color(0.03, 0.033, 0.038)
const PISO := -0.69  # donde apoyan las ruedas del banco (igual que en vano.py)
const AMARILLO := Color(0.98, 0.76, 0.3)

var mundo: Node
var vehiculo: Node3D
var cerrando := false
var lista: Array[String] = []  # las piezas que tiene este vehículo, y al final la chapa
var elegida := 0
var _vista: SubViewport
var _escena: Node3D
var _camara: Camera3D
var _huecos := {}  # pieza → Node3D
var _puestas := {}  # pieza → modelo 3D que se ve en su hueco
var _estaba := {}  # pieza → si estaba puesta la última vez que se dibujó
var _fantasma: StandardMaterial3D
var _tarjetas := {}
var _dibujo: Control
var _nota: Label
var _luz: SpotLight3D
var _progreso := 0.0
var _trabajando := ""
var _soltar := false  # hay que soltar el botón antes de empezar otra
var _clic := 0.0
var _tiempo := 0.0
var _mira := Vector3.ZERO
var _ojo := Vector3(0, 1.5, -1.0)
var _salud_antes := 0.0
var _rojo := 0.0
var _audio: AudioStreamPlayer
var _entrada := 0.0


func _ready() -> void:
	layer = 10
	add_to_group("dialogo_abierto")


func abrir(el_mundo: Node, el_vehiculo: Node3D) -> void:
	mundo = el_mundo
	vehiculo = el_vehiculo
	mundo.jugador.puede_moverse = false
	_salud_antes = mundo.supervivencia.salud
	vehiculo.mover_pieza("capo", 1.0, 0.5)
	for p in ORDEN:
		if vehiculo.partes.has(p):
			lista.append(p)
	lista.append(CHAPA)
	_audio = AudioStreamPlayer.new()
	_audio.volume_db = -10.0
	add_child(_audio)
	_sonar("puerta_abre")
	_montar_escena()
	_montar_carteles()
	for i in lista.size():  # empieza por lo que falta
		if vehiculo.le_falta(lista[i]):
			elegida = i
			break


# --- La escena 3D ----------------------------------------------------------------

func _montar_escena() -> void:
	var caja := SubViewportContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.stretch = true
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caja)
	_vista = SubViewport.new()
	_vista.own_world_3d = true
	_vista.msaa_3d = Viewport.MSAA_4X
	_vista.handle_input_locally = false
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	caja.add_child(_vista)
	_escena = Node3D.new()
	_vista.add_child(_escena)
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR  # solo el motor sobre un fondo oscuro: vale para cualquier vehículo
	e.background_color = FONDO
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.62, 0.75)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	e.ssao_radius = 0.15
	e.ssao_intensity = 2.5
	amb.environment = e
	_escena.add_child(amb)
	_luz = _foco(Vector3(0.45, 1.5, -0.55), Vector3(0, -0.3, -0.05), 7.0, Color(1.0, 0.9, 0.74), true)
	_foco(Vector3(-1.7, 1.0, 0.5), Vector3(0, -0.2, 0), 3.5, Color(0.55, 0.72, 1.0), false)
	_foco(Vector3(2.4, 0.7, -1.0), Vector3(1.0, -0.4, -0.1), 4.0, Color(1.0, 0.82, 0.62), false)
	var cual := "vano_nafta"
	if vehiculo.tipo_energia() == "electrica":
		cual = "vano_electrico"
	if not vehiculo.partes.has("radiador") and vehiculo.datos.masa < 800.0:
		cual = "vano_chico"
	if vehiculo.datos.vuela:
		cual = "vano_helicoptero"
	var vano: Node3D = load("res://assets/energia/%s.glb" % cual).instantiate()
	_escena.add_child(vano)
	_poner_piso()
	_fantasma = StandardMaterial3D.new()
	_fantasma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fantasma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fantasma.albedo_color = Color(ROJO, 0.25)
	for p in lista:
		if p == CHAPA:
			continue
		_huecos[p] = vano.find_child("hueco_" + p, true, false)
		_estaba[p] = not vehiculo.le_falta(p)
		_dibujar_pieza(p)
	_camara = Camera3D.new()
	_camara.fov = 42.0
	_camara.near = 0.02
	_escena.add_child(_camara)
	_camara.look_at_from_position(_ojo, _mira)
	_camara.current = true


func _poner_piso() -> void:
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(6, 6)
	piso.mesh = plano
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/piso_taller.gdshader")
	piso.material_override = m
	piso.position = Vector3(0.15, PISO, 0)
	_escena.add_child(piso)


func _foco(desde: Vector3, hacia: Vector3, fuerza: float, color: Color, sombra: bool) -> SpotLight3D:
	var l := SpotLight3D.new()
	_escena.add_child(l)
	l.look_at_from_position(desde, hacia, Vector3.FORWARD)
	l.spot_range = 5.0
	l.spot_angle = 48.0
	l.light_energy = fuerza
	l.light_color = color
	l.shadow_enabled = sombra
	return l


## Pone en el hueco la pieza de verdad, o su silueta roja si falta.
func _dibujar_pieza(p: String) -> void:
	if _puestas.has(p) and is_instance_valid(_puestas[p]):
		_puestas[p].queue_free()
	var m: Node3D = load("res://assets/energia/%s.glb" % MODELOS[p]).instantiate()
	_huecos[p].add_child(m)
	_puestas[p] = m
	if not _estaba[p]:
		for malla in m.find_children("*", "MeshInstance3D", true, false):
			malla.material_override = _fantasma
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## La pieza vieja sale volando hacia ti, o la nueva baja y se encaja.
func _animar_cambio(p: String) -> void:
	var puesta := not bool(vehiculo.le_falta(p))
	var hueco: Node3D = _huecos[p]
	var arriba: Vector3 = hueco.global_transform.affine_inverse() * (hueco.global_position + Vector3(0, 0.55, -0.35))
	if puesta:
		_estaba[p] = true
		_dibujar_pieza(p)
		var m: Node3D = _puestas[p]
		m.position = arriba
		m.rotation = Vector3(0.6, 0.9, 0.2)
		var tw := create_tween().set_parallel()
		tw.tween_property(m, "position", Vector3.ZERO, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(m, "rotation", Vector3.ZERO, 0.36).set_ease(Tween.EASE_OUT)
		tw.chain().tween_callback(func() -> void:
			_sonar("golpe_metal_1")
			_sacudir())
	else:
		var m: Node3D = _puestas[p]
		_puestas.erase(p)
		_estaba[p] = false
		_dibujar_pieza(p)
		var tw := create_tween().set_parallel()
		tw.tween_property(m, "position", arriba, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "rotation", Vector3(0.5, 1.4, 0.3), 0.5)
		tw.tween_property(m, "scale", Vector3.ONE * 0.05, 0.22).set_delay(0.45)
		tw.chain().tween_callback(m.queue_free)
		_sonar("roce_metal")


var _temblor := 0.0
func _sacudir() -> void:
	_temblor = 1.0


# --- Los carteles -----------------------------------------------------------------

func _montar_carteles() -> void:
	_dibujo = Control.new()
	_dibujo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dibujo.draw.connect(_pintar)
	add_child(_dibujo)
	for p in lista:
		var t := {}
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(230, 0)
		panel.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(panel)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 12)
		fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(fila)
		var icono := TextureRect.new()
		icono.custom_minimum_size = Vector2(46, 46)
		icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ruta: String = DatosObjetos.OBJETOS[_pide(p)].get("icono", "")
		if ruta != "" and ResourceLoader.exists(ruta):
			icono.texture = load(ruta)
		fila.add_child(icono)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_child(col)
		t.panel = panel
		t.nombre = _texto(col, 20, Estilo.COLOR_TEXTO)
		t.estado = _texto(col, 15, VERDE)
		t.accion = _texto(col, 14, AMARILLO)
		_tarjetas[p] = t
		panel.mouse_entered.connect(func() -> void: _elegir(lista.find(p)))
	_nota = Label.new()
	_nota.add_theme_font_override("font", FUENTE_FINA)
	_nota.add_theme_font_size_override("font_size", 20)
	_nota.add_theme_color_override("font_color", AMARILLO)
	_nota.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_nota.add_theme_constant_override("outline_size", 8)
	_nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_nota)


func _texto(padre: Node, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", FUENTE if tam > 16 else FUENTE_FINA)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(l)
	return l


func _pide(p: String) -> String:
	return DatosVehiculos.chapa_de(vehiculo.modelo).pide if p == CHAPA else DatosVehiculos.PARTES[p].pide


func _tengo(p: String) -> int:
	return mundo.mochila.cantidad(DatosObjetos.OBJETOS[_pide(p)].nombre)


## Qué se puede hacer ahora con esa pieza: "sacar", "poner", "arreglar" o "" (nada).
func _que_hacer(p: String) -> String:
	if vehiculo.explotado or not _huecos.has(p) and p != CHAPA:
		return ""
	if p == CHAPA:
		return "arreglar" if vehiculo.necesita_chapa() and _tengo(p) > 0 else ""
	if vehiculo.le_falta(p):
		return "poner" if _tengo(p) > 0 else ""
	return "sacar" if mundo.mochila.cuanto_cabe(_pide(p)) > 0 else ""


func _segundos(p: String) -> float:
	var s: float = DatosVehiculos.chapa_de(vehiculo.modelo).segundos if p == CHAPA else DatosVehiculos.PARTES[p].segundos * vehiculo.datos.arreglo
	return s * (0.6 if _que_hacer(p) == "sacar" else 1.0)


func _refrescar_carteles(tam: Vector2) -> void:
	var ancho := 230.0
	var hueco := minf(18.0, (tam.x - 60.0 - ancho * lista.size()) / maxf(lista.size() - 1, 1))
	var x := (tam.x - ancho * lista.size() - hueco * (lista.size() - 1)) * 0.5
	for i in lista.size():
		var p := lista[i]
		var t: Dictionary = _tarjetas[p]
		var tengo := _tengo(p)
		var objeto: String = DatosObjetos.OBJETOS[_pide(p)].nombre
		var hago := _que_hacer(p)
		var mal := false
		if p == CHAPA:
			var pct := roundi(100.0 * vehiculo.salud / maxf(vehiculo.vida_max, 1.0))
			mal = vehiculo.necesita_chapa()
			t.nombre.text = "Bodywork"
			t.estado.text = "%d%%" % pct if not vehiculo.explotado else "Beyond repair"
			t.accion.text = "Hold to fix it" if hago != "" else ("Needs: %s" % objeto if mal else "Good as new")
		else:
			mal = vehiculo.le_falta(p)
			t.nombre.text = DatosVehiculos.PARTES[p].nombre
			t.estado.text = "MISSING" if mal else "In place"
			match hago:
				"poner": t.accion.text = "Hold to install  (you have %d)" % tengo
				"sacar": t.accion.text = "Hold to take it out"
				_: t.accion.text = "Find a spare one" if mal else "Backpack full: no room"
		t.estado.add_theme_color_override("font_color", ROJO if mal else VERDE)
		var no_cabe: bool = p != CHAPA and hago == "" and not mal and not vehiculo.explotado
		t.accion.add_theme_color_override("font_color", AMARILLO if hago != "" else (ROJO if no_cabe else Estilo.COLOR_TEXTO_APAGADO))
		var sel := i == elegida
		if t.get("sel") != [sel, mal]:
			t["sel"] = [sel, mal]
			var borde := (ROJO if mal else VERDE) if sel else Color(1, 1, 1, 0.14)
			t.panel.add_theme_stylebox_override("panel", Estilo.caja(Color(0.05, 0.055, 0.06, 0.94 if sel else 0.72), borde, 2 if sel else 1, 12, 9))
		var sube := 10.0 if sel else 0.0
		t.panel.position = Vector2(x + i * (ancho + hueco), tam.y - 138.0 - sube + (1.0 - _entrada) * 160.0)


func _elegir(i: int) -> void:
	if _trabajando != "" or i == elegida or i < 0:
		return
	elegida = i
	_nota.text = ""
	_sonar("luz_clic", 1.3)


# --- Dibujo encima del motor ---------------------------------------------------------

func _punto(p: String) -> Vector2:
	var tam := _dibujo.size
	if p == CHAPA or not _huecos.has(p):
		return Vector2(tam.x * 0.5, tam.y * 0.42)
	var hueco: Node3D = _huecos[p]
	return _camara.unproject_position(hueco.global_position + Vector3(0, 0.1, 0)) * tam / Vector2(_vista.size)


func _pintar() -> void:
	var tam := _dibujo.size
	# Bandas y título
	_dibujo.draw_rect(Rect2(0, 0, tam.x, 74.0 * _entrada), Color(0.02, 0.022, 0.026, 0.86))
	_dibujo.draw_rect(Rect2(0, 72.0 * _entrada, tam.x, 2), Color(AMARILLO, 0.6))
	_dibujo.draw_rect(Rect2(0, tam.y - 168.0 * _entrada, tam.x, 168.0), Color(0.02, 0.022, 0.026, 0.62))
	var c := Color(Estilo.COLOR_TEXTO, _entrada)
	_dibujo.draw_string(FUENTE, Vector2(30, 47), String(vehiculo.datos.nombre).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, c)
	_dibujo.draw_string_outline(FUENTE_FINA, Vector2(30, tam.y - 178), "A / D or mouse: pick    ·    Hold E or left click: work    ·    Esc: close the hood", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 6, Color(0, 0, 0, 0.7 * _entrada))
	_dibujo.draw_string(FUENTE_FINA, Vector2(30, tam.y - 178), "A / D or mouse: pick    ·    Hold E or left click: work    ·    Esc: close the hood", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.85 * _entrada))
	# Combustible o carga, y el veredicto
	var falla: String = vehiculo.porque_no_arranca()
	var texto := falla if falla != "" else "Ready to go"
	var w := FUENTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	_dibujo.draw_string(FUENTE, Vector2(tam.x - 30 - w, 32), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(ROJO if falla != "" else VERDE, _entrada))
	if vehiculo.energia_max > 0.0:
		var f := clampf(vehiculo.energia / vehiculo.energia_max, 0.0, 1.0)
		var r := Rect2(tam.x - 210, 46, 180, 10)
		_dibujo.draw_rect(r, Color(1, 1, 1, 0.12))
		_dibujo.draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), ROJO if f < 0.12 else AMARILLO)
		_dibujo.draw_string(FUENTE_FINA, Vector2(tam.x - 330, 57), "CHARGE" if vehiculo.tipo_energia() == "electrica" else "FUEL", HORIZONTAL_ALIGNMENT_RIGHT, 108, 15, Color(1, 1, 1, 0.7))
	# Los puntos sobre cada pieza
	for i in lista.size():
		var p := lista[i]
		if p == CHAPA and i != elegida:
			continue
		var pos := _punto(p)
		var mal: bool = vehiculo.necesita_chapa() if p == CHAPA else vehiculo.le_falta(p)
		var color := ROJO if mal else VERDE
		if i != elegida:
			_dibujo.draw_circle(pos, 5.0, Color(color, 0.9))
			_dibujo.draw_arc(pos, 11.0 + sin(_tiempo * 4.0) * (2.0 if mal else 0.0), 0, TAU, 32, Color(color, 0.6), 2.0, true)
			continue
		var radio := 46.0
		_dibujo.draw_arc(pos, radio, 0, TAU, 64, Color(1, 1, 1, 0.22), 7.0, true)
		if _progreso > 0.0:
			_dibujo.draw_arc(pos, radio, -PI * 0.5, -PI * 0.5 + TAU * _progreso, 64, AMARILLO, 7.0, true)
			_dibujo.draw_string(FUENTE, pos + Vector2(-60, 8), "%d%%" % int(_progreso * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 120, 22, Color.WHITE)
		else:
			for k in 4:  # cuatro esquinas que giran despacio
				var a := _tiempo * 0.8 + k * PI * 0.5
				_dibujo.draw_arc(pos, radio, a, a + 0.6, 12, color, 7.0, true)
		if p != CHAPA:  # la línea hasta su cartel
			var t: Control = _tarjetas[p].panel
			var hasta := t.position + Vector2(t.size.x * 0.5, 0)
			var dir := (hasta - pos).normalized()
			_dibujo.draw_line(pos + dir * (radio + 5.0), hasta, Color(color, 0.65), 2.0, true)
	if _rojo > 0.01:
		for k in 14:  # te están mordiendo
			_dibujo.draw_rect(Rect2(Vector2.ONE * k * 9.0, tam - Vector2.ONE * k * 18.0), Color(0.8, 0.02, 0.0, _rojo * (1.0 - k / 14.0) * 0.6), false, 9.0)


# --- Trabajar -------------------------------------------------------------------------

func _process(delta: float) -> void:
	if cerrando:
		return
	if not is_instance_valid(vehiculo) or vehiculo.is_queued_for_deletion() or vehiculo.explotado or mundo.supervivencia.esta_muerto \
			or vehiculo.distancia_a(mundo.jugador.global_position) > DISTANCIA_MAXIMA:
		cerrar()
		return
	_tiempo += delta
	_entrada = move_toward(_entrada, 1.0, delta * 3.5)
	for p in _estaba:  # cambió (aquí o lo hizo un amigo)
		if _estaba[p] == bool(vehiculo.le_falta(p)):
			_animar_cambio(p)
	_trabajar(delta)
	_mover_camara(delta)
	_fantasma.albedo_color.a = 0.2 + 0.12 * sin(_tiempo * 4.0)
	var salud: float = mundo.supervivencia.salud
	if salud < _salud_antes - 0.5:
		_rojo = 1.0
	_salud_antes = salud
	_rojo = move_toward(_rojo, 0.0, delta * 0.8)
	_refrescar_carteles(_dibujo.size)
	_nota.size = Vector2(_dibujo.size.x, 30)
	_nota.position = Vector2(0, 88)
	_dibujo.queue_redraw()


func _trabajar(delta: float) -> void:
	var p := lista[elegida]
	var pulsado := Input.is_physical_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
			or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	if _tiempo < 0.35:  # la E con la que abriste no cuenta
		_soltar = true
	if not pulsado:
		_soltar = false
	var hago := _que_hacer(p)
	if not pulsado or _soltar or hago == "":
		if pulsado and not _soltar:
			_soltar = true
			_negar(p)
		_trabajando = ""
		_progreso = move_toward(_progreso, 0.0, delta * 2.5)
		_aflojar(p, 0.0)
		return
	_trabajando = p
	_progreso += delta / _segundos(p)
	_clic -= delta
	if _clic <= 0.0:  # la llave: clic, clic, clic, cada vez más rápido
		_clic = lerpf(0.42, 0.2, _progreso)
		_sonar("golpe_metal_%d" % randi_range(1, 3) if p == CHAPA else "cadena", randf_range(0.9, 1.25))
		_temblor = maxf(_temblor, 0.25)
	_aflojar(p, _progreso)
	if _progreso >= 1.0:
		_progreso = 0.0
		_trabajando = ""
		_soltar = true
		_terminar(p, hago)


## Mientras la aflojas, la pieza baila en su hueco.
func _aflojar(p: String, cuanto: float) -> void:
	if p == CHAPA or not _estaba.get(p, false):
		return
	var m: Node3D = _puestas[p]
	if cuanto > 0.0:
		m.position = Vector3(0, 0.03 * cuanto, 0)
		m.rotation = Vector3(sin(_tiempo * 19.0), 0, cos(_tiempo * 23.0)) * 0.035 * cuanto


func _terminar(p: String, hago: String) -> void:
	var objeto: String = DatosObjetos.OBJETOS[_pide(p)].nombre
	match hago:
		"sacar":
			if mundo.mochila.anadir(_pide(p), 1) > 0:
				vehiculo.sacar_parte(p)
				_nota.text = "+1 %s. Now it's yours: put it in any other vehicle." % objeto
		"poner":
			if mundo.mochila.quitar(objeto, 1) > 0:
				vehiculo.poner_parte(p)
				_nota.text = "%s installed." % DatosVehiculos.PARTES[p].nombre
		"arreglar":
			if mundo.mochila.quitar(objeto, 1) > 0:
				vehiculo.arreglar_chapa()
				_nota.text = "Hammered straight. Almost pretty."
				_sonar("golpe_metal_2")
				_sacudir()
	vehiculo.tomado = true


func _negar(p: String) -> void:
	_sonar("golpe_seco", 0.8)
	var objeto: String = DatosObjetos.OBJETOS[_pide(p)].nombre
	if vehiculo.explotado:
		_nota.text = "It's a burnt shell. Nothing left to save."
	elif p == CHAPA:
		_nota.text = "You need a %s." % objeto if vehiculo.necesita_chapa() else "Nothing to fix here."
	elif vehiculo.le_falta(p):
		_nota.text = "No %s in your backpack. %s." % [objeto.to_lower(), DatosVehiculos.PARTES[p].sin]
	else:
		_nota.text = "Your backpack is full: no room for the %s. Drop something first." % objeto.to_lower()


func _mover_camara(delta: float) -> void:
	var mira := Vector3(0.15, -0.50, -0.02)
	var ojo := Vector3(0.5, 0.85, -1.85)
	var p := lista[elegida]
	if p != CHAPA:
		var h: Vector3 = _huecos[p].global_position
		if p == "rueda":
			mira = h + Vector3(-0.05, 0.04, 0)
			ojo = h + Vector3(0.6, 0.75, -1.05)
		else:
			mira = mira.lerp(h, 0.6) - Vector3(0, 0.09, 0)
			ojo = mira + Vector3(h.x * 0.5 + 0.18, 1.1, -1.3)
	if vehiculo.datos.get("vuela", false):  # el motor en estrella es alto: se mira desde más lejos y más arriba
		mira += Vector3(0, 0.2, 0)
		ojo = mira + (ojo - mira) * 1.35
	if _trabajando != "":
		ojo = ojo.lerp(mira, 0.14)
	var raton := _dibujo.get_local_mouse_position() / Vector2(maxf(_dibujo.size.x, 1.0), maxf(_dibujo.size.y, 1.0)) - Vector2(0.5, 0.5)
	raton = raton.clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	# el motor se mira como un objeto: gira apenas solo, y el ratón lo hace girar más
	var vuelta := sin(_tiempo * 0.35) * 0.07 - raton.x * 0.9
	ojo = mira + (ojo - mira).rotated(Vector3.UP, vuelta) + Vector3(0, -raton.y * 0.45, 0)
	var k := 1.0 - exp(-delta * 5.0)
	_mira = _mira.lerp(mira, k)
	_ojo = _ojo.lerp(ojo, k)
	_temblor = move_toward(_temblor, 0.0, delta * 4.0)
	var golpe := Vector3(randf() - 0.5, randf() - 0.5, 0) * 0.02 * _temblor
	_camara.look_at_from_position(_ojo + golpe, _mira + golpe)


func _sonar(cual: String, tono := 1.0) -> void:
	_audio.stream = load("res://assets/audio/sfx/%s.wav" % cual)
	_audio.pitch_scale = tono
	_audio.play()


func cerrar() -> void:
	if cerrando:
		return
	cerrando = true
	if is_instance_valid(vehiculo):
		vehiculo.mover_pieza("capo", 0.0, 0.3)
	if mundo and not mundo.supervivencia.esta_muerto:
		mundo.jugador.puede_moverse = true
	queue_free()


func _input(evento: InputEvent) -> void:
	if cerrando:
		return
	if evento is InputEventMouseMotion:
		var mejor := -1
		var cerca := 70.0
		for i in lista.size():
			if lista[i] == CHAPA:
				continue
			var d := _punto(lista[i]).distance_to(_dibujo.get_local_mouse_position())
			if d < cerca:
				cerca = d
				mejor = i
		_elegir(mejor)
		return
	if not evento.is_pressed():
		return
	var usada := true
	if evento is InputEventJoypadButton:
		match evento.button_index:
			JOY_BUTTON_DPAD_LEFT: _elegir(wrapi(elegida - 1, 0, lista.size()))
			JOY_BUTTON_DPAD_RIGHT: _elegir(wrapi(elegida + 1, 0, lista.size()))
			JOY_BUTTON_B, JOY_BUTTON_START: cerrar()
	elif evento is InputEventKey:
		if evento.is_action_pressed("pausa"):
			cerrar()
		else:
			match evento.physical_keycode:
				KEY_A, KEY_LEFT: _elegir(wrapi(elegida - 1, 0, lista.size()))
				KEY_D, KEY_RIGHT: _elegir(wrapi(elegida + 1, 0, lista.size()))
				KEY_TAB, KEY_I: cerrar()
				KEY_E: pass
				_: usada = false
	else:
		usada = false
	if usada and is_inside_tree():
		get_viewport().set_input_as_handled()

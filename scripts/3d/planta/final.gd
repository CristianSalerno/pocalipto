extends Node3D
## EL FINAL (MS-10): cae la tapa, silencio, amanece sobre la planta y la pantalla de resultado.
## Lo crea scripts/modulos/planta.gd al cerrar la tapa. Mientras existe, la cámara es suya y nadie puede hacerte daño.
## Apunta la victoria en user://victorias.cfg (lista de resúmenes), que es de todas las partidas.

const Datos = preload("res://datos/planta.gd")
const CAE := 1.1       # segundo en que la tapa toca
const NEGRO := 5.2     # a negro
const AMANECE := 7.0   # se abre la vista del amanecer
const CARTEL := 17.5   # sale la pantalla de resultado
const FRASES := [
	[2.0, "...", 2.4],
	[8.2, "Silence. The first in %d days.", 3.4],
	[12.4, "The State congratulates itself on closing a lid that never existed.", 4.4],
]

static var ruta := "user://victorias_prueba.cfg" if preload("res://scripts/partida.gd").es_prueba() else "user://victorias.cfg"

var planta: Node3D
var mundo: Node3D
var t := 0.0
var fase := 0
var datos := {}
var _capa: CanvasLayer
var _negro: ColorRect
var _frase: Label
var _golpe: GPUParticles3D
var _velocidad := 0.0
var _barras := {}
var _dichas := 0
var _botones: Array = []


func _ready() -> void:
	var s: Node = mundo.supervivencia
	for b in ["salud", "hambre", "sed", "energia"]:
		_barras[b] = s.get(b)
	s.intocable = true
	_velocidad = mundo.reloj.minutos_por_segundo
	_soltar_todo()
	if mundo.primera_persona:
		mundo.cambiar_vista()
	if datos.is_empty():
		datos = planta.resumen()
	if mundo.jugador.global_position.distance_to(planta.sitio) > 120.0:
		mundo.mundo_grande.foco = planta.sitio  # que haya campo alrededor de la planta
	mundo.hud.visible = false
	_capa = CanvasLayer.new()
	_capa.layer = 60
	_capa.add_to_group("dialogo_abierto")
	add_child(_capa)
	for arriba in [true, false]:  # bandas de cine
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if arriba else Control.PRESET_BOTTOM_WIDE)
		b.offset_bottom = 74.0 if arriba else 0.0
		b.offset_top = 0.0 if arriba else -74.0
		_capa.add_child(b)
	_negro = ColorRect.new()
	_negro.color = Color(0.02, 0.02, 0.025, 0.0)
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa.add_child(_negro)
	_frase = _texto("", 25, Color("e6d9b8"), "ChakraPetch-SemiBold")
	_frase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_frase.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_frase.offset_top = -54
	_frase.offset_bottom = -18
	_capa.add_child(_frase)
	SonidoVivo.emitir("planta/tapa_cierra", planta.sitio + planta.Recinto.POZO + Vector3.UP, &"Suspenso", 6.0, 1.0, 200.0)
	_polvo()


## (online) A quien está en otra parte el final le llega conduciendo, con la mochila abierta...
func _soltar_todo() -> void:
	if mundo.coche_actual:
		mundo.bajar_del_coche(true)
	if mundo.bici_actual:
		mundo.bajar_de_bici()
	if mundo.ventana_inventario.abierta:
		mundo.ventana_inventario.alternar()
	if mundo.construccion.activo:
		mundo.construccion.salir()
	mundo.jugador.puede_moverse = false


func _polvo() -> void:
	_golpe = GPUParticles3D.new()
	_golpe.amount = 90
	_golpe.lifetime = 3.2
	_golpe.one_shot = true
	_golpe.explosiveness = 0.96
	_golpe.emitting = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = 6.4
	m.emission_ring_inner_radius = 5.4
	m.emission_ring_height = 0.4
	m.direction = Vector3.UP
	m.spread = 70.0
	m.radial_velocity_min = 2.0
	m.radial_velocity_max = 6.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 2.4
	m.damping_min = 1.5
	m.damping_max = 3.0
	m.gravity = Vector3(0, 0.25, 0)
	m.scale_min = 0.7
	m.scale_max = 1.8
	var g := Gradient.new()
	g.set_color(0, Color(0.62, 0.57, 0.5, 0.6))
	g.set_color(1, Color(0.5, 0.47, 0.43, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	_golpe.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 2.6)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = planta.Recinto._nube()
	q.material = mat
	_golpe.draw_pass_1 = q
	planta.recinto.add_child(_golpe)
	_golpe.position = planta.Recinto.POZO + Vector3(0, 0.9, 0)


func _texto(txt: String, tam: int, col: Color, fuente := "ChakraPetch-SemiBold") -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", load("res://assets/fuentes/%s.ttf" % fuente))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", col)
	return l


func _process(delta: float) -> void:
	t += delta
	_a_salvo()
	planta.recinto.poner_tapa(1.0)
	planta.recinto.brillo = clampf(1.0 - t / CAE, 0.0, 1.0)
	if fase == 0 and t >= CAE:
		fase = 1
		_golpe.emitting = true
		_vaciar()
	if t > NEGRO - 1.4 and t < AMANECE + 2.0:
		_negro.color.a = clampf((t - NEGRO + 1.4) / 1.4, 0.0, 1.0) if t < AMANECE else clampf(1.0 - (t - AMANECE) / 1.8, 0.0, 1.0)
	if fase == 1 and t >= NEGRO:
		fase = 2
		_a_las_cinco()
	if _dichas < FRASES.size() and t >= FRASES[_dichas][0]:
		var f: Array = FRASES[_dichas]
		_dichas += 1
		_frase.text = f[1] % datos["dias"] if "%d" in f[1] else f[1]
		if datos["dias"] == 1:
			_frase.text = _frase.text.replace("1 days", "a whole day")
		_frase.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_frase, "modulate:a", 1.0, 0.5)
		tw.tween_interval(f[2] - 1.0)
		tw.tween_property(_frase, "modulate:a", 0.0, 0.5)
	if fase == 2 and t >= CARTEL:
		fase = 3
		mundo.reloj.minutos_por_segundo = _velocidad
		_resultado()


func _a_salvo() -> void:
	var s: Node = mundo.supervivencia
	mundo.jugador.puede_moverse = false
	if s.esta_muerto:
		return  # (online) caído: ya se levanta solo
	for b in _barras:
		s.set(b, maxf(_barras[b], 20.0) if b == "salud" else _barras[b])


## Los infectados se apagan: caen donde estaban, sin nadie que les pague el turno.
func _vaciar() -> void:
	for e in get_tree().get_nodes_in_group("enemigos"):  # (en el invitado, los muñecos)
		if e.global_position.distance_to(planta.sitio) < 170.0:
			e.set_process(false)
			e.set_physics_process(false)
			var tw := e.create_tween()
			tw.tween_interval(randf_range(0.1, 1.4))
			tw.tween_property(e, "rotation:x", -PI / 2.0, 0.55).set_ease(Tween.EASE_IN)
			tw.tween_interval(2.6)
			tw.tween_callback(func():
				if not Red.es_cliente():  # (los del invitado se quitan solos cuando el anfitrión deja de mandarlos)
					Reparto.borrar(e))


func _a_las_cinco() -> void:
	if not Red.es_cliente():  # (al invitado la hora y el cielo le llegan del anfitrión)
		var faltan := fposmod(5.55 * 60.0 - mundo.reloj.minutos, 1440.0)
		mundo.reloj.avanzar(faltan)
		mundo.clima.poner("despejado", 600.0)  # el primer amanecer limpio
		Red.mandar_hora()
		_a_salvo()
	mundo.reloj.minutos_por_segundo = 9.5  # de 5:33 a 7:15 mientras sube la cámara


## Devuelve true mientras la cámara es suya.
func colocar_camara(camara: Camera3D, _delta: float) -> bool:
	mundo.brazos_fp.visible = false
	mundo.movil.poner_en_3d(false)
	mundo.jugador.modelo.visible = true
	var s: Vector3 = planta.sitio
	var pozo: Vector3 = s + planta.Recinto.POZO
	if t < NEGRO:
		mundo.mundo_grande.vista_de_arriba(true)
		var k := smoothstep(0.0, NEGRO, t)
		var tiembla := maxf(0.0, 1.0 - absf(t - CAE - 0.25) / 0.7) * 0.28
		camara.fov = 46.0
		camara.global_position = pozo + Vector3(9.0 + k * 1.5, 9.5 + k * 1.5, 17.5 + k * 1.5) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * tiembla
		camara.look_at(pozo + Vector3(0, 1.6 - k * 0.8, 1.0))
	else:
		mundo.mundo_grande.vista_de_arriba(false)
		var k := smoothstep(NEGRO, CARTEL + 6.0, t)
		camara.fov = 48.0
		camara.global_position = s + Vector3(-58.0 + k * 40.0, 11.0 + k * 26.0, 86.0 + k * 12.0)
		camara.look_at(s + Vector3(0.0 - k * 4.0, 16.0 - k * 2.0, -14.0))
	return true


# ------------------------------------------------------------------ resultado

## Apunta la victoria y abre el decreto siguiente (MS-11, scripts/3d/campana/decretos.gd). {} = no queda ninguno por abrir.
func _apuntar() -> Dictionary:
	datos["fecha"] = Time.get_datetime_string_from_system(false, true)
	var cfg := ConfigFile.new()
	cfg.load(ruta)
	var lista: Array = cfg.get_value("victorias", "lista", [])
	lista.append(datos)
	cfg.set_value("victorias", "lista", lista)
	cfg.save(ruta)
	return Decreto.ganar(datos["decreto"]) if Fisica.on("campana") or Decreto.de_red != "" else {}


func _resultado() -> void:
	var decreto := _apuntar()
	planta.partida_ganada.emit(datos)
	SonidoVivo.emitir("planta/carillon", mundo.jugador.global_position + Vector3(0, 2, 0), &"Radio", 0.0, 0.8, 60.0)
	_frase.visible = false
	var velo := ColorRect.new()
	velo.color = Color(0.03, 0.02, 0.02, 0.0)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa.add_child(velo)
	var hoja := Control.new()
	hoja.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	hoja.custom_minimum_size = Vector2(860, 610)
	hoja.size = hoja.custom_minimum_size
	hoja.position -= hoja.size / 2.0
	_capa.add_child(hoja)
	hoja.draw.connect(_dibujar_hoja.bind(hoja))
	var tinta := Color("2b2320")
	var rojo := Color("a8261c")
	var crema := Color("e6d9b8")
	_en(hoja, _texto("THE PLANT DID NOT EXPLODE", 43, crema, "RussoOne-Regular"), Vector2(40, 26))
	_en(hoja, _texto("AND NOW IT WON'T DO IT AGAIN   ·   ОТЧЁТ № 1", 18, crema), Vector2(43, 80))
	var filas := [
		["Days since the plant did not explode", str(datos["dias"])],
		["Coins handed to the dead", str(datos["monedas"])],
		["Comrades still breathing", "none  (saves bread)" if datos["companeros"].is_empty() else ", ".join(datos["companeros"])],
		["Pet", "none on file" if datos["mascotas"].is_empty() else ", ".join(datos["mascotas"]) + "  ·  promoted"],
		["Official radiation", "3.6"],
	]
	for i in filas.size():
		var y := 136.0 + i * 42.0
		_en(hoja, _texto(filas[i][0], 21, tinta), Vector2(44, y))
		var v := _texto(filas[i][1], 24, rojo, "RussoOne-Regular")
		v.size = Vector2(400, 30)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.clip_text = true
		_en(hoja, v, Vector2(416, y - 3))
	var d1 := _texto("UNLOCKED:  " + decreto.titulo if decreto else "ALL DECREES ALREADY SIGNED", 22, crema, "RussoOne-Regular")
	_en(hoja, d1, Vector2(62, 378))
	_en(hoja, _texto(decreto.efecto if decreto else "The Plan has no more ideas. It is very proud.", 19, crema), Vector2(62, 412))
	if not planta.de_otro:
		_boton(hoja, "KEEP PLAYING", Vector2(44, 520), rojo, _seguir)
	_boton(hoja, "MAIN MENU", Vector2(440, 520), Color("3a3330"), _al_menu)
	hoja.modulate.a = 0.0
	hoja.position.y += 40
	var tw := create_tween().set_parallel()
	tw.tween_property(velo, "color:a", 0.45, 0.6)
	tw.tween_property(hoja, "modulate:a", 1.0, 0.5)
	tw.tween_property(hoja, "position:y", hoja.position.y - 40, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_botones[0].grab_focus()


func _en(padre: Control, hijo: Control, pos: Vector2) -> void:
	padre.add_child(hijo)
	hijo.position = pos


func _dibujar_hoja(h: Control) -> void:
	var s := h.size
	h.draw_rect(Rect2(10, 12, s.x, s.y), Color(0, 0, 0, 0.45))
	h.draw_rect(Rect2(Vector2.ZERO, s), Color("e6d9b8"))
	# rayos suaves saliendo de la esquina de abajo
	for i in 9:
		var a := -PI * 0.5 + i * 0.17
		var p := Vector2(0, s.y)
		var q := PackedVector2Array([p])
		for b in [a, a + 0.085]:
			var dir := Vector2.from_angle(b)
			var k: float = minf(s.x / maxf(dir.x, 0.001), s.y / maxf(-dir.y, 0.001))
			q.append(p + dir * k)
		h.draw_colored_polygon(q, Color("dccb9f"))
	h.draw_rect(Rect2(0, 0, s.x, 116), Color("a8261c"))
	h.draw_rect(Rect2(0, 116, s.x, 5), Color("2b2320"))
	for i in 5:
		h.draw_line(Vector2(44, 168 + i * 42), Vector2(s.x - 44, 168 + i * 42), Color(0.17, 0.14, 0.12, 0.3), 1.5)
	h.draw_rect(Rect2(44, 362, s.x - 88, 88), Color("2b2320"))
	h.draw_rect(Rect2(44, 362, 8, 88), Color("c98f2b"))
	# sello de "aprobado": la tapa cerrada
	var c := Vector2(s.x - 74, 58)
	h.draw_circle(c, 36, Color("e6d9b8"))
	h.draw_circle(c, 29, Color("2b2320"))
	h.draw_rect(Rect2(c.x - 21, c.y - 4, 42, 8), Color("c98f2b"))
	h.draw_rect(Rect2(c.x - 4, c.y - 18, 8, 14), Color("c98f2b"))


func _boton(padre: Control, txt: String, pos: Vector2, col: Color, accion: Callable) -> void:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_override("font", load("res://assets/fuentes/RussoOne-Regular.ttf"))
	b.add_theme_font_size_override("font_size", 22)
	for e in ["normal", "hover", "pressed", "focus"]:
		var caja := StyleBoxFlat.new()
		caja.bg_color = col.lightened(0.12) if e == "hover" else (col.darkened(0.2) if e == "pressed" else col)
		if e == "focus":
			caja.draw_center = false
			caja.border_color = Color("c98f2b")
			caja.set_border_width_all(4)
		b.add_theme_stylebox_override(e, caja)
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(e, Color("e6d9b8"))
	b.size = Vector2(376, 56)
	_en(padre, b, pos)
	b.pressed.connect(func():
		SonidoVivo.emitir("planta/palanca", mundo.jugador.global_position + Vector3.UP, &"Cuerpo", -4.0, 1.1, 20.0)
		accion.call())
	_botones.append(b)


func _cerrar() -> void:
	set_process(false)  # (el clic llega antes que _process: una vuelta más te dejaría clavado para siempre)
	mundo.reloj.minutos_por_segundo = _velocidad
	mundo.supervivencia.intocable = false
	mundo.hud.visible = true
	mundo.jugador.puede_moverse = not mundo.supervivencia.esta_muerto
	mundo.mundo_grande.foco = Vector3.INF
	mundo.supervivencia.cambiado.emit()
	planta.acabar_final()


## (invitado) El anfitrión se fue: ya no hay partida que seguir, solo el menú.
func sin_anfitrion() -> void:
	if fase >= 3 and _botones.size() > 1:
		_botones.pop_front().queue_free()
		_botones[0].grab_focus()


func _seguir() -> void:
	_cerrar()


func _al_menu() -> void:
	_cerrar()
	Red.salir()
	get_tree().change_scene_to_file("res://escenas/menu_principal.tscn")

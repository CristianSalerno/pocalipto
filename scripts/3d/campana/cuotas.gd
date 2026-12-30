extends CanvasLayer
## LAS CUOTAS: el objetivo de la campaña, a pasitos (datos/campana.gd, CUOTAS). Se tachan solas, en cualquier orden.
## Dónde se ven: un renglón pequeño bajo el minimapa que sale al cambiar y se va solo, y la cartilla (tecla 0,
## o "Quotas" en el menú de pausa) con todo.

const Datos = preload("res://datos/campana.gd")
const Decretos = preload("res://scripts/3d/campana/decretos.gd")
const Armas = preload("res://datos/armas.gd")
const Mochila = preload("res://scripts/mochila.gd")
const Papel = preload("res://scripts/hud/estilo_papel.gd")
const Cartilla = preload("res://scripts/3d/campana/cartilla.gd")
const SE_VE := 16.0  # segundos que el renglón se queda

var mundo: Node3D
var modulo: Node3D
var hechas := {}  # id -> día en que se cumplió
var parte_pendiente := false
var de_serie := []  # lo que ya traías en la mochila: no cuenta como conseguido
var _espera := 1.0
var _cola: Array = []
var _renglon: Control
var _texto: Label
var _raya: ColorRect
var _visto := 0.0
var _mostrando := false
var _cartilla: CanvasLayer = null
var _s: AudioStreamPlayer


func _ready() -> void:
	layer = 4
	_s = AudioStreamPlayer.new()
	_s.stream = load("res://assets/audio/mundo/campana/sello.ogg")
	_s.volume_db = -9.0
	add_child(_s)
	var caja := PanelContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_stylebox_override("panel", Papel.caja_mancha(8, 5))
	caja.modulate.a = 0.0
	add_child(caja)
	_renglon = caja
	_texto = Label.new()
	_texto.add_theme_font_override("font", Papel.fuente(Papel.FUENTE_HUD))
	_texto.add_theme_font_size_override("font_size", 14)
	_texto.add_theme_color_override("font_color", Papel.TINTA_CLARA)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caja.add_child(_texto)
	_raya = ColorRect.new()
	_raya.color = Papel.PELIGRO
	_raya.size = Vector2(0, 2)
	_texto.add_child(_raya)


func lista() -> Array:
	var planta: Node = mundo.modulo("planta")
	var hay_planta: bool = planta != null and planta.sitio != Vector3.INF  # (sin sitio en el mapa no se puede sellar)
	return Datos.CUOTAS.filter(func(c):
		match c.id:
			"carta": return modulo.parada != null
			"abrigo": return Datos.PROTECCION.any(func(t): return mundo.OBJETOS.has(t))
			"sellar": return hay_planta
		return true).map(func(c): return c if c.id != "abrigo" or traje() else c.merged(Datos.ABRIGO_ANTES, true))


## Quien cuenta las piezas del traje de la planta (null = interruptor apagado: vale la cuota de antes).
func traje() -> Node:
	var planta: Node = mundo.modulo("planta")
	return planta.traje if planta and Fisica.on("traje_nuclear") else null


## La primera sin cumplir ({} = todas).
func siguiente() -> Dictionary:
	for c in lista():
		if not hechas.has(c.id):
			return c
	return {}


func cumplir(id: String, callado := false) -> void:
	if hechas.has(id) or not lista().any(func(c): return c.id == id):
		return
	hechas[id] = mundo.reloj.dia
	if not callado:
		_cola.append(id)


func avisar() -> void:  # vuelve a enseñar la que toca
	_visto = SE_VE
	var c := siguiente()
	_texto.text = "" if c.is_empty() else "QUOTA  ·  %s     [%s]" % [c.corto + ("  (%d/%d)" % [traje().cuantas(), traje().total()] if c.id == "abrigo" and traje() else ""), "Pause" if Ajustes.usando_mando else _tecla()]
	_raya.size.x = 0.0


func _tecla() -> String:
	for e in InputMap.action_get_events("cuotas"):
		if e is InputEventKey:
			return OS.get_keycode_string(e.physical_keycode if e.physical_keycode else e.keycode)
	return "0"


func _process(delta: float) -> void:
	if mundo.jugador == null or mundo.supervivencia.esta_muerto:
		_renglon.modulate.a = 0.0
		return
	_espera -= delta
	if _espera < 0.0:
		_espera = 1.0
		_mirar()
	var tapado: bool = not mundo.hud.visible or modulo.intro != null or _cartilla != null
	if not tapado and not _mostrando:
		if not _cola.is_empty():
			_tachar(_cola.pop_front())
		elif _visto > 0.0:
			_visto -= delta
	_renglon.visible = not tapado
	_renglon.modulate.a = move_toward(_renglon.modulate.a, 1.0 if _visto > 0.0 and _texto.text != "" else 0.0, delta * 1.6)
	_renglon.reset_size()
	var pantalla := get_viewport().get_visible_rect().size
	var alto := 280.0
	if mundo.hud.get("columna_der") is Control:
		var col: Control = mundo.hud.columna_der
		alto = col.position.y + col.get_combined_minimum_size().y + 8.0
	_renglon.position = Vector2(pantalla.x - _renglon.size.x - 18.0, alto)
	if Input.is_action_just_pressed("cuotas") and get_tree().get_nodes_in_group("dialogo_abierto").is_empty():
		abrir()


func _tachar(id: String) -> void:
	_mostrando = true
	var c: Dictionary = {}
	for q in lista():
		if q.id == id:
			c = q
	_visto = SE_VE
	_texto.text = c.texto
	_raya.size.x = 0.0
	await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():  # salió de la partida mientras tanto
		return
	_s.play()
	_raya.position.y = _texto.size.y * 0.55
	create_tween().tween_property(_raya, "size:x", _texto.size.x, 0.25)
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():  # salió de la partida mientras tanto
		return
	_raya.size.x = 0.0
	_texto.text = "QUOTA FULFILLED  ·  " + c.hecha
	await get_tree().create_timer(3.4).timeout
	if not is_inside_tree():  # salió de la partida mientras tanto
		return
	_mostrando = false
	avisar()


## Una vez por segundo: qué se ha cumplido.
func _mirar() -> void:
	var p: Vector3 = mundo.jugador.global_position
	var r: Node = mundo.reloj
	if parte_pendiente and r.hora() >= 7.0 and r.hora() < 20.0 and modulo.intro == null:
		parte_pendiente = false
		modulo.parte()
	if not hechas.has("pueblo") and (mundo.mundo_grande.barrio.has_point(Vector2(p.x, p.z)) or _en_lugar(p)):
		cumplir("pueblo")
	if not hechas.has("noche") and r.dia >= 2 and r.hora() >= 6.0:
		cumplir("noche")
	if not hechas.has("abrigo") and traje() and traje().faltan().is_empty():
		cumplir("abrigo")
	if not hechas.has("arma") or not hechas.has("abrigo"):
		for nombre in mundo.mochila.contenido:
			if nombre in de_serie:
				continue
			var tipo: String = mundo.mochila.tipo_de(nombre)
			if tipo in Datos.PROTECCION and traje() == null:
				cumplir("abrigo")
			if tipo in ["p", "f"] or Armas.ARMAS.has(tipo) or Armas.GOLPE.has(tipo) or Armas.TIRAR.has(tipo):
				cumplir("arma")
	if not hechas.has("planta"):
		var planta: Vector3 = modulo.donde_planta()
		if Vector2(p.x - planta.x, p.z - planta.z).length() < Datos.CERCA_DE_LA_PLANTA:
			cumplir("planta")


func _en_lugar(p: Vector3) -> bool:
	for l in get_tree().get_nodes_in_group("lugares"):
		if l != modulo.lugar and l.cerca(p):
			return true
	return false


func abrir() -> void:
	if _cartilla or modulo.intro:
		return
	_cartilla = CanvasLayer.new()
	_cartilla.set_script(Cartilla)
	_cartilla.cuotas = self
	_cartilla.tree_exited.connect(func(): _cartilla = null)
	add_child(_cartilla)


func guardar() -> Dictionary:
	return {"hechas": hechas, "parte": parte_pendiente, "de_serie": de_serie}


func cargar(d: Dictionary) -> void:
	hechas = d.get("hechas", {}).duplicate()
	parte_pendiente = d.get("parte", false)
	de_serie = d.get("de_serie", []).map(func(n): return Mochila.NOMBRES_VIEJOS.get(n, n))
	avisar()

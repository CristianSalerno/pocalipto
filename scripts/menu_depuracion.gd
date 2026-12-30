extends CanvasLayer
## MENÚ DE DESARROLLO / DEPURACIÓN (F9, F2, o la tecla º / ` de debajo de Esc): herramientas para probar el juego. El juego se para mientras está abierto.
##   - FÍSICA NUEVA: cada mejora de física (auto, bici, jugador, objetos, cámara, sonido, efectos)
##     se enciende y apaga por separado. La tecla U (sin abrir el menú) las cambia todas a la vez.
##   - Materiales infinitos: hay 99 de cada cosa en la mochila y nada se gasta
##     (construir, fabricar, blindar, arreglar coches, comer...). La mochila no tiene límite.
##   - Inmortal: no pierdes salud ni pasas hambre, sed o cansancio.
##   - Teletransporte a los sitios del mapa (y en el mapa J, con el modo activado, un clic te lleva ahí).
##   - Rendimiento: prender y apagar cada mejora de rendimiento para comparar (con F3 se ven los fps).
## Las opciones van por secciones (Main, Items, Go to...), con lo más usado en la primera.
##   - Items: añade 10 de lo que elijas a la mochila (mientras quepa), sin activar los infinitos.
## Ratón: clic en la sección o en la opción, rueda para bajar.
## Teclas: ← → (A-D) sección · ↑ ↓ (W-S) elegir · E o Intro: usar · F2 o Esc: cerrar.

const DatosObjetos = preload("res://datos/objetos.gd")
const VERDE := Color(0.4, 1.0, 0.55)
const MARGEN := 40  # lo que se ve del juego alrededor del panel
const CUANTOS_ITEMS := 10  # lo que añade cada clic en Items

var mundo: Node
var abierto := false
var inmortal := false
var _mochila_antes := {}  # lo que llevabas al activar los materiales infinitos
var secciones: Array = []  # [nombre, opciones de esa sección]
var seccion := 0
var opciones: Array = []  # las de la sección que se ve: [texto, función]
var seleccion := 0
var panel: PanelContainer
var pestanas: VBoxContainer
var rollo: ScrollContainer
var lista: VBoxContainer
var nota: Label


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.5)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	panel = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.06, 0.1, 0.08, 0.96)
	estilo.border_color = Color(0.3, 0.95, 0.5)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	estilo.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", estilo)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, MARGEN)
	add_child(panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 6)
	panel.add_child(columna)
	var titulo := Label.new()
	titulo.text = "DEV MENU  (F9, F2 or º)  ·  U: new / old physics"
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", Color(0.4, 1.0, 0.55))
	columna.add_child(titulo)
	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 18)
	columna.add_child(cuerpo)
	pestanas = VBoxContainer.new()
	pestanas.custom_minimum_size.x = 200
	pestanas.add_theme_constant_override("separation", 4)
	cuerpo.add_child(pestanas)
	rollo = ScrollContainer.new()
	rollo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cuerpo.add_child(rollo)
	lista = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 2)
	rollo.add_child(lista)
	nota = Label.new()
	nota.add_theme_font_size_override("font_size", 19)
	nota.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	columna.add_child(nota)
	var ayuda := Label.new()
	ayuda.text = "Click or E / Enter: use  ·  Up / Down: select  ·  Left / Right: section  ·  F9, F2, º or Esc: close\nWith debug on, clicking on the map (J) takes you to that spot."
	ayuda.add_theme_font_size_override("font_size", 18)
	ayuda.add_theme_color_override("font_color", Color(0.6, 0.7, 0.65))
	columna.add_child(ayuda)


func _asalto(t: Node3D) -> void:
	if t.derrotado or t.efectivos < 1:
		_aviso(t.nombre() + " no longer exist")
		return
	t.lanzar_asalto()
	_aviso(t.nombre() + " are coming for your base!")


func activo() -> bool:
	return mundo != null and (mundo.mochila.infinito or inmortal)


## Cierra una sección: se queda con las opciones apuntadas hasta ahora.
func _seccion(nombre: String) -> void:
	secciones.append([nombre, opciones])
	opciones = []


## Items: añadir objetos sueltos, ordenados por nombre.
func _opciones_items() -> void:
	var tipos: Array = DatosObjetos.OBJETOS.keys()
	tipos.sort_custom(func(a, b): return String(DatosObjetos.OBJETOS[a]["nombre"]).naturalnocasecmp_to(DatosObjetos.OBJETOS[b]["nombre"]) < 0)
	for tipo in tipos:
		var t: String = tipo
		var nombre: String = DatosObjetos.OBJETOS[t]["nombre"]
		opciones.append(["+%d  %s   (you have %d)" % [CUANTOS_ITEMS, nombre, mundo.mochila.cantidad(nombre)], _anadir_item.bind(t)])


func _anadir_item(tipo: String) -> void:
	var nombre: String = DatosObjetos.OBJETOS[tipo]["nombre"]
	if mundo.mochila.infinito:
		_aviso("Infinite materials are on: you already have endless " + nombre)
		return
	var n: int = mundo.mochila.anadir(tipo, CUANTOS_ITEMS)
	if n == CUANTOS_ITEMS:
		_aviso("+%d %s" % [n, nombre])
	else:
		_aviso("+%d %s: %s" % [n, nombre, mundo.mochila.motivo_lleno(tipo)])


## Todo lo que tira paredes, a la mochila aunque no quepa (DT-08).
func _kit_demolicion() -> void:
	if not mundo.mochila.infinito:
		for x: Array in [["lanzacohetes", 1], ["cohete", 20], ["dinamita", 8], ["granada", 8], ["carga", 6], ["maza", 1]]:
			var nombre: String = DatosObjetos.OBJETOS[x[0]]["nombre"]
			mundo.mochila.contenido[nombre] = maxi(mundo.mochila.cantidad(nombre), x[1])
		mundo.mochila.cambiada.emit()
	mundo.arsenal.equipar("lanzacohetes", true)
	_aviso("Demolition kit in your backpack. The housing committee has been notified")


func _rehacer() -> void:
	secciones = []
	opciones = [
		["Infinite materials and all items: " + ("YES" if mundo.mochila.infinito else "no"), _alternar_infinito],
		["Immortal (no damage, hunger, thirst or tiredness): " + ("YES" if inmortal else "no"), _alternar_inmortal],
		["Go to: your house (the neighbourhood)", func(): teletransportar(mundo.refugio, "your house")],
	]
	opciones.append(["Go to: a car (get straight in)", _ir_a_coche])
	opciones += [
		["Skip 3 hours", func(): mundo.reloj.minutos += 180.0; _aviso("It's now " + mundo.reloj.texto())],
		["WEATHER SHOWCASE (F7): try every weather, lightning and time of day", func(): alternar(); mundo.vitrina_clima.alternar()],
		["Start the acid rain", func(): mundo.clima.cambiar_a("acida", 60.0); _aviso("Acid rain is coming (it takes a while to arrive)")],
		["Remove radiation (dose to 0)", func(): mundo.supervivencia.sumar("radiacion", -100.0); _aviso("Radiation at 0")],
	]
	if mundo.modulo("legendarios"):
		opciones.append(["Legendary: drop all 10 around you", func(): mundo.modulo("legendarios").prueba_soltar(); _aviso("10 legendaries on the ground")])
		opciones.append(["Legendary: drop the materials they need", func(): mundo.modulo("legendarios").prueba_materiales(); _aviso("Materials on the ground")])
	if mundo.modulo("equipo"):  # mochilas, cinturones, chalecos y cascos (scripts/modulos/equipo.gd)
		opciones.append(["Gear: one of each piece on the ground around you", func(): mundo.modulo("equipo").prueba_soltar(); _aviso("Backpacks, belts, vests and helmets on the ground")])
		opciones.append(["Gear: take a test hit (20 damage)", func(): mundo.modulo("equipo").prueba_golpe()])
	if mundo.modulo("destruccion"):
		opciones.append(["DEMOLITION KIT: rocket launcher, dynamite, grenades, satchels and sledgehammer", _kit_demolicion])
	opciones.append(["Bike: put one next to you (full battery)", _poner_bici])
	opciones.append(["Bike: empty the battery (pedal on your own)", _vaciar_bici])
	_seccion("Main")
	_opciones_items()
	_seccion("Items")
	for territorio in get_tree().get_nodes_in_group("territorios"):  # PS-04
		var t: Node3D = territorio
		opciones.append(["Go to: territory of " + t.nombre(), func(): teletransportar(t.global_position + (mundo.refugio - t.global_position).normalized() * (t.radio + 6.0), "territory of " + t.nombre())])
		opciones.append(["Make " + t.nombre() + " raid your base", func(): _asalto(t)])
	for refugio in get_tree().get_nodes_in_group("refugios"):  # P3-51
		var r: Node3D = refugio
		opciones.append(["Go to: shelter of " + r.dueno_nombre, func(): teletransportar(r.global_position + Vector3(0, 0, 9.0), "shelter of " + r.dueno_nombre)])
	for aldea in get_tree().get_nodes_in_group("aldeas"):  # AL-01
		var a: Node3D = aldea
		opciones.append(["Go to: " + a.nombre(), func(): teletransportar(a.to_global(Vector3(0, 0, 24.0)), a.nombre())])
	for zona in get_tree().get_nodes_in_group("zonas_radiactivas"):
		var z: Node3D = zona
		opciones.append(["Go to: " + z.nombre().capitalize(), func(): teletransportar(z.global_position + Vector3(0, 0, 34.0), z.nombre().capitalize())])
	if mundo.fabrica:
		opciones.append(["Go to: the factory", func(): teletransportar(mundo.fabrica.entrada(), "the factory")])
	for lugar in get_tree().get_nodes_in_group("lugares"):
		var l: Node3D = lugar
		opciones.append(["Go to: " + l.nombre().capitalize(), func(): teletransportar(l.global_position + l.global_basis.z * 14.0, l.nombre().capitalize())])
	if mundo.modulo("techos") and mundo.modulo("techos").activo:
		for par in [["incendio", "a block with a fire escape"], ["gato", "a building with a caged ladder"], ["madera", "a house with attic stairs"], ["mano", "a house with a leaning ladder"]]:
			var q: Array = par
			opciones.append(["Go to: " + q[1], func():
				var p: Vector3 = mundo.modulo("techos").destino(q[0])
				if p != Vector3.INF:
					teletransportar(p, q[1])])
	if mundo.mundo_grande:
		for b in ["bosque", "lago", "campo", "secarral"]:
			var bio: String = b
			opciones.append(["Go to: the nearest " + {"bosque": "forest", "lago": "lake", "campo": "field", "secarral": "scrubland"}[bio], func(): _ir_a_bioma(bio)])
		opciones.append(["Go to: a random spot (far)", _ir_al_azar])
	if mundo.modulo("legendarios"):
		for st in mundo.modulo("legendarios").sitios:
			var a_donde := Vector3(st["c"].x, 0, st["c"].y) + Vector3(sin(st["giro"]), 0, cos(st["giro"])) * 7.0
			opciones.append(["Go to: legendary %s (%s)" % [st["clave"].trim_prefix("leg_"), st["tipo"]], func(): teletransportar(a_donde, "legendary site")])
	_seccion("Go to")
	opciones += [
		["Guido: new 3D model (high quality): " + _si(Ajustes.guido_hd), _alternar_guido_hd],
		["Hands: new (same arm in 1st and 3rd person, fingers grip things): " + _si(Ajustes.manos_nuevas), _alternar_manos],
		["Dirt paths: new style (blend into the grass, ruts): " + _si(Ajustes.caminos_nuevos), _alternar_caminos],
		["New sky (real dawn/sunset colours, bright day fog that comes and goes): " + _si(Ajustes.cielo_nuevo), func(): Ajustes.cielo_nuevo = not Ajustes.cielo_nuevo; _aviso("Sky: " + ("NEW" if Ajustes.cielo_nuevo else "OLD (as before)"))],
		["Chernobyl look (muted green colours, grain, dark corners): " + _si(Ajustes.tratamiento_visual), func(): Ajustes.tratamiento_visual = not Ajustes.tratamiento_visual; _aviso("Chernobyl look: " + ("ON" if Ajustes.tratamiento_visual else "OFF (as before)"))],
		["Bike: new 3D model (high quality): " + _si(Ajustes.bici_hd), _alternar_bici_hd],
		["New HUD (paper) — applies from the next game: " + _si(Ajustes.hud_nuevo), func(): Ajustes.hud_nuevo = not Ajustes.hud_nuevo; _aviso("HUD: " + ("NEW (paper)" if Ajustes.hud_nuevo else "OLD (as before)") + " · start a new game or load to see it")],
		["Phone: new (signal, battery, messages, location, send map, flashlight): " + _si(Ajustes.celular_nuevo), _alternar_celular],
	]
	if mundo.hud.get("cinturon"):
		opciones.append(["   ▷ Keys always in view (bag, craft, build, phone...): " + _si(Ajustes.teclas_a_la_vista), func(): Ajustes.teclas_a_la_vista = not Ajustes.teclas_a_la_vista; _aviso("Keys in view: " + ("ON" if Ajustes.teclas_a_la_vista else "OFF"))])
	if mundo.hud.get("pistas"):  # HUD nuevo: que las lecciones de teclas (conducir, pedalear...) vuelvan a salir
		opciones.append(["   ▷ Key hints: forget what was learned (show the lessons again)", func(): mundo.hud.pistas.olvidar_lecciones(); _aviso("Key hint lessons will show again")])
	_seccion("Look & HUD")
	opciones = [
		["New camera (spring, look ahead, shake): " + _si(mundo.camara_arriba.nueva), func(): _alternar_camara("nueva", "New camera")],
	]
	if mundo.camara_arriba.nueva:
		opciones += [
			["    · Dead zone (small steps don't move it): " + _si(mundo.camara_arriba.con_zona_muerta), func(): _alternar_camara("con_zona_muerta", "Dead zone")],
			["    · Look ahead (see where you're going): " + _si(mundo.camara_arriba.con_adelanto), func(): _alternar_camara("con_adelanto", "Look ahead")],
			["    · Spring (smooth start and stop): " + _si(mundo.camara_arriba.con_muelle), func(): _alternar_camara("con_muelle", "Spring")],
			["    · Shake on hits and shots: " + _si(mundo.camara_arriba.con_temblor), func(): _alternar_camara("con_temblor", "Shake")],
			["    · Test the shake (big hit)", func(): _probar_temblor()],
			["    · Pull back when running, smooth zoom: " + _si(mundo.camara_arriba.con_alejar), func(): _alternar_camara("con_alejar", "Pull back when running")],
			["    · See-through circle on trees in the way: " + _si(mundo.camara_arriba.con_corte), func(): _alternar_camara("con_corte", "See-through circle")],
			["    · Roofs fade out: " + _si(mundo.camara_arriba.con_fundido), func(): _alternar_camara("con_fundido", "Roofs fade out")],
			["    · Guido's silhouette through walls: " + _si(mundo.camara_arriba.con_silueta), func(): _alternar_camara("con_silueta", "Silhouette")],
			["    · Move closer indoors: " + _si(mundo.camara_arriba.con_casa), func(): _alternar_camara("con_casa", "Move closer indoors")],
			["    · Frame infected that attack you: " + _si(mundo.camara_arriba.con_combate), func(): _alternar_camara("con_combate", "Combat framing")],
			["    · Smooth move when pressing V: " + _si(mundo.camara_arriba.con_transicion), func(): _alternar_camara("con_transicion", "Smooth move on V")],
		]
	_seccion("Camera")
	var lt = mundo.luces_terror
	opciones.append(["HORROR LIGHTS (Silent Hill): " + _si(lt.nueva), func(): _alternar_luces("nueva", "Horror lights")])
	if lt.nueva:
		opciones += [
			["    · Broken and flickering lights: " + _si(lt.con_fallos), func(): _alternar_luces("con_fallos", "Broken and flickering")],
			["    · Warmer light colours: " + _si(lt.con_calidas), func(): _alternar_luces("con_calidas", "Warmer colours")],
			["    · More lights (porch lamps, rooms left on): " + _si(lt.con_mas_luces), func(): _alternar_luces("con_mas_luces", "More lights")],
			["    · Light beams in the fog: " + _si(lt.con_volumen), func(): _alternar_luces("con_volumen", "Light beams")],
			["    · Moon reflected in puddles: " + _si(lt.con_charcos), func(): _alternar_luces("con_charcos", "Moon in puddles")],
			["    · Lights fail when infected are near: " + _si(lt.con_tension), func(): _alternar_luces("con_tension", "Fail near infected")],
			["    · Buzz, clicks and sparks: " + _si(lt.con_zumbido), func(): _alternar_luces("con_zumbido", "Buzz and sparks")],
			["    · Spawn an infected near you (test it)", _poner_infectado],
		]
	_seccion("Lights")
	# Sonido vivo (lotes 8, 9 y 10 de MUNDO_VIVO.md): oídos en Guido, fauna, ambiente, eco...
	opciones.append(["LIVING SOUND: all improvements " + ("ON (new)" if SonidoVivo.todas_encendidas() else "· some off"), func(): _aviso("Living sound " + ("NEW" if SonidoVivo.alternar_todas() else "OLD"))])
	for clave in SonidoVivo.NOMBRES:
		var c: String = clave
		opciones.append(["   · " + SonidoVivo.NOMBRES[c] + ": " + ("YES" if SonidoVivo.on(c) else "no"), func(): SonidoVivo.alternar(c); _aviso(SonidoVivo.NOMBRES[c] + ": " + ("YES" if SonidoVivo.on(c) else "no"))])
	opciones.append(["   ▷ Test: a mosquito around your head now (close the menu to hear it)", func(): _probar_sonido("mosquito")])
	opciones.append(["   ▷ Test: a fly around your head now", func(): _probar_sonido("mosca")])
	opciones.append(["   ▷ Test: a suspense noise behind you now", func(): _probar_sonido("suspenso")])
	opciones.append(["   ▷ Test: a false scare now (tension rises... and nothing happens)", func(): _probar_sonido("susto")])
	_seccion("Sound")
	# Mundo vivo (rama experimento/mundo-vivo): relieve, suelo, carreteras, viento...
	opciones.append(["LIVING WORLD: all improvements " + ("ON (new)" if MundoVivo.todas_encendidas() else "· some off"), func(): _aviso("Living world " + ("NEW" if MundoVivo.alternar_todas() else "OLD"))])
	for clave in MundoVivo.NOMBRES:
		var c: String = clave
		opciones.append(["   · " + MundoVivo.NOMBRES[c] + ": " + ("YES" if MundoVivo.on(c) else "no"), func(): MundoVivo.alternar(c); _aviso(MundoVivo.NOMBRES[c] + ": " + ("YES" if MundoVivo.on(c) else "no"))])
	_seccion("Living world")
	opciones = [
		["PHYSICS: all improvements " + ("ON (new)" if Fisica.todas_encendidas() else "· some off") + "  [U]", func(): _aviso("Physics " + ("NEW" if Fisica.alternar_todas() else "OLD (as before)"))],
	]
	for clave in Fisica.NOMBRES:
		var c: String = clave
		opciones.append(["   · " + Fisica.NOMBRES[c] + ": " + ("YES" if Fisica.on(c) else "no"), func(): Fisica.alternar(c); _aviso(Fisica.NOMBRES[c] + ": " + ("YES" if Fisica.on(c) else "no"))])
	_seccion("Physics")
	# Rendimiento: comparar con y sin cada mejora (F3 enseña los fps)
	for clave in Ajustes.ahorro:
		var c: String = clave
		var sangria := "" if c == "general" else "      "
		opciones.append([sangria + "Performance · " + Ajustes.NOMBRES_AHORRO[c] + ": " + ("ON" if Ajustes.ahorro[c] else "off"), func(): _alternar_ahorro(c)])
	_seccion("Performance")
	seccion = clampi(seccion, 0, secciones.size() - 1)
	opciones = secciones[seccion][1]
	seleccion = clampi(seleccion, 0, opciones.size() - 1)  # la lista cambia de largo con la cámara
	_ajustar_botones(pestanas, secciones.size(), _ir_a_seccion)
	_ajustar_botones(lista, opciones.size(), _pulsar)
	_marcar()


## Deja en la caja justo esos botones (se reaprovechan: así la lista no salta al usar una opción).
func _ajustar_botones(caja: VBoxContainer, cuantos: int, al_pulsar: Callable) -> void:
	while caja.get_child_count() > cuantos:
		var sobra := caja.get_child(-1)
		caja.remove_child(sobra)
		sobra.queue_free()
	while caja.get_child_count() < cuantos:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE  # las teclas las lleva _input
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_theme_font_size_override("font_size", 21)
		b.add_theme_stylebox_override("normal", _caja_boton(Color(0, 0, 0, 0)))
		b.add_theme_stylebox_override("hover", _caja_boton(Color(1, 1, 1, 0.08)))
		b.add_theme_stylebox_override("pressed", _caja_boton(Color(0.3, 0.95, 0.5, 0.3)))
		b.pressed.connect(al_pulsar.bind(caja.get_child_count()), CONNECT_DEFERRED)
		caja.add_child(b)


func _caja_boton(color: Color) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = color
	e.set_corner_radius_all(4)
	e.content_margin_left = 8
	e.content_margin_right = 8
	e.content_margin_top = 2
	e.content_margin_bottom = 2
	return e


func _pintar_boton(b: Button, texto: String, elegido: bool) -> void:
	b.text = texto
	for estado in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(estado, VERDE if elegido else Color(0.85, 0.88, 0.85))


func _ir_a_seccion(cual: int) -> void:
	if not abierto:
		return
	seccion = posmod(cual, secciones.size())
	seleccion = 0
	nota.text = ""
	_rehacer()


func _pulsar(cual: int) -> void:
	if not abierto or cual >= opciones.size():
		return
	seleccion = cual
	var f: Callable = opciones[cual][1]
	f.call()
	if abierto:
		_rehacer()


func _marcar() -> void:
	for i in pestanas.get_child_count():
		_pintar_boton(pestanas.get_child(i), ("▶ " if i == seccion else "   ") + secciones[i][0], i == seccion)
	for i in lista.get_child_count():
		_pintar_boton(lista.get_child(i), ("▶ " if i == seleccion else "   ") + opciones[i][0], i == seleccion)
	_ver_elegida.call_deferred()  # (cuando la lista ya está colocada)


func _ver_elegida() -> void:
	await get_tree().process_frame
	if abierto and seleccion < lista.get_child_count():
		rollo.ensure_control_visible(lista.get_child(seleccion))


func alternar() -> void:
	abierto = not abierto
	visible = abierto
	get_tree().paused = abierto and not Red.activa()
	if abierto:
		nota.text = ""
		_rehacer()


func _input(evento: InputEvent) -> void:
	if not (evento is InputEventKey and evento.pressed):
		return
	var k: int = evento.keycode
	# Dejar apretada una flecha recorre la lista; lo demás, una vez por pulsación
	if evento.echo and not (abierto and k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]):
		return
	# U: física nueva / vieja (todas las mejoras a la vez), en cualquier momento
	if k == KEY_U and not abierto and not mundo.ventana_inventario.abierta:
		get_viewport().set_input_as_handled()
		var nueva := Fisica.alternar_todas()
		mundo.mostrar_mensaje("PHYSICS " + ("NEW" if nueva else "OLD (as before)") + "   ·   F9: choose each improvement", 2.5)
		return
	# F6: de día a noche y de noche a día (para probar luces y sonido)
	if k == KEY_F6:
		get_viewport().set_input_as_handled()
		var de_noche: bool = mundo.reloj.luz_del_dia() < 0.5
		mundo.reloj.minutos = (13 if de_noche else 22) * 60.0
		mundo.mostrar_mensaje("F6: " + ("DAY (13:00)" if de_noche else "NIGHT (22:00)"), 1.5)
		return
	# F9, F2 (en el Mac, fn + F2) o la tecla de arriba a la izquierda, debajo de Esc (º / `)
	var abrir: bool = k == KEY_F9 or k == KEY_F2 or evento.physical_keycode == KEY_QUOTELEFT or k == KEY_QUOTELEFT or evento.unicode in [186, 96, 170]
	if abrir:
		get_viewport().set_input_as_handled()
		if mundo.ventana_inventario.abierta or (mundo.ventana_mapa and mundo.ventana_mapa.abierta):
			return
		alternar()
		return
	if not abierto:
		return
	get_viewport().set_input_as_handled()
	match k:
		KEY_ESCAPE:
			alternar()
		KEY_UP, KEY_W:
			seleccion = posmod(seleccion - 1, opciones.size())
			_marcar()
		KEY_DOWN, KEY_S:
			seleccion = posmod(seleccion + 1, opciones.size())
			_marcar()
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_pulsar(seleccion)
		KEY_LEFT, KEY_A:
			_ir_a_seccion(seccion - 1)
		KEY_RIGHT, KEY_D:
			_ir_a_seccion(seccion + 1)


## Pruebas del sonido vivo desde el menú (suenan al cerrarlo, porque el juego está en pausa con el menú abierto).
func _probar_sonido(que: String) -> void:
	var fauna := SonidoVivo.parte("Fauna")
	if fauna == null:
		return
	match que:
		"suspenso": SonidoVivo.parte("Suspenso").pedir(3.0)
		"susto": SonidoVivo.parte("Tension").probar_susto()
		"mosquito": fauna.probar_zumbido(false)
		"mosca": fauna.probar_zumbido(true)
	_aviso("Sound test: " + que + " (close the menu)")


func _aviso(texto: String) -> void:
	nota.text = texto
	mundo.mostrar_mensaje("[DEBUG] " + texto, 2.5)


func _alternar_infinito() -> void:
	var mochila: Node = mundo.mochila
	if not mochila.infinito:
		_mochila_antes = mochila.contenido.duplicate()
		mochila.infinito = true
	else:
		# Al quitarlo, la mochila vuelve a como estaba (más lo que te hayas puesto mientras tanto)
		for nombre in mochila.puestos:
			_mochila_antes[nombre] = maxi(_mochila_antes.get(nombre, 0), 1)
		mochila.contenido = _mochila_antes
		_mochila_antes = {}
		mochila.infinito = false  # (avisa a las ventanas)
	_aviso("Infinite materials: " + ("on" if mundo.mochila.infinito else "off"))


func _alternar_ahorro(cual: String) -> void:
	Ajustes.ahorro[cual] = not Ajustes.ahorro[cual]
	mundo.aplicar_rendimiento()
	if not Ajustes.mostrar_fps:
		Ajustes.mostrar_fps = true  # para ver la diferencia
		Ajustes.aplicar()
	_aviso(Ajustes.NOMBRES_AHORRO[cual] + ": " + ("on" if Ajustes.ahorro[cual] else "off") + "  (F3: FPS counter)")


func _si(valor: bool) -> String:
	return "YES" if valor else "no"


## Enciende o apaga una mejora de la cámara (ver scripts/3d/camara_3d.gd).
func _alternar_camara(propiedad: String, nombre: String) -> void:
	var c = mundo.camara_arriba
	c.set(propiedad, not c.get(propiedad))
	_aviso(nombre + ": " + ("on" if c.get(propiedad) else "off"))


## Celular nuevo (scripts/celular/celular.gd) o el móvil viejo de antes (scripts/movil.gd).
func _alternar_celular() -> void:
	Ajustes.celular_nuevo = not Ajustes.celular_nuevo
	mundo.cambiar_movil()
	_aviso("Phone: " + ("NEW (signal, battery, messages...)" if Ajustes.celular_nuevo else "OLD (as before)"))


## Guido nuevo (alta calidad, scripts/3d/guido_hd.gd) o el muñeco de caricatura de antes.
func _alternar_bici_hd() -> void:
	Ajustes.bici_hd = not Ajustes.bici_hd
	for b in get_tree().get_nodes_in_group("bicis"):
		if b.has_method("rehacer_modelo"):
			b.rehacer_modelo()
	_aviso("Bike: " + ("NEW 3D model" if Ajustes.bici_hd else "OLD (as before)"))


func _alternar_guido_hd() -> void:
	Ajustes.guido_hd = not Ajustes.guido_hd
	mundo.jugador.rehacer_muneco()
	load("res://scripts/3d/corte_camara.gd").poner_silueta(mundo.jugador.modelo, mundo.mat_silueta)
	_aviso("Guido: " + ("NEW 3D model" if Ajustes.guido_hd else "OLD (as before)"))


## Manos nuevas (P3-90: scripts/3d/brazo_guido.gd, la misma mano en primera y tercera persona) o las de antes.
func _alternar_manos() -> void:
	Ajustes.manos_nuevas = not Ajustes.manos_nuevas
	mundo.jugador.rehacer_muneco()
	load("res://scripts/3d/corte_camara.gd").poner_silueta(mundo.jugador.modelo, mundo.mat_silueta)
	mundo.aplicar_manos_fp()
	_aviso("Hands: " + ("NEW (fingers grip things)" if Ajustes.manos_nuevas else "OLD (as before)"))


## Caminos de tierra nuevos (scripts/3d/caminos_tierra.gd) o las losas rectas de antes.
func _alternar_caminos() -> void:
	Ajustes.caminos_nuevos = not Ajustes.caminos_nuevos
	mundo.aplicar_estilo_caminos()
	_aviso("Dirt paths: " + ("NEW style" if Ajustes.caminos_nuevos else "OLD (as before)"))


## Enciende o apaga una mejora de las luces de terror (ver scripts/3d/luces_terror.gd).
func _alternar_luces(propiedad: String, nombre: String) -> void:
	var lt = mundo.luces_terror
	lt.set(propiedad, not lt.get(propiedad))
	lt.aplicar()
	_aviso(nombre + ": " + ("on" if lt.get(propiedad) else "off"))


func _probar_temblor() -> void:
	alternar()  # se cierra el menú para verlo
	mundo.camara_arriba.sacudir(0.7)


func _alternar_inmortal() -> void:
	inmortal = not inmortal
	_aviso("Immortal: " + ("yes" if inmortal else "no"))


func _process(_delta: float) -> void:
	if inmortal and mundo and not mundo.supervivencia.esta_muerto:
		for barra in ["salud", "hambre", "sed", "energia"]:
			mundo.supervivencia.set(barra, mundo.supervivencia.tope(barra))
		mundo.supervivencia.radiacion = 0.0


## Lleva al jugador (y al coche o la bici, si va montado) a un sitio.
func teletransportar(destino: Vector3, nombre := "") -> void:
	destino.y = 0.0
	if mundo.coche_actual:
		mundo.bajar_del_coche()
	if mundo.bici_actual:
		mundo.bajar_de_bici()
	mundo.talando = null
	# Un sitio libre cerca (sin pared, árbol ni agua)
	var sitio := destino
	for r in [0.0, 1.5, 3.0, 5.0, 8.0]:
		var hallado := false
		for a in 8:
			var p: Vector3 = destino + Vector3(cos(a * TAU / 8.0), 0, sin(a * TAU / 8.0)) * r
			var agua: bool = mundo.mundo_grande != null and mundo.mundo_grande.bioma(p.x, p.z) == "lago" and not Rect2(Vector2.ZERO, Vector2(mundo.tamano_mapa)).has_point(Vector2(p.x, p.z))
			if not agua and mundo._hay_sitio(p):
				sitio = p
				hallado = true
				break
			if r == 0.0:
				break
		if hallado:
			break
	mundo.jugador.global_position = sitio
	mundo.jugador.velocity = Vector3.ZERO
	if mundo.mundo_grande:
		mundo.mundo_grande.crear_todo_ya()
		# los choques del sitio nuevo ya están: si hay algo encima, se busca otra vez
		if not mundo._hay_sitio(sitio):
			for r in [2.0, 4.0, 6.0]:
				for a in 8:
					var p: Vector3 = sitio + Vector3(cos(a * TAU / 8.0), 0, sin(a * TAU / 8.0)) * r
					if mundo._hay_sitio(p):
						mundo.jugador.global_position = p
						break
	mundo._colocar_camara(10.0)
	if abierto:
		alternar()
	_aviso("Teleported" + (" to " + nombre if nombre != "" else "") + "  (%d, %d)" % [roundi(sitio.x), roundi(sitio.z)])


func _ir_a_bioma(tipo: String) -> void:
	var mg: Node = mundo.mundo_grande
	var j: Vector3 = mundo.jugador.global_position
	for r in range(40, 4000, 25):
		for a in 24:
			var p := j + Vector3(cos(a * TAU / 24.0), 0, sin(a * TAU / 24.0)) * r
			if mg.bioma(p.x, p.z) == tipo and mg.bioma(p.x + 12, p.z) == tipo and mg.bioma(p.x, p.z + 12) == tipo:
				if tipo == "lago":
					# a la orilla: el primer punto que no es agua yendo hacia ti
					var orilla := p
					for k in 60:
						orilla = orilla.move_toward(j, 2.0)
						if mg.bioma(orilla.x, orilla.z) != "lago":
							break
					teletransportar(orilla, "the shore of a lake")
				else:
					teletransportar(p, "the " + tipo)
				return
	_aviso("Couldn't find " + tipo + " nearby")


func _ir_al_azar() -> void:
	var mg: Node = mundo.mundo_grande
	for i in 30:
		var p: Vector3 = mg.centro + Vector3(randf_range(-4500, 4500), 0, randf_range(-4500, 4500))
		if mg.bioma(p.x, p.z) != "lago":
			teletransportar(p, "a random spot")
			return


func _vaciar_bici() -> void:
	var b = mundo.bici_actual if mundo.bici_actual else mundo.bici
	if b:
		b.bateria = 0.0
		_aviso("Bike battery empty: now you pedal on your own")


## Para probar la bici fuera de la historia: aparece al lado del jugador, de pie y con batería.
func _poner_bici() -> void:
	var b = mundo.bici
	if b == null or not is_instance_valid(b):
		b = CharacterBody3D.new()
		b.set_script(load("res://scripts/3d/bici_3d.gd"))
		b.name = "bici_prueba_%d" % get_node("/root/Red").mi_id()  # (online: cada jugador, la suya)
		mundo.add_child(b)
		mundo.bici = b
	if mundo.bici_actual:
		mundo.bajar_de_bici()
	var j: Node3D = mundo.jugador
	var delante := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	b.global_position = j.global_position + delante * 1.5
	b.rotation = Vector3(0, j.mirando + PI / 2.0, 0)
	b.vel = Vector3.ZERO
	b.velocidad = 0.0
	b.bateria = 100.0
	if b.has_method("levantar"):
		b.levantar()
	_aviso("Bike next to you: walk up and press E")


func _ir_a_coche() -> void:
	var mejor: Node3D = null
	for c in get_tree().get_nodes_in_group("vehiculos"):
		if mejor == null or c.global_position.distance_to(mundo.jugador.global_position) < mejor.global_position.distance_to(mundo.jugador.global_position):
			mejor = c
	if mejor == null:
		_aviso("No cars nearby")
		return
	teletransportar(mejor.global_position + mejor.global_basis.x * 1.6, "a car")
	mundo.subir_al_coche(mejor)


## Pone un infectado a 9 m, para ver cómo fallan las luces al acercarse (luces de terror).
func _poner_infectado() -> void:
	var yo: Vector3 = mundo.jugador.global_position
	mundo.crear_enemigo(yo + Vector3(9.0, 0.0, 0.0))
	alternar()  # se cierra el menú para verlo
	_aviso("An infected is coming: watch the lights")

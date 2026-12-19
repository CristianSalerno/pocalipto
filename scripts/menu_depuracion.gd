extends CanvasLayer
## MENÚ DE DEPURACIÓN (F2, o la tecla º / ` de debajo de Esc): herramientas para probar el juego. El juego se para mientras está abierto.
##   - Materiales infinitos: hay 99 de cada cosa en la mochila y nada se gasta
##     (construir, fabricar, blindar, arreglar coches, comer...). La mochila no tiene límite.
##   - Inmortal: no pierdes salud ni pasas hambre, sed o cansancio.
##   - Teletransporte a los sitios del mapa (y en el mapa J, con el modo activado, un clic te lleva ahí).
## Flechas / W-S: elegir · E o Intro: usar · F2 o Esc: cerrar.

var mundo: Node
var abierto := false
var inmortal := false
var opciones: Array = []  # [texto, función]
var seleccion := 0
var panel: PanelContainer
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
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 6)
	panel.add_child(columna)
	var titulo := Label.new()
	titulo.text = "DEPURACIÓN  (F2 o º)"
	titulo.add_theme_font_size_override("font_size", 24)
	titulo.add_theme_color_override("font_color", Color(0.4, 1.0, 0.55))
	columna.add_child(titulo)
	lista = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 2)
	columna.add_child(lista)
	nota = Label.new()
	nota.add_theme_font_size_override("font_size", 14)
	nota.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	columna.add_child(nota)
	var ayuda := Label.new()
	ayuda.text = "Flechas: elegir  ·  E / Intro: usar  ·  F2, º o Esc: cerrar\nCon el modo activo, en el mapa (J) un clic te lleva a ese sitio."
	ayuda.add_theme_font_size_override("font_size", 13)
	ayuda.add_theme_color_override("font_color", Color(0.6, 0.7, 0.65))
	columna.add_child(ayuda)


func activo() -> bool:
	return mundo != null and (mundo.mochila.infinito or inmortal)


func _rehacer() -> void:
	opciones = [
		["Materiales infinitos y todos los objetos: " + ("SÍ" if mundo.mochila.infinito else "no"), _alternar_infinito],
		["Inmortal (sin daño, hambre, sed ni cansancio): " + ("SÍ" if inmortal else "no"), _alternar_inmortal],
		["Cámara nueva (muelle, mirar adelante, temblor): " + _si(mundo.camara_arriba.nueva), func(): _alternar_camara("nueva", "Cámara nueva")],
	]
	if mundo.camara_arriba.nueva:
		opciones += [
			["    · Zona muerta (no tiembla con pasitos): " + _si(mundo.camara_arriba.con_zona_muerta), func(): _alternar_camara("con_zona_muerta", "Zona muerta")],
			["    · Mirar adelante (ves hacia dónde vas): " + _si(mundo.camara_arriba.con_adelanto), func(): _alternar_camara("con_adelanto", "Mirar adelante")],
			["    · Muelle (arranca y frena suave): " + _si(mundo.camara_arriba.con_muelle), func(): _alternar_camara("con_muelle", "Muelle")],
			["    · Temblor con golpes y disparos: " + _si(mundo.camara_arriba.con_temblor), func(): _alternar_camara("con_temblor", "Temblor")],
			["    · Probar el temblor (golpe fuerte)", func(): _probar_temblor()],
			["    · Alejar al correr y zoom suave: " + _si(mundo.camara_arriba.con_alejar), func(): _alternar_camara("con_alejar", "Alejar al correr")],
			["    · Círculo transparente en árboles que tapan: " + _si(mundo.camara_arriba.con_corte), func(): _alternar_camara("con_corte", "Círculo transparente")],
			["    · Tejados que se desvanecen: " + _si(mundo.camara_arriba.con_fundido), func(): _alternar_camara("con_fundido", "Tejados que se desvanecen")],
			["    · Silueta de Guido a través de paredes: " + _si(mundo.camara_arriba.con_silueta), func(): _alternar_camara("con_silueta", "Silueta")],
			["    · Acercar dentro de casa: " + _si(mundo.camara_arriba.con_casa), func(): _alternar_camara("con_casa", "Acercar dentro de casa")],
			["    · Encuadrar a los infectados que te atacan: " + _si(mundo.camara_arriba.con_combate), func(): _alternar_camara("con_combate", "Encuadre de combate")],
			["    · Viaje suave al pulsar V: " + _si(mundo.camara_arriba.con_transicion), func(): _alternar_camara("con_transicion", "Viaje suave al pulsar V")],
		]
	opciones += [
		["Pasar 3 horas", func(): mundo.reloj.minutos += 180.0; _aviso("Son las " + mundo.reloj.texto())],
		["Ir a: tu casa (el barrio)", func(): teletransportar(mundo.refugio, "tu casa")],
		["Que empiece la lluvia ácida", func(): mundo.clima.cambiar_a("acida"); _aviso("Viene la lluvia ácida (tarda un poco en llegar)")],
		["Quitar la radiación (dosis a 0)", func(): mundo.supervivencia.sumar("radiacion", -100.0); _aviso("Radiación a 0")],
	]
	for zona in get_tree().get_nodes_in_group("zonas_radiactivas"):
		var z: Node3D = zona
		opciones.append(["Ir a: " + z.nombre().capitalize(), func(): teletransportar(z.global_position + Vector3(0, 0, 34.0), z.nombre().capitalize())])
	if mundo.fabrica:
		opciones.append(["Ir a: la fábrica", func(): teletransportar(mundo.fabrica.entrada(), "la fábrica")])
	for lugar in get_tree().get_nodes_in_group("lugares"):
		var l: Node3D = lugar
		opciones.append(["Ir a: " + l.nombre().capitalize(), func(): teletransportar(l.global_position + l.global_basis.z * 14.0, l.nombre().capitalize())])
	if mundo.mundo_grande:
		for b in ["bosque", "lago", "campo", "secarral"]:
			var bio: String = b
			opciones.append(["Ir a: el " + bio + " más cercano", func(): _ir_a_bioma(bio)])
		opciones.append(["Ir a: un sitio al azar (lejos)", _ir_al_azar])
	opciones.append(["Ir a: un coche (subir directamente)", _ir_a_coche])
	seleccion = clampi(seleccion, 0, opciones.size() - 1)  # la lista cambia de largo con la cámara
	for h in lista.get_children():
		lista.remove_child(h)
		h.queue_free()
	for i in opciones.size():
		var l := Label.new()
		l.text = opciones[i][0]
		l.add_theme_font_size_override("font_size", 17)
		lista.add_child(l)
	_marcar()


func _marcar() -> void:
	for i in lista.get_child_count():
		var l: Label = lista.get_child(i)
		var elegido := i == seleccion
		l.add_theme_color_override("font_color", Color(0.4, 1.0, 0.55) if elegido else Color(0.85, 0.88, 0.85))
		l.text = ("▶ " if elegido else "   ") + opciones[i][0]


func alternar() -> void:
	abierto = not abierto
	visible = abierto
	get_tree().paused = abierto
	if abierto:
		nota.text = ""
		_rehacer()


func _input(evento: InputEvent) -> void:
	if not (evento is InputEventKey and evento.pressed and not evento.echo):
		return
	var k: int = evento.keycode
	# F2 (en el Mac, fn + F2) o la tecla de arriba a la izquierda, debajo de Esc (º / `)
	var abrir: bool = k == KEY_F2 or evento.physical_keycode == KEY_QUOTELEFT or k == KEY_QUOTELEFT or evento.unicode in [186, 96, 170]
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
			var f: Callable = opciones[seleccion][1]
			f.call()
			if abierto:
				_rehacer()


func _aviso(texto: String) -> void:
	nota.text = texto
	mundo.mostrar_mensaje("[DEPURACIÓN] " + texto, 2.5)


func _alternar_infinito() -> void:
	mundo.mochila.infinito = not mundo.mochila.infinito
	if not mundo.mochila.infinito:
		# Al quitarlo, la mochila vuelve a lo normal: se queda con unos pocos de cada
		for nombre in mundo.mochila.contenido.keys():
			mundo.mochila.contenido[nombre] = mini(mundo.mochila.contenido[nombre], 5)
		mundo.mochila.cambiada.emit()
	_aviso("Materiales infinitos: " + ("activados" if mundo.mochila.infinito else "desactivados"))


func _si(valor: bool) -> String:
	return "SÍ" if valor else "no"


## Enciende o apaga una mejora de la cámara (ver scripts/3d/camara_3d.gd).
func _alternar_camara(propiedad: String, nombre: String) -> void:
	var c = mundo.camara_arriba
	c.set(propiedad, not c.get(propiedad))
	_aviso(nombre + ": " + ("activada" if c.get(propiedad) else "desactivada"))


func _probar_temblor() -> void:
	alternar()  # se cierra el menú para verlo
	mundo.camara_arriba.sacudir(0.7)


func _alternar_inmortal() -> void:
	inmortal = not inmortal
	_aviso("Inmortal: " + ("sí" if inmortal else "no"))


func _process(_delta: float) -> void:
	if inmortal and mundo and not mundo.supervivencia.esta_muerto:
		for barra in ["salud", "hambre", "sed", "energia"]:
			mundo.supervivencia.set(barra, mundo.supervivencia.MAXIMO)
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
	_aviso("Te has teletransportado" + (" a " + nombre if nombre != "" else "") + "  (%d, %d)" % [roundi(sitio.x), roundi(sitio.z)])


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
					teletransportar(orilla, "la orilla de un lago")
				else:
					teletransportar(p, "el " + tipo)
				return
	_aviso("No he encontrado " + tipo + " cerca")


func _ir_al_azar() -> void:
	var mg: Node = mundo.mundo_grande
	for i in 30:
		var p: Vector3 = mg.centro + Vector3(randf_range(-4500, 4500), 0, randf_range(-4500, 4500))
		if mg.bioma(p.x, p.z) != "lago":
			teletransportar(p, "un sitio al azar")
			return


func _ir_a_coche() -> void:
	var mejor: Node3D = null
	for c in get_tree().get_nodes_in_group("vehiculos"):
		if mejor == null or c.global_position.distance_to(mundo.jugador.global_position) < mejor.global_position.distance_to(mundo.jugador.global_position):
			mejor = c
	if mejor == null:
		_aviso("No hay coches cerca")
		return
	teletransportar(mejor.global_position + mejor.global_basis.x * 1.6, "un coche")
	mundo.subir_al_coche(mejor)

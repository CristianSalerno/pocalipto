extends SceneTree
## AJUSTAR EL CELULAR EN LA MANO CON BARRAS (pedido de Pablo): abre el juego con Guido mirando el celular
## y un panel de barras para mover, girar y agrandar el teléfono (y la mano) hasta que guste.
##   tools/pruebas_celular/ajustar_celular.sh primera     (primera persona, manos nuevas)
##   tools/pruebas_celular/ajustar_celular.sh tercera     (tercera persona)
## El botón "Guardar" escribe los números en _capturas_celular/ajuste_celular_<modo>.txt (y los copia):
## pasáselos a Claude para dejarlos fijos en el juego. El ratón queda libre (no hay que apuntar).

const CelularEnMano := preload("res://scripts/celular/celular_en_mano.gd")

var modo := "tercera"
var foto := ""
var n := 0
var mundo: Node = null
var listo := false
var valores := {}       # nombre -> float
var etiquetas := {}     # nombre -> Label
var camara: Camera3D
# primera persona
var _orig := {}         # nodo -> Transform3D original (en la pose)
var _cuerpo: Node3D
var _ancla: Node3D
var _mano: Node3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		modo = args[0]
	if args.size() >= 2:   # prueba: saca una foto y se cierra
		foto = args[1]
		root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 22 if modo == "linterna" else 14  # la linterna se ve de noche
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null or mundo.get("movil") == null:
		return false
	if n == 300:
		_preparar()
	# Sin infectados (ni los que hay ni los que aparezcan): que no molesten mientras se ajusta
	if n % 20 == 0:
		for z in mundo.get_tree().get_nodes_in_group("enemigos"):
			if not z.is_queued_for_deletion():
				z.queue_free()
	if listo:
		_aplicar()
	if foto != "" and n == 420:
		RenderingServer.frame_post_draw.connect(func():
			root.get_texture().get_image().save_png(foto)
			mundo.movil.pantalla_3d.get_texture().get_image().save_png(foto.replace(".png", "_pantalla.png"))
			quit(0), CONNECT_ONE_SHOT)
	return false


func _preparar() -> void:
	mundo.reloj.minutos_por_segundo = 0.0
	mundo.clima.fijo = true
	mundo.depuracion.inmortal = true
	mundo.raton_fp.process_mode = Node.PROCESS_MODE_DISABLED   # el ratón queda libre para las barras
	mundo.movil.alternar()
	if modo == "linterna" and not mundo.movil.luz_encendida:
		mundo.movil.alternar_luz()   # el celular con la linterna prendida
	var barras: Array
	if modo in ["primera", "linterna"]:
		mundo.cambiar_vista()
		var m: Node3D = mundo.manos_fp_nuevas
		if m == null:
			push_error("AJUSTAR: no hay manos nuevas (menú F2)")
			return
		var pose: Node3D = m.poses["Pose_Movil"]
		_cuerpo = pose.find_child("CuerpoMovil", false, false)
		_ancla = pose.find_child("Ancla_Movil", false, false)
		_mano = m.manos["Pose_Movil/Izq"]
		for nodo in [_cuerpo, _ancla]:
			_orig[nodo] = nodo.get_meta("original", nodo.transform)
		barras = [
			["Celular: izquierda / derecha (cm)", "cx", -10, 10, -7.5],
			["Celular: abajo / arriba (cm)", "cy", -10, 10, -1.5],
			["Celular: lejos / cerca (cm)", "cz", -10, 10, -5.0],
			["Celular: inclinar (grados)", "rx", -60, 60, -20.0],
			["Celular: girar (grados)", "ry", -60, 60, 0.0],
			["Celular: ladear (grados)", "rz", -60, 60, -1.5],
			["Celular: tamaño (%)", "tam", 50, 200, 166.0],
			["Mano: izquierda / derecha (cm)", "mx", -6, 6, -4.0],
			["Mano: abajo / arriba (cm)", "my", -6, 6, -2.0],
			["Mano: atrás / delante (cm)", "mz", -6, 6, -0.5],
			["Mano: inclinar (grados)", "mrx", -60, 60, -14.5],
			["Mano: girar (grados)", "mry", -60, 60, 32.0],
			["Mano: ladear (grados)", "mrz", -60, 60, 2.5],
			# Dedos: de la mano abierta (0) a la pose "telefono" cerrada (100). Pablo: estirados con un poco
			# de curva, asomando por el otro lado del celular
			["Dedos: nudillos (0 estirados · 100 cerrados)", "d0", 0, 100, 45],
			["Dedos: puntas (0 rectas · 100 dobladas)", "d1", 0, 100, 30],
			["Pulgar (0 abierto · 100 cerrado)", "pul", 0, 100, 100],
		]
	else:
		mundo.movil.visible = false   # solo el muñeco
		camara = Camera3D.new()
		mundo.add_child(camara)
		camara.current = true
		var C := CelularEnMano
		barras = [
			["Cámara: girar alrededor (grados)", "cam", -180, 180, 20],
			["Cámara: distancia (cm)", "dist", 50, 300, 170],
			["Cámara: altura (cm)", "alt", 80, 250, 150],
			["Mano: derecha / izquierda (cm)", "mx", -20, 40, C.MANO_LEYENDO.x * 100],
			["Mano: abajo / arriba (cm)", "my", -20, 50, C.MANO_LEYENDO.y * 100],
			["Mano: cerca / lejos del pecho (cm)", "mz", 15, 70, -C.MANO_LEYENDO.z * 100],
			["Manos nuevas · girar muñeca (grados)", "gm", -180, 180, C.GIRO_MUNECA],
			["Manos nuevas · celular izq/der en la mano (cm)", "ax", -10, 10, C.EN_AGARRE.x * 100],
			["Manos nuevas · celular abajo/arriba en la mano (cm)", "ay", -10, 10, C.EN_AGARRE.y * 100],
			["Manos nuevas · celular atrás/delante en la mano (cm)", "az", -10, 10, C.EN_AGARRE.z * 100],
			["Manos viejas · celular delante de la palma (cm)", "del", -10, 20, C.DELANTE_PALMA * 100],
			["Manos viejas · celular más arriba (cm)", "arr", -10, 20, C.ARRIBA_PALMA * 100],
			["Manos viejas · celular hacia las yemas (cm)", "dedos", -10, 15, C.HACIA_DEDOS * 100],
			["Manos viejas · de pie (0) / a los ojos (100)", "vert", 0, 100, C.VERTICAL * 100],
			["Celular: inclinar (grados)", "rx", -60, 60, C.GIRO.x],
			["Celular: girar (grados)", "ry", -60, 60, C.GIRO.y],
			["Celular: ladear (grados)", "rz", -60, 60, C.GIRO.z],
			["Celular: tamaño (%)", "tam", 40, 200, C.TAMANO * 100],
			["Cabeza: cuánto baja (grados)", "cab", 0, 70, -rad_to_deg(C.CABEZA_LEYENDO)],
		]
	_panel(barras)
	listo = true


func _panel(barras: Array) -> void:
	var capa := CanvasLayer.new()
	capa.layer = 120
	capa.visible = OS.get_environment("POCALIPTO_SOLO_VER") == ""  # solo mirar: sin las barras
	root.add_child(capa)
	var fondo := PanelContainer.new()
	fondo.position = Vector2(8, 60)
	capa.add_child(fondo)
	var rueda := ScrollContainer.new()   # si no entran todas, se baja con la rueda del ratón
	var alto: float = root.get_visible_rect().size.y - 90.0
	rueda.custom_minimum_size = Vector2(300, alto)
	rueda.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fondo.add_child(rueda)
	var caja := VBoxContainer.new()
	caja.custom_minimum_size = Vector2(285, 0)
	caja.add_theme_constant_override("separation", 0)
	rueda.add_child(caja)
	var titulo := Label.new()
	titulo.text = "Celular en la mano (%s)" % modo
	caja.add_child(titulo)
	# Arranca con lo último guardado (la linterna, si no tiene nada suyo, parte de la primera persona)
	var previos := _leer(modo)
	if previos.is_empty() and modo == "linterna":
		previos = _leer("primera")
	for b in barras:
		if previos.has(b[1]):
			b[4] = previos[b[1]]
	for b in barras:
		var nombre: String = b[1]
		var et := Label.new()
		et.add_theme_font_size_override("font_size", 12)
		caja.add_child(et)
		etiquetas[nombre] = [et, b[0]]
		var barra := HSlider.new()
		barra.min_value = b[2]
		barra.max_value = b[3]
		barra.step = 0.5
		barra.value = b[4]
		barra.custom_minimum_size = Vector2(280, 14)
		barra.focus_mode = Control.FOCUS_NONE
		caja.add_child(barra)
		valores[nombre] = float(b[4])
		barra.value_changed.connect(func(v: float): valores[nombre] = v; _rotular(nombre); _escribir())
		_rotular(nombre)
	var fila := HBoxContainer.new()
	caja.add_child(fila)
	var guardar := Button.new()
	guardar.text = "Guardar"
	guardar.focus_mode = Control.FOCUS_NONE
	guardar.pressed.connect(_guardar)
	fila.add_child(guardar)
	var aviso := Label.new()
	aviso.name = "Aviso"
	fila.add_child(aviso)


func _rotular(nombre: String) -> void:
	var e: Array = etiquetas[nombre]
	(e[0] as Label).text = "%s: %.1f" % [e[1], valores[nombre]]


func _v(nombre: String) -> float:
	return float(valores.get(nombre, 0.0))


func _aplicar() -> void:
	if foto == "" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if modo in ["primera", "linterna"]:
		_aplicar_primera()
	else:
		_aplicar_tercera()


func _aplicar_primera() -> void:
	if _cuerpo == null:
		return
	var giro := Basis.from_euler(Vector3(deg_to_rad(_v("rx")), deg_to_rad(_v("ry")), deg_to_rad(_v("rz"))))
	var cambio := Transform3D(Basis(), Vector3(_v("cx"), _v("cy"), _v("cz")) * 0.01)
	var o: Transform3D = _orig[_cuerpo]
	var dentro := Transform3D(giro * Basis.from_scale(Vector3.ONE * _v("tam") * 0.01), Vector3.ZERO)
	var cuerpo := cambio * o * dentro
	_cuerpo.transform = cuerpo
	_ancla.transform = cambio * o * dentro * o.affine_inverse() * (_orig[_ancla] as Transform3D)
	# La mano sigue al celular (con su propio corrimiento)
	var pose: Node3D = _cuerpo.get_parent()
	var limpio := Transform3D(cuerpo.basis.orthonormalized(), cuerpo.origin)
	var giro_m := Basis.from_euler(Vector3(deg_to_rad(_v("mrx")), deg_to_rad(_v("mry")), deg_to_rad(_v("mrz"))))
	var en_celular := Transform3D(giro_m, Vector3(_v("mx"), _v("my"), _v("mz")) * 0.01)
	var m: Node3D = mundo.manos_fp_nuevas
	var codo: Vector3 = m.global_transform * (m.CODOS["Pose_Movil"]["Izq"] as Vector3)
	_mano.colocar_agarre(pose.global_transform * limpio * en_celular, codo)
	_dedos(_mano)


## Mezcla, hueso por hueso, la mano abierta con la pose del teléfono (barras de los dedos).
func _dedos(brazo: Node3D) -> void:
	var abierta: Dictionary = brazo._poses["abierta"]
	var cerrada: Dictionary = brazo._poses["telefono"]
	for h in cerrada:
		var k := -1.0
		if h.begins_with("Pulgar"):
			k = _v("pul")
		elif h.ends_with("0") or h.ends_with("1"):
			k = _v("d0")
		elif h.ends_with("2") or h.ends_with("3"):
			k = _v("d1")
		if k < 0.0 or not abierta.has(h):
			continue
		var q: Quaternion = (abierta[h] as Quaternion).slerp(cerrada[h], k * 0.01)
		brazo.esqueleto.set_bone_pose_rotation(brazo._indice[h], q)


func _aplicar_tercera() -> void:
	CelularEnMano.MANO_LEYENDO = Vector3(_v("mx"), _v("my"), -_v("mz")) * 0.01
	CelularEnMano.GIRO_MUNECA = _v("gm")
	CelularEnMano.EN_AGARRE = Vector3(_v("ax"), _v("ay"), _v("az")) * 0.01
	CelularEnMano.DELANTE_PALMA = _v("del") * 0.01
	CelularEnMano.ARRIBA_PALMA = _v("arr") * 0.01
	CelularEnMano.HACIA_DEDOS = _v("dedos") * 0.01
	CelularEnMano.VERTICAL = _v("vert") * 0.01
	CelularEnMano.GIRO = Vector3(_v("rx"), _v("ry"), _v("rz"))
	CelularEnMano.TAMANO = _v("tam") * 0.01
	CelularEnMano.CABEZA_LEYENDO = -deg_to_rad(_v("cab"))
	var j: Node3D = mundo.jugador
	var a: float = j.mirando + deg_to_rad(_v("cam"))
	var delante := Vector3(-sin(a), 0, -cos(a))
	var p := j.global_position
	camara.global_position = p + delante * _v("dist") * 0.01 + Vector3(0, _v("alt") * 0.01, 0)
	camara.look_at(p + Vector3(0, 1.35, 0))
	camara.fov = 40.0


## Lee los números guardados de un modo ({} si no hay archivo).
func _leer(cual: String) -> Dictionary:
	var r := {}
	var f := FileAccess.open("res://_capturas_celular/ajuste_celular_%s.txt" % cual, FileAccess.READ)
	if f == null:
		return r
	for linea in f.get_as_text().split("\n"):
		var partes := linea.split(" = ")
		if partes.size() == 2:
			r[partes[0].strip_edges()] = float(partes[1])
	return r


## Escribe los números en el archivo (se llama sola al mover cualquier barra: no se pierde nada al cerrar).
func _escribir() -> String:
	var texto := "Ajuste del celular (%s persona)\n" % modo
	for k in valores:
		texto += "%s = %.1f\n" % [k, valores[k]]
	var archivo := "res://_capturas_celular/ajuste_celular_%s.txt" % modo
	var f := FileAccess.open(archivo, FileAccess.WRITE)
	if f:
		f.store_string(texto)
		f.close()
	return texto


func _guardar() -> void:
	var texto := _escribir()
	DisplayServer.clipboard_set(texto)
	print(texto)
	var aviso := root.find_child("Aviso", true, false) as Label
	if aviso:
		aviso.text = "  guardado (y copiado)"

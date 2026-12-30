extends SceneTree
## Comprobación corta de "mojado_pesa" (kilos, frío, equipo, guardado) y, con una carpeta, fotos del HUD y del inventario:
##   godot --headless --path . --fixed-fps 30 -s res://tools/pruebas_agua/prueba_empapado.gd
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/pruebas_agua/prueba_empapado.gd -- <carpeta> [sin3d]

const Objetos = preload("res://datos/objetos.gd")
var mundo: Node
var fallos := 0


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var aj: Node = root.get_node("Ajustes")
	aj.mapa_aleatorio = false
	aj.intro = false
	aj.hora_inicio = 13
	if OS.get_cmdline_user_args().has("sin3d"):  # con la placa ocupada: solo HUD e inventario
		root.disable_3d = true
		aj.ahorro["precalentar"] = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_todo.call_deferred()


func espera(n: int) -> void:
	for i in n:
		await process_frame


func mira(que: String, bien: bool) -> void:
	fallos += 0 if bien else 1
	print("OK   " if bien else "MAL  ", que)


func foto(carpeta: String, nombre: String) -> void:
	root.get_node("Ajustes")._texto_fps.visible = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])


func _todo() -> void:
	var args := OS.get_cmdline_user_args()
	while current_scene == null or current_scene.get("jugador") == null or current_scene.get("arsenal") == null:
		await espera(5)
	mundo = current_scene
	await espera(90)
	root.size = Vector2i(1280, 720)
	var fisica: Node = root.get_node("Fisica")
	var s: Node = mundo.supervivencia
	var e: Node = mundo.modulo("empapado")
	var frio: Node = mundo.modulo("frio")
	var j: Node = mundo.jugador
	var m: Node = mundo.mochila
	mundo.clima.poner("despejado", 1.0e9)
	mundo.reloj.minutos_por_segundo = 0.0
	for tipo in ["telogreika", "acolchado", "valenki", "ushanka", "traje_plomo", "balas_pistola"]:
		m.contenido[Objetos.OBJETOS[tipo]["nombre"]] = 12 if tipo == "balas_pistola" else 1
	for tipo in ["telogreika", "acolchado", "valenki", "ushanka"]:
		frio.ropero.usar_callado(tipo)
	await espera(30)
	var seco: float = m.peso_total()
	var correr: float = j.vel_correr()
	mira("seco no pesa ni frena (%.1f kg)" % seco, e.kilos == 0.0 and not j.efectos.has("mojado"))
	s.mojado = 1.0
	s.altura_mojado = 0.5
	j.agua_comp.mojar_mochila()
	mundo.movil.humedad = 1.0
	e._contar()
	print("     hasta la rodilla: +%.2f kg" % e.kilos)
	s.altura_mojado = 2.0
	s.mojado = 0.99
	e._antes = 0.0
	e._sin_mirar = true
	e._contar()
	frio._medir()
	print("     entero, ropa de invierno: +%.2f kg, correr %.2f -> %.2f, %s, recupera %.2f, frío -%.1f°, pies %.2f" % [e.kilos, correr, j.vel_correr(), j.efectos["mojado"], s.recupera_mojado, frio.frio_mojado, e.ruido_pies()])
	mira("el agua pesa en la mochila", absf(m.peso_total() - seco - e.kilos) < 0.01 and e.kilos > 5.0)
	mira("nada se cae por mojarse", m.sobrante(maxf(seco, 1.0), 99).is_empty())
	if args.size() > 0:
		await espera(50)
		await foto(args[0], "empapado_hud")
		mundo.reloj.minutos_por_segundo = 2.0
		await espera(75)
		await foto(args[0], "empapado_secando")
		mundo.reloj.minutos_por_segundo = 0.0
		mundo.ventana_inventario.alternar()
		await espera(40)
		var n: Node = mundo.ventana_inventario._la
		n.elegida = "s:" + String(n.fachada.ranura_de("telogreika"))
		n._refrescar()
		await espera(30)
		await foto(args[0], "empapado_ficha")
		n.ir_a("STATUS")
		await espera(30)
		await foto(args[0], "empapado_status")
	else:
		var d: Dictionary = JSON.parse_string(JSON.stringify(e.guardar()))
		var antes: float = e.kilos
		e._agua.clear()
		e.cargar(d)
		e._contar()
		mira("guardar y cargar conserva el agua", absf(e.kilos - antes) < 0.05 and e.polvora > 0.9)
		e._agua.clear()
		e.cargar({})
		e._contar()
		mira("partida vieja, ya mojado: la ropa aparece mojada (%.2f kg)" % e.kilos, absf(e.kilos - antes) < 0.05)
		e.polvora = 1.0
		var clics := 0
		for i in 2000:
			clics += 1 if e.falla_tiro() else 0
		print("     tiros que fallan con la pólvora mojada: %.1f %%" % (clics / 20.0))
		# sacarse la telogreika mojada
		frio.ropero.usar_callado("telogreika")
		await espera(20)
		frio._medir()
		print("     sin la telogreika: frío -%.1f°, agua total %.2f kg (de la telogreika %.2f), se seca x%.2f" % [frio.frio_mojado, e.kilos, e.agua_de("telogreika"), e.factor_secado()])
		mira("la prenda sacada sigue mojada y pesa", e.agua_de("telogreika") > 2.0)
		frio.ropero.usar_callado("traje_plomo")
		await espera(20)
		mira("el traje de plomo para la lluvia (pasa %.2f)" % e.deja_pasar_lluvia(), e.deja_pasar_lluvia() < 0.3)
		# secarse: tiempo real del juego
		mundo.reloj.minutos_por_segundo = 2.0
		var cuadros := 0
		while (s.mojado > 0.0 or e.polvora > 0.0 or e.kilos > 0.0) and cuadros < 9000:
			await espera(30)
			cuadros += 30
			if cuadros % 600 == 0:
				print("     %d s: mojado %.2f, %.2f kg, pólvora %.2f, %s" % [cuadros / 30, s.mojado, e.kilos, e.polvora, e._nombre()])
		s.recuperar_energia(0.01)
		mira("seco: todo vuelve a la normalidad (%d s)" % (cuadros / 30), e.kilos == 0.0 and m.agua == 0.0 and not j.efectos.has("mojado") and s.recupera_mojado == 1.0)
		s.mojado = 0.8
		e._contar()
		fisica.poner("mojado_pesa", false)
		await espera(30)
		frio._medir()
		mira("apagado: como antes", m.agua == 0.0 and s.recupera_mojado < 0.0 and not j.efectos.has("mojado") and j.agua_comp.empapado == null and absf(frio.frio_mojado - s.mojado * 12.0) < 0.1)
		fisica.poner("mojado_pesa", true)
	print("FALLOS ", fallos)
	quit(fallos)

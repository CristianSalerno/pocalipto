extends "res://tools/pruebas_tiro/caso.gd"
## UN CARGADOR CONTRA UNA PARED con cada arma: de cadera y apuntando, en primera y en tercera persona. Todos los tiros
## caen dentro de la cruz dibujada y no todos en el mismo punto. También: el clic guardado, el cañón tapado, por dónde
## salen las vainas, los sonidos de la recarga y lo que ven los demás en línea.
##   tools/pruebas_tiro/correr.sh cargador
const ArmasAnim := preload("res://datos/armas_animacion.gd")
var m: Node3D
var d: Node
var pared: StaticBody3D


func todo() -> void:
	m = arbol.current_scene
	d = m.disparos
	for grupo in ["supervivientes", "enemigos"]:
		for x in arbol.get_nodes_in_group(grupo):
			x.queue_free()
	m.reloj.minutos_por_segundo = 0.0
	m.set_physics_process(false)
	await cuadros(3)
	m.jugador.global_position = _llano(m)
	mirando(0.0)
	pared = hacer_pared(Vector3(0, 2, -9), Vector3(14, 12, 0.3))
	await cuadros(4)
	for fp in [true, false]:
		if m.primera_persona != fp:
			m.cambiar_vista()
		for clave in d.LAS_CUATRO:
			await sacar(clave)
			for apunta in [false, true]:
				await un_cargador(clave, fp, apunta)
	m.arsenal.manejo.forzar_mira = false
	m.arsenal.muneco.forzar_mira = false
	await memoria()
	await tapado()
	await vainas()
	sonidos()
	await en_linea()
	print("PRUEBA FIN: %d mal" % mal)
	arbol.quit(1 if mal else 0)


func mirando(a: float) -> void:
	m.jugador.mirando = a
	m.jugador.modelo.rotation.y = a
	m.mirada_vertical = 0.0


func hacer_pared(donde: Vector3, mide: Vector3) -> StaticBody3D:
	var c := StaticBody3D.new()
	c.collision_layer = 1
	c.add_to_group("campo_de_tiro")
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = mide
	f.shape = b
	c.add_child(f)
	m.add_child(c)
	c.global_position = m.jugador.global_position + donde
	return c


## Nada que ataque al jugador en medio de la prueba; si la mira falta, dice por qué.
func despejar() -> void:
	for grupo in ["enemigos", "animales", "supervivientes"]:
		for x in arbol.get_nodes_in_group(grupo):
			x.queue_free()
	m.supervivencia.salud = 100.0
	campo_libre(m, m.jugador.global_position)
	if not d.cruz.toca():
		print("PRUEBA       sin mira: pistola %s, muerto %s, ventana %s, obra %s, móvil %s, diálogos %s" % [m.lleva_pistola,
			m.supervivencia.esta_muerto, m.ventana_inventario.abierta, m.construccion.activo, m.movil.abierto, arbol.get_nodes_in_group("dialogo_abierto")])


func sacar(clave: String) -> void:
	if clave == "pistola":
		m.arsenal.guardar_arma(true)
		if not m.lleva_pistola:
			m.alternar_pistola()
	else:
		m.arsenal.equipar(clave, true)
	if d.arma.clave != clave:
		d.poner_arma(clave)
	await arbol.create_timer(0.5).timeout


func un_cargador(clave: String, fp: bool, apunta: bool) -> void:
	m.arsenal.manejo.forzar_mira = apunta
	m.arsenal.muneco.forzar_mira = apunta
	mirando(0.0)
	d.arma.recargando = 0.0
	d.arma.balas = int(d.arma.d["cargador"])
	d.arma.calor = 0.0
	despejar()
	await arbol.create_timer(0.7).timeout
	mirando(0.0)
	await arbol.process_frame
	await arbol.process_frame
	var primero: float = d.grados
	var tiros := 0
	var fuera := 0
	var fuera_px := 0
	var peor := 0.0
	var tope_px := 0.0
	var puntos: Array[Vector3] = []
	var cam: Camera3D = m.camara if fp else m.get_viewport().get_camera_3d()
	for i in 6000:
		if d.arma.balas <= 0:
			break
		if d.arma.espera <= 0.0:
			var radio: float = d.cruz.radio()
			var centro: Vector3 = d.mira["punto"]
			if d.gatillo():
				tiros += 1
				var mide: float = float(d.ultimo["desvio"]) + d.abanico()
				for f in d.ultimo["fines"]:
					var g := rad_to_deg((d.ultimo["derecho"] as Vector3).angle_to(f - d.ultimo["desde"]))
					peor = maxf(peor, g / mide)
					fuera += 1 if g > mide + 0.02 else 0
					puntos.append(f)
					var px := cam.unproject_position(f).distance_to(cam.get_viewport().get_visible_rect().size * 0.5 if fp else cam.unproject_position(centro))
					tope_px = maxf(tope_px, radio)
					fuera_px += 1 if px > radio + 1.0 else 0
		await arbol.process_frame
	var junto := 0.0
	for a in puntos:
		for b in puntos:
			junto = maxf(junto, a.distance_to(b))
	ok(tiros == int(d.arma.d["cargador"]) and fuera == 0 and fuera_px == 0 and junto > 0.004,
		"%s · %s · %s: %d tiros, %d puntos, %d fuera del ángulo, %d fuera de la cruz (hueco hasta %.0f px); el más abierto al %d %%; empieza en %.2f°, acaba en %.2f°; repartidos en %.2f m" % [
		clave, "primera" if fp else "tercera", "apuntando" if apunta else "cadera", tiros, puntos.size(), fuera, fuera_px, tope_px, peor * 100, primero, d.grados, junto])
	await arbol.create_timer(0.7).timeout
	ok(d.grados < primero + 0.05, "%s: al soltar vuelve a %.2f°" % [clave, d.grados])


## Un clic 0,1 s antes de poder tirar sale solo; uno muy temprano, no.
func memoria() -> void:
	if not m.primera_persona:
		m.cambiar_vista()
	await sacar("pistola")
	for caso in [[0.1, 1], [0.3, 0]]:
		d.arma.balas = 8
		d.arma.recargando = 0.0
		d.arma.espera = caso[0]
		var antes: int = d.arma.tiros
		var ya: bool = d.gatillo()
		for i in 60:
			await arbol.process_frame
		ok(not ya and d.arma.tiros - antes == caso[1], "clic %.2f s antes de tiempo: %d tiro" % [caso[0], d.arma.tiros - antes])
	d.arma.espera = 0.0
	var t: int = d.arma.tiros
	d.gatillo()
	ok(d.arma.tiros == t + 1, "el tiro sale en el mismo fotograma del clic")


## Una pared baja que tapa el cañón pero no los ojos: el tiro pega en ella y la cruz lo dice.
func tapado() -> void:
	await sacar("asalto")
	mirando(0.0)
	d.arma.balas = 30
	for i in 40:
		await arbol.process_frame
	ok(not d.mira["tapado"], "sin nada delante no hay marca de tapado (a %.1f m)" % d.mira["lejos"])
	var ojo: Vector3 = m.camara.global_position - m.jugador.global_position
	var muro := hacer_pared(Vector3(0, (ojo.y - 0.03) * 0.5, -1.6), Vector3(3, ojo.y - 0.03, 0.2))
	await cuadros(4)
	for i in 20:
		await arbol.process_frame
	ok(d.mira["tapado"] and float(d.mira["lejos"]) < 2.2, "muro bajo: tapado %s, la mira a %.2f m" % [d.mira["tapado"], d.mira["lejos"]])
	d.arma.espera = 0.0
	d.gatillo()
	ok(absf((d.ultimo["fines"][0] as Vector3).z - (m.jugador.global_position.z - 1.5)) < 0.12, "y la bala pega en el muro: %s" % [d.ultimo["fines"][0] - m.jugador.global_position])
	muro.queue_free()
	await cuadros(3)


func vainas() -> void:
	for fp in [true, false]:
		if m.primera_persona != fp:
			m.cambiar_vista()
		for clave in d.LAS_CUATRO:
			await sacar(clave)
			mirando(0.0)
			await cuadros(2)
			var e: Vector3 = d._expulsion(Vector3.FORWARD) - m.jugador.global_position
			var b: Vector3 = d._boca() - m.jugador.global_position
			var c = d.efectos.casquillos
			d.efectos.casquillo(d.arma.d, d._expulsion(Vector3.FORWARD), Vector3.FORWARD, 0.0, Vector3.ZERO)
			var v: Dictionary = c._vivas[-1]
			ok(e.z > b.z + 0.05 and e.distance_to(b) < 0.85 and v["vel"].x > 0.4 and v["vel"].z > 0.3,
				"%s %s: la vaina sale de %s (la boca está en %s) a %s m/s" % [clave, "primera" if fp else "tercera", e.snappedf(0.01), b.snappedf(0.01), v["vel"].snappedf(0.1)])


func sonidos() -> void:
	for clave in d.LAS_CUATRO:
		var faltan := []
		for ev in _eventos(ArmasAnim.ARMAS[clave]):
			if not SonidoVivo.arma_evento(clave, ev, Vector3.ZERO, -60.0):
				faltan.append(ev)
		ok(faltan.is_empty(), "%s: suena cada paso de la recarga %s" % [clave, "" if faltan.is_empty() else "menos %s" % [faltan]])


func _eventos(x: Variant) -> Array:
	var sale := []
	if x is Dictionary:
		for k in x:
			if k == "eventos":
				for ev in x[k]:
					if ev[1] != "lista" and ev[1] not in sale:
						sale.append(ev[1])
			else:
				for ev in _eventos(x[k]):
					if ev not in sale:
						sale.append(ev)
	return sale


## Lo que hace la otra copia con los puntos que manda el que tira, y el muñeco ajeno apuntando y recargando.
func en_linea() -> void:
	var boca: Vector3 = m.jugador.global_position + Vector3(0, 1.4, -0.5)
	var fines: PackedVector3Array = []
	for i in 9:
		fines.append(m.jugador.global_position + Vector3(-1.0 + i * 0.25, 1.5, -8.85))
	d.tiro_ajeno("doscanos", boca, fines)
	await cuadros(2)
	ok(true, "nueve perdigones ajenos sin errores")
	var AR = load("res://scripts/red/armas_ajenas.gd")
	ok(not "_pistola" in AR.get_script_method_list().map(func(x): return x["name"]), "ya no queda la pistola de cajas")

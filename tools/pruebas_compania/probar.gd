extends SceneTree
## Prueba del mundo nuevo en compañía: dos copias del juego en este ordenador (la lanza probar.sh).
##   -- host|cliente  armas|animales|limosna|planta|tiros|entrar|corte|corte_final|corte_ataque|botes|botin|cargar  <carpeta para las señales y las fotos>
## Los dos guiones se esperan con archivos vacíos ("señales"). Cada uno escribe "ok" o "FALLA".

var rol := "host"
var parte := "armas"
var carpeta := ""
var n := 0
var _intento := 0.0
var _conectando := false
var _empezo := false
var _fin := false
var m: Node3D
var red: Node
var j: Node3D


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	rol = a[0]
	parte = a[1]
	carpeta = a[2]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 12
	ajustes.decretos_ganados = []
	ajustes.personaje = {"nombre": "Host" if rol == "host" else "Guest"}
	if parte == "planta" and rol == "host":
		ajustes.decreto = "estajanov"
	if parte == "cargar" and rol == "host":
		ajustes.cargar_partida = true


func _process(delta: float) -> bool:
	n += 1
	if _empezo:
		return _fin
	red = root.get_node("Red")
	if rol == "host" and n == 2:
		var error: String = red.crear()
		if error != "":
			ok(false, "crear la partida: " + error)
			return true
		change_scene_to_file("res://escenas/mundo_3d.tscn")
	if rol == "cliente" and (current_scene == null or not current_scene.has_method("cambiar_movil")):
		if parte == "entrar" and not FileAccess.file_exists(carpeta + "/senal_empezada"):
			return false  # se entra con la partida ya en marcha
		_intento -= delta
		if not _conectando and _intento <= 0.0:
			_intento = 1.0
			_conectando = true
			red.fallo.connect(func(_m): _conectando = false, CONNECT_ONE_SHOT)
			red.conectado.connect(func(): change_scene_to_file("res://escenas/mundo_3d.tscn"), CONNECT_ONE_SHOT)
			if red.unirse(red.codigo_de("127.0.0.1", int(OS.get_environment("POCALIPTO_PUERTO")) if OS.has_environment("POCALIPTO_PUERTO") else red.PUERTO)) != "":
				_conectando = false
		return false
	m = current_scene as Node3D
	if m == null or m.get("jugador") == null or m.get("movil") == null or red.mundo == null:
		return false
	j = m.jugador
	_empezo = true
	_guion()
	return false


func _guion() -> void:
	m.depuracion.inmortal = true
	await q(1.0)
	if parte == "entrar" and rol == "host":
		await entrar_antes()
		dar("empezada")
	dar("listo_" + rol)
	await senal("listo_" + ("cliente" if rol == "host" else "host"), 40.0)
	await hasta(func(): return not red.remotos.is_empty(), 15.0)
	ok(not red.remotos.is_empty(), "nos vemos (a los %d s)" % (Time.get_ticks_msec() / 1000))
	if red.remotos.is_empty():
		_fin = true
		return
	if rol == "cliente":
		j.global_position = otro().global_position + Vector3(2.5, 0.2, 0)
	await q(1.5)
	await call(parte + "_" + rol)
	if parte.begins_with("corte"):  # (el otro ya no está)
		print("[%s] FIN" % rol)
		_fin = true
		return
	dar("fin_" + rol)
	await senal("fin_" + ("cliente" if rol == "host" else "host"), 20.0)
	await q(0.5)
	print("[%s] FIN" % rol)
	_fin = true


# ---------------------------------------------------------------- ayudas

func ok(si: bool, que: String) -> void:
	print("[%s] %s %s" % [rol, "  ok   " if si else "  FALLA", que])


func q(s: float) -> void:
	await create_timer(s).timeout


func dar(cual: String) -> void:
	FileAccess.open(carpeta + "/senal_" + cual, FileAccess.WRITE).close()


func senal(cual: String, s := 12.0) -> void:
	if not await hasta(func(): return FileAccess.file_exists(carpeta + "/senal_" + cual), s):
		ok(false, "no llegó la señal " + cual)


func hasta(f: Callable, s := 6.0) -> bool:
	var fin := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < fin:
		if f.call():
			return true
		await process_frame
	return bool(f.call())


func otro() -> Node3D:
	return red.remotos.values()[0]


func delante(d: float) -> Vector3:
	return j.global_position + Vector3(0, 0, -d)


func cuantos(tipo: String) -> int:
	return m.mochila.cantidad(m.OBJETOS[tipo]["nombre"])


func foto(cual: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(carpeta + "/" + cual + ".jpg", 0.88)


# ---------------------------------------------------------------- armas

func armas_cliente() -> void:
	m.recoger("comisaria", 1)
	m.arsenal.equipar("comisaria" if m.arsenal.tiene("comisaria") else "pistola")
	print("[cliente] arma ", m.arsenal.en_mano)
	m.disparos.arma.balas = 8
	dar("armado")
	await senal("visto_arma")
	for i in 4:
		m.disparos.arma.espera = 0.0
		ok(m.disparos.gatillo(), "tiro %d" % (i + 1))
		await q(0.5)
	dar("disparado")
	await senal("blanco")
	var e: Node3D = null
	await hasta(func(): return not red.zombis.is_empty(), 5.0)
	for z in red.zombis.values():
		if is_instance_valid(z) and (e == null or z.global_position.distance_to(j.global_position) < e.global_position.distance_to(j.global_position)):
			e = z
	ok(e != null, "veo al infectado del anfitrión")
	m.recoger("botella", 1)
	if e:
		var de := j.global_position + Vector3(0, 1.5, 0)
		var a := e.global_position - de
		var v := Vector3(a.x / 0.7, a.y / 0.7 + 0.5 * 9.8 * 0.7, a.z / 0.7)
		m.arsenal.botellas.tirar(de, v)
		red.extra.botella_tirada(de, v)
	ok(await hasta(func(): return _charco().is_finite(), 5.0), "mi botella arde aquí")
	if _charco().is_finite():
		print("[cliente] charco en ", _charco())
	await q(2.0)
	dar("tirada")


## Un sitio a esa distancia de alguien sin nada en medio (el mapa cambia de una vez a otra).
func claro(de: Node3D, d: float) -> Vector3:
	var esp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	for i in 24:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0)
		var libre := true
		for lado in [-0.4, 0.0, 0.4]:
			for alto in [0.4, 1.0, 1.7]:
				var a: Vector3 = de.global_position + dir.cross(Vector3.UP) * lado + Vector3(0, alto, 0)
				libre = libre and esp.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + dir * (d + 0.6), 1 | 16, [de.get_rid()])).is_empty()
		if libre:
			return de.global_position + dir * d
	print("[%s] AVISO: no hay sitio libre" % rol)
	return de.global_position + Vector3(0, 0, d)


func _charco() -> Vector3:
	for c in m.arsenal.botellas._charcos:
		if c["queda"] > 0.0:
			return c["nodo"].global_position
	return Vector3.INF


func armas_host() -> void:
	await senal("armado")
	var r := otro()
	ok(await hasta(func(): return r.armas != null and r.armas.arma != ""), "veo su arma: " + (r.armas.arma if r.armas else "nada"))
	dar("visto_arma")
	var tiros := [0]
	var antes := 0.0
	var fin := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < fin and not FileAccess.file_exists(carpeta + "/senal_disparado"):
		if r.armas._tiro > antes + 0.05:
			tiros[0] += 1
			if tiros[0] == 2:
				await foto("armas_tiro")
		antes = r.armas._tiro
		await process_frame
	ok(tiros[0] == 4, "vi sus tiros: %d de 4" % tiros[0])
	var e: Node3D = m.crear_enemigo(claro(r, 5.0))
	e.set_physics_process(false)
	var vida: float = e.salud
	await q(1.0)
	dar("blanco")
	ok(await hasta(func(): return _charco().is_finite(), 8.0), "su botella arde aquí")
	print("[host] charco en ", _charco())
	await q(0.4)
	await foto("armas_fuego")
	await senal("tirada")
	ok(not is_instance_valid(e) or e.salud < vida, "el fuego quema al infectado: %s de %s" % [e.salud if is_instance_valid(e) else 0.0, vida])


# ---------------------------------------------------------------- animales

func animales_host() -> void:
	var mod = m.modulo("animales")
	var r := otro()
	var p := j.global_position
	var c: Node3D = mod.crear("ciervo", p + Vector3(4, 0, -7), 0.6)
	var v: Node3D = mod.crear("vaca", p + Vector3(-3, 0, -6), 1.2)
	var x: Node3D = mod.crear("jabali", p + Vector3(1, 0, -5), 1.2)
	mod.salvajes.append_array([c, v, x])
	await q(1.0)
	ok(c.red_id > 0 and v.red_id > 0, "los cuento: %d y %d" % [c.red_id, v.red_id])
	x.morir()
	await q(1.0)
	dar("animales")
	await senal("medido")
	print("[host] ciervo en ", c.global_position)
	var vida: float = v.vida
	dar("ahi")
	ok(await hasta(func(): return not is_instance_valid(v) or v.vida < vida, 6.0), "el invitado golpeó a la vaca")
	await senal("carne")
	await q(0.5)
	ok(not is_instance_valid(x) or x.is_queued_for_deletion(), "el jabalí ya no está")
	ok(cuantos("carne_cruda") == 0, "a mí no me tocó su carne")
	await senal("perro", 10.0)
	var perros := []
	for d in red.extra.animales.ajenos.values():
		perros.append_array(d.values())
	ok(await hasta(func(): return _dobles().any(func(a): return a.es_mascota), 5.0), "veo al perro del invitado")
	for a in _dobles():
		if a.es_mascota:
			print("[host] perro ", a.nombre, " a ", a.global_position.distance_to(r.global_position), " m de su dueño")
	await foto("perro_invitado")
	var mas = m.modulo("mascota")
	mas.adoptar(mas._crear({"especie": "perro_laika", "pelaje": 0, "nombre": "Laika"}, j.global_position + Vector3(1, 0, 1), 0.0), "Laika")
	dar("mi_perro")
	await senal("visto_perro")


func _dobles() -> Array:
	var l := []
	for d in red.extra.animales.ajenos.values():
		for a in d.values():
			if is_instance_valid(a):
				l.append(a)
	return l


func _doble(especie: String) -> Node3D:
	var mejor: Node3D = null
	for a in _dobles():
		if a.especie == especie and (mejor == null or a.global_position.distance_to(j.global_position) < mejor.global_position.distance_to(j.global_position)):
			mejor = a
	return mejor


func animales_cliente() -> void:
	await senal("animales")
	ok(await hasta(func(): return _doble("ciervo") != null and _doble("vaca") != null, 5.0), "veo %d animales del anfitrión" % _dobles().size())
	var c := _doble("ciervo")
	if c:
		var de := c.global_position
		await foto("animales")
		await q(2.0)
		ok(is_instance_valid(c) and c.global_position.distance_to(de) > 0.05, "el ciervo se mueve")
		if is_instance_valid(c):
			print("[cliente] ciervo en ", c.global_position)
	dar("medido")
	await senal("ahi")
	var v := _doble("vaca")
	if v:
		v.recibir_golpe(12.0, j.global_position)
	var x := _doble("jabali")
	ok(x != null and x.estado == "muerto", "el jabalí está muerto aquí")
	if x:
		j.global_position = x.global_position + Vector3(1.2, 0.3, 0)
		await q(1.0)
		x._faenar()
		x._faenar()
		await q(1.5)
		print("[cliente] carne: ", cuantos("carne_cruda"))
		ok(cuantos("carne_cruda") > 0, "me tocó la carne")
	dar("carne")
	var mas = m.modulo("mascota")
	mas.adoptar(mas._crear({"especie": "perro_laika", "pelaje": 1, "nombre": "Sputnik"}, j.global_position + Vector3(1, 0, 1), 0.0), "Sputnik")
	await q(1.5)
	dar("perro")
	await senal("mi_perro", 20.0)
	ok(await hasta(func(): return _dobles().any(func(a): return a.es_mascota and a.nombre == "Laika"), 6.0), "veo a Laika, la del anfitrión")
	dar("visto_perro")


# ---------------------------------------------------------------- limosna

func limosna_host() -> void:
	var mod = m.modulo("limosna")
	var r := otro()
	await senal("tira")
	ok(await hasta(func(): return mod._monedas.size() > 0, 5.0), "veo volar su moneda")
	ok(m.modulo("planta").monedas_dadas == 1, "la cuento para la hoja del final")
	if mod._monedas.size() > 0:
		ok(mod._monedas[0].ajena, "sé que es suya")
	await senal("espera_moneda", 15.0)
	await q(0.5)
	ok(mod._monedas.is_empty(), "la moneda acabó en el suelo o en un bolsillo")
	j.global_position = claro(r, 9.0)  # cobra al que tenga más cerca: que no sea yo
	var sale: bool = mod.aparecer_recaudador(r)
	for i in 5:
		if not sale:
			await q(0.5)  # el sitio se busca al azar: en el juego también lo vuelve a intentar
			sale = mod.aparecer_recaudador(r)
	ok(sale, "sale el recaudador a por el invitado")
	var e = mod._recaudador
	if e == null:
		return
	e.global_position = claro(r, 3.0)
	ok(await hasta(func(): return mod._huye, 12.0), "alcanzó al invitado")
	await q(0.6)
	print("[host] cobrado ", mod._botin)
	ok(not mod._botin.is_empty(), "lo cobrado lo lleva él")
	dar("cobrado")
	e.morir()
	await q(0.8)
	ok(mod._maletines.size() == 1, "dejó el maletín")
	dar("maletin")
	await senal("abierto")
	await q(0.3)
	ok(mod._maletines.is_empty(), "el maletín ya no está")


func limosna_cliente() -> void:
	var mod = m.modulo("limosna")
	m.recoger("moneda", 5)
	m.recoger("l", 5)
	m.recoger("v", 5)
	j.mirando = 0.0
	var antes := cuantos("moneda")
	m.mochila.quitar(m.OBJETOS["moneda"]["nombre"], 1)
	mod._lanzar()
	dar("tira")
	await q(1.0)
	ok(cuantos("moneda") == antes - 1, "gasté una moneda")
	ok(await hasta(func(): return mod._monedas.is_empty(), 12.0), "el anfitrión dijo dónde acabó")
	dar("espera_moneda")
	var total := _todo()
	await senal("cobrado", 25.0)
	print("[cliente] tenía %d, me quedan %d" % [total, _todo()])
	ok(_todo() < total, "me cobró el 40 %")
	await senal("maletin")
	ok(await hasta(func(): return mod._maletines.size() == 1, 4.0), "veo el maletín")
	if mod._maletines.size() == 1:
		var b: Node3D = mod._maletines[0]
		await foto("maletin")
		j.global_position = b.global_position + Vector3(0.8, 0.3, 0)
		await q(0.8)
		b.usar(m)
		b.usar(m)
		await q(1.0)
		print("[cliente] ahora ", _todo())
		var ahora := _todo()
		ok(ahora >= total, "me devolvió lo mío: %d de %d" % [ahora, total])
		red.extra.limosna.abrir(b.numero if is_instance_valid(b) else 1)
		await q(1.0)
		ok(_todo() == ahora, "pedirlo otra vez no da nada")
	dar("abierto")


func _todo() -> int:
	return cuantos("moneda") + cuantos("l") + cuantos("v")


# ---------------------------------------------------------------- botín: revisar un cuerpo y un hallazgo

func _hallazgo() -> Node3D:
	var l := get_nodes_in_group("muebles").filter(func(x): return x.get("cual") != null)
	l.sort_custom(func(a, b): return a.clave() < b.clave())
	return l[0] if not l.is_empty() else null


func botin_host() -> void:
	var mod = m.modulo("botin")
	var e: Node3D = m.crear_enemigo(claro(j, 4.0), false)
	await q(1.5)
	e.set_meta("bolsillo", 5)
	e.morir()
	await q(0.3)
	mod.cuerpos[0].maletero["c"] = 6  # (que haya de sobra para sacar dos y que quede)
	red.extra.botin.sacado(mod.cuerpos[0], "c", 1)  # (así les llega cómo queda)
	ok(mod.cuerpos.size() == 1, "cae y deja un cuerpo para revisar")
	if mod.cuerpos.is_empty():
		return
	var c: Node3D = mod.cuerpos[0]
	print("[host] lleva ", c.datos.nombre, " ", c.maletero)
	FileAccess.open(carpeta + "/lleva.txt", FileAccess.WRITE).store_var(c.maletero)
	dar("cayo")
	await senal("saco_dos")
	ok(await hasta(func(): return int(c.maletero.get(_lo_que_mas(), 0)) == _de_la_carta(_lo_que_mas()) - 2, 4.0), "veo que sacó dos: quedan %d" % int(c.maletero.get(_lo_que_mas(), 0)))
	# Los dos sacan a la vez las que quedan
	var quedan := int(c.maletero.get(_lo_que_mas(), 0))
	m.mochila.anadir(_lo_que_mas(), quedan)
	c.maletero_cambia(_lo_que_mas(), -quedan)
	dar("saque_todo")
	await senal("revisado")
	await q(0.5)
	var h := _hallazgo()
	ok(h != null and h.registrado, "el hallazgo que revisó el invitado también está abierto para mí")
	ok("Cabeza" in e.caido.cortes, "le falta la cabeza que le arrancó el invitado")
	mod._quitar(c)
	dar("quitado")


## De lo que lleva el cuerpo, lo que más hay (cada uno lleva lo suyo: no siempre monedas).
func _lo_que_mas() -> String:
	var d: Dictionary = FileAccess.open(carpeta + "/lleva.txt", FileAccess.READ).get_var()
	var l := d.keys()
	l.sort_custom(func(a, b): return d[a] > d[b])
	return l[0]


func _de_la_carta(tipo: String) -> int:
	return int(FileAccess.open(carpeta + "/lleva.txt", FileAccess.READ).get_var().get(tipo, 0))


func botin_cliente() -> void:
	var mod = m.modulo("botin")
	await senal("cayo")
	ok(await hasta(func(): return mod.cuerpos.size() == 1, 5.0), "veo el cuerpo")
	if mod.cuerpos.is_empty():
		return
	var c: Node3D = mod.cuerpos[0]
	var carta: Dictionary = FileAccess.open(carpeta + "/lleva.txt", FileAccess.READ).get_var()
	ok(c.maletero == carta, "lleva lo mismo: %s" % str(c.maletero))
	ok(is_instance_valid(c.cuerpo), "va con el que vi caer")
	j.global_position = c.global_position + Vector3(0.7, 0.2, 0)
	await q(0.8)
	c.usar(m)
	await q(0.6)
	await foto("bolsillos")
	var antes := cuantos(_lo_que_mas())
	m.mochila.anadir(_lo_que_mas(), 2)
	c.maletero_cambia(_lo_que_mas(), -2)
	dar("saco_dos")
	# El anfitrión acaba de vaciarlo y yo todavía creo que hay
	await senal("saque_todo")
	m.mochila.anadir(_lo_que_mas(), 3)
	red.extra.botin.sacado(c, _lo_que_mas(), 3)
	await q(1.0)
	ok(cuantos(_lo_que_mas()) == antes + 2, "lo que ya se había llevado el otro no se duplica: %d" % (cuantos(_lo_que_mas()) - antes))
	var h := _hallazgo()
	ok(h != null, "hay hallazgos en el barrio o cerca")
	if h:
		h.usar(m)
	var caido: Node3D = c.cuerpo.get("caido")
	ok(caido != null and caido.lado != 0.0, "el cuerpo cayó de verdad")
	caido.golpe("Cabeza", 70.0, Vector3.FORWARD)
	ok("Cabeza" in caido.cortes, "le arranco la cabeza")
	await q(0.5)
	dar("revisado")
	await senal("quitado")
	ok(await hasta(func(): return mod.cuerpos.is_empty(), 4.0), "el cuerpo se va para los dos")


# ---------------------------------------------------------------- planta

func _en_planta(p: Vector3) -> void:
	j.global_position = m.modulo("planta").sitio + p + Vector3(0, 0.3, 0)
	await q(0.8)


func _resumen_planta() -> String:
	var d: Dictionary = m.modulo("planta").estado_red()
	return "fusibles %d gasolina %s luz %s llave %s tapa %.2f ataque %s ganada %s" % [d.fusibles, d.gasolina, d.encendido, d.llave, d.progreso, d.ataque, d.ganada]


func planta_cliente() -> void:
	var mod = m.modulo("planta")
	var aj = root.get_node("Ajustes")
	var Dec = load("res://scripts/3d/campana/decretos.gd")
	ok(Dec.activo() == "estajanov" and aj.decreto == "base", "juego con el decreto del anfitrión (%s) y el mío sigue en %s" % [Dec.activo(), aj.decreto])
	await _en_planta(Vector3(-17, 0, -3.2))
	m.recoger("fusible", 3)
	m.recoger("n", 1)
	var f := cuantos("fusible")
	mod._poner_fusible()
	mod._poner_fusible()
	ok(await hasta(func(): return mod.fusibles == 2, 3.0), "pongo dos fusibles")
	dar("dos")
	await senal("tres")
	ok(await hasta(func(): return mod.fusibles == 3, 3.0), "veo el tercero, que lo puso el anfitrión")
	mod._poner_fusible()
	await q(0.6)
	ok(cuantos("fusible") == f - 2 and mod.fusibles == 3, "el que sobra vuelve: tenía %d, tengo %d" % [f, cuantos("fusible")])
	mod._hacer("gasolina")
	ok(await hasta(func(): return mod.gasolina, 3.0), "lleno el tanque")
	mod._hacer("arranque")
	ok(await hasta(func(): return mod.encendido and mod.zona.puerta_abierta, 3.0), "arranco: hay luz y se abre la puerta")
	dar("luz")
	await senal("cajon")
	var clave: String = mod.Datos.BOTIN.keys()[0]
	var antes: int = m.mochila.espacios.size() if m.mochila.get("espacios") is Array else 0
	mod._hacer("cajon", clave)
	await q(0.6)
	ok(mod.registrado.has(clave), "el cajón ya estaba vacío (%d)" % antes)
	mod._hacer("llave")
	ok(await hasta(func(): return mod.registrado.has("llave"), 3.0), "cojo la llave")
	mod._usar_consola()
	ok(await hasta(func(): return mod.llave_puesta, 3.0), "uso la consola")
	await _en_planta(mod.Recinto.MANIVELA + Vector3(0, 0, 0.9))
	Input.action_press("interactuar")
	mod._agarrar()
	ok(await hasta(func(): return mod.ataque and mod.girando, 3.0), "agarro la manivela y empieza el ataque")
	dar("giro")
	await q(3.0)
	print("[cliente] ", _resumen_planta())
	ok(mod.girando and mod.progreso > 0.04, "la tapa baja con mi mano")
	await foto("planta_ataque")
	await senal("casi", 15.0)
	await _final_planta(mod)
	ok(aj.decreto == "base" and "estajanov" in aj.decretos_ganados, "mi decreto elegido no cambió y gané el del anfitrión: %s" % [aj.decretos_ganados])


func planta_host() -> void:
	var mod = m.modulo("planta")
	await _en_planta(Vector3(-15, 0, -3.2))
	await senal("dos")
	ok(mod.fusibles == 2, "cuento sus dos fusibles")
	m.recoger("fusible", 1)
	mod._poner_fusible()
	dar("tres")
	await senal("luz")
	ok(mod.encendido and mod.fusibles == 3, _resumen_planta())
	mod._hacer("cajon", mod.Datos.BOTIN.keys()[0])
	await q(0.3)
	dar("cajon")
	await senal("giro", 20.0)
	ok(mod.ataque and not mod.girando, "gira el invitado, yo no")
	await q(1.0)
	ok(red.extra.planta.manos() == 1, "cuento su mano")
	await _en_planta(mod.Recinto.MANIVELA + Vector3(0.8, 0, 0.9))
	Input.action_press("interactuar")
	mod._agarrar()
	await q(1.5)
	ok(mod.girando and mod._gente >= 1, "giramos los dos: %d de ayuda" % mod._gente)
	print("[host] ", _resumen_planta(), "  infectados ", mod._bichos.size())
	mod.progreso = 0.97
	dar("casi")
	await _final_planta(mod)


func _final_planta(mod: Node3D) -> void:
	ok(await hasta(func(): return mod.final != null, 12.0), "empieza el final")
	Input.action_release("interactuar")
	if mod.final == null:
		return
	await hasta(func(): return mod.final.t > 11.0, 14.0)
	print("[%s] amanecer: hora %.2f, decreto %s" % [rol, m.reloj.minutos / 60.0, mod.final.datos["decreto"]])
	ok(m.reloj.minutos > 5.4 * 60.0 and m.reloj.minutos < 8.0 * 60.0, "amanece")
	await foto("planta_amanecer")
	ok(await hasta(func(): return mod.final.fase == 3, 10.0), "sale la hoja")
	await q(0.8)
	print("[%s] hoja %s" % [rol, mod.final.datos])
	await foto("planta_hoja_" + rol)
	await process_frame  # (como un clic: antes de que el final dé su vuelta)
	mod.final._seguir()
	await q(0.5)
	ok(mod.final == null and j.puede_moverse and mod.ganada, "seguimos jugando")


# ---------------------------------------------------------------- tiros: lo del anfitrión, visto por el invitado

func tiros_host() -> void:
	m.recoger("comisaria", 1)
	m.arsenal.equipar("comisaria" if m.arsenal.tiene("comisaria") else "pistola")
	m.disparos.arma.balas = 8
	await senal("visto_arma")
	for i in 4:
		m.disparos.arma.espera = 0.0
		ok(m.disparos.gatillo(), "tiro %d" % (i + 1))
		await q(0.5)
	dar("disparado")
	var de := j.global_position + Vector3(0, 1.5, 0)
	var v := Vector3(4.0, 3.0, 0)
	m.arsenal.botellas.tirar(de, v)
	red.extra.botella_tirada(de, v)
	ok(await hasta(func(): return _charco().is_finite(), 5.0), "mi botella arde aquí")
	print("[host] charco en ", _charco())
	await senal("visto_fuego")
	m.recoger("moneda", 3)
	m.mochila.quitar(m.OBJETOS["moneda"]["nombre"], 1)
	m.modulo("limosna")._lanzar()
	await hasta(func(): return m.modulo("limosna")._monedas.is_empty(), 12.0)
	dar("moneda_acabo")


func tiros_cliente() -> void:
	var r := otro()
	ok(await hasta(func(): return r.armas != null and r.armas.arma != ""), "veo su arma: " + (r.armas.arma if r.armas else "nada"))
	dar("visto_arma")
	var tiros := 0
	var antes := 0.0
	var fin := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < fin and not FileAccess.file_exists(carpeta + "/senal_disparado"):
		if r.armas._tiro > antes + 0.05:
			tiros += 1
			if tiros == 2:
				await foto("tiros_host")
		antes = r.armas._tiro
		await process_frame
	ok(tiros == 4, "vi sus tiros: %d de 4" % tiros)
	ok(await hasta(func(): return _charco().is_finite(), 8.0), "su botella arde aquí")
	print("[cliente] charco en ", _charco())
	await q(0.4)
	await foto("tiros_fuego")
	dar("visto_fuego")
	var lim = m.modulo("limosna")
	ok(await hasta(func(): return lim._monedas.size() > 0 and lim._monedas[0].ajena, 6.0), "veo volar su moneda")
	await senal("moneda_acabo", 15.0)
	ok(await hasta(func(): return lim._monedas.is_empty(), 3.0), "y acabar donde el anfitrión dice")


# ---------------------------------------------------------------- entrar con la partida empezada

func entrar_antes() -> void:
	var pl = m.modulo("planta")
	pl.registrado["llave"] = true
	pl.fusibles = 3
	pl.gasolina = true
	pl.encender()
	pl.atender("consola")
	pl.progreso = 0.3
	pl.atender("agarrar")
	for p in get_nodes_in_group("puertas"):
		if not p.abierta:
			p.alternar()
			print("[host] abro la puerta ", p.casilla)
			break
	var mod = m.modulo("animales")
	for q2 in [["ciervo", Vector3(4, 0, -7)], ["jabali", Vector3(1, 0, -5)]]:
		mod.salvajes.append(mod.crear(q2[0], j.global_position + q2[1], 1.0))
	mod.salvajes[-1].morir()
	m.modulo("mar")._grua.usar(m)
	var lan: Node3D = m.vehiculo_llamado("lancha_puerto")
	lan.global_position += Vector3(6, 0, 0)
	await q(6.5)


func _abiertas() -> Array:
	return get_nodes_in_group("puertas").filter(func(p): return p.abierta).map(func(p): return p.casilla)


func entrar_host() -> void:
	var cosas := get_nodes_in_group("interactuables").filter(func(c): return c.get("tipo") != null and c.get("cantidad") != null).size()
	print("[host] ", _resumen_planta(), " puertas ", _abiertas(), " cosas ", cosas, " lancha ", m.vehiculo_llamado("lancha_puerto").global_position)
	dar("mirado")
	await senal("visto_todo")


func entrar_cliente() -> void:
	await senal("mirado")
	var pl = m.modulo("planta")
	print("[cliente] ", _resumen_planta(), " puertas ", _abiertas(), " cosas ",
		get_nodes_in_group("interactuables").filter(func(c): return c.get("tipo") != null and c.get("cantidad") != null).size(),
		" lancha ", m.vehiculo_llamado("lancha_puerto").global_position)
	ok(pl.encendido and pl.zona.puerta_abierta and pl.llave_puesta and pl.fusibles == 3, "la planta está a medias, como la dejaron")
	ok(pl.ataque and pl.progreso > 0.3, "el ataque sigue: tapa %.2f" % pl.progreso)
	ok(not _abiertas().is_empty(), "la puerta que abrió está abierta")
	ok(_doble("ciervo") != null and _doble("jabali") != null and _doble("jabali").estado == "muerto", "veo el ciervo vivo y el jabalí muerto")
	ok(m.modulo("mar")._grua.usada, "la grúa ya soltó su carga")
	await _en_planta(pl.Recinto.MANIVELA + Vector3(0, 0, 0.9))
	Input.action_press("interactuar")
	pl._agarrar()
	ok(await hasta(func(): return pl.girando, 3.0), "agarro la manivela nada más llegar")
	var p: float = pl.progreso
	await q(2.0)
	ok(pl.progreso > p + 0.03, "y la tapa baja deprisa: %.2f → %.2f" % [p, pl.progreso])
	Input.action_release("interactuar")
	dar("visto_todo")


# ---------------------------------------------------------------- cortes

## El invitado desaparece con la manivela en la mano y un vehículo a su nombre.
func corte_cliente() -> void:
	var pl = m.modulo("planta")
	await senal("ataque")
	await _en_planta(pl.Recinto.MANIVELA + Vector3(0, 0, 0.9))
	Input.action_press("interactuar")
	pl._agarrar()
	ok(await hasta(func(): return pl.girando, 3.0), "giro")
	dar("giro")
	await q(1.5)
	print("[cliente] me voy")


func corte_host() -> void:
	var pl = m.modulo("planta")
	pl.registrado["llave"] = true
	pl.fusibles = 3
	pl.gasolina = true
	pl.encender()
	pl.atender("consola")
	await _en_planta(pl.Recinto.MANIVELA + Vector3(-3, 0, 2))
	pl.atender("agarrar")
	dar("ataque")
	await senal("giro")
	await q(0.5)
	ok(red.extra.planta.manos() == 1, "el invitado gira")
	ok(await hasta(func(): return red.remotos.is_empty(), 25.0), "se fue")
	await q(2.0)
	ok(pl.ataque and red.extra.planta.manos() == 0, "sigo yo: " + _resumen_planta())
	var p: float = pl.progreso
	await q(1.5)
	ok(pl.progreso > p and pl.progreso < p + 0.02, "la tapa baja sola, despacio")


## El invitado, lejos de la planta, ve el final; el anfitrión se va en mitad.
func corte_final_host() -> void:
	var pl = m.modulo("planta")
	pl.registrado["llave"] = true
	pl.fusibles = 3
	pl.gasolina = true
	pl.encender()
	pl.atender("consola")
	await _en_planta(pl.Recinto.MANIVELA + Vector3(-1, 0, 1))
	pl.progreso = 0.98
	Input.action_press("interactuar")
	pl._agarrar()
	ok(await hasta(func(): return pl.final != null, 8.0), "empieza el final")
	await hasta(func(): return pl.final.t > 9.0, 12.0)
	print("[host] me voy")


func corte_final_cliente() -> void:
	var pl = m.modulo("planta")
	print("[cliente] a ", int(j.global_position.distance_to(pl.sitio)), " m de la planta")
	ok(await hasta(func(): return pl.final != null, 25.0), "empieza el final estando lejos")
	await hasta(func(): return pl.final.t > 3.0, 5.0)
	await foto("final_lejos_tapa")
	ok(await hasta(func(): return pl.de_otro, 30.0), "el anfitrión se fue")
	await foto("final_lejos_amanecer")
	ok(await hasta(func(): return pl.final.fase == 3, 14.0), "sale la hoja igual")
	await q(0.8)
	print("[cliente] hoja ", pl.final.datos, " hora ", m.reloj.minutos / 60.0)
	await foto("final_lejos_hoja")
	ok(pl.final._botones.size() == 1, "solo queda el menú")
	var no_guarda: String = m.guardar_partida()
	ok("only the host" in no_guarda, "su partida no pisa la mía: " + no_guarda)
	pl.final._al_menu()
	ok(await hasta(func(): return current_scene != null and current_scene != m, 6.0), "vuelvo al menú")
	await q(1.0)
	print("[cliente] escena ", current_scene.scene_file_path if current_scene else "ninguna")


# ---------------------------------------------------------------- botes, y guardar y cargar con mar

func _barco(cual: String) -> Node3D:
	return m.vehiculo_llamado(cual)


## Navega un rato hacia donde haya agua. Devuelve cuánto se movió.
func _navegar(b: Node3D) -> float:
	var de := b.global_position
	for tecla in ["mover_arriba", "mover_abajo"]:
		Input.action_press(tecla)
		await q(2.5)
		Input.action_release(tecla)
		if b.global_position.distance_to(de) > 3.0:
			break
	return b.global_position.distance_to(de)


func botes_host() -> void:
	var b := _barco("lancha_puerto")
	j.global_position = b.global_position + Vector3(-2.5, 1.5, 0)
	dar("puerto")
	await senal("en_puerto")
	m.subir_al_coche(b)
	await q(0.8)
	dar("al_timon")
	await senal("sentado")
	ok(b.ocupantes.size() == 2, "vamos los dos en la lancha: %s" % [b.ocupantes])
	var anda := await _navegar(b)
	ok(anda > 3.0, "la lancha navega %.1f m" % anda)
	await q(1.5)
	FileAccess.open(carpeta + "/lancha.txt", FileAccess.WRITE).store_var(b.global_position)
	dar("navegado")
	await senal("bajado")
	m.bajar_del_coche(true)
	await q(0.5)
	var c := _barco("bote_puerto")
	var de := c.global_position
	dar("libre")
	await senal("remado", 20.0)
	ok(c.global_position.distance_to(de) > 1.0, "veo moverse el bote del invitado: %.1f m" % c.global_position.distance_to(de))
	print("[host] bote en ", c.global_position, " dueño ", red.duenos_vehiculo.get("bote_puerto"))
	var g: Node3D = m.modulo("mar")._grua
	var cosas := _en_el_suelo()
	dar("grua")
	await hasta(func(): return g.ocupada(), 5.0)
	ok(g.ocupada(), "la grúa que movió el invitado gira aquí")
	g.usar(m)  # a la vez: no debe soltar dos cargas
	await hasta(func(): return g.usada, 8.0)
	await q(1.6)
	ok(_en_el_suelo() - cosas == 4, "una sola carga: %d montones" % (_en_el_suelo() - cosas))
	dar("carga")
	await senal("vista_carga")
	var pl = m.modulo("planta")
	pl.fusibles = 2
	pl.gasolina = true
	j.global_position = b.global_position + Vector3(-2.5, 1.5, 0)
	var dice: String = m.guardar_partida()
	print("[host] guardar: ", dice)
	var f := FileAccess.open(carpeta + "/guardado.txt", FileAccess.WRITE)
	f.store_var({"lancha": b.global_position, "bote": c.global_position, "semilla": m.semilla_mapa})


func _en_el_suelo() -> int:
	return get_nodes_in_group("interactuables").filter(func(c): return c.get("tipo") in ["m", "h", "l", "c"] and c.get("cantidad") != null and not c.is_queued_for_deletion()).size()


func botes_cliente() -> void:
	await senal("puerto")
	var b := _barco("lancha_puerto")
	j.global_position = b.global_position + Vector3(-2.5, 1.5, 1.0)
	await q(1.0)
	dar("en_puerto")
	await senal("al_timon")
	m.subir_al_coche(b)
	await q(0.8)
	ok(m.mi_asiento >= 2, "voy de pasajero: asiento %d" % m.mi_asiento)
	dar("sentado")
	var de := b.global_position
	await q(1.8)
	await foto("bote_dos")
	await senal("navegado", 15.0)
	var alli: Vector3 = FileAccess.open(carpeta + "/lancha.txt", FileAccess.READ).get_var()
	ok(b.global_position.distance_to(de) > 3.0 and b.global_position.distance_to(alli) < 1.5, "me lleva: %.1f m, y la veo a %.2f m de donde está" % [b.global_position.distance_to(de), b.global_position.distance_to(alli)])
	ok(j.global_position.distance_to(b.global_position) < 4.0, "sigo a bordo")
	m.bajar_del_coche(true)
	await q(0.4)
	dar("bajado")
	await senal("libre")
	var c := _barco("bote_puerto")
	j.global_position = c.global_position + Vector3(-1.5, 1.2, 0)
	await q(0.5)
	m.subir_al_coche(c)
	await q(1.0)
	ok(c.conduzco, "llevo yo el bote")
	print("[cliente] el bote anduvo ", await _navegar(c))
	m.bajar_del_coche(true)
	await q(1.0)
	print("[cliente] bote en ", c.global_position)
	dar("remado")
	await senal("grua")
	var g: Node3D = m.modulo("mar")._grua
	var cosas := _en_el_suelo()
	g.usar(m)
	await senal("carga", 14.0)
	await q(0.3)
	ok(g.usada and _en_el_suelo() - cosas == 4, "veo la misma carga: %d montones" % (_en_el_suelo() - cosas))
	await foto("grua_dos")
	dar("vista_carga")


func cargar_host() -> void:
	_mirar_carga()


func cargar_cliente() -> void:
	_mirar_carga()


func _mirar_carga() -> void:
	var g: Dictionary = FileAccess.open(carpeta + "/guardado.txt", FileAccess.READ).get_var()
	var l := _barco("lancha_puerto")
	var b := _barco("bote_puerto")
	ok(m.semilla_mapa == g.semilla, "el mismo mundo")
	ok(l != null and l.global_position.distance_to(g.lancha) < 2.0, "la lancha donde quedó: a %.2f m" % (l.global_position.distance_to(g.lancha) if l else -1.0))
	ok(b != null and b.global_position.distance_to(g.bote) < 2.0, "el bote donde quedó: a %.2f m" % (b.global_position.distance_to(g.bote) if b else -1.0))
	ok(get_nodes_in_group("vehiculos").filter(func(v): return String(v.name).begins_with("lancha_puerto")).size() == 1, "una sola lancha")
	ok(m.modulo("mar")._grua.usada, "la grúa sigue vacía")
	print("[%s] %s" % [rol, _resumen_planta()])
	ok(m.modulo("planta").fusibles == 2 and m.modulo("planta").gasolina, "la planta sigue a medias")
	print("[%s] cañas de pescar en el suelo: %d" % [rol, get_nodes_in_group("interactuables").filter(func(c): return c.get("tipo") == "cana").size()])


# ---------------------------------------------------------------- el anfitrión se va en pleno ataque

func corte_ataque_host() -> void:
	var pl = m.modulo("planta")
	pl.registrado["llave"] = true
	pl.fusibles = 3
	pl.gasolina = true
	pl.encender()
	pl.atender("consola")
	pl.progreso = 0.3
	pl.atender("agarrar")
	dar("ataque")
	await senal("giro")
	await q(1.0)
	print("[host] me voy")


func corte_ataque_cliente() -> void:
	var pl = m.modulo("planta")
	await senal("ataque")
	await _en_planta(pl.Recinto.MANIVELA + Vector3(0, 0, 0.9))
	Input.action_press("interactuar")
	pl._agarrar()
	ok(await hasta(func(): return pl.girando, 3.0), "giro")
	dar("giro")
	ok(await hasta(func(): return current_scene != null and current_scene.scene_file_path.ends_with("menu_principal.tscn"), 30.0), "sin anfitrión vuelvo al menú")
	Input.action_release("interactuar")
	await q(1.0)
	ok(not red.activa(), "y la conexión queda cerrada")

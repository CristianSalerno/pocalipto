extends SceneTree
## Prueba del mundo nuevo en compañía: dos copias del juego en este ordenador (la lanza probar.sh).
##   -- host|cliente  armas|animales|limosna|planta  <carpeta para las señales y las fotos>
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
		_intento -= delta
		if not _conectando and _intento <= 0.0:
			_intento = 1.0
			_conectando = true
			red.fallo.connect(func(_m): _conectando = false, CONNECT_ONE_SHOT)
			red.conectado.connect(func(): change_scene_to_file("res://escenas/mundo_3d.tscn"), CONNECT_ONE_SHOT)
			if red.unirse(red.codigo_de("127.0.0.1", red.PUERTO)) != "":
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
	dar("listo_" + rol)
	await senal("listo_" + ("cliente" if rol == "host" else "host"), 40.0)
	await hasta(func(): return not red.remotos.is_empty(), 15.0)
	ok(not red.remotos.is_empty(), "nos vemos")
	if red.remotos.is_empty():
		_fin = true
		return
	if rol == "cliente":
		j.global_position = otro().global_position + Vector3(2.5, 0.2, 0)
	await q(1.5)
	await call(parte + "_" + rol)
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
	mod.final._seguir()
	await q(0.5)
	ok(mod.final == null and j.puede_moverse and mod.ganada, "seguimos jugando")

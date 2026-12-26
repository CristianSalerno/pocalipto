extends SceneTree
## Prueba de las casas y el equipo en compañía: dos copias del juego en este ordenador (la lanza probar.sh).
##   -- host|cliente  casas|agua|garage|ropa|techos|entrar|fotos  <carpeta para las señales y las fotos>
## Cada cosa son dos funciones: hace_X() la cambia y devuelve qué hizo; mira_X(d) comprueba, en el otro, que llegó.
## Los dos guiones se esperan con archivos vacíos ("señales"). Cada uno escribe "ok" o "FALLA".

var rol := "host"
var parte := "casas"
var carpeta := ""
var n := 0
var _intento := 0.0
var _conectando := false
var _empezo := false
var _fin := false
var m: Node3D
var red: Node
var j: Node3D
var datos_entrar := {}
var inicio := Vector3.ZERO

const PARTES := {
	"casas": ["puerta_barrio", "puertas", "luces", "ventanas"],
	"agua": ["grifo", "cadena", "piscina", "balde", "balde_suelo"],
	"garage": ["porton", "armario", "baul", "taller"],
	"ropa": ["ropa", "mochila"],
	"techos": ["trampilla", "azotea"],
	"alturas": ["zona_atico", "zona_techo", "sonido"],
	"uno": ["un_mueble", "un_mueble_viejo", "un_desmonte", "un_armario"],  # lo que saca uno solo: se lo queda y el otro lo ve vacío
	"escalera": ["zona_fuera"],  # (busca casa por casa: tarda)
}
## Los dos agarran lo mismo a la vez, sin saber nada del otro (parte "carrera").
const CARRERAS := ["armario", "mueble", "mueble_viejo", "desmonte", "balde"]
const COSAS_ENTRAR := ["puerta_barrio", "puertas", "luces", "ventanas", "grifo", "cadena", "piscina", "balde_suelo", "porton",
	"armario", "baul", "un_desmonte", "ropa", "trampilla", "taller"]  # (un_desmonte vacía la mochila: antes que la ropa)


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
			if red.unirse(red.codigo_de("127.0.0.1", int(OS.get_environment("POCALIPTO_PUERTO")))) != "":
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
	inicio = j.global_position
	if parte == "entrar" and rol == "host":
		for c in COSAS_ENTRAR:
			datos_entrar[c] = await call("hace_" + c, 1 if c == "cadena" else 0)  # (en otra casa que el grifo, que la llena)
		dar("empezada")
		_mantener_grifo(datos_entrar["grifo"])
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
	if parte == "entrar":
		await entrar()
	elif parte == "carrera":
		for c in CARRERAS:
			await carrera(c)
	elif parte == "fotos":
		await call("fotos_" + rol)
	else:
		for v in 2:
			for c in PARTES[parte]:
				await turno(c, v)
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



## v = 0: hace el anfitrión y mira el invitado. v = 1: al revés.
func turno(cosa: String, v: int) -> void:
	var s := "%s_%d" % [cosa, v]
	if (rol == "host") == (v == 0):
		var d: Dictionary = await call("hace_" + cosa, v)
		var a := FileAccess.open(carpeta + "/senal_datos", FileAccess.WRITE)
		a.store_string(var_to_str(d))
		a.close()
		dar(s)
		await senal(s + "_visto", 25.0)
	else:
		await senal(s, 90.0)
		await q(0.7)
		await call("mira_" + cosa, str_to_var(FileAccess.get_file_as_string(carpeta + "/senal_datos")))
		dar(s + "_visto")


## La pileta se llena en unos segundos y el grifo se cierra solo: hasta que llegue el invitado, sigue a medio llenar.
func _mantener_grifo(d: Dictionary) -> void:
	var ag: Node = m.modulo("hogar").agua
	while red.remotos.is_empty() and ag.datos.has(d.get("k", "")):
		ag.casas[ag.vivas[d["k"]].casa]["l"] = 200.0
		ag.datos[d["k"]].merge({"l": 1.0, "abierta": true}, true)
		await q(0.3)
	d["abierta"] = true


func entrar() -> void:
	if rol == "host":
		var a := FileAccess.open(carpeta + "/senal_datos", FileAccess.WRITE)
		a.store_string(var_to_str(datos_entrar))
		a.close()
		dar("datos_listos")
		return
	await senal("datos_listos")
	var d: Dictionary = str_to_var(FileAccess.get_file_as_string(carpeta + "/senal_datos"))
	for c in COSAS_ENTRAR:
		await call("mira_" + c, d[c])


## Se planta ahí y espera a que el otro lo vea en el sitio nuevo.
func ir(p: Vector3) -> void:
	j.global_position = p
	j.velocity = Vector3.ZERO
	await q(0.6)


func cerca_de(lista: Array, v: int) -> Array:
	var de: Vector3 = j.global_position
	lista.sort_custom(func(a, b): return a.global_position.distance_to(de) < b.global_position.distance_to(de))
	return lista.slice(v * 2)


## Va a una casa nueva y espera a que tenga puertas, luces y ventanas.
func ir_a_casa(i: int) -> Node3D:
	var e: Node3D = m.modulo("casas").edificios[i]
	var c: Vector2 = e.rect.get_center()
	await ir(Vector3(c.x, 0.1, c.y))
	await hasta(func(): return e.montada and not de_casa("puertas", i).is_empty(), 12.0)
	ok(e.montada, "la casa %d está montada" % i)
	return e


func de_casa(grupo: String, i: int) -> Array:
	return get_nodes_in_group(grupo).filter(func(n):
		var c: Vector2i = n.clave if grupo == "luces" else n.casilla
		return c.x >= 100000 and floori((c.x - 100000) / 100.0) == i)


func por(grupo: String, que: String, c: Vector2i) -> Node3D:
	for n in get_nodes_in_group(grupo):
		if n.get(que) == c:
			return n
	return null


# ---------------------------------------------------------------- casas

func hace_puerta_barrio(v: int) -> Dictionary:
	var l := cerca_de(get_nodes_in_group("puertas").filter(func(p): return p.casilla.x < 100000 and not p.rota), v)
	if l.is_empty():
		ok(false, "hay puertas en el barrio")
		return {}
	await ir(l[0].global_position + Vector3(0.6, 0.1, 0.6))
	l[0].alternar()
	return {"c": l[0].casilla, "abierta": l[0].abierta, "p": l[0].global_position}


func mira_puerta_barrio(d: Dictionary) -> void:
	var p := por("puertas", "casilla", d["c"])
	ok(p != null and p.abierta == d["abierta"], "puerta del barrio abierta=%s" % d["abierta"])


func hace_puertas(v: int) -> Dictionary:
	var i := 2 + v * 3
	await ir_a_casa(i)
	var l := de_casa("puertas", i).filter(func(p): return not p.rota)
	l[0].alternar()
	var d := {"i": i, "c": l[0].casilla, "abierta": l[0].abierta}
	if l.size() > 1:
		l[1].recibir_dano(9999.0)
		d["rota"] = l[1].casilla
		ok(l[1].rota, "rompo otra puerta")
	return d


func mira_puertas(d: Dictionary) -> void:
	await ir_a_casa(d["i"])
	var p := por("puertas", "casilla", d["c"])
	ok(p != null and p.abierta == d["abierta"], "puerta de la casa %d abierta=%s" % [d["i"], d["abierta"]])
	if d.has("rota"):
		p = por("puertas", "casilla", d["rota"])
		ok(p == null or p.rota, "puerta rota de la casa")


func hace_luces(v: int) -> Dictionary:
	var d := {}
	var l := cerca_de(get_nodes_in_group("luces").filter(func(x): return x.clave.x < 100000), v)
	if v == 0:  # una que ya estaba encendida al empezar: al apagarla, nadie más la vuelve a encender por su cuenta
		var ya := l.filter(func(x): return x.encendida_al_empezar and x.encendida)
		l = ya if not ya.is_empty() else l
	if not l.is_empty():
		await ir(l[0].global_position * Vector3(1, 0, 1) + Vector3(0, 0.1, 0))
		l[0].usar(m)
		d["barrio"] = [l[0].clave, l[0].encendida]
	var i := 2 + v * 3
	await ir_a_casa(i)
	l = de_casa("luces", i)
	if not l.is_empty():
		l[0].usar(m)
		d["casa"] = [l[0].clave, l[0].encendida, i]
	print("[%s] luces %s" % [rol, d])
	return d


func mira_luces(d: Dictionary) -> void:
	for k in d:
		if k == "casa":
			await ir_a_casa(d[k][2])
		var l := por("luces", "clave", d[k][0])
		ok(l != null and l.encendida == d[k][1], "luz (%s) encendida=%s" % [k, d[k][1]])


func hace_ventanas(v: int) -> Dictionary:
	var i := 2 + v * 3
	var e := await ir_a_casa(i)
	var h: Node3D = m.modulo("hogar")
	var l := get_nodes_in_group("ventanas").filter(func(x): return x.get("edificio") == e and not x.rota)
	var d := {"i": i, "v": {}}
	if l.size() < 2:
		ok(false, "ventanas en la casa %d: %d" % [i, l.size()])
		return d
	l[0].romper(true)
	l[1].abrir(not l[1].abierta, true)
	for x in l.slice(0, 2):
		d["v"][h.clave_ventana(x)] = [x.rota, x.abierta]
	return d


func mira_ventanas(d: Dictionary) -> void:
	await ir_a_casa(d["i"])
	for k in d["v"]:
		var x: Node3D = m.modulo("hogar")._ventana_de_clave(k)
		ok(x != null and [x.rota, x.abierta] == d["v"][k], "ventana [rota, abierta]=%s" % [d["v"][k]])


# ---------------------------------------------------------------- agua

func fuente(tipos: Array, v: int) -> Node3D:
	var ag: Node = m.modulo("hogar").agua
	var l: Array = ag.vivas.values().filter(func(f): return tipos.is_empty() and f.tipo != "piscina" and not f.t.has("cisterna") and not f.t.has("pozo") and f.tipo != "ducha" or f.tipo in tipos)
	l = cerca_de(l, 0)
	return l[mini(v, l.size() - 1)] if not l.is_empty() else null


func junto(f: Node3D) -> void:
	await ir(f.global_position + Vector3(0.5, 0.1, 0.5))


func hace_grifo(v: int) -> Dictionary:
	await ir_a_casa(2 + v * 3)
	var f := fuente([], v)
	if f == null:
		ok(false, "hay una pileta")
		return {}
	await junto(f)
	var ag: Node = m.modulo("hogar").agua
	ag.casas[f.casa]["l"] = maxf(ag.casas[f.casa]["l"], 200.0)
	f.dato()["l"] = 0.0  # (con agua dentro, la misma tecla abre el desagüe y no el grifo)
	ag.segundo(f)
	await q(1.0)
	print("[%s] %s litros %.1f abierta %s dato %s casa %s" % [rol, f.tipo, f.litros(), f.abierta(), f.dato(), ag.casas[f.casa]])
	return {"k": f.clave, "abierta": f.abierta(), "p": f.global_position}


func mira_grifo(d: Dictionary) -> void:
	var x: Dictionary = m.modulo("hogar").agua.datos.get(d["k"], {})
	if parte == "entrar":  # (mientras se miraba lo demás pudo llenarse: vale si aquí corrió agua)
		await ir(d["p"] + Vector3(0.5, 0.1, 0.5))
		var f2: Node3D = m.modulo("hogar").agua.vivas.get(d["k"])
		ok(x.get("abierta", false) or (f2 != null and f2.litros() >= f2.t["litros"] - 0.1), "grifo abierto o ya lleno: %s" % x)
		return
	ok(x.get("abierta", false) == d["abierta"], "grifo abierto=%s (dato)" % d["abierta"])
	await ir(d["p"] + Vector3(0.5, 0.1, 0.5))
	await hasta(func(): return m.modulo("hogar").agua.vivas.has(d["k"]), 10.0)
	var f: Node3D = m.modulo("hogar").agua.vivas.get(d["k"])
	ok(f != null and f.abierta() == d["abierta"] and (f.litros() > 0.5 or not d["abierta"]), "la pileta se llena aquí: %.1f l" % (f.litros() if f else -1.0))


func hace_cadena(v: int) -> Dictionary:
	await ir_a_casa(2 + v * 3)
	var f := fuente(["inodoro_cadena", "inodoro_mochila"], v)
	if f == null:
		ok(false, "hay un inodoro")
		return {}
	await junto(f)
	var ag: Node = m.modulo("hogar").agua
	ag.casas[f.casa]["l"] = 0.0  # (sin presión: no se vuelve a llenar)
	f.dato()["l"] = 5.0
	ag.usar(f)
	return {"k": f.clave, "l": f.litros()}


func mira_cadena(d: Dictionary) -> void:
	var x: Dictionary = m.modulo("hogar").agua.datos.get(d["k"], {"l": -1.0})
	ok(x["l"] >= 0.0 and x["l"] < 1.0, "cisterna vacía aquí: %.1f l" % x["l"])


func hace_piscina(v: int) -> Dictionary:
	var f := fuente(["piscina"], v)
	if f == null:
		ok(false, "hay una piscina")
		return {}
	await ir(f.boca() + Vector3(0, 0.3, 0))
	var ag: Node = m.modulo("hogar").agua
	if f.litros() < 500.0:
		ag.echar(f, 2000.0, "cloudy")
	ag.coger(f, 300.0)
	ag.contar(f)
	return {"k": f.clave, "l": f.litros(), "q": f.dato()["q"]}


func mira_piscina(d: Dictionary) -> void:
	var x: Dictionary = m.modulo("hogar").agua.datos.get(d["k"], {"l": -1.0, "q": "?"})
	ok(absf(x["l"] - d["l"]) < 30.0 and x["q"] == d["q"], "piscina %.0f l (%.0f), %s" % [x["l"], d["l"], x["q"]])


## Coge un balde lleno; el otro se lo ve en la mano; luego lo deja en el suelo.
func hace_balde(v: int) -> Dictionary:
	var b: Node3D = m.modulo("hogar").balde
	await ir(sitio_llano(v))
	b._tomar(6.0, "cloudy")
	await q(1.0)
	return {"p": j.global_position}


func mira_balde(_d: Dictionary) -> void:
	ok(await hasta(func(): return red_arma() == "balde", 4.0), "le veo el balde en la mano")


func red_arma() -> String:
	for p in otro().armas.get_property_list():
		if p.type == TYPE_STRING and otro().armas.get(p.name) == "balde":
			return "balde"
	return ""


func sitio_llano(v: int) -> Vector3:
	return inicio + Vector3(v * 1.0, 0.1, 0)


func hace_balde_suelo(v: int) -> Dictionary:
	var b: Node3D = m.modulo("hogar").balde
	if not b._lleva:
		b._tomar(6.0, "cloudy")
	await q(0.5)
	b.dejar()
	await q(0.3)
	for s in get_nodes_in_group("baldes"):
		if s.dejado and absf(s.litros - 6.0) < 0.1 and s.global_position.distance_to(j.global_position) < 2.0:
			return {"p": s.global_position, "l": s.litros}
	ok(false, "dejo el balde en el suelo")
	return {"p": j.global_position, "l": 6.0}


func mira_balde_suelo(d: Dictionary) -> void:
	var hay := false
	for s in get_nodes_in_group("baldes"):
		hay = hay or (s.global_position.distance_to(d["p"]) < 1.0 and absf(s.litros - d["l"]) < 0.1)
	ok(hay, "veo su balde en el suelo con %.0f l" % d["l"])


# ---------------------------------------------------------------- garage, su coche, su armario y su baúl

func garage(v: int) -> Node3D:
	var pu: Node3D = m.modulo("pueblos")
	var l := cerca_de(pu.garages.values(), 0)
	return l[mini(v, l.size() - 1)]


func hace_porton(v: int) -> Dictionary:
	var g := garage(v)
	await ir(g.porton.global_position + Vector3(1.0, 0.1, 1.0))
	if v == 1:
		g.porton.romper()
		m.modulo("pueblos").porton_cambiado(g.clave, 2)  # (lo mismo que hace mirar_embestida)
	else:
		var antes: bool = g.porton.abierto
		g.porton.usar(m)
		if g.porton.abierto == antes:  # (algo estorba: se mueve igual, por el mismo camino)
			g.porton.poner(not antes)
			m.modulo("pueblos").porton_cambiado(g.clave, 0 if antes else 1)
		print("[%s] portón: %s -> %s" % [rol, antes, g.porton.abierto])
	return {"g": g.clave, "e": [g.porton.abierto, g.porton.roto], "p": g.global_position}


func mira_porton(d: Dictionary) -> void:
	var g: Node3D = m.modulo("pueblos").garages.get(d["g"])
	ok(g != null and [g.porton.abierto, g.porton.roto] == d["e"], "portón [abierto, roto]=%s" % [d["e"]])


func hace_armario(v: int) -> Dictionary:
	var g := garage(v)
	await ir(g.global_position + Vector3(0, 0.1, 0))
	var pu: Node3D = m.modulo("pueblos")
	pu.deposito_cambia(g.clave, "a", 3)
	pu.deposito_cambia(g.clave, "a", -1)
	return {"g": g.clave, "d": pu.depositos[g.clave]}


func mira_armario(d: Dictionary) -> void:
	var x: Dictionary = m.modulo("pueblos").depositos.get(d["g"], {})
	ok(x == d["d"], "armario del garage: %s" % x)


func hace_baul(v: int) -> Dictionary:
	var g := garage(0)
	await ir(g.global_position + Vector3(0, 0.1, 0))
	await hasta(func(): return get_nodes_in_group("vehiculos").any(func(c): return c.huecos_maletero() > 0 and c.global_position.distance_to(g.global_position) < 60.0), 12.0)
	var l := cerca_de(get_nodes_in_group("vehiculos").filter(func(c): return c.huecos_maletero() > 0), 0)
	if l.is_empty():
		ok(false, "hay coche con baúl")
		return {}
	var c: Node3D = l[mini(v, l.size() - 1)]
	await ir(c.global_position + Vector3(1.6, 0.2, 0))
	c.preparar_maletero()
	c.maletero_cambia("a", 2)
	await q(0.5)
	return {"n": String(c.name), "m": c.maletero.duplicate(), "p": c.global_position}


func mira_baul(d: Dictionary) -> void:
	await ir(d["p"] + Vector3(-1.6, 0.2, 0))
	await hasta(func(): return m.vehiculo_llamado(d["n"]) != null, 8.0)
	var c: Node3D = m.vehiculo_llamado(d["n"])
	ok(c != null, "veo el mismo coche: " + d["n"])
	if c:
		await hasta(func(): return c.maletero == d["m"], 3.0)
		ok(c.maletero == d["m"], "baúl igual: %s / %s" % [c.maletero, d["m"]])


## Los garages con un auto a medio arreglar: capó abierto y tacos, lo cree quien lo cree.
func hace_taller(v: int) -> Dictionary:
	var l: Array = m.modulo("pueblos").garages.values().filter(func(g): return g.dentro_hay == "taller")
	l.sort_custom(func(a, b): return a.clave < b.clave)
	if l.is_empty():
		ok(false, "hay garages con taller")
		return {}
	var d := {"g": l[mini(v, l.size() - 1)].clave}
	await mira_taller(d)
	return d


func mira_taller(d: Dictionary) -> void:
	var g: Node3D = m.modulo("pueblos").garages[d["g"]]
	await ir(g.to_global(Vector3(0, 0.2, 3.0)))
	await hasta(func(): return g._tacos != null, 20.0)
	await q(0.5)
	var c: Node3D = m.vehiculo_llamado("garage_auto_" + g.clave)
	ok(c != null and g._tacos != null and g._tacos.global_position.distance_to(c.global_position) < 0.6, "taller %s: auto sobre los tacos" % g.clave)
	ok(c != null and (not c.dibujo.tiene("capo") or c.dibujo.abierto("capo") > 0.9), "taller: capó abierto (%s)" % (c.modelo if c else "-"))
	if c and DisplayServer.get_name() != "headless":
		m.modulo("pueblos")._aplicar_porton(g.clave, 1, true)  # (solo aquí, para verlo)
		await q(2.0)
		await ojos(g.to_global(Vector3(1.0, 2.1, 2.2)), c.global_position + Vector3(0, 0.6, 0), "taller_" + g.clave)


# ---------------------------------------------------------------- lo que solo se lleva uno

func en_mochila() -> int:
	var t := 0
	for x in m.mochila.contenido.values():
		t += int(x)
	return t


## El mueble i-ésimo sin registrar que tiene algo dentro (los dos ordenadores eligen el mismo).
func con_botin(viejo: bool, i: int) -> Node3D:
	if not viejo:
		await ir_a_casa(2 + i * 3)
		await q(2.0)
	var l := get_nodes_in_group("muebles" if viejo else "vivos_mueble").filter(func(x):
		if x.registrado or (viejo and x.get_script() != load("res://scripts/3d/mueble_3d.gd")):
			return false
		return not (x.lo_que_hay(m.semilla_mapa) if viejo else (x.lo_que_hay() if x.guarda and x.is_inside_tree() else [])).is_empty())
	l.sort_custom(func(a, b): return a.clave() < b.clave())
	if l.is_empty():
		ok(false, "hay muebles con algo dentro")
		return null
	return l[0]


func mueble_de(k: String) -> Node3D:
	for g in ["muebles", "vivos_mueble"]:
		for x in get_nodes_in_group(g):
			if x.has_method("clave") and x.clave() == k:
				return x
	return null


func registro(viejo: bool, v: int) -> Dictionary:
	var x := await con_botin(viejo, v)
	if x == null:
		return {}
	var d := {"k": x.clave(), "p": x.global_position}
	await ir(x.global_position + Vector3(0.7, 0.1, 0.7))
	m.mochila.contenido.clear()
	x.usar(m)
	await q(0.6)
	ok(en_mochila() > 0, "registro %s y me quedo con lo que había (%d)" % [d["k"], en_mochila()])
	return d


func mira_registro(d: Dictionary) -> void:
	await ir(d["p"] + Vector3(-0.7, 0.1, 0.7))
	await hasta(func(): return mueble_de(d["k"]) != null, 10.0)
	var x := mueble_de(d["k"])
	ok(x != null and x.registrado, "el mueble %s ya está vacío aquí" % d["k"])


func hace_un_mueble(v: int) -> Dictionary:
	return await registro(false, v)


func mira_un_mueble(d: Dictionary) -> void:
	await mira_registro(d)


func hace_un_mueble_viejo(v: int) -> Dictionary:
	return await registro(true, v)


func mira_un_mueble_viejo(d: Dictionary) -> void:
	await mira_registro(d)


func desmontable() -> Node3D:
	var l: Array = m.desmontables.values().filter(func(x): return x.get("registrado") != false)
	l.sort_custom(func(a, b): return a.get_meta("casilla") < b.get_meta("casilla"))
	return l[0] if not l.is_empty() else null


func hace_un_desmonte(_v: int) -> Dictionary:
	var x := desmontable()
	if x == null:
		ok(false, "hay muebles que desmontar")
		return {}
	var c: Vector2i = x.get_meta("casilla")
	m.mochila.contenido.clear()
	m.desmontar_mueble(x)
	await q(0.6)
	ok(en_mochila() > 0, "desmonto el de %s y me dan %d piezas" % [c, en_mochila()])
	return {"c": c}


func mira_un_desmonte(d: Dictionary) -> void:
	ok(not m.desmontables.has(d["c"]) and d["c"] in m.muebles_desmontados, "el mueble de %s ya no está" % d["c"])


func hace_un_armario(v: int) -> Dictionary:
	var g := garage(v)
	await ir(junto_armario(g))
	m.modulo("pueblos").deposito_cambia(g.clave, "a", 5 - g.armario.almacen_cuantos("a"))
	await q(0.6)
	m.mochila.contenido.clear()
	await tomar_del_armario(g, false)
	await tomar_del_armario(g, false)
	await q(0.6)
	ok(cuantos("a") == 2 and g.armario.almacen_cuantos("a") == 3, "saco 2 de 5: tengo %d y quedan %d" % [cuantos("a"), g.armario.almacen_cuantos("a")])
	return {"g": g.clave}


func mira_un_armario(d: Dictionary) -> void:
	var a: Node3D = m.modulo("pueblos").garages[d["g"]].armario
	ok(a.almacen_cuantos("a") == 3, "aquí también quedan 3 (%d)" % a.almacen_cuantos("a"))


## Con la ventana de verdad.
func tomar_del_armario(g: Node3D, todo: bool) -> void:
	var w: CanvasLayer = ventana(g)
	w._pasar(todo)
	await q(0.1)
	w.cerrar()
	await process_frame


func junto_armario(g: Node3D) -> Vector3:
	var p: Vector3 = g.armario.global_position
	var al_centro: Vector3 = g.global_position - p
	al_centro.y = 0.0
	return Vector3(p.x, g.global_position.y + 0.1, p.z) + al_centro.normalized() * 1.1


func ventana(g: Node3D) -> CanvasLayer:
	m.abrir_almacen(g.armario)
	var w: CanvasLayer = get_nodes_in_group("ventana_almacen").back()
	w.lado = 1
	w.elegido[1] = maxi(w.tipos[1].find("a"), 0)
	return w


## El anfitrión prepara, los dos se ponen en el sitio, se quedan sordos un momento y agarran lo mismo.
func carrera(cosa: String) -> void:
	if rol == "host":
		var a := FileAccess.open(carpeta + "/senal_datos", FileAccess.WRITE)
		a.store_string(var_to_str(await call("pone_" + cosa)))
		a.close()
		dar("carrera_" + cosa)
	else:
		await senal("carrera_" + cosa, 60.0)
	var d: Dictionary = str_to_var(FileAccess.get_file_as_string(carpeta + "/senal_datos"))
	if d.is_empty():
		return
	var toma: Callable = await call("alista_" + cosa, d)
	m.mochila.contenido.clear()
	var el_otro := "cliente" if rol == "host" else "host"
	dar("ya_%s_%s" % [cosa, rol])
	await senal("ya_%s_%s" % [cosa, el_otro], 40.0)
	multiplayer_poll = false
	await q(0.4)
	var hubo: bool = toma.is_valid()
	if hubo:
		toma.call()
	ok(hubo, "carrera %s: los dos lo agarramos" % cosa)
	await q(0.4)
	multiplayer_poll = true
	await q(1.5)
	var mio: int = call("tengo_" + cosa)
	var b := FileAccess.open(carpeta + "/senal_tengo_%s_%s.tmp" % [cosa, rol], FileAccess.WRITE)
	b.store_string(str(mio))
	b.close()
	dar("fuera_%s_%s" % [cosa, rol])
	await senal("fuera_%s_%s" % [cosa, el_otro], 20.0)
	var suyo := int(FileAccess.get_file_as_string(carpeta + "/senal_tengo_%s_%s.tmp" % [cosa, el_otro]))
	ok((mio > 0) != (suyo > 0) and (d.get("total", 0) == 0 or mio + suyo == d["total"]), "carrera %s: solo uno se lo queda (yo %d, el otro %d)" % [cosa, mio, suyo])
	if has_method("queda_" + cosa):
		call("queda_" + cosa, d)


func pone_armario() -> Dictionary:
	var g := garage(0)
	m.modulo("pueblos").deposito_cambia(g.clave, "a", 4 - g.armario.almacen_cuantos("a"))
	return {"g": g.clave, "total": 4}


func alista_armario(d: Dictionary) -> Callable:
	var g: Node3D = m.modulo("pueblos").garages[d["g"]]
	await ir(junto_armario(g))  # más lejos, la ventana se cierra sola
	await hasta(func(): return g.armario.almacen_cuantos("a") == 4)
	return ventana(g)._pasar.bind(true)


func tengo_armario() -> int:
	return cuantos("a")


func queda_armario(d: Dictionary) -> void:
	var w: CanvasLayer = get_nodes_in_group("ventana_almacen").back()
	ok(m.modulo("pueblos").garages[d["g"]].armario.almacen_cuantos("a") == 0 and w.tipos[1].find("a") < 0, "carrera armario: vacío para los dos, también en la ventana")
	w.cerrar()


func pone_mueble() -> Dictionary:
	var x := await con_botin(false, 0)
	return {"k": x.clave(), "p": x.global_position} if x else {}


func alista_mueble(d: Dictionary) -> Callable:
	await ir(d["p"] + Vector3(0.7 if rol == "host" else -0.7, 0.1, 0.7))
	await hasta(func(): return mueble_de(d["k"]) != null, 12.0)
	var x := mueble_de(d["k"])
	return x.usar.bind(m) if x and not x.registrado else Callable()


func tengo_mueble() -> int:
	return en_mochila()


func pone_mueble_viejo() -> Dictionary:
	var x := await con_botin(true, 0)
	return {"k": x.clave(), "p": x.global_position} if x else {}


func alista_mueble_viejo(d: Dictionary) -> Callable:
	return await alista_mueble(d)


func tengo_mueble_viejo() -> int:
	return en_mochila()


func pone_desmonte() -> Dictionary:
	var x := desmontable()
	return {"c": x.get_meta("casilla")} if x else {}


func alista_desmonte(d: Dictionary) -> Callable:
	return m.desmontar_mueble.bind(m.desmontables[d["c"]]) if m.desmontables.has(d["c"]) else Callable()


func tengo_desmonte() -> int:
	return en_mochila()


func pone_balde() -> Dictionary:
	var b: Node3D = m.modulo("hogar").balde
	await ir(sitio_llano(0))
	b._tomar(6.0, "cloudy")
	await q(0.3)
	b.dejar()
	await q(0.5)
	return {"p": cerca_de(get_nodes_in_group("baldes").filter(func(s): return s.dejado), 0)[0].global_position}


func alista_balde(d: Dictionary) -> Callable:
	await ir(sitio_llano(0) + Vector3(0.8 if rol == "cliente" else 0.0, 0, 0))
	var l := cerca_de(get_nodes_in_group("baldes").filter(func(s): return s.dejado and s.global_position.distance_to(d["p"]) < 0.5), 0)
	return m.modulo("hogar").balde.coger.bind(l[0]) if not l.is_empty() else Callable()


func tengo_balde() -> int:
	return int(m.modulo("hogar").balde._lleva)


func queda_balde(d: Dictionary) -> void:
	ok(get_nodes_in_group("baldes").filter(func(s): return s.dejado and s.global_position.distance_to(d["p"]) < 0.5).is_empty(), "carrera balde: ya no está en el suelo")


# ---------------------------------------------------------------- ropa y mochila

func hace_ropa(_v: int) -> Dictionary:
	var o: Dictionary = m.OBJETOS
	var r: Node = m.modulo("frio").ropero
	var d := {}
	m.mochila.contenido.clear()  # con peso de más no entra toda la ropa, y lo que no entra no queda puesto
	await q(1.2)
	var hechos := {}
	for tipo in o:
		if not o[tipo].has("prenda") or hechos.has(o[tipo]["prenda"][0]) or r.puesto(o[tipo]["prenda"][0]) != "":
			continue
		hechos[o[tipo]["prenda"][0]] = true
		m.recoger(tipo, 1)
		r.usar(tipo, o[tipo])
		d[o[tipo]["prenda"][0]] = o[tipo]["prenda"][1]
	await q(1.2)  # (el ropero se saca lo que no entró en la mochila)
	print("[%s] me pongo %s (mochila %.1f/%.1f kg)" % [rol, d, m.mochila.peso_total(), m.mochila.peso_maximo()])
	for lugar in d:
		if r.puesto(lugar) == "":
			ok(false, "no me entró en la mochila: %s" % lugar)
	return d


func mira_ropa(d: Dictionary) -> void:
	var e: Dictionary = otro().eleccion
	for lugar in d:
		ok(e.get(lugar, "") == d[lugar], "lleva puesto %s: %s" % [lugar, e.get(lugar, "")])


## Las mochilas son de cada uno: lo que recoge uno no le aparece al otro.
func hace_mochila(_v: int) -> Dictionary:
	m.recoger("botella", 1)
	return {"yo": cuantos("botella")}


func mira_mochila(d: Dictionary) -> void:
	ok(d["yo"] >= 1, "el otro tiene su botella y yo la mía (%d)" % cuantos("botella"))


# ---------------------------------------------------------------- techos

func techo(v: int) -> Node3D:
	var te: Node3D = m.modulo("techos")
	await hasta(func(): return te.techos.size() > 2, 15.0)
	var l: Array = te.techos.filter(func(t): return not t.pasos.is_empty())
	l.sort_custom(func(a, b): return a.clave(0) < b.clave(0))
	return l[mini(v, l.size() - 1)] if not l.is_empty() else null


func hace_trampilla(v: int) -> Dictionary:
	var t := await techo(v)
	if t == null:
		ok(false, "hay trampillas")
		return {}
	t.terminar_ya()
	var p: Node3D = t.pasos[0]
	await ir(p.global_position + Vector3(0, 0.2, 0))
	var nuevo := 3 if v == 1 else 2
	m.modulo("techos").cambiar(t.clave(0), nuevo, false)
	return {"k": t.clave(0), "e": nuevo, "p": p.global_position}


func mira_trampilla(d: Dictionary) -> void:
	ok(int(m.modulo("techos")._cambios.get(d["k"], -1)) == d["e"], "trampilla %s apuntada en %d" % [d["k"], d["e"]])
	await ir(d["p"] + Vector3(0, 0.2, 0))
	var est := [-1]
	await hasta(func():
		for t in m.modulo("techos").techos:
			for i in t.pasos.size():
				if t.clave(i) == d["k"]:
					est[0] = t.pasos[i].estado
		return est[0] == d["e"], 25.0)  # (la casa puede tardar en montarse)
	if est[0] != d["e"]:
		print("[%s] techos a la vista: %d, yo en %s, voy a %s" % [rol, m.modulo("techos").techos.size(), j.global_position, d["p"]])
	ok(est[0] == d["e"], "y se ve así: %d" % est[0])


## Un punto alto (piso de arriba, ático o azotea) donde el jugador se queda de pie.
func alto(v: int) -> Vector3:
	var ca: Node3D = m.modulo("casas")
	var salta := v
	for i in ca.edificios.size():
		var e: Node3D = ca.edificios[i]
		if e.pisos.size() < 2:
			continue
		if salta > 0:
			salta -= 1
			continue
		await ir_a_casa(i)
		var c: Vector2 = e.rect.get_center()
		var esp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
		for k in 60:
			var x := c + Vector2.from_angle(k * 2.4) * (0.06 * k)
			var r := esp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x.x, 5.6, x.y), Vector3(x.x, 2.0, x.y), 1 | 32, [j.get_rid()]))
			if not r.is_empty() and absf(r["position"].y - 3.0) < 0.3:
				await ir(r["position"] + Vector3(0, 0.1, 0))
				await q(0.5)
				if j.global_position.y > 2.7:
					return j.global_position
	return Vector3.ZERO


func hace_azotea(v: int) -> Dictionary:
	var p := await alto(v)
	ok(p.y > 2.7, "estoy arriba, a %.2f m" % p.y)
	return {"p": p}


func mira_azotea(d: Dictionary) -> void:
	var p: Vector3 = d["p"]
	var e: Node3D = m.modulo("casas").en(p)
	ok(await hasta(func(): return absf(otro().global_position.y - p.y) < 0.15, 4.0), "lo veo a su altura: %.2f / %.2f" % [otro().global_position.y, p.y])
	if e == null:
		ok(false, "está en una casa")
		return
	var c: Vector2 = e.rect.get_center()
	await ir(Vector3(e.rect.end.x + 3.0, 0.2, c.y))
	await q(2.0)
	print("[%s] fuera: tapado %s, etiqueta %.2f" % [rol, otro()._tapado, otro().etiqueta.modulate.a])
	ok(otro().modelo.visible != m.modulo("casas")._no_se_ve(otro().global_position), "desde la calle: visible solo si su piso se dibuja")
	if DisplayServer.get_name() == "headless":  # (con ventana nunca: la primera persona atrapa el ratón)
		m.cambiar_vista()
		await q(2.0)
		ok(otro().modelo.visible and not otro()._tapado and not e.piso_oculto(1) and e.techo.get_meta("fundido", 0.0) < 0.1,
				"primera persona desde la calle: el techo y su piso están, y él también")
		m.cambiar_vista()
		await q(1.0)
	await ir(Vector3(c.x, 0.2, c.y))
	await q(2.0)
	ok(otro()._tapado and not otro().modelo.visible, "yo abajo, él en el piso de arriba: no se le ve flotando")
	await ir(p + Vector3(0.0, 0.1, 0))
	await q(2.0)
	print("[%s] arriba: yo a %.2f, él a %.2f, piso oculto %s" % [rol, j.global_position.y, otro().global_position.y, e.piso_oculto(1)])
	ok(not otro()._tapado and otro().modelo.visible, "arriba los dos: se le ve")


## Ático, tejado o azotea, y escalera exterior: a su altura, y a través del techo no.
func hace_zona_atico(v: int) -> Dictionary:
	return await hace_zona("atico", v)


func hace_zona_techo(v: int) -> Dictionary:
	return await hace_zona("techo", v)


func hace_zona_fuera(v: int) -> Dictionary:
	return await hace_zona("fuera", v)


func hace_zona(zona: String, v: int) -> Dictionary:
	await techo(0)
	var te: Node3D = m.modulo("techos")
	var salta := v
	for i in m.modulo("casas").edificios.size():
		var e: Node3D = m.modulo("casas").edificios[i]
		await ir_a_casa(i)
		await hasta(func(): return e.alto != null, 12.0)
		if e.alto == null:
			continue
		e.alto.terminar_ya()
		for n in e.alto.plan.nodos:
			var p: Vector3 = e.transform * (n["p"] as Vector3)
			if p.y < 1.8 or e.alto.zona_de(p) != zona:
				continue
			await ir(p + Vector3(0, 0.15, 0))
			await q(0.8)
			if absf(j.global_position.y - p.y) > 0.6 or e.alto.zona_de(j.global_position) != zona:
				continue
			if salta > 0:
				salta -= 1
				break
			print("[%s] %s en la casa %d, a %.2f m" % [rol, zona, i, j.global_position.y])
			return {"zona": zona, "i": i, "p": j.global_position}
	ok(false, "hay donde ponerse: %s" % zona)
	return {}


func mira_zona_atico(d: Dictionary) -> void:
	await mira_zona(d)


func mira_zona_techo(d: Dictionary) -> void:
	await mira_zona(d)


func mira_zona_fuera(d: Dictionary) -> void:
	await mira_zona(d)


func mira_zona(d: Dictionary) -> void:
	if d.is_empty():
		return
	var p: Vector3 = d["p"]
	var e: Node3D = await ir_a_casa(d["i"])
	await hasta(func(): return e.alto != null, 15.0)
	ok(await hasta(func(): return absf(otro().global_position.y - p.y) < 0.2, 5.0), "%s: a su altura %.2f / %.2f" % [d["zona"], otro().global_position.y, p.y])
	if e.alto == null:
		ok(false, "el techo de la casa %d está montado" % d["i"])
		return
	e.alto.terminar_ya()
	var c: Vector2 = e.rect.get_center()
	await ir(Vector3(c.x, 0.2, c.y))
	await q(2.5)
	var fundido: float = e.techo.get_meta("fundido", 0.0)
	print("[%s] yo abajo (y %.2f): fundido %.2f, tapado %s" % [rol, j.global_position.y, fundido, otro()._tapado])
	if d["zona"] == "fuera":
		ok(otro().modelo.visible, "en la escalera de fuera se le ve")
	else:
		ok(otro().modelo.visible == (fundido < 0.5), "yo abajo: se le ve solo si se dibuja el tejado")
	await ir(Vector3(e.rect.end.x + 5.0, 0.2, c.y))
	await q(2.5)
	ok(otro().modelo.visible == not m.modulo("casas")._no_se_ve(otro().global_position), "desde la calle: visible %s, tejado fundido %.2f" % [otro().modelo.visible, e.techo.get_meta("fundido", 0.0)])
	await ir(p + Vector3(0, 0.15, 0))
	await q(2.5)
	ok(otro().modelo.visible and absf(j.global_position.y - otro().global_position.y) < 0.5, "junto a él: se le ve (yo %.2f, él %.2f)" % [j.global_position.y, otro().global_position.y])


## Un ruido de las manos (aquí, una tela) nace en el ordenador del otro en el mismo punto.
func hace_sonido(_v: int) -> Dictionary:
	await ir(inicio + Vector3(0, 0.1, 0))
	var p := j.global_position + Vector3.UP
	_repite_sonido(p)
	return {"p": p}


func _repite_sonido(p: Vector3) -> void:
	for k in 30:
		red.extra.hogar.emitir("techos/forzar", p, &"Suspenso", 0.0, 1.0, 45.0)
		await q(0.4)


func mira_sonido(d: Dictionary) -> void:
	await ir(d["p"] + Vector3(2, 0, 0))
	var hay := func(): return root.find_children("*", "AudioStreamPlayer3D", true, false).any(
			func(a): return a.playing and a.global_position.distance_to(d["p"]) < 0.1 and a.bus == &"Suspenso")
	ok(await hasta(hay, 6.0), "se oye aquí, en su sitio")


# ---------------------------------------------------------------- fotos (mira el que tiene ventana; el otro posa)

## Cámara propia a la altura de los ojos: la primera persona de verdad atrapa el ratón.
func ojos(de: Vector3, a: Vector3, cual: String) -> void:
	var c := Camera3D.new()
	c.fov = 65.0
	m.add_child(c)
	c.look_at_from_position(de, a)
	var antes := root.get_camera_3d()
	c.make_current()
	await q(0.8)
	await foto(cual)
	antes.make_current()
	c.queue_free()
	await q(0.3)


func fotos_host() -> void:
	if DisplayServer.get_name() != "headless":
		await posa_mirando()
	else:
		await posar()


func fotos_cliente() -> void:
	await fotos_host()


func posar() -> void:
	await ir(inicio + Vector3(1.5, 0.1, 0))
	await hace_ropa(0)
	await hace_balde(1)
	dar("pose_1")
	await senal("vista_1", 60.0)
	var p := await alto(0)
	FileAccess.open(carpeta + "/senal_pos", FileAccess.WRITE).store_string(var_to_str(p))
	dar("pose_2")
	await senal("vista_2", 60.0)


func posa_mirando() -> void:
	await senal("pose_1", 40.0)
	await q(2.0)
	var o := otro().global_position
	await ir(o + Vector3(-1.6, 0.1, 0.3))
	await q(1.5)
	await foto("1_ropa_arriba")
	await ojos(o + Vector3(0.6, 1.5, 2.4), o + Vector3(0, 0.95, 0), "2_ropa_cerca")
	if red.es_anfitrion():
		m.reloj.minutos = 23.0 * 60.0
		await q(4.0)
		await foto("3_noche")
		m.reloj.minutos = 13.0 * 60.0
	dar("vista_1")
	await senal("pose_2", 40.0)
	await q(1.0)
	var p: Vector3 = str_to_var(FileAccess.get_file_as_string(carpeta + "/senal_pos"))
	var e: Node3D = m.modulo("casas").en(p)
	var c: Vector2 = e.rect.get_center()
	await ir(Vector3(e.rect.end.x + 3.0, 0.2, c.y))
	await q(3.0)
	await foto("4_desde_la_calle")
	await ojos(Vector3(e.rect.end.x + 7.0, 1.7, e.rect.end.y + 7.0), Vector3(c.x, 3.0, c.y), "5_calle_ojos")
	await ir(Vector3(c.x, 0.2, c.y))
	await q(3.0)
	await foto("6_yo_abajo")
	await ir(p + Vector3(0, 0.1, 1.1))
	await q(3.0)
	await foto("7_arriba_los_dos")
	dar("vista_2")

extends Node
## EL AGUA DE LAS CASAS (interruptor "agua_casas" del menú F9). Lo crea el módulo "hogar".
##   - E: beber · mantener E: lavarse · R: llenar o quitar el tapón (en el inodoro, beber de la cisterna).
##   - Con el balde en la mano, E lo llena (scripts/3d/hogar/balde.gd).
##   - Cada casa tiene lo que quedó en sus cañerías: cuando se acaba, se acabó para todos sus grifos. Lo que dejaste
##     en la bañera sigue ahí. Las bombas sacan de un pozo: no se acaban, pero no es agua de fiar.
## Cada fuente es un nodo fuente_agua.gd; aquí están los números, lo que se recuerda y lo que hace el jugador.

const PoseSentado = preload("res://scripts/3d/vehiculos/pose_sentado.gd")
const Fuente = preload("res://scripts/3d/hogar/fuente_agua.gd")

# ---------------------------------------------------------------- NÚMEROS
const CASAS_SECAS := 0.35  # parte de las casas sin una gota en las cañerías
const LITROS_CASA := [20.0, 160.0]
const CASAS_TURBIAS := 0.45  # parte de las casas con agua dudosa
const BANERAS_LLENAS := 0.25  # parte de las bañeras que alguien dejó llenas "por si acaso"
const TRAGO := 0.5  # litros por vez
const SED := 12.0
## Lo que te hace beber cada agua. mal = probabilidad de que te siente mal.
const BEBER := {"clean": {"mal": 0.0}, "cloudy": {"mal": 0.25, "salud": [4.0, 9.0], "energia": 12.0}, "glowing": {"mal": 0.0, "radiacion": 12.0}}
## Radiación que quita (o pone) lavarse, por agua; la ducha o la bañera llena, el doble.
const LAVAR := {"clean": -8.0, "cloudy": -4.0, "glowing": 6.0}
const LAVADOS_AL_DIA := 3  # a partir de ahí ya no estás más limpio
const SEG_LAVAR := 2.8
const SEG_MANTENER := 0.32
const DESAGUE := 5.0  # veces más rápido que llenar

const COLOR := {"clean": Color(0.52, 0.7, 0.72, 0.42), "cloudy": Color(0.36, 0.31, 0.16, 0.8), "glowing": Color(0.42, 0.78, 0.2, 0.72)}
const SECO := ["The pipes cough up rust and an apology.", "Dry. Water is scheduled for Thursday. It has been scheduled for Thursday since 1986.",
	"Nothing. Somewhere a valve belongs to someone important."]
const BUENA := ["Cold and clean. Suspicious, but clean.", "Water. The Party is generous today.", "It tastes of pipe. Good pipe."]
const TURBIA := ["It tastes of pipe, moss and paperwork.", "Brown is a flavour.", "You drink with your teeth closed, as a filter."]
const BRILLA := ["It glows on the way down.", "Warm. It should not be warm.", "Your teeth hum. The water approves of you."]
const CISTERNA := ["Technically, the cleanest water in the house. Tell no one."]

var mundo: Node3D
var hogar: Node3D
var datos := {}  # clave de la fuente -> {"l": litros, "q": calidad, "red": calidad que saca, "abierta", "tapon", "tocada"}
var casas := {}  # clave de la casa -> {"l": litros en las cañerías, "q": calidad, "tocada"}
var vivas := {}  # clave -> fuente_agua.gd (las que están montadas)
var _discos := {}
var _materiales := {}
var _pulsando: Node3D
var _t_pulsado := 0.0
var _lavados := 0
var _dia := -1
var _mal := 0.0  # s para que el agua turbia pase factura


func activa() -> bool:
	return Fisica.on("agua_casas")


# ---------------------------------------------------------------- montar

## Un mueble con agua (o una piscina) acaba de aparecer. Devuelve su fuente, o null si no es de agua.
func montar(m: Node3D, tipo: String, casa_en = null) -> Node3D:
	if not Fuente.TIPOS.has(tipo):
		return null
	var f: Node3D = Fuente.new()
	f.agua = self
	f.mueble = m
	f.tipo = tipo
	f.t = Fuente.TIPOS[tipo]
	f.clave = m.clave()
	if not f.t.has("pozo") and tipo != "piscina":
		f.casa = _casa(casa_en if casa_en is Vector3 else m.global_position)
	if not datos.has(f.clave):
		datos[f.clave] = _nuevo_dato(f)
	vivas[f.clave] = f
	f.tree_exiting.connect(func(): if vivas.get(f.clave) == f: vivas.erase(f.clave))
	m.add_child(f)
	return f


func _azar(clave: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("agua_%s_%d" % [clave, int(mundo.get("semilla_mapa")) if mundo.get("semilla_mapa") != null else 0])
	return r


func _casa(p: Vector3) -> String:
	var k := "%d_%d" % [roundi(p.x), roundi(p.z)]
	if not casas.has(k):
		var r := _azar(k)
		var seca := r.randf() < CASAS_SECAS
		var l := 0.0 if seca else snappedf(r.randf_range(LITROS_CASA[0], LITROS_CASA[1]), 1.0)
		var q := "cloudy" if r.randf() < CASAS_TURBIAS else "clean"
		casas[k] = {"l": l, "q": "glowing" if _radiactivo(p) else q}
	return k


func _radiactivo(p: Vector3) -> bool:
	for z in get_tree().get_nodes_in_group("zonas_radiactivas"):
		if z.nivel_en(p) > 0.0 or Vector2(z.global_position.x - p.x, z.global_position.z - p.z).length() < 34.0:
			return true
	return false


func _nuevo_dato(f: Node3D) -> Dictionary:
	var p: Vector3 = f.mueble.global_position
	if f.tipo == "piscina":
		return f.mueble.dato_inicial()
	var red := "glowing" if _radiactivo(p) else "cloudy"
	if f.t.has("cisterna"):
		return {"l": f.t["litros"], "q": casas[f.casa]["q"], "red": red}
	var r := _azar(f.clave)
	if f.tipo == "banera_patas" and r.randf() < BANERAS_LLENAS:
		return {"l": snappedf(r.randf_range(35.0, 95.0), 1.0), "q": red, "red": red}
	return {"l": 0.0, "q": "clean", "red": red}


# ---------------------------------------------------------------- dibujo

## Disco de radio 1 con los lados más o menos cuadrados (e = 2 es un círculo; 9, casi un rectángulo).
func disco(e: float) -> ArrayMesh:
	if not _discos.has(e):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		var n := 40
		for i in n:
			for a in [-1, i, i + 1]:
				var q := Vector3.ZERO
				if a >= 0:
					var g: float = TAU * a / n
					q = Vector3(signf(cos(g)) * pow(absf(cos(g)), 2.0 / e), 0, signf(sin(g)) * pow(absf(sin(g)), 2.0 / e))
				st.add_vertex(q)
		_discos[e] = st.commit()
	return _discos[e]


func material(q: String) -> ShaderMaterial:
	if not _materiales.has(q):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/agua_pileta.gdshader")
		m.set_shader_parameter("color", COLOR[q])
		m.set_shader_parameter("mugre", {"clean": 0.0, "cloudy": 1.0, "glowing": 0.4}[q])
		m.set_shader_parameter("brillo", 0.5 if q == "glowing" else 0.0)
		_materiales[q] = m
	return _materiales[q]


# ---------------------------------------------------------------- teclas

func balde() -> Node:
	return hogar.balde if hogar.balde and hogar.balde.en_mano() else null


func hay_balde() -> bool:
	return balde() != null


## Beber ya, sin pasar por la tecla mantenida (la pileta que todavía no registraste).
func beber_de(f: Node3D) -> void:
	if not mundo.subir_bajar.ocupado:
		_beber(f)


func texto(f: Node3D) -> String:
	var l := pistas_de(f)
	return String(l[0]["texto"]).to_lower() if not l.is_empty() else ""


func pistas_de(f: Node3D) -> Array:
	var b := balde()
	if b:
		var lb: Array = []
		if b.litros() < b.CABE - 0.5 and f.hay_agua():
			lb.append({"accion": "interactuar", "texto": "Fill the bucket", "detalle": _como(f)})
		elif b.litros() > 0.5 and f.t["litros"] > 0.0 and not f.t.has("cisterna") and f.tipo != "piscina":
			lb.append({"accion": "interactuar", "texto": "Pour the bucket into the " + String(f.t["nombre"])})
		return lb
	var conocida: bool = f.dato().has("tocada") or f.litros() >= 0.3
	var lista: Array = []
	if f.t.has("cisterna"):
		lista.append({"accion": "interactuar", "texto": "Flush", "detalle": "" if f.litros() > 3.0 else "empty"})
		if f.litros() >= TRAGO:
			lista.append({"accion": "reparar", "texto": "Drink from the cistern", "detalle": f.dato()["q"]})
		return lista
	if f.tipo == "ducha":
		lista.append({"accion": "interactuar", "texto": "Shower" if f.hay_agua() or not conocida else "Try the shower", "detalle": _como(f) if conocida else ""})
		return lista
	if conocida and not f.hay_agua():
		lista.append({"accion": "interactuar", "texto": "Try the tap", "detalle": "dry"})
		return lista
	lista.append({"accion": "interactuar", "texto": "Drink", "detalle": ("%s · hold to wash" % _como(f)) if conocida else "hold to wash"})
	if f.t["litros"] > 0.0 and not f.t.has("pozo") and f.tipo != "piscina":
		if f.abierta():
			lista.append({"accion": "reparar", "texto": "Close the tap"})
		elif f.parte() > 0.1:
			lista.append({"accion": "reparar", "texto": "Pull the plug"})
		else:
			lista.append({"accion": "reparar", "texto": "Fill the " + String(f.t["nombre"])})
	return lista


func _como(f: Node3D) -> String:
	return f.calidad()


## E sobre una fuente.
func usar(f: Node3D) -> void:
	if mundo.subir_bajar.ocupado:
		return
	var b := balde()
	if b:
		b.en_fuente(f)
	elif f.t.has("cisterna"):
		_tirar_cadena(f)
	elif f.tipo == "ducha":
		_lavarse(f)
	else:
		_pulsando = f
		_t_pulsado = 0.0


## R sobre una fuente.
func segundo(f: Node3D) -> void:
	if mundo.subir_bajar.ocupado or balde():
		return
	var d: Dictionary = f.dato()
	if f.t.has("cisterna"):
		if f.litros() >= TRAGO:
			_beber(f)
		return
	if f.tipo in ["ducha", "piscina"] or f.t.has("pozo"):
		return
	_tocar(f)
	if f.abierta():
		d["abierta"] = false
	elif f.vaciandose():
		d["tapon"] = false
	elif f.parte() > 0.1:
		d["tapon"] = true
		_sonar("hogar/desague", f, -2.0)
	elif f.hay_presion():
		if f.litros() < 0.3:
			d["q"] = f.de_la_red()
		d["abierta"] = true
	else:
		_seco(f)
		return
	f.mirar()
	contar(f)


func _tocar(f: Node3D) -> void:
	f.dato()["tocada"] = true
	if f.casa != "":
		casas[f.casa]["tocada"] = true


func _seco(f: Node3D) -> void:
	_tocar(f)
	mundo.modulo("muebles").sonar("canilla", f.global_position, 0.35, 0.6)
	mundo.mostrar_mensaje(SECO.pick_random(), 2.6)


# ---------------------------------------------------------------- lo que pasa con el tiempo

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if _pulsando != null:
		if not is_instance_valid(_pulsando) or mundo.subir_bajar.ocupado:
			_pulsando = null
		else:
			_t_pulsado += delta
			var f := _pulsando
			if not Input.is_action_pressed("interactuar"):
				_pulsando = null
				_beber(f)
			elif _t_pulsado > SEG_MANTENER:
				_pulsando = null
				_lavarse(f)
	if _mal > 0.0:
		_mal -= delta
		if _mal <= 0.0:
			_sentar_mal()
	for k in vivas:
		var f: Node3D = vivas[k]
		if f.tipo == "piscina":
			continue
		if f.abierta():
			_llenar(f, delta)
		elif f.vaciandose():
			f.dato()["l"] = maxf(0.0, f.litros() - f.t["caudal"] * DESAGUE * delta * 0.4)
			if f.litros() <= 0.0:
				f.dato()["tapon"] = false
				f.dato()["q"] = f.de_la_red()
			f.agitar(0.3)
		elif f.t.has("cisterna") and f.litros() < f.t["litros"] and f.hay_presion():
			var c: float = minf(f.t["caudal"] * delta, f.t["litros"] - f.litros())
			_mezclar(f, sacar_red(f, c), f.de_la_red())


func _llenar(f: Node3D, delta: float) -> void:
	var antes: float = f.litros()
	var q: String = f.de_la_red()
	_mezclar(f, sacar_red(f, minf(f.t["caudal"] * delta, f.t["litros"] - antes)), q)
	f.agitar(1.0)
	var llena: bool = f.litros() >= f.t["litros"] - 0.01
	if llena or not f.hay_presion():
		f.dato()["abierta"] = false
		f.mirar()
		if mundo.jugador.global_position.distance_to(f.global_position) < 7.0:
			mundo.mostrar_mensaje("The %s is full" % f.t["nombre"] if llena else "The tap spits, sighs and stops. That was all the water.", 2.2)
		contar(f)


## Saca litros de las cañerías (o del pozo). Devuelve los que de verdad salieron.
func sacar_red(f: Node3D, l: float) -> float:
	if f.t.has("pozo"):
		return l
	if f.casa == "":
		return 0.0
	var c: Dictionary = casas[f.casa]
	var s := minf(l, c["l"])
	c["l"] -= s
	c["tocada"] = true
	return s


## Entra agua en la fuente: si hay de la mala, manda la mala.
func _mezclar(f: Node3D, l: float, q: String) -> void:
	var d: Dictionary = f.dato()
	d["q"] = q if d["l"] < 0.3 else peor(d["q"], q)
	d["l"] = minf(d["l"] + l, f.t["litros"])


static func peor(a: String, b: String) -> String:
	for q in ["glowing", "cloudy"]:
		if q in [a, b]:
			return q
	return "clean"


## Coge litros para usarlos ya: del grifo si hay presión; si no, de lo que haya dentro. Devuelve [litros, calidad].
func coger(f: Node3D, l: float) -> Array:
	_tocar(f)
	if f.hay_presion() and not f.t.has("cisterna"):
		var q: String = f.de_la_red()
		return [sacar_red(f, l), q]
	var s := minf(l, f.litros())
	f.dato()["l"] -= s
	f.agitar(0.8)
	return [s, f.dato()["q"]]


func echar(f: Node3D, l: float, q: String) -> void:
	_tocar(f)
	_mezclar(f, l, q)
	f.agitar(1.0)
	contar(f)


# ---------------------------------------------------------------- beber, lavarse, tirar de la cadena

func _tirar_cadena(f: Node3D) -> void:
	_tocar(f)
	if f.litros() < 3.0:
		mundo.modulo("muebles").sonar("canilla", f.global_position, 0.3, 0.6)
		mundo.mostrar_mensaje("The chain rattles. Nothing comes down.", 2.0)
		return
	f.dato()["l"] = 0.0
	f.mueble.cadena(mundo)
	contar(f)


func _beber(f: Node3D) -> void:
	if not f.hay_agua():
		_seco(f)
		return
	var del_grifo: bool = f.hay_presion() and not f.t.has("cisterna")
	var c: Dictionary = {}
	if del_grifo and not f.abierta():
		c = {"chorro": f.mueble.chorro()}
		mundo.modulo("muebles").sonar("bomba" if f.t.has("pozo") else "canilla", f.global_position, 0.7)
	var hecho := await _con_las_manos(f, 1.5, true, del_grifo)
	if c.has("chorro") and is_instance_valid(c["chorro"]):
		var p: CPUParticles3D = c["chorro"]
		p.emitting = false
		get_tree().create_timer(1.0).timeout.connect(func(): if is_instance_valid(p): p.queue_free())
	if not hecho or not is_instance_valid(f):
		return
	var r := coger(f, TRAGO)
	contar(f)
	tragar(r[1], CISTERNA if f.t.has("cisterna") and r[1] != "glowing" else [])


## Lo que te hace un trago de esa agua (sirve para cualquier fuente, y para la cantimplora cuando la haya).
func tragar(q: String, frases: Array = []) -> void:
	var n: Dictionary = BEBER[q]
	mundo.supervivencia.sumar("sed", SED)
	if n.has("radiacion"):
		mundo.supervivencia.sumar("radiacion", n["radiacion"])
	if randf() < n["mal"]:
		_mal = randf_range(5.0, 9.0)
	if frases.is_empty():
		frases = {"clean": BUENA, "cloudy": TURBIA, "glowing": BRILLA}[q]
	mundo.mostrar_mensaje(frases.pick_random(), 2.4)


func _sentar_mal() -> void:
	if mundo.supervivencia.esta_muerto:
		return
	var n: Dictionary = BEBER["cloudy"]
	var dano: float = randf_range(n["salud"][0], n["salud"][1])
	mundo.supervivencia.sumar("salud", -dano)
	mundo.supervivencia.gastar_energia(n["energia"])
	mundo.hud.destello_dano()
	mundo.mostrar_mensaje("The water files a complaint with your stomach  −%d" % roundi(dano), 3.0)


func _lavarse(f: Node3D) -> void:
	var entera: bool = f.tipo in ["ducha", "piscina"] or (f.tipo == "banera_patas" and f.litros() >= 40.0)
	if not f.hay_agua():
		_seco(f)
		return
	var del_grifo: bool = f.hay_presion()
	var ch: CPUParticles3D = f.mueble.chorro() if del_grifo and not f.abierta() else null
	if ch:
		mundo.modulo("muebles").sonar("bomba" if f.t.has("pozo") else "canilla", f.global_position, 0.7)
	var hecho := await _con_las_manos(f, SEG_LAVAR, false, del_grifo)
	if is_instance_valid(ch):
		ch.emitting = false
		get_tree().create_timer(1.0).timeout.connect(func(): if is_instance_valid(ch): ch.queue_free())
	if not hecho or not is_instance_valid(f):
		return
	var r := coger(f, 8.0 if f.tipo == "ducha" else 2.0)
	contar(f)
	var s: Node = mundo.supervivencia
	s.mojado = clampf(s.mojado + (0.6 if entera else 0.15), 0.0, 1.0)
	s.altura_mojado = maxf(s.altura_mojado, 1.7 if entera else 0.0)
	if _dia != mundo.reloj.dia:
		_dia = mundo.reloj.dia
		_lavados = 0
	_lavados += 1
	var n: float = LAVAR[r[1]] * (2.0 if entera else 1.0)
	if n < 0.0 and _lavados > LAVADOS_AL_DIA:
		mundo.mostrar_mensaje("You are as clean as the law requires.", 2.2)
		return
	var antes: float = s.radiacion
	s.sumar("radiacion", n)
	if n > 0.0:
		mundo.mostrar_mensaje("You wash in it. Now you glow a little too.  +%d radiation" % roundi(n), 3.0)
	elif antes > 0.5:
		mundo.mostrar_mensaje("The dust goes down the drain.  −%d radiation" % roundi(antes - s.radiacion), 2.6)
	else:
		mundo.mostrar_mensaje("Clean hands, comrade. A clear conscience is separate.", 2.6)


## El gesto: las dos manos van al agua y vuelven a la cara. Devuelve false si te apartas a medias.
func _con_las_manos(f: Node3D, seg: float, beber: bool, del_grifo: bool) -> bool:
	var sb: Node = mundo.subir_bajar
	var j: CharacterBody3D = mundo.jugador
	sb.ocupado = true
	sb._quieto(j)
	var rig := PoseSentado.piezas_de(j)
	var boca: Vector3 = f.boca()
	var hecho := [true, -1]
	var veces := 1.0 if beber else 3.0
	await sb._animar(seg, func(u: float, k: float) -> void:
		if not hecho[0] or not is_instance_valid(f):
			return
		if Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo").length() > 0.5 and u > 0.15:
			hecho[0] = false
		sb._encarar(j, Vector3(boca.x, j.global_position.y, boca.z), k)
		var c := fposmod(u * veces, 1.0)
		var sube := smoothstep(0.38, 0.6, c) * (1.0 - smoothstep(0.9, 1.0, c))
		var frente := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
		var lado := frente.cross(Vector3.UP).normalized()
		var bajo := clampf((1.15 - (boca.y - j.global_position.y)) / 1.1, 0.0, 1.0)
		j.modelo.position.y = -0.42 * bajo * (1.0 - sube * 0.3)
		PoseSentado._girar(rig.tronco, Vector3(lerpf(-0.45 - bajo * 0.4, -0.12, sube), 0, 0), k)
		PoseSentado._girar(rig.cabeza, Vector3(lerpf(-0.2, 0.28 if beber else -0.15, sube), 0, 0), k)
		var cara: Vector3 = rig.cabeza.global_position + frente * 0.17 + Vector3(0, 0.03, 0)
		for s in ["izq", "der"]:
			var x := 1.0 if s == "der" else -1.0
			var roce := sin(u * 60.0) * 0.03 * x * (0.0 if beber else 1.0)
			var p: Vector3 = (boca + lado * x * 0.05).lerp(cara + lado * x * 0.045, sube) + Vector3(0, roce, 0)
			PoseSentado.ik(rig["hombro_" + s], rig["codo_" + s], Vector3(0, -0.245, -0.01), p, Vector3(x, -0.6, 0.3), 1.0, k)
		if bajo > 0.05:
			for s in ["izq", "der"]:
				var x := 1.0 if s == "der" else -1.0
				PoseSentado.ik(rig["muslo_" + s], rig["rodilla_" + s], Vector3(0, -rig.pantorrilla, -0.04), j.global_position + lado * x * 0.13 + Vector3(0, 0.05, 0), Vector3(x * 0.3, 0.2, 0) + frente, -1.0, k)
		var n := int(u * veces)
		if c > 0.55 and hecho[1] < n:
			hecho[1] = n
			Red.extra.hogar.emitir("hogar/trago" if beber else "hogar/lavarse", cara, &"Suspenso", -2.0, randf_range(0.94, 1.06), 9.0)
			if not beber:
				hogar.salpicadura(cara, 0.5)
			if not del_grifo:
				f.agitar(0.8))
	j.modelo.position.y = 0.0
	PoseSentado.soltar(j.modelo, rig)
	sb._soltar(j)
	sb.ocupado = false
	return hecho[0]


func _sonar(nombre: String, f: Node3D, db := 0.0) -> void:
	Red.extra.hogar.emitir(nombre, f.boca(), &"Suspenso", db, randf_range(0.95, 1.05), 14.0)


# ---------------------------------------------------------------- guardar y contar

## Lo que se guarda de una fuente (y de su casa), para la partida y para los demás.
func contar(f: Node3D) -> void:
	hogar._decir("agua", f.clave, [f.dato(), f.casa, casas.get(f.casa, {})], f.global_position)


func recibir(clave: String, v) -> void:
	if not (v is Array) or v.size() != 3 or not _vale(v[0]):
		return
	datos[clave] = v[0].duplicate()
	if v[1] is String and v[1] != "" and _vale(v[2]):
		casas[v[1]] = v[2].duplicate()
	if vivas.has(clave):
		vivas[clave].mirar()
		vivas[clave].agitar(0.6)


static func _vale(d) -> bool:
	return d is Dictionary and d.get("l") is float and is_finite(d["l"]) and d.get("q") in COLOR


func guardar() -> Dictionary:
	var a := {}
	var b := {}
	for k in datos:
		if datos[k].has("tocada"):
			a[k] = datos[k].duplicate()
			a[k].erase("abierta")
			a[k].erase("tapon")
	for k in casas:
		if casas[k].has("tocada"):
			b[k] = casas[k].duplicate()
	return {"fuentes": a, "casas": b}


func cargar(d: Dictionary) -> void:
	for k in d.get("casas", {}):
		if _vale(d["casas"][k]):
			casas[k] = d["casas"][k].duplicate()
	for k in d.get("fuentes", {}):
		if _vale(d["fuentes"][k]):
			datos[k] = d["fuentes"][k].duplicate()
			if vivas.has(k):
				vivas[k].mirar()

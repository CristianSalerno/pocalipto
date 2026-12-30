extends RefCounted
## Llevar algo a la rastra: la cuerda de remolque entre dos vehículos y los remolques con lanza (el acoplado
## del koljós y el tráiler de la lancha). Interruptor del menú F2: "vr_remolque" (VR-03 y VR-04).
##
## LA CUERDA (objeto "soga"). Se ata en el gancho de atrás o de adelante de un vehículo y después en el de otro.
##   El que se ató primero guarda `extra.cuerda = [nombre del otro, mi lado, su lado]` y hace la cuenta;
##   el otro guarda `extra.atado = [nombre del primero, mi lado, su lado]`. Lado: 1 = atrás, -1 = adelante.
##   Mientras alguien camina con la punta en la mano: `extra.punta = [quién, lado]`.
##   La cuerda solo tira (nunca empuja): cuando se estira, reparte un tirón entre los dos según lo que pesan.
##
## LOS REMOLQUES. `extra.tira` = quién lo lleva enganchado, `extra.mano` = quién lo lleva a mano (levantado de
##   la lanza). Las ruedas van sobre el eje y no resbalan de costado hasta que se les pide demasiado: por eso
##   marcha atrás dobla al revés y se cierra en tijera, como uno de verdad.
##
## LA LANCHA. Va sobre el tráiler (`extra.carga` en el tráiler, `extra.sobre` en el barco). Si el agua la
##   levanta, se va flotando sola; con la cama levantada (`extra.cama`) resbala aunque haya poca agua.

const LARGO := 4.5            # m de cuerda
const ALCANCE_PUNTA := 7.0    # m: hasta dónde llega quien camina con la punta en la mano
const TIRON_MAX := 2.5        # m: si se estira más que esto, se corta
const REMOLQUES := ["acoplado", "trailer"]
const CUERDA := preload("res://scripts/3d/vehiculos/cuerda.gd")
const OBJETOS := preload("res://datos/objetos.gd")
const LANZA_EN_MANO := 0.78   # altura de la lanza cuando la lleva una persona
const FRENO_SUELTO := 1.2     # m/s²: suelto se queda quieto hasta una cuesta de unos 7 grados
const CAMA_ANGULO := 0.25     # rad que se levanta la cama del tráiler
const CAMA_EJE := Vector3(0.0, 0.42, 1.25)  # por dónde bascula
const CUNA := Vector3(0.0, 0.52, -0.35)     # dónde descansa la quilla
const TOPE_TIJERA := 1.4      # rad entre el auto y el remolque

static var _llevo: Node3D = null  # el vehículo del que llevo la punta de la cuerda
static var _llevo_lado := 1.0


static func prendido() -> bool:
	return PesoVehiculo.on("remolque")


## ¿Tiene gancho? Los de cuatro ruedas de más de 150 kg.
static func apto(v: Node3D) -> bool:
	return not v.datos.agua and not v.datos.vuela and not v.es_moto() and v.masa >= 150.0 and not v.explotado and not v.volcado \
		and v.modelo != "supermercado" and not v.modelo in REMOLQUES


static func gancho_local(v: Node3D, lado: float) -> Vector3:
	var m: Vector3 = v.dibujo.marca("acople", Vector3.ZERO)
	if m != Vector3.ZERO and signf(m.z) == lado:
		return m
	return Vector3(0.0, 0.48, v._caja.get_center().z + lado * v.medio_largo)


static func gancho(v: Node3D, lado: float) -> Vector3:
	return v.global_transform * gancho_local(v, lado)


static func _por_nombre(v: Node3D, nombre: Variant) -> Node3D:
	if not nombre is String or nombre == "" or not v.get_parent():
		return null
	return v.get_parent().get_node_or_null(NodePath(String(nombre))) as Node3D


static func _plano(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z)


static func _tengo_cuerda(v: Node3D) -> bool:
	return v.mundo.mochila.cantidad(OBJETOS.OBJETOS["soga"].nombre) > 0


static func _ocupado(v: Node3D, lado: float) -> bool:
	for c in ["cuerda", "atado", "punta"]:
		var d: Variant = v.extra.get(c, null)
		if d is Array and d.size() >= 2 and float(d[1]) == lado:
			return true
	return lado > 0.0 and String(v.extra.get("remolque", "")) != ""


## De qué punta del vehículo está la persona (0 = de ninguna).
static func _lado_cerca(v: Node3D, radio := 1.5) -> float:
	var p: Vector3 = _plano(v.mundo.jugador.global_position)
	for lado in [1.0, -1.0]:
		if p.distance_to(_plano(gancho(v, lado))) < radio:
			return lado
	return 0.0


# --- La tecla G ---------------------------------------------------------------

## Qué se ofrece: [texto, qué, con quién, lado]. [] = nada. `tarde` = lo que va después de la rareza propia.
static func accion(v: Node3D, dentro: bool, tarde := false) -> Array:
	if not prendido() or v.mundo == null:
		return []
	if dentro:
		return _accion_dentro(v, tarde)
	if tarde:
		return []
	var arriba := _por_nombre(v, v.extra.get("sobre", ""))
	if arriba:
		v = arriba
	var yo := Red.mi_id()
	var p: Vector3 = _plano(v.mundo.jugador.global_position)
	var en_mano := _en_mano(v)
	if en_mano:
		var coche := _coche_para(en_mano)
		if coche:
			return ["Hitch the trailer", "enganchar", coche, en_mano]
		return ["Put the drawbar down", "bajar_lanza", en_mano, 0]
	if v.modelo in REMOLQUES:
		if p.distance_to(_plano(gancho(v, -1.0))) < 1.7:
			if String(v.extra.get("tira", "")) != "":
				return ["Unhitch the trailer", "desenganchar", v, 0]
			if int(v.extra.get("mano", 0)) in [0, yo]:
				return ["Lift the drawbar", "levantar_lanza", v, 0]
		if v.modelo == "trailer":
			if String(v.extra.get("carga", "")) == "":
				var b := _barco_cerca(v)
				if b:
					return ["Winch the boat up", "cargar", v, b]
			return ["Crank the bed down" if v.extra.get("cama", false) else "Crank the bed up", "cama", v, 0]
		return []
	if is_instance_valid(_llevo):
		if v == _llevo:
			return ["Take the rope back", "guardar_punta", v, 0]
		if apto(v):
			var lado := 1.0 if p.distance_to(_plano(gancho(v, 1.0))) < p.distance_to(_plano(gancho(v, -1.0))) else -1.0
			if p.distance_to(_plano(gancho(v, lado))) < 2.2 and not _ocupado(v, lado) and not v.extra.get("atado") is Array \
					and _plano(gancho(v, lado)).distance_to(_plano(gancho(_llevo, _llevo_lado))) < ALCANCE_PUNTA:
				return ["Tie the other vehicle", "atar", v, lado]
		return []
	if not apto(v) or v.mundo.jugador.empuja_a == v:
		return []
	var cerca := _lado_cerca(v)
	if cerca == 0.0:
		return []
	for c in ["cuerda", "atado"]:
		var d: Variant = v.extra.get(c, null)
		if d is Array and float(d[1]) == cerca:
			return ["Untie the rope", "desatar", v, c]
	if _ocupado(v, cerca) or v.extra.get("cuerda") is Array or v.extra.get("punta") is Array or not _tengo_cuerda(v):
		return []
	return ["Tie the tow rope", "atar_punta", v, cerca]


static func _accion_dentro(v: Node3D, tarde: bool) -> Array:
	if v.datos.agua:
		if not tarde and v.conduzco and String(v.extra.get("sobre", "")) == "" and absf(v.velocidad) < 4.0:
			for o in v.get_tree().get_nodes_in_group("vehiculos"):
				if o.modelo == "trailer" and String(o.extra.get("carga", "")) == "" and not o.explotado and _alcanza_barco(o, v):
					return ["Load onto the trailer", "cargar", o, v]
		return []
	if not v.conduzco or not apto(v):
		return []
	if not tarde:
		if absf(v.velocidad) < 3.0 and not _ocupado(v, 1.0):
			var t := _remolque_cerca(v)
			if t:
				return ["Hitch the trailer", "enganchar", v, t]
		return []
	if String(v.extra.get("remolque", "")) != "":
		return ["Drop the trailer", "soltar", v, 0]
	for c in ["cuerda", "atado"]:
		if v.extra.get(c) is Array:
			return ["Untie the rope", "desatar", v, c]
	return []


static func texto(v: Node3D, dentro: bool, tarde := false) -> String:
	var a := accion(v, dentro, tarde)
	return "" if a.is_empty() else String(a[0])


## Hace lo que dice el texto. true = se hizo algo.
static func usar(v: Node3D, dentro: bool, tarde := false) -> bool:
	var a := accion(v, dentro, tarde)
	if a.is_empty():
		return false
	var o: Node3D = a[2]
	var m: Node = v.mundo
	match String(a[1]):
		"atar_punta":
			m.mochila.quitar(OBJETOS.OBJETOS["soga"].nombre, 1)
			_llevo = o
			_llevo_lado = a[3]
			o.poner_extra("punta", [Red.mi_id(), a[3]])
			o._sonar("cadena", 0.5, 1.3)
			m.mostrar_mensaje("Rope tied. Walk to another vehicle and tie the other end", 3.5)
		"guardar_punta":
			_soltar_punta(o, false)
		"atar":
			var lleva := _llevo
			_llevo = null
			lleva.poner_extra("punta", null)
			lleva.poner_extra("cuerda", [String(o.name), _llevo_lado, a[3]])
			o.poner_extra("atado", [String(lleva.name), a[3], _llevo_lado])
			o._sonar("cadena", 0.7, 1.2)
			m.mostrar_mensaje("Tied, comrade. Drive off slowly: the rope has to go tight first", 4.0)
		"desatar":
			_desatar(o, String(a[3]))
			_devolver_cuerda(m)
			o._sonar("cadena", 0.5, 1.3)
		"enganchar":
			var t: Node3D = a[3]
			t.poner_extra("mano", 0)
			t.poner_extra("tira", String(o.name))
			o.poner_extra("remolque", String(t.name))
			o._sonar("cadena", 1.0)
		"desenganchar":
			var c := _por_nombre(o, o.extra.get("tira", ""))
			if c:
				c.poner_extra("remolque", "")
			o.poner_extra("tira", "")
			o._sonar("cadena", 1.0)
		"soltar":
			var viejo := _por_nombre(o, o.extra.get("remolque", ""))
			o.poner_extra("remolque", "")
			if viejo:
				viejo.poner_extra("tira", "")
			o._sonar("cadena", 1.0)
		"levantar_lanza":
			o.poner_extra("mano", Red.mi_id())
			o._sonar("cadena", 0.6)
			m.mostrar_mensaje("You have the drawbar. Walk: the trailer comes along", 3.0)
		"bajar_lanza":
			o.poner_extra("mano", 0)
			o._sonar("golpe_seco", 0.7)
		"cama":
			var subir: bool = not o.extra.get("cama", false)
			o.poner_extra("cama", subir)
			o._sonar("cadena", 0.9, 0.8)
			if subir and String(o.extra.get("carga", "")) != "" and _hondo(o, _popa(o)) < 0.12:
				m.mostrar_mensaje("No water under the stern. Back the trailer into the lake first", 3.5)
		"cargar":
			var b: Node3D = a[3]
			b.remove_meta("cuna")
			b.poner_extra("sobre", String(o.name))
			o.poner_extra("carga", String(b.name))
			if o.extra.get("cama", false):
				o.poner_extra("cama", false)
			_cuna(b).merge({"t": 0.0, "desde": b.global_transform, "agarrada": true}, true)
			o._sonar("cadena", 1.0, 0.8)
	return true


static func _soltar_punta(v: Node3D, al_suelo: bool) -> void:
	_llevo = null
	v.poner_extra("punta", null)
	if al_suelo:
		v.mundo.soltar_en_suelo("soga", 1)
	else:
		_devolver_cuerda(v.mundo)


static func _devolver_cuerda(m: Node) -> void:
	if m.coche_actual != null or m.mochila.anadir("soga", 1) < 1:
		m.soltar_en_suelo("soga", 1)


## Suelta la cuerda de los dos lados.
static func _desatar(v: Node3D, clave: String) -> void:
	var d: Variant = v.extra.get(clave, null)
	v.poner_extra(clave, null)
	if d is Array:
		var o := _por_nombre(v, d[0])
		var otra := "atado" if clave == "cuerda" else "cuerda"
		if o and o.extra.get(otra) is Array and String(o.extra[otra][0]) == String(v.name):
			o.poner_extra(otra, null)


static func _remolque_cerca(v: Node3D) -> Node3D:
	var g := _plano(gancho(v, 1.0))
	for o in v.get_tree().get_nodes_in_group("vehiculos"):
		if o.modelo in REMOLQUES and o != v and _libre(o) and _plano(gancho(o, -1.0)).distance_to(g) < 2.4:
			return o
	return null


static func _libre(t: Node3D) -> bool:
	return not t.explotado and not t.volcado and String(t.extra.get("tira", "")) == "" and int(t.extra.get("mano", 0)) in [0, Red.mi_id()]


## El remolque que llevo a mano (o null).
static func _en_mano(v: Node3D) -> Node3D:
	if v.modelo in REMOLQUES and int(v.extra.get("mano", 0)) == Red.mi_id():
		return v
	var j: Node3D = v.mundo.jugador
	if j.has_meta("lanza"):
		var t: Variant = j.get_meta("lanza")
		if is_instance_valid(t) and int(t.extra.get("mano", 0)) == Red.mi_id():
			return t
		j.remove_meta("lanza")
	return null


static func _coche_para(t: Node3D) -> Node3D:
	var g := _plano(gancho(t, -1.0))
	for o in t.get_tree().get_nodes_in_group("vehiculos"):
		if o != t and apto(o) and not _ocupado(o, 1.0) and _plano(gancho(o, 1.0)).distance_to(g) < 1.7:
			return o
	return null


static func _popa(t: Node3D) -> Vector3:
	return t.global_transform * Vector3(0.0, 0.4, t._caja.end.z)


static func _alcanza_barco(t: Node3D, b: Node3D) -> bool:
	return String(b.extra.get("sobre", "")) == "" and not b.explotado and b.medio_largo < 3.2 \
		and _plano(b.global_position).distance_to(_plano(_popa(t))) < b.medio_largo + 3.5


static func _barco_cerca(t: Node3D) -> Node3D:
	var mejor: Node3D = null
	var cerca := INF
	for b in t.get_tree().get_nodes_in_group("barcos"):
		if _alcanza_barco(t, b) and b.mi_asiento == 0 and not b.conducido:
			var d: float = b.global_position.distance_squared_to(t.global_position)
			if d < cerca:
				cerca = d
				mejor = b
	return mejor


# --- Cada paso ----------------------------------------------------------------

static func despierto(v: Node3D) -> bool:
	if not prendido():
		return String(v.extra.get("tira", "")) != ""
	if String(v.extra.get("tira", "")) != "" or int(v.extra.get("mano", 0)) != 0 or v.extra.get("punta") is Array or v.remolcado > 0.0:
		return true
	if v.extra.get("cuerda") is Array:
		var b := _por_nombre(v, v.extra["cuerda"][0])
		return b == null or b.conducido or b.vel.length_squared() > 0.01
	if v.modelo in REMOLQUES:
		var e := _estado(v)
		return e.antes != null or absf(e.cama - (1.0 if v.extra.get("cama", false) else 0.0)) > 0.001 or absf(e.u) > 0.03
	return false


## Después de moverse, en todas las computadoras.
static func paso(v: Node3D, delta: float) -> void:
	v.remolcado = maxf(v.remolcado - delta, 0.0)
	if not prendido():
		return
	_dibujar_ganchos(v)
	if v.modelo in REMOLQUES:
		return
	if v.extra.get("punta") is Array:
		_paso_punta(v)
	if v.extra.get("cuerda") is Array:
		_paso_cuerda(v, delta)
	elif v.has_meta("cuerda_vista") and not v.extra.get("punta") is Array:
		_quitar_cuerda(v)
	if v.extra.get("atado") is Array:
		var a := _por_nombre(v, v.extra["atado"][0])
		if a == null or not a.extra.get("cuerda") is Array:
			v.set_meta("sin_otro", float(v.get_meta("sin_otro", 0.0)) + delta)
			if float(v.get_meta("sin_otro")) > 5.0 and v.mio():
				v.remove_meta("sin_otro")
				v.poner_extra("atado", null)
		elif v.conducido or v.vel.length_squared() > 0.04:
			a.despertar()


static func _paso_punta(v: Node3D) -> void:
	var quien := int(v.extra["punta"][0])
	var lado := float(v.extra["punta"][1])
	var vista := _ver_cuerda(v)
	if quien != Red.mi_id():
		var amigo: Node3D = Red.remotos.get(quien)
		vista.unir(v, lado, amigo if is_instance_valid(amigo) else null, 0.0)
		if v.mio() and not Red.remotos.has(quien):
			v.poner_extra("punta", null)  # quien la llevaba ya no está en la partida
		return
	var j: Node3D = v.mundo.jugador
	if _llevo != v:  # partida cargada con la punta en la mano
		_soltar_punta(v, false)
		return
	vista.unir(v, lado, j, 0.0)
	if v.explotado or v.mundo.coche_actual != null or j.muerto or _plano(j.global_position).distance_to(_plano(gancho(v, lado))) > ALCANCE_PUNTA:
		v.mundo.mostrar_mensaje("The rope doesn't reach that far" if v.mundo.coche_actual == null else "You let go of the rope", 2.0)
		_soltar_punta(v, false)


static func _paso_cuerda(a: Node3D, delta: float) -> void:
	var d: Array = a.extra["cuerda"]
	var b := _por_nombre(a, d[0])
	if b == null or b.explotado or a.explotado:
		a.set_meta("sin_otro", float(a.get_meta("sin_otro", 0.0)) + delta)
		if a.mio() and (float(a.get_meta("sin_otro")) > 5.0 or b != null):
			a.remove_meta("sin_otro")
			_desatar(a, "cuerda")
		_quitar_cuerda(a)
		return
	var la := float(d[1])
	var lb := float(d[2])
	_ver_cuerda(a).unir(a, la, b, lb)
	var pa := gancho(a, la)
	var pb := gancho(b, lb)
	var dif := _plano(pb - pa)
	var largo := dif.length()
	var tirante := largo - LARGO
	# El que no lleva conductor va en punto muerto mientras lo arrastran; con la cuerda floja, frena.
	_poner_a_rastra(b, a, a.conducido or a.remolcado > 0.0 and a.vel.length() > 0.3, largo, lb, -dif)
	_poner_a_rastra(a, b, b.conducido, largo, la, dif)
	if tirante <= 0.0 or largo < 0.01:
		a.set_meta("estirada", 0.0)
		return
	b.despertar()
	var n := dif / largo
	var ra := _plano(pa - a.global_position)
	var rb := _plano(pb - b.global_position)
	var abre := (_vel_en(b, rb) - _vel_en(a, ra)).dot(n)
	var pide := abre + minf(tirante * 3.0, 2.0)
	if pide > 0.0:
		var j := pide / (_blandura(a, ra, n) + _blandura(b, rb, n)) * 0.35  # la soga cede: el tirón se reparte en varios pasos
		_tirar(a, ra, n * j)
		_tirar(b, rb, -n * j)
		if abre > 1.2 and not a.has_meta("tiron"):
			a._sonar("golpe_seco", clampf(abre * 0.2, 0.2, 1.0), 0.8)
			a.set_meta("tiron", true)
	if tirante < 0.05:
		a.remove_meta("tiron")
	var estirada: float = (float(a.get_meta("estirada", 0.0)) + delta) if tirante > TIRON_MAX else 0.0
	a.set_meta("estirada", estirada)
	if estirada > 0.6 and a.mio():
		_desatar(a, "cuerda")
		a._sonar("golpe_seco", 1.0, 0.7)
		if a.mundo and (a.conduzco or b.conduzco or a.global_position.distance_to(a.mundo.jugador.global_position) < 15.0):
			a.mundo.mostrar_mensaje("The rope gave up. It was made in a five-year plan", 3.0)


static func _poner_a_rastra(v: Node3D, otro: Node3D, lo_llevan: bool, largo: float, lado: float, hacia: Vector3) -> void:
	if v.conducido or not v.mio() or not lo_llevan:
		return
	if largo > LARGO * 0.8:
		v.remolcado = 1.0
		v.despertar()
	elif v.vel.dot(hacia) > otro.vel.dot(hacia):  # se le viene encima: que pise el freno
		v.remolcado = 0.0
	if v.remolcado > 0.0 and lado < 0.0:
		var l: Vector3 = v.to_local(v.global_position + hacia)
		v.giro_pedido = clampf(atan2(-l.x, -l.z) * 2.0, -1.0, 1.0)
	else:
		v.giro_pedido = 0.0


static func _vel_en(v: Node3D, r: Vector3) -> Vector3:
	return _plano(v.vel) + Vector3(v.giro_vel * r.z, 0.0, -v.giro_vel * r.x)


static func _inercia(v: Node3D) -> float:
	return v.masa * v.medio_largo * v.medio_largo * 0.45


static func _blandura(v: Node3D, r: Vector3, n: Vector3) -> float:
	var c := r.z * n.x - r.x * n.z
	return 1.0 / v.masa + c * c / _inercia(v)


static func _tirar(v: Node3D, r: Vector3, impulso: Vector3, parte_giro := 1.0) -> void:
	if not v.mio():
		return
	v.vel += impulso / v.masa
	v.giro_vel += (r.z * impulso.x - r.x * impulso.z) / _inercia(v) * parte_giro


# --- Los remolques con lanza ----------------------------------------------------

static func _estado(v: Node3D) -> Dictionary:
	if not v.has_meta("rem"):
		v.set_meta("rem", {"u": 0.0, "w": 0.0, "cama": 1.0 if v.extra.get("cama", false) else 0.0, "falta": Vector3.ZERO,
			"quien": "", "antes": null, "vg": Vector3.ZERO, "pares": {}, "golpe": 0.0})
		v.process_physics_priority = 10  # después del que tira: si no, va un paso atrasado
	return v.get_meta("rem")


## true = ya lo movió (no usa la física normal). Los barcos entran acá solo si van sobre un tráiler.
static func mueve(v: Node3D, delta: float) -> bool:
	if v.datos.agua:
		return String(v.extra.get("sobre", "")) != "" and _barco(v, delta)
	if not v.modelo in REMOLQUES:
		return false
	var e := _estado(v)
	v._agua_debajo(delta)
	e.golpe = maxf(e.golpe - delta, 0.0)
	e.cama = move_toward(e.cama, 1.0 if v.extra.get("cama", false) else 0.0, delta / 2.5)
	var tira := _por_nombre(v, v.extra.get("tira", ""))
	if tira and (tira.explotado or tira.volcado):
		if v.mio():
			v.poner_extra("tira", "")
			tira.poner_extra("remolque", "")
		if e.antes == null:
			e.antes = tira  # quedan encimados: que no se expulsen a los tiros
		tira = null
	var mano := int(v.extra.get("mano", 0))
	_quien_no_choca(v, e, tira)
	if tira:
		var g := gancho(tira, 1.0)
		_llevar(v, e, g, _vel_en(tira, _plano(g - tira.global_position)), tira, delta)
		return true
	if mano != 0:
		var p := _persona(v, mano)
		if p:
			_de_la_mano(v, e, p, mano, delta)
			return true
		if v.mio():
			v.poner_extra("mano", 0)
	e.quien = ""
	if not v.mio():
		return false
	_suelto(v, e, delta)
	return true


static func _persona(v: Node3D, quien: int) -> Node3D:
	if quien == Red.mi_id():
		return v.mundo.jugador if v.mundo else null
	var r: Variant = Red.remotos.get(quien)
	return r if is_instance_valid(r) else null


## Los que van pegados no se chocan entre sí. Se anotan de a pares para poder deshacerlo.
static func _quien_no_choca(v: Node3D, e: Dictionary, tira: Node3D) -> void:
	var carga := _por_nombre(v, v.extra.get("carga", ""))
	if e.antes != null and (not is_instance_valid(e.antes) or e.antes == carga
			or e.antes.global_position.distance_to(v.global_position) > e.antes.medio_largo + v.medio_largo + 1.2):
		e.antes = null
	var quiero := {}
	for par in [[v, tira], [v, carga], [tira, carga], [v, e.antes]]:
		if par[0] and par[1]:
			quiero["%d_%d" % [par[0].get_instance_id(), par[1].get_instance_id()]] = par
	for k in e.pares.keys():
		if not quiero.has(k):
			var p: Array = e.pares[k]
			if is_instance_valid(p[0]) and is_instance_valid(p[1]):
				p[0].remove_collision_exception_with(p[1])
				p[1].remove_collision_exception_with(p[0])
			e.pares.erase(k)
	for k in quiero:
		if not e.pares.has(k):
			quiero[k][0].add_collision_exception_with(quiero[k][1])
			quiero[k][1].add_collision_exception_with(quiero[k][0])
			e.pares[k] = quiero[k]


static func _masa_total(v: Node3D) -> float:
	var carga := _por_nombre(v, v.extra.get("carga", ""))
	return v.masa + (carga.masa if carga else 0.0)


## Enganchado: el eje sigue al gancho sin resbalar de costado, y su peso empuja y frena al que lo lleva.
static func _llevar(v: Node3D, e: Dictionary, g: Vector3, vg: Vector3, tira: Node3D, delta: float) -> void:
	var largo := maxf(-gancho_local(v, -1.0).z, 0.5)
	if e.quien != String(tira.name):  # recién enganchado: se arrima en medio segundo, no salta
		e.quien = String(tira.name)
		e.falta = _plano(gancho(v, -1.0) - g)
		e.u = tira.vel.dot(-v.global_basis.z)
		e.vg = vg
		e.w = 0.0
	e.falta *= exp(-5.0 * delta)
	var giro: float = v.rotation.y
	var der := Vector3(cos(giro), 0.0, -sin(giro))
	# giro que hace falta para que las ruedas no vayan de costado, hasta donde agarran
	var lat := clampf((vg - e.vg).dot(der) / delta, -15.0, 15.0)
	e.vg = vg
	var libre: float = e.w - lat / (largo * 1.25) * delta
	var debe := -vg.dot(der) / largo
	var torcido := wrapf(giro - tira.rotation.y, -PI, PI)
	if tira.velocidad < -0.3 and absf(tira.giro_pedido) < 0.1 and absf(torcido) < 0.8:
		debe += torcido * tira.velocidad * 2.0 / largo  # ayuda: marcha atrás sin tocar el volante, se endereza (con teclado es imposible corregir fino)
	var pide := (debe - libre) * (1.0 - exp(-14.0 * delta))
	var agarre: float = 0.85 * v._factor_suelo() * 9.8 / (largo * 1.25) * delta
	e.w = clampf(libre + clampf(pide, -agarre, agarre), -4.0, 4.0)
	giro += e.w * delta
	var tijera := wrapf(giro - tira.rotation.y, -PI, PI)
	if absf(tijera) > TOPE_TIJERA:  # la lanza ya toca el paragolpes: de ahí no pasa y frena al auto
		giro = tira.rotation.y + clampf(tijera, -TOPE_TIJERA, TOPE_TIJERA)
		e.w = tira.giro_vel
		if tira.mio() and tira.velocidad < 0.0:
			tira.vel *= exp(-6.0 * delta)
	if not v.mio() and not tira.mio():
		giro = lerp_angle(giro, v._cop_giro, 1.0 - exp(-3.0 * delta))
	var adelante := Vector3(-sin(giro), 0.0, -cos(giro))
	var destino: Vector3 = g + e.falta - adelante * largo
	destino.y = v.global_position.y
	var antes := v.global_position
	# contra una pared: el que tira pierde la velocidad que iba hacia ella
	var golpe := _chocaria(v, destino - antes)
	if golpe != Vector3.ZERO and tira.mio():
		var entra := _plano(v.vel).dot(golpe)
		var va := _plano(tira.vel).dot(golpe)
		if va < 0.15:
			tira.vel += golpe * (0.15 - va)
		if entra < -3.0 and e.golpe <= 0.0:
			e.golpe = 0.5
			v._sonar_uno("golpe_metal", 3, v.global_position, clampf(-entra * 0.12, 0.3, 1.0))
	v.rotation.y = giro
	# su peso, a lo largo de la lanza
	if tira.is_physics_processing():
		_frenos_y_cuesta(v, e, adelante, delta, false)
		var va2 := vg.dot(adelante)
		var m := _masa_total(v)
		var juntos: float = (tira.masa * va2 + m * e.u) / (tira.masa + m)
		_tirar(tira, _plano(g - tira.global_position), adelante * tira.masa * (juntos - va2), 0.5)
		e.u = juntos
	else:
		e.u = 0.0
	_colocar(v, destino, antes, delta, g.y, largo)


## Cuesta, roce de las ruedas y agua. Cambia e.u (velocidad a lo largo del remolque).
static func _frenos_y_cuesta(v: Node3D, e: Dictionary, adelante: Vector3, delta: float, traba: bool) -> void:
	var a := 9.8 * MundoVivo.normal(v.global_position).dot(adelante)
	if traba and absf(e.u) < 0.08 and absf(a) < FRENO_SUELTO:
		e.u = 0.0
		return
	e.u += a * delta
	var roce := 0.18
	if traba:  # suelto va arrastrando la lanza; despacio casi no frena, para poder empujarlo
		roce = 3.0 if absf(e.u) > 2.0 else 0.45
	e.u = move_toward(e.u, 0.0, roce * delta)
	if v.hondo_agua > 0.1:
		e.u *= exp(-minf(v.hondo_agua, 1.5) * 1.1 * delta)


## Levantado de la lanza por una persona.
static func _de_la_mano(v: Node3D, e: Dictionary, p: Node3D, quien: int, delta: float) -> void:
	var largo := maxf(-gancho_local(v, -1.0).z, 0.5)
	var desde := _plano(v.global_position)
	var g := _plano(p.global_position)
	var hacia := g - desde
	if hacia.length() < 0.2:
		return
	g -= hacia.normalized() * 0.35  # la lanza queda al lado de la persona, no adentro
	if e.quien != "mano":
		e.quien = "mano"
		e.falta = _plano(gancho(v, -1.0)) - g
	e.falta *= exp(-5.0 * delta)
	g += e.falta
	hacia = g - desde
	var giro := lerp_angle(v.rotation.y, atan2(-hacia.x, -hacia.z), 1.0 - exp(-12.0 * delta))
	var destino := g - Vector3(-sin(giro), 0.0, -cos(giro)) * largo
	destino.y = v.global_position.y
	var antes := v.global_position
	var mueve_ := destino - antes
	if mueve_.length() > 4.5 * delta:  # pesa: no va más rápido que un trote
		mueve_ = mueve_.normalized() * 4.5 * delta
	if _chocaria(v, mueve_) != Vector3.ZERO:
		mueve_ = mueve_.slide(_chocaria(v, mueve_))
		if _chocaria(v, mueve_) != Vector3.ZERO:
			mueve_ = Vector3.ZERO
	v.rotation.y = giro
	_colocar(v, antes + mueve_, antes, delta, p.global_position.y + LANZA_EN_MANO, largo)
	e.u = v.velocidad
	if quien != Red.mi_id() or v.mundo == null:
		return
	p.set_meta("lanza", v)
	var lejos := _plano(gancho(v, -1.0)).distance_to(_plano(p.global_position))
	if lejos > 1.9 or v.mundo.coche_actual != null or p.muerto:
		v.poner_extra("mano", 0)
		p.remove_meta("lanza")
		v.mundo.mostrar_mensaje("The drawbar slipped out of your hands", 2.0)


## Suelto: rueda solo si la cuesta le gana a las calzas (así también se puede tirar al agua).
static func _suelto(v: Node3D, e: Dictionary, delta: float) -> void:
	var adelante: Vector3 = -v.global_basis.z
	adelante = _plano(adelante).normalized()
	var der := Vector3(-adelante.z, 0.0, adelante.x)
	e.u = _plano(v.vel).dot(adelante)
	var lat := move_toward(_plano(v.vel).dot(der), 0.0, 7.0 * delta)
	_frenos_y_cuesta(v, e, adelante, delta, v.empujado <= 0.0)
	e.w = move_toward(v.giro_vel, 0.0, 4.0 * delta)
	v.giro_vel = e.w
	v.rotation.y += e.w * delta
	var antes := v.global_position
	v.vel = adelante * e.u + der * lat
	if v.vel.length_squared() > 0.0001:
		v.velocity = v.vel
		v.move_and_slide()
	var queda := _plano(v.velocity) if v.vel.length_squared() > 0.0001 else Vector3.ZERO
	_colocar(v, v.global_position, antes, delta, INF, 1.0)
	# lo que lo corre un choque encimado es posición, no velocidad: si no, sale disparado
	v.vel = queda
	v.velocidad = queda.dot(adelante)


static func _colocar(v: Node3D, donde: Vector3, antes: Vector3, delta: float, alto_gancho: float, largo: float) -> void:
	donde.y = MundoVivo.altura(donde)
	var cabeceo: float = v.rotation.x
	v.global_position = donde
	MundoVivo.inclinar(v, delta)
	if alto_gancho < INF:
		var quiero := clampf(atan2(alto_gancho - donde.y - gancho_local(v, -1.0).y, largo), -0.5, 0.5)
		v.rotation.x = lerp_angle(cabeceo, quiero, 1.0 - exp(-14.0 * delta))
	var paso_ := _plano(donde - antes) / maxf(delta, 0.001)
	v.vel = paso_ if paso_.length() < 40.0 else Vector3.ZERO
	v.velocidad = v.vel.dot(_plano(-v.global_basis.z).normalized())
	v._cop_pos = v.global_position
	if v.mio():
		v._cop_giro = v.rotation.y
	v._animar(delta)
	v._carroceria(delta, 0.0)


## ¿Choca con algo duro si se mueve así? Devuelve hacia dónde empuja (cero = pasa libre).
static func _chocaria(v: Node3D, cuanto: Vector3) -> Vector3:
	if cuanto.length_squared() < 0.0000001:
		return Vector3.ZERO
	var c: KinematicCollision3D = v.move_and_collide(cuanto, true, 0.01, false, 3)
	if c == null:
		return Vector3.ZERO
	for i in c.get_collision_count():
		var o: Object = c.get_collider(i)
		var n := c.get_normal(i)
		if absf(n.y) > 0.6 or o is Node and o.is_in_group("agua_honda"):
			continue
		if o is CharacterBody3D and not o.is_in_group("vehiculos"):
			continue
		n = _plano(n).normalized()
		if n.dot(cuanto) < 0.0:
			return n
	return Vector3.ZERO


# --- La lancha sobre el tráiler --------------------------------------------------

static func _cuna(b: Node3D) -> Dictionary:
	if not b.has_meta("cuna"):
		b.set_meta("cuna", {"t": 1.0, "desde": b.global_transform, "s": 0.0, "vs": 0.0, "agarrada": false})
		b.process_physics_priority = 20
	return b.get_meta("cuna")


## La cama del tráiler, levantada o no (en el espacio del tráiler).
static func cama_de(t: Node3D) -> Transform3D:
	var k: float = _estado(t).cama
	k = k * k * (3.0 - 2.0 * k)
	return Transform3D(Basis.IDENTITY, CAMA_EJE) * Transform3D(Basis(Vector3.RIGHT, k * CAMA_ANGULO), -(Basis(Vector3.RIGHT, k * CAMA_ANGULO) * CAMA_EJE))


static func _hondo(v: Node3D, p: Vector3) -> float:
	var m := v.get_parent()
	if m and "mundo_grande" in m and m.mundo_grande:
		return m.mundo_grande.agua_en(p.x, p.z).x
	return 0.0


static func _quilla(b: Node3D) -> float:
	var casco: Node3D = b.dibujo.pieza("carroceria")
	if casco is MeshInstance3D and casco.mesh:
		return maxf(-(casco.position.y + casco.get_aabb().position.y), 0.0)
	return maxf(-b._caja.position.y, 0.0) * 0.5


static func _barco(b: Node3D, delta: float) -> bool:
	var t := _por_nombre(b, b.extra.get("sobre", ""))
	if t == null or t.explotado or b.explotado or String(t.extra.get("carga", "")) != String(b.name):
		if b.mio():
			b.poner_extra("sobre", "")
			if t:
				t.poner_extra("carga", "")
		b.remove_meta("cuna")
		return false
	var c := _cuna(b)
	b._agua_debajo(delta)
	var cama := t.global_transform * cama_de(t)
	var sitio := cama * Transform3D(Basis.IDENTITY, CUNA + Vector3(0.0, _quilla(b), c.s))
	var antes := b.global_position
	var m := b.get_parent()
	var hay_agua: bool = "mundo_grande" in m and m.mundo_grande != null
	var agua: float = m.mundo_grande.agua_y() if hay_agua and b.hondo_agua > 0.2 else -INF
	if c.t < 1.0:  # el malacate la está subiendo
		c.t = minf(c.t + delta / 3.0, 1.0)
		var k: float = c.t * c.t * (3.0 - 2.0 * c.t)
		var va: Transform3D = c.desde.interpolate_with(sitio, k)
		va.origin.y += sin(k * PI) * 0.25
		b.global_transform = va
	else:
		if c.agarrada and agua < sitio.origin.y - 0.3:
			c.agarrada = false  # ya salió del agua: la próxima vez que entre, se va flotando
		var flota: bool = not c.agarrada and agua > sitio.origin.y - 0.1
		var estado := _estado(t)
		var resbala: bool = estado.cama > 0.95 and t.extra.get("cama", false) and _hondo(t, _popa(t)) > 0.12
		if flota or resbala or c.s > 0.05:
			if c.vs == 0.0:
				b._sonar("golpe_seco", 0.7, 0.7)
			c.vs = move_toward(c.vs, 1.9, 1.3 * delta)
			c.s += c.vs * delta
		var suelta := smoothstep(0.35, 0.95, c.s / (b.medio_largo + 0.8))
		if flota:
			suelta = 1.0
		var pos := sitio.origin
		if agua > -INF:
			pos.y = maxf(pos.y, agua) if flota else lerpf(pos.y, maxf(agua, b._fondo + _quilla(b)), suelta)
		var recta := Basis(Vector3.UP, t.rotation.y)
		var gira := sitio.basis.orthonormalized().slerp(recta, suelta)
		b.global_transform = Transform3D(b.global_basis.orthonormalized().slerp(gira, 1.0 - exp(-12.0 * delta)), pos)
		if c.s > b.medio_largo + 1.6:
			_al_agua(b, t, c)
			return true
	b.vel = _plano(b.global_position - antes) / maxf(delta, 0.001)
	if b.vel.length() > 40.0:
		b.vel = Vector3.ZERO
	b.velocidad = 0.0
	b.giro_vel = 0.0
	b._cop_pos = b.global_position
	b._cop_giro = b.rotation.y
	b._animar(delta)
	return true


static func _al_agua(b: Node3D, t: Node3D, c: Dictionary) -> void:
	_estado(t).antes = b
	b.vel = _plano(t.global_basis.z).normalized() * c.vs + _plano(t.vel)
	b.velocidad = b.vel.dot(-b.global_basis.z)
	b.remove_meta("cuna")
	if b.mio():
		b.poner_extra("sobre", "")
		t.poner_extra("carga", "")
	else:
		b.extra["sobre"] = ""
	t.despertar()
	if b.mundo and b.global_position.distance_to(b.mundo.jugador.global_position) < 20.0:
		b.mundo.mostrar_mensaje("She floats! The sea belongs to the people", 3.0)


## Piezas que se mueven: la cama del tráiler y el motor de la lancha, levantado mientras viaja en seco.
static func animar(v: Node3D) -> void:
	if v.modelo == "trailer":
		var p: Node3D = v.dibujo.pieza("cama")
		if p:
			p.transform = cama_de(v) * v.dibujo.reposo("cama")
	elif v.modelo == "lancha" and v.has_meta("cuna"):
		var c: Dictionary = v.get_meta("cuna")
		var k: float = c.t * (1.0 - smoothstep(0.0, 1.5, c.s))
		var m: Node3D = v.dibujo.pieza("motor_fuera")
		if m:
			m.transform = m.transform * Transform3D(Basis(Vector3.RIGHT, 0.95 * k), Vector3.ZERO)


# --- Lo que se ve -----------------------------------------------------------------

static func _ver_cuerda(v: Node3D) -> Node3D:
	if v.has_meta("cuerda_vista") and is_instance_valid(v.get_meta("cuerda_vista")):
		return v.get_meta("cuerda_vista")
	var c: Node3D = CUERDA.new()
	c.name = "CuerdaDeRemolque"
	v.add_child(c)
	v.set_meta("cuerda_vista", c)
	return c


static func _quitar_cuerda(v: Node3D) -> void:
	if v.has_meta("cuerda_vista"):
		var c: Variant = v.get_meta("cuerda_vista")
		if is_instance_valid(c):
			c.queue_free()
		v.remove_meta("cuerda_vista")


static var _malla_bola: Mesh
static var _malla_argolla: Mesh


## La bola de atrás y la argolla de adelante. Una sola malla para todos; de lejos no se dibujan.
static func _dibujar_ganchos(v: Node3D) -> void:
	if v.has_meta("ganchos") or not apto(v):
		return
	v.set_meta("ganchos", true)
	if _malla_bola == null:
		_malla_bola = CUERDA.bola()
		_malla_argolla = CUERDA.argolla()
	for lado in [1.0, -1.0]:
		if v.dibujo.marcas.has("acople") and signf(v.dibujo.marca("acople").z) == lado:
			continue  # ese modelo ya trae el suyo dibujado
		var g := MeshInstance3D.new()
		g.name = "GanchoAtras" if lado > 0.0 else "GanchoAdelante"
		g.mesh = _malla_bola if lado > 0.0 else _malla_argolla
		g.position = gancho_local(v, lado)
		g.visibility_range_end = 30.0
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_to_group("ganchos_remolque")
		v.dibujo.add_child(g)


## Lo llama el cambio de interruptor.
static func repasar(v: Node3D) -> void:
	var si := prendido()
	for n in ["GanchoAtras", "GanchoAdelante"]:
		var g: Node3D = v.dibujo.get_node_or_null(n)
		if g:
			g.visible = si
	if si:
		_dibujar_ganchos(v)
	else:
		_quitar_cuerda(v)
		if v.has_meta("rem"):
			_quien_no_choca(v, v.get_meta("rem"), null)

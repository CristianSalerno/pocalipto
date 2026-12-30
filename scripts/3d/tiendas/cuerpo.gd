extends Node
## LO QUE LE PASA AL CUERPO (MS-05): comer, cocinar, abrir latas, lo que se echa a perder, y los males con su cura.
## Los datos de cada cosa: datos/objetos_extra/comida.gd y medicinas.gd
##
##   Mal             de dónde sale                        qué hace                                  se quita con
##   Bleeding        golpes fuertes                       salud que gotea; se corta sola, tarde     Bandage, First aid kit
##   Infected wound  sangrar mucho rato sin curarse       salud despacio, energía a menos           Antibiotics (Iodine a tiempo la evita)
##   Bad stomach     comida cruda o podrida               vómitos: hambre, sed, energía y ruido     Activated charcoal, o esperar
##   Sprained ankle  caídas y algún golpe                 andas más lento                           Splint (Painkillers: no se nota un rato)
## Y tres efectos que duran: Painkillers, Adrenaline (con su bajón) y Potassium iodide (frena la radiación que entra).

const EfectosFisica := preload("res://scripts/3d/efectos_fisica.gd")
const Arsenal := preload("res://scripts/3d/armas/arsenal.gd")
const MINIMO := 8.0  # estos males debilitan, pero no rematan: por debajo de esta salud ya no quitan
const LATA := "l"
const Objeto3D := preload("res://scripts/3d/objeto_3d.gd")
const PALMA := Vector3(0, 0.09, 0.03)  # el hueco de la mano, visto desde su enganche (como la pistola)

const FICHAS := [
	["sangrado", "Bleeding", "bandage it", "b3261c", "gota", 3],
	["infeccion", "Infected wound", "needs antibiotics", "8a9a3a", "venda", 3],
	["panza", "Bad stomach", "charcoal helps · or time", "7d8a3c", "svg:hambre", 2],
	["esguince", "Sprained ankle", "slow · use a splint", "c98f2b", "venda", 1],
	["analgesia", "Painkillers", "nothing hurts · for now", "8fb0b5", "venda", 0],
	["adrenalina", "Adrenaline", "faster · it will pass", "d6a637", "agotado", 0],
	["bajon", "Crash", "slower · you were warned", "6e6a62", "agotado", 1],
	["yoduro", "Iodide shield", "less radiation gets in", "d6a637", "trebol", 0],
]

var modulo: Node3D
var mundo: Node3D
var males := {}  # nombre -> segundos que quedan (los de FICHAS)
var abiertas := {}  # lata -> golpes que lleva
var lotes := {}  # fresco -> [minuto en que se pasa, ...] uno por unidad
var _largo := {}  # nombre -> segundos con los que empezó (para el dibujo del HUD)
var _limpia := false  # con yodo puesto, esta herida no se infecta
var _sin_curar := 0.0
var _arcada := 0.0
var _tripas := 0.0
var _rad := -1.0
var _aviso := {"tipo": "", "hasta": 0.0}
var _t := 0.0
var _gesto := {}  # {"cual", "t", "dura", "objeto": Node3D}
var _cocinando := 0.0


func empezar(_nueva: bool) -> void:
	for f in FICHAS:
		mundo.hud.estados.registrar({"id": "t_" + f[0], "nombre": f[1], "efecto": f[2], "color": Color(f[3]), "icono": f[4], "gravedad": f[5], "manual": true,
			"aro": func(): return clampf(males.get(f[0], 0.0) / maxf(_largo.get(f[0], 1.0), 0.1), 0.0, 1.0)})


func tiene(mal: String) -> bool:
	return males.get(mal, 0.0) > 0.0


func poner(mal: String, segundos: float) -> void:
	males[mal] = maxf(males.get(mal, 0.0), segundos)
	_largo[mal] = males[mal]


func quitar(mal: String) -> bool:
	var habia := tiene(mal)
	males.erase(mal)
	return habia


## Lo que corre el jugador (jugador_3d.gd lo multiplica a sus velocidades).
func ritmo() -> float:
	var r := 1.0
	if tiene("esguince") and not tiene("analgesia"):
		r *= 0.72
	if tiene("adrenalina"):
		r *= 1.22
	elif tiene("bajon"):
		r *= 0.85
	return r


func _decir(txt: String, seg := 3.0) -> void:
	mundo.mostrar_mensaje(txt, seg)


func _sonar(nombre: String, vol := 0.8, tono := 1.0) -> void:
	EfectosFisica.de(mundo).sonar("tienda_" + nombre, mundo.jugador.global_position + Vector3(0, 1.3, 0), vol, tono * randf_range(0.95, 1.06))


func _ruido(radio: float) -> void:
	mundo.energia_mundo.ruido(mundo.jugador.global_position, radio)


func _nombre(tipo: String) -> String:
	return mundo.OBJETOS[tipo]["nombre"]


# ---------------------------------------------------------------- usar algo de la mochila

func usar(tipo: String, datos: Dictionary) -> bool:
	var s: Node = mundo.supervivencia
	if not Fisica.on("tiendas"):  # apagado: como la comida de siempre
		if not datos.has("consumir"):
			return false
		_sumar(datos["consumir"], 1.0)
		return true
	if not _gesto.is_empty() or _cocinando > 0.0:
		return false
	if not datos.has("consumir"):
		return _curar(tipo, datos)
	var t: Dictionary = datos.get("tienda", {})
	if t.has("cocina"):
		var fuego := fuego_cerca()
		if fuego != Vector3.INF:
			return _cocinar(tipo, t, fuego)
		if not t.has("crudo"):
			_decir("It's %s. It needs a lit stove or a campfire. And patience." % datos["nombre"].to_lower())
			return false
	if t.has("crudo") and (_aviso["tipo"] != tipo or _t > _aviso["hasta"]):
		_aviso = {"tipo": tipo, "hasta": _t + 5.0}
		_decir("Raw. Cook it on a lit stove or a fire — or press again and be brave." if t.has("cocina") else "It smells like a verdict. Press again if you really mean it.", 4.0)
		return false
	if not _hace_falta(datos["consumir"], s):
		mundo.ventana_inventario.mostrar_nota("You don't need that right now")
		return false
	var parte := 1.0
	if t.get("cerrada", false) or tipo == LATA:
		var abierta := _abrir(tipo)
		if abierta <= 0.0:
			return false
		parte = abierta
	_aviso["tipo"] = ""
	_empezar_gesto(t.get("gesto", "comer"), datos, func(): _tragar(datos, t, parte))
	mundo.ventana_inventario.mostrar_nota("%s: %s" % [datos.get("verbo", "Use"), datos["nombre"]])
	return true


func _hace_falta(que: Dictionary, s: Node) -> bool:
	for barra in que:
		if (que[barra] > 0.0 and s.get(barra) < s.tope(barra) - 1.0) or (barra == "radiacion" and que[barra] < 0.0 and s.radiacion > 1.0):
			return true
	return false


func _sumar(que: Dictionary, parte: float) -> void:
	for barra in que:
		mundo.supervivencia.sumar(barra, que[barra] * (parte if que[barra] > 0.0 else 1.0))


## Devuelve cuánto queda dentro (0 = sigue cerrada).
func _abrir(tipo: String) -> float:
	if mundo.mochila.cantidad(_nombre("abrelatas")) > 0:
		_sonar("abrelatas", 0.7)
		return 1.0
	abiertas[tipo] = abiertas.get(tipo, 0) + 1
	EfectosFisica.de(mundo).sonar_uno("mueble_lata", 3, mundo.jugador.global_position + Vector3.UP, 1.0, 0.8)
	_ruido(13.0)
	_empezar_gesto("golpear", mundo.OBJETOS[tipo], Callable())
	if abiertas[tipo] < 3:
		_decir(["No can opener. You introduce the can to the ground.", "The can is dented. So is your dignity. Again."][abiertas[tipo] - 1], 2.0)
		return 0.0
	abiertas.erase(tipo)
	_soltar_objeto()
	_gesto = {}
	_decir("It opens the way the state fell: suddenly, and all over your shoes.", 3.0)
	return 0.75


func _tragar(datos: Dictionary, t: Dictionary, parte: float) -> void:
	_sumar(datos["consumir"], parte)
	if t.has("chistes") and randf() < 0.75:
		_decir(t["chistes"][randi() % t["chistes"].size()], 3.0)
	if t.get("eructo", false):
		get_tree().create_timer(1.1).timeout.connect(func():
			_sonar("eructo", 1.0)
			_ruido(12.0))
	if randf() < t.get("crudo", 0.0):
		get_tree().create_timer(6.0).timeout.connect(func():
			poner("panza", 110.0)
			_arcada = 6.0
			_sonar("tripas", 0.9)
			_decir("Your stomach has called an emergency meeting.", 3.0))


# ---------------------------------------------------------------- cocinar

func fuego_cerca() -> Vector3:
	var p: Vector3 = mundo.jugador.global_position
	for f in get_tree().get_nodes_in_group("fogatas"):
		if f is Node3D and f.is_visible_in_tree() and f.global_position.distance_to(p) < 2.8 and f.get("encendida") != false:
			return f.global_position + Vector3(0, 0.4, 0)
	for v in get_tree().get_nodes_in_group("vivos_mueble"):
		if v.uso in ["gas", "estufa"] and v.encendido and v.global_position.distance_to(p) < 2.4:
			return v.global_position + Vector3(0, 0.95, 0)
	return Vector3.INF


func _cocinar(tipo: String, t: Dictionary, donde: Vector3) -> bool:
	if t.has("pide") and mundo.mochila.quitar(_nombre(t["pide"]), 1) < 1:
		_decir("It also needs 1 %s." % _nombre(t["pide"]))
		return false
	_cocinando = 3.2
	_sonar("fritura", 1.0)
	_ruido(6.0)
	var o := _instanciar(mundo.OBJETOS[tipo])
	if o:
		mundo.add_child(o)
		o.global_position = donde
		var tw := o.create_tween().set_loops(6)
		tw.tween_property(o, "rotation:z", 0.14, 0.26)
		tw.tween_property(o, "rotation:z", -0.14, 0.26)
	_vapor(donde)
	_decir("You cook. The smell reaches people it shouldn't.", 3.0)
	get_tree().create_timer(3.2).timeout.connect(func():
		_cocinando = 0.0
		if is_instance_valid(o):
			o.queue_free()
		if mundo.recoger(t["cocina"], 1) < 1:
			mundo.soltar_en_suelo(t["cocina"], 1)
		_decir("%s. Done." % _nombre(t["cocina"]), 2.0))
	return true


func _vapor(donde: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 1.6
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0, 0.35, 0)
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.5
	p.scale_amount_min = 0.14
	p.scale_amount_max = 0.35
	var m := QuadMesh.new()
	m.material = modulo._material_niebla()
	p.mesh = m
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.98, 0.93, 0.35))
	g.set_color(1, Color(1, 0.98, 0.93, 0.0))
	p.color_ramp = g
	mundo.add_child(p)
	p.global_position = donde + Vector3(0, 0.12, 0)
	get_tree().create_timer(3.2).timeout.connect(func(): p.emitting = false)
	get_tree().create_timer(5.2).timeout.connect(p.queue_free)


# ---------------------------------------------------------------- medicinas

func _curar(tipo: String, datos: Dictionary) -> bool:
	var no := ""
	match tipo:
		"yodo": no = "" if tiene("sangrado") or tiene("infeccion") else "No open wound. It would only hurt for pleasure."
		"antibiotico": no = "" if tiene("infeccion") else "Nothing is infected. Keep them for when something is."
		"carbon": no = "" if tiene("panza") else "Your stomach is fine. It is the only one."
		"ferula": no = "" if tiene("esguince") else "Nothing is sprained. Yet."
		"analgesico": no = "You already feel nothing." if tiene("analgesia") else ""
		"yoduro": no = "You are already glowing with protection." if tiene("yoduro") else ""
		"jeringa": no = "Another one and your heart leaves without you." if tiene("adrenalina") else ""
	if no != "":
		_decir(no)
		return false
	var t: Dictionary = datos.get("tienda", {})
	_empezar_gesto(t.get("gesto", "comer"), datos, func(): _efecto(tipo))
	return true


func _efecto(tipo: String) -> void:
	var s: Node = mundo.supervivencia
	match tipo:
		"yodo":
			_limpia = true
			s.sumar("salud", -1.0 if s.salud > 5.0 else 0.0)
			mundo.camara_arriba.sacudir(0.25)
			_ruido(9.0)
			if tiene("infeccion"):
				males["infeccion"] *= 0.5
			_decir("IT STINGS. You say a word that is not in the manual. The wound won't get infected.", 4.0)
		"analgesico":
			poner("analgesia", 120.0)
			_decir("Nothing hurts. Side effect: you find the posters convincing.", 4.0)
		"antibiotico":
			quitar("infeccion")
			_tripas = 35.0
			_decir("The infection retreats. Your intestines will now give a speech. Loudly.", 4.0)
		"yoduro":
			poner("yoduro", 180.0)
			_decir("Your thyroid is full. Side effect: your teeth pick up Radio Unanimity.", 4.0)
		"carbon":
			quitar("panza")
			_decir("Stomach settled. Your tongue is black until further notice.", 4.0)
		"jeringa":
			s.energia = s.tope("energia")
			quitar("bajon")
			poner("adrenalina", 40.0)
			mundo.camara_arriba.sacudir(0.35)
			_decir("YOU CAN HEAR COLOURS. Forty seconds. Run.", 4.0)
		"ferula":
			quitar("esguince")
			s.sumar("salud", 4.0)
			_decir("Two planks and optimism. You walk again, like a wardrobe with a purpose.", 4.0)


## Después de usar una venda, un botiquín... (los de siempre no pasan por aquí antes)
func consumido(tipo: String, datos: Dictionary) -> void:
	if not Fisica.on("tiendas"):
		return
	match tipo:
		"v":
			quitar("sangrado")
			_sonar("vendar", 0.9)
			_empezar_gesto("atar", mundo.OBJETOS["v"], Callable())
		"k":
			for m in ["sangrado", "infeccion", "esguince"]:
				quitar(m)
			_sonar("vendar", 0.9)
			_empezar_gesto("atar", mundo.OBJETOS["k"], Callable())
			_decir("The kit has everything. Even a form, in case you survive.", 3.0)
		"r":
			_sonar("pastillas", 0.8)
			_empezar_gesto("comer", mundo.OBJETOS["r"], Callable())
		"a", "leche":
			_sonar("beber", 0.8)
			_empezar_gesto("beber", mundo.OBJETOS[tipo], Callable())
		"g", "carne_asada", "huevo":
			_empezar_gesto("comer", mundo.OBJETOS[tipo], Callable())
		_:  # pescado, verduras del huerto, comida de perro...: también se llevan a la boca
			if datos.get("modulo", "") == "" and datos.has("consumir"):
				if datos.get("verbo", "") == "Drink":
					_sonar("beber", 0.8)
					_empezar_gesto("beber", datos, Callable())
				else:
					_empezar_gesto("comer", datos, Callable())


## Un golpe de un enemigo (mundo_3d.gd, jugador_herido). Con analgésicos duele un cuarto menos.
func herido(dano: float) -> void:
	if not Fisica.on("tiendas") or mundo.supervivencia.esta_muerto:
		return
	if tiene("analgesia"):
		mundo.supervivencia.sumar("salud", dano * 0.25)
	if dano >= 6.0 and randf() < 0.35:
		if not tiene("sangrado"):
			_limpia = false
			_sin_curar = 0.0
			_decir("You're bleeding. A bandage would be nice.", 2.5)
		poner("sangrado", 100.0)
	if dano >= 14.0 and randf() < 0.12:
		torcer()


func torcer() -> void:
	if not Fisica.on("tiendas") or tiene("esguince"):
		return
	poner("esguince", 240.0)
	_decir("Your ankle just resigned. Find a splint.", 3.0)


# ---------------------------------------------------------------- el paso del tiempo

func _process(delta: float) -> void:
	if mundo == null or mundo.jugador == null or not Fisica.on("tiendas"):
		return
	_t += delta
	_mover_gesto(delta)
	mundo.jugador.ritmo_cuerpo = ritmo()
	if mundo.supervivencia.esta_muerto:
		return
	var s: Node = mundo.supervivencia
	if tiene("sangrado"):
		_sin_curar += delta
		_goteo(delta, 0.16)
		if _sin_curar > 60.0 and not _limpia and not tiene("infeccion"):
			_limpia = true  # solo se tira el dado una vez por herida
			if randf() < 0.55:
				poner("infeccion", 420.0)
				_decir("The wound is warm and has opinions. It's infected.", 3.5)
	if tiene("infeccion"):
		_goteo(delta, 0.045)
		s.energia = maxf(0.0, s.energia - 2.0 * delta)
	if tiene("panza"):
		_arcada -= delta
		if _arcada <= 0.0:
			_arcada = randf_range(20.0, 32.0)
			_vomitar()
	if _tripas > 0.0:
		var antes := _tripas
		_tripas -= delta
		if floori(antes / 9.0) != floori(_tripas / 9.0):
			_sonar("tripas", 1.0)
			_ruido(10.0)
	# La radiación que entra se queda en un tercio (la que ya llevas, no se toca)
	if tiene("yoduro") and _rad >= 0.0 and s.radiacion > _rad:
		s.radiacion = _rad + (s.radiacion - _rad) * 0.33
	_rad = s.radiacion
	for m in males.keys():
		males[m] -= delta
		if males[m] <= 0.0:
			males.erase(m)
			_se_pasa(m)
	if Engine.get_process_frames() % 15 == 0:
		for f in FICHAS:
			if tiene(f[0]):
				mundo.hud.estados.poner("t_" + f[0], 0.9)
			else:
				mundo.hud.estados.quitar("t_" + f[0])
	if Engine.get_process_frames() % 90 == 0:
		_revisar_frescos()


func _goteo(delta: float, por_segundo: float) -> void:
	var s: Node = mundo.supervivencia
	if s.salud > MINIMO:
		s.salud = maxf(MINIMO, s.salud - por_segundo * delta)


func _se_pasa(mal: String) -> void:
	match mal:
		"sangrado": _decir("The bleeding stopped by itself. It got bored.", 2.5)
		"infeccion": _decir("The fever breaks. Medicine had nothing to do with it.", 2.5)
		"panza": _decir("Your stomach accepts the new situation.", 2.5)
		"esguince": _decir("The ankle is back at work.", 2.5)
		"analgesia": _decir("Everything hurts again. Even the posters.", 2.5)
		"yoduro": _decir("The iodide is gone. So is the reception in your teeth.", 2.5)
		"adrenalina":
			poner("bajon", 35.0)
			mundo.supervivencia.energia = minf(mundo.supervivencia.energia, 15.0)
			_decir("The adrenaline leaves. It takes your legs with it.", 3.0)


func _vomitar() -> void:
	var s: Node = mundo.supervivencia
	_sonar("vomito", 1.0)
	_ruido(11.0)
	s.sumar("hambre", -7.0)
	s.sumar("sed", -9.0)
	s.energia = maxf(0.0, s.energia - 30.0)
	_empezar_gesto("arcada", {}, Callable())
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 22
	p.lifetime = 0.7
	p.explosiveness = 0.4
	p.direction = Vector3(0, -0.2, 1)
	p.spread = 12.0
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 2.4
	var b := SphereMesh.new()
	b.radius = 0.025
	b.height = 0.05
	b.radial_segments = 6
	b.rings = 3
	b.material = _material_vomito()
	p.mesh = b
	mundo.jugador.add_child(p)
	p.position = Vector3(0, 1.35, 0)
	p.rotation.y = mundo.jugador.mirando
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


var _mat_vomito: StandardMaterial3D

func _material_vomito() -> StandardMaterial3D:
	if _mat_vomito == null:
		_mat_vomito = StandardMaterial3D.new()
		_mat_vomito.albedo_color = Color("8a8a3a")
		_mat_vomito.roughness = 0.3
	return _mat_vomito


# ---------------------------------------------------------------- lo fresco se pasa

func _ahora_minutos() -> float:
	return mundo.reloj.dia * 1440.0 + mundo.reloj.minutos


func _revisar_frescos() -> void:
	var ahora := _ahora_minutos()
	for tipo in mundo.OBJETOS:
		var horas: float = mundo.OBJETOS[tipo].get("tienda", {}).get("frescura", 0.0)
		if horas <= 0.0:
			continue
		var n: int = mundo.mochila.cantidad(_nombre(tipo))
		if n == 0:
			lotes.erase(tipo)
			continue
		var l: Array = lotes.get(tipo, [])
		while l.size() < n:
			l.append(ahora + horas * 60.0 * randf_range(0.85, 1.15))
		l.sort()
		while l.size() > n:
			l.pop_front()  # se gasta antes lo más viejo
		var malos := 0
		while not l.is_empty() and l[0] <= ahora:
			l.pop_front()
			malos += 1
		lotes[tipo] = l
		if malos > 0:
			mundo.mochila.quitar(_nombre(tipo), malos)
			mundo.recoger("comida_podrida", malos)
			_decir("%s x%d has gone off. It has more life than you." % [_nombre(tipo), malos], 3.0)


## Para la mochila: "fresh for 12 h".
func frescura(tipo: String) -> String:
	var l: Array = lotes.get(tipo, [])
	return "" if l.is_empty() else "goes off in %d h" % maxi(1, ceili((l[0] - _ahora_minutos()) / 60.0))


# ---------------------------------------------------------------- el gesto, con la cosa en la mano

func _instanciar(datos: Dictionary) -> Node3D:
	if datos.has("modelo") and ResourceLoader.exists(datos["modelo"]):
		return Objeto3D.crear_modelo(datos["modelo"])
	return null


func _empezar_gesto(cual: String, datos: Dictionary, al_final: Callable) -> void:
	_soltar_objeto()
	var dura: float = {"comer": 1.5, "beber": 1.7, "golpear": 0.5, "atar": 1.6, "inyectar": 1.1, "arcada": 1.3}.get(cual, 0.6)
	var j: Node3D = mundo.jugador
	var o := _instanciar(datos)
	if j._mano_der and o:
		j._mano_der.add_child(o)
		o.position = PALMA
	elif j._mano_der and cual in ["comer", "beber", "atar"]:
		o = _icono_en_mano(datos)
		if o:
			j._mano_der.add_child(o)
	_gesto = {"cual": cual, "t": 0.0, "dura": dura, "objeto": o, "fin": al_final}
	var propio: String = datos.get("tienda", {}).get("sonido", "")
	if propio != "":
		_sonar(propio)
	elif cual == "comer":
		_sonar("comer")
	elif cual == "beber" and datos.has("tienda"):
		_sonar("beber")


## Lo que no tiene modelo 3D (agua, verduras, venda...) se ve en la mano con su icono, igual que en el suelo.
func _icono_en_mano(datos: Dictionary) -> Node3D:
	var ruta: String = datos.get("icono", "")
	if ruta == "" or not ResourceLoader.exists(ruta):
		return null
	var o := Sprite3D.new()
	o.texture = load(ruta)
	o.pixel_size = 0.17 / o.texture.get_width()
	o.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	o.shaded = true
	o.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	o.layers = mundo.jugador.CAPA_PERSONAJE
	o.position = PALMA
	return o


## Dobla el brazo derecho hasta que la mano queda delante de los labios (en el espacio del muñeco).
func _mano_a_la_boca(entra: float, separa: float, baja: float) -> void:
	var j: Node3D = mundo.jugador
	if j.cabeza == null:
		return
	var labios: Vector3 = j.cabeza.global_transform.orthonormalized() * Vector3(0.05, -0.12 - baja, -0.22 - separa)
	_llevar_mano("der", (j.modelo as Node3D).global_transform.affine_inverse() * labios, entra)


## El antebrazo izquierdo delante del pecho y la mano derecha dándole vueltas a la venda.
func _vendarse(entra: float, vuelta: float) -> void:
	_llevar_mano("izq", Vector3(0.05, 1.12, -0.34), entra)
	_llevar_mano("der", Vector3(0.08, 1.1 + 0.06 * sin(vuelta), -0.25 + 0.05 * cos(vuelta)), entra)


## Dobla un brazo hasta un punto (en el espacio del muñeco), mezclado con la postura que tenía.
func _llevar_mano(lado: String, punto: Vector3, entra: float) -> void:
	var j: Node3D = mundo.jugador
	if not j._rig.has("mano_" + lado):
		return
	var hombro: Node3D = j._rig["hombro_" + lado]
	var codo: Node3D = j._rig["codo_" + lado]
	var antes: Array[Basis] = [hombro.basis.orthonormalized(), codo.basis.orthonormalized()]
	Arsenal._alcanzar(hombro, codo, j._rig["mano_" + lado], punto, j)
	hombro.basis = antes[0].slerp(hombro.basis.orthonormalized(), entra)
	codo.basis = antes[1].slerp(codo.basis.orthonormalized(), entra)


func _soltar_objeto() -> bool:
	var o = _gesto.get("objeto")
	if o != null and is_instance_valid(o):
		o.queue_free()
		return true
	return false


func _mover_gesto(delta: float) -> void:
	if _gesto.is_empty():
		return
	_gesto["t"] += delta
	var k: float = _gesto["t"] / _gesto["dura"]
	var j: Node3D = mundo.jugador
	if k >= 1.0 or not is_instance_valid(j) or j.hombro_der == null:
		var fin: Callable = _gesto["fin"]
		_soltar_objeto()
		_gesto = {}
		if fin.is_valid() and not mundo.supervivencia.esta_muerto:
			fin.call()
		return
	var entra := smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.82, 1.0, k))
	var h := 0.0
	var c := 0.0
	var cabeza := 0.0
	var separa := 0.0  # lo que se aparta la mano de los labios
	var baja := 0.0
	var inclina := 0.0
	match _gesto["cual"]:
		"comer":
			separa = 0.05 + 0.05 * sin(k * TAU * 3.0)  # tres bocados
			baja = separa
			cabeza = -0.12 + 0.07 * sin(k * TAU * 6.0)
		"beber":
			baja = 0.05 * (1.0 - smoothstep(0.2, 0.6, k))
			cabeza = 0.35 * smoothstep(0.2, 0.6, k)
			inclina = 1.1 * smoothstep(0.2, 0.6, k)
		"golpear":
			h = 1.9 - 1.6 * smoothstep(0.35, 0.6, k)
			c = 0.6
			cabeza = -0.35
		"atar":
			cabeza = -0.4
		"inyectar":
			h = 0.2 + 0.9 * (1.0 - smoothstep(0.35, 0.5, k))
			c = 1.2 - 0.5 * smoothstep(0.35, 0.5, k)
			cabeza = 0.3 * smoothstep(0.5, 0.65, k)
		"arcada":
			h = 0.7
			c = 1.7
			cabeza = -0.75
			entra *= 0.75 + 0.25 * sin(k * TAU * 4.0)
	if j.cabeza:
		j.cabeza.rotation.x = lerpf(j.cabeza.rotation.x, cabeza, entra)
	if _gesto["cual"] in ["comer", "beber"]:
		_mano_a_la_boca(entra, separa, baja)
		var o = _gesto.get("objeto")
		if o is Node3D and is_instance_valid(o) and not o is Sprite3D:  # derecho en la mano; al beber se inclina hacia los labios
			var recto := (j.modelo as Node3D).global_basis.orthonormalized() * Basis(Vector3.RIGHT, inclina)
			o.global_transform = Transform3D(recto, j._mano_der.global_transform * PALMA - recto.y * 0.05)
		return
	if _gesto["cual"] == "atar":
		_vendarse(entra, k * TAU * 3.0)
		return
	j.hombro_der.rotation.x = lerpf(j.hombro_der.rotation.x, h, entra)
	j.codo_der.rotation.x = lerpf(j.codo_der.rotation.x, c, entra)


# ---------------------------------------------------------------- pistas, guardar

func pistas() -> Array:
	var l := []
	var m: Node = mundo.mochila
	if tiene("sangrado") and m.cantidad(_nombre("v")) > 0:
		l.append({"accion": "inventario", "texto": "bandage yourself", "detalle": "you're bleeding", "aprender": "t_sangrar"})
	elif fuego_cerca() != Vector3.INF:
		for tipo in mundo.OBJETOS:
			if mundo.OBJETOS[tipo].get("tienda", {}).has("cocina") and m.cantidad(_nombre(tipo)) > 0:
				l.append({"accion": "inventario", "texto": "cook: " + _nombre(tipo).to_lower(), "aprender": "t_cocinar"})
				break
	return l


func apagar() -> void:
	_soltar_objeto()
	_gesto = {}
	for f in FICHAS:
		mundo.hud.estados.quitar("t_" + f[0])
	males.clear()
	mundo.jugador.ritmo_cuerpo = 1.0


func guardar() -> Dictionary:
	return {"males": males.duplicate(), "largo": _largo.duplicate(), "lotes": lotes.duplicate(true), "abiertas": abiertas.duplicate(),
		"limpia": _limpia, "sin_curar": _sin_curar}


func cargar(d: Dictionary) -> void:
	males = d.get("males", {}).duplicate()
	_largo = d.get("largo", {}).duplicate()
	lotes = d.get("lotes", {}).duplicate(true)
	abiertas = d.get("abiertas", {}).duplicate()
	_limpia = d.get("limpia", false)
	_sin_curar = d.get("sin_curar", 0.0)

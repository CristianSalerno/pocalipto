extends Node3D
## LO QUE SE PUEDE TOCAR de un mueble soviético: sus puertas y cajones, lo que guarda y lo que hace al usarlo con E.
## El cuerpo quieto del mueble no está aquí (va fundido con los demás del cuarto); aquí solo cuelga lo que se mueve o brilla.

const Emisora = preload("res://scripts/3d/propaganda/emisora.gd")
const GIRO_PUERTA := 1.75
const CHORRO := {"mesada_pileta": Vector3(-0.24, 1.0, -0.055), "mesada_pileta_celeste": Vector3(-0.29, 1.0, -0.055), "lavabo_pie": Vector3(0, 0.93, -0.06),
	"lavabo_pared": Vector3(0, 0.95, 0.0), "banera_patas": Vector3(0, 0.9, -0.62), "ducha": Vector3(0, 1.95, 0.3), "bomba_agua": Vector3(0, 0.72, 0.42)}
# Cuánto vive cada gota: lo justo para llegar al fondo de la pileta y no atravesarla.
const CAE := {"mesada_pileta": 0.17, "mesada_pileta_celeste": 0.17, "lavabo_pie": 0.13, "lavabo_pared": 0.13, "banera_patas": 0.28, "ducha": 0.6, "bomba_agua": 0.24}
const VERBOS := {"piano": "play the piano", "guitarra": "play the guitar", "acordeon": "play the accordion", "busto": "salute the bust", "sellos": "stamp something",
	"maquina_escribir": "type something", "globo_terraqueo": "spin the globe", "espejo_pie": "look in the mirror", "espejo_bano": "look in the mirror", "espejo_recibidor": "look in the mirror",
	"oso_peluche": "hug the bear", "caballito": "rock the horse", "subibaja": "push the seesaw", "perekladina": "do a pull-up", "tanque_kvas": "open the tap", "ventanilla": "knock on the window",
	"reloj_pie": "check the time", "reloj_pared": "check the time", "balanza": "weigh something", "balanza_medica": "weigh yourself", "abaco": "do the accounts", "abaco_pie": "do the accounts",
	"despertador": "wind the alarm clock", "poste_cola": "stand in line", "tobogan": "try the slide", "matrioshkas": "open the doll", "potro": "jump the horse", "retrato_lider": "look behind the portrait"}
const SONIDO_TOCAR := {"piano": "piano", "guitarra": "guitarra", "acordeon": "acordeon", "sellos": "sello", "maquina_escribir": "maquina_escribir", "globo_terraqueo": "globo", "oso_peluche": "peluche",
	"reloj_pie": "reloj", "reloj_pared": "reloj", "abaco": "abaco", "abaco_pie": "abaco", "despertador": "despertador", "caballito": "chirrido", "subibaja": "chirrido", "perekladina": "chirrido",
	"tanque_kvas": "bomba", "balanza": "resorte", "balanza_medica": "resorte", "estufa_burzhuika": "chapa_abre", "matrioshkas": "tapa", "tobogan": "chapa_1", "medidor_luz": "disco"}

var modulo: Node3D
var habitacion: Node3D  # null si se puso suelto con crear()
var id := ""
var guarda := false
var uso := ""
var semilla := 0
var abierto := false  # ya estaba con las puertas abiertas (revuelto)
var registrado := false
var encendido := false
var cuerpo: Node3D  # la cosa suelta de la que forma parte (sillas...)
var _partes := {}  # nombre -> Node3D
var _cerrado: MeshInstance3D
var _botin: MeshInstance3D
var _luz: Light3D
var _bucle: AudioStreamPlayer3D
var _receptor: AudioStreamPlayer3D  # radio encendida con las emisoras de propaganda
var _emisora_n := 0  # en cuál está (0 = apagada); la radio de punto solo tiene la 1
var _clave := ""
var _caja := AABB()
var _ocupado := 0.0
var _programa := 0.0
var _tiempo := 0.0
var _fuente: Node3D  # si da agua: scripts/3d/hogar/fuente_agua.gd


func _ready() -> void:
	guarda = MueblesNuevos.guarda(id)
	uso = MueblesNuevos.uso(id)
	var m: Array = MueblesMedidas.M[id]
	_caja = AABB(m[1], m[2])
	add_to_group("vivos_mueble")
	if guarda:
		add_to_group("muebles")
		registrado = modulo.registrados.has(clave())
		abierto = abierto or registrado
	if uso != "techo" and (uso != "" or not registrado):
		add_to_group("interactuables")
	_construir()
	set_process(false)
	if uso in ["canilla", "inodoro"] and modulo.mundo.modulo("hogar"):
		_fuente = modulo.mundo.modulo("hogar").agua.montar(self, id, habitacion.get_parent().global_position if habitacion else (cuerpo.get_parent().get_meta("casa_agua") if cuerpo and cuerpo.get_parent().has_meta("casa_agua") else null))


func clave() -> String:
	if _clave == "":
		_clave = modulo.clave_de(global_position)
	return _clave


func _malla(m: Mesh, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	mi.visibility_range_end = 30.0
	add_child(mi)
	return mi


func _construir() -> void:
	var partes: Dictionary = ModelosMuebles.dar(id).get("partes", {})
	var con_puertas := false
	for n in partes:
		if ModelosMuebles.se_abre(id, n):
			con_puertas = true
		elif n == "botin":
			_botin = _malla(partes[n][0], partes[n][1])
		else:
			_partes[n] = _malla(partes[n][0], partes[n][1])
	if _botin:
		_botin.visible = not registrado and (abierto or not con_puertas)
	if con_puertas:
		if registrado or abierto:
			_separar()
			for n in _puertas():
				_mover(1.0, n)
		else:
			_cerrado = _malla(ModelosMuebles.cerrada(id))


# Cambia la malla de "todo cerrado" por las puertas y cajones de verdad.
func _separar() -> void:
	if _cerrado:
		_cerrado.queue_free()
		_cerrado = null
	var partes: Dictionary = ModelosMuebles.dar(id)["partes"]
	for n in partes:
		if ModelosMuebles.se_abre(id, n) and not _partes.has(n):
			_partes[n] = _malla(partes[n][0], partes[n][1])
			_partes[n].set_meta("base", partes[n][1])


func _puertas() -> Array:
	return _partes.keys().filter(func(n): return ModelosMuebles.se_abre(id, n))


# k: 0 cerrada, 1 abierta. Cada una se abre un poco distinto, que se note que las abrió alguien con prisa.
func _mover(k: float, n: String) -> void:
	var p: Node3D = _partes[n]
	var base: Vector3 = p.get_meta("base")
	var gracia := 0.72 + 0.28 * absf(sin(hash(clave() + n) * 0.001))
	match n.substr(0, 2):
		"pi": p.rotation.y = -GIRO_PUERTA * gracia * k
		"pd": p.rotation.y = GIRO_PUERTA * gracia * k
		"pa": p.rotation.x = 1.4 * k
		"ta": p.rotation.x = -1.3 * k
		"cj": p.position.z = base.z + 0.24 * gracia * k


# ---------------------------------------------------------------- registrar

## Al cargar una partida, o porque lo ha abierto otro jugador.
func marcar_registrado() -> void:
	if registrado:
		return
	_dar_por_registrado()
	_abrir()


func _dar_por_registrado() -> void:
	registrado = true
	modulo.registrados[clave()] = true
	if uso == "":
		remove_from_group("interactuables")


func _abrir() -> void:
	var partes: Dictionary = ModelosMuebles.dar(id).get("partes", {})
	var hay := false
	for n in partes:
		hay = hay or ModelosMuebles.se_abre(id, n)
	if hay and not abierto:
		_separar()
		var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var k := 0
		for n in _puertas():
			t.tween_method(_mover.bind(n), 0.0, 1.0, 0.42).set_delay(k * 0.05)
			k += 1
	abierto = true
	if _botin and is_inside_tree():
		_botin.visible = true
		get_tree().create_timer(0.75).timeout.connect(func(): if is_instance_valid(_botin): _botin.visible = false)
	modulo.sonar(_sonido_abrir(), global_position, 0.8)


func _sonido_abrir() -> String:
	if id.begins_with("heladera"):
		return "heladera"
	if id == "caja_fuerte":
		return "caja_fuerte"
	if id in ["registradora", "caja_super"]:
		return "registradora"
	var chapa := MueblesNuevos.material(id) == "chapa"
	for n in _partes:
		if n.substr(0, 2) in ["pi", "pd", "pa"]:
			return "chapa_abre" if chapa else "puerta"
	for n in _partes:
		if ModelosMuebles.se_abre(id, n):
			return "tapa" if n.begins_with("ta") else ("chapa_abre" if chapa else "cajon")
	return "carton" if MueblesNuevos.material(id) in ["papel", "blando"] else "cajon"


## Módulo de las tiendas (o null si está apagado).
func _tiendas() -> Node3D:
	return modulo.mundo.modulo("tiendas") if Fisica.on("tiendas") else null


## [[tipo, cantidad], ...] según el mueble, el cuarto y el edificio (datos/botin.gd). El mismo mapa da siempre lo mismo.
func lo_que_hay() -> Array:
	var hab: Dictionary = habitacion.hab if is_instance_valid(habitacion) else {}
	return Botin.de_mueble(Botin.clase_de(id, String(hab.get("tipo", ""))), Botin.lugar_de(hab), modulo.mundo.semilla_mapa, clave())


func _registrar(principal) -> void:
	if _tiendas():
		_tiendas().al_registrar(self)
	_dar_por_registrado()
	_abrir()
	get_node("/root/Red").extra.hogar.registrar(clave(), _entregar.bind(principal, lo_que_hay()))


## (sin nodo: en compañía el anfitrión contesta un instante después, y el cuarto pudo quitarse mientras tanto)
static func _entregar(principal: Node, lista: Array) -> void:
	var hallado := []
	var sobra := false
	for e in lista:
		var metidos: int = principal.recoger(e[0], e[1])
		if metidos < e[1]:
			principal.soltar_en_suelo(e[0], e[1] - metidos)
			sobra = true
		hallado.append("%s x%d" % [principal.OBJETOS[e[0]]["nombre"], e[1]])
	if hallado.is_empty():
		principal.mostrar_mensaje(MueblesTextos.al_azar(MueblesTextos.NADA), 2.2)
	elif sobra:
		principal.mostrar_mensaje("You found: %s (not everything fits: you leave it on the ground)" % ", ".join(hallado), 3.0)
	else:
		principal.mostrar_mensaje("You found: " + ", ".join(hallado), 2.5)


# ---------------------------------------------------------------- E

func distancia_a(pos: Vector3) -> float:
	var dy := global_position.y - pos.y
	if dy < -0.7 or dy > 2.4 or not is_visible_in_tree():
		return 99.0
	if habitacion and not habitacion.dentro(pos):
		return 99.0
	var q := to_local(pos)
	var c := _caja.get_center()
	var d := Vector2(maxf(absf(q.x - c.x) - _caja.size.x / 2, 0.0), maxf(absf(q.z - c.z) - _caja.size.z / 2, 0.0)).length()
	# Entre dos cosas igual de cerca gana la que miras
	var m: float = modulo.mundo.jugador.mirando
	var hacia := to_global(c) - pos
	var plano := Vector2(hacia.x, hacia.z).normalized()
	d += 0.4 * (1.0 - plano.dot(Vector2(-sin(m), -cos(m))))
	return d - (0.06 if _caja.size.x < 0.5 and _caja.size.y < 0.6 else 0.0)


## El agua de este mueble, si la lleva el módulo "hogar" (interruptor "agua_casas").
func _con_agua() -> bool:
	if _fuente == null or not _fuente.agua.activa():
		return false
	return registrado or not guarda or _fuente.agua.hay_balde()  # (con el balde en la mano, primero el agua)


## La pileta con mueble sin registrar: E registra, R bebe.
func _agua_segunda() -> bool:
	return _fuente != null and _fuente.agua.activa() and not _con_agua()


func pistas_accion() -> Array:
	if _con_agua():
		return _fuente.agua.pistas_de(_fuente)
	if _agua_segunda():
		return [modulo.mundo.hud.pistas.desde_frase("interactuar", texto_accion()), {"accion": "reparar", "texto": "Drink from the tap"}]
	if _gas_segundo():
		return [modulo.mundo.hud.pistas.desde_frase("interactuar", texto_accion()), {"accion": "reparar", "texto": "Turn off the gas" if encendido else "Light the burner"}]
	return [modulo.mundo.hud.pistas.desde_frase("interactuar", texto_accion())]


## La cocina con horno sin registrar: E registra, R prende o apaga la hornalla.
func _gas_segundo() -> bool:
	if uso != "gas" or not guarda or registrado:
		return false
	var hogar = modulo.mundo.modulo("hogar")
	return hogar == null or hogar.balde == null or not hogar.balde.en_mano()  # (con el balde en la mano, R es dejarlo)


## Cocina o estufa encendida y tú con un balde de agua turbia en la mano: E la hierve.
func _hierve() -> bool:
	if not encendido or not uso in ["gas", "estufa"] or id == "calefon":
		return false
	var hogar = modulo.mundo.modulo("hogar")
	return hogar != null and hogar.balde != null and hogar.balde.puede_hervir()


func _tocar_gas(principal) -> void:
	if not encendido and principal.mochila.cantidad(principal.OBJETOS["fosforos"]["nombre"]) == 0:
		modulo.sonar("gas", global_position, 0.4)
		principal.mostrar_mensaje("It hisses. You need matches to light it.", 2.5)
	else:
		modulo.sonar("tecla_1", global_position, 0.6, 0.8)  # la perilla
		encender(not encendido)


## R: el segundo gesto (llenar, vaciar, beber de la cisterna).
func usar_segundo(principal) -> bool:
	if _con_agua():
		_fuente.agua.segundo(_fuente)
		return true
	if _agua_segunda():
		_fuente.agua.beber_de(_fuente)
		return true
	if _gas_segundo():
		if _ocupado <= _ahora():
			_ocupado = _ahora() + 0.35
			_tocar_gas(principal)
		return true
	return false


func texto_accion() -> String:
	if _con_agua():
		return _fuente.agua.texto(_fuente)
	if _hierve():
		return "boil the water"
	var n := MueblesNuevos.nombre(id)
	if guarda and not registrado:
		return "search " + n.to_lower()
	match uso:
		"sentarse":
			if global_basis.y.y < 0.7:
				return "stand it back up"
			return "stand up" if modulo.sentado_en == self else "sit down"
		"dormir": return "sleep"
		"tele": return "turn off the TV" if encendido else "turn on the TV"
		"radio": return Emisora.accion(_emisora_n) if Fisica.on("propaganda") else "turn off the radio" if encendido else "turn on the radio"
		"radio_punto": return "turn off the radio" if encendido else "turn on the radio"
		"tocadiscos": return "lift the needle" if encendido else "play the record"
		"lampara": return "turn off the lamp" if encendido else "turn on the lamp"
		"canilla": return "drink from the tap" if modulo.puede_beber(self) else "open the tap"
		"inodoro": return "flush"
		"gas": return "turn off the gas" if encendido else "light the burner"
		"estufa": return "smother the stove" if encendido else "light the stove"
		"telefono": return "pick up the phone"
		"soda": return "buy a soda (1 kopeck)"
		"ajedrez": return "make a move"
		"girar": return "give it a spin"
		"leer": return "read " + n.to_lower()
		"tienda": return _tiendas().texto_aparato(self) if _tiendas() else ""
		"tocar": return VERBOS.get(id, "touch " + n.to_lower())
	return ""


func usar(principal) -> void:
	if _con_agua():
		_fuente.agua.usar(_fuente)
		return
	if _hierve():
		modulo.mundo.modulo("hogar").balde.hervir(self, global_position + Vector3(0, 0.95, 0))
		return
	if guarda and not registrado:
		_registrar(principal)
		return
	if _ocupado > _ahora():
		return
	_ocupado = _ahora() + 0.35
	match uso:
		"sentarse":
			if global_basis.y.y < 0.7:
				modulo.enderezar(cuerpo)
			elif modulo.sentado_en == self:
				modulo.levantarse()
			else:
				modulo.sentar(self)
		"dormir":
			modulo.sonar("resorte", global_position, 0.7)
			principal.dormir()
		"tele", "radio", "tocadiscos", "lampara": _electrico(principal)
		"radio_punto":
			if encendido:
				modulo.sonar("tecla_1", global_position, 0.7)
				principal.mostrar_mensaje(MueblesTextos.SOLDADA, 3.0)
			else:
				encender(true)
				_decir_programa()
		"canilla": _canilla()
		"inodoro":
			_ocupado = _ahora() + 5.0
			cadena(principal)
		"gas": _tocar_gas(principal)
		"estufa":
			if not encendido and principal.mochila.cantidad(principal.OBJETOS["fosforos"]["nombre"]) == 0:
				principal.mostrar_mensaje("Firewood, paper, a full stove. No matches. Of course.", 2.5)
			else:
				encender(not encendido)
				modulo.sonar("chapa_abre", global_position, 0.6)  # la puertita
				if encendido:
					principal.mostrar_mensaje(MueblesTextos.al_azar(MueblesTextos.TOCAR["estufa_burzhuika"]), 4.0)
		"telefono":
			_ocupado = _ahora() + 6.0
			modulo.sonar("telefono", global_position, 0.8)
			_girar_disco()
			var g: Array = MueblesTextos.al_azar(MueblesTextos.TELEFONO)
			get_tree().create_timer(2.2).timeout.connect(func(): principal.mostrar_mensaje("%s: \"%s\"" % [g[0], g[1].replace("\"", "'")], 7.0))
		"soda": modulo.soda(self)
		"ajedrez":
			modulo.sonar("madera_1", global_position, 0.5, 1.5)
			principal.mostrar_mensaje(MueblesTextos.al_azar(MueblesTextos.AJEDREZ), 3.0)
		"girar":
			_ocupado = _ahora() + 1.0
			modulo.sonar("chirrido", global_position, 0.7)
			var t := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if _partes.has("gira"):
				t.tween_property(_partes["gira"], "rotation:y", _partes["gira"].rotation.y + 14.0, 8.0)
		"leer":
			modulo.sonar_golpe("papel", global_position, 0.6)
			modulo.leer(MueblesTextos.nota(id, semilla))
		"tienda":
			if _tiendas():
				_tiendas().usar_aparato(self, principal)
		"tocar": _tocar(principal)


func cadena(principal) -> void:
	modulo.sonar("inodoro", global_position, 0.8)
	if _partes.has("cadena"):
		var t := create_tween()
		t.tween_property(_partes["cadena"], "position:y", _partes["cadena"].position.y - 0.1, 0.12)
		t.tween_property(_partes["cadena"], "position:y", _partes["cadena"].position.y, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	principal.mostrar_mensaje(MueblesTextos.al_azar(MueblesTextos.TIRAR), 2.5)


func _ahora() -> float:
	return Time.get_ticks_msec() / 1000.0


func _tocar(principal) -> void:
	var s: String = SONIDO_TOCAR.get(id, "")
	if s == "":
		modulo.sonar_golpe(MueblesNuevos.material(id), global_position, 0.5)
	else:
		modulo.sonar(s, global_position, 0.8)
	_ocupado = _ahora() + 1.2
	if MueblesTextos.TOCAR.has(id):
		principal.mostrar_mensaje(MueblesTextos.al_azar(MueblesTextos.TOCAR[id]), 3.2)
	if id in ["despertador", "piano", "acordeon"]:
		principal.energia_mundo.ruido(global_position, 16.0)
	# Lo que se mueve al tocarlo
	if _partes.has("viga"):
		var t := create_tween()
		for k in [0.3, -0.26, 0.2, -0.12, 0.0]:
			t.tween_property(_partes["viga"], "rotation:z", k, 0.6).set_trans(Tween.TRANS_SINE)
	if _partes.has("aguja"):
		var t := create_tween()
		t.tween_property(_partes["aguja"], "rotation:z", -0.9, 0.2)
		t.tween_property(_partes["aguja"], "rotation:z", 0.0, 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if _partes.has("pendulo"):
		_tiempo = 0.0
		set_process(true)


func _girar_disco() -> void:
	if not _partes.has("disco"):
		return
	var d: Node3D = _partes["disco"]
	var t := create_tween()
	for k in 4:
		t.tween_property(d, "rotation", d.rotation, 0.02)
		t.tween_method(func(a: float): d.basis = Basis(_eje_disco(), a), 0.0, -2.4 + k * 0.3, 0.25)
		t.tween_method(func(a: float): d.basis = Basis(_eje_disco(), a), -2.4 + k * 0.3, 0.0, 0.3)


func _eje_disco() -> Vector3:
	return Vector3(0, 0.75, 0.66).normalized() if id.begins_with("telefono") else Vector3.BACK


# ---------------------------------------------------------------- lo que se enciende

func _electrico(principal) -> void:
	modulo.sonar("tecla_2", global_position, 0.7)
	if uso == "radio" and encendido and is_instance_valid(_receptor) and Emisora.siguiente(_emisora_n) > 0:
		_emisora_n = Emisora.siguiente(_emisora_n)
		var emisora: Node = modulo.mundo.modulo("propaganda").emisora
		emisora.sintonizar(_receptor, _emisora_n)
		emisora.anunciar(_emisora_n)
		return
	if encendido:
		encender(false)
	elif not modulo.hay_corriente(global_position):
		principal.mostrar_mensaje(MueblesTextos.al_azar(MueblesTextos.SIN_LUZ), 2.6)
	else:
		encender(true)
		if uso in ["tele", "radio"]:
			_programa = 1.0


func encender(si: bool) -> void:
	encendido = si
	if uso == "gas" or uso == "estufa":  # quita el frío (ver frio.gd)
		if si:
			add_to_group("calor")
		elif is_in_group("calor"):
			remove_from_group("calor")
	var parte: MeshInstance3D = _partes.get("luz")
	var color := Color(1.0, 0.72, 0.4)
	var fuerza := 2.2
	var alcance := 5.5
	var brillo := 1.5
	match uso:
		"tele":
			color = Color(0.62, 0.8, 1.0)
			fuerza = 1.6
			alcance = 4.5
		"radio", "radio_punto":
			fuerza = 1.5
			alcance = 1.2
			brillo = 0.3
		"gas":
			color = Color(0.35, 0.6, 1.0)
			alcance = 2.0
			brillo = 0.7
		"estufa":
			color = Color(1.0, 0.5, 0.18)
			alcance = 5.0
			brillo = 1.6
		"techo":
			alcance = 7.5
			brillo = 1.8
	if parte:
		parte.material_override = null
		if si:
			parte.material_override = MaterialesMuebles.encendido(String(parte.mesh.surface_get_material(0).resource_name).trim_prefix("mueble_"), color, fuerza)
	if si and _luz == null and uso != "tocadiscos":
		_luz = OmniLight3D.new()
		_luz.light_color = color
		_luz.light_energy = brillo
		_luz.omni_range = alcance
		_luz.omni_attenuation = 1.2
		_luz.shadow_enabled = false
		_luz.distance_fade_enabled = true
		_luz.distance_fade_begin = 22.0
		_luz.distance_fade_length = 8.0
		var donde: Vector3 = parte.position if parte else Vector3(_caja.get_center().x, _caja.end.y + 0.1, _caja.get_center().z)
		if uso == "tele":
			donde.z += 0.35
			donde.y += 0.15
		elif uso == "techo":
			donde.y -= 0.12
		donde.y = minf(donde.y, _caja.end.y + 0.1)
		if id.begins_with("cocina_gas"):
			donde.y = 0.97  # (sobre las hornallas, no sobre la tapa)
		_luz.position = donde
		add_child(_luz)
	if _luz:
		_luz.visible = si
	if uso == "gas" and id != "calefon":
		_llamas(si)
	if uso in ["radio", "radio_punto"] and _unanimidad(si):
		_tiempo = 0.0
		set_process(si)
		return
	var son: String = {"tele": "tele_bucle", "radio": "radio_bucle", "radio_punto": "radio_voz_bucle", "tocadiscos": "tocadiscos_bucle", "gas": "gas", "estufa": "fuego"}.get(uso, "")
	if son == "gas":
		if si:
			modulo.sonar("gas", global_position, 0.7)
	elif son != "":
		if _bucle == null:
			_bucle = modulo.bucle(self, "fuego" if son == "fuego" else "mueble_" + son)
		_bucle.volume_db = (-14.0 if son == "fuego" else -4.0) if si else -80.0
	_tiempo = 0.0
	set_process(si and uso != "lampara" and uso != "techo" and uso != "gas" and uso != "estufa")


# Con "propaganda", las radios sintonizan las emisoras de verdad (voz, canciones y subtítulos). Sin ella, el murmullo y los textos propios de siempre. Devuelve si la hay.
func _unanimidad(si: bool) -> bool:
	var prop: Node = modulo.mundo.modulo("propaganda") if Fisica.on("propaganda") else null
	var emisora: Node = prop.emisora if prop else null
	if is_instance_valid(_receptor):
		if not si and emisora:
			emisora.apagar(_receptor)
			_receptor = null
			_emisora_n = 0
		return true
	if emisora == null:
		return false
	if si:
		_receptor = emisora.encender(self, _caja.get_center(), 9.0, -7.0 if uso == "radio_punto" else -4.0)
		_emisora_n = 1
	return true


func _exit_tree() -> void:
	if is_instance_valid(_receptor) and is_queued_for_deletion():
		_unanimidad(false)


func _llamas(si: bool) -> void:
	var f := get_node_or_null("llamas")
	if si and f == null:
		f = Node3D.new()
		f.name = "llamas"
		add_child(f)
		# (la cocina con horno tiene la tapa levantada: las hornallas quedan más abajo que su caja)
		var sitios: Array = [Vector3(-0.115, 0.875, 0.105), Vector3(0.115, 0.875, -0.125)] if id.begins_with("cocina_gas") else [Vector3(-0.15, _caja.end.y + 0.005, 0.0), Vector3(0.15, _caja.end.y + 0.005, 0.0)]
		for sitio in sitios:
			var mi := MeshInstance3D.new()
			mi.mesh = modulo.malla_llama()
			mi.position = sitio
			f.add_child(mi)
	if f:
		f.visible = si


func _process(delta: float) -> void:
	_tiempo += delta
	if uso == "tele" and _luz:
		_luz.light_energy = 1.2 + 0.35 * sin(_tiempo * 9.0) * sin(_tiempo * 2.3) + (0.4 if fmod(_tiempo, 3.7) < 0.09 else 0.0)
	if uso == "tocadiscos" and _partes.has("disco"):
		_partes["disco"].rotate_y(-delta * 3.49)
	if _partes.has("pendulo"):
		_partes["pendulo"].rotation.z = 0.16 * sin(_tiempo * 4.0) * clampf(1.0 - _tiempo / 20.0, 0.0, 1.0)
		if _tiempo > 20.0:
			set_process(false)
	if uso in ["tele", "radio", "radio_punto"]:
		_programa -= delta
		if _programa < 0.0:
			_programa = randf_range(11.0, 17.0)
			_decir_programa()
	if uso in ["tele", "radio", "tocadiscos"] and fmod(_tiempo, 2.0) < delta and not modulo.hay_corriente(global_position):
		encender(false)


func _decir_programa() -> void:
	if is_instance_valid(_receptor):
		return  # ya habla la emisora
	if _programa <= 0.0:
		_programa = 13.0
	var m = modulo.mundo
	if m.jugador.global_position.distance_to(global_position) > 6.5:
		return
	if uso == "tele":
		var p: Array = MueblesTextos.al_azar(MueblesTextos.PROGRAMAS_TELE)
		m.mostrar_mensaje("%s: %s" % [p[0], p[1]], 5.0)
	else:
		m.mostrar_mensaje("Radio: " + String(MueblesTextos.al_azar(MueblesTextos.PROGRAMAS_RADIO)), 5.0)


func _canilla() -> void:
	_ocupado = _ahora() + 3.0
	modulo.sonar("bomba" if id == "bomba_agua" else "canilla", global_position, 0.7)
	var c := chorro()
	get_tree().create_timer(2.6).timeout.connect(func(): if is_instance_valid(c): c.emitting = false)
	get_tree().create_timer(3.6).timeout.connect(func(): if is_instance_valid(c): c.queue_free())
	modulo.beber(self)


## El agua cayendo del grifo, hasta que alguien le ponga emitting = false.
func chorro() -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.mesh = modulo.malla_gota()
	c.amount = 40 if id != "ducha" else 90
	c.lifetime = CAE.get(id, 0.3)
	c.direction = Vector3.DOWN
	c.spread = 3.0 if id != "ducha" else 22.0
	c.initial_velocity_min = 0.8
	c.initial_velocity_max = 1.1
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.008
	c.position = CHORRO.get(id, Vector3(0, _caja.end.y, 0))
	add_child(c)
	return c

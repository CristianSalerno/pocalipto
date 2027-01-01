## EL ARSENAL (MS-07): las armas de época que se encuentran (de fuego, de golpe y de tirar). Se equipan desde
## el inventario ("Equip"), con R1 del mando o con la rueda en primera persona. La pistola y la pala de siempre
## siguen siendo cosa de mundo_3d.gd: aquí solo se añade. Los números, en datos/armas.gd.
## - De fuego: dispara scripts/3d/armas/disparos.gd (se le cambia el arma); aquí van el modelo y las posturas.
## - De golpe y de tirar: todo está aquí.
extends Node3D

const Habilidades = preload("res://datos/habilidades.gd")
const ModeloArma := preload("res://scripts/3d/armas/modelo_arma.gd")
const ManoEnMango := preload("res://scripts/3d/armas/mano_en_mango.gd")
const Animar := preload("res://scripts/3d/armas/animar_arma.gd")
const Manejo := preload("res://scripts/3d/armas/manejo_arma.gd")
const PosturaMuneco := preload("res://scripts/3d/armas/postura_muneco.gd")
const Explosivos := preload("res://scripts/3d/armas/explosivos.gd")
const BotellaFuego := preload("res://scripts/3d/armas/botella_fuego.gd")
const BrazoGuido := preload("res://scripts/3d/brazo_guido.gd")
const CelularEnMano := preload("res://scripts/celular/celular_en_mano.gd")
const Mando := preload("res://scripts/mando.gd")
const GolpesEstilo := preload("res://datos/golpes_estilo.gd")
const CODO_FP_D := Vector3(0.27, -0.5, 0.0)     # dónde caen los codos en primera persona (cámara)
const CODO_FP_I := Vector3(-0.26, -0.5, -0.05)
const MUNECA_GOLPE := 1.7                       # cuánto se deja doblar la muñeca en pleno golpe (rad)
const CAPA_FP := 1 << 18
const PIEL_FP := 0.78
const CAPA_CUERPO := 2
const ORDEN := ["comisaria", "revolver", "doscanos", "cerrojo", "asalto", "tambor", "hozymartillo", "hoz", "martillo",
	"llave", "zapador", "hacha", "cano", "balalaika",
	"cuchillo", "bayoneta", "cuchilla", "sable", "espadon", "hachuela", "hacha_bombero", "palanca", "cabilla",
	"tabla", "sarten", "maza", "hockey", "senal", "rodillo", "sopapa", "botella",
	"lanzacohetes", "dinamita", "granada", "carga"]
const PEGA_A := 0.11   # segundos entre empezar el golpe y que llegue
const TIEMPO_GOLPE := 0.3

var mundo: Node3D
var en_mano := ""
var botellas: Node3D
var explosivos: Node3D       # cohetes, dinamita, granadas y cargas (DT-03)
var _golpe_que := 0
var _estilo := ""             # el movimiento en marcha (datos/golpes_estilo.gd); "" = el de siempre
var _rebota := false          # dio contra algo duro: vuelve por donde vino
var _guardadas := []
var _pega_en := 0.0
var _tira_en := 0.0
var _luz_apagada := false     # la luz del teléfono la apagó el arma larga: al guardarla vuelve

# Primera persona
var _fp: Node3D
var _fp_modelos := {}         # clave -> {"nodo", "piezas", "boca", "izq"}
var _der: Node3D
var _izq: Node3D
var _izq_base := Transform3D()
var _sacar := 0.0
var manejo: RefCounted        # las armas nuevas (interruptor "armas_vivas")
var _ve_izq := false
var _agarres := {}             # brazo → dónde agarra el arma (para recolocarlo durante los golpes)
var _brazos_girados := false
var _ruedas := {}              # brazo → cuánto rodó el puño sobre el mango (rad)
var _visto_fp := ""

# Tercera persona (el muñeco)
var _cuerpo: Node3D           # con qué modelo se enganchó (si el muñeco se rehace, se vuelve a enganchar)
var _tp_modelos := {}
var _tp: Node3D
var _tp_izq: Node3D
var _apunta_tp := 0.0
var muneco: RefCounted        # el muñeco con las armas nuevas (interruptor "armas_vivas")


func preparar(p_mundo: Node3D) -> void:
	mundo = p_mundo
	process_priority = 50     # después del muñeco
	botellas = BotellaFuego.new()
	botellas.mundo = mundo
	add_child(botellas)
	explosivos = Explosivos.new()
	add_child(explosivos)
	explosivos.preparar(mundo)
	var efectos = mundo.disparos.efectos
	for d in Armas.GOLPE.values():
		efectos._cargar(d["aire"])
		for s in d["sonidos"]:
			efectos._cargar(s)
	for s in ["vidrio_roto_1", "vidrio_roto_2", "vidrio_roto_3", "botella_incendio", "botella_mecha", "nafta_prende", "sarten_hoz_martillo"]:
		efectos._cargar(s)
	mundo.jugador.golpe_propio = _golpear
	muneco = PosturaMuneco.new(self)
	mundo.jugador.postura_arma = _postura
	mundo.jugador.punta_viva = func(): return muneco.boca_alta() if muneco.toca() != "" else null
	mundo.mochila.cambiada.connect(_mirar_mochila)
	_crear_fp()
	manejo = Manejo.new()
	manejo.preparar(self)
	for clave in ORDEN:   # se cargan ahora para que sacarlas no dé un tirón
		if clave != "hozymartillo":
			_guardadas.append(load("res://assets/armas/%s.glb" % clave))


# ------------------------------------------------------------------ sacar y guardar

## Qué objeto de la mochila es cada arma ("hozymartillo" son dos).
func _nombre_objeto(clave: String) -> String:
	return String(mundo.mochila.datos_de_tipo(clave)["nombre"])


func tiene(clave: String) -> bool:
	if clave == "hozymartillo":
		return tiene("hoz") and tiene("martillo")
	return mundo.mochila.cantidad(_nombre_objeto(clave)) > 0


func datos() -> Dictionary:
	if Armas.ARMAS.has(en_mano):
		return Armas.ARMAS[en_mano]
	return Armas.GOLPE.get(en_mano, Armas.TIRAR.get(en_mano, {}))


func de_fuego() -> bool:
	return en_mano != "" and Armas.es_fuego(en_mano)


func de_golpe() -> bool:
	return Armas.GOLPE.has(en_mano)


func dos_manos() -> bool:
	return en_mano != "" and Armas.dos_manos(en_mano)


## Desde el inventario: la saca, o la guarda si ya la llevaba.
func alternar(clave: String) -> void:
	if clave in ["hoz", "martillo"] and tiene("hoz") and tiene("martillo"):
		clave = "hozymartillo"
	if en_mano == clave:
		guardar_arma()
	else:
		equipar(clave)


func equipar(clave: String, callado := false) -> void:
	if not tiene(clave):
		return
	if mundo.lleva_pala:
		mundo.lleva_pala = false
		mundo.jugador.lleva_pala = false
	var tenia_luz: bool = _luz_apagada
	en_mano = clave
	_sacar = 0.0
	_pega_en = 0.0
	_tira_en = 0.0
	var fuego := Armas.es_fuego(clave)
	mundo.lleva_pistola = fuego
	mundo.jugador.lleva_pistola = fuego
	mundo.jugador.pose_arma = "pistola" if fuego else "pala"
	mundo.disparos.poner_arma(clave if fuego else "pistola")
	_poner_fp(clave)
	_poner_tp(clave)
	if callado:
		return
	var texto := "You take out the %s" % String(datos()["nombre"]) if not fuego else String(datos()["nombre"])
	if clave == "hozymartillo":
		texto = "Sickle AND hammer. The workers are united, comrade"
		mundo.disparos.efectos.sonar("sarten_hoz_martillo", mundo.jugador.global_position + Vector3.UP, 0.0)
	elif clave == "botella":
		mundo.disparos.efectos.sonar("botella_mecha", mundo.jugador.global_position + Vector3.UP, -4.0)
	elif not (fuego and SonidoVivo.arma_evento(clave, "equipar", mundo.jugador.global_position + Vector3.UP)):
		mundo.sonar_mano("equipo/hebilla" if fuego else "equipo/tela", -8.0, 0.95)
	if dos_manos() and mundo.lleva_linterna and not mundo.movil.abierto:
		mundo.alternar_linterna()
		_luz_apagada = true
		texto = "Two-handed: you put the phone light away"
	elif tenia_luz and not dos_manos():
		_volver_la_luz()
	mundo.mostrar_mensaje(texto, 2.0)


func guardar_arma(callado := false) -> void:
	if en_mano == "":
		return
	var era: String = datos()["nombre"]
	var clave_era := en_mano
	en_mano = ""
	mundo.lleva_pistola = false
	mundo.jugador.lleva_pistola = false
	mundo.jugador.pose_arma = ""
	mundo.disparos.poner_arma("pistola")
	_poner_fp("")
	_poner_tp("")
	_volver_la_luz()
	if not callado:
		if not SonidoVivo.arma_evento(clave_era, "guardar", mundo.jugador.global_position + Vector3.UP):
			mundo.sonar_mano("equipo/tela", -10.0)
		mundo.mostrar_mensaje("You put away the %s" % era.to_lower(), 1.4)


func _volver_la_luz() -> void:
	if _luz_apagada and not mundo.lleva_linterna and mundo.movil.funciona():
		mundo.alternar_linterna()
	_luz_apagada = false


## R1 y rueda: manos vacías → pistola → pala → lo que haya en la mochila → manos vacías.
## Devuelve false si no hay armas de época (entonces manda lo de siempre).
func siguiente(paso := 1) -> bool:
	var fila := [""]
	if not mundo.pistola_robada():
		fila.append("pistola")
	if mundo.mochila.cantidad("Diglater Shovel") > 0:
		fila.append("pala")
	var hay := false
	for clave in ORDEN:
		if clave in ["hoz", "martillo"] and tiene("hozymartillo"):
			continue
		if tiene(clave):
			fila.append(clave)
			hay = true
	if not hay:
		return false
	var ahora := en_mano
	if en_mano == "":
		ahora = "pala" if mundo.lleva_pala else ("pistola" if mundo.lleva_pistola else "")
	var va: String = fila[posmod(fila.find(ahora) + paso, fila.size())]
	guardar_arma(true)
	match va:
		"":
			if mundo.lleva_pala:
				mundo.alternar_pala()
			elif mundo.lleva_pistola:
				mundo.alternar_pistola()
			else:
				mundo.mostrar_mensaje("Empty hands", 1.0)
		"pistola":
			if not mundo.lleva_pistola:
				mundo.alternar_pistola()
		"pala":
			if not mundo.lleva_pala:
				mundo.alternar_pala()
		_:
			equipar(va)
	return true


## Si la tiras, la vendes o se gasta, deja de estar en la mano.
func _mirar_mochila() -> void:
	if en_mano == "" or tiene(en_mano):
		return
	if en_mano == "hozymartillo" and (tiene("hoz") or tiene("martillo")):
		equipar("hoz" if tiene("hoz") else "martillo", true)
	else:
		guardar_arma(true)


# ------------------------------------------------------------------ usar

## Lo llama el mundo en cada fotograma con un arma de época en la mano. `clic` = acaba de hacer clic (o tocar).
func usar(clic: bool) -> void:
	var ya: bool = clic or Input.is_action_just_pressed("disparar")
	if de_fuego():
		if datos().get("auto"):
			var pulsa: bool = Input.is_action_pressed("disparar") \
					or (mundo.primera_persona and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
			# (trabada o vacía, un aviso por apretón y no una ristra)
			if ya or (pulsa and mundo.disparos.arma.balas > 0 and not mundo.disparos.arma.trabada):
				mundo.disparar()
		elif ya:
			mundo.disparar()
	elif ya and mundo.jugador.espera_golpe <= 0.0 and mundo.jugador.puede_moverse:
		mundo.jugador._golpear()


## Lo llama el muñeco al golpear (tecla F o el clic). Devuelve true si el golpe lo da el arsenal.
func _golpear() -> bool:
	if en_mano == "" or de_fuego():
		return false
	var j: Node3D = mundo.jugador
	var d := datos()
	if Armas.TIRAR.has(en_mano):
		j.espera_golpe = float(d["espera"])
		_estilo = ""
		j.tiempo_golpe = TIEMPO_GOLPE
		_tira_en = 0.14
		return true
	if j.supervivencia and j.supervivencia.energia < float(d["energia"]):
		return true
	j.espera_golpe = float(d["espera"])
	_golpe_que += 1
	_estilo = GolpesEstilo.cual(d, _golpe_que)
	_rebota = false
	var dura := TIEMPO_GOLPE if _estilo == "" else GolpesEstilo.dura(d)
	j.tiempo_golpe = 0.0
	j.tiempo_golpe = dura
	if j.supervivencia:
		j.supervivencia.gastar_energia(float(d["energia"]) * Personajes.rasgo("cansancio") * Habilidades.factor("cansancio_golpe"))
	_pega_en = PEGA_A if _estilo == "" else dura * GolpesEstilo.PEGA
	mundo.disparos.efectos.sonar(d["aire"], j.global_position + Vector3(0, 1.3, 0), -6.0, randf_range(0.92, 1.08))
	return true


## El golpe llega: hiere a los que estén delante, los más cercanos primero.
func _pegar() -> void:
	if not de_golpe():
		return
	var d := datos()
	var j: Node3D = mundo.jugador
	var delante := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var alcance: float = float(d["alcance"]) * Personajes.rasgo("alcance")
	var cerca := []
	var vistos := {}   # los rivales están en dos grupos: que no cobren doble
	for e in get_tree().get_nodes_in_group("enemigos") + get_tree().get_nodes_in_group("rivales") + get_tree().get_nodes_in_group("animales"):
		if vistos.has(e):
			continue
		vistos[e] = true
		var hacia: Vector3 = e.global_position - j.global_position
		if absf(hacia.y) > 3.0:
			continue
		hacia.y = 0
		var lejos := hacia.length()
		if lejos > alcance or (lejos > 0.5 and rad_to_deg(delante.angle_to(hacia.normalized())) > float(d["angulo"]) / 2.0):
			continue
		cerca.append([lejos, e])
	cerca.sort_custom(func(a, b): return a[0] < b[0])
	var dados := 0
	for par in cerca:
		if dados >= int(d["varios"]):
			break
		var dano: float = float(d["dano"]) * Personajes.rasgo("golpe") * (1.0 if dados == 0 else 0.6) * j.efecto("golpe")
		if par[1].has_method("recibir_golpe_arma"):
			par[1].recibir_golpe_arma(dano, j.global_position, en_mano)
		else:
			par[1].recibir_golpe(dano, j.global_position)
		dados += 1
	# FUEGO AMIGO: un compañero delante también cobra
	var amigos := 0
	if dados < int(d["varios"]) and Red.activa():
		amigos = Red.extra.fuego_amigo(j.global_position, delante, alcance, float(d["angulo"]), en_mano, int(d["varios"]) - dados)
	var pared := false
	var punto := j.global_position + delante + Vector3(0, 0.2, 0)
	var mata := false
	if dados > 0:
		var primero: Node3D = cerca[0][1]
		punto = primero.global_position + Vector3(0, 1.2, 0)
		mata = primero.has_method("esta_rematado") and primero.esta_rematado()
	elif amigos > 0:
		punto = j.global_position + delante * 0.9 + Vector3(0, 1.2, 0)
	elif not preload("res://scripts/3d/caido.gd").golpear_cerca(get_tree(), j.global_position, delante, alcance, float(d["dano"]) * Personajes.rasgo("golpe") * j.efecto("golpe")):
		if not d.has("rompe") or not _mazazo(d, delante, alcance):
			_contra_la_pared(d, delante, alcance)
			return
		pared = true
		_rebota = true
	var suenan: Array = d["sonidos"]
	mundo.disparos.efectos.sonar(suenan[_golpe_que % suenan.size()] if en_mano != "balalaika" else suenan.pick_random(),
			punto, 0.0, randf_range(0.94, 1.06))
	if pared:
		return
	if mundo.efectos:
		mundo.efectos.polvo(punto, 0.35, Color(0.22, 0.015, 0.015))
		if d["aire"] == "aire_filo" or mata:
			mundo.efectos.sangre(punto, delante * 2.0, 0.8 if mata else 0.4)
	if d.has("ruido"):
		mundo.energia_mundo.ruido(j.global_position, float(d["ruido"]))
	# el golpe pesa: el arma se clava un instante, la cámara acompaña y sale la marca
	j.pausa_golpe = clampf(0.035 + float(d.get("empuje", 3.0)) * 0.008, 0.045, 0.09) * (1.3 if mata else 1.0)
	if mundo.golpes_vista:
		mundo.golpes_vista.patear(GolpesEstilo.PATADA.get(_estilo, Vector3(-0.03, 0.01, 0.0)))
	mundo.disparos.marca.dar("cuerpo", mata, punto)
	Mando.vibrar(0.35, 0.2, 0.1)
	j.golpe_acertado.emit()


## No había nadie: si delante hay algo duro, el arma suena, salta polvo (o chispas) y rebota.
func _contra_la_pared(d: Dictionary, delante: Vector3, alcance: float) -> void:
	var j: Node3D = mundo.jugador
	var a: Vector3 = j.global_position + Vector3(0, 1.25, 0)
	var dir := delante
	if mundo.primera_persona and mundo.camara:
		a = mundo.camara.global_position
		dir = -mundo.camara.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(a, a + dir * alcance * 0.9, 1 | 16, [j.get_rid()])
	var da := j.get_world_3d().direct_space_state.intersect_ray(q)
	if da.is_empty():
		return
	_rebota = true
	var suenan: Array = d["sonidos"]
	var metal: bool = suenan.has("mazazo_cano") or d["aire"] == "aire_filo"
	mundo.disparos.efectos.sonar("mazazo_cano" if metal else "mazazo_1", da["position"], -5.0, randf_range(1.05, 1.2))
	if mundo.efectos:
		mundo.efectos.polvo(da["position"], 0.4)
		if metal:
			mundo.efectos.chispas(da["position"], da["normal"], 0.25)
	if mundo.golpes_vista:
		mundo.golpes_vista.patear(Vector3(0.012, -0.012, -0.015))
	j.pausa_golpe = 0.04
	Mando.vibrar(0.2, 0.1, 0.08)


## La maza contra una pared: abre un pedazo donde pega. Devuelve si había algo duro delante.
func _mazazo(d: Dictionary, delante: Vector3, alcance: float) -> bool:
	var j: Node3D = mundo.jugador
	var desde: Vector3 = j.global_position + Vector3(0, 1.35, 0)
	var dir := delante
	if mundo.primera_persona:
		desde = mundo.camara.global_position
		dir = -mundo.camara.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(desde, desde + dir * (alcance + 0.35), 1, [j.get_rid()])
	var x := get_world_3d().direct_space_state.intersect_ray(q)
	if x.is_empty() or not x["collider"] is StaticBody3D:
		return false
	var punto: Vector3 = x["position"] + dir * 0.12  # (un pelo adentro: la maza entra)
	mundo.disparos.efectos.sonar(String((d["sonidos"] as Array).pick_random()), punto, 2.0, randf_range(0.92, 1.05))
	mundo.camara_arriba.sacudir(0.35)
	Mando.vibrar(0.6, 0.7, 0.16)
	mundo.energia_mundo.ruido(j.global_position, float(d["ruido"]))
	j.golpe_acertado.emit()
	mundo.modulo("destruccion").explotar(punto, String(d["rompe"]))
	return true


func _tirar() -> void:
	var nombre := _nombre_objeto(en_mano)
	if not Armas.TIRAR.has(en_mano) or mundo.mochila.cantidad(nombre) < 1:
		return
	var j: Node3D = mundo.jugador
	var dir := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var desde: Vector3 = j.global_position + Vector3(0, 1.55, 0) + dir * 0.5
	var fuerza: float = datos()["fuerza"]
	if mundo.primera_persona:
		var b: Basis = mundo.camara.global_basis
		desde = mundo.camara.global_position - b.z * 0.45 + b.x * 0.18
		dir = -b.z
	else:
		fuerza *= 0.72
	var vel: Vector3 = (dir + Vector3.UP * 0.32).normalized() * fuerza + j.velocity * 0.5
	if en_mano == "botella":
		botellas.tirar(desde, vel)
		Red.extra.botella_tirada(desde, vel)
	else:
		explosivos.tirar(en_mano, desde, vel)
		Red.extra.explosivo_tirado(en_mano, desde, vel)
	mundo.disparos.efectos.sonar("aire_pesado", desde, -6.0, 1.15)
	mundo.mochila.quitar(nombre, 1)


# ------------------------------------------------------------------ primera persona

func _crear_fp() -> void:
	_fp = Node3D.new()
	_fp.name = "Pose_Arsenal"
	_fp.visible = false
	mundo.brazos_fp.add_child(_fp)
	var aspecto := Personajes.aspecto_fp(Ajustes.personaje).duplicate()
	# tan cerca de la cámara y a pleno sol la piel clara se quema: un punto más oscura
	var piel: Color = aspecto.get("piel", BrazoGuido.BASE_PIEL)
	aspecto["piel"] = Color(piel.r * PIEL_FP, piel.g * PIEL_FP, piel.b * PIEL_FP)
	_der = BrazoGuido.crear("Der", CAPA_FP, aspecto)
	_izq = BrazoGuido.crear("Izq", CAPA_FP, aspecto)
	for b in [_der, _izq]:
		b.poner_capa(CAPA_FP, false)
		_fp.add_child(b)
	vestir(aspecto)


## Los guantes y las mangas que lleva puestos, también en las manos de las armas (los cambia ropero.gd).
func vestir(aspecto: Dictionary) -> void:
	for b in [_der, _izq]:
		if b == null:
			continue
		for m in b.encima:
			m.queue_free()
		b.encima.clear()
		preload("res://scripts/3d/personajes/ropa_invierno.gd").vestir_brazo(b, aspecto.get("receta", {}), true)
		b.poner_capa(CAPA_FP, false)


func _modelo(clave: String, capa: int, sombra: bool) -> Dictionary:
	var n := ModeloArma.crear(clave, capa, sombra)
	return {"nodo": n, "piezas": Animar.preparar(n), "boca": n.find_child("boca", true, false),
			"izq": n.find_child("mano_izq", true, false), "llama": n.find_child("llama", true, false)}


## Dónde va la mano izquierda sobre el arma (en el espacio del arma).
func _apoyo(clave: String, m: Dictionary) -> Vector3:
	if m["izq"]:
		return _dentro(m["nodo"], m["izq"])
	return Vector3(0, -0.17, 0) if clave == "hacha" else Vector3(0, -0.13, 0)   # la balalaika, por el mástil, como un garrote


static func _dentro(raiz: Node3D, n: Node3D) -> Vector3:
	var t := Transform3D()
	while n != raiz:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t.origin


## Pone el modelo y las dos manos agarrándolo (se calcula una vez, al sacarla).
func _poner_fp(clave: String) -> void:
	for c in _fp_modelos:
		_fp_modelos[c]["nodo"].visible = false
	_visto_fp = clave
	if ArmasAnimacion.tiene(clave) and manejo.activo():
		_visto_fp = ""   # la lleva manejo_arma.gd
		return
	if clave == "" and manejo.vista != "":
		return           # (la está guardando él)
	if manejo.vista != "":
		manejo.soltar()
	if clave == "":
		_fp.visible = false
		return
	var es := "hoz" if clave == "hozymartillo" else clave
	var m := _fp_de(es)
	(m["nodo"] as Node3D).visible = true
	(m["nodo"] as Node3D).transform = Transform3D()
	# las manos se ponen con el arma ya inclinada como se lleva: si no, el codo gira con ella y sube
	_fp.transform = Transform3D(Basis.from_euler(_inclinada()), _reposo())
	var cam: Transform3D = mundo.brazos_fp.global_transform
	var codo_d: Vector3 = cam * CODO_FP_D
	var codo_i: Vector3 = cam * CODO_FP_I
	_agarres = {}
	_brazos_girados = false
	if Armas.es_fuego(clave):
		_agarrar(_der, "pistola", [Transform3D()], codo_d)
	else:
		_agarrar(_der, "pala", _giros(Transform3D()), codo_d)
	_ve_izq = true
	if clave == "hozymartillo":
		var otro := _fp_de("martillo")
		(otro["nodo"] as Node3D).visible = true
		var sitio := Transform3D(Basis.from_euler(Vector3(0, 0, 0.25)), Vector3(-0.36, 0.0, 0.0))
		(otro["nodo"] as Node3D).transform = sitio
		_agarrar(_izq, "pala", _giros(sitio), codo_i)
	elif Armas.es_fuego(clave) and not Armas.dos_manos(clave):
		_agarrar(_izq, "apoyo", [Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(-0.004, -0.012, -0.012))], codo_i)
	elif Armas.es_fuego(clave):   # la palma por debajo del guardamanos
		var a := _apoyo(clave, m)
		_agarrar(_izq, "pala", _giros(Transform3D(Basis(Vector3.RIGHT, -PI / 2), a)), codo_i)
	elif Armas.dos_manos(clave):
		_agarrar(_izq, "pala", _giros(Transform3D(Basis(), _apoyo(clave, m))), codo_i)
	else:
		_ve_izq = false
	_izq_base = _izq.transform


func _fp_de(clave: String) -> Dictionary:
	if not _fp_modelos.has(clave):
		_fp_modelos[clave] = _modelo(clave, CAPA_FP, false)
		_fp.add_child(_fp_modelos[clave]["nodo"])
	return _fp_modelos[clave]


func _giros(t: Transform3D) -> Array:
	var res := []
	for v in [false, true]:
		var base := t * Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO) if v else t
		for k in 24:
			res.append(base * Transform3D(Basis(Vector3.UP, TAU * k / 24.0), Vector3.ZERO))
	return res


func _agarrar(b: Node3D, pose: String, opciones: Array, codo: Vector3) -> void:
	b.poner_pose(pose, true)
	var mejor: Transform3D = opciones[0]
	var menos := INF
	if opciones.size() > 1:
		for o in opciones:
			b.colocar_agarre(_fp.global_transform * (o as Transform3D), codo)
			if b.doblez_pedido < menos:
				menos = b.doblez_pedido
				mejor = o
	b.colocar_agarre(_fp.global_transform * mejor, codo)
	_agarres[b] = mejor


## Durante un golpe el codo se queda abajo, fuera de cuadro, y lo que gira es la muñeca: si el antebrazo
## fuera pegado al arma, se le vería la punta cortada. fuerza: 0 en reposo, 1 en pleno golpe.
func _acomodar_brazos(fuerza: float) -> void:
	var cam: Transform3D = mundo.brazos_fp.global_transform
	for b in _agarres:
		if not b.visible:
			continue
		var codo := CODO_FP_D if b == _der else CODO_FP_I
		var mano: Vector3 = _fp.transform * (_agarres[b] as Transform3D).origin
		var alla := Vector3(codo.x + mano.x * 0.5, codo.y - 0.1, 0.12)
		var meta: Vector3 = cam * codo.lerp(alla, fuerza)
		var tope := lerpf(BrazoGuido.MUNECA_MAX, MUNECA_GOLPE, fuerza)
		# el puño rueda sobre el mango hasta donde la muñeca se dobla menos
		var rueda := 0.0
		if fuerza > 0.0:
			var menos := INF
			for i in range(-6, 7):
				var g := i * 0.26
				b.colocar_agarre(_fp.global_transform * _rodado(b, g), meta, "", tope)
				var cuesta: float = b.doblez_pedido + absf(g) * 0.3
				if cuesta < menos:
					menos = cuesta
					rueda = g
			rueda *= fuerza
			rueda = lerpf(float(_ruedas.get(b, 0.0)), rueda, 1.0 - exp(-22.0 * get_process_delta_time()))
		_ruedas[b] = rueda
		b.colocar_agarre(_fp.global_transform * _rodado(b, rueda), meta, "", tope)
	_brazos_girados = fuerza > 0.0


## El agarre de ese brazo, girado sobre el mango (el eje Y del arma)
func _rodado(b: Node3D, angulo: float) -> Transform3D:
	return (_agarres[b] as Transform3D) * Transform3D(Basis(Vector3.UP, angulo), Vector3.ZERO)


## Cómo va inclinada en reposo (en radianes)
func _inclinada() -> Vector3:
	if de_fuego():
		return Vector3(0.05, 0.05, -0.03)
	if Armas.TIRAR.has(en_mano):
		return Vector3(-0.1, 0.0, -0.15)
	return Vector3(-0.3, 0.1, 0.28) if dos_manos() and en_mano != "hozymartillo" else Vector3(-0.42, 0.12, -0.1)


func _reposo() -> Vector3:
	if de_fuego():
		return datos()["fp"]["pos"]
	match en_mano:
		"hozymartillo":
			return Vector3(0.18, -0.2, -0.42)
		"balalaika":
			return Vector3(0.13, -0.17, -0.5)
	return Vector3(0.17, -0.22, -0.42) if not dos_manos() else Vector3(0.13, -0.14, -0.46)


## La punta del cañón que se ve ahora mismo (null si no hay).
func boca() -> Variant:
	if mundo.primera_persona and manejo.vista == en_mano and manejo.boca():
		return manejo.boca().global_position
	if mundo.primera_persona and _fp.visible and _visto_fp == en_mano:
		var m: Dictionary = _fp_modelos.get(en_mano, {})
		if m.get("boca"):
			return (m["boca"] as Node3D).global_position
	return boca_tp()


## Por dónde saltan las vainas en las armas que no traen el nodo `expulsion` (espacio del arma)
const EXPULSION := {"pistola": Vector3(0.01, 0.055, -0.05), "asalto": Vector3(0.022, 0.092, -0.1), "doscanos": Vector3(0.0, 0.066, -0.13),
	"cerrojo": Vector3(0.02, 0.078, -0.06)}


## Por dónde sale la vaina ahora mismo (null si con esta arma no se sabe).
func expulsion() -> Variant:
	var clave := en_mano if en_mano != "" else "pistola"
	var fp: bool = mundo.primera_persona and manejo.vista == clave
	if not EXPULSION.has(clave) or not fp and muneco.toca() != clave:
		return null
	var p: PiezasVivas = manejo.modelos[clave] if fp else muneco._piezas(clave)
	var m: Variant = p.marca("expulsion")
	var sitio: Vector3 = m if m != null else EXPULSION[clave]
	return p.nodo.global_transform * sitio if fp else muneco.sitio_alto(sitio)


## La punta del cañón con el arma levantada en tercera persona (calculada, no leída del brazo).
func boca_tp() -> Vector3:
	var j: Node3D = mundo.jugador
	if muneco.toca() != "":
		return muneco.boca_alta()
	var m: Dictionary = _tp_modelos.get(en_mano, {})
	var punta := Vector3(0, 0.07, -0.3)
	if m.get("boca"):
		punta = _dentro(m["nodo"], m["boca"])
	if not dos_manos():
		return j.punta_del_arma() + Vector3(-sin(j.mirando), 0, -cos(j.mirando)) * 0.05
	return j.global_transform.origin + Basis(Vector3.UP, j.mirando) * (_palma_apuntando() + punta)


const LEVANTADA := 2.2        # segundos que sigue levantada después de tirar
const DESCANSA_SI := 0.12     # mirando casi al frente (radianes), el arma vuelve a descansar

var descanso := 1.0           # en el vehículo: 1 descansando .. 0 levantada y apuntando a donde miras
var arma_al_tope := false     # miras más allá de donde llega el brazo
var linea_coche := Vector3.FORWARD   # hacia dónde apunta el arma desde el asiento
var frente_coche := Transform3D()     # los ojos mirando al frente del asiento
var _t_levantada := 0.0
var _t_descanso := 0.0


## Va a tirar: que la levante ya.
func levantar_en_coche() -> void:
	_t_levantada = LEVANTADA


func izquierda_ocupada() -> bool:
	return _fp.visible and _izq.visible


func esconder_fp() -> void:
	_fp.visible = false


## En un vehículo, en primera persona: la izquierda va al volante y la derecha lleva el arma. Descansa hasta que miras
## a un lado, apuntas o tiras; entonces sigue la mirada.
## frente: los ojos mirando al frente del asiento; apunta: hacia donde va el arma, ya con el tope (globales).
## mirada: cuánto has girado la cabeza (x a los lados, y arriba). false = no lleva nada, la derecha queda libre.
func en_el_coche(frente: Transform3D, apunta: Transform3D, mirada: Vector2, velocidad: float, puede: bool, delta: float) -> bool:
	_fp.visible = false
	manejo.en_coche = false
	if not puede or en_mano == "" and not mundo.lleva_pistola:
		descanso = 1.0
		return false
	var arma: ArmaEnMano = mundo.disparos.arma
	var tira := en_mano == "" or de_fuego()
	frente_coche = frente
	linea_coche = -apunta.basis.z
	arma_al_tope = linea_coche.angle_to(-mundo.camara.global_basis.z) > 0.03
	_t_levantada = maxf(0.0, _t_levantada - delta)
	var alta: bool = tira and (_t_levantada > 0.0 or arma.recargando > 0.0 or manejo.pide_mira() or mirada.length() > DESCANSA_SI * (1.0 if descanso < 0.5 else 1.4))
	descanso = lerpf(descanso, 0.0 if alta else 1.0, 1.0 - exp(-(15.0 if alta else 4.0) * delta))
	_t_descanso += delta * (1.0 + minf(velocidad, 12.0) * 0.12)
	# respira, y el camino la mueve un poco
	var vaiven := Vector3(sin(_t_descanso * 1.1) * 0.003, sin(_t_descanso * 1.7) * 0.004, 0.0)
	vaiven.y += sin(_t_descanso * 13.0) * 0.0012 * clampf(velocidad / 8.0, 0.0, 1.0)
	frente.origin += frente.basis * vaiven
	mundo.jugador.tiempo_disparo = 0.0   # (sentado, el muñeco no lleva estas cuentas)
	mundo.jugador.golpe_arma = 0.0
	var clave := en_mano if en_mano != "" else "pistola"
	if manejo.activo() and ArmasAnimacion.tiene(clave):
		manejo.en_coche = true
		manejo.marco_frente = frente
		manejo.marco_apunta = apunta
		_fp.visible = true
		manejo.mover(0.0, arma.recargando <= 0.0, delta)
		return true
	if en_mano == "":
		return false
	if _visto_fp != en_mano:
		_poner_fp(en_mano)
	_sacar = 1.0
	if en_mano == "hozymartillo":
		_fp_de("martillo")["nodo"].visible = false   # el martillo iba en la mano que ahora maneja
	_izq.visible = false
	_fp.visible = true
	var quieta := Transform3D(Basis.from_euler(Vector3(0.8, 0.14, -0.24) if tira else Vector3(-0.2, 0.3, -0.35)), Vector3(0.3, -0.27, -0.42))
	var pone := frente * quieta
	if tira:   # (estas no tienen los muelles de manejo_arma.gd)
		Animar.mover(_fp_modelos[en_mano]["piezas"], arma)
		var golpe := clampf(1.0 - arma.desde_tiro / 0.18, 0.0, 1.0)
		var baja: float = arma.bajada_recarga()
		var alzada := Transform3D(Basis.from_euler(Vector3(0.05 + 0.075 * golpe + 0.22 * baja, 0.05, -0.03 - 0.35 * baja)),
				(datos()["fp"]["pos"] as Vector3) + Vector3(0.05, -0.01 - 0.035 * baja, 0.036 * golpe))
		pone = (apunta * alzada).interpolate_with(pone, descanso)
	_fp.global_transform = pone
	return true


## Lo llama el mundo al final de colocar los brazos de primera persona.
func mover_fp(golpe: float, retroceso: float, apunta: float, una_mano: bool) -> void:
	manejo.en_coche = false
	if manejo.mover(golpe, una_mano, mundo.get_process_delta_time()):
		return
	if en_mano != "" and _visto_fp != en_mano:   # (se apagó el interruptor con ella en la mano)
		_poner_fp(en_mano)
	if en_mano == "":
		return
	var delta := get_process_delta_time()
	_sacar = move_toward(_sacar, 1.0, delta * 3.6)
	mundo.pose_pistola.visible = false
	mundo.brazo_der_fp.visible = mundo.brazo_der_fp.visible and de_fuego()
	var tapa: bool = mundo._sacar_movil >= 0.5 and (dos_manos() or not mundo.lleva_linterna or mundo._leer_movil > 0.5)
	_fp.visible = not tapa and not (de_fuego() and golpe > 0.01)
	if not _fp.visible:
		return
	var fuera := ease(1.0 - _sacar, 1.8)
	var pos := _reposo()
	var giro := Vector3.ZERO
	if de_fuego():
		var arma := mundo.disparos.arma as ArmaEpoca
		var d := datos()
		var fuerte: float = clampf(float(d["sube"]) / 2.2, 0.45, 1.9)
		var corre: float = 1.0 if mundo.jugador.modo == "correr" and apunta < 0.3 else 0.0
		pos = pos.lerp(d["fp"]["apunta"], apunta) + Vector3(0, 0.006, 0.036) * retroceso * fuerte
		giro = Vector3(0.05 * (1.0 - apunta) + 0.075 * retroceso * fuerte, 0.05 * (1.0 - apunta), -0.03 * (1.0 - apunta))
		giro += Vector3(-0.25, 0.3, 0.0) * corre * (0.6 if dos_manos() else 0.3)
		if una_mano:
			pos += Vector3(0.05, -0.01, 0.0)
		var baja := arma.bajada_recarga()
		pos += Vector3(-0.03, -0.035, 0.02) * baja
		giro += Vector3(0.22, 0.1, -0.35 if dos_manos() else 0.4) * baja
		# el cerrojo a mano: el fusil se ladea un poco
		if arma.ciclo > 0.0 and d["casquillo_al"] == "cerrojo":
			var c := Animar.bulto(1.0 - arma.ciclo, 0.12, 0.9, 0.16)
			giro += Vector3(0.06, 0.0, 0.14) * c
			pos += Vector3(0.0, -0.02, 0.02) * c
		var m: Dictionary = _fp_modelos[en_mano]
		Animar.mover(m["piezas"], arma)
		_izq.visible = not una_mano
		_izq.transform = Transform3D(_izq_base.basis, _izq_base.origin + Animar.mano_izquierda(arma, _apoyo(en_mano, m)))
	else:
		if en_mano == "hozymartillo":
			_fp_de("martillo")["nodo"].visible = not una_mano   # (al conducir se guarda)
		var tira := Armas.TIRAR.has(en_mano)
		var k := clampf(1.0 - mundo.jugador.tiempo_golpe / mundo.jugador.dura_golpe, 0.0, 1.0) if mundo.jugador.tiempo_golpe > 0.0 else 0.0
		var carga := Animar.bulto(k, 0.0, 0.42, 0.2)
		var baja := Animar.bulto(k, 0.2, 1.0, 0.24)
		var alterna := 1.0 if en_mano != "hozymartillo" or _golpe_que % 2 == 0 else -1.0
		giro = _inclinada()
		if tira:
			giro = Vector3(-0.1, 0.0, -0.15) + Vector3(0.9, 0, 0) * carga + Vector3(-1.0, 0, 0) * baja
			pos += Vector3(0.0, 0.16, 0.08) * carga + Vector3(-0.08, 0.1, -0.3) * baja
			_fp.visible = k <= 0.6   # ya voló; la siguiente sale después
		elif _estilo != "" and k > 0.0:
			var reposo := Transform3D(Basis.from_euler(giro + Vector3(-0.9, 0, 0.25) * fuera), pos + Vector3(0.03, -0.34, 0.08) * fuera)
			_izq.visible = _ve_izq and not una_mano
			_fp.transform = GolpesEstilo.pose(_estilo, k, reposo, true, _rebota)
			_acomodar_brazos(smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.75, 1.0, k)))
			return
		else:
			giro += Vector3(0.75, -0.1, -0.25 * alterna) * carga + Vector3(-0.85, 0.35 * alterna, 0.55 * alterna) * baja
			pos += Vector3(0.05 * alterna, 0.15, 0.05) * carga + Vector3(-0.15 * alterna, 0.05, -0.2) * baja
		_izq.visible = _ve_izq and not una_mano
		if _brazos_girados:   # terminó el golpe: los brazos vuelven a su sitio
			_fp.transform = Transform3D(Basis.from_euler(_inclinada()), _reposo())
			_acomodar_brazos(0.0)
	giro += Vector3(-0.9, 0, 0.25) * fuera
	pos += Vector3(0.03, -0.34, 0.08) * fuera
	_fp.transform = Transform3D(Basis.from_euler(giro), pos)


# ------------------------------------------------------------------ el muñeco (tercera persona)

func _poner_tp(clave: String) -> void:
	_enganchar()
	for c in _tp_modelos:
		_tp_modelos[c]["nodo"].visible = false
	_tp = null
	_tp_izq = null
	if clave == "":
		return
	var es := "hoz" if clave == "hozymartillo" else clave
	_tp = _tp_de(es, false)
	if clave == "hozymartillo":
		_tp_izq = _tp_de("martillo", true)


func _enganchar() -> void:
	if is_instance_valid(_cuerpo) and _cuerpo == mundo.jugador.modelo:
		return
	_cuerpo = mundo.jugador.modelo
	_tp_modelos = {}


## El arma del muñeco cuelga de su mano: va con ella en todas las posturas.
func _tp_de(clave: String, izquierda: bool) -> Node3D:
	var id := clave + ("_izq" if izquierda else "")
	if not _tp_modelos.has(id):
		_tp_modelos[id] = _modelo(clave, CAPA_CUERPO, true)
		enganchar_en_mano(_cuerpo, mundo.jugador._rig, _tp_modelos[id]["nodo"], izquierda)
	var n: Node3D = _tp_modelos[id]["nodo"]
	n.visible = true
	return n


## Cuelga un arma de la mano de un muñeco (el propio o el de otro jugador).
static func enganchar_en_mano(cuerpo: Node3D, rig: Dictionary, arma: Node3D, izquierda := false) -> void:
	var hd := Personajes.con_manos(cuerpo)
	var brazo: Node3D = null
	if hd:
		brazo = hd.get("brazo_izq" if izquierda else "brazo_der")
	if brazo and brazo.agarre("pistola"):
		brazo.agarre("pistola").add_child(arma)
	else:
		(rig["mano_izq" if izquierda else "mano_der"] as Node3D).add_child(arma)


## Dónde queda la palma derecha (visto desde el muñeco, mirando a -Z) al apuntar un arma larga.
func _palma_apuntando() -> Vector3:
	return Vector3(0.2, 1.36, -0.34)


## Postura con las dos manos: se añade encima de la de andar. La de la pistola y la del teléfono no se tocan.
## La llama el muñeco en cada paso de física, después de las suyas.
func _postura(delta: float) -> void:
	var j: Node3D = mundo.jugador
	if muneco.posar(delta):
		return
	if en_mano in ["", "pistola"] and j.lleva_pistola:
		_recargar_pistola(j)
	if en_mano == "" or j.muerto or j.tiempo_rodando > 0.0 or j.vehiculo or not is_instance_valid(_tp):
		return
	var larga := dos_manos() and en_mano != "hozymartillo"
	var golpeando: bool = j.tiempo_golpe > 0.0 and not de_fuego()
	if not larga and not golpeando:
		return
	_apunta_tp = move_toward(_apunta_tp, 1.0 if j.tiempo_disparo > 0.0 else 0.0, delta * 9.0)
	var palma := Vector3(0.24, 1.0, -0.3)
	var giro := Vector3(-0.35, 0.55, 0.0)     # cruzada delante del pecho, hacia abajo
	if de_fuego():
		palma = palma.lerp(_palma_apuntando(), _apunta_tp)
		giro = giro.lerp(Vector3.ZERO, _apunta_tp)
		palma += Vector3(0, 0.02, 0.07) * j.golpe_arma * _apunta_tp
		giro.x += 0.12 * j.golpe_arma * _apunta_tp
		giro.x += 0.3 * mundo.disparos.arma.bajada_recarga()
	else:
		giro = GolpesEstilo.REPOSO_LARGA[1] if larga else Vector3(-0.2, 0, 0)
		palma = GolpesEstilo.REPOSO_LARGA[0] if larga else palma
	var k_golpe := 0.0
	if golpeando:
		k_golpe = clampf(1.0 - j.tiempo_golpe / j.dura_golpe, 0.0, 1.0)
	var base := Basis.from_euler(giro)
	if golpeando and _estilo != "":
		var p := GolpesEstilo.pose(_estilo, k_golpe, Transform3D(base, palma), false, _rebota)
		palma = p.origin
		base = p.basis
	elif golpeando:
		var s := smoothstep(0.15, 0.6, k_golpe)
		var fin := smoothstep(0.75, 1.0, k_golpe)
		var lado := 1.0 if _golpe_que % 2 == 0 else -1.0
		palma = palma.lerp(Vector3(0.3, 1.6, -0.12).lerp(Vector3(0.02, 1.1, -0.62), s), 1.0 - fin)
		giro = giro.lerp(Vector3(0.9, 0.0, -0.3 * lado).lerp(Vector3(-1.5, 0.2 * lado, 0.35 * lado), s), 1.0 - fin)
		base = Basis.from_euler(giro)
	var hombro: Quaternion = j.hombro_der.quaternion
	var codo: Quaternion = j.codo_der.quaternion
	_alcanzar(j.hombro_der, j.codo_der, j._rig["mano_der"], palma, j)
	if golpeando and not larga and _estilo != "":   # a una mano el brazo sale de donde estaba y vuelve ahí, sin saltos
		var w := smoothstep(0.0, 0.18, k_golpe) * (1.0 - smoothstep(0.75, 1.0, k_golpe))
		j.hombro_der.quaternion = hombro.slerp(j.hombro_der.quaternion, w)
		j.codo_der.quaternion = codo.slerp(j.codo_der.quaternion, w)
	_orientar(_tp, base, j)
	if larga:
		var m: Dictionary = _tp_modelos[en_mano]
		var apoyo := _apoyo(en_mano, m)
		if de_fuego():
			apoyo += Animar.mano_izquierda(mundo.disparos.arma as ArmaEpoca, apoyo)
		elif ManoEnMango.agarrar(j.modelo, j._rig, _tp, (j.modelo as Node3D).global_basis.orthonormalized() * base, apoyo, delta):
			return
		_alcanzar(j.hombro_izq, j.codo_izq, j._rig["mano_izq"], palma + base * apoyo, j)


## Recargar la pistola: se la lleva delante del pecho y la mano izquierda va al cinturón y vuelve con el cargador.
func _recargar_pistola(j: Node3D) -> void:
	if j.muerto or j.tiempo_rodando > 0.0 or j.vehiculo:
		return
	var arma: ArmaEnMano = mundo.disparos.arma
	var baja := arma.bajada_recarga()
	if baja <= 0.0:
		return
	var k := 1.0 - arma.recargando / arma.recarga_total
	var antes: Array[Basis] = []
	var huesos: Array[Node3D] = [j.hombro_der, j.codo_der]
	if j.celular_t <= 0.0:  # (si alumbra con el celular, la izquierda no se mueve de ahí)
		huesos.append_array([j.hombro_izq, j.codo_izq])
	for h in huesos:
		antes.append(h.basis.orthonormalized())
	_alcanzar(j.hombro_der, j.codo_der, j._rig["mano_der"], Vector3(0.12, 1.2, -0.36), j)
	if huesos.size() > 2:
		var cinturon := Animar.bulto(k, 0.14, 0.6, 0.16)
		_alcanzar(j.hombro_izq, j.codo_izq, j._rig["mano_izq"], Vector3(0.03, 1.12, -0.34).lerp(Vector3(-0.26, 0.92, -0.1), cinturon), j)
	for i in huesos.size():
		huesos[i].basis = antes[i].slerp(huesos[i].basis.orthonormalized(), baja)


## Gira el arma hacia donde dice la postura (la mano solo la sostiene).
func _orientar(arma: Node3D, base: Basis, j: Node3D) -> void:
	arma.set_meta("base", (j.modelo as Node3D).basis.orthonormalized() * base)


## Dos huesos: lleva la mano a un punto (espacio del muñeco) doblando el codo hacia abajo.
static func _alcanzar(hombro: Node3D, codo: Node3D, mano: Node3D, punto: Vector3, j: Node3D) -> void:
	var padre := hombro.get_parent() as Node3D
	var meta: Vector3 = padre.global_transform.affine_inverse() * ((j.modelo as Node3D).global_transform * punto) - hombro.position
	var largo := clampf(meta.length(), 0.12, codo.position.length() + mano.position.length() - 0.005)
	var a := codo.position.length()
	var b := mano.position.length()
	var dobla := PI - acos(clampf((a * a + b * b - largo * largo) / (2.0 * a * b), -1.0, 1.0))
	codo.rotation = Vector3(dobla, 0, 0)
	var va := (codo.position + Basis(Vector3.RIGHT, dobla) * mano.position).normalized()
	var quiere := meta.normalized()
	var previo := Basis.from_euler(Vector3(0.2, 0, 0))
	hombro.basis = Basis(Quaternion((previo * va).normalized(), quiere)) * previo


func _process(delta: float) -> void:
	if _estilo != "" and mundo.jugador.tiempo_golpe <= 0.0:
		_estilo = ""   # (talar o martillar usan el movimiento de siempre)
	if _pega_en > 0.0:
		_pega_en -= delta
		if _pega_en <= 0.0:
			_pegar()
	if _tira_en > 0.0:
		_tira_en -= delta
		if _tira_en <= 0.0:
			_tirar()
	if en_mano == "":
		muneco.mostrar()
		return
	if not is_instance_valid(_tp) or _cuerpo != mundo.jugador.modelo:
		_poner_tp(en_mano)   # el muñeco se rehízo
	var j: Node3D = mundo.jugador
	var mano_libre: bool = j.celular_t <= CelularEnMano.BOLSILLO or j.celular_lado == "Izq"
	var volando: bool = Armas.TIRAR.has(en_mano) and j.espera_golpe > 0.15 and _tira_en <= 0.0
	_tp.visible = mano_libre and not volando and j.vehiculo == null
	if is_instance_valid(_tp_izq):
		_tp_izq.visible = _tp.visible and j.celular_t <= CelularEnMano.BOLSILLO
	if _tp.has_meta("base") and _tp.is_visible_in_tree():
		if (dos_manos() and en_mano != "hozymartillo") or (j.tiempo_golpe > 0.0 and not de_fuego()):
			_tp.global_basis = (j.modelo.get_parent() as Node3D).global_basis.orthonormalized() * (_tp.get_meta("base") as Basis)
		else:
			_tp.basis = Basis()
			_tp.remove_meta("base")
	muneco.mostrar()
	if de_fuego() and not mundo.primera_persona and _tp.visible:
		Animar.mover(_tp_modelos[en_mano]["piezas"], mundo.disparos.arma as ArmaEpoca)

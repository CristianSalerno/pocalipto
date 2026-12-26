## Las armas de fuego en el mundo: apretar el gatillo, por dónde va la bala y a qué le pega,
## recargar, y la torreta del blindado. Las balas y la puntería están en arma_en_mano.gd, lo que se
## ve y se oye en efectos_disparo.gd, y los números de cada arma en datos/armas.gd.
## Lo crea y lo mueve mundo_3d.gd (`disparos`).
extends Node3D

const Mando = preload("res://scripts/mando.gd")
const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")

const AYUDA_GRADOS := 14.0   # vista de arriba: el tiro busca al infectado que tengas delante…
const AYUDA_METROS := 24.0   # …hasta esta distancia (más lejos sale recto)
const Caido := preload("res://scripts/3d/caido.gd")
const AYUDA_CAIDO := 7.0  # vista de arriba: sin nadie de pie delante, apunta al cuerpo que haya más cerca que esto
const Blancos := preload("res://scripts/3d/animales/blancos.gd")  # infectados y animales
const RADIO_CUERPO := 0.3
const ALTO_CUERPO := 1.75

var mundo: Node3D
var arma := ArmaEnMano.new("pistola")
var armas := {"pistola": arma}  # todas las que has tenido en la mano (cada una con sus balas)
var _juntar: Variant = null     # perdigones: daño de cada infectado, para herirlo una sola vez
var efectos: EfectosDisparo
var ultimo := {}             # qué hizo el último tiro (para probar): {"pega", "zona", "fin", "desvio"}


func _ready() -> void:
	efectos = EfectosDisparo.new()
	add_child(efectos)


## Partida nueva o guardada de antes de que hubiera balas: el arma llena y un cargador en la mochila.
func equipo_inicial() -> void:
	var suya: ArmaEnMano = armas["pistola"]
	suya.de_datos({})
	var nombre: String = suya.d["objeto_cargador"]
	var n: int = suya.d["repuestos_al_empezar"]
	if mundo.mochila.anadir(mundo.mochila.tipo_de(nombre), n) < n:
		mundo.mochila.contenido[nombre] = maxi(n, mundo.mochila.cantidad(nombre))  # mochila llena: entra igual
		mundo.mochila.cambiada.emit()


func guardar() -> Dictionary:
	var g := {}
	for clave in armas:
		g[clave] = armas[clave].a_datos()
	return g


func cargar(d: Dictionary) -> void:
	for clave in d:
		if Armas.ARMAS.has(clave):
			de_clave(clave).de_datos(d[clave])
	if not d.has("pistola"):
		equipo_inicial()


## Las balas de un arma (la crea la primera vez).
func de_clave(clave: String) -> ArmaEnMano:
	if not armas.has(clave):
		var nueva := ArmaEpoca.new(clave)
		nueva.de_datos({})
		armas[clave] = nueva
	return armas[clave]


## Cambia el arma que se dispara ("pistola" es la de siempre).
func poner_arma(clave: String) -> void:
	arma.cancelar_recarga()
	arma = de_clave(clave)
	arma.espera = 0.3


func enteros() -> int:
	return mundo.mochila.cantidad(arma.d["objeto_cargador"])


func texto() -> String:
	return arma.texto(enteros())


## ¿Va con una sola mano porque la otra lleva el celular alumbrando?
func con_una_mano() -> bool:
	return mundo.jugador.alumbra_celular and mundo.lleva_pistola


## ¿El arma deja libre la izquierda?
func libre_la_izquierda() -> bool:
	return arma.d["una_mano"]


func _process(delta: float) -> void:
	arma.avanzar(delta)
	if arma.recargando > 0.0:
		if not mundo.lleva_pistola or mundo.coche_actual or mundo.supervivencia.esta_muerto:
			arma.cancelar_recarga()
			return
		for paso in arma.avanzar_recarga(delta):
			if arma is ArmaEpoca:
				_paso_epoca(paso)
			elif paso == "lista":
				if arma.cambiar_cargador(enteros()):
					mundo.mochila.quitar(arma.d["objeto_cargador"], 1)
			else:
				_sonido(paso, -4.0)
	elif arma is ArmaEpoca:
		var toca: String = (arma as ArmaEpoca).toca_ciclo()
		if toca != "":
			_sonido(toca, -5.0)
			if toca == "sacar":
				_vaina()


## Recarga de las armas de época: bala a bala, por peine o por cargador.
func _paso_epoca(paso: String) -> void:
	var a := arma as ArmaEpoca
	var gasta := a.al_paso(paso, enteros())
	if gasta > 0:
		mundo.mochila.quitar(a.d["objeto_cargador"], gasta)
	if paso == "sacar":
		for i in a.gastadas:
			_vaina(0.5)
		a.gastadas = 0
	if paso != "lista" and (paso != "bala" or gasta > 0):
		_sonido(paso, -4.0)


## Una vaina vacía sale del arma (al abrirla o al mover el cerrojo).
func _vaina(fuerza := 1.0) -> void:
	var j: Node3D = mundo.jugador
	var hacia := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var donde: Vector3 = _boca() - hacia * (0.6 if arma.d.get("larga") else 0.15)
	efectos.casquillo(arma.d, donde, hacia, _suelo_bajo(donde), Vector3(j.velocity.x, 0, j.velocity.z) - Vector3.UP * (1.0 - fuerza) * 1.6)


func _sonido(cual: String, db: float) -> void:
	if arma.d["sonidos"].has(cual):
		efectos.sonar(arma.d["sonidos"][cual], _boca(), db, randf_range(0.97, 1.03))


func recargar() -> void:
	if arma.recargando > 0.0 or mundo.coche_actual:
		return
	var epoca := arma as ArmaEpoca
	if epoca and epoca.trabada:
		epoca.empezar_destrabe()
		return
	if arma.balas >= int(arma.d["cargador"]):
		return
	if epoca:
		if enteros() <= 0:
			mundo.mostrar_mensaje("No %s left" % String(arma.d["objeto_cargador"]).to_lower(), 1.4)
		else:
			epoca.empezar_con(enteros())
		return
	var mejor_a_medias: int = 0 if arma.a_medias.is_empty() else int(arma.a_medias.max())
	if enteros() <= 0 and mejor_a_medias <= arma.balas:
		mundo.mostrar_mensaje("No more magazines", 1.4)
		return
	arma.empezar_recarga()


## Aprieta el gatillo (una bala por vez). Devuelve si salió el tiro.
func gatillo() -> bool:
	var epoca := arma as ArmaEpoca
	if epoca and epoca.se_puede_cortar():  # con la escopeta a medio cargar: la cierras y sales tirando
		epoca.cancelar_recarga()
		_sonido("corredera", -4.0)
		arma.espera = 0.28
	if arma.espera > 0.0 or arma.recargando > 0.0:
		return false
	var j: Node3D = mundo.jugador
	if epoca and epoca.trabada:
		arma.espera = 0.35
		_sonido("atasco", -2.0)
		mundo.mostrar_mensaje("Jammed: reload to clear it", 1.4)
		return false
	if arma.balas <= 0:
		arma.espera = 0.25
		_sonido("vacio", -2.0)
		Mando.vibrar(0.1, 0.0, 0.05)
		if enteros() > 0 or not arma.a_medias.is_empty():
			mundo.mostrar_mensaje("Empty: reload", 1.2)
		else:
			mundo.mostrar_mensaje("Out of ammo", 1.2)
		return false
	var fp: bool = mundo.primera_persona
	var una_mano := con_una_mano()
	var desde: Vector3 = j.global_position + Vector3(0, 1.35, 0)
	var dir: Vector3
	if fp:
		desde = mundo.camara.global_position
		dir = -mundo.camara.global_basis.z
	else:
		dir = _apuntar_solo(desde)
		j.mirando = atan2(-dir.x, -dir.z)  # se encara a lo que le tira
	var plano := Vector2(j.velocity.x, j.velocity.z).length()
	var grados: float = arma.desvio(plano, j.modo == "correr", una_mano) * j.efecto("pulso") + maxf(j.efecto("pulso") - 1.0, 0.0)  # frío y vodka
	dir = ArmaEnMano.desviar(dir, grados)
	arma.gastar(una_mano)
	Mando.vibrar(0.2, 0.6, 0.12)
	mundo.camara_arriba.sacudir(float(arma.d["temblor"]))
	if fp:  # la mano no vuelve del todo al sitio: un tercio de la subida la corriges tú
		mundo.mirada_vertical = minf(mundo.mirada_vertical + deg_to_rad(float(arma.d["sube"])) * 0.3, 1.3)
	j.tiempo_disparo = 0.6
	j.golpe_arma = 1.0
	var boca := _boca()
	var fin := _bala(desde, dir, arma.d) if not arma.d.has("perdigones") else _perdigonada(desde, dir)
	ultimo["desvio"] = grados
	var hacia := (fin - boca).normalized() if boca.distance_to(fin) > 0.3 else dir
	efectos.tiro(arma.d, _boca_a_la_vista(), hacia, fin, 1.0, _boca_a_la_vista)
	var recamara := boca - hacia * (0.45 if arma.d.get("larga") else 0.13) + Vector3(0, 0.02, 0)
	if arma.d.get("casquillo_al", "tiro") == "tiro":
		efectos.casquillo(arma.d, recamara, hacia, _suelo_bajo(recamara), Vector3(j.velocity.x, 0, j.velocity.z))
	if Red.activa():
		Red.contar_disparo(arma.clave, boca, fin)
	mundo.energia_mundo.ruido(j.global_position, float(arma.d["ruido"]))
	return true


## Escopeta: varios perdigones en abanico. A cada infectado se le hiere una sola vez, con todo junto.
func _perdigonada(desde: Vector3, dir: Vector3) -> Vector3:
	_juntar = {}
	var fin := _bala(desde, dir, arma.d)
	var pega := ultimo.duplicate()
	for i in int(arma.d["perdigones"]) - 1:
		_bala(desde, ArmaEnMano.desviar(dir, float(arma.d["abanico"]) * 1.4), arma.d)
	var heridos: Dictionary = _juntar
	_juntar = null
	ultimo = pega
	ultimo["heridos"] = heridos.values()
	for e in heridos:
		if is_instance_valid(e):
			e.recibir_golpe(heridos[e], desde)
	return fin


## Online: el tiro de otro jugador. Solo se ve y se oye (el daño ya lo contó él).
func tiro_ajeno(clave: String, boca: Vector3, fin: Vector3) -> void:
	var datos := TORRETA if clave == "torreta" else Armas.de(clave)
	var dir := (fin - boca).normalized() if boca.distance_to(fin) > 0.1 else Vector3.FORWARD
	efectos.tiro(datos, boca, dir, fin)
	if boca.distance_to(fin) < float(datos["alcance"]) - 0.5:
		efectos.impacto(fin, -dir, false, false)


func _boca() -> Vector3:
	if mundo.arsenal and mundo.arsenal.en_mano != "":
		var punta = mundo.arsenal.boca()
		if punta != null:
			return punta
	if mundo.primera_persona and mundo.coche_actual == null and mundo.boca_fp:
		return mundo.boca_fp.global_position
	return mundo.jugador.boca_del_arma()


## Dónde se ve la punta del cañón (el fogonazo va pegado al arma, también con la patada).
func _boca_a_la_vista() -> Vector3:
	if mundo.primera_persona or (mundo.arsenal and mundo.arsenal.en_mano != ""):
		return _boca()
	return mundo.jugador.punta_del_arma()


## Vista de arriba: no se apunta con el ratón, así que Guido le apunta al pecho del infectado que
## tenga delante. Lo que pueda fallar lo pone la dispersión.
func _apuntar_solo(desde: Vector3) -> Vector3:
	var j: Node3D = mundo.jugador
	var delante := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var mejor := INF
	var sale := delante
	for e in Blancos.todos(get_tree()):
		var pecho: Vector3 = e.global_position + Vector3(0, 0.35 if e.get("estado") == "caido" else 1.25, 0)
		if Blancos.es_animal(e):
			if e.corral.has_area() and not e.infectado:
				continue  # la puntería no se va sola a la vaca de la granja
			pecho = Blancos.pecho(e)
		var hacia := pecho - desde
		var plano := Vector3(hacia.x, 0, hacia.z)
		var d := plano.length()
		if d > AYUDA_METROS or d < 0.1:
			continue
		var grados := rad_to_deg(delante.angle_to(plano / d))
		# Pegado a uno, el ángulo engaña: a menos de 2 m vale con que esté más o menos delante
		if grados > (AYUDA_GRADOS if d > 2.0 else 40.0):
			continue
		var nota := d + grados * 0.35
		if nota < mejor and _camino_libre(desde, pecho):
			mejor = nota
			sale = hacia.normalized()
	if mejor == INF:
		for c in get_tree().get_nodes_in_group(Caido.GRUPO):
			for s in c._tramos():
				var medio: Vector3 = (s[1] + s[2]) / 2.0
				var hacia := medio - desde
				var plano := Vector3(hacia.x, 0, hacia.z)
				var d := plano.length()
				if d < 0.1 or d > AYUDA_CAIDO or absf(hacia.y) > 2.5:
					continue
				var grados := rad_to_deg(delante.angle_to(plano / d))
				var nota := d + grados * 0.05 + (0.6 if s[0] == "" else 0.0)
				if grados < (22.0 if d > 2.0 else 45.0) and nota < mejor and _camino_libre(desde, medio):
					mejor = nota
					sale = hacia.normalized()
	return sale


## con_gente = la bala: a la gente se la mira aparte, como a los infectados. Para apuntar no: un aliado en medio tapa.
func _excluidos(con_gente := false) -> Array[RID]:
	var fuera: Array[RID] = [mundo.jugador.get_rid()]
	if mundo.coche_actual:
		fuera.append(mundo.coche_actual.get_rid())
	for e in Blancos.con_gente(get_tree()) if con_gente else Blancos.todos(get_tree()):
		fuera.append(e.get_rid())
	return fuera


func _camino_libre(a: Vector3, b: Vector3) -> bool:
	for s in get_tree().get_nodes_in_group("supervivientes"):  # no se le tira a uno a través de un aliado
		var p: Vector3 = s.global_position
		if p.distance_squared_to(a) < 900.0:
			var pares := Geometry3D.get_closest_points_between_segments(a, b, p + Vector3(0, 0.15, 0), p + Vector3(0, 1.6, 0))
			if pares[0].distance_to(pares[1]) < RADIO_CUERPO + 0.1:
				return false
	var rayo := PhysicsRayQueryParameters3D.create(a, b, 1, _excluidos())
	return get_world_3d().direct_space_state.intersect_ray(rayo).is_empty() and not mundo._loma_en_medio(a, b)


## La bala: pared, cristal (lo rompe y sigue), suelo, barril de nafta o infectado, lo primero que
## haya. Devuelve dónde acaba.
func _bala(desde: Vector3, dir: Vector3, datos: Dictionary) -> Vector3:
	var alcance: float = datos["alcance"]
	var fin := desde + dir * alcance
	var fuera := _excluidos(true)
	var pared := {}
	for i in 4:
		var rayo := PhysicsRayQueryParameters3D.create(desde, fin, 1 | 16, fuera)
		pared = get_world_3d().direct_space_state.intersect_ray(rayo)
		if pared.is_empty():
			break
		var ventana := _ventana_de(pared["collider"])
		if ventana == null:
			break
		fuera.append(pared["rid"])
		if not ventana.rota:
			ventana.romper()
	var normal := Vector3.UP
	var en_suelo := false
	if not pared.is_empty():
		fin = pared["position"]
		normal = pared["normal"]
	var suelo = _suelo_en_medio(desde, fin)
	if suelo != null:
		fin = suelo
		normal = MundoVivo.normal(fin)
		en_suelo = true
	var hasta := desde.distance_to(fin)
	# ¿Un infectado antes? Se mira el cuerpo entero como una cápsula, también si está trepado o caído
	var dado: Node3D = null
	var punto := Vector3.ZERO
	for e in Blancos.con_gente(get_tree()):
		var pie: Vector3 = e.global_position + Vector3(0, 0.15, 0)
		var cabeza: Vector3 = pie + e.global_basis.y.normalized() * (ALTO_CUERPO - 0.3)
		var radio := RADIO_CUERPO
		if e.get("estado") == "caido":
			cabeza = pie + Vector3(0, 0.3, 0)
			radio = 0.55
		if Blancos.es_animal(e):  # acostada a lo largo del lomo
			var c: Array = Blancos.capsula(e)
			pie = c[0]
			cabeza = c[1]
			radio = c[2]
		var pares := Geometry3D.get_closest_points_between_segments(desde, desde + dir * (hasta + 0.3), pie, cabeza)
		if pares[0].distance_to(pares[1]) > radio:
			continue
		var d := maxf(0.05, desde.distance_to(pares[0]) - radio * 0.8)
		if d < hasta:
			hasta = d
			dado = e
			punto = desde + dir * d
	# ¿O uno que ya está en el suelo?
	var cuerpo: Node3D = null
	var parte := ""
	for c in get_tree().get_nodes_in_group(Caido.GRUPO):
		var toca: Dictionary = c.toca(desde, dir, hasta)
		if not toca.is_empty() and toca["d"] < hasta:
			hasta = toca["d"]
			cuerpo = c
			parte = toca["hueso"]
			punto = toca["punto"]
			dado = null
	ultimo = {"pega": "nada", "zona": "", "fin": fin}
	# Barriles de nafta (la cuenta es en planta: solo si la bala no va hacia el cielo)
	if dir.y < 0.25:
		var plano := Vector3(dir.x, 0, dir.z).normalized()
		var j: Node3D = mundo.jugador
		var tope: float = hasta - 0.3 if dado or cuerpo else (Vector2(fin.x - j.global_position.x, fin.z - j.global_position.z).length() + 0.6)
		var barril: Vector3 = mundo.energia_mundo.disparo(j.global_position, plano, fin, tope)
		if barril != fin:
			ultimo["pega"] = "barril"
			return barril
	if cuerpo:
		cuerpo.golpe(parte, float(datos["dano"]["cuerpo"]), dir)
		ultimo["pega"] = "caido"
		ultimo["zona"] = parte
		ultimo["fin"] = punto
		return punto
	if dado:
		_herir(dado, punto, desde, datos)
		ultimo["fin"] = punto
		return punto
	if en_suelo or not pared.is_empty():
		ultimo["pega"] = "suelo" if en_suelo else "pared"
		var cosa: Object = null if en_suelo else pared["collider"]
		var quieto: bool = cosa == null or cosa is StaticBody3D
		var metal: bool = cosa != null and EfectosFisica.material_de(cosa) in ["auto", "bici", "objeto"]
		efectos.impacto(fin, normal, quieto, metal, cosa as CollisionObject3D, -1 if cosa == null else int(pared["shape"]))
		var con_bala := cosa as Node  # lo que se rompe a tiros (altavoces de propaganda)
		while con_bala and not con_bala.has_method("recibir_bala"):
			con_bala = con_bala.get_parent()
		if con_bala:
			con_bala.recibir_bala(fin)
		if cosa and cosa.has_method("al_tiro"):  # botellas, sillas... (módulo muebles)
			cosa.al_tiro(fin, dir)
	return fin


func _herir(e: Node3D, punto: Vector3, desde: Vector3, datos: Dictionary) -> void:
	var alto: float = (punto.y - e.global_position.y) / ALTO_CUERPO
	var zona := "cuerpo"
	if e.get("estado") != "caido":
		zona = "cabeza" if alto > 0.83 else ("piernas" if alto < 0.42 else "cuerpo")
	if Blancos.es_animal(e):
		zona = Blancos.zona(e, punto)
	var dano: float = datos["dano"][zona]
	var lejos := clampf(inverse_lerp(float(datos["cae_desde"]), float(datos["alcance"]), desde.distance_to(punto)), 0.0, 1.0)
	dano *= lerpf(1.0, float(datos["dano_lejos"]), lejos)
	ultimo["pega"] = "persona" if e.is_in_group("supervivientes") else "infectado"
	ultimo["zona"] = zona
	ultimo["dano"] = dano
	if mundo.efectos:
		mundo.efectos.polvo(punto, 0.3, Color(0.22, 0.015, 0.015))
	if _juntar != null:
		_juntar[e] = float(_juntar.get(e, 0.0)) + dano
		return
	e.recibir_golpe(dano, desde)


func _ventana_de(cosa: Object) -> Node:
	var n := cosa as Node
	for i in 4:
		if n == null:
			return null
		if n.has_method("romper") and "cuerpo_cristal" in n and cosa == n.cuerpo_cristal:
			return n
		n = n.get_parent()
	return null


## Dónde entra la bala en el suelo (el suelo no tiene choques: se mira su altura), o null.
func _suelo_en_medio(a: Vector3, b: Vector3) -> Variant:
	if mundo.construccion.bajo_tierra():
		return null
	var largo := a.distance_to(b)
	var pasos := maxi(1, int(largo / 0.8))
	var antes := a
	for i in range(1, pasos + 1):
		var p := a.lerp(b, float(i) / pasos)
		if p.y < MundoVivo.altura(p):
			for k in 6:  # afinar entre los dos últimos puntos
				var medio := (antes + p) * 0.5
				if medio.y < MundoVivo.altura(medio):
					p = medio
				else:
					antes = medio
			return p
		antes = p
	return null


func _suelo_bajo(p: Vector3) -> float:
	var rayo := PhysicsRayQueryParameters3D.create(p, p + Vector3(0, -3.0, 0), 1, _excluidos())
	var toca := get_world_3d().direct_space_state.intersect_ray(rayo)
	var y: float = toca["position"].y if not toca.is_empty() else p.y - 3.0
	return y if mundo.construccion.bajo_tierra() else maxf(y, MundoVivo.altura(p))


## La torreta del blindado: sus balas las lleva el vehículo (no usa cargadores) y pega mucho más.
const TORRETA := {"alcance": 45.0, "cae_desde": 45.0, "dano_lejos": 1.0, "luz": 9.0, "luz_radio": 15.0, "llama": 0.42,
	"casquillo": 0.034, "dano": {"cabeza": 999.0, "cuerpo": 999.0, "piernas": 999.0},
	"sonidos": {"tiro": ["pistola_tiro", 4], "casquillo": ["casquillo", 4]}}


func torreta() -> void:
	var c: Node3D = mundo.coche_actual
	var j: Node3D = mundo.jugador
	Mando.vibrar(0.2, 0.6, 0.12)
	mundo.camara_arriba.sacudir(0.22)
	var desde: Vector3 = c.to_global(c.ojos_de(mundo.mi_asiento))
	var dir := _apuntar_solo(desde)
	var delante := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var boca := desde + delante * 0.9 - Vector3(0, 0.25, 0)
	var fin := _bala(desde, ArmaEnMano.desviar(dir, 0.8), TORRETA)
	var hacia := (fin - boca).normalized() if boca.distance_to(fin) > 0.3 else dir
	efectos.tiro(TORRETA, boca, hacia, fin, 0.72)
	efectos.casquillo(TORRETA, boca - hacia * 0.5, hacia, _suelo_bajo(boca))
	Red.contar_disparo("torreta", boca, fin)
	mundo.energia_mundo.ruido(j.global_position, 45.0)

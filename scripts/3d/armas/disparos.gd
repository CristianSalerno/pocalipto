## Las armas de fuego en el mundo: apretar el gatillo, por dónde va la bala y a qué le pega,
## recargar, y la torreta del blindado. Las balas y la puntería están en arma_en_mano.gd, lo que se
## ve y se oye en efectos_disparo.gd, y los números de cada arma en datos/armas.gd.
## Lo crea y lo mueve mundo_3d.gd (`disparos`).
extends Node3D

signal disparado  # salió un tiro propio
signal acertado(zona: String, murio: bool)  # un tiro propio le dio a alguien

const Habilidades = preload("res://datos/habilidades.gd")
const Mando = preload("res://scripts/mando.gd")
const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")

const AYUDA_GRADOS := 14.0   # vista de arriba: el tiro busca al infectado que tengas delante…
const AYUDA_METROS := 24.0   # …hasta esta distancia (más lejos sale recto)
const Caido := preload("res://scripts/3d/caido.gd")
const AYUDA_CAIDO := 7.0  # vista de arriba: sin nadie de pie delante, apunta al cuerpo que haya más cerca que esto
const Blancos := preload("res://scripts/3d/animales/blancos.gd")  # infectados y animales
const Heridas := preload("res://scripts/3d/armas/heridas.gd")
const RuidoTiro := preload("res://scripts/3d/armas/ruido_tiro.gd")
const MarcaMira := preload("res://scripts/hud/marca_mira.gd")
const CruzMira := preload("res://scripts/hud/cruz_mira.gd")
const INFINITAS := 9999
const MEMORIA := 0.12        # un clic hecho hasta esto antes de poder tirar no se pierde
const PATEA_ARRIBA := 0.7    # vista de arriba: cuánto del dibujo de la ráfaga se va a la dirección del tiro
## De la punta del cañón a la recámara (m), para las vainas de los otros jugadores
const RECAMARA := {"pistola": 0.08, "asalto": 0.46, "doscanos": 0.47, "cerrojo": 0.68}
const LAS_CUATRO := ["pistola", "asalto", "doscanos", "cerrojo"]  # las que se llevan desde el principio
const RADIO_CUERPO := 0.3
const ALTO_CUERPO := 1.75

var mundo: Node3D
var arma := ArmaEnMano.new("pistola")
var armas := {"pistola": arma}  # todas las que has tenido en la mano (cada una con sus balas)
var _juntar: Variant = null     # perdigones: lo de cada infectado, para herirlo una sola vez
var _fuera: Array[RID] = []     # lo que la bala no choca, guardado mientras salen los perdigones
var _para_red: Array = []       # invitado: a quién le dio este tiro (lo decide el anfitrión)
var _cupo := {}                 # anfitrión: tiros que le quedan a cada invitado (nadie dispara más rápido que su arma)
var _dadas := false             # ¿ya se le dieron las cuatro armas? (una sola vez: si las tira, tiradas están)
var _pendientes: Array = []     # vainas que saltan un poco después (cerrojo y escopeta de otro jugador)
var efectos: EfectosTiro
var ruido_tiro: RuidoTiro
var marca: MarcaMira
var ultimo := {}             # qué hizo el último tiro (para probar): {"pega", "zona", "fin", "desvio", "fines", "tapado"}
var cruz: CruzMira
var grados := 1.6            # la dispersión de ahora mismo: con esto se tira y con esto se abre la cruz
var mira := {}               # a dónde va el tiro: {"desde", "dir", "punto", "tapado", "lejos"}
var _apretado := 0.0         # clic guardado
var _fines: PackedVector3Array = []  # dónde acabó cada bala o perdigón del último tiro


func _ready() -> void:
	efectos = EfectosTiro.new()
	efectos.mundo = mundo
	add_child(efectos)
	ruido_tiro = RuidoTiro.new()
	ruido_tiro.mundo = mundo
	cruz = CruzMira.new()
	cruz.mundo = mundo
	add_child(cruz)
	marca = MarcaMira.new()
	marca.mundo = mundo
	add_child(marca)


## Balas infinitas: el cargador se gasta y se recarga, pero siempre hay repuesto (F2, "balas_infinitas").
static func infinitas() -> bool:
	return Fisica.on("balas_infinitas")


## Partida nueva o guardada de antes de que hubiera balas: el arma llena y un cargador en la mochila.
func equipo_inicial() -> void:
	var suya: ArmaEnMano = armas["pistola"]
	suya.de_datos({})
	var nombre: String = suya.d["objeto_cargador"]
	var n: int = suya.d["repuestos_al_empezar"]
	if mundo.mochila.anadir(mundo.mochila.tipo_de(nombre), n) < n:
		mundo.mochila.contenido[nombre] = maxi(n, mundo.mochila.cantidad(nombre))  # mochila llena: entra igual
		mundo.mochila.cambiada.emit()


## Las cuatro armas a la mochila, llenas y una sola vez (la pistola va siempre encima: no es un objeto).
## Las pide scripts/modulos/equipo.gd al llevar una mochila puesta por primera vez: sin mochila, solo la pistola.
## Entran aunque la mochila esté llena; después las puede tirar.
func dar_armas() -> void:
	if _dadas:
		return
	_dadas = true
	for clave in LAS_CUATRO:
		if mundo.OBJETOS.has(clave):
			var nombre: String = mundo.OBJETOS[clave]["nombre"]
			if mundo.mochila.cantidad(nombre) < 1:
				mundo.mochila.contenido[nombre] = 1
		var suya := de_clave(clave)
		suya.balas = int(suya.d["cargador"])
	mundo.mochila.cambiada.emit()


func guardar() -> Dictionary:
	var g := {"_dadas": _dadas}
	for clave in armas:
		g[clave] = armas[clave].a_datos()
	return g


func cargar(d: Dictionary) -> void:
	for clave in d:
		if Armas.ARMAS.has(clave):
			de_clave(clave).de_datos(d[clave])
	_dadas = bool(d.get("_dadas", false))
	if not d.has("pistola"):
		equipo_inicial()


## Las balas de un arma (la crea la primera vez).
func de_clave(clave: String) -> ArmaEnMano:
	if not armas.has(clave):
		var nueva := ArmaEpoca.new(clave)
		nueva.de_datos({})
		if infinitas():
			nueva.balas = int(nueva.d["cargador"])
		armas[clave] = nueva
	return armas[clave]


## Cambia el arma que se dispara ("pistola" es la de siempre).
func poner_arma(clave: String) -> void:
	arma.cancelar_recarga()
	arma = de_clave(clave)
	arma.espera = 0.3


func enteros() -> int:
	return INFINITAS if infinitas() else mundo.mochila.cantidad(arma.d["objeto_cargador"])


func texto() -> String:
	if infinitas():
		return "%d / ∞" % arma.balas
	return arma.texto(enteros())


## ¿Va con una sola mano porque la otra lleva el celular alumbrando?
func con_una_mano() -> bool:
	return mundo.lleva_pistola and (mundo.jugador.alumbra_celular or mundo.coche_actual != null or mundo.izquierda_con_vicio())


## Recargar con una sola mano: la otra tiene el celular o la botella (el cigarrillo se va a los labios).
func _recarga_con_una() -> bool:
	return mundo.jugador.alumbra_celular or (mundo.izquierda_con_vicio() and not mundo.suelta_el_cigarro())


## ¿El arma deja libre la izquierda?
func libre_la_izquierda() -> bool:
	return arma.d["una_mano"]


func _process(delta: float) -> void:
	arma.avanzar(delta)
	ruido_tiro.avanzar(delta)
	_mirar(delta)
	_avanzar_arma(delta)
	if _apretado > 0.0:
		_apretado -= delta
		if arma.espera <= 0.0 and arma.recargando <= 0.0:
			_apretado = 0.0
			if mundo.lleva_pistola and not mundo.coche_sin_armas() and not mundo.supervivencia.esta_muerto:
				mundo.disparar()


func _avanzar_arma(delta: float) -> void:
	for p in _pendientes.duplicate():
		p[0] -= delta
		if p[0] <= 0.0:
			_pendientes.erase(p)
			efectos.casquillo(p[1], p[2], p[3], _suelo_bajo(p[2]), Vector3.ZERO)
	if arma.recargando > 0.0:
		if not mundo.lleva_pistola or mundo.coche_sin_armas() or mundo.supervivencia.esta_muerto:
			arma.cancelar_recarga()
			return
		for paso in arma.avanzar_recarga(delta):
			if arma is ArmaEpoca:
				_paso_epoca(paso)
			elif paso == "lista":
				if infinitas():
					arma.balas = int(arma.d["cargador"])
				elif arma.cambiar_cargador(enteros()):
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
	if gasta > 0 and not infinitas():
		mundo.mochila.quitar(a.d["objeto_cargador"], gasta)
	if paso == "sacar":  # al abrir la escopeta saltan los cartuchos gastados
		for i in a.gastadas:
			_vaina(0.5)
		a.gastadas = 0
	if paso != "lista" and (paso != "bala" or gasta > 0):
		_sonido(paso, -4.0)


## Una vaina vacía sale del arma (al abrirla o al mover el cerrojo).
func _vaina(fuerza := 1.0) -> void:
	var j: Node3D = mundo.jugador
	var hacia := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var donde := _expulsion(hacia)
	efectos.casquillo(arma.d, donde, hacia, _suelo_bajo(donde), Vector3(j.velocity.x, 0, j.velocity.z) - Vector3.UP * (1.0 - fuerza) * 1.6)


## Por dónde sale la vaina: el punto `expulsion` del modelo, o a ojo desde la boca si no lo trae.
func _expulsion(hacia: Vector3) -> Vector3:
	var a: Node = mundo.arsenal
	if a:
		var p = a.expulsion()
		if p != null:
			return p
	return _boca() - hacia * (0.5 if arma.d.get("larga") else 0.13) + Vector3(0, 0.02, 0)


func _sonido(cual: String, db: float) -> void:
	efectos.sonar_evento(arma.d, cual, _boca(), db)


func recargar() -> void:
	if arma.recargando > 0.0 or mundo.coche_sin_armas():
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
			epoca.empezar_con(enteros(), _recarga_con_una())
		return
	var mejor_a_medias: int = 0 if arma.a_medias.is_empty() else int(arma.a_medias.max())
	if enteros() <= 0 and mejor_a_medias <= arma.balas:
		mundo.mostrar_mensaje("No more magazines", 1.4)
		return
	arma.empezar_recarga(_recarga_con_una())


## Aprieta el gatillo (una bala por vez). Devuelve si salió el tiro.
func gatillo() -> bool:
	var epoca := arma as ArmaEpoca
	if epoca and epoca.se_puede_cortar():  # con la escopeta a medio cargar: la cierras y sales tirando
		epoca.cancelar_recarga()
		_sonido("corredera", -4.0)
		arma.espera = 0.28
	if arma.espera > 0.0 or arma.recargando > 0.0:
		if not arma.d.get("auto", false) and maxf(arma.espera, arma.recargando) <= MEMORIA:
			_apretado = MEMORIA
		return false
	_apretado = 0.0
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
		if infinitas():
			recargar()  # siempre hay repuesto: apretar con el arma vacía ya recarga
		elif enteros() > 0 or not arma.a_medias.is_empty():
			mundo.mostrar_mensaje("Empty: reload", 1.2)
		else:
			mundo.mostrar_mensaje("Out of ammo", 1.2)
		return false
	var empapado: Node = mundo.modulo("empapado")
	if empapado and empapado.falla_tiro():  # pólvora húmeda: clic, y la bala sigue ahí
		arma.espera = 0.35
		_sonido("vacio", -2.0)
		mundo.mostrar_mensaje("Damp powder. The round is reconsidering.", 1.4)
		return false
	var fp: bool = mundo.primera_persona
	var una_mano := con_una_mano()
	var linea := _linea()
	var desde: Vector3 = linea[0]
	var dir: Vector3 = linea[1]
	if not fp:
		j.mirando = atan2(-dir.x, -dir.z)  # se encara a lo que le tira
	grados = maxf(grados, _grados_ahora())
	var derecho := dir
	dir = ArmaEnMano.desviar(dir, grados)
	arma.gastar(una_mano)
	if infinitas() and epoca:  # sin atascos mientras sobren las balas
		epoca.trabada = false
		epoca.suciedad = 0.0
	Mando.vibrar(0.2, 0.6, 0.12)
	mundo.camara_arriba.sacudir(float(arma.d["temblor"]))
	if fp:  # la mano no vuelve del todo al sitio: un tercio de la subida la corriges tú
		var sube := deg_to_rad(float(arma.d["sube"])) * 0.3
		if mundo.coche_actual:
			mundo.mirada_coche_v = minf(mundo.mirada_coche_v + sube, 0.8)
		else:
			mundo.mirada_vertical = minf(mundo.mirada_vertical + sube, 1.3)
	j.tiempo_disparo = 0.6
	j.golpe_arma = 1.0
	var boca := _boca()
	_para_red.clear()
	_fines.clear()
	var fin: Vector3
	var cohete: bool = arma.d.has("cohete")  # el lanzamisiles no dispara balas: suelta algo que vuela y revienta
	if cohete:
		fin = _hasta_donde(desde, dir, float(arma.d["alcance"]), true)
		_fines.append(fin)
		ultimo = {"pega": "nada", "zona": "", "fin": fin, "tapado": false}
		mundo.arsenal.explosivos.lanzar(boca, (fin - boca).normalized() if boca.distance_to(fin) > 1.0 else dir)
	else:
		fin = _tirar(desde, dir, boca) if not arma.d.has("perdigones") else _perdigonada(desde, dir, boca)
	ultimo["desvio"] = grados
	ultimo["desde"] = desde
	ultimo["derecho"] = derecho
	ultimo["fines"] = _fines.duplicate()
	var hacia := (fin - boca).normalized() if boca.distance_to(fin) > 0.3 else dir
	efectos.clave = arma.clave
	efectos.propio = true
	efectos.tiro(arma.d, _boca_a_la_vista(), hacia, fin, 1.0, _boca_a_la_vista)
	var recamara := _expulsion(hacia)
	if arma.d.get("casquillo_al", "tiro") == "tiro":
		efectos.casquillo(arma.d, recamara, hacia, _suelo_bajo(recamara), Vector3(j.velocity.x, 0, j.velocity.z))
	if Red.activa():
		Red.contar_disparo(arma.clave, boca, _fines)
		if not _para_red.is_empty():
			Red.tiro_a_zombis(arma.clave, desde, _para_red)
	ruido_tiro.sonar(j.global_position, float(arma.d["ruido"]), 0)
	disparado.emit()
	Registro.anotar("tiro", {"arma": arma.clave, "balas": arma.balas, "primera_persona": fp})
	return true


## De dónde sale la bala y hacia dónde, sin el azar: el centro de la pantalla en primera persona; en la vista de
## arriba, al infectado de delante, con la subida de la ráfaga encima (en primera ya la lleva la cámara).
func _linea() -> Array:
	if mundo.primera_persona:
		if mundo.coche_actual:   # donde apunta el arma: lo mismo que miras, hasta el tope del brazo
			return [mundo.camara.global_position, mundo.arsenal.linea_coche]
		return [mundo.camara.global_position, -mundo.camara.global_basis.z]
	var desde: Vector3 = mundo.jugador.global_position + Vector3(0, 1.35, 0)
	var dir := _apuntar_solo(desde)
	if arma.viva():
		var lado := dir.cross(Vector3.UP).normalized()
		dir = dir.rotated(lado, arma.patada.x * PATEA_ARRIBA).rotated(Vector3.UP, arma.patada.y * PATEA_ARRIBA)
	return [desde, dir]


func _grados_ahora() -> float:
	var j: Node3D = mundo.jugador
	var pulso: float = j.efecto("pulso")  # frío y vodka
	if mundo.coche_actual:   # en marcha se apunta peor, como andando
		return arma.desvio(absf(mundo.coche_actual.velocidad) * 0.25, false, true) * pulso + maxf(pulso - 1.0, 0.0)
	var aire: bool = j.tiempo_saltando > 0.0 or j.modelo.position.y > 0.15 and j.vehiculo == null
	return arma.desvio(Vector2(j.velocity.x, j.velocity.z).length(), j.modo == "correr", con_una_mano(), j.modo == "agachado", aire) \
			* pulso * Habilidades.factor("dispersion") + maxf(pulso - 1.0, 0.0)


## Lo que se abren los perdigones (grados a cada lado), además de la dispersión.
func abanico() -> float:
	return float(arma.d.get("abanico", 0.0)) * 1.4


## Todo lo que se puede apartar un tiro del centro: el hueco de la cruz.
func apertura() -> float:
	return grados + abanico()


## A dónde iría el tiro ahora mismo (para la cruz).
func _mirar(delta: float) -> void:
	var ahora := _grados_ahora()
	grados = ahora if ahora > grados else lerpf(grados, ahora, 1.0 - exp(-24.0 * delta))
	if not cruz.toca():
		mira = {}
		return
	var linea := _linea()
	var fp: bool = mundo.primera_persona
	var alcance: float = arma.d["alcance"]
	var punto := _hasta_donde(linea[0], linea[1], alcance if fp else minf(alcance, 30.0), not fp)
	var tapado: Variant = null
	if arma.recargando <= 0.0:
		tapado = _tapado(linea[0], _boca_hacia(linea[1]), punto)
	var sitio: Vector3 = tapado if tapado != null else punto
	mira = {"desde": linea[0], "dir": linea[1], "punto": sitio, "tapado": tapado != null, "lejos": (linea[0] as Vector3).distance_to(sitio)}


## La punta del cañón como va a estar al tirar hacia `dir` (en la vista de arriba el muñeco gira para encararse).
func _boca_hacia(dir: Vector3) -> Vector3:
	var b := _boca()
	if mundo.primera_persona:
		return b
	var j: Node3D = mundo.jugador
	return j.global_position + (b - j.global_position).rotated(Vector3.UP, atan2(-dir.x, -dir.z) - j.mirando)


## Lo primero que encuentra la línea (los cristales no paran la bala). No toca nada: solo mira.
func _hasta_donde(desde: Vector3, dir: Vector3, alcance: float, con_todo: bool) -> Vector3:
	var fin := desde + dir * alcance
	var pared := _pared(desde, fin)
	if not pared.is_empty():
		fin = pared["position"]
	if not con_todo:
		return fin
	var suelo = _suelo_en_medio(desde, fin)
	if suelo != null:
		fin = suelo
	var dados := _a_quienes(desde, dir, desde.distance_to(fin))
	return fin if dados.is_empty() else dados[0]["punto"]


func _pared(a: Vector3, b: Vector3) -> Dictionary:
	var fuera := _excluidos(true) if _fuera.is_empty() else _fuera.duplicate()
	for i in 4:
		var toca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1 | 16, fuera))
		if toca.is_empty() or _ventana_de(toca["collider"]) == null:
			return toca
		fuera.append(toca["rid"])
	return {}


## El ojo ve el punto, pero ¿el cañón también? Si hay una pared en medio devuelve dónde (null = libre).
func _tapado(ojo: Vector3, boca: Vector3, punto: Vector3) -> Variant:
	for tramo in [[ojo, boca], [boca, punto]]:  # el primero: el cañón asomado del otro lado de la pared
		var toca := _pared(tramo[0], tramo[1])
		if not toca.is_empty() and (toca["position"] as Vector3).distance_to(punto) > 0.25:
			return toca["position"]
	return null


## Una bala desde el ojo; si el cañón tiene una pared delante, pega en esa pared.
func _tirar(desde: Vector3, dir: Vector3, boca: Vector3) -> Vector3:
	var tapado: Variant = _tapado(desde, boca, _hasta_donde(desde, dir, arma.d["alcance"], true))
	if tapado != null:
		var sale := boca if _pared(desde, boca).is_empty() else desde
		dir = ((tapado as Vector3) - sale).normalized()
		desde = sale
	var fin := _bala(desde, dir, arma.d)
	ultimo["tapado"] = tapado != null
	_fines.append(fin)
	return fin


## Escopeta: varios perdigones en abanico. A cada infectado se le hiere una sola vez, con todo junto.
func _perdigonada(desde: Vector3, dir: Vector3, boca: Vector3) -> Vector3:
	_juntar = {}
	_fuera = _excluidos(true)
	var fin := _tirar(desde, dir, boca)
	var pega := ultimo.duplicate()
	for i in int(arma.d["perdigones"]) - 1:
		_tirar(desde, ArmaEnMano.desviar(dir, abanico()), boca)
	var heridos: Dictionary = _juntar
	_juntar = null
	_fuera = []
	if pega["pega"] != "infectado" and not heridos.is_empty():  # el del medio falló, pero otros no
		pega["pega"] = "infectado"
		pega["zona"] = heridos.values()[0]["zona"]
	ultimo = pega
	ultimo["heridos"] = heridos.values().map(func(h): return h["dano"])
	for e in heridos:
		if is_instance_valid(e):
			_aplicar(e, heridos[e], desde, dir, arma.d)
	return fin


## El daño de una bala (o de un perdigón) según la zona y la distancia. También lo usa el anfitrión con los
## tiros de los invitados: ellos dicen a quién y dónde, el número sale siempre de aquí.
static func dano_de(datos: Dictionary, zona: String, metros: float) -> float:
	return float(datos["dano"][zona]) * lerpf(1.0, float(datos["dano_lejos"]), _lejos(datos, metros))


static func _lejos(datos: Dictionary, metros: float) -> float:
	return clampf(inverse_lerp(float(datos["cae_desde"]), float(datos["alcance"]) + 0.001, metros), 0.0, 1.0)


## Lo que recibe el infectado (heridas.gd, recibir). `n` = perdigones que entraron.
static func _golpe_de(datos: Dictionary, h: Dictionary, desde: Vector3, dir: Vector3) -> Dictionary:
	var parte := float(h["n"]) / float(datos.get("perdigones", 1))
	var cae := lerpf(1.0, 0.35, _lejos(datos, desde.distance_to(h["punto"])))
	return {"dano": h["dano"], "zona": h["zona"], "dir": dir, "desde": desde,
		"empuje": float(datos.get("empuje", 2.0)) * parte * cae, "tira": float(datos.get("tira", 0.0)) * parte * cae}


## Hiere a uno de verdad: aquí si es de este ordenador, y si lo lleva el anfitrión se lo pide.
func _aplicar(e: Node3D, h: Dictionary, desde: Vector3, dir: Vector3, datos: Dictionary) -> void:
	Registro.anotar("tiro_acierta", {"a": "persona" if e.is_in_group("supervivientes") else "infectado", "zona": h["zona"], "dano": roundi(h["dano"])})
	var animal := Blancos.es_animal(e)
	if animal or not Fisica.on("heridas_bala") or not e.has_method("recibir_tiro"):
		e.recibir_golpe(h["dano"], desde)
	elif e.remoto:
		_para_red.append([e.red_id, h["zona"], h["punto"], h["n"]])
		e.ver_tiro(h["zona"], dir, float(_golpe_de(datos, h, desde, dir)["empuje"]), false)
	else:
		e.recibir_tiro(_golpe_de(datos, h, desde, dir))
	var murio: bool = is_instance_valid(e) and _murio(e)
	ultimo["muere"] = murio
	acertado.emit(h["zona"], murio)
	marca.dar(h["zona"], murio, h["punto"])
	efectos._sonido_vivo("arma_acierto", [h["zona"]])
	if murio and h["zona"] == "cabeza":
		efectos.remate(h["punto"], dir)


static func _murio(e: Node) -> bool:
	return e.get("muriendo") == true or e.get("muerto") == true or (e.has_method("esta_rematado") and e.esta_rematado())


## (anfitrión) El tiro de un invitado a uno o varios infectados: se comprueba lo que dice y se hiere con los
## números de aquí. Devuelve [[zona, murió, punto], …] para la marca de su mira.
func tiro_de_invitado(id: int, clave: String, desde: Vector3, golpes: Array) -> Array:
	var vuelve: Array = []
	if not desde.is_finite() or not (Armas.ARMAS.has(clave) or clave == "torreta"):
		return vuelve
	var suyo = Red.remotos.get(id)
	if suyo == null or not is_instance_valid(suyo) or suyo.global_position.distance_to(desde) > 7.0:
		return vuelve
	var datos := TORRETA if clave == "torreta" else Armas.de(clave)
	var ahora := Time.get_ticks_msec() / 1000.0
	var c: Array = _cupo.get(id, [4.0, ahora])
	c[0] = minf(4.0, float(c[0]) + (ahora - float(c[1])) / maxf(0.05, float(datos.get("espera", 0.1)) * 0.85))
	c[1] = ahora
	_cupo[id] = c
	if c[0] < 1.0:
		return vuelve
	c[0] -= 1.0
	var perdigones := int(datos.get("perdigones", 1))
	var tope := perdigones if perdigones > 1 else (2 if datos.has("atraviesa") else 1)
	var quedan := perdigones
	var vistos := {}
	for i in mini(golpes.size(), tope):
		var g = golpes[i]
		if not (g is Array) or g.size() != 4 or not (g[0] is int) or not (g[1] is String) or not (g[2] is Vector3) or not (g[3] is int):
			continue
		var e = Red.zombis.get(g[0])
		var punto: Vector3 = g[2]
		if vistos.has(g[0]) or e == null or not is_instance_valid(e) or e.muriendo or not punto.is_finite() or not datos["dano"].has(g[1]):
			continue
		vistos[g[0]] = true
		if desde.distance_to(punto) > float(datos["alcance"]) + 3.0 or e.global_position.distance_to(punto) > 3.5:
			continue
		var zona: String = g[1]
		if zona == "cabeza" and Heridas.centro_cabeza(e).distance_to(punto) > 1.2:
			zona = "cuerpo"  # no estaba ahí ni con el retraso de la red
		var n := clampi(g[3], 1, maxi(1, quedan))
		quedan -= n
		var dano := dano_de(datos, zona, desde.distance_to(punto)) * n
		if i > 0 and perdigones == 1:
			dano *= float(datos.get("atraviesa", 0.0))
		var dir := (punto - desde).normalized()
		e.recibir_tiro(_golpe_de(datos, {"dano": dano, "zona": zona, "n": n, "punto": punto}, desde, dir))
		vuelve.append([zona, _murio(e), punto])
	return vuelve


## (invitado) El anfitrión contesta qué pasó de verdad con el tiro.
func respuesta_del_tiro(golpes: Array) -> void:
	for g in golpes:
		if g[1]:
			marca.dar(g[0], true, g[2])
			if g[0] == "cabeza":
				efectos.remate(g[2], (g[2] - mundo.jugador.global_position).normalized())


## Online: el tiro de otro jugador. Solo se ve y se oye (el daño ya lo contó él).
func tiro_ajeno(clave: String, boca: Vector3, fines: PackedVector3Array) -> void:
	var fin := fines[0]
	var datos := TORRETA if clave == "torreta" else Armas.de(clave)
	var dir := (fin - boca).normalized() if boca.distance_to(fin) > 0.1 else Vector3.FORWARD
	efectos.clave = clave
	efectos.propio = false
	efectos.tiro(datos, boca, dir, fin)
	if datos.has("cohete"):
		mundo.arsenal.explosivos.lanzar(boca, dir, Red.extra.quien_tiro(boca))
		return
	efectos._sonido_vivo("arma_bala_pasa", [clave, boca, fin])
	var recamara := boca - dir * float(RECAMARA.get(clave, 0.5 if datos.get("larga") else 0.13)) + dir.cross(Vector3.UP).normalized() * 0.02
	if datos.get("casquillo_al", "tiro") == "tiro":
		efectos.casquillo(datos, recamara, dir, _suelo_bajo(recamara), Vector3.ZERO)
	else:  # mueve el cerrojo o abre la escopeta un poco después
		_pendientes.append([0.5, datos, recamara, dir])
	for f in fines:
		_pega_ajeno(datos, boca, f)


## Un punto final que mandó el que tiró: el mismo agujero en el mismo sitio.
func _pega_ajeno(datos: Dictionary, boca: Vector3, fin: Vector3) -> void:
	var dir := (fin - boca).normalized() if boca.distance_to(fin) > 0.1 else Vector3.FORWARD
	if boca.distance_to(fin) > float(datos["alcance"]) - 0.5:
		return
	for e in Blancos.todos(get_tree()):  # le dio a alguien: carne, no pared
		if e.global_position.distance_squared_to(fin) < 4.5 and (Blancos.es_animal(e) or not Heridas.donde_pega(e, fin - dir * 1.2, dir, 1.6).is_empty()):
			efectos.carne(fin, dir, "cuerpo")
			return
	var rayo := PhysicsRayQueryParameters3D.create(fin - dir * 0.4, fin + dir * 0.4, 1 | 16, _excluidos())
	var toca := get_world_3d().direct_space_state.intersect_ray(rayo)
	if toca.is_empty():
		efectos.impacto(fin, MundoVivo.normal(fin) if absf(fin.y - MundoVivo.altura(fin)) < 0.3 else -dir, true, false)
	else:
		var cosa: Object = toca["collider"]
		efectos.impacto(toca["position"], toca["normal"], cosa is StaticBody3D, false, cosa as CollisionObject3D, int(toca["shape"]))


func _boca() -> Vector3:
	if mundo.arsenal and mundo.arsenal.en_mano != "":
		var punta = mundo.arsenal.boca()
		if punta != null:
			return punta
	if mundo.primera_persona and not mundo.coche_sin_armas() and mundo.boca_fp:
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
		if _murio(e):
			continue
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
	var fuera := _excluidos(true) if _fuera.is_empty() else _fuera.duplicate()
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
	var dados := _a_quienes(desde, dir, hasta)
	var dado: Node3D = null
	if not dados.is_empty():
		dado = dados[0]["e"]
		hasta = dados[0]["d"]
	# ¿O uno que ya está en el suelo?
	var cuerpo: Node3D = null
	var parte := ""
	var donde := Vector3.ZERO
	for c in get_tree().get_nodes_in_group(Caido.GRUPO):
		var toca: Dictionary = c.toca(desde, dir, hasta)
		if not toca.is_empty() and toca["d"] < hasta:
			hasta = toca["d"]
			cuerpo = c
			parte = toca["hueso"]
			donde = toca["punto"]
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
		ultimo["fin"] = donde
		return donde
	if dado:
		var pasa: float = datos.get("atraviesa", 0.0) if Fisica.on("heridas_bala") else 0.0
		_herir(dado, dados[0], desde, dir, datos, 1.0)
		var punto: Vector3 = dados[0]["punto"]
		ultimo["fin"] = punto
		if pasa <= 0.0:
			return punto
		if dados.size() > 1:  # la del Mosin sigue de largo: el de atrás recibe lo que queda
			var primero := ultimo.duplicate()
			_herir(dados[1]["e"], dados[1], desde, dir, datos, pasa)
			primero["segundo"] = ultimo["zona"]
			primero["fin"] = dados[1]["punto"]
			ultimo = primero
			return dados[1]["punto"]
		if not en_suelo and pared.is_empty():
			return punto + dir * 6.0
	if en_suelo or not pared.is_empty():
		if dado == null:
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
		if cosa is StaticBody3D and mundo.modulo("destruccion"):
			mundo.modulo("destruccion").balazo(fin, normal, float(datos["dano"]["cuerpo"]), cosa)
		if cosa and cosa.has_method("al_tiro"):  # botellas, sillas... (módulo muebles)
			cosa.al_tiro(fin, dir)
	return fin


## A quién le da la bala antes de `hasta`, del más cercano al más lejano: [{"e", "d", "punto", "zona"}].
## Los infectados por zonas de verdad (heridas.gd); los animales, y todos con "heridas_bala" apagado, como cápsula.
func _a_quienes(desde: Vector3, dir: Vector3, hasta: float) -> Array:
	var dados: Array = []
	var finas := Fisica.on("heridas_bala")
	for e in Blancos.con_gente(get_tree()):
		if finas and not Blancos.es_animal(e) and e.has_method("recibir_tiro"):
			if _murio(e):
				continue
			var h := Heridas.donde_pega(e, desde, dir, hasta)
			if not h.is_empty():
				h["e"] = e
				dados.append(h)
			continue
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
		if d >= hasta:
			continue
		var punto := desde + dir * d
		var alto: float = (punto.y - e.global_position.y) / ALTO_CUERPO
		var zona := "cuerpo"
		if Blancos.es_animal(e):
			zona = Blancos.zona(e, punto)
		elif e.get("estado") != "caido":
			zona = "cabeza" if alto > 0.83 else ("piernas" if alto < 0.42 else "cuerpo")
		dados.append({"e": e, "d": d, "punto": punto, "zona": zona})
	dados.sort_custom(func(a, b): return a["d"] < b["d"])
	return dados


func _herir(e: Node3D, h: Dictionary, desde: Vector3, dir: Vector3, datos: Dictionary, fuerza: float) -> void:
	var zona: String = h["zona"]
	var punto: Vector3 = h["punto"]
	var dano := dano_de(datos, zona, h["d"]) * fuerza * Habilidades.factor("dano_bala")
	ultimo["pega"] = "persona" if e.is_in_group("supervivientes") else "infectado"
	ultimo["zona"] = zona
	ultimo["dano"] = dano
	if _juntar != null:
		if not _juntar.has(e):
			_juntar[e] = {"dano": 0.0, "zona": zona, "punto": punto, "n": 0}
		var suyo: Dictionary = _juntar[e]
		suyo["dano"] += dano
		suyo["n"] += 1
		if zona == "cabeza" and suyo["zona"] != "cabeza":  # un perdigón en la cabeza ya cuenta como cabeza
			suyo["zona"] = zona
			suyo["punto"] = punto
		if suyo["n"] <= 2:
			efectos.carne(punto, dir, zona)
		return
	efectos.carne(punto, dir, zona)
	_aplicar(e, {"dano": dano, "zona": zona, "punto": punto, "n": 1}, desde, dir, datos)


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
	"casquillo": 0.034, "empuje": 6.0, "tira": 1.0, "boca": "asalto", "vaina": "762r", "espera": 0.1, "dano": {"cabeza": 999.0, "cuerpo": 999.0, "piernas": 999.0},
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
	_para_red.clear()
	var fin := _bala(desde, ArmaEnMano.desviar(dir, 0.8), TORRETA)
	var hacia := (fin - boca).normalized() if boca.distance_to(fin) > 0.3 else dir
	efectos.clave = "torreta"
	efectos.propio = true
	efectos.tiro(TORRETA, boca, hacia, fin, 0.72)
	efectos.casquillo(TORRETA, boca - hacia * 0.5, hacia, _suelo_bajo(boca))
	Red.contar_disparo("torreta", boca, PackedVector3Array([fin]))
	if not _para_red.is_empty():
		Red.tiro_a_zombis("torreta", desde, _para_red)
	ruido_tiro.sonar(j.global_position, 45.0, 0)

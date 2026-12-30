extends Node3D
## MÓDULO ALDEAS (AL-01): decide qué aldeas hay en esta partida y dónde. Los datos: datos/aldeas.gd.
## El sitio se elige una vez, se guarda con la partida y viaja en la bienvenida online: así todos ven la
## misma aldea en el mismo lugar, y no cambia al volver a cargar.
##
## Para probar: POCALIPTO_ALDEA=fort_mullet (o "todas") al abrir el juego la hace salir siempre; o en F2,
## apagar "Villages appear by chance" y empezar otra partida. Después, F2 → "Go to: Fort Mullet".

const Datos = preload("res://datos/aldeas.gd")
const INTENTOS := 400
const BANJO := "res://assets/audio/radio/papaw_fm.ogg"  # hecho con tools/sonidos_aldeas/banjo.py
const DURA_BANJO := 16.0
const PIRATA := 0.65  # de noche, cada cuántas vueltas de la radio oficial se cuela la de la aldea
const COBRA_CADA := 2  # a un traidor el recaudador lo busca cada tantos días

var mundo: Node3D
var aldeas := {}  # id -> aldea_3d
var _hablo_earl := false  # la primera noche suena seguro
var _sin := []  # ids que en esta partida no existen (se guarda: que no aparezcan al cargar)


func poner_lugares() -> void:
	if not mundo.con_gente or mundo.en_patio():
		return
	var sabido := _lo_sabido()
	var semilla: int = mundo.semilla_mapa if mundo.semilla_mapa != 0 else randi()
	for datos in Datos.LISTA:
		var id: String = datos["id"]
		var sitio := Vector3.INF
		var giro := 0
		if sabido.has(id):
			if sabido[id].has("pos"):
				sitio = sabido[id]["pos"]
				giro = sabido[id].get("giro", 0)
		elif not Red.es_cliente():
			var r: RandomNumberGenerator = mundo.modulos.azar(semilla, "aldea_" + id)
			var sale: bool = r.randf() < datos["probabilidad"]
			giro = r.randi() % 4
			if sale or _forzada(id):
				sitio = _elegir_sitio(r, datos).round()
				if sitio == Vector3.INF:
					push_warning("Aldeas: no hay sitio para " + id)
		if sitio == Vector3.INF:
			_sin.append(id)
			continue
		var a := Node3D.new()
		a.set_script(load("res://scripts/3d/aldea_3d.gd"))
		a.position = sitio
		a.rotation.y = giro * PI / 2.0
		add_child(a)
		mundo.mundo_grande.reservar(a.zona_de(datos))
		a.construir(mundo, datos, giro)
		_levantar(a, datos, giro)
		_estacionar(a, datos)
		if sabido.has(id):
			a.cargar(sabido[id])
		aldeas[id] = a


## Los edificios de la aldea, con el mismo sistema que las casas del barrio (los planos: datos/plantas_aldeas.gd).
func _levantar(a: Node3D, datos: Dictionary, giro: int) -> void:
	var casas: Node3D = mundo.modulo("casas")
	if casas == null or datos.get("edificios", []).is_empty():
		return
	for d in datos["edificios"]:
		var g: int = (giro + d["giro"]) % 4
		var t: Vector2i = casas.tamano(d["planta"])
		var c: Vector3 = a.to_global(Vector3(d["pos"].x, 0, d["pos"].y))
		var medio := Vector2(t if g % 2 == 0 else Vector2i(t.y, t.x)) / 2.0
		a.edificios.append(casas.levantar_casa(d["planta"], Vector2i((Vector2(c.x, c.z) - medio).round()), g))
	casas._precalentar()


## Los vehículos de la aldea: con nombre fijo, así al cargar la partida cada uno vuelve a donde lo dejaron.
func _estacionar(a: Node3D, datos: Dictionary) -> void:
	for d in datos.get("vehiculos", []):
		var nombre := "aldea_%s_%s" % [datos["id"], d["modelo"]]
		var p: Vector3 = mundo.mundo_grande._en_el_suelo(a.to_global(Vector3(d["pos"].x, 0, d["pos"].y)))
		var v: Node3D = mundo.crear_coche(p, a.rotation.y + deg_to_rad(d["giro"]), Vector2i(p.x, p.z), true, nombre, d["modelo"],
			{"estado": "sano", "salud": 1.0, "faltan": [], "energia": 0.6, "roto": 0.0, "cuidado": true})
		a.vehiculos.append(v)
		a._estorba(d["pos"], maxf(v.medio_largo, v.medio_ancho) + 0.3)


## Lo que ya está decidido: lo que manda el anfitrión, o lo guardado en la partida.
func _lo_sabido() -> Dictionary:
	if Red.es_cliente():
		return Red.bienvenida.get("aldeas", {})
	return mundo.datos_cargados.get("modulos", {}).get("aldeas", {})


func _forzada(id: String) -> bool:
	var pedida := OS.get_environment("POCALIPTO_ALDEA")
	return pedida == id or pedida == "todas" or not Fisica.on("aldeas_azar")


## Un claro en el campo sin rutas, caminos, agua, puentes ni nada construido.
func _elegir_sitio(r: RandomNumberGenerator, datos: Dictionary) -> Vector3:
	var centro: Vector2 = mundo.mundo_grande.barrio.get_center()
	for i in INTENTOS:
		var a := r.randf() * TAU
		var d := r.randf_range(datos["distancia"][0], datos["distancia"][1])
		var p := centro + Vector2(cos(a), sin(a)) * d
		if _vale(Rect2(p - Vector2.ONE * datos["lado"] / 2.0, Vector2.ONE * datos["lado"])):
			return Vector3(p.x, 0, p.y)
	return Vector3.INF


func _vale(z: Rect2) -> bool:
	var mg: Node3D = mundo.mundo_grande
	var tope: float = mg.MEDIO_MUNDO - 200.0
	var c := z.get_center()
	if absf(c.x - mg.centro.x) > tope or absf(c.y - mg.centro.z) > tope:
		return false
	var casas = mundo.modulo("casas")
	if casas:
		if not casas._zona_libre(z):
			return false
	elif mg._reservado(c.x, c.y, z.size.x) or mg.en_carretera(c.x, c.y, z.size.x):
		return false
	if mg.costa and (mundo._pisa_agua(z.grow(6)) or mg.costa.junto_a_puente(z.grow(6))):
		return false
	for x in range(int(z.position.x), int(z.end.x) + 1, 6):  # caminos de tierra
		for y in range(int(z.position.y), int(z.end.y) + 1, 6):
			if mg._en_camino(x, y, 6.0):
				return false
	for obra in mundo.datos_cargados.get("construcciones", []):  # (partidas de antes: lo que haya construido el jugador)
		if z.grow(10).has_point(Vector2(obra[1])):
			return false
	return true


func guardar() -> Dictionary:
	var d := {}
	for id in _sin:
		d[id] = {}
	for id in aldeas:
		d[id] = aldeas[id].datos_guardar()
	return d


# ---------------------------------------------------------------- encontrarla y unirse (AL-05)

## Las huellas se ponen cuando ya están el mar y todas las rutas, pero antes de que crezcan los árboles de por ahí.
func empezar(_nueva: bool) -> void:
	for a in aldeas.values():
		_rastros(a)


func _rastros(a: Node3D) -> void:
	if not is_instance_valid(a) or a.union.textos.is_empty():
		return
	a.rastros = Node3D.new()
	a.rastros.set_script(load("res://scripts/3d/aldea_rastros.gd"))
	a.add_child(a.rastros)
	a.rastros.poner(a)


## Lo que la radio pirata mete entre dos programas de la oficial (scripts/3d/propaganda/emisora.gd).
func por_radio() -> Array:
	if mundo.reloj == null or mundo.reloj.fase() != "Noche" or (_hablo_earl and randf() > PIRATA):
		return []
	for a in aldeas.values():
		var textos: Dictionary = a.union.textos
		if textos.is_empty() or "Earl" in a._muertos:
			continue
		_hablo_earl = true
		var lineas: Array = []
		var rumbo := _rumbo(a)
		for l in textos["radio_conocida" if a.union.encontrada else "radio"].pick_random():
			var t: String = String(l[1]).format({"rumbo": rumbo})
			lineas.append([l[0], t.left(1).to_upper() + t.substr(1)])
		return [{"ruta": BANJO, "dura": DURA_BANJO, "letra": lineas}]
	return []


## "1.2 km to the north-east", contando desde el centro del pueblo.
func _rumbo(a: Node3D) -> String:
	var c: Vector2 = mundo.mundo_grande.barrio.get_center()
	var campana: Node = mundo.modulo("campana")
	return campana.rumbo(Vector3(c.x, 0, c.y), a.global_position) if campana else "Out"


## La radio oficial avisa de lo que hiciste.
func anunciar(texto: String) -> void:
	var propaganda: Node = mundo.modulo("propaganda")
	var emisora = propaganda.get("emisora") if propaganda else null
	if emisora:
		emisora.urgente(texto)


func _suya(persona: Node) -> Node3D:
	for a in aldeas.values():
		if a.datos["gente"].any(func(p): return p["nombre"] == persona.nombre) and a.cerca(persona.global_position):
			return a
	return null


func opciones(persona: Node) -> Array:
	var a := _suya(persona)
	return a.union.opciones(persona) if a else []


func responder(persona: Node, id: String) -> Dictionary:
	var a := _suya(persona)
	return a.union.responder(id) if a else {"texto": "..."}


func precio(persona: Node) -> float:
	var a := _suya(persona)
	return a.union.precio(persona) if a else 1.0


func traidor() -> Node3D:
	for a in aldeas.values():
		if a.union.unido:
			return a
	return null


## Las tiendas del Partido no atienden traidores. Avisa y devuelve true si está cerrada para ti.
func tienda_cerrada() -> bool:
	var a := traidor()
	if a:
		mundo.mostrar_mensaje(a.union.textos.tienda, 3.0)
	return a != null


## A un traidor el recaudador lo busca más seguido.
func al_nuevo_dia(n: int) -> void:
	var a := traidor()
	var limosna: Node = mundo.modulo("limosna")
	if a and limosna and n % COBRA_CADA == 0:
		limosna._t_recaudador = minf(limosna._t_recaudador, 60.0)
		mundo.mostrar_mensaje(a.union.textos.recaudador, 5.0)

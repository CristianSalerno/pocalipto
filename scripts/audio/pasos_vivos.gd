extends Node3D
## PISADAS (26/12): los pasos con grabaciones reales (assets/audio/mundo/pisadas/, las corta
## tools/mundo_vivo/sonido/pasos_reales.py). Interruptor de F2: "pasos_nuevos".
## Acompañan, no mandan: caminando quedan por debajo del ambiente, agachado casi nada.
##   - Un solo sonido por paso (sin golpes extra encima) y sin eco: van por su propio canal, "Pisadas".
##   - Nunca se repite una de las últimas cuatro variantes; el tono casi no cambia (si no, suena a resorte).
##   - El suelo es el de verdad: cuarto por cuarto en las casas, alfombras, techos, escaleras, calles, nieve...
## Solo es lo que se OYE: el ruido que atrae infectados se calcula en otro lado y no cambia.

const Reales := preload("res://scripts/audio/zombis_reales.gd")
const Nevada := preload("res://scripts/3d/invierno/nevada.gd")
const Manto := preload("res://scripts/3d/suelos/manto.gd")
const VOLUMEN := -16.0  # dB de una pisada andando (las muestras están todas igualadas; medido contra el ambiente)
const ALCANCE := 14.0   # m: las de Guido
const ALCANCE_ZOMBI := 10.0
const RECUERDA := 4
const DE_CUARTO := {"parque": "madera", "madera_suelo": "madera", "linoleo": "linoleo", "azulejo": "baldosa",
		"baldosa": "baldosa", "hormigon": "cemento", "tierra": "tierra"}
const DE_TECHO := {"metal": "chapa", "madera": "madera_hueca", "tejado": "teja", "piedra": "cemento"}

var ultimo := ""  # el último suelo pisado por Guido (para probar)
var _voces: Array[AudioStreamPlayer3D] = []
var _turno := 0
var _pasadas := {}  # suelo → últimas variantes que sonaron
var _pie := false


func _ready() -> void:
	for i in 8:
		var v := AudioStreamPlayer3D.new()
		v.bus = &"Pisadas"
		v.unit_size = 2.0
		v.max_db = 0.0
		v.panning_strength = 0.8
		add_child(v)
		_voces.append(v)


## Un paso. volumen: 0,2 andando, 0,34 corriendo, 0,06 agachado (lo que pide jugador_3d).
func pisar(p: Vector3, volumen: float, de_zombi := false) -> void:
	var db := VOLUMEN + linear_to_db(maxf(volumen, 0.01) / 0.2) * 0.8
	if not de_zombi:
		ultimo = suelo_fino(p)
		sonar(ultimo, p, db)
		return
	var d := p.distance_to(SonidoVivo.cabeza())
	if d > ALCANCE_ZOMBI or (d > ALCANCE_ZOMBI * Reales.CON_PARED and Reales.tapado(p)):
		return
	sonar(suelo_fino(p), p, db - 3.0, 0.93, ALCANCE_ZOMBI)


func sonar(suelo: String, p: Vector3, db: float, tono := 1.0, alcance := ALCANCE) -> void:
	var lista: Array = SonidoVivo.variantes("pisadas/" + suelo)
	if lista.is_empty():
		return
	var antes: Array = _pasadas.get_or_add(suelo, [])
	var i := randi() % lista.size()
	while i in antes:
		i = (i + 1) % lista.size()
	antes.append(i)
	if antes.size() > mini(RECUERDA, lista.size() - 1):
		antes.pop_front()
	_pie = not _pie  # un pie apenas distinto del otro
	var v := _voces[_turno]
	_turno = (_turno + 1) % _voces.size()
	v.stream = lista[i]
	v.max_distance = alcance
	v.global_position = p + Vector3(0, 0.05, 0)
	v.pitch_scale = tono * (1.01 if _pie else 0.99) * randf_range(0.975, 1.025)
	v.volume_db = db + (0.2 if _pie else -0.2) + randf_range(-1.5, 1.0)
	SonidoVivo.tapar_si_pared(v, v.volume_db)
	v.play()


# ---------------------------------------------------------------------------------------------- qué se pisa

## El suelo con todo detalle; los nombres son los de assets/audio/mundo/pisadas/.
func suelo_fino(p: Vector3) -> String:
	var mundo: Node = SonidoVivo.mundo
	if mundo == null:
		return "cemento"
	var casilla := Vector2i(floori(p.x), floori(p.z))
	if p.y < -1.0:
		var bunker = mundo.get("bunker")
		return "cemento" if bunker == null or bunker.esta_revestida(casilla) else "tierra"
	# Arriba de una casa: escaleras de mano, áticos, tejados, azoteas
	var techos: Node = mundo.modulo("techos")
	if techos != null and p.y > 0.4:
		var q: Array = techos._pisa(p)
		if not q.is_empty():
			var s: String = DE_TECHO.get(q[0]["mat"], "cemento")
			return _nevado(p, s) if s != "madera_hueca" else s
	var casas: Node = mundo.modulo("casas")
	var e: Node3D = casas.en(p) if casas != null else null
	if e != null:
		var s := _de_casa(e, p)
		if s != "":
			return s
	var letra: String = mundo._letra(casilla.x, casilla.y)
	if letra != " " and letra in mundo.INTERIOR:
		return "alfombra" if letra == "R" else _de_casa_inicial(casilla, mundo)
	var d := _de_lugar(p, mundo)
	if d != "":
		return d
	var planta: Node = mundo.modulo("planta")
	if planta != null and planta.cubre(casilla):
		return "cemento"
	if SonidoVivo.bajo_techo(p):
		var m := _de_manto(p)
		return m if m != "" else "madera"
	var base := _de_fuera(p, mundo, letra)
	return base if base == "agua" else _nevado(p, base)


## La casa del principio: madera, salvo la cocina y el baño (que llevan su propio piso).
func _de_casa_inicial(casilla: Vector2i, mundo: Node) -> String:
	var hogar: Node = mundo.modulo("hogar")
	if hogar != null and hogar.casa_inicial != null:
		for ficha in hogar.casa_inicial.casas:
			for par in [["cocina", "linoleo"], ["bano", "baldosa"]]:
				if ficha.has(par[0]) and (ficha[par[0]] as Rect2i).has_point(casilla):
					return par[1]
	return "madera"


## Bajo techo fuera de los barrios: casas de Thornville, la granja, la tienda de la gasolinera y los garages.
func _de_lugar(p: Vector3, mundo: Node) -> String:
	if mundo.fabrica and mundo.fabrica.dentro(p):
		return "cemento"
	for l in mundo.get_tree().get_nodes_in_group("lugares"):
		if l.has_method("a_cubierto") and l.a_cubierto(p):
			if "gasolinera" in String(l.get("tipo")):
				return "linoleo"
			return "alfombra" if _en_alfombra(p) else "madera"
	var pueblos: Node = mundo.modulo("pueblos")
	return "cemento" if pueblos != null and pueblos.a_cubierto(p) else ""


func _de_casa(e: Node3D, p: Vector3) -> String:
	var l: Vector3 = e.a_local(p)
	var i: int = e.obra.superficie(l.x, l.z, l.y)
	if i < 0:
		return ""
	var s: Dictionary = e.obra.superficies[i]
	if s["h0"] != s["h1"]:
		return "cemento" if e.obra._de_hormigon(s["piso"]) else "madera_hueca"
	if _en_alfombra(p):
		return "alfombra"
	var letra: String = e.obra.letra(s["piso"], floori(l.x), floori(l.z))
	if letra == ".":
		return ""
	return DE_CUARTO.get(e.obra._suelo_de(e.obra.tipo_de(s["piso"], letra))[0], "madera")


func _en_alfombra(p: Vector3) -> bool:
	var muebles: Node = SonidoVivo.mundo.modulo("muebles")
	if muebles == null:
		return false
	for h in muebles.habitaciones:
		if not is_instance_valid(h) or h.fase != "puesta" or h.trabajo == null:
			continue
		var c: Vector3 = h.to_global(h.centro)  # (el centro viene en el espacio del edificio)
		if absf(c.y - p.y) > 1.2 or not h.dentro(p):
			continue
		for q in h.trabajo.puestos:
			var id: String = q["id"]
			if not id.begins_with("alfombra_") or id.begins_with("alfombra_pared"):
				continue
			var l: Vector3 = (h.global_transform * (q["t"] as Transform3D)).affine_inverse() * p
			var medio := Vector2(1.25, 0.38) if id == "alfombra_camino" else Vector2(1.1, 0.7)
			if absf(l.x) < medio.x and absf(l.z) < medio.y:
				return true
	return false


## Lo que tienden los mantos: calles, veredas, playones y caminos de los lugares.
func _de_manto(p: Vector3) -> String:
	var q := Vector2(p.x, p.z)
	var hay := {}
	for par in Manto.tendidos:
		if not is_instance_valid(par[0]) or absf(par[0].global_position.y - p.y) > 2.5 or not (par[2] as Rect2).has_point(q):
			continue
		for m in [Manto.ASFALTO, Manto.BALDOSA, Manto.HORMIGON, Manto.TIERRA]:
			if not hay.has(m) and par[1].dentro_de(m, q) > 0.0:
				hay[m] = true
	for par in [[Manto.ASFALTO, "asfalto"], [Manto.BALDOSA, "vereda"], [Manto.HORMIGON, "cemento"], [Manto.TIERRA, "tierra"]]:
		if hay.has(par[0]):
			return par[1]
	return ""


func _de_fuera(p: Vector3, mundo: Node, letra: String) -> String:
	var mg: Node = mundo.get("mundo_grande")
	var lluvia := SonidoVivo.lluvia()
	if mg != null:
		if mg.costa and mg.costa.tablero(p.x, p.z) > -100.0 and p.y > 0.3:
			return "madera_hueca" if mg.costa.sobre_madera(p.x, p.z) else "cemento"
		if mg.en_carretera(p.x, p.z, 0.0):
			return "asfalto"
	var m := _de_manto(p)
	if m != "":
		return "barro" if m == "tierra" and lluvia > 0.5 else m
	match letra:  # (después del manto: la calle nueva tapa las veredas del dibujo viejo)
		"=", "K":
			return "asfalto"
		"_":
			return "vereda"
	if letra in [",", "P"]:
		return "barro" if lluvia > 0.5 else "tierra"
	if mg != null and mg.en_carretera(p.x, p.z, 0.6):
		return "grava"  # la banquina
	if mg != null and mg._en_camino(p.x, p.z, 0.9):
		return "barro" if lluvia > 0.5 else "tierra"
	var s := SonidoVivo.suelo(p)
	match s:
		"piedra": return "vereda"
		"nieve": return "pasto"  # (la nieve la pone _nevado)
	return s


## Con nieve: honda en el campo; pisada en calles, veredas, techos y donde hay poca.
func _nevado(p: Vector3, base: String) -> String:
	var k := Nevada.en(p)
	if k < 0.35:
		return base
	return "nieve_honda" if k > 0.75 and base in ["pasto", "tierra", "arena", "barro", "grava"] else "nieve_pisada"

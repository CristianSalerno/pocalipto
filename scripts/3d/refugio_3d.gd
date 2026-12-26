extends Node3D
## REFUGIO DE UN SUPERVIVIENTE: una casita en el campo que su dueño (o dueña) va construyendo
## él mismo, pieza a pieza, con las mismas piezas que construyes tú (scripts/3d/construccion_3d.gd).
## Lo crea el mundo (_crear_refugios) para cada persona con "refugio": true en datos/supervivientes.gd.
##
## - Al principio está a medio hacer. De día, cuando el dueño está, cada cierto tiempo coge una pieza
##   que falta, va hasta allí, da martillazos y la pone. Al final queda terminado.
## - Dentro hay un BAÚL con sus provisiones (latas, agua, vendas, clavos...). Cada mañana mete algo más.
## - Se le puede ROBAR: E en el baúl. Si el dueño te ve (cerca y despierto), se enfada y va a por ti.
##   Si no te ve, al volver se da cuenta y se fía menos de ti. Desmontar sus paredes (B) también es robar.
## - El dueño aparece cuando te acercas y se queda por allí. De noche se mete dentro.

const DISTANCIA_APARECER := 140.0
const DISTANCIA_QUITAR := 220.0
const MINUTOS_POR_PIEZA := 75.0  # minutos del juego entre pieza y pieza (si el dueño está)
const VE_A := 16.0  # metros a los que el dueño te pilla robando

## Cómo es cada refugio: las piezas en orden de construcción [pieza, (x, y) desde el centro, a lo largo de x, (esquina; en la cama, hacia dónde van los pies: 1 = sur)]
## Las cuatro esquinas van al final: cuando las pone, la caseta queda cerrada y le sale el techo solo.
## Una caseta de 5 × 4 con puerta al sur, cama, mesa y una hoguera delante.
const PLANOS := {
	"tablas": [
		["muro", Vector2i(-1, -2), true], ["muro", Vector2i(0, -2), true], ["muro", Vector2i(1, -2), true],
		["muro", Vector2i(-2, -1), false], ["muro", Vector2i(2, -1), false], ["muro", Vector2i(-2, 0), false], ["muro", Vector2i(2, 0), false],
		["cama", Vector2i(-1, -1), false, 1], ["hoguera", Vector2i(2, 3), true],
		["muro", Vector2i(-1, 1), true], ["muro", Vector2i(1, 1), true], ["puerta", Vector2i(0, 1), true],
		["mesa", Vector2i(1, -1), true], ["valla", Vector2i(-2, 2), true], ["valla", Vector2i(-3, 2), true],
		["valla", Vector2i(3, 2), true], ["lampara", Vector2i(1, 0), true],
		["muro", Vector2i(-2, -2), true, 1], ["muro", Vector2i(2, -2), true, 2], ["muro", Vector2i(-2, 1), true, 0], ["muro", Vector2i(2, 1), true, 3],
	],
	"chapa": [
		["chapa", Vector2i(-1, -2), true], ["chapa", Vector2i(0, -2), true], ["chapa", Vector2i(1, -2), true],
		["chapa", Vector2i(-2, -1), false], ["chapa", Vector2i(2, -1), false], ["chapa", Vector2i(-2, 0), false], ["chapa", Vector2i(2, 0), false],
		["cama", Vector2i(1, -1), false, 1], ["hoguera", Vector2i(-2, 3), true],
		["chapa", Vector2i(-1, 1), true], ["chapa", Vector2i(1, 1), true], ["puerta", Vector2i(0, 1), true],
		["lampara", Vector2i(-1, -1), true], ["pinchos", Vector2i(-1, 4), true], ["pinchos", Vector2i(1, 4), true],
		["pinchos", Vector2i(3, 3), true],
		["chapa", Vector2i(-2, -2), true, 1], ["chapa", Vector2i(2, -2), true, 2], ["chapa", Vector2i(-2, 1), true, 0], ["chapa", Vector2i(2, 1), true, 3],
	],
}
const PROVISIONES := ["l", "l", "a", "a", "v", "c", "m", "h", "t", "r"]

var mundo: Node
var dueno_nombre := ""
var estilo := "tablas"
var centro := Vector2i.ZERO
var hechas := 0  # cuántas piezas del plano están puestas
var baul := {}  # letra -> cuántos
var dia_relleno := 0
var robado_sin_saber := 0  # cosas robadas que el dueño todavía no ha visto
var dueno: Node3D = null
var dueno_estado := {}  # confianza, enfadado, ayudado... (se guarda aunque el dueño no esté)
var muerto := false
var piezas: Array = []
var _minutos := 0.0
var _espera := 0.0
var _caja: StaticBody3D


func construir(p_mundo: Node, nombre: String, p_estilo: String, rnd: RandomNumberGenerator) -> void:
	mundo = p_mundo
	dueno_nombre = nombre
	estilo = p_estilo
	add_to_group("refugios")
	centro = Vector2i(floori(global_position.x), floori(global_position.z))
	hechas = int(PLANOS[estilo].size() * 0.6)  # a medio hacer
	for i in 6:
		var letra: String = PROVISIONES[rnd.randi() % PROVISIONES.size()]
		baul[letra] = baul.get(letra, 0) + rnd.randi_range(1, 3)
	_poner_baul()
	mundo.reloj.tiempo_pasado.connect(_paso_el_tiempo)


func nombre() -> String:
	return "THE SHELTER OF " + dueno_nombre.to_upper()


func zona() -> Rect2:
	return Rect2(global_position.x - 9, global_position.z - 9, 18, 18)


func cerca(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < 14.0


## Pone las piezas que ya están hechas (al crear el mundo o al cargar la partida).
func levantar() -> void:
	for p in piezas:
		if is_instance_valid(p):
			_sin_contar(mundo.quitar_construccion.bind(p))
	piezas.clear()
	var plano: Array = PLANOS[estilo]
	for i in mini(hechas, plano.size()):
		_poner_pieza(i)


func _poner_pieza(i: int) -> void:
	var d: Array = PLANOS[estilo][i]
	var c: Vector2i = centro + d[1]
	if mundo.construccion_en(c) != null:
		return
	var p: Node3D = _sin_contar(mundo.crear_construccion.bind(d[0], c, d[2], 0.0, 0.0, d[3] if d.size() > 3 else -1))
	p.set_meta("refugio", self)
	p.set_meta("refugio_i", i)
	piezas.append(p)


## Las piezas de un refugio no se cuentan por la red como las tuyas: van con su número (scripts/red/red_gente.gd).
func _sin_contar(que: Callable):
	var antes: bool = Red.aplicando
	Red.aplicando = true
	var r = que.call()
	Red.aplicando = antes
	return r


## (invitado) El dueño ha puesto otra pieza.
func poner_pieza(i: int) -> void:
	hechas = maxi(hechas, i + 1)
	_poner_pieza(i)


## (anfitrión) Para quien entra a media partida: las piezas que hay de verdad, el baúl y cómo está el dueño.
func para_red() -> Array:
	var hay := []
	for p in piezas:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			hay.append([p.get_meta("refugio_i"), p.salud])
	return [hay, datos_guardar()]


func poner_de_red(d: Array) -> void:
	var g: Dictionary = d[1].duplicate(true)
	var cuantas: int = g["hechas"]
	g["hechas"] = 0
	cargar(g)  # quita las que había
	hechas = cuantas
	for p in d[0]:
		_poner_pieza(p[0])
		if not piezas.is_empty() and piezas[-1].get_meta("refugio_i") == p[0]:
			piezas[-1].salud = p[1]


# ---------------------------------------------------------------- el baúl

func _poner_baul() -> void:
	_caja = StaticBody3D.new()
	_caja.set_script(load("res://scripts/3d/baul_refugio.gd"))
	_caja.refugio = self
	_caja.position = Vector3(0, 0, -1.1)  # dentro, contra la pared del fondo
	add_child(_caja)


func cosas_en_baul() -> int:
	var total := 0
	for k in baul:
		total += baul[k]
	return total


## E en el baúl: te llevas lo que quepa en la mochila. Si el dueño te ve, se enfada.
func robar() -> void:
	var ef := preload("res://scripts/3d/efectos_fisica.gd").de(self)
	if ef and is_instance_valid(_caja):
		ef.sonar("mueble_cajon", _caja.global_position, 0.8)
	if cosas_en_baul() == 0:
		mundo.mostrar_mensaje("The chest is empty", 1.5)
		return
	var cogido := []
	var cosas := {}
	for letra in baul.keys():
		var metidos: int = mundo.mochila.anadir(letra, baul[letra])
		if metidos > 0:
			cogido.append("%d %s" % [metidos, String(load("res://datos/objetos.gd").OBJETOS[letra]["nombre"]).to_lower()])
			baul[letra] -= metidos
			cosas[letra] = metidos
			robado_sin_saber += metidos
		if baul[letra] <= 0:
			baul.erase(letra)
	if cogido.is_empty():
		mundo.mostrar_mensaje("Nothing else fits in your backpack", 1.5)
		return
	mundo.mostrar_mensaje("You steal from the chest: " + ", ".join(cogido), 3.0)
	Red.extra.gente.robado(self, cosas)
	if not Red.es_cliente():  # (lo mira el anfitrión)
		comprobar_si_te_ven(mundo.jugador)


## Desmontar (B) una pieza de su refugio también es robar.
func pieza_quitada(p: Node3D) -> void:
	piezas.erase(p)
	if Red.es_cliente():
		hechas = maxi(0, hechas - 1)
		Red.extra.gente.pieza_robada(self)
	else:
		falta_una_pieza(mundo.jugador)


func falta_una_pieza(ladron: Node3D) -> void:
	hechas = maxi(0, hechas - 1)
	robado_sin_saber += 1
	comprobar_si_te_ven(ladron)


func comprobar_si_te_ven(ladron: Node3D) -> void:
	if not is_instance_valid(dueno) or dueno.muerto:
		return
	var d: float = dueno.global_position.distance_to(ladron.global_position)
	var dormido: bool = mundo.reloj.fase() == "Noche" and dueno.estado == "esconderse"
	if d < (4.0 if dormido else VE_A):
		robado_sin_saber = 0
		dueno.pillado_robando(ladron)
		dueno_estado = _leer_dueno()


# ---------------------------------------------------------------- el dueño

func _process(delta: float) -> void:
	if Red.es_cliente():
		return  # el dueño lo mueve el anfitrión (scripts/red/red_gente.gd)
	_espera -= delta
	if _espera > 0.0 or mundo == null or mundo.jugador == null or muerto:
		return
	_espera = 1.0
	var d: float = Red.jugador_cercano(global_position).global_position.distance_to(global_position)
	if is_instance_valid(dueno):
		if dueno.muerto:
			muerto = true
			dueno = null
			return
		dueno_estado = _leer_dueno()
		if dueno.aliado:
			return  # se ha ido contigo: el refugio se queda solo (y su baúl, sin vigilar)
		if d > DISTANCIA_QUITAR and dueno.furia <= 0.0:
			dueno.queue_free()
			dueno = null
		return
	if d < DISTANCIA_APARECER and not mundo.get("intro_activa"):
		_poner_dueno()


func _poner_dueno() -> void:
	for s in get_tree().get_nodes_in_group("supervivientes"):
		if s.nombre == dueno_nombre:
			return  # ya anda por ahí (por ejemplo, va contigo)
	var datos = load("res://datos/supervivientes.gd")
	for persona in datos.LISTA:
		if persona["nombre"] != dueno_nombre:
			continue
		var s := CharacterBody3D.new()
		s.set_script(load("res://scripts/3d/superviviente_3d.gd"))
		s.position = global_position + Vector3(randf_range(-3, 3), 0, randf_range(3.5, 5.5))
		s.mundo = mundo
		s.jugador = mundo.jugador
		s.nombre = persona["nombre"]
		s.ropa = persona["ropa"]
		s.pantalon = persona["pantalon"]
		s.sin_gafas = not persona["gafas"]
		s.frases = persona["frases"]
		s.radio_paseo = 5
		s.refugio = self
		mundo.add_child(s)
		s.origen = global_position + Vector3(0, 0, 4.0)  # delante de la puerta
		for k in dueno_estado:
			s.set(k, dueno_estado[k])
		dueno = s
		# Se da cuenta de lo que le has robado mientras no estaba
		if robado_sin_saber > 0:
			robado_sin_saber = 0
			s.confianza = maxi(-100, s.confianza - 20)
			s.decir("Someone's been rummaging in my chest... If I catch them...", 3.5)
		return


func _leer_dueno() -> Dictionary:
	if not is_instance_valid(dueno):
		return dueno_estado
	return {"confianza": dueno.confianza, "enfadado": dueno.enfadado, "ayudado": dueno.ayudado}


## El tiempo pasa: el dueño construye (si está y es de día) y cada mañana mete algo en el baúl.
func _paso_el_tiempo(minutos: float) -> void:
	if muerto or Red.es_cliente():
		return
	if mundo.reloj.dia != dia_relleno and mundo.reloj.hora() > 8.0:
		dia_relleno = mundo.reloj.dia
		var rnd := RandomNumberGenerator.new()
		rnd.randomize()
		for i in 2:
			var letra: String = PROVISIONES[rnd.randi() % PROVISIONES.size()]
			baul[letra] = mini(baul.get(letra, 0) + rnd.randi_range(1, 2), 8)
		Red.extra.gente.baul(self)
	if hechas >= PLANOS[estilo].size() or not is_instance_valid(dueno) or dueno.aliado:
		return
	if mundo.reloj.fase() == "Noche" or not dueno.trabajo.is_empty():
		return
	_minutos += minutos
	if _minutos < MINUTOS_POR_PIEZA:
		return
	_minutos = 0.0
	var i := hechas
	var d: Array = PLANOS[estilo][i]
	var c: Vector2i = centro + d[1]
	# Se pone a trabajar por fuera de la caseta (las piezas de dentro, desde la puerta)
	var sitio := Vector3(c.x + 0.5, 0, c.y + 1.5)
	if absi(d[1].x) <= 2 and d[1].y <= 1:
		sitio = Vector3(c.x + 0.5, 0, centro.y + 2.7)
	dueno.encargar_obra(sitio, 6.0, func():
		if hechas == i:
			hechas += 1
			_poner_pieza(i)
			Red.extra.gente.pieza_puesta(self, i)
			if hechas >= PLANOS[estilo].size() and is_instance_valid(dueno):
				dueno.decir("Finally! My shelter is finished.", 3.0))


# ---------------------------------------------------------------- guardar

func datos_guardar() -> Dictionary:
	return {"hechas": hechas, "baul": baul, "dia_relleno": dia_relleno, "robado": robado_sin_saber,
		"dueno": _leer_dueno(), "muerto": muerto}


func cargar(d: Dictionary) -> void:
	hechas = d.get("hechas", hechas)
	baul = d.get("baul", baul)
	dia_relleno = d.get("dia_relleno", 0)
	robado_sin_saber = d.get("robado", 0)
	dueno_estado = d.get("dueno", {})
	muerto = d.get("muerto", false)
	levantar()

extends Node3D
## EQUIPO (23/12/2026): lo que hacen las mochilas, cinturones, chalecos y cascos que llevas puestos.
## - Los kilos y los huecos de la mochila (scripts/mochila.gd) salen de aquí. Sin mochila: los bolsillos.
## - Si al sacarte algo no te cabe todo: primero avisa y, si insistes, lo que sobra queda a tus pies.
## - Cascos y chalecos paran parte del golpe según dónde caiga, se gastan y se rompen.
## - Bolsillos del cinturón: tecla 9, usa lo primero que haga falta.
## Los números están en datos/objetos_extra/equipo.gd. Poner y sacar: scripts/3d/invierno/ropero.gd.
## La ventana (scripts/hud/panel_equipo.gd) solo pregunta aquí.

const Habilidades = preload("res://datos/habilidades.gd")
const Objetos = preload("res://datos/objetos.gd")
const Rasgos = preload("res://datos/personajes/rasgos.gd")
const BOLSILLOS_KILOS := 10.0  # sin mochila
const BOLSILLOS_HUECOS := 5
const LUGARES := ["espalda", "cintura", "pecho", "sombrero"]
## Dónde cae cada golpe: probabilidad de que dé en la cabeza o en el pecho (el resto, brazos y piernas).
const ZONAS := {"mordida": [0.25, 0.55], "golpe": [0.25, 0.55], "bala": [0.15, 0.60], "explosion": [0.4, 0.6]}
const SEGUNDOS_INSISTIR := 5.0
const DE_SERIE := ["v", "k"]  # lo que hay en un bolsillo al que no le has puesto nada

signal cambio

var mundo: Node3D
var vida := {}  # tipo -> daño que aguanta todavía (si no está, entero)
var bolsillos: Array = ["", "", ""]  # tipo de objeto en cada bolsillo del cinturón
var empapada := false
var _cargada := false
var _insiste := ""  # lo que se pidió sacar y no cabía
var _hasta := 0
var _espera := 0.0


func empezar(_nueva: bool) -> void:
	_primera_vez.call_deferred()


## Partida nueva, o guardada antes de que existiera el equipo: la mochila de siempre, ya puesta.
func _primera_vez() -> void:
	if not _cargada and _ropero() and _ropero().puesto("espalda") == "":
		var nombre: String = Objetos.OBJETOS["mochila_vieja"]["nombre"]
		mundo.mochila.contenido[nombre] = maxi(1, mundo.mochila.cantidad(nombre))
		_ropero().usar_callado("mochila_vieja")
	_cargada = true
	_limites()
	_armas_de_la_mochila()


func guardar() -> Dictionary:
	return {"vida": vida.duplicate(), "bolsillos": bolsillos.duplicate()}


func cargar(d: Dictionary) -> void:
	_cargada = true
	vida = d.get("vida", {}).duplicate()
	bolsillos = d.get("bolsillos", bolsillos).duplicate()
	bolsillos.resize(3)
	for i in 3:
		if bolsillos[i] == null or not Objetos.OBJETOS.has(bolsillos[i]):
			bolsillos[i] = ""


func _ropero() -> Node:
	var frio: Node = mundo.modulo("frio")
	return frio.ropero if frio else null


func puesto(lugar: String) -> String:
	return _ropero().puesto(lugar) if _ropero() else ""


# ---------------------------------------------------------------- cuánto cabe

## Lo puesto ahora: lugar -> tipo.
func conjunto() -> Dictionary:
	var c := {}
	for lugar in LUGARES:
		if puesto(lugar) != "":
			c[lugar] = puesto(lugar)
	return c


## Los números de un conjunto (el de ahora u otro que se esté pensando en poner).
func numeros(c: Dictionary) -> Dictionary:
	var n := {"kilos": BOLSILLOS_KILOS, "huecos": BOLSILLOS_HUECOS, "municion": 1.0, "recarga": 1.0, "bolsillos": 0}
	if c.has("espalda"):
		var e := de(c["espalda"])
		n.kilos = float(e["kilos"]) * (float(e.get("mojada", 1.0)) if empapada else 1.0)
		n.huecos = int(e["huecos"])
	if c.has("cintura"):
		var e := de(c["cintura"])
		n.huecos += int(e.get("mas_huecos", 0))
		n.kilos += float(e.get("mas_kilos", 0.0))
		n.municion = float(e.get("municion", 1.0))
		n.recarga = float(e.get("recarga", 1.0))
		n.bolsillos = int(e.get("bolsillos", 0))
	# lo que te da o te quita el cuerpo y la ropa (datos/personajes/rasgos.gd)
	n.carga = float(n.kilos) * _carga_con(c) * Habilidades.factor("carga") * _fuerza_extra()
	return n


## El rasgo "carga" si llevaras ese conjunto.
func _carga_con(c: Dictionary) -> float:
	if is_equal_approx(Personajes.rasgo("carga"), Habilidades.factor("carga")) and c == conjunto():
		return 1.0
	if not Fisica.on("personajes_rasgos") or not Personajes.nuevos():
		return 1.0
	var r: Dictionary = Personajes.Receta.desde_vieja(Ajustes.personaje).duplicate(true)
	for lugar in LUGARES:
		if c.has(lugar):
			r[lugar] = Objetos.OBJETOS[c[lugar]]["prenda"][1]
		elif puesto(lugar) != "":
			var antes = _ropero()._puesto[lugar]["antes"].get(lugar)
			r[lugar] = antes if antes != null else ""
	return float(Rasgos.numeros(Decreto.igualar(Personajes.Receta.de_texto(r))).get("carga", 1.0))


static func de(tipo: String) -> Dictionary:
	return Objetos.OBJETOS.get(tipo, {}).get("equipo", {})


## Cómo quedaría lo puesto al pulsar esa pieza (se pone, o se saca si ya la llevas).
func con(tipo: String) -> Dictionary:
	var c := conjunto()
	var lugar: String = Objetos.OBJETOS[tipo]["prenda"][0]
	if c.get(lugar, "") == tipo:
		c.erase(lugar)
	else:
		c[lugar] = tipo
	return c


## Lo que no cabría: [[nombre, cuántos], ...]
func sobraria(c: Dictionary) -> Array:
	var m: Node = mundo.mochila
	var n := numeros(c)
	var antes: Dictionary = m.puestos
	var municion: float = m.peso_municion
	m.puestos = antes.duplicate()
	for lugar in LUGARES:
		if puesto(lugar) != "":
			m.puestos.erase(Objetos.OBJETOS[puesto(lugar)]["nombre"])
	for lugar in c:
		m.puestos[Objetos.OBJETOS[c[lugar]]["nombre"]] = 0.0 if lugar == "espalda" else 1.0
	m.peso_municion = n.municion
	var fuera: Array = m.sobrante(n.carga, n.huecos)
	m.puestos = antes
	m.peso_municion = municion
	return fuera


## Clic en una pieza de equipo (inventario): la llama mundo_3d.consumir.
func usar_objeto(tipo: String, datos: Dictionary) -> bool:
	if _ropero() == null:
		return false
	var fuera := sobraria(con(tipo))
	if not fuera.is_empty() and not (_insiste == tipo and Time.get_ticks_msec() < _hasta):
		_insiste = tipo
		_hasta = Time.get_ticks_msec() + int(SEGUNDOS_INSISTIR * 1000)
		_decir("%s won't fit. Again: leave it on the ground." % _enumerar(fuera), 3.5)
		Red.extra.hogar.emitir("equipo/tela", mundo.jugador.global_position + Vector3.UP, &"Cuerpo", -14.0, 0.8, 6.0)
		return false
	_insiste = ""
	return _ropero().usar(tipo, datos)


func _enumerar(fuera: Array) -> String:
	var juntos := {}
	for f in fuera:
		juntos[f[0]] = juntos.get(f[0], 0) + f[1]
	var partes := []
	for nombre in juntos:
		partes.append("%s x%d" % [nombre, juntos[nombre]] if juntos[nombre] > 1 else String(nombre))
	if partes.size() > 3:
		return "%s and %d more things" % [", ".join(partes.slice(0, 2)), partes.size() - 2]
	return ", ".join(partes)


## El exoesqueleto legendario multiplica lo que se puede cargar.
func _fuerza_extra() -> float:
	return mundo.jugador.efecto("carga") if is_instance_valid(mundo.jugador) else 1.0


func _limites() -> void:
	var n := numeros(conjunto())
	var m: Node = mundo.mochila
	m.kilos = n.kilos * _fuerza_extra()
	m.huecos_equipo = n.huecos
	m.peso_municion = n.municion
	m.cambiada.emit()
	cambio.emit()


## Con la primera mochila puesta llegan las cuatro armas (una sola vez). Sin mochila, solo la pistola.
func _armas_de_la_mochila() -> void:
	if _cargada and puesto("espalda") != "":
		mundo.disparos.dar_armas()


## Lo llama el ropero cada vez que te pones, te sacas o pierdes algo. Lo que ya no cabe queda en el suelo.
func al_cambiar() -> void:
	_limites()
	var m: Node = mundo.mochila
	var fuera: Array = m.sobrante(m.peso_maximo(), m.huecos_equipo)
	if fuera.is_empty():
		_armas_de_la_mochila()
		return
	for f in fuera:
		if m.quitar(f[0], f[1]) > 0:
			mundo.soltar_en_suelo(m.tipo_de(f[0]), f[1])
	_decir("Left on the ground: " + _enumerar(fuera), 3.5)
	_armas_de_la_mochila()


func _decir(texto: String, seg := 2.0) -> void:
	if mundo.ventana_inventario and mundo.ventana_inventario.visible:
		mundo.ventana_inventario.mostrar_nota(texto)
	else:
		mundo.mostrar_mensaje(texto, seg)


# ---------------------------------------------------------------- golpes, desgaste y arreglos

## Parte de su vida que le queda a una pieza (1 = nueva). -1 si no se gasta.
func estado(tipo: String) -> float:
	var total := float(de(tipo).get("vida", 0.0))
	return float(vida.get(tipo, total)) / total if total > 0.0 else -1.0


## Un golpe al jugador: devuelve el daño que pasa. tipo: "mordida", "golpe", "bala", "explosion" (el fuego pasa entero).
func amortiguar(dano: float, tipo: String) -> float:
	if not ZONAS.has(tipo) or _ropero() == null:
		return dano
	var dado := randf()
	var lugar := "sombrero" if dado < ZONAS[tipo][0] else ("pecho" if dado < ZONAS[tipo][0] + ZONAS[tipo][1] else "")
	if lugar == "" or puesto(lugar) == "" or not de(puesto(lugar)).has("vida"):
		return dano
	var pieza := puesto(lugar)
	var para := float(de(pieza).get("golpe" if tipo == "explosion" else tipo, 0.0))
	Red.extra.hogar.emitir("equipo/" + ("golpe_casco" if lugar == "sombrero" else ("golpe_chapa" if de(pieza)["suena"] == "chapa" else "golpe_tela")),
		mundo.jugador.global_position + Vector3.UP * (1.7 if lugar == "sombrero" else 1.2), &"Cuerpo", 0.0, randf_range(0.92, 1.08), 18.0)
	_gastar(pieza, dano)
	return dano * (1.0 - para)


func _gastar(tipo: String, cuanto: float) -> void:
	var antes := estado(tipo)
	vida[tipo] = float(vida.get(tipo, float(de(tipo)["vida"]))) - cuanto
	if vida[tipo] <= 0.0:
		_romper(tipo)
	elif antes >= 0.3 and estado(tipo) < 0.3:
		_decir("%s: about to give up. Patch it soon." % Objetos.OBJETOS[tipo]["nombre"], 2.5)
	cambio.emit()


func _romper(tipo: String) -> void:
	vida.erase(tipo)
	var nombre: String = Objetos.OBJETOS[tipo]["nombre"]
	Red.extra.hogar.emitir("equipo/rotura", mundo.jugador.global_position + Vector3.UP * 1.3, &"Cuerpo", 2.0, 1.0, 22.0)
	if mundo.mochila.contenido.has(nombre):  # (también en modo infinito: se rompe de verdad)
		mundo.mochila.contenido[nombre] -= 1
		if mundo.mochila.contenido[nombre] <= 0:
			mundo.mochila.contenido.erase(nombre)
	_ropero().quitar_roto(Objetos.OBJETOS[tipo]["prenda"][0])
	_decir("%s: broken. It served longer than most ministers." % nombre, 3.0)


## Con qué se arregla: el tipo del material, o "" si no hace falta o no se puede.
func arreglo(tipo: String) -> String:
	return de(tipo).get("arreglo", "") if estado(tipo) >= 0.0 and estado(tipo) < 0.99 else ""


func arreglar(tipo: String) -> void:
	var con_que := arreglo(tipo)
	if con_que == "":
		return
	var nombre: String = Objetos.OBJETOS[con_que]["nombre"]
	if mundo.mochila.quitar(nombre, 1) < 1:
		_decir("You need 1 %s to patch it up" % nombre.to_lower())
		return
	var total := float(de(tipo)["vida"])
	vida[tipo] = minf(total, float(vida.get(tipo, total)) + total * 0.35)
	Red.extra.hogar.emitir("equipo/" + ("chapa" if con_que == "h" else "tela"), mundo.jugador.global_position + Vector3.UP, &"Cuerpo", -6.0, 1.1, 8.0)
	_decir("Patched up: %s. Good as used." % Objetos.OBJETOS[tipo]["nombre"])
	cambio.emit()


# ---------------------------------------------------------------- bolsillos del cinturón

func cuantos_bolsillos() -> int:
	return numeros(conjunto()).bolsillos


func vale_en_bolsillo(tipo: String) -> bool:
	var d: Dictionary = Objetos.OBJETOS.get(tipo, {})
	return d.has("consumir") or (d.has("modulo") and not d.has("prenda"))


func poner_en_bolsillo(i: int, tipo: String) -> void:
	if tipo != "" and not vale_en_bolsillo(tipo):
		_decir("That doesn't go in a pouch. Food, drink and medicine only.")
		return
	for k in bolsillos.size():
		if bolsillos[k] == tipo:
			bolsillos[k] = ""
	bolsillos[i] = tipo
	Red.extra.hogar.emitir("equipo/hebilla", mundo.jugador.global_position + Vector3.UP, &"Cuerpo", -10.0, 1.15, 6.0)
	cambio.emit()


## Lo que hay ahora mismo en un bolsillo (lo elegido, o vendas si no elegiste nada).
func en_bolsillo(i: int) -> String:
	if bolsillos[i] != "":
		return bolsillos[i]
	return DE_SERIE[i] if i < DE_SERIE.size() else ""


func sacar_del_bolsillo() -> void:
	var n := cuantos_bolsillos()
	if n == 0:
		mundo.mostrar_mensaje("No belt, no pouches. Wear a belt first.", 2.0)
		return
	var habia := false
	for i in n:
		var tipo := en_bolsillo(i)
		if tipo == "":
			continue
		var nombre: String = Objetos.OBJETOS[tipo]["nombre"]
		var antes: int = mundo.mochila.cantidad(nombre)
		if antes <= 0:
			continue
		habia = true
		mundo.consumir(nombre)
		if mundo.mochila.cantidad(nombre) < antes:
			Red.extra.hogar.emitir("equipo/hebilla", mundo.jugador.global_position + Vector3.UP, &"Cuerpo", -10.0, 1.15, 6.0)
			mundo.mostrar_mensaje("From the pouch: %s (%d left)" % [nombre, antes - 1], 2.0)
			return
	mundo.mostrar_mensaje("Nothing in the pouches you need right now" if habia else "The pouches are empty", 2.0)


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("bolsillo") or mundo.jugador == null or mundo.supervivencia.esta_muerto or mundo.coche_actual != null \
			or (mundo.get("movil") != null and mundo.movil.abierto):
		return
	get_viewport().set_input_as_handled()
	sacar_del_bolsillo()


# ---------------------------------------------------------------- agua y recarga

func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0 or mundo.jugador == null or not _cargada:
		return
	_espera = 0.5
	var c := conjunto()
	var arma = mundo.disparos.arma if mundo.disparos else null
	if arma:
		arma.prisa = 1.0 / (float(numeros(c).recarga) * Habilidades.factor("recarga"))
	var mojado: float = mundo.supervivencia.mojado
	var ahora := mojado > (0.4 if empapada else 0.6)
	if ahora != empapada:
		empapada = ahora
		if c.has("espalda") and de(c["espalda"]).has("mojada"):
			if ahora:
				_decir("%s is soaked: it holds less until it dries." % Objetos.OBJETOS[c["espalda"]]["nombre"], 2.5)
			_limites()
	if mojado > 0.5 and c.has("pecho") and de(c["pecho"]).get("moja", false):
		_gastar(c["pecho"], 0.25)


# ---------------------------------------------------------------- pruebas (menú F2)

func prueba_soltar() -> void:
	var lista: Array = preload("res://datos/objetos_extra/equipo.gd").LISTA.keys()
	for i in lista.size():
		var a := TAU * i / lista.size()
		mundo._crear_objeto(lista[i], mundo.jugador.global_position + Vector3(cos(a), 0, sin(a)) * 2.2, 1)


func prueba_golpe() -> void:
	mundo.jugador_herido(20.0, mundo.jugador.global_position + Vector3(0, 0, 1), "golpe")

extends Node
## EL TRAJE DE LA PLANTA (30/12/2026): cuenta las siete piezas (datos/traje_nuclear.gd), avisa al encontrar cada una
## y dice cuál falta y dónde buscarla. Es hijo del módulo planta. Interruptor: Fisica "traje_nuclear".

const Datos = preload("res://datos/traje_nuclear.gd")

var planta: Node
var vistas := {}  # tipo -> true: las que ya se tuvieron alguna vez (para avisar una sola vez)
var _espera := 2.0


static func prendido() -> bool:
	return Fisica.on("traje_nuclear")


func total() -> int:
	return Datos.PIEZAS.size()


func tiene(tipo: String) -> bool:
	return planta.mundo.mochila.cantidad(planta.mundo.OBJETOS[tipo].nombre) > 0


## El dosímetro va en el bolsillo: con tenerlo alcanza. Sin el módulo de la ropa, tener la pieza es llevarla.
func puesto(tipo: String) -> bool:
	if tipo == "contador" or planta.mundo.modulo("frio") == null:
		return tiene(tipo)
	return planta._llevo(tipo)


func completo() -> bool:
	return Datos.PIEZAS.all(func(p): return puesto(p.tipo))


func cuantas() -> int:
	return Datos.PIEZAS.filter(func(p): return tiene(p.tipo)).size()


func faltan() -> Array:
	return Datos.PIEZAS.filter(func(p): return not tiene(p.tipo))


func sin_poner() -> Array:
	return Datos.PIEZAS.filter(func(p): return tiene(p.tipo) and not puesto(p.tipo))


static func nombres(piezas: Array) -> String:
	return ", ".join(piezas.map(func(p): return p.corto))


## Dónde buscar la siguiente ("" = ya están todas).
func pista() -> String:
	var f := faltan()
	return "" if f.is_empty() else "Next, the %s: %s." % [f[0].corto, f[0].pista]


func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 1.0
	if not prendido() or planta.mundo.jugador == null or planta.ganada:
		return
	var nuevas: Array = Datos.PIEZAS.filter(func(p): return not vistas.has(p.tipo) and tiene(p.tipo))
	if nuevas.is_empty():
		return
	for p in nuevas:
		vistas[p.tipo] = true
	var texto := "PLANT SUIT  %d/%d  ·  %s\n" % [cuantas(), total(), nombres(nuevas)]
	if faltan().is_empty():
		texto += "That is all of it. Put it on, arm yourself to the teeth, and go to work."
	else:
		texto += "The Plant will not let you live without all of it. " + pista()
	planta.mundo.mostrar_mensaje(texto, 8.0, "bien")

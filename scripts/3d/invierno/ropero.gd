extends Node
## ROPERO (MS-06): la ropa que te pones y te sacas durante la partida.
## La prenda no se gasta: sigue en la mochila. Si la tiras, te la sacas. Debajo queda lo que eligió quien juega.
## Lo puesto se escribe en Ajustes.personaje (así lo ven el muñeco, los brazos, el retrato y los demás), y al salir
## de la partida se devuelve lo de antes.

const Datos = preload("res://datos/invierno.gd")
const Objetos = preload("res://datos/objetos.gd")
const LUGARES_ROPA := ["sombrero", "torso", "piernas", "pies", "cuello", "manos"]

var mundo: Node3D
var _puesto := {}  # lugar -> {"tipo", "op", "antes": {claves de la receta}}
var _espera := 0.0


func abrigo() -> float:
	return Datos.abrigo_de(Personajes.Receta.para_armar(Ajustes.personaje))


func guardar() -> Dictionary:
	return _puesto.duplicate(true)


## La partida guardada ya trae el personaje vestido (d["personaje"]): aquí solo se recuerda qué es prestado.
func cargar(d: Dictionary) -> void:
	_puesto = {}
	for lugar in d:
		if lugar in LUGARES_ROPA and Objetos.OBJETOS.has(d[lugar].get("tipo", "")):
			_puesto[lugar] = d[lugar].duplicate(true)
	for lugar in _puesto:
		if Ajustes.personaje.get(lugar, "") != _puesto[lugar]["op"]:
			_escribir(lugar)
	_verbos()


## Ponerse, cambiar (las orejeras) o sacarse la prenda. Nunca se gasta: devuelve siempre false.
func usar(tipo: String, datos: Dictionary) -> bool:
	if not datos.has("prenda") or mundo.jugador.muerto:
		return false
	var lugar: String = datos["prenda"][0]
	var nombre: String = datos["nombre"]
	var p: Dictionary = _puesto.get(lugar, {})
	if p.get("tipo", "") == tipo:
		if datos.has("luego") and p["op"] != datos["luego"]:
			p["op"] = datos["luego"]
			_escribir(lugar)
			_avisar("Flaps down. You can't hear the speeches as well.")
		else:
			_sacar(lugar)
			_avisar("Took off: " + nombre)
	else:
		if not p.is_empty():
			_sacar(lugar)
		var antes := {}
		for clave in [lugar, "color_" + lugar, "color2_" + lugar, "color3_" + lugar]:
			antes[clave] = Ajustes.personaje.get(clave)
		_puesto[lugar] = {"tipo": tipo, "op": datos["prenda"][1], "antes": antes}
		_escribir(lugar)
		var grados := float(Datos.ABRIGA.get("%s_%s" % [lugar, datos["prenda"][1]], 0.0))
		_avisar("Wearing: %s  (+%d° warmth)" % [nombre, roundi(grados)] if grados > 0.0
			else "Wearing: %s. Warmth: none. Dignity: none." % nombre)
	_vestir()
	return false


func _avisar(texto: String) -> void:
	if mundo.ventana_inventario and mundo.ventana_inventario.visible:
		mundo.ventana_inventario.mostrar_nota(texto)
	else:
		mundo.mostrar_mensaje(texto, 2.0)


func _escribir(lugar: String) -> void:
	var p: Dictionary = _puesto[lugar]
	var datos: Dictionary = Objetos.OBJETOS[p["tipo"]]
	var r: Dictionary = Personajes.Receta.desde_vieja(Ajustes.personaje).duplicate(true)
	r[lugar] = p["op"]
	for n in ["2", "3"]:
		r.erase("color%s_%s" % [n, lugar])
	if datos["color_prenda"] != "":
		r["color_" + lugar] = datos["color_prenda"]
	else:
		r.erase("color_" + lugar)
	Ajustes.personaje = r


func _sacar(lugar: String) -> void:
	_devolver(lugar)
	_puesto.erase(lugar)


func _devolver(lugar: String) -> void:
	var r: Dictionary = Ajustes.personaje.duplicate(true)
	var antes: Dictionary = _puesto[lugar]["antes"]
	for clave in antes:
		if antes[clave] == null:
			r.erase(clave)
		else:
			r[clave] = antes[clave]
	Ajustes.personaje = r


func _vestir() -> void:
	_verbos()
	mundo.jugador.rehacer_muneco()
	if mundo.manos_fp_nuevas:
		mundo.manos_fp_nuevas.vestir(Personajes.aspecto_fp(Ajustes.personaje))
	if mundo.modulo("vicios"):
		mundo.modulo("vicios").vestir(Personajes.aspecto_fp(Ajustes.personaje))
	SonidoVivo.emitir("invierno/ropa", mundo.jugador.global_position + Vector3.UP, &"Cuerpo", -8.0, 1.0, 8.0)
	Red.cambio_de_ropa()


## En el inventario: "Wear", "Flaps down" o "Take off".
func _verbos() -> void:
	for tipo in Objetos.OBJETOS:
		var datos: Dictionary = Objetos.OBJETOS[tipo]
		if not datos.has("prenda"):
			continue
		var p: Dictionary = _puesto.get(datos["prenda"][0], {})
		var verbo := "Wear"
		if p.get("tipo", "") == tipo:
			verbo = "Flaps down" if datos.has("luego") and p["op"] != datos["luego"] else "Take off"
		datos["verbo"] = verbo


## Lo que ya no está en la mochila (tirado, robado por el recaudador...) deja de estar puesto.
func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0 or _puesto.is_empty() or mundo.jugador == null:
		return
	_espera = 0.5
	var cambio := false
	for lugar in _puesto.keys():
		if mundo.mochila.cantidad(Objetos.OBJETOS[_puesto[lugar]["tipo"]]["nombre"]) <= 0:
			_sacar(lugar)
			cambio = true
	if cambio:
		_vestir()


func _exit_tree() -> void:
	for lugar in _puesto:
		_devolver(lugar)
	_puesto = {}
	_verbos()

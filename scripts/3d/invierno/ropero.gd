extends Node
## ROPERO (MS-06): la ropa que te pones y te sacas durante la partida.
## La prenda no se gasta: sigue en la mochila. Si la tiras, te la sacas. Debajo queda lo que eligió quien juega.
## Lo puesto se escribe en Ajustes.personaje (así lo ven el muñeco, los brazos, el retrato y los demás), y al salir
## de la partida se devuelve lo de antes.
## ROPA PROPIA (inventario nuevo): lo que trae puesto el personaje del creador también es prenda (datos/objetos_extra/
## ropa_propia.gd): está en la mochila, se saca, se tira y se vuelve a poner con SUS colores. Debajo queda la ropa interior.

const Datos = preload("res://datos/invierno.gd")
const Objetos = preload("res://datos/objetos.gd")
const LUGARES_ROPA := ["sombrero", "torso", "piernas", "pies", "cuello", "manos", "espalda", "pecho", "cintura", "lentes"]
## "lugar_opción" del creador -> objeto de la mochila
const PROPIA := {
	"torso_remera": "remera", "torso_musculosa": "camiseta", "torso_camisa": "camisa", "torso_deportiva": "campera",
	"torso_telogreika": "telogreika", "torso_tapado": "tapado", "torso_piel": "tapado_piel",
	"piernas_short": "short", "piernas_jean": "jean", "piernas_jogging": "jogging", "piernas_acolchado": "acolchado",
	"pies_zapatillas": "zapatillas", "pies_botas": "botas", "pies_valenki": "valenki", "pies_ojotas": "medias_ojotas",
	"sombrero_gorra": "gorra", "sombrero_gorro": "gorro_lana", "sombrero_ushanka": "ushanka",
	"sombrero_ushanka_abajo": "ushanka", "sombrero_pasamontanas": "pasamontanas", "cuello_bufanda": "bufanda",
	"manos_guantes": "guantes", "manos_mitones": "mitones", "lentes_redondos": "lentes_redondos", "lentes_cuadrados": "lentes_cuadrados",
}
## Lo que queda al sacarse todo: camiseta de tirantes, calzoncillo largo de lunares y descalzo. Nunca en cueros.
const INTERIOR := {
	"torso": {"torso": "musculosa", "color_torso": "#ded7c6"},
	"piernas": {"piernas": "short", "color_piernas": "#d8cdb4", "dibujo_piernas": "lunares", "color2_piernas": "#a8261c"},
}

var mundo: Node3D
var _puesto := {}  # lugar -> {"tipo", "op", "antes": {claves de la receta}}
var _espera := 0.0
var _fondo := {}  # la mochila con la que se creó el personaje: en la partida la espalda la manda el equipo
var _suena := "invierno/ropa"
var _callado := false
var _propias := {}  # tipo -> claves de la receta con las que el creador vistió esa prenda (color, estampa, dibujo)
var _creador := {}  # la ropa con la que se creó el personaje, para devolverla al salir de la partida


func _ready() -> void:
	_vestir_de_lo_suyo.call_deferred()


## Las claves de la receta que son de ese lugar.
static func claves(lugar: String) -> Array:
	var c := [lugar, "color_" + lugar, "color2_" + lugar, "color3_" + lugar]
	if lugar in ["torso", "piernas"]:
		c.append("dibujo_" + lugar)
	if lugar == "torso":
		c.append("estampa")
	return c


static func _copiar(de: Dictionary, lugar: String) -> Dictionary:
	var d := {}
	for clave in claves(lugar):
		d[clave] = de.get(clave)
	return d


static func _interior(lugar: String) -> Dictionary:
	var d := {}
	for clave in claves(lugar):
		d[clave] = INTERIOR.get(lugar, {}).get(clave, "" if clave in [lugar, "estampa", "dibujo_" + lugar] else null)
	return d


## Partida nueva o guardada antes de esto: la ropa del creador pasa a ser prendas de la mochila, ya puestas.
## El aspecto no cambia (no se rehace el muñeco): solo se anota qué es de quién.
func _vestir_de_lo_suyo() -> void:
	if not _creador.is_empty() or not Fisica.on("inventario_nuevo") or not Personajes.nuevos() or mundo.jugador == null:
		return
	var r: Dictionary = Personajes.Receta.desde_vieja(Ajustes.personaje)
	for lugar in ["torso", "piernas", "pies", "sombrero", "cuello", "manos", "lentes"]:
		var suyo := _copiar(r, lugar)
		if _puesto.has(lugar):   # lleva algo encontrado: lo suyo estaba debajo
			suyo.merge(_puesto[lugar]["antes"], true)
		for clave in suyo:
			_creador[clave] = suyo[clave]
		var op := String(suyo[lugar]) if suyo[lugar] != null else ""
		var tipo: String = PROPIA.get("%s_%s" % [lugar, op], "")
		if tipo != "":
			var nombre: String = Objetos.OBJETOS[tipo]["nombre"]
			mundo.mochila.contenido[nombre] = mundo.mochila.cantidad(nombre) + 1
			_propias[tipo] = suyo
		elif op != "":
			continue   # sin prenda para eso: se queda como estaba
		if _puesto.has(lugar):
			_puesto[lugar]["antes"] = _interior(lugar)
		elif tipo != "":
			_puesto[lugar] = {"tipo": tipo, "op": op, "antes": _interior(lugar)}
	_verbos()
	mundo.mochila.cambiada.emit()


## De qué color sale esa prenda puesta (null = el de fábrica).
func color_de(tipo: String) -> Variant:
	var datos: Dictionary = Objetos.OBJETOS[tipo]
	var suyo = _propias.get(tipo, {}).get("color_" + String(datos["prenda"][0]))
	return suyo if suyo != null else (datos["color_prenda"] if datos["color_prenda"] != "" else null)


func abrigo() -> float:
	return Datos.abrigo_de(Personajes.Receta.para_armar(Ajustes.personaje))


func guardar() -> Dictionary:
	var d := _puesto.duplicate(true)
	d["_fondo"] = _fondo.duplicate()
	d["_propias"] = _propias.duplicate(true)
	d["_creador"] = _creador.duplicate()
	var ventana: Node = mundo.ventana_inventario
	if ventana and ventana.has_method("guardar"):
		d["_armas"] = ventana.guardar()
	return d


## La partida guardada ya trae el personaje vestido (d["personaje"]): aquí solo se recuerda qué es prestado.
func cargar(d: Dictionary) -> void:
	_puesto = {}
	_fondo = d.get("_fondo", {}).duplicate()
	_propias = d.get("_propias", {}).duplicate(true)
	_creador = d.get("_creador", {}).duplicate()
	if mundo.ventana_inventario and mundo.ventana_inventario.has_method("cargar"):
		mundo.ventana_inventario.cargar(d.get("_armas", {}))
	for lugar in d:
		if lugar in LUGARES_ROPA and Objetos.OBJETOS.has(d[lugar].get("tipo", "")):
			_puesto[lugar] = d[lugar].duplicate(true)
	for lugar in _puesto:
		if Ajustes.personaje.get(lugar, "") != _puesto[lugar]["op"]:
			_escribir(lugar)
	_verbos()


## Qué llevas puesto en ese lugar (clave de OBJETOS), o "" si nada tuyo.
func puesto(lugar: String) -> String:
	return _puesto.get(lugar, {}).get("tipo", "")


## La espalda pasa a depender del equipo: se guarda la del personaje y se deja vacía.
func vaciar_espalda() -> void:
	if not _fondo.is_empty():
		return
	for clave in ["espalda", "color_espalda", "color2_espalda", "color3_espalda"]:
		_fondo[clave] = Ajustes.personaje.get(clave)
	var r: Dictionary = Personajes.Receta.desde_vieja(Ajustes.personaje).duplicate(true)
	r["espalda"] = ""
	Ajustes.personaje = r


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
		if lugar == "espalda":
			vaciar_espalda()
		var antes := _copiar(Ajustes.personaje, lugar)
		_puesto[lugar] = {"tipo": tipo, "op": datos["prenda"][1], "antes": antes}
		_escribir(lugar)
		var grados := float(Datos.ABRIGA.get("%s_%s" % [lugar, datos["prenda"][1]], 0.0))
		_avisar(datos["equipo"]["frase"] if datos.has("equipo") else "Wearing: %s  (+%d° warmth)" % [nombre, roundi(grados)] if grados > 0.0
			else "Wearing: %s. Warmth: none. Dignity: none." % nombre)
	_suena = "equipo/" + String(datos["equipo"]["suena"]) if datos.has("equipo") else "invierno/ropa"
	_vestir()
	return false


## Sin avisos ni ruido (lo que ya llevas puesto al empezar).
func usar_callado(tipo: String) -> void:
	_callado = true
	usar(tipo, Objetos.OBJETOS[tipo])
	_callado = false


## Se ha roto: fuera, aunque te quede otra igual en la mochila.
func quitar_roto(lugar: String) -> void:
	if _puesto.has(lugar):
		_sacar(lugar)
		_vestir()


func _avisar(texto: String) -> void:
	if _callado:
		return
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
	if not _creador.is_empty():   # la estampa y el dibujo son de la remera, no del pecho
		for clave in ["estampa", "dibujo_torso"] if lugar == "torso" else (["dibujo_piernas"] if lugar == "piernas" else []):
			r[clave] = ""
	if _propias.has(p["tipo"]):   # la suya, tal como la eligió
		for clave in _propias[p["tipo"]]:
			if clave == lugar:
				continue
			if _propias[p["tipo"]][clave] == null:
				r.erase(clave)
			else:
				r[clave] = _propias[p["tipo"]][clave]
	elif datos["color_prenda"] != "":
		r["color_" + lugar] = datos["color_prenda"]
	elif p["tipo"] == "mochila_vieja" and _fondo.get("color_espalda") != null:
		r["color_espalda"] = _fondo["color_espalda"]  # la mochila de siempre, del color que eligió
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
	if mundo.arsenal:
		mundo.arsenal.vestir(Personajes.aspecto_fp(Ajustes.personaje))
	if mundo.modulo("vicios"):
		mundo.modulo("vicios").vestir(Personajes.aspecto_fp(Ajustes.personaje))
	if not _callado:
		Red.extra.hogar.emitir(_suena, mundo.jugador.global_position + Vector3.UP, &"Cuerpo", -8.0, 1.0, 8.0)
	_suena = "invierno/ropa"
	Red.cambio_de_ropa()
	if mundo.modulo("equipo"):
		mundo.modulo("equipo").al_cambiar()


## En el inventario: "Wear", "Flaps down" o "Take off".
func _verbos() -> void:
	mundo.mochila.puestos.clear()
	var ventana: Node = mundo.ventana_inventario
	if ventana and ventana.has_method("puestos_de_armas"):   # las armas colgadas de sus ranuras tampoco ocupan hueco
		mundo.mochila.puestos.merge(ventana.puestos_de_armas())
	for lugar in _puesto:  # lo puesto no ocupa hueco, y la mochila puesta no se pesa a sí misma
		mundo.mochila.puestos[Objetos.OBJETOS[_puesto[lugar]["tipo"]]["nombre"]] = 0.0 if lugar == "espalda" else 1.0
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
	if not _creador.is_empty():
		var suyo: Dictionary = Ajustes.personaje.duplicate(true)
		for clave in _creador:
			if _creador[clave] == null:
				suyo.erase(clave)
			else:
				suyo[clave] = _creador[clave]
		Ajustes.personaje = suyo
		_creador = {}
	if not _fondo.is_empty():
		var r: Dictionary = Ajustes.personaje.duplicate(true)
		for clave in _fondo:
			if _fondo[clave] == null:
				r.erase(clave)
			else:
				r[clave] = _fondo[clave]
		Ajustes.personaje = r
		_fondo = {}
	_verbos()

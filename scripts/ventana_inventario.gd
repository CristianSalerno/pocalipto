extends CanvasLayer
## EL INVENTARIO (fachada). El mundo habla solo con este nodo: aquí están las señales y funciones de siempre, y por
## debajo se abre la ventana NUEVA (scripts/hud/inventario/ventana_nueva.gd: personaje en vivo, pestañas y ranuras)
## o la VIEJA (scripts/hud/inventario/ventana_vieja.gd), según el interruptor "inventario_nuevo" (menú F2).
##
## También guarda qué arma va en cada RANURA (principal, secundaria, corta y golpe). Las cuatro armas del Partido
## (SIEMPRE) están siempre en la mochila, no pesan ni ocupan hueco y no se pueden tirar: son propiedad del Estado.

signal objeto_pulsado(nombre: String)  # usar, ponerse, sacar... (lo resuelve mundo_3d.consumir)
signal objeto_soltado(nombre: String)  # tirar una unidad al suelo
signal receta_pulsada(indice: int)     # fabricar
signal ranuras_cambiadas

const Vieja := preload("res://scripts/hud/inventario/ventana_vieja.gd")
const Nueva := preload("res://scripts/hud/inventario/ventana_nueva.gd")
const Objetos := preload("res://datos/objetos.gd")
const DatosRecetas := preload("res://datos/recetas.gd")
const Armas := preload("res://datos/armas.gd")
const SIEMPRE := ["pistola", "asalto", "doscanos", "cerrojo"]
const RANURAS := ["principal", "secundaria", "corta", "golpe"]
const DE_SERIE := {"principal": "asalto", "secundaria": "doscanos", "corta": "pistola", "golpe": ""}
const PALA := "p"  # la pala no es un arma de datos/armas.gd: es el objeto "p"

var mochila: Node
var abierta := false
var cerca_de_mesa := false:
	set(v):
		cerca_de_mesa = v
		_pasar("cerca_de_mesa", v)
var lleva_pistola := false:
	set(v):
		lleva_pistola = v
		_pasar("lleva_pistola", v)
var nota_de := Callable():  # tiendas.gd: (tipo) -> "goes off in 5 h" o "" (lo fresco)
	set(v):
		nota_de = v
		_pasar("nota_de", v)
var fotograma_abierta := -1
var ranuras: Dictionary = DE_SERIE.duplicate()

var _supervivencia: Node
var _nueva: CanvasLayer
var _vieja: CanvasLayer
var _la: CanvasLayer  # la que manda ahora


func _ready() -> void:
	visible = false
	visibility_changed.connect(_al_cambiar_visible)


func configurar(p_mochila: Node, p_supervivencia: Node = null) -> void:
	mochila = p_mochila
	_supervivencia = p_supervivencia
	_preparar.call_deferred()


## Con el mundo ya montado: se crea la ventana que toque (y el muñeco del visor, para que abrir no dé tirón).
func _preparar() -> void:
	Fisica.cambiada.connect(func(clave, _v): if clave == "inventario_nuevo" and not abierta: _elegir())
	_elegir()


func _elegir() -> void:
	var nueva := Fisica.on("inventario_nuevo")
	var va := _nueva if nueva else _vieja
	if va == null:
		va = CanvasLayer.new()
		va.set_script(Nueva if nueva else Vieja)
		if nueva:
			_nueva = va
			va.fachada = self
		else:
			_vieja = va
		get_parent().add_child(va)
		va.configurar(mochila, _supervivencia)
		va.objeto_pulsado.connect(func(n): objeto_pulsado.emit(n))
		va.objeto_soltado.connect(tirar)
		va.receta_pulsada.connect(func(i): receta_pulsada.emit(i))
	_la = va
	for clave in ["cerca_de_mesa", "lleva_pistola", "nota_de"]:
		_la.set(clave, get(clave))
	asegurar_armas()


func _pasar(clave: String, valor: Variant) -> void:
	if _la:
		_la.set(clave, valor)


func alternar() -> void:
	if _la == null:
		_elegir()
	if not abierta:
		asegurar_armas()
	abierta = not abierta
	fotograma_abierta = Engine.get_process_frames()
	if _la.abierta != abierta:
		_la.alternar()
	visible = abierta


## Las herramientas de fotos esconden la ventana poniendo "visible".
func _al_cambiar_visible() -> void:
	if _la:
		_la.visible = visible and abierta


func mostrar_nota(texto: String) -> void:
	if _la:
		_la.mostrar_nota(texto)


func actualizar() -> void:
	if _la and abierta:
		_la.actualizar()


func elegir_receta(indice: int) -> void:
	if _la:
		_la.elegir_receta(indice)


func elegir_receta_de_mesa() -> void:
	if _la:
		_la.elegir_receta_de_mesa()


func falta_mesa(indice: int) -> bool:
	return DatosRecetas.RECETAS[indice].get("mesa", false) and not cerca_de_mesa and not mochila.infinito


func faltan_para(indice: int) -> Dictionary:
	var faltan := {}
	var ingredientes: Dictionary = DatosRecetas.RECETAS[indice]["ingredientes"]
	for tipo in ingredientes:
		var tengo: int = mochila.cantidad(Objetos.OBJETOS[tipo]["nombre"])
		if tengo < ingredientes[tipo]:
			faltan[tipo] = ingredientes[tipo] - tengo
	return faltan


func tirar(nombre: String) -> void:
	if Fisica.on("inventario_nuevo") and mochila.tipo_de(nombre) in SIEMPRE:
		mostrar_nota("State property. It cannot be dropped, comrade. Only you can.")
		return
	objeto_soltado.emit(nombre)


# ---------------------------------------------------------------- armas y ranuras

func _mundo() -> Node:
	return get_parent()


## Las cuatro del Partido, siempre a mano (las que ya existan como objeto en esta versión).
func asegurar_armas() -> void:
	if mochila == null or not Fisica.on("inventario_nuevo"):
		return
	var cambio := false
	for tipo in SIEMPRE:
		if Objetos.OBJETOS.has(tipo) and mochila.cantidad(Objetos.OBJETOS[tipo]["nombre"]) <= 0:
			mochila.contenido[Objetos.OBJETOS[tipo]["nombre"]] = 1
			cambio = true
	_repasar()
	if cambio:
		mochila.cambiada.emit()


func tiene(clave: String) -> bool:
	if clave == "pistola":
		return true
	return Objetos.OBJETOS.has(clave) and mochila.cantidad(Objetos.OBJETOS[clave]["nombre"]) > 0


static func nombre_de(clave: String) -> String:
	if Objetos.OBJETOS.has(clave):
		return Objetos.OBJETOS[clave]["nombre"]
	return Armas.de(clave).get("nombre", clave)


## Todas las armas que llevas, las del Partido primero.
func mis_armas() -> Array:
	var lista := SIEMPRE.filter(func(c): return tiene(c))
	for clave in Armas.ARMAS.keys() + Armas.GOLPE.keys() + Armas.TIRAR.keys():
		if clave != "hozymartillo" and clave not in lista and tiene(clave):
			lista.append(clave)
	if tiene(PALA):
		lista.append(PALA)
	return lista


## ¿En qué ranuras entra?
static func ranuras_de(clave: String) -> Array:
	if clave == PALA or Armas.GOLPE.has(clave):
		return ["golpe"]
	if Armas.es_fuego(clave):
		return ["principal", "secundaria"] if Armas.dos_manos(clave) else ["corta"]
	return []


func ranura_de(clave: String) -> String:
	for r in RANURAS:
		if ranuras[r] == clave:
			return r
	return ""


## Cuelga un arma de su ranura ("" = la que le toque: la libre, o la primera). Si ya estaba en otra, se cambian.
func colgar(clave: String, ranura := "") -> bool:
	var valen := ranuras_de(clave)
	if valen.is_empty() or not tiene(clave):
		return false
	if ranura == "":
		var libres := valen.filter(func(r): return ranuras[r] == "")
		ranura = libres[0] if not libres.is_empty() else valen[0]
	if ranura not in valen:
		return false
	var estaba := ranura_de(clave)
	var habia: String = ranuras[ranura]
	if estaba != "" and estaba != ranura:
		ranuras[estaba] = habia
	elif habia != "" and habia != clave and en_mano() == habia:
		guardar_arma()
	ranuras[ranura] = clave
	_repasar()
	ranuras_cambiadas.emit()
	return true


func descolgar(ranura: String) -> void:
	var clave: String = ranuras[ranura]
	if clave == "":
		return
	if en_mano() == clave:
		guardar_arma()
	ranuras[ranura] = ""
	_repasar()
	ranuras_cambiadas.emit()


## Lo que lleva en la mano: clave de datos/armas.gd, PALA o "".
func en_mano() -> String:
	var m := _mundo()
	if m.get("arsenal") and m.arsenal.en_mano != "":
		return m.arsenal.en_mano
	if m.get("lleva_pala"):
		return PALA
	return "pistola" if m.get("lleva_pistola") else ""


func empunar(clave: String) -> void:
	if clave == en_mano() or not tiene(clave):
		return
	var m := _mundo()
	match clave:
		"pistola":
			m.arsenal.guardar_arma(true)
			if not m.lleva_pistola:
				m.alternar_pistola()
		PALA:
			m.arsenal.guardar_arma(true)
			if not m.lleva_pala:
				m.alternar_pala()
		_:
			m.arsenal.equipar(clave)
	ranuras_cambiadas.emit()


func guardar_arma() -> void:
	var m := _mundo()
	match en_mano():
		"":
			return
		"pistola":
			if m.arsenal.en_mano == "pistola":
				m.arsenal.guardar_arma()
			else:
				m.alternar_pistola()
		PALA:
			m.alternar_pala()
		_:
			m.arsenal.guardar_arma()
	ranuras_cambiadas.emit()


## Para cambiar de arma en la partida (rueda, 8 y R1): manos vacías y luego las ranuras ocupadas, en orden.
func fila_de_armas() -> Array:
	var fila := [""]
	for r in RANURAS:
		if ranuras[r] != "" and tiene(ranuras[r]):
			fila.append("pala" if ranuras[r] == PALA else ranuras[r])
	return fila


## (para ropero.gd) Lo colgado no ocupa hueco; las del Partido, además, no pesan.
func puestos_de_armas() -> Dictionary:
	var d := {}
	if mochila == null or not Fisica.on("inventario_nuevo"):
		return d
	for r in RANURAS:
		if Objetos.OBJETOS.has(ranuras[r]):
			d[Objetos.OBJETOS[ranuras[r]]["nombre"]] = 1.0
	for tipo in SIEMPRE:
		if Objetos.OBJETOS.has(tipo):
			d[Objetos.OBJETOS[tipo]["nombre"]] = 0.0
	return d


## Lo tirado o vendido deja su ranura; la pala entra sola si no hay nada para pegar.
func _repasar() -> void:
	for r in RANURAS:
		if ranuras[r] != "" and not tiene(ranuras[r]):
			ranuras[r] = ""
	if ranuras["golpe"] == "" and tiene(PALA) and not _pala_vista:
		ranuras["golpe"] = PALA
	_pala_vista = tiene(PALA)
	var frio: Node = _mundo().modulo("frio") if _mundo().has_method("modulo") else null
	if frio and frio.get("ropero"):
		frio.ropero._verbos()


var _pala_vista := false


func guardar() -> Dictionary:
	return ranuras.duplicate()


func cargar(d: Dictionary) -> void:
	for r in RANURAS:
		ranuras[r] = String(d.get(r, DE_SERIE[r]))
	_pala_vista = d.has("golpe")
	ranuras_cambiadas.emit()

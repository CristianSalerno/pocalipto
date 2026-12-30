class_name Personajes
extends RefCounted
## La puerta de entrada de todos los muñecos del juego: jugador, retrato, compañeros, supervivientes
## e infectados. Decide si se usan los personajes nuevos (interruptor "personajes_nuevos" en F2) o los
## de siempre, y devuelve el mismo diccionario de articulaciones en los dos casos.
## Quien juega se guarda en Ajustes.personaje como receta (datos/personajes/receta.gd). Si lo guardado es
## de la pantalla vieja, se convierte solo.

const Habilidades = preload("res://datos/habilidades.gd")
const Receta := preload("res://datos/personajes/receta.gd")
const Rasgos := preload("res://datos/personajes/rasgos.gd")
const BAJO_LA_CORONILLA := 0.11   # los ojos están esto por debajo de lo más alto de la cabeza

const FORMAS_INFECTADOS := 40     # infectados distintos en forma y ropa (se comparten las mallas); los colores no se repiten
const FORMAS_RIVALES := 8

static var _rasgos := {}      # los multiplicadores del personaje de quien juega...
static var _por_subir: Array[Dictionary] = []   # recetas preparadas al cargar cuya malla falta subir
static var _rasgos_de := 0    # ...y de qué receta son


static func nuevos() -> bool:
	return Fisica.on("personajes_nuevos")


## ¿Es una receta de los personajes nuevos? (las viejas no dicen un cuerpo de la lista)
static func es_receta(d: Dictionary) -> bool:
	return String(d.get("cuerpo", "")) in Receta.CARA_DE


## El muñeco de quien juega, con todo el detalle.
static func jugador(raiz: Node3D, eleccion: Dictionary, capa: int) -> Dictionary:
	if nuevos():
		return PersonajeDetalle.construir(raiz, Receta.para_armar(eleccion), capa)
	return load("res://scripts/3d/guido_caricatura.gd").new().construir(raiz, capa, _aspecto_viejo(eleccion))


## Un superviviente (en una sola malla). Mismas articulaciones que quien juega.
static func superviviente(raiz: Node3D, receta: Dictionary, capa: int) -> Dictionary:
	return PersonajeBarato.construir(raiz, Receta.para_armar(receta), capa)


## Un infectado: una persona al azar, ya podrida. Con la misma semilla sale siempre el mismo.
static func infectado(raiz: Node3D, semilla: int, radiactivo: bool, capa := 1) -> Dictionary:
	var rig := PersonajeBarato.construir(raiz, receta_infectado(semilla, radiactivo), capa)
	OjosBrillantes.poner(rig, capa)
	return rig


static func receta_infectado(semilla: int, radiactivo := false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + absi(semilla) % FORMAS_INFECTADOS
	var r: Dictionary = Receta.azar(rng)
	rng.seed = semilla
	var colores: Dictionary = Receta.azar(rng)
	for clave in colores:
		if Receta.es_color(clave) or clave in Receta.SOLO_PINTURA:
			r[clave] = colores[clave]
	Receta.colores_abrigo(r, rng)
	r = Receta.para_armar(r)
	var piel: Color = r["piel"]
	piel.v = maxf(piel.v, 0.5)   # (la enfermedad ya oscurece: que no se pierdan los rasgos)
	r["piel"] = piel
	return Zombificar.receta(r, semilla, 1.0, 1.0 if radiactivo else 0.0, 1.0 if Fisica.on("infectados_podridos") else 0.0)


## Una persona de un grupo rival: al azar, con la ropa de los colores del grupo (el pañuelo y el bate los pone rival_3d.gd).
static func receta_rival(semilla: int, grupo: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + absi(semilla) % FORMAS_RIVALES
	var r: Dictionary = Receta.azar(rng)
	rng.seed = semilla
	var colores: Dictionary = Receta.azar(rng)
	for clave in colores:
		if Receta.es_color(clave) or clave in Receta.SOLO_PINTURA:
			r[clave] = colores[clave]
	Receta.colores_abrigo(r, rng)
	r.merge({"lentes": "", "barba": "", "estampa": "", "dibujo_torso": "", "dibujo_piernas": ""}, true)   # la cara va tapada
	r = Receta.para_armar(r)
	var ropa: Color = grupo.get("ropa", Color(0.2, 0.2, 0.2))
	var pantalon: Color = grupo.get("pantalon", Color(0.2, 0.2, 0.2))
	r["color_torso"] = ropa.lightened(rng.randf() * 0.12)   # (gastada, no recién salida de la tienda)
	r["color_piernas"] = pantalon.lightened(rng.randf() * 0.12)
	r["color_sombrero"] = ropa
	return r


## Va armando en otro hilo todo lo que la partida va a necesitar (al empezar a cargar el mundo).
static func preparar_partida() -> void:
	if not nuevos():
		return
	_por_subir.clear()
	PersonajeBarato.precargar()
	TatuajesPersonaje.textura()
	GestosClip.precargar()
	for i in FORMAS_INFECTADOS:
		var forma := receta_infectado(i)
		_preparar(forma)
		if Ajustes.con_ahorro("creacion_fina"):   # los radiactivos: sus brotes dependen de la cara de cada forma
			Brotes.pedir(PersonajeBarato._cuerpo(forma), String(forma.get("cara", "")).get_slice("~", 0))
	for i in FORMAS_RIVALES:
		var rival := receta_rival(i, {})
		_preparar(rival)
		PanueloRival.de_cuerpo(load("res://assets/personajes/cuerpos/%s.res" % rival["cuerpo"]), rival["cara"])
	for c in Receta.CARA_DE:
		Brotes.pedir(load("res://assets/personajes/cuerpos/%s.res" % c), Receta.CARA_DE[c])
	for p in load("res://datos/supervivientes.gd").todos():
		if p.has("receta"):
			_preparar(Receta.para_armar(p["receta"]))


static func _preparar(r: Dictionary) -> void:
	PersonajeBarato.preparar(r)
	_por_subir.append(r)
	if GestosClip.hay():
		GestosClip.medir_panza(PersonajeBarato._cuerpo(r))


## Lo que el hilo no puede hacer (subir la malla a la tarjeta gráfica, el resplandor de los ojos). Lo llama la
## pantalla de carga en cada fotograma hasta que devuelve true. Si no, lo pagaba el primer infectado de cada forma.
static func formas_subidas() -> bool:
	var t0 := Time.get_ticks_msec()
	while not _por_subir.is_empty():
		var r: Dictionary = _por_subir.back()
		if not PersonajeBarato.esta_lista(r):
			return false
		if r.has("zombi"):
			OjosBrillantes._malla(PersonajeBarato._cuerpo(r), PersonajeBarato._cara(r))
		_por_subir.pop_back()
		if Time.get_ticks_msec() - t0 > 12:
			return false
	return Brotes.subidos(12)


## El nodo que tiene las manos con dedos (brazo_der, brazo_izq) debajo de esta raíz, o null.
static func con_manos(raiz: Node) -> Node:
	var n := raiz.get_node_or_null("Personaje")
	return n if n != null else raiz.get_node_or_null("GuidoHD")


## Colores y grosor de los brazos de primera persona: "piel", "camiseta", "complexion".
static func aspecto_fp(eleccion: Dictionary) -> Dictionary:
	if not nuevos():
		return _aspecto_viejo(eleccion)
	var r: Dictionary = Receta.para_armar(eleccion)
	return {"receta": r, "piel": r["piel"], "camiseta": r.get("color_torso", Color("#e0d1b3")),
		"complexion": {"flaco": "delgado", "flaca": "delgado", "gordo": "fuerte", "gorda": "fuerte"}.get(r["cuerpo"], "normal")}


## A qué altura tiene los ojos quien juega (la cámara de primera persona).
static func altura_ojos(eleccion: Dictionary, de_siempre: float) -> float:
	if not nuevos():
		return de_siempre * float(eleccion.get("altura", 1.0))
	var c: CuerpoPersonaje = load("res://assets/personajes/cuerpos/%s.res" % Receta.para_armar(eleccion)["cuerpo"])
	return c.alto - BAJO_LA_CORONILLA


## Ventajas y desventajas de quien juega en este ordenador: multiplicador de "clave" (1.0 = como siempre).
## Las claves están en datos/personajes/rasgos.gd.
static func rasgo(clave: String) -> float:
	var propio: float = Habilidades.factor(clave)  # lo que mejoraste, tu peso y lo que tomaste (HA-01)
	if not Fisica.on("personajes_rasgos") or not nuevos():
		return propio
	var de := hash([Ajustes.personaje, Decreto.activo()])
	if _rasgos.is_empty() or de != _rasgos_de:
		_rasgos_de = de
		_rasgos = Rasgos.numeros(Decreto.igualar(Receta.de_texto(Receta.desde_vieja(Ajustes.personaje))))
	return float(_rasgos.get(clave, 1.0)) * propio


static func _aspecto_viejo(eleccion: Dictionary) -> Dictionary:
	return load("res://datos/personaje.gd").aspecto({} if es_receta(eleccion) else eleccion)

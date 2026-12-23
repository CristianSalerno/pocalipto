class_name Decreto
extends RefCounted
## El decreto que manda en esta partida (Ajustes.decreto) y sus números (datos/campana.gd).
## Con el interruptor "campana" apagado no manda ninguno: todo queda como siempre.
## Online manda el del anfitrión (de_red), también si el invitado tiene el interruptor apagado.

const Datos = preload("res://datos/campana.gd")
const GORDOS := {"flaco": "gordo", "neutro": "gordo", "gordo": "gordo", "flaca": "gorda", "enano": "gorda", "gorda": "gorda"}

static var _numeros := {}
static var _de := ""
static var de_red := ""  # (invitado) el del anfitrión: manda mientras dura su partida y no toca lo elegido aquí


static func activo() -> String:
	if de_red != "":
		return de_red
	return Ajustes.decreto if Fisica.on("campana") else "base"


static func numero(clave: String, defecto: Variant) -> Variant:
	var id := activo()
	if id != _de:
		_de = id
		_numeros = Datos.decreto(id).numeros
		if _numeros.get("suma", false):
			_numeros = {}
			for d in Datos.DECRETOS:
				if not d.numeros.has("suma"):
					_numeros.merge(d.numeros, true)
	return _numeros.get(clave, defecto)


## Se llama una sola vez, antes de armar personajes: qué decreto toca en esta partida.
static func preparar(mundo: Node) -> void:
	de_red = ""
	if Red.es_cliente():
		de_red = String(Red.bienvenida.get("decreto", "base"))
	elif mundo.en_patio():
		Ajustes.decreto = "base"
	elif Ajustes.cargar_partida:
		var modulos: Dictionary = load("res://scripts/partida.gd").cargar().get("modulos", {})
		Ajustes.decreto = String(modulos.get("campana", {}).get("decreto", "base"))


# ---------------------------------------------------------------- progreso (se guarda con los ajustes)

static func abierto(id: String) -> bool:
	var i := Datos.puesto(id)
	return i == 0 or Datos.DECRETOS[i - 1].id in Ajustes.decretos_ganados or id in Ajustes.decretos_ganados


## Has ganado con este decreto. Devuelve el decreto que se abre ({} = ninguno nuevo).
static func ganar(id: String) -> Dictionary:
	var i := Datos.puesto(id)
	var siguiente: Dictionary = Datos.DECRETOS[i + 1] if i + 1 < Datos.DECRETOS.size() else {}
	var nuevo: bool = not siguiente.is_empty() and not abierto(siguiente.id)
	if not id in Ajustes.decretos_ganados:
		Ajustes.decretos_ganados.append(id)
		Ajustes.guardar()
	return siguiente if nuevo else {}


# ---------------------------------------------------------------- efectos

## Decreto de la Igualdad: la receta de cualquiera, con cuerpo gordo y la cara que le va.
static func igualar(r: Dictionary) -> Dictionary:
	if not numero("igualdad", false) or not GORDOS.has(r.get("cuerpo", "")) or r.cuerpo in ["gordo", "gorda"]:
		return r
	r.cuerpo = GORDOS[r.cuerpo]
	r.cara = load("res://datos/personajes/receta.gd").CARA_DE[r.cuerpo]
	return r


## Turno Estajanovista: más rápidos, pero nunca tanto como quien juega corriendo
## (el tope cuenta el ritmo y el paso de cada infectado, que llegan a sumar un 10 %).
static func apurar(velocidad: float) -> float:
	var mas: float = numero("prisa", 1.0)
	if mas <= 1.0:
		return velocidad
	return minf(velocidad * mas, maxf(velocidad, 5.0 * Personajes.rasgo("correr") * 0.94 / 1.1))


## Raciones: la suerte de encontrar algo al registrar.
static func suerte(tipo: String, probabilidad: float) -> float:
	return probabilidad * float(numero("vodka" if tipo == "vodka" else "botin", 1.0))


static func invierno() -> bool:
	return float(numero("nieve", 0.0)) > 0.0

class_name RecetaPersonaje
extends RefCounted
## La "receta" de un personaje: un diccionario simple que dice qué cuerpo, cara, pelo, ropa y colores lleva.
## En texto (colores "#rrggbb") sirve para JSON, partidas guardadas y online; para_armar() la deja lista
## para PersonajeDetalle / PersonajeBarato (colores como Color).

const Nombres = preload("res://datos/personajes/nombres.gd")
const Catalogo := preload("res://datos/personajes/catalogo.gd")
const LUGARES := ["cuerpo", "cara", "pelo", "cejas", "barba", "lentes", "sombrero", "torso", "estampa", "piernas", "pies", "espalda", "cuello", "manos", "pecho", "cintura",
	"dibujo_torso", "dibujo_piernas", "nariz", "orejas", "menton", "boca", "forma_ojos", "cachetes", "marca", "tatuaje", "lugar_tatuaje"]
## Lo que cambia el dibujo pero no la malla: un infectado puede cambiarlo sin gastar otra forma
const SOLO_PINTURA := ["dibujo_torso", "dibujo_piernas", "marca", "tatuaje", "lugar_tatuaje"]
## La cara con la que se pintó cada cuerpo
const CARA_DE := {"neutro": "comun", "gordo": "redonda", "flaco": "huesuda", "gorda": "pera", "flaca": "caballo", "enano": "frentudo"}

## Personas con gracia: cada una elige entre pocas cosas que pegan entre sí. Lo que falta sale al azar.
const TIPOS := [
	{"cuerpo": ["gordo", "gorda", "neutro"], "pelo": ["rulos", "corto"], "lentes": ["redondos", "cuadrados"], "torso": ["remera"], "estampa": true,
		"piernas": ["short", "jogging"], "pies": ["zapatillas"], "espalda": ["mochila", ""], "barba": ["", "chiva"]},   # dueño de tienda de cómics
	{"cuerpo": ["flaco", "neutro"], "pelo": ["melena"], "barba": ["chiva", "bigote", "barba"], "torso": ["remera", "musculosa"], "estampa": true, "piernas": ["jean"],
		"pies": ["botas"], "colores": ["#2f3036", "#2a2b30", "#202022"]},   # metalero
	{"cuerpo": ["neutro", "gordo", "flaco"], "pelo": ["costados"], "barba": ["bigote"], "lentes": ["cuadrados", ""], "torso": ["camisa"], "piernas": ["jean", "short"],
		"pies": ["zapatillas"], "colores": ["#e0d1b3", "#5c4a36", "#61534c"], "viejo": true},   # contador divorciado
	{"cuerpo": ["gordo", "enano"], "pelo": ["", "rapado"], "barba": ["bigote", "barba"], "torso": ["musculosa"], "piernas": ["short", "jogging"], "pies": ["botas"],
		"sombrero": ["gorra", ""], "colores": ["#f2f0ea", "#424653", "#61534c"]},   # "yo antes levantaba pesas"
	{"cuerpo": ["flaca", "gorda"], "pelo": ["coleta", "rulos"], "lentes": ["redondos", ""], "torso": ["camisa", "remera"], "piernas": ["jean", "jogging"],
		"pies": ["zapatillas", "botas"], "barba": [""]},   # bibliotecaria con malas noticias
	{"cuerpo": ["flaca", "flaco", "enano"], "pelo": ["corto", "coleta"], "torso": ["musculosa"], "piernas": ["short"], "pies": ["zapatillas"], "barba": [""],
		"colores": ["#d97a3a", "#2b3d5c", "#e8e4dc"]},   # corría maratones (una vez)
	{"cuerpo": ["neutro", "flaco", "gorda", "enano"], "sombrero": ["gorro"], "torso": ["camisa", "remera"], "piernas": ["jogging", "jean"], "pies": ["botas"],
		"espalda": ["mochila"], "barba": ["barba", "", "chiva"]},   # campista que nunca acampó
]
## [torso, piernas, pies] que quedan bien juntos
const CONJUNTOS := [["#e0d1b3", "#424653", "#61534c"], ["#8c2f2a", "#2b3d5c", "#e8e4dc"], ["#2f5a8c", "#8a7d68", "#61534c"], ["#3f6b3c", "#5c4a36", "#202022"],
	["#c9a33a", "#2b3d5c", "#8c2f2a"], ["#7a4c8c", "#2a2b30", "#e8e4dc"], ["#f2f0ea", "#3d5a3a", "#202022"], ["#d98a9c", "#8f98a3", "#e8e4dc"],
	["#d97a3a", "#5c4a36", "#61534c"], ["#2f3036", "#6b2f2f", "#202022"]]


static func inicial() -> Dictionary:
	return {
		"nombre": "Guzman Barbato", "cuerpo": "gordo", "cara": "redonda", "piel": "#dba178", "ojos": "#4d301a",
		"pelo": "rulos", "color_pelo": "#302321", "cejas": "gruesas", "barba": "", "color_barba": "#302321",
		"lentes": "redondos", "color_lentes": "#1a1a1c", "sombrero": "", "color_sombrero": "#8c2f2a",
		"torso": "remera", "color_torso": "#e0d1b3", "estampa": "critical",
		"piernas": "short", "color_piernas": "#424653", "pies": "zapatillas", "color_pies": "#61534c",
		"espalda": "mochila", "color_espalda": "#4a5a3c",
		"pecho": "", "cintura": "",
		"cuello": "", "color_cuello": "#a8261c", "manos": "", "color_manos": "#2f3036",
		"dibujo_torso": "", "dibujo_piernas": "", "nariz": "", "orejas": "", "menton": "", "boca": "", "forma_ojos": "", "cachetes": "",
		"marca": "", "tatuaje": "", "lugar_tatuaje": "antebrazo_izq",
	}


## Un personaje al azar, creíble y con gracia. Con la misma semilla en rng sale siempre el mismo.
## Los ids salen de la lista completa (no de lo que haya en disco): así una semilla da lo mismo siempre.
static func azar(rng: RandomNumberGenerator) -> Dictionary:
	var r := inicial()
	r.erase("nombre")
	var tipo: Dictionary = TIPOS[rng.randi() % TIPOS.size()] if rng.randf() < 0.7 else {}
	for lugar in ["cuerpo", "pelo", "cejas", "barba", "lentes", "sombrero", "torso", "piernas", "pies", "espalda"]:
		var todos: Array = Catalogo.OPCIONES[lugar].map(func(o): return o[0])
		var de_donde: Array = tipo.get(lugar, todos)
		r[lugar] = de_donde[rng.randi() % de_donde.size()]
		if not tipo.has(lugar) and lugar in ["lentes", "sombrero", "espalda"] and rng.randf() < 0.55:
			r[lugar] = ""
	if r["cuerpo"] in ["gorda", "flaca"]:
		r["barba"] = ""
		if r["pelo"] in ["", "costados"]:
			r["pelo"] = ["rulos", "coleta", "melena"][rng.randi() % 3]
	# Casi siempre la cara de su cuerpo; a veces una que no pega nada (es lo gracioso)
	var caras: Array = CARA_DE.values()
	r["cara"] = CARA_DE[r["cuerpo"]] if rng.randf() < 0.55 else caras[rng.randi() % caras.size()]
	r["piel"] = Catalogo.PIEL[rng.randi() % Catalogo.PIEL.size()]
	var oscura: bool = Catalogo.PIEL.find(r["piel"]) >= 4
	r["ojos"] = Catalogo.OJOS[rng.randi() % (3 if oscura else Catalogo.OJOS.size())]
	var pelos: Array = Catalogo.PELO.slice(0, 3) if oscura else Catalogo.PELO.slice(0, 7)
	if tipo.get("viejo", false) or rng.randf() < 0.1:
		pelos = ["#9b8a7a", "#e8e4dc"]
	elif rng.randf() < 0.08:
		pelos = ["#a3342a", "#4f7a4a"]   # se lo tiñó en el baño, antes de todo esto
	r["color_pelo"] = pelos[rng.randi() % pelos.size()]
	r["color_barba"] = r["color_pelo"]
	_colores_ropa(r, tipo, rng)
	for lugar in ["espalda", "sombrero", "lentes"]:
		r["color_" + lugar] = Catalogo.ROPA[lugar][rng.randi() % Catalogo.ROPA[lugar].size()]
	r["estampa"] = ""
	if r["torso"] in ["remera", "musculosa"] and (tipo.get("estampa", false) or rng.randf() < 0.35):
		var dibujos := Catalogo.estampas()
		r["estampa"] = dibujos[rng.randi() % dibujos.size()]
	_rasgos(r, rng)
	_tatuaje(r, rng)
	_abrigar(r, rng)
	return r


## Hace un frío de planta explotada: casi todos llevan algo de invierno encima (y dos o tres salieron en ojotas).
static func _abrigar(r: Dictionary, rng: RandomNumberGenerator) -> void:
	if rng.randf() > 0.82:
		return   # el que dice que no tiene frío
	if rng.randf() < 0.72:
		r["torso"] = _de(["telogreika", "telogreika", "telogreika", "tapado", "tapado", "piel", "deportiva", "deportiva"], rng)
		r["estampa"] = ""
	if rng.randf() < 0.65 or r["piernas"] == "short":
		r["piernas"] = _de(["acolchado", "acolchado", "jean", "jogging"] if rng.randf() < 0.9 else ["short"], rng)
	if rng.randf() < 0.6:
		r["pies"] = _de(["valenki", "valenki", "valenki", "botas", "botas", "ojotas"], rng)
	if r["torso"] == "deportiva" and rng.randf() < 0.6:   # el uniforme del barrio
		r["piernas"] = "jogging"
		r["pies"] = _de(["ojotas", "zapatillas"], rng)
	if rng.randf() < 0.68:
		r["sombrero"] = _de(["ushanka", "ushanka", "ushanka_abajo", "gorro", "gorro", "pasamontanas"], rng)
	if rng.randf() < 0.4:
		r["cuello"] = "bufanda"
		r["espalda"] = ""
	r["manos"] = _de(["", "", "guantes", "mitones", "mitones"], rng)
	colores_abrigo(r, rng)


## Los colores de la ropa de invierno que lleve puesta. Los segundos colores (cuello, vivos, piel) son los de fábrica.
static func colores_abrigo(r: Dictionary, rng: RandomNumberGenerator) -> void:
	for lugar in ["torso", "piernas", "pies", "sombrero"]:
		var clave := "%s_%s" % [lugar, r.get(lugar, "")]
		if Catalogo.ROPA_INVIERNO.has(clave):
			r["color_" + lugar] = _de(Catalogo.ROPA_INVIERNO[clave], rng)
			r.erase("color2_" + lugar)
			r.erase("color3_" + lugar)
			if lugar in ["torso", "piernas"]:
				r["dibujo_" + lugar] = ""
	r["color_cuello"] = _de(Catalogo.ROPA["cuello"], rng)
	r["color_manos"] = _de(Catalogo.ROPA["manos"], rng)


## Ropa: a veces los colores típicos de su tipo o un conjunto que combina; si no, cualquiera, mientras se distingan.
static func _colores_ropa(r: Dictionary, tipo: Dictionary, rng: RandomNumberGenerator) -> void:
	var ropa: Array = []
	var suerte := rng.randf()
	if tipo.has("colores") and suerte < 0.35:
		ropa = tipo["colores"]
	elif suerte < 0.5:
		ropa = CONJUNTOS[rng.randi() % CONJUNTOS.size()]
	else:
		for intento in 5:
			ropa = [_de(Catalogo.ROPA["torso"], rng), _de(Catalogo.ROPA["piernas"], rng), _de(Catalogo.ROPA["pies"], rng)]
			if _distancia(ropa[0], ropa[1]) > 0.3:
				break
	r["color_torso"] = ropa[0]
	r["color_piernas"] = ropa[1]
	r["color_pies"] = ropa[2]
	for lugar in ["torso", "piernas", "pies"]:
		for n in ["color2_", "color3_"]:
			var otro: String = _de(Catalogo.ROPA[lugar], rng)
			for intento in 4:
				if _distancia(otro, r["color_" + lugar]) > 0.25:
					break
				otro = _de(Catalogo.ROPA[lugar], rng)
			r[n + lugar] = otro
	var liso := rng.randf() < 0.45
	r["dibujo_torso"] = "" if liso else Catalogo.DIBUJOS_TELA[1 + rng.randi() % (Catalogo.DIBUJOS_TELA.size() - 1)][0]
	if liso and r["torso"] == "camisa" and rng.randf() < 0.7:   # la floreada se reconoce de lejos: que no sea la mitad de la gente
		r["dibujo_torso"] = _de(["liso", "rayas", "rayas_v", "cuadros"], rng)
	# Abajo casi siempre lisa; con las dos prendas dibujadas queda un payaso (de vez en cuando, bien)
	r["dibujo_piernas"] = _de(["rayas_v", "cuadros", "camuflado", "lunares"], rng) if rng.randf() < (0.35 if liso else 0.12) else ""


## Dos o tres rasgos por persona: así ni con la misma cara de base se parecen.
static func _rasgos(r: Dictionary, rng: RandomNumberGenerator) -> void:
	for lugar in Catalogo.RASGOS_CARA:
		var o: Array = Catalogo.OPCIONES[lugar]
		r[lugar] = o[1 + rng.randi() % (o.size() - 1)][0] if rng.randf() < 0.45 else ""
	var marcas: Array = Catalogo.OPCIONES["marca"]
	r["marca"] = marcas[1 + rng.randi() % (marcas.size() - 1)][0] if rng.randf() < 0.5 else ""


## Uno de cada tres se tatuó, siempre donde se vea con lo que lleva puesto. Todos se arrepienten. Con botas no se ve la pantorrilla.
static func _tatuaje(r: Dictionary, rng: RandomNumberGenerator) -> void:
	var todos := Catalogo.tatuajes()
	var va := rng.randf() < 0.35 and todos.size() > 1
	var cual := rng.randi()
	var lugares := ["antebrazo_izq", "antebrazo_der"]
	if r["torso"] == "musculosa":
		lugares += ["hombro_izq", "hombro_der"]
	if r["piernas"] == "short" and r["pies"] != "botas":
		lugares += ["pierna_izq", "pierna_der"]
	r["lugar_tatuaje"] = _de(lugares, rng)
	if rng.randf() < 0.12:
		r["lugar_tatuaje"] = _de(["cachete", "frente"], rng)
	r["tatuaje"] = todos[1 + cual % (todos.size() - 1)] if va else ""


static func _de(lista: Array, rng: RandomNumberGenerator) -> Variant:
	return lista[rng.randi() % lista.size()]


static func _distancia(a: String, b: String) -> float:
	var x := Color(a)
	var y := Color(b)
	return Vector3(x.r - y.r, x.g - y.g, x.b - y.b).length()


## Lo que guarda hoy Ajustes.personaje (o una partida, o el online) -> receta nueva completa, en texto.
## Si ya es una receta nueva, solo completa lo que falte.
static func desde_vieja(eleccion: Dictionary) -> Dictionary:
	var r := inicial()
	if eleccion.is_empty():
		return r
	if String(eleccion.get("cuerpo", "")) in CARA_DE:
		r.merge(a_texto(eleccion), true)
		return r
	var mujer: bool = eleccion.get("sexo", "hombre") == "mujer"
	var complexion: String = eleccion.get("complexion", "normal")
	if mujer:
		r["cuerpo"] = "gorda" if complexion == "fuerte" else "flaca"
	else:
		r["cuerpo"] = {"delgado": "flaco", "fuerte": "gordo"}.get(complexion, "neutro")
	r["cara"] = CARA_DE[r["cuerpo"]]
	r["nombre"] = eleccion.get("nombre", "Guzman Barbato")
	r["piel"] = eleccion.get("piel", "#dba178")
	r["pelo"] = {"rizos": "rulos", "calvo": "", "moño": "coleta"}.get(eleccion.get("peinado", "rizos"), eleccion.get("peinado", "rizos"))
	r["color_pelo"] = eleccion.get("pelo", "#302321")
	r["color_barba"] = r["color_pelo"]
	r["barba"] = "" if mujer else String({"perilla": "chiva"}.get(eleccion.get("barba", ""), eleccion.get("barba", "")))
	r["cejas"] = "finas" if mujer else "gruesas"
	r["lentes"] = "redondos" if eleccion.get("gafas", true) else ""
	r["color_torso"] = eleccion.get("camiseta", "#e0d1b3")
	r["estampa"] = "critical" if eleccion.get("estampa", true) else ""
	r["piernas"] = "jean"
	r["color_piernas"] = eleccion.get("pantalon", "#424653")
	r["color_pies"] = eleccion.get("zapato", "#61534c")
	return a_texto(r)


## Colores -> "#rrggbb". El resultado se puede guardar en JSON o mandar por la red.
static func a_texto(receta: Dictionary) -> Dictionary:
	var t := {}
	for clave in receta:
		var v = receta[clave]
		t[clave] = "#" + (v as Color).to_html(false) if v is Color else v
	return t


## Lee una receta de fuera (JSON, red, archivo): solo claves conocidas y valores válidos; el resto, de fábrica.
static func de_texto(texto: Dictionary) -> Dictionary:
	var r := inicial()
	for clave in texto:
		var v = texto[clave]
		if clave == "nombre":
			r[clave] = String(str(v)).substr(0, Nombres.LARGO_MAX)  # antes 14: cortaba el nombre al abrir el creador
		elif clave == "zombi" and v is Dictionary:
			r[clave] = v
		elif es_color(clave):
			if v is Color:
				r[clave] = "#" + v.to_html(false)
			elif v is String and Color.html_is_valid(v):
				r[clave] = v
		elif clave in ["estampa", "tatuaje"]:
			if v is String and v.is_valid_filename():
				r[clave] = v
			elif v is String and v == "":
				r[clave] = ""
		elif clave == "cara" and v is String:
			var base: String = v.get_slice("~", 0)   # sin los rasgos: van aparte, en sus claves
			if base in CARA_DE.values():
				r[clave] = base
		elif clave == "pies" and v is String and v == "":   # descalzo: se quitó el calzado en el inventario
			r[clave] = ""
		elif clave == "agarre" and v is String and v in ["", "arma", "megafono"]:   # manos cerradas (gente de las aldeas)
			r[clave] = v
		elif clave in LUGARES and v is String and Catalogo.vale(clave, v):
			r[clave] = v
	return r


## Una prenda que todavía no tiene archivo se cambia por otra que sí (siempre la misma), para que nadie salga en ropa interior.
static func con_ropa_que_haya(r: Dictionary) -> Dictionary:
	for lugar in ["torso", "piernas", "pies"]:
		if not Catalogo.hay(lugar, r[lugar], r["cuerpo"]):
			var ids: Array = Catalogo.ids(lugar, r["cuerpo"])
			if not ids.is_empty():
				r[lugar] = ids[absi(hash(r[lugar])) % ids.size()]
	return r


## Lista para PersonajeDetalle.construir / PersonajeBarato.construir. Acepta una receta nueva o una vieja.
static func para_armar(receta: Dictionary) -> Dictionary:
	var r := con_ropa_que_haya(Decreto.igualar(de_texto(desde_vieja(receta))))
	for clave in r:
		if es_color(clave):
			r[clave] = Color(String(r[clave]))
	r["cara"] = cara_con_rasgos(r)
	return r


## El nombre de la cara ya deformada: la de base y un número por rasgo ("redonda~102030"). Sin rasgos, la de base sola.
static func cara_con_rasgos(r: Dictionary) -> String:
	var base := String(r["cara"]).get_slice("~", 0)
	var numeros := ""
	for lugar in Catalogo.RASGOS_CARA:
		numeros += str(Catalogo.numero(lugar, r.get(lugar, "")))
	return base if numeros.count("0") == numeros.length() else base + "~" + numeros


static func es_color(clave: String) -> bool:
	return clave in ["piel", "ojos"] or clave.begins_with("color")

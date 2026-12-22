class_name RecetaPersonaje
extends RefCounted
## La "receta" de un personaje: un diccionario simple que dice qué cuerpo, cara, pelo, ropa y colores lleva.
## En texto (colores "#rrggbb") sirve para JSON, partidas guardadas y online; para_armar() la deja lista
## para PersonajeDetalle / PersonajeBarato (colores como Color).

const Catalogo := preload("res://datos/personajes/catalogo.gd")
const LUGARES := ["cuerpo", "cara", "pelo", "cejas", "barba", "lentes", "sombrero", "torso", "estampa", "piernas", "pies", "espalda"]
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
		"nombre": "Guido", "cuerpo": "gordo", "cara": "redonda", "piel": "#dba178", "ojos": "#4d301a",
		"pelo": "rulos", "color_pelo": "#302321", "cejas": "gruesas", "barba": "", "color_barba": "#302321",
		"lentes": "redondos", "color_lentes": "#1a1a1c", "sombrero": "", "color_sombrero": "#8c2f2a",
		"torso": "remera", "color_torso": "#e0d1b3", "estampa": "critical",
		"piernas": "short", "color_piernas": "#424653", "pies": "zapatillas", "color_pies": "#61534c",
		"espalda": "mochila", "color_espalda": "#4a5a3c",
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
	var ropa: Array = tipo.get("colores", CONJUNTOS[rng.randi() % CONJUNTOS.size()])
	r["color_torso"] = ropa[0]
	r["color_piernas"] = ropa[1]
	r["color_pies"] = ropa[2]
	for lugar in ["espalda", "sombrero", "lentes"]:
		r["color_" + lugar] = Catalogo.ROPA[lugar][rng.randi() % Catalogo.ROPA[lugar].size()]
	r["estampa"] = ""
	if r["torso"] in ["remera", "musculosa"] and (tipo.get("estampa", false) or rng.randf() < 0.35):
		var dibujos := Catalogo.estampas()
		r["estampa"] = dibujos[rng.randi() % dibujos.size()]
	return r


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
	r["nombre"] = eleccion.get("nombre", "Guido")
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
			r[clave] = String(str(v)).substr(0, 14)
		elif clave == "zombi" and v is Dictionary:
			r[clave] = v
		elif es_color(clave):
			if v is Color:
				r[clave] = "#" + v.to_html(false)
			elif v is String and Color.html_is_valid(v):
				r[clave] = v
		elif clave == "estampa":
			if v is String and v.is_valid_filename():
				r[clave] = v
			elif v is String and v == "":
				r[clave] = ""
		elif clave in LUGARES and v is String and Catalogo.OPCIONES[clave].any(func(o): return o[0] == v):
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
	var r := con_ropa_que_haya(de_texto(desde_vieja(receta)))
	for clave in r:
		if es_color(clave):
			r[clave] = Color(String(r[clave]))
	return r


static func es_color(clave: String) -> bool:
	return clave in ["piel", "ojos"] or clave.begins_with("color")

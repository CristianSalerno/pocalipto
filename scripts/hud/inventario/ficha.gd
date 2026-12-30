extends RefCounted
## Los textos de la ficha (lado derecho del inventario): qué es, qué hace y cómo compara con lo que llevas puesto.

const Objetos := preload("res://datos/objetos.gd")
const Invierno := preload("res://datos/invierno.gd")
const Armas := preload("res://datos/armas.gd")
const Mojado := preload("res://datos/mojado.gd")
const VERDE := "#9ad970"
const ROJO := "#f5785e"
const TENUE := "#b3a38c"
const ORO := "#facc5c"
const BARRAS := {"salud": "Health", "hambre": "Food", "sed": "Water", "energia": "Energy", "radiacion": "Radiation", "mojado": "Wetness"}
const MALAS := ["radiacion", "mojado"]  # subir es malo


static func linea(titulo: String, antes: float, ahora: float, unidad := "", decimales := 0, menos_es_mejor := false) -> String:
	var f := "%." + str(decimales) + "f"
	var t := "[color=%s]%s[/color]\t" % [TENUE, titulo]
	if absf(antes - ahora) < 0.05:
		return t + (f % ahora) + unidad
	var color := VERDE if (ahora > antes) != menos_es_mejor else ROJO
	return "%s%s → [color=%s]%s%s[/color]" % [t, f % antes, color, f % ahora, unidad]


static func prenda(mundo: Node, tipo: String, puesta: String) -> Array:
	var e: Node = mundo.modulo("equipo")
	var lugar: String = Objetos.OBJETOS[tipo]["prenda"][0]
	var llevada := puesta == tipo
	var l := []
	if e:
		var suyo: Dictionary = e.de(tipo)
		var otro: Dictionary = e.de(puesta) if puesta != "" else {}
		if lugar in ["espalda", "cintura"]:
			var a: Dictionary = e.numeros(e.conjunto())
			var b: Dictionary = a if llevada else e.numeros(e.con(tipo))
			l.append(linea("Carry", a.carga, b.carga, " kg"))
			l.append(linea("Slots", a.huecos, b.huecos))
			if lugar == "cintura":
				l.append(linea("Pouches", a.bolsillos, b.bolsillos))
				l.append(linea("Reload", 100.0 / a.recarga, 100.0 / b.recarga, "%"))
		if suyo.has("vida") or otro.has("vida"):
			for g in [["Stops hits", "golpe"], ["Stops bites", "mordida"], ["Stops bullets", "bala"]]:
				l.append(linea(g[0], 100.0 * float(otro.get(g[1], 0.0)), 100.0 * float(suyo.get(g[1], 0.0)), "%"))
	var antes := float(Invierno.ABRIGA.get("%s_%s" % [lugar, Ajustes.personaje.get(lugar, "")], 0.0))
	var ahora := antes if llevada else float(Invierno.ABRIGA.get("_".join(Objetos.OBJETOS[tipo]["prenda"]), 0.0))
	l.append(linea("Warmth", antes, ahora, "°", 1))
	l.append(linea("Weight", 0.0 if puesta == "" or llevada else float(Objetos.OBJETOS[puesta]["peso"]), float(Objetos.OBJETOS[tipo]["peso"]), " kg", 2, true)
		if puesta != "" and not llevada else "[color=%s]Weight[/color]\t%.2f kg" % [TENUE, float(Objetos.OBJETOS[tipo]["peso"])])
	l.append_array(_agua(mundo, tipo))
	return l


## El agua: la que tiene ahora, la que se chupa y la lluvia que para.
static func _agua(mundo: Node, tipo: String) -> Array:
	var empapado: Node = mundo.modulo("empapado")
	if empapado == null or not Fisica.on("mojado_pesa"):
		return []
	var l := []
	var cabe: float = Mojado.chupa(tipo)
	var ahora: float = empapado.agua_de(tipo)
	if ahora >= 0.05:
		l.append("[color=%s]Water[/color]\t[color=%s]+%.1f kg[/color] of %.1f" % [TENUE, ROJO, ahora, cabe])
	elif cabe >= 0.05:
		l.append("[color=%s]Soaks up[/color]\t%.1f kg" % [TENUE, cabe])
	else:
		l.append("[color=%s]Soaks up[/color]\t[color=%s]nothing[/color]" % [TENUE, VERDE])
	if Mojado.PARA_LLUVIA.has(tipo):
		l.append("[color=%s]Stops rain[/color]\t%d%%" % [TENUE, roundi(Mojado.PARA_LLUVIA[tipo] * 100.0)])
	return l


## Avisos sueltos de una prenda: lo malo que tiene, lo que no cabría...
static func avisos(mundo: Node, tipo: String, llevada: bool) -> Array:
	var e: Node = mundo.modulo("equipo")
	var l := []
	if e == null:
		return l
	var suyo: Dictionary = e.de(tipo)
	if suyo.has("pero"):
		l.append("[color=%s]But: %s[/color]" % [ORO, suyo["pero"]])
	if suyo.has("huecos") or suyo.has("mas_huecos"):
		var fuera: Array = e.sobraria(e.con(tipo))
		if not fuera.is_empty():
			l.append("[color=%s]%s: %s[/color]" % [ROJO, "Take it off and these won't fit" if llevada else "Won't fit any more", e._enumerar(fuera)])
	return l


## Números comunes de un arma, para las barras y para comparar.
static func numeros(clave: String) -> Dictionary:
	if clave == "p":
		return {"dano": 34.0, "ruido": 4.0, "ritmo": 1.4, "alcance": 1.7}
	var a: Dictionary = Armas.de(clave) if Armas.es_fuego(clave) else Armas.GOLPE.get(clave, Armas.TIRAR.get(clave, {}))
	if Armas.es_fuego(clave):
		var dano := float(a["dano"]["cuerpo"]) if a["dano"] is Dictionary else float(a["dano"])
		return {"dano": dano * int(a.get("perdigones", 1)), "ruido": float(a.get("ruido", 0.0)), "ritmo": 1.0 / maxf(float(a.get("espera", 1.0)), 0.02),
			"alcance": float(a.get("alcance", 0.0)), "cargador": int(a.get("cargador", 0))}
	return {"dano": float(a.get("dano", 0.0)), "ruido": float(a.get("ruido", 4.0)), "ritmo": 1.0 / maxf(float(a.get("espera", 1.0)), 0.02), "alcance": float(a.get("alcance", 0.0))}


static func arma(clave: String, contra: String) -> Array:
	var a := numeros(clave)
	var b := numeros(contra) if contra != "" and contra != clave else a
	var l := [linea("Damage", b["dano"], a["dano"]), linea("Per second", b["ritmo"], a["ritmo"], "", 1), linea("Range", b["alcance"], a["alcance"], " m", 0 if a["alcance"] > 9.0 else 1),
		linea("Noise", b["ruido"], a["ruido"], " m", 0, true)]
	if a.has("cargador"):
		l.append(linea("Magazine", b.get("cargador", a["cargador"]), a["cargador"]))
	l.append("[color=%s]Hands[/color]\t%d" % [TENUE, 2 if clave != "p" and Armas.dos_manos(clave) or clave == "p" else 1])
	return l


static func objeto(mundo: Node, tipo: String) -> Array:
	var d: Dictionary = Objetos.OBJETOS[tipo]
	var l := []
	for barra in d.get("consumir", {}):
		var n := float(d["consumir"][barra])
		var bueno: bool = (n > 0.0) != (barra in MALAS)
		l.append("[color=%s]%s[/color]\t[color=%s]%+d[/color]" % [TENUE, BARRAS.get(barra, barra.capitalize()), VERDE if bueno else ROJO, roundi(n)])
	var n: int = mundo.mochila.cantidad(d["nombre"])
	l.append("[color=%s]Weight[/color]\t%.2f kg%s" % [TENUE, float(d["peso"]), "  (%.1f in all)" % (float(d["peso"]) * n) if n > 1 else ""])
	var empapado: Node = mundo.modulo("empapado")
	if empapado and empapado.polvora > 0.05 and tipo in mundo.mochila.MUNICION:
		l.append("[color=%s]Damp[/color]\t[color=%s]%d%% of shots click[/color]" % [TENUE, ROJO, maxi(1, roundi(empapado.FALLA_TIRO * empapado.polvora * 100.0))])
	l.append("[color=%s]Stack[/color]\t%d / %d" % [TENUE, n, int(d.get("pila", 1))] if int(d.get("pila", 1)) > 1 else "")
	return l.filter(func(t): return t != "")


## La frase del objeto, esté donde esté escrita.
static func frase(tipo: String) -> String:
	var d: Dictionary = Objetos.OBJETOS.get(tipo, {})
	for cosa in [d.get("frase", ""), d.get("equipo", {}).get("frase", ""), d.get("tienda", {}).get("frase", "")]:
		if cosa is String and cosa != "":
			return cosa
	var chistes = d.get("tienda", {}).get("chistes", [])
	return String(chistes[0]) if chistes is Array and not chistes.is_empty() else ""

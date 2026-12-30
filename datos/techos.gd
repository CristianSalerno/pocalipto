extends RefCounted
## CÓMO SE SUBE A CADA CASA (MS-techos). Por planta (los nombres de datos/plantas_casas.gd y plantas_tiendas.gd):
##   subidas   qué puede llevar por fuera y cuánto toca cada cosa (suma 100)
##             incendio  zigzag de hierro   ·  gato    escalera fija de hierro (con aros si es alta)
##             madera    de escalones, a la puerta del ático  ·  mano  de mano, apoyada  ·  nada
##   altos     tejado -> alto nuevo (para que en el ático se pueda estar de pie)
##   atico     t: tejado (número en la lista de la planta) · puerta / ventana: en qué frontón · trampilla: casilla
##   salida    casilla de la trampilla de las azoteas (con escalera fija por dentro)
##   azotea    tejado plano que se pisa: [número de tejado]     suave: tejados inclinados por los que se anda
## Con el interruptor "techos" apagado (menú F2) nada de esto se construye y las casas quedan como antes.

const CASAS := {
	"cabana": {"altos": {0: 2.9}, "atico": [{"t": 0, "puerta": "o", "ventana": "e", "trampilla": [4, 3]}], "subidas": {"madera": 40, "mano": 30, "nada": 30}},
	"dacha": {"altos": {0: 3.0}, "atico": [{"t": 0, "puerta": "o", "ventana": "e", "trampilla": [4, 3]}], "subidas": {"madera": 45, "mano": 30, "nada": 25}},
	"dacha_galeria": {"altos": {0: 3.3}, "atico": [{"t": 0, "puerta": "o", "ventana": "e", "trampilla": [3, 4]}], "subidas": {"madera": 50, "mano": 20, "nada": 30}},
	"casa_doble": {"altos": {0: 3.0}, "atico": [{"t": 0, "puerta": "o", "ventana": "e", "trampilla": [3, 3]}], "subidas": {"madera": 60, "mano": 25, "nada": 15}},
	"casa_campo": {"altos": {0: 3.0}, "atico": [{"t": 0, "puerta": "o", "ventana": "", "trampilla": [4, 3]}], "subidas": {"madera": 60, "mano": 25, "nada": 15}},
	"jruschovka": {"azotea": 0, "bloque": true, "subidas": {"incendio": 70, "gato": 30}},
	"planta_admin": {"azotea": 0, "salida": [3, 7], "subidas": {"incendio": 60, "gato": 40}},
	"garajes": {"suave": 0, "subidas": {"mano": 70, "nada": 30}},
	"barraca": {"suave": 0, "subidas": {"mano": 50, "nada": 50}},
	"casa_dos": {"suave": 0, "subidas": {"mano": 40, "nada": 60}},
	"consultorio": {"suave": 0, "subidas": {"mano": 45, "nada": 55}},
	"milicia": {"suave": 0, "subidas": {"mano": 40, "nada": 60}},
	"oficina": {"suave": 0, "subidas": {"mano": 40, "nada": 60}},
	"tienda": {"azotea": 0, "salida": [4, 0], "subidas": {"gato": 80, "nada": 20}},
	"supermercado": {"azotea": 0, "salida": [6, 0], "subidas": {"gato": 100}},
	"farmacia": {"azotea": 0, "salida": [3, 0], "subidas": {"gato": 45, "mano": 25, "nada": 30}},
	"panaderia": {"azotea": 0, "salida": [9, 0], "subidas": {"gato": 45, "mano": 25, "nada": 30}},
	"bar": {"azotea": 0, "salida": [6, 0], "subidas": {"gato": 50, "mano": 30, "nada": 20}},
	"comedor": {"azotea": 0, "salida": [10, 0], "subidas": {"gato": 60, "mano": 20, "nada": 20}},
	"kiosco": {"azotea": 0, "subidas": {"mano": 25, "nada": 75}},
	# lugares nuevos (datos/plantas_lugares.gd)
	"bloque9": {"azotea": 0, "bloque": true, "subidas": {"gato": 100}},
	"jruschovka_mosaico": {"azotea": 0, "bloque": true, "subidas": {"incendio": 60, "gato": 40}},
	"escuela": {"azotea": 1, "subidas": {"gato": 100}},
	"hospital": {"azotea": 0, "subidas": {"incendio": 100}},
	"cine": {"azotea": 0, "subidas": {"gato": 100}},
	"banya": {"azotea": 0, "subidas": {"mano": 60, "nada": 40}},
	"radio": {"azotea": 0, "subidas": {"gato": 100}},
	"sanatorio": {"azotea": 0, "subidas": {"incendio": 100}},
}


## La planta con los tejados levantados que haga falta (la original no se toca).
static func ajustar(nombre: String, planta: Dictionary) -> Dictionary:
	var d: Dictionary = CASAS.get(nombre, {})
	if not d.has("altos") and not d.has("bloque") and not d.has("salida"):
		return planta
	var p := planta.duplicate(true)
	for t in d.get("altos", {}):
		var sube: float = d["altos"][t] - p["tejados"][t]["alto"]
		p["tejados"][t]["alto"] = d["altos"][t]
		for z in p["piezas"]:  # chimeneas y antenas suben con el tejado
			if z[5] == 9 and sube > 0.0 and _encima(p["tejados"][t], z[1], z[3]):
				z[2] += sube * 0.75
	if d.has("bloque"):  # el casetón de verdad ocupa el sitio de la caseta de adorno y de la antena
		p["piezas"] = p["piezas"].filter(func(z): return z[0] != "caseta_techo" and not (z[5] == 9 and z[1] > 5.0 and z[1] < 10.0))
		p["tejados"][d["azotea"]]["hoyo"] = Rect2(5.88, 2.88, 3.24, 5.8)
		p["cielo_abierto"] = Rect2i(6, 3, 3, 7)
		p["sin_baranda"] = [[1, 6, 7, "n"]]
	if d.has("salida"):
		p["tejados"][d["azotea"]]["hoyo"] = Rect2(d["salida"][0] + 0.05, d["salida"][1] + 0.05, 0.9, 0.9)
		p["cielo_abierto"] = Rect2i(d["salida"][0], d["salida"][1], 1, 1)
	for a in d.get("atico", []):
		var vanos := {}
		if a["puerta"] != "":
			vanos[a["puerta"]] = [0.45, 0.0, 1.94]
		if a["ventana"] != "":
			vanos[a["ventana"]] = [0.42, 0.54, 1.64]
		p["tejados"][a["t"]]["vanos"] = vanos
		p["cielo_abierto"] = Rect2i(a["trampilla"][0], a["trampilla"][1], 1, 1)
	return p


static func _encima(t: Dictionary, x: float, z: float) -> bool:
	var r: Array = t["r"]
	return Rect2(r[0], r[1], r[2], r[3]).has_point(Vector2(x, z))

extends RefCounted
## PUERTAS Y VENTANAS CON CARÁCTER (27/12/2026): cómo se porta cada clase y a qué edificios les toca.
## Las usan scripts/3d/casas/puerta_casa.gd, ventana_casa.gd y edificio.gd. Los modelos: _referencias/blender/lugares/.
##
## Una planta puede pedir una clase concreta (datos/plantas_lugares.gd):
##   "hojas"   {"x,y,lado,piso": "clase"}  o  {"x,y,lado,piso": "clase+traba"}   (como en "puertas", con el piso detrás)
##   "vidrieras" en un piso: ["x,y,lado"]  ventana de tienda de 2,4 m centrada en esa casilla
##   "ventana_de" {"tipo de cuarto": "modelo"}   "tapa_de" {"tipo de cuarto": "tapa"}

## vida: cada golpe de infectado quita 10 · giro: rapidez al abrirse · tarda: segundos que hay que girar el volante
## se_ve: se mira a través (los infectados también) · corre: se pliega a un lado en vez de girar
const PUERTAS := {
	"hierro": {"modelo": "puerta_hierro", "vida": 220.0, "giro": 4.0, "ruido": 16.0, "sonido": "chirrido"},
	"vidrio": {"modelo": "puerta_vidrio", "vida": 40.0, "se_ve": true},
	"acolchada_rota": {"modelo": "puerta_dermatina_rota", "vida": 40.0},
	"hermetica": {"modelo": "puerta_hermetica", "vida": 700.0, "giro": 2.2, "tarda": 2.6, "ruido": 12.0, "sonido": "chirrido"},
	"reja": {"modelo": "puerta_reja", "vida": 160.0, "se_ve": true, "corre": true, "giro": 5.0, "ruido": 20.0, "sonido": "chirrido"},
	"blindada": {"modelo": "puerta_blindada", "vida": 900.0, "giro": 2.6, "ruido": 14.0, "sonido": "chirrido"},
}

## Lo que impide abrir una puerta. Cada forma de quitarlo: [segundos, metros a los que se oye]
const TRABAS := {
	"candado": {"pieza": "candado", "texto": "Force the padlock", "alambre": [4.5, 3.0], "herramienta": [3.0, 20.0], "mano": [8.0, 14.0],
		"mirar": "Padlocked. Somebody still believed in private property.", "hecho": "The padlock gives in. It was only doing its job."},
	"tablas": {"pieza": "tablas_puerta", "texto": "Pull the boards off", "herramienta": [3.5, 18.0], "mano": [9.0, 16.0],
		"mirar": "Boarded up from the outside. That's rarely a good sign.", "hecho": "The last board comes off. Whatever was in there heard it too.", "deja": ["m", 1]},
	"tramite": {"texto": "Request access", "mirar": "ACCESS WITH FORM 27-B, STAMPED. No form, no stamp, no guns.", "pide": ["formulario", "sello"],
		"hecho": "The form is in order. The door salutes and opens."},
}

const VENTANAS := {
	"ventana_escaparate": {"vida": 30.0, "ruido": 42.0},  # se oye en toda la calle
	"ventana_bloques": {"vida": 150.0, "ciega": true, "no_abre": true},
	"ventana_vitral": {"vida": 24.0, "ruido": 34.0, "no_abre": true, "ciega": true},
}

## Con qué probabilidad le toca cada cosa a un edificio entero (según su fachada) y a cada ventana.
const REJAS := {"panel": 0.45, "oficial": 0.3, "milicia": 1.0, "ladrillo": 0.25, "revoque": 0.2}
const POSTIGOS := {"tabla": 0.4, "tabla_chapa": 0.4, "tronco": 0.25, "revoque": 0.15}
const DIARIOS := 0.07
const CORTINAS := {"sala": 0.5, "dormitorio": 0.55, "dormitorio_ninos": 0.4, "comedor": 0.35, "cocina": 0.2}
## Puertas de calle de atrás (no la principal) y de las casas de los garajes: candado o tablas.
const CANDADO := 0.3
const TABLAS := 0.12
const ACOLCHADA_ROTA := 0.3


## [clase, traba] de una puerta de la obra según su plano, o ["", ""].
static func de_plano(planta: Dictionary, d: Dictionary) -> Array:
	var h: Dictionary = planta.get("hojas", {})
	if h.is_empty():
		return ["", ""]
	var c: Vector2i = d["casilla"]  # (casilla al sur o al este de la pared: se prueba desde los dos lados)
	var claves := ["%d,%d,n,%d" % [c.x, c.y, d["piso"]], "%d,%d,s,%d" % [c.x, c.y - 1, d["piso"]]] if d["dir"] == "x" \
		else ["%d,%d,o,%d" % [c.x, c.y, d["piso"]], "%d,%d,e,%d" % [c.x - 1, c.y, d["piso"]]]
	for k in claves:
		if h.has(k):
			var q: PackedStringArray = String(h[k]).split("+")
			return [q[0], q[1] if q.size() > 1 else ""]
	return ["", ""]

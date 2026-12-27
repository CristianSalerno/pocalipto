extends RefCounted
## CURAS (MS-05), además de Bandage, First aid kit y Anti-radiation pills. Qué hace cada una: scripts/3d/tiendas/cuerpo.gd (_curar).
## Los males: sangrar, herida infectada, estómago revuelto, esguince y radiación.

const I := "res://assets/objetos/"
const M := "res://assets/tiendas/"
const LISTA := {
	"yodo": {"nombre": "Iodineski", "color": Color("4a1d0c"), "icono": I + "yodo.png", "modelo": M + "yodo.glb", "peso": 0.1, "pila": 5,
		"modulo": "tiendas", "verbo": "Dab on wound", "tienda": {"gesto": "atar", "sonido": "escozor"},
		"en_muebles": {"botiquin": [0.4, 1, 1], "bano": [0.12, 1, 1], "mesita": [0.06, 1, 1], "taquilla": [0.08, 1, 1]}},
	"analgesico": {"nombre": "Noworries Painkillers", "color": Color("f0ece0"), "icono": I + "analgesico.png", "modelo": M + "analgesico.glb", "peso": 0.03, "pila": 10, "al_mojarse": "",
		"modulo": "tiendas", "verbo": "Take", "tienda": {"gesto": "comer", "sonido": "pastillas"},
		"en_muebles": {"botiquin": [0.4, 1, 2], "mesita": [0.14, 1, 1], "oficina": [0.1, 1, 1], "bano": [0.1, 1, 1]}},
	"antibiotico": {"nombre": "Maybecure Antibiotics", "color": Color("e8e2d0"), "icono": I + "antibiotico.png", "modelo": M + "antibiotico.glb", "peso": 0.05, "pila": 5, "al_mojarse": "",
		"modulo": "tiendas", "verbo": "Take", "tienda": {"gesto": "comer", "sonido": "pastillas"},
		"en_muebles": {"botiquin": [0.2, 1, 1], "caja_fuerte": [0.2, 1, 2]}},
	"yoduro": {"nombre": "Glownyet Potassium Iodide", "color": Color("c98f2b"), "icono": I + "yoduro.png", "modelo": M + "yoduro.glb", "peso": 0.05, "pila": 5, "al_mojarse": "",
		"modulo": "tiendas", "verbo": "Take", "tienda": {"gesto": "comer", "sonido": "pastillas"},
		"en_muebles": {"botiquin": [0.22, 1, 1], "escuela": [0.12, 1, 1], "oficina": [0.08, 1, 1], "taquilla": [0.1, 1, 1]}},
	"carbon": {"nombre": "Charcoalski", "color": Color("1c1a18"), "icono": I + "carbon.png", "modelo": M + "carbon.glb", "peso": 0.03, "pila": 10,
		"modulo": "tiendas", "verbo": "Take", "tienda": {"gesto": "comer", "sonido": "crujiente"},
		"en_muebles": {"botiquin": [0.35, 1, 2], "bano": [0.15, 1, 1], "comedor": [0.15, 1, 2], "bar": [0.12, 1, 1]}},
	"jeringa": {"nombre": "Wakeupski Adrenaline", "color": Color("c9a227"), "icono": I + "jeringa.png", "modelo": M + "jeringa.glb", "peso": 0.05, "pila": 3,
		"modulo": "tiendas", "verbo": "Inject", "tienda": {"gesto": "inyectar", "sonido": "jeringa"},
		"en_muebles": {"botiquin": [0.12, 1, 1], "armero": [0.12, 1, 1], "caja_fuerte": [0.12, 1, 1]}},
	"ferula": {"nombre": "Splintski", "color": Color("a9824d"), "icono": I + "ferula.png", "modelo": M + "ferula.glb", "peso": 0.4, "pila": 3,
		"modulo": "tiendas", "verbo": "Strap on", "tienda": {"gesto": "atar", "sonido": "vendar"},
		"en_muebles": {"botiquin": [0.16, 1, 1], "taller": [0.05, 1, 1]}},
}

## Los datos de cada arma de fuego. Para sumar una nueva: otra entrada en ARMAS, su cargador en
## datos/objetos.gd y sus sonidos en tools/mundo_vivo/sonido/armas.py. El código no cambia.
class_name Armas
extends RefCounted

const ARMAS := {
	"pistola": {
		"nombre": "Pistol",
		"cargador": 15,                  # balas que entran
		"objeto_cargador": "Pistol magazine",  # con qué se recarga (nombre en datos/objetos.gd)
		"repuestos_al_empezar": 1,
		"una_mano": true,                # deja la izquierda libre para alumbrar con el celular
		"espera": 0.17,                  # segundos entre tiros (hay que soltar y apretar cada vez)
		"alcance": 45.0,
		"recarga": 1.7,                  # con bala en la recámara
		"recarga_vacia": 2.15,           # y además hay que soltar la corredera
		# Daño según dónde pega (un infectado común tiene 100 de salud)
		"dano": {"cabeza": 160.0, "cuerpo": 55.0, "piernas": 34.0},
		"cae_desde": 16.0,               # a partir de estos metros pierde fuerza…
		"dano_lejos": 0.6,               # …hasta quedarse en esto al final del alcance
		# Dispersión: grados de desvío (a cada lado)
		"desvio": 0.55,                  # quieto y sin apuro
		"desvio_andando": 1.5,           # se suma al ir a paso normal
		"desvio_corriendo": 3.4,
		"desvio_una_mano": 0.75,         # se suma con el celular en la otra
		"desvio_por_tiro": 0.85,         # cada tiro seguido suma esto…
		"desvio_tope": 4.0,
		"desvio_baja": 4.2,              # …y se va a este ritmo (grados por segundo)
		# Retroceso de la cámara en primera persona, en grados
		"sube": 1.5, "sube_varia": 0.45, "ladea": 0.6,
		"una_mano_patea": 1.35,          # con una sola mano patea más
		"temblor": 0.16,                 # cámara de arriba
		# Fogonazo y ruido
		"luz": 7.5, "luz_radio": 13.0, "llama": 0.2,
		"ruido": 34.0,                   # metros a los que la oyen los infectados
		"casquillo": 0.019,              # largo del casquillo (m)
		"sonidos": {
			"tiro": ["pistola_tiro", 4], "vacio": "pistola_vacio", "sacar": "pistola_cargador_sale",
			"meter": "pistola_cargador_entra", "corredera": "pistola_corredera", "casquillo": ["casquillo", 4],
		},
	},
}


static func de(clave: String) -> Dictionary:
	return ARMAS.get(clave, ARMAS["pistola"])

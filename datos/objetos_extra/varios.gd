extends RefCounted
## OBJETOS VARIOS (muebles y casas): materiales, chatarra útil y papeles del sistema.
## Los de "modulo": "muebles" hacen algo al usarlos: ver usar_objeto en scripts/modulos/muebles.gd.
## Se encuentran en los muebles (datos/muebles_nuevos.gd, BOTIN).

const I := "res://assets/objetos/"
const LISTA := {
	"moneda": {"nombre": "Spare Changeski", "color": Color(0.79, 0.5, 0.2), "icono": "res://assets/objetos/moneda.png",
		"modelo": "res://assets/propaganda/moneda_suelo.tscn", "peso": 0.01, "pila": 50, "modulo": "limosna", "verbo": "Throw"},
	"bombilla": {"nombre": "Dimski Light Bulb", "color": Color(0.95, 0.88, 0.6), "icono": I + "bombilla.png", "peso": 0.05, "pila": 5},
	"jabon": {"nombre": "Soapski 72%", "color": Color(0.6, 0.42, 0.22), "icono": I + "jabon.png", "peso": 0.2, "pila": 5, "modulo": "muebles", "verbo": "Wash"},
	"fosforos": {"nombre": "Sparkski Matches", "color": Color(0.7, 0.2, 0.15), "icono": I + "fosforos.png", "peso": 0.02, "pila": 10, "modulo": "muebles", "verbo": "Strike"},
	"hilo": {"nombre": "Thread & Needleski", "color": Color(0.75, 0.2, 0.2), "icono": I + "hilo.png", "peso": 0.05, "pila": 5},
	"cinta": {"nombre": "Fix-All Blue Tapeski", "color": Color(0.2, 0.35, 0.7), "icono": I + "cinta.png", "peso": 0.1, "pila": 5},
	"alambre": {"nombre": "Wireski", "color": Color(0.55, 0.52, 0.5), "icono": I + "alambre.png", "peso": 0.3, "pila": 5},
	"soga": {"nombre": "Tow rope", "color": Color(0.77, 0.62, 0.38), "icono": I + "soga.png", "peso": 1.0, "pila": 2},  # ata un vehículo a otro (VR-03)
	"tornillos": {"nombre": "Screw Jarski", "color": Color(0.6, 0.6, 0.62), "icono": I + "tornillos.png", "peso": 0.4, "pila": 5},
	"resorte": {"nombre": "Springski", "color": Color(0.65, 0.66, 0.7), "icono": I + "resorte.png", "peso": 0.1, "pila": 10},
	"engranaje": {"nombre": "Gearski", "color": Color(0.5, 0.45, 0.38), "icono": I + "engranaje.png", "peso": 0.4, "pila": 5},
	"tela": {"nombre": "Clothski", "color": Color(0.65, 0.25, 0.22), "icono": I + "tela.png", "peso": 0.4, "pila": 5},
	"cobre": {"nombre": "Copper Coilski", "color": Color(0.8, 0.45, 0.22), "icono": I + "cobre.png", "peso": 0.5, "pila": 5},
	"valvula": {"nombre": "Vacuum Tubeski", "color": Color(0.8, 0.7, 0.5), "icono": I + "valvula.png", "peso": 0.1, "pila": 5},
	"pegamento": {"nombre": "Stucklater Glue", "color": Color(0.85, 0.7, 0.25), "icono": I + "pegamento.png", "peso": 0.15, "pila": 5},
	"tiza": {"nombre": "Chalkski", "color": Color(0.93, 0.92, 0.88), "icono": I + "tiza.png", "peso": 0.05, "pila": 10},
	"papel": {"nombre": "Paperski", "color": Color(0.88, 0.84, 0.72), "icono": I + "papel.png", "peso": 0.05, "pila": 20, "al_mojarse": ""},
	"formulario": {"nombre": "Form 27-Bureaucratski", "color": Color(0.85, 0.8, 0.65), "icono": I + "formulario.png", "peso": 0.02, "pila": 20, "al_mojarse": "", "modulo": "muebles", "verbo": "Read"},
	"periodico": {"nombre": "Newspaper 'The Only Truthski'", "color": Color(0.8, 0.78, 0.7), "icono": I + "periodico.png", "peso": 0.1, "pila": 5, "al_mojarse": "papel", "modulo": "muebles", "verbo": "Read"},
	"carta": {"nombre": "Undelivered letter", "color": Color(0.88, 0.84, 0.72), "icono": I + "papel.png", "peso": 0.02, "pila": 10, "al_mojarse": "papel", "modulo": "lugares", "verbo": "Read", "en_muebles": {"correo": [0.4, 1, 2]}},
	"manual": {"nombre": "Good Citizen Manualski", "color": Color(0.66, 0.15, 0.11), "icono": I + "manual.png", "peso": 0.5, "pila": 3, "modulo": "muebles", "verbo": "Read"},
	"racion": {"nombre": "Ration Cardski", "color": Color(0.78, 0.6, 0.3), "icono": I + "racion.png", "peso": 0.01, "pila": 10, "modulo": "muebles", "verbo": "Show"},
	"carnet": {"nombre": "Party Cardski", "color": Color(0.66, 0.12, 0.1), "icono": I + "carnet.png", "peso": 0.03, "pila": 10, "modulo": "muebles", "verbo": "Read"},
	"sello": {"nombre": "Official Stampski", "color": Color(0.45, 0.27, 0.15), "icono": I + "sello.png", "peso": 0.1, "pila": 3, "modulo": "muebles", "verbo": "Stamp"},
	"medalla": {"nombre": "Medal for Doing Nothing, 3rd Class", "color": Color(0.85, 0.65, 0.2), "icono": I + "medalla.png", "peso": 0.05, "pila": 5, "modulo": "muebles", "verbo": "Admire"},
	"insignia": {"nombre": "Star Pinski", "color": Color(0.75, 0.13, 0.1), "icono": I + "insignia.png", "peso": 0.01, "pila": 10, "modulo": "muebles", "verbo": "Admire"},
	"despertador": {"nombre": "Snoozov Alarm Clock", "color": Color(0.4, 0.6, 0.55), "icono": I + "despertador.png", "peso": 0.4, "pila": 3, "modulo": "muebles", "verbo": "Set off"},
	"radio_portatil": {"nombre": "Loudski Pocket Radio", "color": Color(0.62, 0.2, 0.14), "icono": I + "radio_portatil.png",
		"modelo": "res://assets/objetos/radio_portatil.tscn", "peso": 0.6, "pila": 1, "modulo": "propaganda", "verbo": "Next station"},
}

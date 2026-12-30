extends RefCounted
## CÓMO SE MANEJA CADA VEHÍCULO (VR-01): tracción, reparto del peso, suspensión, caja de cambios y motor.
## Lo usa scripts/3d/vehiculos/peso_vehiculo.gd junto con los números de datos/vehiculos.gd (velocidad,
## aceleración, agarre...). Lo que no se escribe en un vehículo vale lo que dice BASE.

const VEHICULOS := preload("res://datos/vehiculos.gd")

const BASE := {
	"traccion": "delantera",  # qué ruedas empujan: "delantera", "trasera" o "4x4"
	"adelante": 0.58,  # qué parte del peso va sobre las ruedas de adelante
	"centro": 0.52,  # a qué altura está el centro del peso (m): más alto = se inclina más
	"inercia": 1.1,  # cuánto le cuesta empezar a girar y dejar de girar (más = más pesado)
	"cola": 1.06,  # agarre de atrás comparado con el de adelante (menos de 1 = se le va la cola)
	"estabilidad": 1.3,  # cuánto ayuda a no hacer un trompo (0 = nada)
	"abs": false,  # frenos que no se bloquean (los modernos)
	"control": false,  # control de tracción (los modernos no queman rueda)
	# --- suspensión
	"hz": 1.45,  # rebotes por segundo: menos = más blando
	"amort": 0.34,  # amortiguadores: menos = sigue rebotando
	"viaje": 0.075,  # cuánto sube y baja cada rueda (m)
	"balanceo": 1.0,  # cuánto se acuesta en las curvas
	"cabeceo": 1.0,  # cuánto se hunde al frenar y se levanta al acelerar
	"eje_rigido": false,  # las dos ruedas de atrás unidas por una barra: se inclinan juntas
	# --- motor y caja
	"marchas": 4,
	"cambio": 0.24,  # segundos sin empuje al pasar un cambio
	"tacos": 0.0,  # 0 = cubierta de calle · 1 = tacos: agarra mejor en el pasto y el barro
	"sonido": "cuatro",  # qué motor se oye (assets/audio/motores/)
}

const LISTA := {
	# La Lata: motorcito de dos tiempos adelante, blanda y livianita; se acuesta en todas las curvas
	"lata": {"adelante": 0.6, "hz": 1.2, "amort": 0.24, "viaje": 0.085, "balanceo": 1.35, "cabeceo": 1.4, "cambio": 0.34, "sonido": "dos_tiempos"},
	"lata_familiar": {"adelante": 0.56, "hz": 1.15, "amort": 0.24, "viaje": 0.085, "balanceo": 1.4, "cabeceo": 1.45, "cambio": 0.34, "sonido": "dos_tiempos"},
	"lata_cargada": {"adelante": 0.5, "centro": 0.68, "inercia": 1.25, "hz": 1.0, "amort": 0.2, "viaje": 0.085, "balanceo": 1.5, "cabeceo": 1.5, "cambio": 0.36, "sonido": "dos_tiempos"},
	"hatch": {"adelante": 0.62, "inercia": 0.98, "hz": 1.7, "amort": 0.38, "marchas": 5, "balanceo": 0.9},
	"sedan": {"traccion": "trasera", "adelante": 0.54, "cola": 1.03, "hz": 1.35, "marchas": 5, "abs": true},
	"rural": {"traccion": "trasera", "adelante": 0.52, "inercia": 1.25, "cola": 1.03, "hz": 1.2, "amort": 0.28, "balanceo": 1.2, "cabeceo": 1.25, "eje_rigido": true},
	"suv": {"traccion": "4x4", "adelante": 0.53, "centro": 0.72, "inercia": 1.2, "hz": 1.2, "amort": 0.3, "viaje": 0.13, "balanceo": 1.15, "cabeceo": 1.2, "marchas": 5, "abs": true, "control": true, "tacos": 0.6, "sonido": "electrico"},
	"cupe": {"traccion": "trasera", "adelante": 0.53, "centro": 0.42, "cola": 0.96, "estabilidad": 0.55, "hz": 1.55, "amort": 0.36, "viaje": 0.06, "balanceo": 0.9, "cabeceo": 1.5, "marchas": 5, "cambio": 0.17, "sonido": "v8"},
	"electrico": {"traccion": "4x4", "adelante": 0.5, "centro": 0.4, "inercia": 1.15, "hz": 1.6, "amort": 0.42, "balanceo": 0.85, "cabeceo": 1.4, "marchas": 1, "abs": true, "control": true, "sonido": "electrico"},
	"golf": {"traccion": "trasera", "adelante": 0.45, "centro": 0.7, "hz": 1.5, "amort": 0.2, "viaje": 0.05, "marchas": 1, "tacos": 0.3, "sonido": "electrico"},
	"sidecar": {"traccion": "trasera", "adelante": 0.45, "centro": 0.5, "inercia": 0.95, "hz": 1.7, "amort": 0.25, "viaje": 0.07, "balanceo": 0.7, "cambio": 0.2, "sonido": "moto"},
	"cortadora": {"traccion": "trasera", "adelante": 0.4, "centro": 0.55, "hz": 3.0, "amort": 0.25, "viaje": 0.02, "balanceo": 0.7, "marchas": 1, "tacos": 0.7, "sonido": "chico"},
	"chocador": {"traccion": "trasera", "adelante": 0.5, "centro": 0.35, "hz": 3.0, "amort": 0.35, "viaje": 0.015, "balanceo": 0.6, "marchas": 1, "sonido": "electrico"},
	"salchicha": {"traccion": "trasera", "adelante": 0.48, "centro": 0.95, "inercia": 1.35, "hz": 1.0, "amort": 0.2, "balanceo": 1.3, "cabeceo": 1.4, "cambio": 0.36, "eje_rigido": true},
	"buggy": {"traccion": "trasera", "adelante": 0.4, "centro": 0.48, "inercia": 0.95, "cola": 1.02, "estabilidad": 0.8, "hz": 1.25, "amort": 0.3, "viaje": 0.17, "balanceo": 0.95, "cabeceo": 1.5, "tacos": 1.0, "sonido": "boxer"},
	"tractor": {"traccion": "trasera", "adelante": 0.4, "centro": 0.95, "inercia": 1.4, "hz": 2.2, "amort": 0.15, "viaje": 0.05, "marchas": 3, "cambio": 0.4, "tacos": 1.0, "eje_rigido": true, "sonido": "tractor"},
	"camioneta": {"traccion": "4x4", "adelante": 0.58, "centro": 0.75, "inercia": 1.3, "hz": 1.35, "amort": 0.27, "viaje": 0.14, "balanceo": 1.05, "cabeceo": 1.3, "marchas": 5, "cambio": 0.3, "tacos": 0.9, "eje_rigido": true, "sonido": "diesel"},
	"funebre": {"traccion": "trasera", "adelante": 0.5, "centro": 0.6, "inercia": 1.4, "hz": 0.95, "amort": 0.24, "balanceo": 1.35, "cabeceo": 1.5, "cambio": 0.3, "eje_rigido": true, "sonido": "v8"},
	"patrullero": {"traccion": "trasera", "adelante": 0.55, "cola": 1.0, "estabilidad": 0.9, "hz": 1.6, "amort": 0.36, "balanceo": 1.05, "cambio": 0.2},
	"ambulancia": {"traccion": "trasera", "adelante": 0.5, "centro": 0.95, "inercia": 1.35, "hz": 1.15, "amort": 0.27, "viaje": 0.1, "balanceo": 1.15, "cabeceo": 1.25, "marchas": 5, "abs": true, "eje_rigido": true, "sonido": "diesel"},
	"reparto": {"traccion": "delantera", "adelante": 0.52, "centro": 0.95, "inercia": 1.35, "hz": 1.15, "amort": 0.28, "viaje": 0.09, "balanceo": 1.15, "marchas": 1, "abs": true, "control": true, "eje_rigido": true, "sonido": "electrico"},
	"bus": {"traccion": "trasera", "adelante": 0.4, "centro": 1.1, "inercia": 1.5, "hz": 0.85, "amort": 0.22, "viaje": 0.1, "balanceo": 1.05, "cabeceo": 1.3, "marchas": 5, "cambio": 0.5, "eje_rigido": true, "sonido": "camion"},
	"blindado": {"traccion": "4x4", "adelante": 0.52, "centro": 1.0, "inercia": 1.45, "hz": 1.1, "amort": 0.33, "viaje": 0.15, "balanceo": 0.95, "cabeceo": 1.15, "marchas": 4, "cambio": 0.42, "tacos": 1.0, "eje_rigido": true, "sonido": "camion"},
	"cama": {"traccion": "trasera", "adelante": 0.5, "centro": 0.55, "cola": 0.98, "hz": 2.2, "amort": 0.12, "viaje": 0.03, "marchas": 1, "sonido": "chico"},
	"zapatilla": {"traccion": "trasera", "adelante": 0.5, "centro": 0.6, "hz": 1.3, "amort": 0.16, "viaje": 0.08, "balanceo": 1.3, "cabeceo": 1.5, "sonido": "boxer"},
	# Fort Mullet: lo que no se escribe acá sale de su familia (la camioneta, el cupé, el bus...)
	"fm_bertha": {"centro": 1.15, "inercia": 1.5, "hz": 0.95, "viaje": 0.2, "balanceo": 1.2, "tacos": 1.0},
	# Estos doblan a su manera (se acuestan o giran en el lugar), pero el motor también se renueva
	"cross": {"marchas": 5, "sonido": "moto"},
	"lancha": {"sonido": "v8"},
}

static var _hechos := {}


static func de(clave: String) -> Dictionary:
	if not _hechos.has(clave):
		var d: Dictionary = BASE.duplicate()
		d.merge(LISTA.get(VEHICULOS.LISTA.get(clave, {}).get("familia", ""), {}), true)
		d.merge(LISTA.get(clave, {}), true)
		_hechos[clave] = d
	return _hechos[clave]

extends RefCounted
## DÓNDE APARECE EL EQUIPO (23/12/2026): lista aparte y simple, para enchufar a la tabla central del botín (datos/botin.gd).
## La suma datos/botin.gd (Botin.Equipo). Las claves de "donde" son las mismas de esa tabla, "TABLA/fila":
##   SITIOS (mueble) · LUGARES (edificio/mueble) · VEHICULOS · PERSONAS (lo que lleva encima) · ESCENAS (contenedor suelto)
## y el número es la probabilidad de que salga UNO. Rareza: comun, util, raro (como RAREZA de botin.gd).
## Idea general: lo civil en casas y dachas, lo militar solo con soldados, milicia y camiones; una mochila grande es un premio.

const LISTA := {
	# mochilas
	"avoska": {"rareza": "comun", "donde": {"SITIOS/cocina": 0.08, "SITIOS/alacena": 0.06, "SITIOS/comercio": 0.10, "SITIOS/recibidor": 0.08, "PERSONAS/abuela": 0.20}},
	"mochila_vieja": {"rareza": "util", "donde": {"SITIOS/ropero": 0.03, "SITIOS/deposito": 0.03, "ESCENAS/esqueleto": 0.08}},
	"mochila_pionero": {"rareza": "util", "donde": {"SITIOS/escuela": 0.10, "SITIOS/ropero": 0.03, "ESCENAS/valija": 0.05}},
	"bolso_cartero": {"rareza": "util", "donde": {"SITIOS/correo": 0.05, "SITIOS/oficina": 0.03, "VEHICULOS/auto": 0.02, "PERSONAS/oficinista": 0.03}},
	"veshmeshok": {"rareza": "util", "donde": {"ESCENAS/mochila": 0.12, "SITIOS/koljos": 0.05, "LUGARES/cabana/ropero": 0.12, "VEHICULOS/carga": 0.06, "PERSONAS/soldado": 0.05, "PERSONAS/pescador": 0.05}},
	"mochila_militar": {"rareza": "raro", "donde": {"ESCENAS/militar": 0.10, "SITIOS/armero": 0.06, "VEHICULOS/militar": 0.25, "LUGARES/barraca/taquilla": 0.05, "PERSONAS/rival": 0.02}},
	"mochila_liquidador": {"rareza": "raro", "donde": {"LUGARES/planta_admin/taquilla": 0.08, "ESCENAS/ayuda": 0.04}},
	# cinturones
	"cinturon_conscripto": {"rareza": "util", "donde": {"SITIOS/ropero": 0.03, "SITIOS/taquilla": 0.06, "PERSONAS/soldado": 0.10, "PERSONAS/miliciano": 0.06}},
	"cinturon_herramientas": {"rareza": "util", "donde": {"SITIOS/taller": 0.06, "SITIOS/garaje": 0.05, "SITIOS/fabrica": 0.06, "VEHICULOS/lata": 0.03, "PERSONAS/obrero": 0.04}},
	"canana": {"rareza": "raro", "donde": {"SITIOS/armero": 0.08, "LUGARES/cabana/ropero": 0.05, "ESCENAS/militar": 0.08, "PERSONAS/rival": 0.03}},
	# chalecos
	"chaleco_diarios": {"rareza": "comun", "donde": {"SITIOS/kiosco": 0.12, "SITIOS/basura": 0.03, "SITIOS/correo": 0.04, "PERSONAS/nadie": 0.02}},
	"chaleco_alfombra": {"rareza": "util", "donde": {"SITIOS/sala": 0.05, "LUGARES/jruschovka/comoda": 0.05, "ESCENAS/valija": 0.03, "PERSONAS/abuela": 0.03}},
	"chaleco_cartel": {"rareza": "raro", "donde": {"SITIOS/garaje": 0.03, "SITIOS/taller": 0.03, "VEHICULOS/quemado": 0.04, "PERSONAS/rival": 0.04}},
	"chaleco_miliciano": {"rareza": "raro", "donde": {"LUGARES/milicia/oficina": 0.06, "LUGARES/milicia/taquilla": 0.12, "VEHICULOS/milicia": 0.20, "PERSONAS/miliciano": 0.03}},
	# cascos
	"casco_obrero": {"rareza": "comun", "donde": {"SITIOS/fabrica": 0.12, "SITIOS/taquilla": 0.06, "SITIOS/deposito": 0.03, "PERSONAS/obrero": 0.12}},
	"casco_acero": {"rareza": "raro", "donde": {"ESCENAS/militar": 0.12, "SITIOS/armero": 0.08, "VEHICULOS/militar": 0.25, "PERSONAS/soldado": 0.05, "SITIOS/sala": 0.01}},
	"casco_moto": {"rareza": "util", "donde": {"SITIOS/garaje": 0.06, "VEHICULOS/chico": 0.12, "PERSONAS/deportista": 0.03}},
	"casco_olla": {"rareza": "comun", "donde": {"SITIOS/cocina": 0.05, "SITIOS/horno": 0.08, "SITIOS/olla": 0.10, "SITIOS/mesada": 0.04}},
	"casco_colador": {"rareza": "comun", "donde": {"SITIOS/cocina": 0.05, "SITIOS/mesada": 0.05, "SITIOS/comedor": 0.05}},
	# el traje para la planta (datos/traje_nuclear.gd): cada pieza en pocos sitios, y ninguna dentro de la planta
	"capucha_nuclear": {"rareza": "raro", "donde": {"LUGARES/milicia/taquilla": 0.10, "SITIOS/taquilla": 0.02, "VEHICULOS/milicia": 0.08, "PERSONAS/soldado": 0.03}},
	"chaqueta_nuclear": {"rareza": "raro", "donde": {"LUGARES/barraca/taquilla": 0.05, "SITIOS/armero": 0.03, "ESCENAS/ayuda": 0.03}},
	"pantalon_nuclear": {"rareza": "raro", "donde": {"SITIOS/ropero": 0.012, "SITIOS/taquilla": 0.03, "VEHICULOS/militar": 0.08}},
	"guantes_nucleares": {"rareza": "raro", "donde": {"SITIOS/fabrica": 0.04, "SITIOS/taller": 0.03, "PERSONAS/obrero": 0.02}},
	"botas_nucleares": {"rareza": "raro", "donde": {"SITIOS/deposito": 0.02, "SITIOS/garaje": 0.03, "VEHICULOS/carga": 0.05}},
	"tanque_aire": {"rareza": "raro", "donde": {"ESCENAS/militar": 0.06, "SITIOS/armero": 0.04, "VEHICULOS/militar": 0.08}},
	"contador": {"rareza": "raro", "donde": {"SITIOS/escuela": 0.04, "SITIOS/armero": 0.04, "ESCENAS/militar": 0.05}},
}


## Las filas listas para sumar a un sitio:  filas("SITIOS/armero")  ->  [["mochila_militar", 0.06, 1, 1], ...]
static func filas(donde: String) -> Array:
	var salida := []
	for objeto in LISTA:
		if LISTA[objeto]["donde"].has(donde):
			salida.append([objeto, LISTA[objeto]["donde"][donde], 1, 1])
	return salida

extends RefCounted
## PUEBLOS HABITADOS: garages, trastos y escenas de carretera (módulo scripts/modulos/pueblos.gd).
## Las piezas salen de _referencias/blender/pueblos/piezas_pueblos.py (assets/pueblos/*.glb).

## Garages. El origen de cada uno es el centro del portón a ras del suelo; el edificio queda hacia -Z.
##   ancho, fondo, alto   por dentro          porton [ancho, alto]
##   hoja [pieza, alto de la pieza]           cobija: alto para la nieve del tejado
##   autos [[modelo, peso]]                   cuarto: tipo de muebles del fondo
const GARAGES := {
	"casa": {"ancho": 4.4, "fondo": 6.6, "alto": 2.6, "porton": [3.0, 2.3], "hoja": ["hoja_verde", 2.3], "cobija": 3.0, "cuarto": "garaje",
		"autos": [["lata", 4], ["lata_familiar", 3], ["hatch", 2], ["sedan", 2], ["rural", 2], ["cupe", 1], ["sidecar", 1]]},
	"chapa": {"ancho": 3.6, "fondo": 6.2, "alto": 2.3, "porton": [2.9, 2.1], "hoja": ["hoja_porton", 2.4], "cobija": 2.5, "cuarto": "garaje",
		"autos": [["lata", 5], ["lata_familiar", 2], ["sidecar", 2], ["cross", 1], ["hatch", 1]]},
	"coop": {"ancho": 3.78, "fondo": 6.6, "alto": 2.7, "porton": [3.0, 2.3], "hoja": ["hoja_verde", 2.3], "cobija": 2.9, "cuarto": "garaje",
		"autos": [["lata", 5], ["lata_familiar", 3], ["hatch", 2], ["sedan", 2], ["cupe", 1], ["buggy", 1]]},
	"galpon": {"ancho": 7.0, "fondo": 10.0, "alto": 3.4, "porton": [4.0, 3.0], "hoja": ["hoja_granero", 2.5], "cobija": 4.2, "cuarto": "taller",
		"autos": [["tractor", 5], ["camioneta", 3], ["rural", 1]]},
}
const GROSOR := 0.16
const PASO_COOP := 4.1  # de un garage de la cooperativa al siguiente

## Lo que choca de cada pieza nueva: [centro, tamaño] (se suma a lo de barrio_casas.gd)
const PUESTO := [[Vector3(0, 0.45, 0.5), Vector3(2.5, 0.9, 1.1)], [Vector3(0, 1.2, -0.75), Vector3(2.6, 2.4, 0.12)]]  # mostrador y fondo
const CHOQUES := {
	"bicicletero": [[Vector3(0, 0.3, 0), Vector3(2.3, 0.6, 0.5)]],
	"parada": [[Vector3(0, 1.2, -1.1), Vector3(4.9, 2.4, 0.25)], [Vector3(-2.3, 1.2, -0.3), Vector3(0.25, 2.4, 1.6)], [Vector3(2.3, 1.2, -0.3), Vector3(0.25, 2.4, 1.6)]],
	"poste": [[Vector3(0, 3, 0), Vector3(0.3, 6, 0.3)]], "buzon": [[Vector3(0, 0.6, 0), Vector3(0.35, 1.2, 0.3)]],
	"cantero": [[Vector3(0, 0.25, 0), Vector3(1.0, 0.5, 1.0)]],
	"barrera": [[Vector3(0, 0.6, 0), Vector3(0.4, 1.2, 0.4)]], "bloque": [[Vector3(0, 0.4, 0), Vector3(0.6, 0.8, 1.5)]],
	"bolsas_arena": [[Vector3(0, 0.45, 0), Vector3(2.6, 0.9, 0.6)]],
	"obra": [[Vector3(-2.3, 0.5, 0), Vector3(0.4, 1.0, 4.0)], [Vector3(0, 0.5, -1.8), Vector3(5.0, 1.0, 0.4)]],
	"tablas": [[Vector3(0, 0.25, 0), Vector3(1.0, 0.5, 2.8)]],
	"gallinero": [[Vector3(0, 0.7, 0), Vector3(1.7, 1.4, 1.1)], [Vector3(2.0, 0.5, 0), Vector3(2.3, 1.0, 1.4)]],
	"invernadero": [[Vector3(0, 0.9, 0), Vector3(2.6, 1.8, 3.8)]],
	"pozo": [[Vector3(0, 0.5, 0), Vector3(1.4, 1.0, 1.4)]], "mesa_patio": [[Vector3(0, 0.4, 0), Vector3(1.7, 0.8, 1.6)]],
	"arena": [],
	"puesto_verdura": PUESTO, "puesto_ropa": PUESTO, "puesto_repuestos": PUESTO, "puesto_trastos": PUESTO,
	"puesto_volcado": [[Vector3(0, 0.4, 0.1), Vector3(2.4, 0.8, 0.8)]],
	"arco_futbol": [[Vector3(-1.5, 1, 0), Vector3(0.12, 2, 0.12)], [Vector3(1.5, 1, 0), Vector3(0.12, 2, 0.12)]],
	"alamo": [[Vector3(0, 1.5, 0), Vector3(0.5, 3, 0.5)]],
}

## Lo común de cada barrio (metros del plano de datos/barrios.gd). Todo opcional:
##   cooperativas [x, z, giro, cuántos]     garages [clase, x, z, giro, opciones]     piezas [pieza, x, z, giro]
##   autos [modelo o lista, x, z, giro, "sano"/"calle"/"roto", probabilidad]          bicis [x, z, giro, "pared"/"tirada", lado]
##   zonas [tipo, Rect2]    (tipos en vestir_barrio.gd, _zona)
## Se circula por la derecha: en una calle que va de oeste a este, los de la vereda norte miran al oeste (giro 90).
const COMUNES := ["lata", "lata", "lata_familiar", "hatch", "sedan", "rural"]
const BARRIOS := {
	"dachas": {
		"piezas": [["poste", 3, 37, 0], ["poste", 31, 37, 0], ["poste", 87, 37, 0], ["poste", 109, 37, 0], ["parada", 51.4, 76.4, 90], ["bicicletero", 48.6, 20.6, 0]],
		"autos": [[COMUNES, 34, 37.3, 90, "calle", 0.7], [COMUNES, 80, 37.3, 90, "calle", 0.6], [COMUNES, 12, 42.8, -90, "calle", 0.6], [COMUNES, 99, 42.8, -90, "calle", 0.5],
			["reparto", 67.6, 14, 0, "calle", 0.8]],
		"zonas": [["fondo_tienda", Rect2(44, 5, 6, 12)], ["juegos", Rect2(40.5, 72.4, 9.6, 8.6)], ["kvas", Rect2(58, 36, 7, 3)], ["obra", Rect2(60, 65.5, 7, 13)], ["contenedores", Rect2(41, 46, 3.4, 8)]],
	},
	"microdistrito": {
		"cooperativas": [[54.3, 102.25, 90, 6]],
		"piezas": [["poste", 3, 50.6, 0], ["poste", 40, 50.6, 0], ["poste", 80, 50.6, 0], ["poste", 117, 50.6, 0], ["parada", 30, 48.6, 0], ["parada", 88, 61.4, 180],
			["bicicletero", 73.6, 62.6, 0], ["bicicletero", 48.5, 19.8, 0], ["bicicletero", 40, 62, 0]],
		"autos": [["patrullero", 9, 57.6, -90, "calle"], ["ambulancia", 31, 57.6, -90, "calle"], [COMUNES, 17, 52.4, 90, "calle", 0.7], [COMUNES, 24, 52.4, 90, "calle", 0.5],
			[COMUNES, 71, 52.4, 90, "calle", 0.7], [COMUNES, 93, 52.4, 90, "calle", 0.7], [COMUNES, 105, 52.4, 90, "roto", 0.7], [COMUNES, 78, 57.6, -90, "calle", 0.6],
			["bus", 47, 57.4, -90, "calle", 0.7], [COMUNES, 62.2, 95, 0, "calle", 0.7], ["reparto", 98, 72, 0, "calle", 0.8]],
		"zonas": [["patio_bloque", Rect2(14, 21, 18, 26)], ["patio_bloque", Rect2(89, 21, 18, 26)], ["juegos", Rect2(36, 22, 9, 20)], ["juegos", Rect2(76, 22, 9, 24)], ["contenedores", Rect2(2, 40, 7, 4)],
			["contenedores", Rect2(111, 40, 7, 4)], ["obra", Rect2(66, 88, 14, 14)], ["patio_bloque", Rect2(4, 78, 38, 10)], ["fondo_tienda", Rect2(82, 77, 14, 8)], ["vereda", Rect2(64, 63, 11, 4)]],
	},
	"koljos": {
		"garages": [["galpon", 66.5, 21.5, 0, {"hay": "auto", "modelo": "tractor"}], ["galpon", 36, 70, 90, {}]],
		"piezas": [["poste", 3, 36.8, 0], ["poste", 34, 36.8, 0], ["poste", 70, 36.8, 0], ["poste", 101, 36.8, 0], ["parada", 48, 70, 90], ["bicicletero", 45, 19, 0], ["bicicletero", 20, 43.6, 0]],
		"autos": [["camioneta", 71, 30, 8, "calle", 0.8], ["tractor", 58, 58.4, 4, "calle"], ["acoplado", 58, 64.4, 2, "sano"], [COMUNES, 15, 42.7, -90, "calle", 0.6], ["lata_cargada", 38, 37.4, 90, "calle", 0.7]],
		"zonas": [["granja", Rect2(59.6, 55.4, 10.5, 10)], ["granja", Rect2(32, 6, 13, 13)], ["patio_bloque", Rect2(2, 57, 34, 8)], ["contenedores", Rect2(20, 47, 3.4, 8)]],
	},
	"avenida": {
		"cooperativas": [[62.5, 68, 0, 5]],
		"piezas": [["poste", 20, 31.4, 0], ["poste", 78, 31.4, 0], ["poste", 58.4, 48, 0], ["poste", 45.4, 64, 0], ["parada", 61.6, 42.6, 180], ["parada", 40, 80.4, 0], ["bicicletero", 36.5, 25, 90], ["bicicletero", 24.5, 25.6, 0],
			["bicicletero", 78, 43, 0], ["bicicletero", 43, 42.8, 0], ["bicicletero", 46.3, 79.6, -90],
			["arco_futbol", 18.6, 65, 90], ["arco_futbol", 29, 65, -90], ["alamo", 33.8, 66.6, 20], ["alamo", 37.8, 68, 140], ["alamo", 41.7, 68.6, 250], ["alamo", 45.6, 69, 70]],
		"autos": [["ambulancia", 16, 33.4, 90, "calle", 0.8], [COMUNES, 24, 33.4, 90, "calle", 0.7], [COMUNES, 32, 33.4, 90, "calle", 0.7], [COMUNES, 72, 33.4, 90, "calle", 0.7], [COMUNES, 80, 33.4, 90, "roto", 0.8],
			["bus", 64, 38.4, -90, "calle", 0.8], [COMUNES, 20, 38.6, -90, "calle", 0.7], [COMUNES, 43, 38.6, -90, "calle", 0.7], [COMUNES, 76, 38.6, -90, "calle", 0.6], ["reparto", 65.2, 14, 8, "calle"], ["camioneta", 82, 69.4, 82, "calle", 0.8],
			[COMUNES, 16.4, 80, 87, "calle", 0.8], [COMUNES, 21.8, 80.2, 92, "calle", 0.8]],
		"zonas": [["vereda", Rect2(25, 28.6, 9, 3)], ["vereda", Rect2(67, 28.4, 7, 3)], ["vereda", Rect2(25, 41.4, 10, 4)], ["vereda", Rect2(41, 41.4, 7.6, 4)], ["kvas", Rect2(35, 28, 8, 3.4)],
			["fondo_tienda", Rect2(40, 1, 20, 6.4)], ["fondo_tienda", Rect2(12, 53, 13, 6)], ["fondo_tienda", Rect2(65, 53, 13, 5.4)], ["fondo_tienda", Rect2(75, 8, 12, 6.4)], ["fondo_tienda", Rect2(35, 47.6, 7, 4)],
			["contenedores", Rect2(23, 14, 3.4, 8)], ["contenedores", Rect2(61.6, 45, 3.4, 7)], ["contenedores", Rect2(80, 62, 3.6, 7)], ["juegos", Rect2(30, 51, 17, 12)], ["patio_bloque", Rect2(80, 44.4, 14, 12)], ["patio_bloque", Rect2(4, 5, 18, 10)],
			["patio_bloque", Rect2(56, 75.4, 32, 6)], ["huertas", Rect2(83, 58, 9, 12)], ["huertas", Rect2(2, 44, 10, 14)], ["obra", Rect2(3, 61, 10, 10)]],
		# la feria, a los lados del sendero que va de la avenida a la obra (el mismo recorrido que en plantas_tiendas.gd)
		"feria": {"paso": [49, 75, 38, 74.6, 27, 75, 17, 72], "xs": [43.5, 39.5, 35.5, 31.5, 27.5, 23.5],
			"norte": ["verdura", "verdura", "ropa", "repuestos", "trastos", "trastos"], "sur": ["verdura", "ropa", "ropa", "repuestos", "volcado", "trastos"],
			"choque": ["sedan", 14], "contenedor": [19.6, 77.2, 170]},
		# el paseo (bancos mirando al sendero, a la sombra de los álamos) y la canchita
		"rect_sueltos": Rect2(16, 59, 32, 12),
		"sueltos": [["banco_plaza", 36.6, 65.6, 158], ["urna", 35.2, 65.2, 158], ["banco_plaza", 43.6, 67.3, 180], ["urna", 45, 67.3, 180], ["mesa_ajedrez", 39.9, 67.4, 90],
			["banco_plaza", 22.4, 60.6, 0], ["banco_plaza", 25.4, 60.6, 0], ["urna", 23.9, 60.6, 0], ["pelota", 27.6, 64.2, 0]],
	},
}


static func elegir(lista: Array, r: RandomNumberGenerator) -> String:
	var total := 0.0
	for q in lista:
		total += float(q[1])
	var n := r.randf() * total
	for q in lista:
		n -= float(q[1])
		if n <= 0.0:
			return q[0]
	return lista[0][0]

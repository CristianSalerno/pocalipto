extends RefCounted
## LOS LUGARES NUEVOS (27/12/2026): Kremlin, escuela, hospital, metro, prisión, sanatorio... y las casas quemadas o partidas.
## Aquí cada cuarto se escribe como un rectángulo y el plano de letras (datos/plantas_casas.gd) sale solo:
##   tam       [ancho, fondo] en metros. Norte arriba, la fachada mira al SUR
##   pisos     [{r: [[tipo, x, y, ancho, fondo]...], puertas, arcos, portones, vidrieras, huecos}]
##   subidas   [[x, y, hasta]]  escalera en U de 4 x 4 (se entra por la fila de abajo), del piso 0 al piso "hasta"
##   rampas    [[piso, x, y, "n"|"s"...]]  escalera recta de 4 casillas de largo
##   fijos     [pieza, x, y, z, giro, piso]  piezas grandes de Blender, con su choque (CHOQUES)
##   usos      [clase, x, y, z, datos]  lo que se toca con E: scripts/modulos/lugares.gd
##   hojas, vidrieras, ventana_de, tapa_de: datos/huecos.gd
##   base      a qué altura va el suelo (1.1 un vagón, -12 el metro)
## Una casa de siempre con "!quemada" detrás ("dacha!quemada") es la misma, después del incendio.

const Casas = preload("res://datos/plantas_casas.gd")
const Tiendas = preload("res://datos/plantas_tiendas.gd")

const CIEGOS := ["frigorifica", "quirofano", "morgue", "cine", "vapor", "arsenal", "metro", "vestibulo", "tunel", "maquinaria", "calderas", "torre_ciega"]  # sin ventanas
const HONDO := -12.0

const PIELES := {
	"kremlin": {"muro": "ladrillo", "tintes": ["c4604a", "b5553f"], "marco": ["e6d9b8"], "techo": "chapa_techo", "tinte_techo": ["56705c"], "ventana": "ventana_simple", "piso_techo": "revoque"},
	"catedral": {"muro": "revoque", "tintes": ["e6d9b8", "dcc79a"], "marco": ["f2ead6"], "techo": "chapa_techo", "tinte_techo": ["56705c"], "ventana": "ventana_moldura", "piso_techo": "revoque"},
	"palacio": {"muro": "revoque", "tintes": ["d8a94e", "cfa060"], "marco": ["f2ead6"], "techo": "chapa_techo", "tinte_techo": ["7c2a22"], "ventana": "ventana_moldura", "piso_techo": "revoque"},
	"quemado": {"muro": "revoque", "tintes": ["5a4c42", "4c443e"], "marco": ["3a322c"], "techo": "brea", "tinte_techo": ["ffffff"], "ventana": "ventana_simple", "piso_techo": "revoque"},
	"quemado_tabla": {"muro": "tabla", "tintes": ["43372f", "37302b"], "marco": ["2c2622"], "techo": "brea", "tinte_techo": ["ffffff"], "ventana": "ventana_tallada", "piso_techo": "tabla"},
	"sanitario": {"muro": "revoque", "tintes": ["b9cbc4", "c9cfae"], "marco": ["efe6cf"], "techo": "chapa_techo", "tinte_techo": ["6f6a62"], "ventana": "ventana_simple", "piso_techo": "revoque"},
	"rosa": {"muro": "revoque", "tintes": ["d9a58c", "cf9a86"], "marco": ["f2ead6"], "techo": "chapa_techo", "tinte_techo": ["56705c"], "ventana": "ventana_moldura", "piso_techo": "revoque"},
	"rojo": {"muro": "ladrillo", "tintes": ["d08a70", "c47a62"], "marco": ["e6d9b8"], "techo": "chapa_techo", "tinte_techo": ["7c2a22"], "ventana": "ventana_simple", "piso_techo": "revoque"},
	"vagon": {"muro": "tabla", "tintes": ["56704f", "7a4a38", "4f6272"], "marco": ["c9b98f"], "techo": "chapa_techo", "tinte_techo": ["6f6a62"], "ventana": "ventana_simple", "piso_techo": "tabla"},
	"obra": {"muro": "panel", "tintes": ["d2cdc2"], "marco": ["8a847a"], "techo": "brea", "tinte_techo": ["ffffff"], "ventana": "ventana_panel", "piso_techo": "panel"},
	"hondo": {"muro": "panel", "tintes": ["8a847a"], "marco": ["c98f2b"], "techo": "brea", "tinte_techo": ["ffffff"], "ventana": "ventana_simple", "piso_techo": "panel"},
}

## Lo que choca de cada pieza fija: [x, y, z, ancho, alto, fondo] desde su origen.
const CHOQUES := {
	"columna_metro": [[-0.36, 0, -0.36, 0.72, 2.8, 0.72]], "torniquete": [[-0.15, 0, -0.5, 0.3, 1.1, 1.0]], "iconostasio": [[-3.05, 0, -0.12, 2.35, 2.8, 0.24], [0.7, 0, -0.12, 2.35, 2.8, 0.24]],
	"escalera_mecanica": [[-1.9, 0, -3.0, 0.5, 1.1, 6.0], [1.4, 0, -3.0, 0.5, 1.1, 6.0], [-1.9, 0, -3.0, 3.8, 1.1, 0.4]],
	"fila_cine": [[-1.14, 0, -0.29, 2.28, 0.9, 0.58]], "pantalla_cine": [[-4.2, 0, -0.1, 8.4, 2.8, 0.5]], "estufa_banya": [[-0.65, 0, -0.5, 1.3, 2.4, 1.0]], "banco_banya": [[-1.5, 0, -1.35, 3.0, 1.0, 1.6]],
	"nichos_morgue": [[-1.3, 0, -1.0, 2.6, 2.0, 1.1]], "mesa_quirofano": [[-0.4, 0, -0.9, 0.8, 0.95, 1.8]], "tina_sanatorio": [[-0.43, 0, -0.9, 0.86, 0.7, 1.8]], "puesto_mercado": [[-1.25, 0, -0.44, 2.5, 1.1, 0.88]],
	"camion_bomberos": [[-1.15, 0, -3.9, 2.3, 2.6, 7.4]], "tubo_bomberos": [[-0.12, 0, -0.12, 0.24, 5.6, 0.24]], "casillero_cartas": [[-1.0, 0, -0.16, 2.0, 2.0, 0.34]], "mesa_comite": [[-4.6, 0, -0.65, 9.2, 0.8, 1.3]],
	"escano": [[-1.22, 0, -0.4, 2.44, 0.9, 0.9]], "atril": [[-0.4, 0, -0.29, 0.8, 1.2, 0.6]], "estante_armas": [[-1.0, 0, -0.21, 2.0, 2.0, 0.42]], "pilar_obra": [[-0.2, 0, -0.2, 0.4, 3.0, 0.4]],
	"reja_celda": [[-0.5, 0, -0.06, 1.0, 2.7, 0.12]], "tope_via": [[-1.1, 0, -1.3, 1.3, 1.1, 2.6]], "taquilla_feria": [[-1.2, 0, -1.2, 2.4, 3.0, 2.4]], "derrumbe": [],
}

const LISTA := {
	# ------------------------------------------------------------ EL KREMLIN DEL PUEBLO (cerrado al pueblo)
	"k_puerta": {"nombre": "the Clock Tower", "pieles": ["kremlin"], "sin_hojas": true, "sin_tapas": true, "almenas": ["n", "s", "e", "o"], "tam": [10, 10], "pisos": [
			{"r": [["cuerpo_guardia", 0, 0, 3, 10], ["paso", 3, 0, 4, 10], ["torre", 7, 0, 3, 10]], "puertas": ["2,7,e", "7,7,o"]},
			{"r": [["torre", 0, 0, 10, 10]]}, {"r": [["torre", 0, 0, 10, 10]], "arcos": ["0,5,o", "9,5,e"]}, {"r": [["torre", 0, 0, 10, 10]]},
			{"r": [["maquinaria", 0, 0, 10, 10]]}, {"r": [["adarve", 0, 0, 10, 10]]}],
		"rampas": [[0, 9, 3, "n"], [1, 4, 3, "n"], [2, 6, 3, "s"], [3, 4, 3, "n"], [4, 6, 3, "s"]], "tejados": [],
		"piezas": [["reloj", 5, 13.5, 10.14, 0, 4], ["reloj", 5, 13.5, -0.14, 180, 4], ["reloj", 10.14, 13.5, 5, 90, 4], ["reloj", -0.14, 13.5, 5, -90, 4],
			["pilar_obra", 1.2, 15, 1.2, 0, 9], ["pilar_obra", 8.8, 15, 1.2, 0, 9], ["pilar_obra", 1.2, 15, 8.8, 0, 9], ["pilar_obra", 8.8, 15, 8.8, 0, 9], ["aguja", 5, 18.3, 5, 0, 9, 1.2]]},
	"k_catedral": {"nombre": "the Cathedral of the Five-Year Domes", "pieles": ["catedral"], "sin_tapas": true, "tam": [21, 17], "pisos": [
			{"r": [["nave", 0, 3, 21, 14], ["nave", 5, 0, 11, 3]], "puertas": ["10,16,s", "11,16,s"], "arcos": ["10,3,n"]},
			{"r": [["nave", 0, 3, 21, 14]], "huecos": [[0, 3, 21, 11]]}, {"r": [["nave", 0, 3, 21, 14]], "huecos": [[0, 3, 21, 14]]}],
		"subidas": [[0, 10, 1]], "ventana_de": {"nave": "ventana_vitral"}, "cielo_abierto": Rect2i(15, 11, 3, 3),
		"tejados": [{"r": [0, 3, 21, 14], "y": 9.0, "tipo": "plano", "alto": 0.8, "hoyo": Rect2(15.1, 11.1, 2.8, 2.8)}, {"r": [5, 0, 11, 3], "y": 3.0, "tipo": "agua_n", "alto": 1.2, "piso": 1}],
		"piezas": [["portico", 11.0, 0, 17.0, 0, 9], ["cupula_grande", 10.5, 9.1, 10.0, 0, 9, 1.35], ["cupula_roja", 4.0, 9.1, 6.4, 0, 9, 1.3], ["cupula_azul", 17.0, 9.1, 6.4, 0, 9, 1.3],
			["cupula_ocre", 4.0, 9.1, 13.6, 0, 9, 1.3], ["cupula_rota", 16.5, 9.1, 12.5, 200, 9, 1.3]],
		"fijos": [["iconostasio", 6.6, 0, 3.6, 0, 0], ["iconostasio", 14.4, 0, 3.6, 0, 0], ["columna_metro", 6, 0, 8, 0, 0], ["columna_metro", 15, 0, 8, 0, 0], ["columna_metro", 6, 0, 13, 0, 0], ["columna_metro", 15, 0, 13, 0, 0],
			["columna_metro", 6, 3, 8, 0, 0], ["columna_metro", 15, 3, 8, 0, 0], ["columna_metro", 6, 3, 13, 0, 0], ["columna_metro", 15, 3, 13, 0, 0], ["columna_metro", 6, 6, 8, 0, 0], ["columna_metro", 15, 6, 8, 0, 0], ["columna_metro", 6, 6, 13, 0, 0], ["columna_metro", 15, 6, 13, 0, 0],
			["derrumbe", 17.6, 0, 12.4, 40, 0], ["atril", 10.5, 0, 5.4, 180, 0]],
		"libre": [[9, 4, 3, 13, 0], [5, 0, 11, 3, 0]], "usos": [["viaje", 7.0, 0, 1.4, ["k_tuneles", 2.5, 33.5, "Open the crypt hatch"]]]},
	"k_campanario": {"nombre": "the bell tower", "pieles": ["catedral"], "sin_tapas": true, "tam": [6, 6], "pisos": [
			{"r": [["campanario", 0, 0, 6, 6]], "puertas": ["2,5,s"]}, {"r": [["campanario", 0, 0, 6, 6]]}, {"r": [["campanario", 0, 0, 6, 6]]}, {"r": [["campanario", 0, 0, 6, 6]]}, {"r": [["terraza", 0, 0, 6, 6]]}],
		"subidas": [[1, 0, 4]], "tejados": [{"r": [0, 0, 6, 6], "y": 15.5, "tipo": "plano", "alto": 0.5}],
		"piezas": [["pilar_obra", 0.3, 12, 0.3, 0, 9, 1.05], ["pilar_obra", 5.7, 12, 0.3, 0, 9, 1.05], ["pilar_obra", 0.3, 12, 5.7, 0, 9, 1.05], ["pilar_obra", 5.7, 12, 5.7, 0, 9, 1.05], ["cupula_ocre", 3, 15.6, 3, 0, 9, 1.7], ["campana", 3, 16.2, 4.5, 0, 4, 0.75]],
		"usos": [["campana", 3.0, 12, 4.4, []]]},
	"k_palacio": {"nombre": "the Palace of the Committee", "pieles": ["palacio"], "rotulo": ["ДВОРЕЦ КОМИТЕТА", "All in favour? There is no other button."], "tam": [30, 16], "pisos": [
			{"r": [["salon", 0, 0, 16, 10], ["escalera", 16, 0, 5, 10], ["despacho", 21, 0, 9, 5], ["oficina", 21, 5, 9, 5], ["oficina", 0, 10, 5, 6], ["deposito", 5, 10, 5, 6], ["recibidor", 10, 10, 10, 6], ["sala", 20, 10, 10, 6]],
				"puertas": ["14,15,s", "15,15,s", "12,10,n", "13,10,n", "21,2,o", "21,7,o", "2,10,n", "10,13,o", "20,13,o"], "arcos": ["17,10,n", "18,10,n"]},
			{"r": [["salon", 0, 0, 16, 10], ["escalera", 16, 0, 5, 10], ["despacho", 21, 0, 9, 5], ["oficina", 21, 5, 9, 5], ["despacho", 0, 10, 5, 6], ["sala_comite", 5, 10, 15, 6], ["dormitorio", 20, 10, 10, 6]],
				"puertas": ["21,2,o", "21,7,o", "17,10,n", "18,10,n", "5,13,o", "20,13,o"], "huecos": [[0, 0, 16, 10]]}],
		"subidas": [[16, 0, 1]], "tejados": [{"r": [0, 0, 30, 16], "y": 6.0, "tipo": "cuatro", "alto": 3.0}], "piezas": [["portico", 15.0, 0, 16.0, 0, 9]],
		"fijos": [["atril", 1.6, 0, 5, 90, 0], ["retrato", 0.2, 1.6, 5, 90, 0], ["mesa_comite", 12.5, 3, 12.6, 0, 1],
			["escano", 5, 0, 1.7, -90, 0], ["escano", 5, 0, 4.4, -90, 0], ["escano", 5, 0, 7.6, -90, 0], ["escano", 7, 0, 1.7, -90, 0], ["escano", 7, 0, 4.4, -90, 0], ["escano", 7, 0, 7.6, -90, 0],
			["escano", 9, 0, 1.7, -90, 0], ["escano", 9, 0, 4.4, -90, 0], ["escano", 9, 0, 7.6, -90, 0], ["escano", 11, 0, 1.7, -90, 0], ["escano", 11, 0, 4.4, -90, 0]],
		"libre": [[2, 4, 13, 2, 0], [12, 6, 4, 4, 0]], "usos": [["voto", 1.6, 0, 5.9, []], ["viaje", 8.6, 0, 11.0, ["k_tuneles", 43.5, 43.4, "Move the crate off the trapdoor"]]]},
	"k_arsenal": {"nombre": "the Arsenal", "pieles": ["kremlin"], "rotulo": ["АРСЕНАЛ", "Weapons against form 27-B, stamped. One per citizen."], "sin_tapas": true, "tam": [14, 8], "pisos": [
			{"r": [["cuerpo_guardia", 0, 0, 5, 8], ["arsenal", 5, 0, 9, 8]], "puertas": ["2,7,s", "5,4,o"]}],
		"hojas": {"2,7,s,0": "hierro", "5,4,o,0": "blindada+tramite"}, "tapa_de": {"cuerpo_guardia": "reja"},
		"tejados": [{"r": [0, 0, 14, 8], "y": 3.0, "tipo": "cuatro", "alto": 2.4}], "piezas": [["portal", 2.5, 0, 8.0, 0, 0]],
		"fijos": [["estante_armas", 7.5, 0, 0.4, 0, 0], ["estante_armas", 9.8, 0, 0.4, 0, 0], ["estante_armas", 12.1, 0, 0.4, 0, 0]], "libre": [[5, 3, 5, 3, 0]], "usos": [["tesoro", 9.5, 0, 2.2, ["asalto", "balas_fusil", "cerrojo", "cartuchos"]]]},
	"k_tuneles": {"nombre": "the tunnels", "pieles": ["hondo"], "base": HONDO, "sin_ventanas": true, "sin_tapas": true, "tam": [47, 46], "pisos": [
			{"r": [["tunel", 1, 32, 45, 3], ["tunel", 27, 1, 3, 31], ["tunel", 42, 35, 3, 10], ["celda", 16, 25, 11, 7], ["arsenal", 30, 16, 8, 7]],
				"puertas": ["27,28,o", "29,19,e"], "arcos": ["28,31,s", "43,34,s"]}],
		"hojas": {"27,28,o,0": "reja", "29,19,e,0": "hermetica"}, "tejados": [], "piezas": [],
		"usos": [["viaje", 2.5, 0, 33.5, ["k_catedral", 7.0, 1.4, "Climb to the cathedral"]], ["viaje", 43.5, 0, 43.8, ["k_palacio", 8.6, 11.8, "Climb to the palace"]], ["viaje", 28.5, 0, 1.8, ["k_caseta", 2.0, 2.4, "Climb out to the woods"]],
			["luz", 14, 2.5, 33.5, []], ["luz", 34, 2.5, 33.5, []], ["luz", 28.5, 2.5, 12, []], ["luz", 21, 2.5, 28, []], ["luz", 34, 2.5, 19, []]]},
	"k_caseta": {"nombre": "a forester's shed", "pieles": ["tabla"], "tam": [4, 4], "pisos": [{"r": [["tunel", 0, 0, 4, 4]], "puertas": ["1,3,s"]}], "sin_ventanas": true,
		"tejados": [{"r": [0, 0, 4, 4], "y": 3.0, "tipo": "dos_x", "alto": 1.2}], "piezas": [], "usos": [["viaje", 2.0, 0, 1.0, ["k_tuneles", 28.5, 2.6, "Go down the old shaft"]]]},
	# ------------------------------------------------------------ CENTRO DEL DISTRITO
	"escuela": {"nombre": "School No. 3", "pieles": ["rosa", "oficial"], "rotulo": ["ШКОЛА № 3", "Knowledge is power. Power is out."], "tam": [40, 16], "pisos": [
			{"r": [["aula", 0, 0, 8, 6], ["aula", 8, 0, 8, 6], ["escalera", 16, 0, 4, 6], ["aula", 20, 0, 8, 6], ["pasillo", 0, 6, 28, 3], ["cocina_popular", 0, 9, 5, 7], ["comedor_popular", 5, 9, 9, 7],
				["recibidor", 14, 9, 5, 7], ["oficina", 19, 9, 5, 7], ["bano", 24, 9, 4, 7], ["gimnasio", 28, 2, 12, 12]],
				"puertas": ["16,15,s", "17,15,s", "6,5,s", "14,5,s", "22,5,s", "5,12,o", "9,9,n", "21,9,n", "26,9,n", "28,7,o", "28,8,o", "34,13,s", "0,7,o"], "arcos": ["16,9,n", "17,9,n", "17,5,s", "18,5,s"]},
			{"r": [["aula", 0, 0, 8, 6], ["aula", 8, 0, 8, 6], ["escalera", 16, 0, 4, 6], ["aula", 20, 0, 8, 6], ["pasillo", 0, 6, 28, 3], ["aula", 0, 9, 9, 7], ["despacho", 9, 9, 5, 7], ["sala", 14, 9, 5, 7], ["aula", 19, 9, 9, 7], ["gimnasio", 28, 2, 12, 12]],
				"puertas": ["6,5,s", "14,5,s", "22,5,s", "4,9,n", "11,9,n", "16,9,n", "23,9,n"], "arcos": ["17,5,s", "18,5,s"], "huecos": [[28, 2, 12, 12]]}],
		"subidas": [[16, 0, 1]], "tejados": [{"r": [0, 0, 28, 16], "y": 6.0, "tipo": "cuatro", "alto": 2.6}, {"r": [28, 2, 12, 12], "y": 6.0, "tipo": "plano", "alto": 0.6}], "piezas": [["portal", 17.0, 0, 16.0, 0, 0]]},
	"hospital": {"nombre": "the District Hospital", "pieles": ["sanitario"], "rotulo": ["БОЛЬНИЦА", "Please die in alphabetical order."], "tam": [24, 15], "pisos": [
			{"r": [["consultorio", 0, 0, 5, 6], ["consultorio", 5, 0, 5, 6], ["escalera", 10, 0, 4, 6], ["farmacia", 14, 0, 5, 6], ["deposito", 19, 0, 5, 6], ["pasillo", 0, 6, 24, 3], ["oficina", 0, 9, 6, 6], ["espera", 6, 9, 9, 6], ["bano", 15, 9, 3, 6], ["morgue", 18, 9, 6, 6]],
				"puertas": ["10,14,s", "11,14,s", "2,5,s", "7,5,s", "16,5,s", "21,5,s", "3,9,n", "16,9,n", "20,9,n", "23,7,e"], "arcos": ["10,9,n", "11,9,n", "11,5,s", "12,5,s"]},
			{"r": [["enfermeria", 0, 0, 10, 6], ["escalera", 10, 0, 4, 6], ["enfermeria", 14, 0, 10, 6], ["pasillo", 0, 6, 24, 3], ["quirofano", 0, 9, 8, 6], ["consultorio", 8, 9, 5, 6], ["enfermeria", 13, 9, 8, 6], ["bano", 21, 9, 3, 6]],
				"puertas": ["7,5,s", "16,5,s", "4,9,n", "5,9,n", "10,9,n", "16,9,n", "22,9,n"], "arcos": ["11,5,s", "12,5,s"]},
			{"r": [["enfermeria", 0, 0, 10, 6], ["escalera", 10, 0, 4, 6], ["enfermeria", 14, 0, 10, 6], ["pasillo", 0, 6, 24, 3], ["despacho", 0, 9, 7, 6], ["cuartel", 7, 9, 6, 6], ["enfermeria", 13, 9, 8, 6], ["bano", 21, 9, 3, 6]],
				"puertas": ["7,5,s", "16,5,s", "3,9,n", "9,9,n", "16,9,n", "22,9,n"], "arcos": ["11,5,s", "12,5,s"]}],
		"subidas": [[10, 0, 2]], "tejados": [{"r": [0, 0, 24, 15], "y": 9.0, "tipo": "plano", "alto": 0.8}], "piezas": [["portal", 11.0, 0, 15.0, 0, 0]],
		"fijos": [["nichos_morgue", 20, 0, 13.7, 180, 0], ["nichos_morgue", 22.7, 0, 13.7, 180, 0], ["mesa_quirofano", 4.2, 3, 12.4, 0, 1]]},
	"cine": {"nombre": "the October Cinema", "rotulo": ["КИНО", "Tonight: the film. Tomorrow: the same film, longer."], "pieles": ["oficial"], "tam": [18, 18], "pisos": [
			{"r": [["cine", 0, 0, 18, 12], ["escalera", 0, 12, 4, 6], ["recibidor", 4, 12, 10, 6], ["bano", 14, 12, 4, 6]], "puertas": ["8,17,s", "9,17,s", "7,12,n", "10,12,n", "4,16,o", "14,15,o", "0,2,o"]},
			{"r": [["cine", 0, 0, 18, 12], ["escalera", 0, 12, 4, 6], ["taller", 4, 12, 14, 6]], "puertas": ["4,16,o"], "huecos": [[0, 0, 18, 12]]}],
		"subidas": [[0, 12, 1]], "tejados": [{"r": [0, 0, 18, 18], "y": 6.0, "tipo": "plano", "alto": 0.9}],
		"piezas": [["portal", 9.0, 0, 18.0, 0, 0], ["letras_cine", 9.0, 4.0, 18.14, 0, 1]],
		"fijos": [["pantalla_cine", 9, 0.3, 0.3, 0, 0], ["fila_cine", 5.4, 0, 4.4, 0, 0], ["fila_cine", 12.6, 0, 4.4, 0, 0], ["fila_cine", 5.4, 0, 5.8, 0, 0], ["fila_cine", 12.6, 0, 5.8, 0, 0], ["fila_cine", 5.4, 0, 7.2, 0, 0], ["fila_cine", 12.6, 0, 7.2, 0, 0],
			["fila_cine", 5.4, 0, 8.6, 0, 0], ["fila_cine", 12.6, 0, 8.6, 0, 0], ["fila_cine", 3.0, 0, 5.8, 0, 0], ["fila_cine", 15.0, 0, 5.8, 0, 0], ["fila_cine", 3.0, 0, 7.2, 0, 0], ["fila_cine", 15.0, 0, 7.2, 0, 0]],
		"libre": [[7, 0, 4, 12, 0]], "usos": [["proyector", 9.0, 3, 12.8, []]]},
	"correos": {"nombre": "the Post Office", "pieles": ["rosa", "sanitario"], "rotulo": ["ПОЧТА", "Your letter is important. It is in a pile."], "tam": [12, 9], "pisos": [
			{"r": [["correo", 0, 4, 12, 5], ["oficina", 0, 0, 5, 4], ["deposito", 5, 0, 7, 4]], "puertas": ["5,8,s", "3,3,s", "8,3,s", "10,0,n"], "vidrieras": ["2,8,s", "9,8,s"]}],
		"tejados": [{"r": [0, 0, 12, 9], "y": 3.0, "tipo": "cuatro", "alto": 2.0}], "piezas": [["portal", 5.5, 0, 9.0, 0, 0]],
		"fijos": [["casillero_cartas", 5.6, 0, 4.32, 0, 0], ["casillero_cartas", 1.4, 0, 4.32, 0, 0], ["casillero_cartas", 10.8, 0, 4.32, 0, 0]], "usos": [["cartas", 5.6, 0, 4.8, []]]},
	"banya": {"nombre": "Public Baths No. 2", "pieles": ["sanitario", "ladrillo"], "rotulo": ["БАНЯ № 2", "All citizens are equal without trousers."], "tam": [16, 12], "pisos": [
			{"r": [["piletas", 0, 0, 9, 6], ["vapor", 9, 0, 7, 6], ["vestuario", 0, 6, 6, 6], ["recibidor", 6, 6, 4, 6], ["calderas", 10, 6, 6, 6]], "puertas": ["7,11,s", "6,9,o", "3,6,n", "7,6,n", "9,3,o", "10,9,o", "13,11,s"]}],
		"hojas": {"9,3,o,0": "", "13,11,s,0": "hierro+candado"}, "ventana_de": {"piletas": "ventana_bloques", "vestuario": "ventana_bloques"},
		"tejados": [{"r": [0, 0, 16, 12], "y": 3.0, "tipo": "plano", "alto": 0.7}], "piezas": [["portal", 7.5, 0, 12.0, 0, 0], ["chimenea", 13, 3.6, 8, 0, 9]],
		"fijos": [["estufa_banya", 14.9, 0, 0.8, 0, 0], ["banco_banya", 11.2, 0, 1.6, 0, 0], ["banco_banya", 15.0, 0, 4.2, -90, 0], ["tina_sanatorio", 1.0, 0, 1.4, 0, 0], ["tina_sanatorio", 3.0, 0, 1.4, 0, 0], ["tina_sanatorio", 5.0, 0, 1.4, 0, 0]],
		"usos": [["estufa", 14.6, 0, 1.6, [12.4, 2.6]]]},
	"mercado": {"nombre": "the Covered Market", "rotulo": ["РЫНОК", "Forty stalls. One potato. Not for sale."], "pieles": ["rojo", "sanitario"], "sin_tapas": true, "tam": [26, 16], "pisos": [
			{"r": [["mercado", 0, 0, 26, 16]], "puertas": ["12,15,s", "13,15,s", "12,0,n", "13,0,n"], "vidrieras": ["3,15,s", "7,15,s", "18,15,s", "22,15,s"]}, {"r": [["mercado", 0, 0, 26, 16]], "huecos": [[0, 0, 26, 16]]}],
		"tejados": [{"r": [0, 0, 26, 16], "y": 6.0, "tipo": "curvo", "alto": 3.6}], "piezas": [["portal", 13.0, 0, 16.0, 0, 0], ["letras_mercado", 13.0, 4.0, 16.14, 0, 1]],
		"fijos": [["puesto_mercado", 3.4, 0, 4, 0, 0], ["puesto_mercado", 6.8, 0, 4, 0, 0], ["puesto_mercado", 10.2, 0, 4, 0, 0], ["puesto_mercado", 15.8, 0, 4, 0, 0], ["puesto_mercado", 19.2, 0, 4, 0, 0], ["puesto_mercado", 22.6, 0, 4, 0, 0],
			["puesto_mercado", 3.4, 0, 9.5, 180, 0], ["puesto_mercado", 6.8, 0, 9.5, 180, 0], ["puesto_mercado", 10.2, 0, 9.5, 180, 0], ["puesto_mercado", 15.8, 0, 9.5, 180, 0], ["puesto_mercado", 19.2, 0, 9.5, 180, 0], ["puesto_mercado", 22.6, 0, 9.5, 180, 0]],
		"libre": [[11, 0, 4, 16, 0]]},
	"bomberos": {"nombre": "Fire Station No. 1", "pieles": ["rojo"], "rotulo": ["ПОЖАРНАЯ ЧАСТЬ", "Report fires in writing, three days ahead."], "tam": [24, 12], "pisos": [
			{"r": [["hangar", 0, 0, 12, 12], ["escalera", 12, 0, 4, 6], ["taller", 16, 0, 4, 6], ["recibidor", 12, 6, 4, 6], ["oficina", 16, 6, 4, 6], ["torre", 20, 0, 4, 6]],
				"puertas": ["14,11,s", "12,8,o", "14,6,n", "16,5,o", "16,8,o", "20,5,o"], "portones": [[1, 11, "s", 4], [7, 11, "s", 4]]},
			{"r": [["cuartel", 0, 0, 12, 12], ["escalera", 12, 0, 4, 6], ["sala", 16, 0, 4, 6], ["cocina", 12, 6, 4, 6], ["bano", 16, 6, 4, 6], ["torre", 20, 0, 4, 6]], "puertas": ["12,4,o", "16,4,o", "14,6,n", "17,6,n"], "huecos": [[9, 1, 2, 2]]},
			{"r": [["torre", 20, 0, 4, 6]]}, {"r": [["torre", 20, 0, 4, 6]]}, {"r": [["terraza", 20, 0, 4, 6]]}],
		"subidas": [[12, 0, 1], [20, 0, 4]], "tejados": [{"r": [0, 0, 20, 12], "y": 6.0, "tipo": "plano", "alto": 0.7, "piso": 2}],
		"piezas": [["portal", 14.5, 0, 12.0, 0, 0]], "fijos": [["camion_bomberos", 3.0, 0, 6.6, 0, 0], ["tubo_bomberos", 10.0, 0, 2.0, 0, 0]], "libre": [[7, 0, 5, 12, 0], [8, 0, 4, 4, 1]], "usos": [["tubo", 10.0, 3, 3.3, [10.0, 3.2]]]},
	"obra": {"nombre": "Block No. 14 (opening in 1986)", "pieles": ["obra"], "sin_ventanas": true, "sin_hojas": true, "tam": [18, 12], "pisos": [
			{"r": [["losa", 0, 0, 18, 12]]}, {"r": [["losa", 0, 0, 18, 12]]}, {"r": [["losa", 0, 0, 18, 12]]}, {"r": [["losa", 0, 0, 13, 12]]}],
		"subidas": [[7, 0, 3]], "tejados": [], "piezas": [], "pilares": [3, 6]},
	"bloque9": {"base_de": "jruschovka", "nombre": "a nine-storey block", "sube": 4, "rotulo": ["ПОДЪЕЗД №1", "The lift will be repaired in the next plan."]},
	"jruschovka_mosaico": {"base_de": "jruschovka", "nombre": "a Khrushchyovka block", "sube": 0, "mosaico": true},
	"ruina": {"nombre": "a collapsed block", "pieles": ["panel"], "sin_hojas": true, "tam": [16, 11], "pisos": [
			{"r": [["cocina", 0, 0, 5, 5], ["pasillo", 5, 0, 6, 5], ["ruina", 11, 0, 5, 5], ["sala", 0, 5, 6, 6], ["escalera", 6, 5, 4, 6], ["dormitorio", 10, 5, 6, 6]],
				"puertas": ["7,10,s", "5,2,o", "6,9,o", "10,9,o"], "arcos": ["7,5,n", "8,5,n", "10,1,e", "10,2,e", "10,3,e", "13,5,n", "14,5,n"]},
			{"r": [["dormitorio", 0, 0, 5, 5], ["pasillo", 5, 0, 6, 5], ["comedor", 0, 5, 6, 6], ["escalera", 6, 5, 4, 6], ["bano", 10, 5, 6, 6]],
				"puertas": ["2,5,n", "5,2,o", "6,9,o", "10,9,o"], "arcos": ["7,5,n", "10,0,e", "10,1,e", "10,2,e", "10,3,e", "12,5,n", "13,5,n", "14,5,n"]}],
		"subidas": [[6, 5, 1]], "tejados": [{"r": [0, 0, 11, 11], "y": 6.0, "tipo": "plano", "alto": 0.5}, {"r": [11, 5, 5, 6], "y": 6.0, "tipo": "plano", "alto": 0.5}],
		"piezas": [["derrumbe", 13.4, 0.6, 2.4, 0, 0], ["derrumbe", 14.6, 0.0, -0.9, 130, 0], ["canto_roto", 11.0, 6.0, 1.0, 90, 9], ["canto_roto", 11.0, 6.0, 3.0, 90, 9], ["canto_roto", 12.5, 6.0, 5.0, 180, 9], ["canto_roto", 14.5, 6.0, 5.0, 180, 9],
			["canto_roto", 11.0, 3.0, 1.5, 90, 1], ["canto_roto", 13.0, 3.0, 5.0, 180, 1]]},
	# ------------------------------------------------------------ TREN Y METRO
	"estacion": {"nombre": "Riverdale-Passenger station", "pieles": ["oficial"], "rotulo": ["ВОКЗАЛ", "All trains are on time. There are no trains."], "tam": [26, 10], "pisos": [
			{"r": [["oficina", 0, 0, 6, 5], ["bano", 0, 5, 6, 5], ["espera", 6, 0, 14, 10], ["kiosco", 20, 0, 6, 5], ["deposito", 20, 5, 6, 5]], "puertas": ["12,9,s", "13,9,s", "12,0,n", "13,0,n", "6,2,o", "6,7,o", "19,2,e", "19,7,e", "2,0,n"]},
			{"r": [["espera", 6, 0, 14, 10]], "huecos": [[6, 0, 14, 10]]}],
		"tejados": [{"r": [6, 0, 14, 10], "y": 6.0, "tipo": "cuatro", "alto": 2.4}, {"r": [0, 0, 6, 10], "y": 3.0, "tipo": "agua_o", "alto": 1.5, "piso": 1}, {"r": [20, 0, 6, 10], "y": 3.0, "tipo": "agua_e", "alto": 1.5, "piso": 1}],
		"piezas": [["portal", 13.0, 0, 10.0, 0, 0], ["reloj", 13.0, 5.0, -0.14, 180, 1, 0.6]]},
	"vagon": {"nombre": "the 17:40 train", "pieles": ["vagon"], "base": 1.1, "sin_tapas": true, "tam": [16, 4], "pisos": [
			{"r": [["vagon", 0, 0, 16, 3], ["escalon", 1, 3, 1, 1], ["escalon", 14, 3, 1, 1]], "puertas": ["1,2,s", "14,2,s"]}],
		"escaleras": [{"piso": 0, "material": "hormigon", "tramos": [{"r": [1, 3, 1, 1], "dir": "n", "de": -1.1, "a": 0.0}, {"r": [14, 3, 1, 1], "dir": "n", "de": -1.1, "a": 0.0}]}],
		"tejados": [{"r": [0, 0, 16, 3], "y": 3.0, "tipo": "curvo", "alto": 0.6}], "piezas": [["bajos_vagon", 8.0, -1.1, 1.5, 0, 0]]},
	"metro_boca": {"nombre": "the metro", "rotulo": ["ВХОД", "Entrance. The exit is still in committee."], "pieles": ["oficial"], "sin_tapas": true, "tam": [8, 8], "pisos": [{"r": [["vestibulo", 0, 0, 8, 8]], "puertas": ["3,7,s", "4,7,s"], "vidrieras": ["1,7,s", "6,7,s"]}],
		"tejados": [{"r": [0, 0, 8, 8], "y": 3.0, "tipo": "cuatro", "alto": 1.4}], "piezas": [["portal", 4.0, 0, 8.0, 0, 0], ["letras_metro", 6.9, 0, 9.4, 0, 0]],
		"fijos": [["escalera_mecanica", 4.0, 0, 3.2, 0, 0]], "libre": [[0, 0, 8, 8, 0]], "usos": [["viaje", 4.0, 0, 5.4, ["metro_anden", 17.0, 14.0, "Walk down the dead escalator"]], ["luz", 4, 2.5, 5.6, []]]},
	"metro_anden": {"nombre": "Unanimity metro station", "pieles": ["hondo"], "base": HONDO, "sin_ventanas": true, "sin_tapas": true, "tam": [38, 16], "pisos": [
			{"r": [["vagon", 1, 0, 18, 3], ["tunel", 19, 0, 19, 3], ["metro", 0, 3, 34, 8], ["cuerpo_guardia", 4, 11, 8, 5], ["vestibulo", 12, 11, 10, 5], ["deposito", 22, 11, 8, 5]],
				"puertas": ["4,2,s", "15,2,s", "11,13,e", "22,13,o"], "arcos": ["15,11,n", "16,11,n", "17,11,n", "18,11,n", "27,3,n", "28,3,n"]}],
		"hojas": {"22,13,o,0": "hermetica", "11,13,e,0": "hierro"}, "tejados": [], "piezas": [],
		"fijos": [["columna_metro", 4, 0, 5, 0, 0], ["columna_metro", 9, 0, 5, 0, 0], ["columna_metro", 14, 0, 5, 0, 0], ["columna_metro", 19, 0, 5, 0, 0], ["columna_metro", 24, 0, 5, 0, 0], ["columna_metro", 30, 0, 5, 0, 0],
			["columna_metro", 4, 0, 9, 0, 0], ["columna_metro", 9, 0, 9, 0, 0], ["columna_metro", 24, 0, 9, 0, 0], ["columna_metro", 30, 0, 9, 0, 0], ["torniquete", 14.4, 0, 12.4, 0, 0], ["torniquete", 15.8, 0, 12.4, 0, 0], ["torniquete", 18.6, 0, 12.4, 0, 0],
			["via", 25, 0, 1.5, 0, 0], ["via", 33, 0, 1.5, 0, 0]],
		"libre": [[12, 11, 10, 5, 0]],
		"usos": [["viaje", 17.0, 0, 15.2, ["metro_boca", 4.0, 6.4, "Climb the dead escalator"]], ["metro", 37.0, 0, 1.5, []], ["luz", 9, 2.6, 7, []], ["luz", 19, 2.6, 7, []], ["luz", 29, 2.6, 7, []], ["luz", 17, 2.6, 13.5, []], ["luz", 9, 2.5, 1.5, []]]},
	# ------------------------------------------------------------ FUERA DEL PUEBLO
	"radio": {"nombre": "Radio Unanimity", "pieles": ["oficial"], "rotulo": ["РАДИО «ЕДИНОГЛАСИЕ»", "One voice. The others are off air."], "tam": [13, 10], "pisos": [
			{"r": [["estudio", 0, 0, 7, 5], ["taller", 7, 0, 6, 5], ["recibidor", 4, 5, 5, 5], ["oficina", 0, 5, 4, 5], ["deposito", 9, 5, 4, 5]], "puertas": ["6,9,s", "5,5,n", "7,5,n", "4,7,o", "9,7,o"]}],
		"hojas": {"5,5,n,0": "acolchada_rota"}, "tejados": [{"r": [0, 0, 13, 10], "y": 3.0, "tipo": "plano", "alto": 0.7}], "piezas": [["portal", 6.5, 0, 10.0, 0, 0], ["antena", 3, 3.0, 3, 0, 9]],
		"libre": [[2, 1, 3, 3, 0]], "usos": [["radio", 3.4, 0, 1.0, []]]},
	"tropa": {"nombre": "Barracks No. 27", "pieles": ["milicia", "ladrillo"], "rotulo": ["КАЗАРМА", "Bed made: hero. Bed unmade: deserter."], "tam": [22, 10], "pisos": [
			{"r": [["cuartel", 0, 0, 9, 6], ["cuartel", 13, 0, 9, 6], ["recibidor", 9, 0, 4, 10], ["arsenal", 0, 6, 5, 4], ["oficina", 5, 6, 4, 4], ["bano", 13, 6, 4, 4], ["cocina_popular", 17, 6, 5, 4]],
				"puertas": ["10,9,s", "11,9,s", "9,3,o", "12,3,e", "9,8,o", "5,8,o", "12,8,e", "19,6,n"]}],
		"hojas": {"10,9,s,0": "hierro", "11,9,s,0": "hierro", "5,8,o,0": "reja+candado"}, "tejados": [{"r": [0, 0, 22, 10], "y": 3.0, "tipo": "cuatro", "alto": 2.2}], "piezas": [["portal", 11.0, 0, 10.0, 0, 0]]},
	"hangar": {"nombre": "the vehicle shed", "pieles": ["chapa"], "sin_ventanas": true, "tam": [18, 13], "pisos": [{"r": [["hangar", 0, 0, 18, 13]], "portones": [[3, 12, "s", 5], [10, 12, "s", 5]], "puertas": ["0,3,o"]}, {"r": [["hangar", 0, 0, 18, 13]], "huecos": [[0, 0, 18, 13]]}],
		"tejados": [{"r": [0, 0, 18, 13], "y": 6.0, "tipo": "curvo", "alto": 2.6}], "piezas": [], "libre": [[3, 3, 5, 10, 0], [10, 3, 5, 10, 0]]},
	"iglesia": {"nombre": "the wooden church", "pieles": ["tronco"], "sin_tapas": true, "tam": [9, 14], "pisos": [
			{"r": [["nave", 0, 3, 9, 9], ["nave", 2, 0, 5, 3], ["recibidor", 2, 12, 5, 2]], "puertas": ["4,13,s", "4,12,n"], "arcos": ["4,3,n"]}, {"r": [["nave", 0, 3, 9, 9]], "huecos": [[0, 3, 9, 9]]}],
		"tejados": [{"r": [0, 3, 9, 9], "y": 6.0, "tipo": "dos_z", "alto": 3.4}, {"r": [2, 0, 5, 3], "y": 3.0, "tipo": "agua_n", "alto": 1.6, "piso": 1}, {"r": [2, 12, 5, 2], "y": 3.0, "tipo": "agua_s", "alto": 1.1, "piso": 1}],
		"piezas": [["porche", 4.5, 0, 14.0, 0, 0], ["cupula_madera", 4.5, 8.8, 7.5, 0, 9, 1.35]], "fijos": [["iconostasio", 4.5, 0, 3.5, 0, 0]], "libre": [[3.5, 3, 2, 9, 0]]},
	"sanatorio": {"nombre": "Sanatorium 'Red Wave'", "pieles": ["rosa", "sanitario"], "rotulo": ["САНАТОРИЙ «КРАСНАЯ ВОЛНА»", "Rest is compulsory. Bring your own rest."], "tam": [36, 14], "pisos": [
			{"r": [["piletas", 0, 0, 10, 5], ["consultorio", 10, 0, 6, 5], ["escalera", 16, 0, 4, 5], ["cocina_popular", 20, 0, 6, 5], ["deposito", 26, 0, 5, 5], ["bano", 31, 0, 5, 5], ["pasillo", 0, 5, 36, 2],
				["sala", 0, 7, 12, 5], ["recibidor", 12, 7, 12, 5], ["comedor_popular", 24, 7, 12, 5], ["anden", 0, 12, 36, 2]],
				"puertas": ["17,11,s", "18,11,s", "5,4,s", "13,4,s", "23,4,s", "28,4,s", "33,4,s", "6,7,n", "26,7,n", "6,11,s", "0,5,o"], "arcos": ["17,7,n", "18,7,n", "17,4,s", "18,4,s"]},
			{"r": [["dormitorio", 0, 0, 5, 5], ["dormitorio", 5, 0, 5, 5], ["dormitorio", 10, 0, 6, 5], ["escalera", 16, 0, 4, 5], ["dormitorio", 20, 0, 5, 5], ["dormitorio", 25, 0, 6, 5], ["bano", 31, 0, 5, 5], ["pasillo", 0, 5, 36, 2],
				["dormitorio", 0, 7, 6, 5], ["dormitorio", 6, 7, 6, 5], ["sala", 12, 7, 12, 5], ["dormitorio", 24, 7, 6, 5], ["dormitorio", 30, 7, 6, 5], ["terraza", 0, 12, 36, 2]],
				"puertas": ["2,4,s", "7,4,s", "12,4,s", "22,4,s", "27,4,s", "33,4,s", "3,7,n", "8,7,n", "26,7,n", "32,7,n", "3,11,s", "8,11,s", "18,11,s", "26,11,s", "32,11,s"], "arcos": ["17,7,n", "18,7,n", "17,4,s", "18,4,s"]},
			{"r": [["dormitorio", 0, 0, 5, 5], ["dormitorio", 5, 0, 5, 5], ["dormitorio", 10, 0, 6, 5], ["escalera", 16, 0, 4, 5], ["dormitorio", 20, 0, 5, 5], ["dormitorio", 25, 0, 6, 5], ["bano", 31, 0, 5, 5], ["pasillo", 0, 5, 36, 2],
				["dormitorio", 0, 7, 6, 5], ["dormitorio", 6, 7, 6, 5], ["despacho", 12, 7, 12, 5], ["dormitorio", 24, 7, 6, 5], ["dormitorio", 30, 7, 6, 5], ["terraza", 0, 12, 36, 2]],
				"puertas": ["2,4,s", "7,4,s", "12,4,s", "22,4,s", "27,4,s", "33,4,s", "3,7,n", "8,7,n", "18,7,n", "26,7,n", "32,7,n", "3,11,s", "8,11,s", "18,11,s", "26,11,s", "32,11,s"], "arcos": ["17,4,s", "18,4,s"]}],
		"subidas": [[16, 0, 2]], "tejados": [{"r": [0, 0, 36, 12], "y": 9.0, "tipo": "plano", "alto": 0.8}], "piezas": [["portal", 18.0, 0, 14.0, 0, 0]],
		"fijos": [["tina_sanatorio", 1.2, 0, 1.4, 0, 0], ["tina_sanatorio", 3.2, 0, 1.4, 0, 0], ["tina_sanatorio", 7.2, 0, 1.4, 0, 0], ["tina_sanatorio", 9.0, 0, 1.4, 0, 0]]},
	"prision": {"nombre": "Correctional Facility No. 9", "pieles": ["ladrillo"], "tapa_de": {"celda": "reja", "cuerpo_guardia": "reja", "galeria": "reja"}, "tam": [36, 14], "pisos": [
			{"r": [["escalera", 0, 0, 4, 6], ["cuerpo_guardia", 0, 6, 4, 4], ["bano", 0, 10, 4, 4], ["galeria", 4, 4, 24, 6], ["comedor_popular", 28, 0, 8, 9], ["cocina_popular", 28, 9, 8, 5]], "celdas": [4, 8],
				"puertas": ["0,9,o", "2,6,n", "2,10,n", "28,6,o", "31,9,n", "33,13,s"], "arcos": ["4,8,o", "4,9,o"]},
			{"r": [["escalera", 0, 0, 4, 6], ["oficina", 0, 6, 4, 4], ["deposito", 0, 10, 4, 4], ["galeria", 4, 4, 24, 6], ["cuartel", 28, 0, 8, 9], ["despacho", 28, 9, 8, 5]], "celdas": [4, 8],
				"puertas": ["2,6,n", "2,10,n", "28,5,o", "31,9,n"], "arcos": ["4,8,o", "4,9,o"], "huecos": [[6, 6, 20, 2]]}],
		"hojas": {"0,9,o,0": "hierro", "33,13,s,0": "hierro+candado", "2,6,n,0": "reja"}, "subidas": [[0, 0, 1]], "tejados": [{"r": [0, 0, 36, 14], "y": 6.0, "tipo": "plano", "alto": 0.8}], "piezas": []},
	"torre_agua_ladrillo": {"nombre": "the old water tower", "pieles": ["rojo"], "sin_tapas": true, "tam": [6, 6], "pisos": [{"r": [["torre", 0, 0, 6, 6]], "puertas": ["2,5,s"]}, {"r": [["torre", 0, 0, 6, 6]]}, {"r": [["torre", 0, 0, 6, 6]]}, {"r": [["torre", 0, 0, 6, 6]]}, {"r": [["torre", 0, 0, 6, 6]]}, {"r": [["terraza", 0, 0, 6, 6]]}],
		"subidas": [[1, 0, 5]], "hojas": {"2,5,s,0": "hierro"}, "tejados": [], "piezas": [["tanque_agua", 4.6, 15, 5.0, 0, 5]]},
	"terror": {"nombre": "the Ghost Train", "pieles": ["tabla"], "sin_ventanas": true, "sin_hojas": true, "tam": [9, 15], "pisos": [
			{"r": [["tunel", 0, 10, 9, 5], ["tunel", 0, 5, 9, 5], ["tunel", 0, 0, 9, 5]], "arcos": ["4,14,s", "0,10,n", "1,10,n", "7,5,n", "8,5,n"], "puertas": ["1,0,n"]}],
		"tejados": [{"r": [0, 0, 9, 15], "y": 3.0, "tipo": "plano", "alto": 0.8}], "piezas": [["tren_miedo", 4.5, 0, 15.2, 0, 0]], "usos": [["susto", 4.5, 0, 7.5, []], ["luz", 4.5, 2.4, 2.4, []]]},
}

static var _hechas := {}
static var _llave := Mutex.new()


static func tiene(nombre: String) -> bool:
	return LISTA.has(nombre) or nombre.begins_with("k_muralla") or nombre.begins_with("k_torre_") or nombre.ends_with("!quemada")


## El plano terminado, en el formato de datos/plantas_casas.gd.
static func dar(nombre: String) -> Dictionary:
	_llave.lock()
	if not _hechas.has(nombre):
		_hechas[nombre] = _armar(nombre)
	var p: Dictionary = _hechas[nombre]
	_llave.unlock()
	return p


static func _armar(nombre: String) -> Dictionary:
	if nombre.ends_with("!quemada"):
		return _quemar(nombre.trim_suffix("!quemada"))
	if nombre.begins_with("k_muralla"):
		return _dibujar(_muralla(int(nombre.get_slice("_", nombre.get_slice_count("_") - 1)), nombre.contains("rota")))
	if nombre.begins_with("k_torre_"):
		return _dibujar(_torre(nombre.get_slice("_", 2)))
	var d: Dictionary = LISTA[nombre]
	return _bloque(d) if d.has("base_de") else _dibujar(d.duplicate(true))


## De rectángulos a letras.
static func _dibujar(p: Dictionary) -> Dictionary:
	const LETRAS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
	p["hojas"] = p.get("hojas", {})
	for i in p["pisos"].size():
		var s: Dictionary = p["pisos"][i]
		s["puertas"] = s.get("puertas", [])
		s["arcos"] = s.get("arcos", [])
		s["huecos"] = s.get("huecos", [])
		if s.has("celdas"):  # [x, cuántas]: dos filas de celdas de 3 x 4 con su reja
			for k in s["celdas"][1]:
				var x: int = s["celdas"][0] + k * 3
				s["r"].append(["celda", x, 0, 3, 4])
				s["r"].append(["celda", x, 10, 3, 4])
				s["puertas"].append_array(["%d,3,s" % (x + 1), "%d,10,n" % (x + 1)])
				p["hojas"]["%d,3,s,%d" % [x + 1, i]] = "reja+candado" if (k * 7 + i * 3) % 5 == 1 else "reja"
				p["hojas"]["%d,10,n,%d" % [x + 1, i]] = "reja+candado" if (k * 5 + i) % 6 == 2 else "reja"
		var filas: Array[PackedStringArray] = []
		for y in p["tam"][1]:
			var f := PackedStringArray()
			f.resize(p["tam"][0])
			f.fill(".")
			filas.append(f)
		s["cuartos"] = {}
		for k in s["r"].size():
			var q: Array = s["r"][k]
			s["cuartos"][LETRAS[k]] = q[0]
			for y in range(q[2], q[2] + q[4]):
				for x in range(q[1], q[1] + q[3]):
					filas[y][x] = LETRAS[k]
		s["plano"] = filas.map(func(f): return "".join(f))
	p["escaleras"] = p.get("escaleras", [])
	for e in p.get("subidas", []):
		for i in e[2]:
			p["escaleras"].append({"piso": i, "material": "hormigon", "tramos": [{"r": [e[0], e[1] + 1, 1, 3], "dir": "n", "de": 0.0, "a": 1.5}, {"r": [e[0], e[1], 4, 1], "dir": "n", "de": 1.5, "a": 1.5},
				{"r": [e[0] + 3, e[1] + 1, 1, 3], "dir": "s", "de": 1.5, "a": 3.0}]})
			p["pisos"][i + 1]["huecos"].append([e[0] + 1, e[1] + 1, 2, 3])
	for e in p.get("rampas", []):
		p["escaleras"].append({"piso": e[0], "material": "hormigon", "tramos": [{"r": [e[1], e[2], 1, 4], "dir": e[3], "de": 0.0, "a": 3.0}]})
	if p.has("pilares"):  # rejilla de pilares de hormigón: [cuántos huecos a lo largo, metros a lo ancho]
		p["fijos"] = p.get("fijos", [])
		for i in p["pisos"].size() - 1:
			for x in p["pilares"][0] + 1:
				for y in int(p["tam"][1] / p["pilares"][1]) + 1:
					p["fijos"].append(["pilar_obra", clampf(x * p["tam"][0] / float(p["pilares"][0]), 0.3, p["tam"][0] - 0.3), i * 3.0, clampf(y * p["pilares"][1], 0.3, p["tam"][1] - 0.3), 0, i])
	return p


# ---------------------------------------------------------------- las que se calculan

## Tramo de muralla de "largo" metros: maciza por dentro y con camino de ronda arriba. La rota tiene una brecha por la que se entra.
static func _muralla(largo: int, rota: bool) -> Dictionary:
	var abajo := [["macizo", 0, 0, largo, 3]]
	var arriba := [["adarve", 0, 0, largo, 3]]
	var arcos := []
	for y in 3:
		arcos.append_array(["0,%d,o" % y, "%d,%d,e" % [largo - 1, y]])
	var suelo := abajo
	var piezas := []
	if rota:
		var m := largo / 2 - 2
		suelo = [["macizo", 0, 0, m, 3], ["ruina", m, 0, 4, 3], ["macizo", m + 4, 0, largo - m - 4, 3]]
		abajo = [["macizo", 0, 0, m, 3], ["macizo", m + 4, 0, largo - m - 4, 3]]
		arriba = [["adarve", 0, 0, m, 3], ["adarve", m + 4, 0, largo - m - 4, 3]]
		for y in 3:
			arcos.append_array(["%d,%d,e" % [m - 1, y], "%d,%d,o" % [m + 4, y]])
		piezas = [["derrumbe", m + 0.4, 0.5, 4.4, 20, 0], ["derrumbe", m + 3.8, 0.4, -1.2, 200, 0], ["canto_roto", m - 0.0, 6.0, 0.6, 90, 2], ["canto_roto", m - 0.0, 6.0, 2.0, 90, 2], ["canto_roto", m + 4.0, 6.0, 0.6, -90, 2], ["canto_roto", m + 4.0, 6.0, 2.2, -90, 2]]
	return {"nombre": "the wall", "pieles": ["kremlin"], "sin_ventanas": true, "sin_hojas": true, "sin_tapas": true, "almenas": ["s"], "tam": [largo, 3], "tejados": [], "piezas": piezas,
		"pisos": [{"r": suelo}, {"r": abajo}, {"r": arriba, "arcos": arcos}]}


## Torre de esquina de 9 x 9. "donde": no, ne, so, se (la so ardió). Las puertas de arriba dan al camino de ronda.
static func _torre(donde: String) -> Dictionary:
	var norte := donde[0] == "n"
	var oeste := donde[1] == "o"
	var ardio := donde == "so"
	var x := 8 if oeste else 0
	var l := "e" if oeste else "o"
	return {"nombre": "a corner tower", "pieles": ["quemado"] if ardio else ["kremlin"], "sin_tapas": true, "tam": [9, 9], "quemada": ardio,
		"pisos": [{"r": [["torre", 0, 0, 9, 9]], "puertas": ["%d,%d,%s" % [x, 7 if norte else 1, l]]}, {"r": [["torre", 0, 0, 9, 9]]},
			{"r": [["torre", 0, 0, 9, 9]], "arcos": ["%d,4,%s" % [x, l], "4,8,s" if norte else "4,0,n"]}, {"r": [["torre_alta", 0, 0, 9, 9]]}],
		"rampas": [[0, 3, 3, "n"], [1, 5, 3, "s"], [2, 3, 3, "n"]], "tejados": [], "cielo_abierto": Rect2i(0, 0, 9, 9) if ardio else Rect2i(),
		"piezas": [["aguja_quemada" if ardio else "aguja", 4.5, 12.0, 4.5, 0, 9, 1.22]]}


## El bloque de siempre, más alto ("sube" pisos más de fachada) o con el mosaico en la pared ciega.
static func _bloque(d: Dictionary) -> Dictionary:
	var p: Dictionary = Casas.PLANTAS[d["base_de"]].duplicate(true)
	p["nombre"] = d["nombre"]
	if d.has("rotulo"):
		p["rotulo"] = d["rotulo"]
	var mas: float = d["sube"] * 3.0
	p["fachada_mas"] += d["sube"]
	for t in p["tejados"]:
		t["y"] += mas
	for z in p["piezas"].duplicate():
		if z[2] >= 15.0:
			z[2] += mas
	for i in d["sube"]:
		for x in [1.5, 13.5]:
			p["piezas"].append(["balcon_cerrado" if (i + int(x)) % 3 else "balcon_abierto", x, 15.0 + i * 3.0, 10.0, 0, 9])
	if d.has("mosaico"):
		p["ciego"] = "e"
		p["piezas"].append(["mosaico_bloque", 15.14, 4.0, 5.0, 90, 9])
	return p


## La misma casa después del fuego: paredes negras, sin tejado (solo las vigas) y todo revuelto.
static func _quemar(nombre: String) -> Dictionary:
	var p: Dictionary = (Tiendas.PLANTAS[nombre] if Tiendas.PLANTAS.has(nombre) else Casas.PLANTAS[nombre]).duplicate(true)
	p["nombre"] = "a burnt-out house"
	p["pieles"] = ["quemado_tabla"] if p["pieles"][0] in ["tabla", "tronco", "tabla_chapa"] else ["quemado"]
	p["quemada"] = true
	p["sin_tapas"] = true
	p.erase("rotulo")
	p["cielo_abierto"] = Rect2i(0, 0, 99, 99)
	p["piezas"] = p["piezas"].filter(func(z): return z[0] in ["chimenea", "porche", "portal"])
	for t in p["tejados"]:
		var r: Array = t["r"]
		var y: float = t["y"]
		for i in int(r[2] / 1.6):
			p["piezas"].append(["viga_quemada", r[0] + 0.8 + i * 1.6, y, r[1] + (0.6 + (i * 37 % 10) * 0.08) * r[3] * 0.6, 90 + (i * 53 % 24) - 12, t.get("piso", 9), 1.0 + r[3] * 0.18])
	p["tejados"] = []
	return p

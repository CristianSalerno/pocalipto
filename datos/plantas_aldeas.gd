extends RefCounted
class_name PlantasAldeas
## LOS EDIFICIOS DE LAS ALDEAS (AL-03). Mismo formato que datos/plantas_lugares.gd (rectángulos de casillas, fachada
## al SUR); se levantan con el mismo sistema que las casas del barrio, así que se entra, se abren puertas y se rompen
## ventanas igual. Qué edificio va en qué aldea, y dónde, está en datos/aldeas.gd ("edificios").
##
## Lo que tienen de más estas plantas (cada una elige lo suyo en vez de amueblarse al azar):
##   cuidada     true: aquí vive gente. Nada roto, luces prendidas y sin infectados dentro
##   muebles     [cuál, x, z, giro, cuánto sube, piso]: muebles del juego, elegidos uno por uno
##   fijos       [pieza de assets/casas, x, y, z, giro, piso]: lo que va clavado (cuadros, trofeos, neones…)
##   forro       las paredes por dentro: [[desde, hasta, material, color de abajo, color de arriba]…]
##   suelo       [material, color], y damero: el color de la otra mitad de las casillas
##   cielo       [material, color] del techo visto desde dentro
##   lamparas    [x, z, cuánto sube]…: todas con el mismo interruptor (la primera hace sombra)
##   ciego       lados sin ventanas: "n", "noe"…
##   sin_vestir  true: sin los adornos rusos de la fachada
## Giros: 0 = mira al sur, 90 = al este, 180 = al norte, 270 = al oeste.

const Lugares = preload("res://datos/plantas_lugares.gd")

const PIELES := {
	"fm_rancho": {"muro": "tabla", "tintes": ["b9743c"], "marco": ["ffffff"], "techo": "chapa_techo", "tinte_techo": ["7a4a34"], "ventana": "ventana_simple", "piso_techo": "tabla"},
	"fm_wholestock": {"muro": "tabla", "tintes": ["d9c49a"], "marco": ["ffffff"], "techo": "chapa_techo", "tinte_techo": ["9c2a24"], "ventana": "ventana_simple", "piso_techo": "tabla"},
	"fm_garage": {"muro": "tabla", "tintes": ["a8302a"], "marco": ["ffffff"], "techo": "chapa_techo", "tinte_techo": ["7d7a74"], "ventana": "ventana_simple", "piso_techo": "tabla"},
	"fm_cabana": {"muro": "tronco", "tintes": ["c48a54"], "marco": ["ffffff"], "techo": "chapa_techo", "tinte_techo": ["4f5a3c"], "ventana": "ventana_simple", "piso_techo": "tabla"},
	"fm_ahumadero": {"muro": "tabla", "tintes": ["8a4228"], "marco": ["ffffff"], "techo": "chapa_techo", "tinte_techo": ["4a403a"], "ventana": "ventana_simple", "piso_techo": "tabla"},
	"fm_radio": {"muro": "tabla", "tintes": ["7c8a68"], "marco": ["ffffff"], "techo": "chapa_techo", "tinte_techo": ["8a5a3c"], "ventana": "ventana_simple", "piso_techo": "tabla"},
}

## Con qué se choca cada pieza: [x, y, z, ancho, alto, fondo] desde su origen.
const CHOQUES := {
	"fm_chimenea_piedra": [[-1.05, 0, 0, 2.1, 2.9, 0.95]],
	"fm_chimenea_negra": [],
	"fm_ahumador": [[-1.3, 0, -0.7, 3.1, 1.6, 1.4]],
	"fm_mesa_salsas": [[-0.85, 0, -0.4, 1.7, 0.85, 0.8]],
	"fm_lena_grande": [[-0.43, 0, -0.95, 0.86, 1.15, 1.9]],
	"fm_portico_v8": [[-1.4, 0, -0.66, 0.25, 3.0, 1.32], [1.15, 0, -0.66, 0.25, 3.0, 1.32], [-0.5, 0.4, -0.45, 1.0, 1.0, 0.9]],
	"fm_ruedas_grandes": [[-0.75, 0, -0.75, 1.5, 1.0, 1.5]],
	"fm_gondola": [[-1.2, 0, 0, 2.4, 2.3, 0.55]],
	"fm_municion": [[-0.9, 0, -0.3, 1.8, 1.08, 0.6]],
	"fm_caja_ws": [[-1.15, 0, -0.41, 2.3, 1.1, 0.82]],
	"fm_mesa_radio": [[-1.75, 0, -0.36, 3.5, 0.9, 0.72]],
}

const LISTA := {
	"fm_rancho": {
		"nombre": "El Rancho", "pieles": ["fm_rancho"], "cuidada": true, "sin_vestir": true, "sin_tapas": true, "ciego": "noe",
		"tam": [13, 10], "pisos": [{"r": [["salon", 0, 0, 13, 10]], "puertas": ["6,9,s"]}],
		"tejados": [{"r": [0, 0, 13, 10], "y": 3.0, "tipo": "dos_z", "alto": 2.0}],
		"forro": [[0.0, 1.0, "tabla", Color(0.46, 0.2, 0.07), Color(0.68, 0.3, 0.11)], [1.0, 3.0, "tabla", Color(0.68, 0.3, 0.11), Color(0.57, 0.24, 0.08)]],
		"cielo": ["madera_suelo", Color(0.75, 0.5, 0.32)], "lamparas": [[6.5, 3.4, 0.0], [2.6, 6.8, 0.0], [10.4, 6.8, 0.0]],
		"suelo": ["madera_suelo", Color(0.62, 0.42, 0.28)],
		"piezas": [["fm_porche_13", 6.5, 0, 10.12, 0, 0], ["fm_frente_rancho", 6.5, 3.0, 10.62, 0, 9]],
		"fijos": [
			["fm_chimenea_piedra", 6.5, 0, 0.12, 0, 0], ["fm_ciervo", 6.5, 1.95, 0.62, 0, 0],
			["fm_cuadro_carga", 3.6, 1.75, 0.15, 0, 0], ["fm_cuadro_loma", 9.4, 1.75, 0.15, 0, 0],
			["fm_lobo", 1.6, 1.9, 0.13, 0, 0], ["fm_lobo", 11.4, 1.9, 0.13, 0, 0],
			["fm_cuadro_coronel", 12.86, 1.75, 6.9, 270, 0],
			["fm_armas_pared", 0.14, 1.0, 4.6, 90, 0], ["fm_bandera", 0.14, 1.85, 7.4, 90, 0],
			["fm_cuero", 6.5, 0.035, 2.9, 0, 0], ["fm_arana", 6.5, 2.78, 6.2, 0, 0], ["fm_sombrero", 6.75, 0.47, 2.9, 20, 0],
		],
		"muebles": [
			["piano", 1.6, 0.5, 0], ["mesa_ratona", 6.5, 2.9, 0], ["sillon", 4.7, 3.3, 130], ["mecedora", 8.4, 3.3, 230], ["perchero_pie", 10.9, 0.55, 0],
			["mesa_mapa", 1.9, 4.6, 90], ["silla_oficina", 3.2, 4.6, 270],
			["estante_bar", 12.6, 3.2, 270], ["estante_bar", 12.6, 5.1, 270], ["barra_bar", 10.9, 3.2, 270], ["barra_bar", 10.9, 5.1, 270],
			["taburete_bar", 10.1, 2.7, 0], ["taburete_bar", 10.1, 3.9, 0], ["taburete_bar", 10.1, 5.1, 0], ["barrica", 12.4, 9.4, 0], ["guitarra", 9.4, 0.42, 0],
		],
	},
	"fm_wholestock": {
		"nombre": "Wholestock", "pieles": ["fm_wholestock"], "cuidada": true, "sin_vestir": true, "sin_tapas": true, "ciego": "noe",
		"tam": [16, 12], "pisos": [{"r": [["supermercado", 0, 0, 16, 12]], "puertas": ["7,11,s", "8,11,s"], "vidrieras": ["3,11,s", "11,11,s"]}],
		"tejados": [{"r": [0, 0, 16, 12], "y": 3.0, "tipo": "dos_z", "alto": 1.9}],
		"forro": [[0.0, 0.25, "madera", Color(0.54, 0.03, 0.03), Color(0.54, 0.03, 0.03)], [0.25, 2.75, "tabla", Color(0.81, 0.65, 0.41), Color(0.97, 0.78, 0.49)], [2.75, 3.0, "madera", Color(0.54, 0.03, 0.03), Color(0.54, 0.03, 0.03)]],
		"cielo": ["madera_suelo", Color(0.95, 0.85, 0.68)], "lamparas": [[8.0, 6.2, 0.0], [3.2, 6.2, 0.0], [12.8, 6.2, 0.0]],
		"suelo": ["liso", Color(0.72, 0.7, 0.66)], "damero": Color(0.5, 0.06, 0.05),
		"piezas": [["fm_frente_wholestock", 8.0, 3.0, 12.62, 0, 9]],
		"fijos": [
			["fm_gondola", 1.9, 0, 0.12, 0, 0], ["fm_gondola", 4.4, 0, 0.12, 0, 0], ["fm_gondola", 6.9, 0, 0.12, 0, 0], ["fm_gondola", 9.4, 0, 0.12, 0, 0],
			["fm_gondola", 0.12, 0, 2.6, 90, 0], ["fm_gondola", 0.12, 0, 5.1, 90, 0], ["fm_gondola", 0.12, 0, 7.6, 90, 0],
			["fm_pasillo_1", 3.4, 2.2, 3.0, 0, 0], ["fm_pasillo_2", 6.9, 2.2, 3.0, 0, 0], ["fm_pasillo_3", 10.4, 2.2, 3.0, 0, 0],
			["fm_neon_queues", 12.9, 2.45, 0.16, 0, 0], ["fm_ciervo", 11.2, 2.0, 0.13, 0, 0],
			["fm_municion", 3.6, 0, 8.6, 0, 0], ["fm_caja_ws", 11.6, 0, 7.4, 0, 0], ["fm_bandera", 15.86, 1.9, 6.6, 270, 0], ["fm_cartel_mullet", 15.86, 1.9, 9.2, 270, 0],
		],
		"muebles": [
			["heladera_exhibicion", 12.1, 0.62, 0], ["heladera_exhibicion", 14.0, 0.62, 0], ["maquina_soda", 15.45, 2.4, 270], ["expendedora", 15.5, 3.5, 270],
			["gondola_latas", 4.2, 4.6, 0], ["gondola_frascos", 5.6, 4.6, 0], ["gondola_frascos", 4.2, 4.05, 180], ["gondola_latas", 5.6, 4.05, 180],
			["gondola_frascos", 8.4, 4.6, 0], ["gondola_latas", 9.8, 4.6, 0], ["gondola_latas", 8.4, 4.05, 180], ["gondola_frascos", 9.8, 4.05, 180],
			["piramide_latas", 8.6, 7.3, 0], ["carrito", 1.2, 10.9, 90], ["carrito", 2.0, 10.9, 90], ["carrito", 5.9, 7.6, 30],
			["garrafa", 15.5, 4.6, 0], ["garrafa", 15.5, 5.0, 40], ["pila_cajas", 15.3, 11.2, 270], ["fardo", 13.6, 11.4, 180],
		],
	},
	"fm_garage": {
		"nombre": "Bertha's Garage", "pieles": ["fm_garage"], "cuidada": true, "sin_vestir": true, "sin_ventanas": true,
		"tam": [16, 13], "pisos": [{"r": [["hangar", 0, 0, 16, 13]], "portones": [[5, 12, "s", 6]], "puertas": ["13,12,s"]}, {"r": [["hangar", 0, 0, 16, 13]], "huecos": [[0, 0, 16, 13]]}],
		"tejados": [{"r": [0, 0, 16, 13], "y": 6.0, "tipo": "dos_z", "alto": 2.4}],
		"forro": [[0.0, 0.8, "tabla", Color(0.27, 0.03, 0.03), Color(0.54, 0.04, 0.04)], [0.8, 3.0, "tabla", Color(0.54, 0.04, 0.04), Color(0.62, 0.05, 0.04)]],
		"cielo": ["madera_suelo", Color(0.62, 0.42, 0.3)], "lamparas": [[8.0, 6.5, 2.0], [3.6, 4.6, 2.0], [12.4, 4.6, 2.0]],
		"suelo": ["hormigon", Color(0.72, 0.71, 0.68)],
		"piezas": [["fm_frente_garage", 8.0, 6.0, 13.62, 0, 9]],
		"fijos": [
			["fm_marca_suelo", 8.0, 0.03, 7.6, 0, 0], ["fm_portico_v8", 3.0, 0, 3.4, 0, 0], ["fm_ruedas_grandes", 1.2, 0, 6.4, 0, 0],
			["fm_neon_bertha", 8.0, 3.9, 0.17, 0, 0], ["fm_lobo", 3.4, 2.7, 0.13, 0, 0], ["fm_bandera", 11.6, 3.4, 0.15, 0, 0], ["fm_cartel_mullet", 13.6, 2.5, 0.15, 0, 0],
			["fm_cuadro_noche", 0.15, 1.9, 9.2, 90, 0], ["fm_bandera", 15.86, 2.6, 4.6, 270, 0],
		],
		"muebles": [
			["banco_taller", 5.8, 0.5, 0], ["tablero_herramientas", 5.8, 0.16, 0, 1.3], ["estante_metal", 7.6, 0.4, 0], ["estante_metal", 8.7, 0.4, 0], ["neumaticos", 1.0, 0.7, 0], ["neumaticos", 1.0, 1.6, 40],
			["caja_herramientas", 4.4, 5.6, 25], ["barril_azul", 12.2, 0.6, 0], ["barril_200", 12.9, 0.6, 0], ["bidon_rojo", 13.5, 0.5, 20], ["escalera_mano", 14.4, 0.8, 0],
			["maquina_soda", 15.45, 2.2, 270], ["pila_cajas", 15.3, 7.0, 270], ["neumaticos", 15.3, 9.0, 0], ["estante_metal", 15.6, 10.6, 270],
		],
	},
	"fm_cabana": {
		"nombre": "Rhonda's cabin", "pieles": ["fm_cabana"], "cuidada": true, "sin_vestir": true, "sin_tapas": true, "ciego": "noe",
		"tam": [9, 8], "pisos": [{"r": [["dormitorio", 0, 0, 9, 8]], "puertas": ["4,7,s"]}],
		"tejados": [{"r": [0, 0, 9, 8], "y": 3.0, "tipo": "dos_x", "alto": 2.4}],
		"forro": [[0.0, 0.8, "tronco", Color(0.57, 0.27, 0.11), Color(0.94, 0.49, 0.2)], [0.8, 3.0, "tronco", Color(0.94, 0.49, 0.2), Color(0.84, 0.43, 0.19)]],
		"cielo": ["madera_suelo", Color(0.7, 0.46, 0.3)], "lamparas": [[4.5, 3.6, 0.0]],
		"suelo": ["madera_suelo", Color(0.6, 0.4, 0.27)],
		"piezas": [["fm_porche_9", 4.5, 0, 8.12, 0, 0], ["fm_letrero_rhonda", 4.5, 2.5, 10.98, 0, 0]],
		"fijos": [
			["fm_cuadro_caravana", 4.3, 1.85, 0.15, 0, 0], ["fm_cuernos", 2.2, 2.45, 0.13, 0, 0], ["fm_lobo", 1.0, 2.0, 0.13, 0, 0], ["fm_ciervo", 6.4, 1.95, 0.13, 0, 0],
			["fm_jabali", 8.87, 1.95, 1.5, 270, 0], ["fm_jabali", 8.87, 1.95, 2.8, 270, 0],
			["fm_armas_pared", 0.14, 1.0, 2.4, 90, 0], ["fm_armas_pared", 0.14, 1.0, 5.0, 90, 0], ["fm_cuero", 4.5, 0.035, 3.4, 0, 0],
		],
		"muebles": [
			["armero", 2.0, 0.35, 0], ["baul", 5.0, 0.45, 0], ["estufa_burzhuika", 6.6, 0.75, 0], ["botas", 7.6, 0.6, 0], ["cama_madera", 8.2, 4.4, 180],
			["tronco_hacha", 1.0, 6.7, 0], ["cajon_madera", 0.5, 3.7, 90], ["cajon_madera", 0.5, 3.7, 80, 0.45], ["mesa_madera", 2.2, 5.0, 90], ["taburete_madera", 3.1, 5.0, 0],
		],
	},
	"fm_ahumadero": {
		"nombre": "Boone's BBQ", "pieles": ["fm_ahumadero"], "cuidada": true, "sin_vestir": true, "sin_tapas": true, "ciego": "noe",
		"tam": [10, 8], "pisos": [{"r": [["bar", 0, 0, 10, 8]], "puertas": ["4,7,s", "5,7,s"]}],
		"tejados": [{"r": [0, 0, 10, 8], "y": 3.0, "tipo": "dos_z", "alto": 1.8}],
		"forro": [[0.0, 0.8, "tabla", Color(0.22, 0.07, 0.04), Color(0.43, 0.14, 0.07)], [0.8, 3.0, "tabla", Color(0.43, 0.14, 0.07), Color(0.35, 0.11, 0.05)]],
		"cielo": ["madera_suelo", Color(0.6, 0.38, 0.26)], "lamparas": [[5.0, 3.4, 0.0], [7.6, 5.4, 0.0]],
		"suelo": ["madera_suelo", Color(0.5, 0.3, 0.2)],
		"piezas": [["fm_porche_9", 5.0, 0, 8.12, 0, 0], ["fm_frente_bbq", 5.0, 3.0, 8.62, 0, 9], ["fm_chimenea_negra", 1.65, 4.0, 1.1, 0, 9]],
		"fijos": [
			["fm_ahumador", 2.6, 0, 1.1, 0, 0], ["fm_neon_low", 4.6, 2.4, 0.16, 0, 0], ["fm_carne", 7.6, 2.35, 0.14, 0, 0], ["fm_mesa_salsas", 7.0, 0, 1.9, 0, 0],
			["fm_lena_grande", 0.62, 0, 3.6, 0, 0], ["fm_jabali", 9.87, 1.9, 3.4, 270, 0], ["fm_armas_chica", 0.14, 1.75, 3.4, 90, 0], ["fm_bandera", 0.14, 1.85, 5.6, 90, 0],
		],
		"muebles": [
			["tronco_hacha", 1.6, 5.0, 60], ["barrica", 9.1, 0.6, 0], ["barrica", 9.6, 1.1, 0], ["garrafa", 9.6, 1.8, 0], ["garrafa", 9.65, 2.2, 30], ["bolsa_papas", 9.5, 2.8, 250],
			["mesa_madera", 7.6, 5.2, 0], ["taburete_madera", 7.2, 4.5, 0], ["taburete_madera", 8.0, 4.5, 0], ["taburete_madera", 7.2, 5.9, 0], ["taburete_madera", 8.0, 5.9, 0], ["maquina_soda", 9.45, 6.9, 270],
		],
	},
	"fm_radio": {
		"nombre": "Papaw FM", "pieles": ["fm_radio"], "cuidada": true, "sin_vestir": true, "sin_tapas": true, "ciego": "noe",
		"tam": [8, 7], "pisos": [{"r": [["despacho", 0, 0, 8, 7]], "puertas": ["3,6,s"]}],
		"tejados": [{"r": [0, 0, 8, 7], "y": 3.0, "tipo": "dos_x", "alto": 1.6}],
		"forro": [[0.0, 0.8, "tabla", Color(0.16, 0.18, 0.11), Color(0.32, 0.36, 0.23)], [0.8, 3.0, "tabla", Color(0.32, 0.36, 0.23), Color(0.27, 0.3, 0.19)]],
		"cielo": ["madera_suelo", Color(0.75, 0.62, 0.45)], "lamparas": [[4.0, 3.2, 0.0]],
		"suelo": ["madera_suelo", Color(0.5, 0.4, 0.3)],
		"piezas": [["fm_porche_6", 3.5, 0, 7.12, 0, 0], ["fm_letrero_radio", 3.9, 3.25, 7.5, 0, 9]],
		"fijos": [
			["fm_mesa_radio", 3.9, 0, 0.52, 0, 0], ["fm_mapa_hilos", 4.4, 2.0, 0.15, 0, 0], ["fm_neon_aire", 6.6, 2.3, 0.16, 0, 0], ["fm_lobo", 2.2, 1.95, 0.13, 0, 0],
			["fm_armas_chica", 0.14, 2.0, 4.9, 90, 0], ["fm_cartel_tostadora", 7.86, 1.8, 2.0, 270, 0], ["fm_cuadro_noche", 7.86, 1.8, 3.6, 270, 0],
		],
		"muebles": [
			["litera", 0.65, 2.1, 180], ["silla_oficina", 3.9, 1.5, 160], ["televisor_patas", 6.3, 0.5, 0], ["archivador_verde", 7.45, 0.6, 270],
			["escritorio_oficina", 7.4, 3.6, 270], ["globo_terraqueo", 7.4, 3.2, 270, 0.78], ["pila_formularios", 7.4, 4.0, 270, 0.78], ["pila_cajas", 0.75, 6.2, 90],
		],
	},
}

static var _hechas := {}
static var _llave := Mutex.new()


static func tiene(nombre: String) -> bool:
	return LISTA.has(nombre)


## El plano terminado (las casas se calculan en otros hilos: por eso la llave).
static func dar(nombre: String) -> Dictionary:
	_llave.lock()
	if not _hechas.has(nombre):
		_hechas[nombre] = Lugares._dibujar(LISTA[nombre].duplicate(true))
	var p: Dictionary = _hechas[nombre]
	_llave.unlock()
	return p

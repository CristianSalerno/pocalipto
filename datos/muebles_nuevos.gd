class_name MueblesNuevos
extends RefCounted
## CATÁLOGO DE MUEBLES Y OBJETOS SOVIÉTICOS (módulo "muebles"). Las medidas salen de Blender (datos/muebles_medidas.gd).
## Para poner uno desde cualquier parte:  mundo.modulo("muebles").crear("samovar", padre, Transform3D(...))
##   GUARDA:  los que se registran con E -> qué clase de cosas llevan dentro (tabla BOTIN)
##   USO:     los que hacen algo con E (sentarse, dormir, encender, leer...) -> clase de uso
##   SUELTO:  los que se empujan y se caen -> [kilos, de qué suena, ¿se rompe?]

const GUARDA := {
	"cocina_gas": "horno", "cocina_gas_ocre": "horno", "heladera": "heladera", "heladera_verde": "heladera", "heladera_crema": "heladera",
	"mesada_pileta": "cocina", "mesada_pileta_celeste": "cocina", "mesada": "cocina", "mesada_celeste": "cocina", "mesada_chica": "cocina",
	"alacena": "alacena", "alacena_celeste": "alacena", "alacena_chica": "alacena", "alacena_vidrio": "alacena", "aparador": "alacena",
	"estante_conservas": "conservas", "barrica": "conservas",
	"mueble_pared": "sala", "mueble_pared_chico": "sala", "mesa_tele": "sala", "vitrina_cristal": "sala",
	"estanteria_tomos": "libros", "estanteria": "libros", "estanteria_baja": "libros", "estanteria_angosta": "libros",
	"ropero": "ropero", "ropero_claro": "ropero", "ropero_espejo": "ropero", "comoda": "comoda", "comoda_clara": "comoda",
	"mesita": "mesita", "mesita_blanca": "mesita", "baul": "ropero", "valija_abierta": "ropero", "valija": "ropero", "escritorio_chico": "escritorio",
	"lavarropas": "bano", "botiquin": "botiquin", "botiquin_rojo": "botiquin", "estante_bano": "bano", "cesto_ropa": "bano",
	"zapatero": "recibidor", "mesa_telefono": "escritorio", "buzones": "correo", "perchero_pared": "recibidor", "perchero_pie": "recibidor",
	"banco_taller": "taller", "tablero_herramientas": "taller", "estante_metal": "taller", "caja_herramientas": "taller",
	"cajon_chico": "deposito", "caja_abierta": "deposito", "cajon_ayuda": "deposito", "bidon_leche": "deposito",
	"escritorio_oficina": "oficina", "escritorio_metal": "oficina", "escritorio_vacio": "oficina", "escritorio_maestro": "escuela", "pupitre": "escuela",
	"archivador": "oficina", "archivador_verde": "oficina", "archivador_bajo": "oficina", "caja_fuerte": "caja_fuerte",
	"vitrina_medica": "botiquin", "taquilla": "taquilla", "taquillas": "taquilla", "armero": "armero",
	"mostrador": "comercio", "mostrador_vidrio": "comercio", "registradora": "registradora", "gondola_latas": "gondola", "gondola_frascos": "gondola",
	"heladera_exhibicion": "heladera", "estante_pan": "gondola", "cajon_verdura": "verdura", "barra_bar": "bar", "estante_bar": "bar",
	"tacho": "basura", "tacho_cocina": "basura", "urna": "basura", "contenedor": "basura", "kiosco": "kiosco", "pesebre": "establo", "buzon_correo": "correo",
	"maniqui": "ropero", "carrito": "deposito", "herramientas_jardin": "jardin", "palomar": "establo", "cucha": "establo",
	"ganchos": "carniceria", "horno_pan": "panadero", "harina": "panadero", "olla_comedor": "olla", "linea_bandejas": "comedor", "caja_super": "registradora",
}

## [clave del objeto, probabilidad, mínimo, máximo]. Las claves que no existan (otro módulo que falte) se saltan solas.
## Otro módulo puede sumar lo suyo poniendo en su objeto:  "en_muebles": {"heladera": [0.2, 1, 2]}
const BOTIN := {
	"horno": [["fosforos", 0.45, 1, 2], ["l", 0.12, 1, 1], ["o", 0.15, 1, 1], ["moneda", 0.1, 1, 2]],
	"heladera": [["l", 0.3, 1, 1], ["a", 0.4, 1, 1], ["g", 0.3, 1, 2], ["leche", 0.12, 1, 1], ["huevo", 0.15, 1, 3], ["racion", 0.12, 1, 1]],
	"cocina": [["l", 0.22, 1, 1], ["a", 0.2, 1, 1], ["t", 0.4, 1, 2], ["fosforos", 0.35, 1, 2], ["jabon", 0.3, 1, 1], ["moneda", 0.15, 1, 3]],
	"alacena": [["l", 0.38, 1, 2], ["a", 0.2, 1, 1], ["g", 0.12, 1, 1], ["fosforos", 0.25, 1, 1], ["racion", 0.2, 1, 2], ["moneda", 0.15, 1, 4]],
	"conservas": [["g", 0.7, 1, 3], ["l", 0.25, 1, 1], ["s", 0.2, 1, 3]],
	"sala": [["moneda", 0.35, 1, 5], ["bombilla", 0.25, 1, 2], ["medalla", 0.12, 1, 1], ["insignia", 0.22, 1, 2], ["carnet", 0.15, 1, 1], ["cinta", 0.2, 1, 1], ["valvula", 0.15, 1, 2], ["fosforos", 0.2, 1, 1]],
	"libros": [["manual", 0.4, 1, 1], ["papel", 0.5, 1, 4], ["periodico", 0.3, 1, 1], ["moneda", 0.12, 1, 2], ["racion", 0.08, 1, 1]],
	"ropero": [["tela", 0.4, 1, 1], ["t", 0.45, 1, 2], ["moneda", 0.35, 1, 4], ["hilo", 0.2, 1, 1], ["insignia", 0.18, 1, 1], ["carnet", 0.12, 1, 1]],
	"comoda": [["t", 0.45, 1, 2], ["hilo", 0.35, 1, 1], ["tela", 0.25, 1, 1], ["moneda", 0.3, 1, 5], ["medalla", 0.1, 1, 1], ["jabon", 0.15, 1, 1]],
	"mesita": [["fosforos", 0.3, 1, 1], ["moneda", 0.35, 1, 3], ["despertador", 0.12, 1, 1], ["v", 0.15, 1, 1], ["periodico", 0.2, 1, 1]],
	"escritorio": [["papel", 0.6, 1, 4], ["formulario", 0.4, 1, 2], ["tiza", 0.15, 1, 1], ["moneda", 0.2, 1, 3], ["pegamento", 0.2, 1, 1], ["cinta", 0.15, 1, 1]],
	"botiquin": [["v", 0.55, 1, 2], ["k", 0.14, 1, 1], ["r", 0.14, 1, 1], ["jabon", 0.25, 1, 1]],
	"bano": [["jabon", 0.55, 1, 2], ["t", 0.45, 1, 2], ["periodico", 0.3, 1, 1], ["v", 0.12, 1, 1], ["moneda", 0.15, 1, 2]],
	"recibidor": [["moneda", 0.4, 1, 4], ["t", 0.25, 1, 1], ["carnet", 0.15, 1, 1], ["fosforos", 0.2, 1, 1], ["hilo", 0.1, 1, 1]],
	"correo": [["periodico", 0.7, 1, 1], ["formulario", 0.5, 1, 2], ["racion", 0.25, 1, 1], ["moneda", 0.1, 1, 1]],
	"taller": [["c", 0.55, 2, 6], ["tornillos", 0.4, 1, 1], ["alambre", 0.35, 1, 2], ["resorte", 0.3, 1, 2], ["engranaje", 0.3, 1, 2], ["cinta", 0.35, 1, 1], ["cobre", 0.2, 1, 1], ["h", 0.35, 1, 2], ["pegamento", 0.2, 1, 1], ["x", 0.08, 1, 1], ["z", 0.05, 1, 1]],
	"deposito": [["m", 0.4, 1, 2], ["c", 0.3, 1, 4], ["l", 0.2, 1, 2], ["t", 0.25, 1, 1], ["bombilla", 0.25, 1, 2], ["alambre", 0.2, 1, 1], ["engranaje", 0.2, 1, 3], ["h", 0.25, 1, 1]],
	"oficina": [["formulario", 0.7, 1, 4], ["papel", 0.6, 2, 6], ["sello", 0.15, 1, 1], ["moneda", 0.2, 1, 3], ["carnet", 0.15, 1, 1], ["racion", 0.15, 1, 2], ["pegamento", 0.12, 1, 1]],
	"escuela": [["tiza", 0.6, 1, 3], ["papel", 0.5, 1, 3], ["pegamento", 0.25, 1, 1], ["insignia", 0.3, 1, 1], ["manual", 0.2, 1, 1]],
	"caja_fuerte": [["moneda", 0.95, 8, 25], ["racion", 0.6, 2, 5], ["medalla", 0.4, 1, 2], ["sello", 0.4, 1, 1], ["f", 0.3, 1, 1], ["balas_pistola", 0.25, 3, 8]],
	"taquilla": [["t", 0.35, 1, 1], ["jabon", 0.25, 1, 1], ["moneda", 0.3, 1, 3], ["insignia", 0.25, 1, 1], ["l", 0.15, 1, 1], ["v", 0.15, 1, 1], ["carnet", 0.15, 1, 1]],
	"armero": [["f", 0.55, 1, 2], ["resorte", 0.35, 1, 1], ["t", 0.4, 1, 1], ["medalla", 0.1, 1, 1], ["cartuchos", 0.35, 2, 6], ["balas_pistola", 0.4, 4, 10], ["balas_fusil", 0.25, 2, 6]],
	"comercio": [["moneda", 0.45, 1, 6], ["papel", 0.45, 1, 3], ["racion", 0.3, 1, 2], ["l", 0.2, 1, 1], ["o", 0.2, 1, 1], ["cigarrillos", 0.15, 1, 1]],
	"registradora": [["moneda", 0.9, 3, 14], ["racion", 0.3, 1, 2]],
	"gondola": [["l", 0.65, 1, 2], ["g", 0.25, 1, 2], ["jabon", 0.2, 1, 1], ["vodka", 0.08, 1, 1]],
	"verdura": [["g", 0.75, 1, 3], ["s", 0.4, 1, 4]],
	"bar": [["a", 0.5, 1, 2], ["moneda", 0.4, 1, 5], ["fosforos", 0.35, 1, 2], ["t", 0.3, 1, 1], ["vodka", 0.45, 1, 2], ["cigarrillos", 0.2, 1, 1]],
	"kiosco": [["periodico", 0.95, 1, 3], ["fosforos", 0.5, 1, 2], ["moneda", 0.4, 1, 5], ["insignia", 0.35, 1, 2], ["cigarrillos", 0.5, 1, 2]],
	"basura": [["o", 0.12, 1, 1], ["t", 0.3, 1, 1], ["h", 0.25, 1, 1], ["periodico", 0.35, 1, 1], ["alambre", 0.12, 1, 1], ["moneda", 0.06, 1, 1]],
	# tiendas (MS-05): casi todo vacío, pero lo que hay es de lo que toca
	"carniceria": [["carne_cruda", 0.75, 1, 3], ["salchicha", 0.5, 1, 2], ["tocino", 0.35, 1, 1], ["hueso", 0.3, 1, 2]],
	"panadero": [["pan_negro", 0.6, 1, 2], ["harina", 0.5, 1, 2], ["fosforos", 0.2, 1, 1]],
	"olla": [["sopa_repollo", 0.7, 1, 2], ["remolacha", 0.35, 1, 2], ["papa", 0.4, 1, 3]],
	"comedor": [["te", 0.4, 1, 1], ["pan_negro", 0.35, 1, 1], ["kasha", 0.4, 1, 1], ["kvas", 0.25, 1, 1], ["moneda", 0.3, 1, 3]],
	"establo": [["s", 0.5, 1, 4], ["huevo", 0.2, 1, 2], ["t", 0.2, 1, 1]],
	"jardin": [["p", 0.18, 1, 1], ["s", 0.55, 1, 4], ["alambre", 0.2, 1, 1]],
}

const USO := {
	"taburete": "sentarse", "taburete_madera": "sentarse", "silla_cocina": "sentarse", "silla_roja": "sentarse", "silla_tapizada": "sentarse", "silla_escolar": "sentarse",
	"silla_oficina": "sentarse", "taburete_bar": "sentarse", "sofa_cama": "sentarse", "sofa_verde": "sentarse", "sofa_rojo": "sentarse", "sillon": "sentarse",
	"sillon_verde": "sentarse", "sillon_rojo": "sentarse", "mecedora": "sentarse", "banco_espera": "sentarse", "banco_plaza": "sentarse", "banco_gimnasia": "sentarse",
	"sillon_dentista": "sentarse", "mesa_ajedrez": "ajedrez", "fardo": "sentarse", "columpio": "sentarse",
	"cama_hierro": "dormir", "cama_hierro_azul": "dormir", "cama_doble_hierro": "dormir", "cama_soldado": "dormir", "cama_deshecha": "dormir", "cama_madera": "dormir",
	"cama_doble": "dormir", "litera": "dormir", "camilla": "dormir",
	"televisor": "tele", "televisor_patas": "tele", "televisor_chico": "tele", "radio_valvulas": "radio", "radio_punto": "radio_punto", "tocadiscos": "tocadiscos",
	"lampara_pie": "lampara", "lampara_mesa": "lampara", "lampara_escritorio": "lampara", "lampara_techo": "techo", "bombita_techo": "techo",
	"mesada_pileta": "canilla", "mesada_pileta_celeste": "canilla", "lavabo_pie": "canilla", "lavabo_pared": "canilla", "banera_patas": "canilla", "ducha": "canilla",
	"bomba_agua": "canilla", "inodoro_cadena": "inodoro", "inodoro_mochila": "inodoro", "cocina_dos_hornallas": "gas", "cocina_gas": "gas", "cocina_gas_ocre": "gas", "calefon": "gas",
	"telefono_disco": "telefono", "telefono_rojo": "telefono", "telefono_verde": "telefono", "cabina_telefono": "telefono",
	"maquina_soda": "soda", "tanque_kvas": "tocar", "piano": "tocar", "guitarra": "tocar", "acordeon": "tocar", "reloj_pie": "tocar", "reloj_pared": "tocar", "ajedrez": "ajedrez",
	"balanza": "tocar", "balanza_medica": "tocar", "abaco": "tocar", "abaco_pie": "tocar", "globo_terraqueo": "tocar", "busto": "tocar", "sellos": "tocar",
	"maquina_escribir": "tocar", "medidor_luz": "tocar", "retrato_lider": "tocar", "oso_peluche": "tocar", "caballito": "tocar", "calesita": "girar", "subibaja": "tocar",
	"espejo_pie": "tocar", "espejo_bano": "tocar", "espejo_recibidor": "tocar", "samovar": "tocar", "matrioshkas": "tocar", "despertador": "tocar", "estufa_burzhuika": "estufa",
	"gondola_vacia": "tocar", "heladera_exhibicion_vacia": "tocar", "poste_cola": "tocar", "ventanilla": "tocar", "tobogan": "tocar", "perekladina": "tocar", "cuna": "tocar", "potro": "tocar",
	"pila_formularios": "tocar", "pila_formularios_alta": "tocar",
	"nota_carta": "leer", "nota_27b": "leer", "nota_muerte": "leer", "nota_cuota": "leer", "nota_receta": "leer", "nota_cola": "leer", "diario": "leer", "diario_bano": "leer",
	"libro_manual": "leer", "libro_cocina": "leer", "libro_paciencia": "leer", "pizarron": "leer", "tablon_anuncios": "leer", "carta_ojos": "leer", "lamina_cuerpo": "leer",
	"diploma": "leer", "calendario": "leer", "mapa_pared": "leer", "mesa_mapa": "leer", "cartel_agotado": "leer", "cartel_almuerzo": "leer", "foto_familia": "leer",
	"persiana": "tienda", "persiana_chica": "tienda", "alarma": "tienda", "camara_puerta": "tienda", "expendedora": "tienda", "piramide_latas": "tienda",
}

const SUELTO := {
	"olla": [2.0, "lata", false], "olla_grande": [4.0, "lata", false], "cacerola": [1.4, "lata", false], "sarten": [1.6, "lata", false], "tetera": [1.2, "lata", false], "tetera_roja": [1.2, "lata", false],
	"samovar": [5.0, "chapa", false], "frasco_pepinos": [1.3, "vidrio", true], "frasco_remolacha": [1.3, "vidrio", true], "frasco_nada": [0.6, "vidrio", true], "botella_verde": [0.7, "vidrio", true],
	"botella_clara": [0.7, "vidrio", true], "botella_leche": [0.8, "vidrio", true], "lata_roja": [0.5, "lata", false], "lata_azul": [0.5, "lata", false], "taza": [0.3, "loza", true],
	"vaso_podstakan": [0.3, "vidrio", true], "plato": [0.4, "loza", true], "pila_platos": [1.8, "loza", true], "tabla_cortar": [0.6, "madera", false], "picadora": [3.0, "chapa", false],
	"balde": [1.2, "lata", false], "bolsa_papas": [8.0, "blando", false], "tacho_cocina": [2.0, "lata", false],
	"taburete": [3.0, "madera", false], "taburete_madera": [3.0, "madera", false], "silla_cocina": [5.0, "madera", false], "silla_roja": [5.0, "madera", false], "silla_tapizada": [6.0, "madera", false],
	"silla_escolar": [4.0, "madera", false], "silla_oficina": [8.0, "chapa", false], "taburete_bar": [5.0, "madera", false], "mesa_plegable": [12.0, "madera", false],
	"radio_valvulas": [6.0, "madera", false], "lampara_mesa": [2.0, "loza", true], "planta_cactus": [1.2, "loza", true], "planta_geranio": [1.6, "loza", true], "planta_muerta": [1.6, "loza", true],
	"acordeon": [7.0, "blando", false], "guitarra": [2.0, "madera", false], "ajedrez": [1.0, "madera", false], "matrioshkas": [0.5, "madera", false],
	"despertador": [0.5, "lata", false], "valija": [6.0, "blando", false], "caballito": [6.0, "madera", false], "oso_peluche": [0.6, "blando", false], "cubos_juguete": [0.6, "madera", false],
	"pelota": [0.4, "goma", false], "camion_juguete": [0.8, "madera", false], "palangana": [1.5, "lata", false], "cesto_ropa": [2.0, "blando", false], "tabla_lavar": [1.5, "chapa", false],
	"zapatos": [0.8, "blando", false], "botas": [1.4, "goma", false], "valenki": [1.2, "blando", false], "paraguero": [2.5, "lata", false], "telefono_disco": [2.0, "tecla", false],
	"telefono_rojo": [2.0, "tecla", false], "telefono_verde": [2.0, "tecla", false], "bidon": [5.0, "chapa", false], "bidon_rojo": [5.0, "chapa", false],
	"barril_azul": [18.0, "goma", false], "cajon_madera": [8.0, "madera", false], "caja_carton": [2.0, "blando", false], "pila_cajas": [6.0, "blando", false], "martillo": [1.2, "chapa", false],
	"llave_inglesa": [1.2, "chapa", false], "serrucho": [0.9, "chapa", false], "neumatico": [9.0, "goma", false], "garrafa": [14.0, "chapa", false], "tractor_oruga_juguete": [0.7, "lata", false],
	"trineo": [5.0, "madera", false], "globo_terraqueo": [1.5, "madera", false], "pila_chica": [1.2, "papel", false], "maquina_escribir": [8.0, "tecla", false], "lampara_escritorio": [2.0, "chapa", false],
	"sellos": [0.6, "madera", false], "busto": [9.0, "loza", true], "libro_manual": [0.6, "papel", false], "libro_cocina": [0.6, "papel", false], "libro_paciencia": [0.6, "papel", false],
	"suero": [4.0, "chapa", false], "biombo": [6.0, "chapa", false], "balanza": [7.0, "chapa", false], "abaco": [0.8, "madera", false], "pan": [0.8, "blando", false], "maniqui": [9.0, "goma", false],
	"carrito": [12.0, "chapa", false], "poste_cola": [6.0, "chapa", false], "urna": [10.0, "chapa", false], "tacho": [6.0, "lata", false], "escalera_mano": [8.0, "madera", false], "lena": [6.0, "madera", false],
}

## Nombres para el jugador que no salen bien del id
const NOMBRE := {
	"gondola_vacia": "Empty shelves", "heladera_exhibicion_vacia": "Empty display fridge", "poste_cola": "Queue post", "ventanilla": "Service window", "pila_formularios": "Stack of forms", "pila_formularios_alta": "Tower of forms",
	"persiana": "Shutter", "persiana_chica": "Shutter", "alarma": "Shop alarm", "camara_puerta": "Cold room door", "expendedora": "Vending machine", "piramide_latas": "Tower of cans", "tanque_kvas": "Kvas barrel", "estufa_burzhuika": "Iron stove", "medidor_luz": "Electricity meter", "cuna": "Crib",
	"nota_carta": "Letter", "nota_27b": "Form 27-B", "nota_muerte": "Notice", "nota_cuota": "Quota notice", "nota_receta": "Recipe", "nota_cola": "Queue ticket", "diario": "Newspaper", "diario_bano": "Bathroom newspaper",
	"libro_manual": "Manual", "libro_cocina": "Cookbook", "libro_paciencia": "Book of patience", "pizarron": "Blackboard", "tablon_anuncios": "Notice board", "carta_ojos": "Eye chart", "lamina_cuerpo": "Anatomy chart",
	"diploma": "Diploma", "calendario": "Calendar", "mapa_pared": "Wall map", "mesa_mapa": "Map table", "cartel_agotado": "Sold out sign", "cartel_almuerzo": "Lunch break sign", "foto_familia": "Family photo",
	"cocina_gas": "Gas stove", "cocina_gas_ocre": "Gas stove", "heladera": "ZIL fridge", "heladera_verde": "ZIL fridge", "heladera_crema": "ZIL fridge", "mesada_pileta": "Kitchen sink cabinet", "mesada_pileta_celeste": "Kitchen sink cabinet",
	"mesada": "Kitchen cabinet", "mesada_celeste": "Kitchen cabinet", "mesada_chica": "Kitchen cabinet", "alacena": "Cupboard", "alacena_celeste": "Cupboard", "alacena_chica": "Cupboard", "alacena_vidrio": "Glass cupboard",
	"aparador": "Sideboard", "estante_conservas": "Preserves shelf", "barrica": "Pickling barrel", "mueble_pared": "Wall unit (issued to every citizen)", "mueble_pared_chico": "Wall unit", "mesa_tele": "TV stand", "vitrina_cristal": "Good crystal (never used)",
	"estanteria_tomos": "Collected Works, vol. 1 to 55", "estanteria": "Bookshelf", "estanteria_baja": "Bookshelf", "estanteria_angosta": "Bookshelf", "ropero": "Wardrobe", "ropero_claro": "Wardrobe", "ropero_espejo": "Mirror wardrobe",
	"comoda": "Chest of drawers", "comoda_clara": "Chest of drawers", "mesita": "Nightstand", "mesita_blanca": "Nightstand", "baul": "Trunk", "valija": "Suitcase", "valija_abierta": "Suitcase packed in a hurry", "escritorio_chico": "Desk",
	"lavarropas": "Washing machine", "botiquin": "Medicine cabinet", "botiquin_rojo": "Medicine cabinet", "estante_bano": "Bathroom shelf", "cesto_ropa": "Laundry basket", "zapatero": "Shoe cabinet", "mesa_telefono": "Telephone table",
	"buzones": "Mailboxes", "perchero_pared": "Coat rack pockets", "perchero_pie": "Coat stand pockets", "banco_taller": "Workbench", "tablero_herramientas": "Tool board", "estante_metal": "Metal shelf", "caja_herramientas": "Toolbox",
	"cajon_chico": "Small crate", "caja_abierta": "Open box", "cajon_ayuda": "Fraternal aid crate", "bidon_leche": "Milk churn", "escritorio_oficina": "Office desk", "escritorio_metal": "Office desk", "escritorio_vacio": "Office desk",
	"escritorio_maestro": "Teacher's desk", "pupitre": "School desk", "archivador": "Filing cabinet", "archivador_verde": "Filing cabinet", "archivador_bajo": "Filing cabinet", "caja_fuerte": "Safe (the code was 1-2-3-4)", "vitrina_medica": "Medical cabinet",
	"taquilla": "Locker", "taquillas": "Lockers", "armero": "Gun rack", "mostrador": "Counter", "mostrador_vidrio": "Display counter", "registradora": "Cash register", "gondola_latas": "Shelf with five identical cans", "gondola_frascos": "Shelf of jars",
	"heladera_exhibicion": "Display fridge", "estante_pan": "Bread shelf", "cajon_verdura": "Vegetable crate", "barra_bar": "Bar", "estante_bar": "Bar shelf", "tacho": "Trash can", "tacho_cocina": "Kitchen bin", "urna": "Street bin", "contenedor": "Dumpster",
	"kiosco": "News kiosk", "pesebre": "Manger", "buzon_correo": "Mailbox", "maniqui": "Mannequin", "carrito": "Shopping cart", "herramientas_jardin": "Garden tools", "palomar": "Dovecote", "cucha": "Dog house",
	"samovar": "Samovar", "globo_terraqueo": "Globe", "retrato_lider": "Portrait of the Leader", "busto": "Bust of the Leader", "piano": "Piano", "guitarra": "Guitar", "acordeon": "Accordion",
	"ganchos": "Meat hooks", "horno_pan": "Bread oven", "harina": "Flour sacks", "olla_comedor": "Canteen soup pot", "linea_bandejas": "Canteen line", "caja_super": "Checkout (closed since opening day)",
}

const DUROS := ["chapa", "bidon", "archiv", "taquill", "caja_fuerte", "barril", "cocina_", "lavarropas", "contenedor", "radiador", "estufa", "heladera", "calefon", "banera", "kiosco", "tacho", "urna", "estante_metal", "escritorio_metal", "escritorio_vacio", "camilla", "botiquin", "buzon", "vitrina_medica", "registradora", "armero", "cama_hierro", "mesada_pileta", "cabina", "maquina", "persiana", "alarma", "camara", "expendedora", "olla_comedor", "caja_super", "ganchos", "linea_bandejas"]


static func existe(id: String) -> bool:
	return MueblesMedidas.M.has(id)


static func guarda(id: String) -> bool:
	return GUARDA.has(id)


static func uso(id: String) -> String:
	return USO.get(id, "")


static func es_suelto(id: String) -> bool:
	return SUELTO.has(id)


static func peso(id: String) -> float:
	return SUELTO[id][0] if SUELTO.has(id) else 40.0


static func es_vidrio(id: String) -> bool:
	return SUELTO.has(id) and SUELTO[id][2]


## De qué suena al golpearlo: madera, loza, vidrio, lata, chapa, blando, papel, tecla, goma.
static func material(id: String) -> String:
	if SUELTO.has(id):
		return SUELTO[id][1]
	if id.begins_with("sofa") or id.begins_with("sillon") or id.begins_with("alfombra"):
		return "blando"
	for d in DUROS:
		if id.begins_with(d):
			return "chapa"
	return "madera"


static func nombre(id: String) -> String:
	return NOMBRE.get(id, id.capitalize())


static var _tablas := {}

## Lo que puede haber dentro, con lo que otros módulos hayan sumado ("en_muebles" en sus objetos).
static func botin(clase: String, objetos: Dictionary) -> Array:
	if _tablas.has(clase):
		return _tablas[clase]
	var t := []
	for e in BOTIN.get(clase, []):
		if objetos.has(e[0]):
			t.append(e)
	for k in objetos:
		var otros: Dictionary = objetos[k].get("en_muebles", {})
		if otros.has(clase):
			t.append([k] + otros[clase])
	_tablas[clase] = t
	return t


## ¿Tiene algo que tocar? (si no, se funde entero con los demás muebles del cuarto)
static func vive(id: String) -> bool:
	return GUARDA.has(id) or USO.get(id, "") != ""


## Cajas de choque de un mueble puesto en "t": [Transform3D, tamaño]. Los que tienen estante o mesada (aparadores, escritorios con
## respaldo) llevan dos, para que las cosas se apoyen encima. Lo muy plano (alfombras) no lleva.
static func cajas(id: String, t: Transform3D) -> Array:
	var m: Array = MueblesMedidas.M[id]
	var a: Vector3 = m[1]
	var s: Vector3 = m[2]
	if s.y < 0.1:
		return []
	var ap: Array = MueblesSuperficies.APOYO.get(id, [])
	var alto := s.y + a.y
	if ap.is_empty() or ap[0] > alto - 0.12 or ap[0] < 0.2:
		if not ap.is_empty() and ap[0] >= 0.2:
			alto = ap[0]
		return [[t * Transform3D(Basis(), Vector3(a.x + s.x / 2, (alto + a.y) / 2, a.z + s.z / 2)), Vector3(s.x, alto - a.y, s.z)]]
	var libre: Rect2 = ap[1]
	var r := [[t * Transform3D(Basis(), Vector3(a.x + s.x / 2, (ap[0] + a.y) / 2, a.z + s.z / 2)), Vector3(s.x, ap[0] - a.y, s.z)]]
	var fondo := libre.position.y - a.z
	if fondo > 0.03:
		r.append([t * Transform3D(Basis(), Vector3(a.x + s.x / 2, (alto + ap[0]) / 2, a.z + fondo / 2)), Vector3(s.x, alto - ap[0], fondo)])
	return r


static func forma(t: Transform3D, tam: Vector3) -> CollisionShape3D:
	var f := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = tam
	f.shape = c
	f.transform = t
	return f

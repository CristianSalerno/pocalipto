## Los datos de cada arma de fuego. Para sumar una nueva: otra entrada en ARMAS, su cargador en
## datos/objetos.gd y sus sonidos en tools/mundo_vivo/sonido/armas.py. El código no cambia.
class_name Armas
extends RefCounted

const ARMAS := {
	"pistola": {
		"nombre": "Dayoff 17 Pistol",
		"cargador": 8,                  # balas que entran
		"objeto_cargador": "Dayoff Spare Mag",  # con qué se recarga (nombre en datos/objetos.gd)
		"repuestos_al_empezar": 1,
		"una_mano": true,                # deja la izquierda libre para alumbrar con el celular
		"espera": 0.16,                  # segundos entre tiros (hay que soltar y apretar cada vez)
		"alcance": 45.0,
		"recarga": 1.7,                  # con bala en la recámara
		"recarga_vacia": 2.15,           # y además hay que soltar la corredera
		# Daño según dónde pega (un infectado común tiene 100 de salud)
		"dano": {"cabeza": 165.0, "cuerpo": 40.0, "piernas": 28.0},
		"cae_desde": 16.0,               # a partir de estos metros pierde fuerza…
		"dano_lejos": 0.65,               # …hasta quedarse en esto al final del alcance
		# Dispersión: grados de desvío (a cada lado)
		"desvio": 0.5,                  # quieto y sin apuro
		"desvio_andando": 1.5,           # se suma al ir a paso normal
		"desvio_corriendo": 3.4,
		"desvio_una_mano": 0.75,         # se suma con el celular en la otra
		"desvio_por_tiro": 0.85,         # cada tiro seguido suma esto…
		"desvio_tope": 4.0,
		"desvio_baja": 4.2,              # …y se va a este ritmo (grados por segundo)
		# Retroceso de la cámara en primera persona, en grados
		"sube": 1.7, "sube_varia": 0.4, "ladea": 0.6,
		"una_mano_patea": 1.35,          # con una sola mano patea más
		"temblor": 0.16,                 # cámara de arriba
		# Fogonazo y ruido
		"luz": 7.0, "luz_radio": 13.0, "llama": 0.2,
		"ruido": 34.0,                   # metros a los que la oyen los infectados
		"casquillo": 0.019,              # largo del casquillo (m)
		"sonidos": {
			"tiro": ["pistola_tiro", 4], "vacio": "pistola_vacio", "sacar": "pistola_cargador_sale",
			"meter": "pistola_cargador_entra", "corredera": "pistola_corredera", "casquillo": ["casquillo", 4],
		},
		# Dispersión nueva (con "armas_vivas"), en grados a cada lado: "cadera" y "mira" (quieto, sin apuro), y lo que suma
		# cada tiro seguido ("calor_tiro", hasta "calor_tope"); al soltar se va solo en medio segundo. Es lo que mide la cruz.
		# Para el tiro nuevo: "empuje" (m/s a quien le pega), "tira" (probabilidad de tumbarlo), "boca" (forma del fogonazo, ver efectos_tiro.gd), "vaina"
		"cadera": 1.6, "mira": 0.25, "calor_tiro": 0.7, "calor_tope": 2.1,
		"empuje": 1.5, "tira": 0.03, "boca": "pistola", "vaina": "9x18",
	},
	# ------------------------------------------------ armas de época (MS-07): las encuentra, no las trae
	# Son objetos de la mochila (datos/objetos_extra/armas.gd); el tipo del objeto es la misma clave.
	# Campos de más: "epoca" (usa arma_epoca.gd), "recarga_por" ("cargador", "peine" o "suelta": bala a bala),
	# "cada_bala" (segundos por bala suelta), "auto" (mantener apretado), "perdigones", "atasco" (probabilidad
	# por tiro con el arma sucia del todo), "ensucia" (cuánto se ensucia con cada tiro, de 0 a 1),
	# "casquillo_al" ("tiro", "abrir" o "cerrojo"), "larga" (se sujeta con las dos manos) y "fp" (dónde se lleva
	# en primera persona: descansando y apuntando).
	"comisaria": {
		"nombre": "Donutov Police Pistol", "epoca": true, "recarga_por": "cargador", "cargador": 8, "objeto_cargador": "Restin' Pistol Rounds",
		"repuestos_al_empezar": 0, "una_mano": true, "espera": 0.2, "alcance": 40.0, "recarga": 1.8, "recarga_vacia": 2.2,
		"dano": {"cabeza": 145.0, "cuerpo": 48.0, "piernas": 30.0}, "cae_desde": 13.0, "dano_lejos": 0.55,
		"desvio": 0.7, "desvio_andando": 1.5, "desvio_corriendo": 3.4, "desvio_una_mano": 0.6, "desvio_por_tiro": 0.8,
		"desvio_tope": 4.0, "desvio_baja": 4.0, "sube": 1.6, "sube_varia": 0.45, "ladea": 0.7, "una_mano_patea": 1.3,
		"temblor": 0.17, "luz": 7.5, "luz_radio": 13.0, "llama": 0.2, "ruido": 33.0, "casquillo": 0.018, "casquillo_al": "tiro",
		"atasco": 0.05, "ensucia": 0.012,
		"fp": {"pos": Vector3(0.13, -0.17, -0.42), "apunta": Vector3(0.035, -0.125, -0.42)},
		"sonidos": {"tiro": ["comisaria_tiro", 3], "vacio": "pistola_vacio", "sacar": "pistola_cargador_sale",
			"meter": "pistola_cargador_entra", "corredera": "pistola_corredera", "casquillo": ["casquillo", 4],
			"atasco": "arma_atasco", "destraba": "arma_destraba"},
	},
	"revolver": {
		"nombre": "Spinski Revolver", "epoca": true, "recarga_por": "suelta", "cargador": 7, "objeto_cargador": "Restin' Pistol Rounds",
		"repuestos_al_empezar": 0, "una_mano": true, "espera": 0.42, "alcance": 45.0, "recarga": 1.0, "recarga_vacia": 1.0, "cada_bala": 0.34,
		"dano": {"cabeza": 240.0, "cuerpo": 82.0, "piernas": 50.0}, "cae_desde": 16.0, "dano_lejos": 0.6,
		"desvio": 0.6, "desvio_andando": 1.5, "desvio_corriendo": 3.6, "desvio_una_mano": 0.9, "desvio_por_tiro": 1.4,
		"desvio_tope": 4.5, "desvio_baja": 3.6, "sube": 3.1, "sube_varia": 0.6, "ladea": 1.0, "una_mano_patea": 1.35,
		"temblor": 0.24, "luz": 9.0, "luz_radio": 14.0, "llama": 0.26, "ruido": 40.0, "casquillo": 0.02, "casquillo_al": "abrir",
		"atasco": 0.0, "ensucia": 0.0,
		"fp": {"pos": Vector3(0.13, -0.18, -0.42), "apunta": Vector3(0.035, -0.135, -0.42)},
		"sonidos": {"tiro": ["revolver_tiro", 3], "vacio": "pistola_vacio", "sacar": "revolver_abre", "bala": "revolver_bala",
			"corredera": "revolver_cierra", "casquillo": ["casquillo", 4]},
	},
	"doscanos": {
		"nombre": "Babushka Double Shotgun", "epoca": true, "larga": true, "recarga_por": "suelta", "cargador": 2, "objeto_cargador": "Reloadlater Shotgun Shells",
		"repuestos_al_empezar": 0, "una_mano": false, "espera": 0.34, "alcance": 24.0, "recarga": 1.0, "recarga_vacia": 1.0, "cada_bala": 0.42,
		"perdigones": 9, "abanico": 3.4,
		"dano": {"cabeza": 115.0, "cuerpo": 12.0, "piernas": 9.0}, "cae_desde": 8.0, "dano_lejos": 0.25,
		"desvio": 0.5, "desvio_andando": 1.0, "desvio_corriendo": 2.6, "desvio_una_mano": 0.0, "desvio_por_tiro": 2.0,
		"desvio_tope": 4.0, "desvio_baja": 4.0, "sube": 5.2, "sube_varia": 0.8, "ladea": 1.6, "una_mano_patea": 1.0,
		"temblor": 0.42, "luz": 13.0, "luz_radio": 17.0, "llama": 0.42, "ruido": 62.0, "casquillo": 0.03, "casquillo_al": "abrir", "cartucho": true,
		"atasco": 0.0, "ensucia": 0.0,
		"fp": {"pos": Vector3(0.13, -0.2, -0.33), "apunta": Vector3(0.02, -0.135, -0.3)},
		"sonidos": {"tiro": ["escopeta_tiro", 3], "vacio": "pistola_vacio", "sacar": "escopeta_abre", "bala": "escopeta_cartucho",
			"corredera": "escopeta_cierra", "casquillo": ["casquillo_carton", 3]},
		"cadera": 1.8, "mira": 0.4, "calor_tiro": 1.0, "calor_tope": 1.4,
		"empuje": 8.5, "tira": 0.95, "boca": "escopeta", "vaina": "12",
	},
	"cerrojo": {
		"nombre": "Slowshot Bolt Rifle", "epoca": true, "larga": true, "recarga_por": "peine", "cargador": 5, "objeto_cargador": "Complainov Rifle Rounds",
		"repuestos_al_empezar": 0, "una_mano": false, "espera": 1.15, "alcance": 95.0, "recarga": 2.4, "recarga_vacia": 2.4,
		"dano": {"cabeza": 450.0, "cuerpo": 88.0, "piernas": 64.0}, "cae_desde": 50.0, "dano_lejos": 0.75,
		"desvio": 0.18, "desvio_andando": 1.6, "desvio_corriendo": 5.0, "desvio_una_mano": 0.0, "desvio_por_tiro": 2.0,
		"desvio_tope": 3.0, "desvio_baja": 2.4, "sube": 4.2, "sube_varia": 0.5, "ladea": 1.0, "una_mano_patea": 1.0,
		"temblor": 0.36, "luz": 11.0, "luz_radio": 16.0, "llama": 0.32, "ruido": 75.0, "casquillo": 0.034, "casquillo_al": "cerrojo",
		"atasco": 0.06, "ensucia": 0.02,
		"fp": {"pos": Vector3(0.13, -0.2, -0.3), "apunta": Vector3(0.02, -0.13, -0.26)},
		"sonidos": {"tiro": ["cerrojo_tiro", 3], "vacio": "pistola_vacio", "sacar": "cerrojo_abre", "meter": "peine_entra",
			"corredera": "cerrojo_cierra", "casquillo": ["casquillo", 4], "atasco": "arma_atasco", "destraba": "cerrojo_abre"},
		"cadera": 3.0, "mira": 0.05, "calor_tiro": 1.6, "calor_tope": 1.6,
		"empuje": 4.4, "tira": 0.55, "boca": "fusil", "vaina": "762r", "atraviesa": 0.55,
	},
	"asalto": {
		"nombre": "Naptimov N-30 Rifle", "epoca": true, "larga": true, "auto": true, "recarga_por": "cargador", "cargador": 30, "objeto_cargador": "Complainov Rifle Rounds",
		"repuestos_al_empezar": 0, "una_mano": false, "espera": 0.105, "alcance": 70.0, "recarga": 2.1, "recarga_vacia": 2.7,
		"dano": {"cabeza": 175.0, "cuerpo": 36.0, "piernas": 26.0}, "cae_desde": 28.0, "dano_lejos": 0.6,
		"desvio": 0.45, "desvio_andando": 1.4, "desvio_corriendo": 4.0, "desvio_una_mano": 0.0, "desvio_por_tiro": 0.5,
		"desvio_tope": 4.2, "desvio_baja": 4.6, "sube": 0.85, "sube_varia": 0.35, "ladea": 0.7, "una_mano_patea": 1.0,
		"temblor": 0.14, "luz": 9.0, "luz_radio": 15.0, "llama": 0.28, "ruido": 52.0, "casquillo": 0.029, "casquillo_al": "tiro",
		"atasco": 0.008, "ensucia": 0.004,
		"fp": {"pos": Vector3(0.13, -0.2, -0.32), "apunta": Vector3(0.02, -0.14, -0.28)},
		"sonidos": {"tiro": ["asalto_tiro", 3], "vacio": "pistola_vacio", "sacar": "fusil_cargador_sale", "meter": "fusil_cargador_entra",
			"corredera": "fusil_cerrojo", "casquillo": ["casquillo", 4], "atasco": "arma_atasco", "destraba": "arma_destraba"},
		"cadera": 2.2, "mira": 0.3, "calor_tiro": 0.3, "calor_tope": 2.4,
		"empuje": 1.8, "tira": 0.05, "boca": "asalto", "vaina": "545",
	},
	"tambor": {
		"nombre": "Tomorrow Drum Gun", "epoca": true, "larga": true, "auto": true, "recarga_por": "cargador", "cargador": 71, "objeto_cargador": "Restin' Pistol Rounds",
		"repuestos_al_empezar": 0, "una_mano": false, "espera": 0.075, "alcance": 38.0, "recarga": 3.0, "recarga_vacia": 3.6,
		"dano": {"cabeza": 95.0, "cuerpo": 32.0, "piernas": 20.0}, "cae_desde": 11.0, "dano_lejos": 0.5,
		"desvio": 1.0, "desvio_andando": 1.2, "desvio_corriendo": 3.0, "desvio_una_mano": 0.0, "desvio_por_tiro": 0.35,
		"desvio_tope": 4.6, "desvio_baja": 4.6, "sube": 0.7, "sube_varia": 0.3, "ladea": 0.8, "una_mano_patea": 1.0,
		"temblor": 0.11, "luz": 7.5, "luz_radio": 13.0, "llama": 0.22, "ruido": 42.0, "casquillo": 0.018, "casquillo_al": "tiro",
		"atasco": 0.03, "ensucia": 0.005,
		"fp": {"pos": Vector3(0.13, -0.2, -0.32), "apunta": Vector3(0.02, -0.135, -0.28)},
		"sonidos": {"tiro": ["tambor_tiro", 3], "vacio": "pistola_vacio", "sacar": "fusil_cargador_sale", "meter": "fusil_cargador_entra",
			"corredera": "fusil_cerrojo", "casquillo": ["casquillo", 4], "atasco": "arma_atasco", "destraba": "arma_destraba"},
	},
	# DT-03: tumba paredes. No dispara balas: "cohete" le dice a disparos.gd que suelte uno (scripts/3d/armas/explosivos.gd)
	"lanzacohetes": {"nombre": "Glasnost rocket launcher", "epoca": true, "larga": true, "cohete": true, "recarga_por": "suelta", "cargador": 1, "objeto_cargador": "Rocket", "repuestos_al_empezar": 0,
		"una_mano": false, "espera": 1.2, "alcance": 160.0, "recarga": 1.5, "recarga_vacia": 1.5, "cada_bala": 1.3,
		"dano": {"cabeza": 150.0, "cuerpo": 150.0, "piernas": 150.0}, "cae_desde": 160.0, "dano_lejos": 1.0,
		"desvio": 0.35, "desvio_andando": 1.8, "desvio_corriendo": 5.0, "desvio_una_mano": 0.0, "desvio_por_tiro": 2.0, "desvio_tope": 3.0, "desvio_baja": 2.4,
		"sube": 5.0, "sube_varia": 0.6, "ladea": 1.4, "una_mano_patea": 1.0, "temblor": 0.6, "luz": 14.0, "luz_radio": 18.0, "llama": 0.5, "ruido": 60.0,
		"casquillo": 0.034, "casquillo_al": "nada", "atasco": 0.0, "ensucia": 0.01,
		"fp": {"pos": Vector3(0.17, -0.13, -0.24), "apunta": Vector3(0.11, -0.1, -0.2)},
		"sonidos": {"tiro": ["cohete_sale", 1], "vacio": "pistola_vacio", "sacar": "cerrojo_abre", "meter": "peine_entra", "corredera": "cerrojo_cierra",
			"casquillo": ["casquillo", 4], "atasco": "arma_atasco", "destraba": "cerrojo_abre"},
		"cadera": 3.0, "mira": 0.3, "calor_tiro": 1.6, "calor_tope": 1.6, "empuje": 6.0, "tira": 0.6, "boca": "escopeta", "vaina": "762r", "atraviesa": 0.0},
}

## Cuerpo a cuerpo de época. "espera" entre golpes, "angulo" que barre, "varios": a cuántos puede pegar de una vez,
## "manos" que ocupa, "energia" que gasta (el puñetazo gasta 8), "largo": dónde se agarra más arriba (metros sobre la palma).
## "golpes": la serie de movimientos (datos/golpes_estilo.gd; vacía = el de antes). "empuje": m/s que lo aparta, "aturde": segundos
## que se queda parado, "tira": probabilidad de tumbarlo, "espanta": probabilidad de que se asuste y retroceda.
const GOLPE := {
	"hoz": {"nombre": "Sick Leave Sickle", "dano": 42.0, "alcance": 1.7, "angulo": 140.0, "espera": 0.42, "energia": 7.0, "varios": 3, "manos": 1,
		"aire": "aire_filo", "sonidos": ["filo_1", "filo_2", "filo_3"],
		"golpes": ["tajo", "reves"], "empuje": 1.8, "aturde": 0.25, "tira": 0.05, "espanta": 0.1},
	"martillo": {"nombre": "Standby Hammer", "dano": 52.0, "alcance": 1.55, "angulo": 80.0, "espera": 0.55, "energia": 9.0, "varios": 1, "manos": 1,
		"aire": "aire_pesado", "sonidos": ["mazazo_1", "mazazo_2"],
		"golpes": ["hachazo", "tajo", "reves"], "empuje": 3.0, "aturde": 0.5, "tira": 0.15, "espanta": 0.1},
	"hozymartillo": {"nombre": "Sick Leave Sickle & Hammer", "dano": 56.0, "alcance": 1.7, "angulo": 150.0, "espera": 0.3, "energia": 7.0, "varios": 4, "manos": 2,
		"aire": "aire_filo", "sonidos": ["mazazo_1", "filo_1", "mazazo_2", "filo_2"],
		"golpes": [], "empuje": 2.2, "aturde": 0.3, "tira": 0.1, "espanta": 0.25},
	"llave": {"nombre": "Unionbreak Wrench", "dano": 46.0, "alcance": 1.6, "angulo": 90.0, "espera": 0.55, "energia": 9.0, "varios": 1, "manos": 1,
		"aire": "aire_pesado", "sonidos": ["mazazo_cano", "mazazo_1"],
		"golpes": ["tajo", "hachazo", "reves"], "empuje": 2.8, "aturde": 0.45, "tira": 0.12, "espanta": 0.1},
	"zapador": {"nombre": "Diglater Sapper Spade", "dano": 50.0, "alcance": 1.65, "angulo": 110.0, "espera": 0.46, "energia": 8.0, "varios": 2, "manos": 1,
		"aire": "aire_filo", "sonidos": ["filo_1", "mazazo_cano"],
		"golpes": ["tajo", "reves", "estocada"], "empuje": 2.6, "aturde": 0.35, "tira": 0.1, "espanta": 0.1},
	"hacha": {"nombre": "Choplater Axe", "dano": 88.0, "alcance": 1.95, "angulo": 95.0, "espera": 0.85, "energia": 14.0, "varios": 2, "manos": 2,
		"aire": "aire_pesado", "sonidos": ["filo_2", "filo_3"],
		"golpes": ["hachazo", "barrido"], "empuje": 4.0, "aturde": 0.5, "tira": 0.28, "espanta": 0.2},
	"cano": {"nombre": "Heatingoff Pipe", "dano": 38.0, "alcance": 1.95, "angulo": 120.0, "espera": 0.6, "energia": 9.0, "varios": 3, "manos": 1,
		"aire": "aire_pesado", "sonidos": ["mazazo_cano"],
		"golpes": ["tajo", "reves"], "empuje": 3.2, "aturde": 0.45, "tira": 0.15, "espanta": 0.1},
	"balalaika": {"nombre": "Offkeyski Balalaika", "dano": 34.0, "alcance": 1.9, "angulo": 130.0, "espera": 0.62, "energia": 8.0, "varios": 3, "manos": 2,
		"aire": "aire_pesado", "sonidos": ["balalaika_1", "balalaika_2", "balalaika_3", "balalaika_4"], "ruido": 16.0,
		"golpes": ["barrido", "mazazo"], "empuje": 3.5, "aturde": 0.6, "tira": 0.15, "espanta": 0.4},
	# Las encontradas (30/12): cocina, taller, cuartel, teatro, calle
	"cuchillo": {"nombre": "Kitchen knife", "dano": 30.0, "alcance": 1.35, "angulo": 60.0, "espera": 0.28, "energia": 5.0, "varios": 1, "manos": 1,
		"aire": "aire_filo", "sonidos": ["filo_1", "filo_2", "filo_3"],
		"golpes": ["estocada", "tajo", "estocada", "reves"], "empuje": 1.2, "aturde": 0.15, "tira": 0.02, "espanta": 0.0},
	"bayoneta": {"nombre": "Bayonet", "dano": 36.0, "alcance": 1.5, "angulo": 50.0, "espera": 0.36, "energia": 6.0, "varios": 1, "manos": 1,
		"aire": "aire_filo", "sonidos": ["filo_1", "filo_2", "filo_3"],
		"golpes": ["estocada", "estocada", "tajo"], "empuje": 1.6, "aturde": 0.2, "tira": 0.03, "espanta": 0.05},
	"cuchilla": {"nombre": "Meat cleaver", "dano": 46.0, "alcance": 1.4, "angulo": 90.0, "espera": 0.42, "energia": 7.0, "varios": 1, "manos": 1,
		"aire": "aire_filo", "sonidos": ["filo_1", "filo_2", "filo_3"],
		"golpes": ["hachazo", "tajo", "reves"], "empuje": 1.8, "aturde": 0.25, "tira": 0.05, "espanta": 0.1},
	"sable": {"nombre": "Cavalry sabre", "dano": 58.0, "alcance": 1.9, "angulo": 140.0, "espera": 0.46, "energia": 9.0, "varios": 3, "manos": 1,
		"aire": "aire_filo", "sonidos": ["filo_1", "filo_2", "filo_3"],
		"golpes": ["tajo", "reves", "tajo", "estocada"], "empuje": 2.0, "aturde": 0.3, "tira": 0.06, "espanta": 0.15},
	"espadon": {"nombre": "Theatre longsword", "dano": 82.0, "alcance": 2.2, "angulo": 130.0, "espera": 0.9, "energia": 15.0, "varios": 4, "manos": 2,
		"aire": "aire_pesado", "sonidos": ["filo_1", "filo_2", "filo_3"],
		"golpes": ["barrido", "tajo", "mazazo"], "empuje": 4.0, "aturde": 0.5, "tira": 0.25, "espanta": 0.25},
	"hachuela": {"nombre": "Hatchet", "dano": 56.0, "alcance": 1.5, "angulo": 85.0, "espera": 0.5, "energia": 9.0, "varios": 1, "manos": 1,
		"aire": "aire_filo", "sonidos": ["filo_1", "filo_2", "filo_3"],
		"golpes": ["hachazo", "tajo", "reves"], "empuje": 2.2, "aturde": 0.3, "tira": 0.08, "espanta": 0.1},
	"hacha_bombero": {"nombre": "Fire axe", "dano": 96.0, "alcance": 2.0, "angulo": 95.0, "espera": 0.9, "energia": 15.0, "varios": 2, "manos": 2,
		"aire": "aire_pesado", "sonidos": ["filo_1", "filo_2", "filo_3"],
		"golpes": ["hachazo", "barrido"], "empuje": 4.2, "aturde": 0.55, "tira": 0.3, "espanta": 0.25},
	"palanca": {"nombre": "Crowbar", "dano": 48.0, "alcance": 1.75, "angulo": 95.0, "espera": 0.55, "energia": 9.0, "varios": 2, "manos": 1,
		"aire": "aire_pesado", "sonidos": ["mazazo_cano", "mazazo_1"],
		"golpes": ["tajo", "reves", "hachazo"], "empuje": 2.8, "aturde": 0.45, "tira": 0.12, "espanta": 0.1},
	"cabilla": {"nombre": "Rebar with concrete", "dano": 54.0, "alcance": 2.1, "angulo": 120.0, "espera": 0.8, "energia": 12.0, "varios": 3, "manos": 2,
		"aire": "aire_pesado", "sonidos": ["mazazo_1", "mazazo_2"],
		"golpes": ["barrido", "mazazo"], "empuje": 4.2, "aturde": 0.6, "tira": 0.28, "espanta": 0.2},
	"tabla": {"nombre": "Nailed plank", "dano": 40.0, "alcance": 1.9, "angulo": 110.0, "espera": 0.6, "energia": 9.0, "varios": 2, "manos": 1,
		"aire": "aire_pesado", "sonidos": ["mazazo_1", "mazazo_2"],
		"golpes": ["tajo", "reves"], "empuje": 2.4, "aturde": 0.35, "tira": 0.1, "espanta": 0.1},
	"sarten": {"nombre": "Frying pan", "dano": 36.0, "alcance": 1.5, "angulo": 100.0, "espera": 0.5, "energia": 7.0, "varios": 2, "manos": 1,
		"aire": "aire_pesado", "sonidos": ["mazazo_cano"], "ruido": 14.0,
		"golpes": ["reves", "tajo", "mazazo"], "empuje": 4.5, "aturde": 1.0, "tira": 0.3, "espanta": 0.3},
	"hockey": {"nombre": "Hockey stick", "dano": 44.0, "alcance": 2.0, "angulo": 130.0, "espera": 0.6, "energia": 9.0, "varios": 3, "manos": 2,
		"aire": "aire_filo", "sonidos": ["mazazo_1", "mazazo_2"],
		"golpes": ["barrido", "reves"], "empuje": 3.0, "aturde": 0.4, "tira": 0.15, "espanta": 0.1},
	"senal": {"nombre": "Road sign", "dano": 46.0, "alcance": 2.05, "angulo": 140.0, "espera": 0.85, "energia": 12.0, "varios": 4, "manos": 2,
		"aire": "aire_pesado", "sonidos": ["mazazo_cano"], "ruido": 16.0,
		"golpes": ["barrido", "mazazo"], "empuje": 5.5, "aturde": 0.8, "tira": 0.35, "espanta": 0.5},
	"rodillo": {"nombre": "Rolling pin", "dano": 34.0, "alcance": 1.5, "angulo": 90.0, "espera": 0.45, "energia": 6.0, "varios": 1, "manos": 1,
		"aire": "aire_pesado", "sonidos": ["mazazo_1", "mazazo_2"],
		"golpes": ["tajo", "hachazo", "reves"], "empuje": 2.2, "aturde": 0.45, "tira": 0.08, "espanta": 0.1},
	"sopapa": {"nombre": "Plunger", "dano": 8.0, "alcance": 1.7, "angulo": 60.0, "espera": 0.5, "energia": 5.0, "varios": 1, "manos": 1,
		"aire": "aire_filo", "sonidos": ["mazazo_1"],
		"golpes": ["estocada"], "empuje": 7.0, "aturde": 0.6, "tira": 0.1, "espanta": 0.85},
	# DT-03: además de cabezas, abre paredes a golpes ("rompe": clase de rotura en modulos/destruccion.gd)
	"maza": {"nombre": "Stakhanov sledgehammer", "dano": 96.0, "alcance": 2.05, "angulo": 90.0, "espera": 1.05, "energia": 17.0, "varios": 2, "manos": 2,
		"aire": "aire_pesado", "sonidos": ["maza_1", "maza_2"], "rompe": "mazazo", "ruido": 26.0,
		"golpes": ["mazazo", "barrido"], "empuje": 6.5, "aturde": 0.9, "tira": 0.6, "espanta": 0.3},
}

## Se tiran.
const TIRAR := {
	"botella": {"nombre": "Molotoff Fire Bottle", "manos": 1, "espera": 0.9, "fuerza": 13.0, "dura": 9.0, "radio": 2.6, "dano": 26.0, "ruido": 20.0},
	# DT-03: revientan ("clase" de modulos/destruccion.gd). "mecha": segundos hasta el estallido; "pega": se queda donde toca
	"dinamita": {"nombre": "Collective dynamite", "manos": 1, "espera": 1.0, "fuerza": 12.0, "clase": "dinamita", "mecha": 4.0, "rebota": 0.22, "ruido": 10.0},
	"granada": {"nombre": "Limonka grenade", "manos": 1, "espera": 0.9, "fuerza": 16.0, "clase": "granada", "mecha": 3.2, "rebota": 0.42, "ruido": 10.0},
	"carga": {"nombre": "Urban planning satchel", "manos": 1, "espera": 1.3, "fuerza": 6.0, "clase": "carga", "mecha": 6.0, "pega": true, "rebota": 0.0, "ruido": 8.0},
}


static func es_fuego(clave: String) -> bool:
	return ARMAS.has(clave)


## ¿Ocupa las dos manos? (entonces no queda ninguna para alumbrar con el teléfono)
static func dos_manos(clave: String) -> bool:
	if ARMAS.has(clave):
		return not ARMAS[clave]["una_mano"]
	return int(GOLPE.get(clave, TIRAR.get(clave, {})).get("manos", 1)) == 2


static func de(clave: String) -> Dictionary:
	return ARMAS.get(clave, ARMAS["pistola"])

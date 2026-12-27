## CÓMO SE MUEVEN LAS ARMAS (26/12/2026, interruptor "armas_vivas"). Solo datos y la cuenta de las curvas:
## quien los usa es scripts/3d/armas/manejo_arma.gd (primera persona) y arsenal.gd (el muñeco).
##
## Una SECUENCIA (recargar, mover el cerrojo) va de 0 a 1; lo que dura en segundos está en datos/armas.gd.
##   "eventos": [[momento, nombre], ...]   lo que oye disparos.gd (sonido, vainas, balas que entran).
##       Hacen algo:      sacar, meter, bala, corredera, destraba
##       Solo avisan:     agarra, abre, peine, empuja, toque, cierra
##   "arma":   [[momento, mover, girar], ...]            cuánto se aparta el arma de donde se lleva
##   "piezas": {pieza: [[momento, mover, girar], ...]}   cuánto se aparta cada pieza de su sitio
##   "ve":     {pieza: [[momento, se_ve], ...]}          cuándo aparece y desaparece
##   "izq", "der": [[momento, sitio, pose, mover], ...]  dónde está cada mano y cómo tiene los dedos
## Metros y grados. X = derecha, Y = arriba, -Z = hacia el cañón. Girar X+ levanta la punta, Z+ tumba a la izquierda.
## El SITIO de una mano es un agarre de ANCLAS: si es de una pieza, la mano va pegada a ella (así no se despega nunca).
## Entre clave y clave la curva es suave y nunca se pasa de largo (Fritsch-Carlson).
class_name ArmasAnimacion
extends RefCounted

const CERO := Vector3.ZERO

## "pos"/"giro" = levantada delante del pecho (recargando, recién tiró); "baja" = como la lleva casi siempre.
## "peso" 0..1; "apunta" = segundos hasta la mira; "zoom" = por cuánto se multiplica el campo de visión con la mira.
const ARMAS := {
	"pistola": {
		"pos": Vector3(0.12, -0.155, -0.43), "giro": Vector3(3, 3, -2),
		"baja": [Vector3(0.145, -0.205, -0.39), Vector3(-6, 9, -5)], "peso": 0.0, "apunta": 0.18,
		"mira": [Vector3(0, 0.078, 0.03), Vector3(0, 0.078, -0.125)], "ojo": 0.50, "zoom": 0.8,
		"corre": [Vector3(-0.03, -0.06, 0.07), Vector3(-26, 22, 6)],
		"sacar": [Vector3(0.04, -0.3, 0.1), Vector3(-48, 0, 18)], "tarda": 0.34, "guarda": 0.16,
		"largo": 0.6,
		# muelle: [atrás m, arriba m, levanta °, ladea °, tumba °], fuerza, amortigua
		"patada": [0.030, 0.007, 7.5, 0.9, 2.2], "fuerza": 260.0, "amortigua": 0.62,
		"recorre": {"corredera": 0.030}, "tiempo_corredera": 0.075, "se_queda_abierta": true,
		"martillo": 38.0, "gatillo": 14.0,
		"dibujo": [Vector2(1, 0), Vector2(1, 0.25), Vector2(1, -0.3), Vector2(1, 0.35)],
		"secuencias": {
			"tactica": {
				"eventos": [[0.11, "agarra"], [0.17, "sacar"], [0.66, "meter"], [0.70, "toque"]],
				"arma": [[0.0, CERO, CERO], [0.10, Vector3(-0.045, 0.05, 0.03), Vector3(20, 10, -20)],
					[0.18, Vector3(-0.045, 0.058, 0.03), Vector3(23, 11, -23)], [0.27, Vector3(-0.04, 0.045, 0.03), Vector3(19, 9, -21)],
					[0.56, Vector3(-0.045, 0.05, 0.03), Vector3(21, 11, -23)], [0.655, Vector3(-0.045, 0.045, 0.03), Vector3(20, 11, -22)],
					[0.69, Vector3(-0.045, 0.066, 0.03), Vector3(25, 11, -22)], [0.76, Vector3(-0.04, 0.047, 0.03), Vector3(18, 8, -17)], [1.0, CERO, CERO]],
				"piezas": {"cargador": [[0.13, CERO, CERO], [0.17, Vector3(0, -0.02, 0.005), CERO], [0.25, Vector3(0, -0.12, 0.03), CERO],
					[0.36, Vector3(-0.12, -0.42, 0.12), Vector3(20, 0, 10)], [0.46, Vector3(-0.12, -0.42, 0.12), Vector3(20, 0, 10)],
					[0.575, Vector3(-0.004, -0.13, 0.035), Vector3(3, 0, 2)], [0.63, Vector3(0, -0.055, 0.014), CERO], [0.665, CERO, CERO]]},
				"izq": [[0.0, "apoyo", "apoyo"], [0.02, "apoyo", "abierta"], [0.11, "cargador", "cargador"], [0.70, "cargador", "cargador"],
					[0.74, "cargador", "abierta", Vector3(-0.03, -0.03, 0.0)], [0.86, "apoyo", "apoyo"]],
			},
			"vacia": {
				"eventos": [[0.09, "agarra"], [0.13, "sacar"], [0.52, "meter"], [0.55, "toque"], [0.80, "corredera"]],
				"arma": [[0.0, CERO, CERO], [0.08, Vector3(-0.045, 0.05, 0.03), Vector3(20, 10, -20)],
					[0.14, Vector3(-0.045, 0.058, 0.03), Vector3(23, 11, -23)], [0.21, Vector3(-0.04, 0.045, 0.03), Vector3(19, 9, -21)],
					[0.44, Vector3(-0.045, 0.05, 0.03), Vector3(21, 11, -23)], [0.515, Vector3(-0.045, 0.045, 0.03), Vector3(20, 11, -22)],
					[0.545, Vector3(-0.045, 0.066, 0.03), Vector3(25, 11, -22)], [0.62, Vector3(-0.04, 0.045, 0.03), Vector3(10, 12, -6)],
					[0.72, Vector3(-0.04, 0.045, 0.03), Vector3(8, 13, -4)], [0.79, Vector3(-0.04, 0.043, 0.05), Vector3(11, 13, -4)],
					[0.825, Vector3(-0.04, 0.04, 0.012), Vector3(3, 12, -4)], [0.88, Vector3(-0.025, 0.025, 0.015), Vector3(5, 7, -3)], [1.0, CERO, CERO]],
				"piezas": {"cargador": [[0.10, CERO, CERO], [0.13, Vector3(0, -0.02, 0.005), CERO], [0.20, Vector3(0, -0.12, 0.03), CERO],
					[0.29, Vector3(-0.12, -0.42, 0.12), Vector3(20, 0, 10)], [0.36, Vector3(-0.12, -0.42, 0.12), Vector3(20, 0, 10)],
					[0.45, Vector3(-0.004, -0.13, 0.035), Vector3(3, 0, 2)], [0.495, Vector3(0, -0.055, 0.014), CERO], [0.525, CERO, CERO]],
					# abierta desde el último tiro: la mano la lleva un pelín más atrás y la suelta
					"corredera": [[0.0, Vector3(0, 0, 0.030), CERO], [0.73, Vector3(0, 0, 0.030), CERO], [0.79, Vector3(0, 0, 0.034), CERO],
						[0.80, Vector3(0, 0, 0.034), CERO], [0.825, CERO, CERO]]},
				"izq": [[0.0, "apoyo", "apoyo"], [0.02, "apoyo", "abierta"], [0.09, "cargador", "cargador"], [0.55, "cargador", "cargador"],
					[0.585, "cargador", "abierta", Vector3(-0.04, -0.03, 0.0)], [0.72, "corredera", "pinza"], [0.80, "corredera", "pinza"],
					[0.83, "corredera", "abierta", Vector3(-0.03, 0.02, 0.05)], [0.94, "apoyo", "apoyo"]],
			},
			# con el celular alumbrando en la izquierda: el cargador cae solo y el arma baja al cinturón a buscar otro
			"una_tactica": {
				"arma": [[0.0, CERO, CERO], [0.10, Vector3(-0.03, 0.045, 0.02), Vector3(16, 8, -20)], [0.17, Vector3(-0.03, 0.05, 0.02), Vector3(21, 8, -24)],
					[0.23, Vector3(-0.03, 0.045, 0.02), Vector3(14, 8, -20)], [0.32, Vector3(-0.02, 0.03, 0.03), Vector3(12, 5, -14)],
					[0.48, Vector3(0.05, -0.34, 0.16), Vector3(-30, 0, 10)], [0.61, Vector3(0.05, -0.33, 0.16), Vector3(-30, 0, 10)],
					[0.655, Vector3(0.05, -0.37, 0.16), Vector3(-34, 0, 10)], [0.70, Vector3(0.05, -0.33, 0.16), Vector3(-26, 0, 8)],
					[0.88, Vector3(0.0, 0.012, 0.0), Vector3(5, 1, -3)], [1.0, CERO, CERO]],
				"piezas": {"cargador": [[0.16, CERO, CERO], [0.20, Vector3(0, -0.03, 0.008), CERO], [0.26, Vector3(-0.01, -0.16, 0.03), Vector3(8, 0, 6)],
					[0.33, Vector3(-0.03, -0.46, 0.04), Vector3(26, 0, 20)], [0.335, CERO, CERO]]},
				"ve": {"cargador": [[0.0, true], [0.33, false], [0.56, true]]},
			},
			"una_vacia": {
				"arma": [[0.0, CERO, CERO], [0.08, Vector3(-0.03, 0.045, 0.02), Vector3(16, 8, -20)], [0.13, Vector3(-0.03, 0.05, 0.02), Vector3(21, 8, -24)],
					[0.19, Vector3(-0.03, 0.045, 0.02), Vector3(14, 8, -20)], [0.26, Vector3(-0.02, 0.03, 0.03), Vector3(12, 5, -14)],
					[0.38, Vector3(0.05, -0.34, 0.16), Vector3(-30, 0, 10)], [0.48, Vector3(0.05, -0.33, 0.16), Vector3(-30, 0, 10)],
					[0.52, Vector3(0.05, -0.37, 0.16), Vector3(-34, 0, 10)], [0.56, Vector3(0.05, -0.33, 0.16), Vector3(-26, 0, 8)],
					[0.74, Vector3(-0.02, 0.03, 0.02), Vector3(10, 6, -10)], [0.795, Vector3(-0.02, 0.032, 0.022), Vector3(12, 6, -11)],
					[0.83, Vector3(-0.02, 0.026, 0.004), Vector3(5, 6, -9)], [1.0, CERO, CERO]],
				"piezas": {"cargador": [[0.12, CERO, CERO], [0.15, Vector3(0, -0.03, 0.008), CERO], [0.20, Vector3(-0.01, -0.16, 0.03), Vector3(8, 0, 6)],
					[0.26, Vector3(-0.03, -0.46, 0.04), Vector3(26, 0, 20)], [0.265, CERO, CERO]],
					"corredera": [[0.0, Vector3(0, 0, 0.030), CERO], [0.80, Vector3(0, 0, 0.030), CERO], [0.825, CERO, CERO]]},
				"ve": {"cargador": [[0.0, true], [0.26, false], [0.45, true]]},
			},
		},
	},
	"asalto": {
		"pos": Vector3(0.12, -0.175, -0.33), "giro": Vector3(3, 3, -2),
		"baja": [Vector3(0.155, -0.235, -0.31), Vector3(-5, 11, -7)], "peso": 0.75, "apunta": 0.25,
		"mira": [Vector3(0, 0.128, -0.14), Vector3(0, 0.128, -0.50)], "ojo": 0.36, "zoom": 0.7,
		"corre": [Vector3(-0.05, -0.05, 0.06), Vector3(-20, 34, 12)],
		"sacar": [Vector3(0.05, -0.36, 0.1), Vector3(-45, 12, 26)], "tarda": 0.5, "guarda": 0.2,
		"largo": 0.95,
		"patada": [0.024, 0.003, 2.0, 0.7, 1.2], "fuerza": 210.0, "amortigua": 0.6,
		"recorre": {"cerrojo": 0.085}, "tiempo_corredera": 0.085, "se_queda_abierta": false,
		"martillo": 0.0, "gatillo": 14.0,
		# el dibujo de la ráfaga: sube recto, se va a la derecha, cruza a la izquierda y vuelve. Siempre igual: se aprende.
		"dibujo": [Vector2(1.5, 0.1), Vector2(1.3, 0.2), Vector2(1.2, 0.35), Vector2(1.05, 0.6), Vector2(0.95, 0.85), Vector2(0.8, 1.0),
			Vector2(0.7, 0.8), Vector2(0.65, 0.2), Vector2(0.6, -0.6), Vector2(0.6, -1.1), Vector2(0.55, -1.3), Vector2(0.55, -1.2),
			Vector2(0.5, -0.8), Vector2(0.5, -0.1), Vector2(0.5, 0.7), Vector2(0.5, 1.1), Vector2(0.5, 0.9)],
		"secuencias": {
			"tactica": {
				"eventos": [[0.13, "agarra"], [0.20, "sacar"], [0.645, "meter"], [0.70, "toque"]],
				"arma": [[0.0, CERO, CERO], [0.11, Vector3(-0.045, 0.045, 0.01), Vector3(15, 6, -20)], [0.18, Vector3(-0.045, 0.05, 0.01), Vector3(18, 7, -25)],
					[0.235, Vector3(-0.05, 0.036, 0.012), Vector3(13, 9, -23)], [0.40, Vector3(-0.045, 0.045, 0.01), Vector3(17, 7, -23)],
					[0.57, Vector3(-0.045, 0.047, 0.01), Vector3(17, 7, -25)], [0.64, Vector3(-0.045, 0.045, 0.01), Vector3(16, 6, -25)],
					[0.665, Vector3(-0.045, 0.056, 0.012), Vector3(20, 8, -22)], [0.74, Vector3(-0.035, 0.035, 0.005), Vector3(11, 5, -15)], [0.98, CERO, CERO]],
				"piezas": {"cargador": [[0.15, CERO, CERO], [0.20, Vector3(0, -0.006, -0.004), Vector3(24, 0, 0)], [0.255, Vector3(-0.01, -0.07, -0.055), Vector3(34, 0, 4)],
					[0.36, Vector3(-0.16, -0.42, 0.06), Vector3(20, 0, 24)], [0.44, Vector3(-0.16, -0.42, 0.06), Vector3(20, 0, 24)],
					[0.55, Vector3(-0.008, -0.075, -0.05), Vector3(38, 0, 3)], [0.60, Vector3(0, -0.012, -0.012), Vector3(30, 0, 0)], [0.648, CERO, CERO]]},
				"izq": [[0.0, "apoyo", "guarda"], [0.03, "apoyo", "abierta"], [0.13, "cargador", "cargador"], [0.69, "cargador", "cargador"],
					[0.73, "cargador", "abierta", Vector3(-0.05, -0.01, 0.0)], [0.86, "apoyo", "guarda"]],
			},
			"vacia": {
				"eventos": [[0.10, "agarra"], [0.155, "sacar"], [0.50, "meter"], [0.545, "toque"], [0.77, "corredera"]],
				"arma": [[0.0, CERO, CERO], [0.085, Vector3(-0.045, 0.045, 0.01), Vector3(15, 6, -20)], [0.14, Vector3(-0.045, 0.05, 0.01), Vector3(18, 7, -25)],
					[0.18, Vector3(-0.05, 0.036, 0.012), Vector3(13, 9, -23)], [0.31, Vector3(-0.045, 0.045, 0.01), Vector3(17, 7, -23)],
					[0.445, Vector3(-0.045, 0.047, 0.01), Vector3(17, 7, -25)], [0.495, Vector3(-0.045, 0.045, 0.01), Vector3(16, 6, -25)],
					[0.515, Vector3(-0.045, 0.056, 0.012), Vector3(20, 8, -22)], [0.585, Vector3(-0.05, 0.04, 0.0), Vector3(9, 9, 6)],
					[0.69, Vector3(-0.05, 0.04, 0.0), Vector3(8, 10, 12)], [0.765, Vector3(-0.05, 0.04, 0.03), Vector3(11, 11, 14)],
					[0.80, Vector3(-0.05, 0.036, -0.012), Vector3(5, 9, 10)], [0.86, Vector3(-0.03, 0.025, 0.0), Vector3(5, 6, 5)], [1.0, CERO, CERO]],
				"piezas": {"cargador": [[0.115, CERO, CERO], [0.155, Vector3(0, -0.006, -0.004), Vector3(24, 0, 0)], [0.20, Vector3(-0.01, -0.07, -0.055), Vector3(34, 0, 4)],
					[0.28, Vector3(-0.16, -0.42, 0.06), Vector3(20, 0, 24)], [0.34, Vector3(-0.16, -0.42, 0.06), Vector3(20, 0, 24)],
					[0.43, Vector3(-0.008, -0.075, -0.05), Vector3(38, 0, 3)], [0.465, Vector3(0, -0.012, -0.012), Vector3(30, 0, 0)], [0.503, CERO, CERO]],
					"cerrojo": [[0.70, CERO, CERO], [0.765, Vector3(0, 0, 0.085), CERO], [0.78, Vector3(0, 0, 0.085), CERO], [0.80, CERO, CERO]]},
				"izq": [[0.0, "apoyo", "guarda"], [0.025, "apoyo", "abierta"], [0.10, "cargador", "cargador"], [0.535, "cargador", "cargador"],
					[0.565, "cargador", "abierta", Vector3(-0.05, -0.01, 0.0)], [0.66, "apoyo", "guarda"]],
				"der": [[0.0, "empunadura", "pistola"], [0.58, "empunadura", "pistola"], [0.60, "empunadura", "abierta"], [0.69, "cerrojo", "gancho"],
					[0.775, "cerrojo", "gancho"], [0.80, "cerrojo", "abierta", Vector3(0.05, 0.02, 0.04)], [0.91, "empunadura", "pistola"]],
			},
			"destraba": {
				"eventos": [[0.46, "destraba"]],
				"arma": [[0.0, CERO, CERO], [0.2, Vector3(-0.05, 0.04, 0.0), Vector3(8, 10, 12)], [0.45, Vector3(-0.05, 0.04, 0.03), Vector3(11, 11, 14)],
					[0.55, Vector3(-0.05, 0.036, -0.012), Vector3(5, 9, 10)], [1.0, CERO, CERO]],
				"piezas": {"cerrojo": [[0.0, Vector3(0, 0, 0.038), CERO], [0.30, Vector3(0, 0, 0.038), CERO], [0.45, Vector3(0, 0, 0.085), CERO],
					[0.49, Vector3(0, 0, 0.085), CERO], [0.55, CERO, CERO]]},
				"der": [[0.0, "empunadura", "pistola"], [0.03, "empunadura", "abierta"], [0.26, "cerrojo", "gancho"], [0.48, "cerrojo", "gancho"],
					[0.55, "cerrojo", "abierta", Vector3(0.05, 0.02, 0.04)], [0.82, "empunadura", "pistola"]],
			},
		},
	},
	"doscanos": {
		"pos": Vector3(0.12, -0.175, -0.34), "giro": Vector3(3, 3, -2),
		"baja": [Vector3(0.155, -0.235, -0.32), Vector3(-5, 11, -7)], "peso": 0.8, "apunta": 0.24,
		"mira": [Vector3(0, 0.082, -0.12), Vector3(0, 0.086, -0.60)], "mira_sobre": 0.024, "ojo": 0.36, "zoom": 0.8,
		"corre": [Vector3(-0.05, -0.05, 0.06), Vector3(-20, 34, 12)],
		"sacar": [Vector3(0.05, -0.36, 0.1), Vector3(-45, 12, 26)], "tarda": 0.5, "guarda": 0.2,
		"largo": 1.0,
		"patada": [0.085, 0.014, 8.0, 1.6, 4.0], "fuerza": 95.0, "amortigua": 0.6,
		"recorre": {}, "tiempo_corredera": 0.08, "se_queda_abierta": false, "martillo": 0.0, "gatillo": 16.0,
		"dibujo": [Vector2(1, 0.35), Vector2(1.15, -0.6)],
		"secuencias": {
			"dos": {
				"eventos": [[0.10, "abre"], [0.15, "sacar"], [0.415, "bala"], [0.60, "bala"], [0.80, "corredera"], [0.81, "cierra"]],
				"arma": [[0.0, CERO, CERO], [0.08, Vector3(-0.05, 0.045, 0.02), Vector3(6, 6, -10)], [0.15, Vector3(-0.055, 0.03, 0.02), Vector3(22, 9, -16)],
					[0.19, Vector3(-0.055, 0.045, 0.03), Vector3(27, 9, -16)], [0.32, Vector3(-0.055, 0.03, 0.025), Vector3(17, 9, -14)],
					[0.415, Vector3(-0.055, 0.026, 0.02), Vector3(15, 9, -14)], [0.60, Vector3(-0.055, 0.026, 0.02), Vector3(15, 9, -14)],
					[0.70, Vector3(-0.05, 0.03, 0.025), Vector3(17, 8, -12)], [0.80, Vector3(-0.045, 0.045, 0.01), Vector3(4, 6, -6)],
					[0.83, Vector3(-0.04, 0.028, 0.012), Vector3(8, 5, -5)], [1.0, CERO, CERO]],
				"piezas": {"canos": [[0.09, CERO, CERO], [0.155, CERO, Vector3(-40, 0, 0)], [0.18, CERO, Vector3(-36, 0, 0)], [0.70, CERO, Vector3(-37, 0, 0)],
						[0.80, CERO, CERO]],
					"cartucho_1": [[0.24, Vector3(-0.16, -0.42, 0.14), Vector3(25, 0, 0)], [0.355, Vector3(-0.004, 0.012, 0.085), Vector3(6, 0, 0)],
						[0.385, Vector3(0, 0, 0.06), CERO], [0.415, CERO, CERO]],
					"cartucho_2": [[0.24, Vector3(-0.16, -0.42, 0.14), Vector3(25, 0, 0)], [0.355, Vector3(-0.012, 0.022, 0.10), Vector3(14, 0, 0)],
						[0.44, Vector3(-0.012, 0.022, 0.10), Vector3(14, 0, 0)], [0.54, Vector3(-0.004, 0.010, 0.085), Vector3(6, 0, 0)],
						[0.57, Vector3(0, 0, 0.06), CERO], [0.60, CERO, CERO]]},
				"ve": {"cartucho_1": [[0.0, true], [0.15, false], [0.24, true]], "cartucho_2": [[0.0, true], [0.15, false], [0.24, true]]},
				"izq": [[0.0, "apoyo", "guarda"], [0.15, "apoyo", "guarda"], [0.17, "apoyo", "abierta"], [0.25, "cartucho_2", "pinza"], [0.605, "cartucho_2", "pinza"],
					[0.63, "cartucho_2", "abierta", Vector3(-0.03, 0.02, 0.03)], [0.72, "apoyo", "guarda"]],
			},
			"una": {   # solo falta un cartucho
				"eventos": [[0.12, "abre"], [0.18, "sacar"], [0.56, "bala"], [0.80, "corredera"], [0.81, "cierra"]],
				"arma": [[0.0, CERO, CERO], [0.10, Vector3(-0.05, 0.045, 0.02), Vector3(6, 6, -10)], [0.18, Vector3(-0.055, 0.03, 0.02), Vector3(22, 9, -16)],
					[0.23, Vector3(-0.055, 0.045, 0.03), Vector3(27, 9, -16)], [0.40, Vector3(-0.055, 0.03, 0.025), Vector3(17, 9, -14)],
					[0.56, Vector3(-0.055, 0.026, 0.02), Vector3(15, 9, -14)], [0.68, Vector3(-0.05, 0.03, 0.025), Vector3(17, 8, -12)],
					[0.80, Vector3(-0.045, 0.045, 0.01), Vector3(4, 6, -6)], [0.84, Vector3(-0.04, 0.028, 0.012), Vector3(8, 5, -5)], [1.0, CERO, CERO]],
				"piezas": {"canos": [[0.11, CERO, CERO], [0.185, CERO, Vector3(-40, 0, 0)], [0.21, CERO, Vector3(-36, 0, 0)], [0.70, CERO, Vector3(-37, 0, 0)],
						[0.80, CERO, CERO]],
					"cartucho_2": [[0.30, Vector3(-0.16, -0.42, 0.14), Vector3(25, 0, 0)], [0.48, Vector3(-0.004, 0.010, 0.085), Vector3(6, 0, 0)],
						[0.52, Vector3(0, 0, 0.06), CERO], [0.56, CERO, CERO]]},
				"ve": {"cartucho_2": [[0.0, true], [0.18, false], [0.30, true]]},
				"izq": [[0.0, "apoyo", "guarda"], [0.18, "apoyo", "guarda"], [0.20, "apoyo", "abierta"], [0.31, "cartucho_2", "pinza"], [0.565, "cartucho_2", "pinza"],
					[0.60, "cartucho_2", "abierta", Vector3(-0.03, 0.02, 0.03)], [0.71, "apoyo", "guarda"]],
			},
		},
	},
	"cerrojo": {
		"pos": Vector3(0.12, -0.165, -0.31), "giro": Vector3(3, 3, -2),
		"baja": [Vector3(0.155, -0.225, -0.29), Vector3(-5, 11, -7)], "peso": 1.0, "apunta": 0.3,
		"mira": [Vector3(0, 0.102, -0.22), Vector3(0, 0.102, -0.72)], "ojo": 0.34, "zoom": 0.55,
		"corre": [Vector3(-0.05, -0.05, 0.06), Vector3(-20, 34, 12)],
		"sacar": [Vector3(0.05, -0.36, 0.1), Vector3(-45, 12, 26)], "tarda": 0.6, "guarda": 0.22,
		"largo": 1.1,
		"patada": [0.075, 0.010, 6.0, 1.2, 3.0], "fuerza": 85.0, "amortigua": 0.62,
		"recorre": {}, "tiempo_corredera": 0.08, "se_queda_abierta": false, "martillo": 0.0, "gatillo": 16.0,
		"dibujo": [Vector2(1, 0.4), Vector2(1, -0.3), Vector2(1, 0.5)],
		"secuencias": {
			"ciclo": {   # después de cada tiro: arriba, atrás (salta la vaina), adelante, abajo
				"eventos": [[0.24, "abre"], [0.41, "sacar"], [0.585, "corredera"], [0.65, "cierra"]],
				"arma": [[0.0, CERO, CERO], [0.12, CERO, CERO], [0.29, Vector3(-0.02, 0.012, 0.0), Vector3(3, 4, 8)], [0.42, Vector3(-0.02, 0.008, 0.028), Vector3(7, 5, 12)],
					[0.58, Vector3(-0.02, 0.012, -0.008), Vector3(1, 3, 8)], [0.67, Vector3(-0.015, 0.006, 0.0), Vector3(3, 3, 3)], [0.92, CERO, CERO]],
				"piezas": {"cerrojo": [[0.24, CERO, CERO], [0.31, CERO, Vector3(0, 0, 80)], [0.42, Vector3(0, 0, 0.095), Vector3(0, 0, 80)],
					[0.46, Vector3(0, 0, 0.095), Vector3(0, 0, 80)], [0.58, Vector3(0, 0, 0), Vector3(0, 0, 80)], [0.65, CERO, CERO]]},
				"der": [[0.0, "empunadura", "pistola"], [0.09, "empunadura", "pistola"], [0.11, "empunadura", "abierta"], [0.235, "cerrojo", "gancho"],
					[0.66, "cerrojo", "gancho"], [0.70, "cerrojo", "abierta", Vector3(0.03, -0.01, 0.02)], [0.84, "empunadura", "pistola"]],
			},
			"peine": {
				"eventos": [[0.10, "abre"], [0.16, "sacar"], [0.44, "peine"], [0.49, "empuja"], [0.57, "meter"], [0.76, "corredera"], [0.81, "cierra"]],
				"arma": [[0.0, CERO, CERO], [0.08, Vector3(-0.05, 0.03, 0.0), Vector3(4, 7, 8)], [0.17, Vector3(-0.05, 0.026, 0.03), Vector3(9, 8, 12)],
					[0.26, Vector3(-0.05, 0.012, 0.01), Vector3(4, 9, 4)], [0.44, Vector3(-0.05, 0.004, 0.01), Vector3(1, 9, 2)],
					[0.56, Vector3(-0.05, -0.014, 0.01), Vector3(-2, 9, 2)], [0.63, Vector3(-0.05, 0.012, 0.01), Vector3(3, 8, 6)],
					[0.75, Vector3(-0.05, 0.02, -0.012), Vector3(0, 7, 8)], [0.82, Vector3(-0.035, 0.014, 0.0), Vector3(3, 5, 3)], [1.0, CERO, CERO]],
				"piezas": {"cerrojo": [[0.075, CERO, CERO], [0.11, CERO, Vector3(0, 0, 80)], [0.17, Vector3(0, 0, 0.095), Vector3(0, 0, 80)],
						[0.69, Vector3(0, 0, 0.095), Vector3(0, 0, 80)], [0.755, Vector3(0, 0, 0), Vector3(0, 0, 80)], [0.80, CERO, CERO]],
					"peine": [[0.27, Vector3(0.18, -0.36, 0.2), Vector3(0, 0, -20)], [0.39, Vector3(0.01, 0.07, 0.012), Vector3(-8, 0, -4)],
						[0.44, CERO, CERO], [0.63, CERO, CERO], [0.68, Vector3(0.05, 0.05, 0.01), Vector3(0, 0, -70)], [0.77, Vector3(0.2, -0.34, 0.06), Vector3(40, 0, -260)]],
					"balas_del_peine": [[0.47, CERO, CERO], [0.565, Vector3(0, -0.062, 0), CERO]]},
				"ve": {"peine": [[0.0, false], [0.27, true], [0.77, false]], "balas_del_peine": [[0.0, true], [0.60, false]]},
				"der": [[0.0, "empunadura", "pistola"], [0.012, "empunadura", "abierta"], [0.07, "cerrojo", "gancho"], [0.175, "cerrojo", "gancho"],
					[0.20, "cerrojo", "abierta", Vector3(0.03, -0.02, 0.03)], [0.28, "peine", "pinza"], [0.465, "peine", "pinza"],
					[0.49, "peine", "pulgar", Vector3(0, 0.022, 0)], [0.565, "peine", "pulgar", Vector3(0, -0.032, 0)],
					[0.60, "peine", "abierta", Vector3(0.05, 0.03, 0.03)], [0.68, "cerrojo", "gancho"], [0.805, "cerrojo", "gancho"],
					[0.83, "cerrojo", "abierta", Vector3(0.03, -0.01, 0.02)], [0.92, "empunadura", "pistola"]],
			},
			"destraba": {
				"eventos": [[0.46, "destraba"]],
				"arma": [[0.0, CERO, CERO], [0.25, Vector3(-0.03, 0.02, 0.0), Vector3(4, 6, 8)], [0.46, Vector3(-0.03, 0.016, 0.03), Vector3(8, 7, 12)],
					[0.62, Vector3(-0.03, 0.016, -0.008), Vector3(1, 5, 8)], [1.0, CERO, CERO]],
				"piezas": {"cerrojo": [[0.0, Vector3(0, 0, 0.034), Vector3(0, 0, 80)], [0.30, Vector3(0, 0, 0.034), Vector3(0, 0, 80)],
					[0.46, Vector3(0, 0, 0.095), Vector3(0, 0, 80)], [0.64, Vector3(0, 0, 0), Vector3(0, 0, 80)], [0.74, CERO, CERO]]},
				"der": [[0.0, "empunadura", "pistola"], [0.03, "empunadura", "abierta"], [0.26, "cerrojo", "gancho"], [0.75, "cerrojo", "gancho"],
					[0.78, "cerrojo", "abierta", Vector3(0.03, -0.01, 0.02)], [0.95, "empunadura", "pistola"]],
			},
		},
	},
}


## Dónde y cómo agarra cada mano: "pieza" a la que va pegada, "marca" = nodo vacío del modelo con el punto (si lo
## trae; si no, "punto", en el espacio del arma), hacia dónde van los "dedos", hacia dónde mira la "palma" y con qué
## parte de la mano se toca ("con"). El apoyo y la empuñadura no están aquí: son los agarres de siempre.
## "camara": dedos y palma se dan vistos desde la cámara: la mano no gira con la pieza, y el brazo entra siempre por abajo.
const ANCLAS := {
	"pistola": {
		# el índice atravesado en el guardamonte, para hacerla girar (datos/armas_estilo.gd)
		"gatillo": {"pieza": "", "marca": "gatillo", "punto": Vector3(0, 0.03, -0.034), "dedos": Vector3(-0.93, 0.12, -0.35), "palma": Vector3(-0.3, -0.35, 0.9), "con": "dedo"},
		"cargador": {"pieza": "cargador", "marca": "mano_cargador", "punto": Vector3(0, -0.062, 0.018), "dedos": Vector3(0.25, 0.55, -0.8), "palma": Vector3(0.85, 0.5, 0.1), "con": "cargador"},
		"corredera": {"pieza": "corredera", "marca": "", "punto": Vector3(0, 0.066, 0.018), "dedos": Vector3(0.55, 0.5, -0.67), "palma": Vector3(0.6, -0.8, -0.1), "con": "pinza", "camara": true},
	},
	"asalto": {
		"cargador": {"pieza": "cargador", "marca": "mano_cargador", "punto": Vector3(0, -0.04, -0.13), "dedos": Vector3(0.15, -0.1, -1), "palma": Vector3(1, 0.35, 0), "con": "cargador"},
		"cerrojo": {"pieza": "cerrojo", "marca": "mano_cerrojo", "punto": Vector3(0.03, 0.092, -0.09), "dedos": Vector3(-0.45, 0.45, -0.77), "palma": Vector3(-0.85, 0, 0.5), "con": "gancho", "camara": true},
	},
	"doscanos": {
		"cartucho_2": {"pieza": "cartucho_2", "marca": "", "punto": Vector3(0.0125, 0.066, -0.085), "dedos": Vector3(0.45, 0.55, -0.7), "palma": Vector3(0.75, -0.6, 0), "con": "pinza", "camara": true},
	},
	"cerrojo": {
		"cerrojo": {"pieza": "cerrojo", "marca": "mano_cerrojo", "punto": Vector3(0.045, 0.05, -0.045), "dedos": Vector3(-0.45, 0.45, -0.77), "palma": Vector3(-0.85, 0.0, 0.5), "con": "gancho", "camara": true},
		"peine": {"pieza": "peine", "marca": "", "punto": Vector3(0, 0.13, -0.10), "dedos": Vector3(-0.6, 0.35, -0.72), "palma": Vector3(-0.4, -0.85, -0.1), "con": "pinza", "camara": true},
	},
}


static func tiene(clave: String) -> bool:
	return ARMAS.has(clave)


static func secuencia(clave: String, cual: String) -> Dictionary:
	if ":" in cual:   # con estilo
		return ArmasEstilo.secuencia(clave, cual)
	return ARMAS[clave]["secuencias"].get(cual, {}) if ARMAS.has(clave) else {}


## La recarga normal de la que sale una secuencia: "una_tactica:giro" → "tactica".
static func base(cual: String) -> String:
	return cual.trim_prefix("una_").get_slice(":", 0)


## Dónde está el arma respecto a la mano que la lleva: suelta en el aire o girando en el dedo. Lo normal, en la mano.
## `gatillo` = dónde queda el gatillo de este modelo; `alto` = cuánto se exagera el arco (de lejos se ve menos).
static func vuelo(sec: Dictionary, k: float, gatillo: Vector3, alto := 1.0) -> Transform3D:
	for v in sec.get("vuelos", []):
		if k <= v["de"] or k >= v["a"]:
			continue
		var u: float = (k - v["de"]) / (v["a"] - v["de"])
		var gira: Vector3 = v["vueltas"] * (PI / 180.0) * u
		var b := Basis(Vector3.BACK, gira.z) * Basis(Vector3.UP, deg_to_rad(v["cruza"]) * sin(PI * u)) * Basis(Vector3.RIGHT, gira.x)
		var eje: Vector3 = v["pivote"] if v["pivote"] is Vector3 else gatillo
		return Transform3D(b, eje + v["va"] * alto * 4.0 * u * (1.0 - u) - b * eje)   # parábola: sube y cae con su peso
	return Transform3D.IDENTITY


## Los pasos de una secuencia, en una lista nueva (el arma los va gastando).
static func eventos(clave: String, cual: String) -> Array:
	return (secuencia(clave, cual).get("eventos", []) as Array).duplicate()


static func momento(clave: String, cual: String, evento: String) -> float:
	for e in secuencia(clave, cual).get("eventos", []):
		if e[1] == evento:
			return e[0]
	return -1.0


## Valor de una pista en el momento k: [mover, girar]. Suave, sin pasarse de las claves.
static func valor(pista: Array, k: float) -> Array:
	var n := pista.size()
	if n == 0:
		return [CERO, CERO]
	if k <= float(pista[0][0]):
		return [pista[0][1], pista[0][2]]
	if k >= float(pista[n - 1][0]):
		return [pista[n - 1][1], pista[n - 1][2]]
	var i := 0
	while k > float(pista[i + 1][0]):
		i += 1
	var a: float = pista[i][0]
	var h: float = float(pista[i + 1][0]) - a
	var t := (k - a) / h
	var res := []
	for c in [1, 2]:
		var p0: Vector3 = pista[i][c]
		var p1: Vector3 = pista[i + 1][c]
		var m0 := _pendiente(pista, i, c)
		var m1 := _pendiente(pista, i + 1, c)
		var t2 := t * t
		var t3 := t2 * t
		res.append(p0 * (2.0 * t3 - 3.0 * t2 + 1.0) + m0 * h * (t3 - 2.0 * t2 + t) + p1 * (3.0 * t2 - 2.0 * t3) + m1 * h * (t3 - t2))
	return res


## La pendiente en una clave: 0 en las puntas y donde la curva cambia de sentido; si no, la media armónica.
static func _pendiente(pista: Array, i: int, c: int) -> Vector3:
	if i <= 0 or i >= pista.size() - 1:
		return CERO
	var h0: float = maxf(0.0001, float(pista[i][0]) - float(pista[i - 1][0]))
	var h1: float = maxf(0.0001, float(pista[i + 1][0]) - float(pista[i][0]))
	var d0: Vector3 = (pista[i][c] - pista[i - 1][c]) / h0
	var d1: Vector3 = (pista[i + 1][c] - pista[i][c]) / h1
	var m := CERO
	for e in 3:
		if d0[e] * d1[e] > 0.0:
			var w0 := 2.0 * h1 + h0
			var w1 := h1 + 2.0 * h0
			m[e] = (w0 + w1) / (w0 / d0[e] + w1 / d1[e])
	return m


static func se_ve(pista: Array, k: float) -> bool:
	var ve := true
	for p in pista:
		if k >= float(p[0]):
			ve = p[1]
	return ve


## Entre qué dos claves de una mano estamos: [clave de antes, clave de después, cuánto (0..1, suave)].
static func tramo(pista: Array, k: float) -> Array:
	var n := pista.size()
	if k <= float(pista[0][0]):
		return [pista[0], pista[0], 0.0]
	for i in range(1, n):
		if k < float(pista[i][0]):
			var t := (k - float(pista[i - 1][0])) / (float(pista[i][0]) - float(pista[i - 1][0]))
			return [pista[i - 1], pista[i], t * t * (3.0 - 2.0 * t)]
	return [pista[n - 1], pista[n - 1], 0.0]

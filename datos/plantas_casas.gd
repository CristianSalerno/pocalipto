extends RefCounted
## PLANOS DE LAS CASAS SOVIÉTICAS (23/12/2026). Los levanta scripts/3d/casas/obra_casa.gd.
## Cada letra es 1 m² de una habitación ("." = fuera). Norte arriba; la fachada mira al SUR (hacia la cámara).
## Entre dos letras distintas sale sola una pared, y en las de fuera, ventanas con ritmo.
##
##   nombre     lo que se lee en el mapa
##   pieles     fachadas posibles (ver PIELES)
##   pisos      [{plano, cuartos {letra: tipo}, puertas, arcos, portones, sin_ventana}]
##              puertas y arcos: "x,y,lado" (la casilla y el lado n/s/e/o donde está el hueco)
##              portones: [x, y, lado, ancho en casillas]
##   escaleras  [{piso, tramos: [{r: [x,y,ancho,alto], dir, de, a}]}]  dir = hacia dónde SUBE; de/a en metros
##   tejados    [{r, y, tipo: dos_x|dos_z|cuatro|agua_n|agua_s|agua_e|agua_o|plano, alto, piso?}]
##              agua_s = baja hacia el sur. piso: con qué piso se esconde (si falta, con el techo)
##   fachada_mas  pisos de mentira encima (bloques): solo se ven desde fuera
##   piezas     [[modelo, x, y (altura), z, giro en grados, piso]]   adornos de Blender (assets/casas)

const ALTO_PISO := 3.0

## muro y muro2 (desde el piso 1): material de fuera. tinte: color de la pintura (varios: elige uno la semilla).
const PIELES := {
	"tronco": {"muro": "tronco", "tintes": ["ffffff", "d8cdbd", "c9a37e"], "marco": ["8fb0b5", "e6d9b8", "5f7a63", "6d8fa8"],
		"techo": "pizarra", "tinte_techo": ["d8d8d0"], "ventana": "ventana_tallada", "piso_techo": "tabla"},
	"tabla": {"muro": "tabla", "tintes": ["5f7a63", "c98f2b", "6d93a0", "a4553a", "b7a77c", "7f8a55"], "marco": ["e6d9b8", "e8e4d8"],
		"techo": "pizarra", "tinte_techo": ["d8d8d0", "c0aa9a"], "ventana": "ventana_tallada", "piso_techo": "tabla"},
	"tabla_chapa": {"muro": "tabla", "tintes": ["8fb0b5", "b98b4a", "86594a", "72806a"], "marco": ["e6d9b8"],
		"techo": "chapa_techo", "tinte_techo": ["8c3a2c", "56705c", "6f6a62"], "ventana": "ventana_tallada", "piso_techo": "tabla"},
	"revoque": {"muro": "revoque", "tintes": ["d9b777", "cf9f74", "b9c0a0", "d8cdb0"], "marco": ["efe6cf"],
		"techo": "chapa_techo", "tinte_techo": ["7c3a2c", "56705c"], "ventana": "ventana_moldura", "piso_techo": "revoque"},
	"ladrillo": {"muro": "ladrillo", "tintes": ["d8c9b4", "c0a590"], "marco": ["dcd2bc"],
		"techo": "pizarra", "tinte_techo": ["d8d8d0"], "ventana": "ventana_simple", "piso_techo": "tabla"},
	"panel": {"muro": "panel", "tintes": ["ffffff", "e6d9c0", "d2dcd8", "e0b48a", "b7ccae", "dfa38c", "a6c2cf"], "marco": ["d8d2c2", "7d6a50"],
		"techo": "brea", "tinte_techo": ["ffffff"], "ventana": "ventana_panel", "piso_techo": "panel"},
	"oficial": {"muro": "revoque", "tintes": ["e0b45c", "c9a06a"], "marco": ["f2ead6"],
		"techo": "chapa_techo", "tinte_techo": ["7c2a22", "6f6a62"], "ventana": "ventana_moldura", "piso_techo": "revoque"},
	"milicia": {"muro": "revoque", "tintes": ["8fa9bb"], "marco": ["e8e4d8"],
		"techo": "chapa_techo", "tinte_techo": ["4f6272"], "ventana": "ventana_simple", "piso_techo": "revoque"},
	"chapa": {"muro": "chapa_techo", "tintes": ["7d8a6a", "9a5a42", "7a8894", "a89058"], "marco": ["55504a"],
		"techo": "chapa_techo", "tinte_techo": ["8a847a"], "ventana": "ventana_simple", "piso_techo": "chapa_techo"},
}

const PLANTAS := {
	# ---------------------------------------------------------------- casas de campo, una planta
	"cabana": {"nombre": "the hunter's cabin", "pieles": ["tronco"], "pisos": [{
			"plano": ["SSSSKKK", "SSSSKKK", "SSSSKKK", "BBRRRRR", "BBRRRRR"],
			"cuartos": {"S": "dormitorio", "K": "cocina", "R": "recibidor", "B": "bano"},
			"puertas": ["5,4,s", "3,3,n", "5,3,n", "2,3,o"]}],
		"tejados": [{"r": [0, 0, 7, 5], "y": 3.0, "tipo": "dos_x", "alto": 2.0}],
		"piezas": [["porche", 5.5, 0, 5.0, 0, 0], ["chimenea", 1.5, 4.0, 1.6, 0, 9]]},
	"dacha": {"nombre": "a wooden dacha", "pieles": ["tabla", "tronco", "tabla_chapa"], "pisos": [{
			"plano": ["DDDDBBKKK", "DDDDBBKKK", "DDDDRRKKK", "SSSSRRKKK", "SSSSRRKKK", "SSSSRRKKK"],
			"cuartos": {"D": "dormitorio", "S": "sala", "B": "bano", "R": "recibidor", "K": "cocina"},
			"puertas": ["4,5,s", "4,2,o", "4,2,n", "8,1,e"], "arcos": ["4,4,o", "5,3,e"]}],
		"tejados": [{"r": [0, 0, 9, 6], "y": 3.0, "tipo": "dos_x", "alto": 2.3}],
		"piezas": [["porche", 4.5, 0, 6.0, 0, 0], ["chimenea", 7.4, 4.2, 2.0, 0, 9], ["antena", 2.0, 5.1, 3.0, 20, 9]]},
	"dacha_galeria": {"nombre": "a dacha with a veranda", "pieles": ["tabla", "tabla_chapa"], "pisos": [{
			"plano": ["DDDNNNBBKKK", "DDDNNNBBKKK", "DDDNNNBBKKK", "PPPPPPPPKKK", "PPPPPPPPKKK", "SSSSSRRRKKK", "SSSSSRRRTTT", "SSSSSRRRTTT", "SSSSSRRRTTT"],
			"cuartos": {"D": "dormitorio", "N": "dormitorio_ninos", "B": "bano", "K": "cocina", "P": "pasillo", "S": "sala", "R": "recibidor", "T": "deposito"},
			"puertas": ["6,8,s", "1,3,n", "4,3,n", "6,3,n", "9,6,n", "10,1,e"], "arcos": ["7,4,e", "2,4,s", "6,5,n"]}],
		"tejados": [{"r": [0, 0, 11, 9], "y": 3.0, "tipo": "dos_x", "alto": 2.8}],
		"piezas": [["porche", 6.5, 0, 9.0, 0, 0], ["chimenea", 9.6, 4.6, 3.0, 0, 9], ["antena", 3.0, 5.7, 4.5, -30, 9]]},
	# ---------------------------------------------------------------- dachas con piso de arriba
	"dacha_altillo": {"nombre": "a dacha with an attic", "pieles": ["tabla", "tabla_chapa", "tronco"], "pisos": [{
			"plano": ["DDDDRRRRBBWW", "DDDDRRRRBBWW", "DDDDRRRRBBWW", "SSSSRRRRKKKK", "SSSSRRRRKKKK", "SSSSRRRRKKKK", "SSSSRRRRKKKK"],
			"cuartos": {"D": "dormitorio", "R": "recibidor", "B": "bano", "W": "lavadero", "S": "sala", "K": "cocina"},
			"puertas": ["5,6,s", "4,1,o", "7,0,e", "10,3,n"], "arcos": ["4,4,o", "7,6,e"]},
		{"plano": ["..NNNPPPMM..", "..NNNPPPMM..", "..NNNPPPMM..", "..LLLPPPMM..", "..LLLPPPMM..", "..LLLPPPMM..", "..LLLPPPMM.."],
			"cuartos": {"N": "dormitorio", "L": "dormitorio_ninos", "P": "pasillo", "M": "altillo"},
			"puertas": ["5,1,o", "5,5,o", "7,0,e"]}],
		"escaleras": [{"piso": 0, "tramos": [{"r": [7, 1, 1, 4], "dir": "n", "de": 0.0, "a": 3.0}]}],
		"tejados": [{"r": [2, 0, 8, 7], "y": 6.0, "tipo": "dos_z", "alto": 2.9},
			{"r": [0, 0, 2, 7], "y": 3.0, "tipo": "agua_o", "alto": 1.25, "piso": 1}, {"r": [10, 0, 2, 7], "y": 3.0, "tipo": "agua_e", "alto": 1.25, "piso": 1}],
		"piezas": [["porche", 5.5, 0, 7.0, 0, 0], ["chimenea", 4.0, 7.2, 2.2, 0, 9], ["balcon_madera", 6.0, 3.0, 7.0, 0, 1]]},
	"dacha_torre": {"nombre": "a narrow two-storey dacha", "pieles": ["tronco", "tabla"], "pisos": [{
			"plano": ["KKKKRRR", "KKKKRRR", "KKKKRRR", "SSSSRRR", "SSSSRRR", "SSSSRRR", "SSSSRRR"],
			"cuartos": {"K": "cocina", "R": "recibidor", "S": "sala"},
			"puertas": ["5,6,s", "4,1,o"], "arcos": ["4,4,o", "1,2,s"]},
		{"plano": ["BBBBPPP", "BBBBPPP", "BBBBPPP", "DDDDPPP", "DDDDPPP", "DDDDPPP", "DDDDPPP"],
			"cuartos": {"B": "bano", "P": "pasillo", "D": "dormitorio"},
			"puertas": ["4,0,o", "4,5,o"]}],
		"escaleras": [{"piso": 0, "tramos": [{"r": [6, 1, 1, 4], "dir": "n", "de": 0.0, "a": 3.0}]}],
		"tejados": [{"r": [0, 0, 7, 7], "y": 6.0, "tipo": "dos_z", "alto": 2.6}],
		"piezas": [["porche", 5.5, 0, 7.0, 0, 0], ["chimenea", 2.0, 7.0, 2.0, 0, 9], ["antena", 5.0, 7.3, 4.5, 40, 9]]},
	"casa_dos": {"nombre": "a two-storey house", "pieles": ["revoque", "ladrillo", "tabla_chapa"], "pisos": [{
			"plano": ["KKKKRRRCCCC", "KKKKRRRCCCC", "KKKKRRRCCCC", "KKKKRRRCCCC", "BBBBRRRSSSS", "BBBBRRRSSSS", "OOOORRRSSSS", "OOOORRRSSSS", "OOOORRRSSSS"],
			"cuartos": {"K": "cocina", "C": "comedor", "B": "bano", "S": "sala", "O": "despacho", "R": "recibidor"},
			"puertas": ["5,8,s", "4,4,o", "4,7,o", "2,0,n"], "arcos": ["4,1,o", "6,0,e", "6,7,e", "8,3,s"]},
		{"plano": ["MMMMPPPNNNN", "MMMMPPPNNNN", "MMMMPPPNNNN", "MMMMPPPNNNN", "BBBBPPPNNNN", "BBBBPPPHHHH", "GGGGPPPHHHH", "GGGGPPPHHHH", "GGGGPPPHHHH"],
			"cuartos": {"M": "dormitorio", "N": "dormitorio", "G": "dormitorio_ninos", "H": "despacho", "B": "bano", "P": "pasillo"},
			"puertas": ["4,1,o", "4,4,o", "4,7,o", "6,1,e", "6,7,e"]}],
		"escaleras": [{"piso": 0, "tramos": [{"r": [6, 2, 1, 4], "dir": "n", "de": 0.0, "a": 3.0}]}],
		"tejados": [{"r": [0, 0, 11, 9], "y": 6.0, "tipo": "cuatro", "alto": 2.6}],
		"piezas": [["porche", 5.5, 0, 9.0, 0, 0], ["chimenea", 2.5, 7.0, 3.0, 0, 9], ["chimenea", 8.6, 7.0, 3.4, 0, 9]]},
	"casa_doble": {"nombre": "a house for two families", "pieles": ["tabla", "revoque", "ladrillo"], "pisos": [{
			"plano": ["DDDBBKKKkkkbbddd", "DDDBBKKKkkkbbddd", "DDDBBKKKkkkbbddd", "SSSRRKKKkkkrrsss", "SSSRRKKKkkkrrsss", "SSSRRKKKkkkrrsss", "SSSRRKKKkkkrrsss"],
			"cuartos": {"D": "dormitorio", "B": "bano", "K": "cocina", "S": "sala", "R": "recibidor", "d": "dormitorio_ninos", "b": "bano", "k": "cocina", "s": "sala", "r": "recibidor"},
			"puertas": ["3,6,s", "4,3,n", "1,3,n", "12,6,s", "11,3,n", "14,3,n", "7,2,e"], "arcos": ["3,4,o", "4,4,e", "12,4,e", "11,4,o"]}],
		"tejados": [{"r": [0, 0, 16, 7], "y": 3.0, "tipo": "dos_x", "alto": 2.5}],
		"piezas": [["porche", 3.5, 0, 7.0, 0, 0], ["porche", 12.5, 0, 7.0, 0, 0], ["chimenea", 6.5, 4.1, 2.2, 0, 9], ["chimenea", 9.5, 4.1, 2.2, 0, 9], ["antena", 2.0, 5.3, 3.5, 10, 9]]},
	"casa_campo": {"nombre": "a farmhouse with a barn", "pieles": ["tabla", "tronco", "tabla_chapa"], "pisos": [{
			"plano": ["DDDDBBKKKGGGGGGG", "DDDDBBKKKGGGGGGG", "DDDDRRKKKGGGGGGG", "SSSSRRKKKGGGGGGG", "SSSSRRKKKGGGGGGG", "SSSSRRKKKGGGGGGG", ".........GGGGGGG", ".........GGGGGGG", ".........GGGGGGG"],
			"cuartos": {"D": "dormitorio", "S": "sala", "B": "bano", "R": "recibidor", "K": "cocina", "G": "establo"},
			"puertas": ["4,5,s", "4,2,o", "4,2,n", "8,4,e"], "arcos": ["4,4,o", "5,3,e"], "portones": [[11, 8, "s", 3]]}],
		"tejados": [{"r": [0, 0, 9, 6], "y": 3.0, "tipo": "dos_x", "alto": 2.1}, {"r": [9, 0, 7, 9], "y": 3.0, "tipo": "dos_z", "alto": 3.3}],
		"piezas": [["porche", 4.5, 0, 6.0, 0, 0], ["chimenea", 2.6, 4.2, 2.0, 0, 9]]},
	# ---------------------------------------------------------------- ciudad y servicios
	"jruschovka": {"nombre": "a Khrushchyovka block", "pieles": ["panel"], "rotulo": ["ПОДЪЕЗД №1", "Entrance no. 1. There is no no. 2."], "fachada_mas": 3, "pisos": [{
			"plano": ["DDDSSSTTTsssddd", "DDDSSSTTTsssddd", "DDDSSSTTTsssddd", "DDDSSSEEEsssddd", "BBBSSSEEEsssbbb", "BBBPPPEEEpppbbb", "KKKPPPEEEpppkkk", "KKKPPPEEEpppkkk", "KKKNNNEEEnnnkkk", "KKKNNNEEEnnnkkk"],
			"cuartos": {"D": "dormitorio", "S": "sala", "T": "deposito", "B": "bano", "P": "pasillo", "K": "cocina", "N": "dormitorio_ninos", "E": "escalera",
				"d": "dormitorio", "s": "sala", "b": "bano", "p": "pasillo", "k": "cocina", "n": "dormitorio_ninos"},
			"puertas": ["7,9,s", "6,7,o", "8,7,e", "3,2,o", "3,5,o", "3,7,o", "4,7,s", "11,2,e", "11,5,e", "11,7,e", "10,7,s", "9,1,o"],
			"arcos": ["4,5,n", "10,5,n"]},
		{"plano": ["DDDSSSTTTsssddd", "DDDSSSTTTsssddd", "DDDSSSTTTsssddd", "DDDSSSEEEsssddd", "BBBSSSEEEsssbbb", "BBBPPPEEEpppbbb", "KKKPPPEEEpppkkk", "KKKPPPEEEpppkkk", "KKKNNNEEEnnnkkk", "KKKNNNEEEnnnkkk"],
			"cuartos": {"D": "dormitorio", "S": "sala", "T": "despacho", "B": "bano", "P": "pasillo", "K": "cocina", "N": "dormitorio_ninos", "E": "escalera",
				"d": "dormitorio", "s": "sala", "b": "bano", "p": "pasillo", "k": "cocina", "n": "dormitorio_ninos"},
			"puertas": ["6,7,o", "8,7,e", "3,2,o", "3,5,o", "3,7,o", "4,7,s", "11,2,e", "11,5,e", "11,7,e", "10,7,s", "5,1,e"],
			"arcos": ["4,5,n", "10,5,n"], "huecos": [[7, 4, 1, 3]]}],
		"escaleras": [{"piso": 0, "material": "hormigon", "tramos": [{"r": [6, 4, 1, 3], "dir": "n", "de": 0.0, "a": 1.5}, {"r": [6, 3, 3, 1], "dir": "n", "de": 1.5, "a": 1.5}, {"r": [8, 4, 1, 3], "dir": "s", "de": 1.5, "a": 3.0}]}],
		"tejados": [{"r": [0, 0, 15, 10], "y": 15.0, "tipo": "plano", "alto": 0.7}],
		"piezas": [["portal", 7.5, 0, 10.0, 0, 0], ["balcon_cerrado", 1.5, 3.0, 10.0, 0, 1], ["balcon_cerrado", 13.5, 3.0, 10.0, 0, 1],
			["balcon_cerrado", 1.5, 6.0, 10.0, 0, 9], ["balcon_cerrado", 13.5, 9.0, 10.0, 0, 9], ["balcon_cerrado", 1.5, 12.0, 10.0, 0, 9], ["balcon_cerrado", 13.5, 12.0, 10.0, 0, 9],
			["balcon_abierto", 13.5, 6.0, 10.0, 0, 9], ["balcon_abierto", 1.5, 9.0, 10.0, 0, 9],
			["antena", 3.0, 15.0, 4.0, 15, 9], ["antena", 8.0, 15.0, 6.0, 80, 9], ["antena", 12.0, 15.0, 3.0, -40, 9], ["caseta_techo", 7.5, 15.0, 4.5, 0, 9]]},
	"barraca": {"nombre": "the workers' barracks", "pieles": ["tabla", "tabla_chapa"], "pisos": [{
			"plano": ["AAAACCCCDDDDFFFFF", "AAAACCCCDDDDFFFFF", "AAAACCCCDDDDFFFFF", "HHHHHHHHHHHHHHHHH", "HHHHHHHHHHHHHHHHH", "KKKKKRRRUUUUUBBBB", "KKKKKRRRUUUUUBBBB", "KKKKKRRRUUUUUBBBB"],
			"cuartos": {"A": "cuartel", "C": "dormitorio", "D": "cuartel", "F": "cuartel", "H": "pasillo", "K": "cocina", "R": "recibidor", "U": "comedor", "B": "bano"},
			"puertas": ["6,7,s", "2,3,n", "6,3,n", "10,3,n", "14,3,n", "15,4,s", "0,4,o"], "arcos": ["2,4,s", "6,5,n", "10,4,s"]}],
		"tejados": [{"r": [0, 0, 17, 8], "y": 3.0, "tipo": "dos_x", "alto": 2.2}],
		"piezas": [["porche", 6.5, 0, 8.0, 0, 0], ["chimenea", 2.5, 4.0, 5.5, 0, 9], ["chimenea", 12.0, 4.0, 2.4, 0, 9]]},
	"garajes": {"nombre": "the garage cooperative", "pieles": ["chapa"], "sin_ventanas": true, "pisos": [{
			"plano": ["AAAACCCCDDDDFFFF", "AAAACCCCDDDDFFFF", "AAAACCCCDDDDFFFF", "AAAACCCCDDDDFFFF", "AAAACCCCDDDDFFFF", "AAAACCCCDDDDFFFF"],
			"cuartos": {"A": "garaje", "C": "taller", "D": "garaje", "F": "deposito"},
			"puertas": ["12,3,o"], "portones": [[1, 5, "s", 2], [5, 5, "s", 2], [9, 5, "s", 2]]}],
		"tejados": [{"r": [0, 0, 16, 6], "y": 3.0, "tipo": "agua_n", "alto": 0.7}], "piezas": []},
	"planta_admin": {"nombre": "the plant offices", "pieles": ["panel"], "rotulo": ["УПРАВЛЕНИЕ", "Everything is normal. Please hurry."], "pisos": [{
			"plano": ["AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "HHHHHHHHHHHHHHHHHHHH", "HHHHHHHHHHHHHHHHHHHH", "OOOOBBBRRRRRRMMMMMMM", "OOOOBBBRRRRRRMMMMMMM", "OOOOBBBRRRRRRMMMMMMM", "OOOOBBBRRRRRRMMMMMMM", "OOOOBBBRRRRRRMMMMMMM"],
			"cuartos": {"A": "vestuario", "U": "escalera", "C": "deposito", "H": "pasillo", "O": "consultorio", "B": "bano", "R": "recibidor", "M": "comedor"},
			"puertas": ["9,11,s", "10,11,s", "3,5,n", "16,5,n", "2,6,s", "5,6,s", "19,5,e"], "arcos": ["8,5,n", "11,5,n", "9,7,n", "10,7,n", "15,6,s", "16,6,s"]},
		{"plano": ["AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "HHHHHHHHHHHHHHHHHHHH", "HHHHHHHHHHHHHHHHHHHH", "DDDDKKKKKKKKKKKKKKKK", "DDDDKKKKKKKKKKKKKKKK", "DDDDKKKKKKKKKKKKKKKK", "DDDDKKKKKKKKKKKKKKKK", "DDDDKKKKKKKKKKKKKKKK"],
			"cuartos": {"A": "despacho", "U": "escalera", "C": "oficina", "H": "pasillo", "D": "deposito", "K": "control"},
			"puertas": ["3,5,n", "16,5,n", "2,6,s", "5,6,s", "16,6,s"], "arcos": ["8,5,n", "12,5,n"]}],
		"escaleras": [{"piso": 0, "material": "hormigon", "tramos": [{"r": [8, 0, 4, 2], "dir": "e", "de": 0.0, "a": 3.0}]}],
		"tejados": [{"r": [0, 0, 20, 12], "y": 6.0, "tipo": "plano", "alto": 0.7}],
		"piezas": [["portico", 10.0, 0, 12.0, 0, 9]]},
	"cultura": {"nombre": "the House of Culture", "pieles": ["oficial"], "rotulo": ["ДОМ КУЛЬТУРЫ", "Fun is on Thursdays. It is Friday."], "pisos": [{
			"plano": ["AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "HHHHHHHHHHHHHHHHHHHH", "HHHHHHHHHHHHHHHHHHHH",
				"OOOOBBBRRRRRRMMMMMMM", "OOOOBBBRRRRRRMMMMMMM", "OOOOBBBRRRRRRMMMMMMM", "OOOOBBBRRRRRRMMMMMMM", "OOOOBBBRRRRRRMMMMMMM"],
			"cuartos": {"A": "aula", "U": "escalera", "C": "aula", "H": "pasillo", "O": "oficina", "B": "bano", "R": "recibidor", "M": "comedor"},
			"puertas": ["9,11,s", "10,11,s", "3,5,n", "16,5,n", "2,6,s", "5,6,s", "0,5,o"], "arcos": ["8,5,n", "11,5,n", "9,7,n", "10,7,n", "15,6,s", "16,6,s"]},
		{"plano": ["AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "AAAAAAAUUUUUUCCCCCCC", "HHHHHHHHHHHHHHHHHHHH", "HHHHHHHHHHHHHHHHHHHH",
				"OOOOBBBLLLLLLMMMMMMM", "OOOOBBBLLLLLLMMMMMMM", "OOOOBBBLLLLLLMMMMMMM", "OOOOBBBLLLLLLMMMMMMM", "OOOOBBBLLLLLLMMMMMMM"],
			"cuartos": {"A": "aula", "U": "escalera", "C": "aula", "H": "pasillo", "O": "despacho", "B": "deposito", "L": "sala", "M": "aula"},
			"puertas": ["3,5,n", "16,5,n", "2,6,s", "5,6,s", "16,6,s"], "arcos": ["8,5,n", "12,5,n", "9,6,s", "10,6,s"]}],
		"escaleras": [{"piso": 0, "material": "hormigon", "tramos": [{"r": [8, 0, 4, 2], "dir": "e", "de": 0.0, "a": 3.0}]}],
		"hojas": {"9,11,s,0": "vidrio", "10,11,s,0": "vidrio"}, "ventana_de": {"escalera": "ventana_vitral", "recibidor": "ventana_vitral", "sala": "ventana_vitral"},
		"tejados": [{"r": [0, 0, 20, 12], "y": 6.0, "tipo": "cuatro", "alto": 2.4}],
		"piezas": [["portico", 10.0, 0, 12.0, 0, 9]]},
	"milicia": {"nombre": "the militia station", "pieles": ["milicia"], "rotulo": ["МИЛИЦИЯ", "Your complaint is important to nobody"], "pisos": [{
			"plano": ["CCCJJJJOOOOO", "CCCJJJJOOOOO", "CCCJJJJOOOOO", "HHHHHHHHHHHH", "HHHHHHHHHHHH", "RRRRRBBBDDDD", "RRRRRBBBDDDD", "RRRRRBBBDDDD"],
			"cuartos": {"C": "deposito", "J": "cuartel", "O": "oficina", "H": "pasillo", "R": "recibidor", "B": "bano", "D": "despacho"},
			"puertas": ["2,7,s", "1,3,n", "5,3,n", "9,3,n", "6,4,s", "10,4,s", "11,3,e"], "arcos": ["2,5,n"]}],
		"tejados": [{"r": [0, 0, 12, 8], "y": 3.0, "tipo": "cuatro", "alto": 1.9}],
		"piezas": [["portal", 2.5, 0, 8.0, 0, 0], ["antena", 9.0, 4.4, 4.0, 0, 9]]},
	"consultorio": {"nombre": "the clinic", "pieles": ["revoque"], "rotulo": ["АМБУЛАТОРИЯ", "Free medicine. If there is any."], "pisos": [{
			"plano": ["CCCCEEEEFFFF", "CCCCEEEEFFFF", "CCCCEEEEFFFF", "HHHHHHHHHHHH", "HHHHHHHHHHHH", "RRRRRBBBDDDD", "RRRRRBBBDDDD", "RRRRRBBBDDDD"],
			"cuartos": {"C": "consultorio", "E": "consultorio", "F": "farmacia", "H": "pasillo", "R": "recibidor", "B": "bano", "D": "despacho"},
			"puertas": ["2,7,s", "1,3,n", "6,3,n", "9,3,n", "6,4,s", "10,4,s", "0,4,o"], "arcos": ["2,5,n"]}],
		"tejados": [{"r": [0, 0, 12, 8], "y": 3.0, "tipo": "dos_x", "alto": 2.2}],
		"piezas": [["portal", 2.5, 0, 8.0, 0, 0], ["chimenea", 7.0, 4.2, 3.0, 0, 9]]},
	"tienda": {"nombre": "the village shop", "pieles": ["revoque", "ladrillo"], "rotulo": ["ПРОДУКТЫ", "Today: queue. Tomorrow: also queue."], "pisos": [{
			"plano": ["WWWWWOOOBB", "WWWWWOOOBB", "WWWWWOOOBB", "TTTTTTTTTT", "TTTTTTTTTT", "TTTTTTTTTT", "TTTTTTTTTT", "TTTTTTTTTT"],
			"cuartos": {"W": "deposito", "O": "oficina", "B": "bano", "T": "tienda"},
			"puertas": ["4,7,s", "5,7,s", "2,3,n", "6,3,n", "7,1,e", "1,0,n"], "vidrieras": ["1,7,s", "8,7,s"]}],
		"hojas": {"4,7,s,0": "reja", "5,7,s,0": "reja"}, "tejados": [{"r": [0, 0, 10, 8], "y": 3.0, "tipo": "plano", "alto": 0.7}],
		"piezas": [["letras_productos", 5.0, 3.68, 7.95, 0, 9], ["portal", 5.0, 0, 8.0, 0, 0]]},
	"oficina": {"nombre": "the kolkhoz office", "pieles": ["oficial", "tabla"], "rotulo": ["КОНТОРА", "The plan is fulfilled. Do not ask which."], "pisos": [{
			"plano": ["OOOODDDBB", "OOOODDDBB", "OOOODDDBB", "OOOOHHHHH", "OOOOHHHHH", "LLLLRRRWW", "LLLLRRRWW", "LLLLRRRWW"],
			"cuartos": {"O": "oficina", "D": "despacho", "B": "bano", "H": "pasillo", "L": "sala", "R": "recibidor", "W": "deposito"},
			"puertas": ["5,7,s", "4,4,o", "5,3,n", "7,3,n", "7,4,s", "4,6,o"], "arcos": ["5,5,n"]}],
		"tejados": [{"r": [0, 0, 9, 8], "y": 3.0, "tipo": "dos_z", "alto": 2.3}],
		"piezas": [["porche", 5.5, 0, 8.0, 0, 0], ["chimenea", 2.6, 4.0, 2.0, 0, 9]]},
}

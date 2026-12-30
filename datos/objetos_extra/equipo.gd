extends RefCounted
## EQUIPO (23/12/2026): mochilas, cinturones, chalecos y cascos. Se suma solo a datos/objetos.gd.
## Se ponen y se sacan como la ropa (scripts/3d/invierno/ropero.gd); lo que hacen lo lleva scripts/modulos/equipo.gd.
##   prenda: [lugar, opción] de datos/personajes/catalogo.gd
##   equipo: los números de cada pieza
##     mochilas     kilos, huecos; mojada = parte de los kilos que quedan si te empapas
##     cinturones   mas_huecos, mas_kilos; bolsillos = accesos rápidos (tecla 9); recarga = duración de recargar;
##                  municion = parte de su peso que cuenta
##     protección   golpe, mordida, bala = parte del daño que para (0.3 = 30 %) si el golpe cae en esa zona;
##                  vida = daño que aguanta antes de romperse; moja = la lluvia lo deshace;
##                  arreglo = con qué se emparcha ("t" trapo, "h" chatarra)
##     suena        tela, hebilla, chapa, casco, papel (assets/audio/mundo/equipo)
##     frase / pero lo que se lee al ponérselo y su defecto
## Los demás defectos (ruido, que te vean, cansancio...) están en datos/personajes/rasgos.gd.

static var LISTA := {
	"avoska": {"nombre": "Carryless String Bag", "color": Color(0.62, 0.30, 0.22), "icono": "res://assets/objetos/avoska.png",
		"modelo": "res://assets/equipo/avoska.tscn", "peso": 0.1, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["espalda", "avoska"], "color_prenda": "", "equipo": {"kilos": 16.0, "huecos": 8, "suena": "tela", "frase": "String bag on. Everyone can see what you have. That is called transparency.", "pero": "Everybody can see your groceries"}},
	"mochila_vieja": {"nombre": "Saggy Old Rucksack", "color": Color(0.35, 0.33, 0.24), "icono": "res://assets/objetos/mochila_vieja.png",
		"modelo": "res://assets/equipo/mochila_vieja.tscn", "peso": 1.0, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["espalda", "mochila"], "color_prenda": "", "equipo": {"kilos": 25.0, "huecos": 12, "suena": "tela", "frase": "The old rucksack. It smells of its previous eleven owners.", "pero": "Bouncy and easy to spot"}},
	"mochila_pionero": {"nombre": "Skipschool Satchel", "color": Color(0.62, 0.18, 0.13), "icono": "res://assets/objetos/mochila_pionero.png",
		"modelo": "res://assets/equipo/mochila_pionero.tscn", "peso": 1.2, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["espalda", "pionero"], "color_prenda": "", "equipo": {"kilos": 24.0, "huecos": 14, "suena": "hebilla", "frase": "Always ready! Your shoulders were ready when you were nine.", "pero": "Bright red, and cut for a nine-year-old"}},
	"bolso_cartero": {"nombre": "Neverdeliver Postman's Bag", "color": Color(0.42, 0.27, 0.16), "icono": "res://assets/objetos/bolso_cartero.png",
		"modelo": "res://assets/equipo/bolso_cartero.tscn", "peso": 1.4, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["espalda", "cartero"], "color_prenda": "", "equipo": {"kilos": 26.0, "huecos": 16, "suena": "hebilla", "frase": "Postal bag on. Forty letters inside, all of them returned.", "pero": "Swings around when you swing"}},
	"veshmeshok": {"nombre": "Potato Sackski", "color": Color(0.40, 0.38, 0.27), "icono": "res://assets/objetos/veshmeshok.png",
		"modelo": "res://assets/equipo/veshmeshok.tscn", "peso": 0.8, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["espalda", "veshmeshok"], "color_prenda": "", "equipo": {"kilos": 36.0, "huecos": 14, "mojada": 0.8, "suena": "tela", "frase": "A sack with ropes. Engineering stopped here on purpose.", "pero": "Soaks up water: carries a fifth less when wet"}},
	"mochila_militar": {"nombre": "Marchnyet Mountain Pack", "color": Color(0.31, 0.33, 0.22), "icono": "res://assets/objetos/mochila_militar.png",
		"modelo": "res://assets/equipo/mochila_militar.tscn", "peso": 2.8, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["espalda", "militar"], "color_prenda": "", "equipo": {"kilos": 48.0, "huecos": 22, "suena": "hebilla", "frase": "You now carry a wardrobe. Uphill, both ways.", "pero": "Slow, tiring and visible from the next district"}},
	"mochila_liquidador": {"nombre": "Hazmattress Pack", "color": Color(0.44, 0.45, 0.42), "icono": "res://assets/objetos/mochila_liquidador.png",
		"modelo": "res://assets/equipo/mochila_liquidador.tscn", "peso": 3.0, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["espalda", "liquidador"], "color_prenda": "", "equipo": {"kilos": 42.0, "huecos": 20, "suena": "chapa", "frase": "Lead-lined. The counter only clicks out of habit.", "pero": "Clanks, and clicks for no reason"}},
	"cinturon_conscripto": {"nombre": "Giveupski Belt", "color": Color(0.36, 0.23, 0.14), "icono": "res://assets/objetos/cinturon_conscripto.png",
		"modelo": "res://assets/equipo/cinturon_conscripto.tscn", "peso": 0.5, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["cintura", "conscripto"], "color_prenda": "", "equipo": {"mas_huecos": 2, "mas_kilos": 0.0, "bolsillos": 2, "recarga": 0.9, "suena": "hebilla", "frase": "Buckle up, private. The star goes in front.", "pero": "The buckle shines in moonlight"}},
	"cinturon_herramientas": {"nombre": "Toolater Toolbelt", "color": Color(0.50, 0.33, 0.18), "icono": "res://assets/objetos/cinturon_herramientas.png",
		"modelo": "res://assets/equipo/cinturon_herramientas.tscn", "peso": 1.5, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["cintura", "herramientas"], "color_prenda": "", "equipo": {"mas_huecos": 4, "mas_kilos": 2.0, "bolsillos": 1, "suena": "chapa", "frase": "Toolbelt on. You jingle like a state inspection.", "pero": "Jingles when you walk"}},
	"canana": {"nombre": "Bullet Beltski", "color": Color(0.40, 0.25, 0.15), "icono": "res://assets/objetos/canana.png",
		"modelo": "res://assets/equipo/canana.tscn", "peso": 1.0, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["cintura", "canana"], "color_prenda": "", "equipo": {"mas_huecos": 2, "mas_kilos": 0.0, "bolsillos": 2, "recarga": 0.75, "municion": 0.5, "suena": "hebilla", "frase": "Cartridge belt on. Reloads faster, sits down slower.", "pero": "Hard to sprint with"}},
	"chaleco_diarios": {"nombre": "Newspaper Vestski", "color": Color(0.72, 0.68, 0.58), "icono": "res://assets/objetos/chaleco_diarios.png",
		"modelo": "res://assets/equipo/chaleco_diarios.tscn", "peso": 0.8, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["pecho", "diarios"], "color_prenda": "", "equipo": {"golpe": 0.12, "mordida": 0.25, "bala": 0.02, "vida": 40.0, "moja": true, "arreglo": "t", "suena": "papel", "frase": "Wrapped in good news. Nothing gets through good news.", "pero": "Falls apart in the rain"}},
	"chaleco_alfombra": {"nombre": "Babushka Wall Carpet Armour", "color": Color(0.55, 0.16, 0.13), "icono": "res://assets/objetos/chaleco_alfombra.png",
		"modelo": "res://assets/equipo/chaleco_alfombra.tscn", "peso": 3.0, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["pecho", "alfombra"], "color_prenda": "", "equipo": {"golpe": 0.18, "mordida": 0.35, "bala": 0.05, "vida": 90.0, "arreglo": "t", "suena": "tela", "frase": "Grandmother's wall, now on you. She will notice.", "pero": "Heavy, hot and slow to recover in"}},
	"chaleco_cartel": {"nombre": "Road Sign Vestski", "color": Color(0.72, 0.52, 0.16), "icono": "res://assets/objetos/chaleco_cartel.png",
		"modelo": "res://assets/equipo/chaleco_cartel.tscn", "peso": 4.5, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["pecho", "cartel"], "color_prenda": "", "equipo": {"golpe": 0.3, "mordida": 0.4, "bala": 0.2, "vida": 140.0, "arreglo": "h", "suena": "chapa", "frase": "Road sign on. The dead must now give way.", "pero": "Rattles, and it is a road sign"}},
	"chaleco_miliciano": {"nombre": "Stopsmost Vest", "color": Color(0.27, 0.31, 0.28), "icono": "res://assets/objetos/chaleco_miliciano.png",
		"modelo": "res://assets/equipo/chaleco_miliciano.tscn", "peso": 5.5, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["pecho", "miliciano"], "color_prenda": "", "equipo": {"golpe": 0.2, "mordida": 0.25, "bala": 0.5, "vida": 160.0, "arreglo": "h", "suena": "chapa", "frase": "Bulletproof on Tuesdays and Thursdays. What day is it?", "pero": "Weighs like a second opinion"}},
	"casco_obrero": {"nombre": "Hardlyworkin Hard Hat", "color": Color(0.80, 0.56, 0.18), "icono": "res://assets/objetos/casco_obrero.png",
		"modelo": "res://assets/equipo/casco_obrero.tscn", "peso": 0.4, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["sombrero", "obrero"], "color_prenda": "", "equipo": {"golpe": 0.35, "mordida": 0.2, "bala": 0.05, "vida": 60.0, "arreglo": "h", "suena": "casco", "frase": "Safety first. Everything else, never.", "pero": "Shiny: easy to spot"}},
	"sombrero_vaquero": {"nombre": "Fort Mullet Hat", "color": Color(0.90, 0.85, 0.74), "icono": "res://assets/objetos/sombrero_vaquero.png",
		"modelo": "res://assets/equipo/sombrero_vaquero.tscn", "peso": 0.3, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["sombrero", "vaquero"], "color_prenda": "#ece6d8", "equipo": {"golpe": 0.12, "mordida": 0.1, "bala": 0.02, "vida": 60.0, "arreglo": "t", "suena": "tela", "frase": "Hat on. Somewhere, an eagle files no paperwork.", "pero": "The Party can see it from space"}},
	"casco_acero": {"nombre": "Steel Helmetski", "color": Color(0.31, 0.35, 0.26), "icono": "res://assets/objetos/casco_acero.png",
		"modelo": "res://assets/equipo/casco_acero.tscn", "peso": 1.3, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["sombrero", "casco_acero"], "color_prenda": "", "equipo": {"golpe": 0.5, "mordida": 0.35, "bala": 0.35, "vida": 150.0, "arreglo": "h", "suena": "casco", "frase": "Steel helmet on. One size fits nobody.", "pero": "Heavy on the neck, cold on the ears"}},
	"casco_moto": {"nombre": "Barely Workinov Helmet", "color": Color(0.60, 0.15, 0.12), "icono": "res://assets/objetos/casco_moto.png",
		"modelo": "res://assets/equipo/casco_moto.tscn", "peso": 1.1, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["sombrero", "motociclista"], "color_prenda": "", "equipo": {"golpe": 0.5, "mordida": 0.5, "bala": 0.1, "vida": 110.0, "arreglo": "h", "suena": "casco", "frase": "Helmet on. The motorcycle is still in the queue.", "pero": "Fogs up: harder to get your breath back"}},
	"casco_olla": {"nombre": "Soup Potski Helmet", "color": Color(0.55, 0.57, 0.58), "icono": "res://assets/objetos/casco_olla.png",
		"modelo": "res://assets/equipo/casco_olla.tscn", "peso": 0.9, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["sombrero", "olla"], "color_prenda": "", "equipo": {"golpe": 0.4, "mordida": 0.3, "bala": 0.1, "vida": 70.0, "arreglo": "h", "suena": "casco", "frase": "Soup pot on. There was still some soup.", "pero": "Rings like a school bell"}},
	"casco_colador": {"nombre": "Colanderski", "color": Color(0.60, 0.62, 0.62), "icono": "res://assets/objetos/casco_colador.png",
		"modelo": "res://assets/equipo/casco_colador.tscn", "peso": 0.3, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["sombrero", "colador"], "color_prenda": "", "equipo": {"golpe": 0.15, "mordida": 0.15, "bala": 0.0, "vida": 35.0, "arreglo": "h", "suena": "casco", "frase": "Colander on. Good ventilation, bad idea.", "pero": "It has holes. That is the design"}},
}

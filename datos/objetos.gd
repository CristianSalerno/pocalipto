extends RefCounted
## DATOS DE LOS OBJETOS
## Aquí se definen todos los objetos que se pueden recoger.
## Para añadir uno nuevo, copia una línea y cambia la letra y los datos.
##   letra:  la que se usa en el mapa de texto (scripts/main.gd)
##   nombre: el que se ve en el juego
##   color:  color del cuadrado provisional en el suelo
##   icono:  dibujo que se ve en la ventana de inventario
##   peso:   kilos que pesa cada unidad (la mochila aguanta 25 kg)
##   pila:   cuántas unidades caben en un mismo hueco de la mochila
##   consumir (opcional): qué barras sube al comerlo o beberlo, y cuánto (de 0 a 100)
##   verbo (opcional):    palabra que se ve en el inventario ("Comer", "Beber"...)

const OBJETOS := {
	"m": {"nombre": "Madera", "color": Color(0.55, 0.35, 0.15), "icono": "res://assets/objetos/madera.png",
		"peso": 1.5, "pila": 10},
	"c": {"nombre": "Clavos", "color": Color(0.7, 0.7, 0.75), "icono": "res://assets/objetos/clavos.png",
		"peso": 0.02, "pila": 50},
	"l": {"nombre": "Lata de comida", "color": Color(0.85, 0.25, 0.2), "icono": "res://assets/objetos/lata.png",
		"peso": 0.4, "pila": 5,
		"consumir": {"hambre": 35.0}, "verbo": "Comer"},
	"a": {"nombre": "Agua", "color": Color(0.3, 0.6, 0.95), "icono": "res://assets/objetos/agua.png",
		"peso": 1.0, "pila": 5,
		"consumir": {"sed": 40.0}, "verbo": "Beber"},
	"t": {"nombre": "Trapo", "color": Color(0.85, 0.8, 0.7), "icono": "res://assets/objetos/trapo.png",
		"peso": 0.1, "pila": 10},
	"h": {"nombre": "Chatarra", "color": Color(0.55, 0.55, 0.6), "icono": "res://assets/objetos/chatarra.png",
		"peso": 1.0, "pila": 5},
	"v": {"nombre": "Venda", "color": Color(0.95, 0.95, 0.95), "icono": "res://assets/objetos/venda.png",
		"peso": 0.05, "pila": 5,
		"consumir": {"salud": 25.0}, "verbo": "Curarse"},
	"k": {"nombre": "Botiquín", "color": Color(0.85, 0.2, 0.2), "icono": "res://assets/objetos/botiquin.png",
		"peso": 0.5, "pila": 3,
		"consumir": {"salud": 60.0}, "verbo": "Curarse"},
	"p": {"nombre": "Pala", "color": Color(0.5, 0.45, 0.35), "icono": "res://assets/objetos/pala.png",
		"peso": 2.0, "pila": 1},
	"e": {"nombre": "Cemento", "color": Color(0.77, 0.67, 0.5), "icono": "res://assets/objetos/cemento.png",
		"peso": 2.0, "pila": 10},  # sacos que se encuentran en la fábrica, la gasolinera y la granja
	"b": {"nombre": "Bloque de hormigón", "color": Color(0.6, 0.6, 0.6), "icono": "res://assets/objetos/bloque.png",
		"peso": 0.08, "pila": 100},  # se hacen en la mesa de trabajo con cemento y agua
	"r": {"nombre": "Pastillas antirradiación", "color": Color(0.9, 0.78, 0.2), "icono": "res://assets/objetos/pastillas.png",
		"peso": 0.05, "pila": 10,
		"consumir": {"radiacion": -40.0}, "verbo": "Tomar"},  # en la gasolinera, la granja y las zonas contaminadas
}

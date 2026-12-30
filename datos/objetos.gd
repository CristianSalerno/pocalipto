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
##   verbo (opcional):    palabra que se ve en el inventario ("Eat", "Drink"...)
##   categorias (opcional): grupos que cruzan clases, como ["desayuno"] (rótulos en CATEGORIAS)
##   al_mojarse (opcional): si el agua llega a la mochila (al meterte hondo en una fuente o un
##                          lago), se convierte en el objeto de esa letra, o se pierde si es "".

## Los objetos nuevos (23/12/2026) van en datos/objetos_extra/<tema>.gd, cada uno con su
## "const LISTA := {...}" y claves de palabra entera ("vodka", "ushanka"...), y se suman aquí solos.

const EXTRA := ["comida", "medicinas", "abrigo", "vicios", "animales", "armas", "planta", "varios", "mar", "equipo", "ropa_propia", "legendarios", "traje_nuclear"]

static var OBJETOS: Dictionary = _juntar()

## Categorías que cruzan clases (DE-01): cada ficha dice las suyas con "categorias": ["desayuno"].
## Aquí solo está el rótulo; el filtro de la mochila se añade en scripts/hud/inventario/ventana_nueva.gd.
const CATEGORIAS := {"desayuno": "BREAKFAST"}


static func categorias(tipo: String) -> Array:
	return OBJETOS.get(tipo, {}).get("categorias", [])


static func de_categoria(categoria: String) -> Array:
	return OBJETOS.keys().filter(func(t): return categoria in categorias(t))



static func _juntar() -> Dictionary:
	var todos := BASE.duplicate()
	for tema in EXTRA:
		var ruta := "res://datos/objetos_extra/%s.gd" % tema
		if ResourceLoader.exists(ruta):
			todos.merge(load(ruta).LISTA)
	return todos


const BASE := {
	"m": {"nombre": "Woodski", "color": Color(0.55, 0.35, 0.15), "icono": "res://assets/objetos/madera.png",
		"peso": 1.5, "pila": 10},
	"c": {"nombre": "Nailski", "color": Color(0.7, 0.7, 0.75), "icono": "res://assets/objetos/clavos.png",
		"peso": 0.02, "pila": 50},
	"l": {"nombre": "Canned Foodski", "color": Color(0.85, 0.25, 0.2), "icono": "res://assets/objetos/lata.png",
		"peso": 0.4, "pila": 5,
		"consumir": {"hambre": 35.0}, "verbo": "Eat", "modulo": "tiendas"},  # se abre con abrelatas o a golpes (MS-05)
	"a": {"nombre": "Waterski", "color": Color(0.3, 0.6, 0.95), "icono": "res://assets/objetos/agua.png",
		"peso": 1.0, "pila": 5,
		"consumir": {"sed": 40.0}, "verbo": "Drink"},
	"t": {"nombre": "Ragski", "color": Color(0.85, 0.8, 0.7), "icono": "res://assets/objetos/trapo.png",
		"peso": 0.1, "pila": 10},
	"f": {"nombre": "Dayoff Spare Mag", "color": Color(0.35, 0.37, 0.42), "icono": "res://assets/objetos/cargador_pistola.png",
		"peso": 0.3, "pila": 5},  # lleno: 15 balas (datos/armas.gd)
	"h": {"nombre": "Scrapski", "color": Color(0.55, 0.55, 0.6), "icono": "res://assets/objetos/chatarra.png",
		"peso": 1.0, "pila": 5},
	"v": {"nombre": "Stickov Bandage", "color": Color(0.95, 0.95, 0.95), "icono": "res://assets/objetos/venda.png",
		"peso": 0.05, "pila": 5,
		"consumir": {"salud": 25.0}, "verbo": "Heal", "al_mojarse": "t"},  # una venda mojada es un trapo
	"k": {"nombre": "First Aidn't Kit", "color": Color(0.85, 0.2, 0.2), "icono": "res://assets/objetos/botiquin.png",
		"peso": 0.5, "pila": 3,
		"consumir": {"salud": 60.0}, "verbo": "Heal", "al_mojarse": "v"},  # solo se salva una venda
	"p": {"nombre": "Diglater Shovel", "color": Color(0.5, 0.45, 0.35), "icono": "res://assets/objetos/pala.png",
		"peso": 2.0, "pila": 1},
	"e": {"nombre": "Cementski", "color": Color(0.77, 0.67, 0.5), "icono": "res://assets/objetos/cemento.png",
		"peso": 2.0, "pila": 10, "al_mojarse": ""},  # (mojado se endurece) sacos que se encuentran en la fábrica, la gasolinera y la granja
	"b": {"nombre": "Concrete Blockski", "color": Color(0.6, 0.6, 0.6), "icono": "res://assets/objetos/bloque.png",
		"peso": 0.08, "pila": 100},  # se hacen en la mesa de trabajo con cemento y agua
	"r": {"nombre": "Glownyet Anti-Rad Pills", "color": Color(0.9, 0.78, 0.2), "icono": "res://assets/objetos/pastillas.png",
		"peso": 0.05, "pila": 10,
		"consumir": {"radiacion": -40.0}, "verbo": "Take", "al_mojarse": ""},  # (se deshacen)  # en la gasolinera, la granja y las zonas contaminadas
	"s": {"nombre": "Seedski", "color": Color(0.75, 0.62, 0.35), "icono": "res://assets/objetos/semillas.png",
		"peso": 0.02, "pila": 30},  # P4-01: se plantan en el huerto (en armarios, cajoneras y la granja)
	"g": {"nombre": "Veggieski", "color": Color(0.85, 0.3, 0.2), "icono": "res://assets/objetos/verduras.png",
		"peso": 0.3, "pila": 10,
		"consumir": {"hambre": 20.0, "sed": 5.0}, "verbo": "Eat"},  # P4-01: se cosechan en el huerto
	# Energía y vehículos (22/12/2026). "poner" = se usa sobre el mundo (energia_mundo.usar_objeto)
	"n": {"nombre": "Fuel Canski", "modelo": "res://assets/energia/bidon.glb", "color": Color(0.75, 0.15, 0.1), "icono": "res://assets/objetos/bidon_lleno.png",
		"peso": 8.0, "pila": 1, "poner": "nafta", "verbo": "Pour into vehicle"},  # 10 litros
	"o": {"nombre": "Empty Canski", "modelo": "res://assets/energia/bidon_plastico.glb", "color": Color(0.6, 0.25, 0.2), "icono": "res://assets/objetos/bidon_vacio.png",
		"peso": 1.0, "pila": 2},  # se llena en surtidores y barriles
	"x": {"nombre": "Fixlater Mechanic Kit", "modelo": "res://assets/energia/kit_mecanico.glb", "color": Color(0.3, 0.35, 0.45), "icono": "res://assets/objetos/kit_mecanico.png",
		"peso": 3.0, "pila": 2},
	"w": {"nombre": "Flatski Spare Wheel", "modelo": "res://assets/energia/rueda_auxilio.glb", "color": Color(0.12, 0.12, 0.13), "icono": "res://assets/objetos/rueda_auxilio.png",
		"peso": 8.0, "pila": 1},
	"y": {"nombre": "Deadski Car Battery", "modelo": "res://assets/energia/bateria_auto.glb", "color": Color(0.15, 0.2, 0.3), "icono": "res://assets/objetos/bateria_auto.png",
		"peso": 7.0, "pila": 1},
	"z": {"nombre": "Fixlater Engine Part", "modelo": "res://assets/energia/pieza_motor.glb", "color": Color(0.5, 0.5, 0.52), "icono": "res://assets/objetos/pieza_motor.png",
		"peso": 3.0, "pila": 3},
	"d": {"nombre": "Radiatorski", "modelo": "res://assets/energia/radiador.glb", "color": Color(0.4, 0.42, 0.45), "icono": "res://assets/objetos/radiador.png",
		"peso": 5.0, "pila": 1},
	"q": {"nombre": "Solar Panelski", "modelo": "res://assets/energia/panel_portatil.glb", "color": Color(0.1, 0.18, 0.4), "icono": "res://assets/objetos/panel_solar.png",
		"peso": 5.0, "pila": 1, "poner": "panel", "verbo": "Set up on the ground"},
}

extends RefCounted
## OBJETOS LEGENDARIOS (30/12/2026, pedidos por Pablo). Hay uno de cada por mapa, en cofres rojos en lugares
## difíciles (scripts/modulos/legendarios.gd). Cómo se usa cada uno, paso a paso: datos/legendarios.gd.
## Los modelos salen de _referencias/blender/legendarios/objetos.py y los íconos de tools/legendarios/iconos.gd.

const I := "res://assets/objetos/leg_"
const M := "res://assets/legendarios/"

static var LISTA := {
	"leg_clima": {"nombre": "Red October Sky", "color": Color("b8322a"), "icono": I + "clima.png", "modelo": M + "clima.glb",
		"peso": 9.0, "pila": 1, "modulo": "legendarios", "verbo": "Set up"},
	"leg_tesla": {"nombre": "Comrade Volt", "color": Color("4fa3d9"), "icono": I + "tesla.png", "modelo": M + "tesla.glb",
		"peso": 7.0, "pila": 1, "modulo": "legendarios", "verbo": "Set up"},
	"leg_sputnik": {"nombre": "Sputnik-K Uplink", "color": Color("a9b4b8"), "icono": I + "sputnik.png", "modelo": M + "sputnik.glb",
		"peso": 6.0, "pila": 1, "modulo": "legendarios", "verbo": "Set up"},
	"leg_exo": {"nombre": "Stakhanov-5 Exoskeleton", "color": Color("c98a2b"), "icono": I + "exo.png", "modelo": M + "exo.glb",
		"peso": 10.0, "pila": 1, "modulo": "legendarios", "verbo": "Set up"},
	"leg_samovar": {"nombre": "Eternal Tea Reactor", "color": Color("d6a23c"), "icono": I + "samovar.png", "modelo": M + "samovar.glb",
		"peso": 6.0, "pila": 1, "modulo": "legendarios", "verbo": "Set up"},
	"leg_acordeon": {"nombre": "Comrade Bayan", "color": Color("a32222"), "icono": I + "acordeon.png", "modelo": M + "acordeon.glb",
		"peso": 5.0, "pila": 1, "modulo": "legendarios", "verbo": "Set up"},
	"leg_laika": {"nombre": "Laika-2", "color": Color("9aa2a6"), "icono": I + "laika.png", "modelo": M + "laika.glb",
		"peso": 9.0, "pila": 1, "modulo": "legendarios", "verbo": "Set up"},
	"leg_cohete": {"nombre": "Gagarin Rocket Pack", "color": Color("d8d2c2"), "icono": I + "cohete.png", "modelo": M + "cohete.glb",
		"peso": 8.0, "pila": 1, "modulo": "legendarios", "verbo": "Set up"},
	"leg_valija": {"nombre": "Little Comrade", "color": Color("5b6b3a"), "icono": I + "valija.png", "modelo": M + "valija.glb",
		"peso": 10.0, "pila": 1, "modulo": "legendarios", "verbo": "Set up"},
	"leg_copiadora": {"nombre": "People's Photocopier", "color": Color("8c8a7a"), "icono": I + "copiadora.png", "modelo": M + "copiadora.glb",
		"peso": 12.0, "pila": 1, "modulo": "legendarios", "verbo": "Set up"},
}

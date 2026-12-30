extends Node3D
## MÓDULOS DEL MUNDO SOVIÉTICO (23/12/2026, ver PLAN_MUNDO.md).
## Cada parte nueva y grande del juego (casas, animales, mar, planta...) vive en su propio archivo
## scripts/modulos/<nombre>.gd y se engancha aquí, para no seguir engordando mundo_3d.gd.
## Un módulo es un Node3D. Todas estas funciones son opcionales:
##   mundo                    variable: la partida (scripts/3d/mundo_3d.gd). Se rellena sola.
##   poner_lugares()          al construir el mundo: elegir sitio, mundo.mundo_grande.reservar(zona) y levantar edificios.
##                            (el azar ya tiene la semilla del mapa: usa siempre azar(sal), nunca randi() suelto)
##   empezar(nueva)           ya está todo listo (jugador, hud, cámara). nueva = partida recién empezada.
##   guardar() -> Dictionary  lo que haya que recordar en la partida guardada.
##   cargar(d)                recibe lo mismo al cargar (después de empezar).
##   pistas() -> Array        hints de teclas a pie: {"accion", "texto", "detalle"?, "aprender"?}
##   al_consumir(tipo, datos) el jugador acaba de comer, beber o usar un objeto (tipo = clave en OBJETOS).
##   usar_objeto(tipo, datos) -> bool   objeto con "modulo": "<nombre>" en sus datos; true = se gasta uno.
##   al_nuevo_dia(n)
## Lo demás (su _process, su _unhandled_input, sus grupos) lo lleva cada módulo por su cuenta.
## Desde fuera: mundo.modulo("animales") (null si no está).

const LISTA := ["casas", "muebles", "tiendas", "pueblos", "animales", "mascota", "frio", "equipo", "empapado", "propaganda", "limosna",
	"sovietico", "vicios", "mar", "planta", "lugares", "campana", "interiores", "botin", "techos", "nafta", "gestos", "hogar", "aldeas", "destruccion", "habilidades", "legendarios", "cerros", "astucia", "cargar"]

var mundo: Node3D
var activos := {}


func preparar(p_mundo: Node3D) -> void:
	mundo = p_mundo
	for nombre in LISTA:
		var ruta := "res://scripts/modulos/%s.gd" % nombre
		if not ResourceLoader.exists(ruta):
			continue
		var guion: Script = load(ruta)
		if guion == null or not guion.can_instantiate():
			push_error("Módulo con errores: " + nombre)
			continue
		var m := Node3D.new()
		m.name = nombre.capitalize()
		m.set_script(guion)
		m.set("mundo", mundo)
		add_child(m)
		activos[nombre] = m


func llamar(funcion: String, argumentos := []) -> void:
	for nombre in activos:
		if activos[nombre].has_method(funcion):
			activos[nombre].callv(funcion, argumentos)


func guardar() -> Dictionary:
	var d := {}
	for nombre in activos:
		if activos[nombre].has_method("guardar"):
			d[nombre] = activos[nombre].guardar()
	return d


func cargar(d: Dictionary) -> void:
	var orden: Array = d.keys()
	if "habilidades" in orden:  # primero: de ella depende cuánto peso cabe en la mochila
		orden.erase("habilidades")
		orden.push_front("habilidades")
	for nombre in orden:
		if activos.has(nombre) and activos[nombre].has_method("cargar"):
			activos[nombre].cargar(d[nombre])


func pistas() -> Array:
	var lista: Array = []
	for nombre in activos:
		if activos[nombre].has_method("pistas"):
			lista.append_array(activos[nombre].pistas())
	return lista


## Azar propio de cada parte: el mismo mapa da siempre lo mismo (y online, igual en todos los ordenadores).
static func azar(semilla: int, sal: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d_%s" % [semilla, sal])
	return r

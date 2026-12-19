extends Node
## INTERRUPTORES DE LA FÍSICA NUEVA (rama experimento/fisicas).
## Está siempre cargado (autoload "Fisica", ver project.godot).
## Cada mejora se puede encender y apagar por separado desde el menú de desarrollo (F9),
## y la tecla U las enciende o apaga TODAS a la vez, para comparar con la física de antes.
##   - "auto":     agarre de ruedas, derrapes, inercia, peso de la carrocería y choques que rebotan.
##   - "bici":     modelo de bicicleta: se inclina según la curva, pedaladas y roces que deslizan.
##   - "jugador":  el personaje tarda un poco en arrancar y frenar (tiene peso) y se inclina.
##   - "objetos":  barriles y montones de neumáticos se empujan, ruedan y se caen.
##   - "camara":   la cámara tiembla con los golpes, se abre con la velocidad y se nota el impacto.
##   - "sonido":   motor, neumáticos, viento, golpes, bici y pasos.
##   - "efectos":  chispas, polvo y marcas de frenada en el suelo.
##   - "suavizado": en pantallas de 120 Hz, el personaje y los vehículos se dibujan entre dos pasos
##                  de física (si no, avanzan a tirones y parece que vibran).
##   - "subir_bajar": subir y bajar del coche y la bici con animación; en marcha frena antes de
##                  bajar, y con E dos veces te tiras rodando (ver scripts/3d/subir_bajar.gd).

signal cambiada(clave: String, valor: bool)

const NOMBRES := {
	"auto": "Auto: agarre, derrape, peso y choques",
	"bici": "Bici: inclinación, pedaladas y roces",
	"jugador": "Jugador: inercia y peso al moverse",
	"objetos": "Objetos que se empujan (barriles, neumáticos)",
	"camara": "Cámara: temblor, velocidad e impactos",
	"sonido": "Sonidos de motor, ruedas, golpes y pasos",
	"efectos": "Chispas, polvo y marcas de frenada",
	"suavizado": "Suavizado del movimiento (quita la vibración a 120 Hz)",
	"subir_bajar": "Subir y bajar con animación (frena antes; E dos veces: tirarse)",
}

var activas := {
	"auto": true, "bici": true, "jugador": true, "objetos": true,
	"camara": true, "sonido": true, "efectos": true, "suavizado": true, "subir_bajar": true,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("POCALIPTO_FISICA_VIEJA") != "":
		poner_todas(false)


## ¿Está encendida esta mejora?
func on(clave: String) -> bool:
	return activas.get(clave, false)


func poner(clave: String, valor: bool) -> void:
	if activas.get(clave) == valor:
		return
	activas[clave] = valor
	cambiada.emit(clave, valor)


func alternar(clave: String) -> void:
	poner(clave, not on(clave))


func todas_encendidas() -> bool:
	for k in activas:
		if not activas[k]:
			return false
	return true


func poner_todas(valor: bool) -> void:
	for k in activas.keys():
		poner(k, valor)


## U: todo nuevo o todo como antes.
func alternar_todas() -> bool:
	var nuevo := not todas_encendidas()
	poner_todas(nuevo)
	return nuevo

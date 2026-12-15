extends RefCounted
## MANDO DE PS5 (DualSense) y otros mandos (Xbox, Switch...).
## Godot reconoce el mando solo al enchufarlo por cable USB-C o conectarlo por Bluetooth.
## Aquí se dice qué botón hace cada cosa. Lo llama Ajustes al arrancar el juego.
##
##   Stick izquierdo .... moverse (en el coche y la bici: acelerar, frenar y girar)
##   Stick derecho ...... arriba/abajo: acercar o alejar la cámara
##   ✕ (Cruz) ........... usar, recoger, abrir, hablar, subir al coche · colocar al construir
##   ○ (Círculo) ........ rodar / saltar valla · en el inventario: tirar
##   □ (Cuadrado) ....... golpear
##   △ (Triángulo) ...... inventario (abrir y cerrar)
##   R2 ................. disparar (la primera vez saca la pistola) · al construir: girar o reparar
##   R1 ................. sacar o guardar la pistola · al construir: cambiar de pieza
##   L2 (mantener) ...... correr
##   L1 (mantener) ...... agacharse
##   Cruceta ↑ / ↓ ...... linterna / móvil
##   Cruceta ← / → ...... modo construcción / fabricar
##   R3 (pulsar stick) .. primera persona
##   L3 (pulsar stick) .. arreglar el coche que tienes al lado
##   Panel táctil ....... mapa
##   Create ............. ver la lista de botones
##   Options ............ pausa
## En los menús: cruceta o stick para elegir, ✕ para aceptar y ○ para volver.

const BOTONES := {
	"interactuar": [JOY_BUTTON_A],
	"inv_usar": [JOY_BUTTON_A],
	"construir_colocar": [JOY_BUTTON_A],
	"reiniciar": [JOY_BUTTON_A],
	"rodar": [JOY_BUTTON_B],
	"inv_tirar": [JOY_BUTTON_B],
	"golpear": [JOY_BUTTON_X],
	"inventario": [JOY_BUTTON_Y],
	"pistola": [JOY_BUTTON_RIGHT_SHOULDER],
	"construir_pieza": [JOY_BUTTON_RIGHT_SHOULDER],
	"agacharse": [JOY_BUTTON_LEFT_SHOULDER],
	"linterna": [JOY_BUTTON_DPAD_UP],
	"movil": [JOY_BUTTON_DPAD_DOWN],
	"construir": [JOY_BUTTON_DPAD_LEFT],
	"fabricar": [JOY_BUTTON_DPAD_RIGHT],
	"vista": [JOY_BUTTON_RIGHT_STICK],
	"reparar": [JOY_BUTTON_LEFT_STICK],
	"mapa": [JOY_BUTTON_TOUCHPAD],
	"ayuda": [JOY_BUTTON_BACK],
	"pausa": [JOY_BUTTON_START],
}

## [acción, eje, dirección]
const EJES := [
	["mover_izquierda", JOY_AXIS_LEFT_X, -1.0],
	["mover_derecha", JOY_AXIS_LEFT_X, 1.0],
	["mover_arriba", JOY_AXIS_LEFT_Y, -1.0],
	["mover_abajo", JOY_AXIS_LEFT_Y, 1.0],
	["acercar", JOY_AXIS_RIGHT_Y, -1.0],
	["alejar", JOY_AXIS_RIGHT_Y, 1.0],
	["correr", JOY_AXIS_TRIGGER_LEFT, 1.0],
	["disparar", JOY_AXIS_TRIGGER_RIGHT, 1.0],
	["construir_girar", JOY_AXIS_TRIGGER_RIGHT, 1.0],
]

## Zona muerta del stick para andar: por debajo de esto no se mueve (evita que el muñeco
## ande solo si el stick no vuelve del todo al centro).
const ZONA_MUERTA := 0.22

const AYUDA := "Options: pausa  ·  Stick izq.: mover  ·  L2: correr  ·  L1: agacharse  ·  ○: rodar/saltar  ·  □: golpear  ·  ✕: usar  ·  △: inventario  ·  ← cruceta: construir (R1 pieza · R2 girar)  ·  → cruceta: fabricar  ·  R3: vista  ·  ↓ cruceta: móvil  ·  R1: pistola  ·  R2: disparar  ·  ↑ cruceta: linterna  ·  Panel táctil: mapa  ·  Stick der.: zoom  ·  L3: arreglar coche  ·  Create: esta ayuda"


## Añade los botones del mando a las acciones del juego (las teclas se quedan como estaban).
static func configurar() -> void:
	for accion in BOTONES:
		_asegurar(accion)
		for boton in BOTONES[accion]:
			var e := InputEventJoypadButton.new()
			e.button_index = boton
			e.device = -1  # cualquier mando
			InputMap.action_add_event(accion, e)
	for fila in EJES:
		_asegurar(fila[0])
		var e := InputEventJoypadMotion.new()
		e.axis = fila[1]
		e.axis_value = fila[2]
		e.device = -1
		InputMap.action_add_event(fila[0], e)
	for accion in ["mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo"]:
		InputMap.action_set_deadzone(accion, ZONA_MUERTA)
	for accion in ["acercar", "alejar"]:
		InputMap.action_set_deadzone(accion, 0.35)


static func _asegurar(accion: String) -> void:
	if not InputMap.has_action(accion):
		InputMap.add_action(accion)


## Vibración de todos los mandos conectados (débil y fuerte de 0 a 1, en segundos).
static func vibrar(debil: float, fuerte: float, segundos: float) -> void:
	for id in Input.get_connected_joypads():
		Input.start_joy_vibration(id, debil, fuerte, segundos)


## ¿Este evento viene del mando y es una pulsación de verdad (no un stick que tiembla)?
static func es_del_mando(evento: InputEvent) -> bool:
	if evento is InputEventJoypadButton:
		return evento.pressed
	if evento is InputEventJoypadMotion:
		return absf(evento.axis_value) > 0.5
	return false


## Cambia las teclas de un aviso por los botones del mando ("E: recoger" → "✕: recoger").
static func traducir(texto: String) -> String:
	return _cambiar(texto, [
		["E / Intro", "✕"], ["E", "✕"], ["Espacio", "○"], ["W / S", "Stick"], ["A / D", "Stick"],
		["V", "R3"], ["R", "L3"], ["K", "R2"], ["1", "R1"], ["Tab", "△"], ["B", "← cruceta"], ["G", "→ cruceta"],
		["J", "Panel táctil"], ["M", "↓ cruceta"], ["L", "↑ cruceta"], ["H", "Create"], ["Shift", "L2"], ["Esc", "Options"],
	])


## Lo mismo para el panel del modo construcción (ahí R gira o repara y Q cambia de pieza).
static func traducir_construccion(texto: String) -> String:
	return _cambiar(texto, [["E / Intro", "✕"], ["E", "✕"], ["R", "R2"], ["Q", "R1"], ["B", "← cruceta"]])


## Cambia "X: " por "Y: " solo cuando X es una tecla suelta (no el final de otra palabra).
static func _cambiar(texto: String, cambios: Array) -> String:
	for c in cambios:
		var re := RegEx.new()
		re.compile("(?<![\\p{L}/])" + _escapar(c[0]) + "(?=:)")
		texto = re.sub(texto, c[1], true)
	return texto


static func _escapar(t: String) -> String:
	var r := ""
	for ch in t:
		r += ("\\" + ch) if ch in "/().[]*+?" else ch
	return r

extends RefCounted
## MANDO DE PS5 (DualSense) y otros mandos (Xbox, Switch...).
## Godot reconoce el mando solo al enchufarlo por cable USB-C o conectarlo por Bluetooth.
## Aquí se dicen los botones DE FÁBRICA de cada cosa. Los pone scripts/controles.gd al arrancar el
## juego (con lo que el jugador haya cambiado en Options > Controls encima); los sticks, aquí mismo.
##
##   Stick izquierdo .... moverse (en el coche y la bici: acelerar, frenar y girar)
##                        en primera persona: adelante/atrás y de lado
##   Stick derecho ...... arriba/abajo: acercar o alejar la cámara
##                        en primera persona: mirar (izquierda, derecha, arriba y abajo)
##   ✕ (Cruz) ........... usar, recoger, abrir, hablar, subir al coche · colocar al construir
##   ○ (Círculo) ........ rodar / saltar valla · en el inventario: tirar
##   □ (Cuadrado) ....... golpear
##   △ (Triángulo) ...... inventario (abrir y cerrar)
##   R2 ................. disparar (la primera vez saca la pistola) · al construir: girar o reparar
##   R1 ................. cambiar de arma: nada → pistola → pala → nada · al construir: cambiar de pieza
##                        con el móvil abierto: siguiente mensaje
##   L2 (mantener) ...... correr
##   L1 (mantener) ...... agacharse
##   Cruceta ↑ / ↓ ...... linterna / móvil
##   Cruceta ← / → ...... modo construcción / fabricar
##   Cruceta ← mantenida  rueda de acciones: stick derecho apunta, L1 / R1 pestaña, soltar elige, ○ cancela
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
	"cambiar_arma": [JOY_BUTTON_RIGHT_SHOULDER],
	"movil_siguiente": [JOY_BUTTON_RIGHT_SHOULDER],
	"construir_pieza": [JOY_BUTTON_RIGHT_SHOULDER],
	"agacharse": [JOY_BUTTON_LEFT_SHOULDER],
	"linterna": [JOY_BUTTON_DPAD_UP],
	"movil": [JOY_BUTTON_DPAD_DOWN],
	"construir": [JOY_BUTTON_DPAD_LEFT],
	"rueda": [JOY_BUTTON_DPAD_LEFT],  # mantener (un toque corto es construir)
	"fabricar": [JOY_BUTTON_DPAD_RIGHT],
	"vista": [JOY_BUTTON_RIGHT_STICK],
	"reparar": [JOY_BUTTON_LEFT_STICK],
	"mapa": [JOY_BUTTON_TOUCHPAD],
	"ayuda": [JOY_BUTTON_BACK],
	"pausa": [JOY_BUTTON_START],
}

## [acción, eje, dirección]. Los gatillos (L2 correr, R2 disparar) están en controles.gd (GATILLOS).
const EJES := [
	["mover_izquierda", JOY_AXIS_LEFT_X, -1.0],
	["mover_derecha", JOY_AXIS_LEFT_X, 1.0],
	["mover_arriba", JOY_AXIS_LEFT_Y, -1.0],
	["mover_abajo", JOY_AXIS_LEFT_Y, 1.0],
	["acercar", JOY_AXIS_RIGHT_Y, -1.0],
	["alejar", JOY_AXIS_RIGHT_Y, 1.0],
	# Mirar en primera persona (lo lee scripts/raton_fp.gd)
	["mirar_izquierda", JOY_AXIS_RIGHT_X, -1.0],
	["mirar_derecha", JOY_AXIS_RIGHT_X, 1.0],
	["mirar_arriba", JOY_AXIS_RIGHT_Y, -1.0],
	["mirar_abajo", JOY_AXIS_RIGHT_Y, 1.0],
]

## Zona muerta del stick para andar: por debajo de esto no se mueve (evita que el muñeco
## ande solo si el stick no vuelve del todo al centro).
const ZONA_MUERTA := 0.22

const AYUDA := "Options: pause  ·  Left stick: move  ·  L2: run  ·  L1: crouch  ·  ○: roll/jump  ·  □: hit  ·  ✕: use  ·  △: inventory  ·  ← D-pad: build (R1 piece · R2 rotate), hold: wheel (R-stick aim · L1/R1 tab)  ·  → D-pad: craft  ·  R3: view  ·  ↓ D-pad: phone (R1 next · → OK · ← back)  ·  R1: weapon (pistol → shovel → none)  ·  R2: shoot  ·  ↑ D-pad: flashlight  ·  Touchpad: map  ·  Right stick: zoom (first person: look)  ·  L3: fix car  ·  Create: this help"


## Pone los sticks del mando en las acciones del juego (los botones y gatillos los pone controles.gd).
static func configurar() -> void:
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
	for accion in ["mirar_izquierda", "mirar_derecha", "mirar_arriba", "mirar_abajo"]:
		InputMap.action_set_deadzone(accion, 0.15)


static func _asegurar(accion: String) -> void:
	if not InputMap.has_action(accion):
		InputMap.add_action(accion)


## Vibración de todos los mandos conectados (débil y fuerte de 0 a 1, en segundos).
## No vibra si el jugador la ha apagado en Options > Controls (salvo "probar": el botón de prueba).
static func vibrar(debil: float, fuerte: float, segundos: float, probar := false) -> void:
	var ajustes: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Ajustes")
	if not probar and ajustes and not ajustes.vibracion:
		return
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
		["E / Enter", "✕"], ["E", "✕"], ["Space", "○"], ["W / S", "Stick"], ["A / D", "Stick"],
		["V", "R3"], ["R", "L3"], ["K", "R2"], ["1", "R1"], ["2", "R1"], ["N", "R1"], ["Tab", "△"], ["B", "← D-pad"], ["G", "→ D-pad"],
		["J", "Touchpad"], ["M", "↓ D-pad"], ["L", "↑ D-pad"], ["H", "Create"], ["Shift", "L2"], ["Esc", "Options"],
	])


## Lo mismo para el panel del modo construcción (ahí R gira o repara y Q cambia de pieza).
static func traducir_construccion(texto: String) -> String:
	return _cambiar(texto, [["E / Enter", "✕"], ["E", "✕"], ["R", "R2"], ["Q", "R1"], ["B", "← D-pad"]])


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

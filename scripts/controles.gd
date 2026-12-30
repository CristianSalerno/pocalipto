extends RefCounted
## CONTROLES: qué tecla y qué botón del mando hace cada cosa, y el CAMBIO DE TECLAS (remapeo).
## Antes las teclas se ponían al entrar en la partida (mundo_3d.gd) y los botones en mando.gd.
## Ahora todo sale de aquí y se pone al arrancar el juego (lo llama Ajustes), así se pueden cambiar
## también desde el menú principal.
##
## Cómo funciona:
##   - TECLAS: las teclas "de fábrica" de cada acción. La PRIMERA es la principal: es la que se
##     puede cambiar en Options > Controls. Las demás (flechas, I, C...) son de repuesto.
##   - Los botones de fábrica del mando están en mando.gd (BOTONES) y los gatillos aquí (GATILLOS).
##   - Lo que el jugador cambia se guarda en Ajustes.teclas_propias y Ajustes.botones_propios
##     (acción → tecla o botón) y se aplica ENCIMA de lo de fábrica. Así nunca se duplica nada:
##     cada vez se borran los eventos de la acción y se vuelven a poner.
##
## Cómo se guarda una tecla (un número):
##   positivo = tecla del teclado (código físico: la misma posición en cualquier idioma de teclado)
##   negativo = botón del ratón (-2 = derecho, -3 = rueda pulsada, -8 y -9 = botones de lado)
## Y un botón del mando:
##   0 o más = botón (JOY_BUTTON_...) · -1 = gatillo L2 · -2 = gatillo R2 · -100 = ninguno

const Mando = preload("res://scripts/mando.gd")

const NINGUNO := -100
const L2 := -1
const R2 := -2

## Teclas de fábrica (antes en mundo_3d.gd, _configurar_controles)
const TECLAS := {
	"mover_arriba": [KEY_W, KEY_UP],
	"mover_abajo": [KEY_S, KEY_DOWN],
	"mover_izquierda": [KEY_A, KEY_LEFT],
	"mover_derecha": [KEY_D, KEY_RIGHT],
	"interactuar": [KEY_E],
	"inventario": [KEY_TAB, KEY_I],
	"acelerar_tiempo": [KEY_T],
	"correr": [KEY_SHIFT],
	"agacharse": [KEY_CTRL, KEY_C],
	"rodar": [KEY_SPACE],
	"acercar": [KEY_Z],  # zoom de la cámara
	"alejar": [KEY_X],
	"inv_usar": [KEY_E, KEY_ENTER],  # dentro del inventario: comer o beber
	"inv_tirar": [KEY_Q],  # dentro del inventario: tirar al suelo
	"golpear": [KEY_F],
	"cargar": [KEY_Q],  # levantar a alguien al hombro y bajarlo (toque corto; mantener = rueda. Mando: mantener L3; scripts/modulos/cargar.gd)
	"reiniciar": [KEY_ENTER, KEY_R],  # en la pantalla de muerte
	"vista": [KEY_V],  # cambiar entre la vista de arriba y la primera persona
	"fabricar": [KEY_G],  # abre el inventario directamente en la lista FABRICAR
	"movil": [KEY_M],  # sacar o guardar el móvil
	"disparar": [KEY_K],
	"pistola": [KEY_1],  # sacar o guardar la pistola
	"linterna": [KEY_L],  # encender o apagar la linterna
	"pala": [KEY_2],  # sacar o guardar la pala
	"cambiar_arma": [KEY_8],  # (mando: R1) nada → pistola → pala → nada
	"ayuda": [KEY_H],  # enseñar u ocultar la lista de teclas
	"mapa": [KEY_J],  # abrir y cerrar el mapa
	"cuotas": [KEY_0],  # la cartilla de cuotas (campaña); con mando, desde la pausa
	"reparar": [KEY_R],  # arreglar el coche que tienes al lado
	"radio_coche": [KEY_B],  # conduciendo: enciende la radio, pasa de emisora y la apaga
	"heli_adelante": [KEY_KP_8],  # volando (como en GTA); las flechas hacen lo mismo
	"heli_atras": [KEY_KP_5],
	"heli_izquierda": [KEY_KP_4],
	"heli_derecha": [KEY_KP_6],
	"moneda": [KEY_3],  # tirar una moneda (distrae a los infectados)
	"fumar": [KEY_4],
	"vodka": [KEY_5],
	"cuclillas": [KEY_6],  # la sentadilla de barrio
	"llamar_mascota": [KEY_7],  # silbar
	"bolsillo": [KEY_9],  # usar lo que llevas en los bolsillos del cinturón
	"mascota_orden": [KEY_Y],  # sentado / vamos
	"hablar": [KEY_ALT],  # online: mantener apretada para hablar (scripts/red/red_voz.gd)
	"movil_siguiente": [KEY_N],  # siguiente mensaje del móvil
	"construir": [KEY_B],  # entrar y salir del modo construcción
	"rueda": [KEY_Q, -MOUSE_BUTTON_MIDDLE],  # mantener: la rueda de acciones (scripts/hud/rueda_acciones.gd)
	"construir_libre": [KEY_O],  # modo libre ("obra"): construir desde arriba con el ratón
	"construir_girar": [KEY_R],
	"construir_pieza": [KEY_Q],
	"construir_colocar": [KEY_ENTER],
}

## Gatillos de fábrica del mando (se pulsan "a medias", por eso no son botones)
const GATILLOS := {
	"correr": L2,
	"disparar": R2,
	"construir_girar": R2,
}

## Las filas de Options > Controls: [acción, nombre en pantalla, grupo].
## Dos acciones del MISMO grupo no pueden tener la misma tecla (se avisa y se intercambian).
## En grupos distintos sí (Q tira en el inventario y cambia de pieza al construir).
const FILAS := [
	["mover_arriba", "Move forward", "pie"],
	["mover_abajo", "Move back", "pie"],
	["mover_izquierda", "Move left", "pie"],
	["mover_derecha", "Move right", "pie"],
	["correr", "Run", "pie"],
	["agacharse", "Crouch", "pie"],
	["rodar", "Roll / jump fence", "pie"],
	["interactuar", "Use / pick up / talk", "pie"],
	["golpear", "Hit", "pie"],
	["cargar", "Carry someone / put down", "pie"],
	["disparar", "Shoot", "pie"],
	["pistola", "Pistol", "pie"],
	["pala", "Shovel", "pie"],
	["cambiar_arma", "Next weapon", "pie"],
	["rueda", "Action wheel (hold)", "pie"],
	["linterna", "Flashlight", "pie"],
	["inventario", "Inventory", "pie"],
	["fabricar", "Craft", "pie"],
	["movil", "Phone", "pie"],
	["mapa", "Map", "pie"],
	["cuotas", "Quotas", "pie"],
	["vista", "First person view", "pie"],
	["acercar", "Zoom in", "pie"],
	["alejar", "Zoom out", "pie"],
	["reparar", "Fix car / reload", "pie"],
	["construir", "Build mode", "pie"],
	["acelerar_tiempo", "Speed up time", "pie"],
	["ayuda", "Show keys", "pie"],
	["moneda", "Throw a coin", "pie"],
	["radio_coche", "Vehicle radio: next station", "coche"],
	["heli_adelante", "Helicopter: nose down", "coche"],
	["heli_atras", "Helicopter: nose up", "coche"],
	["heli_izquierda", "Helicopter: tilt left", "coche"],
	["heli_derecha", "Helicopter: tilt right", "coche"],
	["fumar", "Smoke", "pie"],
	["vodka", "Drink vodka", "pie"],
	["cuclillas", "Slav squat", "pie"],
	["llamar_mascota", "Whistle for your pet", "pie"],
	["bolsillo", "Belt pouch", "pie"],
	["mascota_orden", "Pet: sit / follow", "pie"],
	["hablar", "Push to talk (online voice)", "pie"],
	["inv_usar", "Inventory: use item", "inventario"],
	["inv_tirar", "Inventory: drop item", "inventario"],
	["construir_pieza", "Build: next piece", "construir"],
	["construir_girar", "Build: rotate / repair", "construir"],
	["construir_colocar", "Build: place", "construir"],
	["construir_libre", "Build: free mode (mouse)", "construir"],
	["movil_siguiente", "Phone: next option", "movil"],
]

## Estas dos pueden tener el MISMO botón del mando: un toque corto construye y mantenerlo abre la rueda.
const COMPARTEN := ["construir", "rueda"]
## Y estas dos, la misma TECLA: un toque corto carga o baja a alguien y mantenerla abre la rueda.
const COMPARTEN_TECLA := ["cargar", "rueda"]

## Acciones que en el mando van con un stick (no se cambian: se enseñan como "Stick")
const CON_STICK := {
	"mover_arriba": "L stick", "mover_abajo": "L stick", "mover_izquierda": "L stick", "mover_derecha": "L stick",
	"acercar": "R stick", "alejar": "R stick",
}


## Pone en el InputMap las teclas y botones de todas las acciones: lo de fábrica con lo cambiado encima.
## Se puede llamar las veces que haga falta (borra antes lo que había).
static func aplicar(teclas_propias: Dictionary, botones_propios: Dictionary) -> void:
	# Teclas y botones del ratón
	for accion in TECLAS:
		_asegurar(accion)
		for e in InputMap.action_get_events(accion):
			if e is InputEventKey or e is InputEventMouseButton:
				InputMap.action_erase_event(accion, e)
		for codigo in teclas_de(accion, teclas_propias):
			InputMap.action_add_event(accion, evento_tecla(codigo))
	# Botones y gatillos del mando
	var con_boton := {}
	for accion in Mando.BOTONES:
		con_boton[accion] = true
	for accion in GATILLOS:
		con_boton[accion] = true
	for accion in botones_propios:
		con_boton[accion] = true
	for accion in con_boton:
		_asegurar(accion)
		for e in InputMap.action_get_events(accion):
			if e is InputEventJoypadButton or (e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]):
				InputMap.action_erase_event(accion, e)
		var b := boton_de(accion, botones_propios)
		if b != NINGUNO:
			InputMap.action_add_event(accion, evento_boton(b))
		# Los botones de repuesto de fábrica (por ahora ninguno tiene más de uno) se quedan
		if not botones_propios.has(accion) and Mando.BOTONES.has(accion):
			for extra in Mando.BOTONES[accion].slice(1):
				InputMap.action_add_event(accion, evento_boton(extra))


## Todas las teclas que tendrá una acción: la principal (la elegida o la de fábrica) y las de repuesto,
## menos las de repuesto que el jugador haya puesto como principal de otra acción de su grupo.
static func teclas_de(accion: String, teclas_propias: Dictionary) -> Array:
	var fabrica: Array = TECLAS.get(accion, [])
	var resultado := []
	var principal: int = teclas_propias.get(accion, fabrica[0] if not fabrica.is_empty() else NINGUNO)
	if principal != NINGUNO:
		resultado.append(principal)
	var ocupadas := {}
	var grupo := grupo_de(accion)
	for otra in teclas_propias:
		if otra != accion and grupo_de(otra) == grupo:
			ocupadas[teclas_propias[otra]] = true
	for extra in fabrica.slice(1):
		if not ocupadas.has(extra) and not resultado.has(extra):
			resultado.append(extra)
	return resultado


## Tecla principal de una acción ahora mismo (NINGUNO si no tiene).
static func tecla_principal(accion: String, teclas_propias: Dictionary) -> int:
	var fabrica: Array = TECLAS.get(accion, [])
	return teclas_propias.get(accion, fabrica[0] if not fabrica.is_empty() else NINGUNO)


## Botón del mando de una acción ahora mismo (NINGUNO si no tiene).
static func boton_de(accion: String, botones_propios: Dictionary) -> int:
	if botones_propios.has(accion):
		return botones_propios[accion]
	if Mando.BOTONES.has(accion):
		return Mando.BOTONES[accion][0]
	return GATILLOS.get(accion, NINGUNO)


static func grupo_de(accion: String) -> String:
	for f in FILAS:
		if f[0] == accion:
			return f[2]
	return ""


static func nombre_de(accion: String) -> String:
	for f in FILAS:
		if f[0] == accion:
			return f[1]
	return accion


## Pone una tecla nueva a una acción. Si otra acción del mismo grupo ya la usaba, se intercambian.
## Cambia el diccionario y devuelve el aviso para enseñar ("" si no chocaba con nada).
static func poner_tecla(accion: String, codigo: int, teclas_propias: Dictionary) -> String:
	var antes := tecla_principal(accion, teclas_propias)
	var aviso := ""
	for f in FILAS:
		var otra: String = f[0]
		if otra == accion or f[2] != grupo_de(accion) or (otra in COMPARTEN_TECLA and accion in COMPARTEN_TECLA):
			continue
		if tecla_principal(otra, teclas_propias) == codigo:
			_poner_o_quitar(teclas_propias, otra, antes, TECLAS.get(otra, [NINGUNO]))
			aviso = "%s was used by \"%s\": swapped (now %s)." % [nombre_tecla(codigo), f[1], nombre_tecla(antes)]
		elif codigo in teclas_de(otra, teclas_propias):
			aviso = "%s was a spare key of \"%s\": now it is only for this." % [nombre_tecla(codigo), f[1]]
	_poner_o_quitar(teclas_propias, accion, codigo, TECLAS.get(accion, [NINGUNO]))
	return aviso


## Lo mismo para un botón del mando.
static func poner_boton(accion: String, boton: int, botones_propios: Dictionary) -> String:
	var antes := boton_de(accion, botones_propios)
	var aviso := ""
	for f in FILAS:
		var otra: String = f[0]
		if otra == accion or f[2] != grupo_de(accion) or CON_STICK.has(otra) or (otra in COMPARTEN and accion in COMPARTEN):
			continue
		if boton_de(otra, botones_propios) == boton:
			_poner_boton_o_quitar(botones_propios, otra, antes)
			aviso = "%s was used by \"%s\": swapped (now %s)." % [nombre_boton(boton), f[1], nombre_boton(antes)]
	_poner_boton_o_quitar(botones_propios, accion, boton)
	return aviso


## Guarda el cambio, o lo borra si vuelve a ser lo de fábrica (así el archivo solo tiene lo cambiado).
static func _poner_o_quitar(dic: Dictionary, accion: String, codigo: int, fabrica: Array) -> void:
	var de_fabrica: int = fabrica[0] if not fabrica.is_empty() else NINGUNO
	if codigo == de_fabrica:
		dic.erase(accion)
	else:
		dic[accion] = codigo


static func _poner_boton_o_quitar(dic: Dictionary, accion: String, boton: int) -> void:
	dic.erase(accion)
	if boton_de(accion, dic) != boton:
		dic[accion] = boton


static func evento_tecla(codigo: int) -> InputEvent:
	if codigo < 0:
		var r := InputEventMouseButton.new()
		r.button_index = -codigo
		return r
	var e := InputEventKey.new()
	e.physical_keycode = codigo
	return e


static func evento_boton(boton: int) -> InputEvent:
	if boton == L2 or boton == R2:
		var m := InputEventJoypadMotion.new()
		m.axis = JOY_AXIS_TRIGGER_LEFT if boton == L2 else JOY_AXIS_TRIGGER_RIGHT
		m.axis_value = 1.0
		m.device = -1
		return m
	var e := InputEventJoypadButton.new()
	e.button_index = boton
	e.device = -1  # cualquier mando
	return e


## Convierte lo que acaba de pulsar el jugador en un código de tecla (NINGUNO si no vale).
## El botón izquierdo del ratón no vale: es el de los menús. La rueda tampoco (es el zoom).
static func codigo_de_evento(evento: InputEvent) -> int:
	if evento is InputEventKey and evento.pressed and not evento.echo:
		var codigo: int = evento.physical_keycode
		if codigo == 0:
			codigo = evento.keycode
		return codigo if codigo != 0 else NINGUNO
	if evento is InputEventMouseButton and evento.pressed:
		if evento.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
			return -evento.button_index
	return NINGUNO


## Lo mismo para el mando (botón o gatillo apretado del todo).
static func boton_de_evento(evento: InputEvent) -> int:
	if evento is InputEventJoypadButton and evento.pressed:
		return evento.button_index
	if evento is InputEventJoypadMotion and evento.axis_value > 0.7:
		if evento.axis == JOY_AXIS_TRIGGER_LEFT:
			return L2
		if evento.axis == JOY_AXIS_TRIGGER_RIGHT:
			return R2
	return NINGUNO


## Nombre de una tecla para enseñarlo ("W", "Shift", "Mouse right"...), según el teclado de quien juega.
static func nombre_tecla(codigo: int) -> String:
	if codigo == NINGUNO:
		return "—"
	if codigo < 0:
		match -codigo:
			MOUSE_BUTTON_RIGHT: return "Mouse right"
			MOUSE_BUTTON_MIDDLE: return "Mouse middle"
			MOUSE_BUTTON_XBUTTON1: return "Mouse 4"
			MOUSE_BUTTON_XBUTTON2: return "Mouse 5"
		return "Mouse %d" % -codigo
	var en_teclado := DisplayServer.keyboard_get_keycode_from_physical(codigo) if DisplayServer.get_name() != "headless" else codigo
	var t := OS.get_keycode_string(en_teclado if en_teclado != 0 else codigo)
	match t:
		"Ctrl": return "Ctrl"
		"Up": return "↑"
		"Down": return "↓"
		"Left": return "←"
		"Right": return "→"
	return t if t != "" else "Key %d" % codigo


## Nombre de un botón del mando con los símbolos de PlayStation.
static func nombre_boton(boton: int) -> String:
	match boton:
		NINGUNO: return "—"
		L2: return "L2"
		R2: return "R2"
		JOY_BUTTON_A: return "✕ Cross"
		JOY_BUTTON_B: return "○ Circle"
		JOY_BUTTON_X: return "□ Square"
		JOY_BUTTON_Y: return "△ Triangle"
		JOY_BUTTON_LEFT_SHOULDER: return "L1"
		JOY_BUTTON_RIGHT_SHOULDER: return "R1"
		JOY_BUTTON_LEFT_STICK: return "L3"
		JOY_BUTTON_RIGHT_STICK: return "R3"
		JOY_BUTTON_BACK: return "Create"
		JOY_BUTTON_START: return "Options"
		JOY_BUTTON_GUIDE: return "PS"
		JOY_BUTTON_DPAD_UP: return "D-pad ↑"
		JOY_BUTTON_DPAD_DOWN: return "D-pad ↓"
		JOY_BUTTON_DPAD_LEFT: return "D-pad ←"
		JOY_BUTTON_DPAD_RIGHT: return "D-pad →"
		JOY_BUTTON_TOUCHPAD: return "Touchpad"
		JOY_BUTTON_MISC1: return "Mic"
	return "Button %d" % boton


static func _asegurar(accion: String) -> void:
	if not InputMap.has_action(accion):
		InputMap.add_action(accion)

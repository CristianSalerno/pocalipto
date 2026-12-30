extends Node
## Salud, hambre y sed del superviviente (de 0 a 100; 100 = perfecto).
## El hambre y la sed bajan con el tiempo del juego (no con el tiempo real).
## Si el hambre o la sed llegan a 0, la salud empieza a bajar.
## Si comes y bebes bien, la salud se recupera poco a poco.
## RADIACIÓN (de 0 a 100; 0 = nada): sube con la lluvia ácida, en las zonas contaminadas y cerca
## de los monstruos radiactivos. Baja muy despacio sola, o de golpe con pastillas antirradiación.
##   Más de 40: ya no te curas solo y pierdes salud poco a poco (más cuanto más alta).
##   Más de 75: además te cansas antes (la energía se recupera a la mitad).

signal cambiado  # algo ha cambiado (para redibujar las barras)
signal muerto  # la salud ha llegado a 0

const Habilidades = preload("res://datos/habilidades.gd")
const MAXIMO := 100.0

## Cuánto bajan por cada HORA de juego (un día tiene 24 horas)
const HAMBRE_POR_HORA := 100.0 / 36.0  # de lleno a vacío en día y medio
const SED_POR_HORA := 100.0 / 24.0  # de nada de sed a muerto de sed en un día
const DANO_HAMBRE_POR_HORA := 8.0  # salud que se pierde por hora con el hambre a 0
const DANO_SED_POR_HORA := 12.0  # salud que se pierde por hora con la sed a 0
const CURACION_POR_HORA := 2.0  # salud que se recupera si hambre y sed están por encima de la mitad

var salud := MAXIMO
var hambre := MAXIMO  # 100 = lleno, 0 = muerto de hambre
var sed := MAXIMO  # 100 = nada de sed, 0 = deshidratado
var energia := MAXIMO  # se gasta corriendo y se recupera sola (en tiempo real)
var esta_muerto := false
## Mientras dura el final de la planta nada te hace daño ni te da hambre: el final adelanta el reloj
## hasta el amanecer, y con mucha radiación esas horas de golpe te mataban (y borraban la partida ganada).
var intocable := false
var radiacion := 0.0  # 0 = nada, 100 = dosis mortal
var limpia_radiacion := 1.0  # después de ganar se va más rápido (lo pone scripts/modulos/planta.gd)
## MOJADO (de 0 a 1): sube al meterte en el agua o con la lluvia, y baja al secarte.
## Mojado, la energía se recupera más despacio; de noche y sin techo, pasas frío
## (lo lleva scripts/3d/jugador_agua.gd).
var mojado := 0.0
var altura_mojado := 0.0  # hasta dónde te llegó el agua (metros desde los pies)

const RADIACION_BAJA_POR_HORA := 1.5  # lo que se va sola
const RADIACION_DANO_POR_HORA := 12.0  # salud por hora con la radiación al 100 % (desde 40 % va subiendo)

## Energía que se recupera por SEGUNDO real cuando no corres.
## Si tienes mucha hambre o sed (menos de 25), se recupera a la mitad.
const ENERGIA_RECUPERACION := 16.0


## Hace pasar "minutos" de juego.
func avanzar(minutos: float) -> void:
	# Si pasa mucho tiempo de golpe, lo calculamos en trocitos de 10 minutos
	# para que el daño empiece justo cuando la barra llega a 0.
	while minutos > 10.0 and not esta_muerto:
		_avanzar_trozo(10.0)
		minutos -= 10.0
	_avanzar_trozo(minutos)


func _avanzar_trozo(minutos: float) -> void:
	if esta_muerto or intocable:
		return
	var horas := minutos / 60.0
	hambre = max(0.0, hambre - HAMBRE_POR_HORA * Personajes.rasgo("hambre") * horas)
	sed = max(0.0, sed - SED_POR_HORA * Personajes.rasgo("sed") * horas)

	if hambre <= 0.0:
		salud -= DANO_HAMBRE_POR_HORA * horas
	if sed <= 0.0:
		salud -= DANO_SED_POR_HORA * horas
	if hambre > MAXIMO / 2.0 and sed > MAXIMO / 2.0 and radiacion < 40.0:
		salud += CURACION_POR_HORA * Personajes.rasgo("curacion") * horas
	if radiacion > 40.0:
		salud -= RADIACION_DANO_POR_HORA * (radiacion - 40.0) / 60.0 * horas
	radiacion = maxf(0.0, radiacion - RADIACION_BAJA_POR_HORA * limpia_radiacion * horas)
	salud = clamp(salud, 0.0, MAXIMO)

	cambiado.emit()
	if salud <= 0.0:
		esta_muerto = true
		muerto.emit()


var recupera_mojado := -1.0  # lo pone scripts/modulos/empapado.gd según los kilos de agua (-1 = la cuenta de antes)


## Lo más que puede tener esa barra: la energía crece con el aguante (HA-01), las demás no.
func tope(barra: String) -> float:
	return Habilidades.energia_maxima() if barra == "energia" else MAXIMO


func gastar_energia(cantidad: float) -> void:
	energia = max(0.0, energia - cantidad)
	cambiado.emit()


func recuperar_energia(segundos: float) -> void:
	if energia >= tope("energia"):
		energia = tope("energia")
		return
	var ritmo := ENERGIA_RECUPERACION * Personajes.rasgo("recuperacion")
	if hambre < 25.0 or sed < 25.0 or radiacion > 75.0:
		ritmo /= 2.0
	ritmo *= recupera_mojado if recupera_mojado >= 0.0 else 1.0 - 0.35 * mojado  # la ropa empapada pesa y da frío
	energia = min(tope("energia"), energia + ritmo * segundos)
	cambiado.emit()


## Suma (o resta, con números negativos) a una barra: "salud", "hambre", "sed" o "radiacion".
func sumar(barra: String, cantidad: float) -> void:
	if intocable and (cantidad < 0.0 if barra != "radiacion" else cantidad > 0.0):
		return
	set(barra, clamp(get(barra) + cantidad, 0.0, tope(barra)))
	cambiado.emit()
	if barra == "salud" and salud <= 0.0 and not esta_muerto:
		esta_muerto = true
		muerto.emit()

extends Node3D
## LO QUE LLEVABA ENCIMA UN CUERPO. Va al lado del infectado (o del rival) caído y se revisa con E, en la misma
## ventana que el baúl de un vehículo: por eso habla como uno (maletero, huecos, partes_del_baul...).
## Quién lo pone, cuánto dura y qué lleva: scripts/modulos/botin.gd.

const HUECOS := 8
const Brillo = preload("res://scripts/3d/botin/brillo.gd")

var modulo: Node3D
var numero := 0  # (online) el mismo en todos los ordenadores
var red_id := 0  # (online) el número que tenía el infectado
var cuerpo: Node3D  # el que cayó (o el que se volvió a tumbar al cargar)
var datos := {"nombre": "Citizen"}
var maletero := {}  # letra → cantidad
var huecos := HUECOS
var ficha := {}  # para volver a tumbarlo: {"mirando", "semilla", "verde"}
var vida := 0.0  # segundos desde que cayó
var vacio_desde := -1.0  # cuándo se vio que no tenía nada
var revisado := false
var brillo: Node3D

# Lo que la ventana del baúl necesita saber (scripts/ventana_maletero.gd)
var titulo_ventana := "POCKETS"
var texto_lleno := "The dead don't hold things for you."
var sonido_abrir := "rodar_ropa"


func _ready() -> void:
	add_to_group("interactuables")
	add_to_group("cuerpos_botin")
	brillo = Brillo.poner(self, Vector3(0, 0.42, 0))
	poner_brillo()


func poner_brillo() -> void:
	if brillo:
		brillo.visible = not maletero.is_empty()


func texto_accion() -> String:
	if revisado and maletero.is_empty():
		return ""
	return "Search the " + String(datos.nombre).to_lower()


func distancia_a(p: Vector3) -> float:
	return maxf(Vector2(global_position.x - p.x, global_position.z - p.z).length() - 0.55, 0.0)


func usar(principal) -> void:
	principal.jugador.gesto_mano = 0.9
	if GestosClip.hay():
		principal.jugador.gesto_abajo = true  # el cuerpo está en el suelo
	if maletero.is_empty():
		SonidoVivo.emitir("suspenso/hojas", global_position, &"Pasos", -12.0, 0.9, 10.0)
		principal.mostrar_mensaje(["Empty pockets. Everything was given to the State.", "Nothing. Not even lint.", "Somebody searched here first."][absi(hash(numero)) % 3], 2.5)
		marcar_revisado()
		Red.extra.botin.revisado(self)
		return
	if not revisado and ficha.get("verde", false):
		principal.supervivencia.sumar("radiacion", 3.0)  # los verdes ensucian las manos
		principal.mostrar_mensaje("The geiger counter would rather you didn't.", 2.5, "peligro")
	marcar_revisado()
	principal.abrir_maletero(self)


func marcar_revisado() -> void:
	revisado = true
	_mirar_vacio()


func _mirar_vacio() -> void:
	poner_brillo()
	if maletero.is_empty():
		if vacio_desde < 0.0:
			vacio_desde = vida
		remove_from_group("interactuables")


# ---------------------------------------------------------------- como el baúl de un vehículo

func partes_del_baul() -> Array:
	return []


func mover_pieza(_parte, _cuanto: float, _segundos: float) -> void:
	pass


func preparar_maletero() -> void:
	pass


func huecos_maletero() -> int:
	return huecos


func maletero_usados() -> int:
	var t := 0
	for k in maletero:
		t += ceili(float(maletero[k]) / maxi(int(load("res://datos/objetos.gd").OBJETOS[k].get("pila", 1)), 1))
	return t


func maletero_cabe(_tipo: String) -> int:
	return 0


func maletero_cambia(tipo: String, cuanto: int) -> void:
	quitar(tipo, -cuanto)
	Red.extra.botin.sacado(self, tipo, -cuanto)


func quitar(tipo: String, n: int) -> void:
	maletero[tipo] = int(maletero.get(tipo, 0)) - n
	if maletero[tipo] <= 0:
		maletero.erase(tipo)
	_mirar_vacio()

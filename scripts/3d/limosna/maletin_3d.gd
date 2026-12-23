extends Node3D
## MALETÍN DEL RECAUDADOR en el suelo: dentro está todo lo que te quitó, más lo de otros.
## Con E se vacía. Lo que no te quepa se queda dentro.

const Afiches = preload("res://scripts/3d/propaganda/afiches.gd")

var contenido := {}  # clave del objeto -> cuántos (ojo: no llamarlo "cantidad": eso es de los objetos sueltos)

var numero := 0  # el mismo en todos los ordenadores (scripts/red/red_limosna.gd)


func _ready() -> void:
	add_to_group("interactuables")
	var m := Afiches.modelo(self, "maletin", Vector3(0, 0.06, 0))
	m.rotation = Vector3(PI / 2.0, 0, 0)  # tumbado


func texto_accion() -> String:
	return "open the inspector's briefcase"


func usar(principal) -> void:
	if Red.es_cliente():   # lo reparte el anfitrión
		Red.extra.limosna.abrir(numero)
		return
	var lista: Array[String] = []
	for tipo: String in contenido.keys():
		var metidos: int = principal.recoger(tipo, contenido[tipo])
		if metidos > 0:
			lista.append("%s x%d" % [principal.OBJETOS[tipo]["nombre"], metidos])
		contenido[tipo] -= metidos
		if contenido[tipo] <= 0:
			contenido.erase(tipo)
	if not lista.is_empty():
		principal.mostrar_mensaje("Tax refund approved: " + ", ".join(lista), 5.0)
	if contenido.is_empty():
		queue_free()

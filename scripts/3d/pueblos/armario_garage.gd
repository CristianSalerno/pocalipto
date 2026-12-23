extends StaticBody3D
## ARMARIO DE HERRAMIENTAS de un garage: aquí se deja y se saca lo que se quiera, y se queda guardado
## con la partida. Usa la misma ventana que el almacén de la base (scripts/ventana_almacen.gd):
## lo que tiene dentro vive en el módulo "pueblos", en depositos[clave].

const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const TITULO := "GARAGE LOCKER"
const NOTA := "Whatever you leave in this locker stays here. The committee has promised not to look."

var modulo: Node3D
var clave := ""


func configurar(p_modulo: Node3D, p_clave: String) -> void:
	modulo = p_modulo
	clave = p_clave
	collision_layer = 1
	collision_mask = 0
	var m := MeshInstance3D.new()
	m.mesh = Mat.pieza("armario")
	m.visibility_range_end = 70.0
	add_child(m)
	var f := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = Vector3(1.1, 1.9, 0.5)
	f.shape = c
	f.position.y = 0.95
	add_child(f)


func _ready() -> void:
	add_to_group("interactuables")


func texto_accion() -> String:
	var n := almacen_total()
	return "garage locker (%s)" % ("empty" if n == 0 else "%d items" % n)


func pistas_accion() -> Array:
	var n := almacen_total()
	return [{"accion": "interactuar", "texto": "Open locker", "detalle": "empty" if n == 0 else "%d items stored" % n}]


func usar(principal) -> void:
	SonidoVivo.emitir("casas/puerta_abre", global_position + Vector3.UP, &"Suspenso", -4.0, 1.5, 14.0)
	principal.abrir_almacen(self)


# --- lo mismo que sabe hacer mundo_3d.gd con el almacén de la base

func _dentro() -> Dictionary:
	return modulo.depositos.get(clave, {})


func almacen_cuantos(tipo: String) -> int:
	return int(_dentro().get(tipo, 0))


func almacen_total() -> int:
	var t := 0
	for n in _dentro().values():
		t += int(n)
	return t


func almacen_meter(tipo: String, cuantos: int) -> void:
	if cuantos > 0:
		modulo.deposito_cambia(clave, tipo, cuantos)


func almacen_sacar(tipo: String, cuantos: int) -> int:
	var n := mini(cuantos, almacen_cuantos(tipo))
	if n > 0:
		modulo.deposito_cambia(clave, tipo, -n)
	return n

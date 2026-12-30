extends RefCounted
## LA CAMIONETA AHUMADORA de Fort Mullet (AL-04): el horno va siempre prendido (humo por la chimenea) y, con
## el motor en marcha, lo crudo que lleve en la caja se va asando solo.

const Efectos := preload("res://scripts/3d/vehiculos/efectos_vehiculo.gd")
const Objetos := preload("res://datos/objetos.gd")
const TARDA := 25.0  # segundos de motor por cada pieza
const NOMBRE := "HumoHorno"


## Prende o apaga el humo según cómo esté (se llama al crearla, al cargarla y si explota).
static func humo(v: Node3D) -> void:
	var hay: Node3D = v.dibujo.get_node_or_null(NOMBRE)
	if v.explotado:
		if hay:
			hay.name = NOMBRE + "Viejo"
			Efectos.parar(hay)
	elif hay == null:
		Efectos.columna(v.dibujo, v.dibujo.marca("chimenea", Vector3(0, 2.52, 1.36)), "blanco").name = NOMBRE


static func paso(v: Node3D, delta: float) -> void:
	if v.explotado:
		if v.dibujo.has_node(NOMBRE):
			humo(v)
		return
	if not v.motor_andando() or not v.mio():
		return
	v._t_bobada += delta
	if v._t_bobada < TARDA:
		return
	v._t_bobada = 0.0
	for k in v.maletero.keys():
		var sale := asado_de(k)
		if sale != "":
			v.maletero_cambia(k, -1)
			v.maletero_cambia(sale, 1)
			return


## En qué se convierte al asarse ("" = no se asa).
static func asado_de(k: String) -> String:
	if k == "carne_cruda":
		return "carne_asada"
	var sale := String(Objetos.OBJETOS.get(k, {}).get("tienda", {}).get("cocina", ""))
	return sale if Objetos.OBJETOS.has(sale) else ""

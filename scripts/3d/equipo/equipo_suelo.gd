extends Node3D
## Una pieza de equipo (mochila, cinturón, chaleco o casco) tirada en el suelo: la misma malla que se lleva puesta.
## Con "parada" se ve de pie y sin inclinar (para el icono).

@export var lugar := "espalda"
@export var opcion := "veshmeshok"
@export var parada := false

const EquipoPuesto = preload("res://scripts/3d/equipo/equipo_puesto.gd")
const CUERPO := "neutro"


func _ready() -> void:
	var nombre := "%s_%s" % [lugar, opcion]
	var ruta := PersonajeDetalle.PIEZAS + (nombre if lugar == "sombrero" else nombre + "_" + CUERPO) + ".res"
	if not ResourceLoader.exists(ruta):
		return
	var malla: ArrayMesh
	var datos := {}
	if lugar == "sombrero":
		var pieza: PiezaPersonaje = load(ruta)
		var c: CuerpoPersonaje = load("res://assets/personajes/cuerpos/%s.res" % CUERPO)
		malla = PersonajeDetalle.malla_acomodada(pieza, c, PersonajeDetalle.CARA_NORMAL[CUERPO])
		datos = pieza.datos
	else:
		malla = load(ruta)
		datos = malla.get_meta(&"datos", {})
	var m := MeshInstance3D.new()
	m.mesh = malla
	for i in malla.get_surface_count():
		var parte := malla.surface_get_name(i)
		m.set_surface_override_material(i, EquipoPuesto.material(nombre, datos) if parte == "equipo"
			else PersonajeDetalle.material_tela(nombre, parte, lugar, {"cuerpo": CUERPO, lugar: opcion}, datos))
	var caja := malla.get_aabb()
	m.position = -caja.get_center()
	var eje := Node3D.new()
	eje.add_child(m)
	add_child(eje)
	if parada:
		return
	match lugar:
		"espalda":  # recostada sobre las correas, con la solapa hacia arriba
			var fino := 0.8
			eje.basis = Basis(Vector3.RIGHT, -PI / 2.0 + 0.12) * Basis.from_scale(Vector3(1.0, 1.0, fino))
			eje.position.y = caja.size.z * 0.5 * fino
		"pecho":  # boca arriba y aplastado
			eje.basis = Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.45))
			eje.position.y = caja.size.z * 0.5 * 0.45 + 0.005
		"cintura":
			eje.basis = Basis.from_scale(Vector3(0.95, 1.0, 0.75))
			eje.position.y = caja.size.y * 0.5
		_:
			eje.basis = Basis(Vector3.FORWARD, 0.1)
			eje.position.y = caja.size.y * 0.5

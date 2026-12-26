extends Node3D
## Una prenda tirada en el suelo (MS-06): la misma malla que se lleva puesta, acostada y aplastada.
## Con "parada" se ve entera y de pie (para sacarle la foto del icono).

@export var lugar := "torso"
@export var opcion := "telogreika"
@export var color := ""
@export var parada := false

const CUERPO := "neutro"


func _ready() -> void:
	var receta := {"cuerpo": CUERPO, lugar: opcion}
	if color != "":
		receta["color_" + lugar] = Color(color)
	if lugar == "manos":
		_guantes(receta)
		return
	var malla: ArrayMesh
	var datos := {}
	var partes := []
	if lugar in ["sombrero", "lentes"]:
		var ruta := PersonajeDetalle.PIEZAS + "%s_%s.res" % [lugar, opcion]
		if not ResourceLoader.exists(ruta):
			return
		var pieza: PiezaPersonaje = load(ruta)
		var c: CuerpoPersonaje = load("res://assets/personajes/cuerpos/%s.res" % CUERPO)
		malla = PersonajeDetalle.malla_acomodada(pieza, c, PersonajeDetalle.CARA_NORMAL[CUERPO])
		datos = pieza.datos
	else:
		var ruta := PersonajeDetalle.PIEZAS + "%s_%s_%s.res" % [lugar, opcion, CUERPO]
		if not ResourceLoader.exists(ruta):
			return
		malla = load(ruta)
		datos = malla.get_meta(&"datos", {})
	var m := MeshInstance3D.new()
	m.mesh = malla
	for i in malla.get_surface_count():
		partes.append(malla.surface_get_name(i))
		m.set_surface_override_material(i, PersonajeDetalle.material_tela("%s_%s" % [lugar, opcion], partes[i], lugar, receta, datos))
	add_child(m)
	var caja := malla.get_aabb()
	m.position = -caja.get_center()
	if parada:
		return
	# Acostada boca arriba y aplastada; las botas y los sombreros se quedan de pie, algo hundidos
	var eje := Node3D.new()
	remove_child(m)
	eje.add_child(m)
	add_child(eje)
	if lugar in ["torso", "piernas", "cuello"]:
		var fino := 0.32
		eje.basis = Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1.0, 0.92, fino))
		eje.position.y = caja.size.z * 0.5 * fino + 0.005
	else:
		var bajo := 0.72 if lugar == "sombrero" else 1.0
		eje.basis = Basis(Vector3.FORWARD, 0.0 if lugar == "sombrero" else 0.12) * Basis.from_scale(Vector3(1.0, bajo, 1.0))
		eje.position.y = caja.size.y * 0.5 * bajo


func _guantes(receta: Dictionary) -> void:
	for lado in ["Izq", "Der"]:
		var b: Node3D = preload("res://scripts/3d/brazo_guido.gd").crear(lado, 1, {})
		RopaInvierno.vestir_brazo(b, receta)
		add_child(b)
		b.poner_pose("abierta", true)
		b.malla.visible = false
		b.set_process(false)
		var e: Skeleton3D = b.esqueleto
		var muneca: Vector3 = b.to_local(e.global_transform * e.get_bone_global_pose(e.find_bone("Muneca")).origin)
		var dedo: Vector3 = b.to_local(e.global_transform * e.get_bone_global_pose(e.find_bone("Medio1")).origin)
		var pulgar: Vector3 = b.to_local(e.global_transform * e.get_bone_global_pose(e.find_bone("Pulgar1")).origin)
		# largo hacia -Z (o hacia arriba, de pie) y la palma contra el suelo
		var largo := (dedo - muneca).normalized()
		var ancho := (pulgar - muneca)
		ancho = (ancho - largo * ancho.dot(largo)).normalized()
		var s := 1.0 if lado == "Izq" else -1.0
		var de := Basis(ancho * s, largo, (ancho * s).cross(largo))
		var a := Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK)
		if not parada:
			a = Basis(Vector3.UP, 0.25 * s) * Basis(Vector3.RIGHT, -PI / 2.0)
		var giro := a * de.inverse()
		b.transform = Transform3D(giro, Vector3(-0.075 * s, 0.0 if parada else 0.03, 0.0) - giro * ((muneca + dedo) * 0.5))

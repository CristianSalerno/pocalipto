extends RefCounted
## GUIDO SACA EL CELULAR (P3-84), visto desde fuera (tercera persona, y los otros jugadores online).
## Al abrir el celular con la M, la mano derecha baja al bolsillo, saca el teléfono y lo sube delante
## de la cara; la cabeza mira hacia abajo, a la pantalla. Al guardarlo hace lo mismo al revés.
## Lo usan scripts/3d/jugador_3d.gd (tu muñeco) y scripts/3d/jugador_remoto.gd (el de los demás).
## (En primera persona se ve el de la mano, que muestra la misma pantalla que el grande.)
##
##   t = 0 guardado · 0..0.3 la mano va al bolsillo · 0.3..1 sube el teléfono hasta la cara.

const TIEMPO := 0.5  # segundos en sacarlo (y en guardarlo)
const BOLSILLO := 0.3  # a partir de aquí el teléfono está en la mano

## [x, y, z] de cada articulación en las dos posturas
const POSE_BOLSILLO := {
	"hombro_der": Vector3(-0.25, 0.0, 0.12), "codo_der": Vector3(0.35, 0, 0),
}
const POSE_MIRAR := {
	"hombro_der": Vector3(0.95, 0.0, -0.42), "codo_der": Vector3(1.12, 0, 0),
	"cabeza": Vector3(-0.4, 0, 0),
}

static var _materiales := {}  # compartidos por todos los muñecos (se crean una vez, al cargar)


static func _material(nombre: String) -> StandardMaterial3D:
	if _materiales.has(nombre):
		return _materiales[nombre]
	var m := StandardMaterial3D.new()
	match nombre:
		"carcasa":
			m.albedo_color = Color(0.17, 0.2, 0.24)
			m.roughness = 0.75
		"pantalla":
			# La luz verde de la pantalla (de noche se ve que alguien está mirando el teléfono)
			m.albedo_color = Color(0.64, 0.74, 0.5)
			m.emission_enabled = true
			m.emission = Color(0.55, 0.72, 0.4)
			m.emission_energy_multiplier = 1.6
			m.roughness = 0.3
		"teclas":
			m.albedo_color = Color(0.7, 0.73, 0.76)
			m.roughness = 0.6
	_materiales[nombre] = m
	return m


## El teléfono en la mano derecha (escondido hasta que se saca).
static func crear(mano: Node3D, capa: int) -> Node3D:
	var tel := Node3D.new()
	tel.name = "CelularEnMano"
	tel.visible = false
	mano.add_child(tel)
	# El enganche de la mano apunta hacia los dedos (eje Y): el teléfono va en la palma, de pie
	tel.position = Vector3(0.0, 0.07, 0.035)
	tel.rotation = Vector3(-0.35, 0, 0)
	for p in [[Vector3(0.06, 0.12, 0.022), Vector3.ZERO, "carcasa"],
			[Vector3(0.046, 0.05, 0.004), Vector3(0, 0.02, 0.012), "pantalla"],
			[Vector3(0.044, 0.036, 0.003), Vector3(0, -0.032, 0.0115), "teclas"]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[0]
		mi.mesh = b
		mi.position = p[1]
		mi.material_override = _material(p[2])
		mi.layers = capa
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tel.add_child(mi)
	return tel


## Avanza "t" hacia 1 (sacarlo) o 0 (guardarlo).
static func avanzar(t: float, sacado: bool, delta: float) -> float:
	return move_toward(t, 1.0 if sacado else 0.0, delta / TIEMPO)


## Pone la postura encima de la de andar (después de animar el resto). "rig": nombre -> articulación.
static func posar(rig: Dictionary, t: float, telefono: Node3D) -> void:
	if telefono:
		telefono.visible = t > BOLSILLO
	if t <= 0.0:
		return
	if t < BOLSILLO:
		var k := smoothstep(0.0, 1.0, t / BOLSILLO)
		for nombre in POSE_BOLSILLO:
			_mezclar(rig, nombre, POSE_BOLSILLO[nombre], k)
		return
	var k2 := smoothstep(0.0, 1.0, (t - BOLSILLO) / (1.0 - BOLSILLO))
	for nombre in POSE_MIRAR:
		var desde: Vector3 = POSE_BOLSILLO.get(nombre, Vector3.INF)
		var hacia: Vector3 = POSE_MIRAR[nombre]
		if desde != Vector3.INF:
			_mezclar(rig, nombre, desde.lerp(hacia, k2), 1.0)
		else:
			_mezclar(rig, nombre, hacia, k2)


static func _mezclar(rig: Dictionary, nombre: String, pose: Vector3, k: float) -> void:
	var n: Node3D = rig.get(nombre)
	if n == null:
		return
	var r := n.rotation
	n.rotation = Vector3(lerp_angle(r.x, pose.x, k), lerp_angle(r.y, pose.y, k), lerp_angle(r.z, pose.z, k))

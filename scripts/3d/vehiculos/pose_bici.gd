## Otro jugador montado en la bici (scripts/3d/bici_3d.gd): sentado en el sillín, con las manos en los puños y cada
## pie en su pedal. Es la postura de jugador_3d.postura_bici sin los detalles del esfuerzo.
extends RefCounted

const Sentado := preload("res://scripts/3d/vehiculos/pose_sentado.gd")
const SILLIN_ATRAS := 0.14
const ALTO_CADERA := 1.02
const ESPEJO := Vector3(-1, 1, 1)


static func montar(modelo: Node3D, rig: Dictionary, bici: Node3D, delta: float) -> void:
	modelo.position = Vector3.ZERO
	modelo.rotation = bici.rotation
	var k := 1.0 - exp(-14.0 * delta)
	var cadera: Node3D = rig["cadera"]
	cadera.position = cadera.position.lerp(Vector3(0, ALTO_CADERA, SILLIN_ATRAS), k)
	var rel := clampf(absf(bici.velocidad) / bici.VELOCIDAD_MAX, 0.0, 1.0)
	rig["tronco"].rotation = rig["tronco"].rotation.lerp(Vector3(-0.42 - rel * 0.14, bici.giro_manillar * 0.16,
			sin(bici.fase_pedal) * 0.04), k)
	rig["cabeza"].rotation = rig["cabeza"].rotation.lerp(Vector3(0.3 + rel * 0.08, bici.giro_manillar * 0.35,
			-bici.rotation.z * 0.55), k)
	var kb := 1.0 - exp(-25.0 * delta)
	var mano: Vector3 = rig["mano_der"].position if rig.get("mano_der") else Vector3(0, -0.245, -0.01)
	var pierna: float = rig.get("pantorrilla", rig["rodilla_izq"].position.length() * 0.85)
	var pie := Vector3(0, -pierna, -0.04)
	for lado in [["izq", -1.0, ESPEJO, 0], ["der", 1.0, Vector3.ONE, 1]]:
		var s: float = lado[1]
		Sentado.ik(rig["hombro_" + lado[0]], rig["codo_" + lado[0]], mano * lado[2],
				bici.manillar.global_transform * (bici.puno_manillar * lado[2]), Vector3(s, -0.35, 0.45), 1.0, kb)
		var biela: Node3D = bici.bielas.get_child(lado[3])
		Sentado.ik(rig["muslo_" + lado[0]], rig["rodilla_" + lado[0]], pie,
				biela.global_transform * (bici.pedal_biela * lado[2]) + Vector3.UP * 0.03, Vector3(0.3 * s, 0.25, -1.0), -1.0, kb)


## Al bajarse: de pie otra vez.
static func soltar(modelo: Node3D, rig: Dictionary, mirando: float) -> void:
	Sentado.soltar(modelo, rig)
	modelo.rotation = Vector3(0, mirando, 0)
	rig["cadera"].position.x = 0.0
	rig["cadera"].position.z = 0.0
	rig["cadera"].position.y = rig.get("altura_cadera", 0.95)

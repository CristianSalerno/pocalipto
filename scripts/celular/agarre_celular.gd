extends RefCounted
## CÓMO SE AGARRA EL CELULAR (P3-84, manos nuevas): el mismo agarre en primera y en tercera persona.
## Lo eligió Pablo con las barras (tools/pruebas_celular/ajustar_celular.sh primera): manda la primera
## persona. En las dos vistas el teléfono queda igual respecto de la palma y con los mismos dedos; en
## tercera solo cambian el brazo y la muñeca (dónde está la mano frente a la cara: celular_en_mano.gd).
##
## Marco del teléfono: X = ancho, Y = arriba (el largo), Z = sale de la pantalla. Es el mismo marco del
## punto de agarre "telefono" de la mano (scripts/3d/brazo_guido.gd).

## Primera persona: cómo se corre el celular de manos_fp.glb (Pose_Movil/CuerpoMovil), en cm y grados,
## y su tamaño (164 % solo para el encuadre de primera persona)
const FP_CORRER := Vector3(-3.5, -1.0, 0.0)
const FP_GIRO := Vector3(-25.0, -10.5, -6.0)
const FP_TAMANO := 1.64
## Dónde va el agarre de la mano visto desde el celular (cm y grados)
const MANO_CORRER := Vector3(-3.5, -3.0, -1.0)
const MANO_GIRO := Vector3(-10.5, 12.5, -2.5)
## Dedos: mezcla de la mano abierta (0) con la pose "telefono" (100). Pablo: estirados, con un poco de
## curva, asomando por el otro lado del celular; el pulgar cerrado sobre la pantalla
const NUDILLOS := 49.5
const PUNTAS := 45.0
const PULGAR := 78.0
## Nombre de la pose de la mano con estos dedos (se agrega a cada brazo con preparar())
const POSE := "telefono_dedos"


static func _grados(g: Vector3) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z)))


## El agarre de la mano visto desde el celular. Los números son de la mano izquierda (primera persona);
## para la derecha (tercera persona) se usa el mismo agarre en espejo (izquierda <-> derecha).
static func mano_en_celular(lado := "Izq") -> Transform3D:
	if lado == "Der":
		var g := Vector3(MANO_GIRO.x, -MANO_GIRO.y, -MANO_GIRO.z)
		return Transform3D(_grados(g), Vector3(-MANO_CORRER.x, MANO_CORRER.y, MANO_CORRER.z) * 0.01)
	return Transform3D(_grados(MANO_GIRO), MANO_CORRER * 0.01)


## El celular visto desde el agarre de la mano (lo que se cuelga de brazo.agarre("telefono")).
static func celular_en_mano(lado := "Izq") -> Transform3D:
	return mano_en_celular(lado).affine_inverse()


## Primera persona con la linterna del celular prendida: lo baja y lo apunta hacia delante para iluminar
## (la mano y los dedos, igual que leyendo)
const LUZ_CORRER := Vector3(-10.0, -10.0, 7.0)
const LUZ_GIRO := Vector3(-30.0, -14.0, -17.0)


## Primera persona: el celular corrido, girado y agrandado ("o" = cómo venía en manos_fp.glb).
## "luz" 0 = leyendo, 1 = alumbrando con la linterna (en medio, una mezcla suave).
static func celular_fp(o: Transform3D, luz := 0.0) -> Transform3D:
	var correr := FP_CORRER.lerp(LUZ_CORRER, luz)
	var giro := FP_GIRO.lerp(LUZ_GIRO, luz)
	var dentro := Transform3D(_grados(giro) * Basis.from_scale(Vector3.ONE * FP_TAMANO), Vector3.ZERO)
	return Transform3D(Basis(), correr * 0.01) * o * dentro


## Agrega al brazo la pose POSE (la del teléfono con los dedos de Pablo), si no la tiene.
static func preparar(brazo: Node) -> void:
	if brazo == null or brazo.tiene_pose(POSE):
		return
	brazo.agregar_pose(POSE, mezcla(brazo, NUDILLOS, PUNTAS, PULGAR), "telefono")


## Mezcla, hueso por hueso, la mano abierta con la pose "telefono" (0..100 cada parte).
static func mezcla(brazo: Node, nudillos: float, puntas: float, pulgar: float) -> Dictionary:
	var abierta: Dictionary = brazo._poses["abierta"]
	var cerrada: Dictionary = brazo._poses["telefono"]
	var res := {}
	for h in cerrada:
		var k := -1.0
		if h.begins_with("Pulgar"):
			k = pulgar
		elif h.ends_with("0") or h.ends_with("1"):
			k = nudillos
		elif h.ends_with("2") or h.ends_with("3"):
			k = puntas
		if k < 0.0 or not abierta.has(h):
			res[h] = cerrada[h]
		else:
			res[h] = (abierta[h] as Quaternion).slerp(cerrada[h], k * 0.01)
	return res

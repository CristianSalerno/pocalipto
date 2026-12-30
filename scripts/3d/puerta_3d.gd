extends StaticBody3D
## Puerta en 3D: gira sobre su bisagra al abrirse con E.
## Cerrada: bloquea el paso y la luz (hace sombra de verdad).
## Si un infectado te ha visto, puede echarla abajo a golpes (queda rota y abierta para siempre).

signal cambiada(puerta)

const ALTO := 2.4  # encima va un dintel de ladrillo hasta lo alto de la pared (3 m)
const GROSOR := 0.12
const VELOCIDAD_GIRO := 9.0
const VIDA := 80.0  # cada golpe de infectado quita 10

var casilla := Vector2i.ZERO
var horizontal := true  # true si las paredes están a izquierda y derecha
var abierta := false
var atrancada := false  # tiene una barricada: no se puede abrir
var salud := VIDA
var rota := false
var hoja: MeshInstance3D
var barra: Node3D
var bisagra: Node3D  # punto de giro
var forma: CollisionShape3D


func configurar(p_casilla: Vector2i, p_horizontal: bool) -> void:
	casilla = p_casilla
	horizontal = p_horizontal
	position = Vector3(casilla.x + 0.5, 0, casilla.y + 0.5)
	if not horizontal:
		rotation.y = PI / 2.0


func _ready() -> void:
	add_to_group("puertas")
	add_to_group("interactuables")
	forma = CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.0, ALTO, 0.3)
	forma.shape = caja
	forma.position.y = ALTO / 2.0
	add_child(forma)

	# La hoja gira sobre la bisagra, que está en el borde izquierdo del hueco
	bisagra = Node3D.new()
	bisagra.position = Vector3(-0.5, 0, 0)
	add_child(bisagra)
	_poner_hoja()
	barra = Node3D.new()
	barra.set_script(load("res://scripts/3d/barra_vida_3d.gd"))
	add_child(barra)


## La hoja con sus tablas y su pomo (las casas nuevas ponen la suya: puerta_casa.gd).
func _poner_hoja() -> void:
	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.47, 0.31, 0.17)
	madera.roughness = 0.8
	hoja = MeshInstance3D.new()
	hoja.mesh = load("res://scripts/3d/atrezo.gd").caja_redondeada(Vector3(0.96, ALTO, GROSOR))
	hoja.material_override = madera
	hoja.position = Vector3(0.5, ALTO / 2.0, 0)
	bisagra.add_child(hoja)
	# Tablas y pomo
	for i in 3:
		var tabla := MeshInstance3D.new()
		tabla.mesh = load("res://scripts/3d/atrezo.gd").caja_redondeada(Vector3(0.9, 0.06, GROSOR + 0.02))
		tabla.material_override = madera.duplicate()
		tabla.material_override.albedo_color = Color(0.36, 0.23, 0.12)
		tabla.position = Vector3(0.5, 0.3 + i * 0.5, 0)
		bisagra.add_child(tabla)
	var pomo := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.04
	esfera.height = 0.08
	pomo.mesh = esfera
	var dorado := StandardMaterial3D.new()
	dorado.albedo_color = Color(0.85, 0.72, 0.35)
	dorado.metallic = 0.7
	dorado.roughness = 0.35
	pomo.material_override = dorado
	pomo.position = Vector3(0.85, 0.95, GROSOR)
	bisagra.add_child(pomo)


func vida() -> float:
	return VIDA


## Un infectado la golpea.
func recibir_dano(cantidad: float) -> void:
	if rota:
		return
	salud -= cantidad
	load("res://scripts/3d/construccion_3d.gd").astillas(get_parent(), global_position + Vector3(0, 0.9, 0))
	var t := create_tween()
	t.tween_property(bisagra, "rotation:y", -0.12, 0.05)
	t.tween_property(bisagra, "rotation:y", 0.0, 0.1)
	barra.poner(salud / vida(), global_position + Vector3(0, ALTO + 0.4, 0))
	Red.puerta_golpeada(casilla, salud)  # (online)
	if salud <= 0.0:
		romper()


## La puerta cae al suelo y el hueco queda libre para siempre.
func romper(con_animacion := true) -> void:
	rota = true
	salud = 0.0
	barra.visible = false
	remove_from_group("interactuables")
	if not abierta:
		abierta = true
		forma.set_deferred("disabled", true)
		cambiada.emit(self)
	set_process(false)
	# La hoja cae tumbada en el suelo
	var caida := Vector3(-PI / 2.0, 0, 0)
	bisagra.position = Vector3(-0.5, GROSOR / 2.0, 0)
	if con_animacion:
		create_tween().tween_property(bisagra, "rotation", caida, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	else:
		bisagra.rotation = caida


func _process(delta: float) -> void:
	# La puerta gira poco a poco hasta su posición
	var objetivo := -PI / 2.0 if abierta else 0.0
	bisagra.rotation.y = lerp_angle(bisagra.rotation.y, objetivo, 1.0 - exp(-VELOCIDAD_GIRO * delta))


func alternar() -> void:
	if rota:
		return
	abierta = not abierta
	forma.set_deferred("disabled", abierta)
	cambiada.emit(self)
	Red.puerta_cambiada(casilla, 0.0, abierta, false)  # (online)


func texto_accion() -> String:
	if atrancada:
		return "barricaded door"
	return "close door" if abierta else "open door"


func usar(principal) -> void:
	if atrancada:
		principal.mostrar_mensaje("It's barricaded with planks. To remove them: B and then E", 2.5)
		return
	# No se puede cerrar si el jugador está en medio del hueco
	var j: Vector3 = principal.jugador.global_position
	var local := to_local(j)
	if abierta and absf(local.x) < 0.5 + principal.jugador.RADIO and absf(local.z) < 0.15 + principal.jugador.RADIO:
		principal.mostrar_mensaje("Step away from the door to close it")
		return
	alternar()
	if not has_method("_sonar"):  # (las de las casas nuevas ya suenan solas)
		SonidoVivo.emitir("casas/puerta_abre" if abierta else "casas/puerta_cierra", global_position + Vector3(0, 1.2, 0), &"Suspenso", 0.0, 1.0, 30.0)

extends StaticBody3D
## Mueble en 3D (armario o cajonera) pegado a una pared.
## Se registra con E y da objetos al azar según su botín (datos/muebles.gd).
## Al registrarlo se abren sus puertas o sale un cajón.

const ExtraInvierno = preload("res://datos/invierno.gd")  # ropa de abrigo, cigarrillos y vodka
var clase := ""
var datos := {}
var registrado := false
var partes_moviles: Array[Node3D] = []  # puertas del armario o cajón de arriba


## "giro" hace que la espalda del mueble quede contra la pared.
func configurar(p_clase: String, p_datos: Dictionary, p_posicion: Vector3, giro: float) -> void:
	clase = p_clase
	datos = p_datos
	position = p_posicion
	rotation.y = giro


func _ready() -> void:
	add_to_group("interactuables")
	add_to_group("muebles")
	var tam := Vector3(0.9, 1.6, 0.5) if clase == "armario" else Vector3(0.85, 0.8, 0.45)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	forma.position.y = tam.y / 2.0
	add_child(forma)
	_construir(tam)


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	return m


const ATREZO := preload("res://scripts/3d/atrezo.gd")


func _caja(tam: Vector3, pos: Vector3, color: Color, padre: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ATREZO.caja_redondeada(tam)  # cantos redondeados, menos "cubo"
	mi.material_override = _material(color)
	mi.position = pos
	padre.add_child(mi)
	return mi


func _construir(tam: Vector3) -> void:
	var madera: Color = datos.get("color", Color(0.45, 0.29, 0.16))
	var oscura := madera.darkened(0.35)
	var laton := Color(0.85, 0.72, 0.35)
	var frente := tam.z / 2.0  # el frente mira hacia +Z
	if clase == "armario":
		_caja(Vector3(tam.x, tam.y, tam.z - 0.04), Vector3(0, tam.y / 2.0, -0.02), madera, self)
		_caja(Vector3(tam.x + 0.04, 0.06, tam.z + 0.04), Vector3(0, tam.y, 0), oscura, self)  # remate
		# Interior oscuro (se ve al abrir)
		_caja(Vector3(tam.x - 0.08, tam.y - 0.12, 0.02), Vector3(0, tam.y / 2.0, frente - 0.05), Color(0.08, 0.06, 0.05), self)
		# Dos puertas con bisagra en los lados
		for lado in [-1, 1]:
			var bisagra := Node3D.new()
			bisagra.position = Vector3(lado * tam.x / 2.0, 0, frente)
			add_child(bisagra)
			_caja(Vector3(tam.x / 2.0 - 0.01, tam.y - 0.1, 0.04), Vector3(-lado * tam.x / 4.0, tam.y / 2.0, 0), madera.lightened(0.06), bisagra)
			_caja(Vector3(0.03, 0.14, 0.03), Vector3(-lado * (tam.x / 2.0 - 0.07), tam.y / 2.0, 0.03), laton, bisagra)
			bisagra.set_meta("lado", lado)
			partes_moviles.append(bisagra)
	else:
		_caja(tam, Vector3(0, tam.y / 2.0, 0), madera, self)
		var alto_cajon := (tam.y - 0.08) / 3.0
		for i in 3:
			var cajon := Node3D.new()
			cajon.position = Vector3(0, 0.04 + alto_cajon * (i + 0.5), frente)
			add_child(cajon)
			_caja(Vector3(tam.x - 0.08, alto_cajon - 0.04, 0.03), Vector3.ZERO, madera.lightened(0.08), cajon)
			_caja(Vector3(0.16, 0.03, 0.03), Vector3(0, 0, 0.03), laton, cajon)
			if i == 2:
				partes_moviles.append(cajon)  # el de arriba es el que se abre


## Identificador del mueble (su posición), para la partida guardada.
func clave() -> String:
	return "%d,%d" % [roundi(position.x * 10.0), roundi(position.z * 10.0)]


## Al cargar una partida: el mueble ya estaba registrado (se abre sin dar nada).
func marcar_registrado() -> void:
	if registrado:
		return
	registrado = true
	remove_from_group("interactuables")
	_abrir()


func texto_accion() -> String:
	return "search " + datos.get("nombre", "mueble").to_lower()


func usar(principal) -> void:
	Red.mueble_registrado(clave())  # (online) ya registrado para todos
	registrado = true
	remove_from_group("interactuables")
	_abrir()

	var encontrado := []
	var sobra := false
	var hay: Array = datos.get("botin", [])
	if not hay.is_empty():
		hay = hay + BotinArmas.LISTAS["casa"]   # armas de época, muy de vez en cuando (MS-07)
	for entrada in hay + ExtraInvierno.en_mueble(clase):
		if randf() < Decreto.suerte(entrada[0], entrada[1]):
			var cantidad := randi_range(entrada[2], entrada[3])
			var metidos: int = principal.recoger(entrada[0], cantidad)
			if metidos < cantidad:
				principal.soltar_en_suelo(entrada[0], cantidad - metidos)
				sobra = true
			encontrado.append("%s x%d" % [principal.OBJETOS[entrada[0]]["nombre"], cantidad])

	if encontrado.is_empty():
		principal.mostrar_mensaje("Nothing useful", 2.0)
	elif sobra:
		principal.mostrar_mensaje("You found: %s (not everything fits: you leave it on the ground)" % ", ".join(encontrado), 3.0)
	else:
		principal.mostrar_mensaje("You found: " + ", ".join(encontrado), 2.5)


## Abre las puertas del armario o saca el cajón, con una pequeña animación.
func _abrir() -> void:
	var animacion := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for parte in partes_moviles:
		if clase == "armario":
			var lado: int = parte.get_meta("lado")
			animacion.tween_property(parte, "rotation:y", lado * 1.9, 0.45)
		else:
			animacion.tween_property(parte, "position:z", parte.position.z + 0.28, 0.35)

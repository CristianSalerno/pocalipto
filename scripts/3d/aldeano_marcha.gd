extends "res://scripts/3d/aldeano_3d.gd"
## Gente de VILLA CONSIGNA (AL-07): como cualquier aldeano, pero cuando hay marcha va en la fila, canta y pega la
## vuelta en el portón. Si les ofreces casa contestan con su "excusa" (scripts/3d/conversacion.gd).
## El recorrido y los turnos los lleva scripts/3d/aldeas/marcha.gd.

var excusa := ""
var cantos: Array = []
var _t_trabado := 0.0
var _rodeo := 0.0  # segundos que le quedan de ir de costado para esquivar algo
var _lado := 1.0


func _leer_datos() -> void:
	super()
	for p in load("res://datos/supervivientes.gd").todos():
		if p["nombre"] == nombre:
			excusa = p.get("excusa", "")
			cantos = p.get("cantos", [])


func _physics_process(delta: float) -> void:
	if mundo == null or remoto or not puede_marchar() or _a_quien_pego(0.0):
		if estado == "marchar" and not remoto:
			estado = "rebuscar"
			pausa = 1.0
			ruta.clear()
		super(delta)
		return
	_recibir_mordiscos(delta)
	if muerto:
		return
	_enemigo = _a_quien_pego(delta)
	salud = minf(100.0, salud + RECUPERA_POR_SEGUNDO * delta * 0.5)
	etiqueta.visible = global_position.distance_to(mundo.jugador.global_position) < 7.0
	estado = "marchar"
	var m: Node3D = aldea.get_meta("marcha")
	var meta: Vector3 = m.lugar_de(nombre)
	var hacia := meta - global_position
	hacia.y = 0.0
	var falta := hacia.length()
	var rapidez := clampf(falta * 1.6, 0.0, m.VELOCIDAD * 1.9) if falta > 0.4 else 0.0
	if rapidez > 0.0:
		_t_trabado = _t_trabado + delta if Vector2(velocity.x, velocity.z).length() < 0.25 else 0.0
		if _t_trabado > 0.8:  # hay alguien o algo en medio: un rodeo corto
			_t_trabado = 0.0
			_rodeo = 0.9
			_lado = -_lado
		if _rodeo > 0.0:
			_rodeo -= delta
			hacia = hacia.normalized().rotated(Vector3.UP, _lado * 1.2)
			meta = global_position + hacia * 2.0
		ruta = PackedVector3Array([meta])
	else:
		ruta.clear()
		_mirar_hacia(m.mirar_de(nombre), delta, 4.0)
	_moverse(rapidez, delta)
	_animar(rapidez)


func puede_marchar() -> bool:
	return aldea != null and not muerto and not herido and cargado_por == null and not aliado and furia <= 0.0 and trabajo.is_empty() and estado != "hablando" \
		and not aldea.hostil and aldea.has_meta("marcha") and aldea.get_meta("marcha").en_marcha()


## Canta: solo en la burbuja, sin llenar de avisos la pantalla.
func cantar(frase: String, segundos: float) -> void:
	if burbuja:
		burbuja.text = frase
		burbuja.visible = true
		_tiempo_burbuja = segundos

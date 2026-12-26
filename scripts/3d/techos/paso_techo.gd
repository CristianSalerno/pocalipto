extends StaticBody3D
## TRAMPILLA, PUERTA O VENTANA DE ARRIBA. La hoja gira de verdad; las puertas y ventanas cerradas chocan
## (lo que se pisa de las trampillas lo decide plan_techo.gd). Trabada: por fuera hay que forzarla (tres golpes
## que se oyen lejos); por dentro se quita el cerrojo y listo, así nadie se queda encerrado.

const PuertaCasa = preload("res://scripts/3d/casas/puerta_casa.gd")
const TRABADA := 0
const CERRADA := 1
const ABIERTA := 2
const ROTA := 3
const GOLPES := 3
const RUIDO := 22.0  # m: hasta dónde se oye un golpe

var techo: Node3D  # techo_edificio.gd
var d: Dictionary
var indice := 0
var estado := CERRADA
var golpes := 0
var vida := 60.0
var hoja: MeshInstance3D
var escala: MeshInstance3D  # la plegable
var cuerda: MeshInstance3D
var forma: CollisionShape3D
var _espera := 0.0
var _ang := 0.0
var _va: Tween
# (lo que mira un infectado cuando algo le cierra el paso)
var rota: bool:
	get: return estado == ROTA
var abierta: bool:
	get: return estado == ABIERTA


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	hoja = MeshInstance3D.new()
	hoja.mesh = PuertaCasa._malla_hoja(d["hoja"], Color(0.34, 0.4, 0.38) if d.has("metal") else (Color(0.8, 0.8, 0.8) if d["tipo"] == "trampilla" else techo.edificio.obra.tinte_marco))
	hoja.visibility_range_end = 160.0
	add_child(hoja)
	transform = d["t"]
	if d["tipo"] != "trampilla":
		forma = CollisionShape3D.new()
		var b := BoxShape3D.new()
		var vent: bool = d["tipo"] == "ventana"
		b.size = Vector3(0.9, 1.9, 0.12) if not vent else Vector3(0.9, 2.2, 0.12)
		forma.shape = b
		forma.position = Vector3(0.43, 0.94 if not vent else 0.5, 0)
		add_child(forma)
	_poner(false)


func _process(delta: float) -> void:
	_espera = maxf(0.0, _espera - delta)


## Cambia (y lo cuenta: se guarda y lo ven los demás).
func cambiar(nuevo: int) -> void:
	techo.modulo.cambiar(techo.clave(indice), nuevo)


func poner_estado(nuevo: int, con_ruido: bool) -> void:
	if nuevo == estado:
		return
	var antes := estado
	estado = nuevo
	golpes = 0
	_poner(con_ruido)
	if con_ruido:
		var p := global_position + Vector3(0, 0.2, 0)
		if nuevo == ROTA or (antes == TRABADA and nuevo == ABIERTA and techo.modulo.forzando):
			SonidoVivo.emitir("techos/cede", p, &"Suspenso", 2.0, randf_range(0.9, 1.1), 45.0)
		else:
			SonidoVivo.emitir("techos/trampilla_abre" if nuevo == ABIERTA else "techos/trampilla_cierra", p, &"Suspenso", 0.0, randf_range(0.92, 1.08), 30.0)
		if escala != null and d["tipo"] == "trampilla" and d["zona"] == "atico":
			SonidoVivo.emitir("techos/plegable", p, &"Suspenso", 0.0, 1.0, 25.0)


func _poner(suave: bool) -> void:
	var si := estado >= ABIERTA
	if d["tipo"] == "trampilla":
		if si:
			techo.abiertas[indice] = true
		else:
			techo.abiertas.erase(indice)
	elif forma != null:
		forma.set_deferred("disabled", si and d["tipo"] == "puerta")
	var meta := 0.0
	if si:
		meta = -1.83 if d["tipo"] == "trampilla" else (-1.75 if d["zona"] == "caseton" or d["tipo"] == "ventana" else 1.75)
	hoja.visible = true
	if cuerda != null:
		cuerda.visible = not si
	if _va != null:
		_va.kill()
	if suave and is_inside_tree():
		_va = create_tween().set_parallel()
		_va.tween_method(_girar, _ang, meta, 0.55).set_trans(Tween.TRANS_BACK if si else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if si else Tween.EASE_IN)
	else:
		_girar(meta)
	if escala != null and d["zona"] == "atico":  # la plegable baja deslizándose por el hueco
		escala.visible = si
		if si and suave:
			var fin: Vector3 = escala.get_meta("sitio")
			escala.position = fin + Vector3(0, 2.4, 0)
			_va.tween_property(escala, "position", fin, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _girar(a: float) -> void:
	_ang = a
	hoja.rotation = Vector3(a, 0, 0) if d["tipo"] == "trampilla" else Vector3(0, a, 0)


## Un golpe para forzarla. Se oye.
func forzar() -> void:
	if _espera > 0.0 or estado != TRABADA:
		return
	_espera = 0.55
	golpes += 1
	var p := global_position
	Red.extra.hogar.emitir("techos/forzar", p, &"Suspenso", 1.0, randf_range(0.88, 1.1), 45.0)
	techo.modulo.atraer(p, RUIDO)
	var t := create_tween()
	t.tween_method(_girar, 0.09, 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if golpes >= GOLPES:
		techo.modulo.forzando = true
		cambiar(ABIERTA)
		techo.modulo.forzando = false


## Los infectados la echan abajo (solo puertas y ventanas).
func recibir_dano(cantidad: float) -> void:
	if estado >= ABIERTA:
		return
	vida -= cantidad
	Red.extra.hogar.emitir("techos/forzar", global_position, &"Suspenso", 1.0, randf_range(0.85, 1.1), 45.0)
	if vida <= 0.0:
		cambiar(ROTA)

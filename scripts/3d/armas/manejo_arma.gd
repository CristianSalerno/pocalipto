## CÓMO SE LLEVA EL ARMA EN PRIMERA PERSONA (interruptor "armas_vivas"): sacarla y guardarla, la patada con
## muelles, correr con ella recogida, apartarla de la pared, la mira y las recargas con las manos de verdad.
## Los movimientos están en datos/armas_animacion.gd; las piezas las mueve piezas_vivas.gd. Usa los brazos del
## arsenal y sus agarres de siempre. Aquí no se crea nada en mitad de la partida: todo se hace al cargar.
extends RefCounted

const CAPA_FP := 1 << 18
const MIRA := 0.2           # segundos en llevar el ojo a la mira
const PASO := 1.0 / 240.0   # los muelles van a pasos cortos: igual a 30 que a 144 fps
const CODO_D := Vector3(0.27, -0.5, 0.0)
const CODO_I := Vector3(-0.26, -0.5, -0.05)

var arsenal: Node3D
var mundo: Node3D
var modelos := {}           # clave -> PiezasVivas
var vista := ""             # el arma que se ve ahora
var mira := 0.0             # 0 a la cadera .. 1 con el ojo en la mira (para la cámara)
var forzar_mira := false    # (las fotos de prueba)
var _quiere := ""
var _sube := 0.0            # 0 guardada .. 1 en su sitio
var _t_mira := 0.0
var _corre := 0.0
var _pared := 0.0
var _levanta := 0.0         # segundos en que no se recoge aunque corras (acabas de querer tirar)
var _pendiente := false
var _tiros := 0
var _espera := 0.0
var _x := PackedFloat32Array([0, 0, 0, 0, 0])   # atrás, arriba, levanta, ladea, tumba
var _v := PackedFloat32Array([0, 0, 0, 0, 0])
var _agarres := {}          # clave -> {sitio: {"pieza", "local": {pose: Transform3D}}} para cada mano
var _contacto := {}         # "Izq"/"Der" -> {pose: Vector3 en la muñeca}
var _mano := {}             # "Izq"/"Der" -> Transform3D de la muñeca (espacio del arma), lo que se ve
var _mano_antes := {}
var _boca_de_antes: Node3D
var _boca_puesta: Node3D
var _rayo := PhysicsRayQueryParameters3D.new()


func preparar(p_arsenal: Node3D) -> void:
	arsenal = p_arsenal
	mundo = arsenal.mundo
	for clave in ArmasAnimacion.ARMAS:
		var p := PiezasVivas.new(clave, CAPA_FP, false)
		p.nodo.visible = false
		arsenal._fp.add_child(p.nodo)
		modelos[clave] = p
	_rayo.collision_mask = 1
	for b in [arsenal._der, arsenal._izq]:
		_poses_nuevas(b)
		_medir_contactos(b)
	for clave in modelos:
		_medir_agarres(clave)


func activo() -> bool:
	return Fisica.on("armas_vivas")


# ------------------------------------------------------------------ las manos

## Poses de dedos hechas mezclando las que ya había (abierta, puño, pistola): no se toca ninguna de las viejas.
func _poses_nuevas(b: Node3D) -> void:
	var abierta: Dictionary = b.datos_pose("abierta")
	var puno: Dictionary = b.datos_pose("puno")
	var hacer := func(cierra: Dictionary, base: Dictionary) -> Dictionary:
		var r := {}
		for h in abierta:
			var dedo := String(h).left(-1) if String(h) != "Muneca" else "Muneca"
			var v: float = cierra.get(dedo, 0.0)
			r[h] = (abierta[h] as Quaternion).slerp(puno[h], v)
		r["Muneca"] = base["Muneca"]
		return r
	b.agregar_pose("guarda", b.datos_pose("pala"), "pala")
	b.agregar_pose("cargador", hacer.call({"Pulgar": 0.35, "Indice": 0.5, "Medio": 0.52, "Anular": 0.55, "Menique": 0.58}, abierta), "pala")
	b.agregar_pose("gancho", hacer.call({"Pulgar": 0.45, "Indice": 0.62, "Medio": 0.72, "Anular": 0.85, "Menique": 0.9}, abierta), "pala")
	b.agregar_pose("pulgar", hacer.call({"Pulgar": 0.0, "Indice": 0.7, "Medio": 0.85, "Anular": 0.95, "Menique": 1.0}, abierta), "pala")
	# la pinza: el índice y el pulgar que quedan a la distancia de lo que se agarra
	var mejor := INF
	var elegida := {}
	for i in 9:
		for p in 9:
			var pose: Dictionary = hacer.call({"Pulgar": p / 8.0, "Indice": 0.25 + i * 0.075, "Medio": 0.35 + i * 0.075, "Anular": 0.75, "Menique": 0.8}, abierta)
			b.agregar_pose("pinza", pose, "pala")
			b.poner_pose("pinza", true)
			var junta: float = absf(_yema(b, "Indice3").distance_to(_yema(b, "Pulgar2")) - 0.02)
			if junta < mejor:
				mejor = junta
				elegida = pose
	b.agregar_pose("pinza", elegida, "pala")
	b.poner_pose("relajada", true)


## La punta de un dedo vista desde la muñeca.
func _yema(b: Node3D, hueso: String) -> Vector3:
	var t: Transform3D = b.hueso_en_muneca(hueso)
	return t * Vector3(0, 0.018, 0)


## Con qué punto de la mano se toca en cada pose (visto desde el hueso Muneca).
func _medir_contactos(b: Node3D) -> void:
	var c := {}
	c["cargador"] = (b.agarre_en_muneca("pala") as Transform3D).origin
	b.poner_pose("pinza", true)
	c["pinza"] = (_yema(b, "Indice3") + _yema(b, "Pulgar2")) * 0.5
	b.poner_pose("gancho", true)
	c["gancho"] = (b.hueso_en_muneca("Indice2") as Transform3D).origin + Vector3(0, 0, 0.012)
	b.poner_pose("pulgar", true)
	c["pulgar"] = _yema(b, "Pulgar2")
	b.poner_pose("relajada", true)
	_contacto[b.lado] = c


## Dónde va cada muñeca en cada sitio, pegada a su pieza. Se calcula una vez con el arma en reposo.
func _medir_agarres(clave: String) -> void:
	var p: PiezasVivas = modelos[clave]
	var fp: Node3D = arsenal._fp
	var antes := fp.transform
	fp.transform = _en_la_cadera(p.datos)
	var cam: Transform3D = mundo.brazos_fp.global_transform
	var der: Node3D = arsenal._der
	var izq: Node3D = arsenal._izq
	var res := {}
	res["empunadura"] = {"pieza": "", "Der": {"": (der.agarre_en_muneca("pistola") as Transform3D).affine_inverse()}}
	var objeto: Transform3D
	var pose := "apoyo"
	if Armas.dos_manos(clave):
		pose = "guarda"
		var punto: Variant = p.marca("agarre_izq")
		if punto == null:
			punto = p.marca("mano_izq")
		var base := Transform3D(Basis(Vector3.RIGHT, -PI / 2), punto if punto != null else Vector3(0, 0.04, -0.25))
		izq.poner_pose("guarda", true)
		var menos := INF
		for o in arsenal._giros(base):
			izq.colocar_agarre(fp.global_transform * (o as Transform3D), cam * CODO_I)
			if izq.doblez_pedido < menos:
				menos = izq.doblez_pedido
				objeto = o
	else:
		objeto = Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(-0.004, -0.012, -0.012))
	res["apoyo"] = {"pieza": "canos" if clave == "doscanos" else "", "Izq": {}}
	var m: Transform3D = objeto * (izq.agarre_en_muneca(pose) as Transform3D).affine_inverse()
	res["apoyo"]["Izq"][""] = (p.en_arma[res["apoyo"]["pieza"]] as Transform3D).affine_inverse() * m if res["apoyo"]["pieza"] != "" else m
	var anclas: Dictionary = ArmasAnimacion.ANCLAS[clave]
	for sitio in anclas:
		var a: Dictionary = anclas[sitio]
		var punto: Variant = p.marca(a["marca"]) if a["marca"] != "" else null
		if punto == null:
			punto = a["punto"]
		var y := (a["dedos"] as Vector3).normalized()
		var z := (a["palma"] as Vector3)
		z = (z - y * z.dot(y)).normalized()
		var bas := Basis(y.cross(z), y, z)
		var de := (p.en_arma[a["pieza"]] as Transform3D).affine_inverse()
		res[sitio] = {"pieza": a["pieza"]}
		for lado in ["Izq", "Der"]:
			var c: Dictionary = _contacto[lado]
			res[sitio][lado] = {
				"": de * Transform3D(bas, (punto as Vector3) - bas * (c[a["con"]] as Vector3)),
				"pulgar": de * Transform3D(bas, (punto as Vector3) - bas * (c["pulgar"] as Vector3))}
	_agarres[clave] = res
	fp.transform = antes


func _muneca(p: PiezasVivas, lado: String, clave_mano: Array) -> Transform3D:
	var a: Dictionary = _agarres[vista][clave_mano[1]]
	var de_pose: Dictionary = a[lado]
	var t: Transform3D = p.donde(a["pieza"]) * (de_pose.get(clave_mano[2], de_pose[""]) as Transform3D)
	if clave_mano.size() > 3:
		t.origin += clave_mano[3]
	return t


func _poner_mano(p: PiezasVivas, b: Node3D, pista: Array, codo: Vector3) -> void:
	var lado: String = b.lado
	var tramo := ArmasAnimacion.tramo(pista, p.k)
	var t := _muneca(p, lado, tramo[0])
	if tramo[2] > 0.0:
		t = t.interpolate_with(_muneca(p, lado, tramo[1]), tramo[2])
	if p.cambio and _mano.has(lado):
		_mano_antes[lado] = _mano[lado]
		b.congelar()
	var suelta := smoothstep(0.0, 1.0, p.mezcla)
	if suelta < 1.0 and _mano_antes.has(lado):
		t = (_mano_antes[lado] as Transform3D).interpolate_with(t, suelta)
	_mano[lado] = t
	b.mezclar(tramo[0][2], tramo[1][2], tramo[2], suelta)
	b.colocar_muneca(arsenal._fp.global_transform * t.orthonormalized(), codo)


# ------------------------------------------------------------------ cada fotograma

func _en_la_cadera(d: Dictionary) -> Transform3D:
	return Transform3D(Basis.from_euler((d["giro"] as Vector3) * (PI / 180.0)), d["pos"])


## Con el ojo en la línea de mira: el alza delante del ojo y el punto justo detrás, en el centro de la pantalla.
func _en_la_mira(p: PiezasVivas) -> Transform3D:
	var a: Variant = p.marca("mira_atras")
	var b: Variant = p.marca("mira_delante")
	if a == null or b == null:
		a = p.datos["mira"][0]
		b = p.datos["mira"][1]
	var r := Basis(Quaternion(((b as Vector3) - (a as Vector3)).normalized(), Vector3.FORWARD))
	return Transform3D(r, Vector3(0, 0, -float(p.datos["ojo"])) - r * (a as Vector3))


## Qué arma tendría que verse ahora mismo.
func _toca() -> String:
	if not activo() or not mundo.primera_persona:
		return ""
	var clave: String = arsenal.en_mano
	if clave == "" and mundo.lleva_pistola:
		clave = "pistola"
	if not ArmasAnimacion.tiene(clave) or not mundo.lleva_pistola or mundo.jugador.muerto:
		return ""
	if mundo._sacar_movil >= 0.5 and (Armas.dos_manos(clave) or not mundo.lleva_linterna or mundo._leer_movil > 0.5):
		return ""
	if mundo.movil.abierto:
		return ""
	return clave


## Lo llama el arsenal al final de colocar los brazos. true = del arma se encarga esto; false = lo de siempre.
func mover(golpe: float, una_mano: bool) -> bool:
	var delta: float = mundo.get_process_delta_time()
	var va := _toca()
	var arma: ArmaEnMano = mundo.disparos.arma
	if va == "" and (vista == "" or not activo() or arsenal.en_mano != "" and not ArmasAnimacion.tiene(arsenal.en_mano) or not mundo.primera_persona):
		var vieja := activo() and arsenal.en_mano == "" and mundo.lleva_pistola
		if vista != "" or _boca_puesta:
			soltar()
		if vieja:
			mundo.pose_pistola.visible = false   # (la de siempre no asoma mientras se guarda el teléfono)
		return vieja or ArmasAnimacion.tiene(arsenal.en_mano) and activo()
	if va != _quiere:
		_quiere = va
		if va != "":
			var d: Dictionary = ArmasAnimacion.ARMAS[va]
			var baja: float = float(ArmasAnimacion.ARMAS[vista]["guarda"]) * _sube if vista != "" and vista != va else 0.0
			arma.espera = maxf(arma.espera, baja + float(d["tarda"]) * 0.85)
	if va != vista:
		var tarda: float = ArmasAnimacion.ARMAS[vista]["guarda"] if vista != "" else 0.0
		_sube = _sube - delta / tarda if tarda > 0.0 else 0.0
		if _sube <= 0.0:
			_mostrar(va)
			if va == "":
				return true
	else:
		_sube = minf(1.0, _sube + delta / float(ArmasAnimacion.ARMAS[vista]["tarda"]))
	mundo.pose_pistola.visible = false
	var fp: Node3D = arsenal._fp
	var p: PiezasVivas = modelos[vista]
	fp.visible = golpe <= 0.01
	_disparos(p, arma)
	_muelles(delta, p.datos)
	_posturas(delta, p, arma)
	p.mover(delta, arma, una_mano)
	_colocar(p, una_mano)
	# las manos
	var sec := ArmasAnimacion.secuencia(vista, p.secuencia)
	var cam: Transform3D = mundo.brazos_fp.global_transform
	var pose_izq := "guarda" if Armas.dos_manos(vista) else "apoyo"
	_poner_mano(p, arsenal._der, sec.get("der", [[0.0, "empunadura", "pistola"]]), cam * CODO_D)
	arsenal._izq.visible = not una_mano
	if not una_mano:
		_poner_mano(p, arsenal._izq, sec.get("izq", [[0.0, "apoyo", pose_izq]]), cam * CODO_I)
	else:
		_mano.erase("Izq")
		_mano_antes.erase("Izq")
	return true


func _mostrar(clave: String) -> void:
	if vista != "":
		(modelos[vista] as PiezasVivas).nodo.visible = false
	vista = clave
	_sube = 0.0
	_mano.clear()
	_mano_antes.clear()
	for i in 5:
		_x[i] = 0.0
		_v[i] = 0.0
	if clave == "":
		soltar()
		return
	for c in arsenal._fp_modelos:
		arsenal._fp_modelos[c]["nodo"].visible = false
	arsenal._visto_fp = ""
	arsenal._fp.visible = true
	arsenal._der.visible = true
	var p: PiezasVivas = modelos[clave]
	p.nodo.visible = true
	_tiros = mundo.disparos.arma.tiros
	if mundo.boca_fp != _boca_puesta:
		_boca_de_antes = mundo.boca_fp
	_boca_puesta = p.boca
	if p.boca:
		mundo.boca_fp = p.boca


## Deja los brazos libres ya mismo (arma vieja, muñeco, interruptor apagado).
func soltar() -> void:
	if vista != "":
		(modelos[vista] as PiezasVivas).nodo.visible = false
	vista = ""
	_quiere = ""
	_sube = 0.0
	_t_mira = 0.0
	mira = 0.0
	_pendiente = false
	arsenal._fp.visible = false
	mundo.jugador.apuntando_mira = false
	mundo.disparos.arma.apuntando = 0.0
	if _boca_puesta and mundo.boca_fp == _boca_puesta:
		mundo.boca_fp = _boca_de_antes
	_boca_puesta = null


func boca() -> Node3D:
	return (modelos[vista] as PiezasVivas).boca if vista != "" else null


## ¿Hay que esperar para tirar? Corriendo, primero se levanta el arma y el tiro sale en cuanto apunta.
func aguanta_tiro() -> bool:
	if vista == "" or not mundo.primera_persona:
		return false
	_levanta = 0.5
	if _corre > 0.3:
		_pendiente = true
		return true
	return false


## El campo de visión de la cámara, un poco más cerrado con la mira.
func fov(normal: float) -> float:
	if mira <= 0.0 or vista == "":
		return normal
	var z := lerpf(1.0, float(ArmasAnimacion.ARMAS[vista]["zoom"]), mira)
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(normal) * 0.5) / z))


func _disparos(p: PiezasVivas, arma: ArmaEnMano) -> void:
	if arma.tiros != _tiros:
		_tiros = arma.tiros
		var a: Array = p.datos["patada"]
		var z: float = p.datos["amortigua"]
		var w := sqrt(float(p.datos["fuerza"]))
		var golpe := w / exp(-z / sqrt(1.0 - z * z) * acos(z)) * lerpf(1.0, 0.42, mira)
		_v[0] += float(a[0]) * golpe
		_v[1] += float(a[1]) * golpe
		_v[2] += float(a[2]) * golpe
		_v[3] += float(a[3]) * golpe * randf_range(-1.0, 0.6)
		_v[4] += float(a[4]) * golpe * randf_range(-1.0, 0.7)
	elif arma.espera > _espera + 0.1 and arma.recargando <= 0.0 and (arma.balas <= 0 or arma.get("trabada") == true) and _sube >= 1.0:
		arma.desde_seco = 0.0     # clic: el gatillo se mueve y la punta cae una pizca
		_v[2] -= 14.0
	_espera = arma.espera


func _muelles(delta: float, d: Dictionary) -> void:
	var f: float = d["fuerza"]
	var c: float = 2.0 * float(d["amortigua"]) * sqrt(f)
	var queda := minf(delta, 0.1)
	while queda > 0.0:
		var h := minf(queda, PASO)
		queda -= h
		for i in 5:
			_v[i] += (-f * _x[i] - c * _v[i]) * h
			_x[i] += _v[i] * h


func _posturas(delta: float, p: PiezasVivas, arma: ArmaEnMano) -> void:
	var j: Node3D = mundo.jugador
	_levanta = maxf(0.0, _levanta - delta)
	var ocupada := arma.recargando > 0.0
	var corre: bool = j.modo == "correr" and j.tiempo_disparo <= 0.0 and _levanta <= 0.0 and not ocupada
	_corre = lerpf(_corre, 1.0 if corre else 0.0, 1.0 - exp(-(9.0 if corre else 17.0) * delta))
	if _pendiente and (_corre < 0.25 or ocupada):
		_pendiente = false
		if not ocupada:
			mundo.disparos.gatillo()
	# la pared de delante: el arma se recoge en vez de atravesarla
	var cam: Transform3D = mundo.camara.global_transform
	var largo: float = p.datos["largo"]
	_rayo.from = cam.origin
	_rayo.to = cam.origin - cam.basis.z * largo
	_rayo.exclude = [j.get_rid()]
	var toca: Dictionary = mundo.get_world_3d().direct_space_state.intersect_ray(_rayo)
	var cerca := 0.0
	if not toca.is_empty():
		cerca = clampf((largo - cam.origin.distance_to(toca["position"])) / (largo * 0.55), 0.0, 1.0)
	_pared = lerpf(_pared, cerca, 1.0 - exp(-12.0 * delta))
	# la mira: botón derecho apretado
	var pide: bool = forzar_mira or (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	pide = pide and not ocupada and _sube >= 0.9 and _pared < 0.6 and j.puede_moverse and _quiere == vista and j.tiempo_golpe <= 0.0
	if pide and not j.apuntando_mira:
		SonidoVivo.arma_evento(vista, "apuntar", j.global_position + Vector3.UP)
	j.apuntando_mira = pide
	_t_mira = move_toward(_t_mira, 1.0 if pide else 0.0, delta / MIRA)
	mira = _t_mira * _t_mira * _t_mira * (_t_mira * (_t_mira * 6.0 - 15.0) + 10.0)
	arma.apuntando = mira


func _colocar(p: PiezasVivas, una_mano: bool) -> void:
	var d := p.datos
	var cadera := _en_la_cadera(d)
	if una_mano:
		cadera.origin += Vector3(0.05, -0.01, 0.0)
	var base := cadera.interpolate_with(_en_la_mira(p), mira) if mira > 0.0 else cadera
	var firme := lerpf(1.0, 0.4, mira)
	var pos := Vector3(0, _x[1], _x[0])
	var giro := Vector3(_x[2], _x[3], _x[4])
	pos += (d["corre"][0] as Vector3) * _corre * (1.0 - mira)
	giro += (d["corre"][1] as Vector3) * _corre * (1.0 - mira)
	pos += Vector3(-0.03, -0.04, 0.11) * _pared
	giro += Vector3(26, 14, 8) * _pared
	var pista: Array = ArmasAnimacion.secuencia(vista, p.secuencia).get("arma", [])
	var v := ArmasAnimacion.valor(pista, p.k)
	if p.cambio:
		_seq_antes = _seq
	var suelta := smoothstep(0.0, 1.0, p.mezcla)
	_seq = [(_seq_antes[0] as Vector3).lerp(v[0], suelta), (_seq_antes[1] as Vector3).lerp(v[1], suelta)]
	pos += (_seq[0] as Vector3) * firme
	giro += (_seq[1] as Vector3) * firme
	# sacarla: sube, se pasa una pizca y se asienta
	var f := 1.0 - _sube
	var fuera := f * f * (2.2 * f - 1.2) if _quiere == vista else f * f
	pos += (d["sacar"][0] as Vector3) * fuera
	giro += (d["sacar"][1] as Vector3) * fuera
	arsenal._fp.transform = Transform3D(Basis.from_euler(giro * (PI / 180.0)) * base.basis, base.origin + pos)


var _seq := [Vector3.ZERO, Vector3.ZERO]
var _seq_antes := [Vector3.ZERO, Vector3.ZERO]

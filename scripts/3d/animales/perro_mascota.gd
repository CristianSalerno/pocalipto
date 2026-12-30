extends "res://scripts/3d/animales/animal_3d.gd"
## EL PERRO: primero vagabundo; si le das de comer y le pones nombre, es tuyo hasta la muerte.
## Te sigue por donde has pasado, sube al auto, corre junto a la bici, avisa de los infectados, los
## muerde y los distrae. Tiene su hambre: hambriento obedece menos y llora, pero nunca te deja.
## Lo lleva scripts/modulos/mascota.gd (hambre guardada, nombre, silbido, tumbas).

const COMIDAS := ["alimento_perros", "carne_cruda", "hueso", "carne_asada", "l", "leche", "huevo"]
const HAMBRE_POR_HORA := 3.2  # hora del juego
const CERCA := 2.3

var nombre := ""
var mia := false
var hambre := 70.0
var con_collar := false
var pelaje := 0
var _semilla := 1
var en_coche := false
var modulo: Node3D  # scripts/modulos/mascota.gd
var asustado_de_todo := 0.0

var _coche: Node3D = null
var _asiento := 0
var _vidrio: Node3D = null
var _t_vigila := 0.0
var _t_ladra := 0.0
var _t_llora := 8.0
var _t_jadea := 0.0
var _t_lejos := 0.0
var _t_quieto := 0.0
var _cansado := 0.0
var _contento := 0.0
var _acostado := false
var _saltando := false
var _lado := 1.0
var _sangra := 0.0


func preparar_perro(p_modulo: Node3D, d: Dictionary) -> void:
	modulo = p_modulo
	pelaje = d.get("pelaje", 0)
	_semilla = d.get("semilla", 1)
	preparar(p_modulo.mundo, d.get("raza", "perro_mestizo"), pelaje, false, d.get("semilla", 1))
	remove_from_group("animales")  # ni tus balas ni tus puños
	add_to_group("mascotas")
	add_to_group("interactuables")
	collision_layer = 0
	nombre = d.get("nombre", "")
	mia = d.get("mia", false)
	hambre = d.get("hambre", 28.0)
	vida = minf(float(d.get("vida", vida_max)), vida_max)
	estado = "siguiendo" if mia else "vaga"
	if d.get("collar", false):
		poner_collar()


func datos_guardados() -> Dictionary:
	return {"raza": especie, "pelaje": pelaje, "nombre": nombre, "mia": mia, "semilla": _semilla, "hambre": hambre, "vida": vida, "collar": con_collar,
		"sentado": estado == "sentado", "x": global_position.x, "z": global_position.z}


func poner_collar() -> void:
	if con_collar:
		return
	con_collar = true
	var sujeta := BoneAttachment3D.new()
	sujeta.bone_name = "cuello"
	modelo.esqueleto.add_child(sujeta)
	var c: Node3D = load("res://assets/animales/objetos/collar.glb").instantiate()
	sujeta.add_child(c)
	var talla := float(datos.alto) / 0.62
	c.scale = Vector3.ONE * talla * 1.12
	c.position = Vector3(0, 0.055 * talla, 0)


# ---------------------------------------------------------------- suelo (casas y búnker)

func _suelo(p: Vector3) -> float:
	var y := MundoVivo.altura(p)
	var j: Node3D = mundo.jugador
	if mia and not en_coche and mundo.coche_actual == null:
		var yj := j.global_position.y
		if yj < -1.5 and yj < MundoVivo.altura(j.global_position) - 1.5:
			return yj  # en el búnker
		if yj - MundoVivo.altura(j.global_position) > 0.08 and Vector2(p.x - j.global_position.x, p.z - j.global_position.z).length() < 4.0:
			return maxf(y, yj)
	return y


func _physics_process(delta: float) -> void:
	if _saltando:
		return
	if en_coche:
		_t_estado += delta
		_ir_en_coche(delta)
		return
	if asustado_de_todo > 0.0:
		asustado_de_todo -= delta
	_contento = maxf(0.0, _contento - delta)
	if estado != "muerto":
		_cuerpo_y_cara(delta)
	super(delta)


## Lo que se le nota: cola, orejas, lengua.
func _cuerpo_y_cara(delta: float) -> void:
	var g := modelo.gestos
	var rapido := velocity.length()
	_cansado = clampf(_cansado + (delta * 0.09 if rapido > 4.0 else -delta * 0.06), 0.0, 1.0)
	var mal := clampf((32.0 - hambre) / 32.0, 0.0, 1.0)
	var herido := clampf(1.0 - vida / vida_max * 1.6, 0.0, 1.0)
	var tenso := estado == "pelea" or asustado_de_todo > 0.0
	var j := global_position.distance_to(mundo.jugador.global_position)
	var cola := 0.12 + (0.35 if mia and j < 4.0 else 0.0)
	if _contento > 0.0:
		cola = 1.0
	g.cola = move_toward(g.cola, 0.0 if tenso else cola * (1.0 - mal * 0.7), delta * 2.0)
	g.cola_alta = move_toward(g.cola_alta, 0.8 if tenso else (0.5 if _contento > 0.0 else (-0.7 if not mia else lerpf(0.15, -1.0, maxf(mal, herido)))), delta * 2.0)
	g.orejas = move_toward(g.orejas, 1.0 if tenso else (-0.6 if not mia or _contento > 0.0 else -mal), delta * 3.0)
	g.triste = move_toward(g.triste, maxf(maxf(mal, herido), 0.75 if not mia else 0.25), delta)
	g.jadeo = move_toward(g.jadeo, 0.0 if tenso else maxf(1.0 if _contento > 0.0 else 0.0, smoothstep(0.35, 0.8, _cansado)), delta * 1.6)
	g.renguea = herido * 0.8
	_t_jadea -= delta
	if g.jadeo > 0.6 and _t_jadea <= 0.0 and j < 9.0:
		_t_jadea = 1.4
		SonidoVivo.emitir("animales/perro_jadeo", modelo.hocico(), &"Bichos", -10.0, _tono(), 9.0)


# ---------------------------------------------------------------- la cabeza

func _pensar() -> void:
	if estado == "muerto" or modulo == null:
		return
	if not mia:
		_t_vigila -= PIENSA
		if _t_vigila <= 0.0:
			_t_vigila = 0.5
			var e := _peligro_cerca(12.0)
			if e != null and estado != "huye":
				_susto = e.global_position
				_ladrar_a(e)
				_huir_de(e.global_position)
		_pensar_vagabundo()
		return
	var reloj: Node = mundo.reloj
	hambre = maxf(0.0, hambre - HAMBRE_POR_HORA * PIENSA * float(reloj.minutos_por_segundo) / 60.0)
	if hambre > 35.0 and vida < vida_max:
		vida = minf(vida_max, vida + PIENSA * 0.35)
		modelo.herir(clampf(1.0 - vida / vida_max, 0.0, 0.3))
	_t_llora -= PIENSA
	if _t_llora <= 0.0:
		_t_llora = _azar.randf_range(18.0, 40.0)
		if hambre < 30.0 or vida < vida_max * 0.35:
			SonidoVivo.emitir("animales/perro_lloro", modelo.hocico(), &"Bichos", -3.0, _tono(), 18.0)
	if estado in ["comiendo", "caricia"]:
		_atender()
		return
	_t_vigila -= PIENSA
	if _t_vigila <= 0.0:
		_t_vigila = 0.4
		_vigilar()
	if estado == "pelea":
		_pelear()
		return
	if mundo.coche_actual != null or mundo.bici_actual != null:
		_con_vehiculo()
		return
	if estado == "al_coche":
		_cambiar("siguiendo")
	if estado == "sentado":
		_quedarse()
		return
	_seguir()


# --- Vagabundo

func _pensar_vagabundo() -> void:
	var j: Node3D = mundo.jugador
	var d := global_position.distance_to(j.global_position)
	match estado:
		"huye":
			_veces -= 1
			if _veces <= 0:
				_parar()
				casa = global_position
				_cambiar("vaga")
		"comiendo", "caricia":
			_atender()
		"mira":
			modelo.gestos.mira = j.global_position + Vector3(0, 1.4, 0)
			modelo.gestos.ladeo = 1.0 if fmod(_t_estado, 6.0) > 3.6 else 0.0
			_encarar(j.global_position)
			if j.modo == "correr" and d < 3.0:
				_huir_de(j.global_position)
			elif d > 9.0:
				modelo.gestos.ladeo = 0.0
				_acostado = false
				_cambiar("vaga")
			elif d > 4.6:
				_acostado = false
				_t_gesto = 0.0
				_ir(j.global_position + (global_position - j.global_position).normalized() * 3.4, datos.anda)
			else:
				_parar()
				_sentarse()
			if _azar.randf() < 0.012:
				SonidoVivo.emitir("animales/perro_lloro", modelo.hocico(), &"Bichos", -5.0, _tono(), 16.0)
		_:
			modelo.gestos.mira = null
			if d < 8.0 and mundo.coche_actual == null and j.modo != "correr" and not mundo.supervivencia.esta_muerto and _ve(j):
				_parar()
				_cambiar("mira")
				return
			_vagar()


func _vagar() -> void:
	if _destino != Vector3.INF:
		if _plano(global_position).distance_to(_plano(_destino)) < 0.6 or _t_estado > 12.0:
			_parar()
			_t_estado = 0.0
			_veces = _azar.randi_range(6, 22)
			if _azar.randf() < 0.65:
				modelo.poner("comer", 0.3)  # hurga en el suelo
				_t_gesto = _veces * PIENSA
				SonidoVivo.emitir("animales/perro_olfateo", modelo.hocico(), &"Bichos", -8.0, _tono(), 12.0)
		return
	_veces -= 1
	if _veces <= 0:
		_t_estado = 0.0
		_ir(casa + Vector3(_azar.randf_range(-11, 11), 0, _azar.randf_range(-11, 11)), datos.anda)


func _huir_de(p: Vector3) -> void:
	_susto = p
	_levantarse()
	_cambiar("huye")
	_veces = 14
	modelo.gestos.ladeo = 0.0
	_elegir_huida()


# --- Tuyo

func _obedece() -> bool:
	return hambre > 28.0 or _azar.randf() < 0.5


func _seguir() -> void:
	var j: Node3D = mundo.jugador
	var d := _plano(global_position).distance_to(_plano(j.global_position))
	var piso := absf(global_position.y - j.global_position.y)
	if j.global_position.y < -1.5 and piso > 1.5 or j.global_position.y > -1.0 and global_position.y < -1.5:
		a_tu_lado()  # bajaste al búnker (o subiste)
		return
	var viene := estado == "viene"
	if d > 58.0:
		reaparecer(16.0, 28.0)
		return
	if d < CERCA + (1.2 if _destino == Vector3.INF else 0.0):
		if viene:
			_contento = 3.0
			_cambiar("siguiendo")
		_parar()
		_quieto_a_tu_lado()
		_t_lejos = 0.0
		return
	_levantarse()
	modelo.gestos.mira = null
	_t_quieto = 0.0
	# Por donde se ve; si no, por donde pasaste tú (así cruza las mismas puertas)
	var meta := j.global_position
	if not _ve(j):
		meta = _miga_visible()
	var v := clampf((d - 1.4) * 1.5, float(datos.anda), float(datos.corre))
	if j.modo == "correr" or viene:
		v = maxf(v, minf(j.vel_correr() * 1.12, float(datos.corre))) if d > 3.0 else v
	if j.modo in ["agachado"] and d < 8.0:
		v = float(datos.anda)
	if hambre < 15.0 or vida < vida_max * 0.25:
		v = minf(v, float(datos.trota))
	_ir(meta, v)
	var antes := _t_lejos
	_t_lejos = antes + PIENSA if d > 9.0 and velocity.length() < 1.0 else maxf(0.0, antes - PIENSA)
	if _t_lejos > 3.5:
		_t_lejos = 0.0
		if d > 14.0 or not _ve(j):
			reaparecer(9.0, 20.0)


func _miga_visible() -> Vector3:
	var r: Array = modulo.rastro
	if r.is_empty():
		return mundo.jugador.global_position
	var esp := get_world_3d().direct_space_state
	var yo := global_position + Vector3(0, 0.45, 0)
	var i := r.size() - 1
	while i >= 0:
		var p: Vector3 = r[i]
		if absf(p.y - global_position.y) < 2.0 and p.distance_to(global_position) < 24.0:
			var rayo := PhysicsRayQueryParameters3D.create(yo, p + Vector3(0, 0.45, 0), 1 | 16, [get_rid(), mundo.jugador.get_rid()])
			if esp.intersect_ray(rayo).is_empty():
				return p
		i -= 1 if i > r.size() - 8 else 3
	return mundo.jugador.global_position


func _al_atascarse() -> void:
	super()
	if mia and estado in ["siguiendo", "viene"]:
		_t_lejos += 0.8


## Parado junto a ti: te mira, se sienta, al rato se echa.
func _quieto_a_tu_lado() -> void:
	var j: Node3D = mundo.jugador
	_t_quieto += PIENSA
	if j.modo in ["andar", "correr"]:
		_t_quieto = minf(_t_quieto, 1.0)
		_levantarse()
		_dir = Vector3(-sin(j.mirando), 0, -cos(j.mirando))
		return
	modelo.gestos.mira = j.global_position + Vector3(0, 1.45, 0) if fmod(_t_quieto, 11.0) < 5.0 else null
	if _t_quieto > 34.0 and _t_gesto <= 0.0:
		if modelo.actual != "echado" and modelo.actual != "dormir":
			modelo.gesto("echarse", 0.3)
			_t_gesto = modelo.dura("echarse")
			_acostado = true
			modelo.actual = "echado_va"
		if modelo.actual == "echado_va" and _t_gesto <= 0.1:
			modelo.poner("dormir" if mundo.reloj.luz_del_dia() < 0.2 else "echado", 0.3)
	elif _t_quieto > 3.0 and not _acostado:
		_sentarse()


func _quedarse() -> void:
	_parar()
	var j: Node3D = mundo.jugador
	modelo.gestos.mira = j.global_position + Vector3(0, 1.4, 0) if global_position.distance_to(j.global_position) < 14.0 else null
	if _t_quieto > 0.0 and _acostado:
		return
	_sentarse()


func _sentarse() -> void:
	if modelo.actual in ["sentado"] or _t_gesto > 0.0 and modelo.actual != "comer":
		return
	if modelo.actual == "sentarse":
		modelo.poner("sentado", 0.15)
		_acostado = true
		_t_gesto = 0.3
		return
	if _rapidez < 0.1 and velocity.length() < 0.3:
		_t_gesto = modelo.gesto("sentarse", 0.2)


func _levantarse() -> void:
	if _acostado or modelo.actual in ["sentado", "sentarse", "echado", "echado_va", "dormir"]:
		_acostado = false
		_t_gesto = 0.0
		modelo.poner("quieto", 0.25)


func _animar_quieto_o_andar(rapidez: float) -> void:
	if modelo.actual in ["sentado", "sentarse", "echado", "echado_va", "dormir"] and rapidez < 0.5 and _destino == Vector3.INF:
		return
	_acostado = false
	super(rapidez)


# --- Órdenes (las llama el módulo)

func orden_sentarse() -> bool:
	if not _obedece():
		_desobedecer()
		return false
	if estado == "sentado":
		_levantarse()
		_cambiar("viene")
		_contento = 1.5
	else:
		_parar()
		_cambiar("sentado")
		_t_quieto = 0.0
		_ladrido(-6.0)
	return true


func venir() -> bool:
	if not _obedece():
		_desobedecer()
		return false
	_levantarse()
	presa = null
	_cambiar("viene")
	return true


func _desobedecer() -> void:
	modelo.gestos.ladeo = 1.0
	get_tree().create_timer(1.6).timeout.connect(func() -> void:
		if is_instance_valid(self):
			modelo.gestos.ladeo = 0.0)
	SonidoVivo.emitir("animales/perro_lloro", modelo.hocico(), &"Bichos", 0.0, _tono(), 20.0)
	mundo.mostrar_mensaje("%s is too hungry to follow orders" % nombre, 2.0, "voz")


## Aparece fuera de tu vista y llega corriendo.
func reaparecer(cerca: float, lejos: float) -> bool:
	var j: Node3D = mundo.jugador
	if j.global_position.y < -1.5:
		a_tu_lado()
		return true
	var cam := get_viewport().get_camera_3d()
	var tras: float = j.mirando + PI
	for i in 30:
		var p: Vector3
		if i < 8 and modulo.rastro.size() > 20 and cerca < 16.0:
			p = modulo.rastro[_azar.randi_range(0, modulo.rastro.size() / 2)]
		else:
			var a: float = tras + _azar.randf_range(-0.6, 0.6) * (1.0 + i * 0.15)
			var r := _azar.randf_range(cerca, lejos)
			p = j.global_position + Vector3(-sin(a) * r, 0, -cos(a) * r)
		p.y = MundoVivo.altura(p)
		if p.distance_to(j.global_position) < cerca * 0.7:
			continue
		if cam and cam.is_position_in_frustum(p + Vector3(0, 0.4, 0)) and not j.primera_persona and i < 22 or cam and j.primera_persona and cam.is_position_in_frustum(p):
			continue
		if not mundo._hay_sitio(p) or mundo.mundo_grande and mundo.mundo_grande.hondura_lago(p.x, p.z) > 0.2:
			continue
		global_position = p
		var h := j.global_position - p
		rotation.y = atan2(-h.x, -h.z)
		velocity = h.normalized() * float(datos.corre) * 0.8
		_dir = h.normalized()
		_levantarse()
		_t_lejos = 0.0
		if estado != "sentado":
			_cambiar("viene")
		return true
	return false


func a_tu_lado() -> void:
	var j: Node3D = mundo.jugador
	var tras := Vector3(sin(j.mirando), 0, cos(j.mirando))
	global_position = j.global_position + tras * 0.9
	global_position.y = j.global_position.y
	velocity = Vector3.ZERO
	_parar()
	_t_lejos = 0.0


# --- Avisar y pelear

func _vivo(e) -> bool:  # sin tipo: puede llegar uno ya borrado y con tipo daba error
	if not is_instance_valid(e) or e.is_queued_for_deletion() or not e.is_inside_tree():
		return false
	if e.has_method("esta_vivo"):
		return e.esta_vivo()
	return float(e.get("salud") if e.get("salud") != null else 1.0) > 0.0


func _peligro_cerca(hasta: float) -> Node3D:
	var mejor: Node3D = null
	var md := hasta
	for e in get_tree().get_nodes_in_group("enemigos"):
		if absf(e.global_position.y - global_position.y) > 2.5 or e.get("cargado_por") != null:
			continue  # (al que alguien lleva al hombro lo deja en paz)
		var d := global_position.distance_to(e.global_position)
		if d < md and _vivo(e):
			md = d
			mejor = e
	for a in get_tree().get_nodes_in_group("animales"):
		if not a.infectado and not a.estado in ["cazar", "rondar", "embestir"]:
			continue
		var d := global_position.distance_to(a.global_position)
		if d < md:
			md = d
			mejor = a
	return mejor


func _vigilar() -> void:
	_t_ladra -= 0.4
	if not _vivo(presa):
		presa = null
	var e := _peligro_cerca(18.0)
	if e == null:
		if estado == "pelea":
			presa = null
			_cambiar("viene")
			_contento = 2.0
		asustado_de_todo = 0.0
		return
	var d := global_position.distance_to(e.global_position)
	var a_mi_dueno: float = e.global_position.distance_to(mundo.jugador.global_position)
	var ataca: bool = e.get("estado") in ["perseguir", "atacar", "cazar", "embestir", "trepado"]
	asustado_de_todo = 1.0
	modelo.gestos.mira = e.global_position + Vector3(0, 1.0, 0)
	var sigiloso: bool = mundo.jugador.modo == "agachado" and not ataca
	if _t_ladra <= 0.0:
		if sigiloso or d > 13.0 and not ataca:
			_t_ladra = 2.6  # si vas agachado, te avisa sin ladrar
			SonidoVivo.emitir("animales/perro_grunido", modelo.hocico(), &"Bichos", -4.0, _tono(), 16.0)
		else:
			_ladrar_a(e)
	var puede: bool = vida > vida_max * 0.25 and hambre > 8.0
	if estado == "pelea" and not puede:
		presa = null
		_hablar(2, 0.0, 30.0)
		_cambiar("viene")
		mundo.mostrar_mensaje("%s is badly hurt and backs off" % nombre if hambre > 8.0 else "%s is too weak with hunger to fight" % nombre, 2.5, "peligro")
	elif puede and estado != "pelea" and not sigiloso and (ataca and d < 14.0 or d < 6.0) and a_mi_dueno < 15.0 and mundo.coche_actual == null:
		if estado == "sentado" and not ataca:
			return  # le pediste que se quede
		presa = e
		_levantarse()
		_cambiar("pelea")


func _ladrar_a(e: Node3D) -> void:
	_t_ladra = _azar.randf_range(1.0, 2.2)
	if _destino == Vector3.INF:
		_encarar(e.global_position)
		if not _acostado:
			_gesto("ladrar", 1.3)
	_ladrido(4.0)
	if mia:
		mundo.energia_mundo.ruido(global_position, 16.0)
	modulo.aviso(self, e)


func _ladrido(db: float) -> void:
	SonidoVivo.emitir("animales/perro_ladrido", modelo.hocico(), &"Bichos", db, _tono(), 55.0)


func _pelear() -> void:
	if not _vivo(presa) or presa.global_position.distance_to(mundo.jugador.global_position) > 22.0:
		presa = null
		_cambiar("viene")
		return
	var d := _plano(global_position).distance_to(_plano(presa.global_position))
	if _veces > 0:  # ha mordido: se aparta de un salto y vuelve
		_veces -= 1
		var r := (global_position - presa.global_position).normalized()
		_ir(presa.global_position + r.rotated(Vector3.UP, 0.8 * _lado) * 2.6, datos.corre * 0.7)
		return
	if d > 1.05:
		_ir(presa.global_position, datos.corre)
	else:
		_parar()
		_encarar(presa.global_position)
		if _t_ataque <= 0.0:
			_t_ataque = 1.15
			_t_mordida = _gesto("atacar", 1.15) * 0.42
			SonidoVivo.emitir("animales/perro_grunido", modelo.hocico(), &"Bichos", 0.0, _tono(), 25.0)


func _clavar() -> void:
	if not _vivo(presa) or _plano(global_position).distance_to(_plano(presa.global_position)) > 1.7:
		return
	SonidoVivo.emitir("animales/mordida", modelo.hocico(), &"Bichos", 1.0, _tono(), 25.0)
	presa.recibir_golpe(float(datos.dano) * (0.6 if hambre < 25.0 else 1.0), global_position)
	if mundo.efectos:
		mundo.efectos.polvo(modelo.hocico(), 0.25, Color(0.22, 0.015, 0.015))
	if is_instance_valid(presa) and "presa" in presa and _azar.randf() < 0.65:
		presa.presa = self  # y ahora el muerto lo quiere a él
	_lado = -_lado
	_veces = 3


func recibir_golpe(dano: float, desde: Vector3) -> void:
	if estado == "muerto" or en_coche:
		return
	vida -= dano * (0.75 if mia else 0.5)
	modelo.rojo()
	modelo.herir(clampf(1.0 - vida / vida_max, 0.0, 0.3))
	_sangre(desde)
	SonidoVivo.emitir("animales/perro_quejido", modelo.hocico(), &"Bichos", 5.0, _tono(), 45.0)
	if vida <= 0.0:
		morir()
		return
	_levantarse()
	if mia:
		if estado in ["comiendo", "caricia"]:
			_cambiar("siguiendo")
	else:
		_huir_de(desde)


func morir() -> void:
	if estado == "muerto":
		return
	remove_from_group("mascotas")
	super()
	add_to_group("interactuables")
	modelo.gestos.jadeo = 0.0
	modelo.gestos.cola = 0.0
	modelo.gestos.cola_alta = -1.0
	modulo.murio(self)


## Al cargar la partida: el cuerpo que dejaste sin enterrar.
func quedar_muerto() -> void:
	remove_from_group("mascotas")
	add_to_group("cadaveres_animales")
	estado = "muerto"
	vida = 0.0
	modelo.poner("morir", 0.0)
	modelo.anim.seek(modelo.dura("morir"), true)
	modelo.gestos.ojos_cerrados = 0.7
	modelo.gestos.cola_alta = -1.0


func _levantado() -> void:
	_cambiar("siguiendo" if mia else "vaga")


func _esquiva_a(_v: Node3D) -> bool:
	return true


# --- Comer y caricias

## La mejor comida para él que llevas encima ("" si nada).
func mejor_comida() -> String:
	for t in COMIDAS:
		if mundo.mochila.cantidad(mundo.OBJETOS[t]["nombre"]) > 0:
			return t
	return ""


func texto_accion() -> String:
	if estado == "muerto":
		return "Bury %s" % (nombre if nombre != "" else "the dog")
	if not mia:
		return "Offer food" if mejor_comida() != "" else "Stray dog (it's starving: bring food)"
	if hambre < 55.0 and mejor_comida() != "":
		return "Feed %s" % nombre
	return "Pet %s" % nombre


func usar(_m: Node) -> void:
	if estado == "muerto":
		modulo.enterrar(self)
		return
	if estado in ["comiendo", "caricia", "pelea", "caido"] or en_coche or _saltando:
		return
	var c := mejor_comida()
	if c != "" and (not mia or hambre < 55.0):
		alimentar(c)
	elif mia:
		acariciar()
	else:
		mundo.mostrar_mensaje("It sniffs your empty hand and looks at you", 2.2)
		modelo.gestos.ladeo = 1.0
		SonidoVivo.emitir("animales/perro_lloro", modelo.hocico(), &"Bichos", 0.0, _tono(), 18.0)


func distancia_uso(p: Vector3) -> float:
	return maxf(0.0, _plano(p).distance_to(_plano(global_position)) - 0.35)


func alimentar(tipo: String) -> void:
	var cosa: Dictionary = mundo.OBJETOS[tipo]
	if mundo.mochila.quitar(cosa["nombre"], 1) < 1:
		return
	_levantarse()
	_mirarse()
	_mano(1.3)
	_parar()
	_cambiar("comiendo")
	hambre = minf(100.0, hambre + float(cosa.get("perro", 50.0)))
	vida = minf(vida_max, vida + 8.0)
	modulo.poner_plato(self, tipo)
	_t_gesto = 4.0
	modelo.poner("comer", 0.35)
	_contento = 5.0


func acariciar() -> void:
	_levantarse()
	_mirarse()
	_parar()
	_cambiar("caricia")
	_mano(3.2)
	_contento = 6.0
	var panza := _azar.randf() < 0.35 and modelo.anim.has_animation("panza") and vida > vida_max * 0.5
	if panza:
		_t_gesto = _gesto("panza")
	else:
		_t_gesto = 3.2
		modelo.poner("quieto", 0.2)
	SonidoVivo.emitir("animales/perro_caricia", modelo.hocico(), &"Bichos", -1.0, _tono(), 14.0)
	modulo.acaricio(self)


func _mano(seg: float) -> void:
	mundo.jugador.gesto_abajo = true
	mundo.jugador.gesto_mano = seg


## Se ponen uno frente al otro, a la distancia de la mano.
func _mirarse() -> void:
	var j: Node3D = mundo.jugador
	var h := global_position - j.global_position
	h.y = 0.0
	if h.length() < 0.1:
		h = Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	j.mirando = atan2(-h.x, -h.z)
	var p: Vector3 = j.global_position + h.normalized() * (0.55 + float(modelo.medidas.get("largo", 0.8)) * 0.5)
	p.y = _suelo(p)
	_dir = -h.normalized()
	create_tween().tween_property(self, "global_position", p, 0.3).set_trans(Tween.TRANS_SINE)


func _atender() -> void:
	if estado == "caricia":
		modelo.gestos.mira = mundo.jugador.global_position + Vector3(0, 0.9, 0)
		modelo.gestos.ojos_cerrados = 0.55 if fmod(_t_estado, 2.0) > 1.0 else 0.15
		modelo.gestos.orejas = -0.7
	elif int(_t_estado / PIENSA) % 4 == 0:
		SonidoVivo.emitir("animales/perro_comer", modelo.hocico(), &"Bichos", -4.0, _tono(), 12.0)
	if _t_estado < (4.0 if estado == "comiendo" else 3.3) and _t_estado < 8.0:
		return
	modelo.gestos.ojos_cerrados = 0.0
	modelo.gestos.mira = null
	var comia := estado == "comiendo"
	_t_gesto = 0.0
	modelo.poner("quieto", 0.3)
	_cambiar("siguiendo" if mia else "mira")
	if comia:
		modulo.ya_comio(self)


# ---------------------------------------------------------------- vehículos

func _con_vehiculo() -> void:
	var v: Node3D = mundo.coche_actual if mundo.coche_actual != null else mundo.bici_actual
	var d := _plano(global_position).distance_to(_plano(v.global_position))
	if estado == "sentado" and d > 14.0:
		_quedarse()
		return  # le dijiste que se quedara
	_levantarse()
	var asiento := _asiento_para_mi(v) if mundo.coche_actual != null else 0
	var rapido: float = absf(v.velocidad) if "velocidad" in v else 0.0
	if asiento > 0 and rapido < 2.5 and d < 30.0:
		if estado != "al_coche":
			_cambiar("al_coche")
		var puerta: Vector3 = v.to_global(v.lado_de(asiento))
		var dp := _plano(global_position).distance_to(_plano(puerta))
		if dp < 1.1 or _t_estado > 6.0 and dp < 6.0 or _t_estado > 9.0:
			subir(v, asiento)
			return
		# si el auto está en medio, da la vuelta por atrás
		var local: Vector3 = v.to_local(global_position)
		var lado := signf(v.lado_de(asiento).x)
		if signf(local.x) != lado and absf(local.x) > float(v.medio_ancho) * 0.6 and absf(v.lado_de(asiento).x) > 0.1:
			puerta = v.to_global(Vector3(-lado * -(float(v.medio_ancho) + 0.7) if absf(local.z) > float(v.medio_largo) else local.x, 0, float(v.medio_largo) + 0.9))
		_ir(puerta, datos.corre)
		return
	# Corre al lado, un poco por delante
	if estado != "siguiendo":
		_cambiar("siguiendo")
	var ancho: float = v.medio_ancho if "medio_ancho" in v else 0.3
	var meta: Vector3 = v.to_global(Vector3((ancho + 1.1) * _lado, 0, -0.4)) - v.global_basis.z * clampf(rapido * 0.6, 0.0, 5.0)
	if rapido < 0.6:
		if d < ancho + 2.2:
			_parar()
			_quieto_a_tu_lado()
			return
		meta = v.to_global(Vector3((ancho + 1.1) * _lado, 0, 0))
	_t_quieto = 0.0
	_ir(meta, clampf(rapido + clampf((d - 1.5) * 0.8, -0.5, 3.5), datos.anda, 11.5))
	if d > 60.0 or d > 25.0 and rapido < 3.0 and velocity.length() < 1.0:
		_t_lejos += PIENSA
		if _t_lejos > (1.0 if rapido < 6.0 else 6.0):
			reaparecer(18.0, 32.0)


## Un asiento libre para el perro (el del acompañante si se puede). 0 = no cabe: corre al lado.
func _asiento_para_mi(v: Node3D) -> int:
	if v.va_de_pie() or v.asientos() < 2 or v.get("explotado") == true:
		return 0
	if v.modelo == "sidecar":
		return 0 if v.extra.get("suelto", false) or v.ocupantes.has(3) else 3
	if v.datos.abierto and float(v.medio_ancho) < 0.6:
		return 0
	for i in range(2, v.asientos() + 1):
		if not v.ocupantes.has(i) and i != mundo.mi_asiento:
			return i
	return 0


func subir(v: Node3D, asiento: int) -> void:
	_coche = v
	_asiento = asiento
	_parar()
	velocity = Vector3.ZERO
	presa = null
	_saltando = true
	en_coche = true
	remove_from_group("interactuables")
	remove_from_group("mascotas")  # adentro nadie lo alcanza
	var puerta: String = v.puerta_de(asiento)
	if puerta != "":
		v.mover_pieza(puerta, 1.0, 0.25)
	modelo.gesto("correr", 0.1, 0.6)
	reparent(v, true)
	# el vidrio de su lado, bajado: para eso están las ventanillas
	var sitio: Vector3 = v.sitio(asiento).origin
	_vidrio = null
	var md := 0.95
	for n in v.dibujo.piezas:
		if not String(n).begins_with("vidrio_") or String(n) in ["vidrio_parabrisas", "vidrio_luneta"]:
			continue
		var pieza: Node3D = v.dibujo.pieza(n)
		if pieza == null or not pieza.visible:
			continue
		var c: Vector3 = v.dibujo.reposo(n) * pieza.get_aabb().get_center()
		if signf(c.x) == signf(sitio.x) and absf(c.z - sitio.z) < md:
			md = absf(c.z - sitio.z)
			_vidrio = pieza
	var alto := transform.origin.y
	var de := transform.origin
	var a := _sitio_en_coche(0.0)
	var t := create_tween()
	t.tween_interval(0.16)
	t.tween_method(func(k: float) -> void:
		var p := de.lerp(a.origin, k)
		p.y = lerpf(alto, a.origin.y, k) + sin(k * PI) * 0.35
		transform = Transform3D(Basis(Quaternion(transform.basis.orthonormalized()).slerp(Quaternion(a.basis), k * 0.5)), p), 0.0, 1.0, 0.42)
	t.tween_callback(func() -> void:
		_saltando = false
		transform = a
		_cambiar("en_coche")
		modelo.poner("sentado", 0.2)
		_contento = 4.0
		_ladrido(-4.0)
		if _vidrio:
			_vidrio.visible = false
		if puerta != "" and is_instance_valid(v):
			v.mover_pieza(puerta, 0.0, 0.3)
		if mundo.mochila and nombre != "":
			mundo.mostrar_mensaje("%s rides with you" % nombre, 1.8, "bien"))


## asoma: 0 = mirando al frente, 1 = con la cabeza por la ventanilla.
func _sitio_en_coche(asoma: float) -> Transform3D:
	var s: Transform3D = _coche.sitio(_asiento)
	var lado := signf(s.origin.x) if absf(s.origin.x) > 0.08 else 0.0
	var cola := float(modelo.medidas.get("largo", 0.8))
	var alto := float(datos.alto)
	var p := s.origin + Vector3(lado * 0.02, -0.13, cola * 0.12)
	var giro := -lado * asoma * 0.85
	if lado != 0.0 and asoma > 0.0:
		# el pecho contra la puerta: la cabeza queda justo fuera
		p.x = lerpf(p.x, lado * (float(_coche.medio_ancho) - cola * 0.30), asoma)
		p.y += asoma * maxf(0.0, 0.42 - alto * 0.62)
	return Transform3D(Basis(Vector3.UP, giro), p)


func _ir_en_coche(delta: float) -> void:
	if not is_instance_valid(_coche) or mundo.coche_actual != _coche or mundo.supervivencia.esta_muerto:
		bajar()
		return
	if _coche.get("explotado") == true:
		bajar()
		recibir_golpe(55.0, _coche.global_position)
		return
	hambre = maxf(0.0, hambre - HAMBRE_POR_HORA * delta * float(mundo.reloj.minutos_por_segundo) / 60.0)
	var rapido := absf(float(_coche.velocidad))
	var asoma := 1.0 if (_vidrio != null or _coche.datos.abierto) and rapido > 2.0 and fmod(_t_estado, 26.0) > 1.5 and fmod(_t_estado, 26.0) < 21.0 else 0.0
	var meta := _sitio_en_coche(asoma)
	transform = transform.interpolate_with(meta, 1.0 - exp(-3.5 * delta))
	var g := modelo.gestos
	g.jadeo = move_toward(g.jadeo, 0.9 if asoma > 0.0 else 0.2, delta)
	g.orejas = move_toward(g.orejas, -clampf(rapido / 12.0, 0.0, 1.0) + sin(_t_estado * 17.0) * 0.12 * clampf(rapido / 10.0, 0.0, 1.0), delta * 4.0)
	g.cola = move_toward(g.cola, 0.7, delta)
	g.triste = move_toward(g.triste, 0.0, delta)
	g.mira = null
	g.ojos_cerrados = clampf(rapido / 40.0, 0.0, 0.35) * asoma
	_t_vigila -= delta
	if _t_vigila <= 0.0:
		_t_vigila = 0.8
		var e := _peligro_cerca(16.0)
		if e != null and _azar.randf() < 0.5:
			_ladrido(2.0)
			g.mira = e.global_position + Vector3.UP


func bajar() -> void:
	var donde := global_position
	var v := _coche
	if is_instance_valid(v):
		donde = v.to_global(v.lado_de(_asiento) + Vector3(signf(v.lado_de(_asiento).x) * 0.35, 0, 0.25))
		if _vidrio and is_instance_valid(_vidrio):
			_vidrio.visible = v.dibujo.tiene(String(_vidrio.name))  # (si se rompió en el viaje, sigue roto)
		var puerta: String = v.puerta_de(_asiento)
		if puerta != "" and v.get("explotado") != true:
			v.mover_pieza(puerta, 1.0, 0.2)
			get_tree().create_timer(0.8).timeout.connect(func() -> void:
				if is_instance_valid(v):
					v.mover_pieza(puerta, 0.0, 0.3))
	reparent(mundo, true)
	donde.y = MundoVivo.altura(donde)
	if not mundo._hay_sitio(donde) and not mundo.en_patio():
		var j: Node3D = mundo.jugador
		donde = j.global_position + Vector3(sin(j.mirando), 0, cos(j.mirando)) * 0.8
		donde.y = MundoVivo.altura(donde)
	_saltando = true
	_coche = null
	_vidrio = null
	var de := global_position
	var giro := global_rotation.y
	add_to_group("interactuables")
	add_to_group("mascotas")
	modelo.poner("correr", 0.15, 0.6)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		global_transform = Transform3D(Basis(Vector3.UP, giro), de.lerp(donde, k) + Vector3(0, sin(k * PI) * 0.3, 0)), 0.0, 1.0, 0.4)
	t.tween_callback(func() -> void:
		_saltando = false
		en_coche = false
		modelo.gestos.ojos_cerrados = 0.0
		_cambiar("siguiendo"))

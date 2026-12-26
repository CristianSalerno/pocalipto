extends CharacterBody3D
## UN ANIMAL VIVO: pasta, duerme, se asusta, huye en manada, embiste o caza según su especie
## (datos/animales.gd). Los infectados persiguen todo lo que respira. El dibujo está en modelo_animal.gd.
## La cabeza (_pensar) decide 4 veces por segundo; las patas (_mover) van en cada fotograma.
## Los crea scripts/modulos/animales.gd; el perro tuyo (perro_mascota.gd) sale de aquí.

const DATOS := preload("res://datos/animales.gd")
const Atropello := preload("res://scripts/3d/vehiculos/atropello.gd")
const EfectosFisica := preload("res://scripts/3d/efectos_fisica.gd")
const PIENSA := 0.25
const LEJOS := 45.0  # más allá se mueve a saltitos de 0,2 s
const MEDIO := 20.0  # más allá, un paso de física sí y otro no
const CHOCA := 1 | 16 | 64
const GRAVEDAD := 13.0
const VOCES := {  # voz de cada uno: tranquilo, enfadado, dolor
	"perro": ["perro_ladrido", "perro_grunido", "perro_quejido"], "perro_chico": ["perro_ladrido", "perro_grunido", "perro_quejido"],
	"lobo": ["lobo_aullido", "lobo_grunido", "perro_quejido"], "vaca": ["vaca_voz", "vaca_voz", "vaca_voz"],
	"oveja": ["oveja_voz", "oveja_voz", "oveja_voz"], "cabra": ["cabra_voz", "cabra_voz", "cabra_voz"],
	"cerdo": ["cerdo_voz", "cerdo_chillido", "cerdo_chillido"], "jabali": ["jabali_voz", "jabali_chillido", "jabali_chillido"],
	"gallina": ["gallina_voz", "gallina_susto", "gallina_susto"], "caballo": ["caballo_bufido", "caballo_voz", "caballo_voz"],
	"oso": ["oso_grunido", "oso_rugido", "oso_grunido"], "gato": ["gato_voz", "gato_bufido", "gato_bufido"],
	"rata": ["rata_voz", "rata_voz", "rata_voz"], "zorro": ["zorro_voz", "zorro_voz", "zorro_voz"],
	"ciervo": ["ciervo_voz", "ciervo_voz", "ciervo_voz"], "cuervo": ["cuervo_voz", "cuervo_voz", "cuervo_voz"],
	"loro": ["loro_voz", "loro_voz", "loro_voz"], "liebre": ["", "", ""]}
const SALTAN := ["perro_mestizo", "perro_laika", "lobo", "ciervo", "gato", "zorro", "liebre", "cabra"]
const RUIDOSOS := ["vaca", "gallina", "oveja", "cabra", "cerdo", "gato", "cuervo", "caballo"]
const DE_GRANJA := ["vaca", "cerdo", "gallina", "oveja", "cabra", "caballo"]

signal ha_muerto(quien)

var mundo: Node3D
var modelo: ModeloAnimal
var especie := ""
var datos := {}
var infectado := false
var estado := "pastar"  # pastar, dormir, alerta, huir, cazar, rondar, embestir, caido, volar, muerto
var vida := 50.0
var vida_max := 50.0
var manada: Array = []  # los demás de su grupo (la misma lista para todos)
var corral := Rect2()  # si tiene área, de ahí no sale
var casa := Vector3.ZERO  # cerca de aquí se queda
var clave := ""  # la de la granja (para recordar si murió)
var ordenada := -1  # día en que se ordeñó
var presa: Node3D = null
var acepta_golpes := true

var _destino := Vector3.INF
var _rapidez := 0.0  # la que quiere llevar
var _dir := Vector3.FORWARD
var _t_piensa := 0.0
var _t_estado := 0.0
var _t_rumbo := 0.0
var _t_ataque := 0.0
var _t_voz := 6.0
var _t_gesto := 0.0  # haciendo un gesto (morder, ladrar): no se cambia la animación
var _t_mordida := -1.0
var _acumulado := 0.0
var _susto := Vector3.INF
var _ruido_en := Vector3.INF
var _ruido_t := 0.0
var _atascado := 0.0
var _empujado := 0.0
var _caida := {}
var _salto := 0.0
var _salto_dir := Vector3.ZERO
var _veces := 0
var _coche_cerca: Node3D = null
var _excepto: Node3D = null
var _excepto_t := 0.0
var _alto_vuelo := 0.0
var _azar := RandomNumberGenerator.new()
var _cuerpo := Vector3(0.3, 0.6, 0.5)
# En compañía (scripts/red/red_animales.gd)
var red_id := 0  # su número en la red (0 = no viaja)
var aspecto: Array = [0, 0]  # pelaje y semilla: con eso los demás lo dibujan igual
var _j: Node3D = null  # el jugador que tiene más cerca (jugando solo, siempre tú)
var _repartido := false  # ya lo faenó alguien


## Antes de add_child.
func preparar(p_mundo: Node3D, p_especie: String, pelaje := 0, p_infectado := false, semilla := 0) -> void:
	mundo = p_mundo
	_j = mundo.jugador
	aspecto = [pelaje, semilla]
	especie = p_especie
	infectado = p_infectado
	datos = DATOS.LISTA[especie]
	_azar.seed = hash([especie, semilla])
	vida_max = float(datos.vida) * (1.15 if infectado else 1.0)
	vida = vida_max
	_t_piensa = _azar.randf() * PIENSA
	_t_voz = _azar.randf_range(3.0, 16.0)
	modelo = ModeloAnimal.new()
	modelo.name = "Modelo"
	add_child(modelo)
	modelo.preparar(especie, pelaje, infectado, semilla)
	if infectado:
		modelo.gestos.renguea = 1.0
		modelo.herir(0.22)
	var largo: float = modelo.medidas.get("largo", 1.0)
	var alto: float = datos.alto
	_cuerpo = Vector3(float(datos.radio) * 1.1, alto * 0.66, largo * 0.42)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_mask = CHOCA
	collision_layer = 0 if especie in DATOS.CHICOS else 1
	var sitios := [-largo * 0.24, largo * 0.2] if float(datos.masa) >= 40.0 else [0.0]
	for z in sitios:
		var f := CollisionShape3D.new()
		var c := CapsuleShape3D.new()
		c.radius = float(datos.radio) * (0.85 if sitios.size() > 1 else 1.0)
		c.height = maxf(alto, c.radius * 2.0 + 0.02)
		f.shape = c
		f.position = Vector3(0, c.height * 0.5 + 0.04, z)
		add_child(f)
	add_to_group("animales")
	if especie in DE_GRANJA and not infectado:
		add_to_group("interactuables")


func colocar(pos: Vector3, giro: float) -> void:
	global_position = Vector3(pos.x, _suelo(pos), pos.z)
	rotation.y = giro
	_dir = -global_basis.z
	if casa == Vector3.ZERO:
		casa = global_position


func medidas_cuerpo() -> Vector3:
	if estado == "muerto" or estado == "caido":
		return Vector3(_cuerpo.x * 1.2, _cuerpo.x, _cuerpo.z)
	return _cuerpo


func _suelo(p: Vector3) -> float:
	return MundoVivo.altura(p)


func esta_vivo() -> bool:
	return estado != "muerto"


# ---------------------------------------------------------------- cada fotograma

var _asentado := false
var _quieto_t := 0.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_j):
		_j = mundo.jugador
	var lejos: float = global_position.distance_squared_to(_j.global_position)
	if estado == "muerto":
		if _caida.is_empty():
			set_physics_process(false)
			return
	elif lejos > MEDIO * MEDIO and _caida.is_empty() and _empujado <= 0.0 and not is_in_group("mascotas"):
		_acumulado += delta
		if _acumulado < (0.2 if lejos > LEJOS * LEJOS else 0.03):
			return
		delta = _acumulado
		_acumulado = 0.0
	_excepto_t -= delta
	if _excepto != null and _excepto_t <= 0.0:
		if is_instance_valid(_excepto):
			remove_collision_exception_with(_excepto)
			_excepto.remove_collision_exception_with(self)
		_excepto = null
	if not _caida.is_empty():
		_fisica_caido(delta)
		return
	if estado == "volar":
		_volar(delta)
		return
	if _empujado > 0.0:
		_empujado -= delta
		velocity = velocity.move_toward(Vector3.ZERO, 3.5 * delta)
		move_and_slide()
		global_position.y = _suelo(global_position)
		return
	_bajo_ruedas()
	_t_estado += delta
	_t_ataque -= delta
	_t_gesto -= delta
	_t_voz -= delta
	_t_piensa -= delta
	if _ruido_t > 0.0:
		_ruido_t -= delta
		if _ruido_t <= 0.0:
			_al_ruido(_ruido_en)
	if _t_mordida > 0.0:
		_t_mordida -= delta
		if _t_mordida <= 0.0:
			_clavar()
	if _t_piensa <= 0.0:
		_t_piensa = PIENSA
		if Red.activa():
			_j = Red.extra.animales.mas_cercano(self)
		_mirar_coches()
		_pensar()
	_mover(delta)


## ¿Es un jugador, el de aquí u otro?
func _es_jugador(c) -> bool:
	return c == mundo.jugador or "peer" in c


## ¿Ese jugador está vivo y a pie?
func _a_tiro(c: Node3D) -> bool:
	if c == mundo.jugador:
		return mundo.coche_actual == null and not mundo.supervivencia.esta_muerto
	return not c.muerto and c.vehiculo == null


## Todos los que están en la partida, para elegir a quién perseguir.
func _jugadores() -> Array:
	return Red.objetivos() if Red.activa() else [mundo.jugador]


func _cambiar(nuevo: String) -> void:
	estado = nuevo
	_t_estado = 0.0


# ---------------------------------------------------------------- la cabeza

func _pensar() -> void:
	if estado == "muerto":
		return
	if infectado:
		_pensar_infectado()
		return
	if _t_voz <= 0.0:
		_t_voz = _azar.randf_range(9.0, 34.0)
		if especie in RUIDOSOS and estado == "pastar":
			_hablar(0, -6.0, 26.0)
			if _t_gesto <= 0.0 and _rapidez < 0.1 and especie in ["vaca", "caballo"]:
				_gesto("mugir")
	match estado:
		"pastar", "dormir":
			# De noche el lobo no se asusta de ti: te busca
			if especie == "lobo" and _de_noche():
				_buscar_presa_salvaje()
				if presa != null:
					return
			var a := _amenaza()
			if a != Vector3.INF:
				_reaccionar(a)
				return
			if estado == "dormir":
				if not _toca_dormir():
					_cambiar("pastar")
					modelo.gestos.ojos_cerrados = 0.0
				return
			_pastar()
		"alerta":
			_alerta()
		"huir":
			_huir()
		"embestir":
			_embestir()
		"cazar", "rondar":
			_cazar()


func _de_noche() -> bool:
	return mundo.reloj.luz_del_dia() < 0.3


func _toca_dormir() -> bool:
	if especie in ["lobo", "gato", "rata", "zorro", "jabali"]:
		return mundo.reloj.luz_del_dia() > 0.85 and especie == "lobo"
	return mundo.reloj.luz_del_dia() < 0.12


## Pasear despacio, comer, quedarse quieto. Y volver con los suyos.
func _pastar() -> void:
	modelo.gestos.orejas = 0.0
	modelo.gestos.mira = null
	if _destino != Vector3.INF:
		if _plano(global_position).distance_to(_plano(_destino)) < 0.7 or _t_estado > 14.0:
			_parar()
			_t_estado = 0.0
			_veces = _azar.randi_range(8, 40)  # cuartos de segundo hasta el próximo paseo
			if _azar.randf() < 0.75 and not especie in ["lobo", "gato", "oso"]:
				modelo.poner("comer", 0.4)
				_t_gesto = _veces * PIENSA
		return
	_veces -= 1
	if _veces > 0:
		return
	if _toca_dormir() and _azar.randf() < 0.7:
		_cambiar("dormir")
		modelo.poner("dormir", 0.9)
		modelo.gestos.ojos_cerrados = 1.0
		return
	var radio := 5.0 if corral.has_area() else 9.0
	var centro := casa
	if manada.size() > 1 and is_instance_valid(manada[0]) and manada[0] != self:
		centro = manada[0].global_position
	var p := centro + Vector3(_azar.randf_range(-radio, radio), 0, _azar.randf_range(-radio, radio))
	if manada.size() > 1 and manada[0] == self and not corral.has_area():
		casa += Vector3(_azar.randf_range(-7, 7), 0, _azar.randf_range(-7, 7))  # el grupo se va corriendo de sitio
	_ir(p, datos.anda)
	_t_estado = 0.0


## Qué le da miedo ahora mismo (o INF). Oye según cómo te mueves y ve lo que tiene delante.
func _amenaza() -> Vector3:
	var j: Node3D = _j
	var manso: bool = datos.caracter == "manso" or corral.has_area()
	if _a_tiro(j):
		var d := global_position.distance_to(j.global_position)
		var factor: float = {"parado": 0.3, "agachado": 0.22, "andar": 0.6, "correr": 1.0, "rodar": 1.0}.get(j.modo, 0.6)
		var oye := float(datos.oido) * factor
		if manso:
			oye = 4.0 if j.modo == "correr" else 0.0
		if d < oye:
			return j.global_position
		if not manso and estado != "dormir" and d < float(datos.vista) * (0.4 if j.modo == "agachado" else 0.75) * lerpf(0.45, 1.0, mundo.reloj.luz_del_dia()):
			var hacia := (j.global_position - global_position).normalized()
			if (-global_basis.z).dot(hacia) > 0.25 and _ve(j):
				return j.global_position
	if _coche_cerca != null and is_instance_valid(_coche_cerca):
		return _coche_cerca.global_position
	var cerca := 5.0 if manso else 8.0
	for e in get_tree().get_nodes_in_group("enemigos"):
		if global_position.distance_squared_to(e.global_position) < cerca * cerca:
			return e.global_position
	return Vector3.INF


func _ve(quien: Node3D) -> bool:
	var rayo := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, _cuerpo.y, 0), quien.global_position + Vector3(0, 0.9, 0), 1, [get_rid()])
	if quien is CollisionObject3D:
		rayo.exclude = [get_rid(), quien.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()


## Un vehículo que hace ruido o viene rápido.
func _mirar_coches() -> void:
	_coche_cerca = null
	for v in get_tree().get_nodes_in_group("vehiculos"):
		var d := global_position.distance_to(v.global_position)
		if d > 40.0 or not "vel" in v:
			continue
		var rapido: float = v.vel.length()
		if rapido > 2.0 and d < 7.0 + float(v.nivel_ruido()) * 7.0 * (0.5 if datos.caracter == "manso" else 1.0):
			_coche_cerca = v
			return


func _reaccionar(donde: Vector3) -> void:
	_susto = donde
	modelo.gestos.ojos_cerrados = 0.0
	match String(datos.caracter):
		"embiste":
			if _coche_cerca != null:
				asustar(donde)
				return
			_parar()
			presa = _quien_hay_en(donde)
			_cambiar("alerta")
			_veces = 0
			_hablar(1, 2.0, 45.0)
			_gesto("ladrar" if especie == "jabali" else "aullar")
		"ave":
			levantar_vuelo(donde)
		_:
			# Los nerviosos primero levantan la cabeza; si ya estás encima, salen disparados
			if especie in ["ciervo", "liebre", "caballo", "zorro"] and global_position.distance_to(donde) > 12.0:
				_parar()
				_cambiar("alerta")
			else:
				asustar(donde)


func _quien_hay_en(p: Vector3) -> Node3D:
	for c in _jugadores():
		if c.global_position.distance_to(p) < 1.0:
			return c
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.global_position.distance_to(p) < 1.0:
			return e
	return null


func _alerta() -> void:
	modelo.gestos.orejas = 1.0
	modelo.gestos.mira = _susto + Vector3(0, 1.2, 0)
	_encarar(_susto)
	var j: Node3D = _j
	if datos.caracter == "embiste":
		if presa != null and is_instance_valid(presa):
			_susto = presa.global_position
			var d := global_position.distance_to(_susto)
			var paciencia := 1.9 if d > 6.0 else 0.9
			if d > float(datos.vista) * 0.9:
				_cambiar("pastar")
				presa = null
			elif _t_estado > paciencia and d < (9.0 if especie == "jabali" else 13.0):
				_cambiar("embestir")
				_veces += 1
				_hablar(1, 4.0, 60.0)
			return
		if _t_estado > 3.0:
			_cambiar("pastar")
		return
	if global_position.distance_to(j.global_position) < 11.0 and j.modo != "agachado" or _coche_cerca != null:
		asustar(_susto)
	elif _t_estado > 4.0:
		if _amenaza() != Vector3.INF:
			asustar(_susto)
		else:
			_cambiar("pastar")


## Sale corriendo, y con él toda la manada.
func asustar(donde: Vector3, contagia := true) -> void:
	if estado in ["muerto", "caido", "volar"] or infectado:
		return
	if datos.caracter == "ave":
		levantar_vuelo(donde)
	else:
		var antes := estado
		_susto = donde
		_cambiar("huir")
		_veces = _azar.randi_range(16, 28)
		modelo.gestos.mira = null
		modelo.gestos.ojos_cerrados = 0.0
		modelo.gestos.orejas = -1.0
		_elegir_huida()
		if antes != "huir" and _azar.randf() < 0.6:
			_hablar(2, 0.0, 32.0)
	if contagia:
		for m in manada:
			if is_instance_valid(m) and m != self and m.estado != "huir" and m.global_position.distance_to(global_position) < 30.0:
				m.asustar(donde, false)


func _elegir_huida() -> void:
	var lejos := global_position - _susto
	lejos.y = 0.0
	if lejos.length() < 0.1:
		lejos = -global_basis.z
	lejos = lejos.normalized().rotated(Vector3.UP, _azar.randf_range(-0.5, 0.5))
	_ir(global_position + lejos * (8.0 if corral.has_area() else 22.0), datos.trota if corral.has_area() and especie != "gallina" else datos.corre)


func _huir() -> void:
	_veces -= 1
	if _destino == Vector3.INF or _veces % 8 == 0:
		var a := _amenaza()
		if a != Vector3.INF:
			_susto = a
			_veces = maxi(_veces, 10)
		_elegir_huida()
	if _veces <= 0:
		casa = global_position if not corral.has_area() else casa
		_parar()
		_cambiar("pastar")
		modelo.gestos.orejas = 0.0


# --- Embestir (jabalí, oso)

func _embestir() -> void:
	if not _presa_vale(26.0 if especie == "oso" else 20.0):
		_dejar_presa()
		return
	var d := global_position.distance_to(presa.global_position)
	if especie == "oso":
		_perseguir_y_morder(d)
		if vida < vida_max * 0.2:
			asustar(presa.global_position)
		return
	# El jabalí carga en línea recta, pasa de largo y vuelve
	if _t_estado < 0.3 or _destino == Vector3.INF:
		var hacia := (presa.global_position - global_position)
		hacia.y = 0.0
		_ir(presa.global_position + hacia.normalized() * 4.5, datos.corre)
	if d < _alcance() + 0.35 and _t_ataque <= 0.0:
		_atacar()
	if _t_estado > 2.4 or _plano(global_position).distance_to(_plano(_destino)) < 0.8:
		if _veces >= 3 or vida < vida_max * 0.3:
			asustar(presa.global_position)
		else:
			_parar()
			_susto = presa.global_position
			_cambiar("alerta")


# --- Cazar (lobos de noche)

func _buscar_presa_salvaje() -> void:
	var mejor := float(datos.vista)
	var candidata: Node3D = null
	var lista: Array = get_tree().get_nodes_in_group("mascotas")
	for q in _jugadores():
		if (mundo.coche_actual == null and not mundo.a_cubierto()) if q == mundo.jugador else _a_tiro(q):
			lista.append(q)
	for a in get_tree().get_nodes_in_group("animales"):
		if a.especie in ["ciervo", "liebre", "oveja"] and not a.infectado and not a.corral.has_area():
			lista.append(a)
	for c in lista:
		if not _es_jugador(c) and not c.esta_vivo():
			continue
		var d := global_position.distance_to(c.global_position)
		if _es_jugador(c) and c.modo == "agachado":
			d *= 2.0
		if d < mejor:
			mejor = d
			candidata = c
	if candidata == null or _hay_fuego_junto_a(candidata.global_position):
		return
	SonidoVivo.emitir("animales/lobo_aullido", global_position + Vector3.UP, &"Bichos", 4.0, _azar.randf_range(0.94, 1.05), 120.0)
	for m in manada:
		if is_instance_valid(m) and m.esta_vivo() and m.estado in ["pastar", "dormir"]:
			m.empezar_caza(candidata)
	empezar_caza(candidata)


func empezar_caza(a_quien: Node3D) -> void:
	presa = a_quien
	modelo.gestos.ojos_cerrados = 0.0
	modelo.gestos.orejas = 1.0
	_cambiar("cazar")


func _hay_fuego_junto_a(p: Vector3) -> bool:
	for f in get_tree().get_nodes_in_group("fogatas"):
		if f.encendida and f.global_position.distance_to(p) < 9.0:
			return true
	return false


func _presa_vale(hasta: float) -> bool:
	if presa == null or not is_instance_valid(presa) or not presa.is_inside_tree():
		return false
	if _es_jugador(presa):
		if not _a_tiro(presa):
			return false
	elif presa.has_method("esta_vivo") and not presa.esta_vivo():
		return false
	if absf(presa.global_position.y - global_position.y) > 3.0:
		return false
	return global_position.distance_to(presa.global_position) < hasta


func _dejar_presa() -> void:
	presa = null
	_parar()
	casa = global_position if not corral.has_area() else casa
	_cambiar("pastar")
	modelo.gestos.mira = null


func _cazar() -> void:
	if not _presa_vale(48.0):
		_dejar_presa()
		return
	if vida < vida_max * 0.3 or not _de_noche() or _hay_fuego_junto_a(presa.global_position):
		asustar(presa.global_position, vida < vida_max * 0.3 and manada.size() < 3)
		return
	if presa == mundo.jugador and mundo.a_cubierto() and _t_estado > 9.0:
		asustar(presa.global_position)
		return
	var d := global_position.distance_to(presa.global_position)
	if estado == "rondar":
		# Da vueltas alrededor, gruñendo, hasta que vuelve a entrar
		var r := global_position - presa.global_position
		r.y = 0.0
		var lado := 1.0 if get_instance_id() % 2 == 0 else -1.0
		_ir(presa.global_position + r.normalized().rotated(Vector3.UP, 0.7 * lado) * 4.2, datos.trota)
		if _t_estado > 1.6 + float(get_instance_id() % 5) * 0.3:
			_cambiar("cazar")
			_t_estado = 1.0
		return
	_perseguir_y_morder(d)


func _perseguir_y_morder(d: float) -> void:
	modelo.gestos.mira = presa.global_position + Vector3(0, 0.9, 0)
	if d > _alcance():
		_ir(presa.global_position, float(datos.corre) * (0.92 if d > 6.0 else 1.0))
	else:
		_parar()
		_encarar(presa.global_position)
		if _t_ataque <= 0.0:
			_atacar()


func _alcance() -> float:
	return _cuerpo.z + 0.75


func _atacar() -> void:
	_t_ataque = _azar.randf_range(1.2, 1.7)
	var dura := _gesto("atacar")
	_t_mordida = dura * 0.42
	_hablar(1, 2.0, 40.0)


## A mitad del gesto: si sigue ahí, duele.
func _clavar() -> void:
	if presa == null or not is_instance_valid(presa) or global_position.distance_to(presa.global_position) > _alcance() + 0.7:
		return
	SonidoVivo.emitir("animales/mordida", modelo.hocico(), &"Bichos", 0.0, _azar.randf_range(0.9, 1.1), 25.0)
	if presa == mundo.jugador:
		mundo.jugador_herido(datos.dano, global_position)
	elif "peer" in presa:
		Red.herir(presa.peer, datos.dano, global_position, 0.0)
	elif presa.has_method("recibir_golpe"):
		presa.recibir_golpe(datos.dano, global_position)
	if especie == "lobo" and not infectado:
		_cambiar("rondar")


# --- Infectados: van a por ti, tu perro o cualquier animal

func _pensar_infectado() -> void:
	if _t_voz <= 0.0:
		_t_voz = _azar.randf_range(5.0, 14.0)
		SonidoVivo.emitir("animales/infectado_grunido", global_position + Vector3.UP * _cuerpo.y, &"Zombis", -3.0, _tono(), 28.0)
	if _presa_vale(float(datos.vista) * 1.6 + 8.0):
		if estado != "cazar":
			_cambiar("cazar")
		if presa == mundo.jugador and mundo.a_cubierto() and _t_estado > 14.0:
			_dejar_presa()
			_veces = 20
			return
		_perseguir_y_morder(global_position.distance_to(presa.global_position))
		return
	if estado == "cazar":
		_dejar_presa()
	var mejor := float(datos.vista) * 0.8
	var lista: Array = get_tree().get_nodes_in_group("mascotas")
	for q in _jugadores():
		if _a_tiro(q):
			lista.append(q)
	for c in lista:
		var d := global_position.distance_to(c.global_position)
		if _es_jugador(c) and c.modo in ["agachado", "parado"]:
			d *= 1.6
		if d < mejor and (_es_jugador(c) or c.esta_vivo()) and _ve(c):
			mejor = d
			presa = c
	if presa != null:
		SonidoVivo.emitir("animales/infectado_ataque", global_position + Vector3.UP, &"Zombis", 2.0, _tono(), 40.0)
		_cambiar("cazar")
		return
	_pastar()


# ---------------------------------------------------------------- ruidos, golpes y muerte

## La misma función que tienen los infectados: algo hizo ruido en "donde".
func oir_grunido(donde: Vector3, retraso: float) -> void:
	if estado in ["muerto", "caido", "volar"]:
		return
	_ruido_en = donde
	_ruido_t = maxf(retraso * 0.5, 0.05)


func _al_ruido(donde: Vector3) -> void:
	if infectado:
		if presa == null:
			_ir(donde, datos.trota)
			_cambiar("pastar")
		return
	if estado in ["cazar", "rondar", "embestir"] and datos.caracter != "caza":
		return
	asustar(donde)


func recibir_golpe(dano: float, desde: Vector3) -> void:
	if estado == "muerto":
		return
	vida -= dano
	if red_id > 0:
		Red.extra.animales.golpeado(self, desde)
	modelo.rojo()
	modelo.herir(clampf(1.0 - vida / vida_max, 0.0, 0.3))
	_sangre(desde)
	var empuje := global_position - desde
	empuje.y = 0.0
	velocity += empuje.normalized() * clampf(120.0 / float(datos.masa), 0.2, 4.0)
	if vida <= 0.0:
		morir()
		return
	_hablar(2, 3.0, 40.0)
	if estado == "caido":
		return
	if _t_ataque < 0.5:
		_gesto("golpe")
	_al_dolor(desde)


func _al_dolor(desde: Vector3) -> void:
	var quien := _quien_hay_en(desde)
	if infectado or (datos.caracter in ["embiste", "caza"] and vida > vida_max * 0.3):
		for c in _jugadores():
			if quien == null and c.global_position.distance_to(desde) < 3.0:
				quien = c
		if quien != null:
			presa = quien
			_cambiar("embestir" if datos.caracter == "embiste" and not infectado else "cazar")
			return
	asustar(desde)


func _sangre(desde: Vector3) -> void:
	if mundo.get("efectos") == null:
		return
	var punto := global_position + Vector3(0, _cuerpo.y, 0)
	mundo.efectos.polvo(punto + (desde - global_position).normalized() * _cuerpo.x * 0.6, 0.3, Color(0.22, 0.015, 0.015))


func morir() -> void:
	if estado == "muerto":
		return
	_cambiar("muerto")
	vida = 0.0
	presa = null
	remove_from_group("animales")
	add_to_group("cadaveres_animales")
	collision_layer = 0
	modelo.gestos.mira = null
	modelo.gestos.orejas = -0.5
	modelo.gestos.renguea = 0.0
	_hablar(2, 4.0, 45.0)
	if _caida.is_empty():
		modelo.gesto("morir", 0.12)
		if _alto_vuelo > 0.0 or global_position.y > _suelo(global_position) + 0.3:
			_caida = {"vy": 0.0, "giro": 0.0, "eje": Vector3.RIGHT, "fase": "aire", "t": 0.0}
	modelo.gestos.ojos_cerrados = 0.7
	if infectado or datos.da.is_empty():
		remove_from_group("interactuables")
	else:
		add_to_group("interactuables")
	if red_id > 0:
		Red.extra.animales.muerto(self)
	ha_muerto.emit(self)


# --- Atropellos: igual que los infectados, pero contando lo que pesa cada uno

func atropellado(previa: Vector3, n: Vector3, golpe: float, vehiculo: Node3D, punto: Vector3) -> String:
	if estado == "muerto":
		return ""
	var masa: float = datos.masa
	golpe *= clampf(pow(75.0 / masa, 0.3), 0.55, 1.5)
	var plana := Vector3(previa.x, 0, previa.z)
	if estado == "caido":
		if _caida.get("pisado", false):
			return ""
		_caida["pisado"] = true
		_no_chocar(vehiculo)
		vida -= minf(plana.length() * 5.0, 60.0)
		if vida <= 0.0:
			morir()
		if vehiculo.has_method("pisar_cuerpo") and masa > 5.0:
			vehiculo.pisar_cuerpo(plana.length())
		return "pisado"
	if golpe < Atropello.SUAVE:
		if _empujado > 0.1:
			return ""
		_empujado = 0.35
		velocity = plana * 1.1 - n * 0.6
		asustar(vehiculo.global_position)
		return "suave"
	var nivel := "medio" if golpe < Atropello.FUERTE else "fuerte"
	var ligero := clampf(pow(75.0 / masa, 0.4), 0.35, 1.3)
	var de_lado: Vector3 = vehiculo.global_transform.basis.x.normalized()
	var ancho: float = vehiculo.medio_ancho if "medio_ancho" in vehiculo else 0.35
	var cuanto := clampf(de_lado.dot(global_position - vehiculo.global_position) / ancho, -1.0, 1.0)
	if absf(cuanto) < 0.3:
		cuanto = 0.3 if cuanto >= 0.0 else -0.3
	velocity = (plana * 1.08 - n * golpe * 0.15) * lerpf(ligero, 1.0, 0.4) + de_lado * cuanto * maxf(plana.length() * 0.35, 2.0)
	_no_chocar(vehiculo)
	_cambiar("caido")
	_t_mordida = -1.0
	_caida = {"vy": 2.2 if nivel == "medio" else clampf(golpe * 0.42, 3.0, 6.0) * ligero, "giro": 0.0,
		"eje": Vector3.UP.cross(velocity).normalized() if velocity.length() > 0.2 else Vector3.RIGHT, "fase": "aire", "t": 0.0}
	if red_id > 0:
		Red.extra.animales.tumbado(self, velocity, _caida["vy"], _caida["eje"])
	vida -= golpe * (5.0 if nivel == "medio" else 17.0)
	modelo.rojo()
	modelo.herir(0.28)
	if vida <= 0.0:
		morir()
	else:
		_hablar(2, 4.0, 45.0)
		for m in manada:
			if is_instance_valid(m) and m != self:
				m.asustar(vehiculo.global_position, false)
	if masa > 60.0 and "vel" in vehiculo:  # una vaca frena un auto casi en seco
		var suya: float = vehiculo.masa if "masa" in vehiculo else 90.0
		vehiculo.vel *= 1.0 - 0.75 * masa / (masa + suya)
	var ef := EfectosFisica.de(self)
	if ef:
		ef.atropello("bici" if vehiculo.is_in_group("bicis") else "auto", nivel, golpe, punto, plana)
	mundo.efectos.polvo(punto, 0.35, Color(0.22, 0.015, 0.015))
	return nivel


func _no_chocar(v: Node3D) -> void:
	if _excepto != null and is_instance_valid(_excepto) and _excepto != v:
		remove_collision_exception_with(_excepto)
		_excepto.remove_collision_exception_with(self)
	_excepto = v
	_excepto_t = 1.2
	add_collision_exception_with(v)
	v.add_collision_exception_with(self)


## Los chicos no chocan con nadie, así que miran ellos si un vehículo les pasa por encima.
func _bajo_ruedas() -> void:
	if collision_layer != 0 or _coche_cerca == null or not is_instance_valid(_coche_cerca):
		return
	if _esquiva_a(_coche_cerca):
		return
	var v := _coche_cerca
	var p: Vector3 = v.to_local(global_position)
	var ancho: float = v.medio_ancho if "medio_ancho" in v else 0.35
	var largo: float = v.medio_largo if "medio_largo" in v else 0.95
	if absf(p.x) < ancho and absf(p.z) < largo and absf(p.y) < 1.5 and v.vel.length() > 3.0:
		var n: Vector3 = -v.vel.normalized()
		atropellado(v.vel, n, v.vel.length() * 0.95, v, global_position + Vector3.UP * 0.2)


func _esquiva_a(_v: Node3D) -> bool:
	return false


func _fisica_caido(delta: float) -> void:
	_caida["t"] += delta
	var suelo := _suelo(global_position)
	var h: float = float(datos.alto) * 0.5
	if _caida["fase"] == "aire":
		_caida["vy"] -= GRAVEDAD * delta
		global_position.y += float(_caida["vy"]) * delta
		_caida["giro"] += delta * clampf(velocity.length() * 0.8, 1.0, 8.0)
		var eje: Vector3 = global_basis.inverse() * Vector3(_caida["eje"])
		modelo.transform = Transform3D(Basis(), Vector3(0, h, 0)) * Transform3D(Basis(eje.normalized(), _caida["giro"]), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -h, 0))
		move_and_slide()
		if global_position.y <= suelo and _caida["vy"] < 0.0:
			global_position.y = suelo
			mundo.efectos.polvo(global_position + Vector3.UP * 0.1, 0.4, Color(0.4, 0.35, 0.28))
			if _caida["vy"] < -3.0 and not _caida.has("bote"):
				_caida["bote"] = true
				_caida["vy"] = -float(_caida["vy"]) * 0.28
				return
			_caida["fase"] = "suelo"
			_caida["t"] = 0.0
			var t := create_tween()
			t.tween_property(modelo, "transform", Transform3D.IDENTITY, 0.28)
			modelo.gesto("morir", 0.25, 2.2)
		return
	velocity = velocity.move_toward(Vector3.ZERO, 7.0 * delta)
	move_and_slide()
	global_position.y = _suelo(global_position)
	MundoVivo.inclinar(self, delta)
	if estado == "muerto":
		if velocity.length() < 0.05 and _caida["t"] > 0.6:
			_caida = {}
			velocity = Vector3.ZERO
		return
	if _caida["t"] > 1.8:
		_caida = {}
		velocity = Vector3.ZERO
		modelo.poner("quieto", 0.7)
		_t_gesto = 0.7
		_cambiar("pastar")
		_levantado()


func _levantado() -> void:
	asustar(_susto if _susto != Vector3.INF else global_position + global_basis.z)


# ---------------------------------------------------------------- las patas

func _ir(a: Vector3, rapidez: float) -> void:
	if corral.has_area():
		var r := corral.grow(-(_cuerpo.z + 0.3))
		a.x = clampf(a.x, r.position.x, r.end.x)
		a.z = clampf(a.z, r.position.y, r.end.y)
	_destino = a
	_rapidez = rapidez


func _parar() -> void:
	_destino = Vector3.INF
	_rapidez = 0.0


func _plano(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _encarar(p: Vector3) -> void:
	var h := p - global_position
	h.y = 0.0
	if h.length() > 0.05:
		_dir = h.normalized()


func _mover(delta: float) -> void:
	if _salto > 0.0:
		_seguir_salto(delta)
		return
	var quiero := 0.0
	if _destino != Vector3.INF:
		var hacia := _destino - global_position
		hacia.y = 0.0
		var queda := hacia.length()
		if queda > 0.25:
			quiero = _rapidez if queda > 1.2 else _rapidez * clampf(queda, 0.35, 1.0)
			_t_rumbo -= delta
			if _t_rumbo <= 0.0:
				_t_rumbo = 0.12
				_dir = _rumbo_libre(hacia / queda, clampf(quiero * 0.45, 0.9, 3.5) + _cuerpo.z)
				if _salto > 0.0:
					return
	# Girar: los grandes, despacio. Corriendo hacia un lado, primero se dobla el cuerpo
	var giro := atan2(-_dir.x, -_dir.z)
	var falta := wrapf(giro - rotation.y, -PI, PI)
	var gira := clampf(9.0 * pow(30.0 / maxf(float(datos.masa), 3.0), 0.25), 2.6, 12.0)
	var paso := clampf(falta, -gira * delta, gira * delta) * clampf(absf(falta) * 2.5, 0.15, 1.0)
	rotation.y += paso
	if quiero == 0.0 and absf(falta) < 0.03 and velocity.length_squared() < 0.0004:
		# Quieto y ya encarado: no hay nada que mover (pastando son casi todos)
		velocity = Vector3.ZERO
		_atascado = 0.0
		if _asentado:
			if _t_gesto <= 0.0 and estado != "dormir":
				_animar_quieto_o_andar(0.0)
			return
		_quieto_t += delta
		_asentado = _quieto_t > 1.0  # un segundo para terminar de inclinarse con el suelo
	else:
		_asentado = false
		_quieto_t = 0.0
	if quiero > 0.0:
		quiero *= clampf(1.25 - absf(falta) * 0.7, 0.15, 1.0)
	var frente := Vector3(-sin(rotation.y), 0, -cos(rotation.y))
	var meta := frente * quiero
	velocity = velocity.move_toward(meta, (16.0 if quiero > velocity.length() else 11.0) * delta)
	velocity.y = 0.0
	var antes := global_position
	if delta > 0.02:
		move_and_collide(velocity * delta)
	elif velocity.length() > 0.02:
		move_and_slide()
	global_position.y = _suelo(global_position)
	_sujetar_al_corral()
	var hecho := _plano(global_position).distance_to(_plano(antes)) / delta
	if quiero > 0.6 and hecho < quiero * 0.25:
		_atascado += delta
		if _atascado > 0.7:
			_atascado = 0.0
			_al_atascarse()
	else:
		_atascado = maxf(0.0, _atascado - delta)
	MundoVivo.inclinar(self, delta)
	if _t_gesto <= 0.0 and estado != "dormir":
		var visto := maxf(hecho, absf(paso / delta) * 0.12 if absf(falta) > 0.25 else 0.0)
		_animar_quieto_o_andar(visto)


func _animar_quieto_o_andar(rapidez: float) -> void:
	modelo.moverse(rapidez)


func _sujetar_al_corral() -> void:
	if not corral.has_area():
		return
	global_position.x = clampf(global_position.x, corral.position.x + _cuerpo.x, corral.end.x - _cuerpo.x)
	global_position.z = clampf(global_position.z, corral.position.y + _cuerpo.x, corral.end.y - _cuerpo.x)


func _al_atascarse() -> void:
	if estado == "pastar" or estado == "huir":
		_ir(global_position + _dir.rotated(Vector3.UP, _azar.randf_range(1.6, 4.6)) * 6.0, maxf(_rapidez, datos.anda))
	else:
		_dir = _dir.rotated(Vector3.UP, 1.4 if _azar.randf() < 0.5 else -1.4)
		_t_rumbo = 0.5


## La dirección más parecida a la que quiere por la que no se da contra nada.
func _rumbo_libre(d: Vector3, mira: float) -> Vector3:
	if _libre(d, mira):
		return d
	if especie in SALTAN and not corral.has_area() and _rapidez > 2.0 and _puede_saltar(d):
		_salto = 0.55
		_salto_dir = d
		_dir = d
		return d
	var lado := 1.0 if _dir.cross(d).y <= 0.0 else -1.0
	for g in [0.5, 1.0, 1.55, 2.2]:
		for s in [lado, -lado]:
			var v := d.rotated(Vector3.UP, g * s)
			if _libre(v, mira * (0.9 if g < 1.2 else 0.7)):
				return v
	return -d


func _libre(d: Vector3, mira: float) -> bool:
	var p := global_position + Vector3(0, minf(_cuerpo.y, 0.5), 0)
	var fin := p + d * mira
	fin.y = _suelo(fin) + minf(_cuerpo.y, 0.5)
	var rayo := PhysicsRayQueryParameters3D.create(p, fin, CHOCA, _no_estorban())
	if not get_world_3d().direct_space_state.intersect_ray(rayo).is_empty():
		return false
	var mg = mundo.mundo_grande
	return mg == null or mg.hondura_lago(fin.x, fin.z) < 0.35


func _no_estorban() -> Array[RID]:
	var fuera: Array[RID] = [get_rid()]
	if is_instance_valid(presa) and presa is CollisionObject3D:
		fuera.append(presa.get_rid())
	return fuera


func _puede_saltar(d: Vector3) -> bool:
	var p := global_position + Vector3(0, 1.35, 0)
	var rayo := PhysicsRayQueryParameters3D.create(p, p + d * 2.9, CHOCA, _no_estorban())
	var esp := get_world_3d().direct_space_state
	if not esp.intersect_ray(rayo).is_empty():
		return false
	var cae := global_position + d * 2.7
	cae.y = _suelo(cae) + 1.3
	rayo = PhysicsRayQueryParameters3D.create(cae, cae - Vector3(0, 1.1, 0), CHOCA, _no_estorban())
	return esp.intersect_ray(rayo).is_empty()


func _seguir_salto(delta: float) -> void:
	_salto -= delta
	var k := 1.0 - clampf(_salto / 0.55, 0.0, 1.0)
	global_position += _salto_dir * delta * 4.9
	global_position.y = _suelo(global_position) + sin(k * PI) * 0.95
	rotation.y = lerp_angle(rotation.y, atan2(-_salto_dir.x, -_salto_dir.z), 1.0 - exp(-14.0 * delta))
	rotation.x = cos(k * PI) * 0.45
	modelo.poner("correr", 0.1, 0.7)
	if _salto <= 0.0:
		rotation.x = 0.0
		velocity = _salto_dir * 4.5
		global_position.y = _suelo(global_position)


# ---------------------------------------------------------------- volar (cuervos)

func levantar_vuelo(de_quien: Vector3) -> void:
	if estado == "volar":
		return
	_cambiar("volar")
	var lejos := global_position - de_quien
	lejos.y = 0.0
	_dir = lejos.normalized().rotated(Vector3.UP, _azar.randf_range(-0.6, 0.6)) if lejos.length() > 0.1 else -global_basis.z
	modelo.poner("aletear", 0.08, _azar.randf_range(1.0, 1.25))
	if _azar.randf() < 0.55:
		_hablar(0, 0.0, 45.0)
	SonidoVivo.emitir("pajaros/aleteo", global_position + Vector3.UP * 0.4, &"Bichos", -2.0, _azar.randf_range(0.85, 1.1), 24.0)


func _volar(delta: float) -> void:
	_t_estado += delta
	var sube := 3.4 if _t_estado < 3.0 else (0.5 if _t_estado < 9.0 else 1.4)
	_alto_vuelo += sube * delta
	var rapidez := lerpf(2.5, 8.5, clampf(_t_estado / 1.6, 0.0, 1.0))
	_dir = _dir.rotated(Vector3.UP, sin(_t_estado * 0.6 + float(get_instance_id() % 7)) * delta * 0.35)
	rotation.y = lerp_angle(rotation.y, atan2(-_dir.x, -_dir.z), 1.0 - exp(-6.0 * delta))
	rotation.x = lerpf(rotation.x, 0.35 if _t_estado < 3.0 else 0.05, delta * 3.0)
	global_position += Vector3(_dir.x * rapidez, 0, _dir.z * rapidez) * delta
	global_position.y = _suelo(global_position) + _alto_vuelo
	if _t_estado > 1.2:
		modelo.poner("planear" if fmod(_t_estado + float(get_instance_id() % 5), 4.0) > 2.9 else "volar", 0.3)
	if _t_estado > 16.0:
		ha_muerto.emit(self)  # (se fue: el módulo lo quita)
		queue_free()


# ---------------------------------------------------------------- gestos y voz

func _gesto(cual: String, vel := 1.0) -> float:
	var d := modelo.gesto(cual, 0.1, vel)
	_t_gesto = d
	if red_id > 0:
		Red.extra.animales.gesto(self, cual, vel)
	return d


func _tono() -> float:
	return (1.35 if datos.voz == "perro_chico" else 1.0) * (0.8 if infectado else 1.0) * _azar.randf_range(0.94, 1.06)


## cual: 0 tranquilo, 1 enfadado, 2 dolor o susto
func _hablar(cual: int, db: float, alcance: float) -> void:
	var nombre: String = VOCES[datos.voz][cual]
	if infectado:
		nombre = "infectado_ataque" if cual > 0 else "infectado_grunido"
	if red_id > 0:
		Red.extra.animales.voz(self, cual, db, alcance)
	if nombre != "":
		SonidoVivo.emitir("animales/" + nombre, global_position + Vector3(0, _cuerpo.y, 0), &"Bichos", db, _tono(), alcance)


# ---------------------------------------------------------------- la tecla E

func texto_accion() -> String:
	var n := String(datos.nombre).to_lower()
	if estado == "muerto":
		return "Butcher %s" % n
	if especie == "vaca" and ordenada != mundo.reloj.dia:
		return "Milk cow"
	return "Pat %s" % n


func usar(_m: Node) -> void:
	if estado == "muerto":
		var seg := clampf(2.5 + float(datos.masa) * 0.012, 3.0, 8.0)
		mundo.empezar_tarea(self, "BUTCHERING THE %s" % String(datos.nombre).to_upper(), seg, _faenar)
		mundo.tarea["gesto"] = func():
			_mano(0.9)
			SonidoVivo.emitir("animales/mordida", global_position + Vector3.UP * 0.2, &"Bichos", -8.0, 0.7, 14.0)
			_sangre(global_position)
		return
	if estado in ["huir", "caido"]:
		return
	_parar()
	_veces = 24
	_cambiar("pastar")
	if especie == "vaca" and ordenada != mundo.reloj.dia:
		_t_gesto = 5.0
		modelo.poner("quieto", 0.3)
		mundo.empezar_tarea(self, "MILKING FOR THE COLLECTIVE", 4.0, _ordenar)
		mundo.tarea["gesto"] = func():
			_veces = 24
			_mano(0.9)
			SonidoVivo.emitir("animales/ordenar", global_position + Vector3.UP * 0.5, &"Bichos", -2.0, 1.0, 14.0)
		return
	_mano(1.6)
	_hablar(0, -2.0, 22.0)
	modelo.gestos.mira = mundo.jugador.global_position + Vector3(0, 1.4, 0)
	_t_gesto = 1.6
	modelo.poner("quieto", 0.3)


## (para no soltar la tarea junto a un animal largo)
func distancia_a(p: Vector3) -> float:
	return distancia_uso(p)


func distancia_uso(p: Vector3) -> float:
	return maxf(0.0, _plano(p).distance_to(_plano(global_position)) - _cuerpo.z * 0.6)


func _ordenar() -> void:
	ordenada = mundo.reloj.dia
	_dar("leche", 1)
	_hablar(0, 0.0, 24.0)


func _faenar() -> void:
	if _repartido:   # en compañía, otro acabó antes
		return
	_repartido = true
	for k in datos.da:
		_dar(k, datos.da[k])
	if datos.da.is_empty():  # rata, gato, cuervo...: que se entienda que no hay nada que sacar
		mundo.mostrar_mensaje("Skin and bones. Not even the canteen would serve this", 2.5)
	for i in 3:
		_sangre(global_position)
	remove_from_group("interactuables")
	Reparto.borrar(self)


func _dar(tipo: String, cuantos: int) -> void:
	var metidos: int = mundo.recoger(tipo, cuantos)
	if metidos < cuantos:
		mundo._crear_objeto(tipo, global_position, cuantos - metidos)
	if metidos > 0:
		mundo.mostrar_mensaje("+%d %s" % [metidos, mundo.OBJETOS[tipo]["nombre"]], 2.0, "botin")


func _mano(seg: float) -> void:
	mundo.jugador.gesto_abajo = estado == "muerto" or especie == "vaca" and _t_gesto > 3.0 or float(datos.alto) < 0.9
	mundo.jugador.gesto_mano = seg

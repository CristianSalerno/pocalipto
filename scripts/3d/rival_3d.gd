extends "res://scripts/3d/enemigo_3d.gd"
## RIVAL (PS-04): una persona de un grupo rival (ver datos/grupos_rivales.gd).
## Es como un infectado (se le pega, se le atropella, tus aliados pelean contra él...),
## pero es una persona: lleva la ropa de su grupo, un pañuelo que le tapa la cara y un bate.
## Va más rápido que un infectado, ve de más lejos y pega algo más fuerte.
##
## Hay dos clases:
##   - GUARDIA: vigila el campamento de su grupo. Si entras en su territorio te mira y te avisa.
##     Si no te vas, o si le pegas, todo el grupo va a por ti.
##     Cuando te alejas mucho, vuelven a su sitio.
##   - ASALTANTE: viene a asaltar tu base. Va hacia tu casa rompiendo lo que haya en medio
##     (como la horda de infectados) y pelea contigo y con tus aliados. Si pasa un rato en tu
##     base y nadie le planta cara, se retira (y se lleva algo de tu casa... de momento, nada).
## Al morir suelta lo que lleva encima.

const MODELO := "res://assets/personaje/personaje.glb"
const VISTA_AVISO := 24.0  # metros a los que te ve (y te avisa) dentro de su territorio
const SEGUNDOS_EN_TU_BASE := 100.0  # después, si no pelea con nadie, se retira
const VELOCIDAD_RIVAL := 3.8  # persiguiendo (tú andas a 2,5 y corres a 5)

var territorio: Node3D  # su territorio (scripts/3d/territorio_3d.gd)
var datos_grupo := {}  # sus datos de datos/grupos_rivales.gd
var asaltante := false  # viene a asaltar tu base
var tiempo_en_base := 0.0
var animacion: AnimationPlayer
var _arma_mano: Node3D = null  # el bate o la barra (personajes nuevos)
var _golpeando := 0.0
var _postura: RefCounted = null  # espalda, cabeza y brazo libre al andar (scripts/3d/postura_natural.gd)
var _pos_antes := Vector3.INF


func _ready() -> void:
	super._ready()
	add_to_group("rivales")
	salud = datos_grupo.get("salud", 110.0)
	dano_golpe = datos_grupo.get("dano", 12.0)
	velocidad_perseguir = VELOCIDAD_RIVAL


## ¿Va a por ti? (los guardias que solo vigilan, no: tus aliados y los demás no les atacan)
func es_amenaza() -> bool:
	return asaltante or territorio == null or territorio.hostil or estado in ["perseguir", "atacar"]


func nombre_grupo() -> String:
	return datos_grupo.get("nombre", "The rivals")


# ---------------------------------------------------------------- qué hace

func _physics_process(delta: float) -> void:
	if jugador == null or mundo == null or cargado_por != null:
		return
	_golpeando -= delta
	if remoto:
		_seguir_red(delta)  # (invitado) lo mueve el anfitrión
		return
	if estado == "retirada":
		_retirarse(delta)
		return
	if not asaltante and is_instance_valid(territorio) and not territorio.hostil:
		if Red.activa():
			_espera_objetivo -= delta
			if _espera_objetivo <= 0.0 or not is_instance_valid(jugador):
				_espera_objetivo = 0.5
				_elegir_objetivo()
		_patrullar(delta)
		return
	super._physics_process(delta)
	if asaltante:
		_en_tu_base(delta)


## Guardia tranquilo: pasea por el campamento. Si estás dentro del territorio y cerca, se para a mirarte.
func _patrullar(delta: float) -> void:
	espera_golpe = maxf(0.0, espera_golpe - delta)
	espera_ruta -= delta
	var velocidad := 0.0
	var p: Vector3 = jugador.global_position
	if territorio.dentro(p) and _plano(global_position).distance_to(_plano(p)) < VISTA_AVISO:
		estado = "avisar"
		ruta.clear()
		_mirar_hacia(p - global_position, delta, 6.0)
	else:
		if estado != "deambular":
			estado = "deambular"
			pausa = 1.0
		velocidad = VELOCIDAD_PASEO
		if _llego():
			pausa -= delta
			velocidad = 0.0
			if pausa <= 0.0:
				pausa = randf_range(2.5, 6.0)
				_ir_a(origen + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)), true)
	_moverse(velocidad, delta)
	_animar(delta)


## Asaltante: cuando llega a tu base se queda rondando; si pasa mucho rato sin pelear, se va.
func _en_tu_base(delta: float) -> void:
	if estado == "deambular" and _plano(global_position).distance_to(_plano(mundo.refugio)) < 16.0:
		tiempo_en_base += delta
		if tiempo_en_base > SEGUNDOS_EN_TU_BASE:
			retirarse()


func retirarse() -> void:
	estado = "retirada"
	ruta.clear()
	var casa: Vector3 = territorio.global_position if is_instance_valid(territorio) else origen
	objetivo = global_position + (casa - global_position).normalized() * 200.0
	objetivo.y = 0.0


func _retirarse(delta: float) -> void:
	espera_ruta -= delta
	if _llego() or espera_ruta <= 0.0:
		_ir_a(objetivo, true)
	_moverse(VELOCIDAD_INVESTIGAR, delta)
	_animar(delta)
	# Cuando ya no le ves (lejos de ti), se ha ido a su campamento
	if _plano(global_position).distance_to(_plano(Red.jugador_cercano(global_position).global_position)) > 60.0:
		remove_from_group("enemigos")
		remove_from_group("rivales")
		queue_free()


## Guardia: el grupo se ha enfadado contigo. Va a por ti.
func atacar() -> void:
	if estado in ["perseguir", "atacar", "romper"] or salud <= 0.0:
		return
	if Red.activa():
		_elegir_objetivo()
	estado = "perseguir"
	tiempo_sin_ver = 0.0
	_ir_a(jugador.global_position, true)


## Guardia: te has ido lejos. Vuelve a su sitio del campamento.
func volver_a_su_sitio() -> void:
	if salud <= 0.0:
		return
	estado = "deambular"
	obstaculo = null
	pausa = 0.0
	_ir_a(origen, true)


func recibir_golpe(dano: float, desde: Vector3) -> void:
	super.recibir_golpe(dano, desde)
	# Si le pegas a uno, todo su grupo va a por ti
	if not remoto and salud > 0.0 and is_instance_valid(territorio) and not territorio.hostil and not asaltante:
		territorio.ponerse_hostil()


func morir() -> void:
	super.morir()
	remove_from_group("rivales")
	if is_instance_valid(_arma_mano):  # el bate cae tendido junto al brazo (antes quedaba apuntando al cielo)
		create_tween().tween_property(_arma_mano, "quaternion", Quaternion(Vector3.UP, Vector3(0.12, -1.0, -0.04).normalized()), 0.5)
	if animacion:
		animacion.play("Quieto", 0.2)
	if remoto:
		return  # (invitado) el botín y las bajas del grupo los lleva el anfitrión
	if mundo.modulo("botin") == null or not mundo.modulo("botin").activo():  # si no, lo lleva encima: se revisa el cuerpo
		_soltar_botin()
	if is_instance_valid(territorio):
		territorio.baja(self)


func _soltar_botin() -> void:
	var dejado := 0
	for entrada in datos_grupo.get("botin", []) + BotinArmas.LISTAS["rival"]:
		if randf() < entrada[1] and not entrada[0] in Botin.ESCONDIDAS:
			var donde := global_position + Vector3(randf_range(-0.5, 0.5), 0.05, randf_range(-0.5, 0.5))
			mundo._crear_objeto(entrada[0], donde, randi_range(entrada[2], entrada[3]))
			dejado += 1
	if dejado == 0:
		mundo._crear_objeto("t", global_position + Vector3(0.3, 0.05, 0), 1)  # al menos su pañuelo


# ---------------------------------------------------------------- golpes

func _golpear() -> void:
	espera_golpe = ESPERA_GOLPE
	_animar_golpe()
	Red.extra.rivales.golpe(red_id)
	if jugador != mundo.jugador and jugador.get("peer") != null:
		Red.herir(jugador.peer, dano_golpe, global_position, 0.0, "golpe")  # a un invitado
		return
	mundo.jugador_herido(dano_golpe, global_position, "golpe")


func _golpear_obstaculo() -> void:
	espera_golpe = ESPERA_GOLPE_OBRA
	_animar_golpe()
	Red.extra.rivales.golpe(red_id)
	obstaculo.recibir_dano(DANO_OBRA * 1.2)  # con el bate rompen algo más deprisa


func _animar_golpe() -> void:
	_golpeando = 0.7
	if animacion and animacion.has_animation("Golpear"):
		animacion.stop()
		animacion.play("Golpear", 0.08)
		animacion.speed_scale = 1.4


# ---------------------------------------------------------------- aspecto

func _animar(delta: float) -> void:
	if _rig.has("personaje"):
		_animar_articulado(delta)
		return
	if animacion == null:
		return
	if _golpeando > 0.0:
		return  # dejando que acabe el golpe
	var real := _plano(velocity).length()
	var quiero := "Quieto"
	if real > 2.6:
		quiero = "Correr"
	elif real > 0.3:
		quiero = "Andar"
	if animacion.current_animation != quiero:
		animacion.play(quiero, 0.25)
	animacion.speed_scale = clampf(real / (3.6 if quiero == "Correr" else 1.3), 0.6, 1.6) if quiero != "Quieto" else 1.0


## Personajes nuevos: camina y corre como los supervivientes, y golpea con el bate de arriba a delante.
func _animar_articulado(delta: float) -> void:
	if _zancada == null:
		_zancada = load("res://scripts/3d/zancada.gd").new()
		_zancada.medir(_rig)
		_postura = load("res://scripts/3d/postura_natural.gd").new()
		_postura.estilo(str(semilla_ropa))
	var movido := global_position - _pos_antes if _pos_antes != Vector3.INF else Vector3.ZERO
	_pos_antes = global_position
	movido.y = 0.0
	if movido.length() > 1.0:
		movido = Vector3.ZERO  # (teletransporte)
	var delante := -modelo.global_basis.z
	delante.y = 0.0
	var real := movido.length() / maxf(delta, 0.001)
	var corre := _plano(velocity).length() > 2.5
	var paso := clampf(real / 1.4, 0.0, 1.0) * (1.3 if corre else 1.0)
	var como := "correr" if corre else ("andar" if real > 0.1 else "parado")
	var vaiven: float = _zancada.animar(delta, movido.dot(delante.normalized()), real, real / (5.0 if corre else 2.5), como, modelo) * 0.55 * minf(paso, 1.0)
	var k := 1.0 - exp(-14.0 * delta)
	var natural := Fisica.on("andar_natural")
	if natural:
		_postura.calcular(_zancada, delta, _zancada.amplitud * minf(paso, 1.0), corre)
		_postura.poner(_rig, k, false)
	else:
		_postura.quitar(_rig)
		tronco.rotation.x = lerpf(tronco.rotation.x, -0.18 if corre else 0.0, k)
		hombros[0].rotation.x = lerpf(hombros[0].rotation.x, -vaiven * 0.8, k)
		codos[0].rotation.x = lerpf(codos[0].rotation.x, 0.25 + (0.6 if corre else 0.15) * paso, k)
	# El brazo del bate se mueve menos: pesa. Al avisarte lo levanta
	var hombro := vaiven * 0.4
	var codo := 0.35 + (0.5 if corre else 0.1) * paso
	var giro: float = _postura.tronco.y if natural and _golpeando <= 0.0 else 0.0
	if estado == "avisar":
		hombro = 0.35
		codo = 1.5 + sin(Time.get_ticks_msec() * 0.005) * 0.12
	if _golpeando > 0.0:
		var t := 1.0 - _golpeando / 0.7
		# sube despacio, baja de golpe y se recoge
		var alto := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.42, 0.6, t))
		hombro = 0.7 + 1.9 * alto
		codo = 0.2 + 1.3 * alto
		giro = -0.35 * alto + 0.4 * smoothstep(0.42, 0.6, t) * (1.0 - smoothstep(0.75, 1.0, t))
		k = 1.0 - exp(-30.0 * delta)
	hombros[1].rotation.x = lerpf(hombros[1].rotation.x, hombro, k)
	codos[1].rotation.x = lerpf(codos[1].rotation.x, codo, k)
	tronco.rotation.y = lerpf(tronco.rotation.y, giro, k)


## Son personas con un bate en la mano: no se cuelgan de los coches.
func _intentar_trepar(_delta: float) -> bool:
	return false


## Personajes nuevos: una persona cualquiera con los colores de su grupo.
func _construir_nuevo(panuelo: Color) -> void:
	semilla_ropa = semilla_aspecto if semilla_aspecto != 0 else randi()
	_rig = PersonajeBarato.construir(modelo, Personajes.receta_rival(semilla_ropa, datos_grupo), 2)
	cadera = _rig["cadera"]
	tronco = _rig["tronco"]
	cabeza = _rig["cabeza"]
	muslos = [_rig["muslo_izq"], _rig["muslo_der"]]
	rodillas = [_rig["rodilla_izq"], _rig["rodilla_der"]]
	hombros = [_rig["hombro_izq"], _rig["hombro_der"]]
	codos = [_rig["codo_izq"], _rig["codo_der"]]
	PanueloRival.poner(_rig, panuelo, 2)
	var cuerpo: CuerpoPersonaje = _rig["personaje"].cuerpo
	var antebrazo: Vector3 = cuerpo.art["MunecaDer"] - cuerpo.art["CodoDer"]
	var arma := Node3D.new()
	codos[1].add_child(arma)
	arma.transform = Transform3D(Basis(Quaternion(Vector3.UP, Vector3(0.0, -0.75, -0.65).normalized())),
		antebrazo + antebrazo.normalized() * 0.128 * cuerpo.escala_brazo + Vector3(0, 0, -0.012))
	_poner_arma(arma, PanueloRival.material(panuelo))
	_arma_mano = arma


## El muñeco: el mismo modelo que las personas, con la ropa de su grupo,
## un pañuelo que le tapa la cara y un bate (o una barra de hierro) en la mano.
func _construir() -> void:
	modelo = Node3D.new()
	modelo.rotation.y = mirando
	add_child(modelo)
	var ropa: Color = datos_grupo.get("ropa", Color(0.2, 0.2, 0.2))
	var pantalon: Color = datos_grupo.get("pantalon", Color(0.2, 0.2, 0.2))
	var panuelo: Color = datos_grupo.get("panuelo", Color(0.6, 0.1, 0.1))
	if Personajes.nuevos():
		_construir_nuevo(panuelo)
	elif ResourceLoader.exists(MODELO):
		var pj: Node3D = load(MODELO).instantiate()
		pj.rotation.y = PI  # el modelo mira hacia +Z y el juego hacia -Z
		modelo.add_child(pj)
		var quitar := ["Dibujo", "Montura", "Montura_001", "Puente", "Patilla", "Patilla_001", "Lateral", "Lateral_001", "Esfera"]
		for n in pj.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			mi.layers = 2
			mi.extra_cull_margin = 1.0
			if str(mi.name) in quitar:
				mi.visible = false
				continue
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
				if m == null or not m.resource_name in ["Camiseta", "Pantalon", "PantalonLiso"]:
					continue
				m = m.duplicate()
				if m.resource_name in ["Camiseta", "Pantalon"]:
					m.vertex_color_use_as_albedo = true
					m.vertex_color_is_srgb = false
				m.albedo_color = ropa if m.resource_name == "Camiseta" else pantalon
				mi.set_surface_override_material(i, m)
		var reproductores := pj.find_children("*", "AnimationPlayer", true, false)
		if not reproductores.is_empty():
			animacion = reproductores[0]
			for nombre_anim in ["Andar", "Correr", "Quieto"]:
				if animacion.has_animation(nombre_anim):
					animacion.get_animation(nombre_anim).loop_mode = Animation.LOOP_LINEAR
			animacion.play("Quieto")
			animacion.seek(randf() * 1.0)
		var esqueletos := pj.find_children("*", "Skeleton3D", true, false)
		if not esqueletos.is_empty():
			_equipar(esqueletos[0], panuelo)


## Pañuelo en la cara y bate en la mano derecha (van pegados a los huesos y se mueven con ellos).
## Las medidas están en metros, con el muñeco de pie mirando hacia +Z (como en Blender).
func _equipar(esqueleto: Skeleton3D, color_panuelo: Color) -> void:
	var tela := StandardMaterial3D.new()
	tela.albedo_color = color_panuelo
	tela.roughness = 0.95
	var cabeza := esqueleto.find_bone("Cabeza")
	if cabeza >= 0:
		var en_cabeza := BoneAttachment3D.new()
		en_cabeza.bone_name = "Cabeza"
		esqueleto.add_child(en_cabeza)
		var resto := esqueleto.get_bone_global_rest(cabeza)
		# Pañuelo: tapa la boca y la nariz, con el nudo en la nuca
		var pieza := Node3D.new()
		en_cabeza.add_child(pieza)
		pieza.transform = resto.affine_inverse() * Transform3D(Basis(), Vector3(0, 1.635, 0.025))
		var banda := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.15
		cil.bottom_radius = 0.14
		cil.height = 0.11
		cil.radial_segments = 16
		cil.rings = 1
		banda.mesh = cil
		banda.material_override = tela
		banda.scale = Vector3(1.0, 1.0, 1.06)
		pieza.add_child(banda)
		var pico := MeshInstance3D.new()  # la punta del pañuelo que cuelga por delante
		var pr := PrismMesh.new()
		pr.size = Vector3(0.2, 0.12, 0.02)
		pico.mesh = pr
		pico.material_override = tela
		pico.position = Vector3(0, -0.1, 0.135)
		pico.rotation = Vector3(-0.25, 0, PI)
		pieza.add_child(pico)
		var nudo := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.03
		es.height = 0.05
		nudo.mesh = es
		nudo.material_override = tela
		nudo.position = Vector3(0, 0.01, -0.15)
		pieza.add_child(nudo)
	var mano := esqueleto.find_bone("Mano.R")
	if mano >= 0:
		var en_mano := BoneAttachment3D.new()
		en_mano.bone_name = "Mano.R"
		esqueleto.add_child(en_mano)
		var resto := esqueleto.get_bone_global_rest(mano)
		var arma := Node3D.new()
		en_mano.add_child(arma)
		# Agarrado por el mango, apuntando hacia delante y un poco hacia abajo
		var hacia := Vector3(0.0, -0.75, 0.65).normalized()
		var giro := Basis(Quaternion(Vector3.UP, hacia))
		arma.transform = resto.affine_inverse() * Transform3D(giro, resto.origin + Vector3(0, -0.06, 0.02))
		_poner_arma(arma, tela)


## El bate (o la barra de hierro de los carroñeros), con el mango en el origen y la punta hacia +Y.
func _poner_arma(arma: Node3D, tela: Material) -> void:
	var es_barra: bool = datos_grupo.get("id", "") == "carroneros"
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.33, 0.32) if es_barra else Color(0.55, 0.38, 0.2)
	material.metallic = 0.6 if es_barra else 0.0
	material.roughness = 0.5 if es_barra else 0.75
	var palo := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.022 if es_barra else 0.042  # el bate es más gordo por la punta
	c.bottom_radius = 0.022 if es_barra else 0.02
	c.height = 0.78
	c.radial_segments = 10
	c.rings = 1
	palo.mesh = c
	palo.material_override = material
	palo.position = Vector3(0, 0.3, 0)
	arma.add_child(palo)
	if not es_barra:  # cinta en el mango
		var cinta := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = 0.024
		cc.bottom_radius = 0.024
		cc.height = 0.16
		cc.radial_segments = 10
		cc.rings = 1
		cinta.mesh = cc
		cinta.material_override = tela
		cinta.position = Vector3(0, 0.02, 0)
		arma.add_child(cinta)

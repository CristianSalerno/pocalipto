class_name ModeloAnimal
extends Node3D
## EL CUERPO DE UN ANIMAL: carga su modelo (assets/animales), le pone el pelaje, mueve las animaciones sin que
## patinen las patas y le da vida por encima: mira cosas, mueve la cola y las orejas, jadea, abre la boca al
## ladrar, parpadea y respira. No sabe nada del juego: quien lo usa (animal_3d.gd, perro...) le dice qué hacer.

const DATOS := preload("res://datos/animales.gd")
const SHADER_PELO := preload("res://shaders/pelaje.gdshader")
const SHADER_DURO := preload("res://shaders/animal_duro.gdshader")
const GESTOS := preload("res://scripts/3d/animales/gestos_animal.gd")
const EN_BUCLE := ["quieto", "andar", "trotar", "correr", "comer", "echado", "dormir", "sentado", "volar", "planear", "aletear", "panza"]
const CAPAS := [0, 4, 9]  # capas de pelo lejos / medio / cerca
const CAPAS_LANA := [0, 5, 10]

static var _medidas := {}
static var _materiales := {}

var especie := ""
var medidas := {}
var datos := {}
var anim: AnimationPlayer
var esqueleto: Skeleton3D
var malla: MeshInstance3D
var gestos: SkeletonModifier3D
var infectado := false
var actual := ""
var _clave := ""
var _nivel := -1
var _espera := 0.0
var _golpe := 0.0
var _escala_vel := 1.0


static func medidas_de(modelo: String) -> Dictionary:
	if _medidas.is_empty():
		_medidas = JSON.parse_string(FileAccess.get_file_as_string("res://assets/animales/medidas.json"))
	return _medidas.get(modelo, {})


func preparar(p_especie: String, pelaje := 0, p_infectado := false, semilla := 0) -> void:
	especie = p_especie
	infectado = p_infectado
	datos = DATOS.LISTA[especie]
	medidas = medidas_de(datos.modelo)
	var raiz: Node3D = load("res://assets/animales/%s.glb" % datos.modelo).instantiate()
	add_child(raiz)
	anim = raiz.find_children("*", "AnimationPlayer", true, false)[0]
	esqueleto = raiz.find_children("*", "Skeleton3D", true, false)[0]
	malla = raiz.find_children("*", "MeshInstance3D", true, false)[0]
	for n in anim.get_animation_list():
		anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR if n in EN_BUCLE else Animation.LOOP_NONE
	var pelajes: Array = DATOS.PELAJES[especie]
	pelaje = posmod(pelaje, pelajes.size())
	_clave = "%s_%d_%d" % [especie, pelaje, int(infectado)]
	if not _materiales.has(_clave):
		_materiales[_clave] = _crear_materiales(pelajes[pelaje], semilla)
	_poner_nivel(0)
	malla.extra_cull_margin = 0.5
	malla.visibility_range_end = 45.0 + float(medidas.alto) * 90.0
	gestos = SkeletonModifier3D.new()
	gestos.set_script(GESTOS)
	gestos.preparar(self)
	esqueleto.add_child(gestos)
	for hueso in datos.get("adornos", {}):
		var sujeta := BoneAttachment3D.new()
		sujeta.bone_name = hueso
		esqueleto.add_child(sujeta)
		var o: Node3D = load("res://scripts/3d/aldea_gestos.gd").objeto(datos["adornos"][hueso])
		o.transform = esqueleto.get_bone_global_rest(esqueleto.find_bone(hueso)).affine_inverse()
		sujeta.add_child(o)
	poner("quieto", 0.0)
	anim.seek(randf() * 2.0)


## [lejos, medio, cerca] y el de los ojos, cuernos... Se comparten entre todos los del mismo pelaje.
func _crear_materiales(p: Array, semilla: int) -> Dictionary:
	var lana := especie == "oveja"
	var niveles := []
	for cuantas: int in (CAPAS_LANA if lana else CAPAS):
		if float(datos.pelo) <= 0.0:
			cuantas = 0
		elif float(datos.pelo) < 0.01:
			cuantas = mini(cuantas, 5)
		var primero: ShaderMaterial = null
		var ultimo: ShaderMaterial = null
		for i in cuantas + 1:
			var m := ShaderMaterial.new()
			m.shader = SHADER_PELO
			m.set_shader_parameter("dorso", Vector3(p[1].r, p[1].g, p[1].b))
			m.set_shader_parameter("base", Vector3(p[2].r, p[2].g, p[2].b))
			m.set_shader_parameter("claro", Vector3(p[3].r, p[3].g, p[3].b))
			m.set_shader_parameter("mancha", Vector3(p[4].r, p[4].g, p[4].b))
			m.set_shader_parameter("manchas", p[5])
			m.set_shader_parameter("manchas_escala", p[6])
			m.set_shader_parameter("semilla", float(semilla % 50) * 1.37)
			m.set_shader_parameter("largo", datos.pelo if cuantas > 0 else 0.0)
			m.set_shader_parameter("lana", 1.0 if lana else 0.0)
			m.set_shader_parameter("pelos", clampf(7.0 / maxf(float(datos.pelo), 0.004), 130.0, 380.0))
			m.set_shader_parameter("infeccion", 1.0 if infectado else 0.0)
			m.set_shader_parameter("sucio", 0.65 if infectado else (0.45 if especie in ["cerdo", "oveja", "jabali"] else 0.28))
			var h: Array = medidas.get("hocico", [0, 0, 0])
			m.set_shader_parameter("cara", Vector4(h[0], h[2], -h[1], (0.30 if lana else 0.44) * float(medidas.alto)))
			m.set_shader_parameter("capa", float(i) / cuantas if cuantas > 0 else 0.0)
			if ultimo == null:
				primero = m
			else:
				ultimo.next_pass = m
			ultimo = m
		niveles.append(primero)
	var duro := ShaderMaterial.new()
	duro.shader = SHADER_DURO
	duro.set_shader_parameter("infeccion", 1.0 if infectado else 0.0)
	return {"pelo": niveles, "duro": duro}


func _poner_nivel(n: int) -> void:
	if n == _nivel:
		return
	_nivel = n
	var m: Dictionary = _materiales[_clave]
	for i in malla.mesh.get_surface_count():
		var nombre := ""
		var orig := malla.mesh.surface_get_material(i)
		if orig:
			nombre = orig.resource_name
		malla.set_surface_override_material(i, m.duro if nombre.begins_with("duro") else m.pelo[n])


func _process(delta: float) -> void:
	if _golpe > 0.0:
		_golpe = maxf(0.0, _golpe - delta * 6.0)
		malla.set_instance_shader_parameter("golpe", _golpe)
	_espera -= delta
	if _espera <= 0.0:
		_espera = randf_range(0.3, 0.5)
		var cam := get_viewport().get_camera_3d()
		if cam:
			var d := cam.global_position.distance_to(global_position) * cam.fov / 60.0
			var talla := clampf(float(medidas.alto), 0.3, 1.0) + 0.35
			_poner_nivel(2 if d < 5.5 * talla else (1 if d < 14.0 * talla else 0))
			anim.active = d < malla.visibility_range_end + 5.0
			gestos.active = d < 30.0


func rojo() -> void:
	_golpe = 1.0


func mojar(cuanto: float) -> void:
	malla.set_instance_shader_parameter("mojado", cuanto)


func herir(cuanto: float) -> void:
	malla.set_instance_shader_parameter("herida", cuanto)


## Pone una animación (si ya está puesta, no la reinicia).
func poner(nombre: String, mezcla := 0.22, velocidad := 1.0) -> void:
	if not anim.has_animation(nombre):
		nombre = {"trotar": "correr", "sentado": "echado", "sentarse": "echarse", "mugir": "ladrar", "ladrar": "mugir", "echado": "dormir"}.get(nombre, "quieto")
		if not anim.has_animation(nombre):
			nombre = "quieto"
	anim.speed_scale = velocidad
	if actual == nombre and (anim.is_playing() or not nombre in EN_BUCLE):
		return
	actual = nombre
	anim.play(nombre, mezcla)


## Vuelve a lanzar un gesto aunque sea el mismo (morder otra vez, ladrar otra vez).
func gesto(nombre: String, mezcla := 0.1, velocidad := 1.0) -> float:
	actual = ""
	anim.stop(true)
	poner(nombre, mezcla, velocidad)
	return dura(nombre) / velocidad


func dura(nombre: String) -> float:
	return anim.get_animation(nombre).length if anim.has_animation(nombre) else 0.5


## Animación según la rapidez de verdad (m/s): cada paso avanza lo que avanza el animal.
func moverse(rapidez: float) -> void:
	if rapidez < 0.08:
		poner("quieto", 0.25)
		return
	var av: Dictionary = medidas.avance
	var alto: float = medidas.alto
	var cual := "andar"
	var mejor := 99.0
	for n in ["andar", "trotar", "correr"]:
		if not av.has(n) or not anim.has_animation(n):
			continue
		var propia: float = float(av[n]) * alto / dura(n)
		var lejos := absf(log(rapidez / propia)) - (0.15 if actual == n else 0.0)
		if lejos < mejor:
			mejor = lejos
			cual = n
			_escala_vel = clampf(rapidez / propia, 0.45, 2.6)
	poner(cual, 0.2, _escala_vel)


## Punta del hocico en el mundo (para comer de la mano, morder, sangre...).
func hocico() -> Vector3:
	var h: int = esqueleto.find_bone("cabeza")
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(h) * (Vector3(0, 0.35, 0) * float(medidas.alto) * 0.6)


func hueso(nombre: String) -> Transform3D:
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(esqueleto.find_bone(nombre))

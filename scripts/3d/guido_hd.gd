extends Node3D
## GUIDO NUEVO (alta calidad, 19/12/2026): el modelo de las rondas de fidelidad (Blender por código,
## ver _referencias/blender/guido_hd/) en lugar de las piezas de caricatura.
##
## Cómo se mueve: el juego sigue animando las mismas articulaciones de siempre (Cadera, Tronco, Pecho,
## Cabeza, Muslo/Rodilla/Hombro/Codo Izq/Der, ver guido_caricatura.gd y jugador_3d.gd). Este nodo copia
## cada fotograma la postura de cada articulación al hueso del mismo nombre del esqueleto del modelo.
## Así todas las posturas (caminar, correr, rodar, bici, coche, apuntar, pala...) valen sin tocarlas.
##
## Qué respeta de "Crear personaje": colores (piel, pelo, camiseta, short, zapatillas), gafas, bigote o
## nada, estampa, mochila, complexión (formas "Delgado" y "Fuerte" del modelo) y altura. Si eliges algo que el modelo nuevo todavía no tiene
## (cuerpo de mujer, otro peinado, barba o perilla), se usa el muñeco de caricatura de antes.
## Se prende y apaga en el menú de desarrollo (F2): "Guido: new 3D model".

const ESCENA := preload("res://assets/personaje/guido_hd/guido_hd.glb")
const D := preload("res://scripts/3d/guido_hd_datos.gd")

## Colores con los que se pintó el modelo (el "Guido de siempre" de datos/personaje.gd): lo que elijas
## se aplica como proporción respecto a estos, así se conservan la suciedad y las sombras pintadas.
const BASE := {
	"piel": Color("#dba178"), "pelo": Color("#302321"), "camiseta": Color("#e0d1b3"),
	"pantalon": Color("#424653"), "zapato": Color("#61534c"),
}
## Qué color de "Crear personaje" tiñe cada material del modelo
const TINTE := {
	"piel": "piel", "piel_cara": "piel", "piel_sombra": "piel", "parpado": "piel", "una": "piel",
	"pelo": "pelo", "bigote": "pelo", "ceja": "pelo",
	"remera_vc": "camiseta",
	"short_vc": "pantalon", "short_osc_vc": "pantalon",
	"zapa_vc": "zapato", "zapa_osc_vc": "zapato", "zapa_osc": "zapato", "suela_vc": "zapato",
}
## Partes que reciben las manchas de heridas del retrato del inventario
const CON_HERIDAS := ["Cuerpo", "Cara", "Remera", "Short"]

var _raiz: Node3D
var _esq: Skeleton3D
var _huesos: Array[String] = []
var _nodos := {}     # nombre -> articulación del juego (Node3D)
var _indice := {}    # nombre -> índice del hueso
var _desfase := {}   # nombre -> Transform3D fijo entre articulación y hueso


## ¿El modelo nuevo sabe hacer este aspecto?
static func sirve(aspecto: Dictionary) -> bool:
	return aspecto.get("hd", false) \
		and aspecto.get("sexo", "hombre") == "hombre" \
		and aspecto.get("peinado", "rizos") == "rizos" \
		and String(aspecto.get("barba", "bigote")) in ["bigote", ""]


## Cambia las piezas de caricatura por el modelo nuevo. rig: el diccionario de guido_caricatura.construir.
static func poner(raiz: Node3D, rig: Dictionary, aspecto: Dictionary, capa: int) -> void:
	# Fuera las piezas de caricatura (las articulaciones se quedan: las anima el juego)
	for mi in raiz.find_children("*", "GeometryInstance3D", true, false):
		mi.get_parent().remove_child(mi)
		mi.free()
	# Las articulaciones, en el sitio de los huesos del modelo nuevo (si no, se estiraría)
	var claves := {
		"Cadera": "cadera", "Tronco": "tronco", "Pecho": "pecho", "Cabeza": "cabeza",
		"MusloIzq": "muslo_izq", "RodillaIzq": "rodilla_izq", "MusloDer": "muslo_der", "RodillaDer": "rodilla_der",
		"HombroIzq": "hombro_izq", "CodoIzq": "codo_izq", "HombroDer": "hombro_der", "CodoDer": "codo_der",
	}
	var nodos := {}
	for h in claves:
		nodos[h] = rig[claves[h]]
	# La complexión la hacen las formas del modelo (panza, cara, brazos, piernas), no la escala del muñeco
	for h in ["Tronco", "Cabeza", "MusloIzq", "MusloDer"]:
		(nodos[h] as Node3D).scale = Vector3.ONE
	for h in claves:
		var padre: String = D.PADRES[h]
		var en_padre: Vector3 = D.ARTICULACIONES[h] - (D.ARTICULACIONES[padre] if padre != "" else Vector3.ZERO)
		var n: Node3D = nodos[h]
		# la complexión escala el padre: la posición se guarda sin esa escala
		n.position = en_padre
	if rig.has("mano_der"):
		var mano: Node3D = rig["mano_der"]
		mano.position = D.AGARRE_DER - D.ARTICULACIONES["CodoDer"]
	var hd: Node3D = (load("res://scripts/3d/guido_hd.gd") as GDScript).new()
	hd.name = "GuidoHD"
	raiz.add_child(hd)
	hd._montar(raiz, nodos, aspecto, capa)


func _montar(raiz: Node3D, nodos: Dictionary, aspecto: Dictionary, capa: int) -> void:
	_raiz = raiz
	_nodos = nodos
	var modelo: Node3D = ESCENA.instantiate()
	add_child(modelo)
	_esq = modelo.find_children("*", "Skeleton3D", true, false)[0]
	for h in D.PADRES:   # ya vienen de padre a hijo
		_huesos.append(h)
		_indice[h] = _esq.find_bone(h)
	_esq.reset_bone_poses()
	# El desfase se mide sin la escala de la complexión (si no, se anularía y no se vería más ancho)
	var escalas := {}
	for h in _huesos:
		escalas[h] = _nodos[h].scale
		_nodos[h].scale = Vector3.ONE
	var s := _en_raiz(_esq)
	for h in _huesos:
		var hueso := s * _esq.get_bone_global_rest(_indice[h])
		_desfase[h] = _en_raiz(_nodos[h]).affine_inverse() * hueso
	for h in _huesos:
		_nodos[h].scale = escalas[h]
	_vestir(modelo, aspecto, capa)
	_copiar()


## Partes visibles, colores y materiales según lo elegido.
func _vestir(modelo: Node3D, aspecto: Dictionary, capa: int) -> void:
	var ver := {
		"Gafas": aspecto.get("gafas", true),
		"Bigote": String(aspecto.get("barba", "bigote")) == "bigote",
		"Estampa": aspecto.get("estampa", true),
		"Mochila": aspecto.get("mochila", true),
	}
	for n in modelo.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		mi.layers = capa
		if ver.has(String(mi.name)):
			mi.visible = ver[String(mi.name)]
		if String(mi.name) in CON_HERIDAS:
			mi.set_meta(&"heridas_guido", true)
		mi.mesh = mi.mesh.duplicate()   # copia propia: cada Guido con sus colores
		_complexion(mi, String(aspecto.get("complexion", "normal")))
		for i in mi.mesh.get_surface_count():
			var original := mi.mesh.surface_get_material(i)
			if not original is StandardMaterial3D:
				continue
			var mat: StandardMaterial3D = original.duplicate()
			var nombre := String(original.resource_name)
			if nombre.ends_with("_vc") or nombre == "piel_cara":
				mat.vertex_color_use_as_albedo = true   # suciedad, manchas y tonos pintados en la malla
			if nombre == "cristal":
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a = 0.15
				mat.roughness = 0.1
			elif nombre == "estampa":
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.5
			if TINTE.has(nombre):
				var clave: String = TINTE[nombre]
				var elegido: Color = aspecto.get(clave, BASE[clave])
				var base: Color = BASE[clave]
				var t := Color(elegido.r / maxf(base.r, 0.01), elegido.g / maxf(base.g, 0.01), elegido.b / maxf(base.b, 0.01))
				mat.albedo_color = Color(mat.albedo_color.r * t.r, mat.albedo_color.g * t.g, mat.albedo_color.b * t.b, mat.albedo_color.a)
			mi.mesh.surface_set_material(i, mat)


## Complexión: el modelo trae dos formas, "Delgado" (menos panza, cara y brazos más finos) y "Fuerte"
## (brazos y pecho más grandes, menos panza). "normal" es el Guido de la hoja, sin forma.
func _complexion(mi: MeshInstance3D, tipo: String) -> void:
	for forma in ["Delgado", "Fuerte"]:
		var i := mi.find_blend_shape_by_name(forma)
		if i >= 0:
			var quiero: bool = (tipo == "delgado" and forma == "Delgado") or (tipo == "fuerte" and forma == "Fuerte")
			mi.set_blend_shape_value(i, 1.0 if quiero else 0.0)


func _process(_delta: float) -> void:
	_copiar()


## Pone cada hueso donde está su articulación (con el desfase fijo medido en reposo).
func _copiar() -> void:
	var s_inv := _en_raiz(_esq).affine_inverse()
	var globales := {}
	for h in _huesos:
		var i: int = _indice[h]
		var quiero: Transform3D = s_inv * _en_raiz(_nodos[h]) * _desfase[h]
		var p := _esq.get_bone_parent(i)
		var local := quiero
		if p >= 0:
			var g: Transform3D = globales.get(p, _esq.get_bone_global_pose(p))
			local = g.affine_inverse() * quiero
		globales[i] = quiero
		_esq.set_bone_pose_position(i, local.origin)
		_esq.set_bone_pose_rotation(i, local.basis.get_rotation_quaternion())
		_esq.set_bone_pose_scale(i, local.basis.get_scale())


## Transformación de un nodo vista desde la raíz del muñeco (sin depender de estar en el árbol).
func _en_raiz(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p != null and p != _raiz:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t

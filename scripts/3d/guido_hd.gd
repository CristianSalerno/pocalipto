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
##
## MANOS NUEVAS (P3-90, Ajustes.manos_nuevas): se quita el antebrazo y la mano de la malla (y el reloj) y
## en su lugar va el brazo con dedos de scripts/3d/brazo_guido.gd (el mismo de primera persona), pegado al
## hueso del codo. La mano cambia de pose sola según lo que lleve el dueño (pistola, pala, puñetazo).

const ESCENA := preload("res://assets/personaje/guido_hd/guido_hd.glb")
const ManoEnMango := preload("res://scripts/3d/armas/mano_en_mango.gd")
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
const BrazoGuido := preload("res://scripts/3d/brazo_guido.gd")
const AgarreCelular := preload("res://scripts/celular/agarre_celular.gd")
## A partir de aquí (metros desde el codo, hacia la muñeca) la piel del antebrazo es del brazo nuevo
const CORTE_CODO := 0.045
static var _cuerpo_sin_manos: ArrayMesh   # la malla del cuerpo sin antebrazos (se hace una vez)
static var _remera_con_mangas: ArrayMesh  # la remera con las mangas pegadas al hombro (se hace una vez)
static var arreglar_mangas := true        # false: la remera tal cual viene (para comparar en las fotos)
## La manga (tubo alrededor del brazo, del hombro al 62 % del brazo) sigue al hueso del hombro.
const MANGA_RADIO := 0.112     # hasta aquí del eje del brazo, todo manga
const MANGA_BORDE := 0.135     # de MANGA_RADIO a esto, se mezcla con el pecho
const MANGA_ARRANQUE := Vector2(-0.03, 0.06)   # a lo largo del brazo: de pecho (antes) a hombro (después)

var _raiz: Node3D
var _esq: Skeleton3D
var _huesos: Array[String] = []
var _nodos := {}     # nombre -> articulación del juego (Node3D)
var _indice := {}    # nombre -> índice del hueso
var _desfase := {}   # nombre -> Transform3D fijo entre articulación y hueso
var brazo_izq: Node3D = null   # brazos nuevos (P3-90), si están encendidos
var brazo_der: Node3D = null
var _dueno: Node = null        # el jugador (para saber qué lleva en la mano)
var _dueno_buscado := false
var _modelo_hd: Node3D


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
	rig["panza"] = true  # (zancada.gd: los brazos cuelgan por fuera de la barriga)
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
	if arreglar_mangas:
		for n in modelo.find_children("Remera", "MeshInstance3D", true, false):
			(n as MeshInstance3D).mesh = _con_mangas(n)
	if Ajustes.manos_nuevas:
		_quitar_antebrazos(modelo)
	_vestir(modelo, aspecto, capa)
	if Ajustes.manos_nuevas:
		_poner_brazos(aspecto, capa)
	_copiar()


## Brazos nuevos: fuera el antebrazo y la mano de la malla (y el reloj)...
func _quitar_antebrazos(modelo: Node3D) -> void:
	_modelo_hd = modelo
	for n in modelo.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if String(mi.name) == "Cuerpo":
			mi.mesh = _sin_antebrazos(mi)
		elif String(mi.name) == "Reloj":
			mi.set_meta(&"oculto_por_manos", true)


## ...y el brazo con dedos en cada codo.
func _poner_brazos(aspecto: Dictionary, capa: int) -> void:
	for n in _modelo_hd.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta(&"oculto_por_manos"):
			n.visible = false   # el brazo nuevo lleva el mismo reloj
	var en_modelo := _desde(_modelo_hd, _esq)
	for lado in ["Izq", "Der"]:
		var enganche := BoneAttachment3D.new()
		enganche.name = "Codo" + lado + "Nuevo"
		_esq.add_child(enganche)
		enganche.bone_name = "Codo" + lado
		var b: Node3D = BrazoGuido.crear(lado, capa, aspecto)
		enganche.add_child(b)
		# el brazo está hecho en el espacio del muñeco: se deshace el reposo del hueso del codo
		b.transform = (en_modelo * _esq.get_bone_global_rest(_esq.find_bone("Codo" + lado))).affine_inverse()
		AgarreCelular.preparar(b)
		if lado == "Izq":
			brazo_izq = b
		else:
			brazo_der = b


## Transformación de "n" vista desde "desde" (n es descendiente).
func _desde(desde: Node, n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p != null and p != desde:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


## La malla del cuerpo sin los antebrazos ni las manos: se quitan los triángulos de los vértices que mueve
## sobre todo el hueso del codo más allá de CORTE_CODO. Los vértices quedan (las formas siguen valiendo).
func _sin_antebrazos(mi: MeshInstance3D) -> ArrayMesh:
	if _cuerpo_sin_manos != null:
		return _cuerpo_sin_manos
	var m: ArrayMesh = mi.mesh
	var skin := mi.skin
	var del_codo := {}   # índice de unión del skin -> lado
	for i in skin.get_bind_count():
		var nombre := String(skin.get_bind_name(i))
		if nombre == "":
			nombre = _esq.get_bone_name(skin.get_bind_bone(i))
		if nombre.begins_with("Codo"):
			del_codo[i] = nombre.substr(4)
	var eje := {}
	for lado in ["Izq", "Der"]:
		var codo: Vector3 = D.ARTICULACIONES["Codo" + lado]
		var mano: Vector3 = D.AGARRE_DER * (Vector3(-1, 1, 1) if lado == "Izq" else Vector3.ONE)
		eje[lado] = [codo, (mano - codo).normalized()]
	var salida := ArrayMesh.new()
	salida.blend_shape_mode = m.blend_shape_mode
	for f in m.get_blend_shape_count():
		salida.add_blend_shape(m.get_blend_shape_name(f))
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var huesos: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var por_vertice := huesos.size() / maxi(v.size(), 1)
		var fuera := PackedByteArray()
		fuera.resize(v.size())
		for i in v.size():
			var w := {}
			for k in por_vertice:
				var b := huesos[i * por_vertice + k]
				if del_codo.has(b):
					w[del_codo[b]] = w.get(del_codo[b], 0.0) + pesos[i * por_vertice + k]
			for lado in w:
				if w[lado] >= 0.5 and (v[i] - eje[lado][0]).dot(eje[lado][1]) > CORTE_CODO:
					fuera[i] = 1
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var quedan := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			if fuera[idx[t]] == 0 and fuera[idx[t + 1]] == 0 and fuera[idx[t + 2]] == 0:
				quedan.append_array([idx[t], idx[t + 1], idx[t + 2]])
		a[Mesh.ARRAY_INDEX] = quedan
		salida.add_surface_from_arrays(m.surface_get_primitive_type(s), a, m.surface_get_blend_shape_arrays(s))
		salida.surface_set_material(s, m.surface_get_material(s))
		salida.surface_set_name(s, m.surface_get_name(s))
	_cuerpo_sin_manos = salida
	return salida


## La remera con las mangas que siguen al brazo. En el modelo, el peso de cada vértice se repartió por
## distancia y la manga quedó casi toda del pecho: al levantar el brazo se quedaba quieta y el brazo la
## atravesaba. Aquí, los vértices de la manga pasan al hueso del hombro (mezclado en el arranque y el borde).
func _con_mangas(mi: MeshInstance3D) -> ArrayMesh:
	if _remera_con_mangas != null:
		return _remera_con_mangas
	var m: ArrayMesh = mi.mesh
	var skin := mi.skin
	var union_de := {}   # "HombroIzq" -> índice de unión del skin
	for i in skin.get_bind_count():
		var nombre := String(skin.get_bind_name(i))
		if nombre == "":
			nombre = _esq.get_bone_name(skin.get_bind_bone(i))
		union_de[nombre] = i
	var brazos := []
	for lado in ["Izq", "Der"]:
		if not union_de.has("Hombro" + lado):
			continue
		var h: Vector3 = D.ARTICULACIONES["Hombro" + lado]
		var c: Vector3 = D.ARTICULACIONES["Codo" + lado]
		brazos.append([union_de["Hombro" + lado], h, (c - h).normalized(), (c - h).length() * 0.75])
	var salida := ArrayMesh.new()
	salida.blend_shape_mode = m.blend_shape_mode
	for f in m.get_blend_shape_count():
		salida.add_blend_shape(m.get_blend_shape_name(f))
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var huesos: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var k := huesos.size() / maxi(v.size(), 1)
		for i in v.size():
			for b in brazos:
				var d: Vector3 = v[i] - b[1]
				var prog: float = d.dot(b[2])
				if prog < MANGA_ARRANQUE.x or prog > b[3]:
					continue
				var lejos: float = (d - b[2] * prog).length()
				var f := smoothstep(MANGA_ARRANQUE.x, MANGA_ARRANQUE.y, prog) * (1.0 - smoothstep(MANGA_RADIO, MANGA_BORDE, lejos))
				if f <= 0.0:
					continue
				# casilla del hombro (o la de menos peso, si no estaba)
				var donde := -1
				var menor := 0
				for j in k:
					if huesos[i * k + j] == b[0]:
						donde = j
					if pesos[i * k + j] < pesos[i * k + menor]:
						menor = j
				if donde < 0:
					donde = menor
					huesos[i * k + donde] = b[0]
					pesos[i * k + donde] = 0.0
				var quiero := maxf(pesos[i * k + donde], f)
				var resto := 0.0
				for j in k:
					if j != donde:
						resto += pesos[i * k + j]
				for j in k:
					if j == donde:
						pesos[i * k + j] = quiero
					elif resto > 0.0:
						pesos[i * k + j] *= (1.0 - quiero) / resto
				if resto <= 0.0:
					pesos[i * k + donde] = 1.0
		a[Mesh.ARRAY_BONES] = huesos
		a[Mesh.ARRAY_WEIGHTS] = pesos
		salida.add_surface_from_arrays(m.surface_get_primitive_type(s), a, m.surface_get_blend_shape_arrays(s))
		salida.surface_set_material(s, m.surface_get_material(s))
		salida.surface_set_name(s, m.surface_get_name(s))
	_remera_con_mangas = salida
	return salida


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
	if brazo_der:
		_poses_de_mano()


## Las manos nuevas cambian de pose según lo que lleva el dueño.
func _poses_de_mano() -> void:
	if not _dueno_buscado:
		_dueno_buscado = true
		var p := get_parent()
		while p != null and not ("lleva_pistola" in p):
			p = p.get_parent()
		_dueno = p
	var der := "relajada"
	var izq := "relajada"
	if _dueno:
		var con_celular: bool = _dueno.get("celular_t") != null and float(_dueno.get("celular_t")) > 0.3
		var en_izq: bool = _dueno.get("celular_lado") == "Izq"  # alumbra con la izquierda y el arma va en la derecha
		if con_celular and en_izq:
			izq = AgarreCelular.POSE
		if _dueno.get("pose_arma") and not (con_celular and not en_izq):
			der = _dueno.get("pose_arma")
		elif _dueno.get("tiempo_golpe") and float(_dueno.get("tiempo_golpe")) > 0.0 and not _dueno.get("lleva_pala"):
			der = "puno"
		elif con_celular and not en_izq:
			der = AgarreCelular.POSE   # el celular en la mano (P3-84), con los dedos de scripts/celular/agarre_celular.gd
		elif _dueno.get("lleva_pistola"):
			der = "pistola"
		elif _dueno.get("lleva_pala"):
			der = "pala_t"
	brazo_der.poner_pose(der)
	if not ManoEnMango.sigue(brazo_izq):
		brazo_izq.poner_pose(izq)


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

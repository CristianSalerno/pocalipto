extends RefCounted
## Decoración de las dos poses de mano izquierda de Guido. Se construye una vez
## en la pose levantada; acompaña al brazo al guardar el accesorio. No actualiza
## animación, mano, prop ni cámara. Las coordenadas de encaje son angulares
## (x/-z, -y/-z) y no dependen de la resolución de pantalla.

const TATUAJE := preload("res://assets/personaje/tatuaje_mama.svg")
## Color de la camiseta de tirantes (lo cambia el mundo con el color de camiseta que elegiste)
static var ROPA_CLARA := Color("#d5c3a9")
static var ROPA_SOMBRA := Color("#a08b72")
static var COSTURA := Color("#e6d3b6")


## Pone el color de la camiseta que se ve en primera persona.
static func poner_color_ropa(c: Color) -> void:
	ROPA_CLARA = c.lerp(Color("#d5c3a9"), 0.1)
	ROPA_SOMBRA = c.darkened(0.25)
	COSTURA = c.lightened(0.08)


static func aplicar(pose: Node3D, camara: Camera3D, capa: int, es_movil: bool) -> void:
	var nombre := "ManoIzqMovil" if es_movil else "ManoIzqLinterna"
	var brazo := pose.find_child(nombre, true, false) as MeshInstance3D
	if brazo == null or brazo.mesh == null:
		return
	if brazo.get_node_or_null("TatuajeMama") != null:
		return
	var desde_camara := camara.global_transform.affine_inverse() * brazo.global_transform
	# Ink on the broad part of the forearm, leaving wrist and fingers alone.
	var centro := Vector2(-0.466, 0.521) if es_movil else Vector2(-0.509, 0.634)
	var tam := Vector2(0.161, 0.148) if es_movil else Vector2(0.156, 0.137)
	brazo.mesh = _alisar_aristas(brazo.mesh)
	_tatuar(brazo, desde_camara, centro, tam, capa, es_movil)
	var desde_pose := pose.global_transform.affine_inverse() * camara.global_transform
	_musculosa(pose, desde_pose, centro.x, capa)


static func _alisar_aristas(malla: Mesh) -> ArrayMesh:
	# Los dedos conservan silueta y puntos de agarre; solo suavizamos el salto
	# entre caras adyacentes que ya tienen una inclinación parecida.
	var salida := ArrayMesh.new()
	salida.resource_name = malla.resource_name
	for superficie in malla.get_surface_count():
		var a := malla.surface_get_arrays(superficie)
		var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normales: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var vecinos := {}
		for i in vertices.size():
			var clave := Vector3i((vertices[i] * 100000.0).round())
			if not vecinos.has(clave):
				vecinos[clave] = PackedInt32Array()
			vecinos[clave].append(i)
		var resultado := normales.duplicate()
		for grupo in vecinos.values():
			for i in grupo:
				var promedio := Vector3.ZERO
				for j in grupo:
					if normales[i].dot(normales[j]) >= 0.89:
						promedio += normales[j]
				if promedio.length_squared() > 0.001:
					resultado[i] = normales[i].lerp(promedio.normalized(), 0.74).normalized()
		a[Mesh.ARRAY_NORMAL] = resultado
		salida.add_surface_from_arrays(malla.surface_get_primitive_type(superficie), a)
		salida.surface_set_material(superficie, malla.surface_get_material(superficie))
	return salida


static func _tatuar(brazo: MeshInstance3D, vista: Transform3D, centro: Vector2, tam: Vector2, capa: int, invertido: bool) -> void:
	var caras := PackedVector3Array()
	var normales := PackedVector3Array()
	var texcoords := PackedVector2Array()
	var separacion := vista.basis.inverse() * Vector3(0, 0, 0.00055)
	# El original del móvil está espejado y usa material de doble cara. Giramos
	# solo el calco para respetar la cara frontal sin tocar el agarre.
	var signo := -1.0 if invertido else 1.0
	# Copiamos solamente las caras de piel orientadas a cámara bajo el dibujo.
	# Conservan su curvatura original; no es una tarjeta flotante.
	for superficie in brazo.mesh.get_surface_count():
		var a := brazo.mesh.surface_get_arrays(superficie)
		var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var cantidad := indices.size() if not indices.is_empty() else vertices.size()
		for i in range(0, cantidad, 3):
			var ids := Vector3i(i, i + 1, i + 2)
			if not indices.is_empty():
				ids = Vector3i(indices[i], indices[i + 1], indices[i + 2])
			var media := (ns[ids.x] + ns[ids.y] + ns[ids.z]).normalized()
			if (vista.basis * media).z * signo < 0.26:
				continue
			if invertido:
				ids = Vector3i(ids.x, ids.z, ids.y)
			var uv := []
			var proyectable := true
			for c in [ids.x, ids.y, ids.z]:
				var p := vista * vertices[c]
				if p.z >= -0.035:
					proyectable = false
					break
				var q := Vector2(p.x, -p.y) / -p.z
				var u := (q - centro).rotated(0.15) / tam + Vector2(0.5, 0.5)
				uv.append(u)
			if not proyectable:
				continue
			var min_uv: Vector2 = uv[0].min(uv[1]).min(uv[2])
			var max_uv: Vector2 = uv[0].max(uv[1]).max(uv[2])
			if min_uv.x > 1 or min_uv.y > 1 or max_uv.x < 0 or max_uv.y < 0:
				continue
			# Las caras originales de baja resolución pueden cubrir todo el
			# tatuaje. Subdividir solo el calco conserva la proyección óptica en
			# la curvatura sin añadir vértices ni cambiar la piel original.
			var subdivisiones := 8
			for j in subdivisiones:
				for k in range(subdivisiones - j):
					var p0 := Vector2(j, k) / float(subdivisiones)
					var p1 := Vector2(j + 1, k) / float(subdivisiones)
					var p2 := Vector2(j, k + 1) / float(subdivisiones)
					var tris := [p0, p1, p2]
					if j + k + 1 < subdivisiones:
						tris.append_array([p1, Vector2(j + 1, k + 1) / float(subdivisiones), p2])
					for peso in tris:
						var w: Vector2 = peso
						var local := vertices[ids.x] * (1.0 - w.x - w.y) + vertices[ids.y] * w.x + vertices[ids.z] * w.y
						var n := ns[ids.x] * (1.0 - w.x - w.y) + ns[ids.y] * w.x + ns[ids.z] * w.y
						var p := vista * local
						var q := Vector2(p.x, -p.y) / -p.z
						caras.append(local + separacion)
						normales.append(n.normalized() * signo)
						texcoords.append((q - centro).rotated(0.15) / tam + Vector2(0.5, 0.5))
	if caras.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = caras
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_TEX_UV] = texcoords
	var ink := ArrayMesh.new()
	ink.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.resource_name = "TintaMamá"
	mat.albedo_texture = TATUAJE
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.28
	mat.texture_repeat = false
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.roughness = 0.94
	_agregar(brazo, "TatuajeMama", ink, mat, capa)


static func _musculosa(pose: Node3D, referencia: Transform3D, centro_brazo: float, capa: int) -> void:
	# Parte delantera del hombro y pecho bajo el brazo, nunca una manga o una
	# pulsera. Va detrás de la mano y deja aire limpio sobre el accesorio.
	var torso := Node3D.new()
	torso.name = "MusculosaGuido"
	pose.add_child(torso)
	torso.transform = referencia
	var tela := StandardMaterial3D.new()
	tela.resource_name = "AlgodónCrudo"
	tela.vertex_color_use_as_albedo = true
	tela.vertex_color_is_srgb = true
	tela.roughness = 1.0
	var ribete := StandardMaterial3D.new()
	ribete.resource_name = "RibeteMusculosa"
	ribete.vertex_color_use_as_albedo = true
	ribete.vertex_color_is_srgb = true
	ribete.roughness = 1.0
	_agregar(torso, "AlgodonAcanalado", _tejido(centro_brazo, false), tela, capa)
	_agregar(torso, "RibeteCurvo", _tejido(centro_brazo, true), ribete, capa)


static func _tejido(centro_brazo: float, es_ribete: bool) -> ArrayMesh:
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columnas := 32
	var filas := 2 if es_ribete else 7
	for i in columnas:
		var t0 := float(i) / float(columnas)
		var t1 := float(i + 1) / float(columnas)
		for j in filas:
			var s0 := float(j) / float(filas)
			var s1 := float(j + 1) / float(filas)
			for punto in [Vector2(t0, s0), Vector2(t1, s0), Vector2(t0, s1),
					Vector2(t1, s0), Vector2(t1, s1), Vector2(t0, s1)]:
				var p: Vector2 = punto
				var pinza := 0.19 * smoothstep(0.63, 1.0, p.x)
				var escote := 0.055 * exp(-pow((p.x - 0.116) / 0.14, 2.0))
				var borde := 0.605 + escote - 0.077 * sin(p.x * PI) + pinza
				var x := lerpf(centro_brazo - 0.95, centro_brazo - 0.044, p.x) + 0.11 * p.y
				var y := (borde + 0.035 * p.y) if es_ribete else lerpf(borde, 1.05, p.y)
				var relieve := sin(p.x * TAU * 16.0)
				var z := 0.48 + 0.08 * p.x + 0.036 * p.y + 0.004 * relieve
				if es_ribete:
					z -= 0.005
				var tinte := ROPA_SOMBRA.lerp(ROPA_CLARA, 0.82 + relieve * 0.14)
				if es_ribete:
					tinte = COSTURA.darkened(0.10 if p.y > 0.5 else 0.025)
				superficie.set_color(tinte)
				superficie.add_vertex(Vector3(x * z, -y * z, -z))
	superficie.generate_normals()
	return superficie.commit()


static func _agregar(padre: Node3D, nombre: String, malla: Mesh, material: Material, capa: int) -> void:
	var pieza := MeshInstance3D.new()
	pieza.name = nombre
	pieza.mesh = malla
	pieza.material_override = material
	pieza.layers = capa
	pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(pieza)

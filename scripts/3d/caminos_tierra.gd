extends RefCounted
## CAMINOS DE TIERRA (estilo nuevo, 20/12/2026).
##
## Antes cada camino eran losas planas de tierra con los bordes rectos, y en las curvas y cruces
## los rectángulos se pisaban (escalones en dientes de sierra). Ahora cada camino es UNA capa
## que se pinta encima del pasto con el sombreador shaders/camino_tierra.gdshader:
##   1. Aquí se calcula, para cada punto de un rectángulo, la DISTANCIA a la línea central del
##      camino, y se guarda en una textura pequeña (1 píxel = medio metro o un cuarto de metro).
##   2. El sombreador lee esa distancia y decide cuánta tierra hay: centro con rodadas y pasto,
##      borde que se mezcla con el pasto con ruido, manchas, grumos y que serpentea un poco.
## Como es una distancia, en las curvas y en los cruces la tierra sale continua (sin solapes).
##
## No tiene física: es solo dibujo. Andar, la bici y los coches no cambian.
## Se usa en scripts/3d/mundo_3d.gd (casillas ',' del mapa) y scripts/3d/mundo_grande.gd
## (sendero de la bici). El estilo viejo sigue ahí (F2 → "Dirt paths").

const SOMBREADOR := preload("res://shaders/camino_tierra.gdshader")
const DIST_MAX := 6.0  # metros que caben en la textura (más lejos = "lejísimos")

## Ajustes de cada tipo de camino
const SENDERO := {  # sendero de la bici por el bosque: dos rodadas con pasto en medio
	"medio_ancho": 1.45, "con_rodadas": 1.0, "sitio_rodada": 0.62, "serpenteo": 0.55,
	"desorden": 0.55, "metros_pixel": 0.5, "tinte": Color(0.85, 0.78, 0.66),
}
const VEREDA := {  # caminito de casilla (de la puerta a la acera): una sola franja pisada
	"medio_ancho": 0.62, "con_rodadas": 0.0, "sitio_rodada": 0.0, "serpenteo": 0.2,
	"desorden": 0.3, "metros_pixel": 0.25, "tinte": Color.WHITE,
}


## Crea la capa de un camino. tramos = lista de [Vector2 a, Vector2 b] (línea central, x/z del
## mundo). altura = a qué altura se pinta (justo encima del suelo de debajo).
## Si el suelo tiene lomas (relieve del mundo vivo), suelo_y es una función (x, z) → altura del
## suelo: entonces la capa es una malla que sigue el suelo, "altura" metros por encima.
static func crear(padre: Node, tramos: Array, altura: float, tipo: Dictionary, suelo_y := Callable()) -> MeshInstance3D:
	if tramos.is_empty():
		return null
	var res: float = tipo["metros_pixel"]
	var margen: float = tipo["medio_ancho"] * 1.3 + tipo["desorden"] + tipo["serpenteo"] + 2.2
	var caja := Rect2(tramos[0][0], Vector2.ZERO)
	for t in tramos:
		caja = caja.expand(t[0]).expand(t[1])
	caja = caja.grow(margen)
	var ancho := ceili(caja.size.x / res)
	var alto := ceili(caja.size.y / res)
	var origen := caja.position
	var tamano := Vector2(ancho, alto) * res

	# Distancia de cada píxel a la línea central (solo se miran los píxeles cerca de cada tramo)
	var dist := PackedFloat32Array()
	dist.resize(ancho * alto)
	dist.fill(DIST_MAX)
	var medio := Vector2(0.5, 0.5)
	for t in tramos:
		var a: Vector2 = t[0]
		var b: Vector2 = t[1]
		var zona := Rect2(a, Vector2.ZERO).expand(b).grow(DIST_MAX)
		var i0 := clampi(floori((zona.position.x - origen.x) / res), 0, ancho - 1)
		var i1 := clampi(ceili((zona.end.x - origen.x) / res), 0, ancho - 1)
		var j0 := clampi(floori((zona.position.y - origen.y) / res), 0, alto - 1)
		var j1 := clampi(ceili((zona.end.y - origen.y) / res), 0, alto - 1)
		for j in range(j0, j1 + 1):
			var fila := j * ancho
			for i in range(i0, i1 + 1):
				var p := origen + (Vector2(i, j) + medio) * res
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				if d < dist[fila + i]:
					dist[fila + i] = d
	var bytes := PackedByteArray()
	bytes.resize(ancho * alto)
	for k in dist.size():
		bytes[k] = int(minf(dist[k] / DIST_MAX, 1.0) * 255.0)
	var imagen := Image.create_from_data(ancho, alto, false, Image.FORMAT_R8, bytes)

	var m := ShaderMaterial.new()
	m.shader = SOMBREADOR
	m.set_shader_parameter("distancia", ImageTexture.create_from_image(imagen))
	m.set_shader_parameter("origen", origen)
	m.set_shader_parameter("tamano", tamano)
	m.set_shader_parameter("dist_max", DIST_MAX)
	m.set_shader_parameter("tex_tierra", load("res://assets/texturas/tierra.png"))
	m.set_shader_parameter("tex_relieve", load("res://assets/texturas/tierra_relieve.png"))
	m.set_shader_parameter("tinte", tipo["tinte"])
	for clave in ["medio_ancho", "con_rodadas", "sitio_rodada", "serpenteo", "desorden"]:
		m.set_shader_parameter(clave, tipo[clave])

	var mi := MeshInstance3D.new()
	mi.name = "CaminoTierra"
	if suelo_y.is_valid():
		mi.mesh = _malla_sobre_suelo(dist, ancho, alto, res, origen, margen, altura, suelo_y)
	else:
		var plano := PlaneMesh.new()
		plano.size = tamano
		mi.mesh = plano
		mi.position = Vector3(origen.x + tamano.x / 2.0, altura, origen.y + tamano.y / 2.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("camino_nuevo")
	padre.add_child(mi)
	return mi


## Malla que sigue el suelo con lomas: cuadros de 1 m, solo donde puede haber camino.
static func _malla_sobre_suelo(dist: PackedFloat32Array, ancho: int, alto: int, res: float, origen: Vector2,
		margen: float, encima: float, suelo_y: Callable) -> ArrayMesh:
	const CELDA := 1.0
	var paso := int(CELDA / res)  # píxeles de la textura por cuadro
	var alturas := {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cuadros := 0
	for j in range(0, alto, paso):
		for i in range(0, ancho, paso):
			# ¿Algún píxel de este cuadro (o justo al lado) está cerca del camino?
			var cerca := false
			for jj in range(maxi(j - paso, 0), mini(j + paso * 2, alto), paso):
				for ii in range(maxi(i - paso, 0), mini(i + paso * 2, ancho), paso):
					if dist[jj * ancho + ii] < margen:
						cerca = true
			if not cerca:
				continue
			cuadros += 1
			var esquinas: Array[Vector3] = []
			for e in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var clave := Vector2i(i / paso + e.x, j / paso + e.y)
				if not alturas.has(clave):
					var x := origen.x + clave.x * CELDA
					var z := origen.y + clave.y * CELDA
					alturas[clave] = Vector3(x, float(suelo_y.call(x, z)) + encima, z)
				esquinas.append(alturas[clave])
			for k in [0, 1, 2, 1, 3, 2]:
				var v: Vector3 = esquinas[k]
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)
	if cuadros == 0:
		return ArrayMesh.new()
	st.index()
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Tramos de las casillas de tierra del mapa de texto: une cada casilla con sus vecinas de tierra
## (también en diagonal) y la alarga un poco hacia la acera, la carretera o la puerta, para que
## el camino llegue hasta ellas en vez de acabar en una bola.
static func tramos_de_mapa(mapa: Array, tierra := ",P", destinos := "_=D") -> Array:
	var tramos := []
	var letra := func(x: int, y: int) -> String:
		if y < 0 or y >= mapa.size():
			return " "
		var fila: String = mapa[y]
		return fila[x] if x >= 0 and x < fila.length() else " "
	for y in mapa.size():
		var fila: String = mapa[y]
		for x in fila.length():
			if not fila[x] in tierra:
				continue
			var c := Vector2(x + 0.5, y + 0.5)
			var unida := false
			for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				var otra: String = letra.call(x + v.x, y + v.y)
				if otra in tierra:
					unida = true
					if v.x > 0 or v.y > 0:  # cada unión una sola vez
						tramos.append([c, c + Vector2(v)])
				elif otra in destinos:
					tramos.append([c, c + Vector2(v) * 0.85])
			for v in [Vector2i(1, 1), Vector2i(-1, 1)]:  # en diagonal, si no hay otra unión
				if letra.call(x + v.x, y + v.y) in tierra and not letra.call(x + v.x, y) in tierra and not letra.call(x, y + v.y) in tierra:
					tramos.append([c, c + Vector2(v)])
					unida = true
			if not unida:
				tramos.append([c, c])
	return tramos


## Tramos de una línea de puntos, redondeando las esquinas (curva que pasa por los puntos).
static func tramos_de_linea(puntos: PackedVector2Array, paso := 2.0) -> Array:
	var suave := PackedVector2Array()
	for i in puntos.size() - 1:
		var p0 := puntos[maxi(i - 1, 0)]
		var p1 := puntos[i]
		var p2 := puntos[i + 1]
		var p3 := puntos[mini(i + 2, puntos.size() - 1)]
		var n := maxi(ceili(p1.distance_to(p2) / paso), 1)
		for k in n:
			var t := float(k) / n
			# Curva de Catmull-Rom: pasa por p1 y p2, con la dirección que marcan p0 y p3
			suave.append(0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	suave.append(puntos[puntos.size() - 1])
	var tramos := []
	for i in suave.size() - 1:
		tramos.append([suave[i], suave[i + 1]])
	return tramos

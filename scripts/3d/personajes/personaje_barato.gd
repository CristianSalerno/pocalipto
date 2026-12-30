class_name PersonajeBarato
extends Node3D
## El mismo personaje de la receta en UNA sola malla de 2 o 3 superficies (piel, pelo, ropa), para supervivientes,
## infectados y otros jugadores. Mismas articulaciones que PersonajeDetalle.
##   var rig := PersonajeBarato.construir(raiz, receta, capa)     # receta ya pasada por RecetaPersonaje.para_armar
##   PersonajeBarato.preparar(receta)     # antes, si se puede: la arma en otro hilo y construir() sale gratis
##   PersonajeBarato.esta_lista(receta)   # ¿ya terminó?
##   PersonajeBarato.precargar()          # en la pantalla de carga: lee cuerpos y ropa una sola vez
## Las mallas se comparten entre recetas con las mismas piezas; los colores van por personaje, no en el material.

const PIEZAS := PersonajeDetalle.PIEZAS
const TEXTURAS := PersonajeDetalle.TEXTURAS
const LUGARES_PELO := ["pelo", "cejas", "barba"]                                    # número = UV2.x en barato_pelo
const LUGARES_TELA := ["torso", "piernas", "pies", "espalda", "sombrero", "lentes"]  # número = UV2.x en barato_tela
## Triángulos que puede gastar cada cosa de cerca (se elige la versión más fina que entre)
## La ropa buena suele tener niveles de ~900 (torso) y ~1100-1210 (piernas); con menos cupo cae a uno que se agujerea.
const ERROR_ROPA := 0.03   # m: una versión de la ropa más deformada que esto (bordes rotos) no se usa de cerca
const ERROR_PIEL := 0.04   # m: lo mismo para la piel del cuerpo (con 28 cm de error desaparecía un brazo entero)
const CUPO := {"cuerpo": 1000, "manos": 560, "cabeza": 1250, "ojos": 140, "pelo": 540, "cejas": 240, "barba": 300,
	"torso": 1050, "piernas": 1250, "pies": 440, "espalda": 600, "sombrero": 400, "lentes": 360, "cuello": 420}
## Sombreros que tapan media cabeza: con 400 se les notan las puntas
const CUPO_DE := {"sombrero_ushanka": 760, "sombrero_ushanka_abajo": 820, "sombrero_pasamontanas": 720,
	"sombrero_obrero": 700, "sombrero_casco_acero": 700, "sombrero_motociclista": 900, "sombrero_olla": 700, "sombrero_colador": 800,
	"sombrero_vaquero": 1800, "sombrero_gorra": 960, "sombrero_auriculares": 1140, "sombrero_nuclear": 1300}
## Error (metros) de las versiones para lejos; Godot elige según lo que mide en pantalla
const LEJOS := [0.02, 0.045, 0.1, 0.22]
const Hilos := preload("res://scripts/hilos.gd")
const EquipoPuesto := preload("res://scripts/3d/equipo/equipo_puesto.gd")   # el equipo va colgado aparte
const RECIENTES := 72   # mallas que se guardan aunque nadie las esté usando

static var _s_piel: Shader = preload("res://scripts/3d/personajes/barato_piel.gdshader")
static var _s_pelo: Shader = preload("res://scripts/3d/personajes/barato_pelo.gdshader")
static var _s_tela: Shader = preload("res://scripts/3d/personajes/barato_tela.gdshader")
static var _mutex := Mutex.new()
static var _prendas := {}      # "torso_remera_gordo" -> {partes: [{arreglos, lods}], datos}  (solo el hilo principal)
static var _partes := {}       # trozos ya recortados y acomodados (solo dentro de _mutex)
static var _mallas := {}       # clave -> WeakRef(ArrayMesh)
static var _recientes: Array[ArrayMesh] = []
static var _materiales := {}
static var _tareas := {}       # clave -> [tarea, resultado]

var cuerpo: CuerpoPersonaje
var esqueleto: Skeleton3D
var malla: MeshInstance3D
var receta := {}
var _nodos: Array[Node3D] = []
var _copias := 0
var _turno := int(get_instance_id() / 2) % 4   # (sin randi: no hay que gastar el azar de la partida)


# ---------------------------------------------------------------- lo que se usa desde fuera

static func construir(raiz: Node3D, completa: Dictionary, capa := 1) -> Dictionary:
	var receta_ := EquipoPuesto.sin_equipo(completa)
	var p := PersonajeBarato.new()
	p.name = "Personaje"
	p.receta = receta_
	p.cuerpo = _cuerpo(receta_)
	var rig := ArmazonPersonaje.articulaciones(raiz, p.cuerpo.art, p.cuerpo.escala_brazo)
	for h in ArmazonPersonaje.HUESOS:
		p._nodos.append(rig[ArmazonPersonaje.CLAVES[h]])
	raiz.add_child(p)
	p.esqueleto = ArmazonPersonaje.esqueleto(p.cuerpo.art)
	p.add_child(p.esqueleto)
	p.malla = MeshInstance3D.new()
	p.malla.name = "Cuerpo"
	p.malla.mesh = malla_de(receta_)
	p.malla.skin = p.esqueleto.create_skin_from_rest_transforms()
	p.malla.layers = capa
	p.esqueleto.add_child(p.malla)
	p.malla.skeleton = NodePath("..")
	for i in p.malla.mesh.get_surface_count():
		p.malla.set_surface_override_material(i, _material(p.malla.mesh.surface_get_name(i), receta_))
	p.poner_colores(receta_)
	EquipoPuesto.colgar(p, completa, capa)
	ArmazonPersonaje.copiar(p.esqueleto, p._nodos)
	rig["personaje"] = p
	return rig


## La malla de esta receta. Si no está lista la arma ahora mismo (y espera si otro hilo la estaba armando).
static func malla_de(r: Dictionary) -> ArrayMesh:
	var clave := _clave(r)
	var ya := _guardada(clave)
	if ya != null:
		return ya
	var datos: Array
	if _tareas.has(clave):
		Hilos.esperar(_tareas[clave][0])
		datos = _tareas[clave][1]
		_tareas.erase(clave)
	else:
		_calcular(r, _leer_prendas(r), datos)
	return _a_malla(clave, datos)


## Empieza a armarla en otro hilo (llamar desde el hilo principal). También carga sus materiales.
static func preparar(r: Dictionary) -> void:
	r = EquipoPuesto.sin_equipo(r)
	var clave := _clave(r)
	if _tareas.has(clave) or _guardada(clave) != null:
		return
	var datos := []
	var prendas := _leer_prendas(r)
	for s in ["piel", "pelo", "tela"]:
		_material(s, r)
	_tareas[clave] = [WorkerThreadPool.add_task(_calcular.bind(r.duplicate(), prendas, datos), false, "personaje barato"), datos]


static func esta_lista(r: Dictionary) -> bool:
	r = EquipoPuesto.sin_equipo(r)
	var clave := _clave(r)
	if _tareas.has(clave):
		if not WorkerThreadPool.is_task_completed(_tareas[clave][0]):
			return false
		Hilos.esperar(_tareas[clave][0])
		var datos: Array = _tareas[clave][1]
		_tareas.erase(clave)
		_a_malla(clave, datos)
		return true
	return _guardada(clave) != null


## Lee de una vez todos los cuerpos y toda la ropa que exista (pantalla de carga).
static func precargar() -> void:
	for c in PersonajeDetalle.CARA_NORMAL:
		for lugar in PersonajeDetalle.LUGARES_ROPA:
			for o in CatalogoPersonajes.OPCIONES.get(lugar, []):
				_leer_prendas({"cuerpo": c, lugar: o[0]})
		_cuerpo({"cuerpo": c})


## Cambia los colores (y la infección, si la receta trae "zombi") sin rehacer nada.
func poner_colores(r: Dictionary) -> void:
	r = EquipoPuesto.sin_equipo(r)
	receta = r
	var z: Dictionary = r.get("zombi", {})
	var pelo: Color = r.get("color_pelo", PersonajeDetalle.PELO_BASE)
	malla.set_instance_shader_parameter("colores_cuerpo", Vector4i(_n(r.get("piel", PersonajeDetalle.PIEL_BASE)),
		_n(Color(String(z["iris"])) if z.has("iris") else r.get("ojos", Color(0.30, 0.19, 0.10))), _n(pelo), _n(r.get("color_barba", pelo))))
	malla.set_instance_shader_parameter("color2_pelo", _n(r.get("color2_pelo", pelo)))
	var t: Array[int] = []
	for n_lugar in LUGARES_TELA.size():
		var lugar := _lugar(n_lugar, r)
		var fabrica: Array = _datos(lugar, r).get("colores", [])
		for i in (1 if lugar == "lentes" else 3):
			var c = r.get("color%s_%s" % [["", "2", "3"][i], lugar], Color(String(fabrica[i])) if i < fabrica.size() else Color.WHITE)
			t.append(_n(c if z.is_empty() else Zombificar.color_sucio(c, z)))
	for i in 4:
		malla.set_instance_shader_parameter("colores_" + "abcd"[i], Vector4i(t[i * 4], t[i * 4 + 1], t[i * 4 + 2], t[i * 4 + 3]))
	malla.set_instance_shader_parameter("infeccion", Vector4(z.get("enfermo", 0.0), z.get("sangre", 0.0), z.get("mugre", 0.0), z.get("semilla", 0.0)))
	malla.set_instance_shader_parameter("mirada", Vector4(z.get("ojos", 0.0), z.get("brillo", 0.0), z.get("podrido", 0.0),
		z.get("tipo_ojos", 0.0) + 10.0 * z.get("ojo_muerto", 0)))
	malla.set_instance_shader_parameter("dibujos", Vector4(CatalogoPersonajes.numero("dibujo_torso", r.get("dibujo_torso", "")),
		CatalogoPersonajes.numero("dibujo_piernas", r.get("dibujo_piernas", "")), CatalogoPersonajes.numero("marca", r.get("marca", "")), PersonajeDetalle.semilla_marca(r)))
	var tatuaje := TatuajesPersonaje.datos(r)
	malla.set_instance_shader_parameter("tatuaje", tatuaje[0])
	malla.set_instance_shader_parameter("tatuaje_matriz", tatuaje[1])


var _dueno: Node  # el infectado o vecino que mueve las articulaciones
var _dueno_buscado := false

func _process(_delta: float) -> void:
	# De lejos la postura se copia cada 2 o 4 fotogramas: no se nota y son muchos personajes
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		_turno += 1
		var d := cam.global_position.distance_squared_to(global_position)
		if (d > 3600.0 and _turno % 4 != 0) or (d > 900.0 and _turno % 2 != 0):
			return
		if Ajustes.con_ahorro("guiones_justos") and _copias > 3:
			if not _dueno_buscado:
				_dueno_buscado = true
				_dueno = get_parent()
				while _dueno != null and not ("cuadro_saltado" in _dueno):
					_dueno = _dueno.get_parent()
			# En este fotograma nadie movió sus articulaciones, o la cámara no lo enfoca
			if _dueno != null and _dueno.cuadro_saltado == Engine.get_process_frames():
				return
			if d > 196.0 and _turno % 6 != 0 and not cam.is_position_in_frustum(global_position + Vector3.UP):
				return
	_copias += 1
	ArmazonPersonaje.copiar(esqueleto, _nodos)


# ---------------------------------------------------------------- materiales

static func _n(c: Color) -> int:
	return c.to_rgba32() >> 8


static func _cuerpo(r: Dictionary) -> CuerpoPersonaje:
	return load("res://assets/personajes/cuerpos/%s.res" % r.get("cuerpo", "neutro"))


static func _cara(r: Dictionary) -> String:
	return r.get("cara", PersonajeDetalle.CARA_NORMAL[r.get("cuerpo", "neutro")])


static func _material(superficie: String, r: Dictionary) -> ShaderMaterial:
	var clave := superficie
	match superficie:
		"piel": clave += "|%s|%s" % [r.get("cuerpo", "neutro"), _cara(r).get_slice("~", 0)]
		"pelo":
			for l in LUGARES_PELO:
				clave += "|" + r.get(l, "")
		"tela":
			for l in LUGARES_TELA + ["estampa", "cuello"]:
				clave += "|" + r.get(l, "")
	if _materiales.has(clave):
		return _materiales[clave]
	var m := ShaderMaterial.new()
	_materiales[clave] = m
	match superficie:
		"piel":
			m.shader = _s_piel
			m.set_shader_parameter("tatuajes", TatuajesPersonaje.textura())
			for t in ["color", "normal", "orm"]:
				_textura(m, "cuerpo_" + t, "%s_cuerpo_%s" % [r.get("cuerpo", "neutro"), t])
				_textura(m, "cabeza_" + t, "%s_cabeza_%s" % [PersonajeDetalle.CARA_DE[_cara(r).get_slice("~", 0)], t])
		"pelo":
			m.shader = _s_pelo
			for i in 3:
				var nombre := "%s_%s" % [LUGARES_PELO[i], r.get(LUGARES_PELO[i], "")]
				nombre = _datos(LUGARES_PELO[i], r).get("textura", nombre)
				_textura(m, "mechones_%d" % i, nombre + "_color")
				_textura(m, "normal_%d" % i, nombre + "_normal")
		"tela":
			m.shader = _s_tela
			for i in 5:
				var nombre := "%s_%s" % [_lugar(i, r), r.get(_lugar(i, r), "")]
				_textura(m, "detalle_%d" % i, nombre + "_color")
				_textura(m, "zonas_%d" % i, nombre + "_zonas")
				_textura(m, "normal_%d" % i, nombre + "_normal")
			var datos := _datos("torso", r)
			if r.get("estampa", "") != "" and datos.has("estampa_caja") and _textura(m, "estampa", "estampa_" + r["estampa"]):
				var q: Array = datos["estampa_caja"]
				m.set_shader_parameter("estampa_caja", CatalogoPersonajes.caja_estampa(r["estampa"], q))
	return m


static func _textura(m: ShaderMaterial, uniforme: String, nombre: String) -> bool:
	var ruta := TEXTURAS + nombre + ".webp"
	if not ResourceLoader.exists(ruta):
		return false
	m.set_shader_parameter(uniforme, load(ruta))
	return true


## La bufanda va en el sitio de la mochila (el material tiene 5 telas): quien lleva mochila no la muestra de lejos.
static func _lugar(i: int, r: Dictionary) -> String:
	return "cuello" if i == 3 and r.get("espalda", "") == "" else LUGARES_TELA[i]


## Los "datos" que trae la pieza elegida en un lugar ({} si no hay pieza).
static func _datos(lugar: String, r: Dictionary) -> Dictionary:
	if lugar in PersonajeDetalle.LUGARES_ROPA:
		return _leer_prendas({"cuerpo": r.get("cuerpo", "neutro"), lugar: r.get(lugar, "")}).get(lugar, {}).get("datos", {})
	var p := _pieza(lugar, r)
	return p.datos if p != null else {}


static func _pieza(lugar: String, r: Dictionary) -> PiezaPersonaje:
	var ruta := PIEZAS + "%s_%s.res" % [lugar, r.get(lugar, "")]
	return load(ruta) if r.get(lugar, "") != "" and ResourceLoader.exists(ruta) else null


# ---------------------------------------------------------------- caché de mallas

static func _clave(r: Dictionary) -> String:
	var s: String = r.get("cuerpo", "neutro") + "|" + _cara(r)
	for l in LUGARES_PELO + LUGARES_TELA + ["cuello"]:
		s += "|" + r.get(l, "")
	if r.get("agarre", "") != "":
		s += "|" + r["agarre"]
	return s


static func _guardada(clave: String) -> ArrayMesh:
	var ref: WeakRef = _mallas.get(clave)
	return ref.get_ref() if ref != null else null


static func _a_malla(clave: String, superficies: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	for s in superficies:   # sin ARRAY_FLAG_COMPRESS_ATTRIBUTES: con huesos la malla se deforma
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s[1], [], s[2])
		m.surface_set_name(m.get_surface_count() - 1, s[0])
	_mallas[clave] = weakref(m)
	_recientes.append(m)
	if _recientes.size() > RECIENTES:
		_recientes.pop_front()
	return m


# ---------------------------------------------------------------- armado (puede correr en otro hilo)

## La ropa viene en ArrayMesh: sus números están en la tarjeta gráfica y se piden desde el hilo principal, una vez.
static func _leer_prendas(r: Dictionary) -> Dictionary:
	var s := {}
	for lugar in PersonajeDetalle.LUGARES_ROPA:
		var op: String = r.get(lugar, "")
		var nombre := "%s_%s_%s" % [lugar, op, r.get("cuerpo", "neutro")]
		if lugar == "cuello" and r.get("espalda", "") != "":
			continue
		if op == "" or not (_prendas.has(nombre) or ResourceLoader.exists(PIEZAS + nombre + ".res")):
			continue
		if not _prendas.has(nombre):
			var malla_: ArrayMesh = load(PIEZAS + nombre + ".res")
			var datos: Dictionary = malla_.get_meta(&"datos", {})
			var partes := []
			for i in malla_.get_surface_count():
				if malla_.surface_get_name(i) in datos.get("vidrio", []):
					continue
				var a := malla_.surface_get_arrays(i)
				var lods := {}
				for l in RenderingServer.mesh_get_surface(malla_.get_rid(), i).get("lods", []):
					var crudo: PackedByteArray = l["index_data"]
					var corto: bool = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() <= 65536
					var idx := PackedInt32Array()
					if corto:
						idx.resize(crudo.size() / 2)
						for k in idx.size():
							idx[k] = crudo.decode_u16(k * 2)
					else:
						idx = crudo.to_int32_array()
					lods[l["edge_length"]] = idx
				partes.append({"arreglos": a, "lods": lods})
			_prendas[nombre] = {"partes": partes, "datos": datos, "nombre": nombre}
		s[lugar] = _prendas[nombre]
	var bota: float = s.get("pies", {}).get("datos", {}).get("tapado", {}).get("corta", 0.0)
	if bota > 0.0 and s.has("piernas"):   # el pantalón va adentro de la caña (igual que PersonajeDetalle._vestir)
		var corto: String = s["piernas"]["nombre"] + "@corta"
		if not _prendas.has(corto):
			var partes := []
			for p in s["piernas"]["partes"]:
				var a: Array = (p["arreglos"] as Array).duplicate()
				a[Mesh.ARRAY_INDEX] = RopaInvierno.sobre(a[Mesh.ARRAY_INDEX], a[Mesh.ARRAY_VERTEX], bota)
				var lods := {}
				for d in p["lods"]:
					lods[d] = RopaInvierno.sobre(p["lods"][d], a[Mesh.ARRAY_VERTEX], bota)
				partes.append({"arreglos": a, "lods": lods})
			_prendas[corto] = {"partes": partes, "datos": s["piernas"]["datos"], "nombre": corto}
		s["piernas"] = _prendas[corto]
	if s.has("cuello") and s.has("torso"):   # la bufanda, por fuera del abrigo
		var encima: String = "%s@%s" % [s["cuello"]["nombre"], s["torso"]["nombre"]]
		if not _prendas.has(encima):
			var telas: Array = s["torso"]["partes"].map(func(p): return p["arreglos"])
			var partes := []
			for p in s["cuello"]["partes"]:
				var a: Array = (p["arreglos"] as Array).duplicate()
				a[Mesh.ARRAY_VERTEX] = RopaInvierno.adelantar(a[Mesh.ARRAY_VERTEX], telas)
				partes.append({"arreglos": a, "lods": p["lods"]})
			_prendas[encima] = {"partes": partes, "datos": s["cuello"]["datos"], "nombre": encima}
		s["cuello"] = _prendas[encima]
	return s


## Junta todo en arreglos. salida queda con [[nombre, arreglos, lods]...]. No toca la escena.
static func _calcular(r: Dictionary, prendas: Dictionary, salida: Array) -> void:
	_mutex.lock()
	var c := _cuerpo(r)
	var cara := _cara(r)
	var tapado := {}
	for lugar in prendas:   # lo mismo que PersonajeDetalle._vestir
		var t: Dictionary = prendas[lugar]["datos"].get("tapado", {})
		tapado["manga"] = maxf(tapado.get("manga", 0.0), t.get("manga", 0.0))
		tapado["pierna"] = maxf(tapado.get("pierna", 0.0), t.get("pierna", 0.0))
		tapado["pie"] = minf(tapado.get("pie", 2.0), t.get("pie", 2.0))
		if t.has("tronco"):
			var a: Array = tapado.get("tronco", t["tronco"])
			tapado["tronco"] = [minf(a[0], t["tronco"][0]), maxf(a[1], t["tronco"][1])]
		if t.has("costado"):
			tapado["costado"] = t["costado"]
		if t.has("axila"):
			tapado["axila"] = t["axila"]
	var piel := [_parte_cuerpo(c, tapado, prendas), _parte_manos(c, r.get("agarre", "")), _parte_cabeza(c, cara), _parte_ojos(c, cara)]
	_unir("piel", piel, false, salida)
	var pelos := []
	var forma_pelo := ""
	var som := _pieza("sombrero", r)
	var sin_barba := false
	if som != null:
		forma_pelo = som.datos.get("pelo", "aplastado")
		sin_barba = som.datos.get("barba", "") == "nada"
	for i in 3:
		var p := _pieza(LUGARES_PELO[i], r)
		if p != null and not (i == 0 and forma_pelo == "nada") and not (i == 2 and sin_barba):
			pelos.append(_parte_pieza(p, c, cara, forma_pelo if i == 0 else "", LUGARES_PELO[i], i, p.datos.get("corte", 0.0)))
	_unir("pelo", pelos, true, salida)
	var telas := []
	for i in LUGARES_TELA.size():
		var lugar := _lugar(i, r)
		if prendas.has(lugar):
			telas.append(_parte_prenda(prendas[lugar], lugar, i, prendas.get("torso", {}) if lugar == "piernas" else {}))
		elif lugar in PersonajeDetalle.LUGARES_CABEZA:
			var p := _pieza(lugar, r)
			if p != null:
				telas.append(_parte_pieza(p, c, cara, "", lugar, i, 0.0))
	_unir("tela", telas, true, salida)
	_mutex.unlock()


static func _parte_cuerpo(c: CuerpoPersonaje, tapado: Dictionary, prendas := {}) -> Dictionary:
	var nombres := prendas.values().map(func(p): return p["nombre"] if p["nombre"].get_slice("_", 0) != "espalda" else "")
	var clave := "cuerpo|%s|%s|%s" % [c.nombre, tapado, nombres]
	if not _partes.has(clave):
		var ver := c._visibles(tapado)
		# Primero se quita lo tapado y después se simplifica: así todos los triángulos se gastan en piel que se ve
		var p := _recortar(c.arreglos, [c._filtrar(c.arreglos[Mesh.ARRAY_INDEX], ver)], 0.0)
		if p["v"].size() > 0:
			_simplificar(p, CUPO["cuerpo"], ERROR_PIEL)
		for lugar in prendas:
			if lugar != "espalda":
				_meter_bajo(p, prendas[lugar], 1.0, true)
		_partes[clave] = p
	return _partes[clave]


## Con pocos triángulos la tela se hunde entre vértice y vértice y la piel asoma: donde hay tela encima, la piel se
## mete hacia adentro (2 cm en brazos y piernas, 4,5 en la panza).
static func _meter_bajo(p: Dictionary, prenda: Dictionary, cuanto := 1.0, es_piel := false) -> void:
	const CELDA := 0.035
	var tela := {}   # celda -> puntos de la tela
	for parte in prenda["partes"]:
		for g: Vector3 in parte["arreglos"][Mesh.ARRAY_VERTEX]:
			var k := Vector3i((g / CELDA).floor())
			if not tela.has(k):
				tela[k] = PackedVector3Array()
			tela[k].append(g)
	var v: PackedVector3Array = p["v"]
	for i in v.size():
		var n: Vector3 = p["n"][i]
		var k := Vector3i(((v[i] + n * 0.012) / CELDA).floor())
		var tapada := false
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					if tapada or not tela.has(k + Vector3i(x, y, z)):
						continue
					for g: Vector3 in tela[k + Vector3i(x, y, z)]:
						var d := g - v[i]
						var alto := d.dot(n)
						# al costado de la tela (justo debajo de una manga) la piel se queda en su sitio
						if alto > 0.0 and d.length_squared() < 0.0022 and d.length_squared() - alto * alto < 0.0003:
							tapada = true
							break
		if tapada:
			var tronco := 0.0   # Cadera, Tronco y Pecho son los huesos 0, 1 y 2
			for j in 4:
				if p["b"][i * 4 + j] <= 2:
					tronco += p["w"][i * 4 + j]
			# el antebrazo es otra malla y no se hunde: cerca del codo (0,61) el brazo tampoco, o queda un hueco
			var codo := smoothstep(0.40, 0.54, p["c"][i].r) if es_piel else 0.0
			v[i] -= n * lerpf(0.02, 0.045, tronco) * cuanto * (1.0 - codo)
	p["v"] = v


## Antebrazos y manos: vienen con todo el detalle, se simplifican aquí.
## agarre: "arma" o "megafono" son manos cerradas ya hechas (tools/aldeas/manos.gd); si no, los dedos estirados.
static func _parte_manos(c: CuerpoPersonaje, agarre := "") -> Dictionary:
	var clave := "manos|" + c.nombre + agarre
	if not _partes.has(clave):
		var p: Dictionary
		if agarre != "":
			p = (load("res://assets/aldeas/manos/%s_%s.res" % [agarre, c.nombre]) as Resource).get_meta("parte").duplicate(true)
		else:
			p = _recortar(c.arreglos, [c.indices_manos], 0.0)
			_simplificar(p, CUPO["manos"])
		var alto: float = c.art["CodoDer"].y
		var largo: float = (ArmazonPersonaje.CODO_BRAZO.y - ArmazonPersonaje.AGARRE_BRAZO.y) * c.escala_brazo
		for i in p["v"].size():
			p["uv2"][i].y = smoothstep(0.55, 0.95, (alto - p["v"][i].y) / largo)
		_partes[clave] = p
	return _partes[clave]


static func _parte_cabeza(c: CuerpoPersonaje, cara: String) -> Dictionary:
	var clave := "cabeza|%s|%s" % [c.nombre, cara]
	if not _partes.has(clave):
		_partes[clave] = _parte_forma(c.cabeza, 0, cara, CUPO["cabeza"], 1.0)
	return _partes[clave]


static func _parte_ojos(c: CuerpoPersonaje, cara: String) -> Dictionary:
	var clave := "ojos|%s|%s" % [c.nombre, cara]
	if not _partes.has(clave):
		var p := _parte_forma(c.cabeza, 1, cara, 100000, 2.0)
		_simplificar(p, CUPO["ojos"])
		for i in p["v"].size():   # UV2.y dice cuál de los dos es (a un infectado se le puede morir uno)
			p["uv2"][i].y = 1.0 if p["v"][i].x > 0.0 else 0.0
		_partes[clave] = p
	return _partes[clave]


static func _parte_forma(pieza: PiezaPersonaje, i: int, forma: String, cupo: int, marca: float) -> Dictionary:
	var a: Array = (pieza.partes[i]["arreglos"] as Array).duplicate()
	a[Mesh.ARRAY_VERTEX] = pieza.vertices(i, forma)
	if not pieza.forma_de(forma).is_empty() and pieza.forma_de(forma)[i].has("n"):
		a[Mesh.ARRAY_NORMAL] = pieza.forma_de(forma)[i]["n"]
	return _recortar(a, _niveles(a[Mesh.ARRAY_INDEX], pieza.partes[i].get("lods", {}), cupo), marca)


static func _parte_prenda(prenda: Dictionary, lugar: String, marca: int, encima := {}) -> Dictionary:
	var clave: String = "prenda|%s|%s" % [prenda["nombre"], encima.get("nombre", "")]
	if not _partes.has(clave):
		var n: int = prenda["partes"].size()
		var trozos := []
		for p in prenda["partes"]:
			var a: Array = (p["arreglos"] as Array).duplicate()
			var de_cerca := _sin(a[Mesh.ARRAY_INDEX], _vuelta(a))
			a[Mesh.ARRAY_INDEX] = de_cerca
			# el último nivel de la ropa ya no tiene forma (0,3 a 0,6 m de error): se usa, pero solo desde lejos
			var hechos := _versiones(a)
			var lods := {}
			for d: float in hechos:
				lods[d if d < 0.2 else 0.2 + d * 0.01] = hechos[d]
			trozos.append(_recortar(a, _niveles(de_cerca, lods, CUPO[lugar] / n, ERROR_ROPA), marca))
		if not encima.is_empty():   # el short va por debajo de la remera
			for t in trozos:
				_meter_bajo(t, encima, 0.5)
		_partes[clave] = _juntar(trozos)
	return _partes[clave]


## Los dobladillos tienen una vuelta para adentro a 4 mm de la tela. Con pocos triángulos esa vuelta asoma por delante
## (manchas oscuras en el borde), así que aquí se quita: 1 = punto con tela de espaldas a él, un poco más afuera.
static func _vuelta(a: Array) -> PackedByteArray:
	const CELDA := 0.008
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var s := PackedByteArray()
	s.resize(v.size())
	if a[Mesh.ARRAY_COLOR] == null:
		return s
	var sombra: PackedColorArray = a[Mesh.ARRAY_COLOR]   # la vuelta se pinta más oscura que la tela: así se reconoce
	var celdas := {}
	for i in v.size():
		var k := Vector3i((v[i] / CELDA).floor())
		if not celdas.has(k):
			celdas[k] = PackedInt32Array()
		celdas[k].append(i)
	for i in v.size():
		# el punto de tela que tapa a una vuelta está justo detrás de su normal
		var k := Vector3i(((v[i] - n[i] * 0.004) / CELDA).floor())
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					if s[i] == 1 or not celdas.has(k + Vector3i(x, y, z)):
						continue
					for j: int in celdas[k + Vector3i(x, y, z)]:
						if sombra[j].r > sombra[i].r * 1.3 and n[j].dot(n[i]) < -0.5 and (v[j] - v[i]).dot(n[j]) > 0.002 and v[j].distance_squared_to(v[i]) < 0.00015 and _juntos(a, i, j):
							s[i] = 1
							break
	return s


## Si dos puntos se mueven con los mismos huesos. El ruedo de la manga apoya en el costado del cuerpo y parecía su vuelta:
## se quitaba ese trozo de tela y al levantar el brazo quedaba un agujero en la axila.
static func _juntos(a: Array, i: int, j: int) -> bool:
	var igual := 0.0
	for x in 4:
		for y in 4:
			if a[Mesh.ARRAY_BONES][i * 4 + x] == a[Mesh.ARRAY_BONES][j * 4 + y]:
				igual += minf(a[Mesh.ARRAY_WEIGHTS][i * 4 + x], a[Mesh.ARRAY_WEIGHTS][j * 4 + y])
	return igual > 0.5


static func _sin(idx: PackedInt32Array, quitar: PackedByteArray) -> PackedInt32Array:
	var s := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if quitar[idx[t]] + quitar[idx[t + 1]] + quitar[idx[t + 2]] == 0:
			s.append_array(idx.slice(t, t + 3))
	return s


## Pieza de cabeza: se mueve con la cabeza de este cuerpo y cara, igual que PersonajeDetalle.malla_acomodada.
static func _parte_pieza(pieza: PiezaPersonaje, c: CuerpoPersonaje, cara: String, forma: String, lugar: String, marca: int, corte: float) -> Dictionary:
	var clave := "pieza|%s|%s|%s|%s" % [pieza.nombre, c.nombre, cara, forma]
	if _partes.has(clave):
		return _partes[clave]
	var neutro := _cuerpo({})
	var desde := neutro.cabeza.vertices(0, "comun")
	var hasta := c.cabeza.vertices(0, cara)
	var trozos := []
	for i in pieza.partes.size():
		# cejas y bigote son chicos: alcanzan las versiones que ya trae la pieza
		var chica: bool = lugar in LUGARES_PELO and (pieza.partes[i]["arreglos"][Mesh.ARRAY_INDEX] as PackedInt32Array).size() < 2000 * 3
		var parte: Dictionary = _ralear(pieza, i, forma, CUPO[lugar], true) if lugar in LUGARES_PELO and not chica else pieza.partes[i]
		if parte["nombre"] in pieza.datos.get("vidrio", []):
			continue
		var a: Array = (parte["arreglos"] as Array).duplicate()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if lugar not in LUGARES_PELO:
			v = pieza.vertices(i, forma)
			if not pieza.forma_de(forma).is_empty() and pieza.forma_de(forma)[i].has("n"):
				a[Mesh.ARRAY_NORMAL] = pieza.forma_de(forma)[i]["n"]
		v = v.duplicate()
		if chica:   # la piel simplificada queda un poco más afuera: que no los tape
			for x in v.size():
				v[x] += a[Mesh.ARRAY_NORMAL][x] * 0.0015
		var ancla: PackedInt32Array = parte["ancla"]
		var peso: PackedFloat32Array = parte["ancla_peso"]
		var k := ancla.size() / v.size()
		var j := 0
		for x in v.size():
			for y in k:
				v[x] += (hasta[ancla[j]] - desde[ancla[j]]) * peso[j]
				j += 1
		if pieza.nombre == "sombrero_pasamontanas":
			var d := PackedVector3Array()
			d.resize(v.size())
			for x in v.size():
				d[x] = v[x] - (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[x]
			RopaInvierno.despejar(parte, d, c, cara, 0.007)
			for x in v.size():
				v[x] = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[x] + d[x]
		if lugar == "sombrero" and pieza.nombre != "sombrero_mono":   # un poco más grande que en detalle: que el pelo simplificado no lo atraviese
			var caja := AABB(v[0], Vector3.ZERO)
			for x in v.size():
				caja = caja.expand(v[x])
			var centro := caja.get_center() - Vector3(0, caja.size.y * 0.5, 0)
			for x in v.size():
				v[x] += (v[x] - centro).normalized() * 0.009
		a[Mesh.ARRAY_VERTEX] = v
		trozos.append(_recortar(a, _niveles(a[Mesh.ARRAY_INDEX], parte.get("lods", {}), 700 if chica else CUPO_DE.get(pieza.nombre, CUPO[lugar]) / pieza.partes.size()), marca, corte * (0.45 if chica or not parte.has("casco") else (0.75 if lugar == "barba" else 1.0))))
		if parte.has("casco"):
			trozos.append(_casco(pieza, i, parte["casco"], c, cara, marca, corte))
	_partes[clave] = _juntar(trozos)
	return _partes[clave]


# ---------------------------------------------------------------- pelo con pocos triángulos

## El pelo es un casquete pegado al cráneo y cientos de mechones sueltos (tiras). Simplificarlo como una malla
## cualquiera borra mechones y deja calvas, así que se rehace: el casquete se vuelve a sacar de los triángulos de la
## cabeza simple (_casco), y quedan menos mechones pero más anchos, cada uno con solo 6 triángulos.
## Las cejas son muy chicas para eso: su casquete solo se simplifica.
static func _ralear(pieza: PiezaPersonaje, i: int, forma: String, cupo: int, de_cabeza: bool) -> Dictionary:
	var clave := "ralo|%s|%d|%s" % [pieza.nombre, i, forma]
	if _partes.has(clave):
		return _partes[clave]
	var a: Array = (pieza.partes[i]["arreglos"] as Array).duplicate()
	var v := pieza.vertices(i, forma).duplicate()   # los Packed van por referencia: sin copia se deformaría la pieza
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	if not pieza.forma_de(forma).is_empty() and pieza.forma_de(forma)[i].has("n"):
		n = pieza.forma_de(forma)[i]["n"]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# 1. separar en trozos (los que no comparten ningún vértice)
	var padre := PackedInt32Array(range(v.size()))
	for t in range(0, idx.size(), 3):
		var r := _raiz(padre, idx[t])
		padre[_raiz(padre, idx[t + 1])] = r
		padre[_raiz(padre, idx[t + 2])] = r
	var trozos := {}   # raíz -> [área, índices]
	for t in range(0, idx.size(), 3):
		var r := _raiz(padre, idx[t])
		if not trozos.has(r):
			trozos[r] = [0.0, PackedInt32Array()]
		trozos[r][0] += (v[idx[t + 1]] - v[idx[t]]).cross(v[idx[t + 2]] - v[idx[t]]).length()
		for k in 3:
			trozos[r][1].append(idx[t + k])
	var orden := trozos.values()
	orden.sort_custom(func(p, q): return p[0] > q[0])
	var mechones := orden.filter(func(p): return p[1].size() <= 50 * 3)
	var cascos := orden.filter(func(p): return p[1].size() > 50 * 3).slice(0, 3)
	var casco_cabeza := PackedInt32Array()
	var grandes := cascos.filter(func(p): return p[1].size() > 500 * 3)
	var suma := 0
	for t in grandes:
		suma += t[1].size() / 3
	if de_cabeza and suma > 1000:
		cascos = cascos.filter(func(p): return p[1].size() <= 500 * 3)
		for t in grandes:
			casco_cabeza.append_array(t[1])
		if mechones.is_empty():   # rapado: tres capas de pelitos; alcanza con la más tupida
			var tupido := 0.0
			for t in orden:
				var alfa := 0.0
				for x in t[1]:
					alfa += a[Mesh.ARRAY_COLOR][x].a / t[1].size()
				if alfa > tupido:
					tupido = alfa
					casco_cabeza = t[1]
	# 2. los cascos, simplificados y un pelín más afuera (con menos triángulos cortarían el cráneo)
	var cerca := PackedInt32Array()
	var medio := PackedInt32Array()
	var lejos := PackedInt32Array()
	var para_cascos := cupo if mechones.is_empty() else int(cupo * (0.38 if de_cabeza else 0.75))
	for casco in cascos:
		var usados := {}
		for x in casco[1]:
			usados[x] = true
		for x in usados:
			v[x] += n[x] * 0.0025
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = v
		b[Mesh.ARRAY_NORMAL] = n
		b[Mesh.ARRAY_TEX_UV] = uv
		b[Mesh.ARRAY_INDEX] = casco[1]
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, b)
		im.generate_lods(25.0, 60.0, [])
		var versiones := {}
		for k in im.get_surface_lod_count(0):
			versiones[im.get_surface_lod_size(0, k)] = im.get_surface_lod_indices(0, k)
		cerca.append_array(_niveles(casco[1], versiones, para_cascos / cascos.size())[0])
		medio.append_array(_niveles(casco[1], versiones, para_cascos / cascos.size() / 2)[0])
		lejos.append_array(_niveles(casco[1], versiones, 60)[0])
	# 3. los mechones: los más grandes y una muestra pareja del resto
	var caben := mini(mechones.size(), maxi(8, (cupo - cerca.size() / 3) / 6))
	var ancho := clampf(sqrt(float(mechones.size()) / maxi(caben, 1)), 1.0, 1.15 if casco_cabeza.is_empty() else 1.7)   # en bigote y cejas, ensanchar los vuelve granos de café
	for k in caben:
		var m: PackedInt32Array = mechones[int(pow(float(k) / caben, 1.35) * mechones.size())][1]
		if casco_cabeza.is_empty():   # bigote, chiva, cejas: que no los tape la piel simplificada
			var sale := {}
			for x in m:
				sale[x] = true
			for x in sale:
				v[x] += n[x] * 0.002
		var tira := _tira(m, v, uv, ancho)
		cerca.append_array(tira)
		if k % 2 == 0:
			medio.append_array(tira)
		if k % 6 == 0:
			lejos.append_array(tira)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = cerca
	var parte: Dictionary = pieza.partes[i].duplicate()
	parte["arreglos"] = a
	parte["lods"] = {0.03: medio, 0.09: lejos}
	if not casco_cabeza.is_empty():
		parte["casco"] = casco_cabeza
	_partes[clave] = parte
	return parte


## El casquete con los mismos triángulos de la cabeza simple, apenas afuera: nunca se cruza con la piel.
## Cada vértice de la cabeza copia la textura y la cantidad de pelo del vértice del casquete que nació de él.
static func _casco(pieza: PiezaPersonaje, i: int, idx: PackedInt32Array, c: CuerpoPersonaje, cara: String, marca: int, corte: float) -> Dictionary:
	var de: Array = pieza.partes[i]["arreglos"]
	var ancla: PackedInt32Array = pieza.partes[i]["ancla"]
	var peso: PackedFloat32Array = pieza.partes[i]["ancla_peso"]
	var por_vertice := {}   # vértice de la cabeza -> [vértices del casquete]
	var k: int = ancla.size() / de[Mesh.ARRAY_VERTEX].size()
	var vistos := {}
	for x in idx:
		if vistos.has(x):
			continue
		vistos[x] = true
		for j in k:
			if peso[x * k + j] > 0.95:
				var h := ancla[x * k + j]
				if por_vertice.has(h):
					por_vertice[h].append(x)
				else:
					por_vertice[h] = [x]
	var a: Array = c.cabeza.partes[0]["arreglos"]
	var v := c.cabeza.vertices(0, cara)
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	if not c.cabeza.forma_de(cara).is_empty() and c.cabeza.forma_de(cara)[0].has("n"):
		n = c.cabeza.forma_de(cara)[0]["n"]
	var uv: PackedVector2Array = de[Mesh.ARRAY_TEX_UV]
	var col: PackedColorArray = de[Mesh.ARRAY_COLOR]
	var s := []
	s.resize(Mesh.ARRAY_MAX)
	for t in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
		s[t] = PackedVector3Array()
	s[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	s[Mesh.ARRAY_COLOR] = PackedColorArray()
	var huesos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	var hechos := {}
	var niveles := []
	for nivel: PackedInt32Array in _niveles(a[Mesh.ARRAY_INDEX], c.cabeza.partes[0].get("lods", {}), CUPO["cabeza"]):
		var salen := PackedInt32Array()
		for t in range(0, nivel.size(), 3):
			var guia := -1   # el primer vértice con pelo: los otros dos toman la vuelta de textura más cercana
			for q in 3:
				if por_vertice.has(nivel[t + q]):
					guia = por_vertice[nivel[t + q]][0]
					break
			if guia < 0:
				continue
			for q in 3:
				var h := nivel[t + q]
				var u := uv[guia]
				var tono := Color(col[guia], 0.0)
				if por_vertice.has(h):
					var mejor := INF
					for x: int in por_vertice[h]:
						for vuelta in [0.0, -2.0, 2.0, -5.0, 5.0]:
							var lejos := absf(uv[x].x + vuelta - uv[guia].x)
							if lejos < mejor:
								mejor = lejos
								u = uv[x] + Vector2(vuelta, 0.0)
								tono = col[x]
				var clave := [h, roundi(u.x * 200.0), roundi(u.y * 200.0)]
				if not hechos.has(clave):
					hechos[clave] = s[Mesh.ARRAY_VERTEX].size()
					s[Mesh.ARRAY_VERTEX].append(v[h] + n[h] * 0.002)
					s[Mesh.ARRAY_NORMAL].append(n[h])
					s[Mesh.ARRAY_TEX_UV].append(u)
					s[Mesh.ARRAY_COLOR].append(tono)
					for z in 4:
						huesos.append(a[Mesh.ARRAY_BONES][h * 4 + z])
						pesos.append(a[Mesh.ARRAY_WEIGHTS][h * 4 + z])
				salen.append(hechos[clave])
		niveles.append(salen)
	s[Mesh.ARRAY_BONES] = huesos
	s[Mesh.ARRAY_WEIGHTS] = pesos
	return _recortar(s, niveles, marca, corte * 0.5)   # menos recorte: con vértices tan separados el borde se achica


static func _raiz(padre: PackedInt32Array, x: int) -> int:
	while padre[x] != x:
		x = padre[x]
	return x


## Un mechón en 6 triángulos: cuatro filas a lo largo (v de la textura), con sus dos bordes, ensanchadas.
static func _tira(m: PackedInt32Array, v: PackedVector3Array, uv: PackedVector2Array, ancho: float) -> PackedInt32Array:
	var filas := {}   # v de la textura -> [vértice de la izquierda, vértice de la derecha, todos]
	for x in m:
		var f := snappedf(uv[x].y, 0.002)
		if not filas.has(f):
			filas[f] = [x, x, []]
		if uv[x].x < uv[filas[f][0]].x:
			filas[f][0] = x
		if uv[x].x > uv[filas[f][1]].x:
			filas[f][1] = x
		filas[f][2].append(x)
	var orden := filas.keys()
	orden.sort()
	if orden.size() < 2:
		return m
	var s := PackedInt32Array()
	var antes := []
	var ultima := -1
	for k in 4:
		var cual := roundi([0.0, 0.36, 0.7, 1.0][k] * (orden.size() - 1))
		if cual == ultima:
			continue
		ultima = cual
		var fila: Array = filas[orden[cual]]
		if fila[0] != fila[1]:
			# el mechón es abovedado: al dejar solo los bordes quedaría hundido en la piel
			var centro := (uv[fila[0]].x + uv[fila[1]].x) * 0.5
			var medio: int = fila[0]
			for x: int in fila[2]:
				if absf(uv[x].x - centro) < absf(uv[medio].x - centro):
					medio = x
			var sube := (v[medio] - (v[fila[0]] + v[fila[1]]) * 0.5).limit_length(0.004)
			v[fila[0]] += sube
			v[fila[1]] += sube
			var abre := ((v[fila[1]] - v[fila[0]]) * (ancho - 1.0) * 0.5).limit_length(0.003)
			v[fila[0]] -= abre
			v[fila[1]] += abre
		if not antes.is_empty():
			s.append_array([antes[0], antes[1], fila[0], antes[1], fila[1], fila[0]])
		antes = fila
	return s


# ---------------------------------------------------------------- cuentas con mallas

## [índices de cerca, y uno por cada distancia de LEJOS], sacados de las versiones que trae la pieza.
static func _niveles(todos: PackedInt32Array, lods: Dictionary, cupo: int, error_max := INF) -> Array:
	var orden := lods.keys()
	orden.sort()
	var cerca := todos
	var error := 0.0
	for d in orden:
		if cerca.size() / 3 <= cupo or d > error_max:
			break
		cerca = lods[d]
		error = d
	var s := [cerca]
	for limite in LEJOS:
		var elegido: PackedInt32Array = s[-1]
		for d in orden:
			if d > error and d <= limite:
				elegido = lods[d]
		s.append(elegido)
	return s


## Se queda solo con los vértices que se usan.
static func _recortar(a: Array, niveles: Array, marca: float, extra := 0.0) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nuevo := PackedInt32Array()
	nuevo.resize(v.size())
	nuevo.fill(-1)
	var usados := PackedInt32Array()
	var salen := []
	for idx: PackedInt32Array in niveles:
		var s := PackedInt32Array()
		s.resize(idx.size())
		for i in idx.size():
			var x := idx[i]
			if nuevo[x] < 0:
				nuevo[x] = usados.size()
				usados.append(x)
			s[i] = nuevo[x]
		salen.append(s)
	var n := usados.size()
	var p := {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "uv": PackedVector2Array(),
		"uv2": PackedVector2Array(), "c": PackedColorArray(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "niveles": salen}
	var normal: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tan: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var hueso: PackedInt32Array = PackedInt32Array(Array(a[Mesh.ARRAY_BONES])) if not a[Mesh.ARRAY_BONES] is PackedInt32Array else a[Mesh.ARRAY_BONES]
	var peso: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	p["v"].resize(n)
	p["n"].resize(n)
	p["t"].resize(n * 4)
	p["uv"].resize(n)
	p["uv2"].resize(n)
	p["uv2"].fill(Vector2(marca, extra))
	p["c"].resize(n)
	p["b"].resize(n * 4)
	p["w"].resize(n * 4)
	for i in n:
		var x := usados[i]
		p["v"][i] = v[x]
		p["n"][i] = normal[x]
		p["uv"][i] = uv[x] if uv.size() > 0 else Vector2.ZERO
		p["c"][i] = col[x] if col.size() > 0 else Color.WHITE
		for k in 4:
			p["t"][i * 4 + k] = tan[x * 4 + k] if tan.size() > 0 else [1.0, 0.0, 0.0, 1.0][k]
			p["b"][i * 4 + k] = hueso[x * 4 + k]
			p["w"][i * 4 + k] = peso[x * 4 + k]
	return p


## Versiones con menos triángulos: error en metros -> índices.
static func _versiones(a: Array) -> Dictionary:
	var solo := []
	solo.resize(Mesh.ARRAY_MAX)
	for q in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		solo[q] = a[q]
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, solo)
	im.generate_lods(25.0, 60.0, [])
	var s := {}
	for i in im.get_surface_lod_count(0):
		s[im.get_surface_lod_size(0, i)] = im.get_surface_lod_indices(0, i)
	return s


## Crea las versiones con menos triángulos de una parte que no las trae, y la deja dentro del cupo.
static func _simplificar(p: Dictionary, cupo: int, error_max := INF) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p["v"]
	a[Mesh.ARRAY_NORMAL] = p["n"]
	a[Mesh.ARRAY_TEX_UV] = p["uv"]
	a[Mesh.ARRAY_INDEX] = p["niveles"][0]
	var lods := _versiones(a)
	a[Mesh.ARRAY_TANGENT] = p["t"]
	a[Mesh.ARRAY_COLOR] = p["c"]   # (dice qué parte del brazo es: lo usa _meter_bajo)
	a[Mesh.ARRAY_BONES] = p["b"]
	a[Mesh.ARRAY_WEIGHTS] = p["w"]
	var marca: Vector2 = p["uv2"][0]
	p.merge(_recortar(a, _niveles(p["niveles"][0], lods, cupo, error_max), marca.x, marca.y), true)


## Varias partes en una (con sus versiones de lejos).
static func _juntar(partes: Array) -> Dictionary:
	if partes.size() == 1:
		return partes[0]
	var s := {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "uv": PackedVector2Array(),
		"uv2": PackedVector2Array(), "c": PackedColorArray(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "niveles": []}
	for k in LEJOS.size() + 1:
		var idx := PackedInt32Array()
		var base := 0
		for p in partes:
			var n: Array = p["niveles"]
			for i in (n[mini(k, n.size() - 1)] as PackedInt32Array):
				idx.append(i + base)
			base += p["v"].size()
		s["niveles"].append(idx)
	for clave in ["v", "n", "t", "uv", "uv2", "c", "b", "w"]:
		for p in partes:
			s[clave].append_array(p[clave])
	return s


## Al quitar triángulos algunos quedan dados vuelta o con la luz de otro lado: se veían como manchas casi negras en
## axilas, muñecas y dobladillos. Aquí se les da la vuelta, y la luz de esos vértices se acerca a la de su cara.
static func _enderezar(p: Dictionary) -> void:
	var v: PackedVector3Array = p["v"]
	var n: PackedVector3Array = p["n"]
	var caras := PackedVector3Array()   # hacia dónde miran de verdad los triángulos de cada vértice
	caras.resize(v.size())
	var niveles: Array = p["niveles"]
	for k in niveles.size():
		var idx: PackedInt32Array = niveles[k]
		for i in range(0, idx.size(), 3):
			var x := idx[i]
			var y := idx[i + 1]
			var z := idx[i + 2]
			var g := (v[z] - v[x]).cross(v[y] - v[x])
			if g.dot(n[x] + n[y] + n[z]) < 0.0:
				idx[i + 1] = z
				idx[i + 2] = y
				g = -g
			if k == 0:
				caras[x] += g
				caras[y] += g
				caras[z] += g
		niveles[k] = idx
	for i in v.size():
		var g := caras[i].normalized()
		if g != Vector3.ZERO and g.dot(n[i]) < 0.45:
			n[i] = (n[i] * 0.4 + g).normalized()
	p["n"] = n


static func _unir(nombre: String, partes: Array, con_color: bool, salida: Array) -> void:
	if partes.is_empty():
		return
	var p := _juntar(partes)
	if p["niveles"].is_empty() or p["niveles"][0].size() == 0:
		return
	if nombre != "pelo":   # (los mechones llevan la luz torcida a propósito)
		_enderezar(p)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p["v"]
	a[Mesh.ARRAY_NORMAL] = p["n"]
	a[Mesh.ARRAY_TANGENT] = p["t"]
	a[Mesh.ARRAY_TEX_UV] = p["uv"]
	a[Mesh.ARRAY_TEX_UV2] = p["uv2"]
	if con_color:
		a[Mesh.ARRAY_COLOR] = p["c"]
	a[Mesh.ARRAY_BONES] = p["b"]
	a[Mesh.ARRAY_WEIGHTS] = p["w"]
	a[Mesh.ARRAY_INDEX] = p["niveles"][0]
	var lods := {}
	var antes: int = p["niveles"][0].size()
	for k in LEJOS.size():
		var idx: PackedInt32Array = p["niveles"][k + 1]
		if idx.size() > 0 and idx.size() < antes:
			lods[LEJOS[k]] = idx
			antes = idx.size()
	salida.append([nombre, a, lods])

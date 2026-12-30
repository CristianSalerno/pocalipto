class_name PersonajeDetalle
extends Node3D
## Un personaje en buena calidad: cuerpo, cabeza con su cara, brazos con dedos y todas las piezas.
## Se usa para el propio jugador, el retrato, "Crear personaje" y los que se ven de cerca.
##   var rig := PersonajeDetalle.construir(raiz, receta, capa)   # receta: datos/personajes/receta.gd

const BrazoGuido := preload("res://scripts/3d/brazo_guido.gd")
const ManoEnMango := preload("res://scripts/3d/armas/mano_en_mango.gd")
const AgarreCelular := preload("res://scripts/celular/agarre_celular.gd")
const PIEL_BASE := Color("#dba178")
const TEXTURAS := "res://assets/personajes/texturas/"
## Cada cara se pintó sobre un cuerpo: su textura de cabeza es la de ese cuerpo
const PIEZAS := "res://assets/personajes/piezas/"
const PELO_BASE := Color("#302321")
## Lugares de la receta: qué se pone y con qué color. El nombre del archivo es <lugar>_<opción>.res
const LUGARES_PELO := {"pelo": "color_pelo", "cejas": "color_pelo", "barba": "color_barba"}
const LUGARES_CABEZA := ["lentes", "sombrero"]
const LUGARES_ROPA := ["torso", "piernas", "pies", "pecho", "cintura", "espalda", "cuello"]
const EquipoPuesto := preload("res://scripts/3d/equipo/equipo_puesto.gd")
const CARA_DE := {"comun": "neutro", "redonda": "gordo", "huesuda": "flaco", "pera": "gorda", "caballo": "flaca", "frentudo": "enano"}
const CARA_NORMAL := {"neutro": "comun", "gordo": "redonda", "flaco": "huesuda", "gorda": "pera", "flaca": "caballo", "enano": "frentudo"}

static var _sombreador_piel: Shader = preload("res://scripts/3d/personajes/piel.gdshader")
static var _sombreador_pelo: Shader = preload("res://scripts/3d/personajes/pelo.gdshader")
static var _sombreador_tela: Shader = preload("res://scripts/3d/personajes/tela.gdshader")
static var _material_vidrio: ShaderMaterial   # uno solo para todos los lentes
static var _mallas_piezas := {}   # pieza|cuerpo|cara|forma -> WeakRef de la malla ya acomodada
static var _sombreador_ojos: Shader = preload("res://scripts/3d/personajes/ojos.gdshader")

var cuerpo: CuerpoPersonaje
var esqueleto: Skeleton3D
var brazo_izq: Node3D
var brazo_der: Node3D
var de_cabeza: Array[MeshInstance3D] = []   ## cabeza, pelo, lentes... (se esconden en primera persona)
var _nodos: Array[Node3D] = []
var _piel: Skin
var _capa := 1
var _dueno: Node = null
var _dueno_buscado := false


static func construir(raiz: Node3D, receta: Dictionary, capa := 1) -> Dictionary:
	var p := PersonajeDetalle.new()
	p.name = "Personaje"
	p.cuerpo = load("res://assets/personajes/cuerpos/%s.res" % receta.get("cuerpo", "neutro"))
	var rig := ArmazonPersonaje.articulaciones(raiz, p.cuerpo.art, p.cuerpo.escala_brazo)
	raiz.add_child(p)
	p._montar(rig, receta, capa)
	rig["personaje"] = p
	return rig


func _montar(rig: Dictionary, receta: Dictionary, capa: int) -> void:
	_capa = capa
	esqueleto = ArmazonPersonaje.esqueleto(cuerpo.art)
	add_child(esqueleto)
	for h in ArmazonPersonaje.HUESOS:
		_nodos.append(rig[ArmazonPersonaje.CLAVES[h]])
	_piel = esqueleto.create_skin_from_rest_transforms()
	var cara: String = receta.get("cara", CARA_NORMAL[cuerpo.nombre])
	var color: Color = receta.get("piel", PIEL_BASE)
	var tapado := _vestir(receta)
	var piel_cuerpo := colgar(cuerpo.malla(tapado), "Cuerpo")
	piel_cuerpo.material_override = material_piel(cuerpo.nombre + "_cuerpo", color)
	_tatuar(piel_cuerpo.material_override, receta, false)
	var cabeza := colgar(cuerpo.cabeza.malla(cara), "Cabeza")
	cabeza.set_surface_override_material(0, material_piel(CARA_DE[cara.get_slice("~", 0)] + "_cabeza", color))
	_tatuar(cabeza.get_surface_override_material(0), receta, true)
	cabeza.set_surface_override_material(1, material_ojos(receta.get("ojos", Color(0.30, 0.19, 0.10))))
	de_cabeza.append(cabeza)
	_poner_en_cabeza(receta, cara)
	var mano := material_piel(cuerpo.nombre + "_cuerpo", color)
	mano.set_shader_parameter("con_mano", true)
	_tatuar(mano, receta, false)
	for lado in ["Izq", "Der"]:
		var enganche := BoneAttachment3D.new()
		enganche.name = "Brazo" + lado
		esqueleto.add_child(enganche)
		enganche.bone_name = "Codo" + lado
		var b: Node3D = BrazoGuido.crear(lado, capa, {"piel": color})
		b.malla.mesh = cuerpo.brazo_izq if lado == "Izq" else cuerpo.brazo_der
		b._vestir({"piel": color})
		b.malla.set_surface_override_material(0, mano)
		var codo := ArmazonPersonaje.CODO_BRAZO * (Vector3(-1, 1, 1) if lado == "Izq" else Vector3.ONE)
		b.transform = Transform3D(Basis.from_scale(Vector3.ONE * cuerpo.escala_brazo), -codo * cuerpo.escala_brazo)
		enganche.add_child(b)
		RopaInvierno.vestir_brazo(b, receta)
		AgarreCelular.preparar(b)
		if lado == "Izq":
			brazo_izq = b
		else:
			brazo_der = b
	ArmazonPersonaje.copiar(esqueleto, _nodos)
	if receta.has("zombi"):
		Zombificar.vestir(self, receta)


## Ropa: una malla por cuerpo. Devuelve qué piel queda tapada (no se dibuja).
func _vestir(receta: Dictionary) -> Dictionary:
	var tapado := {}
	var bota := 0.0   # la caña de una bota alta se come el pantalón hasta esta altura
	var ruta_pies: String = PIEZAS + "pies_%s_%s.res" % [receta.get("pies", ""), cuerpo.nombre]
	if ResourceLoader.exists(ruta_pies):
		bota = (load(ruta_pies) as ArrayMesh).get_meta(&"datos", {}).get("tapado", {}).get("corta", 0.0)
	for lugar in LUGARES_ROPA:
		var op: String = receta.get(lugar, "")
		var ruta: String = PIEZAS + "%s_%s_%s.res" % [lugar, op, cuerpo.nombre]
		if op == "" or not ResourceLoader.exists(ruta):
			continue
		var malla: ArrayMesh = load(ruta)
		var datos: Dictionary = malla.get_meta(&"datos", {})
		if lugar == "piernas" and bota > 0.0:
			malla = RopaInvierno.cortada(malla, "%s_%s" % [op, cuerpo.nombre], bota)
		var abrigo: String = PIEZAS + "torso_%s_%s.res" % [receta.get("torso", ""), cuerpo.nombre]
		if lugar == "cuello" and ResourceLoader.exists(abrigo):
			malla = RopaInvierno.sobre_abrigo(malla, "%s_%s@%s" % [op, cuerpo.nombre, receta["torso"]], load(abrigo))
		if lugar in EquipoPuesto.LUGARES:
			malla = EquipoPuesto.acomodada(malla, "%s_%s_%s" % [lugar, op, cuerpo.nombre], lugar, receta)
		var m := colgar(malla, lugar.capitalize())
		_materiales_tela(m, lugar, op, receta, datos)
		if lugar == "espalda":
			EquipoPuesto.con_rebote(m)
		var t: Dictionary = datos.get("tapado", {})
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
	return tapado


## Pelo, cejas, barba, lentes y sombrero: modelados una vez, se acomodan a cada cuerpo y cara.
func _poner_en_cabeza(receta: Dictionary, cara: String) -> void:
	var forma_pelo := ""
	var sin_barba := false   # el pasamontañas la aplasta entera
	var som: String = receta.get("sombrero", "")
	if som != "" and ResourceLoader.exists(PIEZAS + "sombrero_%s.res" % som):
		forma_pelo = (load(PIEZAS + "sombrero_%s.res" % som) as PiezaPersonaje).datos.get("pelo", "aplastado")
		sin_barba = (load(PIEZAS + "sombrero_%s.res" % som) as PiezaPersonaje).datos.get("barba", "") == "nada"
	for lugar in LUGARES_PELO.keys() + LUGARES_CABEZA:
		var op: String = receta.get(lugar, "")
		var ruta: String = PIEZAS + "%s_%s.res" % [lugar, op]
		if op == "" or not ResourceLoader.exists(ruta) or (lugar == "pelo" and forma_pelo == "nada") or (lugar == "barba" and sin_barba):
			continue
		var pieza: PiezaPersonaje = load(ruta)
		var m := colgar(malla_acomodada(pieza, cuerpo, cara, forma_pelo if lugar == "pelo" else ""), lugar.capitalize())
		de_cabeza.append(m)
		if lugar in LUGARES_PELO:
			var c: Color = receta.get(LUGARES_PELO[lugar], receta.get("color_pelo", PELO_BASE))
			for i in pieza.partes.size():
				m.set_surface_override_material(i, material_pelo("%s_%s" % [lugar, op], c, pieza.datos, receta.get("color2_pelo", c) if lugar == "pelo" else c))
		else:
			_materiales_tela(m, lugar, op, receta, pieza.datos)


## La pieza movida según cuánto se mueve la cabeza debajo de ella entre el neutro (donde se modeló) y este cuerpo y cara.
static func malla_acomodada(pieza: PiezaPersonaje, c: CuerpoPersonaje, cara: String, forma := "") -> ArrayMesh:
	var clave := "%s|%s|%s|%s" % [pieza.nombre, c.nombre, cara, forma]
	var ya: WeakRef = _mallas_piezas.get(clave)
	if ya != null and ya.get_ref() != null:
		return ya.get_ref()
	var neutro: CuerpoPersonaje = load("res://assets/personajes/cuerpos/neutro.res")
	var desde := neutro.cabeza.vertices(0, "comun")
	var dif := c.cabeza.vertices(0, cara)
	for i in dif.size():
		dif[i] -= desde[i]
	var mover := []
	for parte in pieza.partes:
		var ancla: PackedInt32Array = parte["ancla"]
		var peso: PackedFloat32Array = parte["ancla_peso"]
		var d := PackedVector3Array()
		d.resize((parte["arreglos"][Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		var k := ancla.size() / d.size()
		var j := 0
		for i in d.size():
			var s := Vector3.ZERO
			for x in k:
				s += dif[ancla[j]] * peso[j]
				j += 1
			d[i] = s
		if pieza.nombre == "sombrero_pasamontanas":
			RopaInvierno.despejar(parte, d, c, cara)
		mover.append(d)
	var m := pieza.malla(forma, mover)
	_mallas_piezas[clave] = weakref(m)
	return m


func _materiales_tela(m: MeshInstance3D, lugar: String, op: String, receta: Dictionary, datos: Dictionary) -> void:
	for i in m.mesh.get_surface_count():
		var parte: String = m.mesh.surface_get_name(i)
		if parte == "equipo":   # no se tiñe: un material por pieza, el mismo para todos
			m.set_surface_override_material(i, EquipoPuesto.material("%s_%s" % [lugar, op], datos))
			continue
		m.set_surface_override_material(i, material_tela("%s_%s" % [lugar, op], parte, lugar, receta, datos))


## Colores de la receta: color_<lugar>, color2_<lugar>, color3_<lugar> (si faltan, los de la pieza: datos.colores).
## Texturas: texturas/<lugar>_<opción>_{color,normal,orm,zonas}.webp; las que no están, no se usan.
## Una parte con datos.vidrio = [nombres] sale transparente.
## Tatuaje y marcas de la piel (pecas, cicatriz...): son números del material, nada nuevo que dibujar.
static func _tatuar(m: ShaderMaterial, receta: Dictionary, en_cabeza: bool) -> void:
	var t := TatuajesPersonaje.datos(receta)
	if t[0].x != 0.0 and (t[0].x < 0.0) == en_cabeza:
		m.set_shader_parameter("tatuajes", TatuajesPersonaje.textura())
		m.set_shader_parameter("tatuaje", Vector4(absf(t[0].x), t[0].y, t[0].z, t[0].w))
		m.set_shader_parameter("tatuaje_matriz", t[1])
	if en_cabeza:
		m.set_shader_parameter("marca", CatalogoPersonajes.numero("marca", receta.get("marca", "")))
		m.set_shader_parameter("semilla_marca", semilla_marca(receta))


## Para que las pecas de uno no sean las de otro. Sale de cosas que no cambian nunca en la misma persona.
static func semilla_marca(receta: Dictionary) -> float:
	return float(absi(hash(str(receta.get("cara", ""), receta.get("cejas", ""), receta.get("cuerpo", "")))) % 1000) / 1000.0


static func material_tela(nombre: String, parte: String, lugar: String, receta: Dictionary, datos: Dictionary) -> Material:
	if parte in datos.get("vidrio", []):
		if _material_vidrio == null:
			_material_vidrio = ShaderMaterial.new()
			_material_vidrio.shader = preload("res://scripts/3d/personajes/vidrio_lentes.gdshader")
		return _material_vidrio
	var m := ShaderMaterial.new()
	m.shader = _sombreador_tela
	_texturas(m, nombre, {"detalle": "_color", "normal_tela": "_normal", "orm": "_orm", "zonas": "_zonas"})
	var fabrica: Array = datos.get("colores", [])
	for i in 3:
		var clave: String = "color%s_%s" % [["", "2", "3"][i], lugar]
		var c = receta.get(clave, Color(String(fabrica[i])) if i < fabrica.size() else Color.WHITE)
		m.set_shader_parameter("color%d" % (i + 1), c)
	if lugar in ["torso", "piernas"]:
		m.set_shader_parameter("dibujo", CatalogoPersonajes.numero("dibujo_" + lugar, receta.get("dibujo_" + lugar, "")))
	var dibujo: String = receta.get("estampa", "")
	if lugar == "torso" and dibujo != "" and datos.has("estampa_caja") and ResourceLoader.exists(TEXTURAS + "estampa_%s.webp" % dibujo):
		var q: Array = datos["estampa_caja"]
		m.set_shader_parameter("estampa", load(TEXTURAS + "estampa_%s.webp" % dibujo))
		m.set_shader_parameter("estampa_caja", CatalogoPersonajes.caja_estampa(dibujo, q))
	return m


## datos.textura = nombre de otra textura que se comparte (por ejemplo "mechones"); datos.corte = recorte de puntas
## color2: el segundo color de los pelos teñidos (alfa 0 = el mismo color)
static func material_pelo(nombre: String, color: Color, datos: Dictionary, color2 := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _sombreador_pelo
	_texturas(m, datos.get("textura", nombre), {"mechones": "_color", "normal_pelo": "_normal"})
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("color2", color2 if color2.a > 0.0 else color)
	m.set_shader_parameter("corte", datos.get("corte", 0.0))
	return m


static func _texturas(m: ShaderMaterial, nombre: String, cuales: Dictionary) -> void:
	for uniforme in cuales:
		var ruta: String = TEXTURAS + nombre + cuales[uniforme] + ".webp"
		if ResourceLoader.exists(ruta):
			m.set_shader_parameter(uniforme, load(ruta))


## Agrega una malla con los huesos del personaje.
func colgar(malla: Mesh, nombre: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nombre
	m.mesh = malla
	m.skin = _piel
	m.layers = _capa
	m.set_meta(&"heridas_guido", true)   # el retrato le pinta la sangre encima
	esqueleto.add_child(m)
	m.skeleton = NodePath("..")
	return m


static func material_piel(textura: String, color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _sombreador_piel
	for t in [["color_piel", "_color"], ["normal_piel", "_normal"], ["orm", "_orm"]]:
		m.set_shader_parameter(t[0], load(TEXTURAS + textura + t[1] + ".webp"))
	# en lineal: el producto se hace dentro del sombreador con colores ya convertidos
	var a := color.srgb_to_linear()
	var b := PIEL_BASE.srgb_to_linear()
	m.set_shader_parameter("tinte", Vector3(a.r / b.r, a.g / b.g, a.b / b.b))
	return m


static func material_ojos(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _sombreador_ojos
	m.set_shader_parameter("iris", color)
	return m


func _process(_delta: float) -> void:
	copiar_postura()
	_poses_de_mano()


## Pone el esqueleto como están las articulaciones ahora mismo.
func copiar_postura() -> void:
	ArmazonPersonaje.copiar(esqueleto, _nodos)


## Las manos cambian de pose según lo que lleva el dueño.
func _poses_de_mano() -> void:
	if not _dueno_buscado:
		_dueno_buscado = true
		var p := get_parent()
		while p != null and not ("lleva_pistola" in p or "en_bici" in p):
			p = p.get_parent()
		_dueno = p
	if _dueno == null:
		return
	var der := "relajada"
	var con_celular: bool = _dueno.get("celular_t") != null and float(_dueno.get("celular_t")) > 0.3
	var en_izq: bool = _dueno.get("celular_lado") == "Izq"  # alumbra con la izquierda y el arma va en la derecha
	if _dueno.get("pose_arma") and not (con_celular and not en_izq):
		der = _dueno.get("pose_arma")
	elif _dueno.get("tiempo_golpe") and float(_dueno.get("tiempo_golpe")) > 0.0 and not _dueno.get("lleva_pala"):
		der = "puno"
	elif con_celular and not en_izq:
		der = AgarreCelular.POSE
	elif _dueno.get("lleva_pistola"):
		der = "pistola"
	elif _dueno.get("lleva_pala"):
		der = "pala_t"
	elif _dueno.get("vicioso") and _dueno.vicioso.enciende > 0.1:
		der = "puno"  # el mechero
	# Con el manubrio o el volante en las manos, la que está libre se cierra para agarrarlo.
	var libre := "volante" if _agarra_el_mando() else "relajada"
	var del_arma: Variant = _dueno.get("manos_de_arma")   # los dedos que ya mueve el arma
	if del_arma == null or not del_arma.get("der", false):
		brazo_der.poner_pose(libre if der == "relajada" else der)
	if del_arma != null and del_arma.get("izq", false):
		return
	if ManoEnMango.sigue(brazo_izq):   # agarrada a un arma de dos manos
		return
	var vicio = _dueno.get("pose_izq")  # cigarrillo o botella (scripts/3d/vicios/vicioso.gd)
	brazo_izq.poner_pose(AgarreCelular.POSE if con_celular and en_izq else (vicio if vicio and brazo_izq.tiene_pose(vicio) else libre))


## ¿Va montado en una bici o sentado al volante? (los pasajeros llevan las manos en las rodillas)
func _agarra_el_mando() -> bool:
	if _dueno.get("en_bici"):
		return true
	return is_instance_valid(_dueno.get("vehiculo")) and _dueno.get("asiento") == 1

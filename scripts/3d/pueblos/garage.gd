extends Node3D
## UN GARAGE: paredes y tejado de Blender, portón que se abre, armario donde guardar, banco de trabajo con
## sus trastos (módulo muebles) y, casi siempre, un vehículo de los de verdad mirando a la calle.
## Medidas en datos/pueblos.gd. Origen: centro del portón; el edificio va hacia -Z.

const Datos = preload("res://datos/pueblos.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const Porton = preload("res://scripts/3d/pueblos/porton.gd")
const Armario = preload("res://scripts/3d/pueblos/armario_garage.gd")

var modulo: Node3D
var clave := ""
var clase := "casa"
var d: Dictionary
var semilla := 0
var _tacos: MeshInstance3D
var dentro_hay := "auto"  # "auto", "taller" (sobre tacos, a medio arreglar) o "nada"
var modelo := ""
var techo: MeshInstance3D
var paredes: MeshInstance3D
var porton: Node3D
var armario: Node3D
var auto_puesto := false
var _inv: Transform3D


## opciones: "hay" (auto/taller/nada), "modelo", "abierto", "numero" (el de la cooperativa)
func configurar(p_modulo: Node3D, p_clave: String, p_clase: String, p_semilla: int, opciones := {}) -> void:
	modulo = p_modulo
	clave = p_clave
	clase = p_clase
	semilla = p_semilla
	d = Datos.GARAGES[clase]
	name = "Garage_" + clave
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var n := r.randf()
	dentro_hay = opciones.get("hay", "auto" if n < 0.55 else ("taller" if n < 0.82 else "nada"))
	modelo = opciones.get("modelo", Datos.elegir(d["autos"], r))
	if dentro_hay == "taller" and modelo in ["tractor", "sidecar", "cross", "buggy"]:
		modelo = "lata" if clase != "galpon" else "camioneta"
	paredes = _malla("garage_%s_paredes" % clase, 220.0)
	techo = _malla("garage_%s_techo" % clase, 220.0)
	_choques()
	porton = Node3D.new()
	porton.set_script(Porton)
	add_child(porton)
	porton.configurar(self, d["porton"], d["hoja"])
	var abierto: bool = opciones.get("abierto", r.randf() < 0.3)
	if abierto:
		porton.poner(true, true)
	var an: float = d["ancho"]
	var fo: float = d["fondo"]
	armario = StaticBody3D.new()
	armario.set_script(Armario)
	armario.position = Vector3(an / 2.0 - 0.62, 0, -fo + 0.12)
	add_child(armario)
	armario.configurar(modulo, clave)
	if opciones.has("numero"):
		var l := Label3D.new()
		l.text = str(opciones["numero"])
		l.font_size = 64
		l.pixel_size = 0.0042
		l.modulate = Color("2c2a26")
		l.outline_size = 0
		l.position = Vector3(0, 2.51, 0.03)
		l.visibility_range_end = 45.0
		add_child(l)


func _malla(pieza: String, hasta: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Mat.pieza(pieza)
	m.visibility_range_end = hasta
	add_child(m)
	return m


func _choques() -> void:
	var c := StaticBody3D.new()
	c.collision_layer = 1
	c.collision_mask = 0
	add_child(c)
	for q in cajas():
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = q[1]
		f.shape = b
		f.position = q[0]
		c.add_child(f)


## Las paredes, como cajas [centro, tamaño] en su propio espacio.
func cajas() -> Array:
	var g := Datos.GROSOR
	var an: float = d["ancho"]
	var fo: float = d["fondo"]
	var al: float = d["alto"]
	var pa: float = d["porton"][0]
	var ph: float = d["porton"][1]
	var ala := (an + 2 * g - pa) / 2.0
	var l := [[Vector3(0, al / 2, -fo - g * 1.5), Vector3(an + 2 * g, al, g)],
		[Vector3(-an / 2 - g / 2, al / 2, -fo / 2 - g), Vector3(g, al, fo + 2 * g)], [Vector3(an / 2 + g / 2, al / 2, -fo / 2 - g), Vector3(g, al, fo + 2 * g)],
		[Vector3(-(pa + ala) / 2, al / 2, -g / 2), Vector3(ala, al, g)], [Vector3((pa + ala) / 2, al / 2, -g / 2), Vector3(ala, al, g)]]
	if al - ph > 0.05:
		l.append([Vector3(0, (al + ph) / 2, -g / 2), Vector3(pa, al - ph, g)])
	return l


func _ready() -> void:
	_inv = global_transform.affine_inverse()
	var an: float = d["ancho"]
	var fo: float = d["fondo"]
	var m: Node = modulo.mundo.modulo("muebles")
	if m == null:
		return
	# el pasillo del vehículo y el sitio del armario quedan libres; lo demás lo llena el decorador
	var ancho_auto := 2.1 if clase != "galpon" else 2.9
	var libre: Array = [Rect2(-ancho_auto / 2.0, -fo + 1.45, ancho_auto, fo - 1.3), Rect2(an / 2.0 - 1.25, -fo - 0.1, 1.3, 1.3)]
	m.amueblar({"padre": self, "tipo": d["cuarto"], "rect": Rect2(-an / 2.0, -fo - 0.05, an, fo - 0.15), "alto": d["alto"], "y": 0.0, "semilla": semilla,
		"riqueza": 0.75, "estado": 0.3, "huecos": libre, "ventanas": [], "puertas": [{"pos": Vector2(0, -0.2), "lado": "s", "ancho": d["porton"][0], "fuera": true}]})


## ¿Está este punto del mundo bajo el tejado?
func dentro(p: Vector3) -> bool:
	var l := _inv * p
	return absf(l.x) < float(d["ancho"]) / 2.0 + 0.1 and l.z < 0.0 and l.z > -float(d["fondo"]) - 0.2


## El vehículo: solo se crea la primera vez que te acercas, y con el nombre fijo (se guarda como cualquier otro).
func poner_auto() -> void:
	auto_puesto = true
	var nombre := "garage_auto_" + clave
	var mundo: Node3D = modulo.mundo
	if dentro_hay == "nada" or mundo.has_node(nombre) or modulo.autos_puestos.has(clave):
		return
	modulo.autos_puestos[clave] = true
	var r := RandomNumberGenerator.new()
	r.seed = semilla + 5
	var v: Node3D = mundo._vehiculo_vacio(modelo, semilla & 0xffff, global_position, global_rotation.y + PI, nombre)
	mundo.add_child(v)
	v.global_position = _sitio_auto(v.medio_largo)
	var e := {"estado": "sano", "salud": r.randf_range(0.8, 1.0), "faltan": [], "energia": r.randf_range(0.2, 0.75), "roto": r.randf_range(0.0, 0.08)}
	if dentro_hay == "taller":
		var partes := Array(mundo.DatosVehiculos.partes_de(modelo))
		var faltan: Array = []
		if partes.has("rueda"):
			faltan.append("rueda")
		if partes.has("motor") and r.randf() < 0.5:
			faltan.append("motor")
		elif partes.has("bateria"):
			faltan.append("bateria")
		e = {"estado": "golpeado", "salud": r.randf_range(0.55, 0.75), "faltan": faltan, "energia": r.randf_range(0.0, 0.3), "roto": 0.25}
	v.empezar_en_la_calle(e)
	vestir_taller()
	v.reset_physics_interpolation()
	mundo.get_node("/root/Red").vehiculo_creado(v)
	mundo.get_node("/root/Red").vehiculo_nuevo(v)


func _sitio_auto(largo: float) -> Vector3:
	return to_global(Vector3(0, 0, -maxf(largo + 0.45, minf(d["fondo"] - 1.55 - largo, largo + 0.8))))


## El auto a medio arreglar: los tacos de madera donde falta la rueda y, si nadie lo tocó, el capó abierto.
## También cuando el auto no se creó aquí (llegó del anfitrión o de una partida guardada).
func vestir_taller() -> void:
	if _tacos or dentro_hay != "taller":
		return
	var v: Node3D = modulo.mundo.vehiculo_llamado("garage_auto_" + clave)
	if v == null:
		return
	_tacos = _malla("tacos", 60.0)
	_tacos.global_position = _sitio_auto(v.medio_largo)
	if not v.tomado and v.dibujo.tiene("capo") and v.global_position.distance_to(_tacos.global_position) < 0.6:
		v.dibujo.abrir("capo", 1.0)


## Con la cámara de arriba el tejado se quita al entrar (o si tapa al jugador).
func mirar(j: Vector3, cam: Vector3, primera: bool, delta: float) -> void:
	var tapa := false
	if not primera:
		if dentro(j):
			tapa = true
		else:
			var alto: float = d["cobija"]
			var dir := cam - j
			if dir.y > 1.0:
				for h in [1.2, alto * 0.6, alto]:
					if dentro(j + dir * (h / dir.y)):
						tapa = true
	CorteCamara.fundir(techo, not tapa, delta)
	var dentro_ya := not primera and dentro(j)
	CorteCamara.fundir(paredes, not (tapa and not dentro_ya), delta)

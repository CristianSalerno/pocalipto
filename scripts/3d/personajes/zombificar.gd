class_name Zombificar
extends RefCounted
## Convierte CUALQUIER receta en infectado: piel enferma, ojos lechosos, sangre en boca y manos, ropa sucia.
## Con la misma semilla sale siempre igual. No rompe la receta: solo le agrega "zombi" (números, apto para JSON).
##   var z := Zombificar.receta(receta, 1234)
##   PersonajeBarato.construir(raiz, z)  /  PersonajeDetalle.construir(raiz, z)
##   Zombificar.convertir(rig["personaje"], receta, 1234, cuanto)   # uno que ya existe, poco a poco (cuanto 0..1)

const MUGRE_ENCIMA := preload("res://scripts/3d/personajes/mugre_encima.gdshader")


## Cómo son los ojos (número que leen los sombreadores, ver ojo_infectado en suciedad.gdshaderinc):
const OJO_ALFILER := 1.0   # inyectado en sangre, con la pupila como un alfiler
const OJO_SANGRE := 2.0    # el blanco lleno de sangre y un aro de color
const OJO_NEGRO := 3.0     # todo negro, con el centro encendido
const OJO_CIEGO := 4.0     # sin pupila ni aro: una bola lechosa que brilla entera
## De qué color brillan (ámbar y rojo salen más seguido)
const COLORES_OJOS := [Color("#ffb01e"), Color("#ffb01e"), Color("#ff7a12"), Color("#ff2a14"), Color("#ff2a14"),
	Color("#e6ec38"), Color("#cfe9ff")]
const OJOS_RADIACTIVOS := Color("#5cff2e")


## cuanto: 0 = sano, 1 = infectado del todo. brillo > 0: radiactivo (ojos verdes, brillan también de día).
## podrido: heridas abiertas, piel muerta, ropa rota y ojos que brillan de noche (0 = como antes).
static func receta(r: Dictionary, semilla: int, cuanto := 1.0, brillo := 0.0, podrido := 1.0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var z := r.duplicate()
	z["zombi"] = {
		"enfermo": rng.randf_range(0.75, 1.0) * cuanto,
		"sangre": rng.randf_range(0.55, 1.0) * cuanto,
		"mugre": rng.randf_range(0.5, 0.95) * cuanto,
		"ojos": rng.randf_range(0.8, 1.0) * cuanto,
		"oscuro": rng.randf_range(0.22, 0.42) * cuanto,
		"semilla": snappedf(rng.randf() * 10.0, 0.001),
		"brillo": brillo,
	}
	if podrido > 0.0:   # (los números al azar nuevos, siempre después de los de arriba)
		var color: Color = COLORES_OJOS[rng.randi() % COLORES_OJOS.size()]
		var tuerto := rng.randf()
		z["zombi"].merge({
			"podrido": rng.randf_range(0.65, 1.0) * podrido * cuanto,
			"tipo_ojos": float(1 + rng.randi() % 4) if cuanto > 0.5 else 0.0,
			"iris": "#" + (OJOS_RADIACTIVOS if brillo > 0.0 else color).to_html(false),
			"ojo_muerto": 0 if tuerto > 0.3 else (1 if tuerto < 0.15 else 2),   # a algunos les queda uno solo
		})
	return z


## Infecta (o cura, con cuanto = 0) un personaje ya armado, sin rehacerlo.
static func convertir(personaje: Node3D, r: Dictionary, semilla: int, cuanto := 1.0, brillo := 0.0) -> void:
	vestir(personaje, receta(r, semilla, cuanto, brillo))


## Pone en el personaje lo que diga receta["zombi"]. Las dos clases lo llaman solas al construir.
static func vestir(personaje: Node3D, r: Dictionary) -> void:
	if personaje is PersonajeBarato:
		personaje.poner_colores(r)
	elif personaje is PersonajeDetalle:
		_vestir_detalle(personaje, r.get("zombi", {}))


## Color de ropa gastado y oscurecido.
static func color_sucio(c: Color, z: Dictionary) -> Color:
	var o: float = z.get("oscuro", 0.0)
	return c.lerp(Color(c.get_luminance(), c.get_luminance(), c.get_luminance()) * Color(0.95, 0.9, 0.8), o).darkened(o)


static func _vestir_detalle(p: PersonajeDetalle, z: Dictionary) -> void:
	var encima: ShaderMaterial = null
	if z.get("sangre", 0.0) + z.get("mugre", 0.0) > 0.0:
		encima = ShaderMaterial.new()
		encima.shader = MUGRE_ENCIMA
		for clave in ["sangre", "mugre", "semilla", "podrido"]:
			encima.set_shader_parameter(clave, z.get(clave, 0.0))
	for m in p.esqueleto.get_children():
		if not m is MeshInstance3D:
			continue
		if m.name == "Cuerpo":
			_piel(m.material_override, z, false)
		elif m.name == "Cabeza":
			_piel(m.get_surface_override_material(0), z, true)
			var ojos: ShaderMaterial = m.get_surface_override_material(1)
			ojos.set_shader_parameter("lechoso", z.get("ojos", 0.0))
			ojos.set_shader_parameter("brillo", z.get("brillo", 0.0))
			ojos.set_shader_parameter("tipo", z.get("tipo_ojos", 0.0))
			ojos.set_shader_parameter("muerto", z.get("ojo_muerto", 0))
			ojos.set_shader_parameter("semilla", z.get("semilla", 0.0))
			if z.has("iris"):
				ojos.set_shader_parameter("iris", Color(String(z["iris"])))
		else:
			if m.name not in ["Lentes", "Cejas", "Pelo", "Barba"]:
				m.material_overlay = encima
			for i in m.get_surface_override_material_count():
				_tela(m.get_surface_override_material(i), z)
	for b in [p.brazo_izq, p.brazo_der]:
		_piel(b.malla.get_surface_override_material(0), z, false)


static func _piel(m: ShaderMaterial, z: Dictionary, cabeza: bool) -> void:
	for clave in ["enfermo", "sangre", "mugre", "semilla", "podrido"]:
		m.set_shader_parameter(clave, z.get(clave, 0.0))
	m.set_shader_parameter("es_cabeza", cabeza)


static func _tela(m: Material, z: Dictionary) -> void:
	if not m is ShaderMaterial or m.get_shader_parameter("color1") == null:
		return
	if not m.has_meta(&"limpio"):
		m.set_meta(&"limpio", [m.get_shader_parameter("color1"), m.get_shader_parameter("color2"), m.get_shader_parameter("color3")])
	for i in 3:
		m.set_shader_parameter("color%d" % (i + 1), color_sucio(m.get_meta(&"limpio")[i], z))

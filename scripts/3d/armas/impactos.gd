extends Node3D
## DÓNDE PEGA LA BALA, según de qué está hecho: tierra, asfalto, hormigón, madera, metal, vidrio, agua o carne.
## Cada uno con su polvo, sus astillas o chispas, su marca y su sonido. Todo son reservas fijas creadas al
## cargar. Las marcas las pega efectos_disparo.gd (van con las puertas y se quitan si la cosa se rompe).
## Lo crea efectos_tiro.gd.

const EfectosFisica := preload("res://scripts/3d/efectos_fisica.gd")
const Agua := preload("res://scripts/3d/agua.gd")
## material: [color del polvo, cuánto polvo, color de las astillas, cuántas (0..1), marca, tamaño de la marca, sonidos, tono, db]
const TIPOS := {
	"tierra": [Color(0.34, 0.27, 0.19), 1.0, Color(0.22, 0.16, 0.1), 1.0, "tierra", 0.13, ["golpe_seco"], 0.8, -7.0],
	"nieve": [Color(0.86, 0.9, 0.95), 0.9, Color(0.9, 0.94, 1.0), 0.7, "tierra", 0.1, ["mueble_blando_1", "mueble_blando_2"], 0.8, -8.0],
	"asfalto": [Color(0.42, 0.41, 0.39), 0.65, Color(0.16, 0.16, 0.16), 0.8, "piedra", 0.075, ["pared_golpe_1", "pared_golpe_2"], 1.25, -5.0],
	"hormigon": [Color(0.66, 0.63, 0.58), 1.0, Color(0.55, 0.52, 0.47), 0.9, "piedra", 0.1, ["pared_golpe_1", "pared_golpe_2"], 1.05, -4.0],
	"madera": [Color(0.5, 0.37, 0.22), 0.35, Color(0.72, 0.52, 0.29), 1.0, "madera", 0.08, ["mueble_madera_1", "mueble_madera_2", "mueble_madera_3"], 1.15, -3.0],
	"metal": [Color(0.4, 0.4, 0.42), 0.2, Color(1.0, 0.7, 0.3), 0.0, "metal", 0.06, ["golpe_metal_1", "golpe_metal_2", "golpe_metal_3"], 1.45, -5.0],
	"vidrio": [Color(0.8, 0.88, 0.9), 0.25, Color(0.75, 0.9, 0.92), 1.0, "", 0.0, ["mueble_vidrio_1", "mueble_vidrio_2", "mueble_vidrio_3"], 1.1, -3.0],
}
const DE_METAL := ["reja", "chapa", "porton", "contenedor", "tanque", "farola", "poste", "senal", "tacho", "tambor", "barril", "silo", "torre", "grua", "metal", "caño", "cano", "heladera", "cocina", "estufa", "antena", "baranda", "riel", "vagon", "garita"]
const DE_MADERA := ["madera", "puerta", "cerca", "valla", "tabla", "mesa", "silla", "ropero", "estante", "cama", "cajon", "banco", "tronco", "arbol", "lena", "muelle", "galpon", "granero", "cobertizo", "mueble", "escritorio"]

var efectos: Node
var mundo: Node3D
var ultimo := ""               # para probar: el material del último impacto
var _polvos: Array = []
var _astillas: Array = []
var _sangres: Array = []
var _va := {"p": 0, "a": 0, "s": 0}
var _marcas := {}              # marca -> material


func _ready() -> void:
	name = "Impactos"
	var suave := EfectosDisparo._dibujo_suave()
	for i in 6:
		_polvos.append(_emisor(_mat_nube(suave), Vector2(0.3, 0.3), 9, 0.85, 26.0, Vector2(0.5, 2.4), -0.5, Vector2(0.5, 1.3), 0.5))
		_astillas.append(_emisor(null, Vector2.ZERO, 12, 0.9, 38.0, Vector2(1.4, 4.6), -9.8, Vector2(0.35, 1.2), 1.0))
	for i in 3:
		_sangres.append([_emisor(_mat_nube(suave), Vector2(0.22, 0.22), 8, 0.4, 22.0, Vector2(0.6, 2.6), -1.5, Vector2(0.5, 1.2), 0.62),
			_emisor(null, Vector2(1, 1), 16, 0.7, 24.0, Vector2(1.2, 4.6), -9.8, Vector2(0.35, 1.1), 1.0)])
	for m in ["tierra", "piedra", "madera", "metal", "sangre"]:
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = _dibujo_marca(m)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.35 if m in ["sangre", "metal"] else 1.0
		mat.metallic = 0.5 if m == "metal" else 0.0
		_marcas[m] = mat


# ------------------------------------------------------------------ de qué está hecho
func material(punto: Vector3, cosa: Object) -> String:
	if cosa == null:
		var agua := Agua.de(self)
		if agua and agua.activa() and agua.en(punto).x > 0.04:
			return "agua"
		match SonidoVivo.suelo(punto):
			"piedra": return "asfalto"
			"madera": return "madera"
			"agua": return "agua"
			"nieve": return "nieve"
		return "tierra"
	var suyo = cosa.get("material")  # muebles sueltos: madera, lata, vidrio, loza…
	if suyo is String:
		match suyo:
			"lata", "chapa", "metal": return "metal"
			"vidrio": return "vidrio"
			"loza", "piedra": return "hormigon"
			"blando", "tela": return "madera"
		return "madera"
	match EfectosFisica.material_de(cosa):
		"arbol": return "madera"
		"auto", "bici": return "metal"
	var n := cosa as Node
	for i in 4:
		if n == null or n == mundo:
			break
		var nombre := String(n.name).to_lower()
		var guion = n.get_script()
		if guion:
			nombre += " " + String(guion.resource_path).get_file().to_lower()
		for m in DE_METAL:
			if m in nombre:
				return "metal"
		for m in DE_MADERA:
			if m in nombre:
				return "madera"
		n = n.get_parent()
	return "hormigon"


# ------------------------------------------------------------------ lo que se ve
func dar(punto: Vector3, normal: Vector3, quieto: bool, metal: bool, cuerpo: CollisionObject3D, forma: int, sabido := "") -> void:
	var que := sabido if sabido != "" else "metal" if metal and cuerpo and not cuerpo.get("material") is String else material(punto, cuerpo)
	ultimo = que
	if que == "agua":
		var agua := Agua.de(self)
		if agua:
			agua.salpicar(punto, 0.9, punto.y + agua.en(punto).x, not efectos._sonido_vivo("arma_impacto", ["agua", punto]))
			agua.onda(punto, 0.8)
		return
	var t: Array = TIPOS[que]
	var fisica = EfectosFisica.de(self)
	if que == "metal" and fisica:
		fisica.chispas(punto, normal, 0.45)
	elif que in ["hormigon", "asfalto"] and fisica and randf() < 0.4:
		fisica.chispas(punto, normal, 0.12)
	_soltar(_polvos, "p", punto + normal * 0.03, normal, Color(t[0], 0.34 * float(t[1])))
	if float(t[3]) > 0.0:
		_soltar(_astillas, "a", punto + normal * 0.02, normal, t[2])
	if quieto and t[4] != "":
		_marcar(punto, normal, t[4], t[5], cuerpo, forma)
	if efectos._sonido_vivo("arma_impacto", ["tierra" if que == "nieve" else que, punto]):
		return
	var s: Array = t[6]
	efectos.sonar(s[randi() % s.size()], punto, float(t[8]), float(t[7]) * randf_range(0.92, 1.1))


func _marcar(punto: Vector3, normal: Vector3, cual: String, tam: float, cuerpo: CollisionObject3D, forma: int) -> void:
	var a: MeshInstance3D = efectos._poner_agujero(punto, normal, cuerpo, forma)
	a.material_override = _marcas[cual]
	a.scale = Vector3.ONE * tam / 0.05 * randf_range(0.85, 1.2)
	efectos.recordar_marca()


func _soltar(reserva: Array, cual: String, punto: Vector3, hacia: Vector3, color: Color) -> void:
	var p: GPUParticles3D = reserva[_va[cual]]
	_va[cual] = (int(_va[cual]) + 1) % reserva.size()
	_apuntar(p, punto, hacia, color)


func _apuntar(p: GPUParticles3D, punto: Vector3, hacia: Vector3, color: Color) -> void:
	p.global_position = punto
	var pm := p.process_material as ParticleProcessMaterial
	pm.direction = hacia
	pm.color = color
	p.restart()


## En un cuerpo: un poco de niebla oscura y gotas. En la cabeza sale el doble, y también por detrás.
func carne(punto: Vector3, dir: Vector3, zona: String) -> void:
	ultimo = "carne"
	var s: Array = _sangres[_va["s"]]
	_va["s"] = (int(_va["s"]) + 1) % _sangres.size()
	var cabeza := zona == "cabeza"
	var hacia := (dir * 0.9 + Vector3.UP * 0.55).normalized() if cabeza else (-dir + Vector3.UP * 0.35).normalized()
	for p in s:
		p.amount_ratio = 1.0 if cabeza else 0.45
	_apuntar(s[0], punto, hacia, Color(0.3, 0.02, 0.02, 0.5 if cabeza else 0.32))
	_apuntar(s[1], punto, hacia, Color(0.34, 0.015, 0.015))
	if efectos._sonido_vivo("arma_impacto", ["cabeza" if cabeza else "carne", punto]):
		return
	efectos.sonar("cuerpo_golpe" if not cabeza else "golpe_seco", punto, -8.0 if not cabeza else -3.0, randf_range(1.25, 1.5) if not cabeza else randf_range(1.0, 1.12))


## Murió de un tiro a la cabeza: la mancha que queda en la pared o en el suelo de atrás.
func remate(punto: Vector3, dir: Vector3) -> void:
	var fuera: Array[RID] = []
	for g in ["enemigos", "animales"]:
		for e in get_tree().get_nodes_in_group(g):
			fuera.append(e.get_rid())
	fuera.append(mundo.jugador.get_rid())
	var rayo := PhysicsRayQueryParameters3D.create(punto, punto + (dir + Vector3.DOWN * 0.12).normalized() * 2.6, 1, fuera)
	var toca := get_world_3d().direct_space_state.intersect_ray(rayo)
	if not toca.is_empty():
		_marcar(toca["position"], toca["normal"], "sangre", 0.62, toca["collider"] as CollisionObject3D, int(toca["shape"]))
		return
	var p := punto + Vector3(dir.x, 0, dir.z) * 1.1
	p.y = MundoVivo.altura(p)
	if absf(p.y - punto.y) < 2.4:
		_marcar(p + Vector3.UP * 0.012, MundoVivo.normal(p), "sangre", 0.7, null, -1)


# ------------------------------------------------------------------ crear las piezas (al cargar)
func _mat_nube(textura: Texture2D) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = textura
	mat.roughness = 1.0
	return mat


## Con textura es una nube; sin ella, trocitos (caja) o gotas (si `tam` no es cero) que caen.
func _emisor(mat: StandardMaterial3D, tam: Vector2, cuantas: int, vida: float, abre: float, rapidez: Vector2, cae: float, escala: Vector2, apaga: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cuantas
	p.lifetime = vida
	p.one_shot = true
	p.explosiveness = 0.96
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -3, Vector3.ONE * 6)
	var pm := ParticleProcessMaterial.new()
	pm.spread = abre
	pm.initial_velocity_min = rapidez.x
	pm.initial_velocity_max = rapidez.y
	pm.gravity = Vector3(0, cae, 0)
	pm.scale_min = escala.x
	pm.scale_max = escala.y
	var curva := Curve.new()
	var g := Gradient.new()
	if mat:
		pm.damping_min = 2.2
		pm.damping_max = 4.0
		curva.add_point(Vector2(0, 0.3))
		curva.add_point(Vector2(1, 1.0))
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(apaga, Color(1, 1, 1, 0.45))
		var q := QuadMesh.new()
		q.size = tam
		q.material = mat
		p.draw_pass_1 = q
	else:
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -500.0
		pm.angular_velocity_max = 500.0
		pm.particle_flag_rotate_y = tam == Vector2.ZERO
		pm.particle_flag_align_y = tam != Vector2.ZERO
		curva.add_point(Vector2(0, 1))
		curva.add_point(Vector2(0.7, 0.85))
		curva.add_point(Vector2(1, 0))
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color.WHITE)
		var c := BoxMesh.new()
		c.size = Vector3(0.012, 0.03, 0.009) if tam == Vector2.ZERO else Vector3(0.01, 0.036, 0.01)
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.9 if tam == Vector2.ZERO else 0.25
		c.material = m
		p.draw_pass_1 = c
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.scale_curve = ct
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	add_child(p)
	return p


## Las marcas, dibujadas aquí: hoyo oscuro con lo que cada material deja alrededor.
static func _dibujo_marca(cual: String) -> ImageTexture:
	const N := 64
	var ruido := FastNoiseLite.new()
	ruido.seed = hash(cual)
	ruido.frequency = 0.09
	var img := Image.create(N, N, true, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var p := Vector2(x - N * 0.5 + 0.5, y - N * 0.5 + 0.5) / (N * 0.5)
			var a := p.angle()
			var tosco := ruido.get_noise_2d(cos(a) * 14.0 + 40.0, sin(a) * 14.0) * 0.5
			var fino := ruido.get_noise_2d(x * 2.2, y * 2.2)
			var r := p.length()
			var c := Color(0, 0, 0, 0)
			match cual:
				"piedra":  # boquete claro con el centro negro
					var hoyo := 1.0 - smoothstep(0.16, 0.26, r + tosco * 0.3)
					var salta := 1.0 - smoothstep(0.5, 0.62, r + tosco + fino * 0.12)
					var borde := (1.0 - smoothstep(0.55, 1.0, r)) * 0.35
					var tono := 0.62 + fino * 0.16 + p.y * 0.14
					c = Color(tono, tono * 0.97, tono * 0.92).lerp(Color(0.05, 0.05, 0.05), hoyo)
					if salta < 0.5:
						c = Color(0.16, 0.15, 0.14)
					c.a = maxf(maxf(hoyo, salta), borde)
				"madera":  # agujero alargado con la veta astillada
					var q := Vector2(p.x * 2.1, p.y)
					var hoyo := 1.0 - smoothstep(0.24, 0.34, Vector2(p.x * 1.15, p.y).length() + tosco * 0.1)
					var astilla := 1.0 - smoothstep(0.5, 0.7, q.length() + ruido.get_noise_2d(x * 5.0, 3.0) * 0.7)
					c = Color(0.78, 0.6, 0.37).lerp(Color(0.05, 0.03, 0.02), hoyo)
					c.a = maxf(hoyo, astilla * 0.95)
				"metal":  # agujero limpio con el borde brillante y la pintura saltada
					var hoyo := 1.0 - smoothstep(0.24, 0.29, r)
					var labio := 1.0 - smoothstep(0.03, 0.08, absf(r - 0.33))
					var pelado := 1.0 - smoothstep(0.52, 0.6, r + tosco * 0.5)
					c = Color(0.33, 0.32, 0.31).lerp(Color(0.8, 0.79, 0.76), labio).lerp(Color(0.02, 0.02, 0.02), hoyo)
					c.a = maxf(hoyo, maxf(labio, pelado * 0.85))
				"tierra":  # cráter oscuro de borde suelto
					var hoyo := 1.0 - smoothstep(0.1, 0.55, r + tosco * 0.6)
					var monton := 1.0 - smoothstep(0.55, 0.95, r + tosco * 0.7 + fino * 0.25)
					c = Color(0.23, 0.18, 0.12).lerp(Color(0.07, 0.05, 0.03), hoyo)
					c.a = maxf(hoyo * 0.9, monton * 0.6)
				"sangre":  # salpicadura con chorros
					var largo := 0.42 + tosco * 1.5
					var mancha := 1.0 - smoothstep(largo - 0.05, largo + 0.04, r + fino * 0.12)
					var gota := 1.0 if fino > 0.42 and r < 0.92 else 0.0
					c = Color(0.2 + fino * 0.05, 0.012, 0.012, maxf(mancha, gota) * 0.9)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

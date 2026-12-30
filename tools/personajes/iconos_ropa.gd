extends SceneTree
## Saca los iconos de la ropa de invierno y de los vicios (256 x 256, fondo transparente) a assets/objetos/.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/personajes/iconos_ropa.gd [-- nombre ...]

const ROPA := ["ushanka", "gorro_lana", "pasamontanas", "telogreika", "tapado", "tapado_piel", "campera", "bufanda",
	"guantes", "mitones", "valenki", "acolchado", "medias_ojotas",
	"remera", "camiseta", "camisa", "short", "jean", "jogging", "zapatillas", "botas", "gorra", "lentes_redondos", "lentes_cuadrados",
	"capucha_nuclear", "chaqueta_nuclear", "pantalon_nuclear", "guantes_nucleares", "botas_nucleares"]
const EQUIPO := ["avoska", "mochila_vieja", "mochila_pionero", "bolso_cartero", "veshmeshok", "mochila_militar", "mochila_liquidador",
	"cinturon_conscripto", "cinturon_herramientas", "canana", "chaleco_diarios", "chaleco_alfombra", "chaleco_cartel",
	"chaleco_miliciano", "casco_obrero", "casco_acero", "casco_moto", "casco_olla", "casco_colador", "sombrero_vaquero", "tanque_aire"]
const VICIOS := ["cigarrillos", "vodka", "botella_vacia", "cafe"]


func _initialize() -> void:
	_sacar()


func _sacar() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(512, 512)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.86, 0.9, 1.0)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = e
	sv.add_child(we)
	for d in [[Vector3(-35, 35, 0), 1.35, Color(1, 0.96, 0.88)], [Vector3(-10, -120, 0), 0.7, Color(0.75, 0.85, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = d[0]
		l.light_energy = d[1]
		l.light_color = d[2]
		sv.add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	sv.add_child(cam)
	cam.current = true
	var pedidos := OS.get_cmdline_user_args()
	for nombre in ROPA + EQUIPO + VICIOS:
		if not pedidos.is_empty() and not nombre in pedidos:
			continue
		var ropa: bool = nombre in ROPA or nombre in EQUIPO
		var n: Node3D = load("res://assets/%s/%s.tscn" % ["equipo" if nombre in EQUIPO else ("invierno" if ropa else "vicios"), nombre]).instantiate()
		if ropa:
			n.parada = true
		if nombre == "botella_vacia":
			n.find_child("Licor", true, false).visible = false
			n.find_child("Tapon", true, false).visible = false
		var eje := Node3D.new()
		sv.add_child(eje)
		eje.add_child(n)
		if nombre in EQUIPO:  # las mochilas, de espaldas; los cinturones y cascos, un poco desde arriba
			var donde: String = n.lugar
			eje.rotation = Vector3({"cintura": 0.45, "sombrero": 0.16}.get(donde, 0.0), (0.0 if donde == "espalda" else PI) + (0.12 if donde == "cintura" else 0.45), 0.0)
		elif ropa:
			eje.rotation = Vector3(0.0, PI + (0.0 if nombre in ["guantes", "mitones", "guantes_nucleares"] else 0.45), 0.0)
		elif nombre == "cigarrillos":
			eje.rotation = Vector3(deg_to_rad(68), 0, 0) * 1.0
		elif nombre == "cafe":
			eje.basis = Basis(Vector3.RIGHT, 0.45) * Basis(Vector3.UP, -0.4)
		elif nombre == "vodka":
			eje.rotation = Vector3(0.12, -0.25, 0.14)
		else:
			eje.rotation = Vector3(0.0, 0.0, 0.7)
		for i in 6:
			await process_frame
		var caja := AABB()
		var primera := true
		for m in eje.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree() or m.mesh == null:
				continue
			var c: AABB = m.global_transform * m.get_aabb()
			caja = c if primera else caja.merge(c)
			primera = false
		cam.size = maxf(caja.size.x, caja.size.y) * 1.08
		cam.global_position = caja.get_center() + Vector3(0, 0, 4)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := sv.get_texture().get_image()
		var usado := img.get_used_rect()
		if usado.size.x > 0:   # recorta y centra: que llene el cuadro
			var lado := int(maxi(usado.size.x, usado.size.y) * 1.1)
			var lienzo := Image.create(lado, lado, false, img.get_format())
			lienzo.blit_rect(img, usado, (Vector2i(lado, lado) - usado.size) / 2)
			img = lienzo
		img.convert(Image.FORMAT_RGBA8)
		img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		img.save_png("res://assets/objetos/%s.png" % nombre)
		print("# ", nombre, " ", usado)
		eje.queue_free()
		await process_frame
	quit()

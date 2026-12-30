extends SceneTree
## Prueba sin ventana de los choques (DT-04):  godot --headless --path . -s res://tools/destruccion/choque.gd -- [casa 0..4]
## Despacio la pared aguanta; a fondo se abre, el auto entra y detrás se puede pasar a pie. Y las balas gastan la madera.

const Casa := preload("res://tools/destruccion/casa.gd")

var a
var fallos := 0
var d: Node3D


func _initialize() -> void:
	_todo()
	await create_timer(90.0, true, false, true).timeout
	print("FALLOS se acabó el tiempo")
	OS.kill(OS.get_process_id())


func dice(bien: bool, que: String) -> void:
	print(("  bien  " if bien else "  MAL   ") + que)
	if not bien:
		fallos += 1


func _todo() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	var m: Node3D = a.m
	d = m.modulo("destruccion")
	var u := OS.get_cmdline_user_args()
	var e := Casa.elegir(a, int(u[0]) if u.size() else 4)
	await a.montar(e)
	var w := Casa.pared(a, e)
	var c: Vector3 = e.global_transform * (w[0] as Vector3)
	var n: Vector3 = (e.global_basis * (w[1] as Vector3)).normalized()
	var material: String = d.Rotura.new(e).material
	print("--- ", e.nombre, " ", material)
	var auto: Node3D = m.crear_coche(c + n * 5.0, 0.0, Vector2i.ZERO, true, "blanco", "sedan", {"estado": "sano", "salud": 1.0, "faltan": [], "energia": 0.5, "roto": 0.0})
	var justo: float = sqrt(d.CHOQUE[material] * 2000.0 / auto.masa)
	print("  aguanta hasta ", snappedf(justo * 3.6, 0.1), " km/h; tope del sedán ", 14.0 * 3.6)
	for caso in [["despacio", justo * 0.6, false], ["a fondo", 13.5, true]]:
		var punto := c + n * 3.6
		punto.y = a.suelo(punto) + 0.15
		auto.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP), punto)
		auto.set_physics_process(true)
		auto.salud = 100.0
		auto.vel = Vector3.ZERO
		for i in 20:
			await physics_frame
		var antes: int = 0 if e.rotura == null else e.rotura.golpes.size()
		auto.vel = -n * caso[1]
		var dentro := INF
		var vio := 0.0
		auto.conducido = true  # (sin nadie al volante frena solo)
		auto.gas = 0.4
		for i in 110:
			if vio == 0.0 and (auto.global_position - c).dot(n) > 2.75:
				auto.vel = -n * caso[1]
			await physics_frame
			dentro = minf(dentro, (auto.global_position - c).dot(n))
			if OS.has_environment("VER") and caso[2] and i % 3 == 0:
				var t := "    %d  a %.2f m, y %.2f, vel %.1f:" % [i, (auto.global_position - c).dot(n), auto.global_position.y - e.global_position.y, auto.vel.length()]
				for k in auto.get_slide_collision_count():
					var x: KinematicCollision3D = auto.get_slide_collision(k)
					var f: Object = x.get_collider_shape()
					t += " | %s n%s p%s caja %s" % [str(x.get_collider().get_path()).right(34), x.get_normal().snappedf(0.1), (x.get_position() - c).snappedf(0.1), f.shape.size.snappedf(0.01) if f and f.shape is BoxShape3D else ""]
				print(t)
			if i < 100 and e.rotura and e.rotura.golpes.size() > antes and vio == 0.0:
				vio = auto.vel.length()
		auto.conducido = false
		auto.gas = 0.0
		var hizo: int = (0 if e.rotura == null else e.rotura.golpes.size()) - antes
		dice((hizo > 0) == caso[2], "%s (%.0f km/h): golpes %d, le quedan %.0f km/h, llega a %.1f m de la pared, salud %.0f" % [caso[0], caso[1] * 3.6, hizo, vio * 3.6, dentro, auto.salud])
		if caso[2]:
			dice(dentro < -0.2, "entra medio auto o más (después lo puede frenar una pared de adentro)")
			d.terminar_ya()
			auto.global_position += Vector3(0, 60, 0)
			auto.set_physics_process(false)
			await physics_frame
			await physics_frame
			var pasa := false
			for lado in [0.0, 0.4, -0.4, 0.8, -0.8]:
				var t: Vector3 = n.cross(Vector3.UP) * lado
				var bien := true
				for k in 9:
					var q: Vector3 = c + t + n * (0.9 - k * 0.2)
					q.y = maxf(a.suelo(q), e.global_position.y) + 0.12
					bien = bien and a.choca(q).is_empty()
				pasa = pasa or bien
			dice(pasa, "se pasa a pie por el agujero")
	if d.BALAZOS.has(material):
		var w2: Vector3 = c + n.cross(Vector3.UP) * 3.0
		var cuerpo: Object = null
		var q := PhysicsRayQueryParameters3D.create(w2 + n, w2 - n, 1)
		var x := root.world_3d.direct_space_state.intersect_ray(q)
		if x:
			cuerpo = x["collider"]
			var antes2: int = 0 if e.rotura == null else e.rotura.golpes.size()
			var tiros := 0
			while tiros < 60 and (e.rotura == null or e.rotura.golpes.size() == antes2):
				d.balazo(x["position"], x["normal"], 40.0, cuerpo)
				tiros += 1
			dice(e.rotura != null and e.rotura.golpes.size() > antes2, "a balazos se abre con %d tiros de pistola" % tiros)
	print("FALLOS ", fallos)
	OS.kill(OS.get_process_id())

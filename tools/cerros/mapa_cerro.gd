extends SceneTree
## Dibuja un cerro visto desde arriba (sombra + camino + cueva) y mide pendientes. Sin ventana.
##   godot --headless --path . -s res://tools/cerros/mapa_cerro.gd -- carpeta_de_salida

const Cerro := preload("res://scripts/3d/cerros/cerro.gd")


func _init() -> void:
	var salida: String = OS.get_cmdline_user_args()[0]
	var n := 0
	for datos in [[3, 45.0, 11], [4, 68.0, 22], [5, 92.0, 33]]:
		var c := Cerro.new()
		c.crear(Vector2(1000, 1000), Vector2(0, 1), datos[0], datos[1], datos[2])
		var t0 := Time.get_ticks_usec()
		var lado := int(c.zona.size.x / 2.0)
		var alturas := PackedFloat32Array()
		alturas.resize(lado * lado)
		for j in lado:
			for i in lado:
				alturas[j * lado + i] = c.altura(c.zona.position.x + i * 2.0, c.zona.position.y + j * 2.0)
		var us := float(Time.get_ticks_usec() - t0) / (lado * lado)
		var img := Image.create(lado * 2, lado * 2, false, Image.FORMAT_RGB8)
		var techo := 0.0
		for j in lado - 1:
			for i in lado - 1:
				var h := alturas[j * lado + i]
				techo = maxf(techo, h)
				var nrm := Vector3(h - alturas[j * lado + i + 1], 2.0, h - alturas[(j + 1) * lado + i]).normalized()
				var luz := maxf(nrm.dot(Vector3(-0.5, 0.7, -0.5).normalized()), 0.0)
				var col := Color(0.35, 0.6, 0.3) if nrm.y > 0.72 else Color(0.6, 0.5, 0.42)
				var x := c.zona.position.x + i * 2.0
				var z := c.zona.position.y + j * 2.0
				var p := c.a_local(x, z)
				if c.hasta_camino(p) < 3.1:
					col = Color(0.25, 0.25, 0.28)
				elif c.hasta_senda(p) < 1.6:
					col = Color(0.7, 0.55, 0.3)
				elif c.distancia_cueva(c.a_cueva(p)) < 0.0:
					col = Color(0.8, 0.3, 0.3)
				else:
					for ll in c.llanos:
						if p.distance_to(ll["p"]) < ll["r"]:
							col = Color(0.8, 0.8, 0.4)
				col *= 0.3 + luz * 0.9
				img.fill_rect(Rect2i(i * 2, j * 2, 2, 2), col)
		img.save_png("%s/cerro_%d.png" % [salida, n])
		var peor := 0.0
		var ancho_peor := 0.0
		for i in range(0, c.camino.size() - 1):
			peor = maxf(peor, absf(c.alturas[i + 1] - c.alturas[i]) / 3.0)
			var tg := (c.camino[i + 1] - c.camino[i]).normalized()
			for s in [-2.8, 2.8]:
				var q := c.a_mundo(c.camino[i] + tg.orthogonal() * s)
				ancho_peor = maxf(ancho_peor, absf(c.altura(q.x, q.y) - c.alturas[i]))
		var tapa := INF
		for s in range(2, int(c.cueva_caja.end.x)):
			for l in range(int(c.cueva_caja.position.y), int(c.cueva_caja.end.y)):
				var q := Vector2(s, l)
				var d := -c.distancia_cueva(q)
				if d > 0.0:
					var w := c.de_cueva(q)
					tapa = minf(tapa, c.altura(w.x, w.y) - c.piso_cueva(q) - Cerro.techo_de(d))
		print("cerro %d: radio %.0f alto max %.1f camino %d m pendiente %.1f %% desnivel de lado %.2f boca %.0f tapa minima %.1f llanos %d  %.1f us/punto" % [n, c.radio, techo, c.camino.size() * 3, peor * 100.0, ancho_peor, c.boca, tapa, c.llanos.size(), us])
		n += 1
	quit()

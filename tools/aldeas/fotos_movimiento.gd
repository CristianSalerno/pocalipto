extends "res://tools/aldeas/fotos.gd"
## LA ROPA EN MOVIMIENTO de la gente de una aldea: los mismos ángulos que usa la partida (superviviente_3d.gd y caido.gd).
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/aldeas/fotos_movimiento.gd -- detalle [nombre ...]
## Una hoja por movimiento, con tres momentos (columnas) por dos lados (filas):
##   _capturas_personajes/aldea_mov_<nombre>_{andar,correr,girar,usar,saludo,susto,golpe,cae_atras,cae_adelante}.png

const MOVIMIENTOS := ["andar", "correr", "girar", "usar", "saludo", "susto", "golpe", "cae_atras", "cae_adelante"]


func _detalle(gestos: GDScript, g: Dictionary, clave: String) -> void:
	var alto: float = g.modelo.scale.y
	for mov: String in MOVIMIENTOS:
		var cae := mov.begins_with("cae")
		var hoja := Image.create_empty(1920, 1280, false, Image.FORMAT_RGB8)
		var cuerpo: Node3D
		if cae:
			gestos.mostrar(g.lleva, false)   # (al caer suelta lo que lleva, como en aldeano_3d.gd)
			_mover(gestos, g, "parado", 0)
			cuerpo = load("res://scripts/3d/caido.gd").poner(g.raiz, g.modelo, g.rig, 5, false)
			cuerpo.caer(1.0 if mov == "cae_atras" else -1.0)
			cuerpo.set_process(false)
		for m in 3:
			if cae:
				for i in [18, 14, 70][m]:
					cuerpo._caer(1.0 / 60.0)
			for lado in 2:
				g.raiz.rotation.y = [0.55, -2.3][lado] if not cae else [1.2, -1.9][lado]
				for j in (4 if cae else 14):   # la ropa y el pelo siguen al cuerpo con un poco de retraso
					if not cae:
						_mover(gestos, g, mov, m)
					await physics_frame
				camara.fov = (40.0 if cae else 19.0) * alto
				var mira := Vector3(0, (0.7 if cae else 1.12) * alto, 0)
				camara.look_at_from_position(mira + Vector3(0, 1.6 if cae else 0.35, -5.0), mira)
				for j in 3:
					await process_frame
				var f := root.get_texture().get_image()
				f.convert(Image.FORMAT_RGB8)
				var l := f.get_height()
				f = f.get_region(Rect2i((f.get_width() - l) / 2, 0, l, l))
				f.resize(640, 640, Image.INTERPOLATE_LANCZOS)
				hoja.blit_rect(f, Rect2i(0, 0, 640, 640), Vector2i(m * 640, lado * 640))
		hoja.save_png(carpeta + "aldea_mov_%s_%s.png" % [clave, mov])
		if cae:   # de pie otra vez
			cuerpo.free()
			g.modelo.transform = Transform3D(Basis.from_scale(Vector3.ONE * alto), Vector3.ZERO)
			gestos.mostrar(g.lleva, true)


func _mover(gestos: GDScript, g: Dictionary, mov: String, m: int) -> void:
	var rig: Dictionary = g.rig
	gestos.antes(rig, g.lleva)
	var corre := mov == "correr"
	var paso := 1.0 if mov in ["andar", "girar"] else (1.3 if corre else 0.0)
	var fase: float = [PI / 2.0, PI, -PI / 2.0][m]
	var v := sin(fase) * 0.55 * paso
	for l in ["izq", "der"]:
		var s := 1.0 if l == "izq" else -1.0
		rig["muslo_" + l].rotation = Vector3(s * v, 0, 0)
		rig["rodilla_" + l].rotation = Vector3(-maxf(0.0, -s * sin(fase)) * 0.8 * paso, 0, 0)
		rig["hombro_" + l].rotation = Vector3(-s * v * 0.8, 0, 0)
		rig["codo_" + l].rotation = Vector3(0.25 + (0.6 if corre else 0.15) * paso, 0, 0)
	rig["tronco"].rotation = Vector3(-0.18 if corre else 0.0, 0, 0)
	rig["cabeza"].rotation = Vector3.ZERO
	var saluda := false
	var golpe := 0.0
	match mov:
		"girar":   # la cabeza hasta el tope a cada lado
			rig["cabeza"].rotation.y = [-1.1, 0.0, 1.1][m]
		"saludo":
			saluda = true
			rig["hombro_der"].rotation = Vector3(2.6, 0, 0.35)
			rig["codo_der"].rotation.x = 0.4 + [-0.35, 0.0, 0.35][m]
		"susto":
			saluda = true
			for l in ["izq", "der"]:
				rig["hombro_" + l].rotation.x = [1.3, 2.2, 2.7][m]
				rig["codo_" + l].rotation.x = 0.6
		"golpe":
			golpe = [0.35, 0.7, 1.0][m]
			rig["hombro_der"].rotation.x = 1.9 * golpe
			rig["codo_der"].rotation.x = 0.4 * golpe
	gestos.posar(g.modelo, rig, g.lleva, [0.0, 0.23, 0.46][m] if mov == "usar" else 0.6, golpe, saluda)

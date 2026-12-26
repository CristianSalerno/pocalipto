extends SceneTree
## Pasa los clips elegidos de la Universal Animation Library 1 y 2 (Quaternius, CC0) a nuestras 12 articulaciones
## y los guarda en assets/animaciones/gestos.res. Solo hace falta para sumar o cambiar clips:
##   Godot --headless --path . -s res://tools/animaciones/pasar_clips.gd -- <carpeta con ual1.glb y ual2.glb> [todos]
## La idea es la de retarget_ual.gd (Freedom Fleet): el giro de cada hueso respecto de la pose T, aplicado a
## nuestra articulación puesta en pose T. Ellos miran a +Z y nosotros a -Z: se da media vuelta a todo.

const ELEGIDOS := ["Death01", "Hit_Chest", "Hit_Head", "Hit_Knockback", "Melee_Hook", "Melee_Hook_Rec", "LayToIdle",
	"Zombie_Scratch", "Fixing_Kneeling", "Farm_Harvest", "Farm_PlantSeed", "Farm_Watering", "Interact", "PickUp_Table",
	"Consume", "Push_Loop", "TreeChopping_Loop", "Idle_FoldArms_Loop", "Chest_Open", "Roll", "Jump_Start", "Jump_Loop",
	"Swim_Fwd_Loop", "Swim_Idle_Loop"]
const DE := {   # nuestra articulación -> [hueso, hueso que marca hacia dónde apunta]
	"Cadera": ["DEF-hips", ""], "Tronco": ["DEF-spine.001", ""], "Pecho": ["DEF-spine.003", ""], "Cabeza": ["DEF-head", ""],
	"HombroIzq": ["DEF-upper_arm.L", "DEF-forearm.L"], "CodoIzq": ["DEF-forearm.L", "DEF-hand.L"],
	"HombroDer": ["DEF-upper_arm.R", "DEF-forearm.R"], "CodoDer": ["DEF-forearm.R", "DEF-hand.R"],
	"MusloIzq": ["DEF-thigh.L", "DEF-shin.L"], "RodillaIzq": ["DEF-shin.L", "DEF-foot.L"],
	"MusloDer": ["DEF-thigh.R", "DEF-shin.R"], "RodillaDer": ["DEF-shin.R", "DEF-foot.R"]}
const UNREAL := {"DEF-hips": "pelvis", "DEF-spine.001": "spine_01", "DEF-spine.003": "spine_03", "DEF-head": "Head",
	"DEF-upper_arm.L": "upperarm_l", "DEF-forearm.L": "lowerarm_l", "DEF-hand.L": "hand_l",
	"DEF-upper_arm.R": "upperarm_r", "DEF-forearm.R": "lowerarm_r", "DEF-hand.R": "hand_r",
	"DEF-thigh.L": "thigh_l", "DEF-shin.L": "calf_l", "DEF-foot.L": "foot_l",
	"DEF-thigh.R": "thigh_r", "DEF-shin.R": "calf_r", "DEF-foot.R": "foot_r"}
const FPS := 30.0
const HIJO := {"HombroIzq": "CodoIzq", "HombroDer": "CodoDer", "MusloIzq": "RodillaIzq", "MusloDer": "RodillaDer"}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var salida: Resource = load("res://scripts/3d/personajes/clips_gestos.gd").new()
	salida.fps = FPS
	var art: Dictionary = load("res://assets/personajes/cuerpos/neutro.res").art
	for k in 2:
		_pasar(args[0].path_join("ual%d.glb" % (k + 1)), k, art, salida, args.size() > 1)
	for n in ELEGIDOS:
		if not salida.clips.has(n):
			push_error("falta el clip " + n)
	var ruta := "res://assets/animaciones/gestos.res" if args.size() < 2 else "user://todos_los_clips.res"
	print("guardado: ", ResourceSaver.save(salida, ruta, ResourceSaver.FLAG_COMPRESS), " ", ProjectSettings.globalize_path(ruta), " ", salida.clips.size())
	quit()


func _pasar(ruta: String, k: int, art: Dictionary, salida: Resource, todos: bool) -> void:
	var doc := GLTFDocument.new()
	var est := GLTFState.new()
	if doc.append_from_file(ruta, est) != OK:
		push_error("no se pudo abrir " + ruta)
		return
	var escena: Node = doc.generate_scene(est)
	var src: Skeleton3D = escena.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = escena.find_children("*", "AnimationPlayer", true, false)[0]
	var reposo: Array[Transform3D] = []
	for i in src.get_bone_count():
		reposo.append(src.get_bone_global_rest(i))
	var huesos := ArmazonPersonaje.HUESOS
	var de: Array[int] = []
	var a_t: Array[Basis] = []
	var media := Basis(Vector3.UP, PI)
	for h in huesos:
		var par: Array = DE[h]
		var i := src.find_bone(par[0] if k == 0 else UNREAL[par[0]])
		de.append(i)
		if par[1] == "":
			a_t.append(Basis())
			continue
		var j := src.find_bone(par[1] if k == 0 else UNREAL[par[1]])
		var ellos := media * (reposo[j].origin - reposo[i].origin).normalized()
		var hijo: String = HIJO.get(h, "")
		# (codos y rodillas no tienen hijo: siguen la línea del brazo; la pierna baja derecha)
		var nuestro := Vector3.DOWN
		if hijo != "":
			nuestro = (art[hijo] - art[h]).normalized()
		elif h.begins_with("Codo"):
			nuestro = (art[h] - art[h.replace("Codo", "Hombro")]).normalized()
		a_t.append(Basis(Quaternion(nuestro, ellos)))
	var alto := reposo[de[0]].origin.y
	print(ruta.get_file(), " cadera ", reposo[de[0]].origin, " mano izq ", reposo[de[5]].origin)
	for nombre in ap.get_animation_list():
		if nombre == "A_TPose" or not (todos or nombre in ELEGIDOS):
			continue
		var an := ap.get_animation(nombre)
		var giro := {}
		var lugar := {}
		for t in an.get_track_count():
			var bi := src.find_bone(str(an.track_get_path(t)).get_slice(":", 1))
			if bi >= 0 and an.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				giro[bi] = t
			elif bi >= 0 and an.track_get_type(t) == Animation.TYPE_POSITION_3D:
				lugar[bi] = t
		var fotos := maxi(2, int(ceil(an.length * FPS)) + 1)
		var datos := PackedFloat32Array()
		var antes: Array[Quaternion] = []
		for s in fotos:
			var tiempo := minf(an.length, s / FPS)
			var glob: Array[Transform3D] = []
			for i in src.get_bone_count():
				var r := src.get_bone_rest(i)
				var t := Transform3D(r.basis.orthonormalized(), r.origin)
				if giro.has(i):
					t.basis = Basis(an.rotation_track_interpolate(giro[i], tiempo))
				if lugar.has(i):
					t.origin = an.position_track_interpolate(lugar[i], tiempo)
				var p := src.get_bone_parent(i)
				glob.append(t if p < 0 else glob[p] * t)
			var nuestros := {}
			for n in huesos.size():
				var delta := glob[de[n]].basis.orthonormalized() * reposo[de[n]].basis.orthonormalized().inverse()
				var g: Basis = (media * delta * media.inverse()) * a_t[n]
				nuestros[huesos[n]] = g
				var padre: String = ArmazonPersonaje.PADRES[huesos[n]]
				var q := ((nuestros[padre] as Basis).inverse() * g if padre != "" else g).get_rotation_quaternion()
				if s == 0:
					antes.append(q)
				elif q.dot(antes[n]) < 0.0:
					q = -q
				antes[n] = q
				datos.append_array([q.x, q.y, q.z, q.w])
			var c := media * (glob[de[0]].origin - reposo[de[0]].origin) / alto
			datos.append_array([c.x, c.y, c.z])
		salida.clips[String(nombre)] = {"dura": an.length, "fotos": fotos, "datos": datos}
	escena.free()

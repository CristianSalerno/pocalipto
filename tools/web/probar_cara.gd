extends SceneTree
## ¿La cara queda quieta al cambiar opciones en el editor? Sigue el hueso de la cabeza y la cámara, fotograma a fotograma.
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/web/probar_cara.gd -- carpeta
## Pasa si, ya asentada la cámara, la cabeza no se corre más de 1,5 píxeles entre dos fotogramas seguidos.

const CAMBIOS := [[3, "barba", 5], [3, "pelo", 6], [3, "color_barba", 2], [1, "cara", 4], [1, "cejas", 3], [2, "nariz", 4], [2, "boca", 3],
	[2, "menton", 3], [6, "lentes", 4], [6, "sombrero", 5]]
const CADA := 12

var carpeta := ""
var ed: Control
var plan := []   # [fotograma, pestaña, clave o "" si solo la abre]
var n := 0
var antes := Vector2.INF
var antes_cam := Transform3D()
var antes_hueso := Vector3.ZERO
var peor := {}
var fotos := {}


class Ultimo extends Node:
	var dueno
	func _process(_d: float) -> void:
		dueno.mirar()


func _initialize() -> void:
	carpeta = OS.get_cmdline_user_args()[0]
	seed(7)
	root.get_node("Ajustes").mostrar_fps = false
	ed = Control.new()
	ed.set_script(load("res://scripts/menus/editor_personaje.gd"))
	root.add_child.call_deferred(ed)
	var u := Ultimo.new()
	u.dueno = self
	u.process_priority = 1000
	root.add_child.call_deferred(u)
	var f := 60
	for c in CAMBIOS:
		plan.append([f, c[0], c[1], false])
		f += 60 if c == CAMBIOS[0] else 6   # la primera vez la cámara se acerca; después no debería moverse nada
		for i in c[2]:
			plan.append([f, c[0], c[1], true])
			f += CADA
	set_meta("fin", f + 10)


func fila(clave: String) -> int:
	for i in ed.filas_ui.size():
		if ed.filas_ui[i]["clave"] == clave:
			return i
	return -1


func mirar() -> void:
	n += 1
	if n == 40:
		ed.receta["cuerpo"] = "gordo"
		ed.receta["barba"] = "bigote"
		ed._rehacer = true
	if ed._rig.is_empty():
		return
	var esq: Skeleton3D = ed._rig["personaje"].esqueleto
	var hueso: Vector3 = (esq.global_transform * esq.get_bone_global_pose(esq.find_bone("Cabeza"))).origin
	var px: Vector2 = ed.camara.unproject_position(hueso + Vector3.UP * 0.1)
	if n > 121:
		var de := ""
		for p in plan:
			if p[0] < n:
				de = p[2]
		var d := px.distance_to(antes)
		var a: Array = peor.get(de, [0.0, 0, 0.0, 0.0])
		if d > a[0]:
			a[0] = d
			a[1] = n
		a[2] = maxf(a[2], hueso.distance_to(antes_hueso) * 1000.0)
		a[3] = maxf(a[3], ed.camara.global_position.distance_to(antes_cam.origin) * 1000.0)
		peor[de] = a
	antes = px
	antes_hueso = hueso
	antes_cam = ed.camara.global_transform
	for p in plan:
		if p[0] == n:
			if p[3]:
				ed._cambiar(fila(p[2]), 1)
				_foto(n, "antes")
			else:
				ed.abrir_pestana(p[1])
				ed._marcar(fila(p[2]))
		elif p[3] and p[0] == n - 2:
			_foto(p[0], "despues")
	if n == get_meta("fin"):
		var mal := 0
		for k in peor:
			var a: Array = peor[k]
			print("CARA %-12s peor paso %.3f px (fotograma %d) · hueso %.2f mm · cámara %.2f mm" % [k, a[0], a[1], a[2], a[3]])
			mal += int(a[0] > 1.5)
		print("CARA vista ", ed.vista.size, " RESULTADO ", "MAL" if mal else "BIEN")
		quit(mal)


func _foto(f: int, cual: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/cara_%04d_%s.jpg" % [carpeta, f, cual], 0.9)

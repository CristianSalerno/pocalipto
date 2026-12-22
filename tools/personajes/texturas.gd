extends SceneTree
## Pasa los png pintados por hacer_piel.py (o de las prendas) a webp en assets/personajes/texturas, con su .import.
##   godot --headless --path . -s res://tools/personajes/texturas.gd -- <carpeta con png> [prefijos...]
## Después: godot --headless --path . --import

const DESTINO := "res://assets/personajes/texturas/"
const IMPORTAR := """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="%s"

[params]

compress/mode=2
compress/high_quality=false
compress/normal_map=%d
mipmaps/generate=true
detect_3d/compress_to=0
"""

var _lista: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for f in DirAccess.get_files_at(args[0]):
		var va := args.size() == 1
		for p in args.slice(1):
			va = va or f.begins_with(p)
		if va and f.ends_with(".png"):
			_lista.append(args[0].path_join(f))
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_una, _lista.size(), 6))
	print(_lista.size(), " texturas")
	quit()


func _una(i: int) -> void:
	var img := Image.load_from_file(_lista[i])
	var n := _lista[i].get_file().get_basename() + ".webp"
	var normal := n.ends_with("_normal.webp")
	img.save_webp(ProjectSettings.globalize_path(DESTINO + n), true, 0.95 if normal else 0.9)
	if not FileAccess.file_exists(DESTINO + n + ".import"):
		var a := FileAccess.open(DESTINO + n + ".import", FileAccess.WRITE)
		a.store_string(IMPORTAR % [DESTINO + n, 1 if normal else 2])

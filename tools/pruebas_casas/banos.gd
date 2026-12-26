extends SceneTree
## Dónde cae el baño de las casas del barrio inicial en 200 mapas al azar, sin cargar el mundo (tarda segundos).

class Mapa extends Node3D:
	const M = preload("res://scripts/3d/mundo_3d.gd")
	const INTERIOR = M.INTERIOR
	const BLOQUEA_ENEMIGOS = M.BLOQUEA_ENEMIGOS
	var MAPA: Array = []

	func _letra(x: int, y: int) -> String:
		if y < 0 or y >= MAPA.size():
			return " "
		var fila: String = MAPA[y]
		return fila[x] if x >= 0 and x < fila.length() else " "

	func _es_pared(x: int, y: int) -> bool:
		return _letra(x, y) in "#VD"


func _initialize() -> void:
	await process_frame
	var cuenta := {}
	var gen = load("res://scripts/3d/generador_mapa.gd")
	for semilla in range(-1, 200):  # (-1 = el mapa fijo)
		var m := Mapa.new()
		m.MAPA = load("res://datos/mapa.gd").MAPA if semilla < 0 else gen.generar(semilla * 7919 + 1)
		for modo in ["antes", "ahora"]:
			var ci = load("res://scripts/3d/hogar/casa_inicial.gd").new()
			ci.mundo = m
			for salas in ci._buscar_casas():
				var b: Array
				if modo == "antes":
					b = ci._elegir(salas, func(s): return -s.size() - (60 if ci._tiene(s, "BSW") else 0), [ci.BANO, ci.BANO_CHICO, ci.BANO_MINIMO])
				else:
					b = ci._elegir_bano(salas)
				var que := "sin baño (%d cuartos)" % mini(salas.size(), 4)
				if not b.is_empty():
					que = "SALA/COMEDOR" if ci._tiene(b[0], "SW") else ("dormitorio" if ci._tiene(b[0], "B") else "cuarto propio")
				cuenta[modo + " " + que] = cuenta.get(modo + " " + que, 0) + 1
			ci.free()
		m.free()
	var claves := cuenta.keys()
	claves.sort()
	for k in claves:
		print(k, ": ", cuenta[k])
	quit()

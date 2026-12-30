extends "res://tools/manos/armas_tiras.gd"
## Tiras del agarre y de cada golpe de las armas de mano, con el movimiento congelado en momentos exactos:
##   QUIETO_MAX=60 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/pruebas_mele/fotos.gd -- CARPETA ARMA[,ARMA...] QUE[,QUE...] [tp]
## QUE = quieta, golpe (todos los del arma, 5 fotos cada uno), recibe (los arcos rojos)

const MOMENTOS := [0.14, 0.27, 0.42, 0.6, 0.85]


func _una(ques: String) -> void:
	var ar = mundo.arsenal
	var j = mundo.jugador
	mundo.mochila.contenido[ar._nombre_objeto(clave)] = 1
	ar.equipar(clave)
	await _segundos(0.9)
	_al_claro()
	await _segundos(0.2)
	for que in ques.split(","):
		match que:
			"quieta":
				await _toma()
			"golpe":
				for vez in Armas.GOLPE[clave]["golpes"].size():
					mundo.supervivencia.energia = 100.0
					j.espera_golpe = 0.0
					ar._golpear()
					j.pausa_golpe = 1000.0
					ar._pega_en = 0.0
					for k in MOMENTOS:
						j.tiempo_golpe = j.dura_golpe * (1.0 - k)
						await _segundos(0.25)
						await _toma()
					j.pausa_golpe = 0.0
					await _segundos(0.4)
			"recibe":
				mundo.golpes_vista.visible = true
				var d := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
				for a in [0.0, 1.6, -2.4]:
					mundo.golpes_vista.recibir(j.global_position + d.rotated(Vector3.UP, a) * 1.5, 0.4 + absf(a) * 0.25)
					await _esperar(4)
					await _toma()
		_hoja(que, 5 if que == "golpe" else 3)

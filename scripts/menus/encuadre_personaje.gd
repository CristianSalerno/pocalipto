extends RefCounted
## Dónde mirar para ver bien cada cosa del personaje: lo usan la cámara del editor y las fotitos de sus casilleros.
## Las medidas salen de las articulaciones de cada cuerpo, así que sirve igual para el alto y para el petiso.

const FOV := 26.0
const ENTERO := {"punto": Vector3(0, 0.95, 0), "alto": 2.5, "giro": 0.35}
## clave -> [altura sobre el cuello, metros que se ven de alto, giro del personaje, (cuánto adelante está)]
const DE_CABEZA := {
	"cara": [0.115, 0.52, 0.35], "piel": [0.09, 0.62, 0.3], "ojos": [0.135, 0.30, 0.0], "forma_ojos": [0.135, 0.32, 0.0], "cejas": [0.155, 0.30, 0.2],
	"marca": [0.115, 0.38, 0.3], "nariz": [0.105, 0.27, 0.8, 0.17], "orejas": [0.12, 0.44, 0.55], "boca": [0.075, 0.27, 0.35, 0.12], "menton": [0.06, 0.33, 0.95, 0.10],
	"cachetes": [0.09, 0.38, 0.35], "pelo": [0.125, 0.48, 0.65], "color_pelo": [0.125, 0.48, 0.65], "barba": [0.06, 0.40, 0.4], "color_barba": [0.06, 0.40, 0.4],
	"lentes": [0.13, 0.38, 0.4], "color_lentes": [0.13, 0.38, 0.4], "sombrero": [0.15, 0.52, 0.55], "color_sombrero": [0.15, 0.52, 0.55], "color2_sombrero": [0.15, 0.52, 0.55],
}


## punto: en metros, en el espacio del personaje (adelante es -Z). alto: metros que entran en el cuadro.
static func de(clave: String, r: Dictionary, art: Dictionary) -> Dictionary:
	var cabeza: float = art["Cabeza"].y
	if DE_CABEZA.has(clave):
		var d: Array = DE_CABEZA[clave]
		var giro: float = d[2]
		if clave in ["pelo", "color_pelo"] and r.get("pelo", "") == "coleta":
			giro = 1.35   # la colita se ve de costado
		return {"punto": Vector3(0, cabeza + d[0], -d[3] if d.size() > 3 else 0.0), "alto": d[1], "giro": giro}
	var pecho: float = art["Pecho"].y
	var rodilla: float = art["RodillaDer"].y if art.has("RodillaDer") else cabeza * 0.33
	match clave:
		"torso", "color_torso", "dibujo_torso", "color2_torso":
			return {"punto": Vector3(0, pecho + 0.06, 0), "alto": 0.98, "giro": 0.35}
		"estampa":
			return {"punto": Vector3(0, pecho + 0.07, 0), "alto": 0.68, "giro": 0.0}
		"piernas", "color_piernas", "dibujo_piernas", "color2_piernas":
			return {"punto": Vector3(0, rodilla + 0.08, 0), "alto": 1.2, "giro": 0.45}
		"pies", "color_pies":
			return {"punto": Vector3(0, 0.10, 0), "alto": 0.62, "giro": 0.75}
		"cuello", "color_cuello":
			return {"punto": Vector3(0, pecho + 0.16, 0), "alto": 0.7, "giro": 0.3}
		"manos", "color_manos":
			var codo: Vector3 = art["CodoDer"]
			return {"punto": Vector3(codo.x, codo.y - 0.22, 0), "alto": 0.6, "giro": 0.8}
		"espalda", "color_espalda":
			return {"punto": Vector3(0, pecho + 0.05, 0), "alto": 1.15, "giro": PI - 0.55}
		"tatuaje", "lugar_tatuaje":
			return _tatuaje(String(r.get("lugar_tatuaje", "antebrazo_izq")), art, cabeza)
	return ENTERO.duplicate()


## La cara entera, igual para todas las opciones de la cabeza: en el editor la cara queda quieta y solo cambia lo elegido.
## (las fotitos de los casilleros siguen usando el acercamiento de cada cosa)
static func de_cara(art: Dictionary) -> Dictionary:
	return {"punto": Vector3(0, (art["Cabeza"] as Vector3).y + 0.115, 0), "alto": 0.52, "giro": 0.35}


static func _tatuaje(lugar: String, art: Dictionary, cabeza: float) -> Dictionary:
	var lado := -1.0 if lugar.ends_with("izq") else 1.0   # izquierda = x negativa, y se ve girándolo hacia ese lado
	var l := "Izq" if lado < 0.0 else "Der"
	if lugar.begins_with("antebrazo"):
		var codo: Vector3 = art["Codo" + l]
		return {"punto": Vector3(codo.x + lado * 0.03, codo.y - 0.12, -0.04), "alto": 0.5, "giro": lado * 1.25}
	if lugar.begins_with("hombro"):
		var hombro: Vector3 = art["Hombro" + l]
		return {"punto": Vector3(hombro.x + lado * 0.04, hombro.y - 0.10, 0), "alto": 0.5, "giro": lado * 1.25}
	if lugar.begins_with("pierna"):
		var rodilla: Vector3 = art["Rodilla" + l]
		return {"punto": Vector3(rodilla.x, rodilla.y * 0.68, 0), "alto": 0.62, "giro": lado * 1.35}
	if lugar == "cachete":
		return {"punto": Vector3(0, cabeza + 0.09, 0), "alto": 0.36, "giro": 0.7}
	return {"punto": Vector3(0, cabeza + 0.18, 0), "alto": 0.36, "giro": 0.0}


## Metros entre la cámara y lo que mira para que entren `alto` metros.
static func distancia(alto: float) -> float:
	return alto * 0.5 / tan(deg_to_rad(FOV * 0.5))

extends RefCounted
## CUÁNTO MOLESTA CADA PRENDA MOJADA (lo usa scripts/modulos/empapado.gd, interruptor "mojado_pesa").

## Kilos de agua que se chupa cada prenda empapada del todo. Lana, guata y fieltro: muchísimo; algodón: algo;
## sintético, cuero, goma, chapa y plomo: casi nada.
const CHUPA := {
	"telogreika": 2.6, "tapado": 2.8, "tapado_piel": 2.2, "campera": 0.3, "remera": 0.35, "camiseta": 0.2, "camisa": 0.35,
	"acolchado": 1.6, "jean": 0.8, "jogging": 0.7, "short": 0.3,
	"valenki": 1.4, "zapatillas": 0.35, "botas": 0.2, "medias_ojotas": 0.3,
	"ushanka": 0.35, "gorro_lana": 0.2, "pasamontanas": 0.2, "gorra": 0.08, "bufanda": 0.35, "guantes": 0.2, "mitones": 0.15,
	"traje_plomo": 0.0, "mascara_gas": 0.0, "lentes_redondos": 0.0, "lentes_cuadrados": 0.0,
	"casco_obrero": 0.0, "casco_acero": 0.05, "casco_moto": 0.15, "casco_olla": 0.0, "casco_colador": 0.0,
	"chaleco_diarios": 0.8, "chaleco_alfombra": 2.4, "chaleco_cartel": 0.0, "chaleco_miliciano": 0.5,
	"cinturon_conscripto": 0.05, "cinturon_herramientas": 0.1, "canana": 0.1,
	"avoska": 0.1, "mochila_vieja": 1.5, "mochila_pionero": 0.5, "bolso_cartero": 0.4, "mochila_militar": 1.2, "mochila_liquidador": 0.3,
	"veshmeshok": 0.3,  # (poco a propósito: mojado ya carga una quinta parte menos, ver equipo.gd)
}

## Parte de la lluvia que para (0.75 = tres cuartas partes). No hay paraguas: el traje de plomo y la goma, sí.
const PARA_LLUVIA := {
	"traje_plomo": 0.75, "campera": 0.4, "tapado_piel": 0.35, "tapado": 0.2,
	"mascara_gas": 0.1, "casco_obrero": 0.1, "casco_acero": 0.1, "casco_moto": 0.1, "casco_olla": 0.1,
}

## Lo que chapotea el calzado empapado, sumado al ruido de los pasos (andar = 1). Sin nada en los pies: DESCALZO.
const CHAPOTEA := {"valenki": 0.2, "zapatillas": 0.35, "botas": 0.2, "medias_ojotas": 0.45}
const DESCALZO := 0.1

## Entre qué alturas (metros) está cada prenda: con el agua por la rodilla solo se mojan los pies y media pierna.
const ALTURA := {
	"pies": [0.0, 0.2], "piernas": [0.1, 0.9], "cintura": [0.85, 1.0], "manos": [0.7, 0.9], "torso": [0.8, 1.35], "pecho": [0.9, 1.35],
	"espalda": [0.9, 1.35], "cuello": [1.35, 1.5], "sombrero": [1.5, 1.75], "lentes": [1.5, 1.6],
}

## Cuánto enfría cada lugar mojado (suma 1). Lo demás casi no cuenta.
const ENFRIA := {"torso": 0.55, "piernas": 0.3, "pies": 0.15}


static func chupa(tipo: String) -> float:
	return float(CHUPA.get(tipo, 0.0))


## Qué parte de esa prenda queda bajo el agua si te llegó a esta altura (0 = no se sabe: toda).
static func parte(lugar: String, altura: float) -> float:
	if altura <= 0.0 or not ALTURA.has(lugar):
		return 1.0
	return clampf(inverse_lerp(ALTURA[lugar][0], ALTURA[lugar][1], altura), 0.0, 1.0)

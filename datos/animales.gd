extends RefCounted
## ANIMALES: medidas, carácter y pelajes (los modelos están en assets/animales, hechos en _referencias/blender/animales).
##   vida, dano (por golpe), corre / trota / anda en m/s, oido (m a los que oye a alguien andando), vista (m)
##   caracter: "manso" (se aparta), "huye", "embiste", "caza", "ave"
##   radio y alto: el cuerpo para choques, balas y golpes. masa en kg (cuánto frena a un auto).
##   adornos: (opcional) {hueso: .glb de assets/aldeas/objetos}, modelado sobre el animal en reposo.
##   da: lo que se saca al faenarlo {objeto: cantidad}. voz: carpeta de sonidos (animales/<voz>).

const LISTA := {
	"perro_mestizo": {"nombre": "Mongrel", "modelo": "perro_mestizo", "vida": 90.0, "dano": 14.0, "anda": 1.15, "trota": 3.0, "corre": 7.8, "vista": 16.0, "oido": 14.0, "caracter": "huye", "radio": 0.22, "alto": 0.62, "masa": 22.0, "pelo": 0.026, "voz": "perro", "da": {"carne_cruda": 1, "hueso": 1}},
	"perro_duke": {"nombre": "Duke", "modelo": "perro_mestizo", "vida": 90.0, "dano": 14.0, "anda": 1.15, "trota": 3.0, "corre": 7.8, "vista": 16.0, "oido": 14.0, "caracter": "huye", "radio": 0.22, "alto": 0.62, "masa": 22.0, "pelo": 0.026, "voz": "perro", "da": {}, "adornos": {"cabeza": "duke_mullet", "cuello": "duke_panuelo"}},
	"perro_laika": {"nombre": "Laika", "modelo": "perro_laika", "vida": 95.0, "dano": 15.0, "anda": 1.15, "trota": 3.0, "corre": 7.8, "vista": 18.0, "oido": 15.0, "caracter": "huye", "radio": 0.22, "alto": 0.62, "masa": 21.0, "pelo": 0.036, "voz": "perro", "da": {"carne_cruda": 1, "hueso": 1}},
	"perro_salchicha": {"nombre": "Dachshund", "modelo": "perro_salchicha", "vida": 65.0, "dano": 9.0, "anda": 0.95, "trota": 2.4, "corre": 6.6, "vista": 14.0, "oido": 14.0, "caracter": "huye", "radio": 0.17, "alto": 0.40, "masa": 9.0, "pelo": 0.008, "voz": "perro_chico", "da": {"carne_cruda": 1}},
	"lobo": {"nombre": "Wolf", "modelo": "lobo", "vida": 85.0, "dano": 9.0, "anda": 1.3, "trota": 3.4, "corre": 7.4, "vista": 30.0, "oido": 26.0, "caracter": "caza", "radio": 0.26, "alto": 0.85, "masa": 42.0, "pelo": 0.042, "voz": "lobo", "da": {"carne_cruda": 2, "cuero": 1, "hueso": 1}},
	"zorro": {"nombre": "Fox", "modelo": "zorro", "vida": 35.0, "dano": 5.0, "anda": 1.0, "trota": 2.6, "corre": 7.6, "vista": 22.0, "oido": 20.0, "caracter": "huye", "radio": 0.18, "alto": 0.42, "masa": 7.0, "pelo": 0.034, "voz": "zorro", "da": {"carne_cruda": 1, "cuero": 1}},
	"gato": {"nombre": "Cat", "modelo": "gato", "vida": 25.0, "dano": 3.0, "anda": 0.8, "trota": 2.0, "corre": 7.0, "vista": 12.0, "oido": 10.0, "caracter": "huye", "radio": 0.12, "alto": 0.32, "masa": 4.0, "pelo": 0.013, "voz": "gato", "da": {}},
	"rata": {"nombre": "Rat", "modelo": "rata", "vida": 8.0, "dano": 1.0, "anda": 0.7, "trota": 1.4, "corre": 3.6, "vista": 6.0, "oido": 6.0, "caracter": "huye", "radio": 0.08, "alto": 0.16, "masa": 0.4, "pelo": 0.006, "voz": "rata", "da": {}},
	"liebre": {"nombre": "Hare", "modelo": "liebre", "vida": 14.0, "dano": 0.0, "anda": 0.7, "trota": 2.6, "corre": 9.5, "vista": 20.0, "oido": 18.0, "caracter": "huye", "radio": 0.13, "alto": 0.32, "masa": 4.0, "pelo": 0.017, "voz": "liebre", "da": {"carne_cruda": 1, "cuero": 1}},
	"oso": {"nombre": "Bear", "modelo": "oso", "vida": 420.0, "dano": 38.0, "anda": 1.1, "trota": 3.2, "corre": 7.0, "vista": 22.0, "oido": 20.0, "caracter": "embiste", "radio": 0.52, "alto": 1.25, "masa": 260.0, "pelo": 0.055, "voz": "oso", "da": {"carne_cruda": 6, "cuero": 3, "hueso": 2}},
	"vaca": {"nombre": "Cow", "modelo": "vaca", "vida": 240.0, "dano": 12.0, "anda": 0.8, "trota": 2.4, "corre": 5.2, "vista": 14.0, "oido": 12.0, "caracter": "manso", "radio": 0.46, "alto": 1.5, "masa": 520.0, "pelo": 0.007, "voz": "vaca", "da": {"carne_cruda": 6, "cuero": 3, "hueso": 2}},
	"caballo": {"nombre": "Horse", "modelo": "caballo", "vida": 220.0, "dano": 22.0, "anda": 1.3, "trota": 3.8, "corre": 11.5, "vista": 24.0, "oido": 20.0, "caracter": "huye", "radio": 0.44, "alto": 1.7, "masa": 450.0, "pelo": 0.006, "voz": "caballo", "da": {"carne_cruda": 5, "cuero": 3, "hueso": 2}},
	"cerdo": {"nombre": "Pig", "modelo": "cerdo", "vida": 110.0, "dano": 6.0, "anda": 0.6, "trota": 1.9, "corre": 4.4, "vista": 10.0, "oido": 10.0, "caracter": "manso", "radio": 0.32, "alto": 0.78, "masa": 140.0, "pelo": 0.005, "voz": "cerdo", "da": {"carne_cruda": 4, "cuero": 1, "hueso": 1}},
	"jabali": {"nombre": "Wild boar", "modelo": "jabali", "vida": 130.0, "dano": 20.0, "anda": 0.8, "trota": 2.4, "corre": 6.8, "vista": 13.0, "oido": 16.0, "caracter": "embiste", "radio": 0.30, "alto": 0.80, "masa": 95.0, "pelo": 0.032, "voz": "jabali", "da": {"carne_cruda": 3, "cuero": 2, "hueso": 1}},
	"oveja": {"nombre": "Sheep", "modelo": "oveja", "vida": 70.0, "dano": 3.0, "anda": 0.7, "trota": 2.0, "corre": 5.0, "vista": 13.0, "oido": 12.0, "caracter": "manso", "radio": 0.30, "alto": 0.85, "masa": 60.0, "pelo": 0.050, "voz": "oveja", "da": {"carne_cruda": 2, "cuero": 2, "hueso": 1}},
	"cabra": {"nombre": "Goat", "modelo": "cabra", "vida": 70.0, "dano": 8.0, "anda": 0.8, "trota": 2.3, "corre": 5.6, "vista": 15.0, "oido": 13.0, "caracter": "manso", "radio": 0.26, "alto": 0.85, "masa": 45.0, "pelo": 0.024, "voz": "cabra", "da": {"carne_cruda": 2, "cuero": 1, "hueso": 1}},
	"ciervo": {"nombre": "Deer", "modelo": "ciervo", "vida": 90.0, "dano": 14.0, "anda": 1.0, "trota": 3.4, "corre": 11.0, "vista": 32.0, "oido": 28.0, "caracter": "huye", "radio": 0.32, "alto": 1.35, "masa": 110.0, "pelo": 0.012, "voz": "ciervo", "da": {"carne_cruda": 4, "cuero": 2, "hueso": 2}},
	"gallina": {"nombre": "Hen", "modelo": "gallina", "vida": 10.0, "dano": 1.0, "anda": 0.45, "trota": 1.2, "corre": 3.0, "vista": 7.0, "oido": 7.0, "caracter": "manso", "radio": 0.13, "alto": 0.38, "masa": 2.0, "pelo": 0.010, "voz": "gallina", "da": {"carne_cruda": 1}},
	"cuervo": {"nombre": "Crow", "modelo": "cuervo", "vida": 6.0, "dano": 1.0, "anda": 0.35, "trota": 0.8, "corre": 1.2, "vista": 11.0, "oido": 11.0, "caracter": "ave", "radio": 0.10, "alto": 0.26, "masa": 0.5, "pelo": 0.0, "voz": "cuervo", "da": {}},
	"loro": {"nombre": "Parrot", "modelo": "loro", "vida": 12.0, "dano": 1.0, "anda": 0.3, "trota": 0.7, "corre": 1.0, "vista": 9.0, "oido": 9.0, "caracter": "ave", "radio": 0.09, "alto": 0.26, "masa": 0.4, "pelo": 0.0, "voz": "loro", "da": {}},
}

## Chicos: no estorban a nadie, y un vehículo rápido los aplasta.
const CHICOS := ["gato", "rata", "liebre", "gallina", "cuervo", "loro"]

## Pelajes: [nombre, lomo, base, claro, color de las manchas, cuánta mancha (0..1), tamaño de las manchas]
const PELAJES := {
	"perro_mestizo": [
		["tawny", Color(0.10, 0.055, 0.03), Color(0.34, 0.19, 0.09), Color(0.62, 0.52, 0.38), Color.WHITE, 0.0, 5.0],
		["patchy", Color(0.05, 0.04, 0.035), Color(0.55, 0.49, 0.40), Color(0.66, 0.60, 0.50), Color(0.06, 0.042, 0.032), 0.46, 5.2],
		["black", Color(0.012, 0.011, 0.012), Color(0.030, 0.026, 0.025), Color(0.50, 0.44, 0.35), Color.WHITE, 0.0, 5.0],
		["grey", Color(0.06, 0.06, 0.06), Color(0.21, 0.20, 0.18), Color(0.55, 0.52, 0.46), Color(0.10, 0.095, 0.09), 0.36, 7.0],
		["brindle", Color(0.03, 0.02, 0.014), Color(0.17, 0.085, 0.036), Color(0.46, 0.36, 0.24), Color(0.035, 0.022, 0.015), 0.44, 13.0]],
	"perro_duke": [["duke", Color(0.17, 0.085, 0.035), Color(0.42, 0.23, 0.10), Color(0.80, 0.75, 0.66), Color.WHITE, 0.0, 5.0]],
	"perro_laika": [
		["grey", Color(0.06, 0.06, 0.065), Color(0.22, 0.20, 0.19), Color(0.66, 0.62, 0.55), Color.WHITE, 0.0, 5.0],
		["cosmonaut", Color(0.045, 0.028, 0.018), Color(0.62, 0.57, 0.48), Color(0.70, 0.66, 0.58), Color(0.10, 0.052, 0.028), 0.38, 4.0],
		["red", Color(0.15, 0.06, 0.02), Color(0.44, 0.19, 0.06), Color(0.68, 0.58, 0.44), Color.WHITE, 0.0, 5.0]],
	"perro_salchicha": [
		["rust", Color(0.05, 0.03, 0.02), Color(0.26, 0.11, 0.05), Color(0.42, 0.22, 0.10), Color.WHITE, 0.0, 5.0],
		["black and tan", Color(0.014, 0.012, 0.011), Color(0.026, 0.021, 0.019), Color(0.36, 0.17, 0.065), Color.WHITE, 0.0, 5.0]],
	"lobo": [["grey", Color(0.05, 0.048, 0.045), Color(0.20, 0.18, 0.155), Color(0.46, 0.42, 0.36), Color.WHITE, 0.0, 5.0],
		["dark", Color(0.02, 0.02, 0.02), Color(0.085, 0.078, 0.07), Color(0.26, 0.24, 0.21), Color.WHITE, 0.0, 5.0]],
	"zorro": [["red", Color(0.035, 0.018, 0.012), Color(0.46, 0.16, 0.035), Color(0.72, 0.66, 0.56), Color.WHITE, 0.0, 5.0]],
	"gato": [["tabby", Color(0.06, 0.05, 0.045), Color(0.24, 0.20, 0.16), Color(0.60, 0.56, 0.50), Color(0.05, 0.04, 0.034), 0.44, 17.0],
		["black", Color(0.01, 0.01, 0.01), Color(0.018, 0.017, 0.017), Color(0.03, 0.028, 0.027), Color.WHITE, 0.0, 5.0],
		["ginger", Color(0.26, 0.10, 0.025), Color(0.50, 0.23, 0.07), Color(0.72, 0.62, 0.48), Color(0.30, 0.11, 0.03), 0.42, 17.0],
		["grey and white", Color(0.20, 0.21, 0.23), Color(0.36, 0.37, 0.39), Color(0.86, 0.85, 0.82), Color(0.17, 0.18, 0.20), 0.30, 15.0]],
	"rata": [["brown", Color(0.035, 0.03, 0.028), Color(0.13, 0.10, 0.08), Color(0.32, 0.27, 0.22), Color.WHITE, 0.0, 5.0]],
	"liebre": [["brown", Color(0.09, 0.06, 0.035), Color(0.27, 0.19, 0.11), Color(0.60, 0.54, 0.45), Color.WHITE, 0.0, 5.0]],
	"oso": [["brown", Color(0.030, 0.018, 0.010), Color(0.10, 0.055, 0.028), Color(0.22, 0.13, 0.07), Color.WHITE, 0.0, 5.0]],
	"vaca": [["black pied", Color(0.014, 0.012, 0.011), Color(0.022, 0.019, 0.017), Color(0.58, 0.52, 0.44), Color(0.64, 0.60, 0.52), 0.53, 2.1],
		["brown", Color(0.030, 0.020, 0.016), Color(0.13, 0.055, 0.028), Color(0.62, 0.57, 0.48), Color.WHITE, 0.0, 5.0],
		["red pied", Color(0.10, 0.035, 0.018), Color(0.19, 0.068, 0.030), Color(0.62, 0.56, 0.47), Color(0.64, 0.59, 0.50), 0.47, 2.0]],
	"caballo": [["bay", Color(0.018, 0.012, 0.010), Color(0.16, 0.065, 0.028), Color(0.55, 0.50, 0.44), Color.WHITE, 0.0, 5.0],
		["grey", Color(0.09, 0.088, 0.085), Color(0.36, 0.34, 0.31), Color(0.60, 0.57, 0.52), Color(0.24, 0.23, 0.215), 0.42, 9.0]],
	"cerdo": [["pink", Color(0.42, 0.20, 0.16), Color(0.56, 0.30, 0.24), Color(0.66, 0.42, 0.35), Color.WHITE, 0.0, 5.0],
		["spotted", Color(0.40, 0.20, 0.16), Color(0.52, 0.29, 0.23), Color(0.62, 0.40, 0.33), Color(0.045, 0.035, 0.032), 0.38, 3.6]],
	"jabali": [["dark", Color(0.022, 0.017, 0.014), Color(0.075, 0.055, 0.040), Color(0.16, 0.12, 0.09), Color.WHITE, 0.0, 5.0]],
	"oveja": [["white", Color(0.30, 0.27, 0.22), Color(0.52, 0.48, 0.40), Color(0.60, 0.56, 0.47), Color.WHITE, 0.0, 5.0],
		["black", Color(0.025, 0.020, 0.018), Color(0.060, 0.048, 0.040), Color(0.10, 0.08, 0.07), Color.WHITE, 0.0, 5.0]],
	"cabra": [["tan", Color(0.04, 0.03, 0.025), Color(0.34, 0.27, 0.20), Color(0.62, 0.58, 0.50), Color.WHITE, 0.0, 5.0],
		["white", Color(0.42, 0.38, 0.31), Color(0.60, 0.56, 0.48), Color(0.66, 0.62, 0.54), Color(0.10, 0.07, 0.05), 0.34, 2.6]],
	"ciervo": [["red", Color(0.07, 0.035, 0.018), Color(0.24, 0.115, 0.05), Color(0.56, 0.46, 0.34), Color.WHITE, 0.0, 5.0]],
	"gallina": [["brown", Color(0.10, 0.028, 0.010), Color(0.30, 0.095, 0.025), Color(0.52, 0.27, 0.08), Color.WHITE, 0.0, 5.0],
		["white", Color(0.50, 0.47, 0.40), Color(0.62, 0.59, 0.52), Color(0.68, 0.65, 0.58), Color.WHITE, 0.0, 5.0],
		["black", Color(0.012, 0.014, 0.014), Color(0.025, 0.026, 0.026), Color(0.06, 0.05, 0.04), Color.WHITE, 0.0, 5.0]],
	"cuervo": [["black", Color(0.008, 0.008, 0.012), Color(0.014, 0.014, 0.019), Color(0.022, 0.022, 0.030), Color.WHITE, 0.0, 5.0]],
	"loro": [["red", Color(0.42, 0.02, 0.015), Color(0.045, 0.22, 0.035), Color(0.50, 0.38, 0.05), Color.WHITE, 0.0, 5.0]],
}

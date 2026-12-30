class_name Botin
extends RefCounted
## LA TABLA DEL BOTÍN (23/12/2026). Todo lo que el jugador encuentra sale de aquí: muebles, tiendas, vehículos, cuerpos y
## escenas del camino. Cada fila es  [clave del objeto (datos/objetos.gd), probabilidad, mínimo, máximo].
##   SITIOS     por clase de mueble o contenedor   (qué mueble es de qué clase: GUARDA, en datos/muebles_nuevos.gd)
##   LUGARES    lo que se SUMA según el edificio (consultorio, milicia, dacha...): el mismo cajón, distinta vida
##   POR_CUARTO clase de un mueble desconocido, según el cuarto donde esté
##   VEHICULOS  baúl y cabina por clase de vehículo · HISTORIAS: de quién era ese auto
##   PERSONAS   lo que lleva encima un infectado o un rival, según su ropa
##   ESCENAS    lo de los contenedores sueltos del mundo (mochila, valija, cajón militar...)
## Un objeto nuevo entra en la tabla escribiendo su fila, o desde su ficha con  "en_muebles": {"heladera": [0.2, 1, 2]}.
## Regla de las filas: las claves que no existan se saltan solas. RAREZA dice qué es valioso: eso no sube con la ABUNDANCIA.
##
## Mismo mapa = mismo botín:  Botin.sortear(filas, azar)  tira SIEMPRE los mismos dados, salga lo que salga.

const Equipo := preload("res://datos/equipo_botin.gd")  # mochilas, cinturones, chalecos y cascos: dónde sale cada uno

## Armas viejas que por ahora no se encuentran (26/12/2026): no apuntan y se agarran mal. Los dados se tiran igual, así el
## resto del botín de cada mapa no cambia. Quien ya tenga una en su partida la conserva. Para devolverlas, borrarlas de acá.
const ESCONDIDAS := ["comisaria", "revolver", "tambor"]

const RAREZA := {
	"raro": ["comisaria", "revolver", "doscanos", "cerrojo", "asalto", "tambor", "antibiotico", "k", "x", "z", "y", "q", "w", "d", "n",
		"traje_plomo", "mascara_gas", "contador", "suero", "fusible", "tubo_cosmonauta", "zapador", "hacha", "tapado_piel",
		"sable", "espadon", "hacha_bombero", "bayoneta",
		"lanzacohetes", "cohete", "dinamita", "granada", "maza", "carga"],
	"util": ["moneda", "racion", "l", "tushonka", "v", "r", "f", "balas_pistola", "cartuchos", "balas_fusil", "analgesico", "yodo", "yoduro",
		"jeringa", "ferula", "pastillas_yodo", "martillo", "hoz", "llave", "cano", "balalaika", "botella", "p", "cana", "telogreika", "tapado",
		"campera", "valenki", "medalla", "vodka", "abrelatas",
		"cuchillo", "cuchilla", "hachuela", "palanca", "cabilla", "tabla", "sarten", "hockey", "senal", "rodillo", "sopapa"],
}  # lo que no está aquí es "comun"
const ABUNDANCIA := {"comun": 1.4, "util": 1.15, "raro": 1.0}
const TOPE := 0.95
const CONSUELO := 0.6  # si no salió nada, cuántas veces aparece igual alguna cosa común (así hay menos cajones vacíos)

const SITIOS := {
	"horno": [["fosforos", 0.45, 1, 2], ["l", 0.12, 1, 1], ["o", 0.15, 1, 1], ["moneda", 0.1, 1, 2], ["blini", 0.08, 1, 2], ["pan_negro", 0.08, 1, 1], ["sarten", 0.08, 1, 1]],
	"heladera": [["l", 0.3, 1, 1], ["a", 0.4, 1, 1], ["g", 0.3, 1, 2], ["leche", 0.12, 1, 1], ["huevo", 0.15, 1, 3], ["racion", 0.12, 1, 1]],
	"cocina": [["l", 0.22, 1, 1], ["a", 0.2, 1, 1], ["t", 0.4, 1, 2], ["fosforos", 0.35, 1, 2], ["jabon", 0.3, 1, 1], ["moneda", 0.15, 1, 3], ["cuchillo", 0.07, 1, 1], ["sarten", 0.05, 1, 1], ["rodillo", 0.035, 1, 1]],
	"alacena": [["l", 0.38, 1, 2], ["a", 0.2, 1, 1], ["g", 0.12, 1, 1], ["fosforos", 0.25, 1, 1], ["racion", 0.2, 1, 2], ["moneda", 0.15, 1, 4]],
	"conservas": [["g", 0.7, 1, 3], ["l", 0.25, 1, 1], ["s", 0.2, 1, 3]],
	"sala": [["moneda", 0.35, 1, 5], ["bombilla", 0.25, 1, 2], ["medalla", 0.12, 1, 1], ["insignia", 0.22, 1, 2], ["carnet", 0.15, 1, 1], ["cinta", 0.2, 1, 1], ["valvula", 0.15, 1, 2], ["fosforos", 0.2, 1, 1], ["sable", 0.004, 1, 1]],
	"libros": [["manual", 0.4, 1, 1], ["papel", 0.5, 1, 4], ["periodico", 0.3, 1, 1], ["moneda", 0.12, 1, 2], ["racion", 0.08, 1, 1]],
	"ropero": [["tela", 0.4, 1, 1], ["t", 0.45, 1, 2], ["moneda", 0.35, 1, 4], ["hilo", 0.2, 1, 1], ["insignia", 0.18, 1, 1], ["carnet", 0.12, 1, 1], ["hockey", 0.015, 1, 1]],
	"comoda": [["t", 0.45, 1, 2], ["hilo", 0.35, 1, 1], ["tela", 0.25, 1, 1], ["moneda", 0.3, 1, 5], ["medalla", 0.1, 1, 1], ["jabon", 0.15, 1, 1]],
	"mesita": [["fosforos", 0.3, 1, 1], ["moneda", 0.35, 1, 3], ["despertador", 0.12, 1, 1], ["v", 0.15, 1, 1], ["periodico", 0.2, 1, 1], ["papel", 0.15, 1, 1]],
	"escritorio": [["papel", 0.6, 1, 4], ["formulario", 0.4, 1, 2], ["tiza", 0.15, 1, 1], ["moneda", 0.2, 1, 3], ["pegamento", 0.2, 1, 1], ["cinta", 0.15, 1, 1]],
	"botiquin": [["v", 0.55, 1, 2], ["k", 0.14, 1, 1], ["r", 0.14, 1, 1], ["jabon", 0.25, 1, 1]],
	"bano": [["jabon", 0.55, 1, 2], ["t", 0.45, 1, 2], ["periodico", 0.3, 1, 1], ["v", 0.12, 1, 1], ["moneda", 0.15, 1, 2], ["analgesico", 0.05, 1, 1], ["sopapa", 0.12, 1, 1]],
	"recibidor": [["moneda", 0.4, 1, 4], ["t", 0.25, 1, 1], ["carnet", 0.15, 1, 1], ["fosforos", 0.2, 1, 1], ["hilo", 0.1, 1, 1]],
	"correo": [["periodico", 0.7, 1, 1], ["formulario", 0.5, 1, 2], ["racion", 0.25, 1, 1], ["moneda", 0.1, 1, 1]],
	"taller": [["c", 0.55, 2, 6], ["soga", 0.22, 1, 1], ["tornillos", 0.4, 1, 1], ["alambre", 0.35, 1, 2], ["resorte", 0.3, 1, 2], ["engranaje", 0.3, 1, 2], ["cinta", 0.35, 1, 1], ["cobre", 0.2, 1, 1], ["h", 0.35, 1, 2], ["pegamento", 0.2, 1, 1], ["x", 0.08, 1, 1], ["z", 0.05, 1, 1], ["palanca", 0.05, 1, 1], ["hachuela", 0.04, 1, 1], ["maza", 0.012, 1, 1]],
	"deposito": [["m", 0.4, 1, 2], ["soga", 0.15, 1, 1], ["c", 0.3, 1, 4], ["l", 0.2, 1, 2], ["t", 0.25, 1, 1], ["bombilla", 0.25, 1, 2], ["alambre", 0.2, 1, 1], ["engranaje", 0.2, 1, 3], ["h", 0.25, 1, 1], ["tabla", 0.05, 1, 1], ["hachuela", 0.025, 1, 1], ["cabilla", 0.02, 1, 1]],
	"oficina": [["formulario", 0.7, 1, 4], ["papel", 0.6, 2, 6], ["sello", 0.15, 1, 1], ["moneda", 0.2, 1, 3], ["carnet", 0.15, 1, 1], ["racion", 0.15, 1, 2], ["pegamento", 0.12, 1, 1]],
	"escuela": [["tiza", 0.6, 1, 3], ["papel", 0.5, 1, 3], ["pegamento", 0.25, 1, 1], ["insignia", 0.3, 1, 1], ["manual", 0.2, 1, 1], ["hockey", 0.03, 1, 1]],
	"caja_fuerte": [["moneda", 0.95, 8, 25], ["racion", 0.6, 2, 5], ["medalla", 0.4, 1, 2], ["sello", 0.4, 1, 1], ["f", 0.3, 1, 1], ["balas_pistola", 0.25, 3, 8]],
	"taquilla": [["t", 0.35, 1, 1], ["jabon", 0.25, 1, 1], ["moneda", 0.3, 1, 3], ["insignia", 0.25, 1, 1], ["l", 0.15, 1, 1], ["v", 0.15, 1, 1], ["carnet", 0.15, 1, 1]],
	"armero": [["f", 0.55, 1, 2], ["resorte", 0.35, 1, 1], ["t", 0.4, 1, 1], ["medalla", 0.1, 1, 1], ["cartuchos", 0.35, 2, 6], ["balas_pistola", 0.4, 4, 10], ["balas_fusil", 0.25, 2, 6], ["bayoneta", 0.12, 1, 1]],
	"comercio": [["moneda", 0.45, 1, 6], ["papel", 0.45, 1, 3], ["racion", 0.3, 1, 2], ["l", 0.2, 1, 1], ["o", 0.2, 1, 1], ["cigarrillos", 0.15, 1, 1]],
	"registradora": [["moneda", 0.9, 3, 14], ["racion", 0.3, 1, 2]],
	"gondola": [["l", 0.65, 1, 2], ["g", 0.25, 1, 2], ["jabon", 0.2, 1, 1], ["vodka", 0.08, 1, 1]],
	"verdura": [["g", 0.75, 1, 3], ["s", 0.4, 1, 4]],
	"bar": [["a", 0.5, 1, 2], ["moneda", 0.4, 1, 5], ["fosforos", 0.35, 1, 2], ["t", 0.3, 1, 1], ["vodka", 0.45, 1, 2], ["cigarrillos", 0.2, 1, 1], ["radio_portatil", 0.12, 1, 1]],
	"kiosco": [["periodico", 0.95, 1, 3], ["fosforos", 0.5, 1, 2], ["moneda", 0.4, 1, 5], ["insignia", 0.35, 1, 2], ["cigarrillos", 0.5, 1, 2]],
	"basura": [["o", 0.12, 1, 1], ["t", 0.3, 1, 1], ["h", 0.25, 1, 1], ["periodico", 0.35, 1, 1], ["alambre", 0.12, 1, 1], ["moneda", 0.06, 1, 1], ["tabla", 0.05, 1, 1], ["sopapa", 0.02, 1, 1]],
	# tiendas (MS-05): casi todo vacío, pero lo que hay es de lo que toca
	"carniceria": [["carne_cruda", 0.75, 1, 3], ["salchicha", 0.5, 1, 2], ["tocino", 0.35, 1, 1], ["hueso", 0.3, 1, 2], ["cuchilla", 0.25, 1, 1]],
	"panadero": [["pan_negro", 0.6, 1, 2], ["harina", 0.5, 1, 2], ["fosforos", 0.2, 1, 1], ["rodillo", 0.3, 1, 1]],
	"olla": [["sopa_repollo", 0.7, 1, 2], ["remolacha", 0.35, 1, 2], ["papa", 0.4, 1, 3]],
	"comedor": [["te", 0.4, 1, 1], ["pan_negro", 0.35, 1, 1], ["kasha", 0.4, 1, 1], ["kvas", 0.25, 1, 1], ["moneda", 0.3, 1, 3], ["cuchilla", 0.05, 1, 1], ["cuchillo", 0.05, 1, 1]],
	"establo": [["s", 0.5, 1, 4], ["huevo", 0.2, 1, 2], ["t", 0.2, 1, 1]],
	"jardin": [["p", 0.18, 1, 1], ["s", 0.55, 1, 4], ["alambre", 0.2, 1, 1]],
	# cuartos y edificios que faltaban (el que los ponga solo tiene que nombrar la clase en GUARDA)
	"mesada": [["t", 0.4, 1, 2], ["fosforos", 0.35, 1, 2], ["jabon", 0.3, 1, 1], ["l", 0.22, 1, 1], ["a", 0.2, 1, 1], ["abrelatas", 0.18, 1, 1], ["o", 0.2, 1, 2], ["moneda", 0.15, 1, 3], ["cuchillo", 0.06, 1, 1], ["sarten", 0.04, 1, 1]],
	"lavadero": [["jabon", 0.6, 1, 2], ["t", 0.5, 1, 3], ["hilo", 0.25, 1, 1], ["tela", 0.2, 1, 1], ["medias_ojotas", 0.15, 1, 1], ["alambre", 0.15, 1, 1], ["moneda", 0.25, 1, 2]],
	"garaje": [["h", 0.45, 1, 3], ["soga", 0.35, 1, 1], ["radio_portatil", 0.15, 1, 1], ["c", 0.4, 2, 6], ["t", 0.4, 1, 2], ["alambre", 0.25, 1, 2], ["tornillos", 0.35, 1, 2], ["cinta", 0.2, 1, 1], ["o", 0.3, 1, 1], ["pepinillos", 0.15, 1, 2],
		["n", 0.08, 1, 1], ["x", 0.08, 1, 1], ["w", 0.06, 1, 1], ["y", 0.05, 1, 1], ["llave", 0.08, 1, 1], ["vodka", 0.12, 1, 1], ["palanca", 0.06, 1, 1], ["senal", 0.03, 1, 1]],
	"fabrica": [["engranaje", 0.5, 1, 4], ["tornillos", 0.5, 1, 3], ["cobre", 0.3, 1, 2], ["valvula", 0.3, 1, 2], ["h", 0.5, 1, 3], ["alambre", 0.3, 1, 2], ["resorte", 0.3, 1, 2], ["formulario", 0.3, 1, 2], ["llave", 0.08, 1, 1], ["z", 0.05, 1, 1], ["cabilla", 0.05, 1, 1], ["maza", 0.03, 1, 1], ["palanca", 0.05, 1, 1]],
	"koljos": [["papa", 0.5, 1, 4], ["s", 0.45, 1, 4], ["remolacha", 0.35, 1, 3], ["t", 0.3, 1, 2], ["leche", 0.15, 1, 1], ["alambre", 0.25, 1, 2], ["hoz", 0.06, 1, 1], ["formulario", 0.2, 1, 2], ["hachuela", 0.04, 1, 1]],
	"puerto": [["pescado", 0.4, 1, 2], ["soga", 0.45, 1, 1], ["kilka", 0.35, 1, 2], ["alga", 0.3, 1, 1], ["t", 0.4, 1, 2], ["c", 0.3, 3, 8], ["cana", 0.08, 1, 1], ["alambre", 0.25, 1, 2], ["vodka", 0.12, 1, 1], ["cuchillo", 0.05, 1, 1], ["palanca", 0.03, 1, 1]],
	"caja_pescado": [["pescado", 0.55, 1, 2], ["kilka", 0.2, 1, 1], ["t", 0.3, 1, 1], ["c", 0.3, 4, 10]],
	"nasa": [["pescado", 0.35, 1, 1], ["t", 0.35, 1, 2], ["alga", 0.15, 1, 1], ["m", 0.25, 1, 1]],
	"redes": [["t", 0.8, 1, 3], ["cana", 0.3, 1, 1], ["pescado", 0.2, 1, 1], ["hilo", 0.3, 1, 1]],
	"cajas_pila": [["l", 0.5, 1, 2], ["m", 0.5, 1, 2], ["c", 0.5, 5, 15], ["v", 0.2, 1, 1], ["h", 0.4, 1, 2], ["formulario", 0.3, 1, 2]],
	# los muebles del pueblo viejo (datos/muebles.gd)
	"armario": [["m", 0.5, 1, 2], ["c", 0.35, 1, 3], ["a", 0.2, 1, 1], ["t", 0.45, 1, 2], ["s", 0.15, 1, 3], ["o", 0.04, 1, 1]],
	"cajonera": [["c", 0.45, 1, 4], ["l", 0.3, 1, 1], ["a", 0.25, 1, 1], ["t", 0.3, 1, 1], ["h", 0.3, 1, 1], ["s", 0.2, 1, 3], ["x", 0.04, 1, 1], ["z", 0.04, 1, 1]],
	"nada_claro": [["t", 0.4, 1, 1], ["papel", 0.35, 1, 2], ["moneda", 0.3, 1, 3], ["h", 0.2, 1, 1], ["fosforos", 0.2, 1, 1]],
}

## Mueble que nadie clasificó: se adivina por su nombre y, si no, por el cuarto.
const POR_NOMBRE := {"heladera": "heladera", "botiquin": "botiquin", "alacena": "alacena", "mesada": "mesada", "bajomesada": "mesada", "cocina": "horno", "horno": "horno",
	"lavarropas": "lavadero", "lavadero": "lavadero", "pileta": "mesada", "banera": "bano", "ropero": "ropero", "placard": "ropero", "comoda": "comoda", "estante": "deposito",
	"escritorio": "escritorio", "archivador": "oficina", "taquilla": "taquilla", "herramienta": "garaje", "cajon": "deposito", "caja": "deposito", "armario": "ropero"}
const POR_CUARTO := {"cocina": "alacena", "comedor": "alacena", "bano": "bano", "lavadero": "lavadero", "dormitorio": "comoda", "dormitorio_ninos": "comoda", "sala": "sala", "despacho": "escritorio",
	"taller": "taller", "garaje": "garaje", "deposito": "deposito", "sotano": "conservas", "despensa": "conservas", "oficina": "oficina", "consultorio": "botiquin", "farmacia": "botiquin",
	"tienda": "comercio", "cuartel": "taquilla", "aula": "escuela", "escuela": "escuela", "entrada": "recibidor", "recibidor": "recibidor", "pasillo": "recibidor", "establo": "koljos",
	"frigorifica": "carniceria", "bar": "bar", "biblioteca": "libros", "fabrica": "fabrica", "puerto": "puerto",
	"enfermeria": "botiquin", "quirofano": "botiquin", "morgue": "botiquin", "correo": "correo", "arsenal": "taquilla", "cuerpo_guardia": "taquilla", "celda": "nada_claro", "hangar": "garaje",
	"mercado": "verdura", "vestuario": "taquilla", "vagon": "ropero", "torre_alta": "taquilla", "torre": "deposito", "salon": "oficina", "sala_comite": "escritorio", "estudio": "oficina", "calderas": "taller"}

## Edificio (edificio.nombre) -> lo que se suma a cada clase de sus muebles. "*" = a todos.
const LUGARES := {
	"consultorio": {"botiquin": [["analgesico", 0.25, 1, 2], ["jeringa", 0.2, 1, 1], ["ferula", 0.15, 1, 1]], "oficina": [["yodo", 0.12, 1, 1], ["v", 0.2, 1, 2]], "taquilla": [["v", 0.3, 1, 2], ["guantes", 0.2, 1, 1]], "basura": [["jeringa", 0.12, 1, 1]]},
	"farmacia": {"comercio": [["analgesico", 0.25, 1, 2], ["carbon", 0.3, 1, 2], ["yodo", 0.2, 1, 1], ["jabon", 0.3, 1, 1]], "gondola": [["jabon", 0.35, 1, 2], ["v", 0.25, 1, 1], ["carbon", 0.25, 1, 2]]},
	"milicia": {"oficina": [["balas_pistola", 0.08, 2, 6], ["cigarrillos", 0.25, 1, 4], ["insignia", 0.2, 1, 1]], "taquilla": [["doscanos", 0.06, 1, 1], ["asalto", 0.03, 1, 1], ["ushanka", 0.12, 1, 1], ["balas_pistola", 0.12, 2, 6], ["cigarrillos", 0.25, 1, 3]], "escritorio": [["cigarrillos", 0.25, 1, 3]]},
	"militares": {"taquilla": [["balas_fusil", 0.3, 4, 12], ["balas_pistola", 0.3, 4, 12], ["asalto", 0.05, 1, 1], ["cerrojo", 0.1, 1, 1], ["mascara_gas", 0.1, 1, 1], ["cigarrillos", 0.25, 1, 4]],
		"armero": [["asalto", 0.1, 1, 1], ["cerrojo", 0.15, 1, 1], ["zapador", 0.2, 1, 1], ["bayoneta", 0.2, 1, 1]], "deposito": [["tushonka", 0.35, 1, 3], ["balas_fusil", 0.15, 4, 10], ["galletas", 0.25, 1, 2]], "oficina": [["formulario", 0.4, 1, 2], ["sello", 0.1, 1, 1]]},
	"barraca": {"taquilla": [["galletas", 0.3, 1, 2], ["cigarrillos", 0.3, 1, 4]], "deposito": [["tushonka", 0.2, 1, 2]], "comoda": [["bufanda", 0.12, 1, 1]]},
	"bomberos": {"taller": [["llave", 0.05, 1, 1], ["cigarrillos", 0.2, 1, 3], ["pepinillos", 0.12, 1, 1], ["hacha_bombero", 0.2, 1, 1], ["palanca", 0.1, 1, 1]], "taquilla": [["hacha_bombero", 0.15, 1, 1]], "deposito": [["n", 0.05, 1, 1], ["papa", 0.25, 2, 5], ["pepinillos", 0.25, 1, 2]]},
	"garajes": {"taller": [["llave", 0.05, 1, 1], ["cigarrillos", 0.2, 1, 3], ["pepinillos", 0.12, 1, 1]], "deposito": [["n", 0.05, 1, 1], ["papa", 0.25, 2, 5], ["pepinillos", 0.25, 1, 2]]},
	"casa_campo": {"cocina": [["papa", 0.25, 1, 3]], "alacena": [["huevo", 0.12, 1, 3], ["harina", 0.12, 1, 1]], "deposito": [["papa", 0.35, 1, 4], ["s", 0.3, 1, 3]], "ropero": [["valenki", 0.08, 1, 1], ["doscanos", 0.18, 1, 1]]},
	"cabana": {"cocina": [["te", 0.2, 1, 1], ["pescado", 0.12, 1, 1]], "ropero": [["telogreika", 0.08, 1, 1], ["cerrojo", 0.25, 1, 1]], "deposito": [["cana", 0.08, 1, 1], ["alambre", 0.2, 1, 2]], "taller": [["cana", 0.08, 1, 1]]},
	"dacha": {"deposito": [["s", 0.3, 1, 4], ["pepinillos", 0.2, 1, 1], ["hachuela", 0.06, 1, 1]], "alacena": [["te", 0.15, 1, 1], ["pepinillos", 0.15, 1, 1]], "sala": [["balalaika", 0.01, 1, 1]]},
	"jruschovka": {"recibidor": [["periodico", 0.25, 1, 1]], "comoda": [["medias_ojotas", 0.1, 1, 1]], "alacena": [["te", 0.12, 1, 1]]},
	"cultura": {"libros": [["periodico", 0.25, 1, 2]], "taquilla": [["balalaika", 0.04, 1, 1], ["sable", 0.03, 1, 1], ["espadon", 0.05, 1, 1]], "escritorio": [["insignia", 0.2, 1, 2]], "oficina": [["insignia", 0.2, 1, 2]]},
	"planta_admin": {"taquilla": [["pastillas_yodo", 0.12, 1, 1], ["jabon", 0.2, 1, 1], ["hacha_bombero", 0.03, 1, 1]], "oficina": [["pastillas_yodo", 0.04, 1, 1], ["formulario", 0.3, 1, 3]], "botiquin": [["pastillas_yodo", 0.35, 1, 2]], "taller": [["cobre", 0.25, 1, 2]]},
	"comedor": {"alacena": [["kasha", 0.2, 1, 1], ["harina", 0.15, 1, 1], ["cuchilla", 0.05, 1, 1], ["sarten", 0.05, 1, 1]], "taquilla": [["pan_negro", 0.15, 1, 1]]},
	"panaderia": {"comercio": [["pan_negro", 0.25, 1, 1]], "deposito": [["harina", 0.35, 1, 2], ["rodillo", 0.12, 1, 1]], "gondola": [["pan_negro", 0.35, 1, 2]]},
	"bar": {"deposito": [["botella_vacia", 0.5, 1, 4], ["vodka", 0.15, 1, 2]], "basura": [["botella_vacia", 0.5, 1, 3]]},
}
const LUGAR_COMO := {"hospital": "consultorio", "sanatorio": "consultorio", "prision": "milicia", "tropa": "militares", "k_arsenal": "militares", "k_puerta": "militares", "k_torre_no": "militares", "k_torre_ne": "militares",
	"k_torre_so": "militares", "k_torre_se": "militares", "k_tuneles": "militares", "metro_anden": "milicia", "k_palacio": "cultura", "cine": "cultura", "bloque9": "jruschovka", "jruschovka_mosaico": "jruschovka", "ruina": "jruschovka",
	"mercado": "comedor", "hangar": "garajes", "vagon": "barraca", "estacion": "barraca", "dacha_galeria": "dacha", "dacha_altillo": "dacha", "dacha_torre": "dacha", "casa_dos": "jruschovka", "casa_doble": "jruschovka", "koljos": "casa_campo"}

## Armas de época y munición (MS-07): escasas a propósito. Se suman a su clase sin sortearse dos veces.
const ARMAS := {
	# En las casas: herramientas, una escopeta de la abuela muy de vez en cuando
	"casa": [["balas_pistola", 0.05, 2, 6], ["cartuchos", 0.04, 1, 3], ["martillo", 0.025, 1, 1], ["hoz", 0.02, 1, 1],
		["llave", 0.015, 1, 1], ["cano", 0.02, 1, 1], ["balalaika", 0.012, 1, 1], ["hacha", 0.01, 1, 1],
		["doscanos", 0.007, 1, 1], ["balas_pistola", 0.006, 4, 8], ["botella", 0.02, 1, 1], ["cuchillo", 0.02, 1, 1], ["sarten", 0.012, 1, 1], ["tabla", 0.012, 1, 1]],
	# En los baúles de los coches corrientes
	"baul": [["llave", 0.06, 1, 1], ["martillo", 0.05, 1, 1], ["cano", 0.03, 1, 1], ["hoz", 0.03, 1, 1], ["hacha", 0.02, 1, 1],
		["cartuchos", 0.05, 1, 4], ["balas_pistola", 0.04, 2, 6], ["doscanos", 0.012, 1, 1], ["balalaika", 0.02, 1, 1], ["botella", 0.03, 1, 1], ["palanca", 0.05, 1, 1], ["senal", 0.02, 1, 1], ["hockey", 0.02, 1, 1], ["maza", 0.02, 1, 1], ["dinamita", 0.012, 1, 2]],
	# Patrulleros y puestos de la milicia
	"milicia": [["balas_pistola", 0.75, 6, 16], ["balas_pistola", 0.3, 4, 8], ["balas_pistola", 0.14, 4, 8], ["cartuchos", 0.3, 2, 6],
		["cerrojo", 0.07, 1, 1], ["balas_fusil", 0.04, 4, 10], ["balas_fusil", 0.18, 3, 8]],
	# Vehículos y sitios del ejército
	"militar": [["balas_fusil", 0.8, 8, 20], ["zapador", 0.4, 1, 1], ["cerrojo", 0.22, 1, 1], ["asalto", 0.12, 1, 1],
		["balas_pistola", 0.5, 8, 20], ["balas_fusil", 0.07, 4, 10], ["balas_pistola", 0.2, 4, 8], ["bayoneta", 0.25, 1, 1],
		["granada", 0.16, 1, 2], ["cohete", 0.12, 1, 2], ["lanzacohetes", 0.05, 1, 1], ["carga", 0.05, 1, 1]],
	# Lo que lleva encima la gente de otros grupos
	"rival": [["balas_pistola", 0.22, 2, 6], ["cartuchos", 0.1, 1, 3], ["balas_fusil", 0.08, 2, 5], ["balas_pistola", 0.05, 4, 8],
		["cano", 0.06, 1, 1], ["zapador", 0.04, 1, 1], ["balas_pistola", 0.02, 4, 8], ["cerrojo", 0.015, 1, 1], ["botella", 0.06, 1, 1], ["cuchillo", 0.08, 1, 1], ["tabla", 0.05, 1, 1], ["bayoneta", 0.03, 1, 1],
		["granada", 0.03, 1, 1], ["dinamita", 0.02, 1, 1]],
	# Para la tienda Abundancia (casi nada, como todo allí)
	"tienda": [["martillo", 0.08, 1, 1], ["hoz", 0.08, 1, 1], ["botella", 0.06, 1, 2], ["cartuchos", 0.04, 1, 2], ["hachuela", 0.05, 1, 1], ["cuchillo", 0.05, 1, 1], ["maza", 0.03, 1, 1]],
	# Para la planta: herramienta pesada y lo que dejaron los guardias
	"planta": [["llave", 0.25, 1, 1], ["cano", 0.25, 1, 1], ["hacha", 0.12, 1, 1], ["balas_pistola", 0.2, 3, 9],
		["balas_pistola", 0.06, 4, 8], ["asalto", 0.02, 1, 1], ["balas_fusil", 0.02, 4, 10], ["balas_fusil", 0.1, 3, 8], ["palanca", 0.12, 1, 1], ["cabilla", 0.1, 1, 1], ["hacha_bombero", 0.08, 1, 1],
		["maza", 0.1, 1, 1], ["dinamita", 0.1, 1, 2], ["carga", 0.03, 1, 1]],
}
const ARMAS_DE_MUEBLE := {"armero": "militar", "comercio": "tienda", "armario": "casa", "cajonera": "casa"}

# ---------------------------------------------------------------- vehículos

## Lo del baúl. "vehiculo": de datos/vehiculos.gd  ->  la clase está en CLASE_DE_VEHICULO (el que no esté: "auto").
const VEHICULOS := {
	"auto": [["o", 0.16, 1, 1], ["soga", 0.1, 1, 1], ["x", 0.12, 1, 1], ["w", 0.14, 1, 1], ["y", 0.08, 1, 1], ["d", 0.07, 1, 1], ["t", 0.4, 1, 2], ["a", 0.3, 1, 1], ["l", 0.25, 1, 2], ["h", 0.35, 1, 2], ["n", 0.07, 1, 1]],
	"chico": [["a", 0.4, 1, 1], ["l", 0.3, 1, 1], ["t", 0.3, 1, 1], ["v", 0.15, 1, 1]],
	"lata": [["h", 0.6, 1, 3], ["t", 0.5, 1, 2], ["l", 0.3, 1, 2], ["a", 0.25, 1, 1], ["x", 0.14, 1, 1], ["o", 0.16, 1, 1], ["y", 0.08, 1, 1], ["w", 0.16, 1, 1], ["m", 0.2, 1, 2], ["g", 0.15, 1, 3], ["papa", 0.2, 2, 5]],
	"medico": [["v", 0.95, 2, 4], ["k", 0.55, 1, 1], ["analgesico", 0.5, 1, 2], ["yodo", 0.5, 1, 1], ["jeringa", 0.4, 1, 2], ["ferula", 0.4, 1, 1], ["antibiotico", 0.18, 1, 1], ["r", 0.4, 1, 2], ["a", 0.4, 1, 2]],
	"carga": [["l", 0.5, 1, 3], ["a", 0.5, 1, 2], ["m", 0.4, 1, 3], ["c", 0.5, 2, 6], ["t", 0.4, 1, 3], ["h", 0.4, 1, 3], ["papa", 0.35, 3, 8], ["harina", 0.2, 1, 3], ["tela", 0.2, 1, 3], ["q", 0.05, 1, 1], ["z", 0.12, 1, 1], ["d", 0.1, 1, 1], ["y", 0.1, 1, 1], ["s", 0.3, 1, 3], ["palanca", 0.08, 1, 1]],
	"militar": [["k", 0.6, 1, 1], ["tushonka", 0.9, 2, 4], ["galletas", 0.8, 2, 4], ["a", 0.7, 1, 3], ["x", 0.5, 1, 1], ["r", 0.6, 1, 3], ["n", 0.6, 1, 1], ["bayoneta", 0.12, 1, 1]],
	"milicia": [["formulario", 0.6, 1, 4], ["v", 0.4, 1, 1], ["cigarrillos", 0.5, 2, 6], ["vodka", 0.35, 1, 2], ["w", 0.25, 1, 1], ["a", 0.3, 1, 1], ["senal", 0.08, 1, 1]],
	"bus": [["t", 0.6, 1, 3], ["l", 0.5, 1, 3], ["a", 0.5, 1, 2], ["papa", 0.35, 2, 5], ["pan_negro", 0.4, 1, 2], ["telogreika", 0.15, 1, 1], ["bufanda", 0.25, 1, 1], ["acolchado", 0.15, 1, 1], ["insignia", 0.3, 1, 2], ["w", 0.2, 1, 1], ["x", 0.15, 1, 1]],
	"golosinas": [["salchicha", 0.8, 2, 4], ["pan_negro", 0.6, 1, 2], ["kvas", 0.5, 1, 3], ["l", 0.5, 1, 2], ["a", 0.4, 1, 2], ["fosforos", 0.4, 1, 2]],
	"funebre": [["p", 0.3, 1, 1], ["m", 0.5, 1, 3], ["c", 0.5, 3, 8], ["tela", 0.5, 1, 2], ["medalla", 0.3, 1, 2], ["vodka", 0.35, 1, 1], ["t", 0.4, 1, 1]],
	"agua": [["t", 0.4, 1, 1], ["pescado", 0.35, 1, 2], ["cana", 0.18, 1, 1], ["a", 0.3, 1, 1], ["kilka", 0.2, 1, 1], ["vodka", 0.12, 1, 1]],
	"super": [["l", 0.8, 1, 3], ["guisantes", 0.5, 1, 2], ["a", 0.4, 1, 2], ["alga", 0.4, 1, 1]],
	# Quemado: casi nada, chatarra
	"quemado": [["h", 0.85, 1, 3], ["cobre", 0.25, 1, 1], ["alambre", 0.3, 1, 2], ["resorte", 0.2, 1, 1], ["o", 0.1, 1, 1], ["d", 0.03, 1, 1]],
}
const CLASE_DE_VEHICULO := {"lata": "lata", "lata_familiar": "lata", "lata_cargada": "lata", "ambulancia": "medico", "patrullero": "milicia", "blindado": "militar", "bus": "bus", "reparto": "carga",
	"camioneta": "carga", "acoplado": "carga", "trailer": "agua", "funebre": "funebre", "salchicha": "golosinas", "tractor": "carga", "bote": "agua", "lancha": "agua", "cisne": "agua", "supermercado": "super",
	"monopatin": "chico", "segway": "chico", "bici_carga": "chico", "silla": "chico", "golf": "chico", "cross": "chico", "sidecar": "chico", "cortadora": "chico", "chocador": "chico", "inodoro": "chico",
	"cama": "chico", "zapatilla": "chico", "buggy": "chico",
	"fm_bertha": "carga", "fm_ahumadora": "carga", "fm_micro": "carga", "fm_golf": "chico", "fm_buggy": "chico", "fm_cross": "chico"}
const ARMAS_DE_VEHICULO := {"patrullero": "milicia", "blindado": "militar"}  # los demás, "baul"
const BULTOS_MAS := 1  # tiradas que se suman a las de cada modelo ("bultos" en datos/vehiculos.gd)

## Guantera y asientos.
const CABINA := {
	"auto": [["papel", 0.35, 1, 2], ["moneda", 0.35, 1, 3], ["cigarrillos", 0.3, 1, 4], ["fosforos", 0.25, 1, 1], ["caramelos", 0.2, 1, 3], ["carnet", 0.2, 1, 1], ["t", 0.2, 1, 1], ["periodico", 0.2, 1, 1], ["guantes", 0.08, 1, 1], ["analgesico", 0.06, 1, 1], ["balas_pistola", 0.02, 1, 4]],
	"medico": [["v", 0.5, 1, 1], ["guantes", 0.3, 1, 1], ["cigarrillos", 0.5, 1, 4], ["formulario", 0.5, 1, 2], ["yodo", 0.25, 1, 1], ["jeringa", 0.25, 1, 1]],
	"milicia": [["balas_pistola", 0.45, 2, 6], ["formulario", 0.6, 1, 3], ["cigarrillos", 0.5, 1, 4], ["ushanka", 0.15, 1, 1], ["moneda", 0.6, 2, 7], ["balas_pistola", 0.02, 4, 8]],
	"militar": [["balas_fusil", 0.4, 2, 6], ["galletas", 0.5, 1, 2], ["cigarrillos", 0.5, 1, 4], ["contador", 0.05, 1, 1]],
	"carga": [["formulario", 0.6, 1, 3], ["cigarrillos", 0.5, 1, 5], ["pan_negro", 0.3, 1, 1], ["tocino", 0.2, 1, 1], ["te", 0.2, 1, 1], ["telogreika", 0.08, 1, 1], ["llave", 0.08, 1, 1], ["moneda", 0.3, 1, 4]],
	"bus": [["moneda", 0.8, 3, 9], ["periodico", 0.5, 1, 2], ["gorro_lana", 0.2, 1, 1], ["mitones", 0.2, 1, 1], ["carnet", 0.4, 1, 2], ["caramelos", 0.3, 1, 4], ["botella_vacia", 0.4, 1, 2]],
}

## De quién era el auto (familiares y comunes): [peso, lo que se lee al abrirlo, filas del baúl que se suman, filas de la cabina]
const HISTORIAS := {
	"nadie": [5, "", [], []],
	"exodo": [3, "Packed in four minutes. Mostly hats.", [["telogreika", 0.25, 1, 1], ["tapado", 0.2, 1, 1], ["acolchado", 0.3, 1, 1], ["bufanda", 0.35, 1, 1], ["tushonka", 0.4, 1, 2], ["a", 0.5, 1, 2], ["papa", 0.4, 2, 5], ["despertador", 0.2, 1, 1]], [["caramelos", 0.4, 1, 4], ["carnet", 0.5, 1, 3], ["galletas", 0.3, 1, 1]]],
	"dacha": [2, "Somebody was going to the dacha. The potatoes are still waiting.", [["papa", 0.8, 3, 7], ["s", 0.6, 1, 4], ["pepinillos", 0.5, 1, 2], ["p", 0.12, 1, 1], ["remolacha", 0.4, 1, 3]], [["s", 0.4, 1, 2]]],
	"pescador": [1, "It smells of a very old fish and a very new excuse.", [["cana", 0.5, 1, 1], ["pescado", 0.4, 1, 2], ["vodka", 0.6, 1, 2], ["alambre", 0.4, 1, 1], ["kilka", 0.4, 1, 2]], [["vodka", 0.3, 1, 1], ["mitones", 0.3, 1, 1]]],
	"mecanico": [1, "The owner carried a spare of everything except the car.", [["soga", 0.6, 1, 1], ["x", 0.35, 1, 1], ["tornillos", 0.7, 1, 3], ["llave", 0.25, 1, 1], ["w", 0.3, 1, 1], ["cinta", 0.5, 1, 1], ["n", 0.2, 1, 1]], [["llave", 0.1, 1, 1], ["t", 0.5, 1, 2]]],
	"contrabando": [1, "Forty pairs of nothing. The goods are under the blanket.", [["cigarrillos", 0.9, 6, 14], ["cafe", 0.5, 1, 1], ["radio_portatil", 0.35, 1, 1], ["vodka", 0.5, 1, 3], ["medias_ojotas", 0.5, 1, 2], ["leche_condensada", 0.4, 1, 2]], [["moneda", 0.8, 3, 8], ["balas_pistola", 0.15, 2, 6]]],
	"boda": [1, "JUST MARRIED, says the back window. The cake did not make it.", [["vodka", 0.8, 1, 2], ["tela", 0.7, 1, 1], ["tocino", 0.4, 1, 1], ["pan_negro", 0.5, 1, 1], ["medalla", 0.2, 1, 1]], [["caramelos", 0.8, 2, 5]]],
}

# ---------------------------------------------------------------- personas

## Quién era: se deduce de su ropa (persona_de). "titulo" es lo que se lee al revisarlo.
const PERSONAS := {
	"nadie": {"titulo": "Citizen", "filas": [["moneda", 0.35, 1, 2], ["papel", 0.35, 1, 1], ["pan_negro", 0.14, 1, 1], ["fosforos", 0.15, 1, 1], ["cigarrillos", 0.18, 1, 2], ["t", 0.2, 1, 1], ["carnet", 0.12, 1, 1], ["l", 0.04, 1, 1]]},
	"obrero": {"titulo": "Worker of the month", "filas": [["tornillos", 0.35, 1, 1], ["c", 0.3, 1, 4], ["cigarrillos", 0.35, 1, 3], ["fosforos", 0.25, 1, 1], ["pan_negro", 0.18, 1, 1], ["engranaje", 0.15, 1, 1], ["cinta", 0.1, 1, 1], ["moneda", 0.25, 1, 2], ["llave", 0.02, 1, 1], ["vodka", 0.05, 1, 1]]},
	"abuela": {"titulo": "Grandmother", "filas": [["caramelos", 0.45, 1, 3], ["hilo", 0.35, 1, 1], ["moneda", 0.4, 1, 4], ["s", 0.35, 1, 3], ["analgesico", 0.1, 1, 1], ["te", 0.1, 1, 1], ["jabon", 0.12, 1, 1], ["mitones", 0.06, 1, 1], ["racion", 0.15, 1, 1]]},
	"medico": {"titulo": "Doctor, off duty", "filas": [["v", 0.4, 1, 1], ["analgesico", 0.2, 1, 1], ["yodo", 0.15, 1, 1], ["jeringa", 0.12, 1, 1], ["formulario", 0.35, 1, 2], ["moneda", 0.3, 1, 3], ["antibiotico", 0.025, 1, 1]]},
	"oficinista": {"titulo": "Deputy of something", "filas": [["formulario", 0.5, 1, 3], ["papel", 0.4, 1, 3], ["sello", 0.07, 1, 1], ["moneda", 0.45, 1, 4], ["carnet", 0.3, 1, 1], ["cigarrillos", 0.25, 1, 3], ["racion", 0.15, 1, 1], ["pegamento", 0.08, 1, 1]]},
	"miliciano": {"titulo": "Militiaman", "filas": [["balas_pistola", 0.16, 1, 4], ["cigarrillos", 0.4, 1, 4], ["moneda", 0.5, 1, 4], ["formulario", 0.3, 1, 2], ["insignia", 0.3, 1, 1], ["balas_pistola", 0.012, 4, 8]]},
	"soldado": {"titulo": "Conscript", "filas": [["galletas", 0.3, 1, 1], ["balas_fusil", 0.12, 1, 3], ["balas_pistola", 0.08, 1, 3], ["cigarrillos", 0.35, 1, 3], ["tushonka", 0.07, 1, 1], ["v", 0.12, 1, 1], ["insignia", 0.25, 1, 1], ["papel", 0.25, 1, 1]]},
	"deportista": {"titulo": "Bronze medallist", "filas": [["medalla", 0.12, 1, 1], ["a", 0.18, 1, 1], ["caramelos", 0.2, 1, 2], ["v", 0.12, 1, 1], ["moneda", 0.25, 1, 2], ["leche_condensada", 0.05, 1, 1], ["medias_ojotas", 0.06, 1, 1]]},
	"pescador": {"titulo": "Ice fisherman", "filas": [["pescado", 0.15, 1, 1], ["alambre", 0.25, 1, 1], ["vodka", 0.12, 1, 1], ["fosforos", 0.3, 1, 1], ["kilka", 0.12, 1, 1], ["mitones", 0.06, 1, 1], ["moneda", 0.2, 1, 2]]},
	"recaudador": {"titulo": "Tax collector", "filas": [["formulario", 0.9, 2, 5], ["sello", 0.4, 1, 1], ["cigarrillos", 0.5, 2, 5]]},
	"rival": {"titulo": "Raider", "filas": [["t", 0.4, 1, 1], ["l", 0.2, 1, 1], ["cigarrillos", 0.4, 1, 4], ["vodka", 0.12, 1, 1], ["v", 0.15, 1, 1], ["moneda", 0.4, 1, 5], ["fosforos", 0.25, 1, 1]]},
}
const NADA_ENCIMA := 0.16  # de los infectados, cuántos no llevan absolutamente nada
## Los verdes estuvieron cerca de la planta: algo mejor, y siempre lo bueno está contaminado (scripts/modulos/botin.gd)
const RADIACTIVO := [["pastillas_yodo", 0.16, 1, 1], ["r", 0.18, 1, 1], ["l", 0.15, 1, 1], ["cobre", 0.25, 1, 1], ["balas_pistola", 0.08, 1, 4], ["contador", 0.012, 1, 1], ["suero", 0.012, 1, 1], ["mascara_gas", 0.01, 1, 1]]
const CON_MOCHILA := [["l", 0.35, 1, 1], ["a", 0.35, 1, 1], ["pan_negro", 0.25, 1, 1], ["bufanda", 0.12, 1, 1], ["v", 0.15, 1, 1], ["tushonka", 0.1, 1, 1]]

# ---------------------------------------------------------------- lo suelto por el mundo

const ESCENAS := {
	"mochila": [["l", 0.45, 1, 2], ["a", 0.5, 1, 1], ["v", 0.3, 1, 1], ["fosforos", 0.4, 1, 1], ["galletas", 0.3, 1, 2], ["bufanda", 0.15, 1, 1], ["cigarrillos", 0.25, 1, 4], ["balas_pistola", 0.07, 1, 4], ["abrelatas", 0.2, 1, 1], ["papel", 0.3, 1, 1]],
	"valija": [["tela", 0.4, 1, 1], ["t", 0.4, 1, 2], ["tapado", 0.1, 1, 1], ["campera", 0.08, 1, 1], ["gorro_lana", 0.18, 1, 1], ["medias_ojotas", 0.18, 1, 1], ["jabon", 0.3, 1, 1], ["moneda", 0.35, 1, 5], ["carnet", 0.3, 1, 2], ["despertador", 0.12, 1, 1], ["caramelos", 0.25, 1, 4], ["medalla", 0.08, 1, 1]],
	"militar": [["tushonka", 0.6, 1, 2], ["galletas", 0.6, 1, 3], ["balas_fusil", 0.35, 3, 8], ["balas_pistola", 0.3, 4, 10], ["v", 0.4, 1, 2], ["r", 0.25, 1, 1], ["zapador", 0.08, 1, 1], ["cerrojo", 0.02, 1, 1], ["telogreika", 0.12, 1, 1]],
	"ayuda": [["l", 0.6, 1, 2], ["leche_condensada", 0.35, 1, 1], ["harina", 0.35, 1, 1], ["kasha", 0.4, 1, 2], ["yodo", 0.2, 1, 1], ["v", 0.3, 1, 2], ["periodico", 0.6, 1, 2], ["antibiotico", 0.03, 1, 1]],
	"medica": [["v", 0.7, 1, 2], ["yodo", 0.35, 1, 1], ["analgesico", 0.35, 1, 1], ["jeringa", 0.25, 1, 1], ["ferula", 0.25, 1, 1], ["antibiotico", 0.06, 1, 1], ["k", 0.07, 1, 1]],
	"carga": [["m", 0.45, 1, 3], ["c", 0.45, 2, 6], ["papa", 0.35, 2, 5], ["l", 0.25, 1, 2], ["h", 0.35, 1, 2], ["harina", 0.2, 1, 1], ["tela", 0.2, 1, 1]],
	"paquete": [["periodico", 0.4, 1, 1], ["te", 0.25, 1, 1], ["caramelos", 0.4, 1, 4], ["mitones", 0.15, 1, 1], ["jabon", 0.3, 1, 1], ["tocino", 0.18, 1, 1], ["cigarrillos", 0.3, 2, 6], ["bombilla", 0.2, 1, 2], ["resorte", 0.15, 1, 1]],
	"esqueleto": [["moneda", 0.5, 1, 4], ["carnet", 0.4, 1, 1], ["papel", 0.4, 1, 1], ["hueso", 0.5, 1, 1], ["medalla", 0.12, 1, 1], ["vodka", 0.15, 1, 1], ["balas_pistola", 0.08, 1, 3], ["cartuchos", 0.06, 1, 2]],
}


static func _objetos() -> Dictionary:
	return load("res://datos/objetos.gd").OBJETOS


static func rareza(tipo: String) -> String:
	for r in RAREZA:
		if tipo in RAREZA[r]:
			return r
	if Equipo.LISTA.has(tipo):
		return Equipo.LISTA[tipo]["rareza"]
	return "comun"


## Junta listas sin repetir objeto: si está en varias, vale la probabilidad mayor. Y aplica la abundancia.
static func juntar(listas: Array, abundancia := true) -> Array:
	var vistos := {}
	var sale := []
	var objetos := _objetos()
	for l in listas:
		for f in l:
			if not objetos.has(f[0]) or float(f[1]) <= 0.0:
				continue
			var p := float(f[1])
			if abundancia:
				p = minf(p * ABUNDANCIA[rareza(f[0])], maxf(TOPE, p))
			if vistos.has(f[0]):
				var v: Array = sale[vistos[f[0]]]
				if p > v[1]:
					sale[vistos[f[0]]] = [f[0], p, f[2], f[3]]
			else:
				vistos[f[0]] = sale.size()
				sale.append([f[0], p, f[2], f[3]])
	return sale


static var _tablas := {}

## Todo lo que puede salir de una clase de mueble en un lugar (con las armas y lo que pidan los objetos en "en_muebles").
static func filas(clase: String, lugar := "") -> Array:
	var clave := clase + "|" + lugar
	if _tablas.has(clave):
		return _tablas[clave]
	var listas := []
	if ARMAS_DE_MUEBLE.has(clase):
		listas.append(ARMAS[ARMAS_DE_MUEBLE[clase]])
	listas.append(SITIOS.get(clase, SITIOS["nada_claro"]))
	var objetos := _objetos()
	var pedidas := []
	for k in objetos:
		var otros: Dictionary = objetos[k].get("en_muebles", {})
		if otros.has(clase):
			pedidas.append([k] + otros[clase])
	listas.append(pedidas)
	var como: String = LUGAR_COMO.get(lugar, lugar)
	var suma: Dictionary = LUGARES.get(como, {})
	listas.append(suma.get(clase, []))
	listas.append(suma.get("*", []))
	listas.append(Equipo.filas("SITIOS/" + clase))
	listas.append(Equipo.filas("LUGARES/%s/%s" % [como, clase]))
	_tablas[clave] = juntar(listas)
	return _tablas[clave]


## De qué clase es lo que guarda un mueble. Sirve también para muebles nuevos que nadie anotó en GUARDA.
static func clase_de(id: String, cuarto := "") -> String:
	var c := String(MueblesNuevos.GUARDA.get(id, ""))
	if SITIOS.has(c):
		return c
	for n in POR_NOMBRE:
		if id.begins_with(n):
			return POR_NOMBRE[n]
	return POR_CUARTO.get(cuarto, "nada_claro")


## El lugar (clave de LUGARES) de un cuarto de scripts/modulos/muebles.gd.
static func lugar_de(hab: Dictionary) -> String:
	var e = hab.get("edificio")
	return String(e.nombre) if is_instance_valid(e) and "nombre" in e else ""


## Tira los dados: [[tipo, cantidad], ...]. Gasta siempre los mismos números, así un cambio de decreto no mueve lo demás.
static func sortear(l: Array, azar: RandomNumberGenerator, consuelo := CONSUELO) -> Array:
	var sale := []
	for f in l:
		var dado := azar.randf()
		var n := azar.randi_range(int(f[2]), int(f[3]))
		if dado < Decreto.suerte(f[0], float(f[1])) and not f[0] in ESCONDIDAS:
			sale.append([f[0], n])
	var salva := azar.randf()
	var cual := azar.randf()
	if sale.is_empty() and salva < consuelo:
		var comunes := l.filter(func(f): return rareza(f[0]) == "comun")
		var total := 0.0
		for f in comunes:
			total += f[1]
		cual *= total
		for f in comunes:
			cual -= f[1]
			if cual <= 0.0:
				sale.append([f[0], int(f[2])])
				break
	return sale


## Se lo da al jugador (lo que no cabe queda en el suelo) y lo cuenta.
static func dar(mundo: Node, lista: Array, nada := "Nothing useful") -> void:
	var encontrado := []
	var sobra := false
	for e in lista:
		var metidos: int = mundo.recoger(e[0], e[1])
		if metidos < e[1]:
			mundo.soltar_en_suelo(e[0], e[1] - metidos)
			sobra = true
		encontrado.append("%s x%d" % [mundo.OBJETOS[e[0]]["nombre"], e[1]])
	if encontrado.is_empty():
		mundo.mostrar_mensaje(nada, 2.0)
	elif sobra:
		mundo.mostrar_mensaje("You found: %s (not everything fits: you leave it on the ground)" % ", ".join(encontrado), 3.0)
	else:
		mundo.mostrar_mensaje("You found: " + ", ".join(encontrado), 2.5)


static func _azar(semilla: int, sal: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d_%s" % [semilla, sal])
	return r


## Lo que hay en un mueble concreto (clave = su posición): el mismo mapa da siempre lo mismo.
static func de_mueble(clase: String, lugar: String, semilla_mapa: int, clave: String) -> Array:
	return sortear(filas(clase, lugar), _azar(semilla_mapa, "botin_" + clave))


# ---------------------------------------------------------------- vehículos

static func clase_de_vehiculo(modelo: String) -> String:
	if CLASE_DE_VEHICULO.has(modelo):
		return CLASE_DE_VEHICULO[modelo]
	var c = load("res://datos/vehiculos.gd").LISTA.get(modelo, {}).get("botin", "auto")
	return c if c is String and VEHICULOS.has(c) else "auto"


## De quién era: solo los autos y las latas tienen dueño con historia.
static func historia(modelo: String, semilla: int) -> String:
	if not clase_de_vehiculo(modelo) in ["auto", "lata"]:
		return "nadie"
	var total := 0
	for h in HISTORIAS:
		total += HISTORIAS[h][0]
	var q := _azar(semilla, "historia").randi_range(1, total)
	for h in HISTORIAS:
		q -= HISTORIAS[h][0]
		if q <= 0:
			return h
	return "nadie"


static func baul(modelo: String, semilla: int, bultos: int, quemado: bool) -> Array:
	var azar := _azar(semilla, "baul")
	if quemado:
		return sortear(juntar([VEHICULOS["quemado"], Equipo.filas("VEHICULOS/quemado")], false), azar, 0.0).slice(0, 2)
	var l := juntar([HISTORIAS[historia(modelo, semilla)][2], VEHICULOS[clase_de_vehiculo(modelo)], Equipo.filas("VEHICULOS/" + clase_de_vehiculo(modelo)), ARMAS[ARMAS_DE_VEHICULO.get(modelo, "baul")]])
	var sale := sortear(l, azar)
	# Lo que sobra de la capacidad se queda fuera, al azar y no siempre lo último de la lista
	while sale.size() > bultos + BULTOS_MAS:
		sale.remove_at(azar.randi_range(0, sale.size() - 1))
	return sale


static func cabina(modelo: String, semilla: int) -> Array:
	var clase := clase_de_vehiculo(modelo)
	return sortear(juntar([HISTORIAS[historia(modelo, semilla)][3], CABINA.get(clase, CABINA["auto"])]), _azar(semilla, "cabina"), 0.35)


# ---------------------------------------------------------------- personas

## Quién era, por lo que lleva puesto (receta de scripts/3d/personajes/personajes.gd).
static func persona_de(r: Dictionary, semilla: int) -> String:
	var n := absi(hash("quien_%d" % semilla)) % 100
	var gorro := String(r.get("sombrero", ""))
	match String(r.get("torso", "")):
		"telogreika":
			if gorro == "pasamontanas":
				return "soldado"
			if gorro.begins_with("ushanka"):
				return "soldado" if n < 40 else ("miliciano" if n < 65 else "obrero")
			return "obrero" if n < 75 else "pescador"
		"tapado":
			if gorro.begins_with("ushanka"):
				return "miliciano" if n < 45 else "oficinista"
			return "abuela" if String(r.get("barba", "")) == "" and n < 70 else ("medico" if n < 45 else "oficinista")
		"piel":
			return "abuela" if String(r.get("barba", "")) == "" else "pescador"
		"deportiva", "musculosa":
			return "deportista" if n < 80 else "obrero"
		"camisa":
			return "medico" if n < 25 else "oficinista"
	if r.get("piernas", "") in ["short", "jogging"] and r.get("pies", "") == "zapatillas":
		return "deportista"
	if r.get("piernas", "") == "acolchado" or r.get("pies", "") in ["valenki", "botas"]:
		return "obrero" if n < 60 else "pescador"
	return "nadie"


## Lo que llevaba encima. extra = filas propias (las del grupo rival). azar = el de quien decide (el anfitrión).
static func encima(quien: String, azar: RandomNumberGenerator, verde := false, mochila := false, extra := []) -> Array:
	var rival := quien == "rival"
	if azar.randf() < NADA_ENCIMA and not verde and not rival and quien != "recaudador":
		return []
	var l := [PERSONAS[quien]["filas"], extra, Equipo.filas("PERSONAS/" + quien)]
	if rival:
		l.append(ARMAS["rival"])
	if verde:
		l.append(RADIACTIVO)
	if mochila:
		l.append(CON_MOCHILA)
	var sale := sortear(juntar(l, false), azar, 1.0 if rival else 0.6)
	while sale.size() > (5 if rival or mochila else 3):  # los bolsillos son los que son
		sale.remove_at(azar.randi_range(0, sale.size() - 1))
	return sale

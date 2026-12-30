extends Node
## La mochila del superviviente: qué lleva, cuánto pesa y cuántos huecos ocupa.
## Cada objeto tiene un peso (en kg) y una "pila": cuántos caben en un hueco.
## Por ejemplo, 23 clavos con pila 50 ocupan 1 hueco; 12 maderas con pila 10 ocupan 2.

signal cambiada  # se ha metido o sacado algo

## Los kilos y los huecos los da la mochila que lleves puesta y el cinturón (scripts/modulos/equipo.gd).
var kilos := 25.0
var huecos_equipo := 12
var agua := 0.0  # kilos de agua en la ropa y la mochila mojadas (scripts/modulos/empapado.gd)
var peso_municion := 1.0  # parte del peso de las balas que cuenta (con canana, la mitad)
var puestos := {}  # nombre -> parte de su peso que cuenta: lo que llevas puesto no ocupa hueco (lo pone ropero.gd)
const MUNICION := ["balas_pistola", "cartuchos", "balas_fusil"]
var HUECOS: int:  # huecos de la mochila (un decreto de la campaña puede dejar menos)
	get:
		return mini(huecos_equipo, int(Decreto.numero("huecos", huecos_equipo)))

const DatosObjetos = preload("res://datos/objetos.gd")

var contenido := {}  # nombre del objeto -> cantidad
var _tipo_por_nombre := {}  # "Woodski" -> "m"
## Modo depuración (F2): hay de todo y nada se gasta. La mochila no tiene límite.
var infinito := false:
	set(v):
		infinito = v
		if v:
			for tipo in DatosObjetos.OBJETOS:
				var nombre: String = DatosObjetos.OBJETOS[tipo]["nombre"]
				contenido[nombre] = maxi(cantidad(nombre), CANTIDAD_INFINITA)
		cambiada.emit()
const CANTIDAD_INFINITA := 99


## Los kilos que aguanta quien juega (cambia con su cuerpo y su ropa: datos/personajes/rasgos.gd).
func peso_maximo() -> float:
	return kilos * Personajes.rasgo("carga")


## Los nombres de antes (en castellano), para las partidas guardadas antes de pasar el juego a inglés.
const NOMBRES_VIEJOS := {
	"Madera": "Woodski",
	"Clavos": "Nailski",
	"Lata de comida": "Canned Foodski",
	"Agua": "Waterski",
	"Trapo": "Ragski",
	"Chatarra": "Scrapski",
	"Venda": "Stickov Bandage",
	"Botiquín": "First Aidn't Kit",
	"Pala": "Diglater Shovel",
	"Cemento": "Cementski",
	"Bloque de hormigón": "Concrete Blockski",
	"Pastillas antirradiación": "Glownyet Anti-Rad Pills",
	"Wood": "Woodski",
	"Nails": "Nailski",
	"Can of food": "Canned Foodski",
	"Water": "Waterski",
	"Rag": "Ragski",
	"Pistol magazine": "Dayoff Spare Mag",
	"Scrap": "Scrapski",
	"Bandage": "Stickov Bandage",
	"First aid kit": "First Aidn't Kit",
	"Shovel": "Diglater Shovel",
	"Cement": "Cementski",
	"Concrete block": "Concrete Blockski",
	"Anti-radiation pills": "Glownyet Anti-Rad Pills",
	"Seeds": "Seedski",
	"Vegetables": "Veggieski",
	"Fuel can": "Fuel Canski",
	"Empty can": "Empty Canski",
	"Mechanic kit": "Fixlater Mechanic Kit",
	"Spare wheel": "Flatski Spare Wheel",
	"Car battery": "Deadski Car Battery",
	"Engine part": "Fixlater Engine Part",
	"Radiator": "Radiatorski",
	"Solar panel": "Solar Panelski",
	"Stewed meat": "Stewed Meatski",
	"Sprats in tomato": "Fish in Tomatoski",
	"Seaweed salad": "Seaweed Saladski",
	"Green peas, holiday reserve": "Green Peaski",
	"Condensed milk": "Condensed Milkov",
	"Jar of pickles": "Pickle Jarski",
	"Black bread": "Black Breadski",
	"Cosmonaut hardtack": "Space Crackerski",
	"Dry buckwheat": "Dry Buckwheatski",
	"Hot buckwheat": "Hot Buckwheatski",
	"Flour, some weevils": "Flourski, Some Weevils",
	"Blini": "Pancakeski",
	"Beetroot": "Beetrootski",
	"Borscht": "Beet Soupski",
	"Potato": "Potatoski",
	"Baked potato": "Baked Potatoski",
	"Doubtful sausage": "Doubtful Sausageski",
	"Grilled sausage, still doubtful": "Grilled Sausageski",
	"Salted lard": "Salted Lardski",
	"Cabbage soup": "Cabbage Soupski",
	"Glass of tea": "Teaski",
	"Coffee drink, no coffee": "Coffee Nyet",
	"Kvas": "Bread Beerski",
	"Clumsy Bear candy": "Bear Candyski",
	"Space borscht, in a tube": "Space Soupski",
	"Rotten food": "Rotten Foodski",
	"Can opener": "Can Openerski",
	"Trud cigarettes": "Smokebreak Cigarettes",
	"Vodka Pueblo": "Blackoutski Vodka",
	"Empty bottle": "Empty Bottleski",
	"Kommissarka pistol": "Donutov Police Pistol",
	"Nadezhda revolver": "Spinski Revolver",
	"Babushka double-barrel": "Babushka Double Shotgun",
	"Terpenie bolt rifle": "Slowshot Bolt Rifle",
	"Edinstvo assault rifle": "Naptimov N-30 Rifle",
	"Pyatiletka drum gun": "Tomorrow Drum Gun",
	"Pistol rounds": "Restin' Pistol Rounds",
	"Shotgun shells": "Reloadlater Shotgun Shells",
	"Rifle rounds": "Complainov Rifle Rounds",
	"Sickle": "Sick Leave Sickle",
	"Hammer": "Standby Hammer",
	"Pipe wrench": "Unionbreak Wrench",
	"Sapper spade": "Diglater Sapper Spade",
	"Axe": "Choplater Axe",
	"Heating pipe": "Heatingoff Pipe",
	"Balalaika": "Offkeyski Balalaika",
	"Fire bottle": "Molotoff Fire Bottle",
	"Kopeck": "Spare Changeski",
	"Light bulb": "Dimski Light Bulb",
	"Household soap 72%": "Soapski 72%",
	"Matches": "Sparkski Matches",
	"Thread and needle": "Thread & Needleski",
	"Blue electrical tape": "Fix-All Blue Tapeski",
	"Wire": "Wireski",
	"Jar of assorted screws": "Screw Jarski",
	"Spring": "Springski",
	"Gear (surplus to quota)": "Gearski",
	"Bolt of cloth": "Clothski",
	"Copper coil": "Copper Coilski",
	"Vacuum tube": "Vacuum Tubeski",
	"Glue 'Moment of Unity'": "Stucklater Glue",
	"Chalk": "Chalkski",
	"Paper": "Paperski",
	"Form 27-B": "Form 27-Bureaucratski",
	"Newspaper 'The Only Truth'": "Newspaper 'The Only Truthski'",
	"Manual of the Good Citizen": "Good Citizen Manualski",
	"Ration card": "Ration Cardski",
	"Someone's party card": "Party Cardski",
	"Official stamp": "Official Stampski",
	"Medal for Patience, 3rd class": "Medal for Doing Nothing, 3rd Class",
	"Enamel star pin": "Star Pinski",
	"Alarm clock": "Snoozov Alarm Clock",
	"T-shirt": "Unwashed T-Shirtski",
	"Tank top": "Sweaty Tank Topski",
	"Shirt": "Casual Friday Shirtski",
	"Shorts": "Off-Work Shorts",
	"Jeans": "Leaveearly Jeans",
	"Sweatpants": "Underachiever Sweatpants",
	"Sneakers": "Runlater Sneakers",
	"Work boots": "Workless Boots",
	"Cap": "Backwards Capski",
	"Round glasses": "Round Glasski",
	"Square glasses": "Square Glasski",
	"Ushanka": "Earflapski Ushanka",
	"Wool beanie": "Warmish Beanie",
	"Balaclava": "Nofaceski Balaclava",
	"Telogreika": "Napski Padded Jacket",
	"Long coat": "Loiterov Long Coat",
	"Moth-eaten fur": "Mothski Old Fur Coat",
	"Two-stripe jacket": "Squatski Track Jacket",
	"Scarf": "Itchy Scarfski",
	"Wool gloves": "Itchy Wool Glovski",
	"Fingerless gloves": "Half-Finished Glovski",
	"Felt boots": "Stompski Felt Boots",
	"Quilted pants": "Quilted Pantski",
	"Socks and slides": "Dontcare Socks & Sandals",
	"Lead suit": "Heavyweightski Lead Suit",
	"Gas mask": "Gas Maskov",
	"Dosimeter": "Tick-Tickov Dosimeter",
	"Iodine tablets": "Glownyet Iodine Tablets",
	"Serum No. 5": "Lastchanceski Serum",
	"Industrial fuse": "Industrial Fuseski",
	"Iodine": "Iodineski",
	"Painkillers": "Noworries Painkillers",
	"Antibiotics": "Maybecure Antibiotics",
	"Potassium iodide": "Glownyet Potassium Iodide",
	"Activated charcoal": "Charcoalski",
	"Adrenaline syringe": "Wakeupski Adrenaline",
	"Splint": "Splintski",
	"Raw meat": "Raw Meatski",
	"Roast meat": "Roast Meatski",
	"Hide": "Animal Hideski",
	"Bone": "Boneski",
	"Dog food": "Dog Foodski",
	"Collar with a star": "Dog Collarski",
	"Fresh milk": "Milkov",
	"Egg": "Eggski",
	"Campfire kit": "Sparkski Campfire Kit",
	"Just-in-Case String Bag": "Carryless String Bag",
	"Old Standard-Issue Rucksack": "Saggy Old Rucksack",
	"Young Pioneer Satchel": "Skipschool Satchel",
	"Postman's Bag": "Neverdeliver Postman's Bag",
	"Veshmeshok Sack": "Potato Sackski",
	"Reservist's Mountain Pack": "Marchnyet Mountain Pack",
	"Liquidator's Pack": "Hazmattress Pack",
	"Conscript's Belt": "Giveupski Belt",
	"Toolbelt of the Five-Year Plan": "Toolater Toolbelt",
	"Cartridge Belt": "Bullet Beltski",
	"Newsprint Vest": "Newspaper Vestski",
	"Wall Carpet Armour": "Babushka Wall Carpet Armour",
	"Road Sign Vest": "Road Sign Vestski",
	"Militia Vest": "Stopsmost Vest",
	"Hard Hat": "Hardlyworkin Hard Hat",
	"Steel Helmet": "Steel Helmetski",
	"Motorcycle Helmet": "Barely Workinov Helmet",
	"Soup Pot": "Soup Potski Helmet",
	"Colander": "Colanderski",
	"Fishing rod": "Fishing Rodski",
	"State fish": "State Fishski",
	"Roast fish": "Roast Fishski",
}


## Pasa una mochila guardada con los nombres viejos a los nuevos.
static func nombres_nuevos(guardada: Dictionary) -> Dictionary:
	var nueva := {}
	for nombre in guardada:
		var n: String = NOMBRES_VIEJOS.get(nombre, nombre)
		nueva[n] = nueva.get(n, 0) + guardada[nombre]
	return nueva


func _init() -> void:
	for tipo in DatosObjetos.OBJETOS:
		_tipo_por_nombre[DatosObjetos.OBJETOS[tipo]["nombre"]] = tipo


## Datos de un objeto (peso, pila, icono...) a partir de su nombre.
func datos_de(nombre: String) -> Dictionary:
	return DatosObjetos.OBJETOS.get(_tipo_por_nombre.get(nombre, ""), {})


## Datos de un objeto a partir de su letra ("m", "v"...).
func datos_de_tipo(tipo: String) -> Dictionary:
	return DatosObjetos.OBJETOS.get(tipo, {})


func tipo_de(nombre: String) -> String:
	return _tipo_por_nombre.get(nombre, "")


func cantidad(nombre: String) -> int:
	return contenido.get(nombre, 0)


## Kilos que pesa todo lo que llevas.
func peso_total() -> float:
	var total := agua
	for nombre in contenido:
		total += (contenido[nombre] - (1.0 - puestos[nombre] if puestos.has(nombre) else 0.0)) * peso_de(nombre)
	return total


func peso_de(nombre: String) -> float:
	return float(datos_de(nombre).get("peso", 0.0)) * (peso_municion if tipo_de(nombre) in MUNICION else 1.0)


## Cuántas unidades van dentro de la mochila (sin contar la que llevas puesta).
func sueltos(nombre: String) -> int:
	return maxi(0, cantidad(nombre) - (1 if puestos.has(nombre) else 0))


## Lo que no cabe si los límites cambian: [[nombre, cuántos], ...], empezando por lo último que entró.
func sobrante(max_kilos: float, max_huecos: int) -> Array:
	var fuera := []
	if infinito:
		return fuera
	var peso := peso_total() - agua  # por mojarte no se te cae nada: solo no puedes cargar más
	var lista := pilas()
	var usados := lista.size()
	for i in range(lista.size() - 1, -1, -1):
		if peso <= max_kilos + 0.001 and usados <= max_huecos:
			break
		var nombre: String = lista[i][0]
		var n: int = lista[i][1]
		var uno := peso_de(nombre)
		if usados <= max_huecos:  # solo sobra peso: basta con parte del montón
			if uno <= 0.0:
				continue
			n = mini(n, ceili((peso - max_kilos) / uno - 0.001))
		if n == lista[i][1]:
			usados -= 1
		peso -= n * uno
		fuera.append([nombre, n])
	return fuera


## Huecos ocupados.
func huecos_usados() -> int:
	var total := 0
	for nombre in contenido:
		total += ceili(sueltos(nombre) / float(_pila(nombre)))
	return total


## Cuántas unidades de ese objeto (por su letra) caben todavía.
func cuanto_cabe(tipo: String) -> int:
	if infinito:
		return 1000000
	var datos: Dictionary = DatosObjetos.OBJETOS[tipo]
	var nombre: String = datos["nombre"]
	var pila := _pila(nombre)

	# Por peso
	var peso := peso_de(nombre)
	var por_peso := 1000000
	if peso > 0.0:
		por_peso = floori((peso_maximo() - peso_total()) / peso + 0.0001)

	# Por huecos: lo que falta para llenar el último hueco de ese objeto + huecos libres
	var hueco_a_medias := (pila - sueltos(nombre) % pila) % pila
	var por_huecos := hueco_a_medias + (HUECOS - huecos_usados()) * pila

	return max(0, min(por_peso, por_huecos))


## Explica por qué no cabe un objeto (para el mensaje en pantalla).
func motivo_lleno(tipo: String) -> String:
	var peso := peso_de(DatosObjetos.OBJETOS[tipo]["nombre"])
	if peso_total() + peso > peso_maximo() + 0.0001:
		return "You're carrying too much weight"
	return "There's no room left in your backpack"


## Mete hasta "cuantos" objetos. Devuelve cuántos ha podido meter.
func anadir(tipo: String, cuantos: int) -> int:
	var n: int = min(cuantos, cuanto_cabe(tipo))
	if n > 0:
		var nombre: String = DatosObjetos.OBJETOS[tipo]["nombre"]
		contenido[nombre] = cantidad(nombre) + n
		cambiada.emit()
	return n


## Saca objetos por su nombre. Devuelve cuántos ha sacado.
func quitar(nombre: String, cuantos: int) -> int:
	if infinito and tipo_de(nombre) != "":
		cambiada.emit()
		return cuantos  # en depuración no se gasta nada
	var n: int = min(cuantos, cantidad(nombre))
	if n > 0:
		contenido[nombre] -= n
		if contenido[nombre] <= 0:
			contenido.erase(nombre)
		cambiada.emit()
	return n


## Lista de huecos ocupados para dibujarlos: [[nombre, cantidad], ...]
func pilas() -> Array:
	var lista := []
	if infinito:  # en depuración, un hueco por objeto (si no, no cabría todo)
		for nombre in contenido:
			lista.append([nombre, contenido[nombre]])
		return lista
	for nombre in contenido:
		var resto := sueltos(nombre)
		var pila := _pila(nombre)
		while resto > 0:
			lista.append([nombre, min(resto, pila)])
			resto -= pila
	return lista


func _pila(nombre: String) -> int:
	return max(1, int(datos_de(nombre).get("pila", 1)))

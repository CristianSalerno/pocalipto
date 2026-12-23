extends RefCounted
## El generador de nombres tontos. Tres recetas:
##   1. Juego de palabras ("Justin Case", "Ivan Offlunch"), solo o con un título o un remate.
##   2. Nombre común + apellido inventado de dos pedazos ("Brenda Butterpants").
##   3. Nombre común + apodo + apellido corto ("Gary 'Wet Socks' Mudd").
## Hay millones de combinaciones y, además, recuerda los últimos que dio (en user://) para no
## repetir ni el nombre ni el chiste. Para sumar chistes, basta con añadirlos a las listas.

const INICIAL := "Guzman Barbato"
const LARGO_MAX := 26
const RECUERDO := "user://nombres_usados.txt"
const RECUERDA := 400  # cuántos nombres y chistes recuerda

## Nombre y apellido que juntos dicen otra cosa. En inglés (todo el juego lo está), con algún guiño ruso.
const CHISTES := [
	"Justin Case", "Barb Dwyer", "Anita Nap", "Al Dente", "Paige Turner", "Rick O'Shea", "Sue Flay", "Stu Pidd", "Chris P. Bacon", "Ella Vader",
	"Terry Bull", "Warren Peace", "Phil Mypants", "Bea O'Problem", "Ida Know", "Noah Clue", "Dinah Sore", "Hugh Mungus", "Bill Board",
	"Crystal Ball", "Hazel Nutt", "Ray Dio", "Sal Monella", "Tim Burr", "Will Power-Nap", "Neil Down", "Eileen Dover", "Isabelle Ringing", "Jim Nausea",
	"Joe King", "Kerry Oki", "Lee King", "Lou Natic", "Mary Nade", "Marsha Mellow", "Matt Tress", "Max Snacks", "Minnie Van", "Olive Yew-Too",
	"Otto Korrect", "Patty O'Furniture", "Pete Zaria", "Polly Ester", "Reed Little", "Rhoda Mule", "Robin Graves", "Rocky Rhode", "Russell Sprout", "Sandy Buns",
	"Sarah Tonin", "Seymour Brains", "Sonny Burn", "Tad Moist", "Tish Hughes", "Ty Tannick", "Upton O'Good", "Vic Tim", "Wanda Rinn", "Willie Makeit",
	"Betty Wont", "Woody Chipper", "Zoe Ombie", "Abel N. Willing", "Adam Zapple", "Amanda Lynn", "Artie Choke", "Barry Cade", "Ben Dover-Slowly", "Brock Lee",
	"Bud Wiper", "Cam Payne", "Candice B. Real", "Carrie Oncorpse", "Chester Drawers", "Chip Munk", "Claire Voyant", "Cole Slaw", "Constance Noring", "Dan Druff",
	"Dee Composed", "Doug Graves", "Drew Blood", "Dustin Bones", "Earl E. Death", "Ed Ible", "Emma Goner", "Evan Elpus", "Faye Kinnit", "Frank N. Beans",
	"Gil T. Asin", "Gus Tomago", "Harry Backe", "Hope Lessly", "Ima Hogg-Too", "Iona Bunker", "Ivan Itch", "Jack Pott", "Jean Poole", "Jerry Can",
	"Ken Tucky", "Kurt N. Rodd", "Lance Boyle", "Les Moore", "Lois Price", "Manny Cure", "Mel Practice", "Mike Rowave", "Miss Terri Meat", "Mo Skeeto",
	"Nick O'Time", "Norm Alish", "Oliver Sudden", "Oscar Meyerwas", "Pat Ching", "Penny Less", "Percy Veer", "Perry Shable", "Phil Graves", "Rhea Animate",
	"Rod Tenn", "Rusty Carr", "Sam Ammich", "Scott Free", "Shirley Dead", "Sid Down", "Skip Dinner", "Stan Dingby", "Theo Retical",
	"Tom Foolery", "Tommy Gunn-Jammed", "Trudy Window", "Tucker Out", "Walter Melon", "Wendy House", "Winnie Bago", "Wyatt Smells", "Xavier Breath", "Yul B. Next",
	"Gene Pool-Closed", "Cliff Hanger", "Denise N. Defoot", "Hal Itosis", "Holly Peno", "Kay Oss", "Lynn Oleum", "Myles Behind", "Rich Kidd-Not", "Rose Ted",
	"Ivan Offlunch", "Boris Yawnski", "Vlad Tosleep", "Dmitri Less", "Olga Way", "Igor Beaver", "Natasha Nuff", "Anton O'Rust", "Yuri Nit", "Yuri Diculous",
	"Sasha Mess", "Ivana Nap", "Ivana Gohome", "Ivana Sandwich", "Vera Tired", "Vera Late", "Nikita Break", "Misha Bus", "Misha Turn", "Lena Wall",
	"Lenny Nade", "Stalin Fortime", "Trotsky Trot", "Karl Marxdown", "Lada Trouble", "Petr Out", "Tanya Hide", "Katya Later", "Galina Mess", "Alexei Couch",
	"Mischa Lunch", "Rasputin Socks", "Leon Mee", "Gorby Bagoff", "Zoya Beans", "Ludmilla Lunch", "Oleg Broken", "Pavel Ment", "Sergei Tape", "Svetlana Sweat",
	"Vladimir Putter", "Tolstoy Story", "Chekhov Listov", "Bea Rocrat", "Marx Downe", "Comrade Rie", "Red Tapeworth", "Cy Beria", "Gus Lag", "Paul Itburo",
	"Prol E. Tariat", "Sue Viet", "Hammer N. Pickle", "Rhea Actor", "Gammy Rays", "Chernob Bill", "Isa Tope", "Ray Dyashun", "Adam Bomb", "Geiger Counts",
	"Nick Lear", "Mel Tdown", "Ura Nium", "Bob Shevik", "Manny Festo", "Ration Al", "Quincy Quota", "Colin Sick", "Potato Lee", "Cabba Jess",
	"Barry Tone", "Bess Twishes", "Cara Van", "Dill Pickles", "Eve Ning", "Hans Off", "Jay Walker", "Luke Warm", "Nora Bone", "Otto Parts",
]

const DELANTE := ["Dr.", "Coach", "Uncle", "Aunt", "Big", "Lil", "Sir", "Captain", "Sad", "Wet", "Chef", "DJ", "Professor", "Cousin", "Tiny", "Moist",
	"Judge", "Pastor", "Old", "Baby", "Greasy", "Ex-Mayor", "Comrade", "Deputy", "Citizen", "Sweaty", "Lord", "Nurse", "Not", "Just", "Sleepy", "Mister"]
const DETRAS := ["Jr.", "III", "2", "Esq.", "PhD-ish", "(Unpaid)", "Again", "& Sons", "MD?", "Lite", "XL", "Deluxe", "the 4th", "(Real)", "Sr.", "of Ohio",
	"Pro Max", "(Damp)", "(On Loan)", "of the People", "the Late", "Inc.", "Remix", "v1.0", "(Divorced)", "No Refunds"]

const NOMBRES := ["Gary", "Kevin", "Debra", "Rick", "Dave", "Brenda", "Harold", "Todd", "Lou", "Mildred", "Steve", "Nacho", "Agnes", "Carl", "Doris", "Chad",
	"Linda", "Beto", "Norma", "Bob", "Gladys", "Hugo", "Paul", "Pam", "Rogelio", "Barb", "Vic", "Pete", "Karen", "Walter", "Earl", "Fabio", "Tina", "Guzman",
	"Bertha", "Clyde", "Dwayne", "Edna", "Floyd", "Gertrude", "Herb", "Irma", "Jerry", "Ethel", "Larry", "Marge", "Nigel", "Olga", "Percy", "Randy", "Sheila",
	"Trent", "Ursula", "Vern", "Wilma", "Yolanda", "Zeke", "Bartolo", "Chela", "Dieguito", "Eusebio", "Fermin", "Graciela", "Horacio", "Ignacio", "Jacinta",
	"Kiki", "Lalo", "Moncho", "Nelida", "Osvaldo", "Pocho", "Quique", "Ramona", "Susana", "Tito", "Ulises", "Vilma", "Washington", "Yamandu", "Zulma",
	"Bubba", "Cletus", "Darlene", "Ernie", "Flo", "Gus", "Hank", "Ivy", "Jolene", "Kurt", "Lloyd", "Murray", "Nadine", "Otis", "Phyllis", "Roscoe", "Stan",
	"Thelma", "Vince", "Wendell", "Bruno", "Cacho", "Mabel", "Norbert", "Olaf", "Pancho", "Ricky", "Sheldon", "Tobias", "Winston", "Mirta"]

## Apellido = un pedazo de cada lista
const APE_A := ["Butter", "Soup", "Mud", "Crumb", "Noodle", "Wobble", "Sock", "Pickle", "Gravy", "Waffle", "Turnip", "Cheese", "Belly", "Sweat", "Toe", "Meat",
	"Bean", "Goose", "Fiddle", "Snot", "Pudding", "Lard", "Mumble", "Biscuit", "Ham", "Moist", "Onion", "Bucket", "Sniffle", "Grumble", "Doodle", "Potato",
	"Nacho", "Taco", "Burp", "Fumble", "Dingle", "Wiggle", "Chorizo", "Mayo", "Cabbage", "Squid", "Pigeon", "Lunch", "Couch", "Nap", "Chub", "Flap", "Drizzle",
	"Garlic", "Mozza", "Churro", "Empanada", "Mate", "Milanesa", "Muffin", "Panic", "Rash", "Sponge", "Sweaty", "Thunder", "Trouser", "Wombat", "Yogurt"]
const APE_B := ["pants", "bottom", "worth", "sworth", "ton", "berg", "stein", "man", "face", "fingers", "ster", "well", "by", "field", "bottoms", "nugget",
	"son", "ski", "opoulos", "escu", "ini", "ez", "elli", "etti", "oni", "ovich", "ham", "wick", "wood", "brook", "shire", "knees", "neck", "cheeks", "foot",
	"beard", "waffle", "kins", "smith", "monger", "sniffer", "licker", "wrangler", "puncher", "lord", "breath", "hands", "tooth", "socks", "azo", "ucci", "bato"]

const APODOS := ["Wet Socks", "Two Lunches", "No Plan", "Soup", "The Smell", "Leftovers", "Half Tank", "Nap Time", "Extra Cheese", "Bad Knees", "Siesta", "Two Hotdogs",
	"Oops", "Free Wifi", "Mild Salsa", "One Shoe", "Cold Fries", "Meatball", "Loud Eater", "Voicemail", "Refund", "Low Battery", "Crocs", "Mostly Bald", "Gluten",
	"Tax Fraud", "Buffet", "Beep Beep", "Maybe", "The Couch", "Turbo", "Lukewarm", "Sudden Fart", "Coupon", "Wrong Bus", "Plan B", "Warm Mayo", "Flip-Flop",
	"Reply All", "Big Sneeze", "Elbows", "Lost Keys", "Decaf", "Karaoke", "Side Quest", "Expired", "Backup", "Wifi", "Tuna", "Not It"]
const CORTOS := ["Mudd", "Plop", "Gunk", "Pitts", "Stump", "Fudge", "Botch", "Clump", "Grubb", "Hogg", "Klutz", "Lumpkin", "Munch", "Nubb", "Oof", "Pugh", "Quack",
	"Rump", "Spatz", "Tubbs", "Ugh", "Vomero", "Wimp", "Yikes", "Zitt", "Blob", "Crumpet", "Dregs", "Flop", "Gulp", "Paunch", "Borsch", "Lint", "Tripe", "Dumpling",
	"Turnipov", "Blinsky", "Gutt", "Nonsuch", "Gumm", "Toad", "Chinn", "Gomez", "Smith?", "Bjork", "Schmutz", "Dorkins", "Bloop", "Pelmeni", "Squash"]

static var _usados: PackedStringArray = []
static var _leido := false


## Uno nuevo. `ocupados`: nombres que no puede dar (los de la gente que ya está en la partida).
static func nuevo(ocupados: Array = []) -> String:
	_leer()
	for _i in 200:
		var par := _inventar()
		var n: String = par[0]
		if n.length() > LARGO_MAX or _usados.has(par[1]) or _usados.has(n) or esta_en(n, ocupados):
			continue
		_recordar(par)
		return n
	return "Survivor %d" % randi_range(100, 99999)


## ¿Se llama así alguien de la lista? (sin mirar mayúsculas, espacios ni tildes)
static func esta_en(nombre: String, lista: Array) -> bool:
	var a := _pelado(nombre)
	for otro in lista:
		if _pelado(String(otro)) == a:
			return true
	return false


static func _pelado(n: String) -> String:
	var s := n.strip_edges().to_lower()
	for par in ["áa", "ée", "íi", "óo", "úu"]:
		s = s.replace(par[0], par[1])
	return " ".join(s.split(" ", false))


## [nombre, chiste]: el chiste es lo que no se quiere volver a ver pronto aunque cambie el adorno.
static func _inventar() -> Array:
	var suerte := randf()
	if suerte < 0.42:
		var c: String = CHISTES.pick_random()
		var adorno := randf()
		var antes := "%s %s" % [DELANTE.pick_random(), c]
		var despues := "%s %s" % [c, DETRAS.pick_random()]
		var los_dos := "%s %s" % [antes, DETRAS.pick_random()]
		if adorno < 0.4 and los_dos.length() <= LARGO_MAX:
			return [los_dos, c]
		if adorno < 0.72 and antes.length() <= LARGO_MAX:
			return [antes, c]
		if adorno < 0.96 and despues.length() <= LARGO_MAX:
			return [despues, c]
		return [c, c]
	if suerte < 0.72:
		var a: String = APE_A.pick_random()
		var b: String = APE_B.pick_random()
		if a.right(1) == b.left(1) or a.right(1) in "aeiou" and b.left(1) in "aeiou":
			a = a.left(-1)
		var apellido := a + b
		var n := "%s %s" % [NOMBRES.pick_random(), apellido]
		if randf() < 0.45:
			n = "%s %s" % [DELANTE.pick_random(), n]
		return [n, apellido]
	var apodo: String = APODOS.pick_random()
	var n := "%s '%s' %s" % [NOMBRES.pick_random(), apodo, CORTOS.pick_random()]
	return [n, n]


static func _leer() -> void:
	if _leido:
		return
	_leido = true
	if FileAccess.file_exists(RECUERDO):
		_usados = FileAccess.get_file_as_string(RECUERDO).split("\n", false)


## Los chistes son unos 240: se recuerdan menos que los nombres para que no se acaben.
static func _recordar(par: Array) -> void:
	_usados.append(par[0])
	if par[1] != par[0]:
		_usados.append(par[1])
	while _usados.size() > RECUERDA:
		_usados.remove_at(0)
	var f := FileAccess.open(RECUERDO, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_usados))

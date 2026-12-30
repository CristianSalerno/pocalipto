extends RefCounted
## RECETAS: lo que se puede fabricar en el inventario (Tab).
## Para añadir una nueva, copia un bloque y cambia los datos.
##   resultado:    letra del objeto que se fabrica (ver datos/objetos.gd)
##   cantidad:     cuántos salen
##   ingredientes: letra del objeto -> cuántos se gastan
##   descripcion:  frase corta que se ve al elegirla
##   mesa (opcional): true si solo se puede fabricar junto a una mesa de trabajo

const RECETAS := [
	{
		"resultado": "v", "cantidad": 1,
		"ingredientes": {"t": 2},
		"descripcion": "Heals 25 health.",
	},
	{
		"resultado": "c", "cantidad": 5,
		"ingredientes": {"h": 1},
		"descripcion": "Straighten bits of metal into nails.",
		"mesa": true,
	},
	{
		"resultado": "soga", "cantidad": 1,
		"ingredientes": {"t": 4, "alambre": 1},
		"descripcion": "Ties one car to another. Solidarity, 4.5 metres of it.",
	},
	{
		"resultado": "k", "cantidad": 1,
		"ingredientes": {"v": 2, "t": 1},
		"descripcion": "Heals 60 health.",
		"mesa": true,
	},
	{
		"resultado": "p", "cantidad": 1,
		"ingredientes": {"m": 2, "h": 2},
		"descripcion": "For digging: needed for the bunker.",
		"mesa": true,
	},
	{
		"resultado": "b", "cantidad": 6,
		"ingredientes": {"e": 1, "a": 1},
		"descripcion": "Mix a bag of cement with water and pour it into moulds: 6 concrete blocks.",
		"mesa": true,
	},
	{
		"resultado": "fogon", "cantidad": 1,
		"ingredientes": {"m": 3, "h": 1},
		"descripcion": "A campfire: light, warmth and roast meat. Wolves keep their distance.",
	},
	{
		"resultado": "collar", "cantidad": 1,
		"ingredientes": {"cuero": 1, "h": 1},
		"descripcion": "A leather collar with a tin star, for a deserving dog.",
	},
	{
		"resultado": "botella", "cantidad": 2,
		"ingredientes": {"n": 1, "t": 2},
		"descripcion": "Two bottles of fuel with a rag in the neck. Throw them. Then step back.",
	},
	# Para tirar paredes (DT-03)
	{
		"resultado": "dinamita", "cantidad": 1,
		"ingredientes": {"n": 1, "papel": 2, "cinta": 1},
		"descripcion": "Persuasion in stick form. Four seconds to reconsider.",
	},
	{
		"resultado": "carga", "cantidad": 1,
		"ingredientes": {"dinamita": 3, "cinta": 1, "cobre": 1},
		"descripcion": "Sticks to a wall. Then there is no wall.",
	},
	{
		"resultado": "cohete", "cantidad": 1,
		"ingredientes": {"dinamita": 1, "valvula": 1, "h": 1},
		"descripcion": "Homemade openness for the Glasnost launcher.",
	},
	# Con los materiales que salen en los muebles (hilo, cinta, tornillos...)
	{
		"resultado": "ferula", "cantidad": 1,
		"ingredientes": {"m": 1, "t": 1, "cinta": 1},
		"descripcion": "A plank, a rag and tape. Medicine, as practised.",
	},
	{
		"resultado": "t", "cantidad": 3,
		"ingredientes": {"tela": 1},
		"descripcion": "Tear a bolt of cloth into rags. The textile plan, in reverse.",
	},
	{
		"resultado": "bufanda", "cantidad": 1,
		"ingredientes": {"tela": 1, "hilo": 1},
		"descripcion": "Keeps the neck warm and the face anonymous.",
	},
	{
		"resultado": "avoska", "cantidad": 1,
		"ingredientes": {"hilo": 3},
		"descripcion": "A string bag, just in case. A few more slots.",
	},
	{
		"resultado": "mochila_vieja", "cantidad": 1,
		"ingredientes": {"tela": 3, "hilo": 2, "cuero": 1},
		"descripcion": "Cloth, hide and a lot of needlework.",
		"mesa": true,
	},
	{
		"resultado": "chaleco_diarios", "cantidad": 1,
		"ingredientes": {"papel": 8, "pegamento": 1},
		"descripcion": "Eight layers of paperwork stop almost anything.",
	},
	{
		"resultado": "chaleco_cartel", "cantidad": 1,
		"ingredientes": {"h": 3, "alambre": 2},
		"descripcion": "Sheet metal and wire. Mind the give-way sign.",
		"mesa": true,
	},
	{
		"resultado": "cana", "cantidad": 1,
		"ingredientes": {"m": 1, "hilo": 1, "alambre": 1},
		"descripcion": "A stick, some thread and a bent wire. The fish are not fussy.",
	},
	{
		"resultado": "despertador", "cantidad": 1,
		"ingredientes": {"engranaje": 1, "resorte": 1, "h": 1},
		"descripcion": "It rings once, very loudly, far away from you.",
		"mesa": true,
	},
	{
		"resultado": "x", "cantidad": 1,
		"ingredientes": {"h": 2, "tornillos": 1, "cinta": 1},
		"descripcion": "Repairs the bodywork of a vehicle.",
		"mesa": true,
	},
	{
		"resultado": "z", "cantidad": 1,
		"ingredientes": {"h": 2, "engranaje": 1, "resorte": 1, "tornillos": 1},
		"descripcion": "Not original. Neither was the original.",
		"mesa": true,
	},
	{
		"resultado": "contador", "cantidad": 1,
		"ingredientes": {"valvula": 1, "cobre": 1, "alambre": 1, "bombilla": 1},
		"descripcion": "A dosimeter: it ticks where you should not be.",
		"mesa": true,
	},
	{
		"resultado": "e", "cantidad": 1,
		"ingredientes": {"tiza": 5, "h": 1},
		"descripcion": "Chalk, slag and faith: a bag of cement.",
		"mesa": true,
	},
]

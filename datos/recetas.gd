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
]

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
		"descripcion": "Cura 25 de salud.",
	},
	{
		"resultado": "c", "cantidad": 5,
		"ingredientes": {"h": 1},
		"descripcion": "Enderezas trozos de metal y sacas clavos.",
		"mesa": true,
	},
	{
		"resultado": "k", "cantidad": 1,
		"ingredientes": {"v": 2, "t": 1},
		"descripcion": "Cura 60 de salud.",
		"mesa": true,
	},
	{
		"resultado": "p", "cantidad": 1,
		"ingredientes": {"m": 2, "h": 2},
		"descripcion": "Para cavar: hace falta para el búnker.",
		"mesa": true,
	},
	{
		"resultado": "b", "cantidad": 6,
		"ingredientes": {"e": 1, "a": 1},
		"descripcion": "Mezclas un saco de cemento con agua y lo echas en moldes: 6 bloques de hormigón.",
		"mesa": true,
	},
]

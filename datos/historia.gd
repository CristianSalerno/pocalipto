extends RefCounted
## LA HISTORIA (26/12/2026, idea de Pablo): el mundo donde el comunismo sí funcionó. Todos cobraban del Estado, las
## empresas se fueron yendo y cada vez menos gente pagaba lo de todos, hasta que quedó uno solo trabajando: tú.
## La cuenta un narrador al empezar una partida nueva (scripts/3d/campana/intro_parada.gd).
## La voz se genera con tools/voces/narrador_inicio.py: si cambias una frase aquí, cámbiala allí y vuelve a generarla.

const VOZ := "res://assets/audio/historia/narrador_%s.ogg"
## El narrador solo sabe decir este nombre: con otro personaje usa la frase "si_otro" y el nombre sale escrito.
const NOMBRE := "Guzman Barbato"

## "plano" = qué se ve mientras tanto (0 la carretera y el humo, 1 la parada desde arriba, 2 tú en el banco)
const NARRACION := [
	{"voz": "1", "plano": 0, "texto": "This is the story of the last person who worked on Earth."},
	{"voz": "2", "plano": 0, "texto": "In a beautiful communist world, where everything belonged to everyone."},
	{"voz": "3", "plano": 1, "texto": "Everyone was paid by the State. One by one, the companies left."},
	{"voz": "4", "plano": 1, "texto": "Fewer and fewer people paid for it all. Until there was one."},
	{"voz": "5", "plano": 2, "texto": "Guzman Barbato still went to work.",
		"otra_voz": "5_otro", "si_otro": "One person still went to work: %s."},
	{"voz": "6", "plano": 2, "texto": "And the money, of course, had to be shared. Because it belonged to everyone."},
]

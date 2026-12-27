extends RefCounted
## LO QUE PIDEN LOS INFECTADOS (23/12/2026). Idea de Pablo: el dinero es de todos, así que reclaman lo que "ya es suyo".
## Voz: assets/audio/limosna/<id>_<tono 1-4>.ogg (tools/propaganda/locutor.py limosna). El tono 4 es el de los verdes.
## peso = cuántas veces sale respecto a las demás.  cuando: "pide" (a distancia), "pega" (te está pegando),
## "pelea" (se pelean por una moneda), "impuesto" (el recaudador).

## "SPARE CHANGE?" CON VOZ DE ZOMBIE (26/12/2026, pedido de Pablo): lo que más piden. Interruptor F2 "spare_change".
## Voz: assets/audio/limosna/moneda_<n>.ogg (tools/voces/zombi_moneda.py). Cada garganta es para un tipo de cuerpo.
const MONEDA := {
	"gordo": [[1, "Spaaare... change?"], [2, "Any... chaaange?"], [3, "Any spare change?"]],
	"flaco": [[4, "Spaaare chaaange?"], [5, "Got any... change?"], [6, "Spare...     change?"]],
	"viejo": [[7, "Spare... change?"], [8, "Spare some... change?"], [9, "Change...   spare change?"]],
	"mujer": [[10, "Spare chaaange?"], [11, "Got any spare... change?"], [12, "Spaaare...   change?"]],
}

## Las cuatro voces de cuando TE ESTÁ PEGANDO (27/12/2026): assets/audio/limosna_ataque/ataque_<n>.ogg (tools/voces/trailer.py).
## 1 gordo, 2 flaco, 3 viejo, 4 monstruo.
const MONEDA_ATAQUE := {"gordo": [1, 4], "flaco": [2], "viejo": [3], "mujer": [2, 3], "radiactivo": [4]}

const FRASES := [
	{"id": "coin", "texto": "A coin, comrade. Money belongs to everyone.", "cuando": "pide", "peso": 9},
	{"id": "spare", "texto": "Spare change?", "cuando": "pide", "peso": 3},
	{"id": "comrade", "texto": "Comrade... coin...", "cuando": "pide", "peso": 3},
	{"id": "ours", "texto": "That's our coin.", "cuando": "pide", "peso": 3},
	{"id": "pocket", "texto": "Your pocket is the people's pocket.", "cuando": "pide", "peso": 3},
	{"id": "sharing", "texto": "Sharing is caring.", "cuando": "pide", "peso": 2},
	{"id": "two", "texto": "You have two. We have none. Math.", "cuando": "pide", "peso": 2},
	{"id": "bus", "texto": "It's for the bus.", "cuando": "pide", "peso": 2},
	{"id": "queue", "texto": "I was first in the queue.", "cuando": "pide", "peso": 1},
	{"id": "pension", "texto": "My pension is late.", "cuando": "pide", "peso": 1},
	{"id": "everyone", "texto": "For everyone. So, for me.", "cuando": "pide", "peso": 2},
	{"id": "tuesday", "texto": "I pay you back Tuesday.", "cuando": "pide", "peso": 1},
	{"id": "lunch", "texto": "I skipped lunch. Since May.", "cuando": "pide", "peso": 1},
	{"id": "plan", "texto": "Give. It is in the plan.", "cuando": "pide", "peso": 1},
	{"id": "hoarder", "texto": "Hoarder!", "cuando": "pega", "peso": 6},
	{"id": "half", "texto": "Half is mine!", "cuando": "pega", "peso": 2},
	{"id": "shoes", "texto": "No change? Shoes, then.", "cuando": "pega", "peso": 2},
	{"id": "brains", "texto": "Brains are taxed too.", "cuando": "pega", "peso": 1},
	{"id": "wallet", "texto": "Property is theft. Wallet.", "cuando": "pega", "peso": 1},
	{"id": "mine", "texto": "Mine! I mean, ours!", "cuando": "pelea", "peso": 2},
	{"id": "saw", "texto": "I saw it first!", "cuando": "pelea", "peso": 2},
	{"id": "letgo", "texto": "Let go, comrade!", "cuando": "pelea", "peso": 1},
	{"id": "tax", "texto": "Productivity tax: forty percent.", "cuando": "impuesto", "peso": 1},
	{"id": "receipt", "texto": "Receipt? There is no receipt.", "cuando": "impuesto", "peso": 1},
]

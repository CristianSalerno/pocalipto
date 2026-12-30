extends RefCounted
## EL TRAJE PARA ENTRAR A LA PLANTA (30/12/2026, pedido por Pablo): el gran objetivo del juego.
## Son siete piezas raras y dispersas. Sin las siete, dentro de la alambrada la radiación mata en segundos.
## Los objetos: datos/objetos_extra/traje_nuclear.gd. Dónde salen: datos/equipo_botin.gd y la aldea Fort Mullet.
## Quién las cuenta y avisa: scripts/3d/planta/traje.gd. Lo que frena la radiación: scripts/modulos/planta.gd.

## tipo: el objeto · corto: cómo se nombra en las listas · pista: dónde buscarla
const PIEZAS := [
	{"tipo": "capucha_nuclear", "corto": "hood", "pista": "militia lockers and dead conscripts"},
	{"tipo": "chaqueta_nuclear", "corto": "jacket", "pista": "ask in Fort Mullet, nicely or not. Barracks too"},
	{"tipo": "pantalon_nuclear", "corto": "trousers", "pista": "wardrobes, lockers and army trucks"},
	{"tipo": "guantes_nucleares", "corto": "gloves", "pista": "factories and workshops"},
	{"tipo": "botas_nucleares", "corto": "boots", "pista": "warehouses, garages and cargo trucks"},
	{"tipo": "tanque_aire", "corto": "air tank", "pista": "army crates, armouries and army trucks"},
	{"tipo": "contador", "corto": "dosimeter", "pista": "schools, armouries and army crates"},
]
const PROTEGE := 0.06  # con el traje completo llega esta parte de la radiación
const SIN_TRAJE := 8.0  # dentro de la alambrada y sin el traje completo, la radiación se multiplica por esto

extends RefCounted
## TODOS los textos de encontrar una aldea y unirse a ella (AL-05), juntos para poder cambiarlos fácil.
## En inglés, como el resto del juego. Los que ya venían en la ficha de la aldea siguen en datos/aldeas.gd.

const DE := {
	"fort_mullet": {
		## Lo que dice Earl por la radio de noche, con el banjo detrás. {rumbo} = "1.2 km to the north-east".
		## Cada línea: [segundo en que aparece, texto]. El sonido dura 16 segundos.
		"radio": [
			[[0.0, "(static) ...is this thing on? Papaw FM, folks. The station that ain't there."],
				[5.0, "If you can hear me, you're too close to the wrong radio."],
				[10.0, "We're {rumbo} of the town. Follow the big tires. Bring beans. (static)"]],
			[[0.0, "(static) Earl here. They say there's no Texas. That's what they want ya to think."],
				[5.5, "I'm sittin' in it. {rumbo} of the town."],
				[10.5, "Look for soda cans and good hair on bad wire. (static)"]],
			[[0.0, "(static) Papaw FM, all night, no permit. The birds are listenin', so I'll say it once."],
				[6.0, "{rumbo} of the town. Tracks as wide as a sofa."],
				[11.0, "The dog decides who stays. (static)"]],
		],
		## Cuando ya la encontraste
		"radio_conocida": [
			[[0.0, "(static) Papaw FM. Tonight's weather: dark. Told ya."],
				[5.0, "Somebody's countin' the moon again. It was bigger last week."],
				[10.5, "Good night, Fort Mullet. Stay loud. (static)"]],
		],
		"rastros": "Tire tracks as wide as a sofa. Soda cans. Blond hair on the wire, freshly conditioned.",
		"freno": ["Rhonda", "Hold it there, sugar. I seen you comin' since Tuesday. Go see the dog. The dog decides."],
		"perro_no": "Duke sniffs your pockets and looks away. Help his people first.",
		"perro_si": "Duke leans on your leg. Everyone saw it. Go talk to Dwayne.",
		## Unirse, hablando con Dwayne
		"jefe": "Dwayne",
		"pedir": "Nice hat. How does a person get one?",
		"falta_freno": "First you walk in the front, where Rhonda can see you. Then we talk hats.",
		"falta_perro": "Ain't up to me, son. It's up to Duke. Make some friends here, then go pat him.",
		"oferta": "Duke likes you. So here's a hat. Put it on and you're one of us. The Party will call you a traitor, their shops will shut on you, and there's no givin' it back. One rule: nobody touches the mullet.",
		"si": "Put on the hat.  (forever)",
		"no": "I need to think about it.",
		"pensar": "Take your time. The hat ain't goin' nowhere. Neither's the brisket.",
		"bienvenida": "Well, look at that. Fits like freedom. Welcome to Fort Mullet, son.",
		"aviso_unido": "You joined Fort Mullet. State shops are now closed to you.",
		## La pieza del traje de la planta (datos/traje_nuclear.gd): por las buenas, o del bolsillo del jefe
		"pieza": "chaqueta_nuclear",
		"pieza_vivo": "And take this white jacket. Fell off a government truck. Twice.",
		"pieza_muerto": "Dwayne was keeping a white jacket with a yellow sign on it. He won't need it. The Plant will.",
		## La radio oficial, al rato de unirte
		"traidor": "Attention. A citizen has been seen wearing a very large hat. The citizen is now a traitor. The hat is now evidence.",
		"tienda": "CLOSED TO TRAITORS. The shutter recognises the hat.",
		"recaudador": "The Party has not forgotten you. A collector is on the way.",
		## El encargo de cada día
		"trabajo": "Got any work for me?",
		"trabajo_pide": "Need %d × %s. Bring it here and you keep a cut: %d × %s.",
		"trabajo_dar": "Here you go.  (give %d × %s · you have %d)",
		"trabajo_falta": "Not yet.  (you have %d of %d)",
		"trabajo_hecho": "That's how it's done. Here's your cut.",
		"trabajo_manana": "You done plenty today. Go eat somethin'. Come back tomorrow.",
		"vendedora": "Darlene",
	},
}

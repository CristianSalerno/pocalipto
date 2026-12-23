class_name MueblesTextos
extends RefCounted
## TEXTOS DE LOS MUEBLES (los lee el jugador: en inglés). Notas, formularios, radio, tele, teléfono y comentarios.
## Tono: nos reímos del sistema (filas, formularios, cuotas), nunca de la gente.

## [título, texto, "maquina" | "mano" | "diario" | "rojo"]
const NOTAS := {
	"nota_carta": [
		["A letter, never sent", "Dear Mother,\n\nThe city is wonderful. My room is shared with only four families and one of them is quiet.\n\nI stood in line on Tuesday. I do not know what for, but the line was long, so it must have been good. By Thursday I was third. Then they closed for lunch.\n\nSend socks.\n\nYour son, citizen no. 40-118", "mano"],
		["Letter on the back of a form", "My love,\n\nThey say the plant is fine. They said it four times today, so I have packed.\n\nThe cat is with Zinaida. The good crystal is still in the wall unit. Do not use it. Not even now.\n\nP.S. If you are reading this and you are not my love: the pickles are behind the winter coats.", "mano"],
		["Letter to the Housing Committee", "Respected Committee,\n\nThe neighbour upstairs has died and continues to walk about at night. I wish to report him for the noise.\n\nI do not object to him being dead. I object to the boots.\n\nThis is my third letter.", "mano"],
	],
	"nota_27b": [
		["FORM 27-B: Request for a Form", "Name of applicant: ______________\nForm requested:  27-B\nReason for requesting Form 27-B:\n   to request Form 27-B\n\nTo be submitted in triplicate, together with a completed Form 27-B.\n\nProcessing time: 6 to 8 five-year plans.\n\n          STAMP HERE  (stamps: see Form 27-B)", "maquina"],
		["FORM 14: Notice of Surplus", "Factory No. 6 is proud to report that it has produced 40,000 left boots, exceeding the quota by 400%.\n\nRight boots are the responsibility of Factory No. 9.\n\nThere is no Factory No. 9.", "maquina"],
	],
	"nota_muerte": [
		["FORM 81: Permission to Be Deceased", "The citizen named below is hereby authorised to be deceased from Monday to Friday, 9:00 to 17:00, with one hour for lunch.\n\nDeceased citizens remain subject to the production quota.\n\nWandering, moaning and asking for coins are permitted, as all coins belong to everyone.\n\nAPPROVED", "maquina"],
		["Reminder to the deceased", "It has come to our attention that you died without returning your library book.\n\nThe fine now stands at 11 kopecks. An inspector will come round. He is also deceased, so please be patient with the stairs.", "maquina"],
	],
	"nota_cuota": [
		["Quota report", "QUOTA FOR THE QUARTER\n\nPotatoes ......... 100 %\nEnthusiasm ....... 140 %\nNails ............ one (1), but very large\nAccidents ........ 0 *\n\n* The event of the 26th was not an accident. It was an unscheduled illumination.", "maquina"],
		["Shift log, reactor canteen", "06:00  Tea.\n07:30  Alarm. Turned alarm off.\n07:31  Tea.\n08:00  Alarm again. Removed the bulb from the alarm.\n08:15  Tea is hot without the stove. Reported this as a saving.", "mano"],
	],
	"nota_receta": [
		["Prescription", "Patient: glows slightly.\n\nPrescribed:\n  - Fresh air (indoors)\n  - Hot tea, 9 times a day\n  - Positive attitude, 2 tablespoons\n\nIf the glow persists, save on light bulbs.\n\nNext appointment: in eleven years. Morning or afternoon?", "mano"],
		["Doctor's note", "I certify that the patient is healthy, because the plan contains no sick people this quarter.\n\nIf the patient falls over, it is to be recorded as rest.", "mano"],
	],
	"nota_cola": [
		["List for the line", "SAUSAGE (possibly)\n\n 1. Olga, since Monday\n 2. Olga's sister, for Olga\n 3. A man with a hat. He does not talk.\n 4. The hat\n 5. Boris (dead, but holding his place)\n 6. Boris's neighbour, watching Boris\n\nWhoever is not here at roll call goes back to no. 214.", "mano"],
		["Notice from the shop", "Dear customers,\n\nThis shop does not have any fish. The shop that does not have any meat is across the street.\n\nThe management", "maquina"],
	],
	"diario": [
		["THE ONLY TRUTH", "PLANT WORKING BETTER THAN EVER\nIt can now be seen from three provinces.\n\nWEATHER: warm, with ash. The ash is good for the soil and the soil is good for you.\n\nSPORT: The home team has won. There was no other team.\n\nCHESS: White to move and thank the Committee in two.\n\nCORRECTION: Yesterday we printed that there was no problem. We meant that there were no problems.", "diario"],
		["THE ONLY TRUTH, evening edition", "THE DEAD RETURN TO WORK\nVolunteers surprise everyone with their enthusiasm. 'They do not even stop for lunch,' says a foreman, from a tree.\n\nIF ONE ASKS YOU FOR A COIN\nGive it. Money belongs to everyone, and he is very much everyone now.\n\nWANTED: right boot. Will swap for left.", "diario"],
		["THE ONLY TRUTH, special edition", "THERE IS NO SHORTAGE OF PAPER\n\n(continued on page 2)\n\n(there is no page 2)", "diario"],
	],
	"libro_manual": [
		["Manual of the Good Citizen", "Chapter 1. On lines\nIf you see a line, join it. Ask later.\n\nChapter 2. On neighbours\nA good neighbour hears everything and writes neatly.\n\nChapter 3. On disaster\nStay calm. If you cannot stay calm, stay quiet. If you cannot stay quiet, go to a different district.\n\nChapter 4. On happiness\nCompulsory from 1 May.", "maquina"],
		["Manual of the Good Citizen, vol. 38", "In case of radiation:\n\n 1. Close the window.\n 2. If there is no window, request one (Form 27-B).\n 3. Wipe the dust with a damp cloth.\n 4. Do not ask what is in the dust.\n 5. Wring the cloth. Return the cloth. It belongs to everyone.", "maquina"],
	],
	"libro_cocina": [
		["Tasty and Plentiful", "CUTLETS WITHOUT MEAT\n\nTake the bread you do not have. Soak it in the milk that did not arrive. Add an egg, if your cousin works at the farm.\n\nFry in optimism until golden.\n\nServes four, or one for four days.", "maquina"],
		["Tasty and Plentiful, holiday menu", "FESTIVE BEET SALAD\n\nBeets.\n\nFor a more festive version, add another beet. Arrange in the shape of a star. Photograph it for the album, return it to the jar.", "maquina"],
	],
	"libro_paciencia": [["Patience: Theory and Practice", "Chapter 1\n\n(The first 40 pages are blank. A slip of paper says: 'Text is on its way.')", "maquina"], ["Patience: Exercises", "Exercise 1. Wait.\n\nExercise 2. As before, but standing.\n\nExercise 3. Somebody pushes in front of you. He has a note from the Ministry. Smile.\n\nAnswers: will be delivered.", "maquina"]],
	"diario_bano": [["THE ONLY TRUTH, cut into squares", "...the plan was fulfilled in only...\n\n...our heroic sewage workers...\n\n...absolutely no cause for...\n\nThe softest pages are the economic ones. The ink comes off.", "diario"]],
	"pizarron": [["On the blackboard", "TODAY'S SUMS\n\nIf a line has 200 people and the shop has 3 sausages, how happy is the 4th person?\n\n  a) Very happy\n  b) Extremely happy\n  c) Report to the principal\n\nHomework: bring one brick.", "mano"], ["On the blackboard", "2 + 2 = 5  (with enthusiasm)\n2 + 2 = 4  (counter-revolutionary)\n\nKolya bit Masha. Masha bit Pasha.\nLESSONS ARE CANCELLED\nLESSONS ARE NOT CANCELLED", "mano"]],
	"tablon_anuncios": [["Notice board", "* VOLUNTARY Saturday work. Attendance will be checked.\n\n* Found: one glove. Claim with matching glove.\n\n* The meeting about the length of meetings has been extended.\n\n* Employee of the month: the late Comrade Pavel. Present every day, never complains.\n\n* The lift is not broken. It is resting.", "maquina"]],
	"carta_ojos": [["Eye chart", "Q U E U E\nQ U E U E   H E R E\n\nThe smallest line reads: 'If you can read this, you are fit for work.'", "maquina"]],
	"lamina_cuerpo": [["The Citizen, in cross-section", "1. Head (optional)\n2. Heart: property of the state\n3. Stomach: awaiting delivery\n4. Pockets: empty\n5. Elbows: for lines\n6. Third arm: see supplement", "maquina"]],
	"diploma": [["Diploma of Honour", "Awarded for 25 years of standing in the same place.\n\nPrize: this frame. The diploma itself is due back on Friday.", "rojo"]],
	"calendario": [["Tear-off calendar", "THURSDAY\n\nOn this day: nothing happened, and it was forbidden to say otherwise.\n\nHousehold tip: a boiled boot keeps its shape.\n\nSomeone stopped tearing off the pages the day the plant lit up.", "maquina"]],
	"mapa_pared": [["Wall map", "Three areas are painted over in white. A label says: 'There is nothing here. Do not go and look at how much nothing.'\n\nThe town you are in is not on the map. That explains the deliveries.", "maquina"]],
	"mesa_mapa": [["The planning table", "Red arrows go round the plant and meet back at the canteen.\n\nIn pencil: 'Phase 1: deny. Phase 2: lunch. Phase 3: there is no phase 3, who told you about phase 3?'", "mano"]],
	"cartel_agotado": [["SOLD OUT", "What was sold: not stated.\nWhen: before you.\nMore coming: yes, always.", "rojo"]],
	"cartel_almuerzo": [["CLOSED FOR LUNCH", "Lunch: 9:00 to 17:00.\nWe open at 17:00.\nWe close at 17:00.", "rojo"]],
	"foto_familia": [["Family photo", "Everyone is serious, because the photographer asked for a smile and nobody had the form.\n\nOne of the uncles has been carefully cut out with nail scissors.", "mano"]],
	"racion": [["RATION CARD", "Sugar ..... [x] used\nSoap ...... [x] used\nMeat ...... [ ] valid until yesterday\nHope ...... [ ] not transferable\n\nLoss of this card must be reported with this card.", "maquina"]],
	"carnet": [["Party card", "Member since: always.\nDues: paid until 2091.\nOccupation: Deputy to the Assistant.\n\nThe photo looks like you if you do not sleep. You have not slept.", "rojo"]],
	"formulario": [["FORM 27-B: Request for a Form", "Please complete this form to obtain this form.\n\nIf you already have this form, explain in writing how you got it.\n\nDo not write below this line.\n_______________________________\nDo not write above this line.", "maquina"]],
}

const PROGRAMAS_TELE := [
	["Channel One", "A choir sings about cement. Verse 14 of 60."], ["Channel One", "Ballet. Somebody has died in the government: it is always ballet."],
	["Channel One", "'Good night, workers.' A puppet explains why you do not need a second channel."], ["Channel Two", "A man in uniform looks at you and says: 'Go back to Channel One.'"],
	["The News", "'The harvest is so big that it cannot be shown for safety reasons.'"], ["Weather", "'Tomorrow: glowing in the east. Take your pills and an umbrella.'"],
	["Chess, live", "The champion has been thinking since Tuesday. The ambulance is waiting politely."],
]
const PROGRAMAS_RADIO := [
	"'...and that was the tractor concerto, in tractor major.'", "'Attention. There is nothing to pay attention to. Attention.'", "'Exercise with us! One, two, stand in line. One, two, stay in line.'",
	"'The dead are citizens too. If one asks you for a coin, it is his coin.'", "'A listener asks: when will things get better? We answer: they already did, you missed it.'", "'It is now 15 o'clock. It will remain 15 o'clock until further notice.'",
]
const TELEFONO := [
	["Automatic voice", "You have reached the Ministry of Answers. You are number four thousand and twelve in the queue. The queue has been standing since 1974."],
	["Automatic voice", "For complaints, press one. This telephone has no buttons. Thank you for having no complaints."],
	["Automatic voice", "All our operators are deceased. They will be with you shortly."],
	["Automatic voice", "At the third signal it will be exactly the time we say it is. Beep. Beep. The third signal is out of stock."],
	["A tired voice", "Is this the bakery? No? Then do not hang up, I have waited eleven years to be put through to somebody."],
	["Automatic voice", "Your call is being recorded to improve our recordings."],
	["Automatic voice", "You have dialled the plant. Everything is normal at the plant. If your phone is glowing, that is also normal. Goodbye, and wash your hands."],
	["Breathing", "...coin? ...have you got... a coin?"],
	["Automatic voice", "To speak with a living person, please hold. Please hold. Please hold."],
]
## Lo que se dice al usar cada cosa (si hay varias, sale una al azar)
const TOCAR := {
	"tanque_kvas": ["The tap coughs. One warm drop of kvass, and a wasp with opinions."], "piano": ["You play the one song everybody knows: the one with one note."], "guitarra": ["Three chords. The third one is under review."],
	"acordeon": ["It sighs exactly like your grandmother."], "reloj_pie": ["It is ten to three. It has been ten to three since the plant."], "reloj_pared": ["The clock is right twice a day, which is above quota."],
	"balanza": ["The needle says 200 grams. There is nothing on it. That explains a lot."], "balanza_medica": ["Underweight, by order. You are asked to weigh more next quarter."], "abaco": ["You check the maths. The maths was optimistic."],
	"abaco_pie": ["Click, click. The quota is met if you do not count the last row."], "globo_terraqueo": ["You spin the world. It stops on 'Travel requires Form 27-B'."], "busto": ["The Leader looks past you, at the future. The future is a wall."],
	"sellos": ["APPROVED. DENIED. LUNCH. You try all three on your hand."], "maquina_escribir": ["The letter 'I' has been removed. There is only 'WE'."], "medidor_luz": ["It turns even with everything off. The meter also has a quota."],
	"retrato_lider": ["His eyes follow you. One of them has a small hole in it.", "Behind the portrait there is a lighter patch of wallpaper, and an older portrait."], "oso_peluche": ["You hug it. Nobody saw. The bear will not say anything."],
	"caballito": ["It rocks by itself for a while. Best not to think about it."], "subibaja": ["You need another person. You always need another person."], "espejo_pie": ["You have looked worse. You cannot remember when."],
	"espejo_bano": ["Still human. You check the teeth, just in case."], "espejo_recibidor": ["Coat, hat, face of having seen nothing. Ready to go out."], "samovar": ["Empty, but warm. How is it warm?"],
	"matrioshkas": ["Inside the doll there is a smaller doll. Inside the smallest there is a form."], "despertador": ["RRRRING! It is time to be on time."], "estufa_burzhuika": ["Somebody has been burning the Collected Works. Volume 12 gives the best heat."],
	"gondola_vacia": ["Freshly restocked with shelf."], "heladera_exhibicion_vacia": ["The light inside works perfectly. It has nothing to hide."], "poste_cola": ["You wait behind it for a moment. It feels right."],
	"ventanilla": ["'Next window, please.' There is only one window."], "tobogan": ["Too narrow for an adult with a backpack. You checked twice."], "perekladina": ["One pull-up. For the record, you write down twelve."],
	"cuna": ["Empty. The blanket is folded with great care."], "potro": ["You remember school. You remember your knee."], "pila_formularios": ["Requests, sorted by hope. The bottom ones are fossils."], "pila_formularios_alta": ["If this falls, it counts as an industrial accident. That needs a form."],
}
const NADA := ["Nothing. Somebody was here first. Somebody always is.", "Empty. The shortage is evenly distributed.", "Dust, first quality.", "Nothing useful", "Only a receipt for something that never arrived."]
const SIN_LUZ := ["Click. No electricity. The plan foresees it for spring.", "Click. Nothing. The power has been given to the neediest: nobody.", "No power here. It needs a working socket nearby."]
const TIRAR := ["It works. The last thing in the country that does.", "A sound of glory. The neighbours below salute.", "It flushes twice. Quota exceeded."]
const AJEDREZ := ["Pawn takes king. The pawns have been organising.", "You move a pawn. The other side files an appeal.", "Checkmate in 41 years.", "The king is missing. They are using a salt shaker, and it is winning."]
const SODA := ["Psssht. Warm, no syrup, one glass for the whole city. Delicious.", "It fills the glass to the line. The line is very low."]
const AGUA := ["Rusty, but wet.", "It tastes of pipe and patience.", "Cold water. A small victory of the people."]
const SOLDADA := "It does not turn off. It was never meant to turn off."
const SENTARSE := ["You sit down. Nobody asks you for your number.", "You sit. The springs have heard everything.", "A chair, and no line for it. Suspicious."]
const SELLO := ["APPROVED.", "DENIED.", "COME BACK ON TUESDAY.", "COPY OF A COPY.", "SEEN BY NOBODY."]
const USAR := {
	"jabon": "72% soap: washes clothes, hands, wounds and memories.", "fosforos": "One match out of ten lights. This one is from the other nine.",
	"medalla": "'For Patience, 3rd class.' To get the 1st class you have to wait.", "insignia": "It pricks your finger. A small tribute.",
}


static func nota(id: String, semilla: int) -> Array:
	var l: Array = NOTAS.get(id, [])
	return l[absi(semilla) % l.size()] if not l.is_empty() else []


static func al_azar(lista: Array) -> Variant:
	return lista[randi() % lista.size()]

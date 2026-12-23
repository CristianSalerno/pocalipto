extends RefCounted
## LAS CANCIONES DE LA RADIO (23/12/2026). PROVISIONALES: la música es de código (tools/propaganda/canciones.py).
## PARA CAMBIAR UNA CANCIÓN: pon el archivo nuevo (.ogg, .mp3 o .wav) en assets/audio/radio/canciones/, escribe aquí su
## nombre en "archivo", su "duracion" en segundos, y ajusta los tiempos de la letra: [segundo en que empieza, verso].
## Suena sola en las radios de casa y en todos los vehículos con radio. Para añadir otra, copia una ficha entera.
## Un verso vacío ("") quita el subtítulo (para partes sin voz). Autor y licencia, en CREDITOS.md.

const CARPETA := "res://assets/audio/radio/canciones/"

const LISTA := [
	{
		"id": "tractor", "titulo": "My Tractor Won't Start (But It's Ours)", "titulo_es": "Mi tractor no arranca (pero es nuestro)",
		"archivo": "tractor.ogg", "duracion": 62.5, "emisora": "Radio Unanimity", "provisional": true,
		"letra": [
			# Estrofa
			[3.48, "My tractor has no engine, no wheels and no seat,"],
			[6.96, "but nobody can steal it: it's in every field we eat."],
			[10.43, "They sent us a mechanic. He looked at it and cried."],
			[13.91, "They sent us a priest later. It's him we keep inside."],
			# Estribillo
			[17.39, "It won't start, it won't start! But comrade, it is ours!"],
			[20.87, "We push it to the harvest, it only takes nine hours!"],
			[24.35, "It won't start, it won't start! We love it all the same!"],
			[27.83, "It has a hundred owners and nobody to blame!"],
			# Estrofa
			[31.30, "The horse came from the ministry to pull it through the mud."],
			[34.78, "The horse is now the manager. He says he's making good."],
			[38.26, "The wheat grew through the bonnet, a chicken runs the gears,"],
			[41.74, "it's reached the highest output it's had in fifteen years."],
			# Estribillo
			[45.22, "It won't start, it won't start! But comrade, it is ours!"],
			[48.70, "We'll plough beneath the moonlight, we'll plough beneath the showers!"],
			[52.17, "It won't start, it won't start! Now everybody shove!"],
			[55.65, "You cannot fix a tractor, but you can call it love!"],
		],
	},
	{
		"id": "volvian", "titulo": "March of Those Already Coming Back", "titulo_es": "Marcha de los que ya volvían",
		"archivo": "volvian.ogg", "duracion": 76.6, "emisora": "Radio Unanimity", "provisional": true,
		"letra": [
			# Estrofa
			[4.29, "We marched off to the future with a flag and half a pie,"],
			[8.57, "and met another column that was slowly walking by."],
			[12.86, "\"How is it, dear comrades, in the bright and shining land?\""],
			[17.14, "They said \"Keep going, brothers!\" and they didn't lift a hand."],
			# Estribillo
			[21.43, "Left foot, right foot, whichever you have got!"],
			[25.71, "Forward, forward, to the very same old spot!"],
			[30.00, "They were coming back already while we were going there,"],
			[34.29, "but nobody had told us, because nobody would dare!"],
			# Estrofa
			[38.57, "The general was leading from a long, long way behind,"],
			[42.86, "with a map of where we should be, drawn by somebody blind."],
			[47.14, "We conquered every puddle, we liberated snow,"],
			[51.43, "we got a lovely medal for not asking where to go."],
			# Estribillo
			[55.71, "Left foot, right foot, whichever you have got!"],
			[60.00, "Forward, forward, to the very same old spot!"],
			[64.29, "We are coming back already, please wave and look impressed,"],
			[68.57, "and if they ask \"How was it?\" say the future needs a rest!"],
		],
	},
	{
		"id": "fila", "titulo": "Waltz of the Queue", "titulo_es": "Vals de la fila",
		"archivo": "fila.ogg", "duracion": 73.8, "emisora": "Radio Unanimity", "provisional": true,
		"letra": [
			# Estrofa
			[4.19, "I met you in the bread line,"],
			[8.37, "you were number ninety-two."],
			[12.56, "I was number ninety-seven"],
			[16.74, "and I pushed to stand by you."],
			# Estribillo
			[20.93, "Round and round the corner,"],
			[25.12, "one step more each year,"],
			[29.30, "no one knows what's selling,"],
			[33.49, "but, my darling, you are here."],
			# Estrofa
			[37.67, "We got married by the drainpipe,"],
			[41.86, "had a child beside the door."],
			[46.05, "He is number ninety-nine now,"],
			[50.23, "and he's asking what it's for."],
			# Estribillo
			[54.42, "Round and round the corner,"],
			[58.60, "till the shutter's closing down."],
			[62.79, "They ran out before we got there."],
			[66.98, "It's the finest queue in town."],
		],
	},
	{
		"id": "turno", "titulo": "Hymn to Somebody Else's Shift", "titulo_es": "Himno al turno de otro",
		"archivo": "turno.ogg", "duracion": 85.6, "emisora": "Radio Unanimity", "provisional": true,
		"letra": [
			# Estrofa
			[4.80, "O noble is the hammer, and glorious the drill,"],
			[9.60, "when held by someone other than me up on the hill."],
			[14.40, "O sacred is the whistle that calls the men at four,"],
			[19.20, "and sacred is my blanket, and sacred is my snore."],
			# Estribillo
			[24.00, "Arise, somebody else! The nation needs your hands!"],
			[28.80, "Arise, somebody else! I'm sure he understands!"],
			[33.60, "I'd give my sweat and muscle, I'd give my very all,"],
			[38.40, "but it says here it's your turn. It's written on the wall!"],
			# Estrofa
			[43.20, "My comrade does the working, I do the being proud."],
			[48.00, "He carries all the boilers, I carry on out loud."],
			[52.80, "And when they hand the medals to him who did it best,"],
			[57.60, "I'll hold it for him gladly upon my rested chest."],
			# Estribillo
			[62.40, "Arise, somebody else! The nation needs your hands!"],
			[67.20, "Arise, somebody else! I'll cheer you from the stands!"],
			[72.00, "And if you drop from labour before the job is through,"],
			[76.80, "arise again, dear comrade! They've put you down for two!"],
		],
	},
	{
		"id": "papa", "titulo": "My Potato Glows", "titulo_es": "Mi papa brilla",
		"archivo": "papa.ogg", "duracion": 68.3, "emisora": "Radio Unanimity", "provisional": true,
		"letra": [
			# Estrofa
			[3.81, "I planted one potato behind the cooling tower,"],
			[7.62, "it came up with a sun tan and seven kinds of power."],
			[11.43, "My grandma tried to peel it, it hummed a little song,"],
			[15.24, "now grandma has three elbows and says there's nothing wrong."],
			# Estribillo
			[19.05, "Hey! My potato glows! It lights up all the street!"],
			[22.86, "Hey! My potato glows! It's got the cutest feet!"],
			[26.67, "We read by it at supper, we dance by it till three,"],
			[30.48, "and if you love it, comrade, you'll glow the same as me!"],
			# Estrofa
			[34.29, "The doctor came to see it, he counted up to eight,"],
			[38.10, "then wrote \"In perfect order\" and ran out through the gate."],
			[41.90, "It voted in the village, it won by quite a lot,"],
			[45.71, "it's kinder than the last one and it doesn't steal a jot."],
			# Estribillo
			[49.52, "Hey! My potato glows! You see it from the moon!"],
			[53.33, "Hey! My potato glows! It's going to hatch in June!"],
			[57.14, "So never waste a lamp bulb, so never fear the night,"],
			[60.95, "there's nothing on the table, but goodness, it is bright!"],
		],
	},
	{
		"id": "moneda", "titulo": "One Coin (Money Belongs to Everyone)", "titulo_es": "Una moneda (el dinero es de todos)",
		"archivo": "moneda.ogg", "duracion": 71.6, "emisora": "Radio Unanimity", "provisional": true,
		"letra": [
			# Estrofa
			[4.00, "Good evening to you, comrade, don't run, I've got no knees."],
			[8.00, "I'm not a common beggar, I'm the owner, if you please."],
			[12.00, "That jingle in your trousers, I heard it from the grave:"],
			[16.00, "it's yours and mine and everyone's, so kindly don't be brave."],
			# Estribillo
			[20.00, "One coin! One coin! Money belongs to all!"],
			[24.00, "One coin! One coin! We're waiting in the hall!"],
			[28.00, "You've two and I have none, friend, the sum is quickly done,"],
			[32.00, "so share it with the people! (The people is just one.)"],
			# Estrofa
			[36.00, "You threw it in the gutter, we jumped on it in pairs,"],
			[40.00, "now Boris has my shoulder and I have one of theirs."],
			[44.00, "We fought for it as brothers, we bit it as a team,"],
			[48.00, "it's everybody's money, so everybody scream!"],
			# Estribillo
			[52.00, "One coin! One coin! Money belongs to all!"],
			[56.00, "One coin! One coin! We'll follow till you fall!"],
			[60.00, "And when you've nothing left, friend, no wallet and no shoe,"],
			[64.00, "get up and join the chorus! They'll all be asking you!"],
		],
	},
]

extends Node
## INTERRUPTORES DE LA FÍSICA NUEVA (rama experimento/fisicas).
## Está siempre cargado (autoload "Fisica", ver project.godot).
## Cada mejora se puede encender y apagar por separado desde el menú de desarrollo (F9),
## y la tecla U las enciende o apaga TODAS a la vez, para comparar con la física de antes.
##   - "auto":     agarre de ruedas, derrapes, inercia, peso de la carrocería y choques que rebotan.
##   - "bici":     modelo de bicicleta: se inclina según la curva, pedaladas y roces que deslizan.
##   - "jugador":  el personaje tarda un poco en arrancar y frenar (tiene peso) y se inclina.
##   - "objetos":  barriles y montones de neumáticos se empujan, ruedan y se caen.
##   - "camara":   la cámara tiembla con los golpes, se abre con la velocidad y se nota el impacto.
##   - "sonido":   motor, neumáticos, viento, golpes, bici y pasos.
##   - "efectos":  chispas, polvo y marcas de frenada en el suelo.
##   - "suavizado": en pantallas de 120 Hz, el personaje y los vehículos se dibujan entre dos pasos
##                  de física (si no, avanzan a tirones y parece que vibran).
##   - "subir_bajar": subir y bajar del coche y la bici con animación; en marcha frena antes de
##                  bajar, y con E dos veces te tiras rodando (ver scripts/3d/subir_bajar.gd).
##   - "ciclista": en la bici, el cuerpo entero acompaña: brazos con el manillar, tronco que se
##                  balancea al pedalear y se mete en la curva, cabeza que mira hacia donde doblas,
##                  y un pie al suelo al pararse (ver postura_bici en scripts/3d/jugador_3d.gd).
##   - "zombis_grupo": los infectados se apartan unos de otros en vez de amontonarse en un mismo
##                  punto, y al rodearte se reparten a tu alrededor (ver _apartarse en enemigo_3d.gd).
##   - "zombis_andar": andar de infectado: corta las esquinas del camino en curva, gira poco a poco,
##                  se tambalea de lado y cada uno lleva su ritmo, con tirones a cada paso.
##   - "agua":     (rama experimento/agua) el agua tiene profundidad: puedes meterte hasta el pecho,
##                  los infectados no entran, y sales mojado (ver scripts/3d/agua.gd). Apagado:
##                  el agua es un muro, como antes.
##   - "pasos":    andar, correr y agacharse más lentos, y los pies pisan de verdad: el pie apoyado se
##                  queda quieto en el suelo (ver scripts/3d/zancada.gd). Apagado: velocidades y piernas
##                  de antes (flotaba un poco). También vale para supervivientes, el otro jugador e infectados.
##   - "andar_natural": personas (no infectados): pisan con los pies más juntos, la cadera acompaña, la
##                  espalda va suelta y los brazos se balancean como péndulos; en primera persona las
##                  manos asoman apenas al andar (zancada.gd, postura_natural.gd y manos_andando.gd).
##   - "brazos_peso": primera persona: los brazos tienen peso (balanceo al andar, atraso al girar,
##                  vaivén al arrancar y frenar). Ver scripts/3d/peso_brazos.gd.
##   - "bici_suelo": la bici sabe qué pisa: en asfalto, vereda o piso de casa casi no tiembla y suena
##                  un siseo suave; en pasto, tierra o grava traquetea como siempre y cruje, con alguna
##                  piedrita suelta de vez en cuando. También deja subirse desde cualquier lado.
##   - "luz_borde": filo de luz suave en gente, infectados y animales, del color del cielo, el sol, la
##                  luna o la lámpara que tengan detrás; y con el sol bajo, más luz a través de hojas,
##                  pasto y telas (ver shaders/borde.gdshaderinc y scripts/3d/aire.gd).
##   - "agua_entra": el mar se mete en la tierra: una ría, un canal que parte una ciudad en dos (con el puente
##                  volado) y lagunas (scripts/3d/mar/costa.gd). Cambia el mapa: hace falta empezar de nuevo.
##   - "agua_blender": el agua nueva: olas horneadas en Blender, luz en el fondo y ondas vivas
##                  (shaders/agua_blender.gdshader). Apagado: el agua de antes (shaders/agua.gdshader).
##   - "reflejo_agua": el agua refleja las nubes y lo que hay en la orilla (shaders/agua.gdshader).
##   - "personajes_rasgos": lo que eliges en tu personaje te da ventajas y desventajas de verdad
##     (datos/personajes/rasgos.gd)
##   - "inventario_nuevo": la ventana de inventario con el personaje en vivo, pestañas y ranuras (scripts/hud/inventario/);
##      apagado vuelve la ventana vieja. La ropa propia solo se vuelve prenda si estaba encendido al empezar.
##   - "personajes_nuevos": los personajes nuevos (seis cuerpos, caras y piezas; ver
##                  scripts/3d/personajes/personajes.gd). Apagado: los de siempre.
##   - "infectados_trepan": cuando conduces, los infectados que te alcanzan se cuelgan del coche (dos
##                  como mucho): uno en el capó, golpeando el parabrisas, y otro en un costado o detrás.
##                  Aguantan unos segundos; un frenazo, una curva cerrada o un choque los tira
##                  (ver "trepar a los coches" en scripts/3d/enemigo_3d.gd).
##   - "atropellos": chocar a un infectado con cualquier vehículo: despacio solo lo empuja, más fuerte lo
##                  tira al suelo y a buena velocidad sale despedido y muere. Cuenta el peso del vehículo,
##                  que pierde algo de velocidad. Con sonido de cuerpo y chapa, sangre y polvo.
##                  Apagado: el golpe de antes (ver scripts/3d/vehiculos/atropello.gd).
##   - "trepados_sueltan": a los colgados los suelta un frenazo o sacudir el volante a los lados, y se
##                  quedan por fuera de la chapa y el cristal mientras esa ventana no esté rota.
##   - "arboles_nuevos": todos los troncos con corteza (textura y relieve), troncos hechos por código
##                  más redondos y torcidos, troncos caídos grandes, árboles viejos, ramas grandes en el
##                  suelo y bosquecitos tan cerrados que casi no se pasa (ver scripts/3d/corteza.gd).
##   - "sigilo_*": sigilo y escondites (ver scripts/3d/sigilo.gd): medidor de sospecha, cobertura con
##                  tres rayos, luz y oscuridad, arbustos y quedarse quieto, aviso en cadena y el ojo.
##   - "infectados_podridos": infectados con heridas, ropa rota, ojos que brillan de noche y cada uno con su
##                  forma de moverse (ver zombificar.gd, ojos_brillantes.gd y marcha_infectado.gd).
##   - "moto_nueva": la moto dobla acostándose, el que maneja va pegado a ella y con gas + espacio hace
##                  caballito (fisica_vehiculo.gd y pose_sentado.gd).
##   - "gestos_clip": movimientos de la Universal Animation Library donde solo había una postura quieta o un gesto
##                  suelto: golpes recibidos, muertes, levantarse, zarpazos, trabajar, talar... (gestos_clip.gd).
##   - "zombis_astutos" y "astucia_...": emboscadas, rodeo, agarrones, ladrones y perderlos de vista
##                  (scripts/modulos/astucia.gd, PLAN_ZOMBIES.md).
##   - "mojado_pesa": la ropa y la mochila mojadas pesan (cada prenda lo suyo), cansan y enfrían; la pólvora húmeda
##                  falla a veces y el fuego seca. Apagado: mojado como antes (scripts/modulos/empapado.gd).
##   - "aldeas_azar": las aldeas (datos/aldeas.gd) salen solo en algunas partidas. Apagado: siempre (para probarlas).
##   - "destruccion": los edificios se rompen (scripts/modulos/destruccion.gd). Apagado: los explosivos solo hacen daño.
##   - "habilidades": mejorás en lo que hacés, engordás al comer y hay ayudas de un rato (datos/habilidades.gd).
##   - "voz":      online: voz por cercanía y en las llamadas del celular (scripts/red/red_voz.gd). El micrófono
##                  además se enciende aparte, en Options > Sound.
##   - Armas (26/12/2026, ver scripts/3d/armas/):
##       "balas_infinitas": el cargador se gasta y hay que recargar, pero siempre hay repuesto y nada se atasca.
##                  Apagado: vuelven los cargadores y las balas de la mochila.
##       "recargas_estilo": una de cada tres recargas sale con estilo: girarla, lanzarla... (datos/armas_estilo.gd).
##       "heridas_bala": cabeza, cuerpo y piernas de verdad (heridas.gd), sacudidas, renguera y caídas por tiro.
##       "efectos_tiro": fogonazo por arma, vainas que ruedan y quedan, impactos según el material.
##       "ruido_tiro": el tiro los lleva al LUGAR del ruido, según distancia, paredes y ráfagas (ruido_tiro.gd).
##       "golpes_vista": el cabezazo de la cámara al pegar y al recibir, y el arco rojo que dice de dónde vino.
##       "marca_mira": la marca al acertar (blanca al cuerpo, amarilla a la cabeza, roja al matar).
##   - Mundo soviético (23/12/2026, ver PLAN_MUNDO.md): "casas_nuevas", "tiendas", "animales", "mascotas",
##                  "frio", "propaganda", "limosna", "vicios", "mar", "planta", "campana" y "cerros"; cada una vive en
##                  scripts/modulos/ y sin ella el juego queda como antes.
##   - "vehiculos_reales": la versión nueva de los vehículos de cuatro ruedas (VR-01). Es el interruptor general; cada
##                  parte tiene el suyo: "vr_peso" (cubiertas, tracción, caja: peso_vehiculo.gd), "vr_suspension"
##                  (la carrocería se mueve sobre las ruedas), "vr_ruedas" (cubiertas y llantas con dibujo),
##                  "vr_opticas" (faros y luces de atrás) "vr_sonido" (motores nuevos)
##                  y "vr_remolque" (cuerda, ganchos y tráiler: remolque_vehiculo.gd). Apagado: los de antes.
##   - Lluvia (30/12/2026): "lluvia_vidrio" (gotas, chorros y limpiaparabrisas; scripts/3d/vehiculos/lluvia_vidrio.gd) y
##                  "lluvia_mundo" (charcos con anillos, plantas mojadas, goteo bajo las copas; scripts/3d/lluvia_mundo.gd).
##   - "traje_nuclear": para entrar a la planta hacen falta las siete piezas del traje (datos/traje_nuclear.gd).
##                  Apagado: se entra con lo puesto, como antes.

signal cambiada(clave: String, valor: bool)

const NOMBRES := {
	"vehiculos_reales": "Vehicles: NEW handling, suspension, wheels, lights and sound (everything)",
	"vr_peso": "Vehicles new: weight, tyre grip, front/rear/4x4 drive, gearbox",
	"vr_suspension": "Vehicles new: suspension that moves on every wheel",
	"vr_ruedas": "Vehicles new: tyre tread, rims and spinning wheels",
	"vr_opticas": "Vehicles new: headlamps, tail lights and glow",
	"vr_sonido": "Vehicles new: engine, gearbox and rolling sounds",
	"vr_remolque": "Vehicles new: tow rope, hitches and boat trailer",
	"armas_vivas": "Weapons: new handling, real reloads, aim down sights (right mouse)",
	"luz_borde": "Rim light: soft edge on characters and animals, sunlight through leaves",
	"reflejo_agua": "Water: reflects clouds and the shore",
	"agua_blender": "Water: new look (Blender waves, light on the bottom, live ripples)",
	"agua_entra": "Water: the sea comes inland (split city, blown bridge, lakes) (needs restart)",
	"auto": "Car: grip, drift, weight and crashes",
	"bici": "Bike: lean, pedal strokes and scrapes",
	"jugador": "Player: inertia and weight when moving",
	"objetos": "Pushable objects (barrels, tyres)",
	"choques_suaves": "Collisions: slide along things instead of stopping dead (bike and cars)",
	"muebles_pasar": "Loose furniture: step over a chair that jams your way",
	"camara": "Camera: shake, speed and impacts",
	"sonido": "Engine, wheel, crash and footstep sounds",
	"efectos": "Sparks, dust and skid marks",
	"suavizado": "Smooth motion (removes the 120 Hz judder)",
	"subir_bajar": "Animated get in/out (brakes first; E twice: bail out)",
	"ciclista": "Rider body: steers, sways and leans on the bike",
	"agua": "Water: wade in, depth, getting wet (zombies stay out)",
	"zombis_grupo": "Infected keep apart (no piling up)",
	"zombis_rodean": "Infected: step around what blocks them (no getting stuck)",
	"zombis_andar": "Infected walk: curves, sway and own pace",
	"pasos": "Footsteps: slower walk/run/crouch, feet don't slide",
	"andar_suave": "Smooth walk: less head and back bounce on each step",
	"andar_natural": "Natural walk: feet closer, relaxed back, arms swing like a pendulum (also first person)",
	"vehiculos_suaves": "Vehicles: camera pulls back with speed, gentler acceleration",
	"pasto_tupido": "Thick grass: much denser and taller in patches (needs restart)",
	"cielo_noche_ff": "Night sky from Freedom Fleet: big moon, stars, moonlit clouds",
	"paredes_fantasma": "Walls: only the ones really between camera and player, see-through (20%) instead of lowered",
	"sigilo_sospecha": "Stealth: infected notice you little by little (? then !)",
	"sigilo_cobertura": "Stealth: cover (trunks, cars, low walls hide part of you)",
	"sigilo_luz": "Stealth: light and dark (flashlight, lamps, night)",
	"sigilo_escondites": "Stealth: bushes and standing still hide you",
	"sigilo_cadena": "Stealth: growl warns others, max 5 chasing, search",
	"sigilo_ojo": "Stealth: eye on screen (how visible you are)",
	"camara_fantasma": "Camera: hidden things stay 10% visible (ghost)",
	"vehiculos_fantasma": "Camera: trucks, vans and buses fade when they hide you",
	"bunker_fundido": "Bunker: short fade to black when going down or up",
	"brazos_peso": "First person: arms with weight (sway, lag, bob)",
	"bici_suelo": "Bike: shake and sound depend on the ground",
	"plantas_se_apartan": "Ferns, bushes and flowers bend away when you walk through",
	"arboles_nuevos": "Trees: bark texture, more detail, fallen logs, dense groves",
	"inventario_nuevo": "Inventory: new window with your live character, tabs and gear slots (off: old one)",
	"personajes_nuevos": "New characters: six bodies, faces, hair and clothes (off: old ones)",
	"personajes_rasgos": "Character perks: what you wear and look like changes your numbers",
	"infectados_trepan": "Infected climb onto your car (max 2); braking throws them off",
	"atropellos": "Hitting infected with any vehicle: push, knock down or kill (weight, sound, blood)",
	"trepados_sueltan": "Climbers: swerving or braking shakes them off; they stay outside the glass",
	"casas_nuevas": "World: new houses and Soviet blocks, 1 and 2 floors (needs restart)",
	"tiendas": "World: shops, pharmacies and supermarkets (needs restart)",
	"animales": "Animals: farm, wild and infected ones",
	"mascotas": "Pets: dog and parrot that stay with you",
	"frio": "Cold: snow zones, snowfall, warmth and winter clothes",
	"propaganda": "Propaganda: posters, loudspeakers and radio",
	"limosna": "Infected beg for spare change; coins distract them",
	"gente_online": "Online: survivors, their shelters and rival groups (host decides, needs restart)",
	"bicis_online": "Online: bikes are shared (ride, park, light, battery)",
	"botin": "Loot: searchable bodies and finds along the road",
	"vicios": "Smoke, vodka and slav squat",
	"caminos_secos": "Roads and places: lakes stay away from them (needs restart)",
	"calles_nuevas": "Roads: mountains, winding roads, tunnels, dirt roads and footpaths (new game, needs restart)",
	"mundo_lleno": "Full world: big cities, more towns, farms, roadside stops and things lying around (new game, needs restart)",
	"mar": "Sea, river and docks; the world ends in water (needs restart)",
	"radiacion_baja": "After winning: radiation fades over three days",
	"frenos": "Vehicles: worn brakes",
	"fuga": "Vehicles: fuel leaks and puddles that burn",
	"cadena": "Bikes: the chain can come off",
	"empujar": "Vehicles: push a dead one (better between two)",
	"planta": "The ruined nuclear plant: how the game is won (needs restart)",
	"traje_nuclear": "The Plant only admits the complete seven-piece suit",
	"campana": "Wins unlock five-year-plan difficulties",
	"ventanas_entrar": "Windows: break, open, clear and climb in (noise, random cuts)",
	"agua_casas": "Water at home: sinks, baths, pools and the bucket that puts out fires",
	"fachadas": "Buildings: iron doors, shutters, window bars, ivy, soot and graffiti (needs restart)",
	"lugares": "New places: Kremlin, metro, prison, sanatorium, fair and more (needs restart)",
	"cerros": "Hills: S-shaped road, town letters, antennas and a mine inside (needs restart)",
	"techos": "Rooftops and attics: outside stairs, ladders, hatches (needs restart)",
	"voz": "Online: voice chat (nearby and phone calls)",
	"balas_infinitas": "Endless spare ammo (still reload)",
	"recargas_estilo": "Stylish reloads: spins, tosses and tricks, 1 in 3",
	"heridas_bala": "Bullets: real head, body and leg hits",
	"efectos_tiro": "Gunfire: new flashes, casings and impacts",
	"ruido_tiro": "Gunfire: the infected go to where it sounded",
	"golpes_vista": "Melee: camera kick, and red arcs showing where a hit came from",
	"marca_mira": "Hit marker (white hit, yellow head, red kill)",
	"infectados_podridos": "Infected: rotten skin, torn clothes, eyes that glow at night, broken walks (look: new ones only)",
	"moto_nueva": "Motorbikes: lean steering, rider pose and wheelie (gas + space)",
	"cargar": "Carry people and infected over the shoulder (tap Q)",
	"heridos": "Survivors can fall wounded instead of dying",
	"habilidades": "Skills: you get better at what you do, get fat, and vodka helps for a while",
	"gestos_clip": "Animations: hits, deaths, getting up, working, chopping, swimming (new motion clips)",
	"zombis_astutos": "Smart zombies: ALL the smart zombie tricks below (off = as before)",
	"astucia_emboscada": "Smart zombies: hide and jump at you, play dead",
	"astucia_rodeo": "Smart zombies: surround you instead of queueing",
	"astucia_abrazo": "Smart zombies: grab you from behind",
	"astucia_pierna": "Smart zombies: hang from your leg",
	"astucia_robo": "Smart zombies: steal your weapon",
	"astucia_perder": "Smart zombies: easier to lose them (they forget sooner)",
	"mojado_pesa": "Water: wet clothes weigh, tire and chill you, damp ammo clicks, fire dries",
	"lluvia_vidrio": "Rain on car windows: drops, streaks and windscreen wipers",
	"lluvia_mundo": "Rain on the world: puddles, ripples, wet plants, dripping trees",
	"aldeas_azar": "World: villages appear by chance (off: always there; new game)",
	"destruccion": "Destruction: every building breaks (rockets, dynamite, car crashes)",
	"legendarios": "World: legendary items on the high hills (new game)",
}

var activas := {
	"armas_vivas": true,
	"luz_borde": true, "reflejo_agua": true, "agua_blender": true, "agua_entra": true,
	"techos": true, "fachadas": true, "lugares": true,
	"auto": true, "bici": true, "jugador": true, "objetos": true, "muebles_pasar": true, "choques_suaves": true,
	"camara": true, "sonido": true, "efectos": true, "suavizado": true, "subir_bajar": true,
	"ciclista": true, "agua": true, "zombis_grupo": true, "zombis_rodean": true, "zombis_andar": true, "pasos": true, "andar_suave": true, "andar_natural": true, "paredes_fantasma": true, "pasto_tupido": true, "vehiculos_suaves": true, "cielo_noche_ff": true,
	"sigilo_sospecha": true, "sigilo_cobertura": true, "sigilo_luz": true, "sigilo_escondites": true,
	"sigilo_cadena": true, "sigilo_ojo": true, "camara_fantasma": true, "vehiculos_fantasma": true, "bunker_fundido": true, "brazos_peso": true,
	"bici_suelo": true,
	"plantas_se_apartan": true,
	"arboles_nuevos": true,
	"infectados_trepan": true,
	"atropellos": true,
	"trepados_sueltan": true,
	"balas_infinitas": true, "recargas_estilo": true, "heridas_bala": true, "efectos_tiro": true, "ruido_tiro": true, "marca_mira": true, "golpes_vista": true,
	"infectados_podridos": true,
	"ventanas_entrar": true, "agua_casas": true,
	"casas_nuevas": true, "tiendas": true, "animales": true, "mascotas": true, "frio": true, "propaganda": true, "limosna": true, "vicios": true, "mar": true, "caminos_secos": true, "calles_nuevas": true, "mundo_lleno": true, "planta": true, "traje_nuclear": true, "campana": true, "cerros": true, "radiacion_baja": true,
	"frenos": true, "fuga": true, "cadena": true, "empujar": true,
	"botin": true, "gente_online": true, "bicis_online": true,
	"voz": true,
	"inventario_nuevo": true,
	"personajes_nuevos": true,
	"personajes_rasgos": true,
	"moto_nueva": true,
	"gestos_clip": true,
	"vehiculos_reales": true, "vr_peso": true, "vr_suspension": true, "vr_ruedas": true, "vr_opticas": true, "vr_sonido": true, "vr_remolque": true,
	"zombis_astutos": true,
	"astucia_emboscada": true,
	"astucia_rodeo": true,
	"astucia_abrazo": true,
	"astucia_pierna": true,
	"astucia_robo": true,
	"astucia_perder": true,
	"cargar": true, "heridos": true,
	"mojado_pesa": true,
	"lluvia_vidrio": true, "lluvia_mundo": true,
	"aldeas_azar": true,
	"destruccion": true,
	"habilidades": true,
	"legendarios": true,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("POCALIPTO_FISICA_VIEJA") != "":
		poner_todas(false)


## ¿Está encendida esta mejora?
func on(clave: String) -> bool:
	return activas.get(clave, false)


func poner(clave: String, valor: bool) -> void:
	if activas.get(clave) == valor:
		return
	activas[clave] = valor
	cambiada.emit(clave, valor)


func alternar(clave: String) -> void:
	poner(clave, not on(clave))


func todas_encendidas() -> bool:
	for k in activas:
		if not activas[k]:
			return false
	return true


func poner_todas(valor: bool) -> void:
	for k in activas.keys():
		poner(k, valor)


## U: todo nuevo o todo como antes.
func alternar_todas() -> bool:
	var nuevo := not todas_encendidas()
	poner_todas(nuevo)
	return nuevo


## Interruptor "vehiculos_suaves": el empuje va a la mitad al salir y vuelve a ser el de siempre
## cerca del tope (x = velocidad / tope). Así tarda unas dos veces más en llegar arriba, pero la
## velocidad máxima no cambia (el aire frena igual que antes justo donde se equilibra).
func suavidad_arranque(x: float) -> float:
	if not on("vehiculos_suaves"):
		return 1.0
	return lerpf(0.5, 1.0, pow(clampf(x, 0.0, 1.0), 4.0))

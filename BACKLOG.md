# Backlog de Pocalipto

Juego 2D de supervivencia con vista cenital (estilo Postal). El jugador sobrevive día a día en un mundo postapocalíptico: explora casas a oscuras con un halo de luz, recoge materiales, construye barricadas, fabrica armas y cultiva comida.

**Cómo se usa este archivo**
- Las tareas se hacen **en orden**, de arriba abajo, salvo que una esté marcada como bloqueada.
- Estados: `[ ]` pendiente · `[~]` en curso · `[x]` hecha · `[!]` bloqueada (necesita a Conie)
- Cada tarea hecha se anota en `DIARIO.md` con la fecha, qué se hizo y cómo probarla.
- Conie puede añadir, quitar o reordenar tareas cuando quiera. Para eso basta con editar este archivo.

---

## Fase 1 · Prototipo núcleo
- [x] P1-01 Proyecto de Godot 4.7, escena principal y mapa de una casa definido con texto
- [x] P1-02 Movimiento WASD, el personaje mira hacia el ratón y la cámara lo sigue
- [x] P1-03 Noche oscura con halo de luz que no atraviesa paredes
- [x] P1-04 Objetos recogibles (madera, clavos, lata, agua) e inventario en el HUD
- [x] P1-05 Niebla de memoria: las zonas ya vistas quedan visibles en tono tenue al alejarse
- [x] P1-06 Puertas que se abren y cierran con la tecla E (bloquean el paso y la luz cuando están cerradas)
- [x] P1-06b Ventana de inventario: se abre y se cierra con Tab (o I) y muestra cada objeto con su icono y cantidad (iconos provisionales de pixel art)
- [x] P1-07 Recoger con la tecla E en vez de al pasar por encima, con un aviso "E: recoger X"
- [x] P1-08 Muebles con botín: armarios y cajones que se registran con E y dan objetos aleatorios
- [x] P1-09 Reorganizar el código: escenas `.tscn` separadas para jugador, objeto y pared, y datos de objetos en un archivo aparte

## Fase 2.5 · Paso a 3D (decidido por Conie: cámara inclinada en 3D)
- [x] 3D-01 Mundo 3D a partir del mismo mapa de texto: suelo, paredes con altura, puertas, muebles, objetos y decoración, con cámara inclinada que sigue al jugador
- [x] 3D-02 Jugador 3D: muñeco low-poly animado, andar, correr, agacharse, rodar y mirar hacia el ratón
- [x] 3D-03 Luz 3D: linterna con sombras reales y ciclo día/noche (sol, luna, niebla, desenfoque de lejos)
- [x] 3D-04 Interacción en 3D con E (puertas que giran, recoger, registrar muebles) e interfaz (barras, reloj, inventario)
- [x] 3D-05 Las paredes que tapan al jugador se bajan para poder verlo
- [!] 3D-06 Niebla de memoria en 3D (las zonas no vistas quedan oscuras)
- [x] 3D-07 Hacer del 3D la escena principal y guardar la versión 2D en `_a_borrar/`
- [x] 3D-08 Jugar solo con teclado: el personaje mira hacia donde camina (sin ratón); inventario y zoom con teclas (pedido por Conie)
- [x] 3D-09 Personaje más realista: figura redondeada con rodillas y codos, capucha, mochila con saco y mejor animación (pedido por Conie)
- [x] 3D-10 Mapa más real: paredes finas (yeso dentro, ladrillo fuera), zócalos, texturas de más calidad, muebles nuevos (mesa, sillas, cama, sofá, estantería, alfombras) y exterior con hierba 3D, valla, carretera, cubos, barriles y farola (pedido por Conie)
- [x] 3D-11 Saltar vallas: con Espacio junto a una valla, el personaje la salta (pedido por Conie)
- [x] 3D-12 Día y noche más visibles: cielo que cambia de color, sol y luna, estrellas, y elegir a qué hora empieza la partida (pedido por Conie)

## Fase 2 · Bucle de supervivencia
- [x] P2-01 Reloj de juego y ciclo día/noche (la oscuridad cambia de forma gradual), con contador "Día N"
- [x] P2-02 Barras de salud, hambre y sed que bajan con el tiempo
- [x] P2-03 Consumir objetos desde el inventario (comer la lata, beber agua)
- [x] P2-04 Ampliar la ventana de inventario (P1-06b) con huecos limitados y peso máximo
- [x] P2-04b Mejorar al personaje: sprite de pixel art con animación al caminar, correr (Shift) con barra de energía, andar agachado y en silencio (Ctrl) y movimiento más suave (pedido por Conie)
- [x] P2-04c Más movilidad: rodar/esquivar con Espacio (gasta energía), giro suave, animación de caminar más fluida y polvo al correr (pedido por Conie)
- [x] P2-04d Más gráficos: texturas de pixel art para suelo, paredes, hierba y camino; puerta, muebles y objetos dibujados; decoración exterior (pedido por Conie)
- [x] P2-05 Primer enemigo: un infectado que deambula y persigue al jugador si lo ve u oye
- [x] P2-06 Combate cuerpo a cuerpo básico (golpe con la tecla F, sin ratón) y muerte del jugador → pantalla de "Has sobrevivido N días"
- [x] P2-06b Vehículo: un coche que funciona; con E te subes y te bajas, y se conduce con WASD (pedido por Conie)
- [x] P2-06c Mapa distinto en cada partida: casas, habitaciones, calles y decoración generadas al azar al empezar (pedido por Conie)
- [x] P2-06d Menú principal (nueva partida, opciones, créditos, salir) y menú de pausa con Esc (pedido por Conie; adelanta la P5-05)
- [x] T-01 Usar lo útil de `stack-para-compartir.md`: física Jolt, fuente Chakra Petch (OFL), hierba con `visibility_range` y archivo de créditos y licencias
- [x] P2-07 Oleadas nocturnas: de noche aparecen más enemigos que se dirigen al refugio
- [x] P2-08 Guardar y cargar partida

## Fase 3 · Construcción y crafteo
- [x] P3-01 Modo construcción (tecla B) con cuadrícula y vista previa de dónde se coloca
- [x] P3-02 Barricadas de madera en puertas y ventanas (cuestan madera + clavos)
- [x] P3-03 Los enemigos golpean las barricadas, que pierden vida y se pueden reparar
- [x] P3-04 Sistema de recetas definido en datos (fácil añadir nuevas)
- [x] P3-05 Mesa de trabajo: algunas recetas solo se fabrican junto a ella
- [x] P3-06 Desmontar muebles para obtener materiales
- [x] P3-07 Ventanas en las casas: se ven a través, los infectados las rompen y se pueden tapiar con una barricada (pedido por Conie)
- [x] P3-08 Cámara en primera persona: tecla V para cambiar de vista, todo con teclado (pedido por Conie)
- [x] P3-09 Techos en las casas (se esconden desde arriba al entrar; en primera persona se ve el techo) (pedido por Conie)
- [x] P3-10 Clima que va cambiando: despejado, nublado, niebla, lluvia y tormenta (pedido por Conie)
- [x] P3-11 Arreglos: la lluvia atraviesa los techos y las puertas no llegan hasta arriba (pedido por Conie)
- [x] P3-12 Luces en las habitaciones con interruptor en la pared, y fabricar más a mano (tecla G) (pedido por Conie)
- [x] P3-13 Personaje nuevo según el diseño de Conie (en 3D) y brazos en primera persona (pedido por Conie)
- [x] P3-14 Meter en el juego el personaje hecho en Blender, con su esqueleto y animaciones (pedido por Conie)
- [x] P3-15 Texto de inicio: "Hoy es el día 1 desde que el mundo se fue a la mierda" (y el día que toque al cargar) (pedido por Conie)
- [x] P3-16 Móvil viejo tipo Nokia (tecla M): mirar la hora, el día y la batería (pedido por Conie)
- [x] P3-17 Radio en la casa: con E se escuchan noticias (en texto) que dan pistas de que hay más gente viva (pedido por Conie)
- [x] P3-18 Blindar el coche con tablas y chapas, estilo Mad Max: más vida y empuja a los infectados (pedido por Conie)
- [x] P3-19 Gráficos: mejorar la iluminación (niebla con volumen, luz rebotada, colores de cine) y quitar lo "cuadrado" (bordes redondeados en todo) (pedido por Conie)
- [x] P3-20 Primera persona dentro del coche, con volante y salpicadero (pedido por Conie)
- [x] P3-21 Brazos más reales en primera persona: codos doblados, manos con dedos, balanceo al andar (pedido por Conie)
- [x] P3-22 Pantalla completa con F11 / Cmd+Ctrl+F y la imagen se adapta al tamaño de la pantalla (pedido por Conie)

## Fase 3C · Pulir lo que se ve y se toca (pedido por Conie, 12/12)
- [x] P3-23 Primera persona: la pistola se coge siempre con las dos manos
- [x] P3-24 Primera persona sin nada en las manos: no se ven manos flotando. Objetos para llevar en la mano: pistola (tecla 1) y linterna (tecla L, con su cono de luz); las manos solo se ven si llevas algo (o al dar un puñetazo)
- [x] P3-25 Móvil en primera persona: la mano lo saca con una animación y se ve el móvil cogido en la mano
- [x] P3-26 Inventario con el personaje dibujado: se ve si está herido (sangre, vendas, cojera) y el estado de cada cosa
- [x] P3-27 HUD nuevo y más bonito: barra horizontal abajo con salud, hambre, sed y energía, y un reloj con el día y el clima
- [x] P3-28 Coches más reales: 5 o 6 modelos distintos (de los 80 a 2026), se abollan y se rompen (cristales, humo, ruedas), y algunos están averiados y hay que repararlos
- [x] P3-29 Talar árboles (dan madera)
- [x] P3-30 Mapa enorme (unos 10 × 10 km) con bosques y otros biomas (campos, pueblo, lago, carretera...), que se va creando a trozos alrededor del jugador
- [x] P3-31 Mapa enorme (segunda parte): infectados y supervivientes por el campo, más pueblos y casas en las que se pueda entrar (gasolinera, granja...), y un mapa (tecla) para no perderse
- [x] P3-32 Viñetas de cómic: la primera vez que descubres un sitio sale su página de cómic, viñeta a viñeta (pedido por Conie)
- [x] P3-33 La fábrica ("Riverdale Factory") en el bosque, al oeste del barrio, con infectados dentro (pedido por Conie)
- [x] P3-34 Intro: la partida empieza en bici eléctrica por un sendero del bosque; la batería se agota justo al llegar a la fábrica (pedido por Conie)
- [x] P3-35 Tutorial paso a paso después de la viñeta de la fábrica (pedido por Conie)
- [x] P3-36 Vídeo promocional vertical (reel) con imágenes del juego (pedido por Conie) → `_promo/reel_promo.mp4`
- [x] P3-38 Manos más naturales en primera persona: dedos que rodean de verdad la pistola, la linterna y el móvil (pedido por Conie)
- [x] P3-40 Menú de depuración (F2): materiales infinitos, todos los objetos, inmortal y teletransporte (pedido por Conie)
- [x] P3-41 HUD nuevo con las imágenes de ChatGPT: barra de metal, iconos, minimapa con brújula y mapa en papel viejo (pedido por Conie)
- [x] P3-42 Que los infectados también rompan lo que construyes fuera del barrio (ahora solo chocan)
- [x] P3-43 Más construcciones (chapa, puerta, pinchos, suelo, techo, hoguera, cama), pala y búnker subterráneo (pedido por Conie)
- [x] P3-44 Jugar con el mando de PS5 (DualSense): mover, botones, menús, conversaciones y vibración (pedido por Conie)
- [x] P3-45 La pala en la mano (tecla 2): se ve desde arriba y en primera persona, golpea más fuerte y se usa al cavar (pedido por Conie)
- [x] P3-46 Construcciones mejores, cemento y hormigón, modo libre desde arriba (tecla O) y planos de búnker que se construyen de golpe (pedido por Conie)
- [x] P3-47 Lluvia ácida, radiación con medidor Geiger, zonas radiactivas y monstruos radiactivos (pedido por Conie)
- [x] P3-48 Vídeo promo v3, mejor que el anterior, con lo nuevo (pedido por Conie)
- [x] P3-49 Mirar libre con el ratón en primera persona (arriba, abajo y a los lados) (pedido por Conie)
- [x] P3-50 Viñeta de la fábrica entera y en inglés; trackpad del Mac en primera persona (pedido por Conie)
- [x] P3-51 Supervivientes como Guido (mujeres y hombres), refugios propios que construyen ellos, robarles, y aliados que construyen (pedido por Conie)
- [x] P3-52 HUD minimalista (barra de abajo, minimapa, reloj, mapa J) e instalables para Mac y Windows (pedido por Conie)
- [x] P3-53 Casas a escala de los personajes: techos altos, puertas y ventanas más altas, cámara a la altura de los ojos (pedido por Conie)
- [x] P3-54 Construir paredes más fácil: apuntar con el ratón, paredes que se unen solas, esquinas en L y girar con R (pedido por Conie)
- [x] P3-55 Techo automático al cerrar un recinto (de tablones o de chapa según las paredes) (pedido por Conie)
- [x] P3-56 Juego en inglés, tipografías nuevas, zombis con la forma de los personajes y más trato con los personajes (intercambio, regalos, gestos, ventana con retrato) (pedido por Conie)
- [x] P3-57 Crear tu personaje al empezar: nombre, cuerpo, complexión, altura, piel, peinado, pelo, barba, gafas y ropa (pedido por Conie)
- [x] P3-58 Jugar online (fase 1): una persona monta la partida y pasa un código a hasta 4 más, en la misma red (pedido por Conie)
- [x] P3-59 Online fase 2: supervivientes, grupos rivales, refugios, búnker, vehículos, almacén y huerto compartidos → Hecho el 26/12 (probado con copias en la misma Mac)
- [x] P3-60 Conducir en primera persona: el parabrisas no dejaba ver fuera (pedido por Conie)
- [x] P3-61 Al girar el volante la cámara no debe girar (pedido por Conie)
- [x] P3-62 Cámara de arriba más natural, fase 1: muelle, zona muerta, mirar adelante, temblor con golpes, alejar al correr; interruptores en el menú de depuración (pedido por Pablo)
- [x] P3-63 Cámara fase 2: ocultar con estilo lo que tapa al jugador (círculo transparente con tramado en árboles, tejados que se desvanecen, silueta de Guido a través de lo que lo tapa)
- [x] P3-64 Cámara fase 3: contexto (acercar dentro de casa, encuadrar a los infectados en combate, viaje suave al pulsar V)
- [x] P3-65 Cámara: círculo transparente también en paredes, coches y edificios grandes (hoy solo árboles, arbustos y rocas) y transición al entrar/salir del búnker
- [x] P3-39 Vídeo promo en inglés y con imágenes nuevas (sin la viñeta de cómic) (pedido por Conie)
- [x] P3-37 Un pueblo en el campo con varias casas en las que se pueda entrar (como el barrio, pero lejos)
- [x] P3-66 Física nueva (rama experimento/fisicas): coche con agarre, derrapes, peso y choques que rebotan; bici que se inclina; jugador con inercia; barriles y neumáticos que se empujan; temblor de cámara, chispas, marcas de frenada y sonidos. Se compara con la vieja con U y mejora por mejora en el menú de desarrollo (F9) (pedido por Pablo)
- [x] P3-67 Física nueva, segunda vuelta (rama experimento/fisicas): sin vibración a 120 Hz, sonidos reales CC0 (bici, choques por material, derrapes, puertas, pasos), subir y bajar con animación, frenar antes de bajar y tirarse en marcha rodando (pedido por Pablo)
- [x] P3-72 Climas nuevos (rama experimento/climas): niebla espesa, llovizna, relámpagos secos; tormentas con rayos que se ven, fogonazo, sombras del rayo y truenos con retraso; lluvia espesa torcida por el viento que brilla con las luces; todo mojado (suelo, coches, Guido); vitrina del clima (F7); de noche siempre se ve algo y brillo calibrable al empezar y en Options (pedido por Pablo)
- [x] P3-73 Iluminación de noche al estilo Silent Hill: noche oscura que termina en negro, bruma a parches que reacciona a las luces, linterna con sombras duras, halo de Guido sutil (pedido por Pablo, rama `experimento/iluminacion-noche`)
- [x] P3-75 Guido nuevo de alta calidad (rama experimento/guido-hd): modelo hecho en Blender por código en 3 rondas de fidelidad con la hoja de personaje (panza, cara, pelo rizado, bigote, manos cuidadas, remera con estampa, short cargo, mochila con colchoneta y pins, zapatillas de trekking, suciedad); se anima con las mismas articulaciones de siempre y respeta "Crear personaje". Interruptor en F2 (pedido por Pablo)
- [x] P3-76 Complexión del Guido nuevo con formas de verdad: "delgado" (menos panza, cara, brazos y piernas más finos) y "fuerte" (brazos y pecho grandes, menos panza), en vez de solo ensanchar (pedido por Pablo)
- [x] P3-77 Caminos de tierra que se funden con el pasto: borde irregular con ruido, manchas de pasto y tierra derramada, rodadas con pasto en el medio en el sendero de la bici, ancho que cambia y trazado que serpentea; curvas y cruces continuos (sin rectángulos que se pisan). Interruptor en F2 (pedido por Pablo)
- [x] P3-78 Pasos que pisan de verdad (sin patinar ni flotar) y andar, correr y agacharse más lentos; también supervivientes, el otro jugador e infectados. Interruptor "pasos" en F9 (pedido por Pablo)
- [x] P3-79 Options en pestañas (Game, Graphics, Sound, Controls): modo de pantalla, VSync, límite de fps, sombras, campo de visión, volumen de música, mandos conectados, sensibilidad, invertir Y, vibración y cambiar teclas y botones; mando: mirar con el stick en primera persona, R1 cambia de arma y pasa mensajes del móvil (pedido por el dueño)
- [x] P3-80 HUD nuevo "papel y tinta" (rama experimento/hud-papel): vitales con iconos y mini barra que salen solo cuando importan, columna de estados (radiación, mojado, herido, frío...), avisos apilados, reloj compacto, sonido de radiación. Interruptor en F2 (pedido por Pablo)
- [x] P3-81 Hints dinámicos de teclas: abajo, chiquito, solo la tecla de lo que puedes hacer ahora (usar, subir, bajar, arreglar, saltar...); las de conducir solo las primeras veces (pedido por Pablo)
- [x] P3-82 Mapa de papel a pantalla completa: solo lo descubierto (el resto negro), dibujo a tinta simplificado, cosas que se apuntan solas y notas propias con icono y texto; minimapa del mismo estilo con la tecla del mapa (pedido por Pablo)
- [x] P3-83 Compartir las marcas del mapa con otros jugadores desde el teléfono ("send map to X"): hecho dentro de P3-84 ("Send map" del celular)
- [x] P3-84 Celular completo: señal de 0 a 4 rayitas (radiación, tormenta, lluvia fuerte, búnker, campo lejos del pueblo; zonas altas suben), batería de verdad (linterna, ubicación en vivo y mandar el mapa gastan; se carga con la batería de la bici o en el refugio), falla si se moja, linterna ancha y floja, timbre que atrae infectados (y modos vibrar/silencio), contactos con rayitas, mensajes rápidos y texto libre (pendientes sin señal), compartir ubicación (foto o en vivo, pin impreciso con mala señal), mandar el mapa con barra de progreso que puede cortarse, y pantalla de llamar sin voz. Interruptor en F2 (pedido por Pablo y Conie)
- [x] P3-85 Voz por cercanía (online): oír a los otros jugadores cuando están cerca, más fuerte cuanto más cerca, tapada por paredes
- [x] P3-86 Llamadas por voz: funcionan sin cercanía si los dos tienen señal, se entrecortan con mala señal y acoplan si están cerca. Depende de tener voz por cercanía (P3-85)
- [x] P3-87 Teclas siempre a la vista en el HUD nuevo: fila chiquita abajo a la derecha con lo que se puede hacer siempre (mochila, fabricar, construir, móvil, linterna, pistola, pala, vista, lista de teclas). Interruptor en F2 (pedido por Pablo)
- [x] P3-88 Andar más suave: la cabeza y la espalda rebotan la mitad con cada paso (la cadera va un poco más baja y el cambio de pie se redondea); correr queda igual. Interruptor "Smooth walk" en F9 (pedido por Pablo)
- [x] P3-89 Silueta de Guido: que no se dibuje sobre su propio cuerpo (brazo estirado, pie de delante, mochila); solo cuando lo tapa otra cosa (pedido por Pablo)
- [x] P3-90 Manos y brazos nuevos de Guido hechos en Blender por código: el mismo brazo en primera y tercera persona (brazo gordo, mano regordeta, uñas, reloj, tatuaje "mamá"), dedos con 3 falanges y muñeca movibles, poses con nombre (relajada, abierta, puño, señalar, pistola, apoyo, linterna, pala, pala en T, volante, teléfono) que agarran los objetos de verdad. Interruptor en F2 (pedido por Pablo)
- [x] P3-91 Primera persona como un juego de PC: el ratón gira la vista (arriba/abajo y a los lados), W/S avanzan, A/D andan de lado y nunca giran la vista (también sin el ratón atrapado); un clic en la ventana atrapa el ratón. Brazos con peso: balanceo al andar (más al correr), se atrasan al girar y vuelven, vaivén al arrancar y frenar; con el celular se mueven poco para poder leer. Interruptor "First person: arms with weight" en F9 (pedido por Pablo)
- [x] P3-92 Infectados que se cuelgan del coche cuando conduces (dos como mucho): el que viene por delante queda tirado en el capó golpeando el parabrisas y el otro en un costado o detrás; aguantan unos segundos y un frenazo, una curva cerrada o un choque los tira (ruedan, se hacen daño según la velocidad y se levantan). Interruptor "Infected climb onto your car" en F9 (pedido por Pablo)
- [x] P3-93 Menú de desarrollo (F2) arreglado: por secciones, cabe en la pantalla, con ratón y rueda; sección Items para añadir objetos; con materiales infinitos el inventario enseña todos los objetos (pedido por Cristian)
- [x] P3-74 Luces de terror (rama experimento/luces-terror): luces encendidas que se apagan un instante, alguna muy rota con chispazos, colores más cálidos, lámparas en los porches y cuartos que ya empiezan con la luz encendida, haces en la bruma, la luna reflejada en charcos y luces que fallan con infectados cerca. Interruptores en F2 (pedido por Pablo)
- [x] P3-68 Ciclista vivo: en la bici, los brazos siguen el manillar, el tronco se balancea al pedalear y se mete en las curvas, la cabeza mira hacia donde doblas, se echa atrás al frenar y pone un pie al suelo al pararse. Interruptor "Rider body" en F9 (pedido por Pablo)
- [x] P3-69 Andar de los infectados: se apartan unos de otros (no se amontonan y al rodearte se reparten alrededor), cortan las esquinas en curva, giran poco a poco, se tambalean y cada uno lleva su ritmo. Interruptores en F9 (pedido por Pablo)
- [x] P3-71 Agua con profundidad: fuente en la plaza del barrio y lagos con orilla; puedes meterte hasta el pecho, los infectados no entran, sales mojado (frío de noche, ruido) y en lo hondo se moja la mochila; agua con refracción, cáusticas, espuma, ondas y salpicaduras (pedido por Pablo, 19/12)
- [x] P3-70 Sigilo y escondites (rama experimento/sigilo): los infectados te van descubriendo poco a poco (medidor de sospecha) y se avisan entre ellos de a uno; máximo 5 persiguiendo; esconderse detrás de árboles y cosas, entre arbustos, agachado, quieto y a oscuras; ojo en pantalla. Interruptores en F9 (pedido por Pablo)

## Fase 3B · Otros supervivientes y territorio (pedido por Conie)
- [x] PS-01 Supervivientes por el mapa (personas vivas, no infectados) que deambulan y buscan comida
- [x] PS-02 Hablar con ellos (E): conversación sencilla con opciones
- [x] PS-03 Aliarse: un aliado te sigue, te ayuda a pelear y vigila la base
- [x] PS-04 Grupos rivales que reclaman zonas del mapa (territorio) y pueden atacar tu base
- [x] PS-05 La base como centro: almacén compartido, camas y defensas que los aliados usan

## Fase 4 · Comida y armas
- [x] P4-01 Huerto: plantar semillas, regar y cosechar tras varios días
- [x] P4-02 Recoger agua de lluvia y hervirla
- [!] P4-03 Armas cuerpo a cuerpo con durabilidad (tubo, bate, hacha). Las armas están; falta que Pablo decida si se gastan
- [x] P4-04 Armas de fuego con munición escasa y ruido que atrae enemigos
- [x] P4-05 Linterna con pilas (cono de luz que se suma al halo). Quedó en el celular (L)

## Fase 5 · Contenido, arte y sonido
- [!] P5-01 Definir estilo visual: paleta, tamaño de tile (32 px) y guía para generar assets con IA (necesita a Conie)
- [x] P5-02 (ya no aplica: era de la versión 2D) Sustituir los cuadrados de colores por sprites (jugador, enemigos, objetos, tiles)
- [x] P5-03 Mapa más grande con varias casas y un búnker como refugio inicial
- [x] P5-04 Sonidos: pasos, golpes, recoger objetos y ambiente nocturno
- [x] P5-05 Menú principal, pausa y opciones (volumen, pantalla completa) (hecho junto con P2-06d)
- [x] P5-06 Fondo del menú principal en 3D: una calle del barrio de noche vista a la altura de los ojos, hecha con las piezas del juego (casas, tejados, farolas, árboles, coches, infectados); luna grande, horizonte rojizo con la ciudad a lo lejos, farolas que parpadean y un infectado que cruza despacio gimiendo bajito (pedido por Conie)

## Fase 6 · Publicación
- [x] P6-01 Exportar a macOS y Windows desde Godot (26/12: salen las dos; la de Mac abre el menú, la de Windows falta abrirla en una PC)
- [!] P6-02 Cuenta de Steamworks y página de "Próximamente" (necesita a Conie)
- [ ] P6-03 Demo jugable para Steam Next Fest
- [x] P6-04 Rendimiento: resolución de verdad (FHD de fábrica, aunque el monitor sea 5K o Retina), contador de fps (F3) y mejoras para pasar de 60 fps (pedido por Pablo, 19/12)
- [x] P6-05 Selector de resolución: lista desplegable en Options que enseña el tamaño real del 3D (pedido por Pablo, 19/12)

## Fase 7 · Rendimiento: 80 fps siempre y cero congelamientos (pedido por Pablo, 19/12)
El detalle de cada historia, las medidas de partida y la meta están en `PLAN_RENDIMIENTO.md`. Se hace en la rama `experimento/rendimiento-80`.
- [x] R-00 Medir bien antes de tocar: todos los casos, 3 pasadas, pantalla completa real, modo "primera vez" y contador de tirones en F3
- [x] R-01 Cola de trabajo con presupuesto: todo lo que se crea o se borra en la partida se reparte en varios fotogramas
- [x] R-02 Precalentar sombreadores en la pantalla de carga (los congelamientos de "la primera vez que aparece algo")
- [x] R-03 Campo que se crea sin que se note: parcelas en hilos aparte, reutilizadas y pedidas con antelación
- [x] R-04 Personajes baratos: formas y materiales compartidos, de 69 piezas a ~11, versión simple de lejos y reserva de infectados
- [x] R-05 Barrio fundido: paredes, suelos y muebles fijos en pocas mallas grandes por zona
- [x] R-06 Luces y efectos con presupuesto: tope de sombras a la vez y niveles Baja / Media / Alta
- [x] R-07 Menos trabajo por fotograma: listas guardadas, comprobaciones 5-10 veces por segundo, infectados lejanos "dormidos"
- [!] R-08 Pantalla completa de verdad (5K y portátil) e interpolación de físicas
- [x] R-09 Que no se vuelva a estropear: prueba automática que falla si baja de la meta, y tabla final antes/después
- [x] R-10 Computadoras lentas: calidad "Very low", calidad automática y menos trabajo de procesador (pedido por Pablo, 29/12; medido solo en una Mac M3 Pro)
- [ ] R-11 Probar R-10 en una PC lenta de verdad, con Windows, y ajustar con esos números
- [ ] R-13 Quitar los tirones que quedan (de 0 a 8 de más de 25 ms en 30 s, según el lugar y la calidad): `comprobar.sh` todavía falla
- [ ] R-12 Infectados que a veces se traban en el pasillo de la casa `dacha_altillo` (fallo anterior a R-10; se ve con `tools/pruebas_casas/infectados.gd` y `CASA=Casa2_dacha_altillo`)
## Mundo vivo (rama `experimento/mundo-vivo`; el detalle de cada lote está en `MUNDO_VIVO.md`)
- [x] MV-01 Terreno: relieve, suelo mezclado, carreteras y viento
- [x] MV-02 Pasto y plantas bajas
- [x] MV-03 Árboles y arbustos
- [x] MV-04 Piedras
- [x] MV-05 Agua y orillas: orillas hechas; falta unir `experimento/agua` (espuma, profundidad, arroyos)
- [x] MV-06 Ambientación postapocalíptica
- [x] MV-07 Luz, aire e imagen
- [x] MV-08 Sonido estéreo y fauna
- [x] MV-09 Zombis, suspenso y cuerpo de Guido
- [x] MV-10 Director de tensión y cierre (sonido, unión de ramas y optimización final hechos; ver `_capturas_mundo/cierre.md`. Faltan animales visibles)

## Personajes nuevos (el detalle está en `PLAN_PERSONAJES.md`)
- [x] PJ-01 Seis cuerpos desde cero (neutro, gordo, flaco, enano, gorda, flaca), caras, piel y brazos unidos al cuerpo
- [x] PJ-02 Pelos, cejas, barbas, lentes, ropa, calzado y accesorios
- [x] PJ-03 Receta, catálogo y los dos armadores (detalle y barato)
- [x] PJ-04 Editor de personajes con botón de azar y ventajas y desventajas a la vista
- [x] PJ-05 Pasar el jugador, los sobrevivientes y los infectados al sistema nuevo
- [x] PJ-06 Infectados que se notan: ojos que brillan de lejos, más podridos, racimos verdes en dos lugares, andares torcidos y vitrina para mirarlos (pedido por Pablo)
- [x] PJ-07 Más variedad de ropa y caras, tatuajes malísimos (carpeta de imágenes) y heridas con vapor en los radiactivos (pedido por Pablo)
- [x] PJ-08 Editor de personajes rehecho: cámara que se acerca a lo que cambias, miniaturas, poses, luces, "si te muerden", guardados y candados; los seis sobrevivientes, bien distintos entre sí (pedido por Pablo)
- [x] AJ-01 Ajustes: nubes de noche, agarre y sonido de la bici, motor del auto, volantear con las manos y pasto más bajo (pedido por Pablo)
- [x] AJ-02 Infectados con velocidades distintas y más lentos que tú, correr dura más, sin "!" ni "?" en la cabeza y ojos de noche a menos distancia
- [x] AR-01 Pistola de verdad: balas, cargador, recarga, puntería, retroceso, fogonazo que alumbra, sonido y casquillo
- [x] AR-02 Celular alumbrando en la mano izquierda con armas de una mano
- [x] AR-03 Online: que los demás vean tus tiros, el fogonazo y el celular en la izquierda (falta ver los del anfitrión desde el invitado: ver MS-17)

## Energía (pedido por Pablo, 22/12)
- [x] EN-01 Nafta (tres gasolineras, surtidores, barriles, bidones) y electricidad (paneles, molinos, baterías de casa, enchufes, panel portátil)
- [ ] EN-02 Probar la energía a mano, con los autos nuevos, online y guardando la partida; pasar `comprobar.sh`

## Vehículos nuevos (pedido por Pablo, 22/12; el detalle está en `PLAN_VEHICULOS.md`)
- [x] VH-01 32 vehículos nuevos hechos en Blender, con interior; los viejos salen del juego
- [x] VH-02 Una sola física, con los números de cada vehículo en `datos/vehiculos.gd`
- [x] VH-03 Choques: vidrios, piezas que se sueltan, humo, fuego y explosión; infectados que rompen vidrios
- [x] VH-04 Baúl con inventario, capó a pantalla completa y cuatro repuestos que se pasan de un auto a otro
- [x] VH-05 Luces en primera persona, bocina, ruido del motor y sirena, con efecto en los infectados
- [x] VH-06 Vehículos en la partida online: asientos, baúl, daño y explosión compartidos
- [ ] VH-07 Probar a mano, escuchar los sonidos, ajustar cuánto daño hacen los infectados por la ventana y pasar `comprobar.sh`
- [x] VH-08 Pendiente del plan: frenos gastados, cadena salida, charco de nafta y empujar entre dos, solo y en línea (en línea, los charcos los dibuja cada uno)
- [x] VH-09 Patio de pruebas con todos los vehículos (menú > Vehicle yard)
- [x] VH-10 Los vehículos nuevos en rutas, cunetas y choques del mapa (fuera los autos de utilería), y la bici sin vibrar en tercera persona
- [x] VH-11 Botes: vuelven solos al agua si la tocan en su mayor parte, no encallan del todo desde el agua y no se ve agua adentro
- [x] VH-12 Subir y bajar con animación: ir a la puerta, abrir, sentarse, cerrar (y al revés para salir)
- [x] VH-13 Menú del motor con el motor solo sobre un banco, sin un pedazo de auto alrededor
- [x] VH-14 Chocar infectados con cualquier vehículo: empuja, tira o mata según el peso y la velocidad, con ruido
- [x] VH-15 Los infectados trepados se sueltan al frenar o sacudir el volante, y no atraviesan el auto si la ventana está sana
- [x] VH-16 Helicóptero soviético viejo de dos plazas, muy raro en el mapa: se maneja como en GTA, gasta mucho y se repara como los autos, sin ruedas
- [x] VH-17 Helicóptero: ponerle una grabación de verdad (cabina de un helicóptero en vuelo, CC BY, de Wikimedia Commons)
- [ ] VH-18 Helicóptero: probarlo a mano, en línea entre dos y con mando
- [x] SO-09 Quitar el zumbido, el jadeo y el latido que sonaban siempre aunque no hubiera infectados
- [x] SO-10 Ambiente que cambia: cosas del lugar que suenan (árboles, pasto, carteles, persianas, peces, ruidos raros a lo lejos), pausas, y ruidos cercanos según haya alguien o no
- [x] SO-11 La lluvia suena según dónde caiga (hojas, calle, chapa del auto) y las manos de los infectados sobre el auto
- [x] SO-12 Susto al alumbrar de cerca a un infectado de noche
- [x] SO-13 El clima cambia despacio (unos 2 minutos reales) en vez de golpe
- [x] NM-01 "Guzman Barbato" de entrada, nombres con juegos de palabras y sin repetir en la partida online

## Mundo soviético (pedido por Pablo, 23/12; el detalle está en `PLAN_MUNDO.md`)
- [x] MS-00 Base común: módulos, objetos extra, teclas e interruptores
- [x] MS-01 Casas y bloques nuevos de 1 y 2 pisos, barrios, monumentos, fuentes
- [x] MS-02 Cientos de muebles y objetos en Blender, con inventario
- [x] MS-03 Animales de granja, salvajes e infectados; perro y loro
- [x] MS-04 Propaganda, radio, zombies que piden monedas, título y letra
- [x] MS-05 Tiendas, comida y curas: 17 tiendas de 7 tipos, botín en gasolineras, 34 alimentos y medicinas, casas y muebles unidos, casas que se montan con menos tirones
- [x] MS-05b Repasar las tiendas: la pirámide de latas caída ya no choca y el comedor tiene puerta trasera (los sonidos, en MS-17)
- [x] MS-06 Nieve, frío, ropa de invierno
- [x] MS-07 Vehículos y armas de aire soviético ("Lata")
- [x] MS-07b Armas y botella incendiaria online, probado con dos jugadores en la misma máquina
- [x] MS-07c Listas de botín "tienda" y "militar" en su sitio ("planta" va con la planta, MS-10)
- [x] MS-08 Cigarrillo, vodka y sentadilla
- [x] MS-09 Mar, río, puerto, muelles y borde del mundo
- [x] MS-09b Repaso del mar: escuchar sonidos, mapa del teléfono, guardar y cargar una partida con mar, dos jugadores (botes y grúa entre dos y guardar con mar: hechos; los sonidos y el mapa del teléfono quedan en MS-17)
- [x] MS-10 La planta en ruinas y cómo se gana
- [ ] MS-10b Jugar la planta de verdad (una persona) y ajustar la dificultad. La muerte adentro ya se probó con guion y se arregló (MS-28)
- [x] MS-10c La planta en online: progreso, tapa y final para los invitados
- [x] MS-11 Empezar en el medio de la nada y dificultades del Plan Quinquenal (falta probar el online y el selector con ratón y mando)
- [x] MS-12 Música con creadores de IA, con letra y voz, para radios y vehículos (creador elegido: ACE-Step 1.5; los dos discos de diez canciones en la radio, en inglés y en español, 28/12/2026; textos de la radio en `GUIONES_RADIO.md`)
- [x] RA-01 Cuatro emisoras de radio, botón para cambiarlas en vehículos y radios de casa, y radio de bolsillo
- [x] MS-13 Limosna online: monedas de los invitados y recaudador para todos
- [x] MS-14 Rendimiento del mundo nuevo: buscar los parones al montar casas y desmontar las lejanas; medir los fps dentro de las casas amuebladas (se vieron 12 a 22; no se pudo repetir). Hecho: choques en otro hilo y menos trabajo de golpe; quedaban tirones de 25 a 60 ms al moverse. 24/12: creación por trozos, sombras unidas y cálculo más barato (`PLAN_RENDIMIENTO.md`, punto 8)
- [x] MS-15 Animales y mascota visibles para los invitados en online (el perro del invitado no se guarda; los loros de los demás no se ven)
- [x] MS-16 Medir y, si hace falta, bajar el costo de los animales junto al koljós (el 24/12 se abarataron los infectados y las bicis, pero los animales no se midieron) → Medido el 26/12: medio milisegundo por fotograma o menos; no hizo falta cambiar nada.
- [ ] MS-17 Repaso del online: tiros, botella y monedas del anfitrión vistos por el invitado, sonidos, tres o más jugadores, entrar con la partida empezada, desconexión a mitad y conexión por internet. Hecho con copias en la misma Mac: tiros, botella, monedas, entrar a media partida, tres jugadores y corte brusco. **Falta, a mano:** dos computadoras por internet, un micrófono de verdad, escuchar los sonidos y el mapa del teléfono
- [x] MS-18 Botín en todas partes (muebles, autos, cuerpos, rutas), textos en inglés y logo nuevo
- [!] MS-18b Objetos nuevos: Pablo elige por cuál categoría seguir
- [x] MS-19 Pueblos con criterio: garajes con armario, autos y bicis donde hay gente, feria
- [x] MS-20 Terreno orgánico: todo lo que toca el campo se funde con él
- [x] MS-21 Equipo y mochilas
- [x] MS-22 Casas que funcionan: agua, baños, piletas y ventanas para entrar
- [x] MS-28 Cierre antes del online: que todo funcione, se use y se vea bien
- [x] MS-24 Repaso de MS-18 a MS-23: online (garajes, armario, baúles, equipo, balde), sonidos, noche, minimapa y rendimiento → Hecho el 26/12, salvo oír los sonidos y medir los fps (MS-17 y MS-27)
- [x] MS-25 Fluidez del barrio inicial: juntar las sombras de luna de las piezas sueltas (~540 órdenes de dibujo), la interfaz (~480) y las bicis aparcadas (150 a 390) → Hecho el 26/12: cerca de la mitad de órdenes de dibujo; se apaga por partes en F2. Los fps, sin medir (MS-27).
- [x] MS-26 Infectados que se traban en la dacha con torre (contra una pieza de `Barrio_dachas`) y, visto una sola vez, contra un mueble del pasillo de arriba en otra casa. Mejoró un poco en MS-28: ahora prueban de costado y llegan 29 de 31 (antes 28). **Hecho:** ahora rodean el mueble o la pieza que los traba; llegan todos en las 8 casas medidas (una corrida por casa)
- [ ] MS-27 Medir los fps con la computadora tranquila: `tools/rendimiento/comprobar.sh` → Medido el 31/12 en otra computadora con `medir_pc.sh`: la meta no se cumple todavía (tabla en `PLAN_RENDIMIENTO.md`)
- [x] **MS-23 Escaleras por fuera, techos y áticos** en los pueblos.
- [x] **MS-23b Techos, remates:** probar online con dos jugadores, primera persona y sonido. La bombilla, la ventana y las partidas viejas ya se arreglaron (MS-28). Dos jugadores: hecho el 26/12. Falta oír los sonidos (MS-17).
- [!] **MS-23c Techos en el barrio inicial:** hay que rehacer su techo; decide Pablo.

## Lista de Cristian (26/12)
- [x] LC-01 Subir y bajar del coche sin tirarse de cabeza ni atravesar la puerta
- [x] LC-02 Que no llueva ni nieve dentro de las casas, y goteras en algunas
- [x] LC-03 Cama de tamaño real (dos casillas, gira con R)
- [!] LC-04 Construcciones nuevas para el juego y la historia: Cristian elige de la lista (documento «Pocalipto: qué más podríamos construir»)
- [x] LC-05 Caída más natural y desmembrar zombies en el suelo
- [x] LC-06 Poder disparar a los aliados, y que reaccionen
- [x] LC-07 Elegir en el menú principal con el mando: ✕ acepta y ○ vuelve (falta probarlo con un mando de verdad)

## Armas y pasos (pedido por Pablo, 26/12)
- [x] AR-01 Cuatro armas soviéticas con recarga, casquillos, luz, sonido y daño por zonas
- [x] AR-02 Apuntar con zoom, llevarla baja, brazos con movimiento y mira que marca el impacto
- [x] AR-03 Pistola más grande, dedos corregidos y armas viejas escondidas del botín
- [x] AR-04 Pasos nuevos en todos los suelos y sin zombies fantasma
- [x] AR-05 Bici abandonada al comienzo
- [x] AR-06 Animaciones de Quaternius para los gestos que faltaban
- [x] AR-07 Modelos de armas livianos en Blender, como objetos en la mochila, y recargas con estilo
- [x] AR-08 Inventario con personaje, ropa, armas y mochila
- [ ] AR-09 Detalles: "apuntar" en controles y mando, vista del Mosin, cargador en la mano, codo
- [x] AR-10 Moto con brazos, inclinación y caballito; bici y coches no andan bajo el agua; pasto sin círculo; tecla V siempre visible
- [x] AR-11 Historia nueva con narrador en la parada e infectados que dicen "Spare change?"
- [x] AR-12 Investigar y aplicar las optimizaciones que más fps dan (hecho; la meta del peor 1 % y los tirones siguen pendientes en AR-13)
- [x] AR-13 Quitar los tirones que más pesan al recorrer el mapa (hecho en el bosque; la meta del peor 1 % no se alcanzó, sigue en AR-14)
- [ ] AR-14 Refinado extremo de fps, para más adelante: tirón suelto de 36-58 ms al dibujar, `_bici_abandonada` (7,6 ms de golpe) y peor 1 % a 80 fps
- [x] AR-15 Voces de "Spare change" solo mientras el zombie te pega

## Desayuno (pedido por Pablo, 27/12)

- [x] DE-01 Cigarrillos, vodka y café: el café nuevo en vaso soviético, la categoría "Breakfast" y que los tres aparezcan juntos en el mundo
- [x] DE-02 Kiosco enterrado junto a la rampa de un puente: las tiendas de ruta ya no se ponen ahí

## Cerros (pedido por Pablo, 30/12)

- [x] CE-01 Cerros altos con calle en S, construcciones, letras gigantes, antenas, carteles y una mina para explorar por dentro
## Calles y montañas (pedido por Pablo, 30/12)

- [x] CA-01 Montañas, túneles, riscos, pueblos con trazado y red de caminos que sigue el terreno (rama `calles-montanas`, interruptor "calles_nuevas")
- [ ] CA-02 Prolijar los cruces donde dos caminos se pisan (las escenas, cercas y basura de las curvas ya están, ver ML-01)

## Mundo lleno (pedido por Pablo, 30/12)

- [x] ML-01 Cuatro ciudades de muchas manzanas, doce pueblos más, paradores y casas de campo, y rutas, caminos y campo con autos, bicis, paradas, campamentos y botín (rama `mundo-lleno`, interruptor "mundo_lleno")
- [ ] ML-02 Medir el rendimiento de las ciudades (no se midió, por pedido de Pablo)

## Vehículos reales (pedido por Pablo, 30/12)

- [x] VR-01 Manejo con peso, tracción y suspensión; ruedas, luces y sonido nuevos en todos los vehículos
- [x] VR-02 Que derrapen, se inclinen y trepen fuera del camino según su tracción
- [x] VR-03 Gancho en la mayoría y soga ("Tow rope") para atar otro vehículo y llevarlo a la rastra
- [x] VR-04 Tráiler con lancha: se engancha, se levanta a mano o con manivela, se tira al agua y la lancha sale flotando
- [ ] VR-05 Rendimiento de los vehículos nuevos (no se midió, por pedido de Pablo) y prueba online entre dos computadoras
## Zombies listos (pedido por Pablo, 30/12)

El planteo está en `PLAN_ZOMBIES.md`.

- [~] ZI-01 Perderlos de vista: oscuro, agachado y sin luz te olvidan rápido, con aviso
- [~] ZI-02 Emboscadas, falsos muertos y sustos
- [~] ZI-03 Rodeo: uno de frente y los demás por los costados
- [~] ZI-04 Agarres: abrazo por la espalda y colgado de la pierna
- [~] ZI-05 Ladrón: te quita el arma y se escapa con ella
## Cargar gente (pedido por Pablo, 30/12)
- [x] CG-01 Levantar a heridos, aliados, cualquier superviviente, rivales e infectados, y llevarlos al hombro. Si el cargado se resiste, te pega.
## Agua (pedido por Pablo, 30/12)

- [x] AG-01 Agua nueva con olas hechas en Blender: mar, ríos, lagos, fuentes y piletas
- [x] AG-02 El mar entra en la tierra: ría, canal que parte una ciudad, puente volado, lagunas, botes y más piletas
- [x] AG-03 Lluvia que moja suelo y plantas, sonidos, gotas en el parabrisas y limpiaparabrisas automáticos
- [x] AG-04 Estar mojado: peso, frío, equipo y sus indicadores
- [ ] AG-05 Detalles: puente volado en el mapa de papel, prenda mojada tirada al suelo, secarse al fuego sin el interruptor del frío

## Aldeas (pedido por Pablo, 28/12; la guía está en `ALDEAS.md`)
- [x] AL-01 Base de aldeas: aparecen al azar en el mapa, con poca gente que no es enemiga ni amiga; una aldea nueva son datos
- [x] AL-02 Fort Mullet, la gente: siete personas y el perro Duke, hechos con el sistema de personajes
- [x] AL-03 Fort Mullet, los seis edificios, por fuera y por dentro
- [x] AL-04 Fort Mullet, los siete vehículos (primero adaptar los que hay)
- [x] AL-05 Fort Mullet, encontrarla (voz de Earl en la radio, huellas, mechones) y unirse, con su precio
- [x] AL-06 Villa Consigna, el lugar: la segunda aldea, con sus cinco edificios, la plaza, el portón y seis vehículos (los que ya había, pintados)
- [x] AL-07 Villa Consigna, la marcha: caminan con pancartas y cantos, pegan la vuelta antes del portón, y si les ofreces casa contestan con su excusa
- [!] AL-08 Villa Consigna, la gente: los siete y el gato Che Miau, hechos con el sistema de personajes. Están en el juego; falta el sí de Pablo sobre las fotos
- [!] AL-09 Villa Consigna, los textos: están puestos como provisionales; Pablo tiene que dar el sí (`datos/aldea_villa_consigna.gd`)
- [ ] AL-10 Villa Consigna, por dentro: se entra y hay muebles, pero son de adorno; que se puedan usar (café, router, mostrador)
- [ ] AL-11 Villa Consigna, el ataque: cuando Fort Mullet ataca un pueblo soviético arranca una marcha; da ánimo, y nadie cruza el portón
- [ ] AL-12 Villa Consigna, el convite: juntar las siete excusas hace que Ernesto firme el "Tomo 4"
- [ ] AL-13 Villa Consigna, el precio: una suscripción mensual en chatarra, y el Partido pregunta de dónde sale la electricidad
- [ ] AL-14 Villa Consigna, el apagón: cuatro minutos para volver a prender el router
- [ ] AL-15 Villa Consigna, lo que da cada uno: marchas que distraen enemigos, café y rumores, fama, carteles y pintura, un bombo que atrae hordas, libros, mapa y cámaras, y el gato que encuentra comida
- [ ] AL-16 Villa Consigna, vehículos que se manejen: hoy son de adorno

## Lugares nuevos (pedido por Cristian, 27/12: «impleméntalos todos»)

- [x] LU-01 El Kremlin del Pueblo: muralla con brecha y camino de ronda, torre del reloj, cuatro torres, catedral, campanario, palacio, arsenal y túneles
- [x] LU-02 Dieciocho edificios repartidos en ocho lugares: centro, estación, cuartel, prisión, radio, iglesia, feria y sanatorio
- [x] LU-03 Puertas, ventanas y fachadas nuevas (también en las tiendas y la Casa de Cultura)
- [ ] LU-04 Medir la fluidez en el Mac con `tools/rendimiento/comprobar.sh` (el contenedor no tiene tarjeta gráfica) y corregir lo que baje de la meta
- [ ] LU-05 Probar los lugares nuevos con dos jugadores online
- [x] LU-06 Los textos se salían de algunos carteles: ahora se parten o se achican para caber
- [x] VH-ARMA Conducir en primera persona con un arma: una mano relajada al volante y la otra con el arma (antes se veían tres manos); en motos y bicis se guarda sola
- [x] VH-TIRO Disparar, apuntar, recargar y cambiar de arma dentro del auto; el arma sigue la mirada hasta un tope
- [x] UI-RUEDA Rueda de acciones con pestañas (armas, acciones y radio), para mando, ratón y teclado (pedida por Cristian)
- [ ] UI-RUEDA-2 Probar la rueda con un mando de verdad y con dos jugadores online
- [x] LETRAS Letras propias para carteles, pintadas, afiches, menús e inventario: una por cada mundo (pedida por Cristian)
- [ ] LETRAS-2 Medir la fluidez en el Mac con `tools/rendimiento/comprobar.sh` y mirar los carteles en una partida online
- [!] LETRAS-3 Pablo tiene que aprobar los textos nuevos de Fort Mullet y Villa Consigna
- [ ] LETRAS-4 Cambiar la letra de los vehículos (cuando se una `web-beta`), los iconos de comida y muebles, las cosas del puerto, las estampas de la ropa y el "REAL COMMUNISM" del logo
- [x] LEG Objetos legendarios: diez objetos muy raros y complicados de usar, en la cima de cerros y torres (pedida por Pablo, rama `legendarios`)
- [x] LEG-2 Objetos legendarios: probarlos con dos jugadores online y arreglar lo que falle (pedida por Pablo, rama `legendarios`)
- [x] LEG-3 Objetos legendarios: que se vean el exoesqueleto, el cohete y Laika-2 de los demás jugadores (pedida por Pablo, rama `legendarios-ajenos`)
- [ ] LEG-4 Objetos legendarios: medir el rendimiento

## Caminar natural (pedido por Pablo, 30/12)

- [x] CN-01 Caminar y correr con postura natural (todos los personajes) y brazos que asoman apenas en primera persona

## Edificios destructibles (pedido por Pablo, 30/12, ver `PLAN_DESTRUCCION.md`)

- [x] DT-01 Cortador de paredes, losas y techos: agujeros por los que se pasa
- [x] DT-02 Escombros con física, polvo, fuego, humo, sonido y hollín
- [x] DT-03 Lanzamisiles, dinamita, granada y maza
- [x] DT-04 Choques de vehículos que rompen la pared
- [x] DT-05 Derrumbe de edificios enteros
- [x] DT-06 Los demás edificios: tiendas, fábrica, planta, barrio y aldeas (los de bajo tierra no: ver DT-10)
- [x] DT-07 Online, guardado y rutas de los infectados
- [x] DT-08 Pruebas y capturas
- [ ] DT-09 Escuchar los sonidos nuevos, probar online con dos ordenadores y medir la fluidez con `tools/rendimiento/comprobar.sh`
- [!] DT-10 Decidir si los edificios bajo tierra también se rompen

## Habilidades (pedido por Pablo, 30/12; el detalle está en PLAN_HABILIDADES.md)

- [x] HA-01 Habilidades que suben con el uso: aguante, puntería, boxeo, carga, sigilo y aguantar golpes
- [x] HA-02 Peso del cuerpo (comer) y mejoras momentáneas (vodka, cigarrillo, café, desayuno)
- [x] HA-03 Frase de cómo estás sobre el personaje y pestaña SKILLS en el inventario
- [ ] HA-04 Mejorar las armas en el banco (la otra parte de la vuelta del juego)
- [ ] HA-05 Que el personaje engorde a la vista

## Imagen (pedido por Pablo, 30/12)
- [x] IMG-01 Tratamiento visual "Chernóbil": colores apagados y verdosos, más volumen, viñeta y grano, con interruptor en F2 (elegido por Pablo entre tres opciones con capturas)
- [ ] IMG-02 Medir lo que cuesta el tratamiento con `tools/rendimiento/comprobar.sh`, sin otros Godot abiertos
- [x] MELE 16 armas de mano nuevas (cuchillos, espadas, hachas y cosas encontradas), con agarre, golpes propios, zombies que se espantan, golpes recibidos en pantalla y fuego amigo (pedida por Pablo)
## Cigarros (pedido por Pablo, 30/12)

- [x] CI-01 Fumar perfecto: el agarre de la mano, los gestos, el humo y la brasa; coolness por fumar y cigarrillos desde el principio

## Traje nuclear, el objetivo del juego (pedido por Pablo, 30/12)

- [x] TN-01 Traje blanco para los seis cuerpos: capucha con ventanita, chaqueta, pantalón, guantes, botas y tanque de aire, con logo nuclear en cada pieza
- [x] TN-02 Siete piezas raras repartidas por el mundo (la séptima es el contador de radiación)
- [x] TN-03 Que el juego explique qué falta: aviso X/7, pista de la siguiente pieza, lista en la cartilla y cuota de la campaña
- [x] TN-04 Sin el traje completo puesto, la radiación de la planta mata; con él se puede trabajar
- [x] TN-05 Fort Mullet entrega la chaqueta, por las buenas o por las malas
- [ ] TN-06 Jugar varios días y ajustar lo difícil que es encontrar cada pieza
- [ ] TN-07 Ver en pantalla la lista de piezas en la cartilla y probar online
- [!] TN-08 Decidir qué otras aldeas dan una pieza y cómo
- [!] TN-09 La bomba de la planta (Pablo: "lo vamos viendo después")

## Manos, choques, lluvia y autos (pedido por Pablo, 30/12)

- [x] MC-01 En primera persona nunca más de dos manos, y guantes en todas si los llevas puestos (armas y cigarrillo)
- [x] MC-02 Choques más suaves en bici y en coche: se resbala por los costados en vez de frenar de golpe, sin meterse dentro de las cosas
- [x] MC-03 Sonidos nuevos de gotas, charcos y goteo de la lluvia
- [x] MC-04 Más coches que andan y nafta que rinde un 50 % más
- [ ] MC-05 Escuchar la lluvia jugando y decir si las gotas ya suenan bien
- [ ] MC-06 Detalle: con el revólver se ve una tira de piel entre el guante y la manga

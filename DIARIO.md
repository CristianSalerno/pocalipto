# Diario de desarrollo de Pocalipto

Las entradas nuevas van arriba.

---

## 01/01/2027 — Manos, choques, lluvia, coches y mundo lleno, unidos con el rendimiento de main (pedido por Pablo)
- **Qué cambió:** se juntaron las dos ramas del 30/12 (`dos-manos-y-choques` y `mundo-lleno`) con la mejora de rendimiento que ya estaba en main. Las dos partes habían hecho la misma rejilla para buscar zonas reservadas: queda la de main (`ZonasCerca`) y el mundo lleno también la usa.
- **Cómo probarlo:** empezar una **partida nueva**. Online, todos necesitan esta versión (la red es la 20).
- **Comprobado (sin ventana, con todo junto):** manos y guantes con todas las armas, choques de bici y coche, mapas 7 y 23 (salen iguales que antes de juntar) y el terreno en 6000 puntos, sin fallos.
- **Sin comprobar:** jugarlo a mano, el rendimiento y la carga con las ciudades, el online, el mando, Windows y la lluvia de oído.
- **Dudas para Conie y Pablo:** sigue la de las ciudades: ¿calles llenas de infectados o tranquilas?

## 31/12/2026 — Rendimiento: entre un 30 % y un 100 % más de fps (pedido por Pablo)
- **Qué cambió:** el juego se ve y se juega igual, pero hace mucho menos trabajo por fotograma. En High y Low da de media cerca de un 80 % más de fps que antes; en Very low, un 42 % más. Los tirones de más de 25 ms bajaron más de un 90 %.
- **Lo principal:** los infectados, supervivientes y vehículos lejanos o fuera de la pantalla calculan menos seguido; el relieve y los caminos recuerdan lo que ya averiguaron; la nieve, los sonidos y los modelos del campo se preparan de a poco o con la pantalla de carga; y si la que no da abasto es la placa de video, el 3D se dibuja un poco más chico hasta que alcanza (`scripts/3d/resolucion_justa.gd`).
- **Cómo probarlo:** jugar normal. Cada mejora tiene su interruptor en `Ajustes.ahorro` (`scripts/ajustes.gd`), por si alguna molesta. La tabla completa está en `PLAN_RENDIMIENTO.md`.
- **Comprobado:** 15 pruebas sin ventana de `tools/`, en la versión de antes y en la de ahora, sin fallos nuevos. "Habla con un superviviente" (`pruebas_online/solo.gd`) falla a veces en las dos versiones. `pruebas_bici/probar_abandonadas.gd` cuenta fotogramas y no segundos: para comparar velocidades hay que correrla con `--fixed-fps 30` (así da idéntico).
- **Sin comprobar:** una computadora floja de verdad, Mac, mando y online entre dos computadoras. Medido solo en una RTX 3060 con Ryzen 7 2700X, sin exportar.
- **Detalles que quedan:** la meta (peor 1 % por encima de 80 fps) todavía no se cumple. Al acercarse a una zona nevada hay un tirón de unos 100 ms.
- **Dudas para Conie:** ninguna.

## 30/12/2026 — Dos manos, choques suaves, gotas nuevas y más coches (MC-01 a MC-04, pedido por Pablo)
- **Manos:** en primera persona ya no pueden verse tres manos. Con un arma de una mano, la otra lleva el cigarrillo; con una de dos manos, el cigarrillo queda en los labios. Si llevas guantes, se ven en todas las manos.
- **Choques:** la bici y los coches resbalan por el costado de postes, esquinas y cordones en vez de clavarse. De frente contra algo grande sí se paran, pero más suave en la bici. Nada queda metido dentro de otra cosa.
- **Lluvia:** la lluvia se ve igual; cambian los sonidos de gotas en hojas y charcos, el goteo y la lluvia sobre calle, hojas, chapa y agua (`tools/sonidos_lluvia/generar.py`, créditos en `CREDITOS.md`).
- **Coches:** los que andan tal como los encuentras pasan de 13-17 % a 26-30 % según el modelo; los destrozados bajan de 40 % a 33 %. El tanque de los que andan trae de media 45 % (antes 36 %) y la nafta rinde 1,5 veces más (`RINDE` en `datos/vehiculos.gd`; también las baterías de los eléctricos).
- **Cómo probarlo:** empezar una partida nueva. Fumar con el revólver y con la escopeta de dos caños en la mano, en primera persona. Rozar postes, esquinas y coches en bici. En el menú F2, `choques_suaves` apagado vuelve a los choques de antes.
- **Comprobado (sin ventana, `tools/pruebas_choques/probar.gd`):** manos y guantes con todas las armas, y choques de coche en tres sitios distintos del mapa fijo y de bici en dos, sin fallos. Fotos: `_capturas_manos_y_choques/`.
- **Sin comprobar:** nadie escuchó todavía los sonidos nuevos. La duración de la nafta sale de la cuenta, no de manejar hasta vaciar el tanque. Tampoco el online, disparar desde el coche en primera persona, el mando ni Windows. Rendimiento sin medir, por pedido de Pablo.
- **Ojo online:** el estado de los coches sale del mapa, así que todos necesitan esta misma versión. La red sube a la 20 (`VERSION` en `scripts/red.gd`), junto con el mundo lleno.
- **Detalles que quedan:** con el revólver se ve una tira de piel entre el guante y la manga. Los coches siguen atravesando las vallas, como antes.
- **Dudas para Conie:** ninguna.

## 30/12/2026 — Mundo lleno: ciudades, pueblos y rutas con cosas (ML-01, pedido por Pablo)
- **Qué cambió:** el mundo estaba vacío y ahora hay mucho más para encontrar, sin perder los tramos desiertos.
- **Cuatro ciudades de muchas manzanas:** Pyatiletka (6×5), Krasnozavodsk-12 (5×5), Dolgostroy (5×4) y Ocheredgrad (4×4), lejos una de otra, con bloques de viviendas, comercios, mercado y plazas.
- **Doce pueblos más**, caseríos, comedores de ruta y casas de campo.
- **Rutas y caminos:** autos sin nafta o en la zanja, bicis tiradas con lo que llevaban, paradas de colectivo, puestos de venta, carga caída, carteles, cercas y basura.
- **Campo:** campamentos, cosecha de heno a medio hacer, autos perdidos y botín.
- **Cuánto más:** en la misma muestra de terreno (1461 parcelas de 64 m, mapa 7) se pasó de 29 a 64 autos, de 0 a 39 bicis, de 14 a 133 escenas y de 143 a 293 sitios con botín. Tres de cada cuatro parcelas siguen sin nada de eso.
- **Cómo probarlo:** empezar una **partida nueva** (las guardadas siguen con su mapa) y mirar el mapa. En el menú F2, el interruptor `mundo_lleno` lo apaga; también hace falta partida nueva. Online, todos necesitan esta versión (la red es la 20).
- **Comprobado (sin ventana):** `tools/caminos/revisar.gd` con el interruptor prendido (mapas 7 y 23) y apagado (mapa 7), sin errores de código; apagado, la red de caminos queda igual que antes. El mapa 23 y el apagado se corrieron antes del último ajuste (más autos en los caminos); después solo se repitió el mapa 7 prendido. Fotos y mapa en `_capturas_mundo_lleno/`.
- **Ojo:** la carga tarda unos 8 segundos más (de 28 a 36-38 s en esta computadora).
- **Sin comprobar:** jugarlo a mano, las bicis y los puestos de venta en foto, y el online entre dos computadoras. Rendimiento sin medir, por pedido de Pablo (queda como ML-02).
- **Visto de paso, sin tocar:** en la foto de la parada, el puesto de un cerro legendario parece flotar: se ve desde unos 400 m, pero el terreno solo se dibuja hasta unos 250 m. No se comprobó si pasa también con la cámara del juego.
- **Dudas para Conie y Pablo:** las calles de las ciudades no tienen infectados propios, solo los de dentro de las casas. ¿Las quieren llenas de infectados o tranquilas?

## 30/12/2026 — Todo lo de la noche, unido en main: versión 0.4.3 (pedido por Pablo)
- **Qué cambió:** se juntó el trabajo de todas las sesiones: montañas, túneles y calles nuevas; cerros con letras gigantes y mina; agua nueva; vehículos con peso, remolque y lancha; armas cuerpo a cuerpo y daño entre compañeros; zombies más listos; cargar gente al hombro y heridos; equipo legendario visible online; traje de la planta; radio con dos temas más; mejoras para computadoras lentas; y la página web, que ahora queda guardada en el repositorio.
- **Arreglos al unir:** vendar a un herido buscaba "Bandage" y la venda ahora se llama "Stickov Bandage"; el daño entre compañeros daba un error de tipo. Al entrar online, a veces se cortaba la conexión: ahora se espera 30-40 s (antes 3-8) para exigir respuesta rápida (`scripts/red.gd`). La causa es una sospecha, no está confirmada.
- **Cómo probarlo:** empezar una **partida nueva** para ver el mapa nuevo. Tocar `Q` carga o suelta a alguien; mantenerla abre la rueda de acciones. Online, todos necesitan esta versión (la red es la 19).
- **Sin comprobar:** dos computadoras de verdad online, mando, Windows y el rendimiento con todo junto.
- **Dudas para Conie:** ninguna.

## 30/12/2026 — El traje para entrar a la planta (TN-01 a TN-05, pedido por Pablo)
- **Qué cambió:** el juego tiene su gran objetivo. Guido quiere volver a trabajar en la planta dañada y para eso necesita un traje nuclear de siete piezas: capucha, chaqueta, pantalón, guantes, botas, tanque de aire y contador de radiación.
- **El traje:** blanco, con amarillo nuclear y un logo en cada pieza, hecho por nosotros para los seis cuerpos. La capucha es grande, con una ventanita.
- **Dónde están las piezas:** son raras y cada una sale en pocos sitios (milicia, cuarteles, fábricas, garajes, camiones militares, escuelas...). Ninguna está dentro de la planta. Fort Mullet da la chaqueta al unirte, o la deja Dwayne si muere.
- **Cómo te ayuda el juego:** cada pieza nueva avisa "PLANT SUIT n/7" y da una pista de la siguiente. La cartilla tiene la lista y la campaña una cuota nueva.
- **La planta:** sin las siete piezas puestas la radiación de dentro se multiplica por 8 y quita vida. Con el traje completo llega solo el 6 %. Llevarlas en la mochila no alcanza.
- **Cómo probarlo:** conseguir las piezas, ponérselas en el inventario y entrar a la planta. En el menú F2, el interruptor `traje_nuclear` lo apaga y vuelve a lo de antes.
- **Comprobado (sobre la mezcla con main, sin ventana):** `tools/traje_nuclear/probar.gd` (cuenta y avisa, los textos de qué falta, con y sin traje dentro de la planta, guardar y cargar) y `tools/aldeas/union.gd` (Fort Mullet y la chaqueta), las dos sin fallos. El traje se miró en fotos de estudio: `_capturas_traje_nuclear/`.
- **Ojo:** `union.gd` corrida en otro mapa, sin las variables que pide su cabecera, dio 4 fallos al unirse sin Duke. Lo más probable es que el perro estuviera caído (en ese caso el juego deja unirse sin él), pero no se confirmó.
- **Sin comprobar:** la lista de la cartilla no se vio en pantalla (las dos fotos con ventana se cortaron porque la computadora estaba muy cargada); tampoco la entrega de la chaqueta si muere Dwayne, las mangas en primera persona, el online ni cuánto cuesta juntar las siete jugando. Rendimiento sin medir, por pedido de Pablo.
- **Detalles que quedan:** la correa del tanque sobresale en un hombro; al enano se le ve un huequito bajo la chaqueta al andar; de lejos no se dibujan los guantes; quien ya estaba unido a Fort Mullet en una partida vieja no recibe la chaqueta (puede encontrarla o sacársela a Dwayne).
- **Dudas para Conie y Pablo:** ¿qué otras aldeas dan una pieza, y a cambio de qué? ¿El juego debe exigir también ir armado, o alcanza con lo peligrosos que son los infectados de la planta?

## 30/12/2026 — Se ve lo legendario que llevan los demás (LEG-3, pedida por Pablo)
- **Qué cambió:** jugando online, ahora se ve el exoesqueleto y la mochila cohete que lleva puestos otro jugador, la llama y el sonido cuando vuela, y su Laika-2 caminando al lado. Antes se los veía "sin nada" y volando porque sí.
- **Cómo funciona:** viaja junto con la posición de cada jugador, así que quien entra tarde también lo ve. Es solo dibujo y sonido: la batería, el daño y el ruido los sigue llevando su dueño. La Laika-2 de otro no se puede doblar.
- **Cómo probarlo:** partida entre dos; uno se pone el exoesqueleto o el cohete, o despierta a Laika-2, y el otro mira. Prueba sin ventana: `tools/pruebas_online/correr.sh legendarios_puestos` (con la máquina ocupada, `POCALIPTO_LENTA=3` delante, para que espere más).
- **Comprobado:** esa prueba con tres copias en la misma máquina, en los dos sentidos: ponerse, cambiarse de ropa, volar a la altura correcta, aterrizar, sacárselo, Laika-2, entrar tarde y un corte brusco. También que el exoesqueleto y el cohete propios siguen andando igual.
- **Foto:** `_capturas_legendarios/ajenos.jpg` (escena armada con los tres a la vez).
- **Ojo, corte al entrar (sin resolver):** a veces al invitado se le corta la conexión justo al entrar, vuelve al menú y entra de nuevo. Con las armas de mano ya unidas, `legendarios_puestos` falló dos veces seguidas por eso; después, tres entradas medidas con el mismo código no se cortaron. También pasó en una corrida de `mele` sin LEG-3. No se sabe la causa.
- **Sin comprobar:** entre dos computadoras de verdad. La prueba online anterior de los legendarios (`legendarios`) dio fallos en una corrida con la máquina muy cargada y no se repitió después. Rendimiento sin medir, por pedido de Pablo (LEG-4).
- **Dudas para Conie:** ninguna.

## 29/12/2026 · Dos temas electro en la radio (rama web-beta, pedido por Pablo)

- **Qué cambió:** la radio tiene dos canciones más, "Queue for the Bread" y "Your Money Is Our Money", de unos 2:40, electro house con frases sueltas cuando corta el ritmo. Están solo en inglés: con el juego en español suenan igual. También están en la radio de la página.
- **Ojo:** `tools/propaganda/integrar_discos.py` reescribe la lista de `datos/radio_canciones.gd`; si se vuelve a pasar, hay que agregar estas dos otra vez.
- **Cómo probarlo:** `B` en un vehículo cerrado, `E` en una radio de casa, o la de bolsillo desde la mochila (`I`). Pasan `tools/propaganda/probar_letra.gd` (53) y `tools/propaganda/probar_radio.gd` (16).
- **Peso:** 7 MB más.
- **Sin probar:** online y el rendimiento.
- **Dudas para Conie:** ninguna.

## 30/12/2026 — Agua nueva, ciudad partida en dos, lluvia que moja y ropa empapada (AG-01 a AG-04, pedido por Pablo)
Rama `agua-nueva`. Todo se prende y apaga en F2.

**El agua (`agua_blender`)**
- **Qué cambió:** las olas se simulan en Blender (`tools/agua/hornear_olas.py`) y quedan guardadas en `assets/agua/`: mar, lago calmo y las luces del fondo. El agua se tiñe con la profundidad, brilla con el sol y la luna, las crestas dejan pasar la luz y las ondas de lo que se mueve chocan entre sí. Sirve para mar, ríos, lagos, fuentes y piletas.
- Técnicas tomadas de tres proyectos MIT: están en `CREDITOS.md`.

**El mapa (`agua_entra`)**
- **Qué cambió:** el mar entra en la tierra: una ría, un canal que parte una ciudad en dos, seis lagunas (una con isla y monumento) y muelles con botes en las dos orillas. El puente de la ciudad está volado: hay que nadar, ir en bote o dar la vuelta por la ruta. También hay 13 piletas en vez de 6.
- **Cartel nuevo:** "THE BRIDGE IS NOT BROKEN / IT IS RESTING. SWIM, COMRADE".
- **Hace falta empezar una partida nueva.** Las partidas guardadas conservan su mapa de antes, y quien entra online usa el mapa del anfitrión. La versión de la red subió a 18.

**La lluvia (`lluvia_mundo`, `lluvia_vidrio`)**
- **Qué cambió:** se forman charcos de a poco y tardan en secarse; hojas y troncos se oscurecen, brillan y gotean. Hay sonidos nuevos de lluvia en charcos y en el agua. En el parabrisas se pegan gotas y los limpiaparabrisas andan solos con el motor en marcha, más rápido si llueve más. Sin batería se quedan trabados.

**Estar mojado (`mojado_pesa`)**
- **Qué cambió:** cada prenda chupa agua y pesa más (un tapado, hasta 2,8 kg). Empapado hasta el cuello son unos 7 kg: se corre 14 % menos, se gasta 30 % más de energía y se pasa mucho más frío. La pólvora húmeda falla hasta en 12 % de los tiros y la luz del celular titila. Se seca con el tiempo, más rápido bajo techo y mucho más junto al fuego.
- **Indicadores:** se sumaron a los que ya había: "Soaked", "Drying" y "Wet gear" en la pantalla, y el agua en STATUS, en el peso y en la ficha de cada prenda. De paso se arregló la barra WETNESS, que estaba siempre casi en cero.

- **Cómo probarlo:** partida nueva; ir a la costa. F7 elige el clima (lluvia o tormenta). Subir a un coche y arrancar para ver los limpiaparabrisas. Meterse al agua y salir; Tab y después 5 (STATUS) o 1 (WEAR). F2 para comparar con y sin.
- **Comprobado:** el juego carga sin errores de código, sin ventana, y el canal, los barrios, el puente volado, las 13 piletas, las lagunas y la isla están donde deben. Sin `agua_entra` sale el mapa de antes. Peso, frío, tiros fallados e indicadores: su prueba da 0 fallos. Fotos en el juego: mar de día y con luna, canal con y sin lluvia, puente volado, isla y pileta; las del parabrisas y los charcos son de un estudio de prueba.
- **Sin comprobar:** jugarlo de punta a punta, cómo suena, el online, la versión web, los 32 vehículos uno por uno, y cargar una partida vieja de verdad. Rendimiento sin medir, por pedido de Pablo.
- **Falta:** una prenda mojada que se tira al suelo se olvida de que estaba mojada; secarse al fuego necesita el interruptor del frío; el mapa de papel dibuja entero el puente volado.
- **Decidido por Pablo:** el puente de la ruta principal queda sano, para que siempre haya un paso en coche.

## 30/12/2026 — Cargar gente al hombro (CG-01, pedido por Pablo)
- **Qué cambió:** se puede levantar, llevar al hombro como un militar y soltar a heridos, aliados, cualquier superviviente, rivales y zombies. Con peso encima caminas más despacio (×0,74), corres menos y haces más ruido. El código está en `scripts/modulos/cargar.gd`.
- **Si se resiste, te pega:** cada 2 o 3 segundos, 6 de daño un superviviente, 8 un rival, 7 un zombie (los radiactivos además contagian). Los aliados y los heridos no hacen nada. Llevarse a alguien que no es aliado le baja la confianza, y agarrar a uno de un grupo rival pacífico vuelve hostil al grupo.
- **Heridos (nuevo):** un aliado que se queda sin salud cae herido en vez de morir; los demás, 6 de cada 10 veces. Con zombies cerca se desangra en 3 minutos; en un sitio tranquilo se recupera solo. Con una venda (E) se levanta al momento.
- **Aliados y perro:** dejan en paz al zombie que alguien lleva encima.
- **Aldeas:** su gente también se puede herir, cargar y curar. Si te llevas a uno que no es aliado ni está herido, responde toda la aldea.
- **La cara se ve (pedido por Pablo):** el cuerpo quedaba pegado al cuello y tapaba la cara del que carga. Ahora va más afuera y más bajo, apoyado en el hombro, y el brazo cruza por delante de las piernas para sujetarlas.
- **Online:** funciona en compañía y la versión de la red sube a 19: todos tienen que tener el mismo juego.
- **Cómo probarlo:** acercarse a alguien y un toque corto de Q; otro toque para bajarlo. Mantener Q sigue abriendo la rueda de acciones (comparten tecla). Con mando, mantener apretado el stick izquierdo. Se apaga en F2 ("cargar" y "heridos").
- **Comprobado, con todo main junto (caminata nueva, cigarros y armas de mano):** sin ventana, aliado, hostil, herido, venda, zombie, la tecla `Q` y las aldeas; online con anfitrión e invitado, 3 de 3 bien. Con fotos en el mundo: aliado, herido y zombie al hombro, caminando y corriendo.
- **Ojo:** en una prueba online anterior, con la máquina muy cargada, el invitado soltó al herido antes de tiempo. No se repitió y no se encontró la causa; `tools/cargar/online.gd` ahora escribe cada cambio, para verlo si vuelve a pasar.
- **La prueba de la rueda** (`tools/pruebas_rueda/probar.gd`) falla a veces, con o sin este cambio (2 de 4 con la rueda de main, 3 de 4 con esta): si la máquina va lenta, el toque simulado de ← dura más de 200 ms y cuenta como mantener. Con toques rápidos pasa. Ahora la prueba escribe cuánto duró.
- **Sin comprobar:** cargar a un rival, un mando de verdad, la primera persona (al cargar se ocultan las manos vacías), otros cuerpos y el rendimiento (sin medir, por pedido de Pablo).
- **No se puede todavía:** cargar a otro jugador online ni meter en un coche a quien llevas.
- **Dudas para Pablo:** ¿quieres poder meter al cargado en el coche? ¿El daño del que se resiste está bien o es poco?

## 30/12/2026 — Zombies listos (ZI-01…ZI-05, pedido por Pablo) — en curso
- **Qué cambió:** módulo nuevo `scripts/modulos/astucia.gd`; el planteo completo está en `PLAN_ZOMBIES.md`. Los zombies se esconden y saltan, se hacen los muertos y te agarran al pasar, te rodean, te abrazan por la espalda, se cuelgan de una pierna mientras corrés y te roban el arma. Treparse al auto queda igual.
- **Para sacárselos de encima:** F varias veces o Espacio. Al ladrón, un golpe o un tiro y suelta el arma. Todo agarre termina solo.
- **Para perderlos:** te olvidan a los 4 segundos de no verte; en lo oscuro, agachado y sin luz, a los 2. Corriendo les ganás a todos.
- **Cómo probarlo:** acercarse a varios zombies y dejar que lleguen por atrás. `zombis_astutos` en el menú F2 apaga todo, y hay un interruptor por truco.
- **Comprobado (sin ventana):** abrazo, pierna, robo, emboscada, falso muerto, rodeo y el interruptor apagado, sin fallos en `tools/pruebas_zombis/prueba_astucia.gd`. Repetido el 30/12 con helicóptero, legendarios, edificios que se rompen y habilidades ya unidos: 32 comprobaciones, 0 fallos. Después entraron el tratamiento visual, la caminata natural, los cigarros y las armas de mano, y con ellos falta repetirlo.
- **Sin comprobar:** cómo se ven las posturas (todavía no hay ninguna foto). Perderlos de vista hay que volver a medirlo: una de las mediciones contaba un agarre como "perdido", y en `prueba_sigilo.gd` un zombie volvió a encontrar al jugador quieto a los 19,5 segundos. Online no se probó jugando, solo se revisó el código: los agarres y el robo le pasan únicamente al anfitrión, así que un invitado no queda trabado, pero tampoco lo agarran. El invitado puede ver de pie a un falso muerto o a uno colgado de la pierna del anfitrión. El rendimiento quedó sin medir, por pedido de Pablo.
- **Ojo al unir:** la carpeta principal tiene cambios de otra sesión en `enemigo_3d.gd`, `jugador_3d.gd`, `mundo_3d.gd` y `fisica.gd`.

## 30/12/2026 — Fumar bien: agarre, humo y coolness (CI-01, pedido por Pablo)
- **Desde el principio:** Guido empieza la partida nueva con 8 cigarrillos en la mochila. El objeto, la tecla y el mechero ya existían.
- **Coolness:** encender da +2, cada calada +1 y terminarlo +3. Sale en pantalla con un ícono de gafas y tiene rangos: Uncool, Almost cool (10), Cool (30), Bus stop legend (75), Smooth operative (150) y People's icon (300). Se guarda con la partida. Por ahora no ayuda en nada.
- **La mano:** el cigarrillo va entre el índice y el medio, en primera y tercera persona, y no se suelta en todo el gesto. Encender dura 2,75 s y cada calada 2,5 s.
- **El humo y el fuego:** brasa que se aviva al pitar, ceniza, llama de mechero nueva, un hilo fino que sube de la punta y una bocanada al soltar el aire. El hilo se desvanece si la mano se mueve rápido. Está en `scripts/3d/vicios/humo_cigarro.gd` y cuatro shaders propios (`brasa`, `llama_mechero`, `humo_cigarro`, `hilo_humo`); nada de fuera.
- **Cómo probarlo:** partida nueva, tecla 4 (o "Smoke" en el inventario). Quedarse quieto y esperar: las caladas salen solas.
- **Comprobado:** sin ventana (`tools/cigarros/cuentas.gd`): los 8 cigarrillos, la coolness al encender, pitar y terminar, el dato en pantalla, y guardar y cargar. Con fotos de estudio (`tools/cigarros/estudio.gd`, partes `humo` y `humofp`): el agarre, la brasa y el humo en las dos vistas.
- **Visto dentro del mundo:** de día (10:00) y de noche (23:00), en las dos vistas, con `tools/cigarros/probar.gd`: gestos, humo y el ícono de gafas en pantalla. De noche la brasa se veía apagada y la llama blanquecina, y se corrigió: ahora son naranjas, y en tercera persona el resplandor de la calada asoma entre los dedos. Ojo si se tocan esos colores: el filtro de imagen del juego (AgX) vuelve blanco cualquier naranja demasiado fuerte.
- **Repetido al unir con main:** la comprobación sin ventana y las fotos en primera persona, sin errores.
- **Sin comprobar:** jugando online, y si los shaders nuevos se precalientan al cargar. Rendimiento sin medir, por pedido de Pablo.
- **Duda:** ¿para qué va a servir la coolness?

## 30/12/2026 — Vehículos con peso, soga para remolcar y tráiler con lancha (VR-01 a VR-04, pedido por Pablo)
- **Qué pasaba:** todos los vehículos se manejaban igual, como carritos de golf: sin peso ni inercia, la suspensión no se veía, las ruedas casi no se notaban girar, y las luces y el sonido eran muy básicos.
- **Manejo:** cada vehículo tiene su peso, motor con cambios, tracción (delantera, trasera o 4x4) y agarre por eje (`datos/manejo.gd`, `scripts/3d/vehiculos/peso_vehiculo.gd`). Se hunde de cola al acelerar, clava la trompa al frenar, se inclina en las curvas, derrapa y trepa según su tracción.
- **Se ve:** suspensión que trabaja en cada rueda, cubiertas y llantas nuevas que giran, y faros, luces traseras, de freno y halos nuevos.
- **Sonido:** motores por tipo que siguen las vueltas y los cambios (`datos/motores.gd`, `assets/audio/motores/`), más amortiguadores, caja y rodar en tierra. Los eléctricos conservan el sonido anterior.
- **Soga ("Tow rope"):** se fabrica con 4 telas y 1 alambre, o se encuentra en talleres, garajes, puertos y autos. La mayoría de los vehículos tiene gancho y el juego avisa cuando se puede atar.
- **Tráiler con lancha:** se engancha, se levanta la lanza a mano y se lleva caminando, se inclina la cama con manivela, y en el agua la lancha flota y se suelta. También se vuelve a cargar con el malacate. Hay uno en el patio de pruebas y en una de cada tres orillas de lago.
- **Online:** subió la versión de la red a 18: todos tienen que tener el mismo juego.
- **Cómo probarlo:** en el patio de pruebas de vehículos. **Espacio** es el freno de mano (para derrapar). **G**, a pie junto al gancho: atar o desatar la soga, enganchar el tráiler, levantar la lanza, manivela y malacate. En **F2** se prende y se apaga todo junto, o por partes (peso, suspensión, ruedas, luces, sonido, remolque).
- **Comprobado:** banco de manejo con todos los vehículos (aceleración, frenada, derrape, trepada); soga con tres parejas; tráiler de culata al agua, lancha afuera y cargada otra vez; interruptores cambiados en marcha; salto; reinicio del patio; 140 tráileres de orilla en 6 mapas, ninguno se mueve solo. Fotos de día y de noche.
- **Sin comprobar:** el sonido de oído (solo medido), online entre dos computadoras, y el rendimiento sin medir, por pedido de Pablo (VR-05).
- **A saber:** se frena en casi el doble de distancia que antes, a propósito. A fondo y con todo el volante, la SUV, el golf y la salchicha vuelcan (ya pasaba). Con más de 0,8 m de agua el motor se ahoga y hay que sacar el auto a la rastra. Si el remolcado pesa mucho más que el que tira (tractor con bus), en recta va, pero al doblar se cruzan y quedan trabados.
- **Dudas para Pablo:** ¿la frenada larga se siente bien o la acortamos? ¿Algún motor suena mal?

## 30/12/2026 — Caminar y correr más natural (CN-01, pedido por Pablo)

- **Qué cambió:** las personas (Guido, los supervivientes, los rivales y los otros jugadores online) ya no andan con las piernas abiertas ni tiesas. Pisan con los pies más juntos, la cadera acompaña, la espalda va suelta y algo inclinada, y los brazos cuelgan y se balancean al revés que las piernas, con el codo flojo. Al correr se inclinan más y doblan los codos. Cada cuerpo lo hace un poco distinto (a los panzones los brazos les cuelgan por fuera de la panza). Los infectados siguen andando como antes.
- **Primera persona:** con las manos vacías, al caminar asoman apenas las manos, una y otra, al ritmo de los pasos; al correr suben algo más, con el puño cerrado. Quieto o con algo en la mano no aparecen.
- **Dónde está:** `scripts/3d/zancada.gd` (piernas y cadera), `scripts/3d/postura_natural.gd` (espalda y brazos) y `scripts/3d/manos_andando.gd` (primera persona).
- **Cómo probarlo:** caminar con WASD, correr con Shift, y V para cambiar de vista. Se prende y se apaga en el menú F2, "Natural walk" (`andar_natural`).
- **Comprobado:** fotos en el juego de antes y después (de frente y en primera persona) y en un estudio vacío (`tools/pruebas_pasos/estudio.gd`: Guido, un gordo y un flaco). El mundo carga sin errores de estos archivos. La velocidad es la misma y los pies no patinan más que antes.
- **Sin comprobar:** rendimiento sin medir, por pedido de Pablo. Tampoco se probó online con dos jugadores ni en cuestas.
- **De dónde salió:** datos generales de la marcha humana (ancho del paso, giro de la cadera, balanceo de los brazos). No se copió ninguna animación ni código, así que no hay nada que añadir en `CREDITOS.md`.
- **Dudas para Pablo:** ninguna. Pablo vio las fotos y dio por buenas las manos en primera persona.

## 30/12/2026 — Cerros que se suben, con letras gigantes y una mina (CE-01, pedido por Pablo)
- **Qué cambió:** cada mapa tiene ahora tres cerros (como mucho; si no encuentra sitio, menos), de unos 40 a 105 metros de alto. Lugar, altura, nombre y edificio de la cima salen de la semilla del mapa. Se suben por una calle en S que nace en la carretera.
- **En la subida:** construcciones chicas y carteles. **En la cima:** letras gigantes con el nombre del pueblo (NYETLYWOOD, VODKAGRAD, QUEUEGRAD...), pararrayos, tanque de agua, vallas de propaganda y un edificio distinto: torre de radio, observatorio o monumento.
- **De noche:** las letras brillan (menos una, fundida a propósito) y las balizas rojas laten.
- **La mina:** en un costado, "ШАХТА No 7 — Closed. Also, it never existed". Se entra caminando y recorre el cerro por dentro, con vías, pasillos y salas grandes.
- **Online:** la versión de la red sube a 15, porque el mapa cambia: todos tienen que tener el mismo juego.
- **Cómo probarlo:** empezar una partida nueva. El cerro más cercano queda a unos 450 metros del barrio. Interruptor "cerros" en el menú F2 (pide reiniciar).
- **Comprobado:** en un mapa, sin ventana (`tools/cerros/comprobar.gd`): la calle pega con el suelo y no tiene saltos, y en las tres minas el piso, las paredes y los pasillos están bien. Con fotos de día, con nieve y de noche.
- **Sin comprobar:** subir jugando, a pie o en coche; otros mapas; jugar online; las balizas latiendo en movimiento. Rendimiento sin medir, por pedido de Pablo.
- **Con la rama `calles-montanas`:** todavía no se probaron juntas. El empalme con la carretera se apaga solo si están las calles nuevas (`acceso()` en `scripts/modulos/cerros.gd`). La que se una segunda tiene que subir la versión de la red a 16.
- **Dudas para Pablo:**
  - En una partida guardada vieja, un cerro podría caer encima de algo que el jugador construyó. ¿Mejor que solo salgan en partidas nuevas?
  - La mina no tiene enemigos. ¿Ponemos?
  - Los cerros no aparecen en los mapas del juego. ¿Los marcamos o que se descubran?
  - Donde cae un cerro se quitan los carteles de propaganda sueltos de la ruta.

## 30/12/2026 — Tratamiento visual "Chernóbil" (IMG-01, pedido por Pablo)
- **Qué cambió:** la imagen del juego tiene un acabado nuevo: colores apagados y verdosos, esquinas más marcadas, un poco más de niebla, brillo suave en las luces, bordes oscuros y grano de película. No se añadió nada al mundo. Pablo lo eligió entre tres opciones con capturas.
- **Cómo probarlo:** entrar a una partida; ya viene prendido. Con `F2`, en "Look & HUD", la fila "Chernobyl look" lo apaga y lo prende para comparar. También se puede abrir el juego con `POCALIPTO_TRATAMIENTO_VIEJO=1`.
- **Cómo está hecho:** `scripts/3d/tratamiento.gd` tiene todos los valores juntos, y `shaders/tratamiento.gdshaderinc` hace el color. Va debajo de los textos y los iconos, así que no los tiñe. En calidad gráfica baja se usa una versión más liviana, que solo hace color, viñeta y grano.
- **Comprobado (calidad alta, antes de unir los edificios destructibles):** `tools/capturas_luz/tratamiento.gd` saca fotos con y sin el tratamiento (día, noche, lluvia y primera persona) y revisa que al apagarlo todo vuelva a como estaba. Fotos en `_capturas_tratamiento_visual/`.
- **Sin comprobar:** la versión liviana de calidad gráfica baja (la prueba se cortó al cargar), las fotos sobre el main más nuevo (solo se importó, sin errores) y cuánto cuesta en fotogramas por segundo (IMG-02).
- **Dudas para Conie:** ninguna.

## 30/12/2026 — Montañas, túneles y una red de caminos que sigue el terreno (CA-01, pedido por Pablo)
- **Montañas:** hay macizos de hasta unos 110 m. Los caminos doblan porque buscan la ruta más barata: rodean la ladera, suben en zigzag, van por riscos con quitamiedos y, si rodear sale muy caro, cruzan por un túnel.
- **Cuatro clases de camino:** carretera principal, secundaria más angosta, camino de tierra con huellas y sendero apenas marcado para ir a pie. El campo sigue igual, con muchos más caminos de tierra.
- **Todo conectado:** los pueblos y lugares quedan unidos en una sola red. La semilla del mapa la decide entera, así que cada partida tiene la suya.
- **Seis pueblos con trazado propio:** cruces con plaza, un asentamiento obrero y tres aldeas de calle con huertas ("Lower Potatoes", "Tikhaya Ochered", "Glory to the Ditch"...).
- **Semáforos** en algunos pueblos y cruces, y **túneles** con bóveda, lámparas y cartel. Dentro no llueve, no nieva ni entra el sol, y el monte de encima se abre para que la cámara te vea.
- **Mapas:** el grande, el de papel y el minimapa dibujan los caminos nuevos.
- **Interruptor:** "calles_nuevas" en el menú F2. Se decide al empezar una partida nueva; las guardadas siguen con sus calles de antes.
- **Online:** la versión de la red sube a 15 y el anfitrión manda qué calles usar.
- **Cómo probarlo:** empezar una partida NUEVA, abrir el mapa (J) y seguir una carretera hacia la montaña. No hay teclas nuevas.
- **De dónde sale la idea:** de dos trabajos de investigación sobre caminos procedurales y uno sobre aldeas (están en `CREDITOS.md`). El código es propio.
- **Comprobado:** con Godot sin ventana, el mapa fijo y las semillas 7 y 23: cargan sin errores de script y todos los pueblos y caminos quedan unidos en una sola red. El mapa fijo y la semilla 7, repetidos, dan exactamente la misma red (hace falta para jugar online). Con `calles_nuevas` apagado cargan las calles de antes. Fotos de día de túnel, portal, risco, curvas, semáforo, sendero y pueblos.
- **Sin comprobar:** jugar una partida de verdad (a pie o en vehículo) por estos caminos, jugar online, cómo se ve de noche, y el rendimiento (sin medir, por pedido de Pablo). Calcular la red alarga la carga: unos 5 segundos en una medición con la computadora ocupada.
- **Falta:** las carreteras principales con curvas todavía no llevan escenas, cercas ni basura al costado. Donde dos caminos se pisan se nota algún corte en el dibujo.
- **Al juntar ramas:** `cerros` (montañas para explorar) y `agua-nueva` tocan los mismos archivos (`relieve.gd`, `mundo_grande.gd`, `mundo_vivo.gd`); hay que conservar los dos enganches. `agua-nueva` también cambia `suelo.gdshader` y `carretera.gdshader`, y tiene un puente volado (`roto`) que esta red no debe contar como cruce. Las dos ramas juntas no están probadas: ahí hay que correr `tools/caminos/revisar.gd`. `cerros` también usa la versión 15 de la red: la que entre segunda pasa a 16.
- **Dudas para Pablo:** ¿110 m de alto está bien o las querés más bajas? ¿Los senderos se notan lo justo?

## 30/12/2026 — Helicóptero soviético (VH-16, pedido por Pablo)
- **Qué cambió:** existe el "Kolibri-2 Air Taxi", un helicóptero chico, soviético y viejo. Lleva 2 personas y solo 4 huecos de carga.
- **Dónde está:** perdido en claros del campo, uno cada 1,4 km más o menos (unos 50 en todo el mapa de 10 × 10 km). Le faltan una o dos piezas y tiene entre 5 y 14 % de combustible.
- **Cómo se maneja (como GTA V en PC):** `W` sube, `S` baja, `A` / `D` giran. En el teclado numérico, `8` / `5` inclinan adelante y atrás, y `4` / `6` a los lados; las flechas hacen lo mismo. `V` cambia entre la vista de arriba y la cabina. Se cambian en Options > Controls. Si se sueltan las teclas, se queda quieto en el aire.
- **Combustible:** el tanque lleno dura unos 2 minutos y medio en el aire. Se llena igual que un auto. Si se acaba, el rotor frena la caída: se llega al suelo con daño, no explota.
- **Mecánica:** batería, radiador, pieza de motor y chapa, igual que los autos y con los mismos repuestos. No tiene ruedas. El panel muestra un bastidor propio con un motor en estrella.
- **Sonido (VH-17):** una grabación real hecha en la cabina de un helicóptero en vuelo (Fredrik Johansson / Sounds of Changes, CC BY). Pablo dio el sí para bajarla. Es un tramo de 8,8 s que se repite; sube de tono y de volumen con las palas.
- **Límites:** no pasa de unos 30 m de altura y no deja bajarse en el aire.
- **Cómo probarlo:** menú > Vehicle yard; está en la pista, cerca de los cargadores.
- **De dónde sale la física:** de la librería MIT de fbcosentino (ver `CREDITOS.md`), adaptada a nuestros vehículos.
- **Comprobado:** un vuelo completo en el patio sin ventana (despegar, quedarse quieto, avanzar, girar, aterrizar, quedarse sin combustible), que la grabación suena y sigue a las palas en ese vuelo, que aparece en el mapa con piezas de menos, y fotos en el campo, en el aire y del panel.
- **Sin comprobar:** en línea entre dos, con mando y de oído (cómo suena la grabación y si se nota la unión al repetirse). Rendimiento sin medir, por pedido de Pablo.
- **Dudas para Conie:** ninguna.

## 30/12/2026 — Los legendarios con dos jugadores (LEG-2, pedida por Pablo)
- **Qué se probó:** una partida con anfitrión e invitada, y una tercera persona que entra tarde. Aparecieron tres fallos, ya arreglados:
  - Si un invitado se iba con un objeto apoyado, el objeto desaparecía. Ahora queda en el suelo y también se guarda con la partida.
  - Al pasarle a otro un objeto a medio gastar, volvía a tener todos los usos. Ahora los usos viajan con el objeto, y el golpe del Sputnik es uno por día para todos.
  - Si un golpe despertaba a un infectado que bailaba, el invitado lo seguía viendo bailar. Ahora lo ve parar.
- **Comprobado online, sin fallos:** los mismos diez lugares para todos, un cofre abierto a la vez da un solo objeto, y funcionan desde el invitado el clima, la bobina, el samovar, el acordeón, Laika-2, la fotocopiadora, el Sputnik (mata a un infectado común) y la valija.
- **Cómo probarlo:** `tools/pruebas_online/correr.sh legendarios`. La prueba de un jugador (lugares y guardar) también se repitió.
- **Sin comprobar:** el exoesqueleto y el cohete online, dos ordenadores de verdad por internet (las copias corren en el mismo Mac, sin imagen), un mando y el rendimiento (sin medir, por pedido de Pablo).
- **Límite que sigue:** no se ve el exoesqueleto, el cohete ni la Laika-2 de los demás.
- **Dudas para Conie:** ninguna.

## 30/12/2026 — Diez objetos legendarios en la cima de los cerros (LEG, pedida por Pablo)
- **Qué cambió:** hay diez objetos muy buenos y muy raros: **uno de cada uno por mapa**. Están en cerros nuevos de unos 50 m, lejos de casa (en el mapa de prueba, entre 1,2 y 4 km). Arriba hay una torre de radio, un tanque de agua, un puño gigante, un trampolín de esquí o una cápsula espacial caída, con una luz roja que se ve de lejos, guardianes y un cofre rojo. Romper el sello lleva 6 segundos quieto.
- **Los diez:**
  - *Red October Sky*: cambia el clima (3 usos).
  - *Comrade Volt*: electrocuta a los infectados a 9 m durante 40 s.
  - *Sputnik-K Uplink*: golpe desde el espacio a los 20 s, uno por día.
  - *Stakhanov-5*: exoesqueleto; 4 minutos de velocidad, golpe triple y mucha carga.
  - *Eternal Tea Reactor*: samovar nuclear que cura todo (5 usos). Si se derrama, hay fuga.
  - *Comrade Bayan*: acordeón; a 25 m todos bailan 30 s.
  - *Laika-2*: perra robot que muerde y avisa hacia dónde hay otro legendario (12 minutos).
  - *Gagarin Rocket Pack*: volar 45 s, cuidando el calor.
  - *Little Comrade*: valija nuclear, un solo uso. Mata todo a 60 m y da 60 s para correr.
  - *People's Photocopier*: duplica algo de la mochila (3 copias; no copia legendarios).
- **Son complicados de usar:** se apoyan en el suelo y tienen de 2 a 4 pasos (materiales, bombear, sintonizar, equilibrar, códigos, ritmo). El juego no se para mientras tanto. Si cierras el panel, lo hecho queda.
- **Cómo probarlo:** solo hay lugares en una **partida nueva**. En `F2`: "Go to: legendary …" lleva a cada cerro, "Legendary: drop all 10 around you" los tira al suelo y "Legendary: drop the materials they need" da los materiales. `E` operar, `R` guardar; en el panel `A/D/W/S` o flechas, `E` y `Esc`. Con el cohete, `Espacio` vuela. Con el cohete o el exoesqueleto, `R` suelta calor y mantenerla los saca. Mapa fijo: `POCALIPTO_SEMILLA=252097`.
- **Para apagarlo:** en `F2`, "World: legendary items on the high hills (new game)".
- **Cómo está hecho:** `scripts/modulos/legendarios.gd`, `scripts/3d/legendarios/`, los pasos en `datos/legendarios.gd` y los modelos en `_referencias/blender/legendarios/objetos.py`. La versión online sube a 17: los dos jugadores necesitan la misma versión.
- **Comprobado:** `tools/legendarios/probar.gd`: los diez paneles y sus efectos, subir y abrir el cofre en los cinco tipos de lugar, y guardar y cargar. Los cerros, en cuatro mapas distintos. Todo sin fallos. Fotos en `_capturas_legendarios/`.
- **Sin comprobar:** una partida online, un mando de verdad y cuánto daño hace el golpe del Sputnik. Rendimiento sin medir, por pedido de Pablo; en las pruebas con fotos hubo tirones de cerca de 1 segundo al estallar la valija y con la bobina, y no se sabe si son por las fotos.
- **Límites que se conocen:** online no se ve el exoesqueleto, el cohete ni la Laika-2 de los demás. Un invitado que se va con un objeto apoyado en el suelo podría perderlo.
- **Dudas para Conie:** ¿está bien uno de cada uno por mapa? ¿Y que la valija mate también a quien la usa si no corre?

## 30/12/2026 — Habilidades y destrucción, juntas en una sola versión (pedido por Pablo)
- **Qué cambió:** la rama `destruccion` tiene ahora también las habilidades, encima de lo último de `main`. La pestaña SKILLS y la frase sobre el personaje usan los colores de la cartilla de papel.
- **Online:** la versión de la red pasa de 16 a 17, porque los edificios rotos mandan mensajes nuevos. Ojo: la rama `legendarios` también usa el 17; al juntarlas hay que pasar al 18.
- **Cómo probarlo:** romper una pared (F2 tiene el kit de explosivos), y después Tab y 6 para ver las habilidades.
- **Comprobado:** las pruebas de habilidades, de casas, de choques y de lugares, y online con dos juegos en la misma máquina, sin fallos. Fotos de SKILLS y STATUS.
- **Sin comprobar:** una partida larga, los sonidos de oído, online con dos ordenadores y el rendimiento.

## 30/12/2026 — Edificios destructibles (DT-01 a DT-08, pedido por Pablo)
- **Qué cambió:** los edificios se rompen con explosivos y con choques de auto. El agujero es de verdad: se entra, se mira y se dispara por ahí, y los infectados también pasan. Con varios misiles el edificio entero se viene abajo y queda un montón de escombros.
- **Con qué:** lanzamisiles (`Glasnost rocket launcher`), dinamita, granada, carga que se pega a la pared (`Urban planning satchel`) y maza. Se encuentran en el botín; la dinamita, la carga y los cohetes también se fabrican. Las balas gastan la madera de a poco, pero no abren hormigón.
- **Cómo se ve:** cada material se rompe a su manera (ladrillo a escalones, hormigón con hierros, madera astillada, chapa), con polvo, fuego, humo, hollín y pedazos con física. Al derrumbarse, las paredes caen con su propio dibujo y pintura. Fotos en `_capturas_destruccion/`.
- **Cómo probarlo:** en la partida, `F9` > Main > "DEMOLITION KIT" da todo de una vez. Apuntar a una pared y disparar; o entrar con un auto a buena velocidad. El interruptor "Destruction" de ese menú lo apaga.
- **Online y guardado:** los agujeros y los derrumbes son los mismos para todos y se guardan con la partida. Los pedazos sueltos los mueve cada ordenador por su cuenta.
- **Errores que ya estaban o salieron de paso:** el juego podía quedarse congelado al copiar la malla de una casa (`scripts/3d/casas/malla_casa.gd`); y los muebles volvían a tapar los agujeros.
- **Cómo está hecho:** `PLAN_DESTRUCCION.md`. El código está en `scripts/modulos/destruccion.gd`, `scripts/3d/destruccion/`, `scripts/3d/armas/explosivos.gd` y `scripts/red/red_destruccion.gd`.
- **Comprobado:** las pruebas de `tools/destruccion/` sin fallos en casas, tiendas, fábrica, gasolinera, garajes, puerto, aldea, lugares, muros y recinto: entrar por el agujero, choques, derrumbes, guardar y volver a cargar. También una partida online con dos juegos en el mismo ordenador (agujeros, dinamita, maza, cohete y choque iguales en los dos).
- **Límites:** los edificios bajo tierra no se rompen. Los muros largos se agujerean, pero no se derrumban como una casa. En casas de tronco o de hormigón el auto entra solo hasta la mitad. Lo que había en la azotea de un edificio derrumbado no vuelve al recargar. Una carga pegada a un pedazo de pared que desaparece puede quedar flotando.
- **Sin comprobar:** los sonidos (hechos por nosotros, nadie los escuchó todavía), online con dos ordenadores de verdad y el rendimiento, que no se midió por pedido de Pablo.
- **Dudas para Conie:** ¿los búnkeres también tienen que romperse, o quedan como único refugio seguro?

## 30/12/2026 — Habilidades: mejorás en lo que hacés (HA-01, HA-02 y HA-03, pedido por Pablo)
- **Qué cambió:** seis habilidades de 0 a 10 que suben solas con el uso: aguante (correr, nadar, trepar), puntería (disparar), boxeo (pegar), carga (mochila pesada), sigilo (agachado cerca de infectados) y aguantar golpes. La tabla de cuánto da cada una está en `PLAN_HABILIDADES.md` y los números, en `datos/habilidades.gd`.
- **Comer engorda:** más si comés sin hambre. Gordo corrés menos y te cansás más, pero pegás más fuerte y te duele menos. Se baja corriendo, nadando o pasando hambre.
- **Mejoras de un rato:** el vodka ahora también pega más y duele menos; el café recupera la energía más rápido; comer de más te deja lento un minuto.
- **La pantalla (Tab):** sobre el personaje, una frase de cómo estás y lo que te cambia por un rato, con su tiempo. En STATUS, la energía original y la lograda. Pestaña nueva SKILLS (tecla 6).
- **De paso:** el inventario medía mal lo mojado (de 0 a 100 en vez de 0 a 1) y casi nunca lo mostraba. Arreglado.
- **Cómo probarlo:** correr un minuto y abrir Tab, 6. El interruptor "habilidades" del menú F2 deja el juego como antes.
- **Comprobado:** `tools/habilidades/probar.gd`, 18 pruebas bien, con y sin ventana (cada habilidad sube con lo suyo, el tope es 10, se guarda y se carga, el vodka y el empacho hacen efecto, con el interruptor apagado queda como antes). La prueba del inventario, sin fallos. Con fotos a 1280×720: SKILLS, STATUS y BACKPACK. Después de la última foto sólo se juntaron 3 píxeles los números de SKILLS.
- **Sin comprobar:** jugando online, jugando un rato largo (si suben rápido o lento) y el rendimiento, por pedido de Pablo.
- **Dudas para Pablo:** al morir se borra la partida y con ella las habilidades: ¿querés que algo quede para la siguiente? Online, el daño extra de bala de un invitado no cuenta, porque lo calcula el anfitrión.

## 30/12/2026 — 16 armas de mano nuevas, con golpes que se sienten y fuego amigo (MELE, pedida por Pablo)
- **Qué cambió:** hay 16 armas de mano nuevas, modeladas por nosotros. Filos: cuchillo de cocina, bayoneta, cuchilla de carnicero, sable, espadón de teatro, hachuela y hacha de bombero. Cosas encontradas: palanca, hierro con hormigón, tabla con clavos, sartén, maza, palo de hockey, señal de tránsito, palo de amasar y sopapa.
- **Dónde salen:** cada una donde tiene sentido. El hacha de bombero en los bomberos, el palo de amasar en la panadería, el espadón y el sable en la casa de cultura, la bayoneta en lo militar, la sopapa en los baños. También en talleres, cocinas, tiendas, basura y vehículos.
- **Agarre y golpe:** hay seis estilos de golpe (tajo, revés, estocada, hachazo, mazazo y barrido). Seis armas son de dos manos y la mano izquierda se cierra sobre el mango, en primera y en tercera persona.
- **Zombies:** cada arma empuja, aturde, a veces tira al suelo y a veces espanta: el zombie retrocede un rato sin atacar. Matar a uno a golpes asusta a los de al lado. A los radiactivos se los empuja menos y no se asustan; los rivales y los cobradores tampoco se asustan.
- **Al recibir un golpe:** la cámara da un sacudón y un arco rojo dice de dónde vino. Se apaga en F2 ("Melee: camera kick, and red arcs…").
- **Fuego amigo:** online, un golpe a un compañero duele el 45 % de lo que le dolería a un zombie, con un tope de 30 de vida por golpe. La versión de red sube a 17: todos los que juegan juntos necesitan la misma versión.
- **Cómo probarlo:** buscar un arma en casas o talleres, elegirla (rueda del ratón o `Q` mantenida) y pegar con `F` (con mando, `□` / `X`). Para el fuego amigo, dos jugadores cara a cara.
- **Cómo está hecho:** números en `datos/armas.gd` (`GOLPE`), movimientos en `datos/golpes_estilo.gd`, botín en `datos/botin.gd`, mano izquierda en `scripts/3d/armas/mano_en_mango.gd`, arcos en `scripts/hud/golpe_recibido.gd`. Modelos: `_referencias/blender/armas/armas_mano.py`.
- **Comprobado:** `tools/pruebas_mele/probar.gd` (56 bien, 0 mal), `tools/pruebas_online/correr.sh mele` (dos juegos conectados pegándose, todo bien) y el inventario. Fotos en `_capturas_mele/`.
- **Ojo, no es de esta tarea:** `tools/pruebas_tiro/probar.gd` da a veces 1 mal de 33, un tiro a las piernas que cuenta como cuerpo. Medido aparte: 58 de 400 en el juego sin estos cambios y 42 de 400 con ellos. Además, la prueba de la rueda pasa, pero muestra un error en `scripts/3d/vehiculos/pose_sentado.gd:37`, un archivo que no se tocó; sin investigar.
- **En esa prueba** se cambiaron dos esperas que contaban fotogramas y ahora cuentan segundos.
- **Sin comprobar:** el rendimiento (sin medir, por pedido de Pablo), los rivales online y una partida real entre dos personas. Los supervivientes no reciben estos golpes.
- **Dudas para Conie:** ¿el fuego amigo duele mucho o poco? Se cambia con `PARTE_AMIGA` y `TOPE_AMIGO` en `scripts/red/red_mundo.gd`.

## 30/12/2026 — Letras propias para todo el juego (LETRAS, pedida por Cristian)
- **Qué pasaba:** los carteles y los menús usaban fuentes gratuitas muy vistas y parecían hechos por una IA sin cuidado. Cristian eligió las propuestas recomendadas de una página con ejemplos.
- **Qué cambió:** hay nueve letras dibujadas para Pocalipto, una por mundo: Plan (lo soviético), Cartilla (menús e inventario), Chapa y Plantilla (la planta), Oeste (Fort Mullet), Papel y Rotulador (Villa Consigna), Parador (gasolineras) y Garra (bandas y pintadas).
- **Carteles:** 67 carteles pintados con textos nuevos, todos en una sola imagen (`assets/carteles/carteles.jpg`). También cambian los afiches, los decretos, la parada, las etiquetas y las letras de las azoteas.
- **Menús:** los botones son cupones de papel y el inventario es una cartilla de racionamiento ("RATION BOOK").
- **Cómo probarlo:** abrir el juego y mirar el menú, Options y New game. En la partida, `Tab` abre la cartilla. Para las aldeas: `POCALIPTO_ALDEA=fort_mullet` o `villa_consigna`.
- **Cómo está hecho:** los trazos están en `tools/letras/`. `fuentes.py` crea las fuentes, `carteles.py` pinta los carteles y escribe `datos/rotulos.gd`, y `scripts/3d/rotulos.gd` los coloca. Si un edificio no tiene cartel pintado, escribe su nombre con la letra de su mundo.
- **Para cambiar un texto:** editarlo en `tools/letras/carteles.js` y pasar `python3 tools/letras/carteles.py`.
- **Comprobado:** `tools/pruebas_casas/letreros.gd`, `tools/inventario/probar.gd` y partidas con el mapa fijo y al azar, con las dos aldeas. Fotos en `_capturas_letras/`.
- **Sin comprobar:** la fluidez en el Mac (aquí no hay tarjeta gráfica) y una partida online.
- **Sin cambiar todavía:** los vehículos, los iconos de comida y muebles, las cosas del puerto, las estampas de la ropa y el "REAL COMMUNISM" del logo.
- **Dudas para Conie:** ninguna. Pablo tiene que aprobar los textos de Fort Mullet y Villa Consigna.

## 29/12/2026 — Rendimiento para computadoras lentas (R-10)
- **Qué cambió:** hay una calidad nueva, "Very low", y el juego baja la calidad solo si va muy lento. Además, en todas las calidades hace menos trabajo con lo que está lejos.
- **Resultado:** el procesador trabaja cerca de un 40 % menos en Very low que antes en High (barrio de noche, de 12,0 a 7,4 ms por fotograma). En High, entre un 8 y un 12 % menos.
- **Cuando va muy mal:** antes el juego se ponía en cámara lenta por debajo de 20 fps. En Very low ahora aguanta hasta unos 10, según el cálculo.
- **Cómo probarlo:** Options, calidad "Very low" y "Automatic quality". En el menú F2 cada mejora se prende y se apaga. F3 muestra los fps.
- **Comprobado:** la prueba de calidades da 0 fallos y el juego arranca y corre sin errores. La comprobación oficial **todavía no pasa la meta**: en High el peor 1 % va de 60 a 82 fps; en Very low va de 87 a 91, pero quedan tirones sueltos (de 0 a 7 en 30 segundos).
- **Sin probar: una PC lenta de verdad.** Todo se midió en esta Mac. Tampoco online a mano.
- **Se nota en Very low:** menos pasto, imagen algo menos nítida y, en primera persona, algo más de niebla.
- **Fallo que ya estaba:** en la casa `dacha_altillo` algún infectado se queda trabado en el pasillo. Pasa con las mejoras prendidas y apagadas (anotado en BACKLOG, R-12).
- **Detalle:** `PLAN_RENDIMIENTO.md`, sección 10.

## 29/12/2026 — Rueda de acciones para elegir arma, usar cosas y cambiar la radio (UI-RUEDA, pedida por Cristian)
- **Qué cambió:** una rueda con tres pestañas: armas, acciones (luz, teléfono, mapa, construir, fabricar, moneda, fumar, vodka, sentadilla, silbar, cuotas...) y radio. Cristian la eligió entre cuatro ejemplos. Solo sale lo que llevas o puedes hacer en ese momento, y con más de diez armas los golpes van en su propia pestaña.
- **Con el mando:** mantener `←` de la cruceta, apuntar con el stick derecho y soltar. `L1` / `R1` cambian de pestaña y `○` cancela. Un toque corto de `←` sigue siendo construir.
- **Con el ratón:** mantener apretada la rueda, apuntar y soltar. Girarla cambia de pestaña y el clic derecho cancela.
- **Con el teclado:** mantener `Q`, apuntar con el ratón o con `←` / `→`, y soltar. `↑` / `↓` cambian de pestaña y `Esc` cancela.
- **De paso:** la radio del vehículo no tenía botón en el mando; ahora se elige en la rueda. La tecla y el botón se cambian en Options > Controls ("Action wheel (hold)").
- **Ojo:** el juego no se para con la rueda abierta. Con el mando, mientras mantienes `←` el pulgar no está en el stick de andar.
- **La radio:** hoy ofrece encendida o apagada. Con las cuatro emisoras de la rama `web-beta` salen las cuatro solas, y también la radio de bolsillo.
- **Cómo está hecho:** `scripts/hud/rueda_acciones.gd`. Los dibujos del teléfono y el mapa son nuestros.
- **Comprobado:** `tools/pruebas_rueda/probar.gd` la maneja con eventos de mando, ratón y teclado, a pie y en un auto, y también con los archivos de radio de `web-beta`. Fotos en `_capturas_rueda/`.
- **Sin comprobar:** con un mando de verdad, online, la radio de bolsillo y el rendimiento en el Mac.
- **Dudas para Conie:** ninguna.

## 29/12/2026 — El menú principal con el mando (pedido por Cristian)
- **Qué pasaba:** con el mando se podía recorrer el menú, pero no elegir nada. Godot trae la cruceta y el stick para moverse, y ningún botón para aceptar ni volver.
- **Qué cambió:** en los menús ✕ acepta y ○ vuelve (`_teclas_de_menu` en `scripts/ajustes.gd`). La ayuda de abajo del menú principal enseña los botones del mando cuando se usa el mando. Al volver de "Play online" queda marcado ese botón, y no otro.
- **Cómo probarlo:** abrir el juego, moverse con la cruceta o el stick, ✕ para entrar y ○ para salir.
- **Comprobado:** con pulsaciones simuladas de dos mandos, Options, Credits, Play online y New game (brillo, decreto y personaje) hasta que empieza la partida.
- **También comprobado:** la pausa y sus opciones, junto con la rueda de acciones (`tools/pruebas_rueda/probar_menu.gd`).
- **Sin comprobar:** con un mando de verdad. El código de "Join" sigue necesitando teclado.

## 29/12/2026 — Fort Mullet: encontrarla y unirse, con su precio (AL-05)
- **Encontrarla:** de noche, a veces Earl tapa la radio oficial con un banjo y dice a cuánto y hacia dónde está la aldea. Desde la entrada salen huellas de ruedas enormes, con latas y alambrados con mechones rubios.
- **Unirse:** Rhonda te frena en la entrada, hay que caerle bien a la gente para que Duke te acepte, y Dwayne te ofrece el sombrero.
- **Lo bueno:** el sombrero, rebaja con Darlene y un encargo por día.
- **El precio:** las tiendas del Estado te cierran, la radio te llama traidor y el recaudador viene cada dos días. No se puede deshacer.
- **Todo hecho por nosotros:** el banjo y el sombrero (anotado en `CREDITOS.md`).
- **Textos PROVISIONALES: Pablo todavía no los vio ni los aprobó.** Son todos los de `datos/aldeas_textos.gd`, el nombre y las frases del sombrero, y los nombres y lo pintado en los vehículos. No hay ninguna voz grabada y no se graba nada hasta su sí. El cartel de llegada queda sin frase.
- **Cómo probarlo:** `POCALIPTO_ALDEA=fort_mullet`, menú F2, "Go to: Fort Mullet". Hablar y acariciar, con las teclas de siempre.
- **Comprobado:** `tools/aldeas/union.gd` lo recorre entero en tres mapas distintos, más fotos de las huellas, los mechones y el sombrero. `tools/aldeas/guardado.gd` guarda una partida, la vuelve a abrir y mira que sigas unido, que los muertos no vuelvan y que el vehículo que moviste esté donde lo dejaste.
- **Ojo:** las huellas no siempre llegan a la ruta. Si está a más de 420 m, o hay un lugar grande en el medio, se pierden en el bosque (pasó en 2 de los 3 mapas).
- **Sin comprobar:** jugando online, el rendimiento y el banjo escuchado de oído.
- **Online:** cambia lo que se envía al entrar, así que la versión de red pasa a 16. Los dos jugadores necesitan el mismo juego.
- **Queda para más adelante:** las mejoras de Cody, el mapa de Rhonda, los rangos y las voces grabadas. Ahora hablan solo con texto.

## 29/12/2026 — Los siete vehículos de Fort Mullet (AL-04)
- **Qué cambió:** cada vecino tiene el suyo, estacionado en la aldea. Seis salen de vehículos que ya estaban, con otra pintura y otras piezas; se manejan igual que los demás.
- **Big Bertha (Cody):** ruedas de tractor. Les pasa por arriba a los autos y a los infectados, gasta mucho y se oye de lejos.
- **El cupé del 71 (Dwayne):** el más rápido en la ruta y el peor en el barro.
- **La ahumadora (Brisket):** siempre echa humo. Con carne cruda en la caja y el motor andando, asa una pieza cada 25 segundos.
- **También:** el buggy de Rhonda, el micro de radio de Earl, el carrito rosa de Darlene con su acoplado y la moto de Skeeter.
- **Si no son tus amigos, llevarte uno es robar:** se enoja toda la aldea. Vienen sin averías, porque alguien los cuida.
- **Textos míos, para que Pablo los apruebe:** los nombres de los vehículos y lo que llevan pintado ("Low & Slow", "Cooks at 60 mph", "They are listening", "Birds: fake", "Mama said no"...).
- **Cómo probarlo:** `POCALIPTO_ALDEA=fort_mullet`, menú F2, "Go to: Fort Mullet". Las teclas son las de siempre.
- **Comprobado:** `tools/aldeas/vehiculos.gd` sube, maneja y baja de los siete, aplasta un auto con Bertha, asa carne, roba la moto y mira que ninguno pise nada. Todo bien, y fotos dentro de la partida.
- **Sin comprobar:** jugando online, el rendimiento, y cerrar y volver a abrir una partida guardada con ellos movidos.

## 29/12/2026 — Los seis edificios de Fort Mullet, por fuera y por dentro (AL-03)
- **Qué hay:** El Rancho (Dwayne), Wholestock (Darlene), Bertha's Garage (Cody), la cabaña de Rhonda, Boone's BBQ (Brisket) y Papaw FM (Earl). Se entra a todos y cada uno tiene sus cosas. Afuera: la torre de vigía, el mástil de radio, el molino, mesas de picnic, vallas y el cartel de entrada.
- **Cómo están hechos:** usan el mismo sistema que las casas del juego, con sus planos en `datos/plantas_aldeas.gd`. Están cuidados: no se cortan las luces ni hay infectados adentro.
- **La aldea es más grande:** 76 metros de lado (antes 64). Igual sale en 41 de 60 partidas de prueba, sin pisar nada.
- **Todo hecho por nosotros:** los cuadros, carteles y cabezas son dibujos propios. Nada nuevo para `CREDITOS.md`.
- **Cómo probarlo:** abrir el juego con `POCALIPTO_ALDEA=fort_mullet`, y en el menú F2 "Go to: Fort Mullet". No hay tecla nueva.
- **Comprobado:** fotos de los seis por fuera y por dentro de día, tres de noche, la gente y el trato, y la aldea dentro de la partida, sin errores.
- **Sin comprobar:** jugando online, el rendimiento (sin medir, por pedido de Pablo) y si la gente se traba con las paredes cuando pelea.
- **Todavía no:** comprar en Wholestock, los encargos y las mejoras. Los edificios ya tienen el lugar.

## 29/12/2026 — Villa Consigna, la segunda aldea (AL-06, AL-07 y AL-08, pedido por Pablo)
- **Qué cambió:** aparece al azar una aldea nueva, la que apoya al comunismo desde lejos. Tiene plaza, portón, cinco edificios en los que se entra y seis vehículos de adorno (los que ya había, pintados).
- **La marcha:** los siete caminan con pancartas y cantos, y pegan la vuelta antes del portón: nunca lo cruzan. De noche se guardan. Si golpeas a uno, se rompe la fila y se enojan todos.
- **La gente:** Luna, Sol, Río, Teo, Bruno, Ernesto y Kiki, con su ropa, su pelo y lo que llevan en la mano, y el gato Che Miau con boina. Si les ofreces casa, cada uno contesta con su excusa.
- **Todo hecho por nosotros** (Blender por script y código): nada nuevo para `CREDITOS.md`. Reutiliza piezas y gestos de Fort Mullet. Las piezas nuevas son solo de la aldea: no aparecen al crear tu personaje.
- **Cuándo sale:** en unas 6 de cada 10 partidas. Pueden salir las dos aldeas en la misma.
- **Online:** subió la versión de la red a 16: todos tienen que tener el mismo juego.
- **Cómo probarlo:** abrir el juego con `POCALIPTO_ALDEA=villa_consigna` (o `todas`, para tener las dos), y en el menú F2 "Go to: Villa Consigna". No hay tecla nueva.
- **Comprobado:** sin ventana: están los siete, dan la vuelta entera, cantan todos, ninguno pasa el portón y cada uno contesta su excusa; de noche se guardan y de día vuelven a salir; un golpe los pone a todos en contra. Con las dos aldeas en la misma partida, las dos funcionan. En 60 partidas salió en 38, en lugares distintos y sin pisar nada. Online, con dos juegos en esta computadora: el invitado ve la marcha, oye los cantos y charla. Con fotos: la aldea por fuera, la marcha y cada personaje al lado del artefacto.
- **Sin comprobar:** jugando a mano, los cantos con mucha gente cerca, una partida guardada en disco de verdad, y el rendimiento (sin medir, por pedido de Pablo).
- **La ropa, revisada en movimiento:** los siete vistos quietos, caminando, corriendo, con gestos, peleando y en el suelo, desde cuatro lados. Se corrigió: las piernas de Sol ya no atraviesan el delantal, el pantalón de Río y de Teo ya no asoma por la espalda, las correas del bombo de Bruno siguen al cuerpo y Ernesto sostiene el libro sin meter los dedos. Foto: `_capturas_villa_consigna/ropa.jpg`.
- **Ojo, cambió ropa que usa otra gente del juego:** la remera y la musculosa del cuerpo flaco y el tapado del cuerpo neutro ahora se separan un poco más y siguen más a las piernas. Por eso se rehicieron también, para el cuerpo flaco, la pechera de Earl y los delantales. Cody, Earl y Skeeter se volvieron a mirar corriendo y con gestos (Earl, en todas las hojas), y siguen bien.
- **Detalles que se notan de cerca:** el flequillo de Luna y el pelo rosa de Kiki son más oscuros que en el artefacto, y los rulos de Sol más ralos. La franja arcoíris de Sol casi no se ve bajo el cinto. Al correr, a Ernesto se le ve un trozo gris del forro entre las dos mitades del tapado y puntitos de piel en los codos (última fila de la foto). La remera de Río queda algo despegada por detrás, y su franja de colores se dobla cuando levanta la pierna. A Teo se le abre una rendijita oscura en la cintura, de frente, en un momento de la carrera.
- **Dudas para Pablo:** ¿los siete personajes están aprobados? ¿Y los textos? Hoy son provisionales (`datos/aldea_villa_consigna.gd`).

## 29/12/2026 — La ropa de las aldeas, revisada en movimiento (corrección de AL-02, pedida por Pablo)
- **Regla nueva para todas las aldeas:** ninguna prenda se mete en otra cosa y todas acompañan al cuerpo. Es un paso obligatorio de `ALDEAS.md`, con una herramienta que saca las fotos: `tools/aldeas/movimiento.gd` (caminar, correr, gestos, pelea y suelo, desde cuatro lados).
- **Qué se arregló:** la pierna ya no atraviesa los delantales de Darlene y Brisket; a Dwayne no se le ve piel por la sisa del chaleco con los brazos cruzados; los tiradores de Earl van pegados a la camisa y sin la mancha oscura; la camisa ya no atraviesa las pecheras; y al morir, sueltan lo que llevaban en la mano.
- **Ojo, también cambia a Guido:** la camisa de los cuerpos gordo y gorda esconde un poco más de piel en la axila. Se ve igual.
- **Todo hecho por nosotros:** nada nuevo para `CREDITOS.md`.
- **Cómo probarlo:** abrir el juego con `POCALIPTO_ALDEA=fort_mullet`, y en el menú F2 "Go to: Fort Mullet". No hay tecla nueva.
- **Comprobado:** fotos de los siete en movimiento, la camisa en los seis cuerpos, la comprobación de la aldea y la aldea dentro de la partida, sin errores.
- **Lo que queda y se nota de cerca:**
  - Al correr, a Cody le asoma un poco de pantalón por atrás de la musculosa (en Rhonda y Skeeter, puntitos). Esa musculosa la usa también otra gente del juego, por eso no se tocó.
  - A Rhonda se le ve algo azulado en el escote y la sisa: es la camiseta pintada en la piel de ese cuerpo, que comparte con otros.
  - Al correr, el delantal de Darlene se levanta y tapa parte del cinto y de las letras, y el de Brisket se recoge de un lado.
  - Al correr, el cinto de Earl se abre un poco por delante, y se le ve una línea fina despegada en la espalda.
  - La manguera de Brisket queda suelta si empuja un vehículo (pasa poco).
- **Sin comprobar:** jugando online y el rendimiento (sin medir, por pedido de Pablo).

## 29/12/2026 — La ropa de Fort Mullet ya no tapa los brazos (corrección de AL-02, pedida por Pablo)
- **Qué pasaba:** musculosas, camisas y chalecos eran demasiado anchos junto a las axilas y pasaban por encima de los brazos.
- **Qué cambió:** remeras, musculosas y camisas van más ceñidas al pecho según el cuerpo, los chalecos ya no se estiran con el brazo, y los codos se abren un poco más. También se arreglaron los delantales de Darlene y Brisket (siguen a la pierna), las correas y la manguera de Brisket, los tirantes de Earl, el megáfono, las manos, el mono del sombrero de Darlene y el pañuelo de Duke.
- **Ojo, también cambia a Guido:** usa las mismas remeras, musculosas y camisas, que ahora le quedan un poco más ceñidas.
- **Todo hecho por nosotros:** nada nuevo para `CREDITOS.md`.
- **Cómo probarlo:** abrir el juego con `POCALIPTO_ALDEA=fort_mullet`, y en el menú F2 "Go to: Fort Mullet". No hay tecla nueva.
- **Comprobado:** con fotos, los siete quietos, caminando y usando lo suyo, desde seis lados; la ropa de Guido en los seis cuerpos; mochila, chaleco y canana encima de una remera en tres cuerpos; y la aldea dentro de la partida, sin errores.
- **Detalles que se notan de cerca:** un pico chico de piel en el hombro de Skeeter y Rhonda, unos huequitos en el hombro izquierdo de Dwayne, y los tirantes de Earl se cruzan torcidos en la espalda.
- **Sin comprobar:** jugando online y el rendimiento (sin medir, por pedido de Pablo).
- **Dudas para Pablo:** ¿los personajes están aprobados? Hasta su sí no se empieza AL-03 (los edificios).

## 29/12/2026 — La gente de Fort Mullet y el perro Duke (AL-02, pedido por Pablo)
- **Qué cambió:** Dwayne, Darlene, Cody, Brisket, Rhonda, Earl y Skeeter ya tienen su cara, su mullet, su ropa y lo que llevan en la mano, hechos con el sistema de personajes. Las piezas nuevas (mullets, chalecos, delantales, garrafas, lentes espejados) son solo de la aldea: no aparecen al crear tu personaje.
- **Duke:** se queda sentado en su puesto, te mira, ladra si hay un infectado a menos de 22 m y entonces toda la aldea sale a pelear. Gruñe si la aldea está enojada contigo. Se puede acariciar ("Pat Duke"). Si lo matas, la aldea te ataca.
- **Todo hecho por nosotros** (Blender por script y código): nada nuevo para `CREDITOS.md`. Las armas y el perro de base son los que ya tenía el juego.
- **Cómo probarlo:** abrir el juego con `POCALIPTO_ALDEA=fort_mullet`, y en el menú F2 "Go to: Fort Mullet". No hay tecla nueva.
- **Comprobado:** sin ventana: están los siete y Duke; Duke avisa y el infectado cae a los 4 segundos; si golpeas a uno, la aldea se te viene encima; Brisket, muerto, no vuelve, y la muerte de Duke queda anotada. El sorteo sigue igual (41 de 60 partidas). Con fotos: cada personaje al lado del artefacto y todos juntos en la aldea.
- **Sin comprobar:** jugando online, acariciar a Duke, su aullido de noche, cómo se ven dormidos, que se calmen con el tiempo, y el rendimiento (sin medir, por pedido de Pablo).
- **Detalles que se notan de cerca:** a Duke se le asoma un poco de pelo blanco por el pañuelo. Las armas de Cody, Earl, Rhonda y Skeeter son las del juego, no copias de las del artefacto.
- **Dudas para Pablo:** ¿los personajes están aprobados? Hasta su sí no se empieza AL-03 (los edificios).

## 29/12/2026 · Volumen de la radio en el menú y letra siempre visible (rama web-beta, pedido por Pablo)

- **Qué cambió:** en Options → Sound hay un control nuevo, "Radio in-game volume". Mueve solo las radios (vehículos, casas y la de bolsillo); los altavoces de la calle, el faro y el carillón siguen con "Music volume". Se cambia solo desde el menú y se guarda. Quien ya tenía ajustes guardados empieza con el volumen que tenía la música.
- **Subtítulos:** mientras se oye una canción siempre hay algo escrito. En las partes sin voz de más de 4 segundos sale el título. Se leen hasta donde llega el sonido, y si un altavoz habla a la vez se ven los dos textos, uno encima del otro.
- **Cómo probarlo:** `B` en un vehículo cerrado, `E` en una radio de casa, o la de bolsillo desde la mochila (`I`); luego, Options → Sound. Pasan `tools/propaganda/probar_letra.gd`, `tools/propaganda/probar_radio.gd` (16) y `tools/probar_opciones.gd`.
- **Sin probar:** online, y la letra escuchada por una persona.
- **Dudas para Conie:** ninguna.

## 28/12/2026 — La base de las aldeas (AL-01, pedido por Pablo)
- **Qué cambió:** hay aldeas que aparecen al azar en el campo. Una aldea nueva son datos (`datos/aldeas.gd`). La primera es Fort Mullet, por ahora un campamento con carpas y la gente a medio vestir: la ropa buena es AL-02 y los edificios, AL-03.
- **La gente:** desconfía. Si uno te toma confianza, los demás aflojan un poco; si golpeas a uno, te atacan todos. Pelean contra los infectados y no huyen. Los muertos no vuelven.
- **Cuándo sale:** en 6 de cada 10 partidas, entre 700 y 2.200 m del barrio. Se anota en el mapa al encontrarla.
- **Online:** subió la versión de la red a 15: todos tienen que tener el mismo juego.
- **Cómo probarlo:** abrir el juego con `POCALIPTO_ALDEA=fort_mullet`, y en el menú F2 "Go to: Fort Mullet". No hay tecla nueva.
- **Comprobado:** sin ventana: en 60 partidas salió en 41, siempre en otro lugar y sin tocar rutas, agua ni casas; aparecen los siete; un golpe los pone a todos en contra; el muerto sigue muerto al volver; los datos guardados se vuelven a cargar igual.
- **Sin comprobar:** jugando online, una partida guardada en disco de verdad, la pelea contra infectados, que se calmen con el tiempo, y el rendimiento (sin medir, por pedido de Pablo).
- **Dudas para Pablo:** ¿6 de cada 10 partidas está bien, o la querés más rara? Es un solo número.

## 28/12/2026 · Los dos discos definitivos en la radio (rama web-beta, pedido por Pablo)

- **Qué cambió:** las diez canciones de la radio son ahora las de los discos, de unos dos minutos y medio, con más coros y estribillo, en inglés y en español. Dos se reemplazaron: "One Man Works" por "There Is No Soup" y "The Plan Is Working" por "It Did Not Explode". Las versiones largas anteriores están guardadas en `_promo/spotify/revision/radio_larga_vieja/` (carpeta principal, fuera de git).
- **Qué idioma suena:** igual que antes: español solo si el juego está en español; con cualquier otro, inglés.
- **Cómo probarlo:** en un vehículo cerrado, `B`; en una radio de casa, `E`; la de bolsillo, desde la mochila (`I`). Tractor FM es solo música. Pasan `tools/propaganda/probar_letra.gd` (44) y `tools/propaganda/probar_radio.gd` (16). Para volver a pasar los discos al juego: `tools/propaganda/integrar_discos.py`.
- **Letra en pantalla:** rehecha verso por verso sobre la voz separada de la música, en los dos idiomas. Dice lo que se canta y cuando nadie canta no sale nada. Comprobada por programa, no de oído.
- **Peso:** 61 MB las veinte.
- **Sin probar:** online, el rendimiento (sin medir, por pedido de Pablo) y la letra escuchada por una persona.
- **Dudas para Conie:** la de abajo sobre el peso en la versión web sigue en pie.

## 28/12/2026 · Diez canciones largas en la radio, en inglés y en español (rama web-beta, pedido por Pablo)

- **Qué cambió:** la radio tiene diez canciones de unos tres minutos: las seis de antes en versión larga y cuatro nuevas (el perro que denuncia, el Lazya, el caballo y el Líder muerto). Cada una está cantada en inglés y en español, con su letra en pantalla. Las seis cortas quedaron en `_a_borrar/canciones_cortas/`.
- **Qué idioma suena:** en español solo si el juego está en español; con cualquier otro idioma, en inglés. Como el juego todavía no tiene textos en español, por ahora suena todo en inglés. Se decide en `en_espanol()`, en `scripts/3d/propaganda/emisora.gd`.
- **Cómo probarlo:** en un vehículo cerrado, `B`; en una radio de casa, `E`; la de bolsillo, desde la mochila (`I`). Tractor FM es solo música. Comprobaciones: `tools/propaganda/probar_letra.gd` y `tools/propaganda/probar_radio.gd` (pasan las dos). Para cambiar una toma: `tools/propaganda/integrar_largas.py`.
- **Peso:** las canciones pasan de unos 9 MB a 66 MB.
- **Sin probar:** online, el rendimiento (sin medir, por pedido de Pablo) y la sincronía de la letra escuchada por una persona. A casi todas les falta algún verso de la letra escrita; en pantalla sale solo lo que la transcripción automática oyó.
- **Dudas para Conie:** ¿molestan los 57 MB de más en la versión web? Si molestan, se puede bajar la calidad o dejar el español fuera de esa versión.

## 28/12/2026 · Fuera las canciones viejas sin voz (rama web-beta, pedido por Pablo)

- **Qué cambió:** la radio tiene solo las seis canciones cantadas. Las seis primeras, sin voz, están apartadas en `_a_borrar/canciones_sin_voz/` (y en el historial de git). `tools/propaganda/canciones.py` ya no puede pisar la lista nueva.
- **Cómo probarlo:** Tractor FM en cualquier radio (`B` en un vehículo, `E` en una casa, mochila `I` para la de bolsillo): todas las canciones tienen voz.
- **Dudas para Conie:** con seis canciones, Tractor FM se repite cada 8 minutos más o menos. ¿Hacemos más?

## 27/12/2026 — Se dispara desde el auto (VH-TIRO, pedido por Cristian)
- **Qué cambió:** en primera persona, dentro de un vehículo con volante o de acompañante, se puede disparar, apuntar con la mira, recargar y cambiar de arma.
- **El arma sigue tu mirada hasta un límite:** mirando casi al frente descansa. Al mirar a un lado, apuntar o tirar, la levanta y apunta a donde miras: hasta unos 65 grados a la izquierda, 80 a la derecha y 24 arriba y abajo. Si miras más allá, el arma se queda en el tope y la cruz se queda donde apunta el arma.
- **Teclas:** clic izquierdo o K dispara, clic derecho apunta, R recarga (suelta el volante un momento), y la rueda, el 1 (si conduces) o el 8 cambian de arma. Con mando: □ dispara (R2 sigue acelerando) y R1 cambia de arma.
- **Puntería:** con una mano y en marcha los tiros se abren más.
- **Dónde:** `mundo_3d.gd` (`_arma_en_el_coche`, `_teclas_arma_en_coche`, límites en `ARMA_COCHE_*`), `arsenal.gd` (`en_el_coche`), `manejo_arma.gd`, `disparos.gd`, `cruz_mira.gd`.
- **Cómo probarlo:** subir a un auto, V para primera persona, 1 para sacar la pistola, mover el ratón y clic.
- **La mano del volante:** al apuntar hacia la ventanilla izquierda baja a un costado del aro, para no tapar el arma.
- **Comprobado:** sin ventana, disparar, ráfaga del fusil, recarga, topes a los dos lados, cambio por todas las armas, acompañante y volver a tirar a pie; nunca se ven más de dos manos. Las balas dan en infectados al frente y a los dos costados. Con fotos en el Auto Lata. No se probó en otros vehículos, ni online, ni con un mando de verdad.
- **A tener en cuenta:** las balas no rompen los vidrios del auto propio. Con el hacha y demás armas de golpe no se pega desde el asiento. En la vista de arriba no se dispara manejando.

## 27/12/2026 — Se maneja con una mano y el arma en la otra (VH-ARMA, pedido por Cristian)
- **Qué pasaba:** al subir a un auto con un arma en la mano, en primera persona se veían tres manos: las dos del volante y la del arma, que se quedaba dibujada.
- **Qué cambió:** con un arma en la mano, la izquierda maneja sola, floja en lo alto del volante, y a veces tamborilea con los dedos. La derecha lleva el arma descansando: la pistola ladeada, y las largas con el cañón para arriba. Vale también para las armas de golpe. En motos, bicis y todo lo que se maneja con las dos manos (también el bote de remos), el arma se guarda sola al subir; al bajar hay que volver a sacarla. Sin arma, las dos manos van al volante como siempre.
- **Dónde:** `manos_conducir.gd` (la mano sola), `arsenal.gd` y `manejo_arma.gd` (función `descansar`), `mundo_3d.gd` (`_arma_al_conducir`).
- **Cómo probarlo:** sacar un arma (1), subir a un auto (E) y ponerse en primera persona (V). Girar con A y D. Después, lo mismo con una moto o una bici.
- **Comprobado:** con fotos en el auto (pistola, fusil, hacha y sin arma), girando y otra vez a pie; y que en la moto y en la bici el arma se guarda y quedan las dos manos en el manubrio.
- **A tener en cuenta:** en tercera persona no cambió nada.

## 27/12/2026 — Los textos ya no se salen de los carteles (LU-06, visto por Cristian)
- **Qué cambió:** ocho textos eran más anchos que su tabla: supermercado, comedor, arsenal, cine, bomberos y tres carteles de la planta. Ahora las frases largas van en dos renglones y los nombres largos se achican lo justo. En el campamento de los Carroñeros los postes tapaban las puntas del nombre: también corregido.
- **Dónde:** `scripts/3d/letrero.gd`, una función común. Lo usan los edificios, la planta y los campamentos.
- **Cómo probarlo:** mirar los carteles del centro del distrito y del Kremlin (hay que empezar partida nueva). Para revisarlos todos juntos: `godot --path . -s tools/pruebas_casas/letreros.gd -- carpeta` guarda una foto y avisa si alguno se sale.
- **También:** el cartel de la piscina, el alto del de la tienda de Thornville, y el "DANGER RADIOACTIVE" de la zona radiactiva, que flotaba en el aire y ahora tiene su tabla.
- **Comprobado:** 38 carteles en foto, ninguno se sale. El de la tienda de Thornville solo está medido. El mundo carga sin ventana sin errores de script.
- **Sin comprobar:** verlos caminando por la partida.

## 27/12/2026 — Los lugares nuevos: Kremlin, centro, metro, prisión, feria y más (LU-01 a LU-03, pedido por Cristian)
- **Nueve lugares nuevos en el mapa**, cada uno con su camino hasta la carretera: el Kremlin del Pueblo, el centro del distrito, la estación, el cuartel, la prisión, Radio Unanimidad, la iglesia del bosque, el parque de atracciones y el sanatorio junto al mar. A todos los edificios se entra.
- **El Kremlin:** la entrada principal es la torre del reloj (parado a las 2:47) y tiene infectados. La entrada tranquila es una brecha en la muralla, por el norte. Se camina por arriba de la muralla. Dentro están la catedral (una cúpula rota deja entrar la lluvia), el campanario, el palacio con su sala de votación y el arsenal, que se abre con el formulario 27-B sellado. Los túneles unen la catedral, el palacio y una salida al bosque.
- **El centro:** escuela, hospital, dos bloques de nueve pisos, cine, correos, baños públicos, mercado, bomberos, una obra con grúa, un bloque derrumbado, casas quemadas y la boca del metro. El metro lleva hasta la feria.
- **Cosas que se usan (tecla E):** la campana atrae a todos los infectados de la zona; el proyector del cine hace ruido 50 segundos; la radio se apaga o se vuelve a encender (agachado, le hablas al micrófono); la estufa de los baños quita el frío (pide 1 madera); en correos hay cartas para leer; en los bomberos se baja por la barra; en el palacio se vota.
- **Puertas nuevas:** hierro con portero, vidrio de dos hojas, acolchada rota, hermética con volante, reja plegable, con candado, tapiada con tablas y blindada.
- **Ventanas nuevas:** vidriera de tienda, reja, postigos (agachado y E), diarios, cortinas, bloques de vidrio y vitral.
- **En las tiendas de siempre:** vidrieras, toldos y un cartel propio en cada una. Los carteles de las gasolineras ya estaban y no los toqué. En las fachadas ciegas hay hiedra, musgo y pintadas; hay más colores de pintura.
- **Azoteas:** se sube a los bloques nuevos, la escuela, el hospital, el cine, los baños, la radio y el sanatorio.
- **Cómo probarlo:** hay que **empezar partida nueva**. En una partida ya empezada los lugares nuevos no aparecen, para no caer encima de lo que alguien construyó. Se apagan con "lugares" y "fachadas" en el menú F2.
- **Online:** subió la versión de la red a 15: todos tienen que tener el mismo juego.
- **Hecho en casa:** todas las piezas salen de `_referencias/blender/lugares/` (Blender por script). No hay nada de fuera que anotar en `CREDITOS.md`.
- **Comprobado:** sin ventana y con fotos. Se llega andando a todos los cuartos de los edificios nuevos y se pasa por todas sus puertas. Funcionan el metro, los túneles, la campana, el proyector, la radio, la estufa, las cartas, la barra y el arsenal. Al guardar y cargar, los lugares siguen en su sitio, y una partida de antes carga sin ellos. Sin dibujar, los sitios de siempre tardan lo mismo por fotograma que antes (unos 7 ms en el contenedor) y el hospital recién visitado también. Recorriendo cinco sitios seguidos, con 116 infectados juntos en el mundo, el hospital subió a 13,5 ms.
- **A tener en cuenta:** cargar la partida tarda más: de 21 a 27 segundos en el contenedor (sin ventana). `tools/pruebas_casas/guardar.gd` da dos diferencias de muebles, las mismas que ya daba antes de este cambio.
- **Sin comprobar:** la fluidez en una computadora de verdad (`comprobar.sh` necesita el Mac), jugando online, y el sonido de oído.
- **Dudas para Cristian:** ¿las partidas ya empezadas también deberían recibir los lugares nuevos? ¿El Kremlin queda bien donde está, a unos 640 metros del barrio, o lo quieres más cerca?

## 27/12/2026 · Las canciones cantadas en la radio, con la letra en pantalla (rama web-beta, pedido por Pablo)

- **Qué cambió:** las seis canciones cantadas ya suenan en la radio del juego. Mientras suena una canción, la letra sale abajo en el centro, en una franja oscura chica con una nota musical dorada. Al empezar muestra el título, y si nadie canta no aparece. Las noticias y los anuncios siguen con su subtítulo de siempre, y los altavoces de la calle mandan sobre la letra.
- **La letra sigue lo que se oye**, no el guion: en "Everything Belongs to Everyone" los primeros 22 segundos no tienen voz y por eso no hay texto.
- **Cómo probarlo:** en un vehículo cerrado, `B`; en una radio de casa, `E`; la de bolsillo, desde la mochila (`I`). Tractor FM es solo música. Comprobaciones: `tools/propaganda/probar_letra.gd` y `tools/propaganda/probar_radio.gd`.
- **Sin probar:** online, y la sincronía de la letra escuchada por una persona (los tiempos salen de una transcripción automática).
- **Dudas para Conie:** siguen las seis canciones viejas sin voz, mezcladas con las nuevas (12 en total). ¿Se sacan? (Sacadas el 28/12.)

## 27/12/2026 · Las seis canciones en estilo soviético (rama web-beta, pedido por Pablo)

- **Qué cambió:** `tools/propaganda/cantar.py` tiene ahora las seis letras de `GUIONES_RADIO.md` con estilos de la URSS: kazachok, himno del Ejército Rojo, casamiento borracho, canto de trabajo, romance y marcha de noticiero.
- **Cuáles sirven:** semilla 21 para C1 a C4, 7 para C5 y 33 para C6. Están fuera del proyecto, en `~/ace-step/canciones/pocalipto_sovieticas/para_escuchar/`. En C2 ahora sí se oye "Especially the bullets".
- **Cómo se revisaron:** con una transcripción automática. En casi todas falta o cambia algún verso, así que los subtítulos del juego tienen que seguir lo que se oye y no el guion.
- **Dudas para Conie:** cuáles entran en la radio del juego. Todavía no hay ninguna.

## 27/12/2026 · Primeras canciones cantadas de prueba (rama web-beta, pedido por Pablo)

- **Qué cambió:** `tools/propaganda/cantar.py` genera canciones con voz en la Mac, sin internet, con ACE-Step 1.5 (MIT). Compone, se cierra y otro proceso pasa el resultado a audio: así entra en 18 GB de memoria. Tarda menos de un minuto por canción.
- **Pruebas:** tres versiones de "Tax the bad man" y tres de "Everything belongs to everyone", guardadas fuera del proyecto en `~/ace-step/canciones/`. Todavía no están en el juego. Al meterlas hay que anotarlas en `CREDITOS.md`.
- **Dudas para Conie:** qué versiones quedan. En ninguna se detecta el remate "Especially the bullets".

## 27/12/2026 · RA-01 Cuatro emisoras de radio y botón para cambiarlas (rama web-beta, pedido por Pablo)

- **Qué cambió:** hay cuatro emisoras: Radio Unanimity (canción, noticias, anuncio), Tractor FM (solo música), Ad-Free Radio (solo anuncios) y Radio It Works (charlas sobre lo bien que funciona todo). Cada una sigue su programa aunque no la escuches. Los subtítulos salen abajo, también conduciendo.
- **Radio de bolsillo nueva:** Loudski Pocket Radio. Hay tres tiradas por las aceras y también sale al registrar bares, garajes y contrabando. No se gasta y, encendida, atrae infectados.
- **Cómo probarlo:** en un vehículo cerrado, `B`: enciende, pasa de emisora y después de la cuarta apaga. En una radio de casa, lo mismo con `E`. La de bolsillo se usa desde la mochila (`I`). El nombre de la emisora sale unos segundos en pantalla. Comprobación: `tools/propaganda/probar_radio.gd`.
- **Sin probar:** online con dos personas y las voces nuevas escuchadas de punta a punta.
- **Dudas para Conie:** ninguna por ahora. Las canciones cantadas de prueba (ACE-Step 1.5) todavía no se generaron: el primer intento llenó la memoria de la Mac y se frenó.

## 27/12/2026 · Guiones de la radio y primeras pruebas (rama web-beta)

- **Qué cambió:** `GUIONES_RADIO.md` con 6 canciones y 6 publicidades en texto, para corregir juntos. `tools/propaganda/pruebas_radio.py` arma pruebas para escuchar: tres publicidades actuadas y la canción «Tax the Bad Man» con voz de robot. En el juego todavía no cambia nada.
- **Cómo probarlo:** no hay teclas; las pruebas son archivos .mp3 (el uso está al principio del script).
- **Dudas para Conie:** qué letras y avisos quedan. Las canciones con cantante necesitan bajar ACE-Step 1.5. Después van los controles de radio en autos y radios.

## 27/12/2026 - Nombres inventados para todo, y el logo del vehículo al subirte (pedido por Pablo)
- **Qué cambió:** los 36 vehículos, los 163 objetos y las 20 construcciones tienen nombres tontos con aire ruso que se entienden en inglés (Lazya Napwagon, Blackoutski Vodka, Dayoff 17 Pistol, Woodski). Ninguno se repite.
- **Vehículos:** al subirte sale grande, a la izquierda, el logo con el modelo. A los pocos segundos se achica y se va abajo a la izquierda, donde queda hasta que te bajas (`scripts/hud/cartel_vehiculo.gd`). Los logos son los mismos de la página (`tools/marcas/hacer_marcas.py`).
- **Objetos:** el nombre sale al acercarte, al agarrarlo ("+1 Blackoutski Vodka") y en la mochila.
- **Partidas viejas:** los nombres de antes se cambian solos al cargar. Para jugar online todos necesitan esta versión (la de red pasa de 14 a 15).
- **Cómo probarlo:** agarrar algo del suelo, abrir la mochila (Tab) y subirse a un vehículo (E). Prueba automática: `tools/pruebas_hud/nombres.gd`.
- **Se dejaron como estaban:** la ropa del editor de personaje, las etiquetas cortas de teclas (Pistol, Shovel) y los anuncios de radio ya grabados, que todavía dicen "Auto Lata" y "Vodka Pueblo".
- **Sin comprobar:** jugar online con los nombres nuevos.
- **Pruebas viejas que fallan:** `tools/pruebas_agua/prueba_agua.gd` ("te hundes") ya fallaba antes de este cambio; `tools/pruebas_menu_dev/probar.gd` se corta al llegar a la mochila porque mira piezas de la ventana anterior.
- **Duda para Pablo:** ¿regrabamos esos dos anuncios de radio con las marcas nuevas?


## 27/12/2026 - Página: videos del clima y de los vehículos
- **Qué cambió:** ya están los cuatro videos de la página. "Dynamic weather" (42 s): amanecer, nevada, lluvia ácida, atardecer y tormenta. "Vehicles" (49 s): el patio, el Auto Lata, la moto con sidecar, el ómnibus, cambiar la batería, guardar cosas en el baúl, la lancha, el cisne, el auto salchicha y el inodoro con ruedas. Los dos con música del juego y textos cortos en inglés, sin voz.
- **Cómo probarlo:** https://pocalipto.tuggsy.com, bajar hasta los videos y tocar play.
- **Sin comprobar:** nadie los escuchó todavía de oído, solo se midió el volumen.
- **Falta:** la foto real de los infectados.

## 27/12/2026 - Tráiler nuevo con música en la página
- **Qué cambió:** el Beta Trailer es el nuevo: el fusil, la escopeta y la pistola disparan en lugares distintos y aciertan, hay más tercera persona, Guido entra a una casa y el narrador tiene mejor ritmo. Desde el primer disparo hasta el logo suena una marcha propia, y los disparos y el ambiente quedaron más bajos.
- **También:** dos fotos nuevas en la galería (zombies de noche con linterna y el botiquín) y el ícono nuevo del café.
- **La música** se arma con `python3 tools/web/musica_trailer.py salida.wav`.
- **Cómo probarlo:** https://pocalipto.tuggsy.com, bajar hasta el video y tocar play.
- **Sin comprobar:** nadie escuchó todavía la música de oído, solo se midieron los niveles. Los verticales siguen con la música anterior.
- **Falta:** los videos de climas y vehículos, y la foto de los infectados.

## 27/12/2026 - Página: fotos nuevas en la galería
- **Qué cambió:** tres fotos nuevas (el bote cisne, la cupé azul y la hoz) y mejores tomas del bosque y de la fogata.
- **Cómo probarlo:** https://pocalipto.tuggsy.com, bajar hasta la galería del video y tocar las fotos.
- **Falta:** lootear dentro de una casa, zombies de noche con linterna y la foto de los infectados.

## 27/12/2026 - Página: clip nuevo del editor de personaje
- **Qué cambió:** el video corto de "Choose your citizen" ahora muestra caras, nariz, orejas, pelo, barba, ropa, botas, gorro y varios Random, en los mismos 10 segundos. Antes casi todo eran grosores del cuerpo.
- **Cómo probarlo:** https://pocalipto.tuggsy.com, sección "Choose your citizen".
- **Ojo:** al subir un video a descargas.tuggsy.com, no abrir su dirección antes de subirlo: el "no existe" queda guardado un rato (por eso este es el `-4`).

## 27/12/2026 — Página nueva: vehículos, gadgets, desayuno, Steam y creadores (pedido por Pablo)
- **Qué cambió** (publicado en https://pocalipto.tuggsy.com, descargas de la 0.4.2): el video ocupa toda la pantalla al bajar, en pausa y con botón de play; al seguir bajando entra en su sección con la galería. Hay secciones nuevas: vehículos y gadgets en pestañas (con Breakfast: cigarrillos, vodka y café), infectados, creador de personaje con un clip en movimiento, cuatro videos, "Coming soon" a Steam con formulario, y Pablo y Cristian como cocreadores con Tuggsy como agencia.
- **Galería:** cuatro fotos nuevas que no salen en el video: bote, moto con sidecar, fogata en la nieve y bosque.
- **Lista para testers:** ahora se abre en una ventana al tocar descargar, y pide mandar por correo la carpeta de registros.
- **Editor de personaje:** la cara ya no salta al cambiar barba, pelo o ropa. Este arreglo **no** está en la 0.4.2 que se descarga.
- **Cómo probarlo:** abrir la página y bajar despacio; en el juego, cambiar la barba en el editor.
- **Después, el mismo día:** el clip del editor va a todo el ancho; se sacaron las secciones "Vehicle yard" y "Most of them need a hand first" (fotos en `_a_borrar/web/`); ya está el video del creador de personaje (70 segundos, con textos y música; se graba con `tools/web/grabar_creador.gd`).
- **Todavía falta:** el tráiler nuevo y los videos de clima y vehículos (los dos últimos dicen "Coming soon" en la página), y más fotos (auto, casa, zombies).
- **Sin comprobar:** Safari, iPhone, Firefox y Windows; que lleguen los correos del formulario, que hoy abre el programa de correo de la persona.
- **Dudas para Pablo y Cristian:** faltan los enlaces de LinkedIn. ¿Activamos el envío automático del formulario?

## 27/12/2026 — El kiosco que quedaba enterrado junto a un puente (DE-02)
- **Qué pasaba:** al elegir dónde poner las tiendas de ruta nadie miraba los puentes. Un kiosco caía pegado a la rampa de tierra de un puente, que sube hasta 3,7 m, y el terreno le tapaba el frente. En las fotos parecía un suelo blanco: la cámara estaba debajo de la tierra.
- **Qué cambió:** las tiendas de ruta ya no eligen sitios que toquen la rampa de un puente (`junto_a_puente` en `scripts/3d/mar/costa.gd`). Ese kiosco aparece ahora en otro lugar, también en partidas ya empezadas.
- **Online:** subió la versión de la red a 14, porque el mapa ya no es igual al de antes: todos tienen que tener el mismo juego.
- **Cómo probarlo:** ir a cualquier kiosco; el pasto llega hasta la puerta.
- **Comprobado:** en un mapa, el suelo alrededor de los cinco kioscos está a ras, y una foto del más cercano.
- **Sin comprobar:** otros mapas, jugando online y una partida guardada al lado del kiosco viejo.

## 27/12/2026 — El desayuno: cigarrillos, vodka y café (DE-01, pedido por Pablo)
- **Café nuevo:** vaso facetado en portavasos de metal con estrella roja, con café y vapor. Hecho en Blender por script (`_referencias/blender/desayuno/objetos.py`, 2.503 triángulos), con ícono nuevo. Se toma en tres sorbos, en primera y tercera persona, y el café baja y queda a nivel. Conserva la clave `cafe` y sus efectos (agua +12, energía +60). Los sonidos son los que ya usaban los vicios.
- **Categoría "Breakfast":** filtro nuevo en la mochila y rótulo en la ficha. Cada objeto dice la suya en `datos/` con `"categorias": ["desayuno"]`. Si los filtros no caben en una línea, siguen en otra.
- **Dónde aparecen:** los tres salen más en alacenas, mesadas y oficinas; en los muebles del kiosco, el café y el vodka. Junto a la puerta de cada kiosco hay una mesa plegable con los tres servidos, una vez por partida.
- **Premio:** tomar los tres entre las 5:00 y las 11:00 da "Breakfast of champions" durante 4 minutos (menos miedo, 5 % más de velocidad al correr, algo de comida) y una frase. Una vez por día. Mientras falta alguno, una pista dice cuál.
- **Cómo probarlo:** ir a un kiosco a la mañana, recoger lo de la mesa y usarlo desde el inventario (Tab, BACKPACK, BREAKFAST, E). No hay tecla nueva.
- **Comprobado:** sin ventana: no se beben dos cosas a la vez, el premio sale una sola vez por día, se guarda y se carga, y los tres están sobre la mesa del kiosco. Con fotos: el café en la mano y bebiéndolo en las dos vistas, el puesto y el inventario.
- **Sin comprobar:** jugando online, el sonido de oído, cuánto aparecen de verdad en los muebles, y el rendimiento.
- **Dudas para Pablo:** ¿el café merece una tecla propia, como el vodka? ¿La energía +60 (la de antes) es mucha ahora que aparece más? El modelo viejo `cafe.glb` quedó sin uso y no lo borré.

## 27/12/2026 — Los zombies dicen "Spare change" mientras te pegan (AR-15, pedido por Pablo)
- **Qué cambió:** cuatro voces nuevas (gordo, flaco, viejo y monstruo) que suenan solo cuando un zombie te está pegando. Van a 0 dB; las demás frases van a 3. Cada cuerpo usa la suya y los verdes, la de monstruo. Tres de cada cuatro frases al pegar son estas; el resto siguen siendo las de antes ("Hoarder!" y compañía). Los pedidos a distancia no cambian.
- **Cómo probarlo:** dejar que un zombie te pegue. Se apagan con el interruptor "spare_change" del menú F2.
- **Comprobado:** 50 segundos con cuatro zombies encima: sonaron cinco veces, siempre atacando y con 7 segundos o más entre una y otra. En esa prueba no salieron la del gordo ni la del monstruo.
- **Sin comprobar:** el volumen, de oído, y si jugando online los invitados también oyen estas voces.
- **Dudas para Pablo:** si el volumen queda bajo o alto, es un solo número (`SPARE_PEGANDO_DB` en `scripts/modulos/limosna.gd`).

## 27/12/2026 — Menos tirones al recorrer el mapa (AR-13, pedido por Pablo)
- **Qué cambió:** al armar casas, el juego le pedía las piezas de vuelta a la tarjeta gráfica y eso lo frenaba unos 10 ms cada vez. Ahora las lee una sola vez, en la pantalla de carga. También se cargan los sonidos de a uno por fotograma desde el menú, y los muebles entran al mundo ya con su forma física.
- **Cuánto:** bosque de día, 10 segundos moviéndose, pasadas alternadas (nuevo, viejo, viejo, nuevo): tirones de más de 25 ms, antes 23 y 20, ahora 5 y 1. Los fps medios casi no cambian (antes 93 y 97, ahora 98 y 94). En el barrio de noche no se notó mejora: 1 tirón antes y 1 después.
- **Lo que falta:** no se llega a la meta de la regla 8. El peor 1 % quedó en 35 y 41 fps en esas pasadas, y sigue apareciendo algún tirón suelto (de 36 a 58 ms) al moverse, casi siempre al dibujar. No sé la causa; no es por cargar texturas ni por compilar efectos.
- **Probado y descartado:** suavizar bordes con FXAA en vez de MSAA. Quieto en el barrio de noche: 89 y 83 fps con FXAA, 81 y 86 sin él. Es muy poca diferencia para lo que empeoran los bordes.
- **Cómo probarlo:** caminar o ir en bici por el bosque y los pueblos; en Opciones se enciende el contador de fps.
- **Sin comprobar:** `comprobar.sh`, cuánto alarga la pantalla de carga, horda, calidad baja, Windows y web.
- **Dudas para Pablo y Cristian:** ninguna.

## 26/12/2026 — Página para beta testers y versión siempre visible (pedido por Pablo)
- **Página** (en `web/pocalipto/`, **publicada en https://pocalipto.tuggsy.com**): descargas para Mac y Windows, video, capturas, lo que tiene el juego con los afiches, la lista "Beta testers, try to get focus on:" y cómo mandar la carpeta de registros. Video de 50 segundos con editor de personaje, casas, bosque, lago, nieve, bici, auto, disparos, botín y zombies de noche con la linterna, más 11 capturas.
- **Frase:** "Real communism did work", como texto. El logo de la página ya no lleva la franja roja; el logo del juego no cambió.
- **Versión:** abajo a la derecha se ve siempre `Alpha 0.4 "Five-Year Plan"`, suave y casi transparente (`scripts/version_visible.gd`).
- **Cómo verla:** los pasos están en `web/pocalipto/LEEME.md`.
- **Descargas:** la 0.4 está compilada para Mac y Windows, con los últimos recortes de fps y el inventario nuevo, y se baja desde los botones de la página (unos 550 y 530 MB).
- **Para jugar en compañía:** todos tienen que bajar esta versión. Las copias anteriores no se conectan con ella.
- **Cómo se comprobó:** las dos versiones arrancan el menú y una partida en esta Mac (la de Windows, con sus datos dentro del programa de Mac).
- **Sin comprobar:** el programa de Windows en una computadora con Windows, el botón "Log files", y jugar en compañía con estas copias. Siguen quedando tirones de más de 25 ms.
- **Duda para Pablo:** ¿los registros los manda cada tester a mano, o preferís que el juego los suba solo (pidiendo permiso)?

## 26/12/2026 — Más fps: los recortes que más rinden (pedido por Pablo)
- **Qué cambió:** el mundo 3D se calcula al 75 % de la altura elegida y se amplía; las sombras del sol y la luna llegan menos lejos; se quitó el desenfoque de lo lejano; las sombras de las esquinas (SSAO) quedan solo de día; los bordes de sombra usan menos muestras.
- **Cuánto:** quieto en el barrio de noche, de 22,0 a 15,3 ms por fotograma. Dando vueltas, en seis pasadas alternadas: antes 33, 33 y 38 fps; ahora 53, 51 y 87. Con la computadora más cargada los resultados se mezclaron. Tablas en `PLAN_RENDIMIENTO.md`, sección 9.
- **Además:** un tercio menos de matas de pasto, más anchas (`pasto_justo`); armas livianas en el suelo y en los demás jugadores (`armas_lejos`); el interior de los autos y el volante ya no hacen sombra.
- **Todo junto, moviéndose 12 segundos:** barrio de noche, antes 61 fps, ahora 75 y 93 (dos pasadas). Bosque de día, de 69 a 98. Una ventana vacía ya da unos 120 fps en esta computadora: ese es el techo de lo que se puede medir aquí.
- **Lo que falta:** no se llega a la meta de la regla 8. El peor 1 % sigue entre 28 y 63 fps y quedan tirones de más de 25 ms. En la primera pasada después de importar volvió el tirón de 1 segundo, y en la segunda no: parece trabajo de la primera vez, pero no está demostrado.
- **Cómo se ve:** en las fotos del barrio, de día y de noche, casi igual y un poco menos nítido. La noche sigue igual de oscura.
- **Cómo probarlo:** en F2 se apaga cada recorte: `res_75`, `sin_dof`, `ssao_noche`, `sol_corto`, `sombra_filtro`. En Opciones se enciende el contador de fps.
- **Sin comprobar:** `comprobar.sh`, campo, horda, primera persona, interiores de noche, calidad baja y Windows. En tres pasadas con la computadora cargada hubo un tirón de cerca de 1 segundo o más al empezar; no volvió en las tres siguientes, y no sé la causa.
- **Dudas para Pablo y Cristian:** si se ve borroso, apagar `res_75` lo devuelve como antes, pero es el recorte que más rinde. El menú sigue diciendo 1920×1080 aunque el 3D se calcule a 1440×810.

## 26/12/2026 — Inventario nuevo con pestañas y tu personaje al lado (pedido por Pablo)
- **Ventana nueva (K):** tu personaje en vivo, de frente, con ranuras alrededor: cabeza, cara, cuello, cuerpo, chaleco, espalda, manos, cinturón, piernas y pies. Abajo, las armas: principal, secundaria, pistola y cuerpo a cuerpo.
- **Cinco pestañas:** WEAR (ropa), WEAPONS (armas), BACKPACK (mochila), CRAFT (fabricar) y STATUS (estado). Una ficha a la derecha compara lo que miras con lo que llevas puesto.
- **La ropa con la que naces ahora es un objeto:** te la puedes sacar, guardar o tirar, y se ve en el personaje.
- **Siempre hay armas:** la pistola, el AK, la escopeta y el Mosin están desde el principio.
- **Cómo probarlo:** K abre; 1 a 5 cambian de pestaña; E pone o saca; Q tira; también se puede arrastrar con el ratón. En F2, `inventario_nuevo` vuelve a la ventana vieja (la ropa propia solo se vuelve objeto si estaba encendido al empezar).
- **Cómo se comprobó:** el juego unido importa y carga sin errores, y una prueba automática pone y saca ropa y armas; se miraron fotos.
- **Sin comprobar:** mando, arrastrar con un ratón de verdad, sonidos de oído, en compañía, guardar y reabrir desde el disco, y fps.
- **Detalles que quedan:** algunos dibujos no coinciden con lo puesto (el pantalón sale como jean azul aunque lleves uno camuflado) y algún nombre largo se corta.
- **Dudas para Pablo y Conie:** las armas tiradas por el mundo ahora son repetidas, porque ya las llevas todas. ¿Se dejan para cuando esté el sistema de botín? La rueda del ratón pasa por todas las armas que llevas, no solo por las ranuras: ¿así está bien?

## 26/12/2026 — Historia nueva con narrador, "Spare change?", moto con caballito, y bici, pasto y tecla V (pedido por Pablo)
- **Historia al empezar una partida nueva:** en la parada, un narrador cuenta el mundo donde el comunismo sí funcionó: todos cobraban del Estado, las empresas se fueron yendo y quedó una sola persona trabajando, que tenía que compartir su dinero. Voz en inglés con subtítulos, unos 32 segundos. Se salta con cualquier tecla. No sale al cargar una partida ni en compañía. Carteles y radio se ajustaron a esta historia.
- **Los infectados piden monedas:** doce grabaciones de "Spare change?" con voz de zombie, desde donde está el infectado y solo a menos de 7 metros.
- **Moto rehecha:** brazos en el manillar, el cuerpo se inclina de verdad, y al acelerar con la barra espaciadora hace el caballito y va más rápido.
- **La bici ya no anda bajo el agua:** en lo bajito frena y salpica; a 40 cm de hondo se para. Los demás vehículos de tierra también paran en agua honda.
- **Pasto sin círculo:** cada mata aparece a una distancia distinta y crece de a poco, así que ya no se ve un anillo que te sigue.
- **"V Change camera"** se ve siempre al ir en cualquier vehículo.
- **Cómo probarlo:** New game para la historia. Moto: W + barra espaciadora. En F2 el sonido `spare_change` apaga lo de las monedas.
- **Cómo se comprobó:** el juego unido importa y carga sin errores; la bici se probó en siete orillas; historia, pasto y moto se miraron en fotos.
- **Sin comprobar:** sonidos de oído, que los infectados pidan monedas jugando de verdad, en compañía, el tope de agua en los demás vehículos, la moto con sidecar y fps.
- **Dudas para Pablo y Conie:** el narrador solo sabe decir "Guzman Barbato"; con otro nombre dice "One person" y el nombre sale escrito. ¿Alcanza? Las voces están hechas con IA: hay que declararlo en Steam.

## 26/12/2026 — Armas livianas, en la mochila y con recargas con estilo (pedido por Pablo)
**Los dos jugadores tienen que actualizar:** la versión del online pasó de 12 a 13.
- **Cuatro modelos rehechos en Blender**, con mejor forma y texturas y muchos menos triángulos: Makarov de 11.656 a 3.480, escopeta de 20.610 a 4.982, Mosin de 22.101 a 5.484, AK de 24.984 a 6.480. También hay una versión para lejos (600 a 860 triángulos), hecha pero todavía sin conectar.
- **Son objetos:** escopeta, Mosin y AK vienen en la mochila del comienzo. Si te quitas la mochila, se van con ella y te queda la Makarov. También aparecen tiradas en lugares con sentido (armarios y demás). Balas infinitas por ahora, pero se recarga.
- **Recargas con estilo:** tres por arma, sale una de cada tres veces y no se repite la misma seguida. La Makarov gira en el dedo y se sopla; en la escopeta los cartuchos vuelan y caen en los caños; a la AK se le hace malabar con el cargador; el Mosin gira como un bastón. Los demás jugadores también lo ven.
- **Cómo probarlo:** R recarga. En F2, `recargas_estilo` las apaga.
- **Cómo se comprobó:** el juego carga sin errores, las armas entran y salen con la mochila, y las recargas se miraron en fotos cuadro a cuadro.
- **Sin comprobar:** los sonidos nuevos de oído, fps y dos computadoras reales.

## 26/12/2026 — Armas de verdad, pasos nuevos y bici al comienzo (pedido por Pablo)
**Los dos jugadores tienen que actualizar:** la versión del online pasó de 10 a 12.
- **Cuatro armas que disparan:** Makarov, escopeta de dos caños, Mosin y AK, hechas en Blender y animadas. Tienen cargador y recarga, y por ahora las balas de repuesto no se acaban. Saltan los casquillos, el fogonazo ilumina, y cada arma tiene sus sonidos y atrae infectados. La cabeza es lo más letal, después el cuerpo y las piernas. La bala del Mosin atraviesa.
- **Apuntar:** con clic derecho se apunta con zoom; si no, el arma va baja y se dispara desde la cadera. Los brazos se mueven al caminar. La mira marca dónde va a pegar y se abre según la dispersión: no todos los tiros van al mismo lugar.
- **Pistola más grande y dedos corregidos** alrededor de la empuñadura.
- **Tres armas viejas escondidas del botín** (pistola de comisaría, revólver y la de tambor). Quien ya tenía una la conserva.
- **Animaciones de Quaternius (CC0):** solo para los gestos que no teníamos; las nuestras buenas no se tocaron.
- **Pasos:** 190 grabaciones reales (CC0) en 19 suelos, mucho más bajos y sin repetirse, también dentro de las casas. El volumen está en `VOLUMEN`, en `scripts/audio/pasos_vivos.gd`. Ya no suenan zombies si no hay ninguno cerca.
- **Bici eléctrica abandonada** al lado de la parada donde se empieza.
- **Cómo probarlo:** clic derecho apunta, clic izquierdo dispara, R recarga. En F2 se apaga cada cosa: `armas_vivas`, `balas_infinitas`, `heridas_bala`, `efectos_tiro`, `ruido_tiro`, `marca_mira`, `gestos_clip`, y en sonido `tiros_vivos`, `pasos_nuevos`, `zombis_reales`.
- **Cómo se comprobó:** el juego unido con lo de Cristian carga y corre sin errores. Las armas se miraron en fotos antes de unirlo.
- **Sin comprobar:** sonidos de oído, fps, dos computadoras reales, y disparar a caídos y aliados después de la unión. El óvalo oscuro que hacía el humo con el fogonazo se corrigió, pero no se volvió a fotografiar.
- **Detalles conocidos:** falta "apuntar" en la pantalla de controles y en el mando; el Mosin tapa parte de la vista de abajo al apuntar; en tercera persona el cargador se separa un momento de la mano; se nota la unión del codo. Una vez el juego se cerró solo en una prueba (`nevada.gd:360`) y no se repitió.
- **Dudas para Pablo y Cristian:** el personaje ya no jadea al cansarse; ¿lo quieren de vuelta, más suave?

## 26/12/2026 — Lista de Cristian: coches, lluvia, camas, zombies que caen y se desmiembran, disparar a los aliados
**Los dos jugadores tienen que actualizar:** la versión del online pasó de 9 a 10.
- **Subir y bajar del coche:** el personaje se tiraba de cabeza y la puerta lo atravesaba. Ahora se para detrás de la manija, entra de lado, apoya un pie, se sienta y recién ahí suelta la puerta.
- **Lluvia y nieve:** ya no entran en ninguna casa, granero, fábrica ni debajo de un techo que construyas. Una de cada tres casas tiene **goteras**: cae la gota, suena, mancha el techo y deja un charco que crece mientras llueve.
- **Cama:** medía un metro. Ahora mide 0,9 x 1,95 m y ocupa **dos casillas**; con R gira hacia los cuatro lados. En partidas viejas se acomoda sola hacia donde quepa; si no hay sitio, queda el catre corto de antes.
- **Caída de los zombies:** antes giraban tiesos y rebotaban. Ahora ceden las rodillas, el cuerpo se vence hacia donde lo empujó el golpe (de espaldas o de bruces) y los brazos y la cabeza llegan después. También los rivales y los supervivientes.
- **Desmembrar:** con el zombie muerto en el suelo se le arrancan cabeza, brazos y piernas. Dos tiros de pistola por parte, uno de hacha o fusil. También con pala y armas de mano; con los puños no. Se guarda y se ve en compañía.
- **Disparar a los aliados:** las balas ya les dan. La primera la perdonan; a la segunda se van y, según su carácter, te atacan o huyen. Si matas a alguien, los que lo ven dejan de fiarse. La puntería automática no va hacia ellos, y a golpes no se les hace daño.
- **Cómo probarlo:** B para construir y elegir la cama (R gira). Mata a un zombie y dispárale en el suelo. En la vista de arriba, si no queda nadie de pie, el tiro va solo al cuerpo más cercano.
- **Cómo se comprobó:** guiones nuevos `tools/pruebas_casas/lluvia_dentro.gd`, `tools/pruebas_casas/camas.gd` y `tools/pruebas_zombis/caidos.gd`, más los de siempre del online (base, gente, rivales, botín, tiros), casas y sigilo. Todo bien. **Rendimiento:** los 7 casos de `comprobar.sh` siguen por debajo de la meta de 80 fps (peor 1 %: de 20 a 30 fps; media de 38 a 55), pero ya venía de antes. Medido seguido en la misma Mac, `main` y esta rama dan casi lo mismo de media: barrio 45 y 49 fps, este 53 y 54, horda 35 y 37 (una sola pasada de cada uno). Sigue pendiente en MS-27.
- **Sin comprobar:** los sonidos de oído, Windows, el mando y jugar una partida entera.
- **Límites conocidos:** al subir en primera persona no se ve el propio cuerpo. En la prueba automática del coche se sube y se baja bien, pero el coche no llega a arrancar, así que tirarse en marcha no quedó probado.
- **Dudas para Cristian:** ¿qué construcciones hacemos? La lista está en el documento «Pocalipto: qué más podríamos construir». ¿Los aliados perdonan la primera bala (así está) o ninguna?

## 26/12/2026 — El online casi completo, voz, averías y barrio con menos dibujo (pedido por Pablo: "seguí con lo que quede")
**Los dos jugadores tienen que actualizar:** la versión del online pasó de 8 a 9.
- **Online, el mundo es de todos (P3-59, MS-24, MS-23b):** ahora se comparten supervivientes, aliados, refugios, grupos rivales, búnker, almacén, huerto, bicis, garages, agua de las casas, puertas, ropa y techos. Si dos agarran lo mismo a la vez, se lo lleva uno solo y al otro le sale "A comrade was faster.". Se puede entrar con la partida empezada, y si alguien se corta de golpe la partida sigue.
- **Bicis en compañía:** antes no se podía montar; ahora sí, y se ve al otro pedalear.
- **Voz (P3-85, P3-86):** hablar de cerca (hasta 24 m, las paredes la apagan) y por el celular (con mala señal se entrecorta). Los infectados te oyen. El micrófono viene **apagado**: se prende en Options > Sound, hay que reiniciar una vez y se habla manteniendo Alt/Option. No se graba nada.
- **Averías (VH-08):** frenos gastados, pérdida de nafta (deja un rastro que se prende con un tiro o una botella), cadena de la bici que se sale (se pone con R) y empujar un auto entre dos para que arranque.
- **Infectados y muebles (MS-26):** ya no se traban en las casas medidas, y los muebles sueltos dejan de tapar el paso. En el campo se suavizaron los escalones de tierra más altos y el campamento "cuervos" quedó seco.
- **Fluidez (MS-25):** el barrio inicial se dibuja con cerca de la mitad de órdenes. A cambio hay más triángulos en las sombras y unos 0,6 s más de carga. **No sabemos todavía si suben los fps** (MS-27).
- **La radiación baja después de ganar.** Lo decidí yo; se apaga en F2 (`radiacion_baja`).
- **Las manos agarran:** en bici y al volante los dedos se cierran sobre el manubrio (quedaban colgando). En el online, los otros jugadores también llevaban todo con la mano abierta: ahora la cierran con el arma, el celular, el cigarrillo o la botella. Lo del manubrio se miró en fotos; lo demás, solo que se pide la pose correcta.
- **Exportar (P6-01):** salen las dos versiones, en `_instalables/` (no van a git). La de Mac abre el menú y sus datos cargan el mundo sin errores nuevos; la de Windows no se pudo abrir desde acá. Ninguna está firmada para la tienda.
- **Fallos viejos arreglados:** cerrar la ventana de un cuerpo revisado podía dejarte sin moverte, y la carretera del campo tapaba charcos y fuego.
- **Cómo probarlo:** en el menú, Online, uno crea y el otro entra. R repara en el capó o en la bici. Todo se apaga por separado en F2 (`gente_online`, `bicis_online`, `voz`, `frenos`, `fuga`, `cadena`, `empujar`, `muebles_pasar`); los de fluidez son `sombra_junta`, `interfaz_junta` y `bicis_juntas`.
- **Cómo se comprobó:** guiones con 2 o 3 copias del juego en la misma Mac, sin ventana: base, supervivientes y aliados, rivales, vehículos, bicis, empujar, voz con un sonido inventado, diez pruebas de casas y el final de campaña, todo bien. También guardar, menús, opciones y averías. En el repaso del mapa salió un aviso de un muro del borde, que es de la prueba: por ese lado hay mar.
- **Sin comprobar:** dos computadoras de verdad por internet, un micrófono real, los sonidos de oído, más de 3 jugadores, abrir la versión de Windows, jugar una partida en la versión exportada, el mando y los fps.
- **Límites conocidos:** el disparo de un invitado no prende los charcos, y cada computadora dibuja los suyos. La persona escondida en un ropero solo sale si lo revisa el anfitrión. Si el auto que empujan tiene otra falla, el invitado no ve el mensaje que lo explica.
- **Dudas para Pablo:** ¿La confianza de un superviviente es de todo el grupo (así está) o de cada uno? ¿2 aliados por jugador (así está) o 2 para todos? ¿Alt/Option está bien para hablar? ¿Los caídos pueden hablar para pedir ayuda (así está)? ¿El minimapa sigue sin mostrar a los demás? ¿Está bien que el nombre del otro se lea tenue a través de paredes? ¿Mojamos también las ruedas y el metal de las bicis con lluvia? ¿Suavizamos el corte del fuego grande contra el suelo? En pasto alto el charco de nafta casi no se ve: ¿lo marcamos más?

## 26/12/2026 — MS-28: cierre antes del online: que todo funcione, se use y se vea bien (pedido por Pablo)
Se repasó el juego por áreas con guiones que lo juegan solos y con fotos. Lo más importante:
- **Salir al menú ya no cuelga el juego.** Si se estaba amueblando una casa quedaba congelado para siempre; ahora tarda unos 0,3 s. Si no guardaste, avisa (hay que apretar dos veces).
- **El final ya no te mata.** Con mucha radiación ganabas, morías durante el final y se borraba la partida.
- **Mapa:** no quedan lagunas encima de las carreteras (en 6 mapas distintos) y los muros del borde ya no son más bajos que las lomas. Interruptor `caminos_secos`, hay que reiniciar.
- **Menús:** Esc sale de construir y vuelve atrás en el celular; arreglados los créditos, el creador de personaje, la pausa y la pantalla de muerte. Hay 13 recetas nuevas para materiales que no servían para nada, y se puede hervir el agua del balde.
- **Personajes:** se ven los gestos de comer, beber, vendarse y recargar; los objetos en la mano tienen sus colores (salían blancos); nadar, caer y morir sin saltos. Los infectados y rivales trabados buscan otro camino.
- **Vehículos:** al cargar la partida se conservan motor, fuego, ruedas y marcas de bala. Frenar o dar volantazos suelta a los infectados también en el bus, el blindado y el golf. La ambulancia sigue curando estacionada. Si la mochila está llena, el capó lo avisa.
- **Gráficos:** luz de borde en personajes y animales, contraluz en plantas y telas, reflejo de nubes y orillas en el agua, menos titileo al moverse, paredes sin rayas, alambre de espino entero, polvo y luciérnagas redondos. Interruptores `luz_borde` y `reflejo_agua`. La oscuridad de la noche no se tocó.
- **Casas:** puertas del campo que quedaban tapadas por bancos o leña (8 de 60 casas), y el baño ya no aparece dentro de la sala en las casas del barrio inicial (pasaba en 177 de 836). La bombilla del ático ya no flota, entrar por la ventana ya no te sube de golpe, y las partidas viejas cargan. Hay sonidos nuevos en puertas, cajones, luz, cofre, gas, cocina y construcción. Al bajar al búnker la pantalla funde a negro, y los vehículos altos se aclaran cuando te tapan. Interruptores `zombis_rodean`, `vehiculos_fantasma` y `bunker_fundido`.
- **Cómo probarlo:** jugar normal. Vale la pena mirar: salir al menú (Esc), subirse a un bus con infectados encima y sacudirlo, comer y beber en tercera persona, y el agua al atardecer.
- **Sin comprobar:** los fps, el online con dos computadoras, Windows, el mando y los sonidos de oído. Nadie jugó la campaña de corrido desde el día 1. La versión del online subió a 8: los dos jugadores tienen que actualizar.
- **Conviene entrar a mano:** el caminante automático no pudo llegar a 10 de 76 cuartos ni salir de 5 de 8 edificios. Creemos que se le cruzaban personajes, porque el cálculo de caminos llega a casi todo (425 de 428 puertas, 493 de 499 cuartos), pero no está confirmado. Son: casa de dos pisos, casa doble, centro de cultura, milicia, consultorio, oficina y barraca.
- **Quedó sin arreglar:** un charco chico en el campamento "cuervos" en algunos mapas y bancos de tierra de hasta 1,5 m en el campo. Caer por la ventana de la dacha con galería te deja sobre los muebles del garaje, en un edificio un mueble puede tapar una oficina, y una puerta de tienda detrás de la persiana se carga cerrada.
- **Dudas para Pablo:** ¿un choque fuerte te lastima si vas dentro? ¿Está bien aguantar 10 a 15 s quieto con dos infectados encima? ¿Bajamos la radiación después de ganar? (recomiendo que sí: hoy todavía puede matarte y borrar la partida). ¿Morir en la planta antes de prender el generador borra la partida? ¿Las armas de golpe se gastan? ¿Un territorio rival cae aunque queden 5 vivos? ¿El oso ataca si lo acaricias? ¿Al salir avisamos o guardamos solo? ¿Más luz de borde de noche? ¿El atardecer de las 19 h queda tan naranja? ¿Usamos los 3 aullidos de perro? ¿Cómo aparecen Pablo y Cristian en los créditos? ¿Está bien que un 6 % de las casas del barrio inicial no tenga baño, y que 110 de 836 lo tengan en un dormitorio? ¿Las paredes que tapan quedan al 8 % visibles o al 20 % que se pidió primero? ¿Escondemos la puerta del ático cuando se esconde el tejado?

## 25/12/2026 — P3-93: menú de desarrollo arreglado (pedido por Cristian)
- **Qué pasaba:** el menú (F2) ya tenía 188 opciones en una sola lista, unas siete veces más alta que la pantalla. Los materiales infinitos quedaban en el medio, no había forma de bajar y no respondía al ratón. Además, con los infinitos puestos, el inventario solo enseñaba 12 de los 152 objetos.
- **Qué cambió:** el menú cabe en la pantalla y va por secciones (Main, Items, Go to, Camera...). Materiales infinitos e inmortal son lo primero. Se usa con ratón (clic y rueda) o con teclas.
- **Nuevo:** la sección Items añade 10 de lo que elijas, si cabe en la mochila.
- **Inventario:** con infinitos se ven todos los objetos, deslizando. Al quitar los infinitos la mochila vuelve a lo que llevabas antes (antes quedaban 5 de cada cosa y no se podía ni cargar).
- **Cómo probarlo:** F2 (fn + F2 en el Mac), F9 o la tecla de debajo de Esc. Clic en "Infinite materials" y luego Tab. Prueba automática: `tools/pruebas_menu_dev/probar.gd`.
- **Sin comprobar:** con mando y en el online.

## 24/12/2026 — MS-14 y MS-16: más fluidez con el mismo aspecto (pedido por Pablo)
- **Menos dibujo en las casas:** cada piso hace su sombra de una sola pieza, y los muebles bajo techo ya no hacen sombra de luna (el techo la tapaba igual). En un recorrido por 12 casas de los pueblos, cerca de un 20 % menos de órdenes de dibujo; cambia mucho según la casa. En las fotos de control la diferencia es de 0,1 % o menos.
- **Menos parones al crear cosas:** casas, techos, parcelas del campo e infectados se arman en trocitos o en otro hilo. En el mismo paseo por el mismo mapa (una pasada de cada uno), los trabajos de más de 4 ms bajaron de 38 a 5, y el peor de 96 a 12 ms.
- **Infectados más baratos:** entre un 25 y un 45 % menos de cálculo. Los que están lejos y tranquilos se duermen, y los que no se ven se animan menos veces. Las bicis quietas también se duermen.
- **De paso:** las nubes tapan la luna a su velocidad de siempre (con el cambio iba a la mitad), y se quitó un aviso de error al borrar cosas ya borradas.
- **Cómo probarlo:** pasear por los pueblos y entrar a las casas, de día y de noche. Son cuatro ahorros que se apagan por separado: `sombra_unida`, `sombra_muebles`, `creacion_fina` y `calculo_fino` (en `scripts/ajustes.gd`).
- **Sin comprobar:** Los fps totales no se pudieron medir: la computadora estaba muy cargada con otros trabajos y los tiempos salían distintos en cada pasada (MS-27). Tampoco el online con dos computadoras, Windows, los sonidos, las partidas viejas, un auto chocando una bici dormida, cuánto tarda ahora la pantalla de carga, ni la luna con nubes vista en el juego. El cartel de "usar" puede tardar unos fotogramas más en salir.
- **Dudas y pendientes:** en el barrio inicial no baja nada el dibujo (sombras de piezas sueltas, interfaz y bicis): es el paso siguiente, MS-25. En la dacha con torre los infectados se traban contra una pieza de la casa; ya pasaba antes (MS-26).

## 23/12/2026 — MS-23 Escaleras por fuera, techos y áticos (pedido por Pablo)
- **Escaleras por fuera** en parte de los edificios de los pueblos: de incendios en zigzag, de hierro pegada a la pared, de madera hasta el ático y de mano apoyada. Alguna está rota. Por las de escalones se camina; las de mano se trepan con manos y pies.
- **Techos:** se anda por las azoteas (depósito, ventilación, tumbonas, carteles). En los tejados suaves se va despacio y en los empinados se resbala hasta el alero. Caer hace daño según la altura (3 m nada, 5 m bastante, 8 m mata).
- **Entrar y salir por arriba:** trampillas, caseta de azotea, puerta y ventana de ático, y escalera plegable. Algunas están trabadas y se fuerzan haciendo ruido.
- **Áticos** con trastos, botín y a veces un infectado. Los infectados suben por los escalones, pero no por las escaleras de mano. Todo se guarda con la partida.
- De paso: ya no nieva dentro de las casas de los pueblos.
- Al unirlo con los baños: en la cabaña la escalera del ático caía delante de la puerta de la cocina, se corrió; y ya no se ponen muebles al pie de ninguna escalera de trampilla.
- **Cómo probarlo:** menú de depuración, "Go to: a block with a fire escape" (y los de caged ladder, attic stairs y leaning ladder). E para agarrarse o abrir, arriba y abajo para trepar, correr para ir más rápido, rodar para soltarse. Se apaga en F2, "techos" (hay que reiniciar).
- **Sin probar:** online con dos jugadores, primera persona, cómo suena, partidas viejas y rendimiento (en las fotos de prueba, saltando de casa en casa, se vieron 10-14 fps: hay que medirlo). Detalles por revisar: la bombilla del ático parece flotar cuando se esconde el tejado, y el gesto de entrar por la ventana.
- **Dudas para Pablo:** el barrio inicial no lleva escaleras, porque su techo es de otra clase y habría que rehacerlo, ¿lo quiere? ¿Está bien que un 30-40 % de los pasos estén trabados y que un 18 % de los techos tengan un infectado?

## 23/12/2026 — MS-22: casas que funcionan: agua, baños, piletas y ventanas (pedido por Pablo)
- **Qué cambió:** las casas tienen cocina y baño que se usan. Cada casa tiene agua limitada (limpia, turbia o radiactiva): se puede beber, lavarse y llenar la bañera. Con un balde se apagan hornallas, fogatas y autos. Hay piletas cavadas, de lona y tanques australianos: se congelan, y los infectados se caen adentro. La tierra alrededor de las piletas se deshace en el pasto.
- **Ventanas:** se entra por ellas. Romperlas hace ruido (llama infectados a 26 m con la mano, 22 m con herramienta) y a veces te cortas. Los infectados trepan por las rotas.
- **Cómo probarlo:** ventana: E abrir, F romper, Espacio trepar. Canilla: toque de E bebe, E mantenida lava, R llena. Balde: E agarra o llena, F tira el agua, R lo deja. Cocina a gas: R (con fósforos). En F9, "Windows…" y "Water at home…".
- **Sin comprobar:** el online con dos computadoras (el balde en la mano no lo ven los demás), los sonidos, los vehículos contra una pileta cavada, el hielo con frío de verdad y el rendimiento.
- **Dudas:** ¿55 % de cortarse con el vidrio es mucho? ¿35 % de casas sin agua? ¿Queremos incendios de casas?

## 23/12/2026 — MS-21: equipo y mochilas (pedido por Pablo)
- **Qué cambió:** 19 piezas hechas en Blender (7 mochilas, 3 cinturones, 4 chalecos, 5 cascos). Se ponen en la ventana de equipo de Tab, se ven en el cuerpo, protegen y se gastan. Clic derecho emparcha (+35 %, con un trapo o chatarra). La partida nueva empieza con una mochila básica (25 kg, 12 huecos).
- **Cómo probarlo:** Tab. Tecla 9 para los bolsillos del cinturón. En F2, "Gear: one of each piece…" y "Gear: take a test hit".
- **Sin comprobar:** online, sonidos, la ventana con teclado o mando y el rendimiento. Con los personajes viejos no se ve el equipo.
- **Dudas:** ¿todos arrancan con la mochila básica a la vista? El desgaste es por tipo de pieza, no por unidad. Nada hiere todavía al jugador con balas. Algunas texturas llevan letras Impact y Arial de macOS: revisar la licencia antes de Steam.

## 23/12/2026 — MS-20: terreno orgánico (pedido por Pablo)
- **Qué cambió:** calles, veredas, plazas, caminos, orillas, nieve, puerto, planta y zona radiactiva se funden con el campo: bordes irregulares, esquinas redondas y cordones gastados (`scripts/3d/suelos/manto.gd`). Las lagunas ya no tapan calles de los pueblos.
- **Cómo probarlo:** caminar por un pueblo y salir a la carretera.
- **Sin comprobar:** rendimiento, online, minimapa, noche y búnker cavado. Los muelles de hormigón siguen rectos a propósito.
- **Dudas:** ¿más o menos desgaste en las veredas? ¿Los muelles, rectos o rotos?

## 23/12/2026 — MS-19: pueblos con criterio, garajes y feria (pedido por Pablo)
- **Qué cambió:** las casas tienen garaje con portón que se abre, auto adentro, banco de trabajo y un armario que guarda tus cosas. Autos y bicis ya no aparecen al azar: están donde hay gente, y los abandonados cuentan qué pasó. Barrios más tupidos, avenida con curvas, plaza con fuente, feria de 12 puestos y cancha de fútbol.
- **Cómo probarlo:** el garaje cerca del comienzo. E abre; en el armario W/S elige, A/D cambia de lado, E pasa uno, R pasa todo. Seguir la avenida hasta la feria.
- **Sin comprobar:** garajes y armario en online, y el rendimiento de la feria.

## 23/12/2026 — MS-18: botín en todas partes, y textos y logo (pedido por Pablo)
- **Botín:** casi no quedan muebles vacíos y los edificios dan entre 30 y 45 % más. Los autos tienen baúl, guantera y asientos según su historia. Los infectados y rivales muertos se revisan con E y llevan lo que les corresponde. En rutas y bosques hay valijas, campamentos y cajas de ayuda. La tabla está en `datos/botin.gd`.
- **Textos y logo:** los textos del juego quedan en inglés (el ruso, solo de adorno). Logo nuevo: letras rectas y la A con estrella roja, con "REAL COMMUNISM". Las otras versiones están en `_referencias/logo/`.
- **Cómo probarlo:** E sobre un infectado muerto, o en el baúl de un auto abandonado.
- **Sin comprobar:** baúles y cabinas en online, y el rendimiento.
- **Dudas:** ¿es mucho o poco botín? ¿Cuánto duran los cuerpos? ¿Qué objetos nuevos hacemos primero?

## 23/12/2026 — MS-10c, MS-09b y parte de MS-17: la partida entera entre dos (pedido por Pablo)
- **Qué cambió:** el invitado hace todo en la planta igual que el anfitrión, y los dos ven el mismo avance, el mismo ataque, el amanecer y la hoja final. La partida usa el decreto del anfitrión sin tocar los ajustes del invitado. Los botes y la grúa funcionan entre dos. Se puede entrar con la partida empezada, y si uno se va no le rompe el juego al otro.
- **Arreglado:** el botón KEEP PLAYING dejaba al jugador clavado, también jugando solo. Con nieve, las paredes y los techos que se vuelven transparentes dejaban manchas blancas en el aire: ahora pierden su nieve mientras no se ven y la recuperan después. Alrededor del reactor la nieve se derrite con un borde suave.
- **Cómo probarlo:** uno crea la partida y el otro entra con el código; en la planta, E para todo. Los dos necesitan la misma versión del juego.
- **Comprobado:** dos copias del juego en la misma Mac, y fotos del reactor nevado. **Falta:** dos computadoras de verdad por internet, un corte brusco de conexión, tres jugadores, escuchar los sonidos y mirar los techos de las casas con nieve al entrar. Con dos juegos abiertos en la misma Mac se vio un tirón de 1,5 segundos en el bote. Las bicis siguen sin funcionar en online (el juego lo avisa).
- **Duda para Conie y Pablo:** ¿la hoja final muestra solo los acompañantes de cada uno, como ahora, o los de los dos?

## 23/12/2026 — MS-14 y MS-16 (en curso): menos tirones al moverse por el mundo nuevo (pedido por Pablo)
- **Qué cambió:** los choques de los árboles y las piedras se calculan en otro hilo y se crean de a pocos; las puertas, las lámparas, los animales y los afiches preparan sus cosas en la pantalla de carga. Se ve igual que antes.
- **Medido** (3 pares con el mismo mapa, 20 segundos de viaje): los tirones de más de 25 ms bajan de 63–100 a 14–27, el peor baja de 114–136 a 54–60 ms, y los fps suben de 66–76 a 81–85.
- **Cómo probarlo:** caminar o conducir lejos. En F2, "Smoother world streaming" apaga la parte de los choques y las casas, para comparar.
- **Falta:** no se llega a la meta de la regla 8 (peor 1 % por encima de 80 fps y ningún tirón de más de 25 ms): quedan tirones de 25 a 60 ms al moverse. No se pasó `comprobar.sh`. Sin medir: tiendas, fps junto al koljós, más casas de noche, online y Windows.

## 23/12/2026 — MS-10 y MS-11: la planta nuclear, cómo se gana y un comienzo en el medio de la nada (pedido por Pablo)

- **La central, a nivel del suelo.** Junto al mar el terreno subía unos 60 cm y tapaba el piso del reactor y las ruedas del camión. Ahora el prado de la central es llano (`costa.gd`). Probado: partida completa en la central, de la garita al resultado, sin errores.
- **El comienzo:** una partida nueva empieza lejos de todo, en una parada de autobús soviética con mosaico y un horario absurdo. El humo de la planta en el horizonte marca adónde ir. La cartilla de cuotas (tecla 0) dice qué falta hacer. Por la mañana hay parte de radio, y con los días aparecen más infectados cerca de la planta.
- **La planta:** una por partida, junto al mar: valla, garita, sala de turbinas, oficinas de dos pisos y el reactor abierto. La radiación baja con traje, máscara y pastillas de yodo. Ir el primer día es ir sin equipo; ir tarde es encontrarla llena (4 infectados el día 1, 21 el día 15).
- **Cómo se gana:** 3 fusibles y combustible → generador → llave del director → consola → manivela (mantener E) → aguantar el ataque. Después hay amanecer, hoja de resultados y la opción de seguir jugando.
- **Decretos:** cada victoria abre la dificultad siguiente (siete: solo gordos, infectados más rápidos, invierno, raciones…). Se eligen al crear la partida. Los infectados nunca corren más que tú.
- **Arreglos:** el creador de personajes no abría en `main` desde la unión anterior. El armero de los guardias de la planta nunca daba un arma. Había dos objetos distintos llamados "yodo".
- **Cómo probarlo:** New game → decreto → personaje. E en el buzón o el banco, WASD para levantarse, 0 para la cartilla. Para saber dónde está la planta, lee el periódico del tablón del pueblo. Interruptores "planta" y "campana" en F2.
- **Sin comprobar:** la dificultad real (la prueba usó vida fija, poca radiación e infectados quietos), morir dentro de la planta, el online de la planta (el invitado no ve el progreso ni el final), el selector de decretos con ratón y mando, los sonidos y el rendimiento.
- **Dudas:** ¿la tapa del reactor sigue bajando si sueltas la manivela? Encendido el generador, morir te devuelve a la última partida guardada; antes de eso, la borra: ¿lo dejamos así? ¿La planta está bien de distancia? ¿Los decretos se abren de a uno o todos desde el principio?

## 23/12/2026 — MS-07b, AR-03, MS-15, MS-13, MS-07c y MS-05b: el mundo nuevo, con amigos (pedido por Pablo)

- **Qué cambió:** jugando con amigos se ve el arma que lleva cada uno, sus disparos y sus botellas incendiarias, y el fuego quema de verdad. Los invitados ven moverse y morir a los animales y pueden cazarlos (la carne es de quien lo mata), y cada uno ve el perro del otro. Las monedas de los invitados cuentan, y el recaudador le puede cobrar a cualquiera; su maletín devuelve lo cobrado una sola vez.
- **También jugando solo:** el recaudador cobraba y además pegaba (era un error); ahora solo cobra. Los armeros y el blindado llevan botín militar, y los comercios, botín de tienda. La pirámide de latas caída ya no estorba ni se vuelve a armar. El comedor tiene puerta trasera.
- **Cómo probarlo:** los dos jugadores necesitan esta versión (el juego en línea pasa a la versión 5). Uno crea la partida y el otro entra con el código. Disparen (1), cacen un animal y denle una moneda (3) a un infectado. Prueba automática: `tools/pruebas_compania/probar.sh`.
- **Sin comprobar:** lo del anfitrión visto por el invitado, los sonidos, tres o más jugadores, entrar con la partida empezada, cortes y conexión por internet (MS-17).
- **Dudas:** ¿se guarda el perro del invitado en su propia partida? ¿El maletín le devuelve lo cobrado solo a su dueño (como ahora) o a quien lo abra?

## 23/12/2026 — MS-09 Mar, río, puerto y borde del mundo (pedido por Pablo)
- **Qué cambió:** al norte hay un mar con playa, rocas, olas y la luna sobre el agua. Un río navegable llega hasta el barrio y pasa bajo dos puentes, que se cruzan a pie y en coche. Al final de la carretera norte hay un puerto con grúa que se usa, contenedores, galpón, faro y un barco varado. Hay botes para usar; se puede nadar, pescar y asar el pescado. El mundo ya tiene borde: en el mar, boyas del Estado, niebla, un altavoz que avisa y una corriente que te devuelve.
- **Cómo probarlo:** E para subir a la lancha del embarcadero, al suroeste del barrio; río abajo hasta el mar y luego al norte hasta las boyas. J abre el mapa. Se apaga con el interruptor "mar" del menú F2.
- **Sin comprobar:** los sonidos (nadie los escuchó), el mapa del teléfono, guardar y cargar una partida entera, jugar con otros y el rendimiento.
- **Dudas:** ¿está bien el mar al norte? Con el mar encendido, la luna pasa a ese lado para reflejarse. ¿Gustan la voz del altavoz y el volumen del mar?

---

## 23/12/2026 — MS-05 Tiendas, comida y curas (pedido por Pablo)
- **Tiendas:** supermercado Abundancia Nº 4 (vacío, con una cola de infectados que todavía espera), farmacias, almacenes, panaderías, kioscos, bares y comedores. Persianas que se levantan a tirones, alarma, cámara frigorífica y talones de racionamiento: si enseñas uno, los infectados hacen fila.
- **Comida y curas:** 34 objetos con efectos propios. Lo fresco se pudre y lo crudo se cocina en una fogata, una cocina de gas o la estufa de leña.
- **Casas:** todos los pisos amueblados. Las radios de las casas emiten Radio Unanimity.
- **Rendimiento:** al acercarse a las casas, el peor tirón bajó de unos 200 ms a 73 ms (medido con el ordenador ocupado). Siguen quedando tirones de más de 25 ms, así que todavía no se cumple la meta de `PLAN_RENDIMIENTO.md`. `comprobar.sh` no se corrió (Pablo pidió dejarlo para después).
- **Cómo probarlo:** ve a (-255,-55), tira tres veces de la persiana y usa un talón desde la mochila. Se apaga en F2 con "tiendas".
- **Sin comprobar:** los sonidos de oído y el online.
- **Dudas:** ¿está bien la probabilidad de enemigo escondido en un mueble (30 % en tiendas, 6 % en casas)? ¿Gustan los nombres de las gasolineras (STATE GAS STATION No. 1, FUEL BY COUPON, LAST PUMP OF THE PLAN)?


## 23/12/2026 — MS-07 Vehículos y armas de aire soviético (pedido por Pablo)
- **Vehículos:** la calle se llenó de Latas (sedán, familiar y cargada), que arrancan cuando quieren. La policía ahora es МИЛИЦИЯ. También camioneta del kolkhoz, furgón ХЛЕБ, autobús de la fábrica y moto con sidecar.
- **Armas:** seis de fuego, siete de golpe (la hoz y el martillo salen las dos) y la botella incendiaria. Las largas ocupan las dos manos: sin luz del teléfono. Hay poca munición.
- **Dónde salen:** baúles, patrulleros, gente de otros grupos, muebles viejos y también los muebles nuevos (roperos, talleres, armeros, cajas fuertes).
- **Tecla nueva:** 8 = siguiente arma.
- **Cómo probarlo:** `tools/patio_vehiculos.sh`. Tab y usar el arma en la bolsa; clic o K para disparar o golpear.
- **Sin comprobar:** online con dos jugadores (el fuego de la botella no se manda), los sonidos de oído, la primera persona real y el rendimiento.
- **Dudas:** ¿el hacha que mata de un golpe es demasiado? ¿La Lata que no arranca 1 de cada 5 veces divierte o molesta? (`tose` en `datos/vehiculos.gd`)


## 23/12/2026 — MS-06 y MS-08 Invierno, ropa de abrigo y vicios (pedido por Pablo)

- **Nieve:** hay zonas nevadas y nevadas que entran poco a poco. La nieve se junta en suelo, tejados, árboles y autos, quedan huellas y el hielo resbala.
- **Frío:** depende de la hora, el clima, el techo, el fuego, lo mojado y la ropa. Primero tiemblas, después corres menos y apuntas peor, y al final te hace daño.
- **Ropa de invierno:** 13 prendas para encontrar y ponerse desde la mochila, y opciones nuevas en el editor de personajes. El pueblo y los infectados también van abrigados.
- **Vicios:** fumar calma pero te delata; el vodka calienta y marea (hipo, vómito y desmayo corto); la sentadilla de barrio la copian los compañeros.
- **Cómo probarlo:** 4 fumar, 5 vodka (mantener: tirar la botella vacía), 6 sentadilla. Se apaga en F2 con "frio" y "vicios".
- **Sin comprobar:** la primera persona real con guantes y mangas, las teclas 4 y 5 pulsadas de verdad, la pestaña de invierno del editor, online, guardar y cargar desde el menú, los sonidos de oído y el rendimiento.
- **Detalles:** queda un triangulito azul en el hombro de un cuerpo (flaca) y los guantes no se dibujan en los personajes lejanos.
- **Dudas:** ¿el frío aprieta lo justo? (los números están en `datos/invierno.gd`). ¿Hay demasiada ropa y botellas por el suelo?

## 23/12/2026 — MS-03 Animales y mascota (pedido por Pablo)

- **Perro:** hay uno callejero cerca del inicio. Si le das de comer firmas su "Certificate of Comradeship", le pones nombre y es tuyo hasta la muerte. Te sigue, corre junto a la bici, viaja en el auto, avisa de los infectados y pelea. Si muere, lo puedes enterrar con su nombre.
- **Loro:** va al hombro y repite consignas.
- **Granja:** koljós "Bright Udder" con vacas, cerdos, gallinas, ovejas, cabras y caballo. Se ordeña y se juntan huevos.
- **Salvajes e infectados:** ciervos y liebres que huyen; lobos de noche, jabalíes y osos que atacan; y cinco especies infectadas. Se cazan, se faenan y se asan en un fogón, que también espanta a los lobos.
- **Cómo probarlo:** dale comida al perro (E). Después, E = acariciar, Y = sentarse o seguir, 7 = silbar. Se apaga en F2 con "animales" y "mascotas".
- **Sin comprobar:** el rendimiento junto al koljós (se vieron unos 10 fps con animales y 17 sin ellos, con el ordenador saturado: no sirve como medida), los sonidos de oído, guardar y cargar desde el menú, y el hambre larga del perro. En online los invitados todavía no ven animales ni mascota.
- **Detalle:** en el auto, el pecho del perro atraviesa un poco la puerta y el vidrio no baja.
- **Dudas:** el oso mata en unos 4 s si te quedas quieto, ¿más suave? ¿El perro puede morir por un accidente tuyo (atropello o bala) o solo por infectados y fieras?

## 23/12/2026 — MS-02 Muebles y objetos soviéticos (pedido por Pablo)

- **305 piezas hechas en Blender** para 24 tipos de cuarto: cocina, sala, dormitorio, baño, taller, escuela, oficina, consultorio, comercio y más. Cada cuarto se arma solo con muebles que tienen sentido.
- **Se usan:** roperos, heladeras y cajones se abren y guardan cosas. Te puedes sentar, prender la tele o la lámpara si hay corriente, abrir canillas, llamar por un teléfono que contesta tonterías y leer formularios.
- **Físicas:** las botellas se rompen y las ollas ruedan. Hay 25 objetos nuevos de inventario con su icono.
- **Cómo probarlo:** entra en las casas y la tienda del pueblo de Thornville y pulsa E en los muebles. Para levantarte, muévete. Se apaga en F2 con "casas nuevas" (pide reiniciar).
- **Sin comprobar:** el rendimiento (en las fotos dentro de las casas el contador marcaba entre 12 y 22 fps, con otros programas trabajando a la vez: hay que medirlo bien), los sonidos de oído, dormir en las camas nuevas, guardar y cargar desde el menú, y online.
- **Dudas:** ¿las cosas sueltas (botellas, sillas) deben verse igual para todos en online? Ahora cada jugador ve las suyas.

## 23/12/2026 — MS-01 Casas y pueblos nuevos (pedido por Pablo)

- **16 edificios distintos:** dachas, casa de dos pisos, casa doble, bloque de paneles, barraca, granja, garajes, escuela, casa de cultura, milicia, consultorio y tienda.
- **Dos pisos de verdad:** la escalera se sube andando y la cámara oculta lo que queda por encima. Infectados y compañeros también suben.
- **Tres pueblos ordenados** con plaza, fuente y monumentos, y casas sueltas por el campo. El barrio inicial estrena marcos de ventana tallados.
- **Cómo probarlo:** ve a un pueblo, abre puertas con E y sube las escaleras. Se apaga en F2 con "casas_nuevas" (y partida nueva).
- **Sin comprobar:** el rendimiento (se vieron parones en las pruebas, uno de 1,8 s en el barrio inicial, sin causa conocida; las casas montadas no se desmontan al alejarse), los sonidos de oído, cargar una partida desde el menú, primera persona dentro, online, y varias plantas recorridas por dentro (escuela, barraca y consultorio, entre otras).
- **Dudas:** ¿el barrio inicial se queda de ladrillo o se cambia entero? ¿Más casas sueltas por el campo?

## 23/12/2026 — MS-04 Propaganda, radio, título y zombies que piden monedas (pedido por Pablo)

- **Menú:** título nuevo, POCALIPTO y debajo "El verdadero comunismo". La letra y los colores van también en tarjetas de día, pausa y pantalla de juego. Los textos cuentan la historia nueva.
- **Carteles:** 24 afiches, 12 vallas y 4 pancartas propios, en paradas, postes, paredes y carreteras.
- **Altavoces:** sueltan anuncios y atraen infectados. Se apagan o se rompen a tiros.
- **Radio:** 6 canciones provisionales con letra y 36 textos de locutor, en casas y vehículos. Las definitivas se harán con creadores de IA (MS-12): se cambia el archivo y su ficha en `datos/radio_canciones.gd`.
- **Monedas:** los infectados te piden una porque el dinero es de todos. Si tiras una, se pelean por ella.
- **Recaudador de impuestos:** te roba y huye. Si lo matas, recuperas todo.
- **Cómo probarlo:** 3 tira una moneda, B prende la radio del vehículo, E la de casa. En F2: "propaganda" y "limosna".
- **Sin comprobar:** nadie escuchó el audio (solo se midió), la tecla B en un vehículo, romper un altavoz de un disparo, guardar y cargar con el maletín o un altavoz roto, y jugar online (las monedas de un invitado no distraen y el recaudador solo roba al anfitrión).
- **Dudas:** ¿el recaudador sale demasiado o demasiado poco (primera vez entre los 4 y los 10 minutos)? Nunca se lleva la pala, ¿está bien? Si escapa, vuelve más tarde con lo robado, ¿o mejor que se pierda?

## 23/12/2026 — AR-01, AR-02, VH-14 y VH-15 Pistola de verdad y choques contra infectados (pedido por Pablo)

- **Balas:** se empieza con 15 en el arma y un cargador en la mochila. Se recarga con R (2,15 s) y se guarda con la partida. Es provisional, hasta que haya balas para encontrar.
- **Disparo:** tirar seguido abre la puntería. Hay retroceso, fogonazo que alumbra, humo, casquillo que cae y ruido que se oye a 34 m.
- **Celular:** alumbra en la mano izquierda mientras la derecha dispara, solo con armas de una mano.
- **Más armas:** cada una es una ficha en `datos/armas.gd`.
- **Atropellos:** según la velocidad y el peso, el infectado trastabilla, cae y se levanta, o sale despedido y muere. El vehículo pierde velocidad. Con golpe sonoro, sangre y polvo.
- **Trepados:** un frenazo los suelta en menos de medio segundo y zigzaguear, en unos 2. Con la ventana sana se quedan por fuera.
- Los sonidos los hicimos nosotros por código (`armas.py` y `atropellos.py` en `tools/mundo_vivo/sonido/`).
- **Cómo probarlo:** 1 saca la pistola, K dispara (o clic en primera persona), R recarga, L prende la luz. Los choques se apagan en F2 ("atropellos" y "trepados_sueltan").
- **Comprobado con todo junto:** tiros, recarga, guardado, puntería y choques de sedán, bus y bici. Sin errores.
- **Sin comprobar:** cómo suena, que los infectados vengan al oír un tiro, las teclas a mano y el rendimiento. Online, los demás todavía no ven tus tiros (AR-03).
- **Dudas:** la bici tira pero nunca mata, ¿está bien? En primera persona el celular se ve grande y casi no se ve la mano que lo sostiene. El infectado tirado en el capó queda un poco en el aire.

## 23/12/2026 — AJ-02 Infectados más lentos, sin signos en la cabeza y ojos a menos distancia (pedido por Pablo)

- **Velocidades:** cada infectado tiene la suya. De cada 10, unos 6 son lentos (1,7 a 2,2 m/s), 3 normales (2,2 a 2,7) y 1 rápido (3,2 a 3,7). Tú andas a 2,5 y corres a 5: corriendo no te alcanza ninguno. El radiactivo pasa de 2,9 a 2,2.
- **Cansancio:** con la energía llena se corre unos 11 segundos seguidos (antes, 4,5).
- **Signos:** se quitan el "!" y el "?" de encima de la cabeza, en infectados y en rivales humanos.
- **Ojos de noche:** se ven enteros hasta 22 m y se apagan del todo a los 38 m (antes, 70 y 120).
- **Cómo probarlo:** de noche, dejar que te persigan y correr con Shift.
- **Comprobado:** reparto de velocidades, 11,3 s corriendo a 5 m/s y foto de los ojos a 12, 20, 28, 34 y 45 m. Sin medir rendimiento.
- **Dudas:** los rivales humanos siguen a 3,8 m/s (más rápidos que tú andando). ¿Se dejan así? Siguen avisando con su mensaje en pantalla.
- Para ajustar: `VELOCIDADES_PERSEGUIR` en `enemigo_3d.gd` y `ENERGIA_POR_SEGUNDO` en `jugador_3d.gd`.

## 23/12/2026 — SO-10 a SO-13 Sonido de ambiente nuevo y clima lento (pedido por Pablo)

- **Clima lento:** un cambio tarda unos 2 minutos reales. Primero se nubla, después sopla el viento y al final llueve.
- **Ambiente menos selvático:** hay menos pájaros y grillos, y paran y vuelven. Los pájaros se van si pasa un infectado cerca.
- **Sonidos del lugar:** ráfagas en árboles y pasto, carteles, persianas, papeles, caños, peces, orilla y canaletas en las casas cuando llueve. No se repiten seguido.
- **Misteriosos:** cada 1,5 a 4 minutos, algo a lo lejos (un golpe, metal, un lamento, una campana, un disparo). De noche, más seguido.
- **¿Hay alguien?:** si hay un infectado cerca que no te vio, el ruido sale de donde está. Si no hay nadie, casi siempre hay silencio.
- **Lluvia:** suena distinta entre hojas, en la calle y dentro del auto (sobre la chapa).
- **Autos:** los infectados golpean la chapa, el vidrio y rasguñan. El motor recién apagado hace "tic" mientras se enfría.
- **Susto:** de noche, con la luz del celular, alumbrar de golpe a un infectado cerca. El primero de cada noche siempre suena; después, a veces.
- Los 65 sonidos los fabricamos nosotros por código (`tools/mundo_vivo/sonido/entorno.py`).
- **Cómo probarlo:** F2, lista de sonido: cada parte nueva se prende y se apaga ahí. El clima también se cambia desde F2.
- **Comprobado:** que cada sonido salta cuando debe, salvo los peces, los pájaros que se van y el ruido según haya alguien.
- **Sin comprobar:** cómo suena de oído (volúmenes y gusto) y el rendimiento.
- **Para Conie y Pablo:** ¿qué sonido molesta o sobra? Diciendo el nombre se saca.

## 23/12/2026 — VH-11, VH-12 y VH-13 Botes, subir y bajar, y el menú del motor (pedido por Pablo)

- **Botes:** si el bote toca agua en su mayor parte y aceleras, vuelve despacio al lago. Si está del todo en tierra, no vuelve. Desde el agua ya no puede encallar entero: siempre queda una parte mojada. Ya no se ve agua dentro, y se puede bajar cerca de la orilla.
- **Subir y bajar:** el personaje va hasta la puerta, la abre, se sienta mirando hacia adelante y la cierra. Para bajar hace lo contrario. En bicis, motos y botes sube por el costado. La cabeza ya no atraviesa el techo.
- **Menú del motor:** se ve solo el motor, sobre un banco de taller, con la batería, el radiador y la rueda al lado. Hay tres motores (de nafta, eléctrico y chico) y sirven para cualquier vehículo. El ratón lo hace girar.
- **Pruebas:** las ventanas de prueba ahora son invisibles: no ocupan la pantalla, no roban el foco ni agarran el ratón (`tools/capturas_luz/godot_quieto.sh`).
- **Cómo probarlo:** menú > Vehicle yard. E para subir y bajar; en el frente del auto, abrir el capó; en el poste, ir al lago de los barcos.
- **Sin comprobar:** jugarlo a mano; subir y bajar en primera persona; los asientos de atrás. Online, los demás solo ven al personaje deslizarse y aparecer sentado.

## 23/12/2026 — VH-10 Los vehículos nuevos en las rutas y la bici que vibraba (pedido por Pablo)

- **Autos en las rutas:** los autos oxidados de utilería ya no están. En su lugar (cuneta, choques y campo) hay vehículos de verdad: se abren, se registran y algunos andan. Hay por lo menos uno al costado de la ruta en una de cada dos parcelas, y ahora también en las rutas norte-sur, que antes no tenían ninguno.
- **La bici vibraba en tercera persona:** la bici y Guido se dibujaban con un pequeño desfase entre ellos. Ahora se suavizan juntos.
- **Medido con programas:** a unos 6 m/s, la distancia entre la bici y Guido no cambia nada, ni a 66 ni a 47 fps. Al cargar el mundo aparecen unos 20 vehículos alrededor del inicio (los de ruta más cercanos, a unos 100 m).
- **Sin comprobar:** la vibración a ojo, jugando; y lo mismo en autos y con otros jugadores online.
- **Cómo probarlo:** partida normal, subir a la bici (E) en tercera persona y seguir la ruta.

## 23/12/2026 — VH-09 Patio de pruebas de vehículos, y SO-09 el gruñido que sonaba siempre (pedido por Pablo)

- **Patio de pruebas:** en el menú principal, botón **Vehicle yard** (o `tools/patio_vehiculos.sh`). Es una explanada con todos los vehículos, cada uno con su cartel. No hay infectados, hambre ni daño, y la hora está quieta. No se guarda y no toca la partida guardada.
  - Al norte, dos filas con todos los de tierra, sanos y llenos.
  - Al sur, los averiados: sin batería, sin rueda, sin pieza de motor, sin radiador, chocados, uno en llamas y uno explotado. Los repuestos están en el suelo, delante de ellos.
  - Más al sur, surtidores y cargadores que no se acaban, con un auto sin nafta y dos eléctricos descargados al lado.
  - Tres postes donde empiezas (tecla E): devolver todos los vehículos a su sitio, cambiar de día a noche, e ir al lago de los barcos.
  - Para cambiar qué hay, se tocan las listas del principio de `scripts/3d/patio_vehiculos.gd`.
- **Gruñido constante:** no era un infectado. Era el zumbido grave de "tensión", que nunca bajaba del todo, sumado al jadeo y al latido de Guido, que sonaban solo por estar a oscuras. Ahora solo suenan si hay infectados a menos de unos 30 m, si corriste o si estás herido. También bajaron dos ruidos graves de fondo (barrio e interior) y los sustos falsos son menos frecuentes.
- **Probado con programas y fotos:** entrar al patio desde el menú, enchufar un auto, restaurar los vehículos e ir al lago. El sonido se midió de día y de noche sin infectados: el zumbido, el jadeo y el latido ya no suenan de fondo.
- **Sin probar:** jugarlo a mano (cargar nafta con E, poner repuestos, volver del lago), escuchar los sonidos de verdad y comprobar que la tensión vuelve a subir cuando se acercan infectados.

## 22/12/2026 — VH-01 a VH-06 Vehículos nuevos, y NM-01 nombres (pedido por Pablo)

- **32 vehículos nuevos**, hechos en Blender, con interior: autos normales, motos, bus, blindado, barcos y los tontos (inodoro, carrito de súper, cama, zapatilla gigante, auto salchicha, cisne...). Los autos viejos se sacaron y están en `_a_borrar/coches_viejos/`.
- **En la calle:** 6 de cada 10 se pueden hacer andar, pero a casi todos les falta algo. El resto está quemado, explotado o en llamas.
- **Baúl y capó:** el baúl guarda cosas (más o menos según el modelo). El capó abre una pantalla completa con el motor, donde se ponen y sacan batería, pieza de motor, radiador y rueda, y se arregla la chapa con el kit.
- **Choques:** se rompen vidrios, se sueltan piezas, sale humo, después fuego, y explota.
- **Infectados:** rompen el vidrio de un auto en 3 golpes y el de un bus en 10. Los atraen el motor, la bocina y la sirena.
- **Eléctricos:** casi no hacen ruido, pero cada uno tiene su desventaja (fuego, agua o poca carga).
- **Luces:** en primera persona ahora iluminan el camino, con el mismo arreglo que la linterna.
- **Nombres:** el primer personaje es Guzman Barbato. Al unirse a una partida, si el nombre ya está, se sortea otro.
- **Cómo probar:** E para subir y bajar; E atrás abre el baúl y E adelante el capó. W, A, S y D manejan (acelerar enciende el motor), Espacio freno de mano, H bocina, L luces, 1 a 9 cambiar de asiento, R arreglar, G lo especial de cada uno.
- **Probado con programas y fotos:** todos los modelos se manejan; baúl, capó, fuego, explosión y vidrios rotos; barcos en el agua; y una partida online de dos en la misma computadora.
- **Sin probar:** una partida a mano, los sonidos (nadie los escuchó), el rendimiento (`comprobar.sh` no se pasó, porque Pablo pidió no hacerlo por ahora), curarse en la ambulancia, la caída del segway y llevar el monopatín plegado.
- **Dudas para Conie y Pablo:** con los vidrios rotos, los infectados sacan mucha vida (en una prueba, de 100 a 27). ¿Se baja?

## 22/12/2026 — EN-01 Energía: nafta, tres gasolineras, corriente y enchufes (pedido por Pablo)

- **Gasolineras:** ahora hay tres: la grande del norte, una mediana en la carretera al este del barrio y una chica, sola, al sur, con molino. Los surtidores tienen litros limitados y algunos están secos. Con corriente van más rápido, y hacen ruido.
- **Barriles de nafta:** en gasolineras, granja, pueblo y caminos. Se les saca nafta y explotan si les disparas (y hacen explotar a los de al lado).
- **Corriente:** tres casas del barrio y tres del pueblo tienen paneles solares; la granja y la gasolinera chica, molino. Cargan una batería que de noche se va gastando. Se reconocen por la bombilla encendida de noche junto al enchufe.
- **Enchufes:** cargan la bici eléctrica (con cable) y el celular. El panel solar portátil se pone en el suelo y carga despacio de día.
- **Objetos nuevos:** bidón lleno y vacío, kit mecánico, rueda, batería, pieza de motor y panel solar.
- **Cómo probar:** con un "Empty can" en la mochila, mantener E en un surtidor o barril. Con Tab abrir la mochila y usar "Fuel can" al lado de un auto, o "Solar panel" al aire libre (E para recogerlo). Con la bici eléctrica cerca de un enchufe, E. Todo el código está en `scripts/3d/energia/`.
- **Probado:** la partida carga sin errores de script; un programa sacó nafta, puso y recogió un panel, reventó un barril y cargó una bici. Fotos de día y de noche.
- **Sin probar:** los autos (su tanque se está haciendo aparte), guardar y cargar desde el menú, el online, los sonidos, una partida a mano y el rendimiento.
- **Dudas para Conie:** ninguna.

## 22/12/2026 — AJ-01 Nubes, bici, auto, volanteo y altura del pasto (pedido por Pablo)

- **Nubes de noche:** ya no se forman y deshacen a toda velocidad. Ahora el avance se va sumando de a poco, así que un cambio de viento no las hace saltar.
- **Bici, manos:** la palma se apoya sobre el puño, los dedos lo envuelven y el pulgar va hacia el centro. Antes la pose empezaba de nuevo en cada fotograma y las manos quedaban casi como puños cerrados en el aire.
- **Bici, sonido:** más bajo, sin agudos y con variaciones lentas, para que quede de fondo.
- **Auto, sonido:** motor nuevo de tres capas (bajo, medio, alto) que se mezclan según la velocidad y el acelerador. Desde adentro suena apagado, como a través de la cabina. Los sonidos los genera `tools/sonidos_fisica/motor_fluido.py`.
- **Volantear:** las manos agarran el aro y giran con él. Al llegar al límite del brazo, una suelta y vuelve a agarrar en otro punto mientras la otra sigue; con el volante quieto vuelven a su lugar. El volante gira más suave. Código en `scripts/3d/manos_conducir.gd`.
- **Pasto:** altura máxima más baja: unos 60 cm en el barrio y 85 cm en el campo; el trigo, cerca de 1 m, y unos pocos manchones raros, hasta 1,2 m. Los juncos también bajaron.
- **Cómo probar:** cerrar y abrir el juego. Subir a la bici y al auto con E, en primera persona, y doblar con A y D. Mirar el cielo de noche y caminar por el campo.
- **Probado:** el juego carga sin errores; fotos de las manos en la bici y en el auto doblando, y del pasto en el barrio y en tres lugares del campo.
- **Sin probar:** los sonidos no se escucharon (solo se midió que no saturen y que el empalme no salte), las nubes en movimiento, una partida a mano, el online y el rendimiento.

## 22/12/2026 — PJ-08 Editor de personajes nuevo, con cámara que se acerca

- **Dónde:** menú → "New game". Lo que se elige ahí es el personaje con el que se juega.
- **Cámara:** se acerca sola a lo que estás cambiando (nariz, zapatos, tatuaje, mochila...). Con el ratón se gira arrastrando y se acerca con la rueda. "Full body" (F) lo muestra entero.
- **Cambio directo:** al elegir otra opción (pelo, ojos...) el personaje cambia en el acto, sin rebote, para comparar bien una con otra (pedido por Pablo).
- **Opciones con foto:** siete pestañas con dibujo; cada opción muestra una miniatura de TU personaje con esa cosa puesta.
- **Azar:** "RANDOM!" (R) cambia todo, también el nombre; "This tab" (T), solo la pestaña. El candado (K) deja fija una parte.
- **Para mirarlo:** cinco poses (P), tres luces, una es una linterna que sigue al ratón (L), y "If bitten…" (I), que lo muestra convertido en infectado.
- **Guardados:** cinco lugares a la izquierda (teclas 1 a 5; clic derecho reemplaza). Están en `user://personajes_guardados.json`.
- **Además:** deshacer (Z), nombre al azar con el dado y un apodo gracioso según cómo sea el personaje (textos en `datos/personajes/apodos.gd`).
- **Sobrevivientes:** los seis tienen ahora cuerpo, cara y ropa bien distintos (`datos/supervivientes.gd`).
- **Archivos:** `scripts/menus/editor_personaje.gd`, `encuadre_personaje.gd` (adónde mira la cámara), `fotos_personaje.gd` (miniaturas) e `iconos_editor.gd`.
- **Probado:** por programa, con fotos de las siete pestañas, poses, luces, azar, candado, guardar y traer; los sobrevivientes en la calle; el menú y la partida cargan. **Sin probar:** usarlo a mano con ratón, teclado y mando; el online; el rendimiento (por pedido de Pablo).
- **Se nota:** al cambiar de cuerpo o usar el azar hay un tironcito, porque se arma el personaje de nuevo (medido: entre 0,07 y 0,47 segundos). Solo pasa en el editor.

## 22/12/2026 — PJ-07 Más variedad: ropa, caras y tatuajes malísimos

- **Ropa:** muchos más colores, combinados de a dos, y dibujos en la tela (liso, rayas, cuadros, lunares y otros). La camisa floreada, que salía demasiado, ahora es poco común. Hay ocho estampas nuevas de remera ("World's okayest dad", "Team building 2019, mandatory fun", el gato que dice "dog"...).
- **Caras:** cada una se deforma un poco distinto y puede tener pecas, granos, lunares, ojeras y otros rasgos.
- **Tatuajes:** uno de cada tres personajes tiene uno, siempre donde la ropa lo deja ver: antebrazo, hombro, pantorrilla, cachete o frente. Son malos a propósito: "MAMÁ", dos hombres besándose, un delfín, un león, "tuff"...
- **Agregar un tatuaje:** guardar un PNG cuadrado con fondo transparente en `assets/personajes/tatuajes/` y abrir el proyecto una vez en Godot para que lo importe. No hay que tocar código. Los de ahora los dibuja `tools/personajes/dibujar_tatuajes.py`.
- **Radiactivos:** los racimos de bolitas se fueron (parecían globos; están en `_a_borrar/ampollas/`). Ahora la mayoría tiene una herida abierta que brilla y larga vapor verde; unos pocos, un tumor u hongos que salen de la piel.
- **Cómo probar:** `tools/personajes/mirar.sh`. El botón "Viendo" cambia entre infectados, personas sanas y todos tatuados.
- **Probado:** con fotos en la vitrina y cargando el menú y la partida, sin errores. **Sin probar:** las opciones nuevas del editor de "New game" a la vista, una partida jugada a mano, el online, cuánto tarda de más la carga y el rendimiento con mucha gente (por pedido de Pablo no se pasó `comprobar.sh`).
- **Dudas para Conie:** una estampa quedó en español ("Torneo de siesta, segundo puesto"); el resto del juego está en inglés. ¿La cambiamos?

## 22/12/2026 — PJ-06 Infectados que se notan: ojos, podredumbre, racimos y movimiento

- **Interruptor `infectados_podridos`** (F9), encendido. Apagado, vuelven como estaban.
- **Ojos:** brillan de noche y se ven de lejos como puntos de luz: naranjas los comunes, verdes los radiactivos. Algunos tienen un solo ojo encendido.
- **Cuerpo:** piel manchada con venas, heridas abiertas y ropa rota que deja ver carne.
- **Racimos verdes (radiactivos):** antes eran ampollas sueltas; ahora son dos racimos por infectado, uno grande de muchas bolitas pegadas (joroba, cráneo, costado u hombro) y uno chico en otra parte (brazo, mejilla, nuca, panza o muslo). Si lleva gorra o mochila, el grande va a otro lugar.
- **Movimiento:** cinco maneras de andar torcidas, con espasmos.
- **Vitrina para mirar personajes:** `tools/personajes/mirar.sh` abre cuatro al azar (los dos últimos, radiactivos). Con el ratón se gira y se acerca; las teclas están escritas en la pantalla.
- **Arreglado:** a algunos personajes baratos con remera les desaparecía la parte de arriba del brazo, porque la versión simple del cuerpo se simplificaba de más.
- **Cómo probar:** la vitrina, o `tools/pruebas_celular/jugar_en_casa.sh noche zombis`.
- **Probado:** con fotos en la vitrina y cargando el menú y la partida. **Sin probar:** una partida jugada a mano, el online, y el rendimiento con muchos radiactivos juntos (cada racimo grande suma bastantes triángulos; por pedido de Pablo no se pasó `comprobar.sh`).
- **Detalles que se ven de cerca:** las manchas de la piel se cortan en el codo y la muñeca, y alguna bolita del borde queda un poco suelta.

## 22/12/2026 — Personajes nuevos (PJ-01 a PJ-05)

- **Interruptores** (F9): `personajes_nuevos` (apagado: vuelven Guido y los de antes) y `personajes_rasgos` (las ventajas y desventajas cambian los números de verdad). Los dos encendidos.
- **Qué cambió:** todos los personajes se hicieron de nuevo y salen del mismo sistema: el jugador, los sobrevivientes, los infectados y los grupos rivales. Hay seis cuerpos modelados por separado, no uno estirado: común, gordo, flaco, enano, gorda y flaca, cada uno con su cara (papada, pómulos, frente, ojeras). Encima van pelos, cejas, barbas, lentes, sombreros, ropa, calzado y mochila, con colores a elegir. No se usó ningún recurso de fuera.
- **Receta:** un personaje es una lista corta de elecciones (cuerpo, pelo, remera, colores). Con esa lista se arma igual en la partida, en el editor y, más adelante, en el online. Un infectado es la misma receta con la piel, los ojos y la ropa arruinados.
- **Dos calidades:** la de detalle (jugador y editor) y la barata (los demás): una sola malla, menos triángulos, y se prepara en segundo plano.
- **Editor:** en "New game" eliges todo, con botón de azar, y al lado se ven las ventajas y desventajas de cada elección, en broma pero reales (por ejemplo, el gordo recibe menos daño y corre menos; las botas pegan más y hacen más ruido). Los textos están en inglés, como el resto del juego.
- **Se mantienen** la mano y el brazo de primera persona y el agarre del celular en tercera, adaptado al tamaño de cada cuerpo.
- **Archivos:** `datos/personajes/` (receta, catálogo, rasgos), `scripts/3d/personajes/`, `scripts/menus/editor_personaje.gd`, `assets/personajes/`, `_referencias/blender/personajes/` (cómo se fabrica cada pieza; empieza por `LEEME.md`), `tools/personajes/` (empaquetado y fotos).
- **Cómo probar:** menú → "New game" → prueba el botón de azar y los cuerpos → empieza la partida y pasa a tercera persona con V. F9 enciende y apaga los interruptores.
- **Probado:** con fotos (`_capturas_personajes/`) y cargando el menú y la partida. **Sin probar:** una partida jugada a mano, si las ventajas se notan jugando, y el rendimiento con mucha gente (`comprobar.sh` no se pasó, por pedido de Pablo).
- **Detalles que se ven de muy cerca:** el bigote de la barba queda ralo de perfil, los pelos de los costados parecen rayitas, las correas de la mochila hacen una curva rara en los cuerpos gordos y al enano le cuelgan los pies en la bici.
- **Ropa:** remera, musculosa, camisa hawaiana abierta, short, jean, jogging, zapatillas y botas, cada una hecha para los seis cuerpos, con dos estampas (`critical` y `siesta`) para remera y musculosa.
- **Detalles de la ropa:** sentados, al flaco, la flaca y el enano se les ve un hueco en la entrepierna del pantalón; el dibujo de la camisa y las estampas se estiran o se angostan según el cuerpo, y en los flacos un pliegue tapa una letra; el jean tiene costura de bragueta también atrás; hay manchitas oscuras en los muslos de los flacos debajo de la camisa. No se fotografiaron todas las combinaciones (por ejemplo, camisa con botas).
- **Dudas para Conie / Pablo:**
  1. ¿Está bien que cada elección traiga una ventaja y una desventaja? Lo hice así.
  2. El color de piel no cambia nada en el juego. No hay niños infectados. ¿De acuerdo?
  3. Los personajes baratos tienen entre 6 y 10 mil triángulos para que la ropa no se rompa de cerca. Si con mucha gente baja el rendimiento, es lo primero para bajar.
  4. Los modelos viejos siguen en el proyecto porque el interruptor los usa. Cuando digas que los nuevos quedan, los paso a `_a_borrar/` y quito el interruptor.
  5. La estampa `siesta` está en español ("Torneo de siesta, segundo puesto") y los textos del juego están en inglés. ¿La dejo así, como chiste, o la paso a inglés?

## 22/12/2026 — P3-92 Los infectados se cuelgan del coche

- **Interruptor `infectados_trepan`** (F9), encendido.
- **Qué cambió:** cuando conduces, el infectado que te persigue y llega a tocar el coche (a menos de 1,6 m de la chapa, yendo a menos de 7 m/s; parado se agarra casi al instante) se cuelga de él. Dos como mucho. El que viene por delante queda tirado boca abajo en el capó, con la cara pegada al parabrisas y dando golpes (en primera persona te tapa media vista); los otros se cuelgan de la puerta de su lado o del maletero, arrastrando las piernas. El cuerpo se va de lado en las curvas y resbala al frenar y acelerar.
- **Agarre:** cada uno aguanta de 6 a 10 segundos en marcha (menos cuanto más rápido vas; con el coche parado casi no se cansa). Un frenazo fuerte tira al del capó hacia delante, una curva cerrada tira al del costado hacia fuera, un acelerón al de atrás y un choque a los dos. Al soltarse sale con la velocidad que llevabas, rueda por el suelo, se hace daño según la velocidad (a tope, muere), se queda tirado 1-2 segundos y se levanta. Si lo pisas después, es un atropello normal. Si te bajas, se bajan y te atacan.
- **También cambia:** dentro del coche ahora SÍ te ven (antes la chapa te tapaba del todo y solo oían el motor). Va con el mismo interruptor.
- **Archivos:** `scripts/3d/enemigo_3d.gd` (sección "trepar a los coches"), `scripts/3d/vehiculo_3d.gd` (huecos y medida de frenazos/curvas/choques), `scripts/audio/voz_infectado.gd`, `scripts/fisica.gd`.
- **Cómo probar:** `tools/pruebas_celular/jugar_en_casa.sh auto` → empiezas al lado de un coche con 4 infectados que vienen de frente. E para subir, espera a que lleguen (V: primera persona para verlo en el parabrisas), W para acelerar unos segundos y S para frenar de golpe; A/D a fondo para sacudir al del costado. F9 apaga y enciende la función.
- **Probado:** con un guion (frenazo, choque, bajarse del coche) y fotos; carga sin errores. La curva cerrada no la pude ver limpia (el coche de la prueba chocó al girar), y no está probado a mano. Sin medir rendimiento.
- **Dudas para Conie / Pablo:** (1) los colgados no te hacen daño, solo golpean y tapan la vista (dentro del coche nada te hace daño hoy): ¿que el del costado te vaya quitando vida? (2) ¿aguantan lo justo? Los números están arriba de la sección en `enemigo_3d.gd`. (3) Con teclado el freno es siempre a fondo, así que cualquier frenada desde unos 30 km/h tira al del capó. (4) En partidas online no hay coches todavía, así que esto es solo para un jugador.

## 21/12/2026 — Optimización: pasto, LOD y tirones al cruzar parcelas (rama `worktree-agent-ac53b0a0b9c3e0184`)

- **Qué cambió:** el pasto calcula la mitad de vértices, las matas que no existen no calculan nada, no se crean matas escondidas y el pasto va en trozos (lo de fuera de pantalla no se dibuja). Árboles, plantas y piedras tienen versiones simples para lejos (LOD, como Godot al importar). Los choques de cada parcela se arman sin trabar el juego (el agua se calcula en otro hilo). El desenfoque lejano usa calidad baja (se ve igual).
- **Resultado** (antes → después, intercalado): barrio de noche 57 → 69 fps, coche 64 → 74, primera persona 64 → 74, campo norte de día 64 → 76; tirones de más de 25 ms a un tercio (barrio 13 → 3, bosque 10 → 2, horda 4 → 0). Tabla completa en `PLAN_RENDIMIENTO.md` (sección 7) y fotos antes/después en `_capturas_rendimiento/optimizacion_21dic/` (se ve igual; lo que cambia es el viento y la gente que camina).
- **Lo que más cuesta ahora:** el pasto tupido (2-4 ms), el suavizado de bordes MSAA (1,5-2,4 ms), la sombra de la luna (1-1,6 ms) y el desenfoque (1,4 ms). Los scripts casi no cuentan.
- **Cómo probar:** F2 → Rendimiento: `pasto_trozos`, `lods` y `dof_bajo` (los dos primeros cuentan al empezar partida). F3 muestra fps y tirones. Medir: `tools/rendimiento/perfil.gd`, `tools/rendimiento/ab.sh`.
- **Dudas para Conie / Pablo:** no se llega a la meta de 80 fps en el peor 1 %: para eso habría que tocar algo que se ve (escalado MetalFX/FSR 2, pasto cercano algo menos tupido, otro suavizado de bordes). Opciones con lo que ganaría cada una en `PLAN_RENDIMIENTO.md` 7.4. No se pasó `comprobar.sh` (por la regla de no correr pruebas largas ahora).

## 21/12/2026 — Helechos, arbustos y flores se apartan al pasar

- **Interruptor `plantas_se_apartan`** (F2), encendido.
- Las 4 cosas más cercanas (Guido, vehículos, infectados o supervivientes) apartan y agachan las plantas blandas de alrededor, como ya pasaba con el pasto. Los árboles no se mueven. Se mueve más la parte de arriba que el pie.
- **Sin probar a mano:** carga sin errores.

## 21/12/2026 — Árboles: corteza en todos los troncos, más detalle, troncos caídos, árboles viejos, ramas y bosquecitos cerrados

- **Interruptor `arboles_nuevos`** (F2), encendido. Los árboles secos del barrio cambian al reiniciar.
- **Corteza:** todos los troncos llevan la corteza de Quaternius (CC0, ya estaba) con relieve; los abedules, corteza blanca con marcas. Se suaviza a lo lejos.
- **Piezas nuevas** (`scripts/3d/corteza.gd`, hechas por código): troncos caídos de 5 a 7,5 m (no se atraviesan), árboles viejos y secos con la punta rota, ramas grandes en el piso y un árbol seco nuevo para el barrio. Solo en bosque, prado y campo seco, nunca en calles, sendero ni barrio.
- **Bosquecitos cerrados:** manchas de 4,5 a 7 m con árboles a 1,5 m entre sí (queda ~1 m para pasar de costado).
- **Dudas para Conie:** los árboles viejos salen bastante oscuros; quizás haya muchos (139 en los 81 terrenos alrededor del inicio); el tronco con musgo de Quaternius parece estar de pie (ya pasaba antes). Rendimiento sin medir.

## 21/12/2026 — Bici: tiembla y suena según el suelo, guarda el celular, se sube desde cualquier lado

- **Interruptor `bici_suelo`** (F2), encendido.
- **Vibración:** la bici mira qué pisa. En asfalto, vereda y pisos casi no tiembla (0,08); en pasto, tierra y grava, como antes. El cambio tarda 1/3 s, sin saltos.
- **Celular:** al subirte a la bici o al coche se apaga la linterna del celular y se guarda (L para volver a prenderla al bajar).
- **Subirse:** desde cualquier lado; se mide la distancia al borde de la bici, no al centro. Guido camina al lado de la bici en el que está.
- **Sonido:** un sonido de rodar por suelo (asfalto, tierra, grava y pasto, en `assets/audio/mundo/bici/`), que se mezclan al cambiar de suelo, con volumen y tono que varían; unos 10 dB más bajo. Cada tanto una piedrita o ramita muy suave, más seguido en grava.
- **Arreglo escondido:** los sonidos en bucle solo sonaban el primer 20 % del archivo; para la bici ya se usa entero. El coche no se tocó (su motor sonaba bien).
- **Sin probar a mano.**

## 21/12/2026 — Bici eléctrica (pantalla, LED, batería, faro, sonido) y vehículos más suaves

- **Sonido de la bici:** el zumbido del motor eléctrico, muchísimo más bajo (0,045 a 0,11, antes 0,22 a 0,42) y más grave; sube apenas al pedalear fuerte.
- **Bici eléctrica** (`scripts/3d/bici_panel.gd`, todo hecho por código):
  - una pantalla en el manubrio, mirando al que maneja, con el % de batería y 5 rayitas: verde, ámbar con poca batería y roja vacía;
  - un LED verde de "encendida";
  - una batería en un portaequipajes atrás, con 4 lucecitas verdes por lado.
- **Faro de la bici:** ya no ilumina la bruma (era el brillo raro en el aire); alumbra más fuerte (14, antes 5), más lejos (24 m) y algo más ancho.
- **Todos los vehículos** (interruptor `vehiculos_suaves` en F2):
  - la cámara de arriba se aleja con la velocidad, hasta 1,35 veces a toda marcha;
  - aceleran más despacio: coche de 2 s a unos 3,8 s hasta el 90 %, bici de 2,5 s a unos 4,7 s;
  - la velocidad máxima y el frenado quedan igual.
- **Sin probar a mano:** carga sin errores; una foto de la bici en primera persona. Rendimiento sin medir.

## 21/12/2026 — Tipos de pasto mezclados y cielo de noche de Freedom Fleet

- **Pasto** (`shaders/pasto.gdshader`, con "pasto tupido"): cuatro tipos por manchas de unos 5 m que se mezclan en el borde: fino y mediano, ancho y bajo, espigas altas y finas, y mata ancha y alta. Cada uno tiene su tono. Donde hay pasto hay mucho (casi no se ve el suelo). Junto a casas, calles y veredas del barrio, cortito. Fuera del barrio, cuanto más lejos, más alto (hasta casi el doble a 80 m).
- **Cielo de noche** (interruptor `cielo_noche_ff`, en `shaders/cielo.gdshader` y `scripts/3d/aire.gd`): traído de Freedom Fleet, hecho por código. Luna grande con manchas y halo, unas 2600 estrellas y nubes iluminadas por la luna. Cuando una nube tapa la luna, la luz de luna en el suelo baja hasta un 30 % y vuelve suave; nunca es más clara que antes (máximo 0,03). Solo se ve con el interruptor "cielo" de MundoVivo encendido.
- **Sin probar a mano:** carga sin errores. Rendimiento sin medir.

## 21/12/2026 — Matorral que tapa el suelo, F6 día/noche, voces de infectados solo de cerca

- **Pasto:** en las manchas de matorral no quedan huecos y las briznas son más anchas: no se ve el suelo. En el resto sigue como estaba.
- **F6:** pasa de día (13:00) a noche (22:00) y al revés, en cualquier partida.
- **Voces de infectados:** salen de cada infectado (izquierda / derecha según dónde está) y ahora se apagan rápido con la distancia: fuertes de cerca, nada pasados unos 25 m (antes se oían hasta 45 m). Los sonidos de misterio (director de tensión y ruiditos) van aparte, en su propio canal, y no usan voces de infectados.
- **Probar:** `tools/pruebas_celular/jugar_en_casa.sh noche zombis` (con infectados, salvo los de al lado). Sin probar a mano.

## 21/12/2026 — Pulido de sonido: zumbidos, agua, pasos, respiración y latidos

- **Zumbido de luces y postes:** mucho más bajo (-24 / -34 dB en vez de -11 / -20) y solo se oye de cerca.
- **Pasos en el agua:** antes sonaba el chapoteo fuerte de "algo que cae al agua". Ahora suena un paso en agua grabado (CC0, ya estaba en `assets/audio/mundo/pasos/`), suave; las gotas se siguen viendo.
- **Pasos:** más sutiles (andar 0.2, correr 0.34, agachado 0.06) y con un poco de variación de tono. Siguen sonando según el suelo: pasto, tierra, grava, arena, piedra, madera, barro y agua.
- **Cuerpo de Guido** (`scripts/audio/cuerpo_guido.gd`): respiración y jadeo más bajos. Nuevo: de noche, sin luz cerca y sin linterna, después de un rato a oscuras suena un latido lento y muy bajito de fondo y algo de respiración. Al cansarse o correr, respira más.
- No hizo falta bajar sonidos nuevos: ya estaban las grabaciones CC0 de Freesound (créditos en `assets/audio/mundo/CREDITOS_SONIDO_VIVO.md`).
- **Sin probar a mano:** carga sin errores.

## 21/12/2026 — Pasto tupido

- **Qué cambió:** el pasto 3D (`scripts/3d/pasto_vivo.gd` y `shaders/pasto.gdshader`) ahora tiene tres anillos alrededor del jugador en vez de dos. Cerca hay muchas más matas, con curva y 7 briznas cada una; al medio, menos detalle; lejos, matas grandes y simples. Además va por manchas de unos 7 m: unas son matorral espeso y hasta el doble de alto, otras pasto bajo y algún claro. Solo crece donde ya había pasto.
- **Para no cargar la PC:** sigue siendo un solo dibujo por anillo (MultiMesh), sin sombras, y la tarjeta de video decide dónde va cada mata. Cuanto más lejos, menos briznas por metro. Son unos 660.000 triángulos de pasto (antes unos 310.000); con calidad baja, las matas van más separadas.
- **Interruptor:** F2 → "Thick grass…" (`pasto_tupido`). Pide reiniciar la partida.
- **Sin probar:** abre sin errores; rendimiento sin medir, por pedido de Pablo.

## 21/12/2026 — Luces de noche ajustadas por Pablo (farolas, linterna del celular, noche)

- **Qué cambió:** valores de Pablo, elegidos con las barras en vivo (`tools/pruebas_celular/ajustar_luces.sh`, F7 oculta las barras). Noche: luz general 0.025 y luna 0.03. Farola: fuerza 52, ancho 61°, borde 1.1, alcance 16 m, color cálido casi blanco, cono visible 0.0056 y bruma 0.2. Linterna del celular: fuerza 96, ancho 27°, borde 0.85, alcance 14 m.
- **Farolas:** el rayo se ve con una malla en cono (`cono_farola.gdshader`) que se borra de cerca. La bruma iluminada de las "luces de terror" (4.5) hacía una nube que no dejaba ver: ahora es 0.2.
- **Linterna del celular:** ya no ilumina la bruma (era la nube blanca delante de la cara) y apunta un poco hacia el suelo.
- **Sin probar:** rendimiento sin medir, por pedido de Pablo.

## 2026-12-21 — P3-84 Una sola linterna (la del celular) y modo linterna

- **Qué cambió:** la linterna de mano ya no existe; la tecla **L** (y "L Light" del cinturón) prende y apaga la luz del celular. Gasta batería del celular y, sin batería, no prende ("The phone is dead: no light"). `lleva_linterna` ahora copia la luz del celular cada fotograma, así sigilo, `jugador_iluminado`, HUD y online la leen igual. El código de la linterna vieja (`foco`) queda en el juego, apagado.
- **Modo linterna** (L con el celular cerrado): Guido saca el teléfono solo para alumbrar. Camina normal, puede correr, la pantalla va apagada y las teclas y el ratón hacen lo de siempre. Corriendo, el brazo se balancea y la luz baila; al caminar se estabiliza. Con **M** pasa a modo celular (lo lee, camina lento, la luz sigue prendida); al cerrarlo, vuelve a alumbrar. Con la pistola o la pala en las manos no saca el teléfono: la luz sale igual.
- **Poses:** en primera persona, la pose baja de Pablo. En tercera persona hay una nueva: la mano derecha delante, a la altura del pecho (`MANO_ALUMBRANDO` en `scripts/celular/celular_en_mano.gd`), la cabeza sin bajar y la luz saliendo del teléfono.
- **Falta probar a mano:** todo lo anterior jugando (L, M, correr con la luz, batería agotada, online). La pose de tercera persona solo se vio de lejos desde arriba: puede necesitar ajuste. Rendimiento sin medir, por pedido de Pablo.

![Modo linterna en primera y tercera persona](_capturas_celular/modo_linterna_1a_y_3a.png)

## 2026-12-21 — P3-91 Primera persona como un juego de PC, y brazos con peso

Pablo probó la primera persona con teclado y ratón y era "un desastre": el ratón no giraba y A/D giraban la vista, "como el Doom".

**Por qué pasaba**: el juego tenía dos maneras de moverse en primera persona. Con el ratón "atrapado" (escondido dentro de la ventana) se miraba con el ratón y A/D andaban de lado. Pero si el ratón NO estaba atrapado (la ventana no estaba adelante, o se jugaba desde una vitrina de pruebas que apaga el atrapa-ratón, como la del celular), se pasaba al modo viejo: A/D giraban y el ratón no hacía nada.

**Qué cambió**
- `scripts/3d/jugador_3d.gd`: en primera persona A/D andan **siempre** de lado; nunca giran la vista. Se quitó el modo viejo de girar con A/D.
- `scripts/raton_fp.gd`: el ratón se atrapa también al volver a la ventana (aviso del sistema) y con un clic dentro de ella. Esc (pausa) lo suelta y al volver se atrapa solo. El mando sigue igual: stick izquierdo para moverse, derecho para mirar.
- **Brazos con peso** (`scripts/3d/peso_brazos.gd`, nuevo): como en los juegos de ahora, pero suave. Al andar, los brazos se balancean en un ocho pequeño al ritmo de los pasos (más al correr, casi nada quieto: solo respiran). Al girar con el ratón se atrasan un poco y vuelven con un rebotito. Al arrancar se vienen un poco hacia ti y al frenar siguen hacia delante; de lado se ladean. Al apuntar con la pistola, la mitad. Con el celular en la mano se mueve muy poco (para que se lea); con su linterna prendida, algo más. La linterna de mano, a medias (el haz sigue a la mirada).
- `tools/pruebas_celular/jugar_en_casa.sh`: ahora arranca en primera persona con el ratón atrapado.

**Interruptor**: F9 → "First person: arms with weight". Viene encendido; apagado, los brazos se mueven como antes (para comparar). Los controles nuevos no tienen interruptor (el modo viejo era el fallo).

**Cómo probarlo**: `tools/pruebas_celular/jugar_en_casa.sh`. Ratón = mirar; WASD = andar (A/D de lado); Shift corre; Ctrl agacha; Esc suelta el ratón; V cambia de vista; 1 pistola, L linterna, M celular.

**Rendimiento**: sin medir, por pedido de Pablo (no añade nada al mundo: unas cuentas por fotograma).

**Duda para Conie**: ¿se queda la sensibilidad del ratón como está (Options > Controls) o la quieres más rápida de fábrica?

---
## 21/12/2026 — Paredes que tapan: solo las de verdad, transparentes al 20 %

- **Qué cambió:** antes se bajaban todas las paredes al sur de Guido, aunque no taparan nada, y bajadas no se entendía la forma de la casa. Ahora solo se vuelven transparentes las que están de verdad entre la cámara y Guido: se mira la dirección real de la cámara y si la línea de la vista pasa por debajo del alto de la pared. No se bajan, quedan a un 20 % de visibilidad. Está en `mundo_3d.gd` (`_paredes_fantasma`).
- **Interruptor:** F2 → "Walls: only the ones really between camera and player…" (`paredes_fantasma`). Apagado, vuelve lo de antes.
- **Cómo probarlo:** entrar a una casa en tercera persona y girar la cámara. Solo deberían aclararse las paredes que tapan a Guido.
- **Sin probar a mano:** el juego carga sin errores; no saqué fotos ni medí rendimiento (pedido de Pablo).

## 2026-12-21 — Arreglo: la manga de la remera sigue al brazo (Guido HD, tercera persona)

Pablo vio que, al leer el celular con el brazo levantado, la manga se quedaba quieta en el hombro y el brazo la atravesaba.

**Por qué pasaba**: en el modelo, cada punto de la remera se reparte entre los huesos según la distancia, y la manga quedó casi toda del pecho (el pecho es un hueso "gordo"). Al moverse el hombro, la manga no lo acompañaba.

**Qué cambió** (`scripts/3d/guido_hd.gd`, `_con_mangas`): al cargar, los puntos de la manga (un tubo alrededor del brazo, del hombro hasta donde acaba la manga) pasan al hueso del hombro, mezclados con el pecho en el arranque y en el borde. Se hace una vez y se comparte. Vale en todas las poses (andar, correr, pistola, pala, celular) porque cambia la remera, no una pose.

**Cómo probarlo**: tercera persona, M para sacar el celular, o 1 para la pistola: la manga sube y gira con el brazo. Fotos en `_capturas_manos/manga.png` (cada fila: antes a la izquierda, ahora a la derecha; celular, pistola y brazo caído) y `manga_celular_de_cerca.png`. Rehacerlas: `QUIETO_MAX=150 tools/capturas_luz/godot_quieto.sh --path . --resolution 1280x720 -s res://tools/manos/vitrina.gd -- manga`.

**Rendimiento**: sin medir, por pedido de Pablo (no añade nada al mundo: solo cambia pesos de la remera al cargar).

---

## 2026-12-21 — P3-90 Manos y brazos nuevos de Guido (rama `claude/manos-6910ff`)

Pablo pidió rehacer en Blender (por código, como el Guido HD) las manos y los brazos para que en primera y tercera persona sean **el mismo brazo**, y que los dedos se muevan y agarren bien las cosas.

**Qué cambió**
- **Un solo brazo para las dos vistas** (`_referencias/blender/guido_hd/brazos.py` → `assets/personaje/brazos_guido/brazos_guido.glb`): antebrazo con el mismo grosor que el del Guido HD, mano regordeta de dedos cortos (sale de la mano con esqueleto que ya usábamos, engordada), uñas, el reloj en la izquierda y el tatuaje "mamá" en el antebrazo izquierdo (lado del pulgar, a unos 10 cm de la muñeca). Unos 4300 triángulos por brazo, materiales compartidos.
- **Esqueleto que se mueve**: antebrazo, muñeca y cada dedo con 3 falanges (el pulgar, oponible). Godot puede doblar cualquier hueso.
- **Poses con nombre**, calculadas en Blender cerrando cada dedo hasta que toca el objeto (así nada flota ni atraviesa): relajada, abierta, puño, señalar, pistola (el índice en el gatillo), apoyo (la otra mano bajo la culata), linterna, pala, pala en T (el palo entre los dedos), volante y **teléfono** (cuatro dedos por detrás, pulgar por delante sobre las teclas). Cada pose tiene un **punto de agarre** (`Agarre_<pose>`) donde se pone el objeto. Datos generados en `scripts/3d/brazos_guido_datos.gd`.
- **Código**: `scripts/3d/brazo_guido.gd` (un brazo: pose con transición corta, agarres, giro de muñeca para apuntar, color de piel y complexión de "Crear personaje"). En tercera persona (`guido_hd.gd`) se corta el antebrazo viejo del cuerpo HD a la altura del codo y se pega el brazo nuevo; la mano derecha cambia de pose sola (pistola, pala, puño al pegar). En primera persona `scripts/3d/manos_fp_nuevas.gd` pone los mismos brazos sobre la pistola (dos manos), la linterna, el móvil y la pala, y para el puñetazo y el volante.
- **Interruptor**: F2 → "Hands: new (same arm in 1st and 3rd person, fingers grip things)". Viene encendido. Apagado = las manos de antes, sin tocar. También se puede arrancar con las viejas con la variable `POCALIPTO_MANOS_VIEJAS=1`.

**Cómo probarlo**
- Partida nueva. Tecla 1 pistola, 2 pala, L linterna, M móvil, F puñetazo, V cambia de vista (primera/tercera). F2 → "Hands: new…" para comparar con las viejas.
- Fotos en `_capturas_manos/`: `poses_der.png` y `poses_izq.png` (cada pose con su objeto, desde la palma y el dorso), `primera_persona_antes_y_ahora.png` (izquierda antes, derecha ahora), `primera_persona_puno_volante.png`, `tercera_persona.png` y `lado_a_lado.png` (cada fila: tercera persona a la izquierda y primera a la derecha, con la cámara puesta igual respecto a la muñeca; la última fila es el tatuaje). Fotos de Blender en `_capturas_manos/blender/`.
- Rehacer las fotos: `QUIETO_MAX=200 tools/capturas_luz/godot_quieto.sh --path . --resolution 1280x720 -s res://tools/manos/vitrina.gd -- poses` (o `fp`, `tercera`, `lado`). Rehacer el brazo: `/Applications/Blender.app/Contents/MacOS/Blender -b --python _referencias/blender/guido_hd/brazos.py -- "$PWD" --fotos`.

**Dudas para Conie**
- En primera persona las manos nuevas son **más grandes** que las viejas (son las de verdad de Guido, del tamaño de tercera persona) y la piel sale algo **más clara** que las manos viejas de primera, porque ahora es la misma piel que el cuerpo HD. ¿Te gusta así o las achico/oscurezco solo en primera?
- La **linterna** en tercera persona no existe todavía (Guido no la lleva en la mano en tercera); la pose está lista para cuando se añada.
- El **móvil**: el pulgar va por delante, sobre la pantalla. Cuando entre la rama del celular (`claude/celular-e4e465`) hay que hacer que su teléfono use la pose `telefono` (su punto `AgarreCelular` ↔ `Agarre_telefono`); aún no está en main, así que no lo junté.
- La pala en primera persona se ve casi fuera de cuadro, igual que antes (no cambié dónde se sostiene).
- **Pose del teléfono**: Pablo mandó fotos de referencia y no le gustó la primera versión. La sigue ajustando la sesión del celular, con `tools/manos/telefono.sh` (rehace el brazo y saca `_capturas_manos/telefono.png` en unos 90 s).

**Rendimiento**: sin medir, por pedido de Pablo.

---

## 2026-12-21 — P3-88 Andar más suave y P3-89 silueta que no se dibuja sobre Guido

(Los números P3-84 a P3-86 los usa la rama del celular; por eso las teclas a la vista pasaron a P3-87.)

**P3-88 Andar.** Pablo: al caminar los pasos "repercuten mucho en la espalda", va entrecortado y "va saltando la cabeza"; correr va bien.
- Por qué pasaba: al andar la cadera iba casi con la pierna estirada, así que en cada paso tenía que bajar mucho para que el pie llegara al suelo, y al cambiar de pie hacía un pico (un "saltito").
- Qué cambió (`scripts/3d/zancada.gd`): andando, la cadera va un 5 % más baja (rodillas algo flojas) y el cambio de un pie al otro se redondea. Medido con `tools/pruebas_pasos/capturar.gd` (ahora también dice cuánto sube y baja la cabeza): andando pasa de 8,3 cm a 4,0 cm por paso; corriendo queda igual (8,6 cm); los pies siguen sin patinar (0,5 cm por paso).
- Vale también para supervivientes, el otro jugador e infectados (usan las mismas piernas).
- Interruptor: F9 → "Smooth walk" (`andar_suave`).

**P3-89 Silueta.** Pablo: la silueta que deja ver a Guido a través de las cosas se le veía encima de su propio cuerpo.
- Por qué: el sombreador decide que "lo que tapa es el propio Guido" si está a menos de 0,6 m de su centro; un brazo estirado, el pie de delante o la mochila se salen de ahí. Además, en la captura de Pablo se veía la ventana de la prueba de pasos, que para el mundo y dejaba la silueta sin saber dónde está Guido.
- Qué cambió: esa zona pasa a 0,95 m a pie (1,5 en vehículo) y crece con la altura del personaje (`scripts/3d/corte_camara.gd`, `scripts/3d/mundo_3d.gd`); la prueba de pasos apaga la silueta.

**Cómo probarlo**
- Anda (sin Shift) con la cámara de arriba y en primera persona: la cabeza sube y baja menos. F9 → "Smooth walk" para comparar.
- Saca la pala (2) o el celular (M) y camina: no deben verse líneas claras sobre el cuerpo. Detrás de un árbol o una pared la silueta sigue saliendo.
- Números: `godot --headless --path . --fixed-fps 60 -s res://tools/pruebas_pasos/capturar.gd -- /tmp/pasos andar nuevo hd 1.0 sinfotos normal suave` (cambia `suave` por `brusco` para lo de antes).

**Sin hacer / sin probar**
- La silueta no se comprobó con fotos: las ventanas de prueba recibían el mando de Pablo mientras jugaba. Falta mirar a mano que no salga sobre el cuerpo y que siga saliendo detrás de una pared pegada a Guido (con la zona más grande, algo muy fino a menos de 1 m podría no activar la silueta).
- No se pasó `tools/rendimiento/comprobar.sh` (no añade nada al mundo).

**Dudas para Conie y Pablo**
- ¿El andar quedó bien o lo quieren todavía más plano? Se ajusta con `ANDAR_BAJA` en `zancada.gd`.

---

## 2026-12-21 — P3-87 Teclas siempre a la vista en el HUD nuevo

Pablo mandó una captura con la lista vieja de 25 teclas arriba y pidió: que la tecla salga cuando se presenta la situación y, para lo que no depende de nada (como el inventario), que el HUD la tenga a la vista.

**Qué pasó con la lista**: la captura era del HUD viejo. El HUD nuevo (commit `819abb4`, unido a `main` en `8968eff`) ya no la enseña sola: solo con H, como tarjeta en el centro. Las otras carpetas de experimentos todavía tienen el HUD viejo.

**Qué cambió**
- Nuevo `scripts/hud/cinturon.gd`: fila chiquita y tenue abajo a la derecha con las teclas de lo que se puede hacer siempre: mochila, fabricar, construir, móvil, linterna, pistola, pala (solo si llevas una), vista y la lista de teclas. La tecla sale del mapa de teclas del juego (si la cambias en Options, cambia aquí).
- Lo que llevas fuera o encendido (linterna, pistola, pala, móvil) se pinta más claro.
- Se esconde en coche o bici, construyendo y con el inventario o el mapa abiertos (ahí mandan los hints de siempre). Con mando no sale todavía.
- Interruptor: F2 → "Keys always in view" (`Ajustes.teclas_a_la_vista`).

**Cómo probarlo**
- Partida nueva en `main`: abajo a la derecha se ve la fila. Pulsa L (linterna) o 1 (pistola): su tecla se aclara. Sube a una bici: la fila se va y quedan los hints de pedalear.
- Foto: `_capturas_hud/teclas_a_la_vista.jpg`.

**Sin hacer / sin probar**
- No se pasó `tools/rendimiento/comprobar.sh` (solo es HUD; no añade nada al mundo).
- Probado con las fotos automáticas (a pie y en bici, sin errores); nadie lo jugó a mano todavía.
- Con mando la fila no sale: faltaría dibujar los botones como hacen los hints.

**Dudas para Conie y Pablo**
- ¿Sobra alguna tecla en la fila (por ejemplo "View" o "Keys") o falta alguna?

---

## 2026-12-21 — P3-84 Celular completo (y P3-83: mandar el mapa)

Pedido de Pablo y Conie: que el celular sea la forma de hablar **a distancia** (la voz del juego va a ser por cercanía, y todavía no existe). El móvil viejo solo daba la hora y mensajes de antes del apagón; ahora es un celular de verdad: un **teléfono viejo y duro, estilo Nokia** (el mismo TOKO de antes, con topes de goma y pantalla verde), y **Guido lo saca y lo mira de verdad**, también visto desde fuera.

**Todas las pantallas** (`_capturas_celular/todas_las_pantallas.png`; cada una suelta en `_capturas_celular/pantalla_*.png`):

![Pantallas del celular](_capturas_celular/todas_las_pantallas.png)

En orden: inicio · inicio con linterna y vibrar · mensajes · conversación · frases rápidas · contactos · ubicación (en vivo) · mandando el mapa · llamada entrante · llamada · cargar · aviso de mensaje nuevo · aviso de batería baja · sin señal (estática) · señal floja · mojado (gotas y parpadeo) · sin batería.

Guido sacándolo y mirándolo (`_capturas_celular/guido_sacando.png`, `guido_mirando.png`) y en la partida (`juego_con_celular.png`):

![Guido mirando el celular](_capturas_celular/guido_mirando.png)

**Qué cambió**
- Nuevo `scripts/celular/celular.gd` (el celular), `scripts/celular/senal.gd` (cuánta señal hay en cada sitio) y `scripts/celular/tonos.gd` (los pitidos: timbre, aviso, vibración, tono de llamada, ocupado y tecla; hechos con código, sin archivos de fuera, así que no hay nada nuevo en `CREDITOS.md`).
- **La pantalla** (nuevo `scripts/celular/pantalla_lcd.gd`): pantallita verde dibujada a mano con letra de píxeles (VT323, que ya estaba en el juego). **Arriba siempre**: antena y rayitas (tachadas y parpadeando si no hay señal), el modo de sonido (campana, vibrar o campana tachada), la linterna, una flechita si estás mandando el mapa, un pin si compartes en vivo, el rayo si está cargando y **la pila** (parpadea por debajo del 15 %) con el %. **Inicio**: la hora grande, el día y el tiempo, y una **rejilla de 8 iconos** (Messages con un globito de no leídos, Contacts, Call, Location, Send map, Light, Sound, Charge); la casilla N de la rejilla es la tecla N del teclado, como en los teléfonos de antes. **Las listas** tienen barra de título negra con su icono, filas con su número en una cajita y la elegida en negro; si no caben, una barrita de desplazamiento. Abajo, lo que hacen las teclas ("0 Back", "Enter OK"). **Conversación** con globos (los tuyos en negro, a la derecha, con "ok" o "..." si está pendiente). **Llamada** con el auricular grande que se sacude y echa ondas mientras suena.
- **Avisos**: mensaje nuevo, llamada entrante, ubicación o mapa recibidos, alerta de emergencia y **batería baja (al bajar del 15 % y del 5 %, con un pitido)** salen en los avisos del HUD de papel (tipo nuevo "telefono", con su icono de teléfono y color verde) y, con el celular abierto, como cartel en la pantalla con su icono.
- **Cuando falla se nota**: con 0 o 1 rayita hay **estática** (puntitos) y una **banda de interferencia** que baja por la pantalla; **mojado** salen **gotas** en el cristal, una mancha que corre y **parpadeo**; si se apaga por el agua, pantalla negra con "..."; **sin batería**, negra con la pila vacía que parpadea de vez en cuando.
- **Guido lo saca** (nuevo `scripts/celular/celular_en_mano.gd`): al abrirlo con M, en tercera persona la mano derecha va al bolsillo, saca el teléfono y lo sube a leerlo; al guardarlo, al revés (medio segundo). Mientras, no se ve la pistola ni la pala. **Online, los demás te ven sacarlo y mirarlo** (va en los datos del jugador que se mandan 15 veces por segundo; `scripts/3d/jugador_remoto.gd` hace la misma animación). El teléfono del muñeco se crea al cargar, con materiales compartidos.
- **Cómo lo agarra (rehecho después de que Pablo lo probara: antes tenía el brazo estirado y el teléfono flotando en el dorso de la mano).**
  - *Tercera persona:* ahora el brazo se calcula al revés, desde la mano (como cuando uno decide dónde poner la mano y el brazo se acomoda solo): la mano va a un punto fijo delante del pecho, un poco a la derecha y cerca de la cara; el codo queda doblado y pegado al cuerpo, con el antebrazo hacia arriba. La muñeca gira sola hasta que la pantalla mira a los ojos, y la cabeza baja a mirarla. El teléfono va **apoyado en la palma**, con los dedos por los costados y la espalda, y es un poco más grande (13 cm, como un Nokia grueso en una mano grande).
  - *Guido viejo:* como su mano es un bloque, el teléfono va metido en el puño, con la pantalla asomando por encima de los nudillos, y su mano va un poco más cerca del pecho (tiene los hombros más anchos).
  - *Primera persona:* se rehízo la pose de la mano en Blender (`_referencias/blender/manos_fp.py`, parte «POSE 3: MÓVIL»; luego `tools/estilizar_manos_fp.py`): el teléfono está **más cerca y se ve el doble de grande**, la palma detrás, los dedos rodean el borde derecho y la espalda, y **el pulgar va delante, abajo a la izquierda, sobre las teclas**, sin tapar la pantalla. Las otras poses (pistola, linterna, pala) no cambiaron. El script ahora busca la mano en `_referencias/blender/mano_xr_*.glb` y guarda en `assets/personaje/manos_fp.glb` sin tener que tocar nada.
  - **Fotos desde varios ángulos** en `_capturas_celular/agarre_<hd|viejo>_<vista>.png` (frente, costado, arriba, mano de cerca, ojos = por encima del hombro como lo ve él, juego = cámara del juego, primera = primera persona) y juntas en `agarre_hd_todas.png` y `agarre_viejo_todas.png`. Se rehacen con `QUIETO_MAX=120 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/pruebas_celular/capturar_agarre.gd -- <carpeta>/ hd` (y `POCALIPTO_GUIDO_VIEJO=1 … viejo` para el viejo). Para la foto en primera persona la prueba apaga el control del ratón antes de cambiar de vista, así no se queda con el ratón.

- **Agarre final (manos nuevas, elegido por Pablo con las barras):** el celular está agarrado **igual en primera y en tercera persona** (`scripts/celular/agarre_celular.gd`): misma posición y giro respecto de la palma y los mismos dedos (nudillos 49,5, puntas 45, pulgar 78: estirados con un poco de curva, asomando por el otro lado). Manda la primera persona; en tercera es la mano derecha, con el mismo agarre en espejo, y solo cambian el brazo y la muñeca (dónde está la mano frente a la cara). En primera persona el celular se ve al 164 % (solo encuadre); en tercera, a tamaño normal. Barras para volver a acomodarlo: `tools/pruebas_celular/ajustar_celular.sh primera` o `tercera` (guarda los números en `_capturas_celular/ajuste_celular_*.txt`). Comparación: `_capturas_celular/agarre_1a_y_3a.png`.

- **Linterna del celular en primera persona:** al prenderla, Guido baja el celular suave (un tercio de segundo) y lo apunta hacia delante para alumbrar (números de Pablo, `LUZ_CORRER` y `LUZ_GIRO` en `scripts/celular/agarre_celular.gd`); al apagarla vuelve a la postura de leer. La mano y los dedos lo siguen igual.

- **Pantalla del celular de la mano (primera persona):** se veía apagada si abrías el celular justo antes de pasar a primera persona (la animación de entrada del celular grande lo sacaba del cuadrito de la pantalla). Arreglado: ahora la pantalla del teléfono de la mano muestra siempre la interfaz en vivo, y se maneja con las mismas teclas. En primera persona no aparece el celular grande al costado.

- **Usar el celular en primera persona (decisión mía, Pablo preguntó):** con el celular abierto Guido **sigue caminando con WASD, pero más lento** (65 %), y **no puede correr**: Shift no hace nada mientras lo mira, como cuando uno camina escribiendo. La cabeza baja un poco a mirarlo. El ratón sigue girando la vista.
  - **Ratón (primera y tercera persona):** la rueda sube y baja la opción elegida (con su clic suave), el clic izquierdo elige y el clic derecho vuelve atrás (en la pantalla principal, guarda el celular). Con el celular abierto la rueda ya no acerca la cámara. El clic no dispara: la pistola va con K. La barra de abajo de la pantalla lo dice: "0/RClick Back · Enter/Click OK".
  - **Teclas:** 1-9, 0, Enter y N, como antes. Con el celular abierto, 1 y 2 son del celular, no de la pistola ni de la pala (ya era así).
  - **Mando:** la cruceta ↑↓ navega, → acepta y ← vuelve. ✕ y ○ no, porque ya son "usar" y "rodar" y chocarían; dudas para Pablo: ¿quiere que con el celular abierto ✕/○ sean del celular?
- **Linterna del celular, de verdad:** usa la misma luz que la linterna de mano de la noche "Silent Hill" (P3-73, `EstiloLuces.linterna_celular` en `scripts/3d/estilo_luces.gd`): proyecta el mismo dibujo de haz con bordes suaves, **tiene sombras** y es más ancha (32°), más corta (13 m) y más floja que la linterna de verdad. Fuera del haz, oscuridad. Quité el cono visible que se veía feo; el haz se ve en la bruma. Con las manos nuevas, la luz sale del LED del celular de la mano (antes salía del celular viejo escondido: el puntito blanco en mitad de la pantalla).

- **Falta probar a mano (Pablo, 22/12):** caminar con el celular abierto (más lento, sin correr, cabeza baja); la rueda y los clics del ratón en el celular (primera y tercera persona); la cruceta del mando; que el clic no dispare ni la rueda acerque la cámara; la linterna del celular de noche: haz, sombras, que salga del celular de la mano y que baje suave al prenderla; la pantalla del celular encendida en la mano. Rendimiento sin medir, por pedido de Pablo: la linterna del celular ahora tiene sombras.

![Linterna del celular de noche](_capturas_celular/linterna_celular_noche.png)

![Mismo agarre en primera y tercera persona](_capturas_celular/agarre_1a_y_3a.png)

![Agarre del celular, Guido nuevo](_capturas_celular/agarre_hd_todas.png)

- **Señal (0 a 4 rayitas)**, arriba a la izquierda de la pantalla. Es como si hubiera antenas en los sitios con gente: el barrio (fuerte hasta ~200 m, se apaga del todo a ~1,5 km), el pueblo, la gasolinera y la granja. **Baja** con la radiación (lo que marca el Geiger), la tormenta y los rayos, la lluvia fuerte (la llovizna casi no), la lluvia ácida, un poco dentro de casa, y **bajo tierra (búnker) no hay nada**. **Sube un poco** en las colinas y en los pisos de arriba. Se mueve un poquito sola.
- **Batería de verdad** (arriba a la derecha). Guardado casi no gasta (~0,05 % por minuto); con la pantalla abierta un poco más; la **linterna**, la **ubicación en vivo**, **mandar el mapa** y las llamadas gastan mucho; con una sola rayita gasta un 50 % más ("busca antena"). Sin batería se apaga. **Se carga**: en el **refugio** solo (cargador solar, a menos de 12 m de donde empezaste) o **enchufado a la bici eléctrica** (menú Charge, con la bici al lado o montado): el celular gana 1,2 % por segundo y **la bici pierde 0,4 %** (le quita autonomía). Se desenchufa si te alejas, si la bici se vacía o si se llena.
- **Mojado**: con lluvia y el celular en la mano se moja rápido; en el bolsillo, solo si estás empapado; si el agua te llega a los bolsillos (más de 0,85 m), se empapa de golpe. Mojado **parpadea** y **se apaga a ratos** (1 a 4 segundos); se seca solo en unos 2–3 minutos (más rápido bajo techo). En la pantalla se ven gotas.
- **Linterna del celular** (icono 6, "Light"): luz ancha (50°), corta (8 m) y más floja que la linterna, luz fría de LED, **sin sombras** (barata). Gasta batería. Los infectados la ven, algo menos que la linterna.
- **Timbre**: al llegar un mensaje suena un aviso corto; una llamada suena en bucle hasta 25 s. **Los infectados a menos de 16 m lo oyen y van a mirar** (la lluvia lo tapa un poco). El icono 7 cambia el modo: **timbre**, **vibrar** (solo lo oyen a 3 m) y **silencio**. Online, el timbre de otro jugador se oye en su muñeco y el anfitrión hace venir a los infectados de allí.
- **Alertas de emergencia**: una vez por día (a partir del segundo), si hay señal, llega un mensaje automático ("EMERGENCY ALERT: Stay indoors…"). Sirve también en solitario: el teléfono suena cuando menos lo esperas, así que conviene el modo silencio.
- **Contactos** (icono 2): los otros jugadores con sus rayitas ("Ana [III.]"), o "no signal (seen 2m ago)". También los contactos viejos (Mum, Neighbour 3B…), siempre sin señal.
- **Mensajes** (icono 1): conversación con cada jugador, con "Everyone" (si hay 2 o más) y las viejas. **Frases rápidas** (Come here, Danger!, I'm OK, Need help!, On my way, Where are you?, Stay hidden, Found supplies) y **texto libre** ("Type…": escribes, Intro manda, Esc cancela; mientras escribes Guido no se mueve ni se abre nada con las teclas). **Sin señal (tuya o del otro) el mensaje queda pendiente ("...") y sale solo** cuando los dos tenéis señal; mandado lleva "ok". Al llegar uno sale un aviso.
- **Compartir ubicación** (icono 4, "Location"): **foto** (una vez, barato) o **en vivo** (2 minutos, se actualiza cada 4 s, gasta batería). Al otro le sale un **pin** en el minimapa y en el mapa de papel (J) con tu nombre, que **dura 3 minutos y se desvanece** al final. **Con mala señal el pin es impreciso**: sale un círculo y el punto puede estar en cualquier sitio dentro (3 m con 4 rayitas, 12 m con 3, 35 m con 2, 80 m con 1). Rosa = foto, azul = en vivo.
- **Mandar el mapa** (icono 5 o desde un contacto): **tarda según la peor señal de los dos** (7 s con 4 rayitas, 12 s con 3, 22 s con 2, 45 s con 1), con **barra de progreso**; **se corta** si alguno se queda sin señal, si se apaga, o a veces con una sola rayita. Manda los **sitios descubiertos** (gasolinera, granja, pueblo, zonas…), **la zona descubierta del mapa de papel y tus notas** (las que el otro no tenga). Juntar lo descubierto antes tardaba ~1 s (un tirón); ahora solo recorre lo que el otro tiene visto y tarda ~5 ms (cambio en `scripts/hud/descubierto.gd`, `unir()`).
- **Llamar** (icono 3, "Call"): pantalla con el contacto, **el tono de llamada** ("tuuu…") y **el timbre del otro lado** (que también atrae infectados allí). Se puede contestar o rechazar; si contesta, cuenta el tiempo pero **sin voz** ("No voice yet"). Sin señal da ocupado; a los contactos viejos nadie contesta. Se corta si alguno pierde la señal.
- **Online**: todo va por `scripts/red.gd` (sección "celular": el estado de la señal cada 1,5 s y un mensaje genérico). Subí `VERSION` de la red a 2: hay que tener la misma versión los dos.
- **Interruptor en F2**: "Phone: new …" cambia al móvil viejo (como estaba) y de vuelta, en plena partida; al volver, el nuevo recupera su batería y mensajes. También se puede arrancar con el viejo con `POCALIPTO_CELULAR_VIEJO=1`.
- Se guarda en la partida: batería, humedad, modo de sonido y los mensajes de los contactos viejos y alertas.
- La ayuda (H y la del mando) dice las teclas del celular.
- **Backlog**: nuevas P3-85 (voz por cercanía) y P3-86 (llamadas por voz), pendientes.

**Cómo probarlo**
- **M** saca y guarda el celular (en tercera persona se ve a Guido sacarlo). Con él abierto: **1–9** eligen (en el inicio, la casilla de la rejilla), **N** baja, **Intro** acepta, **0 o Borrar** vuelve. Con mando: **↓** lo saca, **R1** baja, **cruceta →** acepta, **cruceta ←** vuelve. (Mientras está abierto, 1 y 2 no sacan pistola ni pala, y G y B no abren fabricar ni construir.)
- Señal: mirar las rayitas en el barrio (4), alejarse por el campo (se van), bajar al búnker (0), esperar una tormenta o meterse en una zona radiactiva.
- Linterna: de noche, M → 6. Batería: M → 8 con una bici eléctrica al lado → 1. Batería baja: dejar la linterna encendida un buen rato.
- Fallos a la vista: alejarse del pueblo hasta 1 rayita (estática) o meterse con el celular abierto bajo la lluvia (gotas y parpadeo).
- Mojarse: salir con lluvia con el celular abierto, o meterse hondo en un lago con él guardado.
- Timbre en solitario: la alerta de emergencia llega a partir del día 2 (T acelera el tiempo); si hay un infectado cerca, va a mirar. En silencio (icono 7 dos veces) no se entera. Online: que el otro te mande un mensaje o te llame.
- Online: dos ordenadores en la misma red (o dos copias del juego en el mismo). Mensajes, ubicación (J para ver el pin), mandar el mapa y llamar.
- Pruebas automáticas: `godot --headless --path . -s res://tools/pruebas_celular/probar_solo.gd` (solitario: señal, linterna, gasto, pendientes, timbre que atrae, silencio, mojado, cargar con la bici, F2, guardar) y `tools/pruebas_celular/probar_online.sh` (dos copias del juego: mensajes, pendientes, rayitas del otro, **ver al otro mirando el teléfono**, pin, mapa, llamada contestada y colgada). Las dos dan **TODO BIEN**. Las capturas de todas las pantallas se rehacen con `QUIETO_MAX=190 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/pruebas_celular/capturar_pantallas.gd -- _capturas_celular/` (con ventana pero sin robar el foco).

**Rendimiento**: todo se crea al cargar (la luz, los sonidos, los pitidos ya fabricados); en la partida no se crea nada nuevo ni materiales nuevos. La señal se calcula 2 veces por segundo, la pantalla se redibuja 10 veces por segundo solo con el celular abierto, y la linterna del celular no hace sombras.
- `tools/rendimiento/comprobar.sh` **NO pasó** hoy: los 7 casos dieron el peor 1 % entre 46 y 60 fps (meta 80) y algunos tirones. Pero **no es el celular**: la máquina estaba ocupada (el propio script avisó "otro Godot abierto": otras sesiones abriendo Godot) y **con el móvil viejo da lo mismo**. Comparación intercalada en este mismo código, viejo → nuevo (2 pasadas de 20 s, mediana):

| Caso | fps medio | peor 1 % | tirones >25 ms |
|---|---|---|---|
| barrio de noche | 78 → 77 | 55 → 53 | 4 → 3 |
| campo hacia el este de noche | 82 → 86 | 51 → 58 | 10 → 6 |
| primera persona de noche | 94 → 97 | 47 → 60 | 10 → 6 |

  Las diferencias están dentro del ruido. **Rendimiento sin medir, por pedido de Pablo** (la última pasada se cortó a mitad).

**Dudas para Conie y Pablo**
- **Qué mano**: en tercera persona Guido lee el celular con la **derecha** (la misma que lleva la pistola), y en primera persona lo tiene en la **izquierda** (así estaba la mano de primera persona y deja la derecha libre). Si queréis la misma mano en las dos, se puede cambiar.
- **El teléfono en la mano de Guido (tercera persona)** muestra una pantallita verde que brilla, no la pantalla de verdad: desde la cámara de arriba es muy chiquito y así no hay que dibujar la pantalla dos veces. En primera persona sí se ve la pantalla de verdad. ¿Os vale?
- La mano izquierda se queda como al andar (probé a acercarla al teléfono y con la barriga de Guido quedaba rara).
- ¿Las antenas en el barrio, el pueblo, la gasolinera y la granja están bien, o preferís antenas de verdad (torres) en el mapa que se puedan ver y, por ejemplo, arreglar?
- ¿La alerta de emergencia una vez al día es buena idea, o molesta? Se quita fácil (`_alerta_automatica` en `celular.gd`).
- ¿El cargador solar del refugio está bien, o el celular solo debería cargarse con la bici (o con pilas que se encuentran)?
- Los números (gasto, radio del timbre, tiempos de mandar el mapa, imprecisión del pin) están arriba de `celular.gd`, en constantes, para ajustarlos jugando.
- Las llamadas conectan pero sin audio: se dejó así a propósito hasta que exista la voz (P3-85 y P3-86).
## 2026-12-20 — P3-80, P3-81 y P3-82 HUD nuevo "papel y tinta", hints de teclas y mapa de papel (rama `experimento/hud-papel`)

Pablo pidió revisar todo el HUD (que fue creciendo a parches), dejar de tener todo siempre en pantalla, hints de teclas que salgan solo cuando toca, un área de estados (radiación, mojado, herido...), sonido de radiación y un mapa de papel a pantalla completa con notas propias.

**Qué había mal**: una sola línea de texto hacía tres trabajos (qué tecla tocar, qué pasó, avisos de peligro) y se pisaban; las cuatro barras, la mochila, el medidor Geiger y la pila de la bici estaban siempre a la vista; la lista de teclas era una línea de 25 teclas; el mapa mostraba todo el mundo sin haberlo pisado.

**Qué cambió** (todo nuevo en `scripts/hud/`; el HUD viejo queda intacto)
- **Zonas**: arriba centro el ojo del sigilo; arriba derecha minimapa, reloj en una línea y debajo la columna de **estados**; izquierda a media altura los **avisos** apilados; abajo izquierda los **vitales**; abajo centro los **hints de teclas** (y encima la pila de la bici); abajo derecha lo que llevas en las manos.
- **Vitales** (`vitales.gd`): iconos con mini barra, sin números. La salud siempre (tenue si está llena); hambre, sed y energía solo por debajo del 60 %, o cuando cambian rápido; parpadean en rojo por debajo del 20 %.
- **Estados** (`estados.gd`): lluvia ácida, radiación, frío, herido, sediento, hambriento, mojado y agotado. Cada uno es una entrada en una lista de datos (nombre, efecto, color, icono, intensidad): añadir uno nuevo es añadir una entrada. Al aparecer muestra su nombre y su efecto unos segundos; después queda solo el icono con su aro.
- **Radiación** (`geiger_papel.gd`): ya no hay medidor fijo; es un estado más. Silencio total sin radiación; con radiación, chasquidos de contador Geiger y, si es alta, un zumbido grave.
- **Mensajes** (documentado en `hud_papel.gd`): 1) rótulo grande para lugares y amaneceres; 2) avisos apilados para lo que pasó, con tipo (info, bien, peligro, botín, voz) que se deduce solo del texto; 3) hints de teclas; 4) estados. `mostrar_mensaje` sigue igual desde fuera.
- **Hints de teclas** (`pistas_teclas.gd`): una tecla dibujada + un verbo corto, máximo 4, solo de lo que puedes hacer ahora (abrir, recoger, hablar, subir, bajar, arreglar, saltar valla, talar, modo construcción...). La tecla sale del mapa de teclas del juego (con mando, sus botones). Las de conducir, pedalear, disparar y cambiar de vista son "lecciones": salen como mucho 3 veces y no vuelven (se guarda en `user://pistas.cfg`, no en la partida).
- **Bici eléctrica** (`vehiculo_hud.gd`): la pila se ve fuerte al subirte, al cruzar 50, 25 y 10 % y cuando se acaba; el resto del tiempo queda muy tenue. En coche solo sale algo si hay avería.
- **Mapa de papel** (`mapa_papel.gd`, `descubierto.gd`, tecla J): pantalla completa, papel crema y tinta; solo se ve lo que ya pisaste (56 m alrededor de día, 32 m de noche) y el resto es negro. Bosque, agua, campos, carreteras, casas del barrio, tus construcciones, coches, lugares, territorios y zonas radiactivas se apuntan solos. **Notas**: clic para poner una con icono y texto, clic en una para editarla o borrarla, arrastrar para moverla, clic derecho para una cruz rápida. Se guardan con la partida.
- **Letra a mano** en las notas del mapa: fuente Patrick Hand (OFL), anotada en `CREDITOS.md`.
- **Minimapa** del mismo estilo, con la tecla del mapa chiquita debajo.
- **Interruptor**: F2 → "New HUD (paper)". Se aplica al empezar o cargar la siguiente partida. Apagado = HUD y mapa de antes.

**Cómo probarlo**
- Partida nueva. Acércate a una puerta, un coche, una bici, una valla: abajo sale la tecla. Corre para ver la energía. J abre el mapa; clic para dejar una nota.
- Fotos: `_capturas_hud/*.jpg` (HUD tranquilo, junto a una puerta, con todos los problemas a la vez, en bici, y el mapa a tres distancias y con la ventanita de nota).
- Pruebas sin ventana: `godot --headless --path . --fixed-fps 60 -s res://tools/pruebas_hud/probar_pistas.gd` (también `probar_partida.gd` y `probar_mapa.gd`).
- F2 → "Key hints: forget what was learned" para volver a ver las lecciones.

**Sin hacer / sin probar**
- No se pasó `tools/rendimiento/comprobar.sh`: Pablo pidió saltarlo en esta tarea (solo es HUD; no se añade nada al mundo).
- El sonido de radiación nadie lo ha oído todavía (las pruebas corren sin sonido).
- Los clics de ratón en el mapa y el mando solo se probaron llamando a las funciones, no a mano.
- El panel del modo libre (O), el inventario, el almacén y los diálogos siguen con su ayuda de teclas de antes.
- P3-83 (compartir las marcas por el teléfono) queda en pausa por pedido de Pablo; las notas ya tienen un formato que se puede enviar y `Descubierto.unir()` junta el mapa de otro jugador.

**Dudas para Conie y Pablo**
- "Mensajes a las personas": se entendió como los mensajes del juego al jugador. ¿O era mensajes entre jugadores / con supervivientes?
- Hambre y sed pueden salir dos veces (vital por debajo del 60 % y estado por debajo del 25 %). ¿Dejamos solo el estado?
- La pila de la bici, ¿tenue todo el viaje o escondida del todo hasta que haga falta?
- Lecciones: ¿3 veces está bien? ¿Disparar [K] y golpear [F] deberían salir siempre que llevas el arma fuera?
- El barrio sale destapado entero en el mapa desde el principio. ¿O también hay que descubrirlo?
- En el mapa, el teletransporte de desarrollo pasó a Mayúsculas + clic (el clic normal pone notas).
- El tutorial repite teclas que ahora enseñan los hints: se podría dejar solo con objetivos.
- La lista larga de teclas con H sigue existiendo: ¿la dejamos solo en modo desarrollo?

---

## 2026-12-20 — P5-06 Fondo del menú principal en 3D

Conie: "el menú es malo" y "la escena es muy oscura y casi no se ve". El fondo del menú era un dibujo 2D hecho con código (cielo, luna, siluetas de casas y una farola). Ahora es una **escena 3D de verdad hecha solo para el menú**.

**Qué cambió**
- Nueva escena `escenas/fondo_menu_3d.tscn` (script `scripts/menus/fondo_menu_3d.gd`): una calle del barrio de noche vista **a la altura de los ojos** (no desde arriba como en la partida), con la composición del dibujo de antes: luna grande arriba a la derecha, siluetas de casas y el horizonte rojizo.
- Todo está hecho con **las piezas del juego**: paredes con las texturas de ladrillo y yeso, los tejados planos del barrio (`techo_3d.gd`, con sus chimeneas y máquinas de aire) y otros de dos aguas, farolas, coches abandonados, árboles secos, contenedor, barril, neumáticos, vallas, arbustos (`atrezo.gd`) e infectados (`enemigo_3d.gd`, el mismo muñeco y la misma forma de andar).
- **Capas**: casas del barrio al otro lado de la calle, otra fila más alta detrás, y edificios de la ciudad a lo lejos que se ven como siluetas contra el resplandor (con alguna ventana encendida, una torre de agua y una antena con su luz roja que se enciende y se apaga).
- **Cielo** (`scripts/menus/cielo_menu.gdshader`): degradado de casi negro arriba a rojo apagado en el horizonte, estrellas y una luna redonda con sus manchas y un halo azulado.
- **Vida**: 4 farolas con un cono de luz en la bruma; de vez en cuando hacen una racha de parpadeos (la de junto a los botones más a menudo) y una está medio rota (casi no alumbra y a ratos se enciende un instante). **Un infectado cruza la acera muy despacio** (0,32 m/s), se da la vuelta en la punta y vuelve; gime **muy bajito** cada 7–15 s con los sonidos de los infectados del juego (se oye a la izquierda o a la derecha según por dónde vaya). Otro pasea más lejos, en la otra acera. Bruma baja que pasa despacio y la cámara que "respira" un poco.
- **Que se vea**: luz de ambiente azulada más alta, la luna a contraluz (los bordes brillan) y un relleno suave desde nuestro lado, farolas y ventanas cálidas. Sigue siendo de noche pero se lee todo.
- **Título y botones**: igual que antes. Encima de la calle hay un degradado oscuro a la izquierda (detrás de los botones) y otro abajo (detrás de la ayuda). Teclado, ratón y mando funcionan igual (no se tocó nada de eso).
- Se quitó el dibujo 2D (`_dibujar_fondo()` y `_casas()` de `menu_principal.gd`); ya no se redibuja nada en cada fotograma.
- **Rendimiento**: todo (materiales incluidos) se crea una vez al cargar; en cada fotograma solo se mueven cosas (los parpadeos cambian la fuerza de materiales que ya existen). Los infectados se crean un fotograma después, mientras se aclara el negro del principio. Solo la farola de delante y la luna hacen sombra.

**Medido** (1920×1080, ventana, con otro Godot abierto): la calle tarda ~0,2 s en crearse y el primer fotograma sale a los ~0,4–0,5 s; **119 fps de media** (tope de la pantalla), peor 1 % 71 fps, **ningún tirón de más de 25 ms** (el peor fotograma, 23 ms). La primera vez que se abre en una máquina tarda algo más (~1,5 s) porque Godot prepara los sombreadores; queda tapado por el fundido desde negro.

**Capturas**: `_capturas_menu/menu_3d_1.jpg` (al abrir) y `_capturas_menu/menu_3d_2.jpg` (unos segundos después: el infectado ya cruzó bajo la farola).

**Cómo probarlo**
- Abrir el juego: el menú es lo primero que se ve. Mirar unos segundos: las farolas parpadean, la luz roja de la antena se enciende y se apaga, y el infectado cruza la calle (tarda más de un minuto en ir y volver). F3 muestra los fps.
- Capturas y fps sin robar el foco: `tools/capturas_luz/godot_quieto.sh --path . --resolution 1920x1080 -s res://tools/capturas_menu/capturar_menu.gd -- /tmp/menu` (deja `/tmp/menu_1.png` y `/tmp/menu_2.png` y escribe los números).

**Dudas para Conie**
- ¿El gemido del infectado se oye bien de bajo? Se cambia con `VOLUMEN_ZOMBI` en `scripts/menus/fondo_menu_3d.gd` (ahora −17 dB, y baja con la distancia).
- Los edificios lejanos se ven rojizos por la bruma del horizonte (como las casas lejanas del dibujo de antes). Si se prefieren casi negros, es `fog_aerial_perspective` en el mismo archivo.
- ¿Quieres que el infectado a veces se pare a mirar hacia la cámara, o que pase alguno más? Ahora hay uno cerca y otro lejos.
- La calle es siempre la misma (no se genera al azar en cada arranque), para que el menú se vea siempre igual de bien.

---

## 2026-12-20 — P3-79 Options en pestañas, más opciones gráficas, cambiar teclas y huecos del mando

Pedido del dueño: Options mejor ordenadas (gráficos, sonido y controles por separado), más opciones gráficas que se noten (resolución y otras) y, en Controles, ver los mandos conectados, cambiar teclas y botones, sensibilidad y cambio de teclas avanzado. Además se taparon tres huecos del mando de PS5.

**Qué cambió**
- **Options en 4 pestañas** (`scripts/menus/ventana_opciones.gd`, rehecha): **Game** (hora de inicio, duración del día, mapa), **Graphics**, **Sound** y **Controls**. Se cambia de pestaña con clic, con **L1 / R1** del mando o con **Tab / Mayús+Tab** (también Re Pág / Av Pág). Todo se sigue manejando con flechas/WASD y con el mando, con el ▶ en la fila elegida y orden de foco fijo. La ventana tiene siempre el mismo tamaño; Controls se desplaza sola al bajar.
- **Graphics**: modo de pantalla (ventana / pantalla completa / pantalla completa exclusiva; F11 sigue funcionando), resolución del 3D (la de antes), **VSync**, **límite de fps** (sin límite, 30… 240), **sombras** baja/media/alta (tamaño de los "álbumes" de sombras 2048/4096/8192 y bordes duros/suaves/más suaves; "media" es exactamente lo de antes), **campo de visión** en primera persona (60°–100°, antes fijo en 72°), brillo, contador de fps y calidad gráfica. Todo menos la calidad gráfica se nota al momento.
- **Sound**: volumen general y **volumen de música**. La música va por su bus "Musica"; el ajuste se **multiplica** con lo que la baja el director de tensión en partida (no se pisan): `sonido_vivo.gd`, `volumen_bus()` y `reponer_musica()`.
- **Controls**: sensibilidad del ratón y del stick (primera persona), invertir eje Y (ratón y stick), vibración sí/no, **lista de mandos conectados** (nombre; se actualiza al enchufar o quitar) con botón **"Test vibration"**, y **KEY BINDINGS**: cada acción con su tecla (teclado o botón del ratón) y su botón del mando. Se elige, Intro (o ✕), "press a key…", y se guarda. Esc / Options cancela. Si la tecla ya era de otra acción del mismo grupo, **se intercambian** y sale un aviso. Lo cambiado sale en naranja. Botón **"Reset to defaults"**. El botón izquierdo del ratón no se puede poner (es el de los menús).
- **Teclas en un solo sitio**: nuevo `scripts/controles.gd`. Las teclas de fábrica (antes en `_configurar_controles()` de `mundo_3d.gd`, que solo se ponían al entrar en partida) y los botones y gatillos del mando se ponen **al arrancar** (lo llama `Ajustes`), con lo cambiado por el jugador encima. Cada vez se borran los eventos de la acción y se vuelven a poner: nunca se duplican. La tecla principal es la que se cambia; las de repuesto (flechas, I, C, Intro…) siguen, salvo que el jugador ponga esa tecla en otra acción del mismo grupo. Todo se guarda en `user://ajustes.cfg` (secciones `pantalla`, `sonido` y `controles`).
- **Mando** (`scripts/mando.gd`, `scripts/raton_fp.gd`, `mundo_3d.gd`):
  - En **primera persona el stick derecho mira** (izquierda/derecha y arriba/abajo, con la sensibilidad y el invertir Y), el **izquierdo anda adelante/atrás y de lado** como con el ratón, y el zoom ya no actúa en primera persona (ni el stick, ni Z/X, ni la rueda).
  - **R1 cambia de arma**: nada → pistola → pala → nada (si no tienes pala, de la pistola a nada). Al construir R1 sigue cambiando de pieza.
  - **Con el móvil abierto, R1 pasa al siguiente mensaje** (como la N).
  - La lista de botones y la ayuda (Create) están al día. La vibración respeta el ajuste nuevo.
- Prueba automática: `tools/probar_opciones.gd` (cambia teclas, intercambio, cancelar, guardar y cargar, reset, volumen de música × tensión, sombras). No toca el `ajustes.cfg` de quien juega: lo copia y lo deja como estaba. Capturas de cada pestaña en `_capturas_opciones/`.
- Probado: la prueba automática da "TODO BIEN" (sin ventana y con ventana, sin robar el foco) y la partida carga y corre sin errores.

**Rendimiento**: los valores de fábrica dejan todo igual que antes (sombras 4096 con filtro bajo, como trae Godot; VSync encendido, que era lo de fábrica del proyecto; sin límite de fps; FOV 72°). No se añade nada al mundo.

**Cómo probarlo**
- Menú principal o pausa (Esc) → Options. Cambiar de pestaña con Tab o L1/R1.
- Graphics → Shadows en "High" y mirar las sombras de la linterna y las farolas; Field of view y entrar en primera persona (V).
- Controls → bajar hasta KEY BINDINGS, elegir "Hit", Intro, pulsar G: sale el aviso de que "Craft" pasa a la F. "Reset to defaults" lo deja como estaba.
- Con el mando: R3 (primera persona) y mirar con el stick derecho; R1 varias veces para rotar pistola → pala → nada (con pala en la mochila); ↓ de la cruceta para el móvil y R1 para pasar mensajes.
- Prueba: `godot --headless --path . -s res://tools/probar_opciones.gd` (o con `tools/capturas_luz/godot_quieto.sh … -- /carpeta` para sacar una captura de cada pestaña).

**Dudas para Conie**
- Los avisos de la partida ("E: pick up", la lista de la H) siguen enseñando las teclas de fábrica aunque las cambies; con el mando sí salen los botones. ¿Hacemos que enseñen la tecla elegida? (es otra tarea: hay muchos textos).
- La tecla 1 (pistola) y 2 (pala) siguen igual en el teclado; ¿quieres además una tecla para "Next weapon" (como R1)? Está en la lista pero sin tecla de fábrica.
- Los sticks (andar, zoom/mirar) no se pueden cambiar de sitio, solo los botones y gatillos. ¿Hace falta poder cambiarlos (por ejemplo, zurdos)?

---

## 2026-12-20 — P3-78 Pasos que pisan de verdad y velocidades más lentas

Pablo: "las animaciones no coinciden con lo que se desplaza corriendo o caminando, es como que flotara". Pidió además caminar y correr más lento, y un andar agachado en sigilo mucho más lento.

**Por qué flotaba**: las piernas se movían con un vaivén fijo (2,2 vueltas por metro) que no tenía nada que ver con el largo de la pierna: el cuerpo avanzaba más que los pies (patinaban hacia atrás ~1 m por paso), y como la cadera no bajaba al abrir las piernas, el pie "apoyado" quedaba en el aire (4 cm andando, 11 cm corriendo).

**Qué cambió**
- Nuevo `scripts/3d/zancada.gd`: mide la pierna del muñeco (muslo y pantorrilla; vale para el Guido nuevo, el de caricatura, cualquier altura y complexión) y calcula dónde va cada pie: apoyado, se mueve hacia atrás exactamente lo que avanza el cuerpo (visto desde fuera, quieto); en el aire, vuelve adelante levantándose. El ciclo avanza con los **metros recorridos**, no con el tiempo. Con la posición del pie saca los ángulos de muslo y rodilla (cinemática inversa) y baja la cadera lo justo para llegar al suelo (el vaivén del cuerpo sale solo). Corrige la inclinación del cuerpo al arrancar/frenar y la complexión fuerte/delgado del muñeco viejo.
- **Velocidades nuevas** (`jugador_3d.gd`): andar **2,5 m/s** (antes 4,4), correr **5,0 m/s** (antes 7,2), agachado **1,0 m/s** (antes 2,2). Ritmo: unos 3,4 pasos por segundo andando, 3,9 corriendo, 2 agachado.
- **Agachado (Ctrl o C)**: piernas en cuclillas que pisan, tronco inclinado y la cabeza mirando al frente; hace la mitad de ruido que antes moviéndose (nivel 0,1: te oyen a medio metro). En el sigilo ya contaba (se te ve un 45 % menos, y quieto o en un arbusto mucho menos); eso no cambió.
- Lo mismo para **supervivientes**, el **otro jugador online** y los **infectados** (pasos cortos de zombi). Los infectados en línea recta casi no patinan (~5 cm por metro; antes 60–100); lo poco que queda es al girar y tambalearse.
- Interruptor **"pasos"** en el menú de desarrollo (F9) y con la U: apagado = velocidades y piernas de antes, para comparar. La bici, rodar, saltar vallas y demás posturas no se tocaron.
- Prueba: `tools/pruebas_pasos/capturar.gd` mide cuánto patina el pie apoyado y saca fotos de costado. Comparación antes/después: `_capturas_pasos/antes_despues.mp4` (video lado a lado, andar, correr y agachado) y `_capturas_pasos/secuencia.jpg` (filas: antes y después de cada forma).

**Resultados medidos (Guido nuevo)**: andar 0,5 cm por paso (antes ~120) y pie a 0 cm del suelo (antes 4); correr 3 cm (antes ~180) y 1 cm (antes 11); agachado 0 cm (antes ~140).

**Cómo probarlo**
- Andar con WASD, correr con Shift, agacharse con Ctrl o C. F9 → "Footsteps: slower walk/run/crouch, feet don't slide" para comparar con lo viejo.
- Números: `godot --headless --path . --fixed-fps 60 -s res://tools/pruebas_pasos/capturar.gd -- /tmp/pasos andar nuevo hd 1.0 sinfotos` (cambiar `andar` por `correr` o `agachado`, `nuevo` por `viejo`).

**Dudas para Conie**
- Ahora los infectados que persiguen (3,3 m/s) son **más rápidos que tú andando** (2,5): para escapar hay que correr (gasta energía). Antes se escapaba andando. ¿Lo dejamos así (más tensión) o bajamos a los infectados?
- Los supervivientes aliados siguen con sus velocidades (3,8 andando, 6,6 corriendo); pisan bien igual, pero si se quiere que vayan a tu paso hay que bajarlos.
- ¿El ritmo de pasos andando (3,4 por segundo) se ve muy apurado? Se puede alargar el paso (`FORMAS` en `zancada.gd`) a cambio de que el cuerpo suba y baje más.

---

## 20/12/2026 — Fase 7 Rendimiento: R-00 a R-07 y R-09 hechas (rama `experimento/rendimiento-80`)
- **Qué cambió:** cola de trabajo `Reparto` (lo que aparece en mitad de la partida se reparte en varios fotogramas), sombreadores precalentados en la pantalla de carga, campo calculado en hilos, infectados de 13 piezas (antes ~70), barrio fundido en mallas grandes, tope de 8 luces con sombra, niebla y SSAO más baratos, infectados lejanos "dormidos". Cada mejora tiene su interruptor en F2 → Rendimiento.
- **Resultado medido** (barrio, campo y horda, de noche): ya no hay tirones de más de 25 ms (el fotograma más lento pasó de 22–40 ms a 17–24 ms). Los fps medios no cambian (115–120; horda 95). El peor 1 % pasa la meta de 80 en barrio (81) y campo (85); **la horda no** (76): ahí frena la tarjeta gráfica.
- **Cómo probarlo:** F3 muestra fps y tirones; F2 → Rendimiento para prender y apagar cada mejora. `tools/rendimiento/comprobar.sh` falla si algún caso baja de la meta (regla 8 de `CLAUDE.md`).
- **Sin hacer / dudas para Conie y Pablo:**
  - R-08 queda `[!]`: la pantalla completa real y el monitor 5K no se midieron para no robar la pantalla. Hace falta que alguien lo mida con la máquina libre.
  - La tabla final de los 17 casos no se completó (otras sesiones abrían Godot mientras se medía). Estado y detalle en `PLAN_RENDIMIENTO.md`, sección 6.
  - Faltan: niveles Baja / Media / Alta en Opciones, versión simple de los infectados de lejos y reserva de infectados, reutilizar parcelas.
  - La "primera vez que aparece algo" no se puede reproducir en este Mac (macOS guarda su propia caché), así que el precalentado queda sin prueba; conviene probarlo en Windows.
## 2026-12-20 — P3-77 Caminos de tierra que se funden con el pasto (rama `claude/caminos-tierra-5504b6`)

Pablo mandó una captura del sendero de la bici: losas de tierra con los bordes rectos y, en las curvas, rectángulos que se pisaban en dientes de sierra. Pidió bordes que se mezclen con el pasto, cruces limpios y caminos que no sean 100 % rectos.

**Cómo son de verdad (y cómo lo hacen los juegos)**
- Un camino rural de tierra casi nunca tiene borde: el pasto se va comiendo la tierra a manchas, la tierra se derrama hacia fuera y hay una franja de pasto pisado. Si pasan vehículos, quedan **dos rodadas** más hundidas y oscuras con **pasto en el medio**. El ancho cambia y el trazado se tuerce un poco.
- Los juegos no lo hacen con losas: pintan el camino encima del suelo con una **máscara** (o "mapa de distancias") y mezclan dos texturas con ruido. Eso es lo que hicimos.

**Qué cambió**
- `scripts/3d/caminos_tierra.gd` (nuevo): calcula la distancia de cada punto a la línea central del camino y la guarda en una textura pequeña. Con eso hace UNA capa por camino. Como es una distancia, las curvas y los cruces salen continuos solos.
- `shaders/camino_tierra.gdshader` (nuevo): pinta la tierra encima del pasto con borde irregular (ruido grande y pequeño), manchas de pasto que se meten, grumos de tierra derramada, pasto pisado, ancho que cambia y trazado que serpentea. En el sendero de la bici, además, dos rodadas oscuras con pasto en el medio.
- Sendero de la bici (`mundo_grande.gd`, `poner_camino`): la línea se redondea en las esquinas (curva que pasa por los mismos puntos). También se arregló que al cargar partida se volvía a dibujar el sendero encima del anterior.
- Caminitos de casillas `,` del barrio (`mundo_3d.gd`): una sola capa para todos, que llega hasta la acera y la puerta (se mete por debajo de ellas).
- **Física, bici, coches: no cambia nada.** Es solo dibujo, sin choques. Los árboles se siguen apartando del camino como antes.
- **Rendimiento:** calcular el sendero tarda unos 27 ms una sola vez (al empezar la intro o al cargar), y el barrio 1 ms (`tools/caminos/medir_tiempo.gd`). Al dibujar es una capa por camino (antes eran 6 losas en el sendero y una por casilla en el barrio).
- Interruptor **F2 → "Dirt paths: new style"**: cambia al momento entre el estilo nuevo y las losas de antes. También `POCALIPTO_CAMINOS_VIEJOS=1` al abrir el juego.

**Con el mundo vivo** (suelo con lomas y texturas mezcladas, que entró en main el mismo día):
- La capa del sendero es una malla que sigue las lomas del suelo (4 cm por encima), y usa la misma textura de tierra que el suelo nuevo.
- Con el estilo nuevo, el suelo ya no pinta su propia franja de tierra debajo del sendero (`relieve.gd`, `mezcla`). Con el estilo viejo, el sendero vuelve a ser el que pinta el suelo (o las losas, si el suelo nuevo está apagado). Cambiar en F2 rehace el suelo del campo (tarda un momento).
- De paso: los errores "Invalid Task ID" al crear todo el campo de golpe ya no salen.

**Cómo probarlo**
- Partida nueva con intro: vas en bici por el sendero; mira las curvas (W pedalear, A/D girar).
- En el barrio: el caminito de la puerta de casa a la acera, justo donde empiezas.
- **F2** → "Dirt paths" para comparar con el estilo viejo.
- Capturas viejo/nuevo (sin tomar foco ni ratón): `tools/caminos/capturar_todas.sh _capturas_caminos` (recto, borde de cerca, curva y caminito del barrio; `SITUACIONES=alto` para verlo desde arriba; añadir `alternar` prueba el interruptor en marcha).

**Dudas para Conie**
- ¿Las rodadas con pasto en el medio también para los caminitos de casa? Hoy solo las tiene el sendero (un caminito de puerta lo pisa gente, no coches).
- Si se quiere más o menos "serpenteo" o ancho, son los números `SENDERO` y `VEREDA` al principio de `caminos_tierra.gd`.
- Pendiente: los caminos de los pueblos y granjas del campo (si se les pone tierra) podrían usar lo mismo con `CaminosTierra.crear`.
## 2026-12-20 — Mundo vivo unido a main, con el campo calculado en hilos

Pablo pidió que todas las ramas queden en main. Faltaba el **mundo vivo** (`claude/mundo-vivo-imagen-90aa86`: lotes de imagen y sonido, con `experimento/mundo-vivo` y `claude/mundo-vivo-sonido-479f87` dentro), que chocaba con el rendimiento (R-03: el campo se calcula en otro núcleo del procesador).

**Qué cambió**
- `scripts/3d/mundo_grande.gd`: cada parcela del campo se hace en dos pasos. `_calcular_parcela()` hace **todas** las cuentas del mundo vivo (relieve, suelo mezclado, árboles con modelos, piedras, plantas, ambientación, orillas, carreteras que siguen el relieve) sin tocar nodos, así va en otro hilo. `_armar_parcela()` solo engancha lo calculado, y en 4 trozos repartidos en fotogramas (árboles · piedras y cabañas · ambientación · plantas), porque de golpe eran tirones de 30-130 ms.
- Los modelos (árboles, piedras, plantas, basura de la orilla, ambientación) se cargan en la pantalla de "LOADING" (`_precargar_modelos`), no la primera vez que aparecen.
- **Lagos**: se juntaron las dos versiones. Manda el agua nueva de main (en la orilla se entra caminando, los infectados no; en el centro hay 3,5 m y no se pasa), dibujada encima del relieve del mundo vivo (con su lomito de orilla, nenúfares, basura flotando y charcos). `relieve.gd` hace bajar el fondo hasta 3,5 m.
- Debajo de las fuentes del barrio no se pone suelo del relieve (tapaba el estanque).
- Los árboles talados siguen sin volver (y queda el tocón). Si talas mientras una parcela se calcula en otro hilo, se vuelve a calcular.
- `relieve.gd` (candado para los hilos, `calcular_malla`) y `ambiente.gd` (`calcular` / `guardar`) se adaptaron para poder ir en otro hilo.
- `shaders/planta.gdshader`: los árboles y plantas nuevos también quedan al 10% "fantasma" cuando la cámara los atraviesa (como en main).
- Arreglo de un error que también estaba en main: al esperar los hilos al empezar, se preguntaba por tareas ya terminadas ("Invalid Task ID").
- `tools/rendimiento/censo.gd`: mide aparte "calcular" y "enganchar" una parcela.

**Medidas** (recorrido hacia el este a 22 m/s, de día, 35 s, 3 pasadas alternando; otras sesiones usaban la compu a la vez)
| | fps medio | peor 1 % | peor fotograma | tirones > 25 ms |
|---|---|---|---|---|
| main (sin mundo vivo) | 106 | 51-77 | 18-75 ms | 0-3 |
| unido, antes de repartir el enganche | 85 | 43 | 42-130 ms | 25-27 |
| unido, final | 85 | 45-47 | 40-78 ms | 9-21 |

Los fotogramas más lentos que quedan no coinciden con crear parcelas: es lo que cuesta dibujar el mundo vivo (≈ +50 % de triángulos: pasto 3D, plantas, modelos).

**Cómo probarlo**
- Jugar y salir al campo: hierba 3D, árboles con modelos, piedras, plantas, lagos con orilla. F2 tiene los interruptores del mundo vivo (si se apaga uno, el campo se rehace).
- Meterse en un lago: en la orilla se camina mojado; más adentro ya no se pasa.
- `godot --headless --path . -s res://tools/rendimiento/humo.gd` (prueba rápida) y `tools/rendimiento/godot_quieto.sh --disable-vsync --path . -s res://tools/rendimiento/medir_recorrido.gd -- este dia salida.json`.

**Dudas para Pablo / Conie**
- El mundo vivo cuesta unos 20 fps de media (106 → 85 en esta compu). Si hace falta llegar a la meta de 80 fps "siempre", lo que más pesa es el pasto 3D y las plantas: se pueden bajar de densidad o alcance, o dejarlos para "Alta" cuando se haga R-06 (niveles de calidad).
- Antes de unir, los lagos del mundo vivo tenían 0,6 m de hondo como mucho; ahora tienen los 3,5 m del agua nueva. ¿Bien así?
- El cielo: los colores de la luz por hora del "cielo de día" de main (`cielo_dia.gd`: amanecer azulado, atardecer naranja, niebla que va y viene) y el cielo dibujado del mundo vivo (`aire.gd`: sol, nubes, estrellas, menos bruma) se suman: el cielo del mundo vivo toma su horizonte del color de la niebla de main. Se probó a las 19:30 y queda bien; si se ve demasiado, F2 tiene "cielo" y "aire" (mundo vivo) y el "cielo nuevo" de main por separado.
- Está todo lo que la sesión del mundo vivo guardó hasta su "cierre" (entrada de abajo). Su duda "falta unir `experimento/agua`" queda resuelta con esta unión: los lagos usan el agua nueva.

---

## 20/12/2026 — Mundo vivo: cierre (unión con el sonido y optimización final)

**Qué cambió:**
- la rama de sonido (lotes 8 a 10) está unida a la de imagen
- las texturas de los modelos bajaron de 56 a 21 MB y van comprimidas para la placa de video
- las rocas tienen textura de piedra
- los postes de luz se dibujan hasta 200 m

Hay una comparación final de antes contra ahora y el resumen en `_capturas_mundo/cierre.md`.

**Cómo probarlo:** jugar normal. En F2 se prende y apaga cada mejora; con `POCALIPTO_MUNDO_VIEJO=1` se abre el juego de antes.

**Rendimiento:** el campo abierto queda entre un 16 y un 20 % más lento (sobre todo por el pasto 3D); el barrio, igual. La medición no fue limpia porque otras sesiones usaban la máquina.

**Dudas para Conie:**
- ¿Bajamos el alcance del pasto para recuperar fps en el campo?
- Falta unir `experimento/agua`.

---

## 2026-12-20 — Luz del día: amanecer azulado, atardecer naranja y niebla de día clara que va y viene

Pablo mandó una captura a las 08:13 con niebla: todo marrón oscuro, casi de noche. Pidió: de día ver bien aunque haya niebla; la niebla que vaya y venga (y que en lo más espeso se vea algo más); amanecer azulado y atardecer naranja.

**Por qué se veía marrón:** la niebla "con volumen" estaba configurada para la noche de terror: no recibe luz del cielo, solo la de farolas y linternas. De día eso la volvía una pared oscura que se comía la luz. Encima, su color se mezclaba con un gris oscuro y con un tinte marrón al amanecer y al atardecer.

**Qué cambió** (interruptor nuevo en **F2 → "New sky"**; apagado = exactamente lo de antes; también `POCALIPTO_CIELO_VIEJO=1`)
- `scripts/3d/cielo_dia.gd` (nuevo): tabla de colores por hora, como hacen los juegos con ciclo de día: color del sol, luz del cielo (ambiente) y color de la niebla. Explica cómo es en la realidad:
  - **Amanecer:** luz del sol rosada y suave, cielo y sombras azul-lavanda, sombras largas de borde suave.
  - **Mediodía:** sol casi blanco, bruma lejana gris-azulada clara.
  - **Atardecer:** sol naranja y bajo, cielo y bruma naranja-rosados; después un rato morado (crepúsculo).
- **Niebla de día clara:** el cielo ilumina la niebla por dentro (`volumetric_fog_ambient_inject` sube con el día). Con niebla o nublado llega menos sol pero hay más luz de cielo, como un día gris de verdad. Con lluvia y tormenta sigue oscuro.
- **La niebla va y viene:** de día se espesa y se abre sola, en uno o dos minutos reales (tres olas lentas que nunca se repiten igual). Lo más espeso es un 15 % menos que la niebla de antes, y lo más abierto, un 30 %. De noche la niebla sigue igual que antes, espesa y quieta.
- **Amanecer y atardecer con más luz:** antes a las 6:30 todavía parecía de noche. Ahora la luz se ve antes y dura más, pero solo en lo que se ve: farolas, sigilo, linterna y luciérnagas siguen con el reloj de siempre.
- `tools/capturas_luz/capturar.gd`: situaciones nuevas `amanecer`, `manana_niebla`, `dia_niebla`, `dia_niebla_espesa`. Ahora deja el clima quieto, `CAPTURA_RESPIRO=0.3…0.85` fija la niebla que va y viene, imprime los fps medios y esconde el inventario si se abre.
- **Capturas:** `_capturas_luz/cielo_comparativa.jpg` (antes y después) y `_capturas_luz/cielo_niebla_va_y_viene.jpg` (niebla abierta y en lo más espeso).

**Rendimiento:** no cuesta nada nuevo: mismas luces, misma niebla, solo otros números. Con la niebla más abierta la cámara dibuja un poco más lejos (unos 110 m en vez de 87 m), pero muchísimo menos que un día despejado (1000 m), que sigue siendo el caso más pesado. Las medidas de fps salieron muy variables porque otras sesiones usaban la compu a la vez.

**Cómo probarlo:** F2 → "Skip 3 hours" hasta las 6:00 y mira el amanecer; F7 (vitrina del clima) → niebla a mediodía y quédate quieto un minuto para ver cómo se espesa y se abre; a las 19:30 el atardecer. F2 → "New sky" para comparar con lo de antes.

**Dudas para Conie**
- ¿La niebla va y viene a buen ritmo (1–2 minutos) o la queremos más lenta? Se cambia en `cielo_dia.gd` (`ola_niebla`, los números 140, 233 y 61).
- La niebla de día quedó blanco-gris y lechosa. Si la quieres más sucia o más amarilla (más "apocalipsis"), se cambia en la columna de niebla de `TRAMOS`.

---

## 2026-12-20 — Dos bicis (eléctrica y clásica), bicis abandonadas, colores y batería con icono

Pablo pidió dos modelos, bicis tiradas por el mapa, colores distintos y una batería que dure de verdad.

**Qué cambió**
- **Dos modelos hechos en Blender por código** (`_referencias/blender/bici/bici.py`, que exporta `assets/vehiculos/bici_hd/bici_ebike.glb` y `bici_clasica.glb`):
  - **Eléctrica (ebike):** moderna y limpia. Batería metida dentro del tubo inferior (con cerradura, enchufe y 4 leds), motor en el pedalier, pantallita y mando en el manillar, frenos de disco, ruedas gordas con tacos y horquilla con suspensión. La partida empieza con esta.
  - **Clásica:** bici común de acero sin motor. Cuadro fino, frenos de llanta, parrilla atrás con luz roja, pata de cabra y ruedas finas.
  - Unos 22.600 y 20.400 triángulos. Siguen siendo piezas separadas: el manillar gira, las bielas con sus dos pedales, las ruedas.
- **Bicis abandonadas por el mapa**, igual que los autos. En el barrio están apoyadas contra paredes y alambrados (alguna tirada en el suelo). En el campo aparecen tiradas al costado de la ruta o apoyadas en la pared de atrás de algunas cabañas. Puede salir cualquiera de los dos tipos (45% eléctricas) y te podés subir a todas (E). Siempre salen en el mismo lugar para la misma semilla de mapa.
- **Colores:** cada bici tiene un color de cuadro distinto, sacado de una paleta creíble (azul marino, rojo, verde oliva, gris, crema, etc.) con una pequeña variación. También tiene su propio nivel de desgaste: la del principio está casi nueva y las abandonadas, más gastadas.
- **Batería:**
  - Llena dura **unos 21 minutos pedaleando**. Solo se gasta mientras pedaleás con el motor.
  - La ebike del principio arranca con **1/3** (unos 7 minutos).
  - Las ebikes abandonadas tienen entre 34% y 62%; nunca están vacías.
  - Sin batería la ebike va **mucho más lenta** (unos 14 km/h, pedaleando a pierna y con menos aceleración). La clásica siempre va a esa velocidad.
- **Icono de batería** arriba, al lado del ojo del sigilo (`scripts/icono_bateria.gd`). Es una pila dibujada que se vacía y cambia de verde a amarillo y a rojo, con el número al lado. Parpadea por debajo del 10% y sale tachada en 0. Solo se ve si vas en una ebike. Reemplaza el texto "Battery: 31%".
- **Se guarda en la partida:** tipo, color, desgaste y batería de tu bici y de cada bici abandonada, más dónde quedó y si está apoyada o tirada.
- **Interruptor F2** "Bike: new 3D model (high quality)": sigue cambiando todas las bicis entre el modelo nuevo y el viejo.

**Decisión sobre la intro (la batería se corta al llegar a la fábrica)**
La dejé como estaba: al llegar a la fábrica la batería se pone en 0 a propósito, porque es el chiste del cómic de Conie (P3-34). El sendero dura más o menos 1 minuto, o sea que con 7 minutos solo se gastaría un 5%. El corte sigue teniendo sentido como momento de historia, no por cálculo.

**Cómo probarlo**
- Empezar partida: la ebike nueva tiene el icono de batería arriba. Caminá por el barrio y vas a ver bicis apoyadas en las paredes y alambrados. Subite a una clásica (E) y notá que va más lenta.
- Fotos:
  - `_capturas_bici/vieja_ebike_clasica_*.jpg`: la vieja, la ebike y la clásica lado a lado.
  - `_capturas_bici/dos_modelos/`: cada bici sola y algunas abandonadas.
- Herramientas:
  - `tools/pruebas_bici/capturar_sola.gd -- CARPETA [nueva|clasica|vieja] [hora]`
  - `tools/pruebas_bici/capturar_abandonadas.gd`
  - `tools/pruebas_bici/probar_abandonadas.gd` (lanzar con `--fixed-fps 30`): prueba de guardar, cargar, velocidad y gasto de batería. **Ojo: pisa la partida guardada**; hacé una copia antes.

**Dudas para Conie**
- ¿Querés que la ebike del principio conserve su batería al llegar a la fábrica en vez de quedar en 0?
- ¿Hay demasiadas o muy pocas bicis abandonadas? Hoy salen unas 13 a 19 en el barrio. Se ajusta en `_poner_bicis_barrio` de `mundo_3d.gd` (probabilidad 0.035).
- La ebike casi nueva ya muestra alguna manchita de óxido. ¿Te gusta o la querés impecable?

---

## 2026-12-20 — Bici eléctrica nueva de alta calidad

Pablo: la bici "es un desastre, tiene elementos flotando sin tocar otros objetos, parece una bicicleta hecha por un niño". Ahora es una e-bike de montaña barata de verdad, gastada por el apocalipsis.

**Qué cambió**
- **Modelo nuevo hecho en Blender por código** (`_referencias/blender/bici/bici.py` → `assets/vehiculos/bici_hd/bici_hd.glb`). Proporciones reales: ruedas 27,5" con cubierta de 3,5" con tacos y flancos color canela, llanta, 32 radios cruzados, buje; cuadro con tubo de dirección inclinado 70°, tubo inferior gordo con la batería encima (cerradura y 4 leds de carga), tubo superior, tubo del sillín, vainas y tirantes que llegan a las punteras del eje trasero; motor central en el pedalier; plato con dientes, cadena que da la vuelta por el piñón y el cambio trasero; horquilla con suspensión que llega al eje; potencia, manillar elevado con puños, manetas, timbre, mando y pantallita; latiguillos de freno, discos y pinzas; guardabarros con sus varillas; faro sujeto a la potencia; piloto rojo atrás; sillín sobre su tija con carriles; pata de cabra recogida. Nada flota: cada pieza toca a la de al lado. Unos 22.600 triángulos (Godot hace versiones más livianas para cuando se ve de lejos).
- **El manillar gira sobre el eje inclinado de la dirección**, como una bici de verdad (antes giraba sobre un eje vertical).
- **Los pedales se quedan planos** al girar las bielas.
- **Materiales con desgaste** (`scripts/3d/bici_desgaste.gdshader`): pintura oliva rayada que deja ver el metal, algo de óxido, mugre y polvo abajo; nada negro puro (de noche se distingue). También **se moja con la lluvia** (`mojado_3d.gd` ya sabe mojar este material).
- La física no cambió nada (misma forma de choque, velocidades, pedaleo). La pose de Guido sigue cayendo en su sitio: cada bici dice dónde tiene los puños (`puno_manillar`) y los pedales (`pedal_biela`), y `jugador_3d.gd` y los brazos en primera persona (`mundo_3d.gd`) los leen de ahí. Las medidas de la bici nueva están en `scripts/3d/bici_hd_datos.gd` (las escribe el script de Blender).
- **Comparar con la vieja:** menú de desarrollo F2 → "Bike: new 3D model (high quality)" (cambia todas las bicis al momento). También `POCALIPTO_BICI_VIEJA=1`.

**Cómo probarlo**
- Subirse a una bici (E), pedalear (W), girar (A/D). F2 → "Bike: new 3D model" para ver la vieja y la nueva.
- Fotos de la bici sola: `tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/pruebas_bici/capturar_sola.gd -- CARPETA nueva 13` (`vieja` para la de antes; hora `22` = de noche con el faro).
- Prueba sin ventana del cambio vieja/nueva con alguien montado: `godot --headless --path . -s res://tools/pruebas_bici/probar_cambio.gd`.
- Volver a generar el modelo: `/Applications/Blender.app/Contents/MacOS/Blender -b --python _referencias/blender/bici/bici.py -- .`
- Fotos antes/después: `_capturas_bici/antes_despues_*.jpg` (y sueltas en `_capturas_bici/antes/` y `despues/`).

**Dudas para Conie**
- ¿Cuánto óxido querés? Ahora tiene poco (rayones y desconchones sobre todo). Se ajusta en `MATERIALES` de `scripts/3d/bici_hd.gd` ("oxido", "rayones").
- ¿Guardabarros sí o no? Le dan aire de bici urbana; sin ellos se ve más de montaña.

---

## 2026-12-20 — Cámara: lo que se oculta queda como un fantasma (10% visible)

Pablo: cuando la cámara atraviesa algo, el efecto de ocultar queda bien, pero tiene que dejar ver el objeto un poquito (casi 90% invisible), para entender que ahí había algo (árbol, casa...).

**Qué cambió**
- `corte_camara.gd`: constante `FANTASMA = 0.1`. El círculo de puntitos en árboles, arbustos y rocas, y lo que se desvanece cerca de la cámara, ahora dejan un 10% de puntitos. Los tejados que se funden (`fundir`) quedan al 10% en vez de desaparecer, y sin sombra.
- Tejados de casas (`techo_3d.gd`) y de lo construido (`techo_obra.gd`): igual, quedan al 10% y sin sombra.
- Interruptor nuevo en F9: "Camera: hidden things stay 10% visible (ghost)" (`camara_fantasma`).
- `tools/capturas_luz/capturar.gd`: situación nueva `casa_dia` (dentro de una casa a mediodía).

**Cómo probarlo**
- Entrar en una casa y pasar por detrás de árboles: el tejado y los árboles se ven apenas, como un fantasma.

**Sin probar a fondo:** cargó y corrió sin errores, pero la captura automática no sirvió para mirar el efecto (la cámara quedó dentro de una pared). Lo revisa Pablo.

---

## 2026-12-20 — P3-76 Complexión del Guido nuevo: flaco y fuerte con forma propia

Pablo: en "Crear personaje" la complexión solo afinaba o engordaba el muñeco; "slim no puede tener una mega panza". Pasó una imagen de un Guido intermedio (menos panza y cara más marcada) como guía para "delgado".

**Qué cambió**
- El modelo `guido_hd.glb` trae dos **formas** nuevas: **Delgado** (panza mucho menor de frente y de costado, menos cola, cachetes y papada más finos, brazos y piernas más delgados) y **Fuerte** (brazos y pecho grandes, cuello más ancho, menos panza). "Normal" es el Guido de la hoja. Todas las piezas (piel, remera, short, estampa, tiras de la mochila, cara, pelo) se deforman igual, así la ropa sigue al cuerpo; la mochila no cambia.
- `scripts/3d/guido_hd.gd`: la complexión elegida prende la forma; ya no se estira el muñeco a lo ancho con el modelo nuevo (el viejo sigue como antes).
- Script nuevo en Blender: `_referencias/blender/guido_hd/formas.py` (lo llama `exportar_juego.py`). También se le agregó una UV vacía a las piezas sin textura (Godot la pide para las formas).
- Pruebas: `tools/guido_hd/prueba_complexion.gd` (sin ventana) y la vitrina con `-- complexion` (los tres lado a lado).
- Arreglo: al caminar asomaban manchas de piel en el frente del short (la piel del muslo, tapada por el short, se movía distinto que la tela y la atravesaba). Se borra esa piel que nunca se ve (`quitar_piel_tapada` en `exportar_juego.py`); el modelo baja a 55.712 triángulos.

**Cómo probarlo**
- Menú → Crear personaje → Build: Slim / Average / Strong, y empezar partida.
- Vitrina: `tools/capturas_luz/godot_quieto.sh --path . -s res://tools/guido_hd/vitrina.gd -- complexion abierta`

**Dudas para Conie**
- ¿Hace falta una cuarta complexión (por ejemplo "muy flaco" o "gordo extremo")? Hoy son tres, como en el menú.
- "Fuerte" quedó como más brazo y pecho con algo de panza; si se quiere un musculoso marcado hay que esculpirlo aparte.

---

## 2026-12-20 — Guido en la bici con manos en el manillar, y ojo del sigilo chiquito

Pablo: con el Guido nuevo la bici casi no se veía, las manos no estaban en el manillar (brazos abiertos al aire) y "no entra en la bici". Y el ojo del sigilo ("HALF-HIDDEN") ocupaba demasiado.

**Qué cambió**
- **Pose en la bici** (`jugador_3d.gd`, `postura_bici`): en vez de ángulos puestos a ojo, ahora se calcula hombro y codo para que cada mano llegue justo al puño del manillar, y muslo y rodilla para que cada pie vaya pegado a su pedal ("cinemática inversa", función `_ik_miembro`). Vale para cualquier tamaño de Guido y sigue al manillar al girar. Los codos salen hacia fuera: pose de gordito incómodo, no de ciclista. Parado, el pie izquierdo baja al suelo al lado de la bici. Además se sienta más atrás, encima del sillín (`SILLIN_ATRAS`).
- **Bici:** las ruedas y piezas negras pasan a gris muy oscuro, para que se distingan de noche.
- **Ojo del sigilo** (`scripts/ojo_sigilo.gd`): ahora es un iconito de 36 px arriba en el centro, sin texto.
- Herramienta de fotos: `tools/pruebas_bici/capturar.gd` (fotos en `_capturas_bici/`).

**Cómo probarlo**
- Subirse a una bici (E), pedalear (W), girar (A/D), frenar hasta parar. Con F9 → "ciclista" apagado queda la postura vieja.
- Fotos: `tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/pruebas_bici/capturar.gd -- CARPETA pedalea` (o `parado`).

**Dudas para Conie**
- ¿El ojo arriba en el centro está bien, o lo preferís en otra esquina?
---

## 2026-12-19 — P3-75 Guido nuevo de alta calidad (rama `experimento/guido-hd`)

Pablo pidió subir mucho la calidad de Guido: "bien gordo, nerd, perdedor, incómodo de ver", fiel a la hoja de personaje, con manos muy cuidadas (también se ven en primera persona) y respetando la ventana de "Crear personaje".

**Qué cambió**
- **Modelo nuevo** (`assets/personaje/guido_hd/guido_hd.glb`, 58 mil triángulos): hecho en Blender por código en 3 rondas de comparación con la hoja. Lleva panza (no hombros anchos), cara con mejillas, nariz, ojos y cejas, gafas finas, bigote en techito, pelo rizado, manos de verdad (basadas en la mano WebXR, ya en CREDITOS), remera con el dibujo del dado, short cargo con bolsillos, mochila con colchoneta, pins y tiras que pasan por debajo del brazo, medias y zapatillas de trekking, y suciedad pintada. Los scripts para rehacerlo están en `_referencias/blender/guido_hd/` (`exportar_juego.py` lo pasa al juego).
- **Cómo se mueve:** tiene huesos con los mismos nombres que las articulaciones del muñeco (Cadera, Tronco, Pecho, Cabeza, Muslo, Rodilla, Hombro y Codo). `scripts/3d/guido_hd.gd` copia cada fotograma la postura de esas articulaciones a los huesos. Así valen todas las animaciones (caminar, correr, rodar, bici, coche, apuntar, pala) sin tocarlas. La pistola y la pala van en la mano nueva.
- **Crear personaje:** respeta los colores (piel, pelo, camiseta, short, zapatillas), las gafas, el bigote o nada, la estampa, la mochila, la complexión y la altura. Si eliges **mujer**, otro **peinado**, **barba** o **perilla**, se usa el muñeco de caricatura de antes, porque el modelo nuevo todavía no tiene esas variantes.
- Lo usan el jugador, la vista previa de "Crear personaje" y el retrato del inventario. Los supervivientes y los zombis siguen con el muñeco de antes.
- Cambios pequeños: `guido_caricatura.gd` (al final de `construir`), `datos/personaje.gd` (`hd`), `ajustes.gd` (`guido_hd`), `jugador_3d.gd` (`rehacer_muneco()`) y `menu_depuracion.gd` (interruptor).

**Cómo probarlo**
- Jugar normal: Guido ya es el nuevo. **F2** → "Guido: new 3D model": lo prende y apaga para comparar con el de antes. También `POCALIPTO_GUIDO_VIEJO=1` al abrir el juego.
- Vitrina: `godot --path . -s res://tools/guido_hd/vitrina.gd -- caminando` (flechas para girar y acercar, Esc para salir). Sin argumentos saca fotos en `_capturas_guido_hd/`.

**Dudas para Conie**
- ¿Hacemos variantes del modelo nuevo para mujer y para los otros peinados y barbas, o el muñeco de antes alcanza para esas opciones por ahora?
- ¿Los supervivientes y los zombis también deberían pasar a este estilo? Pesa más: hoy es solo el jugador.
- Pendiente honesto: la cara sigue un poco rígida (mejillas y papada), la cabeza un poco chica y las zapatillas algo bajas.

---

## 2026-12-19 — Luces de terror: 3 de cada 10 muy rotas, y zumbido con chispazos

Pablo: "luces rotas 3 de 10" y "sí al zumbido".
- **Muy rotas:** ahora son 3 de cada 10 farolas, porches y lámparas de casa (constantes `ROTAS`, `MUEREN`, `TIEMBLAN` al principio de `luces_terror.gd`).
- **Sonido** (hecho por nosotros, sin grabaciones de fuera: `tools/sonidos_luces/hacer_sonidos_luces.py` → `assets/audio/sfx/luz_*.wav`):
  - Zumbido eléctrico en bucle en las 3 luces encendidas más cercanas (hasta 14 m). Las que fallan zumban más fuerte que las sanas. Cuando la luz se corta un instante, el zumbido calla de golpe.
  - "Tac" seco cuando una luz cercana (hasta 9 m) se corta, y chispazo cuando una muy rota echa chispas.
  - Límite para que no sature: como mucho un clic o chispazo cada 0,6 s en total y uno cada 2 s por luz. Medido junto a un grupo de farolas: unos 22 en 20 segundos.
  - Interruptor en F2: "Buzz, clicks and sparks".
- **Pruebas sin atrapar el ratón:** `tools/clima/capturar_climas.gd` y `tools/pruebas_fisica/captura.gd` ya no atrapan el ratón al pasar a primera persona (igual que `tools/capturas_luz/capturar.gd`).
- **Cómo probarlo:** de noche, camina por la calle cerca de las farolas: zumban, se cortan con un "tac" y alguna rota chispea. F2 → "Spawn an infected near you" y escucha cómo se vuelve un concierto de cortes.
- **Duda:** si los clics molestan, se bajan en `_actualizar_sonidos()` (los números 0.6 y 2.0).

---

## 2026-12-19 — Arreglo: farolas apagadas de día con tormenta, y charcos de día

- **Qué pasaba:** las farolas (y las lámparas de porche) solo miraban la hora, así que con una tormenta a las 9 de la mañana estaba todo oscuro y ninguna se prendía. Y de día los charcos se veían como manchas negras.
- **Qué cambió:**
  - Las luces de la calle ahora tienen "fotocélula" (`luz_calle_encendida()` en `mundo_3d.gd`): se prenden de noche y también de día si el cielo está oscuro. Cada una tiene su sensibilidad: con nublado se prende alguna suelta, con niebla espesa o lluvia la mayoría, con tormenta todas (medido: 13 de 15 a las 9:00; de las otras dos, una es "muy rota" y la otra estaba en un apagón de un instante).
  - Los charcos de día reflejan el gris del cielo y dependen del suelo mojado del clima: con sol no hay; cuando llueve aparecen y crecen, y al salir el sol se encogen hasta secarse. De noche están siempre, por la luna.
  - Los reflejos de pantalla (SSR) los maneja solo el suelo mojado del clima (`mojado_3d.gd`). Antes las luces de terror también los tocaban y se pisaban.
- **Cómo probarlo:** F7 (vitrina del clima) → "7 · Storm" y "Noon": las farolas se prenden. Con "1 · Clear", los charcos se van secando. Captura nueva: `tormenta_dia` en `tools/capturas_luz/capturar.gd`.

---

## 2026-12-19 — P3-74 Luces de terror, estilo Silent Hill (rama `experimento/luces-terror`, carpeta `pocalipto-terror`)

Pablo pidió: luces rotas, ambiente de película de terror, que fallen, más cálidas, con volumen, que den clímax, que haya más, y que la luna esté presente reflejada en algún lado. Después aclaró: "están prendidas y cada tanto se apagan un instante, no al revés; alguna puede estar muy rota".

**Qué cambió** (todo nuevo en `scripts/3d/luces_terror.gd` y `scripts/3d/charco_luna.gdshader`)
- **Fallos:** cada farola, lámpara de cuarto y lámpara de porche tiene su "salud", siempre la misma para cada luz. Unas van bien (solo un zumbido casi invisible). Otras se apagan 70 milisegundos cada 5-6 segundos. Otras se apagan cada 1-2 segundos y a ratos tienen rachas de varios apagones seguidos. Una de cada diez está **muy rota**: apagada, con un chispazo cada 9-17 segundos. Si tocas el interruptor de una lámpara muy rota, la palanca se mueve pero la bombilla solo chispea.
- **Clímax:** con un infectado a menos de 18 m, las luces que hay a tu alrededor (hasta 22 m) se apagan a cada momento. Cuanto más cerca está el infectado, más fallan.
- **Cálidas:** farolas de sodio más naranjas y bombillas de casa más amarillas.
- **Más luces:** una lámpara sobre la puerta de fuera en 6 de cada 10 casas (solo de noche), y al empezar una partida nueva 4 de cada 10 cuartos ya tienen la luz encendida.
- **Volumen:** los conos de las farolas y las bombillas se ven mucho más en la bruma, también dentro de las casas (dentro queda más bruma que antes).
- **Luna en los charcos:** charcos en la calzada, la acera y la tierra. De noche brillan con un reflejo azulado de luna. Además, el disco de la luna aparece en los charcos que pasan cerca de Guido, como en las películas (con lluvia, el agua tiembla y el reflejo se rompe). Se activaron los reflejos de pantalla (SSR) para el agua, solo con calidad alta.
- Cambios pequeños en `mundo_3d.gd` (crea las luces de terror y usa su parpadeo en las farolas), en `luz_habitacion.gd` (bombilla rota, brillo) y en `menu_depuracion.gd` (interruptores).

**Cómo probarlo** (carpeta `pocalipto-terror`)
- Juega de noche (F2 → "Skip 3 hours" hasta que sea de noche) y pasea por la calle y dentro de las casas.
- F2 → "HORROR LIGHTS": se prende y se apaga todo; debajo hay un interruptor por cada mejora.
- F2 → "Spawn an infected near you": aparece un infectado a 9 m. Mira cómo empiezan a fallar las luces al acercarse.
- Capturas: `tools/capturas_luz/capturar.gd` tiene las situaciones nuevas `charco_luna` y `porche`. Con un tercer argumento `viejo`, se sacan sin las luces de terror.

**Dudas para Conie / Pablo**
- ¿Cuántas luces muy rotas? Ahora es 1 de cada 10 farolas y algo más en las casas. Se cambia en `_tipo(...)` dentro de `luces_terror.gd`.
- Los charcos están siempre, llueva o no. ¿Preferís que solo aparezcan después de llover?
- No hay sonido de zumbido ni de chispazo. Quedaría muy bien un zumbido eléctrico cerca de las luces que fallan (habría que buscar un sonido CC0).
- Rendimiento: las lámparas de porche no tienen sombras, para no cargar el juego. No se midieron los FPS con calma: en las capturas varían mucho de una vez a otra.

---

## 19/12/2026 — P3-73 Iluminación de noche al estilo Silent Hill (rama `experimento/iluminacion-noche`)

Pedido por Pablo: noche más real y de terror, con luces que se vean en la bruma. Se probó una primera versión (más clara, al estilo Freedom Fleet) y Pablo la vio "monton": no se sentía de noche y la linterna hacía una mancha blanca. Esta es la segunda propuesta.

**Qué cambió** (todo en `scripts/3d/estilo_luces.gd`, `scripts/3d/bruma_3d.gd` y los valores `N_…` de `scripts/3d/mundo_3d.gd`)
- **Noche oscura:** muy poca luz ambiente y niebla casi negra. Cerca de Guido se adivinan las formas, lo lejano termina en negro. Se mantienen los colores algo apagados de noche.
- **Bruma a parches** (`bruma_3d.gd`): una caja de niebla que va con Guido, pegada al suelo, con manchas espesas y huecos limpios que se mueven despacio con el viento. No brilla sola: solo se ve donde le da una luz (linterna, farolas, faros).
- **Linterna:** haz estrecho y fuerte con sombras duras y un anillo (como una linterna de verdad). Ilumina lo que apuntas; fuera del haz, oscuridad. Se arregló que en primera persona el cuerpo de Guido le tapaba la luz.
- **Halo de Guido:** mucho más pequeño y suave, solo para ver dónde pisas.
- **Farolas:** charco de luz anaranjado con borde marcado y sombras duras; algunas parpadean.
- **Luna:** azulada, sombras marcadas, casi no ilumina la bruma (así no aparece una pared blanca al fondo).
- **Menos brillo (glow):** solo las bombillas hacen halo.
- Vista desde arriba: la niebla se ajusta a la distancia de la cámara para no tapar a Guido.

**Cómo probarlo:** jugar de noche (F2 → "Pasar 3 horas" hasta que oscurezca), encender la linterna con L y pasar a primera persona con V. Las capturas de antes/después están en `_capturas_luz/comparativa_todas.png` (se sacan con `tools/capturas_luz/capturar_todas.sh`; las de antes con `POCALIPTO_LUCES_VIEJAS=1`).

**Dudas para Conie:** ¿te gusta la noche así de cerrada? Si se ve demasiado poco, los números a tocar son `N_AMBIENTE_NOCHE_ENERGIA` y `N_LUNA_ENERGIA` en `mundo_3d.gd`. La bruma a parches solo está con calidad alta.

---

## 19/12/2026 — P3-72 Climas nuevos, tormentas con rayos, lluvia con luces, todo mojado y brillo (rama `experimento/climas`)

Pablo pidió: "lluvia, tormenta, idealmente con rayos casi siempre, días con niebla y días más tranquilos; clima dinámico; una vidriera para ir cambiando los climas"; mirar lo que logró en Freedom Fleet (cielo, rayos, sonidos). Después, sobre la marcha: "lluvia espesa, que se note con las luces; todo mojado; el personaje medio brilloso; las luces de la bici iluminan las gotas" y "nunca tan oscuro que no se vea nada: un ajuste de brillo en Options y al empezar".

**1. Nueve climas que se encadenan como de verdad** (`scripts/clima.gd`)
- Despejado, nublado, niebla, **niebla espesa**, **llovizna**, lluvia, tormenta, **relámpagos** (rayos sin lluvia, a lo lejos) y lluvia ácida.
- No se sortean sueltos: siguen un "frente" (tabla `FRENTES`): después de nublado suele llover, la lluvia se pone fuerte y se larga la tormenta, la tormenta despeja. La niebla sale el doble de noche y de madrugada. A la larga: ~40 % tranquilo, ~15 % niebla, ~45 % mojado. Cada clima tiene su viento, sus rayos y su duración.
- Las tormentas tienen rayos SIEMPRE; la lluvia normal, algún rayo lejano de vez en cuando.

**2. Tormenta de verdad** (`scripts/3d/tormenta_3d.gd` y `scripts/3d/rayo_3d.gd`, ideas y sonidos de Freedom Fleet)
- Rayos dibujados en el cielo (canal quebrado con ramas, 2 o 3 destellos, la nube que se ilumina por dentro). Casi siempre lejos, a veces a media distancia, a veces encima. Caen más hacia donde mira la cámara. Los lejanos se ven aunque la niebla tape el horizonte.
- Fogonazo: la pantalla destella, el ambiente se aclara y una luz desde el rayo hace sombras de un instante.
- Trueno con retraso según la distancia (velocidad del sonido), del lado del rayo: seco de cerca, retumbe a media distancia, rumor lejos.
- Rayo muy cerca: tiembla la cámara, chispas y una quemadura negra en el suelo que se borra sola.
- Sonido de lluvia (bajo techo, en el coche: la lluvia golpeando el techo), viento de fondo y ráfagas que aúllan. 13 grabaciones CC0 (ver `assets/audio/clima/CREDITOS_SONIDOS_CLIMA.md`).

**3. Lluvia espesa que brilla con las luces** (en `mundo_3d.gd`)
- Casi el triple de gotas. Las gotas suman luz: en lo oscuro casi no se ven y donde les da una luz (faro de la bici o del coche, farola, linterna, rayo) brillan, sobre todo a contraluz. El cono del faro se llena de rayas.
- El viento tuerce la lluvia (mucho en tormenta) y las gotas se dibujan inclinadas.
- Salpicaduras en el suelo (no dentro de las casas), que solo se notan con luz.

**4. Todo mojado** (`scripts/3d/mojado_3d.gd`)
- Con lluvia, el suelo, el asfalto, las aceras, ladrillos, tejados, coches y bici se oscurecen y brillan (se mojan en ~25 s de lluvia fuerte, se secan en ~2,5 min). Reflejos en el suelo con calidad alta.
- Guido y los supervivientes brillan "en algunas partes": cada pieza (ropa, pelo, piel) se moja distinto.
- Dentro de las casas (yeso, madera, muebles) no se moja.

**5. De noche siempre se ve algo + brillo**
- "Piso de luz" (`_piso_de_luz` en `mundo_3d.gd`): la luz ambiente y la niebla nunca bajan de un mínimo (gris azulado de luna). Noche cerrada, tormenta, niebla o búnker: poco, con esfuerzo, pero se ve.
- Brillo (`Ajustes.brillo`, 60 % a 180 %): sube o baja ese mínimo y la exposición. La primera vez que se pulsa New game sale "BRIGHTNESS" (`scripts/menus/ventana_brillo.gd`): tres figuras sobre negro, se ajusta hasta que la de la izquierda apenas se vea. También en Options → Brightness (en el menú de pausa, al instante).

- **Visión mínima** (pedido después): donde la imagen quedaba negra del todo, un retoque de pantalla aclara SOLO lo casi negro (estira las sombras y les da un velo azulado muy leve). Lo que ya se ve no cambia. Sube con el brillo. En `_crear_vision_minima` de `mundo_3d.gd`.
- **Gotas:** sin luz casi no se ven; solo se encienden bajo una luz (farola, faros, linterna, rayo).

**6. Vitrina del clima (F7)** (`scripts/vitrina_clima.gd`, también desde F2)
- El juego no se para. Teclas 1-9: cada clima (de golpe o poco a poco). [ ]: una hora menos/más, y botones Dawn, Noon, Dusk, Night, 3 AM. Congelar el tiempo. P: clima quieto. R: rayo al azar, N: rayo encima; botones de rayo cerca/medio/horizonte. H: esconder el panel.
- Interruptores de cada efecto para comparar: rayos visibles, sombras del rayo, fogonazo, truenos, sonidos, salpicaduras, viento en la lluvia, luces en la lluvia, mojado, reflejos. Volumen de la tormenta.

**Cómo probarlo:** F7 en la partida → 7 (tormenta) → Night → N para un rayo encima. Subirse a la bici de noche con lluvia (F2 → "Bike: put one next to you"). Options → Brightness. Para ver la pantalla de brillo otra vez: borrar `brillo_calibrado` de `user://ajustes.cfg` o moverlo en Options.
**Capturas:** `_capturas_clima/v2/` (todos los climas) y `_capturas_clima/v3/` (noches con el piso de luz). Se sacan con `tools/clima/capturar_climas.gd` (instrucciones dentro).

**Dudas para Conie / Pablo:**
- "Rayos casi siempre": lo entendí como "las tormentas siempre con rayos". Si querés que llueva más seguido, se cambian los números de `FRENTES` en `scripts/clima.gd`.
- El cielo en primera persona sigue siendo un color liso: las nubes de Freedom Fleet (cúmulos, capas, luna) se pueden traer en otra tanda.
- Charcos de verdad en el suelo (no solo brillo) quedan para otra tanda.
- El piso de luz de noche está en `PISO_AMBIENTE` (0,2). Si con brillo 100 % todavía se ve muy oscuro, se sube ahí.

## 19/12/2026 — P3-71 Agua con profundidad: la fuente de la plaza y los lagos

Pablo: "quiero que el agua tenga diferente profundidad, puede ser una fuente de una plaza. Se puede entrar hasta cierta profundidad; la desventaja es que luego vas mojado (puede humedecer el inventario), pero te salva de los zombies: los zombies no pueden entrar". Y: "quiero el agua se vea lo más AAA posible".

**Qué hay ahora:**
- **Fuente en la plaza** (`scripts/3d/fuente_3d.gd`): cada barrio aleatorio tiene una plaza junto a la calle (al norte) con una fuente redonda de 9 × 9 m ('Q' el centro, 'q' lo que ocupa, en `generador_mapa.gd`). Borde de piedra, dos escalinatas para entrar, fondo que baja hacia el centro (0,6 m junto al borde, 1,2 m junto al pedestal), pedestal con dos platos, cortinas de agua que caen, chorro arriba, hojas secas flotando y sonido.
- **Lagos con orilla** (`mundo_grande.gd`): antes eran un muro. Ahora el fondo baja desde la orilla (arena → barro con algas) hasta 3,5 m. La orilla poco honda se puede pisar; lo hondo no (choque).
- **Reglas** (`scripts/3d/agua.gd` y `scripts/3d/jugador_agua.gd`):
  - Te puedes meter hasta 1,25 m (el pecho). El muñeco se hunde de verdad y vas más lento; con más de 0,45 m no puedes correr ni rodar.
  - **Los infectados no entran** (choque invisible en una capa nueva, la 7, que solo para a infectados, supervivientes y vehículos). Si te alejas ~1 m del borde no te alcanzan.
  - Chapotear hace ruido: dentro del agua te oyen más (+0,8); empapado, un poco más al andar.
  - **Mojado** (nueva barra invisible `supervivencia.mojado`, de 0 a 1; se ve abajo a la derecha: gota azul "Wet 40%" / "Soaked 90%"): la ropa se ve oscura hasta donde llegó el agua y gotea. La energía se recupera más despacio. **De noche, empapado y sin techo pasas frío** (pierdes salud poco a poco). Se seca solo: en 1,5 h de día, mucho más lento de noche, rápido bajo techo. La lluvia también moja.
  - **Mochila:** si el agua te llega a 0,95 m (en la fuente, cerca del pedestal), avisa y luego se moja: vendas → trapos, botiquín → venda, cemento y pastillas se pierden (campo `al_mojarse` en `datos/objetos.gd`; fácil de cambiar).
- **Cómo se ve** (`shaders/agua.gdshader`): refracción (el fondo se tuerce), color según lo honda que es, cáusticas (manchas de luz en el fondo de día), espuma donde el agua toca algo (orilla, piernas, paredes), ondas que se abren al pisar y donde cae el agua, estela alrededor del jugador, brillos del sol y del cielo, y olas pequeñas en los lagos. Salpicaduras con gotas al entrar y al andar.
- **Sonidos** hechos por nosotros (sin grabaciones de fuera): `tools/sonidos_agua/sintetizar.py` → `agua_chapoteo_1..4`, `agua_chapuzon_1..2`, `agua_fuente`.
- **Interruptor** en el menú de desarrollo (F9/F2): "Water: wade in, depth, getting wet". Apagado, el agua es un muro como antes. La tecla U también lo apaga.

**Cómo probarlo:** empieza partida nueva con mapa aleatorio y busca la plaza al norte de la calle (en el minimapa se ve el círculo azul). Entra por una escalinata, deja que te persiga un infectado y quédate en el medio. Mete vendas en la mochila y acércate al pedestal. Sal y mira la gota azul abajo a la derecha. En el campo, busca un lago (azul en el mapa, tecla J) y métete por la orilla.
Prueba automática: `godot --headless --path . -s res://tools/pruebas_agua/prueba_agua.gd` (22 comprobaciones, todas bien). Capturas: `tools/pruebas_agua/captura_agua.gd` (salen en `_capturas_agua/`).

**Dudas para Conie / Pablo:**
- El mapa fijo (`datos/mapa.gd`) no tiene plaza: no lo toqué porque es de Conie. Si queréis fuente ahí, basta con poner una 'Q' con 'q' alrededor (9 × 9).
- Los jugadores online (los demás) no se ven hundidos en el agua en tu pantalla; ellos sí lo ven en la suya. Se puede añadir.
- ¿Qué cosas más deberían estropearse con el agua? Ahora: vendas, botiquín, cemento y pastillas. Las semillas y la comida en lata aguantan.
- Los sonidos están hechos por síntesis; si se quieren grabaciones reales (Freesound CC0, como los de la física), hay que bajarlas.
## 19/12/2026 — P3-70 Sigilo y escondites (rama experimento/sigilo)

Pablo: "los zombies no pueden activarse todos a la vez, tienen que ir descubriéndote y sumándose. Si me escondo, tiene que haber mecánicas de escondite: detrás de árboles, detrás de cosas, agachado, ser sigiloso, quedarse quieto un rato en algún lado muy oscuro".

**Cómo funciona ahora** (nuevo `scripts/3d/sigilo.gd`, y `_percibir` y compañía en `scripts/3d/enemigo_3d.gd`):
- **Te descubren poco a poco.** Cada infectado tiene un medidor de sospecha (0 a 100). Mientras te ve, se llena: más rápido si estás cerca, de frente a él, iluminado y sin nada que te tape. A 30 se para a mirarte con un "?" que se va encendiendo; a 60 se acerca a ver; a 100 pone "!" y te persigue. Si te escondes antes, el medidor baja y se vuelve a pasear.
- **Cobertura:** mira a tu cabeza, a tu pecho y a tus piernas (tres rayos). Detrás de un tronco, un coche, un muro bajo o la bici, te ve solo en parte y tarda más. Agachado detrás de algo bajo, no te ve.
- **Luz y oscuridad:** de noche, sin linterna, casi no se te ve. La linterna encendida, una farola o la luz de la habitación te delatan. En el búnker, oscuridad total. La lluvia también ayuda.
- **Arbustos y quedarse quieto:** dentro de un arbusto se te ve mucho menos (agachado, casi nada). Quieto unos 3 segundos te confundes con lo que hay (agachado, todavía más).
- **Se van sumando:** el que te descubre gruñe. Los que están a menos de 9 m van a mirar a ese sitio, cada uno con su tiempo de reacción (entre medio segundo y un segundo y medio, más si está lejos). Solo te persiguen si te ven allí, y entonces gruñen ellos también.
- **Máximo 5 persiguiendo a la vez.** Los demás te acechan a unos 5 m (un "!" naranja y transparente) hasta que queda hueco.
- **Si los pierdes:** van a donde te vieron por última vez, buscan en tres sitios cercanos y se rinden. Durante un rato quedan desconfiados: si te vuelven a ver, te descubren antes.
- **Ojo en pantalla** (abajo a la izquierda): cerrado y gris = HIDDEN, medio abierto y amarillo = HALF-HIDDEN, abierto = VISIBLE, rojo = SEEN (alguien te persigue).
- Un golpe tuyo siempre los pone a perseguirte. La horda nocturna sigue yendo al refugio como antes.
- Interruptores en F9: "Stealth: …" (sospecha, cobertura, luz, arbustos y quieto, cadena, ojo). Con "Stealth: infected notice you little by little" apagado, ven como antes (de golpe).
- Los arbustos del barrio quedan en el grupo "arbustos" (`atrezo.gd`); los del campo se leen de `mundo_grande.gd`, sin cambiarlo.

**Medido** (`tools/pruebas_zombis/prueba_sigilo.gd`, sitio despejado, el infectado mirándote):

| Situación | "?" | "!" (te persigue) |
|---|---|---|
| Día, de pie y quieto, a 8 m | 0,7 s | 2,1 s |
| Lo mismo SIN sigilo (como antes) | — | al instante |
| Día, agachado y quieto, a 6 m | no te ve | no te ve |
| Día, agachado, a 4 m | 0,9 s | 2,5 s |
| Día, de pie, a 8 m, de reojo | 1,8 s | 3,3 s |
| Noche sin linterna, de pie, a 6 m | no te ve | no te ve |
| Noche con linterna, a 10 m | 0,9 s | 2,4 s |
| Agachado en un arbusto, a 4 m | no te ve | no te ve |
| De pie en un arbusto, a 6 m | 0,9 s | 2,9 s |

- **En cadena** (un vigía te ve y hay 8 más de espaldas a 10–16 m): a los 2 s te persigue 1; a los 4,5 s, 3; a los 5,5 s, 5; desde los 6 s, uno más te acecha de lejos y el resto va a mirar.
- **Perderlo** (de noche y agachado, alejarte 20 m): te persigue 6 s, busca unos 14 s y vuelve a pasear.
- El juego arranca y corre sin errores, con intro y sin ella.
- Capturas: `_capturas_fisica/sigilo_arbusto.png` y `sigilo_cadena.png`.

**Cómo probarlo:** de día, acércate a un infectado agachado (Ctrl/C) y mira el ojo de abajo a la izquierda. Métete en un arbusto, o detrás de un tronco o un coche, y quédate quieto. De noche, apaga la linterna (L) y vuelve a probar. Para comparar con lo de antes: F9 → "Stealth: infected notice you little by little" → no. Prueba sin ventana: `godot --headless --path . -s res://tools/pruebas_zombis/prueba_sigilo.gd`.

**Dudas para Pablo/Conie:**
- ¿5 persiguiendo a la vez está bien? Es `MAXIMO_PERSIGUIENDO` en `sigilo.gd`.
- De noche sin linterna, de pie a 6 m, no te ven. ¿Te parece demasiado fácil? Se ajusta con `lerpf(0.4, 1.0, luz)` en `sigilo.gd`.
- El gruñido todavía no tiene sonido (hay que buscar uno con licencia libre, CC0).
- Dentro de las casas de día no cuenta como "oscuro"; se podría añadir.
- Faltan escondites "de entrar": armarios, debajo de un coche...

## 19/12/2026 — P3-69 Infectados: no se amontonan y no andan como robots

Pablo: "se amontonan, y se mueven robóticos en línea recta". (Antes preguntó si la física Rapier ayudaría: no, porque el movimiento de los infectados es lógica nuestra, no física. Seguimos con Jolt.)

**Qué cambió** (`_moverse` y funciones nuevas en `scripts/3d/enemigo_3d.gd`):
- **Se apartan unos de otros** (`_apartarse`): si otro infectado está a menos de 1,1 m, se separa. Al rodearte se reparten a tu alrededor en vez de quedarse todos del mismo lado.
- **Esquinas en curva** (`_punto_adelante`): en vez de ir derecho al centro de la siguiente casilla, apuntan 1,2 m más adelante en su camino.
- **Giran poco a poco** y **se tambalean** de lado a lado (`_andar_natural`). Cada uno tiene su ritmo (entre 0,86 y 1,1 de la velocidad) y avanza a tirones con cada paso.
- Interruptores en el menú de desarrollo (F9/F2): "Infected keep apart" y "Infected walk". La tecla U también los apaga junto con el resto de la física nueva.

**Medido** (`tools/pruebas_zombis/prueba_grupo.gd`, 8 infectados que te alcanzan):
- Antes: al rodearte ocupaban 4 de 8 lados, a 0,60 m uno de otro (pegados).
- Ahora: ocupan 7,8 de 8 lados, a 0,74 m.

**Cómo probarlo:** camina hacia un grupo de infectados (o espera a la horda de la noche; T acelera el tiempo), déjate perseguir y compáralo apagando los dos interruptores. Captura: `tools/pruebas_fisica/godot_quieto.sh --path . -s res://tools/pruebas_zombis/prueba_grupo.gd -- foto` (sale en `_capturas_fisica/zombis_*.png`).

**Sigilo:** ver la entrada de P3-70, justo encima.
## 20/12/2026 — Rendimiento "80 fps siempre y cero tirones": resultado de la noche (R-00 a R-09)

Rama `experimento/rendimiento-80` (carpeta `pocalipto-rendimiento`), un commit por historia, **sin mezclar a main**: lo decide Pablo al probar. Plan y detalle en `PLAN_RENDIMIENTO.md` (sección "Estado").

**Cómo probarlo:** abrir la carpeta `pocalipto-rendimiento` en Godot y jugar. **F3** enseña los fps, el fotograma más lento de los últimos 5 s y cuántos tirones (fotogramas de más de 25 ms) van. **F2 → "Performance · ..."** prende y apaga cada mejora para comparar (las que dicen "next game"/"new ones" cuentan para la próxima partida o para lo que se cree a partir de ahí).

### Tabla final: antes (main) → después (rama, todo prendido)

Comparación **intercalada** (una medida de main, una de la rama, y así), porque esta noche había otras sesiones abriendo Godot todo el rato: el ruido les toca a las dos por igual. Ventana 2560×1440, 3D a FHD, calidad alta, 3 pasadas de 20 s (mediana). "Peor 1 %" en fps; la meta es más de 80 y cero tirones.

| Caso | fps medio | peor 1 % | fotograma más lento (ms) | tirones >25 ms | congelamientos >50 ms | órdenes de dibujo |
|---|---|---|---|---|---|---|
| Vuelta por el barrio, noche | 115 → 115 | 79 → 79 | 20 → 16 | 0 → 0 | 0 → 0 | 600 → 444 |
| Campo al este, noche | 116 → 117 | 77 → **82** | 25 → 16 | 0 → 0 | 0 → 0 | 377 → 317 |
| Campo al sur, noche | 112 → 117 | 77 → **86** | 24 → 14 | 0 → 0 | 0 → 0 | 284 → 257 |
| En coche con faros, noche | 115 → 118 | 77 → **84** | 26 → 16 | 1 → 0 | 0 → 0 | 403 → 340 |
| A pie en primera persona, noche | 118 → 119 | 83 → **91** | 29 → 12 | 2 → 0 | 0 → 0 | 326 → 281 |
| Gasolinera, noche | 113 → 114 | 76 → 78 | 17 → 15 | 0 → 0 | 0 → 0 | 579 → 466 |
| Zoom máximo, día | 113 → 114 | 75 → **82** | 17 → 17 | 0 → 0 | 0 → 0 | 809 → 603 |
| Horda máxima, noche | 97 → 94 | 69 → 72 | 61 → 27 | 1 → 1 | 1 → 0 | 1776 → 1301 |
| Horda, tras el arreglo de las astillas (solo después) | 101 | **82** | 24 | **0** | 0 | 1498 |

**A pantalla completa en el portátil** (3024×1964, 3D a FHD; ventana sin bordes que llena la pantalla, sin robar el foco), 3 pasadas:

| Caso | fps medio | peor 1 % | más lento (ms) | tirones | congelamientos |
|---|---|---|---|---|---|
| Barrio, noche | 116 → 117 | 82 → **90** | 16 → 13 | 0 → 0 | 0 → 0 |
| Campo al este, noche | 118 → 119 | 88 → **93** | 24 → 15 | 0 → 0 | 0 → 0 |
| Horda máxima, noche | 105 → 105 | 77 → **81** | 56 → 23 | 1 → **0** | 1 → **0** |

Y con la máquina casi sola (05:40), en ventana, la rama sola: barrio 84, campo 91, horda 82, ningún tirón. Todo en `_capturas_rendimiento/final_20dic/tablas.md`.

**Resumen:** la meta (peor 1 % > 80 y cero tirones) se cumple a pantalla completa en el portátil en los tres casos medidos, y en ventana en 6 de 8 (+ la horda después del arreglo); se quedan justo debajo la vuelta por el barrio en ventana (79) y la gasolinera (78). Los fps medios casi no cambian (115-120): lo que mejora es que **ya no hay fotogramas lentos**. Los 17 casos completos no se pudieron repetir con la máquina sola (ver dudas).

### Qué hace cada historia (y cuánto ayudó)
Medido prendiendo las mejoras de a una (estado 0 = todas apagadas … 7 = todas), barrio de noche / campo hacia el este de noche / horda; "peor 1 %" en fps y tirones. Tablas completas en `_capturas_rendimiento/historias_20dic/`.

| Estado | barrio | este | horda |
|---|---|---|---|
| 0 · todo apagado | 76 · 0 tirones | 76 · 1 | 75 · 1 |
| 1 · + R-01 cola de trabajo | 76 · 1 | 75 · 0 | 67 · 0 |
| 2 · + R-02 precalentar | 72 · 0 | 75 · 0 | 70 · 0 |
| 3 · + R-03 campo en hilos | 74 · 0 | 74 · 0 | 67 · 0 |
| 4 · + R-04 personajes baratos | 76 · 0 | **82** · 0 | 72 · 0 |
| 5 · + R-05 barrio fundido | 75 · 0 | 81 · 0 | 73 · 1 |
| 6 · + R-06 tope de sombras | 75 · 0 | 78 · 0 | 71 · 1 |
| 7 · + R-07 menos trabajo | **81** · 0 | **85** · 0 | 76 · 0 |
| + R-06 niebla 48 y SSAO bajo | | | **~81** (1 pasada) |

(Entre pasadas iguales el "peor 1 %" se mueve ±3 fps: las diferencias pequeñas entre estados son ruido.)

- **R-00 · Medir bien.** `tools/rendimiento/medir_casos.sh` pasa 17 casos (quieto día/noche, vuelta por el barrio, campo a 22 m/s a los 4 lados, bosque, horda máxima, tormenta, coche con faros en 3.ª y 1.ª persona, a pie en 1.ª persona, zoom máximo, pueblo, gasolinera y granja) 3 veces y saca la tabla (`tabla.py`). "Primera vez" con `FRIO=1` (otra carpeta de datos, la de verdad no se toca). `APAGAR=...` apaga mejoras y `QUITAR=...` efectos para ver cuánto cuesta cada cosa. `fotos_iguales.gd` + `comparar_fotos.py` para comprobar que se ve igual (misma semilla, sin HUD). `humo.gd` y `funciones.gd`: pruebas sin ventana. F3 cuenta tirones. Tabla base con la máquina sola: `_capturas_rendimiento/base_20dic/`.
- **R-01 · Cola de trabajo** (`scripts/reparto.gd`, autoload `Reparto`): lo que se crea o se borra en la partida (parcelas, choques, coches abandonados, infectados del campo, la horda) se reparte con un tope de 2 ms por fotograma, lo cercano primero. Los tirones de los recorridos pasan de 1-3 a **0**.
- **R-02 · Precalentar sombreadores** (`scripts/3d/precalentar.gd`): tras la pantalla de carga sale un "LOADING..." negro un momento (unos 2-3 s más que antes; la primera vez de todas, más) mientras se dibuja delante de la cámara una muestra pequeñita de cada material del mundo, más infectado normal y radiactivo, cada modelo de coche con faros, la lluvia, las chispas, las astillas... El parpadeo rojo de los golpes y las astillas de romper puertas ya no crean un material nuevo cada vez (eso daba el último tirón de la horda).
- **R-03 · Campo en hilos aparte** (`mundo_grande.gd`): el suelo, el agua, las carreteras y el sitio de cada árbol se calculan en otros núcleos del procesador; en el principal solo se enganchan. Todas las rayas de la carretera de una parcela son una sola pieza. Una forma de choque para todos los troncos.
- **R-04 · Personajes baratos** (`scripts/3d/fundir_personaje.gd`): cada infectado y superviviente pasa de ~70 piezas a **13** (una por articulación, con un material compartido que pinta cada trozo de su color). Se ven igual (comparado con fotos).
- **R-05 · Barrio fundido** (`scripts/3d/fundir_barrio.gd`): ~2.300 piezas que no se mueven (suelos, aceras, asfalto, vallas, farolas, barriles...) se juntan en ~135 mallas por trozo de 16 m. Las paredes juntan sus piezas entre sí y siguen bajando cuando tapan; los muebles desmontables también. Lo que tiene comportamiento (puertas, ventanas, muebles que se registran, árboles, lo construido, techos, coches) no se toca.
- **R-06 · Luces y efectos con presupuesto:** como mucho 8 sombras de luces a la vez (las que más se ven, con la misma calidad que antes); niebla con volumen en rejilla de 48 en vez de 64 y SSAO en calidad baja (fotos iguales). Se midió cuánto cuesta cada efecto en la horda: `_capturas_rendimiento/historias_20dic/efectos_horda.md`.
- **R-07 · Menos trabajo por fotograma:** los infectados que pasean a más de 45 m piensan 5 veces por segundo; "lo más cercano para usar con E" se busca 10 veces por segundo (y siempre al pulsar E).
- **R-08 · Pantalla completa:** medido a pantalla completa en el portátil (tabla de arriba: cumple la meta). Ojo: la variable `PANTALLA` de las herramientas chocaba con la del lanzador; ahora es `PANTALLA_COMPLETA=1`. El monitor 5K **no** se midió (es la pantalla de Pablo y una ventana encima le molestaría) ni se activó la interpolación de físicas del motor (ver dudas). Queda `[!]` por eso.
- **R-09 · Que no se vuelva a estropear:** `tools/rendimiento/comprobar.sh` pasa 7 casos exigentes y falla si alguno baja de la meta. Anotado en `CLAUDE.md` (regla 8).

**Probado que sigue andando** (`tools/rendimiento/funciones.gd`, sin ventana): desmontar un mueble, construir y romper una valla, subir y bajar del coche, que la pared que tapa baje, la horda, guardar y cargar (el mueble sigue desmontado). La bici no se probó en automático (sin la intro no hay bici al empezar); el online tampoco (no se puede abrir una partida en red sin otra persona): el aspecto de los infectados sigue saliendo de `semilla_aspecto`, igual en todos los ordenadores (las manchas de sangre salen de 8 plantillas elegidas con esa semilla).

**Dudas para Pablo / Conie**
- **Esta noche otra sesión (Claude Fable, a las 05:16) hizo un commit en esta rama con mis cambios de documentación a medias y la subió a GitHub (`origin/experimento/rendimiento-80`).** Esta sesión no hizo push ni tocó main. Los commits que vinieron después (astillas, herramientas, este diario) están solo en local.
- **Los 17 casos no se repitieron todos con la máquina sola:** desde las 03:00 había varias sesiones abriendo Godot sin parar (capturas de "mundo vivo", de la bici, de pasos y luces) y las medidas salían sucias. Por eso la tabla final es intercalada (antes/después alternados) y con 8 casos. Para la tabla entera: `FRIO=1 tools/rendimiento/medir_casos.sh CARPETA` con el ordenador libre (~90 min), o `tools/rendimiento/comprobar.sh` (8 min).
- **La "primera vez" ya no se puede reproducir del todo:** macOS guarda su propia copia de los sombreadores ya preparados (fuera de la carpeta del juego), así que aunque se vacíe la caché del juego, el Mac ya los tiene. Por eso en la tabla la "primera vez" sale casi igual que la normal, también sin precalentar. Para un jugador nuevo (u otro Mac, o Windows) el precalentado sí cuenta. Si quieres medirlo de verdad, habría que probar en otro ordenador.
- **"proceso ms" en las tablas** es un monitor de Godot que no separa scripts de lo demás (sale más que el propio fotograma): sirve solo para comparar, no como tiempo de scripts.
- **La horda (y poco más) depende de la tarjeta gráfica:** a media resolución va al doble. Si en otros ordenadores va justa, lo que más da es bajar la resolución del 3D (Opciones) o quitar la niebla con volumen o el MSAA. Los tres niveles Baja / Media / Alta del plan **no se hicieron**: hoy "Calidad alta" sí/no sigue igual.
- **Interpolación de físicas:** no se activó la del motor. El juego ya tiene su propio suavizado para Guido, el coche y la bici (`suavizado_visual.gd`, F9); prender la del motor encima lo duplicaría. Los infectados se mueven a 60 por segundo sin suavizar: se podría añadir, pero cuesta procesador.
- **La horda casi nunca sale en una partida normal:** solo sale si hay menos de 30 infectados en total, y el campo ya tiene unos 60 al empezar. No lo toqué (no es de rendimiento), pero puede que sea un fallo.
- Hay una ventana de Godot abierta desde hace horas por otra sesión (`pocalipto-guido-hd`, la vitrina "caminando"): no la cerré (no es mía); gasta un poco.

---

## 19/12/2026 — Plan de rendimiento "80 fps y cero congelamientos" (solo medido y planeado)

Pedido por Pablo: pasar de 80 fps en todos los casos (pantalla completa, FHD) y quitar los congelamientos de cuando aparecen cosas nuevas. Hoy solo se midió y se escribió el plan; **no se cambió nada del juego**. El trabajo queda para la noche, en la rama `experimento/rendimiento-80` (carpeta `pocalipto-rendimiento`).

- **Plan completo:** `PLAN_RENDIMIENTO.md` (medidas, diagnóstico, meta y 10 historias R-00 a R-09, también en `BACKLOG.md`, Fase 7).
- **Herramientas nuevas** en `tools/rendimiento/`: `medir_recorrido.gd` (mueve al jugador a velocidad de coche y cuenta los tirones) y `censo.gd` (cuenta de qué está hecho el mundo y cuánto tarda crear cada cosa). Medidas de hoy en `_capturas_rendimiento/base_19dic/`.
- **Lo más importante que salió:** los congelamientos gordos son sombreadores preparándose la primera vez que algo aparece (el mismo recorrido pasa de 6 tirones a 73 con la caché vacía); hay un tirón fijo cada 64 m en el campo; el barrio son 14.047 piezas sueltas y cada infectado 69.

**Cómo probarlo:** `tools/rendimiento/godot_quieto.sh --disable-vsync --path . -s res://tools/rendimiento/medir_recorrido.gd -- este noche /tmp/medida.json`

**Dudas para Conie / Pablo**
- Las medidas de hoy tienen ruido: había otras sesiones corriendo Godot a la vez. La primera historia de la noche es repetirlas con la máquina sola.
- La meta la puse en "el peor 1 % por encima de 80 fps" (no solo la media) y "ningún fotograma de más de 25 ms". Si queréis otra, se cambia en el plan.
- R-05 (fundir el barrio) es la que más riesgo tiene de romper construir, romper y guardar. Va tarde en el orden a propósito.

---
## 20/12/2026 — Mundo vivo, lote 7: luz, aire e imagen

**Qué cambió:**
- un cielo de verdad (degradé, sol, nubes que pasan, estrellas) en lugar del fondo sepia
- de día, la mitad de bruma y más gris que marrón: se ve mucho más lejos
- rayos de sol en el bosque y niebla baja por la mañana
- polvo flotando a pleno sol y columnas de humo a lo lejos
- telas al viento (banderas rotas en postes, lonas en barricadas, trapos en cercas, tendederos en los campamentos)
- curva de color y viñeta

Código en `scripts/3d/aire.gd` y en tres shaders nuevos (cielo, tela y viñeta). Las reglas están en `_capturas_mundo/lote_7.md`.

**Cómo probarlo:** salir al campo de día y mirar con V (primera persona). En F2 están "Sky", "Air", "Cloth in the wind" y "Final look" para comparar. La niebla de la mañana se ve de 5:00 a 10:00.

**Rendimiento:** no se pudo medir bien porque otras sesiones usaban Godot a la vez; se mide en el cierre.

**Dudas:** los rayos de sol se notan poco; el humo lejano es decorado (no sale de algo que se quema).

---

## 19/12/2026 — Mundo vivo, lote 6: ambientación postapocalíptica

**Qué cambió:** las carreteras ahora tienen postes de luz con cables (algunos torcidos o caídos), farolas y contenedores cerca del barrio, un cartel grande de pueblo, autos oxidados en la cuneta, cercas rotas, carteles torcidos, basura y manchas de aceite. Hay escenas que cuentan algo: un choque, una barricada y campamentos abandonados. La mitad de las cabañas en ruinas ahora son casas de material dañadas. Código nuevo en `scripts/3d/ambiente.gd`; reglas y cifras en `_capturas_mundo/lote_6.md`.
**Cómo probarlo:** salir del barrio por cualquier carretera; F2 → "Post-apocalyptic dressing" para comparar.
**Rendimiento:** sin costo medible.
**Dudas:** faltan los grafitis (no hay texturas CC0 que sirvan).

## 19/12/2026 — Mundo vivo, lote 5: orillas

**Qué cambió:** las orillas de los lagos ya no son cuadraditos: el suelo baja hacia el agua y hace un lomito en el borde, así se ve una curva. Hay barro mojado oscuro junto al agua, nenúfares, basura flotando (bidones, bolsas, neumáticos) y charcos. No toqué `experimento/agua`. Reglas y lo que falta en `_capturas_mundo/lote_5.md`.
**Cómo probarlo:** F2 → "Go to: the nearest lake"; F2 → "Lake shores" para comparar.
**Rendimiento:** sin costo medible.
**Dudas:** unir `experimento/agua` es una tarea aparte (cambia el suelo de antes y choca con el relieve).

## 19/12/2026 — Mundo vivo, lote 4: piedras

**Qué cambió:** rocas de verdad (Quaternius, CC0, pasadas a gris) en tres tamaños, casi siempre en grupos y medio enterradas: afloramientos en los taludes, rocas con musgo en el bosque, cantos en las orillas, grava en los bordes de las carreteras y los senderos, escombros y montones de tierra junto a cabañas en ruinas, coches y el borde del barrio. Las grandes chocan y hacen sombra. Reglas y cifras en `_capturas_mundo/lote_4.md`.
**Cómo probarlo:** F2 → "Rocks" para prender y apagar; ir al secarral o a una loma (F2 → "Go to").
**Rendimiento:** sin costo medible en el campo.
**Dudas:** ver `_capturas_mundo/lote_4.md`.

## 19/12/2026 — Mundo vivo, lote 3: árboles y arbustos

**Qué cambió:** especies de verdad (modelos de Quaternius, CC0) con variantes: pinos, árboles de hoja, abedules, uno otoñal, sauces junto a los lagos, árboles muertos y partidos, jóvenes, troncos caídos y tocones (también donde talas). Bosque con claros. Las copas se mueven con el viento y en el bosque caen hojas. Cerca se ve el modelo y lejos el árbol simple de antes (que también hace las sombras: es lo barato). Reglas de aparición, cifras y dudas en `_capturas_mundo/lote_3.md`.
**Herramienta nueva:** `tools/mundo_vivo/vitrina.gd` (pone en fila todo lo nuevo de un lote y saca la foto `_capturas_mundo/vitrina_<lote>.png`); situación "bosque" en `tools/rendimiento/medir.gd`.
**Cómo probarlo:** F2 → "Go to: the nearest forest"; F2 → "Trees" y "Falling leaves" para comparar con lo de antes. Talar: E junto a un árbol del campo (queda el tocón).
**Rendimiento:** −3 % en el bosque por este lote.
**Dudas:** ver `_capturas_mundo/lote_3.md`.

## 19/12/2026 — Mundo vivo, lotes 1 (cierre) y 2: pasto 3D, plantas y trigo (rama de la sesión de imagen)

Pablo: "sin pasto 3D, sin viento... un plano hecho en 5 minutos". Plan en `MUNDO_VIVO.md`.

**Qué cambió**
- **Cierre del lote 1:** el pasto del suelo ya no es naranja (la textura de Poly Haven era otoñal: se tiñe a verde oliva en `tools/mundo_vivo/preparar_suelo.py`). Construir en una loma: las piezas y la pieza fantasma se apoyan en el suelo (antes quedaban enterradas). Disparar: una loma entre tú y el infectado tapa el tiro (el suelo del campo no tiene choques, se mira su altura). El shader del suelo lee solo las capas que se ven (más barato).
- **Pasto 3D en todo el campo y en el barrio** (`scripts/3d/pasto_vivo.gd`, `shaders/pasto.gdshader`): dos anillos de matas alrededor de Guido (cerca, briznas finas con curva hasta 11 m; lejos, matas más grandes hasta 38 m). Lo dibuja la tarjeta de video: cada mata mira en una textura chica qué hay en su sitio (altura del suelo, cuánto pasto, si está seco, lo alto). Varias alturas y manchas de tono; se mece con el viento global en olas; se aparta y se acuesta alrededor de Guido, los vehículos y la gente. Nada en carreteras, senderos, roca de los taludes ni lagos; poco en bosque y secarral.
- **Campos de cultivo:** trigo abandonado, alto y dorado, en hileras (lo dibuja el mismo sistema del pasto: con modelos eran millones de triángulos).
- **Plantas** (`scripts/3d/flora.gd`, `shaders/planta.gdshader`, reparto en `_crear_plantas` de `mundo_grande.gd`): modelos de Quaternius (CC0) con viento. Bosque: helechos, hongos, plantitas de sombra, violetas. Pradera: manchones de flores (rosas, amarillas, sueltas), tréboles, yuyos, paja; juncos donde es húmedo. Orillas de lago: juncos. Borde de carretera: yuyos y paja entre la grava. Secarral: matas de paja.
- **Herramientas nuevas:** `tools/mundo_vivo/medir_lote.sh` (mide el juego viejo contra el nuevo, alternando), situación "campo" en `tools/rendimiento/medir.gd` (y se puede apagar una mejora: `... campo 0.75 salida.json pasto`), `tools/mundo_vivo/contar.gd` (cuenta lo que hay alrededor), `tools/mundo_vivo/comparar.py` (arma la imagen antes/ahora), `tools/mundo_vivo/bajar_quaternius.py` (baja modelos y escribe sus créditos).

**Rendimiento** (M3 Pro, 1920×1080, mediana de 2 rondas, viejo contra nuevo): barrio de día 121 → 109 fps (−10 %); campo 136 → 110 fps (−20 %). El 1 % de cuadros más lentos casi igual (94 → 93). Todo el costo es el pasto (apagado, el campo da 121 fps); se bajó de 1,3 millones de triángulos a 0,75 con menos briznas y sin calcular pisadas en el anillo lejano.

**Cómo probarlo:** F2 → "LIVING WORLD"; debajo, "3D grass everywhere" y "Plants" por separado. Camina por el pasto (WASD) y mira cómo se aparta; F2 → "Go to: the nearest forest" para ver helechos. Comparación: `_capturas_mundo/comparacion_lotes1y2.jpg`.

**Dudas para Pablo / Conie**
- En el barrio el pasto quedó un poco pajizo porque el suelo nuevo tiene manchas de tierra debajo. ¿Más verde, o así (abandonado) está bien?
- ¿El pasto está muy alto o muy tupido mirando en primera persona? Se cambia en `pasto_vivo.gd` (paso entre matas) y `pasto.gdshader` (escala).
- Para ganar fps se puede achicar el anillo lejano (38 m) o dejar el pasto solo con "calidad alta".
- Sin hacer de este lote: enredaderas y musgo (van con árboles y piedras, lotes 3 y 4) y hojas secas sueltas (el suelo del bosque ya tiene hojas en la textura).
- La bruma sepia que tapa todo a lo lejos es del entorno: se revisa en el lote 7.
## 19/12/2026 — Mundo vivo, lote 10 (sonido): director de tensión (rama `claude/mundo-vivo-sonido-479f87`)

Idea conversada con Pablo: la tensión constante cansa si todo suena tenso siempre; funciona una base inquietante permanente con silencios, sustos falsos y alivio.

**Qué cambió**
- **Director de tensión** (`scripts/audio/director_tension.gd`): mide el peligro (infectados persiguiendo o en alerta cerca, el más cercano, la noche, la salud baja) y mezcla cuatro capas hechas por síntesis (`tools/mundo_vivo/sonido/sintesis.py`): fondo inquietante permanente, inquietud, pulso y persecución.
- **Silencios** (cada 1–3 min de calma, el fondo se va 10–25 s), **sustos falsos** (cada 1,5–4 min de calma, el doble de noche: sube la tensión, a veces un ruidito a la espalda, y no pasa nada) y **alivio** (al escapar: acorde suave, la naturaleza vuelve antes, Guido resopla).
- **Prioridad**: con peligro bajan el ambiente, los bichos, los ruiditos y la música de siempre (que ahora va por su propio bus "Musica").
- El cuerpo de Guido (respiración, latidos) usa el miedo del director.

**Cómo probarlo**
- F2 → "LIVING SOUND" → "Tension director" y "Danger lowers ambience...". F2 → "Test: a false scare now" y cerrar el menú.
- Muestras: `_muestras_sonido/l10_susto_falso_barrio.ogg`, `l10_persecucion.ogg`. Resúmenes de cada lote en `_muestras_sonido/lote_8.md`, `lote_9.md` y `lote_10.md`.

**Dudas / pendiente**
- Sin sliders nuevos en Opciones: el volumen general alcanza por ahora (los buses ya están separados si hace falta).
- Lo de imagen del lote 10 (animales visibles, ajustes de calidad, optimización final) no es de esta sesión.
- Todo medido sin escuchar: puede necesitar ajuste de volúmenes de oído.

## 19/12/2026 — Mundo vivo, lote 9: infectados, suspenso, cuerpo de Guido y pasos (rama `claude/mundo-vivo-sonido-479f87`)

**Qué cambió**
- **Voz de cada infectado** (`scripts/audio/voz_infectado.gd`, se la cuelga `SonidoVivo` a cada uno): suena según lo que hace — quieto (respira y gruñe bajito), deambula (gemidos), alerta (olfatea), te vio (grito, una vez), persigue (gruñidos seguidos), ataca (con cada zarpazo), come (3 de cada 10, cuando se paran), herido (con cada golpe) y muere. Entre 6 y 12 variantes de cada uno. Cada infectado tiene su tono de voz (el radiactivo, más grave). Detrás de una pared se oye apagado. Un sonido importante (grito, muerte) no lo corta uno menor. Sus pasos arrastrados se oyen a menos de 12 m.
- **Ruiditos de suspenso** (`scripts/audio/suspenso.gd`): cada 25–70 s (el doble de seguido de noche), a 8–22 m y a la espalda: ramita y hojas en el campo y el bosque; lata, botella, vidrio, puerta, chapa y madera en el barrio; madera y puerta dentro de casa; muy de vez en cuando una radio con estática. Dentro de casa con lluvia, una gotera que no para. No suenan si te están persiguiendo.
- **Cuerpo de Guido** (`scripts/audio/cuerpo_guido.gd`): respiración agitada (corriendo, cansado o con miedo), jadeo al pararse después de correr, latidos con miedo o poca salud (de 70 a 140 por minuto) y un resoplido de alivio cuando pasa un buen susto.
- **Pasos según el suelo**: pasto, tierra, grava, arena, piedra (carretera, barrio, búnker), madera (bajo techo), barro (con lluvia) y agua (orilla del lago). `jugador_3d.gd` los usa en vez de los pasos de antes si el interruptor está encendido.
- Sonidos nuevos: 60 grabaciones CC0 de infectados, suspenso, respiración y pasos + síntesis de ramita, botella y latido.

**Cómo probarlo**
- F2 → "LIVING SOUND" → interruptores "Infected voices", "Suspense noises", "Guido's body", "Footsteps by ground". F2 → "Test: a suspense noise behind you now".
- Acercarse a un infectado de noche (se oyen los pasos antes de verlo), dejar que te vea (grito, latidos, respiración) y escaparse (alivio).
- Muestra: `_muestras_sonido/l9_infectado_bosque_noche.ogg`. Sin ventana: `escuchar.gd -- bosque 22 18 archivo.wav peligro`.

**Dudas / pendiente**
- Los infectados no tienen un estado "comer" de verdad: algunos mastican cuando se paran a descansar. Si más adelante comen cadáveres, se engancha ahí.
- Los ruiditos de suspenso usan grabaciones viejas de la biblioteca (madera, puertas, metal, vidrio, estática) y síntesis; los de la bajada nueva quedaron sin autor anotado y no se usan.

## 19/12/2026 — Mundo vivo, lote 8: sonido estéreo y fauna (rama `claude/mundo-vivo-sonido-479f87`)

Pablo: que el lugar se sienta vivo y con tensión a través del sonido, en estéreo de verdad (una mosca que pasa de un oído al otro, pájaros, grillos...).

**Qué cambió**
- **Oídos en Guido**: antes se oía desde la cámara (alta y lejos en la vista de arriba). Ahora los oídos están en la cabeza de Guido mirando hacia donde mira la cámara: lo que está a su izquierda en pantalla suena por el oído izquierdo. Se separó más la izquierda de la derecha (Godot la trae a medias).
- **Autoload `SonidoVivo`** (`scripts/audio/sonido_vivo.gd`): interruptores, 6 buses de sonido (Ambiente, Bichos, Zombis, Pasos, Cuerpo, Tension), el banco de sonidos (`assets/audio/mundo/`) y los emisores con posición: cada sonido varía un poco de tono y volumen, y si hay una pared en medio se oye apagado.
- **Fauna** (`scripts/audio/fauna.gd`): pájaros que cantan en árboles alrededor y **salen volando si te acercas** (desde más lejos si corres o vas en vehículo, casi nada si vas agachado); cuervos (más en el secarral), lechuza de noche, un perro muy lejos al atardecer y de noche; coros de grillos (noche), chicharras (mediodía de calor) y ranas (noche cerca de un lago o con lluvia): si te acercas a uno, se calla un rato; enjambre de moscas en los infectados muertos.
- **Mosquito y mosca alrededor de la cabeza**: llegan, dan vueltas de un oído al otro (sin ritmo fijo, a veces cambian de sentido) y se van. Mosca de día (a veces se posa y se calla), mosquito al atardecer, de noche o cerca del agua.
- **Ambiente por zona** (`scripts/audio/ambiente_vivo.gd`): fondos estéreo que se mezclan según bioma (mira cinco puntos alrededor para pasar suave de una zona a otra), hora y clima: viento (sigue las ráfagas del viento global), campo, bosque, noche, barrio vacío, lluvia, tormenta e interior. Dentro de una casa lo de fuera se oye apagado.
- **Eco por lugar**: rebote corto dentro de casa, seco entre las casas del barrio, cola larga en el bosque y casi nada en campo abierto.
- **Los bichos se callan con peligro**: con infectados en alerta cerca (investigando o persiguiendo), en ~2 s se callan pájaros, grillos y fondos de naturaleza; tardan ~10 s en volver a fiarse. A veces los pájaros salen volando: es un aviso.
- Sonidos: 43 grabaciones CC0 de Freesound (lista con autor y enlace en `assets/audio/mundo/CREDITOS_SONIDO_VIVO.md`) + 2 fondos sintetizados (interior y barrio). Mono los que suenan en un punto, estéreo los fondos; WAV si duran ≤ 1,5 s, OGG si son más largos. Pesan 4,5 MB.
- Herramientas (`tools/mundo_vivo/sonido/`): `bajar.py` (busca y baja de Freesound solo CC0), `armar.py` (recorta, pasa a mono, normaliza, cruza las puntas de los bucles y guarda; anota créditos), `sintesis.py` y `escuchar.gd` (corre la partida sin ventana en un sitio y hora, dice qué suena y graba lo que sale por los altavoces).

**Cómo probarlo**
- Con auriculares. F2 → "LIVING SOUND" enciende y apaga todo; debajo, un interruptor por mejora. F2 → "Test: a mosquito around your head now" y cerrar el menú.
- F2 → "Go to: the nearest forest" de día (pájaros: acercate corriendo para que salgan volando) y de noche (grillos, lechuza). Cerca de un lago de noche: ranas.
- Muestras para escuchar sin jugar (fuera de git): `_muestras_sonido/l8_mosquito_bosque_noche.ogg`, `l8_bosque_manana.ogg`, `l8_barrio_noche_lluvia.ogg`.
- Sin ventana: `godot --headless --path . -s res://tools/mundo_vivo/sonido/escuchar.gd -- bosque 21 15 _muestras_sonido/prueba.wav mosquito` (pruebas: mosquito, mosca, lluvia, tormenta, peligro).

**Dudas / pendiente**
- La bajada de Freesound se cortó a mitad (la paró Pablo). Quedaron bajados bichos, pájaros e infectados; los de suspenso se bajaron pero sin índice (no hay autor ni enlace), así que **no se usan**. Cuerpo, pasos y ambientes nuevos no se bajaron: para el lote 9 se usa lo que ya había en la biblioteca y síntesis. Si se quiere completar: `python3 tools/mundo_vivo/sonido/bajar.py vivo_suspenso vivo_cuerpo vivo_pasos vivo_ambiente`.
- `armar.py` necesita `soundfile` para escribir OGG (`pip install --user soundfile`): el ffmpeg de Homebrew no trae libvorbis.
- No se pudo escuchar (sin altavoces en la sesión): los volúmenes están puestos midiendo, pueden necesitar ajuste de oído. El fondo de bosque es un bucle de 24 s: si se nota la repetición, se alarga.
- Los animales todavía no se ven (eso es del lote 10).

## 19/12/2026 — Mundo vivo, lote 1: relieve, suelo y carreteras (rama `experimento/mundo-vivo`)

Pablo: "se ve como un plano hecho en 5 minutos... sin deformación de terreno". Plan completo en `MUNDO_VIVO.md` (10 lotes).

**Qué cambió**
- **Relieve** (`scripts/3d/relieve.gd`): el campo tiene lomas de hasta unos 10 m, ondulación y taludes. El barrio, la fábrica, los demás lugares y los lagos siguen llanos. Jugador, infectados, supervivientes, coche y bici van pegados al suelo, y los vehículos se inclinan con la pendiente.
- **Suelo** (`shaders/suelo.gdshader`): mezcla 8 texturas de Poly Haven (pasto, pasto seco, tierra, bosque, arena, secarral, grava y roca) según bioma, humedad y pendiente, con senderos de tierra que serpentean.
- **Carreteras** (`shaders/carretera.gdshader`): siguen el relieve, con cunetas, bordes rotos, parches y rayas gastadas.
- **Viento global** (autoload `MundoVivo`): dirección, fuerza y ráfagas listas para que las usen pasto y árboles (lote 2 y 3).
- El juego suelta el ratón si su ventana no está adelante (`scripts/raton_fp.gd`).

**Cómo probarlo:** F2 → "LIVING WORLD" enciende y apaga todo; debajo, un interruptor por mejora. F2 → "Go to: the nearest forest / scrubland" para ver el relieve. Comparación en `_capturas_mundo/comparacion_lote1.jpg`.

**Pendiente del lote 1 / dudas**
- No se midió el rendimiento todavía (falta la ronda de optimización).
- El pasto quedó amarillento: se ajusta en el lote 2 junto con el pasto 3D.
- Construir en una loma: las piezas se ponen a altura 0 (quedan enterradas). Disparar a un infectado que está más alto o más bajo: sin revisar.
- Los lagos siguen con esquinas cuadradas hasta unir la rama `experimento/agua` (lote 5).

## 2026-12-19 — Arreglo: la silueta de Guido se veía a través de él mismo
- **Qué pasaba:** la silueta (para ver a Guido detrás de árboles) se dibujaba también cuando lo que lo tapaba era su propia cabeza, sus brazos o la bici. Parecía que la cámara lo atravesaba.
- **Qué cambió:** `corte_camara.gd` (shader de la silueta) ahora mira dónde está lo que tapa: si está dentro de un cilindro alrededor de Guido (0,6 m a pie, 1,3 m en bici o coche), es él mismo y no se dibuja. `mundo_3d.gd` le pasa la posición y el ancho cada fotograma.
- **Cómo probarlo:** andar en bici y a pie; Guido ya no debería verse "transparente". Detrás de un árbol, el contorno sigue apareciendo. Se apaga en F2 → "Guido's silhouette".

## 19/12/2026 — P3-68 Ciclista vivo: el cuerpo se mueve al manejar y doblar la bici

Pablo: "la bicicleta está muy bien, pero el cuerpo no se mueve cuando manejo o doblo".

**Qué pasaba:** medido montado en la bici, solo se movían las piernas (pedaleo). El tronco, los brazos y la cabeza estaban clavados siempre en la misma postura: al doblar, el muñeco entero se inclinaba con la bici como una estatua.

**Qué hay ahora** (`postura_bici` en `scripts/3d/jugador_3d.gd`):
- **Brazos con el manillar:** al doblar a la izquierda, el puño izquierdo viene hacia el cuerpo (codo más doblado) y el brazo derecho se estira; al revés a la derecha. Al pedalear fuerte tiran del manillar a tirones.
- **Tronco:** se echa más sobre el manillar cuanto más rápido vas; se balancea de lado a lado con cada pedalada (mucho más sin batería, cuando pedaleas tú solo); en la curva se mete un poco más que la bici y gira hacia donde doblas; al frenar se echa atrás.
- **Cabeza:** mira hacia donde doblas y se queda más derecha que el cuerpo (los ojos buscan el horizonte).
- **Cadera:** sube y baja un poco con cada pedalada. Tras un golpe, el cuerpo se tambalea con la bici.
- **Parado:** pone el pie izquierdo en el suelo y se endereza.
- Las piernas ya no van con retraso respecto a los pedales.
- Interruptor nuevo en F9: "Rider body". Apagado, queda la postura de antes para comparar.

**Cómo probarlo**
- F9 → "Bike: put one next to you", E para subir. W para pedalear, A/D para doblar, S para frenar, y suelta todo para que se pare y ponga el pie.
- Prueba F9 → "Bike: empty the battery" y pedalea: se balancea mucho más.
- Capturas: `tools/pruebas_fisica/godot_quieto.sh --path . -s res://tools/pruebas_fisica/captura_ciclista.gd` (salen en `_capturas_fisica/ciclista_*.png`). Medición sin ventana: `tools/pruebas_fisica/medir_cuerpo_bici.gd`.

**Dudas para Conie / Pablo**
- ¿El balanceo al pedalear sin batería es demasiado? Se puede bajar (el número `0.07` de `tronco_z` en `postura_bici`).
- El pie al suelo es el izquierdo, y sin "cinemática inversa": puede quedar un poco en el aire según el terreno. Decime si se nota.

---

## 19/12/2026 — P3-67 Física nueva, segunda vuelta: temblor, sonidos reales, subir y bajar (rama `experimento/fisicas`)

Pablo probó la física nueva y pidió: "el personaje va vibrando todo el tiempo", "los sonidos son malos (busca cómo lo hace Freedom Fleet)", "contra un árbol suena a caño metálico", "al bajarme de la bici frena de golpe", "animaciones de entrar y salir del auto y la bici", "distinto con batería y pedaleando solo", "falta sonido de choques y derrapes". El motor del coche le gustó: no se tocó.

**1. El personaje vibraba (y no era la física nueva)**
- Medido: la pantalla del Mac dibuja 120 cuadros por segundo y la física del juego va a 60. El personaje avanzaba 12 cm en un cuadro y 0 en el siguiente, mientras la cámara se movía pareja: eso es la vibración. Pasaba igual con la física vieja.
- Arreglo (`scripts/3d/suavizado_visual.gd`): entre dos pasos de física, el muñeco, el coche y la bici se DIBUJAN en el punto intermedio (la física de choques no cambia). La cámara sigue al dibujo. Medido después: 3,7 cm en cada cuadro, todos iguales.
- Interruptor nuevo en F9: "Suavizado del movimiento".

**2. Sonidos reales (como Freedom Fleet)**
- Freedom Fleet baja grabaciones reales de Freesound con licencia CC0 (dominio público). Mismo método aquí: `tools/sonidos_fisica/bajar_freesound.py` las baja y `tools/sonidos_fisica/sonidos_reales.py` las recorta (golpes en su parte más fuerte, bucles en la parte más pareja y sin costura).
- 36 sonidos nuevos: cadena, rueda libre (tic-tic), ruedas y motor eléctrico de la bici, frenazo, caídas de la bici; choques del coche de leve a fuerte, roce de chapa contra la pared, derrape, ruedas; puertas del coche; golpe de madera y hojas del árbol; golpe contra pared, contra personas; caídas del cuerpo y ropa al rodar; pasos con botas sobre piedra.
- Cada choque suena según CONTRA QUÉ pegas: árbol = madera sorda + hojas (sin metal, y sin chispas); pared = golpe seco + la chapa según lo fuerte; persona = golpe de cuerpo; otro coche = chapa.
- Bici con batería: zumba el motor y la cadena casi no se oye. Sin batería (pedaleas tú solo): la cadena suena fuerte y a tirones con cada pedalada. Al soltar los pedales: tic-tic de la rueda libre. Al clavar el freno: derrape de goma.
- Créditos: `assets/audio/sfx/CREDITOS_SONIDOS_FISICA.md` (y una línea en `CREDITOS.md`).

**3. Subir y bajar con animación** (`scripts/3d/subir_bajar.gd`, interruptor "Subir y bajar" en F9)
- Subir al coche: vas a la puerta del conductor, se abre, te sientas (el coche se hunde hacia tu lado) y se cierra.
- Subir a la bici: te acercas, la levantas si estaba tirada, pasas la pierna con un saltito y la bici se mece.
- Bajar en marcha (E): primero frena solo, firme pero sin clavarlo (de 59 km/h a parado en 1,75 s; la bici de 26 km/h en 1,25 s), y después te bajas (sales agachado del coche y te pones de pie; de la bici, le pones la pata).
- E otra vez mientras frena (si va a más de 11 km/h): te TIRAS en marcha, sales rodando por el suelo (1 o 2 vueltas según la velocidad) y duele un poco si ibas a más de 22 km/h. El coche sigue solo hasta pararse; la bici cae de lado y se arrastra.

**Cómo probarlo** (carpeta `pocalipto-fisicas`)
- Anda y corre: ya no debería vibrar. F9 → "Suavizado" apagado para ver la diferencia.
- Sube a un coche (E), acelera (W), E para bajar (frena y baja), y otra vez: W y E E rápido (te tiras).
- Choca contra un árbol y contra una pared: suenan distinto.
- Bici: F9 → "Bici: poner una al lado" (aparece delante, con batería). Pedalea; luego F9 → "Bici: vaciar la batería" y pedalea solo para oír la diferencia.
- Pruebas automáticas: `POCALIPTO_SIN_INTRO=1 godot --headless --path . -s res://tools/pruebas_fisica/prueba_subir_bajar.gd` y `prueba_temblor_pantalla.gd` (con ventana, `godot_quieto.sh`).

**Dudas para Conie / Pablo**
- ¿E dos veces para tirarse en marcha está bien, o preferís otra tecla (por ejemplo, mantener E)?
- Tirarse a más de 22 km/h quita un poco de salud: ¿se queda?
- Los sonidos los elegí por puntuación de Freesound y análisis, pero no los escuché: decime cuál no te gusta y lo cambio (están todos en la lista de `sonidos_reales.py`).

---

## 19/12/2026 — P3-66 Física nueva: coches, bici, jugador, objetos y "sensación" (rama `experimento/fisicas`)

Pedido por Pablo: "todo se siente muy lineal, con colisiones muy malas... que las cosas tengan más inercia y que todo tenga feedback de sonido y visual, más sutil".

**Cómo era antes (y sigue disponible con U para comparar)**
- El coche y la bici iban "sobre raíles": una sola velocidad siempre hacia el morro, así que nunca derrapaban ni se iban de lado. Giraban igual de rápido a 15 km/h que a 50.
- Aceleración y frenada en línea recta; la altura clavada a 0; sin suspensión.
- Al tocar cualquier cosa la velocidad se multiplicaba por 0,4 (y varias veces en el mismo fotograma): rozar una pared en ángulo te dejaba clavado.
- Nada del mundo se movía. No había ningún efecto de sonido (solo música y el Geiger).
- La bici se inclinaba HACIA FUERA de la curva (el signo estaba al revés).

**Qué hay ahora** (basado en técnicas públicas: ArcadeCarPhysics de Sergey Makeev, "Car Physics for Games" de Marco Monster, la receta de coche de KidsCanCode, el amortiguado de Rory Driscoll y el temblor por "trauma" de Squirrel Eiserloh)
- **Coche:** la velocidad se separa en "adelante" y "de lado", y las ruedas matan lo de lado con un agarre. Con **Espacio (freno de mano)** el agarre baja y el culo se suelta: derrapas. Tras un frenazo fuerte agarra algo menos un momento. Gira con el "modelo de bicicleta" (más despacio cuanto más rápido vas, y si te pasas de curva, subvira). Motor con curva de fuerza y 4 marchas (se nota un tirón al cambiar), rozamiento del aire y de rodadura: al soltar el acelerador sigue rodando. La carrocería cabecea al acelerar y frenar y se balancea en las curvas con un muelle (se pasa un poco y vuelve). En primera persona la cámara va con la carrocería.
- **Choques del coche:** rebota un poco según el ángulo, se desliza a lo largo de la pared, el golpe de lado lo hace girar, y el daño depende solo de la velocidad CONTRA la pared (rozar ya no destroza el coche). Contra otro coche, se empujan según lo que pesa cada uno. Los infectados salen despedidos y casi no te frenan.
- **Bici:** el mismo modelo de giro. Se inclina hacia dentro de la curva con el ángulo de verdad (al 70 %, para que no quede exagerado), con un pequeño contramanillar al empezar a girar. Pedaladas a empujones, rueda por inercia y se tambalea tras un golpe. En primera persona la cabeza acompaña la inclinación (a medias) y sube y baja con cada pedalada.
- **Jugador:** tarda un poco en arrancar (0,4 s hasta su velocidad) y en frenar (0,2 s), en vez de ser instantáneo. Corriendo cuesta más cambiar de dirección. El cuerpo se inclina al arrancar, frenar y girar. Al dar la vuelta en seco levanta polvo.
- **Objetos que se empujan:** barriles y montones de neumáticos se mueven, ruedan y se vuelcan con el coche, la bici o empujándolos andando. Si apagas la mejora se vuelven a quedar quietos.
- **Cámara:** tiembla con los golpes (más cuanto más fuerte), hay una micro-pausa de centésimas en los choques gordos, se abre un poco con la velocidad y en el coche y la bici mira algo por delante de hacia dónde vas.
- **Efectos:** chispas al chocar o rozar con la chapa, polvo al derrapar y marcas de frenada en el suelo que se borran solas en 40 s.
- **Sonidos (todos nuevos, sintetizados por nosotros con numpy, sin grabaciones de nadie):** motor de gasolina que sube de tono con las revoluciones y las marchas (y silbido en el eléctrico), ruido de ruedas, chirrido al derrapar, viento a toda velocidad, golpes de chapa, golpe seco contra infectados, barril, neumáticos, rueda libre y cadena de la bici, y pasos (más fuertes corriendo, casi nada agachado). Se regeneran con `python3 tools/sonidos_fisica/generar.py`.

**Cómo probarlo**
- **U:** cambia entre física NUEVA y VIEJA (todas las mejoras a la vez). Sale un aviso en pantalla.
- **F9** (o F2, º): menú de desarrollo, con una línea por mejora (auto, bici, jugador, objetos, cámara, sonido, efectos) para encenderlas y apagarlas por separado. En el mismo menú, "Ir a: un coche".
- En el coche: W/S, A/D y **Espacio = freno de mano** (derrape). Choca contra una pared de frente y luego rozándola en ángulo, con U encendido y apagado.
- Prueba automática (sin ventana, imprime los números de las dos físicas):
  `POCALIPTO_SIN_INTRO=1 godot --headless --path . -s res://tools/pruebas_fisica/prueba_coche.gd`
- Capturas: `tools/pruebas_fisica/godot_quieto.sh --path . -s res://tools/pruebas_fisica/captura.gd` (se guardan en `_capturas_fisica/`).

**Números medidos (prueba automática, Compacto de 1993)**
- Rozar una pared a 62° a 43 km/h: antes el coche se quedaba clavado (0,3 km/h); ahora sigue deslizando a ~19 km/h y se endereza junto a la pared.
- Freno de mano en curva: hasta 5,6 m/s de deslizamiento lateral (antes, 0: era imposible derrapar).
- Choque de frente a 45 km/h: rebota hacia atrás ~6 km/h (antes se paraba en seco).
- Soltar el acelerador: de 45 a 32 km/h en 2 s (rueda por inercia).
- Bici en curva a 28 km/h: se inclina ~24° hacia dentro (antes 9° hacia fuera).
- Jugador: 95 % de su velocidad en 0,4 s (antes 0,1 s).

**Dudas para Conie / Pablo**
- ¿El freno de mano en Espacio está bien, o preferís otra tecla? (Espacio dentro del coche no hacía nada).
- ¿El coche derrapa lo justo o queréis más (o menos)? Se ajusta con `AGARRE` y `AGARRE_DERRAPE` en `scripts/3d/vehiculo_3d.gd`.
- La física nueva está ENCENDIDA por defecto en esta rama. Si os gusta, al pasarla a `main` se puede quitar la vieja.
- Las marcas de frenada flotan 6 cm sobre el suelo (para quedar por encima de las aceras; el suelo no tiene choque para medir su altura). Desde la cámara del juego no se nota.

---

## 19/12/2026 — P3-63 y P3-64 Cámara fases 2 y 3: ocultar con estilo y cámara según el contexto

Seguimos con la cámara (pedido por Pablo, a continuación de P3-62). Todo se puede apagar y encender en el menú de depuración (F2 o º), debajo de "Cámara nueva".

**Fase 2 · Ocultar con estilo** (`scripts/3d/corte_camara.gd`)
- **Círculo transparente:** los árboles, arbustos y rocas que quedan entre la cámara y Guido se deshacen en puntitos (tramado) en un círculo a su alrededor. Lo de fuera del círculo se ve entero. Antes, en el bosque, Guido desaparecía debajo de las copas.
- **Tejados que se desvanecen:** al entrar en una casa (barrio, pueblo, tienda, fábrica) el tejado se vuelve transparente en un cuarto de segundo, en vez de desaparecer de golpe. Al salir, aparece igual.
- **Silueta:** si algo tapa a Guido (un coche, una pared alta, un edificio), se ve su silueta dorada a través.

**Fase 3 · Cámara según el contexto** (`scripts/3d/camara_3d.gd`)
- **Dentro de casa** la cámara se acerca (al 80 %): se ven mejor los muebles.
- **Con infectados persiguiéndote** (a menos de 10 m) se aleja hasta un 20 % y se desplaza un poco hacia ellos para que entren en pantalla.
- **Al pulsar V** la cámara viaja en casi medio segundo de arriba a los ojos de Guido (y al revés), en vez de cortar.
- Todo cambia despacio (0,7 s) para que no se note el salto.

**Cómo probarlo:** entra en el bosque (F2 → "Ir a: el bosque más cercano") y camina entre los árboles. Entra y sal de tu casa. Deja que te persiga un infectado. Pulsa V varias veces. En F2 apaga cada cosa para comparar.

**Dudas para Conie:**
- ¿El color de la silueta (dorado) gusta? Está en `COLOR_SILUETA` en `corte_camara.gd`. El tamaño del círculo, en `RADIO_CORTE`.
- Las paredes de las casas siguen bajándose como antes (no usan el círculo). Lo dejé así porque funciona bien; el círculo para paredes, coches y edificios grandes queda en P3-65.
- Al entrar o salir del búnker la cámara sigue cortando de golpe (si viajara, atravesaría el suelo). También en P3-65.

---

## 19/12/2026 — P3-62 Cámara de arriba más natural (fase 1)

Pedido por Pablo: "la cámara hoy está durísima con el personaje; que se sienta más un juego AAA".

**El problema:** la cámara se pegaba al jugador con una mezcla simple y siempre se quedaba *detrás*: corriendo, el jugador iba 1,3 m por delante del centro, así que se veía más lo que dejabas atrás que lo que venía. Además copiaba cada pasito y cada frenazo.

**Lo nuevo** (todo en `scripts/3d/camara_3d.gd`, con los números arriba para afinarlos a mano):
- **Mirar adelante:** la cámara se adelanta hacia donde vas: ~1,6 m andando, ~2,6 m corriendo, hasta 6 m en coche o bici. Parado, mira un poquito hacia donde mira Guido.
- **Muelle:** arranca y frena con suavidad (como SmoothDamp), sin tirones. Al parar se asienta en ~1 s.
- **Zona muerta:** los pasitos de menos de 35 cm no mueven la cámara.
- **Temblor:** recibir un golpe, disparar o dar un puñetazo que acierta la sacuden un momento (más cuanto más fuerte). En primera persona solo se ladea un poco (moverla marea).
- **Al correr** se aleja un 7 %, y el zoom de la rueda entra suave.
- Lo de primera persona, coche, bici y modo libre sigue igual.

**Menú de depuración (F2 o º):** "Cámara nueva: SÍ/no" para comparar con la de antes, y debajo un interruptor por cada mejora (zona muerta, mirar adelante, muelle, temblor, alejar al correr) y "Probar el temblor".

**Cómo probarlo:** sal a la carretera y corre con Shift + WASD: la cámara se adelanta. Abre F2 y apaga "Cámara nueva" para notar la diferencia. Deja que te pegue un infectado o dispara con K para ver el temblor.

**Dudas para Conie:**
- ¿Gusta la cantidad de adelanto y de temblor? Se cambian en las constantes de `camara_3d.gd` (`TIEMPO_ADELANTO`, `TEMBLOR_METROS`, `TEMBLOR_GRADOS`).
- Los juegos grandes dejan apagar el temblor en las opciones (hay gente a la que marea). ¿Lo ponemos en el menú de opciones?
- Siguientes fases en el BACKLOG: P3-63 (ocultar con estilo lo que tapa) y P3-64 (cámara según el contexto).
## 19/12/2026 — P6-05 Selector de resolución (lista desplegable)

Pedido por Pablo: "quiero una selección de resolución en las settings… fijate que ande y no tome la del Mac".

- **Options → Resolution** ahora es una **lista desplegable**: Native (monitor), 3840×2160 (4K), 2560×1440 (QHD), **1920×1080 (FHD, de fábrica)**, 1600×900, 1366×768 y 1280×720. Se abre con Intro o con un clic; con izquierda/derecha (o A/D) se cambia sin abrirla.
- A su derecha se ve **"now 1920×1080"**: el tamaño al que se está dibujando el 3D de verdad, en píxeles reales (no los "puntos" del Mac).
- Se guarda por su altura (así, si un día se añaden más resoluciones, no se descoloca lo guardado).
- **Comprobado** con `tools/rendimiento/probar_resolucion.gd`, que pasa por todas en ventana y en pantalla completa. En la pantalla del portátil (Retina, 3024×1898 en pantalla completa) con FHD el 3D se dibuja a 1721×1080: 1080 líneas de verdad; es más estrecho porque esa pantalla no es 16:9. En un monitor 16:9 (como el 5K) sale 1920×1080 exacto. Si eliges una más grande que la pantalla (4K en el portátil), se usa la de la pantalla.

**Cómo probarlo:** Options → Resolution, y F3 en la partida para ver fps y tamaño.

---

## 19/12/2026 — P6-04 Rendimiento: resolución de verdad y 60 fps (rama `rendimiento`)

Pedido por Pablo: "el juego me anda muy mal, posiblemente tome la resolución de mi monitor… así ponga FHD, sea realmente FHD… llegar a 60 fps".

**El problema:** no había ajuste de resolución. En un monitor 5K a pantalla completa el juego dibujaba el 3D a **5120×2880** (14,7 millones de píxeles por cuadro, 7 veces FHD). En un Mac con pantalla Retina pasa algo parecido.

**Antes y después** (Mac M3 Pro, misma escena, pruebas alternadas antes/después para que el ruido de la máquina afecte igual; mediana de 2-3 rondas):

| Situación | Antes (5K, lo que pasaba) | Después (FHD de fábrica) |
|---|---|---|
| Noche, calle con farola | 14 fps (peor 1 %: 13) | **106 fps** (peor 1 %: 80) |
| Día | 15 fps (peor 1 %: 14) | **116 fps** (peor 1 %: 89) |

Por partes, a FHD (solo las mejoras, sin contar la resolución): noche 84 → 106 fps, día 91 → 115 fps. Y si se elige "Nativa" en un 5K: 11-14 → 18-20 fps (sigue sin dar para jugar a 5K nativo: para eso está FHD/QHD).

Capturas antes/después (se ve igual): `_capturas_rendimiento/`.

**Qué cambió**
- **Opciones → Resolución** (nueva): Nativa, 2560×1440, **1920×1080 (de fábrica)**, 1600×900, 1280×720. El mundo 3D se dibuja a esa altura de verdad y se amplía con **FSR** (queda nítido); el menú y los textos siguen a la resolución del monitor (son baratos). Funciona igual en ventana y en pantalla completa, y se recalcula si cambias el tamaño de la ventana. Está en `scripts/ajustes.gd`.
- **Contador de fps:** Opciones → "Mostrar FPS", o **F3** en cualquier momento. Enseña también a qué resolución se está dibujando el 3D.
- La ventana ya no se abre diminuta en pantallas Retina: ocupa ~80 % de la pantalla.
- **Mejoras de rendimiento** (todas se pueden apagar en **F2**, sección "Rendimiento", para comparar):
  - Suavizado de bordes MSAA 2x en vez de 4x (+18 fps a FHD de noche; casi no se nota con FSR).
  - Sin luz rebotada (SSIL): poco visible y de lo más caro. Las sombras suaves de las esquinas (SSAO) siguen.
  - Farolas, lámparas, hogueras y faros: su sombra se apaga a ~22 m de la cámara y la luz a ~40 m (se desvanecen suave).
  - Las farolas de día quedan apagadas del todo (antes seguían calculando sombras con la luz a cero).
  - La cámara no dibuja lo que la niebla ya tapa (el plano lejano sigue a la densidad de la niebla).
  - Los tejados "tapan" (oclusión): lo que está dentro de una casa con el tejado puesto no se dibuja.
  - Sombra de la luna en 2 trozos en vez de 4.
- **Herramientas para medir** (`tools/rendimiento/`): `medir.gd` mide fps en una escena fija (noche/día), `medir_todo.sh` mide varias, `comparar.sh` compara dos copias del juego alternando las pruebas. Abren la ventana sin quitar el foco (`godot_quieto.sh`).

**Cómo probarlo**
- Options → Resolution (el juego ahora está en inglés): mueve el deslizador y mira el contador (F3).
- En la partida: F2 → baja hasta "Rendimiento" y prende/apaga cada mejora con E mirando los fps.
- Medir: `tools/rendimiento/medir_todo.sh /tmp/medidas ajustes`

**Dudas para Conie / Pablo**
- ¿Os parece bien FHD como resolución de fábrica? En un portátil Windows flojo quizá convenga 1600×900; en un PC potente se puede subir a QHD.
- La luz rebotada (SSIL) se ha quitado por defecto. Si se echa de menos, se puede volver a poner en F2 y medir.
- El trabajo de luces de la rama `experimento/iluminacion-noche` quedó guardado en esa rama (commit "WIP") sin mezclar aquí: cuando se junte, conviene volver a medir, porque añade niebla en los conos de luz.

---

## 2026-12-19 · P3-61 La cámara ya no gira con el volante
- **Qué pasaba:** al conducir en primera persona, al girar el volante (A / D) la mirada también se iba hacia ese lado, como si giraras la cabeza.
- **Qué cambió:** la mirada queda fija al frente del coche. Al pulsar A o D solo giran el volante y las manos; la vista solo cambia cuando el coche de verdad gira al avanzar. Lo mismo en la bici: gira el manillar, no la mirada.
- Archivo: `scripts/3d/mundo_3d.gd` (`_colocar_camara` y `_camara_bici`).
- Instalables de Mac, Windows y Linux rehechos con este cambio.
- **Cómo probarlo:** subir a un coche (E), pulsar V y girar con A / D estando parado: la vista no se mueve.

---

## 2026-12-19 · P3-60 Ver fuera al conducir en primera persona
- **Qué pasaba:** al conducir en primera persona (tecla V dentro del coche) el parabrisas era casi negro: era el mismo cristal oscuro que se ve desde fuera, y no se veía la calle.
- **Qué cambió:** al ponerte al volante en primera persona, los cristales se vuelven casi transparentes, con un tinte muy leve. Si el coche está muy golpeado, se ven algo rajados pero se sigue viendo fuera. Desde fuera y en la vista de arriba los cristales siguen oscuros como antes.
- Los faros alumbran más lejos (26 metros en vez de 16) y un poco más abiertos, para ver la carretera de noche.
- Archivos: `scripts/3d/vehiculo_3d.gd` (`vista_interior()`) y `scripts/3d/mundo_3d.gd` (la llama al subir, bajar y cambiar de vista).
- **Cómo probarlo:** subir a un coche (E), pulsar V y conducir. Probar también de noche.
- **Probado:** Godot 4.7.2 con capturas de día y de noche desde el asiento. La prueba de la pala sigue bien.

---

## 2026-12-19 · P3-58 Jugar online con un código (fase 1)
- **Qué cambió:** en el menú principal hay un botón nuevo, **Play online**. Una persona elige **Host a new game** (o **Host my saved game**), crea su personaje y entra. Arriba aparece el código para pasar a los demás (por ejemplo `60N00-J4R38`); también sale en el menú de pausa (Esc).
- Las otras personas (hasta 4) pulsan **Play online**, escriben el código, pulsan **Join**, crean su personaje y entran en el mismo barrio.
- Todos ven a los demás con el personaje que crearon y su nombre encima. Comparten los mismos infectados (los golpes de cualquiera cuentan), la misma hora, el mismo tiempo (lluvia, niebla...), lo que se construye o se quita, las puertas, los objetos del suelo y los muebles ya registrados. Cada uno tiene su propia mochila.
- En online no se acaba la partida al caer: te levantas a los 8 segundos con media vida. La pausa no para el juego (los demás siguen). Solo quien monta la partida puede guardar, dormir y acelerar el tiempo.
- **Todavía no en online (fase 2, P3-59):** supervivientes, grupos rivales, refugios, búnker, coches y bici, almacén compartido y huerto (se puede construir pero lo plantado no se comparte).
- **Importante:** funciona en la **misma red** (mismo Wi-Fi o router). Por internet solo si quien monta abre el puerto **24680** (UDP) en su router. La primera vez el Mac o Windows puede preguntar si dejas que Pocalipto reciba conexiones: hay que decir que sí. Todos deben tener el mismo instalable.
- Archivos nuevos: `scripts/red.gd` (la conexión, autoload `Red`), `scripts/3d/jugador_remoto.gd` (los otros jugadores) y `scripts/menus/ventana_online.gd` (la ventana). Se tocaron el mundo, los infectados, objetos, muebles, puertas, construcción, reloj, pausa y menú.
- Juntado con el huerto (P4-01) de la otra sesión sin pisar nada.
- **Cómo probarlo:** abrir el juego en dos ordenadores de la misma casa. En uno, Play online → Host a new game. En el otro, Play online → escribir el código → Join.
- **Probado:** Godot 4.7.2, dos copias del juego a la vez en el mismo ordenador: el invitado entra en el mismo mapa, ve al anfitrión moverse, recibe los golpes de un infectado, mata un infectado del anfitrión, y los dos ven el muro y la valla que construye el otro. También probé caer y levantarse, el código y la ventana con un código mal escrito. Las pruebas de siempre (continuar partida, pala, ratón) siguen bien.

---

## 2026-12-19 · P4-01 Huerto: plantar, regar y cosechar
- **Qué cambió:** hay una pieza nueva para construir, el **huerto** ("Vegetable patch"): un bancal de tablas lleno de tierra.
  - **Construirlo:** tecla **B**, cambia de pieza con **Q** hasta "Vegetable patch" y ponlo fuera (no dentro del búnker). Cuesta **2 madera y 4 clavos** y hace falta llevar la **pala** (se cava 3 segundos).
  - **Plantar:** **E** en el huerto con **semillas** ("Seeds", objeto nuevo) en la mochila. Gasta 1 sobre.
  - **Regar:** **E** otra vez: gasta **1 agua**. Si **llueve** y el huerto no tiene techo encima, se riega solo. La tierra mojada se ve más oscura.
  - **Crecer:** cada medianoche, si se regó ese día, crece un día. Con **3 días regados** salen tomates rojos y aparece el aviso "Your vegetables are ready to harvest!". Dormir en la cama también cuenta.
  - **Cosechar:** **E** cuando tiene tomates: te da **3 a 5 verduras** ("Vegetables", objeto nuevo: se comen en el inventario y quitan hambre y un poco de sed) y te devuelve **1 o 2 sobres de semillas**, para volver a plantar.
  - **Si se olvida regar:** las plantas se ponen amarillas y, con **3 días seguidos sin agua**, se secan y se pierden.
  - Lo que hay plantado se **guarda** con la partida.
- **Dónde salen semillas:** en armarios y cajoneras (a veces), **6 sobres en la casa de la granja** (también en partidas de antes) y los supervivientes las tienen para **intercambiar**. Las verduras también se pueden regalar o cambiar.
- **Arreglo de paso:** al dormir en la cama no se avisaba de que empezaba un día nuevo (por eso el huerto no habría crecido); ahora sí.
- **Para cambiar números:** al principio de `scripts/3d/construccion_3d.gd` (`DIAS_COSECHA`, `DIAS_SECA`, `COSECHA`, `SEMILLAS_VUELTA`, `LLUVIA_RIEGA`). El coste está en `datos/construcciones.gd` ("huerto") y lo que quitan las verduras en `datos/objetos.gd` ("g").
- **Archivos:** cambiados `scripts/3d/construccion_3d.gd` (dibujo y lógica del huerto), `scripts/3d/mundo_3d.gd` (medianoche, guardar, semillas de la granja, dormir), `datos/objetos.gd`, `datos/construcciones.gd`, `datos/muebles.gd`, `scripts/3d/conversacion.gd`. Iconos nuevos: `assets/objetos/semillas.png` y `verduras.png` (hechos por nosotros, pixel art).
- **Cómo probarlo rápido:**
  1. ▶ y pulsa **F2** (menú de depuración) → materiales infinitos / todos los objetos (así tienes pala, semillas y agua).
  2. Sal a la calle, **B**, **Q** hasta "Vegetable patch", ponlo y espera a que cave.
  3. **E** para plantar, **E** para regar.
  4. Mantén **T** (tiempo rápido) hasta pasar la medianoche y riega otra vez cada día (o duerme en una cama de campaña). Al tercer día, **E** para cosechar.
- **Probado:** Godot 4.7.2; prueba automática: sin semillas no planta, planta, riega gastando agua, crece a medianoche y al dormir, se cosecha, se seca sin agua, la lluvia lo riega, y se guarda en la partida. Captura de 4 huertos en las 4 fases (brotes → matas → matas grandes → con tomates) y del inventario con los iconos nuevos.
- **Dudas para Conie:**
  - ¿Te parecen bien **3 días** para cosechar, o lo prefieres más lento (más realista) o más rápido?
  - Ahora todo da "verduras" (tomates). Si quieres, más adelante puede haber **varios cultivos** (patatas, zanahorias, maíz...) con semillas distintas y días distintos.
  - ¿Quieres que los **aliados** que vigilan la base rieguen y cosechen el huerto (y guarden las verduras en el almacén)?

---

## 2026-12-18 · P3-57 Crear tu personaje
- **Qué cambió:** al pulsar **New game** sale la pantalla **"Create your survivor"** antes de empezar. A la izquierda se ve tu personaje en 3D dando vueltas (se puede girar arrastrando con el ratón); a la derecha eliges:
  - **Name** (nombre), **Body** (hombre o mujer), **Build** (delgado, normal o fuerte), **Height** (bajo, normal o alto).
  - **Skin tone** (7 tonos), **Hairstyle** (rizos, corto, rapado, calvo, melena, coleta, moño), **Hair colour** (9 colores).
  - **Facial hair** (nada, bigote, barba, perilla; con cuerpo de mujer se desactiva), **Glasses** (gafas sí/no).
  - **Shirt** (9 colores), **Shirt print** (el dibujo de la camiseta sí/no), **Shorts** (7) y **Shoes** (6).
  - Botones **Back**, **Randomize** (todo al azar) y **Start**.
- Empieza con Guido tal cual, y recuerda lo último que elegiste para la siguiente partida.
- Tu personaje sale igual en el juego, en el retrato del inventario (que ahora se llama "LOLA'S BACKPACK", con tu nombre) y en **primera persona**: las manos y brazos tienen tu color de piel y la camiseta de tirantes tu color de camiseta. Si eres alto o bajo, la cámara de primera persona sube o baja un poco.
- Se guarda en la partida: al continuar, tu personaje sigue igual. Las partidas de antes siguen con Guido.
- **Controles:** W/S cambia de fila, A/D cambia la opción, R al azar, Intro empieza, Esc vuelve. Con el ratón, clic en ◀ ▶ o en los colores. Con el mando: cruceta o stick, ✕ empezar, □ al azar, ○ volver.
- **Para añadir colores u opciones:** `datos/personaje.gd` (listas de colores en #rrggbb y las opciones de cada fila).
- **Archivos:** nuevos `scripts/menus/crear_personaje.gd` y `datos/personaje.gd`; cambiados `guido_caricatura.gd` (complexión y altura), `jugador_3d.gd`, `retrato_personaje.gd`, `ventana_inventario.gd`, `mundo_3d.gd` (guardar, cámara, brazos en primera persona), `guido_tinta_fp.gd`, `ajustes.gd`, `menu_principal.gd`.
- **Instalables:** rehechos (Mac, Windows y Linux).
- **Probado:** Godot 4.7.2; prueba automática desde el menú: se abre la pantalla, se crea una mujer alta y fuerte con coleta roja, piel oscura y camiseta azul, se empieza la partida y sale igual en el juego. Capturas de la pantalla de creación, del personaje en el barrio y de los brazos en primera persona. Pruebas de continuar partida, pala y ratón sin errores.

---

## 2026-12-18 · Tráiler del juego (vídeo)
- **Qué hay:** `_promo/Pocalipto_trailer.mp4`, un tráiler horizontal (1280×720, 42 s) con imágenes reales del juego grabadas en Godot y la música del menú ("Amanece el óxido").
- **Escenas:** título → explorar el barrio al atardecer con infectados detrás → Marta te saluda con la mano → conversación e intercambio (retrato y barra de confianza) → pelea con una aliada contra un monstruo radiactivo → robar el baúl de Elena (¡LADRÓN!) → construir un recinto y que salga el techo solo → primera persona dentro de una casa → la noche en la calle con linterna y la horda → cartel final.
- Los títulos de cada escena van en inglés con la fuente de los menús (Russo One); el logo, en Bungee.
- **Cómo se hizo:** un guion de prueba (fuera del proyecto) mueve al personaje y monta cada escena; Godot graba los fotogramas y FFmpeg los junta con los títulos y la música.

---

## 2026-12-18 · Instalable para Linux
- **Qué cambió:** en `_instalables/` está ahora también **`Pocalipto-Linux.tar.gz`** (Linux de 64 bits, x86_64), con un LEEME con los pasos. El juego va dentro de un solo archivo, `Pocalipto.x86_64`.
- En `export_presets.cfg` he añadido el preset **"Linux"** (junto a macOS y Windows), por si quieres exportarlo tú desde Godot (Proyecto → Exportar).
- **Probado:** como el ordenador donde pruebo es Linux, he abierto el juego exportado de verdad: arranca y enseña el menú principal sin errores.

---

## 2026-12-18 · P3-56 Juego en inglés, tipografías, zombis nuevos y personajes más vivos
- **Todo el juego en inglés:** HUD, inventario, mapa, menús, opciones, mensajes, conversaciones, radio, móvil, tutorial, carteles, objetos y piezas. Los **comentarios del código siguen en castellano** (para ti). Por dentro, las fases del día y el clima siguen llamándose "Noche", "Lluvia"... y solo se traducen al enseñarlos.
  - Las **partidas guardadas** de antes siguen valiendo: los objetos de la mochila se pasan solos a sus nombres nuevos ("Madera" → "Wood"...).
- **Tipografías** (Google Fonts, licencia OFL, apuntadas en CREDITOS.md):
  - Logo POCALIPTO: **Bungee** · Menús (principal, pausa, opciones): **Russo One** · HUD, inventario, conversaciones y almacén: **VT323** (es la fuente por defecto, en `assets/tema.tres`) · Pantalla de carga ("LOADING..."): **Press Start 2P**.
  - Como VT323 es más fina, los textos del HUD son un poco más grandes.
  - No hay pantalla de selección de personaje todavía: cuando la haya, usará Russo One.
- **Zombis con la misma forma que los personajes:** ahora se hacen con el mismo muñeco que Guido (`guido_caricatura.gd`): hombres y mujeres, con peinados distintos, piel verdosa, ojos que brillan sin pupila, boca abierta y manchas de sangre. El monstruo radiactivo es igual pero más grande, con bultos verdes y ojos verdes.
- **Conversaciones con más cosas que hacer:**
  - **"Let's trade."**: intercambio. Cada persona tiene unas cosas para cambiar (nuevas cada día) y te pide algo tuyo a cambio. Cuanto más se fía de ti, mejor precio. Clavos, madera y trapos se cambian en lotes.
  - **"Here, take this."**: regalar comida, agua, vendas, botiquín o pastillas. Sube la confianza (menos si regalas mucho el mismo día) y las vendas y el botiquín le curan.
  - **"Could you spare something?"**: si se fía mucho de ti (60), te da algo una vez al día.
  - Con un aliado: **"Build defenses around here."** (se queda vigilando y se pone a arreglar y poner pinchos) y también regalar e intercambiar. Se mantiene **"How's the base?"** (de la otra sesión, PS-05).
- **Personajes más vivos:** te miran (giran la cabeza hacia ti), te saludan con la mano cuando llegas (según cuánto se fían), cruzan los brazos si están enfadados o no se fían, mueven las manos y asienten mientras hablan, dan saltitos de alegría cuando les ayudas y levantan las manos si les amenazas. Lo que dicen sale también en un **bocadillo encima de la cabeza**.
- **Ventana de conversación más clara:** su **retrato** (la cara en 3D), el nombre, una **barra de confianza** (roja si no se fía, verde si confía) con el número, su carácter y salud, cuánta confianza falta para que se venga contigo, y respuestas numeradas (1-9).
- **Arreglo:** si te pillan robando dentro de un refugio cerrado, el dueño ya no se queda atascado al otro lado de la pared: te pega igual.
- **Unido con PS-05:** otra sesión había añadido el almacén de la base mientras yo trabajaba; he juntado los dos cambios (sin perder nada) y he traducido también sus textos.
- **Archivos:** nuevos `assets/tema.tres` y 4 fuentes en `assets/fuentes/`; muchos scripts cambiados (textos). Los más importantes: `conversacion.gd`, `ventana_dialogo.gd`, `superviviente_3d.gd`, `enemigo_3d.gd`, `estilo_menu.gd`, `menu_principal.gd`, `mochila.gd`.
- **Instalables:** rehechos en `_instalables/`.
- **Probado:** Godot 4.7.2; pruebas automáticas de la conversación (intercambio, regalos, favor, aliarse, construir), refugio, búnker, modo libre, pala y continuar partida. Capturas del menú, el HUD, la ventana de conversación y los zombis.
- **Nota:** la primera vez que abras el proyecto en Godot puede salir un aviso rojo de `tema.tres` (las fuentes nuevas aún no estaban importadas). Desaparece al momento; si no, cierra y vuelve a abrir Godot.

---

## 2026-12-18 · PS-05 La base como centro: almacén, camas y defensas
- **Qué cambió:** la base (el sitio donde dejas a un aliado con "Quédate aquí vigilando") ahora funciona como su casa.
  - **Caja de almacén (pieza nueva, B):** un arcón de tablas con flejes de hierro. Cuesta 6 madera, 6 clavos y 1 chatarra. Con **E** se abre la ventana del almacén: a la izquierda tu mochila y a la derecha lo que hay guardado.
  - **El almacén es compartido:** todas tus cajas de almacén abren lo mismo (si pones dos, no duplican nada). Si los infectados rompen la caja, lo de dentro no se pierde: vuelve a salir cuando pongas otra.
  - **Los aliados lo usan:** cada mañana, un aliado que vigila la base coge **1 lata y 1 agua** del almacén. Si no hay, pasa hambre: se fía menos de ti y se queda más débil. Además deja lo que ha encontrado rebuscando (madera, clavos, trapos, chatarra y, a veces, una lata o agua). Al abrir el almacén ves las últimas novedades ("Marta ha guardado: 2 madera...").
  - **Camas:** de noche, el aliado se acuesta en una cama de campaña libre de la base (cada uno la suya) y se cura. Si llegan infectados, se levanta de un salto ("¡Arriba! ¡Infectados!") y pelea. Sin cama libre, pasa la noche de guardia.
  - **Defensas:** al anochecer, antes de acostarse, cierra las puertas de tablas o blindadas de la base y enciende las lámparas de obra (una vez por noche; si tú las cambias, no insiste). De día sigue arreglando lo roto y poniendo pinchos (eso ya lo hacía).
  - **Conversación:** con un aliado que vigila hay una respuesta nueva, **"¿Cómo va la base?"**: te dice cuánta comida y agua queda, si tiene cama y cómo están las defensas.
  - El plano "Búnker grande" (modo libre) trae ahora dos cajas de almacén en la sala del almacén.
  - Se guarda en la partida: lo que hay en el almacén, las novedades y el día en que cada aliado comió por última vez.
- **Archivos:** nuevo `scripts/ventana_almacen.gd`; cambiados `superviviente_3d.gd` (rutina de la mañana, camas, puertas y lámparas), `mundo_3d.gd` (almacén compartido y guardar/cargar), `construccion_3d.gd` (dibujo del arcón y E), `conversacion.gd`, `datos/construcciones.gd`, `datos/planos.gd`.
- **Para cambiar cosas fáciles:** en `superviviente_3d.gd`, `RADIO_BASE` (los metros alrededor del sitio que vigila que cuentan como "base") y `APORTES` (lo que traen y cuánto).
- **Cómo probarlo:**
  1. ▶, habla con alguien (E) hasta que se venga contigo y dile **"Quédate aquí vigilando"**.
  2. Cerca de él, pulsa **B**, cambia de pieza con **Q** hasta "Caja de almacén" y ponla. Pon también una "Cama de campaña" (F2 → materiales infinitos si te faltan).
  3. **E** en la caja: **W/S** eligen, **A/D** cambian entre mochila y almacén, **E** pasa uno, **R** pasa todos, **Esc** cierra. Con el mando: cruceta, ✕ uno, □ todos, ○ cerrar. Con el ratón: clic pasa uno, clic derecho todos.
  4. Pulsa **T** (tiempo rápido) hasta la noche: verás cómo cierra la puerta, enciende la lámpara y se acuesta. A la mañana siguiente, abre el almacén y mira las novedades.
- **Instalables:** no los he rehecho esta vez (los de `_instalables/` son de la tarea anterior).
- **Probado:** Godot 4.7.2 sin errores nuevos. Prueba automática: guardar y sacar del almacén, el aliado desayuna y deja cosas, sin comida se fía menos, al anochecer cierra la puerta y enciende la lámpara, se acuesta en la cama, se levanta al llegar un infectado, y guardar/cargar mantiene el almacén y el aliado. Capturas de la ventana del almacén y del aliado durmiendo junto al arcón.
- **Dudas para Conie:**
  - ¿Quieres que cada caja de almacén tenga lo suyo (por ejemplo, una en la base y otra en el búnker) en vez de ser un almacén compartido?
  - ¿Te parece bien 1 lata y 1 agua al día por aliado, o lo quieres más fácil o más difícil?
  - La cama de campaña es corta para lo grandes que son los personajes: el aliado duerme con las rodillas dobladas. Si quieres, hago una cama más larga.
  - La copia que usé para probar está en `_a_borrar/copia_prueba_ps05.tgz` (se puede borrar).

## 2026-12-18 · P3-55 Techo automático al cerrar un recinto
- **Qué cambió:** cuando cierras un recinto con paredes (muros de tablas, muros de chapa, puertas, hormigón; también apoyándote en la pared de una casa), aparece solo un techo encima.
  - **De tablones** si la mayoría de las paredes son de madera; **de chapa** si son de chapa (o hormigón). Por dentro tiene vigas.
  - Sale un aviso: "¡Recinto cerrado! Se ha puesto un techo de...".
  - Si quitas una pared (o la rompen los infectados), el recinto se abre y el techo desaparece. Si la vuelves a poner, vuelve.
  - Funciona como los tejados de las casas: desde arriba se esconde cuando entras, y dentro estás a cubierto de la lluvia ácida.
  - Las vallas no cuentan (son bajas). Recintos de más de 20 × 20 casillas no se techan.
  - Los refugios de Elena y Paco ahora tienen esquinas; cuando los terminan, les sale el techo.
- **Muros y puertas más altos:** muro de tablas, muro de chapa y puerta de tablas pasan a medir 2,6 m (antes 1,8–2 m, más bajos que los personajes). El techo va a esa altura.
- **Cómo sabe si está cerrado:** cada pared es una línea por el centro de su casilla (recta o en L). Divide el suelo en cuadraditos de medio metro y "rellena" desde dentro; si no se escapa, está cerrado. No se guarda: al cargar la partida se vuelve a calcular con las paredes.
- **Archivos:** nuevo `scripts/3d/techo_obra.gd`; cambiados `mundo_3d.gd` (avisar_techos, máscara de la lluvia), `construccion_3d.gd` (estirar el dibujo con `alto_dibujo`), `datos/construcciones.gd`, `modo_construccion.gd`, `modo_libre.gd`, `refugio_3d.gd`.
- **Instalables:** rehechos.
- **Probado:** Godot 4.7.2; prueba automática: techo de madera al cerrar un recinto de muros, de chapa en otro de chapa, a cubierto dentro, desaparece al quitar una pared, el refugio terminado se techa, guardar sin errores. Capturas desde arriba y en primera persona. Pruebas de búnker, modo libre y continuar partida sin errores.

---

## 2026-12-18 · P3-54 Construir paredes juntas y esquinas en L
- **El problema:** en el modo construcción normal (B), la pieza iba siempre en la casilla de delante del personaje. Para poner una pared al lado de otra había que girarse y moverse justo una casilla, y al andar de lado el personaje se giraba. Además, las paredes iban en el centro de la casilla, así que dos paredes en ángulo nunca se tocaban: no se podía cerrar una esquina.
- **Qué cambió:**
  - **Apuntar con el ratón:** en la vista de arriba, la pieza va en la casilla que señalas con el ratón, hasta 4,5 m de ti. En primera persona, donde miras. Con el mando (o sin tocar el ratón) sigue siendo la casilla de delante.
  - **Paredes que se unen solas:** si al lado ya hay una pared, la nueva se pone en su misma dirección. Si hay una a un lado y otra delante o detrás, se pone **en forma de L** y cierra la esquina. También se une a las paredes de las casas.
  - **Girar con R:** vallas, muros de tablas y muros de chapa tienen 7 formas: automática → recta ─ → recta │ → esquinas └ ┌ ┐ ┘. El panel de abajo dice cuál está elegida. Las demás piezas giran como antes.
  - Las esquinas se guardan en la partida (y las partidas antiguas se cargan bien).
- **Archivos:** `modo_construccion.gd`, `construccion_3d.gd` (variable `esquina` y `dibujar_forma`), `mundo_3d.gd` (`crear_construccion` y guardar/cargar), `datos/construcciones.gd` (`"esquina": true` en valla, muro y chapa; se puede poner en otras piezas de pared).
- **Instalables:** rehechos con este cambio.
- **Probado:** Godot 4.7.2; prueba automática de las 7 formas y de que se unen solas (esquina automática al tener una pared a un lado y otra detrás); captura de un recinto cerrado con muros, chapa, puerta y vallas en L; pruebas de búnker, modo libre y pala sin errores.

---

## 2026-12-17 · P3-53 Casas a escala: techos altos y puertas más grandes
- **El problema:** los personajes estilo Guido miden unos 2,1 m (por la cabeza grande), pero las casas eran de antes: paredes y techo a 1,8 m y puertas de 1,68 m. Por eso parecían gigantes. Además, en primera persona la cámara iba a 1,45 m, más baja que los ojos de Guido (1,79 m), y los demás se veían enormes.
- **Qué cambió:**
  - Paredes y techos de las casas: de 1,8 m a **3 m** (también las casas del pueblo, la granja y la gasolinera).
  - Puertas: de 1,68 m a **2,4 m** (con un trozo de pared encima hasta el techo).
  - Ventanas: más altas (de 0,95 m a 2,3 m).
  - Las lámparas cuelgan del techo nuevo y alumbran un poco más lejos.
  - En primera persona la cámara va a **1,75 m**, a la altura de los ojos.
- **Archivos:** `mundo_3d.gd` (`ALTO_PARED`, `ALTURA_OJOS`), `puerta_3d.gd`, `techo_3d.gd`, `ventana_3d.gd`, `lugar_3d.gd` (`ALTO_CASA`), `luz_habitacion.gd`. Si quieres los techos aún más altos, cambia `ALTO_PARED` en `mundo_3d.gd` y `ALTO` en `techo_3d.gd` y `ventana_3d.gd` (los tres iguales) y `ALTO_CASA` en `lugar_3d.gd`.
- **Instalables:** rehechos con este cambio en `_instalables/`.
- **Probado:** Godot 4.7.2; capturas en primera persona dentro de casa (Marta junto a una puerta) y desde arriba; pruebas de continuar partida y de mirar con el ratón sin errores.

---

## 2026-12-17 · P3-52 HUD minimalista e instalables para compartir
- **Qué cambió (HUD):** fuera la barra de metal oxidado y los marcos naranjas. Ahora todo es sencillo: cápsulas oscuras medio transparentes, sin bordes.
  - Abajo: salud, hambre, sed y energía en una fila, cada una con su icono pequeño, una línea fina de color y el número. Si una baja del 20 % parpadea en rojo.
  - La mochila (izquierda) y lo que llevas en las manos (derecha) en cápsulas iguales, con iconos más pequeños.
  - Minimapa: sin el aro de brújula; un círculo con un aro fino blanco y una "N" arriba. Algo más pequeño (160 px).
  - Reloj y medidor de radiación: mismo estilo (el medidor solo saca borde verde cuando hay peligro).
  - Mapa (J): panel oscuro en vez del papel viejo, colores apagados, nombres en blanco y tu flecha blanca.
- **Archivos:** `scripts/barras.gd` (reescrito, ya no usa `assets/hud/barra.png`), `hud.gd`, `minimapa.gd`, `geiger.gd`, `ventana_mapa.gd`. Las imágenes viejas (`barra.png`, `minimapa_marco.png`, `mapa_papel.jpg`) siguen en su sitio por si quieres volver atrás.
- **Instalables:** en la carpeta `_instalables/` están `Pocalipto-Mac.zip` (Mac con chip Apple o Intel) y `Pocalipto-Windows.zip` (Windows 64 bits), cada uno con un LEEME con los pasos. No están firmados, así que la primera vez hay que darle permiso (lo explica el LEEME). `_instalables/` está en `.gitignore` (pesan demasiado para GitHub).
- Para exportar tú misma: en `project.godot` activé "Import ETC2 ASTC" (hace falta para Mac con chip Apple) y en `export_presets.cfg` añadí el preset de Windows. En Godot: Proyecto → Exportar.
- **Probado:** Godot 4.7.2; capturas del HUD nuevo y del mapa revisadas; las dos exportaciones arrancan el juego sin errores.

---

## 2026-12-17 · P3-51 Supervivientes con su propio refugio (y se les puede robar)
- **Qué cambió:**
  - **Personas como Guido:** los supervivientes ya no usan el muñeco antiguo; se hacen con el mismo estilo caricatura que Guido. Las **mujeres tienen cuerpo de mujer** (más estrechas, pecho, labios, pestañas, pendientes) y los **hombres de hombre** (bigote, barba o perilla). Cada uno tiene su peinado: Marta coleta, Tomás calvo con barba, Lucía melena, Ruiz rapado con perilla.
  - **Dos personas nuevas con refugio propio en el campo:** **Elena** (carpintera, desconfiada; caseta de tablas) y **Paco** (amable; caseta de chapa). Están lejos del barrio (400–850 m), en sitios distintos cada partida.
  - **Ellos construyen:** el refugio empieza a medio hacer. De día, cada hora y cuarto (del juego), el dueño va hasta el sitio, da martillazos y pone la pieza siguiente (paredes, puerta, cama, mesa, hoguera, vallas o pinchos) hasta terminarlo.
  - **Robar:** dentro hay un **baúl** con provisiones (latas, agua, vendas, clavos...); cada mañana mete algo nuevo. **E: robar del baúl.** Si el dueño está cerca y te ve (16 m; dormido, solo si estás pegado), grita "¡LADRÓN!", se enfada, se fía mucho menos de ti y te persigue dándote golpes un rato. Si no te ve, al volver se da cuenta y se fía un poco menos. Desmontar sus paredes con B también cuenta como robar (el panel lo avisa).
  - **Los aliados construyen:** si un aliado está vigilando (orden "vigila aquí"), cada poco arregla lo que esté roto cerca y pone hasta 4 trampas de pinchos al día alrededor. No gasta tus materiales.
  - Al llegar a un refugio sale el rótulo "EL REFUGIO DE ELENA"; desde entonces aparece en el minimapa (cuadradito verde) y en el mapa (J).
  - Se guarda en la partida: lo construido, el baúl y si el dueño está enfadado contigo.
- **Archivos:** nuevos `scripts/3d/refugio_3d.gd` y `scripts/3d/baul_refugio.gd`; cambiados `superviviente_3d.gd`, `guido_caricatura.gd`, `datos/supervivientes.gd`, `mundo_3d.gd`, `modo_construccion.gd`, `minimapa.gd`, `ventana_mapa.gd`, `menu_depuracion.gd`.
- **Para cambiar cosas fáciles:** en `refugio_3d.gd`, `MINUTOS_POR_PIEZA` (lo rápido que construyen), `VE_A` (a cuántos metros te pillan robando), `PLANOS` (cómo es cada caseta) y `PROVISIONES` (lo que guardan). Para añadir más gente con refugio, copia una persona en `datos/supervivientes.gd` con `"refugio": true`.
- **Cómo probarlo:** ▶, F2 (depuración) → "Ir a: refugio de Elena". Espera a que aparezca, entra por la puerta y pulsa E en el baúl delante de ella.
- **Probado:** Godot 4.7.2 sin errores. Pruebas automáticas: se crean los 2 refugios, aparece la dueña, construye una pieza, robar delante de ella la enfada y te persigue, robar sin que te vea baja su confianza al volver, desmontar una pared cuenta como robo, y guardar/cargar mantiene todo. Capturas revisadas de las casetas y de las personas.

---

## 17/12/2026 — P3-50 La viñeta de la fábrica, entera y en inglés · trackpad en primera persona

Pedido por Conie: "cuando llego a la fábrica muestra las viñetas una a una y en castellano; tiene que mostrar todas a la vez estilo cómic y en inglés", y "¿el trackpad del Mac funciona?".
- **Viñeta de la fábrica:** ahora sale la página entera de golpe, como un cómic de verdad. Las viñetas van apareciendo muy seguido con un pequeño salto y se quedan todas a la vista. E / Intro: seguir (o se cierra sola a los 11 s). Esc: saltar.
- **En inglés:** los bocadillos son los originales ("FINALLY... A SHELTER! THANK GOD!" y "WHAT THE HELL IS GOING ON?!"). Se mantienen los cambios de antes: sin el logo ni el personaje de la camiseta, y con el dibujo del juego estampado. Script para rehacerla: _referencias/editar_vineta_en.py.
- **Trackpad del Mac en primera persona:** mover un dedo mira igual que el ratón. Ahora además deslizar con dos dedos también mira, y ya no hace falta que la ventana del juego tenga el foco para atrapar el ratón (fallaba al jugar dentro del editor de Godot).

Probado: la viñeta (todas las viñetas a la vez, el juego en pausa mientras), el menú y la partida.
- Corrección (avisado por Conie: "le falta una viñeta al final"): la última viñeta tardaba 1,4 s en salir y, si pulsabas E antes, la página se cerraba sin verla. Ahora salen todas en menos de 1 s, y si pulsas E antes de tiempo primero aparecen todas de golpe; con el segundo E se cierra.

---

## 17/12/2026 — P3-49 Mirar libre con el ratón en primera persona

Pedido por Conie: "en primera persona poder mirar arriba y abajo con el ratón, libre".
- En primera persona, a pie, el ratón mueve la mirada: a los lados (gira al personaje) y arriba y abajo (hasta 80°). Las manos, la linterna y lo que lleves siguen a la mirada.
- El ratón queda atrapado en la ventana y no se ve. Se suelta solo al abrir cualquier ventana o menú (Esc/pausa, inventario, mapa, conversación, viñeta, depuración, modo obra), en la bici o el coche, al morir o al volver a la vista de arriba.
- Con el ratón, W / S andan hacia delante y atrás y A / D andan de lado (antes giraban). Sin ratón atrapado (por ejemplo con el mando) A / D siguen girando como antes.
- Nuevo: scripts/raton_fp.gd (sensibilidad y ángulo máximo arriba del todo, fáciles de cambiar).

Probado: mirar arriba y abajo, andar de lado, que se suelte con el inventario abierto, y las pruebas de antes (pala, modo obra, menú).

---

## 17/12/2026 — PS-04 Grupos rivales con territorio, que asaltan tu base

Hay dos bandas de supervivientes que se han quedado con un trozo del mapa (los datos están en `datos/grupos_rivales.gd`, fácil de cambiar o de añadir más):
- **Los Cuervos**, a 1 km al **norte** del barrio (Ruiz ya lo decía: "Los Cuervos se están quedando con las calles del norte"). Ropa negra, pañuelo rojo y bate. Son 9.
- **Los Carroñeros**, a 1,3 km al **sureste**. Chaqueta verde oliva, pañuelo amarillo y barra de hierro. Son 7.

**Su territorio** (un círculo de unos 70 m)
- En el centro, su **campamento**: hoguera (se ve de noche), tres tiendas de campaña, empalizada de estacas con huecos para pasar, estandarte con su bandera, barriles, neumáticos, cajas y un cartel de "NO PASAR".
- **Dos cajas con su botín** (E: registrar): comida, agua, vendas, clavos, a veces un botiquín.
- **Banderas de su color** marcan el borde del territorio.
- La primera vez que entras sale el rótulo "TERRITORIO DE LOS CUERVOS" y queda marcado en el **mapa (J)** con un círculo de su color, y en el **minimapa** se ve el borde.

**Cómo se portan**
1. Al entrar te sale un aviso abajo: "Entras en el territorio de...".
2. Los guardias (salen 3 o 4 cuando te acercas) te miran con un **"!" amarillo** y te gritan que te vayas.
3. Tienes **7 segundos** para salir. Si te quedas (o si le pegas a uno), **todo el grupo va a por ti** ("!" rojo). La segunda vez que te pillan tienen menos paciencia.
4. Si te alejas bastante, se calman y vuelven al campamento.
- Son más rápidos que un infectado y ven de más lejos. Aguantan 110 (Cuervos) o 100 (Carroñeros) y pegan 11 o 9.
- Al morir **sueltan lo que llevan** (latas, clavos, chatarra, vendas...).
- Tus aliados no atacan a los guardias que solo vigilan, pero sí te defienden cuando el grupo va a por ti.
- En el minimapa los rivales salen en **naranja** (los infectados, en rojo).

**Asaltos a tu base**
- Desde el **día 3** (Cuervos, cada 3 días) y el **día 5** (Carroñeros, cada 4 días), **de día** y a una hora al azar, mandan a 3 o más a por tu casa. Sale un rótulo: "¡LOS CUERVOS ATACAN TU BASE! Vienen 3 desde el norte".
- Entran por el lado del barrio que da a su campamento y van hacia tu casa **rompiendo barricadas, puertas y ventanas**, como la horda. Pelean contigo y con tus aliados (si tienes uno vigilando, te avisa: "¡Nos atacan los cuervos!").
- Si llegan y pasan un rato sin que nadie les plante cara, se retiran.

**Acabar con un grupo:** cada miembro que matas (guardias o asaltantes) es uno menos. Cuando quedan 3 o menos te avisa. Si los matas a todos sale "HAS ACABADO CON LOS CUERVOS": las banderas se caen, la hoguera se apaga y ya no vuelven a atacarte.

Se guarda en la partida: cuántos quedan de cada grupo, cuándo fue el último asalto y si los has derrotado.

**Cómo probarlo:**
1. Partida nueva. Pulsa **F2** (o º) para el menú de depuración.
2. "**Ir a: territorio de Los Cuervos**" te deja justo en el borde. Camina hacia el campamento (WASD): verás el aviso, los "!" amarillos y, si no te vas, te atacarán. F para pegar, K para disparar.
3. "**Que Los Cuervos asalten tu base**": vuelve a casa ("Ir a: tu casa") y espera unos segundos a que lleguen.
4. J para ver el territorio en el mapa.

Probado en Godot 4.7.2 (en una copia): el juego carga sin errores nuevos; los guardias avisan y luego atacan; al matarlos sueltan cosas y baja el número; se calman al irte; el asalto llega a la casa; se retiran si nadie pelea; guardar y cargar; y derrotar a un grupo entero. Fotos del campamento de día y de noche y de los guardias de cerca.

**Arreglo:** el archivo `datos/construcciones.gd` empezaba con una letra de más ("fextends") y el juego no arrancaba. Mientras yo trabajaba vi que ya lo habías corregido tú en tu último cambio (el de Guido), así que no he tocado nada ahí. Mis cambios los he puesto encima de tu versión nueva, sin pisar lo tuyo.

**Dudas para Conie:**
- Los nombres (**Los Cuervos** y **Los Carroñeros**) y dónde están (norte y sureste) los he elegido yo. ¿Te gustan o prefieres otros?
- De momento los asaltantes no **roban** nada (no hay todavía un almacén en la base; eso es la siguiente tarea, PS-05). Cuando esté, ¿quieres que se lleven cosas del almacén si no los paras?
- ¿Quieres que se pueda **hablar** con ellos (pagar un "peaje" con comida para pasar, o hacer las paces)? Ahora solo avisan y atacan.
- Los rivales y los infectados se ignoran entre sí. ¿Quieres que se peleen?

---

## 15/12/2026 — P3-47 Lluvia ácida, radiación con medidor Geiger y monstruos radiactivos · P3-48 Vídeo promo v3

Pedido por Conie: "lluvias ácidas y radiación, un medidor del mismo y monstruos radiactivos, luego un vídeo promocional mejor que el anterior".

**Lluvia ácida** (un tiempo nuevo del clima, sale de vez en cuando y dura entre 1 y 2,5 horas del juego)
- Llueve verde y espeso, y el aire se vuelve verdoso. Sale un aviso grande: "LLUVIA ÁCIDA".
- Si te pilla sin techo: te quema la piel (baja la salud poco a poco) y te da radiación. La pantalla parpadea en verde.
- A cubierto no pasa nada: dentro de las casas, de la fábrica, de la tienda de la gasolinera, de las casas del pueblo, debajo de tu tejadillo, en el coche o en el búnker.
- Con la lluvia ácida, algunos infectados del campo salen ya mutados.

**Radiación**
- Barra nueva (de 0 a 100 %). Sube con la lluvia ácida, en las zonas radiactivas y cerca de los monstruos (y con cada golpe que te dan).
- Por encima del 40 % ya no te curas solo y pierdes salud poco a poco (más cuanto más alta). Por encima del 75 % además te cansas antes. Con mucha, la pantalla late en verde.
- Baja sola muy despacio. **Pastillas antirradiación** (objeto nuevo): quitan 40 %. Hay en la gasolinera, en la granja y en el centro de cada zona radiactiva.
- Se guarda en la partida.

**Medidor Geiger** (arriba a la derecha, debajo del reloj)
- Una aguja con la radiación de ahora (en verde, amarillo y rojo) y un número en mSv/h.
- Suena: chasquidos al azar, como uno de verdad, más rápidos cuanta más radiación. Una lucecita se enciende con cada chasquido.
- Abajo, la dosis que llevas en %, con marcas en 40 y 75. El borde parpadea en verde con lluvia ácida o mucha radiación.

**Zonas radiactivas** (tres sitios nuevos, salen en el minimapa en verde y en el mapa al descubrirlos)
- **Vertedero radiactivo**, detrás de la fábrica: bidones amarillos con el trébol, tirados y goteando.
- **La cisterna volcada**, junto a la carretera del sur (a 1,5-2,5 km): un camión cisterna de lado con un charco verde enorme.
- **El cráter**, en el bosque del noroeste: rocas alrededor, un trozo de metal retorcido y bidones.
- Todas con suelo quemado, charcos verdes que brillan, árboles muertos, carteles de "PELIGRO RADIACTIVO", luz verde y motas que flotan.

**Monstruos radiactivos**
- Infectados mutados: más grandes y encorvados, con bultos verdes que brillan, un brazo enorme, ojos verdes y luz verde alrededor.
- Aguantan 260 (un infectado normal, 100), pegan 22 y cada golpe da radiación. Van algo más lentos.
- Viven en las zonas radiactivas (salen al acercarte; si los matas a todos, no vuelven hasta que te vayas lejos y regreses).

**Menú de depuración (º):** "Que empiece la lluvia ácida", "Quitar la radiación" e "Ir a" cada zona radiactiva.

**Vídeo promo v3** (_promo/reel_promo_EN_v3.mp4, vertical para redes, en inglés, 34 s): plano por plano con lo nuevo (lluvia ácida, medidor Geiger en grande, zonas radiactivas, mutantes, modo libre "planéalo desde arriba y constrúyelo de golpe", búnker de hormigón) más mundo abierto, exploración, la noche y el coche blindado. Montado al ritmo de la música (100 pulsaciones por minuto) con destellos y zoom en cada corte, efecto de interferencia en los planos radiactivos, gradación de color de cine y grano. Música nueva hecha por programa: latidos al principio, batería y bajo desde la lluvia ácida, chasquidos de Geiger, subida antes del título y golpe final. Las herramientas están en _promo/herramientas (clip3.gd.txt, grabar3.sh, montar3.py, musica3.py).

Probado: lluvia ácida (quema y da radiación sin techo), zona radiactiva (radiación al acercarse y monstruos), pastillas (de 90 % a 50 %), una hora con radiación al 100 % (-12 de salud), guardar y cargar, y las pruebas de antes (modo libre, búnker, pala, menú).

---

## 15/12/2026 — P3-46 Construcciones mejores, hormigón, modo libre y planos de búnker

Pedido por Conie: "mejorar las construcciones, un modo libre para ir más rápido, un búnker como si fuera una casa (de cemento) y poder crearlo todo de una sola tirada si tenemos los materiales". Elegidas por ella: cámara desde arriba, planos hechos y también dibujarlos, y cemento que se encuentra.

**Cemento y hormigón**
- Objeto nuevo **Cemento** (sacos): hay en la fábrica (3 montones), en la gasolinera y en el granero de la granja. En las partidas que ya existían también aparecen al cargar.
- En la mesa de trabajo: 1 cemento + 1 agua = **6 bloques de hormigón** (pesan poco: 0,08 kg cada uno).
- Texturas nuevas hechas a mano: hormigón (con juntas de encofrado y los agujeritos de las varillas), chapa ondulada oxidada y metal pintado de verde.

**Piezas nuevas**
- **Pared de hormigón:** ocupa la casilla entera, como las paredes de las casas, y aguanta muchísimo (70 golpes). Las paredes seguidas forman un muro continuo, sin juntas.
- **Puerta blindada:** hoja de acero pintada, con refuerzos, remaches y mirilla, en un marco de hormigón.
- **Suelo de hormigón** (en la superficie).
- **Lámpara de obra:** foco en un trípode que alumbra de verdad (E: encender y apagar).
- **Revestir de hormigón** (en el búnker): la casilla queda con suelo, techo y paredes de hormigón y fluorescentes en el techo. Parece una casa en vez de una cueva.

**Las piezas de antes, mejor hechas:** cada tabla con su tono de madera, clavos redondos, postes de la valla en punta, riostra en el muro de tablas, chapa ondulada oxidada de verdad en el muro de chapa, el tejadillo y la trampilla, bisagras en la puerta y la cama con tela.

**Modo libre (tecla O, de "obra")**
- La cámara sube y ves todo desde arriba como un plano. El personaje se queda quieto.
- Con el ratón vas dibujando un **proyecto** (en azul): clic para una pieza, arrastrar para hacer una fila entera de muros o vallas. Con la herramienta **Habitación** arrastras un rectángulo: en la superficie salen paredes de hormigón alrededor y suelo dentro; en el búnker se cava y se reviste todo el rectángulo.
- Clic derecho: quitar del proyecto (o desmontar algo ya hecho). Q / E: cambiar de herramienta. R: girar. WASD: mover la vista. Rueda: zoom.
- El panel dice cuánto cuesta todo el proyecto, lo que te falta y cuánto tardarás.
- **Intro: construir todo de golpe** si tienes los materiales (y la pala si hay que cavar). Construirlo lleva su tiempo: el reloj del juego avanza (un búnker mediano, unas 4 horas), así que te dará hambre y sed y puede hacerse de noche.
- Retroceso: borrar el proyecto. O o B: salir (el proyecto se queda hasta que lo construyas o lo borres).

**Planos ya hechos** (en el modo libre, Q hasta llegar a ellos): refugio pequeño, búnker mediano (dormitorio y taller con puerta blindada) y búnker grande (pasillo y tres salas). Se pone donde quieres la trampilla, R lo gira, y con Intro se cava y se construye entero: trampilla, salas de hormigón, paredes, puertas, camas, mesa y lámparas. Bajo tierra también se pueden añadir, pegados a lo ya cavado. Los planos están en datos/planos.gd dibujados con letras, así que es fácil hacer más.

**Más cosas:** desde arriba, dentro del búnker las paredes y piezas altas se ven bajitas (como una maqueta) para ver las salas; en primera persona se ven enteras. El búnker se puede alejar hasta 30 m de la entrada.

Probado: plano mediano desde la superficie (152 cosas en unas 4 horas de juego), habitación de hormigón en la superficie, fila de muros, habitación en el búnker, guardar y cargar, y las pruebas de antes (construir, barricada, mesa, romper, búnker, pala, pinchos). Fotos del modo libre arriba y abajo, de las piezas y del búnker por dentro.

---

## 15/12/2026 — P3-37 Un pueblo en el campo: Villaespina

- **Dónde está:** a unos 1,4 km al este del barrio, siguiendo la carretera que sale hacia el este (si ahí hubiera un lago, busca otro sitio más lejos o hacia el oeste). Al llegar sale el rótulo "VILLAESPINA" y queda marcado en el mapa (J).
- **Qué hay:**
  - **6 edificios en los que se puede entrar**, a los dos lados de la carretera: 3 casas pequeñas, 2 casas grandes (con salón y dormitorio separados por un tabique) y una **tienda de ultramarinos** con escaparate, estanterías y mostrador.
  - Cada casa tiene **puerta de verdad** (E para abrir y cerrar, como las del barrio), ventanas con cristal (algunas rotas), suelo de madera, paredes de ladrillo o pintadas y **tejado a dos aguas** que se esconde desde arriba cuando entras (en primera persona, V, se queda).
  - **14 muebles para registrar con E** (armarios y cajoneras), más camas, sofás, mesas con sillas, estanterías y alfombras.
  - Cosas por el suelo dentro de las casas: latas, agua, trapos, clavos, madera, chatarra, una venda y un botiquín.
  - **5 infectados:** 3 por la calle y la plaza, y 2 **encerrados dentro de casas** (cuidado al abrir la puerta).
  - Aceras, una plaza con fuente, 7 farolas (se encienden de noche), carteles con el nombre a la entrada, un coche abandonado en medio de la calle, contenedores y barriles.
- Se guarda en la partida: qué puertas dejaste abiertas, qué muebles ya registraste, lo que queda por el suelo y los infectados.
- Archivos cambiados: `scripts/3d/lugar_3d.gd` (el pueblo; arriba está la lista `CASAS_PUEBLO`: para añadir una casa basta con añadir una línea) y `scripts/3d/mundo_3d.gd` (dónde se pone).

**Cómo probarlo:**
1. Empieza una **partida nueva** (en una partida guardada de antes el pueblo también aparece, pero sin las cosas del suelo ni los infectados, porque esas solo se ponen al empezar).
2. Lo más rápido: F2 (o º) → menú de depuración → "Ir a: Villaespina". O ve andando o en coche hacia el este por la carretera.
3. E delante de una puerta para abrirla, E en armarios y cajoneras para registrarlos. Desde arriba, al entrar se quita el tejado; V para verlo en primera persona.

Probado en Godot 4.7.2: el juego carga y corre sin errores nuevos; ir al pueblo, abrir una puerta, registrar un armario, el tejado que se esconde, el rótulo, guardar y cargar (la puerta sigue abierta y el armario registrado). Fotos de la calle y de una casa grande por dentro.

**Dudas para Conie:**
- Le he puesto de nombre **Villaespina**. Si prefieres otro nombre, dímelo y lo cambio.
- Los muebles del pueblo todavía no se pueden **desmontar** (B + E) como los del barrio, y los infectados no rompen las puertas del pueblo (solo las del barrio). Si lo quieres, lo apunto como tarea.

---

## 15/12/2026 — PS-03 Aliarse: un aliado te sigue, te ayuda a pelear y vigila la base

- En la conversación con un superviviente (E) hay una respuesta nueva: **"¿Quieres venir conmigo?"**.
  - Solo dice que sí si se fía bastante de ti (arriba a la derecha tiene que poner **Amistoso** o **Confía en ti**). Para conseguirlo: pregúntale quién es y dale lo que te pide ("¿Necesitas algo?").
  - Pueden ir contigo **2 personas** como mucho a la vez.
  - Ruiz (el hostil) nunca llega a fiarse tanto: va por libre.
- **Un aliado:**
  - **Te sigue** a unos pasos. Si se queda muy atrás (más de 40 m) o se atasca en una pared, aparece a tu lado. Si vas en coche, en bici o bajas al búnker, te espera donde está.
  - **Te ayuda a pelear:** si un infectado se acerca a menos de 10 m de ti, va a por él y le pega (5 golpes para tumbarlo).
  - **Vigila la base:** háblale (E) y elige "Quédate aquí vigilando". Se queda en ese sitio, dando vueltas, y ataca a los infectados que se acerquen (hasta 14 m). Si tú estás lejos, te avisa: "¡Vienen infectados!". Para que vuelva contigo: "Ven conmigo. Sígueme".
  - Encima de la cabeza pone "Nombre · contigo" (en azul), y en el minimapa sale como un punto azul en vez de verde.
  - Los infectados que tiene pegados le hacen daño. Con poca salud se aparta para curarse (se cura solo si no hay infectados cerca). Con "¿Cómo estás?" te dice cuánta salud le queda. **Si llega a 0, muere** y sale el aviso "X ha muerto".
  - Con "Separémonos" deja de ir contigo y se queda por esa zona.
- Los aliados se guardan en la partida (dónde están, si te siguen o vigilan, y su salud).
- La ayuda de la ventana de conversación ahora dice bien cuántas respuestas hay (1-6).
- Archivos: scripts/3d/superviviente_3d.gd (cómo se comporta el aliado; arriba están los números para cambiar fuerza, velocidad, cuántos aliados...), scripts/3d/conversacion.gd (las frases nuevas), y un poco en ventana_dialogo.gd, minimapa.gd y mundo_3d.gd (guardar).

**Cómo probarlo:** acércate a Tomás o a Lucía (los amables) → E → "¿Quién eres?" → "¿Necesitas algo?" → dale lo que pide (Tomás una lata, Lucía agua; con F2, el menú de depuración, puedes darte todos los objetos) → "¿Quieres venir conmigo?". Anda un poco y verás que te sigue. Busca un infectado y mira cómo te ayuda. Después háblale otra vez (E) → "Quédate aquí vigilando" y aléjate.

Probado en Godot 4.7.2: carga y se ejecuta sin errores; el aliado se une, te alcanza, ataca y tumba a un infectado, vigila, se guarda y se carga, se separa, y muere si le hacen mucho daño.

**Nota:** P3-37 (el pueblo) está marcada como "en curso" por otra sesión que trabajaba a la vez, así que he pasado a la siguiente. En mundo_3d.gd solo he añadido dos trocitos para guardar y cargar a los aliados (en guardar_partida y _aplicar_partida), sobre el archivo actual del Mac.

**Dudas para Conie:**
- ¿Te parece bien que los aliados puedan morir? Si prefieres que solo "caigan heridos" y se levanten al rato, se cambia.
- De momento los infectados no van a por los aliados a propósito (solo les hacen daño si están pegados a ellos). ¿Quieres que también los persigan?
- Con 2 aliados a la vez, ¿te parecen pocos o muchos?

---

## 13/12/2026 — P3-45 La pala en la mano (tecla 2)

Pedido por Conie: "equípalo con una pala".
- **Tecla 2:** sacas o guardas la pala (si la llevas en la mochila). No se puede llevar a la vez que la pistola: al sacar una, guardas la otra.
- **Desde arriba:** el personaje lleva la pala en la mano derecha, colgando junto a la pierna con la hoja cerca del suelo.
- **En primera persona (V):** se ve la mano agarrando el palo y la hoja delante, hacia arriba. Hecha en Blender con la misma mano que la pistola, la linterna y el móvil: palo de madera, mango en T y hoja de acero con punta y el filo más claro.
- **F con la pala:** golpeas con ella. Hace más daño que el puño (40 en vez de 25: tres golpes por infectado) y llega más lejos (1,9 m). En primera persona, la hoja baja de golpe hacia delante.
- **Cavar:** al ponerte a cavar en el búnker (o al hacer la entrada) el personaje saca la pala él solo, y cada palada se ve con el mismo movimiento.
- Si tiras la pala o la dejas en otro sitio, se guarda sola. Se guarda en la partida si la llevabas en la mano.
- En la ayuda de teclas (H) sale "2: pala". Con el mando de PS5 todavía no hay botón para sacarla (están todos ocupados), pero al cavar la saca sola.
- Unido con los cambios del mando de PS5 (P3-44), que se hicieron mientras tanto.

Probado: sacar sin pala (avisa), sacar con pala, cambiar a pistola y volver, golpe con pala a 1,7 m, primera persona, guardar, quedarse sin pala en la mochila, el búnker, disparar y el menú. Fotos desde arriba y en primera persona (quieto y golpeando).

---

## 13/12/2026 — P3-44 Jugar con el mando de PS5

Pedido por Conie. Ahora se puede jugar con el mando de PS5 (DualSense). El teclado sigue funcionando igual, y se puede cambiar de uno a otro cuando quieras.

**Cómo conectarlo al Mac:** con el cable USB-C, o por Bluetooth (con el mando apagado, mantén pulsados a la vez el botón PS y el botón Create hasta que la luz parpadee, y elígelo en Ajustes del sistema → Bluetooth). Al conectarlo durante la partida sale el aviso "Mando conectado".

**Botones:**
- Stick izquierdo: moverse (en el coche y la bici: acelerar, frenar y girar). Stick derecho arriba/abajo: zoom.
- ✕: usar, recoger, abrir, hablar, subir al coche y colocar al construir.
- ○: rodar o saltar una valla. □: golpear. △: inventario.
- L2 (mantener): correr. L1 (mantener): agacharse.
- R2: disparar (la primera vez saca la pistola). R1: sacar o guardar la pistola.
- Cruceta: ↑ linterna · ↓ móvil · ← modo construcción · → fabricar.
- Construyendo: ✕ colocar · R1 otra pieza · R2 girar o reparar · ← salir.
- R3 (pulsar el stick derecho): primera persona. L3 (pulsar el izquierdo): arreglar el coche que tienes al lado.
- Panel táctil: mapa. Create: lista de botones. Options: pausa.
- Menús: cruceta o stick para elegir, ✕ para aceptar y ○ para volver. En el inventario: stick para elegir, ✕ usar, ○ tirar y △ cerrar. En las conversaciones: arriba/abajo y ✕. En el cómic: ✕ siguiente viñeta y ○ saltar. En el tutorial: mantener Create para saltarlo.

**Más cosas:**
- Cuando juegas con el mando, los avisos enseñan sus botones en vez de las teclas ("✕: abrir puerta" en vez de "E: abrir puerta"). También cambian la ayuda, el tutorial, el inventario y el panel de construir.
- El mando vibra cuando te golpean y un poco al disparar.
- Archivo nuevo: scripts/mando.gd (ahí se cambia qué hace cada botón).
- Probado en Godot simulando el mando: andar, correr, inventario, linterna, pistola, construir, cambiar de pieza, pausa y los textos con los botones. No lo he podido probar con un mando de verdad.

**Dudas para Conie:**
- Pruébalo con tu mando y dime si algún botón te resulta incómodo: se cambia fácilmente.
- El móvil (pasar mensaje, tecla N) y el tiempo rápido (T) todavía no tienen botón en el mando.

---

## 13/12/2026 — P3-39 Vídeo promo en inglés con imágenes nuevas

- Vídeo nuevo: `_promo/reel_promo_EN_v2.mp4` (vertical 1080 × 1920, 26 segundos, para Shorts, Reels o TikTok). Todo en inglés y **sin la viñeta de cómic**.
- Todas las imágenes están grabadas hoy del juego, con lo último que se ha hecho:
  1. "DAY 1 SINCE THE WORLD WENT TO HELL."
  2. **A 10 × 10 KM OPEN WORLD:** el personaje corriendo, con el HUD nuevo de metal y el minimapa con brújula.
  3. **EXPLORE AND LOOT:** la cámara gira alrededor de la Granja de los Olmos, con infectados.
  4. **CHOP, CRAFT AND BUILD:** talando un árbol.
  5. **BUILD YOUR BASE:** de noche, una base con muros de chapa, pinchos, hoguera, cama y mesa, y los infectados llegando mientras disparas.
  6. **SURVIVE THE NIGHT:** primera persona con las manos nuevas cogiendo la pistola y la linterna.
  7. **DIG YOUR OWN BUNKER (12 meters underground):** dentro del búnker, con las bombillas, la escalera, la cama y la hoguera.
  8. **ARMOR YOUR CAR (Mad Max style):** el coche blindado atropellando infectados.
  9. Título: POCALIPTO · A SURVIVAL GAME · COMING SOON ON STEAM.
- El vídeo anterior en inglés (`reel_promo_EN.mp4`) y el de español siguen ahí, sin tocar.
- Las herramientas para rehacerlo están actualizadas en `_promo/herramientas/` (Godot no las mira). No se ha cambiado nada del juego.
- **Cómo verlo:** abre `_promo/reel_promo_EN_v2.mp4` en el Finder (doble clic).
- Probado: el juego carga y se ejecuta sin errores en Godot 4.7.2.

**Dudas para Conie:**
- Quité el plano del mapa de papel (J) porque sus textos están en español ("MAPA", "J: CERRAR"…) y quedaba raro en un vídeo en inglés. Los números del HUD sí salen. Si quieres el juego en inglés para los vídeos, se puede añadir como tarea.
- La música es la misma de tráiler hecha por ordenador. Si tienes una canción libre que te guste (CC0 o similar), se puede poner.

---

## 13/12/2026 — P3-42 Los infectados rompen lo que construyes fuera del barrio

- Antes, fuera del barrio (por ejemplo junto a la fábrica) los infectados se chocaban con tus vallas y muros y se quedaban empujando. Ahora, si te persiguen o vienen en horda y se chocan **de frente** con algo que has construido (valla, muro, chapa, puerta cerrada, mesa...), se ponen a golpearlo hasta romperlo, igual que en el barrio. Al romperse, deja una madera en el suelo y sale el aviso "¡Los infectados han roto tu…!".
- Si solo lo rozan de lado, o hay un hueco al lado por el que caben (por ejemplo, una pieza ya rota), siguen andando y pasan por el hueco en vez de romper otra pieza.
- Paseando tranquilos (sin haberte visto) siguen sin romper nada. Lo que se pisa (suelo, pinchos, trampilla) y las puertas abiertas tampoco las rompen.
- Archivo cambiado: scripts/3d/enemigo_3d.gd (función nueva `_buscar_obstaculo_fuera`).

**Cómo probarlo:**
1. Empieza una partida (o ve a la fábrica con el menú de depuración: F2 o º → teletransporte).
2. Pulsa B y construye una fila de vallas o muros (Q para cambiar de pieza) entre tú y unos infectados.
3. Deja que te vean (o espera a la noche, que vienen en horda): verás que se paran delante, golpean la pieza, le baja la barrita de vida y la rompen. Truco: activa "Inmortal" en el menú de depuración para mirarlo con calma.

Probado: un infectado persiguiéndote contra una fila de vallas (rompe una sola y pasa) y uno en horda contra una fila de muros de tablas (rompe uno en unos 18 segundos y pasa). El juego arranca y corre sin errores nuevos.

**Duda para Conie:** cuando un infectado deja de verte (por ejemplo, detrás de un muro alto) se va a "investigar" y en ese modo no rompe nada, así que puede quedarse empujando el muro. ¿Quieres que también rompan cuando solo te han oído, o prefieres que el muro alto sirva para esconderse?

---

## 13/12/2026 — P3-43 Construcciones nuevas, pala y búnker subterráneo

Pedido por Conie: "más tipos de construcciones, y una pala para cavar y hacer búnkeres subterráneos".

**Piezas nuevas en el modo construcción (B, y Q para cambiar):**
- **Muro de chapa:** más alto y más duro que el muro de madera (aguanta 26 golpes).
- **Puerta:** como un muro, pero con E se abre y se cierra. Abierta, pasas tú… y también los infectados: ciérrala.
- **Pinchos:** trampa en el suelo. Tú la pisas sin problema, pero los infectados que pasan por encima se hacen daño (y los pinchos se van gastando).
- **Suelo de tablas** y **techo**: para hacer casetas fuera del barrio.
- **Hoguera:** da luz por la noche (con llamas que se mueven).
- **Cama de campaña:** E para dormir. Solo de noche y sin infectados cerca: pasas a las 7:00 con la energía llena (pero con algo más de hambre y sed).
- **Entrada de búnker:** necesita llevar una pala. Tardas 8 s en hacerla.

**La pala:** se fabrica en la mesa de trabajo (2 madera + 2 chatarra) y hay una en el granero de la Granja de los Olmos. No se gasta.

**El búnker:**
- Al hacer la entrada se cava debajo una sala de 3 × 3 m, a 12 m bajo tierra, con una escalera de mano.
- E en la trampilla: bajas. E en la escalera: subes.
- Abajo, B abre el modo construcción del búnker. La primera pieza es **Cavar**: con la pala haces el búnker más grande, 1 m cada vez (4 s por casilla; al acabar vuelves al modo construcción para seguir). Se puede cavar hasta 20 m desde la entrada.
- En lo cavado se puede poner: muros, chapa, puertas, suelo, hoguera, cama y mesa de trabajo.
- Abajo no hay sol ni lluvia: solo las bombillas del techo. Los infectados no bajan y casi no te oyen, así que es el sitio más seguro para dormir.
- Desde arriba se ve como una maqueta (paredes bajitas y sin techo); en primera persona (V) se ven las paredes enteras, el techo, las vigas y el túnel de la escalera.
- Todo se guarda en la partida: lo cavado y lo construido abajo.

Probado: cada pieza nueva, abrir y cerrar la puerta (los infectados pueden pasar o no), los pinchos hiriendo a un infectado, dormir, hacer la entrada, bajar, cavar, poner una cama abajo, guardar y cargar, subir, y las pruebas de antes (construir, barricada, romper, mesa, menú). Fotos del búnker desde arriba y en primera persona.

---

## 12/12/2026 — El menú de depuración también se abre con º

- En el Mac, F2 sola sube el brillo de la pantalla (hay que pulsar fn + F2), y por eso parecía que no había materiales infinitos.
- Ahora el menú también se abre con la tecla º (la de arriba a la izquierda, debajo de Esc).

---

## 12/12/2026 — Arreglo: ya se puede construir fuera del barrio

- Fallo (avisado por Conie): fuera del barrio (por ejemplo al empezar junto a la fábrica) el modo construcción decía siempre "es el borde del mapa". Pasaba porque construir solo estaba pensado para el barrio de antes, que era todo el mapa.
- Ahora se puede construir en todo el mundo. Solo se prohíbe en el agua de los lagos y en el límite de 5 km.
- Lo construido fuera del barrio frena a los infectados de verdad (chocan con ello), pero de momento no se ponen a romperlo, porque su sistema de caminos solo existe dentro del barrio. Queda apuntado.
- Probado: valla junto a la fábrica, guardar y cargar con ella, y las pruebas de construir, barricada y romper dentro del barrio.

---

## 12/12/2026 — P3-41 HUD nuevo con las imágenes de ChatGPT

Conie trajo cuatro imágenes hechas con ChatGPT (barra de metal, iconos, papel de mapa y aro de brújula). Están recortadas y metidas en assets/hud/, y los originales en _referencias/hud_chatgpt/.
- **Barra de abajo:** la barra de metal oxidado con borde naranja. En cada hexágono va su icono (corazón, lata, gota, rayo) y en cada hueco una barra de color que se llena, con un brillo arriba y el número a la derecha. Si baja del 20 %, el icono y la barra parpadean en rojo. Se adapta al ancho de la pantalla.
- **Placas a los lados:** a la izquierda la mochila (icono, huecos y kilos); a la derecha la pistola y la linterna (se encienden cuando las llevas) y "H: teclas".
- **Minimapa nuevo (arriba a la derecha):** dentro del aro oxidado con N-E-S-O. Enseña unos 90 m alrededor: paredes, suelos y calles del barrio, bosque, lagos, cultivos, carreteras, el sendero, coches, sitios, personas (verde) e infectados cercanos (rojo). El norte siempre arriba y tú eres la flecha blanca. Se dibuja poco a poco para que no dé tirones.
- **Reloj** a la izquierda del minimapa, con el mismo estilo (placa oscura con borde naranja).
- **Mapa (J):** ahora es el papel viejo con pliegues y manchas de café, con el terreno pintado encima como acuarela y las carreteras a lápiz.

---

## 12/12/2026 — P3-40 Menú de depuración (F2)

Para probar el juego sin tener que buscar materiales ni andar kilómetros. Se abre con **F2** (el juego se para). Flechas para elegir, E o Intro para usar, F2 o Esc para cerrar.
- **Materiales infinitos y todos los objetos:** hay 99 de cada cosa en la mochila y no se gasta nada al construir, fabricar, blindar o arreglar coches, comer o curarse. La mochila no tiene límite y se puede fabricar sin mesa de trabajo. Al quitarlo, se queda con 5 de cada.
- **Inmortal:** no bajan la salud, el hambre, la sed ni la energía.
- **Pasar 3 horas.**
- **Teletransporte:** a tu casa, la fábrica, la gasolinera, la granja, el bosque, el lago, los cultivos o el secarral más cercanos, un sitio al azar (hasta 4,5 km) o subido directamente al coche más cercano. Si vas en coche o en bici, te bajas antes. Siempre busca un sitio libre (sin pared, árbol ni agua).
- Con cualquiera de los dos modos activos, en el **mapa (J) un clic** te lleva a ese sitio.
- Ojo: si guardas la partida con materiales infinitos, se guardan los 99 de cada cosa.
- Archivo nuevo: scripts/menu_depuracion.gd.

---

## 12/12/2026 — P3-38 Manos más naturales al coger las cosas

- Las manos de primera persona ahora son una mano de verdad, con esqueleto (base libre "generic-hand", licencia MIT), y en Blender se le doblan los dedos alrededor de cada objeto. El script está en _referencias/blender/manos_fp.py y genera assets/personaje/manos_fp.glb.
- **Pistola:** la derecha empuña con los tres dedos rodeando la empuñadura, el índice en el gatillo y el pulgar por el lado. La izquierda la sujeta con los dos pulgares hacia delante, como se agarra de verdad. Al apuntar, la pistola sube al centro; al disparar, da un culatazo.
- **Linterna:** agarrada en puño, con el pulgar cerca del botón. La luz sale de la linterna.
- **Móvil:** la palma detrás, los dedos por el borde y el pulgar delante.
- Muñeca y antebrazo van cosidos a la mano (sin bultos) y el reloj está en la muñeca izquierda.
- Con la pistola y la linterna a la vez, la luz sale de la pistola (la mano izquierda está en la pistola).
- Puñetazo, coche y bici siguen usando los brazos de antes.
- Pendiente (P3-39): rehacer el vídeo promo en inglés y con imágenes nuevas, sin la viñeta de cómic.

---

## 12/12/2026 — Vídeo promocional y P3-31 Mapa enorme (segunda parte)

**Vídeo promo (pedido por Conie):** reel vertical de 33 segundos para YouTube Shorts, Instagram o TikTok, con imágenes de verdad del juego, textos grandes y música de tráiler hecha por ordenador. Está en `_promo/reel_promo.mp4`. Las herramientas para rehacerlo están en `_promo/herramientas/` (Godot no las mira).

**P3-31, el campo cobra vida:**
- **Infectados por el campo:** según andas van saliendo infectados (más en el bosque y de noche), como mucho 18 a la vez. Cuando te alejas mucho desaparecen, salvo que te estén persiguiendo. No se guardan en la partida (vuelven a salir solos). Ahora andan en línea recta fuera del barrio (antes se quedaban quietos).
- **Personas vivas por el campo:** de vez en cuando aparece alguien de la lista (por ejemplo Ruiz, que no salía en el barrio). Se le puede hablar igual.
- **La Gasolinera del Norte:** a unos 600 m al norte, junto a la carretera. Tiene marquesina, surtidores (uno tirado), cartel alto y una tienda en la que se puede entrar, con estanterías, mostrador, comida, agua, un botiquín, trapos y chatarra.
- **La Granja de los Olmos:** a unos 650 m al sureste, en los cultivos. Tiene casa de piedra en la que se puede entrar, granero rojo con balas de paja, silo, tractor viejo y valla de madera. Dentro hay madera, clavos, chatarra, comida, agua y trapos.
- La primera vez que llegas a un lugar sale su nombre en grande.
- **Mapa (tecla J):** mapa de papel con las zonas (bosque, pradera, cultivos, secarral, lagos), las carreteras, el sendero de la bici, el barrio, la fábrica, los coches y los lugares que has descubierto (los que no, salen con "?"). Tú eres la flecha roja. Z/X: acercar y alejar (de 600 m a 10 km). El juego se para mientras miras el mapa.
- Sigue pendiente para más adelante: más pueblos con varias casas.

---

## 12/12/2026 — P3-32 a P3-35: la bici, la fábrica, la viñeta de cómic y el tutorial

- **Intro en bici eléctrica (P3-34):** una partida nueva empieza a las 19:00 (atardecer, como en el cómic), montado en una bici eléctrica de ruedas gordas en un sendero de tierra del bosque, a unos 400 m al oeste de la fábrica.
  - W: pedalear · A/D: girar · S: frenar · V: primera persona (se ve el manillar con tus manos) · E: bajarte.
  - Desde arriba se ve al personaje sentado, pedaleando y agarrado al manillar.
  - La batería se va gastando con los metros (abajo pone el %). Al llegar a la fábrica se agota del todo, la bici se para y te bajas.
  - En el bosque, desde arriba, las copas de los árboles entre la cámara y tú se vuelven transparentes para que te veas.
- **La fábrica (P3-33):** nave de ladrillo con el letrero RIVERDALE FACTORY, portón de chapa oxidada entreabierto, ventanas rotas, chimenea, depósito de agua en alto, claraboyas con haces de luz y patio con alambrada de espino. Dentro hay 9 infectados, máquinas, pilares y una pasarela. Desde arriba, si entras, el tejado se esconde.
- **Viñetas de cómic (P3-32):** al llegar sale la página de cómic de Conie, viñeta a viñeta, y al final la página entera. Se pasa sola, o con E/Intro; con Esc se salta. El juego se para mientras tanto. Cada viñeta sale solo la primera vez (se guarda). Para añadir más viñetas: imagen en assets/vinetas/ y una entrada en datos/vinetas.gd.
  - En la imagen del cómic, los bocadillos se tradujeron al español con una letra de cómic (Bangers, licencia OFL).
  - En la camiseta se quitó el logo y el personaje de Pokémon (son de una marca registrada y no se pueden usar en un juego para vender). En su lugar va el mando sonriente de la camiseta del juego.
- **Tutorial (P3-35):** después de la viñeta, un cartel arriba te va guiando, con una flecha que señala adónde ir y los metros que faltan:
  1. corre (huye de la fábrica);
  2. ve al barrio;
  3. abre una puerta;
  4. registra un mueble;
  5. abre la mochila;
  6. cuida las barras;
  7. construye barricadas (B);
  8. teclas útiles.
  - Cada paso se cumple haciéndolo. Con F1 se salta.
  - Mientras dura el tutorial no hay hordas. Se guarda en qué paso vas.
- **Arreglo:** dentro del coche ya se puede pulsar V para la primera persona (antes solo funcionaba si la ponías antes de subir).
- Las pruebas automáticas empiezan sin intro (variable POCALIPTO_SIN_INTRO).

---

## 12/12/2026 — P3-30 Mapa enorme (primera parte): 10 × 10 km alrededor del barrio

- El barrio ya no tiene paredes invisibles: alrededor hay campo abierto de unos 10 × 10 km (5 km hacia cada lado). El límite de verdad está a 5 km.
- El campo se va creando a trozos de 64 × 64 m según andas (se ven unos 600 m alrededor) y se borra lo que queda lejos, para que vaya fluido. Siempre sale igual con el mismo número de mapa.
- Zonas (biomas): bosque (pinos y árboles con copa, muy juntos), pradera (hierba, árboles sueltos, arbustos y rocas), campos de cultivo (amarillos, con surcos), secarral (tierra seca, árboles muertos y rocas) y lagos (agua con orilla de arena; no se puede entrar).
- Las carreteras del barrio siguen kilómetros por el campo (con su raya), y hay una que va de norte a sur. En el arcén hay coches abandonados de verdad (averiados, se pueden arreglar con R y llevártelos). Por el campo hay cabañas en ruinas.
- Los árboles del bosque también se talan con E (5 madera) y no vuelven a salir.
- Se guardan en la partida los árboles talados del campo y los coches del campo (si te llevas uno, sigue donde lo dejes).
- Las nubes siguen al jugador.
- Archivo nuevo: scripts/3d/mundo_grande.gd (ahí se cambian el tamaño, la cantidad de árboles, los colores de cada zona...). En mundo_3d.gd, MUNDO_GRANDE = false vuelve al barrio cerrado de antes.
- Falta para una segunda parte (anotado en la lista): infectados por el campo, más pueblos y casas en las que se pueda entrar, y un mapa para no perderse.

---

## 12/12/2026 — PS-02 Hablar con los supervivientes (conversación con opciones)

- Acércate a Marta, Tomás o Lucía y pulsa **E**: abajo se abre una ventana con su nombre, lo que te dice (aparece letra a letra) y tus respuestas.
- Respuestas:
  1. **¿Quién eres?** — se presenta (Marta era enfermera, Tomás profesor...).
  2. **¿Qué sabes de por aquí?** — te cuenta un rumor (la gasolinera, Los Cuervos...).
  3. **¿Necesitas algo?** — te pide algo (Marta una venda, Tomás una lata, Lucía agua). Si lo llevas en la mochila, se lo puedes dar y **te da algo a cambio** (botiquín, clavos, madera).
  4. **Dame todo lo que lleves** — le amenazas. Se enfada y ya no vuelve a hablar contigo (los amables te tiran una lata y huyen).
  5. **Adiós.**
- Arriba a la derecha de la ventana pone **cuánto se fía de ti**: Hostil, Desconfía, Neutral, Amistoso o Confía en ti. Sube si te presentas y si le ayudas, y baja si le amenazas. Esto servirá para la siguiente tarea (PS-03, aliarse).
- Mientras hablas, el personaje no se mueve, pero el tiempo sigue: si se acerca un infectado, la persona sale corriendo y la conversación se corta.
- **Teclas:** E para hablar · 1 a 5 para responder directamente · o W/S (o flechas) y E/Intro · Esc para irte. También vale el ratón.
- Archivos nuevos: `scripts/ventana_dialogo.gd` (la ventana) y `scripts/3d/conversacion.gd` (qué se dice y qué pasa con cada respuesta). Los textos de cada persona (quién es, qué pide, qué regala) están en `datos/supervivientes.gd`: puedes cambiarlos ahí.
- De momento, cuánto se fía de ti no se guarda en la partida (los supervivientes todavía no se guardan).
- Probado en Godot 4.7.2: carga sin errores, se abre la ventana, se puede preguntar, dar una venda y recibir el botiquín, despedirse, amenazar, y se cierra sola al alejarte.

**Nota:** me he saltado P3-30 (mapa enorme de 10 × 10 km). Cuando empecé, otra sesión estaba haciendo P3-28 (coches) en los mismos archivos del mapa, y es un cambio muy grande como para hacerlo a la vez sin pisarnos. P3-28 ya está terminada, así que P3-30 queda como la siguiente tarea (sigue en `[ ]`). Después de que terminara P3-28 he vuelto a probar todo junto y funciona.

**Dudas para Conie:**
- ¿Te gustan las 5 respuestas? Si quieres otras (por ejemplo "¿Quieres venir conmigo?" o comerciar), dímelo y las añado.
- La ventana tapa un poco a los dos personajes desde la vista de arriba. Si prefieres que salga a un lado de la pantalla, se cambia fácil.

---

## 12/12/2026 — P3-28 Coches más reales: 6 modelos, golpes y averías

- Seis modelos inventados (sin marcas), en datos/coches.gd: berlina de 1984, compacto de 1993, todoterreno de 2004, pickup de 2012 (con lona en la caja), furgoneta de 2018 y eléctrico de 2026 (con barra de luz, acelera más y casi no hace ruido). Cada uno tiene su tamaño, velocidad, ruido, aguante y colores.
- La carrocería se dibuja a partir de su silueta de lado (con los huecos de las ruedas), con pilares, techo, cristales, parachoques, faros, rejilla, retrovisores, puertas y manillas. Los viejos pueden tener óxido.
- Golpes: al chocar contra algo, el coche pierde vida y la chapa se hunde justo donde has dado. Con poca vida los cristales se rajan, luego revientan, sale humo blanco y después negro, y al final no arranca.
- Averías: los coches abandonados del mapa ahora son coches de verdad, pero averiados (rueda pinchada, batería muerta o motor roto) y con golpes. Junto a un coche, R lo arregla si llevas lo necesario (chatarra, trapos, clavos): tardas unos segundos dando golpes. Con la rueda pinchada se puede conducir, pero muy despacio. R también arregla la chapa de un coche golpeado.
- Cuando un coche aparcado se va, su sitio vuelve a ser de paso para los infectados.
- El blindaje Mad Max y la vista al volante (V) se adaptan al tamaño de cada modelo.
- Se guardan el modelo, la vida y la avería de cada coche.
- Nota para quien edite a la vez: en mundo_3d.gd se ha juntado el cambio de la conversación (PS-02, "dialogo_abierto") con lo de los coches. Si editas mundo_3d.gd, hazlo sobre el archivo actual del Mac.

---

## 12/12/2026 — P3-29 Talar árboles

- Junto a un árbol aparece "E: talar árbol". Al pulsarlo das hachazos durante 5 segundos (cada golpe hace ruido y saltan astillas). Si te mueves, paras.
- Al terminar, el árbol cae hacia el lado contrario a ti, queda el tocón y te llevas 5 de madera (si no cabe en la mochila, cae al suelo).
- Por donde estaba el árbol ya se puede pasar (también los infectados).
- Los árboles talados se guardan en la partida.
- Archivo nuevo: scripts/3d/arbol_3d.gd (ahí se cambia cuánto tarda y cuánta madera da).

---

## 12/12/2026 — P3-26 Inventario con el personaje

- Al abrir el inventario (Tab) se ve a la izquierda tu personaje en 3D, dando vueltas despacio.
- Las heridas se ven en el cuerpo: cuanta menos salud, más manchas de sangre en la piel y la ropa. Si vas mal de salud, lleva una venda en el brazo; si estás muy herido o sin fuerzas, se le ve encorvado. Si llevas la pistola, la tiene en la mano.
- Debajo pone cómo estás, con palabras: "Sin un rasguño", "Herido grave", "Hambriento", "Con sed", "Agotado"... (en rojo si es grave).
- El dibujo del personaje solo se calcula con el inventario abierto (no gasta nada mientras juegas).
- Archivo nuevo: scripts/retrato_personaje.gd.

---

## 12/12/2026 — P3-27 HUD nuevo

- Abajo hay una franja oscura de lado a lado con:
  - a la izquierda, la mochila (huecos y kilos);
  - en el centro, salud, hambre, sed y energía en horizontal, cada una con su icono, su número y una barra con rayitas cada 25 %. Si una baja del 20 %, su icono y su número parpadean en rojo;
  - a la derecha, lo que llevas en las manos (pistola y linterna se iluminan cuando las llevas).
- Arriba a la derecha, un reloj: el día en grande, la hora, el sol o la luna (naranja al amanecer y al atardecer) y el clima con su dibujito (sol, nube, niebla, lluvia o tormenta).
- La lista de teclas se ve los primeros 15 segundos y luego se esconde. Con H se enseña o se oculta.
- Los iconos están dibujados con formas (scripts/hud_icono.gd), sin imágenes.
- Las versiones antiguas de hud.gd y barras.gd están en _a_borrar/hud_viejo por si se quieren comparar.

---

## 12/12/2026 — P3-25 Móvil en la mano en primera persona

- En primera persona, al pulsar M la mano izquierda sube el móvil delante de la cara (con el reloj en la muñeca) y se ve la pantalla de verdad: hora, día, tiempo, batería y mensajes (N para pasar al siguiente). Al pulsar M otra vez, la mano lo baja.
- La pantalla del móvil 3D es el mismo dibujo del móvil de siempre, pintado en la pantallita del móvil de la mano.
- Si llevabas la linterna, se guarda mientras miras el móvil (la luz sigue encendida). La pistola sigue en la mano derecha.
- Desde arriba y dentro del coche, el móvil sigue saliendo en la esquina como antes.

---

## 12/12/2026 — P3-23 y P3-24: pistola con las dos manos, linterna y nada de manos flotando

- En primera persona ya no se ven manos si no llevas nada. Las manos suben desde abajo cuando sacas algo.
- Tecla 1: sacar o guardar la pistola. Se coge siempre con las dos manos (la izquierda la abraza por debajo). K dispara (si está guardada, la saca).
- Tecla L: encender o apagar la linterna. Va en la mano izquierda y su haz de luz alumbra hacia donde miras (también desde la vista de arriba). Si llevas pistola y linterna a la vez, la linterna va cruzada por debajo.
- Ojo: de noche, con la linterna encendida, los infectados te ven desde más lejos.
- Al dar un puñetazo (F) aparece el puño derecho.
- Desde arriba, la pistola del personaje solo se ve si la has sacado.
- La mano izquierda ahora es un espejo hecho en Blender (antes salía negra con poca luz).
- Se guarda en la partida si llevabas la pistola o la linterna.

---

## 12/12/2026 — PS-01 Otros supervivientes por el mapa

- Ya no estás sola: salen 3 personas vivas (Marta, Tomás y Lucía) fuera de las casas, lejos de donde empiezas.
- Pasean, se paran a rebuscar comida, huyen corriendo si ven un infectado cerca y de noche se esconden.
- Si te acercas se paran a mirarte, y llevan su nombre encima. Con E les hablas y te dicen una frase (pistas sobre la gasolinera, Los Cuervos, la radio...). La conversación con opciones será PS-02.
- Usan el mismo modelo que el protagonista con otra ropa (cada uno su color, con o sin gafas y sin el dibujo de la camiseta).
- Para cambiar nombres, colores, frases o cuántos salen: datos/supervivientes.gd.
- De momento los infectados no van a por ellos y no se guardan en la partida (al continuar vuelven a salir).
- Probado: aparecen, pasean, huyen de un infectado, se paran a mirarte y hablan. Combate y continuar partida siguen bien.

---

## 12/12/2026 — P3-20, P3-21 y P3-22: coche en primera persona, brazos nuevos y pantalla completa

- Arreglo importante: las cajas redondeadas de P3-19 tenían las caras del revés (algunas paredes y muebles se veían raros). Ya está corregido.
- P3-20: dentro del coche, la tecla V pone la vista desde el asiento del conductor. Hay salpicadero, relojes que se encienden (la aguja marca la velocidad), retrovisor, palanca de cambios, asientos y techo tapizado. El volante gira al girar y las manos van agarradas a él. La cámara mira un poco hacia donde giras y tiembla un poco con el motor. El techo del coche es un poco más alto para que quepa la cabeza.
- P3-21: brazos nuevos hechos en Blender (_referencias/blender/brazos_fp.py → assets/personaje/brazos_fp.glb): antebrazo con forma, mano con dedos, dos posturas (agarrando y puño). Se balancean al andar, respiran en reposo y se retrasan un poco al girar. Puñetazo con el puño cerrado; la pistola se sujeta con las dos manos y da un culatazo al disparar. Tienen su propia luz suave para que de noche no se vean quemados.
- P3-22: pantalla completa con F11, Alt+Intro o Cmd+Ctrl+F (también en Opciones). Ahora la imagen y los textos se adaptan al tamaño de la pantalla.
- Ojo: dentro del editor de Godot el juego se ve "incrustado" en la pestaña Juego y ahí no puede ponerse en pantalla completa. Hay que desactivar "Incrustar juego" en esa pestaña.
- Probado: coche en primera persona, disparo, puñetazo, primera persona andando, desmontar, combate, continuar partida.

---

## 11/12/2026 — P3-19 Gráficos más reales

- Colores "de cine" (AgX): las zonas muy iluminadas ya no se queman a blanco y los colores quedan más naturales. Un poco más de contraste y menos saturación.
- Luz rebotada (SSIL): una pared iluminada tiñe un poco lo que tiene al lado.
- Niebla con volumen: de noche y con niebla o lluvia se ven los conos de luz de farolas y lámparas.
- Dentro de casa, en primera persona, ya casi no hay bruma: la habitación se ve limpia.
- Bordes suaves (antialiasing 4x en calidad alta).
- Todas las cajas del juego (muebles, puertas, tablas, atrezo) tienen ahora los cantos redondeados, para que no parezca todo hecho de cubos.
- En calidad baja se apagan la luz rebotada y la niebla con volumen, para que vaya fluido.
- Probado: construir, ventanas, coche, saltar valla, romper, luces. Todo funciona igual.

---

## 2026-12-11 · Arma de pruebas (pedido por Conie)
- **Qué cambió:** el personaje lleva una **pistola** en la mano derecha. Con la tecla **K** estira el brazo, dispara hacia donde mira y el infectado que tenga delante (hasta 20 m, sin paredes en medio) cae de un tiro. Hay fogonazo y una estela de la bala. **Balas infinitas.**
- En primera persona también se ve la pistola en la mano.
- **Es solo para probar el juego.** Se quita poniendo `ARMA_DE_PRUEBAS` en `false` en `scripts/3d/mundo_3d.gd`. Las armas de verdad (munición escasa, ruido que atrae infectados) son la tarea P4-04.
- **Sonido:** el juego todavía no tiene sonido. Es la tarea P5-04.
- **Probado:** un infectado a 6 m cae de un disparo. Hay fotos del disparo desde fuera y en primera persona.

## 2026-12-11 · P3-15 a P3-18: rótulo de inicio, móvil, radio y coche blindado (pedido por Conie)
- **P3-15 · Rótulo de inicio:**
  - Al empezar una partida nueva, la pantalla sale de negro con el texto **"Hoy es el día 1 desde que el mundo se fue a la mierda."** y debajo "La radio de casa todavía funciona. Quizá no estás solo.".
  - Al cargar una partida: "Día N desde que el mundo se fue a la mierda. Sigues vivo.".
  - **Cada amanecer** sale arriba el día nuevo con una frase distinta ("Anoche se oyeron disparos a lo lejos. Alguien más resiste."...).
- **P3-16 · Móvil viejo (tecla M):**
  - Un móvil de los de antes (marca inventada "TOKO") sube desde abajo a la derecha. En su pantallita verde se ve la **hora**, el **día**, el **tiempo que hace** y la **batería** (baja con los días). Dice "Sin red".
  - Tiene **mensajes** que llegaron antes del apagón, todos pistas de que hay gente viva (el súper del barrio, el campamento de la gasolinera, "los de las motos"...). Con la tecla **N** pasas al siguiente.
  - Archivo nuevo: `scripts/movil.gd`. Los mensajes se cambian ahí, en la lista MENSAJES.
- **P3-17 · Radio:**
  - En la habitación más cercana a donde empiezas hay una **mesita con una radio de pilas**. Con **E** se escucha una emisión (sale abajo, en texto).
  - Cada día hay emisiones nuevas que cuentan la historia: el ejército se fue, gente en el polideportivo, un **campamento en la gasolinera del norte** y un grupo peligroso, **Los Cuervos**, con motos y coches blindados. Cuando ya lo has oído todo ese día: "shhh... krrr... vuelve mañana".
  - Lo que ya has oído se guarda con la partida. Archivo nuevo: `scripts/3d/radio_3d.gd` (las emisiones están en la lista EMISIONES).
- **P3-18 · Coche blindado estilo Mad Max:** en el modo construcción (B), mira al coche y pulsa E:
  - **Nivel 1, tablas y chapas** (6 madera, 12 clavos, 2 chatarra): tablas cruzadas en las ventanas, rejilla en el parabrisas, chapas oxidadas atornilladas en las puertas y una rueda de repuesto en el techo. Los infectados casi no lo frenan al atropellarlos.
  - **Nivel 2, ariete con pinchos** (4 madera, 8 clavos, 4 chatarra): una cuña de madera y chapa con pinchos delante. Atropellar hace el **doble de daño** y aparta a los infectados.
  - El blindaje se guarda con la partida. Los costes están en `datos/construcciones.gd` (lista BLINDAJE).
- **Probado:** Godot 4.7.2 sin errores.
  - Fotos del rótulo, del móvil, de la radio y del coche con los dos niveles de blindaje.
  - Prueba de escuchar dos emisiones seguidas.
  - Prueba de blindar sin materiales y con materiales, y que el blindaje se guarda.
  - Las pruebas antiguas (coche, construcción, mesa, ventanas, menú y guardado) siguen bien.
- **Siguiente:** la Fase 3B, "Otros supervivientes" (gente por el mapa, hablar, aliarse, territorio).

## 2026-12-11 · P3-14 Personaje de Blender en el juego
- **Qué cambió:** el personaje del juego ahora es el modelo hecho en Blender (`assets/personaje/personaje.glb`), el mismo de la página 3D, con su esqueleto:
  - cuerpo, manos y cara de una pieza;
  - pelo rizado, gafas, bigote y barba;
  - camiseta, pantalón de bolsillos, calcetines y botas;
  - mochila, taza, walkie y reloj.
- **Animaciones:** las mismas de antes (andar, correr, agacharse, rodar, saltar vallas, golpear y morir). El script las calcula sobre un "muñeco guía" invisible y cada fotograma copia su postura a los huesos del modelo.
- Si algún día falta el archivo .glb, el juego vuelve a usar el muñeco hecho con formas.
- **Para cambiar el personaje:** el programa de Blender que lo crea está en `_referencias/blender/personaje.py`.
- **La primera vez que abras el proyecto, Godot tarda unos segundos** en importar el modelo (son 5 MB).
- **Probado:** Godot 4.7.2 sin errores. Fotos andando, agachado, rodando y golpeando. Las pruebas de saltar vallas, combate, primera persona, menú y guardado siguen bien.

## 2026-12-11 · P3-13 Personaje nuevo (diseño de Conie)
- **Qué cambió:** el muñeco 3D ahora es el personaje de la hoja de diseño de Conie (guardada en `_referencias/personaje_conie.png`):
  - **Cuerpo:** grandote, con barriga (se le asoma un poco la tripa), y brazos al aire con manga corta.
  - **Cabeza:** cara redonda con papada, **gafas de pasta negra**, **bigote** y **pelo rizado** oscuro.
  - **Ropa:** **camiseta blanca** sucia con manchas de sangre y **pantalón corto negro** de bolsillos con dos rayas blancas. Calcetines blancos y zapatillas grises.
  - **Reloj negro** en la muñeca izquierda.
  - **Mochila militar verde** con bolsillos, correas por delante y el parche **"GAMER SURVIVOR"**.
- **Primera persona (V):** ahora se ven sus **brazos con el reloj**. Se mueven al andar y el derecho da el puñetazo (F) o los martillazos al desmontar.
- **El dibujo de la camiseta es otro:** un mando de consola amarillo con cara (`assets/personaje/camiseta.png`, hecho por mí). Pikachu y el logo de Pokémon tienen dueño (Nintendo) y no se pueden meter en un juego sin permiso. Por lo mismo, si algún día ponemos la bebida energética, será de una marca inventada.
- **Lo que aún no se usa de la hoja:**
  - los sprites 2D "desde arriba" (el juego ahora es 3D, así que se usa el muñeco 3D);
  - las armas (bate, pistola, escopeta, cuchillo), que llegarán con la Fase 4;
  - los iconos (linterna, mapa, munición...), que entrarán cuando existan esos objetos.
- **Probado:** Godot 4.7.2 sin errores.
  - Fotos del personaje de frente, de lado y de espaldas, y de los brazos en primera persona.
  - Las pruebas de combate, primera persona, menú y guardado siguen bien.

## 2026-12-11 · P3-11 Arreglos (lluvia y puertas) y P3-12 Luces y fabricar con G (pedido por Conie)
- **Lluvia dentro de casa (arreglado):** antes las gotas se paraban con unas "cajas de choque" de la tarjeta gráfica, que en tu Mac no funcionaban. Ahora cada gota sabe en qué casilla está y desaparece si esa casilla tiene tejado. Funciona igual en cualquier ordenador.
- **Puertas hasta arriba (arreglado):** las puertas son un poco más altas (1,68 m) y encima llevan un **dintel de ladrillo** hasta lo alto de la pared. Ya no queda hueco entre la puerta y el techo.
- **Luces con interruptor:**
  - Cada habitación tiene una **lámpara colgando del techo** y un **interruptor en la pared**, al lado de una puerta.
  - Acércate y pulsa **E: encender la luz / apagar la luz**. La palanquita del interruptor sube y baja y la bombilla da luz cálida.
  - **Ojo:** de noche, con la luz encendida, los infectados de fuera **te ven desde más lejos** (por las ventanas).
  - Las luces encendidas se guardan con la partida.
  - Archivo nuevo: `scripts/3d/luz_habitacion.gd`.
- **Fabricar:** la tecla **G** abre el inventario directamente en la lista **FABRICAR**. También se puede llegar con Tab bajando con las flechas. Se elige la receta con las flechas y se fabrica con E. Las recetas de la mesa de trabajo solo funcionan junto a ella (E en la mesa).
- **Probado:** Godot 4.7.2 sin errores.
  - Fotos con lluvia: fuera llueve y dentro de casa ya no cae ni una gota.
  - Encender una luz con E, de noche con la luz encendida "se te ve" y la luz se guarda.
  - G abre FABRICAR y las puertas siguen girando.
  - Las pruebas antiguas (barricadas, ventanas, mesa, recetas, menú y guardado) siguen bien.
- **Duda para Conie:** ¿qué cosas quieres poder fabricar? Ahora hay venda, clavos y botiquín.

## 2026-12-11 · P3-09 Techos y P3-10 Clima (pedido por Conie)
- **Techos:** todas las casas tienen **tejado plano**, con láminas, humedades, tubos de ventilación, aparatos de aire y chapas sueltas.
  - **Vista de arriba:** ves los tejados de las casas. Cuando **entras** en una casa, o una casa te tapa, su tejado **desaparece** para que veas dentro.
  - **Primera persona:** dentro de casa ves el **techo**. Por eso dentro está más oscuro y la luz entra por las ventanas.
  - Textura nueva del tejado: `assets/texturas/tejado.png` (hecha por mí con código, sin licencias de nadie). Archivo nuevo: `scripts/3d/techo_3d.gd`.
- **Clima que va cambiando** (archivo nuevo `scripts/clima.gd`): cada 3 a 8 horas del juego el tiempo cambia poco a poco (unos 40 minutos del juego) entre:
  - **Despejado** · **Nublado** (menos sol, más sombras de nubes)
  - **Niebla** (bruma espesa pegada al suelo; en primera persona casi no ves a lo lejos)
  - **Lluvia** (gotas que caen y no entran en casa; los infectados te **oyen menos** porque la lluvia tapa tus ruidos)
  - **Tormenta** (lluvia, cielo muy oscuro y **relámpagos** que iluminan todo de golpe)
  - El clima sale arriba a la derecha, junto a la hora ("Día 1 · 15:03 · Día · Lluvia"), y avisa al cambiar ("Empieza a llover..."). Con tormenta la linterna se enciende un poco aunque sea de día.
  - Se guarda con la partida. Para que salga más o menos un clima, cambia `probabilidad` en `scripts/clima.gd`.
- **Probado:** Godot 4.7.2 sin errores.
  - Fotos de la lluvia (por fuera y desde dentro, en primera persona, sin agua dentro de casa) y de la niebla (desde arriba y en primera persona).
  - Una prueba pasa 3 días seguidos y salen los 5 climas.
  - Hay relámpagos y el clima se guarda y se carga.
  - Las pruebas antiguas (ventanas, infectados, primera persona, desmontar, menú y guardado) siguen bien.
- **Duda para Conie:** ¿te gustan los tejados planos o los prefieres inclinados (a dos aguas)?

## 2026-12-11 · Arreglo: las puertas no giraban
- **Qué pasaba:** desde la tarea P3-03, las puertas se abrían y cerraban de golpe, sin girar. Lo encontró Conie.
- **Por qué:** al añadir que los infectados rompan puertas, borré sin querer la parte de `scripts/3d/puerta_3d.gd` que hace girar la hoja.
- **Arreglado:** la he vuelto a poner. Ahora una prueba abre y cierra una puerta y comprueba que gira (-90° abierta, 0° cerrada) en tres mapas distintos.

## 2026-12-11 · P3-07 Ventanas (pedido por Conie)
- **Qué cambió:** las casas tienen **ventanas**: pared hasta la cintura, cristal con marco de madera, alféizar de piedra y pared encima. En los mapas al azar se abren solas en las paredes de fuera. En el mapa fijo hay 10, y en `datos/mapa.gd` se ponen con la letra **O**.
  - **Se ve a través:** entra la luz del sol y los infectados de fuera **te pueden ver** por el cristal.
  - **Los infectados las rompen:** si te han visto o vienen en horda, rompen el cristal (aguanta 3 golpes, saltan cristales) y luego **trepan** por la ventana.
  - **Tú puedes saltar** por una ventana rota con Espacio, como las vallas.
  - **Tapiarlas:** con la **Barricada** (B, Q hasta "Barricada", mirar a la ventana y E). Las tablas tapan el hueco del cristal y vale igual con la ventana entera o rota. Si los infectados rompen las tablas, luego van a por el cristal.
  - Se guarda con la partida qué ventanas están rotas.
- **Archivo nuevo:** `scripts/3d/ventana_3d.gd`.
- **Probado:**
  - un infectado de fuera te ve por el cristal, lo rompe en unos 4 s y entra;
  - tú saltas por la ventana rota;
  - tapiarla, y que no deja poner una valla en una ventana;
  - guardar y cargar.

  También se probaron tres mapas al azar (de 37 a 57 ventanas cada uno) y que las pruebas antiguas siguen bien.

## 2026-12-11 · P3-08 Cámara en primera persona (pedido por Conie)
- **Qué cambió:** con la tecla **V** cambias entre la vista de arriba y la vista desde los ojos del personaje. Sin ratón:
  - **W / S:** avanzar y retroceder hacia donde miras.
  - **A / D:** girar.
  - Shift corre, Ctrl se agacha (la cámara baja), Espacio salta vallas y ventanas rotas, y E, F, B y Tab funcionan igual.
- En primera persona **no te ves a ti mismo**, las paredes no se bajan, el desenfoque de lo lejano se quita y hay más **bruma**, para que no se vea el final del mapa y dé más miedo.
- **Al conducir** se usa siempre la vista de arriba. **Al morir** vuelve sola a la vista de arriba para ver la escena.
- **Probado:** W avanza unos 4 m en 1 s, A gira sin moverse, S retrocede, y al volver con V todo queda como antes.
- **Dudas para Conie:**
  1. ¿Giras bien de rápido con A/D o lo prefieres más lento o más rápido? Está en `GIRO_PRIMERA_PERSONA`, en `scripts/3d/jugador_3d.gd`.
  2. Las casas no tienen techo, así que en primera persona se ve el cielo. ¿Quieres techos (que desaparezcan en la vista de arriba)?

## 2026-12-11 · P3-06 Desmontar muebles
- **Qué cambió:** en el modo construcción (B), si miras a un mueble de la casa sale "E: desmontar ...". Al pulsar E el personaje empieza a dar martillazos: saltan astillas y aparece abajo una barra de progreso.
  - **Tarda unos segundos y hace ruido:** los infectados cercanos lo oyen.
  - **Si te mueves, paras.**
  - Al terminar, el mueble desaparece, su sitio queda libre y te llevas sus materiales. Lo que no cabe en la mochila cae al suelo.
- **Qué da cada mueble:**

  | Mueble | Tiempo | Da |
  |---|---|---|
  | Armario | 5 s | 4 madera, 2 clavos |
  | Cajonera | 4 s | 2 madera, 2 clavos, 1 chatarra |
  | Cama | 6 s | 3 madera, 1 chatarra, 2 trapos |
  | Sofá | 5 s | 1 madera, 2 chatarras, 2 trapos |
  | Estantería | 4 s | 3 madera, 1 clavo |
  | Mesa con sillas | 5 s | 4 madera, 2 clavos |
  | Cajas de cartón | 2 s | 1 trapo |

  Todo esto se cambia en `datos/muebles.gd` (lista DESMONTAR).
- **Armarios y cajoneras:** primero hay que registrarlos (E fuera del modo construcción), para no perder lo que llevan dentro.
- Los muebles desmontados se guardan con la partida.
- **Cómo probarlo:** registra un armario, pulsa B, míralo y pulsa E. Espera 5 segundos sin moverte.
- **Probado:** Godot 4.7.2 sin errores. La prueba comprobó:
  - que un armario sin registrar no se deja desmontar, y registrado sí (da 4 madera y 2 clavos y libera la casilla);
  - que al moverte paras de desmontar la cama;
  - guardar y cargar.

  Además se probaron tres mapas al azar y las pruebas de la mesa, la construcción y el guardado.
- **Con esto se acaba la Fase 3 (construcción y fabricación).** La siguiente es la Fase 4 (comida y armas).

## 2026-12-11 · P3-05 Mesa de trabajo
- **Qué cambió:**
  - En el modo construcción (B) hay una pieza nueva: **Mesa de trabajo** (6 madera + 10 clavos). Pulsa Q hasta que salga. Tiene martillo, sierra y tornillo de banco encima.
  - Al acercarte sale **"E: usar mesa de trabajo"**. Con E se abre el inventario ya colocado en las recetas de la mesa.
- **Recetas que solo se hacen junto a la mesa** (en la lista ponen "(mesa de trabajo)"):
  - 1 chatarra → 5 clavos (antes se podía hacer en cualquier sitio)
  - 2 vendas + 1 trapo → **Botiquín**, un objeto nuevo que cura 60 de salud
- Si estás lejos de la mesa, la receta sale en gris y te avisa: "hay que estar junto a una mesa de trabajo".
- Los infectados también pueden romper la mesa si les corta el paso.
- **Para que una receta pida mesa:** añade `"mesa": true` en `datos/recetas.gd`.
- **Cómo probarlo:** consigue 6 maderas y 10 clavos. B, Q hasta "Mesa de trabajo", E. Sal con B, acércate a la mesa y pulsa E.
- **Probado:** Godot 4.7.2 sin errores. La prueba comprobó:
  - construir la mesa y el aviso "E: usar mesa de trabajo";
  - que con E se abre el inventario en la receta correcta, sin comerte nada sin querer;
  - fabricar clavos y un botiquín;
  - que lejos de la mesa no deja fabricarlos;
  - que la mesa se guarda con la partida.

## 2026-12-11 · P3-04 Recetas para fabricar
- **Qué cambió:**
  - En el **inventario (Tab)** hay una lista nueva debajo de la mochila: **FABRICAR**. Baja con las flechas hasta una receta y pulsa **E**.
  - Cada receta dice qué necesita y cuánto tienes: en verde si te llega y en rojo si te falta.
- **Objetos nuevos** (con su dibujo):
  - **Trapo:** sale en armarios y cajoneras.
  - **Chatarra:** sale en cajoneras.
  - **Venda:** se usa como la comida (E en el inventario) y cura 25 de salud.
- **Recetas por ahora:**
  - 2 trapos → 1 venda
  - 1 chatarra → 5 clavos
- **Para añadir recetas:** `datos/recetas.gd` (qué sale, cuántos y qué gasta). Los objetos nuevos se añaden en `datos/objetos.gd`, y su dibujo en `assets/objetos/`.
- Si lo fabricado no cabe en la mochila, lo dejas en el suelo a tus pies.
- **Archivo nuevo:** `datos/recetas.gd`.
- **Cómo probarlo:** registra armarios y cajoneras hasta tener 2 trapos. Abre el inventario con Tab, baja hasta "Venda" y pulsa E.
- **Probado:** Godot 4.7.2 sin errores. La prueba comprobó:
  - moverse con las flechas entre la mochila y las recetas;
  - fabricar una venda y clavos;
  - que sin ingredientes no deja fabricar;
  - curarse con la venda (de 50 a 75 de salud).

  La prueba antigua del inventario sigue bien.
- **Idea para Conie:** ¿qué te gustaría poder fabricar? (por ejemplo: antorcha, garrote, trampa con clavos...).

## 2026-12-11 · P3-03 Los infectados rompen lo que construyes (y las puertas)
- **Qué cambió:**
  - Un infectado que **te persigue** o que va **en horda** ya no se queda atascado: si lo que le corta el camino es una valla, un muro, una barricada o una **puerta cerrada**, se pone a golpearlo con los brazos en alto. Saltan astillas y aparece encima una **barrita de vida**, que pasa de verde a roja.
  - Cuando se rompe:
    - una valla, un muro o una barricada desaparece y deja **1 madera** en el suelo (sale el aviso "¡Los infectados han roto tu valla!");
    - una puerta **cae al suelo** y el hueco queda abierto para siempre. En ese hueco puedes poner una barricada.
  - Si rodear es corto, prefieren rodear. Solo rompen cuando el rodeo es largo o no hay otro camino.
  - Los que **pasean tranquilos no rompen nada**. Solo rompen si te han visto o si van en horda.
- **Cuánto aguantan** (cada golpe quita 10, más o menos un golpe por segundo):

  | Pieza | Vida |
  |---|---|
  | Valla | 60 |
  | Barricada | 120 |
  | Muro | 150 |
  | Puerta normal | 80 |

  Una puerta con barricada aguanta 120 + 80. Los valores se cambian en `datos/construcciones.gd`.
- **Reparar:** en el modo construcción (B), mira a una pieza dañada y pulsa **R**. Cuesta poco:

  | Pieza | Reparar cuesta |
  |---|---|
  | Valla | 1 madera + 2 clavos |
  | Barricada | 1 madera + 3 clavos |
  | Muro | 2 maderas + 4 clavos |

  Abajo se ve la vida que le queda. Si desmontas una pieza dañada, recuperas menos material.
- Se guardan con la partida la vida de cada pieza y las puertas golpeadas o rotas.
- **Archivo nuevo:** `scripts/3d/barra_vida_3d.gd` (la barrita de vida).
- **Cómo probarlo:**
  1. Rodéate de vallas al anochecer, deja que un infectado te vea y mira cómo las golpea.
  2. Luego entra en el modo construcción y repara con R.
- **Probado:** Godot 4.7.2 sin errores. Las pruebas comprobaron:
  - que un infectado rompe una valla de un cerco y te alcanza;
  - que una horda rompe una barricada y luego la puerta, y entra;
  - que uno que pasea no rompe nada;
  - reparar con R;
  - guardar y cargar (vida de las piezas, puerta rota).

  Las pruebas antiguas siguen bien, salvo una que esperaba que una puerta cerrada parase para siempre a un infectado que te persigue. Ese cambio es a propósito: si no, las barricadas no servirían para nada.
- **Duda para Conie:** ¿te gusta que puedan **echar abajo las puertas** si te han visto? Si prefieres que una puerta cerrada les pare siempre, cambia `LOS_INFECTADOS_ROMPEN_PUERTAS` a `false` en `scripts/3d/mundo_3d.gd` (o dímelo).

## 2026-12-11 · P3-02 Barricadas en las puertas
- **Qué cambió:** en el modo construcción (B) hay una pieza nueva, la **Barricada** (3 madera + 6 clavos). Se elige pulsando Q hasta que salga.
  - Ponte delante de una **puerta cerrada**, mira hacia ella y pulsa E: quedan tablas clavadas por las dos caras.
  - Una puerta atrancada **no se puede abrir**: ni tú ni los infectados.
  - Para quitar las tablas: B, mira a la puerta y E. Recuperas la madera y los clavos.
- **Avisos que salen:**
  - en una puerta abierta: "Cierra la puerta para poder atrancarla";
  - una valla o un muro en una puerta: "En las puertas solo se puede poner una barricada".
- Las barricadas se guardan con la partida.
- **Ventanas:** el juego todavía no tiene ventanas (las casas solo tienen paredes y puertas), así que de momento las barricadas solo van en las puertas. Ver la duda de abajo.
- **Cómo probarlo:** consigue 3 maderas y 6 clavos, ve a una puerta cerrada, B, Q hasta "Barricada" y E. Sal con B e intenta abrir la puerta con E.
- **Probado:** Godot 4.7.2 sin errores. Una prueba comprobó:
  - poner la barricada con y sin materiales;
  - que la puerta no se abre;
  - que los infectados no pasan;
  - desmontarla;
  - que en una puerta abierta no deja ponerla;
  - guardar y cargar.
- **Duda para Conie:** ¿quieres que las casas tengan **ventanas**? Dejarían ver el exterior, y los infectados podrían colarse por ellas si no las atrancas. Si te gusta la idea, la apunto como tarea nueva.

## 2026-12-11 · P3-01 Modo construcción
- **Qué cambió:** con la tecla **B** entras en el modo construcción. Ves una cuadrícula en el suelo y, en la casilla de delante del personaje, la pieza en transparente: **verde** si se puede poner ahí y **roja** si no. Abajo se explica el motivo, por ejemplo "Te falta: 2 madera" o "hay algo en medio".
- **Piezas:**
  - **Valla de madera** (2 madera + 4 clavos): frena a los infectados, pero tú puedes saltarla con Espacio.
  - **Muro de tablas** (4 madera + 8 clavos): alto, no lo atraviesa nadie.
- **Teclas (todo con teclado):** WASD para moverte y elegir la casilla (se construye hacia donde miras) · **E o Intro**: colocar · **R**: girar · **Q**: cambiar de pieza · **B**: salir.
- **Si te equivocas:** pon la cuadrícula sobre una pieza tuya y pulsa E para **desmontarla**. Recuperas todos los materiales.
- Los infectados ya no pueden pasar por donde construyes: buscan otro camino. Las piezas se guardan con la partida.
- **Para añadir piezas nuevas:** `datos/construcciones.gd` (nombre, coste, si se puede saltar...) y su dibujo en `scripts/3d/construccion_3d.gd`.
- **Archivos nuevos:** `datos/construcciones.gd`, `scripts/3d/construccion_3d.gd`, `scripts/3d/modo_construccion.gd`.
- **Cómo probarlo:** registra armarios para conseguir madera y clavos, pulsa B, mira hacia una casilla libre y pulsa E.
- **Probado:** Godot 4.7.2 sin errores. Una prueba automática comprobó:
  - que sin materiales no deja construir, y con materiales sí (y se gastan);
  - que la valla se puede saltar y el muro no;
  - que el camino de los infectados rodea lo construido;
  - que al desmontar recuperas los materiales;
  - que lo construido se guarda y se carga.
  Las pruebas antiguas (vallas, coche, golpes, inventario, menú y guardado) siguen funcionando.
- **Aún no:** los infectados todavía no rompen lo que construyes. Eso es la tarea P3-03.

## 2026-12-11 · P2-08 Guardar y cargar partida
- **Qué cambió:**
  - En el **menú de pausa (Esc)** hay un botón nuevo, **"Guardar partida"**. Debajo sale "Partida guardada", o por qué no se pudo (por ejemplo, si vas en el coche: "Bájate del coche para guardar").
  - **Guardado automático cada amanecer** (sale "Amanece... (partida guardada)").
  - En el **menú principal**, si hay una partida guardada, aparece arriba **"Continuar partida (Día 3 · 21:40)"**, ya elegido. Con Intro sigues donde lo dejaste.
- **Qué se guarda:** el barrio (se vuelve a construir el mismo a partir de su número), el día y la hora, salud, hambre, sed y energía, la mochila, dónde estás, qué puertas están abiertas, qué muebles ya registraste, los objetos que hay en el suelo (también los que tiraste), los infectados (dónde están y su salud, y si iban en horda), el coche y cuántas noches han pasado.
- **Al morir, la partida guardada se borra:** es como los juegos de supervivencia "de una sola vida". Si prefieres poder volver a la última partida guardada, cambia `BORRAR_AL_MORIR` a `false` en `scripts/partida.gd` (o dímelo y lo hago).
- **Arreglo importante:** el generador de mapas no era del todo repetible (los muebles podían cambiar de sitio con el mismo número de mapa). Ahora el mismo número da siempre exactamente el mismo barrio. Esto también arregla repetir un mapa con `SEMILLA_FIJA`.
- **Archivo nuevo:** `scripts/partida.gd`. La partida se guarda en tu ordenador (`user://partida.cfg`, en la carpeta de datos de Godot).
- **Cómo probarlo:** empieza una partida, recoge cosas, abre puertas y registra algún mueble. Pulsa **Esc → Guardar partida → Menú principal** y luego **Continuar partida**: todo debe estar igual.
- **Probado:** Godot 4.7.2 sin errores. Una prueba guardó y cargó en dos arranques distintos del juego y comparó barrio, hora, hambre, mochila, posición, puertas, muebles, infectados y objetos: todo igual. Otra prueba comprobó el botón "Continuar partida", el botón "Guardar partida" de la pausa y que al morir se borra la partida guardada.
- **Duda para Conie:** ¿te gusta que al morir se pierda la partida (una sola vida), o prefieres poder volver al último guardado?

## 2026-12-11 · P2-07 Oleadas nocturnas
- **Qué cambió:** al caer la noche (21:00) sale el aviso **"¡Se acerca una horda de N infectados a tu refugio!"**. Aparece un grupo de infectados por los **bordes del mapa**, siempre lejos de ti, y van **todos juntos hacia tu refugio**.
  - El **refugio** es la casa donde empiezas la partida: la horda va hasta su puerta y se queda rondando por allí.
  - **Cada noche la horda es más grande:** 4 infectados la primera noche, 7 la segunda, 10 la tercera... hasta un máximo de 18. Nunca habrá más de 30 infectados a la vez, para que el juego vaya fluido.
  - Si por el camino te ven o te oyen, dejan la horda y van a por ti.
  - **Si cierras la puerta de tu refugio, no pueden entrar** (todavía no saben romper puertas). Eso llegará con las barricadas de la fase 3: los infectados golpearán puertas y barricadas, y tú podrás repararlas.
  - Si empiezas la partida de noche (Opciones → Hora de inicio), la primera horda llega a los 15 segundos.
- **Para ajustar:** cuántos llegan la primera noche, cuántos más cada noche y los máximos están al principio de `scripts/3d/mundo_3d.gd` (`HORDA_BASE`, `HORDA_POR_NOCHE`, `HORDA_MAXIMO` y `ENEMIGOS_MAXIMO`).
- **Cómo probarlo:** pulsa ▶, entra en tu casa (la de delante de donde empiezas) y cierra la puerta con **E**. Mantén pulsada la **T** hasta que se haga de noche y verás el aviso. Abre la puerta para ver cómo llegan.
- **Probado:** Godot 4.7.2 sin errores. Una prueba automática comprobó que de noche aparecen 4 infectados que se acercan al refugio (de 50 m a 21 m en 20 segundos) y que la segunda noche llegan 7 más. También saqué una captura de la horda llegando a la puerta.
- **Duda para Conie:** ¿quieres que las hordas también se vayan al amanecer (que desaparezcan) o que se queden por el barrio? Ahora se quedan.

## 2026-12-11 · T-01 Herramientas del stack + más opciones (pedido por Conie)
- **Aviso:** esta mañana la **tarea programada diaria** hizo el menú (P2-06d) mientras yo, en el chat, empezaba a hacer otro. **Me he quedado con el suyo**, que está muy bien, y encima he añadido lo que aportaba el mío. No se ha borrado nada de su trabajo.
- **Lo que he usado de `stack-para-compartir.md`:**
  - **Física Jolt** (viene dentro de Godot): choques más sólidos. Comprobé que vallas, puertas, coche, infectados y combate funcionan igual que antes.
  - **Fuente Chakra Petch** (Google Fonts, licencia OFL) en todos los menús: títulos, botones, opciones y créditos. Está en `assets/fuentes/`.
  - **Esquinas en chaflán** (cortadas en diagonal) en paneles y botones de los menús.
  - **Hierba por trozos con `visibility_range`:** la hierba se divide en trozos de 8 × 8 casillas y los que quedan lejos de la cámara no se dibujan. Gasta menos.
  - **`CREDITOS.md`:** autor, enlace y licencia de todo lo que viene de fuera (Godot, Jolt y la fuente), anotado el mismo día. Los créditos del menú ya incluyen Jolt y la fuente.
  - **`TECNOLOGIAS.md`:** qué se ha adoptado, qué queda para más adelante (sonido, música por capas, idiomas, Steam...) y qué se descartó y por qué.
  - **No he podido usar** Poly Haven, ambientCG, Freesound ni itch.io (KayKit): mi entorno no puede descargar de esas webs. Lo de GitHub, como las fuentes de Google, sí funciona. Si algún día quieres texturas escaneadas de Poly Haven, se pueden permitir esas webs en Ajustes → Capacidades de Claude.
- **Opciones nuevas** en el menú (debajo de las que ya había):
  - **Calidad gráfica:** Alta o Baja (para ordenadores más lentos). La baja quita las sombras suaves de las esquinas, el desenfoque de lejos y las sombras de las farolas, y pone menos hierba.
  - **Duración del día:** Corto (8 min), Normal (12 min) o Largo (24 min).
  - **Mapa:** "Nuevo en cada partida" o "Siempre el mismo" (el mapa fijo de `datos/mapa.gd`).
  - Se aplican al empezar una partida nueva y se guardan solas.
- Arreglé que, en Opciones, la flecha abajo pudiera saltar a un botón del menú de detrás. También acorté la línea de teclas de arriba para que quepa entera.
- **Cómo probarlo:** pulsa ▶ y entra en **Opciones**. Cambia "Calidad gráfica" (Intro), "Duración del día" (←/→) y "Mapa" (Intro), pulsa **Esc** y luego **Nueva partida**.
- **Probado:** Godot 4.7.2 sin errores. Repetí con Jolt las pruebas automáticas de saltar vallas, conducir, combate, puerta e infectado, inventario con teclado y zoom. Además, una prueba recorrió las opciones nuevas con el teclado y comprobó que la partida usa lo elegido.

## 2026-12-11 · P2-06d Menú principal y menú de pausa (pedido por Conie; también cubre la P5-05)
- **Qué cambió:** el juego ya no empieza directamente en la partida, sino en un **menú principal** con un fondo de noche: luna, estrellas que parpadean, casas en ruinas, niebla y una farola que falla de vez en cuando.
  - **Nueva partida:** fundido a negro, "Inventando un barrio nuevo..." y empieza el juego.
  - **Opciones:** **volumen** general, **pantalla completa** (Sí / No) y **hora de inicio** de la partida (de 00:00 a 23:00; al lado pone si es día, noche, amanecer o atardecer). Se guardan solas en tu ordenador y se recuerdan al volver a abrir el juego. Ahora mismo el juego aún no tiene sonidos, así que el volumen se notará cuando lleguen (tarea P5-04).
  - **Créditos:** idea de Conie, programación de Conie y Claude, y Godot Engine. Se completarán en la tarea T-01 (archivo de créditos y licencias).
  - **Salir:** cierra el juego.
- **Menú de pausa:** durante la partida, pulsa **Esc** (o **P**). El juego se para del todo (reloj, hambre, infectados...). Tiene **Continuar**, **Opciones**, **Menú principal** y **Salir del juego**, y abajo un resumen de las teclas. Esc otra vez vuelve al juego.
  - Si tienes el **inventario abierto**, Esc lo cierra (no pausa).
  - En la pantalla de **"HAS MUERTO"**, Esc te lleva al menú principal (Intro o R siguen empezando otra partida).
- **Todo se maneja con el teclado:** flechas o **W/S** para elegir, **A/D** o flechas izquierda/derecha para cambiar un valor, **Intro, Espacio o E** para aceptar y **Esc** para volver. El ratón también funciona.
- **La hora de inicio** ya no se cambia en `scripts/reloj.gd`: ahora se elige en Opciones.
- **Archivos nuevos:** `escenas/menu_principal.tscn` (la escena con la que arranca el juego), `scripts/menus/` (menú principal, pausa, opciones y `estilo_menu.gd` con los colores de todos los menús) y `scripts/ajustes.gd` (guarda las opciones; está siempre cargado con el nombre `Ajustes`).
- **Cómo probarlo:** pulsa ▶ en Godot. Verás el menú. Muévete con W/S y pulsa Intro en "Opciones", cambia la hora de inicio a 22:00 con A/D, pulsa Esc y luego "Nueva partida": empezarás de noche. En la partida pulsa **Esc** para pausar.
- **Si quieres probar solo la partida** sin pasar por el menú: abre `escenas/mundo_3d.tscn` en el editor y pulsa **F6** (ejecutar escena actual).
- **Probado:** Godot 4.7.2 sin errores. Una prueba automática con teclas simuladas comprobó: moverse por el menú con W/S, abrir y cerrar Opciones y Créditos con Esc, que la partida empieza a la hora elegida, que Esc pausa y para el reloj, que Esc cierra el inventario sin pausar, Opciones desde la pausa, volver al menú principal desde la pausa y volver al menú tras morir. También saqué capturas del menú, las opciones, los créditos y la pausa.
- **Dudas para Conie:**
  - El lema del menú es **"Sobrevive una noche más."**. ¿Te gusta o prefieres otro?
  - En Créditos he puesto "Programación: Conie y Claude". Dime si quieres cambiar cómo apareces (otro nombre, tu estudio...).

## 2026-12-10 · P2-06c Mapa distinto en cada partida (pedido por Conie)
- **Qué cambió:** cada vez que empiezas una partida (al pulsar ▶ o al volver a empezar tras morir) se **inventa un barrio nuevo**, más grande que antes (72 × 48 casillas):
  - Una **calle** de lado a lado con aceras, **farolas**, el **coche que funciona** cerca de ti y varios **coches abandonados**.
  - **Casas** a los dos lados de la calle, de tamaños distintos, con la puerta mirando a la calle, un **camino de tierra** hasta la acera y casi siempre un **jardín con valla**.
  - Cada casa se divide en **habitaciones** con puertas entre ellas, y cada habitación se amuebla según su tipo: **dormitorio** (cama, armario, cajonera), **salón** (sofá, estantería, alfombra), **cocina** (mesa con sillas, cajonera, armario) o **trastero** (armario, cajas). Hay objetos sueltos por el suelo.
  - **Árboles, arbustos, rocas, barriles, neumáticos y contenedores** repartidos por el exterior.
  - Entre **5 y 8 infectados** por fuera (nunca demasiado cerca de donde empiezas) y, a veces, alguno escondido dentro de una casa.
  - Empiezas siempre delante de la puerta de una casa.
- Abajo a la derecha pone **"Mapa nº 123456"**: es el número del mapa. Si uno te gusta y quieres repetirlo, ponlo en `SEMILLA_FIJA` al principio de `scripts/3d/mundo_3d.gd`.
- **El mapa fijo de antes** sigue en `datos/mapa.gd`. Para volver a usarlo, pon `MAPA_ALEATORIO := false` en `scripts/3d/mundo_3d.gd`.
- **Archivo nuevo:** `scripts/3d/generador_mapa.gd` (explicado paso a paso al principio). Ahí se ajusta el tamaño del barrio, cuántas casas, árboles e infectados hay y qué muebles lleva cada tipo de habitación.
- **Cómo probarlo:** pulsa ▶ varias veces (o muere y pulsa **Intro**): cada vez el barrio es distinto.
- **Probado:** Godot 4.7.2 sin errores. Generé varios mapas, los revisé enteros como texto, comprobé con capturas que se construyen bien en 3D y que se puede entrar en la casa de inicio en tres partidas distintas.

## 2026-12-10 · P2-06b Coche que funciona (pedido por Conie)
- **Qué cambió:** en la calle, a la izquierda del camino de la casa, hay un **coche azul** que funciona (letra **K** en `datos/mapa.gd`). El oxidado sigue siendo decoración.
  - Acércate y pulsa **E: subir al coche**. El personaje desaparece dentro y la cámara se aleja un poco.
  - **W** acelera, **S** frena (y si ya estás parado, va marcha atrás) y **A/D** giran. Las ruedas de delante giran con el volante y todas ruedan al avanzar.
  - **De noche se encienden los faros.**
  - Si **atropellas a un infectado** le haces daño según la velocidad (a tope, lo matas de un golpe). Dentro del coche los infectados **no pueden golpearte**, pero **el motor hace mucho ruido** y te oyen desde lejos.
  - Pulsa **E** otra vez para bajar: sales por el lado que esté libre. Si no hay sitio, te avisa.
- **Para ajustar:** velocidad máxima, aceleración, giro y daño al atropellar están al principio de `scripts/3d/vehiculo_3d.gd`.
- **Cómo probarlo:** pulsa ▶, sal por el camino hasta la calle, ve hacia la izquierda y pulsa **E** junto al coche azul.
- **Probado:** Godot 4.7.2 sin errores. Una prueba automática comprobó subir, acelerar hasta 14 m/s, girar, frenar y bajar. También hice una captura de noche con los faros.
- **Idea para más adelante:** gasolina que se gaste y haya que buscar en el mapa.

## 2026-12-10 · P2-06 Combate y pantalla de muerte
- **Golpear con F** (en vez del clic izquierdo, porque querías jugar sin ratón). El personaje da un puñetazo girando el cuerpo. Daña a los infectados que tengas **delante y cerca** (unos 1,4 m): les quita 25 de salud, así que hacen falta **4 golpes**. Al golpearlos parpadean en rojo y se van un poco hacia atrás, y al morir caen al suelo y desaparecen al rato.
- Cada golpe gasta un poco de energía (8) y hace algo de ruido, así que pelear puede atraer a otros infectados.
- **Truco:** si un infectado va a golpearte, **rueda (Espacio)** para esquivarlo y luego golpea.
- **Muerte:** si la salud llega a 0 (por golpes, hambre o sed), el personaje cae al suelo y sale la pantalla **"HAS MUERTO · Has sobrevivido N días y N horas"**. Con **Intro** o **R** empiezas una partida nueva.
- **Para ajustar:** el daño, el alcance y la espera entre golpes están al principio de `scripts/3d/jugador_3d.gd`.
- **Cómo probarlo:** pulsa ▶, busca un infectado y pulsa **F** cuando esté delante. Para ver la pantalla de muerte, déjate golpear.
- **Probado:** Godot 4.7.2 sin errores. Una prueba automática comprobó los 4 golpes, que el infectado muere, la muerte del jugador, la pantalla final y que Intro empieza una partida nueva.

## 2026-12-10 · P2-05 Primer enemigo: el infectado
- **Qué cambió:** hay **3 infectados** en el mapa (letra **I** en `datos/mapa.gd`): uno a la izquierda de la casa, uno a la derecha y uno cerca de la calle. Tienen piel verdosa, ojos blancos, ropa rota con manchas de sangre y andan torpes, arrastrando una pierna.
- **Cómo se comportan:**
  - **Deambulan** despacio cerca de donde aparecieron.
  - **Te ven** si estás delante de ellos y sin paredes en medio. De día ven hasta unos 11 m y de noche unos 6 m, pero **la linterna te delata** y entonces te ven a unos 8 m. Agachado te ven menos.
  - **Te oyen:** correr se oye a 10 m, andar a 5 m y agachado casi nada. Cuando oyen algo van a mirar, con un **?** amarillo encima.
  - **Te persiguen** cuando te ven, con un **!** rojo encima y los brazos estirados. Van más lentos que tú corriendo y rodean las paredes. Si te pierden de vista unos segundos, se rinden.
  - **Te golpean** si te alcanzan: quitan 12 de salud y la pantalla parpadea en rojo. **Si ruedas (Espacio) en el momento justo, esquivas el golpe.**
  - **No saben abrir puertas ni saltar vallas:** cerrar una puerta o saltar la valla es buena forma de escapar.
- Ya tienen salud y pueden morir; el golpe del jugador llega en la siguiente tarea (P2-06).
- **Para ajustar:** velocidad, distancia de visión, oído y daño están al principio de `scripts/3d/enemigo_3d.gd`.
- **Cómo probarlo:** pulsa ▶ y acércate a uno de los infectados (por ejemplo, el de la derecha de la casa). Prueba a correr cerca para que te oiga, a ir agachado para que no, y a meterte en la casa cerrando la puerta.
- **Probado:** Godot 4.7.2 sin errores. Pruebas automáticas: te persigue y te golpea, no pasa por una puerta cerrada y no te oye si vas agachado.

## 2026-12-10 · 3D-12 Día y noche más visibles (pedido por Conie)
- **Ya existía un ciclo de día y noche** (tarea P2-01), pero costaba notarlo: la partida empezaba a las 19:00 y un día dura 12 minutos reales. Ahora se nota mucho más:
  - **El sol se mueve de verdad:** sale por el este a las 6:00, sube hasta las 13:00 y se pone por el oeste a las 20:00. Al amanecer y al atardecer las sombras se alargan y la luz se vuelve dorada.
  - **Sombras de nubes** que pasan despacio por el suelo durante el día.
  - **Luna** azulada de noche, que también hace sombras suaves.
  - **Luciérnagas** flotando por el exterior de noche.
  - Junto al reloj pone la **fase**: "Día 1 · 16:30 · Día" (Amanecer, Día, Atardecer o Noche). Al cambiar de fase sale un aviso: "Amanece...", "Ya es de día", "Empieza a anochecer..." o "Es de noche. Ten cuidado.".
  - **La partida empieza a las 16:00**, así ves primero el día y en unos 2 minutos empieza el atardecer.
- **Para elegir la hora de inicio:** en `scripts/reloj.gd` cambia `HORA_INICIO` (por ejemplo 22.0 para empezar de noche u 8.0 por la mañana). Allí también está `MINUTOS_POR_SEGUNDO` para que los días duren más o menos. Cuando haya menú principal (tarea P5-05), se podrá elegir desde el menú.
- **Cómo probarlo:** pulsa ▶ y mantén pulsada la **T** para ver pasar un día entero.
- **Probado:** Godot 4.7.2 sin errores; capturas a las 16:30, 19:37, 23:31 y 6:31, y comprobados los avisos de cada fase.

## 2026-12-10 · 3D-11 Saltar vallas (pedido por Conie)
- **Qué cambió:** cuando estás junto a una valla mirando hacia ella, abajo aparece **"Espacio: saltar valla"**. Al pulsar **Espacio**, el personaje la salta: apoya una mano, recoge las piernas y cae al otro lado. Gasta un poco de energía (10).
- Si al otro lado no hay sitio (una pared o un mueble), no salta. Si no hay valla delante, **Espacio** sigue siendo rodar.
- Para que algo más se pueda saltar, basta con meter su cuerpo de choque en el grupo `"valla"` (ver `scripts/3d/atrezo.gd`, función `valla`). La altura y la duración del salto están al principio de `scripts/3d/jugador_3d.gd`.
- **Cómo probarlo:** pulsa ▶, ve hacia la valla de delante de la casa y pulsa **Espacio** mirándola.
- **Probado:** Godot 4.7.2 sin errores; una prueba automática comprobó el aviso, el salto y que sin valla se rueda.

## 2026-12-10 · 3D-10 Mapa más real (pedido por Conie)
- **Paredes:** ahora son **finas**, como las de verdad, y se unen solas en esquinas y cruces. Por fuera son de **ladrillo** y por dentro de **yeso** algo sucio y desconchado, con **zócalo** de madera abajo y un remate arriba.
- **Texturas nuevas de más calidad**, sin píxeles y con relieve (la luz marca juntas, grietas y vetas). Están en `assets/texturas/`: tablones, ladrillo, yeso, hierba seca, tierra, asfalto, acera, madera de muebles, tela y alfombra. El suelo continúa sin cortes entre casillas.
- **Muebles nuevos** (letras en `datos/mapa.gd`):
  - **B** cama (deshecha).
  - **S** sofá con cojines.
  - **E** estantería con libros, algunos caídos.
  - **W** mesa con 4 sillas (una volcada), un plato, una botella y una vela.
  - **R** alfombra.
  - **Z** cajas de cartón.
  - Cama, sofá y estantería se pegan solos a la pared que tengan al lado.
- **Exterior:**
  - **Hierba 3D** que se mueve con el viento.
  - **F** valla de madera (con alguna tabla rota) que se une sola.
  - Una **calle** con acera, bordillo y línea pintada (**_** acera, **=** carretera).
  - **V** farolas que **se encienden de noche** y hacen sombra.
  - **G** barriles oxidados (alguno tumbado), **N** neumáticos y **U** contenedor con bolsas de basura.
  - **Árboles secos** más naturales, con ramas que se dividen y raíces.
  - **Rocas y arbustos** irregulares.
  - El **coche** está ahora en la calle: más detallado, oxidado y con una rueda pinchada.
- **Archivos nuevos:** `scripts/3d/atrezo.gd` (fabrica todas las piezas de decorado) y `scripts/3d/hierba_3d.gd` (la hierba). Cambiados: `scripts/3d/mundo_3d.gd` y `datos/mapa.gd`.
- **Cómo probarlo:** pulsa ▶. Recorre la casa (cada habitación tiene muebles distintos), sal por la puerta hacia la calle y mantén pulsada la **T** para ver las farolas encendidas de noche.
- **Probado:** Godot 4.7.2 sin errores; capturas de día y de noche dentro y fuera de la casa.

## 2026-12-10 · 3D-09 Personaje más realista (pedido por Conie)
- **Qué cambió:** el muñeco de cajas es ahora un superviviente con formas redondeadas:
  - **Cabeza:** gorro de lana rojo, ojos, nariz, orejas y barba corta.
  - **Ropa:** chaqueta verde con cuello alto, cremallera, bolsillos y capucha a la espalda; cinturón con hebilla y bolsita; pantalón; botas con suela; guantes.
  - **Mochila** con bolsillo, solapa, correas por delante y un **saco de dormir** enrollado encima.
  - **Articulaciones de verdad:** caderas, rodillas, hombros, codos y cuello.
- **Animación nueva:**
  - **Andar:** las rodillas se doblan al levantar el pie, los brazos se balancean al revés que las piernas y el tronco gira un poco con cada paso.
  - **Correr:** zancada más larga, codos doblados y el cuerpo inclinado hacia delante.
  - **Parado:** respira.
  - **Agachado:** en cuclillas, con el tronco hacia delante.
  - **Rodar:** se hace una bola mientras da la vuelta.
- **Sombras:** ahora el personaje **hace sombra con el sol**, pero no con su propia linterna (si no, taparía media pantalla de noche).
- Todo está en `scripts/3d/jugador_3d.gd` (función `_construir_muneco`): los colores de la ropa se cambian ahí fácilmente.
- **Cómo probarlo:** pulsa ▶, acerca la cámara con **Z** y camina, corre (**Shift**), agáchate (**Ctrl/C**) y rueda (**Espacio**).
- **Probado:** Godot 4.7.2 sin errores; capturas de cerca andando, corriendo, agachado y rodando.

## 2026-12-10 · 3D-08 Jugar solo con teclado (pedido por Conie)
- **Qué cambió:** el ratón ya no hace falta para nada.
  - El personaje **mira solo hacia donde camina**: norte, sur, este, oeste y diagonales, con **WASD o las flechas**. Si te paras, sigue mirando hacia donde ibas, y si ruedas parado, rueda hacia ahí.
  - **Inventario con teclado:** con **Tab** o **I** se abre. Las **flechas** (o WASD) eligen el hueco, que se marca con un borde dorado. **E** o **Intro** comen o beben, y **Q** tira uno al suelo. Debajo de los huecos pone qué es lo elegido y qué puedes hacer con ello. El ratón sigue funcionando por si acaso.
  - **Zoom con Z** (acercar) **y X** (alejar). La rueda del ratón también sigue funcionando.
- **Cómo probarlo:** pulsa ▶ y muévete con las flechas: el personaje se gira solo. Abre el inventario con **Tab** y prueba flechas, **E** y **Q**.
- **Probado:** Godot 4.7.2 sin errores. Una prueba automática comprobó que mira al norte, al sur, al este y al oeste, que se come y se bebe con E, que el personaje no se mueve con el inventario abierto y que Z acerca la cámara.

## 2026-12-10 · Paso a 3D (3D-01 a 3D-05 y 3D-07, decidido por Conie)
- **Qué cambió:** el juego ya es **3D con la cámara en diagonal**, como el prototipo que elegiste. Es la misma casa y el mismo mapa, pero ahora:
  - **Paredes con altura** y texturas de ladrillo, suelo de tablones, césped y camino.
  - **Sombras de verdad:** tu linterna proyecta sombras y las paredes y puertas cerradas tapan la luz. El sol se mueve con la hora y de noche hay una luna azulada.
  - **Profundidad:** niebla según la hora, sombreado suave en las esquinas, brillo en las luces y desenfoque de lo que está lejos.
  - **Personaje 3D:** un muñeco sencillo con chaqueta, mochila y botas. Mueve piernas y brazos al andar, se agacha, se inclina al correr y da una voltereta al rodar.
  - **Puertas que giran** sobre la bisagra, **armarios** con puertas que se abren y **cajoneras** a las que se les sale el cajón al registrarlas.
  - **Objetos** tumbados en el suelo, girando despacio.
  - **Paredes que se bajan:** cuando una pared queda entre la cámara y tú, se baja para que siempre te veas.
  - **Zoom** con la rueda del ratón.
- **Lo que no cambia:** inventario, mochila con peso, reloj, barras, comer y beber, botín de muebles y todas las teclas (WASD, Shift, Ctrl/C, Espacio, E, Tab/I, T).
- **Archivos:** escena principal `escenas/mundo_3d.tscn`. Scripts nuevos en `scripts/3d/`: `mundo_3d.gd`, `jugador_3d.gd`, `puerta_3d.gd`, `mueble_3d.gd` y `objeto_3d.gd`. También `scripts/hud.gd` (interfaz) y `datos/mapa.gd` (el mapa de texto, ahora en su propio archivo).
- **La versión 2D** está guardada en `_a_borrar/version_2d/` (Godot la ignora). Si ya no la quieres, puedes borrar esa carpeta.
- **Para ajustar:** la posición de la cámara, el zoom, la altura de las paredes y los colores del día y la noche están al principio de `scripts/3d/mundo_3d.gd`. La velocidad del personaje y la fuerza de la linterna, al principio de `scripts/3d/jugador_3d.gd`.
- **Cómo probarlo:** pulsa ▶. Muévete con **WASD** y mira con el ratón. Abre la puerta con **E** y entra en la casa. Mantén pulsada la **T** para ver la noche con la linterna. Usa la **rueda del ratón** para acercar o alejar.
- **Probado:** Godot 4.7.2 sin errores, también sin ningún archivo 2D. Pruebas automáticas de andar (4,2 m/s), correr (7,1 m/s), voltereta (3,1 m), agacharse, puertas, registrar un armario, recoger una lata y comer y beber desde el inventario. Capturas de día, de atardecer y de noche.
- **Duda para Conie (3D-06, marcada [!]):** en 2D, la "niebla de memoria" mantenía visibles en tono tenue las zonas ya vistas. En 3D, de noche todo queda casi a oscuras salvo lo que alumbra tu linterna, y las sombras reales ya dan sensación de explorar. ¿Quieres que también en 3D lo no visto quede completamente negro y lo ya visto se recuerde en tono tenue? Es bastante trabajo, así que lo dejo parado hasta que me digas.

## 2026-12-10 · P2-04d Más gráficos y texturas (pedido por Conie)
- **Qué cambió:** se acabaron los cuadrados de colores. Todo tiene dibujo de pixel art:
  - **Suelo** de tablones de madera, con 4 variantes que se mezclan para que no se vea repetido.
  - **Paredes** de ladrillo, con alguna agrietada de vez en cuando.
  - **Césped** con briznas, tierra y florecitas secas, y un **camino de tierra** hasta la puerta.
  - **Puertas** de madera con pomo. Al abrirse quedan pegadas a la bisagra.
  - **Armarios y cajoneras** dibujados. Cuando ya los has registrado se ven abiertos y vacíos.
  - **Objetos en el suelo** con el mismo icono que en el inventario.
  - **Decoración exterior:** árboles secos (sus ramas tapan al personaje al pasar por debajo), arbustos, rocas (no se pueden atravesar) y un **coche abandonado** oxidado que bloquea el paso y proyecta sombra de noche.
- Todos los dibujos están en `assets/` (carpetas `tiles`, `objetos` y `decoracion`) y son **provisionales**, como el personaje, hasta que decidas el estilo en la P5-01.
- **Para poner decoración:** en el mapa de texto de `main.gd`, **T** = árbol, **b** = arbusto, **r** = roca, **X** = coche y **,** = camino de tierra.
- **Cómo probarlo:** pulsa ▶ y date una vuelta por fuera (a la derecha de la casa están el coche y los árboles). Mantén pulsada la **T** para verlo de noche.
- **Probado:** Godot 4.7.2 sin errores; revisé capturas de día y de noche dentro y fuera de la casa.

## 2026-12-10 · P2-04c Más movilidad (pedido por Conie)
- **Rodar con Espacio:** el personaje hace una voltereta rápida hacia donde te mueves (o hacia donde miras si estás quieto). Avanza unas 3 casillas en un tercio de segundo y gasta 18 de energía. Hay un pequeño descanso entre voltereta y voltereta, y sin energía no se puede. Servirá para esquivar a los enemigos.
- **Giro suave:** el personaje ya no gira de golpe hacia el ratón: se gira rápido pero de forma natural.
- **Animación más fluida:** caminar tiene ahora 8 fotogramas (antes 4) y también hay animación de caminar agachado. El dibujo tiene 13 fotogramas en total, incluida la postura de rodar.
- **Polvo:** al correr y al rodar salen nubecitas de polvo de los pies.
- La línea de ayuda de arriba es un poco más pequeña para que quepan todas las teclas.
- **Para ajustar:** la velocidad de la voltereta, cuánto dura, cuánta energía gasta y lo rápido que gira el personaje están al principio de `scripts/jugador.gd`.
- **Cómo probarlo:** pulsa ▶, muévete con WASD y pulsa **Espacio** para rodar. Mantén **Shift** para correr y ver el polvo.
- **Probado:** Godot 4.7.2 sin errores. Una prueba automática comprobó la voltereta, el gasto de energía, el descanso entre volteretas, que sin energía no se rueda, el polvo al correr y la animación agachado.

## 2026-12-10 · P2-04b Mejorar al personaje (tarea nueva pedida por Conie)
- **Aspecto:** el círculo con nariz se ha convertido en un **superviviente de pixel art** visto desde arriba: chaqueta verde, mochila a la espalda y pelo castaño. Tiene animación al caminar (pies y brazos que se mueven) y una postura agachada. El dibujo está en `assets/personaje/superviviente.png` (6 fotogramas de 24×24). Es **provisional**, igual que los iconos, hasta que decidas el estilo en la P5-01.
- **Movilidad:**
  - **Andar** con WASD. Ahora arranca y frena de forma suave, sin tirones.
  - **Correr** con **Shift**: va mucho más rápido, pero gasta **energía**. Hay una 4.ª barra amarilla, "Energía". Si llega a 0 te agotas y no puedes volver a correr hasta recuperar un poco. Se recupera sola, pero más despacio si tienes mucha hambre o sed.
  - **Agacharse** con **Ctrl** o **C** (mantener pulsado): vas lento, pero casi no haces ruido. Esto servirá con los enemigos de la P2-05, que te oirán más si corres y menos si vas agachado.
- **Para ajustar:** las velocidades, la aceleración y el gasto de energía están al principio de `scripts/jugador.gd`. La recuperación de energía, en `scripts/supervivencia.gd`.
- **Cómo probarlo:** pulsa ▶. Camina con WASD, mantén **Shift** para correr (mira cómo baja la barra amarilla) y mantén **Ctrl** o **C** para ir agachado.
- **Probado:** Godot 4.7.2 sin errores. Una prueba automática midió las velocidades: andar unos 132 px/s, correr unos 227 px/s y agachado unos 45 px/s. También comprobó que corriendo te agotas en unos 4,5 s y que la energía se recupera.

## 2026-12-10 · P2-04 Mochila con huecos y peso máximo
- **Qué cambió:** la mochila tiene **12 huecos** y aguanta **25 kg**. Cada objeto pesa algo y en cada hueco cabe un máximo:
  - Madera: 1,5 kg, 10 por hueco.
  - Clavos: 0,02 kg, 50 por hueco.
  - Lata: 0,4 kg, 5 por hueco.
  - Agua: 1 kg, 5 por hueco.
- En la ventana del inventario (y arriba a la izquierda en la pantalla) se ve "Huecos 4 / 12 · Peso 23,3 / 25 kg". Se pone en rojo cuando vas casi lleno.
- Si algo no cabe, sale **"Llevas demasiado peso"** o **"No te queda sitio en la mochila"** y el objeto se queda en el suelo.
- Si registras un mueble y no te cabe todo, lo que sobra **cae al suelo** a tu lado y puedes recogerlo luego con **E**.
- **Clic derecho** en un objeto del inventario lo **tira al suelo** (de uno en uno).
- Quité la lista de objetos que salía arriba a la izquierda: ahora está todo en la ventana de inventario.
- **Para ajustar:** el número de huecos y el peso máximo están en `scripts/mochila.gd`. El peso y la pila de cada objeto, en `datos/objetos.gd`.
- Archivo nuevo: `scripts/mochila.gd`.
- **Cómo probarlo:** registra muebles hasta llenar la mochila, abre el inventario con **Tab** y tira cosas con **clic derecho**.
- **Probado:** Godot 4.7.2 sin errores. Las pruebas automáticas comprobaron el límite de peso, el de huecos (700 clavos → solo caben 600), lo que sobra del mueble cayendo al suelo, el clic derecho para tirar y volver a recogerlo con E.

## 2026-12-10 · P2-03 Comer y beber desde el inventario
- **Qué cambió:** abre el inventario (**Tab** o **I**) y haz **clic** en la lata o en el agua. La lata sube el hambre 35 puntos y el agua sube la sed 40. Debajo del nombre pone "(clic: comer)" o "(clic: beber)". Al pasar el ratón por encima, el hueco se ilumina.
- Si la barra ya está llena, no se gasta y sale "Ahora no te hace falta".
- **Para ajustar o añadir comida:** en `datos/objetos.gd`, cada objeto puede tener `"consumir": {"hambre": 35.0}` (también sirve con `"sed"` o `"salud"`) y un `"verbo"`. Así, añadir por ejemplo unas vendas que curen es solo escribir una línea.
- **Cómo probarlo:** pulsa ▶, registra muebles hasta encontrar latas o agua, mantén pulsada la **T** para que bajen las barras, abre el inventario y haz clic en la comida.
- **Probado:** Godot 4.7.2 sin errores; una prueba hizo clics de verdad sobre la ventana y comprobó que sube la barra, que se gasta el objeto, que la madera no se come y que con la barra llena no se gasta.

## 2026-12-10 · P2-02 Barras de salud, hambre y sed
- **Qué cambió:** abajo a la izquierda hay tres barras: **Salud** (roja), **Hambre** (naranja) y **Sed** (azul). Todas empiezan llenas.
- El hambre se vacía en un día y medio de juego y la sed en un día. Con la velocidad actual eso son unos 18 y 12 minutos reales.
- Si el hambre o la sed llegan a 0, la salud baja. Si las dos están por encima de la mitad, la salud se recupera poco a poco. Cuando una barra está muy baja, parpadea.
- Si la salud llega a 0, el personaje se queda quieto y sale "Has muerto". La pantalla final de verdad llega en la tarea P2-06.
- **Para ajustar:** todas las velocidades están al principio de `scripts/supervivencia.gd`.
- Archivos nuevos: `scripts/supervivencia.gd` y `scripts/barras.gd`.
- **Cómo probarlo:** pulsa ▶ y mantén pulsada la **T** (tiempo rápido) para ver cómo bajan las barras.
- **Probado:** Godot 4.7.2 sin errores; una prueba hizo pasar 12, 26, 46 y 76 horas y comprobó que las barras bajan, que la salud sufre cuando la sed llega a 0 y que se muere.

## 2026-12-10 · P2-01 Reloj y ciclo día/noche
- **Qué cambió:** ahora el tiempo pasa. Arriba a la derecha se ve **"Día 1 · 19:00"**. La partida empieza a las 19:00: atardece con un tono anaranjado, a las 21:00 es noche cerrada (solo ves con tu halo), amanece entre las 5:00 y las 8:00, y de 8:00 a 18:00 es de día. A medianoche cambia el día.
- De día el halo y la niebla de memoria se apagan poco a poco, porque ya no hacen falta.
- **Velocidad:** un día entero dura 12 minutos reales. Se cambia en `scripts/reloj.gd` (`MINUTOS_POR_SEGUNDO`). Allí también están las horas del amanecer y del anochecer.
- **Tecla de prueba T:** mientras la mantienes pulsada, el tiempo va 30 veces más rápido. Sirve para ver el ciclo entero sin esperar. Se quitará o se esconderá antes de publicar.
- Archivo nuevo: `scripts/reloj.gd`.
- **Cómo probarlo:** pulsa ▶ y mira el reloj. Mantén pulsada la **T** para ver la noche y el amanecer.
- **Probado:** Godot 4.7.2 sin errores; capturas a las 19:00, 20:00, 23:00, 6:30, 12:00 y 19:30, y comprobado que se pasa al Día 2.

## 2026-12-10 · P1-09 Reorganizar el código (fin de la Fase 1)
- **Qué cambió:** el juego se ve y se juega igual que antes, pero el proyecto está mejor ordenado para seguir creciendo:
  - Carpeta nueva **`escenas/`**: `jugador.tscn`, `pared.tscn`, `objeto.tscn`, `puerta.tscn` y `mueble.tscn`. Ahora puedes abrirlas con doble clic en el editor de Godot y ver o cambiar sus piezas. Por ejemplo, en `jugador.tscn` está la luz (el halo): puedes cambiar su color o su fuerza sin tocar código.
  - Carpeta nueva **`datos/`**: `objetos.gd` (la lista de objetos) y `muebles.gd` (los muebles y su botín). Para añadir un objeto o cambiar probabilidades, se edita solo ahí.
  - Los scripts de `scripts/` son ahora más cortos.
- **Cómo probarlo:** pulsa ▶ y juega como antes: WASD, E y Tab. No debería notarse ninguna diferencia.
- **Probado:** Godot 4.7.2 sin errores; repetí las pruebas automáticas de las tareas anteriores y la captura es idéntica.
- **Nota técnica:** las escenas de puerta y mueble todavía dibujan sus piezas desde el script. Se pasarán a sprites en la Fase 5.

## 2026-12-10 · P1-08 Muebles con botín
- **Qué cambió:** la casa tiene 11 muebles: **armarios** (dos puertas) y **cajoneras** (tres cajones). Al acercarte sale **"E: registrar armario"**. Al pulsar **E** te da objetos al azar y un mensaje del tipo "Encontraste: Clavos x2", o "No hay nada útil". Cada mueble solo se registra una vez: después se ve más oscuro.
- El botín cambia en cada partida.
- **Para ajustar el botín:** en `main.gd`, en `MUEBLES`, cada línea del botín es `[objeto, probabilidad, mínimo, máximo]`. Por ejemplo `["c", 0.45, 1, 4]` significa "45 % de probabilidad de encontrar entre 1 y 4 clavos".
- En el mapa de texto: **A** = armario, **J** = cajonera.
- Archivo nuevo: `scripts/mueble.gd`.
- **Cómo probarlo:** pulsa ▶, entra en la casa y ponte junto a un mueble (están pegados a las paredes, en las esquinas de las habitaciones). Pulsa **E**.
- **Probado:** Godot 4.7.2 sin errores; una prueba automática registró los 11 muebles y comprobó que los objetos llegan al inventario.

## 2026-12-10 · P1-07 Recoger con la tecla E
- **Qué cambió:** los objetos ya no se recogen al pasar por encima. Al acercarte aparece abajo **"E: recoger Madera"** (o el objeto que sea) y se recoge al pulsar **E**.
- Ahora la E funciona igual para todo: busca lo más cercano que se pueda usar (una puerta, un objeto y, pronto, los muebles) y lo usa. Así es fácil añadir cosas nuevas.
- Archivo nuevo: `scripts/objeto.gd`.
- **Cómo probarlo:** pulsa ▶, entra en la casa (puerta con **E**), acércate a un cuadrado de color y pulsa **E**.
- **Probado:** Godot 4.7.2 sin errores. Una prueba automática comprobó el aviso, la recogida y que la E sigue abriendo puertas.

## 2026-12-10 · P1-06b Ventana de inventario (tarea nueva pedida por Conie)
- **Backlog:** añadí la tarea P1-06b justo después de las puertas. Cambié la P2-04 para que ahora sea "ampliar esta ventana con huecos limitados y peso máximo", y así no se repite.
- **Qué cambió:** con **Tab** o **I** se abre una ventana en el centro de la pantalla con tus objetos: icono, nombre y cantidad. Se cierra con la misma tecla. Mientras está abierta, el personaje no se mueve y la E no hace nada.
- **Primeros assets:** dibujé 4 iconos de pixel art de 16×16 píxeles (madera, clavos, lata y agua) en `assets/objetos/`. Son **provisionales**: el estilo definitivo depende de la tarea P5-01, que sigue esperando tu decisión.
- Archivo nuevo: `scripts/ventana_inventario.gd`. También se tocaron `main.gd` (tecla y conexión) y `jugador.gd` (se queda quieto con la ventana abierta).
- **Cómo probarlo:** pulsar ▶, recoger algunos objetos dentro de la casa (abre la puerta con **E**) y pulsar **Tab** o **I**.
- **Probado:** Godot 4.7.2 sin errores. Una prueba automática recogió objetos, abrió la ventana, comprobó que el personaje no se movía y la cerró.
- **Nota:** los objetos del suelo siguen siendo cuadrados de colores. Cambiarlos por estos iconos corresponde a la tarea P5-02.

## 2026-12-10 · P1-06 Puertas que se abren y se cierran
- **Qué cambió:** la casa tiene ahora 5 puertas de madera (la de entrada y las de las 4 habitaciones). Empiezan cerradas.
- Puerta cerrada: no se puede pasar, la luz no la atraviesa y tampoco "se ve" a través de ella (la niebla de memoria no recuerda lo que hay detrás).
- Puerta abierta: se puede pasar y la luz entra.
- Al acercarte a una puerta aparece abajo el aviso **"E: abrir puerta"** o **"E: cerrar puerta"**. Si estás justo encima de una puerta abierta no te deja cerrarla (sale "Apártate de la puerta para cerrarla").
- En el mapa de texto de `main.gd` las puertas son la letra **D**. Para poner o quitar puertas basta con cambiar un `.` por una `D` (o al revés) en un hueco entre paredes.
- Archivo nuevo: `scripts/puerta.gd` (comentado en español).
- **Cómo probarlo:** pulsar ▶, caminar con **WASD** hacia la puerta de la casa (abajo) y pulsar **E** para abrirla. Entrar y volver a pulsar **E** para cerrarla detrás de ti: la luz ya no sale fuera.
- **Probado:** Godot 4.7.2 sin errores; un recorrido automático comprobó que la puerta cerrada bloquea por los dos lados, que se abre y cierra con E y que no se cierra si estás encima.
- **Nota:** de momento la E solo sirve para las puertas. Los objetos se siguen recogiendo al pasar por encima; eso cambia en la siguiente tarea (P1-07).

## 2026-12-10 · P1-05 Niebla de memoria
- **Qué cambió:** ahora el juego "recuerda" lo que has visto. Las zonas por las que ya has pasado (y que tu luz alcanzó sin paredes en medio) se quedan visibles en un tono azulado y tenue cuando te alejas. Lo que nunca has visto sigue totalmente negro.
- Archivo nuevo: `scripts/niebla_memoria.gd` (está comentado en español). En `scripts/main.gd` solo se añadieron unas líneas para activarla.
- Ajustes fáciles al principio de `niebla_memoria.gd`: `BRILLO_RECUERDO` (0.5 = lo recordado se ve más o menos claro), `COLOR_RECUERDO` (el tono) y `RADIO_VISION` (hasta cuántas casillas se recuerda; 4.5).
- Ya está preparada para las puertas (P1-06): una puerta cerrada podrá tapar la vista igual que una pared.
- **Cómo probarlo:** abrir el proyecto en Godot y pulsar ▶. Moverse con WASD, entrar en la casa, recorrer un par de habitaciones y salir: las habitaciones visitadas siguen viéndose en tono tenue; las que no has pisado siguen negras.
- **Probado:** Godot 4.7.2 sin errores al importar ni al ejecutar; grabé un recorrido y revisé las capturas.
- **Duda para Conie (no urgente):** ahora los objetos (latas, agua…) también se ven en las zonas recordadas, aunque ya no estés cerca. ¿Prefieres que se vean (más fácil encontrar cosas) o que solo se recuerden suelo y paredes (más misterio)? Por ahora los he dejado visibles.

## 2026-12-10 · Prototipo inicial (P1-01 a P1-04)
- Proyecto de Godot 4.7.2 creado e importado en el Mac de Conie.
- Casa a oscuras con halo de luz que no atraviesa paredes; movimiento WASD; el personaje mira hacia el ratón.
- Madera, clavos, latas y agua repartidos por la casa; se recogen al pasar por encima y aparecen en el inventario.
- **Cómo probarlo:** abrir el proyecto en Godot y pulsar ▶. Moverse con WASD y entrar por la puerta de abajo.

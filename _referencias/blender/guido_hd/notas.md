# Guido (Pocalipto) — notas del fidelity loop

Pedido (19/12/2026): personaje 3D de más calidad, fiel a la hoja de Guido (gordo, nerd, perdedor, incómodo de ver).
Tiene que respetar la creación de personaje del juego (aspecto: complexión, sexo, peinado, barba, gafas, mochila,
estampa, colores) y la animación por articulaciones de `jugador_3d.gd`.

Herramienta: Blender por código, todo por piezas (cabeza.py, cuerpo.py, mochila.py, estampa.py; armar.py lo junta;
ronda.sh renderiza y compara). Hunyuan quedó solo como molde para medir (licencia: no se publica). Por piezas porque
el juego necesita cambiar colores, peinados, barba, gafas y mochila, y doblar con un esqueleto.

## Ronda 1
- Pablo (19/12): "los hombros, parece bob esponja, una caja. necesita tener más naturalidad, no ser un cuadrado en el
  pecho. que sea gordo no significa que sea más ancho de hombros, sino una relación de panza más grande."
  → hombros más angostos y caídos, cortes del tronco ovalados (no cuadrados), pecho blando, panza mucho más grande y caída.
  Hecho: tronco ovalado (superelipse 2,1), hombros 4 cm más angostos y caídos, panza baja y colgando (medida contra
  el molde de Hunyuan), pecho blando. Manga más ancha para que no asome la piel.
- Notas al cerrar la ronda 1 (duras): silueta 6,5 · cara 5 · pelo 5 · remera+estampa 7 · short 5 (caja) ·
  mochila 5 (cuadrada, pins como chicles) · zapatillas 5 · manos 5.
- Próxima ronda: short con forma (cola, entrepierna, caída), cuello más corto/cabeza más hundida, cara menos
  "títere" (cachetes y papada más suaves), pelo con mechones más sueltos, mochila con tela (costuras oscuras,
  esquinas blandas), suciedad y manchas en ropa, vello en brazos/piernas (textura), zapatillas con suela dentada.
- Integración (aparte): esqueleto con los mismos nombres que las articulaciones del juego (Cadera, Tronco, Pecho,
  Cabeza, Muslo/Rodilla/Hombro/Codo Izq/Der), complexión y "mujer" como shape keys, peinados/barba/gafas/mochila
  como piezas que se prenden y apagan, colores por material.

## Ronda 2
- Pablo (19/12): "el cuerpo está ok". "Entre la muñeca y la mano hay una diferencia muy mala. Las manos tienen que tener
  un especialísimo cuidado, porque va a ser 1ª persona también, y se tienen que ver bien."
- "La cara tiene muy poca naturalidad. Lentes muy gruesos, ojos perdidos, la cara está formada de esferas, de costado
  se nota que el cuello es fino. La cara tiene que ser muchísimo mejor."
- "Tiene algo que no entiendo, son tirantes, y también para la mochila: hacé que solo sea para la mochila, sin
  tirantes, que pase por abajo del brazo."

## Ronda 2 — resultado (2026-12-19)
Feedback de Pablo a mitad de ronda: "la diferencia en el cuerpo y mochila, es nefasta" (con captura de costado: mochila tabla con palitos, tiras como marco, remera con borde roto, brazo flaco, dedos colgando como peine).
Hecho:
- Manos: mano WebXR (MIT) posada, relajada y cosida al antebrazo sin escalón (manos.py). Dedos más curvados, pulgar cerrado.
- Cara: rehecha como superficie continua (loft + relieve), mandíbula, nariz más grande, ojos más grandes, bigote tupido, cejas gruesas, anteojos finos de aro redondo, color de piel por vértice.
- Mochila: rehecha entera (la vieja había perdido el cuerpo al fundir). Bolso blando lofteado con arrugas, bolsillos acolchados que siguen la tela (parches por rayos), tapas, hebillas, cintas, pins chatos, colchoneta acostada.
- Tiras: solo de la mochila; sobre el hombro, bajan por el pecho y vuelven por la axila (apoyadas en el tronco, no en la manga).
- Remera y short: bordes limpios (sin serrucho), brazos más gruesos, bolsillos cargo y de atrás pegados a la tela.
- Zapatillas: horma lofteada + suela + puntera y talón de goma + lengüeta + cordones en X + franjas; medias más altas.
Notas propias (0-10): silueta 7 · cara 6 · pelo 5 · remera+estampa 7 · short 6 · mochila 6,5 · zapatillas 6 · manos 7.
Pendiente que veo: pelo (mechones gruesos, sin rulos), remera sin pliegues (parece bolsa), piernas como columnas (sin rodilla), short muy recto, mochila sin desgaste ni bolsillos de red, suciedad/manchas, vello.

## Ronda 3 (2026-12-19) — última por ahora (Pablo: "ultima ronda por ahora", después integrar y subir a main)
- Pelo: base de volumen + 150 mechones gruesos con punta enrulada que se cortan en la línea del pelo (antes: hilos finos = espinas / rastas).
- Bigote: techito que cae a los costados, puntas desparejas, rayita al medio.
- Piernas: rótula, gordito sobre la rodilla, gemelo atrás, huesitos del tobillo.
- Remera/short: pliegues esculpidos (axilas, bajo el pecho, cintura, entrepierna), bordes relajados + dobladillo enrollado; short ya no asoma por la remera.
- Suciedad por vértice (pasa a Godot): remera con manchas suaves y axilas, short moteado con barro abajo, zapatillas con barro, mochila gastada.
Notas: silueta 7 · cara 6 · pelo 6,5 · remera 7 · short 7 · mochila 7 · zapatillas 6,5 · manos 7.
Pendiente: cara todavía rígida (mejillas/papada), cabeza un poco chica, zapatillas algo bajas, sin vello.

## Complexiones (2026-12-20)
- Pablo: "en la creación de personajes deja elegir más musculoso, flaco, etc. No alcanza con afinar o engrosar; slim no puede tener una mega panza. Necesitemos más modelos con diferente complexión." Pasó referencia intermedia (referencias/intermedio.webp): menos panza y cara más definida. "Solo para cuando el personaje se elige al arrancar más delgado."
- Hecho: formas (shape keys) "Delgado" y "Fuerte" en el mismo modelo (formas.py, llamado desde exportar_juego.py). Un campo de deformación del espacio igual para todas las piezas: panza hacia adelante y costados, cola, cachetes y papada, brazos y piernas alrededor de su eje. Qué campo toca a cada vértice sale de los pesos de huesos suavizados con vecinos (así ropa y cuerpo no se separan). La mochila no cambia.
- Delgado: panza ~40% menos hacia adelante, costados -17%, brazos -20%, muslos -17%, cara/papada -15%. Fuerte: brazos +19%, pecho +8%, panza -14%, cuello más ancho.

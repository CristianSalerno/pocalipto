# Stack indie con Godot: lo que usamos y por qué

Lo que quedó después de dos juegos 3D (Storm Miners y Freedom Fleet). Todo sirve para vender en Steam.

La regla: primero lo que ya trae el motor, después librerías conocidas, y a mano solo lo propio del juego. El arte que se ve, siempre propio.

## Motor

- **Godot 4** (MIT). Antes de bajar un addon, mirá lo que ya trae:
  - `CharacterBody3D` + **Jolt Physics**: personajes que no patinan ni atraviesan cosas.
  - `GridMap` + `MeshLibrary`: mundos de casilleros con choques.
  - `MultiMeshInstance3D` con `visibility_range`: miles de piedras y pasto casi gratis.
  - `AnimationTree`, `Tween`, `SubViewport` (modelos 3D girando dentro de la interfaz) y niebla volumétrica.
  - Idiomas con `TranslationServer` y archivos `.po`.
  - Logs con `Logger` + `OS.add_logger`.
- **Truco:** dibujá escondido cada material en la primera escena (precalentado de shaders), así no hay tirones la primera vez que aparece.

## Personajes y animación

- [KayKit Character Animations](https://kaylousberg.itch.io/), de Kay Lousberg (CC0):
  - un esqueleto estándar con más de 100 animaciones (caminar, picar, talar, morir, levantarse)
  - le ponés tu modelo encima
- [Phantom Camera](https://github.com/ramokz/phantom-camera) (MIT): cámara que sigue a varios jugadores, encuadra sola y sacude.
- **Multitudes:** la animación se hornea en una textura (VAT) con un script de Blender y la reproduce un shader.
  - Así se mueven cientos de bichos con un solo dibujo.
  - La idea sale de un shader MIT de shadecore_dev.
  - OpenVAT no sirve: es GPL.
- Encadenar clips (morir → levantarse) y medir cuánto se hunde el cuerpo en el piso, para que nada flote ni se entierre.

## Modelos 3D

- **Blender sin ventana, todo por scripts de Python:** `blender --background --python fabrica.py`.
  - Cada objeto es un script, así que se rehace y se ajusta en segundos.
- **Bisel y normales:** bisel de un segmento + normales ponderadas. Se ve redondeado con la mitad de los triángulos.
- **Color por vértice** en vez de texturas para lo estilizado. En Godot: `vertex_color_use_as_albedo`.
- **Materiales con nombre** ("madera", "hierro"), que el juego reemplaza por los suyos.
- **Piezas que se mueven:** van como objetos aparte, con el origen en el eje.
  - Ojo: la Z de Blender es la Y de Godot.
- **LOD automático** al cargar: `ImporterMesh.generate_lods`.
- **Tamaño:** los objetos que se juntan, entre 1,4 y 1,8 veces el tamaño real, para que se lean de lejos.
- **Hunyuan3D-2** (de una imagen a una malla, corre local): solo para borradores.
  - Su licencia no vale en la UE, el Reino Unido ni Corea del Sur, así que lo final se rehace a mano.
- **xatlas** para desplegar UVs.

## Texturas

- [Poly Haven](https://polyhaven.com/textures) (CC0): maderas, piedras y metales escaneados, con color, relieve (normal GL) y aspereza.
  - Usamos `wood_floor_deck`, `plank_flooring_03`, `old_wood_floor`, `dark_wood`, `blue_painted_planks` y `coated_pine`.
  - También tiene modelos de rocas y troncos.
- [ambientCG](https://ambientcg.com/) (CC0): otra biblioteca de la misma calidad.
- **Un solo shader para todo un barco:** el material va escrito en las coordenadas UV.
  - UV.x dice si es madera, hierro, lona o soga.
  - UV.y dice cuánto lo gastó el mar.
  - La madera escaneada se proyecta desde los tres ejes (triplanar) y se tiñe con el color de cada pieza.
  - Resultado: un único dibujo y sin desplegar UVs.
- **Texturas por código** con numpy + Pillow (madera muerta, corteza):
  - Se repiten sin costura y son casi grises.
  - El shader divide por el tono medio de la textura: la textura aporta el detalle y el vértice pone el color.

## Sonido

- **Primero, grabaciones reales:**
  - [Freesound](https://freesound.org/), filtrando por CC0. La API es gratis con una clave personal, y se baja por script, por temas.
  - El [paquete GDC de Sonniss](https://sonniss.com/gameaudiogdc): libre de regalías, se baja a mano.
- **Una tabla en un script** dice qué grabación va a qué sonido, con su recorte y su volumen, y anota los créditos sola.
- **Siempre una pasada de pulido** después: normalizar, fundidos y loops sin clic.
- **Síntesis** con numpy + scipy, solo para lo que no existe grabado: pitidos, zumbidos, rumores.
- **El ambiente** va en 3D o a los costados en estéreo, nunca en el medio de la cabeza.

## Música y voces

- **Música adaptativa:** varias capas en `AudioStreamSynchronized` que suben o bajan de volumen según el momento (día, noche, tormenta).
- **Música original:**
  - generada por código (numpy)
  - o canciones con voz hechas con [ACE-Step](https://github.com/ace-step/ACE-Step) (MIT), que corre local
- **Voces:**
  - Narrador: [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) (Apache 2.0).
  - Otros idiomas: clonando esa voz con [Chatterbox Multilingual](https://github.com/resemble-ai/chatterbox) (MIT).
- **Control automático:** lo generado se transcribe con [faster-whisper](https://github.com/SYSTRAN/faster-whisper) (MIT) y se compara con el guion.
- **Efecto de radio** propio con scipy: banda angosta y un toque de vocoder.
- **Ojo:** no usar las voces `say` de macOS, no permiten uso comercial.

## Interfaz, íconos y fuentes

- [game-icons.net](https://game-icons.net/) (CC BY 3.0, hay que dar crédito): más de 4.000 íconos SVG de juego.
  - Los teñimos con un shader de neón propio para que tengan nuestro estilo.
- [Google Fonts](https://fonts.google.com/) (OFL):
  - Chakra Petch para títulos.
  - Noto Sans para los idiomas con otros alfabetos.
- **Paneles** con `StyleBoxFlat`, con chanfles (`corner_detail = 1`) y sin imágenes.
- **Menús** con `Button` + `grab_focus`: andan igual con mouse, teclado y joystick.

## Online y Steam

- [GodotSteam](https://godotsteam.com/) (MIT): salas, invitaciones, logros, la red de Steam y su chat de voz.
- **ENet**, que viene con Godot, para jugar en la misma red y para pruebas.
- [TwoVoip](https://github.com/goatchurchprime/two-voip-godot-4) como plan B de voz.
- **Regla que ahorra bugs:** todo cambio al mundo pasa por el anfitrión. El cliente lo pide, el anfitrión lo hace y todos lo ven.
- **Steam pide declarar el contenido hecho con IA**, voces y música incluidas.

## Trabajar con IA (Claude Code)

- **Un archivo de reglas corto** en la raíz del repo (`CLAUDE.md`), y el detalle en documentos aparte que se leen cuando hacen falta.
- **Pruebas de Godot sin ventana** (`--headless`) que sacan fotos del juego, para revisarlas sin abrir nada.
- **Una lista de "lo que ya está hecho":** qué se investigó, qué se adoptó y con qué licencia. Evita investigar dos veces.
- **Un checklist por cada objeto nuevo:** diseño, modelo, choque, animación, sonido, online y rendimiento.

## Licencias en 30 segundos

- **Sí:** CC0, MIT, Apache 2.0 y OFL. CC BY también, dando crédito.
- **No:**
  - "solo uso no comercial"
  - origen dudoso
  - código GPL metido dentro del juego (usar herramientas GPL como Blender está bien)
- **Anotá autor, link y licencia de cada cosa el día que la bajás**, no al final.

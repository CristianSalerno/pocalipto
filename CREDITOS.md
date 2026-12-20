# Créditos y licencias de Pocalipto

Regla: anotar autor, enlace y licencia **el mismo día** que se añade algo de fuera.
Licencias aceptadas: CC0, MIT, Apache 2.0, OFL y CC BY (dando crédito). Nunca "solo uso no comercial", origen dudoso ni código GPL dentro del juego.

| Qué | Autor | Enlace | Licencia | Fecha | Dónde está |
|---|---|---|---|---|---|
| Motor Godot 4.7.2 | Godot Engine contributors | https://godotengine.org | MIT | 10/12/2026 | (el motor) |
| Física Jolt (incluida en Godot) | Jorrit Rouwe y colaboradores | https://github.com/jrouwe/JoltPhysics | MIT | 11/12/2026 | Ajuste del proyecto |
| Fuente Chakra Petch (Bold, SemiBold, Regular) | The Chakra Petch Project Authors | https://github.com/google/fonts/tree/main/ofl/chakrapetch | SIL Open Font License 1.1 | 11/12/2026 | `assets/fuentes/` (licencia en `OFL.txt`) |
| Fuente Bangers (letra de cómic) | The Bangers Project Authors | https://github.com/googlefonts/bangers | SIL Open Font License 1.1 | 12/12/2026 | `assets/fuentes/Bangers.ttf` (licencia en `Bangers_OFL.txt`) |
| Fuente Bungee (logo POCALIPTO) | The Bungee Project Authors (David Jonathan Ross) | https://fonts.google.com/specimen/Bungee (paquete npm @fontsource/bungee) | SIL Open Font License 1.1 | 18/12/2026 | `assets/fuentes/Bungee-Regular.ttf` (licencia en `OFL_bungee.txt`) |
| Fuente Russo One (menús) | Jovanny Lemonad | https://fonts.google.com/specimen/Russo+One (paquete npm @fontsource/russo-one) | SIL Open Font License 1.1 | 18/12/2026 | `assets/fuentes/RussoOne-Regular.ttf` (licencia en `OFL_russo-one.txt`) |
| Fuente VT323 (HUD e inventario) | The VT323 Project Authors (Peter Hull) | https://fonts.google.com/specimen/VT323 (paquete npm @fontsource/vt323) | SIL Open Font License 1.1 | 18/12/2026 | `assets/fuentes/VT323-Regular.ttf` (licencia en `OFL_vt323.txt`) |
| Fuente Press Start 2P (pantalla de carga) | CodeMan38 | https://fonts.google.com/specimen/Press+Start+2P (paquete npm @fontsource/press-start-2p) | SIL Open Font License 1.1 | 18/12/2026 | `assets/fuentes/PressStart2P-Regular.ttf` (licencia en `OFL_press-start-2p.txt`) |
| Mano 3D con esqueleto ("generic-hand") | Amazon (WebXR Input Profiles) | https://github.com/immersive-web/webxr-input-profiles | MIT | 12/12/2026 | Base de `assets/personaje/manos_fp.glb` (original y licencia en `_referencias/blender/`) |
| Sonidos de la física: bici (cadena, rueda libre, motor eléctrico, frenazo, caídas), choques de coche, puertas, árbol, pared, caídas del cuerpo y pasos (36 grabaciones) | Varios autores de Freesound (la lista completa, con autor y enlace de cada uno, está en `assets/audio/sfx/CREDITOS_SONIDOS_FISICA.md`) | https://freesound.org | CC0 | 19/12/2026 | `assets/audio/sfx/` (los arma `tools/sonidos_fisica/sonidos_reales.py`) |
| Texturas del suelo del campo y del asfalto (leafy_grass, forrest_ground_01, forest_ground_04, mud_forest, sand_01, dry_ground_rocks, gravel_ground_01, rock_face_03, asphalt_02) | Rob Tuytel, Rico Cilliers y otros autores de Poly Haven (cada textura: https://polyhaven.com/a/<nombre>) | https://polyhaven.com | CC0 | 19/12/2026 | `assets/mundo/suelo/` (las bajan y arman `tools/mundo_vivo/bajar_polyhaven.py` y `preparar_suelo.py`) |
| Modelos 3D de plantas y árboles (fern, flower group/single, clover, grass wispy, tall grass, grass, plant, mushroom, small plant, corn, wheat; pine, tree, birch tree, willow, autumn tree, dead tree, birch tree dead, bush, bush with berries, wood log, wood log with moss; pebble, rock, rock medium, rock large, rock moss, rocks, debris pile; lilypad, barrel, trash bag, tires), del "Stylized Nature MegaKit" y otros packs | Quaternius | https://quaternius.com (descargados de https://poly.pizza/u/Quaternius con `tools/mundo_vivo/bajar_quaternius.py`; la página de cada modelo está en `assets/mundo/modelos/CREDITOS_MODELOS.md`) | CC0 | 19/12/2026 | `assets/mundo/modelos/` (los usa `scripts/3d/flora.gd`) |

## Hecho para el juego (propio)
- Todo el código (`scripts/`), los modelos 3D hechos con formas (`scripts/3d/atrezo.gd`, personajes) y las texturas de `assets/texturas/`, `assets/tiles/`, `assets/objetos/`, `assets/decoracion/` y `assets/personaje/`: generados por código para Pocalipto (con ayuda de Claude).
- Steam pide declarar el contenido hecho con ayuda de IA: aquí entra el código, las texturas y los modelos generados por código.
- Viñeta de cómic de la fábrica (`assets/vinetas/fabrica.png`): la trajo Conie (original en `_referencias/vineta_fabrica_original.png`). Para el juego se tradujeron los bocadillos al español y se quitó el logo y el personaje de la camiseta (son de una marca registrada); en su lugar va el dibujo de la camiseta del juego. Script: `_referencias/editar_vineta.py`.
- Interfaz (HUD) de `assets/hud/`: barra de metal, iconos, papel del mapa y aro del minimapa. Generados por Conie con ChatGPT (imágenes hechas con IA; OpenAI permite usarlas). Originales en `_referencias/hud_chatgpt/`. Hay que declararlo como contenido hecho con IA en Steam.

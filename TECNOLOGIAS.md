# Tecnologías: qué se usa, qué se descartó y por qué

Basado en `stack-para-compartir.md`. Sirve para no investigar dos veces lo mismo.

## Adoptado
- **Godot 4.7.2 + GDScript**, renderizador Forward+ (Metal en Mac).
- **Física Jolt** (viene con Godot): `physics/3d/physics_engine = "Jolt Physics"`. Probado: vallas, puertas, coche e infectados funcionan igual.
- **Menús con `Button` + `grab_focus`**: funcionan con teclado, ratón y mando (`scripts/menus/`).
- **Paneles `StyleBoxFlat` con chaflán** (`corner_detail = 1`), sin imágenes.
- **Fuente Chakra Petch** (OFL) para títulos, botones y textos de los menús (`scripts/menus/estilo_menu.gd`).
- **`MultiMeshInstance3D` + `visibility_range`**: hierba en trozos de 8 × 8 que se ocultan lejos de la cámara.
- **Texturas por código** con numpy + Pillow, repetibles sin costura y con relieve (`assets/texturas/`).
- **Pruebas sin ventana** (`--headless`) y capturas con `--write-movie` para revisar sin abrir el juego.
- **Ajustes guardados** con `ConfigFile` en `user://ajustes.cfg` (`scripts/ajustes.gd`).

- **Física de vehículos "arcade con peso"** (rama `experimento/fisicas`): seguimos con `CharacterBody3D` (no `VehicleBody3D`) para no romper infectados, caminos y guardado, pero con velocidad separada adelante/de lado, agarre, modelo de bicicleta para el giro y choques con rebote. Referencias: ArcadeCarPhysics (Sergey Makeev, MIT), "Car Physics for Games" (Marco Monster), KidsCanCode (car steering). Interruptores en el autoload `Fisica` (`scripts/fisica.gd`).
- **Sensación ("game feel")**: temblor de cámara por trauma² con `FastNoiseLite` (Eiserloh), micro-pausa con `Engine.time_scale`, marcas de frenada con `ImmediateMesh` (`scripts/3d/efectos_fisica.gd`).
- **Sonidos sintetizados** con numpy + scipy (`tools/sonidos_fisica/generar.py`): bucles de motor, ruedas, derrape, viento, bici y golpes y pasos sueltos. Los bucles se configuran en código (`AudioStreamWAV.loop_mode`).
- **Objetos con física** (`RigidBody3D` congelados hasta que los golpeas) con un suelo invisible solo para ellos (capa 6).

## Pendiente (útil más adelante)
- **`SubViewport`**: modelos 3D girando dentro de la interfaz (por ejemplo, en el inventario).
- **Sonido**: síntesis con numpy + scipy (ya se usa para la física, ver arriba) y grabaciones CC0 (Freesound). Tarea P5-04.
- **Música adaptativa** con `AudioStreamSynchronized` (capas para día, noche, peligro).
- **Idiomas** con `TranslationServer` y archivos `.po`.
- **Precalentar shaders** (dibujar cada material escondido en la primera escena) si aparecen tirones.
- **GodotSteam** (MIT) para logros y Steam (fase 6).
- **Íconos de game-icons.net** (CC BY 3.0, dar crédito) para el inventario.

## Descartado por ahora
- **Poly Haven / ambientCG / Freesound / itch.io (KayKit)**: el entorno de Claude no puede descargar de esas webs. Se pueden permitir en Ajustes → Capacidades de Claude si se quieren usar.
- **Phantom Camera**: la cámara actual (sigue al jugador, zoom, se aleja al conducir) es sencilla y basta.
- **Animación por textura (VAT)**: solo hace falta con cientos de enemigos a la vez.
- **Spatial Gardener** (plugin de dreadpon, MIT, revisado el 19/12/2026): pinta plantas a mano en el editor. No encaja: nuestro mundo se genera solo por parcelas y ya usa `MultiMeshInstance3D`. Además está parado desde marzo de 2025 (Godot 4.4) y tiene fallos abiertos desde Godot 4.5 (datos que se corrompen al recargar). Solo volver a mirarlo si hacemos zonas decoradas a mano, y probarlo antes en una copia aparte.

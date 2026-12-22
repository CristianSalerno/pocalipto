# Plan: un solo sistema de personajes (jugador, personas y zombies)

Fecha: 22/12/2026. Estado: **propuesta, sin empezar**. Pedido de Pablo.

## Qué se quiere

- Un **editor de personaje** bueno al empezar la partida: se combinan piezas bien hechas en Blender (pelos, barbas, remeras, pantalones, gorros, accesorios, tatuajes) y se eligen colores.
- **Contexturas:** flaco, normal, gordo; enano; mujer.
- **Un solo sistema para todos:** jugador, personas (NPC) y zombies. Un zombie es una persona.
- **Dos modos:** "mi personaje" (todo el detalle) y "el resto" (barato), para no reventar la PC.
- **Ventajas y desventajas reales y graciosas** según cómo armás el personaje, que se van mostrando mientras lo armás. Botón de azar.
- **Idea para el futuro (solo anotada):** cada jugador que muere queda en el mundo para siempre como zombie, con su aspecto, para los demás jugadores.

## Qué hay hoy (revisado en el código)

- **Ya existe un editor:** `scripts/menus/crear_personaje.gd` con opciones en `datos/personaje.gd` (nombre, sexo, contextura, altura, 7 pieles, 7 peinados, color de pelo, barba, lentes, remera, short, zapatillas), tecla de azar y vista previa. Lo elegido es una "receta" chiquita que ya se guarda y ya viaja por internet.
- **Hay cuatro cuerpos distintos mezclados:**
  1. **Muñeco de caricatura** hecho por código con unas 70 bolitas y cajas (`guido_caricatura.gd`). Lo usan zombies, sobrevivientes, otros jugadores y la vista previa del editor.
  2. **Guido HD**, hecho en Blender por código (`guido_hd.gd`, 55.712 triángulos). Solo lo usa el jugador, y solo si es hombre, de rulos y con bigote o sin nada. Con cualquier otra opción vuelve al muñeco.
  3. **Antebrazo y mano de Guido** (`brazo_guido.gd`), que sirve en tercera y primera persona, con poses (pistola, pala, volante, teléfono).
  4. **Rival**, un modelo viejo con animaciones grabadas (`rival_3d.gd`). Solo los grupos rivales.
- **Las animaciones son por código**, no grabadas (`jugador_3d.gd`, `zancada.gd`). Se adaptan solas a cualquier altura.
- **Los zombies ya son "personas con receta":** se arma un aspecto al azar y después se "zombifica".
- **Ya hay un modo barato:** `fundir_personaje.gd` junta las 70 piezas en unas 11.
- **Niños:** no se encontró ningún niño en el código. A confirmar con Pablo dónde los vio.
- **Lo más valioso que ya tenemos:** el archivo de Blender `formas.py`, que deforma el cuerpo **y toda la ropa a la vez** para hacer contexturas. Con eso, una remera hecha una vez le queda bien al flaco, al normal y al gordo.

## Qué hacen los juegos que salieron bien

- **Project Zomboid:** lo más querido es el sistema de **rasgos con puntos**: los buenos cuestan puntos, los malos te devuelven puntos. Es barato de hacer (una tabla y una pantalla). La ropa esconde la parte del cuerpo que tapa, para que no se asome la piel.
- **Piezas fijas + colores** (Zomboid, Unturned) es barato y da miles de combinaciones. **Barras deslizantes** para la cara (Sims, Fallout) es carísimo.
- **South Park (Fractured But Whole):** la barra de "dificultad" que cambia el color de piel era casi solo un chiste: cambiaba la plata que recibías y cómo te hablaban, no el combate. Nuestra idea (que cambie de verdad cuánto te ven de día y de noche) va más lejos que ese juego. Es decisión de tono de Pablo y Conie, y puede afectar cómo lo recibe la tienda.

## Opciones

| Opción | Qué es | A favor | En contra |
|---|---|---|---|
| **A (recomendada)** | Hacer crecer lo que ya tenemos de Guido HD hasta que sea el sistema único | Todo es nuestro, mantiene el estilo, no se pierden las animaciones ni las manos | Hay que hacer cada pieza en Blender |
| B | Cuerpos de MakeHuman (gratis, CC0) y ropa nuestra | Cuerpos, sexo, edad y peso casi regalados | Aspecto genérico y realista que choca con el estilo; esqueleto nuevo; pesado |
| C | Cuerpos y ropa de Quaternius (CC0) con animaciones grabadas | Lo más rápido para tener muchas piezas | Hay que tirar las animaciones por código y las poses de manos; se pierde la identidad |

## Arquitectura propuesta (opción A)

- **Un solo esqueleto** para todos: los 12 huesos de hoy más las manos.
- **La receta:** una lista cortita con versión: cuerpo, altura, piel, pelo y su color, barba, remera y su color, pantalón, calzado, gorro, accesorios, tatuajes, uñas. Pesa 100–200 bytes. Es la que ya se guarda y se manda por internet, ampliada.
- **Piezas en Blender:** todas modeladas sobre el cuerpo normal. `formas.py` les da las contexturas (hay que sumar gordo y mujer). Enano y niño, cambiando el largo de los huesos.
- **Cosas rígidas** (gorros, lentes, mochila): pegadas a un hueso.
- **Ropa:** cada prenda dice qué parte del cuerpo tapa, y esa parte no se dibuja.
- **Colores:** piel, pelo, ropa y uñas con selector. Tatuajes como calcomanías sobre la piel.
- **Manos de primera persona:** las mismas de hoy, con color de piel, largo y uñas de la receta.
- **Dos armadores a partir de la misma receta:**
  - **"Mi personaje":** piezas separadas, contextura viva, dedos.
  - **"El resto":** se hornea una vez (por la cola `Reparto`): todo junto en una sola pieza de 3 a 5 mil triángulos, sin dedos, con versión simple de lejos.
- **Zombies:** receta + capa "zombificar" (piel enferma, heridas, ropa rota).
- **Rasgos:** una tabla nueva (por ejemplo `datos/rasgos.gd`) que **calcula** las ventajas y desventajas a partir de la receta; no se guardan aparte. El editor las muestra en vivo.

## Fases

1. **Rasgos y panel de "a favor / en contra"** en el editor que ya existe, con las opciones de hoy (contextura, altura). No necesita arte. Es el paso más chico y ya se puede jugar.
2. **Catálogo de piezas y receta nueva.** Que Guido HD acepte todas las opciones de hoy (los otros peinados, barba, mujer), así el jugador nunca vuelve al muñeco.
3. **Armador barato "el resto".** Pasar sobrevivientes y otros jugadores, y después los zombies con su capa. Retirar el muñeco de caricatura y el modelo viejo del rival.
4. **Contexturas nuevas** (gordo, enano, niño) y después gorros, accesorios, tatuajes, uñas y variantes de manos.
5. **Jugadores muertos que quedan como zombies.** Solo si las hordas lo piden, animación por textura para cientos de zombies.

## Primeras ideas de rasgos (a ajustar)

| Elección | A favor | En contra |
|---|---|---|
| Gordo | Aguanta más golpes y más frío | Se cansa antes, siempre tiene hambre, a veces se cae al correr |
| Flaco | Corre más, hace menos ruido | Aguanta menos golpes, pasa más frío |
| Alto | Llega a lugares altos, ve por encima de cosas | Lo ven de más lejos |
| Enano | Se esconde en cualquier lado, más difícil de agarrar | Pasos cortos, no llega a lo alto |
| Piel oscura | Lo ven menos de noche | Lo ven más de día |
| Piel clara | Lo ven menos de día (a definir) | Lo ven más de noche, se quema al sol |
| Lentes | (ninguna) | Si se caen o se rompen, ve borroso |

## Dudas para Pablo y Conie

- ¿Dónde hay niños hoy? En el código no aparecen.
- ¿Hasta dónde van los efectos por color de piel? (tono del juego y recepción en la tienda)
- ¿Los 55 mil triángulos de Guido HD son el techo para "mi personaje"?
- ¿Rasgos con puntos como Zomboid (los buenos cuestan, los malos devuelven) o cada elección trae su ventaja y su desventaja y listo?

## Herramientas revisadas

Solo se pueden usar licencias CC0, MIT, Apache 2.0, OFL o CC BY.

| Herramienta | Licencia | Veredicto |
|---|---|---|
| MakeHuman / MPFB2 (Blender) | Programa GPL; lo exportado CC0 | Sirve para sacar cuerpos de referencia; estilo genérico |
| Humanizer (Godot) | AGPL | No se puede usar |
| Quaternius (cuerpos, ropa, animaciones) | CC0 | Buena referencia o relleno; estilo distinto |
| imp0str Modular 3D Character System | De pago, sin redistribuir | No |
| Configura (plugin Godot) | Comercial | No |
| Plugin de animación por textura de antzGames | MIT | Más adelante, solo si hace falta para hordas |
| Mixamo | Condiciones de Adobe | Evitar |

Enlaces: [Zomboid, creación de personaje](https://wiki.indifferentbroccoli.com/ProjectZomboid/CharacterCreation) · [Zomboid, ropa](https://projectzomboid.com/blog/?p=7135) · [South Park, barra de dificultad](https://www.pcgamer.com/south-park-the-fractured-but-whole-difficulty-slider-also-changes-your-skin-color/) · [Godot, personalización de personajes](https://forum.godotengine.org/t/character-customization-in-godot-3d/59840) · [MPFB2](https://github.com/makehumancommunity/mpfb2) · [Quaternius, cuerpos base](https://quaternius.com/packs/universalbasecharacters.html) · [Godot, animar miles con texturas](https://docs.godotengine.org/en/stable/tutorials/performance/vertex_animation/animating_thousands_of_fish.html)

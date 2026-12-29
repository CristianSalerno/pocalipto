# Instrucciones para Claude (proyecto Pocalipto)

- Dueño del proyecto: Conie. No tiene experiencia en desarrollo de juegos: explica las cosas en español, de forma simple.
- Motor: **Godot 4.7.2**, lenguaje **GDScript**. Todo el código, los comentarios y los nombres de variables van en español.
- Plataformas objetivo: macOS y Windows (Steam).
- **Versión 3D** (desde el 10/12/2026): el juego empieza en el menú `escenas/menu_principal.tscn` (scripts en `scripts/menus/`), y la partida es `escenas/mundo_3d.tscn` (script `scripts/3d/mundo_3d.gd`). Los ajustes (volumen, pantalla completa, hora de inicio) están en el autoload `Ajustes` (`scripts/ajustes.gd`). 1 casilla del mapa = 1 metro. El mapa de texto está en `datos/mapa.gd`. La versión 2D antigua está guardada en `_a_borrar/version_2d/` (Godot la ignora).
- **Recursos de fuera:** cada vez que se añada algo que no hayamos hecho nosotros (fuente, textura, sonido, librería), anótalo el mismo día en `CREDITOS.md` (autor, enlace, licencia). Solo licencias CC0, MIT, Apache 2.0, OFL o CC BY.
- **Tecnologías:** `stack-para-compartir.md` (guía de Conie) y `TECNOLOGIAS.md` (qué se ha adoptado, qué está pendiente y qué se descartó). Léelos antes de meter una librería nueva.
- **Aldeas:** cuando Pablo pase una aldea nueva (casi siempre un enlace a un artefacto), sigue `ALDEAS.md` paso a paso.
- La lista de trabajo está en `BACKLOG.md`. El registro de lo hecho está en `DIARIO.md`.

## Reglas de trabajo
1. Haz las tareas de `BACKLOG.md` en orden. Salta las marcadas `[!]`.
2. Antes de terminar una tarea, **prueba el juego** con Godot (sin errores al cargar ni al ejecutar unos segundos). Si se puede, saca una captura.
3. No rompas lo que ya funciona: el juego tiene que poder ejecutarse al terminar cada tarea.
4. Marca la tarea como `[x]` en `BACKLOG.md` y añade una entrada al principio de `DIARIO.md` con: fecha, tarea, qué cambió, cómo probarlo (teclas) y dudas para Conie.
5. Si empiezas una tarea, márcala `[~]` en `BACKLOG.md` mientras trabajas: así otra sesión (por ejemplo la tarea programada diaria) no hace la misma a la vez. No cojas tareas marcadas `[~]`.
6. Si una tarea necesita una decisión de Conie, márcala `[!]`, explica la duda en `DIARIO.md` y pasa a la siguiente.
7. No borres archivos de Conie. Si algo sobra, muévelo a `_a_borrar/`.
8. **Rendimiento** (desde el 20/12/2026): si una tarea añade cosas al mundo (personajes, efectos, luces, lugares, piezas), antes de darla por buena pasa `tools/rendimiento/comprobar.sh` (unos 8 minutos, con ventana pero sin robar el foco; cierra antes cualquier otro Godot). Falla si algún caso baja de la meta: peor 1 % de los fotogramas por encima de 80 fps y ningún tirón de más de 25 ms. Lo nuevo que se cree en mitad de la partida, pásalo por la cola `Reparto` (`scripts/reparto.gd`), y no crees materiales nuevos en cada golpe o disparo (uno compartido, creado al cargar). Detalles en `PLAN_RENDIMIENTO.md`.
9. **Pull requests** (desde el 27/12/2026, pedido por Cristian): el título y la descripción van siempre **en inglés** y con capturas de lo que se hizo (en una carpeta `_capturas_…/` con `.gdignore`, enlazadas en la descripción).

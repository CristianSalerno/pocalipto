# Plan de rendimiento · "80 fps siempre y cero congelamientos"

Pedido por Pablo (19/12/2026): pasar de **80 fps en todos los casos**, a pantalla completa y FHD, y
acabar con los **congelamientos cuando aparecen cosas nuevas**. Cuanto más rápido, mejor.

- **Dónde se trabaja:** carpeta `/Users/malborosinr/Projects/Games/pocalipto-rendimiento`, rama `experimento/rendimiento-80` (sale de `main`). La carpeta principal no se toca: ahí hay otra sesión con el experimento del agua a medias.
- **Estado (20/12/2026, noche):** R-00 a R-07 y R-09 hechas; R-06 sin los tres niveles de calidad; R-08 a medias. Ver la sección 6 "Estado" al final.

---

## 1. Qué medí hoy (punto de partida)

Mac M3 Pro, ventana 2560×1440, 3D a FHD (1920×1080), todo en calidad alta. Recorrido: el jugador va
recto a 22 m/s (como en coche) durante 40 s. Un "tirón" es un fotograma de más de 25 ms (se nota);
un "congelamiento", de más de 50 ms.

| Caso | fps medio | peor 1 % | fotograma más lento | tirones | congelamientos |
|---|---|---|---|---|---|
| Campo hacia el norte, día | 121 | 81 | 78 ms | 2 | 1 |
| Campo hacia el este, noche | 112 | 73 | 49 ms | 6 | 0 |
| Campo hacia el sur, noche | 111 | 76 | 28 ms | 3 | 0 |
| Campo hacia el oeste, noche | 119 | 67 | 64 ms | 7 | 1 |
| **Dentro del barrio, noche** | **97** | **52** | **79 ms** | **9** | **4** |
| **Campo este, noche, PRIMERA VEZ** (caché de sombreadores vacía) | **87** | **27** | **117 ms** | **73** | **15** |

Ojo con estos números: mientras medía había otras sesiones de Claude corriendo Godot (capturas de
clima y de luces), así que tienen ruido. Una pasada de "este, día" dio 119 fps y 2 tirones, y otra
igual dio 102 fps y 69 tirones solo por eso. **La primera historia de la noche es volver a medir
con la máquina sola.** (Y un aviso para Pablo: si juegas mientras otra sesión corre Godot, vas a
notar tirones que no son del juego.)

**De qué está hecho el mundo al empezar** (`tools/rendimiento/censo.gd`):

| Qué | Cuánto | Por qué importa |
|---|---|---|
| Nodos en total | 22.544 | Cada uno cuesta un poco en cada fotograma |
| Piezas que se dibujan sueltas (MeshInstance3D) | 14.047 | Cada pieza es una orden aparte a la tarjeta gráfica |
| Formas (mallas) distintas | 6.131 | Si fueran pocas, Godot las dibujaría en grupo |
| Materiales distintos | 1.903 | Igual: materiales repetidos = dibujo en grupo |
| Órdenes de dibujo por fotograma en el barrio | 2.710 | En el campo son ~250-400 |
| Luces con sombra | 51 (de 62) | Cada sombra vuelve a dibujar lo que tiene cerca |
| Cuerpos y formas de choque | 1.251 y 2.878 | Casi una por casilla de pared |
| Infectados al empezar | 63 | Cada uno son 88 nodos y **69 piezas dibujadas**, con formas y materiales propios |

**Cuánto tarda crear cada cosa** (ya en caliente): infectado 1,6 ms · coche 4,6 ms · parcela de campo 2,5 ms · choques de una parcela 1,6 ms.

## 2. Lo que encontré (diagnóstico)

1. **Los congelamientos gordos son sombreadores compilándose.** La primera vez que algo aparece en pantalla (un infectado, un coche con faros, lluvia, agua, un fogonazo...), la tarjeta gráfica tiene que "preparar" su material y el juego se para. Prueba: el mismo recorrido pasa de 6 tirones a **73**, con 15 congelamientos de hasta 117 ms, solo por tener la caché vacía. Es lo que vive cualquier jugador la primera vez (y cada vez que se actualiza el juego o el driver).
2. **Tirón fijo cada 64 metros en el campo.** Al cruzar de parcela, en UN solo fotograma se borran hasta 9 parcelas, se crean los choques de 3 y se crean 2 parcelas nuevas con sus infectados (`mundo_grande.gd`, `_process`). Da 27-35 ms cada vez. El reparto que hay ("2 parcelas por fotograma") no mira el reloj ni incluye los borrados ni los choques.
3. **Apariciones en bloque.** La horda crea todos sus infectados en el mismo fotograma (`_lanzar_horda`), igual que la gente de una parcela, los coches abandonados y los asaltantes. 30 infectados × 1,6 ms = 50 ms de golpe, sin contar que luego hay que dibujarlos por primera vez.
4. **El barrio se dibuja pieza a pieza.** Cada casilla de pared son 4-10 piezas sueltas más un cuerpo de choque propio (`_crear_pared`); muebles, vallas y farolas igual. Por eso en el barrio hay 2.710 órdenes de dibujo y el peor 1 % cae a 52 fps.
5. **Los personajes son carísimos.** Cada infectado, superviviente o rival construye su propia esfera y su propio cubo y sus propios materiales (`guido_caricatura.gd`), así que Godot no puede agruparlos: 63 infectados = unas 4.300 piezas sueltas, que además entran en las sombras.
6. **51 luces con sombra.** Las farolas y lámparas ya se apagan con la distancia, pero no hay un tope de cuántas sombras hay a la vez, y cada personaje que se mueve cerca obliga a rehacerlas.
7. **Trabajo repetido en cada fotograma.** El código busca "todos los nodos del grupo X" 110 veces repartidas por los scripts, muchas en cada fotograma (lo más cercano para usar con E, lugares por descubrir, techos...). Cada infectado decide y mira si te ve 60 veces por segundo aunque esté a 200 m.
8. **Pantalla completa de verdad sin medir.** En el monitor 5K el 3D va a FHD pero luego se amplía (FSR) a 5120×2880 y el HUD se dibuja a 5K. Las medidas de hoy son en ventana; falta la medida real a pantalla completa en los dos monitores.

## 3. Meta (cómo sabremos que está hecho)

En el M3 Pro, **pantalla completa, FHD, calidad alta**, en el monitor 5K y en el del portátil:

- **fps:** el **peor 1 %** por encima de 80 en todos los casos de la lista (no solo la media).
- **Tirones:** **cero** fotogramas de más de 25 ms en los recorridos, también con la caché de sombreadores vacía. (Deseable: ninguno de más de 16 ms.)
- **Se ve igual:** capturas antes/después de las mismas escenas, sin diferencias que se noten.
- Cada mejora con su **interruptor en F2 → Rendimiento**, para comparar en el juego.

**Casos a medir** (3 pasadas cada uno, se toma la mediana; antes de medir, comprobar que no hay otro Godot abierto):
quieto en el barrio de día y de noche · vuelta por el barrio de noche · campo a 22 m/s hacia los 4 lados · bosque denso · horda de noche (el máximo de infectados) · lluvia y tormenta · en coche de noche con faros, en tercera y en primera persona · vista desde arriba con el zoom al máximo · pueblo, gasolinera y granja · todo lo anterior con la caché vacía.

## 4. Las historias (en este orden)

Cada una: se implementa → se mide antes y después → capturas para ver que se ve igual → se anota en `DIARIO.md` y `BACKLOG.md` → commit en la rama. Si una no mejora o rompe algo, se deja apagada con su interruptor y se anota por qué.

### R-00 · Medir bien antes de tocar
- Completar `tools/rendimiento/`: `medir_recorrido.gd` (ya hecho: recorre y cuenta tirones) y `censo.gd` (ya hecho) con los casos que faltan (horda, lluvia, coche con faros, zoom máximo, primera persona, lugares) y un modo **pantalla completa real**.
- Modo "primera vez": un `override.cfg` temporal que cambia la carpeta de datos del juego, así la caché de sombreadores empieza vacía sin borrar la de Pablo.
- `medir_todo.sh` que pase todos los casos 3 veces y saque una tabla. Guardar la tabla base en `_capturas_rendimiento/`.
- Ampliar F3: además de los fps, el fotograma más lento de los últimos segundos y un contador de tirones (para que Pablo lo vea jugando).
- **Hecho cuando:** hay una tabla base fiable de todos los casos, medida con la máquina sola.

### R-01 · Cola de trabajo con presupuesto (la solución "universal" a los tirones)
- Un único sitio (autoload `Reparto`) por donde pasa **todo lo que se crea o se borra** durante la partida: parcelas, choques, infectados, coches, supervivientes, asaltantes, objetos. Cada fotograma hace trabajo hasta gastar un tope de tiempo (por ejemplo 2 ms) y deja el resto para el siguiente; lo más cercano al jugador va primero.
- Pasar por la cola: `_crear_parcela`, `_crear_fisica`, los borrados de parcelas, `_poner_gente`, `_lanzar_horda`, `poner_asaltantes`, los coches abandonados.
- **Hecho cuando:** en el recorrido de campo y al lanzar la horda no hay ningún fotograma de más de 25 ms (en caliente).

### R-02 · Precalentar sombreadores en la pantalla de carga
- Durante la carga (con la pantalla de "cargando" delante), poner delante de la cámara una muestra de **cada cosa que puede aparecer**: infectado normal y radiactivo (con su luz y sus motas), superviviente, rival, cada modelo de coche con faros y humo, bici, lluvia y rayos, agua, hierba, luciérnagas, fogonazo, sangre y parpadeo rojo, cada lugar, las piezas de construcción, luces omni y foco con y sin sombra. Unos fotogramas y se quitan.
- Dejar de crear materiales nuevos en mitad de la partida (por ejemplo `_parpadeo_rojo` crea uno en cada golpe): materiales compartidos creados al cargar.
- Revisar los ajustes de Godot 4.7 para compilar en segundo plano y que los instalables lleven la caché.
- **Hecho cuando:** el recorrido con la caché vacía da los mismos tirones que en caliente.

### R-03 · Campo que se crea sin que se note
- Preparar los datos de cada parcela (suelo, posiciones de árboles, ruido) en **hilos aparte** y solo engancharla al mundo en el hilo principal.
- **Reutilizar** parcelas en vez de borrar y crear (se recolocan).
- Choques del campo: una sola forma compuesta por parcela, o solo los árboles cercanos al jugador.
- Pedir las parcelas con antelación según la velocidad y la dirección (más lejos si vas en coche).
- **Hecho cuando:** crear una parcela cuesta menos de 0,5 ms en el hilo principal y el recorrido a 30 m/s no tiene tirones.

### R-04 · Personajes baratos
- Una sola esfera y un solo cubo compartidos por **todos** los personajes, y el color por instancia en vez de un material por color: Godot los agrupa solo.
- Fundir las piezas que no se mueven entre sí (cabeza con cara y pelo, torso, cada tramo de brazo y pierna): de 69 piezas a unas 11 por personaje.
- Versión simple para lejos (más de ~25 m) y sin sombra a partir de cierta distancia.
- Reserva de infectados ya construidos (se reutilizan al morir o al alejarse).
- **Hecho cuando:** un infectado son como mucho 15 piezas, crear uno cuesta menos de 0,3 ms y la horda no baja de 80 fps.

### R-05 · Barrio fundido
- Juntar lo que no se mueve (paredes, suelos, zócalos, aceras, muebles fijos, vallas) en **pocas mallas grandes por zona** (trozos de ~16 m) y por material. Lo que cambia (puertas, ventanas, lo que se rompe o se desmonta, las paredes que bajan cuando tapan) sigue suelto o se resuelve por trozo.
- Un cuerpo de choque por trozo en vez de uno por casilla.
- **Hecho cuando:** en el barrio hay menos de 800 órdenes de dibujo y el peor 1 % pasa de 80 fps. Ojo: es la historia con más riesgo de romper cosas (construir, romper, guardar partida); probar todo eso.

### R-06 · Luces y efectos con presupuesto
- Tope de sombras a la vez: solo las 4-6 luces más cercanas tienen sombra; las demás, luz sin sombra.
- Que las sombras de farolas y lámparas no se rehagan por personajes lejanos.
- Medir uno por uno (con `QUITAR=` en `medir.gd`) niebla con volumen, SSAO, brillo, desenfoque y suavizado, y dejar tres niveles claros (Baja / Media / Alta) en Opciones, con "Alta" cumpliendo la meta.
- **Hecho cuando:** de noche en el barrio, el coste de la tarjeta gráfica baja y se ve igual en las capturas.

### R-07 · Menos trabajo por fotograma
- Sacar el perfil de qué scripts gastan más y atacar los primeros.
- Listas guardadas en vez de buscar grupos cada fotograma; "lo más cercano para usar con E" y "lugares por descubrir" 5-10 veces por segundo.
- Infectados y supervivientes lejanos: piensan 5 veces por segundo y no se animan si no se ven.
- **Hecho cuando:** el tiempo de scripts por fotograma baja a la mitad en el barrio con 60 infectados.

### R-08 · Pantalla completa de verdad y suavidad
- Medir y afinar a pantalla completa en el 5K y en el portátil: coste de ampliar a 5K, HUD a 5K, sincronía vertical.
- Activar la interpolación de físicas (el juego calcula 60 veces por segundo; sin ella, a 80-120 fps el movimiento va a saltitos aunque los fps sean altos).
- **Hecho cuando:** la meta del punto 3 se cumple a pantalla completa en los dos monitores.

### R-09 · Que no se vuelva a estropear
- `tools/rendimiento/comprobar.sh`: pasa los casos y **falla** si alguno baja de la meta. Anotarlo en `CLAUDE.md` como paso obligado antes de dar por buena una tarea que añada cosas al mundo.
- Tabla final antes/después en `DIARIO.md`, con cómo probarlo y las dudas para Conie y Pablo.

## 5. Reglas para la sesión de la noche

- Trabajar **solo** en `/Users/malborosinr/Projects/Games/pocalipto-rendimiento` (rama `experimento/rendimiento-80`). No tocar la carpeta principal ni las otras ramas. Commits locales por historia; **sin push y sin mezclar a `main`**: eso lo decide Pablo al probar.
- Sin pausas ni preguntas: las dudas van a `DIARIO.md`. Todo el código y los comentarios en español.
- **Nunca robar el foco ni el ratón** (pedido de Pablo, 19/12): ventanas con `FLAG_NO_FOCUS`, y jamás atrapar el cursor. La primera persona lo atrapa (`scripts/raton_fp.gd`): para medirla, colocar la cámara a mano sin llamar a `mundo.cambiar_vista()` ni usar `MOUSE_MODE_CAPTURED`. La pantalla completa real se mide solo en la pantalla del portátil y sin foco; lo que se pueda, con `--headless`.
- Pruebas con ventana siempre con `tools/rendimiento/godot_quieto.sh` (no roba el foco) y cerrando lo que se abre. Antes de medir, `pgrep -x godot` debe dar 0.
- No romper nada: después de cada historia, el juego arranca sin errores, y se prueba construir, romper, guardar y cargar, subir al coche y la bici, la horda y el online básico.
- Cada mejora con su interruptor en F2 → Rendimiento.
- Al terminar: tabla antes/después, qué quedó hecho, qué no y por qué, y cómo probarlo.

---

## 6. Estado (20/12/2026, al terminar la noche)

Medido al final (detalle en `_capturas_rendimiento/final_20dic/tablas.md` y en la entrada del 20/12 de `DIARIO.md`). Peor 1 % en fps (meta: más de 80) y tirones de más de 25 ms (meta: 0):

| Caso (noche salvo el zoom) | Ventana 2560×1440, intercalado antes → después | Pantalla completa del portátil, antes → después |
|---|---|---|
| Barrio | 79 → 79 · 0 → 0 tirones 🟡 | 82 → **90** · 0 → 0 ✅ |
| Campo al este | 77 → **82** · 0 → 0 ✅ | 88 → **93** · 0 → 0 ✅ |
| Campo al sur | 77 → **86** · 0 → 0 ✅ | |
| Coche con faros | 77 → **84** · 1 → 0 ✅ | |
| Primera persona | 83 → **91** · 2 → 0 ✅ | |
| Gasolinera | 76 → 78 · 0 → 0 🟡 | |
| Zoom máximo (día) | 75 → **82** · 0 → 0 ✅ | |
| Horda máxima | 69 → **82** · 1 → **0** ✅ (tras el arreglo de las astillas) | 77 → **81** · 1 → **0** ✅ |

Los fps medios casi no cambian (115-120; horda ~100): lo que mejora es que no quedan fotogramas lentos. **Sin hacer:** los 17 casos completos con la máquina sola (esta noche había otras sesiones abriendo Godot; ver `DIARIO.md`), el monitor 5K, los niveles Baja / Media / Alta.

| Historia | Estado | Notas |
|---|---|---|
| R-00 Medir bien | ✅ | 17 casos × 3 pasadas, "primera vez", APAGAR/QUITAR, fotos iguales, F3 con tirones. Base con la máquina sola en `_capturas_rendimiento/base_20dic/`. |
| R-01 Cola de trabajo | ✅ | `scripts/reparto.gd`. Parcelas, choques, coches abandonados, gente del campo y horda. **No** pasan por la cola: asaltantes (`poner_asaltantes` devuelve la lista al momento; son pocos) ni objetos sueltos. |
| R-02 Precalentar | ✅ | `scripts/3d/precalentar.gd` + material rojo y astillas compartidos (las astillas daban el último tirón de la horda). La "primera vez" de verdad no se puede reproducir en este Mac (macOS guarda su propia caché de sombreadores). No se tocaron ajustes de compilación en segundo plano ni los instalables. |
| R-03 Campo en hilos | ✅ (parcial) | Datos en WorkerThreadPool, rayas en una malla, un solo tronco de choque. **No** se hizo: reutilizar parcelas, choque compuesto por parcela, pedirlas según la velocidad (con la cola ya no hay tirones, no hizo falta). |
| R-04 Personajes baratos | ✅ (parcial) | 13 piezas por infectado (antes ~70), mallas compartidas por forma. **No** se hizo: versión simple de lejos ni reserva de infectados (crear uno sigue costando ~1,5 ms, pero la cola los reparte de a uno). |
| R-05 Barrio fundido | ✅ | `scripts/3d/fundir_barrio.gd`. Choques: siguen uno por casilla de pared (no daba tirones ni fps). |
| R-06 Luces y efectos | ✅ (parcial) | Tope de 8 sombras, niebla 48, SSAO bajo, coste de cada efecto medido. **No** se hicieron los niveles Baja / Media / Alta en Opciones. |
| R-07 Menos trabajo | ✅ (parcial) | Infectados lejanos "dormidos" y búsqueda de E 10 veces/s. No se sacó un perfil por script (el monitor de Godot no separa scripts del resto); no se tocaron los supervivientes. |
| R-08 Pantalla completa | ⚠️ `[!]` | Medida a pantalla completa en el portátil (3024×1964): cumple la meta en barrio, campo y horda. El monitor 5K no se midió (es la pantalla de Pablo). Interpolación de físicas del motor: no (ya hay `suavizado_visual.gd` para Guido y vehículos; prender la del motor lo duplicaría). |
| R-09 Que no se estropee | ✅ | `tools/rendimiento/comprobar.sh` + regla 8 de `CLAUDE.md`. |

---

## 7. Optimización del 21/12/2026 (después de pasto tupido, árboles nuevos, cielo y clima)

Rama `worktree-agent-ac53b0a0b9c3e0184` (sin mezclar a `main`). Mac M3 Pro, ventana 2560×1440, 3D a FHD.

### 7.1 Qué pasaba
Desde el 20/12 el juego bajó de ~115 fps a **55-68 fps**. Medido apagando una cosa por vez
(`tools/rendimiento/perfil.gd`, quieto, noche):

| Qué cuesta (ms por fotograma) | Barrio | Campo |
|---|---|---|
| Pasto vivo (casi todo el anillo cercano, el tupido) | 3,9 | 1,9 (después de optimizar; antes ~3,9) |
| Suavizado de bordes MSAA 2x (sobre todo por las briznas) | 2,4 | 1,5-2,4 |
| Sombra de la luna | 1,6 | 1,0 |
| Desenfoque de lo lejano (DOF) | 1,4 | 1,4 |
| SSAO | 0,9 | 1,0 |
| Sombras de farolas | 0,8 | 0,4 |
| Brillo (glow) | 0,4 | 0,4 |
| Todos los scripts juntos | < 1 | < 1 |
| Árboles nuevos, plantas, piezas, cielo FF, niebla con volumen | ~0-0,3 cada uno | |

- **Lo que frena es la tarjeta gráfica**, no el procesador: dibujando el 3D a la mitad de
  resolución pasa de 70 a 113 fps; apagar scripts no cambia casi nada.
- El pasto tupido son ~1 millón de triángulos muy finitos (1-2 píxeles de ancho visto desde la
  cámara): la tarjeta pierde mucho en triángulos tan chicos, y el MSAA lo multiplica.
- Los **tirones** al moverse salían de crear los choques de cada parcela (20-25 ms de golpe: se
  calculaban las cajas del agua en el hilo principal y se armaba el cuerpo dentro del árbol de escena).
- Metal no da tiempos por pase de la tarjeta (`get_captured_timestamp_*` da 0), por eso se mide
  apagando cosas.

### 7.2 Qué se hizo (mismo aspecto)
1. **Pasto: vértices compartidos** (`st.index()` en `_mata`): la tarjeta calcula cada vértice una
   vez y no tres. Igual a la vista.
2. **Pasto: matas que no existen no calculan nada** (calles, casas, claros): el sombreador las
   aplasta a un punto antes de calcular viento, pisadas y color (`shaders/pasto.gdshader`).
3. **Pasto: no se crean las matas que caen dentro del anillo de dentro** (antes se creaban y se
   escondían): ~15-25 % menos matas en los anillos medio y lejano.
4. **Pasto en trozos** (mejora `pasto_trozos`, F2 → Rendimiento): cada anillo en ~5×5 trozos con su
   caja; lo que queda fuera de pantalla no se dibuja (ayuda sobre todo en primera persona).
5. **LOD en árboles, plantas, piedras y piezas nuevas** (mejora `lods`): `ImporterMesh.generate_lods`
   como hace Godot al importar (se perdía al juntar piezas con SurfaceTool). El motor elige con
   error de menos de 1 píxel.
6. **Desenfoque lejano en calidad baja** (mejora `dof_bajo`): el desenfoque es muy suave (0,08), se
   ve igual. Ahorra poco (~0,1-0,3 ms).
7. **Choques de las parcelas sin tirón**: el cuerpo se arma fuera del árbol de escena y se engancha
   al final, y las cajas del agua se calculan en el hilo de la parcela (`_calcular_fisica_agua`).
   De 20-25 ms a 6-7 ms por parcela.
8. Herramientas: `perfil.gd` (apaga una cosa por vez y mide), `deriva.gd` (¿se pone lento con el
   tiempo? No), `censo_dibujo.gd` (qué piezas se dibujan y cuántos triángulos), `QUITAR=` también
   apaga mejoras de MundoVivo y F2, `POCALIPTO_REPARTO_LENTO=1` avisa de cada trabajo del Reparto de
   más de 4 ms, y `medir_casos.sh` ahora muestra los `SHADER ERROR`.

### 7.3 Antes → después (intercalado, 2 pasadas de 20 s, mediana)
Ojo: la máquina tenía ruido (Steam abierto, ±10 %). Intercalar antes/después reparte ese ruido.

| Caso | fps medio | peor 1 % | más lento (ms) | tirones >25 ms |
|---|---|---|---|---|
| Barrio, noche | 57 → **69** | 41 → **50** | 55 → 45 | 13 → **3** |
| Bosque, día | 68 → 72 | 56 → 57 | 38 → 39 | 8 → **2** |
| Bosque, noche | 66 → **72** | 50 → **57** | 45 → 40 | 10 → **2** |
| Coche, noche | 64 → **74** | 40 → **53** | 45 → 42 | 11 → **4** |
| Campo este, noche | 64 → **72** | 46 → **54** | 44 → 54 | 7 → 4 |
| Primera persona, noche | 64 → **74** | 37 → **48** | 47 → 46 | 26 → **10** |
| Horda, noche | 55 → 60 | 43 → 48 | 39 → **23** | 4 → **0** |
| Campo norte, día | 64 → **76** | 52 → 54 | 44 → 40 | 4 → 3 |
| Pueblo, noche | 58 → 60 | 42 → 45 | 48 → 46 | 8 → 4 |
| Quieto en el barrio, día | 59 → 64 | 51 → 46 | 22 → 35 | 0 → 10 (*) |

(*) Una de las dos pasadas de "después" tuvo 19 tirones estando quieto y la otra 0: parece ruido de
la máquina, pero falta confirmarlo. Detalle en `_capturas_rendimiento/optimizacion_21dic/`.

**Resultado:** +10-20 % de fps medio, peor 1 % bastante mejor y tirones a un tercio. **No** se llega a
la meta (peor 1 % > 80): lo que cuesta de verdad (pasto tupido, MSAA, sombras, desenfoque) no se
puede abaratar mucho más sin que se note.

### 7.4 Lo que queda (para decidir; todo cambiaría algo el aspecto)
| Opción | Ganancia estimada | Qué se nota |
|---|---|---|
| Escalado MetalFX / FSR 2 (3D al ~67 % y ampliado) como opción | +30-50 % | pasto algo más blando, algún rastro al moverse |
| Anillo cercano del pasto con matas un poco más separadas y briznas más anchas | +1-2 ms | pasto un pelo menos fino |
| Sin MSAA (o FXAA/TAA) | +1,5-2,4 ms | bordes de briznas con dientes (FXAA) o más blandos (TAA) |
| Sombra de la luna más corta (20 m) o con menos calidad | +0,5-1 ms | sombras lejanas de noche |
| Muebles/ventanas sin sombra de luna (capa con `shadow_caster_mask`) | ~0,3 ms | nada si el techo siempre tapa |
| Bicis aparcadas fundidas en una malla (hoy ~36 piezas cada una, ~700 órdenes) | menos CPU | nada |
| Tirones que quedan: `_etapa_parcela` 1 y 2 (cabañas, ambientación: 14-24 ms la primera vez) y `_coche_abandonado` (13 ms) | tirones | nada |

## 8. Fluidez del 24/12/2026 (pueblos con casas amuebladas y techos)

Cuatro ahorros nuevos en `Ajustes.ahorro`, encendidos de fábrica:

| Ahorro | Qué hace | Medido (sin → con) |
|---|---|---|
| `sombra_muebles` | Los muebles bajo techo no hacen sombra de luna | casa 20 por fuera: 3738 → 2806 órdenes de dibujo |
| `sombra_unida` | Cada piso hace su sombra de una sola pieza | casa 20 por fuera: 2106 → 1410; casa 50: −12 % |
| `creacion_fina` | Brotes en otro hilo; techos, casas y parcelas por trozos; precargas | mismo mapa (semilla 4321), trabajos del `Reparto` de más de 4 ms: 38 → 5; el peor: 96,5 → 12,1 ms |
| `calculo_fino` | Infectados lejanos dormidos, caminos por turnos, animación a 10 Hz fuera de cámara, bicis dormidas, luz del día un fotograma sí y otro no | tabla de abajo |

Cálculo por paso (mediana, en µs):

| Caso | Sin | Con |
|---|---|---|
| 46 infectados paseando | 958 | 712 |
| 100 infectados | 1983 | 1131 |
| 100 infectados, 45 persiguiendo | 6183 | 4109 |
| Voces | 120 | 61 |
| 18 bicis | 248 | 32 |
| `mundo._process` (media) | 1220 | 1109 |

Recorrido por 12 casas de los pueblos: cerca de un 20 % menos de órdenes de dibujo en total, muy
desigual según la casa. En el barrio inicial no cambia (~3500).

Cuidado al leerlo: los paseos de `creacion_fina` son una sola pasada de cada uno y con la computadora
cargada: valen como orden de magnitud. Con el ahorro puesto todavía pasan de 5 ms `_parcela_encargada` (12,1),
el nacimiento de animales (12,3) y a veces `crear_enemigo` (5,6). La precarga de bicis y puertas
(`precalentar.gd`) no depende del interruptor, y no se midió cuánto alarga la pantalla de carga. Los fps totales no se pudieron medir: la computadora estaba muy cargada con otros trabajos y los tiempos salían distintos en cada pasada (MS-27).

**Lo que queda:** el barrio inicial (MS-25) y la tabla de 7.4, que sigue valiendo.

## 9. Los recortes que más rinden (26/12/2026, rama ar-fps)

Punto de partida: barrio de noche, quieto, ventana 2560×1440 y 3D en 1080, unos 21 ms por fotograma. Unos
11 dependen de cuántos píxeles se calculan. Los guiones suman 1,3 ms por fotograma: ahí no hay nada grande.

| Interruptor (F2) | Qué recorta | Ahorro medido (prender y apagar intercalado) |
|---|---|---|
| `res_75` | El 3D al 75 % de la altura elegida (de 1080 a 810 líneas), ampliado con FSR; nunca menos de 720 | 3,8 a 5,6 ms |
| `sol_corto` | Sol: 2 trozos y 30 m (antes 4 y 40). Luna: 22 m (antes 30) | 0,4 ms de día y 2,1 de noche en la medición más larga; antes salió entre −1,3 y 2,4 |
| `sin_dof` | Sin desenfoque de lo lejano en la vista de arriba | 0,7 a 0,8 ms en la más larga; las cortas, puro ruido |
| `ssao_noche` | SSAO solo de día | 0,6 a 2,4 ms de noche |
| `sombra_filtro` | Un escalón menos de muestras en los bordes | Sin demostrar: 0,2 ms de día, de noche contradictorio |
| **Los cinco juntos** | | **quieto, de noche: 22,0 → 15,3 ms (una medición)** |

En movimiento (`medir_recorrido.gd`, barrio de noche, fps medios de cada pasada):

| Tanda | Antes | Ahora |
|---|---|---|
| Computadora cargada (20 y 15 s) | 46, 50, 60, 58 | 77, 15, 53, 77 |
| Más tranquila, alternadas (5 s) | 33, 33, 38 | 53, 51, 87 |

La primera tanda no es concluyente. En ella, tres de las cuatro pasadas nuevas tuvieron un tirón de cerca de
1 segundo o más; en las tres de la segunda no volvió. Lo más probable es la carga de fuera, pero no está demostrado.
La meta de la sección 3 no se comprobó (`comprobar.sh` no se corrió).

**Todo unido** (los cinco de arriba más `pasto_justo`, `armas_lejos` y el interior de los autos sin sombra; 12 s,
una pasada por fila):

| Recorrido | Versión | fps medios | Peor 1 % (fps) | Peor fotograma |
|---|---|---|---|---|
| Barrio, noche | antes | 61,0 | 33,9 | 282 ms |
| Barrio, noche | ahora, primera tras importar | 74,8 | 28,0 | 1042 ms |
| Barrio, noche | ahora, segunda | 92,7 | 62,8 | 256 ms |
| Bosque, día | antes | 68,9 | 35,1 | 38 ms |
| Bosque, día | ahora | 98,5 | 36,9 | 41 ms |

La media sube, pero **la meta no se cumple**: el peor 1 % no llega a 80 fps y siguen los tirones de más de 25 ms
(20 en el bosque, antes y ahora). Es lo próximo a atacar. Una ventana vacía ya mide 8,2 ms aquí. El pasto bajó de
1.104.853 a 802.093 triángulos.

**Probado y descartado:** tope de 4 farolas con sombra (ahorraba, pero aclaraba la noche); MetalFX espacial en vez
de FSR (0,5 ms, casi ruido); FSR a cambio de ampliado simple (0,15 ms). **Sin medir:** MetalFX temporal y FSR2.

**Herramientas:** `ab_dentro.gd` (prende y apaga cada cosa por turnos en la misma partida) y `costo_guiones.gd`
(cuánto tarda cada guion).

### Tirones (AR-13, 27/12/2026)

Causa principal: `Mesh.surface_get_arrays()` llamado desde los hilos que arman casas. Obliga a leer de
vuelta de la tarjeta gráfica y lo paga el siguiente dibujo (unos 10 ms). Ahora `Malla.copia()` guarda
las piezas en memoria durante la carga. **No llamar a `surface_get_arrays()` en mitad de la partida.**

Bosque de día, 10 s, orden nuevo-viejo-viejo-nuevo (`tools/rendimiento/causa_tirones.gd`):

| Pasada | fps | Peor 1 % | Máximo (ms) | Más de 25 ms | Más de 16 ms |
|---|---|---|---|---|---|
| Nuevo 1 | 98 | 35 | 56 | 5 | 20 |
| Viejo 1 | 93 | 30 | 37 | 23 | 48 |
| Viejo 2 | 97 | 25 | 87 | 20 | 44 |
| Nuevo 2 | 94 | 41 | 58 | 1 | 22 |

FXAA en vez de MSAA 2x (quieto, barrio de noche): 89 y 83 fps contra 81 y 86. Descartado.

## 10. Computadoras lentas (29/12/2026, rama claude/rendimiento-pc-lenta)

Nos avisaron de que el juego iba muy lento en computadoras más flojas. En ellas el freno suele ser el **procesador**,
así que esta ronda baja el trabajo de cada fotograma, no solo el dibujo.

**Ojo: todo está medido en esta Mac (M3 Pro). Nadie lo probó todavía en una PC lenta de verdad.**

### Qué cambió

| Mejora | Interruptor (F2) | Cuándo actúa |
|---|---|---|
| Calidad "Very low": menos resolución, pasto, luces y distancia | `flojo_*` | al elegirla |
| Calidad automática: si va a menos de 32 fps dos tramos seguidos de 5 s, baja un nivel | "Automatic quality" en Options | siempre |
| Guiones justos: lo lejano o repetido no se recalcula en cada fotograma | `guiones_justos` | en todas las calidades |
| 30 pasos de movimiento por segundo en vez de 60, si va a menos de 42 fps y a pie | `flojo_pasos` | Very low |
| Cosas muy chicas que no se dibujan de lejos | `flojo_chicas` | Very low |
| Como mucho 3 pasos de física por fotograma: cuando va mal, no se hunde más | (project.godot) | siempre |

### Medidas: trabajo del procesador por fotograma (ms, hilo principal; menos es mejor)

| Calidad | Barrio noche, antes | Barrio noche, ahora | Campo día, antes | Campo día, ahora |
|---|---|---|---|---|
| High | 12,00 | 10,56 | 10,50 | 9,61 |
| Low | 11,94 | 10,22 | 10,11 | 8,83 |
| Very low | 10,67 | 9,39 | 9,06 | 7,00 |

"Antes" es con `guiones_justos` apagado. Con los 30 pasos, en Very low el barrio de noche baja además de 8,83 a 7,39.
De High como estaba a Very low con todo: unos 12,0 contra 7,4 ms, **cerca de un 40 % menos**.
Las cosas chicas aportan poco: 0,28 ms en el barrio y 0,17 en el campo (medido en High).

En las fotos fijas (con el tope de 120 de la pantalla), Very low pasa de 85-110 fps a 118-120.

### Comprobación oficial (`comprobar.sh`)

Una pasada de 30 s por caso, de noche. La media de Very low (118-120) parece topada en 120 fps, así que puede dar más de lo que se ve. Meta: peor 1 % por encima de 80 fps y ningún tirón de más de 25 ms.

| Caso | High: media / peor 1 % / tirones | Very low: media / peor 1 % / tirones |
|---|---|---|
| Barrio | 109,5 / 67,8 / 3 | 118,7 / 90,8 / 7 |
| Horda | 79,8 / 60,4 / 0 | 119,7 / 89,0 / 0 |
| Auto | 115,9 / 81,5 / 4 | 118,6 / 86,6 / 3 |
| Pueblo | 105,1 / 68,0 / 8 | 119,5 / 91,0 / 3 |
| Este | 113,1 / 75,2 / 7 | sin medir |
| Oeste | 114,7 / 73,0 / 7 | sin medir |

**La meta completa todavía no se cumple.** En High fallan los seis casos. En Very low el peor 1 % ya pasa de 80 en los
cuatro, pero solo la horda queda sin tirones. Los tirones (3 a 8 en 30 s) son lo próximo a atacar.
Sin medir: primera persona (`fp`), porque agarra el ratón.

### Cómo se midió, y dos trampas

- `taskpolicy` (`LENTO=1`, `godot_lento.sh`) frena el procesador, pero el freno sube y baja solo: sirve para ver si el
  juego aguanta, **no para comparar**. Para comparar: `trabajo_hilo.gd` y `perfil.gd`, que prenden y apagan cada mejora
  en la misma partida, con `--fixed-fps 15`. Ruido: 0,1 a 0,3 ms.
- **La variable `CALIDAD` no hacía nada:** los ajustes guardados se cargaban después y la pisaban. Toda medida anterior
  de esta rama rotulada Low o Very low era en realidad High. Arreglado en `Ajustes._calidad_de_prueba()`; la tabla de
  arriba ya es con el arreglo.

## 31/12/2026 — Ronda grande: el procesador (rama `rendimiento-fps`)

RTX 3060, Ryzen 7 2700X, Windows 10. Dos pasadas de 20 s por caso, sin tope de fps, con `tools/rendimiento/medir_pc.sh`.
"Antes" es `main` del 30/12. No se comparan con las tablas de arriba: otra máquina y otro recorrido.

| Calidad | Recorrido | fps antes → ahora | Mejora | Peor 1 % antes → ahora | Tirones >25 ms antes → ahora |
|---|---|---|---|---|---|
| High | Barrio, noche | 57 → 90 | +58 % | 27 → 52 | 109 → 3 |
| High | Pueblo, noche | 58 → 90 | +56 % | 27 → 51 | 100 → 2,5 |
| High | Bosque, día | 49 → 88 | +80 % | 16 → 45 | 161,5 → 7 |
| High | Auto, noche | 43 → 87 | +102 % | 15 → 42 | 277,5 → 12,5 |
| High | Este, noche | 43 → 83 | +93 % | 16 → 41 | 278,5 → 14 |
| High | Horda, noche | 32 → 61 | +91 % | 18 → 35 | 425,5 → 57,5 |
| Low | Barrio, noche | 58 → 91 | +58 % | 27 → 54 | 115 → 1 |
| Low | Pueblo, noche | 61 → 93 | +53 % | 28 → 56 | 90,5 → 0 |
| Low | Bosque, día | 50 → 95 | +90 % | 16 → 47 | 177 → 4,5 |
| Low | Auto, noche | 45 → 85 | +87 % | 16 → 42 | 247,5 → 9,5 |
| Low | Este, noche | 42 → 84 | +102 % | 16 → 42 | 305 → 10,5 |
| Low | Horda, noche | 37 → 68 | +86 % | 21 → 37 | 403,5 → 40,5 |
| Very low | Barrio, noche | 81 → 107 | +32 % | 47 → 65 | 4,5 → 0 |
| Very low | Pueblo, noche | 82 → 106 | +29 % | 47 → 67 | 4,5 → 0 |
| Very low | Bosque, día | 71 → 105 | +48 % | 20 → 53 | 89 → 3 |
| Very low | Auto, noche | 62 → 94 | +52 % | 18 → 50 | 111,5 → 3 |
| Very low | Este, noche | 64 → 99 | +55 % | 19 → 49 | 104 → 5 |
| Very low | Horda, noche | 63 → 84 | +34 % | 39 → 53 | 19,5 → 1 |

Nevando (barrio, día, High, 60 s, una pasada y antes del último ajuste de la nieve): 39,5 → 71,8 fps; tirones 853 → 10.

**La meta (peor 1 % por encima de 80 y ningún tirón) sigue sin cumplirse.** Sin medir: placa integrada, Mac y juego exportado.

### Lo que se probó y no se adoptó

- **Dibujo en un hilo aparte:** la horda pasaba de 49,5 a 65,7 fps, pero se cerró solo en 1 de 2 pruebas. Godot lo marca como experimental.
- **Dibujador `mobile`:** en la RTX 3060 no va más rápido. Vale la pena probar `--rendering-method mobile` en una placa integrada.
- **Dibujador `Compatibility`:** rompe el juego.

### Lo próximo

- El tirón de unos 100 ms al acercarse a la nieve: al ponerles la segunda pasada a los materiales compartidos, Godot rehace
  todas las piezas que los usan. Repartirlo de a un material por fotograma salió peor.
- La horda: en High, dejar una sola luz con sombra ahorra 4,8 ms; 30 pasos de física, 3,2 ms.

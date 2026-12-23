# POCALIPTO — El verdadero comunismo

Plan del mundo grande (pedido por Pablo, 23/12/2026). Todo lo nuevo sigue esta guía.

## 1. La historia

- La central nuclear **ya explotó**. La partida pasa después. El jugador **aparece en el medio de la nada**.
- Es un post-apocalipsis, pero en realidad es **"el verdadero comunismo"**: todo es de todos, y por eso no queda nada.
- Los infectados **son zombies de verdad**: vienen, **piden monedas** ("Spare change, comrade?") y te pegan. No hay giro. **La razón (frase de Pablo): te piden una moneda porque el dinero es de todos.**
- Los **verdes que intoxican** son los mismos, pero más peligrosos.
- El Estado sigue funcionando solo: altavoces, radio y carteles con propaganda falsa. Nadie los apagó.
- **Tono:** ironía exagerada, doble sentido, la burla típica del ancap al comunista. Se ríe del sistema, las filas, los formularios, las cuotas y la escasez; nunca de una etnia o un país real. Sin líderes reales.
- **Se gana** llegando al reactor de la planta en ruinas, sellándolo a mano y aguantando el ataque hasta que baja la tapa. Muy temprano no estás preparado; muy tarde está llena de infectados.

Piezas ya decididas: radio **Radio Unanimidad**; canciones "Mi tractor no arranca (pero es nuestro)", "Marcha de los que ya volvían", "Vals de la fila", "Himno al turno de otro"; anuncios de Auto Lata, Vodka Pueblo, Colchón Colectivo, Papel higiénico Verdad; supermercado **Abundancia Nº 4** (vacío); el recaudador de impuestos que te persigue por ser el único que produce; los decretos del Plan Quinquenal (dificultades).

## 2. Estilo

- **Textos que lee el jugador: en inglés.** Los rótulos del mundo mezclan ruso corto (АПТЕКА, ХЛЕБ, МИЛИЦИЯ, ГАСТРОНОМ, ПОЧТА) e inglés para el chiste. Código y comentarios en español.
- **Letra:** `assets/fuentes/RussoOne-Regular.ttf` (tiene cirílico). Título: **POCALIPTO**; debajo, **El verdadero comunismo**.
- **Colores:** rojo gastado `#a8261c`, crema `#e6d9b8`, ocre `#c98f2b`, verde de portal `#5f7a63`, celeste de cocina `#8fb0b5`, hormigón `#8d8a82`, óxido `#7a4426`. Nada recién pintado: mugre, óxido, desconchones.
- **Formas:** bloques de paneles de hormigón, dachas de madera con marcos tallados, mosaicos, estatuas señalando el horizonte, kioscos, garajes de chapa, alfombra en la pared.
- **Todo se modela en Blender por código** (`_referencias/blender/<tema>/`), se exporta a `assets/<tema>/*.glb`. Nada bajado de internet. Los sonidos también se hacen por código (`tools/mundo_vivo/sonido/`).
- **Nada es decorado muerto** si se puede evitar: lo que parece que guarda cosas, las guarda; lo que parece que se abre, se abre; lo suelto se cae y se empuja. Cada acción con sonido, movimiento y respuesta en pantalla.

## 3. Cómo se engancha (para trabajar varios a la vez)

- Cada parte es un **módulo**: `scripts/modulos/<nombre>.gd` (Node3D). Las funciones que puede tener están explicadas en `scripts/modulos/modulos.gd`. Los nombres ya están en su `LISTA`: con crear el archivo, funciona.
- Más archivos de una parte: `scripts/3d/<parte>/`.
- **Objetos nuevos:** `datos/objetos_extra/<tema>.gd` con `const LISTA := {...}` (claves de palabra entera, mismos campos que `datos/objetos.gd`). Un objeto con `"modulo": "<nombre>"` llama a `usar_objeto()` de ese módulo.
- **Teclas e interruptores** nuevos ya están puestos en `scripts/controles.gd` y `scripts/fisica.gd`. Consulta `Fisica.on("clave")` antes de hacer nada: apagado, el juego queda como antes.
- **Azar:** `mundo.modulos.azar(semilla, "sal")`, para que online todos vean lo mismo.
- **Archivos compartidos** (`mundo_3d.gd`, `mundo_grande.gd`, `enemigo_3d.gd`, `jugador_3d.gd`…): solo enganches de pocas líneas.
- **Rendimiento sin pruebas, pero con cabeza:** materiales compartidos, pocas mallas distintas, MultiMesh para lo repetido, distancia de visión, crear a mitad de partida por `Reparto`, dormir lo que está lejos.
- **Online:** el anfitrión manda. Si algo no se puede sincronizar todavía, que no rompa: que solo funcione en el anfitrión y se anote.

## 4. Partes

| Tarea | Parte | Módulo |
|---|---|---|
| MS-01 | Casas y bloques nuevos de 1 y 2 pisos, barrios, monumentos, fuentes | `casas` |
| MS-02 | Cientos de muebles y objetos en Blender, con inventario | `muebles`, `interiores` |
| MS-03 | Animales de granja, salvajes e infectados; perro y loro | `animales`, `mascota` |
| MS-04 | Propaganda, radio, zombies que piden monedas, título y letra | `propaganda`, `limosna` |
| MS-05 | Tiendas, farmacias, supermercado; comida y curas | `tiendas` |
| MS-06 | Nieve, frío, ropa de invierno | `frio` |
| MS-07 | Vehículos y armas de aire soviético ("Lata") | `sovietico` |
| MS-08 | Cigarrillo, vodka y sentadilla | `vicios` |
| MS-09 | Mar, río por la ciudad, muelles y borde del mundo | `mar` |
| MS-10 | La planta en ruinas y cómo se gana | `planta` |
| MS-11 | Empezar en el medio de la nada y dificultades del Plan Quinquenal | `campana` |
| MS-12 | Música con creadores de IA, con letra y voz, para radios y vehículos (ver punto 5) | `propaganda` |

## 5. Música con creadores de música por IA (pedido por Pablo, 23/12)

Las canciones del juego se van a hacer con creadores de música por IA, **con letra y voz cantada**, para que suenen en las **radios** de las casas y en los **vehículos**.

- **Estilo:** aire soviético de radio vieja (coros, acordeón, metales, balalaika), con letra irónica en el tono de este plan. Canciones originales: nada de himnos ni melodías que ya existan, ni imitar a un artista real.
- **Primeras canciones:** "Mi tractor no arranca (pero es nuestro)", "Marcha de los que ya volvían", "Vals de la fila", "Himno al turno de otro" y una sobre los zombies: "Una moneda (el dinero es de todos)".
- **Pasos:** escribir las letras → generar varias versiones de cada una → Pablo elige → pasarlas a sonido de radio → ponerlas en el juego con la letra en subtítulos.
- **Mientras tanto** suenan canciones provisionales hechas por código. Cada canción es un archivo que se cambia sin tocar el resto.
- **Falta decidir (Pablo):** qué creador usar y con qué cuenta. Antes de generar, comprobar que su licencia permita vender el juego en Steam, y anotar cada canción en `CREDITOS.md`. Steam pide además declarar el contenido hecho con IA.

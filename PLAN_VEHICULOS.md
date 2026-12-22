# Plan de vehículos

Plan del 22/12/2026, aprobado por Pablo. Son 32: 6 autos normales, los 22 elegidos de la lista (con su número) y 4 tontos nuevos.
La parte técnica que siguen todos los que hacen piezas está en la sección 9.

## 1. Qué se queda y qué se va

- **Se van** los 6 autos de hoy (`datos/coches.gd`, dibujados por código): a `_a_borrar/` ya, sin esperar a los nuevos.
- **Se quedan** la física del auto y de la bici, los choques, los sonidos, los infectados que se trepan, las manos al volante y el blindaje (hay que hacerle piezas nuevas).
- **Se queda** la bici eléctrica, que ya está hecha en Blender.
- **Hoy no existe:** combustible, acompañantes, baúl con loot, botes, acoplados y vehículos compartidos en el online.
- El online de hoy es de 5 personas como mucho. Los asientos que sobran son para sobrevivientes.

## 2. Motores

| Motor | Lo usan | Carácter | Energía |
|---|---|---|---|
| A sangre | Bici de carga, bote, cisne | Silencioso, cansa | Nada |
| Eléctrico chico | Monopatín, segway, silla, golf, chocador | Silencioso, lento | Enchufe |
| Eléctrico grande | Sedán eléctrico | Silencioso, arranca muy fuerte | Enchufe, carga lenta |
| Naftero chico | Cortadora, cross, sidecar, buggy, lancha | Chillón, gasta poco | Combustible |
| Naftero común | Hatch, sedán, rural, SUV, fúnebre, patrullero, salchicha | Equilibrado | Combustible |
| V8 | Cupé, camioneta | Muy rápido, muy ruidoso, gasta mucho | Combustible |
| Diésel | Tractor, ambulancia, reparto, bus, blindado | Lento para acelerar, mucha fuerza, difícil de romper | Combustible |

- Un solo combustible para todos: nadie quiere encontrar un bidón y que sea del equivocado.
- Se consigue en estaciones de servicio, en bidones o sacándolo con una manguera de otro vehículo.
- Los eléctricos se enchufan donde haya corriente: generador o panel solar.

## 3. Roturas y arreglos

Cada vehículo tiene 4 partes: **motor, ruedas, energía y carrocería**. Cada una está **bien**, **dañada** o **rota**.
No hay porcentajes ni menús: se ve en el vehículo, y al acercarse un cartel dice qué tiene y qué falta.

- **Dañada:** sigue andando, peor. Se arregla con un uso del **kit de mecánica** (trae 3).
- **Rota:** no anda, o casi. Hace falta el kit y **un repuesto**: rueda, batería o pieza de motor.
- **Perdida:** no se arregla nunca, pero se le pueden sacar los repuestos que sigan sanos.
- Se arregla manteniendo R unos segundos. Hace ruido. Si otra persona ayuda, tarda la mitad.
- El kit se encuentra en garajes, talleres y vehículos de trabajo, o se fabrica con chatarra.

| Avería | Cómo se nota | Arreglo |
|---|---|---|
| Rueda pinchada | Tira para un lado, chispas | Kit; si se salió, además una rueda |
| Batería muerta | Hace clic y no arranca, luces flojas | Batería, o empujarlo entre dos (no los eléctricos) |
| Motor recalentado | Vapor en el capó | Esperar o echarle agua, sin kit |
| Pérdida de combustible | Charco y rastro en el piso | Kit. Con fuego cerca, explota |
| Frenos gastados | Chilla y frena tarde | Kit |
| Motor roto | Humo negro, anda a la mitad | Kit y pieza de motor |
| Cortocircuito (eléctricos) | Se apaga de golpe, chispas | Kit |
| Cadena salida (bicis, motos) | Pedalea en falso | A mano, 3 segundos |
| **Motor fundido** | Seguiste andando con humo negro | No tiene arreglo |
| **Quemado** | Carcasa negra | No tiene arreglo |
| **Chasis partido** | Hundido al medio | No tiene arreglo |
| **Hundido en lo hondo** | Queda bajo el agua | No tiene arreglo |

## 4. Los vehículos

### Autos normales (inventados, sin marcas)

| Vehículo | Personas | Loot | Cómo funciona | Peligro |
|---|---|---|---|---|
| A. Hatch viejo, años 80 | 4 | Poco | Chico, gasta poco, se mete en todos lados | Chapa finita: dos choques y queda mal |
| B. Sedán familiar, años 90 | 5 | Medio | El más común y el más fácil de reparar | Ninguno especial |
| C. Rural, 2005 | 5 | Mucho | El mejor para mudanzas | Pesada, frena tarde |
| D. SUV, 2016 | 5 | Medio | Alto, sirve en campo suave | Vuelca si doblás fuerte |
| E. Cupé V8, años 70 | 2 | Poco | El más rápido | Derrapa solo y se oye desde lejos |
| F. Sedán eléctrico, 2025 | 5 | Medio | Casi no hace ruido | Si se rompe la batería, se prende fuego |

### Chicos

| Vehículo | Personas | Loot | Cómo funciona | Peligro |
|---|---|---|---|---|
| 1. Monopatín | 1, o 2 lento | Mochila | Se pliega y se lleva en la mano | Un pozo o cordón te tira |
| 2. Segway | 1 | Mochila | W y S inclinan el cuerpo; gira en el lugar | Frenar de golpe te tira de cara |
| 5. Bici de carga | 1 + 1 adelante | Medio | O llevás loot o llevás a un amigo | El de adelante es el primero que agarran |
| 6. Silla eléctrica | 1 | Bolsa | Entra en las casas; deja las manos libres | Lenta; las escaleras son mortales |
| 8. Carrito de golf | 4 | Poco | Silencioso, abierto, disparan todos | Sin puertas: te bajan de un tirón |
| 14. Moto de cross | 2 | Mochila | Salta y trepa lomas | Caerse duele mucho; se oye lejos |
| 15. Sidecar | 3 | Poco | El del costado dispara; una palanca lo suelta | Dobla mal hacia un lado; te pueden soltar |

### Graciosos y de campo

| Vehículo | Personas | Loot | Cómo funciona | Peligro |
|---|---|---|---|---|
| 9. Cortadora de pasto | 1 | Poco | Corta el pasto y a los que pisa | Las cuchillas también cortan amigos; se traba con piedras |
| 10. Autito chocador | 2 | Nada | Rebota y manda a volar infectados | Casi no frena y tiene poca batería |
| 12. Auto salchicha | 4 | Medio | La salchicha se afloja con los golpes | Pesa arriba: vuelca. Si se cae, tapa la calle |
| 17. Buggy | 2 | Poco | Casi no se frena en campo ni arena | Sin vidrios ni techo |
| 19. Tractor y acoplado | 1 + 4 atrás | Mucho | Empuja autos abandonados; el acoplado se suelta | Lentísimo; el acoplado puede volcar |

### Medianos

| Vehículo | Personas | Loot | Cómo funciona | Peligro |
|---|---|---|---|---|
| 20. Camioneta | 2 + 3 en la caja | Mucho | Los de atrás disparan de pie | Una curva fuerte los tira |
| 21. Auto fúnebre | 2 | Medio | El cajón se abre: loot o sorpresa | El muerto puede no estar muerto |
| 22. Patrullero | 4 | Armas | La sirena arrea infectados hacia ella | Atrás se abre solo desde afuera: puede haber un infectado, o quedar encerrado un amigo |
| 23. Ambulancia | 2 + 2 atrás | Medicinas | Se cura en marcha, sobre la camilla | Un herido mordido puede convertirse adentro |
| 24. Reparto | 2 | Mucho | Paquetes cerrados que se abren uno a uno | Al abrir atrás no sabés qué sale |

### Grandes

| Vehículo | Personas | Loot | Cómo funciona | Peligro |
|---|---|---|---|---|
| 27. Bus escolar | 10 | Mucho | Aparece con infectados adentro y se limpia; parado se camina por dentro, en marcha se va sentado | Una sola puerta: si entran, no hay salida |
| 32. Blindado militar | 5 | Armas | Uno maneja y otro usa la torreta | Muy raro; poca visión; gasta una barbaridad |

### Agua

| Vehículo | Personas | Loot | Cómo funciona | Peligro |
|---|---|---|---|---|
| 33. Bote a remo | 3 | Poco | Cada uno rema un lado; solo, va lento | Se da vuelta si se paran todos de un lado |
| 34. Lancha | 5 | Medio | Rápida; sirve para escapar | Sin combustible queda a la deriva; se agujerea |
| 35. Cisne a pedal | 2 | Poco | Pedalean los dos | Lentísimo y se ve desde lejos |

Lo que cae al agua en lo hondo moja la mochila, como hoy.

## 5. Cómo se maneja en grupo

- E sube al asiento libre más cercano; con una tecla se cambia de asiento.
- Conductor maneja. Acompañante mira mapa, dispara por la ventana o cura.
- Si el conductor cae, otro puede pasar al volante.
- El baúl es de todos.
- La base de asientos se hace para online desde el primer día. Falta que el online comparta los vehículos (tarea P3-59).

## 6. Cómo se hacen en Blender

- Un archivo por vehículo, con piezas separadas: carrocería, puertas, capó, baúl, ruedas, vidrios, luces, volante e interior.
- Marcas invisibles dentro del archivo para asientos, manos, ruedas, luces, humo y donde se cuelgan los infectados. El juego las lee, así un vehículo nuevo casi no lleva código.
- Cada uno se ve en tres estados: usado, golpeado y destruido. Más piezas que faltan: sin rueda, capó abierto, vidrio roto.
- Interior completo donde se maneja en primera persona, y versiones livianas para verlos de lejos.
- Variedad con pintura, óxido, calcomanías, patentes y cosas en el tablero.
- Nombres inventados, sin marcas reales.

## 7. Física: una sola, y cada vehículo con sus números

Hay **una** física (`scripts/3d/vehiculo_3d.gd`), la del auto de hoy. Cada vehículo la adapta desde `datos/vehiculos.gd`:
masa, fuerza, velocidad, frenos, agarre, derrape, ángulo de giro, altura (vuelco), rebote, fragilidad, tracción en campo, marchas.
Lo distinto es un número o un interruptor del mismo código, no otro código:

| Diferencia | Quiénes |
|---|---|
| Normal, 4 ruedas | Autos y casi todos |
| `inclina` (dos ruedas) | Monopatín, bici de carga, cross |
| `gira_en_el_lugar` | Segway, silla, inodoro |
| `agua` (flota, casi no agarra) | Bote, lancha, cisne |
| `acoplado` | Tractor |

## 8. Decisiones del 22/12 (segundo pedido)

- **Calle:** casi todos dañados. 60 % se puede hacer andar; 40 % no: quemados, explotados o prendidos fuego. Del 60 %, cerca de la mitad sin nafta o sin carga: hay que llevársela.
- **Acelerar enciende** el motor. Teclas: W/S/A/D, Espacio freno de mano, **H** bocina, **L** luces, **1-9** cambiar de asiento, **R** arreglar, **E** bajar, **G** lo especial (sirena, cuchillas, soltar acoplado o sidecar, torreta).
- **Motor:** cada uno tiene su ruido y atrae infectados; los eléctricos casi nada.
- **Bocina:** atrae a todos los de 60 m y los distrae: sirve de cebo.
- **Luces:** los infectados que miran de frente las ven desde lejos; de cerca los encandilan un momento (dudan). Con luces apagadas se maneja a ciegas pero escondido.
- **Frágiles:** cada choque rompe algo: vidrios, faros, paragolpes, capó, puertas, rueda. Humo blanco, humo negro, fuego (10 s para bajarse) y explosión.
- **Infectados:** 3 golpes al vidrio lo rompen (blindado: no; bus, reparto y ambulancia: 10).
- **Eléctricos con desventaja:** sedán (golpe en la batería: fuego que no se apaga), SUV (el agua y la lluvia fuerte lo cortocircuitan), reparto (con carga dura la mitad).
- **4 tontos nuevos:** 36 inodoro a motor, 37 carrito de súper con motor de motosierra, 38 cama con ruedas, 39 zapatilla gigante (auto de publicidad de una zapatería).
- **3 gasolineras:** chica de ruta (1 surtidor), mediana de barrio, grande con marquesina y taller. Se saca nafta con bidón; barriles sueltos por ahí.
- **Corriente:** enchufes fuera y dentro de algunas casas (las que tienen energía por panel solar), molinos de viento, panel portátil.

## 9. Reglas comunes (técnicas)

**Medidas:** metros, coordenadas de Godot: X derecha, Y arriba, el vehículo mira a **−Z**, origen en el **suelo**, en el medio entre ejes.

**Archivos:** `_referencias/blender/vehiculos/<clave>.py` (usa `taller.py`) hace `assets/vehiculos/nuevos/<clave>.glb`. Los datos van en `datos/vehiculos.gd`.

**Claves:** hatch, sedan, rural, suv, cupe, electrico · monopatin, segway, bici_carga, silla, golf, cross, sidecar · cortadora, chocador, salchicha, buggy, tractor, acoplado · camioneta, funebre, patrullero, ambulancia, reparto · bus, blindado · bote, lancha, cisne · inodoro, supermercado, cama, zapatilla.

**Piezas (objetos del .glb; solo las que tenga):**
`carroceria`, `interior`, `luces`, `capo`, `baul`, `puerta_1i` `puerta_1d` `puerta_2i` `puerta_2d` `puerta_tras_i/d` (origen en la bisagra), `paragolpes_del`, `paragolpes_tras`, `espejo_i/d`, `vidrio_parabrisas`, `vidrio_luneta`, `vidrio_1i`… (hijo de su puerta si se mueve con ella),
`rueda_di` `rueda_dd` `rueda_ti` `rueda_td` (delantera/trasera, izquierda/derecha; origen en el centro, eje = X; dos ruedas: `rueda_d`, `rueda_t`), `volante` (o `manillar`; origen en el centro, su **+Y** local es el eje y apunta al conductor), y lo especial: `cuchillas`, `torreta`, `cajon`, `sirena`, `salchicha`, `helice`, `remo_i/d`, `pedales`.

**Marcas (vacíos):** `asiento_1` (conductor)…`asiento_N`: punto de la cadera, mirando a donde mira la persona; `asiento_N_pie` si va parado (punto de los pies); `faro_i` `faro_d`, `humo_motor`, `escape`, `tanque` (tapa de nafta o enchufe), `trepar_1`…`trepar_4` (dónde se cuelga un infectado, mirando al vehículo), `acople`.

**Materiales:** los de la lista de `taller.py` (el juego los cambia por los suyos, con óxido, suciedad y quemado por vehículo). No crear otros: para un color fijo, `color("RRGGBB")`.

**Ojo del conductor** (primera persona) = cadera de `asiento_1` + (0, 0.62, −0.16): desde ahí el parabrisas se tiene que ver amplio.

**Tapas de luces que se rompen:** `lente_di` `lente_dd` `lente_ti` `lente_td`. **Vidrio fijo de atrás:** `vidrio_3i/3d`.

**Triángulos** (`python3 cuenta.py <clave>`): autos hasta 70 mil con todo; chicos 8-22 mil; bus y blindado hasta 75 mil. Las versiones de lejos las hace Godot solo.

**Energía en el juego:** todo vehículo tiene `energia`, `energia_max`, `tipo_energia() -> "nafta" | "electrica" | ""` y `cargar_energia(cuanto) -> float` (devuelve lo que entró). La nafta va en litros, la batería de 0 a 100.
Enchufes: grupo `enchufes`, con `con_corriente() -> bool`. Objetos (nombres en el juego): Fuel can, Empty can, Mechanic kit, Spare wheel, Car battery, Engine part, Solar panel.

**Online:** cada vehículo tiene un `name` único e igual para todos. Manda el que conduce; si está vacío, el anfitrión. Todo cambio compartido es función local + `.rpc`.

## 10. Cómo quedó (22/12): puertas, baúl, capó y repuestos

Esto manda sobre la sección 3, que era la primera idea.

- **Puertas:** se abren al subir y bajar, y pueden salirse en un choque.
- **Baúl:** E en la parte de atrás. Abre la tapa y un inventario propio; el tamaño depende del modelo (`maletero` en `datos/vehiculos.gd`). Es compartido en una partida online.
- **Capó:** E adelante. Pantalla completa con el motor a la vista; A y D o el ratón eligen la pieza, y se mantiene E o clic para sacarla, ponerla o arreglar la chapa con el kit mecánico.
- **Cuatro repuestos:** batería, pieza de motor, radiador y rueda. Se sacan de un vehículo y sirven en otro. Los eléctricos, los barcos y los de menos de 700 kg no llevan radiador; los barcos no llevan rueda; los que andan a pulmón solo llevan rueda.
- **Qué falta en la calle:** casi siempre uno, a veces dos, como mucho tres.
- **Tres motores a la vista:** de nafta, eléctrico y chico de un cilindro (`assets/energia/vano_*.glb`).
- **Sin hacer de la sección 3:** frenos gastados, cadena salida, charco de nafta y empujar entre dos.

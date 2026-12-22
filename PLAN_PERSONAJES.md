# Plan: personajes nuevos, desde cero (jugador, personas y zombies)

Versión 2, 22/12/2026. Estado: **plan listo, sin empezar**. Reemplaza a la versión 1, que proponía agrandar a Guido (sigue en el historial de git).

## 1. Lo decidido por Pablo

- **Todos los personajes de hoy se pueden eliminar.**
- **Se conservan el brazo y la mano**, en primera y en tercera persona. El ángulo fue lo que más costó: el cuerpo nuevo se adapta al brazo, no al revés.
- **Los cuerpos no son normales.** Un gordo y un flaco no son el mismo cuerpo estirado: cada uno tiene sus rasgos.
- Un solo sistema para jugador, personas y zombies. Dos calidades: "mi personaje" y "el resto".
- Editor con piezas hechas en Blender, colores, botón de azar y ventajas y desventajas reales y graciosas a la vista.
- Futuro (solo anotado): los jugadores muertos quedan en el mundo como zombies.

## 2. ¿Se puede reutilizar a Guido?

**Como cuerpo, no. Como taller y como mano, sí.** Sus medidas (panza, hombros, cara) están escritas a mano dentro del código de Blender, y las contexturas de hoy (`formas.py`) son justamente el estirado que no queremos.

| Parte | Qué se hace |
|---|---|
| Brazo y mano (`brazos.py`, `brazo_guido.gd`, `brazos_guido_datos.gd`, `manos_fp_nuevas.gd`) | **Queda.** Poses, puntos de agarre y ángulos no se tocan |
| Ajustes del teléfono en la mano (`agarre_celular.gd`) | **Queda** |
| Las 12 articulaciones con sus nombres, y las animaciones por código (`zancada.gd`, `jugador_3d.gd`) | **Quedan.** Hoy el armazón está dentro de `guido_caricatura.gd`: hay que sacarlo a un archivo propio antes de retirar nada |
| La receta, su guardado y su envío por internet (`datos/personaje.gd`, `Ajustes.personaje`) | **Queda y se amplía** |
| Herramientas de Blender: dobladillos, pliegues, suciedad, calcos sobre tela (`comun.py`, partes de `cuerpo.py`) | **Quedan** como herramientas |
| Mochila, lentes, reloj, estampa | Se adaptan como piezas del catálogo |
| Cuerpo y cabeza de Guido HD, muñeco de caricatura, modelo viejo `personaje.glb`, contexturas de `formas.py` | **Se retiran** a `_a_borrar/`, recién cuando nada los use |

Guido vuelve como **una receta más** (gordo, rulos, bigote, lentes), no como la base de todos.

## 3. Herramientas y repos revisados

**No hay ninguno que haga todo esto con una licencia que podamos usar.** Hay dos hallazgos que ahorran mucho trabajo:

1. **Los cuerpos de MakeHuman/MPFB2.** La malla base y sus formas son CC0. Trae más de mil archivos de formas, entre ellas panza, papada, cadera, cuello, mucho y poco peso, hombre y mujer. Son archivos de texto simples: los leemos con nuestro propio código, sin instalar el programa ni usar el suyo (que es GPL).
2. **Kickdot.** Un creador de personajes para Godot 4.7, MIT, con la misma idea: receta, una pieza por lugar, colores y juntar todo en una malla. Sus piezas son de Synty, con licencia propia: **copiamos ideas de su código, no su arte**. Está en versión 0.1, así que no lo instalamos como base.

| Herramienta | Licencia | Veredicto |
|---|---|---|
| [MPFB2](https://github.com/makehumancommunity/mpfb2) | Código GPLv3; cuerpos y formas **CC0** (leído en su licencia) | **Usar los cuerpos** como punto de partida, y estilizarlos |
| [Kickdot](https://github.com/graphnode/kickdot) | **MIT**; el arte de Synty, aparte | **Referencia de código**, sobre todo `sk_mesh_combiner.gd` y `sk_recipe.gd` |
| [Anny](https://github.com/naver/anny) | Apache 2.0, datos CC0; una parte opcional es solo no comercial | No hace falta: parte de los mismos cuerpos de MPFB |
| Human Base Meshes de Blender | CC0 según un catálogo externo; **sin confirmar** en blender.org | Plan B para la malla base. Confirmar la licencia a mano antes de usarla |
| [Vertex Animation Textures, de antzGames](https://github.com/antzGames/Godot_Vertex_Animation_Textures_Plugin) | MIT | Más adelante, solo para hordas de cientos |
| [gd-character-creation](https://github.com/Flynsarmy/gd-character-creation), [godot-4-character-creator](https://github.com/Khyretos/godot-4-character-creator), [godot-character-creator](https://github.com/Grumoth/godot-character-creator) | MIT | Sin cambios desde 2023, 2024 y 2020. No aportan |
| Humanizer (Godot) | AGPL | No. Hay una copia que figura con licencia libre, pero su origen es dudoso |
| CharMorph (Blender) | Sin confirmar | No hace falta |
| [Quaternius](https://quaternius.com/packs/universalbasecharacters.html) | CC0 | Otro estilo; solo como referencia |
| Mixamo | Condiciones de Adobe | Evitar |

## 4. Los cuerpos

Seis cuerpos muy distintos. Cada uno tiene **forma, proporciones, postura y forma de caminar propias**.

| Cuerpo | Forma | Postura y andar |
|---|---|---|
| **Neutro** | Persona común, hombros algo caídos, un poco de panza | El andar de hoy |
| **Gordo** | Panza que cuelga sobre el cinturón, papada, pecho caído, rollos en la espalda, muslos que se tocan, tobillos anchos | Pies separados, se balancea, brazos abiertos por el volumen |
| **Flaco** | Costillas y clavículas marcadas, codos y rodillas más anchos que el brazo y la pierna, cuello largo con nuez, pecho hundido, pancita | Encorvado, cabeza adelantada, pasos largos y flojos |
| **Gorda** | Cadera y muslos muy anchos, cintura con rollo, pecho grande, brazos con pliegue | Balanceo de cadera, pasos cortos |
| **Flaca** | Hombros angostos, cadera huesuda, piernas de palo | Rígida, brazos pegados al cuerpo |
| **Enano** | Torso casi adulto, brazos y piernas cortos, cabeza y manos grandes en proporción | Pasos cortos y rápidos |

**Cómo se hacen:** los seis salen de la misma malla con los mismos puntos, pero cada uno se modela aparte con sus rasgos. Que compartan los puntos es lo que permite pasar una remera de un cuerpo a otro sin hacerla seis veces.

**Riesgo principal:** que queden realistas y genéricos. Por eso cada cuerpo pasa por una estilización propia (cabeza más grande, rasgos exagerados, detalles simples), y la fase 1 termina con fotos para que Pablo diga sí o no **antes de hacer ropa**.

## 5. Arquitectura

```
RECETA (texto corto: se guarda y viaja por internet)
   │
   ├─ CATÁLOGO: qué piezas existen, en qué lugar van, qué tapan
   ├─ RASGOS: calcula ventajas y desventajas
   ▼
ARMAZÓN: 12 articulaciones con las medidas del cuerpo elegido  ◄── animaciones de hoy
   │
   ├─ ARMADOR "MI PERSONAJE": piezas separadas, dedos, todo el detalle
   └─ ARMADOR "EL RESTO": todo en una malla, versiones simples de lejos
          └─ CAPA ZOMBIE: piel, heridas, ropa rota, postura
```

### Piezas de la arquitectura

- **Receta:** cuerpo, altura, piel, cara, pelo, barba, ropa con sus colores, accesorios, tatuajes, uñas y número de versión. Guarda nombres de piezas, no modelos. Si una pieza no existe, se usa la básica.
- **Armazón por cuerpo:** cada cuerpo trae su altura de cadera, largo de piernas y brazos y ancho de hombros. Hoy `zancada.gd` tiene la cadera fija en 0,95 m: pasa a leerla del cuerpo.
- **Un archivo por cuerpo, sin deformar en vivo.** Blender exporta cada cuerpo ya terminado. En el juego no hay barras de gordura: se elige un cuerpo. Es más barato y evita una función de Godot que frena la tarjeta gráfica.
- **Ropa:** se modela una vez sobre el neutro. Un script la pasa a los otros cinco y después se corrige a mano donde haga falta (la remera del gordo queda corta y deja ver la panza). Cada prenda dice qué piel tapa, y esa piel no se dibuja.
- **Lugares:** pelo, barba, cejas, lentes, gorro, torso, abrigo, piernas, pies, espalda, muñeca, cuello.
- **Conflictos:** cada gorro indica qué pelo lleva debajo (completo, aplastado o ninguno).
- **Colores:** cada pieza tiene hasta tres zonas pintables. Un solo material para tela y otro para piel; los colores van por personaje.

### El brazo que se conserva

- El cuerpo nuevo termina en el **codo, en el mismo corte de hoy** (0,045 m debajo de la articulación).
- El antebrazo tiene tres grosores (flaco, medio, gordo). **La muñeca, la mano y los puntos de agarre no cambian**, así no se pierde ningún ángulo.
- Primera persona: posición, cámara y ángulos iguales para todos los cuerpos. Cambian el color, el grosor, la manga y las uñas.
- El enano usa el mismo brazo achicado en tercera persona. En primera persona no cambia.
- Tatuaje y reloj pasan a ser opcionales: hoy están pegados a la identidad de Guido.

### Presupuesto (metas, a confirmar con fotos)

| Versión | Triángulos | Uso |
|---|---|---|
| Mi personaje | 35 a 50 mil (hoy: 55.712) | Tu personaje y el editor |
| El resto, cerca | 3 a 5 mil | Personas, otros jugadores, zombies |
| El resto, lejos | 800 a 1.500 | Automático según distancia |

Los personajes de "el resto" se arman por la cola `Reparto` y se guardan ya armados: veinte zombies pueden compartir ocho mallas con colores distintos.

### Carpetas

```
_referencias/blender/personajes/
  base/         malla CC0 y sus formas, con su licencia
  cuerpos/      medidas y modelado de cada cuerpo
  piezas/       pelo/ barba/ torso/ piernas/ pies/ gorros/ accesorios/
  comun/        herramientas (salen de guido_hd/comun.py)
  exportar.py   cuerpos y piezas → .glb, más la ficha del catálogo
assets/personajes/
  cuerpos/  piezas/  brazos/  texturas/
datos/personajes/
  catalogo.gd  cuerpos.gd  rasgos.gd  receta.gd
scripts/3d/personajes/
  armazon.gd  armador_detalle.gd  armador_barato.gd  zombificar.gd
```

**Regla de nombres:** `lugar_nombre_cuerpo`, por ejemplo `torso_hawaiana_gordo`. En la escena, 1 unidad = 1 metro, frente hacia −Z y pies en el cero.

## 6. Lista de piezas para hacer en Blender

**A** = para reemplazar a los personajes de hoy. **B** = para que el editor sea bueno. **C** = después.

### Cuerpos y manos

| Pieza | A | B | C |
|---|---|---|---|
| Cuerpos | Neutro, gordo, flaco | Gorda, flaca, enano | Viejo, vieja, musculoso venido a menos |
| Versión barata | Una por cada cuerpo | Una por cada cuerpo | |
| Antebrazos | Flaco, medio, gordo | | Peludo |
| Manos | La de hoy, sin cambios | Uñas en la punta del dedo; cortas, largas, sucias | Anillos, guantes, dedo faltante |

### Cabeza

| Pieza | A | B | C |
|---|---|---|---|
| Caras | 3: neutra, redonda con papada, huesuda | 5 más: mandíbula ancha, sin mentón, vieja, dos de mujer | Cicatrices, dientes torcidos |
| Narices | 3: papa, ganchuda, chica | 3 más | |
| Orejas | 1 | Grandes de soplillo | Rota |
| Ojos y cejas | 1 par de ojos, 3 cejas | Ojeras, bizco, uniceja | Parche |
| Pelos | 6: rulos, corto, rapado, melena, coleta, pelado con costados | 8: mullet, taza, peinado tapando la pelada, rastas, afro, rodete, flequillo, cresta | 6 más |
| Barbas | 3: bigote, barba, chiva | 5: bigote finito, barba larga, patillas, candado, pelusa adolescente | |

### Ropa (cada prenda en sus versiones por cuerpo)

| Pieza | A | B | C |
|---|---|---|---|
| Torso | Remera, musculosa, camisa abierta | Buzo con capucha, hawaiana, chomba, corpiño deportivo, torso desnudo | Campera, traje, uniforme, bata |
| Piernas | Short cargo, jean, jogging | Pollera, calzas, bermuda, calzoncillo | Pantalón de traje, camuflado |
| Pies | Zapatillas, botas | Ojotas con medias, descalzo, pantuflas | Tacos, crocs |

### Accesorios (rígidos: una sola versión, con ajuste por cabeza)

| Pieza | A | B | C |
|---|---|---|---|
| Cabeza | Gorra, gorro de lana | Vincha, casco de bici, sombrero de pesca, colador | Casco militar, máscara de gas |
| Cara | Lentes redondos | Lentes de sol, culo de botella, barbijo | Monóculo |
| Cuerpo | Mochila, reloj | Riñonera, cadena, bandolera | Chaleco, capa de toalla |

### Dibujos y capa zombie

| Pieza | A | B | C |
|---|---|---|---|
| Estampas | Lisa, la de "Critical" | 6 graciosas | Dibujada por el jugador |
| Tatuajes | "Mamá" | 8, en brazo, cuello, pecho y pierna | Mal hechos o con faltas |
| Zombie | Piel enferma, 4 manchas de sangre, 3 heridas, ojos | Ropa rota, mandíbula suelta, panza abierta (gordo), costillas (flaco) | Brazo faltante |

**Total de A: 3 cuerpos, 3 antebrazos, 3 caras, 3 narices, 9 pelos y barbas, 8 prendas y 5 accesorios.** Las prendas son 24 archivos, pero 16 salen del script y después se corrigen.

## 7. Rasgos (primer borrador)

| Elección | A favor | En contra |
|---|---|---|
| Gordo / gorda | Aguanta golpes y frío, empuja zombies, abre puertas a panzazos | Se cansa antes, come más, hace ruido, cansa más rápido la bici |
| Flaco / flaca | Corre más, hace menos ruido, pasa por huecos | Aguanta menos golpes y frío, carga menos |
| Enano | Se esconde en cualquier lado, difícil de agarrar | Pasos cortos, no llega a estantes altos |
| Alto | Llega y ve más lejos | Lo ven de más lejos |
| Pelo largo | Abriga | Te agarran del pelo |
| Pelado | No lo agarran del pelo | Se quema al sol, brilla de noche con luz |
| Lentes gruesos | Ve bien de lejos | Si se caen, ve borroso |
| Ojotas con medias | Silenciosas | Se salen al correr |
| Ropa llamativa | Te tratan mejor los sobrevivientes | Te ven de más lejos |
| Piel clara u oscura | A decidir (sección 9) | |

Se calculan a partir de la receta y no se guardan aparte. El editor los muestra en vivo.

## 8. Fases

1. **Tres cuerpos, sin ropa buena.** Neutro, gordo y flaco con el brazo actual pegado, quietos y caminando. **Pablo mira y decide el estilo.** Los personajes de hoy no se tocan.
2. **Armazón propio, receta y catálogo.** Se separa el armazón de Guido, cada cuerpo trae sus medidas, y se prueba la primera persona con los tres antebrazos.
3. **Piezas A y armador "mi personaje".** El jugador y el editor pasan al sistema nuevo. Interruptor nuevo/viejo en F2.
4. **Armador barato y capa zombie.** Personas, otros jugadores, rivales y zombies. Cuando nada use lo viejo, va a `_a_borrar/`.
5. **Rasgos** en el juego y en el editor.
6. **Piezas B**, con gorda, flaca y enano. Después, C.

Las fases 1 a 4 van en orden. Los rasgos dependen solo de la receta: pueden avanzar en paralelo desde la fase 2.

**Lugares para revisar al cambiar el cuerpo:** asientos de autos y bici (altura de cadera y largo de piernas), puertas, choques del jugador, cámara de tercera persona, mochila sobre espaldas distintas, celular en la mano.

## 9. Preguntas para Pablo y Conie

1. **Rasgos:** ¿cada elección trae su ventaja y su desventaja (recomendado, más simple y gracioso), o puntos para gastar como en Project Zomboid?
2. **Color de piel:** recomiendo que **no cambie el juego**. Lo de verse más o menos de noche puede ir en la ropa, que da el mismo chiste sin que la tienda o la prensa lo tomen como racismo.
3. **Niños:** no hay ninguno en el código. ¿Dónde se vieron? Recomiendo no hacer niños zombies: matar niños complica la clasificación por edad.

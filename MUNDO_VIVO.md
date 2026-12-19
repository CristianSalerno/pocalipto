# Mundo vivo: 10 lotes

Pedido de Pablo (19/12/2026): que el juego se vea muchísimo mejor y se sienta vivo. Rama `experimento/mundo-vivo`.
Specs livianas a propósito: cada lote dice **qué tiene que quedar**, no cómo. Quien lo haga mira el juego, decide y prueba.

## Reglas (valen para todos los lotes)

1. **El mundo es procedural.** Nada a mano: cada cosa sale por una regla (bioma, humedad, pendiente, cercanía a calle,
   agua o casa) y siempre igual para el mismo número de mapa. Campo: `scripts/3d/mundo_grande.gd` y `relieve.gd`.
2. **Primero bajar, después construir.** Solo CC0 (o MIT / CC BY con crédito), anotado en `CREDITOS.md` el mismo día:
   - Modelos: Poly Haven (escaneos realistas), Quaternius, Kenney y KayKit (low-poly). Blender por código
     (`--background`) solo para lo que no exista o para adaptar (achicar triángulos, unificar colores).
   - Texturas: Poly Haven (`tools/mundo_vivo/bajar_polyhaven.py`).
   - Sonidos: Freesound CC0 (clave y biblioteca en `~/sonidos_libres/`) y síntesis para el resto.
3. **Interruptor en F2** por cada mejora (autoload `MundoVivo`). Apagado = el juego de antes.
4. **Ronda de optimización al cerrar cada lote:** medir antes y después (`tools/rendimiento/`), todo lo repetido en
   `MultiMesh`, niveles de detalle, texturas ≤ 1024 comprimidas, sombras solo en lo grande y cercano.
   Tope: no perder más de 10 % de fps por lote.
5. **Pruebas sin molestar:** nunca robar el foco ni el ratón (sin primera persona en pruebas con ventana).
6. **Cierre de lote:** juego sin errores, capturas antes/después en `_capturas_mundo/`
   (`tools/mundo_vivo/captura.gd`), entrada en `DIARIO.md`, tarea marcada en `BACKLOG.md`.

Otras ramas ya cubren agua (`experimento/agua`), clima, luces de noche, sigilo y rendimiento: no duplicar; sumar encima.

## Los lotes

| # | Lote | Qué tiene que quedar |
|---|---|---|
| 1 | **Terreno** | Lomas, bajadas y taludes; todos pegados al relieve; suelo que mezcla pasto, tierra, barro, grava, arena y roca; senderos; carreteras que siguen el relieve con cunetas, bordes rotos y baches; viento global |
| 2 | **Pasto y plantas bajas** | Pasto 3D en todo el campo, de varias alturas, que se mece con ráfagas y se aplasta al pasar; yuyos, flores, helechos, juncos, enredaderas, musgo, hongos, hojas secas, cultivos, pasto en las grietas |
| 3 | **Árboles y arbustos** | Varias especies con silueta propia y variantes; muertos, caídos, tocones, jóvenes; bosque con claros; copas que se mueven; hojas que caen; niveles de detalle; talar sigue andando |
| 4 | **Piedras** | Tres escalas, semienterradas y en grupos; afloramientos en los taludes; grava, escombros, montones de tierra |
| 5 | **Agua y orillas** | Orillas curvas en pendiente (sin cuadraditos), espuma, tierra mojada, arroyos, charcos, nenúfares y basura flotando. Necesita unir antes `experimento/agua` |
| 6 | **Ambientación** | Escenas que cuentan algo (campamento, choque, barricada); autos oxidados, postes y cables, cercas, carteles, basura, manchas, grafitis, óxido, casas dañadas, cabañas nuevas, mobiliario urbano |
| 7 | **Luz, aire e imagen** | Sombras de nubes, rayos de luz, niebla por altura, polvo y hojas en el aire, humo lejano, telas al viento, corrección de color y acabado final |
| 8 | **Sonido estéreo y fauna** | Oídos en Guido; mosquito y mosca de un oído al otro; grillos, ranas, pájaros que se espantan, cuervos, perro lejano; ambiente por zona; eco y filtro de pared; los bichos se callan con peligro |
| 9 | **Zombis y suspenso** | Voces por estado (quieto, deambula, alerta, te vio, persigue, ataca, come, muere), cada infectado con su tono; ruiditos de suspenso; cuerpo de Guido (respiración, latidos); pasos según el suelo |
| 10 | **Tensión y cierre** | Director de tensión (capas, silencios, sustos falsos, alivio); animales visibles; ajustes de calidad; optimización final |

Los lotes 8, 9 y 10 (sonido) no tocan los mismos archivos que los 2 a 7 (imagen): se pueden hacer en paralelo.

## Estado

| Lote | Estado | Notas |
|---|---|---|
| 1 | en curso | relieve, suelo y carreteras funcionando; falta inclinar vehículos, medir y cerrar |
| 2–7 | pendiente | (los hace otra sesión en paralelo) |
| 8 | hecho | oídos en Guido, 6 buses, fauna (pájaros que se espantan, cuervos, lechuza, perro, grillos, chicharras, ranas, enjambres), mosquito y mosca de oído a oído, ambiente por zona/hora/clima, eco por lugar y filtro de pared, bichos que se callan con peligro. Código en `scripts/audio/`, sonidos en `assets/audio/mundo/`, herramientas en `tools/mundo_vivo/sonido/` |
| 9 | hecho | voces del infectado por estado con tono propio y pasos arrastrados, ruiditos de suspenso a la espalda según el lugar (y gotera con lluvia dentro de casa), respiración, jadeo, latidos y alivio de Guido, pasos según el suelo |
| 10 | sonido hecho | director de tensión (fondo, inquietud, pulso, persecución), silencios, sustos falsos, alivio y prioridad (con peligro bajan ambiente, bichos, ruiditos y música). Falta lo de imagen: animales visibles, ajustes de calidad y optimización final |

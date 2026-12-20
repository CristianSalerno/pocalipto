# Cierre del mundo vivo (lotes 1 a 10)

Imagen: `comparacion_final.jpg` muestra el mismo mapa (n.º 4242, a las 13:00) antes de empezar y ahora, en seis vistas: pradera, bosque, carretera y lago a la altura de los ojos, secarral y barrio desde arriba.

## Qué quedó
- **Imagen (lotes 1 a 7, esta rama):**
  - relieve con lomas y taludes, y un suelo que mezcla pasto, tierra, barro, grava, arena y roca
  - carreteras que siguen el terreno y viento
  - pasto 3D en todo el campo, plantas, flores y trigo
  - árboles de verdad: especies, caídos, tocones y claros
  - rocas en grupos, ahora con textura de piedra
  - orillas curvas con barro, nenúfares y basura
  - ambientación postapocalíptica: postes, autos oxidados, escenas, cercas, casas dañadas
  - cielo con sol y nubes, menos bruma sepia, rayos de sol, niebla baja de mañana, polvo, humo lejano y telas al viento
  - acabado de color con viñeta
  - El detalle de cada lote está en `lote_2.md` … `lote_7.md`.
- **Sonido (lotes 8 a 10):** rama `claude/mundo-vivo-sonido-479f87`, ya unida acá (merge `000e9b2`). Los choques al unir fueron solo de textos (diario, lista de tareas, créditos y `.gitignore`), no de código. Con todo junto, el juego carga y corre sin errores en barrio, bosque, lago, pradera, carretera, secarral y campo.
- **Todo tiene su interruptor en F2.** Con `POCALIPTO_MUNDO_VIEJO=1` se abre el juego de antes.

## Ronda final de optimización
- **Texturas de los modelos:** se achicaron de 1024 a 512 píxeles y ahora usan compresión de placa de video. La carpeta pasó de **56 MB a 21 MB**, con mucha menos memoria de video. La herramienta es `tools/mundo_vivo/achicar_texturas.py`.
- **Rocas con textura de piedra:** rock_face_03 de Poly Haven (CC0), pasada a gris y pegada desde los tres lados (triplanar). No necesita que el modelo tenga coordenadas de textura.
- **Distancia de dibujado:**
  - Los postes de luz ahora se dibujan hasta 200 m (antes 260), igual que los cables: más lejos la bruma ya los tapa.
  - El resto ya estaba ajustado en cada lote:
    - árboles: modelo hasta 100 m y simple más lejos
    - rocas chicas: 40 m
    - rocas medianas: 90 m
    - rocas grandes: 170 m
    - basura: 70 m
    - telas: 120 m
  - La cámara no dibuja más allá de donde la niebla tapa el 98 %.

## Fps: antes y ahora
**No hubo una medición limpia.** Mientras medía, otras sesiones medían su propio Godot en la misma máquina (la carga llegó a 9), y las tandas saltaron entre 37 y 138 fps. Las cifras de abajo son las tandas con la máquina tranquila (1920×1080, sin vsync):

| Sitio | Antes | Ahora | Cambio |
|---|---|---|---|
| Campo abierto (13:00) | ~133 | ~106 a 112 | **−16 a −20 %** (casi todo es el pasto 3D del lote 2) |
| Barrio de día | ~64 a 77 | ~79 a 102 | igual o mejor |
| Barrio de noche | ~84 a 113 | ~72 a 94 | entre −2 y −14 % (con ruido) |

- El lote 7 solo, prendido contra apagado en la misma tanda tranquila, cuesta unos **6 %** en el campo (112 → 106).
- Los datos crudos están en `_capturas_rendimiento/mundo_vivo/cierre/` y `cierre2/`.
- Para tener cifras exactas hay que repetir `tools/mundo_vivo/medir_lote.sh` con la máquina libre.

## Lo que no se pudo
- **Agua con profundidad, espuma y arroyos:** esperan a unir la rama `experimento/agua`, que choca con el relieve nuevo. Es una tarea aparte.
- **Grafitis:** no hay texturas CC0 que sirvan.
- **Animales visibles:** del lote 10 solo está el sonido.
- **El campo abierto quedó un 16 a 20 % más lento.** Si hace falta recuperar fps, lo primero es bajar el alcance del pasto (`pasto_vivo.gd`).
- **Lagos cerca del barrio:** se ven bordes rectos en los que tocan el círculo de 120 m alrededor del barrio.
- **Choques nuevos (lotes 4 a 6):** no los probé caminando; solo confirmé que no dan errores.

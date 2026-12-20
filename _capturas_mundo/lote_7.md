# Lote 7 — Luz, aire e imagen

Imágenes:
- `comparacion_lote7.jpg`: carretera y pradera a la 13:00, sin y con el lote 7.
- `comparacion_lote7_manana.jpg`: la misma carretera a las 7:30, sin y con el lote.
- `vitrina_lote7.png`: las telas y una columna de humo de cerca, cada una con su nombre.

**Qué hay y cómo aparece** (cuatro interruptores nuevos en F2; código en `scripts/3d/aire.gd`, `shaders/cielo.gdshader`, `shaders/tela.gdshader`, `shaders/vineta.gdshader` y `ambiente.gd` para las telas)

- **Cielo** ("Sky"):
  - Antes el fondo era un solo color sepia. Ahora es un cielo de verdad:
    - degradé del horizonte al cénit (azul grisáceo de día, casi negro de noche)
    - el sol con su halo
    - nubes que pasan con el viento (más nubes si el clima está nublado)
    - estrellas de noche
  - Con nubes o lluvia el cielo se pone gris.
  - Al amanecer y al atardecer el horizonte se pone naranja.
- **Menos bruma sepia** (con "Sky"):
  - De día la niebla es la mitad de espesa y tira a gris apenas azulado en lugar de marrón.
  - Lo lejano toma el color del cielo (perspectiva aérea).
  - De noche no cambia: la oscuridad sigue tapando el final del mapa.
  - Con clima de niebla se mantiene espesa.
- **Rayos de sol** ("Air"):
  - Se suma un poco de niebla con volumen donde hay bosque alrededor (los rayos se ven entre los árboles) y cuando el sol está bajo.
  - Aire limpio al mediodía en el campo.
- **Niebla baja de la mañana** ("Air"): de 5:00 a 10:00 se junta niebla pegada al suelo, más espesa en las hondonadas y los lagos. Es más fuerte a las 6:30.
- **Polvo y pelusas en el aire** ("Air"):
  - Puntitos que flotan alrededor del jugador a pleno sol y que se mueven con el viento.
  - Más en campo abierto que en el bosque.
  - Nada de noche, con lluvia ni dentro de casa.
  - Las hojas en el aire son las que caen en el bosque (lote 3).
- **Humo a lo lejos** ("Air"):
  - El mundo se divide en celdas de 260 m y una de cada tres tiene una columna de humo oscuro en un punto fijo, fuera del barrio y de los lagos.
  - Se ven las que están entre 90 y 330 m del jugador, como mucho 4 a la vez.
  - El viento las tuerce. De noche se ven muy oscuras.
- **Telas al viento** ("Cloth"; salen de un hash del sitio, así que no cambian el resto de las cosas):
  - trapo o bandera rota atada a 1 de cada 6 postes de luz en pie
  - lona azul colgada en cada barricada
  - trapo colgado en 1 de cada 10 tramos de cerca
  - en cada campamento, un tendedero con dos estacas, la soga y 3 prendas
  - Todas se mueven con el mismo viento que el pasto y tienen el borde deshilachado.
- **Acabado** ("Final look"):
  - curva de color (sombras un pelo frías, luces cálidas)
  - un poco más de contraste
  - de día, un poco más de color (ya no hay que tapar la bruma marrón)
  - viñeta suave en las esquinas
- **Sombras de nubes:** ya estaban en el juego (manchas que pasan por el suelo). Quedaron igual.

**Rendimiento:** no lo pude medir bien. Mientras medía había otras dos ventanas de Godot de otras sesiones usando la máquina, y los fps saltaron entre 45 y 88 con y sin el lote. Se mide en el cierre final (ver `cierre.md`). Lo que agrega es barato:
- un cielo chico que se recalcula de a poco
- 260 puntitos de polvo
- 4 columnas de 46 humos
- unas pocas telas
- la viñeta (un solo dibujo de pantalla)

**Dudas**
- Los rayos de sol se notan poco en las fotos: dependen de dónde está el sol respecto a la cámara.
- La niebla baja de la mañana se suma a la del clima. Si molesta, se baja.
- Las columnas de humo no salen de algo que se quema (son decorado lejano). Más adelante se pueden poner en casas quemadas.

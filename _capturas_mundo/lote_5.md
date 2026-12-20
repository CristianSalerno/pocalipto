# Lote 5 — Orillas (sin el agua nueva)

Imágenes: `comparacion_lote5.jpg` (la misma orilla sin y con el lote 5) y `vitrina_lote5.png` (cada cosa con su nombre; el nenúfar aumentado ×3).

**Importante:** el agua nueva (profundidad, meterse en el agua, shader, espuma, sonidos) está en la rama `experimento/agua`, que no toqué. Ese trabajo cambia el suelo de ANTES (sin relieve) y choca con el relieve de estos lotes, así que unirla lleva una tarea aparte. Lo que hice aquí vive en el relieve nuevo y no pisa esa rama.

**Qué hay y dónde aparece** (F2 "Lake shores")
- **Orilla curva en pendiente:** el suelo baja dentro del lago hasta 60 cm bajo el agua y, justo en el borde, sube un lomito de 20 cm. El agua (todavía hecha de cuadrados) llega un poco más allá y queda escondida debajo del lomito: lo que se ve es la curva donde el suelo corta el agua.
- **Barro mojado:** una franja oscura y brillante junto al agua (y el fondo del lago, que se ve oscuro a través del agua).
- **Nenúfares:** en el agua poco honda cerca del borde, en manchones (50 % de las tiradas dentro del manchón).
- **Basura flotando:** bidones, bolsas y neumáticos medio hundidos (1 % de las tiradas en el agua poco honda).
- **Charcos:** en el barro de la orilla (4 %).
- Siguen los juncos y los cantos rodados de los lotes 2 y 4.

**Rendimiento:** sin costo medible (112,2 → 112,3 fps en el campo).

**Pendiente para cuando se una `experimento/agua`:** espuma en la orilla, agua de verdad (shader con profundidad), arroyos y charcos en el barrio. El fondo de lago de esa rama (3,5 m) hay que pasarlo a `relieve.gd` (`_perfil_orilla`).

**Dudas**
- En los lagos que tocan el círculo de 120 m alrededor del barrio todavía se ve algún borde recto de agua.

# Lote 3 — Árboles y arbustos

Imágenes: `comparacion_lote3.jpg` (antes = lote 2, ahora = lote 3) y `vitrina_lote3.png` (cada especie y variante con su nombre).

**Qué hay y dónde aparece** (todo por regla, siempre igual en el mismo mapa; F2 "Trees" y "Falling leaves")
- **Pinos** (3 variantes) y **árboles de hoja** (4: dos frondosos, abedul y uno otoñal que sale 1 de cada 10): donde ya había árboles. Bosque: 42 % de los puntos de una rejilla de 3,2 m (2 de cada 3 son pinos); pradera: 2,5 %.
- **Claros del bosque:** manchas de ruido (frecuencia 0,018, umbral 0,3) sin árboles, con algún arbusto (3 %) y tronco caído (1 %).
- **Jóvenes** (pino o abedul de 2,5 m): 4 % en el bosque, sin choque.
- **Muertos** (3: seco con ramas, abedul seco, tronco partido): secarral 2 %, y alguno suelto en el bosque (0,5 %).
- **Caídos** (tronco y tronco con musgo, 2,5 m): bosque 1,5 %, pradera 0,2 %, secarral 0,4 %. Tienen choque en el medio.
- **Tocones:** bosque 1 %, pradera 0,3 %, secarral 0,8 %, y SIEMPRE donde talaste un árbol (talar sigue igual: E junto a un pino, árbol, muerto o sauce).
- **Sauces:** en pradera, cerca de los lagos.
- **Arbustos** (3: verde, rojizo que sale poco, con bayas): donde ya había.
- Tamaño de 0,8 a 1,3 y giro según el sitio. Las copas se mecen con el viento global (más arriba, más).
- **Hojas que caen:** si hay bosque alrededor de Guido (se mira a 14 m en 4 direcciones), caen hojas verdes, amarillas y marrones, llevadas por el viento.
- **Niveles de detalle:** en las parcelas a menos de 100 m se dibuja el modelo; la sombra la hace el árbol simple de antes (mucho más barato); más lejos, el árbol simple.

**Rendimiento:** en el bosque, 113 fps sin los árboles nuevos y 110 con ellos (−3 %). Contra el juego de antes (lotes 1 a 3 juntos): barrio −12 %, campo −11 %.

**Dudas**
- Enredaderas: no hechas (no hay modelo CC0 que sirva; se pueden hacer con las cabañas del lote 6).
- Los modelos ocupan 43 MB (cada uno trae sus texturas de 1024); se pueden achicar en la ronda final.
- Las copas de cerca tapan bastante desde arriba en el bosque (el círculo transparente sigue funcionando).

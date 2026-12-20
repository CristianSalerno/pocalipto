# Lote 6 — Ambientación postapocalíptica

Imágenes: `comparacion_lote6.jpg` (la misma carretera sin y con el lote 6) y `vitrina_lote6.png` (cada cosa con su nombre, incluida la casa dañada y la mancha de aceite).

**Qué hay y dónde aparece** (F2 "Post-apocalyptic dressing"; todo en `scripts/3d/ambiente.gd`; mismo mapa = mismas cosas)
- **Postes de luz con cables:** a lo largo de todas las carreteras fuera del barrio, cada 38 m, siempre del mismo lado. Hay tres cables con comba de poste a poste. 14 % de los postes están torcidos, 4 % caídos (sin cables) y 4 % cortados (queda el tocón). Algún cable cortado cuelga hasta el suelo.
- **Mobiliario urbano:** farolas cada 30 m del otro lado de la carretera, hasta 170 m del barrio. 20 % están torcidas y 10 % caídas. Hay papeleras y contenedores al lado (30 %), algunos volcados.
- **Cartel grande de pueblo:** donde cada carretera sale del barrio (a 140 m).
- **Autos oxidados:** en la cuneta, en el 10 % de los tramos de 64 m, ladeados y con mancha de aceite debajo. Alguno está perdido en el campo (1,5 % de las parcelas).
- **Escenas:**
  - *choque*: dos autos cruzados en la ruta, conos (algunos tirados), un neumático y manchas. 4 % de los tramos.
  - *barricada*: barricada de chatarra, dos vallas de metal, cajas, bidón, neumático y conos cortando un carril. 3 % de los tramos.
  - *campamento abandonado*: tienda, fogata apagada, troncos para sentarse, cajas, bidón y bolsas. 2,5 % de las parcelas de pradera, bosque o secarral, a más de 15 m de la carretera.
- **Cercas de madera rotas:** paralelas a la carretera (a 9 m, del lado sin postes), solo en pradera y cultivos y a tramos. Falta un 12 % de los paneles y un 16 % están caídos o inclinados.
- **Carteles torcidos:** 8 % de los tramos.
- **Basura en las banquinas:** bolsas, cajas, neumáticos, bidones y conos (unas 3 cosas por tramo).
- **Manchas de aceite en el asfalto:** 1 por tramo, más las de los autos.
- **Casas dañadas:** la mitad de las cabañas en ruinas ahora son casas de revoque y ladrillo, con ventana rota, marco de puerta, techo de chapa caído hacia dentro, chimenea y cascotes (las paredes están en el mismo sitio, así que los choques sirven igual).
- **Óxido:** autos, bidones, contenedores, papeleras y vallas llevan un tinte óxido.
- Chocan: postes, farolas, autos, barricadas, vallas, cercas, contenedores, tienda y cartel del pueblo.

**Rendimiento:** sin costo medible (campo 111,9 → 111,9 fps; barrio 109,6 → 110,2). Ojo: en esta medición varias tandas bajaron a ~60 fps con y sin el lote: parece que otra cosa usaba la máquina a la vez.

**Dudas y lo que no se hizo**
- **Grafitis:** no hechos. Necesitan texturas de pintadas, y no encontré ninguna CC0 que sirva; se pueden dibujar a mano o hacer en el lote 7.
- Los autos oxidados de adorno no se pueden manejar (los que se manejan siguen siendo los de antes).
- Las cercas tapan la vista del campo desde la carretera en algunos tramos: si molestan, se bajan.

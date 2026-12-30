# Plan: edificios destructibles (30/12/2026, pedido por Pablo)

**Lo que pidió:** todos los edificios, sin excepción, se rompen con el lanzamisiles o con un buen choque de auto; si rompo una pared puedo entrar por el agujero; con misiles se derriba una casa entera; dinamita, lanzamisiles y algunas cosas más; física compartida online; y que se vea como un juego AAA.

## La idea
Un solo **cortador** sirve para cualquier edificio, sea casa, tienda, fábrica o búnker. No hay paredes "especiales rompibles":
1. **El choque.** Las paredes chocan con cajas. A cada caja tocada se le resta el agujero y quedan varias cajas más chicas: por eso se puede pasar, tirar y mirar por ahí.
2. **El dibujo.** A la malla se le recortan los triángulos que caen en el agujero (en otro hilo) y se le añade el canto: ladrillo a escalones, hormigón con hierros o madera astillada, según la pared, con el revoque saltado alrededor.
3. **El dato.** Se guarda solo la *lista de golpes* (`sitio, dirección, tamaño, semilla, tipo`). Con ella cualquier ordenador rehace el mismo agujero: es lo que se guarda en la partida y lo que viaja por la red.

Las casas iguales comparten malla, así que nunca se toca la compartida: la casa rota se lleva una copia.

## Etapas
| Tarea | Qué es |
|---|---|
| DT-01 | Cortador de paredes, losas y techos; agujeros por los que se pasa |
| DT-02 | Escombros con física, polvo, fuego, humo, sonido, mancha de hollín |
| DT-03 | Lanzamisiles, dinamita, granada y maza |
| DT-04 | Choques de vehículos: entran si pesan y corren lo suficiente |
| DT-05 | Derrumbe: sin apoyo, el piso de arriba cae; queda un montón de escombros que se pisa |
| DT-06 | Los demás edificios (tiendas, fábrica, planta, búnker, barrio, aldeas) |
| DT-07 | Online, guardado y rutas de los infectados |
| DT-08 | Pruebas y capturas |

## Reglas
- El anfitrión decide los derrumbes; los agujeros los cuenta quien los hace.
- Materiales compartidos y creados al cargar; escombros en una bolsa fija; lo pesado por `Reparto` o en otro hilo.
- Interruptor `destruccion` en F9 (apagado: como antes).
- Las balas no abren ladrillo ni hormigón.

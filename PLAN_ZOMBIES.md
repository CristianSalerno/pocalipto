# Zombies listos: el planteo (30/12/2026, pedido por Pablo)

La idea en una frase: **dan mucho más miedo de cerca, pero siempre hay una forma fácil de sacárselos de encima.**

## Lo que hacen ellos

| Truco | Qué ves | Cómo te lo sacás |
|---|---|---|
| **Emboscada** | Uno se esconde (detrás de una pared, un árbol o en lo oscuro) por delante de tu camino. Cuando pasás, salta con un golpe de sonido. | Pasar agachado: tiene que tenerte mucho más cerca para saltar. O dispararle antes. |
| **Falso muerto** | Un cuerpo tirado. Si pasás al lado, te agarra la pierna. | No pasar pegado a los cuerpos, o pegarle primero. |
| **Rodeo** | El más cercano viene de frente; los otros van por los costados y por atrás. | Moverte. Corriendo les ganás a todos. |
| **Abrazo por la espalda** | Se te cuelga, caminás lento, no podés correr y muerde. | Golpear (F) varias veces, o Espacio para tirarlo por encima del hombro. |
| **Agarrado de la pierna** | Va arrastrado por el suelo. Podés seguir corriendo, más lento. | Patadas (F), o rodar (Espacio) y se suelta. |
| **Ladrón** | Te saca el arma de la mano y se escapa con ella. | Corre menos que vos: un golpe o un tiro y la suelta. Si no, la tira solo al rato. Nunca se pierde. |

Treparse al auto queda como está.

## Lo que hacés vos

- **Correr** le gana a cualquier zombie persiguiéndote (5,0 m/s contra 3,7 del más rápido).
- **Perderlos:** si te dejan de ver, te olvidan en 4 segundos; en lo oscuro, agachado y con la luz apagada, en 2. Después buscan un rato corto y durante 8 segundos les cuesta más volver a verte.
- **Aviso:** cuando ya no te persigue ninguno, sale "You lost them".

## Para que no sea injusto

- Como mucho uno en la espalda y uno en la pierna a la vez.
- Después de soltarte hay 9 segundos sin otro agarre. Entre robo y robo, 90 segundos.
- Todo agarre se termina solo, aunque no toques nada.
- Nada de esto pasa en el auto, rodando, trepando, en un menú o muerto.

## Interruptores (menú F2)

`zombis_astutos` apaga todo junto y vuelve lo de antes. Uno por truco: `astucia_emboscada`, `astucia_rodeo`,
`astucia_abrazo`, `astucia_pierna`, `astucia_robo`, `astucia_perder`.

## Dónde está

El módulo `scripts/modulos/astucia.gd` decide y mueve; `enemigo_3d.gd` y `jugador_3d.gd` solo lo llaman.

## Para más adelante

- Que los invitados online también puedan ser abrazados y robados (hoy solo el que hace de anfitrión).
- Que se escondan dentro de casas y armarios. Que trabajen de a dos a propósito.

# Plan de habilidades

Pedido por Pablo el 30/12/2026. La vuelta del juego: **salís a lootear → mejorás las armas → mejorás vos → llegás más lejos**.
Hasta ahora faltaba "mejorás vos". Acá está qué mejora, con qué y cuánto.

## La regla
Nadie reparte puntos en un menú: **mejorás en lo que hacés**. Cada habilidad va de 0 a 10. Los primeros niveles llegan
rápido, para que se note en la primera salida, y los últimos cuestan. Nada baja solo, salvo el peso del cuerpo.

## Las habilidades
| Habilidad | Sube cuando | Qué da en el nivel 10 |
|---|---|---|
| **Endurance** (aguante) | corrés, nadás o trepás | energía máxima de 100 a 150; correr cansa 15 % menos |
| **Marksmanship** (puntería) | disparás; vale más acertar, y más a la cabeza | tiros 40 % más juntos, 30 % más de daño, recarga 25 % más rápida |
| **Boxing** (boxeo) | pegás y acertás, con el puño o con armas de golpe | 50 % más de daño al golpear; pegar cansa 25 % menos |
| **Hauling** (carga) | caminás con la mochila a más del 60 % | 30 % más de peso |
| **Sneaking** (sigilo) | te movés agachado cerca de infectados | 35 % menos de ruido, 25 % menos visible |
| **Thick skin** (aguantar golpes) | te lastiman y sobrevivís | 20 % menos de daño |

Tiempos aproximados: Endurance 1 llega al minuto de correr; el 10, a los 36 minutos.

## El peso del cuerpo
Va de flaco a "Party official". Comer lo sube, y **comer sin hambre lo sube mucho más**. Lo bajan correr, nadar y pasar hambre.
- Lo malo, con el máximo: correr 18 % más lento, caminar 8 % más lento, cansarse 15 % más, 15 % más de ruido.
- Lo bueno: pegar 15 % más fuerte, y 10 % menos de daño. Ser gordo es una forma de jugar, no solo un castigo.

## Mejoras momentáneas
| Qué | Efecto | Dura |
|---|---|---|
| Vodka | pega más, duele menos; apunta y corre peor | mientras dure la borrachera |
| Cigarrillo | pulso más firme y menos miedo; te ven más | 62 s |
| Café | recupera la energía 35 % más rápido | 90 s |
| Desayuno completo | corre 5 % más y menos miedo | 4 min |
| Adrenalina, calmantes | lo que ya hacían | lo que ya duraban |
| Panza llena (comer sin hambre) | corre 8 % más lento | 60 s |

## La pantalla (Tab)
- El personaje a la izquierda y la mochila a la derecha, como ya estaba.
- Sobre el personaje, **una frase corta de cómo estás**: "Soaked, overloaded, bleeding." Debajo, las mejoras momentáneas con su tiempo.
- STATUS: la energía muestra la original y la lograda ("88 / 118").
- Pestaña nueva **SKILLS** (6): cada habilidad con su nivel, lo que falta para el siguiente y "original → lograda".
- Al subir de nivel, un aviso chico con humor soviético. Nada que tape la pantalla.

## Cómo está hecho
- `datos/habilidades.gd`: todos los números (para ajustar sin tocar código) y las cuentas.
- `scripts/modulos/habilidades.gd`: escucha lo que hacés, da la experiencia, guarda y arma la frase.
- `Personajes.rasgo()` multiplica por las habilidades: así llegan a todo lo que ya usaba rasgos.
- Interruptor "habilidades" en F2: apagado, el juego queda como antes.

## Límites conocidos
- La partida se borra al morir, y las habilidades con ella.
- Online, cada uno tiene las suyas. El daño extra de bala de un invitado no cuenta: lo calcula el anfitrión.

## Después (sin hacer)
- Que el cuerpo del personaje engorde a la vista.
- Mejorar armas en el banco (el otro tercio de la vuelta del juego).
- Libros o manuales soviéticos que den un empujón a una habilidad.

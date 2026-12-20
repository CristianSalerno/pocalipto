# Cuánto cuesta cada efecto en la horda de noche (todas las mejoras R-01..R-07 prendidas, 1 pasada de 20 s)

| Quitado | fps medio | peor 1 % | fotograma típico (ms) |
|---|---|---|---|
| nada | 95 | 76 | 10.6 |
| **3D a media resolución** | **171** | **120** | 5.8 |
| niebla con volumen | 111 | 88 | 9.2 |
| SSAO | 107 | 86 | 9.6 |
| brillo (glow) | 101 | 82 | 9.9 |
| sombras de las luces | 102 | 84 | 9.8 |
| suavizado MSAA 2x | 113 | 91 | 9.2 |

Conclusión: en la horda frena la tarjeta gráfica (a media resolución va casi al doble).

Ajustes finos probados (lo que se quedó, prendido de fábrica en F2):

| Ajuste | fps medio | peor 1 % |
|---|---|---|
| ninguno | 97 | 78 |
| niebla con volumen 48×48 (antes 64×64) | 102 | 82 |
| niebla 32×48 | 100 | 83 |
| SSAO calidad baja | 99 | 80 |
| sombras duras | 99 | 78 (no se quedó) |

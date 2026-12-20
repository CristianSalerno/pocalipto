# Tablas finales (20/12/2026)

## Intercalado antes (main) → después (rama), ventana 2560×1440, 3 pasadas de 20 s, noche con otras sesiones usando Godot
(barrio: 1 de las 3 medidas de 'antes' se aceptó con otro Godot abierto)

| Caso | fps medio | peor 1 % | más lento (ms) | tirones >25 ms | congel. >50 ms | órdenes de dibujo | proceso ms* | meta |
|---|---|---|---|---|---|---|---|---|
| barrio_noche | 115 → 115 | 79 → 79 | 20 → 16 | 0 → 0 | 0 → 0 | 600 → 444 | 13.2 → 12.2 | 🟡 |
| coche_noche | 115 → 118 | 77 → 84 | 26 → 16 | 1 → 0 | 0 → 0 | 403 → 340 | 14.6 → 11.8 | ✅ |
| este_noche | 116 → 117 | 77 → 82 | 25 → 16 | 0 → 0 | 0 → 0 | 377 → 317 | 14.8 → 11.8 | ✅ |
| fp_noche | 118 → 119 | 83 → 91 | 29 → 12 | 2 → 0 | 0 → 0 | 326 → 281 | 14.7 → 11.4 | ✅ |
| gasolinera_noche | 113 → 114 | 76 → 78 | 17 → 15 | 0 → 0 | 0 → 0 | 579 → 466 | 13.2 → 12.3 | 🟡 |
| horda_noche | 97 → 94 | 69 → 72 | 61 → 27 | 1 → 1 | 1 → 0 | 1776 → 1301 | 16.6 → 14.1 | 🟡 |
| sur_noche | 112 → 117 | 77 → 86 | 24 → 14 | 0 → 0 | 0 → 0 | 284 → 257 | 14.9 → 11.4 | ✅ |
| zoom_dia | 113 → 114 | 75 → 82 | 17 → 17 | 0 → 0 | 0 → 0 | 809 → 603 | 13.1 → 12.1 | ✅ |

## Horda tras compartir el material de las astillas (después, 3 pasadas)

| Caso | fps medio | peor 1 % | más lento (ms) | tirones >25 ms | congel. >50 ms | órdenes de dibujo | proceso ms* | meta |
|---|---|---|---|---|---|---|---|---|
| horda_noche | 101 | 82 | 24 | 0 | 0 | 1498 | 12.6 | ✅ |

## Pantalla completa en el portátil (3024×1964, 3D a FHD), antes → después, 3 pasadas

| Caso | fps medio | peor 1 % | más lento (ms) | tirones >25 ms | congel. >50 ms | órdenes de dibujo | proceso ms* | meta |
|---|---|---|---|---|---|---|---|---|
| barrio_noche | 116 → 117 | 82 → 90 | 16 → 13 | 0 → 0 | 0 → 0 | 555 → 429 | 12.6 → 11.4 | ✅ |
| este_noche | 118 → 119 | 88 → 93 | 24 → 15 | 0 → 0 | 0 → 0 | 319 → 323 | 14.0 → 11.6 | ✅ |
| horda_noche | 105 → 105 | 77 → 81 | 56 → 23 | 1 → 0 | 1 → 0 | 1830 → 1432 | 15.1 → 12.0 | ✅ |

## Después, en ventana, con la máquina casi sola (05:40)

| Caso | fps medio | peor 1 % | más lento (ms) | tirones >25 ms | congel. >50 ms | órdenes de dibujo | proceso ms* | meta |
|---|---|---|---|---|---|---|---|---|
| barrio_noche | 116 | 84 | 13 | 0 | 0 | 519 | 11.8 | ✅ |
| este_noche | 118 | 91 | 13 | 0 | 0 | 346 | 11.3 | ✅ |
| horda_noche | 104 | 82 | 13 | 0 | 0 | 1548 | 11.7 | ✅ |

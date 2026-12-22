# Personajes: cómo se hacen y cómo se agregan piezas

Un solo sistema para el jugador, los sobrevivientes y los infectados. Un personaje es una **receta** (diccionario):
`cuerpo` (neutro, gordo, flaco, enano, gorda, flaca), `cara` (comun, redonda, huesuda, pera, caballo, frentudo), `piel`, `ojos`,
`pelo`, `cejas`, `barba`, `color_pelo`, `color_barba`, `lentes`, `sombrero`, `torso`, `piernas`, `pies`, `espalda`, `estampa`, y para las de tela
`color_<lugar>`, `color2_<lugar>`, `color3_<lugar>`. `""` o ausente = nada. Lo arma `scripts/3d/personajes/personaje_detalle.gd`.

## Estilo
Cómic semirrealista (`_referencias/personaje_conie.png`, `_capturas_personajes/caras.png`, `cuerpos_1_frente.png`). Gente común y fea: nada
heroico, nada a la moda. Ropa barata, gastada, con mugre, mal puesta. Formas claras que se lean de lejos y detalle de cerca
(costuras, dobladillos con grosor, arrugas donde de verdad se forman). Nada sexual. Todo hecho por nosotros o CC0 (anotar en CREDITOS.md: avisar a quien coordina).

## Coordenadas
Metros, Y arriba, el personaje mira a **-Z**, pies en y=0. `Der` = +X, `Izq` = -X. Blender = (x, -z, y), frente +Y.
Caras cuyo giro da normal hacia afuera; el empaquetador las da vuelta si hace falta. UV con V hacia abajo (fila 0 de la imagen = V 0).
Huesos (12, en este orden): Cadera Tronco Pecho Cabeza HombroIzq CodoIzq HombroDer CodoDer MusloIzq RodillaIzq MusloDer RodillaDer. Sin giro en reposo.

Medidas del neutro: coronilla y 1.782; articulación de la cabeza (0,1.542,-.051); ojos (±.0317,1.642,-.165); hombro (±.155,1.387); codo (±.197,1.142);
cadera y .938; rodilla (±.109,.513); tobillo y .071. Las demás se leen con `piezas.cuerpo(n)["art"]`.

## Herramientas (`comun/piezas.py`, con `python3` normal: numpy, scipy, PIL)
- `cabeza(cuerpo, cara)`, `cuerpo(nombre)`: mallas livianas. **Mismo orden de vértices en los seis cuerpos**: cortar una prenda por topología da la misma UV en todos.
- `guardar_pieza(nombre, partes, datos)`: cabeza. Se modela UNA vez sobre neutro+comun y el juego la acomoda a cada cuerpo y cara con anclas (`anclar`).
- `guardar_prenda(nombre, cuerpo, partes, datos)`: ropa, una malla por cuerpo.
- `comun/malla_base.py`, `comun/escultura.py`: malla fina (53514 v) y herramientas de esculpido; `comun/ver.sh` hojas de contacto en Blender.
- Ideas ya resueltas (mechones, dobladillos, pliegues, mochila): `_referencias/blender/guido_hd/{comun,cabeza,cuerpo,mochila,estampa}.py`.
- Blender: `/Applications/Blender.app/Contents/MacOS/Blender --background --python x.py -- args` (sin scipy; EEVEE, no Cycles en paralelo).

`datos` (json): `colores` ["#..", ...] de fábrica de las zonas 1-3; `vidrio` [partes transparentes]; `estampa_caja` [x,y,ancho,alto] en UV;
`textura` (pelo: textura compartida); `corte` (pelo: umbral de transparencia); en sombreros `pelo`: "aplastado" (usa la forma `aplastado` del pelo), "nada" o "entero";
en ropa `tapado`: {"manga": 0..1, "pierna": 0..1, "tronco": [desde, hasta], "pie": desde} = piel que NO se dibuja. La medida está en `col` del cuerpo:
r brazo (.5 = codo, 1 = muñeca), g pierna (.5 = rodilla, .9 = tobillo, 1 = suela), b tronco (0 = 8 cm bajo la cadera, 1 = cuello). Tapar un poco MENOS que la prenda, para que no se vea el hueco.
El antebrazo desde el codo es otra malla (brazo con dedos): por ahora las mangas llegan como mucho hasta el codo.

## Texturas
PNG en una carpeta de trabajo -> `godot --headless --path . -s res://tools/personajes/texturas.gd -- <carpeta> [prefijos]` -> `assets/personajes/texturas/<nombre>_<tipo>.webp`,
y después `godot --headless --path . --import`. Tela: `<lugar>_<opción>_color` (casi blanca, se tiñe), `_normal`, `_orm` (AO, rugosidad, metal), `_zonas` (r color2, g color3, b color propio).
Pelo: `_color` (gris, alfa opcional), `_normal`. Estampas: `estampa_<nombre>_color` se guarda como `estampa_<nombre>.webp`. Tamaño: 1024 torso y piernas, 512 el resto.

## Pasar al juego y mirar
```
python3 _referencias/blender/personajes/piezas/<archivo>.py
godot --headless --path . -s res://tools/personajes/empaquetar.gd -- pelo_rulos torso_remera_gordo ...
tools/capturas_luz/godot_quieto.sh --path . -s res://tools/personajes/vitrina.gd -- probar <nombre> torso=remera piernas=short     # seis cuerpos
tools/capturas_luz/godot_quieto.sh --path . -s res://tools/personajes/vitrina.gd -- cabezas <nombre> pelo=rulos barba=bigote       # seis cabezas de cerca
tools/capturas_luz/godot_quieto.sh --path . -s res://tools/personajes/vitrina.gd -- solo <nombre> cuerpo=gordo torso=remera        # uno grande
```
Fotos en `_capturas_personajes/`. Se cierra solo. Nunca abrir Godot con ventana sin `godot_quieto.sh`. Achicar para mirar: `sips -Z 1500 a.png --out b.png`.

## Trampas conocidas
- NUNCA `ARRAY_FLAG_COMPRESS_ATTRIBUTES` en mallas con huesos: explotan.
- PIL no tiene webp. `timeout` no existe en macOS: `perl -e 'alarm 80; exec @ARGV' ...`.
- Los avisos de memoria al salir de Godot son normales.

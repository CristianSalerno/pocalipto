# Taller de armas AAA

Blender 5.4 sin ventana, milímetros. `taller_pbr.py` modela, hornea, exporta y saca fotos; `grabados.py` (python3 normal, con PIL) dibuja números, estrellas, zigrinado y huellas.

    TALLER_TEMP=/ruta/temporal /Applications/Blender.app/Contents/MacOS/Blender -b -t 4 --python mi_arma.py

`TALLER_TEMP`: una carpeta distinta por ayudante. Muestrario de todos los materiales: `prueba_materiales.py`.

## Ejes
Punto = `(f, y, x)`: adelante, arriba, derecha. Origen = palma derecha. Sale en metros, cañón a -Z, arriba +Y.
`T.V(f, y, x)` da el vector (para `barrido`, `bezier`, `girar`).

## Receta de un arma
```python
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller_pbr as T
T.nuevo()
T.lienzo("der", T.TEMP + "/mi_der.npy")            # opcional, hecho antes con grabados.py
caja = T.extruir([(0,0),(80,0,3),(80,20,3),(0,20)], -12, 12, "acero_pavonado", .5)   # (f, y, radio de esquina)
T.restar(caja, T.caja((20,50),(8,30),(-6,6), "acero_mecanizado", 0))   # el hueco toma el material del cortador
T.biselar(caja, .35)                               # mata los cantos que dejó el booleano
T.pieza("arma", [caja, T.remache(10,10,12,2,"acero_pavonado")])
T.pieza("gatillo", [...], pivote=(f,y,x), padre="arma")
T.vacio("boca", (f,y,x), "arma")                   # agarres, miras, expulsion…
T.preparar()                                       # quita caras ocultas + normales ponderadas; dice los triángulos
T.desplegar(escala_mat={"acero_oscuro": .5})       # un atlas; escala_uv de cada pieza reparte la nitidez
T.hornear("clave")                                 # 2K: _color.jpg, _orm.jpg, _normal.png en assets/texturas/armas
T.material_horneado("clave")
T.exportar("clave"); T.exportar("clave_lejos", tope=3000)
T.foto(ruta, ojo=(f,y,x), mira=(f,y,x), fov=40)    # u orto=ancho_mm; mover_piezas={"corredera": ((-25,0,0), 0)}
```
Para mirar formas sin hornear: `T.armar_materiales()` después de `preparar()` y `T.foto(..., muestras=24)`: pinta con los procedurales (mismo aspecto).

## Formas
`extruir` (eje x, f o y) · `caja` · `cuerpo` (secciones superelípticas: maderas, mangos) · `loft`/`ovalo` · `revolucion` · `cilindro` · `tubo` · `barrido` + `bezier` · `resorte` · `tornillo` · `remache` · `espejo` · `copia` · `girar` · `mover` · `restar`/`sumar`/`cruzar` · `biselar`.

## Materiales (`RECETAS`)
acero_pavonado, acero_pintado, acero_fosfatado, acero_mecanizado (interior/cerrojo), acero_oscuro (ánimas), laton, cobre, vaina_lacada, madera_laminada, madera_aceitada, madera_barnizada, baquelita, baquelita_oscura, polimero, goma.
Variantes: `T.variante("nogal", "madera_aceitada", color=(.16,.06,.02), rug=.4)` antes de usarlo. `desgaste`, `suciedad` 0..1.
Todos traen solos: canto pelado, rayones, grasa y polvo en huecos, huellas, óxido leve, bisel redondeado en la normal.

## Consejos
- La madera tiene la veta a lo largo de f; las láminas del contrachapado son planos perpendiculares a x.
- Los sólidos pueden atravesarse sin unirlos: `preparar()` borra lo enterrado. Usa `restar` sólo para huecos de verdad.
- El interior que se ve al abrir tiene que existir (paredes con grosor), porque se ve por dentro.
- En Godot: material `.tres` por arma (ver `assets/armas/materiales/`), el GLB sale sin imágenes y con material `pbr_<clave>`.

## Versión del juego (liviana)
Los guiones de cada arma hacen el **molde alto** (20 mil triángulos, 4096). Al juego va la malla liviana, que sale de ahí:
`Blender -b -t 2 --python liviana.py -- <pistola|asalto|cerrojo|doscanos> <cerca|lejos> [prueba]`
Toma el molde del commit `MOLDE` (arriba del guion), reduce, despliega y hornea color, ORM y normal pieza contra pieza. Nodos, pivotes y puntos vacíos no se tocan.
Si se rehace un molde: hornearlo, hacer commit y cambiar `MOLDE`. Los topes y el cupo de cada pieza están en `CFG`.

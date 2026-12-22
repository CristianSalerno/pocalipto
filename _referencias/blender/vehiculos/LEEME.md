# Cómo hacer un vehículo (para ayudantes)

Meta: vehículos de un juego de zombis (Pocalipto) con **mucha calidad**: que se reconozcan al instante, con proporciones reales, y que se vea bien lo que mira el conductor. Los tontos tienen que dar risa y ser cool. Nada de cajas: chapa curva, juntas, molduras, tornillos, detalles.

1. Leé `PLAN_VEHICULOS.md` §6, §8 y §9 (nombres de piezas y marcas: son el contrato con el juego), después `hatch.py`, `taller.py` (entero) y las firmas y docstrings de `partes.py`, `chapa.py` y `nucleo.py`. Mirá `fotos/hatch.jpg`: ese es el nivel mínimo.
2. Escribí `<clave>.py` (con la línea `import sys, os; sys.path.insert(...)` como en hatch.py). Los autos con carrocería, con `auto(dict)` y agregados; los demás con las formas de `nucleo` y las `partes`.
3. `./haz.sh <clave>` arma, exporta y deja `fotos/<clave>.jpg` (4 vistas). Abrí la foto con Read y corregí hasta que esté muy bien (en general 4-8 vueltas). De cerca: `VISTA="x,y,z x,y,z lente" ./haz.sh <clave>`; al final volvé a correrlo sin VISTA. `python3 cuenta.py <clave>` cuenta triángulos.
4. Mirá siempre: proporciones, que nada flote ni atraviese, ruedas apoyadas en y=0, vidrios transparentes, luces que no se estiren, vista del conductor con volante/manillar completo y visión amplia (ojo = cadera de `asiento_1` + (0, .62, −.16)).
5. Todos los asientos con su marca `asiento_N` y lugar real para piernas de una persona de 1,75 m. `trepar_1..4` donde un infectado se colgaría. `faro_i/d` en los faros, mirando adelante.
6. Lo que se rompe va en pieza aparte (puertas, capó, vidrios, paragolpes, espejos, lentes, ruedas). Lo que se mueve también, con el origen en su bisagra o eje.
7. Marcas y textos inventados y en inglés, graciosos; nunca marcas reales. Nada sexual.

**Archivos compartidos** (`nucleo`, `chapa`, `partes`, `taller`, `foto`): los usan varios a la vez. No los cambies salvo un error real, con un arreglo chico que no altere lo que ya sale. Lo que te falte, hacelo en tu propio script. No toques nada del juego (`scripts/`, `datos/`), no abras Godot, no hagas commit. Nada bajado de internet.
Código y comentarios en español. Cada comando, menos de un minuto.
**Informe final corto**: por vehículo, clave, triángulos, medidas (largo, ancho, alto), número de asientos, piezas especiales con su eje de giro, y lo que no quedó bien.

#!/bin/bash
# Graba una toma del video del clima, con la ventana invisible (no toma el foco ni el ratón).
#   [TAMANO=640x360] tools/web/grabar_clima.sh TOMA SEGUNDOS CARPETA      (las tomas: tools/web/grabar_clima.gd)
# Deja CARPETA/TOMA.mp4 (limpia, sin textos) y CARPETA/TOMA.csv (dónde está Guido en cada cuadro).
# Espera a que haya menos de 3 Godot abiertos: hay otros grabando a la vez.
cd "$(dirname "$0")/../.."
toma="$1"; seg="$2"; sale="$3"; c="$sale/cuadros_$toma"
mkdir -p "$c"
while [ "$(ps -axo args | grep -c '[M]acOS/Godot --')" -ge 3 ]; do sleep 0.7; done
QUIETO_MAX="${QUIETO_MAX:-2400}" tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 \
	-s res://tools/web/grabar_clima.gd -- "$toma" "$c" "${TAMANO:-1920x1080}" "$seg" > "$sale/$toma.log" 2>&1
grep -E "SCRIPT ERROR|Parse Error|^orilla|^sin lugar|^arranca|^tamaño|^farolas|at:.*grabar_clima" "$sale/$toma.log" | sort | uniq -c | head
ls "$c" | grep -c jpg
ffmpeg -v error -y -framerate 30 -i "$c/c_%04d.jpg" -vf "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" -c:v libx264 -preset medium -crf 12 \
	-colorspace bt709 -color_primaries bt709 -color_trc bt709 "$sale/$toma.mp4" && mv "$c/guido.csv" "$sale/$toma.csv"
ls -la "$sale/$toma.mp4"

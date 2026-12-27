#!/bin/bash
# Graba una escena para la página web, con la ventana invisible (no toma el foco ni el ratón).
#   [TAMANO=960x540] tools/web/grabar.sh CLIP SEGUNDOS CARPETA      (los clips: tools/web/grabar.gd)
set -e
cd "$(dirname "$0")/../.."
clip="$1"; seg="$2"; sale="$3"
mkdir -p "$sale/fotos"
QUIETO_MAX="${QUIETO_MAX:-400}" tools/capturas_luz/godot_quieto.sh --path . --write-movie "$sale/$clip.avi" --fixed-fps 30 \
	--resolution "${TAMANO:-1920x1080}" --quit-after $((seg * 30 + 100)) -s res://tools/web/grabar.gd -- "$clip" "$sale/fotos" > "$sale/$clip.log" 2>&1 || true
grep -E "SCRIPT ERROR|Parse Error|^lugar|^farola|^planta|   at:.*grabar" "$sale/$clip.log" | sort | uniq -c | head -20 || true
ls -la "$sale/$clip.avi"

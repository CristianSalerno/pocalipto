#!/bin/zsh
# Godot como si la computadora fuera lenta: macOS lo deja solo en los núcleos de bajo consumo
# (bastante más lentos que los normales). No frena la tarjeta gráfica, solo el procesador.
# Uso:  GODOT="$PWD/tools/rendimiento/godot_lento.sh" CALIDAD=baja tools/rendimiento/medir_casos.sh CARPETA
exec /usr/sbin/taskpolicy -c background "${GODOT_REAL:-/Applications/Godot.app/Contents/MacOS/Godot}" "$@"

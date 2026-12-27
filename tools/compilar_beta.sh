#!/bin/zsh
# Compila la beta para Mac y Windows desde una copia limpia del último commit (nunca de los archivos a medio hacer)
# y la prueba 60 segundos sin ventana. No sube nada: cómo subirla está en web/pocalipto/LEEME.md.
#   tools/compilar_beta.sh 0.1.0-beta.1 /carpeta/de/salida
set -u
VER=${1:?falta la version, por ejemplo 0.1.0-beta.1}
V=${2:?falta la carpeta de salida}
NUM=${VER%%-*}                       # 0.1.0 (Mac y Windows solo aceptan números)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
R=$(cd "$(dirname "$0")/.." && pwd)
C=$(git -C "$R" rev-parse --short HEAD)
[[ -e "$V" ]] && { echo "ya existe $V: usa otra carpeta"; exit 1; }
mkdir -p "$V"/{src,out,mac,win/Pocalipto-$VER}
git -C "$R" archive HEAD project.godot export_presets.cfg CREDITOS.md assets datos escenas scripts shaders tools/licencias.gd | tar -x -C "$V/src"
[[ -f "$V/src/project.godot" ]] || exit 1
[[ -d "$R/.godot" ]] && cp -Rc "$R/.godot" "$V/src/.godot"   # lo ya importado, para no repetirlo
cd "$V/src" && mkdir -p build && touch build/.gdignore
sed -i '' "s/^config\/version=.*/config\/version=\"$VER+$C\"/" project.godot
sed -i '' -E "s/^application\/short_version=.*/application\/short_version=\"$NUM\"/; s/^application\/(file|product)_version=.*/application\/\1_version=\"$NUM.0\"/" export_presets.cfg
"$GODOT" --headless --path . --import > "$V/import1.log" 2>&1
"$GODOT" --headless --path . --import > "$V/import2.log" 2>&1
"$GODOT" --headless --path . -s res://tools/licencias.gd -- "$V/LICENSES.txt" > "$V/licencias.log" 2>&1
[[ -s "$V/LICENSES.txt" ]] || { echo "FALTA LICENSES.txt"; exit 1; }
"$GODOT" --headless --path . --export-release macOS build/mac.zip > "$V/export_mac.log" 2>&1 || { echo "falló Mac"; exit 1; }
"$GODOT" --headless --path . --export-release Windows build/Pocalipto.exe > "$V/export_win.log" 2>&1 || { echo "falló Windows"; exit 1; }
ditto -x -k build/mac.zip "$V/mac" && cp "$V/LICENSES.txt" "$V/mac/"
(cd "$V/mac" && ditto -c -k --sequesterRsrc . "$V/out/Pocalipto-mac-$VER.zip")
cp build/Pocalipto.exe "$V/LICENSES.txt" "$V/win/Pocalipto-$VER/"
(cd "$V/win" && zip -qr "$V/out/Pocalipto-win-$VER.zip" "Pocalipto-$VER")
echo "commit $C"; ls -la "$V/out"
APP=$(ls -d "$V"/mac/*.app | head -1)
codesign --verify --deep "$APP" && echo "firma (sin cuenta de Apple) correcta"
POCALIPTO_REGISTRO=1 perl -e 'alarm 60; exec @ARGV' "$APP"/Contents/MacOS/* --headless > "$V/humo.log" 2>&1
echo "errores en la prueba:"; grep -hE "SCRIPT ERROR|Parse Error|SHADER ERROR|Failed to load|crash" "$V"/{humo,export_mac,export_win}.log | sort | uniq -c | head -20

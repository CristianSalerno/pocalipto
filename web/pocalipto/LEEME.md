# La página de Pocalipto (pocalipto.tuggsy.com)

Todo lo que se ve está en `public/`. Es una página fija: no hay que compilar nada.

**Verla en esta computadora:** `python3 -m http.server 8765 --bind 127.0.0.1 --directory web/pocalipto/public` y abrir http://127.0.0.1:8765/

**Publicar una versión nueva**
1. Cambiar la versión en `project.godot` (`config/version`) y en `public/index.html` (enlaces, texto y `pocalipto_0.4`).
2. `tools/compilar_beta.sh 0.4.0-alpha CARPETA` deja los dos zip en `CARPETA/out/` (compila lo que está en el último commit).
3. (La primera vez) en `index.html`, cambiar los dos botones "coming soon" por enlaces de descarga.
   Subir los zip al depósito `tuggsy-descargas` de Cloudflare R2, dentro de `pocalipto/`.
4. Desde esta carpeta: `npx wrangler@4.160.1 deploy` (necesita Node 24).

Las imágenes y el video se graban con `tools/web/grabar.sh` (cada toma sale como video y como fotos sueltas). Si cambia el video, subir el número de `intro.mp4?v=2` en `index.html`, así nadie ve el viejo.

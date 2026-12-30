# La página de Pocalipto (pocalipto.tuggsy.com)

Todo lo que se ve está en `public/`. Es una página fija: no hay que compilar nada.

**Verla en esta computadora:** `python3 -m http.server 8765 --bind 127.0.0.1 --directory web/pocalipto/public` y abrir http://127.0.0.1:8765/

**Publicar una versión nueva**
1. Cambiar la versión en `project.godot` (`config/version`) y en `public/index.html` (enlaces, texto y nombres de los zip; hoy `0.4.3`).
2. `tools/compilar_beta.sh 0.4.0-alpha CARPETA` deja los dos zip en `CARPETA/out/` (compila lo que está en el último commit).
3. Subir los zip al depósito `tuggsy-descargas` de Cloudflare R2, dentro de `pocalipto/`.
   `wrangler r2 object put` no acepta más de 300 MB por archivo y los zip pesan unos 550. La 0.4 se subió en trozos de 200 MB (`pocalipto/_trozos/`) y los unió dentro de Cloudflare un paso temporal (`/_unir`) agregado al Worker de la página, con `createMultipartUpload`; después se volvió a publicar la página sin ese paso y se borraron los trozos.
   Con la 0.4.2 se hizo mejor: el paso de unir fue un Worker aparte, con la ruta `pocalipto.tuggsy.com/_unir042/*` (zona `tuggsy.com`), sin tocar el de la página; al terminar se borra.
   Bajar los zip publicados y comparar su huella (`shasum -a 256`) con la de los locales antes de avisar a nadie.
4. Desde esta carpeta: `npx wrangler@4.160.1 deploy` (necesita Node 24).

Las imágenes y el video se graban con `tools/web/grabar.sh` (cada toma sale como video y como fotos sueltas). Los videos se ven desde `https://descargas.tuggsy.com/pocalipto/video/` (iPhone y Safari necesitan recibirlos por partes, y el Worker de la página no lo hace); en `public/video/` queda la copia. Si cambia un video, subirlo con un número nuevo en el nombre y cambiarlo en `index.html`:

```bash
npx wrangler r2 object put tuggsy-descargas/pocalipto/video/intro-3.mp4 --file public/video/intro.mp4 --content-type video/mp4 --remote
```


**Videos:** la lista `VIDEOS` de `index.html` tiene título, texto, archivo y foto de cada uno. Si el archivo está vacío, la página muestra "Coming soon".

**Formulario de Steam:** hoy abre el programa de correo de la persona con el mensaje ya escrito. `src/index.js` es el Worker que lo mandaría solo; todavía no está publicado. Para activarlo hay que habilitar el envío de correo en Cloudflare, guardar los destinos como secreto (`CORREO_DUENO`, nunca en un archivo: el repositorio es público) y poner `SERVIDOR = true` en `index.html`.

**La radio:** la lista `TEMAS` de `index.html` tiene los temas. Para sumar uno: el mp3 en `public/audio/en/NN.mp3` y `public/audio/es/NN.mp3`, la tapa en `public/img/radio/en-NN.jpg` y `es-NN.jpg` (768x432) y una línea en la lista. El dial y la lista se acomodan solos. Si el tema está en un solo idioma, no se pone el otro (`en` o `es`). Los mp3 son copias livianas:

```bash
ffmpeg -i original.wav -map 0:a -map_metadata -1 -c:a libmp3lame -b:a 128k public/audio/en/11.mp3
```

La radio toca los temas desde `https://descargas.tuggsy.com/pocalipto/radio/1/{en,es}/NN.mp3` (los manda por partes, como necesita Safari). La copia de `public/audio/` es el plan B: si la primera falla, baja el tema entero y lo toca desde la memoria. Cada tema nuevo va a los dos lados:

```bash
npx wrangler r2 object put tuggsy-descargas/pocalipto/radio/1/en/11.mp3 --file public/audio/en/11.mp3 --content-type audio/mpeg --remote
```

# HORNEAR EL AGUA EN BLENDER: el modificador Ocean calcula olas de verdad (espectro de viento) y
# aquí se guardan en texturas que se repiten sin costura, ni en el espacio ni en el tiempo.
#
#   nice -n 15 /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
#       --threads 3 --python tools/agua/hornear_olas.py -- assets/agua [vista]
#
# Sale, por cada superficie (mar, picada, calma), una lámina de 8 × 8 cuadros con:
#   R = altura, G = pendiente en x, B = pendiente en z, A = espuma de las crestas
# más "mar_altura" (la forma gruesa: mueve la malla y a los barcos) y "causticas" (la luz en el fondo).
# Las escalas para volver a metros quedan en olas.json.
#
# De dónde sale cada idea (ver CREDITOS.md):
#   espuma donde la ola se pliega sobre sí misma (jacobiano) ... 2Retr0/GodotOceanWaves, MIT
#   cáusticas = cuánto se junta la luz al refractarse .......... Evan Wallace, WebGL Water, MIT
import bpy, json, os, sys, time
import numpy as np

arg = sys.argv[sys.argv.index("--") + 1:]
SALIDA = os.path.abspath(arg[0])
VISTA = len(arg) > 1
CUADROS = 64
LADO = 8

# tam: metros que mide el trozo que se repite; dura: segundos de la vuelta entera;
# sigma: altura típica en metros (se ajusta después de calcular); nitido: cuánto se afilan las crestas
SUPERFICIES = {
	"mar": dict(tam=80, viento=5.0, sigma=0.13, nitido=1.25, corta=1.4, alinea=0.55, dura=8.0, semilla=3),
	"picada": dict(tam=11, viento=2.1, sigma=0.026, nitido=1.0, corta=0.2, alinea=0.25, dura=5.0, semilla=11),
	"calma": dict(tam=6, viento=1.35, sigma=0.0085, nitido=0.6, corta=0.16, alinea=0.0, dura=6.0, semilla=23),
}


def oceano(c):
	malla = bpy.data.meshes.new("agua")
	ob = bpy.data.objects.new("agua", malla)
	bpy.context.scene.collection.objects.link(ob)
	m = ob.modifiers.new("Ocean", "OCEAN")
	m.geometry_mode = "GENERATE"
	m.resolution = m.viewport_resolution = 16  # 16² = 256 puntos por lado
	m.spatial_size = c["tam"]
	m.size = 1.0
	m.depth = 200.0
	m.wind_velocity = c["viento"]
	m.wave_scale = 1.0
	m.wave_scale_min = c["corta"]
	m.choppiness = 1.0
	m.wave_alignment = c["alinea"]
	m.wave_direction = -np.pi / 2.0  # hacia la costa: el mar está al norte y las olas van al sur
	m.damping = 0.6
	m.random_seed = c["semilla"]
	return ob, m


def puntos(ob, m, t, n):
	m.time = t
	ob.update_tag()
	dep = bpy.context.evaluated_depsgraph_get()
	ev = ob.evaluated_get(dep)
	me = ev.to_mesh()
	v = np.empty(len(me.vertices) * 3, np.float32)
	me.vertices.foreach_get("co", v)
	ev.to_mesh_clear()
	k = int(round(np.sqrt(len(v) / 3)))
	v = v.reshape(k, k, 3).astype(np.float64)
	return v[:n, :n] if k > n else v


def leer(a, fx, fy):
	"""Lee la tabla a (que se repite) en posiciones con decimales, en casillas."""
	n = a.shape[0]
	x0 = np.floor(fx).astype(int); y0 = np.floor(fy).astype(int)
	u = fx - x0; v = fy - y0
	x0 %= n; y0 %= n
	x1 = (x0 + 1) % n; y1 = (y0 + 1) % n
	return (a[y0, x0] * (1-u) + a[y0, x1] * u) * (1-v) + (a[y1, x0] * (1-u) + a[y1, x1] * u) * v


def derivar(a, paso):
	return (np.roll(a, -1, 1) - np.roll(a, 1, 1)) / (2*paso), (np.roll(a, -1, 0) - np.roll(a, 1, 0)) / (2*paso)


def achicar(a, f):
	n = a.shape[0] // f
	return a.reshape(n, f, n, f).mean(axis=(1, 3))


def suave(x):
	x = np.clip(x, 0, 1)
	return x * x * (3 - 2 * x)


def lamina(cuadros):
	"""64 cuadros en una hoja de 8 × 8, el primero arriba a la izquierda."""
	filas = [np.concatenate(cuadros[i*LADO:(i+1)*LADO], axis=1) for i in range(LADO)]
	return np.concatenate(filas, axis=0)


def guardar(nombre, rgba):
	h, w = rgba.shape[:2]
	im = bpy.data.images.new(nombre, w, h, alpha=True, float_buffer=False)
	im.colorspace_settings.name = "Non-Color"
	im.alpha_mode = "CHANNEL_PACKED"
	im.pixels.foreach_set(np.clip(rgba[::-1], 0, 1).astype(np.float32).ravel())
	im.filepath_raw = os.path.join(SALIDA, nombre + ".png")
	im.file_format = "PNG"
	im.save()
	bpy.data.images.remove(im)


def hornear(nombre, c):
	ini = time.time()
	n = 256
	paso = c["tam"] / n
	ob, m = oceano(c)
	# La vuelta perfecta: se funde el agua de ahora con la de "una vuelta antes". Con coseno y seno
	# (y no una mezcla normal) las olas no se achican a la mitad del camino.
	crudo = []
	quieto = None
	for i in range(CUADROS):
		t = i / CUADROS * c["dura"]
		a = np.pi / 2 * suave(np.array(t / c["dura"]))
		v = np.cos(a) * puntos(ob, m, 20 + t, n) + np.sin(a) * puntos(ob, m, 20 + t - c["dura"], n)
		if quieto is None:
			m.wave_scale = 0.0
			quieto = puntos(ob, m, 20, n)
			m.wave_scale = 1.0
			print("AGUA malla", quieto.shape, quieto[0, 0], quieto[0, 1], quieto[1, 0])
		crudo.append(v - (np.cos(a) + np.sin(a)) * quieto)
	crudo = np.array(crudo)
	bpy.data.objects.remove(ob)
	# (Blender: x, y en el plano y z arriba. Juego: x igual, z = -y. La fila va con +z)
	dx = crudo[..., 0]; dz = -crudo[..., 1]; h = crudo[..., 2]
	dx, dz, h = (np.roll(q[:, ::-1], 1, axis=1) for q in (dx, dz, h))
	h = h - h.mean()
	k = c["sigma"] / h.std()
	h *= k; dx *= k * c["nitido"]; dz *= k * c["nitido"]
	ix, iz = np.meshgrid(np.arange(n, dtype=float), np.arange(n, dtype=float))
	alturas, px, pz, pliegue = [], [], [], []
	for i in range(CUADROS):
		xx, xz = derivar(dx[i], paso)
		zx, zz = derivar(dz[i], paso)
		j = (1 + xx) * (1 + zz) - xz * zx
		# De "este trozo de agua se movió hasta aquí" a "aquí el agua está a esta altura"
		fx, fz = ix.copy(), iz.copy()
		for _ in range(14):
			fx = 0.4 * fx + 0.6 * (ix - leer(dx[i], fx, fz) / paso)
			fz = 0.4 * fz + 0.6 * (iz - leer(dz[i], fx, fz) / paso)
		e = leer(h[i], fx, fz)
		gx, gz = derivar(e, paso)
		alturas.append(e); px.append(gx); pz.append(gz); pliegue.append(leer(j, fx, fz))
	alturas, px, pz, pliegue = map(np.array, (alturas, px, pz, pliegue))
	# Espuma: nace donde la ola se pliega y se deshace de a poco (dos vueltas, para que empalme)
	umbral = np.percentile(pliegue, 3.5)
	nace = np.clip((umbral - pliegue) / max(umbral - np.percentile(pliegue, 0.15), 1e-4), 0, 1)
	espuma = np.zeros((n, n)); hojas = [None] * CUADROS
	queda = np.exp(-c["dura"] / CUADROS / 0.9)
	for i in range(CUADROS * 2):
		espuma = np.maximum(espuma * queda, nace[i % CUADROS])
		hojas[i % CUADROS] = espuma.copy()
	alto = float(np.percentile(np.abs(alturas), 99.98))
	pend = float(np.percentile(np.abs(np.array([px, pz])), 99.95))
	cuadros = []
	for i in range(CUADROS):
		cuadros.append(np.stack([achicar(alturas[i], 2) / alto * 0.5 + 0.5, achicar(px[i], 2) / pend * 0.5 + 0.5,
			achicar(pz[i], 2) / pend * 0.5 + 0.5, achicar(hojas[i], 2)], axis=-1))
	guardar(nombre, lamina(cuadros))
	salto = np.abs(alturas[0] - alturas[-1]).mean() / np.abs(alturas[1] - alturas[0]).mean()
	print(f"AGUA {nombre}: alto ±{alto:.3f} m, pendiente ±{pend:.3f} (típica {px.std():.3f}), "
		f"empalme {salto:.2f} (1 = perfecto), {time.time()-ini:.0f} s")
	return alturas, px, pz, dict(tam=c["tam"], dura=c["dura"], alto=alto, pendiente=pend, tipica=float(np.hypot(px.std(), pz.std())))


def causticas(px, pz, tam, hondo):
	"""Tira una red de rayos de sol a través del agua en calma y mira dónde caen en el fondo."""
	n = 256; f = 6
	g = (np.arange(n * f) + 0.5) / f - 0.5
	gx, gz = np.meshgrid(g, g)
	eta = 1.0 / 1.333
	luz = []
	for i in range(len(px)):
		sx = leer(px[i], gx, gz); sz = leer(pz[i], gx, gz)
		ny = 1 / np.sqrt(1 + sx * sx + sz * sz); nx = -sx * ny; nz = -sz * ny
		k = eta * ny - np.sqrt(1 - eta * eta * (1 - ny * ny))  # Snell, con el rayo (0, -1, 0)
		rx, ry, rz = k * nx, -eta + k * ny, k * nz
		x = gx + rx / -ry * hondo / tam * n; z = gz + rz / -ry * hondo / tam * n
		x0 = np.floor(x).astype(int); z0 = np.floor(z).astype(int); u = x - x0; v = z - z0
		s = np.zeros(n * n)
		for ox, oz, w in ((0, 0, (1-u)*(1-v)), (1, 0, u*(1-v)), (0, 1, (1-u)*v), (1, 1, u*v)):
			s += np.bincount((((z0+oz) % n) * n + (x0+ox) % n).ravel(), w.ravel(), n * n)
		luz.append(s.reshape(n, n) / (f * f))
	return np.array(luz)


os.makedirs(SALIDA, exist_ok=True)
datos = {}
for nombre, c in SUPERFICIES.items():
	alturas, px, pz, datos[nombre] = hornear(nombre, c)
	if nombre == "mar":
		gruesas = [achicar(a, 8) for a in alturas]
		alto = float(np.abs(gruesas).max())
		guardar("mar_altura", lamina([np.repeat((a / alto * 0.5 + 0.5)[..., None], 4, -1) * [1, 1, 1, 0] + [0, 0, 0, 1] for a in gruesas]))
		datos["mar_altura"] = dict(tam=c["tam"], dura=c["dura"], alto=alto)
	if nombre == "calma":
		# (sin los rizos chicos: la red de luz sale grande y limpia, como en el fondo de una pileta)
		k = np.fft.fftfreq(px.shape[1], c["tam"] / px.shape[1])
		filtro = np.exp(-(np.hypot(*np.meshgrid(k, k)) * 0.27) ** 2)
		liso = [np.fft.ifft2(np.fft.fft2(q) * filtro).real for q in (px, pz)]
		hondo = 1.5  # se busca la hondura a la que la luz se junta en hilos finos, sin deshacerse
		while hondo < 12.0 and causticas(liso[0][:1], liso[1][:1], c["tam"], hondo).std() < 0.55:
			hondo *= 1.15
		luz = causticas(*liso, c["tam"], hondo)
		print(f"AGUA causticas a {hondo:.1f} m")
		tope = 4.0  # 1/4 de gris = la luz normal; lo demás, luz juntada
		print(f"AGUA causticas: típica {luz.std():.2f}, máxima {luz.max():.1f}")
		guardar("causticas", lamina([np.repeat((a / tope)[..., None], 4, -1) * [1, 1, 1, 0] + [0, 0, 0, 1] for a in luz]))
		datos["causticas"] = dict(tam=c["tam"], dura=c["dura"], tope=tope)
json.dump(datos, open(os.path.join(SALIDA, "olas.json"), "w"), indent="\t")
print("AGUA listo")

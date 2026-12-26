"""Fotos del otro jugador en bici, vistas desde el anfitrión (con ventana invisible: no roba el foco).
  POCALIPTO_PUERTO=24740 ../_cierre/con_godot.sh python3 -B tools/pruebas_online/foto_bici.py <carpeta de salida>"""
import os, signal, subprocess, sys, time
import piloto
from piloto import claro, RAIZ, PUERTO

SALE = os.path.abspath(sys.argv[1])


class Partida(piloto.Partida):
    def abrir(self, rol, esperar=True):
        if rol != "host":
            return super().abrir(rol, esperar)
        amb = dict(os.environ, POCALIPTO_IP="127.0.0.1", POCALIPTO_PUERTO=PUERTO, QUIETO_MAX="280")
        log = open(self._f(rol, ".log"), "a")
        self.proc[rol] = subprocess.Popen(["arch", "-arm64", RAIZ + "/tools/capturas_luz/godot_quieto.sh", "--path", RAIZ, "-s",
            "res://tools/pruebas_online/copia.gd", "--", rol, self.dir], stdout=log, stderr=log, env=amb)
        self.turno[rol] = 0
        self._leer(rol, 0, self.espera)

    def cerrar(self):
        h = self.proc.pop("host", None)
        if h and h.poll() is None:
            h.send_signal(signal.SIGTERM)  # el lanzador cierra su Godot
            h.wait()
        super().cerrar()


FOTO = """var v = m.get_node_or_null('FotoPrueba')
if v == null:
	v = SubViewport.new()
	v.name = 'FotoPrueba'
	v.size = Vector2i(1200, 800)
	v.msaa_3d = Viewport.MSAA_4X
	m.add_child(v)
	v.world_3d = m.get_world_3d()
	var c = Camera3D.new()
	c.fov = 45
	v.add_child(c)
	c.make_current()
v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
var cam = v.get_child(0)
for i in 12:
	var t = b.global_transform
	var o = t * Vector3(%s)
	cam.look_at_from_position(o, t.origin + Vector3.UP * 0.85)
	await arbol.process_frame
await RenderingServer.frame_post_draw
v.get_texture().get_image().save_png('%s')
v.render_target_update_mode = SubViewport.UPDATE_DISABLED
return 1"""

with Partida("foto_bici", ["host", "ana"]) as p:
    X, Z = claro(p)
    AQUI = "m.refugio + Vector3(%f, 0, %f)" % (X, Z)
    vistos = p.host("var d = {}\nfor b in arbol.get_nodes_in_group('bicis'):\n\tif not String(b.name).begins_with('@') and not d.has(b.tipo): d[b.tipo] = String(b.name)\nreturn d")
    print("  ", vistos)
    p.host("m.reloj.minutos = 11 * 60")
    time.sleep(6)  # que se vaya el título del día 1
    for tipo, n in list(vistos.items())[:4]:
        B = "var b = m.get_node_or_null('%s')\nif b == null: return null\n" % n
        p.host(B + "b.bateria = 90.0\nb.apoyada = 0.0\nb.tumbada = 0.0\nb.rotation = Vector3.ZERO\nb.global_position = " + AQUI)
        time.sleep(2)
        p.ana(B + "m.jugador.global_position = b.global_position + Vector3(1, 0, 0)\nm.subir_a_bici(b)\nreturn 1")
        p.pronto("host", "return red.remotos.values()[0].en_bici", tipo + ": montada")
        time.sleep(1.5)
        p.host(B + FOTO % ("-2.7, 1.2, -0.6", "%s/%s_lado.png" % (SALE, tipo)))
        p.ana("Input.action_press('mover_arriba')")
        time.sleep(1.2)
        p.host(B + FOTO % ("1.7, 1.4, -2.2", "%s/%s_andando.png" % (SALE, tipo)))
        p.ana("Input.action_release('mover_arriba')\nm.bajar_de_bici()")
        time.sleep(1.5)
        p.host(B + FOTO % ("2.6, 1.3, 1.6", "%s/%s_abajo.png" % (SALE, tipo)))
        p.host(B + "b.global_position = " + AQUI + " + Vector3(0, 0, 40)")
    # A pie con arma y con el teléfono: la mano se cierra sobre lo que lleva
    REMOTO = "var b = red.remotos.values()[0]\nb.armas.poner('%s')\nb.mira_celular = %s\n"
    for arma in ("pistola", "pala", ""):
        p.host(REMOTO % (arma, "false") + "b.set_process(true)\nreturn 1")
        poses = p.host("var b = red.remotos.values()[0]\nreturn [b.pose_arma, b.pose_izq, b.celular_lado]")
        print("  ", arma or "nada", poses)

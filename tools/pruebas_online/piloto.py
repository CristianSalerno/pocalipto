"""Maneja varias copias del juego sin ventana (tools/pruebas_online/copia.gd) desde un guion de Python.
Cada prueba hace:  with Partida("nombre", ["host", "ana"]) as p:  p.host("return m.almacen")  p.ok(...)
Las copias comparten turno: se lanza con  ../_cierre/con_godot.sh python3 tools/pruebas_online/<prueba>.py
Solo cierra los procesos que abrió, por su pid."""
import json, os, re, signal, subprocess, sys, tempfile, time

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
PUERTO = os.environ.get("POCALIPTO_PUERTO", "24710")
LENTA = float(os.environ.get("POCALIPTO_LENTA", "1"))  # con la máquina ocupada: 3 = esperar el triple antes de dar algo por fallado
RUIDO = re.compile(r"SCRIPT ERROR|Parse Error|^ERROR: .*(rpc|RPC|node_path|Node not found|get_node)")


class Partida:
    def __init__(self, nombre, roles, espera=240):
        self.dir = tempfile.mkdtemp(prefix="online_%s_" % nombre, dir=os.environ.get("SALIDA"))
        self.proc, self.turno, self.fallos, self.espera = {}, {}, [], espera
        self.roles = roles
        print("registros en", self.dir, flush=True)

    def __enter__(self):
        try:
            for r in self.roles:
                self.abrir(r)
        except BaseException:
            self.cerrar()
            raise
        return self

    def abrir(self, rol, esperar=True):
        for e in (".in", ".out"):
            if os.path.exists(self._f(rol, e)):
                os.remove(self._f(rol, e))
        amb = dict(os.environ, POCALIPTO_IP="127.0.0.1", POCALIPTO_PUERTO=PUERTO)
        log = open(self._f(rol, ".log"), "a")
        self.proc[rol] = subprocess.Popen([GODOT, "--headless", "--path", RAIZ, "-s",
            "res://tools/pruebas_online/copia.gd", "--", rol, self.dir], stdout=log, stderr=log, env=amb)
        self.turno[rol] = 0
        t = time.time()
        if esperar:
            self._leer(rol, 0, self.espera)
            print("  %s dentro en %.0f s" % (rol, time.time() - t), flush=True)

    def _f(self, rol, ext):
        return os.path.join(self.dir, rol + ext)

    def _leer(self, rol, turno, espera):
        fin = time.time() + espera
        while time.time() < fin:
            if self.proc[rol].poll() is not None:
                raise RuntimeError("%s se cerró (código %s)" % (rol, self.proc[rol].returncode))
            try:
                d = json.load(open(self._f(rol, ".out")))
                if d[0] == turno:
                    return d[1]
            except (OSError, ValueError):
                pass
            time.sleep(0.02)
        raise RuntimeError("%s no contestó en %d s" % (rol, espera))

    def manda(self, rol, codigo):
        """Manda la orden sin esperar la respuesta (la recoge toma())."""
        self.turno[rol] += 1
        with open(self._f(rol, ".in2"), "w") as f:
            f.write("%d\n%s" % (self.turno[rol], codigo.strip("\n")))
        os.rename(self._f(rol, ".in2"), self._f(rol, ".in"))

    def toma(self, rol, espera=30):
        return self._leer(rol, self.turno[rol], espera)

    def en(self, rol, codigo, espera=30):
        self.manda(rol, codigo)
        return self.toma(rol, espera)

    def __getattr__(self, rol):
        if rol in self.__dict__.get("proc", {}):
            return lambda codigo, espera=30: self.en(rol, codigo, espera)
        raise AttributeError(rol)

    def ok(self, bien, que):
        print(("  ok     " if bien else "  FALLA  ") + que, flush=True)
        if not bien:
            self.fallos.append(que)

    def pronto(self, rol, codigo, que, vale=lambda x: bool(x), espera=6):
        """Pregunta hasta que la respuesta valga o se acabe el tiempo."""
        fin, r = time.time() + espera * LENTA, None
        while time.time() < fin:
            r = self.en(rol, codigo)
            if vale(r):
                self.ok(True, que)
                return r
            time.sleep(0.15)
        self.ok(False, "%s  (quedó en %s)" % (que, json.dumps(r)[:300]))
        return r

    def matar(self, rol):
        """Corte brusco: kill -9 de esa copia."""
        self.proc[rol].send_signal(signal.SIGKILL)
        self.proc[rol].wait()
        del self.proc[rol]

    def cerrar(self):
        for p in self.proc.values():
            if p.poll() is None:
                p.kill()
                p.wait()

    def __exit__(self, tipo, valor, _tb):
        self.cerrar()
        if tipo:
            self.fallos.append("se cortó: %s" % valor)
            print("  FALLA  se cortó: %s" % valor)
        vistos = {}
        for r in sorted(os.listdir(self.dir)):
            if r.endswith(".log"):
                lineas = open(os.path.join(self.dir, r), errors="replace").read().split("\n")
                for i, l in enumerate(lineas):
                    if RUIDO.search(l) and "zancada.gd" not in "".join(lineas[i + 1:i + 2]):
                        k = (r, l.strip()[:200], (lineas[i + 1] if i + 1 < len(lineas) else "").strip()[:160])
                        vistos[k] = vistos.get(k, 0) + 1
        for (r, l, d), veces in vistos.items():
            self.fallos.append("%s: %s" % (r, l))
            print("  ERROR  %s x%d: %s  %s" % (r, veces, l, d))
        print("TODO BIEN" if not self.fallos else "FALLOS: %d" % len(self.fallos), flush=True)
        sys.exit(1 if self.fallos else 0)


# Un sitio a cielo abierto cerca del refugio, con 18 m libres hacia -z (la casa inicial no cae siempre en el mismo lugar)
CLARO = """var c = BoxShape3D.new()
c.size = Vector3(5, 2, 22)
var q = PhysicsShapeQueryParameters3D.new()
q.shape = c
q.collision_mask = 0xFFFFFFFF
for r in [16, 22, 28, 34, 40, 48]:
	for i in 16:
		var o = Vector3(r, 0, 0).rotated(Vector3.UP, TAU * i / 16.0).round()
		var a = m.refugio + o
		q.transform.origin = Vector3(a.x, a.y + 1.6, a.z - 7)
		var techo = PhysicsRayQueryParameters3D.create(a + Vector3.UP * 30, a + Vector3.UP * 1.5)
		var e = m.get_world_3d().direct_space_state
		if e.intersect_shape(q).is_empty() and e.intersect_ray(techo).is_empty():
			return [o.x, o.z]
return null"""


def claro(p):
    """(x, z) desde m.refugio, para escribir "m.refugio + Vector3(x, 0, z)"."""
    o = p.host(CLARO)
    print("  (claro a %s del refugio)" % o)
    return o

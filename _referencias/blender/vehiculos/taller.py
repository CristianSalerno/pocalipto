"""El taller: todo junto (from taller import *) y el armador genérico de autos con carrocería: auto(dict).
Ver hatch.py como ejemplo. Regla: el auto mira a -Z, el conductor va en x negativo, 1 unidad = 1 metro, piso en y = 0."""
from partes import *
from types import SimpleNamespace


def esquivar(pol, cz, cy, r, paso=.03):
    """Polígono (z, y) sin el círculo: lo que queda adentro del círculo se empuja al borde (puertas con el corte del guardabarros)."""
    out = []; n = len(pol)
    for i in range(n):
        a, b = pol[i], pol[(i + 1) % n]; l = math.hypot(b[0] - a[0], b[1] - a[1]); k = max(1, int(l / paso))
        for j in range(k):
            z, y = a[0] + (b[0] - a[0]) * j / k, a[1] + (b[1] - a[1]) * j / k; d = math.hypot(z - cz, y - cy)
            if d < r: d = max(d, 1e-4); z, y = cz + (z - cz) * r / d, cy + (y - cy) * r / d
            if not out or math.hypot(z - out[-1][0], y - out[-1][1]) > .004: out.append((z, y))
    return out


def dos(prisma):
    """El prisma y su espejo del otro lado."""
    return [prisma, prisma.espejo()]


def auto(A):
    """Arma un auto entero. Claves de A (las que tienen = son opcionales):
      cuerpo, cabina     dicts de chapa.cuerpo / chapa.cabina (cuerpo["ruedas"] = [(z, y, radio del paso)] manda la mecánica)
      rueda              dict para partes.rueda (r, ancho, llanta, rayos, dibujo…)   trocha = |x| del centro de la goma
      puertas            [(z0, z1), …] por lado, de adelante a atrás (1 o 2; furgones 1)
      zocalo=.10         alto de lo que queda debajo de la puerta
      ventana=(.055, .05, .035, .035)  márgenes de vidrio: parabrisas, luneta, cintura, techo
      parante=.045       medio ancho del parante entre puertas
      ventana_fija=      (z0, z1) vidrio lateral de atrás sin puerta, o None
      parabrisas=(.075, .05, .035)  márgenes lado, abajo, arriba;  luneta= igual (None = sin luneta)
      hueco=             (z0, z1, medio ancho) agujero del cuerpo donde va la gente (por defecto sale de la cabina)
      capo=              (y del labio, z de atrás, medio ancho adelante, medio ancho atrás)
      cola="porton"      "porton" (tapa con vidrio), "baul" (tapa sedán), "nada"
      tapa_cola=         porton: (y de abajo, medio ancho abajo, medio ancho arriba, margen con el techo) · baul: (y del labio, medio ancho, z de adelante)
      faros=             [(polígono (x, y) lado derecho, opciones de faro)]   traseras= [(polígono, [(polígono, material)], opciones)]
      parrillas=         [(polígono (x, y) centrado, opciones de parrilla)]
      del_paragolpes, tras_paragolpes=   dict(y0, y1, z, tipo, mat, sale, fuera=[polígonos], franja)
      piso=              altura del piso;  cadera= (|x|, y, z) del conductor;  filas= [(z cadera, plazas, tipo "banco"|"butacas")] atrás
      tablero=           dict para partes.tablero (tipo, mat, mat2, relojes_) + z, y;  volante= dict para partes.volante
      tela, tela2, tapiz_puerta, dentro="plastico"   materiales de adentro;  motor="nafta"|"electrico"|None
      espejos="moderno"|"clasico"|"camion"|None, manijas="moderna"|"cromada", patente="ZOM 813", antena=True, limpia=True
    Devuelve un objeto con c (cuerpo), k (cabina), p (carrocería), i (interior), l (luces), puertas, etc. para seguir agregando."""
    g = A.get; C, K = A["cuerpo"], A["cabina"]
    c, k = cuerpo(C), cabina(K); R = SimpleNamespace(c=c, k=k, puertas={}, vidrios={})
    W = C["ancho"]; ruedas = C["ruedas"]; zp, zl = K["z_parabrisas"], K["z_luneta"]
    p = pieza("carroceria", oxido=.35); it = pieza("interior"); lu = pieza("luces"); R.p, R.i, R.l = p, it, lu
    arcos = [Prisma("x", circulo(z, y, r), -3, 3) for z, y, r in ruedas]
    ho = c.hombro; piso = g("piso", c.bajo(0) + .06); R.piso = piso
    h0 = g("hueco") or (zp[0] + K.get("comba_f", .09) + .14, zl[0] - .16, K["ancho"][0] - .055)
    hueco = Prisma("y", redondear(rect(-h0[2], h0[0], h0[2], h0[1]), .08, 4), piso + .15, 3)
    mv = g("ventana", (.055, .05, .035, .035)); par = g("parante", .045)
    ext = k.silueta(.018, .015, -.02, .008); vid = k.silueta(*mv)
    # ------------------------------------------------ puertas
    zoc = g("zocalo", .10); pa, pc, pv = [], [], []
    for n, (z0, z1) in enumerate(A["puertas"], 1):
        ys = c.bajo((z0 + z1) / 2) + zoc
        inf = redondear([(z0, ys), (z1, ys), (z1, 2.4), (z0, 2.4)], .05, 4)
        for rz, ry, rr in ruedas: inf = esquivar(inf, rz, ry, rr + .035)
        if area(inf) < 0: inf = inf[::-1]
        sup = recortar(recortar(ext, (z0 - .5 if n == 1 else z0, 0), (1, 0)), (z1, 0), (-1, 0))
        sup = redondear(sup, .02, 2)
        v = recortar(vid, (z1 - par * (1 if n < len(A["puertas"]) or g("ventana_fija") else .3), 0), (-1, 0))
        if n > 1: v = recortar(v, (z0 + par, 0), (1, 0))
        pa.append(Prisma("x", inf, 0, 3)); pc.append(Prisma("x", sup, 0, 3)); pv.append(Prisma("x", redondear(v, .03, 4), 0, 3))
    vf = None
    if g("ventana_fija"):
        z0, z1 = A["ventana_fija"]; vf = Prisma("x", redondear(recortar(recortar(vid, (z0, 0), (1, 0)), (z1, 0), (-1, 0)), .03, 4), 0, 3)
    # ------------------------------------------------ capó y cola
    fc, fk = [hueco] + arcos, []
    J = .004                                                             # media luz entre paneles
    capo = None
    if g("capo"):
        yl, zc, wa, wb = A["capo"]; cb = K.get("comba_f", .09)
        capo = Prisma("y", redondear([(wa, C["zf"] - .5), (wb, zc + cb)] + [(wb * math.cos(math.pi * i / 12), zc + cb * math.cos(math.pi * i / 12) ** 2) for i in range(1, 12)] + [(-wb, zc + cb), (-wa, C["zf"] - .5)], .03, 3), yl, 3)
        fc.append(Prisma("y", agrandar(capo.pol, J), yl - J, 3))
    cola, tc = g("cola", "porton"), g("tapa_cola"); tapa = None
    pb = Prisma("z", redondear(k.frente(*g("parabrisas", (.075, .05, .035))), .06, 5), zp[0] - 1, zp[1] + .35); fk.append(pb)
    ml = g("luneta", (.13, .10, .05)); ln = Prisma("z", redondear(k.frente(*ml, True), .06, 5), zl[1] - .35, zl[0] + 1) if ml else None
    if ln: fk.append(ln)
    if cola == "porton" and tc:
        yb, w0, w1, mt = tc; yt = k.techo(zl[1]) - mt
        tapa = Prisma("z", redondear([(-w0, yb), (w0, yb), (w0 * .99, ho(zl[0])), (w1, yt), (-w1, yt), (-w0 * .99, ho(zl[0]))], .05, 4), zl[1] - .30, zl[0] + 1); fc.append(tapa.mas(J)); fk.append(tapa.mas(J))
    elif cola == "baul" and tc:
        yl, w, za = tc; tapa = Prisma("y", redondear([(-w, za), (w, za), (w, C["zr"] + 1), (-w, C["zr"] + 1)], .05, 4), yl, 3); fc.append(Prisma("y", agrandar(tapa.pol, J), yl - J, 3))
    # ------------------------------------------------ luces y parrillas
    zm = 0
    Lf = [(Prisma("z", q, C["zf"] - 1, C["zf"] + o.pop("hasta", .40)), o) for q, o in g("faros", [])]
    Lt = [(Prisma("z", q, C["zr"] - o.pop("hasta", .34), C["zr"] + 1), s, o) for q, s, o in g("traseras", [])]
    Lp = [(Prisma("z", q, C["zf"] - 1, C["zf"] + .7), o) for q, o in g("parrillas", [])]
    pf = [x for q, _ in Lf for x in dos(q)]; pt = [x for q, _, _ in Lt for x in dos(q)]; pp = [q for q, _ in Lp]
    fc += pf + pt + pp
    if g("traseras_cabina"): fk += pt
    lados = [(1, "d"), (-1, "i")]
    e2 = lambda pr, s: pr if s > 0 else pr.espejo()
    fc += [x for q in pa for x in dos(q.mas(J))]; fk += [x for q in pc for x in dos(q.mas(J))]
    if vf: fk += dos(vf)
    # chapa fija
    c.panel(p, "pintura", fuera=fc, espesor=.022)
    k.panel(p, g("pintura_techo", "pintura"), fuera=fk + ([Prisma("z", rect(-3, -1, 3, ho(0) - .12), -9, 9)] if g("cortar_cabina") else []), espesor=.03, mat_dentro=g("techo_dentro", "techo_dentro"))
    # vidrios
    def cristal(nombre, prisma, padre=None, dentro=(), hondo=.007):
        q = prisma.pol; m = Vector((sum(a for a, _ in q) / len(q), sum(b for _, b in q) / len(q)))
        o = k.punto_costado(m.x, m.y, 1 if prisma.desde >= 0 else -1)[0] if prisma.eje == "x" else k.punto_frente(m.x, m.y, prisma.hasta > 1)[0]
        v = pieza(nombre, o, padre); k.vidrio(v, prisma, dentro, hundido=hondo); R.vidrios[nombre] = v; return v
    cristal("vidrio_parabrisas", pb)
    if vf:
        for s, l in lados: cristal("vidrio_3" + l, e2(vf, s))
    # puertas
    dm = g("tapiz_puerta", g("dentro", "plastico")); ch = Vector((g("cadera", (.36, piso + .30, .0))))
    for n in range(1, len(pa) + 1):
        z0, z1 = A["puertas"][n - 1]; yc = (c.bajo(z0) + zoc + ho(z0)) / 2
        for s, l in lados:
            nom = "puerta_%d%s" % (n, l); o, _ = c.punto_costado(z0 + .01, yc, s); d = pieza(nom, o, oxido=.4); R.puertas["%d%s" % (n, l)] = d
            c.panel(d, "pintura", [e2(pa[n - 1], s)], [hueco] + arcos, espesor=.05, mat_dentro=dm, mat_canto="pintura")
            k.panel(d, g("marco_puerta", "pintura"), [e2(pc[n - 1], s)], [e2(pv[n - 1], s)], espesor=.035, mat_dentro=g("dentro", "plastico"))
            cristal("vidrio_%d%s" % (n, l), e2(pv[n - 1], s), nom)
            if g("manijas", "moderna"): manija(d, c, z1 - .14 if n == 1 or len(pa) == 1 else z1 - .15, ho(z1) - g("alto_manija", .115), s, g("manijas", "moderna"), g("mat_manija", "plastico"))
            xi = abs(c.punto_costado((z0 + z1) / 2, yc, s)[0].x) - .055
            zb = min((z0 + z1) / 2 + .05, z1 - .28); manija_dentro(d, xi, yc + .12, zb, s, g("manivela", True) , y_piso=piso, parlante=(z1 - z0) > .7)
    # capó y tapa de atrás
    if capo:
        o = c.punto_arriba(0, A["capo"][1])[0]; q = pieza("capo", o - Z * .02, oxido=.5); R.capo = q
        c.panel(q, g("pintura_capo", "pintura"), [capo], pf + pp, espesor=.02, mat_dentro="metal_osc")
    if tapa:
        if cola == "porton": o = V(0, tc[3] * 0 + k.techo(zl[1]) - tc[3], zl[1] - .02)
        else: o = c.punto_arriba(0, tc[2])[0] + Z * .02
        q = pieza("baul", o, oxido=.4); R.baul = q
        c.panel(q, "pintura", [tapa], pt + ([hueco] if cola == "porton" else []), espesor=.03, mat_dentro=g("dentro", "plastico"))
        if cola == "porton": k.panel(q, "pintura", [tapa], ([ln] if ln else []), espesor=.03, mat_dentro=g("dentro", "plastico"))
    if ln: cristal("vidrio_luneta", ln, "baul" if cola == "porton" and tapa else None)
    # luces
    for i, (q, o) in enumerate(Lf):
        for s, l in lados:
            n = "lente_d" + l; L = PIEZAS.get(n) or pieza(n, c.punto_frente(s * sum(x for x, _ in q.pol) / len(q.pol), sum(y for _, y in q.pol) / len(q.pol))[0])
            oo = dict(o); ge = oo.pop("giro_en", None); faro(lu, c, e2(q, s), lente=L, giro_en=e2(Prisma("z", ge, q.desde, q.hasta), s) if ge else None, **oo)
    sup_t = k if g("traseras_cabina") else c
    for q, sub, o in Lt:
        for s, l in lados:
            n = "lente_t" + l; L = PIEZAS.get(n) or pieza(n, sup_t.punto_frente(s * sum(x for x, _ in q.pol) / len(q.pol), sum(y for _, y in q.pol) / len(q.pol), True)[0])
            luz_trasera(L, sup_t, e2(q, s), [(e2(Prisma("z", a, q.desde, q.hasta), s), m) for a, m in sub], **o)
    for q, o in Lp: parrilla(p, c, q, **o)
    # paragolpes
    for nom, atras in (("del_paragolpes", False), ("tras_paragolpes", True)):
        b = g(nom)
        if not b: continue
        b = dict(b); f = [Prisma("z", q, *((0, 9) if atras else (-9, 0))) for q in b.pop("fuera", [])]; z = b.pop("z"); y0, y1 = b.pop("y0"), b.pop("y1")
        paragolpes("paragolpes_tras" if atras else "paragolpes_del", c, y0, y1, z, atras, fuera=f + [a.mas(.0) for a in arcos], **b)
    # ruedas y mecánica
    ru = dict(A["rueda"]); tr = A["trocha"]
    for (z, y, _), e in zip((ruedas[0], ruedas[-1]), "dt"):
        for s, l in lados: rueda("rueda_%s%s" % (e, l), (s * tr, ru["r"], z), lado=s, **(ru | (g("rueda_tras", {}) if e == "t" else {})))
    for z, y, r in ruedas: pasarruedas(p, z, y, r + .012, W - .035, .30)
    for z, y, _ in (ruedas[0], ruedas[-1]): tubo(p, V(-tr + .05, ru["r"], z), V(tr - .05, ru["r"], z), .03, "metal_osc", 8)
    # piso, pared del motor, panza
    zf, zr = h0[0] - .02, C["zr"] - .12; w = W - .10; x_t = .11; zd = ruedas[0][0] + ruedas[0][2] + .03; zt = ruedas[-1][0] - ruedas[-1][2] - .02
    caja(it, V(0, piso - .02, (zd + zt) / 2), (w, .02, (zt - zd) / 2), "alfombra", .005, pasos=1)
    caja(p, V(0, piso - .055, (zd + zt) / 2), (w - .01, .015, (zt - zd) / 2 + .02), "metal_osc", .005, pasos=1)
    ya = g("piso_atras", piso + .12); caja(it, V(0, ya - .02, (zt + zr) / 2 - .01), (W - .30, .02, (zr - zt) / 2), "alfombra", .005, pasos=1); caja(p, V(0, ya - .06, (zt + zr) / 2), (W - .30, .02, (zr - zt) / 2), "metal_osc", .005, pasos=1)
    caja(it, V(0, (piso + ya) / 2, zt), (w - .16, abs(ya - piso) / 2 + .02, .012), "alfombra", .004, pasos=1)
    if g("tunel", True): loft(it, [[V(-x_t, piso, z), V(-x_t * .75, piso + .09, z), V(x_t * .75, piso + .09, z), V(x_t, piso, z)] for z in (zd, ch.z + .35)], "alfombra", tapas=True)
    if g("capo"):
        yw = min(ho(zf), c.punto_arriba(0, h0[0] - .03)[0].y) - .03
        ex_ = W - .12; mk = ruedas[0][0] + ruedas[0][2] * .7
        loft(it, [[V(-ex_, y, z), V(ex_, y, z), V(ex_, y, z - .015), V(-ex_, y, z - .015)] for y, z in ((piso - .02, zd + .02), (piso + .18, zd - .05), (yw - .1, zd - .07), (yw, h0[0] - .02))], "alfombra")
        if g("motor", "nafta"):
            ym = g("y_motor", ho(ruedas[0][0]) - .30); motor(p, V(-.02, ym, (ruedas[0][0] + .02 + (zd - .1)) / 2 - .12), g("motor", "nafta"), z_radiador=C["zf"] + .24)
        zz = C["zf"] + .16; caja(p, V(0, piso + .02, (zz + zd) / 2), (W - .34, .012, (zd - zz) / 2), "metal_osc", .004, pasos=1)
        for s in (-1, 1): caja(p, V(s * (W - .33), ho(ruedas[0][0]) - .38, (C["zf"] + .7 + zd) / 2), (.012, .16, (zd - C["zf"] - .74) / 2), "metal_osc", .004, pasos=1)
    # puesto de manejo
    T = dict(g("tablero", {})); tz, ty = T.pop("z", ch.z - .56), T.pop("y", ho(zp[0]) + .035); xw = K["ancho"][0] - .045
    vp = tablero(it, tz, ty, T.pop("ancho", xw), x_conductor=-ch.x, **T); vv = dict(tipo=3) | g("volante", {}); vp = Vector(vv.pop("centro", vp)); R.volante = vp
    volante(vp, **vv); inc = vv.get("inclinado", 24); columna(it, vp, inc)
    pedales(it, -ch.x, piso, zd - .03, not g("automatico", False))
    pc_ = V(0, piso + .10, ch.z - .30)
    if not g("sin_palanca"): palanca_cambios(it, pc_, g("alto_palanca", .24), g("automatico", False)); freno_mano(it, V(.0, piso + .09, ch.z + .04))
    # asientos
    te, t2 = g("tela", "tela"), g("tela2"); y_b = max(.04, ch.y - .165 - .03 - piso)
    n = 1
    for s in (-1, 1)[: g("plazas_delante", 2)]:
        asiento(it, V(s * ch.x, ch.y, ch.z), g("ancho_asiento", .50), te, t2, cabeza=g("cabezal", True), altura_base=y_b, **g("asiento", {}))
        marca("asiento_%d" % n, V(s * ch.x, ch.y, ch.z), V(0, 0, -1)); marca("asiento_%d_pie" % n, V(s * ch.x, piso, ch.z - .55), V(0, 0, -1)); n += 1
    for z, pl, tp in g("filas", []):
        yh = ch.y + g("sube_atras", .02); an = min(W - .17, (W - .13)) * 2 if z < zt - .25 else (W - .32) * 2; y_f = piso if z < zt - .2 else ya
        if tp == "banco": banco(it, V(0, yh, z), an, te, altura_base=max(.03, yh - .195 - y_f), cabezas=min(pl, 2) if g("cabezal", True) else 0, **g("banco", {}))
        for j in range(pl):
            x = (-1 + 2 * (j + .5) / pl) * an / 2 * (1 if pl > 2 else .95)
            if tp != "banco": asiento(it, V(x, yh, z), .48, te, t2, altura_base=max(.03, yh - .195 - y_f))
            marca("asiento_%d" % n, V(x, yh, z), V(0, 0, -1)); marca("asiento_%d_pie" % n, V(x, piso, z - .42), V(0, 0, -1)); n += 1
    # vista: espejo de adentro, parasoles
    a_, nn = k.punto_frente(0, k.techo(zp[1]) - .10); m = a_ + V(0, -.03, .10); tubo(it, a_ - nn * .01, m, .006, "plastico", 6); caja(it, m, (.11, .032, .012), "plastico", .012); extruir(it, rect(-.10, -.026, .10, .026, .01), m + Z * .0125, X, Y, .001, "espejo")
    for s in (-1, 1): caja(it, V(s * ch.x, k.techo(zp[1] + .12) - .055, zp[1] + .17), (.15, .009, .075), g("techo_dentro", "techo_dentro"), .008, (X, V(0, 1, .12), V(0, -.12, 1)))
    # detalles
    if g("espejos", "moderno"):
        for s in (-1, 1): espejo(s, c if g("espejo_en_cuerpo") else k, A["puertas"][0][0] + g("espejo_z", .16), ho(A["puertas"][0][0]) + g("espejo_y", .05), mat=g("mat_espejo", "pintura"), tipo=g("espejos", "moderno"), padre="puerta_1" + ("d" if s > 0 else "i"), **({"tam": A["espejo_tam"]} if g("espejo_tam") else {}))
    if g("limpia", True): limpiaparabrisas(p, k, 0, ho(zp[0]) + .03, ((-.50, .02), (.08, .58)))
    if g("patente", "ZOM 813"):
        b = PIEZAS.get("paragolpes_del", p); y = g("patente_y", (.38, .62)); s_ = g("patente_sale", (.026, .004))
        for y_, atras, so, pz in ((y[0], False, s_[0], b), (y[1], True, s_[1], PIEZAS.get(g("patente_en", "baul"), p))):
            if y_ is None: continue
            q, nn = c.punto_frente(0, y_, atras); patente(pz, q + nn * (so + .004), nn, g("patente", "ZOM 813"))
    if g("antena", True): antena(p, V(g("antena_x", .0), k.techo(zl[1] - .2) + K.get("corona", .035) * (1 if g("antena_x", 0) == 0 else .5) - .004, zl[1] - .2), .35)
    if g("motor", "nafta") == "nafta": escape(p, V(-.42, c.bajo(C["zr"]) - .005, C["zr"] + .01))
    # marcas
    for s, l in lados:
        if Lf: q = Lf[0][0].pol; marca("faro_" + l, c.punto_frente(s * sum(x for x, _ in q) / len(q), sum(y for _, y in q) / len(q))[0], V(0, 0, -1))
    marca("humo_motor", V(0, ho(ruedas[0][0]) + .02, ruedas[0][0]), V(0, 1, 0), V(0, 0, 1)); marca("escape", V(-.42, c.bajo(C["zr"]), C["zr"] + .04), V(0, 0, 1))
    marca("tanque", c.punto_costado(ruedas[-1][0] + .02, ho(ruedas[-1][0]) - .12, 1)[0], V(1, 0, 0))
    zc = A["puertas"][0][1] - .3
    for i, (q, h) in enumerate(((V(0, ho(ruedas[0][0]) + .03, ruedas[0][0]), V(0, 0, 1)), (V(-W, 0, zc), V(1, 0, 0)), (V(W, 0, zc), V(-1, 0, 0)), (V(0, 0, C["zr"] + .05), V(0, 0, -1))), 1): marca("trepar_%d" % i, q, h)
    # tapa del tanque
    q, nn = c.punto_costado(ruedas[-1][0] + g("tanque_z", .02), ho(ruedas[-1][0]) - g("tanque_y", .15), 1)
    if g("tapa_tanque", True): disco(p, q + nn * .001, nn, .075, .004, "goma", 28); disco(p, q + nn * .003, nn, .070, .004, "pintura", 28, bisel=.001)
    return R

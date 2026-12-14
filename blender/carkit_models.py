"""Throw the Car : les 36 voitures des fiches « Collection de voitures » (zones 1 à 7).

Designs originaux inspirés des fiches : aucune marque, aucun logo, aucune calandre de marque.
Chaque voiture = des pièces Roblox (voir carkit.py). Avant vers -Z, au sol en y = 0.
"""
import math

from carkit import Car, I3, rx, ry, rz, rot, look, mm

# ------------------------------------------------------------------ couleurs communes
TYRE = (30, 30, 34)
BLACK = (22, 22, 26)
DARK = (46, 49, 58)
GREY = (120, 124, 134)
CHROME = (222, 226, 234)
GLASS = (36, 48, 66)
HEAD = (255, 248, 222)
TAIL = (255, 40, 46)
AMBER = (255, 160, 40)
GOLD = (236, 186, 70)
WHITE = (246, 246, 248)


def tone(c, k):
    """k > 0 éclaircit, k < 0 assombrit."""
    if k >= 0:
        return tuple(v + (255 - v) * k for v in c)
    return tuple(v * (1 + k) for v in c)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


# ------------------------------------------------------------------ outils de forme
def loft(c, st, col, mat="P", x=0.0, t=0.0, name="Body", mirror=False, colfn=None):
    """Volume par sections : st = [(z, y_bas, y_haut, largeur), ...] triées de l'avant à l'arrière.
    Chaque tronçon = un bloc + un biseau dessus (pente du haut) + un biseau dessous (pente du bas)."""
    xs = [x, -x] if (mirror and abs(x) > 1e-3) else [x]
    for i in range(len(st) - 1):
        (z0, yb0, yt0, w0), (z1, yb1, yt1, w1) = st[i], st[i + 1]
        L = z1 - z0
        if L <= 0.02:
            continue
        zc = (z0 + z1) / 2
        w = (w0 + w1) / 2
        cb, ct = max(yb0, yb1), min(yt0, yt1)
        cc = colfn(zc) if colfn else col
        for xx in xs:
            if ct - cb > 0.02:
                c.box((xx, (cb + ct) / 2, zc), (w, ct - cb, L), cc, mat, t=t, name=name)
            dh = yt1 - yt0
            if abs(dh) > 0.02:
                c.wedge((xx, ct + abs(dh) / 2, zc), (w, abs(dh), L), cc, mat, I3 if dh > 0 else ry(180), t, name)
            db = yb1 - yb0
            if abs(db) > 0.02:
                c.wedge((xx, cb - abs(db) / 2, zc), (w, abs(db), L), cc, mat, rz(180) if db < 0 else rx(180), t, name)


def ring(c, center, radius, n, th, col, mat="N", R=I3, t=0.0, name="Ring", th2=None, arc=360, start=0):
    """Anneau de n segments dans le plan XZ local (tourné par R)."""
    seg = 2 * math.pi * radius * (arc / 360) / n * 1.08
    for i in range(n):
        a = math.radians(start + arc * (i + 0.5) / n)
        p = (radius * math.cos(a), 0, radius * math.sin(a))
        q = mm(R, ry(-(math.degrees(a) + 90)))
        wp = tuple(center[k] + sum(R[k][j] * p[j] for j in range(3)) for k in range(3))
        c.box(wp, (seg, th2 or th, th), col, mat, q, t, name)


def wheel(c, x, z, r, w, rim=CHROME, rim_mat="M", spokes=5, style="sport", tyre=TYRE, lip=None,
          y=None, rr=None, hub=None, disc=None, glow=None):
    """Roue : pneu, voile de jante, rayons, moyeu (et crampons pour le tout-terrain)."""
    y = r if y is None else y
    sd = 1 if x > 0 else -1
    c.cyl((x, y, z), w, 2 * r, tyre, name="Tyre")
    face = x + sd * w / 2
    rr = rr or r * (0.6 if style == "offroad" else 0.72)
    if style == "offroad":
        n = 12
        for i in range(n):
            a = 360 * i / n
            ar = math.radians(a)
            off = sd * w * 0.12 if i % 2 else -sd * w * 0.12
            c.box((x + off, y + (r - 0.06) * math.cos(ar), z + (r - 0.06) * math.sin(ar)), (w * 0.62, 0.26, r * 0.34), tyre, R=rx(a), name="Tyre")
    if lip:
        c.cyl((face + sd * 0.03, y, z), 0.06, 2 * rr + 0.32, lip, "M" if lip == CHROME else ("N" if glow else "P"), name="Rim")
    elif glow:
        c.cyl((face + sd * 0.03, y, z), 0.06, 2 * rr + 0.2, glow, "N", name="Rim")
    if style == "dish":
        c.cyl((face + sd * 0.06, y, z), 0.08, 2 * rr, rim, rim_mat, name="Rim")
        c.cyl((face + sd * 0.11, y, z), 0.06, rr * 1.1, tone(rim, -0.12), rim_mat, name="Rim")
        c.cyl((face + sd * 0.15, y, z), 0.05, rr * 0.4, hub or rim, rim_mat, name="Rim")
        return
    c.cyl((face + sd * 0.06, y, z), 0.08, 2 * rr, disc or tone(rim, -0.6), "P", name="Rim")
    for i in range(spokes):
        a = 360 * i / spokes + 18
        ar = math.radians(a)
        c.box((face + sd * 0.12, y + rr * 0.5 * math.cos(ar), z + rr * 0.5 * math.sin(ar)), (0.08, rr * 0.98, max(0.16, rr * 0.26)), rim, rim_mat, R=rx(a), name="Rim")
    c.cyl((face + sd * 0.14, y, z), 0.08, rr * 0.42, hub or rim, rim_mat, name="Rim")


def wing_gt(c, z, y, span, chord, col, post=DARK, endplate=None, tilt=8, posts=2, x_post=None, mat="P"):
    """Aileron : plan incliné, dérives, montants."""
    c.box((0, y, z), (span, 0.18, chord), col, mat, R=rx(tilt), name="Wing")
    ep = endplate or col
    c.mbox((span / 2, y + 0.05, z + 0.05), (0.14, 0.7, chord + 0.3), ep, mat, name="Wing")
    xp = x_post if x_post is not None else span * 0.3
    if posts == 2:
        for sx in (-xp, xp):
            c.box((sx, y - 0.45, z + 0.1), (0.16, 0.8, 0.45), post, name="Wing")
    else:
        c.box((0, y - 0.45, z + 0.1), (0.2, 0.8, 0.5), post, name="Wing")


def exhaust(c, x, y, z, d=0.42, n=1, gap=0.55, col=CHROME, length=0.6, glow=None):
    for k in range(n):
        xx = x + (k - (n - 1) / 2) * gap
        c.cyl((xx, y, z), length, d, col, "M", R=ry(90), name="Exhaust")
        c.cyl((xx, y, z + length / 2 + 0.01), 0.04, d * 0.7, BLACK, R=ry(90), name="Exhaust")
        if glow:
            c.cyl((xx, y, z + length / 2 + 0.03), 0.03, d * 0.6, glow, "N", R=ry(90), name="Exhaust")


def light_bar(c, z, y, span, n=4, housing=BLACK, lamp=HEAD, d=0.5):
    c.box((0, y, z), (span, 0.22, 0.3), housing, name="LightBar")
    for k in range(n):
        x = (k - (n - 1) / 2) * (span / n)
        c.box((x, y + 0.3, z), (0.62 * span / n, d, 0.42), housing, name="LightBar")
        c.box((x, y + 0.3, z - 0.22), (0.5 * span / n, d * 0.72, 0.06), lamp, "N", name="Light")


# ------------------------------------------------------------------ voitures de sport (gabarit commun)
SPORT = dict(L=12.0, W=5.4, r=1.05, rr_=None, wr=None, ww=1.0, axf=-3.9, axr=3.8, ride=0.45, nose=1.1,
             belt=2.05, roof=3.15, ws0=-1.4, ws1=0.4, rf1=1.9, rw1=3.4, tail=2.15, cab=0.78,
             paint=(200, 40, 40), lower=None, glass=GLASS, wing="gt", wingcol=None, wingh=0.9,
             rim=CHROME, spokes=5, lip=None, hub=None, rimglow=None, head="slit", taillight="bar",
             exhaust="twin", side_intake=True, scoop=False, roofscoop=False, splitter=True, hood_vents=False,
             front_intakes=True, mirrors=True, mat="P", lowermat="P", headcol=HEAD, tailcol=TAIL,
             trim=BLACK, diffuser=True, cabcol=None, glassmat="G", colfn=None, rimstyle="sport",
             skirt=True, fenders=True)


def sports(c, **kw):
    """Coupé / supercar en sections. Retourne le dictionnaire des cotes (pour les décors)."""
    P = dict(SPORT)
    P.update(kw)
    L, W, r = P["L"], P["W"], P["r"]
    wr = P["wr"] or r
    ride, nose, belt, roof, tail = P["ride"], P["nose"], P["belt"], P["roof"], P["tail"]
    ws0, ws1, rf1, rw1 = P["ws0"], P["ws1"], P["rf1"], P["rw1"]
    paint, trim = P["paint"], P["trim"]
    lower = P["lower"] or paint
    zf, zb = -L / 2, L / 2
    # Caisse
    st = [
        (zf, ride + 0.3, nose - 0.25, W * 0.84),
        (zf + 0.55, ride, nose, W * 0.96),
        (ws0, ride, belt, W),
        (rw1 - 0.2, ride, belt + (tail - belt) * 0.7, W),
        (zb - 0.9, ride, tail, W),
        (zb - 0.25, ride + 0.1, tail - 0.08, W * 0.97),
        (zb, ride + 0.35, tail - 0.4, W * 0.9),
    ]
    # cœur de caisse un peu plus étroit + flancs plus bas : épaule marquée sur toute la longueur
    loft(c, [(z, yb, yt, w - 0.5) for (z, yb, yt, w) in st], paint, P["mat"], colfn=P["colfn"])
    for sd in (-1, 1):
        side = [(z, yb + 0.04, yt - 0.16, 0.32) for (z, yb, yt, w) in st]
        for i in range(len(side)):
            z, yb, yt, w = side[i]
            side[i] = (z, yb, yt, 0.32)
        xs = [st[i][3] / 2 - 0.25 + 0.16 for i in range(len(st))]
        # position latérale moyenne (la caisse se rétrécit un peu au nez et à l'arrière)
        loft(c, side, paint, P["mat"], x=sd * (sum(xs) / len(xs)), colfn=P["colfn"], name="Body")
    hood_th = math.atan2(belt - nose, ws0 - (zf + 0.55))
    # Bas de caisse et bas de bouclier en couleur secondaire
    if P["lower"]:
        c.box((0, ride + 0.25, 0), (W + 0.04, 0.5, L - 1.6), lower, P["lowermat"], name="Lower")
    # Habitacle vitré, toit, montants
    cw = W * P["cab"]
    cabcol = P["cabcol"] or paint
    gs = [(ws0, belt, belt, cw * 0.98), (ws1, belt, roof, cw), (rf1, belt, roof, cw), (rw1, belt, belt + 0.05, cw * 0.94)]
    loft(c, gs, P["glass"], P["glassmat"], t=0.15 if P["glassmat"] == "G" else 0, name="Glass")
    c.box((0, roof + 0.07, (ws1 + rf1) / 2 + 0.05), (cw + 0.06, 0.14, rf1 - ws1 + 0.1), cabcol, P["mat"], name="Roof")
    c.beam((cw / 2 + 0.01, belt, ws0 + 0.05), (cw / 2 - 0.02, roof + 0.02, ws1 + 0.05), 0.24, cabcol, P["mat"], name="Pillar", mirror=True)
    c.beam((cw / 2 + 0.01, roof + 0.02, rf1), (cw / 2 * 0.96 + 0.02, belt + 0.02, rw1 - 0.05), 0.3, cabcol, P["mat"], name="Pillar", mirror=True)
    c.mbox((cw / 2 + 0.02, (belt + roof) / 2, (ws1 + rf1) / 2 + 0.2), (0.06, roof - belt, 0.22), cabcol, P["mat"], name="Pillar")
    def body_top(z):
        for (za, _, ya, _), (zb_, _, yb_, _) in zip(st, st[1:]):
            if za <= z <= zb_:
                return ya + (yb_ - ya) * (z - za) / max(1e-6, zb_ - za)
        return st[-1][2]
    # Ailes bombées au-dessus des roues (plus hautes que le capot), puits de roue sombres
    for (z, rad) in ((P["axf"], r), (P["axr"], wr)):
        fy = 2 * rad + 0.25
        bt = body_top(z)
        if P["fenders"] and bt < fy - 0.1:
            fl = rad * 2 + 0.7
            c.mbox((W / 2 - 0.5, (ride + fy) / 2, z + 0.15), (1.06, fy - ride, fl - 0.6), paint, P["mat"], name="Fender")
            c.mwedge((W / 2 - 0.5, (ride + fy) / 2, z - fl / 2 + 0.15), (1.06, fy - ride, 0.6), paint, P["mat"], name="Fender")
        top = min(2 * rad + 0.1, max(bt, fy) - 0.1)
        c.mbox((W / 2 + 0.01, (0.05 + top) / 2, z), (0.06, top - 0.05, rad * 2 + 0.5), BLACK, name="Arch")
    # Roues
    wx = W / 2 - P["ww"] / 2 + 0.3
    for (z, rad) in ((P["axf"], r), (P["axr"], wr)):
        for sx in (-wx, wx):
            wheel(c, sx, z, rad, P["ww"], P["rim"], "M", P["spokes"], P["rimstyle"], lip=P["lip"], hub=P["hub"], glow=P["rimglow"])
    # Avant : phares, prises d'air, lame
    zn = zf + 0.55
    def hood_y(z):
        return nose + (z - zn) * math.tan(hood_th)
    hx = W / 2 - 0.75
    if P["head"] == "slit":
        z = zn + 0.55
        c.mbox((hx, hood_y(z) + 0.05, z), (1.15, 0.14, 0.75), P["headcol"], "N", R=rx(-math.degrees(hood_th)), name="HeadLight")
        c.mbox((hx, hood_y(z) - 0.02, z), (1.3, 0.12, 0.95), BLACK, R=rx(-math.degrees(hood_th)), name="HeadLight")
    elif P["head"] == "round":
        c.mbox((hx + 0.1, nose - 0.2, zf + 0.5), (0.1, 0.1, 0.1), P["headcol"], "N", name="HeadLight")
        c.mcyl((hx + 0.05, nose - 0.25, zf + 0.42), 0.2, 0.75, P["headcol"], "N", R=ry(90), name="HeadLight")
        c.mcyl((hx + 0.05, nose - 0.25, zf + 0.48), 0.18, 0.95, CHROME, "M", R=ry(90), name="HeadLight")
    elif P["head"] == "wide":
        c.mbox((hx - 0.1, nose - 0.32, zf + 0.3), (1.4, 0.32, 0.3), P["headcol"], "N", name="HeadLight")
    if P["front_intakes"]:
        c.box((0, ride + 0.45, zf + 0.02), (W * 0.42, 0.45, 0.12), BLACK, name="Grille")
        c.mbox((W / 2 - 0.85, ride + 0.42, zf + 0.12), (1.0, 0.5, 0.12), BLACK, name="Grille")
    if P["splitter"]:
        c.box((0, ride + 0.06, zf - 0.08), (W * 0.9, 0.12, 0.5), trim, name="Splitter")
    if P["hood_vents"]:
        for k in (-1, 1):
            z = (zn + ws0) / 2
            c.box((k * 0.85, hood_y(z) + 0.06, z), (0.9, 0.1, 1.0), BLACK, R=rx(-math.degrees(hood_th)), name="Vent")
    if P["scoop"]:
        z = (zn + ws0) / 2 + 0.2
        c.wedge((0, hood_y(z) + 0.2, z), (1.4, 0.45, 1.6), paint, P["mat"], R=rx(-math.degrees(hood_th) * 0.5), name="Scoop")
        c.box((0, hood_y(z) + 0.25, z - 0.82), (1.1, 0.26, 0.08), BLACK, name="Scoop")
    if P["roofscoop"]:
        c.wedge((0, roof + 0.32, (ws1 + rf1) / 2), (1.0, 0.4, 1.4), paint, P["mat"], name="Scoop")
        c.box((0, roof + 0.3, (ws1 + rf1) / 2 - 0.72), (0.8, 0.26, 0.06), BLACK, name="Scoop")
    # Côtés : rétros, bas de caisse, prise d'air latérale, ligne de porte
    if P["mirrors"]:
        c.mbox((cw / 2 + 0.38, belt + 0.38, ws0 + 0.55), (0.5, 0.3, 0.34), cabcol, P["mat"], name="Mirror")
        c.mbox((cw / 2 + 0.16, belt + 0.2, ws0 + 0.6), (0.3, 0.1, 0.12), BLACK, name="Mirror")
    if P["skirt"]:
        c.mbox((W / 2 + 0.03, ride + 0.16, (P["axf"] + P["axr"]) / 2), (0.1, 0.3, P["axr"] - P["axf"] - 2 * r - 0.3), trim, name="Skirt")
    if P["side_intake"]:
        zi = (rf1 + P["axr"]) / 2 - 0.4
        c.mwedge((W / 2 + 0.02, belt - 0.55, zi), (0.1, 0.8, 1.5), BLACK, R=I3, name="Intake")
    c.mbox((W / 2 + 0.015, (ride + belt) / 2 + 0.15, ws0 + 0.2), (0.04, belt - ride - 0.5, 0.06), tone(paint, -0.35), name="DoorLine")
    # Arrière : feux, diffuseur, échappements, aileron
    if P["taillight"] == "bar":
        c.box((0, tail - 0.32, zb - 0.02), (W * 0.84, 0.16, 0.1), P["tailcol"], "N", name="TailLight")
        c.box((0, tail - 0.32, zb - 0.05), (W * 0.88, 0.32, 0.1), BLACK, name="TailLight")
    elif P["taillight"] == "twin":
        c.mbox((W / 2 - 0.8, tail - 0.35, zb - 0.02), (1.0, 0.3, 0.1), P["tailcol"], "N", name="TailLight")
    elif P["taillight"] == "round":
        for dx in (0.6, 1.4):
            c.mcyl((W / 2 - dx, tail - 0.45, zb - 0.02), 0.12, 0.5, P["tailcol"], "N", R=ry(90), name="TailLight")
    if P["diffuser"]:
        c.box((0, ride + 0.25, zb - 0.05), (W * 0.6, 0.42, 0.14), trim, name="Diffuser")
        for k in range(-2, 3):
            c.box((k * 0.55, ride + 0.25, zb + 0.05), (0.06, 0.4, 0.3), trim, name="Diffuser")
    ex = P["exhaust"]
    if ex == "twin":
        exhaust(c, W / 2 - 1.1, ride + 0.32, zb + 0.05, 0.36)
        exhaust(c, -(W / 2 - 1.1), ride + 0.32, zb + 0.05, 0.36)
    elif ex == "quad":
        exhaust(c, W / 2 - 1.2, ride + 0.32, zb + 0.05, 0.34, 2, 0.42)
        exhaust(c, -(W / 2 - 1.2), ride + 0.32, zb + 0.05, 0.34, 2, 0.42)
    elif ex == "center":
        exhaust(c, 0, ride + 0.42, zb + 0.05, 0.4, 2, 0.48)
    wc = P["wingcol"] or paint
    if P["wing"] == "gt":
        wing_gt(c, zb - 0.45, tail + P["wingh"], W * 0.92, 1.0, wc, mat=P["mat"])
    elif P["wing"] == "duck":
        c.wedge((0, tail + 0.16, zb - 0.45), (W * 0.86, 0.32, 0.9), wc, P["mat"], name="Wing")
    elif P["wing"] == "swan":
        c.box((0, tail + P["wingh"] + 0.2, zb - 0.35), (W * 0.95, 0.16, 1.1), wc, P["mat"], R=rx(6), name="Wing")
        for sx in (-W * 0.25, W * 0.25):
            c.beam((sx, tail - 0.1, zb - 0.9), (sx, tail + P["wingh"] + 0.15, zb - 0.1), 0.16, DARK, name="Wing", th2=0.5)
    P["hood_y"] = hood_y
    P["hood_th"] = hood_th
    P["cw"] = cw
    return P


# ------------------------------------------------------------------ décors (motifs posés sur la caisse)
def surface_points(c, n, names=("Body",), faces=("top", "side"), zr=None, yr=None, rng=None):
    """Points au hasard sur les faces des blocs de la caisse : (point, normale)."""
    rng = rng or c.rng
    blocks = [p for p in c.parts if p[0] == 1 and p[7] in names and p[5] == I3]
    pts = []
    tries = 0
    while len(pts) < n and blocks and tries < n * 40:
        tries += 1
        (k, p, s, ci, m, R, t, nm) = rng.choice(blocks)
        f = rng.choice(faces)
        if f == "top":
            q = (p[0] + rng.uniform(-0.45, 0.45) * s[0], p[1] + s[1] / 2, p[2] + rng.uniform(-0.45, 0.45) * s[2])
            nrm = (0, 1, 0)
        else:
            sd = rng.choice((-1, 1))
            q = (p[0] + sd * s[0] / 2, p[1] + rng.uniform(-0.4, 0.4) * s[1], p[2] + rng.uniform(-0.45, 0.45) * s[2])
            nrm = (sd, 0, 0)
        if zr and not (zr[0] <= q[2] <= zr[1]):
            continue
        if yr and not (yr[0] <= q[1] <= yr[1]):
            continue
        pts.append((q, nrm))
    return pts


def cracks(c, n, col=(255, 110, 20), col2=(255, 200, 60), names=("Body",), th=0.1, seg=4, step=0.55, faces=("top", "side")):
    """Fissures de lave lumineuses (lignes brisées en néon sur la caisse)."""
    for (q, nrm) in surface_points(c, n, names, faces):
        pts = [q]
        cur = list(q)
        for _ in range(seg):
            if nrm[1] == 1:
                cur = [cur[0] + c.rng.uniform(-step, step), cur[1], cur[2] + c.rng.uniform(-step, step)]
            else:
                cur = [cur[0], cur[1] + c.rng.uniform(-step * 0.7, step * 0.7), cur[2] + c.rng.uniform(-step, step)]
            pts.append(tuple(cur))
        off = (nrm[0] * 0.03, nrm[1] * 0.03, 0)
        for i in range(len(pts) - 1):
            a = tuple(pts[i][k] + off[k] for k in range(3))
            b = tuple(pts[i + 1][k] + off[k] for k in range(3))
            if math.dist(a, b) > 0.05:
                c.beam(a, b, th, col if i % 2 == 0 else col2, "N", name="Glow")


def sparkles(c, n, cols, d=(0.12, 0.22), names=("Body", "Roof", "Fender"), mat="N", faces=("top", "side")):
    for (q, nrm) in surface_points(c, n, names, faces):
        dd = c.rng.uniform(*d)
        c.ball((q[0] + nrm[0] * 0.02, q[1] + nrm[1] * 0.02, q[2]), dd, c.rng.choice(cols), mat, name="Glow")


def stripes(c, P, cols, widths, xoffs, y_extra=0.012):
    """Bandes longitudinales sur le capot, le toit et l'arrière (voiture de sport)."""
    belt, roof, tail = P["belt"], P["roof"], P["tail"]
    zf, zb = -P["L"] / 2, P["L"] / 2
    th = -math.degrees(P["hood_th"])
    for col, w, xo in zip(cols, widths, xoffs):
        for sx in ((xo, -xo) if xo else (0,)):
            z0, z1 = zf + 0.55, P["ws0"]
            L = math.dist((0, P["nose"], z0), (0, belt, z1))
            c.box((sx, (P["nose"] + belt) / 2 + y_extra + 0.03, (z0 + z1) / 2), (w, 0.04, L), col, R=rx(th), name="Stripe")
            c.box((sx, roof + 0.15, (P["ws1"] + P["rf1"]) / 2 + 0.05), (w, 0.03, P["rf1"] - P["ws1"] + 0.1), col, name="Stripe")
            c.box((sx, tail + 0.02, (P["rw1"] + zb) / 2), (w, 0.03, zb - P["rw1"] - 0.3), col, name="Stripe")


def _frame(zd, yd):
    """Rotation dont l'axe Z local suit zd et l'axe Y local suit yd (orthonormalisé)."""
    n = math.sqrt(sum(v * v for v in zd)) or 1
    z = [v / n for v in zd]
    d = sum(yd[i] * z[i] for i in range(3))
    y = [yd[i] - d * z[i] for i in range(3)]
    n = math.sqrt(sum(v * v for v in y)) or 1
    y = [v / n for v in y]
    x = [y[1] * z[2] - y[2] * z[1], y[2] * z[0] - y[0] * z[2], y[0] * z[1] - y[1] * z[0]]
    return tuple(tuple((x[i], y[i], z[i])[j] for j in range(3)) for i in range(3))


def angel_wings(c, root, span, rise, col, col2=None, n=6, mat="P", back=1.2, th=0.18, mirror=True):
    """Ailes d'ange : une arête (os de l'aile) en arc qui monte et s'écarte, et des rangées de plumes
    qui pendent vers l'arrière, les rémiges du bout plus longues. Côté droit, recopié à gauche."""
    col2 = col2 or tone(col, -0.08)
    put = c.mbox if mirror else c.box

    def arm(u):
        return (root[0] + span * u, root[1] + rise * math.sin(u * math.pi / 2), root[2] + back * 0.35 * u)

    # arête de l'aile
    seg = 6
    for i in range(seg):
        a, b = arm(i / seg), arm((i + 1) / seg)
        L = math.dist(a, b) + 0.12
        mid = tuple((a[k] + b[k]) / 2 for k in range(3))
        put(mid, (th * 1.6, th * 1.9, L), col, mat, R=_frame([b[k] - a[k] for k in range(3)], (0, 0, 1)), name="Wing")
    # plumes : deux rangées (grandes rémiges puis couvertures)
    nf = max(5, n * 2)
    for row, (lmul, wcol, off) in enumerate(((1.0, col, 0.0), (0.55, col2, 0.07))):
        for i in range(nf):
            u = 0.12 + 0.88 * i / (nf - 1)
            a = arm(u)
            ua, ub = arm(max(0, u - 0.05)), arm(min(1, u + 0.05))
            tang = [ub[k] - ua[k] for k in range(3)]
            dz = (0.18 * u, -0.75 + 0.45 * u, 1.0)
            n_ = math.sqrt(sum(v * v for v in dz))
            dz = tuple(v / n_ for v in dz)
            L = (0.9 + 2.6 * u ** 1.4) * lmul
            w = 0.5 + 0.2 * u
            R = _frame(dz, tang)
            # léger décalage le long de la normale pour que la 2e rangée recouvre la 1re
            nx = R[0][0], R[1][0], R[2][0]
            p = tuple(a[k] + dz[k] * L / 2 + nx[k] * off for k in range(3))
            put(p, (th, w, L), wcol if (i + row) % 2 == 0 else tone(wcol, -0.05), mat, R=R, name="Wing")


def halo(c, center, radius, col=GOLD, mat="N", n=18, th=0.16):
    ring(c, center, radius, n, th, col, mat, name="Halo")


def crown(c, x, y, z, s=1.0, gold=GOLD, gem=(255, 80, 140)):
    c.box((x, y + 0.2 * s, z), (1.6 * s, 0.4 * s, 1.6 * s), gold, "M", name="Crown")
    for i in range(4):
        a = i * 90
        for dx, dz in ((-0.55, -0.8), (0.55, -0.8)):
            p = (dx * s, 0, dz * s)
            pr = (p[0] * math.cos(math.radians(a)) - p[2] * math.sin(math.radians(a)), 0, p[0] * math.sin(math.radians(a)) + p[2] * math.cos(math.radians(a)))
            c.wedge((x + pr[0], y + 0.7 * s, z + pr[2]), (0.36 * s, 0.6 * s, 0.1 * s), gold, "M", R=ry(-a), name="Crown")
        pm = (0, 0, -0.82 * s)
        pr = (-pm[2] * math.sin(math.radians(a)), 0, pm[2] * math.cos(math.radians(a)))
        c.ball((x + pr[0], y + 0.25 * s, z + pr[2]), 0.28 * s, gem, "N", name="Crown")
    c.ball((x, y + 0.75 * s, z), 0.4 * s, gem, "N", name="Crown")




# ------------------------------------------------------------------ buggy des sables (arceaux)
def buggy(c, paint, cage=BLACK, rim=(70, 70, 76), L=10.4, W=5.8, r=1.5, ww=1.3, wing=True, lights=4,
          accent=None, dirt=None, seat=DARK, mat="P", glow=None, lightcol=HEAD, cagemat="P", rimglow=None,
          hood_col=None):
    zf, zb = -L / 2, L / 2
    axf, axr = zf + 1.9, zb - 1.8
    accent = accent or tone(paint, -0.25)
    # Châssis et plancher
    c.box((0, 1.25, 0), (W - 2.6, 0.35, L - 2.2), DARK, name="Frame")
    # Nez plongeant (capot avant) et pontons latéraux
    loft(c, [(zf + 0.3, 1.25, 1.75, W - 2.7), (zf + 1.4, 1.2, 2.35, W - 2.4), (-1.5, 1.2, 2.45, W - 2.4)], hood_col or paint, mat)
    c.box((0, 1.05, zf + 0.25), (W - 2.2, 0.55, 0.45), cage, cagemat, name="Bumper")
    c.mbox((W / 2 - 1.25, 1.75, 0.15), (0.75, 0.95, 3.2), paint, mat, name="Body")
    c.mwedge((W / 2 - 1.25, 1.75, -1.75), (0.75, 0.95, 0.9), paint, mat, R=ry(180), name="Body")
    # Capot moteur arrière
    loft(c, [(1.2, 1.25, 2.3, W - 2.5), (zb - 1.2, 1.25, 2.6, W - 2.4), (zb - 0.4, 1.35, 2.2, W - 2.6)], paint, mat)
    c.box((0, 2.7, zb - 1.8), (W - 3.4, 0.25, 1.4), accent, mat, name="Body")
    for k in range(4):
        c.box((0, 2.66, zb - 2.3 + k * 0.35), (W - 3.6, 0.06, 0.14), BLACK, name="Vent")
    # Sièges
    for sx in (-0.75, 0.75):
        c.box((sx, 1.75, 0.15), (1.1, 0.4, 1.1), seat, name="Seat")
        c.box((sx, 2.6, 0.75), (1.1, 1.5, 0.3), seat, R=rx(-12), name="Seat")
    c.box((0, 2.6, -1.0), (0.2, 0.2, 0.9), BLACK, R=rx(30), name="Wheel")
    c.cyl((0, 2.9, -0.85), 0.12, 0.9, BLACK, R=rot(ry(90), rz(30)) if False else rot(rx(-60), ry(90)), name="Wheel")
    # Arceaux tubulaires
    ys, yt = 1.4, 4.35
    hoops = [(-1.75, 1.35, 0.95), (0.75, 1.3, 1.05), (2.2, 1.2, 0.95)]
    for (z, xb, xt) in hoops:
        c.tube((xb, ys + 0.5, z), (xt, yt, z - 0.15), 0.22, cage, cagemat, name="Cage", mirror=True)
        c.tube((xt, yt, z - 0.15), (-xt, yt, z - 0.15), 0.22, cage, cagemat, name="Cage")
    c.tube((1.0, yt, -1.9), (1.0, yt, 2.05), 0.22, cage, cagemat, name="Cage", mirror=True)
    c.tube((1.35, ys + 0.5, -1.75), (1.5, 1.6, zf + 0.6), 0.2, cage, cagemat, name="Cage", mirror=True)
    c.tube((1.0, yt, 2.05), (1.25, 2.4, zb - 0.6), 0.2, cage, cagemat, name="Cage", mirror=True)
    c.tube((1.05, yt, 0.6), (-1.05, ys + 0.6, 0.75), 0.18, cage, cagemat, name="Cage")
    # Rampe de phares sur l'arceau avant
    if lights:
        light_bar(c, -1.95, yt + 0.15, 2.4, lights, BLACK, lightcol, 0.45)
    c.mbox((W / 2 - 1.55, 1.95, zf + 0.75), (0.5, 0.35, 0.12), lightcol, "N", name="HeadLight")
    # Suspensions : bras, amortisseurs rouges
    for z in (axf, axr):
        c.beam((W / 2 - 0.9, r, z), (1.0, 1.3, z - 0.3), 0.18, DARK, name="Arm", mirror=True)
        c.beam((W / 2 - 0.9, r + 0.1, z), (1.1, 2.0, z + 0.2), 0.32, (220, 50, 40), name="Shock", mirror=True)
    # Roues tout-terrain
    wx = W / 2 - ww / 2 + 0.05
    for z in (axf, axr):
        for sx in (-wx, wx):
            wheel(c, sx, z, r, ww, rim, "P", 6, "offroad", glow=rimglow)
    # Aileron arrière
    if wing:
        wing_gt(c, zb - 0.5, 3.6, W - 1.6, 1.0, paint, cage, accent, tilt=10, mat=mat)
    exhaust(c, 0.6, 2.1, zb - 0.05, 0.36, 2, 0.5)
    if dirt:
        for (q, nrm) in surface_points(c, 14, ("Body",), ("top", "side")):
            c.box((q[0] + nrm[0] * 0.015, q[1] + nrm[1] * 0.015, q[2]), (0.05 if nrm[0] else c.rng.uniform(0.4, 0.9), c.rng.uniform(0.3, 0.6) if nrm[0] else 0.05, c.rng.uniform(0.4, 1.0)), dirt, name="Dirt")
    return dict(L=L, W=W, r=r, axf=axf, axr=axr)


# ------------------------------------------------------------------ pick-up tout-terrain
def pickup(c, paint, L=13.4, W=6.0, r=1.55, ww=1.3, rim=(60, 62, 70), flare=BLACK, bumper=BLACK, roof_bar=True,
           bed="spare", hooks=(220, 40, 40), mat="P", lightcol=HEAD, glass=GLASS, cabin_long=False, rimglow=None,
           snorkel=False, bullbar=False, rack=False):
    zf, zb = -L / 2, L / 2
    axf, axr = zf + 2.6, zb - 2.6
    ride, belt, roof = 1.75, 3.75, 5.55
    ws0, ws1, rf1, rb = -1.7, -0.55, (1.9 if cabin_long else 1.1), (2.1 if cabin_long else 1.3)
    loft(c, [(zf + 0.3, ride + 0.2, belt - 0.45, W - 0.4), (zf + 0.9, ride, belt - 0.25, W), (ws0, ride, belt, W), (rb, ride, belt, W)], paint, mat)
    # Benne
    bz0, bz1 = rb + 0.1, zb - 0.25
    c.box((0, ride + 0.55, (bz0 + bz1) / 2), (W, 1.1, bz1 - bz0), paint, mat, name="Body")
    c.mbox((W / 2 - 0.15, belt - 0.45, (bz0 + bz1) / 2), (0.3, 0.9, bz1 - bz0), paint, mat, name="Body")
    c.box((0, belt - 0.45, bz1 - 0.15), (W, 0.9, 0.3), paint, mat, name="Body")
    c.box((0, ride + 1.12, (bz0 + bz1) / 2 + 0.1), (W - 0.6, 0.04, bz1 - bz0 - 0.4), BLACK, name="Bed")
    c.mbox((W / 2 - 0.12, belt + 0.03, (bz0 + bz1) / 2), (0.36, 0.08, bz1 - bz0), BLACK, name="Rail")
    # Cabine vitrée
    cw = W - 0.5
    loft(c, [(ws0, belt, belt, cw), (ws1, belt, roof, cw - 0.2), (rf1, belt, roof, cw - 0.2), (rb, belt, belt + 1.4, cw)], glass, "G", t=0.15, name="Glass")
    c.box((0, roof + 0.08, (ws1 + rf1) / 2), (cw - 0.1, 0.16, rf1 - ws1 + 0.15), paint, mat, name="Roof")
    c.box((0, (belt + roof) / 2, rb - 0.05), (cw, roof - belt - 0.2, 0.25), paint, mat, name="Body")
    c.beam((cw / 2, belt, ws0 + 0.05), (cw / 2 - 0.1, roof, ws1), 0.3, paint, mat, name="Pillar", mirror=True)
    c.mbox((cw / 2 - 0.05, (belt + roof) / 2, (ws1 + rf1) / 2 + 0.15), (0.12, roof - belt, 0.3), paint, mat, name="Pillar")
    c.mbox((cw / 2 - 0.05, (belt + roof) / 2, rf1 - 0.05), (0.12, roof - belt, 0.35), paint, mat, name="Pillar")
    # Calandre à barres, phares, pare-chocs, crochets
    c.box((0, belt - 0.95, zf + 0.28), (W - 2.2, 1.2, 0.12), BLACK, name="Grille")
    for k in range(3):
        c.box((0, belt - 1.35 + k * 0.4, zf + 0.21), (W - 2.4, 0.12, 0.06), DARK, name="Grille")
    c.mbox((W / 2 - 0.65, belt - 0.75, zf + 0.25), (0.95, 0.5, 0.14), BLACK, name="HeadLight")
    c.mbox((W / 2 - 0.65, belt - 0.75, zf + 0.17), (0.75, 0.32, 0.06), lightcol, "N", name="HeadLight")
    c.box((0, ride - 0.05, zf + 0.05), (W + 0.2, 0.9, 0.7), bumper, name="Bumper")
    c.box((0, ride - 0.05, zf - 0.3), (1.4, 0.6, 0.3), DARK, name="Winch")
    c.mbox((W / 2 - 1.0, ride - 0.2, zf - 0.38), (0.3, 0.45, 0.35), hooks, name="Hook")
    c.mbox((W / 2 - 0.3, ride + 0.05, zf - 0.33), (0.5, 0.22, 0.1), AMBER, "N", name="Light")
    if bullbar:
        c.tube((W / 2 - 0.6, ride - 0.2, zf - 0.5), (W / 2 - 0.6, belt - 0.2, zf - 0.5), 0.26, bumper, name="Bar", mirror=True)
        c.tube((W / 2 - 0.6, belt - 0.2, zf - 0.5), (-(W / 2 - 0.6), belt - 0.2, zf - 0.5), 0.26, bumper, name="Bar")
        c.tube((W / 2 - 0.6, belt - 0.9, zf - 0.5), (-(W / 2 - 0.6), belt - 0.9, zf - 0.5), 0.22, bumper, name="Bar")
    c.box((0, ride + 0.25, zb + 0.05), (W + 0.1, 0.6, 0.4), bumper, name="Bumper")
    c.mbox((W / 2 - 0.2, belt - 0.5, zb + 0.02), (0.3, 0.9, 0.1), TAIL, "N", name="TailLight")
    # Élargisseurs d'ailes, marchepieds, rétros
    for z in (axf, axr):
        c.mbox((W / 2 + 0.12, 2 * r + 0.1, z), (0.36, 0.35, 2 * r + 0.9), flare, name="Flare")
        c.mbox((W / 2 + 0.12, 2 * r - 0.3, z - r - 0.35), (0.36, 0.8, 0.3), flare, name="Flare")
        c.mbox((W / 2 + 0.12, 2 * r - 0.3, z + r + 0.35), (0.36, 0.8, 0.3), flare, name="Flare")
        c.mbox((W / 2 + 0.01, r + 0.3, z), (0.06, 2 * r - 0.2, 2 * r + 0.4), BLACK, name="Arch")
    c.mbox((W / 2 + 0.15, ride - 0.35, (axf + axr) / 2 - 0.6), (0.4, 0.16, 3.0), DARK, name="Step")
    c.mbox((cw / 2 + 0.55, belt + 0.5, ws0 + 0.3), (0.55, 0.6, 0.2), BLACK, name="Mirror")
    # Roues tout-terrain
    wx = W / 2 - ww / 2 + 0.35
    for z in (axf, axr):
        for sx in (-wx, wx):
            wheel(c, sx, z, r, ww, rim, "P", 6, "offroad", glow=rimglow)
    if roof_bar:
        light_bar(c, ws1 + 0.2, roof + 0.25, cw - 0.6, 4, BLACK, lightcol, 0.45)
    if rack:
        c.box((0, roof + 0.35, (ws1 + rf1) / 2 + 0.2), (cw - 0.3, 0.12, rf1 - ws1), BLACK, name="Rack")
    if snorkel:
        c.box((W / 2 + 0.1, belt + 0.6, ws0 - 0.2), (0.3, 2.6, 0.3), BLACK, name="Snorkel")
    if bed == "spare":
        wheel(c, 0, (bz0 + bz1) / 2 + 0.6, 1.25, 0.9, rim, "P", 6, "offroad", y=ride + 1.4)
    return dict(L=L, W=W, r=r, axf=axf, axr=axr, belt=belt, roof=roof, ride=ride, zf=zf, zb=zb, ws0=ws0, rb=rb)


# ================================================================== ZONE 1 : DÉSERT / CANYON
def dune_hopper():
    c = Car("dune_hopper", "Dune Hopper", "Common", 1, 50, 1.0)
    buggy(c, (226, 182, 74), cage=(40, 40, 44), rim=(92, 84, 70), dirt=(150, 112, 70), lights=4)
    # Bandes sombres de la carrosserie (comme la fiche)
    c.box((0, 2.36, -2.3), (1.0, 0.04, 2.2), (60, 52, 40), name="Stripe")
    return c


def canyon_runner():
    c = Car("canyon_runner", "Canyon Runner", "Common", 1, 50, 1.15)
    P = pickup(c, (232, 116, 40), rim=(56, 58, 64), bed="spare")
    # Bossage du capot et ouïes
    c.box((0, P["belt"] - 0.15, P["zf"] + 1.9), (2.2, 0.3, 2.6), (232, 116, 40), name="Body")
    for k in (-1, 1):
        c.box((k * 0.65, P["belt"] + 0.02, P["zf"] + 1.6), (0.5, 0.06, 0.9), BLACK, name="Vent")
    return c


def red_rock_v8():
    c = Car("red_rock_v8", "Red Rock V8", "Rare", 1, 100, 1.0)
    red = (178, 30, 34)
    P = sports(c, paint=red, L=12.8, W=5.7, r=1.1, wr=1.25, ww=1.15, axf=-4.0, axr=3.8, ride=0.5, nose=1.95,
               belt=2.25, roof=3.35, ws0=-0.55, ws1=0.55, rf1=1.9, rw1=3.7, tail=2.2, cab=0.76,
               wing="duck", rim=(120, 124, 132), spokes=5, lip=CHROME, head="round", taillight="bar",
               exhaust="none", side_intake=False, splitter=False, front_intakes=False, fenders=False, diffuser=False,
               trim=CHROME)
    stripes(c, P, [WHITE, WHITE], [0.42, 0.42], [0.42, 0.0001])
    # Calandre chromée, pare-chocs chromés
    zf, zb = -6.4, 6.4
    c.box((0, 1.25, zf - 0.02), (4.0, 0.75, 0.1), BLACK, name="Grille")
    for k in range(4):
        c.box((0, 0.98 + k * 0.18, zf - 0.06), (3.8, 0.05, 0.05), CHROME, "M", name="Grille")
    c.box((0, 0.75, zf - 0.12), (5.9, 0.32, 0.36), CHROME, "M", name="Bumper")
    c.box((0, 0.8, zb + 0.1), (5.9, 0.32, 0.3), CHROME, "M", name="Bumper")
    # Compresseur chromé qui sort du capot
    hy = P["hood_y"](-3.0)
    c.box((0, hy + 0.35, -3.0), (1.6, 0.7, 1.8), (200, 204, 212), "M", name="Blower")
    for k in range(6):
        c.box((0, hy + 0.35, -3.75 + k * 0.3), (1.7, 0.6, 0.08), CHROME, "M", name="Blower")
    c.box((0, hy + 1.0, -3.1), (1.3, 0.5, 1.0), (60, 62, 70), name="Blower")
    for sx in (-0.35, 0.35):
        c.box((sx, hy + 1.45, -3.2), (0.5, 0.4, 0.7), CHROME, "M", name="Blower")
        c.box((sx, hy + 1.67, -3.2), (0.4, 0.05, 0.6), BLACK, name="Blower")
    # Échappements latéraux chromés
    for sd in (-1, 1):
        c.cyl((sd * 3.0, 0.75, 0.0), 4.4, 0.42, CHROME, "M", R=ry(90), name="Exhaust")
        for k in range(4):
            c.tube((sd * 2.85, 1.2 - k * 0.0, -2.2 + k * 0.35), (sd * 3.0, 0.8, -1.6 + k * 0.35), 0.2, CHROME, "M", name="Exhaust")
    return c


# ================================================================== ZONE 2 : HIVER / NEIGE
def frost_rally():
    c = Car("frost_rally", "Frost Rally", "Common", 2, 50, 1.2)
    P = sports(c, paint=(246, 248, 252), L=10.8, W=5.5, r=1.05, ww=1.1, axf=-3.5, axr=3.35, ride=0.6, nose=1.6,
               belt=2.3, roof=3.95, ws0=-1.9, ws1=-0.55, rf1=2.75, rw1=4.25, tail=2.7, cab=0.84,
               wing="none", rim=WHITE, spokes=6, head="slit", taillight="twin", exhaust="twin",
               side_intake=False, roofscoop=True, fenders=True, trim=BLACK, lower=(30, 140, 210))
    blue, cyan = (30, 140, 210), (60, 200, 235)
    # Livrée : vagues bleues sur les flancs et le capot
    for sd in (-1, 1):
        for k, (z0, z1, y0, y1, col) in enumerate(((-2.4, 1.4, 0.95, 1.8, blue), (-0.4, 2.8, 1.4, 2.15, cyan), (1.2, 4.0, 1.0, 1.6, blue))):
            c.beam((sd * 2.78, y0, z0), (sd * 2.78, y1, z1), 0.06, col, name="Livery", th2=0.45)
    c.box((0, P["hood_y"](-3.0) + 0.04, -3.0), (2.4, 0.04, 2.0), cyan, R=rx(-math.degrees(P["hood_th"])), name="Livery")
    # Rampe de 4 phares ronds à l'avant
    for k in range(4):
        x = -1.65 + k * 1.1
        c.cyl((x, 1.45, -5.6), 0.3, 0.8, BLACK, R=ry(90), name="Pod")
        c.cyl((x, 1.45, -5.77), 0.06, 0.62, HEAD, "N", R=ry(90), name="Pod")
    c.box((0, 1.1, -5.55), (4.6, 0.14, 0.2), BLACK, name="Pod")
    # Aileron de toit, bavettes rouges
    c.box((0, 4.05, 2.95), (4.4, 0.18, 1.0), WHITE, R=rx(14), name="Wing")
    c.mbox((2.2, 3.95, 3.0), (0.12, 0.5, 1.1), BLACK, name="Wing")
    for z in (-3.5 + 1.3, 3.35 + 1.3):
        c.mbox((2.35, 0.55, z), (1.1, 0.9, 0.08), (220, 40, 40), name="Mudflap")
    return c


def glacier_drift():
    c = Car("glacier_drift", "Glacier Drift", "Rare", 2, 100, 1.0)
    ice = (150, 205, 235)
    P = sports(c, paint=ice, L=11.6, W=5.3, ws0=-1.2, ws1=0.5, rf1=1.9, rw1=3.5, roof=3.1, nose=1.15,
               wing="swan", wingcol=BLACK, rim=BLACK, lip=(60, 220, 240), head="slit", side_intake=False,
               exhaust="twin", hood_vents=True)
    # Givre : plaques blanches translucides et éclats de glace
    for (q, nrm) in surface_points(c, 22, ("Body", "Roof"), ("top", "side")):
        s = c.rng.uniform(0.4, 1.0)
        c.box((q[0] + nrm[0] * 0.015, q[1] + nrm[1] * 0.015, q[2]), (0.04 if nrm[0] else s, s * 0.6 if nrm[0] else 0.04, s), (236, 248, 255), name="Frost")
    sparkles(c, 10, [(220, 250, 255)], (0.1, 0.18))
    return c


def snowplow_titan():
    c = Car("snowplow_titan", "Snowplow Titan", "Epic", 2, 100, 1.0)
    blue, yellow = (40, 74, 150), (250, 196, 40)
    L, W = 15.5, 6.2
    zf, zb = -L / 2, L / 2
    ride = 1.9
    # Cabine avancée
    loft(c, [(zf + 1.2, ride, 4.2, W - 0.4), (zf + 1.6, ride, 4.4, W), (zf + 3.2, ride, 4.4, W)], blue)
    c.box((0, ride + 0.4, zf + 1.6), (W + 0.1, 0.8, 1.0), yellow, name="Trim")
    loft(c, [(zf + 2.0, 4.4, 4.4, W - 0.4), (zf + 2.4, 4.4, 6.6, W - 0.4), (zf + 4.4, 4.4, 6.6, W - 0.4), (zf + 4.6, 4.4, 6.6, W - 0.4)], GLASS, "G", t=0.15, name="Glass")
    c.box((0, 6.75, zf + 3.4), (W - 0.2, 0.3, 2.6), blue, name="Roof")
    c.box((0, 5.5, zf + 4.55), (W - 0.2, 2.2, 0.3), blue, name="Body")
    c.box((0, 4.3, zf + 3.6), (W, 4.4 - ride + 0.1, 1.6), blue, name="Body")
    c.beam((W / 2 - 0.25, 4.4, zf + 2.0), (W / 2 - 0.3, 6.65, zf + 2.4), 0.3, blue, name="Pillar", mirror=True)
    c.mbox((W / 2 - 0.25, 5.5, zf + 3.4), (0.2, 2.2, 0.25), blue, name="Pillar")
    # Calandre, phares, gyrophares orange
    c.box((0, 3.25, zf + 1.15), (3.0, 1.5, 0.12), DARK, name="Grille")
    for k in range(4):
        c.box((0, 2.7 + k * 0.38, zf + 1.08), (2.8, 0.12, 0.06), CHROME, "M", name="Grille")
    c.mbox((2.25, 3.0, zf + 1.12), (0.9, 0.6, 0.1), HEAD, "N", name="HeadLight")
    for sx in (-2.3, 2.3):
        c.box((sx, 7.05, zf + 2.4), (0.6, 0.3, 0.6), DARK, name="Beacon")
        c.box((sx, 7.4, zf + 2.4), (0.5, 0.45, 0.5), AMBER, "N", name="Beacon")
    c.box((0, 7.0, zf + 2.4), (3.8, 0.16, 0.3), DARK, name="Beacon")
    c.mbox((W / 2 + 0.55, 5.1, zf + 2.2), (0.3, 1.0, 0.6), BLACK, name="Mirror")
    # Benne basculante bleue à bande jaune
    bz0, bz1 = zf + 4.9, zb - 0.3
    c.box((0, ride + 0.3, (bz0 + bz1) / 2 - 0.4), (W - 1.0, 0.6, bz1 - bz0 + 3.5), DARK, name="Frame")
    c.box((0, 4.2, (bz0 + bz1) / 2), (W, 3.4, bz1 - bz0), blue, name="Bed")
    c.box((0, 5.95, (bz0 + bz1) / 2), (W + 0.12, 0.3, bz1 - bz0 + 0.1), yellow, name="Bed")
    c.box((0, 4.6, (bz0 + bz1) / 2), (W + 0.06, 0.5, bz1 - bz0), yellow, name="Bed")
    for k in range(5):
        c.mbox((W / 2 + 0.05, 4.2, bz0 + 0.6 + k * (bz1 - bz0 - 1.2) / 4), (0.12, 3.2, 0.25), tone(blue, -0.2), name="Rib")
    c.box((0, 6.3, bz0 + 0.4), (W - 0.4, 0.7, 1.4), blue, name="Bed")
    c.mbox((W / 2 - 0.3, 3.3, zb - 0.25), (0.4, 0.6, 0.1), TAIL, "N", name="TailLight")
    # Lame de déneigement jaune (inclinée) et ses vérins
    for k in range(5):
        y = 0.55 + k * 0.62
        c.box((0, y, zf - 1.35 - (2 - abs(k - 2)) * 0.12), (W + 2.4, 0.62, 0.3), yellow, R=rx(-8), name="Plow")
    c.box((0, 0.3, zf - 1.15), (W + 2.4, 0.25, 0.6), (60, 62, 70), "M", name="Plow")
    for k in range(-2, 3):
        c.box((k * 1.6, 1.8, zf - 1.05), (0.22, 3.0, 0.3), tone(yellow, -0.25), name="Plow")
    for sd in (-1, 1):
        c.beam((sd * 1.2, 1.6, zf - 1.0), (sd * 1.2, 1.4, zf + 0.6), 0.35, (60, 62, 70), "M", name="Ram")
        c.mbox((W / 2 + 1.25, 3.4, zf - 1.3), (0.2, 0.4, 0.2), (40, 40, 44), name="Marker")
    # Roues (essieu avant simple, arrière jumelé) avec chaînes à neige
    r = 1.55
    for z in (zf + 2.6, zb - 3.4, zb - 1.0):
        for sx in (-(W / 2 - 0.4), W / 2 - 0.4):
            wheel(c, sx, z, r, 1.3, (220, 222, 228), "M", 8, "offroad")
            for k in range(6):
                a = 60 * k
                c.box((sx + (0.66 if sx > 0 else -0.66), r + (r - 0.05) * math.cos(math.radians(a)), z + (r - 0.05) * math.sin(math.radians(a))), (0.08, 0.14, 0.9), (190, 190, 196), "M", R=rx(a), name="Chain")
    return c



# ------------------------------------------------------------------ monoplace (F1) et dragster
def formula(c, paint, accent, rim=(40, 40, 44), mat="P", crystal=None, glow=None):
    """Monoplace : nez, aileron avant, coque, pontons, capot moteur, aileron arrière, roues nues."""
    L = 13.0
    zf, zb = -L / 2, L / 2
    # nez et coque
    loft(c, [(zf + 0.6, 0.55, 0.95, 0.7), (zf + 3.0, 0.45, 1.35, 1.2), (-1.8, 0.4, 1.75, 2.0), (1.6, 0.4, 1.85, 2.1), (zb - 1.4, 0.45, 1.35, 1.2), (zb - 0.4, 0.5, 1.0, 0.8)], paint, mat)
    # aileron avant : plans et dérives
    c.box((0, 0.35, zf + 0.6), (6.0, 0.14, 1.2), accent, mat, name="Wing")
    c.box((0, 0.6, zf + 0.95), (5.6, 0.12, 0.7), paint, mat, R=rx(-12), name="Wing")
    c.mbox((3.0, 0.65, zf + 0.6), (0.12, 0.8, 1.6), accent, mat, name="Wing")
    # pontons
    loft(c, [(-1.1, 0.4, 0.9, 1.4), (-0.6, 0.4, 1.45, 1.5), (2.8, 0.4, 1.25, 1.3), (zb - 1.6, 0.45, 0.9, 0.8)], paint, mat, x=1.55, mirror=True)
    c.mbox((1.55, 1.0, -1.12), (1.1, 0.6, 0.08), BLACK, name="Intake")
    # capot moteur et prise d'air au-dessus du pilote
    loft(c, [(0.2, 1.8, 1.8, 1.2), (0.6, 1.8, 2.9, 1.2), (1.6, 1.8, 2.7, 1.1), (zb - 1.5, 1.3, 1.6, 0.6)], paint, mat)
    c.box((0, 2.55, 0.42), (0.7, 0.5, 0.1), BLACK, name="Intake")
    c.box((0, 2.35, 2.4), (0.12, 0.9, 3.0), accent, mat, name="Fin")
    # cockpit, pilote, arceau de sécurité
    c.box((0, 1.82, -0.8), (1.3, 0.1, 1.8), BLACK, name="Cockpit")
    c.ball((0, 2.25, -0.4), 0.9, WHITE, name="Driver")
    c.box((0, 2.25, -0.83), (0.62, 0.28, 0.08), (30, 30, 40), "G", name="Visor")
    ring(c, (0, 2.35, -0.7), 0.75, 7, 0.16, BLACK, "P", R=rx(90), arc=180, start=0, name="Halo")
    c.beam((0, 1.8, -1.9), (0, 2.75, -0.75), 0.16, BLACK, name="Halo")
    # aileron arrière
    c.box((0, 2.8, zb - 0.4), (3.8, 0.18, 1.0), accent, mat, R=rx(10), name="Wing")
    c.box((0, 2.35, zb - 0.45), (3.8, 0.14, 0.7), paint, mat, R=rx(18), name="Wing")
    c.mbox((1.95, 2.3, zb - 0.4), (0.12, 1.5, 1.4), paint, mat, name="Wing")
    c.box((0, 1.9, zb - 0.6), (0.2, 1.1, 0.5), BLACK, name="Wing")
    # roues nues et triangles de suspension
    for (z, r, w, x) in ((zf + 2.2, 1.0, 1.1, 2.55), (zb - 2.0, 1.15, 1.45, 2.4)):
        for sx in (-x, x):
            wheel(c, sx, z, r, w, rim, "P", 6, "sport", glow=glow)
            c.beam((sx * 0.75, r + 0.15, z), (sx * 0.2, 1.0, z - 0.4), 0.12, BLACK, name="Arm")
            c.beam((sx * 0.75, r - 0.15, z), (sx * 0.2, 0.7, z + 0.4), 0.12, BLACK, name="Arm")
    c.box((0, 0.95, zb - 0.1), (0.4, 0.2, 0.1), TAIL, "N", name="TailLight")
    if crystal:
        for (q, nrm) in surface_points(c, 16, ("Body",), ("top", "side")):
            s = c.rng.uniform(0.3, 0.6)
            c.box((q[0] + nrm[0] * 0.05, q[1] + nrm[1] * 0.05, q[2]), (s, s, s), crystal, "G", R=rot(rx(45), ry(45)), t=0.2, name="Crystal")


def dragster(c, paint, accent, flame=(255, 150, 30)):
    L = 16.5
    zf, zb = -L / 2, L / 2
    loft(c, [(zf, 0.5, 0.75, 0.5), (zf + 0.5, 0.45, 0.95, 0.9), (-2.4, 0.5, 1.4, 1.5), (0.0, 0.5, 1.7, 2.0), (2.0, 0.5, 1.6, 2.0)], paint, name="Body")
    c.box((0, 0.6, zf + 0.6), (3.0, 0.1, 0.7), accent, R=rx(-6), name="Wing")
    c.mbox((1.5, 0.75, zf + 0.6), (0.1, 0.5, 0.9), accent, name="Wing")
    # petites roues avant
    for sx in (-1.45, 1.45):
        wheel(c, sx, zf + 1.5, 0.62, 0.38, CHROME, "M", 8, "sport")
        c.beam((sx * 0.85, 0.62, zf + 1.5), (0.2, 0.6, zf + 1.6), 0.12, BLACK, name="Arm")
    # cockpit et pilote
    c.box((0, 1.7, -0.4), (1.3, 0.1, 1.5), BLACK, name="Cockpit")
    c.ball((0, 2.15, 0.1), 0.85, (40, 40, 44), name="Driver")
    c.box((0, 2.15, -0.32), (0.6, 0.26, 0.08), (255, 140, 30), "N", name="Visor")
    c.beam((0.7, 1.6, 0.5), (0.5, 2.9, 0.6), 0.16, BLACK, name="Cage", mirror=True)
    c.beam((0.5, 2.9, 0.6), (-0.5, 2.9, 0.6), 0.16, BLACK, name="Cage")
    # moteur à nu, compresseur, collecteurs qui crachent des flammes
    c.box((0, 1.9, 2.9), (1.9, 1.5, 2.2), (60, 62, 70), "M", name="Engine")
    c.box((0, 2.95, 2.9), (1.3, 0.6, 1.6), CHROME, "M", name="Blower")
    c.box((0, 3.5, 2.8), (1.0, 0.5, 1.0), BLACK, name="Blower")
    for k in range(4):
        for sd in (-1, 1):
            z = 2.1 + k * 0.55
            c.tube((sd * 0.9, 2.0, z), (sd * 1.45, 2.9, z), 0.2, CHROME, "M", name="Header")
            c.beam((sd * 1.45, 2.9, z), (sd * 1.65, 3.8 + (k % 2) * 0.4, z), 0.24, flame, "N", name="Flame")
            c.beam((sd * 1.6, 3.6, z), (sd * 1.8, 4.5 + (k % 2) * 0.3, z), 0.14, (255, 230, 120), "N", name="Flame")
    # énormes pneus arrière
    for sx in (-2.55, 2.55):
        wheel(c, sx, zb - 3.4, 1.75, 1.9, (40, 40, 44), "P", 6, "sport", lip=CHROME)
    c.box((0, 1.3, zb - 3.4), (3.4, 0.5, 0.5), DARK, name="Axle")
    # aileron arrière haut sur montants, barres anti-cabrage
    c.box((0, 4.9, zb - 1.0), (4.6, 0.2, 1.5), paint, R=rx(12), name="Wing")
    c.mbox((2.3, 4.7, zb - 1.0), (0.14, 1.2, 1.8), accent, name="Wing")
    c.beam((1.2, 1.6, zb - 2.0), (1.4, 4.6, zb - 1.0), 0.18, BLACK, name="Strut", mirror=True)
    c.beam((0.8, 0.5, zb - 1.4), (0.5, 0.4, zb + 0.6), 0.14, CHROME, "M", name="Wheelie", mirror=True)
    for sx in (-0.5, 0.5):
        c.cyl((sx, 0.3, zb + 0.6), 0.2, 0.6, BLACK, name="Wheelie")
    # flammes peintes sur le nez
    for sd in (-1, 1):
        for k in range(5):
            z0 = zf + 1.4 + k * 0.7
            c.beam((sd * 0.48, 0.8, z0), (sd * 0.62, 1.15 + 0.1 * (k % 2), z0 + 1.6), 0.04, flame if k % 2 == 0 else (255, 220, 80), name="Paint", th2=0.22)


# ------------------------------------------------------------------ SUV carré (expédition, pierre)
def suv(c, paint, L=12.6, W=6.0, r=1.5, ww=1.3, rim=(60, 62, 70), mat="P", flare=BLACK, bumper=BLACK,
        glass=GLASS, roof=5.4, belt=3.5, ride=1.6, rimstyle="offroad", tyre=TYRE, lightcol=HEAD, pillar=None):
    zf, zb = -L / 2, L / 2
    axf, axr = zf + 2.4, zb - 2.3
    ws0, ws1, rf1 = -2.0, -1.25, zb - 0.8
    pillar = pillar or paint
    loft(c, [(zf + 0.2, ride + 0.2, belt - 0.3, W - 0.3), (zf + 0.6, ride, belt - 0.15, W), (ws0, ride, belt, W), (zb, ride, belt, W)], paint, mat)
    cw = W - 0.3
    loft(c, [(ws0, belt, belt, cw), (ws1, belt, roof, cw), (rf1, belt, roof, cw), (zb - 0.3, belt, roof, cw)], glass, "G", t=0.15, name="Glass")
    c.box((0, roof + 0.1, (ws1 + zb) / 2 - 0.1), (cw + 0.05, 0.2, zb - ws1 - 0.2), pillar, mat, name="Roof")
    c.beam((cw / 2, belt, ws0 + 0.05), (cw / 2, roof, ws1), 0.32, pillar, mat, name="Pillar", mirror=True)
    for z in (0.3, 2.6, zb - 0.35):
        c.mbox((cw / 2 + 0.01, (belt + roof) / 2, z), (0.12, roof - belt, 0.4), pillar, mat, name="Pillar")
    c.box((0, (belt + roof) / 2, zb - 0.2), (cw - 1.6, roof - belt, 0.1), pillar, mat, name="Pillar")
    # face avant : calandre, phares ronds, pare-chocs
    c.box((0, belt - 0.95, zf + 0.15), (W - 2.6, 1.2, 0.1), BLACK, name="Grille")
    for k in range(5):
        c.box((-1.2 + k * 0.6, belt - 0.95, zf + 0.09), (0.14, 1.1, 0.05), tone(paint, -0.25), mat, name="Grille")
    c.mcyl((W / 2 - 0.85, belt - 0.85, zf + 0.12), 0.14, 0.95, lightcol, "N", R=ry(90), name="HeadLight")
    c.mcyl((W / 2 - 0.85, belt - 0.85, zf + 0.17), 0.12, 1.15, BLACK, R=ry(90), name="HeadLight")
    c.box((0, ride - 0.05, zf), (W + 0.3, 0.8, 0.6), bumper, name="Bumper")
    c.box((0, ride + 0.2, zb + 0.05), (W + 0.2, 0.6, 0.4), bumper, name="Bumper")
    c.mbox((W / 2 - 0.4, belt - 0.4, zb + 0.02), (0.4, 1.0, 0.08), TAIL, "N", name="TailLight")
    for z in (axf, axr):
        c.mbox((W / 2 + 0.1, 2 * r + 0.05, z), (0.3, 0.35, 2 * r + 0.8), flare, name="Flare")
        c.mbox((W / 2 + 0.01, r + 0.3, z), (0.06, 2 * r - 0.2, 2 * r + 0.4), BLACK, name="Arch")
    c.mbox((cw / 2 + 0.55, belt + 0.4, ws0 + 0.3), (0.55, 0.55, 0.2), BLACK, name="Mirror")
    wx = W / 2 - ww / 2 + 0.3
    for z in (axf, axr):
        for sx in (-wx, wx):
            wheel(c, sx, z, r, ww, rim, "P", 6, rimstyle, tyre=tyre)
    return dict(L=L, W=W, r=r, zf=zf, zb=zb, belt=belt, roof=roof, ride=ride, axf=axf, axr=axr, ws0=ws0, ws1=ws1, cw=cw)


# ================================================================== ZONE 3 : VOLCAN / MAGMA
LAVA, LAVA2 = (255, 110, 20), (255, 196, 60)
CHAR = (38, 36, 40)


def cinder_buggy():
    c = Car("cinder_buggy", "Cinder Buggy", "Rare", 3, 100, 1.0)
    buggy(c, CHAR, cage=(28, 28, 30), rim=(255, 120, 30), lights=4, lightcol=AMBER, wing=False, rimglow=LAVA)
    cracks(c, 16, LAVA, LAVA2)
    # deux échappements verticaux qui crachent des flammes
    for sd in (-1, 1):
        c.cyl((sd * 0.9, 3.4, 3.6), 2.2, 0.42, (70, 70, 76), "M", R=rz(90), name="Exhaust")
        c.beam((sd * 0.9, 4.5, 3.6), (sd * 0.95, 5.5, 3.8), 0.36, LAVA, "N", name="Flame")
        c.beam((sd * 0.95, 5.3, 3.75), (sd * 1.0, 6.0, 3.9), 0.22, LAVA2, "N", name="Flame")
    return c


def magma_interceptor():
    c = Car("magma_interceptor", "Magma Interceptor", "Epic", 3, 50, 1.0)
    P = sports(c, paint=(36, 34, 38), L=13.2, W=5.8, r=1.15, ww=1.15, axf=-4.3, axr=4.1, ride=0.5, nose=1.8,
               belt=2.35, roof=3.55, ws0=-1.25, ws1=0.0, rf1=2.5, rw1=4.0, tail=2.4, cab=0.8, wing="duck",
               rim=(40, 40, 44), lip=LAVA, rimglow=LAVA, head="wide", headcol=(255, 200, 120), taillight="bar",
               exhaust="twin", side_intake=False, scoop=True, fenders=False)
    c.mbox((P["cw"] / 2 + 0.02, 2.95, 1.25), (0.06, 1.2, 0.25), (36, 34, 38), name="Pillar")
    cracks(c, 22, LAVA, LAVA2)
    c.box((0, 1.15, -6.62), (4.2, 0.55, 0.08), LAVA, "N", name="Glow")
    return c


def basalt_bruiser():
    c = Car("basalt_bruiser", "Basalt Bruiser", "Epic", 3, 50, 1.15)
    pickup(c, CHAR, rim=(40, 40, 44), flare=(28, 28, 30), bumper=(28, 28, 30), hooks=LAVA, lightcol=(255, 210, 150),
           bed="none", cabin_long=True, rimglow=LAVA, bullbar=True, rack=True)
    cracks(c, 24, LAVA, LAVA2, th=0.12)
    return c


def pyro_dragster():
    c = Car("pyro_dragster", "Pyro Dragster", "Legendary", 3, 100, 1.0)
    dragster(c, (30, 30, 34), (240, 110, 30))
    return c


def inferno_gt():
    c = Car("inferno_gt", "Inferno GT", "Mythic", 3, 100, 1.0)
    fire = lambda z: mix((255, 200, 40), (215, 40, 20), min(1, max(0, (z + 6) / 12)))
    P = sports(c, paint=(240, 110, 20), L=12.2, W=5.6, nose=1.0, belt=1.95, roof=3.0, ws0=-1.5, ws1=-0.1, rf1=1.5,
               rw1=3.6, tail=2.05, wing="gt", wingcol=(30, 30, 34), rim=(30, 30, 34), lip=LAVA, rimglow=LAVA,
               headcol=(255, 230, 160), exhaust="quad", hood_vents=True, colfn=fire)
    # langues de feu sur les flancs et le capot
    for sd in (-1, 1):
        for k in range(7):
            z0 = -4.6 + k * 1.1
            y0 = 0.8 + (k % 3) * 0.25
            c.beam((sd * 2.82, y0, z0), (sd * 2.82, y0 + 0.9, z0 + 2.0), 0.05, (255, 220, 60) if k % 2 else (255, 80, 20), "N", name="Flame", th2=0.28)
    sparkles(c, 22, [(255, 200, 60), (255, 120, 30), (255, 240, 160)], (0.12, 0.24))
    return c


# ================================================================== ZONE 4 : CRISTAL / JUNGLE NÉON
NEON_G = (60, 255, 110)


def spore_rover():
    c = Car("spore_rover", "Spore Rover", "Rare", 4, 100, 1.0)
    buggy(c, (32, 34, 36), cage=(30, 32, 34), rim=(40, 200, 80), lights=4, lightcol=(200, 255, 200), wing=False,
          rimglow=NEON_G, hood_col=(32, 34, 36))
    for sd in (-1, 1):
        c.beam((sd * 1.66, 2.25, -1.3), (sd * 1.66, 2.25, 1.6), 0.08, NEON_G, "N", name="Glow")
        c.beam((sd * 1.0, 4.45, -1.9), (sd * 1.0, 4.45, 2.0), 0.06, NEON_G, "N", name="Glow")
    c.box((0, 4.65, 0.4), (2.4, 0.12, 2.4), (30, 32, 34), name="Rack")
    for k in range(3):
        c.ball((-0.6 + k * 0.6, 4.9, 0.6 + (k % 2) * 0.4), 0.5, (120, 255, 150), "N", name="Spore")
    return c


def emerald_striker():
    c = Car("emerald_striker", "Emerald Striker", "Epic", 4, 50, 1.1)
    formula(c, (24, 170, 90), (14, 110, 60), rim=(30, 140, 80), crystal=(150, 255, 190), glow=NEON_G)
    return c


def toxic_viper():
    c = Car("toxic_viper", "Toxic Viper", "Epic", 4, 50, 1.0)
    P = sports(c, paint=(112, 48, 176), L=13.0, W=5.7, r=1.1, wr=1.2, ww=1.2, axf=-4.2, axr=4.0, nose=1.15, belt=2.05,
               roof=3.1, ws0=-0.4, ws1=0.9, rf1=2.2, rw1=3.9, tail=2.15, cab=0.74, wing="duck", rim=(30, 30, 34),
               lip=NEON_G, rimglow=NEON_G, headcol=(200, 255, 200), exhaust="none", side_intake=True, hood_vents=True)
    stripes(c, P, [NEON_G, NEON_G], [0.5, 0.5], [0.55, 0.0001])
    for sd in (-1, 1):
        c.cyl((sd * 2.95, 0.7, -0.4), 2.6, 0.38, (50, 50, 56), "M", R=ry(90), name="Exhaust")
        for k in range(5):
            z0 = -3.4 + k * 1.3
            c.beam((sd * 2.87, 0.9 + (k % 2) * 0.3, z0), (sd * 2.87, 1.4 + (k % 3) * 0.2, z0 + 1.0), 0.05, NEON_G, "N", name="Toxic", th2=0.2)
    c.box((0, 0.2, 0), (4.8, 0.08, 9.0), NEON_G, "N", t=0.3, name="UnderGlow")
    return c


def prism_phantom():
    c = Car("prism_phantom", "Prism Phantom", "Legendary", 4, 100, 1.0)
    holo = [(255, 170, 220), (170, 220, 255), (190, 255, 200), (220, 190, 255), (255, 230, 170)]
    fn = lambda z: holo[int((z + 7) * 0.9) % len(holo)]
    P = sports(c, paint=(220, 200, 255), L=12.4, W=5.7, nose=0.95, belt=1.9, roof=2.95, ws0=-1.7, ws1=-0.2, rf1=1.3,
               rw1=3.9, tail=2.0, wing="none", rim=CHROME, spokes=6, mat="F", colfn=fn, cabcol=(200, 210, 255),
               exhaust="center", hood_vents=True, headcol=(230, 240, 255))
    for k in range(4):
        z = 1.9 + k * 0.45
        c.box((0, P["tail"] + 0.05 - k * 0.04, z + 0.5), (3.0, 0.06, 0.22), BLACK, name="Vent")
    sparkles(c, 18, holo, (0.1, 0.18))
    return c


def bio_volt_apex():
    c = Car("bio_volt_apex", "Bio-Volt Apex", "Mythic", 4, 100, 1.0)
    cyan = (40, 240, 255)
    P = sports(c, paint=(24, 26, 32), L=12.6, W=5.8, nose=0.9, belt=1.85, roof=2.9, ws0=-1.4, ws1=0.0, rf1=1.4, rw1=3.7,
               tail=2.0, wing="gt", wingcol=(24, 26, 32), wingh=1.1, rim=(24, 26, 32), lip=cyan, rimglow=cyan,
               headcol=cyan, tailcol=cyan, exhaust="center", hood_vents=True)
    # circuits lumineux : lignes le long des arêtes et des flancs
    for sd in (-1, 1):
        x = sd * 2.92
        c.beam((x, 1.9, -5.4), (x, 1.85, 5.6), 0.07, cyan, "N", name="Glow")
        c.beam((x, 0.8, -3.0), (x, 1.4, -1.0), 0.07, cyan, "N", name="Glow")
        c.beam((x, 1.4, -1.0), (x, 1.4, 1.6), 0.07, cyan, "N", name="Glow")
        c.beam((x, 1.4, 1.6), (x, 0.8, 2.6), 0.07, cyan, "N", name="Glow")
        c.beam((sd * 1.6, P["hood_y"](-5.0) + 0.06, -5.0), (sd * 1.1, 1.95, -1.6), 0.07, cyan, "N", name="Glow")
    wing_y = P["tail"] + 1.1
    c.box((0, wing_y + 0.12, 6.3 - 0.45), (5.4, 0.06, 0.1), cyan, "N", name="Glow")
    return c


# ================================================================== ZONE 5 : BONBONS / PASTEL
ICING = (255, 182, 210)
CREAM = (255, 240, 222)
CHOCO = (110, 66, 40)
SPRINKLES = [(255, 90, 120), (90, 200, 255), (255, 220, 70), (140, 230, 120), (190, 120, 255), (255, 255, 255)]


def donut_wheel(c, x, z, r, w):
    sd = 1 if x > 0 else -1
    c.cyl((x, r, z), w, 2 * r, (214, 150, 80), name="Tyre")
    c.cyl((x + sd * (w / 2 + 0.02), r, z), 0.1, 2 * r - 0.1, ICING, name="Rim")
    c.cyl((x + sd * (w / 2 + 0.06), r, z), 0.1, r * 0.8, (214, 150, 80), name="Rim")
    c.cyl((x + sd * (w / 2 + 0.08), r, z), 0.1, r * 0.55, CHOCO, name="Rim")
    for k in range(10):
        a = math.radians(36 * k + 10)
        rr = r * 0.72
        c.box((x + sd * (w / 2 + 0.09), r + rr * math.cos(a), z + rr * math.sin(a)), (0.06, 0.12, 0.34), SPRINKLES[k % 6], R=rx(36 * k + 50), name="Sprinkle")


def sugar_kart():
    c = Car("sugar_kart", "Sugar Kart", "Epic", 5, 50, 1.0)
    L = 9.0
    zf, zb = -L / 2, L / 2
    # plancher biscuit, carénage avant glacé rose, pontons
    c.box((0, 0.75, 0), (3.6, 0.4, L - 1.4), (226, 176, 110), name="Body")
    loft(c, [(zf, 0.55, 0.95, 2.6), (zf + 0.6, 0.5, 1.45, 3.4), (-1.2, 0.5, 1.6, 3.0)], ICING, name="Body")
    c.box((0, 1.65, zf + 1.6), (2.4, 0.1, 1.8), CREAM, name="Body")
    c.mbox((2.1, 1.05, 0.4), (0.9, 0.7, 3.6), ICING, name="Body")
    c.mbox((2.12, 1.42, 0.4), (0.95, 0.08, 3.7), CREAM, name="Body")
    # siège biscuit et dossier en gaufre
    c.box((0, 1.25, 1.2), (1.8, 0.4, 1.4), (236, 196, 130), name="Seat")
    c.box((0, 2.3, 1.95), (1.9, 1.9, 0.35), (226, 176, 110), R=rx(-10), name="Seat")
    for k in range(3):
        c.box((0, 1.6 + k * 0.55, 1.78 + k * 0.1), (1.7, 0.08, 0.06), (190, 140, 80), R=rx(-10), name="Seat")
    # volant
    c.cyl((0, 2.0, -0.5), 0.12, 1.0, CHOCO, R=rot(rx(-40), ry(90)), name="Wheel")
    c.beam((0, 1.2, -1.0), (0, 1.9, -0.6), 0.14, CHOCO, name="Wheel")
    # roues donuts
    for (z, r, x) in ((zf + 1.3, 0.85, 2.35), (zb - 1.3, 1.0, 2.45)):
        for sx in (-x, x):
            donut_wheel(c, sx, z, r, 0.9)
    # aileron glacé avec vermicelles, cupcake à l'arrière
    c.box((0, 3.1, zb - 0.6), (4.2, 0.25, 1.1), ICING, R=rx(8), name="Wing")
    c.mbox((2.05, 2.7, zb - 0.6), (0.14, 0.9, 1.2), CREAM, name="Wing")
    c.mbox((1.0, 2.25, zb - 0.7), (0.2, 1.2, 0.3), (226, 176, 110), name="Wing")
    for k in range(14):
        c.box((c.rng.uniform(-1.9, 1.9), 3.25, zb - 0.6 + c.rng.uniform(-0.4, 0.4)), (0.3, 0.08, 0.1), SPRINKLES[k % 6], R=ry(c.rng.uniform(0, 180)), name="Sprinkle")
    c.cyl((0, 1.55, zb - 0.6), 0.9, 1.3, (230, 120, 170), R=rz(90), name="Cupcake")
    c.ball((0, 2.25, zb - 0.6), 1.2, (180, 230, 255), name="Cupcake")
    c.ball((0, 2.85, zb - 0.6), 0.4, (230, 40, 70), name="Cupcake")
    for (q, nrm) in surface_points(c, 30, ("Body",), ("top",)):
        c.box((q[0], q[1] + 0.04, q[2]), (0.3, 0.07, 0.1), c.rng.choice(SPRINKLES), R=ry(c.rng.uniform(0, 180)), name="Sprinkle")
    c.mbox((1.2, 1.0, zf + 0.25), (0.5, 0.3, 0.1), HEAD, "N", name="HeadLight")
    return c


def mint_cruiser():
    c = Car("mint_cruiser", "Mint Cruiser", "Epic", 5, 50, 1.1)
    mint, cream = (150, 214, 190), (246, 238, 214)
    L, W = 14.0, 5.9
    zf, zb = -L / 2, L / 2
    # caisse deux tons : bas menthe, haut crème, ailerons de queue
    loft(c, [(zf, 0.7, 1.9, W - 0.6), (zf + 0.6, 0.6, 2.15, W), (zb - 0.8, 0.6, 2.2, W), (zb, 0.75, 2.0, W - 0.4)], mint)
    c.box((0, 2.35, -3.3), (W - 0.3, 0.3, 6.6), mint, name="Body")
    c.box((0, 2.35, 4.0), (W - 0.3, 0.3, 5.6), cream, name="Body")
    c.mbox((W / 2 - 0.1, 1.45, 0.2), (0.12, 0.35, L - 2.0), cream, name="Trim")
    c.mbox((W / 2 - 0.02, 1.45, 0.2), (0.06, 0.08, L - 2.0), CHROME, "M", name="Trim")
    c.mwedge((W / 2 - 0.4, 2.9, zb - 1.0), (0.4, 0.9, 2.2), cream, name="Fin")
    c.mcyl((W / 2 - 0.4, 2.7, zb - 0.05), 0.2, 0.45, TAIL, "N", R=ry(90), name="TailLight")
    # habitacle ouvert : pare-brise, sièges, volant
    c.box((0, 2.55, -0.9), (W - 0.6, 0.12, 0.3), CHROME, "M", name="Windshield")
    c.box((0, 3.15, -0.75), (W - 0.8, 1.1, 0.1), (200, 230, 240), "G", R=rx(-25), t=0.3, name="Windshield")
    c.box((0, 2.45, 1.4), (W - 1.0, 0.06, 4.0), (40, 40, 44), name="Interior")
    for z in (0.4, 2.4):
        c.box((0, 2.8, z), (W - 1.2, 0.6, 1.2), cream, name="Seat")
        c.box((0, 3.45, z + 0.6), (W - 1.2, 1.0, 0.35), cream, name="Seat")
        for k in range(4):
            c.box((-1.6 + k * 1.07, 3.45, z + 0.4), (0.06, 0.9, 0.06), (220, 210, 186), name="Seat")
    c.cyl((-1.1, 3.0, -0.3), 0.1, 1.1, cream, R=rot(rx(-30), ry(90)), name="Wheel")
    # calandre et pare-chocs chromés, phares ronds
    c.box((0, 1.35, zf - 0.06), (W - 1.4, 0.7, 0.1), CHROME, "M", name="Grille")
    for k in range(5):
        c.box((0, 1.1 + k * 0.13, zf - 0.12), (W - 1.6, 0.05, 0.05), (160, 164, 172), "M", name="Grille")
    c.box((0, 0.75, zf - 0.2), (W + 0.1, 0.4, 0.4), CHROME, "M", name="Bumper")
    c.mball((W / 2 - 0.4, 0.75, zf - 0.45), 0.45, CHROME, "M", name="Bumper")
    c.box((0, 0.8, zb + 0.15), (W + 0.1, 0.38, 0.35), CHROME, "M", name="Bumper")
    c.mcyl((W / 2 - 0.75, 1.8, zf + 0.05), 0.2, 0.8, HEAD, "N", R=ry(90), name="HeadLight")
    c.mcyl((W / 2 - 0.75, 1.8, zf + 0.12), 0.18, 1.0, CHROME, "M", R=ry(90), name="HeadLight")
    # roues à flancs blancs et enjoliveurs
    for z in (zf + 2.6, zb - 2.8):
        for sx in (-(W / 2 - 0.35), W / 2 - 0.35):
            c.mbox((W / 2 + 0.01, 1.0, z), (0.06, 1.6, 2.6), BLACK, name="Arch")
            wheel(c, sx, z, 1.0, 0.9, CHROME, "M", 0, "dish", lip=WHITE)
    c.mbox((W / 2 + 0.04, 1.55, zb - 2.8), (0.1, 0.9, 2.4), mint, name="Skirt")
    return c


def cotton_candy_coupe():
    c = Car("cotton_candy_coupe", "Cotton Candy Coupe", "Legendary", 5, 50, 1.0)
    pink, blue = (250, 190, 222), (190, 214, 252)
    fn = lambda z: pink if int((z + 7) * 0.7) % 2 == 0 else blue
    P = sports(c, paint=pink, L=11.4, W=5.6, r=1.05, nose=1.3, belt=2.05, roof=3.15, ws0=-1.1, ws1=0.25, rf1=1.3,
               rw1=4.3, tail=2.05, cab=0.76, wing="duck", wingcol=WHITE, rim=(255, 255, 255), spokes=7, head="round",
               taillight="bar", exhaust="twin", side_intake=False, colfn=fn, cabcol=pink, fenders=True)
    # petites ailes d'ange sur l'aileron, roues arc-en-ciel
    angel_wings(c, (1.7, P["tail"] + 0.35, 4.9), 1.3, 1.4, WHITE, (236, 240, 255), n=4, back=0.4, th=0.12)
    for (q, nrm) in surface_points(c, 18, ("Body",), ("top", "side")):
        c.ball(q, c.rng.uniform(0.5, 0.9), c.rng.choice([pink, blue, (230, 200, 250)]), name="Swirl", s=(0.8 if nrm[0] == 0 else 0.1, 0.1 if nrm[0] == 0 else 0.6, 0.9))
    for k, z in enumerate((-3.9, 3.8)):
        for sd in (-1, 1):
            c.cyl((sd * 2.95, 1.05, z), 0.06, 1.55, SPRINKLES[(k * 2 + (sd > 0)) % 5], "N", name="Rim")
    return c


def caramel_gt():
    c = Car("caramel_gt", "Caramel GT", "Legendary", 5, 50, 1.1)
    car_col, drip = (214, 146, 50), (170, 96, 24)
    P = sports(c, paint=car_col, L=11.8, W=5.6, nose=1.1, belt=2.0, roof=3.05, ws0=-1.4, ws1=0.0, rf1=1.6, rw1=3.4,
               tail=2.1, wing="gt", wingcol=car_col, wingh=1.0, rim=(200, 130, 50), spokes=10, mat="F",
               exhaust="center", side_intake=True)
    # coulures de caramel sur la ligne de caisse et le capot
    for sd in (-1, 1):
        for k in range(9):
            z = -4.6 + k * 1.15 + c.rng.uniform(-0.2, 0.2)
            h = c.rng.uniform(0.4, 1.1)
            c.box((sd * 2.84, 1.95 - h / 2, z), (0.08, h, 0.32), drip, "F", name="Drip")
            c.ball((sd * 2.84, 1.95 - h, z), 0.42, drip, "F", name="Drip", s=(0.16, 0.42, 0.42))
    for (q, nrm) in surface_points(c, 10, ("Body", "Roof"), ("top",)):
        c.ball(q, 0.6, drip, "F", name="Drip", s=(0.9, 0.12, 0.7))
    return c


def berry_blitz():
    c = Car("berry_blitz", "Berry Blitz", "Mythic", 5, 100, 1.0)
    purple, pink = (80, 70, 210), (226, 60, 150)
    fn = lambda z: mix(purple, pink, min(1, max(0, (z + 3) / 6)))
    P = sports(c, paint=purple, L=12.2, W=5.7, nose=0.95, belt=1.9, roof=2.95, ws0=-1.5, ws1=-0.1, rf1=1.4, rw1=3.7,
               tail=2.05, wing="gt", wingcol=purple, wingh=1.05, rim=pink, spokes=5, lip=pink, colfn=fn,
               cabcol=(60, 54, 160), exhaust="quad", hood_vents=True, headcol=(255, 210, 240), tailcol=(255, 60, 160))
    sparkles(c, 30, [(255, 255, 255), (255, 170, 230), (200, 180, 255)], (0.1, 0.2))
    return c


def wafer_rocket():
    c = Car("wafer_rocket", "Wafer Rocket", "Secret", 5, 100, 1.0)
    wafer, wafer2 = (226, 178, 110), (190, 136, 72)
    L = 12.0
    zf, zb = -L / 2, L / 2
    # caisse en couches de gaufrette
    for k in range(5):
        y = 0.9 + k * 0.42
        w = 4.6 - abs(k - 1.5) * 0.25
        col = wafer if k % 2 == 0 else (130, 80, 46)
        c.box((0, y, 0.3), (w, 0.38 if k % 2 == 0 else 0.1, L - 1.6 - k * 0.6), col, name="Body")
    loft(c, [(zf + 0.2, 0.8, 1.3, 2.6), (zf + 1.6, 0.75, 2.2, 4.2)], wafer, name="Body")
    for k in range(6):
        c.box((0, 2.75, -2.6 + k * 1.2), (4.0, 0.06, 0.08), wafer2, name="Grid")
    for k in range(4):
        c.box((-1.5 + k * 1.0, 2.75, 0.4), (0.08, 0.06, 6.6), wafer2, name="Grid")
    # bulle de cockpit
    c.ball((0, 2.9, -0.8), 1.7, (150, 210, 240), "G", t=0.35, name="Canopy", s=(1.9, 1.2, 2.4))
    c.ball((0, 2.9, -0.6), 0.7, (90, 60, 40), name="Driver")
    # tubes de gaufrette roulée (réacteurs) sur l'arrière et le dessus
    for (x, y, z, d, l) in ((1.4, 3.0, 2.8, 1.0, 4.6), (-1.4, 3.0, 2.8, 1.0, 4.6), (0, 3.6, 3.5, 0.9, 3.4)):
        c.cyl((x, y, z), l, d, wafer, R=ry(90), name="Roll")
        for k in range(4):
            c.cyl((x, y, z - l / 2 + 0.5 + k * 1.1), 0.12, d + 0.04, wafer2, R=ry(90), name="Roll")
        c.cyl((x, y, z + l / 2), 0.1, d * 0.7, CHOCO, R=ry(90), name="Roll")
        c.cyl((x, y, z + l / 2 + 0.15), 0.1, d * 0.6, (255, 150, 220), "N", R=ry(90), name="Flame")
        c.beam((x, y, z + l / 2 + 0.1), (x, y + 0.1, z + l / 2 + 1.4), d * 0.45, (255, 180, 230), "N", t=0.3, name="Flame")
    # ailerons
    c.mwedge((2.6, 2.9, zb - 1.5), (0.2, 1.6, 1.8), wafer, name="Fin")
    # roues chocolat
    for (z, r) in ((zf + 2.0, 0.95), (zb - 2.2, 1.1)):
        for sx in (-2.55, 2.55):
            wheel(c, sx, z, r, 0.9, (250, 240, 220), "P", 6, "sport", tyre=CHOCO)
    return c


def royal_confection():
    c = Car("royal_confection", "Royal Confection", "Divine", 5, 100, 1.0)
    pink = (250, 200, 225)
    P = sports(c, paint=pink, L=12.4, W=5.8, nose=1.0, belt=1.95, roof=3.0, ws0=-1.5, ws1=-0.1, rf1=1.5, rw1=3.7,
               tail=2.05, wing="gt", wingcol=GOLD, wingh=1.05, rim=GOLD, spokes=8, lip=GOLD, headcol=(255, 240, 220),
               exhaust="quad", cabcol=pink, trim=GOLD)
    stripes(c, P, [GOLD], [0.18], [1.4])
    for sd in (-1, 1):
        c.beam((sd * 2.93, 1.95, -5.6), (sd * 2.93, 1.9, 5.8), 0.08, GOLD, "M", name="Trim")
    crown(c, 0, P["roof"] + 0.2, 0.7, 0.9)
    angel_wings(c, (2.2, 2.4, 2.6), 2.6, 2.4, WHITE, (255, 236, 200), n=5, back=1.0)
    sparkles(c, 26, [(255, 255, 255), (255, 220, 120), (255, 180, 220)], (0.1, 0.22))
    return c


# ================================================================== ZONE 6 : RUINES ANCIENNES
STONE = (150, 146, 134)
STONE_D = (112, 108, 98)
MOSS = (96, 150, 60)
BRONZE = (170, 110, 50)
GLYPH = (60, 240, 220)


def stone_wheel(c, x, z, r, w, glow=None):
    sd = 1 if x > 0 else -1
    c.cyl((x, r, z), w, 2 * r, STONE_D, "S", name="Tyre")
    c.cyl((x + sd * (w / 2 + 0.03), r, z), 0.1, 2 * r * 0.75, STONE, "S", name="Rim")
    c.cyl((x + sd * (w / 2 + 0.08), r, z), 0.1, r * 0.55, glow or STONE_D, "N" if glow else "S", name="Rim")
    for k in range(8):
        a = math.radians(45 * k)
        c.box((x, r + (r - 0.08) * math.cos(a), z + (r - 0.08) * math.sin(a)), (w * 1.02, 0.18, 0.35), STONE_D, "S", R=rx(45 * k), name="Tyre")


def stone_chariot():
    c = Car("stone_chariot", "Stone Chariot", "Epic", 6, 50, 1.0)
    P = suv(c, STONE, mat="S", flare=STONE_D, bumper=BRONZE, rim=STONE, glass=(40, 50, 62), lightcol=(255, 230, 170), pillar=STONE)
    for k in range(4):
        for sd in (-1, 1):
            z = -3.8 + k * 2.3
            c.box((sd * (P["W"] / 2 + 0.03), 2.6, z), (0.08, 1.2, 1.6), STONE_D, "S", name="Carving")
            c.box((sd * (P["W"] / 2 + 0.07), 2.6, z), (0.06, 0.5, 0.5), tone(STONE, 0.15), "S", name="Carving")
    c.box((0, P["roof"] + 0.35, 0.8), (P["cw"] - 0.6, 0.3, 4.5), STONE_D, "S", name="Roof")
    return c


def temple_striker():
    c = Car("temple_striker", "Temple Striker", "Epic", 6, 50, 1.1)
    P = sports(c, paint=(176, 170, 146), L=12.2, W=5.7, nose=0.95, belt=1.9, roof=2.95, ws0=-1.5, ws1=-0.1, rf1=1.4,
               rw1=3.7, tail=2.05, wing="gt", wingcol=(150, 144, 120), mat="S", rim=(170, 160, 120), spokes=5,
               lip=GLYPH, rimglow=GLYPH, headcol=GLYPH, tailcol=GLYPH, exhaust="twin", hood_vents=True)
    for (q, nrm) in surface_points(c, 18, ("Body", "Roof"), ("top", "side")):
        s = c.rng.uniform(0.4, 0.9)
        c.box((q[0] + nrm[0] * 0.03, q[1] + nrm[1] * 0.03, q[2]), (0.08 if nrm[0] else s, s * 0.6 if nrm[0] else 0.08, s), MOSS, "S", name="Moss")
    for sd in (-1, 1):
        for k in range(6):
            z = -3.2 + k * 1.1
            c.box((sd * 2.88, 1.35 + (k % 2) * 0.2, z), (0.05, 0.12, 0.6), GLYPH, "N", name="Glyph")
            c.box((sd * 2.88, 1.15 + (k % 3) * 0.15, z + 0.3), (0.05, 0.4, 0.1), GLYPH, "N", name="Glyph")
    return c


def obsidian_stalker():
    c = Car("obsidian_stalker", "Obsidian Stalker", "Legendary", 6, 50, 1.0)
    vio = (170, 80, 255)
    P = sports(c, paint=(22, 20, 30), L=12.6, W=5.8, nose=0.9, belt=1.85, roof=2.9, ws0=-1.7, ws1=-0.2, rf1=1.3, rw1=3.9,
               tail=1.95, wing="gt", wingcol=(22, 20, 30), rim=(22, 20, 30), lip=vio, rimglow=vio, headcol=vio,
               tailcol=vio, exhaust="center", hood_vents=True, mat="F")
    for sd in (-1, 1):
        c.beam((sd * 2.93, 1.0, -4.2), (sd * 2.93, 1.75, 4.6), 0.06, vio, "N", name="Glow")
    for (q, nrm) in surface_points(c, 10, ("Body",), ("side",)):
        c.box((q[0] + nrm[0] * 0.04, q[1], q[2]), (0.1, 0.5, 0.5), (60, 40, 90), "G", R=rx(45), name="Shard")
    return c


def relic_raider():
    c = Car("relic_raider", "Relic Raider", "Legendary", 6, 50, 1.1)
    tan = (196, 168, 116)
    P = suv(c, tan, mat="P", flare=(90, 80, 60), bumper=(60, 56, 48), rim=(80, 74, 60), lightcol=(255, 236, 180))
    # galerie de toit chargée : caisses, coffre doré, projecteurs
    roof, cw = P["roof"], P["cw"]
    c.box((0, roof + 0.45, 0.6), (cw + 0.2, 0.12, 6.0), (60, 56, 48), name="Rack")
    for sd in (-1, 1):
        c.box((sd * (cw / 2 + 0.05), roof + 0.65, 0.6), (0.12, 0.4, 6.0), (60, 56, 48), name="Rack")
    for (x, z, s, col) in ((-1.2, -1.2, 1.2, (140, 96, 56)), (0.9, -0.6, 1.0, (150, 104, 60)), (-0.6, 1.6, 1.3, (130, 90, 50)), (1.2, 2.4, 1.0, GOLD)):
        c.box((x, roof + 0.5 + s / 2, z), (s * 1.2, s, s), col, "M" if col == GOLD else "W", name="Crate")
        c.box((x, roof + 0.5 + s / 2, z), (s * 1.22, 0.12, s + 0.02), (80, 60, 40), name="Crate")
    for k in range(4):
        c.cyl((-1.5 + k * 1.0, roof + 0.85, -2.5), 0.5, 0.55, BLACK, R=ry(90), name="Spot")
        c.cyl((-1.5 + k * 1.0, roof + 0.85, -2.77), 0.05, 0.42, HEAD, "N", R=ry(90), name="Spot")
    # pare-buffle doré, jerricans, roue de secours
    zf, zb = P["zf"], P["zb"]
    c.tube((2.2, 0.9, zf - 0.6), (2.2, 3.0, zf - 0.6), 0.3, GOLD, "M", name="Bar", mirror=True)
    c.tube((2.2, 3.0, zf - 0.6), (-2.2, 3.0, zf - 0.6), 0.28, GOLD, "M", name="Bar")
    c.tube((2.2, 2.0, zf - 0.6), (-2.2, 2.0, zf - 0.6), 0.24, GOLD, "M", name="Bar")
    c.mbox((P["W"] / 2 + 0.25, 2.6, 1.6), (0.4, 1.2, 0.8), (60, 110, 60), name="Jerrycan")
    wheel(c, 0, zb + 0.7, 1.3, 0.9, (80, 74, 60), "P", 6, "offroad", y=2.8)
    c.box((0, 2.8, zb + 0.15), (0.6, 0.6, 0.5), BLACK, name="Mount")
    for (q, nrm) in surface_points(c, 12, ("Body",), ("side",)):
        c.box((q[0] + nrm[0] * 0.015, q[1], q[2]), (0.05, c.rng.uniform(0.2, 0.5), c.rng.uniform(0.4, 1.0)), (150, 120, 80), name="Dirt")
    return c


def sarcophagus_v12():
    c = Car("sarcophagus_v12", "Sarcophagus V12", "Mythic", 6, 100, 1.0)
    teal = (18, 104, 108)
    P = sports(c, paint=teal, L=12.6, W=5.8, nose=0.95, belt=1.9, roof=2.95, ws0=-1.5, ws1=-0.1, rf1=1.4, rw1=3.8,
               tail=2.05, wing="gt", wingcol=GOLD, rim=GOLD, spokes=10, lip=GOLD, headcol=(255, 230, 170),
               exhaust="quad", trim=GOLD, mat="F")
    stripes(c, P, [GOLD, GOLD], [0.25, 0.7], [0.9, 0.0001])
    for sd in (-1, 1):
        c.beam((sd * 2.93, 1.55, -5.4), (sd * 2.93, 1.55, 5.8), 0.1, GOLD, "M", name="Trim", th2=0.4)
        for k in range(10):
            c.box((sd * 2.98, 1.55, -4.6 + k * 1.0), (0.05, 0.25, 0.12 + 0.2 * (k % 3)), (40, 30, 10), name="Glyph")
    # ailes de faucon dorées sur l'arrière
    angel_wings(c, (2.4, 2.5, 3.6), 1.9, 1.3, GOLD, (220, 160, 50), n=5, mat="M", back=0.8)
    return c


def colossus_of_ash():
    c = Car("colossus_of_ash", "Colossus of Ash", "Secret", 6, 100, 1.0)
    ash, ash2 = (70, 66, 64), (50, 48, 48)
    ember = (255, 120, 30)
    # carcasse de blocs de pierre empilés
    c.box((0, 2.6, 0.3), (5.2, 2.2, 9.0), ash, "S", name="Body")
    c.box((0, 4.2, 1.2), (4.0, 1.2, 5.2), ash2, "S", name="Body")
    c.box((0, 2.9, -4.6), (4.6, 2.8, 1.4), ash2, "S", name="Body")
    c.wedge((0, 4.9, -3.6), (4.2, 1.2, 1.6), ash, "S", R=ry(180), name="Body")
    for k in range(5):
        c.mbox((2.75, 2.2 + (k % 2) * 0.9, -3.2 + k * 1.7), (0.5, 0.9, 1.4), ash2 if k % 2 else ash, "S", name="Armor")
    # yeux et cœur de braise
    c.mbox((1.2, 3.3, -5.33), (0.9, 0.45, 0.1), ember, "N", name="Eye")
    c.box((0, 2.2, -5.33), (2.6, 0.5, 0.1), ember, "N", name="Mouth")
    for k in range(5):
        c.box((-1.0 + k * 0.5, 2.0, -5.42), (0.3, 0.5, 0.1), ash2, "S", name="Teeth")
    c.box((0, 3.0, 0.0), (5.3, 0.25, 0.6), ember, "N", name="Core")
    cracks(c, 14, ember, (255, 200, 80), th=0.12)
    # cheminées fumantes
    for sx in (-1.2, 1.2):
        c.cyl((sx, 5.6, 3.0), 2.2, 0.9, ash2, "S", R=rz(90), name="Stack")
        c.cyl((sx, 6.75, 3.0), 0.1, 0.7, ember, "N", R=rz(90), name="Stack")
        for k in range(3):
            c.ball((sx + 0.1 * k, 7.4 + k * 0.7, 3.2 + 0.3 * k), 0.9 + 0.25 * k, (120, 116, 112), "S", t=0.35, name="Smoke")
    # énormes roues de pierre aux moyeux de braise
    for z in (-3.2, 0.4, 3.8):
        for sx in (-3.25, 3.25):
            stone_wheel(c, sx, z, 1.6, 1.4, ember)
    return c


def chronos_relic():
    c = Car("chronos_relic", "Chronos Relic", "Divine", 6, 100, 1.0)
    silver = (226, 224, 216)
    P = sports(c, paint=silver, L=12.6, W=5.8, nose=0.95, belt=1.9, roof=2.95, ws0=-1.6, ws1=-0.15, rf1=1.35, rw1=3.8,
               tail=2.05, wing="gt", wingcol=silver, rim=GOLD, spokes=6, lip=GOLD, headcol=(255, 230, 160),
               exhaust="center", trim=GOLD, mat="M")
    stripes(c, P, [GOLD], [0.2], [1.2])
    for sd in (-1, 1):
        for k in range(8):
            c.box((sd * 2.93, 1.2 + (k % 2) * 0.25, -4.0 + k * 1.1), (0.05, 0.14, 0.7), (255, 200, 90), "N", name="Glyph")
    # anneaux de glyphes dorés en orbite
    ring(c, (0, 2.0, 0.4), 5.2, 26, 0.2, (255, 206, 90), "N", R=rot(rx(12), rz(8)), name="Orbit")
    ring(c, (0, 2.4, 0.4), 4.4, 22, 0.12, (255, 230, 150), "N", R=rot(rx(-20), rz(-12)), name="Orbit")
    for k in range(6):
        a = math.radians(60 * k)
        c.box((5.2 * math.cos(a), 2.0 + 0.2 * math.sin(a), 0.4 + 5.2 * math.sin(a)), (0.5, 0.5, 0.08), (255, 220, 120), "N", R=ry(-60 * k), name="Glyph")
    return c


# ================================================================== ZONE 7 : ASTRALE / DIVINE
STARS = [(255, 255, 255), (255, 236, 170), (190, 220, 255)]


def starlight_gt():
    c = Car("starlight_gt", "Starlight GT", "Legendary", 7, 100, 1.0)
    navy = (24, 34, 96)
    P = sports(c, paint=navy, L=11.6, W=5.6, nose=1.2, belt=2.05, roof=3.1, ws0=-1.2, ws1=0.25, rf1=1.4, rw1=4.2,
               tail=2.05, wing="duck", rim=(236, 236, 244), spokes=10, head="round", headcol=(220, 230, 255),
               exhaust="twin", side_intake=False, trim=GOLD, mat="F")
    for sd in (-1, 1):
        c.beam((sd * 2.83, 1.35, -5.4), (sd * 2.83, 1.35, 5.5), 0.06, GOLD, "M", name="Trim")
    sparkles(c, 55, STARS, (0.08, 0.16))
    return c


def nebula_drift():
    c = Car("nebula_drift", "Nebula Drift", "Mythic", 7, 50, 1.0)
    neb = [(90, 40, 170), (160, 50, 190), (60, 60, 200), (200, 70, 170)]
    fn = lambda z: neb[int((z + 7) * 0.8) % len(neb)]
    P = sports(c, paint=(110, 50, 180), L=12.2, W=5.7, nose=0.95, belt=1.9, roof=2.95, ws0=-1.5, ws1=-0.1, rf1=1.4,
               rw1=3.7, tail=2.05, wing="gt", wingcol=(60, 30, 120), rim=(200, 200, 220), spokes=6, lip=(255, 120, 230),
               rimglow=(255, 120, 230), colfn=fn, mat="F", exhaust="quad", headcol=(255, 200, 255), tailcol=(255, 80, 220))
    for (q, nrm) in surface_points(c, 14, ("Body",), ("top", "side")):
        c.ball(q, 1.0, c.rng.choice([(255, 110, 220), (120, 150, 255)]), "N", t=0.55, name="Nebula", s=(1.1 if nrm[0] == 0 else 0.08, 0.08 if nrm[0] == 0 else 0.6, 1.3))
    sparkles(c, 26, STARS, (0.08, 0.16))
    # traînée de nébuleuse
    for k in range(5):
        c.ball((0.6 * (k % 2) - 0.3, 1.6 + 0.2 * k, 6.6 + k * 0.9), 1.1 + 0.3 * k, (200, 120, 255), "N", t=0.6 + 0.07 * k, name="Trail")
    return c


def solar_flare():
    c = Car("solar_flare", "Solar Flare", "Mythic", 7, 50, 1.0)
    sun = lambda z: mix((255, 214, 80), (255, 130, 20), min(1, max(0, (z + 6) / 12)))
    P = sports(c, paint=(250, 170, 40), L=12.2, W=5.7, nose=0.95, belt=1.9, roof=2.95, ws0=-1.5, ws1=-0.1, rf1=1.4,
               rw1=3.7, tail=2.05, wing="gt", wingcol=(250, 150, 30), rim=(255, 200, 80), spokes=5, lip=(255, 240, 160),
               rimglow=(255, 220, 120), colfn=sun, mat="F", exhaust="quad", headcol=(255, 250, 210), tailcol=(255, 120, 30))
    for (q, nrm) in surface_points(c, 16, ("Body",), ("top", "side")):
        a = (q[0] + nrm[0] * 0.03, q[1] + nrm[1] * 0.03, q[2])
        c.beam(a, (a[0] + nrm[0] * 0.5, a[1] + 0.4 + nrm[1] * 0.4, a[2] + 0.9), 0.1, (255, 230, 120), "N", name="Flare")
    sparkles(c, 20, [(255, 250, 200), (255, 200, 80)], (0.1, 0.2))
    return c


def aether_valkyrie():
    c = Car("aether_valkyrie", "Aether Valkyrie", "Secret", 7, 100, 1.0)
    P = sports(c, paint=(244, 244, 250), L=12.6, W=5.8, nose=0.95, belt=1.9, roof=2.95, ws0=-1.6, ws1=-0.15, rf1=1.35,
               rw1=3.8, tail=2.05, wing="none", rim=GOLD, spokes=6, lip=GOLD, headcol=(255, 236, 190), exhaust="center",
               trim=GOLD)
    stripes(c, P, [GOLD], [0.16], [1.0])
    for sd in (-1, 1):
        c.beam((sd * 2.93, 1.9, -5.6), (sd * 2.93, 1.85, 5.8), 0.08, GOLD, "M", name="Trim")
    angel_wings(c, (1.9, 2.6, 1.6), 4.2, 4.0, WHITE, (255, 240, 210), n=7, back=2.2, th=0.2)
    angel_wings(c, (1.9, 2.5, 1.9), 3.0, 2.8, (255, 230, 170), (255, 214, 130), n=4, back=1.6, th=0.16, mat="N")
    sparkles(c, 16, [(255, 250, 220), (255, 220, 140)], (0.1, 0.2))
    return c


def astral_sovereign():
    c = Car("astral_sovereign", "Astral Sovereign", "Divine", 7, 50, 1.0)
    P = sports(c, paint=(44, 28, 104), L=12.8, W=5.9, nose=0.9, belt=1.85, roof=2.9, ws0=-1.7, ws1=-0.2, rf1=1.3, rw1=3.9,
               tail=2.0, wing="gt", wingcol=(44, 28, 104), rim=GOLD, spokes=6, lip=GOLD, headcol=(255, 230, 170),
               exhaust="center", trim=GOLD, mat="F")
    stripes(c, P, [GOLD], [0.16], [1.3])
    ring(c, (0, 2.0, 0.3), 5.4, 28, 0.18, (255, 210, 110), "N", R=rot(rx(16), rz(10)), name="Orbit")
    ring(c, (0, 2.3, 0.3), 4.8, 24, 0.12, (190, 150, 255), "N", R=rot(rx(-24), rz(-18)), name="Orbit")
    for k in range(5):
        a = math.radians(72 * k + 10)
        c.ball((5.4 * math.cos(a), 2.0 + 0.9 * math.sin(a), 0.3 + 5.25 * math.sin(a)), 0.4, (255, 240, 200), "N", name="Star")
    sparkles(c, 40, STARS, (0.08, 0.16))
    return c


def omnipotence_prime():
    c = Car("omnipotence_prime", "Omnipotence Prime", "Divine", 7, 50, 1.2)
    gold = (232, 182, 64)
    P = sports(c, paint=gold, L=12.8, W=5.9, nose=0.95, belt=1.9, roof=2.95, ws0=-1.6, ws1=-0.15, rf1=1.35, rw1=3.8,
               tail=2.05, wing="gt", wingcol=gold, rim=(255, 240, 200), spokes=6, lip=(255, 250, 230), headcol=(255, 250, 220),
               exhaust="quad", trim=(180, 130, 40), mat="F")
    halo(c, (0, P["roof"] + 1.4, 0.8), 1.4, (255, 236, 150), "N", 16, 0.22)
    angel_wings(c, (2.0, 2.6, 2.0), 4.0, 3.8, (255, 226, 140), (240, 196, 90), n=7, back=2.0, mat="F", th=0.2)
    ring(c, (0, 4.8, 3.6), 3.4, 24, 0.14, (255, 236, 150), "N", R=rx(80), name="Sigil")
    for k in range(6):
        a = math.radians(60 * k)
        c.ball((3.4 * math.cos(a), 4.8 + 3.4 * math.sin(a) * 0.985, 3.6 + 3.4 * math.sin(a) * 0.17), 0.6, (255, 246, 200), "N", name="Sigil")
    sparkles(c, 26, [(255, 250, 220), (255, 230, 150)], (0.1, 0.2))
    return c


def build_all():
    return [
        dune_hopper(), canyon_runner(), red_rock_v8(),
        frost_rally(), glacier_drift(), snowplow_titan(),
        cinder_buggy(), magma_interceptor(), basalt_bruiser(), pyro_dragster(), inferno_gt(),
        spore_rover(), emerald_striker(), toxic_viper(), prism_phantom(), bio_volt_apex(),
        sugar_kart(), mint_cruiser(), cotton_candy_coupe(), caramel_gt(), berry_blitz(), wafer_rocket(), royal_confection(),
        stone_chariot(), temple_striker(), obsidian_stalker(), relic_raider(), sarcophagus_v12(), colossus_of_ash(), chronos_relic(),
        starlight_gt(), nebula_drift(), solar_flare(), aether_valkyrie(), astral_sovereign(), omnipotence_prime(),
    ]

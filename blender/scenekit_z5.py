# Scènes signature - zone 5, Pays des bonbons : gélifiés, sucettes, dragées, guimauve, cupcake et
# glaçage, réglisse, menthe, sucre cristal, bulle de chewing-gum, coque de caramel, vague de
# chocolat, barbe à papa, fruits rouges, coupe glacée, gobstopper, bouteille de soda, gâteau royal.
import math, random
import bmesh
from mathutils import Vector, Matrix, noise
from scenekit import *

PINK = (1.0, 0.45, 0.70)
HOT = (0.96, 0.20, 0.50)
MINT = (0.55, 0.95, 0.78)
LEMON = (1.0, 0.90, 0.35)
SKY = (0.45, 0.75, 1.0)
LILAC = (0.72, 0.55, 0.98)
ORANGE = (1.0, 0.58, 0.20)
RED = (0.90, 0.12, 0.16)
WHITE = (0.98, 0.97, 0.95)
CREAM = (0.99, 0.93, 0.80)
CHOC = (0.30, 0.16, 0.09)
CARAMEL = (0.85, 0.52, 0.14)
BISCUIT = (0.87, 0.68, 0.40)
GOLD = (1.0, 0.80, 0.30)
BLACK = (0.07, 0.06, 0.07)
LEAF = (0.25, 0.70, 0.30)
TAU = 2 * math.pi
_fin = fin


def fin(name, bm, color, mat="plastic", smooth=False, budget=4000):
    """Budgets de ce fichier : estimation, tolérance x2."""
    return _fin(name, bm, color, mat, smooth, budget * 2)


# ------------------------------------------------------------------ outils
def wedge(bm, a0, a1, R, th, twist=0.0, nr=6, na=3, bulge=0.0, r0=0.02):
    """Secteur de disque debout (plan XZ, faces vers -Y et +Y), aux bords courbés par twist."""
    def pt(j, i, side):
        r = r0 + (R - r0) * j / nr
        a = a0 + (a1 - a0) * i / na + twist * r / R
        y = side * (th / 2 + bulge * (1 - (r / R) ** 2))
        return bm.verts.new((r * math.cos(a), y, r * math.sin(a)))

    f = [[pt(j, i, -1) for i in range(na + 1)] for j in range(nr + 1)]
    b = [[pt(j, i, 1) for i in range(na + 1)] for j in range(nr + 1)]
    for j in range(nr):
        for i in range(na):
            bm.faces.new((f[j][i], f[j + 1][i], f[j + 1][i + 1], f[j][i + 1]))
            bm.faces.new((b[j][i], b[j][i + 1], b[j + 1][i + 1], b[j + 1][i]))
        bm.faces.new((f[j][0], b[j][0], b[j + 1][0], f[j + 1][0]))
        bm.faces.new((f[j][na], f[j + 1][na], b[j + 1][na], b[j][na]))
    for i in range(na):
        bm.faces.new((f[nr][i], b[nr][i], b[nr][i + 1], f[nr][i + 1]))
        bm.faces.new((f[0][i], f[0][i + 1], b[0][i + 1], b[0][i]))


def pinwheel(bm, R, th, pairs, share, twist, first, bulge=0.05, nr=7):
    """Les secteurs d'une couleur d'un disque à spirale (first = 0 ou 1)."""
    step = TAU / pairs
    for k in range(pairs):
        a0 = k * step + (0 if first == 0 else step * share)
        a1 = k * step + (step * share if first == 0 else step)
        wedge(bm, a0, a1, R, th, twist, nr, 3, bulge)


def fluted(bm, pts, radii, lobes=6, depth=0.25, twist=0.0, cap=True):
    """Tuyau cannelé (crème à la douille) le long d'une ligne brisée."""
    pts = [Vector(p) for p in pts]
    n, seg = len(pts), lobes * 2
    rings, prev = [], None
    up = Vector((0, 0, 1))
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        ref = prev if prev is not None else (up if abs(d.dot(up)) < 0.95 else Vector((1, 0, 0)))
        nrm = (ref - d * ref.dot(d)).normalized()
        prev = nrm
        bi = d.cross(nrm)
        ring = []
        for k in range(seg):
            a = TAU * k / seg + twist * i
            rr = radii[i] * (1 - depth * (k % 2))
            ring.append(bm.verts.new(p + (nrm * math.cos(a) + bi * math.sin(a)) * rr))
        rings.append(ring)
    for i in range(n - 1):
        for k in range(seg):
            j = (k + 1) % seg
            bm.faces.new((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
    if cap:
        if radii[0] > 1e-3:
            bm.faces.new(list(reversed(rings[0])))
        if radii[-1] > 1e-3:
            bm.faces.new(rings[-1])


def loft(bm, sections, caps=True):
    """Peau tendue entre des sections fermées de même nombre de points."""
    rings = [[bm.verts.new(p) for p in s] for s in sections]
    n = len(rings[0])
    for i in range(len(rings) - 1):
        for k in range(n):
            j = (k + 1) % n
            bm.faces.new((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
    if caps:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])


def sphere_patch(bm, r_out, r_in, lon0, lon1, lat0, lat1, nlon=8, nlat=8, centre=(0, 0, 0)):
    """Morceau de coque sphérique épaisse (cocon, éclats)."""
    def grid(r):
        g = []
        for i in range(nlat + 1):
            lat = lat0 + (lat1 - lat0) * i / nlat
            row = []
            for j in range(nlon + 1):
                lon = lon0 + (lon1 - lon0) * j / nlon
                row.append(bm.verts.new((r * math.cos(lat) * math.cos(lon) - centre[0], r * math.cos(lat) * math.sin(lon) - centre[1], r * math.sin(lat) - centre[2])))
            g.append(row)
        return g

    o, n = grid(r_out), grid(r_in)
    for i in range(nlat):
        for j in range(nlon):
            bm.faces.new((o[i][j], o[i][j + 1], o[i + 1][j + 1], o[i + 1][j]))
            bm.faces.new((n[i][j], n[i + 1][j], n[i + 1][j + 1], n[i][j + 1]))
    for j in range(nlon):
        bm.faces.new((o[0][j], n[0][j], n[0][j + 1], o[0][j + 1]))
        bm.faces.new((o[nlat][j], o[nlat][j + 1], n[nlat][j + 1], n[nlat][j]))
    for i in range(nlat):
        bm.faces.new((o[i][0], o[i + 1][0], n[i + 1][0], n[i][0]))
        bm.faces.new((o[i][nlon], n[i][nlon], n[i + 1][nlon], o[i + 1][nlon]))


def torus_band(bm, R, r_out, r_in, b0, b1, seg=20, bseg=6):
    """Bande épaisse posée sur un tore couché (glaçage d'un donut) : b = angle autour du boudin."""
    rings = []
    for i in range(seg):
        a = TAU * i / seg
        ring = []
        for k in range(bseg + 1):
            b = b0 + (b1 - b0) * k / bseg
            ring.append(((R + r_out * math.cos(b)) * math.cos(a), (R + r_out * math.cos(b)) * math.sin(a), r_out * math.sin(b)))
        for k in range(bseg, -1, -1):
            b = b0 + (b1 - b0) * k / bseg
            ring.append(((R + r_in * math.cos(b)) * math.cos(a), (R + r_in * math.cos(b)) * math.sin(a), r_in * math.sin(b)))
        rings.append([bm.verts.new(p) for p in ring])
    n = len(rings[0])
    for i in range(seg):
        r0, r1 = rings[i], rings[(i + 1) % seg]
        for k in range(n):
            j = (k + 1) % n
            bm.faces.new((r0[k], r1[k], r1[j], r0[j]))


def flute(verts, seg, depth, cx=0.0, cy=0.0):
    """Cannelle un tour de sommets : un sur deux rentre de depth."""
    for v in verts:
        a = math.atan2(v.co.y - cy, v.co.x - cx)
        k = int(round(a / (TAU / seg))) % 2
        if k == 1:
            v.co.x = cx + (v.co.x - cx) * (1 - depth)
            v.co.y = cy + (v.co.y - cy) * (1 - depth)


# ------------------------------------------------------------------ bonbons
def sweets():
    # gélifié (rayon 1, 1,22 de haut), origine au centre de la base ; grains de sucre
    bm = new_bm()
    lathe(bm, [(1.0, 0), (1.03, 0.25), (0.92, 0.7), (0.62, 1.05), (0.26, 1.2), (0.001, 1.22)], 14)
    fin("Gumdrop__body", bm, HOT, "plastic", True, 400)
    bm = new_bm()
    r_ = random.Random(51)
    for i in range(22):
        a, e = r_.uniform(0, TAU), r_.uniform(0.1, 1.0)
        rr = 1.0 * math.cos(e * 1.25) * 0.98 + 0.03
        z = 0.15 + 1.05 * math.sin(e * 1.35)
        s = r_.uniform(0.04, 0.07)
        v = add_box(bm, -s, -s, -s, s, s, s)
        xform(v, tr(rr * math.cos(a), rr * math.sin(a), min(z, 1.2)) @ rz(a) @ rx(r_.uniform(0, 1.5)))
    fin("Gumdrop__sugar", bm, WHITE, "plastic", False, 400)

    # disque à spirale seul (rayon 1, origine au centre, face vers -Y) : la roue qui tourne
    for i, (nm, col) in enumerate((("a", HOT), ("b", WHITE))):
        bm = new_bm()
        pinwheel(bm, 1.0, 0.24, 4, 0.5, 2.2, i)
        fin("Swirl__" + nm, bm, col, "plastic", True, 900)
    # sucette entière (bâton + disque de rayon 2,6 centré à 7,9), origine au pied
    bm = new_bm()
    tube(bm, (0, 0, 0), (0, 0, 6.2), 0.17, 0.15, 8)
    fin("Lollipop__stick", bm, WHITE, "plastic", True, 60)
    for i, (nm, col) in enumerate((("a", SKY), ("b", WHITE))):
        bm = new_bm()
        v = geo(bm, lambda b: pinwheel(b, 1.0, 0.24, 4, 0.5, 2.2, i))
        xform(v, tr(0, 0, 7.9) @ sc(2.6))
        fin("Lollipop__" + nm, bm, col, "plastic", True, 900)
    # bâton seul (1 de haut, rayon 0,07), origine au pied
    bm = new_bm()
    tube(bm, (0, 0, 0), (0, 0, 1), 0.07, 0.07, 8)
    fin("Stick", bm, WHITE, "plastic", True, 40)

    # confetti et vermicelle
    bm = new_bm()
    v = add_box(bm, -0.26, -0.012, -0.15, 0.26, 0.012, 0.15)
    fin("Confetti", bm, GOLD, "foil", False, 20)
    bm = new_bm()
    pipe(bm, [(-0.3, 0, 0), (-0.22, 0, 0), (0.22, 0, 0), (0.3, 0, 0)], [0.04, 0.1, 0.1, 0.04], 6)
    fin("Sprinkle", bm, PINK, "plastic", True, 60)

    # dragée haricot (1,7 de long), origine au centre
    bm = new_bm()
    v = ball(bm, (0, 0, 0), 0.85, 2, (0.52, 1.0, 0.52))
    for q in v:
        q.co.x += 0.42 * q.co.y * q.co.y - 0.12
    fin("JellyBean", bm, ORANGE, "plastic", True, 400)

    # guimauve (rayon 1,5, 2 de haut), origine au centre de la base
    bm = new_bm()
    lathe(bm, [(1.2, 0), (1.44, 0.1), (1.5, 0.36), (1.5, 1.64), (1.44, 1.9), (1.2, 2.0)], 16)
    fin("Marshmallow", bm, WHITE, "plastic", True, 300)

    # macaron (rayon 1, 0,95 d'épaisseur), origine au centre
    bm = new_bm()
    for s in (-1, 1):
        v = geo(bm, lambda b: lathe(b, [(0.92, 0.1), (1.0, 0.18), (0.96, 0.34), (0.6, 0.47), (0.001, 0.5)], 14))
        if s < 0:
            xform(v, sc(1, 1, -1))
    fin("Macaron__shell", bm, PINK, "plastic", True, 500)
    bm = new_bm()
    lathe(bm, [(0.88, -0.11), (0.94, 0.0), (0.88, 0.11)], 14)
    fin("Macaron__cream", bm, CREAM, "plastic", True, 120)

    # donut debout (grand rayon 1, boudin 0,45, trou face à -Y), origine au centre : un cerceau
    bm = new_bm()
    v = geo(bm, lambda b: torus(b, 1.0, 0.45, 20, 10))
    xform(v, rx(math.pi / 2))
    fin("Donut__dough", bm, BISCUIT, "plastic", True, 500)
    bm = new_bm()
    v = geo(bm, lambda b: torus_band(b, 1.0, 0.5, 0.4, math.pi / 2 - 1.25, math.pi / 2 + 1.25, 20, 6))
    xform(v, rx(math.pi / 2))
    fin("Donut__icing", bm, PINK, "plastic", True, 700)
    bm = new_bm()
    r_ = random.Random(57)
    cols = 16
    for i in range(cols):
        a = TAU * i / cols + r_.uniform(-0.1, 0.1)
        b = math.pi / 2 + r_.uniform(-0.9, 0.9)
        p = Vector(((1.0 + 0.52 * math.cos(b)) * math.cos(a), (1.0 + 0.52 * math.cos(b)) * math.sin(a), 0.52 * math.sin(b)))
        v = add_box(bm, -0.09, -0.025, -0.025, 0.09, 0.025, 0.025)
        xform(v, tr(*p) @ rz(r_.uniform(0, 3.1)))
    xform(bm.verts, rx(math.pi / 2))
    fin("Donut__sprinkles", bm, WHITE, "plastic", False, 250)


def cupcake():
    # cupcake (caissette cannelée 2,6 de haut, dôme jusqu'à 4), origine au centre de la base
    bm = new_bm()
    v = geo(bm, lambda b: lathe(b, [(2.0, 0), (2.8, 2.6)], 24))
    flute(v, 24, 0.07)
    fin("Cupcake__wrapper", bm, SKY, "plastic", False, 120)
    bm = new_bm()
    lathe(bm, [(2.7, 2.5), (3.15, 2.9), (3.0, 3.45), (2.2, 3.85), (0.001, 4.0)], 16)
    fin("Cupcake__cake", bm, BISCUIT, "plastic", True, 200)

    # glaçage à la douille : spirale qui monte (rayon 2,7 à la base, pointe à 3,6), origine à la base
    bm = new_bm()
    pts, rad = [], []
    for i in range(46):
        t = i / 45
        a = TAU * 3.3 * t
        r = 2.05 * (1 - t) ** 0.85
        pts.append((r * math.cos(a), r * math.sin(a), 0.55 + 3.0 * t ** 1.15))
        rad.append(0.78 * (1 - 0.82 * t))
    fluted(bm, pts, rad, 5, 0.3, 0.12)
    fin("Frosting", bm, PINK, "plastic", True, 1100)

    # tronçon de crème (1 de long, axe Y, rayon 0,45), origine au centre : rubans et spirales
    bm = new_bm()
    fluted(bm, [(0, 0.58, 0), (0, 0.2, 0), (0, -0.2, 0), (0, -0.58, 0)], [0.36, 0.46, 0.46, 0.36], 5, 0.28, 0.2)
    fin("FrostingSeg", bm, PINK, "plastic", True, 100)

    # cerise (rayon 0,6) et sa queue, origine au centre du fruit
    bm = new_bm()
    v = ball(bm, (0, 0, 0), 0.6, 2, (1, 1, 0.92))
    fin("Cherry__fruit", bm, RED, "plastic", True, 400)
    bm = new_bm()
    pipe(bm, [(0, 0, 0.5), (0.05, 0, 0.9), (0.2, 0, 1.3), (0.42, 0, 1.55)], [0.05, 0.04, 0.04, 0.06], 5)
    fin("Cherry__stem", bm, LEAF, "plastic", True, 40)


def licorice_mint():
    # tronçon de réglisse torsadée (1 de long, axe Y), origine au centre ; et sa pointe effilée
    bm = new_bm()
    pipe(bm, [(0, 0.56, 0), (0, 0.28, 0), (0, 0, 0), (0, -0.28, 0), (0, -0.56, 0)], 0.32, 4, True, 0.45)
    fin("LicoriceSeg", bm, BLACK, "plastic", False, 60)
    bm = new_bm()
    pipe(bm, [(0, 0.5, 0), (0, 0.1, 0), (0, -0.3, 0), (0, -0.7, 0), (0, -1.2, 0)], [0.32, 0.27, 0.2, 0.12, 0.02], 4, True, 0.45)
    fin("LicoriceTip", bm, BLACK, "plastic", False, 60)

    # feuille de menthe (2,1 de long), origine à la base
    bm = new_bm()
    v = geo(bm, lambda b: slab(b, [(0, 0), (0.45, 0.5), (0.52, 1.1), (0.32, 1.7), (0, 2.1), (-0.32, 1.7), (-0.52, 1.1), (-0.45, 0.5)], -0.04, 0.04))
    pipe(bm, [(0, 0, 0.05), (0, 1.0, 0.07), (0, 1.9, 0.05)], [0.07, 0.05, 0.02], 4)
    for q in bm.verts:
        q.co.z += 0.09 * q.co.y * q.co.y - 0.16 * abs(q.co.x)
    fin("MintLeaf", bm, (0.30, 0.80, 0.45), "plastic", False, 80)

    # bonbon à la menthe (rayon 1, face vers -Y), origine au centre
    for i, (nm, col) in enumerate((("white", WHITE), ("red", RED))):
        bm = new_bm()
        pinwheel(bm, 1.0, 0.42, 6, 0.56, 0.7, i, 0.1, 5)
        fin("Peppermint__" + nm, bm, col, "plastic", True, 900)

    # canne à sucre d'orge (7,3 de haut, crosse vers -Y), rayée, origine au pied
    path = [(0, 0, 6.4 * i / 16) for i in range(17)]
    path += [(0, -0.9 + 0.9 * math.cos(a), 6.4 + 0.9 * math.sin(a)) for a in [math.pi * k / 10 for k in range(1, 11)]]
    for parity, (nm, col) in enumerate((("white", WHITE), ("red", RED))):
        bm = new_bm()
        for s in range(0, len(path) - 2, 2):
            if (s // 2) % 2 == parity:
                pipe(bm, path[s:s + 3], 0.42, 8)
        fin("CandyCane__" + nm, bm, col, "plastic", True, 900)


def sugar():
    # amas de sucre cristal (≈1 de large)
    bm = new_bm()
    r_ = random.Random(53)
    for i in range(5):
        s = r_.uniform(0.22, 0.42)
        v = add_box(bm, -s, -s, -s, s, s, s)
        xform(v, tr(r_.uniform(-0.4, 0.4), r_.uniform(-0.4, 0.4), s * 0.8 + r_.uniform(0, 0.3)) @ rz(r_.uniform(0, 1.5)) @ rx(r_.uniform(0, 0.8)))
    fin("SugarCrystal", bm, (0.86, 0.95, 1.0), "ice", False, 80)

    # sucre candi sur bâton (4,4 de haut), origine au pied
    bm = new_bm()
    tube(bm, (0, 0, 0), (0, 0, 4.3), 0.1, 0.08, 6)
    fin("RockCandy__stick", bm, BISCUIT, "wood", True, 40)
    bm = new_bm()
    r_ = random.Random(54)
    for i in range(14):
        a = TAU * i / 7 + r_.uniform(-0.3, 0.3)
        z = 1.5 + 2.4 * (i / 13)
        crystal(bm, (0.18 * math.cos(a), 0.18 * math.sin(a), z), r_.uniform(0.7, 1.1), r_.uniform(0.2, 0.3), 5, 0.4, (math.cos(a) * 0.55, math.sin(a) * 0.55))
    crystal(bm, (0, 0, 3.6), 1.0, 0.3, 5)
    fin("RockCandy__crystal", bm, PINK, "ice", False, 500)

    # dalle de piste en sucre (3,2 de large, 4 de long sur Y), bordures lumineuses, origine au centre dessous
    bm = new_bm()
    add_box(bm, -1.6, -2.0, 0.0, 1.6, 2.0, 0.2, 0.05)
    fin("TrackSeg__base", bm, (0.93, 0.97, 1.0), "ice", False, 60)
    bm = new_bm()
    for sx in (-1, 1):
        add_box(bm, sx * 1.52 - 0.1, -2.0, 0.2, sx * 1.52 + 0.1, 2.0, 0.34)
    for k in range(4):
        add_box(bm, -0.2, -1.7 + k * 1.0, 0.2, 0.2, -1.3 + k * 1.0, 0.23)
    fin("TrackSeg__edge", bm, PINK, "neon", False, 100)


def gum_caramel():
    # bulle (rayon 1), origine au centre
    bm = new_bm()
    ball(bm, (0, 0, 0), 1.0, 3)
    fin("Bubble", bm, PINK, "plastic", True, 1400)

    # fil de chewing-gum étiré (1 de haut, épais aux bouts), origine en bas
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0, 0, 0.14), (0, 0, 0.38), (0, 0, 0.62), (0, 0, 0.86), (0, 0, 1)], [0.32, 0.15, 0.07, 0.07, 0.15, 0.32], 7)
    fin("GumStrand", bm, PINK, "plastic", True, 100)

    # flaque / éclaboussure à plat (rayon ≈1), origine au centre
    bm = new_bm()
    disc(bm, 0.8, 0.0, 0.07, 18, 0, 0, 0.55, 3.0)
    r_ = random.Random(55)
    for i in range(5):
        a = TAU * i / 5 + 0.4
        disc(bm, r_.uniform(0.12, 0.22), 0.0, 0.06, 8, 1.0 * math.cos(a), 1.0 * math.sin(a))
    fin("Splat", bm, PINK, "plastic", False, 200)

    # colonne de liquide (rayon 1, 1 de haut), ondulée, origine en bas : coulée, jet, sauce
    bm = new_bm()
    prof = [(0.82 + 0.16 * math.sin(i * 1.3), i / 10) for i in range(11)]
    lathe(bm, prof, 10)
    fin("Stream", bm, CARAMEL, "plastic", True, 250)

    # demi-coque (rayon 1, côté +X), origine au centre de la sphère : cocon en deux moitiés
    bm = new_bm()
    sphere_patch(bm, 1.0, 0.9, -math.pi / 2, math.pi / 2, -math.pi / 2 + 0.06, math.pi / 2 - 0.06, 10, 10)
    fin("CocoonHalf", bm, CARAMEL, "plastic", True, 600)

    # éclat de coque courbe (≈1 de large), origine au centre de l'éclat
    bm = new_bm()
    sphere_patch(bm, 1.0, 0.9, -0.42, 0.42, -0.34, 0.34, 3, 3, (0.93, 0, 0))
    for q in bm.verts:
        q.co.y *= 1 + 0.35 * math.sin(q.co.z * 9)
    xform(bm.verts, sc(1.3))
    fin("ShellShard", bm, CARAMEL, "plastic", False, 80)

    # anneau debout (rayon 1, face vers -Y), origine au centre
    bm = new_bm()
    v = geo(bm, lambda b: torus(b, 1.0, 0.06, 36, 5))
    xform(v, rx(math.pi / 2))
    fin("CandyRing", bm, WHITE, "neon", True, 400)


def chocolate():
    # vague de chocolat (8 de large, crête à 5,2 qui déferle vers -Y), origine au centre de la base
    prof = [(4.0, 0), (-2.6, 0), (-1.7, 0.8), (-1.1, 2.2), (-1.6, 3.5), (-2.9, 4.15), (-4.0, 3.6), (-3.6, 4.7), (-1.5, 5.2), (0.5, 4.2), (2.4, 2.2)]
    bm = new_bm()
    secs = []
    for i in range(11):
        x = -4 + 8 * i / 10
        k = 0.62 + 0.38 * math.sin(math.pi * i / 10) ** 0.6 + 0.06 * math.sin(i * 2.1)
        secs.append([(x, y * (0.8 + 0.2 * k) + 0.3 * math.sin(i * 1.7), z * k) for (y, z) in prof])
    loft(bm, secs)
    fin("ChocoWave", bm, CHOC, "plastic", True, 400)

    # tablette (4 × 2,4), origine au centre dessous
    bm = new_bm()
    add_box(bm, -2.0, -1.2, 0.0, 2.0, 1.2, 0.28, 0.05)
    for i in range(3):
        for j in range(2):
            add_box(bm, -1.9 + i * 1.3, -1.1 + j * 1.15, 0.28, -0.75 + i * 1.3, -0.05 + j * 1.15, 0.5, 0.1)
    fin("ChocoBar", bm, CHOC, "plastic", False, 500)

    # goutte (1,4 de haut), origine en bas
    bm = new_bm()
    lathe(bm, [(0.001, 0), (0.36, 0.1), (0.5, 0.42), (0.38, 0.82), (0.14, 1.18), (0.001, 1.4)], 9)
    fin("Drop", bm, CHOC, "plastic", True, 150)

    # barbe à papa (≈2,6 de large), origine au centre ; et son cornet (3 de haut, pointe en bas)
    bm = new_bm()
    r_ = random.Random(56)
    blob(bm, (0, 0, 0), 0.95, 2, 1.0, 0.2, 1.0)
    for i in range(5):
        a = TAU * i / 5
        blob(bm, (0.8 * math.cos(a), 0.8 * math.sin(a), r_.uniform(-0.3, 0.3)), r_.uniform(0.5, 0.72), 2, 1.0, 0.22, i + 2.0)
    fin("CottonPuff", bm, PINK, "fabric", True, 2200)
    bm = new_bm()
    tube(bm, (0, 0, 0), (0, 0, 3), 0.05, 0.9, 10)
    fin("PaperCone", bm, WHITE, "plastic", True, 60)


def berries():
    # fraise (2,1 de haut), origine au centre
    bm = new_bm()
    lathe(bm, [(0.001, -1.1), (0.4, -0.85), (0.85, -0.2), (1.0, 0.4), (0.86, 0.85), (0.4, 1.05), (0.001, 1.05)], 12)
    fin("Strawberry__body", bm, RED, "plastic", True, 300)
    bm = new_bm()
    v = geo(bm, lambda b: slab(b, star(6, 0.95, 0.3), 1.03, 1.1))
    for q in v:
        r = math.hypot(q.co.x, q.co.y)
        q.co.z -= 0.32 * r * r
    tube(bm, (0, 0, 1.05), (0.1, 0, 1.5), 0.08, 0.06, 5)
    fin("Strawberry__leaves", bm, LEAF, "plastic", False, 120)
    bm = new_bm()
    r_ = random.Random(58)
    prof = [(0.4, -0.85), (0.85, -0.2), (1.0, 0.4), (0.86, 0.85)]
    for i in range(20):
        a = TAU * i / 20 * 3.1
        t = (i * 0.618) % 1.0 * 2.99
        k = int(t)
        f = t - k
        r = prof[k][0] + (prof[k + 1][0] - prof[k][0]) * f + 0.02
        z = prof[k][1] + (prof[k + 1][1] - prof[k][1]) * f
        s = 0.055
        v = add_box(bm, -s, -s, -s * 1.5, s, s, s * 1.5)
        xform(v, tr(r * math.cos(a), r * math.sin(a), z) @ rz(a))
    fin("Strawberry__seeds", bm, LEMON, "plastic", False, 300)

    # myrtille (rayon 0,8) et sa couronne, origine au centre
    bm = new_bm()
    ball(bm, (0, 0, 0), 0.8, 2, (1, 1, 0.9))
    fin("Blueberry__body", bm, (0.25, 0.30, 0.75), "plastic", True, 400)
    bm = new_bm()
    slab(bm, star(5, 0.34, 0.16), 0.68, 0.76)
    fin("Blueberry__crown", bm, (0.12, 0.14, 0.42), "plastic", False, 60)

    # framboise (rayon 0,85), origine au centre
    bm = new_bm()
    for i in range(16):
        e = math.acos(1 - 2 * (i + 0.5) / 16)
        a = math.pi * (1 + 5 ** 0.5) * i
        ball(bm, (0.58 * math.sin(e) * math.cos(a), 0.58 * math.sin(e) * math.sin(a), 0.66 * math.cos(e)), 0.3, 1)
    fin("Raspberry", bm, (0.85, 0.12, 0.35), "plastic", True, 1400)

    # couronne d'éclaboussure (rayon 1, 1,1 de haut), origine au centre de la base
    bm = new_bm()
    torus(bm, 0.85, 0.16, 16, 5, 0.12)
    for i in range(10):
        a = TAU * i / 10
        h = 0.8 + 0.3 * (i % 2)
        cone(bm, (0.85 * math.cos(a), 0.85 * math.sin(a), 0.1), (1.25 * math.cos(a), 1.25 * math.sin(a), h), 0.16, 5)
        ball(bm, (1.3 * math.cos(a), 1.3 * math.sin(a), h + 0.1), 0.1, 1)
    fin("SplashCrown", bm, RED, "plastic", True, 1300)


def sundae():
    # boule de glace (rayon 1,5, collerette), origine au centre de la base
    bm = new_bm()
    v = blob(bm, (0, 0, 1.35), 1.5, 3, 1.0, 0.07, 2.0)
    for q in v:
        if q.co.z < 0.05:
            q.co.z = 0.05
    for i in range(16):
        a = TAU * i / 16
        rr = 1.45 + 0.14 * math.sin(i * 2.3)
        ball(bm, (rr * math.cos(a), rr * math.sin(a), 0.32 + 0.08 * math.sin(i * 1.7)), 0.34, 1)
    fin("Scoop", bm, PINK, "plastic", True, 2800)

    # nappage qui coule sur une boule (même origine que Scoop)
    bm = new_bm()
    prof = []
    for i in range(7):
        lat = 0.5 + (math.pi / 2 - 0.5) * i / 6
        prof.append((max(0.001, 1.58 * math.cos(lat)), 1.35 + 1.58 * math.sin(lat)))
    lathe(bm, prof, 16)
    for i in range(8):
        a = TAU * i / 8 + 0.2
        ln = 0.5 + 0.5 * ((i * 0.618) % 1)
        pts = []
        for k in range(5):
            lat = 0.55 - ln * k / 4
            pts.append((1.6 * math.cos(lat) * math.cos(a), 1.6 * math.cos(lat) * math.sin(a), 1.35 + 1.6 * math.sin(lat)))
        pipe(bm, pts, [0.3, 0.26, 0.22, 0.2, 0.24], 6)
    fin("SauceCap", bm, CHOC, "plastic", True, 900)

    # coupe (bord à 4,6, rayon 4), origine au centre du pied
    bm = new_bm()
    lathe(bm, [(1.7, 0), (1.8, 0.16), (0.42, 0.36), (0.32, 1.0), (1.4, 1.6), (3.6, 3.4), (4.0, 4.6), (3.82, 4.6), (3.4, 3.5), (1.2, 1.9), (0.001, 1.8)], 18)
    fin("SundaeCup", bm, (0.80, 0.92, 1.0), "ice", True, 500)

    # gaufrette en éventail (3 de haut), debout face à -Y, origine à la pointe en bas
    bm = new_bm()
    v = geo(bm, lambda b: slab(b, [(0, 0), (1.25, 2.6), (0.9, 3.0), (0, 3.15), (-0.9, 3.0), (-1.25, 2.6)], -0.07, 0.07))
    for k in range(5):
        a = -0.4 + 0.2 * k
        tube(bm, (0, 0.3, 0.07), (math.sin(a) * 3.0, math.cos(a) * 3.0, 0.07), 0.035, 0.035, 4)
    xform(bm.verts, rx(math.pi / 2) @ sc(1, 1, 1))
    fin("Wafer", bm, BISCUIT, "plastic", False, 120)

    # cigarette russe (4 de haut), origine en bas
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0, 0, 1.33), (0, 0, 2.66), (0, 0, 4)], 0.26, 8, True, 0.5)
    fin("WaferRoll", bm, BISCUIT, "plastic", False, 80)


def gobstopper():
    # gobstopper (rayon 1) en trois jeux de bandes, origine au centre
    bands = 9
    for c, nm in enumerate(("a", "b", "c")):
        bm = new_bm()
        for k in range(c, bands, 3):
            l0 = -math.pi / 2 + math.pi * k / bands
            l1 = -math.pi / 2 + math.pi * (k + 1) / bands
            prof = []
            for i in range(5):
                lat = l0 + (l1 - l0) * i / 4
                prof.append((max(0.001, math.cos(lat)), math.sin(lat)))
            lathe(bm, prof, 20)
        fin("Gobstopper__" + nm, bm, (RED, LEMON, SKY)[c], "plastic", True, 700)


def soda():
    # bouteille de soda (9,2 de haut, rayon 1,6), origine au centre du fond
    bm = new_bm()
    lathe(bm, [(1.45, 0), (1.6, 0.3), (1.6, 4.6), (1.45, 5.4), (0.62, 7.4), (0.5, 8.4), (0.58, 8.5), (0.58, 8.8)], 16)
    fin("SodaBottle__body", bm, (0.26, 0.12, 0.06), "plastic", True, 300)
    bm = new_bm()
    lathe(bm, [(1.6, 1.6), (1.65, 1.63), (1.65, 3.97), (1.6, 4.0)], 16)
    fin("SodaBottle__label", bm, RED, "plastic", True, 150)
    bm = new_bm()
    v = geo(bm, lambda b: lathe(b, [(0.66, 8.7), (0.7, 8.78), (0.66, 9.12), (0.5, 9.2)], 16))
    flute(v, 16, 0.06)
    fin("SodaBottle__cap", bm, GOLD, "metal", False, 150)

    # capsule seule (rayon 1), origine au centre
    bm = new_bm()
    v = geo(bm, lambda b: lathe(b, [(1.06, -0.25), (1.0, -0.05), (0.94, 0.2), (0.7, 0.25)], 20))
    flute(v, 20, 0.07)
    fin("BottleCap", bm, GOLD, "metal", False, 150)

    # panache de mousse (≈3 de large), origine au centre de la base
    bm = new_bm()
    r_ = random.Random(59)
    blob(bm, (0, 0, 0.9), 1.1, 2, 0.9, 0.2, 3.0)
    for i in range(6):
        a = TAU * i / 6
        blob(bm, (0.95 * math.cos(a), 0.95 * math.sin(a), 0.5 + r_.uniform(-0.1, 0.3)), r_.uniform(0.55, 0.8), 2, 0.9, 0.2, i + 5.0)
    fin("Foam", bm, WHITE, "plastic", True, 2400)

    # plateforme gaufrée (rayon 1, 0,24 de haut), origine au centre dessous
    bm = new_bm()
    disc(bm, 1.0, 0.0, 0.16, 24)
    n = 7
    for i in range(n):
        for j in range(n):
            x, y = -0.78 + 1.56 * i / (n - 1), -0.78 + 1.56 * j / (n - 1)
            if math.hypot(x, y) < 0.86:
                add_box(bm, x - 0.09, y - 0.09, 0.16, x + 0.09, y + 0.09, 0.24)
    torus(bm, 0.95, 0.06, 24, 4, 0.18)
    fin("WaferPad", bm, BISCUIT, "plastic", False, 900)


def royal():
    # étage de gâteau (rayon 5, 3 de haut), origine au centre de la base
    bm = new_bm()
    lathe(bm, [(5.0, 0), (5.0, 3.0)], 28)
    fin("CakeTier__sponge", bm, (0.99, 0.86, 0.90), "plastic", True, 120)
    bm = new_bm()
    lathe(bm, [(5.1, 2.5), (5.16, 2.85), (5.0, 3.12), (0.001, 3.16)], 28)
    for i in range(14):
        a = TAU * i / 14
        ln = 0.7 + 0.9 * ((i * 0.618) % 1)
        pipe(bm, [(5.08 * math.cos(a), 5.08 * math.sin(a), 2.7), (5.1 * math.cos(a), 5.1 * math.sin(a), 2.7 - ln * 0.6), (5.1 * math.cos(a), 5.1 * math.sin(a), 2.7 - ln)], [0.34, 0.3, 0.36], 6)
    fin("CakeTier__icing", bm, WHITE, "plastic", True, 900)
    bm = new_bm()
    for i in range(28):
        a = TAU * i / 28
        ball(bm, (5.1 * math.cos(a), 5.1 * math.sin(a), 0.26), 0.26, 1)
    for i in range(14):
        a = TAU * (i + 0.5) / 14
        ball(bm, (4.4 * math.cos(a), 4.4 * math.sin(a), 3.38), 0.34, 1, (1, 1, 0.8))
    fin("CakeTier__pearls", bm, GOLD, "foil", True, 3600)

    # bougie (1,3 de haut) et flamme, origine au pied
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0, 0, 0.6), (0, 0, 1.2)], 0.13, 4, True, 0.8)
    fin("Candle__wax", bm, SKY, "plastic", False, 40)
    bm = new_bm()
    lathe(bm, [(0.001, 1.24), (0.13, 1.36), (0.11, 1.56), (0.001, 1.86)], 7)
    fin("Candle__flame", bm, (1.0, 0.75, 0.25), "neon", True, 80)

    # ruban drapé (10 de long, creux de 2), origine au milieu de la corde
    bm = new_bm()
    secs = []
    for i in range(17):
        x = -5 + 10 * i / 16
        z = -2.0 * (1 - ((i - 8) / 8) ** 2)
        secs.append([(x, -0.05, z - 0.42), (x, 0.05, z - 0.42), (x, 0.05, z + 0.42), (x, -0.05, z + 0.42)])
    loft(bm, secs)
    fin("Ribbon", bm, HOT, "fabric", True, 200)

    # nœud (≈3 de large), face vers -Y, origine au centre
    bm = new_bm()
    for sx in (-1, 1):
        v = geo(bm, lambda b: torus(b, 0.62, 0.2, 14, 6, 0.0, 0.0, TAU, 1.7))
        xform(v, tr(sx * 0.85, 0, 0) @ rx(math.pi / 2) @ sc(1.25, 0.8, 1))
        v = geo(bm, lambda b: slab(b, [(0, 0), (0.42, -1.5), (0.1, -1.25), (-0.2, -1.6), (-0.3, -0.1)], -0.05, 0.05))
        xform(v, tr(sx * 0.2, 0, -0.1) @ rx(math.pi / 2) @ sc(1, 1, 1) @ rz(sx * 0.45) @ sc(sx, 1, 1))
    ball(bm, (0, 0, 0), 0.36, 1, (1, 0.8, 1))
    fin("Bow", bm, HOT, "fabric", True, 700)


def build():
    sweets()
    cupcake()
    licorice_mint()
    sugar()
    gum_caramel()
    chocolate()
    berries()
    sundae()
    gobstopper()
    soda()
    royal()

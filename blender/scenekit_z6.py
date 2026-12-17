# Scènes signature - zone 6, Ruines oubliées : blocs et arche, colonnes et fronton, obélisque,
# lianes, scarabée, totems, idole de jade, roues de pierre, pierre de soleil, gargouille, chacals,
# obsidienne, coffre et reliques, pharaon, sarcophage, colosse, géant de cendres, cadran et sablier.
# Les statues regardent vers -Y (devant) ; dans le jeu on les tourne de 180° pour faire face à la caméra.
import math, random
import bmesh
from mathutils import Vector, Matrix, noise
from scenekit import *

STONE = (0.62, 0.58, 0.50)
STONE_D = (0.44, 0.41, 0.37)
SANDST = (0.78, 0.66, 0.46)
MOSS = (0.33, 0.50, 0.24)
VINE = (0.20, 0.40, 0.16)
LEAFC = (0.30, 0.62, 0.22)
GOLD = (0.95, 0.72, 0.22)
PALEGOLD = (1.0, 0.88, 0.55)
BRONZE = (0.62, 0.42, 0.20)
LAPIS = (0.12, 0.25, 0.62)
TURQ = (0.20, 0.78, 0.74)
JADE = (0.24, 0.62, 0.42)
OBSID = (0.10, 0.08, 0.14)
ASH = (0.22, 0.21, 0.22)
EMBER = (1.0, 0.45, 0.12)
SUN = (1.0, 0.80, 0.30)
LINEN = (0.90, 0.84, 0.68)
CLAY = (0.72, 0.40, 0.24)
WOOD = (0.36, 0.22, 0.12)
SKIN = (0.80, 0.62, 0.36)
DARK = (0.09, 0.09, 0.11)
TAU = 2 * math.pi
_fin = fin


def fin(name, bm, color, mat="plastic", smooth=False, budget=4000):
    """Budgets de ce fichier : estimation, tolérance x2."""
    return _fin(name, bm, color, mat, smooth, budget * 2)


# ------------------------------------------------------------------ outils
def standing(bm, outline, th, m=None):
    """Plaque debout dans le plan XZ (contour (x, z)), épaisseur th de part et d'autre de y = 0."""
    v = geo(bm, lambda b: slab(b, outline, -th, th))
    xform(v, rx(math.pi / 2))
    if m is not None:
        xform(v, m)
    return v


def bx(bm, c, s, bevel=0.0, m=None):
    """Boîte par son centre et sa taille."""
    v = geo(bm, lambda b: add_box(b, c[0] - s[0] / 2, c[1] - s[1] / 2, c[2] - s[2] / 2, c[0] + s[0] / 2, c[1] + s[1] / 2, c[2] + s[2] / 2, bevel))
    if m is not None:
        xform(v, m)
    return v


def roughen(verts, amt, seed=0.0, freq=0.9):
    """Bosselle des sommets (pierre usée) ; deux sommets au même endroit bougent ensemble."""
    off = Vector((seed * 3.7, seed * 1.3, seed * 5.1))
    for v in verts:
        p = v.co * freq + off
        v.co += Vector((noise.noise(p), noise.noise(p + Vector((7.1, 0, 0))), noise.noise(p + Vector((0, 3.3, 9.2))))) * amt


def chip(bm, co, no):
    """Tranche tout ce qui dépasse du plan (coin cassé) et referme."""
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, dist=0.0001, plane_co=co, plane_no=no, clear_outer=True)
    edges = [e for e in bm.edges if e.is_boundary]
    if edges:
        bmesh.ops.holes_fill(bm, edges=edges, sides=0)


def revolve(bm, prof, seg=16, m=None):
    """Profil fermé (rayon, z) tourné autour de Z : anneaux, jantes."""
    def f(b):
        rings = [[b.verts.new((r * math.cos(TAU * k / seg), r * math.sin(TAU * k / seg), z)) for (r, z) in prof] for k in range(seg)]
        n = len(prof)
        for k in range(seg):
            r0, r1 = rings[k], rings[(k + 1) % seg]
            for i in range(n):
                j = (i + 1) % n
                b.faces.new((r0[i], r1[i], r1[j], r0[j]))

    v = geo(bm, f)
    if m is not None:
        xform(v, m)
    return v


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


def flute(verts, seg, depth, cx=0.0, cy=0.0):
    """Cannelle un tour de sommets : un sur deux rentre de depth."""
    for v in verts:
        a = math.atan2(v.co.y - cy, v.co.x - cx)
        if int(round(a / (TAU / seg))) % 2 == 1:
            v.co.x = cx + (v.co.x - cx) * (1 - depth)
            v.co.y = cy + (v.co.y - cy) * (1 - depth)


def band(bm, outer, inner, z0, z1):
    """Anneau plein entre deux contours (x, y) de même nombre de points, de z0 à z1."""
    n = len(outer)
    o0 = [bm.verts.new((x, y, z0)) for (x, y) in outer]
    o1 = [bm.verts.new((x, y, z1)) for (x, y) in outer]
    i0 = [bm.verts.new((x, y, z0)) for (x, y) in inner]
    i1 = [bm.verts.new((x, y, z1)) for (x, y) in inner]
    for k in range(n):
        j = (k + 1) % n
        bm.faces.new((o0[k], o0[j], o1[j], o1[k]))
        bm.faces.new((i0[k], i1[k], i1[j], i0[j]))
        bm.faces.new((o1[k], o1[j], i1[j], i1[k]))
        bm.faces.new((o0[k], i0[k], i0[j], o0[j]))


# ------------------------------------------------------------------ ruines
def ruins():
    # blocs de pierre taillée, un coin cassé ; origine au centre
    for i, (sx, sy, sz) in enumerate(((2.0, 1.2, 1.2), (1.4, 1.4, 1.0), (2.6, 1.0, 0.7))):
        bm = new_bm()
        add_box(bm, -sx / 2, -sy / 2, -sz / 2, sx / 2, sy / 2, sz / 2, 0.09)
        roughen(bm.verts, 0.06, 11.0 + i)
        for q in bm.verts:  # un coin cassé
            if q.co.x > sx * 0.3 and q.co.z > sz * 0.15 and q.co.y < 0:
                q.co += Vector((-0.28, 0.16, -0.26))
        fin("RuinBlock_%d" % (i + 1), bm, STONE, "rock", False, 120)

    # claveau d'une arche (rayons 3,4 à 4,6, 20° d'ouverture, 1,4 d'épaisseur) : l'origine est le centre de
    # l'arche et la pierre est en haut (clef) ; on tourne autour de l'axe avant-arrière pour poser les autres
    bm = new_bm()
    a0, a1 = math.radians(80.7), math.radians(99.3)
    standing(bm, [(3.4 * math.cos(a0), 3.4 * math.sin(a0)), (4.6 * math.cos(a0), 4.6 * math.sin(a0)), (4.6 * math.cos(a1), 4.6 * math.sin(a1)), (3.4 * math.cos(a1), 3.4 * math.sin(a1))], 0.7)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.07, segments=1, affect="EDGES", profile=0.5)
    roughen(bm.verts, 0.04, 14.0)
    fin("Voussoir", bm, STONE, "rock", False, 120)

    # colonne (8,8 de haut, socle 2,3), origine au centre de la base
    bm = new_bm()
    add_box(bm, -1.15, -1.15, 0, 1.15, 1.15, 0.4, 0.05)
    lathe(bm, [(1.0, 0.4), (1.05, 0.55), (0.9, 0.7), (0.82, 0.8)], 16)
    v = geo(bm, lambda b: lathe(b, [(0.8, 0.8), (0.74, 4.2), (0.68, 7.7)], 16))
    flute(v, 16, 0.1)
    lathe(bm, [(0.7, 7.7), (0.78, 7.85), (0.95, 8.2), (1.05, 8.35)], 16)
    add_box(bm, -1.15, -1.15, 8.35, 1.15, 1.15, 8.8, 0.05)
    fin("Column", bm, STONE, "rock", False, 700)

    # colonne brisée (≈4 de haut), origine au centre de la base
    bm = new_bm()
    add_box(bm, -1.15, -1.15, 0, 1.15, 1.15, 0.4, 0.05)
    lathe(bm, [(1.0, 0.4), (1.05, 0.55), (0.9, 0.7), (0.82, 0.8)], 16)
    v = geo(bm, lambda b: lathe(b, [(0.8, 0.8), (0.77, 2.5), (0.75, 4.0)], 16))
    flute(v, 16, 0.1)
    r_ = random.Random(61)
    for q in v:
        if q.co.z > 3.9:
            q.co.z += r_.uniform(-1.0, 0.35)
    fin("ColumnBroken", bm, STONE, "rock", False, 500)

    # linteau (11 de long, 1,4 de haut) avec corniche et denticules, origine au centre dessous
    bm = new_bm()
    add_box(bm, -5.5, -0.75, 0, 5.5, 0.75, 1.0, 0.05)
    add_box(bm, -5.75, -0.92, 1.0, 5.75, 0.92, 1.4, 0.05)
    for i in range(22):
        x = -5.25 + i * 0.5
        for sy in (-1, 1):
            add_box(bm, x - 0.13, sy * 0.8 - 0.07, 0.72, x + 0.13, sy * 0.8 + 0.07, 1.0)
    fin("Lintel", bm, STONE, "rock", False, 900)

    # fronton (11,6 de large, 2,9 de haut) et son emblème solaire, origine au centre dessous
    bm = new_bm()
    standing(bm, [(-5.7, 0), (5.7, 0), (0, 2.6)], 0.62)
    add_box(bm, -5.85, -0.86, 0, 5.85, 0.86, 0.3, 0.04)
    L = math.hypot(5.7, 2.6) + 0.15
    ang = math.atan2(2.6, 5.7)
    bx(bm, (L / 2, 0, 0.16), (L, 1.72, 0.32), 0.04, tr(-5.85, 0, 0.0) @ ry(-ang))
    bx(bm, (L / 2, 0, -0.16), (L, 1.72, 0.32), 0.04, tr(5.85, 0, 0.0) @ ry(math.pi + ang))
    fin("Pediment__stone", bm, STONE, "rock", False, 200)
    bm = new_bm()
    geo(bm, lambda b: lathe(b, [(0.7, 0), (0.7, 0.14)], 16), tr(0, -0.6, 1.05) @ rx(math.pi / 2))
    for i in range(8):
        a = TAU * i / 8
        standing(bm, [(-0.16, 0.85), (0.16, 0.85), (0, 1.35)], 0.05, tr(0, -0.68, 1.05) @ ry(a))
    fin("Pediment__gold", bm, GOLD, "foil", False, 200)

    # marches (10 de large, 3 marches de 0,4), origine au centre arrière dessous ; elles descendent vers -Y
    bm = new_bm()
    for i in range(3):
        add_box(bm, -5, -0.8 * (3 - i), 0.4 * i, 5, 0, 0.4 * (i + 1), 0.04)
    fin("Steps", bm, STONE, "rock", False, 150)

    # obélisque (7,4 de haut) : fût, pyramidion doré, glyphes lumineux sur la face avant
    bm = new_bm()
    add_box(bm, -0.9, -0.9, 0, 0.9, 0.9, 0.5, 0.05)
    lathe(bm, [(0.65 * 1.4142, 0.5), (0.42 * 1.4142, 6.4)], 4, rot=math.pi / 4)
    fin("Obelisk__stone", bm, SANDST, "rock", False, 100)
    bm = new_bm()
    lathe(bm, [(0.43 * 1.4142, 6.4), (0.001, 7.4)], 4, rot=math.pi / 4)
    fin("Obelisk__tip", bm, GOLD, "foil", False, 30)
    bm = new_bm()
    for i in range(6):
        z = 1.3 + i * 0.85
        half = 0.65 - (0.65 - 0.42) * (z - 0.5) / 5.9
        w = (0.26, 0.12, 0.2, 0.3, 0.1, 0.22)[i]
        add_box(bm, -w, -half - 0.03, z - 0.16, w, -half + 0.02, z + 0.16)
        if i % 2 == 0:
            add_box(bm, -0.05, -half - 0.03, z + 0.24, 0.05, -half + 0.02, z + 0.5)
    fin("Obelisk__glyphs", bm, TURQ, "neon", False, 150)

    # glyphes flottants (≈1,6 de large), dans le plan XZ, origine au centre
    bm = new_bm()  # œil
    pts = [(0.8 * math.cos(a), 0, 0.38 * math.sin(a)) for a in [TAU * i / 14 for i in range(15)]]
    pipe(bm, pts, 0.07, 5)
    ball(bm, (0, 0, 0), 0.2, 1, (1, 0.4, 1))
    pipe(bm, [(-0.2, 0, -0.42), (-0.5, 0, -0.8)], 0.06, 5)
    fin("Glyph_1", bm, TURQ, "neon", False, 250)
    bm = new_bm()  # spirale
    pts = [((0.12 + 0.105 * i) * math.cos(i * 0.62), 0, (0.12 + 0.105 * i) * math.sin(i * 0.62)) for i in range(7 * 3)]
    pts = [(x * 0.36, y, z * 0.36) for (x, y, z) in pts]
    pipe(bm, pts, 0.07, 5)
    fin("Glyph_2", bm, TURQ, "neon", False, 250)
    bm = new_bm()  # trident et barres
    pipe(bm, [(0, 0, -0.8), (0, 0, 0.8)], 0.07, 5)
    pipe(bm, [(-0.55, 0, 0.75), (-0.5, 0, 0.1), (0, 0, -0.1), (0.5, 0, 0.1), (0.55, 0, 0.75)], 0.07, 5)
    pipe(bm, [(-0.4, 0, -0.5), (0.4, 0, -0.5)], 0.07, 5)
    fin("Glyph_3", bm, TURQ, "neon", False, 150)

    # dalle de pavage irrégulière (rayon ≈1, 0,3 d'épaisseur), origine au centre dessous
    bm = new_bm()
    r_ = random.Random(62)
    slab(bm, [((0.85 + r_.uniform(0, 0.25)) * math.cos(TAU * i / 6 + 0.2), (0.85 + r_.uniform(0, 0.25)) * math.sin(TAU * i / 6 + 0.2)) for i in range(6)], 0, 0.3)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.05, segments=1, affect="EDGES", profile=0.5)
    fin("PavingStone", bm, STONE, "rock", False, 80)

    # brasero (2,05 de haut) : trépied et vasque, braises ; origine au centre dessous
    bm = new_bm()
    for i in range(3):
        a = TAU * i / 3 + 0.5
        pipe(bm, [(0.95 * math.cos(a), 0.95 * math.sin(a), 0), (0.5 * math.cos(a), 0.5 * math.sin(a), 1.0), (0.42 * math.cos(a), 0.42 * math.sin(a), 1.5)], [0.09, 0.07, 0.07], 5)
    torus(bm, 0.55, 0.05, 12, 4, 0.9)
    lathe(bm, [(0.4, 1.4), (0.9, 1.6), (1.1, 2.0), (1.0, 2.05), (0.8, 1.76), (0.001, 1.6)], 12)
    fin("Brazier__bowl", bm, BRONZE, "metal", False, 300)
    bm = new_bm()
    ball(bm, (0, 0, 1.82), 0.82, 1, (1, 1, 0.3))
    fin("Brazier__coals", bm, EMBER, "neon", False, 100)


# ------------------------------------------------------------------ lianes
def vines():
    # brin de liane : 1 de haut sur Z, diamètre 1 (on l'étire entre deux points), origine en bas
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0.1, 0.05, 0.25), (-0.08, 0.07, 0.5), (0.08, -0.06, 0.75), (0, 0, 1)], [0.42, 0.36, 0.42, 0.36, 0.42], 6)
    ball(bm, (0.1, 0.05, 0.25), 0.5, 1, (1, 1, 0.12))
    ball(bm, (0.08, -0.06, 0.75), 0.5, 1, (1, 1, 0.12))
    fin("VineSeg", bm, VINE, "plastic", False, 200)

    # feuille (1,6 de haut), debout dans XZ, origine au pétiole
    bm = new_bm()
    standing(bm, [(0, 0), (0.42, 0.25), (0.6, 0.75), (0.34, 1.25), (0, 1.6), (-0.34, 1.25), (-0.6, 0.75), (-0.42, 0.25)], 0.035)
    pipe(bm, [(0, 0, 0), (0, -0.02, 1.5)], [0.05, 0.02], 4)
    fin("VineLeaf", bm, LEAFC, "plastic", False, 60)

    # liane enroulée : hélice d'axe Z (rayon 1, hauteur 1, 2,5 tours) et ses feuilles, origine au centre bas
    bm = new_bm()
    pts = []
    for i in range(61):
        t = i / 60
        a = TAU * 2.5 * t
        pts.append((math.cos(a), math.sin(a), t))
    pipe(bm, pts, 0.06, 5)
    fin("VineCoil__stem", bm, VINE, "plastic", True, 700)
    bm = new_bm()
    for i in range(10):
        t = (i + 0.5) / 10
        a = TAU * 2.5 * t
        v = geo(bm, lambda b: slab(b, [(0, 0), (0.1, 0.07), (0.22, 0.02), (0.3, -0.02), (0.2, -0.08), (0.08, -0.07)], -0.008, 0.008))
        xform(v, tr(math.cos(a), math.sin(a), t) @ rz(a + (0.5 if i % 2 else -0.5)) @ ry(-0.5 if i % 2 else 0.5))
    fin("VineCoil__leaves", bm, LEAFC, "plastic", False, 200)

    # fleur de jungle (rayon ≈1), six pétales ouverts vers +Z, cœur ; origine au centre de la base
    bm = new_bm()
    for i in range(6):
        v = geo(bm, lambda b: slab(b, [(0.1, -0.16), (0.55, -0.34), (1.0, -0.2), (1.15, 0), (1.0, 0.2), (0.55, 0.34), (0.1, 0.16)], -0.03, 0.03))
        xform(v, rz(TAU * i / 6) @ ry(-0.5))
    fin("Blossom__petals", bm, (0.95, 0.35, 0.50), "plastic", False, 200)
    bm = new_bm()
    ball(bm, (0, 0, 0.14), 0.26, 1)
    for i in range(5):
        a = TAU * i / 5
        pipe(bm, [(0, 0, 0.2), (0.22 * math.cos(a), 0.22 * math.sin(a), 0.62)], [0.035, 0.05], 4)
    fin("Blossom__heart", bm, SUN, "neon", False, 200)


# ------------------------------------------------------------------ scarabée
def scarab():
    # scarabée (≈3,9 de long, tête vers -Y), origine au centre du corps
    D = tr(0, 0, -0.45)
    bm = new_bm()
    ball(bm, (0, -0.55, 0.45), 0.75, 3, (1.0, 0.7, 0.55))
    ball(bm, (0, -1.25, 0.38), 0.42, 3, (1.1, 0.8, 0.6))
    ball(bm, (0, 0.55, 0.38), 0.9, 3, (0.95, 1.25, 0.42))
    for sx in (-1, 1):
        cone(bm, (sx * 0.2, -1.5, 0.4), (sx * 0.36, -2.05, 0.52), 0.1, 5)
        for j, (y, dy) in enumerate(((-0.6, -0.5), (0.1, 0.1), (0.8, 0.6))):
            pipe(bm, [(sx * 0.6, y, 0.32), (sx * 1.3, y + dy, 0.6), (sx * 1.7, y + dy * 1.7, 0.02)], [0.1, 0.08, 0.04], 5)
    xform(bm.verts, D)
    fin("Scarab__body", bm, GOLD, "foil", True, 1400)
    bm = new_bm()
    for sx in (-1, 1):
        v = ball(bm, (0, 0.6, 0.5), 1.0, 3, (1.0, 1.3, 0.55))
        for q in v:
            if q.co.x * sx < 0.04:
                q.co.x = sx * 0.04
    xform(bm.verts, D)
    fin("Scarab__shell", bm, LAPIS, "foil", True, 700)
    bm = new_bm()
    ball(bm, (0, -0.55, 0.88), 0.2, 1)
    for sx in (-1, 1):
        ball(bm, (sx * 0.3, -1.45, 0.5), 0.09, 1)
    xform(bm.verts, D)
    fin("Scarab__gem", bm, TURQ, "neon", True, 250)

    # aile translucide (3 de long), à plat dans XY, de l'origine (attache) vers +X ; l'autre est la même
    # retournée de 180° autour de l'axe avant-arrière
    bm = new_bm()
    slab(bm, [(0, -0.15), (1.2, -0.5), (2.6, -0.3), (3.0, 0.2), (2.2, 0.7), (0.9, 0.6), (0, 0.15)], -0.02, 0.02)
    fin("ScarabWing", bm, (0.55, 0.92, 0.90), "ice", False, 30)


# ------------------------------------------------------------------ totems
def totem():
    # totem à trois têtes (≈7,2 de haut, face vers -Y), origine au centre de la base
    bm = new_bm()
    bx(bm, (0, 0, 0.2), (2.2, 2.2, 0.4), 0.06)
    bx(bm, (0, 0, 1.5), (2.0, 1.8, 2.2), 0.12)
    bx(bm, (0, -0.92, 2.05), (2.1, 0.26, 0.3), 0.05)
    bx(bm, (0, -1.02, 1.55), (0.44, 0.36, 0.9), 0.06)
    bx(bm, (0, -0.94, 0.78), (1.4, 0.18, 0.34), 0.04)
    bx(bm, (0, 0, 3.65), (1.8, 1.7, 2.1), 0.12)
    for sx in (-1, 1):
        standing(bm, [(sx * 0.8, 3.2), (sx * 2.3, 3.6), (sx * 2.5, 4.4), (sx * 1.6, 4.1), (sx * 0.8, 4.3)], 0.18)
    cone(bm, (0, -0.85, 3.75), (0, -1.75, 3.3), 0.36, 4)
    bx(bm, (0, 0, 5.5), (1.6, 1.5, 1.6), 0.12)
    standing(bm, [(-0.9, 6.2), (0.9, 6.2), (0.6, 7.0), (0.2, 6.6), (0, 7.2), (-0.2, 6.6), (-0.6, 7.0)], 0.2)
    bx(bm, (0, -0.8, 5.25), (0.3, 0.3, 0.6), 0.05)
    roughen(bm.verts, 0.03, 21.0)
    fin("Totem__stone", bm, STONE, "rock", False, 500)
    bm = new_bm()
    bx(bm, (0, 0, 2.62), (2.08, 1.88, 0.2))
    bx(bm, (0, 0, 4.72), (1.88, 1.78, 0.2))
    bx(bm, (0, 0, 0.42), (2.08, 1.88, 0.14))
    for sx in (-1, 1):
        bx(bm, (sx * 0.62, -0.92, 1.12), (0.3, 0.1, 0.3))
        standing(bm, [(sx * 1.2, 3.55), (sx * 2.1, 3.8), (sx * 2.2, 4.15), (sx * 1.3, 3.95)], 0.2)
    fin("Totem__paint", bm, (0.80, 0.26, 0.18), "plastic", False, 200)
    bm = new_bm()
    for sx in (-1, 1):
        bx(bm, (sx * 0.5, -0.93, 1.62), (0.36, 0.1, 0.26))
        bx(bm, (sx * 0.42, -0.88, 3.98), (0.3, 0.1, 0.3))
        bx(bm, (sx * 0.4, -0.78, 5.75), (0.28, 0.1, 0.22))
    fin("Totem__eyes", bm, TURQ, "neon", False, 100)


# ------------------------------------------------------------------ idole de jade
def idol():
    # idole assise (≈6,2 de haut, 6 de large, face vers -Y) sur son socle, origine au centre de la base
    bm = new_bm()
    add_box(bm, -3, -2.3, 0, 3, 2.3, 0.5, 0.06)
    add_box(bm, -2.6, -2.0, 0.5, 2.6, 2.0, 0.9, 0.06)
    fin("Idol__base", bm, STONE, "rock", False, 100)
    bm = new_bm()
    for sx in (-1, 1):
        ball(bm, (sx * 1.2, -0.5, 1.42), 1.0, 3, (1.5, 1.2, 0.55))
        ball(bm, (sx * 0.5, -1.45, 1.3), 0.42, 1, (1.3, 0.9, 0.7))
        ball(bm, (sx * 1.15, -0.05, 4.5), 0.45, 1, (0.4, 0.6, 1.4))
        pipe(bm, [(sx * 1.4, 0, 3.45), (sx * 2.0, -0.4, 2.45), (sx * 1.35, -1.2, 1.95)], [0.44, 0.4, 0.34], 7)
        ball(bm, (sx * 1.35, -1.25, 1.95), 0.4, 1)
    ball(bm, (0, 0.1, 2.6), 1.5, 3, (1.05, 0.9, 1.15))
    ball(bm, (0, -0.1, 4.6), 1.15, 3, (1.05, 1.0, 1.0))
    ball(bm, (0, -1.2, 4.45), 0.2, 1, (1, 1, 1.3))
    ball(bm, (0, 0, 5.78), 0.45, 1)
    bx(bm, (0, -1.08, 4.02), (0.6, 0.1, 0.08))
    fin("Idol__jade", bm, JADE, "foil", True, 2200)
    bm = new_bm()
    geo(bm, lambda b: torus(b, 1.0, 0.15, 16, 6), tr(0, 0, 3.72) @ sc(1.0, 0.92, 1.0))
    geo(bm, lambda b: torus(b, 1.06, 0.12, 16, 6), tr(0, -0.05, 5.15) @ sc(1.0, 0.95, 1.0))
    ball(bm, (0, -1.4, 2.7), 0.26, 1)
    for sx in (-1, 1):
        geo(bm, lambda b: torus(b, 0.2, 0.06, 8, 4), tr(sx * 1.2, -0.1, 3.75) @ rx(math.pi / 2))
        geo(bm, lambda b: torus(b, 0.42, 0.1, 10, 4), tr(sx * 1.5, -1.0, 2.1) @ ry(sx * 0.9) @ rx(0.9))
    fin("Idol__gold", bm, GOLD, "foil", True, 700)
    # un œil (amande, 0,84 de large), origine au centre ; sur l'idole : (±0,45, -1,06, 4,75)
    bm = new_bm()
    ball(bm, (0, 0, 0), 1.0, 3, (0.42, 0.12, 0.2))
    fin("IdolEye", bm, (0.5, 1.0, 0.6), "neon", True, 350)


# ------------------------------------------------------------------ roues de pierre
def wheels():
    # roue de char (rayon 2,05, 0,7 d'épaisseur, axe avant-arrière), origine au centre
    S = rx(math.pi / 2)
    bm = new_bm()
    revolve(bm, [(1.5, -0.35), (2.0, -0.35), (2.05, 0), (2.0, 0.35), (1.5, 0.35)], 20)
    for i in range(4):
        bx(bm, (0, 0, 0), (3.2, 0.44, 0.4), 0.06, rz(i * math.pi / 4))
    roughen(bm.verts, 0.035, 31.0, 1.4)
    xform(bm.verts, S)
    fin("StoneWheel__stone", bm, STONE, "rock", False, 500)
    bm = new_bm()
    lathe(bm, [(0.45, -0.5), (0.62, -0.3), (0.62, 0.3), (0.45, 0.5)], 10)
    for i in range(8):
        a = TAU * (i + 0.5) / 8
        for sz in (-1, 1):
            ball(bm, (1.78 * math.cos(a), 1.78 * math.sin(a), sz * 0.36), 0.13, 1)
    xform(bm.verts, S)
    fin("StoneWheel__bronze", bm, BRONZE, "metal", False, 1500)


# ------------------------------------------------------------------ pierre de soleil
def sunstone():
    # pierre de soleil sur son piédestal (6,55 de haut) ; le centre de la gemme est à 5,5 ; origine à la base
    bm = new_bm()
    lathe(bm, [(1.2, 0), (1.2, 0.4), (0.8, 0.6), (0.6, 3.6), (0.9, 3.9), (0.9, 4.1)], 6)
    fin("Sunstone__stand", bm, SANDST, "rock", False, 100)
    bm = new_bm()
    for i in range(4):
        a = TAU * i / 4 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        pipe(bm, [(0.7 * c, 0.7 * s, 4.0), (1.5 * c, 1.5 * s, 4.7), (1.5 * c, 1.5 * s, 5.7), (1.0 * c, 1.0 * s, 6.4)], [0.15, 0.13, 0.1, 0.04], 5)
    torus(bm, 0.9, 0.1, 12, 4, 4.12)
    fin("Sunstone__claw", bm, GOLD, "foil", False, 300)
    bm = new_bm()
    lathe(bm, [(0.001, 4.3), (1.25, 5.5), (0.8, 6.3), (0.001, 6.55)], 8)
    fin("Sunstone__gem", bm, (1.0, 0.66, 0.16), "neon", False, 60)

    # disque solaire (rayon 2) et sa couronne de rayons (jusqu'à 3,6), face vers -Y, origine au centre
    bm = new_bm()
    lathe(bm, [(2.0, -0.12), (2.0, 0.12)], 28)
    torus(bm, 1.75, 0.1, 28, 4, 0.12)
    torus(bm, 1.75, 0.1, 28, 4, -0.12)
    xform(bm.verts, rx(math.pi / 2))
    fin("SunDisc__disc", bm, GOLD, "foil", True, 600)
    bm = new_bm()
    for i in range(16):
        a = TAU * i / 16
        tip = 3.6 if i % 2 == 0 else 3.0
        standing(bm, [(-0.3, 2.2), (0.3, 2.2), (0, tip)], 0.05, ry(a))
    fin("SunDisc__rays", bm, SUN, "neon", False, 150)


# ------------------------------------------------------------------ gargouille
def gargoyle():
    # gargouille accroupie (≈5,6 de haut, face vers -Y), origine au centre de la base
    bm = new_bm()
    ball(bm, (0, 0.6, 1.3), 1.25, 1, (1.2, 1.1, 0.95))
    ball(bm, (0, -0.3, 2.6), 1.15, 1, (1.15, 1.0, 1.2))
    ball(bm, (0, -1.3, 3.9), 0.75, 1, (0.95, 1.15, 0.9))
    bx(bm, (0, -1.95, 3.7), (0.7, 0.8, 0.5), 0.1)
    bx(bm, (0, -1.85, 3.33), (0.6, 0.7, 0.22), 0.05)
    bx(bm, (0, -1.75, 4.2), (1.3, 0.5, 0.24), 0.07)
    for sx in (-1, 1):
        ball(bm, (sx * 1.1, 0.2, 1.1), 0.85, 1, (0.8, 1.2, 1.0))
        bx(bm, (sx * 1.1, -0.85, 0.23), (0.9, 1.3, 0.45), 0.1)
        for j in range(3):
            cone(bm, (sx * 1.1 + (j - 1) * 0.28, -1.45, 0.2), (sx * 1.1 + (j - 1) * 0.3, -1.95, 0.02), 0.13, 4)
        ball(bm, (sx * 1.15, -0.5, 3.1), 0.6, 1)
        pipe(bm, [(sx * 1.2, -0.5, 3.0), (sx * 1.5, -1.1, 1.9), (sx * 0.6, -1.7, 0.35)], [0.4, 0.34, 0.3], 6)
        ball(bm, (sx * 0.6, -1.75, 0.3), 0.36, 1)
        pipe(bm, [(sx * 0.45, -1.0, 4.4), (sx * 0.95, -0.6, 5.0), (sx * 0.8, 0.0, 5.6)], [0.22, 0.14, 0.03], 5)
        cone(bm, (sx * 0.72, -1.1, 4.0), (sx * 1.3, -0.9, 4.5), 0.2, 4)
    pipe(bm, [(0, 1.6, 0.9), (0.8, 2.6, 0.5), (1.8, 2.9, 0.9), (2.2, 2.4, 1.6)], [0.32, 0.24, 0.16, 0.06], 6)
    standing(bm, [(-0.3, 0), (0, 0.6), (0.3, 0)], 0.05, tr(2.2, 2.4, 1.5) @ rz(0.8))
    fin("Gargoyle__stone", bm, STONE_D, "rock", False, 1400)
    bm = new_bm()
    for sx in (-1, 1):
        ball(bm, (sx * 0.33, -1.98, 4.02), 0.13, 1)
    fin("Gargoyle__eyes", bm, (1.0, 0.35, 0.12), "neon", True, 100)

    # aile (6,2 d'envergure, de -1 à 3,4 de haut), debout dans XZ, de l'origine (épaule) vers +X ;
    # l'autre est la même tournée de 180° autour de la verticale. Épaules : (±0,9, 0,5, 3,3)
    bm = new_bm()
    standing(bm, [(0, 0), (1.6, 2.2), (3.2, 3.0), (6.2, 3.4), (5.5, 2.2), (6.0, 1.4), (4.9, 0.7), (4.6, -0.4), (3.4, 0.0), (2.6, -1.0), (1.6, -0.3), (0.3, -0.8)], 0.05)
    pipe(bm, [(0, 0, 0), (1.6, 0, 2.2), (3.2, 0, 3.0)], [0.22, 0.18, 0.14], 5)
    for tip in ((6.2, 3.4), (6.0, 1.4), (4.6, -0.4), (2.6, -1.0)):
        pipe(bm, [(3.2, 0, 3.0), ((3.2 + tip[0]) / 2, 0, (3.0 + tip[1]) / 2 + 0.15), (tip[0], 0, tip[1])], [0.13, 0.09, 0.03], 4)
    fin("GargoyleWing", bm, STONE_D, "rock", False, 300)


# ------------------------------------------------------------------ chacals
def jackal():
    # chacal couché sur son socle (7,2 de long, face vers -Y), sans la tête ; origine au centre de la base
    bm = new_bm()
    bx(bm, (0, 0.2, 0.5), (3.0, 7.2, 1.0), 0.06)
    fin("Jackal__plinth", bm, SANDST, "rock", False, 60)
    bm = new_bm()
    bx(bm, (0, 0.2, 0.9), (3.12, 7.32, 0.16))
    bx(bm, (0, 0.2, 0.12), (3.12, 7.32, 0.2))
    geo(bm, lambda b: torus(b, 0.56, 0.15, 12, 5), tr(0, -1.36, 3.05) @ rx(0.28))
    fin("Jackal__gold", bm, GOLD, "foil", False, 250)
    bm = new_bm()
    ball(bm, (0, 0.7, 1.85), 1.0, 3, (0.8, 2.1, 0.78))
    ball(bm, (0, -1.0, 2.0), 0.95, 3, (0.8, 0.95, 1.0))
    for sx in (-1, 1):
        bx(bm, (sx * 0.5, -2.2, 1.22), (0.5, 2.2, 0.44), 0.1)
        ball(bm, (sx * 0.5, -3.25, 1.2), 0.3, 1, (1, 1.2, 0.75))
        ball(bm, (sx * 0.72, 1.9, 1.65), 0.8, 3, (0.6, 1.1, 0.95))
        bx(bm, (sx * 0.88, 1.0, 1.16), (0.4, 1.4, 0.32), 0.08)
    pipe(bm, [(0, 2.7, 1.7), (0, 3.5, 1.5), (0, 3.72, 0.6), (0, 3.7, 0.05)], [0.2, 0.2, 0.17, 0.1], 6)
    pipe(bm, [(0, -1.1, 2.5), (0, -1.4, 3.2), (0, -1.5, 3.7)], [0.6, 0.48, 0.42], 8)
    fin("Jackal__body", bm, DARK, "foil", True, 1700)

    # tête de chacal (museau vers -Y, oreilles jusqu'à 2,5), origine au cou ; sur le corps : (0, -1,5, 3,7)
    bm = new_bm()
    tube(bm, (0, 0, -0.25), (0, -0.05, 0.35), 0.42, 0.45, 8)
    ball(bm, (0, -0.15, 0.6), 0.62, 3, (0.85, 1.0, 0.85))
    tube(bm, (0, -0.5, 0.55), (0, -1.9, 0.38), 0.34, 0.15, 6)
    ball(bm, (0, -1.9, 0.4), 0.16, 1)
    for sx in (-1, 1):
        cone(bm, (sx * 0.36, 0.1, 1.0), (sx * 0.52, 0.2, 2.5), 0.3, 5)
    fin("JackalHead__skull", bm, DARK, "foil", True, 600)
    bm = new_bm()
    for sx in (-1, 1):
        cone(bm, (sx * 0.36, -0.06, 1.12), (sx * 0.5, 0.08, 2.3), 0.17, 4)
        pipe(bm, [(sx * 0.2, -0.66, 0.84), (sx * 0.42, -0.56, 0.86), (sx * 0.62, -0.3, 0.8)], 0.035, 4)
    geo(bm, lambda b: torus(b, 0.5, 0.06, 12, 4), tr(0, -0.02, 0.1))
    fin("JackalHead__gold", bm, GOLD, "foil", False, 200)
    bm = new_bm()
    for sx in (-1, 1):
        ball(bm, (sx * 0.31, -0.64, 0.72), 0.1, 1)
    fin("JackalHead__eyes", bm, SUN, "neon", True, 100)

    # sceptre (8 de haut) et sa lame en croissant, origine en bas
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0, 0, 7.4)], 0.12, 6)
    ball(bm, (0, 0, 7.4), 0.24, 1)
    fin("Staff__shaft", bm, GOLD, "foil", False, 120)
    bm = new_bm()
    out = [(0.9 * math.cos(a), 7.9 + 0.9 * math.sin(a)) for a in [math.pi * (1.1 - 1.2 * i / 8) for i in range(9)]]
    inn = [(0.62 * math.cos(a), 8.15 + 0.62 * math.sin(a)) for a in [math.pi * (-0.05 + 1.1 * i / 8) for i in range(9)]]
    standing(bm, out + inn, 0.05)
    fin("Staff__blade", bm, PALEGOLD, "neon", False, 60)


# ------------------------------------------------------------------ obsidienne
def obsidian():
    # éclats d'obsidienne (2,4 / 3 / 1,8 de long sur Z), origine au centre
    for i, (L, r) in enumerate(((2.4, 0.4), (3.0, 0.5), (1.8, 0.34))):
        bm = new_bm()
        lathe(bm, [(0.001, -L / 2), (r, -L * 0.12), (r * 0.72, L * 0.24), (0.001, L / 2)], 5, rot=i * 0.7)
        r_ = random.Random(63 + i)
        for q in bm.verts:
            if abs(q.co.z) < L * 0.4:
                q.co.x += r_.uniform(-0.1, 0.1)
                q.co.y += r_.uniform(-0.1, 0.1)
        fin("ObsidianShard_%d" % (i + 1), bm, OBSID, "foil", False, 40)
    # faisceau de pointes sortant du sol (≈5 de haut), origine au centre de la base
    bm = new_bm()
    for (x, y, h, r, lx, ly) in ((0, 0, 5.0, 0.7, 0.05, 0.0), (0.9, 0.2, 3.4, 0.55, 0.22, 0.05), (-0.8, 0.3, 3.0, 0.5, -0.25, 0.0), (0.2, -0.8, 2.2, 0.45, 0.05, -0.3), (-0.4, 0.8, 2.6, 0.45, -0.1, 0.3)):
        crystal(bm, (x, y, -0.2), h, r, 5, 0.45, (lx, ly))
    fin("ObsidianSpire", bm, OBSID, "foil", False, 120)


# ------------------------------------------------------------------ coffre et reliques
def relics():
    # coffre (4,2 × 2,6 × 2, face vers -Y) : caisse ouverte, ferrures, trésor ; origine au centre dessous
    bm = new_bm()
    add_box(bm, -2.1, -1.3, 0, 2.1, 1.3, 0.25)
    add_box(bm, -2.1, -1.3, 0.25, 2.1, -1.1, 2.0)
    add_box(bm, -2.1, 1.1, 0.25, 2.1, 1.3, 2.0)
    add_box(bm, -2.1, -1.1, 0.25, -1.9, 1.1, 2.0)
    add_box(bm, 1.9, -1.1, 0.25, 2.1, 1.1, 2.0)
    fin("Chest__wood", bm, WOOD, "wood", False, 80)
    bm = new_bm()
    for x in (-1.95, 0, 1.95):
        add_box(bm, x - 0.2, -1.36, 0, x + 0.2, 1.36, 2.02)
    add_box(bm, -2.16, -1.36, 1.84, 2.16, -1.08, 2.04)
    add_box(bm, -2.16, 1.08, 1.84, 2.16, 1.36, 2.04)
    add_box(bm, -0.34, -1.46, 1.15, 0.34, -1.3, 1.9, 0.04)
    fin("Chest__trim", bm, GOLD, "foil", False, 100)
    bm = new_bm()
    ball(bm, (0, 0, 1.55), 1.0, 2, (1.75, 0.95, 0.5))
    fin("Chest__glow", bm, SUN, "neon", True, 350)
    # couvercle bombé, origine à la charnière (arête arrière du haut) ; sur le coffre : (0, 1,3, 2)
    prof = [(-2.6, 0)] + [(-1.3 + 1.3 * math.cos(a), 0.9 * math.sin(a)) for a in [math.pi * (1 - i / 10) for i in range(11)]]
    prof = prof[:1] + prof[2:-1] + [(0, 0)]
    bm = new_bm()
    extrude_profile(bm, prof, -2.1, 2.1)
    fin("ChestLid__wood", bm, WOOD, "wood", False, 80)
    bm = new_bm()
    big = [(-1.3 + (y + 1.3) * 1.05, z * 1.06) for (y, z) in prof]
    for x in (-1.95, 0, 1.95):
        extrude_profile(bm, big, x - 0.2, x + 0.2)
    fin("ChestLid__trim", bm, GOLD, "foil", False, 150)

    # pièce d'or (rayon 0,5, face vers -Y), origine au centre
    bm = new_bm()
    lathe(bm, [(0.5, -0.05), (0.5, 0.05)], 14)
    for sz in (-1, 1):
        torus(bm, 0.42, 0.04, 14, 4, sz * 0.05)
        ball(bm, (0, 0, sz * 0.05), 0.2, 1, (1, 1, 0.25))
    xform(bm.verts, rx(math.pi / 2))
    fin("Coin", bm, GOLD, "foil", False, 400)
    # calice (1,4 de haut), origine au centre dessous
    bm = new_bm()
    lathe(bm, [(0.45, 0), (0.45, 0.06), (0.1, 0.16), (0.08, 0.6), (0.3, 0.75), (0.5, 1.1), (0.55, 1.4), (0.48, 1.4), (0.44, 1.12), (0.001, 0.8)], 12)
    fin("Goblet", bm, GOLD, "foil", True, 300)
    # croix ansée (1,8 de haut, debout dans XZ), origine au centre
    bm = new_bm()
    geo(bm, lambda b: torus(b, 0.36, 0.1, 14, 5), tr(0, 0, 0.5) @ rx(math.pi / 2) @ sc(0.85, 1.15, 1))
    bx(bm, (0, 0, -0.42), (0.2, 0.18, 1.0), 0.03)
    bx(bm, (0, 0, 0.05), (1.0, 0.18, 0.2), 0.03)
    fin("Ankh", bm, GOLD, "foil", False, 250)
    # urne (2 de haut) et sa frise, origine au centre dessous
    bm = new_bm()
    lathe(bm, [(0.4, 0), (0.75, 0.5), (0.85, 1.0), (0.6, 1.5), (0.35, 1.7), (0.45, 1.95), (0.38, 2.0)], 12)
    for sx in (-1, 1):
        pipe(bm, [(sx * 0.42, 0, 1.8), (sx * 0.85, 0, 1.75), (sx * 0.9, 0, 1.3), (sx * 0.72, 0, 1.2)], 0.06, 4)
    fin("Urn__clay", bm, CLAY, "plastic", True, 350)
    bm = new_bm()
    torus(bm, 0.86, 0.07, 12, 4, 1.0, squash=1.8)
    torus(bm, 0.47, 0.05, 12, 4, 0.2)
    fin("Urn__band", bm, TURQ, "plastic", True, 200)
    # gemme taillée (rayon 0,6), origine au centre
    bm = new_bm()
    lathe(bm, [(0.001, -0.6), (0.6, 0.1), (0.4, 0.4), (0.001, 0.42)], 8)
    fin("Gem", bm, (0.9, 0.15, 0.3), "neon", False, 60)
    # masque d'or (2,5 de large, 2,1 de haut, face vers -Y) et ses bandes, origine au centre
    bm = new_bm()
    v = ball(bm, (0, 0, 0), 1.0, 2, (0.72, 0.5, 0.98))
    for q in v:
        if q.co.y > 0:
            q.co.y = 0
    ball(bm, (0, -0.5, -0.1), 0.14, 1, (0.9, 1, 1.6))
    standing(bm, [(-1.05, -0.9), (1.05, -0.9), (1.25, 0.55), (0.7, 1.2), (-0.7, 1.2), (-1.25, 0.55)], 0.06, tr(0, 0.08, 0))
    bx(bm, (0, -0.42, -1.2), (0.26, 0.26, 0.6), 0.05)
    fin("Mask__gold", bm, GOLD, "foil", True, 500)
    bm = new_bm()
    for i in range(5):
        z = -0.75 + i * 0.42
        w0, w1 = (0.62 + 0.04 * i, 1.08 + 0.05 * i) if i < 4 else (0.2, 0.9)
        for sx in (-1, 1):
            add_box(bm, min(sx * w0, sx * w1), -0.02, z, max(sx * w0, sx * w1), 0.03, z + 0.2)
    for sx in (-1, 1):
        ball(bm, (sx * 0.3, -0.44, 0.2), 0.16, 1, (1.2, 0.5, 0.55))
    fin("Mask__inlay", bm, LAPIS, "plastic", False, 250)


# ------------------------------------------------------------------ pharaon
def pharaoh():
    # buste de pharaon (≈8,2 de haut, 8 de large, face vers -Y), origine au centre de la base
    bm = new_bm()
    v = ball(bm, (0, 0, 2.2), 3.0, 3, (1.35, 0.7, 0.85))
    for q in v:
        if q.co.z < 0:
            q.co.z = 0
    tube(bm, (0, 0, 4.0), (0, -0.1, 5.3), 0.85, 0.75, 10)
    ball(bm, (0, -0.2, 6.4), 1.45, 3, (0.9, 1.0, 1.15))
    ball(bm, (0, -1.62, 6.3), 0.22, 1, (0.9, 1, 1.9))
    bx(bm, (0, -1.5, 5.62), (0.7, 0.12, 0.1))
    for sx in (-1, 1):
        ball(bm, (sx * 1.3, -0.1, 6.4), 0.4, 1, (0.4, 0.7, 1.2))
        pipe(bm, [(sx * 3.3, -0.6, 1.9), (sx * 2.4, -1.5, 1.7), (-sx * 0.9, -2.15, 3.2)], [0.62, 0.56, 0.46], 8)
        ball(bm, (-sx * 0.9, -2.2, 3.25), 0.58, 1)
    fin("Pharaoh__skin", bm, SKIN, "plastic", True, 2000)
    bm = new_bm()
    ball(bm, (0, 0.35, 6.65), 1.9, 3, (1.05, 0.85, 1.0))
    standing(bm, [(-1.2, 7.7), (1.2, 7.7), (2.75, 5.6), (2.45, 3.9), (-2.45, 3.9), (-2.75, 5.6)], 0.35, tr(0, 0.5, 0))
    for sx in (-1, 1):
        bx(bm, (sx * 1.55, -1.25, 3.9), (1.0, 0.5, 2.7), 0.1)
    fin("Pharaoh__nemes", bm, LAPIS, "plastic", True, 500)
    bm = new_bm()
    for i in range(7):
        z = 4.2 + i * 0.5
        w = 2.5 + 0.25 * min(1, (5.6 - z) / 1.7) if z < 5.6 else 2.75 - 1.55 * (z - 5.6) / 2.1
        add_box(bm, -w, 0.04, z, w, 0.16, z + 0.2)
    for sx in (-1, 1):
        for j in range(4):
            add_box(bm, sx * 1.55 - 0.52, -1.53, 2.8 + j * 0.62, sx * 1.55 + 0.52, -1.48, 3.05 + j * 0.62)
    geo(bm, lambda b: torus(b, 1.9, 0.5, 20, 6, squash=0.45), tr(0, -0.1, 3.95) @ sc(1.0, 0.8, 1.0))
    tube(bm, (0, -1.5, 5.35), (0, -1.72, 4.2), 0.2, 0.3, 6)
    pipe(bm, [(0, -1.3, 7.35), (0, -1.78, 7.62), (0, -1.62, 8.15)], [0.15, 0.15, 0.1], 5)
    ball(bm, (0, -1.68, 8.0), 0.3, 1, (1.2, 0.4, 1.0))
    # crosse et fléau, tenus dans les poings croisés
    pipe(bm, [(0.9, -2.3, 2.6), (2.5, -2.0, 5.3), (2.9, -1.9, 5.9), (2.5, -1.85, 6.3), (2.1, -1.9, 5.9)], 0.13, 5)
    pipe(bm, [(-0.9, -2.3, 2.6), (-2.6, -2.0, 5.6)], 0.13, 5)
    for j in range(3):
        pipe(bm, [(-2.6, -2.0, 5.6), (-3.1 - j * 0.2, -2.0 - j * 0.1, 5.2), (-3.2 - j * 0.25, -2.0 - j * 0.12, 4.2)], [0.07, 0.07, 0.1], 4)
    fin("Pharaoh__gold", bm, GOLD, "foil", False, 900)
    bm = new_bm()
    for sx in (-1, 1):
        ball(bm, (sx * 0.5, -1.5, 6.62), 0.3, 1, (1.0, 0.4, 0.42))
    fin("Pharaoh__eyes", bm, (0.6, 1.0, 0.95), "neon", True, 100)


# ------------------------------------------------------------------ sarcophage
def sarco_outline(k=1.0, ky=None):
    """Contour (x, y) du sarcophage : pieds à -X (demi-largeur 2,6), épaules à 3,3, tête arrondie à +X."""
    ky = k if ky is None else ky

    def w(u):
        if u < 0.5:
            t = (u + 1) / 1.5
            return 2.6 + 0.7 * t * t * (3 - 2 * t)
        return 3.3 - 0.9 * ((u - 0.5) / 0.5) ** 2

    top = []
    for i in range(13):
        u = -1 + 2 * i / 12
        top.append((u * 6.0 * k, w(u) * ky))
    cap = [(6.0 * k + 0.55 * k * math.cos(a), 2.4 * ky * math.sin(a)) for a in [math.pi / 2 * (1 - i / 3) for i in range(1, 6)]]
    return top + cap + [(x, -y) for (x, y) in reversed(top)]


def sarcophagus():
    # cuve (≈12,6 de long, 6,6 de large, 2,4 de haut ; creux : 11,4 × 5,6), grand axe X, tête à +X ;
    # origine au centre dessous. Le couvercle a la même origine (posé à la même place, il la ferme).
    outer, inner = sarco_outline(), sarco_outline(0.93, 0.85)
    bm = new_bm()
    slab(bm, outer, 0, 0.3)
    band(bm, outer, inner, 0.3, 2.4)
    fin("Sarco__box", bm, SANDST, "rock", False, 300)
    bm = new_bm()
    band(bm, sarco_outline(1.012, 1.025), sarco_outline(0.93, 0.85), 2.12, 2.46)
    band(bm, sarco_outline(1.012, 1.025), sarco_outline(0.99, 0.98), 0.0, 0.34)
    fin("Sarco__trim", bm, GOLD, "foil", False, 300)

    def dome(k):
        secs = []
        for i in range(6):
            th = math.pi / 2 * 0.94 * i / 5
            s_ = math.cos(th) * k
            secs.append([(x * (0.55 + 0.45 * math.cos(th)) * k, y * s_, 2.4 + 1.6 * math.sin(th) * k) for (x, y) in sarco_outline()])
        return secs

    bm = new_bm()
    loft(bm, dome(1.0))
    fin("SarcoLid__shell", bm, GOLD, "foil", True, 500)
    bm = new_bm()
    for i in range(9):
        x = -5.2 + i * 0.95
        u = x / 6.0
        hw = (2.6 + 0.7 * ((u + 1) / 1.5) ** 2 * (3 - 2 * (u + 1) / 1.5)) if u < 0.5 else 3.2
        pts = [(x, hw * math.cos(a) * 1.0, 2.4 + 1.63 * math.sin(a)) for a in [math.pi * (0.04 + 0.92 * j / 10) for j in range(11)]]
        pipe(bm, pts, 0.11, 4)
    fin("SarcoLid__stripes", bm, LAPIS, "plastic", False, 800)
    bm = new_bm()
    ball(bm, (4.55, 0, 3.9), 0.95, 2, (1.0, 0.85, 0.5))
    ball(bm, (4.1, 0, 4.2), 0.12, 1, (1.6, 1, 1))
    for sy in (-1, 1):
        pipe(bm, [(2.3, sy * 2.2, 3.4), (1.9, sy * 0.9, 4.05), (2.6, -sy * 0.8, 4.05)], [0.3, 0.28, 0.24], 6)
        ball(bm, (2.6, -sy * 0.85, 4.05), 0.3, 1)
    fin("SarcoLid__face", bm, PALEGOLD, "foil", True, 800)
    bm = new_bm()
    v = ball(bm, (4.85, 0, 3.75), 1.0, 2, (1.25, 1.7, 0.42))
    fin("SarcoLid__nemes", bm, LAPIS, "plastic", True, 350)

    # bandelette enroulée : hélice d'axe Z (rayon 1, hauteur 1, 3 tours), origine au centre bas
    bm = new_bm()
    secs = []
    for i in range(73):
        t = i / 72
        a = TAU * 3 * t
        c, s = math.cos(a), math.sin(a)
        secs.append([(0.985 * c, 0.985 * s, t - 0.055), (1.015 * c, 1.015 * s, t - 0.055), (1.015 * c, 1.015 * s, t + 0.055), (0.985 * c, 0.985 * s, t + 0.055)])
    loft(bm, secs)
    fin("BandageCoil", bm, LINEN, "neon", True, 600)
    # bandelette droite : 1 de long sur Y (on la tend entre deux points), 1 de large, origine au centre
    bm = new_bm()
    add_box(bm, -0.5, -0.5, -0.06, 0.5, 0.5, 0.06)
    fin("BandageSeg", bm, LINEN, "neon", False, 12)


# ------------------------------------------------------------------ colosse gardien
def guardian():
    # colosse sortant du sol jusqu'à la poitrine (≈12,8 de haut, 17 de large, face vers -Y), origine à la base
    bm = new_bm()
    bx(bm, (0, 0, 3.0), (10, 4.4, 6.0), 0.5)
    for sx in (-1, 1):
        bx(bm, (sx * 2.3, -2.2, 4.3), (4.0, 0.7, 2.6), 0.2)
        stone(bm, (sx * 6.0, 0, 6.2), 2.6, 41.0 + sx, 1, (1, 0.9, 0.85), 0.2)
        bx(bm, (sx * 6.4, 0, 2.4), (3.0, 2.8, 5.0), 0.3)
    bx(bm, (0, 0, 6.8), (2.8, 2.4, 1.8), 0.2)
    bx(bm, (0, 0, 9.2), (4.0, 3.8, 3.6), 0.4)
    bx(bm, (0, -1.9, 8.0), (3.4, 0.7, 1.2), 0.15)
    bx(bm, (0, -1.95, 10.0), (4.4, 0.8, 0.8), 0.15)
    bx(bm, (0, -2.15, 9.1), (0.7, 0.5, 1.7), 0.1)
    bx(bm, (0, 0.2, 11.6), (1.4, 3.0, 1.6), 0.2)
    for sx in (-1, 1):
        bx(bm, (sx * 1.5, 0.2, 11.3), (0.9, 2.2, 1.0), 0.15)
    roughen(bm.verts, 0.09, 43.0, 0.6)
    chip(bm, (7.9, 0, 7.4), (1, -0.2, 0.8))
    chip(bm, (-2.2, -1.6, 11.2), (-1, -0.6, 0.9))
    fin("Colossus__stone", bm, STONE, "rock", False, 900)
    bm = new_bm()
    blob(bm, (-5.6, -0.4, 8.4), 1.7, 2, 0.4, 0.3, 4.0)
    blob(bm, (6.2, 0.4, 8.3), 1.4, 2, 0.4, 0.3, 5.0)
    blob(bm, (0.7, 0.3, 12.4), 1.1, 2, 0.4, 0.3, 6.0)
    for (x, y, z, L) in ((-6.6, -1.5, 8.2, 2.6), (-4.6, -1.7, 8.1, 1.8), (5.6, -1.2, 8.0, 2.2), (1.4, -1.9, 11.0, 1.2)):
        pipe(bm, [(x, y, z), (x + 0.1, y - 0.2, z - L * 0.5), (x, y - 0.15, z - L)], [0.14, 0.12, 0.05], 4)
    fin("Colossus__moss", bm, MOSS, "plastic", True, 1100)
    bm = new_bm()
    for sx in (-1, 1):
        bx(bm, (sx * 1.0, -1.93, 9.3), (1.0, 0.12, 0.42))
    geo(bm, lambda b: torus(b, 1.15, 0.13, 16, 4), tr(0, -2.26, 3.6) @ rx(math.pi / 2))
    bx(bm, (0, -2.26, 3.6), (0.24, 0.14, 2.9))
    bx(bm, (0, -2.26, 3.6), (2.9, 0.14, 0.24))
    for sx in (-1, 1):
        bx(bm, (sx * 3.6, -2.26, 2.2), (0.24, 0.14, 1.6), 0.0, tr(0, 0, 0))
        bx(bm, (sx * 3.6, -2.26, 1.0), (1.2, 0.14, 0.24))
    fin("Colossus__runes", bm, TURQ, "neon", False, 250)

    # main ouverte, paume vers le bas (≈7 de large, doigts vers -Y), origine au centre de la paume
    bm = new_bm()
    bx(bm, (0, 0.3, 0), (4.8, 3.8, 1.2), 0.3)
    bx(bm, (0, 2.8, 0), (3.8, 1.4, 1.1), 0.2)
    for x in (-1.8, -0.6, 0.6, 1.8):
        ln = 2.0 if abs(x) < 1 else 1.7
        bx(bm, (x, -1.6 - ln / 2, 0), (1.0, ln, 1.0), 0.15)
        bx(bm, (x, -ln * 0.45, 0), (0.9, ln * 0.9, 0.9), 0.15, tr(x * 0.0, -1.6 - ln, 0) @ rx(0.5))
    bx(bm, (0.9, 0, 0), (1.8, 1.0, 0.9), 0.15, tr(2.3, -0.9, -0.1) @ rz(-0.6) @ rx(0.3))
    roughen(bm.verts, 0.06, 47.0, 0.8)
    fin("ColossusHand__stone", bm, STONE, "rock", False, 500)
    bm = new_bm()
    torus(bm, 1.1, 0.12, 16, 4, -0.63)
    bx(bm, (0, 0.3, -0.63), (0.22, 2.0, 0.12))
    bx(bm, (0, 0.3, -0.63), (2.0, 0.22, 0.12))
    for x in (-1.8, -0.6, 0.6, 1.8):
        bx(bm, (x, -2.4, 0.52), (0.3, 0.9, 0.08))
        bx(bm, (x, -2.4, -0.52), (0.3, 0.9, 0.08))
    torus(bm, 0.9, 0.1, 16, 4, 0.63)
    fin("ColossusHand__runes", bm, TURQ, "neon", False, 350)
    # avant-bras : 1 de haut sur Z, diamètre 1 (on l'étire du coude au poignet), origine en bas
    bm = new_bm()
    lathe(bm, [(0.5, 0), (0.44, 0.5), (0.5, 1.0)], 8)
    lathe(bm, [(0.54, 0.12), (0.54, 0.24)], 8)
    lathe(bm, [(0.54, 0.76), (0.54, 0.88)], 8)
    fin("ColossusArm", bm, STONE, "rock", False, 120)


# ------------------------------------------------------------------ géant de cendres
def ash():
    # silhouette de géant (≈17 de haut, 15 de large, face vers -Y), origine au centre de la base
    bm = new_bm()
    for sx in (-1, 1):
        blob(bm, (sx * 2.2, 0, 1.5), 2.0, 2, 1.0, 0.3, 1.0 + sx)
        blob(bm, (sx * 2.0, 0, 4.2), 1.9, 2, 1.1, 0.3, 3.0 + sx)
        blob(bm, (sx * 3.9, 0, 12.2), 2.2, 2, 0.9, 0.3, 5.0 + sx)
        blob(bm, (sx * 5.0, 0, 10.0), 1.7, 2, 1.2, 0.3, 7.0 + sx)
        blob(bm, (sx * 5.6, -0.3, 7.6), 1.6, 2, 1.2, 0.3, 9.0 + sx)
        blob(bm, (sx * 5.8, -0.6, 5.2), 1.9, 2, 1.0, 0.3, 11.0 + sx)
        cone(bm, (sx * 1.0, -0.4, 15.4), (sx * 2.5, -0.2, 17.0), 0.6, 5)
    blob(bm, (0, 0, 6.2), 3.0, 2, 0.8, 0.3, 13.0)
    blob(bm, (0, 0, 9.0), 3.6, 2, 0.95, 0.3, 14.0)
    blob(bm, (0, -0.2, 11.4), 3.9, 2, 0.8, 0.3, 15.0)
    blob(bm, (0, -0.6, 14.4), 1.7, 2, 1.0, 0.25, 16.0)
    fin("AshGiant__ash", bm, ASH, "rock", True, 3200)
    bm = new_bm()
    for sx in (-1, 1):
        ball(bm, (sx * 0.65, -2.12, 14.6), 0.3, 1, (1.2, 0.5, 0.7))
    pipe(bm, [(-1.5, -3.75, 12.5), (-0.4, -4.05, 11.4), (0.3, -3.95, 10.2), (-0.3, -3.75, 9.0), (0.5, -3.35, 7.8)], [0.1, 0.2, 0.22, 0.18, 0.08], 5)
    pipe(bm, [(-0.4, -4.05, 11.4), (-1.6, -3.7, 10.6), (-2.2, -3.2, 9.6)], [0.16, 0.12, 0.05], 5)
    pipe(bm, [(0.3, -3.95, 10.2), (1.5, -3.7, 10.9), (2.4, -3.2, 10.6)], [0.16, 0.12, 0.05], 5)
    pipe(bm, [(-0.7, -2.2, 13.7), (0, -2.3, 13.55), (0.7, -2.2, 13.7)], [0.05, 0.12, 0.05], 5)
    fin("AshGiant__embers", bm, EMBER, "neon", False, 400)
    # mottes de cendre (rayon ≈1), origine au centre
    for i in range(2):
        bm = new_bm()
        stone(bm, (0, 0, 0), 1.0, 70.0 + i * 3, 2, (1, 0.9, 0.8), 0.45)
        fin("AshClump_%d" % (i + 1), bm, ASH, "rock", False, 100)


# ------------------------------------------------------------------ cadran, engrenages, sablier
def chronos():
    # fragment de cadran : un sixième d'anneau (rayons 3,7 à 5, face vers -Y), l'origine est le centre du
    # cadran et le fragment est en haut ; six fragments tournés de 60° refont le cadran entier
    a0, a1 = math.radians(61.5), math.radians(118.5)
    bm = new_bm()
    out = [(5.0 * math.cos(a), 5.0 * math.sin(a)) for a in [a0 + (a1 - a0) * i / 10 for i in range(11)]]
    inn = [(3.7 * math.cos(a), 3.7 * math.sin(a)) for a in [a1 - 0.03 - (a1 - a0 - 0.07) * i / 10 for i in range(11)]]
    mid0 = (4.3 * math.cos(a1 + 0.035), 4.3 * math.sin(a1 + 0.035))
    mid1 = (4.4 * math.cos(a0 + 0.04), 4.4 * math.sin(a0 + 0.04))
    standing(bm, out + [mid0] + inn + [mid1], 0.15)
    pipe(bm, [(x, 0, z) for (x, z) in out], 0.2, 4)
    pipe(bm, [(x, 0, z) for (x, z) in inn], 0.17, 4)
    fin("DialShard__ring", bm, GOLD, "foil", False, 250)
    bm = new_bm()
    for (deg, n) in ((75, 1), (105, 2)):
        for j in range(n):
            a = math.radians(deg + (j - (n - 1) / 2) * 3.2)
            for sy in (-1, 1):
                bx(bm, (4.35, sy * 0.17, 0), (0.8, 0.06, 0.2), 0.0, ry(-a))
    for i in range(9):
        a = a0 + (a1 - a0) * (i + 0.5) / 9
        for sy in (-1, 1):
            bx(bm, (4.82, sy * 0.17, 0), (0.16, 0.06, 0.06), 0.0, ry(-a))
    fin("DialShard__marks", bm, TURQ, "neon", False, 200)

    # aiguilles (4,6 et 3,2 de long, vers +Z, face vers -Y), origine au pivot
    bm = new_bm()
    standing(bm, [(-0.16, -0.8), (0.16, -0.8), (0.2, 0), (0.12, 3.2), (0.45, 3.5), (0, 4.6), (-0.45, 3.5), (-0.12, 3.2), (-0.2, 0)], 0.06)
    geo(bm, lambda b: lathe(b, [(0.36, -0.1), (0.36, 0.1)], 10), rx(math.pi / 2))
    fin("HandLong", bm, PALEGOLD, "neon", False, 80)
    bm = new_bm()
    standing(bm, [(-0.2, -0.6), (0.2, -0.6), (0.24, 0), (0.16, 1.7), (0.5, 2.2), (0, 3.2), (-0.5, 2.2), (-0.16, 1.7), (-0.24, 0)], 0.06, tr(0, -0.12, 0))
    geo(bm, lambda b: lathe(b, [(0.3, -0.1), (0.3, 0.1)], 10), tr(0, -0.12, 0) @ rx(math.pi / 2))
    fin("HandShort", bm, PALEGOLD, "neon", False, 80)

    # engrenages (rayons 1,5 et 1, face vers -Y), origine au centre
    for name, teeth, r, hole in (("Gear_1", 12, 1.5, 0.75), ("Gear_2", 8, 1.0, 0.45)):
        bm = new_bm()
        out, inn = [], []
        for i in range(teeth):
            step = TAU / teeth
            for (f, rr) in ((0.0, r * 0.8), (0.18, r), (0.5, r), (0.68, r * 0.8)):
                a = (i + f) * step
                out.append((rr * math.cos(a), rr * math.sin(a)))
                inn.append((hole * math.cos(a), hole * math.sin(a)))
        band(bm, out, inn, -0.09, 0.09)
        for i in range(4):
            bx(bm, (0, 0, 0), (hole * 2.05, 0.2, 0.12), 0.0, rz(i * math.pi / 4))
        lathe(bm, [(0.2, -0.14), (0.2, 0.14)], 8)
        xform(bm.verts, rx(math.pi / 2))
        fin(name, bm, BRONZE, "metal", False, 500)

    # sablier (3 de haut) : monture, verre, sable ; origine au centre
    bm = new_bm()
    lathe(bm, [(0.95, 1.3), (0.95, 1.5)], 12)
    lathe(bm, [(0.95, -1.5), (0.95, -1.3)], 12)
    for i in range(3):
        a = TAU * i / 3
        pipe(bm, [(0.82 * math.cos(a), 0.82 * math.sin(a), -1.3), (0.82 * math.cos(a), 0.82 * math.sin(a), 1.3)], 0.06, 5)
    fin("Hourglass__frame", bm, GOLD, "foil", False, 200)
    bm = new_bm()
    lathe(bm, [(0.7, -1.3), (0.75, -0.9), (0.5, -0.4), (0.1, 0), (0.5, 0.4), (0.75, 0.9), (0.7, 1.3)], 12)
    fin("Hourglass__glass", bm, (0.75, 0.92, 0.95), "ice", True, 200)
    bm = new_bm()
    lathe(bm, [(0.62, -1.28), (0.5, -1.0), (0.001, -0.7)], 10)
    lathe(bm, [(0.001, 0.12), (0.42, 0.6), (0.52, 0.95), (0.001, 0.9)], 10)
    pipe(bm, [(0, 0, 0.12), (0, 0, -0.9)], 0.03, 4)
    fin("Hourglass__sand", bm, SUN, "neon", True, 200)


def build():
    ruins()
    vines()
    scarab()
    totem()
    idol()
    wheels()
    sunstone()
    gargoyle()
    jackal()
    obsidian()
    relics()
    pharaoh()
    sarcophagus()
    guardian()
    ash()
    chronos()

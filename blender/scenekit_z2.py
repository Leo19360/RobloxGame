# Scènes signature - zone 2, Vallée de glace : piste de glace, fanions, pingouins, boule de neige,
# stalactites, cristaux, pente et sapins, yéti et empreintes, aurores, givre, glacier et plaques,
# tunnel de glace, vague de neige, bourrasques, trône et couronne.
import math, random
import bmesh
from mathutils import Vector, Matrix, noise
from scenekit import *

ICE = (0.62, 0.86, 1.0)
ICE_D = (0.36, 0.62, 0.90)
SNOW = (0.95, 0.97, 1.0)
PINE = (0.16, 0.40, 0.30)
WOOD = (0.42, 0.28, 0.18)
FUR = (0.90, 0.93, 0.98)
SKIN = (0.40, 0.52, 0.68)
GOLD = (1.0, 0.84, 0.40)


def ice_track():
    # quart d'anneau plat (rayon unité) : mis bout à bout, ils dessinent la piste
    bm = new_bm()
    seg = 10
    cols = []
    for i in range(seg + 1):
        a = math.pi / 2 * i / seg
        col = []
        for (r, z) in ((0.80, 0.0), (0.80, 0.03), (0.83, 0.05), (0.97, 0.05), (1.0, 0.03), (1.0, 0.0)):
            col.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        cols.append(col)
    for i in range(seg):
        for j in range(6):
            j2 = (j + 1) % 6
            bm.faces.new((cols[i][j], cols[i + 1][j], cols[i + 1][j2], cols[i][j2]))
    bm.faces.new(cols[0])
    bm.faces.new(list(reversed(cols[-1])))
    fin("IceArc", bm, ICE, "ice", True, 200)

    # fanion de slalom : mât et flamme triangulaire
    bm = new_bm()
    tube(bm, (0, 0, 0), (0, 0, 4.2), 0.12, 0.09, 6)
    ball(bm, (0, 0, 4.3), 0.2, 1)
    fin("Flag__pole", bm, (0.92, 0.94, 0.98), "plastic", True, 120)
    bm = new_bm()
    slab(bm, [(0.1, 0), (1.9, 0.55), (0.1, 1.1)], -0.04, 0.04)
    xform(bm.verts, tr(0, 0, 3.0) @ rx(math.pi / 2) @ tr(0, 0, 0))
    fin("Flag__cloth", bm, (1.0, 0.36, 0.30), "fabric", False, 40)


def penguin():
    # pingouin debout (2,6 studs), regarde vers -Y
    bm = new_bm()
    ball(bm, (0, 0, 1.15), 1.0, 2, (0.82, 0.78, 1.15))
    ball(bm, (0, -0.05, 2.25), 0.62, 2, (1, 0.95, 0.95))
    for sx in (-1, 1):  # ailerons
        v = ball(bm, (sx * 0.82, 0, 1.25), 0.5, 1, (0.22, 0.5, 1.2))
        xform(v, tr(sx * 0.82, 0, 1.9) @ ry(sx * -0.32) @ tr(-sx * 0.82, 0, -1.9))
    fin("Penguin__body", bm, (0.10, 0.12, 0.18), "plastic", True, 500)
    bm = new_bm()
    ball(bm, (0, -0.24, 1.05), 0.9, 2, (0.72, 0.66, 1.05))
    ball(bm, (0, -0.22, 2.2), 0.5, 2, (0.9, 0.8, 0.85))
    fin("Penguin__belly", bm, SNOW, "plastic", True, 400)
    bm = new_bm()
    cone(bm, (0, -0.62, 2.2), (0, -1.15, 2.12), 0.17, 6)
    for sx in (-1, 1):
        ball(bm, (sx * 0.38, -0.3, 0.1), 0.34, 1, (0.9, 1.5, 0.3))
    fin("Penguin__beak", bm, (1.0, 0.62, 0.15), "plastic", True, 120)
    bm = new_bm()
    for sx in (-1, 1):
        ball(bm, (sx * 0.24, -0.6, 2.38), 0.09, 1)
    fin("Penguin__eyes", bm, (1, 1, 1), "neon", True, 80)


def snowball():
    # boule de neige bosselée (rayon unité), collée de paquets de neige
    bm = new_bm()
    stone(bm, (0, 0, 0), 1.0, 3.3, 3, (1, 1, 1), 0.09)
    for i in range(9):
        a, b = i * 2.4, math.sin(i * 1.7) * 1.1
        d = Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b)))
        ball(bm, d * 0.93, 0.2 + 0.07 * (i % 3), 1)
    fin("Snowball", bm, SNOW, "sand", True, 1500)
    # paquet de neige (éclats de la boule)
    for i in range(2):
        bm = new_bm()
        stone(bm, (0, 0, 0), 1.0, 7.0 + i * 3, 1, (1, 0.85, 0.7), 0.3)
        fin("SnowChunk_%d" % (i + 1), bm, SNOW, "sand", False, 100)


def icicles():
    # stalactite : origine en haut (la base large), pointe vers le bas, 6 studs
    bm = new_bm()
    prof = [(0.001, -6.0), (0.22, -4.6), (0.42, -3.0), (0.50, -1.6), (0.72, -0.5), (0.86, 0.0)]
    v = geo(bm, lambda b: lathe(b, prof, 6))
    for vv in v:
        vv.co.x += 0.08 * math.sin(vv.co.z * 1.3)
    for k in range(3):  # petites stalactites accolées
        a = k * 2.2
        cone(bm, (0.55 * math.cos(a), 0.55 * math.sin(a), 0.0), (0.7 * math.cos(a), 0.7 * math.sin(a), -2.0 - k * 0.5), 0.32, 5)
    fin("Icicle", bm, ICE, "ice", False, 200)
    # cristal flottant : double pyramide à six pans, centrée
    bm = new_bm()
    lathe(bm, [(0.001, -1.5), (0.62, -0.25), (0.62, 0.25), (0.001, 1.5)], 6)
    fin("Crystal", bm, ICE, "neon", False, 60)
    # pic de glace dressé (origine au pied), 6 studs
    bm = new_bm()
    crystal(bm, (0, 0, 0), 6.0, 0.9, 6, 0.4)
    crystal(bm, (0.75, 0.2, 0), 3.4, 0.55, 5, 0.4, (0.16, 0.04))
    crystal(bm, (-0.6, -0.4, 0), 2.6, 0.5, 5, 0.4, (-0.2, -0.1))
    fin("IceSpike", bm, ICE, "ice", False, 160)
    # couronne d'éclats : anneau de cristaux couchés vers l'extérieur (rayon unité)
    bm = new_bm()
    for k in range(9):
        a = 2 * math.pi * k / 9 + 0.2 * math.sin(k * 3.1)
        h = 0.85 + 0.45 * math.sin(k * 2.3) ** 2
        v = geo(bm, lambda b: lathe(b, [(0.16, 0), (0.2, h * 0.6), (0.001, h)], 5))
        xform(v, rz(a) @ tr(0.72, 0, 0) @ ry(0.75))
    flat_base(bm)
    fin("IceBurst", bm, ICE, "ice", False, 300)


def slope():
    # pente enneigée : monte vers +Y (le fond), 26 de long, 9 de haut, 13 de large ; origine au pied
    bm = new_bm()
    nx, ny = 6, 12
    rows = []
    for j in range(ny + 1):
        t = j / ny
        y = 26 * t
        z = 9 * (t * t * (3 - 2 * t))
        row = []
        for i in range(nx + 1):
            u = i / nx * 2 - 1
            edge = 1 - 0.5 * u ** 4
            zz = z * edge + 0.25 * noise.noise(Vector((u * 2.0, t * 5.0, 2.0))) * (1 if j > 0 else 0)
            row.append(bm.verts.new((u * 6.5 * (1 + 0.12 * t), y, max(0.0, zz))))
        rows.append(row)
    for j in range(ny):
        for i in range(nx):
            bm.faces.new((rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]))
    # dos et dessous : on ferme en descendant au sol
    base = [bm.verts.new((v.co.x, v.co.y, -0.4)) for v in rows[-1]]
    for i in range(nx):
        bm.faces.new((rows[-1][i], rows[-1][i + 1], base[i + 1], base[i]))
    for side in (0, nx):
        prev = None
        for j in range(ny + 1):
            b = bm.verts.new((rows[j][side].co.x, rows[j][side].co.y, -0.4))
            if prev is not None:
                f = (rows[j - 1][side], rows[j][side], b, prev)
                bm.faces.new(f if side == 0 else tuple(reversed(f)))
            prev = b
    fin("SnowSlope", bm, SNOW, "sand", True, 500)

    # sapin enneigé, 9 studs
    bm = new_bm()
    tube(bm, (0, 0, 0), (0, 0, 2.4), 0.45, 0.35, 7)
    fin("Pine__trunk", bm, WOOD, "wood", False, 60)
    bm = new_bm()
    for k, (r, z0, h) in enumerate(((2.6, 1.6, 3.2), (2.1, 3.5, 2.9), (1.5, 5.3, 2.5), (0.9, 6.9, 2.1))):
        v = geo(bm, lambda b: lathe(b, [(r * 0.25, 0), (r, 0.15), (0.001, h)], 9, rot=k * 0.4))
        xform(v, tr(0, 0, z0))
    fin("Pine__leaves", bm, PINE, "plastic", False, 300)
    bm = new_bm()
    for k, (r, z0, h) in enumerate(((2.6, 1.6, 3.2), (2.1, 3.5, 2.9), (1.5, 5.3, 2.5), (0.9, 6.9, 2.1))):
        v = geo(bm, lambda b: lathe(b, [(r * 0.72, h * 0.30), (r * 0.5, h * 0.52), (0.001, h * 1.03)], 9, rot=k * 0.4))
        for vv in v:
            a = math.atan2(vv.co.y, vv.co.x)
            if vv.co.z < h * 0.4:
                vv.co.z -= 0.28 * (0.5 + 0.5 * math.sin(a * 4 + k))
        xform(v, tr(0, 0, z0 + 0.06) @ sc(1.04, 1.04, 1))
    fin("Pine__snow", bm, SNOW, "sand", False, 300)


def yeti():
    # empreinte : plaque en creux (talon + plante + 4 orteils), 5 studs de long, pointe vers -Y
    bm = new_bm()
    disc(bm, 1.0, 0.0, 0.08, 14, 0, 0.2)
    v = geo(bm, lambda b: disc(b, 1.25, 0.0, 0.08, 14, 0, -1.4))
    for vv in v:
        vv.co.x *= 1.05
    for k in range(4):
        x = -1.1 + k * 0.73
        disc(bm, 0.36 - 0.03 * abs(k - 1.5), 0.0, 0.08, 8, x, -3.05 + 0.18 * abs(k - 1.5))
    xform(bm.verts, tr(0, 1.2, 0))
    fin("Footprint", bm, ICE_D, "ice", False, 300)

    # yéti : buste massif qui sort du sol (origine au sol), 13 studs, face vers -Y
    bm = new_bm()
    stone(bm, (0, 0.2, 5.0), 1.0, 11.0, 2, (4.4, 3.2, 5.4), 0.14)
    stone(bm, (0, -0.2, 9.6), 1.0, 12.0, 2, (3.4, 2.8, 2.6), 0.14)  # épaules
    stone(bm, (0, -0.6, 11.6), 1.0, 13.0, 2, (1.9, 1.8, 1.7), 0.12)  # tête
    for sx in (-1, 1):
        pipe(bm, [(sx * 3.2, -0.2, 9.6), (sx * 5.4, -0.6, 10.6), (sx * 6.6, -1.4, 12.4), (sx * 6.4, -2.2, 13.6)], [1.5, 1.35, 1.15, 0.9], 8)
        stone(bm, (sx * 6.3, -2.5, 14.2), 1.0, 14.0 + sx, 1, (1.25, 1.1, 1.2), 0.2)  # poing
        for k in range(3):  # griffes de fourrure sur les épaules
            cone(bm, (sx * (2.2 + k * 0.7), 0.2, 11.2 - k * 0.3), (sx * (2.6 + k * 0.9), 0.6, 12.6 - k * 0.5), 0.5, 5)
    flat_base(bm)
    fin("Yeti__fur", bm, FUR, "sand", True, 1500)
    bm = new_bm()
    ball(bm, (0, -1.9, 11.4), 1.0, 2, (1.25, 0.6, 1.1))
    for sx in (-1, 1):  # cornes
        pipe(bm, [(sx * 1.2, -0.6, 12.6), (sx * 2.1, -0.7, 13.3), (sx * 2.3, -1.0, 14.3)], [0.36, 0.28, 0.05], 6)
    fin("Yeti__skin", bm, SKIN, "plastic", True, 300)
    bm = new_bm()
    for sx in (-1, 1):
        ball(bm, (sx * 0.52, -2.42, 11.75), 0.2, 1)
    add_box(bm, -0.7, -2.52, 10.75, 0.7, -2.3, 11.05)  # gueule
    for k in range(4):
        cone(bm, (-0.5 + k * 0.33, -2.5, 11.05), (-0.5 + k * 0.33, -2.55, 10.8), 0.1, 4)
    fin("Yeti__eyes", bm, (0.45, 0.9, 1.0), "neon", False, 160)


def aurora():
    # ruban d'aurore : rideau ondulé, 30 de long sur X, 7 de haut, origine au milieu de la base
    bm = new_bm()
    seg = 30
    lo, hi, lo2, hi2 = [], [], [], []
    for i in range(seg + 1):
        t = i / seg
        x = -15 + 30 * t
        y = 1.4 * math.sin(t * 9.0) + 0.6 * math.sin(t * 21.0 + 1.0)
        h = 7 * (0.55 + 0.45 * math.sin(t * math.pi)) * (0.85 + 0.15 * math.sin(t * 17.0))
        y2 = y + 0.5 * math.sin(t * 13.0)
        lo.append(bm.verts.new((x, y, 0)))
        hi.append(bm.verts.new((x, y2, h)))
        lo2.append(bm.verts.new((x, y + 0.1, 0)))
        hi2.append(bm.verts.new((x, y2 + 0.1, h)))
    for i in range(seg):
        bm.faces.new((lo[i], lo[i + 1], hi[i + 1], hi[i]))
        bm.faces.new((lo2[i + 1], lo2[i], hi2[i], hi2[i + 1]))
        bm.faces.new((hi[i], hi[i + 1], hi2[i + 1], hi2[i]))
        bm.faces.new((lo[i + 1], lo[i], lo2[i], lo2[i + 1]))
    bm.faces.new((lo[0], hi[0], hi2[0], lo2[0]))
    bm.faces.new((hi[-1], lo[-1], lo2[-1], hi2[-1]))
    fin("AuroraRibbon", bm, (0.35, 1.0, 0.72), "neon", True, 264)


def frost():
    # plaque de givre : étoile à branches ramifiées, à plat, rayon unité
    bm = new_bm()
    disc(bm, 0.34, 0.0, 0.04, 12, wobble=0.25, seed=2.0)
    for k in range(8):
        a = 2 * math.pi * k / 8 + 0.1 * math.sin(k * 5.0)
        L = 0.78 + 0.22 * math.sin(k * 3.7) ** 2
        ca, sa = math.cos(a), math.sin(a)
        nx_, ny_ = -sa, ca
        w = 0.075
        pts = [(ca * 0.2 + nx_ * w, sa * 0.2 + ny_ * w), (ca * L, sa * L), (ca * 0.2 - nx_ * w, sa * 0.2 - ny_ * w)]
        slab(bm, pts, 0.0, 0.035)
        for (t, s) in ((0.45, 1), (0.62, -1), (0.78, 1)):
            bx, by = ca * L * t, sa * L * t
            b2 = a + s * 0.85
            l2 = 0.24 * (1.1 - t)
            slab(bm, [(bx + nx_ * 0.03, by + ny_ * 0.03), (bx + math.cos(b2) * l2, by + math.sin(b2) * l2), (bx - nx_ * 0.03, by - ny_ * 0.03)], 0.0, 0.03)
    fin("FrostPatch", bm, (0.82, 0.95, 1.0), "neon", False, 700)


def glacier():
    # mini-glacier : bloc anguleux à dessus plat (14 x 3 x 10), origine au sol
    bm = new_bm()
    v = stone(bm, (0, 0, 0.6), 1.0, 21.0, 2, (7.4, 5.4, 2.6), 0.2)
    for vv in v:
        if vv.co.z > 2.4:
            vv.co.z = 2.4 + (vv.co.z - 2.4) * 0.12
    flat_base(bm)
    for k in range(5):  # arêtes de glace sur le pourtour
        a = k * 1.3 + 0.4
        crystal(bm, (6.4 * math.cos(a), 4.6 * math.sin(a), 0), 3.0 + (k % 3) * 0.9, 0.7, 5, 0.45, (0.2 * math.cos(a), 0.2 * math.sin(a)))
    fin("Glacier", bm, ICE, "ice", False, 500)
    # plaques : dalles anguleuses, centrées
    for i, (w, d, t) in enumerate(((5.2, 4.0, 0.9), (4.2, 3.4, 0.8), (3.4, 4.4, 0.75))):
        bm = new_bm()
        pts = []
        n = 6 + i
        for k in range(n):
            a = 2 * math.pi * k / n
            r = 1 + 0.28 * math.sin(k * 2.9 + i * 1.7)
            pts.append((w / 2 * r * math.cos(a), d / 2 * r * math.sin(a)))
        v = slab(bm, pts, -t / 2, t / 2)
        for vv in v:
            if vv.co.z < 0:
                vv.co.x *= 0.82
                vv.co.y *= 0.82
        fin("Plate_%d" % (i + 1), bm, ICE, "ice", False, 60)


def tunnel():
    # arche de tunnel : demi-anneau de glace (rayon intérieur 5,2), 5 de profondeur sur Y, origine au sol
    bm = new_bm()
    seg = 14
    rings = []
    for i in range(seg + 1):
        a = math.pi * i / seg
        wob = 1 + 0.07 * math.sin(i * 2.3)
        ring = []
        for (r, y) in ((5.2, -2.5), (6.6 * wob, -2.5), (6.9 * wob, 0.0), (6.6 * wob, 2.5), (5.2, 2.5), (5.0, 0.0)):
            ring.append(bm.verts.new((r * math.cos(a), y, r * math.sin(a))))
        rings.append(ring)
    for i in range(seg):
        for j in range(6):
            j2 = (j + 1) % 6
            bm.faces.new((rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    for k in range(7):  # stalactites sous la voûte
        a = 0.5 + k * 0.36
        base = (5.1 * math.cos(a), -1.8 + (k % 3) * 1.6, 5.1 * math.sin(a))
        cone(bm, base, (base[0] * 0.97, base[1], base[2] - 1.0 - (k % 2) * 0.7), 0.3, 5)
    fin("TunnelArch", bm, ICE, "ice", False, 500)
    # porte de glace : pan dentelé qui tombe et ferme le tunnel (11 x 9), origine au sol
    bm = new_bm()
    pts = [(-5.4, 0), (-5.2, 4.2), (-4.3, 6.6), (-3.0, 8.0), (-1.4, 9.2), (0.2, 8.6), (1.6, 9.6), (3.2, 7.8), (4.5, 6.2), (5.2, 3.8), (5.4, 0)]
    a_ = [bm.verts.new((x, -0.5, z)) for (x, z) in pts]
    b_ = [bm.verts.new((x * 0.96, 0.5, z * 0.97)) for (x, z) in pts]
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a_[i], a_[j], b_[j], b_[i]))
    bm.faces.new(list(reversed(a_)))
    bm.faces.new(b_)
    fin("IceDoor", bm, ICE_D, "ice", False, 60)


def snow_wave():
    # vague de neige : mur qui s'enroule (crête vers +X), 16 de long sur Y, 7 de haut ; origine au pied
    bm = new_bm()
    L, seg = 16.0, 12
    prof = [(0.0, 0.0), (0.5, 2.0), (1.6, 4.2), (3.2, 5.9), (4.9, 6.6), (6.2, 6.0), (6.6, 5.0), (5.6, 5.2), (4.4, 5.3), (3.0, 4.2), (2.2, 2.4), (2.0, 0.0)]
    cols = []
    for i in range(seg + 1):
        t = i / seg
        y = -L / 2 + L * t
        k = math.sin(t * math.pi) ** 0.6
        col = []
        for (x, z) in prof:
            n = 0.35 * noise.noise(Vector((y * 0.3, z * 0.5, 6.0)))
            col.append(bm.verts.new(((x + n) * (0.55 + 0.45 * k), y, z * (0.35 + 0.65 * k))))
        cols.append(col)
    n = len(prof)
    for i in range(seg):
        for j in range(n):
            j2 = (j + 1) % n
            bm.faces.new((cols[i][j], cols[i + 1][j], cols[i + 1][j2], cols[i][j2]))
    bm.faces.new(list(reversed(cols[0])))
    bm.faces.new(cols[-1])
    fin("SnowWave", bm, SNOW, "sand", True, 500)
    # congère géante (montagne de neige), 22 x 11 x 14
    bm = new_bm()
    stone(bm, (0, 0, 1.0), 1.0, 31.0, 3, (11, 7, 10), 0.16)
    stone(bm, (5.5, 1.0, 0.5), 1.0, 32.0, 2, (6, 5, 6.5), 0.18)
    stone(bm, (-6.0, -0.5, 0.3), 1.0, 33.0, 2, (5.5, 5, 5.5), 0.18)
    flat_base(bm)
    fin("SnowMound", bm, SNOW, "sand", True, 1900)


def gust():
    # bourrasque : lame effilée et vrillée, 10 de long sur X, centrée
    bm = new_bm()
    seg = 12
    pts, rad = [], []
    for i in range(seg + 1):
        t = i / seg
        pts.append((-5 + 10 * t, 0.5 * math.sin(t * 5.0), 0.35 * math.sin(t * 7.0)))
        rad.append(0.02 + 0.42 * math.sin(t * math.pi) ** 1.5)
    v = pipe(bm, pts, rad, 5)
    for vv in v:
        vv.co.z *= 0.35
    fin("Gust", bm, (1, 1, 1), "neon", True, 200)
    # flocon : étoile à six branches, à plat, rayon unité
    bm = new_bm()
    for k in range(6):
        a = math.pi / 3 * k
        ca, sa = math.cos(a), math.sin(a)
        nx_, ny_ = -sa, ca
        w = 0.06
        slab(bm, [(nx_ * w, ny_ * w), (ca + nx_ * w * 0.4, sa + ny_ * w * 0.4), (ca - nx_ * w * 0.4, sa - ny_ * w * 0.4), (-nx_ * w, -ny_ * w)], -0.03, 0.03)
        for s in (-1, 1):
            b2 = a + s * 1.0
            bx, by = ca * 0.58, sa * 0.58
            slab(bm, [(bx + nx_ * 0.04, by + ny_ * 0.04), (bx + math.cos(b2) * 0.3, by + math.sin(b2) * 0.3), (bx - nx_ * 0.04, by - ny_ * 0.04)], -0.03, 0.03)
    fin("Snowflake", bm, (0.9, 0.97, 1.0), "neon", False, 200)


def throne():
    # trône de glace : estrade à trois marches, siège, accoudoirs ; origine au sol, face vers -Y
    bm = new_bm()
    for k, (w, d, h) in enumerate(((16, 9, 0.9), (13, 7.5, 0.9), (10, 6, 0.9))):
        add_box(bm, -w / 2, -d / 2 + k * 0.8, k * 0.9, w / 2, d / 2 + k * 0.4, k * 0.9 + h, 0.12)
    add_box(bm, -3.4, 0.4, 2.7, 3.4, 4.2, 5.0, 0.2)  # assise
    for sx in (-1, 1):
        add_box(bm, sx * 3.4 - 0.9, 0.2, 2.7, sx * 3.4 + 0.9, 4.4, 7.0, 0.2)  # accoudoirs
        crystal(bm, (sx * 3.4, 0.6, 7.0), 2.2, 0.7, 6, 0.6)
    add_box(bm, -3.6, 3.4, 2.7, 3.6, 4.8, 13.5, 0.25)  # dossier
    fin("Throne__ice", bm, ICE, "ice", False, 400)
    # flèches du dossier : éventail de cristaux
    bm = new_bm()
    for k in range(7):
        u = (k - 3) / 3
        h = 9.5 - 4.2 * abs(u) ** 1.3
        crystal(bm, (u * 5.4, 4.3, 9.0 - abs(u) * 1.5), h, 0.95 - 0.2 * abs(u), 6, 0.5, (u * 0.22, 0.02))
    fin("Throne__spires", bm, ICE_D, "ice", False, 300)
    # incrustations lumineuses : bandeaux des marches et blason du dossier
    bm = new_bm()
    for k, (w, d) in enumerate(((16, 9), (13, 7.5), (10, 6))):
        add_box(bm, -w / 2 + 0.4, -d / 2 + k * 0.8 - 0.04, k * 0.9 + 0.3, w / 2 - 0.4, -d / 2 + k * 0.8 + 0.02, k * 0.9 + 0.55)
    v = geo(bm, lambda b: slab(b, star(8, 1.5, 0.7, math.pi / 8), -0.06, 0.06))
    xform(v, tr(0, 3.36, 10.6) @ rx(math.pi / 2))
    add_box(bm, -0.25, 3.3, 5.4, 0.25, 3.42, 9.0)
    fin("Throne__trim", bm, (0.6, 0.95, 1.0), "neon", False, 200)

    # couronne : bandeau et huit pointes, rayon unité, centrée sur sa base
    bm = new_bm()
    lathe(bm, [(0.94, 0), (1.0, 0.04), (1.0, 0.36), (0.94, 0.4), (0.88, 0.36), (0.88, 0.04)], 16)
    for k in range(8):
        a = 2 * math.pi * k / 8
        h = 0.75 if k % 2 == 0 else 0.5
        v = geo(bm, lambda b: lathe(b, [(0.13, 0), (0.15, h * 0.5), (0.001, h)], 4, rot=math.pi / 4))
        xform(v, rz(a) @ tr(0.94, 0, 0.36))
    fin("Crown__band", bm, GOLD, "metal", False, 368)
    bm = new_bm()
    for k in range(8):
        a = 2 * math.pi * k / 8
        h = 0.75 if k % 2 == 0 else 0.5
        v = geo(bm, lambda b: lathe(b, [(0.001, -0.12), (0.09, 0), (0.001, 0.12)], 6))
        xform(v, rz(a) @ tr(0.94, 0, 0.36 + h + 0.1))
        v = geo(bm, lambda b: lathe(b, [(0.001, -0.09), (0.07, 0), (0.001, 0.09)], 6))
        xform(v, rz(a + math.pi / 8) @ tr(1.02, 0, 0.2))
    fin("Crown__gems", bm, (0.55, 0.92, 1.0), "neon", False, 532)


def build():
    ice_track()
    penguin()
    snowball()
    icicles()
    slope()
    yeti()
    aurora()
    frost()
    glacier()
    tunnel()
    snow_wave()
    gust()
    throne()

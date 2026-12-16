# Scènes signature - zone 1, Canyon du désert : cactus, arche de roche, canyon, dune, oasis,
# queue de scorpion, virevoltants, tornade, fissures, soleil, tempête, pyramide.
import math, random
import bmesh
from mathutils import Vector, Matrix, noise
from scenekit import *

GREEN = (0.30, 0.62, 0.27)
PINK = (1.0, 0.42, 0.62)
ROCK = (0.78, 0.42, 0.26)
ROCK_D = (0.60, 0.30, 0.20)
SAND = (0.93, 0.76, 0.46)
WATER = (0.25, 0.72, 0.92)
WOOD = (0.52, 0.36, 0.20)
LEAF = (0.24, 0.66, 0.30)
CHITIN = (0.42, 0.24, 0.12)
GOLD = (1.0, 0.80, 0.30)


def petals(bm, c, r, n=5, up=0.25):
    for k in range(n):
        a = 2 * math.pi * k / n
        ball(bm, (c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2] + up * r), r * 0.62, 1, (1, 1, 0.55))
    ball(bm, (c[0], c[1], c[2] + up * r * 1.4), r * 0.5, 1)


def cactus():
    bm = new_bm()
    # fût à côtes : tronc de 9 studs, sommet arrondi
    prof = [(0.95, 0), (1.15, 1.2), (1.18, 6.6), (1.0, 8.0), (0.55, 8.8), (0.001, 9.05)]
    v = geo(bm, lambda b: lathe(b, prof, 10))
    for vv in v:  # côtes : un sommet sur deux rentré
        a = math.atan2(vv.co.y, vv.co.x)
        k = 1 - 0.10 * (0.5 + 0.5 * math.cos(a * 10 + math.pi))
        vv.co.x *= k
        vv.co.y *= k
    # deux bras coudés
    pipe(bm, [(1.0, 0, 3.2), (2.4, 0, 3.3), (3.0, 0, 4.0), (3.05, 0, 6.3), (3.0, 0, 6.9)], [0.6, 0.66, 0.68, 0.62, 0.2], 8)
    pipe(bm, [(-1.0, 0, 4.6), (-2.2, 0, 4.7), (-2.75, 0, 5.3), (-2.8, 0, 7.6), (-2.75, 0, 8.1)], [0.52, 0.58, 0.6, 0.55, 0.18], 8)
    fin("Cactus__body", bm, GREEN, "plastic", True, 900)
    bm = new_bm()
    petals(bm, (0, 0, 9.0), 0.55)
    petals(bm, (3.0, 0, 6.95), 0.4)
    petals(bm, (-2.75, 0, 8.15), 0.36)
    fin("Cactus__flower", bm, PINK, "neon", True, 700)

    bm = new_bm()
    prof = [(0.9, 0), (1.5, 0.5), (1.7, 1.3), (1.45, 2.2), (0.8, 2.75), (0.001, 2.9)]
    v = geo(bm, lambda b: lathe(b, prof, 12))
    for vv in v:
        a = math.atan2(vv.co.y, vv.co.x)
        k = 1 - 0.13 * (0.5 + 0.5 * math.cos(a * 12 + math.pi))
        vv.co.x *= k
        vv.co.y *= k
    fin("Barrel__body", bm, (0.36, 0.66, 0.30), "plastic", True, 400)
    bm = new_bm()
    petals(bm, (0, 0, 2.85), 0.5, 6)
    fin("Barrel__flower", bm, (1.0, 0.78, 0.25), "neon", True, 400)


def arch():
    # jambe : blocs de grès empilés qui s'inclinent vers le centre (pivot au pied)
    bm = new_bm()
    h = 0.0
    for i, (w, d, t, lean) in enumerate(((3.6, 3.4, 2.6, 0.0), (3.2, 3.1, 2.4, 0.35), (3.0, 2.9, 2.2, 0.9), (2.9, 2.8, 2.0, 1.8))):
        v = stone(bm, (lean, 0, h + t / 2), 1.0, 2.0 + i * 1.3, 1, (w / 2 * 1.15, d / 2 * 1.15, t / 2 * 1.2), 0.22)
        h += t * 0.92
    flat_base(bm)
    fin("ArchLeg", bm, ROCK, "rock", False, 400)
    # linteau : dalle longue et bosselée
    bm = new_bm()
    stone(bm, (0, 0, 0), 1.0, 9.1, 2, (6.4, 1.7, 1.25), 0.2)
    fin("ArchTop", bm, ROCK_D, "rock", False, 400)


def canyon_wall():
    # paroi à strates : profil en gradins extrudé, puis bosselé ; pivot au pied, face lisse vers -Y
    bm = new_bm()
    L, seg = 30.0, 14
    prof = [(0.0, 0.0), (-0.5, 2.2), (0.15, 2.5), (-0.3, 5.0), (0.5, 5.4), (0.2, 8.2), (1.1, 8.7), (1.4, 10.5), (4.2, 11.0), (4.6, 0.0)]
    cols = []
    for i in range(seg + 1):
        x = -L / 2 + L * i / seg
        col = []
        for (y, z) in prof:
            n = noise.noise(Vector((x * 0.21, z * 0.33, 4.0)))
            top = 1 + 0.16 * noise.noise(Vector((x * 0.13, 0, 9.0)))
            col.append(bm.verts.new((x, y + 0.55 * n * (1 if z > 0 else 0), z * top)))
        cols.append(col)
    n = len(prof)
    for i in range(seg):
        for j in range(n):
            j2 = (j + 1) % n
            bm.faces.new((cols[i][j], cols[i + 1][j], cols[i + 1][j2], cols[i][j2]))
    bm.faces.new(cols[0])
    bm.faces.new(list(reversed(cols[-1])))
    fin("CanyonWall", bm, ROCK, "rock", False, 700)


def dune():
    bm = new_bm()
    nx, ny = 16, 10
    grid = []
    for i in range(nx + 1):
        row = []
        for j in range(ny + 1):
            u, w = i / nx * 2 - 1, j / ny * 2 - 1
            # croissant : crête décalée vers -Y, pente douce d'un côté, raide de l'autre
            r = math.sqrt(u * u + w * w)
            h = max(0.0, 1 - r * r) ** 1.2
            ridge = math.exp(-((w + 0.15 + 0.25 * u * u) ** 2) * 9)
            z = 3.4 * h * (0.55 + 0.45 * ridge)
            row.append(bm.verts.new((u * 9.0, w * 5.5, z)))
        grid.append(row)
    for i in range(nx):
        for j in range(ny):
            bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
    edge = [grid[i][0] for i in range(nx + 1)] + [grid[nx][j] for j in range(1, ny + 1)] + [grid[i][ny] for i in range(nx - 1, -1, -1)] + [grid[0][j] for j in range(ny - 1, 0, -1)]
    low = [bm.verts.new((v.co.x, v.co.y, -0.4)) for v in edge]
    m = len(edge)
    for k in range(m):
        k2 = (k + 1) % m
        bm.faces.new((edge[k], low[k], low[k2], edge[k2]))
    bm.faces.new(low)
    fin("Dune", bm, SAND, "sand", True, 600)


def swirl():
    # spirale de sable à deux bras, à plat (tourne sous les roues)
    bm = new_bm()
    for arm in range(2):
        a0 = arm * math.pi
        n = 34
        inner, outer = [], []
        for i in range(n + 1):
            t = i / n
            a = a0 + t * 3.6 * math.pi
            r = 0.6 + t * 8.2
            w = 0.25 + 1.5 * math.sin(math.pi * t) ** 0.8
            zt = 0.10 + 0.22 * math.sin(math.pi * t)
            inner.append((bm.verts.new(((r - w / 2) * math.cos(a), (r - w / 2) * math.sin(a), 0)), bm.verts.new(((r - w / 2) * math.cos(a), (r - w / 2) * math.sin(a), zt * 0.4))))
            outer.append((bm.verts.new(((r + w / 2) * math.cos(a), (r + w / 2) * math.sin(a), 0)), bm.verts.new(((r + w / 2) * math.cos(a), (r + w / 2) * math.sin(a), zt))))
        for i in range(n):
            a, b, c, d = inner[i], inner[i + 1], outer[i], outer[i + 1]
            bm.faces.new((a[1], c[1], d[1], b[1]))
            bm.faces.new((a[0], b[0], d[0], c[0]))
            bm.faces.new((a[0], a[1], b[1], b[0]))
            bm.faces.new((c[0], d[0], d[1], c[1]))
        bm.faces.new((inner[0][0], outer[0][0], outer[0][1], inner[0][1]))
        bm.faces.new((inner[n][0], inner[n][1], outer[n][1], outer[n][0]))
    fin("SandSwirl", bm, (0.98, 0.84, 0.55), "sand", True, 700)


def oasis():
    bm = new_bm()
    disc(bm, 1.0, -0.05, 0.06, 28, wobble=0.16, seed=2.0)
    fin("Pool", bm, WATER, "glass", True, 200)
    bm = new_bm()
    # berge : bourrelet de sable au bord irrégulier
    v = geo(bm, lambda b: torus(b, 1.02, 0.09, 28, 6, 0.02, squash=0.8))
    for vv in v:
        a = math.atan2(vv.co.y, vv.co.x)
        k = 1 + 0.16 * noise.noise(Vector((math.cos(a) * 1.3 + 2.0, math.sin(a) * 1.3, 2.0)))
        vv.co.x *= k
        vv.co.y *= k
    fin("PoolRim", bm, SAND, "sand", True, 400)
    # palmier : tronc courbe annelé, couronne de palmes retombantes, noix de coco
    bm = new_bm()
    pts, rad = [], []
    for i in range(11):
        t = i / 10
        pts.append((1.6 * t * t, 0, 10.5 * t))
        rad.append(0.62 - 0.26 * t + (0.07 if i % 2 == 0 else 0))
    pipe(bm, pts, rad, 8)
    fin("Palm__trunk", bm, WOOD, "wood", False, 300)
    bm = new_bm()
    top = Vector((1.6, 0, 10.5))
    for k in range(7):
        a = 2 * math.pi * k / 7 + 0.2
        n = 7
        up, lo = [], []
        for i in range(n + 1):
            t = i / n
            out = 5.6 * t
            z = 1.4 * math.sin(math.pi * t * 0.55) - 3.3 * t * t
            w = 1.15 * math.sin(math.pi * min(1, t * 0.9 + 0.1)) + 0.04
            cx, cy = out * math.cos(a), out * math.sin(a)
            px, py = -math.sin(a) * w, math.cos(a) * w
            up.append((bm.verts.new(top + Vector((cx + px, cy + py, z - 0.25 * w))), bm.verts.new(top + Vector((cx, cy, z + 0.12))), bm.verts.new(top + Vector((cx - px, cy - py, z - 0.25 * w)))))
            lo.append(bm.verts.new(top + Vector((cx, cy, z - 0.16))))
        for i in range(n):
            a_, b_ = up[i], up[i + 1]
            bm.faces.new((a_[0], a_[1], b_[1], b_[0]))
            bm.faces.new((a_[1], a_[2], b_[2], b_[1]))
            bm.faces.new((a_[2], lo[i], lo[i + 1], b_[2]))
            bm.faces.new((lo[i], a_[0], b_[0], lo[i + 1]))
        bm.faces.new((up[0][0], up[0][2], up[0][1]))
        bm.faces.new((up[0][0], lo[0], up[0][2]))
        bm.faces.new((up[n][0], up[n][1], up[n][2]))
        bm.faces.new((up[n][0], up[n][2], lo[n]))
    fin("Palm__leaves", bm, LEAF, "plastic", True, 600)
    bm = new_bm()
    for k in range(3):
        a = 2.1 * k
        ball(bm, (top.x + 0.55 * math.cos(a), 0.55 * math.sin(a), top.z - 0.55), 0.42, 1)
    fin("Palm__nuts", bm, (0.36, 0.24, 0.14), "wood", True, 300)
    # touffe de roseaux
    bm = new_bm()
    r_ = random.Random(5)
    for k in range(9):
        a, d = r_.uniform(0, 6.28), r_.uniform(0, 0.8)
        h = r_.uniform(1.6, 3.2)
        cone(bm, (d * math.cos(a), d * math.sin(a), 0), (d * math.cos(a) * 1.9 + r_.uniform(-0.3, 0.3), d * math.sin(a) * 1.9, h), 0.12, 4)
    fin("Reeds", bm, (0.42, 0.74, 0.34), "plastic", False, 300)


def scorpion():
    # anneau de queue : bulbe cuirassé, arête dorsale, articulation à l'origine (le suivant s'accroche à z = 2.3)
    bm = new_bm()
    v = geo(bm, lambda b: lathe(b, [(0.55, 0), (1.05, 0.35), (1.2, 1.1), (1.0, 1.9), (0.62, 2.3)], 10))
    for vv in v:
        if vv.co.y > 0:
            vv.co.y *= 1.18
    for k in range(3):
        cone(bm, (0, 0.95, 0.5 + k * 0.6), (0, 1.75, 0.75 + k * 0.6), 0.22, 4)
    fin("TailSeg", bm, CHITIN, "plastic", False, 300)
    bm = new_bm()
    stone(bm, (0, 0, 0.9), 1.0, 1.0, 2, (1.15, 1.25, 1.2), 0.08)
    fin("Stinger__bulb", bm, (0.50, 0.28, 0.13), "plastic", True, 400)
    bm = new_bm()
    pipe(bm, [(0, 0.3, 1.7), (0, 0.2, 2.5), (0, -0.4, 3.3), (0, -1.3, 3.7), (0, -2.1, 3.5)], [0.55, 0.46, 0.34, 0.2, 0.02], 7)
    fin("Stinger__tip", bm, (0.65, 1.0, 0.25), "neon", True, 200)


def tumbleweed():
    bm = new_bm()
    r_ = random.Random(11)
    for k in range(7):
        m = Matrix.Rotation(r_.uniform(0, 3.14), 4, Vector((r_.uniform(-1, 1), r_.uniform(-1, 1), r_.uniform(-1, 1))).normalized())
        v = geo(bm, lambda b: torus(b, r_.uniform(1.0, 1.25), 0.055, 12, 3))
        for vv in v:
            vv.co += Vector((0, 0, 0.12)) * math.sin(math.atan2(vv.co.y, vv.co.x) * 3 + k)
        xform(v, m)
    for k in range(14):
        d = Vector((r_.uniform(-1, 1), r_.uniform(-1, 1), r_.uniform(-1, 1))).normalized()
        cone(bm, d * 0.2, d * r_.uniform(1.0, 1.45), 0.05, 3)
    fin("Tumbleweed", bm, (0.72, 0.56, 0.30), "wood", False, 1300)


def tornado():
    # tranche d'entonnoir : bande évasée à double paroi (empilées et tournées dans le jeu)
    bm = new_bm()
    seg = 20
    lo_o, hi_o, lo_i, hi_i = [], [], [], []
    for k in range(seg):
        a = 2 * math.pi * k / seg
        wob = 1 + 0.10 * math.sin(a * 3)
        tz = 0.22 * math.sin(a * 2)
        lo_o.append(bm.verts.new((0.78 * wob * math.cos(a), 0.78 * wob * math.sin(a), 0 + tz)))
        hi_o.append(bm.verts.new((1.0 * wob * math.cos(a), 1.0 * wob * math.sin(a), 1 + tz)))
        lo_i.append(bm.verts.new((0.70 * wob * math.cos(a), 0.70 * wob * math.sin(a), 0 + tz)))
        hi_i.append(bm.verts.new((0.92 * wob * math.cos(a), 0.92 * wob * math.sin(a), 1 + tz)))
    for k in range(seg):
        j = (k + 1) % seg
        bm.faces.new((lo_o[k], lo_o[j], hi_o[j], hi_o[k]))
        bm.faces.new((lo_i[k], hi_i[k], hi_i[j], lo_i[j]))
        bm.faces.new((hi_o[k], hi_o[j], hi_i[j], hi_i[k]))
        bm.faces.new((lo_o[k], lo_i[k], lo_i[j], lo_o[j]))
    fin("Funnel", bm, (0.86, 0.70, 0.46), "sand", True, 400)


def cracks():
    # fissure ramifiée à plat, qui part de l'origine vers +Y (le jeu en pose plusieurs en étoile)
    bm = new_bm()
    r_ = random.Random(3)

    def branch(p, a, length, w, depth):
        n = 5
        pts = [p]
        for i in range(n):
            a += r_.uniform(-0.5, 0.5)
            p = (p[0] + math.sin(a) * length / n, p[1] + math.cos(a) * length / n)
            pts.append(p)
        for i in range(n):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            w0, w1 = w * (1 - i / n), w * (1 - (i + 1) / n) + 0.02
            dx, dy = (y1 - y0), -(x1 - x0)
            l = math.hypot(dx, dy) or 1
            dx, dy = dx / l, dy / l
            slab(bm, [(x0 - dx * w0, y0 - dy * w0), (x1 - dx * w1, y1 - dy * w1), (x1 + dx * w1, y1 + dy * w1), (x0 + dx * w0, y0 + dy * w0)], 0, 0.06)
            if depth > 0 and i in (1, 3):
                branch(pts[i + 1], a + r_.choice((-1, 1)) * r_.uniform(0.6, 1.0), length * 0.45, w0 * 0.6, depth - 1)

    branch((0, 0), 0.0, 9.0, 0.36, 2)
    fin("Fissure", bm, (1.0, 0.25, 0.08), "neon", False, 500)


def sun():
    bm = new_bm()
    disc(bm, 1.0, -0.04, 0.04, 40)
    xform(bm.verts, rx(math.pi / 2))
    fin("SunDisc", bm, (1.0, 0.86, 0.45), "neon", True, 200)
    bm = new_bm()
    for k in range(16):
        a = 2 * math.pi * k / 16
        L = 0.75 if k % 2 == 0 else 0.42
        v = slab(bm, [(-0.11, 1.12), (0.11, 1.12), (0.0, 1.12 + L)], -0.02, 0.02)
        xform(v, rz(a))
    xform(bm.verts, rx(math.pi / 2))
    fin("SunRays", bm, (1.0, 0.70, 0.25), "neon", False, 300)
    # voile de chaleur : ruban vertical ondulé
    bm = new_bm()
    n = 12
    L_, R_ = [], []
    for i in range(n + 1):
        t = i / n
        x = 0.35 * math.sin(t * math.pi * 3)
        w = 0.5 * math.sin(math.pi * t) + 0.03
        L_.append((bm.verts.new((x - w, -0.03, t * 6)), bm.verts.new((x - w, 0.03, t * 6))))
        R_.append((bm.verts.new((x + w, -0.03, t * 6)), bm.verts.new((x + w, 0.03, t * 6))))
    for i in range(n):
        bm.faces.new((L_[i][0], R_[i][0], R_[i + 1][0], L_[i + 1][0]))
        bm.faces.new((L_[i][1], L_[i + 1][1], R_[i + 1][1], R_[i][1]))
        bm.faces.new((L_[i][0], L_[i + 1][0], L_[i + 1][1], L_[i][1]))
        bm.faces.new((R_[i][0], R_[i][1], R_[i + 1][1], R_[i + 1][0]))
    fin("HeatWave", bm, (1.0, 0.92, 0.75), "glass", True, 200)


def storm():
    # pan de tempête : quart de mur courbe, sommet déchiqueté (plusieurs tournent autour de la voiture)
    bm = new_bm()
    seg = 12
    cols = []
    for i in range(seg + 1):
        a = -math.pi / 4 + math.pi / 2 * i / seg
        h = 13 + 4 * noise.noise(Vector((i * 0.6, 0, 1.0))) - 6 * abs(i / seg - 0.5) ** 2 * 4 * 0.5
        col = []
        for (r, z) in ((1.0, 0), (1.06, h * 0.45), (0.96, h), (0.90, h), (0.98, h * 0.45), (0.93, 0)):
            col.append(bm.verts.new((r * math.sin(a), -r * math.cos(a), z)))
        cols.append(col)
    for i in range(seg):
        for j in range(6):
            j2 = (j + 1) % 6
            bm.faces.new((cols[i][j], cols[i + 1][j], cols[i + 1][j2], cols[i][j2]))
    bm.faces.new(cols[0])
    bm.faces.new(list(reversed(cols[-1])))
    fin("StormWall", bm, (0.80, 0.62, 0.38), "sand", True, 300)


def pyramid():
    bm = new_bm()
    steps = 6
    for k in range(steps):
        s0 = 9.0 * (1 - k / steps)
        add_box(bm, -s0, -s0, k * 2.0, s0, s0, k * 2.0 + 2.05)
        for v in list(bm.verts)[-8:]:
            if v.co.z > k * 2.0 + 1:
                v.co.x *= 0.86
                v.co.y *= 0.86
    fin("Pyramid__body", bm, (0.90, 0.72, 0.40), "sand", False, 200)
    bm = new_bm()
    lathe(bm, [(1.9, 0), (0.001, 2.6)], 4, rot=math.pi / 4)
    xform(bm.verts, tr(0, 0, 12.0))
    fin("Pyramid__cap", bm, GOLD, "neon", False, 40)


def build():
    cactus()
    arch()
    canyon_wall()
    dune()
    swirl()
    oasis()
    scorpion()
    tumbleweed()
    tornado()
    cracks()
    sun()
    storm()
    pyramid()

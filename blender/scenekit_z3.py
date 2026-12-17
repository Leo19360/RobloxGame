# Scènes signature - zone 3, Terres du volcan : flammes, anneau et colonne de feu, cendres, lave et
# croûte, plaques de roche, basalte, salamandre, fumée, geyser et cratère, portail de magma, mâchoires,
# phénix, sapin de départ, volcan en deux moitiés, trône de magma, bombes de lave.
import math, random
import bmesh
from mathutils import Vector, Matrix, noise
from scenekit import *

FIRE = (1.0, 0.45, 0.10)
CORE = (1.0, 0.86, 0.35)
LAVA = (1.0, 0.36, 0.06)
ROCK = (0.16, 0.14, 0.15)
ROCK_L = (0.27, 0.24, 0.25)
ASH = (0.42, 0.40, 0.40)
SMOKE = (0.34, 0.33, 0.36)
GOLD = (1.0, 0.80, 0.32)

FLAME_PROF = [(0.001, 0), (0.42, 0.25), (0.62, 0.75), (0.56, 1.35), (0.36, 2.0), (0.16, 2.6), (0.001, 3.1)]


def flame_geo(bm, h=3.1, r=1.0, seed=0.0, seg=7, lean=0.0, m=None):
    """Langue de flamme : goutte dont la pointe ondule."""
    prof = [(pr * r, pz * h / 3.1) for (pr, pz) in FLAME_PROF]
    v = geo(bm, lambda b: lathe(b, prof, seg, rot=seed))
    for q in v:
        t = q.co.z / h
        q.co.x += (0.32 * r * math.sin(t * 3.4 + seed) + lean * h) * t * t
        q.co.y += 0.22 * r * math.cos(t * 2.9 + seed * 1.7) * t * t
    if m is not None:
        xform(v, m)
    return v


def flames():
    # langue de flamme (3,1 de haut), origine à la base
    bm = new_bm()
    flame_geo(bm, 3.1, 1.0, 0.6)
    fin("Flame__outer", bm, FIRE, "neon", True, 200)
    bm = new_bm()
    flame_geo(bm, 2.0, 0.55, 0.6)
    fin("Flame__core", bm, CORE, "neon", True, 200)

    # anneau de feu : couronne de flammes sur un cercle de rayon unité
    for name, col, k_h, k_r in (("FireRing__outer", FIRE, 1.0, 1.0), ("FireRing__core", CORE, 0.6, 0.55)):
        bm = new_bm()
        n = 18
        for i in range(n):
            a = 2 * math.pi * i / n
            h = (0.55 + 0.3 * math.sin(i * 2.3) ** 2) * k_h
            flame_geo(bm, h, 0.115 * k_r, i * 1.3, 6, 0.0, rz(a) @ tr(1.0, 0, 0) @ rz(math.pi / 2))
        torus(bm, 1.0, 0.035 * k_r, 36, 5, 0.03)
        fin(name, bm, col, "neon", True, 2400)

    # colonne de feu torsadée (rayon unité, hauteur unité) : s'étire par l'échelle
    for name, col, k in (("FireColumn__outer", FIRE, 1.0), ("FireColumn__core", CORE, 0.55)):
        bm = new_bm()
        seg, rows = 14, 14
        rings = []
        for j in range(rows + 1):
            t = j / rows
            ring = []
            for i in range(seg):
                a = 2 * math.pi * i / seg + t * 5.0
                r = k * (0.78 + 0.22 * math.sin(i * 2 * math.pi / seg * 4 + t * 9.0)) * (1.0 - 0.25 * t)
                ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), t)))
            rings.append(ring)
        for j in range(rows):
            for i in range(seg):
                i2 = (i + 1) % seg
                bm.faces.new((rings[j][i], rings[j][i2], rings[j + 1][i2], rings[j + 1][i]))
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
        fin(name, bm, col, "neon", True, 500)

    # ligne de flammes (10 de long sur X), origine au milieu de la base
    for name, col, k_h, k_r in (("FlameStrip__outer", FIRE, 1.0, 1.0), ("FlameStrip__core", CORE, 0.6, 0.55)):
        bm = new_bm()
        for i in range(9):
            x = -4.6 + i * 1.15
            flame_geo(bm, (1.9 + 1.1 * math.sin(i * 1.9) ** 2) * k_h, 0.62 * k_r, i * 2.1, 6, 0.0, tr(x, 0.12 * math.sin(i * 3.0), 0))
        add_box(bm, -5.0, -0.25 * k_r, 0.0, 5.0, 0.25 * k_r, 0.12)
        fin(name, bm, col, "neon", True, 1400)

    # braise : petit éclat incandescent
    bm = new_bm()
    shard(bm, (0, 0, 0), 1.0, 77)
    fin("Ember", bm, (1.0, 0.55, 0.15), "neon", False, 100)
    # plume de feu (2,4 de long, à plat dans XZ)
    bm = new_bm()
    slab(bm, [(0, 0), (0.42, 0.5), (0.5, 1.2), (0.3, 1.9), (0, 2.4), (-0.3, 1.9), (-0.5, 1.2), (-0.42, 0.5)], -0.04, 0.04)
    xform(bm.verts, rx(math.pi / 2))
    fin("Feather", bm, (1.0, 0.62, 0.18), "neon", False, 60)


def ash_and_lava():
    # tas de cendres (10 x 2,4 x 7), origine au sol
    bm = new_bm()
    stone(bm, (0, 0, 0.2), 1.0, 5.0, 2, (5.0, 3.5, 2.3), 0.16, 0.0)
    stone(bm, (2.6, 0.8, 0.1), 1.0, 6.0, 2, (2.6, 2.2, 1.5), 0.16, 0.0)
    fin("AshPile", bm, ASH, "sand", True, 800)

    # flaque de lave : galette au bord irrégulier, rayon unité
    bm = new_bm()
    disc(bm, 1.0, 0.0, 0.05, 28, wobble=0.22, seed=4.0)
    fin("LavaPool", bm, LAVA, "neon", True, 200)
    # croûte refroidie : dalles sombres séparées par des fentes (posée sur la flaque), rayon unité
    bm = new_bm()
    r_ = random.Random(33)
    cells = [(0.0, 0.0, 0.3)]
    for ring, (rr, n) in enumerate(((0.42, 6), (0.78, 11))):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * ring) / n + r_.uniform(-0.12, 0.12)
            cells.append((rr * math.cos(a), rr * math.sin(a), 0.2 if ring == 0 else 0.19))
    for (cx, cy, cr) in cells:
        n = r_.randint(5, 7)
        a0 = r_.uniform(0, 6.28)
        pts = [(cx + cr * r_.uniform(0.82, 1.05) * math.cos(a0 + 2 * math.pi * k / n), cy + cr * r_.uniform(0.82, 1.05) * math.sin(a0 + 2 * math.pi * k / n)) for k in range(n)]
        slab(bm, pts, 0.03, 0.09 + r_.uniform(0, 0.03))
    fin("LavaCrust", bm, ROCK, "rock", False, 600)
    # rivière de lave : longue bande aux bords ondulés (40 x 7), origine au centre
    bm = new_bm()
    n = 24
    lo, hi, lo2, hi2 = [], [], [], []
    for i in range(n + 1):
        x = -20 + 40 * i / n
        w0 = -3.2 + 0.7 * math.sin(i * 0.9)
        w1 = 3.3 + 0.8 * math.sin(i * 0.7 + 2.0)
        lo.append(bm.verts.new((x, w0, 0.0)))
        hi.append(bm.verts.new((x, w1, 0.0)))
        lo2.append(bm.verts.new((x, w0, 0.06)))
        hi2.append(bm.verts.new((x, w1, 0.06)))
    for i in range(n):
        bm.faces.new((lo2[i], lo2[i + 1], hi2[i + 1], hi2[i]))
        bm.faces.new((lo[i + 1], lo[i], hi[i], hi[i + 1]))
        bm.faces.new((lo[i], lo[i + 1], lo2[i + 1], lo2[i]))
        bm.faces.new((hi[i + 1], hi[i], hi2[i], hi2[i + 1]))
    bm.faces.new((lo[0], lo2[0], hi2[0], hi[0]))
    bm.faces.new((lo2[-1], lo[-1], hi[-1], hi2[-1]))
    fin("LavaRiver", bm, LAVA, "neon", True, 200)

    # bombe de lave : cœur incandescent et écailles de roche, rayon unité
    bm = new_bm()
    ball(bm, (0, 0, 0), 0.86, 2)
    fin("LavaBomb__glow", bm, (1.0, 0.5, 0.1), "neon", True, 400)
    bm = new_bm()
    r_ = random.Random(9)
    for i in range(11):
        d = Vector((r_.uniform(-1, 1), r_.uniform(-1, 1), r_.uniform(-1, 1))).normalized()
        v = geo(bm, lambda b: stone(b, (0, 0, 0), 1.0, 20.0 + i, 1, (0.42, 0.42, 0.16), 0.3))
        q = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        xform(v, Matrix.Translation(d * 0.88) @ q)
    fin("LavaBomb__rock", bm, ROCK, "rock", False, 1000)


def rocks():
    # plaques de roche (armure) : dalles anguleuses, centrées
    for i in range(3):
        bm = new_bm()
        r_ = random.Random(50 + i)
        n = 5 + i
        pts = [((1.3 + 0.25 * i) * r_.uniform(0.75, 1.1) * math.cos(2 * math.pi * k / n), (0.95 + 0.1 * i) * r_.uniform(0.75, 1.1) * math.sin(2 * math.pi * k / n)) for k in range(n)]
        v = slab(bm, pts, -0.16, 0.16)
        for q in v:
            if q.co.z > 0:
                q.co.x *= 0.82
                q.co.y *= 0.82
        fin("RockPlate_%d" % (i + 1), bm, ROCK_L, "rock", False, 80)
    # rocher (3,2 de rayon), origine au sol
    bm = new_bm()
    stone(bm, (0, 0, 2.4), 3.2, 8.0, 2, (1.0, 0.92, 0.9), 0.3, 0.0)
    fin("Boulder", bm, ROCK_L, "rock", False, 400)
    for i in range(2):
        bm = new_bm()
        stone(bm, (0, 0, 0), 1.0, 30.0 + i * 3, 1, (1.0, 0.8, 0.7), 0.4)
        fin("RockChunk_%d" % (i + 1), bm, ROCK, "rock", False, 100)

    # colonne de basalte : prisme hexagonal (rayon 1,2, 10 de haut), origine au sol
    bm = new_bm()
    lathe(bm, [(1.2, 0), (1.2, 9.75), (1.05, 10.0)], 6)
    fin("BasaltColumn", bm, ROCK, "rock", False, 60)
    # grappe d'orgues basaltiques : sept colonnes de hauteurs différentes, origine au sol
    bm = new_bm()
    hs = (9.0, 6.2, 7.4, 4.6, 8.0, 5.4, 3.4)
    for k in range(7):
        if k == 0:
            cx, cy = 0.0, 0.0
        else:
            a = 2 * math.pi * (k - 1) / 6
            cx, cy = 2.02 * math.cos(a), 2.02 * math.sin(a)
        lathe(bm, [(1.15, 0), (1.15, hs[k] - 0.25), (1.0, hs[k])], 6, cx, cy, 0.0, math.pi / 6)
    fin("BasaltCluster", bm, ROCK, "rock", False, 300)
    # dessus incandescent d'une colonne (pastille hexagonale, rayon 1)
    bm = new_bm()
    lathe(bm, [(1.0, 0), (1.0, 0.08)], 6)
    fin("HexGlow", bm, LAVA, "neon", False, 40)


def salamander():
    # salamandre de feu : 7,5 de long, tête vers -Y, corps en S, origine au sol sous le ventre
    def spine(t):
        return Vector((0.55 * math.sin(t * 2.2 * math.pi), -3.6 + 7.4 * t, 0.42 + 0.1 * math.sin(t * math.pi)))

    bm = new_bm()
    pts, rad = [], []
    for i in range(15):
        t = i / 14
        pts.append(spine(t))
        rad.append(0.1 + 0.5 * math.sin(min(1.0, t * 1.9) * math.pi * 0.5) * (1 - t) ** 0.6 + (0.16 if i == 1 else 0))
    pipe(bm, pts, rad, 8)
    ball(bm, (pts[0].x, pts[0].y - 0.25, 0.48), 0.55, 2, (1.0, 1.35, 0.72))  # tête
    for (t, sx) in ((0.22, 1), (0.22, -1), (0.52, 1), (0.52, -1)):
        p = spine(t)
        pipe(bm, [(p.x, p.y, 0.4), (p.x + sx * 0.75, p.y - 0.15, 0.36), (p.x + sx * 1.05, p.y - 0.55, 0.06)], [0.2, 0.16, 0.12], 6)
        ball(bm, (p.x + sx * 1.1, p.y - 0.7, 0.07), 0.22, 1, (1.2, 1.4, 0.4))
    fin("Salamander__body", bm, (1.0, 0.38, 0.08), "neon", True, 1100)
    bm = new_bm()
    for i in range(9):
        t = 0.08 + i * 0.085
        p = spine(t)
        flame_geo(bm, 0.75 - 0.05 * i + 0.2 * math.sin(i * 2.0) ** 2, 0.22, i * 1.7, 5, 0.0, tr(p.x, p.y, p.z + 0.3))
    fin("Salamander__crest", bm, CORE, "neon", True, 600)
    bm = new_bm()
    for sx in (-1, 1):
        ball(bm, (pts[0].x + sx * 0.3, pts[0].y - 0.45, 0.72), 0.13, 1)
    fin("Salamander__eyes", bm, (0.05, 0.03, 0.03), "plastic", True, 100)


def smoke():
    # anneau de fumée boursouflé, rayon unité, à plat
    bm = new_bm()
    torus(bm, 1.0, 0.15, 28, 7)
    for i in range(14):
        a = 2 * math.pi * i / 14
        blob(bm, (math.cos(a), math.sin(a), 0.02 * math.sin(i * 3.0)), 0.19 + 0.05 * math.sin(i * 2.1), 1, 1.0, 0.15, i * 1.0)
    fin("SmokeRing", bm, SMOKE, "plastic", True, 1600)
    # nuage de fumée (cumulus, 6 de large), centré
    bm = new_bm()
    for (c, r) in (((0, 0, 0), 1.5), ((1.7, 0.1, -0.2), 1.15), ((-1.7, -0.1, -0.25), 1.2), ((0.6, 0.2, 1.0), 1.05), ((-0.8, -0.1, 0.85), 0.95), ((2.7, 0, -0.45), 0.7), ((-2.75, 0, -0.5), 0.75)):
        blob(bm, c, r, 2, 0.82, 0.12, c[0] * 2.3)
    fin("SmokeCloud", bm, SMOKE, "plastic", True, 2400)


def geyser():
    # geyser de lave : colonne (rayon ~1,5, hauteur unité x12 à l'échelle 1), origine au sol
    bm = new_bm()
    lathe(bm, [(1.9, 0), (1.35, 1.2), (1.2, 4.0), (1.3, 8.0), (1.6, 10.4), (2.5, 11.4), (2.9, 12.0), (2.1, 12.5), (0.001, 12.7)], 12)
    for q in bm.verts:
        a = math.atan2(q.co.y, q.co.x)
        k = 1 + 0.12 * math.sin(a * 5 + q.co.z * 1.1)
        q.co.x *= k
        q.co.y *= k
    fin("Geyser__outer", bm, LAVA, "neon", True, 300)
    bm = new_bm()
    lathe(bm, [(1.0, 0), (0.7, 1.2), (0.62, 8.0), (0.9, 11.0), (1.5, 12.2), (0.001, 13.1)], 10)
    fin("Geyser__core", bm, CORE, "neon", True, 200)
    # éclaboussure en couronne, rayon unité
    bm = new_bm()
    torus(bm, 0.82, 0.1, 20, 6, 0.08)
    for i in range(12):
        a = 2 * math.pi * i / 12
        h = 0.7 + 0.35 * math.sin(i * 2.7) ** 2
        pipe(bm, [(0.8 * math.cos(a), 0.8 * math.sin(a), 0.05), (0.98 * math.cos(a), 0.98 * math.sin(a), h * 0.6), (1.22 * math.cos(a), 1.22 * math.sin(a), h)], [0.12, 0.09, 0.03], 5)
        ball(bm, (1.27 * math.cos(a), 1.27 * math.sin(a), h + 0.06), 0.075, 1)
    fin("LavaSplash", bm, LAVA, "neon", True, 1400)
    # cratère : bourrelet de roche (rayon extérieur unité) et lave au fond
    bm = new_bm()
    lathe(bm, [(1.0, 0), (0.86, 0.2), (0.72, 0.3), (0.62, 0.24), (0.56, 0.06), (0.56, 0)], 16)
    for q in bm.verts:
        a = math.atan2(q.co.y, q.co.x)
        k = 1 + 0.1 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, q.co.z * 3)))
        q.co.x *= k
        q.co.y *= k
        q.co.z *= 1 + 0.35 * noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, 5.0)))
    fin("Crater__rock", bm, ROCK, "rock", False, 300)
    bm = new_bm()
    disc(bm, 0.6, 0.0, 0.1, 16)
    fin("Crater__lava", bm, LAVA, "neon", True, 100)


def portal():
    # portail de magma : arche ronde debout (rayon intérieur 4,6), face vers -Y, origine au sol
    CZ = 5.6
    bm = new_bm()
    n = 14
    for i in range(n):
        a = 2 * math.pi * i / n
        r = 5.5 + 0.25 * math.sin(i * 2.3)
        v = geo(bm, lambda b: stone(b, (0, 0, 0), 1.0, 40.0 + i, 1, (1.5, 0.95, 1.05), 0.28))
        xform(v, tr(r * math.cos(a), 0, CZ + r * math.sin(a)) @ ry(-a + math.pi / 2))
    for q in bm.verts:
        if q.co.z < 0:
            q.co.z = 0
    fin("Portal__rock", bm, ROCK, "rock", False, 1200)
    bm = new_bm()
    lathe(bm, [(0.001, -0.06), (4.9, -0.06), (4.9, 0.06), (0.001, 0.06)], 24)
    xform(bm.verts, tr(0, 0, CZ) @ rx(math.pi / 2))
    fin("Portal__magma", bm, LAVA, "neon", True, 200)
    # tourbillon : trois bras en spirale posés sur le disque
    bm = new_bm()
    for k in range(3):
        pts = []
        for i in range(12):
            t = i / 11
            a = 2 * math.pi * k / 3 + t * 4.2
            r = 0.3 + 4.3 * t
            pts.append((r * math.cos(a), -0.12, CZ + r * math.sin(a)))
        pipe(bm, pts, [0.1 + 0.3 * math.sin(i / 11 * math.pi) for i in range(12)], 5)
    v = geo(bm, lambda b: ball(b, (0, -0.1, CZ), 0.7, 1, (1, 0.3, 1)))
    fin("Portal__swirl", bm, CORE, "neon", True, 700)


def jaws():
    # mâchoire de roche : une moitié, côté +X ; charnière le long de Y à l'origine (au sol).
    # Fermée, sa crête arrive au-dessus du centre ; l'autre moitié est la même, tournée de 180°.
    R0, R1, W, AMAX = 7.0, 8.0, 7.0, math.radians(84)
    bm = new_bm()
    na, nv = 9, 8
    grid_i, grid_o = [], []
    for i in range(na + 1):
        a = AMAX * i / na
        row_i, row_o = [], []
        for j in range(nv + 1):
            v = -1 + 2 * j / nv
            w = W * math.sqrt(max(0.0, 1 - (0.62 * i / na) ** 2)) * (1 - 0.12 * v * v)
            bump = 0.35 * noise.noise(Vector((a * 2.0, v * 2.0, 3.0)))
            row_i.append(bm.verts.new((R0 * math.cos(a), v * w, R0 * math.sin(a))))
            row_o.append(bm.verts.new(((R1 + bump) * math.cos(a), v * w * 1.03, (R1 + bump) * math.sin(a))))
        grid_i.append(row_i)
        grid_o.append(row_o)
    for i in range(na):
        for j in range(nv):
            bm.faces.new((grid_i[i][j], grid_i[i][j + 1], grid_i[i + 1][j + 1], grid_i[i + 1][j]))
            bm.faces.new((grid_o[i][j + 1], grid_o[i][j], grid_o[i + 1][j], grid_o[i + 1][j + 1]))
    for i in range(na):
        bm.faces.new((grid_i[i][0], grid_i[i + 1][0], grid_o[i + 1][0], grid_o[i][0]))
        bm.faces.new((grid_i[i + 1][nv], grid_i[i][nv], grid_o[i][nv], grid_o[i + 1][nv]))
    for j in range(nv):
        bm.faces.new((grid_i[0][j + 1], grid_i[0][j], grid_o[0][j], grid_o[0][j + 1]))
        bm.faces.new((grid_i[na][j], grid_i[na][j + 1], grid_o[na][j + 1], grid_o[na][j]))
    for k in range(5):  # crêtes sur le dos
        a = AMAX * (0.25 + 0.17 * k)
        crystal(bm, ((R1 - 0.2) * math.cos(a), (k - 2) * 1.6 * (1 if k % 2 else -1) * 0.6, (R1 - 0.2) * math.sin(a)), 1.8, 0.6, 5, 0.6, (math.cos(a) * 0.7, 0))
    fin("Jaw__rock", bm, ROCK, "rock", False, 700)
    # dents : le long de la crête, pointées vers le bas et vers l'autre mâchoire
    bm = new_bm()
    a = AMAX
    tip_dir = Vector((-math.sin(a) * 0.55 - math.cos(a) * 0.6, 0, math.cos(a) * 0.55 - math.sin(a) * 0.75)).normalized()
    wtop = W * math.sqrt(1 - 0.62 ** 2)
    for k in range(7):
        y = (k - 3) / 3 * wtop * 0.86
        L = 2.6 - 0.25 * abs(k - 3) + (0.5 if k % 2 == 0 else 0)
        base = Vector(((R0 + 0.45) * math.cos(a), y, (R0 + 0.45) * math.sin(a)))
        cone(bm, base, base + tip_dir * L, 0.55, 5)
    for k in range(6):  # crocs latéraux, plus courts
        for sy in (-1, 1):
            a2 = AMAX * (0.3 + 0.11 * k)
            w = W * math.sqrt(1 - (0.62 * a2 / AMAX) ** 2) * 0.86
            base = Vector((R0 * math.cos(a2), sy * w, R0 * math.sin(a2)))
            cone(bm, base, base + Vector((-math.cos(a2) * 0.3, -sy * 0.2, -0.2 - math.sin(a2) * 0.2)).normalized() * 1.2, 0.34, 4)
    fin("Jaw__teeth", bm, (0.86, 0.80, 0.70), "plastic", False, 400)
    # veines de magma sur le dos
    bm = new_bm()
    for k in range(5):
        y0 = (k - 2) * 2.2
        pts = []
        for i in range(8):
            a2 = AMAX * (0.04 + 0.9 * i / 7)
            w = math.sqrt(max(0.0, 1 - (0.62 * a2 / AMAX) ** 2))
            pts.append(((R1 + 0.22) * math.cos(a2), (y0 + 0.5 * math.sin(i * 1.7 + k)) * w, (R1 + 0.22) * math.sin(a2)))
        pipe(bm, pts, [0.17, 0.2, 0.16, 0.2, 0.15, 0.18, 0.12, 0.05], 4)
    fin("Jaw__glow", bm, LAVA, "neon", False, 400)


def phoenix():
    # phénix : corps (tête vers -Y), origine au centre du corps ; ailes et queue séparées pour battre
    bm = new_bm()
    ball(bm, (0, 0, 0), 1.0, 2, (0.9, 1.5, 1.0))
    pipe(bm, [(0, -1.1, 0.4), (0, -1.9, 1.3), (0, -2.3, 2.1)], [0.6, 0.42, 0.36], 8)
    ball(bm, (0, -2.5, 2.3), 0.52, 2, (0.9, 1.2, 0.9))
    cone(bm, (0, -2.95, 2.25), (0, -3.9, 1.95), 0.26, 5)  # bec
    for k in range(3):  # aigrette
        flame_geo(bm, 1.1 + 0.3 * k, 0.2, k * 2.0, 5, 0.0, tr(0, -2.3 + 0.3 * k, 2.6) @ rx(0.5 + 0.2 * k))
    fin("Phoenix__body", bm, FIRE, "neon", True, 900)
    bm = new_bm()
    ball(bm, (0, -0.3, -0.25), 0.8, 2, (0.8, 1.3, 0.8))
    for sx in (-1, 1):
        ball(bm, (sx * 0.3, -2.85, 2.45), 0.1, 1)
    fin("Phoenix__glow", bm, CORE, "neon", True, 500)

    # aile : part de l'origine (épaule) vers +X, à plat dans XZ ; l'autre est la même tournée de 180°
    def wing(name, col, k, th):
        bm = new_bm()
        pipe(bm, [(0, 0, 0), (2.6, 0, 1.7 * k + 0.4), (5.6, 0, 2.2 * k + 0.5), (9.0, 0, 1.4 * k + 0.2)], [0.5 * k, 0.4 * k, 0.28 * k, 0.08], 6)
        for i in range(9):
            t = i / 8
            bx = 0.9 + 8.0 * t
            bz = (0.5 + 1.8 * math.sin(t * math.pi * 0.75)) * k + 0.2
            L = (4.6 - 2.2 * abs(t - 0.45) * 2 + 1.2 * t) * (0.55 + 0.45 * k)
            ang = -1.25 + 0.95 * t  # plumes : vers le bas près du corps, vers l'extérieur au bout
            dx, dz = math.sin(ang + math.pi / 2) * 0.0 + math.cos(ang) * 0.0, 0
            ux, uz = math.cos(ang - math.pi / 2 + 1.1 * t), math.sin(ang - math.pi / 2 + 0.2 * t)
            n_ = math.hypot(ux, uz)
            ux, uz = ux / n_, uz / n_
            px, pz = -uz, ux
            w = 0.62 * k
            pts = [(bx - px * w, bz - pz * w), (bx + ux * L * 0.55 - px * w * 1.15, bz + uz * L * 0.55 - pz * w * 1.15), (bx + ux * L, bz + uz * L), (bx + ux * L * 0.55 + px * w * 1.15, bz + uz * L * 0.55 + pz * w * 1.15), (bx + px * w, bz + pz * w)]
            v = geo(bm, lambda b: slab(b, pts, -th, th))
            xform(v, rx(math.pi / 2))
        fin(name, bm, col, "neon", False, 500)

    wing("PhoenixWing__outer", FIRE, 1.0, 0.07)
    wing("PhoenixWing__core", CORE, 0.6, 0.1)
    # queue : cinq longues plumes vers l'arrière (+Y) et vers le bas
    bm = new_bm()
    for k in range(5):
        u = (k - 2) / 2
        pts = []
        for i in range(7):
            t = i / 6
            pts.append((u * 2.4 * t, 0.8 + 6.5 * t, -0.3 - 2.6 * t * t + 0.5 * math.sin(t * 5 + k)))
        pipe(bm, pts, [0.36, 0.42, 0.4, 0.34, 0.26, 0.16, 0.03], 5)
        ball(bm, pts[-2], 0.42, 1, (1, 1.5, 0.6))
    fin("PhoenixTail", bm, (1.0, 0.58, 0.14), "neon", True, 700)


def start_tree():
    # sapin de départ (feux de dragster) : mât et boîtier, 6,2 de haut ; les lampes sont posées par le jeu
    bm = new_bm()
    tube(bm, (0, 0, 0), (0, 0, 6.2), 0.16, 0.14, 8)
    lathe(bm, [(0.6, 0), (0.5, 0.2), (0.2, 0.3)], 8)
    add_box(bm, -1.1, -0.2, 2.6, 1.1, 0.2, 6.0, 0.06)
    fin("StartTree", bm, (0.12, 0.12, 0.14), "metal", False, 200)
    # damier d'arrivée : bandeau à plat (8 x 2), origine au centre
    bm = new_bm()
    for i in range(8):
        for j in range(2):
            if (i + j) % 2 == 0:
                add_box(bm, -4 + i, -1 + j, 0.0, -3 + i, j, 0.05)
    fin("Checker", bm, (0.95, 0.95, 0.95), "plastic", False, 100)


def volcano():
    # volcan en deux moitiés : celle-ci côté +X (l'autre est la même tournée de 180°).
    # 24 de large à la base, 15 de haut, cratère de 3 de rayon ; origine au sol, au centre du volcan.
    prof = [(12.0, 0), (9.6, 2.4), (7.2, 5.6), (5.2, 9.2), (3.9, 12.6), (3.3, 15.0), (2.5, 14.3), (2.2, 12.8)]
    bm = new_bm()
    seg = 14
    rings = []
    for k in range(seg + 1):
        a = -math.pi / 2 + math.pi * k / seg
        ring = []
        for (r, z) in prof:
            kk = 1 + (0.09 * noise.noise(Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, z * 0.35))) if 0 < k < seg else 0)
            ring.append(bm.verts.new((max(0.0, r * kk * math.cos(a)), r * kk * math.sin(a), z)))
        rings.append(ring)
    for k in range(seg):
        for i in range(len(prof) - 1):
            bm.faces.new((rings[k][i], rings[k + 1][i], rings[k + 1][i + 1], rings[k][i + 1]))
    # face de coupe (x = 0) et dessous
    cut = [rings[0][i] for i in range(len(prof))] + [rings[seg][i] for i in reversed(range(len(prof)))]
    bm.faces.new(cut)
    bm.faces.new([rings[k][0] for k in reversed(range(seg + 1))])
    bm.faces.new([rings[k][-1] for k in range(seg + 1)])
    fin("VolcanoHalf__rock", bm, ROCK, "rock", False, 600)
    # coulées de lave sur le flanc et lèvre du cratère
    bm = new_bm()
    for (a0, wig, rr) in ((-1.05, 0.5, 0.42), (-0.25, -0.6, 0.5), (0.55, 0.4, 0.38), (1.15, -0.4, 0.34)):
        pts, rad = [], []
        for i in range(9):
            t = i / 8
            z = 14.9 - 14.6 * t
            r = 3.3 + (12.0 - 3.3) * (t ** 0.8) + 0.3
            a = a0 + wig * 0.25 * math.sin(t * 5.0)
            pts.append((r * math.cos(a), r * math.sin(a), z))
            rad.append(rr * (0.7 + 0.9 * t))
        pipe(bm, pts, rad, 5)
    for k in range(9):
        a = -math.pi / 2 + 0.1 + (math.pi - 0.2) * k / 8
        ball(bm, (3.25 * math.cos(a), 3.25 * math.sin(a), 15.0), 0.5, 1, (1, 1, 0.5))
    fin("VolcanoHalf__lava", bm, LAVA, "neon", True, 900)
    # cœur de magma : plaque lumineuse sur la face de coupe
    bm = new_bm()
    v = geo(bm, lambda b: slab(b, [(-10.5, 0.3), (-7.0, 5.0), (-4.4, 10.0), (-2.6, 14.0), (2.6, 14.0), (4.4, 10.0), (7.0, 5.0), (10.5, 0.3)], 0.0, 0.2))
    xform(v, Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))))  # (x, y, z) -> (z, x, y)
    fin("VolcanoHalf__core", bm, CORE, "neon", False, 60)


def throne():
    # trône de magma : estrade d'orgues basaltiques (dessus à 4 de haut, 13 x 10), dossier de colonnes,
    # coulées de lave et liserés d'or. Face vers -Y, origine au sol sous le centre de l'estrade.
    bm = new_bm()
    add_box(bm, -6.5, -5.0, 2.8, 6.5, 5.0, 4.0, 0.25)
    add_box(bm, -8.0, -6.6, 1.4, 8.0, 5.6, 2.8, 0.25)
    add_box(bm, -9.5, -8.2, 0.0, 9.5, 6.2, 1.4, 0.25)
    for i in range(9):  # dossier : orgues de hauteurs croissantes vers le centre
        u = (i - 4) / 4
        h = 21.0 - 9.0 * abs(u) ** 1.3 + 1.2 * math.sin(i * 2.4)
        lathe(bm, [(1.25, 0), (1.25, h - 0.3), (1.05, h)], 6, u * 8.6, 6.6 + 0.9 * abs(u), 0.0, math.pi / 6)
    for sx in (-1, 1):  # accoudoirs
        for k in range(3):
            lathe(bm, [(1.0, 0), (1.0, 7.5 - k * 1.4), (0.85, 7.8 - k * 1.4)], 6, sx * 8.2, 3.2 - k * 2.3, 0.0, math.pi / 6)
    fin("MagmaThrone__rock", bm, ROCK, "rock", False, 900)
    bm = new_bm()
    for sx in (-1, 1):  # cascades de lave entre les orgues et de chaque côté de l'estrade
        add_box(bm, sx * 3.1 - 0.5, 5.3, 4.0, sx * 3.1 + 0.5, 5.55, 17.0)
        add_box(bm, sx * 5.4 - 0.4, 5.6, 4.0, sx * 5.4 + 0.4, 5.85, 13.5)
        add_box(bm, sx * 7.2 - 0.6, -6.7, 0.05, sx * 7.2 + 0.6, -6.5, 2.8)
        add_box(bm, sx * 2.2 - 0.5, -8.3, 0.05, sx * 2.2 + 0.5, -8.1, 1.4)
    for i in range(9):  # sommets incandescents
        u = (i - 4) / 4
        h = 21.0 - 9.0 * abs(u) ** 1.3 + 1.2 * math.sin(i * 2.4)
        lathe(bm, [(0.9, 0), (0.9, 0.12)], 6, u * 8.6, 6.6 + 0.9 * abs(u), h, math.pi / 6)
    disc(bm, 11.0, 0.0, 0.06, 20, 0, -1.0, 0.12, 6.0)  # flaque au pied
    fin("MagmaThrone__lava", bm, LAVA, "neon", False, 900)
    bm = new_bm()
    for (w, d0, d1, z) in ((6.5, -5.0, 5.0, 4.0), (8.0, -6.6, 5.6, 2.8), (9.5, -8.2, 6.2, 1.4)):
        add_box(bm, -w, d0 - 0.06, z - 0.22, w, d0 + 0.02, z + 0.04)
    v = geo(bm, lambda b: slab(b, star(8, 1.7, 0.8, math.pi / 8), -0.08, 0.08))  # blason
    xform(v, tr(0, 5.2, 12.5) @ rx(math.pi / 2))
    add_box(bm, -0.3, 5.15, 5.0, 0.3, 5.3, 10.6)
    fin("MagmaThrone__gold", bm, GOLD, "metal", False, 400)


def build():
    flames()
    ash_and_lava()
    rocks()
    salamander()
    smoke()
    geyser()
    portal()
    jaws()
    phoenix()
    start_tree()
    volcano()
    throne()

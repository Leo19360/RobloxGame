# Throw the Car - les 14 crochets de la dépanneuse (boutique du mécano, crochet lancé).
#
#   "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python blender/hookkit.py -- [--render]
#
# Sorties : assets/kits/hookkit.fbx / .blend / _meta.json, src/shared/Config/HookKitMeta.luau,
# assets/renders/hookkit.png (--render). Le jeu les assemble dans src/client/Controllers/HookArt.luau, qui
# porte aussi la couleur et la matière de chaque finition.
#
# Une pièce = « <crochet>_<Finition> ». Origine en haut de l'oeil (attache du câble), le crochet pend vers -Z,
# ouvert vers +X, longueur 3,3 à 3,8.
import os, sys, math, re
import bpy, bmesh
from mathutils import Vector, Matrix, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tugkit import xform, made, rz, around, loft, ring
import townkit as T
from townkit import new_bm, add_box, lathe, tube
import shopkit
from shopkit import T_, R, put, sweep

T.PIECES.clear()
T.KIT_NAME, T.SOURCE = "HookKit", "hookkit"
T.FBX = os.path.join(T.OUT_DIR, "hookkit.fbx")
T.BLEND = os.path.join(T.OUT_DIR, "hookkit.blend")
T.META = os.path.join(T.OUT_DIR, "hookkit_meta.json")
T.LUAU = os.path.join(T.ROOT, "src", "shared", "Config", "HookKitMeta.luau")
T.write_preview = lambda: None

PI = math.pi
FLIP = R(PI / 2, "X")  # couche un anneau dans le plan du crochet (XZ)
with open(os.path.join(T.ROOT, "src", "client", "Controllers", "HookArt.luau"), encoding="utf-8") as f:
    FINISH = {n: (int(r) / 255, int(g) / 255, int(b) / 255, k) for n, r, g, b, k in re.findall(r'(\w+) = \{ C\((\d+), (\d+), (\d+)\), "(\w+)"', f.read())}


class Hook:
    """Un maillage par finition : h.Gold, h.Lava... ; done() les termine."""

    def __init__(self, name):
        self._name, self._bms = name, {}

    def __getattr__(self, finish):
        assert finish in FINISH, finish
        return self._bms.setdefault(finish, new_bm())

    def done(self, flat=()):
        for finish, bm in self._bms.items():
            name = self._name + "_" + finish
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0002)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            limit = math.radians(8 if finish in flat else 38)
            bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if not e.is_manifold or e.calc_face_angle(PI) > limit])
            me = bpy.data.meshes.new(name)
            bm.to_mesh(me)
            bm.free()
            ob = bpy.data.objects.new(name, me)
            bpy.context.scene.collection.objects.link(ob)
            for p in me.polygons:
                p.use_smooth = True
            tris = sum(len(p.vertices) - 2 for p in me.polygons)
            assert tris <= 6000, f"{name}: {tris} triangles"
            T.PIECES.append((name, ob, FINISH[finish][:3], True, tris))


# ====================================================================== outils
def spline(ctrl, n=40):
    """Courbe lisse (Catmull-Rom) par des points (x, z)."""
    c = [Vector(p) for p in ctrl]
    c = [c[0] * 2 - c[1]] + c + [c[-1] * 2 - c[-2]]
    out = []
    for i in range(n + 1):
        t = i / n * (len(c) - 3)
        k = min(int(t), len(c) - 4)
        t -= k
        a, b, d, e = c[k:k + 4]
        out.append(.5 * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t ** 3))
    return out


def tab(v, u):
    """Valeur lissée dans une table [(u, valeur)] (ou constante)."""
    if not isinstance(v, (list, tuple)):
        return v
    for (a, x), (b, y) in zip(v, v[1:]):
        if u <= b:
            k = max(0, (u - a) / (b - a))
            return x + (y - x) * k * k * (3 - 2 * k)
    return v[-1][1]


def frames(P):
    """Normale (dans le plan, côté intérieur du crochet) à chaque point."""
    out = []
    for i in range(len(P)):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        out.append(Vector((-t.y, t.x)))
    return out


def at(p, n=None, off=0.0, y=0.0):
    q = p + n * off if n else p
    return Vector((q.x, y, q.y))


def forge(bm, P, w, d, seg=16, e=1.0, a=0.0, b=1.0, grow=0.0, shift=0.0, turn=0.0):
    """Barre forgée le long de P : demi-largeur w dans le plan, d en épaisseur, e < 1 = section carrée.
    a..b : portion de la courbe (bague, plaque) ; grow : surépaisseur ; shift : décalage vers l'intérieur."""
    N, last = frames(P), len(P) - 1
    secs = []
    ia, ib = round(a * last), round(b * last)
    for i in range(ia, ib + 1):
        u = i / last
        ww, dd = tab(w, u) + grow, tab(d, u) + grow
        s = []
        for k in range(seg):
            q = 2 * PI * k / seg + turn
            c, si = math.cos(q), math.sin(q)
            c, si = math.copysign(abs(c) ** e, c), math.copysign(abs(si) ** e, si)
            s.append(at(P[i], N[i], ww * c + shift, dd * si))
        secs.append(s)
    loft(bm, secs)


def torus(bm, m, r, t, seg=30, sides=12):
    ring(bm, [(r + t * math.cos(2 * PI * k / sides), t * math.sin(2 * PI * k / sides)) for k in range(sides)], seg, m=m)


def eye(bm, r=.4, t=.13):
    torus(bm, T_(0, 0, -r - t) @ FLIP, r, t)


def ball(bm, c, r, sub=3):
    n = 4 * sub  # pas d'opérateur bmesh ici : il rendrait périmés les sommets suivis par made()
    prof = [(max(.004, math.sin(PI * k / n)), -math.cos(PI * k / n)) for k in range(n + 1)]
    put(bm, T_(*c) @ Matrix.Diagonal((*(r if isinstance(r, tuple) else (r, r, r)), 1)), lathe, prof, 6 * sub)


def spike(bm, p, q, r, seg=8, bend=(0, 0, 0)):
    """Pointe courbée de p à q."""
    p, q, bend = Vector(p), Vector(q), Vector(bend)
    pts = [p.lerp(q, k / 5) + bend * math.sin(PI * k / 5) for k in range(6)]
    sweep(bm, pts, [r, r * .92, r * .76, r * .54, r * .28, .004], seg)


def star(bm, m, r, t, inner=.45):
    v = [bm.verts.new((math.cos(PI / 2 + k * PI / 5) * r * (1 if k % 2 == 0 else inner), 0, math.sin(PI / 2 + k * PI / 5) * r * (1 if k % 2 == 0 else inner))) for k in range(10)]
    f, b = bm.verts.new((0, -t, 0)), bm.verts.new((0, t, 0))
    for k in range(10):
        bm.faces.new((v[k], v[(k + 1) % 10], f))
        bm.faces.new((v[(k + 1) % 10], v[k], b))
    xform(v + [f, b], m)


def shard(bm, c, dirv, length, r, seg=6, foot=.5):
    """Cristal taillé : prisme à pointe, le pied enfoncé."""
    q = Vector(dirv).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
    put(bm, T_(*c) @ q, lathe, [(r * .75, -foot * r), (r, length * .2), (r * .86, length * .68), (.004, length)], seg)


def helix(bm, r, z0, z1, turns, t, seg=6, n=16):
    k = int(turns * n)
    sweep(bm, [(r * math.cos(2 * PI * i / n), r * math.sin(2 * PI * i / n), z0 + (z1 - z0) * i / k) for i in range(k + 1)], t, seg)


def bolts(bm, n, r, z, size=.06, a0=0.0):
    """Boulons à six pans autour d'un collier."""
    around(bm, n, lambda b: made(b, put, T_(r, 0, z) @ R(PI / 2, "Y"), lathe, [(size, -.05), (size, .035), (size * .6, .06), (.004, .062)], 6), a0)


def both(bm, fn, *a, **kw):
    """Devant et derrière."""
    around(bm, 2, lambda b: made(b, fn, *a, **kw))


J = spline([(0, -1.2), (0, -1.65), (-.06, -2.1), (.0, -2.68), (.34, -3.2), (.9, -3.4), (1.42, -3.14), (1.62, -2.62), (1.54, -2.15), (1.32, -1.8)], 44)
JW = [(0, .2), (.25, .23), (.5, .34), (.62, .34), (.8, .24), (.94, .11), (1, .012)]
JD = [(0, .2), (.25, .2), (.55, .25), (.8, .18), (.94, .1), (1, .012)]


def latch(bm, pin, y=.075):
    """Linguet de sécurité : lame bombée de la tige à la pointe, avec son axe."""
    P = spline([(.02, -1.72), (.5, -1.86), (1.0, -1.98), (1.4, -2.12)], 10)
    forge(bm, P, [(0, .11), (.5, .075), (1, .055)], y * 1.6, 10, .5)
    put(pin, T_(.05, 0, -1.74) @ FLIP, lathe, [(.004, -.31), (.09, -.3), (.1, -.27), (.1, .27), (.09, .3), (.004, .31)], 12)


# ====================================================================== les crochets
def rusty():
    h = Hook("rusty")
    eye(h.Rust, .4, .15)
    forge(h.Rust, J, JW, JD)
    for v in h.Rust.verts:  # métal piqué
        v.co += noise.noise_vector(v.co * 3.1) * .035
    lathe(h.Iron, [(.27, -1.52), (.36, -1.47), (.37, -1.12), (.33, -1.05), (.2, -1.0)], 20)
    bolts(h.Iron, 4, .37, -1.29, .075, PI / 4)
    latch(h.Iron, h.Iron)
    for k, (a, b) in enumerate(((.42, .5), (.48, .57), (.55, .62))):  # réparé au ruban adhésif
        forge(h.Tape, J, JW, JD, 16, 1, a, b, .03 + .012 * (k % 2))
    P = spline([(.33, -2.72), (.5, -2.62), (.56, -2.44)], 6)
    forge(h.Tape, P, .012, .11, 6, .5)
    h.done()


def steel():
    h = Hook("steel")
    U = [(-.4, -.98), (-.43, -.7)] + [(.43 * math.cos(q), -.56 + .43 * math.sin(q)) for q in [PI - PI * k / 14 for k in range(15)]] + [(.43, -.7), (.4, -.98)]
    sweep(h.Steel, [(x, 0, z) for x, z in U], .13, 12)
    put(h.Iron, T_(0, 0, -.93) @ R(PI / 2, "Y"), lathe, [(.004, -.7), (.13, -.69), (.15, -.66), (.15, -.56), (.1, -.55), (.1, .55), (.15, .56), (.15, .66), (.13, .69), (.004, .7)], 6)
    lathe(h.Blue, [(.16, -.86), (.3, -.9), (.41, -1.02), (.44, -1.14), (.44, -1.34), (.4, -1.47), (.3, -1.56), (.2, -1.58)], 28)
    for z in (-1.13, -1.35):
        ring(h.Yellow, [(.42, z - .035), (.462, z - .03), (.462, z + .03), (.42, z + .035)], 28)
    bolts(h.Steel, 6, .43, -1.24, .055)
    ring(h.Iron, [(.18, -1.66), (.3, -1.64), (.32, -1.58), (.18, -1.56)], 24)
    forge(h.Steel, J, JW, JD, 20)
    forge(h.Blue, J, JW, JD, 20, 1, .46, .7, .028)
    for a in (.45, .7):
        forge(h.Yellow, J, JW, JD, 20, 1, a - .012, a + .012, .045)
    latch(h.Yellow, h.Iron)
    h.done()


def pirate():
    h = Hook("pirate")
    eye(h.Gold, .36, .11)
    torus(h.Gold, T_(0, 0, -.95), .16, .07, 18, 8)
    lathe(h.Gold, [(.12, -.94), (.26, -.98), (.42, -1.1), (.55, -1.32), (.62, -1.62), (.64, -1.82), (.72, -1.86), (.74, -1.93), (.72, -2.0), (.62, -2.02), (.2, -1.96)], 32)
    bolts(h.Gold, 12, .7, -1.93, .035)
    ring(h.Leather, [(.55, -1.66), (.665, -1.64), (.62, -1.36), (.52, -1.34)], 32)
    P = spline([(0, -1.9), (0, -2.2), (.0, -2.5), (.14, -3.02), (.58, -3.46), (1.12, -3.38), (1.46, -2.96), (1.46, -2.48), (1.26, -2.08)], 36)
    forge(h.Steel, P, [(0, .17), (.4, .19), (.7, .15), (.92, .07), (1, .01)], [(0, .17), (.4, .17), (.7, .13), (.92, .07), (1, .01)], 16)
    lathe(h.Leather, [(.18, -2.02), (.27, -2.05), (.27, -2.2), (.18, -2.24)], 16)
    for q in range(2):  # tête de mort et os croisés, des deux côtés
        m = rz(PI * q)
        for s in (-1, 1):
            put(h.Bone, m, sweep, [(-.34 * s, -.6, -1.72), (.34 * s, -.6, -1.24)], .045, 8)
            for e in (-1, 1):
                for k in (-1, 1):
                    put(h.Bone, m, ball, (.35 * s * e + .035 * k, -.6, (-1.24 if e > 0 else -1.72) + .035 * k * s * -e), .062, 1)
        put(h.Bone, m, ball, (0, -.62, -1.4), (.235, .17, .215), 3)
        put(h.Bone, m, add_box, -.12, -.77, -1.68, .12, -.56, -1.5, .04)
        for s in (-1, 1):
            put(h.Black, m, ball, (.092 * s, -.755, -1.43), (.066, .045, .072), 2)
            put(h.Black, m, add_box, .04 * s - .009, -.782, -1.675, .04 * s + .009, -.7, -1.58)
        put(h.Black, m, star, T_(0, -.775, -1.52) @ R(PI, "X"), .042, .03)
    h.done()


def tow():
    h = Hook("tow")
    eye(h.Black, .38, .14)
    lathe(h.Steel, [(.14, -.96), (.25, -.98), (.27, -1.05), (.25, -1.12), (.14, -1.14)], 20)
    for k in range(6):
        z = -1.12 - .2 * k
        lathe(h.Yellow if k % 2 == 0 else h.Black, [(.2, z - .2), (.235, z - .18), (.235, z - .02), (.2, z)], 20)
    lathe(h.Yellow, [(.3, -2.72), (.44, -2.62), (.47, -2.5), (.47, -2.38), (.4, -2.28), (.24, -2.22)], 6, rot=PI / 6)
    lathe(h.Beacon, [(.2, -2.3), (.31, -2.26), (.31, -2.18), (.2, -2.14)], 20)
    P = spline([(.24, -2.45), (.62, -2.86), (1.1, -3.12), (1.55, -2.92), (1.74, -2.42), (1.62, -1.92)], 26)
    W, D = [(0, .19), (.35, .17), (.7, .13), (.9, .08), (1, .01)], [(0, .17), (.5, .14), (.72, .13), (.86, .2), (1, .01)]
    around(h.Yellow, 3, lambda b: made(b, forge, P, W, D, 14, .6, 0, .72))
    around(h.Black, 3, lambda b: made(b, forge, P, W, D, 14, .6, .7, 1, .012))
    around(h.Black, 3, lambda b: made(b, forge, P, W, D, 14, .6, .3, .38, .02))
    def piston(b):
        sweep(b, [(.22, 0, -1.78), (.78, 0, -2.36)], .085, 10)
    def rod(b):
        sweep(b, [(.7, 0, -2.28), (1.16, 0, -2.94)], .05, 10)
        put(b, T_(.24, 0, -1.8) @ FLIP, lathe, [(.004, -.14), (.09, -.13), (.09, .13), (.004, .14)], 10)
    around(h.Black, 3, lambda b: made(b, piston))
    around(h.Steel, 3, lambda b: made(b, rod))
    ball(h.Beacon, (0, 0, -2.72), (.17, .17, .12), 2)
    h.done()


def scorpion():
    h = Hook("scorpion")
    eye(h.Gold, .34, .11)
    lathe(h.Gold, [(.2, -.84), (.3, -.88), (.34, -.98), (.3, -1.08), (.2, -1.1)], 24)
    P = spline([(0, -.95), (-.1, -1.45), (-.16, -2.0), (.02, -2.68), (.48, -3.2), (1.12, -3.22), (1.56, -2.8), (1.66, -2.3)], 80)
    N, S = frames(P), [(0, .36), (.5, .35), (1, .22)]
    n = 8
    for k in range(n):
        a, b = (k + .06) / n, (k + .94) / n
        prof = [(a, .1), (a + .02, .16), ((a + b) / 2, 1), (b - .025, .86), (b, .6)]
        size = tab(S, (a + b) / 2)
        table = [(u, size * (.62 + .42 * s)) for u, s in prof]
        forge(h.Shell, P, table, [(u, v * .95) for u, v in table], 16, .85, a, b)
        i = round((a + (b - a) * .62) * 80)
        for y, r in ((0, .1), (.17, .07), (-.17, .07)):  # épines du dos, côté extérieur
            o = at(P[i], N[i], -size * (.86 if y == 0 else .78), y * size / .3)
            t = (P[min(i + 3, 80)] - P[i]).normalized()
            q = o + Vector((-N[i].x, y * 1.2, -N[i].y)) * (.3 if y == 0 else .18) + Vector((t.x, 0, t.y)) * .13
            spike(h.Umber, o, q, r * size / .3, 8)
        for s in (-1, 1):  # venin qui luit sur les flancs
            c = at(P[i], N[i], 0, s * size * .9)
            v = made(h.Venom, ball, (0, 0, 0), (size * .16, size * .13, size * .34), 2)
            xform(v, T_(*c) @ Matrix(((N[i].x, 0, P[min(i + 1, 80)].x - P[i - 1].x, 0), (0, 1, 0, 0), (N[i].y, 0, P[min(i + 1, 80)].y - P[i - 1].y, 0), (0, 0, 0, 1))).normalized())
    forge(h.Umber, P, [(0, .24), (.5, .23), (1, .15)], [(0, .23), (.5, .22), (1, .14)], 14)
    ball(h.Shell, (1.64, 0, -2.02), (.27, .25, .33))
    ring(h.Umber, [(.17, -2.34), (.23, -2.34), (.23, -2.26), (.17, -2.26)], 16, m=T_(1.66, 0, 0))
    G = spline([(1.62, -1.82), (1.52, -1.5), (1.28, -1.26), (.96, -1.3), (.8, -1.52)], 22)
    forge(h.Black, G, [(0, .2), (.35, .13), (.8, .055), (1, .008)], [(0, .19), (.35, .12), (.8, .05), (1, .008)], 14)
    spike(h.Umber, (1.72, 0, -1.8), (1.86, 0, -1.4), .09)
    ball(h.Venom, (.785, 0, -1.68), (.07, .07, .12), 2)
    h.done()


def magnet():
    h = Hook("magnet")
    eye(h.Steel, .3, .1)
    torus(h.Iron, T_(0, 0, -.94) @ R(PI / 2, "Y") @ Matrix.Diagonal((1.2, 1, 1, 1)), .19, .075, 22, 10)
    U = [Vector((.78 * math.cos(q), -2.14 + .78 * math.sin(q))) for q in [PI - PI * k / 30 for k in range(31)]]
    U = [Vector((-.78, -3.0 + .1 * k)) for k in range(9)] + U + [Vector((.78, -2.2 - .1 * k)) for k in range(9)]
    forge(h.Red, U, .3, .33, 24, .42)
    for s in (-1, 1):
        x = .78 * s
        add_box(h.Steel, x - .335, -.365, -3.42, x + .335, .365, -2.95, .06)
        add_box(h.Volt, x - .25, -.28, -3.46, x + .25, .28, -3.4, .02)
        for k in range(5):  # bobine de cuivre
            z = -2.78 + .115 * k
            forge(h.Copper, [Vector((x, z - .05)), Vector((x, z - .025)), Vector((x, z + .025)), Vector((x, z + .05))], [(0, .335), (.3, .375), (.7, .375), (1, .335)], [(0, .365), (.3, .405), (.7, .405), (1, .365)], 24, .42)
        for z in (-2.88, -2.2):
            add_box(h.Black, x - .37, -.4, z - .04, x + .37, .4, z + .04, .025)
        both(h.White, put, T_(x, -.335, -2.03), add_box, -.13, -.02, -.035, .13, .02, .035, .01)  # + et -
    both(h.White, put, T_(.78, -.335, -2.03), add_box, -.035, -.02, -.13, .035, .02, .13, .01)
    add_box(h.Black, -.34, -.42, -1.62, .34, .42, -1.14, .09)
    lathe(h.Iron, [(.16, -1.16), (.24, -1.14), (.24, -1.04), (.14, -1.0)], 18)
    both(h.Volt, put, T_(0, -.42, -1.38) @ FLIP, lathe, [(.13, -.04), (.13, .02), (.09, .05), (.004, .06)], 20)
    both(h.Steel, put, T_(0, -.42, -1.38) @ FLIP, ring, [(.13, -.03), (.18, -.03), (.17, .04), (.13, .035)], 20)
    for y, sgn in ((-.12, 1), (.12, -1)):  # arcs électriques entre les pôles
        z = [-3.18, -3.42, -3.12, -3.4, -3.08, -3.36, -3.16]
        pts = [(-.46 + .92 * k / 6, y + .05 * sgn * (-1) ** k, z[k] if sgn > 0 else -6.5 - z[k]) for k in range(7)]
        sweep(h.Volt, pts, [.02, .045, .035, .05, .035, .045, .02], 5)
    h.done()


def claw():
    h = Hook("claw")
    eye(h.Steel, .34, .11)
    lathe(h.Black, [(.13, -.86), (.27, -.88), (.29, -.94), (.27, -1.0), (.13, -1.02)], 20)
    lathe(h.Steel, [(.12, -1.7), (.12, -.95)], 14)
    helix(h.Steel, .21, -1.02, -1.52, 4.5, .04)
    lathe(h.Violet, [(.2, -1.5), (.42, -1.54), (.62, -1.68), (.72, -1.88), (.74, -2.02), (.62, -2.2), (.3, -2.28)], 30)
    ring(h.Pulse, [(.7, -2.0), (.765, -1.985), (.76, -1.9), (.69, -1.89)], 30)
    ring(h.Steel, [(.24, -1.56), (.36, -1.55), (.36, -1.49), (.24, -1.47)], 24)
    ring(h.Black, [(.26, -2.32), (.42, -2.3), (.44, -2.22), (.26, -2.2)], 24)
    ball(h.Pulse, (0, 0, -2.27), (.27, .27, .16))
    A = spline([(.5, -2.0), (.92, -2.12), (1.24, -2.42), (1.34, -2.72)], 14)
    B = spline([(1.34, -2.74), (1.34, -3.08), (1.12, -3.44), (.76, -3.64), (.5, -3.66)], 20)
    def axle(b, x, z, r, w):
        put(b, T_(x, 0, z) @ FLIP, lathe, [(.004, -w), (r * .7, -w), (r, -w + .04), (r, w - .04), (r * .7, w), (.004, w)], 16)
    def steelbits(b):
        axle(b, 1.34, -2.73, .13, .3)
        axle(b, .58, -2.02, .12, .28)
        sweep(b, [(.5, 0, -2.42), (1.18, 0, -2.88)], .045, 10)
    def darkbits(b):
        sweep(b, [(.36, 0, -2.3), (.84, 0, -2.65)], .08, 10)
        forge(b, B, [(0, .19), (.6, .16), (1, .05)], [(0, .2), (.6, .17), (1, .1)], 14, .5, .72, 1, .02)
        for k in range(3):  # coussinets de prise
            i = 6 + 3 * k
            q = B[i]
            put(b, T_(q.x - .17, 0, q.y + .04 * k), add_box, -.05, -.12, -.06, .05, .12, .06, .02)
    around(h.Violet, 3, lambda b: made(b, forge, A, [(0, .13), (.5, .19), (1, .15)], [(0, .18), (.5, .21), (1, .17)], 14, .5))
    around(h.Violet, 3, lambda b: made(b, forge, B, [(0, .15), (.2, .19), (.6, .16), (1, .05)], [(0, .17), (.2, .2), (.6, .17), (1, .1)], 14, .5, 0, .74))
    around(h.Steel, 3, lambda b: made(b, steelbits))
    around(h.Black, 3, lambda b: made(b, darkbits))
    around(h.Pulse, 3, lambda b: made(b, forge, A, .03, .07, 8, .6, .2, .85, 0, -.19))
    around(h.Pulse, 3, lambda b: made(b, forge, B, .03, .06, 8, .6, .1, .6, 0, -.18))
    h.done()


def magma():
    h = Hook("magma")
    P = spline([(0, -.95), (-.03, -1.5), (-.08, -2.05), (.02, -2.7), (.4, -3.26), (.98, -3.44), (1.5, -3.14), (1.7, -2.56), (1.56, -1.98), (1.24, -1.56)], 90)
    N = frames(P)
    S = [(0, .3), (.3, .32), (.55, .4), (.75, .33), (.9, .2), (1, .012)]
    forge(h.Lava, P, [(u, v * .8) for u, v in S], [(u, v * .74) for u, v in S], 12, 1, 0, .93)
    torus(h.Lava, T_(0, 0, -.5) @ FLIP, .36, .1, 24, 8)
    for k in range(7):  # oeil en blocs de roche
        a0 = 2 * PI * k / 7 + .1
        Q = [Vector((.36 * math.cos(a0 + .74 * q / 4), -.5 + .36 * math.sin(a0 + .74 * q / 4))) for q in range(5)]
        forge(h.Basalt, Q, [(0, .12), (.5, .155), (1, .115)], [(0, .13), (.5, .16), (1, .125)], 6, 1, turn=.3)
    cuts = [0, .1, .2, .31, .42, .52, .62, .715, .8]
    for k, (a, b) in enumerate(zip(cuts, cuts[1:])):  # plaques de basalte, la lave dans les fentes
        m = (a + b) / 2
        s, a, b = tab(S, m), a + .009, b - .009
        forge(h.Basalt, P, [(a, s * .84), (m, s * 1.1), (b, s * .88)], [(a, s * .82), (m, s * 1.06), (b, s * .86)], 7, 1, a, b, turn=.9 * k)
        i = round(m * 90)
        o = at(P[i], N[i], -s * .8, .05 * (-1) ** k)
        t = P[min(i + 4, 90)] - P[i]
        spike(h.Basalt, o, o + Vector((-N[i].x, 0, -N[i].y)) * (.42 + .16 * (k % 2)) + Vector((t.x, .05 * (-1) ** k, t.y)) * .9, .15, 5)
    forge(h.Basalt, P, S, S, 7, 1, .81, 1, .02)
    for v in h.Basalt.verts:
        v.co += noise.noise_vector(v.co * 2.3) * .05
    for s in (-1, 1):  # braises sur les plaques
        for u in (.15, .365, .57, .755):
            i = round(u * 90)
            c = at(P[i], N[i], .02, s * tab(S, u) * .98)
            star(h.Lava, T_(*c) @ R(u * 9, "Y") @ Matrix.Diagonal((.5, 1, 1.5, 1)), .15, .09, .3)
    h.done(("Basalt",))


def candy():
    h = Hook("candy")
    ring(h.Dough, [(.37 + .185 * math.cos(2 * PI * k / 14), .165 * math.sin(2 * PI * k / 14)) for k in range(14)], 32, m=T_(0, 0, -.56) @ FLIP)
    for s in (-1, 1):  # glaçage devant et derrière, bord ondulé
        arc = [-1.2 + 2.4 * k / 8 for k in range(9)]
        prof = [(.37 + .215 * math.sin(q), s * .195 * math.cos(q)) for q in arc] + [(.37 + .12 * math.sin(q), s * .06) for q in reversed(arc)]
        v = made(h.Pink, ring, prof, 40, 0, T_(0, 0, -.56) @ FLIP)
        for p in v:
            d = Vector((p.co.x, 0, p.co.z + .56))
            a, r = math.atan2(d.z, d.x), d.length
            if abs(r - .37) > .12:
                k = 1 + .045 * math.sin(a * 9) * (1 if r > .37 else -1)
                p.co.x, p.co.z = d.x * k, d.z * k - .56
        for k in range(22):
            a, r = k * 2.4, .37 + .12 * math.sin(k * 1.7)
            y = -s * .195 * math.cos(math.asin(min(1, abs(r - .37) / .215)))
            c, t = Vector((r * math.cos(a), y, r * math.sin(a) - .56)), Vector((math.cos(k * 1.3), 0, math.sin(k * 1.3))) * .042
            sweep((h.White, h.Mint, h.Yellow)[k % 3], [c - t, c - t * .6, c + t * .6, c + t], [.008, .022, .022, .008], 5)
    P = spline([(0, -.98), (0, -1.6), (-.02, -2.15), (.04, -2.72), (.4, -3.2), (.92, -3.36), (1.42, -3.12), (1.64, -2.62), (1.62, -2.16)], 72)
    N = frames(P)
    r = .27
    forge(h.White, P, [(0, r), (.96, r), (.985, r * .8), (1, r * .3)], [(0, r), (.96, r), (.985, r * .8), (1, r * .3)], 20)
    for k in range(3):  # rayures en relief, torsadées
        for a0, span, bm in ((0, 1.05, h.Red), (1.45, .16, h.Mint)):
            secs = []
            for i in range(0, 71):
                q0 = 2 * PI * k / 3 + a0 + i * .15
                sec = [at(P[i], N[i], (r + .022) * math.cos(q0 + span * j / 4), (r + .022) * math.sin(q0 + span * j / 4)) for j in range(5)]
                secs.append(sec + [at(P[i], N[i], r * .8 * math.cos(q0 + span * j / 4), r * .8 * math.sin(q0 + span * j / 4)) for j in (4, 0)])
            loft(bm, secs)
    lathe(h.Red, [(.3, -1.42), (.36, -1.4), (.36, -1.2), (.3, -1.18)], 24)  # noeud et grelot
    for s in (-1, 1):
        L = [Vector(p) for p in ((.04, -1.3), (.34, -1.02), (.74, -.98), (.86, -1.28), (.72, -1.56), (.34, -1.5), (.04, -1.3))]
        Q = spline([(s * p.x, p.y) for p in L], 24)
        v = made(h.Red, forge, Q, .045, .15, 8, .5)
        xform(v, T_(0, -.3, 0) @ rz(s * -.12))
        Q = spline([(s * .06, -1.34), (s * .26, -1.68), (s * .32, -2.04)], 8)
        v = made(h.Red, forge, Q, [(0, .07), (1, .15)], .03, 8, .5)
        xform(v, T_(0, -.36, 0))
    ball(h.Red, (0, -.37, -1.3), (.14, .12, .13), 2)
    ball(h.Gold, (0, -.44, -1.52), .15)
    ring(h.Gold, [(.13, -.02), (.172, -.02), (.172, .02), (.13, .02)], 20, m=T_(0, -.44, -1.52))
    ball(h.Black, (0, -.57, -1.56), (.03, .03, .05), 1)
    h.done()


def crystal():
    h = Hook("crystal")
    eye(h.Steel, .34, .1)
    lathe(h.Steel, [(.16, -.84), (.3, -.88), (.36, -1.0), (.36, -1.14), (.42, -1.2), (.4, -1.28), (.26, -1.3)], 6, rot=PI / 6)
    P = spline([(0, -1.1), (0, -1.6), (-.06, -2.1), (.02, -2.7), (.38, -3.24), (.94, -3.44), (1.48, -3.16), (1.7, -2.58), (1.6, -2.0), (1.3, -1.5)], 12)
    W = [(0, .24), (.3, .27), (.6, .38), (.8, .28), (1, .008)]
    forge(h.Ice, P, W, [(0, .22), (.3, .24), (.6, .28), (.8, .2), (1, .008)], 6, 1, turn=0)
    N = frames(P)
    for s in (-1, 1):  # veine lumineuse sur les deux faces
        Q = spline([(p.x, p.y) for p in P], 40)
        D = [(0, .19), (.3, .21), (.6, .245), (.8, .175), (1, .008)]
        n = frames(Q)
        secs = []
        for i in range(3, 36):
            u = i / 40
            w = .055 * math.sin(PI * (i - 2) / 35) + .004
            y = tab(D, u)
            secs.append([at(Q[i], n[i], -w, s * (y - .06)), at(Q[i], n[i], w, s * (y - .06)), at(Q[i], n[i], 0, s * (y + .045))])
        loft(h.Frost, secs)
    for i, (u, l, r, y) in enumerate(((2, .75, .15, .0), (3, .55, .12, .12), (4, .95, .18, -.06), (5, .7, .14, .1), (6, 1.0, .19, 0), (7, .66, .14, -.1), (8, .8, .15, .05), (9, .5, .1, 0))):
        o = -N[u]
        t = (P[u + 1] - P[u - 1]).normalized()
        d = Vector((o.x + t.x * .45, y * 2.2, o.y + t.y * .45))
        shard((h.Amethyst, h.Ice)[i % 2], at(P[u], o, tab(W, u / 12) * .5, y), d, l, r)
    for k in range(6):
        a = 2 * PI * k / 6 + .3
        d = (math.cos(a), math.sin(a), .75 if k % 2 else -.35)
        shard((h.Amethyst, h.Ice)[k % 2], (.2 * math.cos(a), .2 * math.sin(a), -1.1), d, .72 if k % 2 else .5, .12)
    for k in range(3):
        a = 2 * PI * k / 3 - .5
        shard(h.Frost, (.24 * math.cos(a), .24 * math.sin(a), -1.24), (math.cos(a), math.sin(a), -.6), .42, .07)
    h.done(("Ice", "Amethyst", "Frost", "Steel"))


def dragon():
    h = Hook("dragon")
    eye(h.Gold, .36, .12)
    lathe(h.Gold, [(.2, -.88), (.38, -.94), (.44, -1.02), (.4, -1.1), (.4, -1.34), (.45, -1.42), (.4, -1.5), (.28, -1.52)], 28)
    around(h.Ember, 5, lambda b: made(b, ball, (.4, 0, -1.22), (.05, .085, .085), 2))
    lathe(h.Emerald, [(.3, -1.45), (.3, -1.7), (.36, -2.0), (.47, -2.24), (.5, -2.42), (.4, -2.56), (.1, -2.6)], 24)
    for row in range(5):  # écailles en quinconce
        z = -1.62 - .17 * row
        r = tab([(0, .3), (.45, .36), (1, .5)], row / 4)
        def scale(b, r=r, z=z, w=.155 + .012 * row):
            pts = [(r - .06, -w * .8, .1), (r - .06, w * .8, .1), (r + .02, w, -.03), (r + .05, 0, -.17), (r + .02, -w, -.03)]
            vs = [b.verts.new((x, y, z + dz)) for x, y, dz in pts]
            top, back = b.verts.new((r + .095, 0, z - .03)), b.verts.new((r - .1, 0, z - .02))
            for k in range(5):
                b.faces.new((vs[k], vs[(k + 1) % 5], top))
                b.faces.new((vs[(k + 1) % 5], vs[k], back))
            return vs + [top, back]
        around(h.Jade if row % 2 else h.Emerald, 9, scale, PI / 9 * (row % 2))
    ball(h.Ember, (0, 0, -3.02), .43)
    toe = spline([(.3, -2.36), (.62, -2.42), (.8, -2.7), (.76, -3.02)], 16)
    nail = spline([(.77, -2.92), (.76, -3.24), (.6, -3.56), (.28, -3.74)], 14)
    for k, a in enumerate((-.75, 0, .75, PI)):
        def toes(b):
            forge(b, toe, [(0, .2), (.35, .15), (.55, .19), (.8, .13), (1, .15)], [(0, .2), (.35, .16), (.55, .2), (.8, .14), (1, .16)], 14)
        def ridges(b):
            n = frames(toe)
            for i in (4, 8, 12):
                o = at(toe[i], n[i], .13)
                spike(b, o, o + Vector((n[i].x, 0, n[i].y)) * .2 + Vector((.02, 0, .1)), .075, 6)
        for bm, fn in ((h.Emerald, toes), (h.Jade, ridges)):
            xform(made(bm, fn), rz(a))
        v = made(h.Gold, forge, nail, [(0, .14), (.4, .11), (1, .008)], [(0, .14), (.4, .1), (1, .008)], 12)
        xform(v, rz(a))
    spike(h.Gold, (-.34, 0, -1.95), (-.86, 0, -1.7), .11, 8, (0, 0, -.08))
    h.done(("Jade",))


def astral():
    h = Hook("astral")
    eye(h.Gold, .36, .1)
    star(h.Star, T_(0, 0, -.46), .27, .11)
    lathe(h.Gold, [(.14, -.86), (.24, -.89), (.27, -.96), (.24, -1.03), (.18, -1.05)], 20)
    lathe(h.Navy, [(.17, -1.02), (.2, -1.3), (.19, -2.0), (.25, -2.9), (.3, -3.2), (.18, -3.42), (.004, -3.5)], 8)
    for z, r in ((-1.62, .23), (-2.2, .24), (-2.62, .26)):
        lathe(h.Gold, [(r - .05, z - .07), (r + .03, z - .05), (r + .05, z), (r + .03, z + .05), (r - .05, z + .07)], 20)
    put(h.Gold, T_(0, 0, -1.3) @ FLIP, lathe, [(.004, -.98), (.06, -.96), (.07, -.86), (.1, -.4), (.12, 0), (.1, .4), (.07, .86), (.06, .96), (.004, .98)], 14)
    for s in (-1, 1):
        ball(h.Star, (0, s * .98, -1.3), .13, 2)
        torus(h.Gold, T_(0, s * .84, -1.3) @ FLIP, .09, .035, 14, 8)
    # bras en croissant de lune
    M = [Vector((1.18 * math.cos(q), -2.34 + 1.22 * math.sin(q))) for q in [math.radians(178 + 184 * k / 48) for k in range(49)]]
    forge(h.Gold, M, [(0, .008), (.25, .2), (.5, .34), (.75, .2), (1, .008)], [(0, .008), (.25, .12), (.5, .18), (.75, .12), (1, .008)], 14, shift=.0)
    forge(h.Navy, M, [(.12, .008), (.3, .12), (.5, .22), (.7, .12), (.88, .008)], [(.12, .06), (.3, .15), (.5, .215), (.7, .15), (.88, .06)], 14, 1, .125, .875)
    for a, r in ((-42, .12), (-66, .09), (-90, .17), (-114, .09), (-138, .12)):
        q = math.radians(a)
        for s in (-1, 1):
            star(h.Star, T_(1.18 * math.cos(q), s * (.17 + .05 * (a == -90) + (.02 if abs(a + 90) < 30 else 0)), -2.34 + 1.22 * math.sin(q)), r, .06)
    for s in (-1, 1):
        star(h.Star, T_(s * 1.18, 0, -2.18), .26, .11)
    m = T_(0, 0, -2.0) @ R(.42, "X") @ R(.3, "Y")
    ring(h.Star, [(.66, -.012), (.7, -.012), (.7, .012), (.66, .012)], 48, m=m)
    put(h.Violet, m, ball, (.68, 0, 0), .12, 2)
    put(h.Gold, m, ball, (-.6, -.32, 0), .075, 2)
    h.done()


def void():
    h = Hook("void")
    eye(h.Void, .36, .12)
    torus(h.Rift, T_(0, 0, -.48) @ FLIP, .36, .05, 30, 8)
    for v in list(h.Rift.verts):  # incrustation visible sur les deux faces de l'oeil
        v.co.y *= 2.7
    lathe(h.Void, [(.14, -.88), (.26, -.92), (.32, -1.06), (.22, -1.24), (.3, -1.42), (.2, -1.62), (.004, -1.92)], 6)
    ring(h.Rift, [(.18, -1.27), (.27, -1.26), (.27, -1.22), (.18, -1.21)], 24)
    c = T_(0, 0, -2.62)
    ball(h.Void, (0, 0, -2.62), .44)
    m = c @ R(.38, "X") @ R(-.24, "Y")
    for r0, r1, z in ((.52, .7, .022), (.75, .86, .016), (.9, .94, .012)):  # disque d'accrétion
        ring(h.Rift, [(r0, -z), (r1, -z * .5), (r1, z * .5), (r0, z)], 48, m=m)
    torus(h.Rift, c @ FLIP, .47, .022, 40, 6)
    P = spline([(.14, -1.12), (.62, -1.08), (1.16, -1.5), (1.4, -2.2), (1.3, -2.94), (.88, -3.5), (.3, -3.78)], 40)
    W = [(0, .1), (.2, .16), (.55, .21), (.85, .11), (1, .006)]
    N = frames(P)
    def blade(b):
        forge(b, P, W, [(0, .1), (.5, .1), (.85, .06), (1, .006)], 6, 1)
        for i in (12, 18, 24, 30):  # épines sur le tranchant extérieur
            t = (P[i + 1] - P[i - 1]).normalized()
            o = at(P[i], N[i], tab(W, i / 40) * .7)
            spike(b, o, o + Vector((N[i].x, 0, N[i].y)) * .34 + Vector((t.x, 0, t.y)) * -.26, .085, 5)
    def edge(b):
        forge(b, P, .022, .035, 6, 1, .1, .92, 0, -.17)
        for s in (-1, 1):
            star(b, T_(1.395, s * .1, -2.2) @ Matrix.Diagonal((.45, 1, 1.5, 1)), .14, .04, .3)
    around(h.Void, 3, lambda b: made(b, blade))
    around(h.Rift, 3, lambda b: made(b, edge))
    for k in range(6):  # éclats en suspension
        a = 2 * PI * k / 6 + PI / 6
        put((h.Void, h.Rift)[k % 2], T_(.78 * math.cos(a), .78 * math.sin(a), -1.78 - .22 * (k % 3)) @ R(k, "X"), lathe, [(.004, -.13), (.055, 0), (.004, .13)], 4)
    h.done(("Void",))


def celestial():
    h = Hook("celestial")
    eye(h.Gold, .34, .1)
    torus(h.Star, T_(0, 0, .12) @ R(.16, "X"), .62, .045, 44, 8)
    lathe(h.Gold, [(.16, -.84), (.3, -.88), (.36, -.98), (.32, -1.08), (.32, -1.3), (.38, -1.38), (.34, -1.48), (.22, -1.52)], 28)
    both(h.Star, put, T_(0, -.32, -1.2) @ Matrix.Diagonal((1, 1, 1.5, 1)), ball, (0, 0, 0), (.1, .08, .1), 2)
    both(h.Gold, put, T_(0, -.32, -1.2) @ Matrix.Diagonal((1, 1, 1.5, 1)) @ FLIP, torus, Matrix.Identity(4), .115, .03, 20, 8)
    for s in (-1, 1):  # ailes : grandes plumes, puis plumes courtes et bord doré par-dessus
        for layer, (n, l0, l1, a0, a1, w, y) in enumerate(((8, 1.0, 1.95, -.42, 1.0, .15, .02), (6, .62, 1.12, -.36, .95, .13, .1))):
            for k in range(n):
                u = k / (n - 1)
                a, L = a0 + (a1 - a0) * u, l0 + (l1 - l0) * u ** .8
                x0, z0 = .24 + .1 * u, -1.32 + .26 * u
                d, up = Vector((math.cos(a), math.sin(a))), Vector((-math.sin(a), math.cos(a)))
                Q = spline([(s * (x0 + d.x * L * t + up.x * L * b), z0 + d.y * L * t + up.y * L * b) for t, b in ((0, 0), (.35, .07), (.7, .08), (1, .0))], 6)
                for f in ((-1, 1) if layer else (1,)):
                    v = made(h.Ivory, forge, Q, [(0, .05), (.3, w * .85), (.75, w), (1, .012)], [(0, .03), (.5, .035), (1, .008)], 6)
                    xform(v, T_(0, f * (y + .008 * k) if layer else .014 * (k - n / 2), 0))
        Q = spline([(s * x, z) for x, z in ((.2, -1.3), (.42, -1.0), (.72, -.72), (.98, -.36), (1.06, -.02))], 18)
        forge(h.Gold, Q, [(0, .11), (.6, .085), (1, .01)], [(0, .19), (.6, .14), (1, .01)], 12)
    P = spline([(0, -1.4), (0, -1.75), (-.05, -2.2), (.03, -2.74), (.38, -3.24), (.92, -3.42), (1.42, -3.18), (1.64, -2.7), (1.56, -2.24)], 60)
    W = [(0, .2), (.5, .29), (.8, .2), (1, .12)]
    forge(h.Ivory, P, W, [(0, .19), (.5, .23), (.8, .17), (1, .11)], 20)
    for u in (.1, .3, .52, .74, .93):
        forge(h.Gold, P, W, [(0, .19), (.5, .23), (.8, .17), (1, .11)], 20, 1, u - .012, u + .012, .04)
    N = frames(P)
    for f in (0, PI):  # filet d'or enroulé
        sweep(h.Gold, [at(P[i], N[i], (tab(W, i / 60) + .012) * math.cos(i * .33 + f), (tab([(0, .19), (.5, .23), (.8, .17), (1, .11)], i / 60) + .012) * math.sin(i * .33 + f)) for i in range(6, 57)], .026, 6)
    V = [Vector((1.3 + (.31 - .034 * k * .45) * math.cos(.35 + k * .36), -2.16 + (.31 - .034 * k * .45) * math.sin(.35 + k * .36))) for k in range(19)]
    V = spline([(1.62, -2.42), (1.63, -2.2)] + [(p.x, p.y) for p in V], 60)  # volute
    forge(h.Gold, V, [(0, .13), (.5, .085), (1, .045)], [(0, .13), (.5, .1), (1, .06)], 12)
    ball(h.Star, (V[-1].x - .02, 0, V[-1].y), .1, 2)
    h.done()


HOOKS = (rusty, steel, pirate, tow, scorpion, magnet, claw, magma, candy, crystal, dragon, astral, void, celestial)


# ====================================================================== planche de contrôle
def render():
    sc = bpy.context.scene
    names = [f.__name__ for f in HOOKS]
    for name, ob, rgb, _, _ in T.PIECES:
        hook, finish = name.rsplit("_", 1)
        kind = FINISH[finish][3]
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in rgb], 1)
        b.inputs["Roughness"].default_value = {"paint": .25, "chrome": .22}.get(kind, .7)
        b.inputs["Metallic"].default_value = .75 if kind == "chrome" else 0
        if kind == "glow":
            b.inputs["Emission Color"].default_value = (*[c ** 2.2 for c in rgb], 1)
            b.inputs["Emission Strength"].default_value = 1.3
        ob.data.materials.append(m)
        i = names.index(hook)
        ob.location = ((i % 7) * 4.1, 0, -(i // 7) * 4.9)
        ob.rotation_euler = (0, 0, .55)
    for e, rot in ((3.2, (50, 0, 25)), (1.6, (60, -30, -60))):
        sun = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", "SUN"))
        sun.data.energy = e
        sun.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (.30, .36, .50, 1)
    sc.world = w
    sc.render.engine = "BLENDER_EEVEE"
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 3000, 1080
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 29
    c = Vector((12.6, 0, -4.2))
    cam.location = c + Vector((0, -40, 7))
    cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.filepath = os.path.join(T.ROOT, "assets", "renders", "hookkit.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    for f in HOOKS:
        f()
    T.meta_and_export()
    bpy.ops.wm.save_as_mainfile(filepath=T.BLEND)
    if "--render" in T.ARGS:
        render()

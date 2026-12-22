# Les 3 œufs du gacha : garage steampunk (bronze), casque de course (argent), trophée royal (or). Voir pilotkit.py.
#
# Groupes : Base (nid, posé, ne bouge pas), Bottom et Top (les deux moitiés de coquille, coupées en zigzag et
# jointives : à l'ouverture Top saute), Spin (pièces qui tournent), Crack1..3 (fissures lumineuses, cachées
# jusqu'à l'ouverture ; Crack3 fait le tour).
from pilotkit import *
from pilotbody import *

H, R, CZ, NARROW = 1.8, 1.42, 2.25, .13
SEG = 32
MID = .1  # latitude moyenne de la coupure


def egg_pt(az, el, off=0.0):
    """Point de la coquille : az 0 = devant, el latitude (radians)."""
    k = 1 - NARROW * math.sin(el)
    r = R * math.cos(el) * k
    p = V((r * math.sin(az), -r * math.cos(az), CZ + H * math.sin(el)))
    if off:
        e = 1e-3
        q = lambda a: V((R * math.cos(a) * (1 - NARROW * math.sin(a)), 0, H * math.sin(a)))
        t = q(min(el + e, PI / 2)) - q(el - e)
        n = V((t.z, 0, -t.x)).normalized()
        p += V((n.x * math.sin(az), -n.x * math.cos(az), n.z)) * off
    return p


def split(k):
    """Latitude de la coupure pour la colonne k : dents irrégulières."""
    a = (.1, .02, -.09, -.04, .07, .13, -.02, -.11)[k % 8]
    return MID + a * (1 + .3 * math.sin(k * 1.7))


class Egg(Pilot):
    def __init__(s, id, color):
        super().__init__(id, color, color)

    def shell(s, bottom, top, inner):
        """Les deux moitiés : peau extérieure commune, doublure claire et tranche."""
        s.keep = True
        for g, m, a, sg in (("Bottom", bottom, -PI / 2, 1), ("Top", top, PI / 2, -1)):
            s.on(g, (0, 0, CZ))
            n = 11
            for off, mat, fl in ((0.0, m, False), (-.1, inner, True)):
                rows = []
                for i in range(n + 1):
                    t = i / n
                    rows.append([egg_pt(2 * PI * k / SEG, a * .985 + (split(k) - a * .985) * t ** .85, off) for k in range(SEG)])
                vs = [v for r in rows for v in r] + [egg_pt(0, a * .9999, off)]
                fs = []
                for i in range(n):
                    for k in range(SEG):
                        j = (k + 1) % SEG
                        fs.append((i * SEG + k, i * SEG + j, (i + 1) * SEG + j, (i + 1) * SEG + k))
                fs += [(len(vs) - 1, (k + 1) % SEG, k) for k in range(SEG)]
                if (sg < 0) != fl:
                    fs = [f[::-1] for f in fs]
                s.emit(vs, fs, mat)
            o = [egg_pt(2 * PI * k / SEG, split(k)) for k in range(SEG)]
            i_ = [egg_pt(2 * PI * k / SEG, split(k), -.1) for k in range(SEG)]
            fs = [(k, (k + 1) % SEG, SEG + (k + 1) % SEG, SEG + k) for k in range(SEG)]
            s.emit(o + i_, fs if sg > 0 else [f[::-1] for f in fs], inner, False)
        s.keep = False

    def cracks(s, color):
        """Fissures : 1 = devant, 2 = plus large avec des branches, 3 = tout le tour."""
        m = Mat(color, "glow")
        arcs = {"Crack1": [(-3, 3)], "Crack2": [(-8, -3), (3, 8)], "Crack3": [(8, SEG - 8)]}
        br = {"Crack1": [(0, .4), (2, -.34)], "Crack2": [(-6, .46), (5, .3), (-4, -.36)], "Crack3": [(11, -.3), (16, .42), (21, -.36)]}
        for g, spans in arcs.items():
            s.on(g, (0, 0, CZ))
            for a, b in spans:
                pts = [egg_pt(2 * PI * k / SEG, split(k), .015) for k in range(a, b + 1)]
                s.limb(pts, [.012 if i in (0, len(pts) - 1) and g == "Crack1" else .034 for i in range(len(pts))], m, 5, 1)
            for k, d in br[g]:
                a = 2 * PI * k / SEG
                e = split(k)
                s.limb([egg_pt(a, e, .015), egg_pt(a + .1 * (1 if k % 2 else -1), e + d * .4, .015), egg_pt(a - .03, e + d * .7, .015), egg_pt(a + .09, e + d, .012)], [.032, .026, .018, .005], m, 5, 1)

    def girdle(s, el, w, off, mat, seg=32, n=2):
        """Cerclage horizontal."""
        rows = []
        for e, o in ((el - w, -.03), (el - w, off * .7), (el - w * .7, off), (el + w * .7, off), (el + w, off * .7), (el + w, -.03)):
            rows.append([egg_pt(2 * PI * k / seg, e, o) for k in range(seg)])
        s.grid(rows, mat, True, False, False)

    def rib(s, az, e0, e1, w, off, mat, n=8, taper=0.0):
        """Nervure verticale."""
        rows = []
        for i in range(n + 1):
            e = e0 + (e1 - e0) * i / n
            c = max(.12, math.cos(e))
            q = w * (1 - taper * i / n)
            rows.append([egg_pt(az + u * q / (R * c), e, o) for u, o in ((-1, -.03), (-.8, off), (.8, off), (1, -.03))])
        s.grid(rows, mat, True, True, True)

    def on_shell(s, az, el, off=0.0):
        """Repère posé sur la coquille : Z vers l'extérieur."""
        p, q = egg_pt(az, el, off), egg_pt(az, el, off + .1)
        return aim(p, q - p, (0, 0, 1))

    def gear(s, r, t, teeth, mat, hub=None):
        out = []
        for i in range(teeth):
            for a, q in ((-.32, .8), (-.2, 1), (.2, 1), (.32, .8)):
                b = 2 * PI * (i + a) / teeth
                out.append((r * q * math.sin(b), r * q * math.cos(b)))
        M = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))).inverted()  # plan de face -> Z vers l'extérieur
        with s.at(rx(-PI / 2)):
            s.plate(out, t, mat, None, .02)
        s.lathe([(r * .38, t * .5), (r * .38, t + .05), (r * .26, t + .07), (r * .24, t + .02), (.002, t + .02)], hub or mat, 12)
        for k in range(4):
            s.ell((r * .58 * math.cos(k * PI / 2 + .4), r * .58 * math.sin(k * PI / 2 + .4), t), (r * .11, r * .11, .02), GUN, 8, 5)


def bronze():
    f = Egg("egg_bronze", "#C8702C")
    brass = Mat("#F0B23C", "metal")
    cop = lambda c: Mat(c, "metal", [L(lambda P: ((np.arctan2(P[:, 0], -P[:, 1]) / (2 * PI) * 12 + .5 * (np.floor(P[:, 2] * 1.7) % 2)) % 1 < .035).astype(float), dark(c, .55)),
                                       L(lambda P: ((P[:, 2] * 1.7) % 1 < .045).astype(float), dark(c, .55)),
                                       L(lambda P: smooth(.35, .75, noise3(P * 1.5)) * .55, "#4FA58C")])
    f.shell(cop("#C46A2A"), cop("#D9803A"), Mat("#FFE7B8", "flat"))
    f.on("Top")
    for k in range(6):
        a = PI / 6 + k * PI / 3
        f.rib(a, .52, 1.42, .1, .06, brass, 7, .3)
        for e in (.62, .86, 1.1):
            f.lathe([(.05, 0), (.045, .03), (.002, .05)], Mat("#FFE0A0", "metal"), 8, f.on_shell(a, e, .05))
    f.girdle(.48, .055, .08, brass)
    with f.at(tr(0, 0, CZ + H - .04)):  # soupape au sommet
        f.lathe([(.36, -.08), (.38, .03), (.27, .1), (.15, .13), (.15, .3), (.21, .33), (.21, .4), (.08, .44), (.002, .44)], brass, 18)
        f.box((.62, .1, .09), Mat("#D93A2C", "paint"), tr(0, 0, .38), .03)
        f.box((.1, .62, .09), Mat("#D93A2C", "paint"), tr(0, 0, .38), .03)
    f.on("Bottom")
    f.girdle(-.32, .06, .08, brass)
    for k in range(16):
        f.lathe([(.05, 0), (.045, .03), (.002, .05)], Mat("#FFE0A0", "metal"), 8, f.on_shell(2 * PI * k / 16 + .2, -.32, .07))
    with f.at(f.on_shell(0, -.3, .0)):  # manomètre
        f.lathe([(.44, -.1), (.47, .12), (.43, .2), (.37, .2), (.36, .14)], brass, 24)
        f.lathe([(.37, .1), (.37, .145), (.002, .145)], Mat("#FFF8E6", "flat", [L(lambda P: ((np.hypot(P[:, 0], P[:, 1]) > .25) & (np.arctan2(P[:, 1], P[:, 0]) > -.6) & (np.arctan2(P[:, 1], P[:, 0]) < .9)).astype(float), "#E5483A"),
                                                                               L(lambda P: ((np.hypot(P[:, 0], P[:, 1]) > .27) & ((np.arctan2(P[:, 1], P[:, 0]) * 2.6) % 1 < .16)).astype(float), "#2A2C36")]), 24)
        f.box((.05, .3, .03), Mat("#2A2C36", "flat"), rz(-.7) @ tr(0, .1, .165), .0)
        f.ell((0, 0, .16), (.06, .06, .04), brass, 8, 5)
    for sx in (-1, 1):  # tuyaux
        pts = [egg_pt(sx * a, e, o) for a, e, o in ((.34, -.36, .1), (.62, -.55, .13), (1.0, -.52, .13), (1.35, -.2, .13), (1.75, -.24, .13), (2.1, -.6, .12))]
        f.limb(pts, .085, Mat("#E08A44", "metal"), 9, 3)
        for i in (1, 3):
            d = pts[i + 1] - pts[i - 1]
            with f.at(aim(pts[i], d)):
                f.lathe([(.12, -.07), (.13, -.05), (.13, .05), (.12, .07)], brass, 10)
    f.on("SpinA", egg_pt(-.92, .72, .05))  # engrenages (tournent)
    with f.at(f.on_shell(-.92, .74, .02)):
        f.gear(.42, .1, 10, brass, STEEL)
    f.on("SpinB", egg_pt(-.52, .98, .05))
    with f.at(f.on_shell(-.44, 1.0, .02)):
        f.gear(.25, .1, 7, Mat("#B9C2D0", "metal"), brass)
    f.on("Base", (0, 0, 0))
    with f.at(tr(0, 0, .36) @ rx(-PI / 2)):  # nid : pneu et gravier d'écrous
        f.tire(1.5, .7, None, wall="#F0B23C")
    f.lathe([(1.0, .02), (1.0, .25), (.7, .32), (.002, .34)], Mat("#4A3A34", "rubber"), 20)
    for a, z in ((.7, .76), (2.6, .76), (4.4, .76)):
        with f.at(tr(1.2 * math.sin(a), -1.2 * math.cos(a), z) @ rz(a) @ rx(.25)):
            f.lathe([(.19, -.07), (.19, .07), (.09, .07), (.09, -.07)], STEEL, 6, None, False)
    f.cracks("#FFE9A0")
    return f


def silver():
    f = Egg("egg_silver", "#CBD5E3")
    neon = Mat("#38C8FF", "glow")
    pearl = Mat("#E9EFF8", "metal", [L(absband(0, 0, .2), "#2B6BE8"), L(absband(0, .26, .31), "#2B6BE8")])
    cb = Mat("#2C313F", "paint", [L(carbon(.11), "#4A5166")])
    f.shell(cb.plus(L(lambda P: (P[:, 2] > CZ - .5).astype(float), "#DDE5F0"), L(both(lambda P: (P[:, 2] > CZ - .5).astype(float), absband(0, 0, .2)), "#2B6BE8")), pearl, Mat("#D8F1FF", "flat"))
    f.on("Top")  # visière de casque
    vis = lambda az, el, o: egg_pt(az, el, o)
    n, rows = 18, []
    for e, o in ((.36, -.04), (.38, .06), (.52, .11), (.68, .09), (.72, -.04)):
        rows.append([vis(-1.15 + 2.3 * i / n, e + .05 * math.cos((-1.15 + 2.3 * i / n) * 1.3), o) for i in range(n + 1)])
    f.grid([list(r) for r in zip(*rows)], Mat("#1B2440", "paint", [L(glint, "#9FE4FF"), L(lambda P: smooth(CZ + .6, CZ + 1.3, P[:, 2]) * .5, "#3A7BE8")]), True, True, True)
    f.limb([vis(-1.2 + 2.4 * i / 12, .33 + .05 * math.cos((-1.2 + 2.4 * i / 12) * 1.3), .04) for i in range(13)], .045, neon, 6, 1)
    for sx in (-1, 1):  # pivots
        with f.at(f.on_shell(sx * 1.32, .52, -.02)):
            f.lathe([(.25, 0), (.25, .1), (.18, .15), (.1, .15), (.08, .18), (.002, .18)], STEEL, 18)
            f.ring((0, 0, .11), .22, .025, neon, seg=18, tseg=5)
    for sx in (-1, 1):  # aileron arrière sur deux mâts
        f.limb([egg_pt(PI - sx * .3, .62, -.05), V((sx * .5, 1.55, CZ + 1.35)), V((sx * .55, 1.75, CZ + 1.62))], [.1, .07, .06], STEEL, 8, 2, squash=.5)
        f.box((.07, .62, .5), Mat("#2B6BE8", "paint"), tr(sx * 1.22, 1.72, CZ + 1.72), .03)
    f.box((2.4, .55, .08), cb, tr(0, 1.72, CZ + 1.66) @ rx(.2), .03)
    f.box((2.4, .3, .07), Mat("#2B6BE8", "paint"), tr(0, 1.86, CZ + 1.88) @ rx(.45), .03)
    rows = []  # crête
    for i in range(12):
        a = .95 + 1.7 * i / 11
        az, e = (0, a) if a <= PI / 2 else (PI, PI - a)
        o = .2 * math.sin(PI * (i + .3) / 11.6) + .02
        p0, p1 = egg_pt(az, e, -.05), egg_pt(az, e, o)
        rows.append([p0 + V((-.11, 0, 0)), p1 + V((-.07, 0, 0)), p1 + V((.07, 0, 0)), p0 + V((.11, 0, 0))])
    f.grid(rows, Mat("#2B6BE8", "paint"))
    f.on("Bottom")
    f.girdle(-.3, .035, .05, neon)
    for sx in (-1, 1):  # ailettes latérales
        for k, e in enumerate((-.5, -.72)):
            p = [egg_pt(sx * 1.2, e, -.05), egg_pt(sx * 1.45, e + .08, .42 - .1 * k), egg_pt(sx * 1.95, e + .2, .62 - .14 * k), egg_pt(sx * 2.0, e + .05, .05)]
            f.grid([[q + V((0, 0, .04)) for q in p], [q - V((0, 0, .04)) for q in p]], cb if k else Mat("#2B6BE8", "paint"), smooth=False)
    for sx in (-1, 1):  # entrées d'air
        with f.at(f.on_shell(sx * .5, -.62, -.02)):
            f.box((.2, .42, .1), STEEL, None, .04)
            f.box((.12, .34, .1), Mat("#141824", "flat"), tr(0, 0, .02), .02)
    f.plate([(x * 1.15, z * 1.15) for x, z in ((.12, .42), (-.24, -.06), (-.03, -.06), (-.12, -.42), (.24, .07), (.04, .07))], .05, neon, tr(0, 0, CZ - .74), .0,
            lambda v: (v.x, egg_pt(math.asin(v.x / 1.3), math.asin((v.z - .74) / H), .02).y + v.y, v.z))  # éclair
    f.on("Base", (0, 0, 0))
    f.lathe([(1.25, 0), (1.45, .05), (1.48, .2), (1.3, .34), (1.05, .4), (.9, .52), (.8, .5), (.7, .3), (.002, .3)], Mat("#8E9AB0", "metal"), 32)
    f.ring((0, 0, .27), 1.42, .05, neon, seg=36, tseg=6)
    for k in range(4):  # griffes
        with f.at(rz(PI / 4 + k * PI / 2)):
            f.limb([(0, -1.35, .1), (0, -1.58, .45), (0, -1.4, .85), (0, -1.1, .98)], [.15, .14, .1, .04], STEEL, 8, 3)
    f.on("SpinA", (0, 0, CZ))  # anneau de vitesse
    for k in range(3):
        a0 = k * 2 * PI / 3
        f.limb([V((2.0 * math.sin(a0 + t * .16), -2.0 * math.cos(a0 + t * .16), CZ - .1 + .28 * math.sin(a0 + t * .16))) for t in range(10)], [.01] + [.02 + .006 * t for t in range(8)] + [.01], neon, 6, 1)
    f.cracks("#C8F4FF")
    return f


def gold():
    f = Egg("egg_gold", "#FFC22E")
    g_ = Mat("#FFC22E", "metal")
    ruby = Mat("#E4284A", "gem")
    az = lambda P: np.arctan2(P[:, 0], -P[:, 1])

    def lattice(P):  # losanges gravés, une perle à chaque croisement
        u, v = az(P) * 5, (P[:, 2] - CZ) * 3.4
        a, b = np.abs(np.sin(u + v)), np.abs(np.sin(u - v))
        return np.maximum((np.minimum(a, b) < .075).astype(float) * .8, (np.maximum(a, b) < .26).astype(float))

    def pearls(P):
        u, v = az(P) * 5, (P[:, 2] - CZ) * 3.4
        return (np.maximum(np.abs(np.sin(u + v)), np.abs(np.sin(u - v))) < .17).astype(float)
    sh = lambda c: Mat(c, "metal", [L(lattice, "#C9801A"), L(pearls, "#FFF6D0")])
    f.shell(sh("#FFBE2A"), sh("#FFCB45"), Mat("#FFF1C4", "flat"))
    f.on("Top")
    f.girdle(.5, .05, .07, Mat("#C4203A", "paint"))
    f.girdle(.57, .022, .1, g_)
    f.girdle(.43, .022, .1, g_)
    for k in range(8):
        a = 2 * PI * k / 8 + PI / 8
        f.ell(egg_pt(a, .5, .08), (.09, .09, .09), Mat("#FFFFFF", "gem"), 8, 6)
        f.rib(a - PI / 8, .66, 1.3, .055, .05, g_, 6, .5)
        with f.at(f.on_shell(a - PI / 8, .8, .03)):
            f.ell((0, 0, 0), (.1, .16, .07), ruby if k % 2 == 0 else Mat("#3E8BFF", "gem"), 8, 6, 1.5, False)
    f.crown(g_, "#E4284A", .62, CZ + H - .22, .42, 7)
    f.ell((0, 0, CZ + H - .02), (.5, .5, .3), Mat("#C4203A", "cloth"), 14, 8)
    f.ell((0, 0, CZ + H + .36), .13, g_, 10, 7)
    f.on("Bottom")
    f.girdle(-.36, .045, .08, g_)
    with f.at(f.on_shell(0, -.36, .02)):  # emblème : roue ailée au rubis
        f.lathe([(.4, -.08), (.44, .08), (.38, .15), (.3, .15), (.28, .08), (.002, .08)], g_, 24)
        for k in range(5):
            with f.at(rz(2 * PI * k / 5)):
                f.box((.07, .26, .08), g_, tr(0, .19, .1), .02)
        f.ell((0, 0, .1), (.16, .16, .12), ruby, 10, 7, 1.6, False)
    for sx in (-1, 1):
        for k in range(4):
            a0, e0 = .34, -.3 - .1 * k
            q = [egg_pt(sx * (a0 + t), e0 + .28 * t * (1.2 - .25 * k), .09 + .06 * math.sin(t * 2)) for t in (0, .35 - .03 * k, .85 - .13 * k)]
            f.limb(q, [.05, .12, .01], Mat("#FFF0B4", "paint"), 7, 3, (0, 0, 1), .45)
    f.wings([g_, Mat("#FFF0B4", "paint", [L(lambda P: smooth(.7, 1.3, P[:, 2]), "#FFC83C")]), Mat("#FFD24A", "paint")], 6, 1.25, 1.0, y=.35, z=CZ - .1, width=.17, sweep=.3, droop=-.3)
    for n, sx in (("WingL", 1), ("WingR", -1)):  # ailes écartées de la coquille
        g = f.geo[n]
        g.V = [v + V((sx * 1.02, .0, -.05)) for v in g.V]
        f.joints[n] = V((sx * 1.3, .35, CZ - .15))
    f.on("Base", (0, 0, 0))
    vel = Mat("#C4203A", "cloth", [L(lambda P: smooth(.55, .2, P[:, 2]) * .5, "#7E1026")])
    f.lathe([(1.25, 0), (1.42, .04), (1.45, .16), (1.25, .24), (1.2, .26)], g_, 32)
    f.ell((0, 0, .48), (1.32, 1.32, .36), vel, 26, 10, 2.8)
    f.ring((0, 0, .5), 1.32, .06, g_, seg=30, tseg=6)
    for k in range(4):
        a = PI / 4 + k * PI / 2
        c = V((1.38 * math.sin(a), -1.38 * math.cos(a), .5))
        f.ell(c, .13, g_, 10, 7)
        f.lathe([(.06, .0), (.1, -.1), (.14, -.36), (.002, -.36)], Mat("#FFD860", "cloth"), 10, tr(c))
    f.on("Halo", (0, 0, CZ))
    for k in range(6):
        a = 2 * PI * k / 6 + .3
        f.star(Mat("#FFF3B0", "glow"), .13 if k % 2 else .18, .05, 4, .3, tr(2.0 * math.sin(a), -2.0 * math.cos(a), CZ + 1.0 * math.sin(k * 2.1)) @ rz(a))
    f.cracks("#FFF8D8")
    return f


SETS = {"eggs": [("egg_bronze", bronze), ("egg_silver", silver), ("egg_gold", gold)]}

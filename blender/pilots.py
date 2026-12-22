# Les 39 pilotes du gacha, un par fonction (corps et accessoires : pilotbody.py). Voir pilotkit.py pour lancer.
from pilotkit import *
from pilotbody import *

Z = V((0, 0, 1))


def visor(c, hi=.45):
    return Mat(c, "paint", [L(grad(2, -.25, .4), mix(c, "#FFFFFF", .12)), L(glint, light(c, .75))])


def P_(*a, **k):
    return Pilot(*a, **k)


# ====================================================================== ŒUF DE BRONZE
def tom():
    f = P_("tom", "#E23B34", "#F7F7FA", "#B01E26")
    s = f.suit.plus(L(absband(0, .52, .66), "#F7F7FA"))
    f.torso(s)
    f.belt(BLACK)
    f.collar(f.acc)
    f.number(7)
    f.legs(f.suit.plus(L(lambda P: ((P[:, 0] > .72)).astype(float), "#F7F7FA")), Mat("#F2F2F6", "leather"), f.suit, toe=f.suit)
    f.arm(1, "flex", "thumb", f.suit.plus(L(lambda P: (P[:, 0] > .75).astype(float), "#F7F7FA")), Mat("#F2F2F6", "leather"), f.sec, thumb=(-.15, 0, 1))
    f.arm(-1, "hip", "fist", f.suit.plus(L(lambda P: (P[:, 0] > .75).astype(float), "#F7F7FA")), Mat("#F2F2F6", "leather"), f.sec)
    f.head((.02, .06, -.12))
    f.full(Mat("#E23B34", "paint", [L(absband(0, 0, .2), "#F7F7FA"), L(absband(0, .27, .33), "#F7F7FA")]), visor("#27324F"), STEEL)
    f.ridge(Mat("#F7F7FA", "paint"), .1, .05)
    return f


def lili():
    f = P_("lili", "#F7BE2E", "#3A3D4C", skin=0)
    f.torso(Mat("#F4F4F8"))
    ov = Mat("#F7BE2E", "cloth", [L(both(band(2, 2.28, 2.62), absband(0, 0, .26), front), "#E0A019")])
    f.wrap(1.45, 2.72, .05, ov, 7)
    for sx in (-1, 1):
        f.limb([(sx * .4, f.front_y(sx * .4, 2.65, .06), 2.65), (sx * .44, f.front_y(sx * .44, 3.05, .05), 3.05), (sx * .42, 0, 3.4), (sx * .4, .42, 3.1), (sx * .3, .5, 2.65)], .085, ov, 8, 4, squash=.5)
        f.ell((sx * .4, f.front_y(sx * .4, 2.62, .1), 2.62), (.08, .05, .08), STEEL, 10, 6)
    f.belt(Mat("#6B4630", "leather"), STEEL, 1.95, pouches=(.52, -.52))
    f.legs(ov, Mat("#6B4630", "leather"), Mat("#F4F4F8"), pads=Mat("#3A3D4C", "rubber"))
    f.neck()
    f.arm(1, "hip", "fist", Mat("#F4F4F8"), Mat("#3A3D4C", "leather"), Mat("#F7BE2E"), bare=None)
    f.arm(-1, "low", "fist", Mat("#F4F4F8"), Mat("#3A3D4C", "leather"), Mat("#F7BE2E"))
    f.held(-1, ry(-.45), rz(PI / 2 - .3), tr(0, 0, .15)).wrench(STEEL, 1.7, Mat("#E23B34", "paint"))
    f.head((0, -.08, .15))
    f.face("#3C8B4C", "#B5512A", "happy", "grin", lashes=True)
    hair = Mat("#DB6A2E", "leather", [L(stripes(0, .13, .3, 2, .3), "#C2541F")])
    f.hair(hair)
    for sx in (-1, 1):  # couettes
        f.ell((sx * .95, .22, .32), .15, Mat("#3A3D4C", "rubber"), 10, 7)
        f.lock([(sx * .98, .24, .34), (sx * 1.38, .3, .42), (sx * 1.5, .26, -.05), (sx * 1.38, .16, -.42)], [.14, .27, .24, .02], hair, 10)
    for a in (-.25, .05, .34):  # frange
        f.lock([direction(a - .1, .85) * .95, direction(a, .55) * 1.02, direction(a + .12, .36) * .98], [.13, .15, .02], hair, 8, .6)
    f.goggles(STEEL, Mat("#77D3FF", "paint", [L(glint, "#FFFFFF")]), .62, .25, .32, Mat("#3A3D4C", "rubber"), head_pt((.98, 1.02, 1.0), 0), .03, .9)
    return f


def gus():
    f = P_("gus", "#7C8A4C", "#D9BC82", skin=2)
    coat = f.suit.plus(L(spots(.42, .5, 3.0), dark("#7C8A4C", .22)), L(spots(.35, .4, 7.0), "#A7A265"))
    f.torso(coat, 1.12, 1.18)
    f.belt(Mat("#5B3B26", "leather"), GOLD, 2.0, .2, pouches=(.6, -.6, .3))
    f.legs(Mat("#8C7650"), Mat("#5B3B26", "leather"), Mat("#D9BC82"), feet=((.55, 0, .3), (-.55, 0, -.3)), r=(.42, .37, .28))
    f.on("Body")
    f.ring((0, .0, 3.42), .5, .19, Mat("#E8D7B2", "cloth", [L(spots(.13, .5, 1.0), "#CDB88C")]), (0, .08, 1), 20, 10)
    f.limb([(-.62, f.front_y(-.6, 3.05, .05), 3.1), (0, f.front_y(0, 2.6, .06), 2.6), (.62, f.front_y(.6, 2.15, .06), 2.15)], .08, Mat("#5B3B26", "leather"), 8, 4, squash=.5)
    f.arm(1, "hip", "fist", coat, Mat("#5B3B26", "leather"), Mat("#E8D7B2"))
    f.arm(-1, "salute", "open", coat, Mat("#5B3B26", "leather"), Mat("#E8D7B2"))
    f.head((-.03, .05, 0))
    f.face("#5B4326", "#6B6660", "calm", None)
    f.moustache(Mat("#8A857D", "leather"), .5, .2, .13)
    f.ell(f.fpt(direction(0, -.72), .02), (.2, .12, .12), Mat("#8A857D", "leather"), 10, 6)
    cap = Mat("#6E4629", "leather", [L(absband(0, 0, .035), "#4B2E1A")])
    f.jet(cap, Mat("#E8D7B2"), (.92, .6, -.26), head_pt((.93, .98, .98), 0, base=-.72))
    for sx in (-1, 1):
        f.patch(f.pt, oval(.26, .42, -.42, 16, 2.4, sx * 1.35), cap, .03, .05, 3)
        f.ell(f.pt(direction(sx * 1.35, -.72), .09), .06, GOLD, 8, 6)
    f.goggles(GOLD, Mat("#8FE0F0", "paint", [L(glint, "#FFFFFF")]), .56, .27, .34, Mat("#3B2617", "leather"), off=.03, tilt=.8)
    return f


def nina():
    f = P_("nina", "#2FBF71", "#1F2A36")
    s = f.suit.plus(L(both(absband(0, .5, 9)), "#1F2A36"), L(absband(0, .46, .5), "#FF7A28"))
    f.torso(s, .92, .95)
    f.belt(BLACK, None)
    f.collar(f.acc)
    f.number(21, Mat("#FFFFFF", "flat"), disc_col=None)
    f.legs(f.suit.plus(L(band(2, 1.0, 1.12), "#FF7A28")), Mat("#1F2A36", "leather"), Mat("#FF7A28"), feet=((.5, -.12, .2), (-.42, .12, -.3)), pads=Mat("#1F2A36", "rubber"))
    f.arm(1, "low", "fist", f.suit.plus(L(band(2, .5, .6), "#FF7A28")), f.dk, Mat("#FF7A28"), Mat("#1F2A36", "paint"))
    f.held(1, ry(-.25), rx(.25), tr(0, 0, -.55)).bottle(Mat("#2F7BFF", "paint", [L(band(2, .38, .62), "#FFFFFF"), L(band(2, .06, .12), "#FFFFFF")]), STEEL, 1.35, .26)
    f.arm(-1, "hip", "fist", f.suit.plus(L(band(2, .5, .6), "#FF7A28")), f.dk, Mat("#FF7A28"), Mat("#1F2A36", "paint"))
    f.head((.05, .0, .18))
    f.full(Mat("#2FBF71", "paint", [L(lambda P: ((P[:, 2] + P[:, 1] * .55) < -.42).astype(float), "#1F2A36"), L(lambda P: (np.abs((P[:, 2] + P[:, 1] * .55) + .4) < .035).astype(float), "#FF7A28")]), visor("#F26A1B"), Mat("#FF7A28", "paint"))
    f.plate([(-.55, .0), (.4, .0), (1.25, .5), (1.05, .62), (.1, .58), (-.25, .35)], .13, Mat("#1F2A36", "paint", [L(lambda P: (P[:, 2] > .43).astype(float), "#FF7A28")]), tr(-.065, .12, .82) @ rz(PI / 2), .04)
    return f


def maxt():
    f = P_("max", "#2F6FE0", "#FFD23A", skin=1)
    f.torso(f.suit.plus(L(both(front, lambda P: (np.abs(P[:, 0]) * .9 + 2.35 > P[:, 2]).astype(float) * (np.abs(P[:, 0]) * .9 + 2.12 < P[:, 2])), "#FFD23A")), 1.05)
    f.belt(BLACK, STEEL)
    f.collar(f.acc, .22)
    f.number(44, Mat("#FFFFFF", "flat"), z=2.86, size=.5, disc_col=None)
    f.neck()
    f.legs(f.suit, Mat("#F4F4F8", "leather"), Mat("#FFD23A"), feet=((.55, 0, .25), (-.5, 0, -.2)), toe=Mat("#2F6FE0"))
    f.arm(-1, "hip", "fist", f.suit, Mat("#FFD23A", "leather"), Mat("#F4F4F8"))
    f.arm(1, "hold", "fist", f.suit, Mat("#FFD23A", "leather"), Mat("#F4F4F8"))
    f.held(1, tr(.02, -.05, .42), rz(-.35))  # turbo
    f.ring((0, 0, 0), .34, .19, STEEL, (0, 1, 0), 22, 10)
    f.lathe([(.32, -.12), (.32, .12), (.24, .16), (.2, .05), (.002, .05)], GUN, 18, rx(PI / 2))
    for i in range(8):
        f.box((.05, .05, .24), STEEL, tr(0, -.12, 0) @ ry(i * PI / 4) @ tr(0, 0, .13) @ rz(.6), .0)
    f.ell((0, -.2, 0), .07, Mat("#FFD23A", "metal"), 10, 6)
    f.limb([(.3, 0, .28), (.32, 0, .5), (.34, .02, .66)], [.16, .16, .19], STEEL, 12, 2)
    f.head((-.02, -.06, -.15))
    f.face("#2F6FE0", "#3A2A20", "sly", "smirk")
    f.jet(Mat("#2F6FE0", "paint", [L(absband(0, .3, .42), "#FFD23A")]), None, (.95, .62, -.22), head_pt((.95, 1.0, .98), 0))
    f.goggles(BLACK, Mat("#FFC02E", "paint", [L(glint, "#FFFFFF")]), .6, .26, .33, None, off=.03, tilt=.85)
    for i in range(7):  # crête
        a = .75 + i * .32
        d = V((0, -math.cos(a), math.sin(a)))
        h = (.45, .62, .74, .8, .72, .58, .42)[i]
        f.lock([d * .88, d * (1.0 + h * .5) + V((0, .06, 0)), d * (1.0 + h) + V((0, .24, .04))], [.17, .17, .012], Mat("#FFD23A", "leather", [L(grad(2, 1.0, 1.75), "#FF8A1E")]), 8, .55)
    return f


def zoe():
    f = P_("zoe", "#F58FC0", "#FFFFFF")
    zz = Mat("#F58FC0", "cloth", [L(both(zigzag(0, 2, .42, .2, .17)), "#FFFFFF"), L(both(zigzag(0, 2, .42, .2, .17), stripes(2, .68, .5)), "#8E4FD0")])
    f.torso(zz, .92, .95)
    f.belt(Mat("#6B2FA8", "leather"), Mat("#FFFFFF", "metal"))
    f.collar(Mat("#6B2FA8"))
    f.legs(Mat("#F58FC0"), Mat("#6B2FA8", "leather"), Mat("#FFFFFF"), feet=((.42, 0, .35), (-.42, -.22, -.12)), toe=Mat("#FFFFFF"))
    sl = Mat("#F58FC0", "cloth", [L(lambda P: ((P[:, 2] * 3.2 + np.abs(((np.arctan2(P[:, 1], P[:, 0]) / (2 * PI) * 5) % 1) - .5) * 1.4) % 1 < .45).astype(float), "#FFFFFF")])
    f.arm(1, "hip", "fist", sl, Mat("#6B2FA8", "leather"), Mat("#FFFFFF"))
    f.arm(-1, "up", "open", sl, Mat("#6B2FA8", "leather"), Mat("#FFFFFF"))
    f.scarf(Mat("#8E4FD0", "cloth", [L(stripes(2, .42, .5), "#FFFFFF")]), side=1)
    f.head((0, .1, .12))
    f.full(Mat("#F58FC0", "paint", [L(zigzag(0, 2, .5, .24, .6, .15), "#FFFFFF"), L(lambda P: (P[:, 2] < -.42).astype(float), "#6B2FA8")]), visor("#4B1F72"), Mat("#8E4FD0", "paint"))
    bolt = Mat("#FFE14A", "paint")
    for sx in (-1, 1):
        with f.at(tr(sx * .92, .1, .62) @ ry(sx * .45) @ sc(sx, 1, 1)):
            f.bolt(bolt, .55, .12)
    return f


def boulon():
    f = P_("boulon", "#4B5670", "#FF9A2B")
    steel = Mat("#8792A8", "metal")
    f.torso(f.suit, 1.08, 1.05)
    f.wrap(2.28, 3.2, .09, Mat("#5D6A88", "paint"), 6)
    f.belt(Mat("#FF9A2B", "leather"), steel, 1.98, .2)
    f.number(1, Mat("#2A3144", "flat"), z=2.78, disc_col="#FF9A2B", r=.33)
    for sx in (-1, 1):
        for z in (2.42, 3.05):
            f.lathe([(.1, 0), (.1, .05), (.05, .08), (.002, .08)], steel, 6, tr(sx * .62, f.front_y(sx * .62, z, .08), z) @ rz(sx * .5) @ rx(PI / 2), False)
    f.collar(steel, .26, .5)
    f.legs(f.suit, Mat("#5D6A88", "paint"), Mat("#FF9A2B", "paint"), feet=((.58, 0, .25), (-.58, 0, -.25)), pads=Mat("#FF9A2B", "paint"), sole=GUN)
    f.jetpack(Mat("#5D6A88", "paint"), Mat("#FF9A2B", "paint", [L(band(2, .5, .66), "#2A3144")]))
    pad = Mat("#FF9A2B", "paint")
    f.arm(-1, "hip", "fist", f.suit, Mat("#5D6A88", "paint"), Mat("#FF9A2B", "paint"), (pad, steel, 1.12))
    f.arm(1, "up", "fist", f.suit, Mat("#5D6A88", "paint"), Mat("#FF9A2B", "paint"), (pad, steel, 1.12))
    f.head((-.04, 0, 0))
    f.full(Mat("#5D6A88", "paint", [L(lambda P: (P[:, 2] < -.4).astype(float), "#3B455E")]), visor("#FF8A1E"), steel, glow=1)
    n = 9  # engrenage au sommet
    out = []
    for i in range(n):
        for a, r in ((-.3, .44), (-.2, .6), (.2, .6), (.3, .44)):
            t = 2 * PI * (i + a) / n
            out.append((r * math.sin(t), r * math.cos(t)))
    f.plate(out, .2, pad, tr(0, .1, 1.18) @ rz(PI / 2) @ tr(0, .1, 0), .04)
    f.ring((0, 0, 1.18), .22, .09, steel, (1, 0, 0), 16, 8, M=tr(0, .1, 0))
    f.box((.34, .5, .26), steel, tr(0, .1, .95), .06)
    f.orbs([], steel)
    f.on("Orbit", (0, 0, 2.6))
    for a, z in ((.5, 2.3), (2.6, 3.5), (4.4, 2.0)):  # boulons en orbite
        with f.at(tr(1.75 * math.sin(a), -1.75 * math.cos(a) * .8, z) @ rx(a) @ ry(a)):
            f.lathe([(.2, -.09), (.2, .09), (.09, .09), (.09, -.09)], steel, 6, None, False)
    return f


def rita():
    f = P_("rita", "#F2F1EC", "#D9263A", skin=3)
    f.torso(f.suit.plus(L(both(absband(0, .0, .14)), "#D9263A"), L(both(lambda P: (P[:, 2] < 2.25).astype(float), checker(.17)), "#23242E")), .94, .95)
    f.belt(Mat("#D9263A", "leather"), GOLD)
    f.collar(Mat("#D9263A"), .22)
    f.neck()
    f.number(33, x=.34, z=2.95, size=.42, r=.22)
    f.legs(f.suit.plus(L(lambda P: (P[:, 0] > .7).astype(float), "#D9263A")), Mat("#D9263A", "leather"), Mat("#F2F1EC"), feet=((.42, 0, .3), (-.5, -.1, -.2)))
    sl = f.suit.plus(L(lambda P: (P[:, 0] > .7).astype(float), "#D9263A"))
    f.arm(-1, "high", "fist", sl, Mat("#23242E", "leather"), Mat("#D9263A"))
    f.held(-1, ry(-.12), sc(-1, 1, 1)).flag()
    f.arm(1, "hip", "fist", sl, Mat("#23242E", "leather"), Mat("#D9263A"))
    f.head((0, -.05, .1))
    f.face("#4A2C16", "#241712", "happy", "grin", lashes=True)
    hair = Mat("#33211C", "leather", [L(stripes(2, .15, .35, 0, .4), "#4C3128")])
    f.jet(Mat("#F2F1EC", "paint", [L(absband(0, 0, .16), "#D9263A"), L(lambda P: (P[:, 2] < -.28).astype(float), "#D9263A")]), None, (.95, .6, -.24), head_pt((.95, 1.0, .98), 0))
    f.goggles(Mat("#D9263A", "paint"), visor("#30384E"), .6, .27, .33, None, off=.03, tilt=.85)
    f.on("Tail", (.3, .75, 3.9))  # tresse
    q = [(.25, .72, 3.95), (.55, 1.0, 3.55), (.72, .98, 3.05), (.68, .85, 2.55), (.6, .85, 2.15)]
    for k, p in enumerate(q[:-1]):
        a, b = V(p), V(q[k + 1])
        for t in (.0, .5):
            c = a * (1 - t) + b * t
            f.ell(c + V((.05 * (-1) ** int(2 * t), 0, 0)), (.22 - .02 * k, .2 - .02 * k, .2), hair, 12, 7)
    f.ring(q[-1], .1, .05, Mat("#D9263A", "cloth"))
    f.lock([V(q[-1]), V(q[-1]) + V((-.02, .02, -.2)), V(q[-1]) + V((-.1, .05, -.45))], [.1, .15, .02], hair)
    return f


def baron():
    f = P_("baron", "#8E1F2C", "#FFC24A", skin=1)
    f.torso(Mat("#3A2028"), 1.05, 1.05)
    f.wrap(1.5, 3.25, .06, f.suit.plus(L(both(front, absband(0, .0, .2)), "#3A2028"), L(both(front, absband(0, .2, .26)), "#FFC24A")), 8, .06)
    for sx in (-1, 1):
        for z in (2.3, 2.6, 2.9):
            f.ell((sx * .33, f.front_y(.33, z, .08), z), .055, GOLD, 8, 6)
    f.belt(BLACK, GOLD, 2.02, .16, .09)
    fur = Mat("#F1E4CC", "cloth", [L(spots(.12, .55, 2.0), "#D6BF97")])
    for a in range(9):  # col de fourrure
        t = -2.2 + a * 4.4 / 8 + PI
        f.ell((.62 * math.sin(t), -.02 - .5 * math.cos(t), 3.36), (.25, .24, .2), fur, 12, 8)
    f.legs(Mat("#2B2329"), Mat("#2B2329", "leather"), GOLD, feet=((.5, 0, .35), (-.46, 0, -.1)))
    f.arm(1, "crossA", "fist", f.suit, Mat("#2B2329", "leather"), fur)
    f.arm(-1, "crossB", "fist", f.suit, Mat("#2B2329", "leather"), fur)
    f.on("Tail", (0, .5, 2.0))
    for sx in (-1, 1):  # queue de pie
        f.limb([(sx * .35, .5, 2.05), (sx * .42, .72, 1.4), (sx * .5, .85, .75)], [.24, .36, .2], f.suit.plus(L(lambda P: (P[:, 2] > 1.25).astype(float), "#FFC24A")), 10, 4, squash=.25)
    f.head((-.05, 0, -.2))
    f.face("#7A3A12", "#2A1712", "sly", "smirk")
    f.moustache(Mat("#2A1712", "leather"), .55, .34, .1)
    f.jet(Mat("#2F2027", "leather", [L(absband(0, 0, .05), "#FFC24A")]), GOLD, (.93, .6, -.24), head_pt((.94, .99, .98), 0))
    f.goggles(GOLD, Mat("#FF8A2A", "paint", [L(glint, "#FFFFFF")]), .58, .27, .34, Mat("#6B2A22", "leather"), off=.03, tilt=.8)
    f.on("Flame", (0, 0, 5.3))
    for (x, y, h, r, c) in ((0, .2, 1.25, .34, "#FF7A1E"), (.3, .3, .85, .24, "#FF5A1E"), (-.3, .25, .95, .26, "#FF5A1E"), (0, .62, .8, .26, "#FF5A1E")):
        f.lock([(x, y, 5.28), (x * 1.3, y - .02, 5.3 + h * .35), (x * 1.1 + .08, y + .16, 5.3 + h * .72), (x + .02, y + .36, 5.3 + h)], [r * .8, r, r * .55, .01], Mat(c, "glow"), 10)
    f.lock([(0, -.1, 5.2), (0, -.16, 5.55), (.05, -.02, 5.98)], [.17, .2, .01], Mat("#FFE07A", "glow"), 10)
    return f


def drift():
    f = P_("drift", "#22242F", "#3CFFC8")
    neon = Mat("#3CFFC8", "glow")
    f.torso(Mat("#22242F", "cloth", [L(carbon(.1), "#343848")]))
    f.wrap(2.35, 3.2, .06, Mat("#2C303F", "paint"), 6)
    f.belt(BLACK, None)
    pts = [(-.62, 3.05), (-.3, 2.75), (0, 2.55), (.3, 2.75), (.62, 3.05)]
    f.limb([(x, f.front_y(x, z, .075), z) for x, z in pts], .04, neon, 6, 3)
    f.limb([(x, f.front_y(x, z - .22, .075), z - .22) for x, z in pts[1:-1]], .035, neon, 6, 3)
    f.collar(Mat("#2C303F", "paint"), .26)
    f.legs(Mat("#22242F", "cloth", [L(carbon(.1), "#343848")]), Mat("#2C303F", "paint"), Mat("#3A4056", "metal"), feet=((.62, -.05, .5), (-.55, .1, -.15)), pads=Mat("#2C303F", "paint"))
    for x, y, a in ((.62, -.05, .5), (-.55, .1, -.15)):
        with f.at(tr(x, y, 0) @ rz(a)):
            f.limb([(-.37, .1, .16), (-.35, -.45, .16), (0, -.8, .16), (.35, -.45, .16), (.37, .1, .16)], .035, neon, 6, 3)
    for sx, p in ((1, "out"), (-1, "chest")):
        f.arm(sx, p, "open" if sx > 0 else "fist", Mat("#22242F"), Mat("#2C303F", "leather"), Mat("#3A4056", "metal"), Mat("#2C303F", "paint"))
        S = V((sx * .86, 0, 3.06))
        f.ring(S + V((sx * .13, 0, .03)), .47, .035, neon, (sx * .42, 0, 1), 20, 6)
    f.on("Body")
    for sx in (-1, 1):
        for k in range(2):
            f.exhaust(sx * (.32 + .3 * k), .62, 2.2, 3.85 - .35 * k, .13, STEEL, "#3CFFC8")
    f.box((1.2, .3, .7), Mat("#2C303F", "paint"), tr(0, .6, 2.5), .1)
    f.head((.03, .1, -.25))
    f.full(Mat("#262936", "paint", [L(lambda P: (P[:, 2] < -.4).astype(float), "#3A4056")]), Mat("#3CFFC8", "glow"), Mat("#3A4056", "metal"), open_=(1.12, .2, .06))
    f.ridge(Mat("#3A4056", "metal"), .16, .09)
    for sx in (-1, 1):
        f.limb([f.pt(direction(sx * .5, .62), .02), f.pt(direction(sx * 1.1, .5), .02), f.pt(direction(sx * 1.9, .55), .02)], .035, neon, 6, 4)
        f.limb([(sx * 1.02, .1, .1), (sx * 1.14, .2, .6), (sx * 1.2, .42, 1.25)], [.06, .045, .02], Mat("#3A4056", "metal"), 8, 3)
        f.ell((sx * 1.2, .43, 1.28), .07, neon, 8, 6)
    return f


def cuivre():
    f = P_("cuivre", "#C8702C", "#FFF0C8")
    cu = Mat("#D9823A", "metal")
    f.torso(Mat("#7A3A1C"))
    f.wrap(2.2, 3.22, .09, cu, 7)
    f.wrap(1.55, 2.12, .05, Mat("#A85A28", "metal", [L(stripes(2, .2, .14), "#5E2C14")]), 5)
    f.on("Body")
    y = lambda x, z: f.front_y(x, z, .1)
    f.plate([(a * .42, 2.72 + b * .42) for a, b in ((.18, 1.1), (-.42, .05), (-.08, .05), (-.24, -.95), (.46, .3), (.1, .3), (.46, 1.1))], .06, Mat("#FFE98A", "glow"), None, .015, fn=lambda v: (v.x, y(v.x, v.z) + v.y, v.z))
    f.belt(Mat("#7A3A1C", "leather"), GOLD, 2.02, .16, .1)
    f.collar(cu, .24, .52)
    f.legs(Mat("#7A3A1C"), cu, GOLD, feet=((.6, -.2, .25), (-.5, .2, -.4)), pads=cu, sole=GUN)
    for x, y0, a in ((.6, -.2, .25), (-.5, .2, -.4)):  # ailettes aux bottes
        sx = 1 if x > 0 else -1
        for k in range(3):
            f.on("Body")
            b = V((x + sx * .36, y0 + .15, .75 - .13 * k))
            f.limb([b, b + V((sx * .16, .25, .14 - .02 * k)), b + V((sx * .2, .58 - .1 * k, .32 - .1 * k))], [.07, .1, .015], Mat("#FFF0C8", "paint"), 6, 3, (0, 0, 1), .3)
    f.arm(1, "flex", "fist", Mat("#7A3A1C"), cu, GOLD, (cu, GOLD, 1.15, None, 2))
    f.arm(-1, "fwd", "point", Mat("#7A3A1C"), cu, GOLD, (cu, GOLD, 1.15, None, 2))
    f.cape(Mat("#B8281E").color, "#FFC24A", amp=.16, w1=1.35, y1=1.35, collar=cu)
    f.head((-.04, 0, -.1))
    f.full(Mat("#D9823A", "metal", [L(lambda P: (P[:, 2] < -.42).astype(float), "#9A4F20")]), Mat("#FFE98A", "glow"), GOLD, open_=(1.1, .22, .06))
    f.ridge(GOLD, .1, .16)
    for sx in (-1, 1):  # ailes du casque
        for k in range(5):
            b = V((sx * (.98 + .02 * k), .1 + .04 * k, .32 - .13 * k))
            ln = 1.15 - .17 * k
            d = V((sx * .42, .62, .78 - .2 * k)).normalized()
            f.limb([b, b + d * ln * .5 + V((sx * .08, 0, .02)), b + d * ln], [.1, .15, .015], Mat("#FFF0C8", "paint", [L(lambda P: (P[:, 2] > .65).astype(float), "#FFC24A")]), 7, 3, (0, 0, 1), .32)
        f.ell((sx * 1.0, .12, .05), (.12, .22, .22), GOLD, 12, 7)
    return f


def fantome():
    f = P_("fantome", "#DCE8FF", "#8FA4FF", skin="#E4EDFF")
    f.lift = .5
    ec = Mat("#E6EEFF", "cloth", [L(grad(2, 1.6, .2), "#8FA4FF")])
    # drap : pas de jambes, une traîne qui flotte
    f.sections()
    f.on("Body", (0, 0, 1.6))
    rows = []
    for i, (z, a, b, cx, cy) in enumerate(((.35, .1, .1, .5, .7), (.6, .28, .26, .34, .55), (.95, .5, .42, .14, .3), (1.4, .68, .55, 0, .1), (1.9, .72, .55, 0, 0), (2.5, .78, .52, 0, 0), (2.95, .86, .5, 0, 0), (3.2, .72, .45, 0, .02), (3.42, .42, .38, 0, .02))):
        rows.append((z, a, b, cx, cy, 2.2))
    f.loft(rows, Mat("#E6EEFF", "cloth", [L(lambda P: smooth(2.3, .3, P[:, 2]), "#7F95FF"), L(both(front, absband(0, .0, .05)), "#8FA4FF")]), 24, 3)
    for sx in (-1, 1):
        f.limb([(sx * .45, .05, 1.5), (sx * .72, .2, .95), (sx * .66, .5, .5), (sx * .85, .75, .3)], [.3, .25, .15, .02], Mat("#C9D6FF", "cloth", [L(lambda P: smooth(1.4, .2, P[:, 2]), "#7F95FF")]), 10, 4)
    f.belt(Mat("#5C6BC8", "leather"), Mat("#F4F8FF", "metal"), 2.0)
    f.number(0, Mat("#5C6BC8", "flat"), disc_col="#FFFFFF")
    for sx in (-1, 1):
        f.arm(sx, ((1.5, -.55, 3.35), (.6, .2, -.9), (0, 0, 1)), "open", Mat("#E6EEFF"), Mat("#F4F8FF"), Mat("#8FA4FF"))
    f.on("Body")
    f.ring((0, 0, 3.45), .55, .12, Mat("#B9C2D0", "metal"), seg=24)
    f.head((0, .08, 0))
    f.ell((0, 0, 0), (.72, .72, .74), f.skin.plus(L(lambda P: smooth(0, -.7, P[:, 2]), "#B4C4FF")), 22, 14)
    f.fpt = head_pt((.72, .72, .74), 0, 2.0, -.95)
    eye = Mat("#2E3A8C", "glow")
    for sx in (-1, 1):
        f.ell(f.fpt(direction(sx * .38, .08), .0), (.12, .07, .19), Mat("#27307A", "flat", [L(disc(sx * -.03, .07, .05), "#FFFFFF")]), 12, 8)
        f.ell(f.fpt(direction(sx * .68, -.14), -.01), (.1, .05, .06), Mat("#FFB3D6", "flat"), 10, 6)
    f.ell(f.fpt(direction(0, -.28), .0), (.1, .06, .13), Mat("#5C3A8C", "flat"), 10, 8)
    f.lock([(0, 0, .7), (.12, .02, .95), (-.06, .1, 1.05)], [.12, .09, .01], f.skin, 8)
    f.ell((0, 0, .02), (1.0, 1.0, 1.02), Mat("#CFE2FF", "glass", alpha=.72), 28, 16)
    f.ring((0, 0, -.74), .7, .1, Mat("#B9C2D0", "metal"))
    f.on("Float", (0, .05, 5.85))
    f.ring((0, .1, 5.85), .72, .08, Mat("#FFF3B0", "glow"), (0, .22, 1), 32, 8)
    f.orbs([(1.75, .1, 2.4), (-1.7, -.35, 3.9), (-.9, 1.5, 2.2)], Mat("#9FB4FF", "glow"), .17)
    return f


def sansvisage():
    f = P_("sansvisage", "#17171E", "#FF2A44")
    neon = Mat("#FF2A44", "glow")
    black = Mat("#20212B", "leather")
    f.torso(Mat("#17171E", "leather"), 1.02, 1.0)
    f.wrap(2.3, 3.2, .07, Mat("#23242F", "paint"), 6)
    f.belt(black, None, 1.98)
    f.limb([(-.5, f.front_y(-.5, 3.1, .08), 3.1), (0, f.front_y(0, 2.45, .08), 2.45), (.5, f.front_y(.5, 3.1, .08), 3.1)], .04, neon, 6, 1)
    f.text("13", .46, .04, neon, tr(0, 0, 2.95), lambda a, b: f.front_y(a, b + 2.95, .07))
    f.legs(Mat("#17171E", "leather"), Mat("#23242F", "paint"), Mat("#3A3C4C", "metal"), feet=((.55, 0, .3), (-.55, 0, -.3)), pads=Mat("#23242F", "paint"))
    dagger = Mat("#3A3C4C", "metal")
    for sx in (-1, 1):
        f.arm(sx, "out", "open", Mat("#17171E", "leather"), Mat("#23242F", "paint"), dagger, (Mat("#23242F", "paint"), dagger, 1.15, dagger), claws=dagger)
    f.cape("#111117", "#8E0F20", tatter=1.0, w0=.8, w1=1.5, y1=1.15, amp=.18, z1=.3)
    # capuche et masque lisse
    f.on("Body")
    f.head((.1, 0, 0))
    m = head_pt((.86, .92, .95), .08, 2.2)
    f.pt = m
    f.shell(m, oval(1.4, .95, -.1), Mat("#F1F1F5", "paint", [L(lambda P: smooth(-.2, -.95, P[:, 2]), "#9A9BAA")]), 6)
    f.patch(m, oval(1.42, .97, -.1), Mat("#F1F1F5", "paint", [L(lambda P: smooth(-.1, -.95, P[:, 2]) * .8, "#8E8FA2"), L(both(front, lambda P: (np.abs(P[:, 0] + .22 * np.sin(P[:, 2] * 7) * .35 + .28) < .022 + .0 * P[:, 2]).astype(float) * (P[:, 2] > -.1)), "#FF2A44")]), .0, .02, 7)
    hood = head_pt((1.06, 1.12, 1.12), 0, 2.15, -1.0, lambda v, d: v + V((0, .35 * max(0, d.y) * max(0, d.z), .18 * max(0, d.z) ** 3)))
    o = oval(.86, .82, -.08, 40, 2.1, fn=lambda a, e: (a * (1 - .35 * max(0, e)), e + .1 * max(0, e)))
    f.shell(hood, o, Mat("#17171E", "leather", [L(lambda P: smooth(.2, 1.3, P[:, 1]) * .5, "#8E0F20")]), 10, (0, 1, .5), .2)
    f.loop([hood(d, .02) for d in o], .06, neon, 8)
    for k, (a, h) in enumerate(((.95, .5), (1.4, .75), (1.9, .95), (2.45, .8), (2.95, .55))):  # pointes
        for sx in ((0,) if k % 2 == 0 else (-.38, .38)):
            d = V((sx, -math.cos(a), math.sin(a))).normalized()
            b = hood(d, -.05)
            with f.at(aim(b, d + V((0, .35, 0)))):
                f.lathe([(.17, 0), (.1, h * .45), (.004, h)], dagger, 7, None, False)
    return f


# ====================================================================== ŒUF D'ARGENT
def paul():
    f = P_("paul", "#4A4E5E", "#FFD028", skin=4)
    f.torso(Mat("#FFD028", "cloth"), 1.12, 1.12)
    f.wrap(1.45, 2.35, .05, f.suit, 5)
    f.belt(BLACK, STEEL)
    f.neck()
    f.legs(f.suit, Mat("#2A2C36", "leather"), Mat("#FFD028"), feet=((.58, 0, .3), (-.58, 0, -.3)), r=(.42, .38, .33))
    f.on("Body")
    with f.at(tr(0, .02, 2.62) @ ry(-.55) @ rx(PI / 2)):  # pneu en bandoulière
        f.tire(1.32, .42, None, wall="#FFD028")
    f.arm(1, "flex", "fist", Mat("#FFD028"), Mat("#2A2C36", "leather"), f.suit, r=(.35, .33, .26))
    f.arm(-1, "flex", "fist", Mat("#FFD028"), Mat("#2A2C36", "leather"), f.suit, r=(.35, .33, .26))
    f.head((-.04, .06, .1))
    f.face("#3A2416", "#1E1410", "happy", "grin")
    f.jet(Mat("#FFD028", "paint", [L(absband(0, 0, .12), "#2A2C36"), L(absband(0, .2, .25), "#2A2C36")]), None, (.95, .62, -.24), head_pt((.95, 1.0, .98), 0))
    f.plate([(-.62, 0), (.62, 0), (.5, .3), (-.5, .3)], .07, BLACK, tr(0, -.9, .44) @ rx(-1.05), .03)
    return f


def mia():
    f = P_("mia", "#8658DE", "#F2EEFF")
    f.torso(f.suit.plus(L(both(front, lambda P: (np.hypot(P[:, 0] / .42, (P[:, 2] - 2.45) / .75) < 1).astype(float)), "#F2EEFF")), .92, .95)
    f.belt(Mat("#F274BE", "leather"), STEEL)
    f.collar(Mat("#F274BE"), .24)
    f.ell((0, f.front_y(0, 3.22, .1), 3.24), (.13, .1, .13), GOLD, 12, 8)
    f.legs(f.suit, Mat("#F2EEFF", "leather"), Mat("#F274BE"), feet=((.4, 0, -.25), (-.46, 0, .1)), toe=Mat("#F274BE"))
    f.arm(1, ((1.0, -.55, 3.7), (1, .2, -.3), (-1, 0, 0)), "fist", f.suit, Mat("#F2EEFF", "leather"), Mat("#F274BE"))
    f.arm(-1, "hip", "fist", f.suit, Mat("#F2EEFF", "leather"), Mat("#F274BE"))
    f.on("Tail", (0, .45, 1.9))
    f.limb([(0, .4, 1.85), (.25, .95, 1.5), (.85, 1.25, 1.75), (1.2, 1.15, 2.4), (1.05, 1.05, 2.95)], [.13, .15, .15, .15, .13], f.suit.plus(L(stripes(2, .7, .35), "#F274BE")), 10, 4, round_end=True)
    f.head((0, .12, .1))
    f.full(Mat("#8658DE", "paint", [L(absband(0, 0, .1), "#F2EEFF"), L(lambda P: ((P[:, 2] < -.35) & (P[:, 1] < -.2)).astype(float), "#F2EEFF")]), visor("#EF5CB0"), Mat("#F274BE", "paint"), vent=False)
    for sx in (-1, 1):  # oreilles de chat
        with f.at(tr(sx * .56, .0, .72) @ ry(sx * .38) @ rz(-sx * .25)):
            f.loft([(0, .36, .2, 0, 0, 2.4), (.3, .27, .15, 0, .01, 2.3), (.58, .13, .08, 0, .02, 2.1), (.76, .015, .01, 0, .03, 2)], Mat("#8658DE", "paint"), 16, 2)
            f.loft([(.04, .24, .1, 0, -.13, 2.4), (.28, .17, .08, 0, -.1, 2.3), (.52, .02, .02, 0, -.03, 2)], Mat("#F274BE", "cloth"), 12, 2)
        for k in (-1, 1):  # moustaches
            a = f.pt(direction(sx * .62, -.42 + k * .06), .01)
            f.limb([a, a + V((sx * .28, -.12, .04 * k + .02)), a + V((sx * .55, -.06, .12 * k))], [.03, .025, .006], Mat("#F2EEFF", "paint"), 6, 2)
    f.ell(f.pt(direction(0, -.4), .02), (.09, .06, .065), Mat("#F274BE", "paint"), 10, 6)
    return f


def hugo():
    f = P_("hugo", "#2A7A64", "#F6F6F0", skin=0)
    f.torso(Mat("#F6F6F0", "cloth", [L(stripes(2, .26, .5), "#2A7A64")]), 1.02)
    f.wrap(1.45, 2.65, .05, f.suit.plus(L(spots(.3, .38, 5.0), "#1C4F43")), 6)
    for sx in (-1, 1):
        f.limb([(sx * .4, f.front_y(.4, 2.6, .06), 2.58), (sx * .44, f.front_y(.44, 3.05, .05), 3.05), (sx * .42, 0, 3.4), (sx * .4, .45, 3.0), (sx * .3, .52, 2.5)], .08, f.suit, 8, 4, squash=.5)
        f.ell((sx * .4, f.front_y(.4, 2.55, .1), 2.55), (.075, .05, .075), GOLD, 10, 6)
    f.belt(Mat("#6B4630", "leather"), GOLD, 1.95)
    f.legs(f.suit.plus(L(spots(.3, .4, 2.0), "#1C4F43")), Mat("#5A3B28", "leather"), Mat("#F6F6F0"))
    f.neck()
    f.on("Body")
    f.ring((0, -.02, 3.42), .47, .13, Mat("#E2483C", "cloth", [L(spots(.16, .5, 1.0), "#FFFFFF")]), (0, .1, 1), 20, 8)
    f.arm(1, "hold", "fist", Mat("#F6F6F0", "cloth", [L(stripes(2, .26, .5), "#2A7A64")]), Mat("#5A3B28", "leather"), Mat("#F6F6F0"))
    f.held(1, rz(-.5), tr(0, 0, -.15))  # burette d'huile
    oil = Mat("#FFB52E", "metal")
    f.lathe([(.32, -.1), (.4, -.06), (.4, .1), (.2, .52), (.09, .66), (.09, .78), (.13, .8), (.06, .86), (.035, 1.35), (.03, 1.36)], oil, 18, rz(0))
    f.limb([(0, -.02, 1.3), (0, -.12, 1.5), (0, -.32, 1.56)], [.035, .032, .028], oil, 8, 3)
    f.lathe([(.002, .12), (.05, .08), (.075, .0), (.05, -.06), (.002, -.08)], Mat("#33261C", "gem"), 10, tr(0, -.36, 1.38))
    f.arm(-1, ((.98, -.35, 3.95), (1, .3, -.2), (-1, 0, 0)), "point", Mat("#F6F6F0", "cloth", [L(stripes(2, .26, .5), "#2A7A64")]), Mat("#5A3B28", "leather"), Mat("#F6F6F0"))
    f.head((0, .1, -.1))
    f.face("#2A7A64", "#6B4326", "happy", "smile")
    f.beard(Mat("#8A5630", "leather", [L(stripes(0, .12, .35), "#744523")]), .16, .92)
    f.moustache(Mat("#8A5630", "leather"), .4, .06, .11, -.27)
    cap = Mat("#2A7A64", "leather", [L(lambda P: (np.abs((np.arctan2(P[:, 0], P[:, 1]) / (2 * PI) * 8) % 1 - .5) < .035).astype(float), "#1C4F43")])
    f.jet(cap, None, (1.35, .62, -.42), head_pt((.93, .97, 1.0), 0, base=-.25), rim=Mat("#1C4F43", "leather"), back=(0, 1, .9))
    f.plate([(-.6, 0), (.6, 0), (.48, .34), (.2, .46), (-.2, .46), (-.48, .34)], .08, Mat("#1C4F43", "leather"), tr(0, -.86, .32) @ rx(-1.25), .03)
    f.ell((0, 0, 1.0), .08, GOLD, 8, 6)
    return f


def sacha():
    f = P_("sacha", "#FF7A1E", "#F7F7FA")
    refl = lambda P: both(absband(0, .34, .48))(P)
    f.torso(Mat("#2C2F3D"))
    f.wrap(1.75, 3.2, .06, Mat("#FF7A1E", "cloth", [L(absband(0, .34, .5), "#F4F7C0"), L(band(2, 2.05, 2.22), "#F4F7C0"), L(both(front, absband(0, 0, .03)), "#2C2F3D")]), 7)
    f.belt(BLACK, STEEL, 1.72)
    f.collar(Mat("#2C2F3D"), .24)
    f.legs(Mat("#2C2F3D", "cloth", [L(band(2, 1.05, 1.2), "#F4F7C0")]), Mat("#FF7A1E", "leather"), Mat("#F7F7FA"), feet=((.3, -.35, .1), (-.5, .25, -.5)), toe=Mat("#F7F7FA"))
    sl = Mat("#2C2F3D", "cloth", [L(band(2, .35, .52), "#F4F7C0")])
    f.arm(1, "out", "open", sl, Mat("#FF7A1E", "leather"), Mat("#F7F7FA"), thumb=(0, -1, .3))
    f.arm(-1, ((1.3, -.3, 3.5), (.6, .4, -1), (0, -.5, 1)), "open", sl, Mat("#FF7A1E", "leather"), Mat("#F7F7FA"))
    f.head((.02, -.12, -.1))
    f.full(Mat("#2C2F3D", "paint", [L(lambda P: (P[:, 2] < -.38).astype(float), "#FF7A1E")]), visor("#FFC62E"), Mat("#FF7A1E", "paint"))
    with f.at(tr(0, .06, .84) @ rx(-.08)):  # cône de chantier
        f.box((1.35, 1.35, .13), Mat("#FF7A1E", "paint"), tr(0, 0, .03), .05)
        f.lathe([(.48, .08), (.47, .14), (.12, 1.32), (.08, 1.36), (.002, 1.36)], Mat("#FF7A1E", "paint", [L(band(2, .42, .66), "#F7F7FA"), L(band(2, .88, 1.05), "#F7F7FA")]), 22)
    return f


def jade():
    f = P_("jade", "#20B2A4", "#FFFFFF", skin=2)
    f.torso(f.suit.plus(L(both(lambda P: (P[:, 0] > .06).astype(float)), "#FFFFFF"), L(band(0, 0, .06), "#FF5C7A")), .92, .95)
    f.belt(Mat("#FF5C7A", "leather"), STEEL)
    f.collar(Mat("#FF5C7A"), .2)
    f.neck()
    f.legs(f.suit.plus(L(lambda P: (P[:, 0] > 0.05).astype(float), "#FFFFFF")), Mat("#FF5C7A", "leather"), Mat("#FFFFFF"), feet=((.45, -.1, .2), (-.42, .05, -.25)))
    f.arm(1, "hip", "fist", Mat("#FFFFFF"), Mat("#FF5C7A", "leather"), f.suit)
    f.arm(-1, "low", "fist", f.suit, Mat("#FF5C7A", "leather"), Mat("#FFFFFF"))
    f.held(-1, rz(.6), tr(-.1, -.25, -.62))  # jante
    f.tire(.68, .32, Mat("#E8EEF6", "metal"), 5, wall="#FF5C7A")
    f.head((0, .08, -.12))
    f.face("#1F8F84", "#2B1B18", "happy", "smile", lashes=True)
    f.jet(Mat("#FFFFFF", "paint", [L(absband(0, .3, .4), "#FF5C7A"), L(absband(0, 0, .3), "#20B2A4")]), None, (.95, .62, -.24), head_pt((.95, 1.0, .98), 0))
    f.goggles(Mat("#FF5C7A", "paint"), Mat("#7FF0E4", "paint", [L(glint, "#FFFFFF")]), .6, .25, .32, None, off=.03, tilt=.85)
    for sx in (-1, 1):  # oreilles de lapin
        bend = .55 if sx > 0 else .0
        p = [(sx * .34, .12, .85), (sx * .48, .16, 1.3), (sx * (.58 + bend * .3), .14, 1.75 - bend * .1), (sx * (.62 + bend * .95), .02 - bend * .3, 2.15 - bend * .85)]
        f.limb(p, [.15, .24, .24, .08], Mat("#FFFFFF", "paint"), 12, 4, (1, 0, 0), .5, round_end=True)
        q = [V(a) + V((0, -.1, 0)) for a in p]
        f.limb([q[0] * .6 + q[1] * .4, q[1], q[2], q[2] * .35 + q[3] * .65], [.05, .13, .13, .04], Mat("#FF9DB0", "cloth"), 10, 4, (1, 0, 0), .45)
    f.on("Body")
    f.ell((0, .58, 1.85), .22, Mat("#FFFFFF", "cloth"), 12, 8)
    return f


def nico():
    f = P_("nico", "#26327A", "#FFE97A")
    sky = [L(grad(2, 3.3, 1.2), "#4A3FA0"), L(spots(.34, .2, 1.5), "#FFF3B8")]
    f.torso(Mat("#26327A", "cloth", sky))
    f.belt(Mat("#151A44", "leather"), GOLD)
    f.collar(Mat("#FFE97A"), .22)
    f.legs(Mat("#26327A", "cloth", [L(spots(.34, .2, 4.0), "#FFF3B8")]), Mat("#151A44", "leather"), Mat("#FFE97A"))
    f.arm(1, "hip", "fist", Mat("#26327A"), Mat("#151A44", "leather"), Mat("#FFE97A"))
    f.arm(-1, ((1.0, -.75, 3.35), (.8, .2, -.8), (0, 0, 1)), "open", Mat("#26327A"), Mat("#151A44", "leather"), Mat("#FFE97A"))
    c = f.grips[-1] + V((-.05, -.05, .75))
    f.on("Orbit", c)
    n, R, out = 14, .42, []
    for i in range(n + 1):
        a = .55 + (2 * PI - 1.1) * i / n
        out.append((R * math.cos(a), R * math.sin(a)))
    for i in range(n - 1, 0, -1):
        a = .9 + (2 * PI - 1.8) * i / n
        out.append((.15 + .32 * math.cos(a), .32 * math.sin(a)))
    f.plate(out, .16, Mat("#FFE97A", "glow"), tr(c) @ rz(.35) @ ry(.3), .03)
    for dx, dz, r in ((.62, .3, .13), (-.55, .42, .09), (.5, -.35, .08)):
        f.star(Mat("#FFF6CF", "glow"), r, .05, 4, .35, tr(c + V((dx, -.02, dz))))
    f.cape("#1B2260", "#6A55C8", layers=[L(lambda P: spots(.14, .3, 2.0)(P) * (P[:, 1] > .5), "#FFF3B8")], w1=1.15, y1=.85, z1=.75)
    f.head((.03, .07, .15))
    f.full(Mat("#26327A", "paint", [L(grad(2, .9, -.6), "#5A48B8"), L(spots(.3, .22, 3.0), "#FFF3B8")]), visor("#FFD84A"), GOLD)
    f.lock([(0, .1, .95), (.0, .3, 1.35), (.05, .75, 1.45), (.1, 1.15, 1.05)], [.42, .3, .2, .06], Mat("#26327A", "cloth", [L(spots(.3, .22, 6.0), "#FFF3B8")]), 14)  # bonnet de nuit
    f.ell((.1, 1.2, .95), .17, Mat("#FFE97A", "cloth"), 12, 8)
    f.ring((0, .12, .93), .5, .1, Mat("#FFE97A", "cloth"), (0, .12, 1), 22, 8)
    return f


def chrono():
    f = P_("chrono", "#2A2C36", "#E6E8F0")
    shirt = Mat("#F4F5FA", "cloth")
    jk = Mat("#2A2C36", "cloth", [L(stripes(0, .11, .12), "#3C3F4E")])
    f.torso(shirt)
    open_ = lambda P: ((P[:, 1] < 0) & (np.abs(P[:, 0]) < (P[:, 2] - 2.15) * .34)).astype(float)
    f.wrap(1.45, 3.2, .05, jk.plus(L(open_, "#F4F5FA"), L(lambda P: ((P[:, 1] < 0) & (np.abs(np.abs(P[:, 0]) - (P[:, 2] - 2.15) * .34 - .05) < .05) & (P[:, 2] > 2.15)).astype(float), "#14151C")), 9)
    f.badge([(-.07, .5), (.07, .5), (.11, -.42), (0, -.6), (-.11, -.42)], Mat("#D82A3C", "cloth"), 0, 2.72, .1)
    f.box((.17, .11, .15), Mat("#D82A3C", "cloth"), tr(0, f.front_y(0, 3.25, .06), 3.25), .04)
    f.ell((.2, f.front_y(.2, 2.0, .06), 1.98), .05, STEEL, 8, 6)
    f.badge([(-.12, .05), (.12, .05), (.1, -.05), (-.1, -.05)], Mat("#D82A3C", "cloth"), .52, 2.78, .1)
    f.collar(shirt, .18, .44)
    f.legs(jk, Mat("#17181F", "leather"), Mat("#2A2C36"), feet=((.36, -.1, .15), (-.5, .1, -.3)), sole=Mat("#0E0F14", "rubber"))
    gl = Mat("#F4F5FA", "leather")
    f.arm(-1, ((.75, -.95, 3.05), (.8, .3, -.8), (0, 0, 1)), "fist", jk, gl, shirt)
    f.held(-1, tr(0, -.05, .55), rz(-.12))  # chronomètre
    f.lathe([(.4, -.1), (.46, -.05), (.46, .06), (.4, .1), (.002, .1)], STEEL, 24, rx(PI / 2))
    f.lathe([(.37, .0), (.37, .02), (.002, .02)], Mat("#FFFFFF", "flat", [L(lambda P: ((np.abs((np.arctan2(P[:, 0], P[:, 1]) / (2 * PI) * 12 + .5) % 1 - .5) < .09) & (np.hypot(P[:, 0], P[:, 1]) > .27)).astype(float), "#23242E")]), 24, tr(0, -.1, 0) @ rx(PI / 2))
    f.box((.045, .03, .3), Mat("#D82A3C", "paint"), tr(0, -.14, 0) @ ry(.7) @ tr(0, 0, .12), .01)
    f.ell((0, -.14, 0), .045, Mat("#D82A3C", "paint"), 8, 6)
    f.lathe([(.07, .44), (.07, .54), (.12, .55), (.12, .64), (.002, .65)], STEEL, 12)
    f.arm(1, "hip", "fist", jk, gl, shirt)
    f.head((0, 0, .1))
    f.full(Mat("#23252F", "paint", [L(absband(0, 0, .05), "#E6E8F0")]), visor("#C8202F"), STEEL, open_=(1.12, .28, .05))
    hat = Mat("#23252F", "cloth")
    f.ring((0, .02, .62), 1.02, .07, hat, (0, .1, 1), 28, 8, (1, 1.05))
    f.lathe([(1.02, 0), (1.02, .05), (.68, .1), (.68, .16)], hat, 26, tr(0, .02, .58) @ rx(-.1))
    f.lathe([(.7, .05), (.71, .24), (.66, .26), (.6, .58), (.5, .66), (.2, .6), (.002, .56)], hat.plus(L(band(2, .0, .24), "#D82A3C")), 24, tr(0, .02, .6) @ rx(-.1))
    return f


def vipere():
    f = P_("vipere", "#4FB53A", "#FFE24A")
    sk = Mat("#4FB53A", "leather", [L(scales(.2), "#2C7A2A")])
    belly = both(front, absband(0, 0, .36))
    f.torso(sk.plus(L(belly, "#F3E08A"), L(both(belly, stripes(2, .16, .14)), "#C8A848")), .96)
    f.belt(Mat("#2A3A22", "leather"), Mat("#FFE24A", "metal"))
    f.legs(sk, Mat("#2A3A22", "leather"), Mat("#FFE24A"), feet=((.58, 0, .4), (-.58, 0, -.4)))
    cl = Mat("#FFF3C8", "paint")
    f.arm(1, ((1.35, -.75, 3.3), (.6, .3, -.9), (-.2, 0, 1)), "open", sk, Mat("#2A3A22", "leather"), Mat("#FFE24A"), claws=cl)
    f.arm(-1, "out", "open", sk, Mat("#2A3A22", "leather"), Mat("#FFE24A"), claws=cl)
    f.on("Tail", (0, .5, 1.75))
    f.limb([(0, .35, 1.75), (-.1, .95, 1.0), (-.7, 1.35, .45), (-1.4, .95, .35), (-1.75, .3, .6), (-1.65, .0, 1.15)], [.36, .34, .28, .22, .15, .03], Mat("#4FB53A", "leather", [L(lambda P: ((P[:, 2] * 2.6) % 1 < .4).astype(float) * (P[:, 0] > -.3), "#2C7A2A"), L(lambda P: (P[:, 0] < -.55).astype(float), "#F3E08A")]), 14, 5, (0, 0, 1))
    f.head((.02, 0, 0))
    f.full(Mat("#4FB53A", "paint", [L(scales(.22), "#2C7A2A"), L(lambda P: ((P[:, 2] < -.35) & (P[:, 1] < 0)).astype(float), "#F3E08A")]), visor("#FFD21E"), Mat("#FFE24A", "paint"), open_=(1.1, .3, .06), vent=False)
    for sx in (-1, 1):  # crocs et pupilles
        a = f.pt(direction(sx * .3, -.36), .05)
        f.lock([a, a + V((sx * .01, -.05, -.18)), a + V((sx * .0, .03, -.42))], [.09, .07, .006], Mat("#FFFFFF", "paint"), 8)
        f.ell(f.pt(direction(sx * .34, .06), .055), (.045, .03, .2), Mat("#16301A", "flat"), 8, 8)
    f.limb([f.pt(direction(0, -.5), .0), f.pt(direction(0, -.52), .32), f.pt(direction(0, -.6), .5) + V((.1, 0, -.02))], [.045, .04, .008], Mat("#E8324A", "leather"), 6, 3)
    f.limb([f.pt(direction(0, -.52), .3), f.pt(direction(0, -.6), .5) + V((-.12, 0, -.02))], [.035, .006], Mat("#E8324A", "leather"), 6, 1)
    out = [(0, 1.45), (.55, 1.35), (1.1, .95), (1.42, .3), (1.35, -.35), (1.0, -.95), (.55, -1.3)]  # coiffe de cobra
    out = out + [(-x, z) for x, z in out[:0:-1]]
    hood = lambda v: (v.x, v.y + .5 - .42 * abs(v.x / 1.4) ** 2 - (.35 * max(0, v.z / 1.45) ** 2), v.z)
    f.plate(out[::-1], .16, Mat("#4FB53A", "leather", [L(lambda P: (P[:, 1] < .5 - .42 * np.abs(P[:, 0] / 1.4) ** 2 - .35 * np.maximum(0, P[:, 2] / 1.45) ** 2 - .06).astype(float) * (np.hypot(P[:, 0] / 1.12, (P[:, 2] - .1) / 1.2) < 1), "#F3E08A"),
                                                            L(lambda P: ((np.hypot(P[:, 0] / 1.12, (P[:, 2] - .1) / 1.2) < 1) & ((P[:, 2] * 3.4) % 1 < .2)).astype(float), "#C8A848")]), tr(0, .2, 0), .05, hood, cuts=3)
    return f


def comete():
    f = P_("comete", "#2F49B8", "#7FE0FF", skin=1)
    f.torso(f.suit.plus(L(lambda P: ((P[:, 2] + P[:, 0] * .8 > 2.55) & (P[:, 2] + P[:, 0] * .8 < 2.85)).astype(float), "#7FE0FF"), L(spots(.3, .18, 2.0), "#E8FBFF")), .96)
    f.belt(Mat("#E8FBFF", "leather"), Mat("#7FE0FF", "metal"))
    f.star(Mat("#FFF3A8", "glow"), .3, .08, 5, .45, tr(.02, f.front_y(0, 2.78, .06), 2.78))
    f.legs(f.suit, Mat("#E8FBFF", "leather"), Mat("#7FE0FF"), feet=((.42, -.4, .1), (-.4, .35, -.2)), lift=(.55, .12), sole=Mat("#2F49B8", "rubber"))
    f.arm(1, "up", "fist", f.suit, Mat("#E8FBFF", "leather"), Mat("#7FE0FF"), (Mat("#E8FBFF", "paint"), Mat("#7FE0FF", "metal")))
    f.arm(-1, "side", "fist", f.suit, Mat("#E8FBFF", "leather"), Mat("#7FE0FF"), (Mat("#E8FBFF", "paint"), Mat("#7FE0FF", "metal")))
    f.on("Body")
    f.ring((0, 0, 3.45), .56, .12, STEEL, seg=24)
    f.neck()
    f.on("Tail", (0, .5, 2.8))  # traînée de comète
    for k, (x, z, ln, r, c) in enumerate(((0, 3.0, 2.6, .5, "#4FC8FF"), (.42, 2.5, 2.0, .32, "#8FEBFF"), (-.42, 2.5, 1.9, .32, "#8FEBFF"), (0, 2.1, 1.5, .3, "#4F8CFF"))):
        f.lock([(x * .6, .42, z), (x, .9, z - .1), (x * 1.4, .7 + ln * .55, z + .1 + .12 * k), (x * 1.8, .7 + ln, z + .55 + .1 * k)], [r * .7, r, r * .6, .01], Mat(c, "glow"), 10, .8)
    f.on("Orbit", (0, 1.6, 3.2))
    for p, r in (((.9, 1.9, 3.7), .16), ((-.8, 2.2, 2.7), .13), ((.3, 2.7, 4.1), .1)):
        f.star(Mat("#FFF3A8", "glow"), r, .06, 4, .35, tr(p))
    f.head((-.05, .05, 0))
    f.face("#2F6FE0", "#5A3A22", "happy", "grin", r=(.74, .74, .78))
    hair = Mat("#7FE0FF", "leather", [L(grad(2, .3, 1.0), "#E8FBFF")])
    f.hair(hair, (1.0, 1.05, -.6), -.4, (.8, .82, .84))
    for a, h in ((-.5, .3), (-.1, .42), (.3, .36), (.7, .25)):
        f.lock([direction(a, 1.0) * .78, direction(a + .1, 1.1) * (.95 + h * .3), direction(a + .3, 1.0) * (1.0 + h * .2) + V((0, .25, .05))], [.2, .17, .01], hair, 8)
    f.ell((0, 0, .04), (1.02, 1.02, 1.04), Mat("#BFEFFF", "glass", alpha=.76), 28, 16)
    f.ring((0, 0, -.72), .74, .1, Mat("#E8FBFF", "metal"))
    return f


def ninja():
    f = P_("ninja", "#23232E", "#FF3CC8")
    neon = Mat("#FF3CC8", "glow")
    dk = Mat("#2C2D3B", "paint")
    f.torso(Mat("#23232E"), .95)
    f.wrap(2.35, 3.2, .05, dk, 6)
    f.limb([(-.6, f.front_y(-.6, 3.15, .06), 3.15), (0, f.front_y(0, 2.7, .07), 2.7), (.55, f.front_y(.55, 2.3, .05), 2.3)], .045, neon, 6, 3)
    f.belt(Mat("#B01E88", "cloth"), None, 1.98, .24)
    f.on("Tail", (-.4, .35, 2.0))
    for dx, ln in ((-.15, 1.25), (.12, .95)):
        f.limb([(-.35, .42, 2.0), (-.5 + dx, .72, 1.6), (-.62 + dx * 2, .9, 2.0 - ln)], [.1, .15, .13], Mat("#B01E88", "cloth"), 8, 4, squash=.3)
    f.legs(Mat("#23232E", "cloth", [L(lambda P: ((P[:, 2] < 1.15) & (((P[:, 2] + P[:, 0] * .3) * 6) % 1 < .16)).astype(float), "#4A4B5E")]), Mat("#23232E", "leather"), dk, feet=((.75, -.3, .55), (-.6, .3, -.3)), pads=dk)
    w = Mat("#23232E", "cloth", [L(lambda P: ((P[:, 2] * 5) % 1 < .16).astype(float), "#4A4B5E")])
    f.arm(-1, ((1.0, -.8, 3.1), (.8, .2, -.7), (0, 0, 1)), "fist", w, Mat("#23232E", "leather"), dk, (dk, None, 1.05, None, 2))
    f.held(-1, rz(.2), ry(.55), rx(-.15)).blade(Mat("#FF3CC8", "glow"), 2.3, .17, dk, Mat("#23232E", "leather", [L(stripes(2, .12, .4), "#FF3CC8")]), .28)
    f.arm(1, "low", "fist", w, Mat("#23232E", "leather"), dk, (dk, None, 1.05, None, 2))
    f.held(1, rz(.1), ry(2.2), rx(.2)).blade(Mat("#FF3CC8", "glow"), 2.0, .16, dk, Mat("#23232E", "leather", [L(stripes(2, .12, .4), "#FF3CC8")]), .25)
    f.head((.06, .05, .18))
    pt = head_pt((.96, 1.0, .98), .06, 2.2)
    f.full(Mat("#23232E", "cloth", [L(lambda P: ((P[:, 2] < -.18) & (P[:, 1] < -.1)).astype(float), "#33344A")]), Mat("#14141C", "flat"), dk, open_=(1.0, .2, .1), pt=pt, vent=False, disc=False)
    for sx in (-1, 1):  # yeux néon
        f.patch(pt, [direction(sx * a, e) for a, e in ((.16, .06), (.3, .0), (.62, .1), (.7, .24), (.4, .16))], neon, .03, .015, 2, .03)
    f.strap(Mat("#B01E88", "cloth"), .46, pt, .13, .4, 0)
    f.plate([(-.3, -.11), (.3, -.11), (.3, .11), (-.3, .11)], .06, STEEL, tr(pt(direction(0, .46), .03) + V((0, .02, 0))) @ rx(-.42), .02)
    for dx, ln in ((.28, 1.25), (-.1, .95)):
        f.limb([(0, 1.0, .42), (dx, 1.3, .5), (dx * 1.8, 1.0 + ln * .7, .35), (dx * 2.6, 1.0 + ln, .6)], [.1, .15, .16, .13], Mat("#B01E88", "cloth"), 8, 4, squash=.25)
    return f


def chevalier():
    f = P_("chevalier", "#C6D0DE", "#2F6AE0")
    pl = Mat("#CBD5E3", "metal")
    tr_ = GOLD
    f.torso(Mat("#4A5468", "leather", [L(checker(.09), "#6B778F")]), 1.04, 1.04)
    f.wrap(2.2, 3.22, .1, pl, 7)
    cross = Mat("#2F6AE0", "paint")
    f.badge([(-.09, .42), (.09, .42), (.09, .12), (.34, .12), (.34, -.06), (.09, -.06), (.09, -.42), (-.09, -.42), (-.09, -.06), (-.34, -.06), (-.34, .12), (-.09, .12)], cross, 0, 2.74, .17, .95)
    f.belt(Mat("#6B4630", "leather"), GOLD, 2.05, .17, .11)
    for k in range(7):  # jupe de plates
        a = -1.8 + k * .6
        with f.at(tr(.74 * math.sin(a), -.56 * math.cos(a), 1.98) @ rz(a) @ rx(-.2)):
            f.plate([(-.22, 0), (.22, 0), (.25, -.42), (0, -.58), (-.25, -.42)], .08, pl if k % 2 == 0 else cross, tr(0, .04, 0), .025)
    f.collar(pl, .24, .52)
    f.legs(Mat("#4A5468", "leather"), pl, GOLD, feet=((.58, 0, .3), (-.58, 0, -.3)), pads=pl, sole=GUN)
    f.cape("#2F6AE0", "#8FB4FF", w0=.7, w1=1.15, y1=.95, z1=.6, layers=[L(lambda P: (P[:, 2] < .07).astype(float), "#FFC63C")])
    f.arm(1, ((1.0, -.75, 2.6), (.8, .5, -.5), (0, 0, 1)), "fist", Mat("#4A5468", "leather"), pl, GOLD, (pl, GOLD, 1.18, None, 2))
    f.held(1, tr(.1, -.22, .0), rz(.3))  # écu
    out = [(-.62, .75), (-.3, .84), (0, .8), (.3, .84), (.62, .75), (.64, .1), (.42, -.5), (0, -.95), (-.42, -.5), (-.64, .1)]
    cv = lambda v: (v.x, v.y + .22 * (v.x / .64) ** 2, v.z)
    f.plate([(x * 1.1, z * 1.1) for x, z in out], .1, GOLD, tr(0, .05, 0), .04, cv, cuts=1)
    f.plate([(x * .95, z * .95) for x, z in out], .08, Mat("#2F6AE0", "paint", [L(lambda P: ((P[:, 0] > 0) == (P[:, 2] > 0)).astype(float), "#EDF2FA")]), tr(0, -.03, 0), .03, cv, cuts=1)
    f.ell((0, -.12, 0), (.17, .1, .17), GOLD, 14, 8)
    f.arm(-1, ((1.15, -.6, 2.35), (.8, .5, -.2), (0, -.3, 1)), "fist", Mat("#4A5468", "leather"), pl, GOLD, (pl, GOLD, 1.18, None, 2))
    f.held(-1, ry(-.28), rx(.2)).blade(STEEL, 2.5, .26, GOLD, Mat("#2F6AE0", "leather"), 0)
    f.head((0, 0, 0))
    f.full(pl, Mat("#1C2436", "flat", [L(both(absband(0, 0, 2)), "#1C2436")]), GOLD, open_=(.98, .12, .12), chin=.28, vent=False)
    f.ridge(GOLD, .07, .1, .35, 2.9)
    for sx in (-1, 1):  # ouïes et arête du heaume
        for r in range(3):
            for c in range(3):
                f.ell(f.pt(direction(sx * (.2 + .16 * c), -.2 - .15 * r), .0), .042, Mat("#1C2436", "flat"), 8, 5)
    f.limb([f.pt(direction(0, .35), .02), f.pt(direction(0, .0), .06), f.pt(direction(0, -.35), .05), f.pt(direction(0, -.62), .02)], .05, GOLD, 8, 4)
    f.on("Tail", (0, .2, 5.4))  # plumet
    for k, (dx, h) in enumerate(((0, 1.35), (.12, 1.1), (-.12, 1.1), (0, .85))):
        y0 = .1 + .12 * k
        f.limb([(dx * .3, y0, 5.42), (dx, y0 + .1, 5.42 + h * .6), (dx * 1.6, y0 + .55, 5.42 + h * .85), (dx * 2.0, y0 + 1.15, 5.42 + h * .45), (dx * 2.0, y0 + 1.4, 5.42 + h * .02)], [.1, .24, .28, .2, .02], Mat("#2F6AE0", "cloth", [L(grad(2, .5, 1.9), "#8FC0FF")]), 10, 4, (1, 0, 0), .7)
    return f


def glaces():
    f = P_("glaces", "#BFE8FF", "#FFFFFF", skin="#EAF4FF")
    ice = Mat("#A8E2FF", "gem", [L(cracks(2.6, .07), "#FFFFFF")])
    gown = Mat("#8CCBF5", "cloth", [L(grad(2, 1.9, .1), "#E9F8FF"), L(spots(.22, .22, 2.0), "#FFFFFF")])
    f.sections(None, .84, .88)
    f.w = .84
    f.on("Body", (0, 0, 1.6))
    f.loft(f.secs[::2], Mat("#8CCBF5", "cloth", [L(both(front, absband(0, 0, .16)), "#FFFFFF")]), 24, 1)
    n, rows = 40, []  # robe à godets
    for z, r in ((.05, 1.42), (.1, 1.46), (.35, 1.28), (.8, 1.02), (1.3, .78), (1.75, .56), (2.02, .5)):
        w_ = .1 * max(0, 1 - z / 1.8)
        rows.append([V(((r + w_ * math.cos(k * 2 * PI / n * 10)) * math.sin(2 * PI * k / n), -(r * .92 + w_ * math.cos(k * 2 * PI / n * 10)) * math.cos(2 * PI * k / n) + .05, z + .06 * math.cos(k * 2 * PI / n * 10) * (z < .2))) for k in range(n)])
    f.grid(rows, gown)
    for k in range(9):  # éclats de glace en ceinture
        a = -2.0 + k * .5
        with f.at(tr(.56 * math.sin(a), -.5 * math.cos(a), 2.0) @ rz(a) @ rx(PI - .28)):
            f.lathe([(.05, -.1), (.13, .06), (.09, .35), (.004, .62 + .16 * (k % 2))], ice, 6, None, False)
    f.belt(Mat("#FFFFFF", "metal"), None, 2.03, .12, .05)
    f.neck()
    fur = Mat("#FFFFFF", "cloth", [L(spots(.12, .5, 2.0), "#D5EAF8")])
    f.arm(1, ((1.4, -.45, 3.0), (.7, .3, -.7), (0, -.4, 1)), "open", Mat("#8CCBF5"), Mat("#FFFFFF", "leather"), Mat("#FFFFFF", "metal"), r=(.24, .22, .18))
    f.on("Orbit", f.grips[1] + V((.0, 0, .6)))
    g = f.grips[1] + V((.05, -.1, .62))
    for k in range(6):  # flocon
        with f.at(tr(g) @ ry(k * PI / 3)):
            f.box((.05, .05, .42), Mat("#D8F6FF", "glow"), tr(0, 0, .2), .0)
            for s_ in (-1, 1):
                f.box((.04, .045, .16), Mat("#D8F6FF", "glow"), tr(0, 0, .26) @ ry(s_ * .9) @ tr(0, 0, .08), .0)
    f.arm(-1, ((1.35, -.45, 2.7), (.8, .4, -.5), (0, -.4, 1)), "fist", Mat("#8CCBF5"), Mat("#FFFFFF", "leather"), Mat("#FFFFFF", "metal"), r=(.24, .22, .18))
    f.held(-1, ry(-.04))  # sceptre
    f.limb([(0, 0, -2.45), (0, 0, 1.55)], .055, Mat("#E6F0FA", "metal"), 8, 1)
    for a, h, r in ((0, .95, .2), (.6, .6, .12), (-.6, .6, .12), (1.1, .4, .09), (-1.1, .4, .09)):
        with f.at(tr(0, 0, 1.5) @ ry(a)):
            f.lathe([(.04, 0), (r, h * .35), (.004, h)], ice, 6, None, False)
    f.ring((0, 0, 1.45), .17, .05, Mat("#FFFFFF", "metal"))
    f.on("Body")
    for sx in (-1, 1):
        for a, h in ((.35, .5), (.75, .7), (1.15, .5)):
            with f.at(tr(sx * .72, .06, 3.12) @ ry(sx * a)):
                f.lathe([(.08, 0), (.13, .16), (.004, h)], ice, 6, None, False)
    f.cape("#D8F1FF", "#6FB9F0", w0=.6, w1=1.7, y1=1.9, z1=.12, amp=.16, waves=4, layers=[L(lambda P: (P[:, 2] < .08).astype(float), "#FFFFFF"), L(lambda P: spots(.12, .3, 2.0)(P) * (P[:, 1] > .5), "#FFFFFF")], collar=fur)
    f.head((-.03, 0, .05), .96)
    f.face("#3FA8F0", "#BFE0F5", "calm", "smirk", lashes=True)
    hair = Mat("#F2FAFF", "leather", [L(stripes(0, .14, .35, 2, .25), "#BFE2F8")])
    f.hair(hair, (.95, 1.05, -.6), -.7)
    for sx in (-1, 1):
        f.lock([direction(sx * .15, .9) * .95, direction(sx * .62, .5) * 1.03, direction(sx * .98, -.1) * 1.04, direction(sx * .95, -.75) * 1.12], [.16, .2, .17, .02], hair, 10, .7)
    f.lock([(0, .8, .1), (.1, 1.15, -.35), (-.05, 1.2, -1.1), (.1, 1.05, -1.9)], [.45, .42, .32, .03], hair, 14, .7)
    for k in range(9):  # couronne de glace
        a = -1.6 + k * .4
        h = .5 + .5 * math.cos(a * .9)
        with f.at(tr(.74 * math.sin(a), -.72 * math.cos(a) + .04, .56) @ rz(a) @ rx(.22)):
            f.lathe([(.07, -.05), (.13, .14), (.09, .2 + h * .35), (.004, .3 + h * .85)], ice, 6, None, False)
    f.ring((0, .04, .6), .8, .055, Mat("#FFFFFF", "metal"), (0, .06, 1), 28, 8)
    return f


def x13():
    f = P_("x13", "#6E7689", "#FF3C28")
    pl, dk, neon = Mat("#8E97AB", "metal"), Mat("#3A3F4E", "metal"), Mat("#FF3C28", "glow")
    f.sections()
    f.on("Body", (0, 0, 1.6))
    f.box((1.0, .7, .34), dk, tr(0, 0, 1.62), .08)
    for z in (1.86, 2.02, 2.18):
        f.ring((0, 0, z), .33, .09, GUN, seg=18)
    f.lathe([(.32, 1.7), (.32, 2.4)], dk, 14)
    f.box((1.75, 1.12, .98), pl.plus(L(lambda P: (P[:, 2] < -.32).astype(float), "#FF3C28")), tr(0, 0, 2.78), .2, 3)
    f.box((1.15, .12, .6), dk, tr(0, -.56, 2.82), .05)
    f.lathe([(.24, 0), (.24, .08), (.16, .1), (.002, .1)], neon, 20, tr(-.22, -.6, 2.84) @ rx(PI / 2))
    f.ring((-.22, -.62, 2.84), .25, .045, STEEL, (0, 1, 0), 20, 6)
    for k in range(4):
        f.box((.36, .05, .07), Mat(("#FF3C28", "#FFC62E", "#4FE08A", "#4FE08A")[k], "glow"), tr(.3, -.63, 2.64 + k * .13), .0)
    f.text("X-13", .24, .03, Mat("#FFFFFF", "flat"), tr(.42, -.56, 3.17))
    f.lathe([(.26, 3.2), (.26, 3.62)], dk, 14)
    # jambes hydrauliques
    for sx in (-1, 1):
        f.ell((sx * .42, 0, 1.55), .24, dk, 14, 9)
        f.limb([(sx * .44, 0, 1.5), (sx * .52, -.14, 1.12)], [.2, .19], pl, 12, 1)
        f.lathe([(.19, -.22), (.24, -.2), (.24, .2), (.19, .22)], dk, 14, tr(sx * .53, -.14, 1.08) @ ry(PI / 2))
        f.limb([(sx * .54, -.12, 1.02), (sx * .58, .0, .5)], [.24, .32], pl, 12, 1)
        f.limb([(sx * .44, .26, 1.25), (sx * .54, .3, .6)], .06, STEEL, 8, 1)
        f.box((.62, 1.05, .3), dk, tr(sx * .6, -.12, .16) @ rz(sx * .15), .09)
        f.box((.5, .45, .28), pl.plus(L(lambda P: (P[:, 2] > .05).astype(float), "#FF3C28")), tr(sx * .62, -.42, .33) @ rz(sx * .15) @ rx(.25), .08)
    for sx in (-1, 1):
        f.arm(sx, ((1.55, -.55, 2.4), (.7, .8, .1), (0, -.3, 1)), "open" if sx > 0 else "fist", dk, dk, pl, r=(.24, .22, .2))
        S, E = V((sx * .86, 0, 3.06)), None
        f.box((.72, .8, .66), pl.plus(L(lambda P: (P[:, 2] > .22).astype(float), "#FF3C28")), tr(S + V((sx * .26, 0, .08))) @ ry(sx * .2), .16, 3)
        f.lathe([(.17, 0), (.17, .05), (.002, .05)], neon, 14, tr(S + V((sx * .64, 0, .0))) @ ry(sx * (PI / 2 + .2)))
    f.on("Body")
    for sx in (-1, 1):
        f.exhaust(sx * .42, .6, 2.4, 4.0, .16, STEEL, "#FF7A28")
    f.head((.03, 0, -.12))
    f.box((1.62, 1.45, 1.22), pl, tr(0, 0, .06), .26, 3)
    f.box((1.42, .3, .62), dk, tr(0, -.68, .1), .12, 2)
    f.lathe([(.34, 0), (.38, .05), (.38, .14), (.28, .17), (.26, .1)], STEEL, 24, tr(0, -.8, .1) @ rx(PI / 2))
    f.lathe([(.26, .06), (.24, .13), (.12, .18), (.002, .19)], neon, 20, tr(0, -.8, .1) @ rx(PI / 2))
    f.box((.95, .16, .24), GUN.plus(L(stripes(0, .15, .45), "#1E2029")), tr(0, -.74, -.42), .05)
    for sx in (-1, 1):
        f.lathe([(.32, 0), (.32, .12), (.22, .2), (.002, .2)], dk, 18, tr(sx * .78, .02, .1) @ ry(sx * PI / 2))
        f.limb([(sx * .92, .02, .1), (sx * 1.0, .06, .7), (sx * 1.02, .14, 1.2)], [.06, .045, .035], STEEL, 8, 2)
        f.ell((sx * 1.02, .14, 1.26), .1, neon, 10, 7)
    f.box((.5, 1.2, .16), Mat("#FF3C28", "paint"), tr(0, .02, .72), .05)
    return f


# ====================================================================== ŒUF D'OR
def boris():
    f = P_("boris", "#CC2027", "#FFCF3A", skin=1)
    s = f.suit.plus(L(both(lambda P: (P[:, 0] < -.28).astype(float) * (P[:, 0] > -.46)), "#FFCF3A"))
    f.torso(s, 1.08, 1.05)
    f.belt(BLACK, GOLD)
    f.collar(Mat("#FFCF3A"))
    f.number(50, Mat("#CC2027", "flat"), x=.18, z=2.82, r=.31)
    f.legs(s.plus(), Mat("#FFCF3A", "leather"), Mat("#CC2027"), feet=((.56, 0, .3), (-.56, 0, -.3)), toe=Mat("#CC2027"))
    st = Mat("#2A2C36", "leather")
    c = V((0, -1.12, 2.3))
    f.arm(1, ((.62, -1.02, 2.5), (.9, .3, -.6), (0, 0, 1)), "fist", f.suit, Mat("#FFCF3A", "leather"), Mat("#F7F7FA"))
    f.arm(-1, ((.62, -1.02, 2.5), (.9, .3, -.6), (0, 0, 1)), "fist", f.suit, Mat("#FFCF3A", "leather"), Mat("#F7F7FA"))
    f.on("Body")
    c = (f.grips[1] + f.grips[-1]) / 2 + V((0, -.08, -.06))
    with f.at(tr(c) @ rx(-.35)):  # volant
        f.ring((0, 0, 0), abs(f.grips[1].x) + .02, .1, st, (0, 1, 0), 30, 9, (1, .82))
        for a in (PI / 2, -PI / 2, PI):
            f.box((.14, .07, abs(f.grips[1].x) * .85), STEEL, ry(a) @ tr(0, 0, abs(f.grips[1].x) * .42), .02)
        f.lathe([(.22, 0), (.22, .1), (.15, .14), (.002, .14)], Mat("#FFCF3A", "metal"), 18, rx(PI / 2))
    f.head((0, 0, 0))
    f.full(Mat("#CC2027", "paint", [L(lambda P: (P[:, 2] > .5 + P[:, 1] * .15).astype(float), "#FFCF3A"), L(lambda P: (np.abs(P[:, 2] - .47 - P[:, 1] * .15) < .03).astype(float), "#F7F7FA")]), visor("#FFB81E"), Mat("#F7F7FA", "paint"))
    for sx in (-1, 1):  # cornes de bolide
        f.lock([f.pt(direction(sx * .95, .75), -.05), f.pt(direction(sx * 1.05, .85), .35) + V((sx * .1, 0, 0)), f.pt(direction(sx * 1.2, 1.0), .75) + V((sx * .12, .25, .1))], [.2, .16, .01], Mat("#F7F7FA", "paint", [L(grad(2, .9, 1.5), "#FFCF3A")]), 10)
    return f


def clara():
    f = P_("clara", "#34363F", "#FF6A2B", skin=3)
    cb = Mat("#34363F", "paint", [L(carbon(.1), "#5A5E6C")])
    f.torso(cb.plus(L(absband(0, .5, .57), "#FF6A2B")), .92, .95)
    f.belt(Mat("#FF6A2B", "leather"), STEEL)
    f.collar(Mat("#FF6A2B"), .22)
    f.neck()
    f.legs(cb, Mat("#24252C", "leather"), Mat("#FF6A2B"), feet=((.36, -.12, .1), (-.5, .08, -.35)), pads=Mat("#FF6A2B", "paint"))
    f.arm(1, "crossA", "fist", cb, Mat("#24252C", "leather"), Mat("#FF6A2B"), (cb, Mat("#FF6A2B", "paint")))
    f.arm(-1, "crossB", "fist", cb, Mat("#24252C", "leather"), Mat("#FF6A2B"), (cb, Mat("#FF6A2B", "paint")))
    f.on("Body")  # aileron de F1 dans le dos
    for sx in (-1, 1):
        f.box((.07, .5, .75), Mat("#FF6A2B", "paint"), tr(sx * 1.22, .95, 3.35), .03)
        f.box((.08, .12, 1.0), GUN, tr(sx * .3, .72, 2.95) @ rx(-.35), .03)
    f.box((2.44, .5, .08), cb, tr(0, .92, 3.5) @ rx(.22), .03)
    f.box((2.44, .3, .07), Mat("#FF6A2B", "paint"), tr(0, 1.08, 3.7) @ rx(.45), .03)
    f.head((0, -.1, .2))
    f.face("#C8501E", "#1E1410", "sly", "smirk", lashes=True)
    hair = Mat("#FF6A2B", "leather", [L(stripes(0, .13, .35, 2, .3), "#E04E16")])
    f.jet(cb.plus(L(absband(0, .0, .1), "#FF6A2B")), None, (.95, .62, -.24), head_pt((.95, 1.0, .98), 0))
    f.lock([direction(-.5, .55) * .97, direction(.0, .6) * 1.02, direction(.5, .38) * 1.02, direction(.85, -.05) * 1.02], [.12, .2, .18, .02], hair, 10, .6)
    f.lock([(0, .92, .2), (.15, 1.35, .35), (.5, 1.55, -.3), (.7, 1.3, -1.1)], [.22, .33, .28, .02], hair, 12)
    f.ring((0, .98, .22), .2, .07, BLACK, (0, 1, .3))
    f.patch(f.pt, oval(1.05, .16, .52, 30), visor("#2A2C36"), .05, .05, 3)
    return f


def felix():
    f = P_("felix", "#F6D648", "#3A3D4C", skin=0)
    f.torso(f.suit.plus(L(both(lambda P: (P[:, 2] < 2.35).astype(float), stripes(0, .34, .5, 2, 1.0)), "#3A3D4C")))
    f.belt(BLACK, STEEL)
    f.collar(Mat("#3A3D4C"), .24)
    f.legs(Mat("#3A3D4C"), Mat("#F6D648", "leather"), Mat("#3A3D4C"), toe=Mat("#3A3D4C"))
    f.arm(1, ((1.15, -.7, 3.2), (.7, .4, -.8), (0, 0, 1)), "open", f.suit, Mat("#3A3D4C", "leather"), Mat("#F7F7FA"))
    f.arm(-1, "hip", "fist", f.suit, Mat("#3A3D4C", "leather"), Mat("#F7F7FA"))
    f.on("Body")  # deux feux sur la poitrine
    for sx in (-1, 1):
        with f.at(tr(sx * .34, f.front_y(.34, 2.82, .0), 2.82) @ rz(sx * .3) @ rx(PI / 2)):
            f.lathe([(.25, -.05), (.28, .1), (.2, .14)], STEEL, 18)
            f.lathe([(.2, .08), (.16, .15), (.002, .18)], Mat("#FFF6C8", "glow"), 16)
    f.head((-.02, .06, -.1))
    f.face("#3A6FB0", "#6B4326", "happy", "grin")
    f.jet(Mat("#F6D648", "paint", [L(absband(0, .32, .42), "#3A3D4C")]), None, (.95, .62, -.24), head_pt((.95, 1.0, .98), 0))
    f.lathe([(.3, 0), (.42, .2), (.58, .42), (.62, .5), (.56, .54), (.5, .42)], STEEL, 26, tr(0, -.35, .86) @ rx(PI / 2 - .3) @ tr(0, 0, .1))  # gros phare
    f.lathe([(.53, .4), (.5, .5), (.3, .58), (.002, .61)], Mat("#FFF3B0", "glow"), 24, tr(0, -.35, .86) @ rx(PI / 2 - .3) @ tr(0, 0, .1))
    f.limb([(0, .1, .9), (0, -.1, .84), (0, -.3, .86)], .16, GUN, 10, 3)
    for sx in (-1, 1):
        f.limb([(sx * .92, .1, .2), (sx * 1.2, .05, .45), (sx * 1.25, -.05, .75)], .05, GUN, 8, 3)
        f.lathe([(.12, -.1), (.2, .06), (.22, .1), (.14, .12)], STEEL, 16, tr(sx * 1.25, -.05, .85) @ rx(PI / 2))
        f.ell((sx * 1.25, -.15, .85), (.15, .07, .15), Mat("#FFB52E", "glow"), 12, 8)
    return f


def dragonjr():
    f = P_("dragonjr", "#43A648", "#FFB42E", skin=1)
    sk = Mat("#43A648", "cloth", [L(scales(.24), "#2C7F36")])
    f.torso(sk.plus(L(both(front, absband(0, 0, .42)), "#FFDF8A"), L(both(front, absband(0, 0, .42), stripes(2, .2, .14)), "#E0A840")), 1.06, 1.12)
    f.legs(sk, Mat("#2C7F36", "leather"), Mat("#FFB42E"), feet=((.52, 0, .25), (-.52, 0, -.25)), r=(.44, .4, .34))
    cl = Mat("#FFF3D0", "paint")
    for x, a in ((.52, .25), (-.52, -.25)):
        f.on("Body")
        with f.at(tr(x, 0, 0) @ rz(a)):
            for k in (-.2, 0, .2):
                f.lock([(k, -.6, .22), (k, -.78, .2), (k, -.95, .06)], [.09, .08, .005], cl, 7)
    for sx in (-1, 1):
        f.arm(sx, ((1.25, -.6, 3.55), (.8, .3, -.7), (-.3, 0, 1)), "open", sk, Mat("#2C7F36", "leather"), Mat("#FFB42E"), claws=None, r=(.34, .31, .25))
    f.batwings(Mat("#2C7F36", "leather"), Mat("#FFB42E", "cloth", [L(grad(2, 3.0, 1.6), "#FF7A2E")]), 2.0, z=2.9)
    f.on("Tail", (0, .5, 1.7))
    pts = [(0, .4, 1.7), (.1, 1.1, 1.0), (.55, 1.65, .6), (1.15, 1.75, .75), (1.45, 1.6, 1.3)]
    f.limb(pts, [.42, .36, .26, .17, .09], sk, 14, 4, (0, 0, 1))
    f.plate([(0, .42), (.26, -.05), (.1, -.05), (0, -.18), (-.1, -.05), (-.26, -.05)], .12, Mat("#FFB42E", "paint"), tr(1.52, 1.62, 1.45) @ ry(.3), .03)
    f.head((0, .06, 0))
    f.face("#C8641E", "#5A3A22", "happy", "grin", r=(.82, .82, .86))
    hood = head_pt((1.0, 1.05, 1.04), 0, 2.3, -.85)
    f.jet(sk, Mat("#2C7F36", "cloth"), (.88, .6, -.2), hood)
    for sx in (-1, 1):  # museau, yeux et cornes de la capuche
        f.ell((sx * .24, -.95, .7), (.26, .3, .2), Mat("#43A648", "cloth"), 14, 9)
        f.ell((sx * .2, -1.2, .8), .05, Mat("#1E4F26", "flat"), 8, 6)
        f.ell((sx * .46, -.5, .98), (.2, .2, .22), Mat("#FFFFFF", "flat", [L(lambda P, q=sx: disc(-q * .02, .0, .08)(P), "#1E1E1E")]), 14, 9)
        f.horn((sx * .55, .1, .85), (sx * .2, .1, .4), (sx * .02, .35, .25), .16, cl)
        f.lock([(sx * .2, -1.05, .56), (sx * .2, -1.1, .42), (sx * .2, -1.05, .3)], [.06, .05, .005], Mat("#FFFFFF", "paint"), 7)
        for k in range(3):
            f.lock([(sx * .95, .1 + .1 * k, .3 - .25 * k), (sx * 1.2, .2 + .1 * k, .4 - .25 * k), (sx * 1.38, .4 + .1 * k, .45 - .25 * k)], [.14, .1, .008], Mat("#FFB42E", "paint"), 8, .4)
    for a in (1.45, 1.95, 2.45, 2.95):
        d = V((0, -math.cos(a), math.sin(a)))
        with f.at(aim(hood(d, -.05), d + V((0, .3, 0)))):
            f.lathe([(.16, 0), (.1, .16), (.004, .4)], Mat("#FFB42E", "paint"), 8)
    f.on("Body")
    for z in (3.1, 2.65, 2.2):
        with f.at(aim((0, .5, z), (0, 1, .4))):
            f.lathe([(.17, 0), (.1, .16), (.004, .38)], Mat("#FFB42E", "paint"), 8)
    return f


def astro():
    f = P_("astro", "#F2F3F8", "#FF7A1E", skin=2)
    w = Mat("#F2F3F8", "cloth", [L(stripes(2, .3, .06), "#C6CAD6")])
    f.torso(w, 1.16, 1.22)
    f.belt(Mat("#FF7A1E", "leather"), STEEL, 1.95, .2)
    f.box((.85, .22, .5), Mat("#D5D9E4", "paint"), tr(0, f.front_y(0, 2.72, .05), 2.72), .07)  # boîtier de contrôle
    for k, c in enumerate(("#FF4A3C", "#FFC62E", "#4FE08A")):
        f.ell((-.24 + .24 * k, f.front_y(0, 2.6, .18), 2.6), .065, Mat(c, "glow"), 10, 6)
    f.box((.5, .04, .14), Mat("#7FE0FF", "glow"), tr(0, f.front_y(0, 2.84, .165), 2.84), .0)
    f.legs(w, Mat("#D5D9E4", "leather"), Mat("#FF7A1E"), feet=((.6, -.1, .25), (-.6, .1, -.25)), r=(.46, .42, .36), big=1.1, lift=(.0, .0))
    f.arm(1, "up", "open", Mat("#F2F3F8", "cloth", [L(band(2, .3, .44), "#FF7A1E")]), Mat("#D5D9E4", "leather"), Mat("#FF7A1E", "metal"), r=(.38, .36, .29))
    f.arm(-1, "side", "fist", Mat("#F2F3F8", "cloth", [L(band(2, .3, .44), "#FF7A1E")]), Mat("#D5D9E4", "leather"), Mat("#FF7A1E", "metal"), r=(.38, .36, .29))
    f.jetpack(Mat("#D5D9E4", "paint"), Mat("#F2F3F8", "paint", [L(band(2, .55, .7), "#FF7A1E")]), "#6FC8FF")
    f.ring((0, 0, 3.46), .66, .14, Mat("#FF7A1E", "metal"), seg=26)
    f.neck()
    for sx in (-1, 1):
        f.limb([(sx * .5, -.45, 3.42), (sx * .75, -.75, 3.0), (sx * .42, -.8, 2.7)], .06, Mat("#8E97AB", "rubber"), 8, 4)
    f.head((0, .08, .1))
    f.face("#5A3A22", "#2B1B14", "happy", "smile", r=(.72, .72, .76))
    f.jet(Mat("#F2F3F8", "cloth", [L(absband(0, 0, .12), "#3A3D4C")]), Mat("#3A3D4C", "cloth"), (.9, .62, -.18), head_pt((.79, .8, .83), 0, base=-.62))
    f.ell((0, 0, .06), (1.1, 1.1, 1.1), Mat("#FFE0B0", "glass", alpha=.78), 28, 16)
    out = oval(1.15, .74, .02, 40, 2.6)
    b = head_pt((1.15, 1.15, 1.15), 0, 2.0, -.9)
    f.shell(b, out, Mat("#F2F3F8", "paint", [L(absband(0, 0, .12), "#FF7A1E")]), 10, (0, 1, .1), .1)
    f.loop([b(d, .0) for d in out], .07, Mat("#FF7A1E", "metal"), 8)
    for sx in (-1, 1):
        f.lathe([(.28, 0), (.28, .14), (.18, .2), (.002, .2)], Mat("#D5D9E4", "metal"), 18, tr(sx * 1.05, .1, .05) @ ry(sx * PI / 2))
    f.limb([(1.2, .1, .1), (1.25, .15, .7), (1.25, .2, 1.15)], [.05, .035, .025], STEEL, 8, 2)
    f.ell((1.25, .2, 1.2), .08, Mat("#FF4A3C", "glow"), 10, 6)
    return f


def pirate():
    f = P_("pirate", "#7A3228", "#F1DFA6", skin=1)
    sh = Mat("#F6F1E2", "cloth", [L(stripes(2, .3, .5), "#D9263A")])
    f.torso(sh, 1.02)
    coat = Mat("#7A3228", "cloth", [L(lambda P: ((P[:, 1] < 0) & (np.abs(np.abs(P[:, 0]) - .36) < .035)).astype(float), "#FFC63C")])
    for sx in (-1, 1):  # manteau ouvert
        rows = []
        for z, o in ((.95, .34), (1.4, .24), (1.9, .1), (2.4, .07), (2.9, .07), (3.2, .07)):
            a, b, cx, cy, p = f.sec_at(max(z, 1.45))
            ff, bb = [], []
            for k in range(9):
                t = .42 + (PI - .42) * k / 8
                ff.append(V((sx * (a + o) * spow(math.sin(t), 2 / p), cy - (b + o) * spow(math.cos(t), 2 / p), z)))
                bb.append(V((sx * (a + o - .07) * spow(math.sin(t), 2 / p), cy - (b + o - .07) * spow(math.cos(t), 2 / p), z)))
            rows.append(ff + bb[::-1])
        f.grid(rows, coat)
        for z in (2.3, 2.6, 2.9):
            f.ell((sx * .46, f.front_y(.46, z, .1), z), .055, GOLD, 8, 6)
    f.belt(Mat("#2E211B", "leather"), GOLD, 1.98, .22, .07)
    f.legs(Mat("#2F3550", "cloth"), Mat("#2E211B", "leather"), Mat("#7A3228", "leather"), feet=((.5, 0, .35), (-.5, 0, -.2)))
    f.neck()
    f.on("Body")
    f.ring((0, -.02, 3.42), .46, .12, Mat("#D9263A", "cloth"), (0, .1, 1), 20, 8)
    G_ = f.arm(1, ((1.35, -.4, 3.4), (.8, .3, -.6), (-.6, 0, .6)), "fist", coat, Mat("#2E211B", "leather"), GOLD)
    f.arm(-1, "low", "fist", coat, Mat("#2E211B", "leather"), GOLD)
    f.held(-1, ry(-.5), rx(.1)).blade(STEEL, 1.7, .3, GOLD, None, -.28)
    f.held(1, tr(0, 0, .1))  # crochet
    f.lathe([(.2, -.22), (.24, .0), (.2, .16), (.07, .22)], GOLD, 14)
    f.limb([(0, 0, .15), (0, 0, .5), (.16, 0, .78), (.44, 0, .72), (.5, 0, .45), (.36, 0, .32)], [.07, .075, .075, .07, .055, .008], STEEL, 9, 4)
    f.head((0, .06, .12))
    f.face("#3A6FB0", "#2A1A14", "sly", "grin", patch=1)
    f.ell(f.fpt(direction(.36, .03), .02), (.22, .1, .22), Mat("#1E1A1E", "leather"), 14, 8)
    f.limb([f.fpt(direction(-.6, .75), .03), f.fpt(direction(.1, .35), .03), f.fpt(direction(.8, -.1), .03), f.fpt(direction(1.3, -.35), .03)], .035, Mat("#1E1A1E", "leather"), 6, 4)
    f.beard(Mat("#2A1A14", "leather", [L(stripes(0, .12, .35), "#4A2E22")]), .3)
    f.moustache(Mat("#2A1A14", "leather"), .44, .16, .1, -.27)
    f.pt = head_pt((.9, .94, .94), 0)
    f.jet(Mat("#D9263A", "cloth", [L(spots(.22, .42, 2.0), "#F6F1E2")]), None, (1.45, .8, -.42), f.pt, rim=Mat("#D9263A", "cloth"), back=(0, 1, .7))
    hat = Mat("#2F2529", "leather")
    f.lathe([(.8, 0), (.78, .3), (.6, .52), (.002, .58)], hat, 24, tr(0, .05, .58))
    n, rows = 48, []  # tricorne : bord relevé en trois points
    for r, dz in ((.74, .0), (1.05, .06), (1.35, .4), (1.4, .44), (1.3, .44), (1.0, .14), (.74, .08)):
        row = []
        for k in range(n):
            a = 2 * PI * k / n
            up = .5 + .5 * math.cos(3 * a + PI)
            q = r if r < .8 else r * (1 - .28 * up)
            row.append(V((q * math.sin(a), -q * math.cos(a) + .05, .62 + dz * (.35 + 1.25 * up) * (r > .8))))
        rows.append(row)
    f.grid(rows, hat.plus(L(lambda P: (np.hypot(P[:, 0], P[:, 1] - .05) > 1.6).astype(float), "#FFC63C")), cap0=False, cap1=False)
    f.loop([rows[2][k] + V((0, 0, .03)) for k in range(n)], .045, GOLD, 6)
    f.ell((0, -.86, 1.0), (.2, .1, .19), Mat("#F6F1E2", "paint"), 14, 9)  # tête de mort
    f.box((.2, .12, .13), Mat("#F6F1E2", "paint"), tr(0, -.86, .84), .03)
    for sx in (-1, 1):
        f.ell((sx * .075, -.955, 1.0), (.05, .03, .06), Mat("#1E1A1E", "flat"), 8, 6)
        f.limb([(sx * -.3, -.8, .72), (sx * .3, -.84, 1.22)], .045, Mat("#F6F1E2", "paint"), 7, 1, round_end=True)
    return f


def samourai():
    f = P_("samourai", "#B8202E", "#FFC63C")
    lac = Mat("#B8202E", "paint")
    dk = Mat("#2A1E26", "leather")
    lame = Mat("#B8202E", "paint", [L(lambda P: ((P[:, 2] * 5.2) % 1 < .17).astype(float), "#6B0F1C"), L(lambda P: (((P[:, 2] * 5.2) % 1 > .42) & ((P[:, 2] * 5.2) % 1 < .72) & ((np.arctan2(P[:, 0], P[:, 1]) * 5) % 1 < .24)).astype(float), "#FFC63C")])
    f.torso(dk, 1.02)
    f.wrap(2.0, 3.2, .1, lame, 7)
    f.belt(Mat("#FFC63C", "cloth"), None, 2.02, .24, .12)
    f.on("Body")
    f.lathe([(.27, 0), (.27, .05), (.002, .06)], GOLD, 24, tr(0, f.front_y(0, 2.78, .1), 2.78) @ rx(PI / 2))
    for k in range(6):  # kusazuri
        a = -1.85 + k * .74
        with f.at(tr(.76 * math.sin(a), -.58 * math.cos(a), 1.95) @ rz(a) @ rx(-.32)):
            f.plate([(-.3, 0), (.3, 0), (.35, -.72), (-.35, -.72)], .08, lame, tr(0, .04, 0), .025)
    f.legs(Mat("#F1E6D0", "cloth"), dk, GOLD, feet=((.66, -.1, .4), (-.62, .1, -.3)), pads=lac, r=(.44, .42, .33))
    for sx in (-1, 1):
        S = V((sx * .86 * f.w, 0, 3.06))
        f.arm(sx, ((.36, -.98, 2.72), (1, .2, -.5), (0, 0, 1)) if sx < 0 else ((.2, -.98, 2.35), (1, .2, -.7), (0, 0, 1)), "fist", Mat("#F1E6D0", "cloth"), dk, lac)
        for k in range(4):  # sode
            with f.at(tr(S + V((sx * (.3 + .05 * k), 0, .3 - .2 * k))) @ ry(sx * -.2)):
                f.box((.09, .92 + .05 * k, .25), lac if k % 2 == 0 else Mat("#8E1522", "paint"), None, .03)
                f.box((.1, .5, .035), GOLD, tr(sx * .01, 0, -.09), .0)
    f.held(-1, ry(-.62), rx(.1), rz(.0)).blade(STEEL, 2.6, .2, GOLD, None, .32, "#8E9AAE")
    f.head((.03, 0, 0))
    f.face("#5A3A22", "#14100F", "angry", None)
    f.ell((0, -.02, -.2), (.88, .9, .62), Mat("#8E1522", "paint"), 24, 12, 2.3, fn=lambda v: V((v.x, v.y - .06 * max(0, -v.z), min(v.z, .12 - .1 * abs(v.x)))))  # menpo
    for sx in (-1, 1):
        f.lock([(sx * .2, -.93, -.42), (sx * .24, -1.03, -.36), (sx * .22, -1.02, -.2)], [.07, .06, .005], Mat("#FFF3D0", "paint"), 7)
        f.limb([(sx * .05, -1.0, -.18), (sx * .35, -.98, -.14), (sx * .6, -.82, -.02)], [.05, .055, .01], Mat("#F6F1E2", "leather"), 7, 3)
    f.box((.5, .06, .07), Mat("#2A0A10", "flat"), tr(0, -.96, -.46), .02)
    k_ = head_pt((1.0, 1.04, 1.0), 0)
    f.jet(Mat("#B8202E", "paint", [L(lambda P: (np.abs((np.arctan2(P[:, 0], P[:, 1]) / (2 * PI) * 14) % 1 - .5) < .05).astype(float), "#FFC63C")]), GOLD, (1.35, .7, -.36), k_, back=(0, 1, .8))
    for k in range(4):  # shikoro
        rows = []
        for i in range(17):
            a = 1.05 + (2 * PI - 2.1) * i / 16
            r0, z0 = 1.02 + .11 * k, .12 - .22 * k
            rows.append([V((r0 * math.sin(a), -r0 * math.cos(a), z0)), V(((r0 + .16) * math.sin(a), -(r0 + .16) * math.cos(a), z0 - .25)), V(((r0 + .1) * math.sin(a), -(r0 + .1) * math.cos(a), z0 - .27)), V(((r0 - .05) * math.sin(a), -(r0 - .05) * math.cos(a), z0))])
        f.grid(rows, lac if k % 2 == 0 else Mat("#8E1522", "paint"), smooth=False)
    f.lathe([(.85, .0), (.95, .02), (1.18, -.06), (1.2, -.1), (.95, -.04)], lac, 26, tr(0, -.05, .42) @ rx(.12))
    for sx in (-1, 1):  # maedate : croissant et soleil
        f.limb([(sx * .1, -1.0, .62), (sx * .5, -1.05, .85), (sx * .85, -.98, 1.3), (sx * .92, -.85, 1.85)], [.1, .13, .1, .008], GOLD, 9, 4, (0, 0, 1), .45)
    f.lathe([(.27, 0), (.27, .07), (.002, .09)], Mat("#FF5A2E", "glow"), 24, tr(0, -1.05, .8) @ rx(PI / 2))
    f.ring((0, -1.07, .8), .29, .045, GOLD, (0, 1, 0), 24, 6)
    f.lathe([(.12, 0), (.14, .08), (.06, .16), (.002, .17)], GOLD, 12, tr(0, 0, .98))
    return f


def pharaon():
    f = P_("pharaon", "#2A54B8", "#FFC83C", skin=3)
    f.torso(f.skin, 1.04)
    col = Mat("#FFC83C", "metal")
    n, rows = 30, []  # collier large
    for r, z in ((.46, 3.42), (.7, 3.3), (.98, 3.05), (1.02, 2.98), (.94, 2.98), (.6, 3.2)):
        rows.append([V((r * 1.02 * math.sin(2 * PI * k / n), -r * .74 * math.cos(2 * PI * k / n), z - .24 * max(0, math.cos(2 * PI * k / n)) * (r - .4))) for k in range(n)])
    f.grid(rows, Mat("#FFC83C", "metal", [L(lambda P: ((np.hypot(P[:, 0], P[:, 1] * 1.37) * 6.2) % 1 < .42).astype(float), "#2A54B8"), L(lambda P: (((np.hypot(P[:, 0], P[:, 1] * 1.37) * 6.2) % 1 < .42) & ((np.arctan2(P[:, 0], P[:, 1]) * 5.1) % 1 < .3)).astype(float), "#E2483C")]), cap0=False, cap1=False)
    f.belt(col, None, 2.0, .2)
    kilt = Mat("#F7F3E6", "cloth", [L(stripes(0, .14, .3), "#DCD2B8")])
    f.loft([(1.02, .84, .66, 0, 0, 2.4), (1.05, .92, .74, 0, 0, 2.4), (1.5, .84, .68, 0, 0, 2.4), (1.98, .68, .54, 0, 0, 2.4)], kilt, 26, 2)
    f.plate([(-.2, 0), (.2, 0), (.28, -.95), (0, -1.12), (-.28, -.95)], .08, Mat("#2A54B8", "cloth", [L(stripes(2, .24, .4), "#FFC83C")]), tr(0, -.52, 1.96) @ rx(-.2), .02)
    f.legs(f.skin, Mat("#B8791E", "leather"), col, feet=((.46, -.1, .15), (-.46, .1, -.2)), r=(.36, .32, .27))
    bare = f.skin
    band_ = f.skin.plus(L(band(2, .32, .5), "#FFC83C"))
    f.arm(1, ((.4, -.95, 2.95), (1, -.1, -.6), (0, 0, 1)), "fist", band_, f.skin, col, r=(.29, .27, .21))
    f.held(1, rz(.0), ry(.55))  # sceptre piston
    f.limb([(0, 0, -.7), (0, 0, .75)], .06, Mat("#2A54B8", "paint", [L(stripes(2, .3, .5), "#FFC83C")]), 10, 6)
    f.lathe([(.2, .7), (.24, .74), (.24, 1.14), (.2, 1.18), (.002, 1.18)], Mat("#D5DCE8", "metal", [L(lambda P: ((P[:, 2] * 9) % 1 < .3).astype(float), "#4A5468")]), 20)
    f.arm(-1, ((.4, -.8, 2.62), (1, -.1, -.6), (0, 0, 1)), "fist", band_, f.skin, col, r=(.29, .27, .21))
    f.held(-1, rz(.0), ry(-.55))  # crosse
    f.limb([(0, 0, -.7), (0, 0, 1.0), (.06, 0, 1.4), (.32, 0, 1.55), (.5, 0, 1.32), (.42, 0, 1.12)], [.06, .06, .065, .065, .06, .05], Mat("#2A54B8", "paint", [L(lambda P: ((P[:, 2] * 3.3) % 1 < .5).astype(float), "#FFC83C")]), 10, 4)
    f.head((0, 0, 0))
    f.face("#6B3A12", "#14100F", "calm", "smirk", ears=False, cheeks=False)
    for sx in (-1, 1):
        a = f.fpt(direction(sx * .52, .02), .03)
        f.limb([f.fpt(direction(sx * .2, -.03), .03), a + V((0, -.01, -.12)), f.fpt(direction(sx * .82, .0), .03)], [.02, .03, .012], Mat("#14100F", "flat"), 6, 3)
    f.lathe([(.1, 0), (.12, -.4), (.09, -.5), (.002, -.52)], Mat("#FFC83C", "metal", [L(lambda P: ((P[:, 2] * 8) % 1 < .4).astype(float), "#2A54B8")]), 12, tr(0, -.88, -.8) @ rx(.12))
    nm = Mat("#FFC83C", "metal", [L(lambda P: (((P[:, 2] + .25 * np.abs(P[:, 0])) * 4.4) % 1 < .42).astype(float), "#2A54B8")])
    f.jet(nm, col, (1.0, .74, -.28), head_pt((.98, 1.02, 1.02), 0, base=-.35), back=(0, 1, .3))
    for sx in (-1, 1):  # pans du némès
        rows = []
        for z, x0, x1, y, t in ((.35, .72, 1.05, .1, .24), (0, .78, 1.36, .02, .24), (-.45, .74, 1.45, -.12, .2), (-.9, .52, 1.22, -.42, .16), (-1.45, .34, .84, -.62, .12), (-1.5, .36, .82, -.62, .08)):
            rows.append([V((sx * x, y + dy, z)) for x, dy in ((x0, -t), ((x0 + x1) / 2, -t * 1.15), (x1, -t * .7), (x1, t * .7), ((x0 + x1) / 2, t), (x0, t))])
        f.grid(rows, nm)
    f.lock([(0, .85, .2), (0, 1.15, -.3), (0, 1.0, -1.0), (0, .85, -1.7)], [.35, .32, .2, .1], nm, 14)
    f.limb([(0, -.98, .62), (0, -1.16, .82), (0, -1.02, 1.1), (0, -1.2, 1.32)], [.07, .11, .15, .06], col, 10, 4)  # uræus
    for sx in (-1, 1):
        f.ell((sx * .06, -1.2, 1.3), .03, Mat("#E2283C", "glow"), 6, 5)
    return f


def phenix():
    f = P_("phenix", "#F0561E", "#FFD84A")
    fire = Mat("#E8431A", "paint", [L(grad(2, 2.2, 3.4), "#FFA02E")])
    f.torso(Mat("#7A1C14", "leather"))
    f.wrap(2.25, 3.22, .08, fire, 6)
    f.on("Body")
    for sx in (-1, 1):  # emblème d'oiseau
        for k in range(3):
            a = .25 + .42 * k
            p = [(sx * .05, 2.62), (sx * (.05 + .26 * math.cos(a)), 2.62 + .24 * math.sin(a) + .06), (sx * (.05 + .55 * math.cos(a)), 2.62 + .55 * math.sin(a))]
            f.limb([(x, f.front_y(x, z, .09), z) for x, z in p], [.05, .07, .008], Mat("#FFE07A", "glow"), 6, 3)
    f.belt(GOLD, None, 2.02, .16, .08)
    f.collar(GOLD, .24, .5)
    f.legs(Mat("#7A1C14", "leather"), Mat("#E8431A", "paint"), GOLD, feet=((.5, -.3, .15), (-.46, .25, -.25)), pads=GOLD, lift=(.35, 0))
    for sx in (-1, 1):
        f.arm(sx, ((1.55, -.35, 3.35), (.7, .4, -.7), (0, -.6, .8)) if sx > 0 else "out", "open", Mat("#7A1C14", "leather"), Mat("#E8431A", "paint"), GOLD, (Mat("#E8431A", "paint"), GOLD, 1.1, None, 2))
    wg = [Mat("#C8301A", "paint"), Mat("#F0561E", "paint", [L(lambda P: smooth(.5, 1.7, P[:, 2]), "#FFB02E")]), Mat("#FFB02E", "paint", [L(lambda P: smooth(.3, 1.0, P[:, 2]), "#FFF0A0")])]
    f.wings(wg, 8, 2.35, 1.15, z=2.95, width=.24, sweep=.45, droop=-.35)
    f.on("Tail", (0, .5, 1.9))
    for x, ln in ((0, 2.1), (.35, 1.7), (-.35, 1.7)):
        f.limb([(x * .3, .4, 1.9), (x, 1.0, 1.25), (x * 1.9, .9 + ln * .55, 1.0), (x * 2.6, .8 + ln, 1.45)], [.1, .19, .2, .015], Mat("#F0561E", "paint", [L(lambda P: smooth(.8, 2.0, P[:, 2]), "#FFE07A")]), 8, 4, (1, 0, 0), .35)
    f.head((-.03, 0, .1))
    f.full(Mat("#E8431A", "paint", [L(lambda P: smooth(.0, .9, P[:, 2]), "#FFA02E")]), Mat("#FFE07A", "glow"), GOLD, open_=(1.08, .24, .08), chin=.12, vent=False)
    f.lock([f.pt(direction(0, .02), .0), f.pt(direction(0, -.18), .3), f.pt(direction(0, -.52), .36)], [.24, .2, .01], GOLD, 12)  # bec
    f.on("Flame", (0, .1, 5.3))
    for k, (x, y, h, r) in enumerate(((0, -.25, .95, .2), (0, .1, 1.35, .26), (0, .5, 1.25, .26), (.28, .15, .95, .2), (-.28, .15, .95, .2), (0, .85, .95, .2))):
        f.lock([(x * .7, y, 5.28 - .12 * abs(y - .1)), (x * 1.2, y + .04, 5.3 + h * .4), (x * 1.5, y + .3, 5.3 + h * .78), (x * 1.2, y + .68, 5.3 + h)], [r * .7, r, r * .6, .01], Mat("#FF7A1E" if k % 2 else "#FFB83A", "glow"), 10, .7)
    return f


def titan():
    f = P_("titan", "#6E5A50", "#FF8A28")
    rock = Mat("#7A675C", "flat", [L(cracks(1.7, .045, 1.0), "#FF8A28"), L(spots(.4, .5, 3.0), "#8C786B")])
    rd = Mat("#5A4A42", "flat", [L(spots(.3, .5, 5.0), "#6B584E")])
    lava = Mat("#FF7A1E", "glow")

    import random
    R = random.Random(13)

    def stone(c, r, m=rock, M=None):
        r = (r, r, r) if isinstance(r, (int, float)) else r
        vs = [(V((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1)))).normalized() for _ in range(26)]
        bm = bmesh.new()
        for v in vs:
            q = (abs(v.x) ** 3 + abs(v.y) ** 3 + abs(v.z) ** 3) ** (-1 / 3)
            bm.verts.new(V((v.x * q * r[0], v.y * q * r[1], v.z * q * r[2])))
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=min(r) * .3)
        h = bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.delete(bm, geom=list({g for g in h["geom_interior"] + h["geom_unused"] if isinstance(g, bmesh.types.BMVert)}), context="VERTS")
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(r) * .08, segments=1, profile=.5, affect="EDGES", clamp_overlap=True)
        f._bm(bm, m, tr(c) @ (M or Matrix()), False)

    f.sections(None, 1.3, 1.35)
    f.w = 1.35
    f.on("Body", (0, 0, 1.6))
    f.ell((0, .02, 2.2), (.78, .58, .75), lava, 16, 10)
    stone((0, 0, 1.62), (.78, .58, .36), rd)
    stone((-.5, -.06, 2.75), (.62, .66, .6))
    stone((.5, -.06, 2.75), (.62, .66, .6))
    stone((0, .3, 2.9), (.8, .5, .62), rd)
    stone((-.3, -.38, 2.08), (.33, .26, .24), rd)
    stone((.3, -.38, 2.08), (.33, .26, .24), rd)
    f.ell((0, -.6, 2.72), (.19, .14, .24), Mat("#FFD06A", "glow"), 8, 6)
    for sx in (-1, 1):
        stone((sx * .56, .02, 1.12), (.38, .4, .42))
        stone((sx * .62, -.02, .62), (.33, .34, .26), rd)
        stone((sx * .66, -.16, .24), (.46, .62, .26))
        f.limb([(sx * .5, 0, 1.6), (sx * .62, 0, .35)], .22, lava, 8, 1)
    for sx in (-1, 1):
        S = V((sx * 1.16, 0, 3.05))
        g = "ArmL" if sx > 0 else "ArmR"
        E, H = (V((sx * 1.72, .05, 2.45)), V((sx * 1.55, -.55, 1.85))) if sx > 0 else (V((sx * 1.85, .0, 2.75)), V((sx * 1.95, -.5, 3.5)))
        f.on(g, S)
        f.limb([S, E, H], .2, lava, 8, 1)
        stone(S + V((sx * .12, 0, .12)), (.56, .58, .5))
        stone((S + E) / 2 + (E - S) * .15, (.36, .36, .36), rd)
        stone((E + H) / 2, (.42, .42, .42))
        stone(H + (H - E).normalized() * .3, (.5, .5, .48))
        for k in range(3):
            stone(H + (H - E).normalized() * .42 + V((sx * (-.3 + .28 * k), -.3, 0)), (.17, .2, .2), rd)
        for k in range(3):
            with f.at(tr(S + V((sx * .15, -.3 + .3 * k, .45))) @ ry(sx * .45) @ rx(-.3 + .3 * k)):
                f.lathe([(.2, 0), (.13, .28), (.004, .72)], rd, 6, None, False)
    f.on("Head", (0, 0, 3.5))
    f.M = tr(0, -.1, 4.2)
    stone((0, 0, .1), (.8, .8, .62))
    stone((0, -.2, -.42), (.6, .64, .3), rd)
    stone((0, -.5, .38), (.74, .36, .19), rd)
    for sx in (-1, 1):
        f.plate([(sx * .12, -.02), (sx * .5, .1), (sx * .46, -.1), (sx * .18, -.16)][::-sx], .1, lava, tr(0, -.74, .12), .0)
        with f.at(tr(sx * .62, .05, .5) @ ry(sx * .65)):
            f.lathe([(.24, 0), (.18, .35), (.004, .95)], rd, 7, None, False)
    f.box((.62, .1, .09), lava, tr(0, -.78, -.3), .0)
    for a in (-.35, .0, .35):
        with f.at(tr(a, .1, .62) @ ry(a) @ rx(-.25)):
            f.lathe([(.17, 0), (.12, .22), (.004, .55)], rock, 6, None, False)
    f.on("Orbit", (0, 0, 3))
    for a, z, r in ((.8, 4.6, .17), (2.7, 1.6, .14), (4.5, 4.2, .2)):
        stone((2.1 * math.sin(a), -2.1 * math.cos(a) * .8, z), r, rd)
    return f


def roidore():
    f = P_("roidore", "#FFC22E", "#C4203A", skin=1)
    g_ = Mat("#FFC22E", "metal")
    f.torso(Mat("#C4203A", "cloth", [L(both(checker(.26), lambda P: (np.hypot((P[:, 0] / .26) % 1 - .5, (P[:, 2] / .26) % 1 - .5) < .2).astype(float)), "#FFC22E")]), 1.1, 1.12)
    f.wrap(2.35, 3.22, .09, g_, 6)
    f.on("Body")
    f.ell((0, f.front_y(0, 2.8, .1), 2.8), (.17, .1, .21), Mat("#E4284A", "gem"), 10, 7, 1.5, False)
    f.ring((0, f.front_y(0, 2.8, .1), 2.8), .23, .045, g_, (0, 1, 0), 18, 6, (.85, 1))
    f.belt(Mat("#8E1428", "leather"), g_, 2.0, .2, .07)
    f.legs(Mat("#F7F1E0", "cloth"), g_, Mat("#C4203A"), feet=((.52, 0, .35), (-.52, 0, -.35)), pads=None)
    fur = Mat("#FBF7EE", "cloth", [L(spots(.3, .15, 4.0), "#23242E")])
    f.cape("#C4203A", "#8E1428", w0=.95, w1=1.65, y1=1.5, z1=.12, amp=.14, waves=4, layers=[L(lambda P: (P[:, 2] < .13).astype(float), "#FBF7EE"), L(lambda P: ((P[:, 2] < .13) & (spots(.09, .5, 3.0)(P * np.array([1.6, 1, 1])) > 0)).astype(float), "#23242E")])
    f.on("Body")
    for a in range(11):
        t = -2.45 + a * 4.9 / 10 + PI
        f.ell((.8 * math.sin(t), .0 - .56 * math.cos(t), 3.32 - .1 * abs(math.sin(t))), (.28, .26, .22), fur, 12, 8)
    f.arm(1, "hip", "fist", Mat("#C4203A"), Mat("#F7F1E0", "leather"), g_, (g_, None, 1.0))
    f.arm(-1, ((1.35, -.55, 2.75), (.8, .4, -.5), (0, -.4, 1)), "fist", Mat("#C4203A"), Mat("#F7F1E0", "leather"), g_, (g_, None, 1.0))
    f.held(-1, ry(-.1))  # sceptre
    f.limb([(0, 0, -1.3), (0, 0, 1.2)], .065, g_, 10, 1)
    f.ell((0, 0, -1.32), .11, g_, 10, 7)
    f.ell((0, 0, 1.45), .27, Mat("#E4284A", "gem"), 12, 8, 2.0, False)
    for k in range(4):
        with f.at(tr(0, 0, 1.45) @ rz(k * PI / 2)):
            f.limb([(0, 0, -.28), (.24, 0, -.14), (.31, 0, .05), (.2, 0, .27), (0, 0, .34)], .04, g_, 6, 3)
    f.box((.09, .09, .36), g_, tr(0, 0, 1.95), .02)
    f.box((.27, .09, .09), g_, tr(0, 0, 1.98), .02)
    f.head((-.05, 0, -.08))
    f.face("#8A5A12", "#B87A1E", "calm", None)
    f.beard(Mat("#E8A62E", "leather", [L(stripes(0, .12, .35), "#C4841C")]), .5)
    f.moustache(Mat("#E8A62E", "leather"), .5, .22, .12, -.27)
    hair = Mat("#E8A62E", "leather", [L(stripes(0, .13, .35, 2, .2), "#C4841C")])
    f.hair(hair, (1.02, 1.05, -.6), -.62)
    f.crown(g_, "#E4284A", .8, .5, .6, 7)
    f.ell((0, 0, .72), (.68, .68, .4), Mat("#C4203A", "cloth"), 18, 9)
    return f


def vitesse():
    f = P_("vitesse", "#F4F5FF", "#FFD250", skin="#FFE6C4")
    w, g_, gl = Mat("#F4F5FF", "paint"), Mat("#FFCB3E", "metal"), Mat("#FFEFA8", "glow")
    f.torso(Mat("#F4F5FF", "cloth", [L(stripes(0, .17, .2), "#CDD3EC")]), 1.02)
    f.wrap(2.3, 3.22, .09, g_, 6)
    f.on("Body")
    f.plate([(a * .4, 2.78 + b * .4) for a, b in ((.18, 1.1), (-.42, .05), (-.08, .05), (-.24, -.95), (.46, .3), (.1, .3), (.46, 1.1))], .07, gl, None, .015, fn=lambda v: (v.x, f.front_y(v.x, v.z, .1) + v.y, v.z))
    f.belt(g_, None, 2.02, .17, .08)
    n, rows = 36, []  # jupette
    for z, r in ((1.12, 1.0), (1.16, 1.03), (1.6, .8), (1.98, .64)):
        q = .06 * max(0, 1.9 - z)
        rows.append([V(((r + q * math.cos(9 * 2 * PI * k / n)) * math.sin(2 * PI * k / n), -(r * .84 + q * math.cos(9 * 2 * PI * k / n)) * math.cos(2 * PI * k / n), z)) for k in range(n)])
    f.grid(rows, Mat("#F4F5FF", "cloth", [L(band(2, 1.0, 1.26), "#FFCB3E")]))
    f.legs(f.skin, g_, w, feet=((.44, -.45, .1), (-.42, .3, -.2)), lift=(.6, .15), pads=None, r=(.36, .32, .27))
    f.on("Body")
    for x, y0, up in ((.44, -.45, .6), (-.42, .3, .15)):
        sx = 1 if x > 0 else -1
        for k in range(3):
            b = V((x + sx * .34, y0 + .15, up + .8 - .14 * k))
            f.limb([b, b + V((sx * .2, .3, .2 - .03 * k)), b + V((sx * .28, .72 - .12 * k, .48 - .14 * k))], [.07, .12, .012], w, 7, 3, (0, 0, 1), .3)
    f.arm(-1, "up", "fist", f.skin, f.skin, g_, (g_, w, 1.08), r=(.29, .27, .21))
    f.held(-1, tr(0, 0, .1), ry(-.35), rz(.3)).bolt(gl, 1.35, .16)
    f.arm(1, "hip", "fist", f.skin, f.skin, g_, (g_, w, 1.08), r=(.29, .27, .21))
    f.wings([g_, Mat("#FFFFFF", "paint", [L(lambda P: smooth(1.2, 2.5, P[:, 2]), "#FFE08A")]), Mat("#FFE9B0", "paint")], 9, 2.7, 1.35, z=2.95, width=.25, sweep=.4, droop=-.4)
    f.head((-.05, 0, .08))
    f.face("#E8A01E", "#D9A23A", "angry", "smirk", cheeks=False)
    f.jet(Mat("#FFFFFF", "paint", [L(absband(0, 0, .12), "#FFCB3E")]), g_, (1.0, .52, -.26), head_pt((.96, 1.02, 1.0), 0))
    f.ridge(g_, .09, .14, .5, 2.8)
    for sx in (-1, 1):
        for k in range(5):
            b = V((sx * (.98 + .02 * k), .08 + .04 * k, .36 - .14 * k))
            ln, d = 1.25 - .18 * k, V((sx * .4, .6, .85 - .22 * k)).normalized()
            f.limb([b, b + d * ln * .5 + V((sx * .1, 0, .02)), b + d * ln], [.1, .16, .012], w if k % 2 == 0 else Mat("#FFE08A", "paint"), 7, 3, (0, 0, 1), .32)
        f.ell((sx * 1.0, .1, .06), (.12, .23, .23), g_, 12, 7)
    f.on("Halo", (0, .75, 4.75))
    f.ring((0, .75, 4.7), 1.5, .06, gl, (0, 1, 0), 40, 8)
    for k in range(12):
        a = 2 * PI * k / 12
        with f.at(tr(0, .75, 4.7) @ ry(a)):
            f.lathe([(.09, 1.52), (.05, 1.75), (.004, 2.0 if k % 2 == 0 else 1.82)], gl, 6)
    return f


def eclipse():
    f = P_("eclipse", "#15122A", "#A050FF")
    neon, hot = Mat("#A050FF", "glow"), Mat("#F0DCFF", "glow")
    cos = [L(lambda P: np.clip(noise3(P * 1.6) * .9, 0, 1), "#4A2A9A"), L(lambda P: np.clip(noise3(P * 2.1 + 4) * .8 - .1, 0, 1), "#8A2E9E"), L(spots(.24, .2, 2.0), "#FFFFFF"), L(spots(.4, .14, 6.0), "#BFA0FF")]
    arm_ = Mat("#2A2350", "metal")
    f.torso(Mat("#15122A", "cloth", cos), 1.0)
    f.wrap(2.3, 3.22, .08, arm_, 6)
    f.on("Body")
    c = V((0, f.front_y(0, 2.78, .1), 2.78))
    f.lathe([(.24, 0), (.2, .06), (.002, .08)], Mat("#07060F", "flat"), 24, tr(c) @ rx(PI / 2))
    f.ring(c + V((0, -.03, 0)), .27, .05, hot, (0, 1, 0), 26, 8)
    f.belt(arm_, None, 2.02, .15, .07)
    n, rows = 40, []  # robe d'espace
    for z, r in ((.1, 1.12), (.14, 1.17), (.5, 1.02), (1.0, .85), (1.5, .7), (1.98, .6)):
        q = .11 * max(0, 1.7 - z)
        rows.append([V(((r + q * math.cos(8 * 2 * PI * k / n)) * math.sin(2 * PI * k / n), -(r * .88 + q * math.cos(8 * 2 * PI * k / n)) * math.cos(2 * PI * k / n), z + .1 * math.cos(8 * 2 * PI * k / n) * (z < .2))) for k in range(n)])
    f.grid(rows, Mat("#15122A", "cloth", cos + [L(lambda P: smooth(.55, .1, P[:, 2]) * .85, "#A050FF")]))
    for sx in (-1, 1):
        f.arm(sx, ((1.5, -.55, 3.1), (.7, .3, -.8), (0, -.4, 1)), "open", Mat("#15122A", "cloth", cos), arm_, neon, (arm_, None, 1.2, Mat("#6A4AD8", "metal"), 2), claws=Mat("#6A4AD8", "metal"))
        S = V((sx * .86, 0, 3.06))
        f.ring(S + V((sx * .13, 0, .02)), .55, .04, neon, (sx * .42, 0, 1), 22, 6)
    f.cape("#0E0C1E", "#5A2EB0", w0=.8, w1=1.75, y1=1.45, z1=.2, amp=.2, waves=4, tatter=.7, layers=[L(lambda P: spots(.11, .28, 3.0)(P), "#E8DCFF"), L(lambda P: smooth(.35, .0, P[:, 2]) * .8, "#A050FF")])
    f.head((.04, 0, 0))
    f.full(Mat("#1C1838", "metal", [L(spots(.3, .18, 2.0), "#FFFFFF")]), Mat("#07060F", "flat"), arm_, open_=(1.15, .42, .02), vent=False, disc=False)
    pt = f.pt
    for sx in (-1, 1):  # regard
        f.patch(pt, [direction(sx * a, e) for a, e in ((.17, -.05), (.4, -.09), (.75, .16), (.42, .1))], hot, .07, .02, 2, .03)
    for a, h, r in ((0, .95, .17), (.42, .72, .14), (-.42, .72, .14), (.82, .5, .11), (-.82, .5, .11)):  # couronne de cristal
        with f.at(tr(.8 * math.sin(a), -.62 * math.cos(a) + .1, .68) @ ry(a * .55) @ rx(.12)):
            f.lathe([(.07, -.1), (r, h * .3), (.004, h + .15)], Mat("#7A3CF0", "gem", [L(grad(2, .2, 1.0), "#E8C8FF")]), 6, None, False)
    f.on("Halo", (0, .8, 4.6))  # couronne solaire
    f.ring((0, .8, 4.6), 1.62, .09, hot, (0, 1, 0), 48, 8)
    f.ring((0, .84, 4.6), 1.74, .07, neon, (0, 1, 0), 48, 8)
    for k in range(16):
        a = 2 * PI * k / 16
        with f.at(tr(0, .82, 4.6) @ ry(a)):
            f.lathe([(.12, 1.72), (.06, 1.92), (.004, 2.35 if k % 4 == 0 else 2.08 if k % 2 == 0 else 1.98)], neon, 6)
    f.on("Orbit", (0, 0, 3.0))
    for a, z, r, m in ((.9, 3.6, .24, Mat("#FFD27A", "gem", [L(spots(.2, .5), "#FF8A3C")])), (3.0, 2.0, .2, Mat("#7FC8FF", "gem", [L(stripes(2, .12, .5), "#3C6AE0")])), (4.9, 2.5, .17, Mat("#FF7AB8", "gem"))):
        p = V((2.0 * math.sin(a), -2.0 * math.cos(a) * .8, z))
        f.ell(p, r, m, 16, 10)
        if r > .22:
            f.ring(p, r * 1.6, .035, hot, (.3, .2, 1), 24, 6)
    return f


SETS = {
    "bronze": [("tom", tom), ("lili", lili), ("gus", gus), ("nina", nina), ("max", maxt), ("zoe", zoe), ("boulon", boulon), ("rita", rita),
               ("baron", baron), ("drift", drift), ("cuivre", cuivre), ("fantome", fantome), ("sansvisage", sansvisage)],
    "silver": [("paul", paul), ("mia", mia), ("hugo", hugo), ("sacha", sacha), ("jade", jade), ("nico", nico), ("chrono", chrono), ("vipere", vipere),
               ("comete", comete), ("ninja", ninja), ("chevalier", chevalier), ("glaces", glaces), ("x13", x13)],
    "gold": [("boris", boris), ("clara", clara), ("felix", felix), ("dragonjr", dragonjr), ("astro", astro), ("pirate", pirate), ("samourai", samourai),
             ("pharaon", pharaon), ("phenix", phenix), ("titan", titan), ("roidore", roidore), ("vitesse", vitesse), ("eclipse", eclipse)],
}

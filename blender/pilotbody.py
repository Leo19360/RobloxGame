# Bibliothèque des pilotes : corps, casques, visages, mains, accessoires (utilisée par pilots.py).
from pilotkit import *

SKIN = ["#FFD3AE", "#F0BC92", "#C98A5E", "#8E5A3A", "#643F2A"]
INK = "#23242E"
STEEL = Mat("#B9C2D0", "metal")
GUN = Mat("#5B6272", "metal")
GOLD = Mat("#FFC63C", "metal")
BLACK = Mat("#262833", "rubber")
WHITE = Mat("#F6F6FA", "cloth")
HEAD = V((0, -0.02, 4.42))

TORSO = [(1.42, .50, .40, 0, 0, 2.3), (1.7, .66, .47, 0, 0, 2.4), (2.02, .59, .43, 0, 0, 2.4), (2.5, .76, .5, 0, -.02, 2.6),
         (2.92, .87, .5, 0, 0, 2.6), (3.2, .72, .45, 0, .02, 2.4), (3.42, .40, .36, 0, .02, 2)]


def ik(S, H, hint, a, b):
    d = H - S
    l = min(d.length, a + b - 0.01)
    u = d.normalized()
    x = (l * l + a * a - b * b) / (2 * l)
    h = math.sqrt(max(a * a - x * x, 0))
    p = V(hint)
    p = (p - u * p.dot(u)).normalized()
    return S + u * x + p * h, S + u * l


def oval(A, E, el0=0.0, n=36, p=2.5, az0=0.0, fn=None):
    """Contour (directions) autour de l'avant de la tête : demi-largeur A, demi-hauteur E (radians)."""
    out = []
    for k in range(n):
        t = 2 * PI * k / n
        az, el = az0 + A * spow(math.sin(t), 2 / p), el0 + E * spow(math.cos(t), 2 / p)
        if fn:
            az, el = fn(az, el)
        out.append(direction(az, el))
    return out


def head_pt(r=(.98, 1.05, 1.0), chin=0.2, p=2.25, base=-0.84, fn=None):
    """Surface d'un casque : boule un peu carrée, mentonnière en avant, coupée au cou."""
    def s01(a, b, x):
        t = max(0, min(1, (x - a) / (b - a)))
        return t * t * (3 - 2 * t)

    def pt(d, off=0.0):
        d = V(d).normalized()
        q = (abs(d.x) ** p + abs(d.y) ** p + abs(d.z) ** p) ** (-1 / p)
        v = V((d.x * q * r[0], d.y * q * r[1], d.z * q * r[2]))
        k = s01(.15, .85, -d.y) * s01(-.08, .5, -d.z)
        v.y -= chin * k
        v.x *= 1 - .1 * k
        if fn:
            v = fn(v, d)
        n = V((v.x / r[0] ** 2, v.y / r[1] ** 2, v.z / r[2] ** 2)).normalized()
        v = v + n * off
        v.z = max(v.z, base)
        return v
    return pt


class Pilot(Fig):
    def __init__(s, id, suit, accent, second=None, res=512, skin=1):
        super().__init__(id, res)
        s.suit, s.acc = Mat(suit), Mat(accent)
        s.sec = Mat(second if second is not None else dark(suit, .45))
        s.dk = Mat(dark(suit, .72), "rubber")
        s.skin = Mat(SKIN[skin] if isinstance(skin, int) else skin, "skin", w=1.5)
        s.grips, s.w, s.d = {}, 1, 1
        s.lift = 0.0  # hauteur du corps (lévitation)

    # ---------------------------------------------------------------- tronc
    def sections(s, secs=None, w=1.0, d=1.0):
        """Profil du tronc, assez fin pour que ceintures et insignes épousent la surface."""
        s.secs = [tuple(float(x) for x in q) for q in spline([(z, a * w, b * d, cx, cy, p) for z, a, b, cx, cy, p in (secs or TORSO)], 6)]

    def sec_at(s, z):
        T = s.secs
        z = max(T[0][0], min(T[-1][0], z))
        for a, b in zip(T, T[1:]):
            if a[0] <= z <= b[0]:
                t = (z - a[0]) / (b[0] - a[0])
                return tuple(a[i] * (1 - t) + b[i] * t for i in range(1, 6))
        return T[-1][1:]

    def front_y(s, x, z, off=0.0):
        a, b, cx, cy, p = s.sec_at(z)
        q = min(abs((x - cx) / a), .98)
        return cy - b * (1 - q ** p) ** (1 / p) - off

    def torso(s, mat=None, w=1.0, d=1.0, secs=None):
        s.w, s.d = w, d
        s.sections(secs, w, d)
        s.on("Body", (0, 0, 1.6))
        s.loft(s.secs[::2], mat or s.suit, 24, 1)

    def wrap(s, z0, z1, off, mat, n=5, flare=0.0, bev=0.03, seg=24):
        """Bande qui épouse le tronc entre z0 et z1 (ceinture, gilet, armure)."""
        rows = []
        for i in range(n):
            t = i / (n - 1)
            z = z0 + (z1 - z0) * t
            a, b, cx, cy, p = s.sec_at(z)
            o = off + flare * (1 - t)
            rows.append((z, a + o, b + o, cx, cy, p))
        lo, hi = rows[0], rows[-1]
        rows = [(lo[0] + .001, lo[1] - off, lo[2] - off) + lo[3:]] + [(lo[0], lo[1] - bev, lo[2] - bev) + lo[3:]] + rows + \
               [(hi[0], hi[1] - bev, hi[2] - bev) + hi[3:], (hi[0] - .001, hi[1] - off, hi[2] - off) + hi[3:]]
        s.loft(rows, mat, seg, 1)

    def belt(s, mat=None, buckle=GOLD, z=1.98, h=.17, off=.05, pouches=None):
        s.wrap(z - h / 2, z + h / 2, off, mat or BLACK, 3)
        y = s.front_y(0, z, off)
        if buckle:
            s.box((.3, .09, .24), buckle, tr(0, y - .02, z), .035)
            s.box((.17, .05, .11), BLACK, tr(0, y - .06, z), .02)
        for x in (pouches or ()):
            s.box((.24, .16, .26), mat or BLACK, tr(x, s.front_y(x, z, off) - .03, z - .06) @ rz(x * .7), .04)

    def number(s, n, ink=None, x=0.0, z=2.72, size=.62, disc_col="#FBFBFF", r=.36):
        ink = ink or Mat(INK, "flat")
        if disc_col:
            s.plate([(x + r * math.sin(t * PI / 12), z + r * math.cos(t * PI / 12)) for t in range(24)], .035, Mat(disc_col, "flat"),
                    None, .012, fn=lambda v: (v.x, s.front_y(v.x, v.z) + v.y + .01, v.z), step=.12)
        k = size * (1 if n < 10 else .8 if n < 100 else .6)
        off = .035 if disc_col else 0.0
        s.text(str(n), k, .03, ink, tr(x, 0, z), lambda a, b: s.front_y(a + x, b + z, off))

    def collar(s, mat=None, h=.3, r=.47, open_=0.0):
        s.loft([(3.3, r - .02, r - .06, 0, .02, 2), (3.3 + h * .6, r + .02, r - .02, 0, 0, 2), (3.3 + h, r, r - .04, 0, -.01, 2), (3.3 + h - .03, r - .1, r - .14, 0, -.01, 2)],
               mat or s.acc, 20, 2)

    def zipper(s, mat=None, z0=2.1, z1=3.3, x=0.0):
        n = 7
        s.limb([(x, s.front_y(x, z0 + (z1 - z0) * i / n) + .005, z0 + (z1 - z0) * i / n) for i in range(n + 1)], .028, mat or STEEL, 6, 1)

    def badge(s, outline, mat, x, z, t=.05, scale=1.0):
        s.plate([(x + a * scale, z + b * scale) for a, b in outline], t, mat, None, .015,
                fn=lambda v: (v.x, s.front_y(v.x, v.z) + v.y + .01, v.z))

    # ---------------------------------------------------------------- jambes
    def boot(s, M, mat, sole=BLACK, cuff=None, toe=None, h=.95, big=1.0):
        with s.at(M @ sc(big, big, 1)):
            s.loft([(0, .33, .54, 0, -.17, 2.6), (.03, .37, .59, 0, -.17, 2.6), (.13, .37, .59, 0, -.17, 2.6), (.17, .33, .54, 0, -.17, 2.6)], sole, 20, 1)
            m = mat.plus(L(lambda P: ((P[:, 1] < -.42) & (P[:, 2] < .36)).astype(float), toe.color)) if toe else mat
            s.loft([(.12, .335, .55, 0, -.17, 2.5), (.3, .34, .49, 0, -.13, 2.4), (.48, .31, .37, 0, -.03, 2.2), (.7, .3, .31, 0, .03, 2), (h, .33, .34, 0, .03, 2)], m, 20, 2)
            s.loft([(h - .12, .35, .36, 0, .01, 2), (h - .08, .42, .44, 0, .0, 2), (h + .05, .43, .46, 0, -.01, 2), (h + .09, .34, .36, 0, -.01, 2)], cuff or s.acc, 20, 1)

    def legs(s, mat=None, boot=None, cuff=None, feet=((.46, 0, .12), (-.46, 0, -.12)), sole=BLACK, toe=None, pads=None, r=(.4, .345, .27), hem=.74, big=1.0, lift=(0, 0)):
        """feet : (x, y, angle) pour la jambe +X puis -X ; pads : genouillères."""
        for i, (x, y, a) in enumerate(feet):
            sg, up = (1 if i == 0 else -1), lift[i]
            hip, ank = V((sg * .33 * s.w, 0, 1.68)), V((x, y + .03, hem + up))
            knee, _ = ik(hip, ank, (sg * .25, -1, 0), .51, .51)
            s.on("Body")
            s.limb([hip + V((0, 0, .1)), hip * .5 + knee * .5 + V((0, -.02, 0)), knee, ank], [r[0], (r[0] + r[1]) / 2, r[1], r[2]], mat or s.suit, 16, 3, (sg, 0, 0))
            s.boot(tr(x, y, up) @ rz(a), boot or s.dk, sole, cuff, toe, big=big)
            if pads:
                with s.at(aim(knee + V((sg * .02, -r[1] * .72, .02)), (sg * .1, -1, .12), (0, 0, 1))):
                    s.ell((0, 0, 0), (.27, .22, .13), pads, 14, 8, 2.6)
                    s.ell((0, 0, .08), (.17, .13, .08), Mat(light(pads.color, .25), pads.kind), 12, 6, 2.4)

    # ---------------------------------------------------------------- bras et mains
    POSES = {  # main (x côté extérieur, y, z), coude, pouce
        "hip": ((.93, -.12, 2.0), (1, .5, .1), (0, -.6, .5)), "side": ((1.25, -.12, 1.95), (.7, .8, 0), (0, -1, 0)),
        "out": ((1.6, -.2, 2.1), (.5, .8, .2), (0, -1, 0)), "hold": ((1.22, -.72, 2.55), (.8, .5, -.6), (0, 0, 1)),
        "fwd": ((.8, -1.0, 2.85), (.8, .2, -.8), (0, 0, 1)), "up": ((1.35, -.2, 4.25), (1, .1, -.2), (-1, -.3, 0)),
        "flex": ((1.62, -.15, 3.75), (.5, 0, -1), (-1, 0, 0)), "salute": ((.86, -.62, 4.5), (1, -.2, -.2), (0, -1, .4)),
        "crossA": ((-.32, -.78, 2.68), (1, -.2, -.5), (0, 0, 1)), "crossB": ((-.3, -.68, 2.46), (1, -.2, -.6), (0, 0, 1)),
        "chest": ((.3, -.86, 2.75), (1, -.1, -.6), (0, 0, 1)), "high": ((1.0, -.35, 4.45), (1, 0, -.1), (0, -1, 0)),
        "low": ((1.12, -.55, 2.1), (.6, .8, 0), (0, -.4, 1)),
    }

    def arm(s, side, pose="side", hand="fist", sleeve=None, glove=None, cuff=None, pad=None, r=(.31, .29, .235), claws=None, bare=None, thumb=None, elbow=None):
        """side : +1 (vers +X, main gauche du pilote) ou -1. Rend le repère de la prise (X le long de l'objet tenu)."""
        P = s.POSES[pose] if isinstance(pose, str) else pose
        f = lambda v: V((side * v[0], v[1], v[2]))
        S = V((side * .86 * s.w, .0, 3.06))
        E, H = ik(S, f(P[0]) + V((0, 0, 0)), f(P[1]), .74, .68)
        g = "ArmL" if side > 0 else "ArmR"
        s.on(g, S)
        sleeve, glove = sleeve or s.suit, glove or s.dk
        s.ell(S, (r[0] * 1.12, r[0] * 1.1, r[0] * 1.1), sleeve, 14, 8)
        d = (H - E).normalized()
        W = H - d * .02
        s.limb([S, S * .5 + E * .5, E, E * .45 + W * .55, W], [r[0], r[0] * .97, r[1], r[1] * .93, r[2]], bare or sleeve, 14, 3, (side, 0, 0))
        C_ = E * .38 + W * .62
        with s.at(aim(C_, d, (side, 0, 0))):  # manchette du gant
            k = (W - C_).length
            s.lathe([(r[2] * .9, .0), (r[2] * 1.42, -.03), (r[2] * 1.46, .05), (r[2] * 1.3, k * .7), (r[2] * 1.12, k + .06)], cuff or glove, 16)
        G_ = s.hand(W, d, f(thumb or P[2]), glove, hand, side, claws)
        s.grips[side] = G_.translation.copy()
        if pad:
            s.pad(S, side, *pad) if isinstance(pad, tuple) else s.pad(S, side, pad)
        return G_

    def hand(s, W, d, thumb, mat, kind, side, claws=None):
        M = aim(W, d, thumb)
        y = M.to_3x3() @ V((0, 1, 0))
        inward = V((-side, 0, 0)) if abs(d.x) < .8 else V((0, 0, -1))  # paume vers l'intérieur
        fl = 1 if y.dot(inward) >= 0 else -1
        with s.at(M @ sc(1, fl, 1)):
            s.ell((0, -.02, .2), (.25, .17, .23), mat, 14, 8, 2.7)
            for i in range(4):
                x = -.18 + i * .12
                ln = (.88, 1, 1, .9)[i]
                if kind == "open":
                    pts = [(x, -.02, .34), (x * 1.35, -.03, .34 + .2 * ln), (x * 1.6, .02, .34 + .38 * ln)]
                    s.limb(pts, [.085, .08, .065], mat, 7, 2, round_end=True)
                    end = V(pts[-1])
                else:
                    if kind == "point" and i == 3:
                        s.limb([(x, -.03, .34), (x, -.03, .56), (x, -.01, .78)], [.088, .08, .065], mat, 7, 2, round_end=True)
                        continue
                    pts = [(x, -.1, .33), (x, .02, .5 * ln), (x, .23, .44 * ln), (x, .24, .22)]
                    s.limb(pts, [.09, .092, .085, .07], mat, 7, 2)
                if claws and kind == "open":
                    with s.at(aim(end, (x * .8, .15, 1))):
                        s.lathe([(.06, 0), (.045, .12), (.004, .34)], claws, 6)
            if kind == "thumb":
                s.limb([(.16, 0, .12), (.33, -.02, .2), (.56, -.04, .22)], [.1, .1, .085], mat, 8, 2, round_end=True)
            elif kind == "open":
                s.limb([(.18, .02, .1), (.34, .05, .24), (.42, .08, .4)], [.095, .09, .07], mat, 8, 2, round_end=True)
            else:
                s.limb([(.18, .02, .1), (.29, .14, .24), (.2, .29, .36)], [.095, .09, .07], mat, 8, 2, round_end=True)
        G_ = (M @ sc(1, fl, 1)) @ tr(0, .1, .3)
        return G_

    def pad(s, S, side, mat, trim=None, size=1.0, spikes=None, layers=1):
        """Épaulette bombée, avec liseré ; layers > 1 : lames superposées."""
        for k in range(layers):
            z = -.17 * k
            q = 1 + .1 * k
            M = tr(S + V((side * (.1 + .07 * k), 0, .1 + z))) @ ry(side * (.42 + .22 * k)) @ sc(size)
            with s.at(M):
                s.lathe([(.3 * q, -.1), (.42 * q, -.12), (.46 * q, -.06), (.43 * q, .08), (.31 * q, .22), (.14, .29), (.002, .305)], mat, 18)
                if trim:
                    s.ring((0, 0, -.09), .445 * q, .045, trim, seg=18, tseg=6)
        if spikes:
            for a in (-.55, 0, .55):
                with s.at(tr(S + V((side * .16, 0, .14))) @ ry(side * (.55)) @ rx(a) @ tr(0, 0, .26 * size)):
                    s.lathe([(.11, 0), (.07, .16), (.003, .4)], spikes, 8)

    # ---------------------------------------------------------------- tête
    def head(s, tilt=(0, 0, 0), scale=1.0):
        """Repère de la tête : tilt = (baisse, penche, tourne)."""
        s.on("Head", (0, 0, 3.5))
        s.M = tr(HEAD) @ rz(tilt[2]) @ ry(tilt[1]) @ rx(tilt[0]) @ sc(scale)
        return s

    def full(s, shell, visor, trim=None, rim=BLACK, open_=(1.12, .34, .05), pt=None, glow=None, chin=.2, vent=True, disc=True, p=2.6):
        """Casque intégral : coque, joint, visière, mentonnière à ouïes, pivots."""
        pt = pt or head_pt(chin=chin)
        s.pt = pt
        o = oval(*open_, p=p)
        # l'opposé de l'arrière doit tomber dans l'ouverture, sinon le bas du casque manque
        s.shell(pt, o, shell, 10, (0, 1, .12) if open_[1] - open_[2] > .2 else -direction(0, open_[2]), .07)
        s.loop([pt(d, .015) for d in o], .05, rim, 8)
        o2 = oval(open_[0] * .985, open_[1] * .96, open_[2], p=p)
        s.patch(pt, o2, visor, -.015, .06, 5, .06)
        if vent:
            for sx in (-1, 1):
                for k in range(2):  # ouïes en biais
                    s.patch(pt, [direction(sx * (.2 + u * .26), -.42 - .15 * k + .1 * u + v * .035) for u, v in ((0, -1), (1, -1), (1.12, 0), (1, 1), (0, 1), (-.1, 0))][::sx], rim, .012, .0, 1, .04)
        if disc:
            for sx in (-1, 1):
                with s.at(aim(pt(direction(sx * 1.32, .05), -.02), (sx, -.12, 0))):
                    s.lathe([(.2, 0), (.2, .06), (.16, .09), (.08, .09), (.07, .12), (.002, .125)], trim or STEEL, 16)
        s.loft([(-.98, .5, .5), (-.9, .62, .64), (-.78, .66, .7), (-.7, .6, .62)], rim, 20, 1)

    def jet(s, shell, trim=None, open_=(.98, .66, -.2), pt=None, rim=BLACK, back=(0, 1, .2)):
        """Casque ouvert sur le visage."""
        pt = pt or head_pt(chin=0)
        s.pt = pt
        o = oval(*open_, p=2.7)
        s.shell(pt, o, shell, 10, back, .1)
        s.loop([pt(d, .01) for d in o], .055, trim or rim, 8)

    def hair(s, mat, open_=(.98, 1.05, -.62), base=-.55, r=(.93, .98, .97), back=(0, 1, .15), pt=None):
        """Chevelure : calotte ouverte devant et en bas (coupe au carré à la hauteur `base`)."""
        pt = pt or head_pt(r, 0, 2.2, base)
        s.pt = pt
        o = oval(*open_, p=2.6, fn=lambda a, e: (a, max(e, -1.5)))
        s.shell(pt, o, mat, 10, back, .12)

    def ridge(s, mat, w=.12, h=.06, a0=.55, a1=2.9, x=0.0, n=14, pt=None):
        """Nervure sur le dessus du casque, de l'avant (a0) vers l'arrière (a1)."""
        pt = pt or s.pt
        rows = []
        for i in range(n):
            a = a0 + (a1 - a0) * i / (n - 1)
            k = max(0.0, math.sin(PI * i / (n - 1))) ** .5
            row = []
            for u, o in ((-1, -.04), (-.92, h * k), (0, h * k * 1.1), (.92, h * k), (1, -.04)):
                d = V((x + u * w, -math.cos(a), math.sin(a)))
                row.append(pt(d, o))
            rows.append(row)
        s.grid(rows, mat, True, True, True)

    def face(s, iris="#5A3A22", brow="#4A2E1C", mood="happy", mouth="smile", skin=None, eye=1.0, lashes=False, cheeks=True, ears=True, patch=None, r=(.84, .86, .88)):
        skin = skin or s.skin
        fpt = head_pt(r, .02, 2.3, -.95)
        s.fpt = fpt
        lay = []
        if cheeks:
            c = mix(skin.color, "#FF5A5A", .3)
            lay = [L(lambda P: np.clip(1.3 - np.hypot((np.abs(P[:, 0]) - .47) / .17, (P[:, 2] + .2) / .12), 0, 1) * (P[:, 1] < 0) * .8, c)]
        s.ell((0, 0, 0), r, skin.plus(*lay), 24, 14, 2.3, fn=lambda v: V((v.x * (1 - .1 * max(0, -v.z)), v.y, v.z)))
        if ears:
            for sx in (-1, 1):
                s.ell((sx * r[0] * .97, .05, -.05), (.1, .15, .2), skin, 10, 6)
        for sx in (-1, 1):
            d = direction(sx * .36, .03)
            if patch == sx:
                continue
            with s.at(tr(fpt(d, -.03)) @ rz(sx * .3)):
                e = Mat("#FFFFFF", "flat", [L(lambda P, q=sx: disc(-q * .015, -.01, .125 * eye)(P), iris), L(lambda P, q=sx: disc(-q * .015, -.01, .135 * eye, .112 * eye)(P), dark(iris, .6)),
                                            L(lambda P, q=sx: disc(-q * .015, -.01, .07 * eye)(P), "#16161E"), L(lambda P: disc(.045, .06, .042)(P), "#FFFFFF")], w=2.0)
                s.ell((0, 0, 0), (.165 * eye, .07, .205 * eye), e, 16, 10, 2.2)
                a = {"angry": .34, "happy": -.12, "calm": -.02, "sly": .16, "sad": -.3}[mood]
                q = .19 * eye
                s.limb([(-q, -.055, .1 * eye - sx * a * .13), (0, -.085, .205 * eye), (q, -.055, .1 * eye + sx * a * .13)], [.022, .034, .022], Mat("#2A1B18", "flat"), 6, 3)
                if lashes:
                    for t in (0, 1):
                        s.limb([(sx * q * .95, -.055, .1 + t * .05), (sx * (q + .1), -.05, .16 + t * .08)], [.022, .006], Mat("#2A1B18", "flat"), 5, 1)
                if brow is not None:
                    h = .345 * eye
                    k = sx * a
                    s.limb([(-.18, -.045, h - k * .3), (-.07, -.075, h + .035 - k * .13), (.07, -.075, h + .035 + k * .13), (.18, -.045, h + k * .3)], [.032, .05, .05, .032], Mat(brow, "leather"), 7, 3, squash=.8)
        s.ell(fpt(direction(0, -.17), .02), (.085, .09, .08), Mat(mix(skin.color, "#E0704A", .16), "skin"), 10, 6)
        m = fpt(direction(0, -.42), .0)
        ink = Mat("#5B1E22", "flat")
        if mouth in ("smile", "grin"):
            w_, h_ = (.24, .17) if mouth == "grin" else (.19, .13)
            out = [(-w_, .03), (-w_ * .5, .045), (0, .05), (w_ * .5, .045), (w_, .03), (w_ * .75, -h_ * .55), (w_ * .3, -h_), (-w_ * .3, -h_), (-w_ * .75, -h_ * .55)]
            y = lambda x, z: fpt(direction(x * 1.2, -.42 + z), 0).y - m.y
            lip = Mat("#7A2228", "flat", [L(lambda P: (P[:, 2] > -.02).astype(float), "#FFFFFF"), L(lambda P: ((P[:, 2] < -h_ * .55)).astype(float), "#F0727A")], w=1.6)
            s.plate(out, .03, lip, tr(m), .008, fn=lambda v: (v.x, v.y + y(v.x, v.z) + .005, v.z))
        elif mouth == "smirk":
            s.limb([m + V((-.15, .01, -.02)), m + V((0, -.02, -.035)), m + V((.17, .02, .06))], [.018, .03, .016], ink, 6, 4)
        elif mouth == "flat":
            s.limb([m + V((-.14, .01, 0)), m + V((0, -.015, .01)), m + V((.14, .01, 0))], [.018, .028, .018], ink, 6, 3)
        elif mouth == "o":
            s.ell(m, (.09, .05, .11), ink, 12, 8)

    def neck(s, mat=None):
        s.on("Body")
        s.limb([(0, .02, 3.3), (0, 0, 3.75)], [.34, .33], mat or s.skin, 14, 1)

    def goggles(s, frame, lens, el=.05, r=.27, az=.35, strap=None, pt=None, off=.02, tilt=0.0):
        pt = pt or s.pt
        for sx in (-1, 1):
            d = direction(sx * az, el)
            n = (d * .55 + V((sx * .02, -1, tilt)) * .6)
            with s.at(aim(pt(d, off - .06), n, (0, 0, 1))):
                s.lathe([(r * .9, -.05), (r * 1.08, .0), (r * 1.1, .12), (r * .98, .17), (r * .78, .165)], frame, 18)
                s.lathe([(r * .8, .08), (r * .8, .145), (r * .55, .185), (r * .002, .2)], lens, 18)
        a, b = pt(direction(-.1, el), off + .05), pt(direction(.1, el), off + .05)
        s.limb([a, (a + b) / 2 + V((0, -.03, .02)), b], .05, frame, 8, 2)
        s.strap(strap or BLACK, el, pt)

    def strap(s, mat, el=.05, pt=None, w=.09, back=.0, a0=.62):
        """Sangle à plat autour de la tête."""
        pt = pt or s.pt
        rows, n = [], 22
        for i in range(n):
            az = a0 + (2 * PI - 2 * a0) * i / (n - 1)
            e = el + (back - el) * math.sin(PI * i / (n - 1))
            rows.append([pt(direction(az, e + u * w), o) for u, o in ((-1, -.05), (-1, .035), (1, .035), (1, -.05))])
        s.grid(rows, mat, True, True, True, False)

    def moustache(s, mat, w=.42, curl=.16, r=.1, z=-.31):
        for sx in (-1, 1):
            p = [s.fpt(direction(sx * a, z + dz), o) for a, dz, o in ((.02, 0, .07), (.22, -.06, .09), (w, -.03, .09))]
            p.append(p[-1] + V((sx * .09, -.02, curl)))
            s.limb(p, [r * .8, r, r * .6, .015], mat, 8, 3)

    def beard(s, mat, long=.35, w=.98):
        pt = lambda d, off=0: s.fpt(d, off) + V((0, -.02 * long, -long * max(0, -V(d).normalized().z - .35) * 1.3))
        o = [direction(a, e) for a, e in [(0, -.5), (.3, -.47), (.55, -.3), (.85, -.12), (w + .15, .02), (w + .2, -.3), (w, -.7), (.7, -1.0), (0, -1.15),
                                         (-.7, -1.0), (-w, -.7), (-w - .2, -.3), (-w - .15, .02), (-.85, -.12), (-.55, -.3), (-.3, -.47)]]
        s.patch(pt, o, mat, .05, .1, 4, .1)

    def lock(s, pts, r, mat, seg=8, squash=1.0):
        s.limb(pts, r if isinstance(r, list) else [r * .7, r, r * .85, r * .1][:len(pts)] if len(pts) == 4 else [r, r * .9, r * .08], mat, seg, 3, squash=squash)

    # ---------------------------------------------------------------- accessoires tenus (origine = la prise, Z vers le haut)
    def held(s, side, *rot):
        """Repère d'un objet tenu, orienté dans le monde ; à utiliser juste après arm()."""
        M = tr(s.grips[side])
        for r in rot:
            M = M @ r
        s.on("ArmL" if side > 0 else "ArmR")
        s.M = M
        return s

    def wrench(s, mat=STEEL, l=1.5, trim=None):
        s.box((.17, .1, l), mat, tr(0, 0, l * .28), .04)
        s.box((.09, .115, l * .6), trim or GUN, tr(0, 0, l * .28), .02)
        out = [(.13, -.3), (.36, -.1), (.42, .16), (.3, .38), (.15, .42), (.15, .12), (0, .02), (-.15, .12), (-.15, .42), (-.3, .38), (-.42, .16), (-.36, -.1), (-.13, -.3)]
        s.plate(out, .17, mat, tr(0, .085, l * .78 + .12), .035)
        s.ring((0, 0, -l * .22 - .14), .2, .08, mat, (0, 1, 0), 16, 8)

    def flag(s, a="#F7F7FB", b="#1B1C24", l=2.9, w=1.6, h=1.05, z=1.35, tip=GOLD):
        s.limb([(0, 0, -.55), (0, 0, l - .55)], .05, STEEL, 8, 1)
        s.ell((0, 0, l - .5), .1, tip, 10, 6)
        rows, rest, nx = [], [], 12
        for i in range(nx + 1):
            t = i / nx
            y = -.16 * math.sin(t * 5.2) * t ** .5
            dz = -.12 * t * t
            row = [(t * w, y - .025, z + dz), (t * w, y - .025, z + h * .5 + dz), (t * w, y - .025, z + h + dz * .4),
                   (t * w, y + .025, z + h + dz * .4), (t * w, y + .025, z + h * .5 + dz), (t * w, y + .025, z + dz)]
            rows.append(row)
            rest += [(t * w, 0, q) for q in (0, h * .5, h, h, h * .5, 0)]
        s.grid(rows, Mat(a, "cloth", [L(checker(h / 4 + .001), b)]), True, True, True, True, rest)

    def tire(s, R=.62, w=.34, rim=STEEL, spokes=5, M=None, rubber=None, wall=None):
        """Pneu debout, axe Y."""
        rb = rubber or Mat("#2A2B33", "rubber", [L(lambda P: ((np.arctan2(P[:, 0], P[:, 1]) * 7 % 1 < .3) & (np.hypot(P[:, 0], P[:, 1]) > R * .965)).astype(float), "#15161B")]
                             + ([L(lambda P: (np.abs(np.hypot(P[:, 0], P[:, 1]) - R * .8) < R * .05).astype(float), wall)] if wall is not None else []))
        with s.at((M or Matrix()) @ rx(PI / 2)):
            h = w / 2
            s.lathe([(R * .6, -h * .8), (R * .7, -h), (R * .92, -h * .96), (R, -h * .6), (R, h * .6), (R * .92, h * .96), (R * .7, h), (R * .6, h * .8), (R * .6, -h * .8)], rb, 26)
            if rim:
                s.lathe([(R * .62, -h * .7), (R * .62, h * .72), (R * .54, h * .78), (R * .5, h * .3), (R * .5, -h * .7)], rim, 24)
                s.lathe([(.002, h * .1), (R * .16, h * .1), (R * .16, h * .66), (R * .1, h * .74), (.002, h * .74)], rim, 14)
                for i in range(spokes):
                    with s.at(rz(2 * PI * i / spokes)):
                        s.box((R * .15, R * .46, h * .34), rim, tr(0, R * .32, h * .42), .02)

    def bolt(s, mat, k=1.0, t=.12):
        s.plate([(x * k, z * k) for x, z in ((.18, 1.1), (-.36, .1), (-.06, .1), (-.24, -.9), (.4, .28), (.08, .28), (.42, 1.1))], t, mat, tr(0, t / 2, 0), .03)

    def blade(s, mat=STEEL, l=2.2, w=.2, guard=GOLD, grip=None, curve=0.0, edge=None):
        n, rows = 10, []
        for i in range(n + 1):
            t = i / n
            k = 1 if t < .86 else max(.02, (1 - t) / .14)
            y = curve * t * t
            q = w / 2 * k
            rows.append([V((y - q, 0, .2 + l * t)), V((y, -.045 * k, .2 + l * t)), V((y + q, 0, .2 + l * t)), V((y, .045 * k, .2 + l * t))])
        s.grid(rows, mat if edge is None else mat.plus(L(lambda P: (P[:, 0] > w * .15 + 0 * P[:, 0]).astype(float), edge)), True, True, True, False)
        s.limb([(0, 0, -.42), (0, 0, .16)], .065, grip or Mat("#33222A", "leather", [L(stripes(2, .12, .4), "#B8323E")]), 10, 4)
        s.box((.55 if not curve else .34, .16, .07), guard, tr(0, 0, .18), .025)
        s.ell((0, 0, -.46), .09, guard, 10, 6)

    def bottle(s, body, cap=STEEL, l=1.1, r=.24):
        s.lathe([(r * .6, 0), (r, .05), (r, l * .72), (r * .7, l * .86), (r * .34, l * .93), (r * .34, l)], body, 18)
        s.lathe([(r * .42, l), (r * .42, l + .08), (r * .18, l + .1), (r * .18, l + .2)], cap, 12)
        s.box((r * 1.3, .07, .07), cap, tr(0, 0, l + .2), .02)

    def exhaust(s, x, y, z0, z1, r=.13, mat=STEEL, glow=None, bend=.25):
        s.limb([(x, y - .05, z0), (x, y + .12, z0 + .1), (x * 1.1, y + .18, (z0 + z1) / 2), (x * 1.25, y + .12, z1 - .15), (x * 1.35, y + bend, z1)], [r * .8, r, r, r * 1.05, r * 1.15], mat, 12, 3)
        d = V((x * .1, bend, .3))
        with s.at(aim((x * 1.35, y + bend, z1), d)):
            s.lathe([(r * 1.1, -.12), (r * 1.4, -.02), (r * 1.4, .08), (r * 1.05, .09), (r * .95, .0)], mat, 14)
            s.lathe([(r, .02), (r * .6, .05), (.002, .06)], Mat(glow, "glow") if glow is not None else BLACK, 12)

    def cape(s, mat, lining, w0=.75, w1=1.25, z1=.55, y1=.95, waves=3, amp=.12, tatter=0.0, layers=(), collar=None, z0=3.32):
        """Cape ondulée fermée (deux faces) ; tatter : bas déchiré."""
        s.on("Cape", (0, .42, z0 - .05))
        nc, nr, rows, rest = 16, 9, [], []
        for i in range(nr + 1):
            t = i / nr
            ff, bb = [], []
            for k in range(nc + 1):
                u = k / nc * 2 - 1
                rip = tatter * (.5 + .5 * math.sin(k * 2.7) * math.cos(k * 1.3)) * max(0, t - .6) * 2.5
                x = u * (w0 + (w1 - w0) * t ** .8)
                y = .44 + (y1 - .44) * t ** .75 - .34 * (1 - t) * abs(u) ** 3 + amp * t * math.sin(u * waves * PI + .6)
                z = z0 - (z0 - z1) * t + rip * (z0 - z1) * .3 - .05 * math.cos(u * waves * PI) * t
                ff.append((V((x, y, z)), (u, 0, 1 - t)))
                bb.append((V((x, y + .06, z)), (u, 1, 1 - t)))
            r = ff + bb[::-1]
            rows.append([a for a, _ in r])
            rest += [b for _, b in r]
        s.grid(rows, Mat(mat, "cloth", [L(lambda P: (P[:, 1] < .5).astype(float), lining)] + list(layers)), True, True, True, True, rest)
        if collar is not None:
            s.limb([(-.72, .1, 3.3), (-.45, .42, 3.45), (0, .5, 3.5), (.45, .42, 3.45), (.72, .1, 3.3)], [.13, .17, .18, .17, .13], collar, 12, 3, round_end=True)

    def wings(s, mats, n=7, span=2.1, up=.9, y=.5, z=3.0, layers=2, sweep=.35, width=.2, droop=-.55, glow=None):
        """Ailes de plumes : bras, puis rangées de plumes de l'extérieur (longues) vers l'intérieur."""
        for sx in (-1, 1):
            g = "WingL" if sx > 0 else "WingR"
            j = V((sx * .28, y, z))
            s.on(g, j)
            bone = [j, j + V((sx * .5, .12, .45 * up)), j + V((sx * 1.05, .22, .62 * up))]
            s.limb(bone, [.13, .14, .08], mats[0], 10, 4, round_end=True)
            path = spline([tuple(b) for b in bone], 8)
            for l in range(layers):
                k = n - l
                for i in range(k):
                    t = i / (k - 1)
                    o = V(path[int((1 - t) * (len(path) - 1))])
                    a = up * .75 * (1 - t) + droop * 2.1 * t
                    ln = span * (1 - .52 * t) * (1 - .42 * l)
                    d = V((sx * math.cos(a), sweep * .6, math.sin(a)))
                    e = o + d * ln
                    m = mats[1 + (l % (len(mats) - 1))]
                    oy = V((0, -.05 * l + .015 * i, 0))
                    s.limb([o + oy, o + d * ln * .35 + oy + V((0, .03, .03)), o + d * ln * .75 + oy, e + oy + V((0, .05, -.06))],
                           [width * .5, width * (1.0 - .2 * l), width * .85, .02], m, 6, 2, ref=(0, 0, 1), squash=.24)

    def batwings(s, bone, skin, span=2.0, y=.5, z=3.0):
        for sx in (-1, 1):
            j = V((sx * .28, y, z))
            s.on("WingL" if sx > 0 else "WingR", j)
            k = span / 2
            W = j + V((sx * .75 * k, .15, .85 * k))
            tips = [W + V((sx * 1.35 * k, .3, .1 * k)), W + V((sx * 1.2 * k, .34, -.75 * k)), W + V((sx * .62 * k, .3, -1.35 * k)), j + V((sx * .1, .12, -.75 * k))]
            s.limb([j, (j + W) / 2 + V((sx * .05, 0, .1)), W], [.11, .1, .1], bone, 9, 3)
            with s.at(aim(W, (0, .1, 1))):
                s.lathe([(.09, 0), (.06, .14), (.003, .34)], Mat("#F4E8C8", "paint"), 7)
            for t in tips[:3]:
                s.limb([W, (W + t) / 2 + V((sx * .06, 0, .08)), t], [.075, .055, .018], bone, 7, 3)
            out = [W]
            for a, b in zip(tips, tips[1:]):
                out += [a, a * .7 + b * .3 + (W - (a + b) / 2) * .16, (a + b) / 2 + (W - (a + b) / 2) * .22, a * .3 + b * .7 + (W - (a + b) / 2) * .16]
            out += [tips[-1], j]
            n = len(out)
            c = sum(out, V((0, 0, 0))) / n + V((0, .1, 0))
            up_, vs = V((0, .035, 0)), []
            vs = [p - up_ for p in out] + [p + up_ for p in out] + [c - up_, c + up_]
            fs = []
            for i in range(n):
                q = (i + 1) % n
                fs += [(2 * n, i, q), (2 * n + 1, n + q, n + i), (i, n + i, n + q, q)]
            s.emit(vs, fs, skin, True)

    def tail(s, mat, pts, r, tip=None):
        s.on("Tail", pts[0])
        s.limb(pts, r, mat, 12, 4, (0, 0, 1))
        if tip:
            d = V(pts[-1]) - V(pts[-2])
            with s.at(aim(pts[-1], d)):
                tip()

    def jetpack(s, body, tank, flame="#FF9A2E", nozzle=GUN):
        s.on("Body")
        s.box((1.0, .42, 1.15), body, tr(0, .72, 2.72), .12, 3)
        s.box((.5, .1, .4), nozzle, tr(0, .96, 2.95), .04)
        for sx in (-1, 1):
            with s.at(tr(sx * .52, .86, 2.02)):
                s.lathe([(.16, 0), (.27, .06), (.27, .95), (.24, 1.12), (.12, 1.26), (.002, 1.3)], tank, 18)
                s.ring((0, 0, .3), .275, .035, nozzle, seg=18, tseg=6)
                s.ring((0, 0, .85), .275, .035, nozzle, seg=18, tseg=6)
                s.lathe([(.13, .05), (.17, -.05), (.25, -.24), (.21, -.25), (.12, -.08)], nozzle, 16)
                s.lathe([(.19, -.22), (.15, -.4), (.06, -.72), (.002, -.9)], Mat(flame, "glow"), 12)
                s.lathe([(.1, -.24), (.08, -.4), (.002, -.62)], Mat("#FFF3C0", "glow"), 10)
        for sx in (-1, 1):  # sangles
            s.limb([(sx * .42, .5, 3.25), (sx * .44, .1, 3.36), (sx * .46, s.front_y(sx * .46, 2.95, .03), 3.0), (sx * .5, s.front_y(sx * .5, 2.4, .03), 2.4)], .07, BLACK, 8, 4, squash=.5)

    def scarf(s, mat, tails=True, z=3.42, side=1):
        s.on("Body")
        s.ring((0, -.02, z), .5, .17, mat, (0, .12, 1), 22, 10, (1, .95))
        s.ell((side * .32, -.46, z - .1), (.19, .15, .18), mat, 12, 8)
        if tails:
            s.on("Cape", (side * .3, .4, z))
            for k, (dx, ln) in enumerate(((.25, 1.9), (-.12, 1.5))):
                pts = [(side * .25, .38, z), (side * (.35 + dx), .85, z + .05), (side * (.5 + dx * 1.6), .85 + ln * .5, z - .2), (side * (.55 + dx * 2.2), .7 + ln, z + .02)]
                s.limb(pts, [.14, .2, .24, .2], mat, 10, 5, (1, 0, 0), .28)

    def crown(s, mat=GOLD, gem="#E4284A", r=.72, z=.82, h=.52, n=7, M=None, glow=True):
        with s.at(M or Matrix()):
            rows, k = [], n * 4
            for hh, rr, spikes in ((0, r - .07, 0), (0, r, 0), (.16, r + .02, 0), (.2, r + .02, 1), (.2, r - .05, 1), (0.02, r - .07, 0)):
                row = []
                for i in range(k):
                    a = 2 * PI * i / k
                    q = (1, .45, 0, .45)[i % 4]
                    R = rr + (.12 * q * spikes)
                    row.append(V((R * math.sin(a), -R * math.cos(a), z + hh + spikes * q * h)))
                rows.append(row)
            s.grid(rows, mat, True, False, False, False)
            s.ring((0, 0, z + .04), r + .01, .055, mat, seg=k, tseg=6)
            for i in range(n):
                a = 2 * PI * i / n
                s.ell((math.sin(a) * (r + .13), -math.cos(a) * (r + .13), z + .24 + h), .075, mat, 8, 6)
                b = a
                with s.at(tr(math.sin(b) * (r + .02), -math.cos(b) * (r + .02), z + .17) @ rz(b)):
                    s.ell((0, 0, 0), (.1, .06, .12), Mat(gem if i % 2 == 0 else "#3E8BFF", "gem"), 8, 6, 1.4, False)

    def halo(s, mat, r=.78, z=1.5, y=.1, t=.07, tilt=.18):
        s.ring((0, y, z), r, t, mat, (0, tilt, 1), 32, 8)

    def orbs(s, pts, mat, r=.22, core=None):
        s.on("Orbit", (0, 0, 0))
        for p in pts:
            s.ell(p, r, mat, 14, 9)

    def star(s, mat, r=.5, t=.16, n=5, k=.45, M=None):
        out = [((r if i % 2 == 0 else r * k) * math.sin(PI * i / n), (r if i % 2 == 0 else r * k) * math.cos(PI * i / n)) for i in range(2 * n)]
        s.plate(out, t, mat, (M or Matrix()) @ tr(0, t / 2, 0), .04)

    def horn(s, base, d1, d2, r, mat, seg=10):
        b = V(base)
        s.limb([b, b + V(d1), b + V(d1) + V(d2)], [r, r * .7, .012], mat, seg, 5)

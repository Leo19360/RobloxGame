# Figurines hors du gacha normal (même atelier que les pilotes : pilotkit.py, pilotbody.py).
#   npc     : les personnages à qui on parle (mécano des crochets, chef de chantier, coach de la corde, peintre de l'atelier)
#   neon    : les 5 pilotes de l'œuf néon (œuf payant)
#   galaxie : les 5 pilotes de l'œuf galaxie (œuf payant)
#   pass    : les pilotes du pass de combat
#   blender.exe -b --python blender/pilotkit.py -- --set=npc --make --sheet=planche.png
from pilotkit import *
from pilotbody import *
from pilots import visor, P_, Z


# ====================================================================== accessoires
def cap(f, mat, brim, back=False, M=None, button=None):
    """Casquette : calotte et visière (back : à l'envers)."""
    with f.at(M or tr(0, .03, .2) @ rx(-.08)):
        f.lathe([(.93, -.08), (1.0, -.05), (1.02, .08), (.99, .32), (.85, .6), (.52, .8), (.002, .87)], mat, 26, sc(.97, 1.02, 1))
        f.ell((0, 0, .87), (.09, .09, .055), button or brim, 10, 6)
        rows, n = [], 14
        for i in range(n + 1):
            a = (i / n * 2 - 1) * 1.0
            e = .66 * max(0.0, math.cos(a * 1.5)) ** .7 + .02
            p = V((.95 * math.sin(a), -1.0 * math.cos(a), 0))
            q = p + V((math.sin(a) * .3, -1, -.2)) * e
            rows.append([p + V((0, .1, .05)), q + V((0, 0, .03)), q - V((0, 0, .04)), p + V((0, .1, -.05))])
        with f.at(rz(PI) if back else Matrix()):
            f.grid(rows, brim, True, True, True, True)


def hardhat(f, mat, M=None):
    """Casque de chantier : dôme, bord, trois nervures."""
    with f.at(M or tr(0, .02, .24) @ rx(-.1)):
        f.lathe([(.93, -.06), (1.0, -.02), (1.02, .14), (.97, .42), (.79, .7), (.44, .88), (.002, .93)], mat, 28, sc(.98, 1.04, 1))
        f.lathe([(.95, -.05), (1.17, -.08), (1.19, -.03), (1.0, .05)], mat, 28, tr(0, -.1, 0) @ sc(.98, 1.14, 1))
        prof = [(0, .93), (.44, .88), (.79, .7), (.97, .42), (1.02, .14), (1.03, -.05)]  # hauteur du dôme selon le rayon
        for x in (-.3, 0, .3):
            pts = []
            for i in range(13):
                y = (i / 12 * 2 - 1) * (.93 if x == 0 else .86)
                q = math.hypot(x / .98, y)
                z = next(a[1] + (b[1] - a[1]) * (q - a[0]) / (b[0] - a[0]) for a, b in zip(prof, prof[1:]) if q <= b[0])
                pts.append((x, y * 1.04, z + .02))
            f.limb(pts, [.03] + [.07] * 11 + [.03], mat, 8, 1)


def grapple(f, mat, trim, k=1.0, n=3, turn=.3):
    """Grappin : tige, crocs recourbés, anneau ; origine = la prise, Z vers le haut."""
    f.limb([(0, 0, -.45 * k), (0, 0, 1.0 * k)], .08 * k, mat, 10, 1)
    f.ring((0, 0, -.62 * k), .18 * k, .06 * k, trim, (0, 1, 0), 16, 8)
    f.lathe([(.1 * k, .8 * k), (.19 * k, .88 * k), (.19 * k, 1.08 * k), (.1 * k, 1.16 * k)], trim, 14)
    for i in range(n):
        with f.at(rz(2 * PI * i / n + turn)):
            f.limb([(0, 0, 1.0 * k), (0, -.3 * k, 1.24 * k), (0, -.68 * k, 1.08 * k), (0, -.8 * k, .72 * k), (0, -.7 * k, .42 * k)],
                   [.09 * k, .11 * k, .1 * k, .075 * k, .01], mat, 9, 5)


def overalls(f, mat, z1=2.72, strap=None, buckle=GOLD, x=.42):
    """Salopette : bavette autour du tronc et bretelles."""
    f.wrap(1.45, z1, .05, mat, 7)
    for sx in (-1, 1):
        f.limb([(sx * x, f.front_y(sx * x, z1 - .08, .06), z1 - .08), (sx * (x + .04), f.front_y(sx * (x + .04), 3.05, .05), 3.05), (sx * (x + .02), 0, 3.42),
                (sx * x, .46, 3.1), (sx * (x - .1), .56, z1 - .08)], .095, strap or mat, 8, 4, squash=.5)
        f.ell((sx * x, f.front_y(sx * x, z1 - .1, .11), z1 - .1), (.09, .05, .09), buckle, 10, 6)


def side_stripe(x, c):
    return L(lambda P: (P[:, 0] > x).astype(float), c)


# ====================================================================== PERSONNAGES
def meca():
    """Le mécano : salopette gris anthracite tachée, marinière, barbe rousse, casquette à l'envers, un grappin à la main."""
    f = P_("pnj_meca", "#454C60", "#F2F2F6", skin=1)
    grease = [L(spots(.62, .26, 2.0), dark("#454C60", .45)), L(both(band(2, 2.2, 2.55), absband(0, 0, .27), front), "#FF8A1E")]
    ov = f.suit.plus(*grease)
    shirt = Mat("#F4F4F8", "cloth", [L(stripes(2, .24, .42), "#2F62B5")])
    f.torso(shirt, 1.16, 1.22)
    overalls(f, ov, strap=Mat("#FF8A1E", "leather"), buckle=STEEL)
    leather = Mat("#6B4630", "leather")
    f.belt(leather, STEEL, 1.95, .2, .1, pouches=(.62, -.62))
    f.on("Body")
    f.limb([(.72, .3, 1.95), (.8, .42, 1.6), (.72, .46, 1.2)], [.1, .17, .13], Mat("#E0463A", "cloth"), 8, 4, squash=.4)  # chiffon rouge
    f.box((.34, .06, .3), Mat("#E8740C"), tr(0, f.front_y(0, 2.36, .07), 2.36), .02)
    for k, c in ((-.06, STEEL), (.06, Mat("#FFB02E", "paint"))):  # clé et tournevis dans la poche
        f.limb([(k, f.front_y(k, 2.4, .1), 2.36), (k * 1.3, f.front_y(k, 2.6, .12), 2.68)], .035, c, 8, 1)
    f.legs(ov, leather, Mat("#D9BC82"), feet=((.52, 0, .3), (-.5, 0, -.25)), r=(.42, .37, .29), pads=Mat("#3A3D4C", "rubber"))
    f.neck()
    glove = Mat("#3A3D4C", "leather")
    f.arm(1, "flex", "fist", shirt, glove, Mat("#FFB02E"), bare=None)
    f.held(1, ry(.2), tr(0, 0, .1))
    grapple(f, STEEL, Mat("#FF8A1E", "paint"), 1.05)
    f.arm(-1, "hip", "fist", shirt, glove, Mat("#FFB02E"))
    f.head((0, .05, .05))
    f.face("#3F8A4A", "#A8521F", "happy", "grin")
    ginger = Mat("#C8642A", "leather", [L(stripes(0, .12, .32, 2, .2), "#A84E1C")])
    f.beard(ginger, .22)
    f.moustache(ginger, .4, .12, .11)
    f.hair(ginger, (1.1, 1.0, -.55), -.35)
    cap(f, Mat("#FF8A1E", "cloth", [L(absband(0, 0, .03), "#D96A08")]), Mat("#3A3D4C", "cloth"), True, tr(0, .05, .22) @ rx(-.16), Mat("#3A3D4C"))
    f.limb([f.pt(direction(-.42, .46), .04), f.pt(direction(0, .5), .05), f.pt(direction(.42, .46), .04)], .045, Mat("#3A3D4C", "rubber"), 8, 3)  # sangle de la casquette
    return f


def chef():
    """Le chef de chantier : casque jaune, gilet orange à bandes, plan roulé sous le bras, il montre la base."""
    f = P_("pnj_chef", "#FF7A1E", "#FFD23A", skin=2)
    plaid = Mat("#3E74C4", "cloth", [L(stripes(0, .3, .22), "#2B569C"), L(stripes(2, .3, .22), "#2B569C")])
    f.torso(plaid, 1.12, 1.18)
    sil = "#F1F5C4"
    vest = Mat("#FF7A1E", "cloth", [L(band(2, 1.98, 2.14), sil), L(band(2, 2.42, 2.58), sil), L(lambda P: ((np.abs(np.abs(P[:, 0]) - .5) < .085) & (P[:, 2] > 2.58)).astype(float), sil),
                                    L(both(front, absband(0, 0, .03)), "#B84E0C")])
    f.wrap(1.62, 3.2, .06, vest, 9, .02)
    f.belt(Mat("#5B3B26", "leather"), STEEL, 1.74, .18, .1, pouches=(.62,))
    f.on("Body")  # mètre à ruban
    f.box((.3, .16, .3), Mat("#FFD23A", "paint"), tr(-.6, f.front_y(-.6, 1.74, .14), 1.7) @ rz(-.4), .07)
    f.legs(Mat("#38465F", "cloth", [L(spots(.8, .2, 3.0), "#2C384E")]), Mat("#B9803F", "leather"), Mat("#E8D7B2"), feet=((.52, 0, .28), (-.5, -.06, -.2)), r=(.42, .37, .29))
    f.neck()
    glove = Mat("#E9C27A", "leather")
    f.arm(-1, ((1.85, -.55, 3.3), (.3, .3, -1), (0, 0, 1)), "point", plaid, glove, Mat("#C99A4E", "leather"))
    f.arm(1, "hold", "fist", plaid, glove, Mat("#C99A4E", "leather"))
    f.held(1, rx(.1), ry(-.42))  # plan roulé
    blue = Mat("#2F7BE6", "cloth", [L(stripes(2, .16, .16), "#CFE4FF")])
    f.lathe([(.002, -.85), (.16, -.85), (.17, -.8), (.17, 1.05), (.16, 1.1), (.09, 1.1), (.09, .95), (.002, .95)], blue, 16)
    f.ring((0, 0, -.35), .185, .035, Mat("#E0342E", "rubber"), (0, 0, 1), 16, 6)
    f.ring((0, 0, .75), .185, .035, Mat("#E0342E", "rubber"), (0, 0, 1), 16, 6)
    f.head((-.02, -.05, -.18))
    f.face("#5B4326", "#7A756D", "happy", None)
    grey = Mat("#9A958C", "leather")
    f.moustache(grey, .5, .06, .15)
    f.hair(grey, (1.1, 1.0, -.55), -.38)
    hardhat(f, Mat("#FFCB1F", "paint", [L(both(front, disc(0, .34, .17)), "#FFFFFF"), L(both(front, disc(0, .34, .11)), "#FF7A1E")]))
    return f


def coach():
    """Le coach du tir à la corde : débardeur rouge, bandeau, sifflet, gros biceps."""
    f = P_("pnj_coach", "#E0322E", "#FFFFFF", skin=3)
    f.torso(f.suit.plus(L(both(absband(0, .72, 9)), "#FFFFFF"), L(band(2, 1.4, 1.9), "#23242E")), 1.24, 1.16)
    bolt = [(.18, 1.1), (-.36, .1), (-.06, .1), (-.24, -.9), (.4, .28), (.08, .28), (.42, 1.1)]
    f.badge([(x * .42, z * .34) for x, z in bolt], Mat("#FFD23A", "paint"), 0, 2.36, .06)
    f.belt(Mat("#FFFFFF", "cloth"), None, 1.86, .12, .05)
    pant = Mat("#23242E", "cloth", [L(lambda P: (P[:, 0] > .74).astype(float), "#FFFFFF")])
    f.legs(pant, Mat("#F6F6FA", "leather"), Mat("#E0322E"), feet=((.56, 0, .3), (-.56, 0, -.3)), toe=Mat("#E0322E"), sole=Mat("#23242E", "rubber"), r=(.44, .39, .29))
    f.neck()
    for sx, p in ((1, "hip"), (-1, "flex")):
        f.arm(sx, p, "fist", f.skin, f.skin, Mat("#FFFFFF", "cloth", [L(band(2, .02, .1), "#E0322E")]), r=(.39, .37, .25), bare=f.skin)
        f.ell((sx * .94 * f.w, -.02, 3.1), (.45, .42, .42), f.skin, 14, 8)
    f.on("Body")
    f.ring((0, -.02, 3.44), .52, .15, Mat("#FFFFFF", "cloth", [L(stripes(0, .2, .2), "#D8DCE8")]), (0, .1, 1), 22, 10)  # serviette
    for sx in (-1, 1):
        f.limb([(sx * .42, -.42, 3.4), (sx * .52, f.front_y(sx * .5, 3.0, .08), 3.0), (sx * .5, f.front_y(sx * .5, 2.62, .08), 2.62)], [.14, .16, .15], Mat("#FFFFFF", "cloth", [L(band(2, 2.7, 2.78), "#E0322E")]), 10, 4, squash=.45)
    f.limb([(-.2, f.front_y(-.2, 3.2, .1), 3.2), (0, f.front_y(0, 2.8, .1), 2.82), (.2, f.front_y(.2, 3.2, .1), 3.2)], .025, Mat("#FFD23A", "rubber"), 6, 5)  # sifflet
    y = f.front_y(0, 2.75, .16)
    f.box((.24, .12, .13), STEEL, tr(-.05, y, 2.76), .04)
    f.lathe([(.002, -.08), (.12, -.08), (.12, .08), (.002, .08)], STEEL, 14, tr(.1, y, 2.72) @ rx(PI / 2))
    f.head((-.02, .04, .06))
    f.face("#3A2416", "#1D120D", "happy", "grin")
    dk = Mat("#1D1410", "leather", [L(spots(.09, .4, 1.0), "#33231A")])
    f.beard(dk, .05)
    f.hair(dk, (1.02, .95, -.42), -.2, (.92, .97, 1.0))
    f.strap(Mat("#E0322E", "cloth", [L(lambda P: (np.abs(P[:, 0]) < .12).astype(float), "#FFFFFF")]), .46, None, .1, .4, -.0)
    f.patch(f.pt, [direction(a, .46 + e) for a, e in ((-.1, -.1), (.1, -.1), (.1, .1), (-.1, .1))], Mat("#FFFFFF"), .05, .02, 2)
    return f


def peintre():
    """La peintre de l'atelier : salopette blanche couverte de taches, pistolet à peinture, cheveux cyan et rose."""
    f = P_("pnj_peintre", "#F4F4F8", "#28D0E0", skin=0)
    splat = f.suit.plus(L(spots(.55, .3, 1.0), "#FF4FA0"), L(spots(.62, .26, 5.0), "#28D0E0"), L(spots(.66, .24, 9.0), "#FFD23A"), L(spots(.7, .2, 13.0), "#8C5BFF"))
    tee = Mat("#3A3D4C")
    f.torso(tee, .95, .97)
    overalls(f, splat, 2.7, None, Mat("#FF4FA0", "paint"), .36)
    f.belt(Mat("#3A3D4C", "leather"), STEEL, 1.95, .17, .1)
    f.on("Body")
    for x, c in ((.56, "#FF4FA0"), (-.56, "#28D0E0"), (-.34, "#FFD23A")):  # bombes à la ceinture
        with f.at(tr(x, f.front_y(x, 1.95, .2), 1.72) @ rz(x)):
            f.lathe([(.002, 0), (.12, 0), (.13, .04), (.13, .36), (.07, .43), (.05, .43), (.05, .52), (.002, .52)], Mat("#F4F4F8", "paint", [L(band(2, .08, .3), c), L(band(2, .43, .6), c)]), 14)
    f.legs(splat, Mat("#FF4FA0", "leather"), Mat("#3A3D4C"), feet=((.46, 0, .25), (-.44, -.1, -.15)), pads=Mat("#3A3D4C", "rubber"))
    f.neck()
    glove = Mat("#28D0E0", "leather")
    f.arm(1, "hip", "fist", tee, glove, Mat("#FF4FA0"))
    f.arm(-1, ((1.3, -.7, 3.25), (.9, .4, -.7), (0, 0, 1)), "fist", tee, glove, Mat("#FF4FA0"))
    f.held(-1, rz(.25), tr(0, 0, 0))  # pistolet à peinture : canon vers l'avant, godet dessus
    f.box((.17, .24, .52), Mat("#3A3D4C", "rubber"), tr(0, .04, .02), .05)
    f.lathe([(.002, -.1), (.13, -.1), (.13, .55), (.09, .66), (.05, .74), (.002, .74)], STEEL, 14, tr(0, .22, .38) @ rx(PI / 2))
    f.lathe([(.1, 0), (.12, .06), (.27, .2), (.28, .62), (.24, .68), (.002, .7)], Mat("#FF4FA0", "paint", [L(band(2, .5, .8), "#FFFFFF")]), 16, tr(0, .02, .5))
    f.limb([(0, .1, -.22), (.06, .25, -.6), (.2, .5, -.85), (.42, .75, -.7)], .05, Mat("#FFD23A", "rubber"), 8, 5)
    f.on("Body")  # masque autour du cou
    f.ell((0, -.56, 3.4), (.3, .2, .2), Mat("#5B6272", "rubber"), 14, 8)
    for sx in (-1, 1):
        f.lathe([(.002, 0), (.15, 0), (.16, .08), (.13, .13), (.002, .13)], Mat("#FF4FA0", "paint"), 14, tr(sx * .26, -.62, 3.36) @ rz(sx * .7) @ rx(PI / 2))
        f.limb([(sx * .28, -.48, 3.42), (sx * .5, -.05, 3.55), (sx * .2, .42, 3.55)], .045, BLACK, 6, 4)
    f.head((0, -.08, .14))
    f.face("#6A3FC0", "#1F8FA0", "happy", "grin", lashes=True)
    hair = Mat("#28D0E0", "leather", [L(grad(2, .1, -.55), "#FF4FA0"), L(stripes(0, .16, .25, 2, .2), "#1FB4C8")])
    f.hair(hair, (1.0, 1.0, -.58), -.72)
    for a in (-.42, -.12, .2, .48):  # frange
        f.lock([direction(a - .06, .95) * .96, direction(a, .6) * 1.03, direction(a + .1, .34) * .99], [.14, .17, .02], hair, 8, .6)
    f.ell((0, .35, 1.12), (.38, .36, .34), hair, 14, 9)  # chignon, pinceau planté dedans
    f.limb([(-.5, .1, 1.05), (.52, .5, 1.42)], .045, Mat("#D9A05B", "leather"), 8, 1)
    f.limb([(.5, .49, 1.41), (.62, .54, 1.46), (.8, .6, 1.53)], [.07, .1, .01], Mat("#FFD23A", "leather"), 8, 3)
    f.goggles(Mat("#3A3D4C", "rubber"), Mat("#FFD23A", "paint", [L(glint, "#FFFFFF")]), .66, .25, .33, Mat("#FF4FA0", "rubber"), off=.05, tilt=.9)
    f.patch(f.fpt, [direction(.62 + .16 * math.cos(t), -.18 + .1 * math.sin(t * 1.0) + .03 * math.cos(3 * t)) for t in [k * 2 * PI / 12 for k in range(12)]], Mat("#FF4FA0", "flat"), .012, .01, 2, .02)
    return f


# ====================================================================== ŒUF NÉON (payant)
def px(f, rows, k, mats, M=None, t=.08):
    """Dessin en gros carrés, centré, de face : rows = lignes de texte, mats = {lettre: matière}."""
    h, w = len(rows), max(len(r) for r in rows)
    with f.at(M or Matrix()):
        for j, r in enumerate(rows):
            i = 0
            while i < len(r):
                n = 1
                while i + n < len(r) and r[i + n] == r[i]:
                    n += 1
                if r[i] in mats:
                    f.box((k * n, t, k), mats[r[i]], tr((i + n / 2 - w / 2) * k, 0, ((h - 1) / 2 - j) * k), .0)
                i += n


def annulus(f, r0, r1, t, mat, M=None, a0=0.0, a1=2 * PI, seg=40):
    """Anneau plat (axe Z), entier ou en arc de a0 à a1."""
    full = a1 - a0 > 2 * PI - 1e-3
    n = max(4, round(seg * (a1 - a0) / (2 * PI)))
    rows = []
    for i in range(n if full else n + 1):
        d = V((math.cos(a0 + (a1 - a0) * i / n), math.sin(a0 + (a1 - a0) * i / n), 0))
        rows.append([d * r0 - Z * t / 2, d * r1 - Z * t / 2, d * r1 + Z * t / 2, d * r0 + Z * t / 2])
    with f.at(M or Matrix()):
        if full:
            f.emit([v for r in rows for v in r], [(i * 4 + k, i * 4 + (k + 1) % 4, (i + 1) % n * 4 + (k + 1) % 4, (i + 1) % n * 4 + k) for i in range(n) for k in range(4)], mat, False)
        else:
            f.grid(rows, mat, True, True, True, False)


def blocks(size, share, seed=0.0):
    """Neige d'écran : carrés tirés au hasard (share = part allumée)."""
    def m(P):
        h = np.sin(np.floor(P[:, 0] / size + seed) * 12.99 + np.floor(P[:, 2] / size + seed) * 78.23 + seed * 3.1) * 43758.55
        return (h - np.floor(h) < share).astype(float)
    return m


def pixel():
    """Pixel : un vieux téléviseur pour tête, un sourire en gros carrés, une manette géante entre les mains."""
    f = P_("pixel", "#4A35B5", "#39E6FF")
    cy, pk, ye, gr = Mat("#39E6FF", "glow"), Mat("#FF4FA0", "glow"), Mat("#FFE14D", "glow"), Mat("#6BFF7A", "glow")
    suit = f.suit.plus(L(lambda P: ((np.abs((P[:, 0] / .27) % 1 - .5) > .44) | (np.abs((P[:, 2] / .27) % 1 - .5) > .44)).astype(float), "#7560EA"))
    arm_ = f.suit.plus(L(stripes(2, .27, .13), "#7560EA"))
    dk = Mat("#241A5E", "rubber")
    f.torso(suit, 1.05, 1.03)
    f.belt(dk, None, 1.86, .18)
    f.on("Body")
    px(f, [".X.X.", "XXXXX", "XXXXX", ".XXX.", "..X.."], .1, {"X": pk}, tr(0, f.front_y(0, 3.0, .05), 3.02), .08)
    f.legs(arm_, Mat("#FF4FA0", "leather"), Mat("#39E6FF"), feet=((.52, 0, .28), (-.52, 0, -.28)), sole=WHITE, r=(.44, .4, .31), big=1.05)
    f.neck(dk)
    glove = Mat("#F6F6FA", "leather")
    for sx in (1, -1):
        f.arm(sx, ((.98, -.95, 2.38), (.9, .35, -.5), (0, 0, 1)), "fist", arm_, glove, Mat("#FF4FA0"))
    f.on("Body")  # manette
    with f.at(tr(0, -1.24, 2.38) @ rx(-.42)):
        sh = Mat("#EDEFF8", "paint", [L(lambda P: (P[:, 2] < -.12).astype(float), "#CDD3E8")])
        f.box((1.62, .3, .68), sh, None, .13, 3)
        for sx in (-1, 1):
            f.ell((sx * .78, .02, -.2), (.3, .2, .46), sh, 14, 9, 2.4, True, ry(-sx * .25))
        px(f, [".X.", "XXX", ".X."], .13, {"X": Mat("#2A2C3A", "rubber")}, tr(-.5, -.17, .04), .08)
        for (x, z), m in zip(((.5, .2), (.5, -.12), (.34, .04), (.66, .04)), (ye, gr, cy, pk)):
            f.ell((x, -.17, z), (.085, .06, .085), m, 10, 6)
        f.box((.46, .06, .3), Mat("#151A3A", "paint", [L(glint, "#5AC8FF")]), tr(0, -.15, .1), .03)
        for sx in (-1, 1):
            f.lathe([(.11, 0), (.13, .03), (.1, .08), (.002, .09)], Mat("#2A2C3A", "rubber"), 12, tr(sx * .22, -.15, -.2) @ rx(PI / 2))
    f.head((0, -.07, .14))
    shell = Mat("#FFC23A", "paint", [L(lambda P: (P[:, 2] < -.55).astype(float), "#F09A22")])
    f.box((2.08, 1.3, 1.7), shell, tr(0, .1, .12), .26, 3)
    f.box((1.5, .55, 1.2), Mat("#F09A22", "paint", [L(stripes(2, .2, .4), "#C97A14")]), tr(0, .92, .1), .18, 2)
    f.box((1.82, .16, 1.44), Mat("#33364A", "rubber"), tr(0, -.56, .12), .07, 2)
    f.ell((0, -.6, .12), (.8, .13, .6), Mat("#141A40", "paint", [L(stripes(2, .1, .4), "#1C2560"), L(glint, "#6A7BE8")]), 22, 12, 4.5)
    for sx in (-1, 1):
        px(f, ["XX", "XX", "XX"], .125, {"X": cy}, tr(sx * .34, -.74, .32), .08)
        px(f, ["XX"], .11, {"X": pk}, tr(sx * .58, -.71, -.03), .06)
    px(f, ["X.....X", "XX...XX", ".XXXXX."], .105, {"X": cy}, tr(0, -.735, -.14), .08)
    for sx in (-1, 1):  # antennes en V
        f.limb([(sx * .1, .15, .9), (sx * .62, .15, 1.72)], .045, STEEL, 8, 1)
        f.ell((sx * .64, .15, 1.76), .13, pk if sx > 0 else cy, 12, 8)
    f.ell((0, .15, .97), (.34, .3, .14), Mat("#33364A", "rubber"), 14, 7)
    for z, r in ((.45, .15), (.06, .11)):  # boutons
        f.lathe([(r, 0), (r, .09), (r * .7, .13), (.002, .13)], STEEL, 14, tr(1.02, -.12, z) @ ry(PI / 2))
    for k in range(4):
        f.box((.05, .5, .055), Mat("#33364A", "rubber"), tr(-1.04, -.05, .42 - .16 * k), .0)
    return f


def djderapage():
    """DJ Dérapage : casque audio géant, lunettes à égaliseur, vinyles aux épaules et un disque qui tourne sur le doigt."""
    f = P_("djderapage", "#5A2BC0", "#8CFF3C", skin=3)
    lime, mag = Mat("#8CFF3C", "glow"), Mat("#FF3CC8", "glow")
    ink = Mat("#14121C", "cloth")
    chev = L(lambda P: ((P[:, 2] - np.abs(P[:, 0]) * .55 > 2.2) & (P[:, 2] - np.abs(P[:, 0]) * .55 < 2.4)).astype(float), "#8CFF3C")
    jk = Mat("#5A2BC0", "leather", [chev, L(band(2, 1.6, 1.84), "#2A1060"), L(both(front, absband(0, 0, .29)), "#14121C")])
    sl = Mat("#5A2BC0", "leather", [L(band(2, .62, .78), "#8CFF3C")])
    groove = [L(lambda P: ((np.hypot(P[:, 0], P[:, 1]) / .07) % 1 < .35).astype(float), "#3A3848"), L(lambda P: (np.abs(np.arctan2(P[:, 1], P[:, 0]) % PI - .8) < .16).astype(float) * .5, "#6A6880")]

    def vinyl(r, label):
        f.lathe([(.002, -.03), (r * .96, -.03), (r, 0), (r * .96, .03), (r * .36, .032), (r * .34, .032)], Mat("#17151F", "paint", groove), 28)
        f.lathe([(r * .34, .0), (r * .34, .045), (.002, .045)], label, 18)
        f.lathe([(r * .34, .0), (r * .34, -.045), (.002, -.045)], label, 18, None)

    f.torso(ink, 1.04, 1.02)
    f.wrap(1.6, 3.24, .1, jk, 8, .03)
    f.on("Body")
    for sx in (-1, 1):
        f.limb([(sx * .29, f.front_y(sx * .29, z, .115), z) for z in (1.66, 2.0, 2.4, 2.8, 3.18)], .035, mag, 6, 2)
    for i, h in enumerate((2, 5, 3, 4)):  # égaliseur du tee-shirt
        for j in range(h):
            f.box((.1, .05, .075), mag if j == 4 else lime, tr(-.18 + .12 * i, f.front_y(0, 1.98 + j * .11, .07), 1.98 + j * .11), .0)
    f.limb([(-.42, f.front_y(-.42, 3.3, .08), 3.32), (-.2, f.front_y(-.2, 2.9, .13), 2.92), (0, f.front_y(0, 2.72, .15), 2.74), (.2, f.front_y(.2, 2.9, .13), 2.92), (.42, f.front_y(.42, 3.3, .08), 3.32)], .05, GOLD, 7, 4)
    with f.at(tr(0, f.front_y(0, 2.66, .2), 2.62) @ rx(PI / 2)):
        vinyl(.2, GOLD)
    f.collar(Mat("#2A1060", "leather"), .22, .52)
    f.legs(Mat("#25222F", "cloth", [L(lambda P: (P[:, 0] > .72).astype(float), "#8CFF3C")]), Mat("#F6F6FA", "leather"), Mat("#5A2BC0", "leather"), feet=((.62, -.18, .35), (-.56, .12, -.3)), sole=mag, r=(.48, .45, .37), toe=Mat("#8CFF3C"), big=1.06)
    f.neck()
    glove = Mat("#25222F", "leather")
    g = f.arm(1, ((1.62, -.3, 4.1), (1, .1, -.45), (-1, -.3, 0)), "point", sl, f.skin, Mat("#2A1060", "leather"))
    f.arm(-1, ((1.45, -.5, 2.75), (.7, .5, -.5), (0, -.4, 1)), "thumb", sl, glove, Mat("#2A1060", "leather"))
    for sx in (-1, 1):
        f.on("ArmL" if sx > 0 else "ArmR")
        with f.at(tr(sx * 1.08, -.02, 3.3) @ ry(sx * .72)):
            vinyl(.56, mag if sx > 0 else lime)
    tip = g @ V((.18, -.11, .52))
    f.on("Orbit", tip)
    with f.at(tr(tip) @ rx(.2) @ ry(.12)):
        vinyl(.78, mag)
    f.head((-.02, .08, .1))
    f.face("#3A2416", "#1D120D", "happy", "grin")
    dread = Mat("#231712", "leather", [L(stripes(2, .1, .4), "#3A2820"), L(lambda P: smooth(.52, .6, P[:, 2]), "#8CFF3C")])
    f.hair(Mat("#231712", "leather", [L(checker(.14, 0, 1), "#33231B")]), (1.05, 1.0, -.5), -.3, (.9, .95, .96))
    for k in range(15):  # tresses courtes
        a, e = 2.4 * k, 1.35 - .062 * k
        d = direction(a, e)
        if d.y < -.55:
            continue
        o = V((d.x, d.y, 0)) * .34
        f.limb([d * .88, d * 1.14 + o * .3, d * 1.18 + o + V((0, 0, -.12)), d * 1.14 + o * 1.25 + V((0, 0, -.38))], [.11, .13, .12, .08], dread, 7, 3, round_end=True)
    pt = head_pt((.9, .93, .9), .02, 2.3, -.9)
    f.patch(pt, oval(.98, .25, .08, 30, 3.4), Mat("#14121C", "paint", [L(glint, "#7A6AE0")]), .05, .05, 4, .12)
    for i, h in enumerate((1, 3, 2, 4, 3, 4, 2, 3, 1)):
        az = -.72 + .18 * i
        for j in range(h):
            e = -.06 + .085 * j
            f.patch(pt, [direction(az + a, e + b) for a, b in ((-.062, -.026), (.062, -.026), (.062, .026), (-.062, .026))], mag if j == 3 else lime, .14, .0, 1, .06)
    white = Mat("#F6F6FA", "paint")
    f.limb([(-1.06, .06, .1), (-1.04, .06, .62), (-.66, .06, 1.12), (0, .06, 1.3), (.66, .06, 1.12), (1.04, .06, .62), (1.06, .06, .1)], [.09, .1, .12, .13, .12, .1, .09], white, 10, 4, (0, 1, 0), .8)
    f.limb([(-.6, .06, 1.27), (0, .06, 1.44), (.6, .06, 1.27)], .04, lime, 6, 4)
    for sx in (-1, 1):
        with f.at(tr(sx * .9, .04, -.02) @ ry(sx * PI / 2)):
            f.lathe([(.4, -.04), (.5, .0), (.5, .12), (.42, .2)], Mat("#2A2C3A", "rubber"), 22)
            f.lathe([(.44, .1), (.46, .32), (.36, .4), (.002, .4)], white, 22)
            f.ring((0, 0, .4), .27, .05, lime if sx > 0 else mag, seg=20, tseg=6)
            f.lathe([(.14, .38), (.12, .45), (.002, .45)], Mat("#5A2BC0", "paint"), 12)
    return f


def laserlola():
    """Laser Lola : championne de roller, couettes de lumière, lunettes en étoile, ailes en rayons laser."""
    f = P_("laserlola", "#F7F4FF", "#FF4FA0", skin=2)
    pk, cy, ye = Mat("#FF4FA0", "glow"), Mat("#45E8FF", "glow"), Mat("#FFE14D", "glow")
    ink = Mat("#2B2350", "leather")
    vee = [L(lambda P: ((np.abs(P[:, 0]) * 1.1 + 3.32 - P[:, 2] > a) & (np.abs(P[:, 0]) * 1.1 + 3.32 - P[:, 2] < b) & (P[:, 1] < 0)).astype(float), c) for a, b, c in ((.5, .64, "#FF4FA0"), (.74, .84, "#45C8FF"))]
    f.torso(Mat("#F7F4FF", "paint", [L(grad(2, 2.9, 1.9), "#D5C2FF")] + vee), .9, .92)
    f.belt(ink, None, 2.04, .17)
    f.star(ye, .24, .08, 5, .48, tr(0, f.front_y(0, 2.04, .08), 2.04))
    n, rows = 40, []  # jupe de patineuse
    for z, r in ((1.36, 1.02), (1.4, 1.06), (1.66, .84), (1.97, .58)):
        q = .16 * max(0, 1.97 - z)
        rows.append([V(((r + q * math.cos(16 * PI * k / n)) * math.sin(2 * PI * k / n), -(r * .92 + q * math.cos(16 * PI * k / n)) * math.cos(2 * PI * k / n) + .04, z)) for k in range(n)])
    f.on("Body")
    f.grid(rows, Mat("#FF4FA0", "cloth", [L(grad(2, 1.95, 1.4), "#B04CFF"), L(band(2, 1.3, 1.45), "#45E8FF")]))
    feet, lift = ((.42, -.46, .1), (-.5, .52, -.42)), (.25, .66)
    f.legs(Mat("#2B2350", "paint", [L(lambda P: (P[:, 0] > .8).astype(float), "#FF4FA0")]), Mat("#F7F4FF", "leather"), Mat("#FF4FA0"), feet=feet, lift=lift, sole=ink, pads=Mat("#FF4FA0", "paint"), r=(.35, .31, .26), toe=Mat("#45C8FF"))
    f.on("Body")
    for (x, y, a), up in zip(feet, lift):  # rollers
        with f.at(tr(x, y, up) @ rz(a)):
            f.box((.1, 1.02, .12), STEEL, tr(0, -.17, -.03), .02)
            for k in range(4):
                f.lathe([(.002, -.075), (.1, -.075), (.135, -.04), (.135, .04), (.1, .075), (.002, .075)], cy if k % 2 else pk, 12, tr(0, -.58 + .275 * k, -.115) @ ry(PI / 2))
    f.neck()
    gl = Mat("#FF4FA0", "leather")
    sl = Mat("#F7F4FF", "paint", [L(band(2, .5, .6), "#45C8FF")])
    g = f.arm(1, ((1.25, -.4, 4.15), (1, .1, -.3), (-1, -.3, 0)), "point", sl, gl, Mat("#45C8FF"), r=(.25, .23, .19))
    a, d = g @ V((.18, -.11, .5)), (g.to_3x3() @ V((0, 0, 1))).normalized()
    f.limb([a, a + d * 1.75], [.06, .035], cy, 8, 1)
    f.ell(a, .13, Mat("#EFFFFF", "glow"), 10, 7)
    f.arm(-1, ((1.6, -.3, 2.7), (.5, .7, -.4), (0, -.6, 1)), "open", sl, gl, Mat("#45C8FF"), r=(.25, .23, .19))
    for sx in (-1, 1):  # ailes de rayons
        f.on("WingL" if sx > 0 else "WingR", (sx * .3, .5, 2.95))
        f.ell((sx * .3, .52, 2.95), (.2, .16, .3), ink, 12, 8)
        for k, (an, ln) in enumerate(((1.15, 2.1), (.78, 2.5), (.4, 2.45), (.02, 2.0), (-.36, 1.5))):
            q = V((sx * math.cos(an), .3, math.sin(an))).normalized()
            o = V((sx * .32, .56, 2.95)) + q * .2
            f.limb([o, o + q * ln * .5, o + q * ln], [.03, .085, .012], pk if k % 2 == 0 else cy, 7, 2, (0, 1, 0), .6)
    f.head((-.03, -.07, -.06))
    f.face("#2FA7C9", "#8A2A66", "happy", "grin", lashes=False)
    hair = Mat("#FF8CCB", "leather", [L(stripes(0, .14, .3, 2, .25), "#F060AE")])
    f.hair(hair, (.98, 1.0, -.6), -.45)
    for x, r in ((-.42, .15), (-.1, .18), (.25, .17), (.52, .14)):  # frange
        f.lock([direction(x - .08, .95) * .96, direction(x, .62) * 1.04, direction(x + .14, .4) * .99], [r * .8, r, .02], hair, 8, .6)
    for sx in (-1, 1):  # couettes de lumière
        f.ell((sx * .78, .2, .74), .2, ye, 12, 8)
        f.lock([(sx * .82, .22, .8), (sx * 1.32, .3, 1.12), (sx * 1.72, .42, .3), (sx * 1.62, .55, -.75)], [.14, .3, .27, .02], pk, 10, .75)
        f.lock([(sx * .86, .34, .78), (sx * 1.22, .5, .8), (sx * 1.4, .62, .1), (sx * 1.28, .7, -.5)], [.1, .2, .18, .02], cy, 8, .75)
    for sx in (-1, 1):  # lunettes en étoile
        p = f.fpt(direction(sx * .4, .06), .1)
        f.star(Mat("#FFE14D", "paint"), .43, .1, 5, .56, tr(p) @ rz(sx * .32) @ ry(sx * .1))
        f.star(Mat("#5A2BC0", "paint", [L(glint, "#FFFFFF"), L(grad(2, -.2, .3), "#FF4FA0")]), .3, .06, 5, .56, tr(p + direction(sx * .4, .06) * .1) @ rz(sx * .32) @ ry(sx * .1))
    f.limb([f.fpt(direction(-.1, .08), .12), f.fpt(direction(0, .12), .14), f.fpt(direction(.1, .08), .12)], .04, Mat("#FFE14D", "paint"), 6, 2)
    f.limb([f.fpt(direction(1.35, -.05), .1), f.fpt(direction(.9, -.42), .14), f.fpt(direction(.42, -.55), .12)], .03, ink, 6, 3)  # micro
    f.ell(f.fpt(direction(.4, -.54), .13), .075, ink, 8, 6)
    f.lathe([(.22, 0), (.24, .1), (.14, .16), (.002, .16)], ink, 16, tr(.88, .04, -.04) @ ry(PI / 2))
    return f


def hologramme():
    """Hologramme : un pilote de lumière projeté par un socle, lignes de balayage, ailes en panneaux."""
    f = P_("hologramme", "#2FB8F0", "#B9F6FF")
    g1 = Mat("#3CC8FF", "glass", alpha=.38)
    g2 = Mat("#8FEBFF", "glass", alpha=.62)
    cy, hot = Mat("#25BFFF", "glow"), Mat("#DDFBFF", "glow")
    dk = Mat("#2A3048", "metal")
    f.sections(None, 1.0, 1.0)
    f.on("Body", (0, 0, 1.6))
    f.lathe([(1.22, 0), (1.34, .05), (1.34, .2), (1.12, .3), (.82, .34), (.72, .26), (.002, .24)], dk, 30)
    f.ring((0, 0, .31), .98, .05, cy, seg=32, tseg=6)
    f.lathe([(.68, .2), (.68, .27), (.002, .28)], hot, 24)
    for k in range(6):  # griffes du projecteur
        with f.at(rz(PI / 6 + k * PI / 3)):
            f.limb([(0, -1.2, .16), (0, -1.36, .34), (0, -1.2, .56)], [.12, .1, .03], dk, 8, 3)
    f.loft([(.3, .6, .6, 0, 0, 2), (.7, .36, .34, 0, 0, 2), (1.1, .4, .34, 0, 0, 2.1), (1.5, .62, .45, 0, 0, 2.3)], g2, 24, 3)
    f.loft(f.secs[::2], g1, 24, 1)
    for z, r in ((.5, .47), (.72, .36), (.94, .365), (1.16, .43), (1.36, .54)):
        f.ring((0, 0, z), r, .02, cy, seg=24, tseg=5, squash=(1, .9))
    for z in (1.62, 1.9, 2.18, 2.46, 2.74, 3.02, 3.26):
        f.wrap(z, z + .04, .025, cy, 3, 0, .0, 24)
    f.plate([(a * .36, 2.72 + b * .36) for a, b in ((.18, 1.1), (-.42, .05), (-.08, .05), (-.24, -.95), (.46, .3), (.1, .3), (.46, 1.1))], .07, hot, None, .0, fn=lambda v: (v.x, f.front_y(v.x, v.z, .05) + v.y, v.z))
    for sx, p, h in ((1, ((1.45, -.6, 3.05), (.7, .4, -.6), (0, -.4, 1)), "open"), (-1, ((1.3, -.25, 4.1), (1, .1, -.3), (-1, -.3, 0)), "point")):
        f.arm(sx, p, h, g1, g2, cy)
        S = V((sx * .86, 0, 3.06))
        f.ring(S + V((sx * .08, 0, .05)), .37, .025, hot, (sx * .5, 0, 1), 20, 5)
    f.on("Orbit", f.grips[1] + V((0, -.05, .55)))  # petite voiture projetée au-dessus de la main
    with f.at(tr(f.grips[1] + V((0, -.05, .5))) @ rx(.12)):
        f.loft([(-.02, .3, .52, 0, 0, 4), (.14, .3, .54, 0, 0, 4), (.18, .24, .42, 0, .04, 4)], g2, 16, 1)
        f.loft([(.16, .23, .28, 0, .06, 3.5), (.33, .17, .18, 0, .08, 3.5)], cy, 14, 1)
        for x in (-1, 1):
            for y in (-.3, .3):
                f.lathe([(.002, -.05), (.12, -.05), (.12, .05), (.002, .05)], hot, 10, tr(x * .3, y, .0) @ ry(PI / 2))
    f.on("Body")
    f.ring((0, 0, 3.45), .5, .04, hot, seg=24, tseg=6)
    f.limb([(0, .02, 3.3), (0, 0, 3.75)], .28, g2, 14, 1)
    f.head((-.03, .03, .05))
    pt = head_pt((.98, 1.04, 1.0), .16)
    f.pt = pt
    o = oval(1.12, .36, .06, p=2.6)
    f.shell(pt, o, g1, 10, (0, 1, .12), .05)
    f.loop([pt(d, .01) for d in o], .045, hot, 6)
    f.patch(pt, oval(1.1, .345, .06, p=2.6), Mat("#1B5FE0", "glass", alpha=.25), -.02, .05, 4, .05)
    for sx in (-1, 1):  # regard et sourire
        f.patch(pt, [direction(sx * a, e) for a, e in ((.2, .0), (.34, -.05), (.56, .02), (.58, .16), (.38, .22), (.22, .15))], hot, .07, .02, 2, .04)
    for e in (.52, .78, 1.05, -.42, -.62):  # lignes de balayage du casque
        f.loop([pt(direction(2 * PI * k / 28, e), .012) for k in range(28)], .017, cy, 5)
    f.ridge(hot, .06, .1, .55, 2.7)
    for sx in (-1, 1):
        with f.at(aim(pt(direction(sx * 1.32, .05), -.02), (sx, -.12, 0))):
            f.ring((0, 0, .03), .2, .035, hot, seg=18, tseg=6)
    for sx in (-1, 1):  # ailes : panneaux hexagonaux
        f.on("WingL" if sx > 0 else "WingR", (sx * .3, .5, 2.95))
        prev = V((sx * .32, .5, 2.95))
        for x, z, r in ((1.3, 3.85, .56), (2.1, 4.35, .42), (2.15, 3.45, .5), (1.4, 2.8, .44), (2.1, 2.55, .34)):
            c = V((sx * x, .62 + .12 * x, z))
            q = [(r * math.sin(PI / 3 * k), r * math.cos(PI / 3 * k)) for k in range(6)]
            M = tr(c) @ rz(sx * .22)
            f.plate([(a * .92, b * .92) for a, b in q], .05, Mat("#3CC8FF", "glass", alpha=.5), M, .0)
            with f.at(M):
                f.loop([(a, -.02, b) for a, b in q for _ in (0,)], .04, cy, 5)
            f.limb([prev, c - V((sx * r * .8, 0, 0))], .025, hot, 5, 1)
            prev = c
    f.on("Halo", (0, .7, 4.5))
    for k in range(3):
        a = 2 * PI * k / 3
        annulus(f, 1.55, 1.66, .05, cy if k else hot, tr(0, .95, 4.5) @ rx(PI / 2), a, a + 1.45, 44)
    return f


def leglitch():
    """Le Glitch : une silhouette découpée en tranches décalées, capuche, écran de neige, un bras qui part en cubes."""
    f = P_("leglitch", "#191A26", "#19F0FF")
    cy, mg, wh = Mat("#19F0FF", "glow"), Mat("#FF2A8C", "glow"), Mat("#F6FAFF", "glow")
    snow = [L(blocks(.17, .16, 1.3), "#2C2E44"), L(blocks(.17, .05, 7.7), "#4A4E78")]
    bk = Mat("#191A26", "leather", snow)
    f.sections(None, 1.04, 1.02)
    f.on("Body", (0, 0, 1.6))
    for z0, z1, dx in ((1.42, 1.82, 0), (1.84, 2.1, .2), (2.12, 2.52, -.12), (2.54, 2.76, .26), (2.78, 3.42, 0)):
        rows = []
        for i in range(5):
            z = z0 + (z1 - z0) * i / 4
            a, b, cx, cy_, p = f.sec_at(z)
            rows.append((z, a + .03, b + .03, cx + dx, cy_, p + .4))
        f.loft(rows, bk, 24, 1)
        if dx:  # images fantômes cyan et rose de chaque côté
            for m, s_ in ((cy, -1), (mg, 1)):
                f.loft([(z + (.035 if i == 0 else -.035 if i == 4 else 0), a * .97, b * .9, cx + s_ * .15, c, p) for i, (z, a, b, cx, c, p) in enumerate(rows)], m, 20, 1)
    f.belt(Mat("#2C2E44", "metal"), None, 1.98, .1, .0)
    f.legs(bk, Mat("#23253A", "leather", snow), cy, feet=((.58, 0, .3), (-.58, 0, -.3)), sole=mg, r=(.42, .38, .3))
    f.on("Body")
    for x, z, w_, m in ((.95, 1.05, .34, cy), (-.98, .82, .3, mg), (.9, .5, .26, mg), (-.92, 1.34, .24, cy)):
        f.box((w_, .3, .06), m, tr(x, -.05, z), .0)
    f.arm(1, ((1.55, -.5, 2.6), (.6, .7, -.2), (0, -.4, 1)), "open", bk, Mat("#23253A", "leather"), cy, (Mat("#2C2E44", "metal"), cy, 1.1), claws=Mat("#19D8E8", "paint"))
    # bras droit : intact jusqu'au coude, puis des cubes qui s'envolent
    S = V((-.9, 0, 3.06))
    f.on("ArmR", S)
    E = V((-1.5, -.25, 3.0))
    f.ell(S, (.35, .35, .35), bk, 14, 8)
    f.pad(S, -1, Mat("#2C2E44", "metal"), mg, 1.1)
    f.limb([S, (S + E) / 2, E], [.32, .3, .28], bk, 14, 2)
    import random
    R = random.Random(7)
    for k in range(17):
        t = k / 16
        c = E + V((-.12 - 1.0 * t, -.12 - .25 * t, .06 + .85 * t * t)) + V([R.uniform(-1, 1) * (.1 + .3 * t) for _ in range(3)])
        s_ = .3 * (1 - t) + .1
        f.box((s_, s_, s_), (bk, cy, bk, mg)[k % 4], tr(c), .0 if k % 2 else .02, 1, False)
    f.on("Orbit", (0, 0, 3))
    for k in range(9):
        a, r = k * .7 + .3, 1.85 + .25 * (k % 3)
        s_ = .1 + .05 * (k % 4)
        f.box((s_, s_, s_), (cy, mg, wh)[k % 3], tr(r * math.sin(a), -r * math.cos(a) * .85, 1.3 + .42 * ((k * 5) % 9)), .0)
    f.neck(bk)
    f.on("Cape", (0, .42, 3.25))  # bandes de cape de longueurs inégales
    for k in range(9):
        x = -.84 + .21 * k
        ln = (2.1, 2.7, 1.7, 2.55, 2.9, 2.2, 2.75, 1.9, 2.45)[k]
        y = .52 + .1 * math.sin(k * 1.9)
        f.box((.19, .07, ln), bk, tr(x * 1.12, y + .28, 3.22 - ln / 2) @ rx(.16), .0)
        f.box((.19, .075, .1), cy if k % 2 else mg, tr(x * 1.12, y + .28 + ln * .08, 3.2 - ln) @ rx(.16), .0)
    f.head((.05, 0, 0))
    m = head_pt((.88, .92, .93), .04, 2.6)
    f.patch(m, oval(1.3, .95, -.08), Mat("#0C0D16", "flat", [L(blocks(.075, .3, .4), "#2A2D42"), L(blocks(.075, .1, 3.3), "#8A90B8"), L(blocks(.075, .05, 5.1), "#19F0FF"), L(blocks(.075, .05, 9.4), "#FF2A8C")]), .0, .02, 6)
    for sx in (-1, 1):
        M = tr(m(direction(sx * .4, .12), .05)) @ rz(sx * .3)
        px(f, ["X.X", ".X.", "X.X"], .135, {"X": wh}, M, .07)
        px(f, ["X.X", ".X.", "X.X"], .135, {"X": cy if sx < 0 else mg}, M @ tr(sx * .05, .03, -.04), .05)
    M = tr(m(direction(0, -.4), .06))
    px(f, ["XX..XX..", "..XX..XX"], .1, {"X": wh}, M, .06)
    hood = head_pt((1.08, 1.12, 1.12), 0, 2.3, -1.0, lambda v, d: v + V((0, .3 * max(0, d.y) * max(0, d.z), .12 * max(0, d.z) ** 3)))
    o = oval(.95, .82, -.05, 40, 3.2)
    f.shell(hood, o, bk, 10, (0, 1, .5), .2)
    f.loop([hood(d, .02) for d in o], .055, cy, 6)
    f.on("Flame", (0, 0, 4.5))  # barres de brouillage : elles tremblent vite
    for x, z, w_, m_ in ((-1.05, 5.1, .75, cy), (1.12, 4.85, .62, mg), (-1.1, 4.3, .5, mg), (1.08, 4.12, .8, cy), (-.9, 5.45, .4, wh), (.85, 5.5, .55, cy), (1.2, 3.75, .3, wh)):
        f.box((w_, .5, .075), m_, tr(x, .05, z), .0)
    f.on("Halo", (0, .85, 4.6))  # cadres d'écran cassés
    for side, m_, gap, rot in ((1.62, cy, .35, 0.0), (1.84, mg, -.3, .22)):
        with f.at(tr(0, .9 + .06 * (rot > 0), 4.6) @ ry(rot)):
            for k in range(4):
                with f.at(ry(k * PI / 2)):
                    f.box((side * 1.15, .06, .075), m_, tr(gap * (.5 if k % 2 else 1), 0, side), .0)
                    f.box((side * .3, .06, .075), wh if k == 1 else m_, tr(-side * .8, 0, side + .12), .0)
    return f

# ====================================================================== ŒUF GALAXIE (payant)
def nebula(*cols, k=1.5):
    """Nuages de gaz colorés et semis d'étoiles, à poser sur un fond sombre."""
    out = [L(lambda P, i=i: np.clip(noise3(P * (k + .35 * i) + 3.7 * i) * 1.15 - .12, 0, 1), c) for i, c in enumerate(cols)]
    return out + [L(spots(.23, .2, 2.0), "#FFFFFF"), L(spots(.4, .15, 6.0), "#FFE9B8")]


def martien():
    """Martien Marcel : un Martien en marcel, béret et moustache, qui sert le café sur une soucoupe volante."""
    f = P_("martien", "#F6F4EE", "#E5483A", skin="#7ED957")
    sk = f.skin.plus(L(spots(.42, .24, 3.0), "#55B83E"))
    f.torso(sk, 1.0, 1.0, [(1.42, .54, .46, 0, 0, 2.3), (1.7, .78, .64, 0, -.06, 2.3), (2.05, .86, .74, 0, -.1, 2.3), (2.45, .84, .66, 0, -.07, 2.4),
                           (2.9, .84, .5, 0, 0, 2.5), (3.2, .7, .45, 0, .02, 2.4), (3.42, .4, .36, 0, .02, 2)])
    tank = Mat("#F6F4EE", "cloth", [L(stripes(0, .13, .22), "#D9D5C8"), L(band(2, 2.93, 3.2), "#C9C4B4")])
    f.wrap(1.62, 2.98, .045, tank, 8)
    f.on("Body")
    for sx in (-1, 1):  # bretelles du marcel
        f.limb([(sx * .42, f.front_y(sx * .42, 2.9, .05), 2.9), (sx * .47, f.front_y(sx * .47, 3.2, .06), 3.2), (sx * .46, 0, 3.42), (sx * .46, .42, 3.2), (sx * .42, .52, 2.85)], .13, Mat("#F6F4EE", "cloth"), 9, 4, squash=.35)
    tr_ = Mat("#5A4A9C", "cloth", [L(stripes(0, .2, .12), "#4A3B86")])
    f.legs(tr_, Mat("#D8432F", "cloth", [L(checker(.2, 0, 2), "#A82A20"), L(checker(.2, 1, 2), "#F2B63C")]), Mat("#F4E3C4"), feet=((.56, -.02, .35), (-.56, -.02, -.35)), sole=Mat("#6B4630", "rubber"), r=(.45, .4, .32))
    f.belt(Mat("#6B4630", "leather"), GOLD, 1.7, .17, .06)
    f.neck(sk)
    # bras droit sur la hanche, torchon à l'épaule
    f.arm(-1, "hip", "fist", sk, sk, sk, r=(.27, .24, .2))
    towel = Mat("#FFFFFF", "cloth", [L(lambda P: (((P[:, 2] / .3) % 1 < .28) | (np.abs(P[:, 0]) > .72)).astype(float), "#E5483A")])
    f.on("Body")
    f.limb([(-.76, -.62, 2.3), (-.78, -.56, 2.8), (-.8, -.34, 3.3), (-.8, .02, 3.47), (-.8, .4, 3.25), (-.78, .56, 2.75)], .2, towel, 10, 4, squash=.24)
    # bras gauche : la soucoupe tourne au-dessus des doigts
    f.arm(1, ((1.68, -.5, 2.95), (.7, .2, -.9), (0, -.4, 1)), "open", sk, sk, sk, r=(.27, .24, .2))
    c = f.grips[1] + V((.02, -.05, .62))
    f.on("Orbit", c)
    with f.at(tr(c)):
        f.lathe([(.002, -.14), (.26, -.14), (.66, -.02), (.72, .03), (.66, .07), (.34, .13), (.002, .13)], Mat("#C9D3E4", "metal"), 26)
        f.ring((0, 0, .03), .71, .045, Mat("#E5483A", "paint"), seg=26, tseg=6)
        for k in range(8):
            a = 2 * PI * k / 8
            f.ell((.52 * math.cos(a), .52 * math.sin(a), -.07), .065, Mat("#7DFFB0", "glow"), 8, 5)
        f.lathe([(.12, -.14), (.3, -.42), (.002, -.42)], Mat("#7DFFB0", "glass", alpha=.62), 14)
        cup = Mat("#FFFFFF", "paint", [L(band(2, .3, .36), "#5A4A9C")])
        f.lathe([(.15, .13), (.2, .17), (.25, .42), (.22, .43), (.2, .36), (.002, .36)], cup, 18)
        f.lathe([(.205, .36), (.205, .385), (.002, .385)], Mat("#5B3420", "flat"), 16)
        f.ring((.27, 0, .3), .09, .032, cup, (0, 1, 0), 14, 6)
        f.limb([(-.03, 0, .42), (.06, .02, .56), (-.05, 0, .7), (.03, 0, .86)], [.03, .045, .035, .006], WHITE, 7, 4)
    # tête : large mâchoire, yeux au bout de deux tiges, béret, moustache
    f.head((0, 0, .1))
    r = (.98, .86, .82)
    f.ell((0, 0, -.08), r, sk.plus(L(lambda P: np.clip(1.3 - np.hypot((np.abs(P[:, 0]) - .55) / .2, (P[:, 2] + .05) / .13), 0, 1) * (P[:, 1] < 0) * .8, "#F2A24E")), 26, 16, 2.3)
    q = head_pt(r, 0, 2.3, -.95)
    f.fpt = lambda d, off=0.0: q(d, off) + V((0, 0, -.08))
    w_ = .46
    arc = [(w_ * (k / 5 - 1), 0) for k in range(11)]
    out = [direction(a, -.3 + .1 * (a / w_) ** 2) for a, _ in arc] + [direction(-a, -.3 - .36 * (1 - (a / w_) ** 2) + .1 * (a / w_) ** 2) for a, _ in arc[1:-1]]
    f.patch(f.fpt, out[::-1], Mat("#6E1F2A", "flat", [L(lambda P: (P[:, 2] > -.36).astype(float), "#FFFFFF"), L(lambda P: (P[:, 2] < -.5).astype(float), "#F0727A")]), .02, .0, 3, .05)
    f.ell(f.fpt(direction(0, -.05), .03), (.16, .14, .14), Mat("#55B83E", "skin"), 12, 8)
    f.moustache(Mat("#2A1E38", "leather"), .46, .2, .12, -.2)
    for sx in (-1, 1):
        f.limb([(sx * .34, -.2, .5), (sx * .4, -.3, .85), (sx * .47, -.32, 1.14)], [.15, .12, .12], sk, 10, 3)
        with f.at(tr(sx * .49, -.36, 1.34) @ rz(sx * .12)):
            f.ell((0, 0, 0), .31, Mat("#FFFFFF", "paint", [L(disc(-sx * .02, 0, .17), "#F2A024"), L(disc(-sx * .02, 0, .17, .15), "#9C5A10"), L(disc(-sx * .02, 0, .095), "#16161E"), L(disc(.05, .07, .05), "#FFFFFF")], w=1.8), 18, 12)
            f.ell((0, .07, .07), (.325, .3, .3), sk, 16, 10)
        f.lock([(sx * .92, .05, -.02), (sx * 1.18, .1, .12), (sx * 1.36, .12, .4)], [.17, .15, .02], sk, 9, .5)
    with f.at(tr(.1, .22, .68) @ ry(.22) @ rx(-.12)):
        f.ell((0, 0, .06), (.78, .72, .2), Mat("#E5483A", "cloth"), 24, 10)
        f.ring((0, 0, -.06), .56, .08, Mat("#B52A20", "cloth"), seg=24, tseg=7)
        f.limb([(0, 0, .22), (.03, 0, .36)], [.05, .035], Mat("#B52A20", "cloth"), 7, 1)
    return f


def crescent(R, k=.8, up=.34, n=18):
    """Contour d'un croissant de lune, pointes vers le haut."""
    a0 = math.acos((R * R + up * up - (R * k) ** 2) / (2 * R * up)) if R * k + up > R else .5
    out = [(R * math.sin(t), R * math.cos(t)) for t in (a0 + (2 * PI - 2 * a0) * i / n for i in range(n + 1))]
    b0 = math.atan2(R * math.sin(a0), R * math.cos(a0) - up)
    return out + [(R * k * math.sin(t), up + R * k * math.cos(t)) for t in (-b0 - (2 * PI - 2 * b0) * i / n for i in range(1, n))]


def comtesse():
    """Comtesse Nébula : robe de bal en nuage de gaz, chignon en galaxie, grand col et masque de velours."""
    f = P_("nebula", "#3B1E7A", "#FF7AD0", skin="#EBCBF5")
    neb = nebula("#8A3AD8", "#FF5FB4", "#3F7BFF")
    au = Mat("#FFD58A", "metal")
    pink, ice = Mat("#FF86D6", "glow"), Mat("#FFF1C8", "glow")
    f.torso(Mat("#3B1E7A", "paint", [L(both(front, absband(0, 0, .2)), "#7A35C8"), L(both(front, absband(0, .2, .235)), "#FFD58A")]), .84, .9)
    n, rows = 48, []  # robe aux plis en spirale, traîne derrière
    for z, r in ((.04, 1.5), (.09, 1.55), (.36, 1.36), (.8, 1.1), (1.25, .84), (1.7, .6), (2.03, .5)):
        w_ = .12 * max(0, 1 - z / 1.9)
        row = []
        for k in range(n):
            t = 2 * PI * k / n
            q = w_ * math.cos(9 * t + 2.4 * z)
            back = .4 * max(0, -math.cos(t)) ** 2 * max(0, 1 - z / 1.6)
            row.append(V(((r + q) * math.sin(t), -(r * .9 + q) * math.cos(t) + .05 + back, z + .05 * math.cos(9 * t) * (z < .2))))
        rows.append(row)
    f.grid(rows, Mat("#2A1260", "cloth", [L(grad(2, .9, .0), "#FF6CBE")] + neb))
    for k in range(9):  # étoiles de l'ourlet
        a = -1.9 + k * .475
        with f.at(rz(a) @ tr(0, -1.28, .42) @ rx(-.42)):
            f.star(ice, .13 if k % 2 else .18, .05, 4, .34)
    for k in range(7):  # corolle de satin à la taille
        a = -2.1 + k * .7
        with f.at(tr(.5 * math.sin(a), -.46 * math.cos(a), 2.03) @ rz(a) @ rx(.5)):
            f.plate([(-.2, .02), (.2, .02), (.3, -.34), (.17, -.6), (0, -.76), (-.17, -.6), (-.3, -.34)], .06, Mat("#C44FD0", "cloth", [L(grad(2, -.1, -.75), "#FF9ADB")]), tr(0, .03, 0), .02)
    f.belt(au, None, 2.05, .12, .05)
    f.neck()
    f.ring((0, -.02, 3.52), .37, .045, au, seg=22, tseg=7)
    f.ell((0, -.4, 3.42), (.09, .05, .12), Mat("#FF4FA8", "gem"), 8, 6, 1.5, False)
    gl = Mat("#5A2BB8", "leather", nebula("#8A3AD8", k=2.2))
    sl = Mat("#EBCBF5", "skin")
    puff = Mat("#C44FD0", "cloth", [L(grad(2, -.2, .3), "#FF9ADB")])
    g = f.arm(1, ((1.42, -.5, 2.95), (.7, .3, -.7), (0, -.4, 1)), "open", sl, gl, au, r=(.24, .22, .18))
    f.on("ArmL")
    f.ell((.8, 0, 3.02), (.36, .36, .34), puff, 14, 9)
    c = f.grips[1] + V((.05, -.05, .62))
    f.on("Orbit", c)  # galaxie miniature
    with f.at(tr(c) @ rx(.45)):
        f.ell((0, 0, 0), (.15, .15, .1), ice, 12, 8)
        for k in range(3):
            pts = [(.62 * t * math.cos(2 * PI * k / 3 + 3.4 * t), .62 * t * math.sin(2 * PI * k / 3 + 3.4 * t), 0) for t in (.12, .3, .5, .7, .86, 1.0)]
            f.limb(pts, [.08, .09, .075, .055, .035, .008], pink if k else Mat("#6FA0FF", "glow"), 7, 3, (0, 0, 1), .8)
    f.arm(-1, ((1.32, -.62, 3.0), (.8, .4, -.6), (0, -.4, 1)), "fist", sl, gl, au, r=(.24, .22, .18))
    f.on("ArmR")
    f.ell((-.8, 0, 3.02), (.36, .36, .34), puff, 14, 9)
    f.held(-1, ry(-.12), rx(.08))  # masque de bal au bout de sa baguette
    f.limb([(0, 0, -.5), (0, 0, .95)], .035, au, 7, 1)
    m = [(0, .06), (.16, .13), (.36, .16), (.62, .34), (.55, .02), (.44, -.17), (.24, -.2), (.08, -.1), (0, -.02)]
    f.plate([(x, z) for x, z in m] + [(-x, z) for x, z in m[-2:0:-1]], .07, Mat("#7A2AC8", "cloth", [L(lambda P: ((np.hypot((np.abs(P[:, 0]) - .27) / .13, P[:, 2] / .07)) < 1).astype(float), "#140A2C"), L(lambda P: ((np.hypot((np.abs(P[:, 0]) - .27) / .17, P[:, 2] / .1)) < 1).astype(float) * ((np.hypot((np.abs(P[:, 0]) - .27) / .13, P[:, 2] / .07)) >= 1), "#FFD58A")]), tr(0, .03, 1.12), .02)
    f.star(ice, .12, .05, 4, .34, tr(0, -.06, 1.24))
    # grand col en éventail
    f.on("Body")
    rows, n = [], 25
    for i in range(n):
        a = PI * .42 + (2 * PI - PI * .84) * i / (n - 1)
        s_ = math.sin(PI * i / (n - 1)) ** .5
        sc_ = .09 * abs(math.sin(6 * PI * i / (n - 1)))
        lo, hi = V((.46 * math.sin(a), -.44 * math.cos(a), 3.3)), V(((.8 + .55 * s_) * math.sin(a), -(.62 + .5 * s_) * math.cos(a), 3.42 + (1.2 + sc_) * s_))
        md = lo.lerp(hi, .55) + V((0, 0, -.12))
        o = V((math.sin(a), -math.cos(a), 0)) * .035
        rows.append([lo, md, hi, hi + o, md + o, lo + o])
    f.grid(rows, Mat("#4A1F9C", "cloth", [L(lambda P: smooth(3.7, 4.6, P[:, 2]) * .9, "#FF7AD0")] + nebula("#8A3AD8", k=2.0)), True, True, True)
    f.limb([r[2] + V((0, 0, .02)) for r in rows], .035, au, 6, 1)
    f.head((-.03, .05, .06), .95)
    f.face("#8A4FE0", "#5A2E9A", "sly", "smirk", lashes=True)
    hair = Mat("#4A1FA0", "leather", [L(grad(2, .5, 2.2), "#FF7AD0")] + nebula("#8A3AD8", "#FF5FB4", k=2.0))
    f.hair(hair, (.92, 1.05, -.62), -.55, (.93, .98, .95))
    for sx in (-1, 1):  # mèches qui encadrent le visage
        f.lock([direction(sx * .05, 1.0) * .98, direction(sx * .55, .62) * 1.07, direction(sx * 1.0, .05) * 1.05, direction(sx * .92, -.55) * 1.08], [.18, .21, .16, .02], hair, 9, .7)
        f.limb([f.fpt(direction(sx * 1.45, -.3), .06), f.fpt(direction(sx * 1.45, -.3), .06) + V((0, 0, -.3))], .02, au, 5, 1)
        f.star(ice, .1, .05, 4, .34, tr(f.fpt(direction(sx * 1.45, -.3), .06) + V((0, 0, -.38))))
    pts, rad = [], []  # chignon : spirale qui monte
    for k in range(26):
        t = k / 25
        a = 2 * PI * 2.6 * t + .8
        R_ = .5 * (1 - t) ** .8 + .02
        pts.append((R_ * math.sin(a), .16 - R_ * math.cos(a), .8 + 1.35 * t))
        rad.append(.3 * (1 - t) ** .7 + .03)
    f.limb(pts, rad, hair, 10, 2, round_end=True)
    f.ell((0, .16, .95), (.5, .5, .3), hair, 16, 9)
    f.star(ice, .2, .07, 4, .3, tr(.02, .16, 2.36))
    with f.at(tr(0, -.7, .78) @ rx(-.2)):  # diadème : croissant de lune
        f.plate([(x * .34, z * .34) for x, z in crescent(1.0, .82, .36)], .08, au, tr(0, .04, 0), .02)
        f.star(ice, .11, .06, 4, .34, tr(0, -.03, .1))
    return f


def supernova():
    """Supernova : une armure sombre qui éclate, la lumière d'une étoile dessous, des ondes de choc autour."""
    f = P_("supernova", "#241F4A", "#FFB52E")
    hot, sun, mag = Mat("#FFF3C4", "glow"), Mat("#FFA21F", "glow"), Mat("#FF3E8A", "glow")
    pl = Mat("#2C2760", "metal", [L(grad(2, 1.4, 3.4), "#4A3FA0")])
    ed = Mat("#FFC24A", "metal")
    f.sections(None, 1.06, 1.04)
    f.w = 1.06
    f.on("Body", (0, 0, 1.6))
    f.loft([(z, a * .93, b * .93, cx, cy, p) for z, a, b, cx, cy, p in f.secs[::2]], sun, 20, 1)
    for z0, z1, o in ((1.42, 1.66, .05), (1.75, 2.02, .03), (2.11, 2.34, .04)):
        f.wrap(z0, z1, o, pl, 4)
    for sx in (-1, 1):  # deux plastrons écartés par l'explosion
        out = [(.13, 3.26), (.62, 3.24), (.86, 2.98), (.84, 2.62), (.6, 2.44), (.3, 2.47), (.42, 2.8), (.12, 3.0)]
        out = [(sx * x, z) for x, z in out][::sx]
        f.plate(out, .16, pl, None, .04, fn=lambda v: (v.x * 1.02, f.front_y(v.x, v.z, .03) + v.y, v.z), cuts=1)
        f.plate([(sx * x, z) for x, z in ((.16, 3.24), (.8, 3.2), (.92, 2.6), (.4, 2.45), (.16, 2.5))][::-sx], .14, pl, None, .04, fn=lambda v: (v.x * 1.02, -f.front_y(v.x, v.z, .03) - v.y, v.z), cuts=1)
    c = V((0, f.front_y(0, 2.8, .06), 2.76))  # le cœur
    f.star(hot, .42, .16, 4, .3, tr(c))
    f.star(sun, .3, .13, 4, .36, tr(c + V((0, .02, 0))) @ ry(PI / 4))
    f.legs(pl, pl, ed, feet=((.56, -.14, .3), (-.56, .1, -.3)), sole=sun, pads=ed, lift=(.42, .28), r=(.4, .35, .28))
    f.on("Flame", (0, 0, .5))  # jets sous les bottes
    for x, y, up in ((.56, -.2, .42), (-.56, .04, .28)):
        f.lathe([(.2, .0), (.17, -.14), (.05, -.42), (.002, -.5)], sun, 10, tr(x, y - .08, up + .02))
        f.lathe([(.11, .0), (.09, -.12), (.002, -.32)], hot, 8, tr(x, y - .2, up + .02))
    for sx in (-1, 1):
        f.arm(sx, ((1.62, -.45, 2.95 if sx > 0 else 3.25), (.5, .7, -.4), (0, -.5, 1)), "open", pl, Mat("#1C1838", "leather"), ed, (pl, ed, 1.2, Mat("#FFC24A", "metal")))
        g = f.grips[sx] + V((sx * .3, -.12, .32))
        f.ell(g, .2, hot, 12, 8)
        for k in range(5):  # boule de plasma
            a = 2 * PI * k / 5 + .3
            with f.at(tr(g) @ ry(a)):
                f.lathe([(.1, .1), (.05, .3), (.003, .5 if k % 2 else .38)], sun, 6)
    f.on("Body")
    f.ring((0, 0, 3.42), .5, .1, ed, seg=22, tseg=7)
    f.neck(sun)
    f.head((-.05, 0, .04))
    f.full(Mat("#2C2760", "metal", [L(cracks(2.4, .06, 1.0), "#FFA21F")]), Mat("#FFE9A0", "glow"), ed, open_=(1.12, .36, .04), chin=.24)
    for sx in (-1, 1):  # regard sombre sur la visière brûlante
        f.patch(f.pt, [direction(sx * a, e) for a, e in ((.16, -.02), (.34, -.07), (.62, .1), (.4, .1))], Mat("#7A1E10", "flat"), .06, .02, 2, .03)
    f.on("Flame")
    for k, (x, y, h, r, m) in enumerate(((0, -.2, 1.0, .24, hot), (0, .15, 1.5, .3, sun), (.3, .25, 1.15, .24, sun), (-.3, .25, 1.15, .24, sun), (0, .6, 1.35, .28, mag), (.42, .6, .9, .2, mag), (-.42, .6, .9, .2, mag))):
        z = 5.2 - .1 * abs(x) - .12 * max(0, y)
        f.lock([(x, y, z), (x * 1.25, y + .1, z + h * .4), (x * 1.6, y + .42, z + h * .75), (x * 1.5, y + .95, z + h)], [r * .8, r, r * .6, .01], m, 9, .75)
    f.on("Halo", (0, .75, 3.1))  # l'explosion dans le dos
    for k in range(14):
        a = 2 * PI * k / 14 + .11
        ln = (2.75, 1.9, 2.3, 1.75)[k % 4]
        with f.at(tr(0, .8, 3.1) @ ry(a)):
            f.lathe([(.05, .75), (.16, 1.15), (.003, ln)], (sun, mag)[k % 2], 6, sc(1, .5, 1), False)
    f.on("Orbit", (0, 0, 2.5))  # onde de choc et éclats d'armure
    for k in range(3):
        a = 2 * PI * k / 3
        annulus(f, 1.72, 1.86, .05, mag if k == 1 else sun, tr(0, 0, 1.95) @ rx(.1), a, a + 1.5, 44)
    import random
    R = random.Random(5)
    for k in range(9):
        a, r = k * .72 + .2, 1.95 + .22 * (k % 3)
        s_ = .13 + .05 * (k % 3)
        with f.at(tr(r * math.sin(a), -r * math.cos(a) * .9, 1.35 + .37 * ((k * 4) % 9)) @ rz(R.uniform(0, 6)) @ rx(R.uniform(0, 3))):
            f.plate([(-s_, -s_ * .6), (s_ * .3, -s_), (s_ * 1.2, s_ * .2), (s_ * .1, s_)], .08, pl if k % 3 else ed, None, .02)
    return f


def saturne():
    """Seigneur Saturne : une planète à bandes pour tête, ses anneaux autour, une armure royale et un sceptre-lune."""
    f = P_("saturne", "#4B2E86", "#FFC77A", skin="#F0C080")
    au = Mat("#FFC24A", "metal")
    vio = Mat("#4B2E86", "metal", [L(grad(2, 1.4, 3.4), "#7A52C8")])
    amb = Mat("#FFE58A", "glow")

    def gas(a, b, c, k=1.0):
        return [L(lambda P: smooth(-.1, .3, np.sin(P[:, 2] * 8.5 * k + noise3(P * 1.3 * k) * 1.2)), a), L(lambda P: smooth(.55, .8, np.sin(P[:, 2] * 14 * k + 1.3 + noise3(P * 1.7 * k) * 1.1)), b),
                L(lambda P: smooth(.75, .95, np.sin(P[:, 2] * 5.5 * k + 2.6 + noise3(P * 1.1 * k) * .8)), c)]
    f.torso(Mat("#33205E", "leather"), 1.2, 1.12)
    f.wrap(2.3, 3.24, .1, vio, 7)
    f.on("Body")
    c = V((0, f.front_y(0, 2.78, .12), 2.78))  # médaillon : planète à anneau
    f.ell(c, (.25, .16, .25), Mat("#F0C080", "gem", gas("#D98E4A", "#FFE9C0", "#B86A34", 3.0)), 16, 10)
    annulus(f, .32, .46, .04, au, tr(c) @ ry(.35) @ rx(.3), seg=28)
    for sx in (-1, 1):
        f.limb([(sx * .24, f.front_y(sx * .24, 3.2, .13), 3.2), (sx * .62, f.front_y(sx * .62, 2.95, .13), 2.95), (sx * .78, f.front_y(sx * .78, 2.5, .13), 2.5), (sx * .4, f.front_y(sx * .4, 2.33, .13), 2.33)], .045, au, 7, 4)
    f.belt(au, None, 2.12, .2, .09)
    f.ell((0, f.front_y(0, 2.12, .1), 2.12), (.17, .1, .17), Mat("#C04AD8", "gem"), 8, 6, 1.5, False)
    for k in range(8):  # basques d'armure
        a = -2.45 + k * .7
        with f.at(tr(.8 * math.sin(a), -.58 * math.cos(a), 2.04) @ rz(a) @ rx(-.24)):
            f.plate([(-.27, 0), (.27, 0), (.31, -.5), (0, -.74), (-.31, -.5)], .08, vio if k % 2 else Mat("#F0C080", "paint", gas("#D98E4A", "#FFE9C0", "#B86A34", 1.6)), tr(0, .04, 0), .025)
            f.limb([(-.31, -.05, -.5), (0, -.05, -.74), (.31, -.05, -.5)], .035, au, 6, 1)
    f.legs(Mat("#33205E", "leather"), vio, au, feet=((.68, 0, .3), (-.68, 0, -.3)), sole=GUN, pads=au, r=(.45, .4, .33), big=1.12)
    f.cape("#2A1656", "#FFB866", w0=.95, w1=1.65, y1=1.35, z1=.16, amp=.16, waves=4, layers=[L(lambda P: spots(.12, .28, 3.0)(P) * (P[:, 1] > .5), "#FFE9C0"), L(lambda P: (P[:, 2] < .07).astype(float), "#FFC24A")])
    for sx in (-1, 1):
        f.arm(sx, ((1.6, -.55, 2.95), (.7, .4, -.6), (0, -.4, 1)) if sx > 0 else ((1.45, -.62, 2.6), (.8, .5, -.4), (0, -.4, 1)), "open" if sx > 0 else "fist", Mat("#33205E", "leather"), Mat("#33205E", "leather"), au, r=(.34, .32, .26))
        S = V((sx * 1.16, 0, 3.16))  # épaulières : deux petites planètes
        f.ell(S, (.5, .5, .46), Mat("#F0C080", "paint", gas("#D98E4A", "#FFE9C0", "#B86A34", 1.8)) if sx > 0 else Mat("#B98AE8", "paint", gas("#8A5AC8", "#E8D0FF", "#6A3AA8", 1.8)), 18, 12)
        annulus(f, .56, .74, .05, au, tr(S) @ ry(sx * .5) @ rx(.12), seg=30)
    f.on("Orbit", f.grips[1] + V((.05, -.05, .72)))  # lune tenue en lévitation
    c = f.grips[1] + V((.05, -.05, .72))
    f.ell(c, .27, Mat("#7FC8FF", "gem", [L(lambda P: smooth(.0, .4, noise3(P * 6)), "#3C6AE0"), L(lambda P: smooth(.5, .7, noise3(P * 8 + 3)), "#FFFFFF")]), 16, 10)
    for k in range(2):
        annulus(f, .4, .46, .04, amb, tr(c) @ rx(.35), PI * k, PI * k + 2.2, 26)
    f.held(-1, ry(-.06), rx(.06))  # sceptre
    f.limb([(0, 0, -2.3), (0, 0, 1.75)], .07, au, 9, 1)
    for z in (-.55, .55, 1.6):
        f.lathe([(.08, -.07), (.13, 0), (.08, .07)], Mat("#4B2E86", "metal"), 12, tr(0, 0, z))
    f.plate([(x * .62, z * .62) for x, z in crescent(1.0, .8, .36, 22)], .14, au, tr(0, .07, 2.32), .035)
    f.ell((0, 0, 2.5), .24, Mat("#E07AF0", "gem"), 12, 8, 1.5, False)
    f.on("Body")
    f.collar(au, .22, .56)
    f.neck(Mat("#33205E", "leather"))
    # tête
    f.head((.02, 0, 0), 1.04)
    r = (1.02, 1.0, 1.0)
    f.ell((0, 0, .06), r, Mat("#F0C080", "paint", gas("#D98E4A", "#FFE9C0", "#B86A34") + [L(lambda P: np.clip(1.6 - np.hypot((P[:, 0] - .55) / .16, (P[:, 2] - .48) / .1), 0, 1) * (P[:, 1] < 0), "#C8543A")], w=1.4), 30, 18)
    q = head_pt(r, 0, 2.0, -1.0)
    f.pt = f.fpt = lambda d, off=0.0: q(d, off) + V((0, 0, .06))
    for sx in (-1, 1):  # yeux d'ambre sous des sourcils d'or
        f.patch(f.pt, [direction(sx * a, e) for a, e in ((.16, .0), (.34, -.06), (.6, .03), (.62, .14), (.38, .13), (.17, .06))], amb, .03, .02, 2, .05)
        f.limb([f.pt(direction(sx * .1, .1), .05), f.pt(direction(sx * .38, .22), .1), f.pt(direction(sx * .72, .33), .05)], [.06, .085, .02], au, 8, 3)
    cloud = Mat("#FFF0D0", "leather", [L(stripes(0, .16, .35, 2, .3), "#F0C080")])
    f.moustache(cloud, .56, .14, .14, -.24)
    for x, ln, r_ in ((0, 1.2, .24), (.24, 1.0, .2), (-.24, 1.0, .2), (.46, .75, .17), (-.46, .75, .17)):  # barbe de nuages
        o = f.pt(direction(x * 1.1, -.62), -.02)
        f.lock([o, o + V((x * .3, -.14, -ln * .35)), o + V((x * .2 + .06, -.08, -ln * .72)), o + V((x * .1 - .06, .06, -ln))], [r_ * .9, r_, r_ * .7, .015], cloud, 9, .8)
    f.crown(au, "#C04AD8", .56, .92, .42, 6)
    M = tr(0, 0, .0) @ rx(.44) @ ry(-.15)  # anneaux : bas devant, hauts derrière
    stp = lambda c1, c2: Mat(c1, "paint", [L(lambda P: (np.sin(np.hypot(P[:, 0], P[:, 1]) * 46) > .2).astype(float), c2)])
    annulus(f, 1.32, 1.56, .045, stp("#FFE3A8", "#E8B460"), M, seg=56)
    annulus(f, 1.62, 1.98, .045, stp("#FFC77A", "#C07AD0"), M, seg=60)
    annulus(f, 1.985, 2.03, .06, amb, M, seg=60)
    f.on("Halo", (0, .9, 4.9))
    for k in range(7):  # ses lunes
        a = 2 * PI * k / 7
        f.ell((2.3 * math.sin(a), .95, 4.9 + 1.5 * math.cos(a)), (.16, .22, .12, .19)[k % 4], Mat(("#E8E4F4", "#FFB38A", "#9FD8FF", "#D8B0FF")[k % 4], "gem", [L(spots(.13, .4, 1.0), "#8E88A8")]), 12, 8)
    return f


def trounoir():
    """Trou Noir : une sphère de nuit cernée de lumière en guise de tête, un corps aspiré en spirale, des débris autour."""
    f = P_("trounoir", "#100E1C", "#FF8A2A")
    hot, org, red = Mat("#FFF6DC", "glow"), Mat("#FFA32E", "glow"), Mat("#F0481E", "glow")
    pit = Mat("#030308", "flat")
    pl = Mat("#221E38", "metal", [L(cracks(1.8, .05, 2.0), "#FF7A1E")])
    dk = Mat("#14121F", "leather", [L(cracks(1.5, .04, 5.0), "#C84A16")])
    f.sections(None, 1.12, 1.04)
    f.w = 1.12
    f.on("Body", (0, 0, 1.6))
    f.loft(f.secs[::2], dk, 24, 1)
    f.wrap(2.42, 3.24, .09, pl, 6)
    for sx in (-1, 1):
        f.badge([(sx * .06, .3), (sx * .62, .36), (sx * .7, .02), (sx * .3, -.26), (sx * .1, -.08)][::sx], Mat("#2E2850", "metal"), 0, 2.86, .16)
        f.limb([(sx * .08, f.front_y(sx * .08, 2.5, .12), 2.5), (sx * .3, f.front_y(sx * .3, 2.72, .13), 2.72), (sx * .2, f.front_y(sx * .2, 3.05, .13), 3.05), (sx * .1, -.3, 3.55)], [.02, .05, .045, .02], org, 7, 4)
    # la taille part en tourbillon
    vort = Mat("#14121F", "paint", [L(lambda P: ((np.arctan2(P[:, 0], -P[:, 1]) / (2 * PI) * 3 + P[:, 2] * 1.15) % 1 < .3).astype(float), "#3A2450"), L(lambda P: ((np.arctan2(P[:, 0], -P[:, 1]) / (2 * PI) * 3 + P[:, 2] * 1.15) % 1 < .09).astype(float), "#FF7A1E")])
    f.loft([(.04, .02, .02, .1, 0, 2), (.3, .16, .16, .05, 0, 2), (.7, .32, .3, 0, 0, 2), (1.15, .5, .44, 0, 0, 2.1), (1.6, .68, .52, 0, 0, 2.3)], vort, 26, 4)
    for k, m in enumerate((org, red, org)):
        pts, rad = [], []
        for i in range(15):
            t = i / 14
            a = 2 * PI * k / 3 + 5.6 * t
            r = .16 + .78 * t ** .8
            pts.append((r * math.sin(a), -r * math.cos(a) * .85, .12 + 1.85 * t))
            rad.append(.012 + .07 * math.sin(PI * min(1, t * 1.02)) ** .8)
        f.limb(pts, rad, m, 7, 2, (0, 0, 1), .55)
    for sx in (-1, 1):
        f.arm(sx, ((1.58, -.55, 2.7), (.6, .6, -.4), (0, -.4, 1)) if sx > 0 else ((1.55, -.35, 3.6), (.6, .1, -.9), (0, -.4, 1)), "open", dk, Mat("#221E38", "metal"), org, claws=Mat("#FF9A3C", "metal"), r=(.33, .3, .24))
        S = V((sx * .97, 0, 3.08))  # épaules : éclats happés vers la tête
        f.ell(S + V((sx * .08, 0, .08)), (.44, .44, .34), pl, 14, 9)
        for k, (y, h, q) in enumerate(((-.24, 1.0, .15), (.04, 1.35, .19), (.32, 1.05, .16))):
            b = S + V((sx * .14, y, .22))
            f.lock([b, b + V((sx * .3, 0, h * .4)), b + V((sx * .16, -y * .2, h * .8)), b + V((-sx * .24, -y * .4, h * 1.08))], [q, q * .9, q * .55, .01], Mat("#2E2850", "metal"), 6, .7)
    f.cape("#0C0A16", "#5A1E10", w0=.85, w1=1.3, y1=1.1, z1=.5, amp=.2, waves=4, tatter=1.0, layers=[L(lambda P: smooth(.35, .0, P[:, 2]) * .9, "#F0481E"), L(lambda P: spots(.11, .26, 3.0)(P), "#FFE0B8")])
    f.on("Head", (0, 0, 3.7))
    c = V((0, -.04, 4.72))
    f.ell(c, .84, pit, 28, 16)
    f.ring(c + V((0, -.02, 0)), .93, .075, hot, (0, 1, 0), 44, 8)  # lumière courbée autour de la sphère
    f.ring(c + V((0, .02, 0)), 1.04, .055, org, (0, 1, 0), 44, 7)
    for sx in (-1, 1):  # regard
        d = [direction(sx * a, e) for a, e in ((.16, .0), (.36, -.06), (.66, .13), (.4, .13))]
        f.patch(lambda v, off=0.0: c + V(v).normalized() * (.84 + off), d, hot, .03, .02, 2, .04)
    f.on("Orbit", c)  # disque de matière : arcs de longueurs inégales, puis les débris
    import random
    R = random.Random(11)
    with f.at(tr(c) @ rx(.2)):
        for r0, r1, m, k in ((1.08, 1.2, hot, 2), (1.24, 1.4, org, 3), (1.44, 1.56, org, 4), (1.6, 1.74, red, 5), (1.8, 1.88, red, 4)):
            a = R.uniform(0, 6)
            for i in range(k):
                ln = 2 * PI / k * R.uniform(.62, .9)
                annulus(f, r0, r1, .05, m, None, a, a + ln, 46)
                a += 2 * PI / k
        with f.at(rz(.5) @ tr(2.25, 0, .02) @ rz(PI) @ rx(.5)):  # une voiture happée
            f.loft([(-.02, .17, .32, 0, 0, 4), (.1, .17, .33, 0, 0, 4), (.13, .14, .26, 0, .02, 4)], Mat("#E5483A", "paint"), 14, 1)
            f.loft([(.11, .13, .17, 0, .03, 3.5), (.23, .1, .11, 0, .04, 3.5)], Mat("#BFE8FF", "paint"), 12, 1)
            for x in (-1, 1):
                for y in (-.19, .19):
                    f.lathe([(.002, -.03), (.075, -.03), (.075, .03), (.002, .03)], BLACK, 9, tr(x * .17, y, -.01) @ ry(PI / 2))
        with f.at(rz(2.7) @ tr(2.3, 0, .0)):  # une petite planète
            f.ell((0, 0, 0), .2, Mat("#6FC8FF", "gem", [L(stripes(2, .12, .5), "#3C6AE0")]), 12, 8)
            annulus(f, .27, .36, .03, Mat("#E8D0FF", "paint"), rx(.4), seg=22)
        for k in range(8):  # rochers
            a = .9 + k * .74
            r = 2.05 + .12 * (k % 3)
            with f.at(rz(a) @ tr(r, 0, .1 * math.sin(k * 2.1)) @ rx(k * .9)):
                f.ell((0, 0, 0), (.1 + .03 * (k % 3), .08, .09), Mat("#4A4260", "flat"), 6, 5, 2.0, False)
    f.on("Halo", (0, .9, 4.72))  # la lumière des étoiles, courbée derrière lui
    for r, ln, m, k in ((1.42, 1.3, org, 3), (1.72, .8, Mat("#8A5CFF", "glow"), 4), (2.02, .5, Mat("#8A5CFF", "glow"), 5)):
        for i in range(k):
            a = 2 * PI * i / k + r * 2
            annulus(f, r, r + .06, .05, m, tr(0, .95, 4.72) @ rx(PI / 2), a, a + ln, 46)
    return f


# ====================================================================== PASS DE COMBAT, saison « Grand Froid »
def flake(f, r, mat, M=None, w=.09, t=.07):
    """Cristal de neige à six branches, de face."""
    with f.at(M or Matrix()):
        for k in range(6):
            with f.at(ry(k * PI / 3)):
                f.box((w * r, t, r), mat, tr(0, 0, r / 2), .0)
                for s_ in (-1, 1):
                    f.box((w * r * .85, t * .9, r * .36), mat, tr(0, 0, r * .6) @ ry(s_ * .9) @ tr(0, 0, r * .18), .0)


def flocon():
    """Flocon : championne de snowboard, doudoune glacée, bonnet à pompon, écharpe corail et planche à cristaux."""
    f = P_("flocon", "#4FC0F2", "#FFFFFF", skin=1)
    cor = Mat("#FF6B57", "cloth", [L(stripes(2, .12, .4), "#E5503E")])
    wht = Mat("#F8FBFF", "cloth")
    f.sections(None, 1.08, 1.12)
    f.w = 1.08
    f.on("Body", (0, 0, 1.6))
    rows = []  # doudoune : quatre boudins
    for i in range(25):
        z = 1.5 + 1.88 * i / 24
        a, b, cx, cy, p = f.sec_at(z)
        q = .1 * abs(math.sin((z - 1.5) / 1.88 * 4 * PI)) ** .6 * (1 if z < 3.3 else .4)
        rows.append((z, a + q + .04, b + q + .04, cx, cy, p))
    f.loft(rows, Mat("#4FC0F2", "leather", [L(lambda P: (P[:, 2] > 2.44).astype(float), "#F8FBFF"), L(band(2, 2.38, 2.5), "#FF6B57"), L(lambda P: (np.abs(((P[:, 2] - 1.5) / .47 + .5) % 1 - .5) < .05).astype(float) * .5, "#2A7FC0")]), 26, 1)
    f.zipper(Mat("#FF6B57", "paint"), 1.6, 3.3)
    flake(f, .27, Mat("#4FC0F2", "paint"), tr(.4, f.front_y(.4, 2.92, .13), 2.92) @ rz(.35), .16, .05)
    f.legs(Mat("#24508E", "cloth", [L(lambda P: (P[:, 0] > .74).astype(float), "#8FE0FF")]), wht, Mat("#4FC0F2", "leather"), feet=((.56, -.02, .3), (-.54, 0, -.25)), sole=Mat("#24508E", "rubber"), r=(.45, .41, .34), big=1.08, toe=Mat("#FF6B57"))
    sl = Mat("#4FC0F2", "leather", [L(lambda P: (np.abs((P[:, 2] / .34) % 1 - .5) < .07).astype(float) * .6, "#2A7FC0"), L(band(2, .0, .34), "#F8FBFF")])
    mit = Mat("#FF6B57", "leather")
    f.arm(1, "up", "open", sl, mit, wht, r=(.37, .35, .29))
    f.arm(-1, ((1.36, -.5, 2.3), (.7, .7, -.1), (0, -.5, 1)), "fist", sl, mit, wht, r=(.37, .35, .29))
    f.held(-1, tr(-.12, .1, .32), rz(-.12), ry(-.05))  # planche debout
    hw, hl = .36, 1.95
    out = [(hw * math.sin(t) * (1 if abs(math.cos(t)) < .2 else 1), (hl - hw) * (1 if math.cos(t) > 0 else -1) + hw * math.cos(t)) for t in (2 * PI * (i + .5) / 24 for i in range(24))]
    cv = lambda v: (v.x * (1 - .16 * math.cos(min(1, abs(v.z) / 1.6) * PI / 2)), v.y - .22 * max(0, abs(v.z) - 1.35) ** 1.6, v.z)
    art = Mat("#24508E", "paint", [L(lambda P: (np.abs(P[:, 0] * .9 + P[:, 2] - 1.05) < .14).astype(float), "#FF6B57"), L(lambda P: (np.abs(P[:, 0] * .9 + P[:, 2] + 1.05) < .14).astype(float), "#FF6B57"),
                                   L(lambda P: smooth(.55, 1.9, np.abs(P[:, 2])), "#8FE0FF"), L(spots(.24, .22, 3.0), "#FFFFFF")])
    f.plate(out, .1, art, tr(0, -.02, 0), .025, cv, step=.2)
    flake(f, .34, Mat("#DFF7FF", "glow"), tr(0, -.17, .72), .13, .03)
    flake(f, .22, Mat("#DFF7FF", "glow"), tr(0, -.17, -.5), .13, .03)
    f.neck()
    f.scarf(cor, True, 3.44, 1)
    f.head((-.04, .07, .1))
    f.face("#2F8FD8", "#E8A860", "happy", "grin", lashes=True)
    hair = Mat("#F6C667", "leather", [L(stripes(0, .14, .3, 2, .25), "#DDA246")])
    f.hair(hair, (.98, .95, -.62), -.5, (.9, .95, .9))
    for sx in (-1, 1):  # tresses
        for k in range(4):
            f.ell((sx * (.86 + .05 * k), -.18 - .1 * k, -.42 - .2 * k), (.15, .14, .14), hair, 9, 6)
        f.ell((sx * 1.04, -.55, -1.2), (.08, .08, .07), Mat("#FF6B57", "leather"), 8, 5)
        f.lock([(sx * 1.05, -.57, -1.24), (sx * 1.09, -.6, -1.38), (sx * 1.07, -.6, -1.52)], [.09, .09, .02], hair, 7)
    knit = Mat("#4FC0F2", "cloth", [L(zigzag(0, 2, .34, .12, .16, .06), "#F8FBFF"), L(band(2, .62, .78), "#FF6B57")])
    with f.at(tr(0, .04, .2) @ rx(-.1)):  # bonnet
        f.lathe([(.96, .0), (1.0, .12), (.98, .36), (.84, .7), (.52, .96), (.002, 1.06)], knit, 26, sc(.97, 1.02, 1))
        f.lathe([(.93, -.1), (1.05, -.09), (1.09, .06), (1.05, .2), (.94, .2)], Mat("#F8FBFF", "cloth", [L(lambda P: ((np.arctan2(P[:, 0], P[:, 1]) * 7) % 1 < .3).astype(float), "#CFE4F2")]), 28, sc(.97, 1.02, 1))
        pom = Mat("#FF6B57", "cloth", [L(spots(.12, .5, 2.0), "#FFA090")])
        f.ell((0, 0, 1.18), .27, pom, 14, 9)
        for k in range(16):
            f.ell(V((0, 0, 1.18)) + direction(k * 2.4, -.5 + 1.9 * k / 15) * .2, .115, pom, 8, 6)
        q = head_pt((1.0, 1.05, 1.0), 0, 2.0, -1)
        f.goggles(Mat("#F8FBFF", "paint"), Mat("#FF9A3C", "paint", [L(lambda P: smooth(-.1, .2, P[:, 0]), "#FF4FA0"), L(lambda P: (np.abs(P[:, 0] + P[:, 1] - .05) < .035).astype(float), "#FFFFFF")]), .46, .29, .33, Mat("#24508E", "cloth"), q, .06, .35)
    f.on("Orbit", (0, 0, 3.2))
    for k in range(6):  # cristaux qui tournent
        a = 2 * PI * k / 6 + .3
        flake(f, .15 + .05 * (k % 2), Mat("#DFF7FF", "glow"), tr(1.95 * math.sin(a), -1.95 * math.cos(a), 2.0 + .55 * ((k * 2) % 5)) @ rz(a), .15, .05)
    return f


def fringe(f, at, drop, teeth, mat, seed=0.0, o0=.07, o1=.11):
    """Rangée de mèches : collerette au bord découpé en pointes. at(tour 0..1, descente, écart) -> point."""
    n = teeth * 6
    prof = ((0, -.06), (.02, o0), (.5, (o0 + o1) / 2 + .045), (1, o1), (.95, o1 - .05), (.35, -.03))
    rows, rest = [[] for _ in prof], [[] for _ in prof]
    for i in range(n):
        j, u = i // 6, (i % 6) / 6
        w = 1 + .22 * math.sin((j if u < .5 else (j + 1) % teeth) * 2.3 + seed)
        d = drop * (.42 + .58 * w * (1 - abs(math.sin(PI * u)) ** .75))
        for r, (s_, o) in enumerate(prof):
            rows[r].append(at(i / n, s_ * d, o))
            rest[r].append((i / n * 9, o, s_ * d / drop))
    f.grid(rows, mat, True, False, False, True, [q for r in rest for q in r])


def yeti():
    """Yéti Turbo : une montagne de fourrure, des cornes de glace, deux turbines à neige sanglées dans le dos."""
    f = P_("yetiturbo", "#EEF6FF", "#38B6FF", skin="#6FB7EA")
    fur = Mat("#F2F8FF", "skin", [L(lambda P: np.clip(noise3(P * 3.0) * .7, 0, 1), "#C9DDF2")])
    tuft = Mat("#FFFFFF", "skin", [L(grad(2, .35, 1.0), "#BFDDF5")])
    tip = Mat("#E9F4FF", "skin", [L(grad(2, .35, 1.0), "#A9CFEF")])
    blue = f.skin
    red = Mat("#E8412F", "leather")
    secs = [(1.15, .62, .55, 0, 0, 2.3), (1.45, .98, .8, 0, -.02, 2.3), (1.95, 1.14, .96, 0, -.06, 2.2), (2.5, 1.18, .92, 0, -.04, 2.3), (3.0, 1.1, .8, 0, .02, 2.3), (3.35, .8, .62, 0, .06, 2.2), (3.6, .45, .42, 0, .06, 2)]
    f.torso(fur, 1.0, 1.0, secs)
    f.w = 1.32

    for i, (z, k, d) in enumerate(((1.62, 12, .5), (1.98, 13, .62), (2.36, 14, .66), (2.74, 14, .66), (3.08, 13, .62), (3.36, 11, .5))):
        def ring(t, s_, o, z=z):
            a_, b_, cx, cy, p = f.sec_at(z - s_)
            return V(((a_ + o) * spow(math.sin(2 * PI * t), 2 / p), cy - (b_ + o) * spow(math.cos(2 * PI * t), 2 / p), z - s_))
        fringe(f, ring, d, k, tuft if i % 2 == 0 else tip, i * 1.7)
    # harnais, manomètre
    f.on("Body")
    strap = Mat("#3A2A22", "leather")
    for sx in (-1, 1):
        f.limb([(sx * .78, .55, 3.25), (sx * .74, .1, 3.5), (sx * .62, f.front_y(sx * .62, 3.1, .12), 3.12), (sx * .28, f.front_y(sx * .28, 2.78, .14), 2.8), (0, f.front_y(0, 2.68, .15), 2.68)], .12, strap, 8, 4, squash=.45)
    y = f.front_y(0, 2.68, .16)
    with f.at(tr(0, y, 2.68) @ rx(PI / 2)):
        f.lathe([(.3, -.05), (.33, .08), (.29, .14), (.25, .14), (.24, .1), (.002, .1)], GOLD, 22)
        f.lathe([(.245, .09), (.245, .11), (.002, .11)], Mat("#F8FBFF", "flat", [L(lambda P: ((np.hypot(P[:, 0], P[:, 1]) > .16) & (np.arctan2(P[:, 1], P[:, 0]) < .9)).astype(float), "#38B6FF"), L(lambda P: ((np.hypot(P[:, 0], P[:, 1]) > .16) & (np.abs(np.arctan2(P[:, 1], P[:, 0])) < .6)).astype(float), "#E8412F")]), 20)
        f.box((.035, .2, .03), Mat("#22242E", "flat"), rz(-.8) @ tr(0, .07, .125), .0)
    f.legs(fur, blue, tuft, feet=((.66, -.06, .3), (-.66, -.02, -.3)), sole=Mat("#4A93C8", "skin"), r=(.52, .5, .42), big=1.3)
    for sx in (-1, 1):  # griffes
        with f.at(tr(sx * .66, -.04, 0) @ rz(sx * .3)):
            for k in (-1, 0, 1):
                f.limb([(k * .22, -.86, .2), (k * .24, -1.04, .2), (k * .25, -1.14, .07)], [.085, .07, .01], Mat("#F4E8C8", "paint"), 7, 2)
    for sx in (-1, 1):  # bras énormes
        P0 = ((1.75, -.3, 3.9), (.7, 0, -1), (-1, -.2, 0)) if sx > 0 else ((1.62, -.6, 2.05), (.8, .6, 0), (0, -.5, 1))
        f.arm(sx, P0, "fist", fur, blue, tuft, r=(.5, .47, .4))
        f.on("ArmL" if sx > 0 else "ArmR")
        S, G_ = V((sx * 1.13, 0, 3.06)), f.grips[sx]
        E = (S + G_) / 2 + V((sx * .3, .05, -.2 if sx > 0 else .12))
        cuff_ = lambda c, d, r: (lambda t, s_, o, M=aim(c, d, (sx, 0, 0)): M @ V(((r + o) * math.sin(2 * PI * t), (r + o) * math.cos(2 * PI * t), s_)))
        fringe(f, cuff_(S + V((sx * .1, 0, .16)), (sx * .5, 0, -.8), .5), .5, 10, tuft, 1)
        fringe(f, cuff_(S.lerp(E, .62), E - S, .46), .46, 9, tip, 2)
        fringe(f, cuff_(E.lerp(G_, .25), G_ - E, .42), .42, 9, tuft, 3)
    # turbines à neige
    f.on("Body")
    al = Mat("#38B6FF", "paint", [L(band(2, .62, .82), "#F8FBFF"), L(band(2, .86, .94), "#E8412F")])
    f.box((.9, .34, .9), GUN, tr(0, 1.0, 2.85), .1, 2)
    for sx in (-1, 1):
        with f.at(tr(sx * .86, 1.22, 2.55) @ rx(-.1) @ ry(sx * .42)):
            f.lathe([(.3, 0), (.4, .1), (.46, .5), (.47, 1.2), (.52, 1.42), (.5, 1.52), (.42, 1.5), (.4, 1.3), (.002, 1.28)], al, 24)
            for k in range(8):  # pales
                with f.at(tr(0, 0, 1.36) @ rz(2 * PI * k / 8) @ rx(.5)):
                    f.box((.1, .36, .03), STEEL, tr(0, .2, 0), .0)
            f.lathe([(.13, 1.3), (.1, 1.46), (.002, 1.54)], red, 12)
            f.lathe([(.27, .06), (.34, -.12), (.29, -.13), (.2, .02)], GUN, 18)
            f.lathe([(.25, -.1), (.2, -.4), (.09, -.8), (.002, -1.02)], Mat("#38C8FF", "glow"), 12)
            f.lathe([(.14, -.12), (.1, -.42), (.002, -.66)], Mat("#EFFCFF", "glow"), 10)
    sc_ = Mat("#E8412F", "cloth", [L(stripes(2, .24, .3), "#F8FBFF")])
    f.ring((0, -.04, 3.66), .82, .19, sc_, (0, .1, 1), 26, 10, (1, .9))
    f.ell((-.5, -.74, 3.56), (.24, .18, .22), sc_, 12, 8)
    f.on("Cape", (-.5, -.7, 3.5))
    for dx, ln in ((-.12, 1.0), (.14, .8)):
        f.limb([(-.5, -.8, 3.5), (-.5 + dx, -1.08, 3.5 - ln * .45), (-.5 + dx * 1.5, -1.12, 3.5 - ln)], [.1, .17, .18], sc_, 9, 3, squash=.3)
    # tête
    f.on("Head", (0, 0, 3.6))
    f.M = tr(0, -.16, 4.5) @ rx(.02)
    f.ell((0, .1, .08), (1.12, 1.0, 1.02), fur, 24, 14, 2.2)
    q = head_pt((.84, .92, .82), .1, 2.3, -1.0)
    f.fpt = lambda d, off=0.0: q(d, off) + V((0, -.12, -.06))
    f.pt = f.fpt
    f.ell((0, -.12, -.06), (.84, .92, .82), blue.plus(L(lambda P: smooth(-.1, -.7, P[:, 2]) * .4, "#9FD4F6")), 24, 14, 2.3)
    f.ell((0, -.72, -.5), (.56, .42, .34), blue.plus(L(lambda P: smooth(.0, -.3, P[:, 2]) * .5, "#9FD4F6")), 18, 11, 2.4)  # mâchoire
    f.limb([(-.42, -1.02, -.36), (-.2, -1.14, -.42), (.2, -1.14, -.42), (.42, -1.02, -.36)], [.02, .045, .045, .02], Mat("#23405E", "flat"), 7, 3)
    for sx in (-1, 1):
        f.lathe([(.09, 0), (.06, .14), (.003, .3)], Mat("#FFFDF4", "paint"), 8, tr(sx * .3, -1.09, -.44) @ rx(.1))
        d = direction(sx * .33, .1)
        with f.at(tr(f.fpt(d, -.02)) @ rz(sx * .3)):
            f.ell((0, 0, 0), (.16, .08, .2), Mat("#FFFFFF", "flat", [L(disc(-sx * .02, -.01, .12), "#FFB02E"), L(disc(-sx * .02, -.01, .065), "#16161E"), L(disc(.04, .06, .04), "#FFFFFF")], w=2.0), 14, 9)
            f.limb([(-.22, -.06, .2 - sx * .09), (0, -.12, .24), (.22, -.06, .2 + sx * .09)], [.06, .1, .06], tuft, 8, 3)
    f.ell(f.fpt(direction(0, -.12), .06), (.17, .12, .11), Mat("#3A7FB8", "skin"), 12, 8)
    for y0, r0, d, k, m in ((.12, .98, .5, 17, tip), (-.2, .84, .46, 15, tuft)):  # crinière
        fringe(f, lambda t, s_, o, y0=y0, r0=r0: V(((r0 + s_) * math.sin(2 * PI * t), y0 - o * 1.4 + s_ * .5, .04 + (r0 * .96 + s_) * math.cos(2 * PI * t))), d, k, m, y0 * 9)
    for x, h in ((-.24, .5), (.02, .72), (.28, .5)):  # houppe
        f.lock([(x, -.3, .8), (x * 1.3, -.55, .85 + h * .7), (x * 1.5 + .05, -.9, .85 + h * .8), (x * 1.6 + .1, -1.15, .85 + h * .4)], [.2, .23, .15, .01], tuft, 10, .8)
    ice = Mat("#8FE0FF", "gem", [L(grad(2, .1, .9), "#F0FCFF")])
    for sx in (-1, 1):  # cornes de glace
        f.limb([(sx * .78, .1, .6), (sx * 1.2, .06, .78), (sx * 1.5, -.02, 1.15), (sx * 1.42, -.1, 1.6)], [.26, .22, .15, .01], ice, 7, 3, smooth=False)
        f.ring((sx * .92, .1, .66), .25, .06, GOLD, (sx, -.05, .45), 18, 7)
    with f.at(tr(0, .02, .02)):  # lunettes de pilote relevées
        f.goggles(Mat("#3A2A22", "leather"), Mat("#FFB02E", "paint", [L(lambda P: (np.abs(P[:, 0] + P[:, 1] - .05) < .04).astype(float), "#FFFFFF"), L(lambda P: smooth(-.1, .22, P[:, 0]), "#FF6A2E")]), .62, .28, .34, strap, head_pt((1.12, 1.06, 1.08), 0, 2.2, -1), .05, .5)
    return f

SETS = {
    "npc": [("pnj_meca", meca), ("pnj_chef", chef), ("pnj_coach", coach), ("pnj_peintre", peintre)],
    "neon": [("pixel", pixel), ("djderapage", djderapage), ("laserlola", laserlola), ("hologramme", hologramme), ("leglitch", leglitch)],
    "galaxie": [("martien", martien), ("nebula", comtesse), ("supernova", supernova), ("saturne", saturne), ("trounoir", trounoir)],
    "pass": [("flocon", flocon), ("yetiturbo", yeti)],
}

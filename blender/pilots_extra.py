# Figurines hors du gacha normal (même atelier que les pilotes : pilotkit.py, pilotbody.py).
#   npc     : les personnages à qui on parle (mécano des crochets, chef de chantier, coach de la corde, peintre de l'atelier)
#   neon    : les 5 pilotes de l'œuf néon (œuf payant)
#   galaxie : les 5 pilotes de l'œuf galaxie (œuf payant)
#   pass    : les pilotes du pass de combat
#   blender.exe -b --python blender/pilotkit.py -- --set=npc --make --sheet=planche.png
from pilotkit import *
from pilotbody import *
from pilots import visor, P_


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


SETS = {
    "npc": [("pnj_meca", meca), ("pnj_chef", chef), ("pnj_coach", coach), ("pnj_peintre", peintre)],
}

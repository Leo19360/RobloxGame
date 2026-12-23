# Throw the Car - pièces de l'atelier (colline) : roues et ailerons que l'on pose sur n'importe quelle voiture.
#
#   "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python blender/tunekit.py -- [--render]
#
# Sorties : assets/kits/tunekit.fbx / .blend / _meta.json, src/shared/Config/TuneKitMeta.luau,
# assets/renders/tunekit.png (--render). Le jeu les pose dans src/shared/CarTuning.luau.
#
# W_<roue>_Tyre / Rim / Trim / Cap / Glow : rayon 1, largeur 0,72, axe X, face extérieure vers +X (roue droite).
# S_<aileron>_Main / Side (bougent avec le plan) / Leg (fixe) / Glow : origine sur la carrosserie, au centre, avant
# de la voiture vers -Y, envergure 5,6. Une pièce = une couleur (Config/TuningConfig).
import os, sys, math
import bpy, bmesh
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tugkit
from tugkit import xform, made, rz, around, loft, ring
import townkit as T
from townkit import new_bm, add_box, lathe, tube, extrude_profile
import shopkit  # outils sweep, put ; règle aussi le kit : on le remplace juste après
from shopkit import T_, R, put, sweep

T.PIECES.clear()
T.KIT_NAME, T.SOURCE = "TuneKit", "tunekit"
T.FBX = os.path.join(T.OUT_DIR, "tunekit.fbx")
T.BLEND = os.path.join(T.OUT_DIR, "tunekit.blend")
T.META = os.path.join(T.OUT_DIR, "tunekit_meta.json")
T.LUAU = os.path.join(T.ROOT, "src", "shared", "Config", "TuneKitMeta.luau")
T.write_preview = lambda: None

PI = math.pi
BLACK, DARK, STEEL, CHROME = (.05, .05, .06), (.12, .13, .17), (.42, .45, .54), (.80, .83, .90)
WHITE, GOLD, RED, ORANGE = (.95, .95, .97), (1.0, .72, .20), (.90, .14, .14), (1.0, .45, .08)
CYAN, ICE, NAVY, PAINT = (.15, .9, 1.0), (.62, .88, 1.0), (.10, .20, .45), (.20, .45, .95)
X = R(PI / 2, "Y")  # couche l'axe Z d'une pièce tournée sur X, face du dessus vers +X


def fin(name, bm, rgb, angle=36, budget=2200):
    """Comme townkit.finish, avec un ombrage doux et des arêtes nettes au-delà de `angle` degrés."""
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    sharp = [e for e in bm.edges if not e.is_manifold or e.calc_face_angle(PI) > math.radians(angle)]
    bmesh.ops.split_edges(bm, edges=sharp)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = True
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    assert tris <= budget, f"{name}: {tris} triangles > {budget}"
    T.PIECES.append((name, ob, rgb, True, tris))


def wfin(name, bm, rgb, **kw):
    xform(list(bm.verts), X)
    fin("W_" + name, bm, rgb, **kw)


# ====================================================================== ROUES (construites autour de Z, face vers +z)
SEG = 32


def road_tyre(name, back=.05):
    bm = new_bm()
    ring(bm, [(.70, -.34), (.86, -.36), (.955, -.31), (1.0, -.2), (1.0, -.075), (.965, -.055), (.965, .055), (1.0, .075), (1.0, .2), (.955, .31), (.86, .36), (.70, .34)], SEG)
    ring(bm, [(.80, .345), (.83, .385), (.87, .385), (.90, .33)], SEG)  # bourrelet du flanc
    lathe(bm, [(.72, back - .05), (.72, back)], SEG)  # fond sombre derrière les branches
    wfin(name + "_Tyre", bm, BLACK)


def lip(bm, r0=.62, z0=.2, r1=.765, z1=.37):
    """Rebord de jante : cuvette vers l'intérieur, arrondi dehors."""
    ring(bm, [(r1 - .055, z1 - .01), (r1 - .015, z1), (r1, z1 - .03), (r1, z1 - .1), (r0 + .06, z0 - .08), (r0, z0 - .06), (r0 + .015, z0), (r1 - .085, z1 - .06)], SEG)


def hub(bm, r=.17, z0=.05, z1=.3, seg=12):
    lathe(bm, [(r * 1.25, z0), (r * 1.15, z1 - .07), (r, z1), (r * .55, z1 + .03), (.01, z1 + .035)], seg)


def spoke(bm, secs):
    """Branche : sections (rayon, demi-largeur, z dessus, épaisseur, angle)."""
    out = []
    for (r, w, z, t, a) in secs:
        c, s = math.cos(a), math.sin(a)
        out.append([(r * c - y * s, r * s + y * c, zz) for y, zz in ((-w, z - t), (w, z - t), (w, z - t * .3), (w * .55, z), (-w * .55, z), (-w, z - t * .3))])
    loft(bm, out)


def nuts(bm, n=5, r=.115, z=.32, rr=.026):
    around(bm, n, lambda q: made(q, lathe, [(rr, 0), (rr, .05), (rr * .5, .065), (.002, .065)], 6, r, 0, z - .03))


def etoile():
    road_tyre("etoile")
    bm = new_bm()
    lip(bm)
    for k in range(5):
        a = 2 * PI * k / 5
        spoke(bm, [(.10, .13, .29, .2, a), (.3, .155, .275, .17, a), (.5, .11, .26, .14, a), (.68, .075, .27, .13, a)])
        for s in (-1, 1):  # pied de la branche ouvert en Y
            spoke(bm, [(.46, .05, .255, .13, a + s * .06), (.70, .04, .27, .12, a + s * .26)])
    hub(bm, .15, .05, .31)
    wfin("etoile_Rim", bm, CHROME)
    bm = new_bm()
    lathe(bm, [(.1, .3), (.1, .36), (.075, .385), (.01, .39)], 16)
    nuts(bm, 5, .165, .315)
    wfin("etoile_Cap", bm, RED)


def rallye():
    road_tyre("rallye", .02)
    bm = new_bm()
    lip(bm, .62, .22)
    lathe(bm, [(.66, .05), (.66, .13), (.60, .17), (.55, .20), (.33, .20), (.27, .17), (.24, .22), (.20, .30), (.01, .305)], SEG)
    wfin("rallye_Rim", bm, WHITE)
    bm = new_bm()  # huit trous ronds, cernés
    around(bm, 8, lambda q: made(q, lathe, [(.085, .15), (.085, .203), (.01, .204)], 14, .44, 0))
    nuts(bm, 4, .125, .325, .03)
    wfin("rallye_Trim", bm, DARK)
    bm = new_bm()
    around(bm, 8, lambda q: made(q, ring, [(.085, .19), (.112, .19), (.108, .222), (.09, .222)], 14, 0, T_(.44, 0, 0)))
    ring(bm, [(.565, .19), (.60, .17), (.60, .21), (.57, .215)], SEG)
    wfin("rallye_Cap", bm, RED)


def turbine():
    road_tyre("turbine", .0)
    bm = new_bm()
    n = 11
    for k in range(n):
        a = 2 * PI * k / n
        spoke(bm, [(.14, .05, .30, .16, a), (.3, .068, .285, .15, a + .12), (.48, .082, .255, .14, a + .34), (.62, .095, .24, .13, a + .60), (.70, .10, .25, .12, a + .78)])
    lathe(bm, [(.2, .02), (.2, .24), (.17, .31), (.01, .31)], 16)
    wfin("turbine_Rim", bm, STEEL, angle=30)
    bm = new_bm()
    lip(bm, .655, .25, .775, .385)
    wfin("turbine_Trim", bm, CYAN)
    bm = new_bm()
    lathe(bm, [(.14, .28), (.13, .36), (.08, .44), (.01, .47)], 16)
    wfin("turbine_Cap", bm, DARK)


def crampon():
    bm = new_bm()
    ring(bm, [(.60, -.34), (.80, -.37), (.90, -.33), (.945, -.2), (.945, .2), (.90, .33), (.80, .37), (.60, .34)], SEG)
    lathe(bm, [(.64, -.05), (.64, .02)], SEG)
    for k in range(16):  # crampons en quinconce, épaules
        a = 2 * PI * k / 16
        for s in (-1, 1):
            aa = a + (PI / 16 if s > 0 else 0)
            v = made(bm, add_box, -.075, .03 * s if s > 0 else -.33, .90, .075, .33 if s > 0 else -.03, 1.035, .02)
            # boîte dressée sur +z : y -> largeur ; on la couche sur le tour
            xform(v, rz(aa) @ R(PI / 2, "Y") @ rz(PI / 2) @ T_())
    # (voir plus bas : largeur portée par z)
    wfin("crampon_Tyre", bm, BLACK)
    bm = new_bm()
    lathe(bm, [(.62, .0), (.62, .1), (.55, .16), (.34, .13), (.26, .2), (.23, .33), (.18, .36), (.01, .365)], SEG)
    around(bm, 6, lambda q: made(q, add_box, .27, -.045, .1, .57, .045, .2, .025))
    wfin("crampon_Rim", bm, STEEL)
    bm = new_bm()  # cercle de retenue boulonné
    ring(bm, [(.57, .28), (.74, .30), (.745, .38), (.70, .41), (.60, .40), (.565, .35)], SEG)
    wfin("crampon_Trim", bm, ORANGE)
    bm = new_bm()
    around(bm, 16, lambda q: made(q, lathe, [(.034, .39), (.034, .435), (.018, .45), (.002, .45)], 6, .652, 0))
    nuts(bm, 6, .14, .385, .028)
    wfin("crampon_Cap", bm, CHROME)


def halo():
    road_tyre("halo", .02)
    bm = new_bm()
    lip(bm, .62, .22)
    for k in range(3):
        a = 2 * PI * k / 3
        for s in (-1, 1):
            spoke(bm, [(.08, .07, .29, .16, a), (.3, .1, .28, .14, a + s * .24), (.52, .085, .26, .13, a + s * .38), (.69, .07, .27, .12, a + s * .42)])
    hub(bm, .15, .05, .30)
    wfin("halo_Rim", bm, DARK)
    bm = new_bm()
    ring(bm, [(.655, .335), (.70, .365), (.70, .395), (.655, .38)], SEG)
    ring(bm, [(.115, .31), (.15, .31), (.15, .35), (.115, .35)], 16)
    for k in range(3):
        a = 2 * PI * k / 3
        for s in (-1, 1):
            spoke(bm, [(.19, .016, .315, .05, a + s * .16), (.3, .016, .31, .05, a + s * .24), (.52, .016, .29, .05, a + s * .38), (.655, .016, .335, .07, a + s * .42)])
    wfin("halo_Glow", bm, CYAN)


def royale():
    road_tyre("royale", .0)
    bm = new_bm()
    lip(bm, .63, .21)
    n = 9
    for k in range(n):
        a = 2 * PI * k / n
        for s in (-1, 1):  # treillis : deux branches croisées
            spoke(bm, [(.15, .036, .31, .1, a - s * .2), (.42, .030, .285, .09, a), (.70, .034, .285, .09, a + s * .3)])
        v = made(bm, lathe, [(.05, .27), (.05, .3), (.03, .325), (.002, .335)], 8, .42 * math.cos(a), .42 * math.sin(a))
    ring(bm, [(.17, .2), (.23, .24), (.235, .33), (.2, .355), (.165, .33)], 18)
    for k in range(9):  # pointes de couronne
        a = 2 * PI * (k + .5) / 9
        spoke(bm, [(.21, .038, .34, .05, a), (.33, .006, .345, .03, a)])
    wfin("royale_Rim", bm, GOLD)
    bm = new_bm()
    lathe(bm, [(.165, .28), (.165, .34), (.11, .41), (.01, .42)], 8)
    wfin("royale_Cap", bm, RED, angle=10)


def flocon():
    road_tyre("flocon", .03)
    bm = new_bm()
    lip(bm, .63, .21)
    for k in range(6):
        a = 2 * PI * k / 6
        spoke(bm, [(.06, .055, .30, .12, a), (.4, .045, .29, .11, a), (.70, .04, .29, .1, a)])
        p = lambda r, t: (r * math.cos(a) - t * math.sin(a), r * math.sin(a) + t * math.cos(a))
        for r0, l in ((.30, .15), (.47, .15)):
            for s in (-1, 1):
                x0, y0 = p(r0, 0)
                x1, y1 = p(r0 + l * .8, s * l)
                d = Vector((x1 - x0, y1 - y0, 0)).normalized() * .032
                q = Vector((-d.y, d.x, 0))
                loft(bm, [[(x + sx * q.x, y + sx * q.y, z) for sx, z in ((-1, .2), (1, .2), (1, .27), (0, .295), (-1, .27))] for x, y in ((x0, y0), (x1, y1))])
    wfin("flocon_Rim", bm, WHITE, angle=28)
    bm = new_bm()
    lathe(bm, [(.69, .04), (.69, .09), (.01, .1)], SEG)
    wfin("flocon_Trim", bm, NAVY)
    bm = new_bm()
    lathe(bm, [(.13, .26), (.13, .33), (.07, .37), (.01, .375)], 6)
    around(bm, 6, lambda q: made(q, lathe, [(.045, .26), (.045, .31), (.02, .335), (.002, .34)], 6, .565, 0), PI / 6)
    wfin("flocon_Glow", bm, ICE, angle=10)


# ====================================================================== AILERONS
def foil(chord, th=.13):
    return [(-.5 * chord, .0), (-.42 * chord, th * .62), (-.15 * chord, th), (.2 * chord, th * .85), (.5 * chord, th * .28), (.5 * chord, .0), (.1 * chord, -th * .18), (-.35 * chord, -th * .28)]


def plane(bm, span, chord, y, z, tilt, th=.13, sweep_=0.0, drop=0.0, taper=1.0, n=6):
    """Plan d'aile : sections le long de l'envergure, bouts reculés (sweep_), abaissés (drop) et affinés (taper)."""
    secs = []
    c, s = math.cos(tilt), math.sin(tilt)
    for i in range(n + 1):
        u = -1 + 2 * i / n
        k = 1 + (taper - 1) * abs(u) ** 1.6
        secs.append([(u * span / 2, y + sweep_ * abs(u) ** 1.6 + (a * c - b * s) * k, z - drop * u * u + (a * s + b * c) * k) for a, b in foil(chord, th)])
    loft(bm, secs)


def plate(bm, pts, x0, x1, b=.03):
    """Dérive : contour (y, z) convexe, de x0 à x1, arête cassée."""
    c = Vector((sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)))
    inn = [tuple(c + (Vector(p) - c) * (1 - b * 2)) for p in pts]
    loft(bm, [[(x0, y, z) for y, z in inn], [(x0 + b, y, z) for y, z in pts], [(x1 - b, y, z) for y, z in pts], [(x1, y, z) for y, z in inn]])


def sfin(name, bm, rgb, **kw):
    fin("S_" + name, bm, rgb, **kw)


def lame():
    bm = new_bm()  # becquet : lame relevée posée sur le coffre
    prof = [(-.85, -.02), (-.35, .10), (.15, .33), (.52, .56), (.66, .58), (.64, .47), (.4, .18), (.25, -.05)]
    secs = []
    for u in (-1, -.93, -.7, -.35, 0, .35, .7, .93, 1):
        k = 1 - .45 * abs(u) ** 5
        secs.append([(u * 2.75, y * k - .28 * u * u, z * k) for y, z in prof])
    loft(bm, secs)
    sfin("lame_Main", bm, PAINT)
    bm = new_bm()
    loft(bm, [[(x, y - .28 * (x / 2.75) ** 2, z) for y, z in ((-.6, -.55), (.32, -.55), (.40, .16), (-.4, .03))] for x in (-2.3, -1.2, 0, 1.2, 2.3)])
    for x in (-2.0, -1.2, -.4, .4, 1.2, 2.0):  # nervures sous la lame
        add_box(bm, x - .05, .15 - .28 * (x / 2.75) ** 2, .02, x + .05, .56 - .28 * (x / 2.75) ** 2, .40, .01)
    sfin("lame_Leg", bm, DARK)
    bm = new_bm()
    add_box(bm, -.9, .56, .42, .9, .69, .52, .02)
    sfin("lame_Glow", bm, RED)


def course():
    bm = new_bm()
    plane(bm, 5.6, 1.35, .15, 1.42, .16, .17)
    add_box(bm, -2.78, .79, 1.50, 2.78, .85, 1.72, .01)  # volet
    sfin("course_Main", bm, PAINT)
    bm = new_bm()
    pts = [(-.72, 1.02), (.55, .82), (.98, .95), (1.02, 1.75), (.62, 1.92), (-.45, 1.72)]
    for s in (-1, 1):
        x = s * 2.86
        plate(bm, pts, x - .07, x + .07)
    sfin("course_Side", bm, DARK)
    bm = new_bm()  # cols de cygne : montent devant et tiennent l'aile par le dessus
    for s in (-1, 1):
        x = s * 1.55
        path = [(-.05, -.9), (-.12, .2), (-.42, .85), (-.52, 1.4), (-.25, 1.78), (.12, 1.72)]
        w = [.62, .46, .34, .28, .24, .2]
        secs = []
        for i, (y, z) in enumerate(path):
            a = Vector(path[min(i + 1, 5)]) - Vector(path[max(i - 1, 0)])
            a.normalize()
            q = Vector((a.y, -a.x)) * w[i] / 2
            secs.append([(x - .075, y - q.x, z - q.y), (x + .075, y - q.x, z - q.y), (x + .075, y + q.x, z + q.y), (x - .075, y + q.x, z + q.y)])
        loft(bm, secs)
        add_box(bm, x - .28, -.5, -.3, x + .28, .42, .06, .03)
    sfin("course_Leg", bm, STEEL)


def biplan():
    bm = new_bm()
    plane(bm, 5.5, 1.2, 0, .86, .1, .15)
    plane(bm, 5.5, .95, .38, 1.78, .3, .13)
    sfin("biplan_Main", bm, PAINT)
    bm = new_bm()
    pts = [(-.78, .55), (.55, .42), (1.0, .8), (1.02, 2.12), (.55, 2.3), (-.3, 1.75)]
    for s in (-1, 1):
        plate(bm, pts, s * 2.82 - .08, s * 2.82 + .08)
    for s in (-1, 1):  # montants entre les plans
        plate(bm, [(-.2, .9), (.4, .95), (.6, 1.78), (.1, 1.72)], s * 1.0 - .05, s * 1.0 + .05)
    sfin("biplan_Side", bm, GOLD)
    bm = new_bm()
    for s in (-1, 1):
        plate(bm, [(-.6, -.9), (.5, -.9), (.36, .86), (-.3, .86)], s * 1.6 - .08, s * 1.6 + .08)
        add_box(bm, s * 1.6 - .3, -.62, -.3, s * 1.6 + .3, .55, .06, .03)
    sfin("biplan_Leg", bm, DARK)


def requin():
    bm = new_bm()  # grande dérive centrale
    secs = []
    for z, y0, y1, w in ((-1.1, -1.2, .15, .26), (-.4, -2.5, .75, .30), (.0, -2.3, .78, .28), (.45, -1.35, .74, .24), (1.0, -.55, .82, .19), (1.55, .1, 1.05, .13), (1.95, .62, 1.3, .07), (2.1, 1.0, 1.38, .03)):
        secs.append([(-.02, y0, z), (.02, y0, z), (w, y0 + (y1 - y0) * .4, z), (w * .6, y0 + (y1 - y0) * .8, z), (.015, y1, z), (-.015, y1, z), (-w * .6, y0 + (y1 - y0) * .8, z), (-w, y0 + (y1 - y0) * .4, z)])
    loft(bm, secs)
    for s in (-1, 1):  # nageoires basses
        secs = []
        for u, y, z, c, th in ((0, .05, .1, 1.5, .16), (.35, .15, .2, 1.25, .13), (.7, .42, .42, .9, .1), (1, .85, .78, .42, .05)):
            secs.append([(s * (.1 + u * 2.6), y + a, z + b) for a, b in foil(c, th)])
        loft(bm, secs)
    sfin("requin_Main", bm, PAINT)
    bm = new_bm()  # ouïes
    for s in (-1, 1):
        for i in range(3):
            y = -.55 + i * .34
            v = made(bm, add_box, -.03, -.05, -.32, .03, .05, .32, .02)
            xform(v, T_(s * (.235 - i * .015), y, .55) @ R(-.42, "X"))
    add_box(bm, -.55, -2.0, -.6, .55, .7, .03, .04)
    add_box(bm, -.4, -1.0, -1.15, .4, .1, -.5, .04)
    sfin("requin_Leg", bm, DARK)


def reacteur():
    bm = new_bm()
    plane(bm, 5.5, 1.1, .3, 1.42, .14, .15, .15, .12, .8)
    sfin("reacteur_Main", bm, PAINT)
    bm = new_bm()  # deux nacelles
    prof = [(.30, -1.25), (.42, -1.2), (.5, -.95), (.52, -.2), (.46, .55), (.36, 1.0), (.31, 1.0), (.31, .8), (.02, .8)]
    for s in (-1, 1):
        v = made(bm, lathe, prof, 18)
        xform(v, T_(s * 1.75, 0, .62) @ R(-PI / 2, "X"))
        plate(bm, [(-.35, 1.05), (.45, 1.05), (.6, 1.45), (.0, 1.45)], s * 1.75 - .07, s * 1.75 + .07)
        add_box(bm, s * 1.75 - .16, -.6, -.8, s * 1.75 + .16, .5, .25, .04)
        add_box(bm, s * 1.75 - .34, -.72, -.4, s * 1.75 + .34, .62, .05, .04)
    sfin("reacteur_Leg", bm, STEEL)
    bm = new_bm()  # entrées d'air, cerclages
    for s in (-1, 1):
        m = T_(s * 1.75, 0, .62) @ R(-PI / 2, "X")
        put(bm, m, ring, [(.32, -1.3), (.44, -1.26), (.46, -1.12), (.4, -1.1), (.3, -1.16)], 18)
        put(bm, m, lathe, [(.02, -1.34), (.12, -1.2), (.16, -1.05), (.16, -.9)], 12)
        put(bm, m, ring, [(.5, -.1), (.555, -.1), (.555, .02), (.5, .02)], 18)
        put(bm, m, ring, [(.36, .92), (.42, .9), (.41, 1.06), (.34, 1.08), (.31, .98)], 18)
    sfin("reacteur_Side", bm, CHROME)
    bm = new_bm()
    for s in (-1, 1):
        put(bm, T_(s * 1.75, 0, .62) @ R(-PI / 2, "X"), lathe, [(.30, .82), (.26, .96), (.12, 1.12), (.01, 1.2)], 14)
    sfin("reacteur_Glow", bm, CYAN)


def dragon():
    # deux ailes de cuir : doigts (tubes) et membrane festonnée tendue entre eux ; L = côté +x (gauche de la voiture)
    root = Vector((.55, -.15, .05))
    tips = [Vector((2.45, .45, 2.35)), Vector((3.15, .75, 1.55)), Vector((3.05, .95, .72)), Vector((2.35, .95, .12))]
    for s, side in ((1, "L"), (-1, "R")):
        def P(v):
            return Vector((v.x * s, v.y, v.z))
        bm = new_bm()
        for i in range(len(tips) - 1):
            a, b = tips[i], tips[i + 1]
            quad = [root, a, (a + b) / 2 * .80 + root * .20, b]  # creux du feston au milieu
            n = (a - root).cross(b - root).normalized() * .035
            top = [bm.verts.new(P(v + n)) for v in quad]
            bot = [bm.verts.new(P(v - n)) for v in quad]
            bm.faces.new(top)
            bm.faces.new(list(reversed(bot)))
            for j in range(4):
                k = (j + 1) % 4
                bm.faces.new((top[j], bot[j], bot[k], top[k]))
        bmesh.ops.triangulate(bm, faces=bm.faces)
        sfin("dragon_Main" + side, bm, PAINT, angle=20)
        bm = new_bm()
        for i, tip_ in enumerate(tips):
            a, b = P(root), P(tip_)
            m = (a + b) / 2 + Vector((0, -.06, .12))
            tip = b + (b - a).normalized() * .28 + Vector((0, .05, .04))
            sweep(bm, [a, m, b, tip], [.12 - i * .012, .085, .055, .008], 7)
        sfin("dragon_Side" + side, bm, DARK)
    bm = new_bm()  # épaules et crête, fixes ; pied prolongé vers le bas (voitures à montants)
    for s in (-1, 1):
        sweep(bm, [(s * .3, -.6, -.35), (s * .5, -.3, .0), (s * .62, .15, .15), (s * .5, .5, -.35)], [.16, .2, .18, .1], 8)
    for i, (y, h) in enumerate(((-.75, .45), (-.2, .62), (.35, .8))):
        loft(bm, [[(-.16, y - .2, -.3), (.16, y - .2, -.3), (.16, y + .22, -.3), (-.16, y + .22, -.3)], [(-.12, y - .16, .05), (.12, y - .16, .05), (.12, y + .2, .05), (-.12, y + .2, .05)], [(-.01, y + .24, h), (.01, y + .24, h), (.01, y + .28, h), (-.01, y + .28, h)]])
    add_box(bm, -.5, -.95, -1.1, .5, .15, -.22, .05)
    sfin("dragon_Leg", bm, DARK)


def glacier():
    def crystal(b, x, y, h, r, lean, back, seg=6):
        v = made(b, lathe, [(r * .8, -.6), (r, h * .15), (r * .92, h * .68), (.01, h)], seg)
        xform(v, T_(x, y, 0) @ R(lean, "Y") @ R(-back, "X"))
    bm = new_bm()
    for i, h in enumerate((2.15, 1.55, 1.2, .95, 1.2, 1.55, 2.15)):
        u = (i - 3) / 3
        crystal(bm, u * 2.45, .15 + .1 * abs(u), h, .30 + .05 * abs(u), u * .28, .22)
    sfin("glacier_Main", bm, ICE, angle=8)
    bm = new_bm()
    for i in range(8):
        u = (i - 3.5) / 3.5
        crystal(bm, u * 2.2, -.22 + .12 * (i % 2), .62 + .3 * abs(u), .19, u * .5, -.15)
        crystal(bm, u * 2.35, .52, .5 + .25 * abs(u), .17, u * .4, .5)
    sfin("glacier_Side", bm, WHITE, angle=8)
    bm = new_bm()
    loft(bm, [[(x, y, z) for y, z in ((-.55, -.5), (.7, -.5), (.62, .1), (.1, .2), (-.45, .1))] for x in (-2.65, -1.3, 0, 1.3, 2.65)])
    sfin("glacier_Leg", bm, NAVY)


def build():
    for f in (etoile, rallye, turbine, crampon, halo, royale, flocon, lame, course, biplan, requin, reacteur, dragon, glacier):
        f()


# ====================================================================== planche de contrôle
def render():
    sc = bpy.context.scene
    names = []
    for name, ob, rgb, _, _ in T.PIECES:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in rgb], 1)
        b.inputs["Roughness"].default_value = .35
        if rgb in (CHROME, GOLD):
            b.inputs["Metallic"].default_value = .6
        if "Glow" in name:
            b.inputs["Emission Color"].default_value = (*rgb, 1)
            b.inputs["Emission Strength"].default_value = 1.6
        ob.data.materials.clear()
        ob.data.materials.append(m)
        k = name[:1] + name[2:].rsplit("_", 1)[0]
        if k not in names:
            names.append(k)
        i = names.index(k)
        if name[0] == "W":
            ob.location = ((i % 7) * 2.6, 0, 0)
            ob.rotation_euler = (0, 0, -PI / 2 + .45)
        else:
            j = i - 7
            ob.location = ((j % 4) * 7.0 - 1.5, 0, -5.0 - (j // 4) * 4.6)
            ob.rotation_euler = (0, 0, PI - .5)
    for j in range(7):  # coffre d'une voiture sous chaque aileron
        me = bpy.data.meshes.new("Coffre")
        bm = new_bm()
        add_box(bm, -2.9, -3.0, -1.0, 2.9, .75, 0, .25)
        bm.to_mesh(me)
        o = bpy.data.objects.new("Coffre", me)
        o.location = ((j % 4) * 7.0 - 1.5, 0, -5.0 - (j // 4) * 4.6)
        o.rotation_euler = (0, 0, PI - .5)
        m = bpy.data.materials.get("Coffre") or bpy.data.materials.new("Coffre")
        m.use_nodes = True
        next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (.03, .1, .5, 1)
        me.materials.append(m)
        sc.collection.objects.link(o)
    for e, rot in ((3.0, (50, 0, 20)), (1.4, (60, -30, -50))):
        sun = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", "SUN"))
        sun.data.energy = e
        sun.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (.55, .62, .75, 1)
    sc.world = w
    sc.render.engine = "BLENDER_EEVEE"
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 1700, 1150
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 27
    cam.location = (9, -40, 8)
    cam.rotation_euler = (Vector((9, 0, -5.2)) - Vector((9, -40, 8))).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.filepath = os.path.join(T.ROOT, "assets", "renders", "tunekit.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    build()
    T.meta_and_export()
    bpy.ops.wm.save_as_mainfile(filepath=T.BLEND)
    if "--render" in T.ARGS:
        render()

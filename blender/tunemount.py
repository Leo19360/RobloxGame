# Throw the Car - où poser un aileron de l'atelier sur chaque voiture : lit les FBX des voitures (assets/carmesh), lance
# des rayons sur l'arrière de la carrosserie et écrit src/shared/Config/TuneMounts.luau.
#
#   blender -b --python blender/tunemount.py -- <fichier.fbx> <sortie.json>   (un FBX par processus)
#   python blender/tunemount.py merge <json...>                               (écrit le Luau)
#
# Repère de sortie : celui de la voiture dans le jeu (avant vers -Z, sol à y = 0, 1 unité = 1 stud).
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CFG = os.path.join(ROOT, "src", "shared", "Config")


def kits():
    """id -> bornes, groupes animés (roues, aileron d'origine) lus dans CarMeshKit*.luau."""
    out = {}
    V = r"Vector3\.new\(([-\d.]+), ([-\d.]+), ([-\d.]+)\)"
    for name in ("CarMeshKit.luau", "CarMeshKitExt.luau", "CarMeshKitSpecial.luau"):
        cur = None
        for line in open(os.path.join(CFG, name), encoding="utf-8"):
            m = re.match(r"^\t(\w+) = \{", line)
            if m:
                cur = out.setdefault(m.group(1), {"spoiler": None})
            if cur is None:
                continue
            m = re.search(r"bounds = \{ " + V + ", " + V, line)
            if m:
                v = [float(x) for x in m.groups()]
                cur["lo"], cur["hi"] = v[:3], v[3:]
            m = re.search(r"\bsize = " + V, line)
            if m and "size" not in cur:
                cur["size"] = [float(x) for x in m.groups()]
            m = re.search(r"^\t\t\tspoiler1 = \{.*pivot = " + V, line)
            if m:
                cur["spoiler"] = [float(x) for x in m.groups()]
    return out


def scan(fbx, out):
    import bpy
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    K = kits()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx)
    cars = {}
    for ob in bpy.data.objects:
        if ob.type != "MESH":
            continue
        name = re.sub(r"\.\d+$", "", ob.name)
        best = max((i for i in K if name.startswith(i + "_")), key=len, default=None)
        if best:
            cars.setdefault(best, []).append((name[len(best) + 1:], ob))
    res = {}
    for cid, obs in cars.items():
        k = K[cid]
        pts = []  # tout, pour recaler sur les bornes du jeu
        static = ([], [])
        for role, ob in obs:
            vs = [ob.matrix_world @ v.co for v in ob.data.vertices]
            vs = [(v.x, v.z, -v.y) for v in vs]
            pts += vs
            if "__" not in role:
                n = len(static[0])
                static[0].extend(vs)
                static[1].extend([tuple(n + i for i in p.vertices) for p in ob.data.polygons])
        lo = [min(p[i] for p in pts) for i in range(3)]
        hi = [max(p[i] for p in pts) for i in range(3)]
        s = [(k["hi"][i] - k["lo"][i]) / (hi[i] - lo[i]) for i in range(3)]
        err = max(abs(x / s[0] - 1) for x in s)
        flip = max(abs(lo[2] * s[2] - k["lo"][2]), abs(hi[2] * s[2] - k["hi"][2]))
        V = [Vector([(p[i] - lo[i]) * s[i] + k["lo"][i] for i in range(3)]) for p in static[0]]
        bvh = BVHTree.FromPolygons(V, static[1])
        W, L = k["size"][0], k["size"][2]

        def top(x, z):
            hit = bvh.ray_cast(Vector((x, 60, z)), Vector((0, -1, 0)))
            return hit[0].y if hit[0] else None
        xs = [W * f for f in (-.36, -.3, -.24, -.12, 0, .12, .24, .3, .36)]
        prof = []
        zs = [L / 2 - L * f for f in (.03, .05, .07, .09, .11, .13, .15, .17, .2, .23, .26, .3)]
        for z in zs:
            hs = sorted(h for h in (top(x, z) for x in xs) if h is not None)
            if len(hs) < 5:
                prof.append(None)
                continue
            y = hs[len(hs) * 7 // 10]
            hw = 0.0  # demi-largeur utile de la carrosserie à cette hauteur
            for i in range(1, 60):
                h = top(i * .1, z)
                if h is None or h < y - .8:
                    break
                hw = i * .1
            prof.append((round(z, 2), round(y, 2), round(hw, 1)))
        res[cid] = {"W": W, "L": L, "H": k["size"][1], "prof": prof, "spoiler": k["spoiler"], "err": round(err, 4), "flip": round(flip, 3)}
    json.dump(res, open(out, "w"), indent=0)
    print("TUNEMOUNT", os.path.basename(fbx), len(res), "voitures")


# Voitures dont l'arrière porte un décor (bulle, météorite, gâteau, trône) : part de la longueur depuis l'arrière
AT = {"bubblegum_bolt": .05, "heavenly_throne": .05, "meteor_crusher": .09, "cupcake_cruiser": .09, "tumbleweed_kart": .15}


def merge(files):
    F = (.03, .05, .07, .09, .11, .13, .15, .17, .2, .23, .26, .3)
    R = {}
    for f in sorted(files, key=lambda f: "_f1" in f):  # les retouches après les lots
        R.update(json.load(open(f)))
    K = kits()
    assert set(R) == set(K), set(K) ^ set(R)
    L = ["--!strict",
         "-- GÉNÉRÉ par blender/tunemount.py : ne pas modifier à la main.",
         "-- Où poser un aileron de l'atelier sur chaque voiture : at = point de la carrosserie (repère de la voiture, avant",
         "-- vers -Z, sol à y = 0), scale = échelle des pièces, post = hauteur des montants de l'aileron d'origine s'il y en a un.",
         "local V = Vector3.new",
         "return {"]
    for cid in sorted(R):
        v = R[cid]
        prof, W, n = v["prof"], v["W"], v["L"]
        post = 0.0
        if v["spoiler"]:
            _, py, pz = v["spoiler"]
            z = pz + .5
            i = min((i for i in range(12) if prof[i]), key=lambda i: abs(prof[i][0] - z), default=None)
            y, hw = (prof[i][1], prof[i][2]) if i is not None and abs(prof[i][0] - z) < .6 else (py - 1.0, W * .42)
            y = min(y, py - .5)
            post = py - y
        else:
            if cid in AT:
                i = min((i for i in range(12) if prof[i]), key=lambda i: abs(F[i] - AT[cid]))
            else:
                zone = [i for i in range(2, 8) if prof[i]] or [i for i in range(12) if prof[i]]
                top_ = max(prof[i][1] for i in zone)
                i = next(i for i in zone if prof[i][1] >= top_ - .35)
            z, y, hw = prof[i]
            z = min(z, n / 2 - .9)  # l'aileron ne dépasse pas trop derrière
        hw = max(W * .30, min(hw + .1, W * .5, 3.9))
        s = hw * 2 / 5.6
        L.append("\t%s = { at = V(0, %.2f, %.2f), scale = %.2f, post = %.2f }," % (cid, y, z, s, post))
    L.append("}")
    with open(os.path.join(CFG, "TuneMounts.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")
    print(len(R), "voitures")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "merge":
        merge(sys.argv[2:])
    elif "--" in sys.argv:
        a = sys.argv[sys.argv.index("--") + 1:]
        scan(a[0], a[1])

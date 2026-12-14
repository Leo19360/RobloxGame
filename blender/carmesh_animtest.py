"""Contrôle des groupes animés : construit quelques voitures, pose leurs groupes à mi-animation
(roues tournées, ailes levées, fumée montée) et fait un rendu par voiture dans assets/renders/anim.
Lancer : blender -b --python blender/carmesh_animtest.py -- --only=a,b [--set=ext]"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import carmesh as CM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

only = []
for a in sys.argv:
    if a.startswith("--only="):
        only = a.split("=", 1)[1].split(",")
import carmesh_models2 as M2  # noqa: E402
import carmesh_models as M1  # noqa: E402

CM.reset_scene()
for fn in M1.ALL + M2.ALL if hasattr(M1, "ALL") else M2.ALL:
    if fn.__name__ not in only:
        continue
    car = fn()
    car.finalize()
    for key, ob in car.final.items():
        if "__" not in key:
            continue
        g = key.split("__")[1]
        a = car.anims[g]
        piv = Vector(a["pivot"])
        ax = Vector(a["axis"])
        k = a["kind"]
        if k == "wheel":
            T = Matrix.Rotation(math.radians(40), 4, ax)
        elif k == "flap":
            T = Matrix.Rotation(math.radians(a["amp"]) * a["dir"], 4, ax)
        elif k == "spin":
            T = Matrix.Rotation(math.radians(60), 4, ax)
        elif k in ("bob", "halo"):
            T = Matrix.Translation(ax * 3 * a["amp"])
        elif k == "puff":
            T = Matrix.Translation(ax.normalized() * a["rise"] * 0.6)
        else:
            T = Matrix.Translation(ax * 0.3)
        M = Matrix.Translation(piv) @ T @ Matrix.Translation(-piv)
        ob.data.transform(M)
    CM.render(car, os.path.join(CM.ROOT, "assets", "renders", "anim", car.id + "_pose.png"), samples=24, res=(800, 600))
    print("RENDU", car.id, sorted(car.anims), flush=True)
    for ob in car.final.values():
        ob.hide_render = True

"""Bibliothèque de mouvements des voitures, animés à la main dans Blender (images clés + courbes).

Chaque mouvement est une action Blender sur un Empty : des images clés avec leurs interpolations
(accélérations, rebonds, dépassements) sur un cycle de 48 images. Le script échantillonne les courbes
et écrit src/shared/Config/CarMotion.luau, que le client (Controllers/CarAnimator) lit pour animer
les groupes de même nom (kind). Canaux, tous normalisés :
  a : angle (× amp du groupe, en degrés)       l : déplacement le long de l'axe (× amp ou rise)
  s : bascule secondaire (radians)             o : transparence ajoutée (0 = opaque, 1 = invisible)
Lancer : blender -b --python blender/carmotion.py [-- --blend]   (--blend garde assets/carmotion.blend)
"""
import bpy, sys, os

FRAMES = 48     # images par cycle
SAMPLES = 64    # points écrits dans le Luau
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "src", "shared", "Config", "CarMotion.luau")

# (image, valeur, interpolation, easing) : interpolation Blender (BEZIER, BACK, ELASTIC, BOUNCE, SINE,
# QUAD, CUBIC, EXPO, CONSTANT, LINEAR), easing AUTO / EASE_IN / EASE_OUT / EASE_IN_OUT
MOTIONS = {
    # battement d'aile d'oiseau : remontée lente en repliant, coup vers le bas sec, petit rebond en bas
    "flap": {
        "a": [(0, 1.0, "CUBIC", "EASE_IN"), (14, -1.0, "BACK", "EASE_OUT"), (20, -0.82, "SINE", "EASE_IN_OUT"), (48, 1.0, "SINE", "EASE_IN_OUT")],
        "l": [(0, 0.0, "SINE", "EASE_OUT"), (14, 0.6, "SINE", "EASE_IN_OUT"), (48, 0.0, "SINE", "EASE_IN_OUT")],
        "s": [(0, 0.0, "SINE", "EASE_IN_OUT"), (14, 0.12, "SINE", "EASE_IN_OUT"), (30, -0.06, "SINE", "EASE_IN_OUT"), (48, 0.0, "SINE", "EASE_IN_OUT")],
    },
    # halo et couronne : flottement avec une pause en haut, léger balancement
    "halo": {
        "l": [(0, -1.0, "SINE", "EASE_IN_OUT"), (20, 1.0, "BACK", "EASE_OUT"), (28, 0.9, "SINE", "EASE_IN_OUT"), (48, -1.0, "SINE", "EASE_IN_OUT")],
        "s": [(0, 0.08, "SINE", "EASE_IN_OUT"), (24, -0.08, "SINE", "EASE_IN_OUT"), (48, 0.08, "SINE", "EASE_IN_OUT")],
    },
    # balancement gélatineux (champignons, cactus, palmiers) : élan, retour amorti
    "wobble": {
        "a": [(0, 0.0, "QUAD", "EASE_OUT"), (8, 1.0, "ELASTIC", "EASE_OUT"), (30, -0.35, "SINE", "EASE_IN_OUT"), (40, 0.12, "SINE", "EASE_IN_OUT"), (48, 0.0, "SINE", "EASE_IN_OUT")],
        "s": [(0, 0.0, "SINE", "EASE_IN_OUT"), (12, 0.1, "SINE", "EASE_IN_OUT"), (36, -0.1, "SINE", "EASE_IN_OUT"), (48, 0.0, "SINE", "EASE_IN_OUT")],
    },
    # nuages : flottement doux avec un petit rebond en bas
    "bob": {
        "l": [(0, -1.0, "BOUNCE", "EASE_OUT"), (18, 1.0, "SINE", "EASE_IN_OUT"), (48, -1.0, "QUAD", "EASE_IN")],
    },
    # bouffée de cendre : jaillit vite puis ralentit, apparaît d'un coup, s'efface lentement
    "puff": {
        "l": [(0, -0.3, "EXPO", "EASE_OUT"), (48, 1.0, "LINEAR", "AUTO")],
        "s": [(0, 0.0, "LINEAR", "AUTO"), (48, 2.4, "LINEAR", "AUTO")],
        "o": [(0, 0.9, "QUAD", "EASE_OUT"), (6, 0.0, "SINE", "EASE_IN_OUT"), (26, 0.1, "QUAD", "EASE_IN"), (48, 1.0, "LINEAR", "AUTO")],
    },
    # gyrophare : double éclair puis pause
    "blink": {
        "o": [(0, 0.0, "CONSTANT", "AUTO"), (5, 0.8, "CONSTANT", "AUTO"), (9, 0.0, "CONSTANT", "AUTO"), (14, 0.8, "CONSTANT", "AUTO"), (48, 0.8, "CONSTANT", "AUTO")],
    },
    # anneaux en orbite : rotation qui accélère et ralentit (a = tour en fraction, cumulé)
    "spin": {
        "a": [(0, 0.0, "SINE", "EASE_IN_OUT"), (48, 1.0, "SINE", "EASE_IN_OUT")],
        "s": [(0, 0.0, "SINE", "EASE_IN_OUT"), (12, 0.06, "SINE", "EASE_IN_OUT"), (36, -0.06, "SINE", "EASE_IN_OUT"), (48, 0.0, "SINE", "EASE_IN_OUT")],
    },
    # aileron : salut quand la voiture démarre (joué une fois, a en fraction de l'angle maximal)
    "spoiler_kick": {
        "a": [(0, 0.0, "BACK", "EASE_OUT"), (14, 1.0, "ELASTIC", "EASE_OUT"), (48, 0.55, "SINE", "EASE_IN_OUT")],
    },
}


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 0, FRAMES
    res = {}
    for i, (name, chans) in enumerate(MOTIONS.items()):
        e = bpy.data.objects.new("motion_" + name, None)
        sc.collection.objects.link(e)
        e.location.x = i * 3
        e.empty_display_type = 'SINGLE_ARROW'
        # canaux -> propriétés de l'Empty : a = rotation X, l = position Z, s = rotation Y, o = échelle (visible)
        target = {"a": ("rotation_euler", 0), "l": ("location", 2), "s": ("rotation_euler", 1), "o": ("scale", 0)}
        for ch, keys in chans.items():
            path, idx = target[ch]
            for f, v, interp, ease in keys:
                getattr(e, path)[idx] = v
                e.keyframe_insert(path, index=idx, frame=f)
            act = e.animation_data.action
            fc = None
            for c in _fcurves(act):
                if c.data_path == path and c.array_index == idx:
                    fc = c
            for kp, (f, v, interp, ease) in zip(fc.keyframe_points, keys):
                kp.interpolation = interp
                kp.easing = ease
                kp.handle_left_type = kp.handle_right_type = 'AUTO_CLAMPED'
            fc.update()
            vals = [round(fc.evaluate(k * FRAMES / SAMPLES), 4) for k in range(SAMPLES)]
            res.setdefault(name, {})[ch] = vals
    return res


def _fcurves(act):
    # Blender 5 : actions en couches (layers / strips / channelbags)
    if hasattr(act, "fcurves") and len(act.fcurves):
        return act.fcurves
    out = []
    for layer in act.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                out.extend(bag.fcurves)
    return out


def write(res):
    L = ["--!strict", "-- GÉNÉRÉ par blender/carmotion.py : mouvements animés dans Blender (images clés), un cycle",
         "-- échantillonné en " + str(SAMPLES) + " points. Canaux : a angle, l déplacement, s bascule, o transparence.",
         "return {"]
    for name, chans in res.items():
        L.append("\t%s = {" % name)
        for ch, vals in chans.items():
            L.append("\t\t%s = { %s }," % (ch, ", ".join(repr(v) for v in vals)))
        L.append("\t},")
    L.append("}")
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


if __name__ == "__main__":
    r = build()
    write(r)
    if "--blend" in sys.argv:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "assets", "carmotion.blend"))
    print("MOTIONS", {k: list(v) for k, v in r.items()})

"""Mise en scène du lancer du crochet, animée à la main dans Blender (images clés + courbes).

Trois séquences, chacune une action Blender sur un Empty (une propriété par canal) :
  arrive : la dépanneuse arrive en marche arrière, freine, la caisse plonge puis se stabilise
  grab   : le crochet descend de la grue jusqu'à la main du joueur (rebonds du câble)
  lift   : le crochet a accroché une voiture et la soulève (tension, arrachement, balancement)
  windup : le joueur fait tourner le crochet au-dessus de sa tête puis le lance (fin = lâcher)
Le script échantillonne les courbes et écrit src/shared/Config/ThrowMotion.luau, que le client
(Controllers/ThrowScene) lit. Toutes les valeurs sont normalisées, les amplitudes sont dans le Luau.
Lancer : blender -b --python blender/throwmotion.py [-- --blend]   (--blend garde assets/throwmotion.blend)
"""
import bpy, sys, os

SAMPLES = 64
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "src", "shared", "Config", "ThrowMotion.luau")

# (image, valeur, interpolation, easing) : l'interpolation vaut pour le segment qui part de la clé
MOTIONS = {
    # 72 images = 2,4 s à 30 i/s
    "arrive": {
        "frames": 72,
        # avancée sur le trajet : démarre, roule, freine fort, dépasse un peu et revient
        "p": [(0, 0.0, "QUAD", "EASE_IN"), (16, 0.22, "LINEAR", "AUTO"), (34, 0.72, "QUAD", "EASE_OUT"),
              (54, 1.015, "SINE", "EASE_IN_OUT"), (72, 1.0, "LINEAR", "AUTO")],
        # tangage de la caisse : s'accroupit au démarrage, plonge au freinage, oscillations amorties
        "pitch": [(0, 0.0, "SINE", "EASE_IN_OUT"), (10, -0.45, "SINE", "EASE_IN_OUT"), (30, 0.0, "SINE", "EASE_IN_OUT"),
                  (50, 1.0, "ELASTIC", "EASE_OUT"), (72, 0.0, "LINEAR", "AUTO")],
        # roulis léger (route pas parfaite)
        "roll": [(0, 0.0, "SINE", "EASE_IN_OUT"), (20, 0.5, "SINE", "EASE_IN_OUT"), (38, -0.4, "SINE", "EASE_IN_OUT"),
                 (54, 0.2, "SINE", "EASE_IN_OUT"), (72, 0.0, "SINE", "EASE_IN_OUT")],
        # caméra : travelling bas qui suit la dépanneuse (0 = départ, 1 = plan final)
        "cam": [(0, 0.0, "SINE", "EASE_IN_OUT"), (72, 1.0, "SINE", "EASE_IN_OUT")],
    },
    # 30 images = 1 s
    "grab": {
        "frames": 30,
        # descente du crochet : chute puis rebonds au bout du câble
        "d": [(0, 0.0, "BOUNCE", "EASE_OUT"), (22, 1.0, "SINE", "EASE_IN_OUT"), (30, 1.0, "LINEAR", "AUTO")],
        # balancement du crochet
        "sway": [(0, 0.0, "SINE", "EASE_OUT"), (8, 1.0, "ELASTIC", "EASE_OUT"), (30, 0.0, "LINEAR", "AUTO")],
        # le bras se tend pour l'attraper puis ramène le crochet
        "arm": [(0, 0.0, "BACK", "EASE_OUT"), (12, 1.0, "SINE", "EASE_IN_OUT"), (20, 1.0, "BACK", "EASE_OUT"), (30, 0.35, "LINEAR", "AUTO")],
    },
    # 45 images = 1,5 s (GameConfig.LIFT_TIME) : le crochet a accroché une voiture et la soulève
    "lift": {
        "frames": 45,
        # hauteur : le câble se tend (la voiture s'écrase un peu), arrachement, montée, petit rebond en haut
        "h": [(0, 0.0, "QUAD", "EASE_OUT"), (7, -0.07, "BACK", "EASE_OUT"), (30, 1.0, "SINE", "EASE_IN_OUT"),
              (38, 0.94, "SINE", "EASE_IN_OUT"), (45, 0.97, "LINEAR", "AUTO")],
        # balancement au bout du câble
        "sway": [(0, 0.0, "SINE", "EASE_IN_OUT"), (10, 0.0, "SINE", "EASE_OUT"), (17, 1.0, "ELASTIC", "EASE_OUT"), (45, 0.0, "LINEAR", "AUTO")],
        # bascule avant/arrière quand elle décolle
        "tilt": [(0, 0.0, "SINE", "EASE_IN_OUT"), (8, 0.0, "QUAD", "EASE_OUT"), (14, 1.0, "ELASTIC", "EASE_OUT"), (45, 0.12, "LINEAR", "AUTO")],
    },
    # 48 images = 1,6 s (GameConfig.WINDUP) ; la dernière image est le lâcher
    "windup": {
        "frames": 48,
        # tours du crochet autour de la main (cumulés) : lent puis de plus en plus vite
        "spin": [(0, 0.0, "CUBIC", "EASE_IN"), (48, 3.25, "LINEAR", "AUTO")],
        # longueur de corde : le joueur laisse filer le câble
        "radius": [(0, 0.15, "BACK", "EASE_OUT"), (14, 1.0, "SINE", "EASE_IN_OUT"), (40, 1.12, "SINE", "EASE_IN_OUT"), (48, 1.0, "LINEAR", "AUTO")],
        # hauteur du cercle au-dessus de la tête
        "lift": [(0, 0.0, "BACK", "EASE_OUT"), (12, 1.0, "SINE", "EASE_IN_OUT"), (48, 1.0, "LINEAR", "AUTO")],
        # bras droit en fraction de 165° : 0 = le long du corps, 1 = levé, 1.18 = armé derrière la tête, 0.33 = lancé devant
        "arm": [(0, 0.0, "BACK", "EASE_OUT"), (10, 1.0, "SINE", "EASE_IN_OUT"), (38, 1.0, "QUAD", "EASE_OUT"),
                (43, 1.18, "EXPO", "EASE_IN"), (48, 0.33, "LINEAR", "AUTO")],
        # rotation du buste : armé vers l'arrière puis fouetté vers l'avant
        "twist": [(0, 0.0, "SINE", "EASE_IN_OUT"), (38, 0.25, "QUAD", "EASE_OUT"), (43, 0.6, "EXPO", "EASE_IN"), (48, -0.55, "LINEAR", "AUTO")],
        # bascule du corps : penché en arrière pendant la prise d'élan, en avant au lancer
        "lean": [(0, 0.0, "SINE", "EASE_IN_OUT"), (40, -0.35, "QUAD", "EASE_IN"), (48, 0.6, "LINEAR", "AUTO")],
        # caméra : reste de face pendant le moulinet, puis passe vite derrière l'épaule pour le lâcher
        "cam": [(0, 0.0, "SINE", "EASE_IN_OUT"), (34, 0.2, "QUAD", "EASE_IN"), (48, 1.0, "LINEAR", "AUTO")],
    },
}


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


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    res = {}
    for i, (name, spec) in enumerate(MOTIONS.items()):
        frames = spec["frames"]
        e = bpy.data.objects.new("throw_" + name, None)
        sc.collection.objects.link(e)
        e.location.x = i * 3
        e.empty_display_type = 'PLAIN_AXES'
        out = {}
        for ch, keys in spec.items():
            if ch == "frames":
                continue
            path = '["%s"]' % ch
            for f, v, _, _ in keys:
                e[ch] = float(v)
                e.keyframe_insert(path, frame=f)
            fc = next(c for c in _fcurves(e.animation_data.action) if c.data_path == path)
            for kp, (f, v, interp, ease) in zip(fc.keyframe_points, keys):
                kp.interpolation = interp
                kp.easing = ease
                kp.handle_left_type = kp.handle_right_type = 'AUTO_CLAMPED'
            fc.update()
            # SAMPLES points de 0 à frames inclus
            out[ch] = [round(fc.evaluate(k * frames / (SAMPLES - 1)), 4) for k in range(SAMPLES)]
        res[name] = out
    sc.frame_start, sc.frame_end = 0, max(s["frames"] for s in MOTIONS.values())
    return res


def write(res):
    L = ["--!strict", "-- GÉNÉRÉ par blender/throwmotion.py : mise en scène du lancer animée dans Blender (images clés).",
         "-- Chaque canal est échantillonné en " + str(SAMPLES) + " points du début (0) à la fin (1) de la séquence.",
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
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "assets", "throwmotion.blend"))
    for k, v in r.items():
        print("MOTION", k, {c: (min(x), max(x)) for c, x in v.items()})

"""Scène d'apparition de la voiture et vol du crochet, animés à la main dans Blender (images clés + courbes).

Séquences (une action Blender par séquence, sur un Empty, une propriété par canal) :
  reveal : la voiture gagnante sort de l'ombre sur son podium. Les griffes se referment, la colonne
           soulève le plateau, la voiture vrille puis se cale, les lames de lumière montent en couronne,
           les griffes claquent en s'ouvrant, la voiture retombe sur ses suspensions.
  cruise : pendant le défilement de la roulette, respiration du plateau (lames et anneau).
  flight : vol du crochet, de la main au point d'impact (vrille, caméra qui passe du flanc au dos puis plonge).
  slam   : impact du crochet (coup d'arrêt, onde, gravats, caméra).
Le script échantillonne les courbes et écrit src/shared/Config/ShowMotion.luau, lu par le client
(CaptureReel, HookController). Les valeurs sont normalisées : les amplitudes sont dans le Luau.
La durée de `reveal` dépend de la rareté (le Luau l'étire) : les images ci-dessous donnent le rythme.

Lancer : blender -b --python blender/showmotion.py [-- --blend]   (--blend garde assets/showmotion.blend)
"""
import bpy, sys, os

SAMPLES = 96
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "src", "shared", "Config", "ShowMotion.luau")

# (image, valeur, interpolation, easing) : l'interpolation vaut pour le segment qui part de la clé
MOTIONS = {
    # 60 images = le temps de l'apparition (0,9 s pour un Commun, 2,2 s pour un Divin)
    "reveal": {
        "frames": 60,
        # griffes : 0 = couchées dehors, 1 = refermées autour de la voiture ; elles claquent, tiennent,
        # puis s'ouvrent d'un coup avec un rebond
        "claw": [(0, 0.0, "BACK", "EASE_OUT"), (9, 1.0, "SINE", "EASE_IN_OUT"), (38, 1.0, "EXPO", "EASE_IN"),
                 (44, -0.12, "ELASTIC", "EASE_OUT"), (60, 0.0, "LINEAR", "AUTO")],
        # hauteur du plateau : léger tassement à la prise, montée, dépassement, tenue, redescente amortie
        "lift": [(0, 0.0, "QUAD", "EASE_OUT"), (7, -0.06, "CUBIC", "EASE_IN_OUT"), (30, 1.06, "SINE", "EASE_IN_OUT"),
                 (38, 1.0, "QUAD", "EASE_IN_OUT"), (50, 0.34, "BACK", "EASE_OUT"), (60, 0.3, "LINEAR", "AUTO")],
        # vrille de la voiture en tours : part fort, ralentit, se cale avec un léger retour
        "spin": [(0, 0.0, "QUAD", "EASE_IN"), (8, 0.12, "LINEAR", "AUTO"), (26, 1.55, "CUBIC", "EASE_OUT"),
                 (42, 2.04, "SINE", "EASE_IN_OUT"), (52, 2.0, "LINEAR", "AUTO"), (60, 2.0, "LINEAR", "AUTO")],
        # révélation : 0 = ombre noire, 1 = voiture en couleurs (la ligne de lumière remonte)
        "show": [(0, 0.0, "LINEAR", "AUTO"), (12, 0.0, "QUAD", "EASE_IN_OUT"), (36, 1.0, "LINEAR", "AUTO"), (60, 1.0, "LINEAR", "AUTO")],
        # lames de lumière : hauteur (0 = sous le sol, 1 = sorties)
        "blade": [(0, 0.0, "LINEAR", "AUTO"), (6, 0.0, "BACK", "EASE_OUT"), (22, 1.0, "SINE", "EASE_IN_OUT"),
                  (38, 1.0, "QUAD", "EASE_IN"), (50, 0.0, "LINEAR", "AUTO"), (60, 0.0, "LINEAR", "AUTO")],
        # lames : ouverture en corolle (0 = droites, 1 = couchées vers l'extérieur)
        "fan": [(0, 0.0, "LINEAR", "AUTO"), (30, 0.08, "SINE", "EASE_IN_OUT"), (38, 0.0, "EXPO", "EASE_OUT"),
                (48, 1.0, "LINEAR", "AUTO"), (60, 1.0, "LINEAR", "AUTO")],
        # lames : tours de la couronne autour du podium
        "orbit": [(0, 0.0, "QUAD", "EASE_IN"), (38, 0.6, "QUAD", "EASE_OUT"), (60, 0.75, "LINEAR", "AUTO")],
        # écrasement de la voiture : 0 = normale, + = tassée sur ses suspensions, - = détendue
        "squash": [(0, 0.0, "SINE", "EASE_OUT"), (5, 0.5, "SINE", "EASE_IN_OUT"), (14, -0.3, "SINE", "EASE_IN_OUT"),
                   (38, -0.15, "QUAD", "EASE_IN"), (46, 1.0, "ELASTIC", "EASE_OUT"), (60, 0.0, "LINEAR", "AUTO")],
        # bascule de la voiture (cabrage pendant la montée, piqué à l'ouverture)
        "pitch": [(0, 0.0, "SINE", "EASE_IN_OUT"), (16, 1.0, "SINE", "EASE_IN_OUT"), (36, 0.2, "QUAD", "EASE_IN"),
                  (44, -0.7, "ELASTIC", "EASE_OUT"), (60, 0.0, "LINEAR", "AUTO")],
        # éclat : puissance de la lumière et des particules (pic à l'ouverture des griffes)
        "burst": [(0, 0.25, "QUAD", "EASE_OUT"), (8, 0.0, "QUAD", "EASE_IN"), (36, 0.3, "EXPO", "EASE_IN"),
                  (40, 1.0, "QUAD", "EASE_OUT"), (56, 0.0, "LINEAR", "AUTO"), (60, 0.0, "LINEAR", "AUTO")],
        # caméra : 0 = cadre de la roulette, 1 = contre-plongée serrée sous la voiture, puis retour vers le plan de présentation
        "cam": [(0, 0.0, "CUBIC", "EASE_OUT"), (20, 1.0, "SINE", "EASE_IN_OUT"), (38, 0.85, "QUAD", "EASE_IN_OUT"),
                (56, 0.0, "LINEAR", "AUTO"), (60, 0.0, "LINEAR", "AUTO")],
        # champ de la caméra : coup de zoom à la prise, grand angle à l'ouverture
        "fov": [(0, 0.0, "QUAD", "EASE_OUT"), (6, -0.6, "SINE", "EASE_IN_OUT"), (36, -0.2, "EXPO", "EASE_IN"),
                (41, 1.0, "QUAD", "EASE_OUT"), (60, 0.0, "LINEAR", "AUTO")],
    },
    # 60 images en boucle (première = dernière)
    "cruise": {
        "frames": 60,
        "pulse": [(0, 0.0, "SINE", "EASE_IN_OUT"), (30, 1.0, "SINE", "EASE_IN_OUT"), (60, 0.0, "LINEAR", "AUTO")],
        "ring": [(0, 0.0, "QUAD", "EASE_OUT"), (40, 1.0, "LINEAR", "AUTO"), (60, 1.0, "LINEAR", "AUTO")],
    },
    # 60 images = toute la durée du vol (donnée par le serveur)
    "flight": {
        "frames": 60,
        # vrille du crochet en tours : lancé fort, se stabilise pointe en avant
        "roll": [(0, 0.0, "QUAD", "EASE_OUT"), (40, 5.0, "SINE", "EASE_OUT"), (60, 6.0, "LINEAR", "AUTO")],
        # caméra autour du crochet, en tours : part du flanc (0,25), passe derrière (0), finit un peu de l'autre côté
        "side": [(0, 0.24, "QUAD", "EASE_IN_OUT"), (16, 0.02, "SINE", "EASE_IN_OUT"), (44, -0.03, "SINE", "EASE_IN_OUT"), (60, -0.08, "LINEAR", "AUTO")],
        # distance de la caméra : collée au lâcher, recule, se rapproche avant l'impact
        "dist": [(0, 0.25, "BACK", "EASE_OUT"), (14, 1.0, "SINE", "EASE_IN_OUT"), (44, 0.85, "QUAD", "EASE_IN"), (60, 0.45, "LINEAR", "AUTO")],
        # hauteur de la caméra : rase le sol au départ, s'élève, plonge sur la cible
        "height": [(0, 0.1, "QUAD", "EASE_OUT"), (20, 0.7, "SINE", "EASE_IN_OUT"), (46, 1.0, "QUAD", "EASE_IN"), (60, 0.55, "LINEAR", "AUTO")],
        # inclinaison du cadre (roulis de caméra)
        "tilt": [(0, 1.0, "SINE", "EASE_IN_OUT"), (16, -0.35, "SINE", "EASE_IN_OUT"), (40, 0.25, "SINE", "EASE_IN_OUT"), (60, 0.0, "LINEAR", "AUTO")],
        # champ : s'ouvre avec la vitesse, se resserre sur la cible
        "fov": [(0, 0.2, "QUAD", "EASE_OUT"), (12, 1.0, "SINE", "EASE_IN_OUT"), (44, 0.8, "QUAD", "EASE_IN"), (60, 0.0, "LINEAR", "AUTO")],
        # regard : 0 = le crochet, 1 = la voiture visée
        "aim": [(0, 0.0, "LINEAR", "AUTO"), (34, 0.0, "CUBIC", "EASE_IN_OUT"), (56, 1.0, "LINEAR", "AUTO"), (60, 1.0, "LINEAR", "AUTO")],
    },
    # 36 images = 1,2 s après l'impact
    "slam": {
        "frames": 36,
        # onde de choc au sol (rayon)
        "wave": [(0, 0.0, "EXPO", "EASE_OUT"), (26, 1.0, "LINEAR", "AUTO"), (36, 1.0, "LINEAR", "AUTO")],
        # fissure : s'étend d'un coup, puis s'efface (opacité = 1 - fade)
        "crack": [(0, 0.0, "EXPO", "EASE_OUT"), (6, 1.0, "LINEAR", "AUTO"), (36, 1.0, "LINEAR", "AUTO")],
        "fade": [(0, 0.0, "LINEAR", "AUTO"), (20, 0.0, "QUAD", "EASE_IN"), (36, 1.0, "LINEAR", "AUTO")],
        # gravats : avancée le long de leur trajectoire, et hauteur (cloche)
        "throw": [(0, 0.0, "QUAD", "EASE_OUT"), (30, 1.0, "LINEAR", "AUTO"), (36, 1.0, "LINEAR", "AUTO")],
        "arc": [(0, 0.0, "QUAD", "EASE_OUT"), (11, 1.0, "QUAD", "EASE_IN"), (26, 0.0, "BOUNCE", "EASE_OUT"), (36, 0.0, "LINEAR", "AUTO")],
        # voiture touchée : s'écrase puis rebondit
        "hit": [(0, 0.0, "EXPO", "EASE_OUT"), (3, 1.0, "ELASTIC", "EASE_OUT"), (24, 0.0, "LINEAR", "AUTO"), (36, 0.0, "LINEAR", "AUTO")],
        # caméra : coup vers l'avant puis recul
        "punch": [(0, 0.0, "EXPO", "EASE_OUT"), (3, 1.0, "BACK", "EASE_OUT"), (20, 0.0, "LINEAR", "AUTO"), (36, 0.0, "LINEAR", "AUTO")],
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
        e = bpy.data.objects.new("show_" + name, None)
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
            out[ch] = [round(fc.evaluate(k * frames / (SAMPLES - 1)), 4) for k in range(SAMPLES)]
        res[name] = out
    sc.frame_start, sc.frame_end = 0, max(s["frames"] for s in MOTIONS.values())
    return res


def write(res):
    L = ["--!strict", "-- GÉNÉRÉ par blender/showmotion.py : apparition de la voiture et vol du crochet, animés dans Blender (images clés).",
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
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "assets", "showmotion.blend"))
    for k, v in r.items():
        print("MOTION", k, {c: (min(x), max(x)) for c, x in v.items()})

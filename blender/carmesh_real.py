"""Gabarits inspirés de vrais modèles (23/12/2026, demande de léo).

Chaque voiture du jeu garde son nom, ses couleurs et son décor de zone, mais sa silhouette et ses signes distinctifs
(forme des phares, de la calandre, des feux, aileron) suivent un modèle réel de sa catégorie. Aucun logo, aucun nom de
marque : seules les proportions et les formes générales sont reprises.

PRESETS : nom du gabarit -> réglages de sports() ou de pickup() (carmesh_models.py).
MAP     : identifiant de la voiture -> gabarit. Une voiture absente garde sa forme d'origine (buggys, karts, formules...).
SOFT    : réglages que la voiture garde si elle les a choisis elle-même (son thème passe avant le gabarit).
"""

SOFT = {"wing", "wing_role", "wing_h", "exhaust", "stripes", "stripe_role", "rim_style", "spokes", "scoop", "lower",
        "roof_role", "side_strake", "bed", "wheel_style", "flares_role", "bumper", "grille_bar", "body_role", "extra_arches", "wheels"}

# ------------------------------------------------------------------ gabarits bas (sports)
SP = {}

# --- supercars
SP["huracan"] = dict(  # coin anguleux à moteur central, phares en Y, grand aileron, écope de toit
    L=13.4, W=6.3, r=1.16, rr=1.22, tw=1.2, axles=(0.175, 0.8), ride=0.36, nose=1.2, hood=1.78, cowl=0.27, belt=2.22, deck=0.84, tail=2.38,
    round_=0.16, flare=0.3, crown=0.02, cab_t=(0.25, 0.375, 0.56, 0.85), roof=3.28, cab_w=(0.8, 0.56), cab_round=0.45, fastback=0.8,
    head="y", grille="corners", tail_light="slim", intake=True, vents=True, wing="gt", wing_h=0.95, exhaust="center", roof_scoop=True,
    splitter=True, diffuser=True, spokes=5)
SP["f296"] = dict(  # berlinette ronde, nez plongeant, feux ronds, arches arrière musclées
    L=13.2, W=6.2, r=1.16, rr=1.22, tw=1.18, axles=(0.18, 0.8), ride=0.38, nose=1.25, hood=1.85, cowl=0.28, belt=2.28, deck=0.83, tail=2.42,
    round_=0.5, flare=0.34, crown=0.05, fender_h=0.42, cab_t=(0.26, 0.385, 0.57, 0.82), roof=3.32, cab_w=(0.8, 0.58), cab_round=0.8, fastback=0.55,
    head="slit", grille="wide", tail_light="round1", intake=True, vents=False, wing="duck", exhaust="center", splitter=False, spokes=5)
SP["gt3rs"] = dict(  # moteur arrière : capot court et plat, ailes rondes, phares ovales, toit en goutte, aileron col de cygne
    L=13.0, W=6.1, r=1.15, rr=1.22, tw=1.2, axles=(0.17, 0.815), ride=0.38, nose=1.5, hood=2.0, cowl=0.3, belt=2.3, deck=0.92, tail=2.2,
    round_=0.55, flare=0.34, crown=0.05, fender_h=0.5, cab_t=(0.29, 0.41, 0.62, 0.9), roof=3.5, cab_w=(0.8, 0.62), cab_round=0.85, fastback=1.0,
    head="oval", grille="corners", tail_light="slim", intake=False, vents=True, wing="swan", wing_h=1.1, wing_role="dark", exhaust="center",
    splitter=True, spokes=5, rim_style="sport")
SP["mc20"] = dict(  # lignes lisses, grande bouche basse, pas d'aileron
    L=13.3, W=6.2, r=1.16, rr=1.2, tw=1.15, axles=(0.18, 0.8), ride=0.38, nose=1.22, hood=1.8, cowl=0.28, belt=2.25, deck=0.84, tail=2.4,
    round_=0.42, flare=0.3, crown=0.04, cab_t=(0.26, 0.385, 0.57, 0.84), roof=3.3, cab_w=(0.8, 0.56), cab_round=0.75, fastback=0.7,
    head="slit", grille="wide", tail_light="slim", intake=True, vents=False, wing=None, exhaust="center", splitter=False, spokes=6)
SP["r8"] = dict(  # calandre hexagonale, lame latérale contrastée derrière la porte
    L=13.3, W=6.2, r=1.16, rr=1.2, tw=1.18, axles=(0.18, 0.8), ride=0.4, nose=1.35, hood=1.9, cowl=0.29, belt=2.3, deck=0.83, tail=2.45,
    round_=0.3, flare=0.3, crown=0.04, cab_t=(0.27, 0.39, 0.575, 0.83), roof=3.35, cab_w=(0.8, 0.6), cab_round=0.65, fastback=0.6,
    head="box", grille="hex", tail_light="twin", intake=False, blade=True, vents=False, wing="duck", exhaust="twin", spokes=5)
SP["amggt"] = dict(  # moteur avant : très long capot, cabine reculée, calandre à lames verticales
    L=13.8, W=6.2, r=1.18, rr=1.24, tw=1.18, axles=(0.17, 0.83), ride=0.4, nose=1.5, hood=2.12, cowl=0.47, belt=2.38, deck=0.88, tail=2.3,
    round_=0.45, flare=0.32, crown=0.05, fender_h=0.36, cab_t=(0.44, 0.545, 0.7, 0.9), roof=3.38, cab_w=(0.8, 0.6), cab_round=0.8, fastback=0.9,
    head="slit", grille="pan", tail_light="slim", intake=False, vents=True, wing="duck", exhaust="quad", splitter=False, hood_lines=True, spokes=5)
SP["m720"] = dict(  # nez très bas, phares en orbite, cabine en bulle étroite, feux fins
    L=13.5, W=6.2, r=1.16, rr=1.2, tw=1.15, axles=(0.18, 0.8), ride=0.36, nose=1.12, hood=1.72, cowl=0.26, belt=2.2, deck=0.84, tail=2.42,
    round_=0.5, flare=0.3, crown=0.05, cab_t=(0.24, 0.37, 0.56, 0.86), roof=3.25, cab_w=(0.76, 0.52), cab_round=0.9, fastback=0.75,
    head="angry", grille="corners", tail_light="slim", intake=True, vents=False, wing="duck", exhaust="center", splitter=True, spokes=5)
SP["dbs"] = dict(  # grande GT à moteur avant, large calandre trapèze
    L=13.9, W=6.2, r=1.18, rr=1.24, tw=1.18, axles=(0.17, 0.825), ride=0.42, nose=1.55, hood=2.15, cowl=0.44, belt=2.4, deck=0.87, tail=2.4,
    round_=0.42, flare=0.33, crown=0.05, fender_h=0.34, cab_t=(0.41, 0.52, 0.68, 0.88), roof=3.42, cab_w=(0.8, 0.6), cab_round=0.75, fastback=0.8,
    head="slit", grille="mouth", tail_light="slim", intake=False, vents=True, wing="duck", exhaust="quad", splitter=True, spokes=5)

# --- hypercars
SP["jesko"] = dict(  # pare-brise enveloppant, énorme aileron haut, lame avant
    L=13.8, W=6.4, r=1.18, rr=1.25, tw=1.25, axles=(0.18, 0.795), ride=0.34, nose=1.15, hood=1.75, cowl=0.26, belt=2.2, deck=0.84, tail=2.35,
    round_=0.38, flare=0.34, crown=0.04, cab_t=(0.25, 0.37, 0.55, 0.84), roof=3.2, cab_w=(0.84, 0.56), cab_round=0.9, fastback=0.75,
    head="slit", grille="corners", tail_light="slim", intake=True, vents=True, wing="swan", wing_h=1.35, wing_role="dark", exhaust="center",
    splitter=True, diffuser=True, roof_scoop=True, spokes=7)
SP["huayra"] = dict(  # formes rondes, bouche ovale, quatre sorties centrales, rétros sur tiges
    L=13.7, W=6.4, r=1.18, rr=1.25, tw=1.2, axles=(0.18, 0.8), ride=0.36, nose=1.2, hood=1.8, cowl=0.27, belt=2.25, deck=0.84, tail=2.4,
    round_=0.6, flare=0.36, crown=0.06, fender_h=0.44, cab_t=(0.25, 0.375, 0.56, 0.84), roof=3.25, cab_w=(0.8, 0.54), cab_round=0.95, fastback=0.7,
    head="quadround", grille="oval", tail_light="round", intake=True, vents=False, wing=None, exhaust="quad_center", splitter=False, spokes=7)
SP["f80"] = dict(  # visière noire sur le nez, lignes tendues, aileron mobile bas
    L=13.9, W=6.4, r=1.18, rr=1.25, tw=1.22, axles=(0.18, 0.8), ride=0.34, nose=1.18, hood=1.75, cowl=0.26, belt=2.2, deck=0.84, tail=2.38,
    round_=0.24, flare=0.34, crown=0.03, cab_t=(0.25, 0.37, 0.555, 0.84), roof=3.2, cab_w=(0.8, 0.54), cab_round=0.6, fastback=0.8,
    head="visor", grille="corners", tail_light="slim", intake=True, vents=True, wing="duck", exhaust="center", splitter=True, diffuser=True, spokes=5)
SP["speedtail"] = dict(  # goutte d'eau très longue, queue étirée, aucune aile
    L=15.0, W=6.2, r=1.16, rr=1.2, tw=1.15, axles=(0.165, 0.72), ride=0.36, nose=1.12, hood=1.7, cowl=0.24, belt=2.2, deck=0.7, tail=1.95,
    round_=0.6, flare=0.26, crown=0.06, cab_t=(0.22, 0.34, 0.5, 0.82), roof=3.2, cab_w=(0.78, 0.5), cab_round=0.95, fastback=1.0,
    head="slit", grille="corners", tail_light="slim", intake=False, vents=False, wing=None, exhaust="center", splitter=False, spokes=9, rim_style="dish")
SP["amgone"] = dict(  # écope de toit et grande dérive, persiennes sur les ailes avant
    L=13.9, W=6.4, r=1.18, rr=1.25, tw=1.22, axles=(0.18, 0.8), ride=0.34, nose=1.2, hood=1.78, cowl=0.26, belt=2.22, deck=0.84, tail=2.38,
    round_=0.36, flare=0.34, crown=0.04, cab_t=(0.25, 0.37, 0.555, 0.84), roof=3.22, cab_w=(0.8, 0.54), cab_round=0.8, fastback=0.85,
    head="slit", grille="mouth", tail_light="slim", intake=True, vents=True, wing="gt", wing_h=0.8, wing_role="dark", exhaust="center",
    splitter=True, diffuser=True, roof_scoop=True, fin=True, spokes=5)

# --- sportives
SP["r34"] = dict(  # coupé trois volumes carré, quatre feux ronds, aileron sur le coffre
    L=13.4, W=6.0, r=1.14, tw=1.12, axles=(0.185, 0.795), ride=0.46, nose=1.78, hood=2.3, cowl=0.36, belt=2.52, deck=0.82, tail=2.78,
    round_=0.14, flare=0.26, crown=0.03, cab_t=(0.34, 0.455, 0.66, 0.81), roof=3.82, cab_w=(0.84, 0.72), cab_round=0.35, fastback=0.2,
    head="box", grille="slot", tail_light="round", intake=False, vents=False, wing="gt", wing_h=0.75, exhaust="single", splitter=True, diffuser=False, spokes=6)
SP["r32"] = dict(  # la même en plus ancien : plus basse, sans appendices, petit becquet
    L=13.0, W=5.9, r=1.1, tw=1.08, axles=(0.185, 0.795), ride=0.46, nose=1.7, hood=2.22, cowl=0.36, belt=2.45, deck=0.82, tail=2.62,
    round_=0.2, flare=0.24, crown=0.03, cab_t=(0.34, 0.455, 0.65, 0.81), roof=3.72, cab_w=(0.84, 0.72), cab_round=0.4, fastback=0.25,
    head="box", grille="slot", tail_light="round", intake=False, vents=False, wing="duck", exhaust="single", splitter=False, diffuser=False, spokes=5)
SP["m4"] = dict(  # coupé musclé, double calandre haute, quatre sorties
    L=13.6, W=6.1, r=1.16, tw=1.15, axles=(0.175, 0.8), ride=0.44, nose=1.82, hood=2.3, cowl=0.4, belt=2.5, deck=0.85, tail=2.62,
    round_=0.3, flare=0.3, crown=0.04, cab_t=(0.37, 0.48, 0.67, 0.86), roof=3.78, cab_w=(0.82, 0.68), cab_round=0.6, fastback=0.55,
    head="twinbox", grille="twin", tail_light="twin", intake=False, vents=False, wing="duck", exhaust="quad", splitter=True, hood_lines=True, spokes=5)
SP["mustang"] = dict(  # long capot, arrière court et haut, feux à trois barres
    L=13.8, W=6.2, r=1.2, rr=1.26, tw=1.22, axles=(0.185, 0.8), ride=0.46, nose=1.85, hood=2.3, cowl=0.43, belt=2.48, deck=0.84, tail=2.6,
    round_=0.22, flare=0.32, crown=0.03, cab_t=(0.42, 0.525, 0.69, 0.86), roof=3.7, cab_w=(0.8, 0.68), cab_round=0.5, fastback=0.75,
    head="box", grille="wide", tail_light="tri", intake=False, vents=True, wing="gt", wing_h=0.55, exhaust="quad", splitter=True, hood_lines=True, spokes=5)
SP["wrx"] = dict(  # berline de rallye : quatre portes, prise d'air de capot, grand aileron
    L=13.2, W=6.0, r=1.12, tw=1.1, axles=(0.185, 0.795), ride=0.5, nose=1.85, hood=2.35, cowl=0.34, belt=2.58, deck=0.83, tail=2.8,
    round_=0.22, flare=0.3, crown=0.03, cab_t=(0.31, 0.42, 0.68, 0.83), roof=3.98, cab_w=(0.84, 0.74), cab_round=0.45, fastback=0.15,
    head="box", grille="hex", tail_light="twin", intake=False, vents=False, scoop=True, wing="gt", wing_h=0.9, exhaust="quad", splitter=True,
    diffuser=False, doors=4, spokes=10)

# --- berlines
SP["rs7"] = dict(  # berline coupé : toit fuyant jusqu'au coffre, calandre hexagonale
    L=14.4, W=6.2, r=1.18, tw=1.15, axles=(0.175, 0.81), ride=0.46, nose=1.85, hood=2.3, cowl=0.34, belt=2.55, deck=0.9, tail=2.5,
    round_=0.34, flare=0.3, crown=0.04, cab_t=(0.31, 0.42, 0.68, 0.92), roof=3.8, cab_w=(0.83, 0.68), cab_round=0.65, fastback=1.0,
    head="slit", grille="hex", tail_light="bar", intake=False, wing=None, exhaust="twin", splitter=False, doors=4, spokes=5)
SP["m5"] = dict(  # berline trois volumes sportive, double calandre
    L=14.4, W=6.2, r=1.16, tw=1.15, axles=(0.175, 0.805), ride=0.46, nose=1.9, hood=2.35, cowl=0.34, belt=2.6, deck=0.84, tail=2.72,
    round_=0.26, flare=0.28, crown=0.04, cab_t=(0.31, 0.42, 0.69, 0.84), roof=3.98, cab_w=(0.84, 0.72), cab_round=0.5, fastback=0.25,
    head="twinbox", grille="twin", tail_light="twin", intake=False, wing="duck", exhaust="quad", splitter=False, doors=4, hood_lines=True, spokes=5)
SP["e63"] = dict(  # berline puissante, calandre à lames verticales
    L=14.5, W=6.2, r=1.16, tw=1.15, axles=(0.175, 0.805), ride=0.46, nose=1.9, hood=2.35, cowl=0.34, belt=2.6, deck=0.85, tail=2.68,
    round_=0.4, flare=0.28, crown=0.05, cab_t=(0.31, 0.42, 0.69, 0.85), roof=3.98, cab_w=(0.84, 0.72), cab_round=0.65, fastback=0.3,
    head="slit", grille="pan", tail_light="twin", intake=False, wing="duck", exhaust="quad", splitter=False, doors=4, spokes=5)
SP["panamera"] = dict(  # grande berline à hayon : phares ovales, dos rond
    L=14.5, W=6.2, r=1.18, tw=1.15, axles=(0.17, 0.81), ride=0.44, nose=1.7, hood=2.2, cowl=0.34, belt=2.5, deck=0.93, tail=2.35,
    round_=0.55, flare=0.32, crown=0.05, fender_h=0.42, cab_t=(0.31, 0.42, 0.68, 0.93), roof=3.78, cab_w=(0.83, 0.66), cab_round=0.85, fastback=1.0,
    head="oval", grille="corners", tail_light="slim", intake=False, wing=None, exhaust="quad", splitter=False, doors=4, spokes=5)
SP["spur"] = dict(  # limousine sportive : grande calandre droite grillagée, quatre phares ronds
    L=15.0, W=6.3, r=1.2, tw=1.15, axles=(0.165, 0.8), ride=0.5, nose=2.1, hood=2.5, cowl=0.35, belt=2.72, deck=0.85, tail=2.72,
    round_=0.42, flare=0.3, crown=0.05, fender_h=0.3, cab_t=(0.32, 0.43, 0.7, 0.85), roof=4.1, cab_w=(0.85, 0.74), cab_round=0.7, fastback=0.3,
    head="quadround", grille="tall", tail_light="ovals", intake=False, wing=None, exhaust="twin", splitter=False, diffuser=False, doors=4,
    rim_style="dish", spokes=10)
SP["ghost"] = dict(  # limousine : calandre temple très droite, flancs hauts et lisses, phares rectangulaires fins
    L=15.4, W=6.4, r=1.22, tw=1.15, axles=(0.16, 0.8), ride=0.52, nose=2.3, hood=2.62, cowl=0.36, belt=2.85, deck=0.86, tail=2.8,
    round_=0.2, flare=0.24, crown=0.03, cab_t=(0.33, 0.43, 0.71, 0.86), roof=4.22, cab_w=(0.86, 0.76), cab_round=0.45, fastback=0.2,
    head="box", grille="temple", tail_light="twin", intake=False, wing=None, exhaust=None, splitter=False, diffuser=False, doors=4,
    rim_style="dish", spokes=12)

# ------------------------------------------------------------------ gabarits hauts (pickup / suv)
TR = {}
# --- SUV sportifs
TR["urus"] = dict(L=14.2, W=6.6, r=1.42, tw=1.35, axles=(0.175, 0.8), ride=0.78, belt=3.0, roof=4.72, cab_t=(0.29, 0.4, 0.74, 0.93), round_=0.1,
                  flare=0.32, bed=False, face="hexlow", rake=0.75, wheel_style="sport", flares_role="dark", tail_face="slim", steps=False, bumper="paint")
TR["cayenne"] = dict(L=14.2, W=6.5, r=1.4, tw=1.3, axles=(0.175, 0.8), ride=0.8, belt=3.05, roof=4.85, cab_t=(0.29, 0.4, 0.76, 0.93), round_=0.3,
                     flare=0.3, bed=False, face="ovals", rake=0.5, wheel_style="sport", flares_role="paint", tail_face="slim", steps=False, bumper="paint")
TR["x5"] = dict(L=14.3, W=6.6, r=1.42, tw=1.32, axles=(0.175, 0.8), ride=0.84, belt=3.15, roof=5.05, cab_t=(0.28, 0.39, 0.78, 0.93), round_=0.18,
                flare=0.3, bed=False, face="twin", rake=0.25, wheel_style="sport", flares_role="paint", tail_face="twin", steps=False, bumper="paint")
TR["rsq8"] = dict(L=14.3, W=6.6, r=1.45, tw=1.35, axles=(0.175, 0.8), ride=0.82, belt=3.1, roof=4.85, cab_t=(0.29, 0.4, 0.75, 0.93), round_=0.2,
                  flare=0.32, bed=False, face="hex", rake=0.65, wheel_style="sport", flares_role="dark", tail_face="slim", steps=False, bumper="paint")
TR["rangerover"] = dict(L=14.6, W=6.6, r=1.42, tw=1.3, axles=(0.165, 0.8), ride=0.88, belt=3.3, roof=5.25, cab_t=(0.27, 0.37, 0.8, 0.94), round_=0.16,
                        flare=0.22, bed=False, face="slim", rake=0.1, wheel_style="sport", flares_role="paint", tail_face="vert", steps=False, bumper="paint",
                        roof_role="dark")
TR["gle"] = dict(L=14.2, W=6.6, r=1.42, tw=1.32, axles=(0.175, 0.8), ride=0.84, belt=3.12, roof=4.95, cab_t=(0.28, 0.39, 0.77, 0.93), round_=0.32,
                 flare=0.3, bed=False, face="pan", rake=0.4, wheel_style="sport", flares_role="paint", tail_face="twin", steps=False, bumper="paint")
# --- 4x4
TR["ram"] = dict(L=15.2, W=6.8, r=1.58, tw=1.45, axles=(0.165, 0.78), ride=1.05, belt=3.45, roof=5.5, cab_t=(0.29, 0.37, 0.58, 0.64), round_=0.12,
                 flare=0.38, bed=True, face="cross", wheel_style="offroad", tail_face="vert")
TR["gclass"] = dict(L=13.4, W=6.4, r=1.5, tw=1.35, axles=(0.17, 0.8), ride=1.0, belt=3.3, roof=5.6, cab_t=(0.28, 0.33, 0.86, 0.97), round_=0.04,
                    flare=0.32, bed=False, face="g", wheel_style="offroad", tail_face="low", spare=True, blinkers=True, boxy=True)
TR["landcruiser"] = dict(L=14.4, W=6.6, r=1.52, tw=1.4, axles=(0.17, 0.795), ride=1.0, belt=3.3, roof=5.4, cab_t=(0.28, 0.37, 0.82, 0.95), round_=0.14,
                         flare=0.34, bed=False, face="bars", wheel_style="offroad", tail_face="vert")
TR["wrangler"] = dict(L=13.2, W=6.4, r=1.58, tw=1.45, axles=(0.165, 0.81), ride=1.08, belt=3.2, roof=5.4, cab_t=(0.31, 0.35, 0.82, 0.96), round_=0.05,
                      flare=0.4, bed=False, face="slots", wheel_style="offroad", tail_face="low", spare=True, boxy=True, narrow_hood=True)
TR["bronco"] = dict(L=13.8, W=6.8, r=1.62, tw=1.5, axles=(0.165, 0.805), ride=1.12, belt=3.3, roof=5.45, cab_t=(0.3, 0.35, 0.82, 0.96), round_=0.07,
                    flare=0.44, bed=False, face="roundbar", wheel_style="offroad", tail_face="vert", spare=True, boxy=True)
TR["defender"] = dict(L=14.0, W=6.6, r=1.52, tw=1.4, axles=(0.165, 0.8), ride=1.02, belt=3.3, roof=5.6, cab_t=(0.29, 0.345, 0.86, 0.97), round_=0.1,
                      flare=0.34, bed=False, face="defender", wheel_style="offroad", tail_face="low", spare=True, boxy=True, alpine=True, roof_role="accent2")

# ------------------------------------------------------------------ cotes réelles
# Cotes approximatives des modèles d'inspiration, en mètres : longueur, largeur, hauteur, empattement, porte-à-faux avant,
# diamètre des roues, puis hauteurs du nez, du capot au pied du pare-brise, de la ceinture de caisse et de la poupe,
# et enfin la cabine en fractions de la longueur (pied du pare-brise, début du toit, fin du toit, bas de la lunette).
# Elles remplacent les proportions « jouet » (voitures trop courtes et trop basses) par celles des vraies voitures.
S_SPORT = 3.1    # studs par mètre (une largeur de 1,95 m donne 6 studs)
S_TRUCK = 3.2
L_MAX = 15.8     # les emplacements de la base et l'atelier sont prévus pour des voitures de 16 studs environ
W_MIN = 5.85     # les décors des voitures sont dessinés pour une caisse d'environ 6 studs de large

DIMS = {
    "huracan":   (4.55, 1.945, 1.22, 2.62, 1.03, 0.68, 0.43, 0.78, 0.84, 0.93, (0.27, 0.41, 0.56, 0.84)),
    "f296":      (4.565, 1.958, 1.187, 2.60, 1.05, 0.69, 0.45, 0.76, 0.83, 0.90, (0.28, 0.42, 0.57, 0.82)),
    "gt3rs":     (4.57, 1.90, 1.32, 2.457, 1.03, 0.69, 0.55, 0.80, 0.90, 0.80, (0.30, 0.43, 0.62, 0.92)),
    "mc20":      (4.67, 1.965, 1.22, 2.70, 1.03, 0.69, 0.45, 0.77, 0.84, 0.92, (0.28, 0.42, 0.57, 0.84)),
    "r8":        (4.43, 1.94, 1.24, 2.65, 0.99, 0.68, 0.50, 0.80, 0.86, 0.93, (0.28, 0.41, 0.57, 0.83)),
    "amggt":     (4.73, 1.98, 1.35, 2.70, 0.93, 0.70, 0.58, 0.86, 0.93, 0.90, (0.42, 0.54, 0.70, 0.90)),
    "m720":      (4.54, 1.93, 1.196, 2.67, 1.03, 0.68, 0.42, 0.74, 0.82, 0.92, (0.26, 0.40, 0.56, 0.85)),
    "dbs":       (4.71, 1.97, 1.28, 2.805, 0.90, 0.71, 0.58, 0.85, 0.92, 0.92, (0.40, 0.52, 0.68, 0.88)),
    "jesko":     (4.61, 2.03, 1.21, 2.70, 1.05, 0.70, 0.42, 0.74, 0.82, 0.92, (0.27, 0.40, 0.55, 0.84)),
    "huayra":    (4.605, 2.036, 1.169, 2.795, 1.0, 0.70, 0.43, 0.74, 0.81, 0.90, (0.27, 0.40, 0.56, 0.84)),
    "f80":       (4.84, 2.06, 1.138, 2.665, 1.12, 0.70, 0.42, 0.72, 0.80, 0.90, (0.28, 0.41, 0.555, 0.84)),
    "speedtail": (5.137, 1.99, 1.12, 2.72, 1.02, 0.69, 0.40, 0.70, 0.78, 0.62, (0.24, 0.36, 0.50, 0.80)),
    "amgone":    (4.756, 2.01, 1.261, 2.72, 1.08, 0.70, 0.43, 0.74, 0.82, 0.92, (0.27, 0.40, 0.555, 0.84)),
    "r34":       (4.60, 1.785, 1.36, 2.665, 0.92, 0.66, 0.62, 0.92, 1.0, 1.02, (0.33, 0.45, 0.66, 0.81)),
    "r32":       (4.545, 1.755, 1.34, 2.615, 0.92, 0.63, 0.60, 0.90, 0.97, 0.98, (0.33, 0.45, 0.65, 0.81)),
    "m4":        (4.794, 1.887, 1.393, 2.857, 0.85, 0.69, 0.66, 0.96, 1.02, 1.0, (0.36, 0.48, 0.67, 0.87)),
    "mustang":   (4.81, 1.92, 1.40, 2.72, 0.92, 0.70, 0.68, 0.98, 1.03, 1.02, (0.40, 0.515, 0.69, 0.87)),
    "wrx":       (4.60, 1.795, 1.475, 2.65, 0.95, 0.66, 0.66, 0.98, 1.06, 1.10, (0.31, 0.43, 0.68, 0.83)),
    "rs7":       (5.01, 1.95, 1.42, 2.93, 0.93, 0.72, 0.66, 0.96, 1.04, 0.98, (0.31, 0.43, 0.68, 0.93)),
    "m5":        (5.10, 1.97, 1.51, 3.0, 0.88, 0.72, 0.70, 1.0, 1.08, 1.08, (0.31, 0.42, 0.69, 0.85)),
    "e63":       (4.99, 1.91, 1.46, 2.94, 0.86, 0.71, 0.68, 0.98, 1.06, 1.06, (0.31, 0.42, 0.69, 0.85)),
    "panamera":  (5.05, 1.94, 1.42, 2.95, 0.95, 0.72, 0.60, 0.92, 1.02, 0.92, (0.31, 0.43, 0.68, 0.94)),
    "spur":      (5.32, 1.98, 1.48, 3.19, 0.88, 0.74, 0.75, 1.02, 1.10, 1.06, (0.31, 0.42, 0.70, 0.86)),
    "ghost":     (5.55, 2.0, 1.57, 3.295, 0.90, 0.76, 0.85, 1.08, 1.16, 1.10, (0.32, 0.42, 0.71, 0.87)),
}
# SUV et 4x4 : longueur, largeur, hauteur, empattement, porte-à-faux avant, diamètre des roues, hauteur du capot
DIMS_TR = {
    "urus":        (5.11, 2.016, 1.638, 3.0, 0.95, 0.80, 1.10),
    "cayenne":     (4.93, 1.983, 1.70, 2.895, 0.93, 0.78, 1.12),
    "x5":          (4.94, 2.015, 1.75, 2.975, 0.90, 0.80, 1.15),
    "rsq8":        (5.01, 2.0, 1.69, 3.0, 0.93, 0.82, 1.13),
    "rangerover":  (5.05, 2.05, 1.87, 3.0, 0.87, 0.82, 1.22),
    "gle":         (4.96, 2.02, 1.72, 2.995, 0.90, 0.80, 1.15),
    "ram":         (5.92, 2.08, 1.97, 3.57, 0.98, 0.86, 1.30),
    "gclass":      (4.66, 1.93, 1.97, 2.89, 0.80, 0.80, 1.25),
    "landcruiser": (4.98, 1.98, 1.93, 2.85, 0.93, 0.82, 1.25),
    "wrangler":    (4.6, 1.88, 1.87, 3.01, 0.72, 0.84, 1.18),
    "bronco":      (4.7, 2.19, 1.97, 2.95, 0.78, 0.94, 1.25),
    "defender":    (4.76, 2.0, 1.97, 3.02, 0.85, 0.82, 1.28),
}

for _n, (_L, _W, _H, _wb, _fo, _wd, _zn, _zh, _zb, _zt, _cab) in DIMS.items():
    _k = min(1.0, L_MAX / (_L * S_SPORT))      # les limousines sont un peu raccourcies, pas rabaissées
    _r = round(_wd / 2 * S_SPORT * 1.06, 2)
    SP[_n].update(L=round(_L * S_SPORT * _k, 2), W=round(max(_W * S_SPORT, W_MIN), 2), r=_r, axles=(round(_fo / _L, 3), round((_fo + _wb) / _L, 3)),
                  ride=round(0.13 * S_SPORT, 2), nose=round(_zn * S_SPORT, 2), hood=round(_zh * S_SPORT, 2), cowl=_cab[0] - 0.01, belt=round(_zb * S_SPORT, 2),
                  tail=round(_zt * S_SPORT, 2), roof=round(_H * S_SPORT, 2), cab_t=_cab)
    if "rr" in SP[_n]:
        SP[_n]["rr"] = round(_r * 1.05, 2)
for _n, (_L, _W, _H, _wb, _fo, _wd, _zb) in DIMS_TR.items():
    _k = min(1.0, (L_MAX + 0.4) / (_L * S_TRUCK))
    TR[_n].update(L=round(_L * S_TRUCK * _k, 2), W=round(_W * S_TRUCK, 2), r=round(_wd / 2 * S_TRUCK * 1.08, 2), axles=(round(_fo / _L, 3), round((_fo + _wb) / _L, 3)),
                  belt=round(_zb * S_TRUCK, 2), roof=round(_H * S_TRUCK, 2), ride=round((0.22 if TR[_n].get("wheel_style") == "sport" else 0.3) * S_TRUCK, 2))

MAP = {
    # zone 1
    "red_rock_v8": "mustang", "scorpion_rider": "r32", "sunbaked_coupe": "mustang", "dust_devil": "wrx", "golden_mirage": "huracan",
    "canyon_runner": "ram", "cactus_cruiser": "landcruiser", "mesa_wagon": "defender", "oasis_rover": "rangerover", "sandstorm_raider": "ram",
    # zone 2
    "glacier_drift": "gt3rs", "frost_rally": "wrx", "icicle_coupe": "m4", "aurora_glide": "rs7", "frostbite_gt": "amggt", "blizzard_phantom": "r8",
    "glacial_sovereign": "jesko", "yeti_hauler": "ram", "polar_crawler": "x5", "snowplow_titan": "landcruiser",
    # zone 3
    "magma_interceptor": "m5", "inferno_gt": "amgone", "lava_lurker": "r34", "vulcan_fang": "m720", "phoenix_blaze": "f296", "molten_monarch": "f80",
    "basalt_bruiser": "gclass", "scoria_ram": "ram", "smokestack_hauler": "ram", "eruption_rover": "urus",
    # zone 4
    "toxic_viper": "dbs", "prism_phantom": "m720", "bio_volt_apex": "jesko", "glowcap_coupe": "panamera", "spore_stinger": "mc20",
    "mycelium_wraith": "ghost", "lumina_morel": "speedtail", "moss_mover": "gle", "truffle_tank": "gclass",
    # zone 5
    "cotton_candy_coupe": "mc20", "caramel_gt": "amggt", "berry_blitz": "amgone", "wafer_rocket": "f80", "royal_confection": "spur",
    "lollipop_racer": "r32", "licorice_lightning": "gt3rs", "bubblegum_bolt": "f296", "choco_lava_gt": "dbs", "sundae_supreme": "mustang",
 "jellybean_jeep": "wrangler", "cupcake_cruiser": "defender",
    # zone 6
    "temple_striker": "r34", "obsidian_stalker": "huracan", "sarcophagus_v12": "huayra", "chronos_relic": "jesko", "jade_idol": "rs7",
    "sunstone_cruiser": "e63", "gargoyle_gt": "dbs", "jackal_sentinel": "r8", "pharaoh_phantom": "ghost", "relic_raider": "bronco",
    "totem_trekker": "landcruiser", "vine_wagon": "cayenne", "ancient_guardian": "rsq8",
    # zone 7
    "starlight_gt": "mc20", "nebula_drift": "amgone", "solar_flare": "jesko", "aether_valkyrie": "f80", "astral_sovereign": "ghost",
    "omnipotence_prime": "jesko", "comet_dash": "m4", "eclipse_gt": "amggt", "constellation_coupe": "f296", "galaxy_glider": "speedtail",
    "dark_matter": "f80", "moonlit_empress": "spur", "meteor_crusher": "bronco",
    # zone 8
    "feather_flyer": "panamera", "zephyr_gt": "gt3rs", "halo_runner": "rs7", "seraph_streak": "m720", "pegasus_prime": "huayra",
    "celestial_oracle": "speedtail", "heavenly_throne": "ghost", "thunder_titan": "gclass",
    # première série (zone 0, carmesh_models4) ; Galet et Brise restent des citadines
    "dash": "wrx", "metro": "e63", "tribe": "cayenne", "hauler": "ram", "wagon": "rsq8", "swift": "m4", "rally": "r32",
    "thunder": "mustang", "ridge": "bronco", "viper": "amggt", "blade": "huracan", "fang": "mc20", "monarch": "ghost",
    "aurora": "dbs", "tempest": "m720", "phantom": "jesko", "nova": "speedtail", "seraph": "huayra", "quantum": "amgone",
}

# nom de la catégorie et du modèle d'inspiration, pour les notes (jamais affiché en jeu)
INSPIRATION = {
    "huracan": ("supercar", "Lamborghini Huracán STO"), "f296": ("supercar", "Ferrari 296 GTB"), "gt3rs": ("supercar", "Porsche 911 GT3 RS"),
    "mc20": ("supercar", "Maserati MC20"), "r8": ("supercar", "Audi R8"), "amggt": ("supercar", "Mercedes-AMG GT"), "m720": ("supercar", "McLaren 720S"),
    "dbs": ("supercar", "Aston Martin DBS"), "jesko": ("hypercar", "Koenigsegg Jesko"), "huayra": ("hypercar", "Pagani Huayra"),
    "f80": ("hypercar", "Ferrari F80"), "speedtail": ("hypercar", "McLaren Speedtail"), "amgone": ("hypercar", "Mercedes-AMG One"),
    "r34": ("sportive", "Nissan Skyline R34 GT-R"), "r32": ("sportive", "Nissan Skyline GT-R R32"), "m4": ("sportive", "BMW M4 Competition"),
    "mustang": ("sportive", "Ford Mustang Dark Horse"), "wrx": ("sportive", "Subaru WRX STI"), "rs7": ("berline", "Audi RS7"), "m5": ("berline", "BMW M5"),
    "e63": ("berline", "Mercedes-AMG E 63 S"), "panamera": ("berline", "Porsche Panamera"), "spur": ("berline", "Bentley Flying Spur"),
    "ghost": ("berline", "Rolls-Royce Ghost"), "urus": ("SUV", "Lamborghini Urus"), "cayenne": ("SUV", "Porsche Cayenne"), "x5": ("SUV", "BMW X5 M"),
    "rsq8": ("SUV", "Audi RS Q8"), "rangerover": ("SUV", "Range Rover"), "gle": ("SUV", "Mercedes-AMG GLE 63"), "ram": ("4x4", "Dodge Ram"),
    "gclass": ("4x4", "Mercedes Classe G"), "landcruiser": ("4x4", "Toyota Land Cruiser"), "wrangler": ("4x4", "Jeep Wrangler Rubicon"),
    "bronco": ("4x4", "Ford Bronco Raptor"), "defender": ("4x4", "Land Rover Defender 110"),
}


def apply(car, P, kw, table):
    """Pose le gabarit de la voiture sur ses réglages. kw : ce que la voiture a demandé elle-même."""
    name = MAP.get(car.id)
    preset = table.get(name) if name else None
    if not preset or kw.get("extra_arches"):   # les six-roues gardent leur châssis
        return P
    keep = set()
    if table is TR and kw.get("bed", True) and not preset.get("bed", False):
        # un pick-up reste un pick-up (son chargement est posé dans la benne) : il ne prend que la face, les cotes et le style
        keep = {"bed", "cab_t", "spare", "rake", "roof_role", "alpine"}
    for k, v in preset.items():
        if k in keep or (k in SOFT and kw.get(k) not in (None, False)):
            continue
        P[k] = v
    P["real"] = name
    return P

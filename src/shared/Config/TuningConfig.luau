--!strict
-- Catalogue de l'atelier de la colline : peintures, roues, ailerons et moteur (TuningService, AtelierController ; posés
-- sur la voiture par CarTuning). Le look est enregistré sur chaque voiture possédée : c (peinture), w (roues),
-- s (aileron), e (niveau du moteur).
-- range = gamme : prix dans EconomyConfig.TUNING.COSMETIC (en secondes du revenu de la voiture) ; « pass » = gagné dans
-- le pass de combat (profil : looks), jamais vendu, gratuit ensuite sur toutes les voitures.

local EconomyConfig = require(script.Parent.EconomyConfig)

local C = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material
local T = EconomyConfig.TUNING

export type Finish = { color: Color3, material: Enum.Material?, variant: string? }
-- Pièces qui bougent (CarAnimator) : pivot et axe dans le repère du kit
export type Move = { parts: { string }, kind: string, pivot: Vector3, axis: Vector3, amp: number, speed: number?, dir: number? }
export type Item = {
	id: string,
	name: string,
	kind: string, -- paint | wheels | spoiler
	range: string, -- basic | rare | epic | pass
	finish: Finish?, -- peinture
	image: string?, -- motif de la peinture (pastille du menu)
	cycle: { Color3 }?, -- peinture animée : ces couleurs s'enchaînent en boucle
	parts: { [string]: Finish | boolean }?, -- pièces du kit (W_<mesh>_<pièce>, S_<mesh>_<pièce>) ; true = peinture de la voiture
	mesh: string?, -- pièces reprises d'un autre article, avec d'autres couleurs (sans mesh : son propre id)
	post: number?, -- aileron posé sur les montants de l'aileron d'origine : hauteur du contact (repère du kit)
	noLeg: boolean?, -- sur ces montants, son propre pied est inutile
	moves: { [string]: Move }?,
}

local Tuning = {}

-- Gammes, de la moins chère à la plus chère
Tuning.RANGES = {
	basic = { name = "CLASSIQUE", color = C(150, 200, 255), rank = 1 },
	rare = { name = "RARE", color = C(90, 160, 255), rank = 2 },
	epic = { name = "ÉPIQUE", color = C(190, 100, 255), rank = 3 },
	pass = { name = "PASS DE COMBAT", color = C(255, 196, 60), rank = 4 },
} :: { [string]: { name: string, color: Color3, rank: number } }

-- Champ de la voiture possédée où se range chaque réglage
Tuning.FIELD = { paint = "c", wheels = "w", spoiler = "s" } :: { [string]: string }

------------------------------------------------------------------ peintures
local paint: { Item } = {}
local function color(range: string, id: string, name: string, c: Color3, material: Enum.Material?, extra: { [string]: any }?)
	local item: any = { id = id, name = name, kind = "paint", range = range, finish = { color = c, material = material } }
	for k, v in extra or {} do
		item[k] = v
	end
	table.insert(paint, item)
end
-- motif : MaterialVariant enregistré dans la place (tools/CarFinishSetup.luau), image pour la pastille du menu
local function pattern(range: string, id: string, name: string, variant: string, image: number, tint: Color3?)
	local c = tint or C(255, 255, 255)
	color(range, id, name, c, nil, { finish = { color = c, variant = variant }, image = "rbxassetid://" .. image })
end

color("basic", "piment", "Piment", C(224, 34, 40))
color("basic", "mandarine", "Mandarine", C(255, 118, 20))
color("basic", "citron", "Citron", C(255, 206, 30))
color("basic", "pomme", "Pomme", C(122, 204, 48))
color("basic", "sapin", "Sapin", C(22, 106, 62))
color("basic", "lagon", "Lagon", C(22, 190, 182))
color("basic", "ciel", "Ciel", C(88, 178, 255))
color("basic", "marine", "Marine", C(22, 54, 138))
color("basic", "raisin", "Raisin", C(120, 58, 204))
color("basic", "bonbon", "Bonbon", C(255, 108, 182))
color("basic", "cerise", "Cerise", C(128, 16, 44))
color("basic", "cacao", "Cacao", C(108, 64, 38))
color("basic", "sable", "Sable", C(224, 198, 150))
color("basic", "neige", "Neige", C(244, 246, 252))
color("basic", "souris", "Souris", C(134, 140, 154))
color("basic", "minuit", "Minuit", C(20, 21, 28))
color("rare", "noirmat", "Noir mat", C(30, 31, 37), M.Plastic)
color("rare", "bleumetal", "Bleu métal", C(36, 92, 214), M.Metal)
color("rare", "rougemetal", "Rouge métal", C(206, 26, 34), M.Metal)
color("rare", "cuivremetal", "Cuivre", C(214, 118, 66), M.Metal)
pattern("rare", "carbone", "Carbone", "CarCarbone", 114830043396811)
pattern("rare", "camo", "Camouflage", "CarCamo", 131115825011375, C(142, 156, 98))
pattern("rare", "camorose", "Camo rose", "CarCamo", 131115825011375, C(255, 150, 200))
pattern("rare", "damier", "Damier", "CarDamier", 117671372737720)
color("epic", "chrome", "Chrome", C(236, 240, 248), M.Metal)
color("epic", "ormassif", "Or massif", C(255, 190, 56), M.Metal)
color("epic", "neon", "Néon", C(60, 235, 255), M.Neon)
pattern("epic", "lave", "Lave", "CarLave", 94220316537961)
pattern("epic", "galaxie", "Galaxie", "CarGalaxie", 138779372827678)
color("epic", "arcenciel", "Arc-en-ciel", C(255, 70, 110), nil, { cycle = { C(255, 60, 70), C(255, 170, 30), C(255, 236, 50), C(70, 225, 90), C(50, 170, 255), C(150, 80, 255), C(255, 80, 200) } })
pattern("pass", "givre", "Givre", "CarGivre", 98556527982964)
pattern("pass", "pull", "Pull de Noël", "CarPull", 97963222734008)
pattern("pass", "sucre", "Sucre d'orge", "CarSucre", 104004695301946)
pattern("pass", "feufroid", "Feu froid", "CarFeuFroid", 123339653169917)
pattern("pass", "nuitpolaire", "Nuit polaire", "CarNuit", 94793542493039)
color("pass", "rubis", "Rubis", C(214, 14, 58), M.Metal)
color("pass", "emeraude", "Émeraude", C(8, 158, 88), M.Metal)
color("pass", "saphir", "Saphir", C(22, 66, 226), M.Metal)
color("pass", "platine", "Platine", C(204, 224, 244), M.Metal)
color("pass", "neonrose", "Néon rose", C(255, 70, 190), M.Neon)
color("pass", "neonvert", "Néon vert", C(90, 255, 110), M.Neon)
color("pass", "aurore", "Aurore", C(60, 230, 180), nil, { cycle = { C(40, 235, 170), C(40, 190, 255), C(120, 90, 255), C(230, 90, 220), C(120, 90, 255), C(40, 190, 255) } })

------------------------------------------------------------------ roues (rayon 1, blender/tunekit.py)
local BLACK, DARK, STEEL = { color = C(30, 30, 34) }, { color = C(34, 36, 46) }, { color = C(126, 134, 156), material = M.Metal }
local CHROME: Finish = { color = C(226, 230, 240), material = M.Metal }
local GOLD: Finish = { color = C(255, 186, 52), material = M.Metal }
local RED, WHITE = { color = C(226, 36, 36) }, { color = C(244, 245, 250) }
local CYAN: Finish = { color = C(40, 225, 255), material = M.Neon }
local ICE: Finish = { color = C(150, 222, 255), material = M.Neon }
local TYRE: Finish = { color = C(34, 34, 38), material = M.Plastic }

local wheels: { Item } = {
	{ id = "rallye", name = "Rallye", kind = "wheels", range = "basic", parts = { Tyre = TYRE, Rim = WHITE, Trim = DARK, Cap = RED } },
	{ id = "etoile", name = "Étoile", kind = "wheels", range = "basic", parts = { Tyre = TYRE, Rim = CHROME, Cap = RED } },
	{ id = "crampon", name = "Tout-terrain", kind = "wheels", range = "basic", parts = { Tyre = TYRE, Rim = STEEL, Trim = { color = C(255, 120, 24) }, Cap = CHROME } },
	{ id = "turbine", name = "Turbine", kind = "wheels", range = "rare", parts = { Tyre = TYRE, Rim = STEEL, Trim = { color = C(30, 200, 240) }, Cap = DARK } },
	{ id = "halo", name = "Halo néon", kind = "wheels", range = "rare", parts = { Tyre = TYRE, Rim = DARK, Glow = CYAN } },
	{ id = "royale", name = "Royale", kind = "wheels", range = "epic", parts = { Tyre = TYRE, Rim = GOLD, Cap = { color = C(214, 20, 60), material = M.Metal } } },
	{ id = "flocon", name = "Flocon", kind = "wheels", range = "pass", parts = { Tyre = TYRE, Rim = WHITE, Trim = { color = C(28, 60, 140) }, Glow = ICE } },
	{ id = "halorose", mesh = "halo", name = "Halo rose", kind = "wheels", range = "pass", parts = { Tyre = TYRE, Rim = WHITE, Glow = { color = C(255, 70, 180), material = M.Neon } } },
	{ id = "turbineglace", mesh = "turbine", name = "Turbine glacée", kind = "wheels", range = "pass", parts = { Tyre = TYRE, Rim = { color = C(208, 234, 255), material = M.Metal }, Trim = { color = C(50, 140, 255) }, Cap = WHITE } },
	{ id = "flocondor", mesh = "flocon", name = "Flocon d'or", kind = "wheels", range = "pass", parts = { Tyre = TYRE, Rim = GOLD, Trim = { color = C(120, 18, 40) }, Glow = { color = C(255, 214, 90), material = M.Neon } } },
}

------------------------------------------------------------------ ailerons (origine sur la carrosserie)
local BACK = V(-1, 0, 0) -- même axe que l'aileron d'origine des voitures
local WINGS = { -- les deux ailes du dragon battent
	tune1 = { parts = { "MainL", "SideL" }, kind = "flap", pivot = V(-0.55, 0.05, -0.15), axis = V(0, 0, 1), amp = 6, speed = 1.7, dir = 1 },
	tune2 = { parts = { "MainR", "SideR" }, kind = "flap", pivot = V(0.55, 0.05, -0.15), axis = V(0, 0, 1), amp = 6, speed = 1.7, dir = -1 },
}
local GLACE: Finish, DEEP = { color = C(150, 218, 255), material = M.Glass }, { color = C(28, 60, 140) }
local spoiler: { Item } = {
	{ id = "lame", name = "Lame", kind = "spoiler", range = "basic", post = 0.1, noLeg = true, parts = { Main = true, Leg = DARK, Glow = { color = C(255, 40, 46), material = M.Neon } } },
	{
		id = "course", name = "Course", kind = "spoiler", range = "basic", post = 1.4, noLeg = true,
		parts = { Main = true, Side = DARK, Leg = STEEL },
		moves = { tune1 = { parts = { "Main", "Side" }, kind = "spoiler", pivot = V(0, 1.46, -0.4), axis = BACK, amp = 14 } },
	},
	{
		id = "biplan", name = "Biplan", kind = "spoiler", range = "rare", post = 0.84, noLeg = true,
		parts = { Main = true, Side = GOLD, Leg = DARK },
		moves = { tune1 = { parts = { "Main", "Side" }, kind = "spoiler", pivot = V(0, 0.9, -0.4), axis = BACK, amp = 11 } },
	},
	{ id = "requin", name = "Requin", kind = "spoiler", range = "rare", post = 0.33, parts = { Main = true, Leg = DARK } },
	{
		id = "reacteur", name = "Réacteurs", kind = "spoiler", range = "epic",
		parts = { Main = true, Leg = STEEL, Side = CHROME, Glow = CYAN },
		moves = { tune1 = { parts = { "Main" }, kind = "spoiler", pivot = V(0, 1.42, 0.1), axis = BACK, amp = 14 } },
	},
	{
		id = "dragon", name = "Dragon", kind = "spoiler", range = "epic", post = 0.12,
		parts = { MainL = true, MainR = true, SideL = BLACK, SideR = BLACK, Leg = BLACK }, moves = WINGS,
	},
	{ id = "glacier", name = "Glaçons", kind = "spoiler", range = "pass", post = -0.1, parts = { Main = GLACE, Side = { color = C(236, 248, 255) }, Leg = DEEP } },
	{ id = "dragonglace", mesh = "dragon", name = "Dragon de glace", kind = "spoiler", range = "pass", post = 0.12, parts = { MainL = GLACE, MainR = GLACE, SideL = DEEP, SideR = DEEP, Leg = DEEP }, moves = WINGS },
}

Tuning.list = { paint = paint, wheels = wheels, spoiler = spoiler } :: { [string]: { Item } }
Tuning.byId = {} :: { [string]: { [string]: Item } }
local seen: { [string]: boolean } = {}
for kind, list in Tuning.list do
	Tuning.byId[kind] = {}
	for _, item in list do
		assert(not seen[item.id], "TuningConfig : id en double " .. item.id) -- profile.looks mélange les trois listes
		seen[item.id] = true
		Tuning.byId[kind][item.id] = item
	end
end

-- Moteur : nom de chaque niveau (0 = d'origine)
Tuning.ENGINES = { "Filtre sport", "Échappement libre", "Arbre à cames", "Turbo", "Double turbo" }
Tuning.ENGINE_MAX = #T.ENGINE.COST
assert(#Tuning.ENGINES == Tuning.ENGINE_MAX, "TuningConfig : un nom par niveau de moteur")

function Tuning.engineName(level: number): string
	return Tuning.ENGINES[level] or "Moteur d'origine"
end

-- Part d'argent en plus donnée par le moteur (0,04 par niveau)
function Tuning.engineBonus(level: number): number
	return T.ENGINE.INCOME * level
end

-- Prix arrondi à deux chiffres, comme on l'affiche
local function nice(n: number): number
	if n < 100 then
		return math.max(T.MIN, math.ceil(n))
	end
	local p = 10 ^ (math.floor(math.log10(n)) - 1)
	return math.ceil(n / p - 1e-9) * p
end

-- Prix d'une peinture, de roues ou d'un aileron pour une voiture qui rapporte income ($/s, CarStats.income)
function Tuning.price(item: Item, income: number): number
	local seconds = T.COSMETIC[item.range]
	return if seconds then nice(seconds * income) else 0
end

-- Prix du niveau de moteur suivant (nil : déjà au maximum)
function Tuning.engineCost(level: number, income: number): number?
	local seconds = T.ENGINE.COST[level + 1]
	return if seconds then nice(seconds * income) else nil
end

return Tuning

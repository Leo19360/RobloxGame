--!strict
-- Gacha des pilotes : 3 œufs (bronze, argent, or) achetés au podium de sa base, 13 pilotes
-- différents par œuf (39 en tout, jamais deux fois le même design) : 3 communs, 3 peu communs,
-- 2 rares, 2 épiques, 1 légendaire, 1 mythique, 1 secret.
-- Un pilote équipé (3 au plus) augmente le revenu des voitures de la base : bonus en % selon la
-- rareté, multiplié par le rang de l'œuf. Les pilotes équipés se tiennent sur les marches du podium.
--
-- Design (PilotFactory) : combinaison casque + sommet + accessoire de dos + couleurs, unique pour
-- chaque pilote. Casques : full (intégral à visière), open (jet ouvert, lunettes), bubble (bulle de
-- verre), cap (casque cuir rétro). Sommets : fin, horns, cat, bunny, crown, halo, mohawk, antenna,
-- star, flame, plume, nemes, kabuto, tricorn, spikes, crystal, wingtips, gear. Dos : cape, wings,
-- jetpack, scarf, flag, tail, shield, katana, exhaust, orbs.

export type Egg = { id: string, name: string, price: number, rank: number, color: Color3, accent: Color3 }
export type Pilot = {
	id: string,
	name: string,
	egg: string,
	rarity: string,
	suit: Color3,
	accent: Color3,
	helmet: string,
	visor: Color3,
	top: string?,
	back: string?,
	number: number,
	skin: Color3?,
	scale: number?,
	bonus: number, -- % de revenu en plus quand il est équipé (rempli plus bas)
}

local Economy = require(script.Parent.EconomyConfig)
local C = Color3.fromRGB

local PilotConfig = {}

local G = Economy.GACHA
PilotConfig.MAX_EQUIPPED = G.CREW

PilotConfig.EGGS = {
	{ id = "bronze", name = "Œuf de bronze", price = 0, rank = 1, color = C(205, 127, 60), accent = C(120, 66, 30) },
	{ id = "silver", name = "Œuf d'argent", price = 0, rank = 2, color = C(206, 214, 226), accent = C(110, 120, 140) },
	{ id = "gold", name = "Œuf d'or", price = 0, rank = 3, color = C(255, 200, 40), accent = C(200, 120, 20) },
} :: { Egg }

-- Chiffres dans EconomyConfig.GACHA
PilotConfig.ODDS = G.ODDS
PilotConfig.BONUS = G.BONUS

local SKIN = { C(255, 214, 180), C(236, 188, 150), C(200, 140, 100), C(140, 92, 62), C(96, 64, 44) }

PilotConfig.list = {
	-- Œuf de bronze : les débutants du karting
	{ id = "tom", name = "Tom Piston", egg = "bronze", rarity = "Common", suit = C(230, 70, 60), accent = C(250, 250, 250), helmet = "full", visor = C(40, 50, 70), number = 7 },
	{ id = "lili", name = "Lili Clé", egg = "bronze", rarity = "Common", suit = C(250, 200, 60), accent = C(60, 60, 70), helmet = "open", visor = C(120, 200, 255), skin = SKIN[1], number = 12 },
	{ id = "gus", name = "Gus Gravier", egg = "bronze", rarity = "Common", suit = C(110, 130, 80), accent = C(200, 170, 110), helmet = "cap", visor = C(160, 220, 255), skin = SKIN[3], number = 3 },
	{ id = "nina", name = "Nina Nitro", egg = "bronze", rarity = "Uncommon", suit = C(80, 200, 120), accent = C(30, 40, 50), helmet = "full", visor = C(255, 120, 40), top = "fin", number = 21 },
	{ id = "max", name = "Max Turbo", egg = "bronze", rarity = "Uncommon", suit = C(60, 120, 230), accent = C(255, 220, 60), helmet = "open", visor = C(255, 220, 60), skin = SKIN[2], top = "mohawk", number = 44 },
	{ id = "zoe", name = "Zoé Zigzag", egg = "bronze", rarity = "Uncommon", suit = C(250, 140, 190), accent = C(255, 255, 255), helmet = "full", visor = C(90, 40, 120), back = "scarf", number = 9 },
	{ id = "boulon", name = "Capitaine Boulon", egg = "bronze", rarity = "Rare", suit = C(70, 80, 100), accent = C(255, 160, 40), helmet = "full", visor = C(255, 160, 40), top = "gear", back = "jetpack", number = 1 },
	{ id = "rita", name = "Rita Rallye", egg = "bronze", rarity = "Rare", suit = C(240, 240, 235), accent = C(220, 40, 50), helmet = "open", visor = C(50, 50, 60), skin = SKIN[4], back = "flag", number = 33 },
	{ id = "baron", name = "Baron Burnout", egg = "bronze", rarity = "Epic", suit = C(120, 30, 40), accent = C(255, 200, 80), helmet = "cap", visor = C(255, 120, 40), skin = SKIN[2], top = "flame", back = "scarf", number = 66 },
	{ id = "drift", name = "Dr Drift", egg = "bronze", rarity = "Epic", suit = C(30, 30, 40), accent = C(60, 255, 200), helmet = "full", visor = C(60, 255, 200), top = "antenna", back = "exhaust", number = 88 },
	{ id = "cuivre", name = "Flash Cuivre", egg = "bronze", rarity = "Legendary", suit = C(205, 120, 50), accent = C(255, 240, 200), helmet = "full", visor = C(255, 230, 120), top = "wingtips", back = "cape", number = 100 },
	{ id = "fantome", name = "Fantôme du Garage", egg = "bronze", rarity = "Mythic", suit = C(220, 235, 255), accent = C(140, 160, 255), helmet = "bubble", visor = C(200, 220, 255), skin = C(230, 240, 255), top = "halo", back = "orbs", number = 0 },
	{ id = "sansvisage", name = "Le Pilote Sans Visage", egg = "bronze", rarity = "Secret", suit = C(20, 20, 26), accent = C(255, 40, 60), helmet = "full", visor = C(10, 10, 12), top = "spikes", back = "cape", number = 13 },

	-- Œuf d'argent : les pilotes confirmés
	{ id = "paul", name = "Paul Pneu", egg = "silver", rarity = "Common", suit = C(60, 60, 70), accent = C(250, 210, 40), helmet = "open", visor = C(250, 210, 40), skin = SKIN[5], number = 24 },
	{ id = "mia", name = "Mia Moteur", egg = "silver", rarity = "Common", suit = C(130, 90, 220), accent = C(240, 240, 255), helmet = "full", visor = C(240, 120, 200), top = "cat", number = 5 },
	{ id = "hugo", name = "Hugo Huile", egg = "silver", rarity = "Common", suit = C(40, 110, 90), accent = C(250, 250, 250), helmet = "cap", visor = C(255, 200, 80), skin = SKIN[1], back = "scarf", number = 17 },
	{ id = "sacha", name = "Sacha Slalom", egg = "silver", rarity = "Uncommon", suit = C(255, 120, 30), accent = C(30, 30, 40), helmet = "full", visor = C(30, 30, 40), top = "star", number = 11 },
	{ id = "jade", name = "Jade Jante", egg = "silver", rarity = "Uncommon", suit = C(40, 180, 170), accent = C(255, 255, 255), helmet = "open", visor = C(255, 90, 120), skin = SKIN[3], top = "bunny", number = 27 },
	{ id = "nico", name = "Nico Nuit", egg = "silver", rarity = "Uncommon", suit = C(30, 40, 90), accent = C(255, 240, 120), helmet = "full", visor = C(255, 240, 120), back = "flag", number = 31 },
	{ id = "chrono", name = "Agent Chrono", egg = "silver", rarity = "Rare", suit = C(35, 35, 40), accent = C(230, 230, 240), helmet = "full", visor = C(220, 40, 50), top = "antenna", back = "shield", number = 0 },
	{ id = "vipere", name = "Vipère Verte", egg = "silver", rarity = "Rare", suit = C(70, 170, 50), accent = C(240, 220, 60), helmet = "full", visor = C(240, 220, 60), top = "horns", back = "tail", number = 8 },
	{ id = "comete", name = "Comète", egg = "silver", rarity = "Epic", suit = C(40, 60, 160), accent = C(120, 220, 255), helmet = "bubble", visor = C(150, 230, 255), skin = SKIN[2], top = "star", back = "jetpack", number = 77 },
	{ id = "ninja", name = "Ninja Néon", egg = "silver", rarity = "Epic", suit = C(25, 25, 30), accent = C(255, 60, 200), helmet = "full", visor = C(255, 60, 200), top = "mohawk", back = "katana", number = 4 },
	{ id = "chevalier", name = "Chevalier d'Argent", egg = "silver", rarity = "Legendary", suit = C(200, 208, 220), accent = C(60, 110, 220), helmet = "full", visor = C(30, 40, 60), top = "plume", back = "shield", number = 10 },
	{ id = "glaces", name = "Reine des Glaces", egg = "silver", rarity = "Mythic", suit = C(180, 230, 255), accent = C(255, 255, 255), helmet = "open", visor = C(140, 220, 255), skin = C(235, 245, 255), top = "crystal", back = "cape", number = 2 },
	{ id = "x13", name = "Robot X-13", egg = "silver", rarity = "Secret", suit = C(90, 95, 110), accent = C(255, 60, 40), helmet = "full", visor = C(255, 60, 40), top = "antenna", back = "exhaust", number = 13, scale = 1.08 },

	-- Œuf d'or : les légendes de la vitesse
	{ id = "boris", name = "Boris Bolide", egg = "gold", rarity = "Common", suit = C(200, 30, 30), accent = C(255, 210, 60), helmet = "full", visor = C(255, 210, 60), top = "wingtips", number = 50 },
	{ id = "clara", name = "Clara Carbone", egg = "gold", rarity = "Common", suit = C(50, 52, 58), accent = C(255, 90, 40), helmet = "open", visor = C(255, 90, 40), skin = SKIN[4], top = "cat", back = "scarf", number = 19 },
	{ id = "felix", name = "Félix Phare", egg = "gold", rarity = "Common", suit = C(250, 230, 120), accent = C(60, 60, 70), helmet = "bubble", visor = C(255, 255, 200), skin = SKIN[1], top = "antenna", number = 72 },
	{ id = "dragonjr", name = "Dragon Junior", egg = "gold", rarity = "Uncommon", suit = C(60, 150, 60), accent = C(255, 180, 40), helmet = "full", visor = C(255, 180, 40), top = "horns", back = "wings", number = 15 },
	{ id = "astro", name = "Astro Max", egg = "gold", rarity = "Uncommon", suit = C(245, 245, 250), accent = C(255, 120, 30), helmet = "bubble", visor = C(255, 200, 120), skin = SKIN[3], back = "jetpack", number = 69 },
	{ id = "pirate", name = "Pirate Pédale", egg = "gold", rarity = "Uncommon", suit = C(110, 50, 40), accent = C(240, 220, 160), helmet = "open", visor = C(30, 30, 30), skin = SKIN[2], top = "tricorn", back = "flag", number = 6 },
	{ id = "samourai", name = "Samouraï Soleil", egg = "gold", rarity = "Rare", suit = C(180, 30, 40), accent = C(255, 200, 60), helmet = "full", visor = C(30, 20, 20), top = "kabuto", back = "katana", number = 1 },
	{ id = "pharaon", name = "Pharaon Pistons", egg = "gold", rarity = "Rare", suit = C(40, 80, 170), accent = C(255, 205, 60), helmet = "open", visor = C(255, 205, 60), skin = SKIN[4], top = "nemes", back = "tail", number = 99 },
	{ id = "phenix", name = "Phénix", egg = "gold", rarity = "Epic", suit = C(255, 110, 30), accent = C(255, 230, 80), helmet = "full", visor = C(255, 230, 80), top = "flame", back = "wings", number = 3 },
	{ id = "titan", name = "Titan", egg = "gold", rarity = "Epic", suit = C(90, 70, 60), accent = C(255, 150, 40), helmet = "full", visor = C(255, 150, 40), top = "spikes", back = "shield", number = 1, scale = 1.15 },
	{ id = "roidore", name = "Roi Doré", egg = "gold", rarity = "Legendary", suit = C(255, 200, 40), accent = C(200, 30, 50), helmet = "open", visor = C(255, 240, 160), skin = SKIN[2], top = "crown", back = "cape", number = 1 },
	{ id = "vitesse", name = "Dieu de la Vitesse", egg = "gold", rarity = "Mythic", suit = C(250, 250, 255), accent = C(255, 210, 80), helmet = "bubble", visor = C(255, 230, 150), skin = C(255, 235, 200), top = "halo", back = "wings", number = 0, scale = 1.08 },
	{ id = "eclipse", name = "L'Éclipse", egg = "gold", rarity = "Secret", suit = C(15, 12, 25), accent = C(160, 80, 255), helmet = "full", visor = C(200, 120, 255), top = "crystal", back = "orbs", number = 0, scale = 1.1 },
} :: { Pilot }

PilotConfig.byId = {} :: { [string]: Pilot }
PilotConfig.eggById = {} :: { [string]: Egg }
PilotConfig.byEgg = {} :: { [string]: { Pilot } }

for _, egg in PilotConfig.EGGS do
	egg.price = assert(G.PRICES[egg.id], "EconomyConfig.GACHA : prix manquant " .. egg.id)
	PilotConfig.eggById[egg.id] = egg
	PilotConfig.byEgg[egg.id] = {}
end
for _, p in PilotConfig.list do
	local egg = PilotConfig.eggById[p.egg]
	assert(egg, "PilotConfig : œuf inconnu " .. p.egg)
	assert(PilotConfig.BONUS[p.rarity], "PilotConfig : rareté inconnue " .. p.rarity)
	assert(not PilotConfig.byId[p.id], "PilotConfig : id en double " .. p.id)
	p.bonus = PilotConfig.BONUS[p.rarity] * G.EGG_MULT[egg.id]
	PilotConfig.byId[p.id] = p
	table.insert(PilotConfig.byEgg[p.egg], p)
end

-- Chance (en %) d'un pilote précis dans son œuf
function PilotConfig.chanceOf(pilot: Pilot): number
	local same = 0
	for _, p in PilotConfig.byEgg[pilot.egg] do
		if p.rarity == pilot.rarity then
			same += 1
		end
	end
	return PilotConfig.ODDS[pilot.rarity] / same
end

-- Tirage d'un pilote dans un œuf (r dans [0, 1[)
function PilotConfig.roll(eggId: string, r: number): Pilot
	local pool = PilotConfig.byEgg[eggId]
	local total = 0
	for _, p in pool do
		total += PilotConfig.chanceOf(p)
	end
	local x = r * total
	for _, p in pool do
		x -= PilotConfig.chanceOf(p)
		if x < 0 then
			return p
		end
	end
	return pool[1]
end

-- Multiplicateur de revenu des pilotes équipés (1 + somme des bonus)
function PilotConfig.multiplier(equipped: { string }): number
	local sum = 0
	for _, id in equipped do
		local p = PilotConfig.byId[id]
		if p then
			sum += p.bonus
		end
	end
	return 1 + sum / 100
end

return PilotConfig
